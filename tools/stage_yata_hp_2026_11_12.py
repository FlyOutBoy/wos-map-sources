"""2026-11-12: Mirror of Yata -250 HP: 1000 -> 750, Evolved 1500 -> 1250.

A04S / A0FE (+HP) are shared with other items, so two new AIlf clones are staged:
  hp750  (clone of A04S) for I02H,  hp1250 (clone of A0FE) for I05E.
Ids are stored in object-data/yata-hp-2026-11-12-ids.json. Item ability lists/texts: object-data/items.json.

    python tools/stage_yata_hp_2026_11_12.py
"""
from pathlib import Path
import json
import re

import war3_object_data as raw
import war3_object_workspace as objects
from integrate_crocodile_main_objects import allocate, clone_object, set_field

ROOT = Path(__file__).resolve().parents[1]
IDS_PATH = ROOT / 'object-data/yata-hp-2026-11-12-ids.json'
CLONES = {'hp750': ('A04S', 750, 'Item HP +750 (Yata)'), 'hp1250': ('A0FE', 1250, 'Item HP +1250 (Yata Evolved)')}


def stage():
    documents, _ = objects.prepare_documents(ROOT / 'object-data', ROOT / '.object-data-raw')
    by_file = {d['source_file']: d for d in documents}
    used = {objects.object_id(o) for d in documents for g in ('original_objects', 'custom_objects') for o in d[g]}
    for path in (ROOT / 'triggers').rglob('*.j'):
        used.update(re.findall(r"'([^'\r\n]{4})'", path.read_text(encoding='utf-8-sig', errors='replace')))
    for path in (ROOT / 'test_map').rglob('*'):
        if path.suffix in ('.json', '.j') and path.is_file():
            text = path.read_text(encoding='utf-8', errors='replace')
            used.update(re.findall(r"'([ABI][0-9A-Z]{3})'", text))
            used.update(re.findall(r'"([ABI][0-9A-Z]{3})"\s*:', text))
    ids = json.loads(IDS_PATH.read_text()) if IDS_PATH.exists() else {}
    used.update(ids.values())
    for label in CLONES:
        if label not in ids:
            ids[label] = allocate('A', used)
    strings = raw.parse_wts(Path(json.loads((ROOT / '.vscode/wos-build.json').read_text())['mainMap']) / 'war3map.wts')

    def index(name):
        return {objects.object_id(o): o for o in by_file[name]['custom_objects']}

    for label, (template, _, _) in CLONES.items():
        for name in ('war3map.w3a', 'war3mapSkin.w3a'):
            existing = index(name)
            if ids[label] not in existing and template in existing:
                by_file[name]['custom_objects'].append(clone_object(existing[template], ids[label], {}, strings))
    a = index('war3map.w3a')
    skin = index('war3mapSkin.w3a')
    for label, (_, value, title) in CLONES.items():
        set_field(a[ids[label]], 'Ilif', value, 'int', 1, 1)
        set_field(skin.get(ids[label]) or a[ids[label]], 'anam', title, 'string', 0, 0)
    IDS_PATH.write_text(json.dumps(ids, indent=2) + '\n')
    for document in documents:
        raw.encode_object_file(document, document['source_file'])
        raw.dump_json(ROOT / '.object-data-raw' / raw.OUTPUT_NAMES[document['source_file']], document)
    for kind, (editable, metadata) in objects.views_from_raw(documents, ROOT / 'libs/common.j').items():
        raw.dump_json(ROOT / 'object-data' / objects.CATEGORY_FILES[kind], editable)
        raw.dump_json(ROOT / '.object-data-raw/workspace-meta' / objects.CATEGORY_FILES[kind], metadata)
    print(ids)


if __name__ == '__main__':
    stage()
