"""Nahida auto-attack missile (2026-11-17): wos_NahidaAttack.mdx, MDX v800 built from scratch.

Theme: her normal attack in the Genshin Impact wiki is a Dendro catalyst bolt; the look reuses the textures of
her W (Tri-Karma clover / spark / sprout / flash), the Dendro Core glow and the green star of the TEST packet:
  * Core    - billboard: soft Dendro glow + white-green spark star, pulses (Stand);
  * Clover  - flat Tri-Karma clover sigil under the bolt, spins around Z (2 turns per Stand loop);
  * Leaves  - two Tri-Karma sprouts orbit the flight axis (X) like a helix, billboarded;
  * Trails  - PRE2 green stars left in the world behind the bolt + a few sprouts falling off;
  * Death   - 0.5 s: flash star grows, the clover opens wide and fades, burst of sparks.
Missile axes: X = flight direction, Z = up, origin = missile position.

    python tools/build_nahida_attack.py [out_dir]   - writes the model for a quick look
Called by tools/build_nahida_assets.py (files()); the model is also written straight into assets/NahidaTest.
"""
from pathlib import Path
import math
import struct
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
import mdx800  # noqa: E402

mdx800.TRACK_SIZES.setdefault(b'KP2E', 1)
mdx800.TRACK_SIZES.setdefault(b'KP2V', 1)

ROOT = Path(__file__).resolve().parents[1]
BS = '\\'
MODEL = f'war3mapImported{BS}wos_NahidaAttack.mdx'
TEXTURES = [f'war3mapImported{BS}{n}.blp' for n in (
    'wos_NahidaW_TriKarma_Spark',   # 0
    'wos_Dendro_CoreGlow',          # 1
    'wos_NahidaW_TriKarma_Clover',  # 2
    'wos_NahidaW_TriKarma_Sprout',  # 3
    'wos_NahidaW_TriKarma_Flash',   # 4
    'wos_green_star',               # 5
)]

STAND = (0, 1200)
DEATH = (2000, 2500)
SEQS = [('Stand', STAND, 0), ('Death', DEATH, 1)]
LEAF_R = 24.0        # orbit radius of the sprouts around the flight axis


def track(tag, keys, interp=1):
    return mdx800.Track(tag, interp, -1, [[t, v, None, None] for t, v in keys])


def q_axis(axis, deg):
    a = math.radians(deg)/2
    s = math.sin(a)
    return tuple(s if i == axis else 0.0 for i in range(3))+(math.cos(a),)


def spin(axis, turns, steps_per_turn=4, sign=1):
    s0, s1 = STAND
    n = turns*steps_per_turn
    keys = [(s0+(s1-s0)*i//n, q_axis(axis, sign*360.0*i/steps_per_turn)) for i in range(n+1)]
    keys += [(DEATH[0], q_axis(axis, 0)), (DEATH[1], q_axis(axis, sign*120))]
    return track(b'KGRT', keys)


def scale(stand, death):
    s0, s1 = STAND
    keys = [(s0+(s1-s0)*i//len(stand), (v,)*3) for i, v in enumerate(stand)] + [(s1, (stand[0],)*3)]
    keys += [(DEATH[0]+(DEATH[1]-DEATH[0])*i//(len(death)-1), (v,)*3) for i, v in enumerate(death)]
    return track(b'KGSC', keys)


def alpha(stand, death):
    keys = [(STAND[0], (stand,)), (STAND[1], (stand,))]
    keys += [(DEATH[0]+(DEATH[1]-DEATH[0])*i//(len(death)-1), (v,)) for i, v in enumerate(death)]
    return track(b'KGAO', keys)


# ---------------------------------------------------------------- geometry
def quad(center, size, plane):
    cx, cy, cz = center
    h = size/2
    if plane == 'YZ':      # billboard plane (faces +X)
        v = [(cx, cy-h, cz-h), (cx, cy+h, cz-h), (cx, cy+h, cz+h), (cx, cy-h, cz+h)]
        n = (1.0, 0.0, 0.0)
    else:                  # XY, flat on the ground plane of the missile
        v = [(cx-h, cy-h, cz), (cx+h, cy-h, cz), (cx+h, cy+h, cz), (cx-h, cy+h, cz)]
        n = (0.0, 0.0, 1.0)
    uv = [(0.0, 1.0), (1.0, 1.0), (1.0, 0.0), (0.0, 0.0)]
    return v, uv, [(0, 1, 2), (0, 2, 3)], n


def extent(points):
    mn = [min(p[i] for p in points) for i in range(3)]
    mx = [max(p[i] for p in points) for i in range(3)]
    radius = max(math.sqrt(sum(c*c for c in p)) for p in points)
    return struct.pack('<7f', radius, *mn, *mx)


def geoset(q, material, bone, ext):
    verts, uvs, faces, n = q

    def arr(tag, rows):
        return tag+struct.pack('<I', len(rows))+b''.join(rows)
    idx = [struct.pack('<H', v) for f in faces for v in f]
    body = b''.join((
        arr(b'VRTX', [struct.pack('<3f', *v) for v in verts]),
        arr(b'NRMS', [struct.pack('<3f', *n) for _ in verts]),
        arr(b'PTYP', [struct.pack('<I', 4)]),
        arr(b'PCNT', [struct.pack('<I', len(idx))]),
        arr(b'PVTX', idx),
        arr(b'GNDX', [b'\0']*len(verts)),
        arr(b'MTGC', [struct.pack('<I', 1)]),
        arr(b'MATS', [struct.pack('<I', bone)]),
        struct.pack('<III', material, 0, 0), ext, struct.pack('<I', len(SEQS)), ext*len(SEQS),
        b'UVAS'+struct.pack('<I', 1),
        arr(b'UVBS', [struct.pack('<2f', *uv) for uv in uvs]),
    ))
    return struct.pack('<I', len(body)+4)+body


def material(tex):
    # additive, unshaded | two sided | no depth set
    layer = struct.pack('<IIIIiIf', 28, 3, 0x01 | 0x10 | 0x80, tex, -1, 0, 1.0)
    body = struct.pack('<iI', 0, 0)+b'LAYS'+struct.pack('<I', 1)+layer
    return struct.pack('<I', len(body)+4)+body


# ---------------------------------------------------------------- particles
def pre2(name, oid, tex, *, speed, variation, latitude, gravity, life, rate, area, colours, alphas, sizes,
         tracks, flags=0x1000 | 0x8000):
    node = mdx800.Node(name, oid, -1, flags, []).pack()
    body = bytearray(node)
    body += struct.pack('<6f', speed, variation, latitude, gravity, life, rate)
    body += struct.pack('<2f', area, area)
    body += struct.pack('<IIII', 1, 1, 1, 0)            # filter Additive, rows, columns, head
    body += struct.pack('<2f', 0.0, 0.5)                # tail length, middle time
    for c in colours:                                   # neutral-ish greens: RGB/BGR order does not matter much
        body += struct.pack('<3f', *c)
    body += bytes(alphas)
    body += struct.pack('<3f', *sizes)
    body += struct.pack('<12I', 0, 0, 1, 0, 0, 1, 0, 0, 1, 0, 0, 1)
    body += struct.pack('<IIiI', tex, 0, 0, 0)          # texture, squirt, priority plane, replaceable id
    for tr in tracks:
        body += tr.pack()
    return struct.pack('<I', len(body)+4)+body


def visible_in_stand():
    return track(b'KP2V', [(STAND[0], (1.0,)), (STAND[1], (1.0,)), (DEATH[0], (0.0,)), (DEATH[1], (0.0,))], interp=0)


def burst_rate():
    return track(b'KP2E', [(STAND[0], (0.0,)), (DEATH[0], (520.0,)), (DEATH[0]+70, (0.0,)), (DEATH[1], (0.0,))], interp=0)


# ---------------------------------------------------------------- model
def model():
    leaf_x = -4.0
    pivots = [(0.0, 0.0, 0.0),            # 0 Core
              (0.0, 0.0, -4.0),           # 1 Clover
              (0.0, 0.0, 0.0),            # 2 Orbit
              (leaf_x, LEAF_R, 0.0),      # 3 LeafA
              (leaf_x, -LEAF_R, 0.0),     # 4 LeafB
              (0.0, 0.0, 0.0),            # 5 Flash
              (-8.0, 0.0, 0.0),           # 6 TrailStars
              (-6.0, 0.0, 0.0),           # 7 TrailLeaves
              (0.0, 0.0, 0.0)]            # 8 Burst
    # geoset: (quad, material(texture), bone)
    parts = [(quad(pivots[0], 84, 'YZ'), 1, 0),     # glow
             (quad(pivots[0], 52, 'YZ'), 0, 0),     # spark
             (quad(pivots[1], 74, 'XY'), 2, 1),     # clover sigil
             (quad(pivots[3], 28, 'YZ'), 3, 3),     # sprout A
             (quad(pivots[4], 28, 'YZ'), 3, 4),     # sprout B
             (quad(pivots[5], 100, 'YZ'), 4, 5)]    # death flash
    pts = [v for (q, _, _) in parts for v in q[0]]
    ext = extent([(x*1.6, y*1.6, z*1.6+(8 if z >= 0 else -8)) for x, y, z in pts])

    chunks = [[b'VERS', bytearray(struct.pack('<I', 800))]]
    chunks.append([b'MODL', bytearray(b'NahidaAttack'.ljust(80, b'\0')+b''.ljust(260, b'\0')+ext+struct.pack('<I', 150))])
    seq_body = bytearray()
    for name, (s, e), nonloop in SEQS:
        seq_body += name.encode().ljust(80, b'\0')+struct.pack('<IIfIfI', s, e, 0.0, nonloop, 0.0, 0)+ext
    chunks.append([b'SEQS', seq_body])
    texs = bytearray()
    for path in TEXTURES:
        texs += struct.pack('<I', 0)+path.encode('latin1').ljust(260, b'\0')+struct.pack('<I', 3)
    chunks.append([b'TEXS', texs])
    chunks.append([b'MTLS', bytearray(b''.join(material(t) for t in range(5)))])
    chunks.append([b'GEOS', bytearray(b''.join(geoset(q, m, b, ext) for q, m, b in parts))])

    # geoset alpha: stand value, death keys
    fades = [(0.95, (0.95, 1.0, 0.0)),          # glow flares then gone
             (1.0, (1.0, 0.9, 0.0)),            # spark
             (0.85, (0.85, 0.6, 0.0)),          # clover
             (0.95, (0.6, 0.0, 0.0)),           # sprout A
             (0.95, (0.6, 0.0, 0.0)),           # sprout B
             (0.0, (1.0, 0.85, 0.0))]           # flash only on death
    geoa = bytearray()
    for gid, (st, de) in enumerate(fades):
        body = struct.pack('<fI3fI', 1.0, 0, 1.0, 1.0, 1.0, gid)+alpha(st, de).pack()
        geoa += struct.pack('<I', len(body)+4)+body
    chunks.append([b'GEOA', geoa])

    bill = 0x100 | 0x8
    bones = [
        mdx800.Node('Core', 0, -1, bill, [scale((1.0, 1.14, 0.94, 1.1), (1.0, 1.55, 1.9))]),
        mdx800.Node('Clover', 1, -1, 0x100, [spin(2, 2), scale((1.0, 1.06, 1.0, 1.06), (1.0, 1.7, 2.2))]),
        mdx800.Node('Orbit', 2, -1, 0x100, [spin(0, 3, sign=-1)]),
        mdx800.Node('LeafA', 3, 2, bill, [scale((1.0, 0.85, 1.0, 0.85), (1.0, 1.4, 0.4))]),
        mdx800.Node('LeafB', 4, 2, bill, [scale((0.85, 1.0, 0.85, 1.0), (1.0, 1.4, 0.4))]),
        mdx800.Node('Flash', 5, -1, bill, [scale((0.3, 0.3, 0.3, 0.3), (0.35, 1.15, 1.45))]),
    ]
    chunks.append([b'BONE', mdx800.pack_bones([[n, -1, -1] for n in bones])])

    green = [(0.75, 1.0, 0.6), (0.55, 1.0, 0.4), (0.35, 0.8, 0.3)]
    emitters = [
        pre2('TrailStars', 6, 5, speed=0.0, variation=0.0, latitude=0.0, gravity=0.0, life=0.42, rate=60.0,
             area=6.0, colours=green, alphas=(230, 150, 0), sizes=(30.0, 18.0, 5.0), tracks=[visible_in_stand()]),
        pre2('TrailLeaves', 7, 3, speed=24.0, variation=0.6, latitude=180.0, gravity=70.0, life=0.6, rate=10.0,
             area=10.0, colours=[(1.0, 1.0, 1.0)]*3, alphas=(220, 170, 0), sizes=(18.0, 14.0, 6.0),
             tracks=[visible_in_stand()]),
        pre2('Burst', 8, 0, speed=260.0, variation=0.45, latitude=180.0, gravity=0.0, life=0.32, rate=0.0,
             area=4.0, colours=green, alphas=(255, 180, 0), sizes=(26.0, 16.0, 3.0), tracks=[burst_rate()]),
    ]
    chunks.append([b'PRE2', bytearray(b''.join(emitters))])
    chunks.append([b'PIVT', bytearray(b''.join(struct.pack('<3f', *p) for p in pivots))])
    return mdx800.write_chunks(chunks)


def files():
    """archive name -> bytes (textures come from the W / Dendro packet, already imported)."""
    return {MODEL: model()}


if __name__ == '__main__':
    out = Path(sys.argv[1] if len(sys.argv) > 1 else ROOT/'_build/nahida_attack_preview')
    out.mkdir(parents=True, exist_ok=True)
    for name, data in files().items():
        (out/name.split(BS)[-1]).write_bytes(data)
    print('written', out)
