"""Barragan G burn debuff (2026-11-26): a visible, dispellable debuff whose level = burn stacks.
Ability: clone of A0GC (Curse "Hirashin mark", dummy-cast with order "curse") with 6 levels,
miss chance 0 on every level, duration 3 s, buff level N = clone of B02R "Senescencia N/6".
The burn in Barragan.j lives only while the buff is on the target (any dispel ends it).
Idempotent: ids are kept in object-data/barragan-g-burn-ids.json."""
from pathlib import Path
import copy
import json
import re

import war3_object_data as raw
import war3_object_workspace as ws
from integrate_crocodile_main_objects import allocate, clone_object, set_field

ROOT = Path(__file__).resolve().parents[1]
PATH = ROOT / 'object-data/barragan-g-burn-ids.json'
TEMPLATE_ABILITY = 'A0GC'
TEMPLATE_BUFF = 'B02R'
LEVELS = 6
DURATION = 3.0
ICON = 'ReplaceableTextures\\CommandButtons\\BTNHero_Barragan_G.blp'


def used_ids(docs):
    used = {ws.object_id(o) for d in docs for o in d['original_objects'] + d['custom_objects']}
    for folder in ('triggers', 'test_map'):
        for p in (ROOT / folder).rglob('*.j'):
            used.update(re.findall(r"'([ABI][A-Z0-9]{3})'", p.read_text(encoding='utf-8-sig', errors='replace')))
    for p in (ROOT / 'object-data').glob('*-ids.json'):
        if p != PATH:
            used.update(re.findall(r'"([ABI][A-Z0-9]{3})"', p.read_text(encoding='utf-8')))
    return used


def doc(docs, name):
    return next(d for d in docs if d['source_file'] == name)


def obj(document, oid):
    return next((o for o in document['custom_objects'] if ws.object_id(o) == oid), None)


def ensure_clone(document, template, new_id, strings):
    if obj(document, new_id) is None:
        source = obj(document, template)
        document['custom_objects'].append(clone_object(source, new_id, {}, strings))
    return obj(document, new_id)


def stage():
    docs, _ = ws.prepare_documents(ROOT / 'object-data', ROOT / '.object-data-raw')
    used = used_ids(docs)
    ids = json.loads(PATH.read_text()) if PATH.exists() else {}
    used.update(ids.values())
    if 'ability' not in ids:
        ids['ability'] = allocate('A', used)
    for level in range(1, LEVELS + 1):
        key = f'buff{level}'
        if key not in ids:
            ids[key] = allocate('B', used)
    strings = raw.parse_wts(Path(json.loads((ROOT / '.vscode/wos-build.json').read_text(encoding='utf-8-sig'))['mainMap']) / 'war3map.wts')

    # Ability (base + skin)
    a = ensure_clone(doc(docs, 'war3map.w3a'), TEMPLATE_ABILITY, ids['ability'], strings)
    a_skin = ensure_clone(doc(docs, 'war3mapSkin.w3a'), TEMPLATE_ABILITY, ids['ability'], strings)
    miss = next(m for m in a['modifications'] if m.get('level') == 1 and m.get('data_pointer') == 1)
    a['modifications'] = [m for m in a['modifications'] if not (m.get('data_pointer') == 1 and m.get('level', 0) > 1)]
    set_field(a, 'alev', LEVELS, 'int', 0, 0)
    for level in range(1, LEVELS + 1):
        set_field(a, 'amcs', 0, 'int', level, 0)
        set_field(a, 'acdn', 0.0, 'unreal', level, 0)
        set_field(a, 'aran', 99999.0, 'unreal', level, 0)
        set_field(a, 'adur', DURATION, 'unreal', level, 0)
        set_field(a, 'ahdu', DURATION, 'unreal', level, 0)
        set_field(a, 'abuf', ids[f'buff{level}'], 'string', level, 0)
        set_field(a, 'atar', 'invulnerable,vulnerable', 'string', level, 0)
        if level > 1:
            extra = copy.deepcopy(miss)
            extra['level'] = level
            extra['data'] = {'value': 0.0}
            a['modifications'].append(extra)
        else:
            miss['data'] = {'value': 0.0}
    set_field(a_skin, 'anam', 'Barragan G - Senescencia burn (debuff)', 'string', 0, 0, leveled=False)

    # Buffs (base + skin)
    for level in range(1, LEVELS + 1):
        bid = ids[f'buff{level}']
        ensure_clone(doc(docs, 'war3map.w3h'), TEMPLATE_BUFF, bid, strings)
        b = ensure_clone(doc(docs, 'war3mapSkin.w3h'), TEMPLATE_BUFF, bid, strings)
        set_field(b, 'ftip', f'Senescencia {level}/{LEVELS}', 'string', leveled=False)
        set_field(b, 'fube', f'Burning: takes magic damage every second. {level}/{LEVELS} stacks; each stack adds more damage.', 'string', leveled=False)
        set_field(b, 'fart', ICON, 'string', leveled=False)
        set_field(b, 'ftat', '', 'string', leveled=False)
        set_field(b, 'fnsf', f'Barragan G burn {level}', 'string', leveled=False)
        set_field(b, 'fnam', f'Barragan G burn {level}', 'string', leveled=False)

    for d in docs:
        raw.encode_object_file(d, d['source_file'])
        raw.dump_json(ROOT / '.object-data-raw' / raw.OUTPUT_NAMES[d['source_file']], d)
    for kind, (editable, metadata) in ws.views_from_raw(docs, ROOT / 'libs/common.j').items():
        raw.dump_json(ROOT / 'object-data' / ws.CATEGORY_FILES[kind], editable)
        raw.dump_json(ROOT / '.object-data-raw/workspace-meta' / ws.CATEGORY_FILES[kind], metadata)
    raw.dump_json(PATH, ids)
    print(json.dumps(ids))


if __name__ == '__main__':
    stage()
