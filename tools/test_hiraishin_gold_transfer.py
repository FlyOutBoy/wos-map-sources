"""Exercise native Hiraishin charge reconciliation and synced gold debt settlement."""
from collections import defaultdict
from pathlib import Path
from types import SimpleNamespace
import re
import unittest

from test_crocodile import JassState

ROOT = Path(__file__).resolve().parents[1]


def source(path):
    return (ROOT / 'triggers' / path).read_text(encoding='utf-8-sig')


def functions(text, names):
    return '\n'.join(
        re.search(r'(?m)^\s*(?:private )?function ' + name + r' takes .*?endfunction', text, re.S)[0]
        for name in names
    )


class HiraishinCast(unittest.TestCase):
    def test_base_and_evolved_blink_use_the_same_mark_and_ally_rule(self):
        cast = source('Systems/CastAItems.j')
        start = 'if id == Hiraishin_ID or id == HiraishinEvolved_Abi_ID then'
        branch = start + cast.split(start, 1)[1].split('/*', 1)[0]
        vm = JassState(
            'function Blink takes unit c, unit td, integer id returns nothing\n'
            'local boolean hiraishinEnemy\nlocal boolean hiraishinQuick\nlocal real cd\n'
            + branch + 'endfunction'
        )
        caster = vm.unit(owner=0)
        cooldowns = []
        recharges = []
        noop = lambda *args: None
        vm.g.update(
            Hiraishin_ID='A076', HiraishinEvolved_Abi_ID='A17A', HiraishinEvolved_ID='I07B',
            HiraishinEvolved_Recharge=12, Hiraishin_AllyCooldown=10, Hiraishin_DamageBase=100, Hiraishin_Damage=1.25,
            SacredGearBooster_Proc=False, SacredGearBooster_ItemCDReduce=4,
            CD_Start=lambda c, delay, id, cd: cooldowns.append(cd),
            HiraishinEvolved_Spend=lambda c, time: recharges.append(time) or True,
            BuffUnit01=lambda c, td, id, order, level: vm.add_ability(td, 'B02R'),
            BlzGetUnitAbilityCooldown=lambda *args: 15, Bambietta_ID='other',
            BlinkEff=noop, MakeSound=noop, EffectSpawn=noop, DestroyEffect=noop,
            PosUnit=noop, GAngle=lambda *args: 0.0, GetMainStatValue=lambda *args: 100,
            dmgatk=noop, DamageSource=noop, SetMpCurrent=noop,
            SetUnitX=noop, SetUnitY=noop, IssueTargetOrder=noop,
        )
        for ability in ('A076', 'A17A'):
            ally = vm.unit(owner=0)
            enemy = vm.unit(owner=1)
            for target in (enemy, enemy, ally):
                vm.run('Blink', (caster, target, ability))
        self.assertEqual([7.5, 10], cooldowns)  # marked enemy 50%, ally 10 sec
        self.assertEqual([12, 6, 10], recharges)


class HiraishinCharges(unittest.TestCase):
    def setUp(self):
        text = re.search(r'private struct HiraishinCharges\b.*?endstruct', source('Items/Items.j'), re.S)[0]
        self.vm = JassState(text.replace('call deallocate()', 'call this.deallocate()'))
        self.state = self.vm.structs['HiraishinCharges'].statics
        self.state.update(active=[None] * 10, count=0, key='charge')
        self.holder = self.vm.unit()
        self.item = SimpleNamespace(type='I07B', charges=2)
        self.holder.inventory = self.item
        self.vm.g.update(
            hs={}, HiraishinEvolved_ID='I07B', HiraishinEvolved_Abi_ID='A17A', HiraishinEvolved_Charges=2,
            ItemsTick05_On=lambda _: None, ItemsTick05_Off=lambda _: None,
            RemoveSavedInteger=lambda table, handle, key: table.pop((handle, key), None),
            UnitHasItem=lambda unit, item: unit.inventory is item,
            GetItemTypeId=lambda item: item.type,
            GetItemCharges=lambda item: item.charges,
            SetItemCharges=lambda item, count: setattr(item, 'charges', count),
        )

    def spend(self, recharge, engine_spent_charge=False):
        self.assertTrue(self.vm.run('Spend', (self.holder, self.item, recharge)))
        self.holder.cooldown = .5
        if engine_spent_charge:
            self.item.charges -= 1
        self.ticks(1)

    def ticks(self, count):
        for _ in range(count):
            self.holder.cooldown = max(0, self.holder.cooldown - .05)
            self.vm.run('Tick')

    def test_marked_charge_returns_first_and_opens_empty_button(self):
        self.spend(12, engine_spent_charge=True)
        self.assertEqual(1, self.item.charges)
        self.spend(6)
        self.assertEqual(0, self.item.charges)
        self.assertAlmostEqual(5.95, self.holder.cooldown)
        self.assertFalse(self.vm.run('Spend', (self.holder, self.item, 6)))
        self.ticks(119)
        self.assertEqual(1, self.item.charges)
        self.assertEqual(0, self.holder.cooldown)
        self.ticks(119)
        self.assertEqual(2, self.item.charges)
        self.assertEqual(0, self.state['count'])

    def test_cooldown_reset_returns_only_one_charge_and_rebinds_after_pickup(self):
        self.spend(12)
        self.spend(12)
        self.holder.cooldown = 0
        self.ticks(1)
        self.assertEqual(1, self.item.charges)
        self.spend(6)
        self.holder.inventory = None
        self.ticks(40)
        self.assertEqual(0, self.item.charges)
        self.holder = self.vm.unit()
        self.holder.inventory = self.item
        self.vm.run('PickUp', (self.holder, self.item))
        self.ticks(1)
        self.assertGreater(self.holder.cooldown, 0)
        self.assertEqual(0, self.item.charges)
        self.ticks(80)
        self.assertEqual(1, self.item.charges)


class GoldTransferDebt(unittest.TestCase):
    def setUp(self):
        panel = source('WOS_Start/GoldTransfer.j')
        ledger = source('Systems/Systems1.j')
        self.vm = JassState(
            functions(panel, ('GT_Limit', 'GT_SendLeft', 'GT_RecvLeft', 'GT_MaxTo', 'GT_Transfer')) + '\n' +
            functions(ledger, ('AddGold', 'GT_RecordDebt', 'GT_DebtTotal', 'GT_ReceivableTotal', 'GT_SettleDebts', 'GT_SettleLeavingPlayer'))
        )
        self.gold = defaultdict(lambda: 5000)
        self.vm.g.update(
            **{name: int(value) for name, value in re.findall(r'constant integer (GT_(?:EARLY|LATE)_\w+) = (\d+)', panel)},
            CurrentRound=7, END1=0,
            GT_Sent=defaultdict(int), GT_SentRound=defaultdict(int),
            GT_Recv=defaultdict(int), GT_RecvRound=defaultdict(int), GT_Debt=defaultdict(int),
            Player=lambda pid: pid, GT_Allies=lambda a, b: a != b,
            GetPlayerState=lambda player, _: self.gold[player],
            SetPlayerState=lambda player, _, gold: self.gold.__setitem__(player, gold),
            GetPlayerSlotState=lambda _: 'playing', PLAYER_SLOT_STATE_PLAYING='playing',
            PLAYER_STATE_RESOURCE_GOLD='gold', GetLocalPlayer=lambda: -1,
        )

    def test_round_limits_ramp_to_2250_then_increase_by_250(self):
        expected = [200, 350, 550, 750, 1000, 1250, 1500, 1750, 2000, 2250, 2500, 2750]
        self.assertEqual(expected, [self.vm.run('GT_Limit', (round_number,)) for round_number in range(1, 13)])
        self.vm.g['CurrentRound'] = 10
        self.vm.run('GT_Transfer', (0, 2, 3000))
        self.assertEqual(0, self.vm.run('GT_SendLeft', (0,)))
        self.assertEqual(0, self.vm.run('GT_RecvLeft', (2,)))
        self.vm.g['CurrentRound'] = 11
        self.assertEqual(2500, self.vm.run('GT_SendLeft', (0,)))
        self.assertEqual(2500, self.vm.run('GT_RecvLeft', (2,)))

    def test_round_reward_reimburses_every_lender_and_clears_debt(self):
        self.vm.run('GT_Transfer', (0, 2, 1000))
        self.vm.run('GT_Transfer', (1, 2, 1000))
        self.assertEqual([4000, 4500, 6500], [self.gold[p] for p in range(3)])
        self.assertEqual(1500, self.vm.run('GT_DebtTotal', (2,)))
        self.assertEqual(1000, self.vm.run('GT_ReceivableTotal', (0,)))
        self.assertEqual(500, self.vm.run('GT_ReceivableTotal', (1,)))
        self.vm.g['CurrentRound'] += 1
        reward = self.vm.run('GT_SettleDebts', (2, 5000))
        self.assertEqual(3500, reward)
        self.assertEqual([5000, 5000, 6500], [self.gold[p] for p in range(3)])
        self.assertEqual(0, self.vm.run('GT_DebtTotal', (2,)))
        self.assertEqual(5000, self.vm.run('GT_SettleDebts', (2, 5000)))

    def test_departing_borrower_repays_from_estate_before_distribution(self):
        self.vm.run('GT_Transfer', (0, 2, 600))
        self.vm.run('GT_Transfer', (1, 2, 500))
        self.assertEqual(900, self.vm.run('GT_SettleLeavingPlayer', (2, 2000)))
        self.assertEqual(5000, self.gold[0])
        self.assertEqual(5000, self.gold[1])
        self.assertEqual(0, self.vm.run('GT_DebtTotal', (2,)))


if __name__ == '__main__':
    unittest.main()
