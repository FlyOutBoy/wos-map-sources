"""Merge Altair's TEST objects into the MAIN project workspace (object-data + .object-data-raw).

Source: the packed TEST object files of the last TEST build (test_map/profiles/Altair/unpacked),
TRIGSTR strings resolved. Only Altair objects are copied (altair-ids.json; the unused W2 is skipped).
MAIN adjustments:
  * hero H004: MAIN base stats (as Ainz/Frostnova), AInv kept, Re:Creators description;
  * learn levels as Ainz: Q/W 1, E 6, R 10, T 25; level skip 4 (Q-R) / 3 (T);
  * unique channel orders (orders already used by other MAIN abilities are replaced);
  * no standard art/sound on any Altair ability (channel and dummy buff spells);
  * short object descriptions - numbers come from UniversalTooltips (SpellData).
Does not write the map; the normal MAIN check/save follows.
"""
from pathlib import Path
import copy
import json

import war3_object_data as raw
import war3_object_workspace as workspace
from integrate_crocodile_main_objects import set_field, clone_object

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT/'test_map/profiles/Altair/unpacked'

ORDERS = {'E': 'darkritual', 'R': 'cloudoffog', 'SQ': 'chainlightning', 'SW': 'flamestrike'}
LEARN = {'Q': (1, 4), 'W': (1, 4), 'E': (6, 4), 'R': (10, 4), 'T': (25, 3)}
NAMES = {
    'Q': ('PPSH Spray (Q)', 'Fires a burst from her PPSH at the target area, damaging and briefly stunning enemies.'),
    'W': ('Third / Ninth Movement (W)', 'Dashes to a unit. Ally: clears debuffs, heals over time and blocks one strong hit; enemies hitting the ally are struck by a falling sword. Enemy: strips its buffs once, deals magic damage and leaves Shield Break (shields fully pierced).'),
    'E': ('Outline Origin (E)', 'A sphere around Altair cuts hero cooldowns, strips enemy buffs and damages enemies. Restores broken decorations and a derailed round-end train.'),
    'R': ('Factor Mimic (R)', 'First cast copies the decorations in the area. Second cast hurls every copy at the target point from a portal behind her.'),
    'T': ('Fate Reconstruction (T)', 'Opens a portal that pulls up to 4 units into an alternate realm. They return to the portal when the realm ends. The portal can be moved once; press G to end the realm early.'),
    'F': ('The Vicissitudes of Fortune (F)', 'The next strong enemy hit is blocked and answered by a volley of swords.'),
    'G': ('Meta Change (G)', 'Switches to Sword Princess and grants sword stacks. Needs sword stacks; replaced by Close Realm while the realm is open.'),
    'SQ': ('Sword Rush (Q)', 'Rushes forward with her swords, hitting every enemy on the way as an attack.'),
    'SW': ('Sword Volley (W)', 'Fires a fan of swords; each explodes on the first enemy it reaches.'),
    'SE': ('Spinning Swords (E)', 'A ring of swords spins around her. Recasting strengthens it. Enemies attacking her deal less attack damage.'),
    'SR': ('Shield of Swords (R)', 'A wheel of swords shields her front; she is invulnerable while it stands. Press S to end it.'),
    'ST': ('Rain of Swords (T)', 'Rises and glides to the target point, raining swords on the area.'),
    'SF': ('Endless Swords (F)', 'Passive: gains sword stacks over time and from hero deaths. Toggle: attacks against her are weaker but cost stacks.'),
    'SG': ('Meta Change (G)', 'Returns to the Holopsicon form.'),
    'T_Close': ('Close Realm (G)', 'Ends Fate Reconstruction now: everyone returns to the portal.'),
}
ART_FIELDS = ('acat', 'atat', 'aeat')


def identity(obj):
    return obj['new_id']['text'] or obj['old_id']['text']


def stage():
    ids = json.loads((ROOT/'object-data/altair-ids.json').read_text())
    selected_ids = {v for k, v in ids.items() if k != 'W2'}
    slot_of = {v: k for k, v in ids.items()}
    strings = raw.parse_wts(SOURCE/'war3map.wts')
    docs = [raw.parse_object_file(p.read_bytes(), p.name, *raw.FORMAT_BY_EXTENSION[p.suffix], strings)
            for p in SOURCE.glob('*.w3*') if p.suffix in raw.FORMAT_BY_EXTENSION]
    editable, baseline = ROOT/'object-data', ROOT/'.object-data-raw'
    documents = workspace.prepare_documents(editable, baseline)[0]
    used_orders = {}
    for doc in documents:
        for obj in doc['custom_objects']:
            for m in obj['modifications']:
                if m['field']['text'] == 'Ncl6' and identity(obj) not in selected_ids:
                    used_orders.setdefault(str(m['data'].get('value', '')), identity(obj))
    for order in ORDERS.values():
        if order in used_orders:
            raise ValueError(f'Order {order} already used by {used_orders[order]}')

    skin_ids = {identity(obj) for doc in docs if doc['kind'] == 'abilities' and 'Skin' in doc['source_file']
                for obj in doc['custom_objects']}
    for doc in docs:
        skin = 'Skin' in doc['source_file']
        for obj in doc['custom_objects']:
            ident = identity(obj)
            if ident not in selected_ids:
                continue
            for m in obj['modifications']:
                if m['type'] == 'string':
                    value = m['data'].get('value', '')
                    m['data'] = {'value': raw.resolve_trigger_string(value, strings) or value}
            slot = slot_of.get(ident)
            levels = max([m.get('level', 0) for m in obj['modifications']] + [1])
            if doc['kind'] == 'abilities' and (skin or ident not in skin_ids):
                # Art lives in the skin file; objects without a skin part carry it in war3map.w3a.
                for level in range(1, levels + 1):
                    for field in ART_FIELDS:
                        set_field(obj, field, '', 'string', level, 0)
            if doc['kind'] == 'abilities':
                if not skin and slot in ORDERS:
                    for level in range(1, levels + 1):
                        set_field(obj, 'Ncl6', ORDERS[slot], 'string', level, 6)
                if not skin and slot in LEARN:
                    required, skip = LEARN[slot]
                    set_field(obj, 'aher', 1, 'int')
                    set_field(obj, 'arlv', required, 'int')
                    set_field(obj, 'alsk', skip, 'int')
                if skin and slot in NAMES:
                    title, text = NAMES[slot]
                    for level in range(1, levels + 1):
                        set_field(obj, 'atp1', title, 'string', level)
                        set_field(obj, 'aub1', text, 'string', level)
                    set_field(obj, 'aret', title, 'string')
                    set_field(obj, 'arut', text, 'string')
            if doc['kind'] == 'units' and ident == ids['hero']:
                if skin:
                    for field, value in [('unam', 'Altair'), ('upro', 'Military Uniform Princess'), ('utip', 'Altair'),
                                         ('utub', 'Re:Creators | Difficulty: Hard. Intelligence hero with two forms: '
                                                  'Holopsicon controls the battlefield, Sword Princess fights with sword stacks.')]:
                        set_field(obj, field, value, leveled=False)
                else:
                    for field, value, kind in [('uhpm', 450, 'int'), ('umpm', 400, 'int'), ('umvs', 290, 'int'),
                                               ('umvr', 1.75, 'unreal'), ('ua1b', 10, 'int'), ('ua1c', 1.8, 'unreal'),
                                               ('uinp', 1.85, 'unreal'), ('uabi', 'AInv', 'string')]:
                        set_field(obj, field, value, kind, leveled=False)
    changed = []
    for incoming in docs:
        chosen = [clone_object(obj, identity(obj), {}, strings) for obj in incoming['custom_objects'] if identity(obj) in selected_ids]
        if not chosen:
            continue
        target = next((d for d in documents if d['source_file'] == incoming['source_file']), None)
        if target is None:
            raise ValueError('MAIN has no '+incoming['source_file'])
        chosen_ids = {identity(obj) for obj in chosen}
        target['custom_objects'] = [obj for obj in target['custom_objects'] if identity(obj) not in chosen_ids] + chosen
        raw.dump_json(baseline/raw.OUTPUT_NAMES[target['source_file']], target)
        changed.append((incoming['source_file'], sorted(chosen_ids)))
    for kind, (view, metadata) in workspace.views_from_raw(documents, ROOT/'libs/common.j').items():
        raw.dump_json(editable/workspace.CATEGORY_FILES[kind], view)
        raw.dump_json(baseline/'workspace-meta'/workspace.CATEGORY_FILES[kind], metadata)
    for file, objects in changed:
        print(file, len(objects), ' '.join(objects))


if __name__ == '__main__':
    stage()
