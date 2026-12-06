"""Stage the 2026-12-01 defensive item nerf in MAIN object data (idempotent).

HP   Black Clover 1500->1250 (A1B8 -> A1B7), Witch Sin 1500->1350 (A1B8 -> new HP1350),
     Jewel / Susanoo 1750->1500 (shared A1B6 750->500).
Armor Emperor A0I6 Idef 25->20 (= BlueEmperor_PhysRes), Susanoo A1B9 Idef 15->12 (= Susanoo_PhysRes).
Script values (resists, procs, Black Clover stacks, Susanoo threshold 1800, Nichirin / True Zangetsu 24%)
live in triggers/Items/Items.j. This script also updates the item texts.

    python tools/stage_defensive_items_2026_12_01.py
"""
from pathlib import Path
import json

import war3_object_data as raw
import war3_object_workspace as objects
from integrate_crocodile_main_objects import set_field, clone_object
import stage_defensive_items_2026_11_26 as base

ROOT = base.ROOT
IDS_PATH = ROOT / 'object-data/defensive-items-2026-12-01-ids.json'
OLD_IDS = json.loads(base.IDS_PATH.read_text())

NEW_OBJECTS = [('HP1350', 'A04S', 'Item Life +1350 (defensive set)')]

ABILITIES = {
    'I013': ['HP1250'],                    # Black Clover
    'I00L': ['A01D', 'A04R', 'HP1350'],    # Witch Sin
}

TEXT = {
    'I013': [('+1500 hp', '+1250 hp'), ('+10% physical and magic damage reduction', '+8% physical and magic damage reduction'),
             ('Every 100 magic', 'Every 150 magic'), ('damage taken by 6%.', 'damage taken by 4%.')],
    'I00B': [('damage by 15% and grants +15% magic resistance', 'damage by 12% and grants +12% magic resistance'),
             ('HP equal to 20% of', 'HP equal to 15% of')],
    'I00L': [('+25% magic resistance', '+20% magic resistance'), ('+1500 hp', '+1350 hp'),
             ('additional 30% magic resistance', 'additional 25% magic resistance')],
    'I00X': [('+25% physical resistance', '+20% physical resistance'), ('by 35%', 'by 30%')],
    'I020': [('+28% magic resistance', '+22% magic resistance'), ('+1750 hp', '+1500 hp')],
    'I02N': [('+1750 hp', '+1500 hp'), ('+15% physical resistance', '+12% physical resistance'),
             ('accumulating 1500 damage', 'accumulating 1800 damage')],
    'I01M': [('physical resistance by 18%', 'physical resistance by 24%')],
    'I01L': [('magic resistance by 18%', 'magic resistance by 24%')],
    # Armament Haki: the proc clears debuffs every 0.03 sec and blocks new ones while active (Systems1).
    'I04F': [('Blocks the next debuff or crowd control applied to you.',
              'Blocks the next debuff or crowd control applied to you, removes all debuffs and grants debuff immunity for 1 sec.')],
    'I050': [('applied to you and grants debuff immunity for 3 sec.',
              'applied to you, removes all debuffs and grants debuff immunity for 3 sec.')],
}


def configure(documents, ids, strings, view_items):
    by_file = {d['source_file']: d for d in documents}

    def index(name):
        return {objects.object_id(o): o for o in by_file[name]['custom_objects']}

    for label, template, _ in NEW_OBJECTS:
        for name in ('war3map.w3a', 'war3mapSkin.w3a'):
            existing = index(name)
            if ids[label] not in existing and template in existing:
                by_file[name]['custom_objects'].append(clone_object(existing[template], ids[label], {}, strings))
    a = index('war3map.w3a')
    skin_a = index('war3mapSkin.w3a')
    for label, _, name in NEW_OBJECTS:
        set_field(skin_a.get(ids[label]) or a[ids[label]], 'anam', name, 'string', 0, 0)
    set_field(a[ids['HP1350']], 'Ilif', 1350, 'int', 1, 1)
    set_field(a[OLD_IDS['HP750']], 'Ilif', 500, 'int', 1, 1)   # Jewel 1000+500, Susanoo 500+1000
    set_field(a[OLD_IDS['HP750']], 'anam', 'Item Life +500 (defensive set)', 'string', 0, 0)
    set_field(a[OLD_IDS['SusanooArmor']], 'Idef', 12, 'int', 1, 1)
    set_field(a['A0I6'], 'Idef', 20, 'int', 1, 1)

    t = index('war3map.w3t')
    skin_t = index('war3mapSkin.w3t')
    names = {**OLD_IDS, **ids}
    for item, abilities in ABILITIES.items():
        set_field(t[item], 'iabi', ','.join(names.get(x, x) for x in abilities), leveled=False)

    for item, edits in TEXT.items():
        target = skin_t.get(item) or t[item]
        for field, view_key in (('utub', 'extended_tooltip'), ('ides', 'description')):
            text = view_items[item].get(view_key) or ''
            new = text
            for before, after in edits:
                new = new.replace(before, after)
            if new != text:
                set_field(target, field, new, leveled=False)
            elif not all(after in text for _, after in edits):
                raise ValueError(f'{item} {view_key}: edits did not match')


def stage():
    view_items = json.loads((ROOT / 'object-data/items.json').read_text(encoding='utf-8'))
    view_items = view_items.get('items', view_items)
    documents, _ = objects.prepare_documents(ROOT / 'object-data', ROOT / '.object-data-raw')
    used = {objects.object_id(o) for d in documents for g in ('original_objects', 'custom_objects') for o in d[g]}
    for root in ('triggers', 'test_map'):
        for path in (ROOT / root).rglob('*'):
            if path.suffix in ('.j', '.json') and path.is_file():
                text = path.read_text(encoding='utf-8-sig', errors='replace')
                used.update(base.re.findall(r"'([ABI][A-Z0-9]{3})'", text))
                used.update(base.re.findall(r'"([ABI][A-Z0-9]{3})"\s*:', text))
    for path in (ROOT / 'object-data').glob('*-ids.json'):
        used.update(v for v in json.loads(path.read_text(encoding='utf-8')).values() if isinstance(v, str))
    ids = json.loads(IDS_PATH.read_text()) if IDS_PATH.exists() else {}
    used.update(ids.values())
    for label, _, _ in NEW_OBJECTS:
        if label not in ids:
            ids[label] = base.allocate('A', used)
    configure(documents, ids, raw.parse_wts(base.main_map() / 'war3map.wts'), view_items)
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
