"""Core Drill visual buffs A12C / A12D are Inner Fire (Ainf) copies with 5 levels
(= 1..5 stacks). Only level 1 zeroed Inf1 (damage increase), Inf2 (armor) and
Inf3 (life regen); levels 2-5 fell back to the stock Inner Fire values, so 2+
stacks gave real bonus damage/armor on top of the scripted +4.25% per stack.
Copies the level-1 zero values to levels 2..5 (idempotent). 2026-11-26."""
from pathlib import Path
import copy
import sys

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'tools'))

import war3_object_data as raw
import war3_object_workspace as objects

ABILITIES = ('A12C', 'A12D')
FIELDS = ('Inf1', 'Inf2', 'Inf3')


def main():
    documents, _ = objects.prepare_documents(ROOT / 'object-data', ROOT / '.object-data-raw')
    changed = 0
    for document in documents:
        if document['kind'] != 'abilities' or document['source_file'].lower().startswith('war3mapskin'):
            continue
        for group in ('original_objects', 'custom_objects'):
            for obj in document[group]:
                if objects.object_id(obj) not in ABILITIES:
                    continue
                mods = obj['modifications']
                levels = max([m.get('level', 0) for m in mods if m['field']['text'] == 'adur'] or [5])
                for field in FIELDS:
                    base = next((m for m in mods if m['field']['text'] == field and m.get('level') == 1), None)
                    if base is None:
                        raise SystemExit(f'{objects.object_id(obj)}: no level-1 {field}')
                    for level in range(2, levels + 1):
                        if any(m['field']['text'] == field and m.get('level') == level for m in mods):
                            continue
                        mod = copy.deepcopy(base)
                        mod['level'] = level
                        mods.append(mod)
                        changed += 1
                        print(f'{objects.object_id(obj)} {field} level {level} = {mod["data"]["value"]}')
    if not changed:
        print('Nothing to change')
        return
    for document in documents:
        raw.encode_object_file(document, document['source_file'])
        raw.dump_json(ROOT / '.object-data-raw' / raw.OUTPUT_NAMES[document['source_file']], document)
    for kind, (editable, metadata) in objects.views_from_raw(documents, ROOT / 'libs/common.j').items():
        raw.dump_json(ROOT / 'object-data' / objects.CATEGORY_FILES[kind], editable)
        raw.dump_json(ROOT / '.object-data-raw/workspace-meta' / objects.CATEGORY_FILES[kind], metadata)
    print(f'{changed} modifications added')


if __name__ == '__main__':
    main()
