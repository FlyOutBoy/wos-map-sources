"""Merge Nahida's TEST objects into the MAIN project workspace (object-data + .object-data-raw), 2026-11-17.

Source: the packed TEST object files of the last TEST build (test_map/profiles/Nahida/unpacked), TRIGSTR resolved.
Copied: hero H005, abilities A18C-A18I, A190-A192, buffs B080-B086, Dendro Core unit h0DC (free in MAIN).
A03T (element dummy curse): MAIN object kept, only the TEST levels 11-15 (Dendro / Burning / Bloom / Quicken)
are added and alev = 15.
MAIN adjustments:
  * hero H005: MAIN base stats (as Altair/Frostnova, ranged 700), AInv, no uhab (skills are learned by code),
    Genshin Impact / Easy description, utip/ufil fixed (the TEST clone still said Altair);
  * learn levels as Altair: Q/W 1, E 6, R 10, T 25; level skip 4 (Q-R) / 3 (T);
  * channel orders that another MAIN ability already uses are replaced by free ones.
Does not write the map; the normal MAIN check/save follows.

    python tools/stage_nahida_release_objects.py
"""
from pathlib import Path
import json

import war3_object_data as raw
import war3_object_workspace as workspace
from integrate_crocodile_main_objects import set_field, clone_object

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT/'test_map/profiles/Nahida/unpacked'
LEARN = {'Q': (1, 4), 'W': (1, 4), 'E': (6, 4), 'R': (10, 4), 'T': (25, 3)}
SPARE_ORDERS = ['entanglingroots', 'tranquility', 'starfall', 'rejuvination', 'forceofnature', 'thorns',
                'barkskin', 'cyclone', 'faeriefire', 'mindrot', 'renewal', 'lifedrain', 'charm', 'blink']
HERO_UNIT = [('uhpm', 450, 'int'), ('umpm', 400, 'int'), ('umvs', 290, 'int'), ('umvr', 1.75, 'unreal'),
             ('ua1b', 10, 'int'), ('ua1c', 1.8, 'unreal'), ('uinp', 1.85, 'unreal'), ('ua1r', 700, 'int'),
             ('uabi', 'AInv', 'string'), ('uhab', '', 'string'), ('ufil', 'war3mapImported\\wos_Nahida.mdx', 'string')]
HERO_SKIN = [('unam', 'Nahida'), ('upro', 'Lesser Lord Kusanali'), ('utip', 'Nahida'),
             ('utub', 'Genshin Impact | Difficulty: Easy. Dendro support: links enemies with Tri-Karma, '
                      'feeds allies elemental reactions and opens the Shrine of Maya.')]


def identity(obj):
    return obj['new_id']['text'] or obj['old_id']['text']


def stage():
    ids = json.loads((ROOT/'object-data/nahida-ids.json').read_text())
    selected = set(ids.values()) | {'A192', 'B086'}
    slot_of = {v: k for k, v in ids.items()}
    strings = raw.parse_wts(SOURCE/'war3map.wts')
    docs = [raw.parse_object_file(p.read_bytes(), p.name, *raw.FORMAT_BY_EXTENSION[p.suffix], strings)
            for p in SOURCE.glob('*.w3*') if p.suffix in raw.FORMAT_BY_EXTENSION]
    editable, baseline = ROOT/'object-data', ROOT/'.object-data-raw'
    documents = workspace.prepare_documents(editable, baseline)[0]
    for doc in documents:
        for obj in doc['custom_objects']:
            if identity(obj) in selected:
                raise ValueError('MAIN already has ' + identity(obj))
    used_orders = set()
    for doc in documents:
        for obj in doc['custom_objects']:
            for m in obj['modifications']:
                if m['field']['text'] == 'Ncl6':
                    used_orders.add(str(m['data'].get('value', '')).casefold())
    spare = [o for o in SPARE_ORDERS if o not in used_orders]

    order_fix = {}
    for doc in docs:
        skin = 'Skin' in doc['source_file']
        for obj in doc['custom_objects']:
            ident = identity(obj)
            if ident not in selected:
                continue
            for m in obj['modifications']:
                if m['type'] == 'string':
                    value = m['data'].get('value', '')
                    m['data'] = {'value': raw.resolve_trigger_string(value, strings) or value}
            slot = slot_of.get(ident)
            levels = max([m.get('level', 0) for m in obj['modifications']] + [1])
            if doc['kind'] == 'abilities' and not skin:
                orders = {str(m['data'].get('value')) for m in obj['modifications'] if m['field']['text'] == 'Ncl6'}
                for order in orders:
                    if order.casefold() in used_orders:
                        new = order_fix.setdefault(ident, spare.pop(0))
                        for level in range(1, levels + 1):
                            set_field(obj, 'Ncl6', new, 'string', level, 6)
                if slot in LEARN:
                    required, skip = LEARN[slot]
                    set_field(obj, 'aher', 1, 'int')
                    set_field(obj, 'arlv', required, 'int')
                    set_field(obj, 'alsk', skip, 'int')
            if doc['kind'] == 'units' and ident == ids['hero']:
                if skin:
                    for field, value in HERO_SKIN:
                        set_field(obj, field, value, leveled=False)
                else:
                    for field, value, kind in HERO_UNIT:
                        set_field(obj, field, value, kind, leveled=False)

    changed = []
    for incoming in docs:
        target = next((d for d in documents if d['source_file'] == incoming['source_file']), None)
        chosen = [clone_object(obj, identity(obj), {}, strings) for obj in incoming['custom_objects']
                  if identity(obj) in selected]
        # A03T: MAIN object + TEST levels 11-15.
        a03t_test = next((o for o in incoming['custom_objects'] if identity(o) == 'A03T'), None)
        a03t_main = next((o for o in target['custom_objects'] if identity(o) == 'A03T'), None) if target else None
        if a03t_test is not None and a03t_main is not None:
            added = 0
            for m in a03t_test['modifications']:
                if m.get('level', 0) >= 11:
                    v = m['data'].get('value')
                    if m['type'] == 'string':
                        v = raw.resolve_trigger_string(v, strings) or v
                    set_field(a03t_main, m['field']['text'], v, m['type'], m['level'], m.get('data_pointer', 0))
                    added += 1
            if 'Skin' not in incoming['source_file']:
                set_field(a03t_main, 'alev', 15, 'int', 0, 0)
            changed.append((incoming['source_file'], ['A03T +%d level fields' % added]))
        if not chosen:
            if a03t_test is not None and target is not None:
                raw.dump_json(baseline/raw.OUTPUT_NAMES[target['source_file']], target)
            continue
        if target is None:
            raise ValueError('MAIN has no ' + incoming['source_file'])
        target['custom_objects'] = target['custom_objects'] + chosen
        raw.dump_json(baseline/raw.OUTPUT_NAMES[target['source_file']], target)
        changed.append((incoming['source_file'], sorted(identity(o) for o in chosen)))
    for kind, (view, metadata) in workspace.views_from_raw(documents, ROOT/'libs/common.j').items():
        raw.dump_json(editable/workspace.CATEGORY_FILES[kind], view)
        raw.dump_json(baseline/'workspace-meta'/workspace.CATEGORY_FILES[kind], metadata)
    for file, objects in changed:
        print(file, ' '.join(objects))
    print('orders replaced:', order_fix)


if __name__ == '__main__':
    stage()
