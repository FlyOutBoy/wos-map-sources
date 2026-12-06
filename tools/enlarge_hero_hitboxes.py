"""Enlarge hero click hitboxes (MDX CLID selection shapes) for clicking at max camera height.

01.12: hero spheres were ~125 (some 67-82). Every hero model of a MAIN hero unit (units.json, H***):
  spheres  r < RADIUS -> RADIUS (centers kept);
  boxes    XY half-size < BOX_HALF -> BOX_HALF, top < RADIUS -> RADIUS;
  no CLID  -> one sphere (0, 0, 125, RADIUS) (tools/align_hero_model_bounds.align);
  sequence XY extents only widened to +-RADIUS.
Edits every copy of the file: the MAIN map folder and assets/** (installed over the map on BUILD MAIN).
Originals are copied first to backups/models/<stamp>-hero-hitbox/ (map/ and assets/ trees).

    python tools/enlarge_hero_hitboxes.py [--dry-run]
"""
import argparse
import json
import shutil
import struct
import time
from pathlib import Path

from mdx800 import Node, SEQ_SIZE, chunk, read_chunks, write_chunks
from align_hero_model_bounds import align
from install_project_assets import SOURCES

ROOT = Path(__file__).resolve().parents[1]
RADIUS = 200.0
BOX_HALF = 141.0


def main_map():
    return Path(json.loads((ROOT / '.vscode/wos-build.json').read_text(encoding='utf-8-sig'))['mainMap'])


def hero_model_names():
    units = json.loads((ROOT / 'object-data/units.json').read_text(encoding='utf-8'))
    units = units.get('units', units)
    names = set()
    for uid, unit in units.items():
        model = (unit.get('model') or '').replace('\\', '/')
        if uid.startswith('H') and model.lower().startswith('war3mapimported/'):
            name = model.split('/', 1)[1]
            if name.lower().endswith('.mdl'):
                name = name[:-4] + '.mdx'
            names.add(name)
    return sorted(names)


def enlarge(data):
    chunks = read_chunks(data)
    if chunk(chunks, b'VERS')[1] != struct.pack('<I', 800):
        raise ValueError('only MDX v800')
    collision = chunk(chunks, b'CLID')
    notes = []
    if collision is None or not collision[1]:
        data = align(data, (0.0, 0.0, 125.0, RADIUS), None)
        return data, ['added sphere r200']
    body = collision[1]
    offset = 0
    while offset < len(body):
        _, offset = Node.parse(body, offset)
        kind = struct.unpack_from('<I', body, offset)[0]
        offset += 4
        if kind == 2:
            r = struct.unpack_from('<f', body, offset + 12)[0]
            if r < RADIUS:
                struct.pack_into('<f', body, offset + 12, RADIUS)
                notes.append(f'sphere {r:.0f}->{RADIUS:.0f}')
            offset += 16
        elif kind == 0:
            x1, y1, z1, x2, y2, z2 = struct.unpack_from('<6f', body, offset)
            cx, cy = (x1 + x2) / 2, (y1 + y2) / 2
            hx, hy = max((x2 - x1) / 2, BOX_HALF), max((y2 - y1) / 2, BOX_HALF)
            struct.pack_into('<6f', body, offset, cx - hx, cy - hy, z1, cx + hx, cy + hy, max(z2, RADIUS))
            notes.append(f'box +-{(x2 - x1) / 2:.0f}->+-{hx:.0f}')
            offset += 24
        else:
            raise ValueError(f'unsupported collision shape {kind}')
    sequences = chunk(chunks, b'SEQS')[1]
    for seq in range(104, len(sequences), SEQ_SIZE):
        x1, y1, _ = struct.unpack_from('<3f', sequences, seq + 4)
        x2, y2, _ = struct.unpack_from('<3f', sequences, seq + 16)
        struct.pack_into('<2f', sequences, seq + 4, min(x1, -RADIUS), min(y1, -RADIUS))
        struct.pack_into('<2f', sequences, seq + 16, max(x2, RADIUS), max(y2, RADIUS))
    return write_chunks(chunks), notes


def copies(name, map_dir):
    found = []
    target = map_dir / 'war3mapImported' / name
    if target.is_file():
        found.append(('map', target))
    # Only the asset folders BUILD MAIN installs over the map (TEST/Release copies are left alone).
    for base, folder in SOURCES:
        path = base / folder / name
        if path.is_file():
            found.append(('assets', path))
    return found


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--dry-run', action='store_true')
    args = parser.parse_args()
    map_dir = main_map()
    backup = ROOT / 'backups/models' / (time.strftime('%Y%m%d-%H%M%S') + '-hero-hitbox')
    for name in hero_model_names():
        files = copies(name, map_dir)
        if not files:
            print(f'SKIP {name}: no file')
            continue
        for kind, path in files:
            data = path.read_bytes()
            new, notes = enlarge(data)
            if new == data:
                print(f'same {kind}: {name}')
                continue
            if not args.dry_run:
                rel = path.relative_to(map_dir if kind == 'map' else ROOT)
                dest = backup / kind / rel
                dest.parent.mkdir(parents=True, exist_ok=True)
                if not dest.exists():
                    shutil.copy2(path, dest)
                path.write_bytes(new)
            print(f'{"DRY " if args.dry_run else ""}{kind}: {name}: {", ".join(notes)}')
    if not args.dry_run:
        print(f'BACKUP: {backup}')


if __name__ == '__main__':
    main()
