globals
    // Hashed once at map load (was StringHash(...) on every call).
        integer SH_CastCheck_AHK_PIDOR = StringHash("ahk pidor")
        integer SH_CastCheck_HARI_G_3 = StringHash("hari g 3")
        integer SH_CastCheck_MANA_FIX_ABILITY = StringHash("mana fix ability")
        integer SH_CastCheck_MANA_FIX_BEFORE = StringHash("mana fix before")
        integer SH_CastCheck_MANA_FIX_COST = StringHash("mana fix cost")
        integer SH_CastCheck_MANA_FIX_SLOT = StringHash("mana fix slot")
        integer SH_CastCheck_MORPH_T = StringHash("morph t")
endglobals
globals 
real ahk_delay = 0.06
endglobals
globals
    integer ManaFixCount = 0
    boolean ManaFixListenerOn = false
    unit array ManaFixUnit
    real array ManaFixCost
    real array ManaFixBefore
    integer array ManaFixTicks
endglobals

function ManaFix_ClearSnapshot takes unit c returns nothing
    local integer h = GetHandleId(c)
    call RemoveSavedInteger(hs,h,SH_CastCheck_MANA_FIX_ABILITY)
    call RemoveSavedInteger(hs,h,SH_CastCheck_MANA_FIX_COST)
    call RemoveSavedReal(hs,h,SH_CastCheck_MANA_FIX_BEFORE)
endfunction

// SPELL_CAST is after preparation, immediately before the native payment.
// CHANNEL is too early: mana can regenerate during a long cast point.
function ManaFix_Snapshot takes nothing returns boolean
    local unit c = GetSpellAbilityUnit()
    local integer id = GetSpellAbilityId()
    local integer level
    local integer cost = 0
    if not IsUnitType(c,UNIT_TYPE_HERO) then
        set c = null
        return false
    endif
    set level = GetUnitAbilityLevel(c,id)-1
    call ManaFix_ClearSnapshot(c)
    if level >= 0 then
        set cost = BlzGetAbilityIntegerLevelField(GetSpellAbility(),ABILITY_ILF_MANA_COST,level)
        if cost > 0 then
            call SaveInteger(hs,GetHandleId(c),SH_CastCheck_MANA_FIX_ABILITY,id)
            call SaveInteger(hs,GetHandleId(c),SH_CastCheck_MANA_FIX_COST,cost)
            call SaveReal(hs,GetHandleId(c),SH_CastCheck_MANA_FIX_BEFORE,GetUnitState(c,UNIT_STATE_MANA))
        endif
    endif
    set c = null
    return false
endfunction

function ManaFix_EndCast takes nothing returns boolean
    call ManaFix_ClearSnapshot(GetSpellAbilityUnit())
    return false
endfunction

function ManaFix_ObserveScripts takes unit c, integer slot returns nothing
    set ManaFixBefore[slot] = ManaFixBefore[slot]+LoadReal(hs,GetHandleId(c),SH_MANA_FIX_SCRIPT_DELTA)
    call RemoveSavedReal(hs,GetHandleId(c),SH_MANA_FIX_SCRIPT_DELTA)
endfunction

function ManaFix_Check takes nothing returns boolean
    local integer i = ManaFixCount
    local integer last
    local unit c
    local real mana
    local real spent
    local real missing
    loop
        exitwhen i <= 0
        set ManaFixTicks[i] = ManaFixTicks[i]-1
        if ManaFixTicks[i] <= 0 then
            set c = ManaFixUnit[i]
            call ManaFix_ObserveScripts(c,i)
            if GetUnitTypeId(c) != 0 and GetWidgetLife(c) > 0.405 then
                set mana = GetUnitState(c,UNIT_STATE_MANA)
                set spent = RMaxBJ(0.0,ManaFixBefore[i]-mana)
                set missing = RMaxBJ(0.0,ManaFixCost[i]-spent)
                // Allow one mana of regen/float noise after a delayed payment.
                if spent > 0.01 and missing <= 1.00 then
                    set missing = 0.0
                endif
                // Never charge more than the unpaid cost, even after mana gain.
                if missing > 0.01 then
                    call SetUnitState(c,UNIT_STATE_MANA,RMaxBJ(0.0,mana-missing))
                endif
            endif
            call GearManaFloorApply(c)
            call RemoveSavedInteger(hs,GetHandleId(c),SH_CastCheck_MANA_FIX_SLOT)
            call RemoveSavedReal(hs,GetHandleId(c),SH_MANA_FIX_SCRIPT_DELTA)
            set last = ManaFixCount
            if i != last then
                set ManaFixUnit[i] = ManaFixUnit[last]
                set ManaFixCost[i] = ManaFixCost[last]
                set ManaFixBefore[i] = ManaFixBefore[last]
                set ManaFixTicks[i] = ManaFixTicks[last]
                call SaveInteger(hs,GetHandleId(ManaFixUnit[i]),SH_CastCheck_MANA_FIX_SLOT,i)
            endif
            set ManaFixUnit[last] = null
            set ManaFixCost[last] = 0.0
            set ManaFixBefore[last] = 0.0
            set ManaFixTicks[last] = 0
            set ManaFixCount = last-1
            if ManaFixCount == 0 then
                call GearTimer03Release()
            endif
        endif
        set i = i-1
    endloop
    set c = null
    return false
endfunction

// Called at SPELL_EFFECT, before ItemsCast and all hero handlers/refunds.
function ManaFix_Add takes unit c, integer id returns nothing
    local integer h = GetHandleId(c)
    local integer slot = LoadInteger(hs,h,SH_CastCheck_MANA_FIX_SLOT)
    local real mana = GetUnitState(c,UNIT_STATE_MANA)
    local real cost
    local real spent
    local real missing
    if slot > 0 then
        call ManaFix_ObserveScripts(c,slot)
    endif
    if LoadInteger(hs,h,SH_CastCheck_MANA_FIX_ABILITY) != id then
        return
    endif
    set cost = I2R(LoadInteger(hs,h,SH_CastCheck_MANA_FIX_COST))
    set spent = RMaxBJ(0.0,LoadReal(hs,h,SH_CastCheck_MANA_FIX_BEFORE)-mana)
    call ManaFix_ClearSnapshot(c)
    if slot > 0 then
        // Payment of another spell cannot also pay an earlier missing cost.
        set ManaFixCost[slot] = RMaxBJ(0.0,ManaFixCost[slot]-RMaxBJ(0.0,ManaFixBefore[slot]-spent-mana))
        set ManaFixBefore[slot] = mana
    endif
    set missing = RMaxBJ(0.0,cost-spent)
    if missing <= 0.01 then
        return
    endif
    if slot == 0 then
        set ManaFixCount = ManaFixCount+1
        set slot = ManaFixCount
        set ManaFixUnit[slot] = c
        set ManaFixCost[slot] = 0.0
        set ManaFixBefore[slot] = mana
        call RemoveSavedReal(hs,h,SH_MANA_FIX_SCRIPT_DELTA)
        call SaveInteger(hs,h,SH_CastCheck_MANA_FIX_SLOT,slot)
        if not ManaFixListenerOn then
            set ManaFixListenerOn = true
            call TriggerAddCondition(GearTimer03Listeners,Condition(function ManaFix_Check))
        endif
        if ManaFixCount == 1 then
            call GearTimer03Acquire()
        endif
    endif
    set ManaFixCost[slot] = ManaFixCost[slot]+missing
    // Two boundaries ensure at least 0.03 s even when added just before a tick.
    set ManaFixTicks[slot] = 2
endfunction

function ManaFix_AfterEffects takes unit c, real before, real scriptedBefore returns nothing
    local integer slot = LoadInteger(hs,GetHandleId(c),SH_CastCheck_MANA_FIX_SLOT)
    if slot > 0 then
        // Preserve synchronous ability refunds and scripted costs.
        set ManaFixBefore[slot] = ManaFixBefore[slot]+GetUnitState(c,UNIT_STATE_MANA)-before-(LoadReal(hs,GetHandleId(c),SH_MANA_FIX_SCRIPT_DELTA)-scriptedBefore)
    endif
endfunction
function DisableMoveRoot takes unit c, integer id returns boolean
local boolean b = true
local integer idc = GetUnitTypeId(c)
if GearCCProtected(c) then
    return true
endif
if GetUnitAbilityLevel(c,'BEer') > 0 then
if id == 'A01B' or id == 'A076' or id == 'A00Y' or id == UraharaSetEvolved_Abi_ID or id == HiraishinEvolved_Abi_ID or id == IncursioEvolved_Abi_ID or id == OkarunQ_ID or id == GojoRQ_ID or id == Erza4W_Start or id == Erza5E_ID or id == Erza7W_ID then 
 set b = false
endif
if id == KyorakuW_ID then 
if GetHeroLevel(c)<35 then
set b = false
endif
endif
if id == TomiokaW_ID or id == AlterSaberQ_ID or id == Erza1W_ID or id == Erza1Q_ID or id == Erza2E_ID or id == Erza2R_ID or id == KyorakuQ_ID or id == InoriF_ID or id == MilimQ_ID or id == MilimW_ID then 
 set b = false
endif
if id == TsunaQ_ID or id == TsunaQ2_ID or id == TakeshiQ_ID or id == TakeshiE_ID or id == TakeshiGQ_ID  or id == DarkShikiQ_ID or id == KiritoQ_ID or id == KiritoF_ID or id == KiritoR2_ID  then 
 set b = false
endif
if id == DarkShikiQ2_ID or id == Erza4W_ID or id == RimuruW2_ID or id == AstaW2_ID or id == AstaW_ID  or id == TojiE_ID or id == AstaE_ID or id == BarraganE2_ID or id == StarrkE2_ID  then 
 set b = false
endif
if (id == BambiettaW_ID and LoadInteger(hs, GetHandleId(GetOwningPlayer(c)), SH_CastCheck_MORPH_T) > 0) then 
 set b = false
endif
if idc == Raiden_ID then
if id == RaidenQ_ID  then
set b = false
endif

endif
static if LIBRARY_AltairSpells then
if id == AltairSQ_ID then
set b = false
endif
endif
static if LIBRARY_CrocodileSpells then
if id == CrocodileE_ID then
set b = false
endif
endif
static if LIBRARY_RicardoSpells then
if id == RicardoW_ID then // 03.12: рывок W нельзя нажать в руте
set b = false
endif
endif
static if LIBRARY_ChenSpells then
if id == ChenQ_ID or ChenAir_IsFollowup(id) or id == ChenW_ID or id == ChenW2_ID or id == ChenE_ID then // 06.12: рывки Ch'en W/W2/E нельзя нажать в руте
set b = false
endif
endif


 endif
 return b
endfunction
// Refund of a cancelled cast: only the mana the engine really took since the
// SPELL_CAST snapshot, never more than the cost (no free mana when the patched
// engine skipped the payment).
function CastCancel_Refund takes unit c, integer id returns nothing
    local integer h = GetHandleId(c)
    local real paid
    if LoadInteger(hs,h,SH_CastCheck_MANA_FIX_ABILITY) == id then
        set paid = RMinBJ(I2R(LoadInteger(hs,h,SH_CastCheck_MANA_FIX_COST)),LoadReal(hs,h,SH_CastCheck_MANA_FIX_BEFORE)-GetUnitState(c,UNIT_STATE_MANA))
        if paid > 0.01 then
            call MyAddMana(c,paid,0.03)
        endif
    endif
    call ManaFix_ClearSnapshot(c)
endfunction
// SPELL_CAST comes before the native mana payment and cooldown: a rooted
// movement cast is cancelled here, so nothing is spent. The SPELL_EFFECT
// branch in CastHero_Conditions stays as a refunding fallback.
function RootCancel_OnCast takes nothing returns boolean
    local unit c = GetSpellAbilityUnit()
    if IsUnitType(c,UNIT_TYPE_HERO) and GetUnitAbilityLevel(c,'BEer') > 0 and not IsUnitPaused(c) and not DisableMoveRoot(c,GetSpellAbilityId()) then
        call PauseUnit(c,true)
        call IssueImmediateOrder(c,"stop")
        call PauseUnit(c,false)
        if IntegerCdKey(c, SH_ICD_CANCEL_TOOLTIP,3) then
            call DisplayTimedTextToPlayer(GetOwningPlayer(c),0,0,0.01,"|c00FF0000Can't use this ability while rooted!|r")
        endif
    endif
    static if LIBRARY_AltairSpells then
    // Altair T relocation: only inside the Arena, otherwise cancelled before mana/cooldown.
    if GetSpellAbilityId() == AltairT2_ID and GetUnitTypeId(c) == Altair_ID and AltairT_RelocateBlocked(c,GetSpellTargetX(),GetSpellTargetY()) then
        call PauseUnit(c,true)
        call IssueImmediateOrder(c,"stop")
        call PauseUnit(c,false)
        if IntegerCdKey(c, SH_ICD_CANCEL_TOOLTIP,3) then
            call DisplayTimedTextToPlayer(GetOwningPlayer(c),0,0,0.01,"|c00FF0000The portal can only be moved inside the Arena!|r")
        endif
    endif
    endif
    static if LIBRARY_NahidaSpells then
    // Nahida W pressed again while Tri-Karma is spinning: end it early, the cast itself is cancelled (no mana / cooldown).
    if GetSpellAbilityId() == NahidaW_ID and GetUnitTypeId(c) == Nahida_ID and NahidaW_Stop(c) then
        call PauseUnit(c,true)
        call IssueImmediateOrder(c,"stop")
        call PauseUnit(c,false)
    endif
    // Nahida E / G: allies only. An enemy target is cancelled before mana / cooldown.
    if (GetSpellAbilityId() == NahidaE_ID or GetSpellAbilityId() == NahidaG_ID) and GetUnitTypeId(c) == Nahida_ID and GetSpellTargetUnit() != null and not IsUnitAlly(GetSpellTargetUnit(),GetOwningPlayer(c)) then
        call PauseUnit(c,true)
        call IssueImmediateOrder(c,"stop")
        call PauseUnit(c,false)
        if IntegerCdKey(c, SH_ICD_CANCEL_TOOLTIP,3) then
            call DisplayTimedTextToPlayer(GetOwningPlayer(c),0,0,0.01,"|c00FF0000Can only target an ally!|r")
        endif
    endif
    endif
    set c = null
    return false
endfunction
function SpellExtension takes unit c, integer id returns boolean
local integer check = 0
if GetUnitTypeId(c) == Kenjaku_ID and id == KenjakuG_ID then
set check = 1
endif
if GetUnitTypeId(c) == Patriot_ID and id == PatriotE_ID then
set check = 1
endif
// Alter Saber toggles are available in base.
if id == AlterSaberF_ID or id == AlterSaberF_Active_ID or id == AlterSaberG_On_ID or id == AlterSaberG_Off_ID then
set check = 1
endif
if id == 'A0BZ' then
set check = 1
endif
if id == 'A0FD' or  id == 'A0G1' or  id == 'A0G0' then
set check = 1
endif
if GetUnitTypeId(c) == Inori_ID and id == InoriG_ID then
set check = 1
endif
if GetUnitTypeId(c) == Takeshi_ID and id == TakeshiF_ID then
set check = 1
endif
if GetUnitTypeId(c) == Rimuru_ID and id == RimuruG3_ID then
set check = 1
endif
// Altair G / SG (form switch) can be pressed on the base (15.11).
static if LIBRARY_AltairSpells then
if GetUnitTypeId(c) == Altair_ID and (id == AltairG_ID or id == AltairSG_ID) then
set check = 1
endif
endif
return check == 1
endfunction
function CastCooldownReduction takes unit c, real baseCooldown returns real
    local real reduction = 0.0
    if GetUnitTypeId(c) == Toji_ID and GetHeroLevel(c) >= 35 then
        set reduction = reduction + TojiG_CdReduce/100
    endif
    if HasCachedItem(c,'I011') > 0 and GetMainStatInt(c) then
        set reduction = reduction + OkarunEggReduceCD/100
    endif
    if baseCooldown >= 3.0 and BlzGetUnitAbilityCooldownRemaining(c,'A0BZ') == 0 and GetMainStatAgi(c) and HasCachedItem(c,'I024') > 0 then
        set reduction = reduction + PrisonRealmReduceCD/100
        call BlzStartUnitAbilityCooldown(c,'A0BZ',PrisonRealmCD)
    endif
    if LoadInteger(hs,GetHandleId(c),SH_CastCheck_HARI_G_3) == 1 then
        set reduction = reduction + 0.10
    endif
    return RMinBJ(1.0,reduction)
endfunction

function CastHero_Conditions takes nothing returns boolean
    local integer check = 0
    local unit c = GetSpellAbilityUnit()
    local unit td = GetSpellTargetUnit()
    local real x = GetSpellTargetX()
    local real y = GetSpellTargetY()
    local integer id = GetSpellAbilityId()
    local real rr = 0
    local real cdReduce = 0
    local boolean b = true
    local integer heroType = GetUnitTypeId(c)
    local real manaBeforeEffects = 0.0
    local real manaScriptBeforeEffects = 0.0
    local integer i = GetPlayerId(GetOwningPlayer(c))
    local boolean failedCast = false
    local boolean chargeUsed = false
    local boolean altairCast = false
    local boolean altairDeferred = false
    local boolean altairRepeatR = false
    local boolean altairSwitch = false
    local boolean cooldownOnly = false
    local boolean nahidaDeferred = false
    // Dummy casters (stun/slow/silence dummies...) belong to players too: leave at once.
    if not IsUnitType(c, UNIT_TYPE_HERO) then
        set c = null
        set td = null
        return false
    endif
    set b = DisableMoveRoot(c,id)
if b then // non-heroes already left above
//call SaveInteger(hs,GetHandleId(Player(i)),StringHash("ahk pidor"),1)
//call MyFlush(GetHandleId(Player(i)),StringHash("ahk pidor"),0,ahk_delay )
    // Kenjaku Prison Realm (gg_rct_Cage): the prisoner can cast spells while healing is blocked.
    if CheckCoordsInRect(gg_rct_Base,GetUnitX(c),GetUnitY(c)) == false or SpellExtension(c,id) then
    call SpellStacksTakeUsed(c) // reset the marker before this cast
    call ManaFix_Add(c,id)
    call GearManaFloorRefund(c,id) // 08.12: Blood Pact Ring Evolved -50% mana costs
    call GearManaFloorApply(c)
    set manaBeforeEffects = GetUnitState(c,UNIT_STATE_MANA)
    set manaScriptBeforeEffects = LoadReal(hs,GetHandleId(c),SH_MANA_FIX_SCRIPT_DELTA)
    // Ainz Q/Q2 on a blocked spot is refunded: no item cast procs (Black Heart stacks, CDR...).
    if heroType == Ainz_ID and ((id == AinzQ_ID and not AinzQ_IsMinePositionFree(x,y)) or (id == AinzQ2_ID and not AinzQ2_IsMineRingFree(x,y))) then
    set failedCast = true
    set SacredGearBooster_Proc = false
    else
    call ItemsCast(c,td,x,y,id)
    endif
    // Ricardo Bleed (02.12): враг с кровотоком кастует способность/предмет — срабатывание сразу; без кастов — само раз в 2 с.
    static if LIBRARY_RicardoSpells then
    if not failedCast then
    call Ricardo_OnCast(c)
    endif
    endif
call BlzStartUnitAbilityCooldown(c,id,BlzGetUnitAbilityCooldown(c,id,GetUnitAbilityLevel(c,id)-1))

    if GearSpellDispatch() then
        set check = 1
    else
    if heroType == Raiden_ID then 
    if id == RaidenQ_ID then 
    call RaidenQ_Start(c,x,y)
    set check = 1
    elseif id == RaidenW_ID then 
    call RaidenW_Start(c)
    set check = 1
    elseif id == RaidenE_ID then 
    set check = 1
    call RaidenE_Start(c,x,y)
    elseif id == RaidenR_ID then 
    set check = 1
    call RaidenR_Start(c,x,y)
    elseif id == RaidenT_ID then 
    set check = 1
    call RaidenT_Start(c)
    elseif id == RaidenTT_ID then 
    set check = 1
    call RaidenTT_Start(c)
     elseif id == RaidenF_ID then 
    call RaidenF_Start(c,td)
    set check = 1
    endif
    endif
    if heroType == Natsu_ID then 
    if id == NatsuQ_ID then
    set check = 1
    call NatsuQ_Start(c,x,y)
    elseif id == NatsuW_ID then  
    set check = 1
    call NatsuW_Start(c,td)
    elseif id == NatsuE_ID then  
    set check = 1
    call NatsuE_Start(c,x,y)
    elseif id == NatsuR_ID then  
    set check = 1
    call NatsuR_Start(c,td)
    elseif id == NatsuT_ID then  
    set check = 1
    call NatsuT_Start(c,x,y)
    elseif id == NatsuG_ID then  
    set check = 1
    call NatsuG_Start(c)
    elseif id == NatsuG2_ID then  
    set check = 1
    call NatsuG2_Start(c)
    elseif id == NatsuFT_ID then  
    set check = 1
    call NatsuFT_Start(c,td)
    elseif id == NatsuFR_ID then  
    set check = 1
    call NatsuFR_Start(c,td)
    endif
    endif
     if heroType == Gojo_ID then 
    if id == GojoQ_ID then  
    set check = 1
    call GojoQ_Start(c,x,y)
    elseif id == GojoW_ID then  
    set check = 1
    call GojoW_Start(c,x,y)
    elseif id == GojoE_ID then  
    set check = 1
    call GojoE_Start(c)
    elseif id == GojoE2_ID then  
    set check = 1
    call GojoE2_Start(c)
    elseif id == GojoRCancel_ID then 
    call GojoR2_Start(c)
    elseif id == GojoR_ID then  
    set check = 1
    call GojoR_Start(c,x,y)
    elseif id == GojoT_ID then  
    set check = 1
    call GojoT_Start(c,x,y)
    elseif id == GojoT2_ID then  
    set check = 1
    call GojoT2_Start(c)
    elseif id == GojoQ2_ID then  
    set check = 1
    call GojoQ2_Start(c,x,y)
    elseif id == GojoW2_ID then  
    set check = 1
    call GojoW2_Start(c,x,y)
    elseif id == GojoRQ_ID then  
    set check = 1
    call GojoRQ_Start(c,x,y)
    elseif id == GojoRW_ID then  
    set check = 1
    call GojoRW_Start(c,td)
    elseif id == GojoRR_ID then  
    set check = 1
    call GojoRR_Start(c)
    endif
    endif
    if heroType == Tomioka_ID then 
    if id == TomiokaQ_ID then 
    set check = 1
    call TomiokaQ_Start(c,td)
    elseif id == TomiokaW_ID then 
    set check = 1
    call TomiokaW_Start(c,x,y)
    elseif id == TomiokaE_ID then
    set check = 1
    call TomiokaE_Start(c,td)
    elseif id == TomiokaR_ID then 
    set check = 1
    call TomiokaR_Start(c)
    elseif id == TomiokaT_ID then
    set check = 1
    call TomiokaT_Start(c,td)
    elseif id == TomiokaF_ID then 
    set check = 1
    call TomiokaF_Start(c)
    endif
    endif
    if heroType == AlterSaber_ID then 
    if id == AlterSaberQ_ID then 
    set check = 1
    call AlterSaberQ_Start(c,x,y)
    elseif id == AlterSaberW2_ID then 
    set check = 1
    call AlterSaberW2_Start(c,x,y)
    elseif id == AlterSaberW_ID then 
    set check = 1
    call AlterSaberComboW_Start(c,td)
    elseif id == AlterSaberComboE_ID then 
    set check = 1
    call AlterSaberComboE_Start(c,td)
    elseif id == AlterSaberE_ID then 
    set check = 1
    call AlterSaberE_Start(c)
    elseif id == AlterSaberR_ID then 
    set check = 1
    call AlterSaberR_Start(c)
    elseif id == AlterSaberT_ID then 
    set check = 1
    call AlterSaberT_Start(c,x,y)
    elseif id == AlterSaberF_ID or id == AlterSaberF_Active_ID then
    call AlterSaberF_Toggle(c)
    elseif id == AlterSaberG_On_ID or id == AlterSaberG_Off_ID then
    call AlterSaberG_Toggle(c)
    elseif id == AlterSaberRR_ID then 
    set check = 1
    call AlterSaberRR_Start(c)
    endif
    endif
    if heroType == Erza_ID then 
    if id == ErzaQ_ID then 
    call ErzaQ_Start(c)
    elseif id == ErzaW_ID then 
    call ErzaW_Start(c)
    elseif id == ErzaE_ID then 
    call ErzaE_Start(c)
    elseif id == ErzaR_ID then 
    call ErzaR_Start(c)
    elseif id == ErzaT_ID then 
    call ErzaT_Start(c)
    elseif id == ErzaF_ID then 
    call ErzaF_Start(c)
    elseif id == Erza1Q_ID then 
    set check = 1
    call Erza1Q_Start(c,x,y)
    elseif id == Erza1W_ID then 
    set check = 1
    call Erza1W_Start(c,x,y)
    elseif id == Erza1R_ID then 
    set check = 1
    call Erza1R_Start(c)
    elseif id == Erza1T_ID then 
    set check = 1
    call Erza1T_Start(c,td)
    elseif id == Erza2Q_ID then 
    set check = 1
    call Erza2Q_Start(c,td)
    elseif id == Erza2W_ID then 
    set check = 1
    call Erza2W_Start(c)
    elseif id == Erza2E_ID then 
    set check = 1
    call Erza2E_Start(c,x,y)
    elseif id == Erza2R_ID then 
    set check = 1
    call Erza2R_Start(c,x,y)
    elseif id == Erza2T_ID then 
    set check = 1
    call Erza2T_Start(c,td)
    elseif id == Erza3Q_ID then 
    set check = 1
    call Erza3Q_Start(c,x,y)
    elseif id == Erza3W_ID then 
    set check = 1
    call Erza3W_Start(c)
    elseif id == Erza3E_ID then 
    set check = 1
    call Erza3E_Start(c)
    elseif id == Erza3R_ID then 
    set check = 1
    call Erza3R_Start(c,x,y)
    elseif id == Erza3T_ID then 
    set check = 1
    call Erza3T_Start(c,x,y)
    elseif id == Erza4Q_ID then 
    set check = 1
    call Erza4Q_Start(c,td)
    elseif id == Erza4F_ID then 
    set check = 1
    call Erza4F_Start(c)
    elseif id == Erza4W_ID then 
    set check = 1
    call Erza4W_Start(c,x,y)
    elseif id == Erza4E_ID then 
    set check = 1
    call Erza4E_Start(c)
    elseif id == Erza4R_ID then 
    set check = 1
    call Erza4R_Start(c,td)
    elseif id == Erza4T_ID then 
    set check = 1
    call Erza4T_Start(c,td)
    elseif id == Erza5Q_ID then 
    set check = 1
    call Erza5Q_Start(c,td)
    elseif id == Erza5F_ID then 
    set check = 1
    call Erza5F_Start(c,x,y)
    elseif id == Erza5W_ID then 
    set check = 1
    call Erza5W_Start(c)
    elseif id == Erza5E_ID then 
    set check = 1
    call Erza5E_Start(c,x,y)
    elseif id == Erza5R_ID then 
    set check = 1
    call Erza5R_Start(c,x,y)
    elseif id == Erza5T_ID then 
    set check = 1
    call Erza5T_Start(c,td) 
    elseif id == ErzaG2_ID then 
    set check = 1
    call ErzaG2_Start(c)
    elseif id == Erza6Q_ID then 
    set check = 1
    call Erza6Q_Start(c,x,y)
    elseif id == Erza6W_ID then 
    set check = 1
    call Erza6W_Start(c)
    elseif id == Erza6E_ID then 
    set check = 1
    call Erza6E_Start(c,td)
    elseif id == Erza6R_ID then 
    set check = 1
    call Erza6R_Start(c)
    elseif id == Erza6T_ID then 
    set check = 1
    call Erza6T_Start(c,x,y)
    elseif id == Erza7Q_ID then 
    set check = 1
    call Erza7Q_Start(c,x,y)
    elseif id == Erza7W_ID then 
    set check = 1
    call Erza7W_Start(c,x,y)
    elseif id == Erza7E_ID then 
    set check = 1
    call Erza7E_Start(c,td)
    elseif id == Erza7R_ID then 
    set check = 1
    call Erza7R_Start(c)
    elseif id == Erza7T_ID then
    set check = 1
    call Erza7T_Start(c,td)
    endif
    // 09.12: пассивка «Перегрузка» — стак за каждую способность брони (не вход в броню и не выход)
    call ErzaOverload_OnCast(c, id)
    endif
    if heroType == Kyoraku_ID then 
    if id == KyorakuQ_ID then 
    set check = 1
    call KyorakuQ_Start(c,x,y)
    elseif id == KyorakuQ2_ID then 
    set check = 1
    call KyorakuQ2_Start(c)
    elseif id == KyorakuW_ID then 
    set check = 1
    call KyorakuW_Start(c,x,y)
    elseif id == KyorakuW2_ID then 
    set check = 1
    call KyorakuW2_Start(c)
    elseif id == KyorakuE_ID then 
    set check = 1
    call KyorakuE_Start(c,x,y)
    elseif id == KyorakuE4_ID then
    set check = 1
    call KyorakuE4_Start(c)
    elseif id == KyorakuE2_ID then 
    set check = 1
    call KyorakuWE_Start(c,td)
    elseif id == KyorakuR_ID then 
    set check = 1
    call KyorakuR_Start(c)
    elseif id == KyorakuT_ID then 
    set check = 1
    call KyorakuT_Start(c)
    elseif id == KyorakuT4_ID then 
    set check = 1
    call KyorakuT4_Start(c,td)
    elseif id == KyorakuT5_ID then 
    set check = 1
    call KyorakuT5_Start(c)
    elseif id == KyorakuTSkip_ID then 
    set check = 1
    call KyorakuTSkip_Start(c)    
    elseif id == KyorakuF_ID then 
    set check = 1
    call KyorakuF_Start(c)
    
    endif
    endif
    if heroType == Kenjaku_ID then 
    if id == KenjakuQ_ID then 
    set check = 1
    call KenjakuQ_Start(c)
    elseif id == KenjakuQ2_ID then 
    set check = 1
    call KenjakuQ2_Start(c)
    elseif id == KenjakuQ3_ID then 
    set check = 1
    call KenjakuQ3_Start(c,x,y)
    elseif id == KenjakuW_ID then 
    set check = 1
    call KenjakuW_Start(c,td)
    elseif id == KenjakuW2_ID then 
    set check = 1
    call KenjakuW2_Start(c)
    elseif id == KenjakuW3_ID then 
    set check = 1
    call KenjakuW3_Start(c,x,y)
    elseif id == KenjakuE_ID then 
    set check = 1
    call KenjakuE_Start(c)
    elseif id == KenjakuE2_ID then 
    set check = 1
    call KenjakuE2_Start(c)
    elseif id == KenjakuE3_ID then 
    set check = 1
    call KenjakuE3_Start(c,x,y)
    elseif id == KenjakuR_ID then 
    set check = 1
    call KenjakuR_Start(c,x,y)
    elseif id == KenjakuR2_ID then 
    set check = 1
    call KenjakuR2_Start(c,x,y)
    elseif id == KenjakuT_ID then 
    set check = 1
    call KenjakuT_Start(c,x,y)
    elseif id == KenjakuF_ID then 
    set check = 1
    call KenjakuF_Start(c,td)
    elseif id == KenjakuF2_ID then 
    set check = 1
    call KenjakuF3_Start(c,td)
    elseif id == KenjakuG_ID then 
    call KenjakuG_Start(c)
    endif
    endif
    if heroType == Inori_ID then 
    if id == InoriQ_ID then 
    call InoriQ_Start(c,x,y)
    set check = 1
    elseif id == InoriQ2_ID then 
    set check = 1
    call InoriQ2_Start(c,x,y)
    elseif id == InoriQ3_ID then 
    set check = 1
    call InoriQ3_Start(c,x,y)
    elseif id == InoriW_ID then 
    set check = 1
    call InoriW_Start(c,td)
    elseif id == InoriW2_ID then 
    set check = 1
    call InoriW2_Start(c,td)
    elseif id == InoriW3_ID then 
    set check = 1
    call InoriW3_Start(c,x,y)
    elseif id == InoriEE_ID then 
    set check = 1
    call InoriEE_Start(c)
    elseif id == InoriR_ID then 
    set check = 1
    call InoriR_Start(c,x,y)
    elseif id == InoriR2_ID then 
    set check = 1
    call InoriR2_Start(c,x,y)
    elseif id == InoriER_ID then 
    set check = 1
    call InoriER_Start(c,x,y)
    elseif id == InoriG_ID then 
    set check = 1
    call InoriG_Start(c)
    elseif id == InoriT_ID then 
    set check = 1
    call InoriT1_Start(c)
    elseif id == InoriT2_ID then 
    set check = 1
    call InoriT2_Start(c)
    elseif id == InoriT3_ID then 
    set check = 1
    call InoriT3_Start(c)
    elseif id == InoriF_ID then 
    set check = 1
    call InoriF_Start(c)
    endif
    endif
    if heroType == Akainu_ID then 
    if id == AkainuQ_ID then 
    call AkainuQ_Start(c,td)
    set check = 1
    elseif id == AkainuW_ID then 
    set check = 1
    call AkainuW_Start(c,x,y)
    elseif id == AkainuE_ID then 
    set check = 1
    call AkainuE_Start(c,td)
    elseif id == AkainuR_ID then 
    set check = 1
    call AkainuR_Start(c,x,y)
    elseif id == AkainuT_ID then 
    set check = 1
    call AkainuT_Start(c,x,y)
    endif
    endif
    if heroType == Okarun_ID then 
    if id == OkarunQ_ID then 
    call OkarunQ_Start(c,x,y)
    set check = 1
    elseif id == OkarunW_ID then 
    set check = 1
    call OkarunW_Start(c,td)
    elseif id == OkarunE_ID then 
    set check = 1
    call OkarunE_Start(c,td)
    elseif id == OkarunR_ID then 
    set check = 1
    call OkarunR_Start(c,x,y)
    elseif id == OkarunT_ID then 
    set check = 1
    call OkarunT_Start(c,x,y)
    endif
    endif
    if heroType == Neuvillette_ID then 
    if id == NeuvilletteQ_ID then 
    call NeuvilletteQ_Start(c,x,y)
    set check = 1
    elseif id == NeuvilletteW_ID then 
    set check = 1
    call NeuvilletteW_Start(c,x,y)
    elseif id == NeuvilletteE_ID then 
    set check = 1
    call NeuvilletteE_Start(c,x,y)
    elseif id == NeuvilletteR_ID then 
    set check = 1
    call NeuvilletteR_Start(c,x,y)
    elseif id == NeuvilletteT_ID then 
    set check = 1
    call NeuvilletteT_Start(c)
    endif
    endif
     if heroType == Tsuna_ID then 
    if id == TsunaQ_ID then 
    call TsunaQ_Start(c,x,y)
    set check = 1
    elseif id == TsunaW_ID then 
    call TsunaW_Start(c)
    set check = 1
    elseif id == TsunaE_ID then 
    call TsunaE_Start(c,x,y)
    set check = 1
    elseif id == TsunaR_ID then 
    call TsunaR_Start(c,td)
    set check = 1
    elseif id == TsunaT_ID then 
    call TsunaT_Start(c,x,y)
    set check = 1
    elseif id == TsunaT2_ID then 
    call TsunaT2_Start(c)
    set check = 1
    elseif id == TsunaQ2_ID then 
    call TsunaQ2_Start(c,x,y)
    set check = 1
    elseif id == TsunaW2_ID then 
    call TsunaW2_Start(c,x,y)
    set check = 1
    elseif id == TsunaW3_ID then 
    call TsunaW3_Start(c,x,y)
    set check = 1
    elseif id == TsunaE2_ID then 
    call TsunaE2_Start(c,x,y)
    set check = 1
    elseif id == TsunaR2_ID then 
    call TsunaR2_Start(c,x,y)
    set check = 1
    elseif id == TsunaT3_ID then 
    call TsunaT3_Start(c,x,y)
    set check = 1
    elseif id == TsunaG_ID then 
    call TsunaG_Start(c)
    set check = 1
    elseif id == TsunaG2_ID then 
    call TsunaG2_Start(c)
    set check = 1
    elseif id == TsunaG3_ID then 
    call TsunaG3_Start(c)
    set check = 1
    endif
    endif
    if heroType == BazzB_ID then 
    if id == BazzBQ_ID then 
    call BazzBQ_Start(c,x,y)
    set check = 1
    elseif id == BazzBW_ID then 
    call BazzBW_Start(c,td)
    set check = 1
    elseif id == BazzBE_ID then 
    call BazzBE_Start(c)
    set check = 1
    elseif id == BazzBR_ID then 
    call BazzBR_Start(c,td)
    set check = 1
    elseif id == BazzBT_ID then 
    call BazzBT_Start(c,x,y)
    set check = 1
    endif
    endif
    if heroType == Takeshi_ID then 
    call TakeshiCambio_MarkCast(c)
    if id == TakeshiQ_ID then 
    set check = 1
    call TakeshiQ_Start(c,x,y)
    elseif id == TakeshiQ2_ID then 
    set check = 1
    call TakeshiQ2_Start(c,x,y)
    elseif id == TakeshiQ3_ID then 
    set check = 1
    call TakeshiQ3_Start(c)
    elseif id == TakeshiW_ID then 
    set check = 1
    call TakeshiW_Start(c,x,y)
    elseif id == TakeshiW2_ID then 
    set check = 1
    call TakeshiW2_Start(c)
    elseif id == TakeshiE_ID then 
    set check = 1
    call TakeshiE_Start(c,x,y)
    elseif id == TakeshiE2_ID then 
    set check = 1
    call TakeshiE2_Start(c,td)
    elseif id == TakeshiR_ID then 
    set check = 1
    call TakeshiR_Start(c,td)
    elseif id == TakeshiR2_ID then 
    set check = 1
    call TakeshiR2_Start(c)
    elseif id == TakeshiT_ID then 
    set check = 1
    call TakeshiT_Start(c,x,y)
    elseif id == TakeshiGQ_ID then 
    set check = 1
    call TakeshiGQ_Start(c,x,y)
    elseif id == TakeshiGW_ID then 
    set check = 1
    call TakeshiGW_Start(c,td)
    elseif id == TakeshiGE_ID then 
    set check = 1
    call TakeshiGE_Start(c)
    elseif id == TakeshiGR_ID then 
    set check = 1
    call TakeshiGR_Start(c)
    elseif id == TakeshiGF_ID then 
    set check = 1
    call TakeshiGF_Start(c,td)
    elseif id == TakeshiG_ID then 
    set check = 1
    call TakeshiG_Start(c)
    elseif id == TakeshiF_ID then 
    call TakeshiF_Start(c)
    endif
    endif
    if heroType == DarkShiki_ID then 
    if id == DarkShikiQ_ID then 
    set check = 1
    call DarkShikiQ_Start(c,x,y)
    elseif id == DarkShikiQ2_ID then 
    set check = 1
    call DarkShikiQ2_Start(c)
    elseif id == DarkShikiW_ID then 
    set check = 1
    call DarkShikiW_Start(c,td)
    elseif id == DarkShikiE_ID then 
    set check = 1
    call DarkShikiE_Start(c,td)
    elseif id == DarkShikiR_ID then 
    set check = 1
    call DarkShikiR_Start(c,x,y)
    elseif id == DarkShikiT_ID then 
    set check = 1
    call DarkShikiT_Start(c,x,y)
    elseif id == DarkShikiG_ID then 
    set check = 1
    call DarkShikiG_Start(c)
    endif
    endif
    if heroType == Rimuru_ID then 
    if id == RimuruQ_ID then 
    call RimuruQ_Start(c,x,y)
    set check = 1
    elseif id == RimuruW_ID then 
    set check = 1
    call RimuruW_Start(c,td)
    elseif id == RimuruE_ID then 
    set check = 1
    call RimuruE_Start(c,x,y)
    elseif id == RimuruR_ID then 
    set check = 1
    call RimuruR_Start(c,td)
    elseif id == RimuruT_ID then 
    set check = 1
    call RimuruT_Start(c,x,y)
    elseif id == RimuruQ2_ID then 
    set check = 1
    call Rimuru2Q_Start(c)
    elseif id == RimuruW2_ID then 
    set check = 1
    call Rimuru2W_Start(c,x,y)
    elseif id == RimuruE2_ID then 
    set check = 1
    call Rimuru2E_Start(c,x,y)
    elseif id == RimuruR2_ID then 
    set check = 1
    call Rimuru2R_Start(c,x,y)
    elseif id == RimuruT2_ID then 
    set check = 1
    call Rimuru2T_Start(c,x,y)
    elseif id == RimuruF2_ID then 
    set check = 1
    call Rimuru2F_Start(c,x,y)
    elseif id == RimuruQ3_ID then 
    set check = 1
    call Rimuru3Q_Start(c,td)
    elseif id == RimuruW3_ID then 
    set check = 1
    call Rimuru3W_Start(c,x,y)
    elseif id == RimuruE3_ID then 
    set check = 1
    call Rimuru3E_Start(c,x,y)
    elseif id == RimuruE4_ID then 
    set check = 1
    call Rimuru3E2_Start(c,x,y)
    elseif id == RimuruE5_ID then 
    set check = 1
    call Rimuru3E3_Start(c,x,y)
    elseif id == RimuruR3_ID then 
    set check = 1
    call Rimuru3R_Start(c,x,y)
    elseif id == RimuruT3_ID then 
    set check = 1
    call Rimuru3T_Start(c,x,y)
    elseif id == RimuruF3_ID then 
    set check = 1
    call Rimuru3F_Start(c)
    elseif id == RimuruG3_ID then 
    set check = 1
    call Rimuru3G_Start(c,x,y)
    elseif id == RimuruG3_2_ID then
    set check = 1
    call Rimuru2R_Start(c,x,y)
    endif
    endif    
     if heroType == Harribel_ID then 
    if id == HarribelQ_ID then 
    set check = 1
    call HarribelQ_Start(c,x,y)
    elseif id == HarribelW_ID then 
    set check = 1
    call HarribelW_Start(c, td)
    elseif id == HarribelE_ID then 
    set check = 1
    call HarribelE_Start(c)
    elseif id == HarribelE2_ID then 
    set check = 1
    call HarribelE2_Start(c)
    elseif id == HarribelR_ID then 
    set check = 1
    call HarribelR_Start(c)
    elseif id == HarribelT_ID then 
    set check = 1
    call HarribelT_Start(c,x,y)
    elseif id == HarribelR2_ID then 
    set check = 1
    call HarribelR2_Start(c,x,y)
    endif
    endif
    if heroType == Barragan_ID then 
    if id == BarraganQ_ID then 
    set check = 1
    call BarraganQ_Start(c,x,y)
    elseif id == BarraganW_ID then 
    set check = 1
    call BarraganW_Start(c, x,y)
    elseif id == BarraganW2_ID then 
    set check = 1
    call BarraganW2_Start(c)
    elseif id == BarraganE_ID then 
    set check = 1
    call BarraganE_Start(c)
    elseif id == BarraganE2_ID then 
    set check = 1
    call BarraganE2_Start(c, x,y)
    elseif id == BarraganR_ID then 
    set check = 1
    call BarraganR_Start(c)
    elseif id == BarraganT_ID then 
    set check = 1
    call BarraganT_Start(c)
    elseif id == BarraganT2_ID then 
    set check = 1
    call BarraganT2_Start(c,x,y)
    endif
    endif
    if heroType == Starrk_ID then 
    if id == StarrkQ_ID then 
    set check = 1
    call StarrkQ_Start(c,x,y)
    elseif id == StarrkW_ID then 
    set check = 1
    call StarrkW_Start(c,td)
    elseif id == StarrkE_ID then 
    set check = 1
    call StarrkE_Start(c)
    elseif id == StarrkE2_ID then 
    set check = 1
    call StarrkE2_Start(c,x,y)
    elseif id == StarrkR_ID then 
    set check = 1
    call StarrkR_Start(c,td)
    elseif id == StarrkR2_ID then 
    set check = 1
    call StarrkR2_Start(c,x,y)
    elseif id == StarrkR3_ID then 
    set check = 1
    call StarrkR3_Start(c)
    elseif id == StarrkT_ID then 
    set check = 1
    call StarrkT_Start(c)
    elseif id == StarrkT2_ID then 
    set check = 1
    call StarrkT2_Start(c,x,y)
    elseif id == StarrkF_ID then 
    call StarrkF_Start(c)
    endif
    endif
    if heroType == Alucard_ID then 
    if id == AlucardQ_ID then 
    set check = 1
    call AlucardQ_Start(c,x,y)
    elseif id == AlucardQ2_ID then 
    set check = 1
    call AlucardQ2_Start(c)
    elseif id == AlucardW_ID then 
    set check = 1
    call AlucardW_Start(c,td)
    elseif id == AlucardW2_ID then 
    set check = 1
    call AlucardW2_Start(c)
    elseif id == AlucardE_ID then 
    set check = 1
    call AlucardE_Start(c,x,y)
    elseif id == AlucardR_ID then 
    set check = 1
    call AlucardR_Start(c)
    elseif id == AlucardT_ID then 
    set check = 1
    call AlucardT_Start(c,td)
    elseif id == AlucardT2_ID then 
    set check = 1
    call AlucardT2_Start(c)
    endif
    endif
    if heroType == Mahoraga_ID then 
    if id == MahoragaQ_ID then // Barragan T2 Ability
    set check = 1
    call MahoragaQ_Start(c,td)
    elseif id == MahoragaQ2_ID then // Barragan T2 Ability
    set check = 1
    call MahoragaQ2_Start(c)
    elseif id == MahoragaW_ID then // Barragan T2 Ability
    set check = 1
    call MahoragaW_Start(c)
    elseif id == MahoragaW2_ID then // Barragan T2 Ability
    set check = 1
    call MahoragaW2_Start(c,td)
    elseif id == MahoragaE_ID then // Barragan T2 Ability
    set check = 1
    call MahoragaE_Start(c,x,y)
    elseif id == MahoragaE2_ID then // Barragan T2 Ability
    set check = 1
    call MahoragaE2_Start(c)
    elseif id == MahoragaE3_ID or id == MahoragaGE2_ID then
    set check = 1
    call MahoragaE3_Start(c,id)
    elseif id == MahoragaR_ID then // Barragan T2 Ability
    set check = 1
    call MahoragaR_Start(c)
    elseif id == MahoragaG_ID then // Barragan T2 Ability
    set check = 1
    call MahoragaG_Start(c,td)
    elseif id == MahoragaF_ID then // Barragan T2 Ability
    set check = 1
    call MahoragaF_Start(c,x,y)
    endif
    endif
    if heroType == Kirito_ID then 
    if id == KiritoQ_ID then // Barragan T2 Ability
    set check = 1
    call KiritoQ_Start(c,x,y)
    elseif id == KiritoW_ID then // Barragan T2 Ability
    set check = 1
    call KiritoW_Start(c)
    elseif id == KiritoE_ID then // Barragan T2 Ability
    set check = 1
    call KiritoE_Start(c,x,y)    
    elseif id == KiritoE2_ID then // Barragan T2 Ability
    set check = 1
    call KiritoE2_Start(c,x,y)
    elseif id == KiritoR_ID then // Barragan T2 Ability
    set check = 1
    call KiritoR_Start(c)
    elseif id == KiritoR2_ID then // Barragan T2 Ability
    set check = 1
    call KiritoR2_Start(c,td)
    elseif id == KiritoT_ID then // Barragan T2 Ability
    set check = 1
    call KiritoT_Start(c,td)
    elseif id == KiritoT2_ID then // Barragan T2 Ability
    set check = 1
    call KiritoT2_Start(c,x,y)
    elseif id == KiritoF_ID then // Barragan T2 Ability
    set check = 1
    call KiritoF_Start(c,td)
    elseif id == KiritoG2_ID then // Barragan T2 Ability
    set check = 1
    call KiritoG2_Start(c)
    endif
    // Level 35: own abilities speed up the G heal. The R2 follow-up gives half credit.
    if check == 1 and id != KiritoG2_ID then
    call KiritoG_CastReduce(c, id)
    endif
    endif
    if heroType == Bambietta_ID then 
    if id == BambiettaQ_ID then // Barragan T2 Ability
    set check = 1
    call BambiettaQ_Start(c,x,y)
    elseif id == BambiettaW_ID then // Barragan T2 Ability
    set check = 1
    call BambiettaW_Start(c)
    elseif id == BambiettaE_ID then // Barragan T2 Ability
    set check = 1
    call BambiettaE_Start(c,x,y)
    elseif id == BambiettaR_ID then // Barragan T2 Ability
    set check = 1
    call BambiettaR_Start(c)
    elseif id == BambiettaT_ID then // Barragan T2 Ability
    set check = 1
    call BambiettaT_Start(c)
    elseif id == BambiettaT2_ID then // Barragan T2 Ability
    set check = 1
    call BambiettaT2_Start(c)
    endif
    endif
    if heroType == Asta_ID then 
    if id == AstaQ_ID then // Barragan T2 Ability
    set check = 1
    call AstaQ_Start(c,x,y)
    elseif id == AstaQ2_ID then // Barragan T2 Ability
    set check = 1
    call AstaQ2_Start(c,x,y)
    elseif id == AstaW_ID then // Barragan T2 Ability
    set check = 1
    call AstaW_Start(c,x,y)    
    elseif id == AstaW2_ID then // Barragan T2 Ability
    set check = 1
    call AstaW2_Start(c,td)
    elseif id == AstaE_ID then // Barragan T2 Ability
    set check = 1
    call AstaE_Start(c)
    elseif id == AstaR_ID then // Barragan T2 Ability
    set check = 1
    call AstaR_Start(c,td)
    elseif id == AstaR2_ID then // Barragan T2 Ability
    set check = 1
    call AstaR2_Start(c,td)
    elseif id == AstaT_ID then // Barragan T2 Ability
    set check = 1
    call AstaT_Start(c)
    elseif id == AstaT2_ID then // Barragan T2 Ability
    set check = 1
    call AstaT2_Start(c,x,y)
    elseif id == AstaF_ID then // Barragan T2 Ability
    set check = 1
    call AstaF_Start(c)
    endif
    endif
    if heroType == Patriot_ID then 
    if id == PatriotQ_ID then // Barragan T2 Ability
    set check = 1
    call PatriotQ_Start(c,x,y)
    elseif id == PatriotW_ID then // Barragan T2 Ability
    set check = 1
    call PatriotW_Start(c,x,y)
    elseif id == PatriotE_ID then // Barragan T2 Ability
    set check = 1
    call PatriotE_Start(c)
    elseif id == PatriotR_ID then // Barragan T2 Ability
    set check = 1
    call PatriotR_Start(c,x,y)
    elseif id == PatriotT_ID then // Barragan T2 Ability
    set check = 1
    call PatriotT_Start(c,x,y)
    elseif id == PatriotT2_ID then // Barragan T2 Ability
    set check = 1
    call PatriotT2_Start(c,x,y)
    elseif id == PatriotF_ID then // Barragan T2 Ability
    set check = 1
    call PatriotF_Start(c)
    endif
    endif
    if heroType == Brandish_ID then 
    if id == BrandishQ_ID then // Barragan T2 Ability
    set check = 1
    call BrandishQ_Start(c,x,y)
    elseif id == BrandishW_ID then // Barragan T2 Ability
    set check = 1
    call BrandishW_Start(c,x,y)
    elseif id == BrandishE_ID then // Barragan T2 Ability
    set check = 1
    call BrandishE_Start(c,td)
    elseif id == BrandishR_ID then // Barragan T2 Ability
    set check = 1
    call BrandishR_Start(c,x,y)
    elseif id == BrandishT_ID then // Barragan T2 Ability
    set check = 1
    call BrandishT_Start(c)
    elseif id == BrandishF_ID then // Barragan T2 Ability
    set check = 1
    call BrandishF_Start(c,td)
    endif
    endif
    
    if heroType == Laxus_ID then 
    if id == LaxusQ_ID then // Barragan T2 Ability
    set check = 1
    call LaxusQ_Start(c,x,y)
    elseif id == LaxusQ2_ID then // Barragan T2 Ability
    set check = 1
    call LaxusQ2_Start(c,x,y)
    elseif id == LaxusW_ID then // Barragan T2 Ability
    set check = 1
    call LaxusW_Start(c,td)
    elseif id == LaxusW2_ID then // Barragan T2 Ability
    set check = 1
    call LaxusW2_Start(c,td)
    elseif id == LaxusE_ID then // Barragan T2 Ability
    set check = 1
    call LaxusE_Start(c)
    elseif id == LaxusR_ID then // Barragan T2 Ability
    set check = 1
    call LaxusR_Start(c,td)
    elseif id == LaxusT_ID then // Barragan T2 Ability
    set check = 1
    call LaxusT_Start(c)
    elseif id == LaxusF_ID then // Barragan T2 Ability
    set check = 1
    call LaxusF_Start(c,td)
    elseif id == LaxusG_ID then // Barragan T2 Ability
    set check = 1
    call LaxusG_Start(c)
    endif
    endif
    if heroType == Ainz_ID then 
    if id == AinzQ_ID then // Barragan T2 Ability
    set check = 1
    call AinzQ_Start(c,x,y)
    elseif id == AinzQ2_ID then // Barragan T2 Ability
    set check = 1
    call AinzQ2_Start(c,x,y)
    elseif id == AinzW_ID then // Barragan T2 Ability
    set check = 1
    call AinzW_Start(c)
    elseif id == AinzW2_ID then // Barragan T2 Ability
    set check = 1
    call AinzW2_Start(c,td)
    elseif id == AinzW3_ID then // Barragan T2 Ability
    set check = 1
    call AinzW3_Start(c,x,y)
    elseif id == AinzE_ID then // Barragan T2 Ability
    set check = 1
    call AinzE_Start(c,x,y)
    elseif id == AinzE2_ID then // Barragan T2 Ability
    set check = 1
    call AinzE2_Start(c,td)
    elseif id == AinzR_ID then // Barragan T2 Ability
    set check = 1
    call AinzR_Start(c,x,y)
    elseif id == AinzT_ID then // Barragan T2 Ability
    set check = 1
    call AinzT_Start(c)
    elseif id == AinzF_ID then // Barragan T2 Ability
    set check = 1
    call AinzF_Start(c)
    elseif id == AinzG_ID then // Barragan T2 Ability
    set check = 1
    call AinzG_Start(c)
    elseif id == AinzQ3_ID then // Barragan T2 Ability
    set check = 1
    call AinzTQ_Start(c,td)
    elseif id == AinzW4_ID then // Barragan T2 Ability
    set check = 1
    call AinzTW_Start(c)
    elseif id == AinzE3_ID then // Barragan T2 Ability
    set check = 1
    call AinzTE_Start(c,x,y)
    elseif id == AinzR2_ID then // Barragan T2 Ability
    set check = 1
    call AinzTR_Start(c,x,y)
    endif
    endif
    if heroType == Frieren_ID then 
    if id == FrierenQ_ID then // Barragan T2 Ability
    set check = 1
    call FrierenQ_Start(c,x,y)
    elseif id == FrierenQ2_ID then // Barragan T2 Ability
    set check = 1
    call FrierenQ2_Start(c)
    elseif id == FrierenQ3_ID then // Barragan T2 Ability
    set check = 1
    call FrierenQ3_Start(c,td)
    elseif id == FrierenW_ID then // Barragan T2 Ability
    set check = 1
    call FrierenW_Start(c,td)
    elseif id == FrierenW2_ID then // Barragan T2 Ability
    set check = 1
    call FrierenW2_Start(c,x,y)
    elseif id == FrierenE_ID then // Barragan T2 Ability
    set check = 1
    call FrierenE_Start(c)
    elseif id == FrierenR_ID then // Barragan T2 Ability
    set check = 1
    call FrierenR_Start(c,x,y)
    elseif id == FrierenT_ID then // Barragan T2 Ability
    set check = 1
    call FrierenT_Start(c)
    elseif id == FrierenTF_ID then // Barragan T2 Ability
    set check = 1
    call FrierenF_Start(c,td)
    elseif id == FrierenG_ID then // Barragan T2 Ability
    set check = 1
    call FrierenG_Start(c)
    elseif id == FrierenT2_ID then // Barragan T2 Ability
    set check = 1
    call FrierenT2_Start(c,x,y)
    endif
    endif
     if heroType == Toji_ID then 
    if id == TojiQ_ID then // Barragan T2 Ability
    set check = 1
    call TojiQ_Start(c,td)
    elseif id == TojiQ2_ID then // Barragan T2 Ability
    set check = 1
    call TojiQ2_Start(c,td)
    elseif id == TojiQ3_ID then // Barragan T2 Ability
    set check = 1
    call TojiQ3_Start(c,td)
    elseif id == TojiW_ID then // Barragan T2 Ability
    set check = 1
    call TojiW_Start(c,x,y)
    elseif id == TojiW2_ID then // Barragan T2 Ability
    set check = 1
    call TojiW2_Start(c,x,y)
    elseif id == TojiE_ID then // Barragan T2 Ability
    set check = 1
    call TojiE_Start(c,x,y)
    elseif id == TojiR_ID then // Barragan T2 Ability
    set check = 1
    call TojiR_Start(c,x,y)
    elseif id == TojiT_ID then // Barragan T2 Ability
    set check = 1
    call TojiT_Start(c,x,y)
    elseif id == TojiF_ID then // Barragan T2 Ability
    set check = 1
    call TojiF_Start(c)
    elseif id == TojiG2_ID then // Barragan T2 Ability
    set check = 1
    call TojiG_Start(c,td)
    endif
    endif
    
     if heroType == Milim_ID then 
    if id == MilimQ_ID then // Barragan T2 Ability
    set check = 1
    call MilimQ_Start(c,x,y)
    elseif id == MilimW_ID then // Barragan T2 Ability
    set check = 1
    call MilimW_Start(c,x,y)
    elseif id == MilimW2_ID then // Barragan T2 Ability
    set check = 1
    call MilimW2_Start(c)
    elseif id == MilimE_ID then // Barragan T2 Ability
    set check = 1
    call MilimE_Start(c,x,y)
    elseif id == MilimR_ID then // Barragan T2 Ability
    set check = 1
    call MilimR_Start(c,x,y)
    elseif id == MilimT_ID then // Barragan T2 Ability
    set check = 1
    call MilimT_Start(c)
    elseif id == MilimT2_ID then // Barragan T2 Ability
    set check = 1
    call MilimT2_Start(c,x,y)
    endif
    endif
    
    
    
    static if LIBRARY_CrocodileSpells then
    if heroType == Crocodile_ID then
    if id == CrocodileQ_ID then
    if CrocodileQ_Start(c,x,y) then
    set check = 1
    call CrocodileF_AddStack(c)
    endif
    elseif id == CrocodileW_ID then
    if CrocodileW_Start(c,x,y) then
    set check = 1
    call CrocodileF_AddStack(c)
    endif
    elseif id == CrocodileE_ID then
    if CrocodileE_Start(c,x,y) then
    set check = 1
    call CrocodileF_AddStack(c)
    endif
    elseif id == CrocodileR_ID then
    if CrocodileR_Start(c,x,y) then
    set check = 1
    call CrocodileF_AddStack(c)
    endif
    elseif id == CrocodileT_ID then
    if GetUnitCurrentOrder(c) == OrderId("ambush") and CrocodileT_Start(c) then
    set check = 1
    call CrocodileF_AddStack(c)
    endif
    elseif id == CrocodileT2_ID then
    if CrocodileT2_Start(c) then
    set check = 1
    call CrocodileF_AddStack(c)
    endif
    endif
    endif
    endif
    static if LIBRARY_FrostnovaSpells then
    if heroType == Frostnova_ID then
    if id == FrostnovaQ_ID then
    if FrostnovaQ_Start(c,x,y) then
    set check = 1
    endif
    elseif id == FrostnovaW_ID then
    set check = 1
    call FrostnovaW_Start(c,x,y)
    elseif id == FrostnovaE_ID then
    set check = 1
    call FrostnovaE_Start(c)
    elseif id == FrostnovaR_ID then
    set check = 1
    call FrostnovaR_Start(c,x,y)
    elseif id == FrostnovaT_ID then
    set check = 1
    call FrostnovaT_Start(c)
    endif
    endif
    endif
    static if LIBRARY_AltairSpells then
    if heroType == Altair_ID then
    set altairCast = true
    if id == AltairQ_ID then
    set check = 1
    call AltairQ_Start(c,x,y)
    elseif id == AltairW_ID then
    if AltairW_Start(c,td) then
    set check = 1
    endif
    elseif id == AltairE_ID then
    set check = 1
    call AltairE_Start(c)
    elseif id == AltairR_ID then
    set altairRepeatR = AltairR_HasCopies(c)
    if AltairR_Start(c,x,y) then
    set check = 1
    set altairDeferred = not altairRepeatR
    endif
    elseif id == AltairT_ID then
    if AltairT_Start(c,x,y) then
    set check = 1
    set altairDeferred = true
    endif
    elseif id == AltairF_ID then
    set check = 1
    call AltairF_Start(c)
    elseif id == AltairT2_ID then
    if AltairT2_Start(c,x,y) then
    set check = 1
    endif
    elseif id == AltairTClose_ID then
    call AltairTClose_Start(c)
    elseif id == AltairG_ID then
    set altairSwitch = AltairG_Start(c)
    set cooldownOnly = altairSwitch
    elseif id == AltairSQ_ID then
    if AltairSQ_Start(c,x,y) then
    set check = 1
    endif
    elseif id == AltairSW_ID then
    if AltairSW_Start(c,x,y) then
    set check = 1
    endif
    elseif id == AltairSE_ID then
    if AltairSE_Start(c) then
    set check = 1
    endif
    elseif id == AltairSR_ID then
    if AltairSR_Start(c,x,y) then
    set check = 1
    endif
    elseif id == AltairST_ID then
    if AltairST_Start(c) then
    set check = 1
    endif
    elseif id == AltairSF_ID then
    set cooldownOnly = AltairSF_Start(c)
    elseif id == AltairSG_ID then
    call AltairSG_Start(c)
    set altairSwitch = true
    set cooldownOnly = true
    endif
    endif
    endif
    static if LIBRARY_NahidaSpells then
    if heroType == Nahida_ID then
    if id == NahidaQ_ID then
    set check = 1
    call NahidaQ_Start(c,x,y)
    elseif id == NahidaW_ID then
    // Tri-Karma spins until W again / S / its time: the cooldown starts when it ends.
    if NahidaW_Start(c,x,y) then
    set check = 1
    set nahidaDeferred = true
    endif
    elseif id == NahidaE_ID then
    if NahidaE_Start(c,td) then
    set check = 1
    endif
    elseif id == NahidaR_ID then
    if NahidaR_Start(c,td) then
    set check = 1
    endif
    elseif id == NahidaT_ID then
    set check = 1
    call NahidaT_Start(c,x,y)
    elseif id == NahidaG_ID then
    if NahidaG_Start(c,td) then
    set check = 1
    endif
    endif
    endif
    endif
    static if LIBRARY_RicardoSpells then
    if heroType == Ricardo_ID then
    if id == RicardoQ_ID then
    set check = 1
    call RicardoQ_Start(c,td)
    elseif id == RicardoW_ID then
    set check = 1
    call RicardoW_Start(c,td)
    elseif id == RicardoE_ID then
    set check = 1
    call RicardoE_Start(c,td)
    elseif id == RicardoR_ID then
    set check = 1
    call RicardoR_Start(c,td)
    elseif id == RicardoT_ID then
    set check = 1
    call RicardoT_Start(c,x,y)
    elseif id == RicardoT2_ID then
    set check = 1
    call RicardoT2_Start(c,td)
    elseif id == RicardoG_ID then
    set check = 1
    call RicardoG_Start(c)
    endif
    endif
    endif
    static if LIBRARY_ChenSpells then
    if heroType == Chen_ID then
    if id == ChenG_ID then
    set check = 1
    call ChenG_Start(c)
    elseif ChenAir_IsFollowup(id) then
    set check = 1
    call ChenAir_Start(c,id)
    elseif id == ChenQ_ID then
    set check = 1
    call ChenQ_Start(c,x,y)
    elseif id == ChenW_ID then
    set check = 1
    call ChenW_Start(c,td,false)
    elseif id == ChenW2_ID then
    set check = 1
    call ChenW_Start(c,td,true)
    elseif id == ChenE_ID then
    set check = 1
    call ChenE_Start(c,x,y)
    elseif id == ChenR_ID or id == ChenRCost_ID then
    if ChenR_Start(c,id,x,y) then
        set check = 1
    else
        set failedCast = true
        call CastCancel_Refund(c,id)
    endif
    elseif id == ChenT_ID then
    set check = 1
    call ChenT_Start(c,td)
    endif
    endif
    endif
    static if LIBRARY_MinatoSpells then
    if heroType == Minato_ID then
    if id == MinatoQ_ID then
    if MinatoQ_Start(c,x,y) then
    set check = 1
    endif
    elseif id == MinatoQ2_ID then
    if MinatoQ2_Start(c,x,y) then
    set check = 1
    endif
    elseif id == MinatoW_ID then
    if MinatoW_Start(c,td) then
    set check = 1
    endif
    elseif id == MinatoW2_ID then
    if MinatoW2_Start(c,td) then
    set check = 1
    endif
    elseif id == MinatoE_ID then
    if MinatoE_Start(c) then
    set check = 1
    endif
    elseif id == MinatoR_ID then
    if MinatoR_Start(c,td) then
    set check = 1
    endif
    elseif id == MinatoT_ID then
    if MinatoT_Start(c) then
    set check = 1
    endif
    elseif id == MinatoTQ_ID then
    if MinatoTQ_Start(c,x,y) then
    set check = 1
    endif
    elseif id == MinatoTW_ID then
    if MinatoTW_Start(c,td) then
    set check = 1
    endif
    elseif id == MinatoTE_ID then
    if MinatoTE_Start(c) then
    set check = 1
    endif
    elseif id == MinatoTR_ID then
    if MinatoTR_Start(c,td) then
    set check = 1
    endif
    elseif id == MinatoTT_ID then
    if MinatoTT_Start(c,x,y) then
    set check = 1
    endif
    elseif id == MinatoG_ID then
    if MinatoG_Start(c,td) then
    set check = 1
    endif
    endif
    endif
    endif
    endif // shared dispatch
    // A refunded cast is not a cast: no passive stacks, CDR or a delayed cooldown restart.
    set chargeUsed = SpellStacksTakeUsed(c)
    if failedCast or (heroType == Toji_ID and id == TojiE_ID and not chargeUsed) then
    set check = 0
    endif
    // 09.12: стак пассивки — только способности Старка (снежок и другие предметы с КД не стакают)
    if heroType == Starrk_ID and (id == StarrkQ_ID or id == StarrkW_ID or id == StarrkE_ID or id == StarrkE2_ID or id == StarrkR_ID or id == StarrkR2_ID or id == StarrkR3_ID or id == StarrkT_ID) and BlzGetUnitAbilityCooldown(c,id,GetUnitAbilityLevel(c,id)-1)>=3 then
    call StarrkPas(c)
    endif
    if id != FrierenG_ID and check == 1 then
    call FrierenF_Stacks(c)
    endif
    set rr = BlzGetUnitAbilityCooldown(c,id,GetUnitAbilityLevel(c,id)-1)
    // Charge systems own the short lockout between uses. CDR advances recharge.
    if chargeUsed then
        set rr = SpellStacksGetRecharge(c)
    endif
    static if LIBRARY_CrocodileSpells then
    if heroType == Crocodile_ID and id == CrocodileE_ID then
    set chargeUsed = true
    endif
    endif
    static if LIBRARY_AltairSpells then
    if altairDeferred then
        if id == AltairR_ID then
            set rr = AltairR_Cooldown
        else
            set rr = AltairT_Cooldown
        endif
    elseif altairSwitch then
        set rr = Altair_SwitchLock
    endif
    endif
    if (check == 1 or cooldownOnly) and not altairRepeatR and rr > 0.0 then
        set cdReduce = CastCooldownReduction(c,rr)
    endif
    static if LIBRARY_NahidaSpells then
    if nahidaDeferred then
        call NahidaW_SetDeferredCooldown(c,rr*(1-cdReduce))
        set cdReduce = 0.0
    elseif check == 1 and heroType == Nahida_ID and id == NahidaR_ID and rr > 0.0 and NahidaR_CooldownMult(c) < 1.0 then
        // R с 35 ур. в своём храме T: множитель храма после процентного CDR.
        call CD_Start(c,0.03,id,rr*NahidaR_CooldownMult(c)*(1-cdReduce))
        set cdReduce = 0.0
    endif
    endif
    static if LIBRARY_AltairSpells then
    if altairDeferred then
        call Altair_SetDeferredCooldown(c,id,rr*(1-cdReduce))
        set cdReduce = 0.0
    elseif altairSwitch then
        call BlzStartUnitAbilityCooldown(c,AltairG_ID,rr*(1-cdReduce))
        call BlzStartUnitAbilityCooldown(c,AltairSG_ID,rr*(1-cdReduce))
        set cdReduce = 0.0
    endif
    endif

    if check == 1 and chargeUsed then
    if cdReduce > 0.0 then
    if not SpellStacksReduceRecharge(c,cdReduce) then
    static if LIBRARY_CrocodileSpells then
    if heroType == Crocodile_ID and id == CrocodileE_ID then
    call CrocodileE_ReduceRecharge(c,cdReduce)
    endif
    endif
    endif
    endif
    // Instant orders can clear the native cooldown after SPELL_EFFECT.
    elseif (check == 1 and (heroType == Brandish_ID or id == RaidenF_ID)) or (altairCast and cdReduce > 0.0) then
    call CD_EnsureStart(c,0.03,id,rr*(1-cdReduce))
    elseif check == 1 and heroType == DarkShiki_ID and id == DarkShikiT_ID and HasCachedItem(c,DarkShiki_KnifeEvolved_ID) > 0 then
    // Shiki Knife Evolved in a slot: Shiki T cooldown -3 s (after the percentage CDR).
    call CD_Start(c,0.03,id,RMaxBJ(0.01,rr*(1-cdReduce)-DarkShikiT_KnifeEvolvedCdr))
    elseif cdReduce > 0.0 then
    call CD_Start(c,0.03,id,rr*(1-cdReduce))
    endif
    // Sacred Gear Booster: прок во время каста предмета (не способности героя) — КД этого предмета -N сек.
    // Hiraishin (and its Evolved charges) apply the booster themselves / never: a mark blink is always 6 s.
    if check == 0 and SacredGearBooster_Proc and id != Hiraishin_ID and id != HiraishinEvolved_Abi_ID then
    call CD_Start(c,0.03,id,RMaxBJ(0.01,rr-SacredGearBooster_ItemCDReduce))
    endif
    static if LIBRARY_ItemsSpells then
        if check == 1 then
            call ItemsAnime_OnHeroCast(c)
        endif
    endif
    static if LIBRARY_ItemsSpells then
        if check == 1 then
            call ItemsElements_OnHeroCast(c)
        endif
    endif
    call ManaFix_AfterEffects(c,manaBeforeEffects,manaScriptBeforeEffects)
    set SacredGearBooster_Proc = false
    if check == 1 and HasCachedItem(c,'I01K')>0  then
    call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_ice.mdl",c,"chest"))
    call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_a (396).mdl",c,"origin"))    
    call DecorRemove(c,GetUnitX(c),GetUnitY(c),650,50)
    endif
    
    endif
    elseif b == false then
    // Rooted: by SPELL_EFFECT the engine has already started the native CD and
    // may have taken the mana. Cancel, clear the CD (again after 0.03 s in case
    // it lands late) and refund only what was really paid since SPELL_CAST.
    call IssueImmediateOrder(c,"stop")
    call BlzEndUnitAbilityCooldown(c,id)
    call CD_Start(c,0.03,id,0.01)
    call CastCancel_Refund(c,id)
    if IntegerCdKey(c, SH_ICD_CANCEL_TOOLTIP,3) then
    call DisplayTimedTextToPlayer(Player(i),0,0,0.01,"|c00FF0000Can't use this ability while rooted!|r")
    endif
    elseif BlzGetUnitAbilityCooldownRemaining(c,id)==0 then
    call IssueImmediateOrder(c,"stop")
    call CastCancel_Refund(c,id)
    endif
    set c = null
    set td = null
    set x = 0
    set y = 0
    return false
endfunction
//===========================================================================
function InitTrig_CastCheck takes nothing returns nothing
    local integer index = 0
    local trigger rootCast = CreateTrigger()
    local trigger manaCast = CreateTrigger()
    local trigger manaEnd = CreateTrigger()
    // Registered first: runs before the mana snapshot of the same SPELL_CAST.
    call TriggerRegisterAnyUnitEventBJ(rootCast,EVENT_PLAYER_UNIT_SPELL_CAST)
    call TriggerAddCondition(rootCast,Condition(function RootCancel_OnCast))
    set rootCast = null
    call TriggerRegisterAnyUnitEventBJ(manaCast,EVENT_PLAYER_UNIT_SPELL_CAST)
    call TriggerAddCondition(manaCast,Condition(function ManaFix_Snapshot))
    call TriggerRegisterAnyUnitEventBJ(manaEnd,EVENT_PLAYER_UNIT_SPELL_ENDCAST)
    call TriggerAddCondition(manaEnd,Condition(function ManaFix_EndCast))
    set manaCast = null
    set manaEnd = null
    set gg_trg_CastCheck = CreateTrigger()
    call TriggerAddCondition( gg_trg_CastCheck, Condition( function CastHero_Conditions ) )
endfunction
