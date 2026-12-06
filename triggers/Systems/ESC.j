globals
    // Hashed once at map load (was StringHash(...) on every call).
        integer SH_ESC_KENJAKU_STACKS = StringHash("Kenjaku Stacks")
endglobals
function Trig_ESC_ACT takes nothing returns nothing
    local player p = GetTriggerPlayer()
    local integer pid = GetPlayerId(p)
    local integer stacks = 0
    local unit selected = GetSelectedHeroForPlayer(p)

    // A dead hero cannot stay selected: Test ESC still revives the own (or test) hero.
    if selected == null and TestMode then
        if pid < 10 and Hero[pid] != null and IsUnitType(Hero[pid], UNIT_TYPE_DEAD) then
            set selected = Hero[pid]
        elseif TestUnit != null and IsUnitType(TestUnit, UNIT_TYPE_DEAD) then
            set selected = TestUnit
        else
            // Extra dummies: the first dead one this player controls.
            loop
                exitwhen stacks >= 10 or selected != null
                if TestDummyMode[stacks] != 0 and TestDummyController[stacks] == p and Hero[stacks] != null and IsUnitType(Hero[stacks], UNIT_TYPE_DEAD) then
                    set selected = Hero[stacks]
                endif
                set stacks = stacks + 1
            endloop
            set stacks = 0
        endif
    endif
    if selected == null then
        if GetLocalPlayer() == p then
            call ClearTextMessages()
        endif
        set p = null
        return
    endif
if GetLocalPlayer() == p then
            call ClearTextMessages()
        endif
    if TestMode == true then
        if GetUnitTypeId(selected) == Kenjaku_ID then
            set stacks = LoadInteger(hs, GetHandleId(selected), SH_ESC_KENJAKU_STACKS)
            call SaveInteger(hs, GetHandleId(selected), SH_ESC_KENJAKU_STACKS, stacks + 2)
        endif

        

        call ReviveHero(selected, GetUnitX(selected), GetUnitY(selected), false)
        call SetHpCurrent(selected, 9999999)
        call SpellStacksResetForEscape(selected)
        static if LIBRARY_AltairSpells then
            if GetUnitTypeId(selected) == Altair_ID then
                call Altair_ResetForTest(selected)
            endif
        endif
        static if LIBRARY_NahidaSpells then
            if GetUnitTypeId(selected) == Nahida_ID then
                call Nahida_ResetForTest(selected)
            endif
        endif
        if GetUnitTypeId(selected) != Toji_ID then
            call SetMpCurrent(selected, 999999)
        endif
        call UnitResetCooldown(selected)
        call SetPlayerState(p, PLAYER_STATE_RESOURCE_GOLD, 999999)
    endif

    set selected = null
    set p = null
endfunction

//===========================================================================
function InitTrig_ESC takes nothing returns nothing
    local integer i = 0
    local trigger trg2 = CreateTrigger()
    loop
        exitwhen i == 12
        call TriggerRegisterPlayerEvent(trg2, Player(i), EVENT_PLAYER_END_CINEMATIC)
        set i = i + 1
    endloop
    call TriggerAddAction(trg2, function Trig_ESC_ACT)
    set trg2 = null
endfunction

