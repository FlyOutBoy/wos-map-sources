"""Nahida MAIN object follow-up (2026-11-17, after the transfer). Idempotent, edits only Nahida objects.

  * H005: normal abilities AInv (the World Editor save of 19:26 dropped it - without it the hero has no inventory);
  * W A18D: cast range 1200 / 1350 / 1500 / 1650 / 1800 (= line length, code NAHIDA_W_LENGTH + 150 per level),
    so the click range and the range preview match the line;
  * short object descriptions (extended tooltip of every level + research text): only what the ability does;
    numbers come from UniversalTooltips (SpellData), as for the other MAIN heroes.

    python tools/stage_nahida_main_fixes.py
"""
from pathlib import Path

import war3_object_data as raw
import war3_object_workspace as workspace
from integrate_crocodile_main_objects import set_field

ROOT = Path(__file__).resolve().parents[1]
W_RANGE = [1200.0, 1350.0, 1500.0, 1650.0, 1800.0]
# 17.11 evening balance: cooldowns per level (T has one level)
COOLDOWNS = {
    'A18C': [20.0, 18.0, 16.0, 14.0, 12.0],   # Q
    'A18D': [20.0, 19.0, 18.0, 17.0, 16.0],   # W
    'A18E': [30.0, 29.0, 28.0, 27.0, 26.0],   # E
    'A18F': [25.0, 24.0, 23.0, 22.0, 21.0],   # R
    'A18G': [5.0],                            # T
}
G_REQUIREMENT = 'h011'  # dummy unit "35 lvl" (LvlUpCheck lvl_35_id): G greyed out until hero level 35
G_RANGE = 1500.0  # 17.11: G cast range
G_MANA = 400      # 17.11: G mana cost
R_DEBUFF_MAX = 8.0  # A190 (Samsara debuff) lasts up to 8 s; the code ends it at 4/5/6/7/8 s by level
TEXT = {
    'A18C': 'Dendro burst at the target area.',
    'A18D': 'A spinning line marks and links enemies. Elemental damage to one linked enemy hits them all.',
    'A18E': 'Links Nahida with an allied hero or illusion. Their elements trigger Dendro reactions, and part of each enemy hit is transferred to the partner.',
    'A18F': 'The target falls into a dream and deals less damage.',
    'A18G': 'A huge shrine: allies gain main stat and mana, reactions deal double damage, enemies inside are linked.',
    'A18H': 'Passive aura: Dendro applied or a Dendro reaction by Nahida or an allied hero nearby heals her and the ally.',
    'A18I': 'An allied hero cannot die for a short time, then restores HP.',
}


BUFF_TEXT = {
    'B085': 'Akasha Link transfers part of each enemy hit to the partner.',
    'B086': "Inside Nahida's Shrine of Maya.",
}


def identity(obj):
    return obj['new_id']['text'] or obj['old_id']['text']


def main():
    editable, baseline = ROOT/'object-data', ROOT/'.object-data-raw'
    documents = workspace.prepare_documents(editable, baseline)[0]
    touched = set()
    for doc in documents:
        skin = 'Skin' in doc['source_file']
        for obj in doc['custom_objects']:
            ident = identity(obj)
            if doc['kind'] == 'units' and ident == 'H005' and not skin:
                set_field(obj, 'uabi', 'AInv', 'string', leveled=False)
                touched.add(doc['source_file'])
            if doc['kind'] == 'buffs' and skin and ident in BUFF_TEXT:
                set_field(obj, 'fube', BUFF_TEXT[ident], 'string', 0, 0)
                touched.add(doc['source_file'])
            if doc['kind'] != 'abilities':
                continue
            if ident == 'A18D' and not skin:
                for level, value in enumerate(W_RANGE, 1):
                    set_field(obj, 'aran', value, 'unreal', level, 0)
                touched.add(doc['source_file'])
            if ident in COOLDOWNS and not skin:
                for level, value in enumerate(COOLDOWNS[ident], 1):
                    set_field(obj, 'acdn', value, 'unreal', level, 0)
                touched.add(doc['source_file'])
            if ident == 'A18I' and not skin:
                set_field(obj, 'areq', G_REQUIREMENT, 'string', 0, 0)  # w3a: level 0, pointer 0 (as Akainu F A070)
                set_field(obj, 'aran', G_RANGE, 'unreal', 1, 0)
                set_field(obj, 'amcs', G_MANA, 'int', 1, 0)
                touched.add(doc['source_file'])
            if ident == 'A190' and not skin:
                set_field(obj, 'adur', R_DEBUFF_MAX, 'unreal', 1, 0)
                set_field(obj, 'ahdu', R_DEBUFF_MAX, 'unreal', 1, 0)
                touched.add(doc['source_file'])
            if ident in TEXT and skin:
                levels = max([m.get('level', 0) for m in obj['modifications']] + [1])
                for level in range(1, levels + 1):
                    set_field(obj, 'aub1', TEXT[ident], 'string', level, 0)
                set_field(obj, 'arut', TEXT[ident], 'string', 0, 0)
                touched.add(doc['source_file'])
    for doc in documents:
        if doc['source_file'] in touched:
            raw.dump_json(baseline/raw.OUTPUT_NAMES[doc['source_file']], doc)
    for kind, (view, metadata) in workspace.views_from_raw(documents, ROOT/'libs/common.j').items():
        raw.dump_json(editable/workspace.CATEGORY_FILES[kind], view)
        raw.dump_json(baseline/'workspace-meta'/workspace.CATEGORY_FILES[kind], metadata)
    print('updated:', ', '.join(sorted(touched)))


if __name__ == '__main__':
    main()
