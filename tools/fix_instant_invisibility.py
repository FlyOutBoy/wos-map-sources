"""Instant invisibility for the Permanent Invisibility (Apiv) abilities (2026-11-15).

For Apiv the Duration fields (adur/ahdu) are the fade-in time: the unit only becomes invisible after it.
A03W (Erza/Takeshi buffs) already uses 0 and is instant; the stock Apiv row (Toji R, 0.5 s) and
A0HZ (Cup of Tea Evolved, Bunshin Scroll Evolved, 0.25 s) faded in. The fields are raw-only
(object-data/abilities.json has no duration keys), so this stages them in .object-data-raw like
fix_cc_hero_durations.py; `sync ... save` writes them into the map. Re-run after a World Editor REBASE.

    python tools/fix_instant_invisibility.py
"""
from pathlib import Path
import war3_object_data as raw
import war3_object_workspace as objects

ROOT = Path(__file__).resolve().parents[1]
TARGETS = ('Apiv', 'A0HZ', 'A03W')
FIELDS = ('adur', 'ahdu')


def stage():
    documents, _ = objects.prepare_documents(ROOT / 'object-data', ROOT / '.object-data-raw')
    changed = []
    for d in documents:
        if d['kind'] != 'abilities' or d['source_file'] != 'war3map.w3a':
            continue
        for group in ('original_objects', 'custom_objects'):
            for obj in d[group]:
                oid = objects.object_id(obj)
                if oid not in TARGETS:
                    continue
                for m in obj['modifications']:
                    if m['field']['text'] in FIELDS and m['data'].get('value') != 0.0:
                        changed.append('%s %s lv%s %s -> 0' % (oid, m['field']['text'], m.get('level'), m['data'].get('value')))
                        m['data'] = {'value': 0.0}
    for d in documents:
        if d['kind'] == 'abilities':
            raw.encode_object_file(d, d['source_file'])
            raw.dump_json(ROOT / '.object-data-raw' / raw.OUTPUT_NAMES[d['source_file']], d)
    editable, metadata = objects.views_from_raw(documents, ROOT / 'libs/common.j')['abilities']
    raw.dump_json(ROOT / 'object-data/abilities.json', editable)
    raw.dump_json(ROOT / '.object-data-raw/workspace-meta/abilities.json', metadata)
    print('instant invisibility:', '; '.join(changed) or 'already 0')


if __name__ == '__main__':
    stage()
