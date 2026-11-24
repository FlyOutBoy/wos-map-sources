library RicardoSpells initializer InitRicardoSpells uses GearSystems, AAADest
    // =====================================================================================================
    // RICARDO (Limbus Company, Big Brother of the Middle), TEST-герой. Сила, ближний бой.
    // Дизайн: Desktop/RIcardo/BIG_BROTHER_OF_THE_MIDDLE_RICARDO.txt, гифки там же.
    //   Q Punching  W Kicking  E Watch Your Back!  R Promised Suffering
    //   T MY HAIR COUPONS (+ пассив: враг с 10 метками -> T2 на 12 с)  T2 COMPLETE AND TOTAL EXTERMINATION
    //   F The Book of Vengeance (метки Vendetta)  G Payback (контратака, с 12 ур.) + пассив Vengeance Tattoos
    //
    // КАК ЧИТАТЬ ФАЙЛ (как Altair). Способность = struct с двумя главными методами:
    //   RicardoQ.RicardoQ_Start  каст: заполняет экземпляр, ставит в список, включает тик героя;
    //   RicardoQ.RicardoQ_Loop   тик 0.03 с: вся жизнь способности по времени (r == 0.36 — удар на 0.36 с) и конец.
    // Цепочка:  CastCheck.j -> RicardoQ_Start (низ файла) -> RicardoQ.RicardoQ_Start
    //           таймер героя 0.03 (RicardoTick) -> RicardoTick_Loop -> RicardoQ.RicardoQ_Loop
    // Рывковые способности: phase 0 = рывок к цели (RicardoDashStep), phase 1 = удары (r считается с касания).
    // Время r округляется RoundReal(r + 0.03, 2), поэтому сравнения r == 0.36 точные (кратно 0.03).
    // Справа от строк, где используются глобалы настроек, в комментарии написаны их значения.
    //
    // ОБЩИЕ МЕХАНИКИ (хуки в общих файлах — только static if LIBRARY_RicardoSpells):
    //   Bleed   — стаки на враге (RicardoTable 0/1). Каст способности/предмета врагом (CastCheck -> Ricardo_OnCast):
    //             урон 0.5 x Сила Рикардо + 30 и минус стак. Иконка = бафф B08A (12 с); нет баффа = нет стаков.
    //   Vendetta— метки на враге (RicardoTable 2/3), DmgSys -> Ricardo_DamageHook: враг бьёт Рикардо или союзного
    //             героя рядом (900) -> +1 метка (раз в 1 с); убийство союзника -> 10 меток (Death.j -> Ricardo_Death).
    //             Не снимаются, живут до конца раунда (WoS_Pick_Init -> Ricardo_RoundEnd) или до T2.
    //   G-пассив— +2% урона Рикардо за каждую метку цели (до 20%), там же в Ricardo_DamageHook.
    //   T-пассив— враг набрал 10 меток: КД T -20 с, T заменяется на T2 на 12 с, играет музыка (КД пассива 90 с).
    // RicardoTable на юните: 0 стаки Bleed, 1 кто наложил Bleed (unit), 2 метки Vendetta, 3 время последней метки;
    //   на Рикардо: 4 щит G (HP), 5 щит G до (время), 6 экземпляр стойки G, 7 КД пассива T до, 8 КД меток за убийство до,
    //   9 экземпляр окна T2 (RicardoVengeance), 10 зарегистрирован.
    // Тип урона: всё физическое (dmgphys).
    // =====================================================================================================
    globals
        // ==================== ТИК ГЕРОЯ ====================
        // Номера k: 1 RicardoQ, 2 RicardoW, 3 RicardoE, 4 RicardoR, 5 RicardoT, 6 RicardoT2, 7 RicardoG, 8 RicardoVengeance.
        private timer RicardoTick_Timer = CreateTimer()
        private boolean array RicardoTick_Active
        private integer RicardoTick_Users = 0
        private code RicardoTick_Callback = null // задаёт RicardoTick_Loop.onInit

        // ==================== COMMON ====================
        integer Ricardo_ID = 'H02O'
        private hashtable RicardoTable = InitHashtable()
        private group RicardoGroup = CreateGroup() // общая группа перебора: заполняется и сразу опустошается
        private group RicardoHeroes = CreateGroup() // все зарегистрированные Рикардо (для F)
        private group RicardoMarked = CreateGroup() // все, у кого есть метки Vendetta (для конца раунда)
        private timer RicardoClock = CreateTimer() // часы: TimerGetElapsed (запущен в Init на 1 000 000 с)
        private sound RicardoMusic = null // саундтрек окна T2 (создаётся при первом запуске)
        private integer RicardoMusicUsers = 0
        real Ricardo_DashSpeed = 2000.0 // скорость рывков Q W E R (в секунду)
        real Ricardo_Contact = 130.0 // дистанция удара
        real Ricardo_DashTime = 0.6 // рывок дольше — способность обрывается (цель убежала / стена)

        // ==================== BLEED (общий эффект) ====================
        integer RicardoBleedSpell_ID = 'A1A6' // даммик Acri -> бафф B08A, 12 с
        integer RicardoBleedBuff_ID = 'B08A'
        integer RicardoBleed_Max = 10
        real RicardoBleed_Str = 0.5 // урон за каст врага: Сила x 0.5 + 30
        real RicardoBleed_Flat = 30.0

        // ==================== Q: Punching ====================
        integer RicardoQ_ID = 'A19U'
        real RicardoQ_StrBase = 1.0 // урон всех 4 ударов: Сила x (1 + 0.75/ур.)
        real RicardoQ_StrStep = 0.75
        integer RicardoQ_Hits = 4
        real RicardoQ_Decor = 15.0

        // ==================== W: Kicking ====================
        integer RicardoW_ID = 'A19V'
        real RicardoW_StrBase = 0.8 // урон всех 3 пинков: Сила x (0.8 + 0.6/ур.)
        real RicardoW_StrStep = 0.6
        integer RicardoW_Hits = 3
        real RicardoW_Push = 300.0 // последний пинок отбрасывает на 300 за 0.3 с
        integer RicardoW_SlowPercent = 30 // и замедляет на 30% на 2 с
        integer RicardoW_SlowTime = 2
        real RicardoW_Decor = 15.0

        // ==================== E: Watch Your Back! ====================
        integer RicardoE_ID = 'A19W'
        real RicardoE_StrBase = 1.5 // урон (удар о землю + пинок): Сила x (1.5 + 0.75/ур.)
        real RicardoE_StrStep = 0.75
        real RicardoE_Stun = 0.5 // стан после удара о землю
        real RicardoE_Behind = 120.0 // с последним ударом встаёт за спину цели на 120
        real RicardoE_Aoe = 250.0 // декор вокруг удара о землю
        real RicardoE_Decor = 30.0

        // ==================== R: Promised Suffering ====================
        integer RicardoR_ID = 'A19X'
        real RicardoR_StrBase = 2.0 // урон цели (2 удара о землю + пинок): Сила x (2 + 1/ур.)
        real RicardoR_StrStep = 1.0
        real RicardoR_AoeStrBase = 1.0 // последний удар ещё и по площади: Сила x (1 + 0.5/ур.)
        real RicardoR_AoeStrStep = 0.5
        real RicardoR_Aoe = 250.0
        real RicardoR_Stun = 1.0
        integer RicardoR_Bleed = 2
        real RicardoR_Decor = 40.0

        // ==================== T: MY HAIR COUPOOOOOOOOONS!!! ====================
        integer RicardoT_ID = 'A19Y'
        real RicardoT_Windup = 0.99 // замах (неуязвим), потом прыжок 0.3 с и удар
        real RicardoT_LeapTime = 0.3
        real RicardoT_LeapHeight = 220.0
        real RicardoT_Str = 5.0 // урон: Сила x 5
        real RicardoT_Aoe = 450.0
        real RicardoT_Push = 200.0
        integer RicardoT_Bleed = 3
        real RicardoT_Decor = 80.0
        // пассив (окно T2)
        integer RicardoVengeanceSpell_ID = 'A1A9' // даммик Ablo -> бафф B08D на 12 с
        real RicardoT_Window = 12.0 // T заменена на T2
        real RicardoT_PassiveCooldown = 90.0
        real RicardoT_CooldownCut = 20.0 // КД T уменьшается на 20 с

        // ==================== T2: COMPLETE AND TOTAL EXTERMINATION!!! ====================
        integer RicardoT2_ID = 'A19Z'
        real RicardoT2_DashSpeed = 2400.0
        real RicardoT2_Grab = 0.99 // захват: цель держится перед Рикардо, бросок — в сторону курсора
        real RicardoT2_Throw = 500.0
        real RicardoT2_ThrowTime = 0.45
        real RicardoT2_ThrowHeight = 260.0
        real RicardoT2_JumpHeight = 320.0
        real RicardoT2_MainStr = 8.0 // урон цели: Сила x 8
        real RicardoT2_AoeStr = 5.0 // остальным в радиусе: Сила x 5
        real RicardoT2_Aoe = 450.0
        real RicardoT2_MainStun = 2.0
        real RicardoT2_AoeStun = 1.0 // на 50% меньше
        integer RicardoT2_Bleed = 3
        real RicardoT2_Decor = 100.0

        // ==================== F: The Book of Vengeance ====================
        integer RicardoF_ID = 'A1A4'
        integer RicardoVendettaSpell_ID = 'A1A7' // даммик Acri -> бафф B08B (600 с, только иконка)
        integer RicardoVendettaBuff_ID = 'B08B'
        integer RicardoF_MaxMarks = 10
        real RicardoF_Radius = 900.0 // союзные герои рядом с Рикардо
        real RicardoF_MarkCooldown = 1.0 // одна метка в секунду с одного врага
        real RicardoF_KillCooldown = 20.0 // 10 меток убийце союзника, не чаще раза в 20 с

        // ==================== G: Payback ====================
        integer RicardoG_ID = 'A1A5'
        integer RicardoGuardSpell_ID = 'A1A8' // даммик Ablo -> бафф B08C (1 с)
        real RicardoG_Guard = 0.99 // стойка: удар врага в это время -> контратака
        real RicardoG_ShieldMissing = 0.15 // щит 15% потерянного HP на 3 с
        real RicardoG_ShieldTime = 3.0
        real RicardoG_CounterStr = 3.0 // контратака: Сила x 3
        real RicardoG_DashSpeed = 2600.0
        real RicardoG_MarkBonus = 0.02 // пассив: +2% урона за метку цели (10 меток = 20%)
        real RicardoG_Decor = 20.0
    endglobals

    // ==================== ТИК ГЕРОЯ: включить / выключить способность k ====================
    private function RicardoTick_On takes integer k returns nothing
        if not RicardoTick_Active[k] then
            set RicardoTick_Active[k] = true
            set RicardoTick_Users = RicardoTick_Users + 1
            if RicardoTick_Users == 1 then
                call TimerStart(RicardoTick_Timer, 0.03, true, RicardoTick_Callback)
            endif
        endif
    endfunction

    private function RicardoTick_Off takes integer k returns nothing
        if RicardoTick_Active[k] then
            set RicardoTick_Active[k] = false
            set RicardoTick_Users = RicardoTick_Users - 1
            if RicardoTick_Users <= 0 then
                set RicardoTick_Users = 0
                call PauseTimer(RicardoTick_Timer)
            endif
        endif
    endfunction

    // ==================== COMMON: короткие помощники ====================
    // Жив ли юнит. Мёртвый герой может держать жизнь выше 0.405, поэтому проверяем ещё UNIT_TYPE_DEAD.
    private function RicardoAlive takes unit whichUnit returns boolean
        return GetUnitTypeId(whichUnit) != 0 and not IsUnitType(whichUnit, UNIT_TYPE_DEAD) and GetWidgetLife(whichUnit) > 0.405
    endfunction

    private function RicardoNow takes nothing returns real
        return TimerGetElapsed(RicardoClock)
    endfunction

    // Шаг рывка к юниту (Ricardo_Contact = 130): true = Рикардо уже рядом.
    private function RicardoDashStep takes unit c, unit u, real speed returns boolean
        local real d = SR2(c, u)
        local real a = GAngle(c, u)
        call SetUnitFacing(c, a*bj_RADTODEG)
        if d > Ricardo_Contact then
            call MoveUnit(c, RMinBJ(speed*0.03, d - Ricardo_Contact + 1.0), a)
        endif
        return SR2(c, u) <= Ricardo_Contact + 1.0
    endfunction

    // Физический удар способности + фиолетовая вспышка на цели.
    private function RicardoStrike takes unit c, unit u, real dmg, integer sourceId returns nothing
        if SpellBool(u) then
            call DamageSource(sourceId)
            call dmgphys(c, u, dmg)
            call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_mh_tx-ba-symh-hit11Purple.mdx", u, "chest"))
        endif
    endfunction

    // Bleed: +stacks на цель (до RicardoBleed_Max = 10). Иммунитет к дебаффам (BuffUnit01 = 0) — без стаков.
    private function RicardoBleed takes unit c, unit u, integer stacks returns nothing
        local integer h = GetHandleId(u)
        if not SpellBool(u) or not IsUnitEnemy(u, GetOwningPlayer(c)) then
            return
        endif
        if GetUnitAbilityLevel(u, RicardoBleedBuff_ID) == 0 then
            call SaveInteger(RicardoTable, h, 0, 0) // бафф снят или истёк — старых стаков нет
        endif
        if BuffUnit01(c, u, RicardoBleedSpell_ID, "cripple", 1) <= 0.0 then
            return
        endif
        call SaveInteger(RicardoTable, h, 0, IMinBJ(RicardoBleed_Max, LoadInteger(RicardoTable, h, 0) + stacks)) // 10
        call SaveUnitHandle(RicardoTable, h, 1, c)
        call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_blood impact.mdx", u, "chest"))
    endfunction

    // ==================== T-пассив: окно T2 (12 с) ====================
    // RicardoVengeance_Start: КД T -20 с, кнопка T2 вместо T, бафф B08D, музыка. Loop: по истечении — обратно.
    // T2 (каст) закрывает окно раньше: RicardoVengeance_Close.
    private struct RicardoVengeance
        private static integer array m_RicardoVengeance
        private static integer MUI_RicardoVengeance = -1
        unit c
        real r
        boolean closed

        method Close takes nothing returns nothing
            local player owner = GetOwningPlayer(c)
            if closed then
                return
            endif
            set closed = true
            call SetPlayerAbilityAvailable(owner, RicardoT2_ID, false)
            call SetPlayerAbilityAvailable(owner, RicardoT_ID, true)
            call UnitRemoveAbility(c, 'B08D')
            call RemoveSavedInteger(RicardoTable, GetHandleId(c), 9)
            set RicardoMusicUsers = RicardoMusicUsers - 1
            if RicardoMusicUsers <= 0 and RicardoMusic != null then
                set RicardoMusicUsers = 0
                call StopSound(RicardoMusic, false, true)
            endif
            set owner = null
        endmethod

        static method RicardoVengeance_Loop takes nothing returns nothing
            local thistype this
            local integer i = 0
            loop
                exitwhen i > MUI_RicardoVengeance
                set this = m_RicardoVengeance[i]
                set r = RoundReal(r + 0.03, 2)
                if r >= RicardoT_Window or closed then // RicardoT_Window = 12
                    // КОНЕЦ окна.
                    call Close()
                    set c = null
                    set m_RicardoVengeance[i] = m_RicardoVengeance[MUI_RicardoVengeance]
                    set MUI_RicardoVengeance = MUI_RicardoVengeance - 1
                    set i = i - 1
                    if MUI_RicardoVengeance == -1 then
                        call RicardoTick_Off(8)
                    endif
                    call this.destroy()
                endif
                set i = i + 1
            endloop
        endmethod

        static method RicardoVengeance_Start takes unit NewC returns nothing
            local thistype this
            local integer h = GetHandleId(NewC)
            local player owner = GetOwningPlayer(NewC)
            local real cd
            if GetUnitAbilityLevel(NewC, RicardoT_ID) == 0 or not RicardoAlive(NewC) or LoadReal(RicardoTable, h, 7) > RicardoNow() then
                set owner = null
                return
            endif
            call SaveReal(RicardoTable, h, 7, RicardoNow() + RicardoT_PassiveCooldown) // 90
            set cd = BlzGetUnitAbilityCooldownRemaining(NewC, RicardoT_ID)
            if cd > 0.0 then
                call BlzStartUnitAbilityCooldown(NewC, RicardoT_ID, RMaxBJ(0.01, cd - RicardoT_CooldownCut)) // 20
            endif
            if LoadInteger(RicardoTable, h, 9) != 0 then // окно уже открыто — только КД
                set owner = null
                return
            endif
            set this = thistype.create()
            set MUI_RicardoVengeance = MUI_RicardoVengeance + 1
            set m_RicardoVengeance[MUI_RicardoVengeance] = this
            set c = NewC
            set r = 0.0
            set closed = false
            call SaveInteger(RicardoTable, h, 9, this)
            call SetPlayerAbilityAvailable(owner, RicardoT_ID, false)
            call SetPlayerAbilityAvailable(owner, RicardoT2_ID, true)
            call BlzEndUnitAbilityCooldown(NewC, RicardoT2_ID)
            call BuffUnit01(NewC, NewC, RicardoVengeanceSpell_ID, "bloodlust", 1)
            call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_JY-Shio_Super_Saiyan_JN_Zi.mdx", NewC, "origin"))
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_purple wave explosion.mdx", GetUnitX(NewC), GetUnitY(NewC), 0.0, 1.0, 0.6, 0.0))
            if RicardoMusic == null then
                set RicardoMusic = CreateSound("war3mapImported\\Hero_Ricardo_Music1.mp3", false, false, false, 10, 10, "DefaultEAXON")
            endif
            if RicardoMusicUsers == 0 then
                call SetSoundVolume(RicardoMusic, 100)
                call StartSound(RicardoMusic)
            endif
            set RicardoMusicUsers = RicardoMusicUsers + 1
            call MakeSound("war3mapImported\\Hero_Ricardo_TT1")
            if MUI_RicardoVengeance == 0 then
                call RicardoTick_On(8)
            endif
            set owner = null
        endmethod
    endstruct

    // ==================== F: метки Vendetta ====================
    // +count меток герою u (до RicardoF_MaxMarks = 10). Дошло до 10 — T-пассив у всех Рикардо, кому u враг.
    private function RicardoMarks takes unit u, integer count returns nothing
        local integer h = GetHandleId(u)
        local integer old = LoadInteger(RicardoTable, h, 2)
        local integer marks = IMinBJ(RicardoF_MaxMarks, old + count) // 10
        local texttag tag
        local unit r
        local integer i
        if marks == old or not IsUnitType(u, UNIT_TYPE_HERO) or IsUnitIllusion(u) then
            return
        endif
        call SaveInteger(RicardoTable, h, 2, marks)
        call GroupAddUnit(RicardoMarked, u)
        call BuffUnit01(null, u, RicardoVendettaSpell_ID, "cripple", 1) // только иконка, сами метки не снимаются
        set tag = CreateTextTag()
        call SetTextTagText(tag, "Vendetta " + I2S(marks), 0.020)
        call SetTextTagPosUnit(tag, u, 60.0)
        call SetTextTagColor(tag, 200, 80, 255, 255)
        call SetTextTagVelocity(tag, 0.0, 0.03)
        call SetTextTagPermanent(tag, false)
        call SetTextTagLifespan(tag, 1.2)
        call SetTextTagFadepoint(tag, 0.8)
        set tag = null
        if marks >= RicardoF_MaxMarks and old < RicardoF_MaxMarks then // 10
            set i = BlzGroupGetSize(RicardoHeroes) - 1
            loop
                exitwhen i < 0
                set r = BlzGroupUnitAt(RicardoHeroes, i)
                if IsUnitEnemy(u, GetOwningPlayer(r)) then
                    call RicardoVengeance.RicardoVengeance_Start(r)
                endif
                set i = i - 1
            endloop
        endif
        set r = null
    endfunction

    // ==================== Q: Punching ====================
    // КАК РАБОТАЕТ Q:
    //   Start  рывок к цели (RicardoDashStep), герой «в касте».
    //   Loop   касание -> анимация spell one; 4 удара на 0.15 / 0.36 / 0.57 / 0.78 (жёлтая дуга + фиолетовая вспышка),
    //          последний удар — фиолетовый взмах и 1 стак Bleed; КОНЕЦ на 1.05 (или цель умерла / убежала).
    private struct RicardoQ
        private static integer array m_RicardoQ
        private static integer MUI_RicardoQ = -1
        unit c
        unit u
        integer phase // 0 рывок, 1 удары
        real r // прошло (в фазе)
        real dmg // урон одного удара

        static method RicardoQ_Loop takes nothing returns nothing
            local thistype this
            local integer i = 0
            local boolean finish
            loop
                exitwhen i > MUI_RicardoQ
                set this = m_RicardoQ[i]
                set finish = not RicardoAlive(c) or not RicardoAlive(u)
                if not finish then
                    set r = RoundReal(r + 0.03, 2)
                    if phase == 0 then
                        // РЫВОК.
                        if RicardoDashStep(c, u, Ricardo_DashSpeed) then // 2000
                            set phase = 1
                            set r = 0.0
                            call SetUnitTimeScale(c, 1.5)
                            call SetUnitAnimationByIndex(c, 3) // spell one
                        elseif r >= Ricardo_DashTime then // 0.6
                            set finish = true
                        endif
                    else
                        call RicardoDashStep(c, u, Ricardo_DashSpeed) // цель держим перед собой
                        // УДАРЫ.
                        if r == 0.15 or r == 0.36 or r == 0.57 or r == 0.78 then
                            call RicardoStrike(c, u, dmg, RicardoQ_ID)
                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_VergilSlashesYellow.mdx", GetUnitX(u), GetUnitY(u), GetUnitFacing(c), 1.6, 0.7, 60.0))
                            call DecorRemove(c, GetUnitX(u), GetUnitY(u), 150.0, RicardoQ_Decor) // RicardoQ_Decor = 15
                            if r == 0.78 then
                                call DestroyEffect(EffectSpawn("war3mapImported\\wos_ana-animeslashfinal_black_zi_q2.mdx", GetUnitX(u), GetUnitY(u), GetUnitFacing(c), 1.0, 1.2, 60.0))
                                call RicardoBleed(c, u, 1)
                                call MakeSound("war3mapImported\\Hero_Ricardo_Q4")
                            else
                                call MakeSound("war3mapImported\\Hero_Ricardo_Q" + I2S(GetRandomInt(2, 3)))
                            endif
                        endif
                        if r >= 1.05 then
                            set finish = true
                        endif
                    endif
                endif
                if finish then
                    // КОНЕЦ.
                    call StopSpellUnit2(c)
                    set c = null
                    set u = null
                    set m_RicardoQ[i] = m_RicardoQ[MUI_RicardoQ]
                    set MUI_RicardoQ = MUI_RicardoQ - 1
                    set i = i - 1
                    if MUI_RicardoQ == -1 then
                        call RicardoTick_Off(1)
                    endif
                    call this.destroy()
                endif
                set i = i + 1
            endloop
        endmethod

        static method RicardoQ_Start takes unit NewC, unit NewU returns nothing
            local thistype this = thistype.create()
            local integer lvl = IMaxBJ(1, GetUnitAbilityLevel(NewC, RicardoQ_ID))
            set MUI_RicardoQ = MUI_RicardoQ + 1
            set m_RicardoQ[MUI_RicardoQ] = this
            set c = NewC
            set u = NewU
            set phase = 0
            set r = 0.0
            set dmg = GetHeroStr(c, true)*(RicardoQ_StrBase + RicardoQ_StrStep*(lvl - 1))/RicardoQ_Hits // Сила x (1 + 0.75/ур.) / 4
            call StartSpellUnit2(c)
            call VisionTimed(GetOwningPlayer(c), GetUnitX(u), GetUnitY(u), 400.0, 2.0)
            call MakeSound("war3mapImported\\Hero_Ricardo_Q1")
            if MUI_RicardoQ == 0 then
                call RicardoTick_On(1)
            endif
        endmethod
    endstruct

    // ==================== W: Kicking ====================
    // КАК РАБОТАЕТ W:
    //   Start  рывок к цели.
    //   Loop   касание -> spell two; пинки на 0.21 / 0.51 / 0.84; последний: отброс 300 за 0.3 с, замедление 30% на 2 с,
    //          1 стак Bleed, пыль и фиолетовый взмах; КОНЕЦ на 1.14.
    private struct RicardoW
        private static integer array m_RicardoW
        private static integer MUI_RicardoW = -1
        unit c
        unit u
        integer phase // 0 рывок, 1 пинки
        real r
        real dmg // урон одного пинка

        static method RicardoW_Loop takes nothing returns nothing
            local thistype this
            local integer i = 0
            local boolean finish
            local real a
            loop
                exitwhen i > MUI_RicardoW
                set this = m_RicardoW[i]
                set finish = not RicardoAlive(c) or not RicardoAlive(u)
                if not finish then
                    set r = RoundReal(r + 0.03, 2)
                    if phase == 0 then
                        // РЫВОК.
                        if RicardoDashStep(c, u, Ricardo_DashSpeed) then // 2000
                            set phase = 1
                            set r = 0.0
                            call SetUnitTimeScale(c, 1.6)
                            call SetUnitAnimationByIndex(c, 4) // spell two
                        elseif r >= Ricardo_DashTime then // 0.6
                            set finish = true
                        endif
                    else
                        if r < 0.84 then
                            call RicardoDashStep(c, u, Ricardo_DashSpeed)
                        endif
                        // ПИНКИ.
                        if r == 0.21 or r == 0.51 or r == 0.84 then
                            call RicardoStrike(c, u, dmg, RicardoW_ID)
                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_VergilSlashesYellow.mdx", GetUnitX(u), GetUnitY(u), GetUnitFacing(c) + 30.0, 1.6, 0.8, 40.0))
                            call DecorRemove(c, GetUnitX(u), GetUnitY(u), 150.0, RicardoW_Decor) // RicardoW_Decor = 15
                            if r == 0.84 then
                                // ПОСЛЕДНИЙ ПИНОК: отброс + замедление + Bleed.
                                set a = GAngle(c, u)
                                call DestroyEffect(EffectSpawn("war3mapImported\\wos_ana-animeslashfinal_black_zi_q2.mdx", GetUnitX(u), GetUnitY(u), a*bj_RADTODEG, 1.0, 1.4, 50.0))
                                call DestroyEffect(EffectSpawn("war3mapImported\\wos_dustbrown.mdx", GetUnitX(u), GetUnitY(u), a*bj_RADTODEG, 1.0, 1.0, 0.0))
                                if SpellBool(u) then
                                    call MUE(u, RicardoW_Push, 0.3, a) // RicardoW_Push = 300
                                    call SlowUnit(c, u, RicardoW_SlowPercent, RicardoW_SlowTime) // 30%, 2 с
                                endif
                                call RicardoBleed(c, u, 1)
                                call MakeSound("war3mapImported\\Hero_Ricardo_W4")
                            else
                                call MakeSound("war3mapImported\\Hero_Ricardo_W" + I2S(GetRandomInt(2, 3)))
                            endif
                        endif
                        if r >= 1.14 then
                            set finish = true
                        endif
                    endif
                endif
                if finish then
                    // КОНЕЦ.
                    call StopSpellUnit2(c)
                    set c = null
                    set u = null
                    set m_RicardoW[i] = m_RicardoW[MUI_RicardoW]
                    set MUI_RicardoW = MUI_RicardoW - 1
                    set i = i - 1
                    if MUI_RicardoW == -1 then
                        call RicardoTick_Off(2)
                    endif
                    call this.destroy()
                endif
                set i = i + 1
            endloop
        endmethod

        static method RicardoW_Start takes unit NewC, unit NewU returns nothing
            local thistype this = thistype.create()
            local integer lvl = IMaxBJ(1, GetUnitAbilityLevel(NewC, RicardoW_ID))
            set MUI_RicardoW = MUI_RicardoW + 1
            set m_RicardoW[MUI_RicardoW] = this
            set c = NewC
            set u = NewU
            set phase = 0
            set r = 0.0
            set dmg = GetHeroStr(c, true)*(RicardoW_StrBase + RicardoW_StrStep*(lvl - 1))/RicardoW_Hits // Сила x (0.8 + 0.6/ур.) / 3
            call StartSpellUnit2(c)
            call VisionTimed(GetOwningPlayer(c), GetUnitX(u), GetUnitY(u), 400.0, 2.0)
            call MakeSound("war3mapImported\\Hero_Ricardo_W1")
            if MUI_RicardoW == 0 then
                call RicardoTick_On(2)
            endif
        endmethod
    endstruct

    // ==================== E: Watch Your Back! ====================
    // КАК РАБОТАЕТ E:
    //   Start  рывок к цели.
    //   Loop   касание -> захват (spell slam one), цель держится; 0.36 — удар о землю (половина урона, стан 0.5 с,
    //          трещина + пыль); 0.84 — Рикардо за спиной цели (рывок-образ), пинок (вторая половина, 1 стак Bleed);
    //          КОНЕЦ на 1.2.
    private struct RicardoE
        private static integer array m_RicardoE
        private static integer MUI_RicardoE = -1
        unit c
        unit u
        integer phase // 0 рывок, 1 захват
        real r
        real dmg // урон всего E

        static method RicardoE_Loop takes nothing returns nothing
            local thistype this
            local integer i = 0
            local boolean finish
            local real a
            local real x
            local real y
            loop
                exitwhen i > MUI_RicardoE
                set this = m_RicardoE[i]
                set finish = not RicardoAlive(c) or not RicardoAlive(u)
                if not finish then
                    set r = RoundReal(r + 0.03, 2)
                    if phase == 0 then
                        // РЫВОК.
                        if RicardoDashStep(c, u, Ricardo_DashSpeed) then // 2000
                            set phase = 1
                            set r = 0.0
                            call SetUnitTimeScale(c, 1.3)
                            call SetUnitAnimationByIndex(c, 9) // spell slam one
                            if SpellBool(u) then
                                call StunUnit(c, u, 0.9) // держим до пинка
                            endif
                            call MakeSound("war3mapImported\\Hero_Ricardo_E1")
                        elseif r >= Ricardo_DashTime then // 0.6
                            set finish = true
                        endif
                    else
                        if r == 0.36 then
                            // УДАР О ЗЕМЛЮ.
                            set x = GetUnitX(u)
                            set y = GetUnitY(u)
                            call RicardoStrike(c, u, dmg*0.5, RicardoE_ID)
                            if SpellBool(u) then
                                call StunUnit(c, u, RicardoE_Stun) // 0.5
                            endif
                            call MyRemoveEff(EffectSpawn("war3mapImported\\wos_YC_BlackRockCrack.mdx", x, y, GetRandomReal(0.0, 360.0), 1.0, 0.18, 0.0), 1.2)
                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_dustbrown.mdx", x, y, 0.0, 1.0, 1.4, 0.0))
                            call DecorRemove(c, x, y, RicardoE_Aoe, RicardoE_Decor) // RicardoE_Aoe = 250, RicardoE_Decor = 30
                            call MakeSound("war3mapImported\\Hero_Ricardo_E3")
                        elseif r == 0.84 then
                            // ЗА СПИНУ + ПИНОК.
                            set a = GAngle(c, u)
                            set x = GetUnitX(u) + RicardoE_Behind*Cos(a) // RicardoE_Behind = 120
                            set y = GetUnitY(u) + RicardoE_Behind*Sin(a)
                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_zk_shiki_dash.mdx", GetUnitX(c), GetUnitY(c), a*bj_RADTODEG, 1.0, 1.0, 0.0))
                            call BlinkEff(c)
                            if PathableCheck(x, y) then
                                call SetUnitX(c, x)
                                call SetUnitY(c, y)
                            endif
                            call SetUnitFacing(c, a*bj_RADTODEG + 180.0)
                            call SetUnitTimeScale(c, 1.6)
                            call SetUnitAnimationByIndex(c, 5) // spell three
                            call RicardoStrike(c, u, dmg*0.5, RicardoE_ID)
                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_ana-animeslashfinal_black_zi_q2.mdx", GetUnitX(u), GetUnitY(u), a*bj_RADTODEG + 180.0, 1.0, 1.3, 50.0))
                            call RicardoBleed(c, u, 1)
                            call MakeSound("war3mapImported\\Hero_Ricardo_E2")
                            call MakeSound("war3mapImported\\Hero_Ricardo_E4")
                        endif
                        if r >= 1.2 then
                            set finish = true
                        endif
                    endif
                endif
                if finish then
                    // КОНЕЦ.
                    call StopSpellUnit2(c)
                    set c = null
                    set u = null
                    set m_RicardoE[i] = m_RicardoE[MUI_RicardoE]
                    set MUI_RicardoE = MUI_RicardoE - 1
                    set i = i - 1
                    if MUI_RicardoE == -1 then
                        call RicardoTick_Off(3)
                    endif
                    call this.destroy()
                endif
                set i = i + 1
            endloop
        endmethod

        static method RicardoE_Start takes unit NewC, unit NewU returns nothing
            local thistype this = thistype.create()
            local integer lvl = IMaxBJ(1, GetUnitAbilityLevel(NewC, RicardoE_ID))
            set MUI_RicardoE = MUI_RicardoE + 1
            set m_RicardoE[MUI_RicardoE] = this
            set c = NewC
            set u = NewU
            set phase = 0
            set r = 0.0
            set dmg = GetHeroStr(c, true)*(RicardoE_StrBase + RicardoE_StrStep*(lvl - 1)) // Сила x (1.5 + 0.75/ур.)
            call StartSpellUnit2(c)
            call VisionTimed(GetOwningPlayer(c), GetUnitX(u), GetUnitY(u), 400.0, 2.0)
            if MUI_RicardoE == 0 then
                call RicardoTick_On(3)
            endif
        endmethod
    endstruct

    // ==================== R: Promised Suffering ====================
    // КАК РАБОТАЕТ R:
    //   Start  рывок к цели (до 700), Рикардо под щитом KEY_SHIELD до конца.
    //   Loop   касание -> захват (spell slam two x2.5), цель в стане; 0.3 и 0.75 — удары о землю (по 30% урона);
    //          1.35 — пинок в землю: 40% урона цели + урон по площади 250, стан 1 с, 2 стака Bleed, фиолетовый столб;
    //          КОНЕЦ на 1.8 (щит снимается).
    private struct RicardoR
        private static integer array m_RicardoR
        private static integer MUI_RicardoR = -1
        unit c
        unit u
        integer phase // 0 рывок, 1 захват
        real r
        real dmg // урон цели
        real aoeDmg // урон последнего удара по площади

        static method RicardoR_Loop takes nothing returns nothing
            local thistype this
            local integer i = 0
            local boolean finish
            local real x
            local real y
            local unit e
            loop
                exitwhen i > MUI_RicardoR
                set this = m_RicardoR[i]
                set finish = not RicardoAlive(c) or not RicardoAlive(u)
                if not finish then
                    set r = RoundReal(r + 0.03, 2)
                    if phase == 0 then
                        // РЫВОК.
                        if RicardoDashStep(c, u, Ricardo_DashSpeed) then // 2000
                            set phase = 1
                            set r = 0.0
                            call SetUnitTimeScale(c, 2.5)
                            call SetUnitAnimationByIndex(c, 10) // spell slam two
                            if SpellBool(u) then
                                call StunUnit(c, u, 1.5) // держим до последнего удара
                            endif
                            call MakeSound("war3mapImported\\Hero_Ricardo_R1")
                        elseif r >= Ricardo_DashTime then // 0.6
                            set finish = true
                        endif
                    else
                        set x = GetUnitX(u)
                        set y = GetUnitY(u)
                        if r == 0.3 or r == 0.75 then
                            // УДАРЫ О ЗЕМЛЮ.
                            call RicardoStrike(c, u, dmg*0.3, RicardoR_ID)
                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_dustbrown.mdx", x, y, 0.0, 1.0, 1.3, 0.0))
                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_VergilSlashesYellow.mdx", x, y, GetUnitFacing(c), 1.6, 0.9, 50.0))
                            call DecorRemove(c, x, y, RicardoR_Aoe, RicardoR_Decor*0.5) // RicardoR_Aoe = 250, RicardoR_Decor = 40
                            call MakeSound("war3mapImported\\Hero_Ricardo_R" + I2S(GetRandomInt(2, 3)))
                        elseif r == 1.35 then
                            // ПИНОК В ЗЕМЛЮ: цель + площадь.
                            call RicardoStrike(c, u, dmg*0.4, RicardoR_ID)
                            call GroupEnumUnitsInRange(RicardoGroup, x, y, RicardoR_Aoe, NoDecor_Cond) // RicardoR_Aoe = 250
                            loop
                                set e = FirstOfGroup(RicardoGroup)
                                exitwhen e == null
                                call GroupRemoveUnit(RicardoGroup, e)
                                if SpellBool(e) and IsUnitEnemy(e, GetOwningPlayer(c)) then
                                    call RicardoStrike(c, e, aoeDmg, RicardoR_ID)
                                endif
                            endloop
                            if SpellBool(u) then
                                call StunUnit(c, u, RicardoR_Stun) // 1
                            endif
                            call RicardoBleed(c, u, RicardoR_Bleed) // 2
                            call MyRemoveEff(EffectSpawn("war3mapImported\\wos_te-leilv-diliepurple.mdx", x, y, GetUnitFacing(c), 1.4, 0.7, 0.0), 1.5)
                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_purple wave explosion.mdx", x, y, 0.0, 1.3, 0.8, 0.0))
                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_dustbrown.mdx", x, y, 0.0, 1.0, 2.0, 0.0))
                            call DecorRemove(c, x, y, RicardoR_Aoe, RicardoR_Decor) // RicardoR_Aoe = 250, RicardoR_Decor = 40
                            call MakeSound("war3mapImported\\Hero_Ricardo_R4")
                        endif
                        if r >= 1.8 then
                            set finish = true
                        endif
                    endif
                endif
                if finish then
                    // КОНЕЦ: щит снимается.
                    call SaveInteger(hs, GetHandleId(c), KEY_SHIELD, 0)
                    call StopSpellUnit2(c)
                    set c = null
                    set u = null
                    set m_RicardoR[i] = m_RicardoR[MUI_RicardoR]
                    set MUI_RicardoR = MUI_RicardoR - 1
                    set i = i - 1
                    if MUI_RicardoR == -1 then
                        call RicardoTick_Off(4)
                    endif
                    call this.destroy()
                endif
                set i = i + 1
            endloop
            set e = null
        endmethod

        static method RicardoR_Start takes unit NewC, unit NewU returns nothing
            local thistype this = thistype.create()
            local integer lvl = IMaxBJ(1, GetUnitAbilityLevel(NewC, RicardoR_ID))
            set MUI_RicardoR = MUI_RicardoR + 1
            set m_RicardoR[MUI_RicardoR] = this
            set c = NewC
            set u = NewU
            set phase = 0
            set r = 0.0
            set dmg = GetHeroStr(c, true)*(RicardoR_StrBase + RicardoR_StrStep*(lvl - 1)) // Сила x (2 + 1/ур.)
            set aoeDmg = GetHeroStr(c, true)*(RicardoR_AoeStrBase + RicardoR_AoeStrStep*(lvl - 1)) // Сила x (1 + 0.5/ур.)
            call SaveInteger(hs, GetHandleId(c), KEY_SHIELD, 1) // щит на всё время R
            call StartSpellUnit2(c)
            call VisionTimed(GetOwningPlayer(c), GetUnitX(u), GetUnitY(u), 500.0, 3.0)
            if MUI_RicardoR == 0 then
                call RicardoTick_On(4)
            endif
        endmethod
    endstruct

    // ==================== T: MY HAIR COUPOOOOOOOOONS!!! ====================
    // КАК РАБОТАЕТ T:
    //   Start  замах на месте (spell four one), неуязвим KEY_INVUL, фиолетовый заряд на груди.
    //   Loop   0.99 — неуязвимость снята, прыжок к точке 0.3 с (парабола 220); 1.29 — удар о землю (spell slam three):
    //          Сила x 5 в радиусе 450, отброс 200, 3 стака Bleed, кристаллы + волна + пыль; КОНЕЦ на 1.65.
    private struct RicardoT
        private static integer array m_RicardoT
        private static integer MUI_RicardoT = -1
        unit c
        real x // точка удара
        real y
        real r
        real step // шаг прыжка за тик
        real dmg
        effect e // заряд на груди

        static method RicardoT_Loop takes nothing returns nothing
            local thistype this
            local integer i = 0
            local unit u
            local real a
            loop
                exitwhen i > MUI_RicardoT
                set this = m_RicardoT[i]
                if RicardoAlive(c) and r <= 1.65 then
                    set r = RoundReal(r + 0.03, 2)
                    if r == RicardoT_Windup then // 0.99
                        // ПРЫЖОК.
                        call SaveInteger(hs, GetHandleId(c), KEY_INVUL, 0)
                        call DestroyEffect(e)
                        set e = null
                        set step = SquareRoot((x - GetUnitX(c))*(x - GetUnitX(c)) + (y - GetUnitY(c))*(y - GetUnitY(c)))*0.03/RicardoT_LeapTime // 0.3
                        call MakeSound("war3mapImported\\Hero_Ricardo_T2")
                    endif
                    if r > RicardoT_Windup and r <= RicardoT_Windup + RicardoT_LeapTime then // 0.99 .. 1.29
                        call MoveUnit(c, step, GAngle2(c, x, y))
                        call SetFly(c, Parabola(RicardoT_LeapHeight, RicardoT_LeapTime, r - RicardoT_Windup)) // 220
                    endif
                    if r == 1.29 then
                        // УДАР О ЗЕМЛЮ.
                        call SetFly(c, 0.0)
                        call SetUnitTimeScale(c, 1.0)
                        call SetUnitAnimationByIndex(c, 13) // spell slam three
                        call GroupEnumUnitsInRange(RicardoGroup, x, y, RicardoT_Aoe, NoDecor_Cond) // RicardoT_Aoe = 450
                        loop
                            set u = FirstOfGroup(RicardoGroup)
                            exitwhen u == null
                            call GroupRemoveUnit(RicardoGroup, u)
                            if SpellBool(u) and IsUnitEnemy(u, GetOwningPlayer(c)) then
                                call RicardoStrike(c, u, dmg, RicardoT_ID)
                                set a = GAngle3(x, y, u)
                                call MUE(u, RicardoT_Push, 0.3, a) // RicardoT_Push = 200
                                call RicardoBleed(c, u, RicardoT_Bleed) // 3
                            endif
                        endloop
                        call DestroyEffect(EffectSpawn("war3mapImported\\wos_T_kyaru_skill02purple.mdx", x, y, GetUnitFacing(c), 1.3, RicardoT_Aoe/1500.0*1.2, 0.0))
                        call DestroyEffect(EffectSpawn("war3mapImported\\wos_YC_Shockwave_b.mdx", x, y, 0.0, 1.0, RicardoT_Aoe/400.0, 0.0))
                        call MyRemoveEff(EffectSpawn("war3mapImported\\wos_te-leilv-diliepurple.mdx", x, y, 0.0, 1.3, 1.1, 0.0), 1.6)
                        call MyRemoveEff(EffectSpawn("war3mapImported\\wos_YC_BlackRockCrack.mdx", x, y, GetRandomReal(0.0, 360.0), 1.0, RicardoT_Aoe/1700.0*1.3, 0.0), 1.2)
                        call DestroyEffect(EffectSpawn("war3mapImported\\wos_dustbrown.mdx", x, y, 0.0, 1.0, 3.0, 0.0))
                        call DecorRemove(c, x, y, RicardoT_Aoe, RicardoT_Decor) // RicardoT_Aoe = 450, RicardoT_Decor = 80
                        call VisionTimed(GetOwningPlayer(c), x, y, RicardoT_Aoe*1.5, 3.0)
                        call MakeSound("war3mapImported\\Hero_Ricardo_T3")
                    endif
                else
                    // КОНЕЦ (время вышло или Рикардо умер).
                    call SaveInteger(hs, GetHandleId(c), KEY_INVUL, 0)
                    call SetFly(c, 0.0)
                    if e != null then
                        call DestroyEffect(e)
                        set e = null
                    endif
                    call StopSpellUnit2(c)
                    set c = null
                    set m_RicardoT[i] = m_RicardoT[MUI_RicardoT]
                    set MUI_RicardoT = MUI_RicardoT - 1
                    set i = i - 1
                    if MUI_RicardoT == -1 then
                        call RicardoTick_Off(5)
                    endif
                    call this.destroy()
                endif
                set i = i + 1
            endloop
            set u = null
        endmethod

        static method RicardoT_Start takes unit NewC, real NewX, real NewY returns nothing
            local thistype this = thistype.create()
            set MUI_RicardoT = MUI_RicardoT + 1
            set m_RicardoT[MUI_RicardoT] = this
            set c = NewC
            set x = NewX
            set y = NewY
            set r = 0.0
            set step = 0.0
            set dmg = GetHeroStr(c, true)*RicardoT_Str // Сила x 5
            call SaveInteger(hs, GetHandleId(c), KEY_INVUL, 1) // неуязвим на замахе
            call StartSpellUnit2(c)
            call SetUnitFacing(c, GAngle2(c, x, y)*bj_RADTODEG)
            call SetUnitTimeScale(c, 1.0)
            call SetUnitAnimationByIndex(c, 7) // spell four one
            set e = AddSpecialEffectTarget("war3mapImported\\wos_ChuShou_BY_Wood_Effect_Glow_GuiPaiQiGong_XuLiPurple.mdx", c, "chest")
            call VisionTimed(GetOwningPlayer(c), x, y, RicardoT_Aoe*1.5, 3.0)
            call MakeSound("war3mapImported\\Hero_Ricardo_T1")
            if MUI_RicardoT == 0 then
                call RicardoTick_On(5)
            endif
        endmethod
    endstruct

    // ==================== T2: COMPLETE AND TOTAL EXTERMINATION!!! ====================
    // КАК РАБОТАЕТ T2 (только в окне T-пассива; каст закрывает окно):
    //   Start  Рикардо неуязвим (KEY_INVUL), рывок к цели 2400/с.
    //   Loop   касание -> захват: цель неуязвима и в стане, 0.99 с висит перед Рикардо в сторону курсора (MouseOn);
    //          0.99 — бросок на 500 в сторону курсора (0.45 с, дуга 260), Рикардо прыгает следом (1.05 .. 1.59, дуга 320);
    //          1.59 — удар: цели Сила x 8 + стан 2 с, остальным в 450 Сила x 5 + стан 1 с, всем 3 стака Bleed,
    //          метки Vendetta задетых сгорают; КОНЕЦ на 2.1 (неуязвимость Рикардо снимается, курсор отпускается).
    private struct RicardoT2
        private static integer array m_RicardoT2
        private static integer MUI_RicardoT2 = -1
        unit c
        unit u
        integer phase // 0 рывок, 1 захват / бросок / удар
        real r
        real a // угол броска
        real x // куда падает цель
        real y
        real step // шаг цели за тик в полёте
        real jump // шаг Рикардо за тик в прыжке

        static method RicardoT2_Loop takes nothing returns nothing
            local thistype this
            local integer i = 0
            local boolean finish
            local player owner
            local unit e
            local real d
            loop
                exitwhen i > MUI_RicardoT2
                set this = m_RicardoT2[i]
                set owner = GetOwningPlayer(c)
                set finish = not RicardoAlive(c) or (phase == 0 and not RicardoAlive(u))
                if not finish then
                    set r = RoundReal(r + 0.03, 2)
                    if phase == 0 then
                        // РЫВОК.
                        if RicardoDashStep(c, u, RicardoT2_DashSpeed) then // 2400
                            set phase = 1
                            set r = 0.0
                            call SaveInteger(hs, GetHandleId(u), KEY_INVUL, 1)
                            if SpellBool(u) then
                                call StunUnit(c, u, 3.0)
                            endif
                            call SetMouseX(owner, GetUnitX(u) + 300.0*Cos(GAngle(c, u)))
                            call SetMouseY(owner, GetUnitY(u) + 300.0*Sin(GAngle(c, u)))
                            call MouseOn(owner)
                            call SetUnitTimeScale(c, 0.8)
                            call SetUnitAnimationByIndex(c, 14) // Spell Throw
                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_purple wave explosion.mdx", GetUnitX(c), GetUnitY(c), 0.0, 1.0, 0.7, 0.0))
                            call MakeSound("war3mapImported\\Hero_Ricardo_TT3")
                        elseif r >= Ricardo_DashTime then // 0.6
                            set finish = true
                        endif
                    elseif r < RicardoT2_Grab then // 0.99
                        // ЗАХВАТ: цель перед Рикардо в сторону курсора.
                        set a = GAngle2(c, GetMouseX(owner), GetMouseY(owner))
                        call SetUnitFacing(c, a*bj_RADTODEG)
                        call SetUnitX(u, GetUnitX(c) + 90.0*Cos(a))
                        call SetUnitY(u, GetUnitY(c) + 90.0*Sin(a))
                    elseif r == RicardoT2_Grab then // 0.99
                        // БРОСОК.
                        call MouseOff(owner)
                        set d = RicardoT2_Throw // 500
                        loop
                            set x = GetUnitX(u) + d*Cos(a)
                            set y = GetUnitY(u) + d*Sin(a)
                            exitwhen d <= 0.0 or PathableCheck(x, y)
                            set d = d - 50.0
                        endloop
                        set step = RMaxBJ(d, 0.0)*0.03/RicardoT2_ThrowTime // 0.45
                        set jump = SR0(GetUnitX(c), GetUnitY(c), x, y)*0.03/0.54
                        call DestroyEffect(EffectSpawn("war3mapImported\\wos_VergilSlashesYellow.mdx", GetUnitX(u), GetUnitY(u), a*bj_RADTODEG, 1.5, 1.0, 60.0))
                        call MakeSound("war3mapImported\\Hero_Ricardo_TT4")
                    endif
                    if phase == 1 and r > RicardoT2_Grab and r <= RicardoT2_Grab + RicardoT2_ThrowTime then // 0.99 .. 1.44
                        // ПОЛЁТ ЦЕЛИ (мимо защиты от контроля: она уже схвачена).
                        set d = GetUnitX(u) + step*Cos(a)
                        if PathableCheck(d, GetUnitY(u) + step*Sin(a)) then
                            call SetUnitX(u, d)
                            call SetUnitY(u, GetUnitY(u) + step*Sin(a))
                        endif
                        call SetFly(u, Parabola(RicardoT2_ThrowHeight, RicardoT2_ThrowTime, r - RicardoT2_Grab)) // 260
                    endif
                    if phase == 1 and r == 1.44 then
                        call SetFly(u, 0.0)
                        call DestroyEffect(EffectSpawn("war3mapImported\\wos_dustbrown.mdx", GetUnitX(u), GetUnitY(u), 0.0, 1.0, 1.5, 0.0))
                    endif
                    if phase == 1 and r > 1.05 and r <= 1.59 then
                        // ПРЫЖОК РИКАРДО.
                        call MoveUnit(c, jump, GAngle2(c, x, y))
                        call SetFly(c, Parabola(RicardoT2_JumpHeight, 0.54, r - 1.05)) // 320
                        call SetUnitFacing(c, GAngle2(c, x, y)*bj_RADTODEG)
                    endif
                    if phase == 1 and r == 1.59 then
                        // УДАР.
                        call SetFly(c, 0.0)
                        call SaveInteger(hs, GetHandleId(u), KEY_INVUL, 0)
                        call SetUnitTimeScale(c, 1.0)
                        call SetUnitAnimationByIndex(c, 13) // spell slam three
                        set x = GetUnitX(u)
                        set y = GetUnitY(u)
                        call GroupEnumUnitsInRange(RicardoGroup, x, y, RicardoT2_Aoe, NoDecor_Cond) // RicardoT2_Aoe = 450
                        loop
                            set e = FirstOfGroup(RicardoGroup)
                            exitwhen e == null
                            call GroupRemoveUnit(RicardoGroup, e)
                            if SpellBool(e) and IsUnitEnemy(e, owner) then
                                if e == u then
                                    call RicardoStrike(c, e, GetHeroStr(c, true)*RicardoT2_MainStr, RicardoT2_ID) // Сила x 8
                                    call StunUnit(c, e, RicardoT2_MainStun) // 2
                                else
                                    call RicardoStrike(c, e, GetHeroStr(c, true)*RicardoT2_AoeStr, RicardoT2_ID) // Сила x 5
                                    call StunUnit(c, e, RicardoT2_AoeStun) // 1
                                endif
                                call RicardoBleed(c, e, RicardoT2_Bleed) // 3
                                // Метки Vendetta сгорают (урон выше уже получил +20% от G-пассива).
                                call SaveInteger(RicardoTable, GetHandleId(e), 2, 0)
                                call UnitRemoveAbility(e, RicardoVendettaBuff_ID)
                            endif
                        endloop
                        call DestroyEffect(EffectSpawn("war3mapImported\\wos_T_kyaru_skill02purple.mdx", x, y, a*bj_RADTODEG, 1.2, RicardoT2_Aoe/1500.0*1.3, 0.0))
                        call DestroyEffect(EffectSpawn("war3mapImported\\wos_OPm (513)purple.mdx", x, y, 0.0, 1.5, RicardoT2_Aoe/496.0, 0.0))
                        call DestroyEffect(EffectSpawn("war3mapImported\\wos_YC_Shockwave_b.mdx", x, y, 0.0, 1.0, RicardoT2_Aoe/400.0, 0.0))
                        call MyRemoveEff(EffectSpawn("war3mapImported\\wos_te-leilv-diliepurple.mdx", x, y, a*bj_RADTODEG, 1.2, 1.2, 0.0), 1.8)
                        call DestroyEffect(EffectSpawn("war3mapImported\\wos_dustbrown.mdx", x, y, 0.0, 1.0, 3.2, 0.0))
                        call DecorRemove(c, x, y, RicardoT2_Aoe, RicardoT2_Decor) // RicardoT2_Aoe = 450, RicardoT2_Decor = 100
                        call VisionTimed(owner, x, y, RicardoT2_Aoe*1.5, 3.0)
                        call MakeSound("war3mapImported\\Hero_Ricardo_TT2")
                        call MakeSound("war3mapImported\\Hero_Ricardo_TT6")
                        call MakeSound("war3mapImported\\Hero_Ricardo_TT7")
                    endif
                    if phase == 1 and r >= 2.1 then
                        set finish = true
                    endif
                endif
                if finish then
                    // КОНЕЦ: неуязвимость и полёт сняты, курсор отпущен.
                    call SaveInteger(hs, GetHandleId(c), KEY_INVUL, 0)
                    call SetFly(c, 0.0)
                    if u != null then
                        call SaveInteger(hs, GetHandleId(u), KEY_INVUL, 0)
                        call SetFly(u, 0.0)
                    endif
                    call MouseOff(owner)
                    call StopSpellUnit2(c)
                    set c = null
                    set u = null
                    set m_RicardoT2[i] = m_RicardoT2[MUI_RicardoT2]
                    set MUI_RicardoT2 = MUI_RicardoT2 - 1
                    set i = i - 1
                    if MUI_RicardoT2 == -1 then
                        call RicardoTick_Off(6)
                    endif
                    call this.destroy()
                endif
                set i = i + 1
            endloop
            set owner = null
            set e = null
        endmethod

        static method RicardoT2_Start takes unit NewC, unit NewU returns nothing
            local thistype this = thistype.create()
            local integer window = LoadInteger(RicardoTable, GetHandleId(NewC), 9)
            set MUI_RicardoT2 = MUI_RicardoT2 + 1
            set m_RicardoT2[MUI_RicardoT2] = this
            set c = NewC
            set u = NewU
            set phase = 0
            set r = 0.0
            set a = GAngle(c, u)
            if window != 0 then
                call RicardoVengeance(window).Close() // каст T2 закрывает окно, кнопка T возвращается
            endif
            call SaveInteger(hs, GetHandleId(c), KEY_INVUL, 1)
            call StartSpellUnit2(c)
            call VisionTimed(GetOwningPlayer(c), GetUnitX(u), GetUnitY(u), 600.0, 3.0)
            call MakeSound("war3mapImported\\Hero_Ricardo_TT5")
            if MUI_RicardoT2 == 0 then
                call RicardoTick_On(6)
            endif
        endmethod
    endstruct

    // ==================== G: Payback ====================
    // КАК РАБОТАЕТ G:
    //   Start  стойка 0.99 с (Spell + бафф B08C), щит 15% потерянного HP на 3 с (RicardoTable 4/5, кольцо на герое).
    //   Ricardo_DamageHook: враг ударил в стойке -> RicardoG_Counter: Рикардо неуязвим, рывок к врагу 2600/с.
    //   Loop   касание -> контратака Сила x 3, 1 стак Bleed, снятие всех дебаффов (spell five); неуязвимость снята.
    //          КОНЕЦ на 3 с (щит снимается).
    private struct RicardoG
        private static integer array m_RicardoG
        private static integer MUI_RicardoG = -1
        unit c
        unit u // кого контратакуем (null — ещё никого)
        integer phase // 0 стойка, 1 рывок, 2 после удара
        real r
        real phaseR // время в фазе рывка
        effect e // кольцо щита

        method Counter takes unit attacker returns nothing
            if phase != 0 or r >= RicardoG_Guard then // 0.99
                return
            endif
            set phase = 1
            set phaseR = 0.0
            set u = attacker
            call SaveInteger(hs, GetHandleId(c), KEY_INVUL, 1) // неуязвим на рывке
            call UnitRemoveAbility(c, 'B08C')
            call BlinkEff(c)
            call MakeSound("war3mapImported\\Hero_Ricardo_G1")
        endmethod

        static method RicardoG_Loop takes nothing returns nothing
            local thistype this
            local integer i = 0
            local integer h
            loop
                exitwhen i > MUI_RicardoG
                set this = m_RicardoG[i]
                set h = GetHandleId(c)
                if RicardoAlive(c) and r < RicardoG_ShieldTime then // 3
                    set r = RoundReal(r + 0.03, 2)
                    if phase == 1 then
                        // РЫВОК К ОБИДЧИКУ.
                        set phaseR = phaseR + 0.03
                        if not RicardoAlive(u) or phaseR > Ricardo_DashTime then // 0.6
                            set phase = 2
                            call SaveInteger(hs, h, KEY_INVUL, 0)
                            call StopSpellUnit2(c)
                        elseif RicardoDashStep(c, u, RicardoG_DashSpeed) then // 2600
                            // КОНТРАТАКА.
                            set phase = 2
                            call SaveInteger(hs, h, KEY_INVUL, 0)
                            call DebuffClear(c)
                            call SetUnitTimeScale(c, 1.5)
                            call SetUnitAnimationByIndex(c, 8) // spell five
                            call RicardoStrike(c, u, GetHeroStr(c, true)*RicardoG_CounterStr, RicardoG_ID) // Сила x 3
                            call RicardoBleed(c, u, 1)
                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_VergilSlashesYellow.mdx", GetUnitX(u), GetUnitY(u), GetUnitFacing(c), 1.4, 1.0, 60.0))
                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_dustbrown.mdx", GetUnitX(u), GetUnitY(u), 0.0, 1.0, 1.2, 0.0))
                            call DecorRemove(c, GetUnitX(u), GetUnitY(u), 200.0, RicardoG_Decor) // RicardoG_Decor = 20
                            call MakeSound("war3mapImported\\Hero_Ricardo_G3")
                            call StopSpellUnit2(c)
                        endif
                    elseif phase == 0 and r >= RicardoG_Guard then // 0.99
                        // СТОЙКА ЗАКОНЧИЛАСЬ БЕЗ УДАРА.
                        set phase = 2
                        call StopSpellUnit2(c)
                    endif
                    if LoadReal(RicardoTable, h, 4) <= 0.0 and e != null then // щит пробит
                        call DestroyEffect(e)
                        set e = null
                    endif
                else
                    // КОНЕЦ: щит и неуязвимость сняты (щит — только если новая стойка его не перезаписала).
                    if LoadInteger(RicardoTable, h, 6) == this then
                        call SaveReal(RicardoTable, h, 4, 0.0)
                        call RemoveSavedInteger(RicardoTable, h, 6)
                    endif
                    if phase == 1 then
                        call SaveInteger(hs, h, KEY_INVUL, 0)
                    endif
                    if phase == 0 then
                        call StopSpellUnit2(c)
                    endif
                    if e != null then
                        call DestroyEffect(e)
                        set e = null
                    endif
                    set c = null
                    set u = null
                    set m_RicardoG[i] = m_RicardoG[MUI_RicardoG]
                    set MUI_RicardoG = MUI_RicardoG - 1
                    set i = i - 1
                    if MUI_RicardoG == -1 then
                        call RicardoTick_Off(7)
                    endif
                    call this.destroy()
                endif
                set i = i + 1
            endloop
        endmethod

        static method RicardoG_Start takes unit NewC returns nothing
            local thistype this
            local integer h = GetHandleId(NewC)
            local integer old = LoadInteger(RicardoTable, h, 6)
            if old != 0 then
                set thistype(old).r = RicardoG_ShieldTime // прошлая стойка ещё жива — закончить её
            endif
            set this = thistype.create()
            set MUI_RicardoG = MUI_RicardoG + 1
            set m_RicardoG[MUI_RicardoG] = this
            set c = NewC
            set u = null
            set phase = 0
            set r = 0.0
            set phaseR = 0.0
            call SaveInteger(RicardoTable, h, 6, this)
            call SaveReal(RicardoTable, h, 4, (GetUnitState(c, UNIT_STATE_MAX_LIFE) - GetWidgetLife(c))*RicardoG_ShieldMissing) // 15%
            set e = AddSpecialEffectTarget("war3mapImported\\wos_ringaura_r31.mdx", c, "origin")
            call StartSpellUnit2(c)
            call SetUnitTimeScale(c, 0.65)
            call SetUnitAnimationByIndex(c, 16) // Spell
            call BuffUnit01(c, c, RicardoGuardSpell_ID, "bloodlust", 1)
            call MakeSound("war3mapImported\\Hero_Ricardo_G2")
            if MUI_RicardoG == 0 then
                call RicardoTick_On(7)
            endif
        endmethod
    endstruct

    private struct RicardoTick_Loop extends array
        static method Loop takes nothing returns nothing
            if RicardoTick_Active[1] then
                call RicardoQ.RicardoQ_Loop()
            endif
            if RicardoTick_Active[2] then
                call RicardoW.RicardoW_Loop()
            endif
            if RicardoTick_Active[3] then
                call RicardoE.RicardoE_Loop()
            endif
            if RicardoTick_Active[4] then
                call RicardoR.RicardoR_Loop()
            endif
            if RicardoTick_Active[5] then
                call RicardoT.RicardoT_Loop()
            endif
            if RicardoTick_Active[6] then
                call RicardoT2.RicardoT2_Loop()
            endif
            if RicardoTick_Active[7] then
                call RicardoG.RicardoG_Loop()
            endif
            if RicardoTick_Active[8] then
                call RicardoVengeance.RicardoVengeance_Loop()
            endif
        endmethod

        private static method onInit takes nothing returns nothing
            set RicardoTick_Callback = function thistype.Loop
        endmethod
    endstruct

    // Первый каст / урон (и TestHero.j): Рикардо в списке F, кнопка T2 добавлена и спрятана, SetFlyInit для прыжков.
    function Ricardo_Register takes unit hero returns nothing
        local integer h = GetHandleId(hero)
        if GetUnitTypeId(hero) != Ricardo_ID or IsUnitIllusion(hero) or LoadBoolean(RicardoTable, h, 10) then
            return
        endif
        call SaveBoolean(RicardoTable, h, 10, true)
        call GroupAddUnit(RicardoHeroes, hero)
        call SetFlyInit(hero)
        if GetUnitAbilityLevel(hero, RicardoT2_ID) == 0 then
            call UnitAddAbility(hero, RicardoT2_ID)
            call UnitMakeAbilityPermanent(hero, true, RicardoT2_ID)
        endif
        call SetPlayerAbilityAvailable(GetOwningPlayer(hero), RicardoT2_ID, false)
    endfunction

    // TEST (Escape): окно T2 закрыть, КД пассива и T2 сбросить. Адаптер TEST сам снимает КД Q..G.
    function Ricardo_ResetForTest takes unit hero returns nothing
        local integer window
        call Ricardo_Register(hero)
        set window = LoadInteger(RicardoTable, GetHandleId(hero), 9)
        if window != 0 then
            call RicardoVengeance(window).Close()
        endif
        call SaveReal(RicardoTable, GetHandleId(hero), 7, 0.0)
        call BlzEndUnitAbilityCooldown(hero, RicardoT2_ID)
    endfunction

    // CastCheck: враг с Bleed кастует способность или предмет — урон и минус стак.
    function Ricardo_OnCast takes unit caster returns nothing
        local integer h = GetHandleId(caster)
        local integer stacks = LoadInteger(RicardoTable, h, 0)
        local unit source
        if stacks <= 0 then
            return
        endif
        if GetUnitAbilityLevel(caster, RicardoBleedBuff_ID) == 0 then // бафф истёк или снят
            call SaveInteger(RicardoTable, h, 0, 0)
            return
        endif
        set source = LoadUnitHandle(RicardoTable, h, 1)
        set stacks = stacks - 1
        call SaveInteger(RicardoTable, h, 0, stacks)
        if stacks == 0 then
            call UnitRemoveAbility(caster, RicardoBleedBuff_ID)
        endif
        if source != null and GetUnitTypeId(source) != 0 then
            call DamageSource(RicardoBleedSpell_ID)
            call dmgphys(source, caster, GetHeroStr(source, true)*RicardoBleed_Str + RicardoBleed_Flat) // Сила x 0.5 + 30
        endif
        call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_blood impact.mdx", caster, "chest"))
        set source = null
    endfunction

    // DmgSys, входящий урон (до DamageCheck):
    //   G-пассив — урон Рикардо +2% за метку цели; стойка G — контратака; щит G поглощает;
    //   F — враг, ударивший Рикардо или союзного героя в 900 от него, получает метку (раз в 1 с).
    function Ricardo_DamageHook takes unit source, unit target, real damage, boolean isEnemy returns real
        local integer h
        local integer guard
        local real shield
        local unit r
        local integer i
        if damage <= 0.0 or source == null or target == null or not isEnemy then
            return damage
        endif
        if GetUnitTypeId(source) == Ricardo_ID then
            call Ricardo_Register(source)
            set damage = damage*(1.0 + RicardoG_MarkBonus*LoadInteger(RicardoTable, GetHandleId(target), 2)) // +2% за метку
        endif
        if GetUnitTypeId(target) == Ricardo_ID then
            call Ricardo_Register(target)
            set h = GetHandleId(target)
            set guard = LoadInteger(RicardoTable, h, 6)
            if guard != 0 and IsUnitType(source, UNIT_TYPE_HERO) then
                call RicardoG(guard).Counter(source)
            endif
            set shield = LoadReal(RicardoTable, h, 4)
            if shield > 0.0 then
                call SaveReal(RicardoTable, h, 4, RMaxBJ(0.0, shield - damage))
                set damage = RMaxBJ(0.0, damage - shield)
            endif
        endif
        // F: метка за удар по Рикардо / союзному герою рядом.
        if IsUnitType(source, UNIT_TYPE_HERO) and BlzGroupGetSize(RicardoHeroes) > 0 and LoadReal(RicardoTable, GetHandleId(source), 3) <= RicardoNow() then
            set i = BlzGroupGetSize(RicardoHeroes) - 1
            loop
                exitwhen i < 0
                set r = BlzGroupUnitAt(RicardoHeroes, i)
                if RicardoAlive(r) and GetUnitAbilityLevel(r, RicardoF_ID) > 0 and IsUnitEnemy(source, GetOwningPlayer(r)) and (target == r or (IsUnitType(target, UNIT_TYPE_HERO) and IsUnitAlly(target, GetOwningPlayer(r)) and SR2(r, target) <= RicardoF_Radius)) then // 900
                    call SaveReal(RicardoTable, GetHandleId(source), 3, RicardoNow() + RicardoF_MarkCooldown) // 1
                    call RicardoMarks(source, 1)
                    set i = -1
                endif
                set i = i - 1
            endloop
        endif
        set r = null
        return damage
    endfunction

    // Death.j: убит союзный герой Рикардо — убийце 10 меток (раз в 20 с на Рикардо).
    function Ricardo_Death takes unit dying, unit killer returns nothing
        local unit r
        local integer i
        if killer == null or not IsUnitType(dying, UNIT_TYPE_HERO) or IsUnitIllusion(dying) or not IsUnitType(killer, UNIT_TYPE_HERO) then
            return
        endif
        set i = BlzGroupGetSize(RicardoHeroes) - 1
        loop
            exitwhen i < 0
            set r = BlzGroupUnitAt(RicardoHeroes, i)
            if GetUnitAbilityLevel(r, RicardoF_ID) > 0 and IsUnitAlly(dying, GetOwningPlayer(r)) and IsUnitEnemy(killer, GetOwningPlayer(r)) and LoadReal(RicardoTable, GetHandleId(r), 8) <= RicardoNow() then
                call SaveReal(RicardoTable, GetHandleId(r), 8, RicardoNow() + RicardoF_KillCooldown) // 20
                call RicardoMarks(killer, RicardoF_MaxMarks) // 10
                set i = -1
            endif
            set i = i - 1
        endloop
        set r = null
    endfunction

    // WoS_Pick_Init (конец раунда): все метки Vendetta сгорают.
    function Ricardo_RoundEnd takes nothing returns nothing
        local unit u
        loop
            set u = FirstOfGroup(RicardoMarked)
            exitwhen u == null
            call GroupRemoveUnit(RicardoMarked, u)
            call SaveInteger(RicardoTable, GetHandleId(u), 2, 0)
            call UnitRemoveAbility(u, RicardoVendettaBuff_ID)
        endloop
    endfunction

    // ==================== ВХОДЫ ИЗ CastCheck.j ====================
    function RicardoQ_Start takes unit hero, unit target returns nothing
        call Ricardo_Register(hero)
        call RicardoQ.RicardoQ_Start(hero, target)
    endfunction

    function RicardoW_Start takes unit hero, unit target returns nothing
        call Ricardo_Register(hero)
        call RicardoW.RicardoW_Start(hero, target)
    endfunction

    function RicardoE_Start takes unit hero, unit target returns nothing
        call Ricardo_Register(hero)
        call RicardoE.RicardoE_Start(hero, target)
    endfunction

    function RicardoR_Start takes unit hero, unit target returns nothing
        call Ricardo_Register(hero)
        call RicardoR.RicardoR_Start(hero, target)
    endfunction

    function RicardoT_Start takes unit hero, real x, real y returns nothing
        call Ricardo_Register(hero)
        call RicardoT.RicardoT_Start(hero, x, y)
    endfunction

    function RicardoT2_Start takes unit hero, unit target returns nothing
        call Ricardo_Register(hero)
        call RicardoT2.RicardoT2_Start(hero, target)
    endfunction

    function RicardoG_Start takes unit hero returns nothing
        call Ricardo_Register(hero)
        call RicardoG.RicardoG_Start(hero)
    endfunction

    private function InitRicardoSpells takes nothing returns nothing
        call TimerStart(RicardoClock, 1000000.0, false, null)
    endfunction
endlibrary
