"""Exercise the production Sin helpers with deterministic shield and item state."""
from pathlib import Path
import re
import unittest

from test_crocodile import JassState

ROOT = Path(__file__).resolve().parents[1]


def function(path, name):
    text = (ROOT / path).read_text(encoding="utf-8-sig")
    return re.search(r"function " + name + r" takes.*?endfunction", text, re.S)[0]


class SinShieldTests(unittest.TestCase):
    def setUp(self):
        shared = "triggers/Systems/Systems2.j"
        source = "\n".join(function(shared, name) for name in (
            "WrathSinIsActive", "SinShieldDamageFactor", "SinPiercesSurvival",
            "LustSin", "GetShieldPiercePreview",
        ))
        source += "\n" + function("triggers/Systems/Systems1.j", "MeraShield_Absorb")
        self.vm = JassState(source.replace("static if LIBRARY_AltairSpells", "if LIBRARY_AltairSpells"))
        self.c = self.vm.unit(owner=0)
        self.target = self.vm.unit(owner=1)
        self.items = set()
        self.cooldowns = []
        self.rush = []
        self.vm.g.update(
            EnvySin_Buff_ID="B089", EnvySin_ActivePierce=40.0,
            SinRush_OnShieldHit=lambda c, td, dmg: self.rush.append((c, td, dmg)),
            hs={}, SH_MERA_SHIELD=1234, SH_TOJI_Q3=789,
            Frieren_ID=123, FrierenTR_unitid=456, FrierenTF_PierceShield=0.0,
            TojiT_ShieldPierceBuff_ID="A111", LIBRARY_AltairSpells=False,
            EnvySin_ShieldDamageBonus=30.0, LustSin_MinDmg=100.0, LustSin_IgnoreAmount=50.0,
            HasCachedItem=lambda u, item: int(u == self.c and item in self.items),
            BlzGetUnitAbilityCooldownRemaining=lambda *_: 0.0,
            BlzStartUnitAbilityCooldown=lambda _, abi, cd: self.cooldowns.append((abi, cd)),
        )

    def test_finite_shield_has_no_sin_damage_bonus(self):
        key = (id(self.target), self.vm.g["SH_MERA_SHIELD"])
        self.vm.g["hs"][key] = 150.0
        self.items.add("I02D")
        result = self.vm.run("MeraShield_Absorb", (self.c, self.target, 100.0))
        self.assertEqual(0.0, result)
        self.assertEqual(50.0, self.vm.g["hs"][key])
        self.items.add("I02E")
        result = self.vm.run("MeraShield_Absorb", (self.c, self.target, 100.0))
        self.assertAlmostEqual(50.0, result)
        self.assertEqual(0.0, self.vm.g["hs"][key])
        self.assertEqual(100.0, self.vm.run("MeraShield_Absorb", (self.c, self.target, 100.0)))

        self.vm.g["hs"][key] = 150.0
        self.vm.add_ability(self.c, "B01R")
        self.assertEqual(100.0, self.vm.run("MeraShield_Absorb", (self.c, self.target, 100.0)))
        self.assertEqual(150.0, self.vm.g["hs"][key])

    def test_wrath_only_pierces_during_active_and_does_not_spend_last_sin(self):
        self.items.update({"I02D", "I02E"})
        self.assertEqual(0.0, self.vm.run("LustSin", (self.c, self.target, 300.0, 250.0)))
        self.assertEqual(0.0, self.vm.run("GetShieldPiercePreview", (self.c,)))
        self.assertFalse(self.vm.run("SinPiercesSurvival", (self.c,)))

        self.vm.add_ability(self.c, "B01R")
        self.assertTrue(self.vm.run("SinPiercesSurvival", (self.c,)))
        self.vm.add_ability(self.c, "A07O")
        self.assertEqual(250.0, self.vm.run("LustSin", (self.c, self.target, 300.0, 250.0)))
        self.assertEqual(100.0, self.vm.run("GetShieldPiercePreview", (self.c,)))
        self.assertEqual([], self.cooldowns)

    def test_envy_active_pierces_forty_percent_of_any_shield(self):
        self.items.add("I02D")
        self.vm.add_ability(self.c, "B089")
        self.assertAlmostEqual(100.0, self.vm.run("LustSin", (self.c, self.target, 300.0, 250.0)))
        self.assertAlmostEqual(40.0, self.vm.run("GetShieldPiercePreview", (self.c,)))
        key = (id(self.target), self.vm.g["SH_MERA_SHIELD"])
        self.vm.g["hs"][key] = 500.0
        # 40 passes the shield, the other 60 is absorbed.
        self.assertAlmostEqual(40.0, self.vm.run("MeraShield_Absorb", (self.c, self.target, 100.0)))
        self.assertAlmostEqual(500.0 - 60.0, self.vm.g["hs"][key])
        self.assertEqual([(self.c, self.target, 100.0)], self.rush)
