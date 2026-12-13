library ChenSpells initializer InitChenSpells uses GearSystems, AAADest
    // =====================================================================================================
    // CH'EN (Arknights, Chi Xiao of Lungmen), TEST-герой. Ловкость, ближний бой.
    // Скилсет (06.12):
    //   Q Chi Xiao - Unsheath   W Sheathed Strike (с 25 ур. -> W2 Chi Xiao - Fleeting Night, + немота)
    //   E Ascending Strike      R Shadowless (с 25 ур. -> R2 Shadowless: Chase, + разрезы за врага)
    //   T Heavenly Sigh (дракон Chi Xiao, до 3 отскоков)
    //   F Percepting Heart (пассив: реген без урона, удар по регену -> 1 с защиты)
    //   G All-Seeing Eye (с 12 ур. часть урона атаки и W проходит через щиты)
    //
    // КАК ЧИТАТЬ ФАЙЛ (как Ricardo / Altair). Способность = struct с двумя главными методами:
    //   ChenQ.ChenQ_Start  каст: заполняет экземпляр, ставит в список, включает тик героя;
    //   ChenQ.ChenQ_Loop   тик 0.03 с: вся жизнь способности по времени (r == 0.15 — разрез на 0.15 с) и конец.
    // Воздушный выбор после E хранится на герое. ChenAir.update вызывается из того же тика.
    // Цепочка:  CastCheck.j -> ChenQ_Start (низ файла) -> ChenQ.ChenQ_Start
    //           таймер героя 0.03 (ChenTick) -> ChenTick_Loop -> ChenQ.ChenQ_Loop
    // Время r округляется RoundReal(r + 0.03, 2), поэтому сравнения r == 0.15 точные (кратно 0.03).
    // Справа от строк, где используются глобалы настроек, в комментарии написаны их значения.
    // GearSystems: MoveUnitSteered, GearAttackOnHit, PassiveCD_Start и общие часы HealRegenClock.
    // F проверяется в DmgSys перед обработкой щитов. G меняет долю пробития, не добавляет урона.
    // ChenTable: 0 регистрация, 1 ChenF, 2/3 формы W/R, 5 подброс, 6 конец защиты, 7 конец усиления G.
    // 8 — очередность G, 9 — ChenAir у Чэнь, 10 — захват подброса у цели.
    // =====================================================================================================
    globals
        // ==================== ТИК ГЕРОЯ ====================
        // Номера k: 1 ChenQ, 2 ChenW, 3 ChenE, 4 ChenLaunch (подброс врагов E), 5 ChenR, 6 ChenT, 7 ChenF (пока есть Чэнь).
        private timer ChenTick_Timer = CreateTimer()
        private boolean array ChenTick_Active
        private integer ChenTick_Users = 0
        private code ChenTick_Callback = null // задаёт ChenTick_Loop.onInit

        // ==================== COMMON ====================
        integer Chen_ID = 'H02P'
        hashtable ChenTable = InitHashtable() // публичный: читают DmgSys / CastCheck
        private group ChenGroup = CreateGroup() // общая группа перебора: заполняется и сразу опустошается
        group ChenHeroes = CreateGroup() // все зарегистрированные Чэнь

        private location ChenLoc = Location(0.0, 0.0) // высота земли под драконом T
        integer Chen_UpgradeLevel = 25 // с 25 ур.: W -> W2 Fleeting Night, R -> R2 Chase, F — иммунитет к контролю в защите
        integer Chen_TestForm = 0 // TEST (стрелки): 0 по уровню героя, 1 базовая форма, 2 улучшенная
        real Chen_Contact = 110.0 // дистанция удара рывка W

        // ==================== Q: Chi Xiao - Unsheath ====================
        integer ChenQ_ID = 'A1C7'
        real ChenQ_Flat = 40.0 // урон разреза: 40/60/80/100/120 + Ловкость x 1.0/1.35/1.7/2.05/2.4
        real ChenQ_FlatStep = 20.0
        real ChenQ_AgiBase = 1.0
        real ChenQ_AgiStep = 0.35
        real ChenQ_Range = 600.0
        real ChenQ_Step = 72.0
        real ChenQ_Width = 110.0
        real ChenQ_Decor = 15.0

        // ==================== W: Sheathed Strike / Chi Xiao - Fleeting Night ====================
        integer ChenW_ID = 'A1C8'
        integer ChenW2_ID = 'A1C9' // Chi Xiao - Fleeting Night (с 25 ур.)
        real ChenW_Flat = 50.0 // 50/75/100/125/150 + Ловкость x 1.2/1.6/2.0/2.4/2.8
        real ChenW_FlatStep = 25.0
        real ChenW_AgiBase = 1.2
        real ChenW_AgiStep = 0.4
        real ChenW_OnHitAtk = 1.0 // он-хит (предметы, G) как от атаки на 1.0 атаки (GearAttackOnHit)
        real ChenW_Stun = 1.0
        real ChenW2_Silence = 1.5
        real ChenW_DashStep = 72.0 // рывок за тик 0.03 (2400/с)
        real ChenW_DashTime = 0.84
        real ChenW_Range = 1000.0
        real Chen_RangeStep = 100.0
        real ChenW_Decor = 15.0

        // ==================== E: Ascending Strike ====================
        integer ChenE_ID = 'A1CA'
        real ChenE_Flat = 60.0 // 60/90/120/150/180 + Ловкость x 1.3/1.75/2.2/2.65/3.1
        real ChenE_FlatStep = 30.0
        real ChenE_AgiBase = 1.3
        real ChenE_AgiStep = 0.45
        real ChenE_Range = 900.0
        real ChenE_MinRange = 0.0
        real ChenE_DashStep = 78.0
        real ChenE_Width = 150.0 // задевает врагов в 150 от Чэнь (полоса 300)
        real ChenE_Stun = 1.35
        real ChenE_AirTime = 1.32
        real ChenE_Recovery = 0.06

        real ChenE_AirHeight = 280.0
        real ChenE_Decor = 15.0

        // ==================== R: Shadowless / Shadowless: Chase ====================
        integer ChenR_ID = 'A1CB'
        integer ChenR2_ID = 'A1CC' // Shadowless: Chase (с 25 ур.)
        real ChenR_Flat = 20.0 // за разрез: 20/30/40/50/60 + Ловкость x 0.35/0.45/0.55/0.65/0.75
        real ChenR_FlatStep = 10.0
        real ChenR_AgiBase = 0.35
        real ChenR_AgiStep = 0.1
        real ChenR_Aoe = 400.0
        real ChenR_Height = 84.0
        real ChenR_SlashSize = 2.05
        real ChenR_FieldHeight = 0.0
        real ChenR_Dash = 250.0 // рывок к центру области (не дальше 250)
        integer ChenR_Cuts = 8 // за 1.2 с
        real ChenR_Time = 1.2
        integer ChenR2_CutsPerEnemy = 2 // R2: +2 разреза за врага в области на старте, до 20, за 1.8 с
        integer ChenR2_MaxCuts = 20
        real ChenR2_Time = 1.8
        real ChenR_Offset = 90.0 // Чэнь появляется в 90 от цели разреза
        real ChenR_Decor = 10.0

        // ==================== T: Heavenly Sigh ====================
        integer ChenT_ID = 'A1CD'
        real ChenT_Flat = 250.0 // за попадание: 250 + Ловкость x 2.5 (магический)
        real ChenT_Agi = 2.5
        real ChenT_Aoe = 300.0
        real ChenT_Bounce = 700.0 // отскок к ближайшему другому врагу в 700; нет — снова в ту же цель
        integer ChenT_Bounces = 3 // 4 попадания
        real ChenT_Launch = 1.2
        real ChenT_CastEnd = 1.44
        real ChenT_Speed = 45.0 // дракон за тик (1500/с)
        real ChenT_BounceSpeed = 54.0 // отскоки (1800/с)
        real ChenT_Height = 83.0
        real ChenT_LegTime = 3.0 // полёт дольше — конец (цель недостижима)
        real ChenT_FlyThrough = 378.0
        real ChenT_ArcTime = 0.63
        real ChenT_ArcWidth = 364.0
        real ChenT_ArcHeight = 120.0
        real ChenT_DiveTime = 1.02
        real ChenT_DiveHeight = 650.0
        real ChenT_DiveWidth = 625.0
        real ChenT_WakePeriod = 0.12
        real ChenT_EmpowerTime = 10.0
        real ChenT_Decor = 20.0

        // ==================== F: Percepting Heart ====================
        integer ChenF_ID = 'A1CE'
        integer ChenF_RegenSpell_ID = 'A1CG' // даммик Ablo -> бафф B09E (иконка регена, 600 с)
        integer ChenF_RegenBuff_ID = 'B09E'
        integer ChenF_GuardSpell_ID = 'A1CH' // даммик Ablo -> бафф B09F (1 с)
        integer ChenF_GuardBuff_ID = 'B09F'
        real ChenF_Wait = 6.0 // без урона 6 с (с 12 ур.: 5, с 25 ур.: 4) -> реген
        real ChenF_Wait12 = 5.0
        real ChenF_Wait25 = 4.0
        integer ChenF_Level12 = 12
        real ChenF_RegenMax = 0.01 // в секунду: 1% макс. HP + 6% потерянного HP
        real ChenF_RegenMissing = 0.06
        real ChenF_Guard = 1.0 // защита после удара по регену

        // ==================== G: All-Seeing Eye ====================
        integer ChenG_ID = 'A1CF'
        integer ChenG_Level = 12
        real ChenG_Pierce = 0.30
        real ChenG_Empowered = 0.60
        real ChenG_HitHeight = 40.0

        // Воздушные продолжения. W расходует обычный откат, Q2 и воздушная R — собственные.
        integer ChenQ2_ID = 'AqC2'
        integer ChenQ3_ID = 'AqC3'
        real ChenQ3_Agi = 2.0
        integer ChenQ3_Ticks = 4
        real ChenAir_EchoSpeed = 0.70
        integer ChenAirW_ID = 'AwC3'
        integer ChenAirR_ID = 'ArC3'
        real ChenAir_Window = 0.50
        real ChenAir_Height = 345.0
        real ChenAir_KickFlat = 65.0
        real ChenAir_KickAgi = 1.1
        real ChenAir_WTime = 1.20
        real ChenAir_WHeight = 390.0
        real ChenAir_QFactor = 0.24
        real ChenAir_RFactor = 1.55
        real ChenAir_Range = 320.0
        integer ChenAir_PassTicks = 5
        integer ChenAir_Passes = 6
        real ChenT_RangeBonus = 250.0
        real ChenT_EMult = 1.25
        real ChenT_AirMult = 1.15
        real ChenT_Push = 66.0
        real ChenT_OrbitScale = 2.0
        real ChenT_FlightScale = 1.50
        private integer array ChenShakeTicks
        private integer ChenShakeCount = 0
    endglobals

    // ==================== ТИК ГЕРОЯ: включить / выключить способность k ====================
    private function ChenF_WaitFor takes unit c returns real
        if GetHeroLevel(c) >= Chen_UpgradeLevel then
            return ChenF_Wait25
        elseif GetHeroLevel(c) >= ChenF_Level12 then
            return ChenF_Wait12
        endif
        return ChenF_Wait
    endfunction

    private function Chen_MoveFX takes effect e, real x, real y, real z, real angle returns nothing
        call MoveLocation(ChenLoc, x, y)
        call BlzSetSpecialEffectPosition(e, x, y, GetLocationZ(ChenLoc) + z)
        call BlzSetSpecialEffectYaw(e, angle)
    endfunction

    private function ChenTick_On takes integer k returns nothing
        if not ChenTick_Active[k] then
            set ChenTick_Active[k] = true
            set ChenTick_Users = ChenTick_Users + 1
            if ChenTick_Users == 1 then
                call TimerStart(ChenTick_Timer, 0.03, true, ChenTick_Callback)
            endif
        endif
    endfunction

    private function ChenTick_Off takes integer k returns nothing
        if ChenTick_Active[k] then
            set ChenTick_Active[k] = false
            set ChenTick_Users = ChenTick_Users - 1
            if ChenTick_Users <= 0 then
                set ChenTick_Users = 0
                call PauseTimer(ChenTick_Timer)
            endif
        endif
    endfunction

    // ==================== ФОРМА: W/W2 и R/R2 ====================
    // W2/R2 добавлены заранее и спрятаны (SetPlayerAbilityAvailable — флаг, повтор безопасен; BlzUnitHideAbility нельзя).
    // Улучшенная форма: уровень героя >= 25 (TEST: стрелка вверх — всегда, вниз — никогда). Неизученная W/R не меняется.
    // Уровни W2/R2 = уровни W/R; при смене формы оставшийся КД переходит на новую кнопку.
    // Зовут: Chen_Register, ChenF_Loop (сменился уровень героя / W / R), TEST-стрелки.
    function Chen_UpdateAbilities takes unit hero returns nothing
        local integer h = GetHandleId(hero)
        local player p = GetOwningPlayer(hero)
        local boolean up = Chen_TestForm == 2 or (Chen_TestForm == 0 and GetHeroLevel(hero) >= Chen_UpgradeLevel) // 25
        local boolean upW = up and GetUnitAbilityLevel(hero, ChenW_ID) > 0
        local boolean upR = up and GetUnitAbilityLevel(hero, ChenR_ID) > 0
        local real cd
        if LoadInteger(ChenTable, h, 9) != 0 then
            return
        endif
        call SetUnitAbilityLevel(hero, ChenQ2_ID, IMaxBJ(1, GetUnitAbilityLevel(hero, ChenQ_ID)))
        call SetUnitAbilityLevel(hero, ChenQ3_ID, IMaxBJ(1, GetUnitAbilityLevel(hero, ChenQ_ID)))
        call SetUnitAbilityLevel(hero, ChenAirW_ID, IMaxBJ(1, GetUnitAbilityLevel(hero, ChenW_ID)))
        call SetUnitAbilityLevel(hero, ChenAirR_ID, IMaxBJ(1, GetUnitAbilityLevel(hero, ChenR_ID)))
        if GetUnitAbilityLevel(hero, ChenW2_ID) == 0 then
            call UnitAddAbility(hero, ChenW2_ID)
            call UnitMakeAbilityPermanent(hero, true, ChenW2_ID)
            call SetPlayerAbilityAvailable(p, ChenW2_ID, false)
        endif
        if GetUnitAbilityLevel(hero, ChenR2_ID) == 0 then
            call UnitAddAbility(hero, ChenR2_ID)
            call UnitMakeAbilityPermanent(hero, true, ChenR2_ID)
            call SetPlayerAbilityAvailable(p, ChenR2_ID, false)
        endif
        call SetUnitAbilityLevel(hero, ChenW2_ID, IMaxBJ(1, GetUnitAbilityLevel(hero, ChenW_ID)))
        call SetUnitAbilityLevel(hero, ChenR2_ID, IMaxBJ(1, GetUnitAbilityLevel(hero, ChenR_ID)))
        // W <-> W2
        if upW != LoadBoolean(ChenTable, h, 2) then
            call SaveBoolean(ChenTable, h, 2, upW)
            if upW then
                set cd = BlzGetUnitAbilityCooldownRemaining(hero, ChenW_ID)
                call SetPlayerAbilityAvailable(p, ChenW_ID, false)
                call SetPlayerAbilityAvailable(p, ChenW2_ID, true)
                if cd > 0.0 then
                    call BlzStartUnitAbilityCooldown(hero, ChenW2_ID, cd)
                endif
            else
                set cd = BlzGetUnitAbilityCooldownRemaining(hero, ChenW2_ID)
                call SetPlayerAbilityAvailable(p, ChenW2_ID, false)
                call SetPlayerAbilityAvailable(p, ChenW_ID, true)
                if cd > 0.0 then
                    call BlzStartUnitAbilityCooldown(hero, ChenW_ID, cd)
                endif
            endif
        endif
        // R <-> R2
        if upR != LoadBoolean(ChenTable, h, 3) then
            call SaveBoolean(ChenTable, h, 3, upR)
            if upR then
                set cd = BlzGetUnitAbilityCooldownRemaining(hero, ChenR_ID)
                call SetPlayerAbilityAvailable(p, ChenR_ID, false)
                call SetPlayerAbilityAvailable(p, ChenR2_ID, true)
                if cd > 0.0 then
                    call BlzStartUnitAbilityCooldown(hero, ChenR2_ID, cd)
                endif
            else
                set cd = BlzGetUnitAbilityCooldownRemaining(hero, ChenR2_ID)
                call SetPlayerAbilityAvailable(p, ChenR2_ID, false)
                call SetPlayerAbilityAvailable(p, ChenR_ID, true)
                if cd > 0.0 then
                    call BlzStartUnitAbilityCooldown(hero, ChenR_ID, cd)
                endif
            endif
        endif
        set p = null
    endfunction

    // ==================== E: подброс врага ====================
    // Враг на пути E взлетает по параболе (280 за 1.32 с) — SetFly; стан даёт сам E. Повторный подброс — заново (тот же экземпляр).
    private function Chen_Boosted takes unit c returns boolean
        return LoadReal(ChenTable, GetHandleId(c), 7) > TimerGetElapsed(HealRegenClock)
    endfunction

    private function Chen_BoostRanges takes unit c, real extra returns nothing
        local integer k = 0
        loop
            exitwhen k >= 5
            call BlzSetAbilityRealLevelField(BlzGetUnitAbility(c, ChenW_ID), ABILITY_RLF_CAST_RANGE, k, ChenW_Range + k*Chen_RangeStep + extra)
            call BlzSetAbilityRealLevelField(BlzGetUnitAbility(c, ChenW2_ID), ABILITY_RLF_CAST_RANGE, k, ChenW_Range + k*Chen_RangeStep + extra)
            call BlzSetAbilityRealLevelField(BlzGetUnitAbility(c, ChenE_ID), ABILITY_RLF_CAST_RANGE, k, ChenE_Range + k*Chen_RangeStep + extra)
            set k = k + 1
        endloop
    endfunction

    private function Chen_Place takes unit c, unit td, real angle, real dist returns nothing
        local real x = GetUnitX(td) + dist*Cos(angle)
        local real y = GetUnitY(td) + dist*Sin(angle)
        if PathableCheck(x, y) then
            call SetUnitX(c, x)
            call SetUnitY(c, y)
        endif
    endfunction

    private function Chen_Slice takes integer n returns nothing
        if n == 0 then
            call MakeSoundVolume("war3mapImported\\wos_CX3_Slice1", 93)
        elseif n == 1 then
            call MakeSoundVolume("war3mapImported\\wos_CX3_Slice2", 89)
        else
            call MakeSoundVolume("war3mapImported\\wos_CX3_Slice3", 97)
        endif
    endfunction

    // Короткие рывки сразу показывают дракона в полёте, минуя разгон Birth.
    private function Chen_Dragon takes unit c, real a, real z returns effect
        local effect spirit = EffectSpawn("war3mapImported\\wos_CX3_T_Dragon.mdx", GetUnitX(c), GetUnitY(c), a*bj_RADTODEG, 1.16, 1.91, z)
        call BlzPlaySpecialEffect(spirit, ANIM_TYPE_STAND)
        return spirit
    endfunction

    private function Chen_Arc takes unit target, real angle, real scale, boolean blue returns nothing
        local real z = GetUnitFlyHeight(target) + 112.0
        if blue then
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_slashbluekojiro.mdx", GetUnitX(target), GetUnitY(target), angle*bj_RADTODEG + 90.0, ChenAir_EchoSpeed, scale, z))
        else
            call DestroyEffect(EffectSpawnColor3("war3mapImported\\wos_animeslashfinalanother.mdx", GetUnitX(target), GetUnitY(target), angle*bj_RADTODEG + 60.0, ChenAir_EchoSpeed, scale, z, -32.0, 255, 183, 151, 199))
        endif
    endfunction

    private function Chen_Cut takes unit c, unit td, real angle, real scale, integer index, boolean boosted returns nothing
        local integer n = ModuloInteger(index, 3)
        local integer pick = GetRandomInt(0, 4)
        local string path = "war3mapImported\\wos_CX3_R_Split.mdx"
        if pick == 1 then
            set path = "war3mapImported\\wos_CX3_R_Plume.mdx"
        elseif pick == 2 then
            set path = "war3mapImported\\wos_CX3_R_Reap.mdx"
        elseif pick == 3 then
            set path = "war3mapImported\\wos_CX3_R_SlashB.mdx"
        elseif pick == 4 then
            set path = "war3mapImported\\wos_CX3_R_Fork.mdx"
        endif
        if n == 0 then
            call SetUnitAnimationByIndex(c, 15)
        else
            call SetUnitAnimationByIndex(c, 7 + n)
        endif
        call Chen_Slice(n)
        if boosted then
            set scale = scale*1.22
            call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_CX3_T_BiteC.mdx", td, "chest"))
        endif
        if n == 0 then
            call Chen_Arc(td, angle, scale*0.83, true)
        elseif n == 1 then
            call Chen_Arc(td, angle, scale, false)
        else
            call DestroyEffect(EffectSpawn(path, GetUnitX(td), GetUnitY(td), angle*bj_RADTODEG + GetRandomReal(-32.0, 32.0), ChenAir_EchoSpeed, scale, GetUnitFlyHeight(td) + 56.0))
        endif
    endfunction

    private struct ChenLaunch
        private static integer array m_ChenLaunch
        private static integer MUI_ChenLaunch = -1
        unit u
        integer hid
        real r
        real base // высота полёта по умолчанию
        effect mark
        integer ownerId

        static method available takes unit caster, unit target, real lead returns boolean
            local thistype this = thistype(LoadInteger(ChenTable, GetHandleId(target), 5))
            return this != 0 and ownerId == GetHandleId(caster) and r + lead < ChenE_AirTime and SpellBool(target) and IsUnitEnemy(target, GetOwningPlayer(caster))
        endmethod


        static method land takes unit target returns nothing
            local thistype this = LoadInteger(ChenTable, GetHandleId(target), 5)
            if this != 0 then
                set r = ChenE_AirTime
                call SetFly(target, base)
            endif
        endmethod

        static method ChenLaunch_Loop takes nothing returns nothing
            local thistype this
            local integer i = 0
            local boolean finish
            loop
                exitwhen i > MUI_ChenLaunch
                set this = m_ChenLaunch[i]
                set finish = GetUnitTypeId(u) == 0
                if not finish and LoadInteger(ChenTable, hid, 10) == 0 then
                    set r = RoundReal(r + 0.03, 2)
                    if r >= ChenE_AirTime or IsUnitType(u, UNIT_TYPE_DEAD) then // 1.32
                        set finish = true
                    else
                        call SetFly(u, base + Parabola(ChenE_AirHeight, ChenE_AirTime, r)) // 280 за 1.32
                    endif
                endif
                if finish then
                    // КОНЕЦ: на землю.
                    if GetUnitTypeId(u) != 0 then
                        if not IsUnitType(u, UNIT_TYPE_DEAD) and r < ChenE_AirTime + 0.025 then
                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_E_LandingImpact.mdx", GetUnitX(u), GetUnitY(u), 0.0, 1.1, 0.96, 0))
                        endif
                        call SetFly(u, base)
                    endif
                    call DestroyEffect(mark)
                    set mark = null
                    call RemoveSavedInteger(ChenTable, hid, 5)
                    set u = null
                    set m_ChenLaunch[i] = m_ChenLaunch[MUI_ChenLaunch]
                    set MUI_ChenLaunch = MUI_ChenLaunch - 1
                    set i = i - 1
                    if MUI_ChenLaunch == -1 then
                        call ChenTick_Off(4)
                    endif
                    call this.destroy()
                endif
                set i = i + 1
            endloop
        endmethod

        static method ChenLaunch_Start takes unit caster, unit NewU returns nothing
            local thistype this = thistype(LoadInteger(ChenTable, GetHandleId(NewU), 5))
            if LoadInteger(ChenTable, GetHandleId(NewU), 10) != 0 then
                return
            endif
            if this != 0 then
                set r = 0.0 // уже в воздухе — подброс заново
                set ownerId = GetHandleId(caster)
                return
            endif
            set this = thistype.create()
            set MUI_ChenLaunch = MUI_ChenLaunch + 1
            set m_ChenLaunch[MUI_ChenLaunch] = this
            set u = NewU
            set ownerId = GetHandleId(caster)
            set hid = GetHandleId(u)
            set r = 0.0
            set base = GetUnitFlyHeight(u)
            set mark = AddSpecialEffectTarget("war3mapImported\\wos_CX3_E_AirborneMark.mdx", u, "origin")
            call SaveInteger(ChenTable, hid, 5, this)
            if MUI_ChenLaunch == 0 then
                call ChenTick_On(4)
            endif
        endmethod
    endstruct

    // E и повторный подброс открывают мгновенные команды на той же панели.
    // 0 — выбор после E, 1 — Q2, 2 — падение и окно W, 3 — подброс W,
    // 4 — воздушная R, 5 — приземление, 6 — обход целей Q3. По одному экземпляру на Чэнь.
    private struct ChenAir
        unit c
        unit td
        integer mode
        integer tick
        integer cuts
        real angle
        real z
        real home
        real height
        real side
        real nextAngle
        real power
        boolean bridgeUsed
        boolean locked
        boolean guarded
        boolean dragon
        effect twin
        boolean qrShown
        boolean wShown
        group roster
        integer qSlot
        real endX
        real endY

        private method buttons takes boolean qr, boolean bridge returns nothing
            local integer h = GetHandleId(c)
            local integer wid = ChenW_ID
            local integer rid = ChenR_ID
            if LoadBoolean(ChenTable, h, 2) then
                set wid = ChenW2_ID
            endif
            if LoadBoolean(ChenTable, h, 3) then
                set rid = ChenR2_ID
            endif
            set bridge = bridge and not bridgeUsed and GetUnitAbilityLevel(c, wid) > 0 and BlzGetUnitAbilityCooldownRemaining(c, wid) <= 0.0
            if qr != qrShown then
                set qrShown = qr
                if GetUnitAbilityLevel(c, ChenQ_ID) > 0 then
                    call BlzUnitHideAbility(c, ChenQ_ID, qr)
                    call BlzUnitHideAbility(c, qSlot, not qr)
                endif
                if GetUnitAbilityLevel(c, rid) > 0 then
                    call BlzUnitHideAbility(c, rid, qr)
                    call BlzUnitHideAbility(c, ChenAirR_ID, not qr)
                endif
            endif
            if bridge != wShown then
                set wShown = bridge
                call BlzUnitHideAbility(c, wid, bridge)
                call BlzUnitHideAbility(c, ChenAirW_ID, not bridge)
            endif
        endmethod

        private method drop takes unit target returns nothing
            if LoadInteger(ChenTable, GetHandleId(target), 10) == this then
                call RemoveSavedInteger(ChenTable, GetHandleId(target), 10)
                call GearStopSpellPause(target, true)
                call ChenLaunch.land(target)
            endif
            call GroupRemoveUnit(roster, target)
        endmethod

        // В списке только живые цели текущего E. Если осталась одна, вернуть Q2.
        private method refresh takes nothing returns nothing
            local integer k = BlzGroupGetSize(roster) - 1
            local unit target
            local integer slot = ChenQ2_ID
            local real best = 999999.0
            local boolean swapping
            set td = null
            loop
                exitwhen k < 0
                set target = BlzGroupUnitAt(roster, k)
                if not ChenLaunch.available(c, target, 0.0) or GearCCProtected(target) or LoadInteger(ChenTable, GetHandleId(target), 10) != 0 then
                    call GroupRemoveUnit(roster, target)
                elseif SR2(c, target) < best then
                    set td = target
                    set best = SR2(c, target)
                endif
                set k = k - 1
            endloop
            if BlzGroupGetSize(roster) >= 2 then
                set slot = ChenQ3_ID
            endif
            if slot != qSlot then
                set swapping = qrShown and GetUnitAbilityLevel(c, ChenQ_ID) > 0
                if swapping then
                    call BlzUnitHideAbility(c, qSlot, true)
                    call BlzUnitHideAbility(c, slot, false)
                endif
                set qSlot = slot
            endif
            set target = null
        endmethod

        private method sweep takes nothing returns nothing
            local integer k = BlzGroupGetSize(roster) - 1
            local unit target
            set mode = 6
            set locked = true
            call StartSpellUnit2(c)
            call SetUnitTimeScale(c, 2.85)
            call SetFly(c, z)
            set power = ChenQ3_Agi*GetHeroAgi(c, true)
            loop
                exitwhen k < 0
                set target = BlzGroupUnitAt(roster, k)
                call SaveInteger(ChenTable, GetHandleId(target), 10, this)
                call GearPauseSpellImmediate(target, true)
                call SetFly(target, z)
                set k = k - 1
            endloop
            set target = null
            if dragon then
                set twin = Chen_Dragon(c, angle, z + 90.0)
            endif
        endmethod

        private method release takes nothing returns nothing
            if locked then
                set locked = false
                if mode != 6 then
                    call GearStopSpellPause(td, true)
                endif
                call SetFly(c, home)
                if guarded then
                    call UnitRemoveAbility(td, 'Avul')
                    call StopSpellUnit(c)
                    set guarded = false
                else
                    call StopSpellUnit2(c)
                endif
            endif
            if twin != null then
                call DestroyEffect(twin)
                set twin = null
            endif
        endmethod

        private method finish takes nothing returns nothing
            local unit target
            if mode == 6 then
                loop
                    set target = FirstOfGroup(roster)
                    exitwhen target == null
                    call this.drop(target)
                endloop
            endif
            call DestroyGroup(roster)
            set roster = null
            call this.release()
            call this.buttons(false, false)
            call RemoveSavedInteger(ChenTable, GetHandleId(c), 9)
            if LoadInteger(ChenTable, GetHandleId(td), 10) == this then
                call RemoveSavedInteger(ChenTable, GetHandleId(td), 10)
                call ChenLaunch.land(td)
            endif
            if GetUnitTypeId(c) != 0 then
                call Chen_UpdateAbilities(c)
            endif
            set c = null
            set td = null
            call this.destroy()
        endmethod

        static method reset takes unit caster returns nothing
            local thistype this = LoadInteger(ChenTable, GetHandleId(caster), 9)
            if this != 0 then
                call this.finish()
            endif
        endmethod

        static method open takes unit caster, group struck returns nothing
            local integer k = BlzGroupGetSize(struck) - 1
            local unit target
            local thistype this
            if k < 0 or GetWidgetLife(caster) <= 0.405 then
                set target = null
                return
            endif
            set this = thistype.create()
            set c = caster
            set roster = CreateGroup()
            set endX = GetUnitX(c)
            set endY = GetUnitY(c)
            set qSlot = ChenQ2_ID
            loop
                exitwhen k < 0
                set target = BlzGroupUnitAt(struck, k)
                call GroupAddUnit(roster, target)
                set k = k - 1
            endloop
            set target = null
            set mode = 0
            set tick = 0
            set locked = false
            set guarded = false
            set bridgeUsed = false
            set qrShown = false
            set wShown = false
            set twin = null
            call this.refresh()
            if td == null then
                call DestroyGroup(roster)
                set roster = null
                set c = null
                call this.destroy()
                return
            endif
            call SaveInteger(ChenTable, GetHandleId(c), 9, this)
            call this.buttons(true, true)
        endmethod

        static method cast takes unit caster, integer id returns nothing
            local thistype this = LoadInteger(ChenTable, GetHandleId(caster), 9)
            local integer lvl
            local integer wid = ChenW_ID
            if this == 0 or locked or not SpellBool(td) or GearCCProtected(td) or not IsUnitEnemy(td, GetOwningPlayer(caster)) then
                call BlzEndUnitAbilityCooldown(caster, id)
                return
            endif
            if id == ChenAirW_ID then
                if not wShown or bridgeUsed or (mode != 0 and mode != 2) or tick*0.03 >= ChenAir_Window then
                    call BlzEndUnitAbilityCooldown(caster, id)
                    return
                endif
            elseif not qrShown or (mode != 0 and mode != 3) then
                call BlzEndUnitAbilityCooldown(caster, id)
                return
            endif
            if (id == ChenQ2_ID or id == ChenQ3_ID) and id != qSlot then
                call BlzEndUnitAbilityCooldown(caster, id)
                return
            endif
            if twin != null then
                call DestroyEffect(twin)
                set twin = null
            endif
            set dragon = Chen_Boosted(c)
            set home = GetUnitFlyHeight(c)
            set height = GetUnitFlyHeight(td)
            set z = RMaxBJ(ChenAir_Height, height)
            set angle = GAngle(c, td)
            set tick = 0
            set cuts = 0

            call this.buttons(false, false)
            call BlinkEff(c)
            if id == ChenQ3_ID then
                call this.sweep()
                return
            endif
            call SaveInteger(ChenTable, GetHandleId(td), 10, this)
            set qSlot = ChenQ2_ID
            if id == ChenAirW_ID then
                set bridgeUsed = true
                if LoadBoolean(ChenTable, GetHandleId(c), 2) then
                    set wid = ChenW2_ID
                endif
                set lvl = GetUnitAbilityLevel(c, wid)
                call BlzStartUnitAbilityCooldown(c, wid, BlzGetUnitAbilityCooldown(c, wid, lvl - 1))
                set mode = 3
                call BlzEndUnitAbilityCooldown(c, ChenAirW_ID)
                call Chen_Place(c, td, angle, -85.0)
                call BlzSetUnitFacingEx(c, angle*bj_RADTODEG)
                call SetUnitAnimationByIndex(c, 7)
                call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_E_AscendingStrike.mdx", GetUnitX(td), GetUnitY(td), angle*bj_RADTODEG, 1.45, 1.65, height))
                call MakeSoundVolume("war3mapImported\\wos_CX3_Kick", 106)
                call DamageSource(id)
                set power = ChenAir_KickFlat + ChenAir_KickAgi*GetHeroAgi(c, true)
                if dragon then
                    set power = power*ChenT_AirMult
                endif
                call dmgphys(c, td, power)
                if GetWidgetLife(td) > 0.405 then
                    call StunUnit(c, td, ChenAir_WTime)
                    call BlzEndUnitAbilityCooldown(c, ChenQ2_ID)
                    call this.buttons(true, false)
                    if dragon then
                        set twin = Chen_Dragon(c, angle, height + 80.0)
                        call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_CX3_T_BiteB.mdx", td, "chest"))
                    endif
                endif
                return
            endif
            set locked = true
            call GearPauseSpellImmediate(td, true)
            if id == ChenQ2_ID then
                set mode = 1
                set lvl = GetUnitAbilityLevel(c, ChenQ_ID)
                set power = (ChenQ_Flat + ChenQ_FlatStep*(lvl - 1) + GetHeroAgi(c, true)*(ChenQ_AgiBase + ChenQ_AgiStep*(lvl - 1)))*ChenAir_QFactor
                call StartSpellUnit2(c)
                call Chen_Place(c, td, angle, -105.0)
                call BlzSetUnitFacingEx(c, angle*bj_RADTODEG)
                call SetUnitTimeScale(c, 2.1)
            else
                set mode = 4
                set lvl = GetUnitAbilityLevel(c, ChenR_ID)
                set power = (ChenR_Flat + ChenR_FlatStep*(lvl - 1) + GetHeroAgi(c, true)*(ChenR_AgiBase + ChenR_AgiStep*(lvl - 1)))*ChenAir_RFactor
                set side = 1.0
                set guarded = UnitAddAbility(td, 'Avul')
                if not guarded then
                    set locked = false
                    call GearStopSpellPause(td, true)
                    call this.finish()
                    return
                endif
                call StartSpellUnit(c)
                call SetUnitTimeScale(c, 4.2)
                call MakeSound("war3mapImported\\Hero_Chen_R1")
            endif
            call SetFly(c, z)
            call SetFly(td, z)
            if dragon then
                set power = power*ChenT_AirMult
                set twin = Chen_Dragon(c, angle, z + 124.0)
            endif
        endmethod

        static method update takes unit caster returns nothing
            local thistype this = LoadInteger(ChenTable, GetHandleId(caster), 9)
            local integer frame
            local real t
            local real dist
            local real yaw
            if this == 0 then
                return
            endif
            if mode == 6 then
                if GetUnitTypeId(c) == 0 or GetWidgetLife(c) <= 0.405 then
                    call this.finish()
                    return
                endif
                set tick = tick + 1
                if ModuloInteger(tick - 1, ChenQ3_Ticks) == 0 then
                    set td = FirstOfGroup(roster)
                    if td == null then
                        call BlinkEff(c)
                        call SetUnitX(c, endX)
                        call SetUnitY(c, endY)
                        call this.finish()
                        call BlinkEff(caster)
                        return
                    endif
                    if SpellBool(td) and IsUnitEnemy(td, GetOwningPlayer(c)) and not GearCCProtected(td) then
                        set cuts = cuts + 1
                        set angle = GAngle(c, td)
                        call BlinkEff(c)
                        call Chen_Place(c, td, angle, 83.0)
                        call BlzSetUnitFacingEx(c, angle*bj_RADTODEG)
                        if twin != null then
                            call Chen_MoveFX(twin, GetUnitX(td) + 176.0*Cos(angle), GetUnitY(td) + 176.0*Sin(angle), z + 120.0, angle)
                        endif
                        call Chen_Cut(c, td, angle, 2.25, cuts, dragon)
                        call DamageSource(ChenQ3_ID)
                        call dmgphys(c, td, power)
                    endif
                    call this.drop(td)
                endif
                return
            endif
            if mode == 0 then
                call this.refresh()
            endif
            if GetUnitTypeId(c) == 0 or GetWidgetLife(c) <= 0.405 or GetUnitTypeId(td) == 0 or GetWidgetLife(td) <= 0.405 or not IsUnitEnemy(td, GetOwningPlayer(c)) then
                call this.finish()
                return
            endif
            set tick = tick + 1
            set t = tick*0.03
            if mode == 0 then
                if not ChenLaunch.available(c, td, 0.0) or LoadInteger(ChenTable, GetHandleId(td), 10) != 0 then
                    call this.finish()
                elseif t >= ChenAir_Window and wShown then
                    call this.buttons(true, false)
                endif
                return
            endif
            if mode == 3 then
                if t >= ChenAir_WTime or GearCCProtected(td) then
                    call this.finish()
                else
                    call SetFly(td, height*(1.0 - t/ChenAir_WTime) + Parabola(ChenAir_WHeight, ChenAir_WTime, t))
                    call MoveUnit(td, 5.0, angle)
                    if twin != null then
                        call Chen_MoveFX(twin, GetUnitX(td) + 162.0*Cos(angle + 5.2*t), GetUnitY(td) + 162.0*Sin(angle + 5.2*t), 75.0 + GetUnitFlyHeight(td), angle + 5.2*t + 1.57)
                    endif
                endif
                return
            endif
            if mode == 2 or mode == 5 then
                if tick <= 8 then
                    call SetFly(td, z*(1.0 - t*t/0.0576))
                    if mode == 2 then
                        call MoveUnit(td, 23.0, angle)
                    endif
                endif
                if tick == 8 then
                    call SetFly(td, 0.0)
                    call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_E_LandingImpact.mdx", GetUnitX(td), GetUnitY(td), 0.0, 1.1, 1.64, 0.0))
                    call MakeSoundVolume("war3mapImported\\wos_CX3_Kick", 86)
                endif
                if (tick >= 8 and (mode == 5 or bridgeUsed)) or t >= ChenAir_Window then
                    call this.finish()
                endif
                return
            endif
            if mode == 1 then
                call MoveUnit(td, 4.0, angle)
                call Chen_Place(c, td, angle, -105.0 + t*44.0)
                if twin != null then
                    call Chen_MoveFX(twin, GetUnitX(td) + 143.0*Cos(angle + t*6.28), GetUnitY(td) + 143.0*Sin(angle + t*6.28), z + 35.0, angle + t*6.28 + 1.57)
                endif
                if tick >= 2 and tick <= 27 and ModuloInteger(tick - 2, 6) == 0 then
                    set cuts = cuts + 1
                    call Chen_Cut(c, td, angle, 1.82, cuts, dragon)
                    call DamageSource(ChenQ2_ID)
                    call dmgphys(c, td, power)
                elseif tick == 29 then
                    call SetUnitAnimationByIndex(c, 7)
                elseif tick >= 33 then
                    call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_E_SkyCut.mdx", GetUnitX(td), GetUnitY(td), angle*bj_RADTODEG, 1.4, 1.88, z))
                    call MakeSoundVolume("war3mapImported\\wos_CX3_Kick", 109)
                    call DamageSource(ChenQ2_ID)
                    call dmgphys(c, td, power*2.0)
                    call this.release()
                    set mode = 2
                    set tick = 0
                    if GetWidgetLife(td) > 0.405 then
                        call StunUnit(c, td, ChenAir_Window)
                        call this.buttons(false, true)
                    endif
                endif
                return
            endif
            // Пять тиков на пересечение цели, контакт по центру пролёта.
            set frame = ModuloInteger(tick - 1, ChenAir_PassTicks)
            if frame == 0 then
                call BlinkEff(c)
                set side = -side
                set nextAngle = angle + side*GetRandomReal(0.85, 2.28)
                call BlzSetUnitFacingEx(c, nextAngle*bj_RADTODEG)
                call SetUnitAnimationByIndex(c, GetRandomInt(8, 9))
            endif
            set dist = ChenAir_Range*(2.0*I2R(frame)/(ChenAir_PassTicks - 1) - 1.0)
            if cuts == ChenAir_Passes and frame > 2 then
                set t = I2R(frame - 2)/(ChenAir_PassTicks - 3)
                set dist = 175.0*Sin(t*1.57)
                call SetFly(c, home + (z + 72.0 - home)*(1.0 - t*t))
            else
                call SetFly(c, z + 72.0*Sin(bj_PI*frame/(ChenAir_PassTicks - 1)))
            endif
            call Chen_Place(c, td, nextAngle, dist)
            if twin != null then
                call Chen_MoveFX(twin, GetUnitX(td) - dist*Cos(nextAngle), GetUnitY(td) - dist*Sin(nextAngle), z + 72.0, nextAngle + bj_PI)
            endif
            if frame == 2 then
                set cuts = cuts + 1
                set yaw = nextAngle*bj_RADTODEG
                call Chen_Cut(c, td, nextAngle, 2.5, cuts, dragon)
                call DestroyEffect(EffectSpawn("war3mapImported\\wos_whiteakihared.mdx", GetUnitX(td), GetUnitY(td), yaw, 2.0, 1.16, z + 55.0))
                call DestroyEffect(EffectSpawn4("war3mapImported\\wos_acg_bbb.mdx", GetUnitX(td), GetUnitY(td), yaw, 2.0, 1.02, z + 55.0, GetRandomReal(-35.0, -15.0)))
                // Пропускаем только собственный синхронный удар сквозь Avul.
                call UnitRemoveAbility(td, 'Avul')
                call DamageSource(ChenAirR_ID)
                call dmgphys(c, td, power)
                if GetWidgetLife(td) <= 0.405 then
                    call this.finish()
                    return
                endif
                call UnitAddAbility(td, 'Avul')
            endif
            if tick >= ChenAir_Passes*ChenAir_PassTicks then
                call this.release()
                set mode = 5
                set tick = 0
                call StunUnit(c, td, 0.30)
            endif
        endmethod
    endstruct

    // Q — первый вражеский герой на отрезке движения.
    private struct ChenQ
        private static integer array m_ChenQ
        private static integer MUI_ChenQ = -1
        unit c
        real left
        real angle
        real dmg
        effect trail
        effect twin
        group pierced

        private method strike takes unit victim returns nothing
            call GroupAddUnit(pierced, victim)
            call Chen_Arc(victim, angle, 2.13, false)
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_Q_SlashHit.mdx", GetUnitX(victim), GetUnitY(victim), angle*bj_RADTODEG, 0.88, 2.25, 71.0 + GetUnitFlyHeight(victim)))
            call DamageSource(ChenQ_ID)
            call dmgphys(c, victim, dmg)
        endmethod

        static method ChenQ_Loop takes nothing returns nothing
            local thistype this
            local integer i = 0
            local integer k
            local real x
            local real y
            local real step
            local real along
            local real side
            local real first
            local boolean finish
            local unit u
            local unit target
            local boolean sounded
            loop
                exitwhen i > MUI_ChenQ
                set this = m_ChenQ[i]
                set finish = GetUnitTypeId(c) == 0 or GetWidgetLife(c) <= 0.405
                if not finish then
                    set x = GetUnitX(c)
                    set y = GetUnitY(c)
                    set step = RMinBJ(left, ChenQ_Step)
                    set first = step + 1.0
                    set target = null
                    call GroupEnumUnitsInRange(ChenGroup, x, y, step + ChenQ_Width, null)
                    set k = BlzGroupGetSize(ChenGroup) - 1
                    loop
                        exitwhen k < 0
                        set u = BlzGroupUnitAt(ChenGroup, k)
                        if IsUnitType(u, UNIT_TYPE_HERO) and IsUnitEnemy(u, GetOwningPlayer(c)) and SpellBool(u) then
                            set along = (GetUnitX(u) - x)*Cos(angle) + (GetUnitY(u) - y)*Sin(angle)
                            set side = (GetUnitY(u) - y)*Cos(angle) - (GetUnitX(u) - x)*Sin(angle)
                            if along >= 0.0 and RAbsBJ(side) <= ChenQ_Width then
                                set along = along - SquareRoot(RMaxBJ(0.0, ChenQ_Width*ChenQ_Width - side*side))
                                if along <= step and along < first then
                                    set target = u
                                    set first = along
                                endif
                            endif
                        endif
                        set k = k - 1
                    endloop
                    set sounded = false
                    set step = RMaxBJ(0.0, RMinBJ(step, first))
                    if step > 0.0 then
                        call MoveUnitSteered(c, step, angle)
                    endif
                    set finish = SR3(c, x, y) + 0.5 < step
                    set left = left - step
                    call Chen_MoveFX(trail, GetUnitX(c) - 42.0*Cos(angle), GetUnitY(c) - 42.0*Sin(angle), 68.0, angle)
                    // Обычный юнит получает один удар до точки остановки, но не прерывает рывок.
                    set step = RMinBJ(step, SR3(c, x, y))
                    set k = BlzGroupGetSize(ChenGroup) - 1
                    loop
                        exitwhen k < 0
                        set u = BlzGroupUnitAt(ChenGroup, k)
                        if not IsUnitType(u, UNIT_TYPE_HERO) and not IsUnitType(u, UNIT_TYPE_STRUCTURE) and not IsUnitInGroup(u, pierced) and IsUnitEnemy(u, GetOwningPlayer(c)) and SpellBool(u) then
                            set along = (GetUnitX(u) - x)*Cos(angle) + (GetUnitY(u) - y)*Sin(angle)
                            if along >= 0.0 and (target == null or along <= first + ChenQ_Width) then
                                set along = RMinBJ(step, along)
                                if SR3(u, x + along*Cos(angle), y + along*Sin(angle)) <= ChenQ_Width then
                                    call this.strike(u)
                                    set sounded = true
                                endif
                            endif
                        endif
                        set k = k - 1
                    endloop
                    call GroupClear(ChenGroup)
                    if twin != null then
                        call Chen_MoveFX(twin, GetUnitX(c) + 155.0*Cos(angle), GetUnitY(c) + 155.0*Sin(angle), 148.0, angle)
                    endif
                    set finish = finish or left <= 0.1
                    if target != null and SR2(c, target) <= ChenQ_Width + 2.0 then
                        set finish = true
                        call this.strike(target)
                        set sounded = true
                        call DecorRemove(c, GetUnitX(target), GetUnitY(target), 200.0, ChenQ_Decor)
                    endif
                    if sounded then
                        call MakeSoundVolume("war3mapImported\\wos_CX3_Slice1", 103)
                    endif
                endif
                if finish then
                    call DestroyGroup(pierced)
                    set pierced = null
                    call DestroyEffect(trail)
                    set trail = null
                    if twin != null then
                        call DestroyEffect(twin)
                        set twin = null
                    endif
                    call StopSpellUnit(c)
                    set c = null
                    set m_ChenQ[i] = m_ChenQ[MUI_ChenQ]
                    set MUI_ChenQ = MUI_ChenQ - 1
                    set i = i - 1
                    if MUI_ChenQ == -1 then
                        call ChenTick_Off(1)
                    endif
                    call this.destroy()
                endif
                set i = i + 1
            endloop
            set target = null
            set u = null
        endmethod

        static method ChenQ_Start takes unit NewC, real NewX, real NewY returns nothing
            local thistype this = thistype.create()
            local integer lvl = IMaxBJ(1, GetUnitAbilityLevel(NewC, ChenQ_ID))
            set MUI_ChenQ = MUI_ChenQ + 1
            set m_ChenQ[MUI_ChenQ] = this
            set c = NewC
            set angle = GetUnitFacing(c)*bj_DEGTORAD
            set dmg = ChenQ_Flat + ChenQ_FlatStep*(lvl - 1) + GetHeroAgi(c, true)*(ChenQ_AgiBase + ChenQ_AgiStep*(lvl - 1))
            set left = ChenQ_Range
            call StartSpellUnit(c)
            call SetUnitTimeScale(c, 1.8)
            call SetUnitAnimationByIndex(c, 15)
            set pierced = CreateGroup()
            set trail = EffectSpawn("war3mapImported\\wos_CX3_Q_DashTrail.mdx", GetUnitX(c) - 42.0*Cos(angle), GetUnitY(c) - 42.0*Sin(angle), angle*bj_RADTODEG, 1.0, 2.05, 68.0)
            call BlzPlaySpecialEffect(trail, ANIM_TYPE_STAND)
            call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_CX3_Q_DrawFlash.mdx", c, "weapon"))
            set twin = null
            if Chen_Boosted(c) then
                set left = left + ChenT_RangeBonus
                set twin = Chen_Dragon(c, angle, 148.0)
            endif
            call MakeSound("war3mapImported\\Hero_Chen_Q1")
            call MakeSoundVolume("war3mapImported\\wos_CX3_Slice3", 70)
            if MUI_ChenQ == 0 then
                call ChenTick_On(1)
            endif
        endmethod
    endstruct

    // ==================== W: Sheathed Strike / Chi Xiao - Fleeting Night ====================
    // КАК РАБОТАЕТ W (W2 — то же + немота 1.5 с):
    //   Start  замах из ножен (анимация 13 x2.0), голос.
    //   Loop   phase 0: на 0.15 — рывок (анимация 14, шлейф по направлению движения);
    //          phase 1: рывок к цели 72 за тик до касания (110), дольше 0.84 — W обрывается;
    //          касание -> УДАР из ножен: физ. урон + он-хит атаки на 1.0 атаки (предметы, G через AttackCheck),
    //          стан 1 с (W2: + немота 1.5 с, ответная дуга); phase 2: КОНЕЦ на 0.36 после касания.
    private struct ChenW
        private static integer array m_ChenW
        private static integer MUI_ChenW = -1
        unit c
        unit td
        integer phase // 0 замах, 1 рывок, 2 удар
        real r // прошло (в фазе)
        real dmg
        boolean fleeting // W2
        effect trail
        boolean dragon
        effect twin

        static method ChenW_Loop takes nothing returns nothing
            local thistype this
            local integer i = 0
            local boolean finish
            local real angle
            local real dist
            local real onhit
            loop
                exitwhen i > MUI_ChenW
                set this = m_ChenW[i]
                set finish = GetUnitTypeId(c) == 0 or IsUnitType(c, UNIT_TYPE_DEAD) or GetWidgetLife(c) <= 0.405 or GetUnitTypeId(td) == 0 or IsUnitType(td, UNIT_TYPE_DEAD) or GetWidgetLife(td) <= 0.405
                if not finish then
                    set r = RoundReal(r + 0.03, 2)
                    set angle = GAngle(c, td)
                    set dist = SR2(c, td)

                    if phase == 0 then
                        call SetUnitFacing(c, angle*bj_RADTODEG)
                        if r >= 0.15 then
                            // РЫВОК.
                            set phase = 1
                            set r = 0.0
                            call SetUnitTimeScale(c, 1.6)
                            call SetUnitAnimationByIndex(c, 14) // Spell 7-2: выпад
                            if fleeting then
                                set trail = EffectSpawn("war3mapImported\\wos_CX3_W_NightTrail.mdx", GetUnitX(c), GetUnitY(c), angle*bj_RADTODEG, 1.0, 1.62, GetUnitFlyHeight(c))
                            else
                                set trail = EffectSpawn("war3mapImported\\wos_CX3_W_ChargeTrail.mdx", GetUnitX(c), GetUnitY(c), angle*bj_RADTODEG, 1.0, 1.62, GetUnitFlyHeight(c))
                            endif
                            call MakeSoundVolume("war3mapImported\\wos_CX3_Slice3", 67)
                        endif
                    elseif phase == 1 then
                        call SetUnitFacing(c, angle*bj_RADTODEG)
                        if dist > Chen_Contact then // 110
                            call MoveUnitSteered(c, RMinBJ(ChenW_DashStep, dist - Chen_Contact + 1.0), angle) // 72
                        endif
                        call Chen_MoveFX(trail, GetUnitX(c), GetUnitY(c), GetUnitFlyHeight(c), angle)
                        if twin != null then
                            call Chen_MoveFX(twin, GetUnitX(c) + 158.0*Sin(angle), GetUnitY(c) - 158.0*Cos(angle), 143.0, angle)
                        endif
                        if SR2(c, td) <= Chen_Contact + 1.0 then
                            // УДАР из ножен.
                            set phase = 2
                            set r = 0.0
                            call DestroyEffect(trail)
                            set trail = null
                            if SpellBool(td) and IsUnitEnemy(td, GetOwningPlayer(c)) then
                                // Он-хит раньше DamageSource: AttackCheck (G, предметы) сам наносит урон со своими источниками.
                                if dragon then
                                    call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_T_Return.mdx", GetUnitX(td), GetUnitY(td), angle*bj_RADTODEG, 1.3, 1.75, 55.0))
                                    call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_CX3_T_BiteA.mdx", td, "chest"))
                                endif
                                call Chen_Slice(1)
                                set onhit = GearAttackOnHit(c, td, GetAttack(c)*ChenW_OnHitAtk) // 1.0 атаки
                                if fleeting then
                                    call DamageSource(ChenW2_ID)
                                else
                                    call DamageSource(ChenW_ID)
                                endif
                                call dmgphys(c, td, dmg + onhit)
                                if dragon then
                                    call StunUnit(c, td, ChenW_Stun + 0.30)
                                else
                                    call StunUnit(c, td, ChenW_Stun)
                                endif
                                if fleeting then
                                    call SilenceUnit(c, td, ChenW2_Silence) // 1.5
                                endif
                            endif
                            if fleeting then
                                call Chen_Arc(td, angle, 2.32, false)
                                call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_CX3_W_NightHit.mdx", td, "chest"))
                                call MyRemoveEff(AddSpecialEffectTarget("war3mapImported\\wos_CX3_W_SilenceMark.mdx", td, "overhead"), ChenW2_Silence)
                            else
                                call Chen_Arc(td, angle, 1.97, true)
                                call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_W_SheathImpact.mdx", GetUnitX(td), GetUnitY(td), angle*bj_RADTODEG, 0.91, 1.84, GetUnitFlyHeight(td)))
                                call MyRemoveEff(AddSpecialEffectTarget("war3mapImported\\wos_CX3_W_StunMark.mdx", td, "overhead"), ChenW_Stun)
                            endif
                            call MakeSoundVolume("war3mapImported\\wos_CX3_Kick", 72)
                            call DecorRemove(c, GetUnitX(td), GetUnitY(td), 150.0, ChenW_Decor) // 15
                        elseif r >= ChenW_DashTime then // 0.6
                            set finish = true
                        endif
                    elseif fleeting and r == 0.24 then
                        call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_W_NightReturn.mdx", GetUnitX(td), GetUnitY(td), angle*bj_RADTODEG, 0.89, 1.80, 0))
                    elseif r >= 0.36 then
                        set finish = true
                    endif
                endif
                if finish then
                    // КОНЕЦ.
                    if twin != null then
                        call DestroyEffect(twin)
                        set twin = null
                    endif
                    if trail != null then
                        call DestroyEffect(trail)
                        set trail = null
                    endif

                    call StopSpellUnit2(c)
                    set c = null
                    set td = null
                    set m_ChenW[i] = m_ChenW[MUI_ChenW]
                    set MUI_ChenW = MUI_ChenW - 1
                    set i = i - 1
                    if MUI_ChenW == -1 then
                        call ChenTick_Off(2)
                    endif
                    call this.destroy()
                endif
                set i = i + 1
            endloop
        endmethod

        static method ChenW_Start takes unit NewC, unit NewU, boolean NewFleeting returns nothing
            local thistype this = thistype.create()
            local integer lvl = IMaxBJ(1, GetUnitAbilityLevel(NewC, ChenW_ID)) // W2 — на уровне W
            set MUI_ChenW = MUI_ChenW + 1
            set m_ChenW[MUI_ChenW] = this
            set c = NewC
            set td = NewU
            set phase = 0
            set r = 0.0
            set fleeting = NewFleeting
            set trail = null
            set dragon = Chen_Boosted(c)
            set twin = null
            if dragon then
                set twin = Chen_Dragon(c, GAngle(c, td), 143.0)
            endif
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_W_ChargeStart.mdx", GetUnitX(c), GetUnitY(c), GAngle(c, td)*bj_RADTODEG, 1.17, 1.61, 0))
            set dmg = ChenW_Flat + ChenW_FlatStep*(lvl - 1) + GetHeroAgi(c, true)*(ChenW_AgiBase + ChenW_AgiStep*(lvl - 1)) // 50/75/100/125/150 + Ловкость x 1.2..2.8
            call StartSpellUnit2(c)
            call BlzSetUnitFacingEx(c, GAngle(c, td)*bj_RADTODEG)
            call SetUnitTimeScale(c, 2.0)
            call SetUnitAnimationByIndex(c, 13) // Spell 7-1: замах из ножен (0.3 с x2.0)
            call VisionTimed(GetOwningPlayer(c), GetUnitX(td), GetUnitY(td), 400.0, 2.0)
            if fleeting then
                call MakeSound("war3mapImported\\Hero_Chen_W2") // "Buki wo orose!"
            else
                call MakeSound("war3mapImported\\Hero_Chen_W1") // "Sen!"
            endif
            if MUI_ChenW == 0 then
                call ChenTick_On(2)
            endif
        endmethod
    endstruct

    // ==================== E: Ascending Strike ====================
    // Рывок до точки с подбросом. После снятия паузы открывается выбор по ближайшей задетой цели.
    private struct ChenE
        private static integer array m_ChenE
        private static integer MUI_ChenE = -1
        unit c
        group hit // уже задетые
        integer phase // 0 рывок, 1 разрез вверх
        real r
        real angle
        real left // осталось пройти
        real dmg
        effect trail
        effect twin

        static method ChenE_Loop takes nothing returns nothing
            local thistype this
            local integer i = 0
            local integer k
            local boolean finish
            local real x
            local real y
            local real step
            local real along
            local unit u
            loop
                exitwhen i > MUI_ChenE
                set this = m_ChenE[i]
                set finish = GetUnitTypeId(c) == 0 or IsUnitType(c, UNIT_TYPE_DEAD) or GetWidgetLife(c) <= 0.405
                if not finish then
                    set r = RoundReal(r + 0.03, 2)
                    if phase == 0 then
                        // РЫВОК.
                        set x = GetUnitX(c)
                        set y = GetUnitY(c)
                        set step = RMinBJ(ChenE_DashStep, left) // 78
                        call MoveUnitSteered(c, step, angle)
                        set step = RMinBJ(step, SR3(c, x, y))
                        set left = left - step
                        call Chen_MoveFX(trail, GetUnitX(c), GetUnitY(c), 0.0, angle)
                        if twin != null then
                            call Chen_MoveFX(twin, GetUnitX(c) - 169.0*Sin(angle), GetUnitY(c) + 169.0*Cos(angle), 173.0 + 54.0*Sin(r*6.0), angle)
                        endif
                        // ЗАДЕТЫЕ НА ПУТИ.
                        call GroupEnumUnitsInRange(ChenGroup, x, y, ChenE_Width + step, null) // 150
                        set k = BlzGroupGetSize(ChenGroup) - 1
                        loop
                            exitwhen k < 0
                            set u = BlzGroupUnitAt(ChenGroup, k)
                            set along = RMaxBJ(0.0, RMinBJ(step, (GetUnitX(u) - x)*Cos(angle) + (GetUnitY(u) - y)*Sin(angle)))
                            if not IsUnitInGroup(u, hit) and IsUnitEnemy(u, GetOwningPlayer(c)) and SpellBool(u) and not IsUnitType(u, UNIT_TYPE_STRUCTURE) and SR3(u, x + along*Cos(angle), y + along*Sin(angle)) <= ChenE_Width then
                                call GroupAddUnit(hit, u)
                                call DamageSource(ChenE_ID)
                                call dmgphys(c, u, dmg)
                                if not GearCCProtected(u) and GetWidgetLife(u) > 0.405 then
                                    call ChenLaunch.ChenLaunch_Start(c, u)
                                    call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_E_Updraft.mdx", GetUnitX(u), GetUnitY(u), angle*bj_RADTODEG, 1.0, 1.08, 0))
                                endif
                                call StunUnit(c, u, ChenE_Stun) // 1.2

                            endif
                            set k = k - 1
                        endloop
                        call GroupClear(ChenGroup)
                        if left <= 0.1 or step < 0.1 or (GetUnitX(c) == x and GetUnitY(c) == y) then
                            // КОНЕЦ РЫВКА: разрез вверх.
                            set phase = 1
                            set r = 0.0
                            call SetUnitTimeScale(c, 1.5)
                            call SetUnitAnimationByIndex(c, 7) // Spell 3-2
                            call DestroyEffect(trail)
                            set trail = null
                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_E_AscendingStrike.mdx", GetUnitX(c), GetUnitY(c), angle*bj_RADTODEG, 1.1, 1.29, 0))
                            call Chen_Slice(0)
                            call DecorRemove(c, GetUnitX(c), GetUnitY(c), 200.0, ChenE_Decor) // 15
                        endif
                    elseif r >= ChenE_Recovery then
                        set finish = true
                    endif
                endif
                if finish then
                    // КОНЕЦ.
                    if trail != null then
                        call DestroyEffect(trail)
                        set trail = null
                    endif
                    call StopSpellUnit2(c)
                    if twin != null then
                        call DestroyEffect(twin)
                        set twin = null
                    endif
                    if GetWidgetLife(c) > 0.405 then
                        call ChenAir.open(c, hit)
                    endif
                    call DestroyGroup(hit)
                    set hit = null
                    set c = null
                    set m_ChenE[i] = m_ChenE[MUI_ChenE]
                    set MUI_ChenE = MUI_ChenE - 1
                    set i = i - 1
                    if MUI_ChenE == -1 then
                        call ChenTick_Off(3)
                    endif
                    call this.destroy()
                endif
                set i = i + 1
            endloop
            set u = null
        endmethod

        static method ChenE_Start takes unit NewC, real NewX, real NewY returns nothing
            local thistype this = thistype.create()
            local integer lvl = IMaxBJ(1, GetUnitAbilityLevel(NewC, ChenE_ID))
            set MUI_ChenE = MUI_ChenE + 1
            set m_ChenE[MUI_ChenE] = this
            set c = NewC
            set hit = CreateGroup()
            set phase = 0
            set r = 0.0
            if SR3(c, NewX, NewY) > 10.0 then
                set angle = GAngle2(c, NewX, NewY)
            else
                set angle = GetUnitFacing(c)*bj_DEGTORAD
            endif
            set left = ChenE_Range + Chen_RangeStep*(lvl - 1)
            set dmg = ChenE_Flat + ChenE_FlatStep*(lvl - 1) + GetHeroAgi(c, true)*(ChenE_AgiBase + ChenE_AgiStep*(lvl - 1)) // 60/90/120/150/180 + Ловкость x 1.3..3.1
            set twin = null
            if Chen_Boosted(c) then
                set left = left + ChenT_RangeBonus
                set dmg = dmg*ChenT_EMult
                set twin = Chen_Dragon(c, angle, 173.0)
            endif
            set left = RMaxBJ(ChenE_MinRange, RMinBJ(left, SR3(c, NewX, NewY)))
            call StartSpellUnit2(c)
            call BlzSetUnitFacingEx(c, angle*bj_RADTODEG)
            call SetUnitAnimationByIndex(c, 6) // Spell 3-1: рывок
            // След по линии рывка: модель — линия вдоль своей оси Y (~2260) -> поворот angle - 90, масштаб по дальности.
            call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_CX3_E_Focus.mdx", c, "weapon"))
            set trail = EffectSpawn("war3mapImported\\wos_CX3_E_DashTrail.mdx", GetUnitX(c), GetUnitY(c), angle*bj_RADTODEG, 1.0, 1.23, 0)
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_E_DashCross.mdx", GetUnitX(c), GetUnitY(c), angle*bj_RADTODEG, 1.18, RMinBJ(1.22, left/330.0), 0))
            if GetRandomInt(1, 2) == 1 then
                call MakeSound("war3mapImported\\Hero_Chen_E1") // "Iku zo."
            else
                call MakeSound("war3mapImported\\Hero_Chen_E2") // "Sugu ni katazukeru."
            endif
            if MUI_ChenE == 0 then
                call ChenTick_On(3)
            endif
        endmethod
    endstruct

    // ==================== R: Shadowless / Shadowless: Chase ====================
    // КАК РАБОТАЕТ R (R2 — Chase):
    //   Start  разрезов 8 за 1.2 с; R2: +2 за каждого врага в области (400) на старте, до 20, за 1.8 с; голос.
    //   Loop   phase 0: рывок к центру области (72 за тик, не дальше 250);
    //          phase 1: каждые 1.2/8 (R2: 1.8/разрезов, кратно 0.03) — случайный враг в области (повторы можно):
    //          В центре области остаётся поле. Последний разрез завершает серию.
    //   Во время прыжков защита действует, пока есть хотя бы одна цель.
    private struct ChenR
        private static integer array m_ChenR
        private static integer MUI_ChenR = -1
        unit c
        integer phase // 0 рывок, 1 разрезы
        integer cuts // осталось разрезов
        real r
        real every // между разрезами
        real nextAt // следующий разрез (r)
        real cx // центр области
        real cy
        real dashLeft
        real angle
        real dmg
        boolean chase // R2
        effect field
        integer variation
        real hitZ
        boolean guarded
        effect twin
        real tx
        real ty
        real axis
        real pass
        real size

        static method ChenR_Loop takes nothing returns nothing
            local thistype this
            local integer i = 0
            local integer k
            local integer n
            local boolean finish
            local real x
            local real y
            local real ox
            local real oy
            local real a
            local real step
            local unit u
            loop
                exitwhen i > MUI_ChenR
                set this = m_ChenR[i]
                set finish = GetUnitTypeId(c) == 0 or IsUnitType(c, UNIT_TYPE_DEAD) or GetWidgetLife(c) <= 0.405
                if not finish then
                    set r = RoundReal(r + 0.03, 2)
                    if phase == 0 then
                        // РЫВОК К ЦЕНТРУ.
                        set x = GetUnitX(c)
                        set y = GetUnitY(c)
                        set step = RMinBJ(ChenW_DashStep, dashLeft) // 72
                        if step > 0.0 then
                            call MoveUnitSteered(c, step, angle)
                        endif
                        set dashLeft = dashLeft - step
                        if dashLeft <= 0.0 or (GetUnitX(c) == x and GetUnitY(c) == y) then
                            set phase = 1
                            set r = 0.0
                            set nextAt = 0.03
                        endif
                    else

                        call GroupEnumUnitsInRange(ChenGroup, cx, cy, ChenR_Aoe, null) // 400
                        set k = BlzGroupGetSize(ChenGroup) - 1
                        loop
                            exitwhen k < 0
                            set u = BlzGroupUnitAt(ChenGroup, k)
                            if not (IsUnitEnemy(u, GetOwningPlayer(c)) and SpellBool(u) and not IsUnitType(u, UNIT_TYPE_STRUCTURE)) then
                                call GroupRemoveUnit(ChenGroup, u)
                            endif
                            set k = k - 1
                        endloop
                        set n = BlzGroupGetSize(ChenGroup)
                        if n > 0 and not guarded then
                            set guarded = UnitAddAbility(c, 'Avul')
                        elseif n == 0 and guarded then
                            call UnitRemoveAbility(c, 'Avul')
                            set guarded = false
                        endif
                        if twin != null and pass < 1.0 then
                            set pass = RMinBJ(1.0, pass + 0.03/RMaxBJ(0.03, every - 0.03))
                            set step = ChenR_Offset*(1.0 - 2.7*pass)
                            set ox = tx + step*Cos(axis)
                            set oy = ty + step*Sin(axis)
                            if PathableCheck(ox, oy) then
                                call SetUnitX(c, ox)
                                call SetUnitY(c, oy)
                            endif
                            call Chen_MoveFX(twin, tx - step*2.5*Cos(axis), ty - step*2.5*Sin(axis), hitZ + 112.0, axis)
                        endif
                        if cuts > 0 and r >= nextAt then
                            set cuts = cuts - 1
                            set nextAt = RoundReal(nextAt + every, 2)
                            // ЦЕЛЬ: случайный враг в области.

                            set a = GetRandomReal(0.0, 2.0*bj_PI)
                            if n > 0 then
                                set u = BlzGroupUnitAt(ChenGroup, GetRandomInt(0, n - 1))
                                set x = GetUnitX(u)
                                set y = GetUnitY(u)
                            else
                                set u = null
                                set x = cx + GetRandomReal(0.0, ChenR_Aoe*0.6)*Cos(a + 1.0)
                                set y = cy + GetRandomReal(0.0, ChenR_Aoe*0.6)*Sin(a + 1.0)
                            endif
                            call GroupClear(ChenGroup)
                            // ПОЯВЛЕНИЕ рядом с целью и РАЗРЕЗ.
                            if twin != null then
                                set tx = x
                                set ty = y
                                set axis = a
                                set pass = 0.0
                                call Chen_MoveFX(twin, x - 2.5*ChenR_Offset*Cos(a), y - 2.5*ChenR_Offset*Sin(a), 196.0, a)
                            endif
                            set ox = x + ChenR_Offset*Cos(a) // 90
                            set oy = y + ChenR_Offset*Sin(a)
                            if PathableCheck(ox, oy) then
                                call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_R_Afterimage.mdx", GetUnitX(c), GetUnitY(c), GetUnitFacing(c), 1.38, 0.9, 0))
                                call SetUnitX(c, ox)
                                call SetUnitY(c, oy)
                            endif
                            call BlzSetUnitFacingEx(c, Atan2(y - GetUnitY(c), x - GetUnitX(c))*bj_RADTODEG)
                            call SetUnitTimeScale(c, 2.5)
                            if ModuloInteger(cuts, 3) == 2 then
                                call SetUnitAnimationByIndex(c, 15)
                            elseif ModuloInteger(cuts, 3) == 1 then
                                call SetUnitAnimationByIndex(c, 9) // Spell 5: выпад
                            else
                                call SetUnitAnimationByIndex(c, 8) // Spell 4: разрезы
                            endif
                            set hitZ = ChenR_Height
                            if u != null then
                                set hitZ = ChenR_Height + GetUnitFlyHeight(u)
                                if chase then
                                    call DamageSource(ChenR2_ID)
                                else
                                    call DamageSource(ChenR_ID)
                                endif
                                call dmgphys(c, u, dmg)
                            endif
                            // Семь разных рисунков на форму, без повтора подряд.
                            set variation = ModuloInteger(variation + 3, 7)
                            if variation == 0 then
                                call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_R_Fork.mdx", x, y, a*bj_RADTODEG, 1.35, size, hitZ))
                            elseif variation == 1 then
                                call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_R_Reap.mdx", x, y, a*bj_RADTODEG, 1.40, size, hitZ))
                            elseif variation == 2 then
                                call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_R_Split.mdx", x, y, a*bj_RADTODEG, 1.43, size, hitZ))
                            elseif variation == 3 then
                                call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_R_Plume.mdx", x, y, a*bj_RADTODEG, 1.47, size, hitZ))
                            elseif chase then
                                if variation == 4 then
                                    call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_R_ChaseA.mdx", x, y, a*bj_RADTODEG, 1.41, size, hitZ))
                                elseif variation == 5 then
                                    call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_R_ChaseB.mdx", x, y, a*bj_RADTODEG, 1.41, size, hitZ))
                                else
                                    call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_R_ChaseC.mdx", x, y, a*bj_RADTODEG, 1.41, size, hitZ))
                                endif
                            elseif variation == 4 then
                                call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_R_SlashA.mdx", x, y, a*bj_RADTODEG, 1.30, size, hitZ))
                            elseif variation == 5 then
                                call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_R_SlashB.mdx", x, y, a*bj_RADTODEG, 1.30, size, hitZ))
                            else
                                call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_R_SlashC.mdx", x, y, a*bj_RADTODEG, 1.30, size, hitZ))
                            endif
                            call Chen_Slice(ModuloInteger(cuts, 3))
                            call DecorRemove(c, x, y, 150.0, ChenR_Decor) // 10
                        elseif cuts == 0 and r >= nextAt then
                            // ФИНАЛ: последняя дуга над полем.
                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_R_Final.mdx", cx, cy, 0.0, 1.0, ChenR_Aoe/240.0, 0))
                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_R_Return.mdx", GetUnitX(c), GetUnitY(c), GetUnitFacing(c), 1.0, 1.13, 0))
                            call MakeSoundVolume("war3mapImported\\wos_CX3_Slice1", 120)
                            set finish = true
                        else
                            call GroupClear(ChenGroup)
                        endif
                    endif
                endif
                if finish then
                    // КОНЕЦ.
                    call DestroyEffect(field)

                    set field = null

                    if guarded then
                        call UnitRemoveAbility(c, 'Avul')
                        set guarded = false
                    endif
                    if twin != null then
                        call DestroyEffect(twin)
                        set twin = null
                    endif
                    call StopSpellUnit2(c)
                    set c = null
                    set m_ChenR[i] = m_ChenR[MUI_ChenR]
                    set MUI_ChenR = MUI_ChenR - 1
                    set i = i - 1
                    if MUI_ChenR == -1 then
                        call ChenTick_Off(5)
                    endif
                    call this.destroy()
                endif
                set i = i + 1
            endloop
            set u = null
        endmethod

        static method ChenR_Start takes unit NewC, real NewX, real NewY, boolean NewChase returns nothing
            local thistype this = thistype.create()
            local integer lvl = IMaxBJ(1, GetUnitAbilityLevel(NewC, ChenR_ID)) // R2 — на уровне R
            local integer total = ChenR_Cuts // 8
            local real time = ChenR_Time // 1.2
            local integer k
            local integer n = 0
            local unit u
            set MUI_ChenR = MUI_ChenR + 1
            set m_ChenR[MUI_ChenR] = this
            set c = NewC
            set chase = NewChase
            set phase = 0
            set r = 0.0
            set cx = NewX
            set cy = NewY
            set angle = GAngle2(c, cx, cy)
            set dashLeft = RMinBJ(ChenR_Dash, RMaxBJ(0.0, SR3(c, cx, cy) - ChenR_Offset)) // до 250
            set variation = GetRandomInt(0, 6)
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_HakkeStart.mdx", cx, cy, angle*bj_RADTODEG, 1.0, ChenR_Aoe/322.0, 0.0))
            set field = EffectSpawn("war3mapImported\\wos_CX3_R_Halo.mdx", cx, cy, 0.0, 1.0, ChenR_Aoe/400.0, ChenR_FieldHeight)
            set guarded = false
            set twin = null
            set size = ChenR_SlashSize
            set pass = 1.0
            if Chen_Boosted(c) then
                set size = size*1.20
                set twin = Chen_Dragon(c, angle, 175.0)
            endif
            if chase then
                call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_R_ChaseEntry.mdx", GetUnitX(c), GetUnitY(c), angle*bj_RADTODEG, 1.15, 1.17, 0))
            else
                call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_R_Entry.mdx", GetUnitX(c), GetUnitY(c), angle*bj_RADTODEG, 1.15, 1.17, 0))
            endif
            if chase then
                // CHASE: +2 разреза за каждого врага в области на старте.
                call GroupEnumUnitsInRange(ChenGroup, cx, cy, ChenR_Aoe, null) // 400
                set k = BlzGroupGetSize(ChenGroup) - 1
                loop
                    exitwhen k < 0
                    set u = BlzGroupUnitAt(ChenGroup, k)
                    if IsUnitEnemy(u, GetOwningPlayer(c)) and SpellBool(u) and not IsUnitType(u, UNIT_TYPE_STRUCTURE) then
                        set n = n + 1
                    endif
                    set k = k - 1
                endloop
                call GroupClear(ChenGroup)
                set total = IMinBJ(ChenR2_MaxCuts, ChenR_Cuts + ChenR2_CutsPerEnemy*n) // 8 + 2 за врага, до 20
                set time = ChenR2_Time // 1.8
            endif
            set cuts = total
            set every = 0.03*IMaxBJ(1, R2I(time/0.03/total + 0.001)) // 1.2/8 = 0.15; R2 1.8/20 = 0.09
            set dmg = ChenR_Flat + ChenR_FlatStep*(lvl - 1) + GetHeroAgi(c, true)*(ChenR_AgiBase + ChenR_AgiStep*(lvl - 1)) // 20/30/40/50/60 + Ловкость x 0.35..0.75
            call StartSpellUnit2(c)
            call BlzSetUnitFacingEx(c, angle*bj_RADTODEG)
            call SetUnitTimeScale(c, 1.5)
            call SetUnitAnimationByIndex(c, 6) // Spell 3-1: рывок
            call VisionTimed(GetOwningPlayer(c), cx, cy, ChenR_Aoe + 200.0, 3.0)
            call MakeSound("war3mapImported\\Hero_Chen_R1") // "Nameru na yo."
            call Chen_Slice(2)
            if MUI_ChenR == 0 then
                call ChenTick_On(5)
            endif
            set u = null
        endmethod
    endstruct

    // ==================== T: Heavenly Sigh ====================
    // КАК РАБОТАЕТ T:
    // Один дракон на весь полёт. 0 — замах, 1 — наведение, 2 — вылет за цель, 3 — разворот, 4 — пикирование.
    // До трёх отскоков. Усиление начинается после последнего попадания.
    private function Chen_Shake takes player p returns nothing
        local integer k = GetPlayerId(p)
        if k < bj_MAX_PLAYERS then
            if ChenShakeTicks[k] == 0 then
                set ChenShakeCount = ChenShakeCount + 1
            endif
            set ChenShakeTicks[k] = 6
            call CameraSetEQNoiseForPlayer(p, 1.50)
        endif
    endfunction

    private struct ChenT
        private static integer array m_ChenT
        private static integer MUI_ChenT = -1
        unit c
        unit td
        effect e // дракон / снаряд отскока
        integer phase // 0 замах, 1 полёт, 2 петля, 3 дуга
        integer hits // попаданий сделано
        real r // от каста
        real leg // время текущего полёта
        real ex // позиция снаряда
        real ey
        real dmg
        boolean casting // Чэнь ещё в касте
        effect coil
        real turnX
        real turnY
        real turnAngle
        real wakeAt
        real side
        real heading
        real arcX
        real arcY
        integer bite
        effect tail
        real altitude
        real pitch
        effect charge

        private method nearest takes nothing returns unit
            local real best = ChenT_Bounce + 1.0
            local real dist
            local integer k
            local unit u
            local unit candidate = null
            call GroupEnumUnitsInRange(ChenGroup, ex, ey, ChenT_Bounce, null)
            set k = BlzGroupGetSize(ChenGroup) - 1
            loop
                exitwhen k < 0
                set u = BlzGroupUnitAt(ChenGroup, k)
                if u != td and SpellBool(u) and IsUnitEnemy(u, GetOwningPlayer(c)) and not IsUnitType(u, UNIT_TYPE_STRUCTURE) then
                    set dist = SR3(u, ex, ey)
                    if dist < best then
                        set best = dist
                        set candidate = u
                    endif
                endif
                set k = k - 1
            endloop
            call GroupClear(ChenGroup)
            set u = null
            return candidate
        endmethod

        static method ChenT_Loop takes nothing returns nothing
            local thistype this
            local integer i = 0
            local integer k
            local boolean finish
            local real a
            local real d
            local real t
            local real step
            local real nx
            local real ny
            local real delta
            local unit u
            local unit next
            loop
                exitwhen i > MUI_ChenT
                set this = m_ChenT[i]
                set finish = GetUnitTypeId(c) == 0
                if not finish then
                    set r = RoundReal(r + 0.03, 2)
                    // КАСТ (замах и выпад).
                    if casting then
                        if IsUnitType(c, UNIT_TYPE_DEAD) or GetWidgetLife(c) <= 0.405 then
                            set casting = false
                            call StopSpellUnit2(c)
                            if phase == 0 then
                                set finish = true // умерла до выпуска
                            endif
                        elseif r >= ChenT_CastEnd then // 1.44
                            set casting = false
                            call StopSpellUnit2(c)
                        else
                            if phase == 0 and GetUnitTypeId(td) != 0 then
                                call SetUnitFacing(c, GAngle(c, td)*bj_RADTODEG)
                            endif
                            if r == 0.78 then
                                call SetUnitTimeScale(c, 1.5)
                                call SetUnitAnimationByIndex(c, 11) // Spell 6-2: выпад
                            endif
                        endif
                    endif
                    if not finish and phase == 0 then
                        set t = RMinBJ(1.0, r/ChenT_Launch)
                        set a = GAngle(c, td) + side*(2.0*bj_PI*t - 0.5*bj_PI)
                        set d = 65.0 + 156.0*Sin(t*bj_PI)
                        set ex = GetUnitX(c) + d*Cos(a)
                        set ey = GetUnitY(c) + d*Sin(a)
                        set heading = a + side*0.5*bj_PI
                        set altitude = ChenT_Height + 115.0*Sin(t*bj_PI)
                        set step = ChenT_OrbitScale*Sin(1.570796*RMinBJ(1.0, t/0.54)) - (ChenT_OrbitScale - ChenT_FlightScale)*RMaxBJ(0.0, (t - 0.75)*4.0)
                        call BlzSetSpecialEffectScale(e, step)
                        call BlzSetSpecialEffectScale(tail, step*0.91)
                        call Chen_MoveFX(e, ex, ey, altitude, heading)
                    endif
                    if not finish and phase == 0 and r >= ChenT_Launch then // 1.20
                        if GetUnitTypeId(td) == 0 or IsUnitType(td, UNIT_TYPE_DEAD) then
                            set finish = true
                        else
                            // ВЫПУСК ДРАКОНА.
                            set phase = 1
                            set leg = 0.0
                            set a = GAngle(c, td)
                            set heading = a
                            call BlzSetSpecialEffectScale(e, ChenT_FlightScale)
                            call DestroyEffect(charge)
                            set charge = null
                            call BlzPlaySpecialEffect(e, ANIM_TYPE_STAND)
                            set wakeAt = r
                            call MakeSoundVolume("war3mapImported\\wos_CX3_Slice2", 76)
                        endif
                    elseif not finish and phase == 2 then
                        // После контакта хвост целиком пересекает цель. Поворот начинается за ней.
                        set step = RMinBJ(ChenT_BounceSpeed, ChenT_FlyThrough - leg)
                        set leg = leg + step
                        set ex = ex + step*Cos(heading)
                        set ey = ey + step*Sin(heading)
                        set altitude = ChenT_Height
                        call Chen_MoveFX(e, ex, ey, altitude, heading)
                        if leg >= ChenT_FlyThrough then
                            set phase = 3
                            set leg = 0.0
                            set turnX = ex
                            set turnY = ey
                            set turnAngle = heading
                            if hits == ChenT_Bounces then
                                set phase = 4
                            endif
                        endif
                    elseif not finish and (phase == 3 or phase == 4) then
                        if td == null or not SpellBool(td) or not IsUnitEnemy(td, GetOwningPlayer(c)) then
                            set td = this.nearest()
                        endif
                        if td == null then
                            set finish = true
                        else
                            set leg = RoundReal(leg + 0.03, 2)
                            set t = RMinBJ(1.0, leg/ChenT_ArcTime)
                            set d = ChenT_ArcWidth
                            if phase == 4 then
                                set t = RMinBJ(1.0, leg/ChenT_DiveTime)
                                set d = ChenT_DiveWidth
                            endif
                            // Кубическая дуга. Касательная на входе совпадает с направлением вылета.
                            set step = 1.0 - t
                            set nx = turnX + 212.0*Cos(turnAngle)
                            set ny = turnY + 212.0*Sin(turnAngle)
                            set arcX = (turnX + GetUnitX(td))*0.5 - side*d*Sin(turnAngle)
                            set arcY = (turnY + GetUnitY(td))*0.5 + side*d*Cos(turnAngle)
                            if phase == 4 then
                                // К концу горизонтальная скорость стремится к нулю.
                                set nx = nx - side*d*Sin(turnAngle)
                                set ny = ny + side*d*Cos(turnAngle)
                                set arcX = GetUnitX(td)
                                set arcY = GetUnitY(td)
                            endif
                            set nx = step*step*step*turnX + 3.0*t*step*step*nx + 3.0*t*t*step*arcX + t*t*t*GetUnitX(td)
                            set ny = step*step*step*turnY + 3.0*t*step*step*ny + 3.0*t*t*step*arcY + t*t*t*GetUnitY(td)
                            set d = SquareRoot((nx - ex)*(nx - ex) + (ny - ey)*(ny - ey))
                            if d > 0.1 then
                                set a = Atan2(ny - ey, nx - ex)
                                set delta = Atan2(Sin(a - heading), Cos(a - heading))
                                set heading = heading + RMaxBJ(-0.40, RMinBJ(0.40, delta))
                            endif
                            set ex = nx
                            set ey = ny
                            if phase == 4 then
                                set step = ChenT_Height*(1.0 - t*t) + 6.75*ChenT_DiveHeight*t*t*(1.0 - t)
                                set pitch = -Atan2(step - altitude, RMaxBJ(1.0, d))
                                set altitude = step
                                if t >= 1.0 then
                                    set pitch = 0.5*bj_PI
                                endif
                            else
                                set altitude = ChenT_Height + ChenT_ArcHeight*Sin(bj_PI*t)
                            endif
                            call Chen_MoveFX(e, ex, ey, altitude, heading)
                            if phase == 4 then
                                call BlzSetSpecialEffectOrientation(e, heading, pitch, 0.0)
                            endif
                            if t >= 1.0 then
                                set phase = 1
                                set leg = 0.0
                            endif
                        endif
                    endif
                    if not finish and phase == 1 then
                        set leg = RoundReal(leg + 0.03, 2)
                        if GetUnitTypeId(td) == 0 or not SpellBool(td) or not IsUnitEnemy(td, GetOwningPlayer(c)) then
                            set td = this.nearest()
                        endif
                        if td == null or leg >= ChenT_LegTime then
                            set finish = true
                        else
                            set a = Atan2(GetUnitY(td) - ey, GetUnitX(td) - ex)
                            set d = SquareRoot((GetUnitX(td) - ex)*(GetUnitX(td) - ex) + (GetUnitY(td) - ey)*(GetUnitY(td) - ey))
                            if d > 1.0 then
                                set delta = Atan2(Sin(a - heading), Cos(a - heading))
                                set heading = heading + RMaxBJ(-0.30, RMinBJ(0.30, delta))
                            endif
                            if hits == 0 then
                                set step = ChenT_Speed // 45
                            else
                                set step = ChenT_BounceSpeed // 54
                            endif
                            if d > step then
                                set ex = ex + step*Cos(a)
                                set ey = ey + step*Sin(a)
                                call Chen_MoveFX(e, ex, ey, ChenT_Height, heading)
                            else
                                // ПОПАДАНИЕ.
                                set hits = hits + 1
                                set ex = GetUnitX(td)
                                set ey = GetUnitY(td)
                                set a = heading
                                set bite = ModuloInteger(bite + 1, 3)
                                if hits > ChenT_Bounces then
                                    call Chen_MoveFX(e, ex, ey, 0.0, a)
                                    call BlzSetSpecialEffectOrientation(e, a, 0.5*bj_PI, 0.0)
                                    call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_T_Crash.mdx", ex, ey, a*bj_RADTODEG, 1.0, 1.35, 0.0))
                                else
                                    call Chen_MoveFX(e, ex, ey, ChenT_Height, a)
                                endif
                                call GroupEnumUnitsInRange(ChenGroup, ex, ey, ChenT_Aoe, null) // 300
                                set k = BlzGroupGetSize(ChenGroup) - 1
                                loop
                                    exitwhen k < 0
                                    set u = BlzGroupUnitAt(ChenGroup, k)
                                    if IsUnitEnemy(u, GetOwningPlayer(c)) and SpellBool(u) and not IsUnitType(u, UNIT_TYPE_STRUCTURE) then
                                        if bite == 0 then
                                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_T_BiteA.mdx", GetUnitX(u), GetUnitY(u), a*bj_RADTODEG, 1.0, 1.25, 59.0 + GetUnitFlyHeight(u)))
                                        elseif bite == 1 then
                                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_T_BiteB.mdx", GetUnitX(u), GetUnitY(u), a*bj_RADTODEG + 55.0, 1.0, 1.33, 59.0 + GetUnitFlyHeight(u)))
                                        else
                                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_T_BiteC.mdx", GetUnitX(u), GetUnitY(u), a*bj_RADTODEG - 32.0, 1.0, 1.20, 59.0 + GetUnitFlyHeight(u)))
                                        endif
                                        call DamageSource(ChenT_ID)
                                        call dmgmag(c, u, dmg)
                                        if u == td then
                                            call Chen_Shake(GetOwningPlayer(c))
                                            call Chen_Shake(GetOwningPlayer(td))
                                            if GetWidgetLife(td) > 0.405 and not GearCCProtected(td) and LoadInteger(ChenTable, GetHandleId(td), 10) == 0 then
                                                call MUE2(td, ChenT_Push, 0.15, a)
                                            endif
                                        endif
                                    endif
                                    set k = k - 1
                                endloop
                                call GroupClear(ChenGroup)
                                call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_T_Impact.mdx", ex, ey, a*bj_RADTODEG, 1.26, ChenT_Aoe/240.0, 0))
                                call MakeSoundVolume("war3mapImported\\wos_CX3_Claw", 119)
                                call DecorRemove(c, ex, ey, ChenT_Aoe, ChenT_Decor) // 300, 20
                                set next = null
                                if hits <= ChenT_Bounces then // 3
                                    set side = -side
                                    set next = this.nearest()
                                    if next == null and GetUnitTypeId(td) != 0 and SpellBool(td) and IsUnitEnemy(td, GetOwningPlayer(c)) then
                                        set next = td
                                        call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_T_Return.mdx", ex, ey, a*bj_RADTODEG, 1.0, 1.13, 0))
                                    elseif next != null then
                                        call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_T_Bounce.mdx", ex, ey, Atan2(GetUnitY(next)-ey, GetUnitX(next)-ex)*bj_RADTODEG, 1.0, 1.13, 0))
                                    endif
                                endif
                                if next == null then
                                    // ПОСЛЕДНЕЕ ПОПАДАНИЕ.
                                    call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_T_Finale.mdx", ex, ey, a*bj_RADTODEG, 1.0, ChenT_Aoe/260.0, 0))
                                    call MakeSoundVolume("war3mapImported\\wos_CX3_Kick", 84)
                                    set finish = true
                                else
                                    set phase = 2
                                    set pitch = 0.0
                                    set td = next
                                    set leg = 0.0
                                    set next = null
                                endif
                            endif
                        endif
                    endif
                    if not finish then
                        call Chen_MoveFX(tail, ex - 130.0*Cos(heading)*Cos(pitch), ey - 130.0*Sin(heading)*Cos(pitch), altitude + 130.0*Sin(pitch), heading)
                        call BlzSetSpecialEffectOrientation(tail, heading, pitch, 0.0)
                    endif
                    if not finish and phase != 0 and r >= wakeAt then
                        set wakeAt = RoundReal(r + ChenT_WakePeriod, 2)
                        call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_T_Wake.mdx", ex, ey, heading*bj_RADTODEG, 1.15, 1.0, 0))
                    endif
                endif
                if finish then
                    // КОНЕЦ.
                    if casting then
                        call StopSpellUnit2(c)
                    endif
                    if e != null then
                        call DestroyEffect(e)
                        set e = null
                    endif
                    if charge != null then
                        call DestroyEffect(charge)
                        set charge = null
                    endif
                    call DestroyEffect(tail)
                    set tail = null
                    call DestroyEffect(coil)
                    set coil = null
                    if hits > 0 and GetUnitTypeId(c) == Chen_ID and GetWidgetLife(c) > 0.405 then
                        call SaveReal(ChenTable, GetHandleId(c), 7, TimerGetElapsed(HealRegenClock) + ChenT_EmpowerTime)
                    endif
                    set c = null
                    set td = null
                    set m_ChenT[i] = m_ChenT[MUI_ChenT]
                    set MUI_ChenT = MUI_ChenT - 1
                    set i = i - 1
                    if MUI_ChenT == -1 then
                        call ChenTick_Off(6)
                    endif
                    call this.destroy()
                endif
                set i = i + 1
            endloop
            set u = null
            set next = null
        endmethod

        static method ChenT_Start takes unit NewC, unit NewU returns nothing
            local thistype this = thistype.create()
            set MUI_ChenT = MUI_ChenT + 1
            set m_ChenT[MUI_ChenT] = this
            set c = NewC
            set td = NewU
            set e = null
            set phase = 0
            set hits = 0
            set side = 1.0
            if GetRandomInt(0, 1) == 1 then
                set side = -1.0
            endif
            set bite = GetRandomInt(0, 2)
            set r = 0.0
            set leg = 0.0
            set casting = true
            set dmg = ChenT_Flat + GetHeroAgi(c, true)*ChenT_Agi // 250 + Ловкость x 2.5
            call StartSpellUnit2(c)
            call BlzSetUnitFacingEx(c, GAngle(c, td)*bj_RADTODEG)
            call SetUnitTimeScale(c, 1.18)
            call SetUnitAnimationByIndex(c, 10) // Spell 6-1: замах (0.47 с x2.0)
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_T_Summon.mdx", GetUnitX(c), GetUnitY(c), GAngle(c, td)*bj_RADTODEG, 1.0, 1.16, 0))
            set coil = AddSpecialEffectTarget("war3mapImported\\wos_CX3_T_Coil.mdx", c, "origin")
            set ex = GetUnitX(c)
            set ey = GetUnitY(c)
            set altitude = ChenT_Height
            set pitch = 0.0
            set charge = EffectSpawn("war3mapImported\\wos_CX3_T_ChargeHalo.mdx", ex, ey, GetUnitFacing(c), 1.0, 1.15, 0.0)
            call BlzPlaySpecialEffect(charge, ANIM_TYPE_BIRTH)
            set e = EffectSpawn("war3mapImported\\wos_CX3_T_Dragon.mdx", ex, ey, GetUnitFacing(c), 1.0, 0.03, altitude)
            set tail = EffectSpawn("war3mapImported\\wos_CX3_Q_DashTrail.mdx", ex, ey, GetUnitFacing(c), 1.0, 0.03, altitude)
            call MakeSoundVolume("war3mapImported\\wos_CX3_Roar", 127)
            call VisionTimed(GetOwningPlayer(c), GetUnitX(td), GetUnitY(td), 600.0, 3.0)
            if GetRandomInt(1, 2) == 1 then
                call MakeSound("war3mapImported\\Hero_Chen_T1")
            else
                call MakeSound("war3mapImported\\Hero_Chen_T2")
            endif
            if MUI_ChenT == 0 then
                call ChenTick_On(6)
            endif
        endmethod
    endstruct

    // ==================== F: Percepting Heart ====================
    // Один экземпляр на Чэнь (ChenTable 1), тик 7 пока Чэнь есть.
    // F — восстановление через 6/5/4 с. На 25 уровне защита также блокирует оглушение.
    //   Здесь же: сменился уровень героя / W / R -> Chen_UpdateAbilities (W2/R2).
    private struct ChenF
        private static integer array m_ChenF
        private static integer MUI_ChenF = -1
        unit c
        integer hid
        real regenAt
        real guardEnd
        boolean regen
        boolean guard
        effect mark
        effect empower
        effect blade
        real lastWait
        real blockAt
        effect eRegen
        effect eGuard
        integer lastLvl
        integer lastW
        integer lastR
        effect ribbon
        effect spirit
        integer lastQ

        private method clearBoost takes nothing returns nothing
            if empower != null then
                call WUI_HeroProgress(c, ChenT_ID, "Heavenly Sigh", 0.0, 0.0, true)
                call DestroyEffect(empower)
                call DestroyEffect(blade)
                call DestroyEffect(ribbon)
                call DestroyEffect(spirit)
                set ribbon = null
                set spirit = null
                if GetUnitTypeId(c) != 0 then
                    call Chen_BoostRanges(c, 0.0)
                endif
                set empower = null
                set blade = null
            endif
            call RemoveSavedReal(ChenTable, hid, 7)
        endmethod

        private method clearGuard takes nothing returns nothing
            set guard = false
            if GetUnitTypeId(c) != 0 then
                call UnitRemoveAbility(c, ChenF_GuardBuff_ID)
            endif
            if eGuard != null then
                call DestroyEffect(eGuard)
                set eGuard = null
            endif
            if mark != null then
                call DestroyEffect(mark)
                set mark = null
            endif
            call RemoveSavedReal(ChenTable, hid, 6)
        endmethod

        static method ChenF_Loop takes nothing returns nothing
            local thistype this
            local integer i = 0
            local real now = TimerGetElapsed(HealRegenClock)
            local real wait
            local real hp
            local real maxHp
            loop
                exitwhen i > MUI_ChenF
                set this = m_ChenF[i]
                call ChenAir.update(c)
                if GetUnitTypeId(c) == 0 then
                    // Чэнь удалена: экземпляр уходит.
                    if eRegen != null then
                        call DestroyEffect(eRegen)
                        set eRegen = null
                    endif
                    call this.clearGuard()
                    call this.clearBoost()
                    call FlushChildHashtable(ChenTable, hid)
                    set c = null
                    set m_ChenF[i] = m_ChenF[MUI_ChenF]
                    set MUI_ChenF = MUI_ChenF - 1
                    set i = i - 1
                    if MUI_ChenF == -1 then
                        call ChenTick_Off(7)
                    endif
                    call this.destroy()
                else
                    if LoadInteger(ChenTable, hid, 9) == 0 and (GetHeroLevel(c) != lastLvl or GetUnitAbilityLevel(c, ChenW_ID) != lastW or GetUnitAbilityLevel(c, ChenR_ID) != lastR or GetUnitAbilityLevel(c, ChenQ_ID) != lastQ) then
                        set lastLvl = GetHeroLevel(c)
                        set lastW = GetUnitAbilityLevel(c, ChenW_ID)
                        set lastR = GetUnitAbilityLevel(c, ChenR_ID)
                        set lastQ = GetUnitAbilityLevel(c, ChenQ_ID)
                        call Chen_UpdateAbilities(c)
                    endif
                    set wait = ChenF_WaitFor(c)
                    if lastWait != wait then
                        if not regen and regenAt > now then
                            set regenAt = RMaxBJ(now, regenAt + wait - lastWait)
                            call BlzStartUnitAbilityCooldown(c, ChenF_ID, regenAt - now)
                        endif
                        set lastWait = wait
                    endif
                    if guard and (now >= guardEnd or GetWidgetLife(c) <= 0.405) then
                        call this.clearGuard()
                    endif
                    if HaveSavedReal(ChenTable, hid, 7) then
                        if now < LoadReal(ChenTable, hid, 7) and GetWidgetLife(c) > 0.405 then
                            call WUI_HeroProgress(c, ChenT_ID, "Heavenly Sigh", LoadReal(ChenTable, hid, 7) - now, ChenT_EmpowerTime, true)
                        endif
                        if now >= LoadReal(ChenTable, hid, 7) or GetWidgetLife(c) <= 0.405 then
                            call this.clearBoost()
                        elseif empower == null then
                            call MyRemoveEff(AddSpecialEffectTarget("war3mapImported\\wos_CX3_G_EyeMark.mdx", c, "overhead"), 0.65)
                            set empower = AddSpecialEffectTarget("war3mapImported\\wos_CX3_T_Empower.mdx", c, "origin")
                            set blade = AddSpecialEffectTarget("war3mapImported\\wos_CX3_T_Blade.mdx", c, "weapon")
                            set ribbon = AddSpecialEffectTarget("war3mapImported\\wos_CX3_T_Scarlet.mdx", c, "origin")
                            set spirit = Chen_Dragon(c, now*2.65, 166.0)
                            call BlzSetSpecialEffectScale(spirit, 1.38)
                            call Chen_BoostRanges(c, ChenT_RangeBonus)
                        elseif spirit != null then
                            call Chen_MoveFX(spirit, GetUnitX(c) + 238.0*Cos(now*2.65), GetUnitY(c) + 238.0*Sin(now*2.65), GetUnitFlyHeight(c) + 166.0 + 35.0*Sin(now*5.3), now*2.65 + 1.57)
                        endif
                    endif
                    if IsUnitType(c, UNIT_TYPE_DEAD) or GetWidgetLife(c) <= 0.405 then
                        // СМЕРТЬ: реген кончается, таймер заново.
                        if regen then
                            set regen = false
                            call UnitRemoveAbility(c, ChenF_RegenBuff_ID)
                            if eRegen != null then
                                call DestroyEffect(eRegen)
                                set eRegen = null
                            endif
                        endif
                        set regenAt = now + wait
                    else
                        if not regen and now >= regenAt and GetUnitAbilityLevel(c, ChenF_ID) > 0 then
                            // НАЧАЛО РЕГЕНА.
                            set regen = true
                            call BuffUnit01(c, c, ChenF_RegenSpell_ID, "bloodlust", 1)
                            set eRegen = AddSpecialEffectTarget("war3mapImported\\wos_CX3_F_Regen.mdx", c, "origin")
                            if GetWidgetLife(c) < GetUnitState(c, UNIT_STATE_MAX_LIFE) then
                                call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_CX3_F_Heal.mdx", c, "origin"))
                            endif
                        endif
                        if regen then
                            set maxHp = GetUnitState(c, UNIT_STATE_MAX_LIFE)
                            set hp = GetWidgetLife(c)
                            if hp < maxHp then
                                call SetHpCurrent2Quiet(c, c, (maxHp*ChenF_RegenMax + (maxHp - hp)*ChenF_RegenMissing)*0.03) // (1% макс. + 6% потерянного) в секунду
                            endif
                        endif
                    endif
                endif
                set i = i + 1
            endloop
        endmethod

        // Удар врага по Чэнь (DmgSys, урон > 0): true — урон блокировать.
        static method ChenF_Hit takes unit hero returns boolean
            local thistype this = thistype(LoadInteger(ChenTable, GetHandleId(hero), 1))
            local real now = TimerGetElapsed(HealRegenClock)
            local real wait = ChenF_Wait // 6
            if this == 0 or GetUnitAbilityLevel(hero, ChenF_ID) == 0 or IsUnitType(hero, UNIT_TYPE_DEAD) then
                return false
            endif
            if guard and now < guardEnd then
                if now >= blockAt then
                    call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_CX3_F_GuardBlock.mdx", c, "chest"))
                    set blockAt = now + 0.12
                endif
                return true
            endif
            set wait = ChenF_WaitFor(c)
            set lastWait = wait
            if regen then
                // УДАР ПО РЕГЕНУ: реген кончается, защита 1 с (этот удар тоже блокируется).
                set regen = false
                call UnitRemoveAbility(c, ChenF_RegenBuff_ID)
                if eRegen != null then
                    call DestroyEffect(eRegen)
                    set eRegen = null
                endif
                set guard = true
                set guardEnd = now + ChenF_Guard // 1
                call BuffUnit01(c, c, ChenF_GuardSpell_ID, "bloodlust", 1)
                set eGuard = AddSpecialEffectTarget("war3mapImported\\wos_CX3_F_GuardShell.mdx", c, "origin")
                call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_CX3_F_GuardActivate.mdx", c, "origin"))
                set blockAt = now + 0.09
                call SaveReal(ChenTable, hid, 6, guardEnd)
                if GetHeroLevel(c) >= Chen_UpgradeLevel then
                    set mark = AddSpecialEffectTarget("war3mapImported\\wos_CX3_F_UnwaveringMark.mdx", c, "overhead")
                endif
                if GetRandomInt(1, 2) == 1 then
                    call MakeSound("war3mapImported\\Hero_Chen_F1") // "Oi! Nani wo suru!"
                endif
                call MakeSound("war3mapImported\\Hero_Takeshi_FR4")
                set regenAt = now + PassiveCD_Start(c, ChenF_ID, wait)
                return true
            endif
            set regenAt = now + PassiveCD_Start(c, ChenF_ID, wait) // 6 / 5 / 4
            return false
        endmethod

        static method ChenF_Start takes unit NewC returns nothing
            local thistype this = thistype.create()
            set MUI_ChenF = MUI_ChenF + 1
            set m_ChenF[MUI_ChenF] = this
            set c = NewC
            set hid = GetHandleId(c)
            set regen = false
            set guard = false
            set mark = null
            set empower = null
            set blade = null
            set lastQ = GetUnitAbilityLevel(c, ChenQ_ID)
            set ribbon = null
            set spirit = null
            set blockAt = 0.0
            set lastWait = ChenF_WaitFor(c)
            set eRegen = null
            set eGuard = null
            set regenAt = TimerGetElapsed(HealRegenClock) + lastWait
            set guardEnd = 0.0
            set lastLvl = GetHeroLevel(c)
            set lastW = GetUnitAbilityLevel(c, ChenW_ID)
            set lastR = GetUnitAbilityLevel(c, ChenR_ID)
            call SaveInteger(ChenTable, hid, 1, this)
            if MUI_ChenF == 0 then
                call ChenTick_On(7)
            endif
        endmethod

        // TEST (Escape): реген сразу.
        static method ChenF_Reset takes unit hero returns nothing
            local thistype this = thistype(LoadInteger(ChenTable, GetHandleId(hero), 1))
            if this != 0 then
                call this.clearGuard()
                call this.clearBoost()
                call BlzEndUnitAbilityCooldown(c, ChenF_ID)
                set regenAt = TimerGetElapsed(HealRegenClock)
            endif
        endmethod
    endstruct

    private struct ChenTick_Loop extends array
        static method Loop takes nothing returns nothing
            local integer k = 0
            if ChenShakeCount > 0 then
                loop
                    exitwhen k >= bj_MAX_PLAYERS
                    if ChenShakeTicks[k] > 0 then
                        set ChenShakeTicks[k] = ChenShakeTicks[k] - 1
                        if ChenShakeTicks[k] == 0 then
                            call CameraClearNoiseForPlayer(Player(k))
                            set ChenShakeCount = ChenShakeCount - 1
                        endif
                    endif
                    set k = k + 1
                endloop
            endif
            if ChenTick_Active[1] then
                call ChenQ.ChenQ_Loop()
            endif
            if ChenTick_Active[2] then
                call ChenW.ChenW_Loop()
            endif
            if ChenTick_Active[3] then
                call ChenE.ChenE_Loop()
            endif
            if ChenTick_Active[4] then
                call ChenLaunch.ChenLaunch_Loop()
            endif
            if ChenTick_Active[5] then
                call ChenR.ChenR_Loop()
            endif
            if ChenTick_Active[6] then
                call ChenT.ChenT_Loop()
            endif
            if ChenTick_Active[7] then
                call ChenF.ChenF_Loop()
            endif
        endmethod

        private static method onInit takes nothing returns nothing
            set ChenTick_Callback = function thistype.Loop
        endmethod
    endstruct

    // Первый каст / урон / атака (и TestHero.j): Чэнь в списке, F (реген) запущен, W2/R2 добавлены, SetFlyInit.
    function Chen_Register takes unit hero returns nothing
        local integer h = GetHandleId(hero)
        if GetUnitTypeId(hero) != Chen_ID or IsUnitIllusion(hero) or LoadBoolean(ChenTable, h, 0) then
            return
        endif
        call SaveBoolean(ChenTable, h, 0, true)
        call GroupAddUnit(ChenHeroes, hero)
        call SetFlyInit(hero)
        call UnitAddAbility(hero, ChenQ2_ID)
        call UnitMakeAbilityPermanent(hero, true, ChenQ2_ID)
        call BlzUnitHideAbility(hero, ChenQ2_ID, true)
        call UnitAddAbility(hero, ChenQ3_ID)
        call UnitMakeAbilityPermanent(hero, true, ChenQ3_ID)
        call BlzUnitHideAbility(hero, ChenQ3_ID, true)
        call UnitAddAbility(hero, ChenAirW_ID)
        call UnitMakeAbilityPermanent(hero, true, ChenAirW_ID)
        call BlzUnitHideAbility(hero, ChenAirW_ID, true)
        call UnitAddAbility(hero, ChenAirR_ID)
        call UnitMakeAbilityPermanent(hero, true, ChenAirR_ID)
        call BlzUnitHideAbility(hero, ChenAirR_ID, true)
        call ChenF.ChenF_Start(hero)
        call Chen_UpdateAbilities(hero)
    endfunction

    // TEST (Escape): реген F сразу, КД W2/R2 сбросить. Адаптер TEST сам снимает КД Q..G.
    function Chen_ResetForTest takes unit hero returns nothing
        call Chen_Register(hero)
        call ChenF.ChenF_Reset(hero)
        call ChenAir.reset(hero)
        call BlzEndUnitAbilityCooldown(hero, ChenQ2_ID)
        call BlzEndUnitAbilityCooldown(hero, ChenQ3_ID)
        call BlzEndUnitAbilityCooldown(hero, ChenAirW_ID)
        call BlzEndUnitAbilityCooldown(hero, ChenAirR_ID)
        call BlzEndUnitAbilityCooldown(hero, ChenW2_ID)
        call BlzEndUnitAbilityCooldown(hero, ChenR2_ID)
    endfunction

    // ==================== F: вход из DmgSys ====================
    // Блокировка в самом начале события урона.
    function ChenF_OnDamaged takes unit hero returns boolean
        call Chen_Register(hero)
        return ChenF.ChenF_Hit(hero)
    endfunction

    // ==================== G: All-Seeing Eye ====================
    function ChenG_Fraction takes unit c, unit td, integer abilityId, boolean attack returns real
        if not attack and abilityId != ChenW_ID and abilityId != ChenW2_ID then
            return 0.0
        endif
        if GetHeroLevel(c) < ChenG_Level or GetUnitAbilityLevel(c, ChenG_ID) == 0 or IsUnitIllusion(c) or not IsUnitEnemy(td, GetOwningPlayer(c)) or IsUnitType(td, UNIT_TYPE_STRUCTURE) then
            return 0.0
        endif
        if LoadReal(ChenTable, GetHandleId(c), 7) > TimerGetElapsed(HealRegenClock) then
            return ChenG_Empowered
        endif
        return ChenG_Pierce
    endfunction

    function ChenG_OnAttack takes unit c, unit td returns nothing
        local real fraction = ChenG_Fraction(c, td, 0, true)
        local integer variant
        local real z
        local real angle
        if fraction <= 0.0 or not SpellBool(td) then
            return
        endif
        set variant = ModuloInteger(LoadInteger(ChenTable, GetHandleId(c), 8) + 1, 3)
        call SaveInteger(ChenTable, GetHandleId(c), 8, variant)
        set z = ChenG_HitHeight + GetUnitFlyHeight(td)
        set angle = GAngle(c, td)*bj_RADTODEG
        if variant == 1 then
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_G_TouchA.mdx", GetUnitX(td), GetUnitY(td), angle, 1.20, 1.04, z))
        elseif variant == 2 then
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_G_TouchB.mdx", GetUnitX(td), GetUnitY(td), angle, 1.13, 1.12, z))
        else
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_G_TouchC.mdx", GetUnitX(td), GetUnitY(td), angle, 1.17, 1.0, z))
        endif
        if fraction > ChenG_Pierce then
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_G_EmpoweredHit.mdx", GetUnitX(td), GetUnitY(td), angle, 1.18, 0.78, z))
        endif
    endfunction

    // TEST: стрелка вверх — улучшенная форма (W2/R2), вниз — базовая (W/R). Без нажатий — по уровню героя (25).
    private function Chen_TestArrow takes nothing returns nothing
        local integer k = BlzGroupGetSize(ChenHeroes) - 1
        local unit u
        if GetTriggerEventId() == EVENT_PLAYER_ARROW_UP_DOWN then
            set Chen_TestForm = 2
        else
            set Chen_TestForm = 1
        endif
        loop
            exitwhen k < 0
            set u = BlzGroupUnitAt(ChenHeroes, k)
            if GetUnitTypeId(u) != 0 then
                call Chen_UpdateAbilities(u)
            endif
            set k = k - 1
        endloop
        if Chen_TestForm == 2 then
            call DisplayTimedTextToPlayer(GetTriggerPlayer(), 0, 0, 2.0, "Ch'en: W2 Fleeting Night / R2 Chase")
        else
            call DisplayTimedTextToPlayer(GetTriggerPlayer(), 0, 0, 2.0, "Ch'en: W Sheathed Strike / R Shadowless")
        endif
        set u = null
    endfunction

    // ==================== ВХОДЫ ИЗ CastCheck.j ====================
    function ChenAir_Start takes unit caster, integer id returns nothing
        call ChenAir.cast(caster, id)
    endfunction

    function ChenQ_Start takes unit hero, real x, real y returns nothing
        call Chen_Register(hero)
        call ChenAir.reset(hero)
        call ChenQ.ChenQ_Start(hero, x, y)
    endfunction

    function ChenW_Start takes unit hero, unit target, boolean fleeting returns nothing
        call Chen_Register(hero)
        call ChenAir.reset(hero)
        call ChenW.ChenW_Start(hero, target, fleeting)
    endfunction

    function ChenE_Start takes unit hero, real x, real y returns nothing
        call Chen_Register(hero)
        call ChenAir.reset(hero)
        call ChenE.ChenE_Start(hero, x, y)
    endfunction

    function ChenR_Start takes unit hero, real x, real y, boolean chase returns nothing
        call Chen_Register(hero)
        call ChenAir.reset(hero)
        call ChenR.ChenR_Start(hero, x, y, chase)
    endfunction

    function ChenT_Start takes unit hero, unit target returns nothing
        call Chen_Register(hero)
        call ChenAir.reset(hero)
        call ChenT.ChenT_Start(hero, target)
    endfunction

    private function InitChenSpells takes nothing returns nothing
        local trigger t
        local integer i = 0

        // Только в TEST-карте (библиотека TestHeroAdapter есть лишь там): стрелки вверх/вниз — форма W/R.
        static if LIBRARY_TestHeroAdapter then
            set t = CreateTrigger()
            loop
                exitwhen i > 11
                call TriggerRegisterPlayerKeyEventBJ(t, Player(i), bj_KEYEVENTTYPE_DEPRESS, bj_KEYEVENTKEY_UP)
                call TriggerRegisterPlayerKeyEventBJ(t, Player(i), bj_KEYEVENTTYPE_DEPRESS, bj_KEYEVENTKEY_DOWN)
                set i = i + 1
            endloop
            call TriggerAddAction(t, function Chen_TestArrow)
        endif
        set t = null
    endfunction
endlibrary
