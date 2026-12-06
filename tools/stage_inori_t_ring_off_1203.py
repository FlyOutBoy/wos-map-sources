"""Inori 03.12d: the T crystal ring is off (code OFF-0312d INORI-RING) - drop its sentence from A063 texts.

Main and skin, every text field. Idempotent.
"""
from pathlib import Path
import war3_object_data as raw
import war3_object_workspace as ws
from integrate_crocodile_main_objects import set_field
from normalize_tooltip_text import save

ROOT = Path(__file__).resolve().parents[1]
OLD = ' At the end of the cast a ring of crystals flies out from Inori, rooting enemies it passes for 3 sec.'


def stage():
    docs, _ = ws.prepare_documents(ROOT / 'object-data', ROOT / '.object-data-raw')
    changed = 0
    for d in docs:
        if d['kind'] != 'abilities':
            continue
        for o in d['custom_objects']:
            if ws.object_id(o) != 'A063':
                continue
            for m in list(o['modifications']):
                v = ws.value_for_user(m)
                if isinstance(v, str) and OLD in v:
                    set_field(o, m['field']['text'], v.replace(OLD, ''), 'string', m.get('level', 0), m.get('data_pointer', 0))
                    changed += 1
    for d in docs:
        if d['kind'] == 'abilities':
            raw.encode_object_file(d, d['source_file'])
            save(ROOT / '.object-data-raw' / raw.OUTPUT_NAMES[d['source_file']], d)
    for kind, (view, meta) in ws.views_from_raw(docs, ROOT / 'libs/common.j').items():
        if kind == 'abilities':
            save(ROOT / 'object-data' / ws.CATEGORY_FILES[kind], view)
            save(ROOT / '.object-data-raw/workspace-meta' / ws.CATEGORY_FILES[kind], meta)
    print('ok', changed)


if __name__ == '__main__':
    stage()
