function hpsetActions takes nothing returns nothing
    local integer i = GetPlayerId(GetTriggerPlayer())
    local real r = S2R(SubString(GetEventPlayerChatString(), 4, 12))
    local unit u
    if TestMode == true then 
    //call BJDebugMsg(R2S(r))
    if r <= 1 then 
    set r = 1
    endif
    call SetUnitState(GetSelectedHeroForPlayer(GetTriggerPlayer()),UNIT_STATE_LIFE,r)
    endif
    set u = null
    set r = 0
endfunction
// TestMode: "-set hp X" / "-set mp X" sets MAXIMUM HP / MP of the selected hero
// (own hero or a test dummy) and fills it to the new maximum.
function hpsetMaxActions takes nothing returns nothing
    local string s = StringCase(GetEventPlayerChatString(), false)
    local unit u
    local integer value
    local real before
    if not TestMode or StringLength(s) < 9 then
        return
    endif
    set u = GetSelectedHeroForPlayer(GetTriggerPlayer())
    if u == null or IsUnitType(u, UNIT_TYPE_DEAD) then
        set u = null
        return
    endif
    set value = S2I(SubString(s, 8, StringLength(s)))
    if SubString(s, 0, 8) == "-set hp " then
        set value = IMaxBJ(1, value)
        call BlzSetUnitMaxHP(u, value)
        call SetUnitState(u, UNIT_STATE_LIFE, I2R(value))
        call DisplayTimedTextToPlayer(GetTriggerPlayer(), 0, 0, 3, GetUnitName(u) + ": max HP = " + I2S(value))
    elseif SubString(s, 0, 8) == "-set mp " then
        set value = IMaxBJ(0, value)
        set before = GetUnitState(u, UNIT_STATE_MANA)
        call BlzSetUnitMaxMana(u, value)
        call SetUnitState(u, UNIT_STATE_MANA, I2R(value))
        call GearManaScriptChange(u, before)
        call DisplayTimedTextToPlayer(GetTriggerPlayer(), 0, 0, 3, GetUnitName(u) + ": max MP = " + I2S(value))
    endif
    set u = null
endfunction
// 03.12: "-remove" deletes the selected test dummy (TestUnit_RemoveSelected, WoS_Pick_Init).
function hpsetRemoveActions takes nothing returns nothing
    call TestUnit_RemoveSelected(GetTriggerPlayer())
endfunction
// 03.12b: "-stopmusic" (any mode) toggles hero ability music (Ricardo T2 soundtrack) for the typing player only.
function hpsetStopMusicActions takes nothing returns nothing
    local player p = GetTriggerPlayer()
    local integer pid = GetPlayerId(p)
    set WOS_HeroMusicOff[pid] = not WOS_HeroMusicOff[pid]
    static if LIBRARY_RicardoSpells then
        call RicardoMusic_ApplyVolume()
    endif
    if WOS_HeroMusicOff[pid] then
        call DisplayTimedTextToPlayer(p, 0, 0, 4, "|cffffcc00-stopmusic:|r hero ability music is off for you (type again to turn it on).")
    else
        call DisplayTimedTextToPlayer(p, 0, 0, 4, "|cffffcc00-stopmusic:|r hero ability music is on.")
    endif
    set p = null
endfunction
//===========================================================================
function InitTrig_hpset takes nothing returns nothing
    local trigger hpset = CreateTrigger()
    local trigger maxset = CreateTrigger()
    local trigger removeset = CreateTrigger()
    local trigger musicset = CreateTrigger()
    local integer i = 0
    loop
        exitwhen i == 10
        call TriggerRegisterPlayerChatEvent(hpset, Player(i), "-hp", false)
        call TriggerRegisterPlayerChatEvent(maxset, Player(i), "-set ", false)
        call TriggerRegisterPlayerChatEvent(removeset, Player(i), "-remove", true)
        call TriggerRegisterPlayerChatEvent(musicset, Player(i), "-stopmusic", true)
        set i = i + 1
    endloop
    call TriggerAddAction(hpset, function hpsetActions)
    call TriggerAddAction(maxset, function hpsetMaxActions)
    call TriggerAddAction(removeset, function hpsetRemoveActions)
    set removeset = null
    call TriggerAddAction(musicset, function hpsetStopMusicActions)
    set musicset = null
    set hpset = null
    set maxset = null
endfunction


