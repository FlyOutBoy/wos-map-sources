library InoriSpells uses GearSystems
    globals
        // One hero tick replaces the per-ability 0.1 timers (runs only while any is active).
        private timer InoriTick10_Timer = CreateTimer()
        private boolean array InoriTick10_Active
        private integer InoriTick10_Users = 0
        private code InoriTick10_Callback = null
    endglobals

    private function InoriTick10_On takes integer k returns nothing
        if not InoriTick10_Active[k] then
            set InoriTick10_Active[k] = true
            set InoriTick10_Users = InoriTick10_Users + 1
            if InoriTick10_Users == 1 then
                call TimerStart(InoriTick10_Timer, 0.1, true, InoriTick10_Callback)
            endif
        endif
    endfunction

    private function InoriTick10_Off takes integer k returns nothing
        if InoriTick10_Active[k] then
            set InoriTick10_Active[k] = false
            set InoriTick10_Users = InoriTick10_Users - 1
            if InoriTick10_Users <= 0 then
                set InoriTick10_Users = 0
                call PauseTimer(InoriTick10_Timer)
            endif
        endif
    endfunction

    globals
        // One hero tick replaces the per-ability 0.03 timers (runs only while any is active).
        private timer InoriTick_Timer = CreateTimer()
        private boolean array InoriTick_Active
        private integer InoriTick_Users = 0
        private code InoriTick_Callback = null
    endglobals

    private function InoriTick_On takes integer k returns nothing
        if not InoriTick_Active[k] then
            set InoriTick_Active[k] = true
            set InoriTick_Users = InoriTick_Users + 1
            if InoriTick_Users == 1 then
                call TimerStart(InoriTick_Timer, 0.03, true, InoriTick_Callback)
            endif
        endif
    endfunction

    private function InoriTick_Off takes integer k returns nothing
        if InoriTick_Active[k] then
            set InoriTick_Active[k] = false
            set InoriTick_Users = InoriTick_Users - 1
            if InoriTick_Users <= 0 then
                set InoriTick_Users = 0
                call PauseTimer(InoriTick_Timer)
            endif
        endif
    endfunction

    globals
        // Ranged attack like Alucard: native homing bullets; in E (Void Absorption) and T2 the
        // native missile is hidden and a small pitched crystal flies instead (InoriShot_KS).
        string InoriAtk_Bullet = "war3mapimported\\wos_alucard bullet.mdl"
        string InoriAtk_Crystal = "war3mapImported\\Wos_InoriCrystall.mdl"
        real InoriAtk_CrystalScale = 0.30 // the T/W crystals are ~1.0
        real InoriAtk_Speed = 1800 // = native missile speed (H017 ua1z)
        real InoriAtk_LaunchDelay = 0.30 // attack start -> missile launch
        // Rank 6 is selected automatically at level 25 with T1; it cannot be learned.
        real InoriE_AuraRange = 1400
        real InoriT2_AuraRange = 1400
        integer InoriT2_Aura_ID = 'A153' // enemy aura of T2 (objects: tools/stage_2026_10_28b.py)
        integer InoriT2_AuraBuff_ID = 'B062' // its visible debuff: -10% physical and magic resistance
        real InoriT2_AuraResistDown = 10 // percentage points of resistance removed in T2, capped at zero
    endglobals


    globals
        // Hashed once at map load (was StringHash(...) on every call).
        private integer SH_CANCEL_T = StringHash("cancel t")
        private integer SH_CURRENT_T = StringHash("current t")
        private integer SH_E_ACTIVATED = StringHash("e activated")
        private integer SH_E_ACTIVATED2 = StringHash("e activated2")
        private integer SH_INORI_E = StringHash("Inori E")
        private integer SH_INORI_E_ACTIVE = StringHash("Inori E Active")
        private integer SH_INORI_E_HIDDEN = StringHash("inori base E hidden")
        private integer SH_INORI_R_CLEAR = StringHash("inori r clear")
        private integer SH_MODE_F = StringHash("mode f")
        private integer SH_MODE_T = StringHash("mode t")
        private integer SH_PAS_CD = StringHash("pas cd")
        private integer SH_RAIDEN_TT_R = StringHash("raiden tt r")
    endglobals

    function InoriCrystalMode takes unit c returns boolean
        return LoadInteger(hs, GetHandleId(c), SH_INORI_E_ACTIVE) == 1 or LoadInteger(hs, GetHandleId(c), SH_MODE_T) == 1
    endfunction

    // After every E / T2 change and skin swap (a skin swap restores the skin's missile art).
    function InoriAttackArt takes unit c returns nothing
        if InoriCrystalMode(c) then
            call BlzSetUnitAttackCooldown(c, 1.8, 0)
            call BlzSetUnitWeaponStringField(c, UNIT_WEAPON_SF_ATTACK_PROJECTILE_ART, 0, "")
        else
            call BlzSetUnitAttackCooldown(c, 2.0, 0)
            call BlzSetUnitWeaponStringField(c, UNIT_WEAPON_SF_ATTACK_PROJECTILE_ART, 0, InoriAtk_Bullet)
        endif
    endfunction
    globals
        integer Inori_ID = 'H017'
        integer Inori2_ID = 'H018'
        integer InoriF_ID = 'A065'
        unit array inoridummy1
        unit array inoridummy2
        real InoriF_PushRange = 550
//---------------Q ability-----------------------------------------------------
        integer InoriQ_ID = 'A05Z'
        real InoriQ_DamageIntBase = 1 // base number x Int damage for 1 level
        real InoriQ_DamageIntStep = 1 // additional number x Int damage for each next level
        real InoriQ_Damage2StaticBase = 175 // base static damage for 1 level
        real InoriQ_Damage2StaticStep = 0 // additional static damage for each next level
        real InoriQ_Range = 1400
        real InoriQ_RangeADD = 125
        real InoriQ_DamageAoe = 190
        real InoriFQ_DamageIntBase = 1 // base number x Int damage for 1 level
        real InoriFQ_DamageIntStep = 1 // additional number x Int damage for each next level
        real InoriFQ_Damage2StaticBase = 175 // base static damage for 1 level
        real InoriFQ_Damage2StaticStep = 0 // additional static damage for each next level
        real InoriFQ_StunPeriodic = 0.1
        real InoriFQ_DamageAoe = 365
        constant real InoriFQ_Windup = 0.21
//---------------EQ ability-----------------------------------------------------
        integer InoriQ2_ID = 'A067'
        real InoriEQ_DamageIntBase = 1 // base number x Int damage for 1 level
        real InoriEQ_DamageIntStep = 1 // additional number x Int damage for each next level
        real InoriEQ_Damage2StaticBase = 125 // base static damage for 1 level
        real InoriEQ_Damage2StaticStep = 0 // additional static damage for each next level
        real InoriEQ_DamageAoe = 185 // Crystal aoe
        real InoriEQ_Range = 1300
        real InoriEQ_Stun = 0.5
//---------------TQ ability-----------------------------------------------------
        integer InoriQ3_ID = 'A068'
        real InoriTQ_DamageIntBase = 7 // base number x Int damage for 1 level
        real InoriTQ_DamageIntStep = 0 // additional number x Int damage for each next level
        real InoriTQ_Damage2StaticBase = 0 // base static damage for 1 level
        real InoriTQ_Damage2StaticStep = 0 // additional static damage for each next level
        real InoriTQ_DamageAoe = 205 // bullet aoe
        real InoriTQ_Stun = 0.5
        real InoriTQ_Range = 1700
//---------------W ability-----------------------------------------------------
        integer InoriW_ID = 'A060'
        unit array InoriW_Dummy[10]
        real InoriW_DamageIntBase = 1 // base number x Int damage for 1 level
        real InoriW_DamageIntStep = 1 // additional number x Int damage for each next level
        real InoriW_DamageStaticBase = 125 // base static damage for 1 level per second
        real InoriW_DamageStaticStep = 0 // additional static damage for each next level per second
        real InoriW_HealBaseStatic = 75 // base static damage for 1 level per second
        real InoriW_HealStaticStep = 0 // additional static damage for each next le per secondvel
        real InoriW_HealBaseInt = 1 // base static damage for 1 level
        real InoriW_Heal35BonusInt = 2.00
        real InoriW_HealStepInt = 1 // additional static damage for each next level
        real InoriW_Stun = 1
//---------------W2 ability-----------------------------------------------------
        integer InoriW2_ID = 'A069'
        real InoriEW_DamageIntBase = 1 // base number x Int damage for 1 level
        real InoriEW_DamageIntStep = 1 // additional number x Int damage for each next level
        real InoriEW_DamageStaticBase = 125 // base static damage for 1 level per second
        real InoriEW_DamageStaticStep = 0 // additional static damage for each next level per second
        real InoriEW_Stun = 1
//---------------W3 ability-----------------------------------------------------
        integer InoriW3_ID = 'A06A'
        real InoriTW_DamageIntBase = 7 // base number x Int damage for 1 level
        real InoriTW_DamageIntStep = 0 // additional number x Int damage for each next level
        real InoriTW_DamageStaticBase = 0 // base static damage for 1 level
        real InoriTW_DamageStaticStep = 0 // additional static damage for each next level
        real InoriTW_DamageAoe = 700
        real InoriTW_Stun = 0.1
//---------------E ability-----------------------------------------------------
        integer InoriE_ID = 'A09S'
        integer InoriEAlt_ID = 'A09T'
        integer InoriEAlt2_ID = 'A061'
        integer InoriEE_ID = 'A06U'
        integer InoriE_Aura_ID = 'B00I' // rank 5
        integer InoriE_AuraRank1_ID = 'B064'
        integer InoriE_AuraRank2_ID = 'B065'
        integer InoriE_AuraRank3_ID = 'B066'
        integer InoriE_AuraRank4_ID = 'B067'
        integer InoriE_AuraRank6_ID = 'B068'
        integer InoriE_Regen1_ID = 'A06I'
        integer InoriE_Regen2_ID = 'A06J'
        integer InoriE_Regen3_ID = 'A06K'
        integer InoriE_Regen4_ID = 'A06L'
        integer InoriE_Regen5_ID = 'A06M'
        integer InoriE_Atk_ID = 'A06N'
        real InoriE_Duration = 8
        real InoriE_CDBase = 30
        real InoriE_CDReduce = 2
        real InoriE_AoeSearch = 1400
        real InoriE_DmgCap = 250 // same or more value of this damage will add 1 instability stack to inori
        real InoriE_DmgMagResistFromPas = 5 // % of magic resistance from passive
        // Entering E: from this E level the E-version is ready on entry and keeps its own cooldown;
        // below it the E-version shares the cooldown with the base ability (Q<->EQ, W<->EW, R<->ER).
        integer InoriE_ResetQLevel = 1
        integer InoriE_ResetWLevel = 2
        integer InoriE_ResetRLevel = 3
//---------------E2 ability-----------------------------------------------------
        integer InoriE2_ID = 'A06D'
//---------------R ability-----------------------------------------------------
        integer InoriR_ID = 'A062'
        integer InoriER_ID = 'A06B'
        // Damage Stats tag for the next shared Q/W cast (EQ/EW reuse the base structs).
        integer InoriCastSource = 0
        integer InoriR_BuffId = 'B00J'
        real InoriR_HealIntBase = 0.6 // base number x Int damage for 1 level .dmg per sec
        real InoriR_HealIntStep = 0.1 // additional number x Int damage for each next level .dmg per sec
        real InoriR_HealStaticBase = 0 // base number x Int damage for 1 level .dmg per sec
        real InoriR_HealStaticStep = 0 // additional number x Int damage for each next level .dmg per sec
        real InoriR_HealAoe = 1000
        real InoriR_HealAoeAdd = 250
        real InoriR_AntiDebuffStartTime = 5.01 // should be divided by 0.03
        real InoriR_HealTime = 10.00 // song (heal) duration, all levels
        // Lv. 35: instead of extra heal time the zone stays InoriR_DmgBuffPhase sec after the heal and every
        // InoriR_DmgBuffPulse sec (re)applies a 2 sec +15% damage dealt buff to allies inside (no heal)
        integer InoriR_DmgBuffAbi_ID = 'A16D' // Ainf copy cast on each ally (tools/stage_inori_r_dmg_buff.py)
        integer InoriR_DmgBuff_ID = 'B079' // "Song of Salvation: Resolve", read in DamageCheckModifiers
        real InoriR_DmgBuffBonus = 15 // % outgoing damage
        real InoriR_DmgBuffDuration = 2 // = A16D duration
        real InoriR_DmgBuffPulse = 1 // re-application period
        real InoriR_DmgBuffPhase = 12 // buff phase after the heal (was +12 sec of heal)
        private constant real InoriR_ColorFadeTime = 1.00
        private constant string InoriR_BlueVoid = "war3mapImported\\wos_Void04.mdl"
        private constant string InoriR_RedVoid = "war3mapImported\\wos_InoriRed_void.mdl"
        private constant string InoriR_BlueCleanse = "war3mapImported\\wos_FantasyBattle (1644).mdl"
        private constant string InoriR_RedCleanse = "war3mapImported\\wos_InoriRed_cleanse.mdl"
//---------------R2 ability-----------------------------------------------------
        integer InoriR2_ID = 'A06C'
        real InoriR2_DamageIntBase = 8 // base number x Int damage for 1 level .dmg per sec
        real InoriR2_DamageIntStep = 0 // additional number x Int damage for each next level .dmg per sec
        real InoriR2_DamageAoe = 400
        real InoriR2_DamageAoeAdd = 100
        real InoriR2_Stun = 1
        real InoriR2_MaxRange = 2000
        real InoriER_DamageIntBase = 4 // base number x Int damage for 1 level
        real InoriER_DamageIntStep = 1 // additional number x Int damage for each next level
        real InoriER_DamageAoe = 600
//---------------T ability-----------------------------------------------------
        integer InoriG_ID = 'A066'
        integer InoriT_ID = 'A063'
        integer InoriT2_ID = 'A064'
        integer InoriT3_ID = 'A06E'
        integer InoriT_Crystal1_ID = 'B019'
        integer InoriT_Crystal2_ID = 'B01A'
        framehandle array inori_frame_pas1 [10]
        framehandle array inori_frame_pas2 [10]
        framehandle array inori_frame_pas3 [10]
        framehandle array inori_frame_pas4 [10]
        framehandle array inori_frame_pas5 [10]
        framehandle array inori_frame_pas6 [10]
        framehandle array inori_frame_pas7 [10]
        framehandle array inori_frame_pas8 [10]
        framehandle array inori_frame_pas9 [10]
        framehandle array inori_frame_pas10 [10]
        framehandle array inori_frame_pas11 [10]
        framehandle array inori_frame_pas12 [10]
        framehandle array inori_frame_pas13 [10]
        framehandle array inori_frame_pas14 [10]
        trigger InoriFrameTrig1 = CreateTrigger()
        integer InoriFrameDebug = 0
        real InoriT_DamageIntBase = 11 //Int
        real InoriT2_DamageIntBase = 2.5 //Int per pillar
        real InoriT_DamageAoe = 1400
        real InoriT_DamageAoeAdd = 125
        real InoriT_DamageMaxAoe = 2000
        real InoriT2_DamageAoeBeam = 525
        real InoriT_CrystalMinRange = 600
        real InoriT_CrystalMaxRange = 2500
        real InoriT_CrystallLifeTime = 14
        real InoriT_RootTime = 3
        constant real InoriT_CastTime = 3.0
        real InoriT2_Duration = 25
        
//--------------------------------------Inori--------------------------------------------------------------
    endglobals


    

    function BuffUnitInori2 takes unit c, unit u, integer level returns nothing
            local integer i = GetPlayerId(GetOwningPlayer(c))
            if inoridummy1[i] == null or GetWidgetLife(inoridummy1[i]) < 1 then
                set inoridummy1[i] = CreateUnit( Player( PLAYER_NEUTRAL_PASSIVE ), 'h0C9', GetRectCenterX( gg_rct_Caster ), GetRectCenterY( gg_rct_Caster ), 0 )
                call UnitAddAbility(inoridummy1[i], 'A06G')
            endif
            if level > 0 then
                if GetUnitAbilityLevel(inoridummy1[i], 'A06G') == 0 then
                    call UnitAddAbility(inoridummy1[i], 'A06G')
                endif
                call SetUnitAbilityLevel(inoridummy1[i], 'A06G', level)
                call SetUnitFacing(inoridummy1[i], GAngle(inoridummy1[i], u) * bj_RADTODEG)
                call IssueTargetOrder(inoridummy1[i], "curse", u)
            endif
    endfunction

    private struct InoriQ_KS
        integer src
        private static integer array m_InoriQ
        private static integer MUI_InoriQ = -1
        unit c
        real x
        real y
        real x1
        real y1
        real r2
        integer k
        integer k2
        real r4
        real r5
        real r6
        real r7
        group g
        group g2
        unit u
        real dmg
        integer check
        integer fqPulses
        integer check2
        integer check3
        real aoe
        real move
        real r
        effect e
        effect e2
        real a
        real rmax
        static method Loop_InoriQ takes nothing returns nothing
            local integer this
            local integer i = 0
            loop
                exitwhen i > MUI_InoriQ
                set this = m_InoriQ[i]
                if SpellBoolCaster(c) and r <= rmax then
                    set r = I2R(R2I((r + 0.03) * 1000.0 + 0.5)) / 1000.0
                    if check2 == 0 then
                        if check == 0 then
                            call DebugUnit2(c)
                            if r >= 0.45 then
                                call StopSpellUnit2(c)
                                set check = 1
                                set k2 = 0
                                set move = 150
                                set r5 = 0
                                set r6 = 1
                                set x1 = GetUnitX(c) + 30 * Cos(a)
                                set y1 = GetUnitY(c) + 30 * Sin(a)
                                call SetUnitAnimationByIndex(c, 3)
                                call DestroyEffect(EffectSpawn("war3mapImported\\wos_Alucard bulletfire.mdl", x1 + 35 * Cos(a), y1 + 35 * Sin(a), a * bj_RADTODEG, 1, 3, 100))
                                call MakeSound("war3mapimported\\Hero_Inori_Q2")
                                set e = EffectSpawn("war3mapImported\\wos_Alucard bullet.mdl", x1, y1, a * bj_RADTODEG, 1, 0.7, 150)
                                set e2 = EffectSpawn("war3mapImported\\wos_Marco bullet.mdl", x1, y1, a * bj_RADTODEG, 0.5, 0.7, 150)
                                call ColorEffDummy3(EffectSpawn("war3mapImported\\wos_alucard bullet_backward.mdl", x1 + 130 * Cos(a), GetUnitY(c) + 130 * Sin(a), GetRandomReal(0, 359), 1, 1, 0), 1, 255, 255, 255, 1)
                                set rmax = 2
                                set r = 0
                            endif
                        elseif check == 1 then
                            if r5 >= r7 or k2 > 0 then
                                set r = 9999
                            endif
                            set k = 0
                           
                            set r5 = r5 + move
                            call MoveEff2(e, move, a)
                            call MoveEff2(e2, move, a)
                            if r6 >= 0.0 then
                                set r6 = 0
                                call GroupClear( g )
                                call GroupEnumUnitsInRange( g , GetEffX(e) , GetEffY(e) , aoe , NoDecor_Cond)
                                loop
                                    set u = FirstOfGroup( g )
                                    exitwhen u == null or k2 > 0
                                    if SpellBool( u ) and IsUnitEnemy( u , GetOwningPlayer( c )) and IsUnitInGroup( u , g2 ) == false then
                                        if k2 == 0 then
                                            call DamageSource(src)
                                            call dmgmag(c, u, dmg)
                                            if LoadInteger(hs, GetHandleId(c), SH_INORI_E_ACTIVE) == 0 and LoadInteger(hs, GetHandleId(c), SH_PAS_CD) == 0 and LoadInteger(hs, GetHandleId(c), SH_MODE_T) == 0 then
                                                set check3 = LoadInteger(hs, GetHandleId(c), SH_INORI_E)
                                                if check3 < 4 then
                                                    call SaveInteger(hs, GetHandleId(c), SH_INORI_E, check3 + 1 )
                                                endif
                                            endif
                                            set k2 = k2 + 1
                                            call MUE(u, 50, 0.12, a)
                                            call DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\Other\\Stampede\\StampedeMissileDeath.mdl", u, "chest"))
                                        endif
                                    endif
                                    call GroupRemoveUnit( g , u )
                                endloop
                                set u = null
                            else
                                set r6 = r6 + 0.03
                            endif
                            if r2 >= 0.03 then
                                set r2 = 0
                                call DecorRemove(c, GetEffX(e) , GetEffY(e), aoe + 75 , 25)
                                call VisionTimed(GetOwningPlayer(c), GetEffX(e) , GetEffY(e), 600, 1)
                            else
                                set r2 = r2 + 0.03
                            endif
                        endif
                    elseif check2 == 1 then
                        if r == 0.03 then
                            set move = 30
                            set r5 = 0
                            set x1 = GetUnitX(c) + 0 * Cos(a)
                            set y1 = GetUnitY(c) + 0 * Sin(a)
                            set rmax = 2
                        endif
                        set k = 0
                        if r > 0.45 then
                            loop
                                exitwhen k > 2 or r > 99
                                set r5 = r5 + move
                                if r5 >= InoriEQ_Range then
                                    set r = 9999
                                endif
                                set x1 = x1 + move * Cos(a)
                                set y1 = y1 + move * Sin(a)
                                call MyRemoveEff(EffectSpawn3("war3mapImported\\Wos_InoriCrystall.mdl", x1, y1, a * bj_RADTODEG + 180 + GetRandomReal( -10, 10), GetRandomReal(2.5, 3.25), GetRandomReal(0.45, 0.8), 130, -90), 0.5)
                                set k = k + 1
                            endloop
                            call GroupClear( g )
                            call GroupEnumUnitsInRange( g , x1 , y1 , aoe , NoDecor_Cond)
                            loop
                                set u = FirstOfGroup( g )
                                exitwhen u == null
                                if SpellBool( u ) and IsUnitEnemy( u , GetOwningPlayer( c )) then
                                    if IsUnitInGroup( u , g2 ) == false then
                                        call DamageSource(src)
                                        call dmgmag(c, u, dmg)
                                        call StunUnit(c, u, InoriEQ_Stun)
                                        call DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\Other\\Stampede\\StampedeMissileDeath.mdl", u, "chest"))
                                           
                                        call GroupAddUnit( g2 , u )
                                    endif
                                    call MoveUnit(u, move * 4.5, a)
                                endif
                                call GroupRemoveUnit( g , u )
                            endloop
                            set u = null
                            if r2 >= 0.03 then
                                set r2 = 0
                                call DecorRemove(c, x1, y1, aoe + 90, 50)
                                call VisionTimed(GetOwningPlayer(c), x1 + move * Cos(a), y1 + move * Sin(a), 600, 1)
                            else
                                set r2 = r2 + 0.03
                            endif
                        endif
                    elseif check2 == 2 then
                        if r == InoriFQ_Windup then
                            set move = 23
                            set r5 = 0
                            call MakeSound("war3mapimported\\Hero_Inori_Q4")
                            set x1 = GetUnitX(c) + 0 * Cos(a)
                            set y1 = GetUnitY(c) + 0 * Sin(a)
                            set e = EffectSpawn("war3mapImported\\wos_Rapid fire.mdl", GetUnitX(c) + 100 * Cos(a), GetUnitY(c) + 100 * Sin(a), a * bj_RADTODEG, 1, 2.8*(r7/1400), 100)
                        endif
                        if r == 0.78 then
                            call MakeSound("war3mapimported\\Hero_Inori_Q4")
                        endif
                        if r >= InoriFQ_Windup then
                            call BlzSetSpecialEffectPosition(e, GetUnitX(c) + 90 * Cos(a), GetUnitY(c) + 90 * Sin(a), 100)
                            if fqPulses < 5 and r + 0.0001 >= InoriFQ_Windup + I2R(fqPulses) * 0.24 then
                                set fqPulses = fqPulses + 1
                                call GroupClear(g2)
                                set r2 = 0
                                set k = 0
                                set r4 = r7 / 6.3
                                loop
                                    exitwhen k == 6
                                    call DecorRemove(c, GetUnitX(c) + r4 * Cos(a), GetUnitY(c) + r4 * Sin(a), aoe + 90, 50)
                                    call VisionTimed(GetOwningPlayer(c), GetUnitX(c) + r4 * Cos(a), GetUnitY(c) + r4 * Sin(a), 600, 1)
                                    call GroupClear( g )
                                    call GroupEnumUnitsInRange( g , GetUnitX(c) + r4 * Cos(a), GetUnitY(c) + r4 * Sin(a) , aoe , NoDecor_Cond)
                                    loop
                                        set u = FirstOfGroup( g )
                                        exitwhen u == null
                                        if SpellBool( u ) and IsUnitEnemy( u , GetOwningPlayer( c )) then
                                            if IsUnitInGroup( u , g2 ) == false then
                                                call DamageSource(src)
                                                call dmgmag(c, u, dmg)
                                                call StunUnit(c, u, InoriFQ_StunPeriodic )
                                                call DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\Other\\Stampede\\StampedeMissileDeath.mdl", u, "chest"))
                                                call MUE(u, 50, 0.12, a)
                                                call GroupAddUnit( g2 , u )
                                            endif
                                        endif
                                        call GroupRemoveUnit( g , u )
                                    endloop
                                    set u = null
                                    set r4 = r4 + r7 / 7.2
                                    set k = k + 1
                                endloop
                            else
                                set r2 = r2 + 0.03
                            endif
                        endif
                    endif
                else
                    call DestroyEffect(e)
                    call DestroyEffect(e2)
                    call SetUnitTimeScale( c , 1)
                    if r <= 0.39 or check2 >= 1 then
                        call StopSpellUnit2(c)
                    endif
                    call DestroyGroup( g2 )
                    call DestroyGroup( g )
                    set g = null
                    set e = null
                    set e2 = null
                    set g2 = null
                    set c = null
                    set u = null
                    set m_InoriQ[i] = m_InoriQ[ MUI_InoriQ]
                    set MUI_InoriQ = MUI_InoriQ - 1
                    set i = i - 1 // revisit: the moved instance must not skip this tick
                    if MUI_InoriQ == -1 then
                        call InoriTick_Off(0)
                    endif
                    call deallocate(this)
                endif
                set i = i + 1
            endloop
        endmethod
        public static method InoriQ_Start takes unit NewC, real NewX, real NewY returns nothing
            local thistype this = thistype.create( )
            set src = InoriCastSource
            if src == 0 then
                set src = InoriQ_ID
            endif
            set InoriCastSource = 0
            set MUI_InoriQ = MUI_InoriQ + 1
            set m_InoriQ[ MUI_InoriQ] = this
            set c = NewC
            set x = NewX
            set y = NewY
            set r = 0
            set r2 = 0
            set move = 0
            set r6 = 0
            set r7 = InoriQ_Range + InoriQ_RangeADD*(GetUnitAbilityLevel(c,InoriQ_ID)-1) + (GetHeroInt(c, true)*1)
            set fqPulses = 0
            set check2 = 0
            set check3 = 0
            set k2 = 0
            call StartSpellUnit2(c)
            set g = CreateGroup()
            set g2 = CreateGroup()
            set u = null
            set a = GAngle2( c , x , y ) // Angle Between points
            set check = 0
            set k = 0
            set r5 = 0
            set aoe = InoriQ_DamageAoe
            set dmg = GetHeroInt( c , true) * ( InoriQ_DamageIntBase + ( InoriQ_DamageIntStep * ( GetUnitAbilityLevel( c , InoriQ_ID) - 1 ) ) )
            set dmg = dmg + InoriQ_Damage2StaticBase + ( InoriQ_Damage2StaticStep * ( GetUnitAbilityLevel( c , InoriQ_ID) - 1 ) )
            set rmax = 4
            if LoadInteger(hs, GetHandleId(c), SH_INORI_E_ACTIVE) == 1 then
                set check2 = 1
                set aoe = InoriEQ_DamageAoe
                set dmg = GetHeroInt( c , true) * ( InoriEQ_DamageIntBase + ( InoriEQ_DamageIntStep * ( GetUnitAbilityLevel( c , InoriQ_ID) - 1 ) ) )
                set dmg = dmg + InoriEQ_Damage2StaticBase + ( InoriEQ_Damage2StaticStep * ( GetUnitAbilityLevel( c , InoriQ_ID) - 1 ) )
                call SetUnitAnimationByIndex(c, 6)
                call MakeSound("war3mapimported\\Hero_Inori_W2 1")
                call MakeSound("war3mapimported\\Hero_Inori_EQ")
            elseif LoadInteger(hs, GetHandleId(c), SH_MODE_F) == 1 then
                set check2 = 2
                set rmax = InoriFQ_Windup + 1.00
                set dmg = GetHeroInt( c , true) * ( InoriFQ_DamageIntBase + ( InoriFQ_DamageIntStep * ( GetUnitAbilityLevel( c , InoriQ_ID) - 1 ) ) )
                set dmg = dmg + InoriFQ_Damage2StaticBase + ( InoriFQ_Damage2StaticStep * ( GetUnitAbilityLevel( c , InoriQ_ID) - 1 ) )
                set dmg = dmg / 5
                set aoe = InoriFQ_DamageAoe
                call MakeSound("war3mapimported\\Hero_Inori_Q2")
                call SetUnitAnimationByIndex(c, 5)
            else
                call SetUnitAnimationByIndex(c, 2)
                call SetUnitTimeScale(c, 0.65)
                set k = GetRandomInt(1, 5)
                call MakeSound("war3mapimported\\Hero_Inori_Q3")
                call MakeSound("war3mapimported\\Hero_Inori_Q5")
            endif
            if MUI_InoriQ == 0 then
                call InoriTick_On(0)
            endif
        endmethod
    endstruct

    private struct InoriQ2_KS
        private static integer array m_InoriQ2
        private static integer MUI_InoriQ2 = -1
        unit c
        real x
        real y
        real x1
        real y1
        real x2
        real y2
        real r2
        integer k
        real r5
        group g
        group g2
        unit u
        real dmg
        real aoe
        real move
        real r
        real a
        real a2
        real rmax
        static method Loop_InoriQ2 takes nothing returns nothing
            local integer this
            local integer i = 0
            loop
                exitwhen i > MUI_InoriQ2
                set this = m_InoriQ2[i]
                if SpellBoolCaster(c) and r <= rmax then
                    set r = I2R(R2I((r + 0.03) * 1000.0 + 0.5)) / 1000.0
                    if r == 0.03 then
                        set move = 23
                        set r5 = 0
                        set x1 = GetUnitX(c) + 225 * Cos(a + 110 * bj_DEGTORAD)
                        set y1 = GetUnitY(c) + 225 * Sin(a + 110 * bj_DEGTORAD)
                        set x2 = GetUnitX(c) + 225 * Cos(a - 110 * bj_DEGTORAD)
                        set y2 = GetUnitY(c) + 225 * Sin(a - 110 * bj_DEGTORAD)
                        set rmax = 2
                        set a = GAngle4(x1, y1, x, y)
                        set a2 = GAngle4(x2, y2, x, y)
                    endif
                    if r< 0.3 then 
                    call DebugUnit2(c)
                    endif
                    if r == 0.3 then 
                    call StopSpellUnit2(c)
                    endif
                    set k = 0
                    loop
                        exitwhen k > 1 or r > 99
                        set r5 = r5 + move
                        if r5 >= InoriTQ_Range then
                            set r = 9999
                        endif
                        set x1 = x1 + move * Cos(a)
                        set y1 = y1 + move * Sin(a)
                        set x2 = x2 + move * Cos(a2)
                        set y2 = y2 + move * Sin(a2)
                        call MyRemoveEff(EffectSpawn3("war3mapImported\\Wos_InoriCrystall.mdl", x1, y1, a * bj_RADTODEG + 180 + GetRandomReal( -10, 10), GetRandomReal(1.5, 2.25), GetRandomReal(0.75, 1.5), 130, -90), 0.6)
                        call MyRemoveEff(EffectSpawn3("war3mapImported\\Wos_InoriCrystall.mdl", x2, y2, a2 * bj_RADTODEG + 180 + GetRandomReal( -10, 10), GetRandomReal(1.5, 2.25), GetRandomReal(0.75, 1.5), 130, -90), 0.6)
                        set k = k + 1
                    endloop
                    call GroupClear( g )
                    call GroupEnumUnitsInRange( g , x1 , y1 , aoe , NoDecor_Cond)
                    loop
                        set u = FirstOfGroup( g )
                        exitwhen u == null
                        if SpellBool( u ) and IsUnitEnemy( u , GetOwningPlayer( c )) then
                            if IsUnitInGroup( u , g2 ) == false then
                                call DamageSource(InoriQ3_ID)
                                call dmgmag(c, u, dmg)
                                call StunUnit(c, u, 0.5)
                                call DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\Other\\Stampede\\StampedeMissileDeath.mdl", u, "chest"))
                                call GroupAddUnit( g2 , u )
                            endif
                            call MoveUnit(u, move * 2.5, a)
                        endif
                        call GroupRemoveUnit( g , u )
                    endloop
                    set u = null
                    call GroupClear( g )
                    call GroupEnumUnitsInRange( g , x2 , y2 , aoe , NoDecor_Cond)
                    loop
                        set u = FirstOfGroup( g )
                        exitwhen u == null
                        if SpellBool( u ) and IsUnitEnemy( u , GetOwningPlayer( c )) then
                            if IsUnitInGroup( u , g2 ) == false then
                                call DamageSource(InoriQ3_ID)
                                call dmgmag(c, u, dmg)
                                call StunUnit(c, u, InoriTQ_Stun)
                                call DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\Other\\Stampede\\StampedeMissileDeath.mdl", u, "chest"))
                                call GroupAddUnit( g2 , u )
                            endif
                            call MoveUnit(u, move * 2.5, a2)
                        endif
                        call GroupRemoveUnit( g , u )
                    endloop
                    set u = null
                    if r2 >= 0.03 then
                        set r2 = 0
                        call DecorRemove(c, x1, y1, aoe + 150, 110)
                        call VisionTimed(GetOwningPlayer(c), x1 + move * Cos(a), y1 + move * Sin(a), 600, 1)
                        call DecorRemove(c, x2, y2, aoe + 150, 110)
                        call VisionTimed(GetOwningPlayer(c), x2 + move * Cos(a), y2 + move * Sin(a), 600, 1)
                    else
                        set r2 = r2 + 0.03
                    endif
                else
                    call SetUnitTimeScale( c , 1)
                    if r<0.3 then                     
                    call StopSpellUnit2(c)
                    endif
                    call DestroyGroup( g2 )
                    call DestroyGroup( g )
                    set g = null
                    set g2 = null
                    set c = null
                    set u = null
                    set m_InoriQ2[i] = m_InoriQ2[ MUI_InoriQ2]
                    set MUI_InoriQ2 = MUI_InoriQ2 - 1
                    set i = i - 1 // revisit: the moved instance must not skip this tick
                    if MUI_InoriQ2 == -1 then
                        call InoriTick_Off(1)
                    endif
                    call deallocate(this)
                endif
                set i = i + 1
            endloop
        endmethod
        public static method InoriQ2_Start takes unit NewC, real NewX, real NewY returns nothing
            local thistype this = thistype.create( )
            set MUI_InoriQ2 = MUI_InoriQ2 + 1
            set m_InoriQ2[ MUI_InoriQ2] = this
            set c = NewC
            set x = NewX
            set y = NewY
            set r = 0
            set r2 = 0
            set move = 0
            call StartSpellUnit2(c)
            set g = CreateGroup()
            set g2 = CreateGroup()
            set u = null
            set a = GAngle2( c , x , y ) // Angle Between points
            set k = 0
            set aoe = InoriTQ_DamageAoe
            set dmg = GetHeroInt( c , true) * ( InoriTQ_DamageIntBase + ( InoriTQ_DamageIntStep * ( GetUnitAbilityLevel( c , InoriQ_ID) - 1 ) ) )
            set dmg = dmg + InoriTQ_Damage2StaticBase + ( InoriTQ_Damage2StaticStep * ( GetUnitAbilityLevel( c , InoriQ_ID) - 1 ) )
            set rmax = 0.9
            call SetUnitAnimationByIndex(c, 6)
            call SetUnitTimeScale(c, 0.65)
            set k = GetRandomInt(1, 5)
            call MakeSound("war3mapimported\\Hero_Inori_TQ3")
            call MakeSound("war3mapimported\\Hero_Inori_TQ2")
            if MUI_InoriQ2 == 0 then
                call InoriTick_On(1)
            endif
        endmethod
    endstruct

    function InoriW_GetHealTotal takes unit c returns real
        local integer level = GetUnitAbilityLevel(c, InoriW_ID)
        local real multiplier = InoriW_HealBaseInt + InoriW_HealStepInt * (level - 1)
        if GetHeroLevel(c) >= 35 then
            set multiplier = multiplier + InoriW_Heal35BonusInt
        endif
        return GetHeroInt(c, true) * multiplier + InoriW_HealBaseStatic + InoriW_HealStaticStep * (level - 1)
    endfunction

    private struct InoriW_KS
        integer src
        private static integer array m_InoriW
        private static integer MUI_InoriW = -1
        unit c
        unit td
        real x
        real y
        real x1
        real y1
        real r2
        integer k
        real r4
        real r5
        real dmg
        integer check
        integer check3
        real move
        real r
        effect e
        effect e2
        effect e3
        effect e4
        effect e5
        effect e6
        real a
        real rmax
        real uiChannelDuration
        static method Loop_InoriW takes nothing returns nothing
            local integer this
            local integer i = 0
            loop
                exitwhen i > MUI_InoriW
                set this = m_InoriW[i]
                if check == 0 and IsUnitAlly(td, GetOwningPlayer(c)) then
                    call WUI_HeroProgress(c, InoriW_ID, "Resonance of Sacrifice", uiChannelDuration - r, uiChannelDuration, true)
                endif
                if SpellBoolCaster(c) and SpellBoolCaster(td) and r <= rmax then
                    set r = I2R(R2I((r + 0.03) * 1000.0 + 0.5)) / 1000.0
                    set r = RoundReal(r, 3)
                    set a = GAngle(c, td)
                    set x = GetUnitX(td)
                    set y = GetUnitY(td)
                    call SetUnitFacing(c, a * bj_RADTODEG)
                    if check == 0 then
                        call BlzSetSpecialEffectPosition(e, x, y, BlzGetUnitZ(td))
                        call BlzSetSpecialEffectPosition(e4, GetUnitX(c), GetUnitY(c), BlzGetUnitZ(c) + 1)
                        call BlzSetSpecialEffectPosition(e6, GetUnitX(td), GetUnitY(td), BlzGetUnitZ(td) + 1)
                        if GetUnitCurrentOrder(c) != OrderId("acidbomb") or SR3(td, x1, y1) > r5 then
                            set r = 9999
                        endif
                        if r2 > 0.21 then
                            set r2 = 0
                            call OkarunEggHoldCd(c, InoriW_ID, BlzGetAbilityCooldown(InoriW_ID, GetUnitAbilityLevel(c, InoriW_ID) - 1), 1.0) // удержание КД: -КД (Altair E) не сбрасывается
                            call SetHpCurrent2Quiet(c,td,r4)
                            set x = GetUnitX(c)
                            set y = GetUnitY(c)
                            call DestroyEffect(EffectSpawnColor("war3mapImported\\wos_BY_Wood_Eff_Ord_YeYe_Wid_KuoSan_3.mdl", x, y, GetRandomReal(0, 359), 1.15, 2.35, 1, 255, 255, 255, 90))
                        else
                            set r2 = r2 + 0.03
                        endif
                    elseif check == 1 or check == 2 then
                        call DebugUnit2(c)
                        if r == 0.3 then
                            call SetUnitAnimationByIndex( c , 1)
                            if check == 2 then
                                set move = 80
                                call DestroyEffect(EffectSpawnColor("war3mapImported\\wos_BY_Wood_Eff_Ord_YeYe_Wid_KuoSan_3.mdl", x, y, GetRandomReal(0, 359), 1.15, 2.35, 1, 255, 255, 255, 90))
                            endif
                        endif
                        if r > 0.42 then
                            if SR2(c, td) > 120 then
                                call MoveUnit(c, move, a)
                                if check == 2 then
                                    call BlinkEff2(c)
                                endif
                            else
                                set x = GetUnitX(td)
                                set y = GetUnitY(td)
                                set k = 0
                                if check == 1 then
                                    call MakeSound("war3mapImported\\Hero_Inori_EW3")
                                    call EUTU2_3(EffectSpawn("war3mapImported\\wos_shootgb1afx.mdl", x , y , a * bj_RADTODEG, 0.8, 1.45, 95), 1.2, 95, td)
                                    call EUTU2_3(EffectSpawn("war3mapImported\\wos_A_[spell]elementaleffectholy_W2.mdl", x, y, GetRandomReal(0, 359), 0.5, 6, 75), 1, 75, td)
                                    call EUTU2(EffectSpawn2("war3mapimported\\wos_LightBlueLand.mdl", x, y, GetRandomReal(0, 359), 3, 0.15, 1, 0.33), 1, 1, td)
                                    call StunUnit(c, td, InoriW_Stun)
                                else
                                    call StunUnit(c, td, InoriEW_Stun)
                                    set k = 0
                                    set r5 = 0
                                    set r4 = 0.3
                                    call MUE(c, 350, 0.15, a)
                                    if check == 2 then
                                        call HeightSet(td, 0.21, 250)
                                        call HeightSet2(td, 0.21, 0, 0.3)
                                    endif
                                    loop
                                        exitwhen k == 9
                                        if k == 0 then
                                            call ColorEffDummy3(EffectSpawnScale("war3mapImported\\wos_jiejin.mdl", x, y, GetRandomReal(0, 359), 4.15, 2.35, 0, 0.45, 0.01, 1.25), 0.51, 255, 255, 255, 0.51)
                                        else
                                            call ColorEffDummy3(EffectSpawnScale("war3mapImported\\wos_jiejin.mdl", x + r5 * Cos(a + 35 * bj_DEGTORAD), y + r5 * Sin(a + 35 * bj_DEGTORAD), GetRandomReal(0, 359), 2.15, 0.01, 0, 0.45, 0.01, r4), 0.42 + k * 0.03, 255, 255, 255, 0.51)
                                            call ColorEffDummy3(EffectSpawnScale("war3mapImported\\wos_jiejin.mdl", x + r5 * Cos(a - 35 * bj_DEGTORAD), y + r5 * Sin(a - 35 * bj_DEGTORAD), GetRandomReal(0, 359), 2.15, 0.01, 0, 0.45, 0.01, r4), 0.42 + k * 0.03, 255, 255, 255, 0.51)
                                            call ColorEffDummy3(EffectSpawnScale("war3mapImported\\wos_jiejin.mdl", x + r5 * Cos(a - 215 * bj_DEGTORAD), y + r5 * Sin(a - 215 * bj_DEGTORAD), GetRandomReal(0, 359), 2.15, 0.01, 0, 0.45, 0.01, r4), 0.42 + k * 0.03, 255, 255, 255, 0.51)
                                            call ColorEffDummy3(EffectSpawnScale("war3mapImported\\wos_jiejin.mdl", x + r5 * Cos(a + 215 * bj_DEGTORAD), y + r5 * Sin(a + 215 * bj_DEGTORAD), GetRandomReal(0, 359), 2.15, 0.01, 0, 0.45, 0.01, r4), 0.42 + k * 0.03, 255, 255, 255, 0.51)
                                        endif
                                        set r5 = r5 + 75
                                        set r4 = r4 + 0.04
                                        set k = k + 1
                                    endloop
                                    call MakeSound("war3mapimported\\Hero_Inori_EQ2")
                                    call MakeSound("war3mapimported\\Hero_Inori_W4")
                                    call EUTU2(EffectSpawn("war3mapImported\\wos_ld2209 (199).mdl", x, y, a * bj_RADTODEG + 27.5, 1, 4, 110), 0.36, 110, td)
                                    call EUTU2(EffectSpawn("war3mapImported\\wos_ld2209 (199).mdl", x, y, a * bj_RADTODEG - 27.5, 1, 4, 110), 0.36, 110, td)
                                endif
                                set r = 999999
                                call DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\Other\\Stampede\\StampedeMissileDeath.mdl", td, "chest"))
                                if check == 1 then
                                    if LoadInteger(hs, GetHandleId(c), SH_INORI_E_ACTIVE) == 0 and LoadInteger(hs, GetHandleId(c), SH_PAS_CD) == 0 and LoadInteger(hs, GetHandleId(c), SH_MODE_T) == 0 then
                                        set check3 = LoadInteger(hs, GetHandleId(c), SH_INORI_E)
                                        if check3 < 4 then
                                            call SaveInteger(hs, GetHandleId(c), SH_INORI_E, check3 + 1 )
                                        endif
                                    endif
                                    call DamageSource(src)
                                    call dmgmag(c, td, dmg)
                                else
                                    call DamageSource(src)
                                    call dmgmag(c, td, dmg)
                                endif
                                call SetAnim(td, 0.03, "death")
                            endif
                        endif
                    endif
                else
                    if check > 0 then
                        call StopSpellUnit2(c)
                    else
                        call OkarunEggHoldCd(c, InoriW_ID, BlzGetAbilityCooldown(InoriW_ID, GetUnitAbilityLevel(c, InoriW_ID) - 1), 0.01) // финал удержания: накопленные -КД остаются
                        call StopSound(gg_snd_Hero_Inori_W_2, false, false)
                        call DestroyEffect(e2)
                        call DestroyEffect(e3)
                        call DestroyEffect(e5)
                        call ColorEffDummy3(e, 0, 255, 255, 255, 0.39)
                        call ColorEffDummy3(e4, 0, 255, 255, 255, 0.39)
                        call ColorEffDummy3(e6, 0, 255, 255, 255, 0.39)
                    endif
                    set c = null
                    set td = null
                    set e = null
                    set e2 = null
                    set e3 = null
                    set e4 = null
                    set e5 = null
                    set m_InoriW[i] = m_InoriW[ MUI_InoriW]
                    set MUI_InoriW = MUI_InoriW - 1
                    set i = i - 1 // revisit: the moved instance must not skip this tick
                    if MUI_InoriW == -1 then
                        call InoriTick_Off(2)
                    endif
                    call deallocate(this)
                endif
                set i = i + 1
            endloop
        endmethod
        public static method InoriW_Start takes unit NewC, unit NewTd returns nothing
            local thistype this = thistype.create( )
            set src = InoriCastSource
            if src == 0 then
                set src = InoriW_ID
            endif
            set InoriCastSource = 0
            set MUI_InoriW = MUI_InoriW + 1
            set m_InoriW[ MUI_InoriW] = this
            set uiChannelDuration = BlzGetAbilityRealLevelField(BlzGetUnitAbility(NewC, InoriW_ID), ABILITY_RLF_FOLLOW_THROUGH_TIME, IMaxBJ(0, GetUnitAbilityLevel(NewC, InoriW_ID) - 1))
            set c = NewC
            set td = NewTd
            set r = 0
            set check = 0
            set check3 = 0
            set x = GetUnitX(td)
            set y = GetUnitY(td)
            set x1 = GetUnitX(td)
            set y1 = GetUnitY(td)
            set a = GAngle( c , td ) // Angle Between points
            set dmg = GetHeroInt( c , true) * ( InoriW_DamageIntBase + ( InoriW_DamageIntStep * ( GetUnitAbilityLevel( c , InoriW_ID) - 1 ) ) )
            set dmg = dmg + InoriW_DamageStaticBase + ( InoriW_DamageStaticStep * ( GetUnitAbilityLevel( c , InoriW_ID) - 1 ) )
            set rmax = 2
            if LoadInteger(hs, GetHandleId(c), SH_INORI_E_ACTIVE) == 1 then
                set check = 2
                set dmg = GetHeroInt( c , true) * ( InoriEW_DamageIntBase + ( InoriEW_DamageIntStep * ( GetUnitAbilityLevel( c , InoriW_ID) - 1 ) ) )
                set dmg = dmg + InoriEW_DamageStaticBase + ( InoriEW_DamageStaticStep * ( GetUnitAbilityLevel( c , InoriW_ID) - 1 ) )
                call MakeSound("war3mapimported\\Hero_Inori_W2 2")
                call SetUnitAnimationByIndex( c , 10)
                call SetUnitTimeScale(c, 0.25)
            elseif IsUnitEnemy(td, GetOwningPlayer(c)) then
                set check = 1
                call StartSpellUnit2(c)
                call SetUnitFacing(c, a * bj_RADTODEG)
                call SetUnitTimeScale(c, 2.5)
                call SetUnitAnimationByIndex( c , 6)
                call MakeSound("war3mapimported\\Hero_Inori_W6")
            endif
            if check == 0 then
                set r5 = 1000
                call StartSound(gg_snd_Hero_Inori_W_2)
                set r4 = InoriW_GetHealTotal(c)
                set rmax = 99
                set r4 = r4 / 29
                set check3 = LoadInteger(hs, GetHandleId(c), SH_INORI_E)
                if LoadInteger(hs, GetHandleId(c), SH_INORI_E_ACTIVE) == 0 and LoadInteger(hs, GetHandleId(c), SH_PAS_CD) == 0 and LoadInteger(hs, GetHandleId(c), SH_MODE_T) == 0 then
                    set check3 = LoadInteger(hs, GetHandleId(c), SH_INORI_E)
                    if check3 < 4 then
                        call SaveInteger(hs, GetHandleId(c), SH_INORI_E, check3 + 1 )
                    endif
                endif
                call MakeSound("war3mapimported\\Hero_Inori_W 3")
                set e = EffectSpawn("war3mapImported\\wos_[sz]shizhilvzhe3.mdl", x, y, 1, 1, 2, 1)
                set e2 = EffectSpawnColor("war3mapImported\\wos_tx-tsqyuanxing2.mdl", x, y, 1, 0.5, 1.7, 4, 255, 255, 255, 100)
                set e3 = AddSpecialEffectTarget("war3mapImported\\wos_az_airfloww111_pink.mdl", c, "origin")
                set e4 = EffectSpawn("war3mapImported\\wos_music circle1.mdl", x, y, 1, 1, 1, 1)
                set e5 = AddSpecialEffectTarget("war3mapImported\\wos_zdgq.mdl", td, "origin")
                set e6 = EffectSpawn("war3mapImported\\wos_buliding_pedestal_red.mdl", x, y, 1, 1, 1.4, 1)
                call SetUnitAnimationByIndex( c , 7)
            endif
            call SetUnitFacing(c, a * bj_RADTODEG)
            set move = 70
            if MUI_InoriW == 0 then
                call InoriTick_On(2)
            endif
        endmethod
    endstruct

    private struct InoriW2_KS
        private static integer array m_InoriW2
        private static integer MUI_InoriW2 = -1
        unit c
        real x
        real y
        real x1
        real y1
        real r2
        integer k
        real r3
        real r4
        group g
        unit u
        real dmg
        real aoe
        real r
        effect e
        real a
        real rmax
        static method Loop_InoriW2 takes nothing returns nothing
            local integer this
            local real rr1 = 0
            local real rr2 = 0
            local real rr3 = 0
            local real rr4 = 0
            local real rr5 = 0
            local real rr6 = 0
            local real rr7 = 0
            local real rr8 = 0
            local integer i = 0
            loop
                exitwhen i > MUI_InoriW2
                set this = m_InoriW2[i]
                if SpellBoolCaster(c) and r <= rmax then
                    set r = I2R(R2I((r + 0.03) * 1000.0 + 0.5)) / 1000.0
                    set r = RoundReal(r, 3)
                    if r2 > 0.06 then
                        set r2 = 0
                        set k = 0
                        loop
                            exitwhen k == 2
                            set rr1 = GetRandomReal(0, aoe / 2)
                            if k == 0 then
                                set rr2 = a + 90 * bj_DEGTORAD
                            else
                                set rr2 = a - 90 * bj_DEGTORAD
                            endif
                            set rr3 = GetRandomReal(750, 1100)
                            set x1 = GetUnitX(c) + rr1 * Cos(rr2)
                            set y1 = GetUnitY(c) + rr1 * Sin(rr2)
                            set rr4 = GetRandomReal(0, aoe / 1.75)
                            set rr5 = GetRandomReal(0, 359) * bj_DEGTORAD
                            set rr6 = SR0(x + rr4 * Cos(rr5), y + rr4 * Sin(rr5), x1, y1)
                            set rr7 = GetRandomReal(0.75, 1.35)
                            set rr8 = GetRandomReal(1.75, 2.45)
                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_FantasyBattle (1644).mdx", x1, y1, 1, 1, 2, rr3))
                            set e = EffectSpawn3("war3mapImported\\Wos_InoriCrystall_atch2.mdl", x1, y1, a * bj_RADTODEG, rr8, rr7, rr3, -225 )
                            set rr2 = GetRandomReal(0.15, 0.24)
                            set rr3 = GetRandomReal(45, 120)
                            call EMUE(e, rr6, rr2, a)
                            call EHeightSet(e, rr2, rr3)
                            set rr1 = GetRandomReal(0.35, 0.51)
                            call MyRemoveEff(e, rr1)
                            set k = k + 1
                        endloop
                    else
                        set r2 = r2 + 0.03
                    endif
                    if r4 > 0.0 then
                        set r4 = 0
                        set rr1 = GetRandomReal(1, 1.45)
                        set rr2 = GetRandomReal(1.25, 2)
                        set rr4 = GetRandomReal(0, aoe - 100)
                        set rr5 = GetRandomReal(0, 359) * bj_DEGTORAD
                        set x1 = x + rr4 * Cos(rr5)
                        set y1 = y + rr4 * Sin(rr5)
                        call EffectSpawn2("war3mapImported\\wos_1bing_8_inori.mdl", x1, y1, GetRandomReal(0, 359), rr1, rr2, 1, 0.51)
                        set rr1 = GetRandomReal(1, 1.45)
                        set rr2 = GetRandomReal(1.25, 2)
                        set rr4 = GetRandomReal(0, aoe - 100)
                        set rr5 = GetRandomReal(0, 359) * bj_DEGTORAD
                        set x1 = x + rr4 * Cos(rr5)
                        set y1 = y + rr4 * Sin(rr5)
                        call DestroyEffect(EffectSpawn("war3mapImported\\wos_FantasyBattle (1644).mdx", x1, y1, 1, 0.6, 2, 50))
                    else
                        set r4 = r4 + 0.03
                    endif
                    if r3 > 0.21 then
                        set r3 = 0
                        call DecorRemove(c, x, y, aoe, 50)
                        call GroupEnumUnitsInRange(g, x, y, aoe, NoDecor_Cond)
                        loop
                            set u = FirstOfGroup(g)
                            exitwhen u == null
                            if IsUnitEnemy(u, GetOwningPlayer(c)) and SpellBool(u) then
                                call DamageSource(InoriW3_ID)
                                call dmgmag(c, u, dmg)
                                call StunUnit(c, u, InoriTW_Stun)
                                call DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\Other\\Stampede\\StampedeMissileDeath.mdl", u, "chest"))
                            endif
                            call GroupRemoveUnit(g, u)
                        endloop
                    else
                        set r3 = r3 + 0.03
                    endif
                else
                    call DestroyGroup(g)
                    set c = null
                    set e = null
                    set g = null
                    set u = null
                    set m_InoriW2[i] = m_InoriW2[ MUI_InoriW2]
                    set MUI_InoriW2 = MUI_InoriW2 - 1
                    set i = i - 1 // revisit: the moved instance must not skip this tick
                    if MUI_InoriW2 == -1 then
                        call InoriTick_Off(3)
                    endif
                    call deallocate(this)
                endif
                set i = i + 1
            endloop
        endmethod
        public static method InoriW2_Start takes unit NewC, real NewX, real NewY returns nothing
            local thistype this = thistype.create( )
            set MUI_InoriW2 = MUI_InoriW2 + 1
            set m_InoriW2[ MUI_InoriW2] = this
            set c = NewC
            set x = NewX
            set y = NewY
            set r = 0
            set g = CreateGroup()
            set u = null
            set r2 = 0
            set r3 = 0
            set a = GAngle2(c, x, y) // Angle Between points
            set dmg = GetHeroInt( c , true) * ( InoriTW_DamageIntBase + ( InoriTW_DamageIntStep * ( GetUnitAbilityLevel( c , InoriW_ID) - 1 ) ) )
            set dmg = dmg + InoriTW_DamageStaticBase + ( InoriTW_DamageStaticStep * ( GetUnitAbilityLevel( c , InoriW_ID) - 1 ) )
            set aoe = InoriTW_DamageAoe
            set dmg = dmg / 4
            set rmax = 1.3
            set a = GAngle2(c, x, y) // Angle Between points
            call SetUnitFacing(c, a * bj_RADTODEG)
            call MakeSound("war3mapImported\\Hero_Inori_TW2")
            call MakeSound("war3mapImported\\Hero_Inori_TW4")
            call SetUnitAnimationByIndex( c , 6)
            call SetUnitTimeScale(c, 0.95)
            if MUI_InoriW2 == 0 then
                call InoriTick_On(3)
            endif
        endmethod
    endstruct

    private function InoriE_SetBaseHidden takes unit c, boolean hidden returns nothing
        if LoadBoolean(hs, GetHandleId(c), SH_INORI_E_HIDDEN) != hidden then
            call SaveBoolean(hs, GetHandleId(c), SH_INORI_E_HIDDEN, hidden)
            call BlzUnitHideAbility(c, InoriE_ID, hidden)
        endif
    endfunction

    // E entry: a separate E-version is ready; a shared one takes the base ability's remaining cooldown.
    private function InoriE_EnterCd takes unit c, integer eId, real baseLeft, boolean separate returns nothing
        if separate or baseLeft <= 0 then
            call BlzEndUnitAbilityCooldown(c, eId)
        else
            call BlzStartUnitAbilityCooldown(c, eId, baseLeft)
        endif
    endfunction

    // E exit: a separate base ability keeps its own cooldown (remaining at entry minus E time);
    // a shared one takes the E-version's remaining cooldown.
    private function InoriE_ExitCd takes unit c, integer baseId, integer eId, real ownLeft, boolean separate returns nothing
        local real t = ownLeft
        if not separate then
            set t = BlzGetUnitAbilityCooldownRemaining(c, eId)
        endif
        if t > 0 then
            call BlzStartUnitAbilityCooldown(c, baseId, t)
        else
            call BlzEndUnitAbilityCooldown(c, baseId)
        endif
    endfunction

    private struct InoriE_KS
        private static integer array m_InoriE
        private static integer MUI_InoriE = -1
        unit c
        integer lvE // E level at entry (cooldown rules)
        real cdQ // base cooldowns remaining at entry
        real cdW
        real cdR
        real r2
        integer k
        integer k2
        integer k3
        integer k4
        integer check
        integer check2
        integer check3
        real r
        effect e2
        effect e3
        real rmax
        static method Loop_InoriE takes nothing returns nothing
            local integer this
            local integer i = 0
            local real fk
            loop
                exitwhen i > MUI_InoriE
                set this = m_InoriE[i]
                if GetUnitTypeId(c) == check2 then
                    call InoriE_UpdateAura(c)
                    if k3 == 0 then
                        set check = LoadInteger(hs, GetHandleId(c), SH_INORI_E)
                        set fk = GetUnitFacing(c) * bj_DEGTORAD
                        if LoadInteger(hs, GetHandleId(c), SH_MODE_T) == 1 then
                            set k4 = 0
                        endif
                        if k4 == 0 and LoadInteger(hs, GetHandleId(c), SH_PAS_CD) == 0 and LoadInteger(hs, GetHandleId(c), SH_INORI_E_ACTIVE) == 0 and LoadInteger(hs, GetHandleId(c), SH_MODE_T) == 0 then
                            set k4 = 1
                            set check3 = 0
                        endif
                        set fk = 0
                        if check == 0 and check != check3 then
                            set fk = 1
                            set check3 = 0
                            if GetUnitAbilityLevel(c, InoriEE_ID) > 0 then
                                call UnitRemoveAbility(c, InoriEE_ID)
                                call SaveInteger(hs, GetHandleId(c), SH_E_ACTIVATED, 0)
                                call SaveInteger(hs, GetHandleId(c), SH_E_ACTIVATED2, 0)
                                call SetPlayerAbilityAvailable(GetOwningPlayer(c), InoriE_ID, true)
                                call InoriE_SetBaseHidden(c, false)
                            endif
                        elseif check == 1 and check != check3 then
                            set fk = 1
                            set check3 = 1
                        elseif check == 2 and check != check3 then
                            set fk = 1
                            set check3 = 2
                        elseif check == 3 and check != check3 then
                            set fk = 1
                            set check3 = 3
                        elseif check >= 4 and LoadInteger(hs, GetHandleId(c), SH_MODE_T) == 0 and LoadInteger(hs, GetHandleId(c), SH_PAS_CD) == 0 and LoadInteger(hs, GetHandleId(c), SH_INORI_E_ACTIVE) == 0 then
                            set check3 = 5
                            if LoadInteger(hs, GetHandleId(c), SH_E_ACTIVATED2) == 0 then
                                call SaveInteger(hs, GetHandleId(c), SH_E_ACTIVATED2, 1)
                                set fk = 1
                            else
                                set fk = 0
                            endif
                            if fk == 1 or GetUnitAbilityLevel(c, InoriEE_ID) == 0 then
                                // Removing the ready button resets native hide/disable counters once per readiness cycle.
                                call UnitRemoveAbility(c, InoriEE_ID)
                                call UnitAddAbility(c, InoriEE_ID)
                                call SetUnitAbilityLevel(c, InoriEE_ID, IMinBJ(5, GetUnitAbilityLevel(c, InoriE_ID)))
                                // 2026-11-11: once per readiness cycle only. Called every 0.1 s
                                // (the whole time E was ready) it rebuilt the command card 10x/s:
                                // FPS drops and stray native cooldown sprites (blue squares).
                                call SetPlayerAbilityAvailable(GetOwningPlayer(c), InoriEE_ID, true)
                            endif
                            call InoriE_SetBaseHidden(c, true)
                            if k3 == 0 and LoadInteger(hs, GetHandleId(c), SH_E_ACTIVATED) == 1 then
                                set k3 = 1
                                call UnitRemoveAbility(c, InoriEE_ID)
                                call SaveInteger(hs, GetHandleId(c), SH_INORI_E, 0)
                                call SaveInteger(hs, GetHandleId(c), SH_INORI_E_ACTIVE, 1)
                                call SetPlayerAbilityAvailable(GetOwningPlayer(c), InoriE_ID, true)
                                call InoriE_SetBaseHidden(c, false)
                                call SaveInteger(hs, GetHandleId(c), SH_E_ACTIVATED, 0)
                                set r = 0
                                set k = GetRandomInt(1, 3)
                                if k == 1 then
                                    call MakeSound("war3mapimported\\Hero_Inori_E1")
                                elseif k == 2 then
                                    call MakeSound("war3mapimported\\Hero_Inori_E2")
                                elseif k == 3 then
                                    call MakeSound("war3mapimported\\Hero_Inori_E3")
                                endif
                                call MakeSound("war3mapimported\\Hero_Inori_E4")
                                set e2 = AddSpecialEffectTarget("war3mapimported\\Wos_InoriCrystall_atch.mdx", c, "hand right")
                                set e3 = AddSpecialEffectTarget("war3mapimported\\Wos_InoriCrystall_atch.mdx", c, "hand left")
                                call InoriAttackArt(c)
                                call UnitAddAbility(c, InoriE_Atk_ID)
                                call AddSpellLevel(c, 'A01C', GetUnitAbilityLevel(c, InoriE_ID), true)
                                call SetUnitAbilityLevel(c, InoriE_Atk_ID, GetUnitAbilityLevel(c, InoriE_ID))
                                if GetUnitAbilityLevel(c, InoriE_ID) == 1 then
                                    call UnitAddAbility(c, InoriE_Regen1_ID)
                                elseif GetUnitAbilityLevel(c, InoriE_ID) == 2 then
                                    call UnitAddAbility(c, InoriE_Regen2_ID)
                                elseif GetUnitAbilityLevel(c, InoriE_ID) == 3 then
                                    call UnitAddAbility(c, InoriE_Regen3_ID)
                                elseif GetUnitAbilityLevel(c, InoriE_ID) == 4 then
                                    call UnitAddAbility(c, InoriE_Regen4_ID)
                                elseif GetUnitAbilityLevel(c, InoriE_ID) == 5 then
                                    call UnitAddAbility(c, InoriE_Regen5_ID)
                                endif
                                if GetUnitAbilityLevel(c, InoriQ2_ID) == 0 then
                                    call UnitAddAbility(c, InoriQ2_ID)
                                    call UnitAddAbility(c, InoriW2_ID)
                                endif
                                  //  call BlzStartUnitAbilityCooldown(c,InoriQ2_ID,BlzGetUnitAbilityCooldownRemaining(c,InoriQ_ID)-5)
                                   // call BlzStartUnitAbilityCooldown(c,InoriW2_ID,BlzGetUnitAbilityCooldownRemaining(c,InoriW_ID)-5)
                                call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_FSAeff (203).mdl", c, "origin"))
                                call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_FSAeff (199).mdl", c, "origin"))
                                call SetUnitAbilityLevel(c, InoriQ2_ID, GetUnitAbilityLevel(c, InoriQ_ID))
                                call SetUnitAbilityLevel(c, InoriW2_ID, GetUnitAbilityLevel(c, InoriW_ID))
                                if GetUnitAbilityLevel(c, InoriR_ID) > 0 then
                                    call UnitAddAbility(c, InoriER_ID)
                                    call SetUnitAbilityLevel(c, InoriER_ID, GetUnitAbilityLevel(c, InoriR_ID))
                                  //  call BlzStartUnitAbilityCooldown(c,InoriER_ID,BlzGetUnitAbilityCooldownRemaining(c,InoriR_ID)-5)
                                endif
                                set lvE = GetUnitAbilityLevel(c, InoriE_ID)
                                set cdQ = BlzGetUnitAbilityCooldownRemaining(c, InoriQ_ID)
                                set cdW = BlzGetUnitAbilityCooldownRemaining(c, InoriW_ID)
                                set cdR = BlzGetUnitAbilityCooldownRemaining(c, InoriR_ID)
                                call SetPlayerAbilityAvailable(Player(k2), InoriQ2_ID, true)
                                call SetPlayerAbilityAvailable(Player(k2), InoriW2_ID, true)
                                call SetPlayerAbilityAvailable(Player(k2), InoriER_ID, true)
                                call SetPlayerAbilityAvailable(Player(k2), InoriQ_ID, false)
                                call SetPlayerAbilityAvailable(Player(k2), InoriW_ID, false)
                                call SetPlayerAbilityAvailable(Player(k2), InoriR_ID, false)
                                call InoriE_EnterCd(c, InoriQ2_ID, cdQ, lvE >= InoriE_ResetQLevel)
                                call InoriE_EnterCd(c, InoriW2_ID, cdW, lvE >= InoriE_ResetWLevel)
                                if GetUnitAbilityLevel(c, InoriER_ID) > 0 then
                                    call InoriE_EnterCd(c, InoriER_ID, cdR, lvE >= InoriE_ResetRLevel)
                                endif
                                set rmax = InoriE_Duration
                            endif
                        endif
                        if fk == 1 then
                            call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_FSAeff (200).mdl", c, "origin"))
                        endif
                    else
                        if r < rmax and SpellBoolCaster(c) and LoadInteger(hs, GetHandleId(c), SH_MODE_T) == 0 then
                            if IsUnitPaused(c) == false then
                                set r = r + 0.1
                                set r = RoundReal(r, 2)
                            endif
                            call WUI_HeroProgress(c, InoriE_ID, "Void Absorption", rmax - r, rmax, true)
                        else
                            call InoriE_ExitCd(c, InoriQ_ID, InoriQ2_ID, cdQ - r, lvE >= InoriE_ResetQLevel)
                            call InoriE_ExitCd(c, InoriW_ID, InoriW2_ID, cdW - r, lvE >= InoriE_ResetWLevel)
                            if GetUnitAbilityLevel(c, InoriR_ID) > 0 and GetUnitAbilityLevel(c, InoriER_ID) > 0 then
                                call InoriE_ExitCd(c, InoriR_ID, InoriER_ID, cdR - r, lvE >= InoriE_ResetRLevel)
                            endif
                            set r = 0
                            set k4 = 0
                            set k3 = 0
                            if GetUnitCurrentOrder(c) == OrderId("bloodluston") or GetUnitCurrentOrder(c) == OrderId("coldarrows") or GetUnitCurrentOrder(c) == OrderId("breathoffrost") then
                                call IssueImmediateOrder(c, "stop")
                            endif
                            call UnitRemoveAbility(c, InoriEE_ID)
                            call SetPlayerAbilityAvailable(Player(k2), InoriQ2_ID, false)
                            call SetPlayerAbilityAvailable(Player(k2), InoriW2_ID, false)
                            call SetPlayerAbilityAvailable(Player(k2), InoriER_ID, false)
                            call AddSpellLevel(c, 'A01C', GetUnitAbilityLevel(c, InoriE_ID), false)
                            call UnitRemoveAbility(c, InoriE_Regen5_ID)
                            call UnitRemoveAbility(c, InoriE_Regen1_ID)
                            call UnitRemoveAbility(c, InoriE_Regen2_ID)
                            call UnitRemoveAbility(c, InoriE_Regen3_ID)
                            call UnitRemoveAbility(c, InoriE_Regen4_ID)
                            call UnitRemoveAbility(c, InoriE_Atk_ID)
                            if LoadInteger(hs, GetHandleId(c), SH_MODE_T) == 0 then
                                call SetPlayerAbilityAvailable(Player(k2), InoriQ_ID, true)
                                call SetPlayerAbilityAvailable(Player(k2), InoriW_ID, true)
                                call SetPlayerAbilityAvailable(Player(k2), InoriR_ID, true)
                            endif
                            call SaveInteger(hs, GetHandleId(c), SH_E_ACTIVATED, 0)
                            call SaveInteger(hs, GetHandleId(c), SH_E_ACTIVATED2, 0)
                            call SaveInteger(hs, GetHandleId(c), SH_PAS_CD, 1)
                            call SetPlayerAbilityAvailable(GetOwningPlayer(c), InoriE_ID, true)
                                call InoriE_SetBaseHidden(c, false)
                            call MyFlush(GetHandleId(c), SH_PAS_CD, 0, PassiveCD_Start(c, InoriE_ID, InoriE_CDBase - (InoriE_CDReduce * GetUnitAbilityLevel(c, InoriE_ID) - 1)))
                            call SaveInteger(hs, GetHandleId(c), SH_INORI_E, 0)
                            call SaveInteger(hs, GetHandleId(c), SH_INORI_E_ACTIVE, 0)
                            call InoriAttackArt(c)
                                call WUI_HeroProgress(c, InoriE_ID, "Void Absorption", 0.00, 0.00, true)
                            call DestroyEffect(e2)
                            call DestroyEffect(e3)
                            set e2 = null
                            set e3 = null
                        endif
                    endif
                else
                        call WUI_HeroProgress(c, InoriE_ID, "Void Absorption", 0.00, 0.00, true)
                    call DestroyEffect(e2)
                    call DestroyEffect(e3)
                    set c = null
                    set e2 = null
                    set e3 = null
                    set m_InoriE[i] = m_InoriE[ MUI_InoriE]
                    set MUI_InoriE = MUI_InoriE - 1
                    set i = i - 1 // revisit: the moved instance must not skip this tick
                    if MUI_InoriE == -1 then
                        call InoriTick10_Off(0)
                    endif
                    call deallocate(this)
                endif
                set i = i + 1
            endloop
        endmethod
        public static method InoriE_Start takes unit NewC returns nothing
            local thistype this = thistype.create( )
            set MUI_InoriE = MUI_InoriE + 1
            set m_InoriE[ MUI_InoriE] = this
            set c = NewC
            call SaveInteger(hs, GetHandleId(c), SH_INORI_E, 0)
            set check = 1
            set check2 = GetUnitTypeId(c)
            set k3 = 0
            set k4 = 0
            set check3 = -1
            set k2 = GetPlayerId(GetOwningPlayer(c))
            set r = 0
            set lvE = 0
            set cdQ = 0
            set cdW = 0
            set cdR = 0
            if MUI_InoriE == 0 then
                call InoriTick10_On(0)
            endif
        endmethod
    endstruct

    private struct InoriRSongFx
        effect casterVoid
        effect zone
        effect stars
        effect pillar
        effect land
        effect follow
        effect body
        effect rise
        effect groundVoid
        real opacity = 1
        real intro = 1

        static method create takes unit caster, real x, real y, real scale, boolean red returns thistype
            local thistype this = thistype.allocate()
            if red then
                set casterVoid = AddSpecialEffectTarget(InoriR_RedVoid, caster, "origin")
                set zone = EffectSpawn("war3mapImported\\wos_InoriRed_zone.mdl", x, y, 1, 1, 13*scale, 1)
                set stars = EffectSpawn("war3mapImported\\wos_InoriRed_farseer.mdl", x, y, 1, 0.2, scale, 1)
                set pillar = EffectSpawn("war3mapImported\\wos_InoriRed_yeqi1.mdl", x, y, 1, 0.2, scale, 800)
                set land = EffectSpawn("war3mapImported\\wos_InoriRed_land.mdl", x, y, 1, 1, 2*scale, 1)
                set follow = EffectSpawn("war3mapImported\\wos_InoriRed_yeqi3.mdl", GetUnitX(caster), GetUnitY(caster), 1, 1, 3*scale, 1)
                set body = AddSpecialEffectTarget("war3mapImported\\wos_InoriRed_zdgq.mdl", caster, "origin")
                set rise = AddSpecialEffectTarget("war3mapImported\\wos_InoriRed_rise.mdl", caster, "origin")
                set groundVoid = EffectSpawn(InoriR_RedVoid, x + 155, y, 1, 1, 7.25*scale, 1)
                call SetOpacity(0)
            else
                set casterVoid = AddSpecialEffectTarget(InoriR_BlueVoid, caster, "origin")
                set zone = EffectSpawn("war3mapImported\\wos_inori_r.mdl", x, y, 1, 1, 1, 1)
                set stars = EffectSpawn("war3mapImported\\wos_Hero_FarSeer2.mdl", x, y, 1, 0.2, scale, 1)
                set pillar = EffectSpawnColor("war3mapImported\\wos_BD_YEQI1.mdl", x, y, 1, 0.2, scale, 800, 255, 255, 255, 145)
                set land = EffectSpawn("war3mapImported\\wos_LightBlueLand.mdl", x, y, 1, 1, 2*scale, 1)
                set follow = EffectSpawn("war3mapImported\\wos_BD_YEQI03.mdl", GetUnitX(caster), GetUnitY(caster), 1, 1, 3*scale, 1)
                set body = AddSpecialEffectTarget("war3mapImported\\wos_zdgq.mdl", caster, "origin")
                set rise = AddSpecialEffectTarget("war3mapImported\\wos_qicai-lizi-shangsheng2.mdl", caster, "origin")
                set groundVoid = null
                call AnimateIntro(0, scale)
            endif
            return this
        endmethod

        method AnimateIntro takes real elapsed, real scale returns nothing
            set intro = RMinBJ(1, elapsed / 1.5)
            call BlzSetSpecialEffectScale(zone, 1 + (13*scale - 1)*RMinBJ(1, elapsed))
            call BlzSetSpecialEffectAlpha(zone, R2I(255*intro))
            call BlzSetSpecialEffectAlpha(stars, R2I(255*intro))
        endmethod

        method SetOpacity takes real value returns nothing
            local integer alpha = R2I(255*value)
            set opacity = value
            call BlzSetSpecialEffectAlpha(casterVoid, alpha)
            call BlzSetSpecialEffectAlpha(zone, alpha)
            call BlzSetSpecialEffectAlpha(stars, alpha)
            call BlzSetSpecialEffectAlpha(pillar, R2I(145*value))
            call BlzSetSpecialEffectAlpha(land, alpha)
            call BlzSetSpecialEffectAlpha(follow, alpha)
            call BlzSetSpecialEffectAlpha(body, alpha)
            call BlzSetSpecialEffectAlpha(rise, alpha)
            if groundVoid != null then
                call BlzSetSpecialEffectAlpha(groundVoid, alpha)
            endif
        endmethod

        method destroy takes nothing returns nothing
            if opacity > 0 then
                call ColorEffDummy3Alpha(zone, 0, 255, 255, 255, R2I(255*opacity*intro), 0.6)
                call ColorEffDummy3Alpha(stars, 0, 255, 255, 255, R2I(255*opacity*intro), 0.6)
                call ColorEffDummy3Alpha(pillar, 0, 255, 255, 255, R2I(145*opacity), 0.6)
                call ColorEffDummy3Alpha(follow, 0, 255, 255, 255, R2I(255*opacity), 0.6)
            else
                call DestroyEffect(zone)
                call DestroyEffect(stars)
                call DestroyEffect(pillar)
                call DestroyEffect(follow)
            endif
            call DestroyEffect(casterVoid)
            call DestroyEffect(body)
            call DestroyEffect(rise)
            call DestroyEffect(land)
            if groundVoid != null then
                call DestroyEffect(groundVoid)
            endif
            set casterVoid = null
            set zone = null
            set stars = null
            set pillar = null
            set land = null
            set follow = null
            set body = null
            set rise = null
            set groundVoid = null
            call deallocate()
        endmethod
    endstruct

    // Invulnerability: this spell contains a StartSpellUnit/Avul phase.
    private struct InoriR_KS
        private static integer array m_InoriR
        private static integer MUI_InoriR = -1
        unit c
        real x
        real y
        real r2
        integer k
        real scale
        real r3
        real r5
        real r6
        group g
        unit u
        real dmg
        integer check
        integer check2
        real aoe
        real move
        boolean b
        real r
        effect e
        InoriRSongFx blueFx
        InoriRSongFx redFx
        real a
        real rmax
        // Lv. 35 buff phase: (re)applies +InoriR_DmgBuffBonus% damage dealt for InoriR_DmgBuffDuration sec, no heal.
        static method ApplyDmgBuff takes unit caster, real cx, real cy, real radius returns nothing
            local group grp = CreateGroup()
            local player owner = GetOwningPlayer(caster)
            local unit u
            call GroupEnumUnitsInRange(grp, cx, cy, radius, NoDecor_Cond)
            loop
                set u = FirstOfGroup(grp)
                exitwhen u == null
                call GroupRemoveUnit(grp, u)
                if IsUnitAlly(u, owner) and GetWidgetLife(u) > 0.405 and not IsUnitType(u, UNIT_TYPE_DEAD) and not IsUnitType(u, UNIT_TYPE_STRUCTURE) then
                    if GetUnitAbilityLevel(u, InoriR_DmgBuff_ID) == 0 then // flash only on the first application
                        call DestroyEffect(AddSpecialEffectTarget(InoriR_RedCleanse, u, "chest"))
                    endif
                    call BuffUnit01(caster, u, InoriR_DmgBuffAbi_ID, "innerfire", 1)
                endif
            endloop
            call DestroyGroup(grp)
            set grp = null
            set owner = null
        endmethod
        static method Loop_InoriR takes nothing returns nothing
            local integer this
            local integer i = 0
            local real hh
            local real fade
            loop
                exitwhen i > MUI_InoriR
                set this = m_InoriR[i]
                call WUI_HeroProgress(c, InoriR_ID, "Song of Salvation", rmax - r, rmax, true)
                set b = r < rmax and SpellBoolCaster(c) and (check != 0 or SR3(c, x, y) <= aoe)
                if b then
                    set r = RMinBJ(rmax, I2R(R2I((r + 0.03) * 1000.0 + 0.5)) / 1000.0)
                    if check == 0 then
                        if blueFx != 0 then
                            call BlzSetSpecialEffectPosition(blueFx.follow, GetUnitX(c), GetUnitY(c), GetUnitFlyHeight(c))
                            if r <= 1.5 then
                                call blueFx.AnimateIntro(r, scale)
                            endif
                            if r == InoriR_AntiDebuffStartTime then
                                set blueFx.groundVoid = EffectSpawn(InoriR_BlueVoid, x + 155, y, 1, 1, 7.25*scale, 1)
                            endif
                            if rmax > InoriR_HealTime and r >= InoriR_HealTime - InoriR_ColorFadeTime then
                                if redFx == 0 then
                                    set redFx = InoriRSongFx.create(c, x, y, scale, true)
                                endif
                                set fade = RMinBJ(1, (r - (InoriR_HealTime - InoriR_ColorFadeTime)) / InoriR_ColorFadeTime)
                                call blueFx.SetOpacity(1 - fade)
                                call redFx.SetOpacity(fade)
                                if fade >= 1 then
                                    call blueFx.destroy()
                                    set blueFx = 0
                                endif
                            endif
                        endif
                        if redFx != 0 then
                            call BlzSetSpecialEffectPosition(redFx.follow, GetUnitX(c), GetUnitY(c), GetUnitFlyHeight(c))
                        endif
                        if r3 > 0.21 then
                            set r3 = 0
                            call OkarunEggHoldCd(c, InoriR_ID, BlzGetAbilityCooldown(InoriR_ID, GetUnitAbilityLevel(c, InoriR_ID) - 1), 1.0) // удержание КД: -КД (Altair E) не сбрасывается
                        else
                            set r3 = r3 + 0.03
                        endif
                        if LoadInteger(hs, GetHandleId(c), SH_INORI_R_CLEAR) == 1 then
                            call GroupEnumUnitsInRange(g, x, y, aoe, null)
                            loop
                                set u = FirstOfGroup(g)
                                exitwhen u == null
                                if IsUnitAlly(u, GetOwningPlayer(c)) then
                                    call DebuffClear(u)
                                    if r >= InoriR_HealTime and redFx != 0 then
                                        call DestroyEffect(AddSpecialEffectTarget(InoriR_RedCleanse, u, "chest"))
                                    else
                                        call DestroyEffect(AddSpecialEffectTarget(InoriR_BlueCleanse, u, "chest"))
                                    endif
                                endif
                                call GroupRemoveUnit(g, u)
                            endloop
                            call SaveInteger(hs, GetHandleId(c), SH_INORI_R_CLEAR, 0)
                        endif
                        // Lv. 35: after the heal time the zone stays and pulses the damage buff instead of healing
                        if check2 == 0 and rmax > InoriR_HealTime and r >= InoriR_HealTime then
                            set check2 = 1
                            set r2 = 0
                            call thistype.ApplyDmgBuff(c, x, y, aoe)
                        endif
                        if check2 == 1 then
                            if r2 > InoriR_DmgBuffPulse - 0.04 then
                                set r2 = 0
                                call VisionTimed(GetOwningPlayer(c), x, y, aoe + 300, 1.25)
                                call thistype.ApplyDmgBuff(c, x, y, aoe)
                            else
                                set r2 = r2 + 0.03
                            endif
                        elseif r < InoriR_HealTime and r2 > 0.94 then
                            set r2 = 0
                            set hh = dmg
                            call VisionTimed(GetOwningPlayer(c), x, y, aoe + 300, 1.25)
                            call GroupEnumUnitsInRange(g, x, y, aoe, null)
                            loop
                                set u = FirstOfGroup(g)
                                exitwhen u == null
                                if IsUnitAlly(u, GetOwningPlayer(c)) then
                                    call SetHpCurrent2Quiet(c,u, hh)
                                    endif
                                call GroupRemoveUnit(g, u)
                            endloop
                        else
                            set r2 = r2 + 0.03
                        endif
                    elseif check == 1 then
                        if r == 0.45 then
                            call DestroyEffect(EffectSpawnColor("war3mapimported\\wos_Mdx_Effect_05 Mikoto AZ_Dust Rush 01.mdl", GetUnitX(c), GetUnitY(c), a * bj_RADTODEG , 1, 1.1, 1, 255, 255, 255, 115))
                            call DestroyEffect(EffectSpawnColor("war3mapImported\\wos_tx-ha_nitu.mdl", GetUnitX(c) - 70 * Cos(a), GetUnitY(c) - 70 * Sin(a), a * bj_RADTODEG , 2, 2.725, 1, 255, 255, 255, 155))
                            call DestroyEffect(EffectSpawnColor("war3mapImported\\wos_tx-ha_nitu.mdl", GetUnitX(c) - 70 * Cos(a + 0.25 * bj_DEGTORAD), GetUnitY(c) - 70 * Sin(a + 0.25 * bj_DEGTORAD), a * bj_RADTODEG + 55 , 2, 2.725, 1, 255, 255, 255, 155))
                            call DestroyEffect(EffectSpawnColor("war3mapImported\\wos_tx-ha_nitu.mdl", GetUnitX(c) - 70 * Cos(a - 0.25 * bj_DEGTORAD), GetUnitY(c) - 70 * Sin(a - 0.25 * bj_DEGTORAD), a * bj_RADTODEG - 55 , 2, 2.725, 1, 255, 255, 255, 155))
                        endif
                        if r > 0.45 then
                            if SR3(c, x, y) > 100 and r < rmax - 0.3 then
                                set a = GAngle2(c, x, y)
                                call MoveUnit(c, move, a)
                                call ColorEffDummy3(EffectSpawn3("war3mapImported\\wos_jiejin.mdl", GetUnitX(c), GetUnitY(c), GetRandomReal(0, 359), 2, GetRandomReal(0.25, 0.5), 1, -45), 0.7, 255, 255, 255, 0.45)
                            else
                                set r = 999
                                set x = GetUnitX(c) + 80 * Cos(a)
                                set y = GetUnitY(c) + 80 * Sin(a)
                                call DecorRemove(c, x, y, aoe, 40)
                                call MakeSound("war3mapImported\\Hero_Inori_EQ")
                                call ColorEffDummy3(EffectSpawn("war3mapImported\\wos_ana-animeslashfinal_black_zi_q2.mdl", x - 300 * Cos(a), y - 300 * Sin(a), a * bj_RADTODEG, 0.8, 4, 165), 0.6, 255, 255, 255, 0.06)
                                set k = 0
                                set r5 = 250
                                set r6 = -60 * bj_DEGTORAD
                                set x = GetUnitX(c) - 180 * Cos(a)
                                set y = GetUnitY(c) - 180 * Sin(a)
                                loop
                                    exitwhen k == 6
                                    call ColorEffDummy3(EffectSpawn3("war3mapImported\\Wos_InoriCrystall.mdl", x + (r5 + 80) * Cos(a + r6), y + (r5 + 80) * Sin(a + r6), (a + r6) * bj_RADTODEG + 180, 1, 2, 1, -45), 0.3, 255, 255, 255, 0.9)
                                    call DestroyEffect(EffectSpawn("war3mapImported\\wos_FSAeff (147).mdl", x + r5 * Cos(a + r6), y + r5 * Sin(a + r6), (a + r6) * bj_RADTODEG, 1.5, 0.6, 1))
                                    call ColorEffDummy3(EffectSpawn("war3mapImported\\wos_1bing_6inori.mdl", x + r5 * Cos(a + r6), y + r5 * Sin(a + r6), (a + r6) * bj_RADTODEG, 0.5, 1.4, 1), 0.3, 255, 255, 255, 0.9)
                                    call ColorEffDummy3(EffectSpawn("war3mapImported\\wos_1bing_6inori.mdl", x + (r5 + 150) * Cos(a + r6), y + (r5 + 150) * Sin(a + r6), (a + r6) * bj_RADTODEG, 0.5, 2.15, 1), 0.3, 255, 255, 255, 0.9)
                                    set k = k + 1
                                    set r6 = r6 + 30 * bj_DEGTORAD
                                endloop
                                call GroupEnumUnitsInRange(g, x, y, aoe, NoDecor_Cond)
                                loop
                                    set u = FirstOfGroup(g)
                                    exitwhen u == null
                                    if IsUnitEnemy(u, GetOwningPlayer(c)) and SpellBool(u) then
                                        call DamageSource(InoriER_ID) // ER (Resonant Slice), not plain R
                                        call dmgmag(c, u, dmg)
                                        call DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\Other\\Stampede\\StampedeMissileDeath.mdl", u, "chest"))
                                    endif
                                    call GroupRemoveUnit(g, u)
                                endloop
                            endif
                        endif
                    endif
                else
                    if check == 0 then
                        // Cooldown is already held by OkarunEggCd during the song (keeps the egg reduction).
                        call StopSound(gg_snd_Hero_Inori_R, false, false)
                        if blueFx != 0 then
                            call blueFx.destroy()
                            set blueFx = 0
                        endif
                        if redFx != 0 then
                            call redFx.destroy()
                            set redFx = 0
                        endif
                    else
                        call DestroyEffect(e)
                        call StopSpellUnit(c)
                    endif
                    call DestroyGroup(g)
                    set c = null
                    set e = null
                    set g = null
                    set u = null
                    set m_InoriR[i] = m_InoriR[ MUI_InoriR]
                    set MUI_InoriR = MUI_InoriR - 1
                    set i = i - 1 // revisit: the moved instance must not skip this tick
                    if MUI_InoriR == -1 then
                        call InoriTick_Off(4)
                    endif
                    call deallocate(this)
                endif
                set i = i + 1
            endloop
        endmethod
        public static method InoriR_Start takes unit NewC, real NewX, real NewY returns nothing
            local thistype this = thistype.create( )
            set MUI_InoriR = MUI_InoriR + 1
            set m_InoriR[ MUI_InoriR] = this
            set c = NewC
            set x = NewX
            set y = NewY
            set r = 0
            set u = null
            set r2 = 0
            set g = CreateGroup()
            set check2 = 0
            set check = 0
            set blueFx = 0
            set redFx = 0
            set a = GAngle2(c, x, y) // Angle Between points
            if LoadInteger(hs, GetHandleId(c), SH_INORI_E_ACTIVE) == 1 then
                set rmax = 1.2
                set check = 1
                set move = 90
                call StartSpellUnit(c)
                set aoe = InoriER_DamageAoe
                set dmg = GetHeroInt( c , true) * ( InoriER_DamageIntBase + ( InoriER_DamageIntStep * ( GetUnitAbilityLevel( c , InoriR_ID) - 1 ) ) )
                call SetUnitTimeScale(c, 0.425)
                call SetUnitAnimationByIndex(c, 15)
                call MakeSound("war3mapImported\\Hero_Inori_ER2")
                set e = AddSpecialEffectTarget("war3mapImported\\wos_Void04.mdl", c, "origin")
            else
                set x = GetUnitX(c)
            set y = GetUnitY(c)
            set a = GetUnitFacing(c)*bj_DEGTORAD
                set dmg = GetHeroInt( c , true) * ( InoriR_HealIntBase + ( InoriR_HealIntStep * ( GetUnitAbilityLevel( c , InoriR_ID) - 1 ) ) )
                set dmg = dmg + ( InoriR_HealStaticBase + ( InoriR_HealStaticStep * ( GetUnitAbilityLevel( c , InoriR_ID) - 1 ) ) )
                set aoe = InoriR_HealAoe
                if GetHeroLevel(c)>= 35 then 
                set aoe = aoe + InoriR_HealAoeAdd
                endif
                set scale = aoe/1250
                set rmax = InoriR_HealTime
                if GetHeroLevel(c) >= 35 then
                    set rmax = rmax + InoriR_DmgBuffPhase // the zone stays, pulsing the damage buff (no heal)
                endif
                call SetUnitFacing(c, a * bj_RADTODEG)
                call SetUnitTimeScale(c, 1.25)
                call StartSound(gg_snd_Hero_Inori_R)
                call SetUnitTimeScale(c, 2.25)
                call SetUnitAnimationByIndex(c, 7)
                set blueFx = InoriRSongFx.create(c, x, y, scale, false)
            endif
            set r5 = 1.5
            if MUI_InoriR == 0 then
                call InoriTick_On(4)
            endif
        endmethod
    endstruct

    // Invulnerability: this spell contains a StartSpellUnit/Avul phase.
    private struct InoriR2_KS
        private static integer array m_InoriR2
        private static integer MUI_InoriR2 = -1
        unit c
        real x
        real y
        real x1
        real y1
        real r2
        integer k
        group g
        group g2
        unit u
        real dmg
        real aoe
        real move
        real r
        real a
        real rmax
        static method Loop_InoriR2 takes nothing returns nothing
            local integer this
            local integer i = 0
            local real rr1 = 0
            local real rr2 = 0
            local real rr3 = 0
            local real rr4 = 0
            loop
                exitwhen i > MUI_InoriR2
                set this = m_InoriR2[i]
                if SpellBoolCaster(c) and r <= rmax then
                    set r = I2R(R2I((r + 0.03) * 1000.0 + 0.5)) / 1000.0
                    if r == 0.45 then
                        call MakeSound("war3mapImported\\Hero_Inori_TR2")
                        call MyRemoveEff(EffectSpawnScale("war3mapImported\\wos_pinkfloor1.mdl", GetUnitX(c), GetUnitY(c), 1, 1, 1.5, 1, 0.8, 1.5, 2.75), 1.75)
                        call MyRemoveEff(EffectSpawnScale("war3mapImported\\wos_GameBABY_qilongzhu_004.mdl", GetUnitX(c), GetUnitY(c), 0, 1.1, 1, 1, 0.8, 1, 2.45), 1.75)
                    endif
                    if r == 0.51 or r == 0.75 or r == 0.87 or r == 0.99 or r == rmax - 0.3 or r == rmax - 0.18 or r == rmax - 0.09 or r == rmax then
                        set k = 0
                        if r == 0.51 or r == rmax - 0.3 then
                            set rr1 = 250
                            set rr2 = 1.5
                            set rr3 = 1.25
                            if r == rmax - 0.3 then
                                call MakeSound("war3mapImported\\Hero_Inori_TR2")
                                if r< 1.2 then 
                                call DestroyEffect(EffectSpawnScale("war3mapImported\\wos_pinkfloor1.mdl", x, y, 1, 4, 1.5, 1, 0.8, 0.5, 2.45))
                                endif
                                call MyRemoveEff(EffectSpawnScale("war3mapImported\\wos_GameBABY_qilongzhu_004.mdl", x, y, 0, 1.1, 1.1, 1, 0.8, 1, 2.65), 1.15)
                            endif
                        elseif r == 0.51 or r == rmax - 0.18 then
                            set rr1 = 400
                            set rr2 = 1.85
                            set rr3 = 1.25
                        elseif r == 0.87 or r == rmax - 0.09 then
                            set rr1 = 500
                            set rr2 = 2.15
                            set rr3 = 1.25
                        elseif r == 0.99 or r == rmax then
                            set rr1 = 600
                            set rr2 = 2.45
                            set rr3 = 1.25
                        endif
                        if r > 1. then
                            set rr2 = rr2 + 0.09
                        endif
                        set aoe = aoe + InoriR2_DamageAoeAdd
                        loop
                            exitwhen k == 8
                            call MyRemoveEff(EffectSpawn3("war3mapImported\\Wos_InoriCrystall.mdl", x + rr1 * Cos(k * 45 * bj_DEGTORAD), y + rr1 * Sin(k * 45 * bj_DEGTORAD), k * 45 + 180, 1, rr2, 1, -45), rr3)
                            set k = k + 1
                        endloop
                        call GroupClear(g)
                        call DecorRemove(c, x, y, aoe, 100)
                        call GroupEnumUnitsInRange(g, x, y, aoe, NoDecor_Cond)
                        loop
                            set u = FirstOfGroup(g)
                            exitwhen u == null
                            if IsUnitEnemy(u, GetOwningPlayer(c)) and SpellBool(u) then
                                if IsUnitInGroup(u, g2) == false then
                                    call GroupAddUnit(g2, u)
                                    if r < 1.5 then
                                        call DamageSource('A06C')
                                        call dmgmag(c, u, dmg * 0.25)
                                    else
                                        call DamageSource('A06C')
                                        call dmgmag(c, u, dmg)
                                    endif
                                endif
                                call MUE(u, aoe - SR3(u, x, y) , 0.3, GAngle3(x, y, u))
                            endif
                            call GroupRemoveUnit(g, u)
                        endloop
                    endif
                    if r == 1.02 then
                        call GroupClear(g2)
                        set x = GetUnitX(c) + 200 * Cos(a)
                        set y = GetUnitY(c) + 200 * Sin(a)
                        call SetUnitTimeScale(c, 0)
                        set move = 80
                        call MakeSound("war3mapImported\\Hero_Inori_EQ")
                        set aoe = InoriR2_DamageAoe
                        call MouseOn(GetOwningPlayer(c))
                        call SaveInteger(hs, GetHandleId(GetOwningPlayer(c)), SH_RAIDEN_TT_R, 1)
                    endif
                    if r > 1. and r < rmax - 0.3 then
                        set x1 = GetMouseX(GetOwningPlayer(c))
                        set y1 = GetMouseY(GetOwningPlayer(c))
                        set a = GAngle4(x, y, x1, y1)
                        set x = x + move * Cos(a)
                        set y = y + move * Sin(a)
                        if SR3(c, x, y) > InoriR2_MaxRange then
                            set a = GAngle2(c, x, y)
                            set x = GetUnitX(c) + (InoriR2_MaxRange - 5) * Cos(a)
                            set y = GetUnitY(c) + (InoriR2_MaxRange - 5) * Sin(a)
                        endif
                        if r2 > 0.09 then
                            set r2 = 0
                            call VisionTimed(GetOwningPlayer(c), x, y, 1000, 1.25)
                            call DecorRemove(c, x, y, aoe, 100)
                            call GroupClear(g)
                            call GroupEnumUnitsInRange(g, x, y, aoe, NoDecor_Cond)
                            loop
                                set u = FirstOfGroup(g)
                                exitwhen u == null
                                if IsUnitEnemy(u, GetOwningPlayer(c)) and SpellBool(u) and IsUnitInGroup(u, g2) == false then
                                    call GroupAddUnit(g2, u)
                                    call DamageSource('A06C')
                                    call dmgmag(c, u, dmg)
                                    call RootUnit(c, u, 2)
                                    call MUE(u, SR3(u, x, y), 0.15, GAngle2(u, x, y))
                                endif
                                call GroupRemoveUnit(g, u)
                            endloop
                            set k = 0
                            set rr1 = GetRandomReal(100, 250)
                            set rr2 = 1.95
                            set rr3 = 1.25
                            set rr4 = GetRandomReal(0, 359) * bj_DEGTORAD
                            loop
                                exitwhen k == 4
                                call MyRemoveEff(EffectSpawn3("war3mapImported\\Wos_InoriCrystall.mdl", x + rr1 * Cos(k * 90 * bj_DEGTORAD + rr4), y + rr1 * Sin(k * 90 * bj_DEGTORAD + rr4), k * 45 + 180, 1, rr2, 1, -45), rr3)
                                set k = k + 1
                            endloop
                        else
                            set r2 = r2 + 0.03
                        endif
                    endif
                else
                    call SaveInteger(hs, GetHandleId(GetOwningPlayer(c)), SH_RAIDEN_TT_R, 0)
                    call MouseOff(GetOwningPlayer(c))
                    call StopSpellUnit(c)
                    call DestroyGroup(g)
                    call DestroyGroup(g2)
                    set c = null
                    set g = null
                    set g2 = null
                    set u = null
                    set m_InoriR2[i] = m_InoriR2[ MUI_InoriR2]
                    set MUI_InoriR2 = MUI_InoriR2 - 1
                    set i = i - 1 // revisit: the moved instance must not skip this tick
                    if MUI_InoriR2 == -1 then
                        call InoriTick_Off(5)
                    endif
                    call deallocate(this)
                endif
                set i = i + 1
            endloop
        endmethod
        public static method InoriR2_Start takes unit NewC, real NewX, real NewY returns nothing
            local thistype this = thistype.create( )
            set MUI_InoriR2 = MUI_InoriR2 + 1
            set m_InoriR2[ MUI_InoriR2] = this
            set c = NewC
            set x = NewX
            set y = NewY
            set r = 0
            set u = null
            set r2 = 0
            set MouseX[GetPlayerId(GetOwningPlayer(c))] = x
            set MouseY[GetPlayerId(GetOwningPlayer(c))] = y
            call StartSpellUnit(c)
            set g = CreateGroup()
            set g2 = CreateGroup()
            set a = GAngle2(c, x, y) // Angle Between points
            set dmg = GetHeroInt( c , true) * ( InoriR2_DamageIntBase + ( InoriR2_DamageIntStep * ( GetUnitAbilityLevel( c , InoriR2_ID) - 1 ) ) )
            set aoe = InoriR2_DamageAoe
            call SetUnitFacing(c, a * bj_RADTODEG)
            call SetUnitTimeScale(c, 2.25)
            call SetUnitAnimationByIndex(c, 4)
            if GetRandomInt(1, 2) == 1 then
                call MakeSound("war3mapImported\\Hero_Inori_TR")
            else
                call MakeSound("war3mapImported\\Hero_Inori_TR3")
            endif
            set x = GetUnitX(c)
            set y = GetUnitY(c)
            set rmax = 2.22
            if MUI_InoriR2 == 0 then
                call InoriTick_On(5)
            endif
        endmethod
    endstruct

    private struct InoriT_KS
        private static integer array m_InoriT
        private static integer MUI_InoriT = -1
        unit c
        real x
        real y
        real x1
        real y1
        real r2
        real r3
        real r4
        destructable ds
        group g
        unit u
        real dmg
        integer check2
        real aoe
        real r
        effect e
        real rmax
        static method Loop_InoriT takes nothing returns nothing
            local integer this
            local integer i = 0
            local real rr1 = 0
            local real rr2 = 0
            local real rr3 = 0
            local real rr4 = 0
            local real rr5 = 0
            local real rr6 = 0
            loop
                exitwhen i > MUI_InoriT
                set this = m_InoriT[i]
                call WUI_HeroProgress(c, InoriT_ID, "Apocalypse Virus", rmax - r, rmax, true)
                if SpellBoolCaster(c) and r <= rmax and CheckCoordsInRect(gg_rct_Base, GetUnitX(c), GetUnitY(c)) == false then
                    set r = I2R(R2I((r + 0.03) * 1000.0 + 0.5)) / 1000.0
                    if r < InoriT_CastTime then
                        call DebugUnit2(c)
                    endif
                    
                    set x = GetUnitX(c)
                    set y = GetUnitY(c)
                    call BlzSetSpecialEffectPosition(e,x,y,3)
                    set r = RoundReal(r, 3)
                    if r == 0.66 then
                        call MakeSound("war3mapImported\\Hero_Inori_TW2")
                    endif
                    if r == 1.5 or r == 1.98 or r == 2.49 or r == 3 or r == 3.48 or r == 4.02 or r == 4.5 or r == 5.01 or r == 5.52 or r == 6  or r == 6.51 then
                    if aoe < InoriT_DamageMaxAoe then 
                    set aoe = aoe + InoriT_DamageAoeAdd
                    endif
                   // call BJDebugMsg(R2S(aoe))
                    endif
                    if r == 6 then
                        call MakeSound("war3mapImported\\Hero_Inori_T1 3")
                    endif
                    if r4 > 0.45 then
                        set r4 = 0
                        call EUTU2_3(EffectSpawn("war3mapImported\\wos_FSAeff (147).mdl", GetUnitX(c), GetUnitY(c), 0, 1.1, 0.4, 1),1,1,c)
                    else
                        set r4 = r4 + 0.03
                    endif
                    if r == InoriT_CastTime then
                        set check2 = 1
                        call SaveInteger(hs, GetHandleId(c), KEY_SHIELD, 0)
                        call StopSpellUnit2(c)
                    endif
                    if r == 1.5 then
                        call MakeSound("war3mapImported\\Hero_Inori_T1 2")
                    endif
                    if r > 1.5 then
                        if r3 > 0.03 then
                            set r3 = 0
                            set rr1 = GetRandomReal(InoriT_CrystalMinRange, InoriT_CrystalMaxRange)
                            set rr2 = GetRandomReal(0, 359) * bj_DEGTORAD
                            set rr3 = GetRandomReal(0, 359)
                            set rr4 = GetRandomReal(0.7, 1)
                            set rr5 = GetRandomReal(0.5, 0.85)
                            set rr6 = GetRandomReal(40, 100)
                            set x1 = GetUnitX(c) + rr1 * Cos(rr2)
                            set y1 = GetUnitY(c) + rr1 * Sin(rr2)
                            set ds = CreateDestructable(InoriT_Crystal1_ID, x1, y1, rr3, rr4, 0)
                            call SetDestructableAnimation(ds, "birth")
                            call SetDestructableAnimationSpeed(ds, rr5)
                            call MyAnimDest(ds, InoriT_CrystallLifeTime - 1.1)
                            call MyRemoveDest(ds, InoriT_CrystallLifeTime)
                        else
                            set r3 = r3 + 0.03
                        endif
                    endif
                    if r2 > 0.9 and r > 1.5 then
                        set r2 = 0
                        call EUTU2_3(EffectSpawnScale("war3mapImported\\wos_shockwave.mdl", .x, .y, GetRandomReal(0, 359), 1, 1, 100, 0.6, 1, 6),1.5,100,c)
                        call GroupClear(g)
                        call GroupEnumUnitsInRange(g, x, y, aoe, NoDecor_Cond)
                        loop
                            set u = FirstOfGroup(g)
                            exitwhen u == null
                            if IsUnitEnemy(u, GetOwningPlayer(c)) and SpellBool(u) then
                                call DamageSource('A063')
                                call dmgmag(c, u, dmg)
                                if IsUnitType(u, UNIT_TYPE_HERO) then
                                    call BuffUnitInori2(c, u, 1)
                                    if check2 == 1 then
                                        call RootUnit(c, u, InoriT_RootTime)
                                        set ds = CreateDestructable(InoriT_Crystal2_ID, GetUnitX(u), GetUnitY(u), GetRandomReal(0, 359), 2, 0)
                                        call SetDestructableAnimation(ds, "birth")
                                        call SetDestructableAnimationSpeed(ds, 0.8)
                                        call MyAnimDest(ds, InoriT_RootTime - 0.4)
                                        call MyRemoveDest(ds, InoriT_RootTime)
                                    endif
                                    set rr1 = GetRandomReal(150, 350)
                                    set rr2 = GetRandomReal(0, 359) * bj_DEGTORAD
                                    set rr3 = GetRandomReal(0, 359)
                                    set rr4 = GetRandomReal(0.7, 1.)
                                    set rr5 = GetRandomReal(0.5, 0.85)
                                    set rr6 = GetRandomReal(40, 100)
                                    set x1 = GetUnitX(u) + rr1 * Cos(rr2)
                                    set y1 = GetUnitY(u) + rr1 * Sin(rr2)
                                    set ds = CreateDestructable(InoriT_Crystal1_ID, x1, y1, rr3, rr4, 0)
                                    call SetDestructableAnimation(ds, "birth")
                                    call SetDestructableAnimationSpeed(ds, rr5)
                                    call MyAnimDest(ds, InoriT_CrystallLifeTime - 1.1 - r)
                                    call MyRemoveDest(ds, InoriT_CrystallLifeTime - r)
                                endif
                            endif
                            call GroupRemoveUnit(g, u)
                        endloop
                        set u = null
                        set check2 = 0
                    else
                        set r2 = r2 + 0.03
                    endif
                else
                    call ColorEffDummy3(e, 0, 255, 255, 255, 0.45)
                    call SetUnitVertexColor(c, 255, 255, 255, 255)
                    if r < InoriT_CastTime then
                        call SaveInteger(hs, GetHandleId(c), KEY_SHIELD, 0)
                        call StopSpellUnit2(c)
                    endif
                    call DestroyGroup(g)
                    set c = null
                    set g = null
                    set e = null
                    set ds = null
                    set u = null
                    set m_InoriT[i] = m_InoriT[ MUI_InoriT]
                    set MUI_InoriT = MUI_InoriT - 1
                    set i = i - 1 // revisit: the moved instance must not skip this tick
                    if MUI_InoriT == -1 then
                        call InoriTick_Off(6)
                    endif
                    call deallocate(this)
                endif
                set i = i + 1
            endloop
        endmethod
        public static method InoriT_Start takes unit NewC returns nothing
            local thistype this = thistype.create( )
            set MUI_InoriT = MUI_InoriT + 1
            set m_InoriT[ MUI_InoriT] = this
            set c = NewC
            set x = GetUnitX(c)
            set y = GetUnitY(c)
            set r = 0
            set g = CreateGroup()
            set u = null
            set check2 = 0
            set r2 = 0
            call DecorRemoveInori(c,x,y,10000)
            call VisionTimed(GetOwningPlayer(c), x, y, 2500, 11)
            set dmg = GetHeroInt( c , true) * InoriT_DamageIntBase
            set dmg = dmg / 9
            set aoe = InoriT_DamageAoe
            set rmax = 10
            call StartSpellUnit2(c)
            call SaveInteger(hs, GetHandleId(c), KEY_SHIELD, 1)
            call MakeSound("war3mapImported\\Hero_Inori_T1 1")
            call SetUnitAnimationByIndex( c , 8)
            call SetUnitTimeScale(c, 0.75)
            set e = EffectSpawn("war3mapimported\\wos_hakkestart.mdl", x, y, 1, 1, 0.95, 3)
            call AnimDummyEff(e, 0.25, 0)
            if MUI_InoriT == 0 then
                call InoriTick_On(6)
            endif
        endmethod
    endstruct

    private struct InoriT2_KS
        private static integer array m_InoriT2
        private static integer MUI_InoriT2 = -1
        unit c
        real x
        real y
        real x1
        real y1
        real r2
        integer k
        integer k2
        destructable ds
        group g
        unit u
        real dmg
        integer check
        integer check2
        real aoe
        real r
        effect e
        effect e2
        real rmax
        static method Loop_InoriT2 takes nothing returns nothing
            local integer this
            local integer i = 0
            local real rr1 = 0
            local real rr2 = 0
            local real rr3 = 0
            local real rr4 = 0
            local real rr5 = 0
            local real rr6 = 0
            loop
                exitwhen i > MUI_InoriT2
                set this = m_InoriT2[i]
                if SpellBoolCaster(c) and r <= rmax and CheckCoordsInRect(gg_rct_Base, GetUnitX(c), GetUnitY(c)) == false then
                    if check2 == 1 then
                        if r2 > 0.45 then
                            set r2 = 0
                            set rr1 = GetRandomReal(InoriT_CrystalMinRange, InoriT_CrystalMaxRange)
                            set rr2 = GetRandomReal(0, 359) * bj_DEGTORAD
                            set x1 = GetUnitX(c) + rr1 * Cos(rr2)
                            set y1 = GetUnitY(c) + rr1 * Sin(rr2)
                            call DestroyEffect(EffectSpawnScale("war3mapImported\\wos_[sepll]linasun _t2_blast.mdl", .x1, .y1, GetRandomReal(0, 359), 1, 1, 100, 0.6, 1, 2))
                            set k = 0
                            loop
                                exitwhen k == 3
                                set rr1 = GetRandomReal(50, 350)
                                set rr2 = GetRandomReal(0, 359) * bj_DEGTORAD
                                set rr3 = GetRandomReal(0, 359)
                                set rr4 = GetRandomReal(0.7, 1)
                                set rr5 = GetRandomReal(0.25, 0.5)
                                set rr6 = GetRandomReal(40, 100)
                                set ds = CreateDestructable(InoriT_Crystal1_ID, x1 + rr1 * Cos(rr2), y1 + rr1 * Sin(rr2), rr3, rr4, 0)
                                call SetDestructableAnimation(ds, "birth")
                                call SetDestructableAnimationSpeed(ds, rr5)
                                call MyAnimDest(ds, InoriT_CrystallLifeTime - 1.1)
                                call MyRemoveDest(ds, InoriT_CrystallLifeTime)
                                set k = k + 1
                            endloop
                            set k = 0
                            call GroupEnumUnitsInRange(g, x1, y1, aoe, NoDecor_Cond)
                            loop
                                set u = FirstOfGroup(g)
                                exitwhen u == null
                                if IsUnitEnemy(u, GetOwningPlayer(c)) and SpellBool(u) then
                                    //call RootUnit(c, u, InoriT_RootTime)
                                    call DamageSource('A064')
                                    call dmgmag(c, u, dmg)
                                    set ds = CreateDestructable(InoriT_Crystal2_ID, GetUnitX(u), GetUnitY(u), GetRandomReal(0, 359), 2, 0)
                                    call SetDestructableAnimation(ds, "birth")
                                    call SetDestructableAnimationSpeed(ds, 0.8)
                                    call MyAnimDest(ds, InoriT_RootTime - 0.4)
                                    call MyRemoveDest(ds, InoriT_RootTime)
                                endif
                                call GroupRemoveUnit(g, u)
                            endloop
                        else
                            set r2 = r2 + 0.03
                        endif
                    endif
                    if check == 0 then
                        call DebugUnit2(c)
                        set r = I2R(R2I((r + 0.03) * 1000.0 + 0.5)) / 1000.0
                        set r = RoundReal(r, 3)
                       
                        if r == 1.32 then
                            call UnitRemoveAbility(c, InoriEE_ID)
                            call SetPlayerAbilityAvailable(Player(k2), InoriQ3_ID, true)
                            call SetPlayerAbilityAvailable(Player(k2), InoriW3_ID, true)
                            call SetPlayerAbilityAvailable(Player(k2), InoriE2_ID, true)
                            call SetPlayerAbilityAvailable(Player(k2), InoriR2_ID, true)
                            call SetPlayerAbilityAvailable(Player(k2), InoriT3_ID, true)
                            call UnitAddAbility(c, InoriQ3_ID)
                            call UnitAddAbility(c, InoriW3_ID)
                            call UnitAddAbility(c, InoriE2_ID)
                            call UnitAddAbility(c, InoriR2_ID)
                            call UnitAddAbility(c, InoriT3_ID)
                            call SetUnitAbilityLevel(c, InoriQ3_ID, GetUnitAbilityLevel(c, InoriQ_ID))
                            call SetUnitAbilityLevel(c, InoriW3_ID, GetUnitAbilityLevel(c, InoriW_ID))
                            call SetUnitAbilityLevel(c, InoriE2_ID, GetUnitAbilityLevel(c, InoriE_ID))
                            call SetUnitAbilityLevel(c, InoriR2_ID, GetUnitAbilityLevel(c, InoriR_ID))
                            call SetPlayerAbilityAvailable(Player(k2), InoriQ_ID, false)
                            call SetPlayerAbilityAvailable(Player(k2), InoriQ2_ID, false)
                            call SetPlayerAbilityAvailable(Player(k2), InoriW_ID, false)
                            call SetPlayerAbilityAvailable(Player(k2), InoriW2_ID, false)
                            call InoriE_SetBaseHidden(c, true)
                            call SetPlayerAbilityAvailable(Player(k2), InoriR_ID, false)
                            call SetPlayerAbilityAvailable(Player(k2), InoriT2_ID, false)
                                                        call DecorRemove(c, x, y, 800, 50)
                            call VisionTimed(GetOwningPlayer(c), x , y, 1500, 2)
                            call BlzSetUnitSkin(c, Inori2_ID)
                            call InoriAttackArt(c)
                            call FixAura(c)
                            call ScaleEffDummy(e, 0.5, 3, 6)
                            call ScaleEffDummy(e2, 0.5, 1, 2.5)
                            call ColorEffDummy3(e, 0, 255, 255, 255, 0.6)
                            call ColorEffDummy3(e2, 0, 255, 255, 255, 0.35)
                            call ColorDummy4(c, 0, 255, 255, 255, 1.2)
                            call DestroyEffect(EffectSpawn3("war3mapImported\\wos_mei-qqsfx-5.mdl", GetUnitX(c), GetUnitY(c), 1, 0.85, 4, 1, -90))
                            call SetUnitAnimationByIndex(c, 7)
                            call SetUnitTimeScale(c, 0.9)
                        endif
                        if r == 1.44 then
                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_FSAeff (147).mdl", GetUnitX(c), GetUnitY(c), 0, 0.4, 0.6, 1))
                        endif
                        if r == 1.86 then
                            set check2 = 1
                            set e = AddSpecialEffectTarget("war3mapImported\\wos_file00002900.mdl", c, "origin")
                            call SetUnitAnimationByIndex(c, 9)
                        endif
                        if r == 2.43 or r == 4.35 then
                            call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_FSAeff (203).mdl", c, "origin"))
                            call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_FSAeff (200).mdl", c, "origin"))
                        endif
                        if r == InoriT_CastTime then
                            set r = 0
                            set check = 1
                            call SaveInteger(hs, GetHandleId(c), KEY_SHIELD, 0)
                            call StopSpellUnit2(c)
                        endif
                    elseif check == 1 then
                        if IsUnitPaused(c) == false then
                            set r = I2R(R2I((r + 0.03) * 1000.0 + 0.5)) / 1000.0
                        endif
                        if LoadInteger(hs, GetHandleId(c), SH_CANCEL_T) == 1 then
                            set r = 99999
                        endif
                        set r = RoundReal(r, 3)
                        if rmax - r >= 0 then
                            call WUI_HeroProgress(c, InoriT2_ID, "Mana Ascension", rmax - r, rmax, true)
                        endif
                        set x = GetUnitX(c)
                        set y = GetUnitY(c)
                    endif
                else
                    call DestroyEffect(EffectSpawn3("war3mapImported\\wos_mei-qqsfx-5.mdl", GetUnitX(c), GetUnitY(c), 1, 1.25, 3, 50, -90))
                    call BlzSetUnitSkin(c, Inori_ID)
                    call FixAura(c)
                    call UnitRemoveAbility(c,InoriEE_ID)
                    call SetPlayerAbilityAvailable(GetOwningPlayer(c), InoriE_ID, true)
                                call InoriE_SetBaseHidden(c, false)
                    call BlzEndUnitAbilityCooldown(c, InoriE_ID)
                    call SaveInteger(hs, GetHandleId(c), SH_CANCEL_T, 0)
                    call BlzSetAbilityIcon(Inori_ID, "ReplaceableTextures\\CommandButtons\\BTNHero_Inori_Icon.blp")
                    call SetPlayerAbilityAvailable(Player(k2), InoriQ_ID, true)
                    call SetPlayerAbilityAvailable(Player(k2), InoriW_ID, true)
                    call SetPlayerAbilityAvailable(Player(k2), InoriE_ID, true)
                    call SetPlayerAbilityAvailable(Player(k2), InoriR_ID, true)
                    call SetPlayerAbilityAvailable(Player(k2), InoriT2_ID, true)
                    call SetPlayerAbilityAvailable(Player(k2), InoriQ3_ID, false)
                    call SetPlayerAbilityAvailable(Player(k2), InoriW3_ID, false)
                    call SetPlayerAbilityAvailable(Player(k2), InoriE2_ID, false)
                    call SetPlayerAbilityAvailable(Player(k2), InoriR2_ID, false)
                    call SetPlayerAbilityAvailable(Player(k2), InoriT3_ID, false)
                                        call SetUnitVertexColor(c, 255, 255, 255, 255)
                    call ColorDummy4(c, 0, 255, 255, 255, 0.3)
                    call SaveInteger(hs, GetHandleId(c), SH_PAS_CD, 0)
                    call SaveInteger(hs, GetHandleId(c), SH_MODE_T, 0)
                    call InoriE_UpdateAura(c)
                    call UnitRemoveAbility(c, InoriT2_Aura_ID)
                    call InoriAttackArt(c)
                    call EUTU2_3(e, 0.3, 0, c)
                    if check == 0 then
                        call SaveInteger(hs, GetHandleId(c), KEY_SHIELD, 0)
                        call StopSpellUnit2(c)
                        call DestroyEffect(e2)
                    endif
                        call WUI_HeroProgress(c, InoriT2_ID, "Mana Ascension", 0.00, 0.00, true)
                    call DestroyGroup(g)
                    set c = null
                    set e = null
                    set e2 = null
                    set g = null
                    set u = null
                    set m_InoriT2[i] = m_InoriT2[ MUI_InoriT2]
                    set MUI_InoriT2 = MUI_InoriT2 - 1
                    set i = i - 1 // revisit: the moved instance must not skip this tick
                    if MUI_InoriT2 == -1 then
                        call InoriTick_Off(7)
                    endif
                    call deallocate(this)
                endif
                set i = i + 1
            endloop
        endmethod
        public static method IsActive takes unit u returns boolean
            local integer i = 0
            loop
                exitwhen i > MUI_InoriT2
                if thistype(m_InoriT2[i]).c == u then
                    return true
                endif
                set i = i + 1
            endloop
            return false
        endmethod
        public static method InoriT2_Start takes unit NewC returns nothing
            local thistype this = thistype.create( )
            set MUI_InoriT2 = MUI_InoriT2 + 1
            set m_InoriT2[ MUI_InoriT2] = this
            set c = NewC
            set x = GetUnitX(c)
            set y = GetUnitY(c)
            call StartSpellUnit2(c)
            call SaveInteger(hs, GetHandleId(c), KEY_SHIELD, 1)
            set check = 0
            set r = 0
            set aoe = InoriT2_DamageAoeBeam
            set k2 = GetPlayerId(GetOwningPlayer(c))
            set r2 = 10
            set check2 = 0
            set rmax = InoriT2_Duration
            // T3 (A06E) is also Eternity in T form and sets the cancel flag there; clear any stale flag
            call SaveInteger(hs, GetHandleId(c), SH_CANCEL_T, 0)
            set dmg = InoriT2_DamageIntBase * GetHeroInt(c, true)
            set g = CreateGroup()
            call VisionTimed(GetOwningPlayer(c), x, y, 2400, 9)
            set u = null
            call MakeSound("war3mapimported\\Hero_Inori_T2 1")
            set e = EffectSpawnScale("war3mapImported\\wos_pinkfloor1.mdl", x, y, 1, 1, 1.5, 1, 0.8, 1.5, 2.75)
            call BlzSetSpecialEffectAlpha(e, 0)
            call ColorEffDummy4(e, 0., 255, 255, 255, 0.5)
            set e2 = EffectSpawnScale("war3mapImported\\wos_GameBABY_qilongzhu_004.mdl", x, y, 0, 1.1, 1, 1, 0.8, 1, 1.65)
            call BlzPlaySpecialEffect(e2, ANIM_TYPE_BIRTH)
            call SaveInteger(hs, GetHandleId(c), SH_MODE_T, 1)
            call InoriE_UpdateAura(c)
            call UnitAddAbility(c, InoriT2_Aura_ID)
            call BlzUnitHideAbility(c, InoriT2_Aura_ID, true)
            call InoriAttackArt(c)
            call SetUnitAnimationByIndex(c, 8)
            call BlzSetAbilityIcon(Inori_ID, "ReplaceableTextures\\CommandButtons\\BTNHero_Inori_T2.blp")
            call ColorDummy32(c, 0.3, 255, 255, 255, 1.02)
            if MUI_InoriT2 == 0 then
                call InoriTick_On(7)
            endif
        endmethod
    endstruct

    private struct InoriF_KS
        private static integer array m_InoriF
        private static integer MUI_InoriF = -1
        unit c
        real r
        effect e
        real rmax
        static method Loop_InoriF takes nothing returns nothing
            local integer this
            local integer i = 0
            loop
                exitwhen i > MUI_InoriF
                set this = m_InoriF[i]
                call WUI_HeroProgress(c, InoriF_ID, "Void Sprint", rmax - r, rmax, true)
                if SpellBoolCaster(c) and r <= rmax and CheckCoordsInRect(gg_rct_Base, GetUnitX(c), GetUnitY(c)) == false then
                    set r = r + 0.1
                    set r = RoundReal(r, 3)
                else
                    call DestroyEffect(e)
                    call AddSpellLevel(c, 'A01C', 5, false)
                    call BlzSetAbilityIcon(InoriQ_ID, "ReplaceableTextures\\CommandButtons\\BTNHero_Inori_Q.blp")
                    call SaveInteger(hs, GetHandleId(c), SH_MODE_F, 0)
                    set c = null
                    set e = null
                    set m_InoriF[i] = m_InoriF[ MUI_InoriF]
                    set MUI_InoriF = MUI_InoriF - 1
                    set i = i - 1 // revisit: the moved instance must not skip this tick
                    if MUI_InoriF == -1 then
                        call InoriTick10_Off(1)
                    endif
                    call deallocate(this)
                endif
                set i = i + 1
            endloop
        endmethod
        public static method InoriF_Start takes unit NewC returns nothing
            local thistype this = thistype.create( )
            set MUI_InoriF = MUI_InoriF + 1
            set m_InoriF[ MUI_InoriF] = this
            set c = NewC
            set r = 0
            set rmax = 6
            call AddSpellLevel(c, 'A01C', 5, true)
            call MakeSound("war3mapimported\\Hero_Inori_F1")
            call ReduceCooldown(c, InoriQ_ID, 4)
            set e = AddSpecialEffectTarget("war3mapImported\\wos_Effect AZ_Lina_F.mdl", c, "origin")
            call SaveInteger(hs, GetHandleId(c), SH_MODE_F, 1)
            if true then //LoadInteger(hs, GetHandleId(c), StringHash("Inori E Active")) == 1 or LoadInteger(hs, GetHandleId(c), StringHash("mode t")) == 1 then
                call BlinkEff(c)
                call MUE(c, InoriF_PushRange, 0.3, GetUnitFacing(c) * bj_DEGTORAD)
            endif
            call BlzSetAbilityIcon(InoriQ_ID, "ReplaceableTextures\\CommandButtons\\BTNHero_Inori_Q2.blp")
            if MUI_InoriF == 0 then
                call InoriTick10_On(1)
            endif
        endmethod
    endstruct

    
    //----------------------------Inori-----------------------------------------------
     /* Animations index:
    Base:
    0 - stand
    1 - move
    2 - stand ready
    3 - atk
    4 - hand to floor
    5 - fast fire
    6 - hand forward
    7 - song
    8 - death ( kolenki)
    9 - dance
        
     */ 
    
    function InoriQ_Start takes unit c, real x, real y returns nothing
        if GetHeroLevel(c)>=35 then
    call SaveInteger(hs,GetHandleId(c),SH_INORI_R_CLEAR,1)
        endif
        call InoriQ_KS.InoriQ_Start( c, x, y )
    endfunction
    function InoriQ2_Start takes unit c, real x, real y returns nothing
        if GetHeroLevel(c)>=35 then
    call SaveInteger(hs,GetHandleId(c),SH_INORI_R_CLEAR,1)
        endif
        set InoriCastSource = InoriQ2_ID
        call InoriQ_KS.InoriQ_Start( c, x, y )
    endfunction
    function InoriQ3_Start takes unit c, real x, real y returns nothing
        call InoriQ2_KS.InoriQ2_Start( c, x, y )
    endfunction
    function InoriW_Start takes unit c, unit td returns nothing
        call InoriW_KS.InoriW_Start( c, td )
        if GetHeroLevel(c)>=35 then
    call SaveInteger(hs,GetHandleId(c),SH_INORI_R_CLEAR,1)
        endif
    endfunction
    function InoriW2_Start takes unit c, unit td returns nothing
        set InoriCastSource = InoriW2_ID
        call InoriW_KS.InoriW_Start( c, td )
        if GetHeroLevel(c)>=35 then
    call SaveInteger(hs,GetHandleId(c),SH_INORI_R_CLEAR,1)
        endif
    endfunction
    function InoriW3_Start takes unit c, real x, real y returns nothing
        call InoriW2_KS.InoriW2_Start( c, x, y )
    endfunction
    function InoriEPas_Start takes unit damagedUnit returns nothing
    local integer i = 0
    local integer stacks
    local integer hid
    local unit inori
    local player damagedOwner
    local real dx
    local real dy
    local real x
    local real y
    local real rangeSquared = InoriE_AoeSearch * InoriE_AoeSearch

    if damagedUnit == null then
        return
    endif

    set x = GetUnitX(damagedUnit)
    set y = GetUnitY(damagedUnit)
    set damagedOwner = GetOwningPlayer(damagedUnit)

    loop
        exitwhen i >= bj_MAX_PLAYERS
        set inori = Hero[i]

        if inori != null /*
        */ and GetUnitTypeId(inori) == Inori_ID /*
        */ and not IsUnitIllusion(inori) /*
        */ and GetHeroLevel(inori) >= 6 /*
        */ and GetUnitAbilityLevel(inori, InoriE_ID) > 0 /*
        */ and LoadInteger(hs, GetHandleId(inori), SH_MODE_T) == 0 /*
        */ and IsUnitAlly(inori, damagedOwner) then
            set dx = GetUnitX(inori) - x
            set dy = GetUnitY(inori) - y

            if dx * dx + dy * dy <= rangeSquared then
                set hid = GetHandleId(inori)

                if LoadInteger(hs, hid, SH_PAS_CD) == 0 then
                    set stacks = LoadInteger(hs, hid, SH_INORI_E)

                    if stacks < 4 then
                        call SaveInteger(hs, hid, SH_INORI_E, stacks + 1)
                        // removed: wos_A_194-9F68D.mdl is not imported
                    endif
                endif
            endif
        endif

        set i = i + 1
    endloop

    set inori = null
    set damagedOwner = null
endfunction
    function InoriE_Start takes unit c returns nothing
        call InoriE_KS.InoriE_Start( c )
        if GetHeroLevel(c)>=35 then
    call SaveInteger(hs,GetHandleId(c),SH_INORI_R_CLEAR,1)
        endif
    endfunction
    function InoriR_Start takes unit c, real x, real y returns nothing
   if GetHeroLevel(c)>=35 then
    call SaveInteger(hs,GetHandleId(c),SH_INORI_R_CLEAR,1)
        endif
   call InoriR_KS.InoriR_Start( c, x, y )
    endfunction
    function InoriER_Start takes unit c, real x, real y returns nothing
        call InoriR_KS.InoriR_Start( c, x, y )
    if GetHeroLevel(c)>=35 then
    call SaveInteger(hs,GetHandleId(c),SH_INORI_R_CLEAR,1)
        endif
    endfunction
    function InoriR2_Start takes unit c, real x, real y returns nothing
        call InoriR2_KS.InoriR2_Start( c, x, y )
        
    endfunction
    function OnClickInori takes nothing returns nothing
        local framehandle clicked = BlzGetTriggerFrame()
        local integer k = 0
        local player p = GetTriggerPlayer()
        local integer k2 = GetPlayerId(p)
        if clicked == inori_frame_pas5[k2] then
            call SaveInteger(hs, GetHandleId(Hero[k2]), SH_CURRENT_T, InoriT_ID)
            if GetLocalPlayer() == p then
                call BlzFrameSetTexture(inori_frame_pas9[k2], "UI\\WOS\\pick-confirm.blp", 0, true)
            endif
            call BlzFrameSetEnable(inori_frame_pas10[k2], true)
            // Checkpoint 25: a click on the weapon confirms it right away.
            set clicked = inori_frame_pas10[k2]
        endif
        if clicked == inori_frame_pas7[k2] then
            call SaveInteger(hs, GetHandleId(Hero[k2]), SH_CURRENT_T, InoriT2_ID)
            if GetLocalPlayer() == p then
                call BlzFrameSetTexture(inori_frame_pas9[k2], "UI\\WOS\\pick-confirm.blp", 0, true)
            endif
            call BlzFrameSetEnable(inori_frame_pas10[k2], true)
            // Checkpoint 25: a click on the weapon confirms it right away.
            set clicked = inori_frame_pas10[k2]
        endif
        if clicked == inori_frame_pas10[k2] then
            set k = LoadInteger(hs, GetHandleId(Hero[k2]), SH_CURRENT_T)
            if k == InoriT_ID then
                call SetPlayerAbilityAvailable(Player(k2), k, true)
                call SetPlayerAbilityAvailable(Player(k2), InoriT2_ID, false)
            else
                call SetPlayerAbilityAvailable(Player(k2), k, true)
                call SetPlayerAbilityAvailable(Player(k2), InoriT_ID, false)
            endif
            call InoriE_UpdateAura(Hero[k2])
            if GetLocalPlayer() == p then
                call BlzFrameSetVisible(inori_frame_pas1[k2], false)
            endif
        endif
        if clicked == inori_frame_pas12[k2] then
            if GetLocalPlayer() == p then
                call BlzFrameSetVisible(inori_frame_pas1[k2], false)
            endif
        endif
        set p = null
        set clicked = null
        call WUI_ReleaseClickFocus()
    endfunction
    function InoriG_Start takes unit c returns nothing
        local real x = 0
        local real y = 0
        local integer id1 = InoriT_ID
        local integer id2 = InoriT2_ID
        local integer k2 = GetPlayerId(GetOwningPlayer(c))
        if GetUnitAbilityLevel(c, InoriT2_ID) == 0 then
            call UnitAddAbility(c, InoriT2_ID)
            call UnitAddAbility(c, InoriT_ID)
            call SetPlayerAbilityAvailable(Player(k2), InoriT2_ID, false)
            call SaveInteger(hs, GetHandleId(c), SH_CURRENT_T, 0)
        endif
        if inori_frame_pas1[k2] == null then
            if InoriFrameDebug == 0 then
                set InoriFrameDebug = InoriFrameDebug + 10
                call TriggerAddAction(InoriFrameTrig1, function OnClickInori)
            endif
            set inori_frame_pas1[k2] = WUI_Window("WOSInoriWeapons", main_frame, 0, 0)
            call BlzFrameSetAbsPoint(inori_frame_pas1[k2], FRAMEPOINT_CENTER, 0.4, 0.35)
            call BlzFrameSetSize(inori_frame_pas1[k2], 0.5, 0.35)
            call BlzFrameSetVisible(inori_frame_pas1[k2], false)
            if GetLocalPlayer() == GetOwningPlayer(c) then
                call BlzFrameSetVisible(inori_frame_pas1[k2], true)
            endif
            set inori_frame_pas2[k2] = BlzCreateFrameByType("BACKDROP", "Port", inori_frame_pas1[k2], "", 0)
            call BlzFrameSetPoint(inori_frame_pas2[k2], FRAMEPOINT_CENTER, inori_frame_pas1[k2], FRAMEPOINT_BOTTOMLEFT, 0.135, 0.215)
            call BlzFrameSetSize(inori_frame_pas2[k2], 0.19, 0.19)
            call BlzFrameSetTexture(inori_frame_pas2[k2], WUI_PANEL_TEXTURE, 0, true)
            set inori_frame_pas3[k2] = BlzCreateFrameByType("BACKDROP", "Port", inori_frame_pas1[k2], "", 0)
            call BlzFrameSetPoint(inori_frame_pas3[k2], FRAMEPOINT_CENTER, inori_frame_pas1[k2], FRAMEPOINT_BOTTOMLEFT, 0.365, 0.215)
            call BlzFrameSetSize(inori_frame_pas3[k2], 0.19, 0.19)
            call BlzFrameSetTexture(inori_frame_pas3[k2], WUI_PANEL_TEXTURE, 0, true)
            set x = 0.135
            set y = 0.07
            set inori_frame_pas4[k2] = BlzCreateFrameByType("BACKDROP", "SS", inori_frame_pas1[k2], "", 0)
            call BlzFrameSetPoint(inori_frame_pas4[k2], FRAMEPOINT_CENTER, inori_frame_pas1[k2], FRAMEPOINT_BOTTOMLEFT, x, y)
            call BlzFrameSetSize(inori_frame_pas4[k2], 0.04, 0.04)
            call BlzFrameSetTexture(inori_frame_pas4[k2], "ReplaceableTextures\\CommandButtons\\BTNHero_Inori_T", 0, false)
            set inori_frame_pas5[k2] = BlzCreateFrameByType("BUTTON", "MyIconButton", inori_frame_pas1[k2], "ScoreScreenTabButtonTemplate", 0)
            call BlzFrameSetPoint(inori_frame_pas5[k2], FRAMEPOINT_CENTER, inori_frame_pas1[k2], FRAMEPOINT_BOTTOMLEFT, x, y)
            call BlzFrameSetSize(inori_frame_pas5[k2], 0.04, 0.04)
            set x = 0.365
            set y = 0.07
            set inori_frame_pas6[k2] = BlzCreateFrameByType("BACKDROP", "SS", inori_frame_pas1[k2], "", 0)
            call BlzFrameSetPoint(inori_frame_pas6[k2], FRAMEPOINT_CENTER, inori_frame_pas1[k2], FRAMEPOINT_BOTTOMLEFT, x, y)
            call BlzFrameSetSize(inori_frame_pas6[k2], 0.04, 0.04)
            call BlzFrameSetTexture(inori_frame_pas6[k2], "ReplaceableTextures\\CommandButtons\\BTNHero_Inori_T2", 0, false)
            set inori_frame_pas7[k2] = BlzCreateFrameByType("BUTTON", "MyIconButton", inori_frame_pas1[k2], "ScoreScreenTabButtonTemplate", 0)
            call BlzFrameSetPoint(inori_frame_pas7[k2], FRAMEPOINT_CENTER, inori_frame_pas1[k2], FRAMEPOINT_BOTTOMLEFT, x, y)
            call BlzFrameSetSize(inori_frame_pas7[k2], 0.04, 0.04)
            set inori_frame_pas8[k2] = BlzCreateFrameByType("SPRITE", "justAName", inori_frame_pas1[k2], "WarCraftIIILogo", 0)
            call BlzFrameSetPoint(inori_frame_pas8[k2], FRAMEPOINT_BOTTOMLEFT, inori_frame_pas1[k2], FRAMEPOINT_CENTER, 0.11, -0.1)
            call BlzFrameSetSize(inori_frame_pas8[k2], 1, 1)
            call BlzFrameSetScale(inori_frame_pas8[k2], 0.70)
            call BlzFrameSetModel(inori_frame_pas8[k2], "Pick\\selecter5.mdx", 0)
            call BlzFrameSetVisible(inori_frame_pas8[k2], false)
            set x = 0.25
            set y = 0.07
            set inori_frame_pas9[k2] = BlzCreateFrameByType("BACKDROP", "SS", inori_frame_pas1[k2], "", 0)
            call BlzFrameSetPoint(inori_frame_pas9[k2], FRAMEPOINT_CENTER, inori_frame_pas1[k2], FRAMEPOINT_BOTTOMLEFT, x + 0.0025, y)
            call BlzFrameSetSize(inori_frame_pas9[k2], 0.045, 0.045)
            call BlzFrameSetTexture(inori_frame_pas9[k2], "UI\\WOS\\pick-confirm-off.blp", 0, true)
            set inori_frame_pas10[k2] = BlzCreateFrameByType("BUTTON", "MyIconButton", inori_frame_pas1[k2], "ScoreScreenTabButtonTemplate", 0)
            call BlzFrameSetPoint(inori_frame_pas10[k2], FRAMEPOINT_CENTER, inori_frame_pas1[k2], FRAMEPOINT_BOTTOMLEFT, x, y)
            call BlzFrameSetSize(inori_frame_pas10[k2], 0.04, 0.04)
            set x = 0.47
            set y = 0.32
            set inori_frame_pas11[k2] = BlzCreateFrameByType("BACKDROP", "SS", inori_frame_pas1[k2], "", 0)
            call BlzFrameSetPoint(inori_frame_pas11[k2], FRAMEPOINT_CENTER, inori_frame_pas1[k2], FRAMEPOINT_BOTTOMLEFT, x, y)
            call BlzFrameSetSize(inori_frame_pas11[k2], 0.02, 0.02)
            call BlzFrameSetTexture(inori_frame_pas11[k2], "WOS\\DiscordIcon2", 0, true)
            set inori_frame_pas12[k2] = BlzCreateFrameByType("BUTTON", "MyIconButton", inori_frame_pas1[k2], "ScoreScreenTabButtonTemplate", 0)
            call BlzFrameSetPoint(inori_frame_pas12[k2], FRAMEPOINT_CENTER, inori_frame_pas1[k2], FRAMEPOINT_BOTTOMLEFT, x, y)
            call BlzFrameSetSize(inori_frame_pas12[k2], 0.02, 0.02)
            set x = 0.135
            set y = 0.2
            set inori_frame_pas13[k2] = BlzCreateFrameByType("TEXT", "WOSInoriWeaponText", inori_frame_pas1[k2], "", 0)
            call BlzFrameSetPoint(inori_frame_pas13[k2], FRAMEPOINT_CENTER, inori_frame_pas1[k2], FRAMEPOINT_BOTTOMLEFT, x, y)
            call BlzFrameSetSize(inori_frame_pas13[k2], 0.175, 0.19)
            call BlzFrameSetScale(inori_frame_pas13[k2], 1)
            call BlzFrameSetText(inori_frame_pas13[k2], BlzGetAbilityStringLevelField(BlzGetUnitAbility(c, id1), ABILITY_SLF_TOOLTIP_NORMAL, 0) + "|n|n" + BlzGetAbilityStringLevelField(BlzGetUnitAbility(c, id1), ABILITY_SLF_TOOLTIP_NORMAL_EXTENDED, 0) )
            set x = 0.365
            set y = 0.2
            set inori_frame_pas14[k2] = BlzCreateFrameByType("TEXT", "WOSInoriWeaponText", inori_frame_pas1[k2], "", 1)
            call BlzFrameSetPoint(inori_frame_pas14[k2], FRAMEPOINT_CENTER, inori_frame_pas1[k2], FRAMEPOINT_BOTTOMLEFT, x, y)
            call BlzFrameSetSize(inori_frame_pas14[k2], 0.175, 0.19)
            call BlzFrameSetScale(inori_frame_pas14[k2], 1)
            call BlzFrameSetText(inori_frame_pas14[k2], BlzGetAbilityStringLevelField(BlzGetUnitAbility(c, id2), ABILITY_SLF_TOOLTIP_NORMAL, 0) + "|n|n" + BlzGetAbilityStringLevelField(BlzGetUnitAbility(c, id2), ABILITY_SLF_TOOLTIP_NORMAL_EXTENDED, 0) )
            // Checkpoint 25: compact window; each weapon = description + icon.
            // Hover enlarges the icon (engine tooltip), a click picks it; no
            // confirm button, no selection model; styled close X.
            call WUI_Place(inori_frame_pas1[k2], 0.400, 0.345, 0.300, 0.214)
            call WUI_Place(inori_frame_pas2[k2], 0.327, 0.364, 0.138, 0.150)
            call WUI_Place(inori_frame_pas3[k2], 0.473, 0.364, 0.138, 0.150)
            call WUI_Place(inori_frame_pas4[k2], 0.327, 0.265, 0.030, 0.030)
            call WUI_Place(inori_frame_pas5[k2], 0.327, 0.265, 0.030, 0.030)
            call WUI_Place(inori_frame_pas6[k2], 0.473, 0.265, 0.030, 0.030)
            call WUI_Place(inori_frame_pas7[k2], 0.473, 0.265, 0.030, 0.030)
            call WUI_Place(inori_frame_pas9[k2], -0.50, -0.50, 0.032, 0.032)
            call WUI_Place(inori_frame_pas10[k2], -0.50, -0.50, 0.032, 0.032)
            call BlzFrameSetVisible(inori_frame_pas9[k2], false)
            call BlzFrameSetVisible(inori_frame_pas10[k2], false)
            call WUI_Place(inori_frame_pas11[k2], 0.537, 0.439, 0.016, 0.016)
            call WUI_Place(inori_frame_pas12[k2], 0.537, 0.439, 0.016, 0.016)
            call BlzFrameSetTexture(inori_frame_pas11[k2], WUI_FILL_NORMAL, 0, true)
            set inori_frame_pas8[k2] = BlzCreateFrameByType("BACKDROP", "WOSInoriCloseGlyph", inori_frame_pas11[k2], "", 0)
            call BlzFrameSetPoint(inori_frame_pas8[k2], FRAMEPOINT_TOPLEFT, inori_frame_pas11[k2], FRAMEPOINT_TOPLEFT, 0.003, -0.003)
            call BlzFrameSetPoint(inori_frame_pas8[k2], FRAMEPOINT_BOTTOMRIGHT, inori_frame_pas11[k2], FRAMEPOINT_BOTTOMRIGHT, -0.003, 0.003)
            call BlzFrameSetTexture(inori_frame_pas8[k2], "UI\\WOS\\glyph-close.blp", 0, true)
            call BlzFrameSetEnable(inori_frame_pas8[k2], false)
            set inori_frame_pas8[k2] = WUI_GoldFrame("WOSInoriCloseEdge", inori_frame_pas11[k2], 0.0024, 0.0000)
            set inori_frame_pas8[k2] = WUI_IconFrame(inori_frame_pas4[k2], WUI_ICON_FRAME)
            set inori_frame_pas8[k2] = WUI_IconFrame(inori_frame_pas6[k2], WUI_ICON_FRAME)
            set inori_frame_pas8[k2] = BlzCreateFrameByType("BACKDROP", "WOSInoriZoom", inori_frame_pas1[k2], "", 0)
            call BlzFrameSetPoint(inori_frame_pas8[k2], FRAMEPOINT_CENTER, inori_frame_pas5[k2], FRAMEPOINT_CENTER, 0.0, 0.0)
            call BlzFrameSetSize(inori_frame_pas8[k2], 0.038, 0.038)
            call BlzFrameSetTexture(inori_frame_pas8[k2], "ReplaceableTextures\\CommandButtons\\BTNHero_Inori_T", 0, false)
            call BlzFrameSetLevel(inori_frame_pas8[k2], 12)
            call BlzFrameSetTooltip(inori_frame_pas5[k2], inori_frame_pas8[k2])
            call BlzFrameSetVisible(inori_frame_pas8[k2], false)
            set inori_frame_pas8[k2] = BlzCreateFrameByType("BACKDROP", "WOSInoriZoom", inori_frame_pas1[k2], "", 1)
            call BlzFrameSetPoint(inori_frame_pas8[k2], FRAMEPOINT_CENTER, inori_frame_pas7[k2], FRAMEPOINT_CENTER, 0.0, 0.0)
            call BlzFrameSetSize(inori_frame_pas8[k2], 0.038, 0.038)
            call BlzFrameSetTexture(inori_frame_pas8[k2], "ReplaceableTextures\\CommandButtons\\BTNHero_Inori_T2", 0, false)
            call BlzFrameSetLevel(inori_frame_pas8[k2], 12)
            call BlzFrameSetTooltip(inori_frame_pas7[k2], inori_frame_pas8[k2])
            call BlzFrameSetVisible(inori_frame_pas8[k2], false)
            call BlzFrameClearAllPoints(inori_frame_pas13[k2])
            call BlzFrameClearAllPoints(inori_frame_pas14[k2])
            call BlzFrameSetScale(inori_frame_pas13[k2], 0.66)
            call BlzFrameSetScale(inori_frame_pas14[k2], 0.66)
            call BlzFrameSetAbsPoint(inori_frame_pas13[k2], FRAMEPOINT_CENTER, 0.327, 0.364)
            call BlzFrameSetAbsPoint(inori_frame_pas14[k2], FRAMEPOINT_CENTER, 0.473, 0.364)
            call BlzFrameSetSize(inori_frame_pas13[k2], 0.126 / 0.66, 0.140 / 0.66)
            call BlzFrameSetSize(inori_frame_pas14[k2], 0.126 / 0.66, 0.140 / 0.66)
            call BlzFrameSetTextAlignment(inori_frame_pas13[k2], TEXT_JUSTIFY_TOP, TEXT_JUSTIFY_CENTER)
            call BlzFrameSetTextAlignment(inori_frame_pas14[k2], TEXT_JUSTIFY_TOP, TEXT_JUSTIFY_CENTER)
            call BlzFrameSetEnable(inori_frame_pas13[k2], false)
            call BlzFrameSetEnable(inori_frame_pas14[k2], false)
    
            call BlzTriggerRegisterFrameEvent(InoriFrameTrig1, inori_frame_pas5[k2], FRAMEEVENT_CONTROL_CLICK)
            call BlzTriggerRegisterFrameEvent(InoriFrameTrig1, inori_frame_pas7[k2], FRAMEEVENT_CONTROL_CLICK)
            call BlzTriggerRegisterFrameEvent(InoriFrameTrig1, inori_frame_pas10[k2], FRAMEEVENT_CONTROL_CLICK)
            call BlzTriggerRegisterFrameEvent(InoriFrameTrig1, inori_frame_pas12[k2], FRAMEEVENT_CONTROL_CLICK)
            call BlzFrameSetVisible(inori_frame_pas8[k2], false)
            call BlzFrameSetEnable(inori_frame_pas10[k2], false)
        else
            call BlzFrameSetVisible(inori_frame_pas8[k2], false)
            call BlzFrameSetEnable(inori_frame_pas10[k2], false)
            call BlzFrameSetTexture(inori_frame_pas9[k2], "UI\\WOS\\pick-confirm-off.blp", 0, true)
            if GetLocalPlayer() == GetOwningPlayer(c) then
                call BlzFrameSetVisible(inori_frame_pas1[k2], true)
            endif
        endif
    endfunction
    function InoriF_Start takes unit c returns nothing
        call InoriF_KS.InoriF_Start( c )        
        if GetHeroLevel(c)>=35 then
    call SaveInteger(hs,GetHandleId(c),SH_INORI_R_CLEAR,1)
        endif
    endfunction
    function InoriEE_Start takes unit c returns nothing
        call SaveInteger(hs, GetHandleId(c), SH_E_ACTIVATED, 1)
    endfunction
    function InoriT1_Start takes unit c returns nothing
        call InoriE_UpdateAura(c)
        call InoriT_KS.InoriT_Start( c )
        if GetHeroLevel(c)>=35 then
    call SaveInteger(hs,GetHandleId(c),SH_INORI_R_CLEAR,1)
        endif
    endfunction
    function InoriT2_Start takes unit c returns nothing
      if GetHeroLevel(c)>=35 then
    call SaveInteger(hs,GetHandleId(c),SH_INORI_R_CLEAR,1)
        endif
       call InoriT2_KS.InoriT2_Start( c )
    endfunction
    function InoriT3_Start takes unit c returns nothing
        if InoriT2_KS.IsActive(c) then // cancel only an active T2 form (Eternity cast must not leave the flag)
            call SaveInteger(hs, GetHandleId(c), SH_CANCEL_T, 1)
        endif
    endfunction

    // Scripted crystal shots (visual only; the hidden native missile deals the damage).
    private struct InoriShot_KS extends array
        static unit array src
        static unit array dst
        static effect array fx
        static real array wait
        static real array px
        static real array py
        static integer count = 0

        static method Remove takes integer i returns nothing
            if fx[i] != null then
                call DestroyEffect(fx[i])
            endif
            set count = count - 1
            set src[i] = src[count]
            set dst[i] = dst[count]
            set fx[i] = fx[count]
            set wait[i] = wait[count]
            set px[i] = px[count]
            set py[i] = py[count]
            set src[count] = null
            set dst[count] = null
            set fx[count] = null
        endmethod

        static method Loop takes nothing returns nothing
            local integer i = 0
            local real a
            local real dx
            local real dy
            local real step = InoriAtk_Speed * 0.03
            loop
                exitwhen i >= count
                if dst[i] == null or GetUnitTypeId(dst[i]) == 0 or IsUnitType(dst[i], UNIT_TYPE_DEAD) or src[i] == null then
                    call Remove(i)
                elseif fx[i] == null then
                    set wait[i] = wait[i] - 0.03
                    if wait[i] <= 0.0 then
                        set a = Atan2(GetUnitY(dst[i]) - GetUnitY(src[i]), GetUnitX(dst[i]) - GetUnitX(src[i]))
                        set px[i] = GetUnitX(src[i]) + 40.0 * Cos(a)
                        set py[i] = GetUnitY(src[i]) + 40.0 * Sin(a)
                        // The crystals of the model grow along -Z: pitch -90 lays them along the yaw.
                        set fx[i] = EffectSpawn3(InoriAtk_Crystal, px[i], py[i], a * bj_RADTODEG, 1.5, InoriAtk_CrystalScale, 50, -90)
                    endif
                    set i = i + 1
                else
                    set dx = GetUnitX(dst[i]) - px[i]
                    set dy = GetUnitY(dst[i]) - py[i]
                    if dx * dx + dy * dy <= step * step then
                        call Remove(i)
                    else
                        set a = Atan2(dy, dx)
                        set px[i] = px[i] + step * Cos(a)
                        set py[i] = py[i] + step * Sin(a)
                        call BlzSetSpecialEffectX(fx[i], px[i])
                        call BlzSetSpecialEffectY(fx[i], py[i])
                        call BlzSetSpecialEffectYaw(fx[i], a)
                        set i = i + 1
                    endif
                endif
            endloop
            if count == 0 then
                call InoriTick_Off(8)
            endif
        endmethod

        private static method OnAttacked takes nothing returns boolean
            local unit c = GetAttacker()
            if GetUnitTypeId(c) == Inori_ID and count < 64 and InoriCrystalMode(c) then
                set src[count] = c
                set dst[count] = GetTriggerUnit()
                set fx[count] = null
                set wait[count] = InoriAtk_LaunchDelay
                set count = count + 1
                call InoriTick_On(8)
            endif
            set c = null
            return false
        endmethod

        private static method onInit takes nothing returns nothing
            local trigger t = CreateTrigger()
            call TriggerRegisterAnyUnitEventBJ(t, EVENT_PLAYER_UNIT_ATTACKED)
            call TriggerAddCondition(t, Condition(function thistype.OnAttacked))
            set t = null
        endmethod
    endstruct

    private struct InoriTick_Loop extends array
        static method Loop takes nothing returns nothing
            if InoriTick_Active[0] then
                call InoriQ_KS.Loop_InoriQ()
            endif
            if InoriTick_Active[1] then
                call InoriQ2_KS.Loop_InoriQ2()
            endif
            if InoriTick_Active[2] then
                call InoriW_KS.Loop_InoriW()
            endif
            if InoriTick_Active[3] then
                call InoriW2_KS.Loop_InoriW2()
            endif
            if InoriTick_Active[4] then
                call InoriR_KS.Loop_InoriR()
            endif
            if InoriTick_Active[5] then
                call InoriR2_KS.Loop_InoriR2()
            endif
            if InoriTick_Active[6] then
                call InoriT_KS.Loop_InoriT()
            endif
            if InoriTick_Active[7] then
                call InoriT2_KS.Loop_InoriT2()
            endif
            if InoriTick_Active[8] then
                call InoriShot_KS.Loop()
            endif
        endmethod

        private static method onInit takes nothing returns nothing
            set InoriTick_Callback = function thistype.Loop
        endmethod
    endstruct


    private struct InoriTick10_Loop extends array
        static method Loop takes nothing returns nothing
            if InoriTick10_Active[0] then
                call InoriE_KS.Loop_InoriE()
            endif
            if InoriTick10_Active[1] then
                call InoriF_KS.Loop_InoriF()
            endif
        endmethod

        private static method onInit takes nothing returns nothing
            set InoriTick10_Callback = function thistype.Loop
        endmethod
    endstruct

endlibrary


//Code indented using The_Witcher's Script language Aligner
//Download the newest version and report bugs at www.hiveworkshop.com
