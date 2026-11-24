"""Nahida H005 = copy of Frostnova H002 (its HP bar works in TEST), 17.11.
Changed: model, attack range, missile art, hero abilities, name/icon. A/B unit H006 removed.

    python tools/stage_nahida_unit.py
"""
from pathlib import Path
import copy

import war3_object_data as raw
import war3_object_workspace as objects
from integrate_crocodile_main_objects import clone_object, set_field

ROOT = Path(__file__).resolve().parents[1]
PROFILE = ROOT/'test_map/profiles/Nahida'
MODEL = r'war3mapImported\wos_Nahida.mdx'
ICON = r'ReplaceableTextures\CommandButtons\BTNHero_Nahida_Icon.blp'


def main():
    test, _ = objects.prepare_documents(PROFILE/'object-data', PROFILE/'.object-data-raw')
    strings = raw.parse_wts(PROFILE/'unpacked/war3map.wts')
    for d in test:
        if d['kind'] != 'units':
            continue
        skin = d['source_file'].startswith('war3mapSkin')
        d['custom_objects'] = [o for o in d['custom_objects'] if objects.object_id(o) not in ('H005', 'H006')]
        src = next((o for o in d['custom_objects'] if objects.object_id(o) == 'H002'), None)
        if src is None:
            continue
        obj = clone_object(src, 'H005', {}, strings)
        if skin:
            fields = [('umdl', MODEL, 'string'), ('unam', 'Nahida', 'string'), ('upro', 'Lesser Lord Kusanali', 'string'),
                      ('utip', 'Nahida', 'string'), ('uico', ICON, 'string'), ('ussi', ICON, 'string'),
                      ('ua1m', r'Abilities\Weapons\KeeperGroveMissile\KeeperGroveMissile.mdl', 'string')]
        else:
            fields = [('ufil', MODEL, 'string'), ('ua1r', 600, 'int'), ('ua2r', 625, 'int'),
                      ('uhab', 'A18C,A18D,A18E,A18F,A18G', 'string')]
        for f, v, k in fields:
            set_field(obj, f, v, k, leveled=False)
        d['custom_objects'].append(copy.deepcopy(obj))
    rawdir = PROFILE/'.object-data-raw'
    for d in test:
        raw.encode_object_file(d, d['source_file'])
        raw.dump_json(rawdir/raw.OUTPUT_NAMES[d['source_file']], d)
    for kind, (editable, metadata) in objects.views_from_raw(test, ROOT/'libs/common.j').items():
        raw.dump_json(PROFILE/'object-data'/objects.CATEGORY_FILES[kind], editable)
        raw.dump_json(rawdir/'workspace-meta'/objects.CATEGORY_FILES[kind], metadata)
    print('H005 = H002 copy')


if __name__ == '__main__':
    main()
