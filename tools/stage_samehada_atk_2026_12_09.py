"""2026-12-09 Samehada attack pass (raw-only Iatt field, not in the editable JSON).

  A137 Samehada Attack          +50 -> +65
  A19P Samehada Evolved Attack  +65 -> +90

Names / tooltips are edited in object-data/*.json; code constants in Items.j / Systems1.j.

    python tools/stage_samehada_atk_2026_12_09.py
"""
from pathlib import Path

import war3_object_data as raw
import war3_object_workspace as objects

ROOT = Path(__file__).resolve().parents[1]
ATK = {'A137': 65, 'A19P': 90}
NAMES = {'A137': 'Samehada Attack +65', 'A19P': 'Samehada Evolved Attack +90'}


def stage():
    documents, _ = objects.prepare_documents(ROOT / 'object-data', ROOT / '.object-data-raw')
    done = set()
    for document in documents:
        if document['source_file'] not in ('war3map.w3a', 'war3mapSkin.w3a'):
            continue
        for obj in document['custom_objects']:
            rid = objects.object_id(obj)
            if rid not in ATK:
                continue
            for mod in obj['modifications']:
                if mod['field']['text'] == 'Iatt':
                    mod['data'] = {'value': ATK[rid]}
                    done.add((document['source_file'], rid, mod.get('level')))
                elif mod['field']['text'] == 'anam':
                    mod['data'] = {'value': NAMES[rid]}
    for document in documents:
        raw.encode_object_file(document, document['source_file'])
        raw.dump_json(ROOT / '.object-data-raw' / raw.OUTPUT_NAMES[document['source_file']], document)
    for kind, (editable, metadata) in objects.views_from_raw(documents, ROOT / 'libs/common.j').items():
        raw.dump_json(ROOT / 'object-data' / objects.CATEGORY_FILES[kind], editable)
        raw.dump_json(ROOT / '.object-data-raw/workspace-meta' / objects.CATEGORY_FILES[kind], metadata)
    for entry in sorted(done):
        print(entry)


if __name__ == '__main__':
    stage()
