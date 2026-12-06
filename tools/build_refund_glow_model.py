"""Wide copy of the captain-pick gold highlight (Pick\\wos_IconShine1.mdx) for the shop Sell button.

The source is two square quads drawn over a 0.04 icon: a soft light fill (wos_mouse_light) and an
animated 4x3 flipbook of a gold ring (wos_xuliezhen_icon, quad 0.25 larger on every side). Plain
stretching would make the left/right ring sides ~10x thicker, so each quad is rebuilt as a 3-slice:
the end caps keep the square half-cells (corners and side bars intact), the middle stretches the
cell's centre column (top and bottom edges only) along the button.

The model is built for the nominal button WIDTH x HEIGHT (16:9 shop); the script code anchors it with
the same SPRITE transform as MatchVotes/Player Pick (size 1, LEFT point, y = 0.5 - HEIGHT / 2) and
scales by actual width / WIDTH.

    python tools/build_refund_glow_model.py           # assets/UI/WOS/refund-glow.mdx
"""
import argparse
import struct
from pathlib import Path

import mdx800

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / 'assets/UI/WOS/source/wos_IconShine1.mdx'
OUTPUT = ROOT / 'assets/UI/WOS/refund-glow.mdx'
WIDTH = 0.229   # WOSUI shop: Sell button = QB_Width - 0.016 at 16:9 (QB_Width 0.245)
HEIGHT = 0.021
ICON = 0.04     # source quad 0 covers exactly this icon
# 03.12 in-game: the ring's left end sat on the button edge, the right end ~4.5% short
# (550 px button, 526 px ring) - SPRITE models draw narrower in X; stretch X only.
X_FIX = 550.0 / 526.0


def parse_geoset(body):
    """Return the fields of one simple (single-matrix) MDX 800 geoset."""
    p = 0
    g = {}

    def take(tag, item, fmt):
        nonlocal p
        assert body[p:p+4] == tag, (tag, body[p:p+4])
        n, = struct.unpack_from('<I', body, p + 4)
        p += 8
        values = list(struct.unpack_from('<%d%s' % (n * item, fmt), body, p))
        p += n * item * struct.calcsize(fmt)
        return values

    g['vrtx'] = take(b'VRTX', 3, 'f')
    take(b'NRMS', 3, 'f')
    g['ptyp'] = take(b'PTYP', 1, 'I')
    take(b'PCNT', 1, 'I')
    take(b'PVTX', 1, 'H')
    take(b'GNDX', 1, 'B')
    g['mtgc'] = take(b'MTGC', 1, 'I')
    g['mats'] = take(b'MATS', 1, 'I')
    g['material'], g['group'], g['flags'] = struct.unpack_from('<III', body, p)
    p += 12 + 28
    extents, = struct.unpack_from('<I', body, p)
    p += 4 + extents * 28
    uvas, = struct.unpack_from('<I', body[p+4:p+8])
    assert body[p:p+4] == b'UVAS' and uvas == 1
    p += 8
    g['uv'] = take(b'UVBS', 2, 'f')
    assert p == len(body), 'unexpected geoset data'
    assert g['ptyp'] == [4] and g['mtgc'] == [1] and len(g['vrtx']) == 24
    return g


def quad_bounds(g):
    xs, ys, z = g['vrtx'][0::3], g['vrtx'][1::3], g['vrtx'][2]
    us, vs = g['uv'][0::2], g['uv'][1::2]
    # Vertex 0 is (x0, y0); vertex 2 is (x1, y1) - the source's front face.
    return (min(xs), max(xs), min(ys), max(ys), z,
            us[0], us[2], vs[0], vs[2])  # u at x0, u at x1, v at y0, v at y1


def slices(bounds, width, height):
    x0, x1, y0, y1, z, u0, u1, v0, v1 = bounds
    s = height / ICON
    nx0, ny0, ny1 = x0 * s, y0 * s, y1 * s
    nx1 = width + (x1 - ICON) * s
    cap = (ny1 - ny0) * 0.50
    um = (u0 + u1) * 0.50
    quads = [(nx0, nx0 + cap, ny0, ny1, u0, um, v0, v1),
             (nx0 + cap, nx1 - cap, ny0, ny1, um, um, v0, v1),
             (nx1 - cap, nx1, ny0, ny1, um, u1, v0, v1)]
    return z, [(a * X_FIX, b * X_FIX) + q[2:] for q in quads for a, b in [q[:2]]]


def build_geoset(g, z, quads):
    vertices, uvs, faces = [], [], []
    for x0, x1, y0, y1, u0, u1, v0, v1 in quads:
        base = len(vertices)
        # Front then back face, same winding/order as the source quad.
        vertices += [(x0, y0), (x0, y1), (x1, y1), (x1, y0), (x0, y0), (x1, y0), (x1, y1), (x0, y1)]
        uvs += [(u0, v0), (u0, v1), (u1, v1), (u1, v0), (u0, v0), (u1, v0), (u1, v1), (u0, v1)]
        faces += [base + i for i in (0, 1, 2, 2, 3, 0, 4, 5, 6, 6, 7, 4)]
    n = len(vertices)
    xs = [v[0] for v in vertices]
    ys = [v[1] for v in vertices]
    lo, hi = (min(xs), min(ys), z), (max(xs), max(ys), z)
    radius = ((hi[0] - lo[0]) ** 2 + (hi[1] - lo[1]) ** 2) ** 0.5 * 0.50
    extent = struct.pack('<7f', radius, *lo, *hi)
    out = bytearray()
    out += b'VRTX' + struct.pack('<I', n) + b''.join(struct.pack('<3f', x, y, z) for x, y in vertices)
    out += b'NRMS' + struct.pack('<I', n) + bytes(12 * n)
    out += b'PTYP' + struct.pack('<II', 1, 4)
    out += b'PCNT' + struct.pack('<II', 1, len(faces))
    out += b'PVTX' + struct.pack('<I', len(faces)) + struct.pack('<%dH' % len(faces), *faces)
    out += b'GNDX' + struct.pack('<I', n) + bytes(n)
    out += b'MTGC' + struct.pack('<II', 1, 1)
    out += b'MATS' + struct.pack('<II', 1, g['mats'][0])
    out += struct.pack('<III', g['material'], g['group'], g['flags']) + extent
    out += struct.pack('<I', 1) + extent
    out += b'UVAS' + struct.pack('<I', 1)
    out += b'UVBS' + struct.pack('<I', n) + b''.join(struct.pack('<2f', u, v) for u, v in uvs)
    return bytes(out), lo, hi


def build(source, width=WIDTH, height=HEIGHT):
    chunks = mdx800.read_chunks(source)
    lo_all, hi_all = [1e9] * 3, [-1e9] * 3
    for chunk in chunks:
        if chunk[0] != b'GEOS':
            continue
        body, p, out = chunk[1], 0, bytearray()
        while p < len(body):
            size, = struct.unpack_from('<I', body, p)
            g = parse_geoset(bytes(body[p+4:p+size]))
            z, quads = slices(quad_bounds(g), width, height)
            data, lo, hi = build_geoset(g, z, quads)
            out += struct.pack('<I', len(data) + 4) + data
            lo_all = [min(a, b) for a, b in zip(lo_all, lo)]
            hi_all = [max(a, b) for a, b in zip(hi_all, hi)]
            p += size
        chunk[1] = out
    radius = ((hi_all[0] - lo_all[0]) ** 2 + (hi_all[1] - lo_all[1]) ** 2) ** 0.5 * 0.50
    extent = struct.pack('<7f', radius, *lo_all, *hi_all)
    for chunk in chunks:
        if chunk[0] == b'MODL':
            chunk[1][340:368] = extent
        elif chunk[0] == b'SEQS':
            for offset in range(0, len(chunk[1]), 132):
                chunk[1][offset + 104:offset + 132] = extent
    return mdx800.write_chunks(chunks)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('--source', type=Path, default=SOURCE)
    parser.add_argument('--output', type=Path, default=OUTPUT)
    args = parser.parse_args()
    data = build(args.source.read_bytes())
    args.output.write_bytes(data)
    print('refund glow model:', args.output, len(data), 'bytes')


if __name__ == '__main__':
    main()
