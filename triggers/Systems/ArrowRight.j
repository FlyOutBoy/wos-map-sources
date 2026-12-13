globals
    // Hashed once at map load (was StringHash(...) on every call).
        integer SH_ArrowRight_DONAT_RIGHT = StringHash("donat right")
endglobals
function Trig_ArrowRight_Actions takes nothing returns nothing
    local player p = GetTriggerPlayer()
    local integer i = GetPlayerId(p)
    local integer id = Erza_ID

    if TestMode == true then
        call TestUnit_ToggleHeroPicker(p, TestUnitPickAlly)
    endif

    // 09.12e: VIP effects are picked in the UI window (STYLES -> Effects), no longer on the arrow keys.
    set p = null
endfunction

//===========================================================================
function InitTrig_ArrowRight takes nothing returns nothing
    local integer i = 0
    set gg_trg_ArrowRight = CreateTrigger()
    loop
        exitwhen i == 10
        call TriggerRegisterPlayerKeyEventBJ(gg_trg_ArrowRight, Player(i), bj_KEYEVENTTYPE_DEPRESS, bj_KEYEVENTKEY_RIGHT)
        set i = i + 1
    endloop
    call TriggerAddAction(gg_trg_ArrowRight, function Trig_ArrowRight_Actions)
endfunction

