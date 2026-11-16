"""Altair W counter sword (wos_Moon_texiao_jundaozhouyu_01.mdx): bigger blades, faster fall.

- Blade meshes are scaled around the model origin (every blade's own bone pivot is 0,0,0), so the
  bone translations (where blades fly from) stay untouched: BLADE_SCALE x size, same path.
- Every non-global keyframe time >= SEQ_START and the Death interval are compressed by SPEED.
  Original: blades drop from 700-750 to 0 in 0.30-0.35 s, fade out by 0.9 s, sequence 2.0 s.

Source: assets/AltairRelease/files/war3mapImported (original copy).
Output: assets/effects/war3mapImported (installed into MAIN by the build) and AltairRelease.
"""
import struct
import sys
from dataclasses import replace
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from fix_frostnova_model import chunks, records, parse_geoset, encode_geoset  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
NAME = 'wos_Moon_texiao_jundaozhouyu_01.mdx'
SOURCE = ROOT / 'assets/AltairRelease/files/war3mapImported' / NAME
ORIGINAL = ROOT / 'assets/altair_w_counter_src' / NAME  # untouched copy, kept on first run
OUTPUTS = [ROOT / 'assets/effects/war3mapImported' / NAME, SOURCE]

BLADE_SCALE = 1.5
SPEED = 1.5
SEQ_START = 100

DIMS = {b'KGTR': 3, b'KGRT': 4, b'KGSC': 3, b'KGAO': 1, b'KGAC': 3, b'KMTA': 1}
TRACK_CHUNKS = {b'BONE', b'HELP', b'GEOA', b'MTLS'}


def fast_time(t):
    return t if t <= SEQ_START else SEQ_START + int(round((t - SEQ_START) / SPEED))


def retime_tracks(body):
    """Compress keyframe times of every known track tag found in the chunk body."""
    out = bytearray(body)
    for tag, dims in DIMS.items():
        at = 0
        while True:
            at = out.find(tag, at)
            if at < 0:
                break
            count, interp, gsid = struct.unpack_from('<IIi', out, at + 4)
            if interp > 3 or count > 10000:
                raise ValueError('Unexpected track header %r at %d' % (tag, at))
            stride = 4 + dims * (3 if interp >= 2 else 1) * 4
            if gsid < 0:
                for k in range(count):
                    p = at + 16 + k * stride
                    struct.pack_into('<i', out, p, fast_time(struct.unpack_from('<i', out, p)[0]))
            at += 16 + count * stride
    return bytes(out)


def scale_geosets(body):
    meshes = []
    for record in records(body):
        mesh = parse_geoset(record)
        vertices = [struct.pack('<3f', *(v * BLADE_SCALE for v in struct.unpack('<3f', vertex))) for vertex in mesh.vertices]
        metadata = bytearray(mesh.metadata)
        for at in [12, *range(44, len(metadata), 28)]:
            extent = struct.unpack_from('<7f', metadata, at)
            struct.pack_into('<7f', metadata, at, *(v * BLADE_SCALE for v in extent))
        meshes.append(encode_geoset(replace(mesh, vertices=vertices, metadata=bytes(metadata))))
    return b''.join(meshes)


def retime_sequences(body):
    out = bytearray(body)
    for i in range(len(out) // 132):
        p = i * 132 + 80
        start, end = struct.unpack_from('<2I', out, p)
        struct.pack_into('<2I', out, p, fast_time(start), fast_time(end))
    return bytes(out)


def build(data):
    parts = [data[:4]]
    for tag, body in chunks(data):
        if tag == b'GEOS':
            body = scale_geosets(body)
        elif tag == b'SEQS':
            body = retime_sequences(body)
        elif tag in TRACK_CHUNKS:
            body = retime_tracks(body)
        parts.append(tag + struct.pack('<I', len(body)) + body)
    return b''.join(parts)


def main():
    if not ORIGINAL.exists():
        ORIGINAL.parent.mkdir(parents=True, exist_ok=True)
        ORIGINAL.write_bytes(SOURCE.read_bytes())
    result = build(ORIGINAL.read_bytes())
    for path in OUTPUTS:
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(result)
        print('wrote', path.relative_to(ROOT), len(result))


if __name__ == '__main__':
    main()
