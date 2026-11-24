"""Stage Nahida (Genshin Impact, Dendro support) objects in the TEST profile only (2026-11-17).

MAIN object data is only read. Written: test_map/profiles/Nahida (raw + views), ids in object-data/nahida-ids.json.
  * hero H005 = clone of the profile's Altair H004 (INT, ranged like Neuvillette H02H), model wos_Nahida.mdx;
  * Q W E R T G = Channel (ANcl) like Altair, F = passive clone of Neuvillette F (A07W, Agyb);
  * the element system objects of MAIN (the TEST template had other objects under B006-B00B and no A03T):
    A03T (dummy curse, levels 1-10 of MAIN + 11 placeholder + 12 Dendro, 13 Burning, 14 Bloom, 15 Quicken),
    A03U (Water slow), A04T (Steam armour), buffs B006-B00B, B00D-B00F, B012, B03C;
  * Dendro buffs B080 Dendro, B081 Burning, B082 Bloom, B083 Quicken (clones of MAIN B006).
Numbers mirror the globals of test_map/heroes/Nahida.j and triggers/Systems/DecorDestroy_and_Erza_Debuff.j.

    python tools/stage_nahida.py
"""
from pathlib import Path
import copy
import json

import war3_object_data as raw
import war3_object_workspace as objects
from integrate_crocodile_main_objects import clone_object, set_field

ROOT = Path(__file__).resolve().parents[1]
IDS_PATH = ROOT/'object-data/nahida-ids.json'
PROFILE = ROOT/'test_map/profiles/Nahida'
ICON = r'ReplaceableTextures\CommandButtons\BTNHero_Nahida_{}.blp'
IDS = {'hero': 'H005', 'Q': 'A18C', 'W': 'A18D', 'E': 'A18E', 'R': 'A18F', 'T': 'A18G', 'F': 'A18H', 'G': 'A18I',
       'Dendro': 'B080', 'Burning': 'B081', 'Bloom': 'B082', 'Quicken': 'B083'}
MAIN_COPIES = {'abilities': ['A03T', 'A03U', 'A04T'],
               'buffs': ['B006', 'B007', 'B008', 'B009', 'B00A', 'B00B', 'B00D', 'B00E', 'B00F', 'B012', 'B03C']}
SLOTS = 'Q W E R T G'.split()
TITLES = {'Q': 'Akara', 'W': 'Tri-Karma', 'E': 'Akasha Link', 'R': 'Samsara', 'T': 'Shrine of Maya',
          'F': 'Compassion Illuminated', 'G': 'Preserved Consciousness'}
LEVELS = {'Q': 5, 'W': 5, 'E': 5, 'R': 5, 'T': 1, 'G': 1}
ORDERS = {'Q': 'rainoffire', 'W': 'shockwave', 'E': 'holybolt', 'R': 'frostnova', 'T': 'earthquake', 'G': 'innerfire'}
# Channel target type: 0 none, 1 unit, 2 point. Options: 1 visible, 2 area image.
TARGET = {'Q': (2, 3), 'W': (2, 1), 'E': (1, 1), 'R': (1, 1), 'T': (2, 3), 'G': (1, 1)}
ALLOWED = {'Q': 'air,ground,enemy,neutral,vulnerable', 'W': 'air,ground,enemy,neutral,vulnerable',
           'E': 'air,ground,friend,hero,notself,vulnerable,invulnerable', 'R': 'air,ground,enemy,neutral,vulnerable',
           'T': 'air,ground,enemy,neutral,vulnerable', 'G': 'air,ground,friend,hero,self,vulnerable,invulnerable'}
BUTTONS = {'Q': (0, 2), 'W': (1, 2), 'E': (2, 2), 'R': (3, 2), 'T': (3, 1), 'F': (1, 1), 'G': (2, 1)}
RESEARCH = {'Q': (0, 0), 'W': (1, 0), 'E': (2, 0), 'R': (3, 0), 'T': (0, 1)}
REQUIRED = {'Q': (1, 4), 'W': (1, 4), 'E': (1, 4), 'R': (10, 4), 'T': (25, 0)}


def lv(base, step, level):
    return base+step*(level-1)


COOLDOWN = {'Q': lambda l: 8., 'W': lambda l: lv(16., -1, l), 'E': lambda l: 24., 'R': lambda l: lv(30., -2, l),
            'T': lambda l: 90., 'G': lambda l: 60.}
MANA = {'Q': lambda l: lv(90, 10, l), 'W': lambda l: lv(100, 10, l), 'E': lambda l: 80, 'R': lambda l: lv(120, 10, l),
        'T': lambda l: 250, 'G': lambda l: 150}
RANGE = {'Q': 800., 'W': 900., 'E': 900., 'R': 700., 'T': 900., 'G': 800.}
AREA = {'Q': 300., 'T': 900.}


def g(value):
    return f'{value:g}'


DESCRIPTIONS = {
    'Q': lambda l: (f'Nahida deals AoE Dendro magic damage ({g(lv(2, 0.5, l))} x Intelligence, radius 300) at the target point '
                    'and applies Dendro to the enemies hit.|n|cffffa500[Level 5]:|r Akara also roots them for 1.5 sec.'),
    'W': lambda l: ('Tri-Karma spins in front of Nahida for up to 3 sec (turn with the mouse; W again or S ends it). '
                    f'Enemies on its line (900) are marked and linked for {g(lv(8, 1, l))} sec and take '
                    f'{g(lv(1, 0.25, l))} x Intelligence magic damage.|n'
                    'When a linked enemy receives an elemental debuff or takes damage from one, all linked enemies take '
                    f'{g(lv(0.6, 0.1, l))} x Intelligence Dendro magic damage (cooldown 0.5 sec).|n'
                    '|cffffa500[Level 35]:|r elemental debuffs on one linked enemy are replicated to the others '
                    '(replicated debuffs do not replicate again).'),
    'E': lambda l: (f'Links with an allied hero for {g(lv(6, 1, l))} sec. When the ally applies Fire, Water or Lightning, '
                    'Nahida applies Dendro first, so the ally triggers a Dendro reaction at once (3 sec cooldown per enemy). '
                    f'Each reaction through Akasha Link restores {g(lv(2, 1, l))}% of the ally\'s maximum mana.'),
    'R': lambda l: (f'Traps the target enemy in an endless dream: it deals {g(lv(60, 10, l))}% less damage for 5 sec. '
                    'Samsara does not stop moving, casting or applying debuffs.'),
    'T': lambda l: ('Creates the Shrine of Maya (radius 900) for 10 sec. Allied heroes inside gain +40 main stat and '
                    'restore 2% of maximum mana every second. Elemental reactions inside deal 2x damage, and Tri-Karma '
                    'treats every enemy inside as linked.'),
    'F': lambda l: ('Passive: whenever Nahida or an allied hero within 900 triggers an elemental reaction against an enemy '
                    'affected by Dendro, that hero and Nahida restore 2% of maximum HP and 3% of maximum mana '
                    '(cooldown 1 sec).'),
    'G': lambda l: ('Level 35. Stores the consciousness of an allied hero for 5 sec: lethal damage is prevented once, '
                    'all disabling effects are removed and the hero restores 30% of maximum HP.'),
}
BUFFS = {  # id key -> (tooltip, description, icon)
    'Dendro': ('Dendro', 'Loses 20 HP and 10 mana per second (not damage). Duration: 5 sec.', 'Dendro'),
    'Burning': ('Burning (Dendro + Fire)', 'Fire ticks every 0.5 sec, Dendro drains 40 HP and 20 mana per second. '
                'Duration: 5 sec.', 'Burning'),
    'Bloom': ('Bloom (Dendro + Water)', 'A Dendro Core explodes in 0.5 sec: 2 x main stat magic damage, radius 400.', 'Bloom'),
    'Quicken': ('Quicken (Dendro + Lightning)', 'Takes 12% more magic damage. Duration: 5 sec.', 'Quicken'),
}
# A03T level -> (buff key, duration, tooltip)
A03T_NEW = {11: (None, 1.0, 'Unused'), 12: ('Dendro', 5.0, 'Dendro Stack'), 13: ('Burning', 5.0, 'Burning Stack'),
            14: ('Bloom', 1.0, 'Bloom'), 15: ('Quicken', 5.0, 'Quicken Stack')}


def parts(documents, kind, identity):
    return [(d, o) for d in documents if d['kind'] == kind for grp in ('original_objects', 'custom_objects')
            for o in d[grp] if objects.object_id(o) == identity]


def put(test, kind, skin, obj):
    identity = objects.object_id(obj)
    dest = next(d for d in test if d['kind'] == kind and d['source_file'].startswith('war3mapSkin') == skin)
    dest['custom_objects'] = [o for o in dest['custom_objects'] if objects.object_id(o) != identity]
    dest['custom_objects'].append(copy.deepcopy(obj))


def copy_from(main, test, kind, identity, strings, new_id=None):
    """Copy an object (main + skin parts) into the profile, optionally under a new id; returns {skin: obj}."""
    found = parts(main, kind, identity)
    if not found:
        raise ValueError(f'missing {kind} {identity}')
    result = {}
    for d, o in found:
        skin = d['source_file'].startswith('war3mapSkin')
        obj = clone_object(o, new_id or identity, {}, strings)
        result[skin] = obj
    for skin, obj in result.items():
        put(test, kind, skin, obj)
    return result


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

    # ---- element system objects from MAIN ----
    for kind, names in MAIN_COPIES.items():
        for identity in names:
            copy_from(main, test, kind, identity, main_strings)
    a03t = {skin: obj for skin, obj in ((d['source_file'].startswith('war3mapSkin'), o)
                                        for d, o in parts(test, 'abilities', 'A03T'))}
    set_field(a03t[False], 'alev', 15, 'int', 0, 0)
    base_mods = [m for m in a03t[False]['modifications'] if m.get('level', 0) == 1]
    for level, (key, duration, title) in A03T_NEW.items():
        for m in base_mods:
            mod = copy.deepcopy(m)
            mod['level'] = level
            a03t[False]['modifications'].append(mod)
        set_field(a03t[False], 'abuf', ids[key] if key else 'B006', 'string', level, 0)
        set_field(a03t[False], 'adur', duration, 'unreal', level, 0)
        set_field(a03t[False], 'ahdu', duration, 'unreal', level, 0)
        set_field(a03t[True], 'atp1', title, 'string', level, 0)
        set_field(a03t[True], 'aub1', BUFFS[key][1] if key else '', 'string', level, 0)

    # ---- Dendro buffs (clones of MAIN B006) ----
    for key, (tip, text, icon) in BUFFS.items():
        made = copy_from(main, test, 'buffs', 'B006', main_strings, ids[key])
        for skin, obj in made.items():
            if skin:
                for field, value in (('ftip', tip), ('fube', text), ('ftat', ''), ('fart', rf'ReplaceableTextures\CommandButtons\BTNElem_{icon}.blp')):
                    set_field(obj, field, value, 'string', leveled=False)
            put(test, 'buffs', skin, obj)

    # ---- hero ----
    hero = {}
    for d, o in parts(test, 'units', 'H004'):
        hero[d['source_file'].startswith('war3mapSkin')] = clone_object(o, ids['hero'], {}, test_strings)
    for field, value, kind in [('uhab', ','.join(ids[s] for s in 'QWERT'), 'string'), ('uabi', 'AInv', 'string'),
                               ('ufil', r'war3mapImported\wos_Nahida.mdx', 'string'),
                               ('ua1r', 600, 'int'), ('ua2r', 625, 'int'), ('ua1w', 'missile', 'string'),
                               ('ua1z', 1500, 'int'), ('umh1', 1, 'int'), ('ucs1', '', 'string'), ('ua1c', 1.6, 'unreal'),
                               ('uacq', 700., 'unreal'), ('umvs', 330, 'int'), ('uint', 26, 'int'), ('uagi', 14, 'int'),
                               ('ustr', 13, 'int'), ('uinp', 2.4, 'unreal'), ('uagp', 1.4, 'unreal'), ('ustp', 1.3, 'unreal')]:
        set_field(hero[False], field, value, kind, leveled=False)
    for field, value, kind in [('umdl', r'war3mapImported\wos_Nahida.mdx', 'string'), ('uico', ICON.format('Icon'), 'string'),
                               ('ussi', ICON.format('Icon'), 'string'), ('unam', 'Nahida', 'string'),
                               ('upro', 'Lesser Lord Kusanali', 'string'), ('utip', 'Nahida', 'string'),
                               ('utub', 'Genshin Impact | Intelligence. Dendro support: Dendro debuffs, Tri-Karma links '
                                        'and the Shrine of Maya empower elemental reactions.', 'string'),
                               ('ua1m', r'Abilities\Weapons\KeeperGroveMissile\KeeperGroveMissile.mdl', 'string'),
                               ('ussc', 3.0, 'unreal')]:  # как у всех героев MAIN (1.6 — плашка уровня гуляла)
        set_field(hero[True], field, value, kind, leveled=False)
    for skin, obj in hero.items():
        put(test, 'units', skin, obj)

    # ---- abilities ----
    template = {d['source_file'].startswith('war3mapSkin'): o for d, o in parts(test, 'abilities', 'A11E')}
    for slot in SLOTS:
        made = {skin: clone_object(o, ids[slot], {}, test_strings) for skin, o in template.items()}
        for obj in made.values():
            obj['modifications'] = []
        levels = LEVELS[slot]
        x, y = BUTTONS[slot]
        learn = slot in RESEARCH
        for f, v, k in [('alev', levels, 'int'), ('aher', 1 if learn else 0, 'int')]:
            set_field(made[False], f, v, k, 0, 0)
        if learn:
            required, skip = REQUIRED[slot]
            set_field(made[False], 'arlv', required, 'int', 0, 0)
            set_field(made[False], 'alsk', skip, 'int', 0, 0)
        skin_fields = [('anam', 'Nahida ' + slot, 'string'), ('ahky', slot, 'string'), ('abpx', x, 'int'), ('abpy', y, 'int'),
                       ('aart', ICON.format(slot), 'string'), ('arar', ICON.format(slot), 'string'),
                       ('aret', f'{TITLES[slot]} ({slot})', 'string'), ('arut', DESCRIPTIONS[slot](1), 'string')]
        if learn:
            skin_fields += [('arhk', slot, 'string'), ('arpx', RESEARCH[slot][0], 'int'), ('arpy', RESEARCH[slot][1], 'int')]
        for f, v, k in skin_fields:
            set_field(made[True], f, v, k, 0, 0)
        target, options = TARGET[slot]
        for level in range(1, levels+1):
            set_field(made[True], 'atp1', f'{TITLES[slot]} ({slot}) [Level {level}]' if levels > 1 else f'{TITLES[slot]} ({slot})', 'string', level)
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
    for f, v in [('anam', 'Nahida F'), ('aart', ICON.format('F')), ('atp1', 'Compassion Illuminated (F) [Passive]'),
                 ('aub1', DESCRIPTIONS['F'](1)), ('aret', 'Compassion Illuminated (F)'), ('arut', DESCRIPTIONS['F'](1))]:
        level = 1 if f in ('atp1', 'aub1') else 0
        set_field(made[True] if True in made else made[False], f, v, 'string', level, 0)
    target = made[True] if True in made else made[False]
    set_field(target, 'abpx', BUTTONS['F'][0], 'int', 0, 0)
    set_field(target, 'abpy', BUTTONS['F'][1], 'int', 0, 0)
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
    print('Nahida objects staged:', json.dumps(ids))


if __name__ == '__main__':
    stage()
