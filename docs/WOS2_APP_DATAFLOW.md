# WOS2 App: как приложение отправляет и получает данные (разбор сборки 5.0.45)

Исходников приложения в проекте нет. Данные ниже получены чтением IL и метаданных `WOS2 App.exe`
(.NET Framework 4, WinForms, namespace `Wc3ContentInstaller`, без обфускации) и сверены с его
локальным кэшем `%LOCALAPPDATA%\WOS2 App\statistics-cache-v1.json` и отправленными отчётами
`%LOCALAPPDATA%\WOS2 App\Game Save Backups\Match Reports\`. Код приложения при разборе не запускался.

## 1. Отправка матча (игра → бот)
1. Карта пишет `save\WOS2_bot_match_<id>.txt` (R87M2, `ID|...|format=WOS2_BOT_V2|scope=MATCH`).
2. `StatsQueue.FindLatestReport`: файл считается готовым, если в нём есть `"WOS2E|`, `"D|s=`, `"Z|n=`
   и `PreloadEnd`. Копия с проверкой SHA-256 кладётся в `%LOCALAPPDATA%\WOS2 App\PendingStats\`.
3. `MatchUploadClient`: `POST http://63.186.224.240:8787/v1/matches/wos-report`,
   `Authorization: Bearer <токен лиги>`, `Content-Type: application/json; charset=utf-8`,
   тело `{"reportText": "<файл целиком>"}` (до 1 MiB), User-Agent `WOS2-App/<версия>`, повторы при ошибках сети.
4. Ответ `201 {matchId, status, externalId, suggestedWinner, discordMessageUrl}` → файл в `save`
   переименовывается в `*_sent.txt`; `409` = уже загружен; `400` → `*_ignored_server_400.txt`;
   мало подтверждённых игроков → `*_ignored_unverified_players.txt`. Состояния: Created, AlreadyUploaded,
   Unauthorized, BadRequest, NotFound, ServerError, NetworkError, PayloadTooLarge, InvalidUtf8.

## 2. Получение статистики (бот → приложение)
`HeroStatsApiClient`, GET с тем же Bearer-токеном, `Accept: application/json`, JSON читается
`DataContractJsonSerializer`:

| Запрос | Ответ (имена полей как в JSON) |
|---|---|
| `/v1/heroes` | `{leagueId, heroes:[{objectId, name}]}`, по алфавиту |
| `/v1/heroes/<objectId>/stats?scope=both&games=50&recentLimit=50&topPlayers=25` | `{leagueId, hero, windows:{all, last}, recentGames:[ApiCombatRow]}` |
| `/v1/matches/<matchId>/stats` | `{matchId, leagueId, status, externalId, completedAt, mapVersion, team1Rounds, team2Rounds, durationSeconds, players:[ApiCombatRow]}` |
| `/v1/seasons` | `{seasons:[{id, name, startedAt}]}` (пусто → встроенные «Season 1/2») |

`ApiCombatRow`: `matchId, playerId, username, team, slot, result, completedAt, mapVersion, gameVersion,
kills, deaths, assists, trainDeaths, damagePhys, damageMagic, damageTotal, takenPhys, takenMagic, takenTotal,
heal, heroObjectId, heroName, team1Rounds, team2Rounds, durationSeconds, durationMs, items:[{objectId, name}]`
(+ дубли в snake_case `map_version`, `train_deaths`, `team1_rounds`…, бот их не заполняет).
Окно (`windows.all` / `windows.last`): `games, wins, losses, winRatePercent, avgDamageTotal/Phys/Magic,
avgTakenTotal/Phys/Magic, avgHeal, avgKills, avgDeaths, kda, topPlayers[]`.

Правила бота (восстановлены и проверены на 173 матчах и 37 героях — совпадение 100 %):
- `username` = ник до `#`, без цветовых кодов, в нижнем регистре; `team` = 1/2; `slot` = `visual_slot + 1`;
  `result` = `WIN`/`LOSS`; `completedAt` = время приёма, ISO с миллисекундами и `Z`;
  `trainDeaths` = 0, если в старом отчёте поля нет; `mapVersion`, счёт раундов, длительность бот отдаёт `null`.
- `last` = последние `games` игр героя, `recentGames` = последние `recentLimit` строк, новые первыми.
- Средние, винрейт (0,1) и `kda` = `kills / max(deaths, 1)` (строка, 0,1) — округление половины вверх.
- `topPlayers`: игроки с ≥ 3 играми в окне, по винрейту, затем по числу игр.
- Бот не показывает игроков без подтверждённого аккаунта лиги (ники вида `__________ 5`).

Кэш: `statistics-cache-v1.json` (герои, окна, матчи), `seasons-cache.json`, сборки — `ItemBuilds\`.

## 3. Файлы для игры (приложение → карта)
`CareerProfileExport` из этих данных пишет в `save\` Preload-файлы, которые читает `SaveLoad.j`:
`WOS2_app1_<A>_<B>.txt` (`WOS2APP1|A,…|H,…|E,…|`, до 2400 символов, 10 носителей по 200),
`WOS2_app2_<A>_<B>_<n>.txt` (расширенный профиль), `WOS2_apptrain1_<A>_<B>.txt` (смерти от поезда).
`A`/`B` = хэш `WOS2:LOCAL4:A|B:<ник>` (как `StringHash` в карте), строки — `call BlzSetAbilityTooltip(<носитель>,"…",0)`,
у записей контрольные суммы, запись атомарная (`.tmp` → `File.Replace`). Свой журнал карьеры —
`WOS2 App\career\<файл>.json` в папке данных приложения: карьера копится локально, потому что бот
отдаёт только последние 50 игр на героя. Справка по формату — `tools/wos_app_save.py`.

Остальные адреса: сборки предметов, музыка и бэкап UI — Apps Script (`CloudConfig.apiUrl`) и Google Drive.

## 4. Безопасность
- Токен лиги вшит в exe строкой: его может достать любой, у кого есть приложение. В отчётах и
  памяти проекта он не записывается. Если токен важен — перевыпустить у бота и не класть в сборку
  (переменная окружения `WOS2_MATCH_API_TOKEN` у приложения тоже поддерживается).
- Подлинность матча на нашем сервере держится на подписи R87M2 (ключи `WBC_K0..K5`), а не на токене.

## 5. Наш сервер «как бот»
`tools/wos2_rounds_server.py` (+ `tools/wos2_league_api.py`) отдаёт те же `/v1` в том же JSON и
принимает тот же `POST /v1/matches/wos-report` (201/409/400/401/413). Проверено: ответы совпадают с
ботом на реальных отчётах (`tools/test_wos2_league_api.py`), а классы самого приложения читают их без
ошибок. Чтобы приложение работало с нашим сервером, в нём нужно поменять один адрес
`http://63.186.224.240:8787` (сейчас он зашит в двух местах: загрузка и статистика) — лучше сделать его
настройкой. Сверх бота: `/v1/players/<ник>/matches` (вся история, не 50 игр) и
`/v1/matches/<id>/rounds` (пораундовые источники урона и сборки из RoundLog).
