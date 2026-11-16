"""Altair T ally pull marker (2026-11-15): allies are pulled into the realm without silence or slow.

Clones the W ally-shield dummy (A167, Bloodlust without bonuses) into a 1-level, 1 sec buff spell and
B076 into its own buff "Fate Reconstruction" (T icon, no target art). The open portal casts it on allies
in AltairT_Aoe; the buff marks the ally for the pull (enemies keep silence + slow).
Records "T_AllyPullSpell"/"T_AllyPull" in object-data/altair-ids.json. Same flow as stage_altair_t2.py:
editable-view edits are kept (prepare_documents), raw + views are rewritten. Does not write the map.
Idempotent (re-uses the recorded rawcodes).
"""
from pathlib import Path
import json

import war3_object_data as raw
import war3_object_workspace as workspace
from integrate_crocodile_main_objects import allocate, clone_object, set_field

ROOT = Path(__file__).resolve().parents[1]
IDS = ROOT/'object-data/altair-ids.json'
TITLE = 'Fate Reconstruction'
NAME = 'Altair T Ally Pull'
TEXT = 'Being pulled through the portal into the realm of the gods.'
ICON = 'ReplaceableTextures\\CommandButtons\\BTNHero_Altair_T.blp'
DURATION = 1.0


def identity(obj):
    return obj['new_id']['text'] or obj['old_id']['text']


def main():
    ids = json.loads(IDS.read_text())
    editable, baseline = ROOT/'object-data', ROOT/'.object-data-raw'
    documents = workspace.prepare_documents(editable, baseline)[0]
    used = {identity(o) for d in documents for g in ('original_objects', 'custom_objects') for o in d[g]}
    spell_id = ids.get('T_AllyPullSpell') or allocate('A', used)
    buff_id = ids.get('T_AllyPull') or allocate('B', used)
    build = json.loads((ROOT/'.vscode/wos-build.json').read_text(encoding='utf-8'))
    strings = raw.parse_wts(Path(build['mainMap'])/'war3map.wts')
    for doc in documents:
        skin = 'Skin' in doc['source_file']
        if doc['kind'] == 'abilities':
            source_id, new_id = ids['W_BuffSpell'], spell_id
        elif doc['kind'] == 'buffs':
            source_id, new_id = ids['W_Buff'], buff_id
        else:
            continue
        source = next((o for o in doc['custom_objects'] if identity(o) == source_id), None)
        if source is None:
            continue
        clone = clone_object(source, new_id, {}, strings)
        if doc['kind'] == 'abilities':
            if skin:
                clone['modifications'] = [m for m in clone['modifications'] if m.get('level', 0) <= 1]
                set_field(clone, 'anam', NAME, 'string', leveled=False)
                set_field(clone, 'atp1', TITLE, 'string', 1)
                set_field(clone, 'aub1', TEXT, 'string', 1)
                set_field(clone, 'aart', ICON, 'string', leveled=False)
                set_field(clone, 'auar', ICON, 'string', leveled=False)
            else:
                clone['modifications'] = [m for m in clone['modifications'] if m.get('level', 0) <= 1]
                set_field(clone, 'alev', 1, 'int', leveled=False)
                set_field(clone, 'abuf', buff_id, 'string', 1)
                set_field(clone, 'ahdu', DURATION, 'unreal', 1)
                set_field(clone, 'adur', DURATION, 'unreal', 1)
                for field in ('Blo1', 'Blo2', 'Blo3'):
                    set_field(clone, field, 0.0, 'unreal', 1, {'Blo1': 1, 'Blo2': 2, 'Blo3': 3}[field])
        elif skin:
            clone['modifications'] = [m for m in clone['modifications'] if m['field']['text'] not in ('ftat', 'fta0')]
            set_field(clone, 'fnam', NAME, 'string', leveled=False)
            set_field(clone, 'ftip', TITLE, 'string', leveled=False)
            set_field(clone, 'fube', TEXT, 'string', leveled=False)
            set_field(clone, 'fart', ICON, 'string', leveled=False)
        doc['custom_objects'] = [o for o in doc['custom_objects'] if identity(o) != new_id] + [clone]
        raw.dump_json(baseline/raw.OUTPUT_NAMES[doc['source_file']], doc)
    for kind, (view, metadata) in workspace.views_from_raw(documents, ROOT/'libs/common.j').items():
        raw.dump_json(editable/workspace.CATEGORY_FILES[kind], view)
        raw.dump_json(baseline/'workspace-meta'/workspace.CATEGORY_FILES[kind], metadata)
    ids['T_AllyPullSpell'] = spell_id
    ids['T_AllyPull'] = buff_id
    IDS.write_text(json.dumps(ids, indent=2) + '\n')
    print('Altair T ally pull staged as', spell_id, buff_id)


if __name__ == '__main__':
    main()
