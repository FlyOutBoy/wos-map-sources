library WOSSettingsMenu initializer WSM_Init requires WOSUI, AAINIT, heroicon, HeroUnitPanelStats, MultiSelectUI

// "Settings" button of the top-right row opens one game-styled window
// (exclusive window kind 4: opening the shop, F2, music, guide, Game Info or
// TEST COMMANDS closes it, Esc closes it, the X in the top-right corner too):
//   left   - hotkeys as list rows in two columns (abilities + items | game keys);
//            click a row and press the new key;
//   right  - camera distance (slider MinCam..MaxCam or a typed value + Enter) and
//            the interface switches of the WOS App settings page (ON/OFF pills);
//   status - hotkey/save notices of the system (WUI_Notice) instead of the chat;
//   footer - Save / Reset Keys (the SaveLoad buttons, docked here).
// Open state = WUI_SettingsOpen[pid] (synced, owned by WOSUI). Every change goes
// through the synced owners; this library only paints the local player's window.
globals
    // 05.12 v4: ability / item rows removed -> two columns, narrower window.
    private constant real WSM_W = 0.520
    private constant real WSM_H = 0.380
    private constant real WSM_X = 0.400
    private constant real WSM_Y = 0.318
    private constant integer WSM_ROWS = 13
    private constant real WSM_ROW_W = 0.180
    private constant real WSM_ROW_H = 0.016
    private constant real WSM_LINE_TOP = 0.132
    private constant real WSM_LINE = 0.017
    private constant real WSM_COL_B = -0.148
    private constant integer WSM_TOGGLES = 13
    // Right column: left edge, centre and width (window-centre coordinates).
    private constant real WSM_RIGHT_L = -0.025
    private constant real WSM_RIGHT_C = 0.110
    private constant real WSM_RIGHT_W = 0.270
    // Status line: back to the idle hint after this many 0.10 s ticks.
    private constant integer WSM_NOTICE_TICKS = 70
    private constant integer WSM_ROW_ALPHA = 206
    private constant string WSM_GOLD = "|cffd5b876"
    private constant string WSM_TITLE = "|cffffd36b"
    private constant string WSM_MUTED = "|cff9aa0a8"
    private constant string WSM_KEY = "|cfff4f8fc"
    private constant string WSM_WAIT = "|cff7ee870"
    private constant string WSM_FONT = "Fonts\\FRIZQT__.TTF"

    private boolean WSM_Built = false
    private boolean WSM_Docked = false
    private framehandle WSM_Panel = null
    private framehandle WSM_TopButton = null
    private framehandle WSM_CloseButton = null
    private framehandle WSM_CamSlider = null
    private framehandle WSM_CamEdit = null
    private framehandle WSM_StatusText = null
    private framehandle array WSM_Row
    private framehandle array WSM_RowBack
    private framehandle array WSM_RowIcon
    private framehandle array WSM_RowKey
    private framehandle array WSM_Toggle
    private framehandle array WSM_TogglePill
    private framehandle array WSM_ModeButton
    private trigger WSM_Click = null

    // Row data: kind 0 = WOSUI hotkey channel, 1 = skill/item slot.
    private string array WSM_Name
    private string array WSM_Glyph
    private string array WSM_Desc
    private integer array WSM_Kind
    private integer array WSM_Id

    // Local paint state.
    private boolean WSM_LocalOpen = false
    private string array WSM_LocalKey
    private string array WSM_LocalIcon
    private integer array WSM_LocalSel
    private integer array WSM_LocalToggle
    private integer WSM_LocalMode = -1
    private real WSM_LocalCamera = -1.0
    private integer WSM_LocalSerial = -1
    private integer WSM_LocalNoticeAge = 0
endglobals

// ---------------------------------------------------------------- data

private function WSM_Entry takes integer i, string name, string glyph, integer kind, integer id, string desc returns nothing
    set WSM_Name[i] = name
    set WSM_Glyph[i] = glyph
    set WSM_Kind[i] = kind
    set WSM_Id[i] = id
    set WSM_Desc[i] = desc
endfunction

private function WSM_InitData takes nothing returns nothing
    local integer i = 0
    call WSM_Entry(0, "Shop", "UI\\WOS\\toolbar-shop.blp", 0, WUI_HOTKEY_SHOP, "Opens and closes the shop window.")
    call WSM_Entry(1, "Map pings", "UI\\WOS\\toolbar-ping.blp", 0, WUI_HOTKEY_PING, "Opens the ping wheel: mark the map for your allies.")
    call WSM_Entry(2, "Emotes", "UI\\WOS\\toolbar-emotes.blp", 0, WUI_HOTKEY_EMOTE, "Opens the emote menu.")
    call WSM_Entry(3, "Stats board", "UI\\WOS\\glyph-stats.blp", 0, WUI_HOTKEY_STATS, "Shows or hides the match statistics board (F2).")
    call WSM_Entry(4, "Stats: clear", "UI\\WOS\\glyph-clear.blp", 0, WUI_HOTKEY_CLEAR, "Stats board: the Clear action.")
    call WSM_Entry(5, "Stats: load", "UI\\WOS\\glyph-load.blp", 0, WUI_HOTKEY_LOAD, "Stats board: the Load action.")
    call WSM_Entry(6, "Damage stats", "UI\\WOS\\glyph-history.blp", 0, WUI_HOTKEY_DAMAGE, "Opens Match Stats (F2) on the Damage tab.")
    call WSM_Entry(7, "Group focus", "UI\\WOS\\glyph-ui.blp", 0, WUI_HOTKEY_GROUP, "Several units selected: next unit of the group panel, then the whole group again.")
    // 05.12 v5: Settings-only keys (no badge on the HUD).
    call WSM_Entry(8, "Select group", "UI\\WOS\\glyph-ui.blp", 0, WUI_HOTKEY_SELECTALL, "Selects the whole group of the group panel at once (hero active).")
    call WSM_Entry(9, "Group move", "UI\\WOS\\glyph-link.blp", 0, WUI_HOTKEY_MOVEMODE, "Switches the group move mode: orders to the focused unit go to the whole group, or only to that unit.")
    call WSM_Entry(10, "Camera follow", "UI\\WOS\\glyph-camera.blp", 0, WUI_HOTKEY_CAMFOLLOW, "Camera follows your selected unit on / off.")
    call WSM_Entry(11, "Pause view", "UI\\WOS\\glyph-pause-stock-off.blp", 0, WUI_HOTKEY_PAUSEVIEW, "Stock pause view on / off: black ability cells while your hero is paused.")
    call WSM_Entry(12, "Career", "UI\\WOS\\glyph-stats.blp", 0, WUI_HOTKEY_CAREER, "Opens and closes your career stats.")
    // 05.12 v4: no ability / item slot rows (not configurable in game).
endfunction

// Row i -> column centre x and line (0 = first line under the column header).
private function WSM_RowX takes integer i returns real
    return WSM_COL_B
endfunction

private function WSM_RowLine takes integer i returns integer
    return i + 1
endfunction

private function WSM_LineY takes integer line returns real
    return WSM_LINE_TOP - I2R(line) * WSM_LINE
endfunction

// ---------------------------------------------------------------- frame helpers (synced creation)

private function WSM_Text takes string name, framehandle parent, real x, real y, real w, real h, real size, boolean left returns framehandle
    local framehandle text = BlzCreateFrameByType("TEXT", name, parent, "", 0)
    call WUI_Pin(text, parent, x, y, w, h)
    call BlzFrameSetFont(text, WSM_FONT, size, 0)
    if left then
        call BlzFrameSetTextAlignment(text, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_LEFT)
    else
        call BlzFrameSetTextAlignment(text, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
    endif
    call BlzFrameSetEnable(text, false)
    return text
endfunction

private function WSM_Line takes string name, real x, real y, real w, real h, boolean vertical, integer alpha returns nothing
    local framehandle line = BlzCreateFrameByType("BACKDROP", name, WSM_Panel, "", 0)
    call WUI_Pin(line, WSM_Panel, x, y, w, h)
    if vertical then
        call WUI_ThemeTexture(line, "UI\\WOS\\divider-v.blp", 0, true)
    else
        call WUI_ThemeTexture(line, "UI\\WOS\\divider-h.blp", 0, true)
    endif
    call BlzFrameSetAlpha(line, alpha)
    call BlzFrameSetEnable(line, false)
    set line = null
endfunction

private function WSM_Stripe takes integer row returns string
    if ModuloInteger(row, 2) == 0 then
        return "UI\\WOS\\row-a.blp"
    endif
    return "UI\\WOS\\row-b.blp"
endfunction

private function WSM_Header takes string caption, real left, real y, real width returns nothing
    local framehandle band = BlzCreateFrameByType("BACKDROP", "WOSSettingsSection", WSM_Panel, "", 0)
    local framehandle text
    call WUI_Pin(band, WSM_Panel, left + width * 0.50, y, width, 0.016)
    call WUI_ThemeTexture(band, "UI\\WOS\\row-self.blp", 0, true)
    call BlzFrameSetEnable(band, false)
    set text = WSM_Text("WOSSettingsHeader", band, 0.003, 0.0, width - 0.006, 0.014, 0.0080, true)
    call WUI_ThemeText(text, WSM_GOLD + caption + "|r")
    set text = null
    set band = null
endfunction

// Styled tooltip: gold title + wrapped description above the owner, drawn over
// the window (the stock WOSUI tooltips sit at level 60, under this window).
private function WSM_Tip takes framehandle owner, string title, string body, real width, real height returns nothing
    local framehandle box = WUI_TooltipBox(WUI_GetRoot(), width, height)
    local framehandle head = BlzCreateFrameByType("TEXT", "WOSSettingsTipTitle", box, "", 0)
    local framehandle text = BlzCreateFrameByType("TEXT", "WOSSettingsTipText", box, "", 0)
    call BlzFrameSetPoint(box, FRAMEPOINT_BOTTOM, owner, FRAMEPOINT_TOP, 0.0, 0.004)
    call BlzFrameSetPoint(head, FRAMEPOINT_TOPLEFT, box, FRAMEPOINT_TOPLEFT, 0.008, -0.006)
    call BlzFrameSetSize(head, width - 0.016, 0.012)
    call BlzFrameSetFont(head, WSM_FONT, 0.0088, 0)
    call BlzFrameSetTextAlignment(head, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_LEFT)
    call WUI_ThemeText(head, WSM_TITLE + title + "|r")
    call BlzFrameSetEnable(head, false)
    call BlzFrameSetPoint(text, FRAMEPOINT_TOPLEFT, box, FRAMEPOINT_TOPLEFT, 0.008, -0.020)
    call BlzFrameSetSize(text, width - 0.016, height - 0.026)
    call BlzFrameSetFont(text, WSM_FONT, 0.0074, 0)
    call BlzFrameSetTextAlignment(text, TEXT_JUSTIFY_TOP, TEXT_JUSTIFY_LEFT)
    call WUI_ThemeText(text, WUI_TEXT + body + "|r")
    call BlzFrameSetEnable(text, false)
    call BlzFrameSetLevel(box, 240)
    call BlzFrameSetTooltip(owner, box)
    call BlzFrameSetVisible(box, false)
    set box = null
    set head = null
    set text = null
endfunction

// ---------------------------------------------------------------- local painting

private function WSM_Capturing takes integer pid, integer i returns boolean
    if WSM_Kind[i] == 0 then
        return WUI_HotkeyCapturing(pid, WSM_Id[i])
    endif
    return WUI_SlotCapturing(pid, WSM_Id[i])
endfunction

private function WSM_KeyLabel takes integer pid, integer i returns string
    local string key
    if WSM_Capturing(pid, i) then
        return WSM_WAIT + "?|r"
    endif
    if WSM_Kind[i] == 0 then
        set key = WUI_HotkeyNameOf(pid, WSM_Id[i])
    else
        set key = WUI_SlotShownKey(pid, WSM_Id[i])
    endif
    if key == null or key == "" then
        set key = "-"
    endif
    return WSM_KEY + key + "|r"
endfunction

// 05.12 v5 order: column 1 = 0..5 (display), column 2 = 6..10 (behaviour).
private function WSM_ToggleOn takes integer pid, integer i returns boolean
    if i == 0 then
        return not WUI_MinimapHiddenOf[pid]
    elseif i == 1 then
        return not WUI_InfoHiddenOf[pid]
    elseif i == 2 then
        return not WUI_HeroGuideHiddenOf[pid]
    elseif i == 3 then
        return not WUI_MiniDotsOf[pid]
    elseif i == 4 then
        return UNITSTAT_CamFollowOf(pid)
    elseif i == 5 then
        return WUI_StockPauseOf[pid]
    elseif i == 6 then
        return UNITSTAT_VoiceOnOf(pid)
    elseif i == 7 then
        return WUI_AutoSelectHero[pid]
    elseif i == 8 then
        return ShopFastBuy[pid]
    elseif i == 9 then
        return ShopFastSell[pid]
    elseif i == 11 then
        // 10.12: "No animations" (replaces "-anim"), synced per player, saved ("T" record).
        return WUI_NoAnimOf[pid]
    elseif i == 12 then
        // 10.12: round transition, ON by default.
        return not WUI_RoundWipeOffOf[pid]
    endif
    return MultiSelect_TogetherOf(pid)
endfunction

// Local: row icon = the item in that inventory slot when there is one.
private function WSM_RowIconPath takes integer pid, integer i returns string
    local item it
    local string path = WSM_Glyph[i]
    if WSM_Kind[i] == 1 and WSM_Id[i] >= 7 and Hero[pid] != null then
        set it = UnitItemInSlot(Hero[pid], WSM_Id[i] - 7)
        if it != null then
            set path = BlzGetItemIconPath(it)
        endif
        set it = null
    endif
    return path
endfunction

private function WSM_IdleHint takes nothing returns string
    return WSM_MUTED + "Select a row and press a key. Alt and Shift work with shortcuts. Esc cancels.|r"
endfunction

// Local, only while the window is open; every write is cached.
private function WSM_Refresh takes nothing returns nothing
    local integer pid = GetPlayerId(GetLocalPlayer())
    local integer i = 0
    local integer state
    local string s
    loop
        exitwhen i >= WSM_ROWS
        set s = WSM_KeyLabel(pid, i)
        if s != WSM_LocalKey[i] then
            set WSM_LocalKey[i] = s
            call WUI_ThemeText(WSM_RowKey[i], s)
        endif
        set state = IntegerTertiaryOp(WSM_Capturing(pid, i), 1, 0)
        if state != WSM_LocalSel[i] then
            set WSM_LocalSel[i] = state
            if state == 1 then
                call WUI_ThemeTexture(WSM_RowBack[i], WUI_FILL_SELECTED, 0, true)
                call BlzFrameSetAlpha(WSM_RowBack[i], 230)
            else
                call WUI_ThemeTexture(WSM_RowBack[i], WSM_Stripe(i), 0, true)
                call BlzFrameSetAlpha(WSM_RowBack[i], WSM_ROW_ALPHA)
            endif
        endif
        set s = WSM_RowIconPath(pid, i)
        if s != WSM_LocalIcon[i] then
            set WSM_LocalIcon[i] = s
            call WUI_ThemeTexture(WSM_RowIcon[i], s, 0, true)
        endif
        set i = i + 1
    endloop
    set i = 0
    loop
        exitwhen i >= WSM_TOGGLES
        set state = IntegerTertiaryOp(WSM_ToggleOn(pid, i), 1, 0)
        if state != WSM_LocalToggle[i] then
            set WSM_LocalToggle[i] = state
            if state == 1 then
                call WUI_ThemeTexture(WSM_TogglePill[i], "UI\\WOS\\toggle-on.blp", 0, true)
            else
                call WUI_ThemeTexture(WSM_TogglePill[i], "UI\\WOS\\toggle-off.blp", 0, true)
            endif
        endif
        set i = i + 1
    endloop
    if WUI_HudModeOf[pid] != WSM_LocalMode then
        set WSM_LocalMode = WUI_HudModeOf[pid]
        set i = 0
        loop
            exitwhen i >= 3
            if WSM_LocalMode == i + 1 then
                call WUI_SetButtonFill(WSM_ModeButton[i], "UI\\WOS\\tab-active.blp")
            else
                call WUI_SetButtonFill(WSM_ModeButton[i], "UI\\WOS\\tab-idle.blp")
            endif
            set i = i + 1
        endloop
    endif
    if CameraSetup[pid] != WSM_LocalCamera then
        set WSM_LocalCamera = CameraSetup[pid]
        call BlzFrameSetValue(WSM_CamSlider, CameraSetup[pid])
        call BlzFrameSetText(WSM_CamEdit, I2S(R2I(CameraSetup[pid] + 0.5)))
    endif
    // Status line: newest system notice, then back to the idle hint.
    if WUI_NoticeSerial[pid] != WSM_LocalSerial then
        set WSM_LocalSerial = WUI_NoticeSerial[pid]
        set WSM_LocalNoticeAge = 0
        call WUI_ThemeText(WSM_StatusText, WUI_NoticeText[pid])
    elseif WSM_LocalNoticeAge < WSM_NOTICE_TICKS then
        set WSM_LocalNoticeAge = WSM_LocalNoticeAge + 1
        if WSM_LocalNoticeAge == WSM_NOTICE_TICKS then
            call WUI_ThemeText(WSM_StatusText, WSM_IdleHint())
        endif
    endif
    set s = null
endfunction

// Local: show/hide the window of the local player (follows WUI_SettingsOpen).
private function WSM_ShowLocal takes boolean opened returns nothing
    local integer i = 0
    set WSM_LocalOpen = opened
    call WUI_AnimSetVisible(WSM_Panel, opened)
    call WUI_SetButtonSelected(WSM_TopButton, opened)
    if opened then
        // Force a full repaint on every open.
        loop
            exitwhen i >= WSM_ROWS
            set WSM_LocalKey[i] = ""
            set WSM_LocalIcon[i] = ""
            set WSM_LocalSel[i] = -1
            set i = i + 1
        endloop
        set i = 0
        loop
            exitwhen i >= WSM_TOGGLES
            set WSM_LocalToggle[i] = -1
            set i = i + 1
        endloop
        set WSM_LocalMode = -1
        set WSM_LocalCamera = -1.0
        set WSM_LocalSerial = WUI_NoticeSerial[GetPlayerId(GetLocalPlayer())]
        set WSM_LocalNoticeAge = WSM_NOTICE_TICKS
        call WUI_ThemeText(WSM_StatusText, WSM_IdleHint())
        call WSM_Refresh()
    else
        call BlzFrameSetFocus(WSM_CamEdit, false)
    endif
endfunction

// ---------------------------------------------------------------- synced timer

private function WSM_Dock takes nothing returns nothing
    if ss_SaveButton == null or ss_ResetButton == null then
        return
    endif
    call BlzFrameSetParent(ss_SaveButton, WSM_Panel)
    call WUI_Pin(ss_SaveButton, WSM_Panel, 0.195, -0.154, SAVE_FOOTER_W, SAVE_FOOTER_H)
    call WUI_SetButtonFill(ss_SaveButton, "UI\\WOS\\fill-primary.blp")
    call WUI_SetButtonCaption(ss_SaveButton, "|cff10161eSave|r")
    call BlzFrameSetVisible(ss_SaveButton, true)
    call BlzFrameSetParent(ss_ResetButton, WSM_Panel)
    call WUI_Pin(ss_ResetButton, WSM_Panel, -0.193, -0.154, SAVE_FOOTER_W, SAVE_FOOTER_H)
    call BlzFrameSetVisible(ss_ResetButton, true)
    // Tooltips over the window (the SaveLoad ones render under it).
    call WSM_Tip(ss_SaveButton, "SAVE SETTINGS", "Keeps every hotkey of this window, camera distance and the interface switches in your profile. The WOS App reads the same file.", 0.200, 0.062)
    call WSM_Tip(ss_ResetButton, "RESET KEYS", "Every map hotkey back to its default. Press Save afterwards to keep the defaults.", 0.190, 0.052)
    set WSM_Docked = true
endfunction

private function WSM_Tick takes nothing returns nothing
    local boolean opened
    if not WSM_Built then
        return
    endif
    // SaveLoad builds Save/Reset at 1 s: dock them once, on every client.
    if not WSM_Docked then
        call WSM_Dock()
    endif
    set opened = WUI_SettingsOpen[GetPlayerId(GetLocalPlayer())]
    if opened != WSM_LocalOpen then
        call WSM_ShowLocal(opened)
    endif
    if opened then
        call WSM_Refresh()
    endif
endfunction

// ---------------------------------------------------------------- input (synced)

private function WSM_SetOpen takes player p, boolean opened returns nothing
    if opened then
        // Exclusive window 4: closes the shop, F2, music and guide first.
        call WUI_EnterExclusiveWindow(4, p)
        set WUI_SettingsOpen[GetPlayerId(p)] = true
    else
        call WUI_CloseSettingsFor(p)
    endif
    if GetLocalPlayer() == p then
        call WSM_ShowLocal(opened)
    endif
endfunction

private function WSM_ToggleClick takes player p, integer i returns nothing
    local integer pid = GetPlayerId(p)
    local boolean on = not WSM_ToggleOn(pid, i)
    if i == 11 then
        // Synced flag; WUI_Motion of the owner's client follows it.
        call WUI_ApplyMotionPrefs(pid, on, WUI_RoundWipeOffOf[pid])
        return
    elseif i == 12 then
        call WUI_ApplyMotionPrefs(pid, WUI_NoAnimOf[pid], not on)
        return
    endif
    if i == 2 then
        // Same as the Common Info header toggle: collapses at once.
        call WUI_SetCommonInfoHidden(pid, not on)
    elseif i <= 3 then
        // 0, 1: "shown" switches map to "hidden" flags; 3: portraits = not dots.
        call WUI_SetPanelPref(pid, i, not on)
        call WUI_RecenterHud()
    elseif i == 4 then
        call UNITSTAT_SetCamFollowFor(pid, on)
    elseif i == 5 then
        call WUI_SetPanelPref(pid, 4, on)
    elseif i == 6 then
        call UNITSTAT_SetVoiceFor(pid, on)
    elseif i == 7 then
        call UNITSTAT_SetAutoSelectFor(pid, on)
    elseif i == 10 then
        call MultiSelect_SetTogether(pid, on)
    elseif i == 8 then
        if CondArena == 0 or TestMode then
            set ShopFastBuy[pid] = on
            if GetLocalPlayer() == p and FRAME_FastBuyIcon != null then
                if on then
                    call WUI_ThemeTexture(FRAME_FastBuyIcon, "UI\\WOS\\toggle-on.blp", 0, true)
                else
                    call WUI_ThemeTexture(FRAME_FastBuyIcon, "UI\\WOS\\toggle-off.blp", 0, true)
                endif
            endif
        else
            call WUI_Notice(p, 3.00, WSM_GOLD + "Fast Buy can be switched between rounds.|r")
        endif
    else
        set ShopFastSell[pid] = on
        if GetLocalPlayer() == p and FRAME_FastSellIcon != null then
            if on then
                call WUI_ThemeTexture(FRAME_FastSellIcon, "UI\\WOS\\toggle-on.blp", 0, true)
            else
                call WUI_ThemeTexture(FRAME_FastSellIcon, "UI\\WOS\\toggle-off.blp", 0, true)
            endif
        endif
    endif
endfunction

private function WSM_OnClick takes nothing returns nothing
    local player p = GetTriggerPlayer()
    local integer pid = GetPlayerId(p)
    local framehandle f = BlzGetTriggerFrame()
    local integer i = 0
    if pid >= 0 and pid < 16 then
        if f == WSM_TopButton then
            call WSM_SetOpen(p, not WUI_SettingsOpen[pid])
        elseif f == WSM_CloseButton then
            call WSM_SetOpen(p, false)
        elseif WUI_SettingsOpen[pid] then
            loop
                exitwhen i >= WSM_ROWS
                if f == WSM_Row[i] then
                    if WSM_Kind[i] == 0 then
                        call WUI_BeginHotkeyCapture(p, WSM_Id[i])
                    else
                        call WUI_BeginSlotCapture(p, WSM_Id[i])
                    endif
                    exitwhen true
                endif
                set i = i + 1
            endloop
            set i = 0
            loop
                exitwhen i >= WSM_TOGGLES
                if f == WSM_Toggle[i] then
                    call WSM_ToggleClick(p, i)
                    exitwhen true
                endif
                set i = i + 1
            endloop
            set i = 0
            loop
                exitwhen i >= 3
                if f == WSM_ModeButton[i] then
                    call UNITSTAT_SetHudModeFor(pid, i + 1)
                    exitwhen true
                endif
                set i = i + 1
            endloop
        endif
    endif
    set p = null
    set f = null
    // Full focus reset: a clicked BUTTON keeps the keyboard focus otherwise and
    // the next key press never reaches the hotkey capture.
    call WUI_ResetClickedButtonFocus()
endfunction

// Camera slider dragged or a value typed + Enter.
private function WSM_OnCamera takes nothing returns nothing
    local player p = GetTriggerPlayer()
    local integer pid = GetPlayerId(p)
    local real value
    if pid < 0 or pid >= 16 then
        set p = null
        return
    endif
    if BlzGetTriggerFrameEvent() == FRAMEEVENT_EDITBOX_ENTER and WUI_SettingsOpen[pid] then
        set value = I2R(S2I(BlzGetTriggerFrameText()))
        if value > 0.0 then
            call WOS_SetCameraFor(pid, value)
            call WUI_Notice(p, 2.00, WSM_GOLD + "Camera distance: " + I2S(R2I(CameraSetup[pid] + 0.5)) + "|r")
        endif
        if GetLocalPlayer() == p then
            set WSM_LocalCamera = -1.0
            call BlzFrameSetFocus(WSM_CamEdit, false)
        endif
    elseif WUI_SettingsOpen[pid] then
        set value = BlzGetTriggerFrameValue()
        // A code-set echo (build, open, refresh) carries the value the player
        // already has, clamped to the slider range: ignore it. Closed = no input.
        if RAbsBJ(value - RMaxBJ(MinCam, RMinBJ(MaxCam, CameraSetup[pid]))) >= 1.0 then
            call WOS_SetCameraFor(pid, value)
            if GetLocalPlayer() == p then
                set WSM_LocalCamera = CameraSetup[pid]
                call BlzFrameSetText(WSM_CamEdit, I2S(R2I(CameraSetup[pid] + 0.5)))
            endif
        endif
    endif
    set p = null
endfunction

// ---------------------------------------------------------------- build (synced, WUI_OnReady)

// List row: | icon | name ................ [key] | on a faint fill; the whole
// row is the click target, everything inside is passive.
private function WSM_BuildRow takes integer i returns nothing
    local framehandle part
    set WSM_Row[i] = BlzCreateFrameByType("BUTTON", "WOSSettingsRow", WSM_Panel, "", i)
    call WUI_Pin(WSM_Row[i], WSM_Panel, WSM_RowX(i), WSM_LineY(WSM_RowLine(i)), WSM_ROW_W, WSM_ROW_H)
    set WSM_RowBack[i] = BlzCreateFrameByType("BACKDROP", "WOSSettingsRowBack", WSM_Row[i], "", i)
    call BlzFrameSetAllPoints(WSM_RowBack[i], WSM_Row[i])
    call WUI_ThemeTexture(WSM_RowBack[i], WSM_Stripe(i), 0, true)
    call BlzFrameSetAlpha(WSM_RowBack[i], WSM_ROW_ALPHA)
    call BlzFrameSetEnable(WSM_RowBack[i], false)
    set part = BlzCreateFrameByType("BACKDROP", "WOSSettingsRowLine", WSM_Row[i], "", i)
    call BlzFrameSetPoint(part, FRAMEPOINT_BOTTOMLEFT, WSM_Row[i], FRAMEPOINT_BOTTOMLEFT, 0.0, -0.001)
    call BlzFrameSetPoint(part, FRAMEPOINT_TOPRIGHT, WSM_Row[i], FRAMEPOINT_BOTTOMRIGHT, 0.0, 0.001)
    call WUI_ThemeTexture(part, "UI\\WOS\\divider-h.blp", 0, true)
    call BlzFrameSetAlpha(part, 110)
    call BlzFrameSetEnable(part, false)
    set WSM_RowIcon[i] = BlzCreateFrameByType("BACKDROP", "WOSSettingsRowIcon", WSM_Row[i], "", i)
    call BlzFrameSetPoint(WSM_RowIcon[i], FRAMEPOINT_LEFT, WSM_Row[i], FRAMEPOINT_LEFT, 0.003, 0.0)
    call BlzFrameSetSize(WSM_RowIcon[i], 0.015, 0.015)
    call WUI_ThemeTexture(WSM_RowIcon[i], WSM_Glyph[i], 0, true)
    call BlzFrameSetEnable(WSM_RowIcon[i], false)
    set part = BlzCreateFrameByType("TEXT", "WOSSettingsRowName", WSM_Row[i], "", i)
    call BlzFrameSetPoint(part, FRAMEPOINT_LEFT, WSM_Row[i], FRAMEPOINT_LEFT, 0.023, 0.0)
    call BlzFrameSetSize(part, 0.094, 0.014)
    call BlzFrameSetFont(part, WSM_FONT, 0.0084, 0)
    call BlzFrameSetTextAlignment(part, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_LEFT)
    call WUI_ThemeText(part, WUI_TEXT + WSM_Name[i] + "|r")
    call BlzFrameSetEnable(part, false)
    set part = BlzCreateFrameByType("BACKDROP", "WOSSettingsRowCap", WSM_Row[i], "", i)
    call BlzFrameSetPoint(part, FRAMEPOINT_RIGHT, WSM_Row[i], FRAMEPOINT_RIGHT, -0.003, 0.0)
    call BlzFrameSetSize(part, 0.057, 0.0135)
    call WUI_ThemeTexture(part, WUI_FILL_NORMAL, 0, true)
    call WUI_MinimalEdge(part)
    call BlzFrameSetEnable(part, false)
    set WSM_RowKey[i] = BlzCreateFrameByType("TEXT", "WOSSettingsRowKey", part, "", i)
    call BlzFrameSetAllPoints(WSM_RowKey[i], part)
    call BlzFrameSetFont(WSM_RowKey[i], WSM_FONT, 0.0076, 0)
    call BlzFrameSetTextAlignment(WSM_RowKey[i], TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
    call WUI_ThemeText(WSM_RowKey[i], WSM_KEY + "-|r")
    call BlzFrameSetEnable(WSM_RowKey[i], false)
    call WSM_Tip(WSM_Row[i], WSM_Name[i], WSM_Desc[i] + "|n" + WSM_MUTED + "Click the row, then press a key.|r", 0.200, 0.058)
    call BlzTriggerRegisterFrameEvent(WSM_Click, WSM_Row[i], FRAMEEVENT_CONTROL_CLICK)
    set part = null
endfunction

// Switch row: caption on the left, ON/OFF pill on the right (no check boxes).
private function WSM_BuildToggle takes integer i, string caption, string tipTitle, string tip returns nothing
    local framehandle part
    // 10.12: 7 rows per column (13 switches), step 0.017 so row 7 stays above "Stats columns".
    local integer col = i / 7
    local integer row = i - col * 7
    set WSM_Toggle[i] = BlzCreateFrameByType("BUTTON", "WOSSettingsSwitch", WSM_Panel, "", i)
    call WUI_Pin(WSM_Toggle[i], WSM_Panel, WSM_RIGHT_L + 0.0645 + I2R(col) * 0.141, 0.046 - I2R(row) * 0.017, 0.129, 0.0155)
    set part = BlzCreateFrameByType("BACKDROP", "WOSSettingsSwitchBack", WSM_Toggle[i], "", i)
    call BlzFrameSetAllPoints(part, WSM_Toggle[i])
    call WUI_ThemeTexture(part, WSM_Stripe(row), 0, true)
    call BlzFrameSetAlpha(part, WSM_ROW_ALPHA)
    call BlzFrameSetEnable(part, false)
    set part = BlzCreateFrameByType("TEXT", "WOSSettingsSwitchText", WSM_Toggle[i], "", i)
    call BlzFrameSetPoint(part, FRAMEPOINT_LEFT, WSM_Toggle[i], FRAMEPOINT_LEFT, 0.005, 0.0)
    call BlzFrameSetSize(part, 0.094, 0.014)
    call BlzFrameSetFont(part, WSM_FONT, 0.0084, 0)
    call BlzFrameSetTextAlignment(part, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_LEFT)
    call WUI_ThemeText(part, WUI_TEXT + caption + "|r")
    call BlzFrameSetEnable(part, false)
    set WSM_TogglePill[i] = BlzCreateFrameByType("BACKDROP", "WOSSettingsSwitchPill", WSM_Toggle[i], "", i)
    call BlzFrameSetPoint(WSM_TogglePill[i], FRAMEPOINT_RIGHT, WSM_Toggle[i], FRAMEPOINT_RIGHT, -0.003, 0.0)
    call BlzFrameSetSize(WSM_TogglePill[i], 0.025, 0.012)
    call WUI_ThemeTexture(WSM_TogglePill[i], "UI\\WOS\\toggle-off.blp", 0, true)
    call BlzFrameSetEnable(WSM_TogglePill[i], false)
    call WSM_Tip(WSM_Toggle[i], tipTitle, tip, 0.190, 0.056)
    call BlzTriggerRegisterFrameEvent(WSM_Click, WSM_Toggle[i], FRAMEEVENT_CONTROL_CLICK)
    set part = null
endfunction

private function WSM_Build takes nothing returns nothing
    local framehandle root = WUI_GetRoot()
    local framehandle text
    local trigger camera = CreateTrigger()
    local integer i = 0
    if WSM_Built or root == null then
        set root = null
        set camera = null
        return
    endif
    set WSM_Click = CreateTrigger()
    call TriggerAddAction(WSM_Click, function WSM_OnClick)
    call TriggerAddAction(camera, function WSM_OnCamera)

    // Top-right row button.
    set WSM_TopButton = WUI_TextButton("WOSSettingsMenuButton", root, "Settings", WUI_TOP_ROW_W, 0.015)
    call BlzFrameSetLevel(WSM_TopButton, WUI_TOP_STRIP_LEVEL + 1) // 09.12c: drawers pass under the strip
    call WUI_SetButtonTextScale(WSM_TopButton, WUI_TOP_ROW_TEXT)
    call WUI_SetButtonMinimal(WSM_TopButton)
    // 13.12 UI Modern: icon of the top-right row; 14.12 feedback 5: three bars,
    // slot 6 (Game Info "?" left of it, Hide UI right of it).
    call WUI_TopIconButton(WSM_TopButton, "UI\\WOS\\glyph-menu.blp", 6)
    call WUI_RegisterTopControl(WSM_TopButton)
    call WUI_TooltipBelowLeft(WSM_TopButton, "|cffd5b876SETTINGS|r|nEvery map hotkey, camera distance and the interface switches in one window.")
    call BlzTriggerRegisterFrameEvent(WSM_Click, WSM_TopButton, FRAMEEVENT_CONTROL_CLICK)

    // Window: opaque fill + ornate rails (same chrome as the F2 window).
    set WSM_Panel = BlzCreateFrameByType("BACKDROP", "WOSSettingsMenu", root, "", 0)
    call WUI_ThemeTexture(WSM_Panel, WUI_PANEL_TEXTURE, 0, true)
    call WUI_Place(WSM_Panel, WSM_X, WSM_Y, WSM_W, WSM_H)
    call BlzFrameSetLevel(WSM_Panel, 170)
    set text = WUI_OrnateBorder("WOSSettingsMetal", WSM_Panel, 0.022)
    call WUI_RegisterWindowPart(15, WSM_Panel)
    // Drops in from slightly above while it fades (content is pinned to the panel).
    // 08.12b: drawer from the right screen edge, no fade.
    call WUI_AnimSetMotionEx(WSM_Panel, WSM_X, WSM_Y, 0.60, 0.0, true)
    call WUI_RegisterRangeCover(WSM_Panel)
    set text = BlzCreateFrameByType("BACKDROP", "WOSSettingsTopBand", WSM_Panel, "", 0)
    call WUI_Pin(text, WSM_Panel, 0.0, 0.171, WSM_W - 0.004, 0.034)
    call WUI_ThemeTexture(text, WUI_FILL_NORMAL, 0, true)
    call BlzFrameSetEnable(text, false)
    set text = WSM_Text("WOSSettingsTitle", WSM_Panel, -0.148, 0.171, 0.180, 0.022, 0.0120, true)
    call WUI_ThemeText(text, WUI_TEXT + "SETTINGS|r")
    set text = BlzCreateFrameByType("BACKDROP", "WOSSettingsAccent", WSM_Panel, "", 0)
    call WUI_Pin(text, WSM_Panel, 0.0, 0.153, WSM_W - 0.004, 0.0015)
    call WUI_ThemeTexture(text, "UI\\WOS\\accent-h.blp", 0, true)
    call BlzFrameSetEnable(text, false)
    call WSM_Line("WOSSettingsSplit", -0.043, 0.020, 0.003, 0.230, true, 150)

    // Close X (top-right corner, like F2 and the shop).
    set WSM_CloseButton = BlzCreateFrameByType("BUTTON", "WOSSettingsClose", WSM_Panel, "", 0)
    call WUI_Pin(WSM_CloseButton, WSM_Panel, 0.5 * WSM_W - 0.024, 0.5 * WSM_H - 0.019, 0.020, 0.020)
    set text = BlzCreateFrameByType("BACKDROP", "WOSSettingsCloseFill", WSM_CloseButton, "", 0)
    call BlzFrameSetAllPoints(text, WSM_CloseButton)
    call WUI_ThemeTexture(text, WUI_FILL_NORMAL, 0, true)
    call BlzFrameSetEnable(text, false)
    set text = WUI_GoldFrame("WOSSettingsCloseEdge", WSM_CloseButton, 0.0026, 0.0050)
    set text = BlzCreateFrameByType("BACKDROP", "WOSSettingsCloseIcon", WSM_CloseButton, "", 0)
    call BlzFrameSetPoint(text, FRAMEPOINT_CENTER, WSM_CloseButton, FRAMEPOINT_CENTER, 0.0, 0.0)
    call BlzFrameSetSize(text, 0.012, 0.012)
    call WUI_ThemeTexture(text, "UI\\WOS\\glyph-close.blp", 0, true)
    call BlzFrameSetEnable(text, false)
    call WSM_Tip(WSM_CloseButton, "CLOSE", "Closes the window. Hotkey: Esc.", 0.130, 0.040)
    call BlzTriggerRegisterFrameEvent(WSM_Click, WSM_CloseButton, FRAMEEVENT_CONTROL_CLICK)

    // Hotkey list: map keys only (ability / item keys are the game's own).
    call WSM_Header("HOTKEYS", WSM_COL_B - 0.090, WSM_LineY(0), WSM_ROW_W)
    loop
        exitwhen i >= WSM_ROWS
        call WSM_BuildRow(i)
        set i = i + 1
    endloop
    // 05.12 v5: the "How it works" note moved into the status line hint.

    // Camera.
    call WSM_Header("CAMERA", WSM_RIGHT_L, WSM_LineY(0), WSM_RIGHT_W)
    set WSM_CamSlider = null
    if WUI_HasFrameDefinitions() then
        set WSM_CamSlider = WUI_ThemeCreate("LMPHorizontalSliderTemplate", WSM_Panel, 0, 9301)
    endif
    if WSM_CamSlider == null then
        set WSM_CamSlider = BlzCreateFrameByType("SLIDER", "WOSSettingsCamera", WSM_Panel, "EscMenuSliderTemplate", 0)
    endif
    call WUI_Pin(WSM_CamSlider, WSM_Panel, WSM_RIGHT_L + 0.090, 0.108, 0.180, 0.012)
    call WUI_FrameSetMinMaxValue(WSM_CamSlider, MinCam, MaxCam)
    call BlzFrameSetStepSize(WSM_CamSlider, 1)
    call BlzTriggerRegisterFrameEvent(camera, WSM_CamSlider, FRAMEEVENT_SLIDER_VALUE_CHANGED)
    call WSM_Tip(WSM_CamSlider, "CAMERA DISTANCE", "Drag to zoom the game camera in or out. Applies at once, only for you.", 0.180, 0.050)
    set WSM_CamEdit = null
    if WUI_HasFrameDefinitions() then
        set WSM_CamEdit = WUI_ThemeCreate("WOSEditBox", WSM_Panel, 0, 9302)
    endif
    if WSM_CamEdit == null then
        set WSM_CamEdit = WUI_ThemeCreate("LMPLinkEditTemplate", WSM_Panel, 0, 9302)
    endif
    call WUI_Pin(WSM_CamEdit, WSM_Panel, 0.210, 0.108, 0.064, 0.020)
    call WUI_MinimalEdge(WSM_CamEdit)
    call BlzTriggerRegisterFrameEvent(camera, WSM_CamEdit, FRAMEEVENT_EDITBOX_ENTER)
    call WSM_Tip(WSM_CamEdit, "EXACT VALUE", "Type a distance and press Enter. Values outside " + I2S(R2I(MinCam)) + " - " + I2S(R2I(MaxCam)) + " are clamped.", 0.180, 0.050)
    set text = WSM_Text("WOSSettingsCameraInfo", WSM_Panel, WSM_RIGHT_C, 0.089, WSM_RIGHT_W, 0.012, 0.0068, true)
    call WUI_ThemeText(text, WSM_MUTED + "Range " + I2S(R2I(MinCam)) + " - " + I2S(R2I(MaxCam)) + ".   Type a value and press Enter.|r")

    // Interface switches (same as the WOS App settings page).
    call WSM_Header("INTERFACE", WSM_RIGHT_L, 0.066, WSM_RIGHT_W)
    // 14.12 UI Modern feedback 5: the only switch now (the button under the HUD is gone).
    call WSM_BuildToggle(0, "Show minimap", "MINIMAP", "Shows the minimap block and its controls. Off: hides them.")
    call WSM_BuildToggle(1, "Info panel", "INFO PANEL", "Shows the utility panel next to the minimap. Off: gold moves to the inventory header.")
    call WSM_BuildToggle(2, "Hero panels", "HERO PANELS", "Extra panels some heroes show in the right column (e.g. Kyoraku's Bankai stages). Heroes without one: nothing changes.")
    call WSM_BuildToggle(3, "Hero portraits", "HERO MARKERS", "On: round hero portraits on the minimap. Off: classic colour dots.")
    call WSM_BuildToggle(4, "Camera follow", "CAMERA FOLLOW", "The camera follows your selected unit. Turns off by itself at the end of a round. Hotkey above (default Y).")
    call WSM_BuildToggle(5, "Pause view", "STOCK PAUSE VIEW", "While your hero is paused, every ability slot is a black cell like in stock Warcraft. Hotkey above (default U).")
    call WSM_BuildToggle(6, "Hero voices", "HERO VOICES", "Your hero answers with voice lines when selected and ordered.")
    call WSM_BuildToggle(7, "Auto-select", "AUTO SELECT HERO", "Selects your living hero again every 0.25 s.")
    call WSM_BuildToggle(8, "Fast Buy", "FAST BUY", "Double-click an item in the shop list or tree to buy it. Changes between rounds.")
    call WSM_BuildToggle(9, "Fast Sell", "FAST SELL", "Double-click an item of your inventory to sell it.")
    call WSM_BuildToggle(10, "Group move", "GROUP MOVE", "On: an order to the focused unit of the group panel goes to the whole group. Also the button left of ~ (default key N).")
    call WSM_BuildToggle(11, "No animations", "NO ANIMATIONS", "On: windows, shop and F2 open and close instantly, without slides and fades. Only for you. Kept by Save.")
    call WSM_BuildToggle(12, "Round transition", "ROUND TRANSITION", "On (default): the WOS2 sweep and a short camera flight when a round moves you between base and arena. Off: the camera jumps at once. Kept by Save.")
    set text = WSM_Text("WOSSettingsColumns", WSM_Panel, WSM_RIGHT_L + 0.050, -0.080, 0.100, 0.016, 0.0084, true)
    call WUI_ThemeText(text, WUI_TEXT + "Stats layout|r")
    set i = 0
    loop
        exitwhen i >= 3
        // 15.12: the fourth (portrait) layout was removed; right edge kept in place.
        set WSM_ModeButton[i] = WUI_TextButton("WOSSettingsColumnsButton", WSM_Panel, SubString("I  II III", i * 3, i * 3 + 3), 0.026, 0.017)
        call WUI_Pin(WSM_ModeButton[i], WSM_Panel, 0.166 + I2R(i) * 0.029, -0.080, 0.026, 0.017)
        call WSM_Tip(WSM_ModeButton[i], "STATS COLUMNS", I2S(i + 1) + " column(s) of hero stats in the HUD. The third adds penetration and regeneration.", 0.190, 0.056)
        call BlzTriggerRegisterFrameEvent(WSM_Click, WSM_ModeButton[i], FRAMEEVENT_CONTROL_CLICK)
        set i = i + 1
    endloop
    // 05.12 v5: save note dropped (the Save tooltip says it).

    // Status line: system notices while the window is open.
    set text = BlzCreateFrameByType("BACKDROP", "WOSSettingsStatus", WSM_Panel, "", 0)
    call WUI_Pin(text, WSM_Panel, 0.0, -0.110, WSM_W - 0.040, 0.022)
    call WUI_ThemeTexture(text, WUI_FILL_NORMAL, 0, true)
    call BlzFrameSetAlpha(text, 210)
    call BlzFrameSetEnable(text, false)
    call WUI_MinimalEdge(text)
    set WSM_StatusText = BlzCreateFrameByType("TEXT", "WOSSettingsStatusText", text, "", 0)
    call BlzFrameSetPoint(WSM_StatusText, FRAMEPOINT_LEFT, text, FRAMEPOINT_LEFT, 0.010, 0.0)
    call BlzFrameSetSize(WSM_StatusText, WSM_W - 0.060, 0.022)
    call BlzFrameSetFont(WSM_StatusText, WSM_FONT, 0.0076, 0)
    call BlzFrameSetTextAlignment(WSM_StatusText, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_LEFT)
    call WUI_ThemeText(WSM_StatusText, WSM_IdleHint())
    call BlzFrameSetEnable(WSM_StatusText, false)
    call WSM_Line("WOSSettingsFootLine", 0.0, -0.128, WSM_W - 0.040, 0.003, false, 190)

    // Footer: Save / Reset Keys are docked by WSM_Tick (SaveLoad builds them at 1 s).
    call BlzFrameSetVisible(WSM_Panel, false)
    set WSM_Built = true
    set root = null
    set text = null
    set camera = null
endfunction

private function WSM_Init takes nothing returns nothing
    call WSM_InitData()
    // No frame natives in the initializer: build after the WOSUI bootstrap.
    call WUI_OnReady(function WSM_Build)
    call TimerStart(CreateTimer(), 0.10, true, function WSM_Tick)
endfunction

endlibrary
