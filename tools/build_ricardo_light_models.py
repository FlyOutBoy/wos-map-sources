"""Lighter Ricardo models for TEST / MAIN (2026-12-02). Always rebuilt from the untouched sources, so reruns are exact.

  * hero assets/ricardo_models_src/wos_Ricardo.mdx -> assets/RicardoTest/war3mapImported/wos_Ricardo.mdx:
    seam-aware geometry reduction (tools/mdx800_decimate.py --wedges, open borders locked: cloth shells kept whole)
    18630 -> ~15400 triangles, + redundant linear bone keys dropped (tools/mdx800_keyreduce.py, <= 0.2 deg / 0.05);
  * rocks <MAIN>/war3mapImported/wos_kamni.mdx (12.9k triangles, two per Ricardo T/R impact) -> wos_kamni_lite.mdx
    at 40 % (shared MAIN model itself untouched).

If the hero model is replaced (build_ricardo_assets.py / a new import), copy the new full model into
assets/ricardo_models_src first, then run this and tools/build_ricardo_release_assets.py.

    python tools/build_ricardo_light_models.py
"""
from pathlib import Path
import hashlib
import json
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
import mdx800_decimate as dz  # noqa: E402
import mdx800_keyreduce as kr  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
PACKET = ROOT/'assets/RicardoTest'
SRC = ROOT/'assets/ricardo_models_src'
MAIN = Path(json.loads((ROOT/'.vscode/wos-build.json').read_text('utf-8-sig'))['mainMap'])
BS = '\\'


def hero():
    data = (SRC/'wos_Ricardo.mdx').read_bytes()
    orig = dz.decimate_wedges

    def locked_borders(*a, **k):
        return orig(*a, slide_borders=False, **k)
    dz.decimate_wedges = locked_borders
    try:
        data, rep = dz.decimate_model(data, 0.5, wedges=True)
    finally:
        dz.decimate_wedges = orig
    data, removed, total = kr.reduce_model(data)
    print(f'wos_Ricardo: triangles {sum(r[3] for r in rep)} -> {sum(r[4] for r in rep)}, '
          f'vertices {sum(r[1] for r in rep)} -> {sum(r[2] for r in rep)}, bone keys {total} -> {total - removed}')
    return data


def kamni():
    data, rep = dz.decimate_model((MAIN/'war3mapImported/wos_kamni.mdx').read_bytes(), 0.4)
    print(f'wos_kamni_lite: triangles {sum(r[3] for r in rep)} -> {sum(r[4] for r in rep)}')
    return data


def main():
    out = {r'war3mapImported\wos_Ricardo.mdx': hero(), r'war3mapImported\wos_kamni_lite.mdx': kamni()}
    mp = PACKET/'manifest.json'
    manifest = json.loads(mp.read_text('utf-8'))
    entries = {e['path'].casefold(): e for e in manifest['imports']}
    for name, data in out.items():
        target = PACKET/name.replace(BS, '/')
        before = target.stat().st_size if target.exists() else 0
        target.write_bytes(data)
        entries[name.casefold()] = {'path': name, 'bytes': len(data), 'sha256': hashlib.sha256(data).hexdigest()}
        print(f'{name}: {before} -> {len(data)} bytes')
    manifest['imports'] = sorted(entries.values(), key=lambda e: e['path'].casefold())
    mp.write_text(json.dumps(manifest, indent=1, ensure_ascii=False) + '\n', encoding='utf-8')


if __name__ == '__main__':
    main()
