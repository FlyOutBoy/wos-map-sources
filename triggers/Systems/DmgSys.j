globals
    // Hashed once at map load (was StringHash(...) on every call).
        integer SH_DmgSys_ALUCARD_PAS = StringHash("Alucard pas")
        integer SH_INORI_SPELL_VAMP_DMG = StringHash("Inori Spell Vamp") // 03.12c Inori E lifesteal %, InoriForm_Sync
        integer SH_DmgSys_ALUCARD_PAS_VISION = StringHash("Alucard pas vision")
        integer SH_DmgSys_ATK_COUNT = StringHash("atk count")
        integer SH_DmgSys_BANKAI_1_ST_ACTIVATED = StringHash("bankai 1-st activated")
        integer SH_DmgSys_BARRAGAN_T = StringHash("barragan t")
        integer SH_DmgSys_DEF_T = StringHash("def t")
        integer SH_DmgSys_DMG_B_E = StringHash("dmg b e")
        integer SH_DmgSys_ERZA_4_TT = StringHash("erza 4 tt")
        integer SH_DmgSys_ERZA_G2_MAG = StringHash("Erza G2 mag")
        integer SH_DmgSys_ERZA_G2_PHYS = StringHash("Erza G2 phys")
        integer SH_DmgSys_E_ARMOR_ACTIVE = StringHash("e armor active")
        integer SH_DmgSys_FRIEREN_F_DMG = StringHash("frieren f dmg")
        integer SH_DmgSys_GOJO_E = StringHash("gojo e")
        integer SH_DmgSys_INSTINCT = StringHash("instinct")
        integer SH_DmgSys_MODE_DEF = StringHash("mode def")
        integer SH_DmgSys_MODE_R = StringHash("mode r")
        integer SH_DmgSys_MODE_T = StringHash("mode t")
        integer SH_DmgSys_MORPH_E = StringHash("morph e")
        integer SH_DmgSys_MORPH_R = StringHash("morph r")
        integer SH_DmgSys_NAOFUMI_SHIELD = StringHash("naofumi shield")
        integer SH_DmgSys_PATRIOT_EE = StringHash("patriot ee")
        integer SH_DmgSys_RAIDEN_T = StringHash("raiden t")
        integer SH_DmgSys_RAIDEN_W = StringHash("raiden w")
        integer SH_DmgSys_RIMURU_F = StringHash("rimuru f")
        integer SH_DmgSys_RIMURU_R3_INVUL = StringHash("rimuru r3 invul")
        integer SH_DmgSys_TYPE_SWORD = StringHash("type sword")
        integer SH_DmgSys_YAMAMOTO_FR = StringHash("yamamoto fr")
        integer SH_DmgSys_ZERO_KAI_DMG = StringHash("zero kai dmg")
endglobals
globals 
boolean I02H_ReflectActive = false
boolean QuincyCrossDamageActive = false
boolean MurasameTrigger = false
boolean KurikaraTrigger = false
boolean AshisogiTrigger = false // Ashisogi Jizo poison tick in progress
// Доля бонуса пассивки в уроне атаки, который вернул последний AttackCheck (Alter Saber F).
// Ставится последней строкой AttackCheck (после вложенных уронов) и читается сразу после вызова.
real DmgSys_AttackPassiveShare = 0.0
integer DmgSys_AttackPassiveSource = 0
endglobals
// Applied exactly once to the source damage before DamageCheck/shield previews.
function CrocodileG_OffensiveDamage takes unit c, unit td, real amount returns real
    local real maxMana
    local real missingPercent
    static if LIBRARY_CrocodileSpells then
        if amount > 0.0 and GetUnitTypeId(c) == Crocodile_ID and IsUnitType(c,UNIT_TYPE_HERO) and not IsUnitIllusion(c) and IsUnitEnemy(td,GetOwningPlayer(c)) and GetUnitAbilityLevel(c,CrocodileG_ID) > 0 then
            set maxMana = GetUnitState(td,UNIT_STATE_MAX_MANA)
            if maxMana > 0.0 then
                set missingPercent = 100.0*(1.0-GetUnitState(td,UNIT_STATE_MANA)/maxMana)
                set amount = amount*(1.0+RMinBJ(CrocodileG_MaxBonus,RMaxBJ(0.0,missingPercent)*CrocodileG_MissingScale))
            endif
        endif
    endif
    return amount
endfunction

// Only a positive final spell hit depletes mana. F uses dmgatk and is excluded.
function CrocodileG_AppliedSpellHit takes unit c, unit td, real amount, integer typedmg, boolean isAttack returns nothing
    local real maxMana
    static if LIBRARY_CrocodileSpells then
        if amount > 0.0 and not isAttack and (typedmg == 1 or typedmg == 2) and GetUnitTypeId(c) == Crocodile_ID and IsUnitType(c,UNIT_TYPE_HERO) and not IsUnitIllusion(c) and IsUnitEnemy(td,GetOwningPlayer(c)) and GetUnitAbilityLevel(c,CrocodileG_ID) > 0 then
            set maxMana = GetUnitState(td,UNIT_STATE_MAX_MANA)
            if maxMana > 0.0 and CrocodileG_CanDrainMana(c,td) then
                call SetMpCurrent(td,-CrocodileG_ManaDrain*maxMana)
            endif
        endif
    endif
endfunction

function checkdmgsys takes nothing returns boolean
    return GetEventDamage() >= 1 and GetUnitAbilityLevel(GetTriggerUnit(), 'Avul') == 0
endfunction
function AttackCheck takes unit c, unit td, real dmg returns real
    local real x = GetUnitX(td)
    local real y = GetUnitY(td)
    local real a
    local integer i
    local integer k = 0
    local real dmg2
    local integer atk
    local integer sourceId = GetUnitTypeId(c)
    local integer sourceHid = GetHandleId(c)
    local integer sourceOwnerHid = GetHandleId(GetOwningPlayer(c))
    local real passiveBonus = 0.0
    local real passiveShare = 0.0
    local integer passiveSource = 0


    if sourceId == Erza_ID and IsUnitPaused(c) == false and LoadInteger(hs, sourceHid, KEY_ERZA_G2_ACTIVE) > 0 and LoadInteger(hs, sourceHid, KEY_ERZA_G2_TYPE) == 1 and SR2(c, td) <= Erza6E_RangePassiveWork and BlzGetUnitAbilityCooldownRemaining(c, Erza6E_ID) == 0 then
        call Erza6E_Start(c, td)
        call BlzStartUnitAbilityCooldown(c, Erza6E_ID, BlzGetUnitAbilityCooldown(c, Erza6E_ID, GetUnitAbilityLevel(c, Erza6E_ID) - 1))
        call ErzaOverload_OnCast(c, Erza6E_ID)
    endif
    // Ch'en G (06.12): атака и он-хит W (GearAttackOnHit) -> доп. урон типом, к которому цель уязвимее.
    static if LIBRARY_ChenSpells then
        if sourceId == Chen_ID and dmg > 0.0 and (BlzGetEventIsAttack() or (GearAttackCheckSource == c and GearAttackCheckTarget == td)) then
            call ChenG_OnAttack(c, td)
        endif
    endif
    if dmg> 0 then
    
    if MurasameTrigger == false and HasCachedItem(c, 'I03Y') > 0 then
    call Murasame_Start(c, td)
endif
    if GetUnitTypeId(c) == AinzW_Unit_ID then 
    call DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\Other\\Stampede\\StampedeMissileDeath.mdl", td, "chest"))
    endif
    if GetUnitTypeId(c) == Raiden_ID then 
    call RaidenAtk_Start(c,td)
    //call BJDebugMsg("S")
    endif
    if sourceId == Laxus_ID then
        call LaxusG_OnAttack(c, td)
    endif
    if sourceId == Tsuna_ID then
        call TsunaCambio_OnAttack(c, td)
    endif
    if GetUnitAbilityLevel(c, TakeshiW2_Buff_ID) > 0 and SR2(c, td) < TakeshiW2_Range then
        call UnitRemoveAbility(c, TakeshiW2_Buff_ID)
        call TakeshiW2_Act(c, td)
    endif
    if GetUnitAbilityLevel(c, KiritoR_AS) > 0 and not GearDamageAttackFollowup then //and LoadInteger(hs, sourceOwnerHid, StringHash("r atk count")) < 13 then // Kirito R
        call KiritoR_Attack(c, td, dmg)
    endif
    if GetUnitAbilityLevel(c, TsunaW_Buff_ID) > 0 then
        call RootUnit(c, td, TsunaW_Root)
        set dmg2 = GetHeroAgi( c , true) * ( TsunaW_DamageAgiBase + ( TsunaW_DamageAgiStep * ( GetUnitAbilityLevel( c , TsunaW_ID) - 1 ) ) )
        set dmg2 = dmg2 + TsunaW_Damage2StaticBase + ( TsunaW_Damage2StaticStep * ( GetUnitAbilityLevel( c , TsunaW_ID) - 1 ) )
        call DamageSource('A083')
        call NextDmg(c, td, dmg2, 0, 0.05)
        call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_file00003436.mdl", td, "chest"))
        call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_az_nevermoreice_x.mdl", td, "origin"))
    endif
    if sourceId == KenjakuQ2_Dummy_ID then
        call DestroyEffect(EffectSpawn("war3mapimported\\wos_1baozha_90.mdx", x, y, GetRandomReal(0, 359), 1, 1.25, 1))
    endif
    if GetUnitAbilityLevel(c, MahoragaE2_Buff_ID) > 0 and sourceId == Mahoraga_ID then
        call MahoragaE2Act_Start(c, td)
    endif
    if GetUnitAbilityLevel(c, PatriotG_ID) > 0 and BlzGetUnitAbilityCooldownRemaining(c,PatriotG_ID)==0 then
        call PatriotPas(c,td)
    endif
    if sourceId == Takeshi_ID and LoadInteger(hs, sourceHid, KEY_MODE_G) == 1 then
        call DamageSource(TakeshiG_ID)
        call ErzaPassive(c, td, 2)
    endif
    // 26.11: item extra hits dealt as attacks (Dark Repulser / Lostvayne, Hiraishin, ...)
    // also land here (typedmg 0) and each stacked one more 3 s burn - only real hits burn.
    if sourceId == Barragan_ID and LoadInteger(hs, sourceOwnerHid, SH_DmgSys_MORPH_E) > 0 and not (GearDamageActiveSource >= 'I000' and GearDamageActiveSource <= 'Izzz') then
    // 26.11: E attack = +1 G stack, E + T attack = +2 stacks (one burn, not two).
    if LoadInteger(hs, sourceHid, SH_DmgSys_BARRAGAN_T) > 0 then
        call BarraganPassiveBurnStacks(c, td, 2)
    else
        call BarraganPassiveBurn(c, td)
    endif
    if LoadInteger(hs, sourceHid, SH_DmgSys_BARRAGAN_T) > 0 then
        call DamageSource('A0B5')
        call NextDmg(c,td,BarraganT_AtkDmg*GetHeroInt(c,true),0,0.1)
        call DestroyEffect(AddSpecialEffectTarget("war3mapimported\\wos_Ldeff (262)", td, "chest"))
    endif
    endif
    if sourceId == Bambietta_ID and GetHeroLevel(c)>=BambiettaG_Lvl_CD and SR2(c,td)<BlzGetUnitWeaponRealField(c, UNIT_WEAPON_RF_ATTACK_RANGE, 0) + 100 and BlzGetUnitAbilityCooldownRemaining(c,BambiettaG_ID)==0  then 
    call BambiettaG_Start(c)
    call BambiettaG2_Start(c,x,y)
    endif
    
    if sourceId == Erza_ID then
        if LoadInteger(hs, sourceHid, SH_DmgSys_TYPE_SWORD) > 0 then
            set k = LoadInteger(hs, sourceHid, SH_DmgSys_TYPE_SWORD)
            if k < 4 then
                if k == 1 then
                    call DamageSource(ErzaQ_ID)
                elseif k == 2 then
                    call DamageSource(ErzaW_ID)
                else
                    call DamageSource(ErzaE_ID)
                endif
                call ErzaPassive(c, td, k)
            elseif k == 4 then
                if LoadInteger(hs, sourceHid, SH_DmgSys_ATK_COUNT) == 0 then
                    call DamageSource(ErzaQ_ID)
                    call ErzaPassive(c, td, 1)
                    call SaveInteger(hs, sourceHid, SH_DmgSys_ATK_COUNT, 1)
                else
                    call DamageSource('A02W')
                    call ErzaPassive(c, td, 2)
                    call SaveInteger(hs, sourceHid, SH_DmgSys_ATK_COUNT, 0)
                endif
            elseif k == 5 then
                if LoadInteger(hs, sourceHid, SH_DmgSys_ATK_COUNT) == 0 then
                    call DamageSource(ErzaQ_ID)
                    call ErzaPassive(c, td, 1)
                    call SaveInteger(hs, sourceHid, SH_DmgSys_ATK_COUNT, 1)
                else
                    call DamageSource(ErzaE_ID)
                    call ErzaPassive(c, td, 3)
                    call SaveInteger(hs, sourceHid, SH_DmgSys_ATK_COUNT, 0)
                endif
            elseif k == 6 then
                if LoadInteger(hs, sourceHid, SH_DmgSys_ATK_COUNT) == 0 then
                    call DamageSource(ErzaE_ID)
                    call ErzaPassive(c, td, 3)
                    call SaveInteger(hs, sourceHid, SH_DmgSys_ATK_COUNT, 1)
                else
                    call DamageSource('A02W')
                    call ErzaPassive(c, td, 2)
                    call SaveInteger(hs, sourceHid, SH_DmgSys_ATK_COUNT, 0)
                endif
            endif
        endif
        if LoadInteger(hs, sourceHid, SH_DmgSys_ERZA_4_TT) == 1 and IsUnitPaused(c) == false then
            call DamageSource('A03L')
            call NextDmg(c, td, Erza4TT_AdditionalAgiDmgPerAtk * GetHeroAgi(c, true), 0, 0.15)
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_Nanaya2Skill06Dred.mdl", GetUnitX(td), GetUnitY(td), 1.45, 1, 1.1, 125))
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_OPm (434)4.mdl", GetUnitX(td), GetUnitY(td), 0, 2, 0.6, 1))
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_Mdx_Effect_MirrorImage_Black.mdx", GetUnitX(c), GetUnitY(c), GAngle(c, td) * bj_RADTODEG, 1, 1.8, 0))
            call SetUnitX(c, x + 130 * Cos(GAngle(c, td)))
            call SetUnitY(c, y + 130 * Sin(GAngle(c, td)))
            call BlzSetUnitFacingEx(c, GAngle(c, td) * bj_RADTODEG)
            call IssueTargetOrder(c, "attack", td)
            call DestroyEffect(EffectSpawnColor("war3mapImported\\wos_blackblink.mdx", GetUnitX(c), GetUnitY(c), GAngle(c, td) * bj_RADTODEG, 2.5, 1.35, 0, 0, 0, 0, 255))
        endif
    endif
    if sourceId == Alucard_ID and LoadInteger(hs, sourceOwnerHid, SH_DmgSys_MORPH_R) == 0 then
        call DestroyEffect(EffectSpawn("war3mapImported\\wos_qqqqq.mdl", GetUnitX(td), GetUnitY(td), 0, 1, 1, 100))
    endif
    static if LIBRARY_InoriSpells then
        // Inori shoots Alucard's bullets (same hit flash); crystal shots shatter on their own.
        if sourceId == Inori_ID and not InoriCrystalMode(c) then
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_qqqqq.mdl", GetUnitX(td), GetUnitY(td), 0, 1, 1, 100))
        endif
        if sourceId == Inori_ID or sourceId == Inori2_ID then
            call InoriF_AttackStun(c, td) // 04.12: Lv. 25 F buff
        endif
    endif
    if LoadInteger(hs, sourceHid, SH_DmgSys_RAIDEN_T) > 0 then
        set a = GetRandomReal(0, 359)
        call EUTU2(EffectSpawn("war3mapimported\\wos_ld2209 (199).mdl", x, y, a, 0.85, 2.5, 90), 0.36, 90, td)
        call EUTU2(EffectSpawn("war3mapimported\\wos_BY_Wood_Effect_Order_DanGe_Stf_DaJi_1_3Purple.mdl", x, y, a, 1.25, 2.15, 135), 0.36, 135, td)
        set i = GetRandomInt(1, 3)
        call SetMpCurrentQuiet(c, RaidenT_AddManaPerHit / 100 * GetUnitState(c, UNIT_STATE_MAX_MANA))
        call StopSound(gg_snd_Hero_Raiden_T_Atk1, false, false)
        call StopSound(gg_snd_Hero_Raiden_T_Atk2, false, false)
        call StopSound(gg_snd_Hero_Raiden_T_Atk3, false, false)
        if i == 1 then
            call StartSound(gg_snd_Hero_Raiden_T_Atk1)
        elseif i == 2 then
            call StartSound(gg_snd_Hero_Raiden_T_Atk2)
        elseif i == 3 then
            call StartSound(gg_snd_Hero_Raiden_T_Atk3)
        endif
    endif
  
    if sourceId == AlterSaber_ID then
        set a = GAngle(c, td)
        set passiveBonus = AlterSaberF_Attack(c, LoadInteger(hs, sourceHid, SH_DmgSys_MODE_R) > 0)
        set dmg = dmg + passiveBonus
        // Damage Stats: прибавка F — своей строкой (доля удара), а не внутри «Attack».
        if passiveBonus > 0.0 and dmg > 0.0 then
            set passiveSource = AlterSaberF_ID
            set passiveShare = RMinBJ(1.0, passiveBonus/dmg)
        endif
        if GetHeroLevel(c) >= 35 and BlzGetUnitAbilityCooldownRemaining(c, AlterSaberQ_ID) > 0 then
            call BlzStartUnitAbilityCooldown(c, AlterSaberQ_ID, BlzGetUnitAbilityCooldownRemaining(c, AlterSaberQ_ID) - 1)
        endif
        call EUTU2_3(EffectSpawn("war3mapImported\\wos_Satsu-WWSFX-1.mdx", x, y, a * bj_RADTODEG, 1.25, 2., 75), 0.76, 75, td)
    endif
    endif
     
    if BlzGetEventIsAttack() then
        static if LIBRARY_CrocodileSpells then
            set dmg = Crocodile_Attack(c,td,dmg)
        endif
        set dmg = GearDamageRun(c, td, dmg, 0, 0)
    endif
    call AlterSaberW_PasTrigger(c, td)
    // Последним действием: вложенные уроны выше могли перезаписать глобалы.
    set DmgSys_AttackPassiveShare = passiveShare
    set DmgSys_AttackPassiveSource = passiveSource
    return dmg
endfunction
// Lostvayne / Dark Repulser: extra hit on a cooldown. Native attacks (DamageCheck) and ability on-hit (bridge below).
function DmgSys_LostvayneHit takes unit c, unit td returns nothing
    // Dark Repulser (Lostvayne upgrade): the same extra hit on a shorter cooldown; replaces Lostvayne.
    if HasCachedItem(c, DarkRepulser_ID) > 0 then
        if GetUnitAbilityLevel(c, DarkRepulser_CD_ID) > 0 and BlzGetUnitAbilityCooldownRemaining(c, DarkRepulser_CD_ID) == 0 then
            call DamageSource(DarkRepulser_ID)
            call NextDmg(c,td,GetAttack(c) * ItemOnHitFactor(c),2,0.51)
            call DestroyEffect(AddSpecialEffectTarget("war3mapimported\\wos_daoguang_blue_hitsword.mdx",td,"origin"))
            call BlzStartUnitAbilityCooldown(c,DarkRepulser_CD_ID,DarkRepulser_CD)
        endif
    elseif HasCachedItem(c,'I03X') > 0 and GetUnitAbilityLevel(c, 'A0HT') > 0 and BlzGetUnitAbilityCooldownRemaining(c, 'A0HT') == 0 then
        call DamageSource('I03X')
        call NextDmg(c,td,GetAttack(c) * ItemOnHitFactor(c),2,0.51)
        call DestroyEffect(AddSpecialEffectTarget("war3mapimported\\wos_daoguang_blue_hitsword.mdx",td,"origin"))
        call BlzStartUnitAbilityCooldown(c,'A0HT',1)
    endif
endfunction

// GearAttackOnHit (Systems2): эффекты атаки для спеллов, которые «бьют как атака» (Altair G-способности).
// Кроме AttackCheck — предметы, которые в DamageCheck висят только на нативной атаке: Lostvayne/Dark Repulser, Samehada.
function DmgSys_AttackCheckBridge takes nothing returns boolean
    local unit c = GearAttackCheckSource
    local unit td = GearAttackCheckTarget
    local boolean blocked = false
    static if LIBRARY_ItemsSpells then
        set blocked = GetUnitAbilityLevel(td, Tekkai_Buff_ID) > 0 // Tekkai: как у атаки, он-хит не проходит
    endif
    if not blocked and IsUnitEnemy(td, GetOwningPlayer(c)) then
        call DmgSys_LostvayneHit(c, td)
        static if LIBRARY_ItemsSpells then
            call ItemsAnime_OnAttack(c, td) // Samehada
        endif
    endif
    set GearAttackCheckAmount = AttackCheck(c, td, GearAttackCheckAmount)
    set c = null
    set td = null
    return false
endfunction
// Mirror of Yata: dmg is the damage the owner actually took from this hit (after all
// mitigation). The reflected hit is pure: Trig_DmgSys_Actions sends it to
// DmgSys_YataReflectHit, which skips every damage/buff modifier and on-hit proc.
function I02HReflect takes unit source, unit target, real dmg, integer typedmg returns nothing
if I02H_ReflectActive or source == null or target == null or source == target or dmg <= 1.0 or GetWidgetLife(source) <= 0.405 or GetUnitAbilityLevel(source, 'B005') > 0 or LoadInteger(hs, GetHandleId(source), SH_DmgSys_NAOFUMI_SHIELD) == 1 or LoadInteger(hs, GetHandleId(source), KEY_INVUL) == 1 then
return
endif
set I02H_ReflectActive = true
if IntegerCdKey(target, SH_ICD_I02H_REFLECT_SFX,0.15) then
call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_Opdef (571)2.mdx",source,"chest"))
endif
if HasCachedItem(target, YataMirrorEvolved_ID) > 0 then
    if GetUnitAbilityLevel(target, YataMirrorEvolved_Buff_ID) > 0 then
        set dmg = dmg*(YataMirrorEvolved_ReflectActive/100)
    else
        set dmg = dmg*(YataMirrorEvolved_Reflect/100)
    endif
else
set dmg = dmg*(YataMirror_ReversedDmg/100)
endif
call DamageSource('I02H')
if typedmg == 1 then
call dmgmag(target,source,dmg)
else
call dmgphys(target,source,dmg)
endif
set I02H_ReflectActive = false
endfunction
globals
    // Local presentation: game time when the owner's hero may be auto-selected again.
    real array DmgSys_AutoSelectAt
    timer DmgSys_Clock = null
    constant real DMGSYS_AUTOSELECT_CD = 2.00
endglobals
// Damage-triggered selection follows the same opt-in MAIN setting as the HUD.
// TEST never changes selection in response to damage.
function DmgSys_AutoSelectHero takes integer pid, unit hero returns nothing
    local real now
    static if LIBRARY_WOSTestMinimalRuntime then
        return
    endif
    if pid < 0 or pid >= 10 or hero == null then
        return
    endif
    static if LIBRARY_HeroUnitPanelStats then
        if not WUI_AutoSelectHero[pid] then
            return
        endif
    else
        return
    endif
    if DmgSys_Clock == null then
        set DmgSys_Clock = CreateTimer()
        call TimerStart(DmgSys_Clock, 1000000.00, false, null)
    endif
    if GetLocalPlayer() == Player(pid) and not IsUnitSelected(hero, Player(pid)) then
        set now = TimerGetElapsed(DmgSys_Clock)
        if now >= DmgSys_AutoSelectAt[pid] then
            set DmgSys_AutoSelectAt[pid] = now + DMGSYS_AUTOSELECT_CD
            call ClearSelection()
            call SelectUnit(hero, true)
        endif
    endif
endfunction
// 09.12c: Inori spell lifesteal counts only her own abilities (Damage Stats
// tag set by DamageSource before each of her hits); items, procs and other
// untagged damage give no lifesteal.
function DmgSys_InoriOwnSource takes integer sourceId returns boolean
    static if LIBRARY_InoriSpells then
        set sourceId = DamageSourceBase(sourceId)
        return sourceId == InoriQ_ID or sourceId == InoriQ2_ID or sourceId == InoriQ3_ID or sourceId == InoriW_ID or sourceId == InoriW2_ID or sourceId == InoriW3_ID or sourceId == InoriE_ID or sourceId == InoriEE_ID or sourceId == InoriE2_ID or sourceId == InoriR_ID or sourceId == InoriER_ID or sourceId == InoriR2_ID or sourceId == InoriT_ID or sourceId == InoriT2_ID or sourceId == InoriT3_ID or sourceId == InoriF_ID or sourceId == InoriG_ID
    else
        return false
    endif
endfunction
// Mirror of Yata reflected hit: the amount computed in I02HReflect lands as is.
// No DamageCheck/AttackCheck, resistances, shields, item procs or hero hooks; only
// Damage Stats, damage counters and the damage text are kept.
function DmgSys_YataReflectHit takes unit c, unit td, real dmg, integer typedmg, integer damageSourceId returns nothing
    local integer id = GetPlayerId(GetOwningPlayer(c))
    local integer id2 = GetPlayerId(GetOwningPlayer(td))
    local integer applied = R2I(dmg)
    local boolean countable = IsUnitType(td, UNIT_TYPE_HERO) and not IsUnitIllusion(td)
    if dmg != GetEventDamage() then
        call BlzSetEventDamage(dmg)
    endif
    static if LIBRARY_DamageStats then
        static if DAMAGE_STATS_ENABLED then
            if DamageStatsActive and dmg > 0 and IsUnitEnemy(td, GetOwningPlayer(c)) and countable then
                if typedmg == 1 then
                    set DamageStatsHitKind = 1
                else
                    set DamageStatsHitKind = 2
                endif
                call DamageStatsRecordHitFrom(c, id, id2, damageSourceId, dmg, 0.0)
                set DamageStatsHitKind = 0
            endif
        endif
    endif
    if applied > 0 and countable then
        if typedmg == 1 then
            set PlayerDamageMag[id] = PlayerDamageMag[id] + applied
            set PlayerDamageTakenMag[id2] = PlayerDamageTakenMag[id2] + applied
            set PlayerDamageMagAll[id] = PlayerDamageMagAll[id] + applied
            set PlayerDamageTakenMagAll[id2] = PlayerDamageTakenMagAll[id2] + applied
        else
            set PlayerDamagePhys[id] = PlayerDamagePhys[id] + applied
            set PlayerDamageTakenPhys[id2] = PlayerDamageTakenPhys[id2] + applied
            set PlayerDamagePhysAll[id] = PlayerDamagePhysAll[id] + applied
            set PlayerDamageTakenPhysAll[id2] = PlayerDamageTakenPhysAll[id2] + applied
        endif
    endif
    if ShowDmgTestText and applied > 0 then
        if typedmg == 1 then
            call DmgTextAdd(c, td, id, id2, 1, applied)
        else
            call DmgTextAdd(c, td, id, id2, 0, applied)
        endif
    endif
endfunction
function Trig_DmgSys_Actions takes nothing returns nothing
    local unit c = GetEventDamageSource()
    local unit td = GetTriggerUnit()
    local player sourceOwner = GetOwningPlayer(c)
    local player targetOwner = GetOwningPlayer(td)
    local integer damageSourceId = GearDamageActiveSource
    local integer sourceId = GetUnitTypeId(c)
    local integer targetId = GetUnitTypeId(td)
    local integer sourceHid = GetHandleId(c)
    local integer targetHid = GetHandleId(td)
    local integer sourceOwnerHid = GetHandleId(sourceOwner)
    local integer targetOwnerHid = GetHandleId(targetOwner)
    local integer id = GetPlayerId(sourceOwner)
    local integer id2 = GetPlayerId(targetOwner)
    local real dmg = GetEventDamage()
    local boolean eventIsAttack = BlzGetEventIsAttack()
    local integer appliedInteger
    local real dmg_base = dmg
    local real quincyShare = 0.0
    local real stoneHealFactor = 1.0
    local real hpblock1
    local real shieldInput = 0.0
    local real shieldFactor = 1.0
    local real envyPierced = 0.0
    local real random1
    local real random2
    local integer rr1
    local real block = dmg
    local integer k = 0
    local real x1
    local real y1
    
    local real rand1 = 0
    local real targetX = GetUnitX(td)
    local real targetY = GetUnitY(td)
    local string s = ""
    local string s2 = ""
    // Сила исходного удара нужна для порога Last Sin. Само пробивание
    // вызывается отдельно на каждом полном щите.
    local real penetrationTrigger = dmg
    local real summonFactor
    local real damageCheckFactor = 1.0
    local boolean damageCheckReuse = false
    local real ang = 0
    local integer typedmg = 0 // 0 - atk, 1 - mag dmg, 2 - phys dmg
    local boolean isEnemy = not IsUnitAlly(c, targetOwner)
    local boolean sourceIsHero = IsUnitType(c, UNIT_TYPE_HERO)
    local boolean targetIsHero = IsUnitType(td, UNIT_TYPE_HERO)
    local boolean targetIsIllusion = IsUnitIllusion(td)
    local boolean shieldPen = HasShieldPen(c, td)
    local integer ricardoGuard // Ricardo: стойка G (struct), метки Vendetta
    local integer ricardoOld
    local integer ricardoMarks
    local integer ricardoTattooSource = 0
    local integer ricardoI
    local integer ricardoJ
    local real ricardoShield
    local real ricardoShare = 0.0 // доля урона от G-пассива Рикардо (+2% за метку) — отдельная строка Damage Stats
    local real ricardoBonus
    local real attackPassiveShare = 0.0 // доля прибавки пассивки атаки (Alter Saber F) — отдельная строка Damage Stats
    local integer attackPassiveSource = 0
    local real attackPassiveBonus = 0.0
    local real attackBaseAmount
    local unit ricardoR
    local unit ricardoRR
    static if LIBRARY_DamageStats then
        static if DAMAGE_STATS_ENABLED then
            if damageSourceId == 0 then
                set damageSourceId = DamageStatsNativeSource(c)
            endif
        endif
    endif
    if BlzGetEventAttackType() == ATTACK_TYPE_MAGIC then
        set typedmg = 1
    elseif BlzGetEventAttackType() == ATTACK_TYPE_NORMAL and BlzGetEventDamageType() == DAMAGE_TYPE_FIRE then
        set typedmg = 2
    elseif BlzGetEventAttackType() == ATTACK_TYPE_HERO or BlzGetEventAttackType() == ATTACK_TYPE_MELEE then
        set typedmg = 0
    endif
    // Mirror of Yata reflection: pure damage, no modifiers or procs (see DmgSys_YataReflectHit).
    if I02H_ReflectActive and DamageSourceBase(damageSourceId) == 'I02H' then
        call DmgSys_YataReflectHit(c, td, dmg, typedmg, damageSourceId)
        set c = null
        set td = null
        set sourceOwner = null
        set targetOwner = null
        return
    endif

    // Dendro Core: cancel the hit and let elemental effects resolve before the normal burst.
    if targetId == ErzaCore_UnitID then
        call BlzSetEventDamage(0.0)
        call ErzaCore_OnHit(td, c)
        set c = null
        set td = null
        set sourceOwner = null
        set targetOwner = null
        return
    endif
    // Reject protected attacks before any on-hit effects, marks, extra hits or mana changes.
    static if LIBRARY_ItemsSpells then
        if (eventIsAttack or typedmg == 0 or damageSourceId == 'A0BJ') and GetUnitAbilityLevel(td, Tekkai_Buff_ID) <= 0 then
            // 10.12: 200 attack damage taken while ready -> Tekkai triggers itself (+ CD).
            call Tekkai_AutoGuard(c, td, GetEventDamage())
        elseif (eventIsAttack or typedmg == 0 or damageSourceId == 'A0BJ') and GetUnitAbilityLevel(td, Tekkai_Buff_ID) > 0 then
            call BlzSetEventDamage(0.0)
            set c = null
            set td = null
            set sourceOwner = null
            set targetOwner = null
            return
        endif
    endif
    static if LIBRARY_AinzSpells then
        // AinzW knights remember their attack target here (was one damage event per knight).
        if sourceId == AinzW_Unit_ID and eventIsAttack then
            call AinzW_KnightHit(c, td)
        endif
    endif
    if eventIsAttack or typedmg == 0 then // for attacks only
    call DmgSys_LostvayneHit(c, td)
    if eventIsAttack and sourceId == Starrk_ID and LoadInteger(hs, sourceOwnerHid, SH_DmgSys_MORPH_E) == 1 then
        // The native attack pays Samehada once; the piercing Cero hits are spell events.
        static if LIBRARY_ItemsSpells then
            if isEnemy and dmg > 0 then
                call ItemsAnime_OnAttack(c, td)
            endif
        endif
        call StarrkE_Attack_Start(c, GetUnitX(td), GetUnitY(td))
        set dmg = 0
        else
        set dmg = AttackCheck(c, td, dmg)
        set attackPassiveShare = DmgSys_AttackPassiveShare
        set attackPassiveSource = DmgSys_AttackPassiveSource
    endif
    endif
    if isEnemy and sourceIsHero and LoadInteger(hs, targetHid, SH_DmgSys_NAOFUMI_SHIELD) == 0 then
        if typedmg == 0 or typedmg == 2 then
            if HasCachedItem(c, 'I01M') > 0 then
                call Items_ApplySwordMark(c, td, true)
            endif
        endif
        if typedmg == 0 or typedmg == 1 then
           
            if HasCachedItem(c, 'I01L') > 0 then
                call Items_ApplySwordMark(c, td, false)
            endif
        endif
    endif
    
    
    set dmg = CrocodileG_OffensiveDamage(c,td,dmg)
    static if LIBRARY_MinatoSpells then
        set dmg = Minato_OutgoingDamage(c,td,dmg) // T: Kurama Chakra Mode +MinatoT_DamageBonus
    endif
    // Crocodile T channel resistance is applied inside DamageBlock (before I00J/I00R penetration).
    static if LIBRARY_AltairSpells then
        if isEnemy then
            call Altair_ShieldCounter(c, td) // W: падающий меч врагу, ударившему союзника под щитом B076
        endif
        if isEnemy and dmg >= AltairW_ShieldMinDamage and not shieldPen and GetUnitAbilityLevel(td, AltairW_ShieldBuff_ID) > 0 then
            call UnitRemoveAbility(td, AltairW_ShieldBuff_ID)
            set dmg = ApplyFullDamageShield(c, td, dmg, dmg, typedmg, DAMAGE_SHIELD_TYPE_ALL)
        endif
        set dmg = Altair_IncomingDamage(c, td, dmg, typedmg)
    endif
    // Ricardo: G-пассив (+2% за метку), стойка/щит G, метки Vendetta (F).
    static if LIBRARY_RicardoSpells then
        if isEnemy and dmg > 0.0 then
            if sourceId == Ricardo_ID then
                call Ricardo_Register(c)
                set ricardoMarks = LoadInteger(RicardoTable, targetHid, 2)
                if ricardoMarks > 0 then
                    set ricardoTattooSource = Ricardo_TattooSource(damageSourceId)
                    if ricardoTattooSource != 0 then
                        set ricardoShare = RicardoG_MarkBonus*ricardoMarks // +2% за метку цели
                        set dmg = dmg*(1.0 + ricardoShare)
                        set ricardoShare = ricardoShare/(1.0 + ricardoShare)
                    endif
                endif
            endif
            if targetId == Ricardo_ID then
                call Ricardo_Register(td)
                set ricardoGuard = LoadInteger(RicardoTable, targetHid, 6)
                if ricardoGuard != 0 and sourceIsHero and RicardoG(ricardoGuard).phase == 0 and RicardoG(ricardoGuard).r < RicardoG_Guard then // 0.99
                    // G: удар в стойке -> контратака (рывок к обидчику в RicardoG_Loop), Рикардо неуязвим на рывке.
                    set RicardoG(ricardoGuard).phase = 1
                    set RicardoG(ricardoGuard).phaseR = 0.0
                    set RicardoG(ricardoGuard).td = c
                    call SaveInteger(hs, targetHid, KEY_INVUL, 1)
                    call UnitRemoveAbility(td, RicardoGuardBuff_ID)
                    call BlinkEff(td)
                    call MakeSound("war3mapImported\\Hero_Ricardo_G1")
                    call MakeSound("war3mapImported\\Hero_Ricardo_G4") // parry-win-limbus: контратака сработала
                endif
                // Щит G: уменьшение входящего урона.
                set ricardoShield = LoadReal(RicardoTable, targetHid, 4)
                if ricardoShield > 0.0 then
                    call SaveReal(RicardoTable, targetHid, 4, RMaxBJ(0.0, ricardoShield - dmg))
                    set dmg = RMaxBJ(0.0, dmg - ricardoShield)
                endif
            endif
            // F: враг-герой бьёт Рикардо или союзного героя в 900 от него -> урон копится (RicardoTable 3),
            //    каждые 500 -> +1 метка Vendetta и счётчик в 0 (03.12, было: метка раз в 1 с с любого урона).
            if sourceIsHero and BlzGroupGetSize(RicardoHeroes) > 0 then
                set ricardoI = BlzGroupGetSize(RicardoHeroes) - 1
                loop
                    exitwhen ricardoI < 0
                    set ricardoR = BlzGroupUnitAt(RicardoHeroes, ricardoI)
                    if GetUnitTypeId(ricardoR) != 0 and not IsUnitType(ricardoR, UNIT_TYPE_DEAD) and GetWidgetLife(ricardoR) > 0.405 and GetUnitAbilityLevel(ricardoR, RicardoF_ID) > 0 and IsUnitEnemy(c, GetOwningPlayer(ricardoR)) and (td == ricardoR or (targetIsHero and IsUnitAlly(td, GetOwningPlayer(ricardoR)) and SR2(ricardoR, td) <= RicardoF_Radius)) then // 900
                        set ricardoShield = LoadReal(RicardoTable, sourceHid, 3) + dmg // накопленный урон к метке
                        if IsUnitIllusion(c) then
                            set ricardoOld = -1 // иллюзии урон не копят
                        elseif ricardoShield < RicardoF_MarkDamage then // 500
                            call SaveReal(RicardoTable, sourceHid, 3, ricardoShield)
                            set ricardoOld = -1 // порог не набран: меток не трогаем
                        else
                            call SaveReal(RicardoTable, sourceHid, 3, 0.0)
                            set ricardoOld = LoadInteger(RicardoTable, sourceHid, 2)
                        endif
                        set ricardoMarks = IMinBJ(RicardoF_MaxMarks, ricardoOld + 1) // 10
                        if ricardoOld < 0 or IsUnitIllusion(c) then
                            // меньше 500 урона с прошлой метки / иллюзия — ничего
                        elseif ricardoOld >= RicardoF_MaxMarks then
                            // Повторные 500 урона на 10 стаках обновляют метку без повторения эффектов её наложения.
                            call RicardoF_OnMark(ricardoR)
                            call RicardoVengeance.RicardoVengeance_Start(ricardoR)
                        elseif ricardoMarks != ricardoOld then
                            call RicardoVendetta_Set(c, ricardoMarks) // знак над головой, иконка, монета
                            call RicardoF_OnMark(ricardoR)
                            if ricardoMarks >= RicardoF_MaxMarks and ricardoOld < RicardoF_MaxMarks then // 10
                                set ricardoJ = BlzGroupGetSize(RicardoHeroes) - 1
                                loop
                                    exitwhen ricardoJ < 0
                                    set ricardoRR = BlzGroupUnitAt(RicardoHeroes, ricardoJ)
                                    if IsUnitEnemy(c, GetOwningPlayer(ricardoRR)) then
                                        call RicardoVengeance.RicardoVengeance_Start(ricardoRR)
                                    endif
                                    set ricardoJ = ricardoJ - 1
                                endloop
                            endif
                        endif
                        set ricardoI = -1
                    endif
                    set ricardoI = ricardoI - 1
                endloop
                set ricardoR = null
                set ricardoRR = null
            endif
        endif
    endif
    set dmg = GearDamageRun(c, td, dmg, typedmg, 2)
    // Предварительный урон со всеми усилениями атакующего, но ещё без резистов цели.
    // DamageCheck в текущей реализации не изменяет состояние.
    set penetrationTrigger = DamageCheck(c, td, dmg, typedmg)
    // DamageCheckModifiers only multiplies: the second DamageCheck below reuses this
    // factor instead of recomputing (exact call kept when phase-1 listeners exist).
    if dmg != 0.0 and not GearDamageHasListeners then
        set damageCheckFactor = penetrationTrigger / dmg
        set damageCheckReuse = true
    endif
    if sourceId == Alucard_ID and LoadInteger(hs, targetHid, SH_DmgSys_ALUCARD_PAS) == 1 then
        set penetrationTrigger = penetrationTrigger * 1.07
    endif
  //  if LoadInteger(hs, targetHid, StringHash("brandish e")) > 0 and not shieldPen then
   //     set dmg = dmg - (dmg * (BrandishE_DamageDecrease / 100))
   // endif
    if LoadInteger(hs, sourceHid, SH_DmgSys_RAIDEN_W) > 0 and DamageSourceBase(damageSourceId) != RaidenW_ID and not (damageSourceId >= -115 and damageSourceId <= -101) then
        if IntegerCdKey(td, SH_ICD_RAIDEN_W_ATK_CD, RaidenW_AtkCd) then
            call RaidenW_Strike_Start(c, td, typedmg)
        endif
    endif
    if typedmg == 0 or typedmg == 2 then
if targetId == Erza_ID and IsUnitPaused(td) == false and LoadInteger(hs,targetHid,KEY_ERZA_G2_ACTIVE) > 0 and LoadInteger(hs,targetHid,KEY_ERZA_G2_TYPE) == 2 and SR2(c,td) <= Erza7E_RangePassiveWork and BlzGetUnitAbilityCooldownRemaining(td,Erza7E_ID) == 0 then
call Erza7E_Start(td,c)
set dmg = ApplyFullDamageShield(c, td, dmg, penetrationTrigger, typedmg, DAMAGE_SHIELD_TYPE_NON_MAGIC)
call BlzStartUnitAbilityCooldown(td,Erza7E_ID,BlzGetUnitAbilityCooldown(td,Erza7E_ID,GetUnitAbilityLevel(td,Erza7E_ID)-1))
call ErzaOverload_OnCast(td, Erza7E_ID)
endif
endif
   
    if GetUnitAbilityLevel(td,AinzF_Buff0_ID)>0 and dmg >150  then //LoadInteger(hs, sourceHid, StringHash("brandish g ally")) > 0 then
        set dmg = ApplyFullDamageShield(c, td, dmg, penetrationTrigger, typedmg, DAMAGE_SHIELD_TYPE_ALL)
        call UnitRemoveAbility(td,AinzF_Buff0_ID)
        set ang = GetUnitFacing(td)*bj_DEGTORAD
        set x1 = GetUnitX(td)-150*Cos(ang)
        set y1 = GetUnitY(td)-150*Sin(ang)
        call BlinkEff(td)
        call PosUnit(td,x1,y1)
        call BlinkEff(td)
        call MakeSound("war3mapimported\\Hero_Ainz_F01")
        call MakeSound("war3mapimported\\Hero_Ainz_F02")
    endif
     if LoadInteger(hs, targetHid, KEY_INVUL) == 1 then
    set dmg = ApplyFullDamageShield(c, td, dmg, 0.1, typedmg, DAMAGE_SHIELD_TYPE_ALL)
endif

// Laxus T / Mahoraga ult shields: a real hit size, so Lust Sin can pierce them.
if LoadInteger(hs, targetHid, KEY_SHIELD) == 1 then
    set dmg = ApplyFullDamageShield(c, td, dmg, penetrationTrigger, typedmg, DAMAGE_SHIELD_TYPE_ALL)
endif

    // Ch'en F (06.12): удар врага сбрасывает таймер регена; удар по идущему регену -> защита 1 с (весь урон блокируется).
    static if LIBRARY_ChenSpells then
        if isEnemy and targetId == Chen_ID and dmg > 0.0 and ChenF_OnDamaged(td) then
            set dmg = ApplyFullDamageShield(c, td, dmg, penetrationTrigger, typedmg, DAMAGE_SHIELD_TYPE_ALL)
        endif
    endif

    static if LIBRARY_FrostnovaSpells then
        if isEnemy and dmg > 0.0 and GetUnitAbilityLevel(td, FrostnovaT_ShieldBuffID) > 0 and not shieldPen then
            call UnitRemoveAbility(td, FrostnovaT_ShieldBuffID)
            set dmg = ApplyFullDamageShield(c, td, dmg, penetrationTrigger, typedmg, DAMAGE_SHIELD_TYPE_ALL)
        endif
    endif
    if isEnemy and GetUnitAbilityLevel(td, AlterSaberEBuff_ID) > 0 and not shieldPen then
        call UnitRemoveAbility(td, AlterSaberEBuff_ID)
        call AlterSaberE_Act_Start(td, c)
        set dmg = ApplyFullDamageShield(c, td, dmg, penetrationTrigger, typedmg, DAMAGE_SHIELD_TYPE_ALL)
    endif
    if isEnemy and c != td and GetUnitAbilityLevel(td, KyorakuR_BuffId) > 0 and dmg >= 150 then
        set dmg = ApplyFullDamageShield(c, td, dmg, penetrationTrigger, typedmg, DAMAGE_SHIELD_TYPE_ALL)
        call UnitRemoveAbility(td, KyorakuR_BuffId)
        call KyorakuRAct_Start(td, c)
    endif
    if targetId == Gojo_ID and LoadInteger(hs, targetHid, SH_DmgSys_GOJO_E) == 1 and not shieldPen then
        if GetUnitAbilityLevel(td, GojoE_ID) > 3 then
            set dmg = ApplyFullDamageShield(c, td, dmg, penetrationTrigger, typedmg, DAMAGE_SHIELD_TYPE_ALL)
        else
            set dmg = ApplyFullDamageShield(c, td, dmg, penetrationTrigger, typedmg, DAMAGE_SHIELD_TYPE_NON_MAGIC)
        endif
        if GetUnitAbilityLevel(td, GojoE_ID) == 1 and typedmg != 1 then
            call MUE(td, 195, 0.15, GAngle(td, c) + GetRandomReal( -30, 30) * bj_DEGTORAD)
        elseif GetUnitAbilityLevel(td, GojoE_ID) >= 2 then
            if SR2(td, c) < 350 then
                call MUE(c, 155, 0.15, GAngle(td, c) + GetRandomReal( -30, 30) * bj_DEGTORAD)
            endif
        endif
    endif
    if isEnemy and GetUnitAbilityLevel(td, TakeshiQ3_Buff_ID) > 0 and targetId == Takeshi_ID and SR2(td, c) < TakeshiQ3_Range and dmg > 249 then
        call UnitRemoveAbility(td, TakeshiQ3_Buff_ID)
        call TakeshiQ3_Act(td, c)
        set dmg = ApplyFullDamageShield(c, td, dmg, penetrationTrigger, typedmg, DAMAGE_SHIELD_TYPE_ALL)
    endif
    if dmg > 0 and GetUnitAbilityLevel(td, TakeshiW2_Buff_ID) > 0 and targetId == Takeshi_ID and typedmg == 0 and SR2(td, c) < TakeshiW2_Range then
        call UnitRemoveAbility(td, TakeshiW2_Buff_ID)
        call TakeshiW2_Act(td, c)
        set dmg = ApplyFullDamageShield(c, td, dmg, penetrationTrigger, typedmg, DAMAGE_SHIELD_TYPE_ATTACK)
    endif
    if targetId == Takeshi_ID and dmg > 0 then
        if LoadInteger(hs, targetOwnerHid, SH_DmgSys_YAMAMOTO_FR) == 1 then
            set dmg = ApplyFullDamageShield(c, td, dmg, penetrationTrigger, typedmg, DAMAGE_SHIELD_TYPE_ALL)
            call DecorRemove(td, targetX, targetY, 500, 20)
            call SetUnitAnimationByIndex( td , 8)
            call SetUnitTimeScale(td, 3)
            if IntegerCdKey(td, SH_ICD_R_SOUND, 0.3) then
                call MakeSound("war3mapimported\\Hero_Takeshi_FR4")
                if SR2(c, td) <= 300 then
                    call MUE(c, 330, 0.2, GAngle(td, c))
                endif
            endif
        else
            if GetUnitAbilityLevel(c, TakeshiE2_Buff_ID) > 0 and targetId == Takeshi_ID then
                call TakeshiE2_Act(td, c)
                set dmg = ApplyFullDamageShield(c, td, dmg, penetrationTrigger, typedmg, DAMAGE_SHIELD_TYPE_ALL)
            endif
        endif
    endif
    
   
    if LoadInteger(hs, GetHandleId(td), SH_DmgSys_PATRIOT_EE) == 1 then 
        set dmg = ApplyFullDamageShield(c, td, dmg, penetrationTrigger, typedmg, DAMAGE_SHIELD_TYPE_ALL)
    endif
    if GetUnitCurrentOrder(td) == OrderId("autoharvestlumber") and LoadInteger(hs, targetHid, SH_DmgSys_E_ARMOR_ACTIVE) == 1 and not shieldPen and not WrathSinIsActive(c) and LoadReal(hs, targetHid, SH_DmgSys_DMG_B_E) > 0 then
        set block = LoadReal(hs, targetHid, SH_DmgSys_DMG_B_E)
        set hpblock1 = block * 2
        call SinRush_OnShieldHit(c, td, dmg)
        set shieldFactor = SinShieldDamageFactor(c)
        if dmg > block then
            set shieldInput = dmg
            set envyPierced = shieldInput * EnvySinShieldPierce(c)
            set dmg = dmg - envyPierced - hpblock1 / shieldFactor
            call SetMpCurrent(td, -block)
            call IssueImmediateOrder(td, "stop")
            set block = 0
            if dmg <= 0.0 then
                set dmg = ApplyFullDamageShield(c, td, shieldInput, penetrationTrigger, typedmg, DAMAGE_SHIELD_TYPE_ALL)
            else
                set dmg = dmg + envyPierced
            endif
        else
            set hpblock1 = dmg * shieldFactor / 2
            call SetMpCurrent(td, -(hpblock1))
            set block = block - (hpblock1)
            set dmg = ApplyFullDamageShield(c, td, dmg, penetrationTrigger, typedmg, DAMAGE_SHIELD_TYPE_ALL)
        endif
        call SaveReal(hs, targetHid, SH_DmgSys_DMG_B_E, block)
    endif
    if GetUnitAbilityLevel(td, Erza3E_DamageImmune_ID) > 0 and not shieldPen then
        set dmg = ApplyFullDamageShield(c, td, dmg, penetrationTrigger, typedmg, DAMAGE_SHIELD_TYPE_ALL)
    endif
        if ItemDamageCanReceiveQuincy(damageSourceId) and dmg > 0 and HasCachedItem(c, QuincyCross_Item_ID) > 0 then
       // Keep the real hit unchanged; split the final statistic after mitigation.
       set quincyShare = QuincyCross_DamageBase/RMaxBJ(0.0001,dmg+QuincyCross_DamageBase)
       set dmg = dmg + QuincyCross_DamageBase
       // call QuincyCross_Start(c, td)
    endif
    if targetId == Mahoraga_ID and GetUnitAbilityLevel(td, MahoragaT_ID) > 0 then
        call MahoragaT_Start(td, c, dmg)
    endif    
    if damageCheckReuse then
        set dmg = dmg * damageCheckFactor
    else
        set dmg = DamageCheck(c, td, dmg, typedmg)
    endif
    if sourceId == Alucard_ID and LoadInteger(hs, targetHid , SH_DmgSys_ALUCARD_PAS) == 1 then
        set dmg = dmg * 1.07
    endif
    if dmg > 1 and GetUnitAbilityLevel(td, 'B01E') > 0 and sourceId == Alucard_ID then
        call SetHpCurrent2Quiet(c, c, dmg * (AlucardT_Heal / 100))
    endif
    if dmg > 1 and GetUnitAbilityLevel(td, 'B01F') > 0 and sourceId == Alucard_ID then
        call SetHpCurrent2Quiet(c, c, dmg * (AlucardT2_Heal / 100))
    endif
    // Обычные резисты применяются к части урона, прошедшей ранние щиты.
    // Полные щиты внутри DamageBlock вызывают LustSin непосредственно.
    set DamageShieldPierceTriggerDamage = penetrationTrigger
    // 09.12e: Frostnova E (and Alucard T / T2 below) are resistance points inside DamageBlock now.
    set dmg = DamageBlock(c, td, dmg, typedmg, false)
    set DamageShieldPierceTriggerDamage = 0.0
    if GetUnitAbilityLevel(td,AinzW_Buff_ID)>0 then 
    set shieldInput = dmg
    call SinRush_OnShieldHit(c, td, dmg)
    set envyPierced = 0.0
    if not WrathSinIsActive(c) then
        set envyPierced = shieldInput * EnvySinShieldPierce(c)
        set dmg = dmg - envyPierced - 500 / SinShieldDamageFactor(c)
    endif
    call UnitRemoveAbility(td,AinzW_Buff_ID)
    static if LIBRARY_ChenSpells then
        if sourceId == Chen_ID and ChenShieldFraction(c) > 0.0 then
            call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_CX3_G_ShieldShatter.mdx", td, "chest"))
        endif
    endif
    call AinzW2Alternative_Start(td,c)
    if dmg <= 0.0 and shieldInput > 0.0 then
    set dmg = ApplyFullDamageShield(c, td, shieldInput, penetrationTrigger, typedmg, DAMAGE_SHIELD_TYPE_ALL)
    else
    set dmg = dmg + envyPierced
    endif
    endif
      if dmg > 1 and isEnemy and ((HasCachedItem(c,'I040') > 0 and GetUnitAbilityLevel(c, 'A0HV') > 0) or HasCachedItem(c,PhilosopherEvolved_ID) > 0) then // Philosopher's Stone: no damage threshold
    // Creeps restore half as much for both base and evolved Stone.
    if not IsUnitType(td, UNIT_TYPE_HERO) then
        set stoneHealFactor = 0.5
    endif
    // Share of the final damage; no per-hit effect. Evolved active: +18% while buffed.
    if GetUnitAbilityLevel(c, PhilosopherEvolved_Buff_ID) > 0 then
    call SetHpCurrent2Quiet(c,c,stoneHealFactor*dmg*(PhilosopherStone_Lifesteal+PhilosopherEvolved_BonusLifesteal)/100.0)
    else
    call SetHpCurrent2Quiet(c,c,stoneHealFactor*dmg*PhilosopherStone_Lifesteal/100.0)
    endif
    endif
    // 03.12c: Inori Offensive Form / T2 E - spell lifesteal (not attacks)
    static if LIBRARY_InoriSpells then
        if sourceId == Inori_ID and isEnemy and dmg > 1 and typedmg != 0 and DmgSys_InoriOwnSource(damageSourceId) then
            if LoadReal(hs, GetHandleId(c), SH_INORI_SPELL_VAMP_DMG) > 0 then
                call SetHpCurrent2Quiet(c, c, dmg * LoadReal(hs, GetHandleId(c), SH_INORI_SPELL_VAMP_DMG) / 100.0)
            endif
        endif
    endif
    // Takeshi: Cambio gauge and Cambio extension use the final damage of his own abilities.
    if sourceId == Takeshi_ID and isEnemy and dmg > 1 and damageSourceId >= 'A000' and damageSourceId <= 'Azzz' then
        call TakeshiDmg_OnHit(c, td, dmg)
    endif
    // Neuvillette F (lv 12+): lifesteal against targets under a Water debuff.
    if sourceId == Neuvillette_ID and isEnemy and dmg > 1 and GetHeroLevel(c) >= NeuvilletteF_LifestealLevel and (GetUnitAbilityLevel(td, 'B009') > 0 or GetUnitAbilityLevel(td, 'B007') > 0 or GetUnitAbilityLevel(td, 'B00B') > 0 or LoadInteger(hs, targetHid, SH_WATER_PENDING) == 1) then
        if GetHeroLevel(c) >= 35 then
            call SetHpCurrent2Quiet(c, c, dmg * (NeuvilletteF_Lifesteal35 / 100.0))
        else
            call SetHpCurrent2Quiet(c, c, dmg * (NeuvilletteF_Lifesteal / 100.0))
        endif
    endif
    if ItemDamageCanProc(damageSourceId) and dmg>= DemonDwellerSword_MinDmg  and HasCachedItem(c,DemonDwellerSword_ID ) > 0 and BlzGetUnitAbilityCooldownRemaining(c, DemonDwellerSword_Abi_CD_ID) == 0 and GetUnitAbilityLevel(c, DemonDwellerSword_Abi_CD_ID) > 0 then
    if typedmg == 1 then 
    call BuffUnit01(c,c,DemonDwellerSword_Abi_ID ,"innerfire",2)
    else
    call BuffUnit01(c,c,DemonDwellerSword_Abi_ID ,"innerfire",1)
    endif
    call BlzStartUnitAbilityCooldown(c, DemonDwellerSword_Abi_CD_ID, DemonDwellerSword_CD  )
    endif
    if dmg> 1 and HasCachedItem(td,SusanooShield_Item_ID) > 0 and GetUnitAbilityLevel(td, 'A0F7') > 0 and BlzGetUnitAbilityCooldownRemaining(td, 'A0F7') == 0 then
    set k = GetItemCharges(UnitItemInSlot(td, IsItemInInventory3(td, SusanooShield_Item_ID)))
     if k < SusanooShield_TresholdDamage then 
     set k = k + R2I(dmg)
    call SetItemCharges(UnitItemInSlot(td, IsItemInInventory3(td, SusanooShield_Item_ID)), k)
    endif
    
  
    
    if k>SusanooShield_TresholdDamage then 
    set k = SusanooShield_TresholdDamage
    call SetItemCharges(UnitItemInSlot(td, IsItemInInventory3(td, SusanooShield_Item_ID)), SusanooShield_TresholdDamage)
    endif
    if k>= SusanooShield_TresholdDamage and GetUnitState(td,UNIT_STATE_MANA)>= SusanooShield_Manacost then 
    call BlzStartUnitAbilityCooldown(td, 'A0F7', SusanooShield_CD )
    call SetItemCharges(UnitItemInSlot(td, IsItemInInventory3(td, SusanooShield_Item_ID)), 0)
    call BuffUnit01(td,td,'A0F6',"innerfire",1)
    call SetUnitState(td,UNIT_STATE_MANA,GetUnitState(td,UNIT_STATE_MANA)-SusanooShield_Manacost)
    endif
    endif
    if targetId == Tsuna_ID and dmg > 1 then
        set x1 = LoadReal(hs, targetHid, SH_DmgSys_INSTINCT) * 100
        set y1 = GetRandomReal(0, 100)
        if LoadInteger(hs, targetOwnerHid, KEY_ZERO_KAI) == 0 then
            if LoadInteger(hs, targetHid, SH_DmgSys_MODE_DEF) == 1 then
                set dmg = ApplyFullDamageShield(c, td, dmg, penetrationTrigger, typedmg, DAMAGE_SHIELD_TYPE_ALL)
            elseif BlzGetUnitAbilityCooldownRemaining(td, TsunaF_ID) == 0 and y1 <= x1 and SR2(c, td) <= TsunaF_Aoe then
                set dmg = ApplyFullDamageShield(c, td, dmg, penetrationTrigger, typedmg, DAMAGE_SHIELD_TYPE_ALL)
                call TsunaDodge(td, c)
            endif
        endif
    endif
    if targetId == Alucard_ID and BlzGetUnitAbilityCooldownRemaining(td, AlucardF_ID) == 0 and GetHeroLevel(td) >= 12 and LoadInteger(hs, targetHid , SH_DmgSys_ALUCARD_PAS_VISION) == 0 then
        call SaveInteger(hs, targetHid , SH_DmgSys_ALUCARD_PAS_VISION, 1)
        call AlucardF_Start(td, c)
    endif
    if sourceId == Alucard_ID and damageSourceId != 0 and GetUnitAbilityLevel(td, AlucardT_Buff_ID) > 0 then // alucard t: -cd on marked target
        call AlucardT_MarkedHit(c, DamageSourceBase(damageSourceId))
    endif
    if GetUnitAbilityLevel(c, AlucardW_Buff_ID) > 0 and not shieldPen then // alucard w
        set dmg = dmg * 0.75
    endif
    // Alucard T / T2 (75 / 30 % less damage from the marked attacker): DamageBlock resistance sum (09.12e).
    if targetId == Takeshi_ID and LoadInteger(hs, targetHid, SH_DmgSys_DEF_T) == 1 then
        set dmg = ApplyFullDamageShield(c, td, dmg, penetrationTrigger, typedmg, DAMAGE_SHIELD_TYPE_ALL)
    endif
    if targetId == Rimuru_ID and dmg > 0 then
        if LoadInteger(hs, targetHid, SH_DmgSys_RIMURU_R3_INVUL) == 1 then
            set dmg = 0
        elseif LoadInteger(hs, targetHid, SH_DmgSys_RIMURU_F) == 1 then
            set dmg = ApplyFullDamageShield(c, td, dmg, penetrationTrigger, typedmg, DAMAGE_SHIELD_TYPE_ALL)
        elseif dmg >= RimuruQ2_MinDamage and (GetUnitAbilityLevel(td, RimuruQ2_Buff_ID) > 0 or GetUnitAbilityLevel(td, RimuruF3_Buff_ID) > 0 ) then
            call Rimuru2Q_Dodge(td, c, dmg)
            set dmg = ApplyFullDamageShield(c, td, dmg, penetrationTrigger, typedmg, DAMAGE_SHIELD_TYPE_ALL)
        else
            if dmg >= RimuruG_MinDmg then
                call RimuruG_Start(td, dmg)
            endif
        endif
    endif
    if BankaiActive and c != td and dmg > 5 and KyorakuBankaiCaster != null and IsUnitEnemy(c, GetOwningPlayer(KyorakuBankaiCaster)) and GetUnitAbilityLevel(td, KyorakuT_BankaiBuff) > 0 and GetUnitAbilityLevel(c, KyorakuT_BankaiBuff) > 0 and LoadInteger(hs, sourceHid, SH_DmgSys_NAOFUMI_SHIELD) == 0 and LoadInteger(hs, targetHid, SH_DmgSys_NAOFUMI_SHIELD) == 0 then
        if sourceIsHero == false then
            call SaveInteger(hs, GetHandleId(Hero[id]), SH_DmgSys_BANKAI_1_ST_ACTIVATED, 1)
        else
            call SaveInteger(hs, sourceHid, SH_DmgSys_BANKAI_1_ST_ACTIVATED, 1)
        endif
        set rand1 = KyorakuT_Dan1_Reverse * dmg
        if rand1 >= GetUnitState(c, UNIT_STATE_LIFE) then
            call SetUnitState(c, UNIT_STATE_LIFE, GetUnitState(c, UNIT_STATE_MAX_LIFE) * (KyorakuT_Dan1_MinHp / 100))
        else
            call SetUnitState(c, UNIT_STATE_LIFE, GetUnitState(c, UNIT_STATE_LIFE) - rand1)
        endif
        call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_YC_Shockwave_b_red.mdl", c, "chest"))
        call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_mh_tx-ba-symh-hit11Red.mdl", c, "origin"))
        if dmg >= GetUnitState(td, UNIT_STATE_LIFE) then
            set dmg = ApplyFullDamageShield(c, td, dmg, penetrationTrigger, typedmg, DAMAGE_SHIELD_TYPE_ALL)
            call SetUnitState(td, UNIT_STATE_LIFE, GetUnitState(td, UNIT_STATE_MAX_LIFE) * (KyorakuT_Dan1_MinHp / 100))
        endif
    endif
    if ItemDamageCanProc(damageSourceId) and IsUnitIllusion(c) == false and GetUnitAbilityLevel(td,DeathNote_Buff_ID)==0 and dmg>=DeathNote_MinDmg and (typedmg == 1 or typedmg == 2) and isEnemy and HasCachedItem(c, DeathNote_ID ) > 0  and BlzGetUnitAbilityCooldownRemaining(c, DeathNote_CD_ID ) == 0 and GetUnitAbilityLevel(c, DeathNote_CD_ID ) > 0 then
        call BlzStartUnitAbilityCooldown(c, DeathNote_CD_ID , DeathNote_CD  )
        call DeathNote_Start(c,td,dmg)
    endif
    // Koko's Lightning ticks can trigger Tachikaze; its own follow-up still cannot.
    if (ItemDamageCanProc(damageSourceId) or DamageSourceBase(damageSourceId) == -103) and damageSourceId != 'I02S' and dmg > 1 and GetUnitAbilityLevel(td, 'B008') > 0 and isEnemy and HasCachedItem(c, 'I02S') > 0 then
        call Tachikaze_Start(c, td)
    endif
    if ItemDamageCanProc(damageSourceId) then

    if typedmg == 1 then
        if KurikaraTrigger == false and isEnemy and HasCachedItem(c, 'I00W') > 0 and dmg >= Kurikara_MinDmg then
            call DamageSource(damageSourceId)
            call KurikaraFlame(c, td)
        endif
    endif
endif
    // Each non-attack physical/magic damage event can stack Core Drill, including
    // item poison/burn and elemental ticks. Adding the buff deals no extra damage.
    if (typedmg == 1 or typedmg == 2) and not eventIsAttack and dmg > 0 and isEnemy and not IsUnitIllusion(c) and HasCachedItem(c, CoreDrill_ID) > 0 then
        call CoreDrill_AddStack(c, typedmg)
    endif
    
    if typedmg == 1 then
        
    else
        if ItemDamageCanProc(damageSourceId) and not MurasameTrigger and not AshisogiTrigger and isEnemy and dmg >= Earth_Power_MinDmg and HasCachedItem(c, 'I019') > 0 and IntegerCdKey(td, SH_ICD_DMG_STOP_PUNCH, Earth_Power_CD) then //and GetUnitAbilityLevel(td, 'B00F') == 0 then
            call EarthPower(c, td)
        endif
        // Physical spells only; a tagged/scripted basic attack is still an attack.
        if typedmg == 2 and not eventIsAttack and not AshisogiTrigger and not MurasameTrigger and damageSourceId != 0 and ItemDamageCanProc(damageSourceId) and isEnemy and dmg >= AshisogiJizo_MinDmg and HasCachedItem(c, AshisogiJizo_ID) > 0 then
            call DamageSource(damageSourceId)
            call AshisogiJizo_Poison(c, td)
        endif
    endif
    if dmg > 0.0 and NatsuPicked and targetIsHero and not targetIsIllusion and targetId != Natsu_ID then
    if GetUnitState(td, UNIT_STATE_LIFE) <= GetUnitState(td, UNIT_STATE_MAX_LIFE) * (NatsuF_AllyDamageLow / 100.0) or dmg >= GetUnitState(td, UNIT_STATE_MAX_LIFE) * (NatsuF_AllyDamageHigh / 100.0) then
        call NatsuF_Start(td)
    endif
endif

if LaxusPicked and targetIsHero and not targetIsIllusion and targetId != Laxus_ID and dmg >= LaxusF_DmgPorog then
    call LaxusFCheck_Start(td)
endif
    
    if dmg > 1 and isEnemy and HasCachedItem(td, 'I045') > 0 then //and GetUnitAbilityLevel(td, 'B00F') == 0 then
        call SetHpCurrent2Quiet(td, td,AvalonEvolved_HpRestore)
        elseif dmg > 1 and isEnemy and HasCachedItem(td, 'I02K') > 0 then //and GetUnitAbilityLevel(td, 'B00F') == 0 then
        call SetHpCurrent2Quiet(td, td,Avalon_HpRestore)

    endif
    if dmg > 1 and isEnemy and HasCachedItem(td, HashiramaCells_ID) > 0 then
        call HashiramaCells_AllyHeal_Start(td, dmg)
    endif
    
    if isEnemy and dmg >= GutsArmor_DmgTreshold  and GetUnitAbilityLevel(td, 'A0F4') > 0 and BlzGetUnitAbilityCooldownRemaining(td, 'A0F4') == 0 then
        call BlzStartUnitAbilityCooldown(td, 'A0F4', GutsArmor_CD )
       call BuffUnit01(td,td,'A0F3',"innerfire",1)
    endif
    if ItemDamageCanProc(damageSourceId) and isEnemy and dmg>1 and GetUnitAbilityLevel(c, GutsArmor_Buff_ID) > 0 then
        call UnitRemoveAbility(c,GutsArmor_Buff_ID)
        call DamageSource('I02J')
        call NextDmg(c, td, GutsArmor_DamageBase  * GetHeroStr(c, true), 0, 0.05)
        call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_bloodex-special-23.mdl", td, "chest"))
    endif
    if dmg > 1 and GetUnitAbilityLevel(td, 'B018') > 0 and targetIsHero and not targetIsIllusion then
        call HarribelG2_Start(td, dmg)
    endif
    // 03.12: Inori E is a pure passive aura now (no Instability stacks from allied damage).
    if dmg > 1 and GetUnitAbilityLevel(td,'A0F9')>0  then
    call BlzStartUnitAbilityCooldown(td,'A0F9',ElixirOfLife_CD)
    endif
    if dmg> 1 and HasCachedItem(td,'I02R') > 0 and GetUnitAbilityLevel(td, 'A0FB') > 0 and BlzGetUnitAbilityCooldownRemaining(td, 'A0FB') == 0 and not WrathSinIsActive(c) then
    call BlzStartUnitAbilityCooldown(td, 'A0FB', 15 )
    call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_Eff (134).mdl",td,"origin"))
    call SinRush_OnShieldHit(c, td, dmg)
    set envyPierced = dmg * EnvySinShieldPierce(c)
    if envyPierced > 0.0 then
        set dmg = RMaxBJ(0.0, dmg - envyPierced - 200 / SinShieldDamageFactor(c)) + envyPierced
    else
    set dmg = dmg - 200 / SinShieldDamageFactor(c)
    endif
    endif
    if ItemDamageCanProc(damageSourceId) and typedmg != 1 and isEnemy and GetUnitAbilityLevel(c, 'A0FA') > 0  and SR2(c,td) <= ShikiKnife_RangeCheck  and BlzGetUnitAbilityCooldownRemaining(c, 'A0FA') == 0  then
        call BlzStartUnitAbilityCooldown(c, 'A0FA', ShikiKnife_CD )
        call DamageSource('I02P')
        call NextDmg(c, td, ShikiKnife_DmgBase +(ShikiKnife_DmgAgi  * GetHeroAgi(c, true)), 1, 0.05)
        call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_corpse explosion.mdl", td, "origin"))
    endif
    if ItemDamageCanProc(damageSourceId) and typedmg != 1 and isEnemy and GetUnitAbilityLevel(c, 'A0HY') > 0  and SR2(c,td) <= ShikiKnifeEvolved_RangeCheck  and BlzGetUnitAbilityCooldownRemaining(c, 'A0HY') == 0  then
        call BlzStartUnitAbilityCooldown(c, 'A0HY', ShikiKnifeEvolved_CD )
        call DamageSource('I042')
        call NextDmg(c, td, ShikiKnifeEvolved_DmgBase +(ShikiKnifeEvolved_DmgAgi  * GetHeroAgi(c, true)), 1, 0.05)
        call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_corpse explosion.mdl", td, "origin"))
    endif
    // Evolved elements refresh independently of explosion cooldowns.
    // Element ticks cannot start item procs; an item explosion cannot trigger itself.
    if ItemDamageCanProc(damageSourceId) then
    if damageSourceId != 'I01Q' and isEnemy and dmg >= RyijinJakka_MinDmg and HasCachedItem(c, RyujinJakkaEvolved_ID) > 0 then
        call DamageSource(damageSourceId)
        call ErzaPassive(c, td, 1)
    endif
    if damageSourceId != 'I01X' and isEnemy and dmg >= Nejibana_MinDmg and HasCachedItem(c, NejibanaEvolved_ID) > 0 then
        call DamageSource(damageSourceId)
        call ErzaPassive(c, td, 2)
    endif
    if damageSourceId != 'I01Y' and isEnemy and dmg >= Gonryomaru_MinDmg and HasCachedItem(c, GonryomaruEvolved_ID) > 0 then
        call DamageSource(damageSourceId)
        call ErzaPassive(c, td, 3)
    endif
    if isEnemy and dmg >= RyijinJakka_MinDmg and damageSourceId != 'I01Q' and GetUnitAbilityLevel(c, 'A080') > 0 and BlzGetUnitAbilityCooldownRemaining(c, 'A080') == 0 then
        if HasCachedItem(c, RyujinJakkaEvolved_ID) > 0 then
            call BlzStartUnitAbilityCooldown(c, 'A080', RyijinJakka_CD - ZanpakutoEvolved_CdReduce)
        else
            call BlzStartUnitAbilityCooldown(c, 'A080', RyijinJakka_CD)
        endif
        call DamageSource('I01Q')
        call NextDmg(c, td, RyijinJakka_DamageBase * GetMainStatValue(c, true), 0, 0.05)
        if HasCachedItem(c, RyujinJakkaEvolved_ID) == 0 then
            call DamageSource(damageSourceId)
            call ErzaPassive(c, td, 1)
        endif
        call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_fire explosion.mdl", td, "chest"))
    endif
    if isEnemy and dmg >= 1 and GetUnitAbilityLevel(c, 'A0FD') > 0 and BlzGetUnitAbilityCooldownRemaining(c, 'A0FD') == 0 then
        call BlzStartUnitAbilityCooldown(c, 'A0FD', 10)
        call DamageSource(damageSourceId)
        call ErzaPassive(c, td, 3)
    endif
    if isEnemy and dmg >= 1 and GetUnitAbilityLevel(c, 'A0G1') > 0 and BlzGetUnitAbilityCooldownRemaining(c, 'A0G1') == 0 then
        call BlzStartUnitAbilityCooldown(c, 'A0G1', 10)
        call DamageSource(damageSourceId)
        call ErzaPassive(c, td, 2)
    endif
    if isEnemy and dmg >= 1 and GetUnitAbilityLevel(c, 'A0G0') > 0 and BlzGetUnitAbilityCooldownRemaining(c, 'A0G0') == 0 then
        call BlzStartUnitAbilityCooldown(c, 'A0G0', 10)
        call DamageSource(damageSourceId)
        call ErzaPassive(c, td, 1)
    endif
    if isEnemy and dmg >= Nejibana_MinDmg and damageSourceId != 'I01X' and GetUnitAbilityLevel(c, 'A09P') > 0 and BlzGetUnitAbilityCooldownRemaining(c, 'A09P') == 0 then
        if HasCachedItem(c, NejibanaEvolved_ID) > 0 then
            call BlzStartUnitAbilityCooldown(c, 'A09P', Nejibana_CD - ZanpakutoEvolved_CdReduce)
        else
            call BlzStartUnitAbilityCooldown(c, 'A09P', Nejibana_CD)
        endif
        if HasCachedItem(c, NejibanaEvolved_ID) == 0 then
            call DamageSource(damageSourceId)
            call ErzaPassive(c, td, 2)
        endif
        call DamageSource('I01X')
        call NextDmg(c, td, Nejibana_DamageBase * GetMainStatValue(c, true), 0, 0.05)
        call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_waterexplosion.mdl", td, "chest"))
        call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_yc_shockwave_b.mdl", td, "chest"))
    endif
    if isEnemy and dmg >= Gonryomaru_MinDmg and damageSourceId != 'I01Y' and GetUnitAbilityLevel(c, 'A081') > 0 and BlzGetUnitAbilityCooldownRemaining(c, 'A081') == 0 then
        if HasCachedItem(c, GonryomaruEvolved_ID) > 0 then
            call BlzStartUnitAbilityCooldown(c, 'A081', Gonryomaru_CD - ZanpakutoEvolved_CdReduce)
        else
            call BlzStartUnitAbilityCooldown(c, 'A081', Gonryomaru_CD)
        endif
        call DamageSource('I01Y')
        call NextDmg(c, td, Gonryomaru_DamageBase * GetMainStatValue(c, true), 0, 0.05)
        if HasCachedItem(c, GonryomaruEvolved_ID) == 0 then
            call DamageSource(damageSourceId)
            call ErzaPassive(c, td, 3)
        endif
        call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_SasukeYh-41.mdl", td, "chest"))
    endif
    endif
    if targetId == Tsuna_ID and dmg > 1 then
        if LoadInteger(hs, targetOwnerHid, KEY_ZERO_KAI) == 1 and not shieldPen then
            set rand1 = LoadReal(hs, targetHid, SH_DmgSys_ZERO_KAI_DMG)
            call SaveReal(hs, targetHid, SH_DmgSys_ZERO_KAI_DMG, rand1 + dmg)
            set dmg = ApplyFullDamageShield(c, td, dmg, penetrationTrigger, typedmg, DAMAGE_SHIELD_TYPE_ALL)
        endif
    endif
    if sourceId == FrierenTR_unitid or (sourceId == Frieren_ID and IsUnitIllusion(c)) then
        set summonFactor = FrierenSummonDamageFactor(c, damageSourceId == FrierenQ_ID or damageSourceId == FrierenQ2_ID or damageSourceId == FrierenQ3_ID /*
            */ or damageSourceId == FrierenW_ID or damageSourceId == FrierenE_ID or damageSourceId == FrierenT_ID /*
            */ or damageSourceId == FrierenT2_ID or damageSourceId == FrierenF_ID)
        set dmg = dmg * summonFactor
        set penetrationTrigger = penetrationTrigger * summonFactor
    endif
    if dmg > 1 and GetUnitAbilityLevel(td,FrierenG_BuffID1)>0 then 
    set dmg = ApplyFullDamageShield(c, td, dmg, penetrationTrigger, typedmg, DAMAGE_SHIELD_TYPE_ALL)
    call UnitRemoveAbility(td,FrierenG_BuffID1)
    endif
    if dmg > 1 and (GetUnitAbilityLevel(td,FrierenG_BuffID2)>0 or GetUnitAbilityLevel(td,FrierenG_BuffID3)>0) then
        set dmg = ApplyFullDamageShield(c, td, dmg, penetrationTrigger, typedmg, DAMAGE_SHIELD_TYPE_ALL)
    endif
   if dmg>1 and  GetUnitAbilityLevel(td,FrierenTF_BuffID)>0 and (sourceId == Frieren_ID or sourceId == FrierenTR_unitid ) then
   set hpblock1 = LoadReal(hs,GetHandleId(td),SH_DmgSys_FRIEREN_F_DMG)+ dmg*(FrierenTF_RememberDamage/100)
   
   call SaveReal(hs,GetHandleId(td),SH_DmgSys_FRIEREN_F_DMG,hpblock1)
   endif
    static if LIBRARY_ItemsSpells then
        set dmg = ItemsAnime_FinalDamage(c, td, dmg, typedmg, eventIsAttack or damageSourceId == 'A0BJ')
        // Active Wrath / Lust Sin can finish Patriot during his revive.
        static if LIBRARY_PatriotSpells then
            if dmg > 0.0 and GetUnitTypeId(td) == Patriot_ID and Patriot_InRevive(td) and SinPiercesSurvival(c) then
                set dmg = RMaxBJ(dmg, GetWidgetLife(td) + 1.0)
            endif
        endif
        if eventIsAttack and isEnemy and dmg > 0 then
            call ItemsAnime_OnAttack(c, td)
        endif
    endif
    static if LIBRARY_ItemsSpells then
        call ItemsElements_OnDamage(c, td, dmg, eventIsAttack or damageSourceId == 'A0BJ', damageSourceId)
    endif
    // Nahida: Samsara and Tri-Karma on elemental-debuff damage.
    static if LIBRARY_NahidaSpells then
        set dmg = Nahida_DamageHook(c, td, dmg, damageSourceId)
    endif
    set dmg = GearDamageRun(c, td, dmg, typedmg, 3)
    static if LIBRARY_ItemsSpells then
        if isEnemy and sourceIsHero and not IsUnitIllusion(c) then
            call ItemsEvolved_SetsOnDamage(c, td, dmg, typedmg, damageSourceId)
        endif
        set dmg = DendroItems_PreventLethal(c, td, dmg)
        if isEnemy then
            call DendroItems_SkandhaDamage(c, td, dmg, damageSourceId)
            if sourceIsHero then
                // Item ids are checked only for big hits from items (cheap on the hot path).
                call DendroItems_OnDamage(c, td, dmg, damageSourceId, dmg >= 200.00 and DamageSourceBase(damageSourceId) >= 'I000' and DamageSourceBase(damageSourceId) <= 'Izzz' and ItemsSpells_IsActiveDamageSource(DamageSourceBase(damageSourceId)))
            endif
        endif
    endif
    // Catalyze: slow on damage, limited by its cooldown.
    if dmg > 0 and GetUnitAbilityLevel(td, ErzaQuicken_ID) > 0 then
        call ErzaCatalyze_OnDamage(c, td, dmg)
    endif
    // The base proc, TW and both TTW strikes all resolve here with their W attribution.
    if isEnemy and dmg > 0.0 and (sourceId == Raiden_ID or sourceId == Raiden_Morph_ID) and DamageSourceBase(damageSourceId) == RaidenW_ID and GetHeroLevel(c) >= 35 then
        call DamageSource(damageSourceId)
        call ErzaPassive(c, td, 3)
    endif
    static if LIBRARY_NahidaSpells then
        if isEnemy then
            call NahidaE_OnDamage(c, td, dmg, not eventIsAttack and damageSourceId != 'A0BJ' and (typedmg == 1 or typedmg == 2 or BlzGetEventDamageType() == DAMAGE_TYPE_UNIVERSAL))
        endif
    endif
    if damageSourceId == SamehadaEvolved_ID and dmg > 0.0 then
        call SetHpCurrent2Quiet(c, c, RMinBJ(dmg, GetWidgetLife(td)))
    endif
    call CrocodileG_AppliedSpellHit(c,td,dmg,typedmg,eventIsAttack)
    if isEnemy and sourceId == Akainu_ID and dmg > 0.0 then
        call AkainuF_OnDamage(c, td, dmg, DamageSourceBase(damageSourceId), eventIsAttack or damageSourceId == 'A0BJ')
    endif
    if dmg > 0.0 and not eventIsAttack and damageSourceId != 'A0BJ' and (typedmg == 1 or typedmg == 2) and HasCachedItem(td, 'I013') > 0 then
        call BlackClover_AddDamage(td, dmg)
    endif
    if dmg != dmg_base then
        call BlzSetEventDamage(dmg)
    endif
    if (targetId == Milim_ID or targetId == Milim2_ID) and targetIsHero and not targetIsIllusion and dmg > 0 then
        call MilimGAddDmg(td, dmg)
    endif
    if damageSourceId == RimuruR3_ID and dmg > 0 and isEnemy and not IsUnitIllusion(c) then // rimuru R3 lifesteal
        call SetHpCurrent(c, dmg * (RimuruR3_Lifesteal / 100))
    endif
    if not I02H_ReflectActive and dmg > 1.0 and c != null and c != td and ((HasCachedItem(td,'I02H') > 0 and SR2(c,td) < YataMirror_Range) or HasCachedItem(td,YataMirrorEvolved_ID) > 0) then
call I02HReflect(c,td,dmg,typedmg) // share of the damage actually taken
endif
    static if LIBRARY_DamageStats then
        static if DAMAGE_STATS_ENABLED then
            if DamageStatsActive and dmg > 0 and isEnemy and targetIsHero and not targetIsIllusion then // ally/self hits (heal-side effects) are not damage dealt
                if typedmg == 1 then
                    set DamageStatsHitKind = 1
                else
                    set DamageStatsHitKind = 2
                endif
                set ricardoBonus = 0.0
                static if LIBRARY_RicardoSpells then
                    // Ricardo G-пассив: прибавка за метки — своей строкой «Payback [Tattoos: <скилл>]» (целые, как вся статистика).
                    if ricardoShare > 0.0 then
                        set ricardoBonus = I2R(R2I(I2R(R2I(dmg))*ricardoShare))
                        if ricardoBonus > 0.0 then
                            call DamageStatsRecordHitFrom(c,id,id2,ricardoTattooSource,ricardoBonus,0.0)
                        endif
                    endif
                endif
                // Пассивка атаки (Alter Saber F): её доля удара — своей строкой, остаток — Attack.
                set attackPassiveBonus = 0.0
                if attackPassiveSource != 0 and attackPassiveShare > 0.0 then
                    set attackBaseAmount = dmg - ricardoBonus
                    // Quincy Cross прибавляется после AttackCheck: доля F — от части удара без Quincy.
                    set attackPassiveBonus = I2R(R2I(I2R(R2I(attackBaseAmount))*attackPassiveShare*(1.0 - RMinBJ(1.0, quincyShare))))
                    if attackPassiveBonus > 0.0 then
                        call DamageStatsRecordHitFrom(c,id,id2,attackPassiveSource,attackPassiveBonus,0.0)
                        // Доля Quincy считалась от всего удара: пересчёт на остаток, сумма Quincy не меняется.
                        if attackBaseAmount - attackPassiveBonus > 0.0 then
                            set quincyShare = RMinBJ(1.0, quincyShare*attackBaseAmount/(attackBaseAmount - attackPassiveBonus))
                        endif
                    endif
                endif
                call DamageStatsRecordHitFrom(c,id,id2,damageSourceId,dmg - ricardoBonus - attackPassiveBonus,quincyShare)
                set DamageStatsHitKind = 0
            endif
        endif
    endif
    if dmg > 0 and isEnemy and targetIsHero and not targetIsIllusion and id2 < 10 and Hero[id2] == td then
        call DmgSys_AutoSelectHero(id2, td)
    endif
    set appliedInteger = R2I(dmg)
    if dmg > 0 then
        if targetIsHero and GetUnitAbilityLevel(td, 'B063') > 0 then // B063 = ReturnByDeath_Buff_ID (literal: TEST has no Items library)
            call DamageMark_Add(td, dmg) // Return by Death: 40% of this comes back on return
        endif
        if typedmg == 0 or typedmg == 2 then
            set s2 = "|cffff0000"
            if targetIsIllusion==false and targetIsHero then
                set PlayerDamagePhys[id] = PlayerDamagePhys[id] + appliedInteger
                set PlayerDamageTakenPhys[id2] = PlayerDamageTakenPhys[id2] + appliedInteger
                set PlayerDamagePhysAll[id] = PlayerDamagePhysAll[id] + appliedInteger
                set PlayerDamageTakenPhysAll[id2] = PlayerDamageTakenPhysAll[id2] + appliedInteger
                if sourceId == Erza_ID then
                    set rr1 = LoadInteger(hs, sourceHid, SH_DmgSys_ERZA_G2_PHYS) + appliedInteger
                    call SaveInteger(hs, sourceHid, SH_DmgSys_ERZA_G2_PHYS, rr1)
                endif
            endif
        endif
        if typedmg == 1 then
            set s2 = "|c002F63FF"
            if  targetIsIllusion== false and targetIsHero then
                set PlayerDamageMag[id] = PlayerDamageMag[id] + appliedInteger
                set PlayerDamageTakenMag[id2] = PlayerDamageTakenMag[id2] + appliedInteger
                set PlayerDamageMagAll[id] = PlayerDamageMagAll[id] + appliedInteger
                set PlayerDamageTakenMagAll[id2] = PlayerDamageTakenMagAll[id2] + appliedInteger
                if sourceId == Erza_ID then
                    set rr1 = LoadInteger(hs, sourceHid, SH_DmgSys_ERZA_G2_MAG) + appliedInteger
                    call SaveInteger(hs, sourceHid, SH_DmgSys_ERZA_G2_MAG, rr1)
                endif
            endif
        endif
    endif
    if ShowDmgTestText and appliedInteger > 0 then
        if typedmg == 1 then
            call DmgTextAdd(c, td, id, id2, 1, appliedInteger)
        else
            call DmgTextAdd(c, td, id, id2, 0, appliedInteger)
        endif
    endif
    set c = null
    set td = null
    set sourceOwner = null
    set targetOwner = null
    set s = null
    set s2 = null
endfunction


function DmgSys_Condition takes nothing returns boolean
    if checkdmgsys() then
        call Trig_DmgSys_Actions()
    endif
    return false
endfunction

//===========================================================================
function InitTrig_DmgSys takes nothing returns nothing
    set gg_trg_DmgSys = CreateTrigger( )
    call TriggerRegisterAnyUnitEventBJ( gg_trg_DmgSys, EVENT_PLAYER_UNIT_DAMAGING )
    // The handler runs inside the condition: no extra action thread per damage event.
    call TriggerAddCondition(gg_trg_DmgSys, Condition(function DmgSys_Condition))
    call TriggerAddCondition(GearAttackCheckBridge, Condition(function DmgSys_AttackCheckBridge))
endfunction


//Code indented using The_Witcher's Script language Aligner
//Download the newest version and report bugs at www.hiveworkshop.com

