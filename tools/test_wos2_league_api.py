"""Bot-compatible API of tools/wos2_rounds_server.py (tools/wos2_league_api.py).

The last test replays the real match reports kept by WOS2 App and compares the answers with the
bot's own answers from the app cache (%LOCALAPPDATA%/WOS2 App); it is skipped without them.
"""
from http.server import ThreadingHTTPServer
from pathlib import Path
import json
import os
import tempfile
import threading
import unittest
import urllib.error
import urllib.request

import wos2_league_api as league
import wos2_rounds_decode as decoder
import wos2_rounds_server as server

KEYS = decoder.read_keys()
APP = Path(os.environ.get('LOCALAPPDATA', '')) / 'WOS2 App'
HEROES = {1211118134: 'Bambietta', 1211118149: 'Ainz Ooal Gown', 1211117889: 'Akainu'}


def report_records(match_id, players, t1=10, t2=4):
    """players: list of dicts (name, team, win, hero, kills, deaths, phys, magic, heal, items)."""
    lines = [f'ID|value={match_id}|format=WOS2_BOT_V2|scope=MATCH',
             f'MATCH|team1_rounds={t1}|team2_rounds={t2}|players={len(players)}|schema=2|teams_reorganized=0|train_kills=0']
    rates = {}
    for n, p in enumerate(players, 1):
        pid = n - 1
        lines.append(f"PLAYER|n={n}|pid={pid}|name={p['name']}|team={p['team']}|win={int(p['win'])}"
                     f"|hero_id={p['hero']}|hero_name={HEROES[p['hero']]}|left=0|lobby_slot={pid}"
                     f"|team_slot={pid % 5 + 1}|visual_slot={pid}")
        lines.append(f"STATS|n={n}|pid={pid}|rounds_played=14|round_wins={t1 if p['win'] else t2}"
                     f"|round_losses={t2 if p['win'] else t1}|kills={p['kills']}|deaths={p['deaths']}|train_deaths=1"
                     f"|damage_phys={p['phys']}|damage_magic={p['magic']}|damage_total={p['phys'] + p['magic']}"
                     f"|heal={p['heal']}|taken_phys=100|taken_magic=50|taken_total=150")
        slots = (p['items'] + [0] * 6)[:6]
        lines.append(f'ITEMS|n={n}|pid={pid}|' + '|'.join(f'slot{i}={v}' for i, v in enumerate(slots, 1)))
        for item in p['items']:
            rates[item] = f'Item {item}'
    for item, name in rates.items():
        lines.append(f'ITEM_RATE|item_id={item}|item_name={name}|games=1|wins=0|winrate_pct=0')
    lines.append(f'END|id={match_id}')
    return lines


def player(name, team, win, hero, kills, deaths, phys=1000, magic=500, heal=10, items=None):
    return dict(name=name, team=team, win=win, hero=hero, kills=kills, deaths=deaths, phys=phys, magic=magic,
                heal=heal, items=items or [])


def sample_matches():
    out = []
    for i in range(4):
        out.append((f'1000000{i}-1-2-3', report_records(f'1000000{i}-1-2-3', [
            player('ThunderGear#2310', 1, i % 2 == 0, 1211118149, 3 + i, 2, items=[1227894863, 1227895093]),
            player('Red', 1, i % 2 == 0, 1211118134, 1, 4),
            player('Other', 2, i % 2 == 1, 1211117889, 5, 1, phys=2001),
        ])))
    return out


class RulesTests(unittest.TestCase):
    def test_rounding_and_names(self):
        self.assertEqual([league.half_up(5, 2), league.half_up(4, 3), league.half_up(-5, 2)], [3, 1, -3])
        self.assertEqual(league.kda_text(46, 40), '1.2')     # 1.15 -> 1.2 (the bot), not 1.1
        self.assertEqual(league.kda_text(39, 20), '2')
        self.assertEqual(league.kda_text(5, 0), '5')
        self.assertEqual(league.one_decimal(64 * 100, 122), 52.5)
        self.assertEqual(league.one_decimal(100 * 3, 3), 100)
        self.assertEqual(league.normalize_username('ThunderGear#2310'), 'thundergear')
        self.assertEqual(league.normalize_username('|cffff0000Red|r '), 'red')

    def test_seal_parse_and_tamper(self):
        match_id, lines = sample_matches()[0]
        text = league.seal(match_id, lines, KEYS, '0.37b')
        container = decoder.decode_sealed(text, KEYS)
        self.assertEqual(container['lines'], lines)
        self.assertEqual(league.report_format(container['lines']), 'report')
        match = league.parse_report(container['lines'], match_id)
        self.assertEqual([p['username'] for p in match['players']], ['thundergear', 'red', 'other'])
        self.assertEqual(match['players'][0]['slot'], 1)
        self.assertEqual(match['players'][0]['items'][1], {'objectId': 1227895093, 'name': 'Item 1227895093'})
        self.assertEqual(match['suggestedWinner'], 1)
        with self.assertRaises(decoder.DecodeError):
            decoder.decode_sealed(text.replace('D|s=1|c=', 'D|s=1|c=0', 1), KEYS)
        broken = lines[:3] + lines[4:]            # STATS of player 1 missing
        with self.assertRaises(decoder.DecodeError):
            league.parse_report(broken, match_id)


class ServerApiTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.store = server.Store(self.tmp.name, KEYS, league_id='test-league')
        self.http = ThreadingHTTPServer(('127.0.0.1', 0), server.make_handler(self.store, 'up', 'secret-token'))
        threading.Thread(target=self.http.serve_forever, daemon=True).start()
        self.base = f'http://127.0.0.1:{self.http.server_address[1]}'

    def tearDown(self):
        self.http.shutdown()
        self.http.server_close()
        self.store.db.close()
        self.tmp.cleanup()

    def call(self, path, body=None, token='secret-token'):
        data = None if body is None else json.dumps(body).encode('utf-8')
        request = urllib.request.Request(self.base + path, data=data, method='POST' if data else 'GET')
        request.add_header('Content-Type', 'application/json; charset=utf-8')
        if token:
            request.add_header('Authorization', 'Bearer ' + token)
        try:
            with urllib.request.urlopen(request, timeout=10) as response:
                return response.status, json.loads(response.read().decode('utf-8'))
        except urllib.error.HTTPError as error:
            return error.code, json.loads(error.read().decode('utf-8'))

    def upload_all(self):
        for match_id, lines in sample_matches():
            status, body = self.call('/v1/matches/wos-report', {'reportText': league.seal(match_id, lines, KEYS)})
            self.assertEqual(status, 201, body)
            self.assertEqual(body['externalId'], match_id)

    def test_upload_statuses_like_the_bot(self):
        match_id, lines = sample_matches()[0]
        text = league.seal(match_id, lines, KEYS, '0.37b')
        self.assertEqual(self.call('/v1/matches/wos-report', {'reportText': text}, token='wrong')[0], 401)
        status, body = self.call('/v1/matches/wos-report', {'reportText': text})
        self.assertEqual((status, body['status'], body['suggestedWinner']), (201, 'COMPLETED', 1))
        self.assertEqual(self.call('/v1/matches/wos-report', {'reportText': text})[0], 409)
        self.assertEqual(self.call('/v1/matches/wos-report', {'reportText': text.replace('|c=', '|c=x', 1)})[0], 400)
        self.assertEqual(self.call('/v1/matches/wos-report', {'text': text})[0], 400)
        self.assertEqual(self.call('/v1/matches/unknown/stats')[0], 404)

    def test_read_api_shapes_and_values(self):
        self.upload_all()
        status, heroes = self.call('/v1/heroes', token=None)
        self.assertEqual(status, 200)
        self.assertEqual(heroes['leagueId'], 'test-league')
        self.assertEqual([h['name'] for h in heroes['heroes']], ['Ainz Ooal Gown', 'Akainu', 'Bambietta'])
        status, stats = self.call('/v1/heroes/1211118149/stats?scope=both&games=2&recentLimit=3&topPlayers=25')
        self.assertEqual(status, 200)
        self.assertEqual(stats['hero'], {'objectId': 1211118149, 'name': 'Ainz Ooal Gown'})
        self.assertEqual(stats['windows']['all']['games'], 4)
        self.assertEqual(stats['windows']['last']['games'], 2)
        self.assertEqual(len(stats['recentGames']), 3)
        top = stats['windows']['all']['topPlayers']
        self.assertEqual([(t['username'], t['games'], t['wins']) for t in top], [('thundergear', 4, 2)])
        self.assertEqual(top[0]['kda'], league.kda_text(3 + 4 + 5 + 6, 8))
        row = stats['recentGames'][0]
        expected_keys = {'matchId', 'playerId', 'username', 'team', 'slot', 'result', 'completedAt', 'mapVersion',
                         'map_version', 'gameVersion', 'kills', 'deaths', 'assists', 'trainDeaths', 'train_deaths',
                         'trainDeath', 'damagePhys', 'damageMagic', 'damageTotal', 'takenPhys', 'takenMagic',
                         'takenTotal', 'heal', 'heroObjectId', 'heroName', 'team1Rounds', 'team2Rounds',
                         'team1_rounds', 'team2_rounds', 'durationSeconds', 'durationMs', 'items'}
        self.assertEqual(set(row), expected_keys)
        self.assertRegex(row['completedAt'], r'^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d\.\d{3}Z$')
        status, match = self.call('/v1/matches/10000002-1-2-3/stats')
        self.assertEqual((status, match['status'], len(match['players'])), (200, 'COMPLETED', 3))
        self.assertEqual([p['result'] for p in match['players']], ['WIN', 'WIN', 'LOSS'])
        self.assertEqual(match['players'][2]['damageTotal'], 2501)
        status, games = self.call('/v1/players/ThunderGear%232310/matches?limit=2')
        self.assertEqual((status, games['username'], len(games['games'])), (200, 'thundergear', 2))
        self.assertEqual(self.call('/v1/seasons')[1], {'seasons': []})
        self.assertEqual(self.call('/v1/heroes/999/stats')[0], 404)

    def test_uploader_contract_accepts_reports_and_rounds_together(self):
        match_id, lines = sample_matches()[1]
        files = [{'name': f'WOS2_bot_match_{match_id}.txt', 'text': league.seal(match_id, lines, KEYS)},
                 {'name': 'junk.txt', 'text': 'nothing'}]
        status, body = self.call('/', {'action': 'upload', 'key': 'up', 'client': 'c1', 'files': files})
        self.assertEqual(status, 200)
        self.assertEqual([r['status'] for r in body['results']], ['stored', 'rejected'])
        self.assertEqual(body['results'][0]['kind'], 'report')


@unittest.skipUnless((APP / 'statistics-cache-v1.json').exists(), 'WOS2 App cache not on this PC')
class RealBotAnswersTests(unittest.TestCase):
    def test_same_answers_as_the_bot(self):
        cache = json.loads((APP / 'statistics-cache-v1.json').read_text(encoding='utf-8-sig'))
        bot = {m['externalId']: m for m in cache['matches']}
        with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as tmp:
            store = server.Store(tmp, KEYS, store_raw=False)
            self.addCleanup(store.db.close)
            compared = 0
            for path in sorted((APP / 'Game Save Backups' / 'Match Reports').glob('WOS2_bot_match_*.txt')):
                text = path.read_text(encoding='utf-8', errors='replace')
                result = store.store_file(path.name, text, 'test')
                self.assertIn(result['status'], ('stored', 'duplicate', 'skipped_test'), result)
                ref = bot.get(result['key'])
                if not ref:
                    continue
                with store.db:
                    store.db.execute('UPDATE reports SET completed_at = ?, map_version = NULL WHERE match_id = ?',
                                     (ref['completedAt'], result['key']))
                mine = store.v1_match(result['key'])
                theirs = {p['username']: p for p in ref['players']}
                for row in mine['players']:
                    if row['username'] not in theirs:      # the bot drops unverified players
                        continue
                    t = theirs[row['username']]
                    for key, value in row.items():
                        if key in ('playerId', 'matchId', 'team1Rounds', 'team2Rounds'):
                            continue
                        if key == 'items':                 # names come from the report (renamed items differ)
                            value, t = [i['objectId'] for i in value], dict(t, items=[i['objectId'] for i in t[key]])
                        self.assertEqual(value, t[key], (path.name, row['username'], key))
                compared += 1
        self.assertGreater(compared, 100)
        for hs in cache['stats']:                          # window "last" = the 50 recentGames
            self.assertEqual(league.aggregate(hs['recentGames'], 25), hs['windows']['last'], hs['hero']['name'])


if __name__ == '__main__':
    unittest.main()
