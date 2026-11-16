"""2026-11-12: Hashirama Cells active gives +20 Strength (was +30): A10C Istr 30 -> 20 in .object-data-raw.

    python tools/stage_hashirama_cells_str20.py
Run BEFORE the normal check/save; object-data/abilities.json is regenerated from raw.
"""
from pathlib import Path

import war3_object_data as raw
import war3_object_workspace as objects
from integrate_crocodile_main_objects import set_field

ROOT = Path(__file__).resolve().parents[1]


def stage():
    documents, _ = objects.prepare_documents(ROOT / 'object-data', ROOT / '.object-data-raw')
    by_file = {d['source_file']: d for d in documents}
    a = {objects.object_id(o): o for o in by_file['war3map.w3a']['custom_objects']}
    set_field(a['A10C'], 'Istr', 20, 'int', 1, 3)
    for document in documents:
        raw.encode_object_file(document, document['source_file'])
        raw.dump_json(ROOT / '.object-data-raw' / raw.OUTPUT_NAMES[document['source_file']], document)
    for kind, (editable, metadata) in objects.views_from_raw(documents, ROOT / 'libs/common.j').items():
        raw.dump_json(ROOT / 'object-data' / objects.CATEGORY_FILES[kind], editable)
        raw.dump_json(ROOT / '.object-data-raw/workspace-meta' / objects.CATEGORY_FILES[kind], metadata)
    print('A10C Istr = 20')


if __name__ == '__main__':
    stage()
