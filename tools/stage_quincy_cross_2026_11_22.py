"""Quincy Cross (I023) tooltip: +50 damage per instance (was 45). Idempotent.

    python tools/stage_quincy_cross_2026_11_22.py
"""
from pathlib import Path
import json

import war3_object_data as raw
import war3_object_workspace as objects
from integrate_crocodile_main_objects import set_field

ROOT = Path(__file__).resolve().parents[1]


def stage():
    documents, _ = objects.prepare_documents(ROOT / 'object-data', ROOT / '.object-data-raw')
    views = json.loads((ROOT / 'object-data/items.json').read_text(encoding='utf-8'))
    by_file = {d['source_file']: d for d in documents}

    def index(name):
        return {objects.object_id(o): o for o in by_file[name]['custom_objects']}

    target = index('war3mapSkin.w3t').get('I023') or index('war3map.w3t')['I023']
    for field, key in (('utub', 'extended_tooltip'), ('ides', 'description')):
        text = views['I023'].get(key, '')
        if 'increased by 45.' in text:
            set_field(target, field, text.replace('increased by 45.', 'increased by 50.'), leveled=False)
    for document in documents:
        raw.encode_object_file(document, document['source_file'])
        raw.dump_json(ROOT / '.object-data-raw' / raw.OUTPUT_NAMES[document['source_file']], document)
    for kind, (editable, metadata) in objects.views_from_raw(documents, ROOT / 'libs/common.j').items():
        raw.dump_json(ROOT / 'object-data' / objects.CATEGORY_FILES[kind], editable)
        raw.dump_json(ROOT / '.object-data-raw/workspace-meta' / objects.CATEGORY_FILES[kind], metadata)
    print('ok')


if __name__ == '__main__':
    stage()
