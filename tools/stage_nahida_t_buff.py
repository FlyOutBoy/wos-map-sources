"""Nahida T (Shrine of Maya) buff, TEST profile (2026-11-17).

  * A192 Nahida T Buff = copy of A191 (Ainf with zero bonuses, 12 s), buff B086;
  * B086 Shrine of Maya = copy of B085 (Binf): T icon, no target art (the code adds wos_Nahida_RotAura).
The temple keeps B086 on every unit inside (BuffUnit01 of the unit's owner, so enemies too); the bonuses
in test_map/heroes/Nahida.j go only to units carrying it.

    python tools/stage_nahida_t_buff.py
"""
from pathlib import Path
import copy
import re

import war3_object_data as raw
import war3_object_workspace as objects
from integrate_crocodile_main_objects import clone_object, set_field

ROOT = Path(__file__).resolve().parents[1]
PROFILE = ROOT/'test_map/profiles/Nahida'
ICON = r'ReplaceableTextures\CommandButtons\BTNHero_Nahida_T.blp'
TIP = 'Shrine of Maya'
TEXT = ('Inside Nahida\'s Shrine of Maya. Allies: +40 main stat (heroes) and 2% of maximum mana every second. '
        'Enemies: linked for Tri-Karma. Elemental reactions inside deal 2x damage.')
T_AOE = 1350.0  # = NahidaT_Aoe in test_map/heroes/Nahida.j
CLONES = {'abilities': ('A191', 'A192'), 'buffs': ('B085', 'B086')}


def main():
    test, _ = objects.prepare_documents(PROFILE/'object-data', PROFILE/'.object-data-raw')
    strings = raw.parse_wts(PROFILE/'unpacked/war3map.wts')
    for d in test:
        if d['kind'] not in CLONES:
            continue
        old, new = CLONES[d['kind']]
        skin = d['source_file'].startswith('war3mapSkin')
        src = next((o for o in d['custom_objects'] if objects.object_id(o) == old), None)
        if src is None:
            continue
        obj = clone_object(src, new, {}, strings)
        if d['kind'] == 'abilities':
            if skin:
                set_field(obj, 'anam', 'Nahida T Buff', 'string', leveled=False)
            else:
                set_field(obj, 'abuf', 'B086', 'string', 1, 0)
                set_field(obj, 'adur', 12.0, 'unreal', 1, 0)
                set_field(obj, 'ahdu', 12.0, 'unreal', 1, 0)
        elif skin:
            set_field(obj, 'fnam', 'Nahida T Buff', 'string', leveled=False)
            set_field(obj, 'ftip', TIP, 'string', leveled=False)
            set_field(obj, 'fube', TEXT, 'string', leveled=False)
            set_field(obj, 'fart', ICON, 'string', leveled=False)
            set_field(obj, 'ftat', '', 'string', leveled=False)
        d['custom_objects'] = [o for o in d['custom_objects'] if objects.object_id(o) != new] + [copy.deepcopy(obj)]
    # T marker = the shrine: AoE field and "radius N" in the texts follow NahidaT_Aoe (17.11 evening: 1350)
    for d in test:
        if d['kind'] != 'abilities':
            continue
        t = next((o for o in d['custom_objects'] if objects.object_id(o) == 'A18G'), None)
        if t is None:
            continue
        if not d['source_file'].startswith('war3mapSkin'):
            set_field(t, 'aare', T_AOE, 'unreal', 1, 0)
        for mod in t['modifications']:
            if mod['type'] == 'string':
                value = raw.resolve_trigger_string(objects.value_for_user(mod), strings) or objects.value_for_user(mod)
                fixed = re.sub(r'radius \d+', f'radius {int(T_AOE)}', value)
                if fixed != value:
                    mod['data'] = {'value': fixed}
    rawdir = PROFILE/'.object-data-raw'
    for d in test:
        raw.encode_object_file(d, d['source_file'])
        raw.dump_json(rawdir/raw.OUTPUT_NAMES[d['source_file']], d)
    for kind, (editable, metadata) in objects.views_from_raw(test, ROOT/'libs/common.j').items():
        raw.dump_json(PROFILE/'object-data'/objects.CATEGORY_FILES[kind], editable)
        raw.dump_json(rawdir/'workspace-meta'/objects.CATEGORY_FILES[kind], metadata)
    print('A192/B086 staged')


if __name__ == '__main__':
    main()
