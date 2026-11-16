"""Altair T2 "Relocate Portal" (2026-11-15): clone of T (A122) shown in place of T while the realm is open.

Own icon (BTNHero_Altair_T2, tools/build_altair_icons.py --only T2, packet assets/AltairT2), own channel
order, 10 sec cooldown (also started by code when the realm opens), no mana, not a learnable hero skill.
Records the rawcode as "T2" in object-data/altair-ids.json. Same flow as stage_altair_balance_1115.py:
editable-view edits are kept (prepare_documents), raw + views are rewritten. Does not write the map.
Idempotent (re-uses the recorded rawcode).
"""
from pathlib import Path
import json

import war3_object_data as raw
import war3_object_workspace as workspace
from integrate_crocodile_main_objects import allocate, clone_object, set_field

ROOT = Path(__file__).resolve().parents[1]
IDS = ROOT/'object-data/altair-ids.json'
ORDER = 'blizzard'
TITLE = 'Relocate Portal (T)'
TEXT = ('Moves the open Fate Reconstruction portal to the target point: the old portal fades out in 0.5 sec, '
        'the new one grows in 1.5 sec. Only inside the Arena.')
ICON = 'ReplaceableTextures\\CommandButtons\\BTNHero_Altair_T2.blp'


def identity(obj):
    return obj['new_id']['text'] or obj['old_id']['text']


def main():
    ids = json.loads(IDS.read_text())
    editable, baseline = ROOT/'object-data', ROOT/'.object-data-raw'
    documents = workspace.prepare_documents(editable, baseline)[0]
    used = {identity(o) for d in documents for g in ('original_objects', 'custom_objects') for o in d[g]}
    altair = set(ids.values())
    for doc in documents:
        for obj in doc['custom_objects']:
            for m in obj['modifications']:
                if m['field']['text'] == 'Ncl6' and m['data'].get('value') == ORDER and identity(obj) in altair - {ids.get('T2')}:
                    raise SystemExit(f'order {ORDER} already used by Altair {identity(obj)}')
    new_id = ids.get('T2') or allocate('A', used)
    build = json.loads((ROOT/'.vscode/wos-build.json').read_text(encoding='utf-8'))
    strings = raw.parse_wts(Path(build['mainMap'])/'war3map.wts')
    for doc in documents:
        if doc['kind'] != 'abilities':
            continue
        skin = 'Skin' in doc['source_file']
        source = next((o for o in doc['custom_objects'] if identity(o) == ids['T']), None)
        if source is None:
            continue
        clone = clone_object(source, new_id, {}, strings)
        if skin:
            set_field(clone, 'atp1', TITLE, 'string', 1)
            set_field(clone, 'aub1', TEXT, 'string', 1)
            set_field(clone, 'aret', TITLE, 'string')
            set_field(clone, 'arut', TEXT, 'string')
            set_field(clone, 'aart', ICON, 'string', leveled=False)
            set_field(clone, 'arar', ICON, 'string', leveled=False)
            set_field(clone, 'anam', 'Altair T2', 'string', leveled=False)
        else:
            set_field(clone, 'Ncl6', ORDER, 'string', 1, 6)
            set_field(clone, 'acdn', 10.0, 'unreal', 1)
            set_field(clone, 'amcs', 0, 'int', 1)
            clone['modifications'] = [m for m in clone['modifications'] if m['field']['text'] not in ('arlv', 'alsk')]
        doc['custom_objects'] = [o for o in doc['custom_objects'] if identity(o) != new_id] + [clone]
        raw.dump_json(baseline/raw.OUTPUT_NAMES[doc['source_file']], doc)
    for kind, (view, metadata) in workspace.views_from_raw(documents, ROOT/'libs/common.j').items():
        raw.dump_json(editable/workspace.CATEGORY_FILES[kind], view)
        raw.dump_json(baseline/'workspace-meta'/workspace.CATEGORY_FILES[kind], metadata)
    ids['T2'] = new_id
    IDS.write_text(json.dumps(ids, indent=2) + '\n')
    print('Altair T2 staged as', new_id)


if __name__ == '__main__':
    main()
