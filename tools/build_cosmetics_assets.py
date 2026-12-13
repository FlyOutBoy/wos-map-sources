"""09.12e: cosmetics, achievements and train warning assets (pure Python, no PIL).

Writes assets/Cosmetics/war3mapImported/:
  wos_cos_santahat.mdx/.blp   New Year Hat (attach "head"), achievement Snowball Sniper
  wos_cos_prev_*.blp          STYLES card previews (aura I/II, flame aura, hat)
  wos_cos_locked.blp          lock veil over a closed card
  wos_ach_fill(_done).blp     achievement row progress bar, wos_ach_winter.blp row icon
  wos_ui_train(_hot).blp, wos_ui_train_track.blp   10 s train warning under Train kills
Installed into the map by tools/install_project_assets.py (assets/Cosmetics source).

    python tools/build_cosmetics_assets.py
"""
from pathlib import Path
import math
import random
import struct
import sys

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'tools'))
from build_ui_motion_assets import blp1  # noqa: E402
import mdx800  # noqa: E402

OUT = ROOT / 'assets/Cosmetics/war3mapImported'
HAT_TEX = 'war3mapImported\\wos_cos_santahat.blp'

# ------------------------------------------------------------------ raster
GOLD = (255, 211, 107)
STEEL = (222, 230, 240)
DARK = (34, 40, 50)


def mix(a, b, t):
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(len(a)))


def over(dst, src):
    """(r, g, b, a) straight alpha, a in 0..1."""
    sa = src[3]
    if sa <= 0.0:
        return dst
    da = dst[3] * (1.0 - sa)
    a = sa + da
    if a <= 0.0:
        return (0.0, 0.0, 0.0, 0.0)
    return tuple((src[i] * sa + dst[i] * da) / a for i in range(3)) + (a,)


def render(width, height, shade, ss=3):
    rows = []
    for y in range(height):
        row = []
        for x in range(width):
            acc = [0.0, 0.0, 0.0, 0.0]
            for sy in range(ss):
                for sx in range(ss):
                    r, g, b, a = shade(x + (sx + 0.5) / ss, y + (sy + 0.5) / ss)
                    acc[0] += r * a
                    acc[1] += g * a
                    acc[2] += b * a
                    acc[3] += a
            n = ss * ss
            if acc[3] > 0.0:
                row.append((acc[0] / acc[3], acc[1] / acc[3], acc[2] / acc[3], 255.0 * acc[3] / n))
            else:
                row.append((0.0, 0.0, 0.0, 0.0))
        rows.append(row)
    return rows


def sd_circle(x, y, cx, cy, r):
    return math.hypot(x - cx, y - cy) - r


def sd_box(x, y, x0, y0, x1, y1, radius=0.0):
    cx, cy = (x0 + x1) * 0.5, (y0 + y1) * 0.5
    hx, hy = (x1 - x0) * 0.5 - radius, (y1 - y0) * 0.5 - radius
    qx, qy = abs(x - cx) - hx, abs(y - cy) - hy
    return math.hypot(max(qx, 0.0), max(qy, 0.0)) + min(max(qx, qy), 0.0) - radius


def sd_poly(x, y, pts):
    d = float('inf')
    inside = False
    n = len(pts)
    for i in range(n):
        ax, ay = pts[i]
        bx, by = pts[(i + 1) % n]
        ex, ey = bx - ax, by - ay
        t = max(0.0, min(1.0, ((x - ax) * ex + (y - ay) * ey) / (ex * ex + ey * ey)))
        d = min(d, math.hypot(x - ax - ex * t, y - ay - ey * t))
        if (ay > y) != (by > y) and x < ax + (y - ay) * ex / (ey or 1e-9):
            inside = not inside
    return -d if inside else d


def sd_segment(x, y, ax, ay, bx, by, r):
    ex, ey = bx - ax, by - ay
    t = max(0.0, min(1.0, ((x - ax) * ex + (y - ay) * ey) / (ex * ex + ey * ey)))
    return math.hypot(x - ax - ex * t, y - ay - ey * t) - r


def write(name, data):
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / name).write_bytes(data)
    print((OUT / name).relative_to(ROOT).as_posix(), len(data))


# ------------------------------------------------------------------ train warning
TRAIN_W, TRAIN_H = 128, 64


def train_shade(hot):
    body = (236, 96, 84) if hot else STEEL
    trim = (255, 236, 170) if hot else GOLD
    light = (255, 250, 220)

    def shapes(x, y):
        # (sdf, colour) bottom -> top
        return [
            (sd_box(x, y, 10, 41, 114, 47, 1.5), mix(DARK, body, 0.35)),                      # frame
            (sd_poly(x, y, [(104, 40), (121, 55), (104, 55)]), mix(DARK, body, 0.55)),           # cowcatcher
            (sd_box(x, y, 38, 21, 110, 44, 10), body),                                            # boiler
            (sd_box(x, y, 84, 7, 97, 24, 1.5), mix(DARK, body, 0.45)),                           # chimney
            (sd_box(x, y, 81, 4, 100, 10, 2), mix(DARK, body, 0.30)),                            # chimney cap
            (sd_circle(x, y, 64, 21, 5.5), trim),                                                 # dome
            (sd_box(x, y, 12, 11, 45, 44, 2), body),                                              # cab
            (sd_box(x, y, 7, 6, 49, 12, 2.5), mix(DARK, body, 0.40)),                            # roof
            (sd_box(x, y, 19, 16, 37, 27, 2), mix(trim, light, 0.35)),                           # cab window
            (sd_box(x, y, 50, 31, 106, 34, 1.5), trim),                                           # boiler stripe
            (sd_circle(x, y, 111, 28, 4.2), light),                                               # headlight
            (sd_circle(x, y, 30, 48, 7.5), DARK),                                                 # driving wheels
            (sd_circle(x, y, 52, 48, 7.5), DARK),
            (sd_circle(x, y, 74, 48, 7.5), DARK),
            (sd_circle(x, y, 97, 50, 5.5), DARK),                                                 # front wheel
            (sd_circle(x, y, 30, 48, 2.3), trim),
            (sd_circle(x, y, 52, 48, 2.3), trim),
            (sd_circle(x, y, 74, 48, 2.3), trim),
            (sd_segment(x, y, 30, 47, 74, 47, 1.3), trim),                                        # connecting rod
        ]

    def shade(x, y):
        best = None
        union = float('inf')
        for d, colour in shapes(x, y):
            union = min(union, d)
            if d < 0.0:
                best = colour
        if best is not None:
            # soft top light on the metal
            k = 0.82 + 0.18 * max(0.0, min(1.0, 1.0 - y / TRAIN_H))
            return (best[0] * k + 255 * (1 - k) * 0.25, best[1] * k + 255 * (1 - k) * 0.25,
                    best[2] * k + 255 * (1 - k) * 0.25, 1.0)
        if union < 2.4:
            return DARK + (0.85,)                                                                 # outline
        glow = 0.0
        if hot:
            glow = max(0.0, 1.0 - max(0.0, union - 2.4) / 7.0) * 0.45
        hl = math.hypot(x - 113, y - 28)
        cone = 0.0
        if x > 113 and abs(y - 28) < (x - 113) * 0.35 + 3:
            cone = 0.30 * max(0.0, 1.0 - (x - 113) / 15.0)
        a = max(glow, cone, max(0.0, 1.0 - hl / 9.0) * 0.5)
        return ((255, 120, 90) if glow > cone else light) + (a,)
    return shade


TRACK_W, TRACK_H = 512, 64
RAIL_Y = 0.85 * TRACK_H          # train wheels sit here (TrainWarning.j: train offset 0)
MARK_X = 492.0                   # start marker (TrainWarning.j WTW_MARK = 0.007 of 0.104)


def track_shade(x, y):
    fade = max(0.0, min(1.0, x / 70.0))
    c = (0.0, 0.0, 0.0, 0.0)
    if x < MARK_X - 4 and int(x) % 22 < 5 and abs(y - RAIL_Y) < 7.5:
        c = over(c, (150, 140, 120, 0.55 * fade))                                                 # sleepers
    rail = abs(y - RAIL_Y) - 2.6
    if x < MARK_X and rail < 1.6:
        c = over(c, DARK + (0.75 * fade,))
    if x < MARK_X and rail < 0.0:
        c = over(c, (214, 206, 186, 0.95 * fade))
    # marker: post + pennant + glowing stop dot
    if sd_box(x, y, MARK_X - 2, 8, MARK_X + 2, RAIL_Y + 3, 1.0) < 0.0:
        c = over(c, GOLD + (1.0,))
    elif sd_box(x, y, MARK_X - 2, 8, MARK_X + 2, RAIL_Y + 3, 1.0) < 1.6:
        c = over(c, DARK + (0.8,))
    flag = sd_poly(x, y, [(MARK_X - 2, 8), (MARK_X - 20, 15), (MARK_X - 2, 22)])
    if flag < 0.0:
        c = over(c, (255, 120, 96, 1.0))
    elif flag < 1.6:
        c = over(c, DARK + (0.8,))
    dot = math.hypot(x - MARK_X, y - RAIL_Y)
    if dot < 11.0:
        c = over(c, GOLD + (0.45 * (1.0 - dot / 11.0),))
    return c


# ------------------------------------------------------------------ previews (128 x 128)
P = 128


def preview_bg(x, y):
    d = math.hypot(x - P * 0.5, y - P * 0.58) / (P * 0.75)
    return mix((26, 32, 44), (8, 10, 15), min(1.0, d)) + (1.0,)


def ring_glow(x, y, cx, cy, rx, ry, width):
    e = math.hypot((x - cx) / rx, (y - cy) / ry)
    return math.exp(-((e - 1.0) * rx / width) ** 2)


def aura_preview(inner, outer, seed, double=False):
    rnd = random.Random(seed)
    sparks = [(rnd.uniform(26, 102), rnd.uniform(30, 92), rnd.uniform(1.0, 2.4)) for _ in range(18)]

    def shade(x, y):
        c = preview_bg(x, y)
        g = ring_glow(x, y, 64, 88, 46, 17, 5.0)
        if double:
            g = max(g, 0.8 * ring_glow(x, y, 64, 88, 32, 11.5, 3.2))
        g2 = ring_glow(x, y, 64, 88, 46, 17, 16.0) * 0.45
        c = over(c, outer + (min(1.0, g2),))
        c = over(c, mix(outer, inner, 0.6) + (min(1.0, g),))
        # rising light inside the ring
        if abs(x - 64) < 46:
            col = math.exp(-((x - 64) / 30.0) ** 2) * max(0.0, (y - 26) / 62.0) ** 2 * (1.0 if y < 88 else 0.0)
            c = over(c, outer + (0.35 * col,))
        for sx, sy, sr in sparks:
            d = math.hypot(x - sx, y - sy)
            if d < sr * 2.2:
                c = over(c, inner + (max(0.0, 1.0 - d / (sr * 2.2)),))
        return c
    return shade


def flame_preview():
    def shade(x, y):
        c = preview_bg(x, y)
        g = ring_glow(x, y, 64, 92, 44, 15, 6.0)
        c = over(c, (255, 120, 30, min(1.0, ring_glow(x, y, 64, 92, 44, 15, 18.0) * 0.5)))
        c = over(c, (255, 190, 70, g))
        # flame tongues around the ring, taller at the back
        for i in range(11):
            a = math.pi * 2 * i / 11 + 0.3
            fx = 64 + 44 * math.cos(a)
            fy = 92 + 15 * math.sin(a)
            h = 26 + 14 * (0.5 - 0.5 * math.sin(a)) + (i % 3) * 5
            if fy - h < y < fy and abs(x - fx) < 7:
                t = (fy - y) / h
                w = 6.5 * (1.0 - t) ** 0.8 * (1.0 + 0.25 * math.sin(t * 9 + i))
                d = abs(x - fx - 2.5 * math.sin(t * 5 + i)) - w
                if d < 0.0:
                    col = mix((255, 230, 140), (255, 70, 20), t)
                    c = over(c, col + (min(1.0, -d / 1.5) * (1.0 - t * 0.6),))
        return c
    return shade


def hat_profile(x, y, scale=1.0, ox=0.0, oy=0.0):
    """Side view of the hat for previews: (part, sdf) list."""
    x = (x - ox) / scale
    y = (y - oy) / scale
    cone = sd_poly(x, y, [(26, 92), (102, 92), (88, 58), (70, 34), (46, 26), (30, 30), (44, 40), (52, 58)])
    band = sd_box(x, y, 20, 84, 108, 104, 10)
    pom = sd_circle(x, y, 29, 32, 10)
    return cone * scale, band * scale, pom * scale


def hat_preview(x, y):
    c = preview_bg(x, y)
    cone, band, pom = hat_profile(x, y, 0.95, 3, 6)
    union = min(cone, band, pom)
    if union < 2.0 and union >= 0.0:
        c = over(c, DARK + (0.9,))
    if cone < 0.0:
        fold = 0.5 + 0.5 * math.sin(x * 0.22 + y * 0.05)
        c = over(c, mix((150, 20, 28), (222, 46, 52), 0.55 + 0.45 * fold * (1.0 - y / P)) + (1.0,))
    if band < 0.0 or pom < 0.0:
        n = random.Random(int(x * 3) * 977 + int(y * 3)).random()
        c = over(c, mix((214, 222, 232), (255, 255, 255), n) + (1.0,))
    return c


def snowflake_icon(x, y):
    c = mix((22, 52, 96), (8, 20, 44), min(1.0, math.hypot(x - 32, y - 26) / 44.0)) + (1.0,)
    dx, dy = x - 32, y - 32
    r = math.hypot(dx, dy)
    ang = math.atan2(dy, dx)
    k = (ang + math.pi) % (math.pi / 3) - math.pi / 6
    px, py = r * math.cos(k), r * math.sin(k)
    d = abs(py) - 1.6 if px < 23 else math.hypot(px - 23, py) - 1.6
    for bx in (10.0, 16.0):                                                                       # branches
        for s in (1, -1):
            d = min(d, sd_segment(px, py, bx, 0, bx + 5.5, s * 5.5, 1.3))
    d = min(d, r - 3.2)
    if d < 0.0:
        c = over(c, (236, 246, 255, 1.0))
    elif d < 1.2:
        c = over(c, (150, 200, 255, 0.6))
    edge = sd_box(x, y, 0.5, 0.5, 63.5, 63.5, 6)
    if edge > -2.0:
        c = over(c, GOLD + (0.85 if edge < 0.0 else 0.0,))
    return c


def lock_veil(x, y):
    c = (6, 8, 12, 0.58)
    cx, cy = 64, 66
    arc = abs(math.hypot(x - cx, y - (cy - 8)) - 11.5) - 3.2 if y <= cy - 8 else float('inf')
    legs = min(sd_box(x, y, cx - 14.7, cy - 8, cx - 8.3, cy + 2, 0), sd_box(x, y, cx + 8.3, cy - 8, cx + 14.7, cy + 2, 0))
    shackle = min(arc, legs)
    body = sd_box(x, y, cx - 19, cy, cx + 19, cy + 28, 4)
    key = min(sd_circle(x, y, cx, cy + 11, 4.0), sd_box(x, y, cx - 1.8, cy + 11, cx + 1.8, cy + 21, 0.8))
    union = min(shackle, body)
    if union < 2.0:
        c = over(c, DARK + (0.9,))
    if shackle < 0.0:
        c = over(c, (190, 196, 206, 1.0))
    if body < 0.0:
        c = over(c, mix((255, 222, 140), (196, 150, 70), (y - cy) / 28.0) + (1.0,))
    if key < 0.0 and body < 0.0:
        c = over(c, DARK + (1.0,))
    return c


def fill_bar(colour, edge_alpha):
    def shade(x, y):
        t = x / 256.0
        a = 0.10 + 0.30 * t
        v = abs(y - 16) / 16.0
        a *= 1.0 - 0.35 * v * v
        c = colour + (a,)
        if x > 250:
            c = over(c, mix(colour, (255, 255, 255), 0.5) + (edge_alpha,))
        return c
    return shade


# ------------------------------------------------------------------ hat model
BASE_Z = -3.0
RIM = 13.0


def hat_path(t):
    s = math.sin(t * math.pi * 0.62) / math.sin(math.pi * 0.62)
    return -17.0 * t ** 2.2, BASE_Z + 1.5 + 28.0 * s


def hat_mesh():
    verts, uvs, faces = [], [], []
    rings, segs = 14, 20
    cols = segs + 1
    # red cone, leaning back (-X) and drooping at the tip
    for k in range(rings + 1):
        t = k / rings
        cx, cz = hat_path(t)
        nx, nz = hat_path(min(1.0, t + 0.02))
        px, pz = hat_path(max(0.0, t - 0.02))
        tx, tz = nx - px, nz - pz
        ln = math.hypot(tx, tz) or 1.0
        ax, az = tz / ln, -tx / ln
        r = (RIM - 0.4) * (1.0 - t) ** 0.85 + 0.9
        for s in range(cols):
            a = 2 * math.pi * s / segs
            ca, sa = math.cos(a), math.sin(a)
            verts.append((cx + r * ca * ax, r * sa, cz + r * ca * az))
            uvs.append((0.02 + 0.46 * s / segs, 0.95 - 0.90 * t))
    for k in range(rings):
        for s in range(segs):
            a = k * cols + s
            b, c = a + 1, a + cols
            faces += [(a, b, c), (b, c + 1, c)]
    # white fur band
    base = len(verts)
    tube, around = 9, 24
    tcols = around + 1
    for j in range(tube + 1):
        psi = 2 * math.pi * j / tube
        for i in range(tcols):
            phi = 2 * math.pi * i / around
            rr = RIM + 0.6 + 3.3 * math.cos(psi)
            verts.append((rr * math.cos(phi), rr * math.sin(phi), BASE_Z + 1.2 + 3.3 * math.sin(psi)))
            uvs.append((0.52 + 0.46 * i / around, 0.05 + 0.90 * j / tube))
    for j in range(tube):
        for i in range(around):
            a = base + j * tcols + i
            b, c = a + 1, a + tcols
            faces += [(a, b, c), (b, c + 1, c)]
    # pompom on the tip
    base = len(verts)
    tx, tz = hat_path(1.0)
    rnd = random.Random(12)
    lumps = [(rnd.uniform(0, 2 * math.pi), rnd.uniform(0.3, 2.8)) for _ in range(7)]
    prings, psegs = 8, 12
    pcols = psegs + 1
    for ri in range(prings + 1):
        ph = math.pi * ri / prings
        for si in range(pcols):
            th = 2 * math.pi * si / psegs
            k = 1.0 + sum(0.08 * math.exp(-((th - lt) ** 2 + (ph - lp) ** 2) * 3) for lt, lp in lumps)
            r = 3.9 * k
            verts.append((tx - 1.0 + r * math.sin(ph) * math.cos(th), r * math.sin(ph) * math.sin(th), tz - 0.8 + r * math.cos(ph)))
            uvs.append((0.55 + 0.40 * si / psegs, 0.10 + 0.80 * ri / prings))
    for ri in range(prings):
        for si in range(psegs):
            a = base + ri * pcols + si
            b, c = a + 1, a + pcols
            faces += [(a, c, b), (b, c, c + 1)]
    return verts, uvs, faces


def smooth_normals(verts, faces):
    acc = [[0.0, 0.0, 0.0] for _ in verts]
    for a, b, c in faces:
        p, q, r = verts[a], verts[b], verts[c]
        u = [q[i] - p[i] for i in range(3)]
        v = [r[i] - p[i] for i in range(3)]
        n = (u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0])
        for i in (a, b, c):
            for k in range(3):
                acc[i][k] += n[k]
    # weld UV seams: same position -> same normal
    groups = {}
    for i, p in enumerate(verts):
        groups.setdefault(tuple(round(x, 3) for x in p), []).append(i)
    for ids in groups.values():
        if len(ids) > 1:
            s = [sum(acc[i][k] for i in ids) for k in range(3)]
            for i in ids:
                acc[i] = list(s)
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


def geoset(verts, uvs, faces, ext, nseq):
    def arr(tag, rows):
        return tag + struct.pack('<I', len(rows)) + b''.join(rows)
    norms = smooth_normals(verts, faces)
    idx = [struct.pack('<H', v) for f in faces for v in f]
    body = b''.join((
        arr(b'VRTX', [struct.pack('<3f', *v) for v in verts]),
        arr(b'NRMS', [struct.pack('<3f', *n) for n in norms]),
        arr(b'PTYP', [struct.pack('<I', 4)]),
        arr(b'PCNT', [struct.pack('<I', len(idx))]),
        arr(b'PVTX', idx),
        arr(b'GNDX', [b'\0'] * len(verts)),
        arr(b'MTGC', [struct.pack('<I', 1)]),
        arr(b'MATS', [struct.pack('<I', 0)]),
        struct.pack('<III', 0, 0, 0), ext, struct.pack('<I', nseq), ext * nseq,
        b'UVAS' + struct.pack('<I', 1),
        arr(b'UVBS', [struct.pack('<2f', *uv) for uv in uvs]),
    ))
    return struct.pack('<I', len(body) + 4) + body


def hat_model():
    verts, uvs, faces = hat_mesh()
    assert len(verts) < 65536
    ext = extent(verts)
    stand, death = (0, 2000), (2100, 2400)
    seqs = [('Stand', stand, 0), ('Death', death, 1)]
    chunks = [[b'VERS', bytearray(struct.pack('<I', 800))]]
    chunks.append([b'MODL', bytearray(b'WosSantaHat'.ljust(80, b'\0') + b''.ljust(260, b'\0') + ext + struct.pack('<I', 150))])
    body = bytearray()
    for name, (s, e), nonloop in seqs:
        body += name.encode().ljust(80, b'\0') + struct.pack('<IIfIfI', s, e, 0.0, nonloop, 0.0, 0) + ext
    chunks.append([b'SEQS', body])
    chunks.append([b'TEXS', bytearray(struct.pack('<I', 0) + HAT_TEX.encode('latin1').ljust(260, b'\0') + struct.pack('<I', 3))])
    layer = struct.pack('<IIIIiIf', 28, 0, 0x10, 0, -1, 0, 1.0)                                 # opaque, two sided
    mat = struct.pack('<iI', 0, 0) + b'LAYS' + struct.pack('<I', 1) + layer
    chunks.append([b'MTLS', bytearray(struct.pack('<I', len(mat) + 4) + mat)])
    chunks.append([b'GEOS', bytearray(geoset(verts, uvs, faces, ext, len(seqs)))])
    keys = [[stand[0], (1.0,), None, None], [stand[1], (1.0,), None, None],
            [death[0], (1.0,), None, None], [death[1], (0.0,), None, None]]
    geoa = struct.pack('<fI3fI', 1.0, 0, 1.0, 1.0, 1.0, 0) + mdx800.Track(b'KGAO', 1, -1, keys).pack()
    chunks.append([b'GEOA', bytearray(struct.pack('<I', len(geoa) + 4) + geoa)])
    bone = mdx800.Node('Hat', 0, -1, 0x100, [])
    chunks.append([b'BONE', mdx800.pack_bones([[bone, 0, 0]])])
    chunks.append([b'PIVT', bytearray(struct.pack('<3f', 0.0, 0.0, 0.0))])
    return mdx800.write_chunks(chunks)


def hat_texture(x, y):
    if x < 64:
        fold = 0.5 + 0.5 * math.sin(x * 0.55)
        dark = y / 64.0
        n = random.Random(int(x) * 131 + int(y)).random()
        return mix((232, 44, 50), (138, 14, 24), 0.25 + 0.45 * dark + 0.18 * fold) + (1.0,) if n > 0.04 else (120, 12, 20, 1.0)
    n = random.Random(int(x * 2) * 733 + int(y * 2)).random()
    return mix((206, 214, 224), (255, 255, 255), 0.35 + 0.65 * n) + (1.0,)


def main():
    write('wos_ui_train.blp', blp1(TRAIN_W, TRAIN_H, render(TRAIN_W, TRAIN_H, train_shade(False))))
    write('wos_ui_train_hot.blp', blp1(TRAIN_W, TRAIN_H, render(TRAIN_W, TRAIN_H, train_shade(True))))
    write('wos_ui_train_track.blp', blp1(TRACK_W, TRACK_H, render(TRACK_W, TRACK_H, track_shade, 2)))
    write('wos_cos_prev_aura1.blp', blp1(P, P, render(P, P, aura_preview((210, 250, 255), (60, 170, 255), 1), 2)))
    write('wos_cos_prev_aura2.blp', blp1(P, P, render(P, P, aura_preview((255, 220, 255), (190, 80, 255), 2, True), 2)))
    write('wos_cos_prev_flame.blp', blp1(P, P, render(P, P, flame_preview(), 2)))
    write('wos_cos_prev_hat.blp', blp1(P, P, render(P, P, hat_preview, 2)))
    write('wos_cos_locked.blp', blp1(P, P, render(P, P, lock_veil, 2)))
    write('wos_ach_winter.blp', blp1(64, 64, render(64, 64, snowflake_icon, 3)))
    write('wos_ach_fill.blp', blp1(256, 32, render(256, 32, fill_bar((80, 160, 235), 0.85), 1)))
    write('wos_ach_fill_done.blp', blp1(256, 32, render(256, 32, fill_bar((90, 215, 150), 0.0), 1)))
    write('wos_cos_santahat.blp', blp1(128, 64, render(128, 64, hat_texture, 1)))
    write('wos_cos_santahat.mdx', hat_model())


if __name__ == '__main__':
    main()
