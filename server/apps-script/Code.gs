/**
 * WOS2 stats server — Google Apps Script adapter (Sheets + Drive). Contract: server/README.md.
 * Files of the Apps Script project:
 *   Core.gs  = copy of server/core/wos2_rounds_core.js (unchanged)
 *   Code.gs  = this file
 *
 * Bot-compatible reading API (same JSON as the ranking bot; WOS2 App classes read it):
 *   <url>/v1/heroes, <url>/v1/heroes/<objectId>/stats?games=50&recentLimit=50&topPlayers=25,
 *   <url>/v1/matches/<id>/stats, <url>/v1/seasons, <url>/v1/players/<username>/matches
 *   (<url> = the /exec link). Apps Script cannot set HTTP status codes or read headers, so errors
 *   come as 200 + {"error": ..., "httpStatus": 404}, and POST <url>/v1/matches/wos-report works
 *   for our uploader-style clients only (WOS2 App's own upload expects 201/409 without redirects).
 *
 * Script properties (Project Settings -> Script properties):
 *   WOS2_KEYS      "K0,K1,K2,K3,K4,K5" from triggers/WOS_Start/Save2.j  (SECRET, never in code)
 *   UPLOAD_KEY     same string as "uploadKey" in the uploader config (keeps random bots away;
 *                  it ships to players, so the real protection is the signature)
 *   ACCEPT_TEST    "1" = also store solo / TestMode files (default: skipped)
 *   STORE_RAW      "1" = keep each uploaded file in Drive (default "1")
 *   SPREADSHEET_ID, RAW_FOLDER_ID  — filled by setup()
 *
 * Deploy: run setup() once, then Deploy -> New deployment -> Web app,
 *   Execute as: Me, Who has access: Anyone. Put the /exec URL into the uploader config.
 */

var RATE_LIMIT_SECONDS = 60;   // one upload per client per minute (the uploader also waits)
var MAX_BODY_CHARS = 1500000;  // ~1.5 MB per request
var MAX_FILES = 40;
var REPORTS_PER_MINUTE = 60;   // POST /v1/matches/wos-report, whole server
var LEAGUE_ID = 'wos2-own';
var PLAYER_COLUMNS = ['match_id', 'completed_at', 'map_version', 'team1_rounds', 'team2_rounds', 'pid', 'username',
  'name', 'team', 'slot', 'win', 'hero_id', 'hero_name', 'left', 'kills', 'deaths', 'train_deaths', 'damage_phys',
  'damage_magic', 'damage_total', 'taken_phys', 'taken_magic', 'taken_total', 'heal', 'rounds_played', 'round_wins',
  'round_losses', 'items'];
var PLAYER_KEYS = { hero_id: 'heroId', hero_name: 'heroName', train_deaths: 'trainDeaths', damage_phys: 'damagePhys',
  damage_magic: 'damageMagic', damage_total: 'damageTotal', taken_phys: 'takenPhys', taken_magic: 'takenMagic',
  taken_total: 'takenTotal', rounds_played: 'roundsPlayed', round_wins: 'roundWins', round_losses: 'roundLosses' };

function setup() {
  var props = PropertiesService.getScriptProperties();
  if (!props.getProperty('SPREADSHEET_ID')) {
    props.setProperty('SPREADSHEET_ID', SpreadsheetApp.create('WOS2 RoundLog').getId());
  }
  if (!props.getProperty('RAW_FOLDER_ID')) {
    props.setProperty('RAW_FOLDER_ID', DriveApp.createFolder('WOS2 RoundLog raw').getId());
  }
  if (!props.getProperty('STORE_RAW')) props.setProperty('STORE_RAW', '1');
  if (!props.getProperty('ACCEPT_TEST')) props.setProperty('ACCEPT_TEST', '0');
  sheets_();
  Logger.log('Spreadsheet: ' + book_().getUrl());
  Logger.log('Set WOS2_KEYS and UPLOAD_KEY in Script properties, then deploy as a web app.');
}

function doGet(e) {
  var p = (e && e.parameter) || {};
  try {
    var path = String((e && e.pathInfo) || '');
    if (path.indexOf('v1/') === 0) return json_(v1Get_(path.split('/').slice(1).map(decodeURIComponent), p));
    switch (p.action || 'health') {
      case 'health':
        return json_({ ok: true, service: 'wos2-rounds', version: WOS2Rounds.VERSION });
      case 'match':
        return json_(matchView_(String(p.id || '')));
      case 'player':
        return json_(playerView_(String(p.name || ''), Number(p.limit || 50)));
      case 'matches':
        return json_(recentMatches_(Number(p.limit || 20)));
      default:
        return json_({ ok: false, error: 'unknown action' });
    }
  } catch (err) {
    return json_({ ok: false, error: String(err && err.message || err) });
  }
}

function doPost(e) {
  var text = (e && e.postData && e.postData.contents) || '';
  if (text.length > MAX_BODY_CHARS) return json_({ ok: false, error: 'body too large' });
  var body;
  try {
    body = JSON.parse(text);
  } catch (err) {
    return json_({ ok: false, error: 'bad JSON' });
  }
  var props = PropertiesService.getScriptProperties();
  if (String((e && e.pathInfo) || '') === 'v1/matches/wos-report') return json_(v1Report_(body, props));
  if (!body || body.action !== 'upload') return json_({ ok: false, error: 'unknown action' });
  if (String(body.key || '') !== String(props.getProperty('UPLOAD_KEY') || '')) return json_({ ok: false, error: 'bad upload key' });
  var files = Array.isArray(body.files) ? body.files : [];
  if (!files.length || files.length > MAX_FILES) return json_({ ok: false, error: 'expected 1..' + MAX_FILES + ' files' });

  var client = String(body.client || 'anonymous').slice(0, 64);
  var cache = CacheService.getScriptCache();
  if (cache.get('rl:' + client)) return json_({ ok: false, error: 'rate_limited', retryAfter: RATE_LIMIT_SECONDS });
  cache.put('rl:' + client, '1', RATE_LIMIT_SECONDS);

  var keys = props.getProperty('WOS2_KEYS');
  var acceptTest = props.getProperty('ACCEPT_TEST') === '1';
  var storeRaw = props.getProperty('STORE_RAW') !== '0';
  var lock = LockService.getScriptLock();
  lock.waitLock(25000);
  try {
    var s = sheets_();
    var results = files.map(function (file) {
      return storeFile_(s, file, keys, client, acceptTest, storeRaw);
    });
    return json_({ ok: true, results: results });
  } finally {
    lock.releaseLock();
  }
}

/** Any signed file: match report (WOS2_BOT_V1/V2) or RoundLog file (WOS2_ROUNDS_V1). */
function storeFile_(s, file, keys, client, acceptTest, storeRaw) {
  var name = String(file && file.name || '').slice(0, 120);
  var text = String(file && file.text || '');
  var container;
  try {
    container = WOS2Rounds.decodeSealed(text, keys);
  } catch (err) {
    return { name: name, status: 'rejected', error: String(err && err.message || err) };
  }
  var kind = WOS2Rounds.reportFormat(container.lines);
  if (kind === 'report') return storeReport_(s, name, text, container, client, acceptTest, storeRaw);
  if (kind === 'rounds') return storeRounds_(s, name, text, container, client, acceptTest, storeRaw);
  return { name: name, status: 'rejected', error: 'Unknown file format' };
}

function storeReport_(s, name, text, container, client, acceptTest, storeRaw) {
  var result = { name: name, kind: 'report', key: container.id };
  try {
    var match = WOS2Rounds.parseReport(container.lines, container.id);
    if (!acceptTest && match.players.length < 2) {
      result.status = 'skipped_test';
      return result;
    }
    if (s.reports.getRange('A:A').createTextFinder(match.id).matchEntireCell(true).findNext()) {
      result.status = 'duplicate';
      return result;
    }
    var completedAt = new Date().toISOString();
    var version = container.mapVersion === 'unknown' ? '' : container.mapVersion;
    var rows = match.players.map(function (p) {
      var values = { match_id: match.id, completed_at: completedAt, map_version: version,
        team1_rounds: match.team1Rounds, team2_rounds: match.team2Rounds, items: JSON.stringify(p.items) };
      PLAYER_COLUMNS.forEach(function (column) {
        if (values[column] !== undefined) return;
        var value = p[PLAYER_KEYS[column] || column];
        values[column] = value === true ? 1 : value === false ? 0 : value;
      });
      return PLAYER_COLUMNS.map(function (column) { return values[column]; });
    });
    s.players.getRange(s.players.getLastRow() + 1, 1, rows.length, PLAYER_COLUMNS.length).setValues(rows);
    var rawId = '';
    if (storeRaw) {
      var folder = DriveApp.getFolderById(PropertiesService.getScriptProperties().getProperty('RAW_FOLDER_ID'));
      rawId = folder.createFile('match_' + match.id + '.txt', text, MimeType.PLAIN_TEXT).getId();
    }
    s.reports.appendRow([match.id, completedAt, client, version, match.format, match.team1Rounds, match.team2Rounds,
      match.players.length, match.suggestedWinner === null ? '' : match.suggestedWinner, rawId]);
    result.status = 'stored';
    result.players = match.players.length;
    result.suggestedWinner = match.suggestedWinner;
  } catch (err) {
    result.status = 'rejected';
    result.error = String(err && err.message || err);
  }
  return result;
}

function storeRounds_(s, name, text, container, client, acceptTest, storeRaw) {
  var result = { name: name, kind: 'rounds' };
  try {
    var r = { container: container, parsed: WOS2Rounds.validateRounds(container.lines, container.id) };
    var key = WOS2Rounds.fileKey(r.parsed);
    result.key = key;
    if (!acceptTest && WOS2Rounds.isTestFile(r.parsed)) {
      result.status = 'skipped_test';
      return result;
    }
    if (s.files.getRange('A:A').createTextFinder(key).matchEntireCell(true).findNext()) {
      result.status = 'duplicate';
      return result;
    }
    var rows = WOS2Rounds.playerRows(r.parsed, r.container.mapVersion);
    if (rows.length) {
      s.rounds.getRange(s.rounds.getLastRow() + 1, 1, rows.length, rows[0].length).setValues(rows);
    }
    var rawId = '';
    if (storeRaw) {
      var folder = DriveApp.getFolderById(PropertiesService.getScriptProperties().getProperty('RAW_FOLDER_ID'));
      rawId = folder.createFile(key.replace(/:/g, '_') + '.txt', text, MimeType.PLAIN_TEXT).getId();
    }
    var first = r.parsed.rounds[0];
    var end = r.parsed.end;
    s.files.appendRow([key, r.parsed.id, first.r, first.snap, r.container.mapVersion, new Date(), client,
      rows.length, end ? end.rounds : '', end ? end.match : '', rawId]);
    result.status = 'stored';
    result.players = rows.length;
  } catch (err) {
    result.status = 'rejected';
    result.error = String(err && err.message || err);
  }
  return result;
}

// --- bot-compatible /v1 --------------------------------------------------------------------

function v1Report_(body, props) {
  var text = body && body.reportText;
  if (typeof text !== 'string' || !text) return { error: 'Expected JSON {"reportText": "..."}', httpStatus: 400 };
  if (text.length > (1 << 20)) return { error: 'Payload too large', httpStatus: 413 };
  var cache = CacheService.getScriptCache();
  var minute = 'v1rate:' + Math.floor(Date.now() / 60000);
  var used = Number(cache.get(minute) || 0);
  if (used >= REPORTS_PER_MINUTE) return { error: 'Too many requests', httpStatus: 429 };
  cache.put(minute, String(used + 1), 120);
  var lock = LockService.getScriptLock();
  lock.waitLock(25000);
  try {
    var r = storeFile_(sheets_(), { name: 'report', text: text }, props.getProperty('WOS2_KEYS'), 'v1',
      props.getProperty('ACCEPT_TEST') === '1', props.getProperty('STORE_RAW') !== '0');
    if (r.status === 'rejected') return { error: r.error || 'Invalid report', httpStatus: 400 };
    if (r.status === 'skipped_test') return { error: 'Test or solo report', httpStatus: 400 };
    if (r.status === 'duplicate') return { error: 'Match already uploaded', externalId: r.key, httpStatus: 409 };
    return { matchId: r.key, status: r.kind === 'rounds' ? 'STORED' : 'COMPLETED', externalId: r.key,
      suggestedWinner: r.suggestedWinner === undefined ? null : r.suggestedWinner, discordMessageUrl: null, httpStatus: 201 };
  } finally {
    lock.releaseLock();
  }
}

function v1Get_(parts, p) {
  function num(name, fallback, low, high) {
    var value = parseInt(p[name], 10);
    return isNaN(value) ? fallback : Math.max(low, Math.min(high, value));
  }
  if (parts.length === 1 && parts[0] === 'health') return { ok: true, service: 'wos2-stats', version: WOS2Rounds.VERSION };
  if (parts.length === 1 && parts[0] === 'seasons') {
    var seasons = PropertiesService.getScriptProperties().getProperty('SEASONS_JSON');
    return { seasons: seasons ? JSON.parse(seasons) : [] };
  }
  var rows = combatRows_();
  if (parts.length === 1 && parts[0] === 'heroes') {
    var names = {};
    rows.forEach(function (r) {
      if (!r.heroObjectId) return;
      var h = names[r.heroObjectId] = names[r.heroObjectId] || {};
      h[r.heroName] = (h[r.heroName] || 0) + 1;
    });
    var heroes = Object.keys(names).map(function (id) { return { objectId: Number(id), name: mostCommon_(names[id]) }; });
    heroes.sort(function (a, b) { return a.name < b.name ? -1 : a.name > b.name ? 1 : 0; });
    return { leagueId: LEAGUE_ID, heroes: heroes };
  }
  if (parts.length === 3 && parts[0] === 'heroes' && parts[2] === 'stats' && /^\d{1,12}$/.test(parts[1])) {
    var heroRows = rows.filter(function (r) { return r.heroObjectId === Number(parts[1]); });
    if (!heroRows.length) return { error: 'Hero not found', httpStatus: 404 };
    var counts = {};
    heroRows.forEach(function (r) { counts[r.heroName] = (counts[r.heroName] || 0) + 1; });
    return WOS2Rounds.heroStats({ objectId: Number(parts[1]), name: mostCommon_(counts) }, heroRows, LEAGUE_ID,
      num('games', 50, 1, 1000), num('recentLimit', 50, 0, 500), num('topPlayers', 25, 0, 200));
  }
  if (parts.length === 3 && parts[0] === 'matches' && parts[2] === 'stats') {
    var players = rows.filter(function (r) { return r.matchId === parts[1]; });
    if (!players.length) return { error: 'Match not found', httpStatus: 404 };
    var first = players[0];
    return { matchId: first.matchId, leagueId: LEAGUE_ID, status: 'COMPLETED', externalId: first.matchId,
      completedAt: first.completedAt, mapVersion: first.mapVersion, map_version: null, gameVersion: null,
      team1Rounds: first.team1Rounds, team2Rounds: first.team2Rounds, team1_rounds: null, team2_rounds: null,
      durationSeconds: null, durationMs: null,
      players: players.sort(function (a, b) { return a.team - b.team || a.slot - b.slot; }) };
  }
  if (parts.length === 3 && parts[0] === 'players' && parts[2] === 'matches') {
    var username = WOS2Rounds.normalizeUsername(parts[1]);
    return { leagueId: LEAGUE_ID, username: username,
      games: rows.filter(function (r) { return r.username === username; }).slice(0, num('limit', 50, 1, 500)) };
  }
  return { error: 'Not found', httpStatus: 404 };
}

/** All ApiCombatRow rows from the "players" sheet, newest match first. */
function combatRows_() {
  var sheet = sheets_().players;
  var last = sheet.getLastRow();
  if (last < 2) return [];
  var values = sheet.getRange(2, 1, last - 1, PLAYER_COLUMNS.length).getValues();
  var rows = values.map(function (v) {
    var rec = {};
    PLAYER_COLUMNS.forEach(function (column, i) {
      var value = v[i];
      if (value instanceof Date) value = value.toISOString();
      rec[PLAYER_KEYS[column] || column] = value;
    });
    var match = { id: String(rec.match_id), completedAt: String(rec.completed_at),
      mapVersion: rec.map_version === '' ? null : String(rec.map_version),
      team1Rounds: rec.team1_rounds === '' ? null : Number(rec.team1_rounds),
      team2Rounds: rec.team2_rounds === '' ? null : Number(rec.team2_rounds) };
    var player = { username: String(rec.username), team: Number(rec.team), slot: Number(rec.slot), win: Number(rec.win) === 1,
      heroId: Number(rec.heroId), heroName: rec.heroName === '' ? null : String(rec.heroName),
      items: JSON.parse(rec.items || '[]') };
    ['kills', 'deaths', 'trainDeaths', 'damagePhys', 'damageMagic', 'damageTotal', 'takenPhys', 'takenMagic',
      'takenTotal', 'heal'].forEach(function (key) { player[key] = Number(rec[key]); });
    return WOS2Rounds.combatRow(match, player);
  });
  rows.sort(function (a, b) {
    return a.completedAt < b.completedAt ? 1 : a.completedAt > b.completedAt ? -1 :
      a.matchId < b.matchId ? 1 : a.matchId > b.matchId ? -1 : a.team - b.team || a.slot - b.slot;
  });
  return rows;
}

function mostCommon_(counts) {
  var best = null;
  Object.keys(counts).forEach(function (name) { if (best === null || counts[name] > counts[best]) best = name; });
  return best;
}

function matchView_(id) {
  if (!/^[0-9A-Za-z_-]{1,80}$/.test(id)) return { ok: false, error: 'bad id' };
  var s = sheets_();
  var rows = findRows_(s.rounds, 1, id);
  var files = findRows_(s.files, 2, id);
  return { ok: true, id: id, columns: WOS2Rounds.ROW_COLUMNS, rows: rows, files: files };
}

function playerView_(name, limit) {
  if (!name) return { ok: false, error: 'name required' };
  var s = sheets_();
  var rows = findRows_(s.rounds, 9, name);
  rows = rows.slice(Math.max(0, rows.length - Math.min(500, Math.max(1, limit))));
  return { ok: true, name: name, columns: WOS2Rounds.ROW_COLUMNS, rows: rows };
}

function recentMatches_(limit) {
  var sheet = sheets_().files;
  var last = sheet.getLastRow();
  if (last < 2) return { ok: true, matches: [] };
  var count = Math.min(last - 1, Math.min(200, Math.max(1, limit)) * 25);
  var values = sheet.getRange(last - count + 1, 1, count, 11).getValues();
  var seen = {};
  var matches = [];
  for (var i = values.length - 1; i >= 0 && matches.length < limit; i--) {
    var id = values[i][1];
    if (seen[id]) continue;
    seen[id] = true;
    matches.push({ id: id, lastRound: values[i][2], mapVersion: values[i][4], received: values[i][5] });
  }
  return { ok: true, matches: matches };
}

function findRows_(sheet, column, value) {
  var lastColumn = sheet.getLastColumn();
  return sheet.getRange(1, column, Math.max(1, sheet.getLastRow()), 1)
    .createTextFinder(value).matchEntireCell(true).findAll()
    .map(function (cell) { return sheet.getRange(cell.getRow(), 1, 1, lastColumn).getValues()[0]; });
}

function book_() {
  return SpreadsheetApp.openById(PropertiesService.getScriptProperties().getProperty('SPREADSHEET_ID'));
}

function sheets_() {
  var book = book_();
  function sheet(name, header) {
    var s = book.getSheetByName(name);
    if (!s) {
      s = book.insertSheet(name);
      s.getRange(1, 1, s.getMaxRows(), header.length).setNumberFormat('@');  // keep ids, versions, names as text
      s.appendRow(header);
      s.setFrozenRows(1);
    }
    return s;
  }
  return {
    files: sheet('files', ['key', 'stream', 'round', 'snap', 'map_version', 'received', 'client', 'players',
      'end_rounds', 'end_match', 'raw_file']),
    rounds: sheet('rounds', WOS2Rounds.ROW_COLUMNS),
    reports: sheet('reports', ['match_id', 'completed_at', 'client', 'map_version', 'format', 'team1_rounds',
      'team2_rounds', 'players', 'suggested_winner', 'raw_file']),
    players: sheet('players', PLAYER_COLUMNS)
  };
}

function json_(obj) {
  return ContentService.createTextOutput(JSON.stringify(obj)).setMimeType(ContentService.MimeType.JSON);
}
