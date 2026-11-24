"""Nahida T (Shrine of Maya) temple model: wos_Nahida_LeafShield.mdx 25% see-through (2026-11-17).

Every material layer gets its alpha x0.30 (static alpha and KMTA keys), so units inside the temple stay visible;
the parts that reach up over the camera (material 5: a vertical plane up to z 1855, material 6: the light beam
up to z 6822) get x0.05 (17.11 evening, after the first test in game: x0.75 of the Blend layers covered the view).
Geometry radius of the temple at scale 1 is ~770 (walls/floor), so the code spawns it at NahidaT_Aoe/770.

Hooked into tools/build_nahida_assets.py (shrine_model). Standalone run patches assets/NahidaTest in place
(idempotent: rebuilds from the source model of build_nahida_assets.EFFECTS and checks the current file):
    python tools/build_nahida_t_shrine.py
"""
from pathlib import Path
import hashlib
import json
import struct
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
import mdx800  # noqa: E402

TARGET = 'wos_Nahida_LeafShield.mdx'
ALPHA = 0.30   # every layer: 30% of the original opacity
TALL = {5: 0.05, 6: 0.05}  # material index -> factor for the parts reaching up
RADIUS = 770.0  # geometry radius at scale 1 (walls), see NahidaT_ShrineRadius in test_map/heroes/Nahida.j


def _scale_layer(body, at, size, factor):
    """Layer at body[at:at+size]: alpha x factor (static + KMTA keys)."""
    alpha = struct.unpack_from('<f', body, at+24)[0]
    struct.pack_into('<f', body, at+24, alpha*factor)
    q = at + 28
    while q < at + size:
        tag = bytes(body[q:q+4])
        count, interp, _ = struct.unpack_from('<IIi', body, q+4)
        stride = 8 if interp < 2 else 16
        if tag == b'KMTA':
            for k in range(count):
                v = q + 16 + k*stride + 4
                struct.pack_into('<f', body, v, struct.unpack_from('<f', body, v)[0]*factor)
                if interp >= 2:
                    for t in (v+4, v+8):
                        struct.pack_into('<f', body, t, struct.unpack_from('<f', body, t)[0]*factor)
        elif tag != b'KMTF':
            raise ValueError(f'unknown layer track {tag}')
        q += 16 + count*stride
    return 1


def shrine_model(data):
    chunks = mdx800.read_chunks(data)
    body = mdx800.chunk(chunks, b'MTLS')[1]
    q, changed, mat = 0, 0, 0
    while q < len(body):
        end = q + struct.unpack_from('<I', body, q)[0]
        r = q + 12
        assert body[r:r+4] == b'LAYS'
        n = struct.unpack_from('<I', body, r+4)[0]
        r += 8
        for _ in range(n):
            size = struct.unpack_from('<I', body, r)[0]
            changed += _scale_layer(body, r, size, TALL.get(mat, ALPHA))
            r += size
        q = end
        mat += 1
    if mat != 9 or not changed:
        raise ValueError('unexpected temple model (materials changed?)')
    return mdx800.write_chunks(chunks)


def main():
    import build_nahida_assets as A
    from prepare_frostnova_release_assets import tune_model
    rel = next(k for k, v in A.EFFECTS.items() if v == TARGET)
    source = (A.SRC/rel).read_bytes()
    path = A.IMP/TARGET
    current = path.read_bytes()
    old = A.model_textures(source)
    new = A.model_textures(current)
    mapping = {o.casefold(): n for o, n in zip(old, new) if o != n}
    tuned, _ = tune_model(source, mapping)
    patched = shrine_model(tuned)
    if current == patched:
        print('already patched')
        return
    strip = lambda d: [c for c in mdx800.read_chunks(d) if c[0] != b'MTLS']  # noqa: E731 (older alpha patches differ only here)
    if strip(current) != strip(tuned):
        raise SystemExit('assets model differs from build_nahida_assets output; rebuild assets first')
    path.write_bytes(patched)
    manifest_path = A.OUT/'manifest.json'
    manifest = json.loads(manifest_path.read_text('utf8'))
    name = f'war3mapImported{A.BS}{TARGET}'
    for m in manifest['imports']:
        if m['path'] == name:
            m['bytes'] = len(patched)
            m['sha256'] = hashlib.sha256(patched).hexdigest()
    manifest_path.write_text(json.dumps(manifest, ensure_ascii=False, indent=1), 'utf8')
    print(f'patched {path} ({len(patched)} bytes)')


if __name__ == '__main__':
    main()
