library WOSGoldTransfer initializer GT_Init requires heroicon, AAINIT, WOSUI, WOSPlayerLeave, WOSTeamMembership
// Gold to allies (2026-11-12). Toolbar coin left of Vote kick -> window laid out like Vote kick:
// up to 5 allies in two columns (hero icon + name + how much each can still receive), click to
// highlight one or several, +50 / +100 / +500, CANCEL to clear the amount, and SEND.
// One synced packet per send ("WOSGOLD" "amount|target|target..."), every client re-checks and
// clamps each transfer to the allowed maximum.
// Balance: per round a player may SEND at most GT_Limit(round) in total and an ally may RECEIVE at
// most the same amount. Loans are repaid from the next round reward.
globals
    // Rounds 1-10: round x (100 + 5 x round). From round 11: +250 each round.
    private constant integer GT_EARLY_STEP = 100
    private constant integer GT_EARLY_STEP_GROWTH = 5
    private constant integer GT_EARLY_ROUNDS = 10
    private constant integer GT_LATE_STEP = 250
    private constant integer GT_ROWS = 5
    private constant string GT_COIN = "ReplaceableTextures\\WOSGold\\coin-256.blp"
    private constant string GT_SEND_ON = "ReplaceableTextures\\WOSGold\\send-on.blp"
    private constant string GT_SEND_OFF = "ReplaceableTextures\\WOSGold\\send-off.blp"
    private constant string GT_ROW_SELECTED = "ReplaceableTextures\\WOSGold\\row-selected.blp"
    // Synced state.
    private integer array GT_Sent
    private integer array GT_SentRound
    private integer array GT_Recv
    private integer array GT_RecvRound
    private boolean GT_Ready = false
    private real GT_TickAge = 0.00
    // Frames (created on every client) and local presentation state.
    private framehandle GT_Button
    private framehandle GT_Panel
    private framehandle GT_Title
    private framehandle GT_Body
    private framehandle GT_Info
    private framehandle GT_Empty
    private framehandle GT_Close
    private framehandle GT_AmountText
    private framehandle GT_Cancel
    private framehandle GT_Add50
    private framehandle GT_Add100
    private framehandle GT_Add500
    private framehandle GT_Send
    private framehandle GT_SendFill
    private framehandle GT_SendText
    private framehandle array GT_Row
    private framehandle array GT_RowSel
    private framehandle array GT_RowIcon
    private framehandle array GT_RowText
    private framehandle array GT_RowMax
    private integer array GT_RowAlly
    private boolean array GT_Picked
    private boolean GT_View = false
    private integer GT_Amount = 0
    private integer GT_ButtonState = 0
    private integer GT_PanelState = 0
endglobals

function GT_Limit takes integer round returns integer
    local integer earlyRound = IMaxBJ(1, IMinBJ(round, GT_EARLY_ROUNDS))
    return earlyRound * (GT_EARLY_STEP + GT_EARLY_STEP_GROWTH * earlyRound) + GT_LATE_STEP * IMaxBJ(0, round - GT_EARLY_ROUNDS)
endfunction

private function GT_Human takes integer pid returns boolean
    return pid >= 0 and pid < 10 and Leave[pid] == 0 and GetPlayerSlotState(Player(pid)) == PLAYER_SLOT_STATE_PLAYING and GetPlayerController(Player(pid)) == MAP_CONTROL_USER and Hero[pid] != null
endfunction

private function GT_Allies takes integer a, integer b returns boolean
    return a != b and GT_Human(a) and GT_Human(b) and IsInTeam1(a) == IsInTeam1(b)
endfunction

function GT_SendLeft takes integer pid returns integer
    if GT_SentRound[pid] != CurrentRound then
        return GT_Limit(CurrentRound)
    endif
    return IMaxBJ(0, GT_Limit(CurrentRound) - GT_Sent[pid])
endfunction

function GT_RecvLeft takes integer pid returns integer
    if GT_RecvRound[pid] != CurrentRound then
        return GT_Limit(CurrentRound)
    endif
    return IMaxBJ(0, GT_Limit(CurrentRound) - GT_Recv[pid])
endfunction

// The most `sender` may give `recipient` right now (limits and own gold).
function GT_MaxTo takes integer sender, integer recipient returns integer
    if not GT_Allies(sender, recipient) or END1 != 0 then
        return 0
    endif
    return IMaxBJ(0, IMinBJ(IMinBJ(GT_SendLeft(sender), GT_RecvLeft(recipient)), GetPlayerState(Player(sender), PLAYER_STATE_RESOURCE_GOLD)))
endfunction

private function GT_Transfer takes integer sender, integer recipient, integer amount returns nothing
    local integer allowed = GT_MaxTo(sender, recipient)
    if amount > allowed then
        set amount = allowed
    endif
    if amount <= 0 then
        return
    endif
    if GT_SentRound[sender] != CurrentRound then
        set GT_SentRound[sender] = CurrentRound
        set GT_Sent[sender] = 0
    endif
    if GT_RecvRound[recipient] != CurrentRound then
        set GT_RecvRound[recipient] = CurrentRound
        set GT_Recv[recipient] = 0
    endif
    set GT_Sent[sender] = GT_Sent[sender] + amount
    set GT_Recv[recipient] = GT_Recv[recipient] + amount
    call GT_RecordDebt(sender, recipient, amount)
    call SetPlayerState(Player(sender), PLAYER_STATE_RESOURCE_GOLD, GetPlayerState(Player(sender), PLAYER_STATE_RESOURCE_GOLD) - amount)
    call SetPlayerState(Player(recipient), PLAYER_STATE_RESOURCE_GOLD, GetPlayerState(Player(recipient), PLAYER_STATE_RESOURCE_GOLD) + amount)
    if GetLocalPlayer() == Player(sender) then
        call WUI_Feed("|cffffcc00-" + I2S(amount) + " gold|r -> " + GetPlayerName(Player(recipient)), 6.00)
    elseif GetLocalPlayer() == Player(recipient) then
        call WUI_Feed("|cffffcc00+" + I2S(amount) + " gold|r from " + GetPlayerName(Player(sender)), 6.00)
    endif
endfunction

private function GT_Part takes string value, integer part returns string
    local integer i = 0
    local integer start = 0
    local integer n = 0
    loop
        exitwhen i >= StringLength(value)
        if SubString(value, i, i + 1) == "|" then
            if n == part then
                return SubString(value, start, i)
            endif
            set n = n + 1
            set start = i + 1
        endif
        set i = i + 1
    endloop
    if n == part then
        return SubString(value, start, i)
    endif
    return ""
endfunction

private function GT_OnSync takes nothing returns nothing
    local integer pid = GetPlayerId(GetTriggerPlayer())
    local string packet = BlzGetTriggerSyncData()
    local integer amount = S2I(GT_Part(packet, 0))
    local integer part = 1
    local string target = GT_Part(packet, part)
    loop
        exitwhen target == "" or part > GT_ROWS or amount <= 0
        if S2I(target) >= 0 and S2I(target) < 10 then
            call GT_Transfer(pid, S2I(target), amount)
        endif
        set part = part + 1
        set target = GT_Part(packet, part)
    endloop
endfunction

private function GT_State takes boolean shown returns integer
    if shown then
        return 2
    endif
    return 1
endfunction

// Largest amount per selected ally (each ally's receive limit, own send limit and gold split).
private function GT_PerAllyMax takes integer pid returns integer
    local integer i = 0
    local integer picked = 0
    local integer best = 999999
    loop
        exitwhen i >= 10
        if GT_Picked[i] and GT_Allies(pid, i) then
            set picked = picked + 1
            set best = IMinBJ(best, GT_RecvLeft(i))
        endif
        set i = i + 1
    endloop
    if picked == 0 or END1 != 0 then
        return 0
    endif
    return IMaxBJ(0, IMinBJ(best, IMinBJ(GT_SendLeft(pid), GetPlayerState(Player(pid), PLAYER_STATE_RESOURCE_GOLD)) / picked))
endfunction

private function GT_PickedCount takes integer pid returns integer
    local integer i = 0
    local integer picked = 0
    loop
        exitwhen i >= 10
        if GT_Picked[i] and GT_Allies(pid, i) then
            set picked = picked + 1
        endif
        set i = i + 1
    endloop
    return picked
endfunction

// Local presentation only: reads the synced limits, never changes them.
private function GT_Render takes nothing returns nothing
    local integer pid = GetPlayerId(GetLocalPlayer())
    local boolean show = GT_Ready and GT_Human(pid) and END1 == 0 and WUI_TopShown()
    local integer i = 0
    local integer rows = 0
    local integer perMax
    local integer picked
    local boolean canSend
    local integer ally
    if GT_ButtonState != GT_State(show) then
        set GT_ButtonState = GT_State(show)
        call BlzFrameSetVisible(GT_Button, show)
    endif
    if not show then
        set GT_View = false
    endif
    if GT_PanelState != GT_State(GT_View) then
        set GT_PanelState = GT_State(GT_View)
        call BlzFrameSetVisible(GT_Panel, GT_View)
    endif
    if not GT_View then
        return
    endif
    loop
        exitwhen i >= 10
        if not GT_Allies(pid, i) then
            set GT_Picked[i] = false
        elseif rows < GT_ROWS then
            set GT_RowAlly[rows] = i
            set rows = rows + 1
        endif
        set i = i + 1
    endloop
    set i = 0
    loop
        exitwhen i >= GT_ROWS
        if i < rows then
            set ally = GT_RowAlly[i]
            call BlzFrameSetVisible(GT_Row[i], true)
            call BlzFrameSetTexture(GT_RowIcon[i], BlzGetAbilityIcon(GetUnitTypeId(Hero[ally])), 0, true)
            call WUI_SetText(GT_RowText[i], GetPlayerName(Player(ally)))
            call WUI_SetText(GT_RowMax[i], "|cffffcc00Can receive " + I2S(GT_RecvLeft(ally)) + "|r|nDebt " + I2S(GT_DebtTotal(ally)))
            call BlzFrameSetVisible(GT_RowSel[i], GT_Picked[ally])
        else
            set GT_RowAlly[i] = -1
            call BlzFrameSetVisible(GT_Row[i], false)
        endif
        set i = i + 1
    endloop
    call BlzFrameSetVisible(GT_Empty, rows == 0)
    set picked = GT_PickedCount(pid)
    set perMax = GT_PerAllyMax(pid)
    if GT_Amount > perMax then
        set GT_Amount = perMax
    endif
    call WUI_SetText(GT_Body, "Round " + I2S(CurrentRound) + " limit: |cffffcc00" + I2S(GT_Limit(CurrentRound)) + "|r gold sent and received per player.|nRepaid next round. Your debt: |cffffcc00" + I2S(GT_DebtTotal(pid)) + "|r")
    if picked == 0 then
        call WUI_SetText(GT_Info, "You can send |cffffcc00" + I2S(GT_SendLeft(pid)) + "|r   |cffaaa9a3choose an ally|r")
    else
        call WUI_SetText(GT_Info, "You can send |cffffcc00" + I2S(GT_SendLeft(pid)) + "|r   max now |cffffcc00" + I2S(perMax) + "|r x " + I2S(picked) + "   total |cffffcc00" + I2S(GT_Amount * picked) + "|r")
    endif
    if GT_Amount > 0 then
        call WUI_SetText(GT_AmountText, "|cffffcc00" + I2S(GT_Amount) + "|r")
    else
        call WUI_SetText(GT_AmountText, "|cff8a8780" + "0|r")
    endif
    call BlzFrameSetEnable(GT_Add50, perMax > GT_Amount)
    call BlzFrameSetEnable(GT_Add100, perMax > GT_Amount)
    call BlzFrameSetEnable(GT_Add500, perMax > GT_Amount)
    call BlzFrameSetEnable(GT_Cancel, GT_Amount > 0)
    if GT_Amount > 0 then
        call WUI_SetButtonFill(GT_Cancel, WUI_FILL_NORMAL)
        call WUI_SetButtonText(GT_Cancel, "|cffffffffCANCEL|r")
    else
        call WUI_SetButtonFill(GT_Cancel, GT_SEND_OFF)
        call WUI_SetButtonText(GT_Cancel, "|cff9a9a9aCANCEL|r")
    endif
    set canSend = picked > 0 and GT_Amount > 0 and GT_Amount <= perMax
    call BlzFrameSetEnable(GT_Send, canSend)
    if canSend then
        call BlzFrameSetTexture(GT_SendFill, GT_SEND_ON, 0, true)
        call WUI_SetText(GT_SendText, "|cffffffffSEND|r")
    else
        call BlzFrameSetTexture(GT_SendFill, GT_SEND_OFF, 0, true)
        call WUI_SetText(GT_SendText, "|cff9a9a9aSEND|r")
    endif
endfunction

private function GT_Add takes integer amount returns nothing
    // Asking for more than allowed sets the maximum available amount.
    set GT_Amount = IMinBJ(GT_PerAllyMax(GetPlayerId(GetLocalPlayer())), GT_Amount + amount)
endfunction

private function GT_Click takes nothing returns nothing
    local framehandle f = BlzGetTriggerFrame()
    local integer pid = GetPlayerId(GetTriggerPlayer())
    local integer i = 0
    local string packet
    if GetLocalPlayer() == GetTriggerPlayer() then
        if f == GT_Button then
            set GT_View = not GT_View
            set GT_Amount = 0
        elseif f == GT_Close then
            set GT_View = false
        elseif f == GT_Add50 then
            call GT_Add(50)
        elseif f == GT_Add100 then
            call GT_Add(100)
        elseif f == GT_Add500 then
            call GT_Add(500)
        elseif f == GT_Cancel then
            set GT_Amount = 0
        elseif f == GT_Send then
            if GT_Amount > 0 and GT_Amount <= GT_PerAllyMax(pid) then
                set packet = I2S(GT_Amount)
                loop
                    exitwhen i >= 10
                    if GT_Picked[i] and GT_Allies(pid, i) then
                        set packet = packet + "|" + I2S(i)
                    endif
                    set i = i + 1
                endloop
                call BlzSendSyncData("WOSGOLD", packet)
            endif
            set GT_Amount = 0
        else
            loop
                exitwhen i >= GT_ROWS
                if f == GT_Row[i] and GT_RowAlly[i] >= 0 then
                    set GT_Picked[GT_RowAlly[i]] = not GT_Picked[GT_RowAlly[i]]
                endif
                set i = i + 1
            endloop
        endif
        call GT_Render()
    endif
    call WUI_ResetClickedButtonFocus()
    set f = null
endfunction

private function GT_Listener03 takes nothing returns boolean
    set GT_TickAge = GT_TickAge + 0.03
    if GT_TickAge >= 0.24 then
        set GT_TickAge = 0.00
        if GT_Ready then
            call GT_Render()
        endif
    endif
    return false
endfunction

private function GT_Escape takes nothing returns nothing
    if GetLocalPlayer() == GetTriggerPlayer() and GT_View then
        set GT_View = false
        set GT_PanelState = 1
        call BlzFrameSetVisible(GT_Panel, false)
    endif
endfunction

private function GT_AmountButton takes string caption, real x, real width, trigger click returns framehandle
    local framehandle b = WUI_TextButton("WOSGoldAdd", GT_Panel, caption, width, 0.022)
    call WUI_Pin(b, GT_Panel, x, -0.091, width, 0.022)
    call BlzTriggerRegisterFrameEvent(click, b, FRAMEEVENT_CONTROL_CLICK)
    return b
endfunction

private function GT_Build takes nothing returns nothing
    local integer i = 0
    local integer modifier
    local trigger click = CreateTrigger()
    local trigger escapeKey = CreateTrigger()
    local framehandle part
    local framehandle root = WUI_GetTopActionOwner()
    call TriggerAddAction(click, function GT_Click)
    // Toolbar coin (the HUD gold icon), left of Vote kick / Surrender.
    set GT_Button = WUI_TextButton("WOSGoldButton", root, "", 0.026, 0.026)
    call WUI_Place(GT_Button, WOS_REPICK_X - 0.078, WOS_SWAP_Y, 0.026, 0.026)
    set part = BlzCreateFrameByType("BACKDROP", "WOSGoldIcon", GT_Button, "", 0)
    call WUI_Pin(part, GT_Button, 0.00, 0.00, 0.019, 0.019)
    call BlzFrameSetTexture(part, GT_COIN, 0, true)
    call BlzFrameSetEnable(part, false)
    call WUI_Tooltip(GT_Button, "Send gold|nLoans to allies are repaid from the next round reward. Select one or more allies.")
    call BlzTriggerRegisterFrameEvent(click, GT_Button, FRAMEEVENT_CONTROL_CLICK)
    call BlzFrameSetVisible(GT_Button, false)
    // Window (same chassis as Vote kick).
    set GT_Panel = WUI_Window("WOSGoldSend", root, 0, 0)
    call WUI_Place(GT_Panel, 0.400, 0.358, 0.294, 0.230)
    set part = WUI_GoldFrame("WOSGoldSendEdge", GT_Panel, 0.004, 0.009)
    set GT_Title = BlzCreateFrameByType("TEXT", "WOSGoldTitle", GT_Panel, "", 0)
    call WUI_Pin(GT_Title, GT_Panel, 0.00, 0.096, 0.222, 0.018)
    call BlzFrameSetTextAlignment(GT_Title, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
    call BlzFrameSetText(GT_Title, "|cffffd36bSEND GOLD|r")
    call BlzFrameSetEnable(GT_Title, false)
    set GT_Close = WUI_TextButton("WOSGoldClose", GT_Panel, "X", 0.018, 0.018)
    call WUI_Pin(GT_Close, GT_Panel, 0.133, 0.096, 0.018, 0.018)
    call BlzTriggerRegisterFrameEvent(click, GT_Close, FRAMEEVENT_CONTROL_CLICK)
    set GT_Body = BlzCreateFrameByType("TEXT", "WOSGoldBody", GT_Panel, "", 0)
    call WUI_Pin(GT_Body, GT_Panel, 0.00, 0.060, 0.270, 0.034)
    call BlzFrameSetTextAlignment(GT_Body, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
    call BlzFrameSetFont(GT_Body, "Fonts\\FRIZQT__.TTF", 0.009, 0)
    call BlzFrameSetEnable(GT_Body, false)
    set GT_Empty = BlzCreateFrameByType("TEXT", "WOSGoldEmpty", GT_Panel, "", 0)
    call WUI_Pin(GT_Empty, GT_Panel, 0.00, -0.007, 0.228, 0.022)
    call BlzFrameSetText(GT_Empty, "|cffaaa9a3No active allies.|r")
    call BlzFrameSetTextAlignment(GT_Empty, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
    call BlzFrameSetScale(GT_Empty, 0.75)
    call BlzFrameSetEnable(GT_Empty, false)
    loop
        exitwhen i >= GT_ROWS
        set GT_RowAlly[i] = -1
        set GT_Row[i] = WUI_TextButton("WOSGoldAlly", GT_Panel, "", 0.134, 0.026)
        call WUI_Pin(GT_Row[i], GT_Panel, -0.070 + I2R(ModuloInteger(i, 2)) * 0.140, 0.018 - I2R(i / 2) * 0.029, 0.134, 0.026)
        // Gold highlight of a chosen ally: under the icon and texts, over the button art.
        set GT_RowSel[i] = BlzCreateFrameByType("BACKDROP", "WOSGoldAllyPicked", GT_Row[i], "", 0)
        call BlzFrameSetAllPoints(GT_RowSel[i], GT_Row[i])
        call BlzFrameSetTexture(GT_RowSel[i], GT_ROW_SELECTED, 0, true)
        call BlzFrameSetEnable(GT_RowSel[i], false)
        call BlzFrameSetVisible(GT_RowSel[i], false)
        set GT_RowIcon[i] = BlzCreateFrameByType("BACKDROP", "WOSGoldAllyIcon", GT_Row[i], "", 0)
        call WUI_Pin(GT_RowIcon[i], GT_Row[i], -0.053, 0.00, 0.018, 0.018)
        call BlzFrameSetEnable(GT_RowIcon[i], false)
        set GT_RowText[i] = BlzCreateFrameByType("TEXT", "WOSGoldAllyName", GT_Row[i], "", 0)
        call WUI_Pin(GT_RowText[i], GT_Row[i], -0.014, 0.00, 0.051, 0.021)
        call BlzFrameSetTextAlignment(GT_RowText[i], TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_LEFT)
        call BlzFrameSetFont(GT_RowText[i], "Fonts\\FRIZQT__.TTF", 0.0085, 0)
        call BlzFrameSetEnable(GT_RowText[i], false)
        set GT_RowMax[i] = BlzCreateFrameByType("TEXT", "WOSGoldAllyMax", GT_Row[i], "", 0)
        call WUI_Pin(GT_RowMax[i], GT_Row[i], 0.039, 0.00, 0.048, 0.024)
        call BlzFrameSetTextAlignment(GT_RowMax[i], TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_RIGHT)
        call BlzFrameSetFont(GT_RowMax[i], "Fonts\\FRIZQT__.TTF", 0.008, 0)
        call BlzFrameSetEnable(GT_RowMax[i], false)
        call BlzTriggerRegisterFrameEvent(click, GT_Row[i], FRAMEEVENT_CONTROL_CLICK)
        call BlzFrameSetVisible(GT_Row[i], false)
        set i = i + 1
    endloop
    set GT_Info = BlzCreateFrameByType("TEXT", "WOSGoldInfo", GT_Panel, "", 0)
    call WUI_Pin(GT_Info, GT_Panel, 0.00, -0.064, 0.270, 0.016)
    call BlzFrameSetScale(GT_Info, 0.75)
    call BlzFrameSetTextAlignment(GT_Info, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
    call BlzFrameSetEnable(GT_Info, false)
    // Amount row: [amount] [CANCEL] [+50] [+100] [+500] [SEND]
    set GT_AmountText = BlzCreateFrameByType("TEXT", "WOSGoldAmount", GT_Panel, "", 0)
    call WUI_Pin(GT_AmountText, GT_Panel, -0.117, -0.091, 0.040, 0.020)
    call BlzFrameSetTextAlignment(GT_AmountText, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
    call BlzFrameSetEnable(GT_AmountText, false)
    set GT_Cancel = GT_AmountButton("CANCEL", -0.068, 0.054, click)
    call WUI_SetButtonTextScale(GT_Cancel, 0.75)
    call WUI_Tooltip(GT_Cancel, "Clear the amount before sending.")
    set GT_Add50 = GT_AmountButton("+50", -0.022, 0.032, click)
    set GT_Add100 = GT_AmountButton("+100", 0.016, 0.036, click)
    set GT_Add500 = GT_AmountButton("+500", 0.056, 0.036, click)
    // SEND: green fill while allowed, grey otherwise.
    set GT_Send = BlzCreateFrameByType("BUTTON", "WOSGoldSendButton", GT_Panel, "", 0)
    call WUI_Pin(GT_Send, GT_Panel, 0.106, -0.091, 0.056, 0.022)
    set GT_SendFill = BlzCreateFrameByType("BACKDROP", "WOSGoldSendFill", GT_Send, "", 0)
    call BlzFrameSetAllPoints(GT_SendFill, GT_Send)
    call BlzFrameSetTexture(GT_SendFill, GT_SEND_OFF, 0, true)
    call BlzFrameSetEnable(GT_SendFill, false)
    set GT_SendText = BlzCreateFrameByType("TEXT", "WOSGoldSendText", GT_Send, "", 0)
    call BlzFrameSetAllPoints(GT_SendText, GT_Send)
    call BlzFrameSetTextAlignment(GT_SendText, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
    call BlzFrameSetText(GT_SendText, "|cff9a9a9aSEND|r")
    call BlzFrameSetEnable(GT_SendText, false)
    set part = WUI_GoldFrame("WOSGoldSendMetal", GT_Send, 0.0032, 0.0088)
    call BlzTriggerRegisterFrameEvent(click, GT_Send, FRAMEEVENT_CONTROL_CLICK)
    call WUI_Tooltip(GT_Send, "Send the amount to every highlighted ally.")
    call BlzFrameSetVisible(GT_Panel, false)
    call WUI_RegisterModal(GT_Panel)
    call TriggerAddAction(escapeKey, function GT_Escape)
    set i = 0
    loop
        exitwhen i >= 10
        set modifier = 0
        loop
            exitwhen modifier >= 16
            call BlzTriggerRegisterPlayerKeyEvent(escapeKey, Player(i), OSKEY_ESCAPE, modifier, true)
            set modifier = modifier + 1
        endloop
        set i = i + 1
    endloop
    set GT_Ready = true
    set part = null
    set root = null
    set click = null
    set escapeKey = null
endfunction

private function GT_Init takes nothing returns nothing
    local trigger sync = CreateTrigger()
    local integer pid = 0
    loop
        exitwhen pid >= 10
        call BlzTriggerRegisterPlayerSyncEvent(sync, Player(pid), "WOSGOLD", false)
        set pid = pid + 1
    endloop
    call TriggerAddAction(sync, function GT_OnSync)
    call TriggerAddCondition(GearTimer03Listeners, Condition(function GT_Listener03))
    call GearTimer03Acquire()
    call WUI_OnReady(function GT_Build)
    set sync = null
endfunction
endlibrary
