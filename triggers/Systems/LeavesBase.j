globals
    integer SH_LeavesBase_REFILL_ROUND = StringHash("leavesbase refill round")
endglobals
function Trig_LeavesBase_Conditions takes nothing returns boolean
   return IsUnitType(GetLeavingUnit(),UNIT_TYPE_HERO) and IsUnitIllusion(GetLeavingUnit())== false
endfunction

function Trig_LeavesBase_Actions takes nothing returns nothing
local unit c = GetLeavingUnit()
local integer i = GetPlayerId(GetOwningPlayer(c))
call UnitRemoveAbility(c,'Avul')
call SetMpCurrent(c,888888)
call SetHpCurrent(c,888888)
if  atbase_cond[i] != null then 
call RemoveUnit(atbase_cond[i])
set atbase_cond[i] = null
    endif
call UnitResetCooldown(c)
// Round start (15.11), once per round: charge abilities (Toji E, Ainz Q, Frostnova Q, Crocodile E...) full;
// own resource stacks (Altair swords, Kenjaku curses) +33% of max, rounded up.
if LoadInteger(hs, GetHandleId(c), SH_LeavesBase_REFILL_ROUND) != CurrentRound + 1 then
call SaveInteger(hs, GetHandleId(c), SH_LeavesBase_REFILL_ROUND, CurrentRound + 1)
call SpellStacksFill(c)
// Each refill checks its own registration (no-op for other heroes; Kenjaku may be in another form).
static if LIBRARY_CrocodileSpells then
call CrocodileE_Fill(c)
endif
static if LIBRARY_AltairSpells then
call Altair_RoundRefill(c)
endif
static if LIBRARY_KenjakuSpells then
call KenjakuF_RoundRefill(c)
endif
endif
call KM_Cancel(c)
call UnitRemoveAbility(c,'BTLF')
set c = null
endfunction

//===========================================================================
function InitTrig_LeavesBase takes nothing returns nothing
    set gg_trg_LeavesBase = CreateTrigger(  )
    call TriggerRegisterLeaveRectSimple( gg_trg_LeavesBase, gg_rct_Base )
    call TriggerAddCondition( gg_trg_LeavesBase, Condition( function Trig_LeavesBase_Conditions ) )
    call TriggerAddAction( gg_trg_LeavesBase, function Trig_LeavesBase_Actions )
endfunction

