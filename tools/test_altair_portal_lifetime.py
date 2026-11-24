"""Exercise Altair T's effect ownership through its gameplay entry points."""

import re
from types import SimpleNamespace
import unittest

from test_crocodile import JassState
from test_item_shop_followup import function, numeric, source


class AltairPortalLifetimeTests(unittest.TestCase):
    def setUp(self):
        text = numeric(source("Heroes/Altair.j"))
        portal = re.search(r"(?ms)^    private struct AltairT\n.*?^    endstruct", text)[0]
        portal = re.sub(r" //[^\n]*", "", portal)
        portal = re.sub(r"(?m)^        private ((?:real|integer) \w+)$", r"        \1", portal)
        portal = portal.replace("static if LIBRARY_KenjakuSpells then", "if false then")
        entry_points = ("AltairTClose_Start", "AltairT2_Start", "Altair_Death", "AltairAlive")
        constants = re.findall(
            r"(?m)^        (?:constant )?(?:integer|real|string) Altair(?:T\w*|G_ID|_ID) = [^\n]+", text
        )
        self.vm = JassState("\n".join([*constants, portal, *(function(text, name) for name in entry_points)]))
        self.state = self.vm.structs["AltairT"].statics
        self.state.update(MUI_AltairT=-1, m_AltairT=[None])
        self.caster = self.vm.unit(owner=0)
        self.caster.type = self.vm.g["Altair_ID"]
        self.cooldowns = []
        self.fades = []
        self.vm.g.update(
            AltairTable={}, AltairGroup=[], AltairT_Realm="realm", gg_rct_Arena="arena", NoDecor_Cond=None,
            Altair_Register=lambda *_: None,
            AltairVoice=SimpleNamespace(AltairVoice_Start=lambda *_: None),
            AltairF=SimpleNamespace(AltairF_Stop=lambda *_: None),
            AltairHero=SimpleNamespace(AltairHero_Get=lambda *_: 0, AltairHero_OnHeroDeath=lambda *_: None),
            AltairSF_DeathStacks=10, IsUnitType=lambda u, kind: kind == "UNIT_TYPE_HERO" or (kind == "UNIT_TYPE_DEAD" and u.life <= 0),
            AltairTick_On=lambda *_: None, AltairTick_Off=lambda *_: None,
            CheckCoordsInRect=lambda *_: True, GAngle2=lambda *_: 0.0,
            GetRectMinX=lambda _: -5000.0, GetRectMinY=lambda _: -5000.0,
            GetRectMaxX=lambda _: 5000.0, GetRectMaxY=lambda _: 5000.0,
            GroupEnumUnitsInRange=lambda group, *_: group.clear(),
            WUI_HeroProgressPublic=lambda *_: None, WUI_HeroProgressPublicRoster=lambda *_: None,
            SetPlayerAbilityAvailable=lambda *_: None, GetLocalPlayer=lambda: -1,
            SetUnitPosition=self.set_position, EffectSpawn=lambda *_: self.effect(255, 1.0),
            DestroyEffect=lambda fx: setattr(fx, "destroyed", True),
            BlzStartUnitAbilityCooldown=lambda *args: self.cooldowns.append(args),
            EffectSpawnColor=self.spawn, EffectSpawnScale=lambda *_: self.effect(255, 1.0),
            BlzSetSpecialEffectScale=lambda fx, scale: self.update(fx, "scale", scale),
            BlzSetSpecialEffectAlpha=lambda fx, alpha: self.update(fx, "alpha", alpha),
            ColorEffDummy3=lambda fx, wait, r, g, b, time: self.fade(fx, wait, r, g, b, 255, time),
            ColorEffDummy3Alpha=self.fade,
        )
        self.assertTrue(self.vm.run("AltairT_Start", (self.caster, 100., 200.)))
        self.portal = self.state["m_AltairT"][0]
        self.effects = self.current_effects()

    @staticmethod
    def effect(alpha, scale):
        return SimpleNamespace(alpha=alpha, scale=scale, retiring=False, destroyed=False)

    def spawn(self, _model, _x, _y, _facing, _speed, scale, _height, _r, _g, _b, alpha):
        return self.effect(alpha, scale)

    @staticmethod
    def set_position(unit, x, y):
        unit.x, unit.y = x, y

    def update(self, fx, field, value):
        self.assertFalse(fx.retiring or fx.destroyed, f"Portal wrote {field} after handing the effect to fade-out")
        setattr(fx, field, value)

    def fade(self, fx, wait, _r, _g, _b, alpha, duration):
        if fx is not None:
            self.assertFalse(fx.retiring, "Effect was submitted for fade-out twice")
            self.assertEqual(fx.alpha, alpha)
            fx.retiring = True
            self.fades.append(SimpleNamespace(fx=fx, left=wait + duration, duration=duration))

    def current_effects(self):
        return (self.portal.portal, self.portal.gate, self.portal.gate2)

    def step(self, ticks):
        for _ in range(ticks):
            for fade in self.fades:
                fade.left -= 0.03
                if fade.left <= 0.0:
                    fade.fx.destroyed = True
            self.vm.run("AltairT_Loop")

    def assert_closed(self):
        self.assertFalse(self.vm.run("AltairT_IsOpen", (self.caster,)))
        self.assertEqual((None, None, None), self.current_effects())
        self.assertEqual(0.0, self.portal.portalGrowDuration)
        self.assertEqual(-1, self.state["MUI_AltairT"])
        self.assertEqual([self.vm.g["AltairT_Cooldown"]], [args[2] for args in self.cooldowns])
        self.assertEqual([0.4, 0.4, 0.4], [fade.duration for fade in self.fades[:3]])
        self.assertTrue(all(fx.destroyed for fx in self.effects))

    def test_early_g_cancels_growth_before_fading(self):
        self.step(8)
        self.assertTrue(0 < self.effects[0].alpha < 255)
        self.vm.run("AltairTClose_Start", (self.caster,))
        self.step(60)
        self.assert_closed()

    def test_fast_t2_only_grows_the_new_portal(self):
        self.step(8)
        self.assertTrue(self.vm.run("AltairT2_Start", (self.caster, 300., 400.)))
        replacement = self.current_effects()
        self.assertEqual([0, 0, 0], [fx.alpha for fx in replacement])
        self.step(50)
        self.assertEqual([0.5, 0.5, 0.5], [fade.duration for fade in self.fades])
        self.assertTrue(all(fx.destroyed for fx in self.effects))
        self.assertTrue(all(fx.alpha == 255 and not fx.retiring for fx in replacement))
        self.assertAlmostEqual(self.vm.g["AltairT_PortalEffScale"], replacement[0].scale)

    def test_death_cancels_growth_before_fading(self):
        self.step(8)
        self.caster.life = 0
        self.vm.run("Altair_Death", (self.caster,))
        self.step(60)
        self.assert_closed()

    def test_natural_close_preserves_full_growth_and_normal_fade(self):
        self.step(50)
        self.assertEqual([255, 255, 255], [fx.alpha for fx in self.effects])
        self.assertAlmostEqual(self.vm.g["AltairT_PortalEffScale"], self.effects[0].scale)
        self.assertEqual(0.0, self.portal.portalGrowDuration)
        self.assertEqual([], self.fades)
        member = self.vm.unit(x=1500., y=1600.)
        self.portal.members.append(member)
        self.portal.memberCount = 1
        self.step(480)
        self.assert_closed()
        self.assertEqual((230., 200.), (member.x, member.y))
