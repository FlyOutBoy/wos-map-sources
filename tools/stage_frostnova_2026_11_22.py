"""Frostnova T shield (A1F2, AUfu -> B0F3) lasts 1.5 sec (was 1.0). Idempotent.

    python tools/stage_frostnova_2026_11_22.py
"""
from pathlib import Path

import war3_object_data as raw
import war3_object_workspace as objects
from integrate_crocodile_main_objects import set_field

ROOT = Path(__file__).resolve().parents[1]
SHIELD_DURATION = 1.5


def stage():
    documents, _ = objects.prepare_documents(ROOT / 'object-data', ROOT / '.object-data-raw')
    by_file = {d['source_file']: d for d in documents}
    found = [o for o in by_file['war3map.w3a']['custom_objects'] if objects.object_id(o) == 'A1F2']
    assert len(found) == 1, len(found)
    for field in ('adur', 'ahdu'):
        set_field(found[0], field, SHIELD_DURATION, 'unreal', 1, 0)
    for document in documents:
        raw.encode_object_file(document, document['source_file'])
        raw.dump_json(ROOT / '.object-data-raw' / raw.OUTPUT_NAMES[document['source_file']], document)
    for kind, (editable, metadata) in objects.views_from_raw(documents, ROOT / 'libs/common.j').items():
        raw.dump_json(ROOT / 'object-data' / objects.CATEGORY_FILES[kind], editable)
        raw.dump_json(ROOT / '.object-data-raw/workspace-meta' / objects.CATEGORY_FILES[kind], metadata)
    print('ok')


if __name__ == '__main__':
    stage()
