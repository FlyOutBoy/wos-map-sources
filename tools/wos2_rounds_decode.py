"""WOS2 RoundLog decoder (ADMIN ONLY): verifies and prints per-round damage sources and builds.

One small sealed file per round: save/WOS2_rounds_<id>_r<NN>.txt (solo/test:
WOS2_rounds_solo_r<NN>.txt, WOS2_rounds_solo_snap.txt), R87M2 like wos2_bot_decoder.js, or the
plain save/WOS2_rounds_debug.txt. Files of one match are merged by the stream id inside them.
Key fragments are read from triggers/WOS_Start/Save2.j, so they are never copied here. Also
decrypts WOS2_bot_match_*.txt (prints records only). Node.js is not required.

    python tools/wos2_rounds_decode.py                 # newest match in CustomMapData/save
    python tools/wos2_rounds_decode.py FILE|DIR ... [--json OUT.json] [--raw]
"""
from pathlib import Path
import argparse
import json
import os
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
CODEC = ROOT / 'triggers/WOS_Start/Save2.j'
SAVE_DIR = Path(os.path.expanduser('~')) / 'Documents/Warcraft III/CustomMapData/save'

MOD1 = 1000003
MOD2 = 1000033
RADIX = 87
PLAIN = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz _-.|=,:;!?/()[]{}+*@#%&'"
CIPHER = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz _-.,:;!?/()[]{}+*@#%&'<>"
BASE36 = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ'
PRELOAD_LINE_LIMIT = 259


class DecodeError(Exception):
    pass


def read_keys(path=CODEC):
    text = path.read_text(encoding='utf-8-sig')
    keys = dict(re.findall(r'constant integer WBC_(K\d) = (\d+)', text))
    if sorted(keys) != ['K0', 'K1', 'K2', 'K3', 'K4', 'K5']:
        raise DecodeError(f'Key fragments not found in {path}')
    return [int(keys[f'K{i}']) for i in range(6)]


def pos_mod(value, base):
    return value % base


def derive_keys(k):
    return {
        'a': pos_mod(k[0] + k[2] * 3 - k[4] + 17041, MOD1),
        'b': pos_mod(k[1] + k[3] * 5 + k[5] + 29011, MOD2),
        'c': pos_mod(k[4] + k[0] * 2 - k[1] + 39019, MOD1),
        'd': pos_mod(k[5] + k[2] * 2 - k[3] + 49009, MOD2),
    }


def base36_fixed4(value):
    rest = pos_mod(value, 1679616)
    divisor = 46656
    result = ''
    while divisor > 0:
        result += BASE36[rest // divisor]
        rest %= divisor
        divisor //= 36
    return result


def symbol(ch):
    code = PLAIN.find(ch) + 1
    return code if code > 0 else 1


def make_context(stream_id, k):
    context = pos_mod(k[0] + k[3] + 19081, MOD1)
    for ch in stream_id:
        context = pos_mod(context * 127 + symbol(ch) * 31 + k[2], MOD1)
    return context


def compute_mac(stream_id, cipher, seq, keys):
    a = pos_mod(keys['a'] + seq * 97 + 1103, MOD1)
    b = pos_mod(keys['b'] + seq * 193 + 2203, MOD2)

    def feed(code):
        nonlocal a, b
        a = pos_mod(a * 131 + code * 17 + (b % 997) + keys['c'], MOD1)
        b = pos_mod(b * 137 + code * 29 + a + keys['d'], MOD2)

    for ch in stream_id:
        feed(symbol(ch))
    feed(127)
    for ch in cipher:
        code = CIPHER.find(ch) + 1
        if code <= 0:
            raise DecodeError('Ciphertext contains an invalid character')
        feed(code)
    return a, b, base36_fixed4(a) + base36_fixed4(b)


def decrypt_line(cipher, seq, context, keys):
    stream = pos_mod(context + keys['b'] + seq * 389 + 71, MOD1)
    out = []
    for pos, ch in enumerate(cipher):
        value = CIPHER.find(ch)
        if value < 0:
            raise DecodeError(f'Line {seq}: invalid character')
        stream = pos_mod(stream * 109 + 1021 + pos * 17 + seq * 13, MOD1)
        index = pos_mod(value - pos_mod(stream + keys['d'], RADIX), RADIX)
        if index >= len(PLAIN):
            raise DecodeError(f'Line {seq}: incorrect key or corrupted data')
        out.append(PLAIN[index])
    return ''.join(out)


HEADER_RE = re.compile(r'WOS2E\|v=1\|id=([0-9A-Za-z_-]{1,80})\|alg=R87M2(?:\|map_version=([^|"\)\r\n]+))?')
DATA_RE = re.compile(r'D\|s=(\d+)\|c=([^|\r\n]+)\|t=([0-9A-Z]{8})')
END_RE = re.compile(r'Z\|n=(\d+)\|t=([0-9A-Z]{8})')


def decode_sealed(text, k=None):
    """Exact port of decodeWos2BotExport's container checks (any record schema)."""
    k = k or read_keys()
    keys = derive_keys(k)
    headers = list(HEADER_RE.finditer(text))
    data = list(DATA_RE.finditer(text))
    ends = list(END_RE.finditer(text))
    if len(headers) != 1:
        raise DecodeError('Expected exactly one WOS2E header')
    if len(ends) != 1:
        raise DecodeError('Expected exactly one final tag')
    if not data:
        raise DecodeError('The container has no data records')
    if headers[0].start() > data[0].start() or data[-1].start() > ends[0].start():
        raise DecodeError('Header, data records and final tag are out of order')
    stream_id = headers[0][1]
    context = make_context(stream_id, k)
    chain_a = pos_mod(keys['c'] + context + 3301, MOD1)
    chain_b = pos_mod(keys['d'] + context + 4409, MOD2)
    lines = []
    for index, entry in enumerate(data):
        seq, cipher, tag = int(entry[1]), entry[2], entry[3]
        if seq != index:
            raise DecodeError(f'Invalid sequence: expected line {index}')
        mac_a, mac_b, mac_tag = compute_mac(stream_id, cipher, seq, keys)
        if mac_tag != tag:
            raise DecodeError(f'Line {index}: invalid authentication tag')
        lines.append(decrypt_line(cipher, seq, context, keys))
        chain_a = pos_mod(chain_a * 149 + mac_a + seq * 31 + keys['a'], MOD1)
        chain_b = pos_mod(chain_b * 151 + mac_b + chain_a + seq * 47 + keys['b'], MOD2)
    if int(ends[0][1]) != len(lines):
        raise DecodeError('The file is truncated or contains extra records')
    final_a = pos_mod(chain_a * 157 + len(lines) * 53 + keys['c'], MOD1)
    final_b = pos_mod(chain_b * 163 + final_a + len(lines) * 59 + keys['d'], MOD2)
    if base36_fixed4(final_a) + base36_fixed4(final_b) != ends[0][2]:
        raise DecodeError('Invalid final file authentication tag')
    return {'id': stream_id, 'map_version': headers[0][2] or 'unknown', 'lines': lines}


def preload_strings(text):
    return re.findall(r'call Preload\( "(.*)" \)', text)


def parse_record(line):
    parts = line.split('|')
    fields = {}
    for part in parts[1:]:
        key, sep, value = part.partition('=')
        if not sep or not key:
            raise DecodeError(f'Malformed field in {parts[0]} record: {part!r}')
        if key in fields:
            raise DecodeError(f'Duplicate {key} in {parts[0]} record')
        fields[key] = value
    return parts[0], fields


def as_int(fields, key, kind):
    value = fields.get(key)
    if value is None or not re.fullmatch(r'-?\d+', value):
        raise DecodeError(f'{kind}.{key}: expected an integer, got {value!r}')
    return int(value)


def parse_sources(text, taken):
    result = []
    if not text:
        return result
    for token in text.split(','):
        source, sep, amount = token.rpartition(':')
        if not sep or not re.fullmatch(r'-?\d+', amount):
            raise DecodeError(f'Malformed source token {token!r}')
        attacker = None
        if taken:
            source, at, who = source.rpartition('@')
            if not at or not re.fullmatch(r'-?\d+', who):
                raise DecodeError(f'Malformed taken token {token!r}')
            attacker = int(who)
        result.append({'source': source, 'amount': int(amount), 'attacker': attacker})
    return result


def validate_rounds(lines, stream_id=None):
    """Schema WOS2_ROUNDS_V1 (docs/ROUNDLOG_FORMAT.md). Returns rounds with players."""
    records = [parse_record(line) for line in lines]
    if len(records) < 2 or records[0][0] != 'ID' or records[1][0] != 'INFO':
        raise DecodeError('Expected ID and INFO records')
    ident, info = records[0][1], records[1][1]
    if ident.get('format') != 'WOS2_ROUNDS_V1' or ident.get('scope') != 'ROUNDS':
        raise DecodeError('Not a WOS2_ROUNDS_V1 stream')
    if stream_id is not None and ident.get('value') != stream_id:
        raise DecodeError('ID does not match the container')
    as_int(info, 'schema', 'INFO')
    rounds, current, end = [], None, None
    for index, (kind, fields) in enumerate(records[2:], start=2):
        if end is not None:
            raise DecodeError('Records after END')
        if kind == 'ROUND':
            current = {key: as_int(fields, key, kind) for key in ('r', 't1', 't2', 'w', 'sec', 'snap')}
            current['players'] = {}
            rounds.append(current)
        elif kind in ('P', 'DMG', 'TKN'):
            if current is None or as_int(fields, 'r', kind) != current['r']:
                raise DecodeError(f'Line {index}: {kind} outside its ROUND')
            pid = as_int(fields, 'p', kind)
            if kind == 'P':
                if pid in current['players']:
                    raise DecodeError(f'Line {index}: duplicate player {pid}')
                player = {key: as_int(fields, key, kind) for key in ('tm', 'lv', 'k', 'd', 'g', 'lf')}
                player.update(hero=fields.get('h', '0'), items=fields.get('i', '').split('.'), name=fields.get('n', ''),
                              DMG=None, TKN=None)
                if len(player['items']) != 6:
                    raise DecodeError(f'Line {index}: expected 6 item slots')
                current['players'][pid] = player
                continue
            player = current['players'].get(pid)
            if player is None:
                raise DecodeError(f'Line {index}: {kind} before P of player {pid}')
            part = as_int(fields, 'c', kind)
            block = player[kind]
            if part == 0:
                if block is not None:
                    raise DecodeError(f'Line {index}: repeated {kind} block')
                block = player[kind] = {key: as_int(fields, key, kind) for key in ('n', 't', 'ph', 'mg')}
                block['sources'], block['parts'] = [], 0
            elif block is None or part != block['parts']:
                raise DecodeError(f'Line {index}: {kind} continuation out of order')
            block['parts'] = part + 1
            block['sources'] += parse_sources(fields.get('s', ''), kind == 'TKN')
        elif kind == 'END':
            end = {'match': fields.get('match'), 'rounds': as_int(fields, 'rounds', kind),
                   'overflow': as_int(fields, 'overflow', kind)}
        else:
            raise DecodeError(f'Line {index}: unknown record {kind}')
    for item in rounds:
        for pid, player in item['players'].items():
            for kind in ('DMG', 'TKN'):
                block = player[kind]
                if block is not None and len(block['sources']) != block['n']:
                    raise DecodeError(f'Round {item["r"]} player {pid}: {kind} n={block["n"]} but {len(block["sources"])} sources')
    return {'id': ident.get('value'), 'info': info, 'rounds': rounds, 'end': end}


def merge_match(parsed_files):
    """Join the per-round files of one stream. complete = END seen and rounds 1..END.rounds present."""
    if not parsed_files:
        raise DecodeError('No RoundLog files to merge')
    ids = {item['id'] for item in parsed_files}
    if len(ids) != 1:
        raise DecodeError(f'Files belong to different matches: {sorted(ids)}')
    by_key, end = {}, None
    for item in parsed_files:
        for entry in item['rounds']:
            by_key[(entry['snap'], entry['r'])] = entry  # a re-written file replaces the older copy
        end = item['end'] or end
    rounds = sorted(by_key.values(), key=lambda e: (e['snap'] > 0, e['snap'], e['r']))
    played = sorted(e['r'] for e in rounds if not e['snap'])
    missing = []
    if end:
        missing = [n for n in range(1, end['rounds'] + 1) if n not in played]
    return {'id': ids.pop(), 'info': parsed_files[0]['info'], 'rounds': rounds, 'end': end,
            'complete': bool(end) and not missing, 'missing': missing}


class Names:
    def __init__(self):
        self.tables = {}
        for kind in ('abilities', 'items', 'units'):
            path = ROOT / f'object-data/{kind}.json'
            self.tables[kind] = json.loads(path.read_text(encoding='utf-8-sig')) if path.exists() else {}

    @staticmethod
    def clean(text):
        text = re.sub(r'\|c[0-9a-fA-F]{8}|\|r', '', text or '')
        return re.sub(r'\s*\[[^\]]*Level[^\]]*\]', '', text).strip()

    def raw(self, code):
        for kind in ('items', 'units', 'abilities'):
            entry = self.tables[kind].get(code)
            if entry:
                if kind == 'abilities':
                    return self.clean(entry.get('tooltip level 1')) or entry.get('name') or code
                return entry.get('name') or code
        return code

    FIXED = {'-1': 'Attack', '-2': 'Elemental effect', '-3': 'Test setup', '-4': 'Unattributed damage',
             '-10': 'Ground fire', '-11': 'Barrel explosion', '-12': 'Train impact', '-13': 'Train explosion',
             '-14': 'Sukuna: Malevolent Shrine', '-15': 'Car explosion', '-16': 'Vending machine',
             '-17': 'Fire hydrant', '-101': 'Fire debuff', '-102': 'Water debuff', '-103': 'Lightning debuff',
             '-104': 'Vaporize', '-105': 'Overload'}

    def source(self, token):
        if token in self.FIXED:
            return self.FIXED[token]
        if token.startswith('-10') and len(token) == 4:
            return 'Electro-Charged'
        if token.startswith('u') and len(token) == 5:
            return self.raw(token[1:]) + ' damage'
        base, sep, caption = token.partition('#')
        name = self.raw(base) if len(base) == 4 else base
        return f'{name} [{caption}]' if sep else name


def report(parsed, names, out=sys.stdout):
    info = parsed['info']
    end = parsed['end']
    state = f"FINAL (match {end['match']}, {end['rounds']} rounds)" if end else 'IN PROGRESS (no END yet)'
    if parsed.get('missing'):
        state += f"  MISSING rounds {parsed['missing']}"
    print(f"RoundLog {parsed['id']}  test={info.get('test')} solo={info.get('solo')}  {state}", file=out)
    for item in parsed['rounds']:
        label = 'SNAPSHOT of round' if item['snap'] else 'Round'
        winner = {0: '-', 1: 'Team 1', 2: 'Team 2', 3: 'draw'}[item['w']] if item['w'] in (0, 1, 2, 3) else item['w']
        print(f"\n=== {label} {item['r']}  score {item['t1']}:{item['t2']}  winner {winner}  game time {item['sec'] // 60}:{item['sec'] % 60:02d}", file=out)
        for pid, player in sorted(item['players'].items()):
            items = ', '.join(names.raw(code) for code in player['items'] if code != '0') or '(empty)'
            left = ' LEFT' if player['lf'] else ''
            print(f"  P{pid} {player.get('name') or '?'}  team {player['tm']}  {names.raw(player['hero'])} lv{player['lv']}  K/D {player['k']}/{player['d']}  gold {player['g']}{left}", file=out)
            print(f"     build: {items}", file=out)
            for kind, title in (('DMG', 'dealt'), ('TKN', 'taken')):
                block = player[kind]
                if not block:
                    continue
                print(f"     {title}: {block['t']} (phys {block['ph']}, mag {block['mg']})", file=out)
                for entry in sorted(block['sources'], key=lambda e: -e['amount']):
                    share = 100.0 * entry['amount'] / block['t'] if block['t'] else 0.0
                    who = f"  from P{entry['attacker']}" if entry['attacker'] is not None else ''
                    print(f"        {entry['amount']:>8}  {share:5.1f}%  {names.source(entry['source'])}{who}", file=out)


def load(path):
    text = Path(path).read_text(encoding='utf-8', errors='replace')
    if 'WOS2E|v=1|' in text:
        container = decode_sealed(text)
        return container, True
    lines = [line for line in preload_strings(text) if re.match(r'(ID|INFO|ROUND|P|DMG|TKN|END)\|', line)]
    if not lines:
        raise DecodeError('Neither a sealed WOS2E container nor a plain RoundLog file')
    return {'id': None, 'map_version': 'plain', 'lines': lines}, False


def round_files(folder):
    return sorted((p for p in Path(folder).glob('WOS2_rounds_*.txt') if p.name != 'WOS2_rounds_debug.txt'),
                  key=lambda p: p.stat().st_mtime, reverse=True)


def newest_match(folder=SAVE_DIR):
    """Every sealed round file whose stream id equals the newest file's id."""
    files = round_files(folder)
    if not files:
        raise DecodeError(f'No WOS2_rounds_*.txt in {folder}')
    newest = decode_sealed(files[0].read_text(encoding='utf-8', errors='replace'))['id']
    group = []
    for path in files:
        try:
            if decode_sealed(path.read_text(encoding='utf-8', errors='replace'))['id'] == newest:
                group.append(path)
        except DecodeError:
            continue
    return group


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('file', nargs='*', help='round files or a folder (default: newest match in CustomMapData/save)')
    parser.add_argument('--json', type=Path, help='write the parsed rounds as JSON')
    parser.add_argument('--raw', action='store_true', help='print decrypted records only')
    args = parser.parse_args(argv)
    if hasattr(sys.stdout, 'reconfigure'):
        sys.stdout.reconfigure(encoding='utf-8', errors='replace')
    try:
        paths = []
        for item in args.file:
            item = Path(item)
            paths += newest_match(item) if item.is_dir() else [item]
        paths = paths or newest_match()
        parsed_files = []
        for path in paths:
            container, sealed = load(path)
            longest = max(len(line) for line in container['lines'])
            print(f"{path}  [{'sealed, signature OK' if sealed else 'PLAIN debug copy, not signed'}]  map {container['map_version']}  records {len(container['lines'])}, longest {longest}")
            if args.raw or not container['lines'][0].startswith('ID|') or 'WOS2_ROUNDS_V1' not in container['lines'][0]:
                print('\n'.join(container['lines']))
                continue
            parsed_files.append(validate_rounds(container['lines'], container['id']))
        if not parsed_files:
            return 0
        parsed = merge_match(parsed_files)
        report(parsed, Names())
        if args.json:
            args.json.write_text(json.dumps(parsed, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')
            print(f'\nJSON: {args.json}')
    except (DecodeError, OSError) as error:
        print(f'REJECTED: {error}')
        return 1
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
