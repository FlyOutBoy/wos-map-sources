"""Stage Minato Namikaze objects in the TEST profile only (2026-12-11), same procedure as stage_chen.py.

MAIN object data is only read. Written: test_map/profiles/Minato (raw + views), ids in object-data/minato-ids.json.
Rawcodes are TEMPORARY placeholders from the Minato package (docs/OBJECTS.md), checked free in MAIN and all profiles.
  * hero H0MN = fresh Paladin Hpal (template H004 like Ch'en) with melee AGI hero fields; no Minato model exists yet,
    so the unit uses Ch'en's model wos_Chen.mdx as a stand-in;
  * Q Q2 W W2 R T TQ TW TR TT G = Channel (ANcl, template Altair Q A11E); Q2/TQ share Q's button, W2/TW W's,
    TR R's, TT T's (SetPlayerAbilityAvailable swaps in Minato.j);
  * E, TE = Item Illusions (AIil, template A024) on self: the script finds the new illusion (MinatoE_SearchTime);
  * BM00 (MinatoMark_Buff_ID) is not created: Minato.j draws the mark with an attached effect and never uses it.
Numbers mirror the globals of test_map/heroes/Minato.j; cooldown/mana are TEST defaults (balance later).

    python tools/stage_minato.py
"""
from pathlib import Path
import json

import war3_object_data as raw
import war3_object_workspace as objects
from integrate_crocodile_main_objects import clone_object, set_field
from stage_nahida import parts, put

ROOT = Path(__file__).resolve().parents[1]
IDS_PATH = ROOT/'object-data/minato-ids.json'
PROFILE = ROOT/'test_map/profiles/Minato'
ICON = r'ReplaceableTextures\CommandButtons\BTNHero_Minato_{}.blp'
IDS = {'hero': 'H0MN', 'Q': 'AM00', 'Q2': 'AM01', 'W': 'AM02', 'W2': 'AM03', 'E': 'AM04', 'R': 'AM05', 'T': 'AM06',
       'TQ': 'AM07', 'TW': 'AM08', 'TE': 'AM09', 'TR': 'AM0A', 'TT': 'AM0B', 'G': 'AM0C'}
SECTION = 'Other - Minato Namikaze - '
CHANNEL = 'Q Q2 W W2 R T TQ TW TR TT G'.split()
ILLUSION = 'E TE'.split()
TITLES = {'Q': 'Flying Raijin Kunai', 'Q2': 'Flying Thunder God', 'W': 'Rasengan', 'W2': 'Flying Thunder God: Rasengan',
          'E': 'Shadow Clone', 'R': 'Flying Thunder God: Combination', 'T': 'Kurama Chakra Mode',
          'TQ': 'Kurama: Kunai Barrage', 'TW': 'Kurama: Giant Rasengan', 'TE': 'Kurama: Shadow Clones',
          'TR': 'Kurama: Combination', 'TT': 'Tailed Beast Ball', 'G': 'Flying Thunder God Seal'}
HOTKEY = {'Q2': 'Q', 'TQ': 'Q', 'W2': 'W', 'TW': 'W', 'TE': 'E', 'TR': 'R', 'TT': 'T'}
LEVELS = {'Q': 5, 'Q2': 5, 'W': 5, 'W2': 5, 'E': 5, 'R': 5, 'T': 1,
          'TQ': 5, 'TW': 5, 'TE': 5, 'TR': 5, 'TT': 1, 'G': 1}
# unique base orders: alternates share a button slot with their base ability
ORDERS = {'Q': 'unholyfrenzy', 'Q2': 'cripple', 'W': 'slow', 'W2': 'curse', 'R': 'hex', 'T': 'roar',
          'TQ': 'blizzard', 'TW': 'frostnova', 'TR': 'polymorph', 'TT': 'flamestrike', 'G': 'faeriefire'}
# Channel target type: 0 none, 1 unit, 2 point, 3 unit or point. Options: 1 visible, 3 visible + area image.
TARGET = {'Q': (2, 1), 'Q2': (2, 1), 'W': (1, 1), 'W2': (1, 1), 'R': (1, 1), 'T': (0, 1),
          'TQ': (2, 1), 'TW': (1, 1), 'TR': (1, 1), 'TT': (2, 3), 'G': (1, 1)}
ENEMY = 'air,ground,enemy,neutral,vulnerable'
ANY = 'air,ground,enemy,friend,self,neutral,vulnerable'
ALLOWED = {s: ENEMY for s in CHANNEL}
ALLOWED.update(G=ANY, Q=ENEMY, Q2=ENEMY, TQ=ENEMY, TT=ENEMY)
BUTTONS = {'Q': (0, 2), 'Q2': (0, 2), 'TQ': (0, 2), 'W': (1, 2), 'W2': (1, 2), 'TW': (1, 2), 'E': (2, 2), 'TE': (2, 2),
           'R': (3, 2), 'TR': (3, 2), 'T': (3, 1), 'TT': (3, 1), 'G': (2, 1)}
RESEARCH = {'Q': (0, 0), 'W': (1, 0), 'E': (2, 0), 'R': (3, 0), 'T': (0, 1)}
REQUIRED = {'Q': (1, 4), 'W': (1, 4), 'E': (1, 4), 'R': (10, 4), 'T': (25, 0)}


def lv(base, step, level):
    return base+step*(level-1)


def g(value):
    return f'{value:g}'


COOLDOWN = {'Q': lambda l: 8., 'Q2': lambda l: 1.5, 'W': lambda l: 10., 'W2': lambda l: 1., 'E': lambda l: 16.,
            'R': lambda l: lv(24., -1.5, l), 'T': lambda l: 90., 'TQ': lambda l: 4., 'TW': lambda l: 6.,
            'TE': lambda l: 10., 'TR': lambda l: 12., 'TT': lambda l: 40., 'G': lambda l: 20.}
MANA = {'Q': lambda l: lv(60, 10, l), 'W': lambda l: lv(80, 10, l), 'E': lambda l: lv(100, 10, l),
        'R': lambda l: lv(150, 15, l), 'T': lambda l: 200, 'G': lambda l: 50}
RANGE = {'Q': 1100., 'Q2': 99999., 'W': 150., 'W2': 700., 'R': 600., 'T': 0., 'TQ': 1100., 'TW': 900.,
         'TR': 600., 'TT': 1500., 'G': 600., 'E': 99999., 'TE': 99999.}
AREA = {'TT': 450.}
# E / TE illusion: damage dealt / received (x), lifetime (sec)
ILLUSION_DEALT = lambda l: lv(0.30, 0.05, l)
ILLUSION_TAKEN = 2.0
ILLUSION_TIME = 12.0


def stats(*lines):
    return '|n|n|cffffcc00Ability Stats:|r|n' + '|n'.join(lines)


def phys(text):
    return f'|cffff7f00Phys. Damage:|r {text}'


def mag(text):
    return f'|cff33ccffMag. Damage:|r {text}'


TEMP = '|cff808080TEST: temporary object, numbers are not final.|r'
DESCRIPTIONS = {
    'Q': lambda l: ('Minato throws a Flying Raijin kunai to the target point. The first enemy hit is marked; while any '
                    'mark exists Q becomes Flying Thunder God.'
                    + stats(phys(f'Agility x {g(lv(1.2, 0.3, l))}'), f'|cffffcc00Mark:|r {g(lv(5, 1.25, l))} sec',
                            '|cffffa500[Lv. 5]:|r a missed kunai stays on the ground for 35 sec', TEMP)),
    'Q2': lambda l: ('Flying Thunder God: Minato teleports to the mark nearest to the target point.' + stats(TEMP)),
    'W': lambda l: ('Minato strikes the target enemy with a Rasengan: damage around it, knockback and a short stun. '
                    'For 3 sec W becomes Flying Thunder God: Rasengan.'
                    + stats(mag(f'Agility x {g(lv(2.0, 0.5, l))}'), '|cffffcc00Stun:|r 0.5 sec',
                            '|cffffcc00Radius:|r 200', TEMP)),
    'W2': lambda l: ('Minato jumps to the target enemy (700) and strikes it with a Rasengan (80% damage). '
                     'No windup from level 5.' + stats(TEMP)),
    'E': lambda l: ('Cast on Minato: a shadow clone appears. The clone repeats Minato\'s next Q, W and R at reduced damage.'
                    + stats(f'|cffffcc00Copied damage:|r {g(lv(30, 5, l))}%', TEMP)),
    'R': lambda l: ('Minato dashes to the target enemy, hits it 4 times and finishes with a Rasengan. A shadow clone joins in. '
                    'E, then W, then R inside the combo windows: Rasen Senko (bigger area, 1.5 sec stun).'
                    + stats(phys('Agility x 0.6 per hit'), mag(f'Agility x {g(lv(2.0, 0.5, l))} (final)'),
                            '|cffffcc00Stun:|r 1 sec', TEMP)),
    'T': lambda l: ('Kurama Chakra Mode for 15 sec: +15% damage, the abilities become their Kurama versions.' + stats(TEMP)),
    'TQ': lambda l: ('Kurama: Minato throws 3 kunai in a fan without stopping his attacks.' + stats(TEMP)),
    'TW': lambda l: ('Kurama: Minato jumps to the target enemy (900) with a giant Rasengan (radius 320).'
                     + stats(mag(f'Agility x {g(lv(3.0, 0.6, l))}'), TEMP)),
    'TE': lambda l: ('Kurama: up to 2 shadow clones.' + stats(TEMP)),
    'TR': lambda l: ('Kurama: Combination with 6 hits and 150% damage.' + stats(TEMP)),
    'TT': lambda l: ('Kurama: Minato channels for 1.2 sec and launches a Tailed Beast Ball to the target point (radius 450). '
                     'Clones never copy it.' + stats(mag('Agility x 8'), '|cffffcc00Stun:|r 1 sec', TEMP)),
    'G': lambda l: ('Enemy: a long Flying Thunder God seal (20 sec) Minato can teleport to. Ally: the ally jumps to the '
                    'nearest kunai or mark.' + stats(TEMP)),
}


def learnable(slot):
    return slot in RESEARCH


def common_fields(made, slot):
    levels = LEVELS[slot]
    x, y = BUTTONS[slot]
    hotkey = HOTKEY.get(slot, slot)
    icon = ICON.format(slot)
    learn = learnable(slot)
    for f, v, k in [('alev', levels, 'int'), ('aher', 1 if learn else 0, 'int'), ('arac', 'orc', 'string')]:
        set_field(made[False], f, v, k, 0, 0)
    if learn:
        required, skip = REQUIRED[slot]
        set_field(made[False], 'arlv', required, 'int', 0, 0)
        set_field(made[False], 'alsk', skip, 'int', 0, 0)
    name = slot if slot not in HOTKEY else f'{hotkey} - {slot}'
    skin_fields = [('anam', SECTION + name, 'string'), ('ahky', hotkey, 'string'),
                   ('abpx', x, 'int'), ('abpy', y, 'int'), ('aart', icon, 'string'), ('arar', icon, 'string'),
                   ('aret', f'{TITLES[slot]} ({hotkey})', 'string'), ('arut', DESCRIPTIONS[slot](1), 'string')]
    if learn:
        skin_fields += [('arhk', slot, 'string'), ('arpx', RESEARCH[slot][0], 'int'), ('arpy', RESEARCH[slot][1], 'int')]
    for f, v, k in skin_fields:
        set_field(made[True], f, v, k, 0, 0)
    for level in range(1, levels+1):
        title = f'{TITLES[slot]} ({hotkey})' + (f' [Level {level}]' if levels > 1 else '')
        set_field(made[True], 'atp1', title, 'string', level)
        set_field(made[True], 'aub1', DESCRIPTIONS[slot](level), 'string', level)
        for f, v, k in [('aeat', '', 'string'), ('acat', '', 'string'), ('atat', '', 'string')]:
            set_field(made[True], f, v, k, level)


def stage():
    main, _ = objects.prepare_documents(ROOT/'object-data', ROOT/'.object-data-raw')
    test, _ = objects.prepare_documents(PROFILE/'object-data', PROFILE/'.object-data-raw')
    test_strings = raw.parse_wts(PROFILE/'unpacked/war3map.wts')
    ids = IDS
    taken = {objects.object_id(o) for d in main for grp in ('original_objects', 'custom_objects') for o in d[grp]}
    taken_test = {objects.object_id(o) for d in test for grp in ('original_objects', 'custom_objects') for o in d[grp]}
    for key, identity in ids.items():
        if identity in taken:
            raise ValueError(f'{key} {identity} is used in MAIN')
        if identity in taken_test and not parts(test, 'units' if key == 'hero' else 'abilities', identity):
            raise ValueError(f'{key} {identity} is used in the TEST profile by another kind')

    # ---- hero (template H004 like Ch'en) ----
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
                               ('umvr', 1., 'unreal'), ('uacq', 600., 'unreal'), ('umvs', 340, 'int'), ('ustr', 18, 'int'), ('uagi', 26, 'int'),
                               ('uint', 17, 'int'), ('ustp', 1.8, 'unreal'), ('uagp', 2.7, 'unreal'), ('uinp', 1.4, 'unreal')]:
        set_field(hero[False], field, value, kind, leveled=False)
    for field, value, kind in [('umdl', r'war3mapImported\wos_Chen.mdx', 'string'), ('uico', ICON.format('Icon'), 'string'),
                               ('ussi', ICON.format('Icon'), 'string'), ('unam', 'Minato Namikaze', 'string'),
                               ('upro', 'Yellow Flash of the Leaf', 'string'), ('utip', 'Minato Namikaze', 'string'),
                               ('utub', 'Naruto | Agility. Fourth Hokage: marks enemies with kunai and teleports to them '
                                        '(TEST: model is a stand-in).', 'string'),
                               ('usnd', '', 'string'), ('ussc', 3.0, 'unreal')]:  # как у всех героев MAIN
        set_field(hero[True], field, value, kind, leveled=False)
    for skin, obj in hero.items():
        put(test, 'units', skin, obj)

    # ---- Channel abilities (template Altair Q A11E) ----
    template = {d['source_file'].startswith('war3mapSkin'): o for d, o in parts(test, 'abilities', 'A11E')}
    for slot in CHANNEL:
        made = {skin: clone_object(o, ids[slot], {}, test_strings) for skin, o in template.items()}
        for obj in made.values():
            obj['modifications'] = []
        common_fields(made, slot)
        target, options = TARGET[slot]
        for level in range(1, LEVELS[slot]+1):
            for f, v, k, p in [('acdn', COOLDOWN[slot](level), 'unreal', 0), ('amcs', MANA.get(slot, lambda l: 0)(level), 'int', 0),
                               ('aran', RANGE[slot], 'unreal', 0), ('aare', AREA.get(slot, 0.), 'unreal', 0),
                               ('acas', 0., 'unreal', 0), ('adur', 0., 'unreal', 0), ('ahdu', 0., 'unreal', 0),
                               ('Ncl1', 0., 'unreal', 1), ('Ncl2', target, 'int', 2), ('Ncl3', options, 'int', 3),
                               ('Ncl4', 0., 'unreal', 4), ('Ncl5', 0, 'int', 5), ('Ncl6', ORDERS[slot], 'string', 6),
                               ('atar', ALLOWED[slot], 'string', 0)]:
                set_field(made[False], f, v, k, level, p)
        for skin, obj in made.items():
            put(test, 'abilities', skin, obj)

    # ---- E / TE: Item Illusions on self (template A024, AIil) ----
    template = {d['source_file'].startswith('war3mapSkin'): o for d, o in parts(test, 'abilities', 'A024')}
    if False not in template:
        raise ValueError('template A024 (AIil) missing in the TEST profile')
    for slot in ILLUSION:
        made = {skin: clone_object(o, ids[slot], {}, test_strings) for skin, o in template.items()}
        if True not in made:  # A024 has no skin part: build one from the Channel skin of Q
            made[True] = clone_object(next(o for d, o in parts(test, 'abilities', ids['Q'])
                                           if d['source_file'].startswith('war3mapSkin')), ids[slot], {}, test_strings)
            made[True]['old_id'] = raw.rawcode_to_json(b'AIil')
        for obj in made.values():
            obj['modifications'] = []
        common_fields(made, slot)
        for level in range(1, LEVELS[slot]+1):
            for f, v, k, p in [('acdn', COOLDOWN[slot](level), 'unreal', 0), ('amcs', MANA.get(slot, lambda l: 0)(level), 'int', 0),
                               ('aran', RANGE[slot], 'unreal', 0), ('aare', 0., 'unreal', 0),
                               ('adur', ILLUSION_TIME, 'unreal', 0), ('ahdu', ILLUSION_TIME, 'unreal', 0),
                               ('Iild', ILLUSION_DEALT(level), 'unreal', 1), ('Iilw', ILLUSION_TAKEN, 'unreal', 2),
                               ('atar', 'self,vulnerable,invulnerable', 'string', 0)]:
                set_field(made[False], f, v, k, level, p)
        for skin, obj in made.items():
            put(test, 'abilities', skin, obj)

    rawdir = PROFILE/'.object-data-raw'
    for d in test:
        raw.encode_object_file(d, d['source_file'])
        raw.dump_json(rawdir/raw.OUTPUT_NAMES[d['source_file']], d)
    for kind, (editable, metadata) in objects.views_from_raw(test, ROOT/'libs/common.j').items():
        raw.dump_json(PROFILE/'object-data'/objects.CATEGORY_FILES[kind], editable)
        raw.dump_json(rawdir/'workspace-meta'/objects.CATEGORY_FILES[kind], metadata)
    raw.dump_json(IDS_PATH, ids)
    print('Minato objects staged:', json.dumps(ids))


if __name__ == '__main__':
    stage()
