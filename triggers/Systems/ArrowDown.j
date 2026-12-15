function Trig_ArrowDown_Actions takes nothing returns nothing
    local integer i = GetPlayerId(GetTriggerPlayer())
    if TestMode == true then
        call RootUnit(Hero[i], Hero[i], 2)
    endif
    // 09.12e: VIP effects are picked in the UI window (STYLES -> Effects), no longer on the arrow keys.
endfunction


//===========================================================================
function InitTrig_ArrowDown takes nothing returns nothing
    local integer i = 0
    set gg_trg_ArrowDown = CreateTrigger()
    loop
    exitwhen i == 10 
    call TriggerRegisterPlayerKeyEventBJ( gg_trg_ArrowDown, Player(i), bj_KEYEVENTTYPE_DEPRESS, bj_KEYEVENTKEY_DOWN )
    set i = i + 1
    endloop
    call TriggerAddAction( gg_trg_ArrowDown, function Trig_ArrowDown_Actions )
endfunction

