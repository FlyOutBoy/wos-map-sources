function Trig_sukuna_spawn_Actions takes nothing returns nothing
   local real r = S2R(SubString(GetEventPlayerChatString(), 5,9))
  local  integer i = GetPlayerId(GetTriggerPlayer())
  if TestMode then
 call SukunaEnd()
 endif
endfunction
// -train (TEST): поезда выезжают сразу, как в конце раунда (RoundEnd TrainStart).
function Trig_train_spawn_Actions takes nothing returns nothing
    if TestMode then
        call TrainStart()
    endif
endfunction
// -trainwarn (TEST, 09.12e): 10 s train warning under Train kills, then the trains leave.
globals
    integer TrainWarnTestLeft = 0
    timer TrainWarnTestTimer = null
endglobals
function Trig_trainwarn_Step takes nothing returns nothing
    if TrainWarnTestLeft <= 0 then
        call PauseTimer(TrainWarnTestTimer)
        call TrainStart()
        return
    endif
    call WOS_TrainWarnTick(TrainWarnTestLeft)
    set TrainWarnTestLeft = TrainWarnTestLeft - 1
endfunction
function Trig_trainwarn_Actions takes nothing returns nothing
    if TestMode and TrainWarnTestLeft <= 0 then
        set TrainWarnTestLeft = 10
        if TrainWarnTestTimer == null then
            set TrainWarnTestTimer = CreateTimer()
        endif
        call Trig_trainwarn_Step()
        call TimerStart(TrainWarnTestTimer, 1.0, true, function Trig_trainwarn_Step)
    endif
endfunction
//===========================================================================
function InitTrig_sukuna_spawn takes nothing returns nothing
    local trigger LvlSelf = CreateTrigger( )
    local integer i = 0
    loop
        exitwhen i == 13
        call TriggerRegisterPlayerChatEvent( LvlSelf, Player(i), "-sukuna", true )
       set i = i + 1
    endloop
    call TriggerAddAction( LvlSelf, function Trig_sukuna_spawn_Actions )
    set LvlSelf = CreateTrigger( )
    set i = 0
    loop
        exitwhen i == 13
        call TriggerRegisterPlayerChatEvent( LvlSelf, Player(i), "-train", true )
        set i = i + 1
    endloop
    call TriggerAddAction( LvlSelf, function Trig_train_spawn_Actions )
    set LvlSelf = CreateTrigger( )
    set i = 0
    loop
        exitwhen i == 13
        call TriggerRegisterPlayerChatEvent( LvlSelf, Player(i), "-trainwarn", true )
        set i = i + 1
    endloop
    call TriggerAddAction( LvlSelf, function Trig_trainwarn_Actions )
    set LvlSelf = null
endfunction
