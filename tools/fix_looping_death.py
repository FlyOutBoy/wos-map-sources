"""Mark looping Death sequences of effect models as NonLooping.

A special effect is removed only after its Death animation ends. Several imported
effect models have an invisible (alpha 0) Death sequence without the NonLooping
flag: after DestroyEffect such an instance never ends, stays in the scene as an
invisible "ghost" and is updated every frame for the rest of the match. Trails
(Starrk/Frieren wos_ulqashar, two per projectile tick) pile up thousands of them.

The fix flips only the 4-byte SEQS flags field (0 -> 1) of Death* sequences.
Patched copies go to assets/optimized/war3mapImported (installed into the MAIN
folder map by every build, so a World Editor re-save cannot revert them); an
existing copy in assets/effects is patched in place too.

Hero models are skipped (a hero corpse may loop its death pose). UI frame models
outside war3mapImported (Pick\\selecter*.mdx) are skipped.

    python tools/fix_looping_death.py            # patch
    python tools/fix_looping_death.py --check    # list only, exit 1 if anything is left

Run again after tools/particle_opt regenerates assets/optimized from originals.
"""
from pathlib import Path
import argparse
import json
import struct
import sys

ROOT = Path(__file__).resolve().parents[1]
OPTIMIZED = ROOT / 'assets/optimized/war3mapImported'
# Lower priority first: the installer lets later sources override earlier ones.
ASSET_DIRS = [
    ROOT / 'assets/effects/war3mapImported',
    ROOT / 'assets/FrostnovaRelease/files/war3mapImported',
    OPTIMIZED,
]
SEQ_SIZE = 132
FLAGS_OFFSET = 92


def main_map_dir():
    config = json.loads((ROOT / '.vscode/wos-build.json').read_text(encoding='utf-8'))
    return Path(config['mainMap'])


def hero_models():
    units = json.loads((ROOT / 'object-data/units.json').read_text(encoding='utf-8'))
    names = set()
    for data in units.values():
        if isinstance(data, dict) and data.get('base_id') == 'Hpal' and data.get('model'):
            stem = data['model'].replace('\\', '/').rsplit('/', 1)[-1].rsplit('.', 1)[0]
            names.add(stem.casefold())
    return names


def looping_deaths(blob):
    """Offsets of the flags field of every looping Death* sequence."""
    if blob[:4] != b'MDLX':
        return []
    offset = 4
    while offset + 8 <= len(blob):
        tag = blob[offset:offset + 4]
        size = struct.unpack_from('<I', blob, offset + 4)[0]
        if tag == b'SEQS':
            result = []
            for index in range(size // SEQ_SIZE):
                start = offset + 8 + index * SEQ_SIZE
                name = blob[start:start + 80].split(b'\0')[0].decode('latin1').strip().casefold()
                flags_at = start + FLAGS_OFFSET
                if name.startswith('death') and struct.unpack_from('<I', blob, flags_at)[0] == 0:
                    result.append(flags_at)
            return result
        offset += 8 + size
    return []


def patched(blob):
    data = bytearray(blob)
    for flags_at in looping_deaths(blob):
        struct.pack_into('<I', data, flags_at, 1)
    return bytes(data)


def candidates(map_dir):
    """name -> best source path, for every effect model with a looping Death."""
    heroes = hero_models()
    sources = {}
    for folder in [map_dir / 'war3mapImported'] + ASSET_DIRS:
        if folder.is_dir():
            for path in sorted(folder.glob('*.mdx')):
                sources[path.name.casefold()] = path
    found = {}
    for key, path in sources.items():
        if path.stem.casefold() in heroes:
            continue
        if looping_deaths(path.read_bytes()):
            found[key] = path
    return found


def run(check):
    map_dir = main_map_dir()
    found = candidates(map_dir)
    left = []
    for key, source in sorted(found.items()):
        targets = [OPTIMIZED / source.name]
        effects_copy = ASSET_DIRS[0] / source.name
        if effects_copy.is_file():
            targets.append(effects_copy)
        if check:
            left.append(source)
            print(f'LOOPING  {source}')
            continue
        for target in targets:
            target.parent.mkdir(parents=True, exist_ok=True)
            # An existing project copy keeps its own edits (particle cuts); only the flags change.
            origin = target if target.is_file() else source
            base = origin.read_bytes()
            if not looping_deaths(base):
                print(f'ok       {target.relative_to(ROOT)}')
                continue
            target.write_bytes(patched(base))
            print(f'patched  {target.relative_to(ROOT)}  <- {origin}')
    if check:
        print(f'{len(left)} effect model(s) with a looping Death')
        return 1 if left else 0
    print(f'{len(found)} model(s) processed')
    return 0


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    parser.add_argument('--check', action='store_true', help='list models only')
    sys.exit(run(parser.parse_args().check))
