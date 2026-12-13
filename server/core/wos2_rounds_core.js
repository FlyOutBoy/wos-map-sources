/*
 * WOS2 RoundLog — server core. No dependencies, no I/O.
 * Runs unchanged in Google Apps Script (V8), Node.js, Cloudflare Workers, Deno and browsers.
 * Port of tools/wos2_rounds_decode.py (container = same R87M2 algorithm as wos2_bot_decoder.js).
 *
 * The secret key fragments are NOT in this file: pass [K0..K5] from the server config
 * (Apps Script: Script property WOS2_KEYS; Node: environment variable). Source: Save2.j.
 *
 *   var r = WOS2Rounds.parseRoundFile(text, keys);   // throws WOS2Rounds.DecodeError
 *   r.parsed.rounds[0].players[3].DMG.sources        // [{source, amount, attacker}]
 *   var rows = WOS2Rounds.playerRows(r.parsed, r.container.mapVersion);
 *   var match = WOS2Rounds.mergeMatch([r1.parsed, r2.parsed, ...]);
 */
var WOS2Rounds = (function () {
  'use strict';

  var MOD1 = 1000003;
  var MOD2 = 1000033;
  var RADIX = 87;
  var PLAIN = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz _-.|=,:;!?/()[]{}+*@#%&'";
  var CIPHER = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz _-.,:;!?/()[]{}+*@#%&'<>";
  var BASE36 = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ';
  var VERSION = 3;

  function DecodeError(message) {
    this.name = 'DecodeError';
    this.message = message;
  }
  DecodeError.prototype = Object.create(Error.prototype);
  DecodeError.prototype.constructor = DecodeError;

  function fail(message) {
    throw new DecodeError(message);
  }

  function posMod(value, base) {
    var r = value % base;
    return r < 0 ? r + base : r;
  }

  function normalizeKeys(k) {
    if (typeof k === 'string') k = k.split(/[\s,;]+/).filter(Boolean);
    if (!k || k.length !== 6) fail('Server key fragments: expected 6 numbers K0..K5');
    return k.map(function (v) {
      var n = Number(v);
      if (!isFinite(n) || Math.floor(n) !== n) fail('Server key fragments must be integers');
      return n;
    });
  }

  function deriveKeys(k) {
    return {
      a: posMod(k[0] + k[2] * 3 - k[4] + 17041, MOD1),
      b: posMod(k[1] + k[3] * 5 + k[5] + 29011, MOD2),
      c: posMod(k[4] + k[0] * 2 - k[1] + 39019, MOD1),
      d: posMod(k[5] + k[2] * 2 - k[3] + 49009, MOD2)
    };
  }

  function base36Fixed4(value) {
    var rest = posMod(value, 1679616);
    var divisor = 46656;
    var out = '';
    while (divisor > 0) {
      out += BASE36.charAt(Math.floor(rest / divisor));
      rest = rest % divisor;
      divisor = Math.floor(divisor / 36);
    }
    return out;
  }

  function symbol(ch) {
    var code = PLAIN.indexOf(ch) + 1;
    return code > 0 ? code : 1;
  }

  function makeContext(streamId, k) {
    var context = posMod(k[0] + k[3] + 19081, MOD1);
    for (var i = 0; i < streamId.length; i++) {
      context = posMod(context * 127 + symbol(streamId.charAt(i)) * 31 + k[2], MOD1);
    }
    return context;
  }

  function computeMac(streamId, cipher, seq, keys) {
    var a = posMod(keys.a + seq * 97 + 1103, MOD1);
    var b = posMod(keys.b + seq * 193 + 2203, MOD2);
    function feed(code) {
      a = posMod(a * 131 + code * 17 + (b % 997) + keys.c, MOD1);
      b = posMod(b * 137 + code * 29 + a + keys.d, MOD2);
    }
    var i;
    for (i = 0; i < streamId.length; i++) feed(symbol(streamId.charAt(i)));
    feed(127);
    for (i = 0; i < cipher.length; i++) {
      var code = CIPHER.indexOf(cipher.charAt(i)) + 1;
      if (code <= 0) fail('Ciphertext contains an invalid character');
      feed(code);
    }
    return { a: a, b: b, tag: base36Fixed4(a) + base36Fixed4(b) };
  }

  function decryptLine(cipher, seq, context, keys) {
    var stream = posMod(context + keys.b + seq * 389 + 71, MOD1);
    var out = [];
    for (var pos = 0; pos < cipher.length; pos++) {
      var value = CIPHER.indexOf(cipher.charAt(pos));
      if (value < 0) fail('Line ' + seq + ': invalid character');
      stream = posMod(stream * 109 + 1021 + pos * 17 + seq * 13, MOD1);
      var index = posMod(value - posMod(stream + keys.d, RADIX), RADIX);
      if (index >= PLAIN.length) fail('Line ' + seq + ': incorrect key or corrupted data');
      out.push(PLAIN.charAt(index));
    }
    return out.join('');
  }

  function allMatches(re, text) {
    var out = [];
    var m;
    re.lastIndex = 0;
    while ((m = re.exec(text)) !== null) out.push(m);
    return out;
  }

  /** Verifies the signed container and returns {id, mapVersion, lines}. */
  function decodeSealed(text, keyFragments) {
    var k = normalizeKeys(keyFragments);
    var keys = deriveKeys(k);
    var headers = allMatches(/WOS2E\|v=1\|id=([0-9A-Za-z_-]{1,80})\|alg=R87M2(?:\|map_version=([^|"\)\r\n]+))?/g, text);
    var data = allMatches(/D\|s=(\d+)\|c=([^|\r\n]+)\|t=([0-9A-Z]{8})/g, text);
    var ends = allMatches(/Z\|n=(\d+)\|t=([0-9A-Z]{8})/g, text);
    if (headers.length !== 1) fail('Expected exactly one WOS2E header');
    if (ends.length !== 1) fail('Expected exactly one final tag');
    if (!data.length) fail('The container has no data records');
    if (headers[0].index > data[0].index || data[data.length - 1].index > ends[0].index) {
      fail('Header, data records and final tag are out of order');
    }
    var streamId = headers[0][1];
    var context = makeContext(streamId, k);
    var chainA = posMod(keys.c + context + 3301, MOD1);
    var chainB = posMod(keys.d + context + 4409, MOD2);
    var lines = [];
    for (var index = 0; index < data.length; index++) {
      var seq = Number(data[index][1]);
      var cipher = data[index][2];
      if (seq !== index) fail('Invalid sequence: expected line ' + index);
      var mac = computeMac(streamId, cipher, seq, keys);
      if (mac.tag !== data[index][3]) fail('Line ' + index + ': invalid authentication tag');
      lines.push(decryptLine(cipher, seq, context, keys));
      chainA = posMod(chainA * 149 + mac.a + seq * 31 + keys.a, MOD1);
      chainB = posMod(chainB * 151 + mac.b + chainA + seq * 47 + keys.b, MOD2);
    }
    if (Number(ends[0][1]) !== lines.length) fail('The file is truncated or contains extra records');
    var finalA = posMod(chainA * 157 + lines.length * 53 + keys.c, MOD1);
    var finalB = posMod(chainB * 163 + finalA + lines.length * 59 + keys.d, MOD2);
    if (base36Fixed4(finalA) + base36Fixed4(finalB) !== ends[0][2]) fail('Invalid final file authentication tag');
    return { id: streamId, mapVersion: headers[0][2] || 'unknown', lines: lines };
  }

  function parseRecord(line) {
    var parts = line.split('|');
    var fields = {};
    for (var i = 1; i < parts.length; i++) {
      var at = parts[i].indexOf('=');
      if (at <= 0) fail('Malformed field in ' + parts[0] + ' record: ' + parts[i]);
      var key = parts[i].slice(0, at);
      if (Object.prototype.hasOwnProperty.call(fields, key)) fail('Duplicate ' + key + ' in ' + parts[0] + ' record');
      fields[key] = parts[i].slice(at + 1);
    }
    return { kind: parts[0], fields: fields };
  }

  function asInt(fields, key, kind) {
    var value = fields[key];
    if (value === undefined || !/^-?\d+$/.test(value)) fail(kind + '.' + key + ': expected an integer, got ' + value);
    return Number(value);
  }

  function parseSources(text, taken) {
    var out = [];
    if (!text) return out;
    text.split(',').forEach(function (token) {
      var at = token.lastIndexOf(':');
      var amount = at >= 0 ? token.slice(at + 1) : '';
      if (at < 0 || !/^-?\d+$/.test(amount)) fail('Malformed source token ' + token);
      var source = token.slice(0, at);
      var attacker = null;
      if (taken) {
        var who = source.lastIndexOf('@');
        if (who < 0 || !/^-?\d+$/.test(source.slice(who + 1))) fail('Malformed taken token ' + token);
        attacker = Number(source.slice(who + 1));
        source = source.slice(0, who);
      }
      out.push({ source: source, amount: Number(amount), attacker: attacker });
    });
    return out;
  }

  function pick(fields, keys, kind) {
    var out = {};
    keys.forEach(function (key) { out[key] = asInt(fields, key, kind); });
    return out;
  }

  /** Schema WOS2_ROUNDS_V1 (docs/ROUNDLOG_FORMAT.md) of one file. */
  function validateRounds(lines, streamId) {
    var records = lines.map(parseRecord);
    if (records.length < 2 || records[0].kind !== 'ID' || records[1].kind !== 'INFO') fail('Expected ID and INFO records');
    var ident = records[0].fields;
    var info = records[1].fields;
    if (ident.format !== 'WOS2_ROUNDS_V1' || ident.scope !== 'ROUNDS') fail('Not a WOS2_ROUNDS_V1 stream');
    if (streamId != null && ident.value !== streamId) fail('ID does not match the container');
    asInt(info, 'schema', 'INFO');
    var rounds = [];
    var current = null;
    var end = null;
    for (var index = 2; index < records.length; index++) {
      var kind = records[index].kind;
      var fields = records[index].fields;
      if (end) fail('Records after END');
      if (kind === 'ROUND') {
        current = pick(fields, ['r', 't1', 't2', 'w', 'sec', 'snap'], kind);
        current.players = {};
        rounds.push(current);
      } else if (kind === 'P' || kind === 'DMG' || kind === 'TKN') {
        if (!current || asInt(fields, 'r', kind) !== current.r) fail('Line ' + index + ': ' + kind + ' outside its ROUND');
        var pid = asInt(fields, 'p', kind);
        if (kind === 'P') {
          if (current.players[pid]) fail('Line ' + index + ': duplicate player ' + pid);
          var player = pick(fields, ['tm', 'lv', 'k', 'd', 'g', 'lf'], kind);
          player.hero = fields.h || '0';
          player.items = (fields.i || '').split('.');
          player.name = fields.n || '';
          player.DMG = null;
          player.TKN = null;
          if (player.items.length !== 6) fail('Line ' + index + ': expected 6 item slots');
          current.players[pid] = player;
          continue;
        }
        var owner = current.players[pid];
        if (!owner) fail('Line ' + index + ': ' + kind + ' before P of player ' + pid);
        var part = asInt(fields, 'c', kind);
        var block = owner[kind];
        if (part === 0) {
          if (block) fail('Line ' + index + ': repeated ' + kind + ' block');
          block = owner[kind] = pick(fields, ['n', 't', 'ph', 'mg'], kind);
          block.sources = [];
          block.parts = 0;
        } else if (!block || part !== block.parts) {
          fail('Line ' + index + ': ' + kind + ' continuation out of order');
        }
        block.parts = part + 1;
        block.sources = block.sources.concat(parseSources(fields.s || '', kind === 'TKN'));
      } else if (kind === 'END') {
        end = { match: fields.match, rounds: asInt(fields, 'rounds', kind), overflow: asInt(fields, 'overflow', kind) };
      } else {
        fail('Line ' + index + ': unknown record ' + kind);
      }
    }
    rounds.forEach(function (item) {
      Object.keys(item.players).forEach(function (pid) {
        ['DMG', 'TKN'].forEach(function (kind) {
          var block = item.players[pid][kind];
          if (block && block.sources.length !== block.n) {
            fail('Round ' + item.r + ' player ' + pid + ': ' + kind + ' n=' + block.n + ' but ' + block.sources.length + ' sources');
          }
        });
      });
    });
    return { id: ident.value, info: info, rounds: rounds, end: end };
  }

  /** decode + validate one uploaded file. */
  function parseRoundFile(text, keyFragments) {
    var container = decodeSealed(String(text || ''), keyFragments);
    return { container: container, parsed: validateRounds(container.lines, container.id) };
  }

  /** Stable storage key of one file: "<stream>:r03" or "<stream>:s2". */
  function fileKey(parsed) {
    var first = parsed.rounds[0];
    if (!first) fail('The file has no ROUND record');
    return parsed.id + ':' + (first.snap ? 's' + first.snap : 'r' + (first.r < 10 ? '0' : '') + first.r);
  }

  function isTestFile(parsed) {
    return parsed.info.test === '1' || parsed.info.solo === '1';
  }

  /** Join the files of one stream; complete = END seen and rounds 1..END.rounds present. */
  function mergeMatch(parsedFiles) {
    if (!parsedFiles.length) fail('No RoundLog files to merge');
    var id = parsedFiles[0].id;
    var byKey = {};
    var end = null;
    parsedFiles.forEach(function (item) {
      if (item.id !== id) fail('Files belong to different matches');
      item.rounds.forEach(function (entry) { byKey[entry.snap + ':' + entry.r] = entry; });
      end = item.end || end;
    });
    var rounds = Object.keys(byKey).map(function (key) { return byKey[key]; });
    rounds.sort(function (x, y) {
      return ((x.snap > 0) - (y.snap > 0)) || (x.snap - y.snap) || (x.r - y.r);
    });
    var played = rounds.filter(function (e) { return !e.snap; }).map(function (e) { return e.r; });
    var missing = [];
    if (end) {
      for (var n = 1; n <= end.rounds; n++) if (played.indexOf(n) < 0) missing.push(n);
    }
    return { id: id, info: parsedFiles[0].info, rounds: rounds, end: end, complete: !!end && !missing.length, missing: missing };
  }

  function sourcesText(block, taken) {
    if (!block) return '';
    return block.sources.map(function (e) {
      return e.source + (taken ? '@' + e.attacker : '') + ':' + e.amount;
    }).join(',');
  }

  var ROW_COLUMNS = ['stream', 'round', 'snap', 'sec', 'winner', 't1', 't2', 'pid', 'name', 'team', 'hero', 'level',
    'kills', 'deaths', 'gold', 'left', 'items', 'dealt', 'dealt_phys', 'dealt_mag', 'taken', 'taken_phys',
    'taken_mag', 'dealt_sources', 'taken_sources', 'map_version'];

  /** One flat row per player per round (for a sheet / SQL table). */
  function playerRows(parsed, mapVersion) {
    var rows = [];
    parsed.rounds.forEach(function (item) {
      Object.keys(item.players).map(Number).sort(function (a, b) { return a - b; }).forEach(function (pid) {
        var p = item.players[pid];
        var dealt = p.DMG || { t: 0, ph: 0, mg: 0 };
        var taken = p.TKN || { t: 0, ph: 0, mg: 0 };
        rows.push([parsed.id, item.r, item.snap, item.sec, item.w, item.t1, item.t2, pid, p.name, p.tm, p.hero, p.lv,
          p.k, p.d, p.g, p.lf, p.items.join('.'), dealt.t, dealt.ph, dealt.mg, taken.t, taken.ph, taken.mg,
          sourcesText(p.DMG, false), sourcesText(p.TKN, true), mapVersion || '']);
      });
    });
    return rows;
  }

  // --- Bot-compatible API (same JSON as the ranking bot that WOS2 App reads) -----------------
  // Port of tools/wos2_league_api.py; rules checked on real bot answers (docs/WOS2_APP_DATAFLOW.md).

  var REPORT_FORMATS = { WOS2_BOT_V1: true, WOS2_BOT_V2: true };
  var TOP_MIN_GAMES = 3;
  var PLAYER_NAMESPACE = '6f1c2a5e6a434c559d8e5f0a1e2b3c4d';

  function utf8Bytes(text) {
    var out = [];
    var encoded = unescape(encodeURIComponent(text));
    for (var i = 0; i < encoded.length; i++) out.push(encoded.charCodeAt(i));
    return out;
  }

  function sha1(bytes) {
    var h = [0x67452301, 0xEFCDAB89, 0x98BADCFE, 0x10325476, 0xC3D2E1F0];
    var msg = bytes.slice();
    var bitLength = bytes.length * 8;
    msg.push(0x80);
    while (msg.length % 64 !== 56) msg.push(0);
    for (var s = 7; s >= 0; s--) msg.push(s >= 4 ? 0 : (bitLength >>> (s * 8)) & 0xff);
    var w = new Array(80);
    for (var block = 0; block < msg.length; block += 64) {
      for (var t = 0; t < 16; t++) {
        w[t] = ((msg[block + t * 4] << 24) | (msg[block + t * 4 + 1] << 16) | (msg[block + t * 4 + 2] << 8) | msg[block + t * 4 + 3]) >>> 0;
      }
      for (t = 16; t < 80; t++) {
        var x = w[t - 3] ^ w[t - 8] ^ w[t - 14] ^ w[t - 16];
        w[t] = ((x << 1) | (x >>> 31)) >>> 0;
      }
      var a = h[0], b = h[1], c = h[2], d = h[3], e = h[4];
      for (t = 0; t < 80; t++) {
        var f, k;
        if (t < 20) { f = (b & c) | (~b & d); k = 0x5A827999; }
        else if (t < 40) { f = b ^ c ^ d; k = 0x6ED9EBA1; }
        else if (t < 60) { f = (b & c) | (b & d) | (c & d); k = 0x8F1BBCDC; }
        else { f = b ^ c ^ d; k = 0xCA62C1D6; }
        var temp = (((a << 5) | (a >>> 27)) + f + e + k + w[t]) >>> 0;
        e = d; d = c; c = ((b << 30) | (b >>> 2)) >>> 0; b = a; a = temp;
      }
      h[0] = (h[0] + a) >>> 0; h[1] = (h[1] + b) >>> 0; h[2] = (h[2] + c) >>> 0;
      h[3] = (h[3] + d) >>> 0; h[4] = (h[4] + e) >>> 0;
    }
    var out = [];
    h.forEach(function (word) { out.push(word >>> 24, (word >>> 16) & 0xff, (word >>> 8) & 0xff, word & 0xff); });
    return out;
  }

  function normalizeUsername(name) {
    var text = String(name || '').replace(/\|c[0-9a-fA-F]{8}|\|r/gi, '');
    return text.split('#')[0].trim().toLowerCase();
  }

  /** Stable UUID v5 per username (Python: uuid.uuid5(PLAYER_NAMESPACE, username)). */
  function playerId(username) {
    var bytes = [];
    for (var i = 0; i < 32; i += 2) bytes.push(parseInt(PLAYER_NAMESPACE.substr(i, 2), 16));
    var hash = sha1(bytes.concat(utf8Bytes(username))).slice(0, 16);
    hash[6] = (hash[6] & 0x0f) | 0x50;
    hash[8] = (hash[8] & 0x3f) | 0x80;
    var hex = hash.map(function (v) { return (v < 16 ? '0' : '') + v.toString(16); }).join('');
    return hex.substr(0, 8) + '-' + hex.substr(8, 4) + '-' + hex.substr(12, 4) + '-' + hex.substr(16, 4) + '-' + hex.substr(20);
  }

  function halfUp(num, den) {
    if (den <= 0) return 0;
    if (num >= 0) return Math.floor((2 * num + den) / (2 * den));
    return -Math.floor((-2 * num + den) / (2 * den));
  }

  function oneDecimal(num, den) {
    var tenths = halfUp(num * 10, den);
    return tenths % 10 === 0 ? tenths / 10 : Number((tenths / 10).toFixed(1));
  }

  function kdaText(kills, deaths) {
    var tenths = halfUp(kills * 10, Math.max(deaths, 1));
    return tenths % 10 === 0 ? String(tenths / 10) : Math.floor(tenths / 10) + '.' + (tenths % 10);
  }

  function intOr(fields, key, kind, fallback) {
    if (fields[key] === undefined && fallback !== undefined) return fallback;
    return asInt(fields, key, kind);
  }

  function reportFormat(lines) {
    if (!lines || !lines.length) return null;
    var head = parseRecord(lines[0]);
    if (head.kind !== 'ID') return null;
    if (REPORT_FORMATS[head.fields.format]) return 'report';
    if (head.fields.format === 'WOS2_ROUNDS_V1') return 'rounds';
    return null;
  }

  /** Validated match of a decoded WOS2_bot_match file (Python: parse_report). */
  function parseReport(lines, streamId) {
    var records = lines.map(parseRecord);
    if (records.length < 3) fail('The report is too short');
    var head = records[0];
    if (head.kind !== 'ID' || !REPORT_FORMATS[head.fields.format] || head.fields.scope !== 'MATCH') fail('Not a WOS2 match report');
    if (head.fields.value !== streamId) fail('ID record does not match the container id');
    var last = records[records.length - 1];
    if (last.kind !== 'END' || last.fields.id !== streamId) fail('Missing END record');
    var matches = records.filter(function (r) { return r.kind === 'MATCH'; });
    if (matches.length !== 1) fail('Expected exactly one MATCH record');
    var match = matches[0].fields;
    var count = asInt(match, 'players', 'MATCH');
    if (count < 1 || count > 24) fail('MATCH.players out of range');
    var blocks = { PLAYER: {}, STATS: {}, ITEMS: {} };
    var names = {};
    records.slice(1, -1).forEach(function (r) {
      if (blocks[r.kind]) {
        var n = asInt(r.fields, 'n', r.kind);
        if (blocks[r.kind][n]) fail('Duplicate ' + r.kind + ' n=' + n);
        blocks[r.kind][n] = r.fields;
      } else if (r.kind === 'ITEM_RATE') {
        names[asInt(r.fields, 'item_id', r.kind)] = r.fields.item_name || null;
      } else if (r.kind !== 'MATCH') {
        fail('Unknown record ' + r.kind);
      }
    });
    Object.keys(blocks).forEach(function (kind) {
      var keys = Object.keys(blocks[kind]);
      if (keys.length !== count) fail(kind + ' records do not cover players 1..' + count);
      for (var n = 1; n <= count; n++) if (!blocks[kind][n]) fail(kind + ' records do not cover players 1..' + count);
    });
    var players = [];
    for (var n = 1; n <= count; n++) {
      var p = blocks.PLAYER[n], s = blocks.STATS[n], it = blocks.ITEMS[n];
      var pid = asInt(p, 'pid', 'PLAYER');
      if (asInt(s, 'pid', 'STATS') !== pid || asInt(it, 'pid', 'ITEMS') !== pid) fail('Player ' + n + ': pid differs between records');
      var items = [];
      for (var slot = 1; slot <= 6; slot++) {
        var item = asInt(it, 'slot' + slot, 'ITEMS');
        if (item) items.push({ objectId: item, name: names[item] === undefined ? null : names[item] });
      }
      players.push({
        n: n, pid: pid, name: p.name || '', username: normalizeUsername(p.name || ''),
        team: asInt(p, 'team', 'PLAYER'), win: asInt(p, 'win', 'PLAYER') === 1,
        heroId: asInt(p, 'hero_id', 'PLAYER'), heroName: p.hero_name || null,
        left: intOr(p, 'left', 'PLAYER', 0) === 1, slot: intOr(p, 'visual_slot', 'PLAYER', -1) + 1,
        kills: asInt(s, 'kills', 'STATS'), deaths: asInt(s, 'deaths', 'STATS'),
        trainDeaths: intOr(s, 'train_deaths', 'STATS', 0),
        damagePhys: asInt(s, 'damage_phys', 'STATS'), damageMagic: asInt(s, 'damage_magic', 'STATS'),
        damageTotal: asInt(s, 'damage_total', 'STATS'),
        takenPhys: asInt(s, 'taken_phys', 'STATS'), takenMagic: asInt(s, 'taken_magic', 'STATS'),
        takenTotal: asInt(s, 'taken_total', 'STATS'), heal: asInt(s, 'heal', 'STATS'),
        roundsPlayed: intOr(s, 'rounds_played', 'STATS', 0),
        roundWins: intOr(s, 'round_wins', 'STATS', 0), roundLosses: intOr(s, 'round_losses', 'STATS', 0),
        items: items
      });
    }
    var winners = {};
    players.forEach(function (pl) { if (pl.win) winners[pl.team] = true; });
    var winnerTeams = Object.keys(winners);
    return {
      id: streamId, format: head.fields.format,
      team1Rounds: asInt(match, 'team1_rounds', 'MATCH'), team2Rounds: asInt(match, 'team2_rounds', 'MATCH'),
      suggestedWinner: winnerTeams.length === 1 ? Number(winnerTeams[0]) : null,
      players: players
    };
  }

  /** ApiCombatRow; match = {id, completedAt, mapVersion, team1Rounds, team2Rounds}. */
  function combatRow(match, p) {
    return {
      matchId: match.id, playerId: playerId(p.username), username: p.username, team: p.team, slot: p.slot,
      result: p.win ? 'WIN' : 'LOSS', completedAt: match.completedAt,
      mapVersion: match.mapVersion === undefined ? null : match.mapVersion, map_version: null, gameVersion: null,
      kills: p.kills, deaths: p.deaths, assists: null, trainDeaths: p.trainDeaths, train_deaths: null, trainDeath: null,
      damagePhys: p.damagePhys, damageMagic: p.damageMagic, damageTotal: p.damageTotal,
      takenPhys: p.takenPhys, takenMagic: p.takenMagic, takenTotal: p.takenTotal, heal: p.heal,
      heroObjectId: p.heroId || null, heroName: p.heroName,
      team1Rounds: match.team1Rounds === undefined ? null : match.team1Rounds,
      team2Rounds: match.team2Rounds === undefined ? null : match.team2Rounds,
      team1_rounds: null, team2_rounds: null, durationSeconds: null, durationMs: null, items: p.items
    };
  }

  function matchStats(match, leagueId) {
    var players = match.players.slice().sort(function (a, b) { return a.team - b.team || a.slot - b.slot; });
    return {
      matchId: match.id, leagueId: leagueId, status: 'COMPLETED', externalId: match.id,
      completedAt: match.completedAt, mapVersion: match.mapVersion === undefined ? null : match.mapVersion,
      map_version: null, gameVersion: null,
      team1Rounds: match.team1Rounds === undefined ? null : match.team1Rounds,
      team2Rounds: match.team2Rounds === undefined ? null : match.team2Rounds,
      team1_rounds: null, team2_rounds: null, durationSeconds: null, durationMs: null,
      players: players.map(function (p) { return combatRow(match, p); })
    };
  }

  var SUM_KEYS = ['damageTotal', 'damagePhys', 'damageMagic', 'takenTotal', 'takenPhys', 'takenMagic', 'heal', 'kills', 'deaths'];

  function sums(rows) {
    var total = {};
    SUM_KEYS.forEach(function (k) { total[k] = 0; });
    var wins = 0;
    rows.forEach(function (r) {
      SUM_KEYS.forEach(function (k) { total[k] += r[k]; });
      if (r.result === 'WIN') wins++;
    });
    return { n: rows.length, wins: wins, s: total };
  }

  function topPlayer(username, rows) {
    var t = sums(rows), n = t.n, s = t.s;
    return {
      username: username, games: n, wins: t.wins, losses: n - t.wins, winRatePercent: oneDecimal(t.wins * 100, n),
      avgDamageTotal: halfUp(s.damageTotal, n), avgDamagePhys: halfUp(s.damagePhys, n),
      avgDamageMagic: halfUp(s.damageMagic, n), avgTakenTotal: halfUp(s.takenTotal, n),
      avgHeal: halfUp(s.heal, n), kda: kdaText(s.kills, s.deaths)
    };
  }

  /** ApiHeroAggregate over combat rows (newest first). */
  function aggregate(rows, topLimit) {
    var t = sums(rows), n = t.n, s = t.s;
    var perUser = {}, order = [];
    rows.forEach(function (r) {
      if (!perUser[r.username]) { perUser[r.username] = []; order.push(r.username); }
      perUser[r.username].push(r);
    });
    var tops = order.filter(function (u) { return perUser[u].length >= TOP_MIN_GAMES; })
      .map(function (u) { return topPlayer(u, perUser[u]); });
    tops.sort(function (a, b) {
      return b.winRatePercent - a.winRatePercent || b.games - a.games || (a.username < b.username ? -1 : a.username > b.username ? 1 : 0);
    });
    return {
      games: n, wins: t.wins, losses: n - t.wins, winRatePercent: n ? oneDecimal(t.wins * 100, n) : null,
      avgDamageTotal: halfUp(s.damageTotal, n), avgDamagePhys: halfUp(s.damagePhys, n),
      avgDamageMagic: halfUp(s.damageMagic, n), avgTakenTotal: halfUp(s.takenTotal, n),
      avgTakenPhys: halfUp(s.takenPhys, n), avgTakenMagic: halfUp(s.takenMagic, n),
      avgHeal: halfUp(s.heal, n), avgKills: halfUp(s.kills, n), avgDeaths: halfUp(s.deaths, n),
      kda: n ? kdaText(s.kills, s.deaths) : '0',
      topPlayers: tops.slice(0, Math.max(0, topLimit === undefined ? 25 : topLimit))
    };
  }

  /** ApiHeroStats: rows = all combat rows of the hero, newest first. */
  function heroStats(hero, rows, leagueId, games, recentLimit, topPlayers) {
    games = games === undefined ? 50 : games;
    recentLimit = recentLimit === undefined ? 50 : recentLimit;
    return {
      leagueId: leagueId, hero: hero,
      windows: { all: aggregate(rows, topPlayers), last: aggregate(rows.slice(0, Math.max(1, games)), topPlayers) },
      recentGames: rows.slice(0, Math.max(0, recentLimit))
    };
  }

  return {
    VERSION: VERSION,
    DecodeError: DecodeError,
    decodeSealed: decodeSealed,
    validateRounds: validateRounds,
    parseRoundFile: parseRoundFile,
    fileKey: fileKey,
    isTestFile: isTestFile,
    mergeMatch: mergeMatch,
    playerRows: playerRows,
    ROW_COLUMNS: ROW_COLUMNS,
    normalizeUsername: normalizeUsername,
    playerId: playerId,
    halfUp: halfUp,
    kdaText: kdaText,
    reportFormat: reportFormat,
    parseReport: parseReport,
    combatRow: combatRow,
    matchStats: matchStats,
    aggregate: aggregate,
    heroStats: heroStats
  };
})();

if (typeof module !== 'undefined' && module.exports) {
  module.exports = WOS2Rounds;
}
