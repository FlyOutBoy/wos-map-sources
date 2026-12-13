"""Stage Ch'en (Arknights, Lungmen Guard Department) objects in the TEST profile only (2026-12-06).

MAIN object data is only read. Written: test_map/profiles/Chen (raw + views), ids in object-data/chen-ids.json.
  * hero H02P = fresh Paladin Hpal with explicit melee hero fields, AGI, model wos_Chen.mdx;
  * Q W W2 E R R2 T = Channel (ANcl) like Altair/Nahida/Ricardo; W2 / R2 replace W / R from hero level 25
    (SetPlayerAbilityAvailable swap in Chen.j);
  * F = passive with a cooldown (copy of Patriot G A0EF, Aexh): the cooldown shows the no-damage timer;
  * G = passive (copy of Neuvillette F A07W, Agyb), hero level 12;
  * dummy buffs (cast by BuffUnit01, Ablo without bonus): A1CG Calm (F regeneration) -> B09E,
    A1CH Unwavered (F 1 sec guard) -> B09F.
Numbers mirror the globals of test_map/heroes/Chen.j.

    python tools/stage_chen.py
"""
from pathlib import Path
import json

import war3_object_data as raw
import war3_object_workspace as objects
from integrate_crocodile_main_objects import clone_object, set_field
from stage_nahida import parts, put, copy_from

ROOT = Path(__file__).resolve().parents[1]
IDS_PATH = ROOT/'object-data/chen-ids.json'
PROFILE = ROOT/'test_map/profiles/Chen'
ICON = r'ReplaceableTextures\CommandButtons\BTNHero_Chen_{}.blp'
BUFF_ICON = r'ReplaceableTextures\CommandButtons\BTNChen_{}.blp'
IDS = {'hero': 'H02P', 'Q': 'A1C7', 'W': 'A1C8', 'W2': 'A1C9', 'E': 'A1CA', 'R': 'A1CB', 'R2': 'A1CC', 'T': 'A1CD',
       'F': 'A1CE', 'G': 'A1CF', 'RegenSpell': 'A1CG', 'GuardSpell': 'A1CH', 'Regen': 'B09E', 'Guard': 'B09F'}
SECTION = 'Other - Chen - '
SLOTS = 'Q W W2 E R R2 T'.split()
TITLES = {'Q': 'Chi Xiao - Unsheath', 'W': 'Sheathed Strike', 'W2': 'Chi Xiao - Fleeting Night',
          'E': 'Chi Xiao - Ascending Strike', 'R': 'Chi Xiao - Shadowless', 'R2': 'Shadowless: Chase',
          'T': 'Chi Xiao - Heavenly Sigh', 'F': 'Percepting Heart, Unwavered by Surroundings',
          'G': 'Piercing Shape, Perceiving Intent'}
HOTKEY = {'W2': 'W', 'R2': 'R'}
LEVELS = {'Q': 5, 'W': 5, 'W2': 5, 'E': 5, 'R': 5, 'R2': 5, 'T': 1}
ORDERS = {'Q': 'unholyfrenzy', 'W': 'slow', 'W2': 'curse', 'E': 'faeriefire', 'R': 'hex', 'R2': 'polymorph',
          'T': 'blizzard'}
# Channel target type: 0 none, 1 unit, 2 point, 3 unit or point. Options: 1 visible, 2 area image.
TARGET = {'Q': (3, 1), 'W': (1, 1), 'W2': (1, 1), 'E': (2, 1), 'R': (2, 3), 'R2': (2, 3), 'T': (1, 1)}
ENEMY = 'air,ground,enemy,neutral,vulnerable'
ALLOWED = {'Q': ENEMY, 'W': ENEMY, 'W2': ENEMY, 'E': ENEMY, 'R': ENEMY, 'R2': ENEMY, 'T': ENEMY}
BUTTONS = {'Q': (0, 2), 'W': (1, 2), 'W2': (1, 2), 'E': (2, 2), 'R': (3, 2), 'R2': (3, 2), 'T': (3, 1),
           'F': (1, 1), 'G': (2, 1)}
RESEARCH = {'Q': (0, 0), 'W': (1, 0), 'E': (2, 0), 'R': (3, 0), 'T': (0, 1)}
REQUIRED = {'Q': (1, 4), 'W': (1, 4), 'E': (1, 4), 'R': (10, 4), 'T': (25, 0)}


def lv(base, step, level):
    return base+step*(level-1)


def g(value):
    return f'{value:g}'


COOLDOWN = {'Q': lambda l: 6., 'W': lambda l: 12., 'W2': lambda l: 12., 'E': lambda l: 14.,
            'R': lambda l: lv(26., -1.5, l), 'R2': lambda l: lv(26., -1.5, l), 'T': lambda l: 80.}
MANA = {'Q': lambda l: lv(60, 10, l), 'W': lambda l: lv(90, 10, l), 'W2': lambda l: lv(90, 10, l),
        'E': lambda l: lv(100, 10, l), 'R': lambda l: lv(150, 15, l), 'R2': lambda l: lv(150, 15, l),
        'T': lambda l: 250}
RANGE = {'Q': 300., 'W': 650., 'W2': 650., 'E': 600., 'R': 600., 'R2': 600., 'T': 800.}
AREA = {'R': 400., 'R2': 400.}


def stats(*lines):
    return '|n|n|cffffcc00Ability Stats:|r|n' + '|n'.join(lines)


def phys(text):
    return f'|cffff7f00Phys. Damage:|r {text}'


G_NOTE = '|cffffa500[Piercing Shape]:|r applies G'
DESCRIPTIONS = {
    'Q': lambda l: ('Ch\'en half-draws Chi Xiao and cuts twice in front of her (radius 325, 140 degrees).'
                    + stats(phys(f'Agility x {g(lv(1.0, 0.35, l))} + {g(lv(40, 20, l))} (two cuts)'),
                            '|cffffcc00Range:|r 300')),
    'W': lambda l: ('Ch\'en dashes to the target enemy and strikes it from the sheath: the hit stuns it and '
                    'triggers attack effects (on-hit items, G).'
                    + stats(phys(f'Agility x {g(lv(1.2, 0.4, l))} + {g(lv(50, 25, l))}'),
                            '|cffffcc00Stun:|r 1 sec', '|cffffcc00Range:|r 650',
                            '|cffffa500[Lv. 25]:|r becomes Chi Xiao - Fleeting Night (+1.5 sec silence)')),
    'W2': lambda l: ('Fleeting Night: Ch\'en dashes to the target enemy and strikes it from the sheath: the hit stuns '
                     'and silences it and triggers attack effects (on-hit items, G).'
                     + stats(phys(f'Agility x {g(lv(1.2, 0.4, l))} + {g(lv(50, 25, l))}'),
                             '|cffffcc00Stun:|r 1 sec', '|cffffcc00Silence:|r 1.5 sec', '|cffffcc00Range:|r 650')),
    'E': lambda l: ('Ch\'en dashes to the target point (600). Enemies on her path are launched into the air and stunned.'
                    + stats(phys(f'Agility x {g(lv(1.3, 0.45, l))} + {g(lv(60, 30, l))}'),
                            '|cffffcc00Airborne / Stun:|r 0.8 / 1.2 sec', '|cffffcc00Path width:|r 300')),
    'R': lambda l: ('Ch\'en dashes towards the target area and unleashes 8 shadowless cuts on random enemies inside '
                    'it (radius 400) over 1.2 sec. The same enemy can be cut again. She is not invulnerable.'
                    + stats(phys(f'Agility x {g(lv(0.35, 0.1, l))} + {g(lv(20, 10, l))} per cut'),
                            '|cffffa500[Lv. 25]:|r becomes Shadowless: Chase (+2 cuts per enemy in the area)')),
    'R2': lambda l: ('Shadowless: Chase. Ch\'en dashes towards the target area and unleashes 8 cuts, +2 for every '
                     'enemy inside the area at the start (up to 20), on random enemies (radius 400).'
                     + stats(phys(f'Agility x {g(lv(0.35, 0.1, l))} + {g(lv(20, 10, l))} per cut'))),
    'T': lambda l: ('After a short windup Ch\'en launches a dragon of Chi Xiao at the target enemy. On impact it deals '
                    'damage around the target (radius 300) and bounces to the nearest other enemy within 700; '
                    'with no other enemy it strikes the same target again. Up to 3 bounces (4 impacts).'
                    + stats('|cff33ccffMag. Damage:|r Agility x 2.5 + 250 per impact', '|cffffcc00Range:|r 800')),
    'F': lambda l: ('Passive: after 6 sec without taking damage Ch\'en regenerates 1% of her max HP + 6% of her '
                    'missing HP per second. If she is hit while regenerating, that hit and all damage for the next '
                    '1 sec are blocked, and the timer restarts. This is her only way to avoid damage.'
                    + stats('|cffffa500[Lv. 12]:|r timer 5 sec',
                            '|cffffa500[Lv. 25]:|r timer 4 sec, immune to stuns while the guard lasts')),
    'G': lambda l: ('Level 12. Passive: Ch\'en\'s melee attacks and Sheathed Strike deal extra damage of the type '
                    'the target resists less (physical or magical); pure damage when both resistances are equal.'
                    + stats('|cffffcc00Extra Damage:|r Agility x 0.6 + 40')),
}
# dummy buff spell -> (template ability, buff template, buff key, duration, tooltip, description, icon)
BUFF_SPELLS = {
    'RegenSpell': ('A166', 'B075', 'Regen', 600., 'Percepting Heart', 'Ch\'en is regenerating her missing HP.', 'Regen'),
    'GuardSpell': ('A166', 'B075', 'Guard', 1., 'Unwavered by Surroundings', 'All damage is blocked.', 'Guard'),
}


def stage():
    main, _ = objects.prepare_documents(ROOT/'object-data', ROOT/'.object-data-raw')
    test, _ = objects.prepare_documents(PROFILE/'object-data', PROFILE/'.object-data-raw')
    config = json.loads((ROOT/'.vscode/wos-build.json').read_text('utf-8-sig'))
    main_strings = raw.parse_wts(Path(config['mainMap'])/'war3map.wts')
    test_strings = raw.parse_wts(PROFILE/'unpacked/war3map.wts')
    ids = IDS
    taken = {objects.object_id(o) for d in main for grp in ('original_objects', 'custom_objects') for o in d[grp]}
    for key, identity in ids.items():
        if identity in taken:
            raise ValueError(f'{key} {identity} is used in MAIN')

    # ---- hero ----
    hero = {}
    for d, o in parts(test, 'units', 'H004'):
        skin = d['source_file'].startswith('war3mapSkin')
        hero[skin] = clone_object(o, ids['hero'], {}, test_strings)
        hero[skin]['old_id'] = raw.rawcode_to_json(b'Hpal')
        hero[skin]['modifications'] = []
    for field, value, kind in [('uhab', ','.join(IDS[s] for s in ('Q', 'W', 'E', 'R', 'T')), 'string'), ('uabi', 'AInv', 'string'),
                               ('upra', 'AGI', 'string'), ('ufil', r'war3mapImported\wos_Chen.mdx', 'string'),
                               ('ua1r', 128, 'int'), ('ua2r', 128, 'int'), ('umh1', 1, 'int'), ('ua1c', 1.4, 'unreal'),
                               ('uhpm', 250, 'int'), ('umpm', 6000, 'int'), ('umpi', 6000, 'int'),
                               ('umpr', 1., 'unreal'),
                               ('ua1b', 22, 'int'), ('ua1w', 'normal', 'string'), ('ucs1', 'MetalMediumSlice', 'string'),
                               ('udp1', 0.35, 'unreal'), ('ubs1', 0.3, 'unreal'),
                               ('ucpt', 0., 'unreal'), ('ucbs', 0., 'unreal'),
                               ('umvr', 1., 'unreal'), ('uacq', 600., 'unreal'), ('umvs', 330, 'int'), ('ustr', 19, 'int'), ('uagi', 26, 'int'),
                               ('uint', 15, 'int'), ('ustp', 1.8, 'unreal'), ('uagp', 2.6, 'unreal'), ('uinp', 1.2, 'unreal')]:
        set_field(hero[False], field, value, kind, leveled=False)
    for field, value, kind in [('umdl', r'war3mapImported\wos_Chen.mdx', 'string'), ('uico', ICON.format('Icon'), 'string'),
                               ('ussi', ICON.format('Icon'), 'string'), ('unam', "Ch'en", 'string'),
                               ('upro', 'Chi Xiao of Lungmen', 'string'), ('utip', "Ch'en", 'string'),
                               ('utub', 'Arknights | Agility. Short-range swordswoman of the Lungmen Guard Department: '
                                        'deadly in a duel, her cuts spread across targets in teamfights.', 'string'),
                               ('usnd', '', 'string'), ('ussc', 3.0, 'unreal')]:  # как у всех героев MAIN: другой масштаб = плашка уровня гуляет
        set_field(hero[True], field, value, kind, leveled=False)
    for skin, obj in hero.items():
        put(test, 'units', skin, obj)

    # ---- abilities Q W W2 E R R2 T (Channel, template Altair Q A11E) ----
    template = {d['source_file'].startswith('war3mapSkin'): o for d, o in parts(test, 'abilities', 'A11E')}
    for slot in SLOTS:
        made = {skin: clone_object(o, ids[slot], {}, test_strings) for skin, o in template.items()}
        for obj in made.values():
            obj['modifications'] = []
        levels = LEVELS[slot]
        x, y = BUTTONS[slot]
        learn = slot in RESEARCH
        hotkey = HOTKEY.get(slot, slot)
        icon = ICON.format(slot)
        for f, v, k in [('alev', levels, 'int'), ('aher', 1 if learn else 0, 'int'), ('arac', 'orc', 'string')]:
            set_field(made[False], f, v, k, 0, 0)
        if learn:
            required, skip = REQUIRED[slot]
            set_field(made[False], 'arlv', required, 'int', 0, 0)
            set_field(made[False], 'alsk', skip, 'int', 0, 0)
        name = slot if slot not in HOTKEY else f'{hotkey} - {slot[0]}{slot[0]}'
        skin_fields = [('anam', SECTION + name, 'string'), ('ahky', hotkey, 'string'),
                       ('abpx', x, 'int'), ('abpy', y, 'int'), ('aart', icon, 'string'), ('arar', icon, 'string'),
                       ('aret', f'{TITLES[slot]} ({hotkey})', 'string'), ('arut', DESCRIPTIONS[slot](1), 'string')]
        if learn:
            skin_fields += [('arhk', slot, 'string'), ('arpx', RESEARCH[slot][0], 'int'), ('arpy', RESEARCH[slot][1], 'int')]
        for f, v, k in skin_fields:
            set_field(made[True], f, v, k, 0, 0)
        target, options = TARGET[slot]
        for level in range(1, levels+1):
            title = f'{TITLES[slot]} ({hotkey})' + (f' [Level {level}]' if levels > 1 else '')
            set_field(made[True], 'atp1', title, 'string', level)
            set_field(made[True], 'aub1', DESCRIPTIONS[slot](level), 'string', level)
            for f, v, k in [('aeat', '', 'string'), ('acat', '', 'string'), ('atat', '', 'string')]:
                set_field(made[True], f, v, k, level)
            for f, v, k, p in [('acdn', COOLDOWN[slot](level), 'unreal', 0), ('amcs', MANA[slot](level), 'int', 0),
                               ('aran', RANGE[slot], 'unreal', 0), ('aare', AREA.get(slot, 0.), 'unreal', 0),
                               ('acas', 0., 'unreal', 0), ('adur', 0., 'unreal', 0), ('ahdu', 0., 'unreal', 0),
                               ('Ncl1', 0., 'unreal', 1), ('Ncl2', target, 'int', 2), ('Ncl3', options, 'int', 3),
                               ('Ncl4', 0., 'unreal', 4), ('Ncl5', 0, 'int', 5), ('Ncl6', ORDERS[slot], 'string', 6),
                               ('atar', ALLOWED[slot], 'string', 0)]:
                set_field(made[False], f, v, k, level, p)
        for skin, obj in made.items():
            put(test, 'abilities', skin, obj)

    # ---- F: passive with a cooldown (Patriot G A0EF, Aexh) and G: passive (Neuvillette F A07W, Agyb) ----
    for slot, source in (('F', 'A0EF'), ('G', 'A07W')):
        made = copy_from(main, test, 'abilities', source, main_strings, ids[slot])
        target = made[True] if True in made else made[False]
        tip = f'{TITLES[slot]} ({slot}) [Passive]'
        for f, v in [('anam', SECTION + slot), ('aart', ICON.format(slot)), ('atp1', tip),
                     ('aub1', DESCRIPTIONS[slot](1)), ('aret', f'{TITLES[slot]} ({slot})'),
                     ('arut', DESCRIPTIONS[slot](1)), ('arar', ICON.format(slot))]:
            set_field(target, f, v, 'string', 1 if f in ('atp1', 'aub1') else 0, 0)
        set_field(target, 'abpx', BUTTONS[slot][0], 'int', 0, 0)
        set_field(target, 'abpy', BUTTONS[slot][1], 'int', 0, 0)
        set_field(made[False], 'arac', 'orc', 'string', 0, 0)
        if slot == 'F':
            set_field(made[False], 'arlv', 1, 'int', 0, 0)
        for skin, obj in made.items():
            put(test, 'abilities', skin, obj)

    # ---- dummy buff spells + their buffs ----
    for key, (spell, buff, buff_key, duration, tip, text, art) in BUFF_SPELLS.items():
        made = {d['source_file'].startswith('war3mapSkin'): clone_object(o, ids[key], {}, test_strings)
                for d, o in parts(test, 'abilities', spell)}
        made[False]['modifications'] = [m for m in made[False]['modifications'] if m.get('level', 0) <= 1]
        made[True]['modifications'] = [m for m in made[True]['modifications'] if m.get('level', 0) <= 1]
        set_field(made[False], 'alev', 1, 'int', 0, 0)
        set_field(made[False], 'arac', 'orc', 'string', 0, 0)
        for f, v, k in [('adur', duration, 'unreal'), ('ahdu', duration, 'unreal'), ('abuf', ids[buff_key], 'string')]:
            set_field(made[False], f, v, k, 1, 0)
        for m in made[False]['modifications']:
            if m['field']['text'] in ('Cri1', 'Cri2', 'Cri3', 'Blo1', 'Blo2', 'Blo3'):
                m['data'] = {'value': 0.0}
        for f, v in [('anam', f'{SECTION}{tip}'), ('atp1', tip), ('aub1', text), ('aart', BUFF_ICON.format(art))]:
            set_field(made[True], f, v, 'string', 1 if f in ('atp1', 'aub1') else 0, 0)
        for skin, obj in made.items():
            put(test, 'abilities', skin, obj)
        bmade = {d['source_file'].startswith('war3mapSkin'): clone_object(o, ids[buff_key], {}, test_strings)
                 for d, o in parts(test, 'buffs', buff)}
        for skin, obj in bmade.items():
            if skin:
                for field, value in (('ftip', tip), ('fube', text), ('ftat', ''), ('fart', BUFF_ICON.format(art))):
                    set_field(obj, field, value, 'string', leveled=False)
            put(test, 'buffs', skin, obj)

    rawdir = PROFILE/'.object-data-raw'
    for d in test:
        raw.encode_object_file(d, d['source_file'])
        raw.dump_json(rawdir/raw.OUTPUT_NAMES[d['source_file']], d)
    for kind, (editable, metadata) in objects.views_from_raw(test, ROOT/'libs/common.j').items():
        raw.dump_json(PROFILE/'object-data'/objects.CATEGORY_FILES[kind], editable)
        raw.dump_json(rawdir/'workspace-meta'/objects.CATEGORY_FILES[kind], metadata)
    raw.dump_json(IDS_PATH, ids)
    print('Chen objects staged:', json.dumps(ids))


if __name__ == '__main__':
    stage()
