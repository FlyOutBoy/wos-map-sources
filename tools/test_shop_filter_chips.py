"""03.12 shop filter chips: sections per tab, Support tab, Actives toggle, row layout.

Runs the real JASS (ShopCatalogue_Define -> SortAllShopPagesByPrice -> ShopBuildViews)
with object-data prices and checks every tab / chip view.
"""
from collections import defaultdict
from pathlib import Path
import json
import re
import unittest

from test_crocodile import JassState

ROOT = Path(__file__).resolve().parents[1]
SHOP = ROOT / 'triggers' / 'WOS_Start' / 'WoS_Shop_Init.j'
NAMES = ('ShopCat', 'ShopSec', 'ShopItemHasActive', 'ShopCatalogue_Define', 'ShopGetStaticPageItem',
         'ShopSetPageItem', 'ShopGetPageItem', 'SortShopPageByPrice', 'SortAllShopPagesByPrice',
         'ShopSecBit', 'ShopMaskHas', 'ShopPlayerFiltered', 'ShopEnsurePlayerView', 'ShopGetPlayerPageItem',
         'ShopGetSectionPageCount', 'ShopGetPlayerSectionPageCount', 'ShopChooseChip')


def functions(text, names):
    return '\n'.join(re.search(r'(?m)^\s*function ' + n + r' takes[^\n]*\n[\s\S]*?^\s*endfunction', text)[0]
                     for n in names)


def rawcode(value):
    return value  # the VM keeps 'Ixxx' literals as strings


def build():
    text = SHOP.read_text(encoding='utf-8')
    # The VM evaluates one line per statement: join the /* */ continuation of ShopItemHasActive.
    source = re.sub(r' or /\*\s*\n\s*\*/ ', ' or ', functions(text, NAMES))
    vm = JassState(source)
    consts = {}
    for name, value in re.findall(r'constant (?:integer|real) (\w+)\s*=\s*([0-9.]+)', text):
        consts[name] = float(value) if '.' in value else int(value)
    ids = {}
    for path in (ROOT / 'triggers').rglob('*.j'):
        for name, value in re.findall(r"integer\s+(\w+_ID)\s*=\s*'(\w{4})'", path.read_text(encoding='utf-8', errors='replace')):
            ids.setdefault(name, rawcode(value))
    items = json.loads((ROOT / 'object-data' / 'items.json').read_text(encoding='utf-8'))
    price = {rawcode(k): int(v.get('gold_cost', 0) or 0) for k, v in items.items() if len(k) == 4}
    names = {rawcode(k): v.get('name', k) for k, v in items.items() if len(k) == 4}
    g = vm.g
    g.update(consts)
    g.update(ids)
    for array in ('ItemsPage%d_ID' % i for i in range(9)):
        g[array] = defaultdict(int)
    for array in ('ShopCatCount', 'ShopCatSec', 'ShopSecCount', 'ShopSlotSec', 'ShopViewItems', 'ShopViewCount',
                  'ShopChipSel', 'ShopViewKey', 'ShopSectionPage', 'ShopStaticLen', 'ItemsFrameCurrentPage_ID',
                  'ids', 'groupOf', 'secOf'):
        g[array] = defaultdict(int)
    g['ShopSecName'] = defaultdict(str)
    g['ShopActiveOnly'] = defaultdict(bool)
    g['ShopVipOpen'] = defaultdict(bool)
    g['ShopSearchActive'] = defaultdict(bool)
    # int(): the VM divides integers as floats (mask / bit must truncate like JASS).
    g.update(GetItemValue=lambda i: price.get(i, 0), ModuloInteger=lambda a, b: int(a) % b,
             IMinBJ=min, IMaxBJ=max,
             GetPlayerId=lambda p: p, ReloadItemPage=lambda *_: None, ShopUpdateCatalogueNavigation=lambda *_: None)
    vm.run('ShopCatalogue_Define')
    vm.run('SortAllShopPagesByPrice')
    return vm, names


class FilterChips(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.vm, cls.names = build()
        cls.g = cls.vm.g

    def page(self, tab, *chips, active=False, pid=0):
        g = self.g
        g['ShopChipSel'][pid * g['SHOP_SECTION_STRIDE'] + tab] = sum(2 ** c for c in chips if c)
        g['ShopActiveOnly'][pid] = active
        pages = int(self.vm.run('ShopGetPlayerSectionPageCount', (pid, tab)))
        cells = []
        for number in range(pages):
            g['ShopSectionPage'][pid * g['SHOP_SECTION_STRIDE'] + tab] = number
            cells += [self.vm.run('ShopGetPlayerPageItem', (tab, pid, s)) for s in range(35)]
        g['ShopSectionPage'][pid * g['SHOP_SECTION_STRIDE'] + tab] = 0
        return pages, cells

    def named(self, cells):
        return [self.names.get(c, '?') for c in cells if c]

    def test_every_tab_has_sections_and_all_fits_or_pages(self):
        g = self.g
        for tab in range(1, g['SHOP_PAGE_LAST'] + 1):
            self.assertGreaterEqual(g['ShopSecCount'][tab], 2, tab)
            pages, cells = self.page(tab)
            static = [c for c in cells if c]
            per_chip = []
            for chip in range(1, g['ShopSecCount'][tab] + 1):
                per_chip += [c for c in self.page(tab, chip)[1] if c]
            # Every item of "All" is in exactly one section chip.
            self.assertEqual(sorted(static), sorted(per_chip), tab)
            if len(static) <= 35:
                self.assertEqual(1, pages, tab)

    def test_katana_only_in_attack_and_base_movement_row(self):
        g = self.g
        katana = rawcode('I03Z')
        self.assertNotIn(katana, self.page(g['SHOP_TAB_BASE'])[1])
        self.assertIn(katana, self.page(g['SHOP_TAB_ATTACK'])[1])
        movement = [g['ShopSecName'][g['SHOP_TAB_BASE'] * g['SHOP_CHIP_MAX'] + c] for c in range(1, 4)].index('Movement') + 1
        _, cells = self.page(g['SHOP_TAB_BASE'], movement)
        self.assertEqual(['Boots of Speed', 'Urahara Cane', 'Incursio', 'Urahara Set', 'Hiraishin'], self.named(cells[:5]))
        self.assertEqual([0, 0], cells[5:7])  # evolved blinks start the next row
        self.assertEqual({'Incursio Evolved', 'Urahara Set Evolved', 'Hiraishin Evolved'}, set(self.named(cells[7:10])))

    def test_support_tab_items(self):
        g = self.g
        _, cells = self.page(g['SHOP_TAB_SUPPORT'])
        names = set(self.named(cells))
        for name in ('Holy Grail', 'Dark Holy Grail', 'Turbo Neko', 'Turbo Neko Evolved', 'Chogurt Evolved', 'Shun Shun Rikka'):
            self.assertIn(name, names)
        universal = set(self.named(self.page(g['SHOP_TAB_UNIVERSAL'])[1]))
        self.assertNotIn('Holy Grail', universal)
        self.assertNotIn('Dark Holy Grail', universal)

    def test_actives_toggle_keeps_only_active_items(self):
        g = self.g
        for tab in range(1, g['SHOP_PAGE_LAST'] + 1):
            _, every = self.page(tab)
            _, active = self.page(tab, active=True)
            expected = [c for c in every if c and self.vm.run('ShopItemHasActive', (c,))]
            self.assertEqual(sorted(expected), sorted(c for c in active if c), tab)

    def test_chip_click_selects_and_resets_page(self):
        g = self.g
        tab = g['SHOP_TAB_UNIVERSAL']
        g['ItemsFrameCurrentPage_ID'][3] = tab
        g['ShopSectionPage'][3 * g['SHOP_SECTION_STRIDE'] + tab] = 1
        sel = 3 * g['SHOP_SECTION_STRIDE'] + tab
        self.vm.run('ShopChooseChip', (3, 2))
        self.assertEqual(4, g['ShopChipSel'][sel])
        self.assertEqual(0, g['ShopSectionPage'][sel])
        self.vm.run('ShopChooseChip', (3, 3))
        self.assertEqual(4 + 8, g['ShopChipSel'][sel])  # several ticks at once
        self.vm.run('ShopChooseChip', (3, 2))
        self.assertEqual(8, g['ShopChipSel'][sel])  # untick one
        self.vm.run('ShopChooseChip', (3, g['SHOP_CHIP_MAX']))
        self.assertTrue(g['ShopActiveOnly'][3])
        self.vm.run('ShopChooseChip', (3, 5 + 1 + 1))  # out of range: ignored
        self.assertEqual(8, g['ShopChipSel'][sel])
        self.vm.run('ShopChooseChip', (3, 0))  # All clears every tick
        self.assertEqual(0, g['ShopChipSel'][sel])
        g['ShopActiveOnly'][3] = False

    def test_multi_select_shows_union_and_untick_restores(self):
        g = self.g
        for tab in range(1, g['SHOP_PAGE_LAST'] + 1):
            count = g['ShopSecCount'][tab]
            single = {c: sorted(x for x in self.page(tab, c)[1] if x) for c in range(1, count + 1)}
            for a in range(1, count + 1):
                for b in range(a + 1, count + 1):
                    both = sorted(x for x in self.page(tab, a, b)[1] if x)
                    self.assertEqual(sorted(single[a] + single[b]), both, (tab, a, b))
                    # untick b: back to exactly the single-section view (cache key changes)
                    self.assertEqual(single[a], sorted(x for x in self.page(tab, a)[1] if x), (tab, a))
            everything = sorted(x for x in self.page(tab, *range(1, count + 1))[1] if x)
            self.assertEqual(sorted(x for x in self.page(tab)[1] if x), everything, tab)


if __name__ == '__main__':
    import sys
    if '--dump' in sys.argv:
        vm, names = build()
        g = vm.g
        for tab in range(1, g['SHOP_PAGE_LAST'] + 1):
            print('== tab', tab, [g['ShopSecName'][tab * g['SHOP_CHIP_MAX'] + c] for c in range(1, g['ShopSecCount'][tab] + 1)])
            for chip in range(0, g['ShopSecCount'][tab] + 1):
                for active in (False, True):
                    g['ShopChipSel'][tab] = chip
                    g['ShopActiveOnly'][0] = active
                    pages = int(vm.run('ShopGetPlayerSectionPageCount', (0, tab)))
                    rows = []
                    for number in range(pages):
                        g['ShopSectionPage'][tab] = number
                        cells = [vm.run('ShopGetPlayerPageItem', (tab, 0, s)) for s in range(35)]
                        for r in range(5):
                            row = cells[r * 7:r * 7 + 7]
                            if any(row):
                                rows.append(('p%d ' % number) + ' | '.join(names.get(c, '.')[:12] if c else '.' for c in row))
                    g['ShopSectionPage'][tab] = 0
                    if chip == 0 or not active:
                        print('  chip', chip, 'active' if active else '', 'pages', pages)
                        for row in rows:
                            print('    ', row)
        g['ShopChipSel'].clear()
    else:
        unittest.main()
