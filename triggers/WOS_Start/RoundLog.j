// RoundLog: пораундовый лог матча — источники урона (нанесённый / полученный), сборка и ник игрока.
// Маленький отдельный файл на каждый раунд: save\WOS2_rounds_<id>_r<NN>.txt (~5-10 КБ). Шифр R87M2
// (Save2, второй поток): файл матча WOS2_bot_match_*.txt и его приём на сервере не меняются.
// Формат — docs/ROUNDLOG_FORMAT.md.
// Нагрузка — только общий таймер (без TriggerEvaluate / ExecuteFunc):
//  * конец раунда (синхронный код): ставится задание из нескольких чисел, данные не читаются.
//    DamageStatsNextRound сразу после копирует раунд в бакеты "Last round" (30+pid / 70+pid),
//    оттуда задание и читает на следующих тиках;
//  * тик (RL_TICK): ОДНА порция — заголовок, ИЛИ один игрок (3 записи), ИЛИ шифрование одной
//    строки, ИЛИ запись одного готового файла (~40 строк Preload), ИЛИ его открытая копия;
//  * строки Preload <= 259 символов: запись <= RL_LINE_MAX, длинный список — продолжения c=1,2...
//  * названия не пишутся — только числа и равкоды (ник игрока — один раз в записи P).
library RoundLog initializer RL_Init requires WOS2BotCodec, AAINIT, GearSystems, WOSTeamMembership, optional DamageStats
globals
    // false = лог полностью выключен (нет файлов, команда молчит).
    constant boolean ROUND_LOG_ENABLED = true
    private constant string RL_PREFIX = "WOS2_rounds_"
    private constant string RL_DEBUG_FILE = "WOS2_rounds_debug.txt"
    private constant string RL_COMMAND = "-rlog"
    // Запись <= 200 символов: зашифрованная строка = запись + ~25 (D|s=N|c=...|t=XXXXXXXX) < 259.
    private constant integer RL_LINE_MAX = 200
    // Период общего таймера. За тик — одна порция работы (см. шапку); раунд целиком ~4-6 с.
    private constant real RL_TICK = 0.10
    // Очередь: до 8 заданий (раунд / снимок), у каждого свои 96 строк (нужно не больше ~75).
    private constant integer RL_JOBS = 8
    private constant integer RL_SLOT_LINES = 96
    // Порции оформления: 0 = заголовок, 1..10 = игрок pid 0..9 (+ END после последнего); 12 = готово.
    private constant integer RL_UNIT_DONE = 12

    private string RL_StreamId = ""
    private boolean RL_Solo = false
    private boolean RL_Final = false
    private boolean RL_Overflow = false
    private boolean RL_AnnouncedAuto = false
    private integer RL_Rounds = 0
    private integer RL_Snapshots = 0
    private integer RL_LastT1 = 0
    private integer RL_LastT2 = 0
    private timer RL_Timer = null
    private boolean RL_TimerRunning = false
    private trigger RL_ChatTrigger = null

    // Очередь заданий (кольцо): RL_Head — самое старое, RL_Busy — сколько занято.
    private integer RL_Head = 0
    private integer RL_Busy = 0
    private integer array RL_JRound
    private integer array RL_JT1
    private integer array RL_JT2
    private integer array RL_JWin
    private integer array RL_JSec
    private integer array RL_JSnap      // 0 = раунд, иначе номер снимка
    private boolean array RL_JFinal
    private integer array RL_JDealt     // бакеты нанесённого: 30 (Last round), 0 (текущий раунд), -1 нет данных
    private integer array RL_JTaken     // 70 / 40 / -1
    private integer array RL_JNotify    // pid для сообщения, -1 = без сообщения
    private integer array RL_JUnit
    private integer array RL_JCount
    private integer array RL_JSealed
    private boolean array RL_JWritten
    // Строки задания: слот*RL_SLOT_LINES + номер строки.
    private string array RL_Plain
    private string array RL_Sealed

    // Построитель записи со списком источников (пишет в задание RL_Slot).
    private integer RL_Slot = 0
    private string RL_ListHead = ""
    private string RL_Line = ""
    private integer RL_Part = 0
    private boolean RL_HasToken = false
endglobals

private function RL_Char takes integer b returns string
    if b >= 48 and b <= 57 then
        return SubString("0123456789", b - 48, b - 47)
    elseif b >= 65 and b <= 90 then
        return SubString("ABCDEFGHIJKLMNOPQRSTUVWXYZ", b - 65, b - 64)
    elseif b >= 97 and b <= 122 then
        return SubString("abcdefghijklmnopqrstuvwxyz", b - 97, b - 96)
    endif
    return ""
endfunction

// 'A0I7' -> "A0I7"; всё, что не четыре буквенно-цифровых байта, остаётся десятичным числом.
private function RL_Raw takes integer id returns string
    local string a
    local string b
    local string c
    local string d
    if id < 16777216 then
        return I2S(id)
    endif
    set a = RL_Char(id / 16777216)
    set b = RL_Char(ModuloInteger(id / 65536, 256))
    set c = RL_Char(ModuloInteger(id / 256, 256))
    set d = RL_Char(ModuloInteger(id, 256))
    if a == "" or b == "" or c == "" or d == "" then
        return I2S(id)
    endif
    return a + b + c + d
endfunction

// Подпись варианта (Cero [EQ]) — без пробелов и разделителей формата, до 10 символов.
private function RL_Caption takes string text returns string
    local integer i = 0
    local integer length = StringLength(text)
    local string ch
    local string result = ""
    loop
        exitwhen i >= length or StringLength(result) >= 10
        set ch = SubString(text, i, i + 1)
        if ch != " " and ch != "|" and ch != "=" and ch != "," and ch != ":" and ch != "@" and ch != "#" and ch != "." and ch != "[" and ch != "]" and ch != "\"" and ch != "\\" then
            set result = result + ch
        endif
        set i = i + 1
    endloop
    return result
endfunction

// Источник урона: равкод способности/предмета, "u"+равкод юнита для неотмеченного урона юнита,
// "A0I7#EQ" для варианта формы (DamageSourceVariant), иначе число (-1 атака, -10 огонь, ...).
private function RL_Source takes integer sourceId returns string
    if sourceId > 2100000000 then
        return RL_Raw(DamageSourceBase(sourceId)) + "#" + RL_Caption(LoadStr(GearDamageVariants, sourceId, 1))
    endif
    if sourceId <= -1000000 then
        return "u" + RL_Raw(-sourceId)
    endif
    return RL_Raw(sourceId)
endfunction

private function RL_Queue takes string plain returns nothing
    if RL_JCount[RL_Slot] >= RL_SLOT_LINES then
        set RL_Overflow = true
        return
    endif
    set RL_Plain[RL_Slot*RL_SLOT_LINES + RL_JCount[RL_Slot]] = plain
    set RL_JCount[RL_Slot] = RL_JCount[RL_Slot] + 1
endfunction

// Запись со списком: заголовок повторяется на строках-продолжениях (c=0,1,2...).
private function RL_ListBegin takes string head returns nothing
    set RL_ListHead = head
    set RL_Part = 0
    set RL_Line = head + "|c=0|s="
    set RL_HasToken = false
endfunction

private function RL_ListAdd takes string token returns nothing
    if RL_HasToken and StringLength(RL_Line) + 1 + StringLength(token) > RL_LINE_MAX then
        call RL_Queue(RL_Line)
        set RL_Part = RL_Part + 1
        set RL_Line = RL_ListHead + "|c=" + I2S(RL_Part) + "|s="
        set RL_HasToken = false
    endif
    if RL_HasToken then
        set RL_Line = RL_Line + "," + token
    else
        set RL_Line = RL_Line + token
        set RL_HasToken = true
    endif
endfunction

private function RL_ListEnd takes nothing returns nothing
    call RL_Queue(RL_Line)
    set RL_Line = ""
    set RL_ListHead = ""
endfunction

private function RL_HumanCount takes nothing returns integer
    local integer pid = 0
    local integer count = 0
    loop
        exitwhen pid >= 12
        if GetPlayerSlotState(Player(pid)) == PLAYER_SLOT_STATE_PLAYING and GetPlayerController(Player(pid)) == MAP_CONTROL_USER then
            set count = count + 1
        endif
        set pid = pid + 1
    endloop
    return count
endfunction

private function RL_GameSeconds takes nothing returns integer
    return FRAME_GameTimerHour*3600 + FRAME_GameTimerMin*60 + FRAME_GameTimerSec
endfunction

private function RL_Flag takes boolean value returns string
    if value then
        return "1"
    endif
    return "0"
endfunction

private function RL_Two takes integer value returns string
    if value >= 0 and value < 10 then
        return "0" + I2S(value)
    endif
    return I2S(value)
endfunction

// Id потока на весь матч. Только из синхронного кода (GetRandomInt).
private function RL_EnsureStream takes nothing returns nothing
    if RL_StreamId != "" then
        return
    endif
    set RL_Solo = TestMode or RL_HumanCount() <= 1
    set RL_StreamId = SaveSystem_BotNewMatchId()
endfunction

// DMG / TKN: итог раунда и до 12 крупнейших источников (лимит DamageStats).
private function RL_CaptureBucket takes string kind, integer roundNo, integer pid, integer bucket, boolean taken returns nothing
    local integer count = 0
    local integer i = 1
    local integer sourceId
    local string token
    static if LIBRARY_DamageStats then
        set count = DamageStatsBucketCount(bucket)
        if count <= 0 and DamageStatsBucketTotal(bucket) <= 0.0 then
            return
        endif
        call RL_ListBegin(kind + "|r=" + I2S(roundNo) + "|p=" + I2S(pid) + "|n=" + I2S(count) + "|t=" + I2S(R2I(DamageStatsBucketTotal(bucket))) + "|ph=" + I2S(R2I(DamageStatsBucketPhys(bucket))) + "|mg=" + I2S(R2I(DamageStatsBucketMag(bucket))))
        loop
            exitwhen i > count
            set sourceId = DamageStatsBucketSource(bucket, i)
            if taken then
                set token = RL_Source(DamageStatsOriginSource(sourceId)) + "@" + I2S(DamageStatsOriginPid(sourceId))
            else
                set token = RL_Source(sourceId)
            endif
            call RL_ListAdd(token + ":" + I2S(R2I(DamageStatsBucketAmount(bucket, sourceId))))
            set i = i + 1
        endloop
        call RL_ListEnd()
    endif
endfunction

// Один игрок: P (герой, сборка, ник) + DMG + TKN. false = слот пуст (героя нет).
private function RL_FormatPlayer takes integer slot, integer pid returns boolean
    local unit hero = Hero[pid]
    local item whichItem
    local integer itemSlot = 0
    local integer team = 2
    local integer roundNo = RL_JRound[slot]
    local string items = ""
    local string name
    if hero == null then
        return false
    endif
    if IsInTeam1(pid) then
        set team = 1
    endif
    loop
        exitwhen itemSlot >= 6
        set whichItem = UnitItemInSlot(hero, itemSlot)
        if itemSlot > 0 then
            set items = items + "."
        endif
        if whichItem == null then
            set items = items + "0"
        else
            set items = items + RL_Raw(GetItemTypeId(whichItem))
        endif
        set itemSlot = itemSlot + 1
    endloop
    set name = SaveSystem_GetMatchStableName(pid)
    if name == null or name == "" then
        set name = GetPlayerName(Player(pid))
    endif
    call RL_Queue("P|r=" + I2S(roundNo) + "|p=" + I2S(pid) + "|tm=" + I2S(team) + "|h=" + RL_Raw(GetUnitTypeId(hero)) + "|lv=" + I2S(GetHeroLevel(hero)) + "|k=" + I2S(PlayerKill[pid]) + "|d=" + I2S(PlayerDeath[pid]) + "|g=" + I2S(GetPlayerState(Player(pid), PLAYER_STATE_RESOURCE_GOLD)) + "|lf=" + RL_Flag(SaveSystem_DidMatchPlayerLeave(pid)) + "|i=" + items + "|n=" + SaveSystem_BotSafeText(name))
    if RL_JDealt[slot] >= 0 then
        call RL_CaptureBucket("DMG", roundNo, pid, RL_JDealt[slot] + pid, false)
    endif
    if RL_JTaken[slot] >= 0 then
        call RL_CaptureBucket("TKN", roundNo, pid, RL_JTaken[slot] + pid, true)
    endif
    set whichItem = null
    set hero = null
    return true
endfunction

// Одна порция оформления задания.
private function RL_FormatUnit takes integer slot returns nothing
    local integer step = RL_JUnit[slot]
    local integer pid
    set RL_Slot = slot
    if step == 0 then
        static if LIBRARY_DamageStats then
            if RL_JDealt[slot] == 0 then
                call DamageStatsFlush() // снимок текущего раунда: досчитать отложенные удары
            endif
        endif
        call RL_Queue("ID|value=" + RL_StreamId + "|format=WOS2_ROUNDS_V1|scope=ROUNDS")
        call RL_Queue("INFO|schema=2|max_rounds=" + I2S(MaxRounds) + "|test=" + RL_Flag(TestMode) + "|solo=" + RL_Flag(RL_Solo) + "|line_max=" + I2S(RL_LINE_MAX))
        call RL_Queue("ROUND|r=" + I2S(RL_JRound[slot]) + "|t1=" + I2S(RL_JT1[slot]) + "|t2=" + I2S(RL_JT2[slot]) + "|w=" + I2S(RL_JWin[slot]) + "|sec=" + I2S(RL_JSec[slot]) + "|snap=" + I2S(RL_JSnap[slot]))
        set RL_JUnit[slot] = 1
        return
    endif
    // Один игрок; пустые слоты (нет героя) пропускаются в том же тике.
    loop
        exitwhen step > 10
        set pid = step - 1
        set step = step + 1
        exitwhen RL_FormatPlayer(slot, pid)
    endloop
    if step > 10 then
        if RL_JFinal[slot] then
            if ss_BotMatchId == "" then
                call RL_Queue("END|id=" + RL_StreamId + "|match=none|rounds=" + I2S(RL_Rounds) + "|overflow=" + RL_Flag(RL_Overflow))
            else
                call RL_Queue("END|id=" + RL_StreamId + "|match=" + ss_BotMatchId + "|rounds=" + I2S(RL_Rounds) + "|overflow=" + RL_Flag(RL_Overflow))
            endif
        endif
        set step = RL_UNIT_DONE
    endif
    set RL_JUnit[slot] = step
endfunction

// Самое старое задание, которое ещё не оформлено целиком; -1 = нет.
private function RL_NextUnformatted takes nothing returns integer
    local integer i = 0
    local integer slot
    loop
        exitwhen i >= RL_Busy
        set slot = RL_Head + i
        if slot >= RL_JOBS then
            set slot = slot - RL_JOBS
        endif
        if RL_JUnit[slot] < RL_UNIT_DONE then
            return slot
        endif
        set i = i + 1
    endloop
    return -1
endfunction

// Дооформить всё прямо сейчас. Только перед новым раундом: DamageStatsNextRound вот-вот перезапишет
// бакеты, которые читают незаконченные задания. Обычно пусто — оформление занимает ~1 с после раунда.
private function RL_FormatPending takes nothing returns nothing
    local integer slot = RL_NextUnformatted()
    loop
        exitwhen slot < 0
        call RL_FormatUnit(slot)
        set slot = RL_NextUnformatted()
    endloop
endfunction

private function RL_FilePath takes integer slot returns string
    local string part = "r" + RL_Two(RL_JRound[slot])
    if RL_JSnap[slot] > 0 then
        set part = "snap"
    endif
    if RL_Solo then
        return SAVE_FOLDER + RL_PREFIX + "solo_" + part + ".txt"
    endif
    return SAVE_FOLDER + RL_PREFIX + RL_StreamId + "_" + part + ".txt"
endfunction

// Все строки задания уже зашифрованы: только Preload готовых строк одного маленького файла.
private function RL_WriteSealed takes integer slot returns nothing
    local integer base = slot*RL_SLOT_LINES
    local integer i = 0
    call PreloadGenClear()
    call PreloadGenStart()
    call Preload(WOS2RoundCodec_Header() + "|map_version=" + SaveSystem_BotSafeText(MAP_VERSION))
    loop
        exitwhen i >= RL_JSealed[slot]
        call Preload(RL_Sealed[base + i])
        set i = i + 1
    endloop
    call Preload(WOS2RoundCodec_FinalLine())
    call PreloadGenEnd(RL_FilePath(slot))
    call PreloadGenClear()
endfunction

// Открытый текст для проверки глазами (соло / TestMode / команда). Сервер его не принимает.
private function RL_WriteDebug takes integer slot returns nothing
    local integer base = slot*RL_SLOT_LINES
    local integer i = 0
    call PreloadGenClear()
    call PreloadGenStart()
    call Preload("WOS2 RoundLog plain copy (not for upload) | stream=" + RL_StreamId + " | records=" + I2S(RL_JCount[slot]) + " | overflow=" + RL_Flag(RL_Overflow))
    loop
        exitwhen i >= RL_JCount[slot]
        call Preload(RL_Plain[base + i])
        set i = i + 1
    endloop
    call PreloadGenEnd(SAVE_FOLDER + RL_DEBUG_FILE)
    call PreloadGenClear()
endfunction

private function RL_Notify takes integer slot returns nothing
    local string label = "round " + I2S(RL_JRound[slot])
    local string text
    if RL_JSnap[slot] > 0 then
        set label = "snapshot " + I2S(RL_JSnap[slot]) + " of round " + I2S(RL_JRound[slot])
    endif
    set text = "|cff7fd3ffRoundLog|r: " + label + ", " + I2S(RL_JCount[slot]) + " records -> CustomMapData\\" + RL_FilePath(slot) + " (plain: CustomMapData\\" + SAVE_FOLDER + RL_DEBUG_FILE + ")"
    if RL_Overflow then
        set text = text + " |cffff5a4a(record limit reached)|r"
    endif
    if RL_JNotify[slot] >= 0 then
        call DisplayTimedTextToPlayer(Player(RL_JNotify[slot]), 0, 0, 12, text)
    elseif not RL_AnnouncedAuto then
        set RL_AnnouncedAuto = true
        call DisplayTimedTextToPlayer(GetLocalPlayer(), 0, 0, 8, text)
    endif
endfunction

// Общий таймер (один хэндл на игру): одна порция за тик; пустая очередь — пауза.
private function RL_Tick takes nothing returns nothing
    local integer slot
    local integer index
    if RL_Busy <= 0 then
        call PauseTimer(RL_Timer)
        set RL_TimerRunning = false
        return
    endif
    // 1. Оформление первым: данные раунда живут в бакетах только до следующего раунда.
    set slot = RL_NextUnformatted()
    if slot >= 0 then
        call RL_FormatUnit(slot)
        return
    endif
    // 2. Самое старое задание: шифрование по строке, затем запись файла, затем открытая копия.
    set slot = RL_Head
    if RL_JSealed[slot] < RL_JCount[slot] then
        if RL_JSealed[slot] == 0 then
            call WOS2RoundCodec_Begin(RL_StreamId) // у каждого файла своя цепочка подписи
        endif
        set index = slot*RL_SLOT_LINES + RL_JSealed[slot]
        set RL_Sealed[index] = WOS2RoundCodec_SealLine(RL_Plain[index])
        set RL_JSealed[slot] = RL_JSealed[slot] + 1
        return
    endif
    if not RL_JWritten[slot] then
        call RL_WriteSealed(slot)
        set RL_JWritten[slot] = true
        if RL_Solo or RL_JNotify[slot] >= 0 then
            return // открытая копия — следующим тиком
        endif
    else
        call RL_WriteDebug(slot)
        call RL_Notify(slot)
    endif
    set RL_Head = RL_Head + 1
    if RL_Head >= RL_JOBS then
        set RL_Head = 0
    endif
    set RL_Busy = RL_Busy - 1
endfunction

private function RL_Enqueue takes integer roundNo, integer team1, integer team2, integer winner, integer snap, boolean final, integer notify returns boolean
    local integer slot
    if RL_Busy >= RL_JOBS then
        set RL_Overflow = true
        return false
    endif
    set slot = RL_Head + RL_Busy
    if slot >= RL_JOBS then
        set slot = slot - RL_JOBS
    endif
    set RL_JRound[slot] = roundNo
    set RL_JT1[slot] = team1
    set RL_JT2[slot] = team2
    set RL_JWin[slot] = winner
    set RL_JSec[slot] = RL_GameSeconds()
    set RL_JSnap[slot] = snap
    set RL_JFinal[slot] = final
    set RL_JNotify[slot] = notify
    set RL_JDealt[slot] = -1
    set RL_JTaken[slot] = -1
    static if LIBRARY_DamageStats then
        if DamageStatsActive then
            if snap > 0 then
                set RL_JDealt[slot] = 0
                set RL_JTaken[slot] = 40
            else
                set RL_JDealt[slot] = 30
                set RL_JTaken[slot] = 70
            endif
        endif
    endif
    set RL_JUnit[slot] = 0
    set RL_JCount[slot] = 0
    set RL_JSealed[slot] = 0
    set RL_JWritten[slot] = false
    set RL_Busy = RL_Busy + 1
    if not RL_TimerRunning then
        set RL_TimerRunning = true
        call TimerStart(RL_Timer, RL_TICK, true, function RL_Tick)
    endif
    return true
endfunction

// Конец каждого раунда (WoS_Pick_Init) ДО DamageStatsNextRound. Только ставит задание.
// team1/team2 — счёт после раунда; победитель раунда = чей счёт вырос (оба — ничья).
function RoundLog_Capture takes integer roundNo, integer team1, integer team2, boolean final returns nothing
    local integer winner = 0
    if not ROUND_LOG_ENABLED or RL_Final then
        return
    endif
    call RL_FormatPending()
    call RL_EnsureStream()
    if team1 > RL_LastT1 and team2 > RL_LastT2 then
        set winner = 3
    elseif team1 > RL_LastT1 then
        set winner = 1
    elseif team2 > RL_LastT2 then
        set winner = 2
    endif
    set RL_LastT1 = team1
    set RL_LastT2 = team2
    set RL_Rounds = RL_Rounds + 1
    if final then
        set RL_Final = true
    endif
    call RL_Enqueue(roundNo, team1, team2, winner, 0, final, -1)
endfunction

// Снимок текущего (незаконченного) раунда по команде: snap=N, победителя нет.
function RoundLog_Snapshot takes integer requester returns nothing
    if not ROUND_LOG_ENABLED then
        return
    endif
    if RL_Final then
        call DisplayTimedTextToPlayer(Player(requester), 0, 0, 6, "|cff7fd3ffRoundLog|r: the match is over, nothing to snapshot.")
        return
    endif
    call RL_EnsureStream()
    set RL_Snapshots = RL_Snapshots + 1
    if not RL_Enqueue(CurrentRound, Team1Round, Team2Round, 0, RL_Snapshots, false, requester) then
        call DisplayTimedTextToPlayer(Player(requester), 0, 0, 6, "|cff7fd3ffRoundLog|r: busy, try again in a few seconds.")
    endif
endfunction

private function RL_OnChat takes nothing returns nothing
    local integer pid = GetPlayerId(GetTriggerPlayer())
    if not ROUND_LOG_ENABLED then
        return
    endif
    if not TestMode and RL_HumanCount() > 1 then
        call DisplayTimedTextToPlayer(GetTriggerPlayer(), 0, 0, 6, "|cff7fd3ffRoundLog|r: " + RL_COMMAND + " works only in solo / test mode.")
        return
    endif
    call RoundLog_Snapshot(pid)
endfunction

private function RL_Init takes nothing returns nothing
    local integer pid = 0
    set RL_Timer = CreateTimer()
    set RL_ChatTrigger = CreateTrigger()
    loop
        exitwhen pid >= 10
        call TriggerRegisterPlayerChatEvent(RL_ChatTrigger, Player(pid), RL_COMMAND, true)
        set pid = pid + 1
    endloop
    call TriggerAddAction(RL_ChatTrigger, function RL_OnChat)
endfunction

endlibrary
