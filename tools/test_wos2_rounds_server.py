"""Reference RoundLog server (wos2_rounds_server.py) on files written by the real RoundLog JASS."""
from pathlib import Path
import re
import tempfile
import unittest

import test_roundlog as t
import wos2_rounds_decode as decoder
import wos2_rounds_server as server


def match_files():
    game = t.RoundLogGame()
    game.vm.g['ss_BotMatchId'] = '99999999-88888888-77777777-66666666'
    for n, (a, b) in enumerate([(1, 0), (1, 1), (2, 1)], start=1):
        game.fill_round(scale=n)
        game.capture(n, a, b, n == 3)
        game.run_timer()
    return {path.split('\\')[-1]: text for path, text in game.files.items()}


class ServerStoreTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.files = match_files()
        solo = t.RoundLogGame(humans=1, heroes=1)
        solo.fill_round()
        solo.capture(1, 1, 0)
        solo.run_timer()
        cls.solo = solo.files['save\\WOS2_rounds_solo_r01.txt']

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.store = server.Store(self.tmp.name, decoder.read_keys())

    def tearDown(self):
        self.store.db.close()
        self.tmp.cleanup()

    def test_stores_dedups_and_serves_progression(self):
        names = sorted(self.files)
        results = [self.store.store_file(name, self.files[name], 'c1') for name in names]
        self.assertEqual(['stored'] * 3, [r['status'] for r in results])
        again = self.store.store_file(names[1], self.files[names[1]], 'c2')
        self.assertEqual('duplicate', again['status'])
        match = self.store.match(t.MATCH)
        self.assertEqual(30, len(match['rows']))
        self.assertEqual(3, len(match['files']))
        rows = self.store.player('Gamer_0', 50)['rows']
        self.assertEqual([1, 2, 3], [row[1] for row in rows])
        dealt = {row[1]: row[server.COLUMNS.index('dealt_sources')] for row in rows}
        self.assertIn('A02C:2100', dealt[3])
        self.assertTrue(Path(self.tmp.name, 'raw', f'{t.MATCH}_r01.txt').exists())

    def test_rejects_forgery_and_skips_test_files(self):
        text = self.files[f'WOS2_rounds_{t.MATCH}_r02.txt']
        line = next(l for l in text.splitlines() if '"D|s=4|' in l)
        cipher = re.search(r'\|c=([^|]+)\|', line)[1]
        forged = text.replace(cipher, ('1' if cipher[0] != '1' else '2') + cipher[1:])
        self.assertEqual('rejected', self.store.store_file('x.txt', forged, 'c1')['status'])
        self.assertEqual('skipped_test', self.store.store_file('solo.txt', self.solo, 'c1')['status'])
        self.assertEqual([], self.store.match(t.MATCH)['rows'])

    def test_rate_limit_per_client(self):
        self.assertEqual(0, self.store.rate_limited('a'))
        self.assertGreater(self.store.rate_limited('a'), 0)
        self.assertEqual(0, self.store.rate_limited('b'))


if __name__ == '__main__':
    unittest.main()
