"""22.11 defensive set limit (shop + pickup) and straight-percent item physical resistance."""
from pathlib import Path
import re
import unittest

from test_crocodile import JassState

ROOT = Path(__file__).resolve().parents[1]
SET = ['I020', 'I00L', 'I00X', 'I00B', 'I013', 'I02N']


def function(path, name):
    text = (ROOT / path).read_text(encoding="utf-8-sig")
    return re.search(r"function " + name + r" takes.*?endfunction", text, re.S)[0]


class DefensiveSetTests(unittest.TestCase):
    def setUp(self):
        source = "\n".join([
            function("triggers/WOS_Start/WoS_Shop_Init.j", "ShopIsDefensiveSetItem"),
            function("triggers/WOS_Start/WoS_Shop_Init.j", "ShopDefensiveSetBlocked"),
            function("triggers/Systems/ItemEnter.j", "ItemEnter_SellDefensiveSetExtra"),
            function("triggers/Systems/Systems1.j", "GetItemPhysResPoints"),
        ])
        self.vm = JassState(source)
        self.hero = self.vm.unit(owner=0)
        self.inventory = [None] * 6
        self.sold = []
        items = (ROOT / "triggers/Items/Items.j").read_text(encoding="utf-8-sig")
        self.vm.g.update(
            **{name: float(value) for name, value in
               re.findall(r"real (BlueEmperor_PhysRes|Susanoo_PhysRes) = ([\d.]+)", items)},
            SHOP_DEFENSIVE_SET_MAX=2,
            UnitItemInSlot=lambda _, slot: self.inventory[slot],
            GetItemTypeId=lambda item: item or 0,
            DisplayTimedTextToPlayer=lambda *_: None,
            AutoSellConflictingItem=lambda _, item: self.sold.append(item),
        )

    def test_shop_blocks_the_third_set_item_only(self):
        self.inventory[:2] = [SET[0], SET[1]]
        self.assertTrue(self.vm.run("ShopDefensiveSetBlocked", (self.hero, SET[2])))
        self.assertFalse(self.vm.run("ShopDefensiveSetBlocked", (self.hero, "I00I")))
        self.inventory[1] = None
        self.assertFalse(self.vm.run("ShopDefensiveSetBlocked", (self.hero, SET[2])))

    def test_pickup_over_the_limit_sells_the_picked_item(self):
        self.inventory[:3] = [SET[3], SET[4], SET[5]]
        self.vm.run("ItemEnter_SellDefensiveSetExtra", (self.hero, SET[5]))
        self.assertEqual([SET[5]], self.sold)
        self.inventory[2] = "I00I"
        self.vm.run("ItemEnter_SellDefensiveSetExtra", (self.hero, SET[4]))
        self.assertEqual([SET[5]], self.sold)

    def test_item_physical_resistance_points(self):
        self.inventory[:3] = ["I00X", "I02N", "I045"]
        self.assertEqual(37.0, self.vm.run("GetItemPhysResPoints", (self.hero,)))


if __name__ == "__main__":
    unittest.main()
