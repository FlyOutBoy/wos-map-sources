"""Mirror a simple MDX (v800) model across the XZ plane (y -> -y) and save it with an _alt suffix.

A mirrored model spins the opposite way: rotation keys become (-x, y, -z, w), translations,
pivots, vertices and normals get y negated, triangle winding is flipped so faces stay outward.
Only geosets, bones/helpers, pivots and extents are touched; unknown animated nodes
(particle emitters, ribbons, lights, attachments) are refused instead of half-mirrored.

    python tools/mirror_mdx.py <model.mdx> [--out <path>]
"""
from pathlib import Path
import argparse
import struct

SAFE = {b'VERS', b'MODL', b'SEQS', b'GLBS', b'MTLS', b'TEXS', b'TXAN', b'GEOS', b'GEOA', b'BONE', b'HELP',
        b'PIVT', b'CAMS', b'EVTS', b'CLID'}


def mirror_extent(b, o):
    # boundsRadius, min xyz, max xyz
    r, x0, y0, z0, x1, y1, z1 = struct.unpack_from('<7f', b, o)
    struct.pack_into('<7f', b, o, r, x0, -y1, z0, x1, -y0, z1)


def mirror_tracks(b, start, end):
    o = start
    while o < end:
        tag = bytes(b[o:o+4])
        count, interp, _ = struct.unpack_from('<IIi', b, o+4)
        o += 16
        comps = {b'KGTR': 3, b'KGSC': 3, b'KGRT': 4}.get(tag)
        if comps is None:
            raise ValueError(f'unknown node track {tag}')
        values = 3 if interp > 1 else 1
        for _ in range(count):
            o += 4  # frame
            for _ in range(values):
                v = list(struct.unpack_from(f'<{comps}f', b, o))
                if tag == b'KGTR':
                    v[1] = -v[1]
                elif tag == b'KGRT':
                    v[0], v[2] = -v[0], -v[2]
                struct.pack_into(f'<{comps}f', b, o, *v)
                o += 4*comps


def mirror_nodes(b, start, end, extra):
    o = start
    while o < end:
        size = struct.unpack_from('<I', b, o)[0]
        mirror_tracks(b, o+96, o+size)
        o += size+extra


def mirror_geosets(b, start, end):
    o = start
    while o < end:
        size = struct.unpack_from('<I', b, o)[0]
        g, gend = o+4, o+size
        triangles = True
        while g < gend:
            tag = bytes(b[g:g+4])
            if tag in (b'VRTX', b'NRMS'):
                n = struct.unpack_from('<I', b, g+4)[0]
                for i in range(n):
                    p = g+8+12*i+4
                    struct.pack_into('<f', b, p, -struct.unpack_from('<f', b, p)[0])
                g += 8+12*n
            elif tag == b'PTYP':
                n = struct.unpack_from('<I', b, g+4)[0]
                triangles = all(struct.unpack_from('<I', b, g+8+4*i)[0] == 4 for i in range(n))
                g += 8+4*n
            elif tag == b'PVTX':
                n = struct.unpack_from('<I', b, g+4)[0]
                if not triangles or n % 3:
                    raise ValueError('only triangle lists are supported')
                for i in range(0, n, 3):
                    p = g+8+2*i
                    a, c, d = struct.unpack_from('<3H', b, p)
                    struct.pack_into('<3H', b, p, a, d, c)
                g += 8+2*n
            elif tag in (b'PCNT', b'MTGC', b'MATS'):
                n = struct.unpack_from('<I', b, g+4)[0]
                g += 8+4*n
            elif tag == b'GNDX':
                n = struct.unpack_from('<I', b, g+4)[0]
                g += 8+n
                if g < gend and bytes(b[g:g+4]) != b'MTGC':
                    raise ValueError('unexpected data after GNDX')
            elif tag == b'UVAS':
                g += 8
            elif tag == b'UVBS':
                n = struct.unpack_from('<I', b, g+4)[0]
                g += 8+8*n
            else:
                # materialId, selectionGroup, selectionFlags, extent, extents
                g += 12
                mirror_extent(b, g)
                g += 28
                n = struct.unpack_from('<I', b, g)[0]
                g += 4
                for i in range(n):
                    mirror_extent(b, g+28*i)
                g += 28*n
        o = gend


def mirror(data):
    b = bytearray(data)
    if b[:4] != b'MDLX':
        raise ValueError('not an MDX file')
    o = 4
    while o < len(b):
        tag = bytes(b[o:o+4])
        size = struct.unpack_from('<I', b, o+4)[0]
        body, end = o+8, o+8+size
        if tag not in SAFE:
            raise ValueError(f'chunk {tag} is not supported')
        if tag == b'VERS' and struct.unpack_from('<I', b, body)[0] != 800:
            raise ValueError('only MDX v800 is supported')
        if tag == b'MODL':
            mirror_extent(b, body+80+260)
        elif tag == b'SEQS':
            for i in range(size//132):
                mirror_extent(b, body+132*i+104)
        elif tag == b'GEOS':
            mirror_geosets(b, body, end)
        elif tag == b'BONE':
            mirror_nodes(b, body, end, 8)
        elif tag == b'HELP':
            mirror_nodes(b, body, end, 0)
        elif tag == b'PIVT':
            for i in range(size//12):
                p = body+12*i+4
                struct.pack_into('<f', b, p, -struct.unpack_from('<f', b, p)[0])
        o = end
    return bytes(b)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('model', type=Path)
    parser.add_argument('--out', type=Path)
    args = parser.parse_args()
    out = args.out or args.model.with_name(args.model.stem+'_alt'+args.model.suffix)
    out.write_bytes(mirror(args.model.read_bytes()))
    print('mirrored ->', out)


if __name__ == '__main__':
    main()
