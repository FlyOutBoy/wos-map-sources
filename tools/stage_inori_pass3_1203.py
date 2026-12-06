"""Inori 03.12c: auras 1500, G base-only, T/T2/R cooldowns, R mana, R Lv.35 buff 10 sec, clean aura/buff texts.

Texts are written to both the main and the skin documents (the skin holds TRIGSTR texts of the buffs).
Idempotent: writes explicit final values. Run after stage_inori_forms_1203.py (its LORE is kept in sync).
"""
from pathlib import Path
import war3_object_data as raw
import war3_object_workspace as objects
from integrate_crocodile_main_objects import set_field
from normalize_tooltip_text import save

ROOT = Path(__file__).resolve().parents[1]
MARK = '|n|n|cffffcc00Ability Stats:|r'
AURA = 1500.0

E_LORE = ('Passive. Support Form: allies around Inori gain physical and magic resistance; Inori\'s healing dealt and received is increased. '
          'Offensive Form: enemies around her lose physical and magic resistance; Inori gains spell lifesteal (kept during Mana Ascension).')
OFF_AURA = ('Offensive Form aura: enemies within 1500 radius lose 2/4/6/8/10% physical and magic resistance '
            '(20% during Mana Ascension), minimum 0%.')
T2_AURA = ('During Mana Ascension enemies within 1500 radius lose 20% physical and magic resistance (minimum 0%). '
           'Apocalypse beams strike random points around Inori.')
BUFFS = {
    'B064': ('Void Aura', 'Inori\'s Support Form aura: +2% physical and magic resistance.'),
    'B065': ('Void Aura', 'Inori\'s Support Form aura: +4% physical and magic resistance.'),
    'B066': ('Void Aura', 'Inori\'s Support Form aura: +6% physical and magic resistance.'),
    'B067': ('Void Aura', 'Inori\'s Support Form aura: +8% physical and magic resistance.'),
    'B00I': ('Void Aura', 'Inori\'s Support Form aura: +10% physical and magic resistance.'),
    'B068': ('Void Aura', 'Inori\'s Support Form aura: +10% physical and magic resistance.'),
    'B062': ('Resonance Break', 'Inori\'s Offensive Form aura: -2..10% physical and magic resistance (-20% during Mana Ascension), minimum 0%.'),
    'B00K': ('Apocalypse Virus', 'Active healing received is reduced by 80%; mana restored is reduced by 60%.'),
    'B079': ('Song of Salvation: Resolve', 'Deals 15% more damage.'),
}
LORE = {
    'A09S': E_LORE,
    'A153': OFF_AURA,
    'A06D': T2_AURA,
    'A063': ('Support Form T. Unleashes the Apocalypse Virus, damaging enemies and reducing active healing by 80% and active mana '
             'restoration by 60% for 10 sec. While Inori is invulnerable during the 3 sec cast, Apocalypse beams strike around her. '
             'Crystals block movement and spawn near enemies; roots trigger after 3 sec.'),
    'A064': ('Offensive Form T. Transforms Inori into Mana with alternate abilities and frequent Apocalypse beams; enemies around her '
             'lose 20% resistance. Inori is invulnerable during the 3 sec cast.'),
}
LEARN_ONLY = {  # research tooltip (learn button) of abilities without a runtime SpellData
    'A061': 'Support Form aura: allies within 1500 radius gain 2/4/6/8/10% physical and magic resistance.',
}


def stage():
    docs, _ = objects.prepare_documents(ROOT / 'object-data', ROOT / '.object-data-raw')
    by_file = {d['source_file']: d for d in docs}
    pairs = {'abilities': ('war3map.w3a', 'war3mapSkin.w3a'), 'buffs': ('war3map.w3h', 'war3mapSkin.w3h')}

    def index(name):
        return {objects.object_id(o): o for o in by_file[name]['custom_objects']}

    def field(kind, oid, key, value, type='string', level=0, pointer=0, skin=False):
        target = index(pairs[kind][1 if skin else 0]).get(oid)
        if target is None:
            if skin:
                return
            raise KeyError(oid)
        set_field(target, key, value, type, level, pointer, leveled=kind == 'abilities')

    def text(kind, oid, key, value, level=0):
        field(kind, oid, key, value, 'string', level)
        field(kind, oid, key, value, 'string', level, skin=True)

    def tooltip_levels(oid):
        lv = [m for m in index('war3map.w3a')[oid]['modifications'] if m['field']['text'] == 'alev']
        return int(objects.value_for_user(lv[-1])) if lv else 1

    def lore_with_stats(oid, level, lore):
        cur = ''
        for name in pairs['abilities']:
            o = index(name).get(oid)
            if o is None:
                continue
            for m in o['modifications']:
                if m['field']['text'] == 'aub1' and m.get('level', 0) == level:
                    v = objects.value_for_user(m)
                    if isinstance(v, str) and MARK in v:
                        cur = v
        return lore + (cur[cur.index(MARK):] if cur else '')

    # auras 1500
    for level in range(1, 7):
        field('abilities', 'A061', 'aare', AURA, 'unreal', level)
        rank = min(level, 5)
        tip = 'Support Form aura: allies within 1500 radius gain %d%% physical and magic resistance.' % (2 * rank)
        text('abilities', 'A061', 'aub1', tip, level)
        text('abilities', 'A061', 'atp1', 'Void Aura', level)
    text('abilities', 'A061', 'arut', LEARN_ONLY['A061'])
    field('abilities', 'A153', 'aare', AURA, 'unreal', 1)
    # G: only at base (h019 'Be at base'), no level requirement (h00C '25 lvl')
    field('abilities', 'A066', 'areq', 'h019', 'string', 0)
    # cooldowns / mana
    field('abilities', 'A063', 'acdn', 30.0, 'unreal', 1)
    field('abilities', 'A064', 'acdn', 50.0, 'unreal', 1)
    for rank, (cd, mana) in enumerate(zip([25.0] * 5,[200, 230, 260, 290, 320]), 1):
        field('abilities', 'A062', 'acdn', cd, 'unreal', rank)
        field('abilities', 'A062', 'amcs', mana, 'int', rank)
    # R Lv. 35 damage buff 2 -> 10 sec
    field('abilities', 'A16D', 'adur', 10.0, 'unreal', 1)
    field('abilities', 'A16D', 'ahdu', 10.0, 'unreal', 1)
    # lore (stats part kept: rebuilt at runtime for SpellData abilities)
    for oid, lore in LORE.items():
        for level in range(1, tooltip_levels(oid) + 1):
            text('abilities', oid, 'aub1', lore_with_stats(oid, level, lore), level)
        text('abilities', oid, 'arut', lore)
    for oid, (tip, ext) in BUFFS.items():
        text('buffs', oid, 'ftip', tip)
        text('buffs', oid, 'fube', ext)

    for d in docs:
        if d['kind'] in ('abilities', 'buffs'):
            raw.encode_object_file(d, d['source_file'])
            save(ROOT / '.object-data-raw' / raw.OUTPUT_NAMES[d['source_file']], d)
    for kind, (view, meta) in objects.views_from_raw(docs, ROOT / 'libs/common.j').items():
        if kind in ('abilities', 'buffs'):
            save(ROOT / 'object-data' / objects.CATEGORY_FILES[kind], view)
            save(ROOT / '.object-data-raw/workspace-meta' / objects.CATEGORY_FILES[kind], meta)
    print('ok')


if __name__ == '__main__':
    stage()
