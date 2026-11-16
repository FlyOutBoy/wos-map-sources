"""Altair balance 2026-11-15: cooldowns (acdn) and mana costs (amcs) of both forms.

Sword Princess abilities had no amcs modification, and a new field cannot be added through the
editable JSON view, so the values are set in .object-data-raw (set_field) and the views are
regenerated from it (same flow as stage_altair_fg_requirements.py). Editable-view edits are applied
first (prepare_documents), so pending JSON changes are kept. Does not write the map; MAIN save follows.
Idempotent.
"""
from pathlib import Path

import war3_object_data as raw
import war3_object_workspace as workspace
from integrate_crocodile_main_objects import set_field

ROOT = Path(__file__).resolve().parents[1]

Q_MANA = [100, 100, 100, 100, 100]
W_MANA = [100, 105, 110, 115, 120]
# rawcode: (cooldowns per level, mana per level or None = keep)
BALANCE = {
    'A11E': ([16.0, 15.0, 14.0, 13.0, 12.0], Q_MANA),          # Q
    'A11F': ([20.0, 20.0, 20.0, 20.0, 20.0], W_MANA),          # W
    'A120': ([24.0, 22.0, 20.0, 18.0, 16.0], None),            # E
    'A122': ([75.0], [400]),                                   # T
    'A125': ([7.0, 6.0, 5.0, 4.0, 3.0], Q_MANA),               # SQ (GQ): mana as Q
    'A126': ([20.0, 18.0, 16.0, 14.0, 12.0], W_MANA),          # SW (GW): mana as W
    'A127': ([2.0, 2.0, 2.0, 2.0, 2.0], [80, 80, 80, 80, 80]),  # SE (GE)
    'A128': ([20.0, 20.0, 20.0, 20.0, 20.0], [150, 150, 150, 150, 150]),  # SR (GR)
    'A129': ([30.0], [250]),                                   # ST (GT)
}


def identity(obj):
    return obj['new_id']['text'] or obj['old_id']['text']


def main():
    editable, baseline = ROOT/'object-data', ROOT/'.object-data-raw'
    documents = workspace.prepare_documents(editable, baseline)[0]
    done = set()
    for doc in documents:
        if doc['kind'] != 'abilities' or 'Skin' in doc['source_file']:
            continue
        for obj in doc['custom_objects']:
            code = identity(obj)
            if code not in BALANCE:
                continue
            cooldowns, mana = BALANCE[code]
            for level, value in enumerate(cooldowns, 1):
                set_field(obj, 'acdn', float(value), 'unreal', level=level)
            for level, value in enumerate(mana or [], 1):
                set_field(obj, 'amcs', int(value), 'int', level=level)
            done.add(code)
        if done:
            raw.dump_json(baseline/raw.OUTPUT_NAMES[doc['source_file']], doc)
    missing = set(BALANCE) - done
    if missing:
        raise SystemExit('not found: ' + ', '.join(sorted(missing)))
    for kind, (view, metadata) in workspace.views_from_raw(documents, ROOT/'libs/common.j').items():
        raw.dump_json(editable/workspace.CATEGORY_FILES[kind], view)
        raw.dump_json(baseline/'workspace-meta'/workspace.CATEGORY_FILES[kind], metadata)
    print('Altair balance staged:', ', '.join(sorted(done)))


if __name__ == '__main__':
    main()
