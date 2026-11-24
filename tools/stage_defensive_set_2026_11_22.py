"""Mark the 2026-11-22 defensive set items in their tooltips (idempotent).

Jewel of Four Souls, Witch Sin, Emperor's Blue Armor, Oken, Black Clover, Susanoo Shield:
at most 2 at once (ShopDefensiveSetBlocked / ItemEnter_SellDefensiveSetExtra).

    python tools/stage_defensive_set_2026_11_22.py
"""
from pathlib import Path
import json

import war3_object_data as raw
import war3_object_workspace as objects
from integrate_crocodile_main_objects import set_field

ROOT = Path(__file__).resolve().parents[1]
SET_ITEMS = ('I020', 'I00L', 'I00X', 'I00B', 'I013', 'I02N')
LINE = '|cffff8c00Defensive set: you can carry at most 2 of these items.|r'


def stage():
    documents, _ = objects.prepare_documents(ROOT / 'object-data', ROOT / '.object-data-raw')
    views = json.loads((ROOT / 'object-data/items.json').read_text(encoding='utf-8'))
    by_file = {d['source_file']: d for d in documents}

    def index(name):
        return {objects.object_id(o): o for o in by_file[name]['custom_objects']}

    skin, main = index('war3mapSkin.w3t'), index('war3map.w3t')
    for item in SET_ITEMS:
        target = skin.get(item) or main[item]
        for field, key in (('utub', 'extended_tooltip'), ('ides', 'description')):
            text = views[item].get(key, '')
            if 'Defensive set' not in text:
                set_field(target, field, text + '\n' + LINE, leveled=False)
    for document in documents:
        raw.encode_object_file(document, document['source_file'])
        raw.dump_json(ROOT / '.object-data-raw' / raw.OUTPUT_NAMES[document['source_file']], document)
    for kind, (editable, metadata) in objects.views_from_raw(documents, ROOT / 'libs/common.j').items():
        raw.dump_json(ROOT / 'object-data' / objects.CATEGORY_FILES[kind], editable)
        raw.dump_json(ROOT / '.object-data-raw/workspace-meta' / objects.CATEGORY_FILES[kind], metadata)
    print('ok')


if __name__ == '__main__':
    stage()
