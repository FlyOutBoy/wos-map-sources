library DarkShikiSpells uses GearSystems
    globals
        // One hero tick replaces the per-ability 0.05 timers (runs only while any is active).
        private timer DarkShikiTick05_Timer = CreateTimer()
        private boolean array DarkShikiTick05_Active
        private integer DarkShikiTick05_Users = 0
        private code DarkShikiTick05_Callback = null
    endglobals

    private function DarkShikiTick05_On takes integer k returns nothing
        if not DarkShikiTick05_Active[k] then
            set DarkShikiTick05_Active[k] = true
            set DarkShikiTick05_Users = DarkShikiTick05_Users + 1
            if DarkShikiTick05_Users == 1 then
                call TimerStart(DarkShikiTick05_Timer, 0.05, true, DarkShikiTick05_Callback)
            endif
        endif
    endfunction

    private function DarkShikiTick05_Off takes integer k returns nothing
        if DarkShikiTick05_Active[k] then
            set DarkShikiTick05_Active[k] = false
            set DarkShikiTick05_Users = DarkShikiTick05_Users - 1
            if DarkShikiTick05_Users <= 0 then
                set DarkShikiTick05_Users = 0
                call PauseTimer(DarkShikiTick05_Timer)
            endif
        endif
    endfunction

    globals
        // One hero tick replaces the per-ability 0.03 timers (runs only while any is active).
        private timer DarkShikiTick_Timer = CreateTimer()
        private boolean array DarkShikiTick_Active
        private integer DarkShikiTick_Users = 0
        private code DarkShikiTick_Callback = null
    endglobals

    private function DarkShikiTick_On takes integer k returns nothing
        if not DarkShikiTick_Active[k] then
            set DarkShikiTick_Active[k] = true
            set DarkShikiTick_Users = DarkShikiTick_Users + 1
            if DarkShikiTick_Users == 1 then
                call TimerStart(DarkShikiTick_Timer, 0.03, true, DarkShikiTick_Callback)
            endif
        endif
    endfunction

    private function DarkShikiTick_Off takes integer k returns nothing
        if DarkShikiTick_Active[k] then
            set DarkShikiTick_Active[k] = false
            set DarkShikiTick_Users = DarkShikiTick_Users - 1
            if DarkShikiTick_Users <= 0 then
                set DarkShikiTick_Users = 0
                call PauseTimer(DarkShikiTick_Timer)
            endif
        endif
    endfunction

    globals
        // Hashed once at map load (was StringHash(...) on every call).
        private integer SH_BACK_TO_POSITION = StringHash("back to position")
        private integer SH_DARKSHIKI_PAS = StringHash("DarkShiki pas")
        private integer SH_PASSIVE_TARGET = StringHash("passive target")
        private integer SH_SHIKI_SPELL_PAUSE = StringHash("shiki_spell_pause")
    endglobals
    globals
//--------------------------------------DarkShiki--------------------------------------------------------------
        integer DarkShiki_ID = 'H01K'
        integer DarkShikiF_ID = 'A09J'
        integer DarkShiki_Clone_ID = 'h01L' // dummmy id used for post clone effect
        real DarkShikiG_Damage = 1 // 1x agi for each cause stack
        real DarkShikiG_Damage35BonusAdd = 0.4 // add bonus to prev damage
        real DarkShikiG_StackFinalDamage = 4.0 // when trigger next passive after 3 - th stack , cause this amount of damage and remove stacks
        real DarkShikiG_StackFinalDamage35BonusAdd = 2.0 // add bonus to prev damage
        real DarkShikiG_StackFinalSilenceDuration = 1 // 03.12: 2 -> 1; from 0.1 to 3.0 , final big damage will cause stun for this time
        real DarkShikiG_Time = 5 // in seconds
        real DarkShikiG_Time35BonusAdd = 2 // in seconds
//---------------Q ability-----------------------------------------------------
        integer DarkShikiQ_ID = 'A09D'
        integer DarkShikiQ2_ID = 'A09E'
        real DarkShikiQ_RangeBase = 1150
        real DarkShikiQ_RangeStep = 100
        real DarkShikiQ_BackToPosDurationBase = 2 // how much time after dash end he have to back to cast position
        real DarkShikiQ_BackToPosDurationStep = 0.5 // how much time after dash end he have to back to cast position
        real DarkShikiQ_DamageAgiBase = 1 // base number x Agi damage for 1 level
        real DarkShikiQ_DamageAgiStep = 1 // additional number x Agi damage for each next level
        real DarkShikiQ_Damage2StaticBase = 200 // base static damage for 1 level
        real DarkShikiQ_Damage2StaticStep = 0 // additional static damage for each next level
        real DarkShikiQ_DamageAoe = 330
//---------------W ability-----------------------------------------------------
        integer DarkShikiW_ID = 'A09F'
        real DarkShikiW_DamageAgiBase = 1 // base number x Agi damage for 1 level
        real DarkShikiW_DamageAgiStep = 1 // additional number x Agi damage for each next level
        real DarkShikiW_Damage2StaticBase = 150 // base static damage for 1 level
        real DarkShikiW_Damage2StaticStep = 0 // additional static damage for each next level
       // integer DarkShikiW_SilenceDuration = 2 // in seconds, from 2 to 4
//---------------E ability-----------------------------------------------------
        integer DarkShikiE_ID = 'A09G'
        real DarkShikiE_Stun = 0.8 // from 0.1 to 3
        real DarkShikiE_Windup = 0.27 // 09.12: задержка перед вылетом E (было 0.21, +0.06)
        real DarkShikiE_DamageAgiBase = 2 // base number x Agi damage for 1 level
        real DarkShikiE_DamageAgiStep = 1 // additional number x Agi damage for each next level
//---------------R ability-----------------------------------------------------
        integer DarkShikiR_ID = 'A09H'
        real DarkShikiR_DamageAgiBase = 4 // base number x Agi damage (total of all hits)
        real DarkShikiR_DamageAgiStep = 1 // additional number x Agi damage for each next level (total of all hits)
        real DarkShikiR_DamageAoe = 600
        integer DarkShikiR_Hits = 7 // 09.12: total damage is split into this many fast hits (was 1 hit)
        real DarkShikiR_HitInterval = 0.06 // 09.12: seconds between hits (multiple of 0.03)
        real DarkShikiR_Stun = 0 // from 0.1 to 3
//---------------T ability-----------------------------------------------------
        integer DarkShikiT_ID = 'A09I'
        // 16.11: Shiki Knife Evolved (I042) в слоте — F +5% урона, КД T -3 с (CastCheck).
        integer DarkShiki_KnifeEvolved_ID = 'I042'
        real DarkShikiF_KnifeEvolvedBonus = 5.0 // % урона F
        real DarkShikiT_KnifeEvolvedCdr = 3.0 // секунд КД T
        real DarkShikiT_Stun = 0 // from 0.1 to 3
        real DarkShikiT_Windup = 0.30 // 09.12: каст T до вылета ножа (было 0.21, +0.09)
        real DarkShikiT_DamageAgiBase = 10 // base number x Agi damage for 1 level (05.12: was 11)
        real DarkShikiT_ProjectileOffset = 140 // initial projectile offset from caster
        real DarkShikiT_Range = 2400 // base number x Agi damage for 1 level
        real DarkShikiT_AoE = 300 // base number x Agi damage for 1 level
//---------------G ability-----------------------------------------------------
        integer DarkShikiG_ID = 'A0CO'
        real DarkShikiG_Stun = 0 // from 0.1 to 3
        real DarkShikiG_CastTime = 0.48 // 09.12: анимация и урон G позже на 0.21 (было 0.27)
        real DarkShikiG_DamageAoe = 500
        real DarkShikiG_DamageAgiBase = 5 // base number x Agi damage for 1 level
    endglobals
    // F (Eye of Death Perception): множитель урона — Shiki Knife Evolved в слоте даёт +DarkShikiF_KnifeEvolvedBonus (5) %.
    function DarkShikiF_DamageMult takes unit c returns real
        if HasCachedItem(c, DarkShiki_KnifeEvolved_ID) > 0 then
            return 1.0 + DarkShikiF_KnifeEvolvedBonus/100.0
        endif
        return 1.0
    endfunction
     function  ShikiClone takes unit c, integer k, real r5, real timescale returns nothing
            local unit d = CreateUnit(GetOwningPlayer(c), DarkShiki_Clone_ID, GetUnitX(c), GetUnitY(c), GetUnitFacing(c))
            call SetScale(d, BlzGetUnitRealField(c, UNIT_RF_SCALING_VALUE))
            call SetUnitVertexColor(d, 255, 255, 255, 255)
            call SetUnitTimeScale(d, timescale)
            call SetFly(d, GetUnitFlyHeight(c))
            call SetUnitAnimationByIndex(d, k)
            call AnimDummy(d, r5, 0)
            call ColorDummy2(d, 0.06, 255, 255, 255, 255, 0.33)
            call MyRemoveUnit(d, 0.39)
            set d = null
    endfunction
    private struct DarkShikiPas_KS
        private static integer array m_DarkShikiPas
        private static integer MUI_DarkShikiPas = -1
        unit c
        unit td
        real x
        real y
        real r2
        real scale
        real scale2
        real r5
        real fly
        real dmg
        integer check
        integer check2
        real r
        effect e
        effect e2
        real a
        real rmax
        static method Loop_DarkShikiPas takes nothing returns nothing
            local integer this
            local integer i = 0
            local integer h
            local integer sh
            loop
                exitwhen i > MUI_DarkShikiPas
                set this = m_DarkShikiPas[i]
                if SpellBoolCaster(c) and SpellBoolCaster(td) and r < rmax and LoadUnitHandle(hs, GetHandleId(c), SH_PASSIVE_TARGET) == td and CheckCoordsInRect(gg_rct_Base, GetUnitX(td), GetUnitY(td)) == false then
                    if LoadInteger(hs, GetHandleId(c), SH_SHIKI_SPELL_PAUSE) == 0 then
                        set r = r + 0.03
                    endif
                    set r = RoundReal(r, 3)
                    set x = GetUnitX(td)
                    set y = GetUnitY(td)
                    call EffVision(e2, td)
                    set h = GetHandleId(td)
                    set sh = SH_DARKSHIKI_PAS
                    set fly = GetUnitFlyHeight(td)
                    if LoadInteger(hs, h, sh) > check then
                        set check = LoadInteger(hs, h, sh)
                        set r = 0
                        set r2 = 11
                        if check == 2 and check2 == 1 then
                            call DestroyEffect(e)
                            set e = null
                            set e = EffectSpawn("war3mapImported\\wos_DarkShikiClock_2.mdx", x, y, 0, scale2, scale, 0)
                        elseif check == 3 and check2 == 1 then
                            call DestroyEffect(e)
                            set e = null
                            set e = EffectSpawn("war3mapImported\\wos_DarkShikiClock_3.mdx", x, y, 0, scale2, scale, 0)
                        elseif check == 4 and check2 == 1 then
                            call DestroyEffect(e)
                            call NextSound("war3mapimported\\Hero_DarkShiki_Stack4", 0.21)
                            set e = null
                            set e = EffectSpawn("war3mapImported\\wos_DarkShikiClock_4.mdx", x, y, 0, scale2, scale, 0)
                        elseif check == 5 and check2 == 1 then
                            call DestroyEffect(e)
                            set e = null
                            set e = EffectSpawn("war3mapImported\\wos_DarkShikiClock_5.mdx", x, y, 0, scale2, scale, 0)
                        endif
                        if check > 3 then
                            set check = 6
                            set r = 9999
                            call SaveInteger(hs, h, sh, 0)
                            call SilenceUnit(c, td, DarkShikiG_StackFinalSilenceDuration)
                            if GetHeroLevel(c) >= 35 then
                                set dmg = (DarkShikiG_StackFinalDamage + DarkShikiG_StackFinalDamage35BonusAdd) * GetHeroAgi(c, true)
                            else
                                set dmg = DarkShikiG_StackFinalDamage * GetHeroAgi(c, true)
                            endif
                            call DestroyEffect(EffectSpawn("war3mapimported\\wos_Satsu-Hit-red.mdl", x, y, a * bj_RADTODEG, 1, 2.25, 135))
                        else
                            if GetHeroLevel(c) >= 35 then
                                set dmg = (DarkShikiG_Damage + DarkShikiG_Damage35BonusAdd) * GetHeroAgi(c, true)
                            else
                                set dmg = DarkShikiG_Damage * GetHeroAgi(c, true)
                            endif
                            call DestroyEffect(EffectSpawn("war3mapimported\\wos_ldeff (5).mdx", x, y, GAngle(c, td) * bj_RADTODEG, 1, 2.5, 165))
                        endif
                        call DamageSource('A09J')
                        call NextDmg(c, td, dmg * DarkShikiF_DamageMult(c), 0, 0.05) // Shiki Knife Evolved: +5%
                    endif
                    if check2 == 1 then
                        call EffVision(e, td)
                        call BlzSetSpecialEffectX(e, x)
                        call BlzSetSpecialEffectY(e, y)
                        call BlzSetSpecialEffectZ(e, fly)
                        call BlzSetSpecialEffectX(e2, x)
                        call BlzSetSpecialEffectY(e2, y)
                        call BlzSetSpecialEffectZ(e2, fly)
                        call BlzSetSpecialEffectYaw(e2, (GetUnitFacing(td) + 180) * bj_DEGTORAD)
                    endif
                    if LoadUnitHandle(hs, GetHandleId(c), SH_PASSIVE_TARGET) == td then
                        call WUI_HeroProgressDual(c, DarkShikiF_ID, "Eye Of Death Perception", rmax - r, rmax, I2R(LoadInteger(hs, GetHandleId(td), SH_DARKSHIKI_PAS)), 4.00)
                    endif
                else
                    if LoadUnitHandle(hs, GetHandleId(c), SH_PASSIVE_TARGET) == td then
                        call WUI_HeroProgress(c, DarkShikiF_ID, "Eye Of Death Perception", 0.00, 0.00, true)
                    endif
                    set h = GetHandleId(td)
                    set sh = SH_DARKSHIKI_PAS
                    call DestroyEffect(e)
                    call ColorEffDummy3(e2, 0, 255, 255, 255, 0.12)
                    call SaveInteger(hs, h, sh, 0)
                    set c = null
                    set td = null
                    set e = null
                    set e2 = null
                    set m_DarkShikiPas[i] = m_DarkShikiPas[ MUI_DarkShikiPas]
                    set MUI_DarkShikiPas = MUI_DarkShikiPas - 1
                    set i = i - 1 // revisit: the moved instance must not skip this tick
                    if MUI_DarkShikiPas == -1 then
                        call DarkShikiTick_Off(0)
                    endif
                    call deallocate(this)
                endif
                set i = i + 1
            endloop
        endmethod
        public static method DarkShikiPas_Start takes unit NewC, unit NewTd returns nothing
            local thistype this = thistype.create( )
            set MUI_DarkShikiPas = MUI_DarkShikiPas + 1
            set m_DarkShikiPas[ MUI_DarkShikiPas] = this
            set c = NewC
            set td = NewTd
            set r = 0
            set scale = 4
            set scale2 = 0.85
            set check = LoadInteger(hs, GetHandleId(td), SH_DARKSHIKI_PAS)
            set x = GetUnitX(td)
            set y = GetUnitY(td)
            set dmg = GetHeroAgi( c , true) * DarkShikiG_Damage
            set check2 = 0
            if GetHeroLevel(c) >= 35 then
                set r5 = 0.14
                set rmax = DarkShikiG_Time + DarkShikiG_Time35BonusAdd
            else
                set r5 = 0.21
                set rmax = DarkShikiG_Time
            endif
            if IsUnitIllusion(td) == false then
                set check2 = 1
            endif
            if check2 == 1 then          
                            if GetHeroLevel(c) >= 35 then
                                set dmg = (DarkShikiG_Damage + DarkShikiG_Damage35BonusAdd) * GetHeroAgi(c, true)
                            else
                                set dmg = DarkShikiG_Damage * GetHeroAgi(c, true)
                            endif
                call DestroyEffect(EffectSpawn("war3mapimported\\wos_ldeff (5).mdx", x, y, GAngle(c, td) * bj_RADTODEG, 1, 2.5, 165))
                call DamageSource('A09J')
                call NextDmg(c, td, dmg * DarkShikiF_DamageMult(c), 0, 0.05) // Shiki Knife Evolved: +5%
                set e2 = EffectSpawn("war3mapimported\\wos_AZ_EVEMD.mdl", x, y, 0, scale2, 1.75, 1)
                set e = EffectSpawn("war3mapImported\\wos_DarkShikiClock_1.mdl", x, y, 0, scale2, scale, 0)
            endif
            if MUI_DarkShikiPas == 0 then
                call DarkShikiTick_On(0)
            endif
        endmethod
    endstruct

    private struct DarkShikiPassive_KS
        public static method DarkShikiPassiveApply takes unit c, unit td returns nothing
            local integer i = GetPlayerId(GetOwningPlayer(td))
            local integer h = GetHandleId(td)
            local integer sh = SH_DARKSHIKI_PAS
            local unit d = LoadUnitHandle(hs, GetHandleId(c), SH_PASSIVE_TARGET)
            if GetHeroLevel(c) >= 6 and GetUnitAbilityLevel(td, 'Aloc') == 0 and IsUnitType(td,UNIT_TYPE_HERO) then
                if d != td then
                endif
                if LoadInteger(hs, h, sh) == 0 or d != td then
                    call SaveInteger(hs, h, sh, 1)
                    call SaveUnitHandle(hs, GetHandleId(c), SH_PASSIVE_TARGET, td)
                    call TasAbilityChargeBox_SetValue(c, DarkShikiF_ID, "")
                    call DarkShikiPas_KS.DarkShikiPas_Start(c, td)
                elseif LoadInteger(hs, h, sh) == 1 and d == td then
                    call SaveInteger(hs, h, sh, 2)
                elseif LoadInteger(hs, h, sh) == 2 and d == td then
                    call SaveInteger(hs, h, sh, 3)
                elseif LoadInteger(hs, h, sh) == 3 and d == td then
                    call SaveInteger(hs, h, sh, 4)
                elseif LoadInteger(hs, h, sh) == 4 and d == td then
                    call SaveInteger(hs, h, sh, 5)
                elseif LoadInteger(hs, h, sh) == 5 and d == td then
                    call SaveInteger(hs, h, sh, 6)
                endif
            endif
            set d = null
        endmethod
    endstruct

    globals
        private trigger DarkShikiHitTrigger = null
        private unit DarkShikiHitSource = null
        private unit DarkShikiHitTarget = null
        private integer DarkShikiHitAbility = 0
        private boolean DarkShikiHitConfirmed = false
    endglobals

    private function DarkShikiConfirmHit takes nothing returns boolean
        if DarkShikiHitTarget == GetTriggerUnit() and DarkShikiHitSource == GetEventDamageSource() and DarkShikiHitAbility == GearDamageActiveSource and GetEventDamage() > 0.0 then
            set DarkShikiHitConfirmed = true
        endif
        return false
    endfunction

    // Each cast can mark at most one hero, and only after a positive native damage event.
    private function DarkShikiAbilityHit takes unit caster, unit target, real amount, integer abilityId, boolean canMark returns boolean
        local unit previousSource = DarkShikiHitSource
        local unit previousTarget = DarkShikiHitTarget
        local integer previousAbility = DarkShikiHitAbility
        local boolean previousConfirmed = DarkShikiHitConfirmed
        local boolean confirmed = false
        if canMark and GetHeroLevel(caster) >= 6 and IsUnitType(target, UNIT_TYPE_HERO) and not IsUnitIllusion(target) then
            if DarkShikiHitTrigger == null then
                set DarkShikiHitTrigger = CreateTrigger()
                call TriggerRegisterAnyUnitEventBJ(DarkShikiHitTrigger, EVENT_PLAYER_UNIT_DAMAGED)
                call TriggerAddCondition(DarkShikiHitTrigger, Condition(function DarkShikiConfirmHit))
            endif
            set DarkShikiHitSource = caster
            set DarkShikiHitTarget = target
            set DarkShikiHitAbility = abilityId
            set DarkShikiHitConfirmed = false
            call DamageSource(abilityId)
            call dmgphys(caster, target, amount)
            set confirmed = DarkShikiHitConfirmed and GetWidgetLife(target) > 0.405
            set DarkShikiHitSource = previousSource
            set DarkShikiHitTarget = previousTarget
            set DarkShikiHitAbility = previousAbility
            set DarkShikiHitConfirmed = previousConfirmed
            if confirmed then
                call DarkShikiPassive_KS.DarkShikiPassiveApply(caster, target)
            endif
        else
            call DamageSource(abilityId)
            call dmgphys(caster, target, amount)
        endif
        set previousSource = null
        set previousTarget = null
        return confirmed
    endfunction

    private struct DarkShikiQ_KS
        private static integer array m_DarkShikiQ
        private static integer MUI_DarkShikiQ = -1
        unit c
        real x
        real y
        real x1
        real y1
        real x2
        real y2
        real r2
        integer k
        integer k2
        real scale
        real r3
        real r5
        real r6
        group g
        group g2
        unit u
        real dmg
        integer check
        integer check2
        real aoe
        real move
        real r
        effect e
        effect e2
        real a
        real rmax
        static method Loop_DarkShikiQ takes nothing returns nothing
            local integer this
            local integer i = 0
            local real tmp_y = 0
            loop
                exitwhen i > MUI_DarkShikiQ
                set this = m_DarkShikiQ[i]
                if SpellBoolCaster(c) and r <= rmax then
                    set r = r + 0.03
                    if check == 0 then
                        if r == r6 then
                            call PauseUnit( c , false)
                            call SaveInteger(hs, GetHandleId(c), SH_SHIKI_SPELL_PAUSE, 0)
                            call SetUnitAnimationByIndex( c , 33)
                            call SetUnitTimeScale(c, 2.5)
                            call MakeSound("war3mapimported\\Hero_DarkShiki_Q2")
                        endif
                        if r == r6+0.12 then
                            call DestroyEffect(EffectSpawn("war3mapimported\\wos_Satsu-ESFX-4.mdl", x1, y1, a * bj_RADTODEG, 1.2, 3.55 * r5, 0))
                        endif
                        if r == r6 then
                            set x1 = GetUnitX(c) + (475 * r5) * Cos(a)
                            set y1 = GetUnitY(c) + (475 * r5) * Sin(a)
                        endif
                        if r >= r6 then
                            set x = GetUnitX(c)
                            set y = GetUnitY(c)
                            if r2 > 0.0 then
                                set r2 = 0
                                call DestroyEffect(EffectSpawnColor("war3mapimported\\wos_tx-ha-chongfeng2.mdl", x, y, a * bj_RADTODEG, GetRandomReal(1.25, 1.75), 4.5, 0, 255, 55, 25, 125))
                            else
                                set r2 = r2 + 0.03
                            endif
                            call MoveUnit(c, move, a)
                            call DecorRemove(c, x, y, aoe, 20)
                            call GroupClear( g )
                            call GroupEnumUnitsInRange( g , x , y , aoe , NoDecor_Cond)
                            loop
                                set u = FirstOfGroup( g )
                                exitwhen u == null
                                if SpellBool( u ) and IsUnitEnemy( u , GetOwningPlayer( c )) and IsUnitInGroup(u, g2) == false then
                                    call GroupAddUnit(g2, u)
                                    if DarkShikiAbilityHit(c, u, dmg, 'A09D', check2 == 0) then
                                        set check2 = 1
                                    endif
                                    call DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\Other\\Stampede\\StampedeMissileDeath.mdl", u, "chest"))
                                endif
                                call GroupRemoveUnit( g , u )
                            endloop
                            set u = null
                        endif
                        if r == rmax then
                            set r = 0
                            set rmax = (DarkShikiQ_BackToPosDurationBase + DarkShikiQ_BackToPosDurationStep * (GetUnitAbilityLevel(c, DarkShikiQ_ID) - 1))
                            set check = 1
                            call SwapAbility(c, rmax, DarkShikiQ2_ID, DarkShikiQ_ID)
                            call PauseUnit( c , false)
                            call SetUnitTimeScale(c, 1)
                        endif
                    elseif check == 1 then
                        if rmax - r >= 0 then
                            call WUI_HeroProgress(c, DarkShikiQ_ID, "Time to retreat", rmax - r, rmax, true)
                        endif
                        if LoadInteger(hs, GetHandleId(c), SH_BACK_TO_POSITION) == 1 then
                            set k = GetRandomInt(1, 3)
                            call SaveInteger(hs, GetHandleId(GetOwningPlayer(c)), SH_DarkShiki_DARKSHIKIQ_ID, 1)
                            if k == 1 then
                                call MakeSound("war3mapimported\\Hero_DarkShiki_Q01")
                            elseif k == 2 then
                                call MakeSound("war3mapimported\\Hero_DarkShiki_Q02")
                            elseif k == 3 then
                                call MakeSound("war3mapimported\\Hero_DarkShiki_Q03")
                            endif
                            set r = 99999
                            call BlzSetSpecialEffectTimeScale(e2, 10)
                            call DestroyEffect(e2)
                            call ColorEffDummy3(e, 0, 125, 125, 125, 0.21)
                            call DestroyEffect(EffectSpawnColor("war3mapimported\\wos_3yue_5.mdl", GetUnitX(c), GetUnitY(c), GetRandomReal(0, 359), 1.1, 0.45, 0, 255, 255, 255, 140))
                            call DestroyEffect(EffectSpawnColor("war3mapimported\\wos_3yue_5.mdl", GetUnitX(c), GetUnitY(c), GetRandomReal(0, 359), 1.35, 0.65, 0, 255, 255, 255, 150))
                            call DestroyEffect(EffectSpawn("war3mapimported\\wos_111.mdl", GetUnitX(c), GetUnitY(c), GetRandomReal(0, 359), 1, 2.5, 0))
                            call BlinkEff(c)
                            call SetUnitPosition(c, x2, y2)
                            call BlinkEff2(c)
                            call DestroyEffect(EffectSpawnColor("war3mapimported\\wos_3yue_5.mdl", GetUnitX(c), GetUnitY(c), GetRandomReal(0, 359), 1.1, 0.45, 0, 255, 255, 255, 140))
                            call DestroyEffect(EffectSpawnColor("war3mapimported\\wos_3yue_5.mdl", GetUnitX(c), GetUnitY(c), GetRandomReal(0, 359), 1.35, 0.65, 0, 255, 255, 255, 150))
                            call DestroyEffect(EffectSpawn("war3mapimported\\wos_111.mdl", GetUnitX(c), GetUnitY(c), GetRandomReal(0, 359), 1, 2.5, 0))
                        endif
                    endif
                else
                    if check == 0 then
                        call SaveInteger(hs, GetHandleId(c), SH_SHIKI_SPELL_PAUSE, 0)
                        call PauseUnit( c , false)
                        call SetUnitTimeScale(c, 1)
                    endif
                    if r != 99999 then
                        call DestroyEffect(e2)
                        call BlzSetSpecialEffectTimeScale(e2, 10)
                        call ColorEffDummy3(e, 0, 125, 125, 125, 0.21)
                    endif
                        call WUI_HeroProgress(c, DarkShikiQ_ID, "Time to retreat", 0.00, 0.00, true)
                    call DestroyGroup( g )
                    set g = null
                    call DestroyGroup( g2 )
                    set g2 = null
                    set c = null
                    set e = null
                    set u = null
                    set m_DarkShikiQ[i] = m_DarkShikiQ[ MUI_DarkShikiQ]
                    set MUI_DarkShikiQ = MUI_DarkShikiQ - 1
                    set i = i - 1 // revisit: the moved instance must not skip this tick
                    if MUI_DarkShikiQ == -1 then
                        call DarkShikiTick_Off(1)
                    endif
                    call deallocate(this)
                endif
                set i = i + 1
            endloop
        endmethod
        public static method DarkShikiQ_Start takes unit NewC, real NewX, real NewY returns nothing
            local thistype this = thistype.create( )
            set MUI_DarkShikiQ = MUI_DarkShikiQ + 1
            set m_DarkShikiQ[ MUI_DarkShikiQ] = this
            set c = NewC
            set x = NewX
            set y = NewY
            set r = 0
            set r2 = 10
            set r3 = 1
            set check2 = 0
            set x2 = GetUnitX(c)
            set y2 = GetUnitY(c)
            set scale = 2
            set k2 = GetPlayerId(GetOwningPlayer(c))
            call PauseUnit( c , true)
            set g = CreateGroup()
            set g2 = CreateGroup()
            call SaveInteger(hs, GetHandleId(c), SH_SHIKI_SPELL_PAUSE, 1)
            set u = null
            set a = GAngle2( c , x , y ) // Angle Between points
            set check = 0
            set r6 = 0.3
            set rmax = r6+0.36
            set r5 = (DarkShikiQ_RangeBase + DarkShikiQ_RangeStep * (GetUnitAbilityLevel(c, DarkShikiQ_ID) - 1)) / 1800
            set move = (DarkShikiQ_RangeBase + DarkShikiQ_RangeStep * (GetUnitAbilityLevel(c, DarkShikiQ_ID) - 1)) / 12
            set aoe = DarkShikiQ_DamageAoe
            set dmg = GetHeroAgi( c , true) * ( DarkShikiQ_DamageAgiBase + ( DarkShikiQ_DamageAgiStep * ( GetUnitAbilityLevel( c , DarkShikiQ_ID) - 1 ) ) )
            set dmg = dmg + DarkShikiQ_Damage2StaticBase + ( DarkShikiQ_Damage2StaticStep * ( GetUnitAbilityLevel( c , DarkShikiQ_ID) - 1 ) )
            call SetUnitFacing( c , a * bj_RADTODEG)
            call SetUnitTimeScale( c , 1)
            call SetUnitAnimationByIndex( c , 7)
            set e = EffectSpawnColor("war3mapImported\\wos_DarkShiki.mdl", x2, y2, a * bj_RADTODEG, 0.15, BlzGetUnitRealField(c, UNIT_RF_SCALING_VALUE), 0, 125, 125, 125, 200)
            call BlzSetSpecialEffectAlpha(e,0)
            call ColorEffDummy4(e,r6,255,255,255,r6)
            set e2 = EffectSpawn("war3mapImported\\wos_effect devil slam red.mdx", x2, y2, a * bj_RADTODEG, 0.15, 0.65, 0)
            call BlzSetSpecialEffectAlpha(e2, 165)
            set k = GetRandomInt(1, 3)
            call SetUnitTimeScale(c, 1)
            call SaveInteger(hs, GetHandleId(GetOwningPlayer(c)), SH_DarkShiki_DARKSHIKIQ_ID, 0)
            call SaveInteger(hs, GetHandleId(c), SH_BACK_TO_POSITION, 0)
            call VisionTimed(GetOwningPlayer(c), x2, y2, 900, rmax + 1 + (DarkShikiQ_BackToPosDurationBase + DarkShikiQ_BackToPosDurationStep * (GetUnitAbilityLevel(c, DarkShikiQ_ID) - 1)))
            if k == 1 then
                call MakeSound("war3mapimported\\Hero_DarkShiki_Q01")
            elseif k == 2 then
                call MakeSound("war3mapimported\\Hero_DarkShiki_Q02")
            elseif k == 3 then
                call MakeSound("war3mapimported\\Hero_DarkShiki_Q03")
            endif
            call MakeSound("war3mapimported\\Hero_DarkShiki_Q1")
            if MUI_DarkShikiQ == 0 then
                call DarkShikiTick_On(1)
            endif
        endmethod
    endstruct

    private struct DarkShikiW_KS
        private static integer array m_DarkShikiW
        private static integer MUI_DarkShikiW = -1
        unit c
        unit td
        real x
        real y
        integer k
        integer k2
        real r5
        real dmg
        integer check2
        real r
        real a
        real rmax
        static method Loop_DarkShikiW takes nothing returns nothing
            local integer this
            local integer i = 0
            loop
                exitwhen i > MUI_DarkShikiW
                set this = m_DarkShikiW[i]
                if SpellBoolCaster(c) and r <= rmax then
                    set r = r + 0.05
                    call DebugUnit2(c)
                    call SaveInteger(hs, GetHandleId(c), SH_SHIKI_SPELL_PAUSE, 1)
                    set x = GetUnitX(td)
                    set y = GetUnitY(td)
                    set r = RoundReal(r, 3)
                    if r == 0.3 then
                        call DestroyEffect(EffectSpawn("war3mapimported\\wos_111.mdl", GetUnitX(c), GetUnitY(c), GetRandomReal(0, 359), 1, 2.5, 0))
                        call BlinkEff(c)
                        call SetUnitX(c, x)
                        call SetUnitY(c, y)
                        call BlinkEff2(c)
                    endif
                    if r == 0.35 then
                        call MakeSound("war3mapimported\\Hero_DarkShiki_W2")
                        call DestroyEffect(EffectSpawn("war3mapimported\\wos_whiteakihared.mdl", x, y, a * bj_RADTODEG + 90, 1.25, 1.85, 135))
                    endif
                    if r == 0.45 then
                        call DestroyEffect(EffectSpawn("war3mapimported\\wos_Nanaya2Skill06Dred.mdl", x, y, 0, 1, 1.95, 195))
                        call DestroyEffect(EffectSpawn("war3mapimported\\wos_Satsu-RSFX-10.mdl", x, y, 0, 1, 2.5, 195))
                        call MUE(c, 255, 0.35, a)
                    endif
                    if r == rmax then
                        call DecorRemove(c, GetUnitX(td), GetUnitY(td), 300, 20)
                        call DestroyEffect(EffectSpawn("war3mapimported\\wos_Lucia-leimitx10.mdx", x, y, 0, 2, 2, 1))
                        call DestroyEffect(EffectSpawn("war3mapimported\\wos_Satsu-Hit-red.mdl", x, y, 0, 2, 2, 135))
                        call DestroyEffect(EffectSpawn3("war3mapimported\\wos_afb_satomirentaro_kuding-blackred.mdl", x, y, a * bj_RADTODEG, 2.25, 1.1, 235, -0))
                        call DestroyEffect( EffectSpawn("war3mapimported\\wos_A_[doft]hero_skeletonking_n2s_e_star.mdx", x, y, a * bj_RADTODEG, 0.35, 3, 145))
                        call DestroyEffect( EffectSpawn("war3mapimported\\wos_bloodex-special-23.mdx", x, y, a * bj_RADTODEG, 2, 3, 145))
                        call DestroyEffect(EffectSpawn("war3mapimported\\wos_Lucia-leimitx10.mdx", x, y, 0, 2, 2, 1))
                        if DarkShikiAbilityHit(c, td, dmg, 'A09F', check2 == 0) then
                            set check2 = 1
                        endif
                        //call SilenceUnit(c, td, 2)
                    endif
                else
                    call SaveInteger(hs, GetHandleId(c), SH_SHIKI_SPELL_PAUSE, 0)
                    call GearChaseEnd(c) // 09.12: защитный Charge W
                    call PauseUnit(c, false)
                    call StopSpellUnit2(c)
                    set td = null
                    set c = null
                    set m_DarkShikiW[i] = m_DarkShikiW[ MUI_DarkShikiW]
                    set MUI_DarkShikiW = MUI_DarkShikiW - 1
                    set i = i - 1 // revisit: the moved instance must not skip this tick
                    if MUI_DarkShikiW == -1 then
                        call DarkShikiTick05_Off(0)
                    endif
                    call deallocate(this)
                endif
                set i = i + 1
            endloop
        endmethod
        public static method DarkShikiW_Start takes unit NewC, unit NewTd returns nothing
            local thistype this = thistype.create( )
            set MUI_DarkShikiW = MUI_DarkShikiW + 1
            set m_DarkShikiW[ MUI_DarkShikiW] = this
            set c = NewC
            set td = NewTd
            set k2 = 0
            set x = GetUnitX(td)
            set y = GetUnitY(td)
            set r = 0
            call SaveInteger(hs, GetHandleId(c), SH_SHIKI_SPELL_PAUSE, 1)
            set check2 = 0
            set r5 = 0
            set r = 0
            set a = GAngle( c , td ) // Angle Between points
            set dmg = GetHeroAgi( c , true) * ( DarkShikiW_DamageAgiBase + ( DarkShikiW_DamageAgiStep * ( GetUnitAbilityLevel( c , DarkShikiW_ID) - 1 ) ) )
            set dmg = dmg + DarkShikiW_Damage2StaticBase + ( DarkShikiW_Damage2StaticStep * ( GetUnitAbilityLevel( c , DarkShikiW_ID) - 1 ) )
            set k = GetRandomInt(1, 2)
            call PauseUnit( c , true)
            call GearChaseBegin(c) // 09.12: защитный Charge (резист) на время W; W — телепорт, возврата КД нет
            call BlzSetUnitFacingEx(c, a * bj_RADTODEG)
            call SetUnitTimeScale(c, 1.1)
            if k == 1 then
                call MakeSound("war3mapimported\\Hero_DarkShiki_W02")
            elseif k == 2 then
                call MakeSound("war3mapimported\\Hero_DarkShiki_W03")
            endif
            call MakeSound("war3mapimported\\Hero_DarkShiki_G1")
            set rmax = 0.5
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_HakkeStart.mdx", x, y, 0, 0.9, 1.5, 5))
            call SetUnitAnimationByIndex( c , 31)
            if MUI_DarkShikiW == 0 then
                call DarkShikiTick05_On(0)
            endif
        endmethod
        
    endstruct

    private struct DarkShikiE_KS
        private static integer array m_DarkShikiE
        private static integer MUI_DarkShikiE = -1
        unit c
        unit td
        real x
        real y
        integer k
        real r5
        real dmg
        integer check
        integer check2
        real move
        real r
        real a
        real rmax
        static method Loop_DarkShikiE takes nothing returns nothing
            local thistype this
            local integer i = 0
            loop
                exitwhen i > MUI_DarkShikiE
                set this = m_DarkShikiE[i]
                if SpellBoolCaster(c) and r <= rmax then
                    set r = RoundReal(r + 0.03, 3)
                    call DebugUnit2(c)
                    call SaveInteger(hs, GetHandleId(c), SH_SHIKI_SPELL_PAUSE, 1)
                    set x = GetUnitX(td)
                    set y = GetUnitY(td)
                    set a = GAngle(c, td)
                    if RAbsBJ(r - DarkShikiE_Windup) < 0.001 then
                        call SetUnitAnimationByIndex(c, 14)
                        set r5 = 0
                    endif
                    if r > DarkShikiE_Windup + 0.001 then
                        if SR2(c, td) > 110 then
                            call ShikiClone(c, 14, r5, 2)
                            set r5 = r5 + 0.015
                            call MoveUnit(c, move, a)
                            call ShikiClone(c, 14, r5, 2)
                            set r5 = r5 + 0.015
                        else
                            set check = 1
                            set r = 9999
                        endif
                    endif
                else
                    if check == 0 then
                        call GearChaseWhiff(c, DarkShikiE_ID) // 09.12: dash missed
                    endif
                    call GearChaseEnd(c)
                    call SaveInteger(hs, GetHandleId(c), SH_SHIKI_SPELL_PAUSE, 0)
                    call StopSpellUnit2(c)
                    set x = GetUnitX(td)
                    set y = GetUnitY(td)
                    if check == 1 then
                        call SetUnitPosition(c, x + 150 * Cos(a), y + 150 * Sin(a))
                        if DarkShikiAbilityHit(c, td, dmg, 'A09G', check2 == 0) then
                            set check2 = 1
                        endif
                        call StunUnit(c, td, DarkShikiE_Stun)
                        call DecorRemove(c, GetUnitX(td), GetUnitY(td), 300, 20)
                        call MakeSound("war3mapimported\\Hero_DarkShiki_E2")
                        call DestroyEffect(EffectSpawnColor("war3mapimported\\wos_Satsu-WSFX-1_1.mdl", x, y, a * bj_RADTODEG, 1.25, 2, 1, 255, 25, 25, 255))
                        call DestroyEffect(EffectSpawn("war3mapimported\\wos_xie_baozha.mdl", x, y, GetRandomReal(0, 359), 0.75, 1.45, 125))
                        call DestroyEffect(EffectSpawn("war3mapimported\\wos_bdef (178).mdl", x, y, a * bj_RADTODEG, 0.45, 2, 1))
                        call DestroyEffect(EffectSpawn("war3mapimported\\wos_Satsu-WWSFX-1.mdl", x, y, GetRandomReal(0, 359), 0.5, 5, 155))
                        call DestroyEffect(EffectSpawn("war3mapimported\\wos_Satsu-WWSFX-1.mdl", x, y, GetRandomReal(0, 359), 0.5, 5, 155))
                        call DestroyEffect(EffectSpawn("war3mapimported\\wos_Satsu-WWSFX-1.mdl", x, y, GetRandomReal(0, 359), 0.5, 5, 155))
                    endif
                    set c = null
                    set td = null
                    set m_DarkShikiE[i] = m_DarkShikiE[MUI_DarkShikiE]
                    set MUI_DarkShikiE = MUI_DarkShikiE - 1
                    set i = i - 1 // revisit: the moved instance must not skip this tick
                    if MUI_DarkShikiE == -1 then
                        call DarkShikiTick_Off(2)
                    endif
                    call destroy( )
                endif
                set i = i + 1
            endloop
        endmethod
        public static method DarkShikiE_Start takes unit NewC, unit NewTd returns nothing
            local thistype this = thistype.create( )
            set MUI_DarkShikiE = MUI_DarkShikiE + 1
            set m_DarkShikiE[MUI_DarkShikiE] = this
            set c = NewC
            set td = NewTd
            set dmg = GetHeroAgi( c , true) * ( DarkShikiE_DamageAgiBase + ( DarkShikiE_DamageAgiStep * ( GetUnitAbilityLevel( c , DarkShikiE_ID) - 1 ) ) ) + HeroE_StaticDamage // 08.12b: E static +100
            set r = 0
            set check2 = 0
            set check = 0
            set rmax = 1.05 // 08.12b: ~2750 (0.21 + 28x100); before 1.11 // 08.12: погоня ~3000 (после 0.21: 30 тиков x 100), было 2 (~6000)
            set move = 100
            set rmax = rmax + (DarkShikiE_Windup - 0.21) // 09.12: +задержка
            set rmax = GearChaseTime(c, td, rmax, DarkShikiE_Windup, move) // 09.12 chase: at least start distance + 1200
            call GearChaseBegin(c)
            call StartSpellUnit2(c)
            call SetUnitAnimationByIndex(c, 13)
            call SaveInteger(hs, GetHandleId(c), SH_SHIKI_SPELL_PAUSE, 1)
            call SetUnitTimeScale(c, 0.25 * 0.21 / DarkShikiE_Windup) // 09.12: анимация растянута под задержку
            set a = GAngle(c, td)
            call BlzSetUnitFacingEx(c, a * bj_RADTODEG)
            set k = GetRandomInt(1, 2)
            if k == 1 then
                call MakeSound("war3mapimported\\Hero_DarkShiki_E01")
            elseif k == 2 then
                call MakeSound("war3mapimported\\Hero_DarkShiki_E02")
            endif
            if MUI_DarkShikiE == 0 then
                call DarkShikiTick_On(2)
            endif
        endmethod
    endstruct

    // Invulnerability: this spell contains a StartSpellUnit/Avul phase.
    private struct DarkShikiR_KS
        private static integer array m_DarkShikiR
        private static integer MUI_DarkShikiR = -1
        unit c
        real x
        real y
        real r2
        integer k
        integer k2
        integer k3
        real r3
        real r4
        real r5
        real fly
        real r6
        group g
        group g2
        unit u
        real dmg
        integer check
        integer check2
        real aoe
        real move
        real r
        real a
        real rmax
        static method Loop_DarkShikiR takes nothing returns nothing
            local integer this
            local integer i = 0
            local real rand1 = 0
            local real rand2 = 0
            local real rand3 = 0
            loop
                exitwhen i > MUI_DarkShikiR
                set this = m_DarkShikiR[i]
                if SpellBoolCaster(c) and r <= rmax then
                    set r = r + 0.03
                    set r = RoundReal(r, 3)
                    if check == 0 then
                        call SaveInteger(hs, GetHandleId(c), SH_SHIKI_SPELL_PAUSE, 1)
                        call DebugUnit(c)
                        set r3 = 0.21
                        if r < r3 then
                            set fly = 15
                        endif
                        if r == r3 then
                            call SetUnitTimeScale(c, 1)
                            set fly = GetUnitFlyHeight(c) / ((rmax - r) / 0.03)
                            set r5 = 0
                        endif
                        if r >= r3 then
                            call SetUnitTimeScale(c, 1)
                            set r6 = 0.01
                            call SetFly(c, GetUnitFlyHeight(c) - fly)
                            set k2 = 23
                            set r4 = 1.5
                        else
                            call SetFly(c, GetUnitFlyHeight(c) + fly)
                            set r6 = 0.03
                            call SetUnitTimeScale(c, 3)
                            set k2 = 22
                            set r4 = 6
                        endif
                        if r == 0.45 then
                            call DestroyEffect(EffectSpawn("war3mapimported\\wos_Nanaya2Skill06Dred.mdl", x, y, 0, 1, 1.95, 195))
                            call DestroyEffect(EffectSpawn("war3mapimported\\wos_FireFlyW-SFX-1red.mdl", x, y, 0, 1, 2.5, 1))
                        endif
                        if r <= 0.45 then
                            call ShikiClone(c, k2, r5, r4)
                            set r5 = r5 + r6
                            call MoveUnit(c, move, a)
                            call ShikiClone(c, k2, r5, r4)
                            set r5 = r5 + r6
                        else
                            set check = 1
                            set rmax = RMaxBJ(0.3, DarkShikiR_Hits * DarkShikiR_HitInterval + 0.06) // 09.12: room for all hits (+запас на округление)
                            set r = 0
                            set r2 = 10
                            set k3 = 0
                    call SetFly(c, 0)
                            call MakeSound("war3mapimported\\Hero_DarkShiki_R3")      
                        endif
                    elseif check == 1 then
                     call DebugUnit(c)
                        if r3 > 0.0 then
                            set k = 0
                            loop
                                exitwhen k == 3
                                set rand1 = GetRandomReal(100, 600)
                                set rand3 = GetRandomReal(100, 450)
                                set rand2 = GetRandomReal(0, 360) * bj_DEGTORAD
                                call DecorRemove(c, x, y, 600, 50)
                                call DestroyEffect(EffectSpawn("war3mapimported\\wos_Satsu-WWSFX-1.mdl", x + rand1 * Cos(rand2), y + rand1 * Sin(rand2), GetRandomReal(0, 359), 1, 6, rand3))
                                set k = k + 1
                            endloop
                            set k = 0
                            set r3 = 0
                        else
                            set r3 = r3 + 0.03
                        endif
                        // 09.12: R deals its damage as DarkShikiR_Hits fast hits (dmg / hits each) to every enemy in the area;
                        // the passive mark is applied once per cast, to the first hero hit (check2).
                        if r2 >= DarkShikiR_HitInterval - 0.031 and k3 < DarkShikiR_Hits then // r2 grows only on ticks without a hit
                            set r2 = 0
                            set k3 = k3 + 1
                            call GroupClear( g )
                            call GroupEnumUnitsInRange( g , x, y , aoe , NoDecor_Cond)
                            loop
                                set u = FirstOfGroup( g )
                                exitwhen u == null
                                if SpellBool( u ) and IsUnitEnemy( u , GetOwningPlayer( c )) then
                                    if DarkShikiAbilityHit(c, u, dmg / I2R(IMaxBJ(1, DarkShikiR_Hits)), 'A09H', check2 == 0) then
                                        set check2 = 1
                                    endif
                                    if IsUnitInGroup(u, g2) == false then
                                        call GroupAddUnit(g2, u)
                                        call DestroyEffect( EffectSpawn("war3mapimported\\wos_A_[doft]hero_skeletonking_n2s_e_star.mdx", x, y, a * bj_RADTODEG, 0.35, 3, 145))
                                    else
                                        call DestroyEffect( EffectSpawn("war3mapimported\\wos_A_[doft]hero_skeletonking_n2s_e_star.mdx", GetUnitX(u), GetUnitY(u), GetRandomReal(0, 359), 0.35, 1.5, 100))
                                    endif
                                endif
                                call GroupRemoveUnit( g , u )
                            endloop
                            set u = null
                        else
                            set r2 = r2 + 0.03
                        endif
                    endif
                else
                    // 09.12: страховка — если серия оборвалась раньше, недобитые удары R наносятся разом
                    if check == 1 and k3 < DarkShikiR_Hits and GetUnitTypeId(c) != 0 and GetWidgetLife(c) > 0.405 then
                        call GroupClear( g )
                        call GroupEnumUnitsInRange( g , x, y , aoe , NoDecor_Cond)
                        loop
                            set u = FirstOfGroup( g )
                            exitwhen u == null
                            if SpellBool( u ) and IsUnitEnemy( u , GetOwningPlayer( c )) then
                                call DarkShikiAbilityHit(c, u, dmg * I2R(DarkShikiR_Hits - k3) / I2R(IMaxBJ(1, DarkShikiR_Hits)), 'A09H', check2 == 0)
                            endif
                            call GroupRemoveUnit( g , u )
                        endloop
                        set u = null
                        set k3 = DarkShikiR_Hits
                    endif
                    call SetFly(c, 0)
                            call StopSpellUnit(c)
                        call SaveInteger(hs, GetHandleId(c), SH_SHIKI_SPELL_PAUSE, 0)
                    if check == 0 then
                        call SaveInteger(hs, GetHandleId(c), SH_SHIKI_SPELL_PAUSE, 0)
                    call StopSpellUnit(c)
                    endif                    
                    call SetUnitTimeScale( c , 1)
                    call DestroyGroup(g)
                    call DestroyGroup(g2)
                    set g = null
                    set g2 = null
                    set u = null
                    set c = null
                    set m_DarkShikiR[i] = m_DarkShikiR[ MUI_DarkShikiR]
                    set MUI_DarkShikiR = MUI_DarkShikiR - 1
                    set i = i - 1 // revisit: the moved instance must not skip this tick
                    if MUI_DarkShikiR == -1 then
                        call DarkShikiTick_Off(3)
                    endif
                    call deallocate(this)
                endif
                set i = i + 1
            endloop
        endmethod
        public static method DarkShikiR_Start takes unit NewC, real NewX, real NewY returns nothing
            local thistype this = thistype.create( )
            set MUI_DarkShikiR = MUI_DarkShikiR + 1
            set m_DarkShikiR[ MUI_DarkShikiR] = this
            set c = NewC
            set r = 0
            set x = NewX
            set y = NewY
            set check = 0
            set check2 = 0
            set k2 = GetPlayerId(GetOwningPlayer(c))
            set g = CreateGroup()
            set k3 = 0
            set g2 = CreateGroup()
            call SaveInteger(hs, GetHandleId(c), SH_SHIKI_SPELL_PAUSE, 1)
            set dmg = GetHeroAgi( c , true) * ( DarkShikiR_DamageAgiBase + ( DarkShikiR_DamageAgiStep * ( GetUnitAbilityLevel( c , DarkShikiR_ID) - 1 ) ) )
            set r2 = 0
            set aoe = DarkShikiR_DamageAoe
            call StartSpellUnit(c)
            call SetUnitAnimationByIndex(c, 22)
            call SetUnitTimeScale(c, 3)
            set a = GAngle2(c, x,y)
            call BlzSetUnitFacingEx(c, a * bj_RADTODEG)
            set move = ( SR3(c, x,y) + 150) / 15
            if GetRandomInt(1, 2) == 1 then
                call MakeSound("war3mapimported\\Hero_DarkShiki_R01")
            else
                call MakeSound("war3mapimported\\Hero_DarkShiki_R02")
            endif
            call MakeSound("war3mapimported\\Hero_DarkShiki_G1")
            call VisionTimed(GetOwningPlayer(c),x,y, 1200, 2)
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_HakkeStart.mdx", x, y, 0, 1, 2.2, 5))
            set rmax = 0.9
            if MUI_DarkShikiR == 0 then
                call DarkShikiTick_On(3)
            endif
        endmethod
    endstruct

    private struct DarkShikiT_KS
        private static integer array m_DarkShikiT
        private static integer MUI_DarkShikiT = -1
        unit c
        unit td
        real x
        real y
        real r2
        real r5
        integer k2
        real dmg
        integer check
        real aoe 
        integer check2
        unit u 
        group g 
        real move
        real r
        real r3        
        real r4
        effect e
        effect e2
        real a
        real rmax
        static method Loop_DarkShikiT takes nothing returns nothing
            local integer this
            local integer check3 = 0
            local integer i = 0
            loop
                exitwhen i > MUI_DarkShikiT
                set this = m_DarkShikiT[i]
                if SpellBoolCaster(c) and r <= rmax then
                    set r = r + 0.03
                    set r = RoundReal(r, 3)
                    call SaveInteger(hs, GetHandleId(c), SH_SHIKI_SPELL_PAUSE, 1)
                    if r < DarkShikiT_Windup - 0.001 then // 09.12: DarkShikiT_Windup (было 0.21)
                    call DebugUnit2(c)
                    endif
                    if check == 0 then
                        if RAbsBJ(r - (DarkShikiT_Windup - 0.09)) < 0.001 then // нож появляется за 0.09 до вылета
                            call StopSpellUnit2(c)
                            call MakeSound("war3mapimported\\Hero_DarkShiki_T1")
                            set e = EffectSpawn("war3mapimported\\wos_mh_nanaya_xd.mdl", GetUnitX(c) + DarkShikiT_ProjectileOffset * Cos(a), GetUnitY(c) + DarkShikiT_ProjectileOffset * Sin(a), a * bj_RADTODEG, 1, 2, 195)
                            set e2 = EffectSpawn("war3mapimported\\wos_redstart2.mdl", GetUnitX(c) + DarkShikiT_ProjectileOffset * Cos(a), GetUnitY(c) + DarkShikiT_ProjectileOffset * Sin(a), a * bj_RADTODEG, 1.5, 0.85, 195)
                        endif
                        if r > DarkShikiT_Windup + 0.001 then
                             call MoveEff2(e, move, a)
                             call MoveEff2(e2, move, a)
                            set r3 = r3 + move
                            if r3 >= r4 then
                            set r = 9999
                            endif
                            set x = GetEffX(e)
                            set y = GetEffY(e)
                             if r5> 0.03 then 
                             set r5 = 0
                             call VisionTimed(GetOwningPlayer(c),x,y,450,2)
                             else                             
                             set r5 = r5 + 0.03
                             endif   
                            call GroupClear( g )
                            call GroupEnumUnitsInRange( g , x, y , aoe , NoDecor_Cond)
                            loop
                                set u = FirstOfGroup( g )
                                exitwhen u == null or check3 == 1
                                if SpellBool( u ) and IsUnitEnemy( u , GetOwningPlayer( c ))  then
                                   set check3 = 1
                                   set x = GetUnitX(u)
                                   set y = GetUnitY(u)
                                   call BlzSetSpecialEffectYaw(e,GAngle5(e,x,y))
                                call BlzSetSpecialEffectPosition(e, x, y, 185)
                                call DestroyEffect(EffectSpawn("war3mapimported\\wos_111.mdl", GetUnitX(c), GetUnitY(c), GetRandomReal(0, 359), 1, 2.5, 0))
                                call BlinkEff(c)
                                call StartSpellUnit2(c)
                                call SetUnitPosition(c, x, y)
                                call SetUnitAnimationByIndex(c, 32)
                                call ColorEffDummy3(e, 0, 255, 255, 255, 0.4)
                                call DestroyEffect(e2)
                                call SetUnitFacing(c, a * bj_RADTODEG)
                                set td = u 
                                call MakeSound("war3mapimported\\Hero_DarkShiki_T3")
                                    call MakeSound("war3mapimported\\Hero_DarkShiki_T02")
                                call DestroyEffect(EffectSpawn("war3mapimported\\wos_Satsu-ESFX-4.mdl", x, y, a * bj_RADTODEG + 90, 1, 2.25, 210))
                                set check = 1
                                call SetUnitTimeScale(c, 1.5)
                                set r = 0
                                set rmax = 0.36
                                call MUE(c, 150, rmax, a)
                                endif
                                call GroupRemoveUnit( g , u )
                            endloop
                            set u = null
                        endif
                    elseif check == 1 then
                    set x = GetUnitX(td)
                        set y = GetUnitY(td)   
                        if r == 0.12 then
                            call DestroyEffect(EffectSpawn("war3mapimported\\wos_Satsu-Hit-red.mdl", x, y, a * bj_RADTODEG, 1, 3.25, 200))
                        endif
                        if r == rmax then
                            call DecorRemove(c, GetUnitX(c), GetUnitY(td), 350, 50)
                            call DestroyEffect( EffectSpawn("war3mapimported\\wos_A_[doft]hero_skeletonking_n2s_e_star.mdx", x, y, a * bj_RADTODEG, 0.35, 3, 145))
                            call DestroyEffect( EffectSpawn("war3mapimported\\wos_bloodex-special-23.mdx", x, y, a * bj_RADTODEG, 2, 3, 145))
                            call DestroyEffect(EffectSpawn("war3mapimported\\wos_Satsu-RSFX-4.mdl", x, y, a * bj_RADTODEG + 90, 0.5, 2, 1))
                            call DestroyEffect(EffectSpawn("war3mapimported\\wos_yz-leimitx13.mdl", x, y, a * bj_RADTODEG + 90, 2.5, 3, 1))
                            call DestroyEffect(EffectSpawn("war3mapimported\\wos_AZ_TS_TZRed.mdl", x, y, a * bj_RADTODEG + 90, 2.5, 2, 1))
                            call MakeSound("war3mapimported\\Hero_DarkShiki_T4")
                            set k2 = 0
                            if GetUnitAbilityLevel(td, 'Avul') > 0 then
                                set k2 = 1
                            //    call UnitRemoveAbility(td, 'Avul')
                            endif
                            if DarkShikiAbilityHit(c, td, dmg, 'A09I', check2 == 0) then
                                set check2 = 1
                            endif
                           // call StunUnit(c, td, DarkShikiT_Stun)
                            if k2 == 1 then
                               // call UnitAddAbility(td, 'Avul')
                            endif
                        endif
                    endif
                else
                    call SaveInteger(hs, GetHandleId(c), SH_SHIKI_SPELL_PAUSE, 0)
                    if check == 0 then
                        call ColorEffDummy3(e, 0, 255, 255, 255, 0.12)
                        call DestroyEffect(e2)
                    else
                      
                    endif
                    call DestroyGroup(g)
                    call StopSpellUnit2(c)
                    call SetUnitTimeScale( c , 1)
                    set e = null
                    set e2 = null
                    set c = null
                    set td = null
                    set g = null
                    set m_DarkShikiT[i] = m_DarkShikiT[ MUI_DarkShikiT]
                    set MUI_DarkShikiT = MUI_DarkShikiT - 1
                    set i = i - 1 // revisit: the moved instance must not skip this tick
                    if MUI_DarkShikiT == -1 then
                        call DarkShikiTick_Off(4)
                    endif
                    call deallocate(this)
                endif
                set i = i + 1
            endloop
        endmethod
        public static method DarkShikiT_Start takes unit NewC, real NewX,real NewY returns nothing
            local thistype this = thistype.create( )
            set MUI_DarkShikiT = MUI_DarkShikiT + 1
            set m_DarkShikiT[ MUI_DarkShikiT] = this
            set c = NewC
            set td = null
            set r = 0
            set x = NewX
            set y = NewY
            set r2 = 0
            set r3 = 0
            set r4 = DarkShikiT_Range
            set r5 = 0
            call StartSpellUnit2(c)
            set dmg = DarkShikiT_DamageAgiBase * GetHeroAgi(c, true)
            set move = 140
            set check = 0
            set aoe = DarkShikiT_AoE
            set k2 = 0
            set g = CreateGroup()
            set check2 = 0
            call SaveInteger(hs, GetHandleId(c), SH_SHIKI_SPELL_PAUSE, 1)
            set a = GAngle2(c, x,y)
            call BlzSetUnitFacingEx(c, a * bj_RADTODEG)
                set k2 = 1
                call MakeSound("war3mapimported\\Hero_DarkShiki_T01")
            call MakeSound("war3mapimported\\Hero_DarkShiki_T4")
           // call VisionTimed(GetOwningPlayer(c), GetUnitX(td), GetUnitY(td), 1200, 3)
            set rmax = 2.01 + (DarkShikiT_Windup - 0.21)
            call SetUnitAnimationByIndex(c, 1)
            call SetUnitTimeScale(c, 0.7 * 0.21 / DarkShikiT_Windup) // 09.12: каст медленнее
            if MUI_DarkShikiT == 0 then
                call DarkShikiTick_On(4)
            endif
        endmethod
    endstruct

    // Invulnerability: this spell contains a StartSpellUnit/Avul phase.
    private struct DarkShikiG_KS
        private static integer array m_DarkShikiG
        private static integer MUI_DarkShikiG = -1
        unit c
        real x
        real y
        real r2
        integer k2
        group g
        unit u
        real dmg
        integer check
        integer check2
        real aoe
        real r
        real a
        real rmax
        static method Loop_DarkShikiG takes nothing returns nothing
            local integer this
            local integer i = 0
            local real rand1 = 0
            local real rand2 = 0
            local real rand3 = 0
            loop
                exitwhen i > MUI_DarkShikiG
                set this = m_DarkShikiG[i]
                if SpellBoolCaster(c) and r <= rmax then
                    set r = r + 0.03
                    set r = RoundReal(r, 3)
                        call SaveInteger(hs, GetHandleId(c), SH_SHIKI_SPELL_PAUSE, 1)
                        call DebugUnit(c)
                    if RAbsBJ(r - rmax) < 0.001 then 
                    set x = GetUnitX(c)
                    set y = GetUnitY(c)
                    
                    call StopSpellUnit(c)
                    call DecorRemove(c,x,y,aoe,50)
                            call MakeSound("war3mapimported\\Hero_DarkShiki_R3")
                    call DestroyEffect(EffectSpawn("war3mapimported\\wos_Nanaya2Skill06Dred.mdl", x, y, 0, 1, 2.45, 75))
                        call DestroyEffect(EffectSpawn("war3mapimported\\wos_Satsu-RSFX-10.mdl", x, y, 0, 1, 3.15, 75))
                    call DestroyEffect(EffectSpawn("war3mapimported\\wos_AZ_TS_TZRed.mdl", x, y, a * bj_RADTODEG + 90, 1.5, 2.25, 4))
                    call DestroyEffect(EffectSpawn3("war3mapimported\\wos_az_jingzi_jiansheng01_e1_l2.mdl", x, y, a * bj_RADTODEG + 45, 0.65, 2, 45,-25))
                    call DestroyEffect(EffectSpawn3("war3mapimported\\wos_az_jingzi_jiansheng01_e1_l2.mdl", x, y, a * bj_RADTODEG - 45, 0.65, 2, 45,-25))
                    call GroupClear( g )
                            call GroupEnumUnitsInRange( g , x, y , aoe , NoDecor_Cond)
                            loop
                                set u = FirstOfGroup( g )
                                exitwhen u == null
                                if SpellBool( u ) and IsUnitEnemy( u , GetOwningPlayer( c ))  then
                                    if DarkShikiAbilityHit(c, u, dmg, 'A0CO', check2 == 0) then
                                        set check2 = 1
                                    endif
                                    call DestroyEffect( EffectSpawn("war3mapimported\\wos_A_[doft]hero_skeletonking_n2s_e_star.mdx", x, y, a * bj_RADTODEG, 0.35, 3, 145))
                                endif
                                call GroupRemoveUnit( g , u )
                            endloop
                            set u = null
                    endif
                else
                    call SetFly(c, 0)
                    if check == 0 then
                        call SaveInteger(hs, GetHandleId(c), SH_SHIKI_SPELL_PAUSE, 0)
                    endif
                    call StopSpellUnit(c)
                    call SetUnitTimeScale( c , 1)
                    call DestroyGroup(g)
                    set g = null
                    set u = null
                    set c = null
                    set m_DarkShikiG[i] = m_DarkShikiG[ MUI_DarkShikiG]
                    set MUI_DarkShikiG = MUI_DarkShikiG - 1
                    set i = i - 1 // revisit: the moved instance must not skip this tick
                    if MUI_DarkShikiG == -1 then
                        call DarkShikiTick_Off(5)
                    endif
                    call deallocate(this)
                endif
                set i = i + 1
            endloop
        endmethod
        public static method DarkShikiG_Start takes unit NewC returns nothing
            local thistype this = thistype.create( )
            set MUI_DarkShikiG = MUI_DarkShikiG + 1
            set m_DarkShikiG[ MUI_DarkShikiG] = this
            set c = NewC
            set r = 0
            set x = GetUnitX(c)
            set y = GetUnitY(c)
            set a = GetUnitFacing(c)*bj_DEGTORAD
            set check = 0
            set check2 = 0
            set k2 = GetPlayerId(GetOwningPlayer(c))
            set g = CreateGroup()
            call SaveInteger(hs, GetHandleId(c), SH_SHIKI_SPELL_PAUSE, 1)
            set dmg = GetHeroAgi( c , true) *  DarkShikiG_DamageAgiBase
            set r2 = 0
            set aoe = DarkShikiG_DamageAoe
            call StartSpellUnit(c)
            call SetUnitAnimationByIndex(c, 27)
            call SetUnitTimeScale(c, 3.2 * 0.27 / DarkShikiG_CastTime) // 09.12: анимация медленнее вместе с уроном
            call BlzSetUnitFacingEx(c, a * bj_RADTODEG)
                call MakeSound("war3mapimported\\Hero_DarkShiki_T")
            call MakeSound("war3mapimported\\Hero_DarkShiki_G1")
            call VisionTimed(GetOwningPlayer(c),x,y, 1200, 2)
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_HakkeStart.mdx", x, y, 0, 0.6, 1.25, 5))
            set rmax = DarkShikiG_CastTime
            if MUI_DarkShikiG == 0 then
                call DarkShikiTick_On(5)
            endif
        endmethod
     
    endstruct

    //----------------------------DarkShiki-----------------------------------------------
     /* Animations index:
    Base:
    0 - stand ready
    1 - strike to air from 0
    2 - air atk
    3 - E or R
    6 - atk to floor
    8 - move
    12 - otprig nazad
    13 - charge
    14 - atk
    21 - drugoi otprig c chargom
    22 - vverh prij
    23 - atk after 22
    24 - charge q
    31 - W or T
    32 - T
    33 - Q polet
    
     */ 

    function DarkShikiQ_Start takes unit c, real x, real y returns nothing
        call DarkShikiQ_KS.DarkShikiQ_Start( c, x, y )
    endfunction
    function DarkShikiQ2_Start takes unit c returns nothing
        call SaveInteger(hs, GetHandleId(c), SH_BACK_TO_POSITION, 1)
    endfunction
    function DarkShikiW_Start takes unit c, unit td returns nothing
        call DarkShikiW_KS.DarkShikiW_Start( c, td )
    endfunction
    function DarkShikiE_Start takes unit c, unit td returns nothing
        call DarkShikiE_KS.DarkShikiE_Start( c, td)
    endfunction
    function DarkShikiR_Start takes unit c, real x,real y returns nothing
        call DarkShikiR_KS.DarkShikiR_Start( c,x,y)
    endfunction
    function DarkShikiT_Start takes unit c, real x, real y returns nothing
        call DarkShikiT_KS.DarkShikiT_Start( c, x,y)
    endfunction
    function DarkShikiG_Start takes unit c returns nothing
        call DarkShikiG_KS.DarkShikiG_Start( c)
    endfunction
   

    private struct DarkShikiTick_Loop extends array
        static method Loop takes nothing returns nothing
            if DarkShikiTick_Active[0] then
                call DarkShikiPas_KS.Loop_DarkShikiPas()
            endif
            if DarkShikiTick_Active[1] then
                call DarkShikiQ_KS.Loop_DarkShikiQ()
            endif
            if DarkShikiTick_Active[2] then
                call DarkShikiE_KS.Loop_DarkShikiE()
            endif
            if DarkShikiTick_Active[3] then
                call DarkShikiR_KS.Loop_DarkShikiR()
            endif
            if DarkShikiTick_Active[4] then
                call DarkShikiT_KS.Loop_DarkShikiT()
            endif
            if DarkShikiTick_Active[5] then
                call DarkShikiG_KS.Loop_DarkShikiG()
            endif
        endmethod

        private static method onInit takes nothing returns nothing
            set DarkShikiTick_Callback = function thistype.Loop
        endmethod
    endstruct


    private struct DarkShikiTick05_Loop extends array
        static method Loop takes nothing returns nothing
            if DarkShikiTick05_Active[0] then
                call DarkShikiW_KS.Loop_DarkShikiW()
            endif
        endmethod

        private static method onInit takes nothing returns nothing
            set DarkShikiTick05_Callback = function thistype.Loop
        endmethod
    endstruct

    globals
        // Static ability ids: these keys are hashed once, after the ids are set.
        integer SH_DarkShiki_DARKSHIKIQ_ID = StringHash(I2S(DarkShikiQ_ID))
    endglobals

endlibrary

