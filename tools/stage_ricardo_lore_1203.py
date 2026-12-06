"""Ricardo 03.12d: lore fixes (main + skin, every text field). Idempotent.

F (A1A4): a mark per 500 damage (RicardoF_MarkDamage), not per hit.
E (A19W): the target is held by stuns, no pause (03.12b).
W (A19V): cannot be cast while rooted (CastCheck DisableMoveRoot).
"""
from pathlib import Path
import war3_object_data as raw
import war3_object_workspace as ws
from integrate_crocodile_main_objects import set_field
from normalize_tooltip_text import save

ROOT = Path(__file__).resolve().parents[1]
FIX = {
    'A1A4': ('Enemy heroes gain a Vendetta Mark when they hit Ricardo or a nearby allied hero.',
             'Enemy heroes gain a Vendetta Mark for every 500 damage they deal to Ricardo or a nearby allied hero.'),
    'A19W': ('Throw the target behind Ricardo, then strike again.',
             'Throw the target behind Ricardo, then strike again. The target is held by stuns, not paused.'),
    'A19V': ('Dash to a unit or point and kick the first enemy caught. Right-click to steer.',
             'Dash to a unit or point and kick the first enemy caught. Right-click to steer. Cannot be cast while rooted.'),
}


def stage():
    docs, _ = ws.prepare_documents(ROOT / 'object-data', ROOT / '.object-data-raw')
    changed = 0
    for d in docs:
        if d['kind'] != 'abilities':
            continue
        for o in d['custom_objects']:
            oid = ws.object_id(o)
            if oid not in FIX:
                continue
            old, new = FIX[oid]
            for m in list(o['modifications']):
                v = ws.value_for_user(m)
                if isinstance(v, str) and old in v and new not in v:
                    set_field(o, m['field']['text'], v.replace(old, new), 'string', m.get('level', 0), m.get('data_pointer', 0))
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
