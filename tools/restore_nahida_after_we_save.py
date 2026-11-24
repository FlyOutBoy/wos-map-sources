"""2026-11-17: the WE save of Heroes/Nahida.w3x (Nahida moved from H005 to H002) dropped raw-only fields.

* restores every field that existed in the pre-save raw (backup of the receive) and is missing now
  (button positions abpx/arpx/arpy of Q/E/G/F/G — G sat on F's cell, durations ahdu/adur, cast acas, areas aare,
  A03T levels 11-15, A18C-G aher/arlv/alsk, A1F2 aite/areq, h0DC umvt/usca);
* H002 keeps what was edited in WE (umdl, uico, ussi, ua1m, unam, upro, uhab); every other field
  (stats, Art-File, scale, tooltips) is taken from the old Nahida H005 instead of the Frostnova leftovers.

    python tools/restore_nahida_after_we_save.py <replaced-.object-data-raw dir of the receive backup>
"""
from pathlib import Path
import copy
import json
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
import war3_object_data as raw  # noqa: E402
import war3_object_workspace as objects  # noqa: E402
from integrate_crocodile_main_objects import set_field  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
PROFILE = ROOT/'test_map/profiles/Nahida'
KEEP_H002 = {'umdl', 'uico', 'ussi', 'ua1m', 'unam', 'upro', 'uhab'}
TEXTS = {'utip': 'Nahida', 'utub': 'Genshin Impact | Intelligence. Dendro support: Dendro debuffs, Tri-Karma links and '
         'the Shrine of Maya empower elemental reactions.'}


def mkey(m):
    return (m['field']['text'], m.get('level', 0), m.get('data_pointer', 0))


def main(old_dir):
    test, _ = objects.prepare_documents(PROFILE/'object-data', PROFILE/'.object-data-raw')
    log = []
    for d in test:
        name = raw.OUTPUT_NAMES[d['source_file']]
        old_path = Path(old_dir)/name
        if not old_path.exists():
            continue
        old = {o['new_id']['text']: o for o in json.loads(old_path.read_text('utf-8'))['custom_objects']}
        for o in d['custom_objects']:
            oid = objects.object_id(o)
            have = {mkey(m) for m in o['modifications']}
            if oid == 'H002' and 'H005' in old:
                src = old['H005']
                o['modifications'] = [m for m in o['modifications'] if m['field']['text'] in KEEP_H002]
                for m in src['modifications']:
                    f = m['field']['text']
                    if f in KEEP_H002:
                        continue
                    if f in TEXTS:
                        set_field(o, f, TEXTS[f], 'string', leveled=False)
                    else:
                        o['modifications'].append(copy.deepcopy(m))
                log.append(f'{name} H002 <- H005 ({len(src["modifications"])} fields, kept {sorted(KEEP_H002)})')
                continue
            if oid not in old:
                continue
            for m in old[oid]['modifications']:
                if mkey(m) not in have and not str(m['data'].get('value', '')).startswith('TRIGSTR_'):
                    o['modifications'].append(copy.deepcopy(m))
                    log.append(f'{name} {oid} +{mkey(m)}')
    rawdir = PROFILE/'.object-data-raw'
    for d in test:
        raw.encode_object_file(d, d['source_file'])
        raw.dump_json(rawdir/raw.OUTPUT_NAMES[d['source_file']], d)
    for kind, (editable, metadata) in objects.views_from_raw(test, ROOT/'libs/common.j').items():
        raw.dump_json(PROFILE/'object-data'/objects.CATEGORY_FILES[kind], editable)
        raw.dump_json(rawdir/'workspace-meta'/objects.CATEGORY_FILES[kind], metadata)
    print('\n'.join(log))
    print('restored', len(log))


if __name__ == '__main__':
    main(sys.argv[1])
