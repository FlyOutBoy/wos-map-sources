
library ChenSpells initializer InitChenSpells uses GearSystems, AAADest
    // =====================================================================================================
    // CH'EN (Arknights, Chi Xiao of Lungmen), MAIN. Ловкость, ближний бой.
    // Скилсет (06.12):
    //   Q Chi Xiao - Unsheath   W Sheathed Strike (с 25 ур. -> W2 Chi Xiao - Fleeting Night, + немота)
    //   E Ascending Strike      R Shadowless на точку, R2 после подброса. Один откат.
    //   T Heavenly Sigh (дракон Chi Xiao, до 3 отскоков)
    //   F Percepting Heart (пассив: реген без урона, удар по регену -> 1 с защиты)
    //   G All-Seeing Eye (с 12 ур.): снимаемый бафф скорости и пробития щитов.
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
    // ChenTable: 0 регистрация, 1 ChenF, 2 форма W, 5 подброс, 6 конец защиты, 7 конец усиления T.
    // 8 — очередность G, 9 — ChenAir у Чэнь, 10 — захват подброса у цели.
    // =====================================================================================================
    globals
        // ==================== ТИК ГЕРОЯ ====================
        // Номера k: 1 ChenQ, 2 ChenW, 3 ChenE, 4 ChenLaunch (подброс врагов E), 5 ChenR, 6 ChenT, 7 ChenF (пока есть Чэнь).
        private group ChenPending = CreateGroup()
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
        integer Chen_UpgradeLevel = 25 // с 25 ур.: W -> W2 Fleeting Night, F — иммунитет к контролю в защите
        integer Chen_TestForm = 0 // TEST (стрелки): 0 по уровню героя, 1 базовая форма, 2 улучшенная
        real Chen_Contact = 110.0 // дистанция удара рывка W

        // ==================== Q: Chi Xiao - Unsheath ====================
        integer ChenQ_ID = 'A1C7'
        real ChenQ_Flat = 100.0
        real ChenQ_FlatStep = 0.0
        real ChenQ_AgiBase = 1.0
        real ChenQ_AgiStep = 1.0
        real ChenQ_Range = 800.0 // 14.12: 600 -> 800
        real ChenQ_TrailOffset = 47.0 // начало сетки на -12, при масштабе 3.45 смыкается со спиной
        real ChenQ_TrailSize = 3.45 // 14.12: 2.55 -> 3.45, шлейф длиннее
        real ChenQ_GaleSize = 2.05 // 14.12: шлейф Q в форме дракона, было 1.59
        real ChenQ_WindSize = 1.6 // ветер wos_cf2 при касте, 50% прозрачности (wos_cf1 в карте нет)
        real ChenQ_DecorAoe = 200.0
        real ChenQ_Step = 71.3
        real ChenQ_Width = 110.0
        real ChenQ_Decor = 70.0 // 14.12: Q и воздушный Q ломают декор по области

        // ==================== W: Sheathed Strike / Chi Xiao - Fleeting Night ====================
        integer ChenW_ID = 'A1C8'
        integer ChenW2_ID = 'A1C9' // Chi Xiao - Fleeting Night (с 25 ур.)
        real ChenW_Flat = 100.0
        real ChenW_FlatStep = 0.0
        real ChenW_AgiBase = 1.0
        real ChenW_AgiStep = 1.0
        real ChenW_Stun = 1.0
        real ChenW2_Silence = 1.5
        real ChenW_DashStep = 65.0 // рывок за тик 0.03 (2167/с)
        real ChenW_DashTime = 0.84
        real ChenW_Windup = 0.27 // 15.12: замах до рывка W/W2 0.15 + 0.12 подготовки
        real ChenW_Range = 1000.0
        real Chen_RangeStep = 100.0
        real ChenW_Decor = 15.0

        // ==================== E: Ascending Strike ====================
        integer ChenE_ID = 'A1CA'
        real ChenE_FlatStep = 0.0
        real ChenE_AgiBase = 2.0
        real ChenE_AgiStep = 1.0
        real ChenE_Range = 900.0
        real ChenE_MinRange = 0.0
        real ChenE_DashStep = 78.2
        real ChenE_Width = 150.0 // задевает врагов в 150 от Чэнь (полоса 300)
        real ChenE_Stun = 1.35
        real ChenE_AirTime = 1.32
        real ChenE_Recovery = 0.06

        real ChenE_AirHeight = 280.0
        real ChenE_Decor = 20.0 // 14.12: по всей траектории рывка

        // ==================== R: Shadowless ====================
        integer ChenR_ID = 'A1CB'
        real ChenR_Flat = 0.0
        real ChenR_FlatStep = 0.0
        real ChenR_AgiBase = 0.5
        real ChenR_AgiStep = 0.20
        real ChenR_Aoe = 400.0
        real ChenR_DragonRadius = 180.0 // радиус касания головы на окружности R
        real ChenR_DragonAgi = 3.0 // одно касание дракона на периферии
        real ChenR_Height = 84.0
        real ChenR_SlashSize = 3.24
        real ChenR_FieldHeight = 0.0
        real ChenR_Dash = 250.0 // рывок к центру области (не дальше 250)
        integer ChenR_Cuts = 8 // за 1.2 с
        real ChenR_Time = 1.2
        real ChenR_Offset = 90.0 // Чэнь появляется в 90 от цели разреза
        real ChenR_Decor = 25.0 // 14.12: за каждый прыжок/разрез
        integer ChenR_RequiredLevel = 10
        integer ChenAir_OverrideLevel = 35

        // ==================== T: Heavenly Sigh ====================
        integer ChenT_ID = 'A1CD'
        real ChenT_FinalAgi = 4.0
        real ChenT_Agi = 3.0
        real ChenT_Aoe = 300.0
        real ChenT_Bounce = 700.0 // отскок к ближайшему другому врагу в 700; нет — снова в ту же цель
        integer ChenT_Bounces = 3 // 4 попадания
        real ChenT_PrepareSpeed = 1.75
        real ChenT_Launch = 1.2 / 1.75
        real ChenT_CastEnd = ChenT_Launch + 0.24
        real ChenT_FlightSpeed = 1.35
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
        real ChenT_WakePeriod = 0.21
        real ChenT_EmpowerTime = 10.0
        real ChenT_SpiritFloor = 0.48 // спутник остаётся видимым и в активном навыке
        real ChenT_Decor = 50.0 // 14.12
        real ChenT_PushStep = 44.0 // 14.12: каждый следующий удар T отбрасывает сильнее
        real Chen_Vision = 500.0 // 14.12: обзор вокруг Чэнь во всех навыках
        real ChenCrack_FadeIn = 0.36 // 14.12: трещины TW/T плавно проявляются

        // ==================== F: Percepting Heart ====================
        integer ChenF_ID = 'A1CE'
        integer ChenF_RegenSpell_ID = 'A1CG' // даммик Ablo -> бафф B09E (иконка регена, 600 с)
        integer ChenF_RegenBuff_ID = 'B09E'
        integer ChenF_GuardSpell_ID = 'A1CH' // даммик Ablo -> бафф B09F (1 с)
        integer ChenF_GuardBuff_ID = 'B09F'
        real ChenF_Wait = 10.0 // damage-free seconds at hero levels 12 / 25 / 35
        real ChenF_Wait25 = 9.0
        real ChenF_Wait35 = 8.0
        integer ChenF_Level12 = 12
        real ChenF_RegenMax = 0.007
        real ChenF_RegenMissing = 0.03
        real ChenF_Guard = 1.0 // защита после удара по регену

        // ==================== G: All-Seeing Eye ====================
        integer ChenG_ID = 'A1CF'
        integer ChenG_Level = 12
        real ChenG_Pierce = 0.30
        real ChenG_Step = 0.05
        real ChenG_Bonus = 0.20
        real ChenG_Duration = 7.0
        integer ChenG_Level3 = 35
        integer ChenG_Buff_ID = 'BcGB'
        private integer ChenG_BuffSpell_ID = 'AcGB'
        private integer ChenG_AS1_ID = 'AcG1'
        private integer ChenG_AS2_ID = 'AcG2'
        private integer ChenG_AS3_ID = 'AcG3'
        private integer ChenG_Movement_ID = 'AcGM'
        private integer ChenG_RankKey = 16
        private integer ChenG_MarkKey = 17
        private real ChenR_HealthCost = 0.15
        integer ChenG_UntilKey = 15
        real ChenG_HitHeight = 68.0

        // Воздушные продолжения. Варианты с каплей предупреждают о расходе здоровья.
        integer ChenAir_QLevel = 10
        integer ChenRCost_ID = 'ArPG'
        private integer ChenR_ButtonKey = 18
        private integer ChenR_LastFormKey = 19
        integer ChenAirRCost_ID = 'ArP3'
        integer ChenQ2_ID = 'AqC2'
        integer ChenQ3_ID = 'AqC3'
        real ChenQ3_Agi = 3.0
        real ChenAir_KickStep = 0.2
        integer ChenQ3_Ticks = 10 // 0,30 с на цель
        integer ChenQ3_Contact = 5
        integer ChenQ3_Return = 7
        real ChenQ3_Reach = 117.0
        real ChenQ3_Arc = 66.0
        real ChenQ3_Size = 1.91
        real ChenR_ShadowZ = 5.0
        real ChenR_ShadowSpeed = 0.64
        real ChenAir_EchoSpeed = 0.62
        integer ChenAirW_ID = 'AwC3'
        integer ChenAirR_ID = 'ArC3'
        real ChenAir_Window = 0.50
        real ChenAir_Height = 345.0
        real ChenAir_KickFlat = 65.0
        real ChenAir_KickAgi = 0.7
        real ChenAir_WTime = 1.20
        real ChenAir_WHeight = 390.0
        real ChenAir_QAgi = 4.0 // пять ударов и двойной пинок
        real ChenAir_QWeight = 7.0
        real ChenAir_Range = 320.0
        integer ChenAir_PassTicks = 7
        integer ChenAir_Passes = 6
        integer ChenAir_Contact = 3 // середина прохода, 0..6
        real ChenAir_CutSize = 5.32
        real ChenAir_WindSize = 1.84
        real ChenQ_RendSize = 1.98
        real ChenW_FaultSize = 1.74
        real ChenE_DragonSize = 1.94
        real ChenT_RangeBonus = 250.0
        real ChenT_BonusAgi = 1.0 // на весь приём, включая многоударные серии
        real ChenT_ReduceCD = 4.0
        real ChenT_Push = 66.0
        real ChenT_FlightScale = 2.04
        private integer array ChenShakeTicks
        private integer ChenShakeCount = 0
    endglobals

    // ==================== ТИК ГЕРОЯ: включить / выключить способность k ====================
    private function ChenF_WaitFor takes unit c returns real
        if GetHeroLevel(c) >= ChenG_Level3 then
            return ChenF_Wait35
        elseif GetHeroLevel(c) >= Chen_UpgradeLevel then
            return ChenF_Wait25
        endif
        return ChenF_Wait
    endfunction

    // 14.12: прикреплённый к юниту эффект НЕ масштабируется во время игры — BlzSetSpecialEffectScale
    // на прикреплении меняет трансформацию точки крепления юнита (Чэнь «росла» в навыках, часы F
    // увеличивались). Размер scale запечён в сами модели (tools/build_chen_main_models.py).
    private function Chen_Attach takes string path, unit target, string socket, real scale returns effect
        return AddSpecialEffectTarget(path, target, socket)
    endfunction

    // 14.12: обзор вокруг точки навыка (все навыки Чэнь дают видимость).
    private function Chen_See takes unit c, real x, real y, real time returns nothing
        call VisionTimed(GetOwningPlayer(c), x, y, Chen_Vision, time)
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

    // 14.12: трещина на земле (TW / T) проявляется плавно до непрозрачности, без вспышки ранних ключей модели.
    // Модель (только Death) играет явно; в конце эффект скрыт и удалён — повтор Death при удалении не виден.
    private struct ChenCrack
        private static integer array m_ChenCrack
        private static integer MUI_ChenCrack = -1
        effect e
        real r
        real life

        static method ChenCrack_Loop takes nothing returns nothing
            local thistype this
            local integer i = 0
            loop
                exitwhen i > MUI_ChenCrack
                set this = m_ChenCrack[i]
                set r = r + 0.03
                if r >= life then
                    call BlzSetSpecialEffectAlpha(e, 0)
                    call DestroyEffect(e)
                    set e = null
                    set m_ChenCrack[i] = m_ChenCrack[MUI_ChenCrack]
                    set MUI_ChenCrack = MUI_ChenCrack - 1
                    set i = i - 1
                    if MUI_ChenCrack == -1 then
                        call ChenTick_Off(9)
                    endif
                    call this.destroy()
                elseif r < ChenCrack_FadeIn then
                    call BlzSetSpecialEffectAlpha(e, R2I(255.0*r/ChenCrack_FadeIn))
                else
                    call BlzSetSpecialEffectAlpha(e, 255)
                endif
                set i = i + 1
            endloop
        endmethod

        static method spawn takes string path, real x, real y, real facing, real scale, real height, real time returns nothing
            local thistype this = thistype.create()
            set MUI_ChenCrack = MUI_ChenCrack + 1
            set m_ChenCrack[MUI_ChenCrack] = this
            set e = EffectSpawn(path, x, y, facing, 1.0, scale, height)
            call BlzSetSpecialEffectAlpha(e, 0)
            call BlzPlaySpecialEffect(e, ANIM_TYPE_DEATH)
            set r = 0.0
            set life = time
            if MUI_ChenCrack == 0 then
                call ChenTick_On(9)
            endif
        endmethod
    endstruct
    function ChenG_Active takes unit c returns boolean
        return GetUnitAbilityLevel(c, ChenG_Buff_ID) > 0 and LoadReal(ChenTable, GetHandleId(c), ChenG_UntilKey) > TimerGetElapsed(HealRegenClock)
    endfunction

    private function ChenG_ChangeMovement takes unit c, integer rank, boolean add returns nothing
        static if LIBRARY_WOSTestMinimalRuntime then
            call UnitAddAbility(c, ChenG_Movement_ID)
            call AddSpellLevel(c, ChenG_Movement_ID, rank, add)
        else
            call UnitAddAbility(c, 'A01C')
            call UnitMakeAbilityPermanent(c, true, 'A01C')
            call AddSpellLevel(c, 'A01C', rank*3, add)
        endif
    endfunction

    private function ChenG_Clear takes unit c returns nothing
        local integer h = GetHandleId(c)
        local integer rank = LoadInteger(ChenTable, h, ChenG_RankKey)
        if rank == 0 then
            return
        endif
        call RemoveSavedInteger(ChenTable, h, ChenG_RankKey)
        call RemoveSavedReal(ChenTable, h, ChenG_UntilKey)
        call DestroyEffect(LoadEffectHandle(ChenTable, h, ChenG_MarkKey))
        call RemoveSavedHandle(ChenTable, h, ChenG_MarkKey)
        call ChenG_ChangeMovement(c, rank, false)
        call UnitRemoveAbility(c, ChenG_AS1_ID)
        call UnitRemoveAbility(c, ChenG_AS2_ID)
        call UnitRemoveAbility(c, ChenG_AS3_ID)
        call UnitRemoveAbility(c, ChenG_Buff_ID)
    endfunction

    function ChenAir_IsFollowup takes integer id returns boolean
        return id == ChenQ2_ID or id == ChenQ3_ID or id == ChenAirR_ID or id == ChenAirW_ID or id == ChenAirRCost_ID
    endfunction

    private function ChenAir_QLeft takes unit c returns real
        return RMaxBJ(0.0, LoadReal(ChenTable, GetHandleId(c), ChenQ2_ID) - TimerGetElapsed(HealRegenClock))
    endfunction

    private function ChenR_CanPay takes unit c, boolean aerial returns boolean
        local integer previous = LoadInteger(ChenTable, GetHandleId(c), ChenR_LastFormKey)
        return GetHeroLevel(c) >= ChenAir_OverrideLevel and ChenG_Active(c) and ((aerial and previous == ChenR_ID) or (not aerial and previous == ChenAirR_ID))
    endfunction

    private function ChenAir_SetCooldown takes unit c, integer id, real left returns nothing
        local real current = BlzGetUnitAbilityCooldownRemaining(c, id)
        if left <= 0.0 then
            if current > 0.0 then
                call BlzEndUnitAbilityCooldown(c, id)
            endif
        elseif RAbsBJ(left - current) > 0.06 then
            call BlzStartUnitAbilityCooldown(c, id, left)
        endif
    endfunction

    // The ground ability owns the shared R cooldown. The currently visible
    // button can be the ground or air version, with a paid variant of each.
    private function ChenR_ShowButton takes unit c, boolean aerial returns integer
        local integer h = GetHandleId(c)
        local integer current = LoadInteger(ChenTable, h, ChenR_ButtonKey)
        local integer next = ChenR_ID
        local real left = BlzGetUnitAbilityCooldownRemaining(c, ChenR_ID)
        if aerial then
            set next = ChenAirR_ID
        endif
        if left > 0.0 and ChenR_CanPay(c, aerial) then
            set next = ChenRCost_ID
            if aerial then
                set next = ChenAirRCost_ID
            endif
            set left = 0.0
        endif
        if next != ChenR_ID then
            call ChenAir_SetCooldown(c, next, left)
        endif
        if current == 0 then
            set current = ChenR_ID
        endif
        if current != next then
            call BlzUnitHideAbility(c, current, true)
            call BlzUnitHideAbility(c, next, false)
            call SaveInteger(ChenTable, h, ChenR_ButtonKey, next)
        endif
        return next
    endfunction

    private function ChenR_Spend takes unit c, boolean aerial returns nothing
        local integer formId = ChenR_ID
        if BlzGetUnitAbilityCooldownRemaining(c, ChenR_ID) > 0.0 then
            call SetWidgetLife(c, RMaxBJ(0.406, GetWidgetLife(c)*(1.0 - ChenR_HealthCost)))
        else
            call BlzStartUnitAbilityCooldown(c, ChenR_ID, BlzGetUnitAbilityCooldown(c, ChenR_ID, GetUnitAbilityLevel(c, ChenR_ID) - 1))
        endif
        if aerial then
            set formId = ChenAirR_ID
        endif
        call SaveInteger(ChenTable, GetHandleId(c), ChenR_LastFormKey, formId)
    endfunction

    // ==================== ФОРМА: W/W2 ====================
    // W2 добавляется заранее и открывается с 25 уровня.
    // Улучшенная форма открывается с 25 уровня. TEST: стрелка вниз возвращает базовую W.
    // При смене формы оставшийся КД W переходит на новую кнопку.
    // Зовут: Chen_Register, ChenF_Loop (сменился уровень героя / W / R), TEST-стрелки.
    function Chen_UpdateAbilities takes unit hero returns nothing
        local integer h = GetHandleId(hero)
        local player p = GetOwningPlayer(hero)
        local boolean up = GetHeroLevel(hero) >= Chen_UpgradeLevel and Chen_TestForm != 1 // 25
        local boolean upW = up and GetUnitAbilityLevel(hero, ChenW_ID) > 0
        local real cd
        local integer rank = 1
        if LoadInteger(ChenTable, h, 9) != 0 then
            return
        endif
        if GetHeroLevel(hero) >= ChenF_Level12 then
            if GetUnitAbilityLevel(hero, ChenF_ID) == 0 then
                call UnitAddAbility(hero, ChenF_ID)
                call UnitMakeAbilityPermanent(hero, true, ChenF_ID)
            endif
        else
            call UnitRemoveAbility(hero, ChenF_ID)
        endif
        if GetHeroLevel(hero) >= ChenG_Level then
            if GetUnitAbilityLevel(hero, ChenG_ID) == 0 then
                call UnitAddAbility(hero, ChenG_ID)
                call UnitMakeAbilityPermanent(hero, true, ChenG_ID)
            endif
            if GetHeroLevel(hero) >= ChenG_Level3 then
                set rank = 3
            elseif GetHeroLevel(hero) >= Chen_UpgradeLevel then
                set rank = 2
            endif
            if GetUnitAbilityLevel(hero, ChenG_ID) != rank then
                set cd = BlzGetUnitAbilityCooldownRemaining(hero, ChenG_ID)
                call SetUnitAbilityLevel(hero, ChenG_ID, rank)
                if cd > 0.0 then
                    call BlzStartUnitAbilityCooldown(hero, ChenG_ID, cd)
                endif
            endif
        else
            call UnitRemoveAbility(hero, ChenG_ID)
            call ChenG_Clear(hero)
        endif
        call SetUnitAbilityLevel(hero, ChenQ2_ID, IMaxBJ(1, GetUnitAbilityLevel(hero, ChenQ_ID)))
        call SetUnitAbilityLevel(hero, ChenQ3_ID, IMaxBJ(1, GetUnitAbilityLevel(hero, ChenQ_ID)))
        call SetUnitAbilityLevel(hero, ChenAirW_ID, IMaxBJ(1, GetUnitAbilityLevel(hero, ChenW_ID)))
        call SetUnitAbilityLevel(hero, ChenAirR_ID, IMaxBJ(1, GetUnitAbilityLevel(hero, ChenR_ID)))
        call SetUnitAbilityLevel(hero, ChenAirRCost_ID, IMaxBJ(1, GetUnitAbilityLevel(hero, ChenR_ID)))
        call SetUnitAbilityLevel(hero, ChenRCost_ID, IMaxBJ(1, GetUnitAbilityLevel(hero, ChenR_ID)))
        if GetUnitAbilityLevel(hero, ChenW2_ID) == 0 then
            call UnitAddAbility(hero, ChenW2_ID)
            call UnitMakeAbilityPermanent(hero, true, ChenW2_ID)
            call SetPlayerAbilityAvailable(p, ChenW2_ID, false)
        endif
        call SetUnitAbilityLevel(hero, ChenW2_ID, IMaxBJ(1, GetUnitAbilityLevel(hero, ChenW_ID)))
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

    private function Chen_Line takes unit c, string path, real length returns nothing
        local integer h = GetHandleId(c)
        local real now = TimerGetElapsed(HealRegenClock)
        if LoadReal(ChenTable, h, 13) <= now then
            call MakeSoundVolume(path, 112)
            call SaveReal(ChenTable, h, 13, now + length)
        endif
    endfunction

    private function Chen_Blood takes unit victim returns nothing
        call DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\Other\\Stampede\\StampedeMissileDeath.mdl", victim, "chest"))
    endfunction

    private function Chen_Steel takes integer n returns nothing
        if n == 0 then
            call MakeSoundVolume("war3mapImported\\Hero_AlterSaber_Atk1", 76)
        elseif n == 1 then
            call MakeSoundVolume("war3mapImported\\Hero_AlterSaber_Atk2", 59)
        elseif n == 2 then
            call MakeSoundVolume("war3mapImported\\Hero_AlterSaber_Atk3", 83)
        elseif n == 3 then
            call MakeSoundVolume("war3mapImported\\Hero_AlterSaber_Atk4", 83)
        else
            call MakeSoundVolume("war3mapImported\\Hero_AlterSaber_Atk5", 77)
        endif
    endfunction

    private function Chen_Slice takes integer n returns nothing
        if n == 0 then
            call MakeSoundVolume("war3mapImported\\wos_CX3_Edge1", 88)
        elseif n == 1 then
            call MakeSoundVolume("war3mapImported\\wos_CX3_Edge2", 87)
        else
            call MakeSoundVolume("war3mapImported\\wos_CX3_Edge3", 90)
        endif
    endfunction

    // На время активного навыка спутник уступает место его собственной анимации.
    private function Chen_Dim takes unit c, real duration returns nothing
        local integer h = GetHandleId(c)
        call SaveReal(ChenTable, h, 11, RMaxBJ(LoadReal(ChenTable, h, 11), TimerGetElapsed(HealRegenClock) + duration))
    endfunction

    private function Chen_Gale takes unit c, real a, real z returns effect
        local effect gust = EffectSpawn("war3mapImported\\wos_CX3_Q_Gale.mdx", GetUnitX(c), GetUnitY(c), a*bj_RADTODEG, 1.0, 1.59, z)
        call BlzPlaySpecialEffect(gust, ANIM_TYPE_STAND)
        return gust
    endfunction

    // Один оборот Stand. Положение головы для урона совпадает с фазой вращения модели.
    private struct ChenOrbit
        effect loopFX
        group struck
        real x
        real y
        real duration
        real damage

        static method beginLap takes unit caster, real cx, real cy, real height, real time returns thistype
            local thistype this = thistype.create()
            set x = cx
            set y = cy
            set duration = time
            set damage = ChenR_DragonAgi*GetHeroAgi(caster, true)
            set struck = CreateGroup()
            set loopFX = EffectSpawn("war3mapImported\\wos_CX3_R_Eclipse.mdx", x, y, 0.0, 1.0, ChenR_Aoe/400.0, height)
            call BlzPlaySpecialEffectWithTimeScale(loopFX, ANIM_TYPE_STAND, 1.20/time)
            call Chen_Dim(caster, time)
            return this
        endmethod

        method sweep takes unit caster, real elapsed, integer id returns nothing
            local real a = 2.0*bj_PI*RMinBJ(1.0, elapsed/duration)
            local real px = x + ChenR_Aoe*Cos(a)
            local real py = y + ChenR_Aoe*Sin(a)
            local integer k
            local unit target
            call GroupEnumUnitsInRange(ChenGroup, px, py, ChenR_DragonRadius, null)
            set k = BlzGroupGetSize(ChenGroup) - 1
            loop
                exitwhen k < 0
                set target = BlzGroupUnitAt(ChenGroup, k)
                if not IsUnitInGroup(target, struck) and IsUnitEnemy(target, GetOwningPlayer(caster)) and not IsUnitType(target, UNIT_TYPE_STRUCTURE) and SpellBool(target) then
                    call GroupAddUnit(struck, target)
                    call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_R_Split.mdx", GetUnitX(target), GetUnitY(target), a*bj_RADTODEG + 90.0, 1.25, 1.85, 75.0 + GetUnitFlyHeight(target)))
                    call Chen_Blood(target)
                    call DamageSource(id)
                    call dmgmag(caster, target, damage)
                endif
                set k = k - 1
            endloop
            call GroupClear(ChenGroup)
            set target = null
        endmethod

        method plunge takes unit target returns nothing
            call BlzSetSpecialEffectAlpha(loopFX, 0)
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_Air_Devour.mdx", GetUnitX(target), GetUnitY(target), 180.0, 1.48, 1.0, GetUnitFlyHeight(target) + 68.0))
        endmethod

        method finishLap takes nothing returns nothing
            call DestroyGroup(struck)
            call DestroyEffect(loopFX)
            set struck = null
            set loopFX = null
            call this.destroy()
        endmethod
    endstruct

    private function Chen_Arc takes unit target, real angle, real scale, boolean blue returns nothing
        local real z = GetUnitFlyHeight(target) + 112.0
        if blue then
            call DestroyEffect(EffectSpawnColor("war3mapImported\\wos_slashbluekojiro.mdx", GetUnitX(target), GetUnitY(target), angle*bj_RADTODEG + 90.0, ChenAir_EchoSpeed, scale*0.94, z, 124, 170, 255, 221))
        else
            call DestroyEffect(EffectSpawnColor3("war3mapImported\\wos_animeslashfinalanother.mdx", GetUnitX(target), GetUnitY(target), angle*bj_RADTODEG + 60.0, ChenAir_EchoSpeed, scale, z, -32.0, 255, 84, 66, 226))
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
            set scale = scale*1.10
            if n == 0 then
                call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_T_Talon.mdx", GetUnitX(td), GetUnitY(td), angle*bj_RADTODEG, 1.22, 1.79, GetUnitFlyHeight(td) + 45.0))
            endif
        endif
        if n == 0 then
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_Q3_Crown.mdx", GetUnitX(td), GetUnitY(td), angle*bj_RADTODEG, 1.24, scale*0.74, GetUnitFlyHeight(td) + 56.0))
        elseif n == 1 then
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_Q3_Rise.mdx", GetUnitX(td), GetUnitY(td), angle*bj_RADTODEG, 1.18, scale*0.78, GetUnitFlyHeight(td) + 56.0))
        else
            call DestroyEffect(EffectSpawn(path, GetUnitX(td), GetUnitY(td), angle*bj_RADTODEG + GetRandomReal(-32.0, 32.0), 1.14, scale*0.89, GetUnitFlyHeight(td) + 56.0))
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
                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_E_LandingImpact.mdx", GetUnitX(u), GetUnitY(u), 0.0, 1.68, 0.96, 0))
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
            set mark = Chen_Attach("war3mapImported\\wos_CX3_E_AirborneMark.mdx", u, "origin", 1.56)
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
        boolean locked
        boolean guarded
        boolean dragon
        effect twin
        ChenOrbit lap
        boolean wShown
        boolean rUsed
        integer qButton
        integer rButton
        group roster
        integer qSlot
        real endX
        real endY
        real fromX
        real fromY
        real markX
        real markY

        private method buttons takes boolean qr, boolean bridge returns nothing
            local integer wid = ChenW_ID
            local integer nextQ = 0
            if qr and GetHeroLevel(c) >= ChenAir_QLevel and GetUnitAbilityLevel(c, ChenQ_ID) > 0 then
                set nextQ = qSlot
                call ChenAir_SetCooldown(c, nextQ, ChenAir_QLeft(c))
            endif
            if qButton != nextQ then
                if qButton != 0 then
                    call BlzUnitHideAbility(c, qButton, true)
                endif
                if nextQ != 0 then
                    call BlzUnitHideAbility(c, nextQ, false)
                endif
                if qButton == 0 or nextQ == 0 then
                    call BlzUnitHideAbility(c, ChenQ_ID, nextQ != 0)
                endif
                set qButton = nextQ
            endif
            set rButton = ChenR_ShowButton(c, qr and not rUsed and GetUnitAbilityLevel(c, ChenR_ID) > 0)
            if LoadBoolean(ChenTable, GetHandleId(c), 2) then
                set wid = ChenW2_ID
            endif
            set bridge = bridge and GetHeroLevel(c) >= Chen_UpgradeLevel and GetUnitAbilityLevel(c, wid) > 0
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
            set qSlot = slot
            set target = null
        endmethod

        private method sweep takes nothing returns nothing
            local integer k = BlzGroupGetSize(roster) - 1
            local unit target
            set mode = 6
            set locked = true
            call StartSpellUnit2(c)
            call SetUnitTimeScale(c, 2.03)
            call SetFly(c, z)
            set power = ChenQ3_Agi*GetHeroAgi(c, true)
            if dragon then
                set power = power + ChenT_BonusAgi*GetHeroAgi(c, true)
            endif
            set side = -1.0
            call MakeSoundVolume("war3mapImported\\wos_CX3_Sweep", 94)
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
                call Chen_Dim(c, (ChenQ3_Ticks*BlzGroupGetSize(roster) + ChenQ3_Return)*0.03)
                set twin = Chen_Gale(c, angle, z + 70.0)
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
            if lap != 0 then
                call lap.finishLap()
                set lap = 0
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
            set rUsed = false
            set qButton = 0
            set rButton = 0
            set wShown = false
            set twin = null
            set lap = 0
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
            local boolean q = id == ChenQ2_ID or id == ChenQ3_ID
            local boolean aerialR = id == ChenAirR_ID or id == ChenAirRCost_ID
            if this == 0 or locked or not SpellBool(td) or GearCCProtected(td) or not IsUnitEnemy(td, GetOwningPlayer(caster)) then
                call BlzEndUnitAbilityCooldown(caster, id)
                return
            endif
            if id == ChenAirW_ID then
                if not wShown or (mode != 0 and mode != 2 and mode != 5) or tick*0.03 >= ChenAir_Window then
                    call BlzEndUnitAbilityCooldown(caster, id)
                    return
                endif
            elseif mode != 0 and mode != 3 then
                call BlzEndUnitAbilityCooldown(caster, id)
                return
            elseif q then
                if id != qButton or ChenAir_QLeft(c) > 0.0 then
                    call ChenAir_SetCooldown(c, id, ChenAir_QLeft(c))
                    return
                endif
                call SaveReal(ChenTable, GetHandleId(c), ChenQ2_ID, TimerGetElapsed(HealRegenClock) + BlzGetUnitAbilityCooldownRemaining(c, id))
            elseif aerialR then
                if id != rButton or rUsed or (BlzGetUnitAbilityCooldownRemaining(c, ChenR_ID) > 0.0 and not ChenR_CanPay(c, true)) or not UnitAddAbility(td, 'Avul') then
                    call BlzEndUnitAbilityCooldown(caster, id)
                    return
                endif
                set guarded = true
                set id = ChenAirR_ID
                set rUsed = true
                call ChenR_Spend(c, true)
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
                if LoadBoolean(ChenTable, GetHandleId(c), 2) then
                    set wid = ChenW2_ID
                endif
                set lvl = GetUnitAbilityLevel(c, wid)
                call BlzStartUnitAbilityCooldown(c, ChenAirW_ID, BlzGetUnitAbilityCooldown(c, ChenAirW_ID, GetUnitAbilityLevel(c, ChenAirW_ID) - 1))
                set mode = 3
                call Chen_Place(c, td, angle, -85.0)
                call BlzSetUnitFacingEx(c, angle*bj_RADTODEG)
                call SetUnitAnimationByIndex(c, 7)
                call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_E_AscendingStrike.mdx", GetUnitX(td), GetUnitY(td), angle*bj_RADTODEG, 1.45, 2.52, height))
                call MakeSoundVolume("war3mapImported\\Hero_Mahoraga_Q2 2", 93)
                call DamageSource(id)
                set power = ChenAir_KickFlat + (ChenAir_KickAgi + ChenAir_KickStep*(lvl - 1))*GetHeroAgi(c, true)
                if dragon then
                    set power = power + ChenT_BonusAgi*GetHeroAgi(c, true)
                endif
                call Chen_Blood(td)
                call dmgphys(c, td, power)
                call DecorRemove(c, GetUnitX(td), GetUnitY(td), 150.0, ChenW_Decor)
                if GetWidgetLife(td) > 0.405 then
                    call StunUnit(c, td, ChenAir_WTime)
                    call this.buttons(true, false)
                    if dragon then
                        call Chen_Dim(c, 0.6)
                        call ChenCrack.spawn("war3mapImported\\wos_CX3_W_Faultline.mdx", GetUnitX(td), GetUnitY(td), angle*bj_RADTODEG, ChenW_FaultSize, 20.0, 1.48)
                    endif
                endif
                return
            endif
            set locked = true
            call GearPauseSpellImmediate(td, true)
            if id == ChenQ2_ID then
                set mode = 1
                set power = ChenAir_QAgi
                if dragon then
                    set power = power + ChenT_BonusAgi
                endif
                set power = power*GetHeroAgi(c, true)/ChenAir_QWeight
                call StartSpellUnit2(c)
                call Chen_Place(c, td, angle, -105.0)
                call BlzSetUnitFacingEx(c, angle*bj_RADTODEG)
                call SetUnitTimeScale(c, 2.1)
            else
                set mode = 4
                set lvl = GetUnitAbilityLevel(c, ChenR_ID)
                set power = ChenAir_Passes*(ChenR_AgiBase + ChenR_AgiStep*(lvl - 1))
                if dragon then
                    set power = power + ChenT_BonusAgi
                endif
                set power = power*GetHeroAgi(c, true)
                set side = 1.0
                call StartSpellUnit(c)
                call SetUnitTimeScale(c, 3.28)
                call MakeSoundVolume("war3mapImported\\Hero_DarkShiki_T4", 120)
                call Chen_Line(c, "war3mapImported\\wos_CX3_VoiceR1", 1.07)
            endif
            call SetFly(c, z)
            call SetFly(td, z)
            if dragon then
                if mode == 4 then
                    set lap = ChenOrbit.beginLap(c, GetUnitX(td), GetUnitY(td), z + 68.0, (ChenAir_PassTicks*(ChenAir_Passes - 2) + ChenAir_Contact + 1)*0.03)
                    call GroupAddUnit(lap.struck, td) // дракон не наносит второй урон основной цели
                    call Chen_Dim(c, ChenAir_PassTicks*ChenAir_Passes*0.03 + 0.38)
                else
                    call Chen_Dim(c, 1.0)
                    set twin = Chen_Gale(c, angle, z + 70.0)
                endif
            endif
        endmethod

        private method skyStrike takes real facing returns nothing
            local integer n = ModuloInteger(cuts - 1, 3)
            local real x = GetUnitX(td)
            local real y = GetUnitY(td)
            local real roll = side*GetRandomReal(16.0, 59.0)
            local real yaw = facing + GetRandomReal(-68.0, 68.0)
            local real size = ChenAir_CutSize
            local string path = "war3mapImported\\wos_CX3_Air_Dawn.mdx"
            if n == 1 then
                set path = "war3mapImported\\wos_CX3_Air_Frost.mdx"
            elseif n == 2 then
                set path = "war3mapImported\\wos_CX3_Air_Dusk.mdx"
            endif
            if cuts == ChenAir_Passes then
                set size = size*1.15
                call MakeSoundVolume("war3mapImported\\Hero_DarkShiki_T3", 107)
            elseif n == 0 then
                call MakeSoundVolume("war3mapImported\\Hero_Raiden_Q_01", 102)
            elseif n == 1 then
                call MakeSoundVolume("war3mapImported\\Hero_Raiden_Q_02", 104)
            else
                call MakeSoundVolume("war3mapImported\\Hero_Raiden_Q_03", 104)
            endif
            call Chen_Blood(td)
            call DecorRemove(c, x, y, 150.0, ChenR_Decor) // 14.12: 25 за каждый пролёт R2
            call DestroyEffect(EffectSpawn4(path, x, y, yaw, 1.15, size, z + 66.0, roll))
            call DestroyEffect(EffectSpawn4("war3mapImported\\wos_CX3_Air_Gust.mdx", x, y, GetRandomReal(0.0, 360.0), 1.08, ChenAir_WindSize, z + 52.0, GetRandomReal(-32.0, 32.0)))
            call DestroyEffect(EffectSpawnColor("war3mapImported\\wos_whiteakihared.mdx", x, y, yaw, 1.56, 1.82, z + 54.0, 255, 93, 56, 212))
            if ModuloInteger(cuts, 2) == 0 then
                call DestroyEffect(EffectSpawn4("war3mapImported\\wos_acg_bbb.mdx", x, y, yaw + 73.0, 1.72, 1.58, z + 48.0, -roll))
            endif
        endmethod

        private method drawCut takes nothing returns nothing
            local integer n = ModuloInteger(cuts, 3)
            local real size = ChenQ3_Size
            local string path = "war3mapImported\\wos_CX3_Q3_Rise.mdx"
            if dragon then
                set size = size*1.13
            endif
            if n == 2 then
                set path = "war3mapImported\\wos_CX3_Q3_Fall.mdx"
            elseif n == 0 then
                set path = "war3mapImported\\wos_CX3_Q3_Crown.mdx"
            endif
            call DestroyEffect(EffectSpawn(path, GetUnitX(td), GetUnitY(td), angle*bj_RADTODEG + side*24.0, 0.97, size, GetUnitFlyHeight(td) + 57.0))
            if BlzGroupGetSize(roster) == 1 then
                call MakeSoundVolume("war3mapImported\\wos_CX3_Coda", 106)
            else
                call Chen_Steel(ModuloInteger(cuts + 1, 5))
            endif
            call Chen_Blood(td)
            call DecorRemove(c, GetUnitX(td), GetUnitY(td), ChenQ_DecorAoe, ChenQ_Decor) // 14.12: воздушный Q — 70 по области
            call DamageSource(ChenQ3_ID)
            call dmgphys(c, td, power)
        endmethod

        private method crossTo takes real x, real y, real zNow returns nothing
            if PathableCheck(x, y) then
                call SetUnitX(c, x)
                call SetUnitY(c, y)
            endif
            call SetFly(c, zNow)
            if twin != null then
                call Chen_MoveFX(twin, x + 97.0*Cos(angle), y + 97.0*Sin(angle), zNow + 69.0, angle)
            endif
        endmethod

        private method sweepStep takes nothing returns nothing
            local integer frame = ModuloInteger(tick - 1, ChenQ3_Ticks)
            local real t
            local real dist
            local real x
            local real y
            local ChenLaunch lift
            if frame == 0 then
                set td = FirstOfGroup(roster)
                set fromX = GetUnitX(c)
                set fromY = GetUnitY(c)
                if td == null then
                    set markX = endX
                    set markY = endY
                    set angle = Atan2(endY - fromY, endX - fromX)
                else
                    set markX = GetUnitX(td)
                    set markY = GetUnitY(td)
                    set side = -side
                    set angle = GAngle(c, td)
                    set cuts = cuts + 1
                    call SetUnitAnimationByIndex(c, 8 + ModuloInteger(cuts, 2))
                    call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_Q3_Seal.mdx", markX, markY, angle*bj_RADTODEG, 1.16, 1.71, z + 19.0))
                endif
                call BlzSetUnitFacingEx(c, angle*bj_RADTODEG)
                set dist = SR3(c, markX, markY)
                if dist > 108.0 then
                    call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_Q3_Thread.mdx", (fromX + markX)*0.5, (fromY + markY)*0.5, angle*bj_RADTODEG, 1.18, RMinBJ(2.55, dist/335.0), z + 49.0))
                endif
            endif
            if td == null then
                set t = I2R(frame + 1)/ChenQ3_Return
                if frame + 1 >= ChenQ3_Return then
                    call SetUnitX(c, endX)
                    call SetUnitY(c, endY)
                    call this.finish()
                else
                    call this.crossTo(fromX + (endX - fromX)*t, fromY + (endY - fromY)*t, home + (z - home)*(1.0 - t*t))
                endif
                return
            endif
            if frame <= ChenQ3_Contact then
                set t = I2R(frame + 1)/(ChenQ3_Contact + 1)
                set dist = side*ChenQ3_Arc*Sin(bj_PI*t)
                set x = fromX + (markX - fromX)*t - dist*Sin(angle)
                set y = fromY + (markY - fromY)*t + dist*Cos(angle)
                call this.crossTo(x, y, z + 42.0*Sin(bj_PI*t))
                if frame == ChenQ3_Contact and GetUnitTypeId(td) != 0 and SpellBool(td) and IsUnitEnemy(td, GetOwningPlayer(c)) and not GearCCProtected(td) then
                    call this.drawCut()
                endif
            else
                set t = I2R(frame - ChenQ3_Contact)/(ChenQ3_Ticks - ChenQ3_Contact - 1)
                set dist = ChenQ3_Reach*t*(2.0 - t)
                call this.crossTo(markX + dist*Cos(angle), markY + dist*Sin(angle), z + 24.0*Sin(bj_PI*t))
                set lift = ChenLaunch(LoadInteger(ChenTable, GetHandleId(td), 5))
                if lift != 0 and GetUnitTypeId(td) != 0 and GetWidgetLife(td) > 0.405 then
                    call SetFly(td, z + (lift.base - z)*t*t)
                endif
                if frame == ChenQ3_Ticks - 1 then
                    call this.drop(td)
                endif
            endif
        endmethod

        static method update takes unit caster returns nothing
            local thistype this = LoadInteger(ChenTable, GetHandleId(caster), 9)
            local integer frame
            local real t
            local real dist
            local real yaw
            if this == 0 then
                if GetUnitTypeId(caster) != 0 and GetUnitAbilityLevel(caster, ChenR_ID) > 0 then
                    call ChenR_ShowButton(caster, false)
                endif
                return
            endif
            // 14.12: обзор вокруг Чэнь во всех воздушных продолжениях (раз в 0.15 с).
            if ModuloInteger(tick, 5) == 0 and GetUnitTypeId(c) != 0 then
                call Chen_See(c, GetUnitX(c), GetUnitY(c), 1.0)
            endif
            if mode == 6 then
                if GetUnitTypeId(c) == 0 or GetWidgetLife(c) <= 0.405 then
                    call this.finish()
                    return
                endif
                set tick = tick + 1
                call this.sweepStep()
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
                else
                    call this.buttons(true, t < ChenAir_Window)
                endif
                return
            endif
            if mode == 3 then
                if t >= ChenAir_WTime or GearCCProtected(td) then
                    call this.finish()
                else
                    call SetFly(td, height*(1.0 - t/ChenAir_WTime) + Parabola(ChenAir_WHeight, ChenAir_WTime, t))
                    call MoveUnit(td, 5.0, angle)
                    call this.buttons(true, false)
                endif
                return
            endif
            if mode == 2 or mode == 5 then
                call this.buttons(false, true)
                if tick <= 8 then
                    call SetFly(td, z*(1.0 - t*t/0.0576))
                    if mode == 2 then
                        call MoveUnit(td, 23.0, angle)
                    endif
                endif
                if tick == 8 then
                    call SetFly(td, 0.0)
                    call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_E_LandingImpact.mdx", GetUnitX(td), GetUnitY(td), 0.0, 1.68, 1.64, 0.0))
                    call MakeSoundVolume("war3mapImported\\wos_CX3_Break", 77)
                endif
                if (tick >= 8 and not wShown) or t >= ChenAir_Window then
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
                    call Chen_Cut(c, td, angle, 2.87, cuts, dragon)
                    call Chen_Blood(td)
                    call DecorRemove(c, GetUnitX(td), GetUnitY(td), ChenQ_DecorAoe, ChenQ_Decor) // 14.12: воздушный Q — 70 по области
                    call DamageSource(ChenQ2_ID)
                    call dmgphys(c, td, power)
                elseif tick == 29 then
                    call SetUnitAnimationByIndex(c, 7)
                elseif tick >= 33 then
                    call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_E_SkyCut.mdx", GetUnitX(td), GetUnitY(td), angle*bj_RADTODEG, 1.4, 2.66, z))
                    call MakeSoundVolume("war3mapImported\\Hero_Erza5_T3", 97)
                    call Chen_Blood(td)
                    call DecorRemove(c, GetUnitX(td), GetUnitY(td), ChenQ_DecorAoe, ChenQ_Decor)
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
            // Семь тиков на пролёт. Дракон заканчивает оборот на предпоследнем ударе.
            set frame = ModuloInteger(tick - 1, ChenAir_PassTicks)
            if frame == 0 then
                call BlinkEff(c)
                set side = -side
                set nextAngle = angle + side*GetRandomReal(0.85, 2.28)
                call BlzSetUnitFacingEx(c, nextAngle*bj_RADTODEG)
                if ModuloInteger(cuts, 3) == 2 then
                    call SetUnitAnimationByIndex(c, 15)
                else
                    call SetUnitAnimationByIndex(c, 8 + ModuloInteger(cuts, 2))
                endif
                if lap != 0 and cuts < ChenAir_Passes - 1 then
                    // Когти идут от положения головы к центру за три тика.
                    set yaw = 360.0*(tick*0.03/lap.duration) + 180.0
                    call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_Air_Fang.mdx", GetUnitX(td), GetUnitY(td), yaw, 1.36, 1.48, z + 62.0))
                endif
            endif
            set dist = ChenAir_Range*(2.0*I2R(frame)/(ChenAir_PassTicks - 1) - 1.0)
            if cuts == ChenAir_Passes and frame > ChenAir_Contact then
                set t = I2R(frame - ChenAir_Contact)/(ChenAir_PassTicks - ChenAir_Contact - 1)
                set dist = 175.0*Sin(t*1.57)
                call SetFly(c, home + (z + 72.0 - home)*(1.0 - t*t))
            else
                call SetFly(c, z + 72.0*Sin(bj_PI*frame/(ChenAir_PassTicks - 1)))
            endif
            call Chen_Place(c, td, nextAngle, dist)
            if lap != 0 and tick*0.03 <= lap.duration + 0.001 then
                call lap.sweep(c, tick*0.03, ChenAirR_ID)
            endif
            if frame == ChenAir_Contact then
                set cuts = cuts + 1
                set yaw = nextAngle*bj_RADTODEG
                call this.skyStrike(yaw)
                if lap != 0 and cuts == ChenAir_Passes - 1 then
                    call lap.plunge(td)
                endif
            endif
            if tick >= ChenAir_Passes*ChenAir_PassTicks then
                call this.release()
                call DamageSource(ChenAirR_ID)
                call dmgphys(c, td, power)
                if GetWidgetLife(td) <= 0.405 then
                    call this.finish()
                    return
                endif
                set mode = 5
                set tick = 0
                // Окно пинка после R остаётся открытым, пока G может снять откат.
                call this.buttons(false, true)
                if wShown then
                    call StunUnit(c, td, ChenAir_Window)
                else
                    call StunUnit(c, td, 0.30)
                endif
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
        boolean dragon
        group pierced

        private method strike takes unit victim returns nothing
            call GroupAddUnit(pierced, victim)
            call Chen_Arc(victim, angle, 3.72, false)
            call DestroyEffect(EffectSpawn4("war3mapImported\\wos_CX3_Q_Rend.mdx", GetUnitX(victim), GetUnitY(victim), angle*bj_RADTODEG + GetRandomReal(-23.0, 23.0), 0.91, ChenQ_RendSize, 84.0 + GetUnitFlyHeight(victim), GetRandomReal(-33.0, 33.0)))
            call Chen_Blood(victim)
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
                    call DecorRemove(c, GetUnitX(c), GetUnitY(c), ChenQ_DecorAoe, ChenQ_Decor) // 14.12: 70 по области на пути
                    call Chen_See(c, GetUnitX(c), GetUnitY(c), 1.2)
                    if dragon then
                        call Chen_MoveFX(trail, GetUnitX(c) + 87.0*Cos(angle), GetUnitY(c) + 87.0*Sin(angle), 91.0, angle)
                    else
                        call Chen_MoveFX(trail, GetUnitX(c) + ChenQ_TrailOffset*Cos(angle), GetUnitY(c) + ChenQ_TrailOffset*Sin(angle), 68.0, angle)
                    endif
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

                    set finish = finish or left <= 0.1
                    if target != null and SR2(c, target) <= ChenQ_Width + 2.0 then
                        set finish = true
                        call this.strike(target)
                        set sounded = true
                        call DecorRemove(c, GetUnitX(target), GetUnitY(target), ChenQ_DecorAoe, ChenQ_Decor)
                    endif
                    if sounded then
                        call MakeSoundVolume("war3mapImported\\Hero_Tomioka_E3", 113)
                    endif
                endif
                if finish then
                    call DestroyGroup(pierced)
                    set pierced = null
                    call BlzSetSpecialEffectTimeScale(trail, 1.65)
                    call DestroyEffect(trail)
                    set trail = null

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
            set dragon = Chen_Boosted(c)
            if dragon then
                set left = left + ChenT_RangeBonus
                set dmg = dmg + ChenT_BonusAgi*GetHeroAgi(c, true)
                call Chen_Dim(c, left*0.03/ChenQ_Step + 0.12)
                set trail = Chen_Gale(c, angle, 91.0)
                call BlzSetSpecialEffectScale(trail, ChenQ_GaleSize) // 14.12: шлейф больше (эффект в мире, не прикреплён)
                call Chen_MoveFX(trail, GetUnitX(c) + 87.0*Cos(angle), GetUnitY(c) + 87.0*Sin(angle), 91.0, angle)
            else
                set trail = EffectSpawn("war3mapImported\\wos_CX3_Q_DashTrail.mdx", GetUnitX(c) + ChenQ_TrailOffset*Cos(angle), GetUnitY(c) + ChenQ_TrailOffset*Sin(angle), angle*bj_RADTODEG, 1.0, ChenQ_TrailSize, 68.0)
                call BlzPlaySpecialEffect(trail, ANIM_TYPE_STAND)
            endif
            // 14.12: ветер при касте, 50% прозрачности.
            call DestroyEffect(EffectSpawnColor("war3mapImported\\wos_cf2.mdx", GetUnitX(c), GetUnitY(c), angle*bj_RADTODEG, 1.0, ChenQ_WindSize, 15.0, 255, 255, 255, 128))
            call Chen_See(c, GetUnitX(c), GetUnitY(c), 1.2)
            call DestroyEffect(Chen_Attach("war3mapImported\\wos_CX3_Q_DrawFlash.mdx", c, "weapon", 1.56))
            call Chen_Line(c, "war3mapImported\\wos_CX3_VoiceQ1", 0.52)
            call MakeSoundVolume("war3mapImported\\wos_CX3_Rush", 81)
            if MUI_ChenQ == 0 then
                call ChenTick_On(1)
            endif
        endmethod
    endstruct

    // ==================== W: Sheathed Strike / Chi Xiao - Fleeting Night ====================
    // КАК РАБОТАЕТ W (W2 — то же + немота 1.5 с):
    //   Start  замах из ножен (анимация 13 x2.0), голос.
    //   Loop   phase 0: на ChenW_Windup (0.27) — рывок (анимация 14, шлейф по направлению движения);
    //          phase 1: рывок к цели 72 за тик до касания (110), дольше 0.84 — W обрывается;
    //          касание -> УДАР из ножен: физ. урон с эффектами атаки (предметы, G через AttackCheck),
    //          стан 1 с (W2: + немота 1.5 с, ответная дуга); phase 2: КОНЕЦ на 0.36 после касания.
    private struct ChenW
        private static integer array m_ChenW
        private static integer MUI_ChenW = -1
        unit c
        unit td
        integer phase // 0 замах, 1 рывок, 2 удар
        real r // прошло (в фазе)
        real dashTime
        real dmg
        boolean fleeting // W2
        effect trail
        boolean dragon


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
                        if r >= ChenW_Windup then // 0.27
                            // РЫВОК.
                            set phase = 1
                            call GearChaseBegin(c)
                            set r = 0.0
                            call SetUnitTimeScale(c, 1.6)
                            call SetUnitAnimationByIndex(c, 14) // Spell 7-2: выпад
                            if fleeting then
                                set trail = EffectSpawn("war3mapImported\\wos_CX3_W_NightTrail.mdx", GetUnitX(c), GetUnitY(c), angle*bj_RADTODEG, 1.0, 2.28, GetUnitFlyHeight(c))
                            else
                                set trail = EffectSpawn("war3mapImported\\wos_CX3_W_ChargeTrail.mdx", GetUnitX(c), GetUnitY(c), angle*bj_RADTODEG, 1.0, 2.28, GetUnitFlyHeight(c))
                            endif
                            call MakeSoundVolume("war3mapImported\\wos_CX3_Rush", 78)
                        endif
                    elseif phase == 1 then
                        call SetUnitFacing(c, angle*bj_RADTODEG)
                        if dist > Chen_Contact then // 110
                            call MoveUnitSteered(c, RMinBJ(ChenW_DashStep, dist - Chen_Contact + 1.0), angle) // 65
                        endif
                        call Chen_MoveFX(trail, GetUnitX(c), GetUnitY(c), GetUnitFlyHeight(c), angle)

                        if SR2(c, td) <= Chen_Contact + 1.0 then
                            // УДАР из ножен.
                            set phase = 2
                            call GearChaseEnd(c)
                            set r = 0.0
                            call DestroyEffect(trail)
                            set trail = null
                            if SpellBool(td) and IsUnitEnemy(td, GetOwningPlayer(c)) then
                                // Он-хит раньше DamageSource: AttackCheck (G, предметы) сам наносит урон со своими источниками.
                                if dragon then
                                    call Chen_Dim(c, 0.90)
                                    call ChenCrack.spawn("war3mapImported\\wos_CX3_W_Faultline.mdx", GetUnitX(td), GetUnitY(td), angle*bj_RADTODEG, ChenW_FaultSize, 20.0, 1.48)
                                endif
                                call Chen_Steel(3)
                                call Chen_Blood(td)
                                set onhit = GearAttackOnHit(c, td, dmg)
                                if fleeting then
                                    call DamageSource(ChenW2_ID)
                                else
                                    call DamageSource(ChenW_ID)
                                endif
                                call dmgphys(c, td, onhit)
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
                                call Chen_Arc(td, angle, 3.03, false)
                                call DestroyEffect(Chen_Attach("war3mapImported\\wos_CX3_W_NightHit.mdx", td, "chest", 1.56))
                                call MyRemoveEff(Chen_Attach("war3mapImported\\wos_CX3_W_SilenceMark.mdx", td, "overhead", 1.56), ChenW2_Silence)
                            else
                                call Chen_Arc(td, angle, 2.92, true)
                                call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_W_SheathImpact.mdx", GetUnitX(td), GetUnitY(td), angle*bj_RADTODEG, 0.91, 2.32, GetUnitFlyHeight(td)))
                                call MyRemoveEff(Chen_Attach("war3mapImported\\wos_CX3_W_StunMark.mdx", td, "overhead", 1.56), ChenW_Stun)
                            endif
                            if not dragon then
                                call MakeSoundVolume("war3mapImported\\wos_CX3_Break", 94)
                            endif
                            call DecorRemove(c, GetUnitX(td), GetUnitY(td), 150.0, ChenW_Decor) // 15
                        elseif r >= dashTime then
                            set finish = true
                        endif
                    elseif dragon and r == 0.21 then
                        call MakeSoundVolume("war3mapImported\\Hero_Mahoraga_Q2 1", 96)
                    elseif not dragon and fleeting and r == 0.24 then
                        call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_W_NightReturn.mdx", GetUnitX(td), GetUnitY(td), angle*bj_RADTODEG, 0.89, 2.63, 0))
                    elseif r >= 0.36 then
                        set finish = true
                    endif
                endif
                if finish then
                    if phase == 1 then
                        call GearChaseEnd(c)
                        if r >= dashTime then
                            if fleeting then
                                call GearChaseWhiff(c, ChenW2_ID)
                            else
                                call GearChaseWhiff(c, ChenW_ID)
                            endif
                        endif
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
            set dashTime = GearChaseTime(c, td, ChenW_DashTime, 0.0, ChenW_DashStep)
            set phase = 0
            set r = 0.0
            set fleeting = NewFleeting
            set trail = null
            set dragon = Chen_Boosted(c)
            if dragon then
                call Chen_Dim(c, ChenW_Windup + dashTime)
            endif
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_W_ChargeStart.mdx", GetUnitX(c), GetUnitY(c), GAngle(c, td)*bj_RADTODEG, 1.17, 2.25, 0))
            set dmg = ChenW_Flat + ChenW_FlatStep*(lvl - 1) + GetHeroAgi(c, true)*(ChenW_AgiBase + ChenW_AgiStep*(lvl - 1))
            if dragon then
                set dmg = dmg + ChenT_BonusAgi*GetHeroAgi(c, true)
            endif
            call StartSpellUnit2(c)
            call BlzSetUnitFacingEx(c, GAngle(c, td)*bj_RADTODEG)
            call SetUnitTimeScale(c, 0.3/ChenW_Windup) // 15.12: замах растянут на всю подготовку (было x2.0 на 0.15)
            call SetUnitAnimationByIndex(c, 13) // Spell 7-1: замах из ножен (0.3 с)
            call VisionTimed(GetOwningPlayer(c), GetUnitX(td), GetUnitY(td), 400.0, 2.0)
            if fleeting then
                call Chen_Line(c, "war3mapImported\\wos_CX3_VoiceW2", 0.95)
            else
                call Chen_Line(c, "war3mapImported\\wos_CX3_VoiceW1", 0.54)
            endif
            if MUI_ChenW == 0 then
                call ChenTick_On(2)
            endif
        endmethod
    endstruct

    // ==================== E: Ascending Strike ====================
    // Рывок до точки с подбросом. После снятия паузы открывается выбор по ближайшей задетой цели.
    // Follow-ups start at the clicked distance, capped after the dragon bonus.
    function ChenE_DashDistance takes real requested, integer lvl, boolean dragon returns real
        local real limit = ChenE_Range + Chen_RangeStep*(lvl - 1)
        if dragon then
            set limit = limit + ChenT_RangeBonus
        endif
        return RMinBJ(requested, limit)
    endfunction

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
        boolean dragon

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
                        set step = RMinBJ(ChenE_DashStep, left)
                        call MoveUnitSteered(c, step, angle)
                        set step = RMinBJ(step, SR3(c, x, y))
                        set left = left - step
                        call DecorRemove(c, GetUnitX(c), GetUnitY(c), ChenE_Width, ChenE_Decor) // 14.12: 20 по всей траектории
                        call Chen_See(c, GetUnitX(c), GetUnitY(c), 1.5)
                        if dragon then
                            call Chen_MoveFX(trail, GetUnitX(c) + 155.0*Cos(angle), GetUnitY(c) + 155.0*Sin(angle), 111.0, angle)
                        else
                            call Chen_MoveFX(trail, GetUnitX(c), GetUnitY(c), 0.0, angle)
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
                                call Chen_Blood(u)
                                call DamageSource(ChenE_ID)
                                call dmgphys(c, u, dmg)
                                if not GearCCProtected(u) and GetWidgetLife(u) > 0.405 then
                                    call ChenLaunch.ChenLaunch_Start(c, u)
                                    call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_E_RedCurrent.mdx", GetUnitX(u), GetUnitY(u), angle*bj_RADTODEG, 0.88, 1.93, 13.0))
                                    if dragon then
                                        call DestroyEffect(EffectSpawn4("war3mapImported\\wos_CX3_Air_Frost.mdx", GetUnitX(u), GetUnitY(u), angle*bj_RADTODEG + 32.0, 0.89, 2.35, 135.0 + GetUnitFlyHeight(u), 52.0))
                                    endif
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
                            if dragon then
                                call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_E_Skyfall.mdx", GetUnitX(c), GetUnitY(c), angle*bj_RADTODEG, 1.0, ChenE_DragonSize, 14.0))
                            else
                                call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_E_AscendingStrike.mdx", GetUnitX(c), GetUnitY(c), angle*bj_RADTODEG, 0.98, 2.19, 0))
                            endif
                            if dragon then
                                call MakeSoundVolume("war3mapImported\\Hero_DarkShiki_R3", 105)
                            else
                                call MakeSoundVolume("war3mapImported\\Hero_Erza5_T2", 92)
                            endif
                            call DecorRemove(c, GetUnitX(c), GetUnitY(c), 200.0, ChenE_Decor) // 20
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
            local real requested = SR3(NewC, NewX, NewY)
            set MUI_ChenE = MUI_ChenE + 1
            set m_ChenE[MUI_ChenE] = this
            set c = NewC
            set hit = CreateGroup()
            set phase = 0
            set r = 0.0
            if requested > 0.0 then
                set angle = GAngle2(c, NewX, NewY)
            else
                set angle = GetUnitFacing(c)*bj_DEGTORAD
            endif
            set dmg = HeroE_StaticDamage + ChenE_FlatStep*(lvl - 1) + GetHeroAgi(c, true)*(ChenE_AgiBase + ChenE_AgiStep*(lvl - 1))
            set dragon = Chen_Boosted(c)
            set left = ChenE_DashDistance(requested, lvl, dragon)
            if dragon then
                set dmg = dmg + ChenT_BonusAgi*GetHeroAgi(c, true)
                call Chen_Dim(c, 0.87 + left*0.03/ChenE_DashStep)
                call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_E_Tide.mdx", GetUnitX(c), GetUnitY(c), angle*bj_RADTODEG, 1.02, 1.88, 10.0))
            endif
            call StartSpellUnit2(c)
            call Chen_See(c, GetUnitX(c), GetUnitY(c), 1.5)
            call BlzSetUnitFacingEx(c, angle*bj_RADTODEG)
            call SetUnitAnimationByIndex(c, 6) // Spell 3-1: рывок
            // След по линии рывка: модель — линия вдоль своей оси Y (~2260) -> поворот angle - 90, масштаб по дальности.
            call DestroyEffect(Chen_Attach("war3mapImported\\wos_CX3_E_Focus.mdx", c, "weapon", 1.56))
            if dragon then
                set trail = EffectSpawn("war3mapImported\\wos_CX3_E_Current.mdx", GetUnitX(c) + 155.0*Cos(angle), GetUnitY(c) + 155.0*Sin(angle), angle*bj_RADTODEG, 1.0, ChenE_DragonSize, 111.0)
                call BlzPlaySpecialEffect(trail, ANIM_TYPE_STAND)
            else
                set trail = EffectSpawn("war3mapImported\\wos_CX3_E_DashTrail.mdx", GetUnitX(c), GetUnitY(c), angle*bj_RADTODEG, 1.0, 2.05, 0.0)
            endif
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_E_DashCross.mdx", GetUnitX(c), GetUnitY(c), angle*bj_RADTODEG, 1.18, RMinBJ(1.85, left/320.0), 0))
            call MakeSoundVolume("war3mapImported\\wos_CX3_Lift", 87)
            if GetRandomInt(1, 2) == 1 then
                call Chen_Line(c, "war3mapImported\\wos_CX3_VoiceE1", 0.6)
            else
                call Chen_Line(c, "war3mapImported\\wos_CX3_VoiceE2", 1.2)
            endif
            if MUI_ChenE == 0 then
                call ChenTick_On(3)
            endif
        endmethod
    endstruct

    // ==================== R: Shadowless ====================
    // КАК РАБОТАЕТ R:
    //   Start  8 разрезов за 1.2 с. R2 доступна только после подброса.
    //   Loop   phase 0: рывок к центру области (72 за тик, не дальше 250);
    //          phase 1: каждые 1.2/8 — случайный враг в области (повторы можно):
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
        effect field
        effect shade
        effect hakke
        integer variation
        real hitZ
        boolean guarded
        boolean dragon
        ChenOrbit lap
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
            local real onhit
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
                        set step = RMinBJ(ChenW_DashStep, dashLeft) // 65
                        if step > 0.0 then
                            call MoveUnitSteered(c, step, angle)
                        endif
                        set dashLeft = dashLeft - step
                        if dashLeft <= 0.0 or (GetUnitX(c) == x and GetUnitY(c) == y) then
                            set phase = 1
                            set r = 0.0
                            set nextAt = 0.03
                            if dragon then
                                set lap = ChenOrbit.beginLap(c, cx, cy, 104.0, every*cuts)
                            endif
                        endif
                    else

                        if lap != 0 then
                            call lap.sweep(c, r, ChenR_ID)
                        endif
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
                        if dragon and pass < 1.0 then
                            set pass = RMinBJ(1.0, pass + 0.03/RMaxBJ(0.03, every - 0.03))
                            set step = ChenR_Offset*(1.0 - 2.7*pass)
                            set ox = tx + step*Cos(axis)
                            set oy = ty + step*Sin(axis)
                            if PathableCheck(ox, oy) then
                                call SetUnitX(c, ox)
                                call SetUnitY(c, oy)
                            endif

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
                            if dragon then
                                set tx = x
                                set ty = y
                                set axis = a
                                set pass = 0.0

                            endif
                            set ox = x + ChenR_Offset*Cos(a) // 90
                            set oy = y + ChenR_Offset*Sin(a)
                            if PathableCheck(ox, oy) then
                                call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_R_Afterimage.mdx", GetUnitX(c), GetUnitY(c), GetUnitFacing(c), 1.38, 1.45, 0))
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
                                call Chen_Blood(u)
                                // 15.12: разрез R — физ. способность и атака сразу: он-хит (AttackCheck, G, предметы)
                                // как от удара на dmg, без автоатаки. Он-хит раньше DamageSource (как у W).
                                set onhit = GearAttackOnHit(c, u, dmg)
                                call DamageSource(ChenR_ID)
                                call dmgphys(c, u, onhit)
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
                            elseif dragon then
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
                            if ModuloInteger(cuts, 2) == 0 then
                                call Chen_Steel(ModuloInteger(cuts, 5))
                            else
                                call Chen_Slice(ModuloInteger(cuts, 3))
                            endif
                            call DecorRemove(c, x, y, 150.0, ChenR_Decor) // 10
                        elseif cuts == 0 and r >= nextAt then
                            // ФИНАЛ: последняя дуга над полем.
                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_R_Final.mdx", cx, cy, 0.0, 1.0, ChenR_Aoe/240.0, 0))
                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_R_Return.mdx", GetUnitX(c), GetUnitY(c), GetUnitFacing(c), 1.0, 1.73, 0))
                            call MakeSoundVolume("war3mapImported\\wos_CX3_Coda", 107)
                            set finish = true
                        else
                            call GroupClear(ChenGroup)
                        endif
                    endif
                endif
                if finish then
                    // КОНЕЦ.
                    call DestroyEffect(field)
                    call DestroyEffect(shade)
                    call DestroyEffect(hakke)
                    set shade = null
                    set hakke = null

                    set field = null

                    if guarded then
                        call UnitRemoveAbility(c, 'Avul')
                        set guarded = false
                    endif
                    if lap != 0 then
                        call lap.finishLap()
                        set lap = 0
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

        static method ChenR_Start takes unit NewC, real NewX, real NewY returns nothing
            local thistype this = thistype.create()
            local integer lvl = IMaxBJ(1, GetUnitAbilityLevel(NewC, ChenR_ID))
            local integer total = ChenR_Cuts // 8
            local real time = ChenR_Time // 1.2
            set MUI_ChenR = MUI_ChenR + 1
            set m_ChenR[MUI_ChenR] = this
            set c = NewC
            set phase = 0
            set r = 0.0
            set cx = NewX
            set cy = NewY
            set angle = GAngle2(c, cx, cy)
            set dashLeft = RMinBJ(ChenR_Dash, RMaxBJ(0.0, SR3(c, cx, cy) - ChenR_Offset)) // до 250
            set variation = GetRandomInt(0, 6)
            set hakke = EffectSpawn("war3mapImported\\wos_HakkeStart.mdx", cx, cy, angle*bj_RADTODEG, ChenR_ShadowSpeed, ChenR_Aoe/322.0, ChenR_ShadowZ)
            call BlzPlaySpecialEffectWithTimeScale(hakke, ANIM_TYPE_BIRTH, ChenR_ShadowSpeed)
            set shade = EffectSpawn("war3mapImported\\wos_CX3_R_Shade.mdx", cx, cy, 0.0, 1.0, ChenR_Aoe/400.0, 2.5)
            call BlzSetSpecialEffectAlpha(shade, 184)
            set field = EffectSpawn("war3mapImported\\wos_CX3_R_Halo.mdx", cx, cy, 0.0, 1.0, ChenR_Aoe/400.0, ChenR_FieldHeight)
            call BlzSetSpecialEffectAlpha(field, 162)
            set guarded = false
            set lap = 0
            set dragon = Chen_Boosted(c)
            set size = ChenR_SlashSize
            set pass = 1.0
            if dragon then
                set size = size*1.10
                call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_R_ChaseEntry.mdx", GetUnitX(c), GetUnitY(c), angle*bj_RADTODEG, 1.15, 1.82, 0))
            else
                call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_R_Entry.mdx", GetUnitX(c), GetUnitY(c), angle*bj_RADTODEG, 1.15, 1.82, 0))
            endif
            set cuts = total
            set every = 0.03*IMaxBJ(1, R2I(time/0.03/total + 0.001)) // 1.2/8 = 0.15
            set dmg = ChenR_Flat + ChenR_FlatStep*(lvl - 1) + GetHeroAgi(c, true)*(ChenR_AgiBase + ChenR_AgiStep*(lvl - 1))
            if dragon then
                set dmg = dmg + ChenT_BonusAgi*GetHeroAgi(c, true)/ChenR_Cuts
            endif
            call StartSpellUnit2(c)
            call BlzSetUnitFacingEx(c, angle*bj_RADTODEG)
            call SetUnitTimeScale(c, 1.5)
            call SetUnitAnimationByIndex(c, 6) // Spell 3-1: рывок
            call VisionTimed(GetOwningPlayer(c), cx, cy, ChenR_Aoe + 200.0, 3.0)
            call Chen_Line(c, "war3mapImported\\wos_CX3_VoiceR1", 1.07)
            call MakeSoundVolume("war3mapImported\\Hero_Erza5_R3", 79)
            if MUI_ChenR == 0 then
                call ChenTick_On(5)
            endif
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
        real finalDamage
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

        private method empower takes nothing returns nothing
            local integer h = GetHandleId(c)
            local real now = TimerGetElapsed(HealRegenClock)
            call SaveReal(ChenTable, h, 7, now + ChenT_EmpowerTime)
            call ReduceCooldown(c, ChenQ_ID, ChenT_ReduceCD)
            call ReduceCooldown(c, ChenW_ID, ChenT_ReduceCD)
            call ReduceCooldown(c, ChenW2_ID, ChenT_ReduceCD)
            call ReduceCooldown(c, ChenAirW_ID, ChenT_ReduceCD)
            call ReduceCooldown(c, ChenE_ID, ChenT_ReduceCD)
            call ReduceCooldown(c, ChenR_ID, ChenT_ReduceCD)
            call ReduceCooldown(c, ChenG_ID, ChenT_ReduceCD)
            call SaveReal(ChenTable, h, ChenQ2_ID, LoadReal(ChenTable, h, ChenQ2_ID) - ChenT_ReduceCD)
            call WUI_HeroProgress(c, ChenT_ID, "T / Heavenly Sigh", ChenT_EmpowerTime, ChenT_EmpowerTime, true)
        endmethod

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
                        elseif r >= ChenT_CastEnd then
                            set casting = false
                            call StopSpellUnit2(c)
                        else
                            if phase == 0 and GetUnitTypeId(td) != 0 then
                                call SetUnitFacing(c, GAngle(c, td)*bj_RADTODEG)
                            endif
                            if phase == 0 and r >= 0.78/ChenT_PrepareSpeed and r - 0.03 < 0.78/ChenT_PrepareSpeed then
                                call SetUnitTimeScale(c, 1.5*ChenT_PrepareSpeed)
                                call SetUnitAnimationByIndex(c, 11) // Spell 6-2: выпад
                            endif
                        endif
                    endif

                    if not finish and phase == 0 and r >= ChenT_Launch then
                        if GetUnitTypeId(td) == 0 or IsUnitType(td, UNIT_TYPE_DEAD) then
                            set finish = true
                        else
                            // ВЫПУСК ДРАКОНА.
                            set phase = 1
                            set leg = 0.0
                            set a = GAngle(c, td)
                            set heading = a
                            call DestroyEffect(e)
                            set ex = GetUnitX(c) + 63.0*Sin(turnAngle)
                            set ey = GetUnitY(c) - 63.0*Cos(turnAngle)
                            set e = EffectSpawn("war3mapImported\\wos_CX3_T_Dragon.mdx", ex, ey, heading*bj_RADTODEG, 1.0, ChenT_FlightScale, altitude)
                            set tail = EffectSpawn("war3mapImported\\wos_CX3_Q_DashTrail.mdx", ex, ey, heading*bj_RADTODEG, 1.0, ChenT_FlightScale*0.91, altitude)
                            call DestroyEffect(charge)
                            set charge = null
                            call BlzPlaySpecialEffect(e, ANIM_TYPE_STAND)
                            set wakeAt = r
                            call MakeSoundVolume("war3mapImported\\wos_CX3_RoarFlight", 110)
                            call this.empower()
                        endif
                    elseif not finish and phase == 2 then
                        // После контакта хвост целиком пересекает цель. Поворот начинается за ней.
                        set step = RMinBJ(ChenT_BounceSpeed*ChenT_FlightSpeed, ChenT_FlyThrough - leg)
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
                            set t = RMinBJ(1.0, leg*ChenT_FlightSpeed/ChenT_ArcTime)
                            set d = ChenT_ArcWidth
                            if phase == 4 then
                                set t = RMinBJ(1.0, leg*ChenT_FlightSpeed/ChenT_DiveTime)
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
                                set step = ChenT_Speed*ChenT_FlightSpeed
                            else
                                set step = ChenT_BounceSpeed*ChenT_FlightSpeed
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
                                set dmg = finalDamage
                                    call Chen_MoveFX(e, ex, ey, 0.0, a)
                                    call BlzSetSpecialEffectOrientation(e, a, 0.5*bj_PI, 0.0)
                                    call ChenCrack.spawn("war3mapImported\\wos_CX3_T_Rupture.mdx", ex, ey, a*bj_RADTODEG, 1.4, 16.0, 1.44)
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
                                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_T_BiteA.mdx", GetUnitX(u), GetUnitY(u), a*bj_RADTODEG, 1.0, 1.66, 59.0 + GetUnitFlyHeight(u)))
                                        elseif bite == 1 then
                                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_T_BiteB.mdx", GetUnitX(u), GetUnitY(u), a*bj_RADTODEG + 55.0, 1.0, 1.66, 59.0 + GetUnitFlyHeight(u)))
                                        else
                                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_T_BiteC.mdx", GetUnitX(u), GetUnitY(u), a*bj_RADTODEG - 32.0, 1.0, 1.66, 59.0 + GetUnitFlyHeight(u)))
                                        endif
                                        call Chen_Blood(u)
                                        call DamageSource(ChenT_ID)
                                        call dmgmag(c, u, dmg)
                                        if u == td then
                                            call Chen_Shake(GetOwningPlayer(c))
                                            call Chen_Shake(GetOwningPlayer(td))
                                            if GetWidgetLife(td) > 0.405 and not GearCCProtected(td) and LoadInteger(ChenTable, GetHandleId(td), 10) == 0 then
                                                // 14.12: каждый следующий удар отбрасывает сильнее: 66 / 110 / 154 / 198.
                                                call MUE2(td, ChenT_Push + ChenT_PushStep*(hits - 1), 0.15 + 0.04*(hits - 1), a)
                                            endif
                                        endif
                                    endif
                                    set k = k - 1
                                endloop
                                call GroupClear(ChenGroup)
                                if hits <= ChenT_Bounces then
                                    call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_T_Impact.mdx", ex, ey, a*bj_RADTODEG, 1.0, ChenT_Aoe/300.0, 5.0))
                                endif
                                if hits <= ChenT_Bounces then
                                    if ModuloInteger(hits, 2) == 1 then
                                        call MakeSoundVolume("war3mapImported\\wos_CX3_Fang", 106)
                                    else
                                        call MakeSoundVolume("war3mapImported\\wos_CX3_Rake", 108)
                                    endif
                                    call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_T_Talon.mdx", ex, ey, a*bj_RADTODEG, 1.0, 1.79, GetUnitFlyHeight(td) + 64.0))
                                endif
                                call DecorRemove(c, ex, ey, ChenT_Aoe, ChenT_Decor) // 300, 50
                                call Chen_See(c, ex, ey, 2.5)
                                set next = null
                                if hits <= ChenT_Bounces then // 3
                                    set side = -side
                                    set next = this.nearest()
                                    if next == null and GetUnitTypeId(td) != 0 and SpellBool(td) and IsUnitEnemy(td, GetOwningPlayer(c)) then
                                        set next = td
                                        call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_T_Return.mdx", ex, ey, a*bj_RADTODEG, 1.0, 1.73, 0))
                                    elseif next != null then
                                        call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_T_Bounce.mdx", ex, ey, Atan2(GetUnitY(next)-ey, GetUnitX(next)-ex)*bj_RADTODEG, 1.0, 1.67, 0))
                                    endif
                                endif
                                if next == null then
                                    // ПОСЛЕДНЕЕ ПОПАДАНИЕ.
                                    call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_T_Finale.mdx", ex, ey, a*bj_RADTODEG, 1.0, ChenT_Aoe/285.0, 0))
                                    call MakeSoundVolume("war3mapImported\\wos_CX3_Rift", 115)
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
                    if not finish and phase != 0 then
                        call Chen_MoveFX(tail, ex - 130.0*Cos(heading)*Cos(pitch), ey - 130.0*Sin(heading)*Cos(pitch), altitude + 130.0*Sin(pitch), heading)
                        call BlzSetSpecialEffectOrientation(tail, heading, pitch, 0.0)
                    endif
                    if not finish and phase != 0 and r >= wakeAt then
                        set wakeAt = RoundReal(r + ChenT_WakePeriod, 2)
                        call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_T_Wake.mdx", ex, ey, heading*bj_RADTODEG, 0.95, 1.26, 7.0))
                        call Chen_See(c, ex, ey, 1.5) // 14.12: обзор идёт за драконом T
                    endif
                endif
                if LoadInteger(ChenTable, GetHandleId(c), 12) == this then
                    if finish or GetWidgetLife(c) <= 0.405 then
                        call RemoveSavedInteger(ChenTable, GetHandleId(c), 12)
                        if not Chen_Boosted(c) or GetWidgetLife(c) <= 0.405 then
                            call WUI_HeroProgress(c, ChenT_ID, "T / Heavenly Sigh", 0.0, 0.0, true)
                        endif
                    elseif phase == 0 then
                        call WUI_HeroProgress(c, ChenT_ID, "T / Summon", ChenT_Launch - r, ChenT_Launch, true)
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
                    if tail != null then
                        call DestroyEffect(tail)
                        set tail = null
                    endif
                    call DestroyEffect(coil)
                    set coil = null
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
            call SaveInteger(ChenTable, GetHandleId(c), 12, this)
            call WUI_HeroProgress(c, ChenT_ID, "T / Summon", ChenT_Launch, ChenT_Launch, true)
            set dmg = GetHeroAgi(c, true)*ChenT_Agi
            set finalDamage = GetHeroAgi(c, true)*ChenT_FinalAgi
            call StartSpellUnit2(c)
            call BlzSetUnitFacingEx(c, GAngle(c, td)*bj_RADTODEG)
            call SetUnitTimeScale(c, 1.18*ChenT_PrepareSpeed)
            call SetUnitAnimationByIndex(c, 10) // Spell 6-1: замах (0.47 с x2.0)
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_T_Summon.mdx", GetUnitX(c), GetUnitY(c), GAngle(c, td)*bj_RADTODEG, 1.0, 1.76, 0))
            set coil = Chen_Attach("war3mapImported\\wos_CX3_T_Coil.mdx", c, "origin", 1.56)
            set ex = GetUnitX(c)
            set ey = GetUnitY(c)
            set altitude = ChenT_Height
            set pitch = 0.0
            set charge = EffectSpawn("war3mapImported\\wos_CX3_T_ChargeHalo.mdx", ex, ey, GetUnitFacing(c), 1.0, 1.47, 6.0)
            call BlzPlaySpecialEffect(charge, ANIM_TYPE_BIRTH)
            set turnAngle = GAngle(c, td)
            set e = EffectSpawn("war3mapImported\\wos_CX3_T_Ascension.mdx", ex, ey, turnAngle*bj_RADTODEG, 1.0, 1.42, altitude)
            call BlzPlaySpecialEffectWithTimeScale(e, ANIM_TYPE_BIRTH, 1.20/ChenT_Launch)
            set tail = null
            call MakeSoundVolume("war3mapImported\\wos_CX3_Charge", 99)
            call VisionTimed(GetOwningPlayer(c), GetUnitX(td), GetUnitY(td), 600.0, 3.0)
            call Chen_See(c, GetUnitX(c), GetUnitY(c), 3.0)
            if GetRandomInt(1, 2) == 1 then
                call Chen_Line(c, "war3mapImported\\wos_CX3_VoiceT1", 1.17)
            else
                call Chen_Line(c, "war3mapImported\\wos_CX3_VoiceT2", 1.55)
            endif
            if MUI_ChenT == 0 then
                call ChenTick_On(6)
            endif
        endmethod
    endstruct

    // ==================== F: Percepting Heart ====================
    // Один экземпляр на Чэнь (ChenTable 1), тик 7 пока Чэнь есть.
    // F — восстановление через 10/9/8 с. На 25 уровне защита также блокирует оглушение.
    //   Здесь же: сменился уровень героя / W / R -> Chen_UpdateAbilities (W2).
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
        real anchorX
        real anchorY
        real anchorZ
        real visibility
        integer lastQ

        private method clearBoost takes nothing returns nothing
            if empower != null then
                if LoadInteger(ChenTable, hid, 12) == 0 then
                    call WUI_HeroProgress(c, ChenT_ID, "T / Heavenly Sigh", 0.0, 0.0, true)
                endif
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
            call RemoveSavedReal(ChenTable, hid, 11)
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
                if LoadInteger(ChenTable, hid, ChenG_RankKey) > 0 and (GetWidgetLife(c) <= 0.405 or now >= LoadReal(ChenTable, hid, ChenG_UntilKey) or (now >= LoadReal(ChenTable, hid, ChenG_UntilKey) - ChenG_Duration + 0.12 and not ChenG_Active(c))) then
                    call ChenG_Clear(c)
                endif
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
                            call WUI_HeroProgress(c, ChenT_ID, "T / Heavenly Sigh", LoadReal(ChenTable, hid, 7) - now, ChenT_EmpowerTime, true)
                        endif
                        if now >= LoadReal(ChenTable, hid, 7) or GetWidgetLife(c) <= 0.405 then
                            call this.clearBoost()
                        elseif empower == null then
                            call MyRemoveEff(Chen_Attach("war3mapImported\\wos_CX3_G_EyeMark.mdx", c, "overhead", 2.08), 0.65)
                            set empower = Chen_Attach("war3mapImported\\wos_CX3_T_Empower.mdx", c, "origin", 1.56)
                            set blade = Chen_Attach("war3mapImported\\wos_CX3_T_Blade.mdx", c, "weapon", 1.56)
                            set ribbon = Chen_Attach("war3mapImported\\wos_CX3_T_Scarlet.mdx", c, "origin", 1.56)
                            set anchorX = GetUnitX(c)
                            set anchorY = GetUnitY(c)
                            set anchorZ = GetUnitFlyHeight(c) + 126.0
                            set visibility = 1.0
                            set spirit = EffectSpawn("war3mapImported\\wos_CX3_T_Guardian.mdx", anchorX, anchorY, 0.0, 1.31, 1.0, anchorZ)
                            call Chen_BoostRanges(c, ChenT_RangeBonus)
                        elseif spirit != null then
                            if LoadReal(ChenTable, hid, 11) > now then
                                set visibility = RMaxBJ(ChenT_SpiritFloor, visibility - 0.19)
                            else
                                set visibility = RMinBJ(1.0, visibility + 0.09)
                            endif
                            call BlzSetSpecialEffectAlpha(spirit, R2I(255.0*visibility))
                            if SR3(c, anchorX, anchorY) > 580.0 then
                                set anchorX = GetUnitX(c)
                                set anchorY = GetUnitY(c)
                            else
                                set anchorX = anchorX + (GetUnitX(c) - anchorX)*0.36
                                set anchorY = anchorY + (GetUnitY(c) - anchorY)*0.36
                            endif
                            set anchorZ = anchorZ + (GetUnitFlyHeight(c) + 126.0 - anchorZ)*0.32
                            call MoveLocation(ChenLoc, anchorX, anchorY)
                            call BlzSetSpecialEffectPosition(spirit, anchorX, anchorY, GetLocationZ(ChenLoc) + anchorZ)
                        endif
                    endif
                    if IsUnitType(c, UNIT_TYPE_DEAD) or GetWidgetLife(c) <= 0.405 or GetHeroLevel(c) < ChenF_Level12 then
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
                            set eRegen = Chen_Attach("war3mapImported\\wos_CX3_F_Regen.mdx", c, "origin", 1.45)
                            if GetWidgetLife(c) < GetUnitState(c, UNIT_STATE_MAX_LIFE) then
                                call DestroyEffect(Chen_Attach("war3mapImported\\wos_CX3_F_Heal.mdx", c, "origin", 1.45))
                            endif
                        endif
                        if regen then
                            set maxHp = GetUnitState(c, UNIT_STATE_MAX_LIFE)
                            set hp = GetWidgetLife(c)
                            if hp < maxHp then
                                call SetHpCurrent2Quiet(c, c, (maxHp*ChenF_RegenMax + (maxHp - hp)*ChenF_RegenMissing)*0.03) // (0.7% макс. + 3% потерянного) в секунду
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
                    call DestroyEffect(Chen_Attach("war3mapImported\\wos_CX3_F_GuardBlock.mdx", c, "chest", 1.45))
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
                set eGuard = Chen_Attach("war3mapImported\\wos_CX3_F_GuardShell.mdx", c, "origin", 1.45)
                call DestroyEffect(Chen_Attach("war3mapImported\\wos_CX3_F_GuardActivate.mdx", c, "origin", 1.45))
                set blockAt = now + 0.09
                call SaveReal(ChenTable, hid, 6, guardEnd)
                if GetHeroLevel(c) >= Chen_UpgradeLevel then
                    set mark = Chen_Attach("war3mapImported\\wos_CX3_F_UnwaveringMark.mdx", c, "overhead", 1.45)
                endif
                if GetRandomInt(1, 2) == 1 then
                    call Chen_Line(c, "war3mapImported\\wos_CX3_VoiceF1", 1.54)
                endif
                call MakeSoundVolume("war3mapImported\\wos_CX3_Chime", 72)
                set regenAt = now + PassiveCD_Start(c, ChenF_ID, wait)
                return true
            endif
            set regenAt = now + PassiveCD_Start(c, ChenF_ID, wait) // 10 / 9 / 8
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
                // Escape сбрасывает откаты, но не расходует и не продлевает усиление T.
                if HaveSavedReal(ChenTable, hid, 7) and not Chen_Boosted(hero) then
                    call this.clearBoost()
                endif
                call BlzEndUnitAbilityCooldown(c, ChenF_ID)
                set regenAt = TimerGetElapsed(HealRegenClock)
            endif
        endmethod
    endstruct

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
        call UnitAddAbility(hero, ChenAirRCost_ID)
        call UnitMakeAbilityPermanent(hero, true, ChenAirRCost_ID)
        call BlzUnitHideAbility(hero, ChenAirRCost_ID, true)
        call UnitAddAbility(hero, ChenRCost_ID)
        call UnitMakeAbilityPermanent(hero, true, ChenRCost_ID)
        call BlzUnitHideAbility(hero, ChenRCost_ID, true)
        call ChenF.ChenF_Start(hero)
        call Chen_UpdateAbilities(hero)
    endfunction

    // Pick UI must not dispatch ability visibility hooks. Finish on the next hero tick.
    function Chen_Request takes unit hero returns nothing
        if GetUnitTypeId(hero) == Chen_ID and not LoadBoolean(ChenTable, GetHandleId(hero), 0) then
            call GroupAddUnit(ChenPending, hero)
            call ChenTick_On(8)
        endif
    endfunction

    private struct ChenTick_Loop extends array
        static method Loop takes nothing returns nothing
            local integer k = 0
            local unit pending
            if ChenTick_Active[8] then
                loop
                    set pending = FirstOfGroup(ChenPending)
                    exitwhen pending == null
                    call GroupRemoveUnit(ChenPending, pending)
                    call Chen_Register(pending)
                endloop
                call ChenTick_Off(8)
            endif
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
            if ChenTick_Active[9] then
                call ChenCrack.ChenCrack_Loop()
            endif
        endmethod

        private static method onInit takes nothing returns nothing
            set ChenTick_Callback = function thistype.Loop
        endmethod
    endstruct

    // Первый каст / урон / атака (и TestHero.j): Чэнь в списке, F (реген) запущен, W2 добавлены, SetFlyInit.


    // TEST (Escape): реген F сразу, КД W2 сбросить. Адаптер TEST сам снимает КД Q..G.
    function Chen_ResetForTest takes unit hero returns nothing
        call Chen_Register(hero)
        call ChenF.ChenF_Reset(hero)
        call ChenAir.reset(hero)
        call RemoveSavedReal(ChenTable, GetHandleId(hero), ChenQ2_ID)
        call RemoveSavedInteger(ChenTable, GetHandleId(hero), ChenR_LastFormKey)
        call BlzEndUnitAbilityCooldown(hero, ChenRCost_ID)
        call BlzEndUnitAbilityCooldown(hero, ChenAirRCost_ID)
        call BlzEndUnitAbilityCooldown(hero, ChenQ2_ID)
        call BlzEndUnitAbilityCooldown(hero, ChenQ3_ID)
        call BlzEndUnitAbilityCooldown(hero, ChenAirW_ID)
        call BlzEndUnitAbilityCooldown(hero, ChenAirR_ID)
        call BlzEndUnitAbilityCooldown(hero, ChenW2_ID)
    endfunction

    // ==================== F: вход из DmgSys ====================
    // Блокировка в самом начале события урона.
    function ChenF_OnDamaged takes unit hero returns boolean
        call Chen_Register(hero)
        return ChenF.ChenF_Hit(hero)
    endfunction

    // ==================== G: All-Seeing Eye ====================
    function ChenG_Start takes unit hero returns nothing
        local integer h = GetHandleId(hero)
        local integer rank = GetUnitAbilityLevel(hero, ChenG_ID)
        if GetHeroLevel(hero) < ChenG_Level or IsUnitIllusion(hero) then
            return
        endif
        call Chen_Register(hero)
        call ChenG_Clear(hero)
        call SaveInteger(ChenTable, h, ChenG_RankKey, rank)
        call SaveReal(ChenTable, h, ChenG_UntilKey, TimerGetElapsed(HealRegenClock) + ChenG_Duration)
        call ChenG_ChangeMovement(hero, rank, true)
        call UnitAddAbility(hero, ChenG_AS1_ID)
        if rank >= 2 then
            call UnitAddAbility(hero, ChenG_AS2_ID)
        endif
        if rank >= 3 then
            call UnitAddAbility(hero, ChenG_AS3_ID)
        endif
        call BuffUnit01(hero, hero, ChenG_BuffSpell_ID, "bloodlust", 1)
        if GetHeroLevel(hero) >= ChenAir_OverrideLevel then
            call RemoveSavedReal(ChenTable, h, ChenQ2_ID)
            call BlzEndUnitAbilityCooldown(hero, ChenQ2_ID)
            call BlzEndUnitAbilityCooldown(hero, ChenQ3_ID)
            call BlzEndUnitAbilityCooldown(hero, ChenAirW_ID)
        endif
        call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_R_Entry.mdx", GetUnitX(hero), GetUnitY(hero), GetUnitFacing(hero), 0.85, 1.53, GetUnitFlyHeight(hero) + 12.0))
        call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_G_EmpoweredHit.mdx", GetUnitX(hero), GetUnitY(hero), GetUnitFacing(hero), 0.79, 1.77, GetUnitFlyHeight(hero) + 92.0))
        call SaveEffectHandle(ChenTable, h, ChenG_MarkKey, Chen_Attach("war3mapImported\\wos_CX3_G_EyeMark.mdx", hero, "overhead", 2.08))
        call MakeSoundVolume("war3mapImported\\wos_CX3_Chime", 65)
    endfunction

    function ChenG_OnAttack takes unit c, unit td returns nothing
        local real fraction = ChenShieldPierceActive(c)
        local integer variant
        local real z
        local real angle
        if fraction <= 0.0 or not SpellBool(td) or not IsUnitEnemy(td, GetOwningPlayer(c)) or IsUnitType(td, UNIT_TYPE_STRUCTURE) then
            return
        endif
        call Chen_Blood(td)
        set variant = ModuloInteger(LoadInteger(ChenTable, GetHandleId(c), 8) + 1, 3)
        call SaveInteger(ChenTable, GetHandleId(c), 8, variant)
        call Chen_Steel(ModuloInteger(variant + 2, 5))
        set z = ChenG_HitHeight + GetUnitFlyHeight(td)
        set angle = GAngle(c, td)*bj_RADTODEG
        if variant == 1 then
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_G_TouchA.mdx", GetUnitX(td), GetUnitY(td), angle, 0.92, 2.48, z))
        elseif variant == 2 then
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_G_TouchB.mdx", GetUnitX(td), GetUnitY(td), angle, 0.91, 2.55, z))
        else
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_G_TouchC.mdx", GetUnitX(td), GetUnitY(td), angle, 0.94, 2.42, z))
        endif
        call DestroyEffect(EffectSpawn4("war3mapImported\\wos_CX3_R_SlashA.mdx", GetUnitX(td), GetUnitY(td), angle + 48.0 + 42.0*variant, 1.38, 1.16, z, -34.0 + 34.0*variant))
        if Chen_Boosted(c) then
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_CX3_G_EmpoweredHit.mdx", GetUnitX(td), GetUnitY(td), angle, 1.18, 1.92, z))
        endif
    endfunction

    // TEST: стрелка вверх — улучшенная форма (W2), вниз — базовая (W/R). Без нажатий — по уровню героя (25).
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
            call DisplayTimedTextToPlayer(GetTriggerPlayer(), 0, 0, 2.0, "Ch'en: W2 Fleeting Night")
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

    function ChenR_Start takes unit hero, integer id, real x, real y returns boolean
        call Chen_Register(hero)
        if id == ChenRCost_ID then
            if not ChenR_CanPay(hero, false) then
                call BlzEndUnitAbilityCooldown(hero, id)
                return false
            endif
            call ChenR_Spend(hero, false)
        else
            call SaveInteger(ChenTable, GetHandleId(hero), ChenR_LastFormKey, ChenR_ID)
        endif
        call ChenAir.reset(hero)
        call ChenR.ChenR_Start(hero, x, y)
        return true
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
