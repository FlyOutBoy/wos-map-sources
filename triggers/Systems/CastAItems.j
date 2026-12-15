globals
timer array clonetimer
unit array castitem1
// Toggle items (Prison Realm, slimes) swap after the cast event, in the same slot.
// Removing the used item inside its own cast event left the unit's order stuck.
unit array ItemSwapUnit
integer array ItemSwapFrom
integer array ItemSwapTo
integer ItemSwapCount = 0
timer ItemSwapClock = null
endglobals
function ItemSwapApply takes nothing returns nothing
local unit c
local integer slot
loop
    exitwhen ItemSwapCount == 0
    set ItemSwapCount = ItemSwapCount - 1
    set c = ItemSwapUnit[ItemSwapCount]
    set ItemSwapUnit[ItemSwapCount] = null
    if c != null and GetUnitTypeId(c) != 0 then
        set slot = IsItemInInventory3(c, ItemSwapFrom[ItemSwapCount])
        if slot >= 0 then
            call RemoveItem(UnitItemInSlot(c, slot))
            call UnitAddItemToSlotById(c, ItemSwapTo[ItemSwapCount], slot)
        endif
    endif
endloop
set c = null
endfunction
function ItemSwapLater takes unit c, integer fromId, integer toId returns nothing
local integer i = 0
loop
    exitwhen i >= ItemSwapCount
    if ItemSwapUnit[i] == c and ItemSwapFrom[i] == fromId then
        return
    endif
    set i = i + 1
endloop
set ItemSwapUnit[ItemSwapCount] = c
set ItemSwapFrom[ItemSwapCount] = fromId
set ItemSwapTo[ItemSwapCount] = toId
set ItemSwapCount = ItemSwapCount + 1
if ItemSwapCount == 1 then
    if ItemSwapClock == null then
        set ItemSwapClock = CreateTimer()
    endif
    call TimerStart(ItemSwapClock, 0.0, false, function ItemSwapApply)
endif
endfunction
function FixCloneModel takes nothing returns nothing
local timer t = GetExpiredTimer()
local integer h = GetHandleId(t)
local unit c = LoadUnitHandle(hs,h,0)
local integer n = LoadInteger(hs,h,1) + 1
local player p = GetOwningPlayer(c)
call SaveInteger(hs,h,1,n)
// Bunshin Scroll / Evolved: the caster is hidden for the image delay. The moment it shows up
// again (images spawned) the owner always keeps only the hero selected (not tied to AUTO SELECT HERO).
if not LoadBoolean(hs,h,2) and c != null and ((n >= 5 and not IsUnitHidden(c)) or n >= 43) then
call SaveBoolean(hs,h,2,true)
// 01.12: the round ended while the caster was hidden. Round end moved it to the pick zone, but the
// native Mirror Image puts it back next to the arena cast point: return it and drop its images.
static if LIBRARY_KillmeProgress then // TEST-карты собираются без Killme.j
if LoadInteger(hs,h,3) != CurrentRound and not IsUnitType(c, UNIT_TYPE_DEAD) then
call KM_Unstick(c)
endif
endif
if GetLocalPlayer() == p and not IsUnitType(c, UNIT_TYPE_DEAD) then
call ClearSelection()
call SelectUnit(c, true)
endif
endif
// 1.3 sec (43 ticks of 0.03): fix the model and stop.
if n < 43 then
set p = null
set c = null
set t = null
return
endif
call FixModel(c)
call PauseTimer(t)
call FlushChildHashtable(hs,h)
set p = null
set c = null
set t = null
endfunction
function BuffUnitOnce takes unit c, unit u, integer id,integer level, string order returns nothing
            local integer i = GetPlayerId(GetOwningPlayer(c))
            if castitem1[i] == null or GetWidgetLife(castitem1[i]) < 1 then
                set castitem1[i] = CreateUnit( Player( PLAYER_NEUTRAL_PASSIVE ), 'h0C9', GetRectCenterX( gg_rct_Caster ), GetRectCenterY( gg_rct_Caster ), 0 )
                call UnitAddAbility(castitem1[i], id)
            endif
            if level > 0 then
                call SetUnitAbilityLevel(castitem1[i], 'A06F', level)
                call SetUnitFacing(castitem1[i], GAngle(castitem1[i], u) * bj_RADTODEG)
                call IssueTargetOrder(castitem1[i], order, u)
            endif
        endfunction
// Short shared vision for every real item cast, before item-specific dispatch.
// Reveals terrain to the caster's side without detecting invisible units.
function ItemActiveVision takes unit c, unit td, real x, real y, ability ab returns nothing
    local real radius = RMaxBJ(750.0, 1.5 * BlzGetAbilityRealLevelField(ab, ABILITY_RLF_AREA_OF_EFFECT, IMaxBJ(0, GetUnitAbilityLevel(c, GetSpellAbilityId()) - 1)))
    // The instant foundation has zero native area; the ally heal still has one.
    if GetSpellAbilityId() == 'A10D' then
        set radius = RMaxBJ(radius, HashiramaCells_AllyAoe * 1.5)
    endif
    if td != null then
        set x = GetUnitX(td)
        set y = GetUnitY(td)
    elseif x == 0.0 and y == 0.0 and BlzGetAbilityIntegerLevelField(ab, ABILITY_ILF_TARGET_TYPE, 0) < 2 then
        set x = GetUnitX(c)
        set y = GetUnitY(c)
    endif
    call VisionTimed(GetOwningPlayer(c), x, y, radius, 2.0)
endfunction
// Both tiers share a cooldown and the original six timed ability stacks.
function ItemsCast_AddStatStack takes unit c, boolean magic returns nothing
    local integer itemId = MihawkEvolved_ID
    local integer cooldownId = 'A07E'
    local integer slots = EvolvedStatStackMax
    local integer index = 0
    local integer abilityId
    if magic then
        set itemId = BlackHeartEvolved_ID
        set cooldownId = 'A01I'
    endif
    if HasCachedItem(c, itemId) == 0 then
        set slots = 6
        if magic then
            set itemId = 'I00H'
        else
            set itemId = 'I01I'
        endif
    endif
    if HasCachedItem(c, itemId) == 0 or BlzGetUnitAbilityCooldownRemaining(c, cooldownId) > 0.0 then
        return
    endif
    loop
        exitwhen index >= slots
        set abilityId = GearStackItemAbility(magic, index)
        if GetUnitAbilityLevel(c, abilityId) == 0 then
            call UnitAddAbility(c, abilityId)
            call GearStackItemCharges(c, UnitItemInSlot(c, IsItemInInventory3(c, itemId)))
            call MyRemoveAbility(c, 35.0, abilityId, 1)
            call BlzStartUnitAbilityCooldown(c, cooldownId, 2.0)
            return
        endif
        set index = index + 1
    endloop
endfunction

function ItemsCast takes unit c, unit td, real x,real y, integer id returns nothing
local real r = 0
local real x1 = 0
local real y1 = 0
local real sr = 0
local real cd 
local boolean hiraishinEnemy
local boolean hiraishinQuick
local real r1 = 0
local integer i = GetPlayerId(GetOwningPlayer(c))
local real a = GAngle2(c,x,y)
// 04.12: Snowball (arena pickup) - no damage, no item procs/stacks: handled entirely in SnowballItem.
static if LIBRARY_SnowballItem then
    if id == Snowball_AbilID then
        call Snowball_Throw(c, td, x, y)
        return
    endif
endif
// Native instant buttons have zero area; give item actives explicit cast vision.
if BlzGetAbilityBooleanField(GetSpellAbility(), ABILITY_BF_ITEM_ABILITY) then
    call ItemActiveVision(c, td, x, y, GetSpellAbility())
    call DecorRemove(c, GetUnitX(c), GetUnitY(c), 150.0, ItemActive_DecorDamage)
endif
set SacredGearBooster_CastAbil = id
set SacredGearBooster_Proc = false
if GetUnitAbilityLevel(c,'B00D')>0 then 
call SilenceUnit(c,c,Erza6R_Silence)
call UnitRemoveAbility(c,'B00D')
endif
/*if id == 'A0GH' then 
if IsItemInInventory(c,'I00T')>0 then 
call RemoveItem(UnitItemInSlot(c,IsItemInInventory3(c,'I00T')))
call UnitAddItemById(c,'I03U')
elseif IsItemInInventory(c,'I03U')>0 then
call RemoveItem(UnitItemInSlot(c,IsItemInInventory3(c,'I03U')))
call UnitAddItemById(c,'I00T')
endif
endif*/
static if LIBRARY_ItemsSpells then
    call ItemsAnime_Cast(c, td, x, y, id)
endif
static if LIBRARY_ItemsSpells then
    call ItemsElements_Cast(c, td, x, y, id)
endif
if id == 'A0BZ' then 
if IsItemInInventory(c,'I024')>0 then
call ItemSwapLater(c,'I024','I025')
elseif IsItemInInventory(c,'I025')>0 then
call ItemSwapLater(c,'I025','I024')
endif
endif
if id == 'A0G0' or  id == 'A0G1'  or  id == 'A0FD' then
if IsItemInInventory(c,'I02T')>0 then
call ItemSwapLater(c,'I02T','I03E')
elseif IsItemInInventory(c,'I03E')>0 then
call ItemSwapLater(c,'I03E','I03F')
elseif IsItemInInventory(c,'I03F')>0 then
call ItemSwapLater(c,'I03F','I02T')
endif
endif
if id == 'A0E4' then 
call BuffUnitOnce(c,c,'A0E5',1,"innerfire")
endif
if id == 'A02I' or id == BunshinScrollEvolved_Abi_ID then 
if id == BunshinScrollEvolved_Abi_ID then
// Evolved: invisible through the 1 sec image delay and BunshinScrollEvolved_InvisTime after it.
call UnitAddAbility(c, BunshinScrollEvolved_Invis_ID)
call MyRemoveAbility(c, 1.0 + BunshinScrollEvolved_InvisTime, BunshinScrollEvolved_Invis_ID, 1)
endif
if clonetimer[i] == null then 
set clonetimer[i] = CreateTimer()
endif
call FlushChildHashtable(hs,GetHandleId(clonetimer[i]))
call SaveUnitHandle(hs,GetHandleId(clonetimer[i]),0,c)
call SaveInteger(hs,GetHandleId(clonetimer[i]),3,CurrentRound)
call TimerStart(clonetimer[i],0.03,true, function FixCloneModel)
endif
if id == 'A0AL' then 
call DebuffClear(c)
call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_manaimpact.mdl",c,"origin"))
endif
// --- Heal Angel ---
if id == 'A02U' then
call BuffUnit1(c, c, AngelBlessing_BuffLevel)
call HPSLoud(c, c, GetUnitState(c, UNIT_STATE_MAX_LIFE) * (AngelBlessing_Heal / 100.0), AngelBlessing_Duration, AngelBlessing_Buff_ID)
endif
if id == 'A0HY' then 
call ShikiKnifeEvolved_Start(c,x,y)
endif
if id == NaofumiShield_ID then 
call Naofumi_Start(c)
endif 
if id == TurboNeko_ID then 
call TurboNeko_Start(c,td)
endif 
if id == TurboNekoEvolved_Abi_ID then
call TurboNekoEvolved_Start(c,td)
endif
if id == Raijin_Wrath_ID then 
call RaijinWrath_Start(c,x,y)
endif
if id == Rhitta_ID then 
call Rhitta_Start(c,x,y)
endif
if id == Kusanagi_Abi_ID then
if HasCachedItem(c, KusanagiFire_ID) > 0 or HasCachedItem(c, KusanagiWater_ID) > 0 or HasCachedItem(c, KusanagiElectro_ID) > 0 then
call BlzStartUnitAbilityCooldown(c, id, KusanagiGrade_Cooldown)
endif
call Kusanagi_Start(c,x,y)
endif
if id == HashiramaCells_Abi_ID then
call HashiramaCells_Start(c)
endif
if id == TuskBarrel_ID then 
call TuskBarrel_Start(c,x,y)
endif
if id == Shark_Trail_ID then 
call SharkTrail_Start(c,td)
endif
if id == RedFlower_ID then 
call RedFlower_Start(c,td)
endif
if id == RockleeWeights_ID then 
call RockleeWeight_Start(c,x,y)
endif
if id == Chogurt_ID then 
call Chogurt_Start(c,x,y)
endif
if id == RedCup_ID then 
call RedCup_Start(c,x,y)
endif
if id == SakuraSesshou_ID then 
call SakuraSesshou_Start(c,x,y)
endif
if id == HokageHat_ID then
call SetMpCurrent(td,-HokageHat_Manaburn)
call RootUnit(c,td,HokageHat_RootTime)
call DamageSource('I00U')
call ErzaPassive(c,td,12) // Dendro
if GetUnitTypeId(c) == Bambietta_ID and IsUnitEnemy(td,GetOwningPlayer(c)) and BlzGetUnitAbilityCooldownRemaining(c,BambiettaG_ID)==0 and GetHeroLevel(c)>=BambiettaG_Lvl_CD then 
call BambiettaG_Start(c)
call BambiettaG2_Start(c,GetUnitX(td),GetUnitY(td))
endif
call EUTU3(EffectSpawn("war3mapImported\\wos_1hongse_2blue.mdl",GetUnitX(td),GetUnitY(td),1,1,1,1),HokageHat_RootTime,1,td,'BEer') // ends with the root buff
call EUTU3(EffectSpawn("war3mapImported\\wos_s225.mdl",GetUnitX(td),GetUnitY(td),1,1,1,1),HokageHat_RootTime,1,td,'BEer')
endif
if id == HokageHatEvolved_ID then
if GetUnitTypeId(c) == Bambietta_ID and IsUnitEnemy(td,GetOwningPlayer(c)) and BlzGetUnitAbilityCooldownRemaining(c,BambiettaG_ID)==0 and GetHeroLevel(c)>=BambiettaG_Lvl_CD then 
call BambiettaG_Start(c)
call BambiettaG2_Start(c,x,y)
endif
call HokageHatEvolved_Start(c,x,y)
endif
if id == Hiraishin_ID or id == HiraishinEvolved_Abi_ID then
set hiraishinEnemy = IsUnitEnemy(td, GetOwningPlayer(c))
set hiraishinQuick = not hiraishinEnemy or GetUnitAbilityLevel(td, 'B02R') > 0
if id == HiraishinEvolved_Abi_ID then
    set cd = HiraishinEvolved_Recharge
    if not hiraishinEnemy then
        set cd = RMinBJ(cd, Hiraishin_AllyCooldown)
    elseif hiraishinQuick then
        set cd = RMinBJ(cd, Hiraishin_MarkCooldown) // 08.12: marked enemy 9 sec (was 50% = 7.5)
    endif
    if not HiraishinEvolved_Spend(c, cd) then
        return
    endif
endif
call BlinkEff(c)
call MakeSound("war3mapimported\\Item_Hiraishin")
call DestroyEffect(EffectSpawn("war3mapImported\\wos_1jinse_94.mdl",GetUnitX(c),GetUnitY(c),1,1,1,1))
call DestroyEffect(EffectSpawn("war3mapImported\\wos_0713.mdl",GetUnitX(c),GetUnitY(c),1,1,1,125))
call PosUnit(c,GetUnitX(td)+50*Cos(GAngle(c,td)),GetUnitY(td)+50*Sin(GAngle(c,td)))
if GetUnitTypeId(c) == Bambietta_ID and IsUnitEnemy(td,GetOwningPlayer(c)) and BlzGetUnitAbilityCooldownRemaining(c,BambiettaG_ID)==0 and GetHeroLevel(c)>=BambiettaG_Lvl_CD then 
call BambiettaG_Start(c)
call BambiettaG2_Start(c,GetUnitX(td),GetUnitY(td))
endif
if hiraishinEnemy then
    if id == HiraishinEvolved_Abi_ID then
        call DamageSource(HiraishinEvolved_ID)
    else
        call DamageSource('I01N')
    endif
    // 26.11: physical ability damage, not an attack (no on-attack procs such as Barragan G).
    call dmgphys(c, td, Hiraishin_DamageBase + Hiraishin_Damage * GetMainStatValue(c, true))
    call BuffUnit01(c, td, 'A0GC', "curse", 1)
else
    // 08.12: the ally gets the mana Hiraishin cost (a transfer); the caster gets nothing back.
    call SetMpCurrent(td, BlzGetUnitAbilityManaCost(c, id, GetUnitAbilityLevel(c, id) - 1))
endif
if id == Hiraishin_ID and (hiraishinQuick or SacredGearBooster_Proc) then
    set cd = BlzGetUnitAbilityCooldown(c, id, GetUnitAbilityLevel(c, id) - 1)
    if not hiraishinEnemy then
        set cd = RMinBJ(cd, Hiraishin_AllyCooldown)
    elseif hiraishinQuick then
        set cd = RMinBJ(cd, Hiraishin_MarkCooldown) // 08.12: marked enemy 9 sec (was 50% = 7.5)
    endif
    if SacredGearBooster_Proc then
        set cd = RMaxBJ(0.01, cd - SacredGearBooster_ItemCDReduce)
    endif
    call CD_Start(c, 0.03, id, cd)
endif
call BlinkEff(c)
call SetUnitX(c,GetUnitX(c))
call SetUnitY(c,GetUnitY(c))
call IssueTargetOrder(c,"attack",td)
call DestroyEffect(EffectSpawn("war3mapImported\\wos_1jinse_94.mdl",GetUnitX(c),GetUnitY(c),1,1,1,1))
call DestroyEffect(EffectSpawn("war3mapImported\\wos_0713.mdl",GetUnitX(c),GetUnitY(c),1,1,1,125))
call DestroyEffect(EffectSpawn("war3mapImported\\wos_1daji_4.mdl",GetUnitX(td),GetUnitY(td),1,1,1,125))
endif
/*
if BlzGetUnitAbilityCooldown(c,id,GetUnitAbilityLevel(c,id)-1)>=3 and HasCachedItem(c,'I00U')>0 and BlzGetUnitAbilityCooldownRemaining(c,'A05H')==0  then 
call SetHpCurrent(c,GetUnitState(c,UNIT_STATE_MAX_LIFE)*0.025)
call BlzStartUnitAbilityCooldown(c,'A05H',2.5)
call DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\Undead\\VampiricAura\\VampiricAuraTarget.mdl",c,"origin"))
endif*/
if (HasCachedItem(c,'I012')>0 or HasCachedItem(c,FairyTailEvolved_ID)>0) and BlzGetUnitAbilityCooldown(c,id,GetUnitAbilityLevel(c,id)-1)>=3  and BlzGetUnitAbilityCooldownRemaining(c,'A04Y')==0 and GetUnitState(c, UNIT_STATE_MANA) <= GetUnitState(c, UNIT_STATE_MAX_MANA) * 0.95 then
call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_az_siwenpf1_w1.mdl",c,"origin"))
set r1 = FairyTailEmblem_ManaRestoreStatic + (GetUnitState(c,UNIT_STATE_MAX_MANA)*(FairyTailEmblem_ManaRestorePercent/100))
call SetMpCurrent(c,r1)
if HasCachedItem(c,FairyTailEvolved_ID)>0 then
call SetHpCurrent2(c,c,FairyTailEmblem_HpRestoreStatic + GetUnitState(c,UNIT_STATE_MAX_LIFE)*FairyTailEvolved_HpRestorePercent/100)
else
call SetHpCurrent2(c,c,FairyTailEmblem_HpRestoreStatic)
endif
call BlzStartUnitAbilityCooldown(c,'A04Y',FairyTailEmblem_CD )
endif   
// Mihawk / Black Heart stacks: actives with a cooldown of 3 s or more. Hiraishin Evolved keeps only a
// 2 s native lock between charges; its real cooldown is the charge recharge (HiraishinEvolved_Recharge = 15).
if BlzGetUnitAbilityCooldown(c, id, GetUnitAbilityLevel(c, id)-1) >= 3.0 or (id == HiraishinEvolved_Abi_ID and HiraishinEvolved_Recharge >= 3.0) then
    call ItemsCast_AddStatStack(c, true)
    call ItemsCast_AddStatStack(c, false)
endif
 if id == 'A00Y' or id == IncursioEvolved_Abi_ID then
 call ImmuneToPushDebuff(c)
 set a = GetUnitFacing(c)*bj_DEGTORAD
 set sr = Incursio_OrderAhead
 if id == IncursioEvolved_Abi_ID then
 set sr = IncursioEvolved_OrderAhead
 endif
 call MUEWithMoveOrder(c, Incursio_Range, 0.3, a, sr)
 call BuffUnitMS(c,c,0.2)
 if id == IncursioEvolved_Abi_ID then
 call IncursioEvolved_Start(c)
 endif
 call GearIssueMoveAhead(c, a, Incursio_Range + sr)
 elseif id == FunnyBarrel_ID then 
 call FunnyBarrel_Start(c,x,y)
  elseif id == TsuchikageHat_ID then 
 call TsuchikageHat_Start(c,td)
 elseif id == TsuchikageHatEvolve_ID then 
 call TsuchikageHatEvolve_Start(c,td)
 elseif id == FunnyPresent_ID then 
 call FunnyPresent_Start(c,x,y)
 endif 
  if id == 'A02T' then 
  
 endif 
 if id == 'A01B' or id == UraharaSetEvolved_Abi_ID then
 set r = UraharaSet_Range
 if id == UraharaSetEvolved_Abi_ID then
 set r = UraharaSetEvolved_Range
 endif
 if SR3(c,x,y) > r  then 
 set sr = r 
 else
 set sr = SR3(c,x,y)
 endif
 set x = GetUnitX(c)+sr*Cos(a)
 set y = GetUnitY(c)+sr*Sin(a)
 call DestroyEffect(EffectSpawn("war3mapImported\\wos_Mdx_Effect_MirrorImage_Black.mdx",GetUnitX(c),GetUnitY(c), GetUnitFacing(c), 1.5, 1.8, 0))
call PosUnit(c,x,y)
 call DestroyEffect(EffectSpawn("war3mapImported\\wos_Mdx_Effect_MirrorImage_Black.mdx",GetUnitX(c),GetUnitY(c), GetUnitFacing(c), 1.5, 1.8, 0))
 endif
call SacredGearBooster_ItemCast(c,id)
set SacredGearBooster_CastAbil = 0
endfunction
