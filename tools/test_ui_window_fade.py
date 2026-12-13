"""08.12 window fade (WOSUI WUI_Anim*): local alpha/slide motion around open/close.

Checks the presentation contract only; the look itself is verified in game.
"""
from collections import defaultdict
from pathlib import Path
import re
import unittest

from test_wos_ui import load_source

ROOT = Path(__file__).resolve().parents[1]


def seed_fade_globals(g):
    """Declare the fade block's globals exactly as WOSUI.j does (values read from source)."""
    text = (ROOT / 'triggers/WOS_Start/WOSUI.j').read_text(encoding='utf-8-sig')
    block = text.split('// Window open/close fade', 1)[1].split('endglobals', 1)[0]
    pattern = (r'(?m)^\s*private (?:constant )?(boolean|integer|real|string|framehandle|timer|trigger|hashtable)'
               r'( array)? (\w+)(?: = ([^\n]+))?\s*$')
    for kind, array, name, value in re.findall(pattern, block):
        default = False if kind == 'boolean' else 0 if kind in ('integer', 'real') else None
        if array:
            g[name] = defaultdict(lambda v=default: v)
        elif kind == 'hashtable':
            g[name] = {}
        elif value and kind in ('boolean', 'integer', 'real', 'string'):
            g[name] = eval(value.replace('true', 'True').replace('false', 'False'), {})
        elif value:
            g[name] = name  # handle created at map init (CreateTimer)
        else:
            g[name] = default


class Frames:
    def __init__(self, readback=0):
        self.visible = defaultdict(bool)
        self.alpha = defaultdict(lambda: 255)
        self.children = defaultdict(list)
        self.points = {}
        self.lookups = []
        self.created = []
        self.readback = readback

    def set_alpha(self, frame, value):
        # Engine model used here: a parent's alpha overwrites the whole subtree.
        self.alpha[frame] = value
        for child in self.children[frame]:
            self.set_alpha(child, value)

    def get_alpha(self, frame):
        # readback < 0 models a read that rounds down (stored as a float).
        return max(0, self.alpha[frame] + self.readback) if 0 < self.alpha[frame] < 255 else self.alpha[frame]

    def child(self, frame, index):
        self.lookups.append((frame, index))
        return self.children[frame][index]

    def create(self, kind, name, parent, template, index):
        frame = f'{name}#{index}#{len(self.created)}'
        self.created.append(frame)
        return frame


class WindowFade(unittest.TestCase):
    readback = 0

    def setUp(self):
        self.vm = load_source('WOSUI.j')
        seed_fade_globals(self.vm.g)
        self.f = Frames(self.readback)
        f = self.f
        f.children['win'] = ['back', 'row']
        f.children['row'] = ['text']
        f.alpha['back'] = 205  # translucent fill must survive the fade
        self.vm.g.update(
            WUI_Root='root',
            bj_MAX_PLAYER_SLOTS=2,
            Player=lambda i: f'player{i}',
            BlzCreateFrameByType=f.create,
            BlzFrameSetVisible=lambda frame, v: f.visible.__setitem__(frame, v),
            BlzFrameIsVisible=lambda frame: f.visible[frame],
            BlzFrameSetAlpha=f.set_alpha,
            BlzFrameGetAlpha=f.get_alpha,
            BlzFrameGetChildrenCount=lambda frame: len(f.children[frame]),
            BlzFrameGetChild=f.child,
            BlzFrameClearAllPoints=lambda frame: f.points.pop(frame, None),
            BlzFrameSetAbsPoint=lambda frame, point, x, y: f.points.__setitem__(frame, (x, y)),
            BlzFrameSetPoint=lambda frame, point, rel, rpoint, x, y: f.points.__setitem__(frame, (rel, x, y)),
            BlzFrameSetSize=lambda *_: None,
            BlzFrameGetWidth=lambda frame: 0.04,
            BlzFrameGetHeight=lambda frame: 0.04,
            BlzFrameSetTexture=lambda *_: None,
            BlzFrameSetEnable=lambda *_: None,
            BlzFrameSetLevel=lambda *_: None,
            TimerStart=lambda *_: None,
            CreateTrigger=lambda: 'trigger',
            TriggerAddCondition=lambda *_: None,
            TriggerAddAction=lambda *_: None,
            TriggerRegisterPlayerChatEvent=lambda *_: None,
            Condition=lambda *_: None,
            TriggerEvaluate=lambda *_: self.vm.run('WUI_AnimScanWindow'),
        )
        self.vm.run('WUI_AnimRegister', ('win', 50))
        # 09.12: the press halo / veil pools need the theme helpers (WUI_FxCreatePool).
        self.vm.methods.pop('WUI_ThemeTexture', None)
        self.vm.g['WUI_ThemeTexture'] = lambda *_: None
        for point in ('TOPLEFT', 'TOPRIGHT', 'BOTTOMLEFT', 'BOTTOMRIGHT', 'CENTER', 'LEFT', 'RIGHT', 'TOP', 'BOTTOM'):
            self.vm.g.setdefault('FRAMEPOINT_' + point, point)
        self.vm.run('WUI_FxCreatePool')
        self.vm.run('WUI_AnimStart')
        self.vm.run('WUI_AnimScanStep')

    def ticks(self, n):
        for _ in range(n):
            self.vm.run('WUI_AnimTick')

    def cycle(self):
        self.vm.run('WUI_AnimSetVisible', ('win', True))
        self.ticks(30)
        self.vm.run('WUI_AnimSetVisible', ('win', False))
        self.ticks(30)


class WindowFadeContract(WindowFade):
    def test_scan_lists_every_descendant_parent_first(self):
        nodes = [self.vm.g['WUI_AnimNode'][i] for i in range(self.vm.g['WUI_AnimSize'][1])]
        self.assertEqual(set(nodes), {'back', 'row', 'text'})
        self.assertLess(nodes.index('row'), nodes.index('text'))

    def test_open_fades_in_and_restores_child_alpha(self):
        self.vm.run('WUI_AnimSetVisible', ('win', True))
        self.assertTrue(self.f.visible['win'])
        self.assertEqual(1, self.f.alpha['win'])
        self.ticks(4)
        self.assertTrue(1 < self.f.alpha['win'] < 255)
        self.ticks(20)
        self.assertEqual(255, self.f.alpha['win'])
        self.assertEqual(205, self.f.alpha['back'])
        self.assertEqual(255, self.f.alpha['text'])
        self.assertEqual(0, self.vm.g['WUI_AnimActive'])

    def test_close_keeps_window_until_faded_then_hides(self):
        self.f.visible['win'] = True
        self.vm.run('WUI_AnimSetVisible', ('win', False))
        self.assertTrue(self.f.visible['win'])
        self.assertFalse(self.vm.run('WUI_AnimShown', ('win',)))
        self.ticks(3)
        self.assertTrue(self.f.visible['win'])
        self.assertLess(self.f.alpha['win'], 255)
        self.ticks(20)
        self.assertFalse(self.f.visible['win'])
        self.assertEqual(255, self.f.alpha['win'])
        self.assertEqual(205, self.f.alpha['back'])

    def test_reopen_during_close_reverses_and_stays_visible(self):
        self.f.visible['win'] = True
        self.vm.run('WUI_AnimSetVisible', ('win', False))
        self.ticks(2)
        self.vm.run('WUI_AnimSetVisible', ('win', True))
        self.ticks(30)
        self.assertTrue(self.f.visible['win'])
        self.assertEqual(255, self.f.alpha['win'])
        self.assertEqual(205, self.f.alpha['back'])

    def test_owner_alpha_written_during_open_is_kept(self):
        self.vm.run('WUI_AnimSetVisible', ('win', True))
        self.f.alpha['back'] = 90  # owner refresh right after show
        self.ticks(30)
        self.assertEqual(90, self.f.alpha['back'])

    def test_local_motion_never_looks_frames_up(self):
        before = len(self.f.lookups)
        self.cycle()
        self.vm.run('WUI_FxPress', ('back',))
        self.ticks(30)
        self.assertEqual(before, len(self.f.lookups))

    def test_unregistered_frame_is_plain_visibility(self):
        self.vm.run('WUI_AnimSetVisible', ('other', True))
        self.assertTrue(self.f.visible['other'])
        self.assertEqual(0, self.vm.g['WUI_AnimActive'])

    def test_child_added_after_scan_skips_alpha(self):
        # F2 rows built after the scan: touching root alpha would leave them opaque.
        self.f.children['row'].append('late')
        self.f.alpha['late'] = 8
        self.vm.run('WUI_AnimSetVisible', ('win', True))
        self.assertTrue(self.f.visible['win'])
        self.assertEqual(8, self.f.alpha['late'])
        self.assertEqual(255, self.f.alpha['win'])
        self.assertEqual(0, self.vm.g['WUI_AnimActive'])
        self.vm.run('WUI_AnimScanStep')  # next sync rescan picks the row up
        self.vm.run('WUI_AnimSetVisible', ('win', False))
        self.ticks(30)
        self.assertFalse(self.f.visible['win'])
        self.assertEqual(8, self.f.alpha['late'])

    def test_tree_over_budget_never_fades(self):
        self.vm.run('WUI_AnimRegister', ('big', 2))
        self.f.children['big'] = ['a', 'b', 'c']
        self.f.alpha['a'] = 30
        self.vm.run('WUI_AnimScanStep')
        self.assertTrue(self.vm.g['WUI_AnimTrunc'][2])
        self.vm.run('WUI_AnimSetVisible', ('big', True))
        self.assertTrue(self.f.visible['big'])
        self.assertEqual(30, self.f.alpha['a'])

    def test_slide_moves_root_and_lands_on_anchor(self):
        self.vm.run('WUI_AnimSetMotion', ('win', 0.4, 0.3, -0.02))
        self.vm.run('WUI_AnimSetVisible', ('win', True))
        x, y = self.f.points['win']
        self.assertAlmostEqual(0.4, x)
        self.assertAlmostEqual(0.28, y, places=3)
        self.ticks(4)
        self.assertTrue(0.28 < self.f.points['win'][1] < 0.3)
        self.ticks(30)
        self.assertAlmostEqual(0.3, self.f.points['win'][1])
        self.vm.run('WUI_AnimSetVisible', ('win', False))
        self.ticks(3)
        self.assertLess(self.f.points['win'][1], 0.3)
        self.ticks(30)
        self.assertFalse(self.f.visible['win'])
        self.assertAlmostEqual(0.3, self.f.points['win'][1])

    def test_place_during_slide_keeps_offset_and_new_anchor(self):
        self.vm.run('WUI_AnimSetMotion', ('win', 0.4, 0.3, -0.02))
        self.vm.run('WUI_AnimSetVisible', ('win', True))
        self.assertLess(self.vm.run('WUI_AnimPlaceDY', ('win', 0.5, 0.2)), 0.0)
        self.ticks(30)
        self.assertEqual((0.5, 0.2), self.f.points['win'])

    def test_press_glow_runs_from_pool_and_hides(self):
        pool = [fr for fr in self.f.created if fr.startswith('WOSPressHalo#')]
        self.assertEqual(self.vm.g['WUI_FX_MAX'], len(pool))
        self.f.visible['button'] = True
        self.vm.run('WUI_FxPress', ('button',))
        glow = pool[0]
        self.assertTrue(self.f.visible[glow])
        self.assertEqual(('button', 0.0, 0.0), self.f.points[glow])
        # 09.12: the thin halo eases in over the first ~12 %, then fades out.
        self.ticks(3)
        peak = self.f.alpha[glow]
        self.assertGreater(peak, 0)
        self.ticks(8)
        self.assertLess(self.f.alpha[glow], peak)
        self.ticks(20)
        self.assertFalse(self.f.visible[glow])
        self.assertEqual(0, self.vm.g['WUI_FxActive'])

    def test_press_on_hidden_control_is_ignored(self):
        self.vm.run('WUI_FxPress', ('hidden',))
        self.assertEqual(0, self.vm.g['WUI_FxActive'])


class ShellMotion(WindowFade):
    """09.12f (FPS): heavy windows (shop, F2, career) move their tree twice per open/close."""

    def setUp(self):
        super().setUp()
        f = self.f
        self.moves = []

        def abs_point(frame, point, x, y):
            self.moves.append(frame)
            f.points[frame] = (x, y)

        self.vm.g['BlzFrameSetAbsPoint'] = abs_point
        self.vm.g.setdefault('RMinBJ', min)
        self.vm.g.setdefault('RMaxBJ', max)
        self.vm.g.setdefault('RAbsBJ', abs)
        self.vm.run('WUI_AnimRegister', ('heavy', 6000))
        self.vm.run('WUI_AnimSetShell', ('heavy',))
        # F2-like: content hangs on an anchor mover, slides in from the left.
        self.vm.run('WUI_AnimSetDrop', ('heavy', 'anchor', 3, 0.1, 0.0, -0.8, 0.0, True))
        self.card = [fr for fr in f.created if fr.startswith('WOSWindowVeil#')][0]
        del self.moves[:]

    def tree_moves(self):
        return self.moves.count('anchor')

    def test_open_parks_window_card_travels_then_lands_once(self):
        f = self.f
        self.vm.run('WUI_AnimSetVisible', ('heavy', True))
        # Shown at once (owners keep rendering it) but waiting off-screen.
        self.assertTrue(f.visible['heavy'])
        self.assertLess(f.points['anchor'][1], -1.0)
        # The card starts on the window's hidden end, park offset taken back out.
        rel, x, y = f.points[self.card]
        self.assertEqual('heavy', rel)
        self.assertAlmostEqual(-0.8, x, places=3)
        self.assertAlmostEqual(-self.vm.g['WUI_SHELL_PARK'], y, places=3)
        self.ticks(4)
        self.assertTrue(-0.8 < f.points[self.card][1] < 0.0)
        self.assertLess(f.points['anchor'][1], -1.0)
        self.ticks(40)
        self.assertEqual((0.1, 0.0), f.points['anchor'])
        self.assertFalse(f.visible[self.card])
        self.assertEqual(2, self.tree_moves())
        self.assertEqual(0, self.vm.g['WUI_AnimActive'])

    def test_close_covers_then_card_leaves_and_window_rests_hidden(self):
        f = self.f
        self.vm.run('WUI_AnimSetVisible', ('heavy', True))
        self.ticks(40)
        del self.moves[:]
        self.vm.run('WUI_AnimSetVisible', ('heavy', False))
        self.assertFalse(self.vm.run('WUI_AnimShown', ('heavy',)))
        self.ticks(3)
        # Cover phase: window still at rest, card sweeping over it.
        self.assertTrue(f.visible['heavy'])
        self.assertEqual((0.1, 0.0), f.points['anchor'])
        self.assertTrue(f.visible[self.card])
        self.ticks(40)
        self.assertFalse(f.visible['heavy'])
        self.assertEqual((0.1, 0.0), f.points['anchor'])
        self.assertEqual(2, self.tree_moves())
        self.assertEqual(0.0, self.vm.run('WUI_AnimAway', ('heavy',)))

    def test_reopen_during_travel_out_returns_without_extra_moves(self):
        f = self.f
        self.vm.run('WUI_AnimSetVisible', ('heavy', True))
        self.ticks(40)
        self.vm.run('WUI_AnimSetVisible', ('heavy', False))
        self.ticks(12)
        self.vm.run('WUI_AnimSetVisible', ('heavy', True))
        self.assertTrue(self.vm.run('WUI_AnimShown', ('heavy',)))
        self.ticks(40)
        self.assertTrue(f.visible['heavy'])
        self.assertEqual((0.1, 0.0), f.points['anchor'])
        self.assertLessEqual(self.tree_moves(), 4)

    def test_light_slide_skips_subpixel_steps(self):
        self.vm.run('WUI_AnimSetMotion', ('win', 0.4, 0.3, -0.02))
        del self.moves[:]
        self.vm.run('WUI_AnimSetVisible', ('win', True))
        self.ticks(30)
        self.assertAlmostEqual(0.3, self.f.points['win'][1])
        # Open = first place + 9 eased ticks + exact rest = 11 relayouts without the
        # skip; the ease tail under ~1 px is not redrawn.
        self.assertLessEqual(self.moves.count('win'), 10)


class WindowFadeRoundedReadback(WindowFade):
    """Alpha read back one lower than written (float storage)."""
    readback = -1

    def test_forced_alpha_echo_is_not_adopted(self):
        self.vm.run('WUI_AnimSetVisible', ('win', True))
        self.ticks(30)
        # The first capture can only know the read value (one under), never ~255.
        self.assertIn(self.f.alpha['back'], (204, 205))
        self.assertEqual(255, self.f.alpha['text'])

    def test_repeated_cycles_do_not_drift(self):
        self.cycle()
        first = self.f.alpha['back']
        for _ in range(6):
            self.cycle()
        self.assertEqual(first, self.f.alpha['back'])
        self.assertEqual(255, self.f.alpha['win'])


if __name__ == '__main__':
    unittest.main()
