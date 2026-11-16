"""Altair F (A123) opens at hero level 6, G (A124) at 12.

Same mechanism as other heroes: requirement field areq = level marker unit created by LvlUpCheck
(lvl_6_id 'h00T', lvl_12_id 'h002'). areq is a raw-only field, so it is set in .object-data-raw and the
views are regenerated (as in stage_altair_release_objects.py). Does not write the map; MAIN save follows.
"""
from pathlib import Path

import war3_object_data as raw
import war3_object_workspace as workspace
from integrate_crocodile_main_objects import set_field

ROOT = Path(__file__).resolve().parents[1]
REQUIREMENTS = {'A123': 'h00T', 'A124': 'h002'}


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
            if code in REQUIREMENTS:
                set_field(obj, 'areq', REQUIREMENTS[code], 'string', leveled=True)
                for mod in obj['modifications']:
                    if mod['field']['text'] == 'areq':
                        mod['sanity_check'] = {'text': '', 'hex': '00000000'}  # as on other heroes' areq
                done.add(code)
        if done:
            raw.dump_json(baseline/raw.OUTPUT_NAMES[doc['source_file']], doc)
    missing = set(REQUIREMENTS) - done
    if missing:
        raise SystemExit('not found: ' + ', '.join(sorted(missing)))
    for kind, (view, metadata) in workspace.views_from_raw(documents, ROOT/'libs/common.j').items():
        raw.dump_json(editable/workspace.CATEGORY_FILES[kind], view)
        raw.dump_json(baseline/'workspace-meta'/workspace.CATEGORY_FILES[kind], metadata)
    print('areq set:', ', '.join(f'{k}={v}' for k, v in sorted(REQUIREMENTS.items())))


if __name__ == '__main__':
    main()
