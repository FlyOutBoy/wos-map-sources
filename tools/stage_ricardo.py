"""Stage Ricardo (Limbus Company, The Middle) objects in the TEST profile only (2026-11-23).

MAIN object data is only read. Written: test_map/profiles/Ricardo (raw + views), ids in object-data/ricardo-ids.json.
  * hero H02O = fresh Paladin Hpal with explicit melee hero fields, STR, model wos_Ricardo.mdx;
  * Q W E R T T2 G = Channel (ANcl) like Altair/Nahida, F = passive clone of Neuvillette F (A07W, Agyb);
  * dummy buffs (cast by BuffUnit01): A1A6 Bleed (Acri, no effect) -> B08A, A1A7 Vendetta Mark (Acri) -> B08B,
    A1A8 Payback guard (Ablo, no bonus) -> B08C, A1A9 Vengeance (T passive window, Ablo) -> B08D.
Numbers mirror the globals of test_map/heroes/Ricardo.j.

    python tools/stage_ricardo.py
"""
from pathlib import Path
import copy
import json

import war3_object_data as raw
import war3_object_workspace as objects
from integrate_crocodile_main_objects import clone_object, set_field
from stage_nahida import parts, put, copy_from

ROOT = Path(__file__).resolve().parents[1]
IDS_PATH = ROOT/'object-data/ricardo-ids.json'
PROFILE = ROOT/'test_map/profiles/Ricardo'
ICON = r'ReplaceableTextures\CommandButtons\BTNHero_Ricardo_{}.blp'
BUFF_ICON = r'ReplaceableTextures\CommandButtons\BTNRicardo_{}.blp'
IDS = {'hero': 'H02O', 'Q': 'A19U', 'W': 'A19V', 'E': 'A19W', 'R': 'A19X', 'T': 'A19Y', 'T2': 'A19Z', 'F': 'A1A4',
       'G': 'A1A5', 'BleedSpell': 'A1A6', 'VendettaSpell': 'A1A7', 'GuardSpell': 'A1A8', 'VengeanceSpell': 'A1A9',
       'Bleed': 'B08A', 'Vendetta': 'B08B', 'Guard': 'B08C', 'Vengeance': 'B08D'}
SECTION = 'Other - Ricardo - '
SLOTS = 'Q W E R T T2 G'.split()
ICON_SLOT = {'T2': 'TT'}
TITLES = {'Q': 'Punching', 'W': 'Kicking', 'E': 'Watch Your Back!', 'R': 'Promised Suffering',
          'T': 'MY HAIR COUPOOOOOOOOONS!!!', 'T2': 'COMPLETE AND TOTAL EXTERMINATION!!!', 'F': 'The Book of Vengeance',
          'G': 'Payback'}
HOTKEY = {'T2': 'T'}
LEVELS = {'Q': 5, 'W': 5, 'E': 5, 'R': 5, 'T': 1, 'T2': 1, 'G': 1}
ORDERS = {'Q': 'unholyfrenzy', 'W': 'slow', 'E': 'faeriefire', 'R': 'hex', 'T': 'blizzard', 'T2': 'doom', 'G': 'berserk'}
# Channel target type: 0 none, 1 unit, 2 point. Options: 1 visible, 2 area image.
TARGET = {'Q': (1, 1), 'W': (1, 1), 'E': (1, 1), 'R': (1, 1), 'T': (2, 3), 'T2': (1, 1), 'G': (0, 1)}
ENEMY = 'air,ground,enemy,neutral,vulnerable'
ALLOWED = {'Q': ENEMY, 'W': ENEMY, 'E': ENEMY, 'R': ENEMY, 'T': ENEMY, 'T2': ENEMY, 'G': ''}
BUTTONS = {'Q': (0, 2), 'W': (1, 2), 'E': (2, 2), 'R': (3, 2), 'T': (3, 1), 'T2': (3, 1), 'F': (1, 1), 'G': (2, 1)}
RESEARCH = {'Q': (0, 0), 'W': (1, 0), 'E': (2, 0), 'R': (3, 0), 'T': (0, 1)}
REQUIRED = {'Q': (1, 4), 'W': (1, 4), 'E': (1, 4), 'R': (10, 4), 'T': (25, 0)}


def lv(base, step, level):
    return base+step*(level-1)


def g(value):
    return f'{value:g}'


COOLDOWN = {'Q': lambda l: 8., 'W': lambda l: 10., 'E': lambda l: 14., 'R': lambda l: lv(30., -2, l),
            'T': lambda l: 90., 'T2': lambda l: 1., 'G': lambda l: 18.}
MANA = {'Q': lambda l: lv(80, 10, l), 'W': lambda l: lv(90, 10, l), 'E': lambda l: lv(100, 10, l),
        'R': lambda l: lv(150, 15, l), 'T': lambda l: 200, 'T2': lambda l: 200, 'G': lambda l: 100}
RANGE = {'Q': 350., 'W': 350., 'E': 350., 'R': 700., 'T': 700., 'T2': 800., 'G': 0.}
AREA = {'T': 450.}
BLEED = ('Bleed: a bleeding enemy takes 0.5 x Ricardo\'s Strength + 30 physical damage every time it casts a spell '
         'or uses an item, and loses one stack (up to 10 stacks, 12 sec).')
DESCRIPTIONS = {
    'Q': lambda l: (f'Ricardo dashes to the target enemy and lands a series of 4 punches, dealing {g(lv(1, 0.75, l))} x '
                    'Strength physical damage in total. The last punch applies 1 stack of Bleed.|n' + BLEED),
    'W': lambda l: (f'A series of 3 kicks against the target enemy: {g(lv(0.8, 0.6, l))} x Strength physical damage in total. '
                    'The final kick pushes the enemy 300 away, slows it by 30% for 2 sec and applies 1 stack of Bleed.'),
    'E': lambda l: (f'Ricardo grabs the target enemy, smashes it into the ground (stun 1.2 sec) and kicks it: '
                    f'{g(lv(1.5, 0.75, l))} x Strength physical damage in total. With the last attack he dashes behind '
                    'the enemy. Applies 1 stack of Bleed.'),
    'R': lambda l: (f'Ricardo dashes to the target enemy (700), grabs it, slams it into the ground and kicks it into the ground: '
                    f'{g(lv(2, 1, l))} x Strength physical damage; the last attack also deals {g(lv(1, 0.5, l))} x Strength '
                    'to other enemies around the target (radius 250). Stuns for 1 sec and applies 2 stacks of Bleed. Ricardo is shielded '
                    'during the attack.'),
    'T': lambda l: ('After a 1.65 sec windup (invulnerable) Ricardo leaps and slams the ground (radius 450): 5 x Strength physical '
                    'damage, enemies are pushed away slightly and receive 3 stacks of Bleed.|n'
                    '|cffffcc00Passive:|r when an enemy reaches 10 Vendetta Marks, T cooldown is reduced by 20 sec and T is '
                    'replaced by COMPLETE AND TOTAL EXTERMINATION!!! for 12 sec, a special soundtrack plays (cooldown 90 sec).'),
    'T2': lambda l: ('Ricardo dashes to the target enemy and grabs it; for 1 sec the enemy is restrained and the throw follows '
                     'the mouse. He throws the enemy (500), jumps after it and deals 8 x Strength physical damage to it and '
                     '5 x Strength in radius 450. Stuns the target for 2 sec, other enemies for 1 sec; 3 stacks of Bleed. '
                     'Ricardo and the target are invulnerable during the sequence. Consumes all Vendetta Marks of the enemies hit.'),
    'F': lambda l: ('Passive: enemies that deal damage to Ricardo or to allied heroes within 900 of him receive a Vendetta '
                    'Mark (at most once per 1 sec per enemy, up to 10). When an allied hero is killed, the killer receives '
                    '10 marks (cooldown 20 sec). Vendetta Marks cannot be dispelled and last until the round ends or '
                    'COMPLETE AND TOTAL EXTERMINATION!!! consumes them.'),
    'G': lambda l: ('Level 12. Ricardo stands guard for 1 sec and gains a shield of 15% of his missing HP for 3 sec. If an enemy '
                    'damages him meanwhile, he dashes to it (invulnerable), counterattacks for 3 x Strength physical damage, '
                    'applies 1 stack of Bleed and removes all his debuffs.|n'
                    '|cffffcc00Passive (Vengeance Tattoos):|r Ricardo deals 2% more damage per Vendetta Mark on the enemy '
                    '(up to 20%).'),
}
# dummy buff spell -> (template ability, buff template, buff key, order base, duration, tooltip, description, icon)
BUFF_SPELLS = {
    'BleedSpell': ('A189', 'B07E', 'Bleed', 12., 'Bleed', 'Takes damage on every spell or item use (one stack each).', 'Bleed'),
    'VendettaSpell': ('A189', 'B07E', 'Vendetta', 600., "The Middle's Vendetta Mark",
                      'Ricardo deals more damage to this unit (2% per mark). 10 marks unlock his COMPLETE AND TOTAL '
                      'EXTERMINATION!!!', 'Vendetta'),
    'GuardSpell': ('A166', 'B075', 'Guard', 1., 'Payback', 'Ricardo is ready to counterattack.', 'Tattoo'),
    'VengeanceSpell': ('A166', 'B075', 'Vengeance', 12., 'Vengeance',
                       'COMPLETE AND TOTAL EXTERMINATION!!! replaces MY HAIR COUPONS.', 'Tattoo'),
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
    for field, value, kind in [('uhab', ','.join(IDS[s] for s in ('Q', 'W', 'E', 'R', 'T')), 'string'), ('uabi', 'AInv', 'string'), ('upra', 'STR', 'string'),
                               ('ufil', r'war3mapImported\wos_Ricardo.mdx', 'string'),
                               ('ua1r', 125, 'int'), ('ua2r', 125, 'int'), ('umh1', 1, 'int'), ('ua1c', 1.5, 'unreal'),
                               ('uhpm', 250, 'int'), ('umpm', 6000, 'int'), ('umpi', 6000, 'int'),
                               ('umpr', 1., 'unreal'),
                               ('ua1b', 20, 'int'), ('ua1w', 'normal', 'string'), ('ucs1', 'WoodMediumBash', 'string'),
                               ('udp1', 0.3, 'unreal'), ('ubs1', 0.3, 'unreal'),
                               ('ucpt', 0., 'unreal'), ('ucbs', 0., 'unreal'),
                               ('umvr', 1., 'unreal'), ('uacq', 600., 'unreal'), ('umvs', 320, 'int'), ('ustr', 26, 'int'), ('uagi', 16, 'int'),
                               ('uint', 14, 'int'), ('ustp', 2.4, 'unreal'), ('uagp', 1.5, 'unreal'), ('uinp', 1.2, 'unreal')]:
        set_field(hero[False], field, value, kind, leveled=False)
    for field, value, kind in [('umdl', r'war3mapImported\wos_Ricardo.mdx', 'string'), ('uico', ICON.format('Icon'), 'string'),
                               ('ussi', ICON.format('Icon'), 'string'), ('unam', 'Ricardo', 'string'),
                               ('upro', 'Big Brother of the Middle', 'string'), ('utip', 'Ricardo', 'string'),
                               ('utub', 'Limbus Company | Strength. Melee bruiser of the Middle: Bleed on every hit, '
                                        'Vendetta Marks on everyone who hurts his family.', 'string'),
                               ('usnd', '', 'string'), ('ussc', 3.0, 'unreal')]:  # как у всех героев MAIN: другой масштаб = плашка уровня гуляет
        set_field(hero[True], field, value, kind, leveled=False)
    for skin, obj in hero.items():
        put(test, 'units', skin, obj)

    # ---- abilities Q W E R T T2 G (Channel, template Altair Q A11E) ----
    template = {d['source_file'].startswith('war3mapSkin'): o for d, o in parts(test, 'abilities', 'A11E')}
    for slot in SLOTS:
        made = {skin: clone_object(o, ids[slot], {}, test_strings) for skin, o in template.items()}
        for obj in made.values():
            obj['modifications'] = []
        levels = LEVELS[slot]
        x, y = BUTTONS[slot]
        learn = slot in RESEARCH
        hotkey = HOTKEY.get(slot, slot)
        icon = ICON.format(ICON_SLOT.get(slot, slot))
        for f, v, k in [('alev', levels, 'int'), ('aher', 1 if learn else 0, 'int'), ('arac', 'orc', 'string')]:
            set_field(made[False], f, v, k, 0, 0)
        if learn:
            required, skip = REQUIRED[slot]
            set_field(made[False], 'arlv', required, 'int', 0, 0)
            set_field(made[False], 'alsk', skip, 'int', 0, 0)
        skin_fields = [('anam', SECTION + (slot if slot != 'T2' else 'T - TT'), 'string'), ('ahky', hotkey, 'string'),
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

    # ---- F: passive (Neuvillette F base Agyb) ----
    made = copy_from(main, test, 'abilities', 'A07W', main_strings, ids['F'])
    target = made[True] if True in made else made[False]
    for f, v in [('anam', SECTION + 'F'), ('aart', ICON.format('F')), ('atp1', f'{TITLES["F"]} (F) [Passive]'),
                 ('aub1', DESCRIPTIONS['F'](1)), ('aret', f'{TITLES["F"]} (F)'), ('arut', DESCRIPTIONS['F'](1))]:
        set_field(target, f, v, 'string', 1 if f in ('atp1', 'aub1') else 0, 0)
    set_field(target, 'abpx', BUTTONS['F'][0], 'int', 0, 0)
    set_field(target, 'abpy', BUTTONS['F'][1], 'int', 0, 0)
    set_field(made[False], 'arac', 'orc', 'string', 0, 0)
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
    print('Ricardo objects staged:', json.dumps(ids))


if __name__ == '__main__':
    stage()
