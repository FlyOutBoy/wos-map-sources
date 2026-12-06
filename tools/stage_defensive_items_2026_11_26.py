"""Stage the 2026-11-26 defensive item buff in MAIN object data (idempotent).

Defensive set (max 2 per hero) after WOS App stats (win rate 35-47% vs 53% without them):
  HP  Jewel 1250->1750, Witch Sin / Oken / Black Clover 1000->1500, Emperor 750->1250, Susanoo 1250->1750.
      Items have at most 4 abilities (Emperor, Susanoo are full), so one shared HP ability per item is
      replaced by a private clone of A04S with the new total (HP750 / HP1250 / HP1500).
  Emperor armor A0I6 Idef 20 -> 25 (= BlueEmperor_PhysRes in Items.j, subtracted by GetItemPhysResPoints).
  Susanoo armor: own clone of A016 with Idef 15 (A016 stays 10 for Midnight Cloak / Adamantine Armor).
  Susanoo shield A0F6 level 1: 2 -> 2.5 sec.
Script values (resists, procs, cooldowns) live in Items.j / Systems1.j. Item texts: straight-percent
resistances are written as "+N% ... resistance" on every item that has them.
Allocated rawcodes: object-data/defensive-items-2026-11-26-ids.json.

    python tools/stage_defensive_items_2026_11_26.py
"""
from pathlib import Path
import json
import re

import war3_object_data as raw
import war3_object_workspace as objects
from integrate_crocodile_main_objects import allocate, clone_object, set_field

ROOT = Path(__file__).resolve().parents[1]
IDS_PATH = ROOT / 'object-data/defensive-items-2026-11-26-ids.json'

NEW_OBJECTS = [  # label, template, name
    ('HP750', 'A04S', 'Item Life +750 (defensive set)'),
    ('HP1250', 'A04S', 'Item Life +1250 (defensive set)'),
    ('HP1500', 'A04S', 'Item Life +1500 (defensive set)'),
    ('SusanooArmor', 'A016', 'Item Armor +15 (Susanoo Shield)'),
]
HP = {'HP750': 750, 'HP1250': 1250, 'HP1500': 1500}

# item -> ability list (labels are replaced by allocated ids)
ABILITIES = {
    'I020': ['A09U', 'A04S', 'HP750'],                   # Jewel: 1000 + 750
    'I00L': ['A01D', 'A04R', 'HP1500'],                  # Witch Sin
    'I00X': ['A04Q', 'A0I6', 'HP1250', 'A04R'],          # Emperor's Blue Armor
    'I00B': ['HP1500'],                                  # Oken
    'I013': ['HP1500'],                                  # Black Clover
    'I02N': ['A0F7', 'HP750', 'A04S', 'SusanooArmor'],   # Susanoo: 750 + 1000
}

# exact text edits on the current item text (applied to both extended tooltip and description)
TEXT = {
    'I020': [('+20 magic resistance', '+28% magic resistance'), ('+1250 hp', '+1750 hp'),
             ('+15 hp regen', '+25 hp regen'), ('Duration: 1.5 sec.', 'Duration: 2 sec.')],
    'I00L': [('+20 magic resistance', '+25% magic resistance'), ('+1000 hp', '+1500 hp'),
             ('additional 21% magic resistance', 'additional 30% magic resistance'),
             ('Immunity duration: 1.5 sec.', 'Immunity duration: 2 sec.')],
    'I00X': [('+20 physical resistance', '+25% physical resistance'), ('+750 hp', '+1250 hp'),
             ('by 27%', 'by 35%'), ('Cooldown: 20 sec.', 'Cooldown: 15 sec.')],
    'I00B': [('+1000 hp', '+1500 hp'), ('damage by 11% and grants 11 magic resistance',
                                       'damage by 15% and grants +15% magic resistance'),
             ('HP equal to 15% of', 'HP equal to 20% of')],
    'I013': [('+1000 hp', '+1500 hp'), ('+7.5% physical and magic damage reduction', '+10% physical and magic damage reduction'),
             ('and 1.5% damage reduction', 'and 2% damage reduction')],
    'I02N': [('+1250 hp', '+1750 hp'), ('+10 physical resistance', '+15% physical resistance'),
             ('accumulating 2000 damage', 'accumulating 1500 damage'), ('shield for 2 sec', 'shield for 2.5 sec'),
             ('Mana cost: 105 MP', 'Mana cost: 100 MP')],
    'I01M': [('physical resistance by 18%', 'physical resistance by 24%')],  # Nichirin
    'I01L': [('magic resistance by 18%', 'magic resistance by 24%')],        # True Zangetsu
}
# other items with straight-percent item resistance (GetItemPhysResPoints / item magic pool)
PERCENT = re.compile(r'\+(\d+) (physical|magic) resistance')
PERCENT_ITEMS = ('I00I', 'I00K', 'I00U', 'I02Q', 'I03V', 'I045')


def main_map():
    config = json.loads((ROOT / '.vscode/wos-build.json').read_text(encoding='utf-8-sig'))
    return Path(config['mainMap'])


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
    for label, value in HP.items():
        set_field(a[ids[label]], 'Ilif', value, 'int', 1, 1)
    set_field(a[ids['SusanooArmor']], 'Idef', 15, 'int', 1, 1)
    set_field(a['A0I6'], 'Idef', 25, 'int', 1, 1)
    set_field(a['A0F6'], 'adur', 2.5, 'unreal', 1, 0)
    set_field(a['A0F6'], 'ahdu', 2.5, 'unreal', 1, 0)

    t = index('war3map.w3t')
    skin_t = index('war3mapSkin.w3t')
    for item, abilities in ABILITIES.items():
        set_field(t[item], 'iabi', ','.join(ids.get(x, x) for x in abilities), leveled=False)

    def retext(item, edits):
        target = skin_t.get(item) or t[item]
        for field, view_key in (('utub', 'extended_tooltip'), ('ides', 'description')):
            text = view_items[item].get(view_key) or ''
            new = text
            for before, after in edits:
                new = new.replace(before, after)
            if new != text:
                set_field(target, field, new, leveled=False)
            elif edits and not any(after in text for _, after in edits):
                raise ValueError(f'{item} {view_key}: no edit matched')

    for item, edits in TEXT.items():
        retext(item, edits)
    for item in PERCENT_ITEMS:
        text = view_items[item].get('extended_tooltip') or ''
        retext(item, [(m.group(0), f'+{m.group(1)}% {m.group(2)} resistance') for m in PERCENT.finditer(text)])


def stage():
    view_items = json.loads((ROOT / 'object-data/items.json').read_text(encoding='utf-8'))
    view_items = view_items.get('items', view_items)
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
    for label, _, _ in NEW_OBJECTS:
        if label not in ids:
            ids[label] = allocate('A', used)
    configure(documents, ids, raw.parse_wts(main_map() / 'war3map.wts'), view_items)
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
