function Trig_TestUnit_Actions takes nothing returns nothing
    local player p = GetTriggerPlayer()
    local unit selected = GetTriggerUnit()
    local integer pid = GetPlayerId(p)
    local integer owner

    // Запоминаем только собственного героя либо один из двух тестовых героев.
    if IsUnitType(selected, UNIT_TYPE_HERO) and (GetOwningPlayer(selected) == p or TestUnit_IsDummy(selected)) then
        set HeroChosen[pid] = selected
        if TestUnit_IsDummy(selected) then
            set owner = GetPlayerId(GetOwningPlayer(selected))
            if TestDummyController[owner] != p then
                call TestUnit_ConfigureControl(p, owner, TestDummyMode[owner] == TestUnitPickAlly)
            endif
        endif
    else
        set HeroChosen[pid] = Hero[pid]
    endif

    set selected = null
    set p = null
endfunction

//===========================================================================
function InitTrig_TestUnit takes nothing returns nothing
    set gg_trg_TestUnit = CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_TestUnit, EVENT_PLAYER_UNIT_SELECTED)
    call TriggerAddAction(gg_trg_TestUnit, function Trig_TestUnit_Actions)
endfunction
