"""06.12: Ice Coffin buff A13D 2 -> 2.75 sec, Turbo Neko Evolved buff A176 3 -> 2.5 sec (hidden adur/ahdu raw fields).

    python tools/stage_items_durations_2026_12_06.py
"""
from pathlib import Path

import war3_object_data as raw
import war3_object_workspace as objects
from integrate_crocodile_main_objects import set_field

ROOT = Path(__file__).resolve().parents[1]
CHANGES = {'A13D': 2.75, 'A176': 2.5}


def stage():
    documents, _ = objects.prepare_documents(ROOT/'object-data', ROOT/'.object-data-raw')
    w3a = next(d for d in documents if d['source_file'] == 'war3map.w3a')
    index = {objects.object_id(o): o for o in w3a['custom_objects']}
    for identity, value in CHANGES.items():
        for name in ('adur', 'ahdu'):
            set_field(index[identity], name, value, 'unreal', 1, 0)
    for document in documents:
        raw.encode_object_file(document, document['source_file'])
        raw.dump_json(ROOT/'.object-data-raw'/raw.OUTPUT_NAMES[document['source_file']], document)
    for kind, (editable, metadata) in objects.views_from_raw(documents, ROOT/'libs/common.j').items():
        raw.dump_json(ROOT/'object-data'/objects.CATEGORY_FILES[kind], editable)
        raw.dump_json(ROOT/'.object-data-raw/workspace-meta'/objects.CATEGORY_FILES[kind], metadata)
    print('ok', CHANGES)


if __name__ == '__main__':
    stage()
