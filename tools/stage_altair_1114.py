"""Altair TEST pass 2026-11-14: new debuffs and object/tooltip changes (TEST profile only).

New objects (IDs allocated once, stored in object-data/altair-ids.json):
  * W_PierceSpell / W_Pierce   clone of MAIN A0HC/B030 (Curse base, Toji T "Shield Crush"):
    Ninth Movement leaves a dispellable debuff for 3/4/5/6/7 sec; while it is on, every shield of the
    target is pierced completely (LustSin in the profile Systems2 checks AltairW_Pierce_ID).
  * SE_DebuffSpell / SE_Debuff clone of MAIN A1F1/B0F1 (Cripple base): Spinning Swords marks enemies
    that hit Altair: attack damage -30/40/50/60/70% for 3 sec.
Changed objects:
  * A168/B077 (W Erased) becomes the level-35 enhanced debuff: 3 sec on every level;
  * A167/B076 (W ally shield) lasts 3 sec on every level;
  * A129 (ST) becomes a point-target spell with a targeting circle;
  * T_Close (2026-11-15): clone of G (A124) - "close the realm" button shown in place of G while T is open
    (G needs sword stacks, so it cannot always be pressed);
  * tooltips of G, W, E, R, SW, SE, ST.
Run with --dry to print the planned object IDs only.
"""
from pathlib import Path
import copy
import json
import re
import sys

import war3_object_data as raw
import war3_object_workspace as objects
from integrate_crocodile_main_objects import allocate, clone_object, set_field

ROOT = Path(__file__).resolve().parents[1]
IDS = ROOT/'object-data/altair-ids.json'
PROFILE = ROOT/'test_map/profiles/Altair'
LEVELS = 5
ICON_W = r'ReplaceableTextures\CommandButtons\BTNHero_Altair_W.blp'
ICON_SE = r'ReplaceableTextures\CommandButtons\BTNHero_Altair_SE.blp'

W_DURATIONS = [3.0, 4.0, 5.0, 6.0, 7.0]  # AltairW_Duration + AltairW_DurationStep*(lvl - 1)
W_ENHANCED_TIME = 3.0  # AltairW_EnhancedTime
W_SHIELD_TIME = 3.0  # shield buff of the ally
SE_REDUCTION = [0.3, 0.4, 0.5, 0.6, 0.7]
SE_DEBUFF_TIME = 3.0
G_REQUIRED = 3  # AltairG_RequiredStacks = AltairSQ_Cost
G_ENTER = 6  # AltairG_EnterStacks
ST_RANGE = 1000.0
ST_AOE = 850.0  # AltairST_Aoe
R_EMPTY_CD = 5  # AltairR_EmptyCooldown


def find(documents, kind, identity):
    found = [o for d in documents if d['kind'] == kind for g in ('original_objects', 'custom_objects')
             for o in d[g] if objects.object_id(o) == identity]
    if not found:
        raise ValueError(f'Missing {kind} {identity}')
    return found


def merged_clone(parts, new_id):
    obj = clone_object(parts[0], new_id, {}, {})
    for extra in parts[1:]:
        obj['modifications'] += clone_object(extra, new_id, {}, {})['modifications']
    return obj


def spread_levels(spell):
    # Every level = copy of the template level 1 (later set_field calls override per level).
    base = [m for m in spell['modifications'] if m.get('level', 0) == 1]
    spell['modifications'] = [m for m in spell['modifications'] if m.get('level', 0) == 0]
    for level in range(1, LEVELS + 1):
        for m in base:
            mod = copy.deepcopy(m)
            mod['level'] = level
            spell['modifications'].append(mod)


def clone_debuff(main, ids, spell_key, buff_key, spell_template, buff_template, name, tip, icon):
    spell = merged_clone(find(main, 'abilities', spell_template), ids[spell_key])
    spread_levels(spell)
    set_field(spell, 'anam', name, 'string', 0, 0, True)
    set_field(spell, 'alev', LEVELS, 'int', 0, 0, True)
    set_field(spell, 'aart', icon, 'string', 0, 0, True)
    set_field(spell, 'auar', icon, 'string', 0, 0, True)
    buff = merged_clone(find(main, 'buffs', buff_template), ids[buff_key])
    for field, value in [('fnam', name), ('ftip', tip), ('fart', icon), ('ftat', '')]:
        set_field(buff, field, value, 'string', leveled=False)
    return spell, buff


def existing(test, kind, identity):
    return [o for d in test if d['kind'] == kind for o in d['custom_objects'] if objects.object_id(o) == identity]


def put(test, kind, identity, field, value, vtype, level=0, pointer=0, leveled=True):
    """Set a field of an existing profile object: in the part that already has it, else in war3map.*."""
    parts = existing(test, kind, identity)
    for part in parts:
        for m in part['modifications']:
            if m['field']['text'] == field and m.get('level', 0) == level:
                m['data'] = {'value': value}
                m['type'] = vtype
                return
    main_part = next(o for d in test if d['kind'] == kind and not d['source_file'].startswith('war3mapSkin')
                     for o in d['custom_objects'] if objects.object_id(o) == identity)
    set_field(main_part, field, value, vtype, level, pointer, leveled)


def get(test, kind, identity, field, level=0):
    for part in existing(test, kind, identity):
        for m in part['modifications']:
            if m['field']['text'] == field and m.get('level', 0) == level:
                return objects.value_for_user(m)
    return ''


def stage(dry):
    main, _ = objects.prepare_documents(ROOT/'object-data', ROOT/'.object-data-raw')
    test, _ = objects.prepare_documents(PROFILE/'object-data', PROFILE/'.object-data-raw')
    used = {objects.object_id(o) for d in main for g in ('original_objects', 'custom_objects') for o in d[g]}
    for profile in (ROOT/'test_map/profiles').iterdir():
        if (profile/'object-data').is_dir() and (profile/'.object-data-raw').is_dir():
            docs, _ = objects.prepare_documents(profile/'object-data', profile/'.object-data-raw')
            used |= {objects.object_id(o) for d in docs for g in ('original_objects', 'custom_objects') for o in d[g]}
    for folder in (ROOT/'triggers', ROOT/'test_map/heroes'):
        for path in folder.rglob('*.j'):
            used.update(re.findall(r"'([^'\r\n]{4})'", path.read_text(encoding='utf-8-sig', errors='replace')))
    ids = json.loads(IDS.read_text())
    used |= set(ids.values())
    for key, prefix in (('W_PierceSpell', 'A'), ('W_Pierce', 'B'), ('SE_DebuffSpell', 'A'), ('SE_Debuff', 'B'), ('T_Close', 'A')):
        if key not in ids:
            ids[key] = allocate(prefix, used)
    if dry:
        print({k: ids[k] for k in ('W_PierceSpell', 'W_Pierce', 'SE_DebuffSpell', 'SE_Debuff', 'T_Close')})
        return

    staged = []
    # ---- W: Shield Break (dispellable, pierces every shield of the target) ----
    text = 'Shields of this unit are pierced completely. Can be dispelled.'
    spell, buff = clone_debuff(main, ids, 'W_PierceSpell', 'W_Pierce', 'A0HC', 'B030',
                               'Altair W Shield Break', 'Ninth Movement: Shield Break', ICON_W)
    for level, duration in enumerate(W_DURATIONS, start=1):
        set_field(spell, 'abuf', ids['W_Pierce'], 'string', level, 0, True)
        set_field(spell, 'adur', duration, 'unreal', level, 0, True)
        set_field(spell, 'ahdu', duration, 'unreal', level, 0, True)
        set_field(spell, 'atp1', 'Ninth Movement: Shield Break', 'string', level, 0, True)
        set_field(spell, 'aub1', f'{text} Duration: {duration:g} sec.', 'string', level, 0, True)
    set_field(buff, 'fube', text, 'string', leveled=False)
    staged += [('abilities', spell), ('buffs', buff)]

    # ---- SE: Blunted (attack damage reduction on enemies hitting Altair) ----
    spell, buff = clone_debuff(main, ids, 'SE_DebuffSpell', 'SE_Debuff', 'A1F1', 'B0F1',
                               'Altair GE Debuff', 'Spinning Swords: Blunted', ICON_SE)
    for level, cut in enumerate(SE_REDUCTION, start=1):
        set_field(spell, 'abuf', ids['SE_Debuff'], 'string', level, 0, True)
        set_field(spell, 'adur', SE_DEBUFF_TIME, 'unreal', level, 0, True)
        set_field(spell, 'ahdu', SE_DEBUFF_TIME, 'unreal', level, 0, True)
        set_field(spell, 'Cri1', 0.0, 'unreal', level, 1, True)
        set_field(spell, 'Cri2', 0.0, 'unreal', level, 2, True)
        set_field(spell, 'Cri3', cut, 'unreal', level, 3, True)
        set_field(spell, 'atp1', 'Spinning Swords: Blunted', 'string', level, 0, True)
        set_field(spell, 'aub1', f'Attack damage reduced by {cut*100:g}%. Duration: {SE_DEBUFF_TIME:g} sec.', 'string', level, 0, True)
    set_field(buff, 'fube', 'Attack damage is reduced: this unit hit Altair inside her Spinning Swords.', 'string', leveled=False)
    staged += [('abilities', spell), ('buffs', buff)]

    # ---- T_Close: "close the realm" button (clone of the profile G, same slot/hotkey, T icon) ----
    close = merged_clone(find(test, 'abilities', ids['G']), ids['T_Close'])
    icon_t = r'ReplaceableTextures\CommandButtons\BTNHero_Altair_TC.blp'  # tools/build_altair_icons.py --only TC
    close_text = 'Closes Fate Reconstruction now: everyone inside returns to the portal and T goes on cooldown.'
    set_field(close, 'anam', 'Altair T Close', 'string', 0, 0, True)
    set_field(close, 'aart', icon_t, 'string', 0, 0, True)
    set_field(close, 'arar', icon_t, 'string', 0, 0, True)
    set_field(close, 'acdn', 0.0, 'unreal', 1, 0, True)
    set_field(close, 'Ncl6', 'berserk', 'string', 1, 6, True)  # unique order id among Altair buttons
    set_field(close, 'atp1', 'Close Fate Reconstruction (G)', 'string', 1, 0, True)
    set_field(close, 'aub1', close_text, 'string', 1, 0, True)
    set_field(close, 'aret', 'Close Fate Reconstruction (G)', 'string', 0, 0, True)
    set_field(close, 'arut', close_text, 'string', 0, 0, True)
    staged.append(('abilities', close))

    for kind, new in staged:
        identity = objects.object_id(new)
        for d in test:
            if d['kind'] == kind:
                d['custom_objects'] = [o for o in d['custom_objects'] if objects.object_id(o) != identity]
        dest = next(d for d in test if d['kind'] == kind and not d['source_file'].startswith('war3mapSkin'))
        dest['custom_objects'].append(copy.deepcopy(new))

    # ---- A168/B077: level-35 enhanced Erased, 3 sec ----
    erased = 'The plot element is erased: positive buffs and shields are removed constantly.'
    for level in range(1, LEVELS + 1):
        put(test, 'abilities', ids['W_DebuffSpell'], 'adur', W_ENHANCED_TIME, 'unreal', level)
        put(test, 'abilities', ids['W_DebuffSpell'], 'ahdu', W_ENHANCED_TIME, 'unreal', level)
        put(test, 'abilities', ids['W_DebuffSpell'], 'atp1', 'Ninth Movement: Erased', 'string', level)
        put(test, 'abilities', ids['W_DebuffSpell'], 'aub1', f'{erased} Duration: {W_ENHANCED_TIME:g} sec.', 'string', level)
    put(test, 'buffs', ids['W_Debuff'], 'fube', erased, 'string', leveled=False)

    # ---- A167/B076: ally shield 3 sec on every level ----
    for level in range(1, LEVELS + 1):
        put(test, 'abilities', ids['W_BuffSpell'], 'adur', W_SHIELD_TIME, 'unreal', level)
        put(test, 'abilities', ids['W_BuffSpell'], 'ahdu', W_SHIELD_TIME, 'unreal', level)
        put(test, 'abilities', ids['W_BuffSpell'], 'aub1',
            f'Blocks one enemy hit of 100 or more damage. Enemies attacking this unit are struck by a falling sword. Duration: {W_SHIELD_TIME:g} sec.',
            'string', level)

    # ---- ST: point target with a targeting circle ----
    st = ids['ST']
    put(test, 'abilities', st, 'Ncl2', 2, 'int', 1, 2)  # 2 = point target
    put(test, 'abilities', st, 'Ncl3', 3, 'int', 1, 3)  # 1 visible + 2 targeting image
    put(test, 'abilities', st, 'aran', ST_RANGE, 'unreal', 1)
    put(test, 'abilities', st, 'aare', ST_AOE, 'unreal', 1)
    put(test, 'abilities', st, 'aub1',
        f'Costs 30 sword stacks. Rises into the sky and glides to the target point; her swords already rain down on the way '
        f'(bonus damage, the rain area grows from 500 to {ST_AOE:g}). Over the point she rains swords for 3 sec on radius {ST_AOE:g}, '
        f'dealing 0.9 x Intelligence + 0.5 x Attack damage per second to every enemy inside. She is invulnerable during the attack.|nRange: {ST_RANGE:g}.',
        'string', 1)

    # ---- G: requirement and entering stacks ----
    g_text = (f'|cffff6060Requires: {G_REQUIRED} sword stacks.|r|n'
              f'Switches to the Sword Princess form and gains {G_ENTER} sword stacks. The form cannot be changed again for 10 sec. '
              'While Fate Reconstruction is open, this button is replaced by Close Fate Reconstruction.')
    put(test, 'abilities', ids['G'], 'aub1', g_text, 'string', 1)

    # ---- T: description from the design text (whether Altair herself may enter is not mentioned) ----
    t_text = ('Altair creates an alternate universe. Summons a giant portal at the target point that drags up to 4 allies or enemies '
              'into an alternate realm for 20 sec (25 sec at hero level 35). Allies and enemies can also walk into the portal themselves, '
              'but it never lets in more than 4. Inside the realm they can fight each other or wait until Altair dies or ends the realm early. '
              'While the realm is active, Altair can relocate the portal once. When the realm ends, everyone reappears where the portal is. '
              'She cannot switch forms while the realm is active: press G to end it early.'
              '|nDuring an active Prison Realm (Kenjaku) the victims join the fight: the realm opens inside the prison.')
    put(test, 'abilities', ids['T'], 'aub1', t_text, 'string', 1)

    # ---- per-level tooltips ----
    for level in range(1, LEVELS + 1):
        lv = level - 1
        # W: one-time erase, Shield Break debuff, level 35 enhanced Erased; ally shield 3 sec + counter sword.
        w = get(test, 'abilities', ids['W'], 'aub1', level)
        w = re.sub(r'one free damage block \(pierced by Lust Sin\)',
                   f'one free damage block for {W_SHIELD_TIME:g} sec (pierced by Lust Sin); enemies attacking the ally are struck by a falling sword '
                   f'0.4 sec later for {1 + 0.2*lv:g} x Intelligence + {50 + 25*lv:g} magic damage', w)
        w = re.sub(r'and keeps the enemy Erased for [0-9.]+ sec \(new buffs and shields are removed every second\)\.',
                   f'once and leaves Shield Break for {W_DURATIONS[lv]:g} sec (all its shields are pierced; can be dispelled). '
                   f'From hero level 35 the enemy is also Erased for {W_ENHANCED_TIME:g} sec: positive buffs and shields are removed constantly.', w)
        put(test, 'abilities', ids['W'], 'aub1', w, 'string', level)
        # R: empty marker -> 5 sec cooldown.
        r = get(test, 'abilities', ids['R'], 'aub1', level)
        r = re.sub(r'\|nIf there is nothing to copy.*?(?=\|nRange:|$)', '', r, flags=re.S)
        line = f'|nIf there is nothing to copy, Factor Mimic goes on a {R_EMPTY_CD} sec cooldown.'
        pos = r.find('|nRange:')
        if pos >= 0:
            r = r[:pos] + line + r[pos:]
        else:
            pos = r.find(' Range:')
            r = r[:pos] + line + '|n' + r[pos + 1:] if pos >= 0 else r + line
        put(test, 'abilities', ids['R'], 'aub1', r, 'string', level)
        # E: derailed round-end train is restored.
        e = get(test, 'abilities', ids['E'], 'aub1', level)
        e = re.sub(r' A derailed round-end train.*$', '', e, flags=re.S)
        e += ' A derailed round-end train inside the aura is restored and continues its run to the end of its tunnel, where it explodes (it hits everyone, Altair too).'
        put(test, 'abilities', ids['E'], 'aub1', e, 'string', level)
        # SW: swords stop at the first enemy (pass-through reverted).
        sw = get(test, 'abilities', ids['SW'], 'aub1', level)
        sw = sw.replace('once per enemy and pass through them,', 'once per enemy,')
        put(test, 'abilities', ids['SW'], 'aub1', sw, 'string', level)
        # SE: debuff on attackers, ring timer paused while Altair is paused.
        se = get(test, 'abilities', ids['SE'], 'aub1', level)
        se = re.sub(r'\|nEnemies that attack Altair.*$', '', se, flags=re.S)
        se += (f'|nEnemies that attack Altair while the ring spins deal {SE_REDUCTION[lv]*100:g}% less attack damage for {SE_DEBUFF_TIME:g} sec. '
               'The ring does not run out while Altair is paused or stunned.')
        put(test, 'abilities', ids['SE'], 'aub1', se, 'string', level)

    rawdir = PROFILE/'.object-data-raw'
    for d in test:
        raw.encode_object_file(d, d['source_file'])
        raw.dump_json(rawdir/raw.OUTPUT_NAMES[d['source_file']], d)
    for kind, (editable, metadata) in objects.views_from_raw(test, ROOT/'libs/common.j').items():
        raw.dump_json(PROFILE/'object-data'/objects.CATEGORY_FILES[kind], editable)
        raw.dump_json(rawdir/'workspace-meta'/objects.CATEGORY_FILES[kind], metadata)
    IDS.write_text(json.dumps(ids, indent=2) + '\n')
    print(' '.join(f'{k}: {ids[k]}' for k in ('W_PierceSpell', 'W_Pierce', 'SE_DebuffSpell', 'SE_Debuff', 'T_Close')))


if __name__ == '__main__':
    stage('--dry' in sys.argv)
