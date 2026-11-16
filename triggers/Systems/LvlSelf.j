// Level dummies (LvlUpCheck lvl_6..lvl_35) are techtree requirements of F/G and
// swap abilities: a lower hero level locks them again.
function LvlSelf_DropLevelDummies takes unit d returns nothing
    local integer o = GetPlayerId(GetOwningPlayer(d))
    local integer k = GetHeroLevel(d)
    if o < 0 or o > 11 or Hero[o] != d then
        return
    endif
    if k < 6 and lvl_6[o] != null then
        call RemoveUnit(lvl_6[o])
        set lvl_6[o] = null
    endif
    if k < 10 and lvl_10[o] != null then
        call RemoveUnit(lvl_10[o])
        set lvl_10[o] = null
    endif
    if k < 12 and lvl_12[o] != null then
        call RemoveUnit(lvl_12[o])
        set lvl_12[o] = null
    endif
    if k < 25 and lvl_25[o] != null then
        call RemoveUnit(lvl_25[o])
        set lvl_25[o] = null
    endif
    if k < 35 and lvl_35[o] != null then
        call RemoveUnit(lvl_35[o])
        set lvl_35[o] = null
    endif
endfunction

function Trig_LvlSelf_Actions takes nothing returns nothing
   local real r = S2R(SubString(GetEventPlayerChatString(), 5,9))
   local unit d = null
  local  integer i = GetPlayerId(GetTriggerPlayer())
  if TestMode then 
  if HeroChosen[i] != null  then
   set d = HeroChosen[i]
   else
   set d = Hero[i]
   endif
   if r<GetHeroLevel(d) then
   call UnitStripHeroLevel(d,GetHeroLevel(d)-R2I(r))
   call LvlSelf_DropLevelDummies(d)
    else
   call  SetHeroLevel(d,R2I(r),true)
    endif
   // Ниже уровня требования навык снова закрыт, лишние уровни снимаются.
   call HeroSkill_ClampToLevel(d)
    endif
    set d = null
endfunction
//===========================================================================
function InitTrig_LvlSelf takes nothing returns nothing
    local trigger LvlSelf = CreateTrigger( )
    local integer i = 0
    loop
        exitwhen i == 13
        call TriggerRegisterPlayerChatEvent( LvlSelf, Player(i), "-lvl", false )
       set i = i + 1
    endloop
    call TriggerAddAction( LvlSelf, function Trig_LvlSelf_Actions )
    set LvlSelf = null
endfunction
