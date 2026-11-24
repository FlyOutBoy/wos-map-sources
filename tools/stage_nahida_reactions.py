"""Nahida TEST profile, Dendro reactions rework (2026-11-17). Only touches what the rework needs, keeps WE edits:
  * unit h0DC Dendro Core = clone of MAIN h008 "Fire" dummy: vulnerable (no Avul), ground (foot) so attacks reach it,
    model wos_Dendro_Core.mdx (tools/build_dendro_assets.py), 10000 HP (DmgSys cancels every hit: it never dies);
  * buff texts B080 Dendro / B081 Burning / B082 Bloom / B083 Catalyze (Quicken);
  * A03T durations: level 13 Burning 5 sec, level 15 Catalyze 8 sec (also set by code before each cast).
Numbers mirror the globals of triggers/Systems/DecorDestroy_and_Erza_Debuff.j.

    python tools/stage_nahida_reactions.py
"""
from pathlib import Path
import copy
import json

import war3_object_data as raw
import war3_object_workspace as objects
from integrate_crocodile_main_objects import clone_object, set_field

ROOT = Path(__file__).resolve().parents[1]
PROFILE = ROOT/'test_map/profiles/Nahida'
IDS_PATH = ROOT/'object-data/nahida-ids.json'
CORE = 'h0DC'
BUFFS = {
    'B080': ('Dendro', '15% less HP and mana regeneration and restoration. Duration: 5 sec.'),
    'B081': ('Burning (Dendro + Fire)', 'Takes 0.25 x main stat magic damage every 0.5 sec. Duration: 5 sec.'),
    'B082': ('Bloom (Dendro + Water)', 'A Dendro Core appears (max 3 per player, 6 sec): any hit pops it for 1 x main stat '
                                      'magic damage to every unit in 225. Fire: bursts at once (1.25x core damage, +15% radius). Lightning of '
                                      'the creator\'s team: shoots a lightning bolt at a random enemy (x1.25).'),
    'B083': ('Catalyze (Dendro + Lightning)', 'Takes 10% more physical and magic damage from heroes. Taking damage slows by 80% for 1 sec, at most every 2 sec. '
                                              'Duration: 8 sec.'),
}
A03T_DURATION = {13: 5.0, 15: 8.0}


def parts(documents, kind, identity):
    return [(d, o) for d in documents if d['kind'] == kind for grp in ('original_objects', 'custom_objects')
            for o in d[grp] if objects.object_id(o) == identity]


def put(test, kind, skin, obj):
    identity = objects.object_id(obj)
    dest = next(d for d in test if d['kind'] == kind and d['source_file'].startswith('war3mapSkin') == skin)
    dest['custom_objects'] = [o for o in dest['custom_objects'] if objects.object_id(o) != identity]
    dest['custom_objects'].append(copy.deepcopy(obj))


def main():
    main_docs, _ = objects.prepare_documents(ROOT/'object-data', ROOT/'.object-data-raw')
    test, _ = objects.prepare_documents(PROFILE/'object-data', PROFILE/'.object-data-raw')
    config = json.loads((ROOT/'.vscode/wos-build.json').read_text('utf-8-sig'))
    main_strings = raw.parse_wts(Path(config['mainMap'])/'war3map.wts')
    if parts(main_docs, 'units', CORE):
        raise ValueError(f'{CORE} is used in MAIN')

    # ---- Dendro Core unit ----
    for d, o in parts(main_docs, 'units', 'h008'):
        skin = d['source_file'].startswith('war3mapSkin')
        obj = clone_object(o, CORE, {}, main_strings)
        if skin:
            for f, v, k in [('umdl', r'war3mapImported\wos_Dendro_Core.mdx', 'string'), ('usca', 1.0, 'real'),
                            ('unam', 'Dendro Core', 'string'), ('ushu', '', 'string'),
                            ('uico', r'ReplaceableTextures\CommandButtons\BTNElem_Bloom.blp', 'string')]:
                set_field(obj, f, v, k, leveled=False)
        else:
            for f, v, k in [('uabi', '', 'string'), ('umvt', 'foot', 'string'), ('umvs', 0, 'int'),
                            ('uhpm', 10000, 'int'), ('uhpr', 0.0, 'unreal'), ('udtm', 0.5, 'unreal'),
                            ('ucol', 0.0, 'unreal'), ('uhom', 1, 'int')]:
                set_field(obj, f, v, k, leveled=False)
        put(test, 'units', skin, obj)

    # ---- buff texts ----
    for identity, (tip, text) in BUFFS.items():
        found = parts(test, 'buffs', identity)
        if not found:
            raise ValueError(f'missing buff {identity} (run stage_nahida.py first)')
        for d, o in found:
            if d['source_file'].startswith('war3mapSkin'):
                set_field(o, 'ftip', tip, 'string', leveled=False)
                set_field(o, 'fube', text, 'string', leveled=False)

    # ---- A03T durations ----
    for d, o in parts(test, 'abilities', 'A03T'):
        if not d['source_file'].startswith('war3mapSkin'):
            for level, duration in A03T_DURATION.items():
                set_field(o, 'adur', duration, 'unreal', level, 0)
                set_field(o, 'ahdu', duration, 'unreal', level, 0)
        else:
            for identity, level in (('B083', 15),):
                set_field(o, 'aub1', BUFFS[identity][1], 'string', level, 0)
            set_field(o, 'aub1', BUFFS['B081'][1], 'string', 13, 0)
            set_field(o, 'aub1', BUFFS['B082'][1], 'string', 14, 0)
            set_field(o, 'aub1', BUFFS['B080'][1], 'string', 12, 0)

    rawdir = PROFILE/'.object-data-raw'
    for d in test:
        raw.encode_object_file(d, d['source_file'])
        raw.dump_json(rawdir/raw.OUTPUT_NAMES[d['source_file']], d)
    for kind, (editable, metadata) in objects.views_from_raw(test, ROOT/'libs/common.j').items():
        raw.dump_json(PROFILE/'object-data'/objects.CATEGORY_FILES[kind], editable)
        raw.dump_json(rawdir/'workspace-meta'/objects.CATEGORY_FILES[kind], metadata)
    ids = json.loads(IDS_PATH.read_text('utf-8'))
    ids['DendroCore'] = CORE
    raw.dump_json(IDS_PATH, ids)
    print('Nahida reactions staged:', CORE, ', '.join(BUFFS))


if __name__ == '__main__':
    main()
