"""TEST-only A/B unit H006 = copy of Nahida H005 with the untouched source model (wos_Nahida_Orig.mdx), 17.11.
Created next to Nahida by test_map/profiles/Nahida/base/Init/Start.j to compare the model placement in game.

    python tools/stage_nahida_ab.py
"""
from pathlib import Path
import copy

import war3_object_data as raw
import war3_object_workspace as objects
from integrate_crocodile_main_objects import clone_object, set_field

ROOT = Path(__file__).resolve().parents[1]
PROFILE = ROOT/'test_map/profiles/Nahida'
MODEL = r'war3mapImported\wos_Nahida_Orig.mdx'


def main():
    test, _ = objects.prepare_documents(PROFILE/'object-data', PROFILE/'.object-data-raw')
    strings = raw.parse_wts(PROFILE/'unpacked/war3map.wts')
    for d in test:
        if d['kind'] != 'units':
            continue
        skin = d['source_file'].startswith('war3mapSkin')
        src = next(o for o in d['custom_objects'] if objects.object_id(o) == 'H005')
        obj = clone_object(src, 'H006', {}, strings)
        if skin:
            set_field(obj, 'umdl', MODEL, 'string', leveled=False)
            set_field(obj, 'unam', 'Nahida (original model)', 'string', leveled=False)
            set_field(obj, 'upro', 'Original model', 'string', leveled=False)
        else:
            set_field(obj, 'ufil', MODEL, 'string', leveled=False)
            set_field(obj, 'uhab', '', 'string', leveled=False)
        d['custom_objects'] = [o for o in d['custom_objects'] if objects.object_id(o) != 'H006'] + [copy.deepcopy(obj)]
    rawdir = PROFILE/'.object-data-raw'
    for d in test:
        raw.encode_object_file(d, d['source_file'])
        raw.dump_json(rawdir/raw.OUTPUT_NAMES[d['source_file']], d)
    for kind, (editable, metadata) in objects.views_from_raw(test, ROOT/'libs/common.j').items():
        raw.dump_json(PROFILE/'object-data'/objects.CATEGORY_FILES[kind], editable)
        raw.dump_json(rawdir/'workspace-meta'/objects.CATEGORY_FILES[kind], metadata)
    print('H006 staged')


if __name__ == '__main__':
    main()
