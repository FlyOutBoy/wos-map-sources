//===========================================================================
// WoS Scoreboard — compact Horde edition
// Компактная таблица общей статистики на клавишу P.
//===========================================================================
library WosScoreboard initializer WOS_STATS_Init requires heroicon, WOSUI, WOSTeamMembership

globals
    //=======================================================================
    // НАСТРОЙКА ТЕКСТУР
    // Все пути собраны здесь, чтобы оформление можно было менять без поиска
    // по остальному коду.
    //=======================================================================
    private constant string WOS_STATS_FRAME_TEMPLATE = "ListBoxWar3"
    // Р‘РµР»Р°СЏ РѕСЃРЅРѕРІР° РЅСѓР¶РЅР° РґР»СЏ BlzFrameSetVertexColor: С‡С‘СЂРЅСѓСЋ С‚РµРєСЃС‚СѓСЂСѓ РЅРµРІРѕР·РјРѕР¶РЅРѕ РѕРєСЂР°СЃРёС‚СЊ.
    private constant string WOS_STATS_TEX_ROW = "Textures\\white.blp"
    private constant string WOS_STATS_TEX_PANEL_FILL = WUI_PANEL_TEXTURE
    private constant string WOS_STATS_TEX_TOOLTIP = WUI_PANEL_TEXTURE
    private constant string WOS_STATS_TEX_CLOSE = "UI\\WOS\\glyph-close.blp"
    private constant string WOS_STATS_TEX_OPACITY_OFF = "Pick\\wos_transp.blp"
    private constant string WOS_STATS_TEX_OPACITY_ON = "Pick\\wos_transp2.blp"
    private constant string WOS_STATS_TEX_EXPAND = "UI\\WOS\\glyph-expand.blp"
    private constant string WOS_STATS_TEX_COLLAPSE = "UI\\WOS\\glyph-collapse.blp"
    private constant string WOS_STATS_TEX_EMPTY = "ReplaceableTextures\\CommandButtons\\BTNHero_Placeholder"
    // 13.12 UI Modern: zebra rows (own row has the gold accent on its left edge),
    // team plaques, damage share bar, header tabs and the gold header line.
    private constant string WOS_STATS_TEX_ROW_A = "UI\\WOS\\row-a.blp"
    private constant string WOS_STATS_TEX_ROW_B = "UI\\WOS\\row-b.blp"
    private constant string WOS_STATS_TEX_ROW_SELF = "UI\\WOS\\row-self.blp"
    private constant string WOS_STATS_TEX_TEAM_RED = "UI\\WOS\\team-red.blp"
    private constant string WOS_STATS_TEX_TEAM_BLUE = "UI\\WOS\\team-blue.blp"
    private constant string WOS_STATS_TEX_BAR_BACK = "UI\\WOS\\bar-back.blp"
    private constant string WOS_STATS_TEX_BAR_DMG = "UI\\WOS\\bar-dmg.blp"
    private constant string WOS_STATS_TEX_TAB_ACTIVE = "UI\\WOS\\tab-active.blp"
    private constant string WOS_STATS_TEX_TAB_IDLE = "UI\\WOS\\tab-idle.blp"
    private constant string WOS_STATS_TEX_ACCENT = "UI\\WOS\\accent-h.blp"
    // One muted colour for every column caption; only the numbers carry colour.
    private constant string WOS_STATS_C_CAPTION = "|cff8d96a3"
    private constant real WOS_STATS_BAR_HEIGHT = 0.0017
    private constant real WOS_STATS_BAR_WIDTH = 0.040
    private constant real WOS_STATS_EXPANDED_BAR_WIDTH = 0.064

    //=======================================================================
    // НАСТРОЙКА РАЗМЕРА И ПЛОТНОСТИ
    // Максимальная панель занимает меньше половины площади предыдущей версии.
    // При неполных командах высота дополнительно сжимается автоматически.
    //=======================================================================
    private constant integer WOS_STATS_PLAYER_COUNT = 10
    private constant integer WOS_STATS_VIEWER_COUNT = 15
    private constant integer WOS_STATS_TEAM_SIZE = 5
    private constant integer WOS_STATS_ITEM_COUNT = 6
    private constant real WOS_STATS_UPDATE_PERIOD = 0.50

    private constant real WOS_STATS_PANEL_X = 0.400
    private constant real WOS_STATS_PANEL_TOP = 0.505
    private constant real WOS_STATS_PANEL_Y = 0.360
    private constant real WOS_STATS_PANEL_WIDTH = 0.420
    private constant real WOS_STATS_PANEL_HEIGHT = 0.290
    private constant real WOS_STATS_CONTENT_WIDTH = 0.408
    private constant real WOS_STATS_CONTENT_HEIGHT = 0.278
    private constant real WOS_STATS_ROW_WIDTH = 0.406
    private constant real WOS_STATS_ROW_HEIGHT = 0.0135
    private constant real WOS_STATS_ROW_STEP = 0.014
    private constant real WOS_STATS_HERO_ICON_SIZE = 0.013
    private constant real WOS_STATS_ITEM_ICON_SIZE = 0.0105
    private constant real WOS_STATS_ITEM_STEP = 0.0122
    private constant integer WOS_STATS_TOOLTIP_ALPHA = 175

    private constant real WOS_STATS_EXPANDED_WIDTH = 0.690
    private constant real WOS_STATS_EXPANDED_CONTENT_WIDTH = 0.678
    private constant real WOS_STATS_EXPANDED_ROW_WIDTH = 0.674
    private constant real WOS_STATS_EXPANDED_ROW_HEIGHT = 0.0175
    private constant real WOS_STATS_EXPANDED_ROW_STEP = 0.0188
    // РћС‚РґРµР»СЊРЅС‹Р№ СЃРґРІРёРі С‚РѕР»СЊРєРѕ РґР»СЏ Р±РѕР»СЊС€РѕРіРѕ РѕРєРЅР°; РєРѕРјРїР°РєС‚РЅРѕРµ РѕСЃС‚Р°С‘С‚СЃСЏ РЅР° РјРµСЃС‚Рµ.
    private constant real WOS_STATS_EXPANDED_Y_OFFSET = 0.028
    // true  = всегда показывать полную таблицу 5 на 5, включая пустые слоты.
    // false = рисовать только игроков, которые сейчас играют и имеют героя.
    // Это не constant: значение можно переключать во время игры через set.
    boolean WOS_STATS_SHOW_INACTIVE_PLAYERS = true

    // Общий масштаб всего интерфейса. 1.12 = увеличение на 12%.
    // Меняются панель, координаты, строки, текст, иконки и подсказки.
    real WOS_STATS_UI_SCALE = 1.15
    // Local: set by WOS_STATS_Layout for the final screen (frame positions only).
    boolean WOS_STATS_FinalLayout = false
    constant real WOS_STATS_EXPANDED_SHIFT = 0.040

    //=======================================================================
    // НАСТРОЙКА MVP
    // Формула учитывает убийства, нанесённый урон, лечение, танкование и смерти.
    // Делители и веса вынесены сюда для простой балансировки.
    //=======================================================================
    private constant real WOS_STATS_MVP_KILL_WEIGHT = 6.00
    private constant real WOS_STATS_MVP_DEATH_PENALTY = 1.50
    private constant real WOS_STATS_MVP_DAMAGE_DIVISOR = 1000.00
    private constant real WOS_STATS_MVP_HEAL_DIVISOR = 1200.00
    private constant real WOS_STATS_MVP_TAKEN_DIVISOR = 2500.00

    private boolean WOS_STATS_Ready = false
    private integer WOS_STATS_BuildRow = 0
    private trigger WOS_STATS_KeyTrigger = null
    private trigger WOS_STATS_ToggleTrigger = null
    private trigger WOS_STATS_CloseTrigger = null
    private trigger WOS_STATS_OpacityTrigger = null
    private trigger WOS_STATS_ExpandTrigger = null
    private timer WOS_STATS_UpdateTimer = null
    private boolean WOS_STATS_TimerRunning = false

    private framehandle WOS_STATS_Main = null
    // 09.12b: every window part hangs on this anchor (BOTTOMLEFT at 0, 0 = the old
    // absolute coordinates), so the whole F2 window slides with one frame.
    private framehandle WOS_STATS_Anchor = null
    private framehandle WOS_STATS_Inner = null
    private framehandle WOS_STATS_OpaqueBack = null
    private framehandle WOS_STATS_Title = null
    private framehandle WOS_STATS_MatchInfo = null
    private framehandle WOS_STATS_Score = null
    private framehandle WOS_STATS_ScreenshotClock = null
    // 13.12 UI Modern: the game clock is gone from F2; the header shows the
    // match-wide Train kills counter instead (moved here from the top strip).
    private framehandle WOS_STATS_TrainKills = null
    private framehandle WOS_STATS_TrainIcon = null
    private framehandle WOS_STATS_HeaderLine = null
    // 13.12 UI Modern: the header texts hang here, not on Inner, so the Damage tab can
    // hide the table and keep the header.
    private framehandle WOS_STATS_Head = null
    // Per viewer, synced (tab click / F2 / L): F2 shows the Damage Stats details.
    private boolean array WOS_STATS_DamageTab
    // Local, from the last layout: window height and header depth for the Damage tab.
    private boolean array WOS_STATS_PendingOpen
    private real WOS_STATS_ViewWidth = 0.420
    private real WOS_STATS_ViewHeight = 0.290
    private real WOS_STATS_ViewTop = 0.0275
    // Header tabs: 0 = Overview (this table), 1 = Damage (the Damage Stats details).
    private framehandle array WOS_STATS_TabButton
    private framehandle array WOS_STATS_TabBack
    private framehandle array WOS_STATS_TabText
    private trigger WOS_STATS_TabTrigger = null
    private framehandle WOS_STATS_CloseButton = null
    private framehandle WOS_STATS_CloseIcon = null
    private framehandle WOS_STATS_OpacityButton = null
    private framehandle WOS_STATS_OpacityIcon = null
    private framehandle WOS_STATS_ExpandButton = null
    private framehandle WOS_STATS_ExpandIcon = null
    // Checkpoint 23: F3 (clear my numbers) / F4 (load the full-game numbers).
    private framehandle WOS_STATS_ClearButton = null
    private framehandle WOS_STATS_LoadButton = null
    private trigger WOS_STATS_DataTrigger = null
    private trigger WOS_STATS_DataKeys = null

    private framehandle array WOS_STATS_TeamTitle
    private framehandle array WOS_STATS_TeamPlaque
    private framehandle array WOS_STATS_HeaderText
    private framehandle array WOS_STATS_RowBack
    private framehandle array WOS_STATS_RowContent
    private framehandle array WOS_STATS_HeroIcon
    private framehandle array WOS_STATS_MvpText
    // MVP belongs to the leading team; SVP belongs to the trailing team.
    private integer WOS_STATS_SvpPid = -1
    private framehandle array WOS_STATS_MvpHover
    private framehandle array WOS_STATS_PlayerName
    private framehandle array WOS_STATS_KillText
    private framehandle array WOS_STATS_DeathText
    private framehandle array WOS_STATS_DamageText
    private framehandle array WOS_STATS_DamageMagText
    private framehandle array WOS_STATS_HealText
    private framehandle array WOS_STATS_TakenText
    private framehandle array WOS_STATS_TakenMagText
    private framehandle array WOS_STATS_DamageHover
    private framehandle array WOS_STATS_TakenHover
    // Damage share bar under the damage number (local width, frames built in sync).
    private framehandle array WOS_STATS_DamageBarBack
    private framehandle array WOS_STATS_DamageBarFill
    // Local: highest damage of the shown players, the full length of a bar.
    private integer WOS_STATS_MaxDamage = 0
    private framehandle array WOS_STATS_ItemButton
    private framehandle array WOS_STATS_ItemIcon
    private framehandle array WOS_STATS_ItemTooltip
    private framehandle array WOS_STATS_ItemTooltipText
    private framehandle array WOS_STATS_ItemTooltipBox
    private framehandle array WOS_STATS_CombatTooltip
    private framehandle array WOS_STATS_CombatTooltipText
    private framehandle array WOS_STATS_TotalText
    private framehandle array WOS_STATS_TotalLabel
    private framehandle array WOS_STATS_TotalDamageHover
    private framehandle array WOS_STATS_TotalTakenHover

    private integer array WOS_STATS_LastHeroType
    private boolean array WOS_STATS_LastHeroDead
    private integer array WOS_STATS_LastItemId
    private integer array WOS_STATS_LastRowPid
    private boolean array WOS_STATS_IsOpaque
    private boolean array WOS_STATS_IsExpanded
    private boolean array WOS_STATS_IsFinal
    // Periodic refresh gate (local, read-only over synced data): the open window is
    // redrawn only when its data signature changes. On base heroes are invulnerable,
    // nothing changes, so only the clock moves.
    private integer array WOS_STATS_LastDataSig
    private integer WOS_STATS_ArenaRefreshTicks = 0

    // Запоминаем состояние старого F2-интерфейса и возвращаем после закрытия.
    private boolean array WOS_STATS_OldTopVisible
    private boolean array WOS_STATS_OldTakenVisible
    private boolean array WOS_STATS_OldOptionsVisible
    private boolean array WOS_STATS_OldCameraVisible
endglobals

// ===== Checkpoint 27d: performance =====
// The window refreshes every 0.25 s; frames are only touched when a value
// really changed (text / texture / alpha cache) and the layout is recomputed
// only when its inputs change (WOS_STATS_LayoutSignature).
globals
    private hashtable WOS_STATS_Cache = InitHashtable()
    private integer array WOS_STATS_LayoutKey
    // Synchronized snapshot of heroes and items (pid * 6 + slot). The local
    // window only reads these, it never touches units, items or object data.
    private integer array WOS_STATS_SnapHeroType
    private boolean array WOS_STATS_SnapHeroDead
    private string array WOS_STATS_SnapHeroIcon
    private integer array WOS_STATS_SnapItemId
    private string array WOS_STATS_SnapItemName
    private string array WOS_STATS_SnapItemIcon
endglobals

private function WOS_STATS_Text takes framehandle frame, string text returns nothing
    local integer id = GetHandleId(frame)
    if frame == null then
        return
    endif
    if HaveSavedString(WOS_STATS_Cache, id, 0) and LoadStr(WOS_STATS_Cache, id, 0) == text then
        return
    endif
    call SaveStr(WOS_STATS_Cache, id, 0, text)
    call WUI_ThemeText(frame, text)
endfunction

private function WOS_STATS_Tex takes framehandle frame, string texture, integer flag, boolean blend returns nothing
    local integer id = GetHandleId(frame)
    if frame == null then
        return
    endif
    if HaveSavedString(WOS_STATS_Cache, id, 1) and LoadStr(WOS_STATS_Cache, id, 1) == texture then
        return
    endif
    call SaveStr(WOS_STATS_Cache, id, 1, texture)
    call WUI_ThemeTexture(frame, texture, flag, blend)
endfunction

private function WOS_STATS_Alpha takes framehandle frame, integer alpha returns nothing
    local integer id = GetHandleId(frame)
    if frame == null then
        return
    endif
    if HaveSavedInteger(WOS_STATS_Cache, id, 2) and LoadInteger(WOS_STATS_Cache, id, 2) == alpha then
        return
    endif
    call SaveInteger(WOS_STATS_Cache, id, 2, alpha)
    call BlzFrameSetAlpha(frame, alpha)
endfunction

private function WOS_STATS_Vertex takes framehandle frame, integer color returns nothing
    local integer id = GetHandleId(frame)
    if frame == null then
        return
    endif
    if HaveSavedInteger(WOS_STATS_Cache, id, 3) and LoadInteger(WOS_STATS_Cache, id, 3) == color then
        return
    endif
    call SaveInteger(WOS_STATS_Cache, id, 3, color)
    call BlzFrameSetVertexColor(frame, color)
endfunction

private function WOS_STATS_Show takes framehandle frame, boolean visible returns nothing
    if frame != null and BlzFrameIsVisible(frame) != visible then
        call BlzFrameSetVisible(frame, visible)
    endif
endfunction

//===========================================================================
// Форматирование и геометрия
//===========================================================================
private function WOS_STATS_FormatK takes integer value returns string
    // Одинаковое округление в скорборде и HeroIcon.
    return FormatK(value)
endfunction


// The statistics source can briefly underflow while round data is reset.
// Never let that transient value leak into the scoreboard, team total or MVP score.
private function WOS_STATS_NonNegative takes integer value returns integer
    if value < 0 then
        return 0
    endif
    return value
endfunction

private function WOS_STATS_PlayerSlotColor takes integer pid, integer alpha returns integer
    if pid == 0 then
        return BlzConvertColor(alpha, 255, 3, 3)
    elseif pid == 1 then
        return BlzConvertColor(alpha, 0, 66, 255)
    elseif pid == 2 then
        return BlzConvertColor(alpha, 28, 230, 185)
    elseif pid == 3 then
        return BlzConvertColor(alpha, 84, 0, 129)
    elseif pid == 4 then
        return BlzConvertColor(alpha, 255, 252, 1)
    elseif pid == 5 then
        return BlzConvertColor(alpha, 254, 138, 14)
    elseif pid == 6 then
        return BlzConvertColor(alpha, 32, 192, 0)
    elseif pid == 7 then
        return BlzConvertColor(alpha, 229, 91, 176)
    elseif pid == 8 then
        return BlzConvertColor(alpha, 149, 150, 151)
    endif
    return BlzConvertColor(alpha, 126, 191, 241)
endfunction

// 13.12 UI Modern: header text of the match-wide Train kills counter (no game clock).
private function WOS_STATS_TrainKillsText takes nothing returns string
    return "|cffffd36b" + I2S(TrainKill) + "|r"
endfunction

// Team plaque caption: team name in its colour, the round wins muted after it.
private function WOS_STATS_TeamCaption takes integer team returns string
    local integer wins = Team1Round
    local string caption = "|cffff5a5aWos Enjoyers|r"
    if team == 1 then
        set wins = Team2Round
        set caption = "|cff5b9bffWos Haters|r"
    endif
    if wins == 1 then
        return caption + "   " + WOS_STATS_C_CAPTION + "1 win|r"
    endif
    return caption + "   " + WOS_STATS_C_CAPTION + I2S(wins) + " wins|r"
endfunction

private function WOS_STATS_Percent takes integer part, integer total returns string
    if total <= 0 then
        return "0.0%"
    endif
    return R2SW(100.00 * I2R(part) / I2R(total), 0, 1) + "%"
endfunction

private function WOS_STATS_OneLine takes string value returns string
    local integer index = 0
    local integer length = StringLength(value)
    local string result = ""

    loop
        exitwhen index >= length
        if index + 2 <= length and SubString(value, index, index + 2) == "|n" then
            set index = index + 2
        else
            set result = result + SubString(value, index, index + 1)
            set index = index + 1
        endif
    endloop
    return result
endfunction

private function WOS_STATS_ColumnX takes integer column returns real
    // Checkpoint 25: kills and deaths are two columns in the compact view too.
    if column == 0 then
        return 0.326
    elseif column == 1 then
        return 0.358
    elseif column == 2 then
        return 0.405
    elseif column == 3 then
        return 0.455
    endif
    return 0.490
endfunction

private function WOS_STATS_ColumnWidth takes integer column returns real
    if column == 0 then
        return 0.028
    elseif column == 1 then
        return 0.028
    elseif column == 2 then
        return 0.052
    elseif column == 3 then
        return 0.042
    endif
    return 0.042
endfunction

// Семь отдельных статистических колонок подробного режима:
// Kills, Deaths, Physical/Magical Dealt, Heal, Physical/Magical Taken.
// Checkpoint 22: damage dealt and damage taken are again ONE column each:
// the total on top, a small coloured "phys / mag" breakdown right under it.
// Columns 2/3 = dealt (total/breakdown), 5/6 = taken (total/breakdown).
private function WOS_STATS_ExpandedColumnX takes integer column returns real
    if column == 0 then
        return 0.240
    elseif column == 1 then
        return 0.285
    elseif column == 2 or column == 3 then
        // 12.11: centre moved right with the wider column so "... mag" is not cut.
        return 0.373
    elseif column == 4 then
        return 0.450
    endif
    return 0.535
endfunction

private function WOS_STATS_ExpandedColumnWidth takes integer column returns real
    if column == 0 or column == 1 then
        return 0.040
    elseif column == 2 or column == 3 then
        return 0.115 // DAMAGE DEALT: wider to the right (breakdown "phys / mag")
    elseif column == 4 then
        return 0.045
    endif
    return 0.095
endfunction

private function WOS_STATS_Breakdown takes integer physical, integer magical returns string
    return "|cffff8a73" + WOS_STATS_FormatK(physical) + " phys|r  |cff8d96a3/|r  |cff7caefa" + WOS_STATS_FormatK(magical) + " mag|r"
endfunction

private function WOS_STATS_RowY takes integer row returns real
    if row < WOS_STATS_TEAM_SIZE then
        return 0.428 - I2R(row) * WOS_STATS_ROW_STEP
    endif
    return 0.313 - I2R(row - WOS_STATS_TEAM_SIZE) * WOS_STATS_ROW_STEP
endfunction

// Возвращает pid из сохранённых Captain-составов без запасных подстановок.
private function WOS_STATS_GetCaptainPidForRowRaw takes integer row returns integer
    local integer teamSlot

    if row < 0 or row >= WOS_STATS_PLAYER_COUNT then
        return -1
    endif
    if row < WOS_STATS_TEAM_SIZE then
        if row < FullTeam1Size then
            return FullTeam1[row]
        endif
        return -1
    endif
    set teamSlot = row - WOS_STATS_TEAM_SIZE
    if teamSlot < FullTeam2Size then
        return FullTeam2[teamSlot]
    endif
    return -1
endfunction

// Один pid разрешён только в первой найденной строке. Это защищает табло,
// даже если внешняя логика состава временно записала игрока повторно.
private function WOS_STATS_IsCaptainPidUsedBeforeRow takes integer pid, integer row returns boolean
    local integer previousRow = 0

    loop
        exitwhen previousRow >= row
        if WOS_STATS_GetCaptainPidForRowRaw(previousRow) == pid then
            return true
        endif
        set previousRow = previousRow + 1
    endloop
    return false
endfunction

// Проверяет, присутствует ли игрок хотя бы в одной сохранённой команде.
// Такой pid нельзя повторно показывать как запасной номер пустой строки.
private function WOS_STATS_IsCaptainPidSaved takes integer pid returns boolean
    local integer row = 0

    loop
        exitwhen row >= WOS_STATS_PLAYER_COUNT
        if WOS_STATS_GetCaptainPidForRowRaw(row) == pid then
            return true
        endif
        set row = row + 1
    endloop
    return false
endfunction

private function WOS_STATS_GetPidForRow takes integer row returns integer
    local integer pid

    if CaptainMode then
        // После окончания матча CapPickPhase может быть уже сброшен, но
        // финальная таблица всё равно должна брать сохранённые составы команд.
        if CapPickPhase < 4 and END1 == 0 then
            return -1
        endif
        set pid = WOS_STATS_GetCaptainPidForRowRaw(row)
        if pid < 0 or pid >= WOS_STATS_PLAYER_COUNT then
            return -1
        endif
        if WOS_STATS_IsCaptainPidUsedBeforeRow(pid, row) then
            return -1
        endif
        return pid
    endif
    return row
endfunction

// После формирования составов запасной pid разрешён только игрокам, которых
// вообще нет в сохранённых командах. Поэтому неактивные игроки остаются
// видимыми, но уже назначенный игрок не может появиться второй раз.
private function WOS_STATS_GetDisplayPidForRow takes integer row returns integer
    local integer pid = WOS_STATS_GetPidForRow(row)

    if pid < 0 and WOS_STATS_SHOW_INACTIVE_PLAYERS then
        if not CaptainMode or (CapPickPhase < 4 and END1 == 0) then
            return row
        endif
        if not WOS_STATS_IsCaptainPidSaved(row) then
            return row
        endif
    endif
    return pid
endfunction

private function WOS_STATS_ShouldDisplayPid takes integer pid returns boolean
    if pid < 0 or pid >= WOS_STATS_PLAYER_COUNT then
        return false
    endif
    if WOS_STATS_SHOW_INACTIVE_PLAYERS then
        return true
    endif
    return Hero[pid] != null and GetPlayerSlotState(Player(pid)) == PLAYER_SLOT_STATE_PLAYING
endfunction

//===========================================================================
// Единый масштаб интерфейса
// X масштабируется относительно центра экрана, Y — относительно верхнего
// края панели. Поэтому увеличение не уводит верхнюю рамку за предел экрана.
//===========================================================================
private function WOS_STATS_GetUIScale takes nothing returns real
    if WOS_STATS_UI_SCALE < 0.50 then
        return 0.50
    elseif WOS_STATS_UI_SCALE > 1.50 then
        return 1.50
    endif
    return WOS_STATS_UI_SCALE
endfunction

// Expanded board (also the final screen): items keep their place, the name block
// moves right and the column gaps shrink; everything sits WOS_STATS_EXPANDED_SHIFT
// further left, clear of the right menu. The freed left side shows the chat (final).
// Local presentation only.
private function WOS_STATS_SqueezeX takes real x returns real
    if x >= 0.621 then
        return x
    elseif x < 0.225 then
        return x + 0.130
    elseif x < 0.240 then
        return 0.355 + (x - 0.225) * 0.200
    elseif x < 0.285 then
        return 0.358 + (x - 0.240) * 0.778
    elseif x < 0.365 then
        return 0.393 + (x - 0.285) * 0.838
    elseif x < 0.450 then
        return 0.460 + (x - 0.365) * 0.765
    elseif x < 0.535 then
        return 0.525 + (x - 0.450) * 0.624
    endif
    return 0.578 + (x - 0.535) * 0.500
endfunction

private function WOS_STATS_FinalX takes real x returns real
    if not WOS_STATS_FinalLayout then
        return x
    endif
    return WOS_STATS_SqueezeX(x) - WOS_STATS_EXPANDED_SHIFT
endfunction

private function WOS_STATS_ScaleX takes real x returns real
    return WOS_STATS_PANEL_X + (WOS_STATS_FinalX(x) - WOS_STATS_PANEL_X) * WOS_STATS_GetUIScale()
endfunction

private function WOS_STATS_ScaleY takes real y returns real
    return WOS_STATS_PANEL_TOP - (WOS_STATS_PANEL_TOP - y) * WOS_STATS_GetUIScale()
endfunction

private function WOS_STATS_ScaleSize takes real value returns real
    return value * WOS_STATS_GetUIScale()
endfunction

private function WOS_STATS_CreateText takes framehandle parent, real x, real y, real width, real height, real scale, textaligntype horizontal, string value, integer context returns framehandle
    local framehandle textFrame = BlzCreateFrameByType("TEXT", "WosStatsText", parent, "", context)

    // 09.12c: scale first, then the scale-aware anchor point (text no longer drifts).
    call WUI_AnchoredSetScale(textFrame, scale * WOS_STATS_GetUIScale())
    call WUI_AnchoredAt(textFrame, WOS_STATS_Anchor, WOS_STATS_ScaleX(x), WOS_STATS_ScaleY(y))
    call BlzFrameSetSize(textFrame, WOS_STATS_ScaleSize(width), WOS_STATS_ScaleSize(height))
    call BlzFrameSetTextAlignment(textFrame, TEXT_JUSTIFY_MIDDLE, horizontal)
    call WOS_STATS_Text(textFrame, value)
    return textFrame
endfunction

private function WOS_STATS_CreateBackdrop takes framehandle parent, string texture, real x, real y, real width, real height, integer alpha, integer context returns framehandle
    local framehandle back = BlzCreateFrameByType("BACKDROP", "WosStatsBackdrop", parent, "", context)

    call BlzFrameSetPoint(back, FRAMEPOINT_CENTER, WOS_STATS_Anchor, FRAMEPOINT_BOTTOMLEFT, WOS_STATS_ScaleX(x), WOS_STATS_ScaleY(y))
    call BlzFrameSetSize(back, WOS_STATS_ScaleSize(width), WOS_STATS_ScaleSize(height))
    call WOS_STATS_Tex(back, texture, 0, true)
    call WOS_STATS_Alpha(back, alpha)
    return back
endfunction

private function WOS_STATS_CreateHoverArea takes framehandle parent, real x, real y, real width, real height, integer context returns framehandle
    local framehandle hover = BlzCreateFrameByType("BUTTON", "WosStatsHoverArea", parent, "", context)

    call WUI_RegisterPassiveFocus(hover)
    call BlzFrameSetPoint(hover, FRAMEPOINT_CENTER, WOS_STATS_Anchor, FRAMEPOINT_BOTTOMLEFT, WOS_STATS_ScaleX(x), WOS_STATS_ScaleY(y))
    call BlzFrameSetSize(hover, WOS_STATS_ScaleSize(width), WOS_STATS_ScaleSize(height))
    call WOS_STATS_Alpha(hover, 0)
    call BlzFrameSetLevel(hover, 20)
    return hover
endfunction

//===========================================================================
// Подсказки
//===========================================================================
private function WOS_STATS_VisibleTextLength takes string text returns integer
    local integer index = 0
    local integer length = StringLength(text)
    local integer visibleLength = 0

    loop
        exitwhen index >= length
        if index + 10 <= length and SubString(text, index, index + 2) == "|c" then
            set index = index + 10
        elseif index + 2 <= length and SubString(text, index, index + 2) == "|r" then
            set index = index + 2
        else
            set visibleLength = visibleLength + 1
            set index = index + 1
        endif
    endloop
    return visibleLength
endfunction

// Local: the box handle is cached at creation (BlzFrameGetParent here would
// allocate a new handle on one client only -> desync).
private function WOS_STATS_ResizeItemTooltip takes integer index, string itemName returns nothing
    local framehandle tooltip = WOS_STATS_ItemTooltipBox[index]
    local real width = 0.010 + I2R(WOS_STATS_VisibleTextLength(itemName)) * 0.0030

    if width < 0.032 then
        set width = 0.032
    elseif width > 0.110 then
        set width = 0.110
    endif
    call BlzFrameSetSize(tooltip, WOS_STATS_ScaleSize(width), WOS_STATS_ScaleSize(0.016))
    set tooltip = null
endfunction

private function WOS_STATS_CreateItemTooltip takes framehandle whichFrame, integer index returns nothing
    local framehandle tooltip = BlzCreateFrameByType("BACKDROP", "WosStatsItemTooltip", WOS_STATS_Main, "", 5000 + index)
    local framehandle tooltipText = BlzCreateFrameByType("TEXT", "WosStatsItemTooltipText", tooltip, "", 5000 + index)

    call BlzFrameSetPoint(tooltip, FRAMEPOINT_BOTTOM, whichFrame, FRAMEPOINT_TOP, 0.0, WOS_STATS_ScaleSize(0.002))
    call BlzFrameSetSize(tooltip, WOS_STATS_ScaleSize(0.040), WOS_STATS_ScaleSize(0.016))
    call WOS_STATS_Tex(tooltip, WOS_STATS_TEX_TOOLTIP, 0, true)
    call WOS_STATS_Alpha(tooltip, WOS_STATS_TOOLTIP_ALPHA)
    call BlzFrameSetLevel(tooltip, 80)
    call BlzFrameSetAllPoints(tooltipText, tooltip)
    call BlzFrameSetTextAlignment(tooltipText, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
    call BlzFrameSetScale(tooltipText, 0.64 * WOS_STATS_GetUIScale())
    call WOS_STATS_Text(tooltipText, "")
    call BlzFrameSetVisible(tooltip, false)
    call BlzFrameSetTooltip(whichFrame, tooltip)

    set WOS_STATS_ItemTooltip[index] = tooltip
    set WOS_STATS_ItemTooltipText[index] = tooltipText
    set WOS_STATS_ItemTooltipBox[index] = tooltip
    set tooltip = null
    set tooltipText = null
endfunction

private function WOS_STATS_CreateCombatTooltip takes framehandle whichFrame, integer index returns nothing
    local framehandle tooltip = BlzCreateFrameByType("BACKDROP", "WosStatsCombatTooltip", WOS_STATS_Main, "", 5200 + index)
    local framehandle tooltipText = BlzCreateFrameByType("TEXT", "WosStatsCombatTooltipText", tooltip, "", 5200 + index)

    call BlzFrameSetPoint(tooltip, FRAMEPOINT_BOTTOM, whichFrame, FRAMEPOINT_TOP, 0.0, WOS_STATS_ScaleSize(0.002))
    call BlzFrameSetSize(tooltip, WOS_STATS_ScaleSize(0.105), WOS_STATS_ScaleSize(0.046))
    call WOS_STATS_Tex(tooltip, WOS_STATS_TEX_TOOLTIP, 0, true)
    call WOS_STATS_Alpha(tooltip, WOS_STATS_TOOLTIP_ALPHA)
    call BlzFrameSetLevel(tooltip, 85)
    call BlzFrameSetAllPoints(tooltipText, tooltip)
    call BlzFrameSetTextAlignment(tooltipText, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
    call BlzFrameSetScale(tooltipText, 0.62 * WOS_STATS_GetUIScale())
    call WOS_STATS_Text(tooltipText, "")
    call BlzFrameSetVisible(tooltip, false)
    call BlzFrameSetTooltip(whichFrame, tooltip)

    set WOS_STATS_CombatTooltip[index] = tooltip
    set WOS_STATS_CombatTooltipText[index] = tooltipText
    set tooltip = null
    set tooltipText = null
endfunction

private function WOS_STATS_SetCombatTooltipText takes integer index, string title, integer physical, integer magical returns nothing
    local integer total = physical + magical
    local integer longest = StringLength(title)
    local integer current
    local real width
    local framehandle tooltip = WOS_STATS_CombatTooltip[index]
    local string physicalLine = "Physical: " + I2S(physical) + " (" + WOS_STATS_Percent(physical, total) + ")"
    local string magicalLine = "Magical: " + I2S(magical) + " (" + WOS_STATS_Percent(magical, total) + ")"
    local string totalLine = "Total: " + I2S(total)

    set current = StringLength(physicalLine)
    if current > longest then
        set longest = current
    endif
    set current = StringLength(magicalLine)
    if current > longest then
        set longest = current
    endif
    set current = StringLength(totalLine)
    if current > longest then
        set longest = current
    endif
    set width = 0.010 + I2R(longest) * 0.0030
    if width < 0.078 then
        set width = 0.078
    elseif width > 0.135 then
        set width = 0.135
    endif
    call BlzFrameSetSize(tooltip, WOS_STATS_ScaleSize(width), WOS_STATS_ScaleSize(0.046))

    call WOS_STATS_Text(WOS_STATS_CombatTooltipText[index], "|cffffd36b" + title + "|r\n|cffff7777Physical: |r" + I2S(physical) + "  |cff9aa7b4(" + WOS_STATS_Percent(physical, total) + ")|r\n|cff6fa8ffMagical: |r" + I2S(magical) + "  |cff9aa7b4(" + WOS_STATS_Percent(magical, total) + ")|r\n|cffffffffTotal: " + I2S(total) + "|r")
    set tooltip = null
    set physicalLine = null
    set magicalLine = null
    set totalLine = null
endfunction

private function WOS_STATS_SetDamageTooltip takes integer row, integer physical, integer magical returns nothing
    call WOS_STATS_SetCombatTooltipText(row * 2, "DAMAGE DEALT", physical, magical)
endfunction

private function WOS_STATS_SetTakenTooltip takes integer row, integer physical, integer magical returns nothing
    call WOS_STATS_SetCombatTooltipText(row * 2 + 1, "DAMAGE TAKEN", physical, magical)
endfunction

private function WOS_STATS_CreateSimpleTooltip takes framehandle whichFrame, string value, real width, real height, integer context returns nothing
    local framehandle tooltip = BlzCreateFrameByType("BACKDROP", "WosStatsSimpleTooltip", WOS_STATS_Main, "", context)
    local framehandle tooltipText = BlzCreateFrameByType("TEXT", "WosStatsSimpleTooltipText", tooltip, "", context)

    call BlzFrameSetPoint(tooltip, FRAMEPOINT_BOTTOM, whichFrame, FRAMEPOINT_TOP, 0.0, WOS_STATS_ScaleSize(0.002))
    call BlzFrameSetSize(tooltip, WOS_STATS_ScaleSize(width), WOS_STATS_ScaleSize(height))
    call WOS_STATS_Tex(tooltip, WOS_STATS_TEX_TOOLTIP, 0, true)
    call WOS_STATS_Alpha(tooltip, WOS_STATS_TOOLTIP_ALPHA)
    call BlzFrameSetLevel(tooltip, 85)
    call BlzFrameSetAllPoints(tooltipText, tooltip)
    call BlzFrameSetTextAlignment(tooltipText, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
    call BlzFrameSetScale(tooltipText, 0.60 * WOS_STATS_GetUIScale())
    call WOS_STATS_Text(tooltipText, value)
    call BlzFrameSetVisible(tooltip, false)
    call BlzFrameSetTooltip(whichFrame, tooltip)

    set tooltip = null
    set tooltipText = null
endfunction

//===========================================================================
// MVP
//===========================================================================
// До конца матча игрок видит свои текущие значения без суффикса All,
// а статистику остальных игроков — из накопительных массивов *All.
// После END1 == 1 накопительные значения используются для всех строк.
private function WOS_STATS_UseAllStats takes integer viewerPid, integer pid returns boolean
    return END1 == 1 or viewerPid != pid
endfunction

private function WOS_STATS_GetDamagePhysical takes integer viewerPid, integer pid returns integer
    if WOS_STATS_UseAllStats(viewerPid, pid) then
        return PlayerDamagePhysAll[pid]
    endif
    return PlayerDamagePhys[pid]
endfunction

private function WOS_STATS_GetDamageMagical takes integer viewerPid, integer pid returns integer
    if WOS_STATS_UseAllStats(viewerPid, pid) then
        return PlayerDamageMagAll[pid]
    endif
    return PlayerDamageMag[pid]
endfunction

private function WOS_STATS_GetTakenPhysical takes integer viewerPid, integer pid returns integer
    if WOS_STATS_UseAllStats(viewerPid, pid) then
        return R2I(PlayerDamageTakenPhysAll[pid])
    endif
    return R2I(PlayerDamageTakenPhys[pid])
endfunction

private function WOS_STATS_GetTakenMagical takes integer viewerPid, integer pid returns integer
    if WOS_STATS_UseAllStats(viewerPid, pid) then
        return R2I(PlayerDamageTakenMagAll[pid])
    endif
    return R2I(PlayerDamageTakenMag[pid])
endfunction

private function WOS_STATS_GetHeal takes integer viewerPid, integer pid returns integer
    if WOS_STATS_UseAllStats(viewerPid, pid) then
        return WOS_STATS_NonNegative(PlayerHealAll[pid])
    endif
    return WOS_STATS_NonNegative(PlayerHeal[pid])
endfunction

private function WOS_STATS_MvpScore takes integer viewerPid, integer pid returns real
    local integer damage = WOS_STATS_GetDamagePhysical(viewerPid, pid) + WOS_STATS_GetDamageMagical(viewerPid, pid)
    local integer taken = WOS_STATS_GetTakenPhysical(viewerPid, pid) + WOS_STATS_GetTakenMagical(viewerPid, pid)

    return I2R(PlayerKill[pid]) * WOS_STATS_MVP_KILL_WEIGHT - I2R(PlayerDeath[pid]) * WOS_STATS_MVP_DEATH_PENALTY + I2R(damage) / WOS_STATS_MVP_DAMAGE_DIVISOR + I2R(WOS_STATS_GetHeal(viewerPid, pid)) / WOS_STATS_MVP_HEAL_DIVISOR + I2R(taken) / WOS_STATS_MVP_TAKEN_DIVISOR
endfunction

// Best score of one team (0 = team 1, 1 = team 2). Captain drafts mix the
// player slots, so the team comes from IsInTeam1, not from pid / 5.
private function WOS_STATS_GetTeamBestPid takes integer viewerPid, integer team returns integer
    local integer pid = 0
    local integer bestPid = -1
    local real score
    local real bestScore = 0.00
    loop
        exitwhen pid >= WOS_STATS_PLAYER_COUNT
        if Hero[pid] != null and WOS_STATS_ShouldDisplayPid(pid) and IsInTeam1(pid) == (team == 0) then
            set score = WOS_STATS_MvpScore(viewerPid, pid)
            if bestPid < 0 or score > bestScore or (score == bestScore and PlayerKill[pid] > PlayerKill[bestPid]) then
                set bestScore = score
                set bestPid = pid
            endif
        endif
        set pid = pid + 1
    endloop
    return bestPid
endfunction

private function WOS_STATS_GetMvpPid takes integer viewerPid returns integer
    if Team1Round > Team2Round then
        return WOS_STATS_GetTeamBestPid(viewerPid, 0)
    elseif Team2Round > Team1Round then
        return WOS_STATS_GetTeamBestPid(viewerPid, 1)
    endif
    // No winning or losing side at a tied score.
    return -1
endfunction

//===========================================================================
// Обновление строк, предметов и итогов
//===========================================================================
// Synchronized: runs on every client before any local refresh. Item handles,
// object names and icons are read here, so a death or round end that changes
// heroes/items while one player has F2 open cannot diverge that client.
private function WOS_STATS_Snapshot takes nothing returns nothing
    local integer pid = 0
    local integer slot
    local integer index
    local integer itemId
    local integer heroType
    local unit heroUnit
    local item whichItem

    loop
        exitwhen pid >= WOS_STATS_PLAYER_COUNT
        set heroUnit = Hero[pid]
        set heroType = 0
        if heroUnit != null then
            set heroType = GetUnitTypeId(heroUnit)
        endif
        if heroType != WOS_STATS_SnapHeroType[pid] then
            set WOS_STATS_SnapHeroType[pid] = heroType
            if heroType != 0 then
                set WOS_STATS_SnapHeroIcon[pid] = BlzGetAbilityIcon(heroType)
            endif
        endif
        set WOS_STATS_SnapHeroDead[pid] = heroType != 0 and IsUnitType(heroUnit, UNIT_TYPE_DEAD)
        set slot = 0
        loop
            exitwhen slot >= WOS_STATS_ITEM_COUNT
            set index = pid * WOS_STATS_ITEM_COUNT + slot
            set itemId = 0
            if heroType != 0 then
                set whichItem = UnitItemInSlot(heroUnit, slot)
                if whichItem != null then
                    set itemId = GetItemTypeId(whichItem)
                endif
                set whichItem = null
            endif
            if itemId != WOS_STATS_SnapItemId[index] then
                set WOS_STATS_SnapItemId[index] = itemId
                if itemId != 0 then
                    set WOS_STATS_SnapItemName[index] = GetObjectName(itemId)
                    set WOS_STATS_SnapItemIcon[index] = BlzGetAbilityIcon(itemId)
                endif
            endif
            set slot = slot + 1
        endloop
        set pid = pid + 1
    endloop
    set heroUnit = null
endfunction

private function WOS_STATS_UpdateItems takes integer row, integer pid returns nothing
    local integer slot = 0
    local integer index
    local integer snap
    local integer itemId
    local string itemName

    loop
        exitwhen slot >= WOS_STATS_ITEM_COUNT
        set index = row * WOS_STATS_ITEM_COUNT + slot
        set snap = pid * WOS_STATS_ITEM_COUNT + slot
        set itemId = WOS_STATS_SnapItemId[snap]

        if itemId == 0 then
            call WOS_STATS_Show(WOS_STATS_ItemButton[index], false)
        else
            call WOS_STATS_Show(WOS_STATS_ItemButton[index], true)
            if WOS_STATS_LastItemId[index] != itemId then
                set itemName = WOS_STATS_SnapItemName[snap]
                call WOS_STATS_Tex(WOS_STATS_ItemIcon[index], WOS_STATS_SnapItemIcon[snap], 0, false)
                call WOS_STATS_ResizeItemTooltip(index, itemName)
                call WOS_STATS_Text(WOS_STATS_ItemTooltipText[index], "|cffffffff" + itemName + "|r")
            endif
        endif

        set WOS_STATS_LastItemId[index] = itemId
        set slot = slot + 1
    endloop
endfunction

private function WOS_STATS_ClearItems takes integer row returns nothing
    local integer slot = 0
    local integer index

    loop
        exitwhen slot >= WOS_STATS_ITEM_COUNT
        set index = row * WOS_STATS_ITEM_COUNT + slot
        set WOS_STATS_LastItemId[index] = 0
        call WOS_STATS_Show(WOS_STATS_ItemButton[index], false)
        set slot = slot + 1
    endloop
endfunction

// 13.12 UI Modern: damage share bar (local). Full length = top damage of the shown players.
private function WOS_STATS_SetDamageBar takes integer row, integer damage, boolean expanded returns nothing
    local real width = WOS_STATS_BAR_WIDTH
    local real share = 0.0
    if expanded then
        set width = WOS_STATS_EXPANDED_BAR_WIDTH
    endif
    if WOS_STATS_MaxDamage > 0 and damage > 0 then
        set share = I2R(damage) / I2R(WOS_STATS_MaxDamage)
        if share > 1.0 then
            set share = 1.0
        elseif share < 0.04 then
            set share = 0.04
        endif
    endif
    call WOS_STATS_Show(WOS_STATS_DamageBarFill[row], share > 0.0)
    if share > 0.0 then
        call BlzFrameSetSize(WOS_STATS_DamageBarFill[row], WOS_STATS_ScaleSize(width * share), WOS_STATS_ScaleSize(WOS_STATS_BAR_HEIGHT))
    endif
endfunction

private function WOS_STATS_UpdateRow takes integer row, integer viewerPid, integer mvpPid returns nothing
    local integer pid = WOS_STATS_GetDisplayPidForRow(row)
    local integer heroType
    local integer damagePhysical
    local integer damageMagical
    local integer takenPhysical
    local integer takenMagical
    local integer rowAlpha
    local string heroTexture
    local string playerName
    local boolean playerLeft
    local boolean heroDead
    local boolean expanded = WOS_STATS_IsExpanded[viewerPid]
    local boolean opaque = WOS_STATS_IsOpaque[viewerPid]

    if not WOS_STATS_ShouldDisplayPid(pid) then
        call WOS_STATS_Show(WOS_STATS_RowBack[row], false)
        call WOS_STATS_Show(WOS_STATS_RowContent[row], false)
        call WOS_STATS_ClearItems(row)
        set WOS_STATS_LastRowPid[row] = -1
        set WOS_STATS_LastHeroType[row] = 0
        set WOS_STATS_LastHeroDead[row] = false
        return
    endif

    set heroType = WOS_STATS_SnapHeroType[pid]
    set damagePhysical = WOS_STATS_GetDamagePhysical(viewerPid, pid)
    set damageMagical = WOS_STATS_GetDamageMagical(viewerPid, pid)
    set takenPhysical = WOS_STATS_GetTakenPhysical(viewerPid, pid)
    set takenMagical = WOS_STATS_GetTakenMagical(viewerPid, pid)
    call WOS_STATS_Show(WOS_STATS_RowBack[row], true)
    call WOS_STATS_Show(WOS_STATS_RowContent[row], true)

    if heroType == 0 then
        if WOS_STATS_LastRowPid[row] != pid or WOS_STATS_LastHeroType[row] != 0 or WOS_STATS_LastHeroDead[row] then
            call WOS_STATS_Tex(WOS_STATS_HeroIcon[row], WOS_STATS_TEX_EMPTY, 0, false)
        endif
        set WOS_STATS_LastHeroType[row] = 0
        set WOS_STATS_LastHeroDead[row] = false
        call WOS_STATS_ClearItems(row)
    else
        set heroDead = WOS_STATS_SnapHeroDead[pid]
        if WOS_STATS_LastRowPid[row] != pid or WOS_STATS_LastHeroType[row] != heroType or WOS_STATS_LastHeroDead[row] != heroDead then
            set heroTexture = WOS_STATS_SnapHeroIcon[pid]
            if heroDead then
                set heroTexture = ConvertBTNtoDISBTN(heroTexture)
            endif
            call WOS_STATS_Tex(WOS_STATS_HeroIcon[row], heroTexture, 0, false)
            set WOS_STATS_LastHeroType[row] = heroType
            set WOS_STATS_LastHeroDead[row] = heroDead
        endif
    endif

    set playerName = WOS_STATS_OneLine(SplitName(GetPlayerName(Player(pid))))
    if StringLength(playerName) == 0 then
        set playerName = "Player " + I2S(pid + 1)
    endif
    // На финальном экране не затемняем строки после Victory/Defeat,
    // поскольку движок уже может пометить игроков как вышедших.
    set playerLeft = GetPlayerSlotState(Player(pid)) != PLAYER_SLOT_STATE_PLAYING and not WOS_STATS_IsFinal[viewerPid]

    // Rows without a label hide the empty text and its hint area (fewer drawn frames).
    if pid == mvpPid then
        call WOS_STATS_Text(WOS_STATS_MvpText[row], "|cffffd36bMVP|r")
    elseif pid == WOS_STATS_SvpPid then
        call WOS_STATS_Text(WOS_STATS_MvpText[row], "|cffc6cbd1SVP|r")
    else
        call WOS_STATS_Text(WOS_STATS_MvpText[row], "")
    endif
    call WOS_STATS_Show(WOS_STATS_MvpText[row], pid == mvpPid or pid == WOS_STATS_SvpPid)
    call WOS_STATS_Show(WOS_STATS_MvpHover[row], pid == mvpPid or pid == WOS_STATS_SvpPid)

    // Р‘РµР»Р°СЏ С‚РµРєСЃС‚СѓСЂР° РѕРєСЂР°С€РёРІР°РµС‚СЃСЏ РІ С†РІРµС‚ СЃР»РѕС‚Р° РІ РѕР±РѕРёС… СЂРµР¶РёРјР°С… С„РѕРЅР°.
    // РњРµРЅСЏРµС‚СЃСЏ С‚РѕР»СЊРєРѕ Р°Р»СЊС„Р°: РЅР° РЅРµРїСЂРѕР·СЂР°С‡РЅРѕРј С„РѕРЅРµ РїРѕР»РѕСЃС‹ РЅР°СЃС‹С‰РµРЅРЅРµРµ.
    // 13.12 UI Modern: flat zebra rows (row-a / row-b), the viewer's row with the gold
    // accent on its left edge (row-self). Content is a sibling layer, so the row alpha
    // never touches portrait, text or items. Both opacity modes use the same strips.
    if playerLeft then
        call WOS_STATS_Text(WOS_STATS_PlayerName[row], "|cff777777" + playerName + "|r")
        call WOS_STATS_Tex(WOS_STATS_RowBack[row], WOS_STATS_TEX_ROW_B, 0, true)
        set rowAlpha = 110
    elseif pid == viewerPid then
        call WOS_STATS_Text(WOS_STATS_PlayerName[row], "|cffffd36b" + playerName + "|r")
        call WOS_STATS_Tex(WOS_STATS_RowBack[row], WOS_STATS_TEX_ROW_SELF, 0, true)
        set rowAlpha = 255
    else
        call WOS_STATS_Text(WOS_STATS_PlayerName[row], GetPlayerColorString(Player(pid)) + playerName + "|r")
        if row - (row / 2) * 2 == 0 then
            call WOS_STATS_Tex(WOS_STATS_RowBack[row], WOS_STATS_TEX_ROW_A, 0, true)
        else
            call WOS_STATS_Tex(WOS_STATS_RowBack[row], WOS_STATS_TEX_ROW_B, 0, true)
        endif
        set rowAlpha = 255
    endif
    if not opaque then
        set rowAlpha = rowAlpha * 3 / 4
    endif
    call WOS_STATS_Vertex(WOS_STATS_RowBack[row], BlzConvertColor(255, 255, 255, 255))
    call WOS_STATS_Alpha(WOS_STATS_RowBack[row], rowAlpha)

    // Numbers: kills white, deaths muted, damage white (its bar carries the colour),
    // heal green, taken light grey.
    call WOS_STATS_Text(WOS_STATS_KillText[row], "|cffffffff" + I2S(PlayerKill[pid]) + "|r")
    call WOS_STATS_Text(WOS_STATS_DeathText[row], "|cffa9b1bb" + I2S(PlayerDeath[pid]) + "|r")
    call WOS_STATS_Text(WOS_STATS_DamageText[row], "|cffffffff" + WOS_STATS_FormatK(damagePhysical + damageMagical) + "|r")
    call WOS_STATS_Text(WOS_STATS_TakenText[row], "|cffd7dce2" + WOS_STATS_FormatK(takenPhysical + takenMagical) + "|r")
    if expanded then
        call WOS_STATS_Text(WOS_STATS_DamageMagText[row], WOS_STATS_Breakdown(damagePhysical, damageMagical))
        call WOS_STATS_Text(WOS_STATS_TakenMagText[row], WOS_STATS_Breakdown(takenPhysical, takenMagical))
    endif
    call WOS_STATS_SetDamageBar(row, damagePhysical + damageMagical, expanded)
    call WOS_STATS_Text(WOS_STATS_HealText[row], "|cff63e692" + WOS_STATS_FormatK(WOS_STATS_GetHeal(viewerPid, pid)) + "|r")
    call WOS_STATS_SetDamageTooltip(row, damagePhysical, damageMagical)
    call WOS_STATS_SetTakenTooltip(row, takenPhysical, takenMagical)
    if heroType != 0 then
        call WOS_STATS_UpdateItems(row, pid)
    endif

    set WOS_STATS_LastRowPid[row] = pid
endfunction

private function WOS_STATS_UpdateTeamTotal takes integer viewerPid, integer team, boolean expanded returns nothing
    local integer row = team * WOS_STATS_TEAM_SIZE
    local integer rowEnd = row + WOS_STATS_TEAM_SIZE
    local integer pid
    local integer kills = 0
    local integer deaths = 0
    local integer damagePhysical = 0
    local integer damageMagical = 0
    local integer heal = 0
    local integer takenPhysical = 0
    local integer takenMagical = 0
    local integer base = team * 7

    loop
        exitwhen row >= rowEnd
        set pid = WOS_STATS_GetPidForRow(row)
        if WOS_STATS_ShouldDisplayPid(pid) then
            if Hero[pid] != null then
                set kills = kills + PlayerKill[pid]
                set deaths = deaths + PlayerDeath[pid]
                set damagePhysical = damagePhysical + WOS_STATS_GetDamagePhysical(viewerPid, pid)
                set damageMagical = damageMagical + WOS_STATS_GetDamageMagical(viewerPid, pid)
                set heal = heal + WOS_STATS_GetHeal(viewerPid, pid)
                set takenPhysical = takenPhysical + WOS_STATS_GetTakenPhysical(viewerPid, pid)
                set takenMagical = takenMagical + WOS_STATS_GetTakenMagical(viewerPid, pid)
            endif
        endif
        set row = row + 1
    endloop

    if expanded then
        call WOS_STATS_Text(WOS_STATS_TotalText[base + 0], I2S(kills))
        call WOS_STATS_Text(WOS_STATS_TotalText[base + 1], I2S(deaths))
        call WOS_STATS_Text(WOS_STATS_TotalText[base + 2], WOS_STATS_FormatK(damagePhysical + damageMagical))
        call WOS_STATS_Text(WOS_STATS_TotalText[base + 3], WOS_STATS_Breakdown(damagePhysical, damageMagical))
        call WOS_STATS_Text(WOS_STATS_TotalText[base + 4], WOS_STATS_FormatK(heal))
        call WOS_STATS_Text(WOS_STATS_TotalText[base + 5], WOS_STATS_FormatK(takenPhysical + takenMagical))
        call WOS_STATS_Text(WOS_STATS_TotalText[base + 6], WOS_STATS_Breakdown(takenPhysical, takenMagical))
    else
        call WOS_STATS_Text(WOS_STATS_TotalText[base + 0], I2S(kills))
        call WOS_STATS_Text(WOS_STATS_TotalText[base + 1], I2S(deaths))
        call WOS_STATS_Text(WOS_STATS_TotalText[base + 2], WOS_STATS_FormatK(damagePhysical + damageMagical))
        call WOS_STATS_Text(WOS_STATS_TotalText[base + 4], WOS_STATS_FormatK(heal))
        call WOS_STATS_Text(WOS_STATS_TotalText[base + 5], WOS_STATS_FormatK(takenPhysical + takenMagical))
    endif
    call WOS_STATS_SetCombatTooltipText(20 + team * 2, "TEAM DAMAGE DEALT", damagePhysical, damageMagical)
    call WOS_STATS_SetCombatTooltipText(21 + team * 2, "TEAM DAMAGE TAKEN", takenPhysical, takenMagical)
endfunction

//===========================================================================
// Динамическая плотная раскладка
// Скрытые слоты не оставляют пустые строки, а высота панели меняется под
// фактическое количество героев.
//===========================================================================
private function WOS_STATS_MoveFrame takes framehandle whichFrame, real x, real y returns nothing
    call WUI_AnchoredAt(whichFrame, WOS_STATS_Anchor, WOS_STATS_ScaleX(x), WOS_STATS_ScaleY(y))
endfunction

// A frame centred on the panel: its left edge follows the final squeeze.
private function WOS_STATS_PlaceSpan takes framehandle whichFrame, real y, real width, real height returns nothing
    local real left = WOS_STATS_FinalX(WOS_STATS_PANEL_X - width * 0.50)
    local real right = WOS_STATS_FinalX(WOS_STATS_PANEL_X + width * 0.50)
    call WUI_AnchoredAt(whichFrame, WOS_STATS_Anchor, WOS_STATS_PANEL_X + ((left + right) * 0.50 - WOS_STATS_PANEL_X) * WOS_STATS_GetUIScale(), WOS_STATS_ScaleY(y))
    call BlzFrameSetSize(whichFrame, WOS_STATS_ScaleSize(right - left), WOS_STATS_ScaleSize(height))
endfunction

private function WOS_STATS_ResizeText takes framehandle whichFrame, real width, real height, real scale returns nothing
    call BlzFrameSetSize(whichFrame, WOS_STATS_ScaleSize(width), WOS_STATS_ScaleSize(height))
    call WUI_AnchoredSetScale(whichFrame, scale * WOS_STATS_GetUIScale())
endfunction

private function WOS_STATS_MoveRow takes integer row, real y, boolean expanded returns nothing
    local integer slot = 0
    local integer itemIndex
    local real itemX
    local real itemStep
    local real itemSize
    local real mvpX
    local real heroX
    local real playerX

    call WOS_STATS_MoveFrame(WOS_STATS_RowBack[row], WOS_STATS_PANEL_X, y)
    call WOS_STATS_MoveFrame(WOS_STATS_RowContent[row], WOS_STATS_PANEL_X, y)

    if expanded then
        // В подробном режиме сдвигаем портрет и имя немного вправо,
        // освобождая отдельное место для крупной метки MVP.
        set mvpX = 0.073
        set heroX = 0.100
        set playerX = 0.160
        // Р“СЂСѓРїРїР° РїСЂРµРґРјРµС‚РѕРІ С†РµРЅС‚СЂРёСЂРѕРІР°РЅР° РјРµР¶РґСѓ РїРѕСЃР»РµРґРЅРµР№ СЃС‚Р°С‚РѕР№ Рё РїСЂР°РІС‹Рј РєСЂР°РµРј.
        set itemX = 0.621
        set itemStep = 0.020
        set itemSize = 0.0175
        call WOS_STATS_PlaceSpan(WOS_STATS_RowBack[row], y, WOS_STATS_EXPANDED_ROW_WIDTH, WOS_STATS_EXPANDED_ROW_HEIGHT)
        call WOS_STATS_PlaceSpan(WOS_STATS_RowContent[row], y, WOS_STATS_EXPANDED_ROW_WIDTH, WOS_STATS_EXPANDED_ROW_HEIGHT)
        call BlzFrameSetSize(WOS_STATS_HeroIcon[row], WOS_STATS_ScaleSize(0.018), WOS_STATS_ScaleSize(0.018)) // 12.11: smaller hero icons
        call WOS_STATS_ResizeText(WOS_STATS_PlayerName[row], 0.096, 0.018, 0.71) // nick +17%
        call WOS_STATS_ResizeText(WOS_STATS_MvpText[row], 0.057, 0.012, 0.56)
        call BlzFrameSetSize(WOS_STATS_MvpHover[row], WOS_STATS_ScaleSize(0.032), WOS_STATS_ScaleSize(WOS_STATS_EXPANDED_ROW_HEIGHT))
        call WOS_STATS_ResizeText(WOS_STATS_KillText[row], WOS_STATS_ExpandedColumnWidth(0), 0.017, 0.76)
        call WOS_STATS_ResizeText(WOS_STATS_DeathText[row], WOS_STATS_ExpandedColumnWidth(1), 0.017, 0.76)
        // Total on top, breakdown in small coloured text right below it.
        call WOS_STATS_ResizeText(WOS_STATS_DamageText[row], WOS_STATS_ExpandedColumnWidth(2), 0.010, 0.72)
        call WOS_STATS_ResizeText(WOS_STATS_DamageMagText[row], WOS_STATS_ExpandedColumnWidth(3), 0.008, 0.50)
        call WOS_STATS_ResizeText(WOS_STATS_HealText[row], WOS_STATS_ExpandedColumnWidth(4), 0.017, 0.72)
        call WOS_STATS_ResizeText(WOS_STATS_TakenText[row], WOS_STATS_ExpandedColumnWidth(5), 0.010, 0.72)
        call WOS_STATS_ResizeText(WOS_STATS_TakenMagText[row], WOS_STATS_ExpandedColumnWidth(6), 0.008, 0.50)
        call WOS_STATS_MoveFrame(WOS_STATS_KillText[row], WOS_STATS_ExpandedColumnX(0), y)
        call WOS_STATS_MoveFrame(WOS_STATS_DeathText[row], WOS_STATS_ExpandedColumnX(1), y)
        // 13.12 UI Modern: total on top, damage share bar, then the phys / mag line.
        call WOS_STATS_MoveFrame(WOS_STATS_DamageText[row], WOS_STATS_ExpandedColumnX(2), y + 0.0042)
        call WOS_STATS_MoveFrame(WOS_STATS_DamageBarBack[row], WOS_STATS_ExpandedColumnX(2), y - 0.0010)
        call BlzFrameSetSize(WOS_STATS_DamageBarBack[row], WOS_STATS_ScaleSize(WOS_STATS_EXPANDED_BAR_WIDTH), WOS_STATS_ScaleSize(WOS_STATS_BAR_HEIGHT))
        call WOS_STATS_MoveFrame(WOS_STATS_DamageMagText[row], WOS_STATS_ExpandedColumnX(3), y - 0.0058)
        call WOS_STATS_MoveFrame(WOS_STATS_HealText[row], WOS_STATS_ExpandedColumnX(4), y)
        call WOS_STATS_MoveFrame(WOS_STATS_TakenText[row], WOS_STATS_ExpandedColumnX(5), y + 0.0042)
        call WOS_STATS_MoveFrame(WOS_STATS_TakenMagText[row], WOS_STATS_ExpandedColumnX(6), y - 0.0058)
        call BlzFrameSetVisible(WOS_STATS_DeathText[row], true)
        call BlzFrameSetVisible(WOS_STATS_DamageMagText[row], true)
        call BlzFrameSetVisible(WOS_STATS_TakenMagText[row], true)
        call BlzFrameSetVisible(WOS_STATS_DamageHover[row], false)
        call BlzFrameSetVisible(WOS_STATS_TakenHover[row], false)
    else
        set mvpX = 0.202
        set heroX = 0.224
        set playerX = 0.270
        // РЎРёРјРјРµС‚СЂРёС‡РЅС‹Р№ Р·Р°РїР°СЃ СЃР»РµРІР° Рё СЃРїСЂР°РІР° РѕС‚ РїРѕР»РЅРѕРіРѕ СЂСЏРґР° РёР· С€РµСЃС‚Рё РїСЂРµРґРјРµС‚РѕРІ.
        set itemX = 0.527
        set itemStep = WOS_STATS_ITEM_STEP
        set itemSize = WOS_STATS_ITEM_ICON_SIZE
        call BlzFrameSetSize(WOS_STATS_RowBack[row], WOS_STATS_ScaleSize(WOS_STATS_ROW_WIDTH), WOS_STATS_ScaleSize(WOS_STATS_ROW_HEIGHT))
        call BlzFrameSetSize(WOS_STATS_RowContent[row], WOS_STATS_ScaleSize(WOS_STATS_ROW_WIDTH), WOS_STATS_ScaleSize(WOS_STATS_ROW_HEIGHT))
        call BlzFrameSetSize(WOS_STATS_HeroIcon[row], WOS_STATS_ScaleSize(WOS_STATS_HERO_ICON_SIZE), WOS_STATS_ScaleSize(WOS_STATS_HERO_ICON_SIZE))
        call WOS_STATS_ResizeText(WOS_STATS_PlayerName[row], 0.082, 0.014, 0.59) // nick +18%
        call WOS_STATS_ResizeText(WOS_STATS_MvpText[row], 0.048, 0.0095, 0.46)
        call BlzFrameSetSize(WOS_STATS_MvpHover[row], WOS_STATS_ScaleSize(0.022), WOS_STATS_ScaleSize(WOS_STATS_ROW_HEIGHT))
        call WOS_STATS_ResizeText(WOS_STATS_KillText[row], WOS_STATS_ColumnWidth(0), 0.012, 0.56)
        call WOS_STATS_ResizeText(WOS_STATS_DeathText[row], WOS_STATS_ColumnWidth(1), 0.012, 0.56)
        call WOS_STATS_ResizeText(WOS_STATS_DamageText[row], WOS_STATS_ColumnWidth(2), 0.012, 0.54)
        call WOS_STATS_ResizeText(WOS_STATS_HealText[row], WOS_STATS_ColumnWidth(3), 0.012, 0.54)
        call WOS_STATS_ResizeText(WOS_STATS_TakenText[row], WOS_STATS_ColumnWidth(4), 0.012, 0.52)
        call WOS_STATS_MoveFrame(WOS_STATS_KillText[row], WOS_STATS_ColumnX(0), y)
        call WOS_STATS_MoveFrame(WOS_STATS_DeathText[row], WOS_STATS_ColumnX(1), y)
        // 13.12 UI Modern: damage number a bit higher, its share bar under it.
        call WOS_STATS_MoveFrame(WOS_STATS_DamageText[row], WOS_STATS_ColumnX(2), y + 0.0016)
        call WOS_STATS_MoveFrame(WOS_STATS_DamageBarBack[row], WOS_STATS_ColumnX(2), y - 0.0042)
        call BlzFrameSetSize(WOS_STATS_DamageBarBack[row], WOS_STATS_ScaleSize(WOS_STATS_BAR_WIDTH), WOS_STATS_ScaleSize(WOS_STATS_BAR_HEIGHT))
        call WOS_STATS_MoveFrame(WOS_STATS_HealText[row], WOS_STATS_ColumnX(3), y)
        call WOS_STATS_MoveFrame(WOS_STATS_TakenText[row], WOS_STATS_ColumnX(4), y)
        call WOS_STATS_MoveFrame(WOS_STATS_DamageHover[row], WOS_STATS_ColumnX(2), y)
        call WOS_STATS_MoveFrame(WOS_STATS_TakenHover[row], WOS_STATS_ColumnX(4), y)
        call BlzFrameSetVisible(WOS_STATS_DeathText[row], true)
        call BlzFrameSetVisible(WOS_STATS_DamageMagText[row], false)
        call BlzFrameSetVisible(WOS_STATS_TakenMagText[row], false)
        call BlzFrameSetVisible(WOS_STATS_DamageHover[row], true)
        call BlzFrameSetVisible(WOS_STATS_TakenHover[row], true)
    endif

    // MVP находится в отдельной области слева и не перекрывает портрет.
    call WOS_STATS_MoveFrame(WOS_STATS_HeroIcon[row], heroX, y)
    call WOS_STATS_MoveFrame(WOS_STATS_MvpText[row], mvpX, y)
    call WOS_STATS_MoveFrame(WOS_STATS_MvpHover[row], mvpX, y)
    call WOS_STATS_MoveFrame(WOS_STATS_PlayerName[row], playerX, y)

    loop
        exitwhen slot >= WOS_STATS_ITEM_COUNT
        set itemIndex = row * WOS_STATS_ITEM_COUNT + slot
        call WOS_STATS_MoveFrame(WOS_STATS_ItemButton[itemIndex], itemX + I2R(slot) * itemStep, y)
        call BlzFrameSetSize(WOS_STATS_ItemButton[itemIndex], WOS_STATS_ScaleSize(itemSize), WOS_STATS_ScaleSize(itemSize))
        set slot = slot + 1
    endloop
endfunction

private function WOS_STATS_ConfigureHeaders takes integer team, real y, boolean expanded returns nothing
    local integer base = team * 9
    local integer index = 0

    // 13.12 UI Modern: one muted caption colour and short captions (K / D / DAMAGE /
    // HEAL / TAKEN), never smaller than 0.60; colour stays on the numbers only.
    call WOS_STATS_Text(WOS_STATS_HeaderText[base + 0], WOS_STATS_C_CAPTION + "PLAYER|r")
    call WOS_STATS_Text(WOS_STATS_HeaderText[base + 1], WOS_STATS_C_CAPTION + "K|r")
    call WOS_STATS_Text(WOS_STATS_HeaderText[base + 2], WOS_STATS_C_CAPTION + "D|r")
    call WOS_STATS_Text(WOS_STATS_HeaderText[base + 3], WOS_STATS_C_CAPTION + "DAMAGE|r")
    call WOS_STATS_Text(WOS_STATS_HeaderText[base + 4], "")
    call WOS_STATS_Text(WOS_STATS_HeaderText[base + 5], WOS_STATS_C_CAPTION + "HEAL|r")
    call WOS_STATS_Text(WOS_STATS_HeaderText[base + 6], WOS_STATS_C_CAPTION + "TAKEN|r")
    call WOS_STATS_Text(WOS_STATS_HeaderText[base + 7], "")
    call WOS_STATS_Text(WOS_STATS_HeaderText[base + 8], WOS_STATS_C_CAPTION + "ITEMS|r")
    if expanded then
        // PLAYER starts where the nick starts (right of the portrait).
        call WOS_STATS_MoveFrame(WOS_STATS_HeaderText[base + 0], 0.170, y)
        loop
            exitwhen index >= 7
            call WOS_STATS_MoveFrame(WOS_STATS_HeaderText[base + 1 + index], WOS_STATS_ExpandedColumnX(index), y)
            call BlzFrameSetVisible(WOS_STATS_HeaderText[base + 1 + index], index != 3 and index != 6)
            set index = index + 1
        endloop
        call WOS_STATS_MoveFrame(WOS_STATS_HeaderText[base + 8], 0.671, y)
        call WOS_STATS_ResizeText(WOS_STATS_HeaderText[base + 0], 0.115, 0.020, 0.64)
        call WOS_STATS_ResizeText(WOS_STATS_HeaderText[base + 1], 0.040, 0.020, 0.64)
        call WOS_STATS_ResizeText(WOS_STATS_HeaderText[base + 2], 0.040, 0.020, 0.64)
        call WOS_STATS_ResizeText(WOS_STATS_HeaderText[base + 3], 0.095, 0.020, 0.64)
        call WOS_STATS_ResizeText(WOS_STATS_HeaderText[base + 4], 0.055, 0.020, 0.64)
        call WOS_STATS_ResizeText(WOS_STATS_HeaderText[base + 5], 0.045, 0.020, 0.64)
        call WOS_STATS_ResizeText(WOS_STATS_HeaderText[base + 6], 0.095, 0.020, 0.64)
        call WOS_STATS_ResizeText(WOS_STATS_HeaderText[base + 7], 0.055, 0.020, 0.64)
        call WOS_STATS_ResizeText(WOS_STATS_HeaderText[base + 8], 0.115, 0.020, 0.64)
    else
        call WOS_STATS_MoveFrame(WOS_STATS_HeaderText[base + 0], 0.279, y)
        call WOS_STATS_MoveFrame(WOS_STATS_HeaderText[base + 1], WOS_STATS_ColumnX(0), y)
        call WOS_STATS_MoveFrame(WOS_STATS_HeaderText[base + 2], WOS_STATS_ColumnX(1), y)
        call WOS_STATS_MoveFrame(WOS_STATS_HeaderText[base + 3], WOS_STATS_ColumnX(2), y)
        call WOS_STATS_MoveFrame(WOS_STATS_HeaderText[base + 5], WOS_STATS_ColumnX(3), y)
        call WOS_STATS_MoveFrame(WOS_STATS_HeaderText[base + 6], WOS_STATS_ColumnX(4), y)
        call WOS_STATS_MoveFrame(WOS_STATS_HeaderText[base + 8], 0.560, y)
        call WOS_STATS_ResizeText(WOS_STATS_HeaderText[base + 0], 0.100, 0.015, 0.60)
        call WOS_STATS_ResizeText(WOS_STATS_HeaderText[base + 1], 0.030, 0.015, 0.60)
        call WOS_STATS_ResizeText(WOS_STATS_HeaderText[base + 2], 0.030, 0.015, 0.60)
        call WOS_STATS_ResizeText(WOS_STATS_HeaderText[base + 3], 0.060, 0.015, 0.60)
        call WOS_STATS_ResizeText(WOS_STATS_HeaderText[base + 5], 0.050, 0.015, 0.60)
        call WOS_STATS_ResizeText(WOS_STATS_HeaderText[base + 6], 0.060, 0.015, 0.60)
        call WOS_STATS_ResizeText(WOS_STATS_HeaderText[base + 8], 0.080, 0.015, 0.60)
        call BlzFrameSetVisible(WOS_STATS_HeaderText[base + 2], true)
        call BlzFrameSetVisible(WOS_STATS_HeaderText[base + 4], false)
        call BlzFrameSetVisible(WOS_STATS_HeaderText[base + 7], false)
    endif
    call BlzFrameSetVisible(WOS_STATS_HeaderText[base + 0], true)
    call BlzFrameSetVisible(WOS_STATS_HeaderText[base + 1], true)
    call BlzFrameSetVisible(WOS_STATS_HeaderText[base + 3], true)
    call BlzFrameSetVisible(WOS_STATS_HeaderText[base + 5], true)
    call BlzFrameSetVisible(WOS_STATS_HeaderText[base + 6], true)
    call BlzFrameSetVisible(WOS_STATS_HeaderText[base + 8], true)
    if expanded then
        call BlzFrameSetVisible(WOS_STATS_HeaderText[base + 4], false)
        call BlzFrameSetVisible(WOS_STATS_HeaderText[base + 7], false)
    endif
endfunction

private function WOS_STATS_LayoutTeam takes integer team, real titleY, boolean expanded returns real
    local integer row = team * WOS_STATS_TEAM_SIZE
    local integer rowEnd = row + WOS_STATS_TEAM_SIZE
    local integer pid
    local integer totalBase = team * 7
    local integer column = 0
    local real headerY
    local real rowY
    local real totalY

    // 13.12 UI Modern: the team plaque is a fading strip from the rows' left edge
    // (bright team stripe on its left), name and round wins inside it.
    if expanded then
        set headerY = titleY - 0.016
        set rowY = headerY - 0.0165
        // Inputs below .225 land at +.090 after the final squeeze (rows start at .153).
        call WOS_STATS_MoveFrame(WOS_STATS_TeamTitle[team], 0.191, titleY)
        call WOS_STATS_ResizeText(WOS_STATS_TeamTitle[team], 0.240, 0.018, 0.80)
        call WOS_STATS_MoveFrame(WOS_STATS_TeamPlaque[team], 0.198, titleY)
        call BlzFrameSetSize(WOS_STATS_TeamPlaque[team], WOS_STATS_ScaleSize(0.270), WOS_STATS_ScaleSize(0.019))
    else
        set headerY = titleY - 0.013
        set rowY = headerY - 0.014
        call WOS_STATS_MoveFrame(WOS_STATS_TeamTitle[team], 0.300, titleY)
        call WOS_STATS_ResizeText(WOS_STATS_TeamTitle[team], 0.194, 0.014, 0.68)
        call WOS_STATS_MoveFrame(WOS_STATS_TeamPlaque[team], 0.297, titleY)
        call BlzFrameSetSize(WOS_STATS_TeamPlaque[team], WOS_STATS_ScaleSize(0.200), WOS_STATS_ScaleSize(0.015))
    endif
    call WOS_STATS_ConfigureHeaders(team, headerY, expanded)

    loop
        exitwhen row >= rowEnd
        set pid = WOS_STATS_GetDisplayPidForRow(row)
        if WOS_STATS_ShouldDisplayPid(pid) then
            call WOS_STATS_MoveRow(row, rowY, expanded)
            if expanded then
                set rowY = rowY - WOS_STATS_EXPANDED_ROW_STEP
            else
                set rowY = rowY - WOS_STATS_ROW_STEP
            endif
        endif
        set row = row + 1
    endloop

    set totalY = rowY + 0.001
    if expanded then
        call WOS_STATS_MoveFrame(WOS_STATS_TotalLabel[team], 0.145, totalY)
        call WOS_STATS_ResizeText(WOS_STATS_TotalLabel[team], 0.115, 0.016, 0.56)
        loop
            exitwhen column >= 7
            if column == 2 or column == 5 then
                call WOS_STATS_MoveFrame(WOS_STATS_TotalText[totalBase + column], WOS_STATS_ExpandedColumnX(column), totalY + 0.0038)
                call WOS_STATS_ResizeText(WOS_STATS_TotalText[totalBase + column], WOS_STATS_ExpandedColumnWidth(column), 0.010, 0.70)
            elseif column == 3 or column == 6 then
                call WOS_STATS_MoveFrame(WOS_STATS_TotalText[totalBase + column], WOS_STATS_ExpandedColumnX(column), totalY - 0.0050)
                call WOS_STATS_ResizeText(WOS_STATS_TotalText[totalBase + column], WOS_STATS_ExpandedColumnWidth(column), 0.008, 0.48)
            else
                call WOS_STATS_MoveFrame(WOS_STATS_TotalText[totalBase + column], WOS_STATS_ExpandedColumnX(column), totalY)
                call WOS_STATS_ResizeText(WOS_STATS_TotalText[totalBase + column], WOS_STATS_ExpandedColumnWidth(column), 0.017, 0.70)
            endif
            call BlzFrameSetVisible(WOS_STATS_TotalText[totalBase + column], true)
            set column = column + 1
        endloop
        call BlzFrameSetVisible(WOS_STATS_TotalDamageHover[team], false)
        call BlzFrameSetVisible(WOS_STATS_TotalTakenHover[team], false)
        return totalY - 0.018
    endif

    call WOS_STATS_MoveFrame(WOS_STATS_TotalLabel[team], 0.263, totalY)
    call WOS_STATS_ResizeText(WOS_STATS_TotalLabel[team], 0.100, 0.012, 0.42)
    call WOS_STATS_MoveFrame(WOS_STATS_TotalText[totalBase + 0], WOS_STATS_ColumnX(0), totalY)
    call WOS_STATS_MoveFrame(WOS_STATS_TotalText[totalBase + 1], WOS_STATS_ColumnX(1), totalY)
    call WOS_STATS_MoveFrame(WOS_STATS_TotalText[totalBase + 2], WOS_STATS_ColumnX(2), totalY)
    call WOS_STATS_MoveFrame(WOS_STATS_TotalText[totalBase + 4], WOS_STATS_ColumnX(3), totalY)
    call WOS_STATS_MoveFrame(WOS_STATS_TotalText[totalBase + 5], WOS_STATS_ColumnX(4), totalY)
    call WOS_STATS_ResizeText(WOS_STATS_TotalText[totalBase + 0], WOS_STATS_ColumnWidth(0), 0.012, 0.52)
    call WOS_STATS_ResizeText(WOS_STATS_TotalText[totalBase + 1], WOS_STATS_ColumnWidth(1), 0.012, 0.52)
    call WOS_STATS_ResizeText(WOS_STATS_TotalText[totalBase + 2], WOS_STATS_ColumnWidth(2), 0.012, 0.52)
    call WOS_STATS_ResizeText(WOS_STATS_TotalText[totalBase + 4], WOS_STATS_ColumnWidth(3), 0.012, 0.52)
    call WOS_STATS_ResizeText(WOS_STATS_TotalText[totalBase + 5], WOS_STATS_ColumnWidth(4), 0.012, 0.52)
    call BlzFrameSetVisible(WOS_STATS_TotalText[totalBase + 0], true)
    call BlzFrameSetVisible(WOS_STATS_TotalText[totalBase + 1], true)
    call BlzFrameSetVisible(WOS_STATS_TotalText[totalBase + 2], true)
    call BlzFrameSetVisible(WOS_STATS_TotalText[totalBase + 3], false)
    call BlzFrameSetVisible(WOS_STATS_TotalText[totalBase + 4], true)
    call BlzFrameSetVisible(WOS_STATS_TotalText[totalBase + 5], true)
    call BlzFrameSetVisible(WOS_STATS_TotalText[totalBase + 6], false)
    call WOS_STATS_MoveFrame(WOS_STATS_TotalDamageHover[team], WOS_STATS_ColumnX(2), totalY)
    call WOS_STATS_MoveFrame(WOS_STATS_TotalTakenHover[team], WOS_STATS_ColumnX(4), totalY)
    call BlzFrameSetVisible(WOS_STATS_TotalDamageHover[team], true)
    call BlzFrameSetVisible(WOS_STATS_TotalTakenHover[team], true)
    return totalY - 0.015
endfunction

// Big F2 (expanded/final) covers the top strip: the repick/swap buttons are
// parked off-screen meanwhile and return to their dock afterwards. Local only.
private function WOS_STATS_ParkSwap takes integer pid, boolean park returns nothing
    if pid < 0 or pid >= 10 or FRAME_Swap[pid] == null or FRAME_Repick[pid] == null then
        return
    endif
    if park then
        call WUI_Place(FRAME_Swap[pid], -0.40, -0.40, WUI_TOP_ICON_SIZE, WUI_TOP_ICON_SIZE)
        call WUI_Place(FRAME_Repick[pid], -0.40, -0.40, WUI_TOP_ICON_SIZE, WUI_TOP_ICON_SIZE)
    else
        call WUI_DockLeftAction(FRAME_Swap[pid], 3)
        call WUI_DockLeftAction(FRAME_Repick[pid], 4)
    endif
endfunction

// 13.12 UI Modern: Overview = the table, Damage = the Damage Stats details in the same
// window (DamageStatsShowInStats). Local presentation: the viewer's GetLocalPlayer block.
private function WOS_STATS_ApplyTab takes integer viewerPid returns nothing
    local boolean damage = WOS_STATS_DamageTab[viewerPid] and not WOS_STATS_IsFinal[viewerPid]
    local string key = WUI_GetHotkeyName(WUI_HOTKEY_DAMAGE, viewerPid)
    if WOS_STATS_Main == null or WOS_STATS_TabText[1] == null then
        return
    endif
    call BlzFrameSetVisible(WOS_STATS_Inner, not damage)
    // The L badge is hidden: the tab names its key instead.
    if key == null or key == "" then
        set key = ""
    else
        set key = "  |cff8bc5e8" + key + "|r"
    endif
    if damage then
        call WOS_STATS_Tex(WOS_STATS_TabBack[0], WOS_STATS_TEX_TAB_IDLE, 0, true)
        call WOS_STATS_Text(WOS_STATS_TabText[0], WOS_STATS_C_CAPTION + "Overview|r")
        call WOS_STATS_Tex(WOS_STATS_TabBack[1], WOS_STATS_TEX_TAB_ACTIVE, 0, true)
        call WOS_STATS_Text(WOS_STATS_TabText[1], "|cffffffffDamage|r" + key)
    else
        call WOS_STATS_Tex(WOS_STATS_TabBack[0], WOS_STATS_TEX_TAB_ACTIVE, 0, true)
        call WOS_STATS_Text(WOS_STATS_TabText[0], "|cffffffffOverview|r")
        call WOS_STATS_Tex(WOS_STATS_TabBack[1], WOS_STATS_TEX_TAB_IDLE, 0, true)
        call WOS_STATS_Text(WOS_STATS_TabText[1], WOS_STATS_C_CAPTION + "Damage|r" + key)
    endif
endfunction

private function WOS_STATS_Layout takes integer viewerPid returns nothing
    local boolean expanded = WOS_STATS_IsExpanded[viewerPid]
    local real nextY
    local real bottom
    local real height
    local real centerY
    local real width
    local real contentWidth
    local real panelTop = WOS_STATS_PANEL_TOP
    local real yOffset = 0.0
    local real scoreX

    set WOS_STATS_FinalLayout = expanded
    if expanded then
        set yOffset = WOS_STATS_EXPANDED_Y_OFFSET
        set panelTop = WOS_STATS_PANEL_TOP + yOffset
        set nextY = WOS_STATS_LayoutTeam(0, 0.470 + yOffset, true)
        set nextY = WOS_STATS_LayoutTeam(1, nextY, true)
        set width = WOS_STATS_EXPANDED_WIDTH
        set contentWidth = WOS_STATS_EXPANDED_CONTENT_WIDTH
    else
        set nextY = WOS_STATS_LayoutTeam(0, 0.474, false)
        set nextY = WOS_STATS_LayoutTeam(1, nextY, false)
        set width = WOS_STATS_PANEL_WIDTH
        set contentWidth = WOS_STATS_CONTENT_WIDTH
    endif
    // После удаления Hover-надписи возвращаем край сразу после штатного
    // отступа итоговой строки; отдельного резерва под текст больше нет.
    set bottom = nextY
    // Expanded: bottom hugs the last row (no minimap pin, no push-up).
    if false then
        // .148 is the physical minimap edge; convert through the UI scale.
        set bottom = WOS_STATS_PANEL_TOP - (WOS_STATS_PANEL_TOP - 0.148) / WOS_STATS_GetUIScale()
        if nextY < bottom then
            set yOffset = yOffset + bottom - nextY
            set panelTop = WOS_STATS_PANEL_TOP + yOffset
            set nextY = WOS_STATS_LayoutTeam(0, 0.470 + yOffset, true)
            set nextY = WOS_STATS_LayoutTeam(1, nextY, true)
        endif
    endif
    set height = panelTop - bottom
    if height < 0.125 then
        set height = 0.125
        set bottom = panelTop - height
    endif
    // Use the same physical span for both tabs, including the final squeeze.
    set WOS_STATS_ViewWidth = WOS_STATS_ScaleSize(WOS_STATS_FinalX(WOS_STATS_PANEL_X + width * 0.50) - WOS_STATS_FinalX(WOS_STATS_PANEL_X - width * 0.50))
    set WOS_STATS_ViewHeight = WOS_STATS_ScaleSize(height)
    // Header strip: window top down to the gold header line, plus a small gap.
    if expanded then
        set WOS_STATS_ViewTop = WOS_STATS_ScaleSize(0.023) + 0.006
    else
        set WOS_STATS_ViewTop = WOS_STATS_ScaleSize(0.0215) + 0.006
    endif
    set centerY = (panelTop + bottom) * 0.50

    call WOS_STATS_PlaceSpan(WOS_STATS_Main, centerY, width, height)
    // Checkpoint 22: the fill covers the whole window, so it meets the gold
    // rails (their centre lies on the window edge) in both sizes.
    call WOS_STATS_PlaceSpan(WOS_STATS_OpaqueBack, centerY, width, height)
    call WOS_STATS_PlaceSpan(WOS_STATS_Inner, centerY, contentWidth, height - 0.012)
    // Use the actual panel edges because expanded mode squeezes columns asymmetrically.
    set scoreX = (WOS_STATS_ScaleX(WOS_STATS_PANEL_X - width * 0.50) + WOS_STATS_ScaleX(WOS_STATS_PANEL_X + width * 0.50)) * 0.50
    call WUI_AnchoredAt(WOS_STATS_Score, WOS_STATS_Anchor, scoreX, WOS_STATS_ScaleY(0.491 + yOffset))
    if expanded then
        // X inputs go through the final squeeze (WOS_STATS_FinalX): below .225 they
        // land at +.090; the right group sits in the .42-.58 squeeze bands.
        call WOS_STATS_ResizeText(WOS_STATS_Title, 0.072, 0.020, 0.72)
        call WOS_STATS_ResizeText(WOS_STATS_TrainKills, 0.025, 0.015, 0.70)
        call WOS_STATS_ResizeText(WOS_STATS_Score, 0.050, 0.024, 1.20)
        call WOS_STATS_ResizeText(WOS_STATS_MatchInfo, 0.054, 0.020, 0.86)
        call WOS_STATS_ResizeText(WOS_STATS_ScreenshotClock, 0.085, 0.020, 0.82)
        call WOS_STATS_MoveFrame(WOS_STATS_Title, 0.101, 0.492 + yOffset)
        call WOS_STATS_MoveFrame(WOS_STATS_TabButton[0], 0.142, 0.492 + yOffset)
        call BlzFrameSetSize(WOS_STATS_TabButton[0], WOS_STATS_ScaleSize(0.044), WOS_STATS_ScaleSize(0.018))
        call WUI_AnchoredSetScale(WOS_STATS_TabText[0], 0.64 * WOS_STATS_GetUIScale())
        // Wide enough for "Damage  L" (the tab names its hotkey).
        call WOS_STATS_MoveFrame(WOS_STATS_TabButton[1], 0.193, 0.492 + yOffset)
        call BlzFrameSetSize(WOS_STATS_TabButton[1], WOS_STATS_ScaleSize(0.050), WOS_STATS_ScaleSize(0.018))
        call WUI_AnchoredSetScale(WOS_STATS_TabText[1], 0.64 * WOS_STATS_GetUIScale())
        call WOS_STATS_MoveFrame(WOS_STATS_TrainIcon, 0.680, 0.470 + yOffset)
        call BlzFrameSetSize(WOS_STATS_TrainIcon, WOS_STATS_ScaleSize(0.026), WOS_STATS_ScaleSize(0.0117))
        call WOS_STATS_MoveFrame(WOS_STATS_TrainKills, 0.705, 0.470 + yOffset)
        call WUI_AnchoredAt(WOS_STATS_MatchInfo, WOS_STATS_Anchor, scoreX + WOS_STATS_ScaleSize(0.058), WOS_STATS_ScaleY(0.492 + yOffset))
        // Final screen: the buttons are gone, the screenshot countdown takes their place.
        call WOS_STATS_MoveFrame(WOS_STATS_ScreenshotClock, 0.690, 0.492 + yOffset)
        call BlzFrameSetVisible(WOS_STATS_ScreenshotClock, WOS_STATS_IsFinal[viewerPid])
        call WOS_STATS_MoveFrame(WOS_STATS_ClearButton, 0.648, 0.492 + yOffset)
        call WOS_STATS_MoveFrame(WOS_STATS_LoadButton, 0.676, 0.492 + yOffset)
        call WOS_STATS_MoveFrame(WOS_STATS_ExpandButton, 0.704, 0.492 + yOffset)
        call WOS_STATS_MoveFrame(WOS_STATS_CloseButton, 0.727, 0.492 + yOffset)
        call WOS_STATS_PlaceSpan(WOS_STATS_HeaderLine, 0.482 + yOffset, WOS_STATS_EXPANDED_ROW_WIDTH, 0.0015)
    else
        call WOS_STATS_ResizeText(WOS_STATS_Title, 0.062, 0.015, 0.62)
        call WOS_STATS_ResizeText(WOS_STATS_TrainKills, 0.020, 0.015, 0.62)
        call WOS_STATS_ResizeText(WOS_STATS_Score, 0.044, 0.021, 1.00)
        call WOS_STATS_ResizeText(WOS_STATS_MatchInfo, 0.046, 0.016, 0.72)
        call WOS_STATS_MoveFrame(WOS_STATS_Title, 0.228, 0.492)
        call WOS_STATS_MoveFrame(WOS_STATS_TabButton[0], 0.272, 0.492)
        call BlzFrameSetSize(WOS_STATS_TabButton[0], WOS_STATS_ScaleSize(0.038), WOS_STATS_ScaleSize(0.015))
        call WUI_AnchoredSetScale(WOS_STATS_TabText[0], 0.58 * WOS_STATS_GetUIScale())
        call WOS_STATS_MoveFrame(WOS_STATS_TabButton[1], 0.315, 0.492)
        call BlzFrameSetSize(WOS_STATS_TabButton[1], WOS_STATS_ScaleSize(0.042), WOS_STATS_ScaleSize(0.015))
        call WUI_AnchoredSetScale(WOS_STATS_TabText[1], 0.58 * WOS_STATS_GetUIScale())
        call WOS_STATS_MoveFrame(WOS_STATS_MatchInfo, 0.444, 0.492)
        call WOS_STATS_MoveFrame(WOS_STATS_TrainIcon, 0.478, 0.492)
        call BlzFrameSetSize(WOS_STATS_TrainIcon, WOS_STATS_ScaleSize(0.018), WOS_STATS_ScaleSize(0.0081))
        call WOS_STATS_MoveFrame(WOS_STATS_TrainKills, 0.496, 0.492)
        call BlzFrameSetVisible(WOS_STATS_ScreenshotClock, false)
        call WOS_STATS_MoveFrame(WOS_STATS_ClearButton, 0.519, 0.492)
        call WOS_STATS_MoveFrame(WOS_STATS_LoadButton, 0.547, 0.492)
        call WOS_STATS_MoveFrame(WOS_STATS_ExpandButton, 0.575, 0.492)
        call WOS_STATS_MoveFrame(WOS_STATS_CloseButton, 0.598, 0.492)
        call WOS_STATS_PlaceSpan(WOS_STATS_HeaderLine, 0.4835, WOS_STATS_ROW_WIDTH, 0.0015)
    endif
    // Tabs are controls of the live window; the final screen has none.
    call BlzFrameSetVisible(WOS_STATS_TabButton[0], not WOS_STATS_IsFinal[viewerPid])
    call BlzFrameSetVisible(WOS_STATS_TabButton[1], not WOS_STATS_IsFinal[viewerPid])
    call BlzFrameSetVisible(WOS_STATS_OpaqueBack, true)
    call BlzFrameSetVisible(WOS_STATS_OpacityButton, false)
    call WOS_STATS_ParkSwap(viewerPid, false)
    if expanded then
        call WOS_STATS_Tex(WOS_STATS_ExpandIcon, WOS_STATS_TEX_COLLAPSE, 0, true)
    else
        call WOS_STATS_Tex(WOS_STATS_ExpandIcon, WOS_STATS_TEX_EXPAND, 0, true)
    endif
endfunction

private function WOS_STATS_LayoutSignature takes integer viewerPid returns integer
    local integer key = 0
    local integer pid = 0
    loop
        exitwhen pid >= 10
        if WOS_STATS_ShouldDisplayPid(pid) then
            set key = key + R2I(Pow(2.00, I2R(pid)))
        endif
        set pid = pid + 1
    endloop
    if WOS_STATS_IsExpanded[viewerPid] then
        set key = key + 1024
    endif
    if WOS_STATS_IsFinal[viewerPid] then
        set key = key + 2048
    endif
    return key + 1
endfunction

private function WOS_STATS_SigMix takes integer sig, integer value returns integer
    set sig = sig * 31 + value - (value / 1000003) * 1000003
    return sig - (sig / 1000003) * 1000003
endfunction

// Everything an F2 refresh reads: per-player stats (own and "All" variants), slot
// state, team, snapshot heroes/items, score, round and the viewer's view toggles.
private function WOS_STATS_DataSignature takes integer viewerPid returns integer
    local integer sig = WOS_STATS_LayoutSignature(viewerPid)
    local integer pid = 0
    local integer slot
    loop
        exitwhen pid >= WOS_STATS_PLAYER_COUNT
        set sig = WOS_STATS_SigMix(sig, PlayerKill[pid])
        set sig = WOS_STATS_SigMix(sig, PlayerDeath[pid])
        set sig = WOS_STATS_SigMix(sig, PlayerDamagePhys[pid])
        set sig = WOS_STATS_SigMix(sig, PlayerDamagePhysAll[pid])
        set sig = WOS_STATS_SigMix(sig, PlayerDamageMag[pid])
        set sig = WOS_STATS_SigMix(sig, PlayerDamageMagAll[pid])
        set sig = WOS_STATS_SigMix(sig, R2I(PlayerDamageTakenPhys[pid]))
        set sig = WOS_STATS_SigMix(sig, R2I(PlayerDamageTakenPhysAll[pid]))
        set sig = WOS_STATS_SigMix(sig, R2I(PlayerDamageTakenMag[pid]))
        set sig = WOS_STATS_SigMix(sig, R2I(PlayerDamageTakenMagAll[pid]))
        set sig = WOS_STATS_SigMix(sig, PlayerHeal[pid])
        set sig = WOS_STATS_SigMix(sig, PlayerHealAll[pid])
        if GetPlayerSlotState(Player(pid)) == PLAYER_SLOT_STATE_PLAYING then
            set sig = WOS_STATS_SigMix(sig, 4)
        endif
        if IsInTeam1(pid) then
            set sig = WOS_STATS_SigMix(sig, 1)
        endif
        if Hero[pid] != null then
            set sig = WOS_STATS_SigMix(sig, 2)
        endif
        set sig = WOS_STATS_SigMix(sig, WOS_STATS_SnapHeroType[pid])
        if WOS_STATS_SnapHeroDead[pid] then
            set sig = WOS_STATS_SigMix(sig, 3)
        endif
        set slot = 0
        loop
            exitwhen slot >= WOS_STATS_ITEM_COUNT
            set sig = WOS_STATS_SigMix(sig, WOS_STATS_SnapItemId[pid * WOS_STATS_ITEM_COUNT + slot])
            set slot = slot + 1
        endloop
        set pid = pid + 1
    endloop
    set sig = WOS_STATS_SigMix(sig, CurrentRound)
    set sig = WOS_STATS_SigMix(sig, Team1Round)
    set sig = WOS_STATS_SigMix(sig, Team2Round)
    set sig = WOS_STATS_SigMix(sig, END1)
    set sig = WOS_STATS_SigMix(sig, TrainKill)
    if WOS_STATS_IsOpaque[viewerPid] then
        set sig = WOS_STATS_SigMix(sig, 5)
    endif
    return sig
endfunction

private function WOS_STATS_UpdateForPlayer takes integer viewerPid returns nothing
    local integer row = 0
    local integer pid
    local integer damage
    local integer layoutKey = WOS_STATS_LayoutSignature(viewerPid)
    local integer mvpPid
    local integer screenshotSeconds = 20 - END2
    local integer signature = WOS_STATS_DataSignature(viewerPid)
    // Publish the data signature only after a complete paint. A partial first
    // update must remain dirty even in the base with no new damage.
    call WOS_STATS_Text(WOS_STATS_MatchInfo, "|cffb7c0caRound |r|cffffd36b" + I2S(CurrentRound) + "|r")
    call WOS_STATS_Text(WOS_STATS_Score, "|cffff4040" + I2S(Team1Round) + "|r |cff8d96a3:|r |cff4080ff" + I2S(Team2Round) + "|r")
    call WOS_STATS_Text(WOS_STATS_TrainKills, WOS_STATS_TrainKillsText())
    if WOS_STATS_LayoutKey[viewerPid] != layoutKey then
        call WOS_STATS_Layout(viewerPid)
        set WOS_STATS_LayoutKey[viewerPid] = layoutKey
    endif
    if WOS_STATS_DamageTab[viewerPid] and not WOS_STATS_IsFinal[viewerPid] then
        static if LIBRARY_DamageStats then
            call DamageStatsShowInStats(true, WOS_STATS_ViewWidth, WOS_STATS_ViewHeight, WOS_STATS_ViewTop)
        endif
        set WOS_STATS_LastDataSig[viewerPid] = signature
        return
    endif
    set mvpPid = WOS_STATS_GetMvpPid(viewerPid)
    set WOS_STATS_SvpPid = -1
    if mvpPid >= 0 then
        if IsInTeam1(mvpPid) then
            set WOS_STATS_SvpPid = WOS_STATS_GetTeamBestPid(viewerPid, 1)
        else
            set WOS_STATS_SvpPid = WOS_STATS_GetTeamBestPid(viewerPid, 0)
        endif
    endif

    // Local: full bar length = top damage among the shown players with a hero.
    set WOS_STATS_MaxDamage = 0
    loop
        exitwhen row >= WOS_STATS_PLAYER_COUNT
        set pid = WOS_STATS_GetDisplayPidForRow(row)
        if WOS_STATS_ShouldDisplayPid(pid) and WOS_STATS_SnapHeroType[pid] != 0 then
            set damage = WOS_STATS_GetDamagePhysical(viewerPid, pid) + WOS_STATS_GetDamageMagical(viewerPid, pid)
            if damage > WOS_STATS_MaxDamage then
                set WOS_STATS_MaxDamage = damage
            endif
        endif
        set row = row + 1
    endloop
    set row = 0
    call WOS_STATS_Text(WOS_STATS_TeamTitle[0], WOS_STATS_TeamCaption(0))
    call WOS_STATS_Text(WOS_STATS_TeamTitle[1], WOS_STATS_TeamCaption(1))
    if WOS_STATS_IsFinal[viewerPid] then
        if screenshotSeconds < 0 then
            set screenshotSeconds = 0
        endif
        call WOS_STATS_Text(WOS_STATS_ScreenshotClock, "|cffffd36bScreenshot: |r|cffffffff" + I2S(screenshotSeconds) + "s|r")
    else
        call WOS_STATS_Text(WOS_STATS_ScreenshotClock, "")
    endif

    loop
        exitwhen row >= WOS_STATS_PLAYER_COUNT
        call WOS_STATS_UpdateRow(row, viewerPid, mvpPid)
        set row = row + 1
    endloop
    call WOS_STATS_UpdateTeamTotal(viewerPid, 0, WOS_STATS_IsExpanded[viewerPid])
    call WOS_STATS_UpdateTeamTotal(viewerPid, 1, WOS_STATS_IsExpanded[viewerPid])
    set WOS_STATS_LastDataSig[viewerPid] = signature
    static if LIBRARY_DamageStats then
        call DamageStatsShowInStats(false, WOS_STATS_ViewWidth, WOS_STATS_ViewHeight, WOS_STATS_ViewTop)
    endif
endfunction


//===========================================================================
// Финальный экран матча. Вызывается один раз после установки END1 = 1.
// У каждого клиента открывает его локальную копию табло в подробном режиме.
//===========================================================================
private function WOS_STATS_Periodic takes nothing returns nothing
    local integer pid = 0
    local integer viewer = GetPlayerId(GetLocalPlayer())
    local boolean active = false
    // Shared state alone controls timer lifetime; closed windows do no rendering.
    loop
        exitwhen pid >= WOS_STATS_VIEWER_COUNT
        if WOS_STATS_IsOpen[pid] then
            set active = true
        endif
        set pid = pid + 1
    endloop
    if not active then
        set WOS_STATS_TimerRunning = false
        call PauseTimer(WOS_STATS_UpdateTimer)
        return
    endif
    call WOS_STATS_Snapshot()
    // Refresh changed numbers every half-second, with a 10 s arena fallback.
    set WOS_STATS_ArenaRefreshTicks = WOS_STATS_ArenaRefreshTicks + 1
    if viewer < WOS_STATS_VIEWER_COUNT and WOS_STATS_IsOpen[viewer] then
        // No ClearTextMessages here: the final screen shows the chat on its left.
        call WOS_STATS_Show(WOS_STATS_Main,true)
        if WOS_STATS_IsFinal[viewer] or WOS_STATS_LastDataSig[viewer] != WOS_STATS_DataSignature(viewer) or (CondArena != 0 and WOS_STATS_ArenaRefreshTicks >= 20) then
            call WOS_STATS_UpdateForPlayer(viewer)
        endif
    endif
    if WOS_STATS_ArenaRefreshTicks >= 20 then
        set WOS_STATS_ArenaRefreshTicks = 0
    endif
endfunction

private function WOS_STATS_WakeTimer takes nothing returns nothing
    if not WOS_STATS_TimerRunning then
        set WOS_STATS_TimerRunning = true
        call TimerStart(WOS_STATS_UpdateTimer,WOS_STATS_UPDATE_PERIOD,true,function WOS_STATS_Periodic)
    endif
endfunction

function WOS_STATS_ShowFinal takes nothing returns nothing
    local integer pid = 0

    call WOS_STATS_WakeTimer()
    // Всегда оставляем десять строк, включая игроков без активного героя.
    set WOS_STATS_SHOW_INACTIVE_PLAYERS = true
    call WOS_STATS_Snapshot()

    loop
        exitwhen pid >= WOS_STATS_VIEWER_COUNT
        // Состояние записывается одинаково на всех клиентах.
        set WOS_STATS_IsOpen[pid] = true
        set WOS_STATS_IsExpanded[pid] = true
        set WOS_STATS_IsFinal[pid] = true
        set WOS_STATS_IsOpaque[pid] = true
        set WOS_STATS_DamageTab[pid] = false

        // GetLocalPlayer используется только в условии локальной работы
        // с сообщениями и фреймами. Локальный pid нигде не сохраняется.
        if GetLocalPlayer() == Player(pid) then
            // Удаляет с экрана чат и сообщения DisplayTimedTextToPlayer.
            call ClearTextMessages()
            call WUI_AnimSetVisible(WOS_STATS_Main, true)
            call BlzFrameSetVisible(WOS_STATS_Inner, true)
            call WOS_STATS_ApplyTab(pid)
            call WOS_STATS_UpdateForPlayer(pid)
            call WOS_STATS_Alpha(WOS_STATS_OpaqueBack, 255)
            call BlzFrameSetVisible(WOS_STATS_OpaqueBack, true)

            // На финальном экране управление больше не требуется.
            call BlzFrameSetVisible(WOS_STATS_OpacityButton, false)
            call BlzFrameSetVisible(WOS_STATS_ExpandButton, false)
            call BlzFrameSetVisible(WOS_STATS_CloseButton, false)
            call BlzFrameSetVisible(WOS_STATS_ClearButton, false)
            call BlzFrameSetVisible(WOS_STATS_LoadButton, false)
            call BlzFrameSetVisible(WOS_STATS_TabButton[0], false)
            call BlzFrameSetVisible(WOS_STATS_TabButton[1], false)
        endif
        set pid = pid + 1
    endloop
endfunction

private function WOS_STATS_SetOpen takes player whichPlayer, boolean open returns nothing
    local integer pid = GetPlayerId(whichPlayer)

    if pid < 0 or pid >= WOS_STATS_VIEWER_COUNT or not WOS_STATS_Ready then
        return
    endif
    set WOS_STATS_IsOpen[pid] = open
    if open then
        call WOS_STATS_WakeTimer()
        call WUI_EnterExclusiveWindow(1, whichPlayer)
        call WOS_STATS_Snapshot()
    endif
    if GetLocalPlayer() == whichPlayer then
        if open then
            // Checkpoint 25: F2 closes the Menu dropdown.
            call WUI_CloseMenuDrop()
            call WUI_AnimSetVisible(WOS_STATS_Main, true)
            call WOS_STATS_ApplyTab(pid)
            call WOS_STATS_UpdateForPlayer(pid)
        else
            call WUI_AnimSetVisible(WOS_STATS_Main, false)
            call WOS_STATS_ParkSwap(pid, false)
        endif
    endif
endfunction

// 13.12 UI Modern: F2 / the Stats icon close F2 from any tab; L opens the Damage tab,
// switches to it, or closes F2 when Damage is already shown.
// 15.12: F2 / the Stats icon reopen the tab that was shown when F2 was closed
// (the Damage view keeps its own period, direction and player as well).
// Synced (key / click events): the tab state is written on every client.
private function WOS_STATS_OpenTab takes player whichPlayer, boolean damage returns nothing
    local integer pid = GetPlayerId(whichPlayer)
    if pid < 0 or pid >= WOS_STATS_VIEWER_COUNT then
        return
    endif
    if not WOS_STATS_Ready then
        set WOS_STATS_PendingOpen[pid] = not WOS_STATS_PendingOpen[pid] or (damage and not WOS_STATS_DamageTab[pid])
        if damage then
            set WOS_STATS_DamageTab[pid] = true
        endif
        return
    endif
    if WOS_STATS_IsOpen[pid] then
        if not damage or WOS_STATS_DamageTab[pid] then
            call WOS_STATS_SetOpen(whichPlayer, false)
            return
        endif
        set WOS_STATS_DamageTab[pid] = true
        if GetLocalPlayer() == whichPlayer then
            call WOS_STATS_ApplyTab(pid)
            call WOS_STATS_UpdateForPlayer(pid)
        endif
        return
    endif
    if damage then
        set WOS_STATS_DamageTab[pid] = true
    endif
    call WOS_STATS_SetOpen(whichPlayer, true)
endfunction

private function WOS_STATS_OnKey takes nothing returns nothing
    local player p = GetTriggerPlayer()
    local integer pid = GetPlayerId(p)
    if END1 == 0 then
        if WUI_HotkeyEventIs(WUI_HOTKEY_STATS, pid) then
            call WOS_STATS_OpenTab(p, false)
        elseif WUI_HotkeyEventIs(WUI_HOTKEY_DAMAGE, pid) then
            call WOS_STATS_OpenTab(p, true)
        endif
    endif
    set p = null
endfunction

private function WOS_STATS_OnToggle takes nothing returns nothing
    local player p = GetTriggerPlayer()
    if END1 == 0 then
        call WOS_STATS_OpenTab(p, false)
    endif
    set p = null
    call WUI_ResetClickedButtonFocus()
endfunction

private function WOS_STATS_OnClose takes nothing returns nothing
    local player whichPlayer = GetTriggerPlayer()

    if END1 != 0 then
        set whichPlayer = null
        call WUI_ResetClickedButtonFocus()
        return
    endif
    call WOS_STATS_SetOpen(whichPlayer, false)
    set whichPlayer = null
    call WUI_ResetClickedButtonFocus()
endfunction

private function WOS_STATS_OnOpacity takes nothing returns nothing
    local player whichPlayer = GetTriggerPlayer()
    local integer pid = GetPlayerId(whichPlayer)

    if END1 != 0 then
        set whichPlayer = null
        call WUI_ResetClickedButtonFocus()
        return
    endif
    set WOS_STATS_IsOpaque[pid] = not WOS_STATS_IsOpaque[pid]
    call WOS_STATS_Snapshot()
    if GetLocalPlayer() == whichPlayer then
        call WOS_STATS_UpdateForPlayer(pid)
    endif
    set whichPlayer = null
    call WUI_ResetClickedButtonFocus()
endfunction

private function WOS_STATS_OnExpand takes nothing returns nothing
    local player whichPlayer = GetTriggerPlayer()
    local integer pid = GetPlayerId(whichPlayer)

    if END1 != 0 then
        set whichPlayer = null
        call WUI_ResetClickedButtonFocus()
        return
    endif
    set WOS_STATS_IsExpanded[pid] = not WOS_STATS_IsExpanded[pid]
    call WOS_STATS_Snapshot()
    if GetLocalPlayer() == whichPlayer then
        call WOS_STATS_UpdateForPlayer(pid)
    endif
    set whichPlayer = null
    call WUI_ResetClickedButtonFocus()
endfunction

// Same as the F3 / F4 keys (Systems/ButtonPressed.j), for the clicking player.
private function WOS_STATS_OnData takes nothing returns nothing
    local player whichPlayer = GetTriggerPlayer()
    local integer id = GetPlayerId(whichPlayer)
    local boolean clear = BlzGetTriggerFrame() == WOS_STATS_ClearButton
    if GetTriggeringTrigger() == WOS_STATS_DataKeys then
        // Key event: only the player's current F3 / F4 (rebindable) count.
        if WUI_HotkeyEventIs(WUI_HOTKEY_CLEAR, id) then
            set clear = true
        elseif not WUI_HotkeyEventIs(WUI_HOTKEY_LOAD, id) then
            set whichPlayer = null
            return
        endif
    endif
    if clear then
        static if LIBRARY_DamageStats then
            static if DAMAGE_STATS_ENABLED then
                call DamageStatsClear(id)
            endif
        endif
        set PlayerDamageTakenMag[id] = 0
        set PlayerDamageTakenPhys[id] = 0
        set PlayerDamagePhys[id] = 0
        set PlayerDamageMag[id] = 0
        set PlayerHeal[id] = 0
        call RestoreHealSourceStats(id, false)
    else
        static if LIBRARY_DamageStats then
            static if DAMAGE_STATS_ENABLED then
                call DamageStatsLoad(id)
            endif
        endif
        set PlayerDamageTakenMag[id] = PlayerDamageTakenMagAll[id]
        set PlayerDamageTakenPhys[id] = PlayerDamageTakenPhysAll[id]
        set PlayerDamagePhys[id] = PlayerDamagePhysAll[id]
        set PlayerDamageMag[id] = PlayerDamageMagAll[id]
        set PlayerHeal[id] = PlayerHealAll[id]
        call RestoreHealSourceStats(id, true)
    endif
    call WOS_STATS_Snapshot()
    if GetLocalPlayer() == whichPlayer then
        if WOS_STATS_IsOpen[id] then
            call WOS_STATS_UpdateForPlayer(id)
        endif
    endif
    set whichPlayer = null
    if GetTriggeringTrigger() == WOS_STATS_DataTrigger then
        call WUI_ResetClickedButtonFocus()
    endif
endfunction

// 13.12 UI Modern: header tabs. Overview is the table, Damage shows the Damage Stats
// details inside this window (synced click: the tab state is written everywhere).
private function WOS_STATS_OnTab takes nothing returns nothing
    local player whichPlayer = GetTriggerPlayer()
    local integer pid = GetPlayerId(whichPlayer)
    local boolean damage = BlzGetTriggerFrame() == WOS_STATS_TabButton[1]
    if END1 == 0 and pid >= 0 and pid < WOS_STATS_VIEWER_COUNT and WOS_STATS_IsOpen[pid] then
        set WOS_STATS_DamageTab[pid] = damage
        if GetLocalPlayer() == whichPlayer then
            call WOS_STATS_ApplyTab(pid)
            call WOS_STATS_UpdateForPlayer(pid)
        endif
    endif
    set whichPlayer = null
    call WUI_ResetClickedButtonFocus()
endfunction

// Header tab: tab-active / tab-idle strip with a centred caption (built in sync).
private function WOS_STATS_Tab takes integer index, string caption, integer context returns nothing
    local framehandle control = BlzCreateFrameByType("BUTTON", "WosStatsTab", WOS_STATS_Main, "", context)
    call BlzFrameSetLevel(control, 60)
    call BlzFrameSetPoint(control, FRAMEPOINT_CENTER, WOS_STATS_Anchor, FRAMEPOINT_BOTTOMLEFT, WOS_STATS_ScaleX(0.272 + 0.039 * I2R(index)), WOS_STATS_ScaleY(0.492))
    call BlzFrameSetSize(control, WOS_STATS_ScaleSize(0.038), WOS_STATS_ScaleSize(0.015))
    set WOS_STATS_TabBack[index] = BlzCreateFrameByType("BACKDROP", "WosStatsTabBack", control, "", context)
    call BlzFrameSetAllPoints(WOS_STATS_TabBack[index], control)
    call BlzFrameSetEnable(WOS_STATS_TabBack[index], false)
    set WOS_STATS_TabText[index] = BlzCreateFrameByType("TEXT", "WosStatsTabText", control, "", context)
    call BlzFrameSetAllPoints(WOS_STATS_TabText[index], control)
    call BlzFrameSetTextAlignment(WOS_STATS_TabText[index], TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
    call BlzFrameSetEnable(WOS_STATS_TabText[index], false)
    call WUI_AnchoredSetScale(WOS_STATS_TabText[index], 0.58 * WOS_STATS_GetUIScale())
    if index == 0 then
        call WOS_STATS_Tex(WOS_STATS_TabBack[index], WOS_STATS_TEX_TAB_ACTIVE, 0, true)
        call WOS_STATS_Text(WOS_STATS_TabText[index], "|cffffffff" + caption + "|r")
    else
        call WOS_STATS_Tex(WOS_STATS_TabBack[index], WOS_STATS_TEX_TAB_IDLE, 0, true)
        call WOS_STATS_Text(WOS_STATS_TabText[index], WOS_STATS_C_CAPTION + caption + "|r")
    endif
    call BlzTriggerRegisterFrameEvent(WOS_STATS_TabTrigger, control, FRAMEEVENT_CONTROL_CLICK)
    set WOS_STATS_TabButton[index] = control
    set control = null
endfunction

// Gold glyph button with a key badge (F3 / F4) in its corner.
private function WOS_STATS_DataButton takes string glyph, string key, integer context returns framehandle
    local framehandle control = BlzCreateFrameByType("BUTTON", "WosStatsDataButton", WOS_STATS_Main, "", context)
    local framehandle part
    local framehandle badge
    call BlzFrameSetSize(control, WOS_STATS_ScaleSize(0.018), WOS_STATS_ScaleSize(0.018))
    call BlzFrameSetLevel(control, 60)
    set part = BlzCreateFrameByType("BACKDROP", "WosStatsDataFill", control, "", context)
    call BlzFrameSetAllPoints(part, control)
    call WOS_STATS_Tex(part, WUI_FILL_NORMAL, 0, true)
    call BlzFrameSetEnable(part, false)
    set part = BlzCreateFrameByType("BACKDROP", "WosStatsDataGlyph", control, "", context)
    call BlzFrameSetPoint(part, FRAMEPOINT_CENTER, control, FRAMEPOINT_CENTER, 0.0, 0.0)
    call BlzFrameSetSize(part, WOS_STATS_ScaleSize(0.012), WOS_STATS_ScaleSize(0.012))
    call WOS_STATS_Tex(part, glyph, 0, true)
    call BlzFrameSetEnable(part, false)
    set part = WUI_GoldFrame("WosStatsDataEdge", control, 0.0026, 0.0050)
    // The key badge is the rebindable WUI hotkey badge (see WOS_STATS_CreateUI).
    call BlzTriggerRegisterFrameEvent(WOS_STATS_DataTrigger, control, FRAMEEVENT_CONTROL_CLICK)
    set part = null
    set badge = null
    return control
endfunction


//===========================================================================
// Создание интерфейса
//===========================================================================
private function WOS_STATS_CreateHeaders takes nothing returns nothing
    local integer team = 0
    local integer column
    local integer index
    local real headerY
    local real totalY
    local string teamColor
    local string teamName

    loop
        exitwhen team >= 2
        if team == 0 then
            set headerY = 0.441
            set totalY = 0.326
            set teamColor = "|cffff4040"
            set teamName = "Wos Enjoyers"
            // 13.12 UI Modern: team plaque = fading team strip (no gold edge).
            set WOS_STATS_TeamPlaque[team] = WOS_STATS_CreateBackdrop(WOS_STATS_Inner, WOS_STATS_TEX_TEAM_RED, 0.297, 0.474, 0.200, 0.015, 255, 150 + team)
            set WOS_STATS_TeamTitle[team] = WOS_STATS_CreateText(WOS_STATS_Inner, 0.300, 0.474, 0.194, 0.014, 0.68, TEXT_JUSTIFY_LEFT, WOS_STATS_TeamCaption(team), 100 + team)
        else
            set headerY = 0.294
            set totalY = 0.179
            set teamColor = "|cff4080ff"
            set teamName = "Wos Haters"
            set WOS_STATS_TeamPlaque[team] = WOS_STATS_CreateBackdrop(WOS_STATS_Inner, WOS_STATS_TEX_TEAM_BLUE, 0.297, 0.340, 0.200, 0.015, 255, 150 + team)
            set WOS_STATS_TeamTitle[team] = WOS_STATS_CreateText(WOS_STATS_Inner, 0.300, 0.340, 0.194, 0.014, 0.68, TEXT_JUSTIFY_LEFT, WOS_STATS_TeamCaption(team), 100 + team)
        endif

        set index = team * 9
        set WOS_STATS_HeaderText[index + 0] = WOS_STATS_CreateText(WOS_STATS_Inner, 0.275, headerY, 0.100, 0.014, 0.44, TEXT_JUSTIFY_LEFT, "|cffc6cbd1PLAYER|r", 200 + index)
        set WOS_STATS_HeaderText[index + 1] = WOS_STATS_CreateText(WOS_STATS_Inner, WOS_STATS_ColumnX(0), headerY, 0.060, 0.014, 0.42, TEXT_JUSTIFY_CENTER, "|cffffd36bK|r |cffc6cbd1/|r |cffd58cffD|r", 201 + index)
        set WOS_STATS_HeaderText[index + 2] = WOS_STATS_CreateText(WOS_STATS_Inner, WOS_STATS_ExpandedColumnX(1), headerY, 0.065, 0.014, 0.38, TEXT_JUSTIFY_CENTER, "|cffd58cffDEATHS|r", 202 + index)
        set WOS_STATS_HeaderText[index + 3] = WOS_STATS_CreateText(WOS_STATS_Inner, WOS_STATS_ColumnX(2), headerY, 0.075, 0.014, 0.38, TEXT_JUSTIFY_CENTER, "|cffff8a73DAMAGE|r", 203 + index)
        set WOS_STATS_HeaderText[index + 4] = WOS_STATS_CreateText(WOS_STATS_Inner, WOS_STATS_ExpandedColumnX(3), headerY, 0.075, 0.014, 0.34, TEXT_JUSTIFY_CENTER, "|cff6fa8ffMAGICAL DEALT|r", 204 + index)
        set WOS_STATS_HeaderText[index + 5] = WOS_STATS_CreateText(WOS_STATS_Inner, WOS_STATS_ColumnX(3), headerY, 0.060, 0.014, 0.42, TEXT_JUSTIFY_CENTER, "|cff63e692HEAL|r", 205 + index)
        set WOS_STATS_HeaderText[index + 6] = WOS_STATS_CreateText(WOS_STATS_Inner, WOS_STATS_ColumnX(4), headerY, 0.100, 0.014, 0.34, TEXT_JUSTIFY_CENTER, "|cff91b8ffTAKEN DAMAGE|r", 206 + index)
        set WOS_STATS_HeaderText[index + 7] = WOS_STATS_CreateText(WOS_STATS_Inner, WOS_STATS_ExpandedColumnX(6), headerY, 0.075, 0.014, 0.34, TEXT_JUSTIFY_CENTER, "|cff91b8ffMAGICAL TAKEN|r", 207 + index)
        set WOS_STATS_HeaderText[index + 8] = WOS_STATS_CreateText(WOS_STATS_Inner, 0.560, headerY, 0.080, 0.014, 0.42, TEXT_JUSTIFY_CENTER, "|cffc6cbd1ITEMS|r", 208 + index)
        call BlzFrameSetVisible(WOS_STATS_HeaderText[index + 2], false)
        call BlzFrameSetVisible(WOS_STATS_HeaderText[index + 4], false)
        call BlzFrameSetVisible(WOS_STATS_HeaderText[index + 7], false)

        set WOS_STATS_TotalLabel[team] = WOS_STATS_CreateText(WOS_STATS_Inner, 0.263, totalY, 0.100, 0.011, 0.36, TEXT_JUSTIFY_LEFT, teamColor + "TEAM TOTAL|r", 300 + team)
        set column = 0
        loop
            exitwhen column >= 7
            set WOS_STATS_TotalText[team * 7 + column] = WOS_STATS_CreateText(WOS_STATS_Inner, WOS_STATS_ExpandedColumnX(column), totalY, WOS_STATS_ExpandedColumnWidth(column), 0.014, 0.45, TEXT_JUSTIFY_CENTER, "|cffffffff0|r", 320 + team * 7 + column)
            set column = column + 1
        endloop
        set WOS_STATS_TotalDamageHover[team] = WOS_STATS_CreateHoverArea(WOS_STATS_Inner, WOS_STATS_ColumnX(2), totalY, WOS_STATS_ColumnWidth(2), 0.012, 360 + team * 2)
        set WOS_STATS_TotalTakenHover[team] = WOS_STATS_CreateHoverArea(WOS_STATS_Inner, WOS_STATS_ColumnX(4), totalY, WOS_STATS_ColumnWidth(4), 0.012, 361 + team * 2)
        call WOS_STATS_CreateCombatTooltip(WOS_STATS_TotalDamageHover[team], 20 + team * 2)
        call WOS_STATS_CreateCombatTooltip(WOS_STATS_TotalTakenHover[team], 21 + team * 2)
        set team = team + 1
    endloop
endfunction

private function WOS_STATS_CreateRow takes integer row returns nothing
    local real y
        set y = WOS_STATS_RowY(row)
        set WOS_STATS_RowBack[row] = WOS_STATS_CreateBackdrop(WOS_STATS_Inner, WOS_STATS_TEX_ROW, WOS_STATS_PANEL_X, y, WOS_STATS_ROW_WIDTH, WOS_STATS_ROW_HEIGHT, 105, 600 + row)
        call BlzFrameSetLevel(WOS_STATS_RowBack[row], 3)

        // Содержимое является соседним слоем, а не ребёнком полупрозрачной полосы.
        // Поэтому alpha RowBack больше не затрагивает портрет, текст и предметы.
        set WOS_STATS_RowContent[row] = BlzCreateFrameByType("FRAME", "WosStatsRowContent", WOS_STATS_Inner, "", 650 + row)
        call BlzFrameSetPoint(WOS_STATS_RowContent[row], FRAMEPOINT_CENTER, WOS_STATS_Anchor, FRAMEPOINT_BOTTOMLEFT, WOS_STATS_ScaleX(WOS_STATS_PANEL_X), WOS_STATS_ScaleY(y))
        call BlzFrameSetSize(WOS_STATS_RowContent[row], WOS_STATS_ScaleSize(WOS_STATS_ROW_WIDTH), WOS_STATS_ScaleSize(WOS_STATS_ROW_HEIGHT))
        call BlzFrameSetLevel(WOS_STATS_RowContent[row], 10)
        call WOS_STATS_Alpha(WOS_STATS_RowContent[row], 255)

        set WOS_STATS_HeroIcon[row] = BlzCreateFrameByType("BACKDROP", "WosStatsHeroIcon", WOS_STATS_RowContent[row], "", 700 + row)
        call BlzFrameSetPoint(WOS_STATS_HeroIcon[row], FRAMEPOINT_CENTER, WOS_STATS_Anchor, FRAMEPOINT_BOTTOMLEFT, WOS_STATS_ScaleX(0.233), WOS_STATS_ScaleY(y))
        call BlzFrameSetSize(WOS_STATS_HeroIcon[row], WOS_STATS_ScaleSize(WOS_STATS_HERO_ICON_SIZE), WOS_STATS_ScaleSize(WOS_STATS_HERO_ICON_SIZE))
        call WOS_STATS_Tex(WOS_STATS_HeroIcon[row], WOS_STATS_TEX_EMPTY, 0, false)

        set WOS_STATS_MvpText[row] = WOS_STATS_CreateText(WOS_STATS_RowContent[row], 0.211, y, 0.048, 0.0095, 0.46, TEXT_JUSTIFY_CENTER, "", 680 + row)
        call BlzFrameSetLevel(WOS_STATS_MvpText[row], 30)
        set WOS_STATS_MvpHover[row] = WOS_STATS_CreateHoverArea(WOS_STATS_RowContent[row], 0.211, y, 0.030, WOS_STATS_ROW_HEIGHT, 690 + row)
        call WOS_STATS_CreateSimpleTooltip(WOS_STATS_MvpHover[row], "|cffffd36bMVP|r = highest contribution, |cffc6cbd1SVP|r = best of the other team\nKills + damage + healing + tanking - deaths", 0.185, 0.034, 5400 + row)

        set WOS_STATS_PlayerName[row] = WOS_STATS_CreateText(WOS_STATS_RowContent[row], 0.275, y, 0.068, 0.013, 0.54, TEXT_JUSTIFY_LEFT, "", 800 + row)
        set WOS_STATS_KillText[row] = WOS_STATS_CreateText(WOS_STATS_RowContent[row], WOS_STATS_ColumnX(0), y, WOS_STATS_ColumnWidth(0), 0.011, 0.49, TEXT_JUSTIFY_CENTER, "0", 820 + row)
        set WOS_STATS_DeathText[row] = WOS_STATS_CreateText(WOS_STATS_RowContent[row], WOS_STATS_ColumnX(1), y, WOS_STATS_ColumnWidth(1), 0.011, 0.49, TEXT_JUSTIFY_CENTER, "0", 840 + row)
        set WOS_STATS_DamageText[row] = WOS_STATS_CreateText(WOS_STATS_RowContent[row], WOS_STATS_ColumnX(2), y, WOS_STATS_ColumnWidth(2), 0.011, 0.47, TEXT_JUSTIFY_CENTER, "0", 860 + row)
        set WOS_STATS_DamageMagText[row] = WOS_STATS_CreateText(WOS_STATS_RowContent[row], WOS_STATS_ExpandedColumnX(3), y, WOS_STATS_ExpandedColumnWidth(3), 0.014, 0.47, TEXT_JUSTIFY_CENTER, "0", 870 + row)
        set WOS_STATS_HealText[row] = WOS_STATS_CreateText(WOS_STATS_RowContent[row], WOS_STATS_ColumnX(3), y, WOS_STATS_ColumnWidth(3), 0.011, 0.47, TEXT_JUSTIFY_CENTER, "0", 880 + row)
        set WOS_STATS_TakenText[row] = WOS_STATS_CreateText(WOS_STATS_RowContent[row], WOS_STATS_ColumnX(4), y, WOS_STATS_ColumnWidth(4), 0.011, 0.45, TEXT_JUSTIFY_CENTER, "0", 900 + row)
        set WOS_STATS_TakenMagText[row] = WOS_STATS_CreateText(WOS_STATS_RowContent[row], WOS_STATS_ExpandedColumnX(6), y, WOS_STATS_ExpandedColumnWidth(6), 0.014, 0.45, TEXT_JUSTIFY_CENTER, "0", 910 + row)
        call BlzFrameSetVisible(WOS_STATS_DeathText[row], false)
        call BlzFrameSetVisible(WOS_STATS_DamageMagText[row], false)
        call BlzFrameSetVisible(WOS_STATS_TakenMagText[row], false)

        set WOS_STATS_DamageHover[row] = WOS_STATS_CreateHoverArea(WOS_STATS_RowContent[row], WOS_STATS_ColumnX(2), y, WOS_STATS_ColumnWidth(2), WOS_STATS_ROW_HEIGHT, 920 + row)
        set WOS_STATS_TakenHover[row] = WOS_STATS_CreateHoverArea(WOS_STATS_RowContent[row], WOS_STATS_ColumnX(4), y, WOS_STATS_ColumnWidth(4), WOS_STATS_ROW_HEIGHT, 940 + row)
        call WOS_STATS_CreateCombatTooltip(WOS_STATS_DamageHover[row], row * 2)
        call WOS_STATS_CreateCombatTooltip(WOS_STATS_TakenHover[row], row * 2 + 1)

        // 13.12 UI Modern: damage share bar (track + fill from its left edge).
        set WOS_STATS_DamageBarBack[row] = WOS_STATS_CreateBackdrop(WOS_STATS_RowContent[row], WOS_STATS_TEX_BAR_BACK, WOS_STATS_ColumnX(2), y - 0.0042, WOS_STATS_BAR_WIDTH, WOS_STATS_BAR_HEIGHT, 255, 960 + row)
        call BlzFrameSetLevel(WOS_STATS_DamageBarBack[row], 12)
        set WOS_STATS_DamageBarFill[row] = BlzCreateFrameByType("BACKDROP", "WosStatsDamageBarFill", WOS_STATS_DamageBarBack[row], "", 980 + row)
        call BlzFrameSetPoint(WOS_STATS_DamageBarFill[row], FRAMEPOINT_LEFT, WOS_STATS_DamageBarBack[row], FRAMEPOINT_LEFT, 0.0, 0.0)
        call BlzFrameSetSize(WOS_STATS_DamageBarFill[row], WOS_STATS_ScaleSize(WOS_STATS_BAR_WIDTH), WOS_STATS_ScaleSize(WOS_STATS_BAR_HEIGHT))
        call WOS_STATS_Tex(WOS_STATS_DamageBarFill[row], WOS_STATS_TEX_BAR_DMG, 0, true)
        call BlzFrameSetVisible(WOS_STATS_DamageBarFill[row], false)

        set WOS_STATS_LastRowPid[row] = -1
        set WOS_STATS_LastHeroType[row] = 0
        set WOS_STATS_LastHeroDead[row] = false
        call BlzFrameSetVisible(WOS_STATS_RowBack[row], false)
        call BlzFrameSetVisible(WOS_STATS_RowContent[row], false)
endfunction

private function WOS_STATS_CreateRowItems takes integer row returns nothing
    local integer slot
    local integer itemIndex
    local real itemX
    local real y = WOS_STATS_RowY(row)
    local framehandle icon
        set slot = 0
        loop
            exitwhen slot >= WOS_STATS_ITEM_COUNT
            set itemIndex = row * WOS_STATS_ITEM_COUNT + slot
            set itemX = 0.527 + I2R(slot) * WOS_STATS_ITEM_STEP
            set WOS_STATS_ItemButton[itemIndex] = BlzCreateFrameByType("BUTTON", "WosStatsItemButton", WOS_STATS_RowContent[row], "WOSIconButtonTemplate", 1000 + itemIndex)
            call WUI_RegisterPassiveFocus(WOS_STATS_ItemButton[itemIndex])
            call BlzFrameSetPoint(WOS_STATS_ItemButton[itemIndex], FRAMEPOINT_CENTER, WOS_STATS_Anchor, FRAMEPOINT_BOTTOMLEFT, WOS_STATS_ScaleX(itemX), WOS_STATS_ScaleY(y))
            call BlzFrameSetSize(WOS_STATS_ItemButton[itemIndex], WOS_STATS_ScaleSize(WOS_STATS_ITEM_ICON_SIZE), WOS_STATS_ScaleSize(WOS_STATS_ITEM_ICON_SIZE))
            call BlzFrameSetLevel(WOS_STATS_ItemButton[itemIndex], 25)

            set icon = BlzCreateFrameByType("BACKDROP", "WosStatsItemIcon", WOS_STATS_ItemButton[itemIndex], "", 1100 + itemIndex)
            call BlzFrameSetAllPoints(icon, WOS_STATS_ItemButton[itemIndex])
            call BlzFrameSetLevel(icon, 26)
            call WOS_STATS_Tex(icon, WOS_STATS_TEX_EMPTY, 0, false)
            set WOS_STATS_ItemIcon[itemIndex] = icon
            call WOS_STATS_CreateItemTooltip(WOS_STATS_ItemButton[itemIndex], itemIndex)
            call BlzFrameSetVisible(WOS_STATS_ItemButton[itemIndex], false)
            set slot = slot + 1
        endloop

    set icon = null
endfunction

private function WOS_STATS_CreateCloseTooltip takes nothing returns nothing
    call WOS_STATS_CreateSimpleTooltip(WOS_STATS_CloseButton, "|cffffffffClose window|nHotkey: ESC|r", 0.095, 0.032, 5490)
endfunction

private function WOS_STATS_CreateShell takes nothing returns nothing
    local framehandle gameUI = WUI_GetRoot()
    local framehandle chrome

    // Компактная рамка ListBoxWar3: тоньше EscMenuBackdrop и не подрезает
    // верхнюю строку интерфейса толстой каменной кромкой.
    set WOS_STATS_Anchor = BlzCreateFrameByType("FRAME", "WOSScoreboardAnchor", gameUI, "", 4699)
    call BlzFrameSetSize(WOS_STATS_Anchor, 0.001, 0.001)
    call BlzFrameSetAbsPoint(WOS_STATS_Anchor, FRAMEPOINT_BOTTOMLEFT, 0.000, 0.000)
    call BlzFrameSetEnable(WOS_STATS_Anchor, false)
    set WOS_STATS_Main = BlzCreateFrameByType("FRAME", "WOSScoreboardWindow", gameUI, "", 4700)
    call BlzFrameSetVisible(WOS_STATS_Main, false)
    call WUI_RegisterRangeCover(WOS_STATS_Main)
    call WUI_RegisterWindowPart(1, WOS_STATS_Main)
    // 09.12b: F2 slides in from the left screen edge into the centre and back out
    // (shop ease, no alpha: the alpha fade left the zebra rows white).
    call WUI_AnimSetDrop(WOS_STATS_Main, WOS_STATS_Anchor, 3, 0.000, 0.000, -0.860, 0.000, true)
    // Above the top strip and its repick/swap dock.
    call BlzFrameSetLevel(WOS_STATS_Main, 70)
    call BlzFrameSetPoint(WOS_STATS_Main, FRAMEPOINT_CENTER, WOS_STATS_Anchor, FRAMEPOINT_BOTTOMLEFT, WOS_STATS_ScaleX(WOS_STATS_PANEL_X), WOS_STATS_ScaleY(WOS_STATS_PANEL_Y))
    call BlzFrameSetSize(WOS_STATS_Main, WOS_STATS_ScaleSize(WOS_STATS_PANEL_WIDTH), WOS_STATS_ScaleSize(WOS_STATS_PANEL_HEIGHT))
    set WOS_STATS_OpaqueBack = WOS_STATS_CreateBackdrop(WOS_STATS_Main, WOS_STATS_TEX_PANEL_FILL, WOS_STATS_PANEL_X, WOS_STATS_PANEL_Y, WOS_STATS_CONTENT_WIDTH, WOS_STATS_CONTENT_HEIGHT, 255, 4709)
    call BlzFrameSetLevel(WOS_STATS_OpaqueBack, 1)
    call BlzFrameSetVisible(WOS_STATS_OpaqueBack, true)
    // Flush ornate rails on the fill (fill and rails always follow each other).
    set chrome = WUI_OrnateBorder("WOSScoreboardMetal", WOS_STATS_OpaqueBack, 0.022)
    // Невидимый контейнер: он не закрывает текстуру ListBoxWar3 у Main.
    // Чёрный фон остаётся только у WOS_STATS_RowBack каждой строки игрока.
    set WOS_STATS_Inner = BlzCreateFrameByType("FRAME", "WosStatsInner", WOS_STATS_Main, "", 4701)
    call BlzFrameSetPoint(WOS_STATS_Inner, FRAMEPOINT_CENTER, WOS_STATS_Anchor, FRAMEPOINT_BOTTOMLEFT, WOS_STATS_ScaleX(WOS_STATS_PANEL_X), WOS_STATS_ScaleY(WOS_STATS_PANEL_Y))
    call BlzFrameSetSize(WOS_STATS_Inner, WOS_STATS_ScaleSize(WOS_STATS_CONTENT_WIDTH), WOS_STATS_ScaleSize(WOS_STATS_CONTENT_HEIGHT))
    call BlzFrameSetLevel(WOS_STATS_Inner, 2)
    // 13.12 UI Modern: header container (stays on the Damage tab, where Inner hides).
    set WOS_STATS_Head = BlzCreateFrameByType("FRAME", "WosStatsHead", WOS_STATS_Main, "", 4716)
    call BlzFrameSetAllPoints(WOS_STATS_Head, WOS_STATS_Main)
    call BlzFrameSetLevel(WOS_STATS_Head, 4)
    call BlzFrameSetEnable(WOS_STATS_Head, false)

    set WOS_STATS_Title = WOS_STATS_CreateText(WOS_STATS_Head, 0.228, 0.492, 0.062, 0.015, 0.62, TEXT_JUSTIFY_LEFT, "|cffe8ecf1MATCH STATS|r", 4702)
    set WOS_STATS_Score = WOS_STATS_CreateText(WOS_STATS_Head, 0.360, 0.491, 0.044, 0.021, 1.00, TEXT_JUSTIFY_CENTER, "", 4707)
    set WOS_STATS_MatchInfo = WOS_STATS_CreateText(WOS_STATS_Head, 0.405, 0.492, 0.046, 0.016, 0.72, TEXT_JUSTIFY_CENTER, "", 4703)
    set WOS_STATS_ScreenshotClock = WOS_STATS_CreateText(WOS_STATS_Head, 0.495, 0.492, 0.085, 0.016, 0.82, TEXT_JUSTIFY_CENTER, "", 4714)
    call BlzFrameSetVisible(WOS_STATS_ScreenshotClock, false)
    // 13.12 UI Modern: Train kills (match-wide) instead of the game clock; gold header line.
    set WOS_STATS_TrainIcon = WOS_STATS_CreateBackdrop(WOS_STATS_Head, "UI\\WOS\\glyph-train.blp", 0.478, 0.492, 0.018, 0.0081, 255, 4717)
    call BlzFrameSetEnable(WOS_STATS_TrainIcon, false)
    set WOS_STATS_TrainKills = WOS_STATS_CreateText(WOS_STATS_Head, 0.470, 0.492, 0.070, 0.015, 0.62, TEXT_JUSTIFY_CENTER, "", 4708)
    set WOS_STATS_HeaderLine = WOS_STATS_CreateBackdrop(WOS_STATS_Head, WOS_STATS_TEX_ACCENT, WOS_STATS_PANEL_X, 0.4835, WOS_STATS_ROW_WIDTH, 0.0015, 255, 4715)

    // Обычный BUTTON без шаблона: hitbox совпадает с визуальной позицией.
    set WOS_STATS_CloseButton = BlzCreateFrameByType("BUTTON", "WosStatsCloseButton", WOS_STATS_Main, "", 4704)
    call BlzFrameSetPoint(WOS_STATS_CloseButton, FRAMEPOINT_CENTER, WOS_STATS_Anchor, FRAMEPOINT_BOTTOMLEFT, WOS_STATS_ScaleX(0.598), WOS_STATS_ScaleY(0.492))
    call BlzFrameSetSize(WOS_STATS_CloseButton, WOS_STATS_ScaleSize(0.018), WOS_STATS_ScaleSize(0.018))
    call BlzFrameSetLevel(WOS_STATS_CloseButton, 60)
    set WOS_STATS_CloseIcon = BlzCreateFrameByType("BACKDROP", "WosStatsCloseIcon", WOS_STATS_CloseButton, "", 4705)
    call BlzFrameSetPoint(WOS_STATS_CloseIcon, FRAMEPOINT_CENTER, WOS_STATS_CloseButton, FRAMEPOINT_CENTER, 0.0, 0.0)
    call BlzFrameSetSize(WOS_STATS_CloseIcon, WOS_STATS_ScaleSize(0.011), WOS_STATS_ScaleSize(0.011))
    call BlzFrameSetLevel(WOS_STATS_CloseIcon, 61)
    set chrome = BlzCreateFrameByType("BACKDROP", "WosStatsCloseFill", WOS_STATS_CloseButton, "", 0)
    call BlzFrameSetAllPoints(chrome, WOS_STATS_CloseButton)
    call WOS_STATS_Tex(chrome, WUI_FILL_NORMAL, 0, true)
    call BlzFrameSetLevel(chrome, 60)
    call BlzFrameSetEnable(chrome, false)
    set chrome = WUI_GoldFrame("WosStatsCloseEdge", WOS_STATS_CloseButton, 0.0026, 0.0050)
    call BlzFrameSetLevel(chrome, 62)
    call BlzFrameSetSize(WOS_STATS_CloseIcon, WOS_STATS_ScaleSize(0.012), WOS_STATS_ScaleSize(0.012))
    call WOS_STATS_Tex(WOS_STATS_CloseIcon, WOS_STATS_TEX_CLOSE, 0, true)

    set WOS_STATS_OpacityButton = BlzCreateFrameByType("BUTTON", "WosStatsOpacityButton", WOS_STATS_Main, "", 4710)
    call BlzFrameSetPoint(WOS_STATS_OpacityButton, FRAMEPOINT_CENTER, WOS_STATS_Anchor, FRAMEPOINT_BOTTOMLEFT, WOS_STATS_ScaleX(0.558), WOS_STATS_ScaleY(0.492))
    call BlzFrameSetSize(WOS_STATS_OpacityButton, WOS_STATS_ScaleSize(0.018), WOS_STATS_ScaleSize(0.018))
    call BlzFrameSetLevel(WOS_STATS_OpacityButton, 60)
    set WOS_STATS_OpacityIcon = BlzCreateFrameByType("BACKDROP", "WosStatsOpacityIcon", WOS_STATS_OpacityButton, "", 4711)
    call BlzFrameSetPoint(WOS_STATS_OpacityIcon, FRAMEPOINT_CENTER, WOS_STATS_OpacityButton, FRAMEPOINT_CENTER, 0.0, 0.0)
    call BlzFrameSetSize(WOS_STATS_OpacityIcon, WOS_STATS_ScaleSize(0.011), WOS_STATS_ScaleSize(0.011))
    call BlzFrameSetLevel(WOS_STATS_OpacityIcon, 61)
    call WOS_STATS_Tex(WOS_STATS_OpacityIcon, WOS_STATS_TEX_OPACITY_OFF, 0, true)

    set WOS_STATS_ExpandButton = BlzCreateFrameByType("BUTTON", "WosStatsExpandButton", WOS_STATS_Main, "", 4712)
    call BlzFrameSetPoint(WOS_STATS_ExpandButton, FRAMEPOINT_CENTER, WOS_STATS_Anchor, FRAMEPOINT_BOTTOMLEFT, WOS_STATS_ScaleX(0.578), WOS_STATS_ScaleY(0.492))
    call BlzFrameSetSize(WOS_STATS_ExpandButton, WOS_STATS_ScaleSize(0.018), WOS_STATS_ScaleSize(0.018))
    call BlzFrameSetLevel(WOS_STATS_ExpandButton, 60)
    set WOS_STATS_ExpandIcon = BlzCreateFrameByType("BACKDROP", "WosStatsExpandIcon", WOS_STATS_ExpandButton, "", 4713)
    call BlzFrameSetPoint(WOS_STATS_ExpandIcon, FRAMEPOINT_CENTER, WOS_STATS_ExpandButton, FRAMEPOINT_CENTER, 0.0, 0.0)
    call BlzFrameSetSize(WOS_STATS_ExpandIcon, WOS_STATS_ScaleSize(0.011), WOS_STATS_ScaleSize(0.011))
    call BlzFrameSetLevel(WOS_STATS_ExpandIcon, 61)
    set chrome = BlzCreateFrameByType("BACKDROP", "WosStatsExpandFill", WOS_STATS_ExpandButton, "", 0)
    call BlzFrameSetAllPoints(chrome, WOS_STATS_ExpandButton)
    call WOS_STATS_Tex(chrome, WUI_FILL_NORMAL, 0, true)
    call BlzFrameSetLevel(chrome, 60)
    call BlzFrameSetEnable(chrome, false)
    set chrome = WUI_GoldFrame("WosStatsExpandEdge", WOS_STATS_ExpandButton, 0.0026, 0.0050)
    call BlzFrameSetLevel(chrome, 62)
    call BlzFrameSetSize(WOS_STATS_ExpandIcon, WOS_STATS_ScaleSize(0.012), WOS_STATS_ScaleSize(0.012))
    call WOS_STATS_Tex(WOS_STATS_ExpandIcon, WOS_STATS_TEX_EXPAND, 0, true)

    set gameUI = null
    set chrome = null
endfunction

// Input is bound before any scoreboard shell/header/row construction.
private function WOS_STATS_BindInput takes nothing returns nothing
    set WOS_STATS_KeyTrigger = CreateTrigger()
    set WOS_STATS_ToggleTrigger = CreateTrigger()
    call TriggerAddAction(WOS_STATS_KeyTrigger, function WOS_STATS_OnKey)
    call TriggerAddAction(WOS_STATS_ToggleTrigger, function WOS_STATS_OnToggle)
    if WUI_GetStatsButton() != null then
        call BlzTriggerRegisterFrameEvent(WOS_STATS_ToggleTrigger, WUI_GetStatsButton(), FRAMEEVENT_CONTROL_CLICK)
        // Rebindable F2 with its badge on the top Stats button.
        call WUI_RegisterHotkeyEx(WUI_HOTKEY_STATS, WOS_STATS_KeyTrigger, OSKEY_F2, "F2", false, WUI_GetStatsButton(), WUI_GetStatsButton(), true)
    endif
endfunction

private function WOS_STATS_CreateActions takes nothing returns nothing
    call WOS_STATS_CreateCloseTooltip()
    set WOS_STATS_DataTrigger = CreateTrigger()
    call TriggerAddAction(WOS_STATS_DataTrigger, function WOS_STATS_OnData)
    set WOS_STATS_ClearButton = WOS_STATS_DataButton("UI\\WOS\\glyph-clear.blp", "F3", 4720)
    set WOS_STATS_LoadButton = WOS_STATS_DataButton("UI\\WOS\\glyph-load.blp", "F4", 4721)
    call WOS_STATS_CreateSimpleTooltip(WOS_STATS_ClearButton, "|cffffffffClear my numbers|r", 0.080, 0.016, 5493)
    call WOS_STATS_CreateSimpleTooltip(WOS_STATS_LoadButton, "|cffffffffLoad full-game numbers|r", 0.095, 0.016, 5494)
    // Rebindable F3 / F4 (click the badge, press a new key).
    set WOS_STATS_DataKeys = CreateTrigger()
    call TriggerAddAction(WOS_STATS_DataKeys, function WOS_STATS_OnData)
    call BlzFrameSetVisible(WOS_STATS_OpacityButton, false)
    call WOS_STATS_CreateSimpleTooltip(WOS_STATS_ExpandButton, "|cffffffffExpand / minimize details|r", 0.095, 0.016, 5492)
    // 13.12 UI Modern: Overview / Damage tabs in the header.
    set WOS_STATS_TabTrigger = CreateTrigger()
    call TriggerAddAction(WOS_STATS_TabTrigger, function WOS_STATS_OnTab)
    call WOS_STATS_Tab(0, "Overview", 4722)
    call WOS_STATS_Tab(1, "Damage", 4723)
    // 13.12 UI Modern: rebindable L (was the compact damage panel's key) opens F2 on
    // Damage. Its badge stays hidden: the Damage tab caption names the key.
    static if LIBRARY_DamageStats then
        static if DAMAGE_STATS_ENABLED then
            call WUI_RegisterHotkeyEx(WUI_HOTKEY_DAMAGE, WOS_STATS_KeyTrigger, OSKEY_L, "L", false, WOS_STATS_TabButton[1], WOS_STATS_Main, false)
            call WUI_SetHotkeyBadgeShown(WUI_HOTKEY_DAMAGE, false)
        endif
    endif
    call WOS_STATS_CreateSimpleTooltip(WOS_STATS_TabButton[1], "|cffffffffDamage details|r|n|cff8d96a3Damage dealt / taken by every player|r", 0.130, 0.030, 5495)

endfunction

private function WOS_STATS_BindWindow takes nothing returns nothing
    local integer pid = 0

    set WOS_STATS_CloseTrigger = CreateTrigger()
    set WOS_STATS_OpacityTrigger = CreateTrigger()
    set WOS_STATS_ExpandTrigger = CreateTrigger()
    loop
        exitwhen pid >= WOS_STATS_VIEWER_COUNT
        // Checkpoint 22: opaque from the start (the opacity toggle is gone).
        set WOS_STATS_IsOpaque[pid] = true
        set pid = pid + 1
    endloop
    call BlzTriggerRegisterFrameEvent(WOS_STATS_CloseTrigger, WOS_STATS_CloseButton, FRAMEEVENT_CONTROL_CLICK)
    call BlzTriggerRegisterFrameEvent(WOS_STATS_OpacityTrigger, WOS_STATS_OpacityButton, FRAMEEVENT_CONTROL_CLICK)
    call BlzTriggerRegisterFrameEvent(WOS_STATS_ExpandTrigger, WOS_STATS_ExpandButton, FRAMEEVENT_CONTROL_CLICK)
    call TriggerAddAction(WOS_STATS_CloseTrigger, function WOS_STATS_OnClose)
    call TriggerAddAction(WOS_STATS_OpacityTrigger, function WOS_STATS_OnOpacity)
    call TriggerAddAction(WOS_STATS_ExpandTrigger, function WOS_STATS_OnExpand)

endfunction

// Finite shared timer: a fresh budget for input, shell, headers, data keys and each row.
// Runtime key/click paths never create frames, triggers or timers.
private function WOS_STATS_BuildNextRow takes nothing returns nothing
    local integer pid = 0
    // One allocation slice per callback. Wait for the HUD before binding keys.
    if WOS_STATS_BuildRow < 0 then
        call TimerStart(GetExpiredTimer(), 0.0625, false, function WOS_STATS_BuildNextRow)
    else
        call TimerStart(GetExpiredTimer(), 0.09375, false, function WOS_STATS_BuildNextRow)
    endif
    if not WUI_OwnersDone() then
        return
    endif
    if WOS_STATS_BuildRow == -6 then
        call WOS_STATS_BindInput()
    elseif WOS_STATS_BuildRow == -5 then
        call WOS_STATS_CreateShell()
    elseif WOS_STATS_BuildRow == -4 then
        call WOS_STATS_CreateHeaders()
    elseif WOS_STATS_BuildRow == -3 then
        call WOS_STATS_CreateActions()
    elseif WOS_STATS_BuildRow == -2 then
        call WUI_RegisterHotkeyEx(WUI_HOTKEY_CLEAR, WOS_STATS_DataKeys, OSKEY_F3, "F3", false, WOS_STATS_ClearButton, WOS_STATS_ClearButton, true)
    elseif WOS_STATS_BuildRow == -1 then
        call WUI_RegisterHotkeyEx(WUI_HOTKEY_LOAD, WOS_STATS_DataKeys, OSKEY_F4, "F4", false, WOS_STATS_LoadButton, WOS_STATS_LoadButton, true)
    elseif WOS_STATS_BuildRow < WOS_STATS_PLAYER_COUNT * 2 then
        if ModuloInteger(WOS_STATS_BuildRow, 2) == 0 then
            call WOS_STATS_CreateRow(WOS_STATS_BuildRow / 2)
        else
            call WOS_STATS_CreateRowItems((WOS_STATS_BuildRow - 1) / 2)
        endif
    else
        call WOS_STATS_BindWindow()
        set WOS_STATS_Ready = true
        call PauseTimer(GetExpiredTimer())
        call DestroyTimer(GetExpiredTimer())
        call WUI_StartupEnd()
        static if LIBRARY_DamageStats then
            call DamageStatsAttach(WOS_STATS_Main)
        endif
        loop
            exitwhen pid >= WOS_STATS_VIEWER_COUNT
            if WOS_STATS_PendingOpen[pid] then
                set WOS_STATS_PendingOpen[pid] = false
                call WOS_STATS_SetOpen(Player(pid), true)
            endif
            set pid = pid + 1
        endloop
    endif
    set WOS_STATS_BuildRow = WOS_STATS_BuildRow + 1
endfunction

private function WOS_STATS_CreateUI takes nothing returns nothing
    set WOS_STATS_BuildRow = -6
    set WOS_STATS_UpdateTimer = CreateTimer()
    call WUI_StartupBegin()
    call TimerStart(CreateTimer(), 0.0625, false, function WOS_STATS_BuildNextRow)
endfunction

private function WOS_STATS_Init takes nothing returns nothing
    call WUI_OnReady(function WOS_STATS_CreateUI)
endfunction

endlibrary
