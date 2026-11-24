"""Attribute benefits and local gold presentation use the current balance."""
import configparser
import json
from pathlib import Path
import re
import unittest

import test_wos_ui as ui


class StatHelp(unittest.TestCase):
    def test_attack_numbers_follow_live_weapon_and_override_native_bonus_colors(self):
        vm = ui.load_source('WOSUI.j')
        weapon = {'type': 6}
        vm.g.update(GetUnitTypeId=lambda _: 1, UNIT_WEAPON_IF_ATTACK_ATTACK_TYPE='type',
            BlzGetUnitWeaponIntegerField=lambda *_: weapon['type'], StringLength=len,
            SubString=lambda text, start, end: text[start:end])
        for native_type, color in ((6, '|cffff8a73'), (4, '|cff7caefa'), (6, '|cffff8a73')):
            weapon['type'] = native_type
            for raw, plain in (('133 - 143 |cff00ff00+195|r', '133 - 143 +195'),
                               ('|cffffffff100|r |cffff0000-25|r', '100 -25')):
                self.assertEqual(color + plain + '|r', vm.run('WUI_AttackDamageText', ('hero', raw)))
        self.assertEqual('|cffff8a7320|r', vm.run('WUI_AttackDamageText', (None, '20')))
        hud = (ui.ROOT / 'triggers/WOS_Start/DefaultArmorChangeStable_Copy.j').read_text(encoding='utf-8-sig')
        pick = (ui.ROOT / 'triggers/WOS_Start/WoS_Pick_Init.j').read_text(encoding='utf-8-sig')
        self.assertNotIn('WOSAttackDamageType', hud)
        self.assertIn('WUI_AttackDamageText(selected, damage)', hud)
        self.assertIn('WUI_AttackDamageText(d, I2S(BlzGetUnitWeaponIntegerField', pick)
        self.assertIn('WUI_AttackDamageText(null, I2S(WOS_PickStat(statId, 8)))', pick)

    def test_inori_attack_interval_uses_the_live_form_and_real_speed_passives(self):
        systems = (ui.ROOT / 'triggers/Systems/Systems1.j').read_text(encoding='utf-8-sig')
        inori = (ui.ROOT / 'triggers/Heroes/Inori.j').read_text(encoding='utf-8-sig')
        speed = re.search(r'function IsAttackSpeedAbility takes.*?function GetAS takes.*?endfunction',
                          systems, re.S)[0]
        speed = re.sub(r'/\*.*?\*/', ' ', speed, flags=re.S)
        form = re.search(r'function InoriAttackArt takes.*?endfunction', inori, re.S)[0]
        vm = ui.JassState(speed + '\n' + form)
        abilities = ['A05Z', 'A06N', 'A0BY']
        bonuses = {'A165': .35, 'A199': .20, 'A19Q': .40}
        state = {'crystal': False, 'base': 0.0}

        def attack_cooldown(_, weapon):
            self.assertEqual(0, weapon)
            return state['base']

        def set_attack_cooldown(_, cooldown, weapon):
            self.assertEqual(0, weapon)
            state['base'] = cooldown

        vm.g.update(
            agi_as=self.vm.g['agi_as'], RMaxBJ=max, RMinBJ=min,
            GetHeroAgi=lambda _, bonuses: 107, InoriCrystalMode=lambda _: state['crystal'],
            BlzSetUnitAttackCooldown=set_attack_cooldown,
            BlzGetUnitAttackCooldown=attack_cooldown,
            BlzGetUnitAbilityByIndex=lambda _, i: abilities[i] if i < len(abilities) else None,
            BlzGetAbilityId=lambda key: key,
            BlzGetAbilityRealLevelField=lambda key, field, level: bonuses[key],
            ABILITY_RLF_ATTACK_SPEED_INCREASE_ISX1='Isx1', SamehadaEvolved_AS_ID='A19Q', SinRush_AS_ID='A1A3',
            UNIT_WEAPON_SF_ATTACK_PROJECTILE_ART='art', InoriAtk_Bullet='bullet',
            BlzSetUnitWeaponStringField=lambda *_: None,
        )
        for crystal, base in ((False, 2.0), (True, 1.8), (False, 2.0)):
            for item_abilities, bonus in (([], 0.0), (['A165', 'A199'], .55), (['A19Q'], .40)):
                abilities[3:] = item_abilities
                state['crystal'] = crystal
                vm.run('InoriAttackArt', ('inori',))
                self.assertEqual(base, attack_cooldown('inori', 0))
                self.assertAlmostEqual(base / (1.749 + bonus), vm.run('GetAS', ('inori',)))

    def setUp(self):
        self.vm = ui.load_source('DefaultArmorChangeStable_Copy.j')
        systems = (ui.ROOT / 'triggers/Systems/Systems1.j').read_text(encoding='utf-8-sig')
        for name in ('str_hpregen', 'int_mpregen', 'agi_as', 'ARMOR_EFFECTIVENESS_PERCENT', 'WOS_ARMOR_PER_AGI', 'WOS_PHYS_RES_PER_AGI', 'WOS_MAG_RES_PER_INT'):
            self.vm.g[name] = float(re.search(r'\breal ' + name + r' = ([0-9.]+)', systems)[1])
        self.armor = 20.0
        self.vm.g.update(GetHeroStr=lambda _, bonus: 75 if bonus else 50,
                         GetHeroAgi=lambda _, bonus: 100 if bonus else 60,
                         GetHeroInt=lambda _, bonus: 30 if bonus else 20,
                         BlzGetUnitArmor=lambda _: self.armor, RMaxBJ=max, I2S=str,
                         R2SW=lambda value, _, decimals: f'{value:.{decimals}f}')

    def test_strength_and_intelligence_show_live_regen_coefficients(self):
        self.vm.g.update(str_hpregen=.35, int_mpregen=.45)
        strength = self.vm.run('UNITSTAT_AttributeHelp', ('hero', 3))
        intelligence = self.vm.run('UNITSTAT_AttributeHelp', ('hero', 5))
        for expected in ('Total: 75', 'Base (level): 50', 'Bonus (items/effects): 25',
                         'Per 1 Strength:', 'HP: +35', 'HP regen: +0.35/s'):
            self.assertIn(expected, strength)
        for expected in ('Per 1 Intelligence:', 'Mana: +10', 'Mana regen: +0.45/s'):
            self.assertIn(expected, intelligence)

    def test_agility_resistance_has_diminishing_returns_and_clamps_negative_armor(self):
        self.vm.g['agi_as'] = .009
        text = self.vm.run('UNITSTAT_AttributeHelp', ('hero', 4))
        self.assertIn('Attack speed: +0.90%', text)
        self.assertIn('Move speed: +0.60', text)
        self.assertIn('Armor: +0.10', text)
        gain = self.vm.run('UNITSTAT_ArmorResistancePerAgi', ('hero',))
        before = 20 * 1.05
        after = (20 + self.vm.g['WOS_PHYS_RES_PER_AGI']) * 1.05  # Agility counts x1.2 for physical resistance
        self.assertAlmostEqual(100 * (after / (100 + after) - before / (100 + before)), gain)
        self.armor = 100
        self.assertLess(self.vm.run('UNITSTAT_ArmorResistancePerAgi', ('hero',)), gain)
        self.armor = -.2
        self.assertEqual(0, self.vm.run('UNITSTAT_ArmorResistancePerAgi', ('hero',)))
        self.armor = -.05
        self.assertGreater(self.vm.run('UNITSTAT_ArmorResistancePerAgi', ('hero',)), 0)
        self.vm.g['ARMOR_EFFECTIVENESS_PERCENT'] = -10
        self.assertEqual(0, self.vm.run('UNITSTAT_ArmorResistancePerAgi', ('hero',)))

    def test_inline_gold_and_tooltip_follow_local_lumber_changes(self):
        amounts = {'gold': 999999, 'lumber': 3210}
        debt = {'due': 0, 'incoming': 0}
        text = {}
        def resource(player, kind):
            self.assertEqual(1, player)
            return amounts[kind]
        self.vm.g.update(Player=lambda pid: pid, GetPlayerState=resource,
                         PLAYER_STATE_RESOURCE_GOLD='gold', PLAYER_STATE_RESOURCE_LUMBER='lumber',
                         GT_DebtTotal=lambda _: debt['due'], GT_ReceivableTotal=lambda _: debt['incoming'],
                         UNITSTAT_Gold='gold-number', WUI_SetText=lambda f, t: text.update({f: t}))
        for income in (3210, 9876, 0):
            amounts['lumber'] = income
            self.vm.run('UNITSTAT_UpdateGold', (1,))
            self.assertEqual(f'|cffd5b876999999|r |cff00ff00+{income}|r', text['gold-number'])
            self.assertIn(f'Next round reward: |cff00ff00+{income}|r', self.vm.g['UNITSTAT_Help'][7])
        amounts['lumber'] = 2500
        debt.update(due=350, incoming=100)
        self.vm.run('UNITSTAT_UpdateGold', (1,))
        self.assertEqual('|cffd5b876999999|r |cff00ff00+2250|r', text['gold-number'])
        self.assertIn('Debt repayment: |cffff7777-350|r', self.vm.g['UNITSTAT_Help'][7])
        self.assertIn('Loans returned: |cff00ff00+100|r', self.vm.g['UNITSTAT_Help'][7])

    def test_display_constants_match_configured_main_gameplay_constants(self):
        config = ui.ROOT / '.vscode/wos-build.json'
        if not config.exists():
            self.skipTest('Local MAIN config is unavailable')
        map_path = Path(json.loads(config.read_text(encoding='utf-8-sig'))['mainMap'])
        if not map_path.is_absolute():
            map_path = ui.ROOT / map_path
        misc_path = map_path / 'war3mapMisc.txt'
        if not misc_path.exists():
            self.skipTest('Unpacked MAIN gameplay constants are unavailable')
        misc = configparser.ConfigParser()
        misc.read(misc_path, encoding='utf-8-sig')
        for global_name, misc_name in (('UNITSTAT_HP_PER_STR', 'StrHitPointBonus'),
                                       ('UNITSTAT_MP_PER_INT', 'IntManaBonus'),
                                       ('UNITSTAT_MS_PER_AGI', 'AgiMoveBonus'),
                                       ('WOS_ARMOR_PER_AGI', 'AgiDefenseBonus')):
            self.assertEqual(misc.getfloat('Misc', misc_name), self.vm.g[global_name], misc_name)


if __name__ == '__main__':
    unittest.main()
