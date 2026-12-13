"""RoundLog regressions: production JASS (Save2 codec + RoundLog) under the test evaluator.

Natives are simulated; the Python decoder (wos2_rounds_decode.py, a port of the server
decoder) must accept what the JASS wrote. Not covered: the real Preload engine, op limit
counting, string-table memory, multiplayer sync and the in-game Damage Stats numbers.
"""
from collections import defaultdict
from pathlib import Path
from types import SimpleNamespace
import json
import re
import unittest

from test_crocodile import JassState
from test_saveload import warcraft_hash
import wos2_rounds_decode as decoder

ROOT = Path(__file__).resolve().parents[1]
SOURCES = [ROOT / 'triggers/WOS_Start/Save2.j', ROOT / 'triggers/WOS_Start/RoundLog.j']
MATCH = '11111111-22222222-33333333-44444444'


def raw(code):
    return int.from_bytes(code.encode('ascii'), 'big')


def vm_source():
    out = []
    for path in SOURCES:
        for line in path.read_text(encoding='utf-8-sig').splitlines():
            # The evaluator's "/" is real division; JASS integer "/" truncates.
            if '"' not in line and re.match(r'\s*set ', line):
                line = re.sub(r'(\w+)\s*/\s*(\w+)', r'IDIV(\1, \2)', line)
            out.append(re.sub(r"'([A-Za-z0-9]{4})'", lambda m: str(raw(m[1])), line))
    return '\n'.join(out) + '\n'


class RoundLogGame:
    def __init__(self, humans=10, test_mode=False, heroes=10):
        self.files = {}
        self.preload = []
        self.messages = []
        self.lengths = []
        self.timer = SimpleNamespace(callback=None, running=False, starts=0)
        self.buckets = defaultdict(dict)
        self.origins = {}
        self.humans = humans
        self.vm = JassState(vm_source())
        g = self.vm.g
        for path in SOURCES:
            source = path.read_text(encoding='utf-8-sig')
            for kind, name in re.findall(r'^\s*(?:private\s+)?(\w+) array (\w+)', source, re.M):
                g[name] = defaultdict(lambda v=None if kind == 'string' else (False if kind == 'boolean' else 0): v)
            for kind, name, value in re.findall(r'^\s*(?:private\s+)?(?:constant\s+)?(integer|boolean|real|timer|trigger|string|hashtable)\s+(\w+)\s+=\s+(.+)$', source, re.M):
                value = value.split(' //')[0].strip()
                if value.startswith('"'):
                    g[name] = json.loads(value)
                elif value in ('true', 'false', 'null'):
                    g[name] = {'true': True, 'false': False, 'null': None}[value]
                else:
                    g[name] = float(value) if kind == 'real' else int(value)
        units = [raw('H00B'), raw('H02M'), raw('H0AA'), raw('H0AB'), raw('H0AC')]
        self.heroes = {}
        for pid in range(heroes):
            items = [SimpleNamespace(type=raw(code)) for code in ('I023', 'I089', 'I055')[: 1 + pid % 3]]
            self.heroes[pid] = SimpleNamespace(type=units[pid % len(units)], level=10 + pid, items=items + [None] * (6 - len(items)))
        g.update({
            'IDIV': lambda a, b: int(a / b),
            'StringHash': warcraft_hash,
            'StringLength': lambda s: len(s or ''),
            'SubString': lambda s, a, b: (s or '')[int(a):int(b)],
            'I2S': lambda n: str(int(n)), 'R2I': lambda r: int(r), 'I2R': float,
            'ModuloInteger': lambda a, b: int(a) % int(b),
            'InitHashtable': dict,
            'SaveInteger': lambda t, a, b, v: t.__setitem__((a, b), v),
            'LoadInteger': lambda t, a, b: t.get((a, b), 0),
            'LoadStr': lambda t, a, b: t.get((a, b), ''),
            'CreateTimer': lambda: self.timer, 'CreateTrigger': dict,
            'TimerStart': self.timer_start, 'PauseTimer': self.pause,
            'TriggerRegisterPlayerChatEvent': lambda *a: None, 'TriggerAddAction': lambda *a: None,
            'PreloadGenClear': self.preload.clear, 'PreloadGenStart': lambda: None,
            'Preload': self.preload.append, 'PreloadGenEnd': self.write,
            'DisplayTimedTextToPlayer': lambda p, x, y, t, text: self.messages.append((p, text)),
            'Player': lambda pid: pid, 'GetPlayerId': lambda p: p, 'GetLocalPlayer': lambda: 0,
            'GetTriggerPlayer': lambda: 0, 'GetPlayerName': lambda p: f'Native{p}',
            'GetPlayerSlotState': lambda p: 'playing' if p < self.humans else 'empty',
            'GetPlayerController': lambda p: 'user',
            'PLAYER_SLOT_STATE_PLAYING': 'playing', 'MAP_CONTROL_USER': 'user',
            'PLAYER_STATE_RESOURCE_GOLD': 'gold', 'GetPlayerState': lambda p, kind: 1000 + 37 * p,
            'Hero': defaultdict(lambda: None, self.heroes),
            'GetUnitTypeId': lambda u: u.type, 'GetHeroLevel': lambda u: u.level,
            'UnitItemInSlot': lambda u, slot: u.items[slot], 'GetItemTypeId': lambda it: it.type,
            'IsInTeam1': lambda pid: pid < 5,
            'PlayerKill': defaultdict(int), 'PlayerDeath': defaultdict(int),
            'SaveSystem_BotNewMatchId': lambda: MATCH,
            'SaveSystem_GetMatchStableName': lambda pid: '' if pid == 3 else f'Gamer|{pid}',
            'SaveSystem_BotSafeText': lambda s: re.sub(r'[|=,"\\]', '_', s)[:48],
            'SaveSystem_DidMatchPlayerLeave': lambda pid: pid == 9,
            'ss_BotMatchId': '', 'SAVE_FOLDER': 'save\\', 'MAP_VERSION': '0.37test',
            'TestMode': test_mode, 'MaxRounds': 3, 'CurrentRound': 1, 'Team1Round': 0, 'Team2Round': 0,
            'FRAME_GameTimerHour': 0, 'FRAME_GameTimerMin': 4, 'FRAME_GameTimerSec': 5,
            'GearDamageVariants': {}, 'DamageSourceBase': lambda s: g['GearDamageVariants'].get((s, 0), s),
            'LIBRARY_DamageStats': True, 'DamageStatsActive': True, 'DamageStatsFlush': self.flush,
            'DamageStatsBucketCount': lambda b: len(self.buckets[b]),
            'DamageStatsBucketSource': lambda b, i: list(self.buckets[b])[i - 1],
            'DamageStatsBucketAmount': lambda b, s: float(self.buckets[b].get(s, 0)),
            'DamageStatsBucketTotal': lambda b: float(sum(self.buckets[b].values())),
            'DamageStatsBucketPhys': lambda b: float(sum(self.buckets[b].values()) // 3),
            'DamageStatsBucketMag': lambda b: float(sum(self.buckets[b].values()) - sum(self.buckets[b].values()) // 3),
            'DamageStatsOriginSource': lambda k: self.origins.get(k, (k, -1))[0],
            'DamageStatsOriginPid': lambda k: self.origins.get(k, (k, -1))[1],
        })
        self.flushes = 0
        self.vm.run('RL_Init')

    def flush(self):
        self.flushes += 1

    def timer_start(self, handle, delay, periodic, callback):
        handle.callback, handle.running = callback, True
        handle.starts += 1

    def pause(self, handle):
        handle.running = False

    def write(self, path):
        self.files[path] = '\n'.join(f'\tcall Preload( "{line}" )' for line in self.preload)
        self.lengths += [len(line) for line in self.preload]
        self.writes = getattr(self, 'writes', []) + [path]

    def tick(self, count=1):
        for _ in range(count):
            if self.timer.running:
                self.timer.callback()

    def run_timer(self, limit=5000):
        ticks = 0
        while self.timer.running:
            self.timer.callback()
            ticks += 1
            assert ticks < limit
        return ticks

    def fill_round(self, scale=1):
        """Live Damage Stats buckets of the round in progress (dealt = pid, taken = 40 + pid)."""
        for pid in range(10):
            self.buckets[pid] = {}
            self.buckets[40 + pid] = {}
        variant = 2100000001
        self.vm.g['GearDamageVariants'].update({(variant, 0): raw('A0BH'), (variant, 1): 'Cero [EQ]'})
        for pid in self.heroes:
            dealt = {-1: 1500 * scale + pid, raw('A02C'): 700 * scale, raw('I089'): 333, variant: 4242, -raw('n00X'): 51}
            for extra in range(12 - len(dealt)):
                dealt[raw('A0' + 'CDEFGHIJKLMN'[extra] + str(pid))] = 100000 + extra
            self.buckets[pid] = dealt
            taken = {}
            for n in range(12):
                key = -1001 - pid * 20 - n
                self.origins[key] = (-raw('h0' + 'ABCDEFGHIJKL'[n] + 'Z'), 24 if n % 2 else (pid + 5) % 10)
                taken[key] = 987654 + n
            self.buckets[40 + pid] = taken

    def capture(self, round_no, t1, t2, final=False):
        """PrepareStart order: RoundLog_Capture, then DamageStatsNextRound (live -> Last round)."""
        g = self.vm.g
        g['CurrentRound'], g['Team1Round'], g['Team2Round'] = round_no, t1, t2
        self.vm.run('RoundLog_Capture', (round_no, t1, t2, final))
        for pid in range(10):
            self.buckets[30 + pid] = dict(self.buckets[pid])
            self.buckets[70 + pid] = dict(self.buckets[40 + pid])
            self.buckets[pid] = {}
            self.buckets[40 + pid] = {}
        g['CurrentRound'] = round_no + 1


def round_file(number):
    return f'save\\WOS2_rounds_{MATCH}_r{number:02d}.txt'


class RoundLogTests(unittest.TestCase):
    def decode(self, text):
        container = decoder.decode_sealed(text)
        return container, decoder.validate_rounds(container['lines'], container['id'])

    def test_no_thread_dispatch_in_round_log(self):
        code = re.sub(r'//[^\n]*', '', SOURCES[1].read_text(encoding='utf-8'))
        for native in ('TriggerEvaluate', 'TriggerExecute', 'ExecuteFunc', 'TriggerSleepAction'):
            self.assertNotIn(native, code)

    def test_multiplayer_writes_one_small_signed_file_per_round(self):
        game = RoundLogGame()
        game.fill_round()
        game.capture(1, 1, 0)
        ticks = game.run_timer()
        self.assertEqual([round_file(1)], list(game.files), 'each round is its own file, written right away')
        self.assertGreater(ticks, 40, 'one portion per tick: header, a player, a line or a file')
        self.assertLess(ticks, 80)
        self.assertEqual(1, game.writes.count(round_file(1)), 'no plain copy in multiplayer')
        game.fill_round(scale=2)
        game.capture(2, 1, 1)
        game.run_timer()
        game.vm.g['ss_BotMatchId'] = '99999999-88888888-77777777-66666666'
        game.fill_round(scale=3)
        game.capture(3, 2, 1, True)
        game.run_timer()
        self.assertEqual([round_file(n) for n in (1, 2, 3)], list(game.files))
        self.assertLessEqual(max(game.lengths), decoder.PRELOAD_LINE_LIMIT)
        self.assertLess(max(len(text) for text in game.files.values()), 12000, 'a round file stays small')
        parsed = []
        for n in (1, 2, 3):
            container, item = self.decode(game.files[round_file(n)])
            self.assertLessEqual(max(map(len, container['lines'])), 200)
            parsed.append(item)
        self.assertEqual([None, None], [item['end'] for item in parsed[:2]])
        match = decoder.merge_match(parsed)
        self.assertTrue(match['complete'])
        self.assertEqual('99999999-88888888-77777777-66666666', match['end']['match'])
        self.assertEqual([1, 2, 1], [item['w'] for item in match['rounds']])
        player = match['rounds'][2]['players'][0]
        self.assertEqual('H00B', player['hero'])
        self.assertEqual('Gamer_0', player['name'])
        self.assertEqual('Native3', match['rounds'][0]['players'][3]['name'], 'falls back to the lobby name')
        self.assertEqual(['I023', '0', '0', '0', '0', '0'], player['items'])
        sources = {entry['source']: entry['amount'] for entry in player['DMG']['sources']}
        self.assertEqual(4500, sources['-1'])
        self.assertEqual(2100, sources['A02C'])
        self.assertEqual(333, sources['I089'])
        self.assertEqual(4242, sources['A0BH#CeroEQ'])
        self.assertEqual(51, sources['un00X'])
        self.assertEqual(12, len(sources))
        taken = player['TKN']
        self.assertGreater(taken['parts'], 1, '12 long taken sources need a continuation record')
        self.assertEqual(12, len(taken['sources']))
        self.assertEqual({5, 24}, {entry['attacker'] for entry in taken['sources']})
        self.assertEqual(1, match['rounds'][0]['players'][9]['lf'])

    def test_round_end_only_queues_and_late_round_is_formatted_from_its_own_data(self):
        game = RoundLogGame()
        game.fill_round(scale=1)
        before = len(game.vm.g['RL_Plain'])
        game.capture(1, 1, 0)
        self.assertEqual(before, len(game.vm.g['RL_Plain']), 'round end reads nothing, it only queues')
        game.tick(2)  # header + player 0 only
        game.fill_round(scale=2)
        game.capture(2, 1, 1)  # catch-up: round 1 must be finished before its buckets are replaced
        game.run_timer()
        _, first = self.decode(game.files[round_file(1)])
        _, second = self.decode(game.files[round_file(2)])
        for pid in range(10):
            amounts = {e['source']: e['amount'] for e in first['rounds'][0]['players'][pid]['DMG']['sources']}
            self.assertEqual(1500 + pid, amounts['-1'], f'round 1 player {pid}')
            amounts = {e['source']: e['amount'] for e in second['rounds'][0]['players'][pid]['DMG']['sources']}
            self.assertEqual(3000 + pid, amounts['-1'], f'round 2 player {pid}')

    def test_round_stream_does_not_disturb_parallel_match_export(self):
        game = RoundLogGame(heroes=2)
        run = game.vm.run
        match_id = '12121212-34343434-56565656-78787878'
        run('WOS2BotCodec_Begin', (match_id,))
        lines = ['ID|value=' + match_id + '|format=WOS2_BOT_V2|scope=MATCH', 'MATCH|team1_rounds=1', 'END|id=' + match_id]
        sealed = [run('WOS2BotCodec_SealLine', (lines[0],))]
        game.fill_round()
        game.capture(1, 1, 0)
        game.tick(8)
        sealed.append(run('WOS2BotCodec_SealLine', (lines[1],)))
        game.run_timer()
        sealed.append(run('WOS2BotCodec_SealLine', (lines[2],)))
        text = '\n'.join([run('WOS2BotCodec_Header')] + sealed + [run('WOS2BotCodec_EndLine')])
        self.assertEqual(lines, decoder.decode_sealed(text)['lines'])
        self.decode(game.files[round_file(1)])

    def test_cipher_chunking_keeps_the_ciphertext(self):
        game = RoundLogGame(heroes=1)
        run = game.vm.run
        run('WOS2BotCodec_Begin', ('12121212-34343434-56565656-78787878',))
        plain = 'P|r=1|p=0|' + 'x' * 180
        sealed = run('WOS2BotCodec_SealLine', (plain,))
        text = '\n'.join([run('WOS2BotCodec_Header'), sealed, run('WOS2BotCodec_EndLine')])
        self.assertEqual([plain], decoder.decode_sealed(text)['lines'])

    def test_solo_snapshot_command_writes_signed_and_plain_files(self):
        game = RoundLogGame(humans=1, heroes=1)
        game.fill_round()
        game.vm.run('RL_OnChat')
        game.run_timer()
        self.assertEqual(1, game.flushes, 'a snapshot folds pending hits first')
        self.assertIn('save\\WOS2_rounds_solo_snap.txt', game.files)
        self.assertIn('save\\WOS2_rounds_debug.txt', game.files)
        container, parsed = self.decode(game.files['save\\WOS2_rounds_solo_snap.txt'])
        self.assertEqual([1], [item['snap'] for item in parsed['rounds']])
        amounts = {e['source']: e['amount'] for e in parsed['rounds'][0]['players'][0]['DMG']['sources']}
        self.assertEqual(1500, amounts['-1'], 'a snapshot reads the live round bucket')
        plain = decoder.preload_strings(game.files['save\\WOS2_rounds_debug.txt'])
        self.assertEqual(container['lines'], [line for line in plain if not line.startswith('WOS2 RoundLog')])
        self.assertIn('WOS2_rounds_debug.txt', game.messages[-1][1])
        game.capture(1, 0, 1)
        game.run_timer()
        _, parsed = self.decode(game.files['save\\WOS2_rounds_solo_r01.txt'])
        self.assertEqual([0], [item['snap'] for item in parsed['rounds']])
        self.assertEqual(2, parsed['rounds'][0]['w'])
        self.assertEqual('1', parsed['info']['solo'])

    def test_command_is_refused_in_multiplayer(self):
        game = RoundLogGame(humans=2, heroes=1)
        game.vm.run('RL_OnChat')
        game.run_timer()
        self.assertEqual({}, game.files)
        self.assertIn('only in solo', game.messages[-1][1])

    def test_tampered_record_is_rejected(self):
        game = RoundLogGame(humans=1, heroes=1)
        game.fill_round()
        game.capture(1, 1, 0)
        game.run_timer()
        text = game.files['save\\WOS2_rounds_solo_r01.txt']
        line = next(l for l in text.splitlines() if '"D|s=3|' in l)
        cipher = re.search(r'\|c=([^|]+)\|', line)[1]
        forged = line.replace(cipher, ('1' if cipher[0] != '1' else '2') + cipher[1:])
        with self.assertRaises(decoder.DecodeError):
            decoder.decode_sealed(text.replace(line, forged))


if __name__ == '__main__':
    unittest.main()
