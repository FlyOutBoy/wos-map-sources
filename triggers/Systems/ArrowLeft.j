globals
    // Hashed once at map load (was StringHash(...) on every call).
        integer SH_ArrowLeft_DONAT_LEFT = StringHash("donat left")
endglobals
function Trig_ArrowLeft_Actions takes nothing returns nothing
    local player p = GetTriggerPlayer()
    local integer i = GetPlayerId(p)
    local integer id = 'Hblm'

    if TestMode == true then
        call TestUnit_ToggleHeroPicker(p, TestUnitPickEnemy)
    endif

    // 09.12e: VIP effects are picked in the UI window (STYLES -> Effects), no longer on the arrow keys.
    set p = null
endfunction

//===========================================================================
function InitTrig_ArrowLeft takes nothing returns nothing
    local integer i = 0
    set gg_trg_ArrowLeft = CreateTrigger()
    loop
        exitwhen i == 10
        call TriggerRegisterPlayerKeyEventBJ(gg_trg_ArrowLeft, Player(i), bj_KEYEVENTTYPE_DEPRESS, bj_KEYEVENTKEY_LEFT)
        set i = i + 1
    endloop
    call TriggerAddAction(gg_trg_ArrowLeft, function Trig_ArrowLeft_Actions)
endfunction

