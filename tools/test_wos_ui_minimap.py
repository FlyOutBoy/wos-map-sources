"""Run production minimap allocation, visibility/cleanup, and camera transitions."""
from collections import defaultdict
from pathlib import Path
import unittest
from test_crocodile import JassState
import test_wos_ui as ui

ROOT = Path(__file__).resolve().parents[1]

RAIDEN = 'ReplaceableTextures\\CommandButtons\\BTNHero_Raiden_Icon.blp'
ROUND = 'ReplaceableTextures\\WOSMinimap\\BTNHero_Raiden_Icon.blp'
RING = 'ReplaceableTextures\\WOSMinimap\\Ring.blp'


class HeroMinimap(unittest.TestCase):
    """Round portrait + owner-colour ring per hero/illusion/clone, drawn as frames over the minimap (2026-11-12)."""

    def setUp(self):
        source = (ROOT / 'triggers/Systems/Systems1.j').read_text(encoding='utf-8-sig')
        begin = source.index('function WOS_MinimapIcons_Init ')
        end = source.index('function LearnHeroSpells ', begin)
        self.vm = JassState(source[begin:end])
        self.fields, self.points, self.visible, self.textures, self.sizes = [], {}, {}, {}, {}
        self.levels = {}
        self.seen, self.detected = True, True
        self.icons = {'hero': RAIDEN}
        frames = ['ring%d' % k for k in range(24)]
        self.vm.g.update(WOS_MiniCount=0, WOS_MiniUnits={}, WOS_MiniUnit=defaultdict(lambda: None),
                         WOS_MiniSource=defaultdict(lambda: None), WOS_MiniTexture=defaultdict(lambda: None),
                         WOS_MiniRound=defaultdict(lambda: None), WOS_MiniRingPath=defaultdict(lambda: None),
                         WOS_MiniDotPath=defaultdict(lambda: None), WUI_MiniDotsOf=defaultdict(bool),
                         WOS_MINI_SIZE=.012, WOS_MINI_DOT_SIZE=.0075,
                         BlzFrameSetSize=lambda f, w, h: self.sizes.update({f: w}),
                         WOS_MiniFrom=defaultdict(lambda: None), WOS_MiniTo=defaultdict(lambda: None),
                         WOS_MiniTable=-1, WOS_MINI_POOL=24, WOS_MiniShown=0, WOS_MiniFramesReady=True,
                         WOS_MiniMap='minimap', WOS_MiniRingFrame=dict(enumerate(frames)),
                         WOS_MiniFace={k: 'face%d' % k for k in range(24)},
                         WOS_MiniArrow={k: 'arrow%d' % k for k in range(24)}, WOS_MiniLastX=defaultdict(float),
                         WOS_MiniLastY=defaultdict(float), WOS_MiniMoveAge=defaultdict(float), WOS_MiniDir=defaultdict(int),
                         WOS_MiniRgb=defaultdict(int), WOS_MINI_SELF_SCALE=1.4, WOS_MINI_ARROW_SIZE=.0065,
                         # Per-slot redraw cache (2026-11-14): unchanged natives are skipped.
                         WOS_MiniSlotLevel=defaultdict(int), WOS_MiniSlotRing=defaultdict(lambda: None),
                         WOS_MiniSlotFace=defaultdict(lambda: None), WOS_MiniSlotFaceShown=defaultdict(int),
                         WOS_MiniSlotSize=defaultdict(float), WOS_MiniSlotX=defaultdict(float),
                         WOS_MiniSlotY=defaultdict(float), WOS_MiniSlotArrow=defaultdict(lambda: None),
                         WOS_MiniSlotArrowRgb=defaultdict(int), WOS_MiniSlotArrowSize=defaultdict(float),
                         BlzFrameSetVertexColor=lambda f, c: None, BlzFrameSetLevel=lambda f, n: self.levels.update({f: n}), BlzConvertColor=lambda *a: a,
                         bj_mapInitialPlayableArea='area', GetRectMinX=lambda _: -1000., GetRectMinY=lambda _: -1000.,
                         GetRectMaxX=lambda _: 1000., GetRectMaxY=lambda _: 1000.,
                         BlzFrameGetWidth=lambda _: .14, BlzFrameGetHeight=lambda _: .14, FRAMEPOINT_CENTER='c', FRAMEPOINT_BOTTOMLEFT='bl',
                         BlzFrameSetTexture=lambda f, t, *_: self.textures.update({f: t}),
                         BlzFrameClearAllPoints=lambda _: None,
                         BlzFrameSetPoint=lambda f, p, rel, rp, x, y: self.points.update({f: (round(x, 4), round(y, 4))}),
                         BlzFrameSetVisible=lambda f, v: self.visible.update({f: v}),
                         UNIT_BF_HERO_HIDE_HERO_MINIMAP_DISPLAY='hide-hero-dot', UNIT_BF_HIDE_MINIMAP_DISPLAY='hide-unit-dot',
                         GetLocalPlayer=lambda: 1, BlzGetAbilityIcon=lambda code: self.icons.get(code, 'unknown.blp'),
                         StringHash=lambda text: hash(str(text).lower().replace('/', '\\')),
                         GetPlayerColor=lambda p: 1,
                         BlzSetUnitBooleanField=lambda u, field, value: self.fields.append((field, value)) or True,
                         IsUnitHidden=lambda _: False,
                         IsUnitVisible=lambda *_: self.seen, IsUnitInvisible=lambda *_: not self.detected,
                         GetPlayerId=lambda p: p, WOS_MiniArea=defaultdict(int),
                         WOS_MiniViewMinX=defaultdict(float), WOS_MiniViewMinY=defaultdict(float),
                         WOS_MiniViewMaxX=defaultdict(float), WOS_MiniViewMaxY=defaultdict(float),
                         GetAllyColorFilterState=lambda: self.ally_mode, WOS_SukunaMiniOn=False,
                         GetOwningPlayer=lambda u: u.owner, IsPlayerAlly=lambda a, b: a in self.allies)
        self.ally_mode, self.allies = 0, {1}
        self.hero = self.vm.unit(owner=0)
        self.hero.type = 'hero'
        self.clone = self.vm.unit(owner=0)
        self.clone.type = 'clone-dummy'

    def register(self, u):
        self.vm.run('WOS_RegisterHeroMinimap', (u, self.hero))

    def shown(self):
        return [f for f, v in self.visible.items() if v and f.startswith('ring')]

    def test_hero_and_clone_get_the_same_round_portrait_and_owner_ring(self):
        self.register(self.hero)
        self.register(self.clone)
        self.register(self.clone)
        g = self.vm.g
        self.assertEqual(2, g['WOS_MiniCount'])
        self.assertEqual(ROUND, g['WOS_MiniRound'][1])
        self.assertEqual(g['WOS_MiniRound'][1], g['WOS_MiniRound'][2])
        self.assertEqual(g['WOS_MiniRingPath'][1], g['WOS_MiniRingPath'][2])
        self.assertIn(('hide-hero-dot', True), self.fields)

    def test_unknown_icon_keeps_the_stock_marker(self):
        self.icons['hero'] = 'ReplaceableTextures\\CommandButtons\\BTNFootman.blp'
        self.register(self.hero)
        self.assertEqual(0, self.vm.g['WOS_MiniCount'])
        self.assertEqual([], self.fields)

    def test_frames_follow_units_and_local_visibility(self):
        self.hero.x, self.hero.y = 0., 0.
        self.register(self.hero)
        self.register(self.clone)
        self.vm.run('WOS_UpdateHeroMinimap')
        self.assertEqual(2, len(self.shown()))
        self.assertEqual((.07, .07), self.points['ring0'])
        self.assertEqual(ROUND, self.textures['face0'])
        self.seen = False
        self.vm.run('WOS_UpdateHeroMinimap')
        self.assertEqual([], self.shown())
        self.seen, self.detected = True, False
        self.vm.run('WOS_UpdateHeroMinimap')
        self.assertEqual([], self.shown())

    def test_zoomed_view_maps_onto_the_minimap_and_hides_heroes_outside(self):
        # Local viewer 1 looks at the square view x -500..500, y 0..1000 (what the native minimap shows).
        g = self.vm.g
        g['WOS_MiniArea'][1] = 2
        g['WOS_MiniViewMinX'][1], g['WOS_MiniViewMaxX'][1] = -500., 500.
        g['WOS_MiniViewMinY'][1], g['WOS_MiniViewMaxY'][1] = 0., 1000.
        self.hero.x, self.hero.y = 250., 750.
        self.clone.x, self.clone.y = -900., 500.
        self.register(self.hero)
        self.register(self.clone)
        self.vm.run('WOS_UpdateHeroMinimap')
        self.assertEqual(['ring0'], self.shown())
        self.assertEqual((.105, .105), self.points['ring0'])

    def test_ally_colour_mode_rings_self_white_allies_green_enemies_red(self):
        self.hero.x = self.hero.y = 0.
        self.register(self.hero)
        self.vm.run('WOS_UpdateHeroMinimap')
        self.assertEqual(self.vm.g['WOS_MiniRingPath'][1], self.textures['ring0'])  # owner's player colour
        self.ally_mode = 1
        for owner, ring in ((1, 'RingWhite'), (5, 'Ring2'), (7, 'Ring0')):  # own hero is always white
            self.hero.owner = owner
            self.allies = {1, 5}
            self.vm.run('WOS_UpdateHeroMinimap')
            self.assertTrue(self.textures['ring0'].endswith(ring + '.blp'), (owner, self.textures['ring0']))

    def test_own_marker_is_white_and_larger_and_moving_heroes_get_a_direction_arrow(self):
        self.hero.owner = 1
        self.clone.owner = 7
        self.hero.x = self.hero.y = 0.
        self.clone.x = self.clone.y = 100.
        self.register(self.hero)
        self.register(self.clone)
        self.vm.run('WOS_UpdateHeroMinimap')           # first tick: nobody moved yet
        self.assertTrue(self.textures['ring0'].endswith('RingWhite.blp'), self.textures['ring0'])
        self.assertAlmostEqual(.012 * 1.4, self.sizes['ring0'])
        self.assertAlmostEqual(.012, self.sizes['ring1'])
        self.assertGreater(self.levels['ring0'], self.levels['ring1'])   # own marker above the others
        self.assertFalse(self.visible.get('arrow0'))
        self.hero.x = 100.                              # east -> Arrow0
        self.clone.y = 200.                             # north -> Arrow4
        self.vm.run('WOS_UpdateHeroMinimap')
        self.assertTrue(self.visible['arrow0'] and self.visible['arrow1'])
        self.assertTrue(self.textures['arrow0'].endswith('Arrow0.blp'), self.textures['arrow0'])
        self.assertTrue(self.textures['arrow1'].endswith('Arrow4.blp'), self.textures['arrow1'])
        for _ in range(4):                              # standing still: the arrow fades after ~0.6 s
            self.vm.run('WOS_UpdateHeroMinimap')
        self.assertFalse(self.visible['arrow0'])

    def test_allies_are_always_teal_outside_ally_colour_mode_too(self):
        self.hero.x = self.hero.y = 0.
        self.hero.owner = 5
        self.allies = {1, 5}
        self.register(self.hero)
        self.vm.run('WOS_UpdateHeroMinimap')
        self.assertTrue(self.textures['ring0'].endswith('Ring2.blp'), self.textures['ring0'])
        self.vm.g['WUI_MiniDotsOf'][1] = True
        self.vm.run('WOS_UpdateHeroMinimap')
        self.assertTrue(self.textures['ring0'].endswith('Dot2.blp'), self.textures['ring0'])
        self.hero.owner = 7                           # enemy keeps its own player colour
        self.vm.run('WOS_UpdateHeroMinimap')
        self.assertEqual(self.vm.g['WOS_MiniDotPath'][1], self.textures['ring0'])

    def test_dot_mode_is_per_player_small_colour_dot_without_portrait(self):
        # 12.11: the local player's toggle (WUI_MiniDotsOf) swaps portraits for classic colour dots.
        self.hero.x = self.hero.y = 0.
        self.register(self.hero)
        self.vm.g['WUI_MiniDotsOf'][1] = True
        self.vm.run('WOS_UpdateHeroMinimap')
        self.assertEqual(self.vm.g['WOS_MiniDotPath'][1], self.textures['ring0'])
        self.assertIn('Dot', self.textures['ring0'])
        self.assertFalse(self.visible['face0'])
        self.assertEqual(.0075, self.sizes['ring0'])
        self.ally_mode = 1
        self.hero.owner = 7
        self.vm.run('WOS_UpdateHeroMinimap')
        self.assertTrue(self.textures['ring0'].endswith('Dot0.blp'), self.textures['ring0'])
        self.vm.g['WUI_MiniDotsOf'][1] = False
        self.vm.run('WOS_UpdateHeroMinimap')
        self.assertTrue(self.textures['ring0'].endswith('Ring0.blp'), self.textures['ring0'])
        self.assertTrue(self.visible['face0'])
        self.assertEqual(.012, self.sizes['ring0'])

    def test_removed_clone_is_dropped_and_dead_hero_hidden(self):
        self.register(self.clone)
        self.register(self.hero)
        self.clone.type = 0
        self.hero.life = 0
        self.vm.run('WOS_UpdateHeroMinimap')
        self.assertEqual(1, self.vm.g['WOS_MiniCount'])
        self.assertIs(self.hero, self.vm.g['WOS_MiniUnit'][1])
        self.assertEqual([], self.shown())
        self.hero.life = 100
        self.vm.run('WOS_UpdateHeroMinimap')
        self.assertEqual(1, len(self.shown()))


class ArenaCamera(unittest.TestCase):
    def setup_camera(self, wipe):
        vm = ui.load_source('Starts.j')
        centers, areas = [], []
        hero = vm.unit(owner=0)
        rects = {'base': (14000, 17000), 'arena': (-4000, 7000), 'cage': (-6000, -5000)}
        vm.g.update(Hero={0: hero, 10: None}, gg_rct_Base='base', gg_rct_Arena='arena', gg_rct_Cage='cage',
                    WOS_CameraWipeTarget=defaultdict(int), WUI_PlayAreaWipe=wipe,
                    Player=lambda pid: pid, UNIT_TYPE_DEAD='dead', WOS_CameraArea={0: 0, 10: 0},
                    GetRectCenterX=lambda r: sum(rects[r]) / 2, GetRectCenterY=lambda r: sum(rects[r]) / 2,
                    CheckCoordsInRect=lambda r, x, y: rects[r][0] <= x <= rects[r][1] and rects[r][0] <= y <= rects[r][1],
                    PanCameraToTimedForPlayer=lambda *args: centers.append(args),
                    WOS_MiniSetArea=lambda pid, area, r: areas.append((pid, area, r)),
                    WUI_CancelAreaWipe=lambda pid: areas.append(("cancel", pid)))
        return vm, hero, centers, areas

    def test_base_arena_wipe_covers_the_pan_in_both_directions(self):
        wipes = []
        vm, hero, centers, areas = self.setup_camera(lambda pid: wipes.append(pid) or True)
        hero.x = hero.y = 15000
        vm.run('WOS_UpdateArenaCamera', (0,))
        hero.x = hero.y = 0
        vm.run('WOS_UpdateArenaCamera', (0,))
        self.assertEqual([0], wipes)
        self.assertEqual([(0, 1, 'base')], areas)
        vm.run('WOS_UpdateArenaCamera', (0,))
        self.assertEqual((0, 2, 'arena'), areas[-1])
        hero.x = hero.y = 15000
        vm.run('WOS_UpdateArenaCamera', (0,))
        self.assertEqual([0, 0], wipes)
        self.assertEqual((0, 2, 'arena'), areas[-1])
        vm.run('WOS_UpdateArenaCamera', (0,))
        self.assertEqual((0, 1, 'base'), areas[-1])
        self.assertEqual(3, len(centers))

    def test_return_before_cover_cancels_pending_camera_pan(self):
        vm, hero, centers, areas = self.setup_camera(lambda pid: True)
        hero.x = hero.y = 15000
        vm.run('WOS_UpdateArenaCamera', (0,))
        hero.x = hero.y = 0
        vm.run('WOS_UpdateArenaCamera', (0,))
        hero.x = hero.y = 15000
        vm.run('WOS_UpdateArenaCamera', (0,))
        self.assertEqual([(0, 1, 'base'), ("cancel", 0)], areas)
        self.assertEqual(1, len(centers))

    def test_camera_and_minimap_follow_base_arena_cage_and_death(self):
        vm, hero, centers, areas = self.setup_camera(lambda pid: False)
        hero.x, hero.y = 15000, 15000
        vm.run('WOS_UpdateArenaCamera', (0,))
        vm.run('WOS_UpdateArenaCamera', (0,))
        # Base: one switch and one pan on arrival, no per-tick re-centring.
        self.assertEqual([(0, 1, 'base')], areas)
        self.assertEqual([(0, 15000, 15000, 0.0)], centers)
        hero.x, hero.y = 0, 0
        vm.run('WOS_UpdateArenaCamera', (0,))
        self.assertEqual((0, 2, 'arena'), areas[-1])
        hero.x, hero.y = -5500, -5500
        vm.run('WOS_UpdateArenaCamera', (0,))
        self.assertEqual((0, 3, 'cage'), areas[-1])
        # Dead (even inside the cage): arena, camera at the arena centre.
        hero.life = 0
        vm.run('WOS_UpdateArenaCamera', (0,))
        self.assertEqual((0, 2, 'arena'), areas[-1])
        self.assertEqual((0, 1500, 1500, 0.0), centers[-1])
        # Alive outside every area (pick/test): whole map.
        hero.life = 100
        hero.x, hero.y = 10000, -3000
        vm.run('WOS_UpdateArenaCamera', (0,))
        self.assertEqual((0, 0, None), areas[-1])
        # Observer slot: never switched.
        count = len(areas)
        vm.run('WOS_UpdateArenaCamera', (10,))
        self.assertEqual(count, len(areas))


class MiniSetArea(unittest.TestCase):
    def test_square_view_and_camera_bounds_inside_margins(self):
        source = (ROOT / 'triggers/Systems/Systems1.j').read_text(encoding='utf-8-sig')
        begin = source.index('function WOS_MiniAreaTexture ')
        end = source.index('function WOS_MiniFracX ', begin)
        vm = JassState(source[begin:end])
        bounds, tex = [], []
        rects = {'arena': (-4096., 6656., 7168., 16384.), 'cage': (-5760., -5664., -5120., -5024.)}
        margins = {'L': 512., 'R': 512., 'B': 256., 'T': 256.}
        vm.g.update(WOS_MINI_MIN_SIDE=1280., WOS_MiniArea=defaultdict(int),
                    WOS_MiniViewMinX=defaultdict(float), WOS_MiniViewMinY=defaultdict(float),
                    WOS_MiniViewMaxX=defaultdict(float), WOS_MiniViewMaxY=defaultdict(float),
                    GetRectMinX=lambda r: rects[r][0], GetRectMinY=lambda r: rects[r][1],
                    GetRectMaxX=lambda r: rects[r][2], GetRectMaxY=lambda r: rects[r][3],
                    RMaxBJ=max, GetLocalPlayer=lambda: 0, Player=lambda p: p,
                    CAMERA_MARGIN_LEFT='L', CAMERA_MARGIN_RIGHT='R', CAMERA_MARGIN_BOTTOM='B', CAMERA_MARGIN_TOP='T',
                    GetCameraMargin=lambda m: margins[m],
                    SetCameraBounds=lambda *a: bounds.append(a), BlzChangeMinimapTerrainTex=lambda t: tex.append(t),
                    WOS_MiniTexLocal=-1, WOS_DESYNC_PROBE_ENABLED=False, WOS_ProbeClock=None)
        vm.run('WOS_MiniSetArea', (0, 2, 'arena'))
        g = vm.g
        view = (g['WOS_MiniViewMinX'][0], g['WOS_MiniViewMinY'][0], g['WOS_MiniViewMaxX'][0], g['WOS_MiniViewMaxY'][0])
        # Same square as tools/build_minimap_areas.py view(): (-4096, 5888, 7168, 17152).
        self.assertEqual((-4096., 5888., 7168., 17152.), view)
        self.assertEqual((-3584., 6144.), bounds[-1][:2])
        self.assertEqual((6656., 16896.), bounds[-1][4:6])
        self.assertTrue(tex[-1].endswith('Area_Arena.blp'))
        vm.run('WOS_MiniSetArea', (0, 3, 'cage'))
        self.assertEqual(1280., g['WOS_MiniViewMaxX'][0] - g['WOS_MiniViewMinX'][0])
        self.assertTrue(tex[-1].endswith('Area_Cage.blp'))
        # Same area again: no minimap picture reload (2026-11-27).
        loads = len(tex)
        vm.run('WOS_MiniSetArea', (0, 3, 'cage'))
        self.assertEqual(loads, len(tex))
        # Margins larger than the view: bounds collapse to the centre, never inverted.
        margins.update(L=900., R=900., B=900., T=900.)
        vm.run('WOS_MiniSetArea', (0, 3, 'cage'))
        b = bounds[-1]
        self.assertLessEqual(b[0], b[4])
        self.assertLessEqual(b[1], b[5])
        self.assertEqual(-5440., b[0])


if __name__ == '__main__':
    unittest.main()
