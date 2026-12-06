"""Kirito R attack speed 2026-11-26: +10% per R hit, up to +200% (20 separate abilities; 12.11: 8 x +25%).

Item attack-speed abilities (AIs2 / AIsx) ignore level changes in game, so A0DC (11 levels) never grew.
A0DC stays the R marker with 0% on every level; 8 one-level clones give +25% each and are added one per hit.
Ids: object-data/kirito-r-as-ids.json (keys s1..s20).

    python tools/stage_kirito_r_as_stacks.py
"""
from pathlib import Path
import json
import re

import war3_object_data as raw
import war3_object_workspace as objects
from integrate_crocodile_main_objects import allocate, clone_object, set_field

ROOT = Path(__file__).resolve().parents[1]
IDS_PATH = ROOT / 'object-data/kirito-r-as-ids.json'
STACKS = 20  # 26.11: was 8
PER_STACK = 0.10  # 26.11: was 0.25 (KiritoR_ASPerStack in Kirito.j)


def configure(documents, ids, strings):
    by_file = {d['source_file']: d for d in documents}

    def index(name):
        return {objects.object_id(o): o for o in by_file[name]['custom_objects']}

    for k in range(1, STACKS + 1):
        for name in ('war3map.w3a', 'war3mapSkin.w3a'):
            existing = index(name)
            if ids['s%d' % k] not in existing and 'A0DC' in existing:
                by_file[name]['custom_objects'].append(clone_object(existing['A0DC'], ids['s%d' % k], {}, strings))
    a = index('war3map.w3a')
    skin = index('war3mapSkin.w3a')
    marker = a['A0DC']
    for m in marker['modifications']:
        if m['field']['text'] == 'Isx1':
            m['data'] = {'value': 0.0}
    for k in range(1, STACKS + 1):
        obj = a[ids['s%d' % k]]
        obj['modifications'] = [m for m in obj['modifications'] if m.get('level', 0) <= 1]
        set_field(obj, 'alev', 1, 'int', 0)
        set_field(obj, 'Isx1', PER_STACK, 'unreal', 1, 1)
        set_field(skin.get(ids['s%d' % k]) or obj, 'anam', 'Other Anime - Kirito - R - R AS +10%% (stack %d)' % k, 'string', 0, 0)


def stage():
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
    for k in range(1, STACKS + 1):
        if 's%d' % k not in ids:
            ids['s%d' % k] = allocate('A', used)
    config = json.loads((ROOT / '.vscode/wos-build.json').read_text(encoding='utf-8-sig'))
    configure(documents, ids, raw.parse_wts(Path(config['mainMap']) / 'war3map.wts'))
    for document in documents:
        raw.encode_object_file(document, document['source_file'])
        raw.dump_json(ROOT / '.object-data-raw' / raw.OUTPUT_NAMES[document['source_file']], document)
    for kind, (editable, metadata) in objects.views_from_raw(documents, ROOT / 'libs/common.j').items():
        raw.dump_json(ROOT / 'object-data' / objects.CATEGORY_FILES[kind], editable)
        raw.dump_json(ROOT / '.object-data-raw/workspace-meta' / objects.CATEGORY_FILES[kind], metadata)
    raw.dump_json(IDS_PATH, ids)
    print(json.dumps(ids))


if __name__ == '__main__':
    stage()
