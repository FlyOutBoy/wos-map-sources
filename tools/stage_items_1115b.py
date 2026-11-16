"""Items 2026-11-15 (b): Hyorinmaru Ice Coffin (A13C, item I058) cooldown 35; Turbo Neko Evolved (A175, item I077)
mana cost 100 (was 0 = no amcs field, so it is added in .object-data-raw and the views are regenerated,
same flow as stage_altair_balance_1115.py). Editable-view edits are kept. Does not write the map. Idempotent.
"""
from pathlib import Path

import war3_object_data as raw
import war3_object_workspace as workspace
from integrate_crocodile_main_objects import set_field

ROOT = Path(__file__).resolve().parents[1]
CHANGES = {
    'A13C': [('acdn', 35.0, 'unreal', 1)],
    'A175': [('amcs', 100, 'int', 1)],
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
            for field, value, kind, level in CHANGES.get(code, []):
                set_field(obj, field, value, kind, level=level)
                done.add(code)
        if done:
            raw.dump_json(baseline/raw.OUTPUT_NAMES[doc['source_file']], doc)
    missing = set(CHANGES) - done
    if missing:
        raise SystemExit('not found: ' + ', '.join(sorted(missing)))
    for kind, (view, metadata) in workspace.views_from_raw(documents, ROOT/'libs/common.j').items():
        raw.dump_json(editable/workspace.CATEGORY_FILES[kind], view)
        raw.dump_json(baseline/'workspace-meta'/workspace.CATEGORY_FILES[kind], metadata)
    print('staged:', ', '.join(sorted(done)))


if __name__ == '__main__':
    main()
