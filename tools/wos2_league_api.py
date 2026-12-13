"""Bot-compatible statistics API used by tools/wos2_rounds_server.py.

WOS2 App reads its statistics from the ranking bot (docs/WOS2_APP_DATAFLOW.md):
    GET /v1/heroes, /v1/heroes/{objectId}/stats?scope=both&games=50&recentLimit=50&topPlayers=25,
        /v1/matches/{id}/stats, /v1/seasons
    POST /v1/matches/wos-report {"reportText": "<WOS2_bot_match_*.txt>"}
This module turns signed match reports (WOS2_BOT_V1/V2) into the same JSON. The rules were
recovered from the app's cache of real bot answers and checked on 173 real matches:
username = nickname before '#', lower case; slot = visual_slot + 1; averages, win rate and
kda use round-half-up; topPlayers = players with >= 3 games, by win rate, then games.
"""
import hashlib
import re
import uuid

import wos2_rounds_decode as decoder

REPORT_FORMATS = ('WOS2_BOT_V1', 'WOS2_BOT_V2')
TOP_MIN_GAMES = 3
PLAYER_NAMESPACE = uuid.UUID('6f1c2a5e-6a43-4c55-9d8e-5f0a1e2b3c4d')


def normalize_username(name):
    """Bot usernames: color codes removed, cut at '#', trimmed, lower case."""
    name = re.sub(r'\|c[0-9a-fA-F]{8}|\|r', '', str(name or ''), flags=re.IGNORECASE)
    return name.split('#', 1)[0].strip().lower()


def player_id(username):
    """Stable UUID per username (the bot uses its own account UUIDs)."""
    return str(uuid.uuid5(PLAYER_NAMESPACE, username))


def half_up(num, den):
    """round(num / den) with .5 rounded up, exact for integers (den > 0)."""
    if den <= 0:
        return 0
    if num >= 0:
        return (2 * num + den) // (2 * den)
    return -((-2 * num + den) // (2 * den))


def one_decimal(num, den):
    """num / den rounded half up to 0.1, as a JSON number (52.5, 100)."""
    tenths = half_up(num * 10, den)
    return tenths // 10 if tenths % 10 == 0 else tenths / 10


def kda_text(kills, deaths):
    tenths = half_up(kills * 10, max(deaths, 1))
    return str(tenths // 10) if tenths % 10 == 0 else f'{tenths // 10}.{tenths % 10}'


# --- reports -----------------------------------------------------------------------------

def _int(fields, key, kind, default=None):
    value = fields.get(key)
    if value is None and default is not None:
        return default
    return decoder.as_int(fields, key, kind)


def parse_report(lines, stream_id):
    """Validate the records of a decoded WOS2_bot_match file and return the match."""
    records = [decoder.parse_record(line) for line in lines]
    if len(records) < 3:
        raise decoder.DecodeError('The report is too short')
    kind, head = records[0]
    if kind != 'ID' or head.get('format') not in REPORT_FORMATS or head.get('scope') != 'MATCH':
        raise decoder.DecodeError('Not a WOS2 match report')
    if head.get('value') != stream_id:
        raise decoder.DecodeError('ID record does not match the container id')
    kind, end = records[-1]
    if kind != 'END' or end.get('id') != stream_id:
        raise decoder.DecodeError('Missing END record')
    matches = [f for k, f in records if k == 'MATCH']
    if len(matches) != 1:
        raise decoder.DecodeError('Expected exactly one MATCH record')
    match = matches[0]
    count = _int(match, 'players', 'MATCH')
    if not 1 <= count <= 24:
        raise decoder.DecodeError('MATCH.players out of range')
    blocks = {name: {} for name in ('PLAYER', 'STATS', 'ITEMS')}
    names = {}
    for kind, fields in records[1:-1]:
        if kind in blocks:
            n = _int(fields, 'n', kind)
            if n in blocks[kind]:
                raise decoder.DecodeError(f'Duplicate {kind} n={n}')
            blocks[kind][n] = fields
        elif kind == 'ITEM_RATE':
            names[_int(fields, 'item_id', kind)] = fields.get('item_name') or None
        elif kind != 'MATCH':
            raise decoder.DecodeError(f'Unknown record {kind}')
    for name, block in blocks.items():
        if sorted(block) != list(range(1, count + 1)):
            raise decoder.DecodeError(f'{name} records do not cover players 1..{count}')
    players = []
    for n in range(1, count + 1):
        p, s, i = blocks['PLAYER'][n], blocks['STATS'][n], blocks['ITEMS'][n]
        pid = _int(p, 'pid', 'PLAYER')
        if _int(s, 'pid', 'STATS') != pid or _int(i, 'pid', 'ITEMS') != pid:
            raise decoder.DecodeError(f'Player {n}: pid differs between records')
        items = [_int(i, f'slot{slot}', 'ITEMS') for slot in range(1, 7)]
        players.append({
            'n': n, 'pid': pid, 'name': p.get('name', ''), 'username': normalize_username(p.get('name', '')),
            'team': _int(p, 'team', 'PLAYER'), 'win': _int(p, 'win', 'PLAYER') == 1,
            'heroId': _int(p, 'hero_id', 'PLAYER'), 'heroName': p.get('hero_name') or None,
            'left': _int(p, 'left', 'PLAYER', 0) == 1,
            'slot': _int(p, 'visual_slot', 'PLAYER', -1) + 1,
            'kills': _int(s, 'kills', 'STATS'), 'deaths': _int(s, 'deaths', 'STATS'),
            'trainDeaths': _int(s, 'train_deaths', 'STATS', 0),
            'damagePhys': _int(s, 'damage_phys', 'STATS'), 'damageMagic': _int(s, 'damage_magic', 'STATS'),
            'damageTotal': _int(s, 'damage_total', 'STATS'),
            'takenPhys': _int(s, 'taken_phys', 'STATS'), 'takenMagic': _int(s, 'taken_magic', 'STATS'),
            'takenTotal': _int(s, 'taken_total', 'STATS'), 'heal': _int(s, 'heal', 'STATS'),
            'roundsPlayed': _int(s, 'rounds_played', 'STATS', 0),
            'roundWins': _int(s, 'round_wins', 'STATS', 0), 'roundLosses': _int(s, 'round_losses', 'STATS', 0),
            'items': [{'objectId': item, 'name': names.get(item)} for item in items if item],
        })
    winners = {p['team'] for p in players if p['win']}
    return {
        'id': stream_id, 'format': head['format'],
        'team1Rounds': _int(match, 'team1_rounds', 'MATCH'), 'team2Rounds': _int(match, 'team2_rounds', 'MATCH'),
        'suggestedWinner': winners.pop() if len(winners) == 1 else None,
        'players': players,
    }


def report_format(lines):
    """'report', 'rounds' or None, by the first record of a decoded container."""
    if not lines:
        return None
    kind, fields = decoder.parse_record(lines[0])
    if kind != 'ID':
        return None
    if fields.get('format') in REPORT_FORMATS:
        return 'report'
    if fields.get('format') == 'WOS2_ROUNDS_V1':
        return 'rounds'
    return None


# --- API objects (field names = WOS2 App DataMember names) ---------------------------------

def combat_row(match, player):
    """ApiCombatRow. match: {'id','completedAt','mapVersion','team1Rounds','team2Rounds'}."""
    return {
        'matchId': match['id'], 'playerId': player_id(player['username']), 'username': player['username'],
        'team': player['team'], 'slot': player['slot'], 'result': 'WIN' if player['win'] else 'LOSS',
        'completedAt': match['completedAt'], 'mapVersion': match.get('mapVersion'), 'map_version': None,
        'gameVersion': None, 'kills': player['kills'], 'deaths': player['deaths'], 'assists': None,
        'trainDeaths': player['trainDeaths'], 'train_deaths': None, 'trainDeath': None,
        'damagePhys': player['damagePhys'], 'damageMagic': player['damageMagic'],
        'damageTotal': player['damageTotal'], 'takenPhys': player['takenPhys'],
        'takenMagic': player['takenMagic'], 'takenTotal': player['takenTotal'], 'heal': player['heal'],
        'heroObjectId': player['heroId'] or None, 'heroName': player['heroName'],
        'team1Rounds': match.get('team1Rounds'), 'team2Rounds': match.get('team2Rounds'),
        'team1_rounds': None, 'team2_rounds': None, 'durationSeconds': None, 'durationMs': None,
        'items': player['items'],
    }


def match_stats(match, league_id):
    """ApiMatchStats for one stored match."""
    return {
        'matchId': match['id'], 'leagueId': league_id, 'status': 'COMPLETED', 'externalId': match['id'],
        'completedAt': match['completedAt'], 'mapVersion': match.get('mapVersion'), 'map_version': None,
        'gameVersion': None, 'team1Rounds': match.get('team1Rounds'), 'team2Rounds': match.get('team2Rounds'),
        'team1_rounds': None, 'team2_rounds': None, 'durationSeconds': None, 'durationMs': None,
        'players': [combat_row(match, p) for p in sorted(match['players'], key=lambda p: (p['team'], p['slot']))],
    }


def _sums(rows):
    n = len(rows)
    total = {key: sum(r[key] for r in rows) for key in (
        'damageTotal', 'damagePhys', 'damageMagic', 'takenTotal', 'takenPhys', 'takenMagic', 'heal',
        'kills', 'deaths')}
    wins = sum(r['result'] == 'WIN' for r in rows)
    return n, wins, total


def top_player(username, rows):
    n, wins, s = _sums(rows)
    return {
        'username': username, 'games': n, 'wins': wins, 'losses': n - wins,
        'winRatePercent': one_decimal(wins * 100, n),
        'avgDamageTotal': half_up(s['damageTotal'], n), 'avgDamagePhys': half_up(s['damagePhys'], n),
        'avgDamageMagic': half_up(s['damageMagic'], n), 'avgTakenTotal': half_up(s['takenTotal'], n),
        'avgHeal': half_up(s['heal'], n), 'kda': kda_text(s['kills'], s['deaths']),
    }


def aggregate(rows, top_limit=25):
    """ApiHeroAggregate over combat rows (newest first)."""
    n, wins, s = _sums(rows)
    per_user = {}
    for row in rows:
        per_user.setdefault(row['username'], []).append(row)
    tops = [top_player(u, r) for u, r in per_user.items() if len(r) >= TOP_MIN_GAMES]
    tops.sort(key=lambda t: (-t['winRatePercent'], -t['games'], t['username']))
    return {
        'games': n, 'wins': wins, 'losses': n - wins,
        'winRatePercent': one_decimal(wins * 100, n) if n else None,
        'avgDamageTotal': half_up(s['damageTotal'], n), 'avgDamagePhys': half_up(s['damagePhys'], n),
        'avgDamageMagic': half_up(s['damageMagic'], n), 'avgTakenTotal': half_up(s['takenTotal'], n),
        'avgTakenPhys': half_up(s['takenPhys'], n), 'avgTakenMagic': half_up(s['takenMagic'], n),
        'avgHeal': half_up(s['heal'], n), 'avgKills': half_up(s['kills'], n),
        'avgDeaths': half_up(s['deaths'], n), 'kda': kda_text(s['kills'], s['deaths']) if n else '0',
        'topPlayers': tops[:max(0, top_limit)],
    }


def hero_stats(hero, rows, league_id, games=50, recent_limit=50, top_players=25):
    """ApiHeroStats: rows = all combat rows of the hero, newest first."""
    return {
        'leagueId': league_id, 'hero': hero,
        'windows': {'all': aggregate(rows, top_players), 'last': aggregate(rows[:max(1, games)], top_players)},
        'recentGames': rows[:max(0, recent_limit)],
    }


# --- sealing (tests and fixtures only; the map writes real files) -------------------------

def seal(stream_id, records, keys, map_version='test'):
    """Build a signed container exactly like Save2.j (inverse of decode_sealed)."""
    derive = decoder.derive_keys(keys)
    context = decoder.make_context(stream_id, keys)
    chain_a = decoder.pos_mod(derive['c'] + context + 3301, decoder.MOD1)
    chain_b = decoder.pos_mod(derive['d'] + context + 4409, decoder.MOD2)
    out = [f'call Preload( "WOS2E|v=1|id={stream_id}|alg=R87M2|map_version={map_version}" )']
    for seq, line in enumerate(records):
        stream = decoder.pos_mod(context + derive['b'] + seq * 389 + 71, decoder.MOD1)
        cipher = []
        for pos, ch in enumerate(line):
            index = decoder.PLAIN.find(ch)
            if index < 0:
                raise decoder.DecodeError(f'Character {ch!r} cannot be sealed')
            stream = decoder.pos_mod(stream * 109 + 1021 + pos * 17 + seq * 13, decoder.MOD1)
            cipher.append(decoder.CIPHER[decoder.pos_mod(index + decoder.pos_mod(stream + derive['d'],
                                                                                  decoder.RADIX), decoder.RADIX)])
        cipher = ''.join(cipher)
        mac_a, mac_b, tag = decoder.compute_mac(stream_id, cipher, seq, derive)
        out.append(f'call Preload( "D|s={seq}|c={cipher}|t={tag}" )')
        chain_a = decoder.pos_mod(chain_a * 149 + mac_a + seq * 31 + derive['a'], decoder.MOD1)
        chain_b = decoder.pos_mod(chain_b * 151 + mac_b + chain_a + seq * 47 + derive['b'], decoder.MOD2)
    n = len(records)
    final_a = decoder.pos_mod(chain_a * 157 + n * 53 + derive['c'], decoder.MOD1)
    final_b = decoder.pos_mod(chain_b * 163 + final_a + n * 59 + derive['d'], decoder.MOD2)
    out.append(f'call Preload( "Z|n={n}|t={decoder.base36_fixed4(final_a)}{decoder.base36_fixed4(final_b)}" )')
    return 'function PreloadFiles takes nothing returns nothing\n' + '\n'.join(out) + '\nendfunction\n'


def report_hash(text):
    return hashlib.sha256(text.encode('utf-8')).hexdigest()
