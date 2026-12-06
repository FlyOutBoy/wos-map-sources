"""Snowball arena item (04.12): based on Funny Present (item I00S, ability A02G - ANcl point/unit target).

Item: no stats, not sold in the shop (0 gold, not pawnable), ground model wos_SnowballGround.mdx, icon BTNItem_Snowball.
Ability: 0 mana, 8 sec cooldown, range 1600, own order id "parasite" (Funny Present uses acolyteharvest).
The arena spawn points, one-per-hero pickup, removal on drop and the throw are code (Items.j SnowballItem).
Idempotent: rawcodes are kept in object-data/items-snowball-ids.json.
"""
import json
from pathlib import Path
import re

from integrate_crocodile_main_objects import allocate, clone_object, set_field
import war3_object_data as raw
import war3_object_workspace as objects

ROOT = Path(__file__).resolve().parents[1]
IDS = ROOT / 'object-data/items-snowball-ids.json'
TOOLTIP = ('Active: Throws a snowball in the aimed direction. It hits the first unit on its way, ally or enemy, '
           'and pushes it 75 units. No damage.\nOnly one snowball per hero; a dropped snowball melts.\n'
           'Cast / flight range: 1600\nCooldown: 8 sec.')


def stage():
    editable, raw_dir = ROOT / 'object-data', ROOT / '.object-data-raw'
    documents, _ = objects.prepare_documents(editable, raw_dir)
    indexed = {doc['source_file']: doc for doc in documents}
    used = {objects.object_id(obj) for doc in documents for key in ('original_objects', 'custom_objects')
            for obj in doc[key]}
    for folder in ('triggers', 'test_map'):
        for path in (ROOT / folder).rglob('*'):
            if path.is_file() and path.suffix in {'.j', '.json'}:
                used.update(re.findall(r"""['"]([AI][A-Z\d]{3})['"]""", path.read_text(encoding='utf-8-sig', errors='replace')))
    for path in editable.glob('*-ids.json'):
        used.update(v for v in json.loads(path.read_text(encoding='utf-8-sig')).values() if isinstance(v, str))
    ids = json.loads(IDS.read_text(encoding='utf-8-sig')) if IDS.exists() else {}
    used.update(ids.values())
    config = json.loads((ROOT / '.vscode/wos-build.json').read_text(encoding='utf-8-sig'))
    strings = raw.parse_wts(Path(config['mainMap']) / 'war3map.wts')

    def ensure(label, template, extension):
        if label not in ids:
            ids[label] = allocate(template[0], used)
        new_id = ids[label]
        pair = []
        for stem in ('war3map', 'war3mapSkin'):
            doc = indexed[stem + extension]
            by_id = {objects.object_id(obj): obj for obj in doc['custom_objects']}
            if new_id not in by_id:
                by_id[new_id] = clone_object(by_id[template], new_id, {}, strings)
                doc['custom_objects'].append(by_id[new_id])
            pair.append(by_id[new_id])
        return pair

    ability, ability_skin = ensure('SnowballAbility', 'A02G', '.w3a')
    ability['modifications'] = [m for m in ability['modifications'] if m.get('level', 0) <= 1]
    for field, value, kind, level, pointer in (
            ('alev', 1, 'int', 0, 0), ('amcs', 0, 'int', 1, 0), ('acdn', 8.0, 'unreal', 1, 0),
            ('aran', 1600.0, 'unreal', 1, 0), ('Ncl6', 'parasite', 'string', 1, 6),
            ('Ncl1', 0.0, 'unreal', 1, 1), ('Ncl3', 1, 'int', 1, 3), ('Ncl5', 0, 'int', 1, 5),
            ('Ncl2', 3, 'int', 1, 2), ('Ncl4', 0.0, 'unreal', 1, 4)):
        set_field(ability, field, value, kind, level, pointer)
    ability_skin['modifications'] = [m for m in ability_skin['modifications'] if m.get('level', 0) <= 1]
    for field, value in (('anam', 'Item Snowball'), ('atp1', 'Snowball'), ('aub1', TOOLTIP),
                         ('aret', 'Snowball'), ('arut', TOOLTIP),
                         ('aart', r'ReplaceableTextures\CommandButtons\BTNItem_Snowball.blp'),
                         ('arar', r'ReplaceableTextures\CommandButtons\BTNItem_Snowball.blp')):
        set_field(ability_skin, field, value, 'string', 1 if field in ('atp1', 'aub1') else 0)

    item, item_skin = ensure('Snowball', 'I00S', '.w3t')
    item['modifications'] = [m for m in item['modifications'] if m['field']['text'] != 'isel']
    for field, value, kind in (('iabi', ids['SnowballAbility'], 'string'), ('igol', 0, 'int'),
                               ('icid', ids['SnowballAbility'], 'string'), ('iusa', 1, 'int'),
                               ('ipaw', 0, 'int')):
        set_field(item, field, value, kind, leveled=False)
    for field, value in (('unam', 'Snowball'), ('utip', 'Snowball'), ('utub', TOOLTIP), ('ides', TOOLTIP),
                         ('iico', r'ReplaceableTextures\CommandButtons\BTNItem_Snowball.blp'),
                         ('ifil', r'war3mapImported\wos_SnowballGround.mdx')):
        set_field(item_skin, field, value, leveled=False)

    for name in ('war3map.w3t', 'war3mapSkin.w3t', 'war3map.w3a', 'war3mapSkin.w3a'):
        raw.encode_object_file(indexed[name], name)
        raw.dump_json(raw_dir / raw.OUTPUT_NAMES[name], indexed[name])
    views = objects.views_from_raw(documents, ROOT / 'libs/common.j')
    for kind in ('items', 'abilities'):
        view, metadata = views[kind]
        name = objects.CATEGORY_FILES[kind]
        raw.dump_json(editable / name, view)
        raw.dump_json(raw_dir / 'workspace-meta' / name, metadata)
    raw.dump_json(IDS, ids)
    print(json.dumps(ids, indent=2))


if __name__ == '__main__':
    stage()
