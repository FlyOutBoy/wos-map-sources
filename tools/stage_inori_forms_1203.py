"""Inori 03.12: R as a point-target channel, form cooldowns (EQ/EW/ER = Q/W/R), F -3 sec, G cooldown, new lore.

Runs through MAIN's object codec (A062 gets the new field Ncl2 = target type Point).
Idempotent: writes explicit final values.
"""
from pathlib import Path
import json
import war3_object_data as raw
import war3_object_workspace as ws
from integrate_crocodile_main_objects import set_field
from normalize_tooltip_text import save

ROOT = Path(__file__).resolve().parents[1]
MARK = '|n|n|cffffcc00Ability Stats:|r'

LORE = {
    'A062': 'Inori channels a song on the target area, healing allies inside it. Stopping the channel ends the song.',
    'A09S': "Passive. Support Form: allies around Inori gain physical and magic resistance; Inori's healing dealt and received is increased. Offensive Form: enemies around her lose physical and magic resistance; Inori gains spell lifesteal (kept during Mana Ascension).",
    'A061': 'Support Form aura: allies within 1500 radius gain 2/4/6/8/10% physical and magic resistance.',
    'A153': 'Offensive Form aura: enemies within 1500 radius lose 2/4/6/8/10% physical and magic resistance (20% during Mana Ascension), minimum 0%.',
    'A066': 'Switches between Support Form (start) and Offensive Form. Offensive Form: Q/W/R become Resonant Spear, Twin Crystal Strike and Resonant Slice, E becomes an enemy aura, T becomes Mana Ascension.',
    'A063': 'Support Form T. Unleashes the Apocalypse Virus, damaging enemies and reducing active healing by 80% and active mana restoration by 60% for 10 sec. While Inori is invulnerable during the 3 sec cast, Apocalypse beams strike around her. Crystals block movement and spawn near enemies; roots trigger after 3 sec. At the end of the cast a ring of crystals flies out from Inori, rooting enemies it passes for 3 sec.',
    'A064': 'Offensive Form T. Transforms Inori into Mana with alternate abilities and frequent Apocalypse beams; enemies around her lose 20% resistance. Inori is invulnerable during the 3 sec cast.',
    'A06C': 'Mana releases the power of the Apocalypse Virus, knocking enemies back, then creating a crystal wave that follows the cursor, trapping and rooting enemies for 2 seconds.|nAt the end, a crystal explosion occurs, scattering enemies around. Inori is shielded during the cast.',
    'A060': 'If the target is an enemy, Inori dashes to it and stuns it.|nIf the target is an ally, Inori channels a healing aura that restores the ally\'s health until the ability ends or the ally leaves the area.',
}
COOLDOWNS = {
    'A05Z': [16.0, 14.5, 13.0, 11.5, 10.0],  # Q (03.12b: last level 10)
    'A067': [16.0, 14.5, 13.0, 11.5, 10.0],  # EQ = Q
    'A060': [25.0, 23.0, 21.0, 19.0, 17.0],  # W (03.12b)
    'A069': [20.0, 18.0, 16.0, 14.0, 12.0],  # EW (03.12b)
    'A06B': [25.0, 23.0, 21.0, 19.0, 17.0],  # ER (03.12b)
    'A065': [10.0],                          # F: 13 -> 10
    'A066': [5.0],                           # G: form switch
}

RANGES = {
    'A067': [1900.0] * 5,                               # EQ (code InoriEQ_Range 1700)
    'A069': [1050.0, 1100.0, 1150.0, 1200.0, 1250.0],   # EW
    'A06B': [1100.0, 1150.0, 1200.0, 1250.0, 1300.0],   # ER
}


def view_tooltips(aid):
    lines = (ROOT / 'object-data/abilities.json').read_text(encoding='utf-8').split('\n')
    i = lines.index('  "%s": {' % aid)
    out = {}
    k = i + 1
    while not lines[k].startswith('  }'):
        s = lines[k].strip()
        if s.startswith('"extended_tooltip level '):
            key, val = s.split('": ', 1)
            out[int(key.split()[-1])] = json.loads(val.rstrip(','))
        k += 1
    return out


def stage():
    docs, _ = ws.prepare_documents(ROOT / 'object-data', ROOT / '.object-data-raw')
    abil = next(d for d in docs if d['kind'] == 'abilities')
    idx = {ws.object_id(o): o for o in abil['custom_objects']}
    r = idx['A062']
    for rank in range(1, 6):
        set_field(r, 'aran', 2000.0 + 200.0 * (rank - 1), 'unreal', rank)  # 03.12b: +300
        set_field(r, 'aare', 1000.0, 'unreal', rank)
        set_field(r, 'Ncl1', 22.0, 'unreal', rank, 1)       # channel = max song (10 + 12); code stops at 10 below Lv. 35
        set_field(r, 'Ncl2', 2, 'int', rank, 2)             # target type: Point
        set_field(r, 'Ncl6', 'tranquility', 'string', rank, 6)  # base order (channel check in code)
    for aid, values in RANGES.items():
        for rank, value in enumerate(values, 1):
            set_field(idx[aid], 'aran', value, 'unreal', rank)
    for rank in range(1, 6):
        set_field(idx['A06B'], 'aare', 750.0, 'unreal', rank)  # ER AoE = InoriER_DamageAoe
    set_field(idx['A066'], 'areq', '', 'string', 0)  # G: no '25 lvl' / 'Be at base' requirement (h00C,h019)
    for aid, values in COOLDOWNS.items():
        for rank, value in enumerate(values, 1):
            set_field(idx[aid], 'acdn', value, 'unreal', rank)
    for aid, lore in LORE.items():
        for rank, text in view_tooltips(aid).items():
            stats = text[text.index(MARK):] if MARK in text else ''
            set_field(idx[aid], 'aub1', lore + stats, 'string', rank)
    raw.encode_object_file(abil, abil['source_file'])
    save(ROOT / '.object-data-raw' / raw.OUTPUT_NAMES[abil['source_file']], abil)
    for kind, (view, meta) in ws.views_from_raw(docs, ROOT / 'libs/common.j').items():
        if kind == 'abilities':
            save(ROOT / 'object-data' / ws.CATEGORY_FILES[kind], view)
            save(ROOT / '.object-data-raw/workspace-meta' / ws.CATEGORY_FILES[kind], meta)
    print('ok')


if __name__ == '__main__':
    stage()
