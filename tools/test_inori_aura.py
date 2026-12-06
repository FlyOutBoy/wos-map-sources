"""Exercise current Inori aura, penetration, song buffs and form attachments."""
from collections import defaultdict
import json
from pathlib import Path
import re
import unittest

from test_crocodile import JassState


ROOT = Path(__file__).resolve().parents[1]
HERO = (ROOT / 'triggers/Heroes/Inori.j').read_text(encoding='utf-8-sig')
SYSTEM = (ROOT / 'triggers/Systems/Systems1.j').read_text(encoding='utf-8-sig')
TOOLTIPS = (ROOT / 'triggers/WOS_Start/UniversalTooltips.j').read_text(encoding='utf-8-sig')


def functions(text, *names):
    return '\n'.join(re.search(rf'(?m)^\s*(?:private |public )?function {name} takes.*?endfunction', text, re.S)[0]
                     for name in names)


class InoriAura(unittest.TestCase):
    def setUp(self):
        source = functions(SYSTEM, 'Inori_GetResistancePenetration', 'Inori_ApplyResistancePenetration', 'InoriE_AuraResistance',
                           'InoriE_ApplyAuraResistance', 'InoriE_UpdateAura')
        source += '\n' + functions(HERO, 'InoriForm_SetHandEffects')
        for name in ('ApplyDebuffImmunity', 'ApplyRedBuffs'):
            method = re.search(rf'static method {name} takes(.*?)endmethod', HERO, re.S)[1]
            source += f'\nfunction {name} takes{method.replace("thistype.", "")}endfunction'
        self.vm = JassState(source)
        self.g = self.vm.g
        for name, rawcode in re.findall(r"\binteger (Inori\w+) = '([^']+)'", HERO):
            self.g[name] = rawcode
        for name, value in re.findall(r'\breal (Inori\w+) = ([0-9.]+)', HERO):
            self.g[name] = float(value)
        self.available = {}
        self.disabled = {}
        self.g.update(hs={}, SH_INORI_E_ACTIVE='offensive', SH_INORI_AURA_MODE_T='t2',
                      SH_INORI_AURA_DISABLED='aura disabled', GetPlayerId=lambda p: p,
                      HaveSavedBoolean=lambda h, k, c: (k, c) in h,
                      SetPlayerAbilityAvailable=lambda p, a, v: self.available.update({(p, a): v}),
                      BlzUnitDisableAbility=lambda u, a, d, h: self.disabled.update({(id(u), a): (d, h)}),
                      SetUnitAbilityLevel=lambda u, a, v: u.abilities[a].update(level=v))
        self.inori = self.vm.unit(owner=0)
        self.inori.type = self.g['Inori_ID']
        self.target = self.vm.unit(owner=1, x=2500)
        self.e = self.g['InoriE_ID']
        self.aura = self.g['InoriEAlt2_ID']
        self.vm.add_ability(self.inori, self.e)
        self.vm.add_ability(self.inori, self.aura)

    def form(self, offensive, t2=False):
        self.g['hs'][id(self.inori), 'offensive'] = int(offensive)
        self.g['hs'][id(self.inori), 't2'] = int(t2)

    def penetration(self, source):
        return self.vm.run('Inori_GetResistancePenetration', (source,))

    def damage(self, source, amount, target=None):
        return self.vm.run('Inori_ApplyResistancePenetration', (source, target or self.target, amount, 100.0))

    def test_support_aura_is_visible_only_in_support_form_and_has_no_redundant_writes(self):
        for offensive, t2, visible in ((False, False, True), (True, False, False), (True, True, False),
                                        (True, False, False), (False, False, True)):
            self.form(offensive, t2)
            self.vm.run('InoriE_UpdateAura', (self.inori,))
            self.assertEqual(visible, self.available[self.inori.owner, self.aura])
        self.assertEqual((False, False), self.disabled[id(self.inori), self.aura])
        self.available.clear()
        self.disabled.clear()
        self.vm.run('InoriE_UpdateAura', (self.inori,))
        self.assertFalse(self.available)
        self.assertFalse(self.disabled)

    def test_support_aura_resistance_preserves_both_damage_families_and_attacks(self):
        for rank in range(1, 7):
            self.target.abilities.clear()
            name = 'InoriE_Aura_ID' if rank == 5 else f'InoriE_AuraRank{rank}_ID'
            self.vm.add_ability(self.target, self.g[name])
            for damage_type in (0, 1, 2):
                result = self.vm.run('InoriE_ApplyAuraResistance', (self.target, 100.0, damage_type))
                self.assertAlmostEqual(100 - 2 * min(rank, 5), result)
            self.assertEqual(100, self.vm.run('InoriE_ApplyAuraResistance', (self.target, 100.0, 3)))

    def test_offensive_penetration_uses_the_rank_and_caps_at_base_damage(self):
        self.assertEqual(0, self.penetration(self.inori))
        self.assertEqual(50, self.damage(self.inori, 50))
        self.form(True)
        for rank in range(1, 6):
            self.inori.abilities[self.e]['level'] = rank
            self.assertAlmostEqual(2 * rank, self.penetration(self.inori))
            self.assertAlmostEqual(50 + 2 * rank, self.damage(self.inori, 50))
        self.assertEqual(100, self.damage(self.inori, 98))
        self.assertEqual(110, self.damage(self.inori, 110))
        self.vm.remove_ability(self.inori, self.e)
        self.assertEqual(50, self.damage(self.inori, 50))

    def test_t2_uses_twenty_points_and_never_changes_damage_from_allies_or_hud(self):
        self.form(True, t2=True)
        for source_type in ('Inori_ID', 'Inori2_ID'):
            self.inori.type = self.g[source_type]
            self.assertEqual(20, self.penetration(self.inori))
            self.assertEqual(70, self.damage(self.inori, 50))
        self.assertEqual(50, self.damage(self.vm.unit(owner=0), 50))
        self.assertEqual(50, self.damage(self.inori, 50, self.vm.unit(owner=0)))
        self.assertEqual(50, self.damage(None, 50))
        self.inori.illusion = True
        self.assertEqual(50, self.damage(self.inori, 50))
        self.assertFalse(self.target.abilities)

    def test_shared_damage_path_applies_penetration_once_to_attacks_physical_and_magic(self):
        damage = functions(SYSTEM, 'DamageBlock')
        hook = re.search(r'if typedmg >= 0 and typedmg <= 2 then\n.*?Inori_ApplyResistancePenetration.*?endif',
                         damage, re.S)[0]
        self.assertEqual(1, damage.count('Inori_ApplyResistancePenetration('))
        self.assertGreater(damage.index(hook), damage.rindex('set value = dmg / dmgbase'))
        self.assertLess(damage.index(hook), damage.index('set dmg = ApplyGearSystemFullShields'))
        self.assertNotIn("B062", damage)
        self.assertIn("UnitAddAbility(c, InoriT2_Aura_ID)", functions(SYSTEM, "InoriForm_Sync"))

    def test_red_song_pulse_checks_range_and_grants_both_buffs_for_eligible_allies(self):
        self.inori.x = 500
        inside = self.vm.unit(x=1249, owner=0)
        self.vm.unit(x=1251, owner=0)
        self.vm.unit(x=900, owner=1)
        self.vm.unit(x=100, owner=0).life = 0
        self.vm.unit(x=90, owner=0).structure = True
        casts, damage_buffs = [], []
        self.g.update(
            NoDecor_Cond=None, UNIT_TYPE_DEAD='dead', UNIT_TYPE_STRUCTURE='structure', InoriR_RedCleanse='red-flash',
            IsUnitAlly=lambda u, owner: u.owner == owner,
            IsUnitType=lambda u, category: getattr(u, category, False),
            AddSpecialEffectTarget=self.vm.effect, gg_rct_Caster=None,
            CreateUnit=lambda owner, rawcode, x, y, facing: self.vm.unit(x=x, y=y, owner=owner),
            GetRectCenterX=lambda _: 4000, GetRectCenterY=lambda _: 4000,
            ABILITY_RLF_DURATION_HERO='hero', ABILITY_RLF_DURATION_NORMAL='normal',
            IssueTargetOrder=lambda dummy, order, target: casts.append((dummy, order, target)),
            MyRemoveUnit=lambda *_: None, BuffUnit01=lambda c, u, *args: damage_buffs.append(u))
        self.vm.run('ApplyRedBuffs', (self.inori, 0, 0, 1250))
        self.assertEqual({id(self.inori), id(inside)}, {id(u) for u in damage_buffs})
        self.assertEqual({id(self.inori), id(inside)}, {id(u) for _, _, u in casts})
        self.assertEqual(['innerfire', 'innerfire'], [order for _, order, _ in casts])
        for dummy, _, _ in casts:
            ability = dummy.abilities['A06F']
            self.assertEqual((1.5, 1.5), (ability['hero'], ability['normal']))
        self.assertNotIn('SH_INORI_R_CLEAR', HERO)

    def test_hand_effects_replace_existing_handles_and_use_the_offensive_state_after_t2(self):
        hand_left, hand_right = defaultdict(lambda: None), defaultdict(lambda: None)
        self.g.update(InoriForm_HandL=hand_left, InoriForm_HandR=hand_right,
                      AddSpecialEffectTarget=self.vm.effect)
        self.vm.run('InoriForm_SetHandEffects', (self.inori, True))
        before = hand_left[0], hand_right[0]
        self.assertEqual(2, len(self.vm.effects))
        self.vm.run('InoriForm_SetHandEffects', (self.inori, True))
        self.assertEqual(2, len(self.vm.effects))
        self.assertNotIn(id(before[0]), self.vm.effects)
        self.assertNotIn(id(before[1]), self.vm.effects)
        self.vm.run('InoriForm_SetHandEffects', (self.inori, False))
        self.assertFalse(self.vm.effects)
        self.assertRegex(HERO, r'BlzSetUnitSkin\(c, Inori_ID\)\s+call InoriForm_SetHandEffects'
                               r'\(c, LoadInteger\(hs, GetHandleId\(c\), SH_INORI_E_ACTIVE\) == 1\)')

    def test_tooltips_show_support_healing_red_song_immunity_and_personal_penetration(self):
        tips = json.loads((ROOT / 'object-data/abilities.json').read_text(encoding='utf-8-sig'))
        for rank in range(1, 6):
            field = f'extended_tooltip level {rank}'
            self.assertIn(f'Allies gain {2 * rank}%', tips['A061'][field])
            self.assertIn(f"outgoing and incoming healing increases by {5 + 3 * (rank - 1)}%", tips['A061'][field])
            self.assertIn('immunity to debuffs for 1.5 sec', tips['A062'][field])
            self.assertIn(f"ignores up to {2 * rank}%", tips['A09S'][field])
        inori_e = functions(TOOLTIPS, 'WOS_UTB_Init_260_InoriE_ID')
        self.assertIn('createUtility(InoriEAlt2_ID, 6', inori_e)
        self.assertIn('outgoing and incoming healing', inori_e)
        self.assertIn('InoriE_HealAmpBase', inori_e)
        self.assertIn('InoriE_HealAmpStep', inori_e)
        hero_data = functions(TOOLTIPS, 'WOS_UTB_Init_272_Inori_ID')
        self.assertIn('InoriEAlt2_ID', hero_data)
        self.assertNotIn('Casting abilities clears debuffs', TOOLTIPS)
        self.assertNotIn('1.45 sec (F mode)', TOOLTIPS)
        disabled_aura = tips['A153']
        self.assertEqual(0, disabled_aura['area_of_effect level 1'])
        self.assertEqual('B062', disabled_aura['buffs level 1'])
        for code in ('A064', 'A06D'):
            self.assertIn('ignores up to 20%', tips[code]['extended_tooltip level 1'])


if __name__ == '__main__':
    unittest.main()
