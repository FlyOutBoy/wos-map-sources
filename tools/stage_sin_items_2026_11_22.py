"""Stage the 2026-11-22 Envy / Wrath Sin update in MAIN object data (idempotent).

Envy Sin gets an active (Absk clone of Wrath's A0E4): own green buff, pierces 40% of shields for 3 sec.
Wrath Sin active (A0E5 inner fire -> B01R): 100% shield pierce, duration 3 -> 6 sec.
Both: hitting an enemy shield with >= 100 damage grants +10 allstats, +50 ms, +50% attack speed
for 3 sec (refreshed by each such hit). The bonus abilities are private copies, so they never
collide with the same rawcode coming from an item. Logic: SinRush_* / LustSin in Systems2.
Allocated rawcodes: object-data/sin-items-2026-11-22-ids.json.

    python tools/stage_sin_items_2026_11_22.py
"""
from pathlib import Path
import json
import re

import war3_object_data as raw
import war3_object_workspace as objects
from integrate_crocodile_main_objects import allocate, clone_object, set_field

ROOT = Path(__file__).resolve().parents[1]
IDS_PATH = ROOT / 'object-data/sin-items-2026-11-22-ids.json'
ICON = 'ReplaceableTextures\\CommandButtons\\BTNItem_{}.blp'

NEW_OBJECTS = [  # label, kind, template
    ('EnvyActive', 'abilities', 'A0E4'), ('EnvyBuff', 'buffs', 'B01R'),
    ('RushStats', 'abilities', 'A00X'), ('RushMS', 'abilities', 'A008'), ('RushAS', 'abilities', 'A165'),
]

RUSH = ("Passive: Deal 30% more damage to shields with an absorb capacity.\n"
        "Passive: Hitting an enemy shield with 100+ damage grants +10 allstats, +50 ms and +50% attack speed "
        "for 3 sec (refreshed by each such hit).")
ENVY = ("+15 allstats\n+350 hp\n" + RUSH + "\nActive: Bypass 40% of shields for 3 sec.\nCooldown: 21 sec.")
WRATH = ("+19 allstats\n+450 hp\n" + RUSH + "\nActive: Bypass 100% of shields for 6 sec.\nCooldown: 21 sec.")


def main_map():
    config = json.loads((ROOT / '.vscode/wos-build.json').read_text(encoding='utf-8-sig'))
    return Path(config['mainMap'])


def configure(documents, ids, strings):
    by_file = {d['source_file']: d for d in documents}
    files = {'abilities': ('war3map.w3a', 'war3mapSkin.w3a'),
             'buffs': ('war3map.w3h', 'war3mapSkin.w3h'),
             'items': ('war3map.w3t', 'war3mapSkin.w3t')}

    def index(name):
        return {objects.object_id(o): o for o in by_file[name]['custom_objects']}

    for label, kind, template in NEW_OBJECTS:
        for name in files[kind]:
            existing = index(name)
            if ids[label] not in existing and template in existing:
                by_file[name]['custom_objects'].append(clone_object(existing[template], ids[label], {}, strings))

    def obj(kind, identity, skin=False):
        found = index(files[kind][1 if skin else 0]).get(identity)
        return found if found is not None or not skin else index(files[kind][0])[identity]

    def text(kind, identity, **fields):
        target = obj(kind, identity, skin=True)
        for field, value in fields.items():
            if kind in ('items', 'buffs'):
                set_field(target, field, value, leveled=False)
            else:
                set_field(target, field, value, level=1 if field in ('atp1', 'aub1') else 0)

    def data(identity, field, value, kind_name, level=1, pointer=0):
        set_field(obj('abilities', identity), field, value, kind_name, level, pointer)

    i = ids
    # Envy Sin active: berserk with its own visible buff, 3 sec.
    data(i['EnvyActive'], 'abuf', i['EnvyBuff'], 'string')
    data(i['EnvyActive'], 'adur', 3.0, 'unreal')
    data(i['EnvyActive'], 'ahdu', 3.0, 'unreal')
    data(i['EnvyActive'], 'acdn', 21.0, 'unreal')
    text('abilities', i['EnvyActive'], anam='Item Envy Sin', aart=ICON.format('EnvySin'), atp1='Envy Sin', aub1=ENVY)
    text('buffs', i['EnvyBuff'], ftip='Envy Sin', fube='Bypasses 40% of shields.', fart=ICON.format('EnvySin'),
         ftat='war3mapImported\\wos_brandi_green_increase.mdx')

    item = obj('items', 'I02D')
    set_field(item, 'iabi', f"{i['EnvyActive']},A00M,A16E", leveled=False)
    set_field(item, 'icid', i['EnvyActive'], leveled=False)
    set_field(item, 'iusa', 1, 'int', leveled=False)
    text('items', 'I02D', utub=ENVY, ides=ENVY)

    # Wrath Sin active: 3 -> 6 sec.
    data('A0E5', 'adur', 6.0, 'unreal')
    data('A0E5', 'ahdu', 6.0, 'unreal')
    text('items', 'I02E', utub=WRATH, ides=WRATH)
    text('abilities', 'A0E4', aub1=WRATH)
    text('buffs', 'B01R', fube='Bypasses 100% of shields.')

    # Shield-hit bonus (private copies).
    for name, pointer in (('Iagi', 1), ('Iint', 2), ('Istr', 3)):
        data(i['RushStats'], name, 10, 'int', 1, pointer)
    text('abilities', i['RushStats'], anam='Sin Shield Rush ALST + 10')
    data(i['RushMS'], 'Imvb', 50, 'int', 1, 1)
    text('abilities', i['RushMS'], anam='Sin Shield Rush MS + 50')
    data(i['RushAS'], 'Isx1', 0.5, 'unreal', 1, 1)
    text('abilities', i['RushAS'], anam='Sin Shield Rush AS + 50%')


def stage():
    documents, _ = objects.prepare_documents(ROOT / 'object-data', ROOT / '.object-data-raw')
    used = {objects.object_id(o) for d in documents for g in ('original_objects', 'custom_objects') for o in d[g]}
    for root in ('triggers', 'test_map'):
        for path in (ROOT / root).rglob('*'):
            if path.suffix in ('.j', '.json') and path.is_file():
                text = path.read_text(encoding='utf-8-sig', errors='replace')
                used.update(re.findall(r"'([ABI][A-Z0-9]{3})'", text))
                used.update(re.findall(r'"([ABI][A-Z0-9]{3})"\s*:', text))
    for path in (ROOT / 'object-data').glob('*-ids.json'):
        used.update(v for v in json.loads(path.read_text(encoding='utf-8')).values() if isinstance(v, str))
    ids = json.loads(IDS_PATH.read_text()) if IDS_PATH.exists() else {}
    used.update(ids.values())
    prefix = {'abilities': 'A', 'buffs': 'B', 'items': 'I'}
    for label, kind, _ in NEW_OBJECTS:
        if label not in ids:
            ids[label] = allocate(prefix[kind], used)
            used.add(ids[label])
    configure(documents, ids, raw.parse_wts(main_map() / 'war3map.wts'))
    for document in documents:
        raw.encode_object_file(document, document['source_file'])
        raw.dump_json(ROOT / '.object-data-raw' / raw.OUTPUT_NAMES[document['source_file']], document)
    for kind, (editable, metadata) in objects.views_from_raw(documents, ROOT / 'libs/common.j').items():
        raw.dump_json(ROOT / 'object-data' / objects.CATEGORY_FILES[kind], editable)
        raw.dump_json(ROOT / '.object-data-raw/workspace-meta' / objects.CATEGORY_FILES[kind], metadata)
    raw.dump_json(IDS_PATH, ids)
    print(json.dumps(ids, indent=1))


if __name__ == '__main__':
    stage()
