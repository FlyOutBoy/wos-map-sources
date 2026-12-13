"""WOS2 stats server: own copy of the ranking bot API + per-round logs (server/README.md).

stdlib only (http.server + sqlite3): run locally to test the uploader, or on any VPS.
Keys: environment WOS2_KEYS="K0,K1,K2,K3,K4,K5"; without it they are read from Save2.j
(works only inside this project folder).

    python tools/wos2_rounds_server.py --port 8790 --data _build/wos2-rounds-server --upload-key test

Bot-compatible (WOS2 App, docs/WOS2_APP_DATAFLOW.md), match reports WOS2_bot_match_*.txt:
    POST /v1/matches/wos-report {"reportText": "..."}   201 / 409 / 400 / 401 / 413 / 429
    GET  /v1/heroes | /v1/heroes/<objectId>/stats?games=50&recentLimit=50&topPlayers=25
    GET  /v1/matches/<id>/stats | /v1/seasons
Extended: GET /v1/players/<username>/matches?limit= | /v1/matches/<id>/rounds
Uploader contract (any host, always HTTP 200), both report and round files:
    GET  /?action=health | /?action=match&id=<stream> | /?action=player&name=<nick> | /?action=matches
    POST /  {"action":"upload","key":"...","client":"...","files":[{"name":"...","text":"..."}]}
"""
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import parse_qs, unquote, urlparse
import argparse
import datetime
import json
import os
import re
import sqlite3
import sys
import threading
import time

sys.path.insert(0, str(Path(__file__).resolve().parent))
import wos2_league_api as league  # noqa: E402
import wos2_rounds_decode as decoder  # noqa: E402

VERSION = 3
RATE_LIMIT_SECONDS = 60
MAX_BODY = 1_500_000
MAX_FILES = 40
REPORT_MAX_BODY = 1 << 20          # like the bot: JSON body up to 1 MiB
REPORT_RATE = 30                   # /v1 uploads per IP per minute
PLAYER_COLUMNS = ['match_id', 'n', 'pid', 'username', 'name', 'team', 'slot', 'win', 'hero_id', 'hero_name',
                  'left', 'kills', 'deaths', 'train_deaths', 'damage_phys', 'damage_magic', 'damage_total',
                  'taken_phys', 'taken_magic', 'taken_total', 'heal', 'rounds_played', 'round_wins',
                  'round_losses', 'items']
PLAYER_KEYS = {'hero_id': 'heroId', 'hero_name': 'heroName', 'train_deaths': 'trainDeaths',
               'damage_phys': 'damagePhys', 'damage_magic': 'damageMagic', 'damage_total': 'damageTotal',
               'taken_phys': 'takenPhys', 'taken_magic': 'takenMagic', 'taken_total': 'takenTotal',
               'rounds_played': 'roundsPlayed', 'round_wins': 'roundWins', 'round_losses': 'roundLosses'}


def utc_now_ms():
    now = datetime.datetime.now(datetime.timezone.utc)
    return now.strftime('%Y-%m-%dT%H:%M:%S.') + f'{now.microsecond // 1000:03d}Z'
COLUMNS = ['stream', 'round', 'snap', 'sec', 'winner', 't1', 't2', 'pid', 'name', 'team', 'hero', 'level',
           'kills', 'deaths', 'gold', 'left', 'items', 'dealt', 'dealt_phys', 'dealt_mag', 'taken', 'taken_phys',
           'taken_mag', 'dealt_sources', 'taken_sources', 'map_version']


def file_key(parsed):
    if not parsed['rounds']:
        raise decoder.DecodeError('The file has no ROUND record')
    first = parsed['rounds'][0]
    return f"{parsed['id']}:" + (f"s{first['snap']}" if first['snap'] else f"r{first['r']:02d}")


def is_test_file(parsed):
    return parsed['info'].get('test') == '1' or parsed['info'].get('solo') == '1'


def sources_text(block, taken):
    if not block:
        return ''
    return ','.join(e['source'] + (f"@{e['attacker']}" if taken else '') + f":{e['amount']}" for e in block['sources'])


def player_rows(parsed, map_version):
    rows = []
    for item in parsed['rounds']:
        for pid in sorted(item['players']):
            p = item['players'][pid]
            dealt = p['DMG'] or {'t': 0, 'ph': 0, 'mg': 0}
            taken = p['TKN'] or {'t': 0, 'ph': 0, 'mg': 0}
            rows.append([parsed['id'], item['r'], item['snap'], item['sec'], item['w'], item['t1'], item['t2'], pid,
                         p.get('name', ''), p['tm'], p['hero'], p['lv'], p['k'], p['d'], p['g'], p['lf'],
                         '.'.join(p['items']), dealt['t'], dealt['ph'], dealt['mg'], taken['t'], taken['ph'],
                         taken['mg'], sources_text(p['DMG'], False), sources_text(p['TKN'], True), map_version])
    return rows


class Store:
    def __init__(self, folder, keys, accept_test=False, store_raw=True, league_id='wos2-own'):
        self.folder = Path(folder)
        self.folder.mkdir(parents=True, exist_ok=True)
        (self.folder / 'raw').mkdir(exist_ok=True)
        self.keys = keys
        self.accept_test = accept_test
        self.store_raw = store_raw
        self.league_id = league_id
        self.lock = threading.Lock()
        self.limits = {}
        self.hits = {}
        self.db = sqlite3.connect(str(self.folder / 'rounds.sqlite'), check_same_thread=False)
        cols = ', '.join(f'"{c}"' for c in COLUMNS)
        player_cols = ', '.join(f'"{c}"' for c in PLAYER_COLUMNS)
        self.db.executescript(f'''
            CREATE TABLE IF NOT EXISTS files (key TEXT PRIMARY KEY, stream TEXT, round INTEGER, snap INTEGER,
                map_version TEXT, received TEXT, client TEXT, players INTEGER, end_rounds INTEGER, end_match TEXT,
                raw_file TEXT);
            CREATE TABLE IF NOT EXISTS rounds ({cols});
            CREATE INDEX IF NOT EXISTS rounds_stream ON rounds(stream);
            CREATE INDEX IF NOT EXISTS rounds_name ON rounds(name);
            CREATE TABLE IF NOT EXISTS reports (match_id TEXT PRIMARY KEY, completed_at TEXT, client TEXT,
                map_version TEXT, format TEXT, team1_rounds INTEGER, team2_rounds INTEGER, players INTEGER,
                suggested_winner INTEGER, raw_file TEXT);
            CREATE TABLE IF NOT EXISTS report_players ({player_cols});
            CREATE INDEX IF NOT EXISTS report_players_match ON report_players(match_id);
            CREATE INDEX IF NOT EXISTS report_players_hero ON report_players(hero_id);
            CREATE INDEX IF NOT EXISTS report_players_user ON report_players(username);
        ''')

    def rate_limited(self, client):
        now = time.monotonic()
        with self.lock:
            last = self.limits.get(client)
            if last is not None and now - last < RATE_LIMIT_SECONDS:
                return RATE_LIMIT_SECONDS - int(now - last)
            self.limits[client] = now
        return 0

    def report_rate_limited(self, address):
        """/v1 uploads: at most REPORT_RATE per address per minute (the app sends one per match)."""
        now = time.monotonic()
        with self.lock:
            recent = [t for t in self.hits.get(address, []) if now - t < 60]
            if len(recent) >= REPORT_RATE:
                self.hits[address] = recent
                return 60 - int(now - recent[0])
            recent.append(now)
            self.hits[address] = recent
        return 0

    def store_file(self, name, text, client):
        """Any signed file: a match report (WOS2_BOT_V1/V2) or a RoundLog file (WOS2_ROUNDS_V1)."""
        try:
            container = decoder.decode_sealed(text, self.keys)
            kind = league.report_format(container['lines'])
        except decoder.DecodeError as error:
            return {'name': name, 'status': 'rejected', 'error': str(error)}
        if kind == 'report':
            return self.store_report(name, text, client, container)
        if kind == 'rounds':
            return self.store_rounds(name, text, client, container)
        return {'name': name, 'status': 'rejected', 'error': 'Unknown file format'}

    def store_report(self, name, text, client, container):
        result = {'name': name, 'kind': 'report', 'key': container['id']}
        try:
            match = league.parse_report(container['lines'], container['id'])
        except decoder.DecodeError as error:
            result.update(status='rejected', error=str(error))
            return result
        if not self.accept_test and len(match['players']) < 2:
            result['status'] = 'skipped_test'
            return result
        version = container['map_version']
        with self.lock, self.db:
            if self.db.execute('SELECT 1 FROM reports WHERE match_id = ?', (match['id'],)).fetchone():
                result['status'] = 'duplicate'
                return result
            raw_name = ''
            if self.store_raw:
                raw_name = 'match_' + match['id'] + '.txt'
                (self.folder / 'raw' / raw_name).write_text(text, encoding='utf-8')
            self.db.execute('INSERT INTO reports VALUES (?,?,?,?,?,?,?,?,?,?)', (
                match['id'], utc_now_ms(), client, None if version == 'unknown' else version, match['format'],
                match['team1Rounds'], match['team2Rounds'], len(match['players']), match['suggestedWinner'],
                raw_name))
            rows = []
            for p in match['players']:
                values = {'match_id': match['id'], 'items': json.dumps(p['items'], ensure_ascii=False)}
                for column in PLAYER_COLUMNS[1:-1]:
                    value = p[PLAYER_KEYS.get(column, column)]
                    values[column] = int(value) if isinstance(value, bool) else value
                rows.append([values[c] for c in PLAYER_COLUMNS])
            self.db.executemany(f'INSERT INTO report_players VALUES ({",".join("?" * len(PLAYER_COLUMNS))})', rows)
        result.update(status='stored', players=len(match['players']), suggestedWinner=match['suggestedWinner'])
        return result

    def store_rounds(self, name, text, client, container):
        result = {'name': name, 'kind': 'rounds'}
        try:
            parsed = decoder.validate_rounds(container['lines'], container['id'])
            key = result['key'] = file_key(parsed)
            if not self.accept_test and is_test_file(parsed):
                result['status'] = 'skipped_test'
                return result
            with self.lock, self.db:
                if self.db.execute('SELECT 1 FROM files WHERE key = ?', (key,)).fetchone():
                    result['status'] = 'duplicate'
                    return result
                rows = player_rows(parsed, container['map_version'])
                self.db.executemany(f'INSERT INTO rounds VALUES ({",".join("?" * len(COLUMNS))})', rows)
                raw_name = ''
                if self.store_raw:
                    raw_name = key.replace(':', '_') + '.txt'
                    (self.folder / 'raw' / raw_name).write_text(text, encoding='utf-8')
                first, end = parsed['rounds'][0], parsed['end']
                self.db.execute('INSERT INTO files VALUES (?,?,?,?,?,?,?,?,?,?,?)', (
                    key, parsed['id'], first['r'], first['snap'], container['map_version'],
                    datetime.datetime.now(datetime.timezone.utc).isoformat(timespec='seconds'), client, len(rows),
                    end['rounds'] if end else None, end['match'] if end else None, raw_name))
            result.update(status='stored', players=len(rows))
        except decoder.DecodeError as error:
            result.update(status='rejected', error=str(error))
        return result

    def match(self, stream):
        if not re.fullmatch(r'[0-9A-Za-z_-]{1,80}', stream):
            return {'ok': False, 'error': 'bad id'}
        rows = self.db.execute('SELECT * FROM rounds WHERE stream = ? ORDER BY snap, round, pid', (stream,)).fetchall()
        files = self.db.execute('SELECT * FROM files WHERE stream = ? ORDER BY round', (stream,)).fetchall()
        return {'ok': True, 'id': stream, 'columns': COLUMNS, 'rows': rows, 'files': files}

    def player(self, name, limit):
        if not name:
            return {'ok': False, 'error': 'name required'}
        # Newest matches first for LIMIT, returned oldest -> newest (progression order).
        rows = self.db.execute('SELECT r.* FROM rounds r JOIN files f ON f.stream = r.stream AND f.round = r.round '
                               'AND f.snap = r.snap WHERE r.name = ? ORDER BY f.received DESC, r.stream DESC, '
                               'r.round DESC LIMIT ?', (name, max(1, min(500, limit)))).fetchall()
        return {'ok': True, 'name': name, 'columns': COLUMNS, 'rows': rows[::-1]}

    def matches(self, limit):
        rows = self.db.execute('SELECT stream, MAX(round), map_version, MAX(received) FROM files GROUP BY stream '
                               'ORDER BY MAX(received) DESC LIMIT ?', (max(1, min(200, limit)),)).fetchall()
        return {'ok': True, 'matches': [{'id': r[0], 'lastRound': r[1], 'mapVersion': r[2], 'received': r[3]} for r in rows]}

    # --- bot-compatible /v1 (league.py builds the JSON) -------------------------------------

    def _combat_rows(self, where, args, limit=None):
        """ApiCombatRow list, newest match first."""
        sql = ('SELECT r.match_id, r.completed_at, r.map_version, r.team1_rounds, r.team2_rounds, '
               + ', '.join(f'p."{c}"' for c in PLAYER_COLUMNS[1:]) +
               f' FROM report_players p JOIN reports r ON r.match_id = p.match_id WHERE {where}'
               ' ORDER BY r.completed_at DESC, r.match_id DESC, p.team, p.slot')
        if limit is not None:
            sql += f' LIMIT {int(limit)}'
        out = []
        for row in self.db.execute(sql, args).fetchall():
            match = {'id': row[0], 'completedAt': row[1], 'mapVersion': row[2], 'team1Rounds': row[3],
                     'team2Rounds': row[4]}
            player = {}
            for column, value in zip(PLAYER_COLUMNS[1:], row[5:]):
                player[PLAYER_KEYS.get(column, column)] = value
            player['win'] = bool(player['win'])
            player['items'] = json.loads(player['items'] or '[]')
            out.append(league.combat_row(match, player))
        return out

    def v1_heroes(self):
        names = {}
        for hero_id, hero_name, count in self.db.execute(
                'SELECT hero_id, hero_name, COUNT(*) FROM report_players WHERE hero_id != 0 '
                'GROUP BY hero_id, hero_name').fetchall():
            best = names.get(hero_id)
            if best is None or count > best[1]:
                names[hero_id] = (hero_name or str(hero_id), count)
        heroes = sorted(({'objectId': k, 'name': v[0]} for k, v in names.items()), key=lambda h: h['name'])
        return {'leagueId': self.league_id, 'heroes': heroes}

    def v1_hero_stats(self, hero_id, games, recent_limit, top_players):
        rows = self._combat_rows('p.hero_id = ?', (hero_id,))
        if not rows:
            return None
        names = {}
        for row in rows:
            names[row['heroName']] = names.get(row['heroName'], 0) + 1
        hero = {'objectId': hero_id, 'name': max(names, key=names.get)}
        return league.hero_stats(hero, rows, self.league_id, games, recent_limit, top_players)

    def v1_match(self, match_id):
        head = self.db.execute('SELECT match_id, completed_at, map_version, team1_rounds, team2_rounds '
                               'FROM reports WHERE match_id = ?', (match_id,)).fetchone()
        if not head:
            return None
        rows = self._combat_rows('p.match_id = ?', (match_id,))
        match = {'id': head[0], 'completedAt': head[1], 'mapVersion': head[2], 'team1Rounds': head[3],
                 'team2Rounds': head[4]}
        stats = league.match_stats(dict(match, players=[]), self.league_id)
        stats['players'] = rows
        return stats

    def v1_player_matches(self, username, limit):
        username = league.normalize_username(username)
        rows = self._combat_rows('p.username = ?', (username,), max(1, min(500, limit)))
        return {'leagueId': self.league_id, 'username': username, 'games': rows}

    def v1_match_rounds(self, match_id):
        """Per-round rows of a match: round streams whose END points to this report, or the stream itself."""
        streams = [r[0] for r in self.db.execute(
            'SELECT DISTINCT stream FROM files WHERE end_match = ? OR stream = ?', (match_id, match_id)).fetchall()]
        rows = []
        for stream in streams:
            rows += self.db.execute('SELECT * FROM rounds WHERE stream = ? ORDER BY snap, round, pid',
                                    (stream,)).fetchall()
        return {'matchId': match_id, 'streams': streams, 'columns': COLUMNS, 'rows': rows}

    def v1_seasons(self):
        path = self.folder / 'seasons.json'
        if path.exists():
            try:
                data = json.loads(path.read_text(encoding='utf-8-sig'))
                return {'seasons': data.get('seasons', data) if isinstance(data, dict) else data}
            except ValueError:
                pass
        return {'seasons': []}


def query_int(query, name, default, low, high):
    try:
        return max(low, min(high, int(query.get(name, default))))
    except ValueError:
        return default


def make_handler(store, upload_key, api_token=''):
    class Handler(BaseHTTPRequestHandler):
        server_version = 'WOS2Stats/3'

        def send_json(self, payload, status=200):
            body = json.dumps(payload, ensure_ascii=False).encode('utf-8')
            self.send_response(status)
            self.send_header('Content-Type', 'application/json; charset=utf-8')
            self.send_header('Content-Length', str(len(body)))
            self.end_headers()
            self.wfile.write(body)

        def v1_get(self, path, query):
            parts = [unquote(p) for p in path.split('/') if p][1:]
            if parts == ['health']:
                return self.send_json({'ok': True, 'service': 'wos2-stats', 'version': VERSION})
            if parts == ['heroes']:
                return self.send_json(store.v1_heroes())
            if parts == ['seasons']:
                return self.send_json(store.v1_seasons())
            if len(parts) == 3 and parts[0] == 'heroes' and parts[2] == 'stats' and re.fullmatch(r'\d{1,12}', parts[1]):
                stats = store.v1_hero_stats(int(parts[1]), query_int(query, 'games', 50, 1, 1000),
                                            query_int(query, 'recentLimit', 50, 0, 500),
                                            query_int(query, 'topPlayers', 25, 0, 200))
                return self.send_json(stats) if stats else self.send_json({'error': 'Hero not found'}, 404)
            if len(parts) == 3 and parts[0] == 'matches' and re.fullmatch(r'[0-9A-Za-z_-]{1,80}', parts[1]):
                if parts[2] == 'stats':
                    stats = store.v1_match(parts[1])
                    return self.send_json(stats) if stats else self.send_json({'error': 'Match not found'}, 404)
                if parts[2] == 'rounds':
                    return self.send_json(store.v1_match_rounds(parts[1]))
            if len(parts) == 3 and parts[0] == 'players' and parts[2] == 'matches':
                return self.send_json(store.v1_player_matches(parts[1], query_int(query, 'limit', 50, 1, 500)))
            return self.send_json({'error': 'Not found'}, 404)

        def v1_post(self, path):
            if path.rstrip('/') != '/v1/matches/wos-report':
                return self.send_json({'error': 'Not found'}, 404)
            if api_token and self.headers.get('Authorization', '') != 'Bearer ' + api_token:
                return self.send_json({'error': 'Unauthorized'}, 401)
            length = int(self.headers.get('Content-Length') or 0)
            if length > REPORT_MAX_BODY:
                return self.send_json({'error': 'Payload too large'}, 413)
            wait = store.report_rate_limited(self.client_address[0])
            if wait:
                return self.send_json({'error': 'Too many requests', 'retryAfter': wait}, 429)
            try:
                body = json.loads(self.rfile.read(length).decode('utf-8'))
                text = body['reportText']
                if not isinstance(text, str) or not text:
                    raise ValueError
            except (ValueError, KeyError, TypeError, UnicodeDecodeError):
                return self.send_json({'error': 'Expected JSON {"reportText": "..."}'}, 400)
            result = store.store_file('report', text, 'v1:' + self.client_address[0])
            status = result['status']
            if status == 'rejected':
                return self.send_json({'error': result.get('error', 'Invalid report')}, 400)
            if status == 'skipped_test':
                return self.send_json({'error': 'Test or solo report'}, 400)
            if status == 'duplicate':
                return self.send_json({'error': 'Match already uploaded', 'externalId': result.get('key')}, 409)
            key = result.get('key')
            if result.get('kind') == 'rounds':
                return self.send_json({'matchId': key, 'status': 'STORED', 'externalId': key,
                                       'suggestedWinner': None, 'discordMessageUrl': None}, 201)
            return self.send_json({'matchId': key, 'status': 'COMPLETED', 'externalId': key,
                                   'suggestedWinner': result.get('suggestedWinner'), 'discordMessageUrl': None}, 201)

        def do_GET(self):
            url = urlparse(self.path)
            query = {k: v[-1] for k, v in parse_qs(url.query).items()}
            if url.path.startswith('/v1/'):
                return self.v1_get(url.path, query)
            action = query.get('action', 'health')
            try:
                limit = int(query.get('limit', '50'))
            except ValueError:
                limit = 50
            if action == 'health':
                return self.send_json({'ok': True, 'service': 'wos2-rounds', 'version': VERSION})
            if action == 'match':
                return self.send_json(store.match(query.get('id', '')))
            if action == 'player':
                return self.send_json(store.player(query.get('name', ''), limit))
            if action == 'matches':
                return self.send_json(store.matches(limit))
            return self.send_json({'ok': False, 'error': 'unknown action'})

        def do_POST(self):
            path = urlparse(self.path).path
            if path.startswith('/v1/'):
                return self.v1_post(path)
            length = int(self.headers.get('Content-Length') or 0)
            if length <= 0 or length > MAX_BODY:
                return self.send_json({'ok': False, 'error': 'body too large or empty'})
            try:
                body = json.loads(self.rfile.read(length).decode('utf-8'))
            except (ValueError, UnicodeDecodeError):
                return self.send_json({'ok': False, 'error': 'bad JSON'})
            if not isinstance(body, dict) or body.get('action') != 'upload':
                return self.send_json({'ok': False, 'error': 'unknown action'})
            if str(body.get('key', '')) != upload_key:
                return self.send_json({'ok': False, 'error': 'bad upload key'})
            files = body.get('files')
            if not isinstance(files, list) or not 1 <= len(files) <= MAX_FILES:
                return self.send_json({'ok': False, 'error': f'expected 1..{MAX_FILES} files'})
            client = str(body.get('client') or 'anonymous')[:64]
            wait = store.rate_limited(client)
            if wait:
                return self.send_json({'ok': False, 'error': 'rate_limited', 'retryAfter': wait})
            results = [store.store_file(str(f.get('name', ''))[:120], str(f.get('text', '')), client)
                       for f in files if isinstance(f, dict)]
            return self.send_json({'ok': True, 'results': results})

        def log_message(self, fmt, *args):
            sys.stderr.write('%s %s\n' % (self.log_date_time_string(), fmt % args))

    return Handler


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('--host', default='127.0.0.1')
    parser.add_argument('--port', type=int, default=8790)
    parser.add_argument('--data', default=str(Path(__file__).resolve().parents[1] / '_build/wos2-rounds-server'))
    parser.add_argument('--upload-key', default=os.environ.get('WOS2_UPLOAD_KEY', ''))
    parser.add_argument('--accept-test', action='store_true', help='also store solo / TestMode files')
    parser.add_argument('--no-raw', action='store_true', help='do not keep uploaded files on disk')
    parser.add_argument('--api-token', default=os.environ.get('WOS2_API_TOKEN', ''),
                        help='require "Authorization: Bearer <token>" for POST /v1/matches/wos-report')
    parser.add_argument('--league-id', default='wos2-own')
    args = parser.parse_args(argv)
    env_keys = os.environ.get('WOS2_KEYS')
    keys = [int(v) for v in re.split(r'[\s,;]+', env_keys.strip())] if env_keys else decoder.read_keys()
    store = Store(args.data, keys, args.accept_test, not args.no_raw, args.league_id)
    server = ThreadingHTTPServer((args.host, args.port), make_handler(store, args.upload_key, args.api_token))
    print(f'WOS2 stats server on http://{args.host}:{args.port}  data {args.data}', flush=True)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
