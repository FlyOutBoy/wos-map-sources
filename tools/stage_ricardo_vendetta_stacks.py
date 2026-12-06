"""Ricardo 2026-12-03: Vendetta marks show their count (one buff per stack 1..10), G guard buff gets its own icon.

Stack 1 = A1A7 -> B08B (existing), stacks 2..10 = clones of them (ids in object-data/ricardo-vendetta-ids.json,
keys a2..a10 / b2..b10). Each buff icon = BTNRicardo_Vendetta.blp with the stack number drawn in the corner
(BTNRicardo_Vendetta1..10.blp, sources in assets/ricardo_vendetta_icons, installed into the MAIN map + war3map.imp).
B08C/A1A8 (Payback guard) used BTNRicardo_Tattoo like B08D (T2 window) -> now the G icon BTNHero_Ricardo_G.blp.

    python tools/stage_ricardo_vendetta_stacks.py            # objects + icons (map folder must be closed in WE)
"""
from pathlib import Path
import json
import re
import shutil
import struct
from datetime import datetime

from PIL import Image, ImageDraw, ImageFont

import war3_object_data as raw
import war3_object_workspace as objects
from integrate_crocodile_main_objects import allocate, clone_object, set_field
from build_item_icons import write_blp1

ROOT = Path(__file__).resolve().parents[1]
IDS_PATH = ROOT / 'object-data/ricardo-vendetta-ids.json'
ICON_DIR = ROOT / 'assets/ricardo_vendetta_icons'
STACKS = 10
ICON = r'ReplaceableTextures\CommandButtons\BTNRicardo_Vendetta{}.blp'
G_ICON = r'ReplaceableTextures\CommandButtons\BTNHero_Ricardo_G.blp'
LORE = ('Ricardo deals +2% damage per mark to this hero (now +{p}%). At 10 marks Ricardo unlocks T2. '
        'An enemy gains a mark for every 500 damage dealt to Ricardo or his nearby allied heroes. '
        'T2 or the round end clears all marks.')


def tip(k):
    return 'Vendetta Mark: %d/%d' % (k, STACKS)


def build_icons(map_dir):
    """BTNRicardo_Vendetta.blp + stack number (bottom-right, white with a black outline)."""
    base = Image.open(map_dir / 'ReplaceableTextures/CommandButtons/BTNRicardo_Vendetta.blp').convert('RGB')
    ICON_DIR.mkdir(parents=True, exist_ok=True)
    paths = []
    for k in range(1, STACKS + 1):
        image = base.copy()
        size = 30 if k < 10 else 25
        font = ImageFont.truetype('C:/Windows/Fonts/arialbd.ttf', size)
        draw = ImageDraw.Draw(image)
        text = str(k)
        left, top, right, bottom = draw.textbbox((0, 0), text, font=font, stroke_width=3)
        x = 64 - 4 - (right - left) - left
        y = 64 - 3 - (bottom - top) - top
        draw.text((x, y), text, font=font, fill=(255, 255, 255), stroke_width=3, stroke_fill=(0, 0, 0))
        image.save(ICON_DIR / ('vendetta%d.png' % k))
        path = 'ReplaceableTextures/CommandButtons/BTNRicardo_Vendetta%d.blp' % k
        write_blp1(image, ICON_DIR / path)
        paths.append(path)
    return paths


def install_icons(map_dir, paths):
    imp = map_dir / 'war3map.imp'
    original = imp.read_bytes()
    version, count = struct.unpack_from('<II', original)
    offset, registered = 8, set()
    for _ in range(count):
        end = original.index(0, offset + 1)
        name = original[offset + 1:end].decode('utf-8')
        if original[offset] in (5, 8):
            name = 'war3mapImported\\' + name
        registered.add(name.replace('\\', '/').casefold())
        offset = end + 1
    if version not in (1, 2) or offset != len(original):
        raise ValueError('Invalid war3map.imp; icon installation stopped')
    backup = ROOT / 'backups/item-icons' / ('ricardo-vendetta-' + datetime.now().strftime('%Y%m%d-%H%M%S'))
    backup.mkdir(parents=True)
    shutil.copy2(imp, backup / imp.name)
    additions = [p for p in paths if p.casefold() not in registered]
    for path in paths:
        destination = map_dir / path
        destination.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(ICON_DIR / path, destination)
    if additions:
        imp.write_bytes(struct.pack('<II', version, count + len(additions)) + original[8:] +
                        b''.join(b'\x0d' + p.replace('/', '\\').encode('utf-8') + b'\0' for p in additions))
    print('Installed %d icons (%d new imports); imp backup: %s' % (len(paths), len(additions), backup))


def configure(documents, ids, strings):
    by_file = {d['source_file']: d for d in documents}

    def index(name):
        return {objects.object_id(o): o for o in by_file[name]['custom_objects']}

    for k in range(2, STACKS + 1):
        a, b = ids['a%d' % k], ids['b%d' % k]
        for name, src, dst, mapping in (('war3map.w3a', 'A1A7', a, {'B08B': b}),
                                        ('war3mapSkin.w3a', 'A1A7', a, {}),
                                        ('war3map.w3h', 'B08B', b, {}),
                                        ('war3mapSkin.w3h', 'B08B', b, {})):
            existing = index(name)
            if dst not in existing and src in existing:
                by_file[name]['custom_objects'].append(clone_object(existing[src], dst, mapping, strings))
    a_skin, b_skin, a_main = index('war3mapSkin.w3a'), index('war3mapSkin.w3h'), index('war3map.w3a')
    for k in range(1, STACKS + 1):
        a = 'A1A7' if k == 1 else ids['a%d' % k]
        b = 'B08B' if k == 1 else ids['b%d' % k]
        set_field(a_main[a], 'abuf', b, 'string', 1, 0)
        sa, sb = a_skin[a], b_skin[b]
        set_field(sa, 'anam', 'Limbus Company - Ricardo - F - Vendetta %d' % k, 'string', 0, 0)
        set_field(sa, 'aart', ICON.format(k), 'string', 0, 0)
        set_field(sa, 'atp1', tip(k), 'string', 1, 0)
        set_field(sa, 'aub1', LORE.format(p=2 * k), 'string', 1, 0)
        set_field(sb, 'fnam', 'Ricardo - Vendetta Mark %d' % k, 'string', leveled=False)
        set_field(sb, 'ftip', tip(k), 'string', leveled=False)
        set_field(sb, 'fube', LORE.format(p=2 * k), 'string', leveled=False)
        set_field(sb, 'fart', ICON.format(k), 'string', leveled=False)
    set_field(a_skin['A1A8'], 'aart', G_ICON, 'string', 0, 0)
    set_field(b_skin['B08C'], 'fart', G_ICON, 'string', leveled=False)


def stage():
    config = json.loads((ROOT / '.vscode/wos-build.json').read_text(encoding='utf-8-sig'))
    map_dir = Path(config['mainMap'])
    documents, _ = objects.prepare_documents(ROOT / 'object-data', ROOT / '.object-data-raw')
    used = {objects.object_id(o) for d in documents for group in ('custom_objects', 'original_objects') for o in d[group]}
    for root in ('triggers', 'test_map'):
        for path in (ROOT / root).rglob('*'):
            if path.suffix in ('.j', '.json') and path.is_file():
                text = path.read_text(encoding='utf-8-sig', errors='replace')
                used.update(re.findall(r"'([ABI][A-Z0-9]{3})'", text))
                used.update(re.findall(r'"([ABI][A-Z0-9]{3})"\s*:', text))
    for path in (ROOT / 'object-data').glob('*-ids.json'):
        used.update(v for v in json.loads(path.read_text(encoding='utf-8')).values() if isinstance(v, str))
    ids = json.loads(IDS_PATH.read_text()) if IDS_PATH.exists() else {}
    used.update(ids.values())
    for k in range(2, STACKS + 1):
        for prefix in 'ab':
            if '%s%d' % (prefix, k) not in ids:
                ids['%s%d' % (prefix, k)] = allocate(prefix.upper(), used)
    configure(documents, ids, raw.parse_wts(map_dir / 'war3map.wts'))
    for document in documents:
        raw.encode_object_file(document, document['source_file'])
        raw.dump_json(ROOT / '.object-data-raw' / raw.OUTPUT_NAMES[document['source_file']], document)
    for kind, (editable, metadata) in objects.views_from_raw(documents, ROOT / 'libs/common.j').items():
        raw.dump_json(ROOT / 'object-data' / objects.CATEGORY_FILES[kind], editable)
        raw.dump_json(ROOT / '.object-data-raw/workspace-meta' / objects.CATEGORY_FILES[kind], metadata)
    raw.dump_json(IDS_PATH, ids)
    install_icons(map_dir, build_icons(map_dir))
    print(json.dumps(ids))


if __name__ == '__main__':
    stage()
