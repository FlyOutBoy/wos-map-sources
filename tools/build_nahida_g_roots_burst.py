"""Nahida G roots aura + Dendro Core burst (2026-11-17), MDX v800 built from scratch.

  * wos_NahidaG_RootAura.mdx - flat aura under the G target (attached to "origin"): the roots/branches of
    Irminsul (Genshin Impact: silver-white world tree, luminous Dendro green / Ley-Line cyan veins spreading
    in a fractal network) painted procedurally into wos_NahidaG_Roots.blp, radius 200 at scale 1.
      Birth 0.6 s  - the roots grow out from the centre (scale 0.1 -> 1.05 -> 1), fade in;
      Stand 12 s   - turns once (slow, seamless loop), an additive copy of the roots pulses (glow);
      Death 0.5 s  - widens a little and fades out.
    Replaces wos_Nahida_RootBarrier.mdx on G.
  * wos_Dendro_CoreBurst.mdx - Dendro Core explosion, radius ErzaCore_BurstRadius (425) at scale 1, the code scales it
    to the real AoE. Stand = nothing (the effect is destroyed at once), Death 1.1 s:
      hemisphere flash (dome) that swells and fades, an expanding ground shock ring, a Dendro sigil on the ground,
      a central billboard flash, PRE2 bursts: sparks over the hemisphere, leaves, motes rising over the whole AoE.

    python tools/build_nahida_g_roots_burst.py [--install]  - writes _build/nahida_g_roots_burst (+ png textures);
                                                             --install also puts the files into assets/NahidaTest
Called by tools/build_nahida_assets.py (files()).
"""
from pathlib import Path
import argparse
import hashlib
import json
import math
import random
import struct
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_kusanagi_effects import blp_encode  # noqa: E402
from build_dendro_assets import extent, geoset, track, quat_z  # noqa: E402
from build_nahida_attack import pre2  # noqa: E402  (also registers KP2E / KP2V track sizes)
import mdx800  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
BS = '\\'
IMP = f'war3mapImported{BS}'
ROOT_MODEL = 'wos_NahidaG_RootAura.mdx'
BURST_MODEL = 'wos_Dendro_CoreBurst.mdx'
ROOTS_TEX = IMP+'wos_NahidaG_Roots.blp'
DOME_TEX = IMP+'wos_DendroBurst_Dome.blp'
RING_TEX = IMP+'wos_DendroBurst_Ring.blp'
SIGIL_TEX = IMP+'wos_DendroBurst_Sigil.blp'
GLOW_TEX = IMP+'wos_DendroBurst_Glow.blp'
SPARK_TEX = IMP+'wos_DendroBurst_Spark.blp'
LEAF_TEX = IMP+'wos_DendroBurst_Leaf.blp'

ROOT_R = 200.0
BURST_R = 425.0          # = ErzaCore_BurstRadius in DecorDestroy_and_Erza_Debuff.j
WHITE = (238, 252, 240)
GREEN = (120, 236, 90)
CYAN = (70, 232, 205)

UNSHADED, TWO_SIDED, NO_DEPTH_SET = 0x01, 0x10, 0x80


# ---------------------------------------------------------------- common
def material(filter_mode, shading, tex):
    layer = struct.pack('<IIIIiIf', 28, filter_mode, shading, tex, -1, 0, 1.0)
    body = struct.pack('<iI', 0, 0)+b'LAYS'+struct.pack('<I', 1)+layer
    return struct.pack('<I', len(body)+4)+body


def flat(half, z=0.0):
    v = [(-half, -half, z), (half, -half, z), (half, half, z), (-half, half, z)]
    return v, [(0.0, 1.0), (1.0, 1.0), (1.0, 0.0), (0.0, 0.0)], [(0, 1, 2), (0, 2, 3)]


def card(z, half):  # billboard card in the YZ plane (facing +X)
    v = [(0.0, -half, z-half), (0.0, half, z-half), (0.0, half, z+half), (0.0, -half, z+half)]
    return v, [(0.0, 1.0), (1.0, 1.0), (1.0, 0.0), (0.0, 0.0)], [(0, 1, 2), (0, 2, 3)]


def header(name, ext, seqs, textures):
    chunks = [[b'VERS', bytearray(struct.pack('<I', 800))]]
    chunks.append([b'MODL', bytearray(name.encode().ljust(80, b'\0')+b''.ljust(260, b'\0')+ext+struct.pack('<I', 150))])
    seq_body = bytearray()
    for sname, (s, e), nonloop in seqs:
        seq_body += sname.encode().ljust(80, b'\0')+struct.pack('<IIfIfI', s, e, 0.0, nonloop, 0.0, 0)+ext
    chunks.append([b'SEQS', seq_body])
    texs = bytearray()
    for path in textures:
        texs += struct.pack('<I', 0)+path.encode('latin1').ljust(260, b'\0')+struct.pack('<I', 3)
    chunks.append([b'TEXS', texs])
    return chunks


def geoa(rows):
    out = bytearray()
    for gid, keys in rows:
        body = struct.pack('<fI3fI', 1.0, 0, 1.0, 1.0, 1.0, gid)+track(b'KGAO', keys).pack()
        out += struct.pack('<I', len(body)+4)+body
    return out


def colourize(mask, colour):
    """mask L -> RGB image of the colour scaled by the mask."""
    r, g, b = colour
    return Image.merge('RGB', [mask.point(lambda v, k=k: v*k//255) for k in (r, g, b)])


def add(*imgs):
    out = imgs[0]
    for im in imgs[1:]:
        out = ImageChops.add(out, im)
    return out


# ---------------------------------------------------------------- textures: roots of Irminsul
def roots_texture(size=512, seed=17):
    ss = size*2
    c = ss/2
    rnd = random.Random(seed)
    line = Image.new('L', (ss, ss))
    leaf = Image.new('L', (ss, ss))
    dl, dleaf = ImageDraw.Draw(line), ImageDraw.Draw(leaf)

    def leaf_at(x, y, ang, ln):
        pts = []
        for i in range(13):
            t = i/12
            w = math.sin(math.pi*t)*ln*0.32
            px, py = x+math.cos(ang)*ln*t, y+math.sin(ang)*ln*t
            pts.append((px-math.sin(ang)*w, py+math.cos(ang)*w))
        for i in range(12, -1, -1):
            t = i/12
            w = math.sin(math.pi*t)*ln*0.32
            px, py = x+math.cos(ang)*ln*t, y+math.sin(ang)*ln*t
            pts.append((px+math.sin(ang)*w, py-math.cos(ang)*w))
        dleaf.polygon(pts, fill=255)

    def grow(x, y, ang, length, width, depth):
        steps = max(4, int(length/14))
        seg = length/steps
        curl = rnd.uniform(-0.05, 0.05)
        for i in range(steps):
            ang += rnd.gauss(0, 0.16)+curl
            nx, ny = x+math.cos(ang)*seg, y+math.sin(ang)*seg
            w = max(2.0, width*(1-0.75*i/steps))
            if math.hypot(nx-c, ny-c) > ss*0.47:
                leaf_at(x, y, ang, 26+rnd.random()*14)
                return
            dl.line([(x, y), (nx, ny)], fill=255, width=int(round(w)))
            dl.ellipse([nx-w/2, ny-w/2, nx+w/2, ny+w/2], fill=255)
            x, y = nx, ny
            if depth > 0 and i > 1 and rnd.random() < 0.20:
                side = rnd.choice((-1, 1))
                grow(x, y, ang+side*rnd.uniform(0.45, 0.95), length*rnd.uniform(0.42, 0.6), w*0.7, depth-1)
        leaf_at(x, y, ang, 22+rnd.random()*16)

    mains = 9
    for i in range(mains):
        a = 2*math.pi*i/mains+rnd.uniform(-0.15, 0.15)
        r0 = ss*0.07
        grow(c+math.cos(a)*r0, c+math.sin(a)*r0, a+rnd.uniform(-0.2, 0.2), ss*rnd.uniform(0.36, 0.44), 15, 3)
    # Ley-Line rings: inner seed ring and a thin outer circle with nodes
    for r, w in ((ss*0.075, 7), (ss*0.455, 4)):
        dl.ellipse([c-r, c-r, c+r, c+r], outline=255, width=w)
    for i in range(18):
        a = 2*math.pi*i/18
        x, y = c+math.cos(a)*ss*0.455, c+math.sin(a)*ss*0.455
        dl.ellipse([x-7, y-7, x+7, y+7], fill=255)
    seed_core = Image.new('L', (ss, ss))
    ImageDraw.Draw(seed_core).ellipse([c-ss*0.05, c-ss*0.05, c+ss*0.05, c+ss*0.05], fill=255)

    glow_near = line.filter(ImageFilter.GaussianBlur(10)).point(lambda v: min(255, v*3))
    glow_far = line.filter(ImageFilter.GaussianBlur(28)).point(lambda v: min(255, v*2))
    leaf_glow = leaf.filter(ImageFilter.GaussianBlur(8)).point(lambda v: min(255, v*2))
    seed_glow = seed_core.filter(ImageFilter.GaussianBlur(22)).point(lambda v: min(255, v*2))
    rgb = add(colourize(glow_far, CYAN), colourize(glow_near, GREEN), colourize(leaf, GREEN),
              colourize(leaf_glow, (90, 200, 70)), colourize(seed_glow, WHITE), colourize(line, WHITE))
    alpha = add(line, glow_near.point(lambda v: v*85//100), glow_far.point(lambda v: v*55//100),
                leaf, leaf_glow.point(lambda v: v*6//10), seed_glow)
    img = rgb.convert('RGBA')
    img.putalpha(alpha)
    return img.resize((size, size), Image.Resampling.LANCZOS)


# ---------------------------------------------------------------- textures: burst
def radial(size, fn):
    img = Image.new('RGBA', (size, size))
    px = img.load()
    h = (size-1)/2
    for y in range(size):
        for x in range(size):
            dx, dy = (x-h)/h, (y-h)/h
            px[x, y] = fn(math.hypot(dx, dy), math.atan2(dy, dx))
    return img


def mix(c1, c2, t):
    return tuple(int(c1[i]+(c2[i]-c1[i])*t) for i in range(3))


def dome_texture():
    """u around, v top (0) -> ground rim (1): bright rim, Dendro veins rising up the dome."""
    w, h = 128, 128
    img = Image.new('RGBA', (w, h))
    px = img.load()
    for y in range(h):
        v = y/(h-1)
        for x in range(w):
            u = x/w
            vein = max(0.0, math.cos(2*math.pi*u*8+math.sin(v*7)*0.9))**18*(0.35+0.65*v)
            base = 0.18+0.82*v**2.2
            a = min(1.0, base+vein*0.8)
            col = mix(CYAN, WHITE, min(1.0, v**3+vein*0.6))
            col = mix(GREEN, col, 0.6)
            px[x, y] = (*col, int(255*a))
    return img


def ring_texture():
    def fn(r, a):
        band = math.exp(-((r-0.86)/0.07)**2)
        inner = max(0.0, 1-r)**3*0.35*(r < 0.86)
        sparkle = band*max(0.0, math.cos(a*24))**6*0.4
        al = min(1.0, band+inner+sparkle)
        col = mix(GREEN, WHITE, min(1.0, band**2+sparkle))
        return (*col, int(255*al*(r <= 1.0)))
    return radial(256, fn)


def sigil_texture():
    """Dendro sigil: three leaf petals + circle (the Dendro emblem idea), soft edges."""
    def fn(r, a):
        petal = 0.0
        t = r/0.56
        if 0.0 < t < 1.0:
            for k in range(3):
                d = (a-(math.pi/2+k*2*math.pi/3)+math.pi) % (2*math.pi)-math.pi
                half = 0.17*math.sin(math.pi*t)+1e-6
                edge = 1-abs(d*r)/half
                if edge > 0:
                    vein = 0.5*max(0.0, 1-abs(d*r)/0.012)
                    petal = max(petal, min(1.0, edge*3)*0.75+vein)
        circle = math.exp(-((r-0.9)/0.025)**2)+math.exp(-((r-0.62)/0.02)**2)*0.7
        centre = max(0.0, 1-r/0.18)**2
        al = min(1.0, petal+circle+centre)
        return (*mix(GREEN, WHITE, min(1.0, circle+centre)), int(255*al*(r <= 1.0)))
    return radial(256, fn)


def glow_texture():
    def fn(r, a):
        core = max(0.0, 1-r)**2.2
        rays = max(0.0, math.cos(a*3))**10*max(0.0, 1-r)**1.1*0.7
        al = min(1.0, core+rays)
        return (*mix(GREEN, WHITE, core), int(255*al))
    return radial(128, fn)


def spark_texture():
    def fn(r, a):
        star = max(0.0, 1-r*(1.6-0.9*max(0.0, math.cos(2*a))**8))**2
        al = min(1.0, star+max(0.0, 1-r)**4)
        return (*mix(GREEN, WHITE, al), int(255*al))
    return radial(64, fn)


def leaf_texture():
    s = 64
    img = Image.new('L', (s*2, s*2))
    d = ImageDraw.Draw(img)
    pts = []
    for i in range(25):
        t = i/24
        pts.append((16+96*t, 64-math.sin(math.pi*t)*30))
    for i in range(24, -1, -1):
        t = i/24
        pts.append((16+96*t, 64+math.sin(math.pi*t)*30))
    d.polygon(pts, fill=255)
    vein = Image.new('L', (s*2, s*2))
    ImageDraw.Draw(vein).line([(18, 64), (110, 64)], fill=255, width=4)
    rgb = add(colourize(img, GREEN), colourize(vein, WHITE))
    out = rgb.convert('RGBA')
    out.putalpha(img.filter(ImageFilter.GaussianBlur(1.5)))
    return out.resize((s, s), Image.Resampling.LANCZOS)


# ---------------------------------------------------------------- model: roots aura
R_BIRTH = (0, 600)
R_STAND = (1000, 13000)
R_DEATH = (13500, 14000)


def roots_model():
    roots = flat(ROOT_R, 3.0)
    glow = flat(ROOT_R*1.04, 4.0)
    ext = extent(roots[0]+[(0, 0, 40.0)])
    seqs = [('Birth', R_BIRTH, 1), ('Stand', R_STAND, 0), ('Death', R_DEATH, 1)]
    chunks = header('IrminsulRoots', ext, seqs, [ROOTS_TEX])
    chunks.append([b'MTLS', bytearray(material(2, UNSHADED | TWO_SIDED, 0)+material(3, UNSHADED | TWO_SIDED | NO_DEPTH_SET, 0))])
    chunks.append([b'GEOS', bytearray(geoset(*roots, 0, ext, 3)+geoset(*glow, 1, ext, 3))])
    b0, b1 = R_BIRTH
    s0, s1 = R_STAND
    d0, d1 = R_DEATH
    alpha_roots = [(b0, (0.0,)), (b0+300, (1.0,)), (s0, (1.0,)), (s1, (1.0,)), (d0, (1.0,)), (d1, (0.0,))]
    pulse = [(b0, (0.0,)), (b1, (0.8,))]
    n = 8
    pulse += [(s0+(s1-s0)*i//n, ((0.75 if i % 2 == 0 else 0.25),)) for i in range(n+1)]
    pulse += [(d0, (0.75,)), (d1, (0.0,))]
    chunks.append([b'GEOA', geoa([(0, alpha_roots), (1, pulse)])])
    grow = [(b0, (0.1,)*3), (b0+420, (1.05,)*3), (b1, (1.0,)*3), (s0, (1.0,)*3), (s1, (1.0,)*3),
            (d0, (1.0,)*3), (d1, (1.12,)*3)]
    turn = [(b0, quat_z(-40)), (b1, quat_z(0))]
    turn += [(s0+(s1-s0)*i//4, quat_z(90*i)) for i in range(5)]
    turn += [(d0, quat_z(0)), (d1, quat_z(8))]
    glow_turn = [(b0, quat_z(0)), (b1, quat_z(0))]
    glow_turn += [(s0+(s1-s0)*i//4, quat_z(-90*i)) for i in range(5)]
    glow_turn += [(d0, quat_z(0)), (d1, quat_z(-8))]
    bones = [mdx800.Node('Roots', 0, -1, 0x100, [track(b'KGRT', turn), track(b'KGSC', grow)]),
             mdx800.Node('Glow', 1, -1, 0x100, [track(b'KGRT', glow_turn), track(b'KGSC', grow)])]
    chunks.append([b'BONE', mdx800.pack_bones([[b, -1, -1] for b in bones])])
    chunks.append([b'PIVT', bytearray(struct.pack('<6f', 0, 0, 0, 0, 0, 0))])
    return mdx800.write_chunks(chunks)


# ---------------------------------------------------------------- model: core burst
B_STAND = (0, 100)
B_DEATH = (1000, 2100)


def dome(radius, rings=8, segs=24):
    verts, uvs, faces = [], [], []
    for ri in range(rings+1):
        phi = (math.pi/2)*ri/rings          # 0 = top, pi/2 = ground
        z = radius*math.cos(phi)*0.8         # a little flattened
        r = radius*math.sin(phi)
        for si in range(segs+1):
            a = 2*math.pi*si/segs
            verts.append((r*math.cos(a), r*math.sin(a), z))
            uvs.append((si/segs, ri/rings))
    cols = segs+1
    for ri in range(rings):
        for si in range(segs):
            a = ri*cols+si
            faces += [(a, a+cols, a+1), (a+1, a+cols, a+cols+1)]
    return verts, uvs, faces


def burst_model():
    d0, d1 = B_DEATH
    scale = BURST_R / 275.0
    parts = [dome(BURST_R*0.82), flat(BURST_R, 4.0), flat(BURST_R*0.72, 3.0), card(70.0*scale, 150.0*scale)]
    pts = [p for q in parts for p in q[0]]
    ext = extent(pts+[(BURST_R*1.3, BURST_R*1.3, BURST_R)])
    seqs = [('Stand', B_STAND, 0), ('Death', B_DEATH, 1)]
    chunks = header('DendroCoreBurst', ext, seqs, [DOME_TEX, RING_TEX, SIGIL_TEX, GLOW_TEX, SPARK_TEX, LEAF_TEX])
    add_mat = UNSHADED | TWO_SIDED | NO_DEPTH_SET
    chunks.append([b'MTLS', bytearray(b''.join(material(3, add_mat, t) for t in range(4)))])
    chunks.append([b'GEOS', bytearray(b''.join(geoset(*q, i, ext, 2) for i, q in enumerate(parts)))])
    hide = [(B_STAND[0], (0.0,)), (B_STAND[1], (0.0,))]
    chunks.append([b'GEOA', geoa([
        (0, hide+[(d0, (0.0,)), (d0+60, (1.0,)), (d0+280, (0.8,)), (d0+700, (0.0,)), (d1, (0.0,))]),
        (1, hide+[(d0, (1.0,)), (d0+500, (0.85,)), (d0+900, (0.0,)), (d1, (0.0,))]),
        (2, hide+[(d0, (0.0,)), (d0+120, (1.0,)), (d0+600, (0.7,)), (d0+1050, (0.0,)), (d1, (0.0,))]),
        (3, hide+[(d0, (1.0,)), (d0+160, (1.0,)), (d0+450, (0.0,)), (d1, (0.0,))]),
    ])])
    one = [(B_STAND[0], (1.0,)*3), (B_STAND[1], (1.0,)*3)]
    bones = [
        mdx800.Node('Dome', 0, -1, 0x100, [track(b'KGSC', one+[(d0, (0.15,)*3), (d0+250, (1.0,)*3), (d0+700, (1.08,)*3)])]),
        mdx800.Node('Ring', 1, -1, 0x100, [track(b'KGSC', one+[(d0, (0.08,)*3), (d0+350, (1.0,)*3), (d0+900, (1.06,)*3)])]),
        mdx800.Node('Sigil', 2, -1, 0x100, [track(b'KGSC', one+[(d0, (0.5,)*3), (d0+300, (1.0,)*3), (d1, (1.05,)*3)]),
                                           track(b'KGRT', [(B_STAND[0], quat_z(0)), (d0, quat_z(0)), (d1, quat_z(70))])]),
        mdx800.Node('Flash', 3, -1, 0x100 | 0x8, [track(b'KGSC', one+[(d0, (0.3,)*3), (d0+150, (1.5,)*3), (d0+450, (0.6,)*3)])]),
    ]
    chunks.append([b'BONE', mdx800.pack_bones([[b, -1, -1] for b in bones])])

    def burst(rate, span=70):
        return track(b'KP2E', [(B_STAND[0], (0.0,)), (d0, (rate,)), (d0+span, (0.0,)), (d1, (0.0,))], interp=0)
    green = [(0.8, 1.0, 0.75), (0.5, 1.0, 0.45), (0.35, 0.85, 0.4)]
    emitters = [
        # sparks fly over the hemisphere up to the AoE edge
        pre2('Sparks', 4, 4, speed=BURST_R*2.1, variation=0.3, latitude=80.0, gravity=BURST_R*1.6, life=0.55,
             rate=0.0, area=20.0*scale, colours=green, alphas=(255, 210, 0), sizes=(34.0*scale, 22.0*scale, 6.0*scale), tracks=[burst(1100)]),
        # leaves thrown out, slower, falling
        pre2('Leaves', 5, 5, speed=BURST_R*1.3, variation=0.35, latitude=75.0, gravity=BURST_R*0.9, life=0.95,
             rate=0.0, area=30.0*scale, colours=[(1.0, 1.0, 1.0)]*3, alphas=(255, 230, 0), sizes=(30.0*scale, 26.0*scale, 10.0*scale),
             tracks=[burst(420, 90)]),
        # motes rising over the whole area
        pre2('Motes', 6, 4, speed=170.0*scale, variation=0.5, latitude=15.0, gravity=-40.0*scale, life=0.9,
             rate=0.0, area=BURST_R*1.5, colours=green, alphas=(0, 230, 0), sizes=(18.0*scale, 26.0*scale, 8.0*scale),
             tracks=[burst(900, 110)]),
    ]
    chunks.append([b'PRE2', bytearray(b''.join(emitters))])
    chunks.append([b'PIVT', bytearray(b''.join(struct.pack('<3f', 0, 0, z*scale) for z in (0, 0, 0, 70, 10, 20, 0)))])
    return mdx800.write_chunks(chunks)


# ---------------------------------------------------------------- files
def images():
    return {ROOTS_TEX: roots_texture(), DOME_TEX: dome_texture(), RING_TEX: ring_texture(),
            SIGIL_TEX: sigil_texture(), GLOW_TEX: glow_texture(), SPARK_TEX: spark_texture(), LEAF_TEX: leaf_texture()}


def files():
    out = {IMP+ROOT_MODEL: roots_model(), IMP+BURST_MODEL: burst_model()}
    for name, img in images().items():
        out[name] = blp_encode(img, alpha_bits=8, quality=90)
    return out


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--install', action='store_true')
    ap.add_argument('--packet', type=Path, help='also write a MAIN packet (files/ + manifest.json) for '
                    'install_frostnova_release_assets.py --packet')
    args = ap.parse_args()
    out = ROOT/'_build/nahida_g_roots_burst'
    out.mkdir(parents=True, exist_ok=True)
    data = files()
    for name, blob in data.items():
        (out/name.split(BS)[-1]).write_bytes(blob)
    for name, img in images().items():
        img.save(out/(name.split(BS)[-1][:-4]+'.png'))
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
    if args.packet:
        rows = []
        for name, blob in sorted(data.items()):
            target = args.packet/'files'/name.replace(BS, '/')
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_bytes(blob)
            rows.append({'path': name, 'sha256': hashlib.sha256(blob).hexdigest()})
        (args.packet/'manifest.json').write_text(json.dumps({'imports': rows}, indent=1), 'utf8')
        print('packet', args.packet)


if __name__ == '__main__':
    main()
