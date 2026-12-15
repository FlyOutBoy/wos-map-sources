library HeroUnitPanelStats initializer HeroUnitPanelStats_Init requires WOSPickBans, heroicon, WOSUI, TasAbilityChargeBox, EmojiStandalone

// Existing selected-unit overlay migrated into the compact HUD. All combat data
// comes from the map's existing functions or the stock engine panel.
globals
    private integer UNITSTAT_SeenSettingsRevision = 0
    private timer UNITSTAT_UpdateTimer = null
    private framehandle UNITSTAT_Root = null
    private framehandle UNITSTAT_Portrait = null
    private framehandle UNITSTAT_Level = null
    private framehandle UNITSTAT_LevelBadge = null
    private framehandle array UNITSTAT_Widget
    // Stats column modes: 1 = column A only, 2 = A+B, 3 = A+B+C (penetration,
    // shield penetration, regeneration). The HUD right of the stats moves.
    private framehandle UNITSTAT_DividerB = null
    private framehandle UNITSTAT_DividerC = null
    // 14.12 UI Modern feedback 4: the stats plate sits right of the minimap,
    // left of the portrait. Its drawn width per mode: simple / two / three
    // columns. The portrait and the HUD right of it move by width - TWO.
    private framehandle UNITSTAT_StatsBox = null
    private constant real UNITSTAT_BOX_LEFT = 0.1635
    // 14.12 feedback 5: the attack is one number now - narrower simple plate (was .068).
    private constant real UNITSTAT_BOX_SIMPLE = 0.051
    private constant real UNITSTAT_BOX_TWO = 0.090
    private framehandle UNITSTAT_ModeButton = null
    private real array UNITSTAT_BaseWidth
    private framehandle array UNITSTAT_StatIcon
    private framehandle array UNITSTAT_Value
    private string array UNITSTAT_Help
    private framehandle array UNITSTAT_Bar
    private framehandle array UNITSTAT_BarText
    private framehandle array UNITSTAT_Regen
    private framehandle UNITSTAT_Tooltip = null
    private framehandle UNITSTAT_TooltipText = null
    // Checkpoint 24: left edge of every stat row (tooltips sit above the HUD).
    private real array UNITSTAT_WidgetLeft
    private real array UNITSTAT_WidgetY
    private real array UNITSTAT_WidgetWidth
    private real array UNITSTAT_WidgetHeight
    private framehandle UNITSTAT_Lock = null
    private framehandle UNITSTAT_Gold = null
    private framehandle UNITSTAT_GoldIcon = null
    private framehandle UNITSTAT_AutoSelectToggle = null
    private boolean array UNITSTAT_AutoSelect
    private timer UNITSTAT_AutoSelectTimer = null
    private integer UNITSTAT_AutoSelectUsers = 0
    private integer array UNITSTAT_CamLockId // local only: handle id of the unit the camera is locked to
    // 12.11: camera follow is its own toggle under the level badge (auto select only selects now).
    private framehandle UNITSTAT_CamFollowToggle = null
    private boolean array UNITSTAT_CamFollow
    private timer UNITSTAT_CamFollowTimer = null
    private integer UNITSTAT_CamFollowUsers = 0
    private integer UNITSTAT_GoldHudRevision = -1
    private boolean UNITSTAT_GoldFolded = false
    private framehandle UNITSTAT_EngineDamage = null
    framehandle UNITSTAT_Shop = null
    private framehandle UNITSTAT_Emotes = null
    private integer UNITSTAT_TipLayout = -1
    private integer UNITSTAT_TipLines = -1
    private string UNITSTAT_TipText = ""
    private integer UNITSTAT_Hover = -1
    private unit UNITSTAT_StatsUnit = null
    private integer UNITSTAT_StatsType = 0
    private integer UNITSTAT_StatsMode = -1
    private integer UNITSTAT_StatsHover = -1
    private integer UNITSTAT_StatsTicks = 0
    private unit UNITSTAT_LastSelected = null
    private integer UNITSTAT_LastType = 0
    private boolean UNITSTAT_Compact = false
    // Checkpoint 21: gold underline under the primary attribute value.
    private framehandle array UNITSTAT_PrimaryMark
    private trigger UNITSTAT_PortraitClick = null
    // Level-plate click target; the portrait surface retains native spell input
    // (only its lower half reacted before); voice toggle like the picker's.
    private framehandle UNITSTAT_PortraitHit = null
    private framehandle UNITSTAT_VoiceToggle = null
    private boolean array UNITSTAT_VoiceOn
    private framehandle UNITSTAT_PortraitTip = null
    private framehandle UNITSTAT_PortraitTipText = null
    // Checkpoint 26d: last selected unit per player from the synced selection
    // events, so the portrait voice is the selected hero's on every client.
    private unit array UNITSTAT_VoiceUnit
    private unit array UNITSTAT_Picked
    private unit array UNITSTAT_AttackSpeedUnit
    private real array UNITSTAT_AttackSpeed
    private integer UNITSTAT_AttackSpeedNext = 0
    private trigger UNITSTAT_ShopKeys = null
    private trigger UNITSTAT_VoiceSelect = null
    private trigger UNITSTAT_VoiceDeselect = null
    // Gameplay constants in MAIN war3mapMisc.txt. Regeneration and attack
    // speed below use the live Systems1 coefficients instead.
    private constant real UNITSTAT_HP_PER_STR = 35.0
    private constant real UNITSTAT_MP_PER_INT = 10.0
    // = war3mapMisc AgiMoveBonus
    private constant real UNITSTAT_MS_PER_AGI = 0.72
endglobals

// Local: while the own hero is in the selection it is the active unit (WC3
// subgroup priority). The engine fires the select events of a group hero first,
// so "last selected" was a summon and the hero's command card got shuffled
// after the group panel re-selected the whole group.
private function UNITSTAT_PreferHero takes integer pid, unit u returns unit
    local unit h = Hero[pid]
    if h != null and u != h and u != null and GetOwningPlayer(u) == Player(pid) and IsUnitSelected(h, Player(pid)) and not IsUnitHidden(h) and GetWidgetLife(h) > 0.405 then
        set u = h
    endif
    set h = null
    return u
endfunction

private function UNITSTAT_ResolvePicked takes integer pid returns unit
    set UNITSTAT_Picked[pid] = UNITSTAT_PreferHero(pid, GearSelectionFirst(pid))
    return UNITSTAT_Picked[pid]
endfunction

// Read-only event cache; no native selection query or handle allocation.
function UNITSTAT_GetSelected takes integer pid returns unit
    return UNITSTAT_Picked[pid]
endfunction

private function UNITSTAT_OnSelectVoice takes nothing returns nothing
    local integer pid = GetPlayerId(GetTriggerPlayer())
    local unit u = GetTriggerUnit()
    set UNITSTAT_VoiceUnit[pid] = u
    if GetLocalPlayer() == Player(pid) then
        set u = UNITSTAT_PreferHero(pid, u)
    endif
    if GetLocalPlayer() == Player(pid) and UNITSTAT_Picked[pid] != u then
        set UNITSTAT_Picked[pid] = u
        set WUI_ShopRenderSerial = WUI_ShopRenderSerial + 1
        call WUI_PinNativePortrait()
    endif
    set u = null
endfunction

private function UNITSTAT_OnDeselectVoice takes nothing returns nothing
    local integer pid = GetPlayerId(GetTriggerPlayer())
    local unit u = GetTriggerUnit()
    if UNITSTAT_VoiceUnit[pid] == u then
        set UNITSTAT_VoiceUnit[pid] = null
    endif
    if GetLocalPlayer() == Player(pid) and UNITSTAT_Picked[pid] == u then
        set UNITSTAT_Picked[pid] = UNITSTAT_PreferHero(pid, GearSelectionHeadUnit(pid))
        set WUI_ShopRenderSerial = WUI_ShopRenderSerial + 1
        call WUI_PinNativePortrait()
    endif
    set u = null
endfunction

private function UNITSTAT_ToolbarClick takes nothing returns nothing
    call Emoji_ToggleMenu(GetTriggerPlayer())
    call WUI_ResetClickedButtonFocus()
endfunction

private function UNITSTAT_CreateToolbar takes nothing returns nothing
    local trigger clicks = CreateTrigger()
    local framehandle icon
    local framehandle text
    set UNITSTAT_Shop = BlzCreateFrameByType("BUTTON", "WOSShopToolbar", WUI_GetInfoRoot(), "", 0)
    call WUI_PlaceToolbar(UNITSTAT_Shop, 0, 0)
    set icon = BlzCreateFrameByType("BACKDROP", "WOSShopToolbarIcon", UNITSTAT_Shop, "", 0)
    call BlzFrameSetAllPoints(icon, UNITSTAT_Shop)
    call WUI_ThemeTexture(icon, "UI\\WOS\\toolbar-shop.blp", 0, true)
    call BlzFrameSetEnable(icon, false)
    call WUI_Tooltip(UNITSTAT_Shop, "SHOP|nOpen or close your current shop tab.|nClick the key badge to rebind.")
    call WOS_CreateDiscordUI()
    // Checkpoint 27: rebindable shop key (was the Shop Key button + Tab/I/B).



    set UNITSTAT_Emotes = BlzCreateFrameByType("BUTTON", "WOSEmotesToolbar", WUI_GetInfoRoot(), "", 0)
    call WUI_PlaceToolbar(UNITSTAT_Emotes, 2, 0)
    set icon = BlzCreateFrameByType("BACKDROP", "WOSEmotesToolbarIcon", UNITSTAT_Emotes, "", 0)
    call BlzFrameSetAllPoints(icon, UNITSTAT_Emotes)
    call WUI_ThemeTexture(icon, "UI\\WOS\\toolbar-emotes.blp", 0, true)
    call BlzFrameSetEnable(icon, false)
    // The key badge (rebindable) is drawn by WOSUI over the corner.
    call Emoji_AttachHotkeyBadge(UNITSTAT_Emotes)
    call WUI_Tooltip(UNITSTAT_Emotes, "EMOTES|nHold the key: wheel at the cursor, release on an emote.|nClick: wheel in the centre.")

    call BlzTriggerRegisterFrameEvent(clicks, UNITSTAT_Emotes, FRAMEEVENT_CONTROL_CLICK)
    call TriggerAddAction(clicks, function UNITSTAT_ToolbarClick)
    set icon = null
    set text = null
    set clicks = null
endfunction

private function UNITSTAT_Text takes string name, framehandle parent, real x, real y, real width returns framehandle
    local framehandle text = BlzCreateFrameByType("TEXT", name, parent, "", 0)
    call WUI_Place(text, x, y, width, 0.012)
    call BlzFrameSetTextAlignment(text, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
    call BlzFrameSetScale(text, 0.80)
    call BlzFrameSetEnable(text, false)
    return text
endfunction

// One stats row: icon on the left, left-aligned value. The whole row is the
// hover target for its explanatory tooltip.
private function UNITSTAT_WidgetCreate takes integer index, string texture, real x, real y, real width, trigger events returns nothing
    local framehandle icon
    // Icon (0.0098) + a small gap before the number. 14.12: narrowest column (0.038)
    // still leaves 0.0240 = room for "-250%" / "0.96s" / "100%" at scale 0.73.
    local real valueInset = 0.0135
    set UNITSTAT_Widget[index] = BlzCreateFrameByType("BUTTON", "WOSStatWidget", UNITSTAT_Root, "", index)
    call WUI_RegisterPassiveFocus(UNITSTAT_Widget[index])
    set UNITSTAT_WidgetLeft[index] = x - width * 0.50
    set UNITSTAT_WidgetY[index] = y
    set UNITSTAT_WidgetWidth[index] = width
    // 13.12 UI Modern: rows are .011 apart on the .078 chassis (layout step .0133).
    set UNITSTAT_WidgetHeight[index] = 0.011
    call WUI_PlaceShiftLeft(UNITSTAT_Widget[index], x, y, width, 0.011)
    set icon = BlzCreateFrameByType("BACKDROP", "WOSStatIcon", UNITSTAT_Widget[index], "", index)
    set UNITSTAT_StatIcon[index] = icon
    call BlzFrameSetPoint(icon, FRAMEPOINT_LEFT, UNITSTAT_Widget[index], FRAMEPOINT_LEFT, 0.001, 0.00)
    call BlzFrameSetSize(icon, 0.0098, 0.0098)
    call WUI_ThemeTexture(icon, texture, 0, true)
    call BlzFrameSetEnable(icon, false)
    set UNITSTAT_Value[index] = BlzCreateFrameByType("TEXT", "WOSStatValue", UNITSTAT_Widget[index], "", index)
    call BlzFrameSetPoint(UNITSTAT_Value[index], FRAMEPOINT_LEFT, UNITSTAT_Widget[index], FRAMEPOINT_LEFT, valueInset, 0.00)
    // Size is expressed before scale: use all physical space up to the divider.
    // Keep the icon, left anchor and font unchanged. Never extend past the widget.
    call BlzFrameSetSize(UNITSTAT_Value[index], (width - valueInset - 0.0005) / 0.73, 0.012)
    call BlzFrameSetTextAlignment(UNITSTAT_Value[index], TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_LEFT)
    call BlzFrameSetScale(UNITSTAT_Value[index], 0.73)
    call BlzFrameSetEnable(UNITSTAT_Value[index], false)
    set icon = null
endfunction

// Places one of the six stat controls (with its hover region) in the plate.
private function UNITSTAT_PlaceStat takes integer index, real x, real y, real width returns nothing
    local real inset = 0.0135
    local real size = 0.0098
    local real scale = 0.73
    local real height = 0.011
    call WUI_PlaceShiftLeft(UNITSTAT_Widget[index], x, y, width, height)
    set UNITSTAT_WidgetLeft[index] = x - width * 0.50
    set UNITSTAT_WidgetY[index] = y
    set UNITSTAT_WidgetHeight[index] = height
    set UNITSTAT_WidgetWidth[index] = width
    set UNITSTAT_BaseWidth[index] = width
    call BlzFrameSetLevel(UNITSTAT_Widget[index], 25)
    call BlzFrameSetSize(UNITSTAT_StatIcon[index], size, size)
    call BlzFrameClearAllPoints(UNITSTAT_Value[index])
    call BlzFrameSetPoint(UNITSTAT_Value[index], FRAMEPOINT_LEFT, UNITSTAT_Widget[index], FRAMEPOINT_LEFT, inset, 0.0)
    call BlzFrameSetScale(UNITSTAT_Value[index], scale)
    call BlzFrameSetSize(UNITSTAT_Value[index], (width - inset - 0.0005) / scale, 0.012)
endfunction

// Short percent: one decimal below 100, whole numbers from 100 on
// ("4.1%", "17.5%", "100%", "-250%") so the narrow columns always fit.
private function UNITSTAT_Pct takes real value returns string
    if value >= 99.95 then
        return I2S(R2I(value + 0.5)) + "%"
    elseif value <= -99.95 then
        return I2S(R2I(value - 0.5)) + "%"
    endif
    return R2SW(value, 1, 1) + "%"
endfunction

// Damage bonus: green when positive, red when negative, no sign prefix.
private function UNITSTAT_Signed takes real value returns string
    if value > 0.05 then
        return "|cff7cd67c" + UNITSTAT_Pct(value) + "|r"
    elseif value < -0.05 then
        return "|cffff6b5e" + UNITSTAT_Pct(value) + "|r"
    endif
    return "|cff8d96a30%|r"
endfunction

// "base +bonus": white base, green item/buff bonus; the primary stat is gold.
private function UNITSTAT_StatText takes integer total, integer base, boolean primary returns string
    local string color = "|cffe1e5eb"
    local string result
    if primary then
        set color = WUI_GOLD
    endif
    set result = color + I2S(base) + "|r"
    if total > base then
        set result = result + " |cff7cd67c+" + I2S(total - base) + "|r"
    elseif total < base then
        set result = result + " |cffff6b5e-" + I2S(base - total) + "|r"
    endif
    return result
endfunction

// Armor has diminishing returns; the marginal resistance gain is not a
// constant percentage. Match DamageBlock's nonnegative armor/effectiveness.
// 05.12: same as DamageBlock — item resistance is added on top and the sum is
// capped by WOS_RES_SUM_CAP, so at the cap Agility gives +0%.
private function UNITSTAT_ArmorResistancePerAgi takes unit hero returns real
    local real itemRes = RMinBJ(GetItemPhysResPoints(hero), WOS_ITEM_PHYS_RES_CAP)
    local real armor = BlzGetUnitArmor(hero) - GetItemPhysResPoints(hero) + I2R(GetHeroAgi(hero, true)) * (WOS_PHYS_RES_PER_AGI - WOS_ARMOR_PER_AGI)
    local real effectiveness = RMaxBJ(0.0, ARMOR_EFFECTIVENESS_PERCENT) / 100.0
    local real current = RMaxBJ(0.0, armor) * effectiveness
    local real increased = RMaxBJ(0.0, armor + WOS_PHYS_RES_PER_AGI) * effectiveness
    set current = RMinBJ(100.0 * current / (100.0 + current) + itemRes, WOS_RES_SUM_CAP)
    set increased = RMinBJ(100.0 * increased / (100.0 + increased) + itemRes, WOS_RES_SUM_CAP)
    return increased - current
endfunction

private function UNITSTAT_AttributeHelp takes unit hero, integer index returns string
    local integer total
    local integer base
    local string title
    local string benefit
    if index == 3 then
        set total = GetHeroStr(hero, true)
        set base = GetHeroStr(hero, false)
        set title = "|cffff8a83STRENGTH|r"
        set benefit = "|nPer 1 Strength:|nHP: +" + R2SW(UNITSTAT_HP_PER_STR, 0, 0) + "|nHP regen: +" + R2SW(str_hpregen, 0, 2) + "/s"
    elseif index == 4 then
        set total = GetHeroAgi(hero, true)
        set base = GetHeroAgi(hero, false)
        set title = "|cff7cd67cAGILITY|r"
        set benefit = "|nPer 1 Agility:|nAttack speed: +" + R2SW(100.0 * agi_as, 0, 2) + "%|nMove speed: +" + R2SW(UNITSTAT_MS_PER_AGI, 0, 2) + "|nArmor: +" + R2SW(WOS_ARMOR_PER_AGI, 0, 2) + "|nPhysical resistance from armor:|n+" + R2SW(UNITSTAT_ArmorResistancePerAgi(hero), 0, 3) + "%|n(at current armor)|nPhysical resistance max: " + R2SW(WOS_RES_SUM_CAP, 0, 0) + "%"
    else
        set total = GetHeroInt(hero, true)
        set base = GetHeroInt(hero, false)
        set title = "|cff7caefaINTELLIGENCE|r"
        set benefit = "|nPer 1 Intelligence:|nMana: +" + R2SW(UNITSTAT_MP_PER_INT, 0, 0) + "|nMana regen: +" + R2SW(int_mpregen, 0, 2) + "/s|nMagic resistance: like " + R2SW(WOS_MAG_RES_PER_INT, 0, 2) + " armor|nMagic resistance max: " + R2SW(WOS_RES_SUM_CAP, 0, 0) + "%"
    endif
    return title + "|nTotal: " + I2S(total) + "|nBase (level): " + I2S(base) + "|nBonus (items/effects): " + I2S(total - base) + benefit
endfunction

private function UNITSTAT_LayoutGold takes nothing returns nothing
    local real textScale = 0.90
    local real textWidth = 0.070
    local real iconSize = 0.0145
    local boolean folded = not WUI_InfoShown()
    if UNITSTAT_GoldHudRevision == WUI_HudRevision and UNITSTAT_GoldFolded == folded then
        return
    endif
    set UNITSTAT_GoldHudRevision = WUI_HudRevision
    set UNITSTAT_GoldFolded = folded
    // Gold stays outside the folding Info root. Children follow this owner.
    if WUI_InfoShown() then
        call WUI_Place(UNITSTAT_Widget[7], 0.7795 + WUI_HudShift, WUI_HudY(0.0795), 0.094, 0.020)
        call BlzFrameSetScale(UNITSTAT_Gold, 0.90)
        call BlzFrameSetPoint(UNITSTAT_GoldIcon, FRAMEPOINT_LEFT, UNITSTAT_Widget[7], FRAMEPOINT_LEFT, 0.00175, 0.00)
        set UNITSTAT_WidgetLeft[7] = 0.7325
        set UNITSTAT_WidgetY[7] = 0.0795
        set UNITSTAT_WidgetWidth[7] = 0.094
    else
        // 15.12: narrower item grid - right edge just inside the HUD edge, clear of AUTOBUY.
        call WUI_Place(UNITSTAT_Widget[7], WUI_ITEM_X + 0.0163 + WUI_HudShift, WUI_HudY(0.0855), 0.047, 0.013)
        set textScale = 0.64
        set textWidth = 0.0375
        set iconSize = 0.0095
        call BlzFrameSetScale(UNITSTAT_Gold, textScale)
        call BlzFrameSetPoint(UNITSTAT_GoldIcon, FRAMEPOINT_LEFT, UNITSTAT_Widget[7], FRAMEPOINT_LEFT, 0.000, 0.00)
        set UNITSTAT_WidgetLeft[7] = WUI_ITEM_X + 0.0163 - 0.0235
        set UNITSTAT_WidgetY[7] = 0.0855
        set UNITSTAT_WidgetWidth[7] = 0.047
    endif
    call BlzFrameSetSize(UNITSTAT_GoldIcon, iconSize, iconSize)
    call BlzFrameClearAllPoints(UNITSTAT_Gold)
    call BlzFrameSetPoint(UNITSTAT_Gold, FRAMEPOINT_RIGHT, UNITSTAT_Widget[7], FRAMEPOINT_RIGHT, -0.001, 0.00)
    call BlzFrameSetSize(UNITSTAT_Gold, textWidth / textScale, 0.012 / textScale)
    if folded then
        set UNITSTAT_WidgetHeight[7] = 0.013
    else
        set UNITSTAT_WidgetHeight[7] = 0.020
    endif
endfunction

private function UNITSTAT_UpdateGold takes integer pid returns nothing
    local player viewer = Player(pid)
    local integer current = GetPlayerState(viewer, PLAYER_STATE_RESOURCE_GOLD)
    local integer reward = GetPlayerState(viewer, PLAYER_STATE_RESOURCE_LUMBER)
    local integer debt = IMinBJ(reward, GT_DebtTotal(pid))
    local integer repaid = GT_ReceivableTotal(pid)
    call WUI_SetText(UNITSTAT_Gold, "|cfff4f8fc" + I2S(current) + "|r |cff00ff00+" + I2S(reward - debt + repaid) + "|r")
    set UNITSTAT_Help[7] = "|cfff4f8fcGOLD|r|nCurrent: " + I2S(current) + "|nNext round reward: |cff00ff00+" + I2S(reward) + "|r"
    if debt > 0 then
        set UNITSTAT_Help[7] = UNITSTAT_Help[7] + "|nDebt repayment: |cffff7777-" + I2S(debt) + "|r"
    endif
    if repaid > 0 then
        set UNITSTAT_Help[7] = UNITSTAT_Help[7] + "|nLoans returned: |cff00ff00+" + I2S(repaid) + "|r"
    endif
    set viewer = null
endfunction

// Tooltip box hugs its text: width by content kind, height by line count,
// placed above the hovered control instead of a fixed oversized panel.
private function UNITSTAT_ShowTooltip takes integer index returns nothing
    local string text = UNITSTAT_Help[index]
    local integer lines = 1
    local integer i = 0
    local integer length = StringLength(text)
    local real width = 0.190
    loop
        exitwhen i >= length - 1
        if SubString(text, i, i + 2) == "|n" then
            set lines = lines + 1
        endif
        set i = i + 1
    endloop
    if index == 6 then
        set width = 0.120
    elseif index == 7 then
        set width = 0.120
    elseif index >= 3 and index <= 5 then
        set width = 0.225
    elseif index >= 8 then
        set width = 0.150
    endif
    if text != UNITSTAT_TipText then
        set UNITSTAT_TipText = text
        call WUI_SetText(UNITSTAT_TooltipText, text)
    endif
    if UNITSTAT_TipLayout != index or UNITSTAT_TipLines != lines then
    set UNITSTAT_TipLayout = index
    set UNITSTAT_TipLines = lines
    call BlzFrameSetSize(UNITSTAT_Tooltip, width, 0.014 + I2R(lines) * 0.0100)
    // Text block centred in its box (it used to hug the top edge).
    call BlzFrameSetSize(UNITSTAT_TooltipText, (width - 0.014) / 0.80, (I2R(lines) * 0.0100 + 0.002) / 0.80)
    call BlzFrameClearAllPoints(UNITSTAT_TooltipText)
    call BlzFrameSetPoint(UNITSTAT_TooltipText, FRAMEPOINT_CENTER, UNITSTAT_Tooltip, FRAMEPOINT_CENTER, 0.000, 0.000)
    call BlzFrameSetTextAlignment(UNITSTAT_TooltipText, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
    call BlzFrameClearAllPoints(UNITSTAT_Tooltip)
    if UNITSTAT_WidgetLeft[index] > 0.00 then
        // Checkpoint 24: always just above the top edge of the big lower HUD.
        if index == 7 then
            call BlzFrameSetAbsPoint(UNITSTAT_Tooltip, FRAMEPOINT_BOTTOMLEFT, UNITSTAT_WidgetLeft[index], WUI_CHASSIS_TOP + 0.004)
        else
            call BlzFrameSetAbsPoint(UNITSTAT_Tooltip, FRAMEPOINT_BOTTOMLEFT, UNITSTAT_WidgetLeft[index] + WUI_HudLeft, WUI_CHASSIS_TOP + 0.004)
        endif
    else
        call BlzFrameSetPoint(UNITSTAT_Tooltip, FRAMEPOINT_BOTTOMLEFT, UNITSTAT_Widget[index], FRAMEPOINT_TOPLEFT, 0.000, 0.006)
    endif
    endif
    call BlzFrameSetVisible(UNITSTAT_Tooltip, true)
    set text = null
endfunction

// Voice and camera follow the selected portrait; both are local presentation.
private function UNITSTAT_OnPortraitClick takes nothing returns nothing
    local unit selected = null
    local player p = GetTriggerPlayer()
    local integer pid = GetPlayerId(p)
    // Voice (if on) and camera both happen on every click.
    // Checkpoint 26d: the voice of the selected hero (ally or enemy), else
    // the player's own hero.
    if UNITSTAT_VoiceOn[pid] then
        set selected = UNITSTAT_VoiceUnit[pid]
        if selected != null and IsUnitType(selected, UNIT_TYPE_HERO) and not IsUnitIllusion(selected) and WOS_HeroVoicePath(GetUnitTypeId(selected), 0) != "" then
            call WOS_PlayNextHeroVoice(p, GetUnitTypeId(selected))
        elseif Hero[pid] != null then
            call WOS_PlayNextHeroVoice(p, GetUnitTypeId(Hero[pid]))
        endif
        set selected = null
    endif
    set p = null
    if GetLocalPlayer() == GetTriggerPlayer() then
        set selected = UNITSTAT_ResolvePicked(pid)
        if selected != null then
            call PanCameraToTimed(GetUnitX(selected), GetUnitY(selected), 0.15)
        endif
        call BlzFrameSetVisible(UNITSTAT_PortraitTip, false)
        set UNITSTAT_Hover = -1
        call BlzFrameSetVisible(UNITSTAT_Tooltip, false)
    endif
    set selected = null
    call WUI_ResetClickedButtonFocus()
endfunction

// Local: shows the columns of the current mode and moves the rest of the HUD.
// Runs only when the mode button is clicked (and once at creation).
private function UNITSTAT_ApplyMode takes nothing returns nothing
    local integer i = 8
    local boolean showB = WUI_HudMode == 2 or WUI_HudMode == 3
    local boolean showC = WUI_HudMode == 3
    local real boxWidth = UNITSTAT_BOX_TWO
    // Keep room for "103 +125" in A and "-250%" in B/C.
    local real columnX = 0.1890
    local real columnWidth = 0.047
    local real attackX = 0.2085
    local real attackWidth = 0.086
    if WUI_HudMode == 1 then
        set boxWidth = UNITSTAT_BOX_SIMPLE
        set attackX = columnX
        set attackWidth = columnWidth
    elseif WUI_HudMode == 3 then
        set boxWidth = UNITSTAT_BOX_TWO + WUI_STATS_COLUMN
    endif
    // 15.12: the portrait layout (mode 4) was removed; the stats plate is always shown.
    call BlzFrameSetVisible(UNITSTAT_StatsBox, true)
    call UNITSTAT_PlaceStat(0, attackX, 0.0825, attackWidth)
    call UNITSTAT_PlaceStat(1, columnX, 0.0692, columnWidth)
    call UNITSTAT_PlaceStat(2, columnX, 0.0559, columnWidth)
    call UNITSTAT_PlaceStat(3, columnX, 0.0426, columnWidth)
    call UNITSTAT_PlaceStat(4, columnX, 0.0293, columnWidth)
    call UNITSTAT_PlaceStat(5, columnX, 0.0160, columnWidth)
    call WUI_PlaceShiftLeft(UNITSTAT_StatsBox, UNITSTAT_BOX_LEFT + boxWidth * 0.50, 0.0488, boxWidth, 0.072)
    loop
        exitwhen i > 17
        if UNITSTAT_BaseWidth[i] == 0.00 then
            set UNITSTAT_BaseWidth[i] = UNITSTAT_WidgetWidth[i]
        endif
        if (i <= 12 and showB) or (i >= 13 and showC) then
            call BlzFrameSetVisible(UNITSTAT_Widget[i], true)
            set UNITSTAT_WidgetWidth[i] = UNITSTAT_BaseWidth[i]
        else
            call BlzFrameSetVisible(UNITSTAT_Widget[i], false)
            set UNITSTAT_WidgetWidth[i] = 0.00
        endif
        set i = i + 1
    endloop
    call BlzFrameSetVisible(UNITSTAT_DividerB, showB)
    call BlzFrameSetVisible(UNITSTAT_DividerC, showC)
    // Portrait, bars, abilities and items follow the plate's right edge.
    call WUI_SetHud(boxWidth - UNITSTAT_BOX_TWO, 0.00)
    set UNITSTAT_WidgetLeft[7] = 0.7325 + WUI_HudShift
    call WUI_SetToggleGlyph(UNITSTAT_ModeButton, "UI\\WOS\\glyph-cols" + I2S(WUI_HudMode) + ".blp")
endfunction

private function UNITSTAT_OnModeClick takes nothing returns nothing
    local integer pid = GetPlayerId(GetTriggerPlayer())
    set WUI_HudModeOf[pid] = ModuloInteger(WUI_HudModeOf[pid], 3) + 1
    set WUI_ModeTouched[pid] = true
    if GetLocalPlayer() == GetTriggerPlayer() then
        set WUI_HudMode = WUI_HudModeOf[pid]
        call UNITSTAT_ApplyMode()
        call UNITSTAT_LayoutGold()
    endif
    call WUI_ResetClickedButtonFocus()
endfunction

// The numeric columns show fixed resistance points. Relative item penetration is target-dependent.
private function UNITSTAT_UpdateColumnC takes unit u returns nothing
    local real personal = Inori_GetResistancePenetration(u)
    local real phys = personal
    local real mag = personal
    local string physHelp = ""
    local string magHelp = ""
    local real hp = 0.00
    if HasCachedItem(u, 'I01M') > 0 then
        set phys = phys + Nichirin_Decrease
    endif
    if HasCachedItem(u, 'I01L') > 0 then
        set mag = mag + TrueZangetsu_Decrease
    endif
    if personal > 0.00 then
        set physHelp = "|nInori: +" + R2SW(personal, 0, 0) + " fixed penetration."
        set magHelp = physHelp
    endif
    call WUI_SetText(UNITSTAT_Value[13], "|cffff8a83" + UNITSTAT_Pct(phys) + "|r")
    if UNITSTAT_Hover == 13 then
        if HasCachedItem(u, 'I00J') > 0 then
            set physHelp = physHelp + "|nKansho & Bakuya: +" + R2SW(KanshoandBakuya_Decrease, 0, 0) + "% of the target's physical resistance as penetration."
        endif
        if phys > personal then
            set physHelp = physHelp + "|nIncludes the item debuff on affected targets."
        endif
        set UNITSTAT_Help[13] = "|cffff8a83PHYSICAL PENETRATION|r|nFixed: " + R2SW(phys, 0, 0) + " points" + physHelp
    endif
    call WUI_SetText(UNITSTAT_Value[14], "|cff7caefa" + UNITSTAT_Pct(mag) + "|r")
    if UNITSTAT_Hover == 14 then
        if HasCachedItem(u, 'I00R') > 0 then
            set magHelp = magHelp + "|nKazekage Hat: +" + R2SW(KazekageHat_Decrease, 0, 0) + "% of the target's magical resistance as penetration."
        endif
        if mag > personal then
            set magHelp = magHelp + "|nIncludes the item debuff on affected targets."
        endif
        set UNITSTAT_Help[14] = "|cff7caefaMAGICAL PENETRATION|r|nFixed: " + R2SW(mag, 0, 0) + " points" + magHelp
    endif
    // Preview: no minimum damage, no item charge / cooldown use, partial counts.
    set phys = GetShieldPiercePreview(u)
    call WUI_SetText(UNITSTAT_Value[15], "|cffe9cf8f" + UNITSTAT_Pct(phys) + "|r")
    if UNITSTAT_Hover == 15 then
        set UNITSTAT_Help[15] = "|cffe9cf8fSHIELD PENETRATION|r|nNow: " + R2SW(phys, 0, 0) + "% of shield damage ignored|n(Lust Sin, active Wrath / Envy Sin, buffs; ready charges only)"
    endif
    // Heal amplification: Ainz F / Shun Shun Rikka bonuses minus Hell Blaze and other heal cuts.
    set hp = 100.00 * (GetHealMultiplier(u) - 1.00)
    call WUI_SetText(UNITSTAT_Value[16], UNITSTAT_Signed(hp))
    if UNITSTAT_Hover == 16 then
        set UNITSTAT_Help[16] = "|cff7cd67cHP HEAL AMPLIFICATION|r|n" + R2SW(hp, 1, 1) + "% to healing and HP regeneration|nAinz F, Shun Shun Rikka raise it; Hell Blaze, Dark Holy Grail, Inori T, Kirito T, Rimuru Q and other heal-reduction debuffs lower it."
    endif
    set mag = 1.00 + GetManaAmp(u)
    if GetUnitAbilityLevel(u, 'B00K') > 0 then // Inori T virus (-60%)
        set mag = mag * 0.40
    endif
    set mag = 100.00 * (mag - 1.00)
    call WUI_SetText(UNITSTAT_Value[17], UNITSTAT_Signed(mag))
    if UNITSTAT_Hover == 17 then
        set UNITSTAT_Help[17] = "|cff7caefaMP HEAL AMPLIFICATION|r|n" + R2SW(mag, 1, 0) + "% to mana restoration and MP regeneration|nFrozen Heart aura raises it. Samehada attacks lower it."
    endif
endfunction

private function UNITSTAT_AutoSelectTick takes nothing returns nothing
    local integer pid = 0
    static if LIBRARY_WOSTestMinimalRuntime then
        return
    endif
    loop
        exitwhen pid >= 10
        if GetLocalPlayer() == Player(pid) and UNITSTAT_AutoSelect[pid] and WUI_AutoSelectHero[pid] and Hero[pid] != null and GetUnitTypeId(Hero[pid]) != 0 and GetOwningPlayer(Hero[pid]) == Player(pid) and not IsUnitHidden(Hero[pid]) and not IsUnitType(Hero[pid], UNIT_TYPE_DEAD) and GetWidgetLife(Hero[pid]) > 0.405 then
            call GearSelectOnlyHero(Hero[pid])
            // 12.11: the camera is no longer locked here: see the camera follow toggle.
        endif
        set pid = pid + 1
    endloop
endfunction

private function UNITSTAT_SetAutoSelect takes integer pid, boolean enabled returns nothing
    static if LIBRARY_WOSTestMinimalRuntime then
        set enabled = false
    endif
    if UNITSTAT_AutoSelect[pid] == enabled then
        return
    endif
    set UNITSTAT_AutoSelect[pid] = enabled
    if UNITSTAT_AutoSelect[pid] then
        set UNITSTAT_AutoSelectUsers = UNITSTAT_AutoSelectUsers + 1
        if UNITSTAT_AutoSelectTimer == null then
            set UNITSTAT_AutoSelectTimer = CreateTimer()
        endif
        if UNITSTAT_AutoSelectUsers == 1 then
            call TimerStart(UNITSTAT_AutoSelectTimer, 0.25, true, function UNITSTAT_AutoSelectTick)
        endif
    else
        // release the camera lock (Starts.j restores the player's camera distance)
        if GetLocalPlayer() == Player(pid) and UNITSTAT_CamLockId[pid] != 0 then
            set UNITSTAT_CamLockId[pid] = 0
            call ResetToGameCamera(0)
        endif
        set UNITSTAT_AutoSelectUsers = UNITSTAT_AutoSelectUsers - 1
        if UNITSTAT_AutoSelectUsers == 0 then
            call PauseTimer(UNITSTAT_AutoSelectTimer)
        endif
    endif
    if UNITSTAT_AutoSelectToggle != null and GetLocalPlayer() == Player(pid) then
        call WUI_SetToggleState(UNITSTAT_AutoSelectToggle, UNITSTAT_AutoSelect[pid])
    endif
endfunction

// Camera follow: the camera of the player keeps following the unit that player has selected.
// Selection of another player is NOT in step between clients (it arrives with network delay),
// so only the local player's own selection is read, and only locally (16.11).
private function UNITSTAT_CamFollowTick takes nothing returns nothing
    local integer pid = GetPlayerId(GetLocalPlayer())
    local unit u
    if pid < 15 and UNITSTAT_CamFollow[pid] then
        set u = GearSelectionFirst(pid)
        if u != null and GetHandleId(u) != UNITSTAT_CamLockId[pid] then
            set UNITSTAT_CamLockId[pid] = GetHandleId(u)
            call SetCameraTargetController(u, 0, 0, false)
        endif
    endif
    set u = null
endfunction

private function UNITSTAT_SetCamFollow takes integer pid, boolean enabled returns nothing
    static if LIBRARY_WOSTestMinimalRuntime then
        set enabled = false
    endif
    set WUI_CamFollowPref[pid] = enabled
    set WUI_CamFollowPending[pid] = false
    if UNITSTAT_CamFollow[pid] == enabled then
        return
    endif
    set UNITSTAT_CamFollow[pid] = enabled
    if enabled then
        set UNITSTAT_CamFollowUsers = UNITSTAT_CamFollowUsers + 1
        if UNITSTAT_CamFollowTimer == null then
            set UNITSTAT_CamFollowTimer = CreateTimer()
        endif
        set UNITSTAT_CamLockId[pid] = 0
        if UNITSTAT_CamFollowUsers == 1 then
            call TimerStart(UNITSTAT_CamFollowTimer, 0.10, true, function UNITSTAT_CamFollowTick)
        endif
    else
        // release the camera (Starts.j restores the player's camera distance)
        set UNITSTAT_CamLockId[pid] = 0
        if GetLocalPlayer() == Player(pid) then
            call ResetToGameCamera(0)
        endif
        set UNITSTAT_CamFollowUsers = UNITSTAT_CamFollowUsers - 1
        if UNITSTAT_CamFollowUsers == 0 then
            call PauseTimer(UNITSTAT_CamFollowTimer)
        endif
    endif
    if UNITSTAT_CamFollowToggle != null and GetLocalPlayer() == Player(pid) then
        call WUI_SetToggleState(UNITSTAT_CamFollowToggle, enabled)
    endif
endfunction

private function UNITSTAT_OnCamFollow takes nothing returns nothing
    local integer pid = GetPlayerId(GetTriggerPlayer())
    call UNITSTAT_SetCamFollow(pid, not UNITSTAT_CamFollow[pid])
    call WUI_ResetClickedButtonFocus()
endfunction

// 05.12 v5: Settings switch + Camera Follow hotkey (synced).
function UNITSTAT_CamFollowOf takes integer pid returns boolean
    return UNITSTAT_CamFollow[pid]
endfunction

function UNITSTAT_SetCamFollowFor takes integer pid, boolean on returns nothing
    call UNITSTAT_SetCamFollow(pid, on)
endfunction

private function UNITSTAT_OnCamFollowKey takes nothing returns nothing
    local player p = GetTriggerPlayer()
    local integer pid = GetPlayerId(p)
    call UNITSTAT_SetCamFollow(pid, not UNITSTAT_CamFollow[pid])
    if UNITSTAT_CamFollow[pid] then
        call WUI_Notice(p, 2.00, WUI_GOLD + "Camera follow: ON|r")
    else
        call WUI_Notice(p, 2.00, WUI_GOLD + "Camera follow: OFF|r")
    endif
    set p = null
endfunction

// Round end (WoS_Pick_Init): players on game slots drop the camera follow; observers keep it.
function UNITSTAT_CamFollowRoundEnd takes nothing returns nothing
    local integer pid = 0
    loop
        exitwhen pid >= 10
        if UNITSTAT_CamFollow[pid] then
            call UNITSTAT_SetCamFollow(pid, false)
            // Round cleanup releases the live camera, retaining the profile choice.
            set WUI_CamFollowPref[pid] = true
        endif
        set pid = pid + 1
    endloop
endfunction

private function UNITSTAT_OnAutoSelect takes nothing returns nothing
    local integer pid = GetPlayerId(GetTriggerPlayer())
    set WUI_AutoSelectHero[pid] = not UNITSTAT_AutoSelect[pid]
    call UNITSTAT_SetAutoSelect(pid, WUI_AutoSelectHero[pid])
    call WUI_ResetClickedButtonFocus()
endfunction

// Existing HUD tick consumes the saved-settings revision directly:
// voice, auto-selection mirror and local HUD mode.
function UNITSTAT_ApplySaved takes nothing returns nothing
    local integer i = 0
    local integer previousMode = WUI_HudMode
    loop
        exitwhen i >= bj_MAX_PLAYER_SLOTS
        set UNITSTAT_VoiceOn[i] = not WUI_VoiceOff[i]
        if i < 10 then
            call UNITSTAT_SetAutoSelect(i, WUI_AutoSelectHero[i])
            if WUI_CamFollowPending[i] then
                call UNITSTAT_SetCamFollow(i, WUI_CamFollowPref[i])
            endif
        endif
        set i = i + 1
    endloop
    if UNITSTAT_VoiceToggle != null then
        call WUI_SetToggleState(UNITSTAT_VoiceToggle, UNITSTAT_VoiceOn[GetPlayerId(GetLocalPlayer())])
    endif
    set WUI_HudMode = WUI_HudModeOf[GetPlayerId(GetLocalPlayer())]
    if UNITSTAT_ModeButton != null and previousMode != WUI_HudMode then
        call UNITSTAT_ApplyMode()
        call UNITSTAT_LayoutGold()
    endif
endfunction

// Synced setters for the Hotkeys menu (same state as the HUD toggles).
function UNITSTAT_SetVoiceFor takes integer pid, boolean on returns nothing
    set UNITSTAT_VoiceOn[pid] = on
    set WUI_VoiceOff[pid] = not on
    if UNITSTAT_VoiceToggle != null and GetLocalPlayer() == Player(pid) then
        call WUI_SetToggleState(UNITSTAT_VoiceToggle, on)
    endif
endfunction

function UNITSTAT_SetAutoSelectFor takes integer pid, boolean on returns nothing
    if pid < 0 or pid >= 10 then
        return
    endif
    set WUI_AutoSelectHero[pid] = on
    call UNITSTAT_SetAutoSelect(pid, on)
endfunction

function UNITSTAT_SetHudModeFor takes integer pid, integer mode returns nothing
    if mode < 1 or mode > 3 then
        return
    endif
    set WUI_HudModeOf[pid] = mode
    set WUI_ModeTouched[pid] = true
    if GetLocalPlayer() == Player(pid) and UNITSTAT_ModeButton != null then
        set WUI_HudMode = mode
        call UNITSTAT_ApplyMode()
        call UNITSTAT_LayoutGold()
    endif
endfunction

function UNITSTAT_VoiceOnOf takes integer pid returns boolean
    return UNITSTAT_VoiceOn[pid]
endfunction

private function UNITSTAT_OnVoiceToggle takes nothing returns nothing
    local integer pid = GetPlayerId(GetTriggerPlayer())
    set UNITSTAT_VoiceOn[pid] = not UNITSTAT_VoiceOn[pid]
    set WUI_VoiceOff[pid] = not UNITSTAT_VoiceOn[pid]
    if GetLocalPlayer() == GetTriggerPlayer() then
        call WUI_SetToggleState(UNITSTAT_VoiceToggle, UNITSTAT_VoiceOn[pid])
    endif
    call WUI_ResetClickedButtonFocus()
endfunction

// Geometry polling cannot retain a button's clicked/focused hover state.
// No networked mouse-enter/leave callback changes tooltip layout under the cursor.
private function UNITSTAT_PollHover takes nothing returns nothing
    local real left
    local integer i = 0
    local real x = BlzPixelToFrameX(BlzGetMouseScreenPosX())
    local real y = BlzPixelToFrameY(BlzGetMouseScreenPosY())
    local boolean readable = BlzFrameIsVisible(UNITSTAT_Root)
    set UNITSTAT_Hover = -1
    loop
        exitwhen i >= 18
        set left = UNITSTAT_WidgetLeft[i]
        // 14.12: the portrait level plate (6) moves with the right HUD part.
        if i == 6 then
            set left = left + WUI_HudShift
        elseif i != 7 then
            set left = left + WUI_HudLeft
        endif
        if ((i == 7 and WUI_InfoShown()) or (i != 7 and readable)) and UNITSTAT_WidgetWidth[i] > 0.0 and x >= left and x <= left + UNITSTAT_WidgetWidth[i] and y >= WUI_HudY(UNITSTAT_WidgetY[i]) - UNITSTAT_WidgetHeight[i] * 0.5 and y <= WUI_HudY(UNITSTAT_WidgetY[i]) + UNITSTAT_WidgetHeight[i] * 0.5 then
            set UNITSTAT_Hover = i
            exitwhen true
        endif
        set i = i + 1
    endloop
    call BlzFrameSetVisible(UNITSTAT_PortraitTip, UNITSTAT_Hover == 6)
    if UNITSTAT_Hover < 0 or UNITSTAT_Hover == 6 then
        call BlzFrameSetVisible(UNITSTAT_Tooltip, false)
    endif
endfunction

// Local presentation only: stat numbers every 2nd 0.125 s tick = 0.25 s (05.12, was 1 s);
// selection/mode/hover changes immediate.
private function UNITSTAT_ShouldRefreshStats takes unit u, integer unitType, integer mode, integer hover returns boolean
    local boolean forcedRefresh = u != UNITSTAT_StatsUnit or unitType != UNITSTAT_StatsType or mode != UNITSTAT_StatsMode or hover != UNITSTAT_StatsHover
    set UNITSTAT_StatsHover = hover
    set UNITSTAT_StatsTicks = IMaxBJ(0, UNITSTAT_StatsTicks - 1)
    if forcedRefresh or UNITSTAT_StatsTicks == 0 then
        set UNITSTAT_StatsUnit = u
        set UNITSTAT_StatsType = unitType
        set UNITSTAT_StatsMode = mode
        set UNITSTAT_StatsTicks = 2
        return true
    endif
    return false
endfunction

// Tooltip texts (UNITSTAT_Help) of the 0.125 s render are built only for the row
// under the cursor (UNITSTAT_PollHover runs first); the other rows only set values.
// Scan ability handles on the shared HUD clock, two roster slots per tick.
private function UNITSTAT_SampleAttackSpeed takes nothing returns nothing
    local integer first = UNITSTAT_AttackSpeedNext
    local integer i = first
    local unit u
    loop
        exitwhen i >= first + 2
        if i < 10 then
            set u = Hero[i]
        elseif i == 10 then
            set u = TestUnit
        else
            set u = TestAllyUnit
        endif
        set UNITSTAT_AttackSpeedUnit[i] = u
        if u != null and GetUnitTypeId(u) != 0 then
            set UNITSTAT_AttackSpeed[i] = GetAS(u)
        endif
        set i = i + 1
    endloop
    if i >= 12 or (i >= 10 and not TestMode) then
        set i = 0
    endif
    set UNITSTAT_AttackSpeedNext = i
    set u = null
endfunction

private function UNITSTAT_ReadAttackSpeed takes unit u returns real
    local integer slot = GetPlayerId(GetOwningPlayer(u))
    if TestMode then
        if u == TestUnit then
            set slot = 10
        elseif u == TestAllyUnit then
            set slot = 11
        endif
    endif
    if slot >= 0 and slot < 12 and UNITSTAT_AttackSpeedUnit[slot] == u then
        return UNITSTAT_AttackSpeed[slot]
    endif
    // Non-roster units still show the base interval plus agility.
    return BlzGetUnitAttackCooldown(u, 0) / (1.0 + RMinBJ(4.0, GetHeroAgi(u, true) * agi_as))
endfunction

private function UNITSTAT_Render takes unit selected, integer pid returns nothing
    local integer i = 0
    local integer heroType
    local boolean hero
    local boolean readable
    local boolean blocked
    local boolean refreshStats
    local real physRes
    local real magRes
    local real maximum
    local real value
    local string damage
    local string color
    set readable = selected != null
    if readable then
        set readable = IsPlayerAlly(GetOwningPlayer(selected), Player(pid)) or IsUnitVisible(selected, Player(pid))
    endif
    call WUI_Show(UNITSTAT_Root, readable)
    call WUI_ShowNativePortrait(readable)
    if readable then
        call WUI_SetPortraitInvisible(WUI_UnitHasInvisibility(selected))
        call WUI_SetPortraitSilenced(WUI_UnitSilenced(selected))
    else
        call WUI_SetPortraitInvisible(false)
        call WUI_SetPortraitSilenced(false)
    endif
    call WUI_ShowHeroIndicator(readable and selected == Hero[pid] and HeroSkill_HasLearnable(selected))
    call WUI_ShowNativeBuffs(readable)
    call UNITSTAT_UpdateGold(pid)
    call UNITSTAT_PollHover()
    if not readable then
        set UNITSTAT_StatsUnit = null
        if UNITSTAT_LastSelected != null then
            call WUI_LayoutCommands(false)
            set UNITSTAT_LastSelected = null
            set UNITSTAT_LastType = 0
        endif
        set UNITSTAT_Compact = false
        if UNITSTAT_Hover == 7 then
            call UNITSTAT_ShowTooltip(7)
        else
            call WUI_Show(UNITSTAT_Tooltip, false)
        endif
        set selected = null
        return
    endif
    set hero = IsUnitType(selected, UNIT_TYPE_HERO) or IsHeroUnitId(GetUnitTypeId(selected))
    set heroType = GetUnitTypeId(selected)
    if selected != UNITSTAT_LastSelected or heroType != UNITSTAT_LastType then
        call WUI_LayoutCommands(hero)
        // The engine may re-anchor the multi-selection buttons on a new selection.
        call WUI_PlaceGroupButtons()
        set UNITSTAT_LastSelected = selected
        set UNITSTAT_LastType = heroType
    endif
    set UNITSTAT_Compact = hero
    if UNITSTAT_VoiceOn[pid] then
        set UNITSTAT_Help[6] = "|cfff4f8fcClick: camera + voice|r"
    else
        set UNITSTAT_Help[6] = "|cfff4f8fcClick: camera|r"
    endif
    // Engine-drawn tooltip (no hover events: those made the cursor stutter).
    call WUI_SetText(UNITSTAT_PortraitTipText, UNITSTAT_Help[6])
    call WUI_Show(UNITSTAT_Lock, IsUnitPaused(selected))
    set refreshStats = UNITSTAT_ShouldRefreshStats(selected, heroType, WUI_HudMode, UNITSTAT_Hover)
    if refreshStats then
    // Outgoing damage bonus (same modifiers the damage system applies).
    set value = DamageCheckModifiers(selected, null, 100.00, 2) - 100.00
    call WUI_SetText(UNITSTAT_Value[8], UNITSTAT_Signed(value))
    if UNITSTAT_Hover == 8 then
        set UNITSTAT_Help[8] = "|cffff8a73PHYSICAL DAMAGE BONUS|r|n" + R2SW(value, 1, 2) + "%|nExtra physical damage dealt (items, buffs, passives)."
    endif
    set value = DamageCheckModifiers(selected, null, 100.00, 1) - 100.00
    call WUI_SetText(UNITSTAT_Value[9], UNITSTAT_Signed(value))
    if UNITSTAT_Hover == 9 then
        set UNITSTAT_Help[9] = "|cff7caefaMAGICAL DAMAGE BONUS|r|n" + R2SW(value, 1, 2) + "%|nExtra magical damage dealt (items, buffs, passives)."
    endif
    call WUI_Show(UNITSTAT_LevelBadge, hero)
    if hero then
        call WUI_SetText(UNITSTAT_Level, "|cff9aa0a8Lv|r |cfff0d690" + I2S(GetHeroLevel(selected)) + "|r")
    else
        call WUI_SetText(UNITSTAT_Level, "")
    endif
    if UNITSTAT_EngineDamage != null then
        set damage = BlzFrameGetText(UNITSTAT_EngineDamage)
    else
        set damage = R2SW(GetAttack(selected), 0, 0)
    endif
    call WUI_SetText(UNITSTAT_Value[0], WUI_AttackDamageText(selected, damage))
    if UNITSTAT_Hover == 0 then
        if BlzGetUnitWeaponIntegerField(selected, UNIT_WEAPON_IF_ATTACK_ATTACK_TYPE, 0) == 4 then
            set color = "|cff7caefaMagical|r"
        else
            set color = "|cffff8a73Physical|r"
        endif
        set UNITSTAT_Help[0] = "|cfff4f8fcATTACK|r|nDamage: " + WUI_AttackDamageText(selected, damage) + "|nAttack damage type: " + color + "|nEach point of the primary attribute|ngrants +1 Attack Damage."
    endif
    set blocked = GetUnitAbilityLevel(selected, 'Avul') > 0 and not CheckCoordsInRect(gg_rct_Base, GetUnitX(selected), GetUnitY(selected))
    set physRes = GetPhysRes(selected)
    set magRes = GetMagRes(selected)
    if blocked then
        call WUI_SetText(UNITSTAT_Value[1], "|cffff4040Invul|r")
        call WUI_SetText(UNITSTAT_Value[2], "|cffff4040Invul|r")
    else
        call WUI_SetText(UNITSTAT_Value[1], "|cffff8a83" + UNITSTAT_Pct(physRes) + "|r")
        call WUI_SetText(UNITSTAT_Value[2], "|cff7caefa" + UNITSTAT_Pct(magRes) + "|r")
    endif
    // Cap text follows WOS_RES_SUM_CAP (Systems1.j), the same constant DamageBlock uses.
    set UNITSTAT_Help[1] = "|cffff8a83PHYSICAL RESISTANCE|r|n" + R2SW(physRes, 0, 2) + "%|nArmor + item resistance add up.|nMax: " + R2SW(WOS_RES_SUM_CAP, 0, 0) + "%"
    set UNITSTAT_Help[2] = "|cff7caefaMAGICAL RESISTANCE|r|n" + R2SW(magRes, 0, 2) + "%|nIntelligence + item resistance add up.|nMax: " + R2SW(WOS_RES_SUM_CAP, 0, 0) + "%"
    // Attack speed / move speed / range rows (heroes and units alike).
    set value = UNITSTAT_ReadAttackSpeed(selected)
    call WUI_SetText(UNITSTAT_Value[10], "|cffe1e5eb" + R2SW(value, 0, 2) + "s|r")
    if UNITSTAT_Hover == 10 then
        set maximum = BlzGetUnitAttackCooldown(selected, 0)
        set color = ""
        if value > 0.0 then
            if maximum >= value then
                set color = "+"
            endif
            set color = "|nBonus speed: " + color + UNITSTAT_Pct(100.0 * (maximum / value - 1.0))
        endif
        set UNITSTAT_Help[10] = "|cffffb36bATTACK SPEED|r|nAttack interval: " + R2SW(value, 0, 2) + "s|nBase interval: " + R2SW(maximum, 0, 2) + "s" + color
    endif
    call WUI_SetText(UNITSTAT_Value[11], "|cffe1e5eb" + I2S(R2I(GetUnitMoveSpeed(selected))) + "|r")
    if UNITSTAT_Hover == 11 then
        set UNITSTAT_Help[11] = "|cff7cd67cMOVE SPEED|r|nCurrent: " + I2S(R2I(GetUnitMoveSpeed(selected))) + "|nBase: " + I2S(R2I(GetUnitDefaultMoveSpeed(selected))) + "|nBonus: " + I2S(R2I(GetUnitMoveSpeed(selected) - GetUnitDefaultMoveSpeed(selected)))
    endif
    call WUI_SetText(UNITSTAT_Value[12], "|cffe1e5eb" + I2S(R2I(BlzGetUnitWeaponRealField(selected, UNIT_WEAPON_RF_ATTACK_RANGE, 0))) + "|r")
    if UNITSTAT_Hover == 12 then
        set UNITSTAT_Help[12] = "|cff9fb0ffATTACK RANGE|r|n" + I2S(R2I(BlzGetUnitWeaponRealField(selected, UNIT_WEAPON_RF_ATTACK_RANGE, 0)))
    endif
    if WUI_HudMode == 3 then
        call UNITSTAT_UpdateColumnC(selected)
    endif
    set i = 3
    loop
        exitwhen i >= 6
        call WUI_Show(UNITSTAT_Widget[i], hero)
        // Checkpoint 28: gold underline under the primary attribute (as in the
        // hero pick). Primary: 1 STR, 3 AGI, 2 INT; widgets 3 STR, 4 AGI, 5 INT.
        if i == 3 then
            call WUI_Show(UNITSTAT_PrimaryMark[0], hero and BlzGetUnitIntegerField(selected, UNIT_IF_PRIMARY_ATTRIBUTE) == 1)
        elseif i == 4 then
            call WUI_Show(UNITSTAT_PrimaryMark[1], hero and BlzGetUnitIntegerField(selected, UNIT_IF_PRIMARY_ATTRIBUTE) == 3)
        else
            call WUI_Show(UNITSTAT_PrimaryMark[2], hero and BlzGetUnitIntegerField(selected, UNIT_IF_PRIMARY_ATTRIBUTE) == 2)
        endif
        if i == 3 then
            call WUI_SetText(UNITSTAT_Value[i], UNITSTAT_StatText(GetHeroStr(selected, true), GetHeroStr(selected, false), GetMainStatStr(selected)))
        elseif i == 4 then
            call WUI_SetText(UNITSTAT_Value[i], UNITSTAT_StatText(GetHeroAgi(selected, true), GetHeroAgi(selected, false), GetMainStatAgi(selected)))
        else
            call WUI_SetText(UNITSTAT_Value[i], UNITSTAT_StatText(GetHeroInt(selected, true), GetHeroInt(selected, false), GetMainStatInt(selected)))
        endif
        if UNITSTAT_Hover == i then
            set UNITSTAT_Help[i] = UNITSTAT_AttributeHelp(selected, i)
        endif
        set i = i + 1
    endloop
    endif
    set i = 0
    loop
        exitwhen i >= 2
        if i == 0 then
            set maximum = I2R(BlzGetUnitMaxHP(selected))
            set value = GetWidgetLife(selected)
            if refreshStats then
                call WUI_SetText(UNITSTAT_Regen[i], "+" + R2SW(GetHpRegen(selected), 0, 1))
            endif
        else
            set maximum = I2R(BlzGetUnitMaxMana(selected))
            set value = GetUnitState(selected, UNIT_STATE_MANA)
            if refreshStats then
                call WUI_SetText(UNITSTAT_Regen[i], "+" + R2SW(GetMpRegen(selected), 0, 1))
            endif
        endif
        call WUI_Show(UNITSTAT_Bar[i], maximum > 0.00)
        call WUI_Show(UNITSTAT_BarText[i], maximum > 0.00)
        call WUI_Show(UNITSTAT_Regen[i], maximum > 0.00)
        call WUI_SetValue(UNITSTAT_Bar[i], 100.00 * value / RMaxBJ(1.00, maximum))
        call WUI_SetText(UNITSTAT_BarText[i], I2S(R2I(value)) + " / " + I2S(R2I(maximum)))
        set i = i + 1
    endloop
    if UNITSTAT_Hover >= 0 and UNITSTAT_Hover != 6 then
        call UNITSTAT_ShowTooltip(UNITSTAT_Hover)
    endif
    set selected = null
endfunction

private function UNITSTAT_Update takes nothing returns nothing
    local integer i = 0
    local unit selected = null
    if UNITSTAT_SeenSettingsRevision != WUI_SettingsRevision then
        set UNITSTAT_SeenSettingsRevision = WUI_SettingsRevision
        call UNITSTAT_ApplySaved()
    endif
    call UNITSTAT_SampleAttackSpeed()
    // No retry of WUI_CacheGroupButtons here: the stock group panel is created only on the
    // client that multi-selects, so GetChild there allocated frame handles on one client (desync).
    loop
        exitwhen i >= bj_MAX_PLAYER_SLOTS
        if GetPlayerSlotState(Player(i)) == PLAYER_SLOT_STATE_PLAYING and GetPlayerController(Player(i)) == MAP_CONTROL_USER then
            // Local only: IsUnitSelected of another player is not in step between clients.
            if GetLocalPlayer() == Player(i) then
                set selected = UNITSTAT_ResolvePicked(i)
                call UNITSTAT_LayoutGold()
                call UNITSTAT_Render(selected, i)
            endif
        endif
        set i = i + 1
    endloop
    set selected = null
endfunction

private function UNITSTAT_DelayedInit takes nothing returns nothing
    local timer initTimer = GetExpiredTimer()
    call DestroyTimer(initTimer)
    call WUI_StartNativeLayout()
    call WUI_BindHeroIndicator(UNITSTAT_Widget[6])
    set UNITSTAT_EngineDamage = BlzGetFrameByName("InfoPanelIconValue", 0)
    call WUI_LayoutCommands(false)
    set UNITSTAT_UpdateTimer = CreateTimer()
    call TimerStart(UNITSTAT_UpdateTimer, 0.125, true, function UNITSTAT_Update)  // 05.12: was 0.20
    set initTimer = null
endfunction

private function UNITSTAT_CreateUI takes nothing returns nothing
    local trigger events = CreateTrigger()
    local trigger voiceClick = null
    local trigger camKey = null
    local framehandle back
    local integer i = 0
    local real y
    local timer initTimer = CreateTimer()
    // Checkpoint 26d: synced selection tracking for the portrait voice.
    set UNITSTAT_VoiceSelect = CreateTrigger()
    set UNITSTAT_VoiceDeselect = CreateTrigger()
    set i = 0
    loop
        exitwhen i >= bj_MAX_PLAYER_SLOTS
        call TriggerRegisterPlayerUnitEvent(UNITSTAT_VoiceSelect, Player(i), EVENT_PLAYER_UNIT_SELECTED, null)
        call TriggerRegisterPlayerUnitEvent(UNITSTAT_VoiceDeselect, Player(i), EVENT_PLAYER_UNIT_DESELECTED, null)
        set i = i + 1
    endloop
    call TriggerAddAction(UNITSTAT_VoiceSelect, function UNITSTAT_OnSelectVoice)
    call TriggerAddAction(UNITSTAT_VoiceDeselect, function UNITSTAT_OnDeselectVoice)
    set i = 0
    // The graphite chassis is native (WOSUI); this owner adds only presentation.
    set UNITSTAT_Root = WUI_Passive("WOSSelectedUnitHUD", WUI_GetRoot())
    // 14.12 UI Modern feedback 4: stats plate first (right of the minimap, drawn
    // .1335 + simple .068 / two .100 / three .142), the portrait right of it.
    set UNITSTAT_StatsBox = BlzCreateFrameByType("BACKDROP", "WOSStatsBox", UNITSTAT_Root, "", 0)
    call WUI_ThemeTexture(UNITSTAT_StatsBox, "UI\\WOS\\panel-soft.blp", 0, true)
    call BlzFrameSetAlpha(UNITSTAT_StatsBox, 150)
    call BlzFrameSetEnable(UNITSTAT_StatsBox, false)
    call WUI_PlaceShiftLeft(UNITSTAT_StatsBox, UNITSTAT_BOX_LEFT + UNITSTAT_BOX_TWO * 0.50, 0.0488, UNITSTAT_BOX_TWO, 0.072)
    set back = WUI_GoldFrame("WOSStatsBoxEdge", UNITSTAT_StatsBox, 0.0030, 0.0070)
    // Portrait: right HUD part (group 0, drawn .2465-.2965 with two columns), so
    // it follows the plate's right edge. Flush gold frame, level plate below it.
    set UNITSTAT_Widget[6] = WUI_Passive("WOSSelectedUnitIcon", UNITSTAT_Root)
    call BlzFrameSetEnable(UNITSTAT_Widget[6], true)
    // Checkpoint 25: portrait a little lower, level plate right under it,
    // the hero voice toggle above it.
    // 14.12 UI Modern feedback 3: back to a .050 portrait (fits under the toggle row).
    call WUI_PlaceShift(UNITSTAT_Widget[6], 0.3655, 0.0494, 0.050, 0.050)
    set UNITSTAT_Portrait = WUI_BindNativePortrait(UNITSTAT_Widget[6])
    set back = WUI_GoldFrame("WOSSelectedUnitBorder", UNITSTAT_Widget[6], 0.0045, 0.0090)
    set UNITSTAT_LevelBadge = BlzCreateFrameByType("BACKDROP", "WOSSelectedUnitLevelBadge", UNITSTAT_Root, "", 0)
    call WUI_PlaceShift(UNITSTAT_LevelBadge, 0.3655, 0.0108, 0.046, 0.013)
    // Lock + chains over the portrait while the unit is paused.
    set UNITSTAT_Lock = BlzCreateFrameByType("BACKDROP", "WOSSelectedUnitLock", UNITSTAT_Widget[6], "", 0)
    call BlzFrameSetAllPoints(UNITSTAT_Lock, UNITSTAT_Widget[6])
    call WUI_ThemeTexture(UNITSTAT_Lock, "UI\\WOS\\portrait-lock.blp", 0, true)
    // The native portrait is reparented into Widget[6]: a level-0 lock drew under it.
    call BlzFrameSetLevel(UNITSTAT_Lock, 21)
    call BlzFrameSetEnable(UNITSTAT_Lock, false)
    call BlzFrameSetVisible(UNITSTAT_Lock, false)
    call WUI_ThemeTexture(UNITSTAT_LevelBadge, "UI\\WOS\\badge.blp", 0, true)
    call BlzFrameSetEnable(UNITSTAT_LevelBadge, false)
    set UNITSTAT_Level = BlzCreateFrameByType("TEXT", "WOSSelectedUnitLevel", UNITSTAT_LevelBadge, "", 0)
    call BlzFrameSetAllPoints(UNITSTAT_Level, UNITSTAT_LevelBadge)
    call BlzFrameSetTextAlignment(UNITSTAT_Level, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
    call BlzFrameSetScale(UNITSTAT_Level, 0.80)
    call BlzFrameSetEnable(UNITSTAT_Level, false)
    // Stats plate (drawn): A .1365-.1885 | B .1925-.2305 | C .2345-.2725.
    // Checkpoint 25b: left: attack (full width),
    // resistances, attributes; right of ONE divider: damage bonuses, attack
    // speed, move speed and attack range.
    call UNITSTAT_WidgetCreate(0, "UI\\WOS\\icon-attack.blp", 0.2085, 0.0825, 0.086, events)
    // Resistances end at .1885 (drawn); damage bonuses sit to their right on the same
    // rows (physical above, magical below) behind a thin vertical divider.
    call UNITSTAT_WidgetCreate(1, "UI\\WOS\\icon-phys.blp", 0.1890, 0.0692, 0.047, events)
    call UNITSTAT_WidgetCreate(2, "UI\\WOS\\icon-magic.blp", 0.1890, 0.0559, 0.047, events)
    call UNITSTAT_WidgetCreate(8, "UI\\WOS\\icon-physdmg.blp", 0.2330, 0.0692, 0.038, events)
    call UNITSTAT_WidgetCreate(9, "UI\\WOS\\icon-magdmg.blp", 0.2330, 0.0559, 0.038, events)
    set UNITSTAT_DividerB = WUI_Divider("WOSStatColumnDivider", UNITSTAT_Root, 0.21325, 0.0425, 0.056, true)
    call WUI_PlaceShiftLeft(UNITSTAT_DividerB, 0.21325, 0.0425, 0.004, 0.056)
    // Column C (mode 3) occupies .2345-.2725 (drawn); the HUD to its right moves by
    // WUI_STATS_COLUMN while it is shown.
    set UNITSTAT_DividerC = WUI_Divider("WOSStatColumnDivider", UNITSTAT_Root, 0.2525, 0.0425, 0.056, true)
    call WUI_PlaceShiftLeft(UNITSTAT_DividerC, 0.2525, 0.0425, 0.004, 0.056)
    call UNITSTAT_WidgetCreate(13, "UI\\WOS\\icon-physpen.blp", 0.2720, 0.0692, 0.038, events)
    call UNITSTAT_WidgetCreate(14, "UI\\WOS\\icon-magpen.blp", 0.2720, 0.0559, 0.038, events)
    call UNITSTAT_WidgetCreate(15, "UI\\WOS\\icon-shieldpen.blp", 0.2720, 0.0426, 0.038, events)
    call UNITSTAT_WidgetCreate(16, "UI\\WOS\\icon-hpregen.blp", 0.2720, 0.0293, 0.038, events)
    call UNITSTAT_WidgetCreate(17, "UI\\WOS\\icon-mpregen.blp", 0.2720, 0.0160, 0.038, events)
    // Attribute rows: column A, under the resistances.
    call UNITSTAT_WidgetCreate(3, "UI\\WOS\\stat-str.blp", 0.1890, 0.0426, 0.047, events)
    call UNITSTAT_WidgetCreate(4, "UI\\WOS\\stat-agi.blp", 0.1890, 0.0293, 0.047, events)
    call UNITSTAT_WidgetCreate(5, "UI\\WOS\\stat-int.blp", 0.1890, 0.0160, 0.047, events)
    // Checkpoint 25: attack speed / move speed / attack range opposite the
    // attributes, behind a thin divider.
    call UNITSTAT_WidgetCreate(10, "UI\\WOS\\icon-attackspeed.blp", 0.2330, 0.0426, 0.038, events)
    call UNITSTAT_WidgetCreate(11, "UI\\WOS\\icon-movespeed.blp", 0.2330, 0.0293, 0.038, events)
    call UNITSTAT_WidgetCreate(12, "UI\\WOS\\icon-range.blp", 0.2330, 0.0160, 0.038, events)
    loop
        exitwhen i >= 3
        // Under the value's first digits; drawn inside the stat row button.
        set UNITSTAT_PrimaryMark[i] = BlzCreateFrameByType("BACKDROP", "WOSStatPrimaryMark", UNITSTAT_Widget[3 + i], "", i)
        call BlzFrameSetPoint(UNITSTAT_PrimaryMark[i], FRAMEPOINT_LEFT, UNITSTAT_Widget[3 + i], FRAMEPOINT_LEFT, 0.0140, -0.0060)
        call BlzFrameSetSize(UNITSTAT_PrimaryMark[i], 0.026, 0.0058)
        call BlzFrameSetLevel(UNITSTAT_PrimaryMark[i], 6)
        call WUI_ThemeTexture(UNITSTAT_PrimaryMark[i], "UI\\WOS\\stat-underline.blp", 0, true)
        call BlzFrameSetEnable(UNITSTAT_PrimaryMark[i], false)
        call BlzFrameSetVisible(UNITSTAT_PrimaryMark[i], false)
        set i = i + 1
    endloop
    set i = 0
    set UNITSTAT_PortraitClick = CreateTrigger()
    // Keep the native portrait unobstructed for spell targeting.
    // Camera/voice clicks live only on the separate level plate; hover still
    // covers only the level plate via the existing coordinate poll.
    set UNITSTAT_PortraitHit = BlzCreateFrameByType("BUTTON", "WOSPortraitHit", WUI_GetRoot(), "", 0)
    call WUI_PlaceShift(UNITSTAT_PortraitHit, 0.3655, 0.0108, 0.046, 0.013)
    set UNITSTAT_WidgetLeft[6] = 0.3425
    set UNITSTAT_WidgetY[6] = 0.0108
    set UNITSTAT_WidgetWidth[6] = 0.046
    set UNITSTAT_WidgetHeight[6] = 0.013
    call BlzFrameSetLevel(UNITSTAT_PortraitHit, 50)
    call BlzTriggerRegisterFrameEvent(UNITSTAT_PortraitClick, UNITSTAT_PortraitHit, FRAMEEVENT_CONTROL_CLICK)
    set UNITSTAT_PortraitTip = WUI_TooltipBox(WUI_GetRoot(), 0.112, 0.025)
    call BlzFrameSetPoint(UNITSTAT_PortraitTip, FRAMEPOINT_BOTTOM, UNITSTAT_PortraitHit, FRAMEPOINT_TOP, 0.000, 0.006)
    call BlzFrameSetLevel(UNITSTAT_PortraitTip, 60)
    set UNITSTAT_PortraitTipText = BlzCreateFrameByType("TEXT", "WOSPortraitTipText", UNITSTAT_PortraitTip, "", 0)
    // Checkpoint 26: more room between the frame top and the unit name.
    call BlzFrameSetPoint(UNITSTAT_PortraitTipText, FRAMEPOINT_TOPLEFT, UNITSTAT_PortraitTip, FRAMEPOINT_TOPLEFT, 0.007, -0.006)
    call BlzFrameSetSize(UNITSTAT_PortraitTipText, 0.098 / 0.80, 0.013 / 0.80)
    call BlzFrameSetScale(UNITSTAT_PortraitTipText, 0.80)
    call BlzFrameSetTextAlignment(UNITSTAT_PortraitTipText, TEXT_JUSTIFY_TOP, TEXT_JUSTIFY_CENTER)
    call BlzFrameSetEnable(UNITSTAT_PortraitTipText, false)
    call BlzFrameSetVisible(UNITSTAT_PortraitTip, false)
    call TriggerAddAction(UNITSTAT_PortraitClick, function UNITSTAT_OnPortraitClick)
    set UNITSTAT_VoiceToggle = WUI_ToggleButton("WOSVoiceToggle", 0.3515, 0.0875, 0.011, "UI\\WOS\\glyph-voice.blp")
    call WUI_PlaceShift(UNITSTAT_VoiceToggle, 0.3515, 0.0875, 0.011, 0.011)
    // Hero voice is on by default.
    set i = 0
    loop
        exitwhen i >= bj_MAX_PLAYER_SLOTS
        set UNITSTAT_VoiceOn[i] = true
        set i = i + 1
    endloop
    set i = 0
    call WUI_SetToggleState(UNITSTAT_VoiceToggle, true)
    set voiceClick = CreateTrigger()
    call BlzTriggerRegisterFrameEvent(voiceClick, UNITSTAT_VoiceToggle, FRAMEEVENT_CONTROL_CLICK)
    call TriggerAddAction(voiceClick, function UNITSTAT_OnVoiceToggle)
    set UNITSTAT_ModeButton = WUI_ToggleButton("WOSStatsMode", 0.3655, 0.0875, 0.011, "UI\\WOS\\glyph-cols2.blp")
    call WUI_RegisterHelpTarget(2, UNITSTAT_ModeButton)
    call WUI_PlaceShift(UNITSTAT_ModeButton, 0.3655, 0.0875, 0.011, 0.011)
    call WUI_TooltipSized(UNITSTAT_ModeButton, "|cfff4f8fcSTATS LAYOUT|r|nCycle through one, two or three columns of hero stats.", 0.190, 0.070, 0.007, 0.007, 0.018)
    set voiceClick = CreateTrigger()
    call BlzTriggerRegisterFrameEvent(voiceClick, UNITSTAT_ModeButton, FRAMEEVENT_CONTROL_CLICK)
    call TriggerAddAction(voiceClick, function UNITSTAT_OnModeClick)
    set UNITSTAT_AutoSelectToggle = WUI_ToggleButton("WOSAutoSelectHero", 0.3795, 0.0875, 0.011, "UI\\WOS\\glyph-hero-lock.blp")
    call WUI_PlaceShift(UNITSTAT_AutoSelectToggle, 0.3795, 0.0875, 0.011, 0.011)
    static if LIBRARY_WOSTestMinimalRuntime then
        call BlzFrameSetVisible(UNITSTAT_AutoSelectToggle, false)
    endif
    call WUI_Tooltip(UNITSTAT_AutoSelectToggle, "|cfff4f8fcAUTO SELECT HERO|r|nWhen enabled, selects your living hero every 0.25 sec. Click again to turn off.")
    call WUI_SetToggleState(UNITSTAT_AutoSelectToggle, UNITSTAT_AutoSelect[GetPlayerId(GetLocalPlayer())])
    set voiceClick = CreateTrigger()
    call BlzTriggerRegisterFrameEvent(voiceClick, UNITSTAT_AutoSelectToggle, FRAMEEVENT_CONTROL_CLICK)
    call TriggerAddAction(voiceClick, function UNITSTAT_OnAutoSelect)
    // 15.11b: camera follow toggle under the stock pause toggle, left of the MP bar (moves with the ability block).
    set UNITSTAT_CamFollowToggle = WUI_ToggleButton("WOSCamFollow", WUI_STOCK_PAUSE_X, WUI_CAM_FOLLOW_Y, WUI_STOCK_PAUSE_SIZE, "UI\\WOS\\glyph-camera.blp")
    call WUI_PlaceShift(UNITSTAT_CamFollowToggle, WUI_STOCK_PAUSE_X, WUI_CAM_FOLLOW_Y, WUI_STOCK_PAUSE_SIZE, WUI_STOCK_PAUSE_SIZE)
    static if LIBRARY_WOSTestMinimalRuntime then
        call BlzFrameSetVisible(UNITSTAT_CamFollowToggle, false)
    endif
    call WUI_Tooltip(UNITSTAT_CamFollowToggle, "|cfff4f8fcCAMERA FOLLOW|r|nWhen enabled, the camera always follows your selected unit. Turns off by itself at the end of a round (players only). Click again to turn off.")
    call WUI_SetToggleState(UNITSTAT_CamFollowToggle, UNITSTAT_CamFollow[GetPlayerId(GetLocalPlayer())])
    set voiceClick = CreateTrigger()
    call BlzTriggerRegisterFrameEvent(voiceClick, UNITSTAT_CamFollowToggle, FRAMEEVENT_CONTROL_CLICK)
    call TriggerAddAction(voiceClick, function UNITSTAT_OnCamFollow)
    // 05.12 v5: Camera Follow hotkey (default Y), rebound in Settings only.
    set camKey = CreateTrigger()
    call TriggerAddAction(camKey, function UNITSTAT_OnCamFollowKey)
    call WUI_RegisterHotkeyEx(WUI_HOTKEY_CAMFOLLOW, camKey, OSKEY_Y, "Y", false, WUI_HiddenHotkeyParent(), WUI_HiddenHotkeyParent(), false)
    set camKey = null
    call UNITSTAT_ApplyMode()
    set voiceClick = null
    // Vitals: two equal bars over the ability row (15.11b: .349-.615; .337-.348 = stock pause + camera toggles).
    // 14.12 UI Modern feedback 3: as wide as the tighter ability row, HP and MP pulled together.
    loop
        exitwhen i >= 2
        set y = 0.0850 - I2R(i) * 0.0120
        set back = BlzCreateFrameByType("BACKDROP", "WOSVitalsBack", UNITSTAT_Root, "", i)
        call WUI_PlaceShift(back, 0.5183, y, 0.225, 0.011)
        call WUI_ThemeTexture(back, "UI\\WOS\\bar-back.blp", 0, true)
        call BlzFrameSetEnable(back, false)
        if i == 0 then
            set UNITSTAT_Bar[i] = WUI_CreateFill("WOSVitalsHp", UNITSTAT_Root, 0.223, 0.009, 100.00, "UI\\WOS\\hp-dark.blp")
        else
            set UNITSTAT_Bar[i] = WUI_CreateFill("WOSVitalsMp", UNITSTAT_Root, 0.223, 0.009, 100.00, "UI\\WOS\\mp-dark.blp")
        endif
        call BlzFrameSetPoint(UNITSTAT_Bar[i], FRAMEPOINT_LEFT, back, FRAMEPOINT_LEFT, 0.001, 0.000)
        set back = WUI_GoldFrame("WOSVitalsEdge", back, 0.0030, 0.0000)
        set UNITSTAT_BarText[i] = UNITSTAT_Text("WOSVitalsNumber", UNITSTAT_Root, 0.5183, y, 0.160)
        call WUI_PlaceShift(UNITSTAT_BarText[i], 0.5183, y, 0.160, 0.012)
        call BlzFrameSetScale(UNITSTAT_BarText[i], 0.74)
        set UNITSTAT_Regen[i] = BlzCreateFrameByType("TEXT", "WOSVitalsRegen", UNITSTAT_Root, "", i)
        call BlzFrameSetPoint(UNITSTAT_Regen[i], FRAMEPOINT_RIGHT, back, FRAMEPOINT_RIGHT, -0.003, 0.00)
        call BlzFrameSetSize(UNITSTAT_Regen[i], 0.050, 0.011)
        call BlzFrameSetTextAlignment(UNITSTAT_Regen[i], TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_RIGHT)
        call BlzFrameSetScale(UNITSTAT_Regen[i], 0.68)
        call BlzFrameSetEnable(UNITSTAT_Regen[i], false)
        set i = i + 1
    endloop
    // Gold: top row of the right block (.697-.798).
    set UNITSTAT_Widget[7] = BlzCreateFrameByType("BUTTON", "WOSGoldHover", WUI_GetRoot(), "", 0)
    call WUI_RegisterPassiveFocus(UNITSTAT_Widget[7])
    call WUI_PlaceShift(UNITSTAT_Widget[7], 0.7795, 0.0795, 0.094, 0.020)
    set UNITSTAT_WidgetLeft[7] = 0.7325
    set UNITSTAT_WidgetY[7] = 0.0795
    set UNITSTAT_WidgetWidth[7] = 0.094
    set UNITSTAT_WidgetHeight[7] = 0.020
    set back = BlzCreateFrameByType("BACKDROP", "WOSGoldIcon", UNITSTAT_Widget[7], "", 0)
    set UNITSTAT_GoldIcon = back
    call BlzFrameSetPoint(back, FRAMEPOINT_LEFT, UNITSTAT_Widget[7], FRAMEPOINT_LEFT, 0.00175, 0.00)
    call BlzFrameSetSize(back, 0.010, 0.010)
    call WUI_ThemeTexture(back, "ReplaceableTextures\\WOSGold\\coin-256.blp", 0, true)
    call BlzFrameSetEnable(back, false)
    set UNITSTAT_Gold = UNITSTAT_Text("WOSGold", UNITSTAT_Widget[7], 0.7850, 0.0795, 0.070)
    call BlzFrameClearAllPoints(UNITSTAT_Gold)
    call BlzFrameSetPoint(UNITSTAT_Gold, FRAMEPOINT_RIGHT, UNITSTAT_Widget[7], FRAMEPOINT_RIGHT, -0.001, 0.00)
    call BlzFrameSetScale(UNITSTAT_Gold, 0.90)
    set UNITSTAT_Tooltip = WUI_Panel("WOSStatTooltip", WUI_GetRoot(), 0.225, 0.104)
    call BlzFrameSetEnable(UNITSTAT_Tooltip, false)
    call WUI_Place(UNITSTAT_Tooltip, 0.246, 0.179, 0.225, 0.104)
    // Checkpoint 23: same drawn-edge tooltip box as every other tooltip.
    set back = WUI_TooltipBox(UNITSTAT_Tooltip, 0.225, 0.104)
    call BlzFrameSetAllPoints(back, UNITSTAT_Tooltip)
    call BlzFrameSetVisible(back, true)
    call WUI_ThemeTexture(UNITSTAT_Tooltip, WUI_EMPTY_TEXTURE, 0, true)
    set UNITSTAT_TooltipText = UNITSTAT_Text("WOSStatTooltipText", UNITSTAT_Tooltip, 0.246, 0.179, 0.208)
    call BlzFrameSetSize(UNITSTAT_TooltipText, 0.208, 0.090)
    call BlzFrameSetTextAlignment(UNITSTAT_TooltipText, TEXT_JUSTIFY_TOP, TEXT_JUSTIFY_CENTER)
    call BlzFrameSetVisible(UNITSTAT_Tooltip, false)
    call BlzFrameSetVisible(UNITSTAT_Root, false)
    call UNITSTAT_CreateToolbar()
    call TimerStart(initTimer, 0.20, false, function UNITSTAT_DelayedInit)
    set events = null
    set back = null
    set initTimer = null
endfunction

// 14.12 UI Modern feedback 5: one fixed attack value for every hero (no random
// dice spread; the stats plate shows one number). Balance kept: the mean of the
// dice goes into the base damage and the dice become 1d1 (2d6: base + 6, +1).
// Synced: enter-map filter of every hero, illusions included (an illusion that
// already copies 1d1 is skipped).
private function UNITSTAT_FlattenAttack takes nothing returns boolean
    local unit u = GetFilterUnit()
    local integer dice
    local integer sides
    if IsUnitType(u, UNIT_TYPE_HERO) then
        set dice = BlzGetUnitDiceNumber(u, 0)
        set sides = BlzGetUnitDiceSides(u, 0)
        if dice > 0 and sides > 0 and (dice != 1 or sides != 1) then
            call BlzSetUnitBaseDamage(u, BlzGetUnitBaseDamage(u, 0) + (dice * (sides + 1) + 1) / 2 - 1, 0)
            call BlzSetUnitDiceNumber(u, 1, 0)
            call BlzSetUnitDiceSides(u, 1, 0)
        endif
    endif
    set u = null
    return false
endfunction

private function HeroUnitPanelStats_Init takes nothing returns nothing
    local trigger enter = CreateTrigger()
    local region world = CreateRegion()
    call RegionAddRect(world, GetWorldBounds())
    call TriggerRegisterEnterRegion(enter, world, Condition(function UNITSTAT_FlattenAttack))
    call WUI_OnReady(function UNITSTAT_CreateUI)
    set enter = null
    set world = null
endfunction

endlibrary
