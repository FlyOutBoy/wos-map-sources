"""Stage the 2026-11-12 item update in MAIN object data (idempotent).

New Evolved items (recipe = base + Pakkun +5, gold icons from tools/build_item_icons.py):
  Turbo Neko Evolved (12500), Bunshin Scroll Evolved, Urahara Set Evolved, Incursio Evolved,
  Hiraishin Evolved (10000 each), Kairoseki Cuffs Evolved (12000). Each gets its own active (own cooldown group) and +3 stats over its base.
Changed: Turbo Neko cast range 1250 -> 1600; Five Elements Seal text (3% max HP loss).
Allocated rawcodes: object-data/items-2026-11-12-ids.json.

    python tools/stage_items_2026_11_12.py
"""
from pathlib import Path
import json
import re

import war3_object_data as raw
import war3_object_workspace as objects
from integrate_crocodile_main_objects import allocate, clone_object, set_field

ROOT = Path(__file__).resolve().parents[1]
IDS_PATH = ROOT / 'object-data/items-2026-11-12-ids.json'
ICON = 'ReplaceableTextures\\CommandButtons\\BTNItem_{}.blp'

NEW_OBJECTS = [  # label, kind, template
    ('TurboEvo', 'items', 'I02A'), ('TurboEvoActive', 'abilities', 'A0CX'),
    ('TurboEvoBuffAbi', 'abilities', 'A01E'), ('TurboEvoBuff', 'buffs', 'B001'),
    ('BunshinEvo', 'items', 'I00V'), ('BunshinEvoActive', 'abilities', 'A02I'),
    ('UraharaEvo', 'items', 'I00O'), ('UraharaEvoActive', 'abilities', 'A01B'),
    ('IncursioEvo', 'items', 'I00E'), ('IncursioEvoActive', 'abilities', 'A00Y'),
    ('HiraishinEvo', 'items', 'I01N'), ('HiraishinEvoActive', 'abilities', 'A076'),
    ('alst15', 'abilities', 'A172'), ('alst18', 'abilities', 'A172'),
    ('KairosekiEvo', 'items', 'I057'), ('KairosekiEvoActive', 'abilities', 'A13A'),
]

TURBO = ("+12 allstats\n+350 hp\nActive: Sweeps the target into a cyclone, making it invulnerable but fully disabled. "
         "On an ally, also removes debuffs.\nDuration: 2 sec.\nCast range: 1600\nCooldown: 30 sec.")
TURBO_EVO = ("+15 allstats\n+350 hp\nActive: Sweeps the target into a cyclone, making it invulnerable but fully disabled. "
             "On an ally, also removes debuffs and lets that ally steer the cyclone: it slowly moves (500 speed) "
             "to the point the ally clicks. Enemies cannot be steered.\nDuration: 3 sec.\nCast range: 1600\nCooldown: 30 sec.")
BUNSHIN_EVO = ("+18 allstats\n+350 hp\nActive: After a 1 sec delay, creates 2 illusions of your hero and makes you "
               "invisible for 2 sec. The illusions take 200% damage and deal 100% damage.\nDuration: 20 sec.\nCooldown: 23 sec.")
URAHARA_EVO = "+15 allstats\n+350 hp\n+100 ms\n+8 mp regen\nActive: Blinks up to 1300 range.\nCooldown: 15 sec."
INCURSIO_EVO = ("+130 ms\n+15 allstats\n+350 hp\n+10 hp regen\n+5 mp regen\nActive: Dashes the hero forward 750 range "
                "and grants 20% movement speed. For 4 sec, while the hero moves, it is pushed forward at an additional "
                "500 speed (up to 650 range).\nDuration: 4 sec.\nCooldown: 12 sec.")
HIRAISHIN_EVO = ("+18 allstats\n+350 hp\n+100 ms\n+20 hp regen\nActive: The hero instantly jumps behind the target "
                 "(range: 1350).\nEnemy: Deals 100 + 1.25x main stat as attack damage and marks the target for 25 sec.\n"
                 "Ally: Restores 200 MP to both the ally and the caster.\nCharges: 2. Each recharges in 12 sec, or 6 sec "
                 "after blinking to an ally or an already marked enemy.")
HIRAISHIN = ("+15 allstats\n+350 hp\n+70 ms\n+10 hp regen\nActive: The hero instantly jumps behind the target "
             "(range: 1350).\nEnemy: Deals 100 + 1.25x main stat as attack damage and places a mark. Recasting "
             "Hiraishin on a marked enemy reduces the cooldown by 50%.\nAlly: Restores 200 MP to both the ally and the "
             "caster and reduces the cooldown by 50%.\nMark duration: 25 sec.\nCooldown: 15 (7.5) sec.")
KAIROSEKI = ("+12 allstats\n+350 hp\nActive: Removes all positive buffs from an enemy hero and reduces the damage it "
             "deals by 18% for 4 sec.\nCast range: 1600\nCooldown: 20 sec.")
KAIROSEKI_EVO = ("+15 allstats\n+350 hp\nActive: Removes all positive buffs from an enemy hero and reduces the damage it "
                 "deals by 18% for 4 sec. The Kairoseki debuff |cffff0000cannot be dispelled|r, and for the first 3 sec "
                 "every positive buff on the target is removed continuously.\nCast range: 1600\nCooldown: 20 sec.")
SEAL = ("+25 agi\n+15 int\nActive: Seals an enemy hero for 9 sec with two seals. The mana seal |cffff0000cannot be "
        "dispelled|r: mana regeneration and mana restoration -100%. If the second seal is removed or the hero casts an "
        "ability, it is silenced for 2 sec (once). Every ability the sealed hero casts makes it lose 3% of its max HP "
        "(not damage; cannot drop below 5 HP).\nCast range: 1600\nCooldown: 35 sec.")

# label: (title, icon, active, stats, gold, tip, active cooldown, cast range or None)
EVOLVED = {
    'TurboEvo': ('Turbo Neko Evolved', 'TurboNekoEvolved', 'TurboEvoActive', 'alst15', 12500, TURBO_EVO, 30.0, 1600.0),
    'BunshinEvo': ('Bunshin Scroll Evolved', 'BunshinScrollEvolved', 'BunshinEvoActive', 'alst18', 10000, BUNSHIN_EVO, 23.0, None),
    'UraharaEvo': ('Urahara Set Evolved', 'UraharaSetEvolved', 'UraharaEvoActive', 'alst15', 10000, URAHARA_EVO, 15.0, None),
    'IncursioEvo': ('Incursio Evolved', 'IncursioEvolved', 'IncursioEvoActive', 'alst15', 10000, INCURSIO_EVO, 12.0, None),
    'HiraishinEvo': ('Hiraishin Evolved', 'HiraishinEvolved', 'HiraishinEvoActive', 'alst18', 10000, HIRAISHIN_EVO, 0.5, 1350.0),
    'KairosekiEvo': ('Kairoseki Cuffs Evolved', 'KairosekiEvolved', 'KairosekiEvoActive', 'alst15', 12000, KAIROSEKI_EVO, 20.0, 1600.0),
}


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
    for label, value in (('alst15', 15), ('alst18', 18)):
        for name, pointer in (('Iagi', 1), ('Iint', 2), ('Istr', 3)):
            data(i[label], name, value, 'int', 1, pointer)
        text('abilities', i[label], anam=f'Hero ALST + {value} (Evolved items)')

    for label, (title, icon, active, stats, gold, tip, cooldown, cast_range) in EVOLVED.items():
        item = obj('items', i[label])
        set_field(item, 'iabi', f'{i[active]},{i[stats]},A16E', leveled=False)
        set_field(item, 'igol', gold, 'int', leveled=False)
        set_field(item, 'icid', i[active], leveled=False)
        set_field(item, 'iusa', 1, 'int', leveled=False)
        text('items', i[label], unam=title, utip=title, utub=tip, ides=tip, iico=ICON.format(icon))
        data(i[active], 'acdn', cooldown, 'unreal')
        if cast_range is not None:
            data(i[active], 'aran', cast_range, 'unreal')
        text('abilities', i[active], anam='Item ' + title, aart=ICON.format(icon), atp1=title, aub1=tip)

    # Bunshin Evolved: 2 illusions, 200% damage taken (base 300%), 100% damage dealt.
    data(i['BunshinEvoActive'], 'Omi1', 2, 'int', 1, 1)
    data(i['BunshinEvoActive'], 'Omi2', 1.0, 'unreal', 1, 2)
    data(i['BunshinEvoActive'], 'Omi3', 2.0, 'unreal', 1, 3)

    # Turbo Neko Evolved: visible "steering" buff on an allied target (Ainf via BuffUnit01 "innerfire").
    data(i['TurboEvoBuffAbi'], 'abuf', i['TurboEvoBuff'], 'string')
    data(i['TurboEvoBuffAbi'], 'adur', 3.0, 'unreal')
    data(i['TurboEvoBuffAbi'], 'ahdu', 3.0, 'unreal')
    data(i['TurboEvoBuffAbi'], 'Inf1', 0.0, 'unreal', 1, 1)
    data(i['TurboEvoBuffAbi'], 'Inf2', 0, 'int', 1, 2)
    data(i['TurboEvoBuffAbi'], 'Inf3', 0.0, 'unreal', 1, 3)
    text('abilities', i['TurboEvoBuffAbi'], anam='Turbo Neko Evolved (steer buff)', aart=ICON.format('TurboNekoEvolved'))
    text('buffs', i['TurboEvoBuff'], ftip='Turbo Neko Evolved',
         fube='Click to steer the cyclone (500 speed).', fart=ICON.format('TurboNekoEvolved'), ftat='')

    # Base Turbo Neko: cast range 1600 (Seal / Inverted Spear already use 1600).
    data('A0CX', 'aran', 1600.0, 'unreal')
    text('items', 'I02A', utub=TURBO, ides=TURBO)
    text('items', 'I053', utub=SEAL, ides=SEAL)
    # Kairoseki Cuffs: cast range like Sukuna's Finger (900 -> 1600).
    data('A13A', 'aran', 1600.0, 'unreal')
    # Hiraishin: base CD is 15/7.5 sec. Evolved has 2 independently recharging charges (12/6 sec).
    # (native CD 0.5 between uses; at 0 charges the script holds the button until a charge returns).
    data('A076', 'acdn', 15.0, 'unreal')
    for active in ('A076', i['HiraishinEvoActive']):  # 12.11c: Hiraishin mana 125 -> 110
        data(active, 'amcs', 110, 'int')  # Charge recharge and the marked-target rule are in vJASS.
    text('items', 'I01N', utub=HIRAISHIN, ides=HIRAISHIN)
    set_field(obj('items', i['HiraishinEvo']), 'iuse', 2, 'int', leveled=False)
    set_field(obj('items', i['HiraishinEvo']), 'iper', 0, 'int', leveled=False)
    text('items', 'I057', utub=KAIROSEKI, ides=KAIROSEKI)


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
