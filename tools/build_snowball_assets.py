"""Snowball arena item assets (2026-12-04), MDX v800 built from scratch.

  * wos_Snowball.mdx       - a lumpy snowball (ground item model and the flying missile):
      Stand 2.0 s - turns slowly (loop), a faint cold glow keeps it visible on snowy ground;
      Death 0.25 s - shrinks a little and fades.
    The ball sits on the ground (centre at z = RADIUS); the missile is spawned with an extra height.
  * wos_SnowballBurst.mdx  - snow flash on hit: white-blue billboard flash, 8 snow puffs flying out
      and falling, a flat frost ring on the ground. Stand and Death are the same 0.7 s one-shot,
      so DestroyEffect(EffectSpawn(...)) plays it in full.
  * BTNItem_Snowball.blp / DISBTNItem_Snowball.blp - 64x64 icon with the Button Manager border
      (tools/build_item_icons.py helpers); source art assets/item_icons_src/snowball_art.png.

    python tools/build_snowball_assets.py [--install]   (--install = copy into the MAIN map + war3map.imp)
"""
from pathlib import Path
import argparse
import json
import math
import random
import shutil
import struct
import sys
from datetime import datetime

from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_kusanagi_effects import blp_encode  # noqa: E402
from build_item_icons import apply_border, write_blp1  # noqa: E402
import mdx800  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'assets/Snowball'
BS = '\\'
BALL_TEX = f'war3mapImported{BS}wos_Snowball.blp'
FLASH_TEX = f'war3mapImported{BS}wos_SnowFlash.blp'
PUFF_TEX = f'war3mapImported{BS}wos_SnowPuff.blp'
RING_TEX = f'war3mapImported{BS}wos_SnowRing.blp'
MODELS = {'wos_Snowball.mdx', 'wos_SnowballBurst.mdx', 'wos_SnowballGround.mdx'}
ICON_ART = ROOT / 'assets/item_icons_src/snowball_art.png'
ICON_PATHS = ['ReplaceableTextures/CommandButtons/BTNItem_Snowball.blp',
              'ReplaceableTextures/CommandButtonsDisabled/DISBTNItem_Snowball.blp']

RADIUS = 17.0
STAND = (0, 2000)
DEATH = (3000, 3250)
BURST = 700          # burst length, ms
BURST_STAND = (0, BURST)
BURST_DEATH = (1000, 1000 + BURST)
PUFFS = 8


# ---------------------------------------------------------------- textures
def snow_texture():
    rnd = random.Random(7)
    w, h = 128, 64
    img = Image.new('RGB', (w, h), (236, 243, 255))
    px = img.load()
    for y in range(h):
        for x in range(w):
            n = rnd.random()
            v = 222 + int(33 * n)
            px[x, y] = (v - 8, v - 2, 255)
    draw = ImageDraw.Draw(img)
    for _ in range(46):  # packed-snow lumps and small blue shadows
        x, y, r = rnd.randrange(w), rnd.randrange(h), rnd.randint(2, 6)
        tone = (196, 214, 246) if rnd.random() < 0.55 else (255, 255, 255)
        draw.ellipse((x - r, y - r, x + r, y + r), fill=tone)
    img = img.filter(ImageFilter.GaussianBlur(1.1))
    return blp_encode(img.convert('RGBA'), alpha_bits=8, quality=90)


def radial(size, colour, power, inner=0.0):
    img = Image.new('RGBA', (size, size))
    px = img.load()
    for y in range(size):
        for x in range(size):
            d = math.hypot(x - (size - 1) / 2, y - (size - 1) / 2) / (size / 2)
            a = max(0.0, 1.0 - max(0.0, d - inner) / (1.0 - inner)) ** power if d <= 1.0 else 0.0
            px[x, y] = (*colour, int(255 * a))
    return img


def flash_texture():
    return blp_encode(radial(64, (225, 240, 255), 1.8), alpha_bits=8, quality=92)


def puff_texture():
    rnd = random.Random(11)
    base = radial(64, (255, 255, 255), 1.3)
    mask = Image.new('L', (64, 64), 0)
    draw = ImageDraw.Draw(mask)
    for _ in range(14):
        x, y, r = rnd.randint(16, 48), rnd.randint(16, 48), rnd.randint(7, 15)
        draw.ellipse((x - r, y - r, x + r, y + r), fill=255)
    mask = mask.filter(ImageFilter.GaussianBlur(4))
    alpha = Image.eval(Image.merge('RGB', (base.split()[3], mask, mask)).convert('L'), lambda v: v)
    a = Image.composite(base.split()[3], Image.new('L', (64, 64), 0), mask)
    out = Image.merge('RGBA', (*Image.new('RGB', (64, 64), (246, 250, 255)).split(), a))
    del alpha
    return blp_encode(out, alpha_bits=8, quality=92)


def ring_texture():
    size = 128
    img = Image.new('RGBA', (size, size))
    px = img.load()
    for y in range(size):
        for x in range(size):
            d = math.hypot(x - (size - 1) / 2, y - (size - 1) / 2) / (size / 2)
            a = math.exp(-((d - 0.80) / 0.11) ** 2) if d <= 1.0 else 0.0
            px[x, y] = (205, 230, 255, int(255 * a))
    return blp_encode(img, alpha_bits=8, quality=92)


# ---------------------------------------------------------------- geometry helpers
def sphere(radius, centre_z, rings=12, segments=20, lump=0.09, seed=3):
    rnd = random.Random(seed)
    bumps = [(rnd.uniform(0, 2 * math.pi), rnd.uniform(-1.2, 1.2), rnd.uniform(0.5, 1.0)) for _ in range(9)]
    verts, uvs, faces = [], [], []
    for ri in range(rings + 1):
        phi = math.pi * ri / rings
        for si in range(segments + 1):
            th = 2 * math.pi * si / segments
            k = 1.0
            for bt, bp, amp in bumps:  # soft lumps of packed snow
                k += lump * amp * math.exp(-((math.cos(th - bt) - 1) ** 2 * 4 + (phi - math.pi / 2 - bp) ** 2 * 3))
            r = radius * k
            verts.append((r * math.sin(phi) * math.cos(th), r * math.sin(phi) * math.sin(th), centre_z + r * math.cos(phi)))
            uvs.append((si / segments, ri / rings))
    cols = segments + 1
    for ri in range(rings):
        for si in range(segments):
            a = ri * cols + si
            b, c = a + 1, a + cols
            faces += [(a, c, b), (b, c, c + 1)]
    return verts, uvs, faces


def quad(half, z=0.0, flat=False):
    if flat:
        v = [(-half, -half, z), (half, -half, z), (half, half, z), (-half, half, z)]
    else:  # billboard plane faces +X
        v = [(0.0, -half, z - half), (0.0, half, z - half), (0.0, half, z + half), (0.0, -half, z + half)]
    return v, [(0.0, 1.0), (1.0, 1.0), (1.0, 0.0), (0.0, 0.0)], [(0, 1, 2), (0, 2, 3)]


def normals(verts, faces):
    acc = [[0.0, 0.0, 0.0] for _ in verts]
    for a, b, c in faces:
        p, q, r = verts[a], verts[b], verts[c]
        u = [q[i] - p[i] for i in range(3)]
        v = [r[i] - p[i] for i in range(3)]
        n = (u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0])
        for i in (a, b, c):
            for k in range(3):
                acc[i][k] += n[k]
    out = []
    for n in acc:
        ln = math.sqrt(sum(x * x for x in n)) or 1.0
        out.append(tuple(x / ln for x in n))
    return out


def extent(points):
    mn = [min(p[i] for p in points) for i in range(3)]
    mx = [max(p[i] for p in points) for i in range(3)]
    radius = max(math.sqrt(sum(c * c for c in p)) for p in points)
    return struct.pack('<7f', radius, *mn, *mx)


def geoset(verts, uvs, faces, material, bone, ext, nseq):
    def arr(tag, rows):
        return tag + struct.pack('<I', len(rows)) + b''.join(rows)
    norms = normals(verts, faces)
    idx = [struct.pack('<H', v) for f in faces for v in f]
    body = b''.join((
        arr(b'VRTX', [struct.pack('<3f', *v) for v in verts]),
        arr(b'NRMS', [struct.pack('<3f', *n) for n in norms]),
        arr(b'PTYP', [struct.pack('<I', 4)]),
        arr(b'PCNT', [struct.pack('<I', len(idx))]),
        arr(b'PVTX', idx),
        arr(b'GNDX', [b'\0'] * len(verts)),
        arr(b'MTGC', [struct.pack('<I', 1)]),
        arr(b'MATS', [struct.pack('<I', bone)]),
        struct.pack('<III', material, 0, 0), ext, struct.pack('<I', nseq), ext * nseq,
        b'UVAS' + struct.pack('<I', 1),
        arr(b'UVBS', [struct.pack('<2f', *uv) for uv in uvs]),
    ))
    return struct.pack('<I', len(body) + 4) + body


def track(tag, keys, interp=1):
    return mdx800.Track(tag, interp, -1, [[t, v, None, None] for t, v in keys])


def material(filter_mode, shading, tex):
    layer = struct.pack('<IIIIiIf', 28, filter_mode, shading, tex, -1, 0, 1.0)
    body = struct.pack('<iI', 0, 0) + b'LAYS' + struct.pack('<I', 1) + layer
    return struct.pack('<I', len(body) + 4) + body


def textures(paths):
    out = bytearray()
    for path in paths:
        out += struct.pack('<I', 0) + path.encode('latin1').ljust(260, b'\0') + struct.pack('<I', 3)
    return out


def header(name, ext_body, seqs):
    chunks = [[b'VERS', bytearray(struct.pack('<I', 800))]]
    chunks.append([b'MODL', bytearray(name.encode().ljust(80, b'\0') + b''.ljust(260, b'\0') + ext_body + struct.pack('<I', 150))])
    body = bytearray()
    for seq, (s, e), nonloop in seqs:
        body += seq.encode().ljust(80, b'\0') + struct.pack('<IIfIfI', s, e, 0.0, nonloop, 0.0, 0) + ext_body
    chunks.append([b'SEQS', body])
    return chunks


def quat_z(deg):
    a = math.radians(deg) / 2
    return (0.0, 0.0, math.sin(a), math.cos(a))


# ---------------------------------------------------------------- snowball
def snowball_model(ground=False):
    radius = RADIUS * 1.55 if ground else RADIUS
    verts, uvs, faces = sphere(radius, radius)
    gv, guv, gf = quad(radius * 2.6, radius)
    ext_body = extent(verts + gv)
    seqs = [('Stand', STAND, 0), ('Death', DEATH, 1)]
    chunks = header('SnowballGround' if ground else 'Snowball', ext_body, seqs)
    chunks.append([b'TEXS', textures((BALL_TEX, FLASH_TEX))])
    # ball: blend, shaded (the engine lights it); glow: additive, unshaded, two sided, no depth set
    chunks.append([b'MTLS', bytearray(material(1, 0, 0) + material(3, 0x01 | 0x10 | 0x80, 1))])
    chunks.append([b'GEOS', bytearray(geoset(verts, uvs, faces, 0, 0, ext_body, len(seqs)) +
                                       geoset(gv, guv, gf, 1, 1, ext_body, len(seqs)))])
    geoa = bytearray()
    for gid, peak in ((0, 1.0), (1, 0.54 if ground else 0.35)):
        keys = [(STAND[0], (peak,)), (STAND[1], (peak,)), (DEATH[0], (peak,)), (DEATH[1], (0.0,))]
        body = struct.pack('<fI3fI', 1.0, 0, 1.0, 1.0, 1.0, gid) + track(b'KGAO', keys).pack()
        geoa += struct.pack('<I', len(body) + 4) + body
    chunks.append([b'GEOA', geoa])
    s0, s1 = STAND
    rot = [(s0 + (s1 - s0) * i // 4, quat_z(90 * i)) for i in range(5)] + [(DEATH[0], quat_z(0)), (DEATH[1], quat_z(0))]
    scale = [(s0, (1.0,) * 3), (s1, (1.0,) * 3), (DEATH[0], (1.0,) * 3), (DEATH[1], (0.7,) * 3)]
    ball = mdx800.Node('Ball', 0, -1, 0x100, [track(b'KGRT', rot), track(b'KGSC', scale)])
    glow = mdx800.Node('Glow', 1, -1, 0x100 | 0x8, [track(b'KGSC', scale)])
    chunks.append([b'BONE', mdx800.pack_bones([[ball, 0, 0], [glow, 1, 1]])])
    chunks.append([b'PIVT', bytearray(struct.pack('<6f', 0.0, 0.0, radius, 0.0, 0.0, radius))])
    return mdx800.write_chunks(chunks)


# ---------------------------------------------------------------- burst
def burst_model():
    rnd = random.Random(5)
    seqs = [('Stand', BURST_STAND, 1), ('Death', BURST_DEATH, 1)]
    fv, fuv, ff = quad(40.0, 0.0)
    pv, puv, pf = quad(22.0, 0.0)
    rv, ruv, rf = quad(60.0, 2.0, flat=True)
    ext_body = extent([(x * 3.2, y * 3.2, z * 3.2 + 160) for x, y, z in fv + rv] + [(0, 0, -10)])
    chunks = header('SnowballBurst', ext_body, seqs)
    chunks.append([b'TEXS', textures((FLASH_TEX, PUFF_TEX, RING_TEX))])
    chunks.append([b'MTLS', bytearray(material(3, 0x01 | 0x10 | 0x80, 0) +   # flash: additive
                                       material(2, 0x01 | 0x10 | 0x80, 1) +   # puffs: alpha blend
                                       material(3, 0x01 | 0x10 | 0x80, 2))])  # ring: additive
    geos = bytearray(geoset(fv, fuv, ff, 0, 0, ext_body, len(seqs)))
    for i in range(PUFFS):
        geos += geoset(pv, puv, pf, 1, 1 + i, ext_body, len(seqs))
    geos += geoset(rv, ruv, rf, 2, 1 + PUFFS, ext_body, len(seqs))
    chunks.append([b'GEOS', geos])

    def both(keys):  # the same one-shot in Stand and Death
        return [(BURST_STAND[0] + t, v) for t, v in keys] + [(BURST_DEATH[0] + t, v) for t, v in keys]

    geoa = bytearray()
    alphas = [[(0, (1.0,)), (120, (0.9,)), (450, (0.0,)), (BURST, (0.0,))]]
    alphas += [[(0, (0.0,)), (60, (0.95,)), (380, (0.8,)), (BURST, (0.0,))] for _ in range(PUFFS)]
    alphas.append([(0, (0.9,)), (300, (0.55,)), (BURST, (0.0,))])
    for gid, keys in enumerate(alphas):
        body = struct.pack('<fI3fI', 1.0, 0, 1.0, 1.0, 1.0, gid) + track(b'KGAO', both(keys)).pack()
        geoa += struct.pack('<I', len(body) + 4) + body
    chunks.append([b'GEOA', geoa])

    bones = []
    flash_scale = [(0, (0.3,) * 3), (110, (1.6,) * 3), (450, (2.2,) * 3), (BURST, (2.2,) * 3)]
    bones.append([mdx800.Node('Flash', 0, -1, 0x100 | 0x8, [
        track(b'KGTR', both([(0, (0.0, 0.0, 30.0)), (BURST, (0.0, 0.0, 30.0))])),
        track(b'KGSC', both(flash_scale))]), 0, 0])
    for i in range(PUFFS):
        ang = 2 * math.pi * (i + rnd.uniform(-0.25, 0.25)) / PUFFS
        dist = rnd.uniform(95.0, 140.0)
        up = rnd.uniform(55.0, 95.0)
        path = []
        for t in range(0, BURST + 1, 100):  # out and up, then falling
            k = t / BURST
            path.append((t, (dist * math.cos(ang) * (1 - (1 - k) ** 2), dist * math.sin(ang) * (1 - (1 - k) ** 2),
                             24.0 + up * 4 * k * (1 - k) * 1.1 - 20.0 * k)))
        size = rnd.uniform(0.8, 1.15)
        sc = [(0, (0.4 * size,) * 3), (150, (1.0 * size,) * 3), (BURST, (1.5 * size,) * 3)]
        bones.append([mdx800.Node('Puff%d' % i, 1 + i, -1, 0x100 | 0x8,
                                  [track(b'KGTR', both(path)), track(b'KGSC', both(sc))]), 1 + i, 1 + i])
    ring_scale = [(0, (0.3,) * 3), (250, (1.6,) * 3), (BURST, (2.4,) * 3)]
    bones.append([mdx800.Node('Ring', 1 + PUFFS, -1, 0x100, [track(b'KGSC', both(ring_scale))]), 1 + PUFFS, 1 + PUFFS])
    chunks.append([b'BONE', mdx800.pack_bones(bones)])
    chunks.append([b'PIVT', bytearray(struct.pack('<%df' % (3 * len(bones)), *([0.0] * (3 * len(bones)))))])
    return mdx800.write_chunks(chunks)


# ---------------------------------------------------------------- icon
def icon_art():
    size = 256
    rnd = random.Random(19)
    img = Image.new('RGB', (size, size))
    px = img.load()
    for y in range(size):  # night-blue background
        for x in range(size):
            d = math.hypot(x - 128, y - 110) / 180
            t = min(1.0, d)
            px[x, y] = (int(40 - 28 * t), int(78 - 50 * t), int(140 - 80 * t))
    draw = ImageDraw.Draw(img)
    for _ in range(60):  # falling snow
        x, y, r = rnd.randrange(size), rnd.randrange(size), rnd.choice((1, 1, 2, 2, 3))
        draw.ellipse((x - r, y - r, x + r, y + r), fill=(210, 228, 255))
    cx, cy, R = 128, 136, 92
    light = (-0.45, -0.6, 0.66)
    ball = img.load()
    for y in range(cy - R - 2, cy + R + 2):
        for x in range(cx - R - 2, cx + R + 2):
            dx, dy = (x - cx) / R, (y - cy) / R
            rr = dx * dx + dy * dy
            if rr > 1.0:
                continue
            nz = math.sqrt(1 - rr)
            lam = max(0.0, dx * light[0] + dy * light[1] + nz * light[2])
            grain = rnd.uniform(-10, 10)
            base = 150 + 105 * lam ** 0.8 + grain
            spec = 70 * max(0.0, lam - 0.86) / 0.14
            edge = max(0.0, 1 - nz) ** 3
            r = int(min(255, base + spec - 40 * edge))
            g = int(min(255, base + 6 + spec - 25 * edge))
            b = int(min(255, base + 30 + spec))
            ball[x, y] = (r, g, b)
    shadow = Image.new('L', (size, size), 0)
    ImageDraw.Draw(shadow).ellipse((cx - R + 10, cy + R - 18, cx + R - 10, cy + R + 14), fill=120)
    shadow = shadow.filter(ImageFilter.GaussianBlur(8))
    img = Image.composite(Image.new('RGB', (size, size), (8, 16, 40)), img, shadow.point(lambda v: v // 2))
    lumps = ImageDraw.Draw(img)
    for _ in range(26):  # packed-snow lumps on the lit side
        a = rnd.uniform(0, 2 * math.pi)
        d = rnd.uniform(0.1, 0.85) * R
        x, y, r = cx + d * math.cos(a), cy + d * math.sin(a), rnd.randint(5, 11)
        tone = (196, 212, 240) if (x - cx) + (y - cy) > 0 else (246, 250, 255)
        lumps.ellipse((x - r, y - r, x + r, y + r), fill=tone)
    mask = Image.new('L', (size, size), 0)
    ImageDraw.Draw(mask).ellipse((cx - R, cy - R, cx + R, cy + R), fill=255)
    soft = img.filter(ImageFilter.GaussianBlur(1.6))
    img = Image.composite(soft, img, mask)
    ICON_ART.parent.mkdir(parents=True, exist_ok=True)
    img.save(ICON_ART)
    return img.resize((64, 64), Image.Resampling.LANCZOS)


def build():
    OUT.mkdir(parents=True, exist_ok=True)
    imported = OUT / 'war3mapImported'
    imported.mkdir(exist_ok=True)
    files = {
        'wos_Snowball.mdx': snowball_model(), 'wos_SnowballGround.mdx': snowball_model(ground=True), 'wos_SnowballBurst.mdx': burst_model(),
        'wos_Snowball.blp': snow_texture(), 'wos_SnowFlash.blp': flash_texture(),
        'wos_SnowPuff.blp': puff_texture(), 'wos_SnowRing.blp': ring_texture(),
    }
    for name, data in files.items():
        (imported / name).write_bytes(data)
    picture = icon_art()
    write_blp1(apply_border(picture, 'bm_btn.tga'), OUT / ICON_PATHS[0])
    write_blp1(apply_border(picture, 'bm_disbtn.tga', grey=True), OUT / ICON_PATHS[1])
    apply_border(picture, 'bm_btn.tga').save(OUT / 'icon_preview.png')
    return ['war3mapImported/' + n for n in files] + ICON_PATHS


def install(map_dir, paths):
    imp = map_dir / 'war3map.imp'
    original = imp.read_bytes()
    version, count = struct.unpack_from('<II', original)
    offset, registered = 8, set()
    for _ in range(count):
        end = original.index(0, offset + 1)
        name = original[offset + 1:end].decode('utf-8')
        if original[offset] in (5, 8):
            name = 'war3mapImported\\' + name
        registered.add(name.replace('\\', '/').casefold())
        offset = end + 1
    if version not in (1, 2) or offset != len(original):
        raise ValueError('Invalid war3map.imp; installation stopped')
    backup = ROOT / 'backups/item-icons' / ('snowball-' + datetime.now().strftime('%Y%m%d-%H%M%S'))
    backup.mkdir(parents=True)
    shutil.copy2(imp, backup / imp.name)
    additions = [p for p in paths if p.casefold() not in registered]
    for path in paths:
        (map_dir / path).parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(OUT / path, map_dir / path)
    if additions:
        imp.write_bytes(struct.pack('<II', version, count + len(additions)) + original[8:] +
                        b''.join(b'\x0d' + p.replace('/', '\\').encode('utf-8') + b'\0' for p in additions))
    print('Installed %d files (%d new imports); imp backup: %s' % (len(paths), len(additions), backup))


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--install', action='store_true')
    args = parser.parse_args()
    paths = build()
    print('\n'.join(paths))
    if args.install:
        config = json.loads((ROOT / '.vscode/wos-build.json').read_text(encoding='utf-8-sig'))
        install(Path(config['mainMap']), paths)
