globals
    // Hashed once at map load (was StringHash(...) on every call).
        integer SH_ArrowUp_DONAT_UP = StringHash("donat up")
endglobals
globals
    effect array AttachDonat1
    effect array AttachDonat2
    effect array AttachDonat3
    effect array AttachDonat4
    hashtable CloneVisualCache = InitHashtable()
    integer array ActiveDonatType
    integer array ActiveDonatVariant
    integer array HeroCloneRevision
endglobals
function Trig_ArrowUp_Actions takes nothing returns nothing
    local integer i = GetPlayerId(GetTriggerPlayer())
    local integer id = 0
    if TestMode == true then
        call StunUnit(Hero[i], Hero[i], 2)
    endif
    // 09.12e: VIP effects are picked in the UI window (STYLES -> Effects), no longer on the arrow keys.
endfunction


//===========================================================================
function InitTrig_ArrowUp takes nothing returns nothing
    local integer i = 0
    set gg_trg_ArrowUp = CreateTrigger()
    loop
    exitwhen i == 10 
    call TriggerRegisterPlayerKeyEventBJ( gg_trg_ArrowUp, Player(i), bj_KEYEVENTTYPE_DEPRESS, bj_KEYEVENTKEY_UP )
    set i = i + 1
    endloop
    call TriggerAddAction( gg_trg_ArrowUp, function Trig_ArrowUp_Actions )
endfunction

