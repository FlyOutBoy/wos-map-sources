"""Nahida G (Preserved Consciousness) buff attachment: a branch of Irminsul, built from scratch, MDX v800 (2026-11-17).

Irminsul (Genshin Impact): the silver-white world tree tied to the Ley Lines; Nahida came from its branches.
The model, attached to the ally's "origin" for the G time:
    Birth 0.6 s  - the branch grows out of the ground and winds up around the unit (scale from the base),
                   leaves and the seed fade in;
    Stand 3.0 s  - the branch turns slowly (one turn per loop), the leaves breathe, the seed bobs;
    Death 0.5 s  - everything fades out, the seed flares.
Geometry: a tapering silver-white tube along a 1.25-turn helix (radius 52, height 0..175) with two twigs,
eight leaf cards (two-sided, Dendro cyan-green, blend) along it, an additive "seed of consciousness" billboard
over the head and a soft ground ring.

    python tools/build_nahida_g_branch.py [--install]   - writes _build/nahida_g_preview (+ sheet png);
                                                          --install puts the files into assets/NahidaTest
"""
from pathlib import Path
import argparse
import hashlib
import json
import math
import struct
import sys

from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_kusanagi_effects import blp_encode  # noqa: E402
from build_dendro_assets import extent, geoset, track, quat_z  # noqa: E402
import mdx800  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
BS = '\\'
MODEL = 'wos_NahidaG_Irminsul.mdx'
BARK_TEX = f'war3mapImported{BS}wos_NahidaG_Bark.blp'
LEAF_TEX = f'war3mapImported{BS}wos_NahidaG_Leaf.blp'
GLOW_TEX = f'war3mapImported{BS}wos_NahidaG_Glow.blp'

BIRTH = (0, 600)
STAND = (1000, 4000)
DEATH = (4500, 5000)
HELIX_R = 52.0
HELIX_H = 175.0
TURNS = 1.25
TUBE_R0, TUBE_R1 = 7.5, 1.6   # base -> tip
STEPS = 72
SIDES = 8
SEED_Z = HELIX_H + 28.0
SEED_SIZE = 70.0
RING_R = 78.0


# ---------------------------------------------------------------- textures
def bark_texture():
    """u around the tube, v along it: silver-white bark, cyan Ley-Line vein along the middle."""
    w, h = 64, 256
    img = Image.new('RGBA', (w, h))
    px = img.load()
    for y in range(h):
        for x in range(w):
            ang = 2*math.pi*x/w
            light = 0.70+0.30*max(0.0, math.cos(ang))      # painted side light
            grain = 0.92+0.08*math.sin(y*0.45+3*math.sin(ang*2))
            base = (214, 226, 222)
            col = [min(255, int(c*light*grain)) for c in base]
            vein = math.exp(-((x-w*0.25)/2.2)**2)+math.exp(-((x-w*0.75)/2.2)**2)
            col = [min(255, int(c*(1-0.55*vein)+v*0.55*vein)) for c, v in zip(col, (90, 255, 210))]
            px[x, y] = (*col, 255)
    return blp_encode(img.filter(ImageFilter.GaussianBlur(0.5)), alpha_bits=8, quality=92)


def leaf_texture():
    s = 128
    img = Image.new('RGBA', (s, s), (0, 0, 0, 0))
    mask = Image.new('L', (s, s), 0)
    d = ImageDraw.Draw(mask)
    pts = []
    for i in range(41):                                 # leaf outline: stem at the bottom, tip at the top
        t = i/40
        y = s*0.94-t*s*0.88
        half = s*0.34*math.sin(math.pi*t)**0.8*(1.0-0.25*t)
        pts.append((s/2+half, y))
    pts += [(s-x, y) for x, y in reversed(pts)]
    d.polygon(pts, fill=255)
    mask = mask.filter(ImageFilter.GaussianBlur(1.2))
    px = img.load()
    mk = mask.load()
    for y in range(s):
        for x in range(s):
            if mk[x, y] == 0:
                continue
            t = 1.0-y/s
            edge = abs(x-s/2)/(s*0.34)
            col = [int(a+(b-a)*t) for a, b in zip((40, 170, 90), (170, 255, 200))]
            if abs(x-s/2) < 1.6 or (abs(abs(x-s/2)-(t*60-y*0.05) % 18) < 1.2 and edge < 0.8):
                col = [min(255, c+60) for c in col]     # veins
            col = [min(255, int(c*(1.15-0.35*edge))) for c in col]
            px[x, y] = (*col, mk[x, y])
    return blp_encode(img, alpha_bits=8, quality=92)


def glow_texture():
    s = 128
    img = Image.new('RGBA', (s, s))
    px = img.load()
    for y in range(s):
        for x in range(s):
            dx, dy = x-(s-1)/2, y-(s-1)/2
            r = math.hypot(dx, dy)/(s/2)
            core = max(0.0, 1.0-r)**2.4
            ang = math.atan2(dy, dx)
            rays = max(0.0, math.cos(ang*3))**8*max(0.0, 1.0-r)**1.2*0.6   # three-petal Dendro flare
            a = min(1.0, core+rays)
            px[x, y] = (150+int(105*core), 255, 190+int(65*core), int(255*a))
    return blp_encode(img, alpha_bits=8, quality=92)


# ---------------------------------------------------------------- geometry
def helix(t):
    ang = 2*math.pi*TURNS*t
    r = HELIX_R*(1.0-0.25*t)
    return (r*math.cos(ang), r*math.sin(ang), HELIX_H*t)


def tube(path, radii, v_scale=1.0):
    """Tube along points; returns verts, uvs, faces."""
    verts, uvs, faces = [], [], []
    n = len(path)
    for i, p in enumerate(path):
        q0 = path[max(0, i-1)]
        q1 = path[min(n-1, i+1)]
        tx, ty, tz = (q1[0]-q0[0], q1[1]-q0[1], q1[2]-q0[2])
        ln = math.sqrt(tx*tx+ty*ty+tz*tz) or 1.0
        tx, ty, tz = tx/ln, ty/ln, tz/ln
        ax = (0.0, 0.0, 1.0) if abs(tz) < 0.9 else (1.0, 0.0, 0.0)
        nx = (ty*ax[2]-tz*ax[1], tz*ax[0]-tx*ax[2], tx*ax[1]-ty*ax[0])
        nl = math.sqrt(sum(c*c for c in nx)) or 1.0
        nx = tuple(c/nl for c in nx)
        bx = (ty*nx[2]-tz*nx[1], tz*nx[0]-tx*nx[2], tx*nx[1]-ty*nx[0])
        for k in range(SIDES+1):
            a = 2*math.pi*k/SIDES
            c, s = math.cos(a)*radii[i], math.sin(a)*radii[i]
            verts.append((p[0]+nx[0]*c+bx[0]*s, p[1]+nx[1]*c+bx[1]*s, p[2]+nx[2]*c+bx[2]*s))
            uvs.append((k/SIDES, i/(n-1)*v_scale))
    cols = SIDES+1
    for i in range(n-1):
        for k in range(SIDES):
            a = i*cols+k
            faces += [(a, a+cols, a+1), (a+1, a+cols, a+cols+1)]
    return verts, uvs, faces


def merge(parts):
    verts, uvs, faces = [], [], []
    for v, u, f in parts:
        base = len(verts)
        verts += v
        uvs += u
        faces += [(a+base, b+base, c+base) for a, b, c in f]
    return verts, uvs, faces


def branch():
    path = [helix(i/STEPS) for i in range(STEPS+1)]
    radii = [TUBE_R0+(TUBE_R1-TUBE_R0)*(i/STEPS)**0.8 for i in range(STEPS+1)]
    parts = [tube(path, radii, 4.0)]
    for t0, out in ((0.38, 1.0), (0.66, -1.0)):           # two twigs leaving the main branch
        p0 = helix(t0)
        ang = math.atan2(p0[1], p0[0])+0.5*out
        twig = [(p0[0]+math.cos(ang)*22*j/10, p0[1]+math.sin(ang)*22*j/10, p0[2]+30*j/10+4*math.sin(j/3)) for j in range(11)]
        r0 = TUBE_R0+(TUBE_R1-TUBE_R0)*t0**0.8
        parts.append(tube(twig, [r0*0.6*(1-j/12) for j in range(11)], 1.0))
    return merge(parts)


def leaves():
    """Eight two-sided leaf cards along the helix, pointing outwards and up."""
    verts, uvs, faces = [], [], []
    for i in range(8):
        t = 0.12+0.11*i
        p = helix(t)
        ang = math.atan2(p[1], p[0])+(0.6 if i % 2 else -0.6)
        size = 26.0-1.2*i
        ox, oy = math.cos(ang), math.sin(ang)          # out direction
        sx, sy = -oy, ox                               # leaf width direction
        tipx, tipy, tipz = ox*size*0.85, oy*size*0.85, size*0.55
        w = size*0.42
        quad = [(p[0]-sx*w, p[1]-sy*w, p[2]), (p[0]+sx*w, p[1]+sy*w, p[2]),
                (p[0]+sx*w+tipx, p[1]+sy*w+tipy, p[2]+tipz), (p[0]-sx*w+tipx, p[1]-sy*w+tipy, p[2]+tipz)]
        base = len(verts)
        verts += quad
        uvs += [(0.0, 1.0), (1.0, 1.0), (1.0, 0.0), (0.0, 0.0)]
        faces += [(base, base+1, base+2), (base, base+2, base+3)]
    return verts, uvs, faces


def card(z, half, vertical=True):
    if vertical:   # billboard card in the YZ plane (facing +X)
        v = [(0.0, -half, z-half), (0.0, half, z-half), (0.0, half, z+half), (0.0, -half, z+half)]
    else:          # flat ground card
        v = [(-half, -half, z), (half, -half, z), (half, half, z), (-half, half, z)]
    return v, [(0.0, 1.0), (1.0, 1.0), (1.0, 0.0), (0.0, 0.0)], [(0, 1, 2), (0, 2, 3)]


# ---------------------------------------------------------------- animation
def keys_grow():
    b0, b1 = BIRTH
    return [(b0, (0.15, 0.15, 0.0)), (b0+420, (1.05, 1.05, 1.08)), (b1, (1.0, 1.0, 1.0)),
            (STAND[0], (1.0, 1.0, 1.0)), (STAND[1], (1.0, 1.0, 1.0)),
            (DEATH[0], (1.0, 1.0, 1.0)), (DEATH[1], (0.9, 0.9, 0.85))]


def keys_alpha(delay=0, peak=1.0, death_flare=False):
    b0, b1 = BIRTH
    d0, d1 = DEATH
    death = [(d0, (peak,)), (d0+150, (min(1.0, peak*1.4) if death_flare else peak,)), (d1, (0.0,))]
    return [(b0, (0.0,)), (b0+delay, (0.0,)), (b1, (peak,)), (STAND[0], (peak,)), (STAND[1], (peak,))]+death


def keys_turn():
    st0, st1 = STAND
    out = [(BIRTH[0], quat_z(0)), (BIRTH[1], quat_z(0))]
    out += [(st0+(st1-st0)*i//4, quat_z(-90*i)) for i in range(5)]
    out += [(DEATH[0], quat_z(0)), (DEATH[1], quat_z(0))]
    return out


def keys_breathe(amount):
    st0, st1 = STAND
    out = [(BIRTH[0], (0.0,)*3), (BIRTH[1], (1.0,)*3)]
    for i in range(7):
        s = 1.0+(amount if i % 2 else 0.0)
        out.append((st0+(st1-st0)*i//6, (s,)*3))
    out += [(DEATH[0], (1.0,)*3), (DEATH[0]+150, (1.0+amount*1.5,)*3), (DEATH[1], (0.6,)*3)]
    return out


def keys_bob():
    st0, st1 = STAND
    return [(BIRTH[0], (0.0, 0.0, -40.0)), (BIRTH[1], (0.0, 0.0, 0.0)), (st0, (0.0, 0.0, 0.0)),
            ((st0+st1)//2, (0.0, 0.0, 8.0)), (st1, (0.0, 0.0, 0.0)), (DEATH[0], (0.0, 0.0, 0.0)), (DEATH[1], (0.0, 0.0, 12.0))]


def model():
    bark = branch()
    leaf = leaves()
    seed = card(SEED_Z, SEED_SIZE/2)
    ring = card(2.0, RING_R, vertical=False)
    ext = extent([(x*1.1, y*1.1, z) for x, y, z in bark[0]+leaf[0]+seed[0]+ring[0]])
    seqs = [('Birth', BIRTH, 1), ('Stand', STAND, 0), ('Death', DEATH, 1)]
    chunks = [[b'VERS', bytearray(struct.pack('<I', 800))]]
    chunks.append([b'MODL', bytearray(b'IrminsulBranch'.ljust(80, b'\0')+b''.ljust(260, b'\0')+ext+struct.pack('<I', 150))])
    seq_body = bytearray()
    for name, (s, e), nonloop in seqs:
        seq_body += name.encode().ljust(80, b'\0')+struct.pack('<IIfIfI', s, e, 0.0, nonloop, 0.0, 0)+ext
    chunks.append([b'SEQS', seq_body])
    texs = bytearray()
    for path in (BARK_TEX, LEAF_TEX, GLOW_TEX):
        texs += struct.pack('<I', 0)+path.encode('latin1').ljust(260, b'\0')+struct.pack('<I', 3)
    chunks.append([b'TEXS', texs])

    def material(filter_mode, shading, tex):
        layer = struct.pack('<IIIIiIf', 28, filter_mode, shading, tex, -1, 0, 1.0)
        body = struct.pack('<iI', 0, 0)+b'LAYS'+struct.pack('<I', 1)+layer
        return struct.pack('<I', len(body)+4)+body
    unshaded, two_sided, no_depth_set = 0x01, 0x10, 0x80
    # material index == bone id == geoset (see build_dendro_assets.geoset)
    mats = [material(2, unshaded, 0),                                  # 0 bark   blend
            material(2, unshaded | two_sided, 1),                      # 1 leaves blend, two-sided
            material(3, unshaded | two_sided | no_depth_set, 2),       # 2 seed   additive billboard
            material(3, unshaded | two_sided | no_depth_set, 2)]       # 3 ring   additive on the ground
    chunks.append([b'MTLS', bytearray(b''.join(mats))])
    geos = [geoset(*bark, 0, ext, 3), geoset(*leaf, 1, ext, 3), geoset(*seed, 2, ext, 3), geoset(*ring, 3, ext, 3)]
    chunks.append([b'GEOS', bytearray(b''.join(geos))])
    geoa = bytearray()
    for gid, alpha in ((0, keys_alpha(0, 1.0)), (1, keys_alpha(250, 0.95)), (2, keys_alpha(300, 0.9, True)),
                       (3, keys_alpha(0, 0.45))):
        body = struct.pack('<fI3fI', 1.0, 0, 1.0, 1.0, 1.0, gid)+track(b'KGAO', alpha).pack()
        geoa += struct.pack('<I', len(body)+4)+body
    chunks.append([b'GEOA', geoa])
    bones = [
        mdx800.Node('Branch', 0, -1, 0x100, [track(b'KGRT', keys_turn()), track(b'KGSC', keys_grow())]),
        mdx800.Node('Leaves', 1, 0, 0x100, [track(b'KGSC', keys_breathe(0.06))]),
        mdx800.Node('Seed', 2, -1, 0x100 | 0x8, [track(b'KGTR', keys_bob()), track(b'KGSC', keys_breathe(0.12))]),
        mdx800.Node('Ring', 3, -1, 0x100, [track(b'KGRT', keys_turn()), track(b'KGSC', keys_breathe(0.08))]),
    ]
    chunks.append([b'BONE', mdx800.pack_bones([[b, -1, -1] for b in bones])])
    chunks.append([b'PIVT', bytearray(struct.pack('<12f', 0, 0, 0, 0, 0, HELIX_H*0.5, 0, 0, SEED_Z, 0, 0, 0))])
    return mdx800.write_chunks(chunks)


def files():
    return {f'war3mapImported{BS}{MODEL}': model(), BARK_TEX: bark_texture(), LEAF_TEX: leaf_texture(),
            GLOW_TEX: glow_texture()}


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--install', action='store_true')
    args = ap.parse_args()
    out = ROOT/'_build/nahida_g_preview'
    out.mkdir(parents=True, exist_ok=True)
    data = files()
    for name, blob in data.items():
        (out/name.split(BS)[-1]).write_bytes(blob)
    print('preview', out)
    if args.install:
        imp = ROOT/'assets/NahidaTest'
        manifest_path = imp/'manifest.json'
        manifest = json.loads(manifest_path.read_text('utf8'))
        rows = {m['path']: m for m in manifest['imports']}
        for name, blob in data.items():
            (imp/name.replace(BS, '/')).write_bytes(blob)
            rows[name] = {'path': name, 'bytes': len(blob), 'sha256': hashlib.sha256(blob).hexdigest()}
        manifest['imports'] = [rows[k] for k in sorted(rows)]
        manifest_path.write_text(json.dumps(manifest, ensure_ascii=False, indent=1), 'utf8')
        print('installed into', imp)


if __name__ == '__main__':
    main()
