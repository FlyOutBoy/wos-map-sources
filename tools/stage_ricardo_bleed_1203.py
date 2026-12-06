"""Ricardo 03.12: Bleed static damage 20/40/60/80/100 (code RicardoBleed_Flat/FlatStep) in the F (A1A4) texts.

Replaces the old per-rank numbers in every A1A4 text field (main and skin). Idempotent.
"""
from pathlib import Path
import war3_object_data as raw
import war3_object_workspace as ws
from integrate_crocodile_main_objects import set_field
from normalize_tooltip_text import save

ROOT = Path(__file__).resolve().parents[1]
OLD = ('50/75/100/125/150', '33.5/50.25/67/83.75/100.5')
NEW = '20/40/60/80/100'


def stage():
    docs, _ = ws.prepare_documents(ROOT / 'object-data', ROOT / '.object-data-raw')
    changed = 0
    for d in docs:
        if d['kind'] != 'abilities':
            continue
        for o in d['custom_objects']:
            if ws.object_id(o) != 'A1A4':
                continue
            for m in list(o['modifications']):
                v = ws.value_for_user(m)
                if isinstance(v, str) and any(x in v for x in OLD):
                    for x in OLD:
                        v = v.replace(x, NEW)
                    set_field(o, m['field']['text'], v, 'string', m.get('level', 0), m.get('data_pointer', 0))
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
