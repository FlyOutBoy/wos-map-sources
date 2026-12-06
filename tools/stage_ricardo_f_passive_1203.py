"""Ricardo F (A1A4) 03.12: base Agyb -> Aexh like the Patriot passives (A0EF), so PassiveCD_Start shows its 40 sec cooldown.

Keeps every existing modification (name, icons, tooltips, hotkey); adds the Aexh fields of A0EF (adur 1, exh1 1).
Idempotent.
"""
from pathlib import Path
import war3_object_data as raw
import war3_object_workspace as ws
from integrate_crocodile_main_objects import set_field
from normalize_tooltip_text import save

ROOT = Path(__file__).resolve().parents[1]


def stage():
    docs, _ = ws.prepare_documents(ROOT / 'object-data', ROOT / '.object-data-raw')
    touched = []
    for d in docs:
        if d['kind'] != 'abilities':
            continue
        for o in d['custom_objects']:
            if ws.object_id(o) == 'A1A4':
                o['old_id'] = {'text': 'Aexh', 'hex': 'Aexh'.encode('ascii').hex()}
                if d is next(x for x in docs if x['kind'] == 'abilities'):
                    set_field(o, 'adur', 1.0, 'unreal', 1)
                    set_field(o, 'exh1', 1, 'int', 1, 1)
                touched.append(d)
    assert touched, 'A1A4 not found'
    for d in touched:
        raw.encode_object_file(d, d['source_file'])
        save(ROOT / '.object-data-raw' / raw.OUTPUT_NAMES[d['source_file']], d)
    for kind, (view, meta) in ws.views_from_raw(docs, ROOT / 'libs/common.j').items():
        if kind == 'abilities':
            save(ROOT / 'object-data' / ws.CATEGORY_FILES[kind], view)
            save(ROOT / '.object-data-raw/workspace-meta' / ws.CATEGORY_FILES[kind], meta)
    print('ok', len(touched))


if __name__ == '__main__':
    stage()
