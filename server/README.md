# Свой сервер статистики WOS2 (как у бота + раунды, источники урона, сборки)

Схема: карта → `WOS2_bot_match_<id>.txt` (итог матча) и `WOS2_rounds_<id>_rNN.txt` (каждый раунд,
docs/ROUNDLOG_FORMAT.md) → загрузчик или WOS2 App → **ваш** сервер → таблица/база → приложение.
Как приложение говорит с ботом рейтинга (Punch Machine, `63.186.224.240:8787`) — docs/WOS2_APP_DATAFLOW.md.
Наш сервер отдаёт **тот же API в том же JSON**, поэтому приложению для перехода нужен только новый адрес.
Бот при этом не трогаем: WOS2 App шлёт ему отчёты как раньше, загрузчик — копию нам.

## Состав
| Путь | Что |
|---|---|
| `server/core/wos2_rounds_core.js` | ядро: подпись, разбор отчётов и раундов, расчёты `/v1` как у бота. Без зависимостей: Apps Script, Node, Cloudflare Workers, Deno, браузер |
| `server/apps-script/Code.gs`, `appsscript.json` | сервер на Google Apps Script (Таблица + Drive) |
| `tools/wos2_rounds_server.py` + `tools/wos2_league_api.py` | то же на Python (stdlib + SQLite): локальный тест или VPS; настоящие HTTP-коды |
| `server/uploader/` | загрузчик для игроков: PowerShell 5.1, ничего ставить не нужно |

Ключи шифра (`WBC_K0..K5` из `Save2.j`) в эти файлы **не входят**: только в настройках сервера
(Apps Script → Script properties `WOS2_KEYS`; Python → переменная окружения `WOS2_KEYS`).

## API «как у бота» (WOS2 App)
```
POST <url>/v1/matches/wos-report   {"reportText":"<WOS2_bot_match_*.txt или WOS2_rounds_*.txt>"}
     201 {matchId, status:"COMPLETED", externalId, suggestedWinner, discordMessageUrl:null}
     409 уже загружен · 400 подделка/не тот формат/соло · 401 нет токена (--api-token) · 413 > 1 MiB · 429
GET  <url>/v1/heroes                                         {leagueId, heroes:[{objectId,name}]}
GET  <url>/v1/heroes/<objectId>/stats?games=50&recentLimit=50&topPlayers=25
GET  <url>/v1/matches/<id>/stats                             id = id из имени файла матча
GET  <url>/v1/seasons                                        файл seasons.json / свойство SEASONS_JSON
GET  <url>/v1/players/<ник>/matches?limit=50                 новое: вся история игрока
GET  <url>/v1/matches/<id>/rounds                            новое: раунды, источники урона, сборки
```
Расчёты (средние, винрейт, kda, topPlayers, ник, слот) повторяют бота: на 173 настоящих матчах и
37 героях ответы совпали полностью; JSON читается классами самого приложения (`tools/test_wos2_league_api.py`).
Отличия от бота: заполнены `mapVersion` и счёт раундов, нет модерации в Discord (статус сразу
`COMPLETED`), игроки без аккаунта лиги не отбрасываются, `matchId` = id отчёта.
На Apps Script коды ответа и заголовки недоступны: ошибки приходят как 200 + `{"error", "httpStatus"}`,
а загрузку самого WOS2 App (ждёт 201/409 без редиректа) Apps Script не примет — для неё нужен
Python/VPS или Cloudflare. Чтение `/v1` через Apps Script работает (`<url>` = ссылка `/exec`).

## API загрузчика (любой хостинг, всегда HTTP 200)
```
POST <url>   {"action":"upload","key":"<UPLOAD_KEY>","client":"<id загрузчика>",
              "files":[{"name":"...","text":"<файл целиком>"}]}        отчёты матчей и раунды вперемешку
  -> {"ok":true,"results":[{"name":..,"kind":"report|rounds","status":"stored|duplicate|skipped_test|rejected","error":..}]}
  -> {"ok":false,"error":"rate_limited","retryAfter":49}       не чаще 1 запроса в минуту на клиента
GET  <url>?action=health | match&id=<id потока> | player&name=<ник>&limit=50 | matches&limit=20
```
Строка раунда = игрок × раунд: `stream, round, snap, sec, winner, t1, t2, pid, name, team, hero, level,
kills, deaths, gold, left, items, dealt, dealt_phys, dealt_mag, taken, taken_phys, taken_mag,
dealt_sources, taken_sources, map_version` (`dealt_sources` = `A02C:2100,I03X:900,...`).
Повтор (10 игроков шлют одинаковые файлы) → `duplicate`; подделка → `rejected`; соло/тест →
`skipped_test` (Apps Script `ACCEPT_TEST=1`, Python `--accept-test` — принимать).

## Варианты хостинга
| | Плюсы | Минусы | Когда |
|---|---|---|---|
| **Google Apps Script + Таблица** (готово) | бесплатно; код правится в браузере; данные видно в Таблице | медленно (1–3 с, чтение `/v1` перебирает лист); 6 мин на выполнение, ~30 одновременных; 10 млн ячеек ≈ 2 тыс. матчей с раундами; не принимает загрузку самого приложения | старт, загрузчик + чтение |
| **Cloudflare Workers + D1** | быстро, бесплатно 100k запросов/день, SQL 5 ГБ, настоящие коды ответа; то же JS-ядро (отчёт ≈ 0,7 мс при лимите 10 мс CPU) | нужен аккаунт и адаптер (~150 строк) | замена бота для приложения бесплатно |
| **Свой VPS** (`tools/wos2_rounds_server.py`) | готово и проверено; полный контроль, любой объём, HTTP-коды как у бота | ~$4–6/мес, администрирование, HTTPS (Caddy/nginx) | много данных, своё приложение/сайт |
| Supabase / Firebase | готовая база и API | Supabase free засыпает после недели простоя; Firebase Functions требуют платный план | не рекомендую на старте |

Переезд между вариантами = поменять адрес (`serverUrl` загрузчика, базовый адрес в приложении).

## Развернуть на Apps Script
1. script.google.com → Новый проект. Файлы: `Code.gs` (отсюда) и новый скрипт `Core.gs` — вставить
   целиком `server/core/wos2_rounds_core.js`. В настройках проекта показать `appsscript.json` и заменить.
2. Выполнить функцию `setup()` (разрешить доступ к Таблицам/Drive) — создаст Таблицу «WOS2 RoundLog»
   (листы files, rounds, reports, players) и папку для сырых файлов.
3. Project Settings → Script properties: `WOS2_KEYS` = `K0,K1,K2,K3,K4,K5` (числа из `Save2.j`),
   `UPLOAD_KEY` = любая строка; по желанию `SEASONS_JSON` = `[{"id":1,"name":"Season 1","startedAt":"..."}]`.
4. Deploy → New deployment → Web app; Execute as **Me**, Who has access **Anyone**. Ссылку `/exec` —
   в `uploader.config.json` (`serverUrl`), туда же `uploadKey`. После правок кода — Manage deployments →
   Edit → New version (ссылка та же).

## Свой VPS
```
WOS2_KEYS="K0,K1,K2,K3,K4,K5" WOS2_UPLOAD_KEY="..." WOS2_API_TOKEN="..." \
  python3 tools/wos2_rounds_server.py --host 127.0.0.1 --port 8790 --data /var/lib/wos2 --league-id wos2
```
Снаружи — через Caddy/nginx с HTTPS. Нужны только `tools/wos2_rounds_server.py`,
`tools/wos2_league_api.py`, `tools/wos2_rounds_decode.py` (ключи — из переменной, не из `Save2.j`).

## Загрузчик
`server/uploader/Start-WOS2RoundsUploader.cmd` — раз в минуту проверяет папку `save` и шлёт пачкой
(до 30 файлов / 900 КБ) новые `WOS2_rounds_*_rNN.txt` и `WOS2_bot_match_*.txt` (в том числе уже
переименованные приложением `_sent`). Файлы только читает; отправленное помнит в
`%LOCALAPPDATA%\WOS2 RoundLog Uploader\sent.txt` (отчёт матча — по id, поэтому переименование
приложением не вызывает повторной отправки), лог там же. `-Once` — один проход. При первом запуске
отправит и старые отчёты из `save` — так сервер получит историю.

## Локальная проверка
```
python tools/wos2_rounds_server.py --port 8790 --upload-key test
python tools/wos2_rounds_decode.py "<папка save>"        # отчёт по последнему матчу
python -m unittest discover -s tools -p "test_wos2_*.py"
```
