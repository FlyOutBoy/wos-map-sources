library NahidaSpells initializer InitNahidaSpells uses GearSystems, AAADest
    // =====================================================================================================
    // NAHIDA (Genshin Impact), Dendro Support. TEST 2026-11-17, перенесена в MAIN 17.11 (Gacha, Easy, покупатель Soul).
    //   Q Akara            AoE Dendro по точке (+ корни 1.5 с на 5 уровне).
    //   W Tri-Karma        крутящаяся «линия» перед Нахидой (как R Невиллета / ER Халибель): враги на линии
    //                      помечаются и связываются; W ещё раз или S — досрочный конец, КД с конца.
    //   E Akasha Link      связь с союзным героем: его Fire/Water/Lightning сразу даёт Dendro-реакцию.
    //   R Samsara          враг наносит меньше урона, пока действует дебафф.
    //   T Shrine of Maya   огромная зона: союзникам +40 к главному стату и мана, реакции x2, все враги внутри «связаны».
    //   F Compassion       пассивка: Dendro-реакция рядом с Нахидой лечит реагировавшего героя и её саму.
    //   G Preserved Consc. (35 ур.) смертельный удар по союзнику отменяется, контроль снимается, +30% HP.
    //
    // Правила Dendro, Burning, Quicken и ядер Bloom задаёт AAADest.
    // Dendro-реакции, копии W, компенсация F и множитель T рассчитываются в AAADest.
    // DmgSys: Nahida_DamageHook — Samsara и Tri-Karma от урона элементального дебаффа.
    //
    // КАК ЧИТАТЬ ФАЙЛ (как Altair): способность = struct с методами <Имя>_Start (каст) и <Имя>_Loop (тик 0.03).
    // Один таймер 0.03 на всех Нахид: NahidaTick_On(k)/NahidaTick_Off(k), k — номер способности.
    // Время r округляется RoundReal(r + 0.03, 2), сравнения r == 0.27 точные.
    // Справа от строк с глобалами настроек в комментарии — их значения.
    // NahidaTable[юнит]: см. ключи KEY_* ниже. Время — TimerGetElapsed(HealRegenClock).
    // =====================================================================================================
    globals
        // ==================== ТИК ====================
        // k: 0 NahidaQ, 1 NahidaW, 2 NahidaHero (связи, E, R, G, T раз в 0.09 с)
        private timer NahidaTick_Timer = CreateTimer()
        private boolean array NahidaTick_Active
        private integer NahidaTick_Users = 0
        private code NahidaTick_Callback = null

        // ==================== COMMON ====================
        integer Nahida_ID = 'H005'
        integer NahidaQ_ID = 'A18C'
        integer NahidaW_ID = 'A18D'
        integer NahidaE_ID = 'A18E'
        private constant integer NAHIDA_E_BUFF_SPELL = 'A191'
        constant integer NahidaE_Buff_ID = 'B085'
        // 06.12: заряд Dendro у союзника связи (Ainf 1 с, tools/stage_nahida_e_charge_buff.py)
        private constant integer NAHIDA_E_CHARGE_SPELL = 'A1C6'
        constant integer NahidaE_ChargeBuff_ID = 'B09D'
        integer NahidaR_ID = 'A18F'
        private constant integer NAHIDA_R_DEBUFF_SPELL = 'A190'
        constant integer NahidaR_Debuff_ID = 'B084'
        integer NahidaT_ID = 'A18G'
        integer NahidaF_ID = 'A18H'
        integer NahidaG_ID = 'A18I'
        hashtable NahidaTable = InitHashtable()
        // Ключи NahidaTable
        constant integer NAHIDA_KEY_HERO = 0 // на Нахиде: экземпляр NahidaHero
        // Пары W хранятся по ID меток в порядке от новой к старой.
        private hashtable NahidaWBeams = InitHashtable()
        constant integer NAHIDA_KEY_AKASHA_HERO = 10 // на союзнике: Нахида (экземпляр NahidaHero)
        constant integer NAHIDA_KEY_AKASHA_END = 11
        private constant integer KEY_SAMSARA_END = 20 // на враге
        private constant integer KEY_SAMSARA_CUT = 21 // % меньше урона
        private constant integer KEY_SAMSARA_OWNER = 22 // экземпляр NahidaHero
        private constant integer KEY_SAMSARA_FX = 23 // знак R под ногами
        private group NahidaR_Scan = CreateGroup()
        private constant integer KEY_G_END = 30 // на союзнике
        private constant integer KEY_G_FX = 31
        private constant integer KEY_G_OWNER = 33 // экземпляр NahidaHero
        private constant integer KEY_G_ROOTS = 32 // аура корней у ветви G (wos_NahidaG_RootAura.mdx)
        private constant integer KEY_SHRINE_STAT = 40 // на союзнике: сколько стата дал Shrine (0 = нет)
        private constant integer KEY_SHRINE_FX = 41
        private constant integer KEY_SHRINE_RETRY = 42 // на юните: когда можно снова повесить B086
        private boolean NahidaSoundsWarmed = false
        private trigger NahidaKeyTrigger = CreateTrigger() // S и W во время W

        // ==================== Q: Akara ====================
        real NahidaQ_DamageFlat = 150.0 // 17.11: + 150 статиком
        real NahidaQ_DamageIntBase = 1.0 // урон: 150 + Int x (1/2/3/4/5) маг.
        real NahidaQ_DamageIntStep = 1.0
        real NahidaQ_Aoe = 500.0
        real NahidaQ_DamageAt = 0.42 // сек после каста
        integer NahidaQ_RootLevel = 35 // уровень героя
        real NahidaQ_RootTime = 1.0

        // ==================== W: Tri-Karma ====================
        real NahidaW_Duration = 2.5 // сколько крутится максимум (17.11: 3.0 -> 2.5)
        private constant real NAHIDA_W_EXTEND = 0.45
        private constant real NAHIDA_W_MODEL_LENGTH = 1200.0 // authored length of the line model
        private constant real NAHIDA_W_HALF_WIDTH = 375.0
        real NahidaW_TurnRate = 7.5 // градусов за тик 0.03 — потолок скорости поворота за мышью
        real NahidaW_TurnEase = 0.15 // желаемая скорость = 15% оставшегося угла за тик
        real NahidaW_TurnAccel = 0.45 // скорость догоняет желаемую на 45% за тик (без рывков при скачке мыши)
        real Nahida_VisionExtra = 400.0 // вижн Q/W/T: вся зона + 400
        private constant real NAHIDA_W_AIM_DISTANCE = 150.0
        private constant real NAHIDA_W_AIM_HEIGHT = 150.0
        private constant real NAHIDA_W_MARK_HEIGHT = 75.0 // высота груди: концы молний связи
        private constant real NAHIDA_W_BIRTH = 0.60 // Birth обеих моделей W
        real NahidaW_MarkDamageFlat = 100.0 // урон при пометке
        real NahidaW_MarkDamageIntBase = 1.0
        real NahidaW_MarkDamageIntStep = 0.75
        real NahidaW_LinkBase = 7.0 // связь держится 7/8/9/10/11 с
        real NahidaW_LinkStep = 1.0
        real NahidaW_TriggerIntBase = 1.0 // Tri-Karma: Int x множитель всем связанным
        real NahidaW_TriggerIntStep = 0.15
        real NahidaW_TriggerCd = 2.0 // 04.12: не чаще раза в 2 с (было 1)
        integer NahidaW_ReplicateLevel = 35 // с этого уровня героя элементы копируются на связанных
        integer NahidaW_Lv35Level = 35 // 01.12: с этого уровня героя линия W длиннее
        real NahidaW_Lv35Range = 200.0 // + к длине линии (из cast range A18D), модель scale = длина/1200
        real NahidaW_ShrineDamageCut = 35.0 // пока W крутится и Нахида внутри своего храма T — получаемый урон −35%

        // ==================== E: Akasha Link ====================
        real NahidaE_DurationBase = 6.0 // 6/7/8/9/10 с
        real NahidaE_DurationStep = 1.0
        // 06.12: каждую секунду связи союзник получает заряд на 1 с; его следующий удар
        // снимает заряд и вешает Dendro на цель (6/7/8/9/10 зарядов за связь).
        real NahidaE_ChargeInterval = 1.0
        constant real NahidaE_LifestealBase = 10.0
        constant real NahidaE_LifestealStep = 4.0
        real NahidaE_RegenBase = 5.0 // 30.11: +HP/сек обоим на время связи: 5/10/15/20/25
        real NahidaE_RegenStep = 5.0
        // Spell lifesteal is resolved outside native damage dispatch.
        private constant integer NAHIDA_E_QUEUE_MAX = 200
        private boolean NahidaE_Resolving = false
        private integer NahidaE_QCount = 0
        private unit array NahidaE_QSrc
        private unit array NahidaE_QDst
        private unit array NahidaE_QHealPartner
        private real array NahidaE_QAmt

        // ==================== R: Samsara ====================
        real NahidaR_CutBase = 40.0 // % меньше урона: 40/45/50/55/60
        real NahidaR_CutStep = 5.0
        real NahidaR_DurationBase = 4.0 // сон 4/5/6/7/8 с (бафф A190 в объекте 8 с, раньше снимается кодом)
        real NahidaR_DurationStep = 1.0
        integer NahidaR_ShrineLevel = 35 // с 35 ур. героя R, сотворённая внутри своего храма T, —
        real NahidaR_ShrineAoe = 450.0 // 01.12: сон всем врагам в 450 вокруг цели (раньше: КД x0.6)

        // ==================== T: Shrine of Maya ====================
        real NahidaT_Aoe = 1500.0 // 30.11: 1350 -> 1500 (модель масштабируется: NahidaT_Aoe/NahidaT_ShrineRadius)
        real NahidaT_Duration = 15.0 // 17.11: 10 -> 15
        real NahidaT_PulsePeriod = 2.0 // 06.12: 1 -> 2 с. 30.11: раз в N с Dendro всем врагам внутри + элементы предметов (Ryujin/Nejibana/Gonryomaru) без урона
        real NahidaT_Decor = 50.0 // урон декору в храме при касте
        real NahidaQ_Decor = 20.0
        integer NahidaT_MainStat = 40 // + к главному стату союзным героям внутри
        real NahidaT_ManaPct = 2.0 // % макс. маны в секунду
        real NahidaT_ReactionMult = 1.5 // 04.12: reaction damage inside the shrine (was 1.75)
        private constant integer NAHIDA_T_BUFF_SPELL = 'A192' // Ainf-даммик, 12 с
        constant integer NahidaT_Buff_ID = 'B086' // Shrine of Maya: висит на всех внутри храма
        real NahidaT_BuffRetry = 1.0 // не вешается (иммунитет) — повтор не чаще раза в 1 с
        real NahidaT_ShrineRadius = 770.0 // радиус модели храма при scale 1 (tools/build_nahida_t_shrine.py)
        real NahidaT_CastTime = 0.75 // храм проявляется (альфа 0 -> 255, Birth ускорен под это время)
        real NahidaT_Anim1Speed = 1.56 // Spell 3-1 (#9, 1.167 с) за время появления храма
        real NahidaT_HoldTime = 0.15 // Spell 3-2 (#10, петля) после появления
        real NahidaT_Anim3Speed = 2.0 // Spell 3-3
        real NahidaT_Recovery = 0.50 // пауза и неуязвимость после появления храма

        // ==================== F: Compassion Illuminated ====================
        real NahidaF_Range = 1500.0 // аура: союзный герой рядом с Нахидой (17.11: 900 -> 1500)
        real NahidaF_HpPct = 2.0
        real NahidaF_ManaPct = 3.0
        constant boolean NahidaF_NativeCooldown = true
        real NahidaF_Cd = 1.0
        integer NahidaF_AllyLevel = 25 // с этого уровня Нахиды восстанавливают все союзные герои в ауре
        integer NahidaF_Lv35Level = 35
        real NahidaF_Lv35Mult = 1.5 // с 35 ур. восстановление F x1.5

        // ==================== G: Preserved Consciousness ====================
        integer NahidaG_Level = 35
        real NahidaG_Duration = 3.0
        constant real NahidaG_RegenPerSecond = 2.5 // % max HP
        constant real NahidaG_RegenThreshold = 15.0
    endglobals

    // ==================== ТИК: включить / выключить способность k ====================
    private function NahidaTick_On takes integer k returns nothing
        if not NahidaTick_Active[k] then
            set NahidaTick_Active[k] = true
            set NahidaTick_Users = NahidaTick_Users + 1
            if NahidaTick_Users == 1 then
                call TimerStart(NahidaTick_Timer, 0.03, true, NahidaTick_Callback)
            endif
        endif
    endfunction

    private function NahidaTick_Off takes integer k returns nothing
        if NahidaTick_Active[k] then
            set NahidaTick_Active[k] = false
            set NahidaTick_Users = NahidaTick_Users - 1
            if NahidaTick_Users <= 0 then
                set NahidaTick_Users = 0
                call PauseTimer(NahidaTick_Timer)
            endif
        endif
    endfunction

    // ==================== COMMON: помощники ====================
    private function NahidaLevel takes unit c, integer id returns integer
        return IMaxBJ(1, GetUnitAbilityLevel(c, id))
    endfunction

    // G: снять ветвь Ирминсуля и ауру корней с союзника (h = GetHandleId союзника).
    private function NahidaG_FxOff takes integer h returns nothing
        call DestroyEffect(LoadEffectHandle(NahidaTable, h, KEY_G_FX))
        call RemoveSavedHandle(NahidaTable, h, KEY_G_FX)
        call DestroyEffect(LoadEffectHandle(NahidaTable, h, KEY_G_ROOTS))
        call RemoveSavedHandle(NahidaTable, h, KEY_G_ROOTS)
    endfunction

    // Конец G: снять эффекты и защиту от смерти.
    private function NahidaG_End takes unit ally returns nothing
        local integer h = GetHandleId(ally)
        call NahidaG_FxOff(h)
        call RemoveSavedReal(NahidaTable, h, KEY_G_END)
        call RemoveSavedInteger(NahidaTable, h, KEY_G_OWNER)
    endfunction

    private function NahidaW_CatchSound takes nothing returns nothing
        call MakeSound("war3mapImported\\Hero_Nahida_W_Catch_Eff" + I2S(GetRandomInt(1, 3)))
    endfunction

    // +amount к главному стату (минус — снять).
    private function NahidaAddMainStat takes unit u, integer amount returns nothing
        if GetMainStatInt(u) then
            call SetHeroInt(u, GetHeroInt(u, false) + amount, true)
        elseif GetMainStatAgi(u) then
            call SetHeroAgi(u, GetHeroAgi(u, false) + amount, true)
        else
            call SetHeroStr(u, GetHeroStr(u, false) + amount, true)
        endif
    endfunction

    struct NahidaWMark
        unit target
        effect fx
        real expires
        real birthEnd
        real x
        real y
        real z
        thistype next

        method Move takes nothing returns nothing
            set x = GetUnitX(target)
            set y = GetUnitY(target)
            set z = BlzGetUnitZ(target) + NAHIDA_W_MARK_HEIGHT // концы молний связи (сама метка висит на chest)
        endmethod
    endstruct

    // ==================== NAHIDA HERO: состояние одной Нахиды ====================
    // Метки W и молнии обновляются раз в 0.03 с, остальные эффекты — раз в 0.09 с.
    struct NahidaHero
        static thistype array m_NahidaHero
        static integer MUI_NahidaHero = -1
        unit c
        NahidaWMark firstMark // новые метки в начале списка
        group buffed // союзники с бонусом Shrine
        unit eAlly // союзник Akasha Link
        real eBuffGraceUntil
        real eChargeNext // время следующего заряда Dendro союзнику (NahidaE_ChargeInterval)
        effect eCasterAura
        effect eAllyAura
        effect eCasterOverhead
        effect eAllyOverhead
        real eLifesteal // доля урона заклинания, которую получает каждый участник
        real eRegen // HP/сек обоим участникам связи (NahidaE_RegenBase + Step*(lvl-1))
        unit gAlly // союзник под G (снять эффект по истечении)
        group rTargets // враги под R (знак wos_NahidaR_Ground.mdx у каждого — KEY_SAMSARA_FX)
        boolean shrine
        real shrineX
        real shrineY
        real shrineEnd
        effect shrineFx
        effect shrineFx2
        boolean triKarmaPending
        boolean triKarmaFiring
        unit compassionSource
        real manaClock // секунды до следующей маны Shrine
        real pulseClock // секунды до следующего Dendro-импульса храма (NahidaT_PulsePeriod)
        integer clock // тики до обслуживания

        private method Unlink takes NahidaWMark mark, NahidaWMark previous returns nothing
            local NahidaWMark other = firstMark
            loop
                exitwhen other == mark
                call DestroyLightning(LoadLightningHandle(NahidaWBeams, other, mark))
                call RemoveSavedHandle(NahidaWBeams, other, mark)
                set other = other.next
            endloop
            set other = mark.next
            loop
                exitwhen other == 0
                call DestroyLightning(LoadLightningHandle(NahidaWBeams, mark, other))
                set other = other.next
            endloop
            call FlushChildHashtable(NahidaWBeams, mark)
            if previous == 0 then
                set firstMark = mark.next
            else
                set previous.next = mark.next
            endif
            call RemoveSavedInteger(NahidaTable, GetHandleId(c), -GetHandleId(mark.target))
            call DestroyEffect(mark.fx)
            set mark.fx = null
            set mark.target = null
            call mark.destroy()
        endmethod

        method ClearLink takes unit u returns nothing
            local NahidaWMark mark = LoadInteger(NahidaTable, GetHandleId(c), -GetHandleId(u))
            local NahidaWMark previous = 0
            local NahidaWMark current = firstMark
            if mark == 0 then
                return
            endif
            loop
                exitwhen current == 0 or current == mark
                set previous = current
                set current = current.next
            endloop
            if current != 0 then
                call Unlink(mark, previous)
            endif
        endmethod

        // Повторная метка продлевает связь без повторного Birth и без дублирования молний.
        method Link takes unit u, real duration returns nothing
            local integer caster = GetHandleId(c)
            local integer target = -GetHandleId(u)
            local NahidaWMark mark = LoadInteger(NahidaTable, caster, target)
            local real now = NahidaNow()
            if mark == 0 then
                set mark = NahidaWMark.create()
                set mark.target = u
                set mark.fx = AddSpecialEffectTarget("war3mapImported\\wos_NahidaW_Target.mdx", u, "chest") // 17.11: метка на груди цели
                call mark.Move()
                call BlzPlaySpecialEffect(mark.fx, ANIM_TYPE_BIRTH)
                set mark.birthEnd = now + NAHIDA_W_BIRTH
                set mark.next = firstMark
                set firstMark = mark
                call SaveInteger(NahidaTable, caster, target, mark)
            endif
            set mark.expires = now + duration
        endmethod

        private method UpdateLinks takes nothing returns nothing
            local NahidaWMark mark = firstMark
            local NahidaWMark previous = 0
            local NahidaWMark other
            local lightning beam
            local real now = NahidaNow()
            loop
                exitwhen mark == 0
                set other = mark.next
                if not NahidaAlive(mark.target) or not IsUnitEnemy(mark.target, GetOwningPlayer(c)) or mark.expires <= now then
                    call Unlink(mark, previous)
                else
                    call mark.Move()
                    if mark.birthEnd > 0.0 and mark.birthEnd <= now then
                        call BlzPlaySpecialEffect(mark.fx, ANIM_TYPE_STAND)
                        set mark.birthEnd = 0.0
                    endif
                    set previous = mark
                endif
                set mark = other
            endloop
            set mark = firstMark
            loop
                exitwhen mark == 0
                set other = mark.next
                loop
                    exitwhen other == 0
                    set beam = LoadLightningHandle(NahidaWBeams, mark, other)
                    if beam == null then
                        set beam = AddLightningEx("NHW1", true, mark.x, mark.y, mark.z, other.x, other.y, other.z)
                        call SaveLightningHandle(NahidaWBeams, mark, other, beam)
                    else
                        call MoveLightningEx(beam, true, mark.x, mark.y, mark.z, other.x, other.y, other.z)
                    endif
                    set other = other.next
                endloop
                set mark = mark.next
            endloop
            set beam = null
        endmethod

        method EndAkasha takes nothing returns nothing
            local integer h
            if eAlly != null then
                set h = GetHandleId(eAlly)
                if LoadInteger(NahidaTable, h, NAHIDA_KEY_AKASHA_HERO) == this then
                    call RemoveSavedInteger(NahidaTable, h, NAHIDA_KEY_AKASHA_HERO)
                    call RemoveSavedReal(NahidaTable, h, NAHIDA_KEY_AKASHA_END)
                    call UnitRemoveAbility(eAlly, NahidaE_Buff_ID)
                endif
                call UnitRemoveAbility(eAlly, NahidaE_ChargeBuff_ID)
                call UnitRemoveAbility(c, NahidaE_Buff_ID)
                call DestroyEffect(eCasterAura)
                call DestroyEffect(eAllyAura)
                call DestroyEffect(eCasterOverhead)
                call DestroyEffect(eAllyOverhead)
                set eCasterAura = null
                set eAllyAura = null
                set eCasterOverhead = null
                set eAllyOverhead = null
                set eAlly = null
            endif
        endmethod

        method UpdateAkasha takes real now returns nothing
            local boolean casterHasBuff
            local boolean allyHasBuff
            if not NahidaAkashaHasPartners(this, now) then
                call EndAkasha()
                return
            endif
            if now >= eChargeNext then
                set eChargeNext = now + NahidaE_ChargeInterval
                call BuffUnit01(eAlly, eAlly, NAHIDA_E_CHARGE_SPELL, "innerfire", 1)
            endif
            set casterHasBuff = GetUnitAbilityLevel(c, NahidaE_Buff_ID) > 0
            set allyHasBuff = GetUnitAbilityLevel(eAlly, NahidaE_Buff_ID) > 0
            if casterHasBuff and allyHasBuff then
                set eBuffGraceUntil = 0.0
                return
            endif
            if now >= eBuffGraceUntil then
                call EndAkasha()
            endif
        endmethod

        // Снять +стат Shrine (бафф сбили или юнит ушёл).
        method ShrineStatOff takes unit u returns nothing
            local integer h = GetHandleId(u)
            local integer stat = LoadInteger(NahidaTable, h, KEY_SHRINE_STAT)
            if stat != 0 then
                call NahidaAddMainStat(u, -stat)
            endif
            call RemoveSavedInteger(NahidaTable, h, KEY_SHRINE_STAT)
            call DestroyEffect(LoadEffectHandle(NahidaTable, h, KEY_SHRINE_FX))
            call RemoveSavedHandle(NahidaTable, h, KEY_SHRINE_FX)
        endmethod

        // Юнит вышел из храма: бафф B086 и бонусы снять.
        method ShrineOff takes unit u returns nothing
            call ShrineStatOff(u)
            call RemoveSavedReal(NahidaTable, GetHandleId(u), KEY_SHRINE_RETRY)
            call UnitRemoveAbility(u, NahidaT_Buff_ID)
            call GroupRemoveUnit(buffed, u)
        endmethod

        method EndShrine takes nothing returns nothing
            local unit u
            set shrine = false
            loop
                set u = FirstOfGroup(buffed)
                exitwhen u == null
                call ShrineOff(u)
            endloop
            if shrineFx != null then
                call DestroyEffect(shrineFx)
                set shrineFx = null
            endif
            if shrineFx2 != null then
                call DestroyEffect(shrineFx2)
                set shrineFx2 = null
            endif
        endmethod

        // 30.11: импульс храма — Dendro всем врагам внутри, затем элементы предметов Нахиды,
        // которые накладываются от 200 урона (Ryujin Jakka = Pyro, Nejibana = Hydro, Gonryomaru = Electro,
        // базовые и Evolved) — без урона и без КД предметов. Реакции с Dendro идут как обычно (x1.75 в храме).
        method ShrinePulse takes nothing returns nothing
            local group tmp
            local unit u
            local boolean pyro
            local boolean hydro
            local boolean electro
            if not shrine or not NahidaAlive(c) then
                return
            endif
            // + слаймы: Piro Slime I03E, Hydro Slime I03F, Electro Slime I02T
            set pyro = HasCachedItem(c, 'I01Q') > 0 or HasCachedItem(c, RyujinJakkaEvolved_ID) > 0 or HasCachedItem(c, 'I03E') > 0
            set hydro = HasCachedItem(c, 'I01X') > 0 or HasCachedItem(c, NejibanaEvolved_ID) > 0 or HasCachedItem(c, 'I03F') > 0
            set electro = HasCachedItem(c, 'I01Y') > 0 or HasCachedItem(c, GonryomaruEvolved_ID) > 0 or HasCachedItem(c, 'I02T') > 0
            set tmp = CreateGroup()
            call GroupEnumUnitsInRange(tmp, shrineX, shrineY, NahidaT_Aoe, NoDecor_Cond) // 1350
            loop
                set u = FirstOfGroup(tmp)
                exitwhen u == null
                call GroupRemoveUnit(tmp, u)
                if SpellBool(u) and IsUnitEnemy(u, GetOwningPlayer(c)) and NahidaInShrine(this, u) then
                    call DamageSource(NahidaT_ID)
                    call ErzaApplyElement(c, u, 12, false) // Dendro
                    // 08.12: авто-наложение элементов предметов (Pyro/Hydro/Electro) храмом отключено.
                    //if pyro and NahidaAlive(u) then
                    //    call DamageSource(NahidaT_ID)
                    //    call ErzaApplyElement(c, u, 1, false)
                    //endif
                    //if hydro and NahidaAlive(u) then
                    //    call DamageSource(NahidaT_ID)
                    //    call ErzaApplyElement(c, u, 2, false)
                    //endif
                    //if electro and NahidaAlive(u) then
                    //    call DamageSource(NahidaT_ID)
                    //    call ErzaApplyElement(c, u, 3, false)
                    //endif
                endif
            endloop
            call DestroyGroup(tmp)
            set tmp = null
        endmethod

        // Shrine: бафф B086 на всех юнитах внутри (сбили — вешаем снова), бонусы только под баффом:
        // союзникам мана раз в секунду, союзным героям +стат. Вышедшим/умершим — всё снять.
        method ShrineStep takes real dt returns nothing
            local unit u
            local group tmp
            local integer h
            local real now = NahidaNow()
            local boolean ally
            if not shrine then
                return
            endif
            if now >= shrineEnd or not NahidaAlive(c) then
                call EndShrine()
                return
            endif
            set tmp = CreateGroup()
            call GroupAddGroup(buffed, tmp)
            loop
                set u = FirstOfGroup(tmp)
                exitwhen u == null
                call GroupRemoveUnit(tmp, u)
                if not NahidaAlive(u) or not NahidaInShrine(this, u) then
                    call ShrineOff(u)
                endif
            endloop
            set manaClock = manaClock - dt
            call GroupEnumUnitsInRange(tmp, shrineX, shrineY, NahidaT_Aoe, null) // 900
            loop
                set u = FirstOfGroup(tmp)
                exitwhen u == null
                call GroupRemoveUnit(tmp, u)
                if NahidaAlive(u) and GetUnitAbilityLevel(u, 'Aloc') == 0 and NahidaInShrine(this, u) then
                    set h = GetHandleId(u)
                    call GroupAddUnit(buffed, u)
                    if GetUnitAbilityLevel(u, NahidaT_Buff_ID) == 0 and now >= LoadReal(NahidaTable, h, KEY_SHRINE_RETRY) then
                        call BuffUnit01(u, u, NAHIDA_T_BUFF_SPELL, "innerfire", 1) // свой даммик владельца — и врагам тоже
                        call SaveReal(NahidaTable, h, KEY_SHRINE_RETRY, now + NahidaT_BuffRetry) // 1
                    endif
                    set ally = IsUnitAlly(u, GetOwningPlayer(c))
                    if GetUnitAbilityLevel(u, NahidaT_Buff_ID) > 0 then
                        if ally and IsUnitType(u, UNIT_TYPE_HERO) and not IsUnitIllusion(u) and not HaveSavedInteger(NahidaTable, h, KEY_SHRINE_STAT) then
                            call NahidaAddMainStat(u, NahidaT_MainStat) // +40
                            call SaveInteger(NahidaTable, h, KEY_SHRINE_STAT, NahidaT_MainStat)
                            call SaveEffectHandle(NahidaTable, h, KEY_SHRINE_FX, AddSpecialEffectTarget("war3mapImported\\wos_Nahida_RotAura.mdx", u, "origin"))
                        endif
                        if ally and manaClock <= 0.0 and GetUnitState(u, UNIT_STATE_MAX_MANA) > 0.0 then
                            call SetMpCurrent(u, GetUnitState(u, UNIT_STATE_MAX_MANA)*NahidaT_ManaPct/100.0) // 2%
                        endif
                    elseif HaveSavedInteger(NahidaTable, h, KEY_SHRINE_STAT) then
                        call ShrineStatOff(u) // бафф сбит — бонус пропадает до повторного баффа
                    endif
                endif
            endloop
            if manaClock <= 0.0 then
                set manaClock = 1.0
            endif
            call DestroyGroup(tmp)
            set tmp = null
            set pulseClock = pulseClock - dt
            if pulseClock <= 0.0 then
                set pulseClock = pulseClock + NahidaT_PulsePeriod // 1
                call ShrinePulse()
            endif
        endmethod

        // 01.12: R may hold several targets (Lv. 35 in her Shrine: every enemy in NahidaR_ShrineAoe).
        // Each target keeps its own ground mark in NahidaTable (KEY_SAMSARA_FX).
        method ClearSamsaraUnit takes unit u returns nothing
            local integer targetId = GetHandleId(u)
            if LoadInteger(NahidaTable, targetId, KEY_SAMSARA_OWNER) == this then
                call RemoveSavedInteger(NahidaTable, targetId, KEY_SAMSARA_OWNER)
                call RemoveSavedReal(NahidaTable, targetId, KEY_SAMSARA_END)
                call RemoveSavedReal(NahidaTable, targetId, KEY_SAMSARA_CUT)
                call UnitRemoveAbility(u, NahidaR_Debuff_ID)
            endif
            if IsUnitInGroup(u, rTargets) then
                call DestroyEffect(LoadEffectHandle(NahidaTable, targetId, KEY_SAMSARA_FX))
                call RemoveSavedHandle(NahidaTable, targetId, KEY_SAMSARA_FX)
                call GroupRemoveUnit(rTargets, u)
            endif
        endmethod

        method ClearSamsara takes nothing returns nothing
            local unit u
            loop
                set u = FirstOfGroup(rTargets)
                exitwhen u == null
                call ClearSamsaraUnit(u)
            endloop
        endmethod

        private method UpdateSamsara takes real now returns nothing
            local unit u
            local integer targetId
            if FirstOfGroup(rTargets) == null then
                return
            endif
            call GroupClear(NahidaR_Scan)
            call GroupAddGroup(rTargets, NahidaR_Scan)
            loop
                set u = FirstOfGroup(NahidaR_Scan)
                exitwhen u == null
                call GroupRemoveUnit(NahidaR_Scan, u)
                set targetId = GetHandleId(u)
                if LoadInteger(NahidaTable, targetId, KEY_SAMSARA_OWNER) != this or LoadReal(NahidaTable, targetId, KEY_SAMSARA_END) <= now or not NahidaAlive(u) or GetUnitAbilityLevel(u, NahidaR_Debuff_ID) == 0 then
                    call ClearSamsaraUnit(u)
                endif
            endloop
        endmethod

        private method UpdatePreservedConsciousness takes real now, real dt returns nothing
            local integer targetId
            local real maxHp
            local real missingToThreshold
            if gAlly == null then
                return
            endif
            set targetId = GetHandleId(gAlly)
            if LoadInteger(NahidaTable, targetId, KEY_G_OWNER) != this then
                set gAlly = null
            elseif LoadReal(NahidaTable, targetId, KEY_G_END) <= now or not NahidaAlive(gAlly) then
                call NahidaG_End(gAlly)
                set gAlly = null
            else
                set maxHp = GetUnitState(gAlly, UNIT_STATE_MAX_LIFE)
                set missingToThreshold = maxHp*NahidaG_RegenThreshold/100.0 - GetWidgetLife(gAlly)
                if missingToThreshold > 0.0 then
                    call SetHpCurrent2Quiet(c, gAlly, RMinBJ(missingToThreshold, maxHp*NahidaG_RegenPerSecond*dt/100.0))
                endif
            endif
        endmethod

        // Обслуживание Akasha, Samsara/G и Shrine.
        method Step takes real dt returns nothing
            local real now = NahidaNow()
            call UpdatePreservedConsciousness(now, dt)
            call UpdateSamsara(now)
            call ShrineStep(dt)
            // 30.11: E — реген HP обоим участникам связи.
            if eAlly != null and eRegen > 0.0 then
                if NahidaAlive(c) then
                    call SetHpCurrent2Quiet(c, c, eRegen*dt)
                endif
                if eAlly != c and NahidaAlive(eAlly) then
                    call SetHpCurrent2Quiet(c, eAlly, eRegen*dt)
                endif
            endif
        endmethod

        static method NahidaHero_Loop takes nothing returns nothing
            local thistype this
            local integer i = 0
            loop
                exitwhen i > MUI_NahidaHero
                set this = m_NahidaHero[i]
                if firstMark != 0 then
                    call UpdateLinks()
                endif
                if eAlly != null then
                    call UpdateAkasha(NahidaNow())
                endif
                set clock = clock - 1
                if clock <= 0 then
                    set clock = 3
                    call Step(0.09)
                endif
                set i = i + 1
            endloop
        endmethod

        static method NahidaHero_Register takes unit u returns thistype
            local thistype this = NahidaHeroOf(u)
            if this != 0 then
                return this
            endif
            set this = thistype.create()
            set MUI_NahidaHero = MUI_NahidaHero + 1
            set m_NahidaHero[MUI_NahidaHero] = this
            set c = u
            set firstMark = 0
            set buffed = CreateGroup()
            set eAlly = null
            set gAlly = null
            set rTargets = CreateGroup()
            set shrine = false
            set clock = 3
            set manaClock = 0.0
            set triKarmaPending = false
            set triKarmaFiring = false
            set compassionSource = null
            call SaveInteger(NahidaTable, GetHandleId(u), NAHIDA_KEY_HERO, this)
            call BlzTriggerRegisterPlayerKeyEvent(NahidaKeyTrigger, GetOwningPlayer(u), OSKEY_S, 0, true)
            call BlzTriggerRegisterPlayerKeyEvent(NahidaKeyTrigger, GetOwningPlayer(u), OSKEY_W, 0, true)
            if MUI_NahidaHero == 0 then
                call NahidaTick_On(2)
            endif
            return this
        endmethod
    endstruct

    private function Nahida_ClearDebuffs takes unit target returns nothing
        local integer i = 0
        local NahidaHero owner = LoadInteger(NahidaTable, GetHandleId(target), KEY_SAMSARA_OWNER)
        if owner != 0 then
            call owner.ClearSamsara()
        else
            call UnitRemoveAbility(target, NahidaR_Debuff_ID)
        endif
        loop
            exitwhen i > NahidaHero.MUI_NahidaHero
            set owner = NahidaHero.m_NahidaHero[i]
            call owner.ClearLink(target)
            set i = i + 1
        endloop
    endfunction

    // ==================== TRI-KARMA: срабатывание и репликация ====================
    private function NahidaTriKarma_Fire takes NahidaHero h returns nothing
        local unit u
        local real dmg
        local group tmp
        local boolean hit = false
        if not NahidaAlive(h.c) then
            return
        endif
        set dmg = GetHeroInt(h.c, true)*(NahidaW_TriggerIntBase + NahidaW_TriggerIntStep*(NahidaLevel(h.c, NahidaW_ID) - 1))
        set tmp = CreateGroup()
        call NahidaCollectLinked(h, tmp)
        set h.triKarmaFiring = true
        loop
            set u = FirstOfGroup(tmp)
            exitwhen u == null
            call GroupRemoveUnit(tmp, u)
            if SpellBool(u) then
                set hit = true
                call DamageSource(NahidaW_ID)
                call dmgmag(h.c, u, dmg)
                call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_NahidaW_TriKarma_Hit.mdx", u, "chest"))
                if NahidaAlive(u) then
                    call DamageSource(NahidaW_ID)
                    call ErzaApplyElement(h.c, u, 12, false)
                endif
            endif
        endloop
        set h.triKarmaFiring = false
        if hit then
            call NahidaW_CatchSound()
        endif
        call DestroyGroup(tmp)
        set tmp = null
    endfunction

    private function NahidaTriKarma_Flush takes nothing returns nothing
        local integer i = 0
        local NahidaHero h
        loop
            exitwhen i > NahidaHero.MUI_NahidaHero
            set h = NahidaHero.m_NahidaHero[i]
            if h.triKarmaPending then
                call NahidaTriKarma_Fire(h)
                set h.triKarmaPending = false
            endif
            set i = i + 1
        endloop
    endfunction

    // ==================== F: Compassion Illuminated ====================
    // mult: x NahidaF_Lv35Mult с 35 ур. Нахиды.
    private function NahidaF_Restore takes unit nahida, unit u, real mult returns nothing
        local real hp = GetWidgetLife(u)
        local real maxHp = GetUnitState(u, UNIT_STATE_MAX_LIFE)
        local real heal = maxHp * NahidaF_HpPct * mult / 100.0
        if SukunaFinger_Active(u) then
            if not GearPrisonBlocksHealing(u) then
                call SukunaFinger_HealDamage(u, RMinBJ(heal, maxHp - hp))
            endif
        else
            call SetHpCurrent(u, heal)
            call CreditHealSource(nahida, (GetWidgetLife(u) - hp) * (1.00 - GetHealCut(u)), HEAL_SOURCE_NAHIDA_F)
        endif
        call SetMpCurrent(u, GetUnitState(u, UNIT_STATE_MAX_MANA)*NahidaF_ManaPct*mult/100.0)
        call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_Nahida_GreenAura.mdx", u, "origin"))
    endfunction

    // Восстанавливают герой-источник и Нахида; с NahidaF_AllyLevel (25) ур. Нахиды — ещё все союзные герои в ауре.
    private function NahidaF_Proc takes NahidaHero h, unit source returns nothing
        local group tmp
        local unit u
        local real mult = 1.0
        if GetHeroLevel(h.c) >= NahidaF_Lv35Level then // 35
            set mult = NahidaF_Lv35Mult
        endif
        if NahidaAlive(source) then
            call NahidaF_Restore(h.c, source, mult)
        endif
        if source != h.c then
            call NahidaF_Restore(h.c, h.c, mult)
        endif
        if GetHeroLevel(h.c) < NahidaF_AllyLevel then // 25
            return
        endif
        set tmp = CreateGroup()
        call GroupEnumUnitsInRange(tmp, GetUnitX(h.c), GetUnitY(h.c), NahidaF_Range, null) // 1500
        loop
            set u = FirstOfGroup(tmp)
            exitwhen u == null
            call GroupRemoveUnit(tmp, u)
            if u != source and u != h.c and NahidaAlive(u) and IsUnitType(u, UNIT_TYPE_HERO) and not IsUnitIllusion(u) and IsUnitAlly(u, GetOwningPlayer(h.c)) then
                call NahidaF_Restore(h.c, u, mult)
            endif
        endloop
        call DestroyGroup(tmp)
        set tmp = null
    endfunction

    // A blocked heal can deal damage through Sukuna's Finger. Resolve Compassion
    // on the hero clock, after the elemental and damage callbacks have returned.
    private function NahidaF_Flush takes nothing returns nothing
        local integer i = 0
        local NahidaHero h
        loop
            exitwhen i > NahidaHero.MUI_NahidaHero
            set h = NahidaHero.m_NahidaHero[i]
            if h.compassionSource != null then
                if NahidaAlive(h.c) and GetUnitAbilityLevel(h.c, NahidaF_ID) > 0 then
                    call BlzStartUnitAbilityCooldown(h.c, NahidaF_ID, NahidaF_Cd)
                    call NahidaF_Proc(h, h.compassionSource)
                endif
                set h.compassionSource = null
            endif
            set i = i + 1
        endloop
    endfunction

    // Наложить Dendro (ErzaPassive 12) от c на врага u с атрибуцией урона spellId.
    private function NahidaDendro takes unit c, unit u, integer spellId returns nothing
        call DamageSource(spellId)
        call ErzaPassive(c, u, 12) // Dendro
    endfunction

    // ==================== Q: Akara ====================
    // КАК РАБОТАЕТ Q:
    //   NahidaQ.NahidaQ_Start  разворот к точке, лозы (wos_Nahida_Vines) в точке, звук.
    //   NahidaQ.NahidaQ_Loop   r == NahidaQ_DamageAt (0.42): урон + Dendro всем врагам в NahidaQ_Aoe,
    //                          с NahidaQ_RootLevel уровня героя — корни NahidaQ_RootTime; r == 2.4 — лозы убраны.
    private struct NahidaQ
        private static integer array m_NahidaQ
        private static integer MUI_NahidaQ = -1
        unit c
        real x
        real y
        real r
        real dmg
        integer lvl
        effect e

        static method NahidaQ_Loop takes nothing returns nothing
            local thistype this
            local integer i = 0
            local unit u
            local group tmp = CreateGroup()
            loop
                exitwhen i > MUI_NahidaQ
                set this = m_NahidaQ[i]
                set r = RoundReal(r + 0.03, 2)
                if r == NahidaQ_DamageAt and NahidaAlive(c) then
                    call GroupEnumUnitsInRange(tmp, x, y, NahidaQ_Aoe, NoDecor_Cond) // 300
                    loop
                        set u = FirstOfGroup(tmp)
                        exitwhen u == null
                        call GroupRemoveUnit(tmp, u)
                        if SpellBool(u) and IsUnitEnemy(u, GetOwningPlayer(c)) then
                            call DamageSource(NahidaQ_ID)
                            call dmgmag(c, u, dmg)
                            if NahidaAlive(u) then
                                call DamageSource(NahidaQ_ID)
                                call ErzaPassive(c, u, 12) // Dendro
                                if GetHeroLevel(c) >= NahidaQ_RootLevel then
                                    call RootUnit(c, u, NahidaQ_RootTime)
                                endif
                            endif
                        endif
                    endloop
                    call DecorRemove(c, x, y, NahidaQ_Aoe, NahidaQ_Decor) // 500, 20
                    call VisionTimed(GetOwningPlayer(c), x, y, NahidaQ_Aoe + Nahida_VisionExtra, 2.0) // 500 + 400
                endif
                if r >= NahidaQ_DamageAt then
            call StopSpellUnit2(c)
                    call BlzSetSpecialEffectTimeScale(e, 1.5)
                    set e = null
                    set c = null
                    set m_NahidaQ[i] = m_NahidaQ[MUI_NahidaQ]
                    set MUI_NahidaQ = MUI_NahidaQ - 1
                    set i = i - 1
                    if MUI_NahidaQ == -1 then
                        call NahidaTick_Off(0)
                    endif
                    call this.destroy()
                endif
                set i = i + 1
            endloop
            call DestroyGroup(tmp)
            set tmp = null
            set u = null
        endmethod

        static method NahidaQ_Start takes unit NewC, real NewX, real NewY returns nothing
            local thistype this = thistype.create()
            local integer rand = 0
            set MUI_NahidaQ = MUI_NahidaQ + 1
            set m_NahidaQ[MUI_NahidaQ] = this
            set c = NewC
            set x = NewX
            set y = NewY
            set r = 0.0
            set lvl = NahidaLevel(c, NahidaQ_ID)
            set dmg = NahidaQ_DamageFlat + GetHeroInt(c, true)*(NahidaQ_DamageIntBase + NahidaQ_DamageIntStep*(lvl - 1)) // 150 + Int x (1..5)
            call SetUnitFacing(c, GAngle2(c, x, y)*bj_RADTODEG)
            // Вижн на весь путь Нахида -> точка + AoE + 400 (круг по середине пути).
            call VisionTimed(GetOwningPlayer(c), (GetUnitX(c) + x)*0.5, (GetUnitY(c) + y)*0.5, SquareRoot((x - GetUnitX(c))*(x - GetUnitX(c)) + (y - GetUnitY(c))*(y - GetUnitY(c)))*0.5 + NahidaQ_Aoe + Nahida_VisionExtra, 2.0)
            call SetUnitAnimationByIndex(c, 5) // Spell 1
            set e = EffectSpawn("war3mapImported\\wos_Nahida_GreenBox.mdx", x, y, GetRandomReal(0.0, 359.0), 0.9 * 0.27 / NahidaQ_DamageAt, NahidaQ_Aoe/250.0, 0.0)
            call DestroyEffect(e)
            call MakeSound("war3mapImported\\Hero_Nahida_Q_Eff")
            set rand = GetRandomInt(1,3)
            if rand == 1 then 
            call MakeSound("war3mapImported\\Hero_Nahida_Q1")
            elseif rand == 2 then 
            call MakeSound("war3mapImported\\Hero_Nahida_Q2")
            elseif rand == 3 then 
            call MakeSound("war3mapImported\\Hero_Nahida_Q3")
            endif
            call StartSpellUnit2(c)
            call SetUnitTimeScale(c, 0.27 / NahidaQ_DamageAt)
            set rand = GetRandomInt(1,4)
            if rand == 1 then 
            call SetUnitAnimationByIndex(c,4)
            elseif rand == 2 then 
            call SetUnitAnimationByIndex(c,1)
            elseif rand == 3 then 
            call SetUnitAnimationByIndex(c,2)
            elseif rand == 4 then 
            call SetUnitAnimationByIndex(c,3)
            endif
            
            if MUI_NahidaQ == 0 then
                call NahidaTick_On(0)
            endif
        endmethod
    endstruct

    // ==================== W: Tri-Karma ====================
    // КАК РАБОТАЕТ W:
    //   NahidaW.NahidaW_Start  Нахида встаёт (StartSpellUnit2), впереди указатель и прицел wos_NahidaW_Cast.
    //   NahidaW.NahidaW_Loop   указатель крутится за мышью (плавно: NahidaW_TurnEase/TurnAccel, потолок NahidaW_TurnRate 7.5 град/тик); каждые 0.09 с новые враги
    //                          на линии (1200–1600, ширина растёт с длиной) получают метку (связь) и урон сразу.
    //                          Конец: NahidaW_Duration (3 с), W ещё раз / S (stop = true), смерть или контроль.
    //                          КД W (рассчитан CastCheck) стартует в конце: NahidaW_SetDeferredCooldown.
    private struct NahidaW
        static thistype array m_NahidaW
        static integer MUI_NahidaW = -1
        unit c
        real a // направление линии, радианы
        real av // угловая скорость, радиан за тик (плавный поворот)
        real length
        real fullLength
        real halfWidth
        real r
        real hit // до следующей проверки линии
        real dmg
        real link // длительность связи
        real cooldown // отложенный КД
        boolean stop
        group g // уже помеченные этим кастом
        effect e // указатель
        effect e2 // вспышка в руке
        effect aim

        private method MoveEffects takes nothing returns nothing
            local real x = GetUnitX(c) + NAHIDA_W_AIM_DISTANCE*Cos(a)
            local real y = GetUnitY(c) + NAHIDA_W_AIM_DISTANCE*Sin(a)
            call BlzSetSpecialEffectPosition(e, GetUnitX(c), GetUnitY(c), BlzGetUnitZ(c))
            call BlzSetSpecialEffectOrientation(e, a, -bj_PI*0.5, 0.0)
            call BlzSetSpecialEffectPosition(aim, x, y, BlzGetUnitZ(c) + NAHIDA_W_AIM_HEIGHT)
            call BlzSetSpecialEffectOrientation(aim, a, -bj_PI*0.5, 0.0)
        endmethod

        static method Find takes unit u returns thistype
            local integer i = 0
            loop
                exitwhen i > MUI_NahidaW
                if m_NahidaW[i].c == u then
                    return m_NahidaW[i]
                endif
                set i = i + 1
            endloop
            return 0
        endmethod

        method HitLine takes nothing returns nothing
            local unit u
            local real cx = GetUnitX(c)
            local real cy = GetUnitY(c)
            local real midX = cx + length*0.5*Cos(a)
            local real midY = cy + length*0.5*Sin(a)
            local real along
            local real side
            local NahidaHero h = NahidaHeroOf(c)
            local group tmp = CreateGroup()
            call GroupEnumUnitsInRange(tmp, midX, midY, length*0.5 + halfWidth, NoDecor_Cond)
            loop
                set u = FirstOfGroup(tmp)
                exitwhen u == null
                call GroupRemoveUnit(tmp, u)
                if not IsUnitInGroup(u, g) and SpellBool(u) and IsUnitEnemy(u, GetOwningPlayer(c)) then
                    set along = (GetUnitX(u) - cx)*Cos(a) + (GetUnitY(u) - cy)*Sin(a)
                    set side = RAbsBJ(-(GetUnitX(u) - cx)*Sin(a) + (GetUnitY(u) - cy)*Cos(a))
                    if along >= 0.0 and along <= length and side <= halfWidth + BlzGetUnitCollisionSize(u) then
                        call GroupAddUnit(g, u)
                        call DamageSource(NahidaW_ID)
                        call ErzaPassive(c, u, 12) // 17.11: пометка W вешает Dendro (до связи: сама пометка Tri-Karma не прокает)
                        call h.Link(u, link)
                        call NahidaW_CatchSound()
                        call DamageSource(NahidaW_ID)
                        call dmgmag(c, u, dmg)
                        call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_NahidaW_TriKarma_Hit.mdx", u, "chest"))
                    endif
                endif
            endloop
            call DestroyGroup(tmp)
            set tmp = null
        endmethod

        // Каст W, пока Нахида внутри своего Shrine of Maya (T): сразу помечает всех врагов в храме,
        // как попадание линией (связь, урон пометки, эффект). Линия дальше работает как обычно.
        method ScanShrine takes nothing returns nothing
            local unit u
            local NahidaHero h = NahidaHeroOf(c)
            local group tmp
            if h == 0 or not NahidaInShrine(h, c) then
                return
            endif
            set tmp = CreateGroup()
            call GroupEnumUnitsInRange(tmp, h.shrineX, h.shrineY, NahidaT_Aoe, NoDecor_Cond)
            loop
                set u = FirstOfGroup(tmp)
                exitwhen u == null
                call GroupRemoveUnit(tmp, u)
                if not IsUnitInGroup(u, g) and SpellBool(u) and IsUnitEnemy(u, GetOwningPlayer(c)) and NahidaInShrine(h, u) then
                    call GroupAddUnit(g, u)
                    call DamageSource(NahidaW_ID)
                    call ErzaPassive(c, u, 12) // 17.11: пометка W вешает Dendro
                    call h.Link(u, link)
                    call DamageSource(NahidaW_ID)
                    call dmgmag(c, u, dmg)
                    call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_NahidaW_TriKarma_Hit.mdx", u, "chest"))
                endif
            endloop
            if FirstOfGroup(g) != null then
                call NahidaW_CatchSound()
            endif
            call DestroyGroup(tmp)
            set tmp = null
        endmethod

        static method NahidaW_Loop takes nothing returns nothing
            local thistype this
            local integer i = 0
            local real targetA
            local real diff
            local real step = NahidaW_TurnRate*bj_DEGTORAD
            local player owner
            loop
                exitwhen i > MUI_NahidaW
                set this = m_NahidaW[i]
                if not stop and r < NahidaW_Duration and SpellBoolCaster(c) and NahidaAlive(c) then
                    set r = RoundReal(r + 0.03, 2)
                    if r == 0.06 then
                        call BlzEndUnitAbilityCooldown(c, NahidaW_ID) // КД — в конце
                    endif
                    call DebugUnit2(c)
                    if r <= NAHIDA_W_EXTEND then
                        set length = fullLength * (r / NAHIDA_W_EXTEND)
                        if r == NAHIDA_W_EXTEND then
                            call SetUnitAnimationByIndex(c, 13)
                            call BlzSetSpecialEffectTimeScale(e, 1.0)
                            call BlzPlaySpecialEffect(e, ANIM_TYPE_STAND)
                            call BlzSetSpecialEffectTimeScale(aim, 1.0)
                            call BlzPlaySpecialEffect(aim, ANIM_TYPE_STAND)
                            set hit = 0.0
                        endif
                    else
                        set owner = GetOwningPlayer(c)
                        set targetA = GAngle2(c, GetMouseX(owner), GetMouseY(owner))
                        set diff = targetA - a
                        if diff > bj_PI then
                            set diff = diff - 2.0*bj_PI
                        elseif diff < -bj_PI then
                            set diff = diff + 2.0*bj_PI
                        endif
                        // Плавно: желаемая скорость — доля оставшегося угла (не больше step), скорость догоняет её с ускорением.
                        set diff = diff*NahidaW_TurnEase
                        if diff > step then
                            set diff = step
                        elseif diff < -step then
                            set diff = -step
                        endif
                        set av = av + (diff - av)*NahidaW_TurnAccel // 0.45
                        set a = a + av
                        set a = ModuloReal(a + bj_PI, 2.0*bj_PI) - bj_PI
                        call BlzSetUnitFacingEx(c, a*bj_RADTODEG)
                    endif
                    call MoveEffects()
                    call WUI_HeroProgress(c, NahidaW_ID, "Tri-Karma", NahidaW_Duration - r, NahidaW_Duration, true)
                    set hit = hit - 0.03
                    if hit <= 0.0 then
                        set hit = 0.09
                        call HitLine()
                    endif
                else
                    // КОНЕЦ: указатель гаснет, герой свободен, КД W.
                    call WUI_HeroProgress(c, NahidaW_ID, "Tri-Karma", 0.0, 0.0, true)
                    call DestroyEffect(e)
                    call DestroyEffect(aim) // Death в модели плавно гасит прицел.
                    if stop or r < NahidaW_Duration+0.3 then
                        call MakeSound("war3mapImported\\Hero_Nahida_W_End")
                    endif
                    set aim = null
                    call DestroyEffect(e2)
                    call MouseOff(GetOwningPlayer(c))
                    call StopSpellUnit2(c)
                    
            call SetUnitAnimationByIndex(c, 14) // Spell 2
                    if NahidaAlive(c) and cooldown > 0.0 then
                        call BlzStartUnitAbilityCooldown(c, NahidaW_ID, cooldown)
                    endif
                    call DestroyGroup(g)
                    set g = null
                    set e = null
                    set e2 = null
                    set c = null
                    set m_NahidaW[i] = m_NahidaW[MUI_NahidaW]
                    set MUI_NahidaW = MUI_NahidaW - 1
                    set i = i - 1
                    if MUI_NahidaW == -1 then
                        call NahidaTick_Off(1)
                    endif
                    call this.destroy()
                endif
                set i = i + 1
            endloop
            set owner = null
        endmethod

        static method NahidaW_Start takes unit NewC, real NewX, real NewY returns boolean
            local thistype this = Find(NewC)
            local player owner
            local integer lvl
            local integer rand 
            local real scale
            if this != 0 then
                set stop = true
                return false
            endif
            set this = thistype.create()
            set MUI_NahidaW = MUI_NahidaW + 1
            set m_NahidaW[MUI_NahidaW] = this
            set c = NewC
            set lvl = NahidaLevel(c, NahidaW_ID)
            set a = GAngle2(c, NewX, NewY)
            set av = 0.0
            set r = 0.0
            set hit = 0.0
            set stop = false
            set cooldown = BlzGetUnitAbilityCooldown(c, NahidaW_ID, lvl - 1)
            set dmg = NahidaW_MarkDamageFlat + GetHeroInt(c, true)*(NahidaW_MarkDamageIntBase + NahidaW_MarkDamageIntStep*(lvl - 1))
            set fullLength = BlzGetAbilityRealLevelField(BlzGetUnitAbility(c, NahidaW_ID), ABILITY_RLF_CAST_RANGE, lvl - 1)
            if GetHeroLevel(c) >= NahidaW_Lv35Level then
                set fullLength = fullLength + NahidaW_Lv35Range // 01.12: +200; модель/ширина масштабируются ниже
            endif
            set length = 0.0
            set scale = fullLength/NAHIDA_W_MODEL_LENGTH
            set halfWidth = NAHIDA_W_HALF_WIDTH*scale
            set link = NahidaW_LinkBase + NahidaW_LinkStep*(lvl - 1)
            set g = CreateGroup()
            call MakeSound("war3mapImported\\Hero_Nahida_W_Start")
             set rand = GetRandomInt(1,2)
            if rand == 1 then 
            call MakeSound("war3mapImported\\Hero_Nahida_W1")
            elseif rand == 2 then 
            call MakeSound("war3mapImported\\Hero_Nahida_W2")
            endif
            call StartSpellUnit2(c)
            call SetUnitAnimationByIndex(c, 12) // Spell 2
            call SetUnitTimeScale(c, 0.8)
            call BlzSetUnitFacingEx(c, a*bj_RADTODEG)
            set e = EffectSpawn3("war3mapImported\\wos_NahidaW_Line.mdx", GetUnitX(c), GetUnitY(c), a*bj_RADTODEG, 1.0, scale, 0.0, -90)
            set aim = EffectSpawn3("war3mapImported\\wos_NahidaW_Cast.mdx", GetUnitX(c), GetUnitY(c), a*bj_RADTODEG, 1.0, scale, NAHIDA_W_AIM_HEIGHT, -90)
            call MoveEffects()
            call BlzSetSpecialEffectTimeScale(e, NAHIDA_W_BIRTH / NAHIDA_W_EXTEND)
            call BlzPlaySpecialEffect(e, ANIM_TYPE_BIRTH)
            call BlzSetSpecialEffectTimeScale(aim, NAHIDA_W_BIRTH / NAHIDA_W_EXTEND)
            call BlzPlaySpecialEffect(aim, ANIM_TYPE_BIRTH)
            set e2 = AddSpecialEffectTarget("war3mapImported\\wos_Nahida_Particles.mdx", c, "hand right")
            set owner = GetOwningPlayer(c)
            call SetMouseX(owner, NewX)
            call SetMouseY(owner, NewY)
            call MouseOn(owner)
            set owner = null
            call ScanShrine() // внутри T: все враги храма помечены сразу
            // Линия крутится за мышью — вижн кругом на всю длину + 400, пока W крутится (один fog modifier).
            call VisionTimed(GetOwningPlayer(c), GetUnitX(c), GetUnitY(c), fullLength + Nahida_VisionExtra, NahidaW_Duration + 0.5)
            if MUI_NahidaW == 0 then
                call NahidaTick_On(1)
            endif
            return true
        endmethod
    endstruct

    // S или W во время Tri-Karma — досрочный конец.
    private function NahidaW_OnKey takes nothing returns boolean
        local player p = GetTriggerPlayer()
        local integer i = 0
        local NahidaW w
        loop
            exitwhen i > NahidaW.MUI_NahidaW
            set w = NahidaW.m_NahidaW[i]
            if GetOwningPlayer(w.c) == p and w.r >= 0.15 then
                set w.stop = true
            endif
            set i = i + 1
        endloop
        set p = null
        return false
    endfunction

    // TEST: "-fire", "-water", "-light", "-dendro" — элемент на врагов в 800 вокруг Нахиды игрока.
    // ==================== ВХОДЫ (CastCheck.j, DmgSys.j, TEST) ====================
    // Регистрация героя: состояние, хук системы элементов, клавиши S/W.
    // Заполнить пул заранее, чтобы новые mp3 успели загрузиться до первого каста.
    private function NahidaSound_WarmOne takes string cue returns nothing
        local integer i = 0
        loop
            exitwhen i >= 3
            call GearSoundAcquire("war3mapImported\\Hero_Nahida_" + cue + ".mp3")
            set i = i + 1
        endloop
    endfunction

    private function NahidaSound_Warm takes nothing returns nothing
        call NahidaSound_WarmOne("Q_Eff")
        call NahidaSound_WarmOne("W_Start")
        call NahidaSound_WarmOne("W_End")
        call NahidaSound_WarmOne("W_Catch_Eff1")
        call NahidaSound_WarmOne("W_Catch_Eff2")
        call NahidaSound_WarmOne("W_Catch_Eff3")
        call NahidaSound_WarmOne("E_Eff")
        call NahidaSound_WarmOne("R_Eff")
        call NahidaSound_WarmOne("T_Eff")
        call NahidaSound_WarmOne("G_Eff")
        call NahidaSound_WarmOne("G2")
        call GearSoundAcquire("war3mapImported\\NahidaSfx_F.mp3")
        call GearSoundAcquire("war3mapImported\\NahidaSfx_Rescue.mp3")
    endfunction

    function Nahida_Register takes unit hero returns nothing
        if GetUnitTypeId(hero) != Nahida_ID or IsUnitIllusion(hero) then
            return
        endif
        if not NahidaSoundsWarmed then
            set NahidaSoundsWarmed = true
            call NahidaSound_Warm()
        endif
        call NahidaHero.NahidaHero_Register(hero)
    endfunction

    function Nahida_ResetForTest takes unit hero returns nothing
        call Nahida_Register(hero)
        call BlzEndUnitAbilityCooldown(hero, NahidaQ_ID)
        call BlzEndUnitAbilityCooldown(hero, NahidaW_ID)
        call BlzEndUnitAbilityCooldown(hero, NahidaE_ID)
        call BlzEndUnitAbilityCooldown(hero, NahidaR_ID)
        call BlzEndUnitAbilityCooldown(hero, NahidaT_ID)
        call BlzEndUnitAbilityCooldown(hero, NahidaG_ID)
    endfunction

    function NahidaQ_Start takes unit hero, real x, real y returns nothing
        call Nahida_Register(hero)
        call NahidaQ.NahidaQ_Start(hero, x, y)
    endfunction

    // true = новый Tri-Karma (CastCheck считает КД и отдаёт его в NahidaW_SetDeferredCooldown).
    function NahidaW_Start takes unit hero, real x, real y returns boolean
        call Nahida_Register(hero)
        return NahidaW.NahidaW_Start(hero, x, y)
    endfunction

    // SPELL_CAST (CastCheck.RootCancel_OnCast): W во время Tri-Karma — конец, каст отменяется (true).
    function NahidaW_Stop takes unit hero returns boolean
        local NahidaW w = NahidaW.Find(hero)
        if w != 0 then
            set w.stop = true
            return true
        endif
        return false
    endfunction

    function NahidaW_SetDeferredCooldown takes unit hero, real cooldown returns nothing
        local NahidaW w = NahidaW.Find(hero)
        if w != 0 then
            set w.cooldown = cooldown
        endif
    endfunction

    // E: связь с союзным героем или иллюзией; 01.12 — можно и на себя (связь сама с собой:
    // бафф/эффекты один раз, реген и лайфстил не удваиваются).
    function NahidaE_Start takes unit hero, unit ally returns boolean
        local NahidaHero h
        local integer lvl
        local integer a
        local NahidaHero previous
        local real now
        if ally == null then
            set ally = hero
        endif
        if not NahidaAlive(hero) or not NahidaAlive(ally) or (ally != hero and not IsUnitType(ally, UNIT_TYPE_HERO) and not IsUnitIllusion(ally)) or not IsUnitAlly(ally, GetOwningPlayer(hero)) then
            return false
        endif
        call Nahida_Register(hero)
        set h = NahidaHeroOf(hero)
        call h.EndAkasha()
        set lvl = NahidaLevel(hero, NahidaE_ID)
        set a = GetHandleId(ally)
        // У каждого участника только одна связь, включая Нахиду в роли цели.
        set previous = LoadInteger(NahidaTable, GetHandleId(hero), NAHIDA_KEY_AKASHA_HERO)
        if previous != 0 then
            call previous.EndAkasha()
        endif
        set previous = LoadInteger(NahidaTable, a, NAHIDA_KEY_AKASHA_HERO)
        if previous != 0 then
            call previous.EndAkasha()
        endif
        set previous = NahidaHeroOf(ally)
        if previous != 0 then
            call previous.EndAkasha()
        endif
        set now = NahidaNow()
        set h.eAlly = ally
        set h.eBuffGraceUntil = now + 0.12
        set h.eChargeNext = now // первый заряд сразу
            call MakeSound("war3mapImported\\Hero_Nahida_E1")
            call SetAnimIndex(hero,0.03,5)
        set h.eLifesteal = (NahidaE_LifestealBase + NahidaE_LifestealStep*(lvl - 1))/200.0
        set h.eRegen = NahidaE_RegenBase + NahidaE_RegenStep*(lvl - 1) // 5/10/15/20/25 HP/сек
        call SaveInteger(NahidaTable, a, NAHIDA_KEY_AKASHA_HERO, h)
        call SaveReal(NahidaTable, a, NAHIDA_KEY_AKASHA_END, now + NahidaE_DurationBase + NahidaE_DurationStep*(lvl - 1)) // 6..10 с
        call BuffUnit01(hero, hero, NAHIDA_E_BUFF_SPELL, "innerfire", 1)
        set h.eCasterAura = AddSpecialEffectTarget("war3mapImported\\wos_Nahida_LeafAura.mdx", hero, "origin")
        set h.eCasterOverhead = AddSpecialEffectTarget("war3mapImported\\wos_NahidaE_Akasha.mdx", hero, "overhead")
        call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_Nahida_HealSurge.mdx", hero, "origin"))
        if ally != hero then
            call BuffUnit01(ally, ally, NAHIDA_E_BUFF_SPELL, "innerfire", 1)
            set h.eAllyAura = AddSpecialEffectTarget("war3mapImported\\wos_Nahida_LeafAura.mdx", ally, "origin")
            set h.eAllyOverhead = AddSpecialEffectTarget("war3mapImported\\wos_NahidaE_Akasha.mdx", ally, "overhead")
            call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_Nahida_HealSurge.mdx", ally, "origin"))
        endif
        call SetUnitAnimationByIndex(hero, 12) // Spell 4-1
        call MakeSound("war3mapImported\\Hero_Nahida_E_Eff")
        return true
    endfunction

    // R: один враг во сне — его урон меньше на NahidaR_CutBase + NahidaR_CutStep за уровень.
    private function NahidaR_Apply takes unit hero, NahidaHero h, unit target, integer lvl returns nothing
        local integer t = GetHandleId(target)
        local NahidaHero previous
        local real duration = BuffUnit01(hero, target, NAHIDA_R_DEBUFF_SPELL, "curse", 1)
        if duration > 0.0 then
            set previous = LoadInteger(NahidaTable, t, KEY_SAMSARA_OWNER)
            if previous != 0 and previous != h then
                call previous.ClearSamsaraUnit(target)
            endif
            call SaveInteger(NahidaTable, t, KEY_SAMSARA_OWNER, h)
            set duration = RMinBJ(duration, NahidaR_DurationBase + NahidaR_DurationStep*(lvl - 1))
            call SaveReal(NahidaTable, t, KEY_SAMSARA_END, NahidaNow() + duration)
            call SaveReal(NahidaTable, t, KEY_SAMSARA_CUT, NahidaR_CutBase + NahidaR_CutStep*(lvl - 1))
            if not IsUnitInGroup(target, h.rTargets) then
                call GroupAddUnit(h.rTargets, target)
                call SaveEffectHandle(NahidaTable, t, KEY_SAMSARA_FX, AddSpecialEffectTarget("war3mapImported\\wos_NahidaR_Ground.mdx", target, "origin"))
            endif
        endif
        if NahidaAlive(target) then
            call NahidaDendro(hero, target, NahidaR_ID) // 17.11: R вешает Dendro
        endif
        call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_Nahida_HealSurge.mdx", target, "origin"))
    endfunction

    // 01.12: с 35 ур. героя R, сотворённая внутри своего храма T, усыпляет всех врагов в NahidaR_ShrineAoe
    // вокруг цели (вместо прежнего КД x0.6). Новый каст снимает сон прошлых целей этой Нахиды.
    function NahidaR_Start takes unit hero, unit target returns boolean
        local integer lvl
        local NahidaHero h
        local unit u
        local real tx
        local real ty
        // 02.12: also on invulnerable enemies (Avul) — SpellBool would skip them; objects A18F/A190 allow them.
        if target == null or not NahidaAlive(target) or not IsUnitEnemy(target, GetOwningPlayer(hero)) then
            return false
        endif
        call Nahida_Register(hero)
        set lvl = NahidaLevel(hero, NahidaR_ID)
        set h = NahidaHeroOf(hero)
        call h.ClearSamsara()
        set tx = GetUnitX(target)
        set ty = GetUnitY(target)
        call NahidaR_Apply(hero, h, target, lvl)
        if GetHeroLevel(hero) >= NahidaR_ShrineLevel and NahidaInShrine(h, hero) then // 35
            call DestroyEffect(AddSpecialEffect("war3mapImported\\wos_Nahida_HealSurge.mdx", tx, ty))
            call GroupEnumUnitsInRange(NahidaR_Scan, tx, ty, NahidaR_ShrineAoe, NoDecor_Cond)
            loop
                set u = FirstOfGroup(NahidaR_Scan)
                exitwhen u == null
                call GroupRemoveUnit(NahidaR_Scan, u)
                if u != target and NahidaAlive(u) and IsUnitEnemy(u, GetOwningPlayer(hero)) and not IsUnitType(u, UNIT_TYPE_STRUCTURE) then
                    call NahidaR_Apply(hero, h, u, lvl)
                endif
            endloop
        endif
        set u = null
        call SetAnimIndex(hero,0.03,6)
        call SetUnitAnimationByIndex(hero, 9) // Spell 3-1
        call MakeSound("war3mapImported\\Hero_Nahida_R_Eff")
        call MakeSound("war3mapImported\\Hero_Nahida_R1")
        return true
    endfunction

    // CastCheck: 01.12 — множителя КД у R больше нет (35 ур. в храме теперь даёт АОЕ 450).
    function NahidaR_CooldownMult takes unit hero returns real
        return 1.0
    endfunction

    // ==================== T: Shrine of Maya ====================
    // КАК РАБОТАЕТ T:
    //   NahidaT.NahidaT_Start  храм сразу работает (h.shrine, бафф B086 на всех внутри — ShrineStep),
    //                          модель wos_Nahida_LeafShield 1:1 с AoE (NahidaT_Aoe/NahidaT_ShrineRadius = 1350/770),
    //                          Нахида в StartSpellUnit (Avul) и Spell 3-1 (#9).
    //   NahidaT.NahidaT_Loop   0.00-0.75 храм проявляется: альфа 0 -> 255, Birth ускорен 1/0.75;
    //                          0.75 Spell 3-2 (#10) на NahidaT_HoldTime, затем Spell 3-3 (#11) x2;
    //                          конец анимации — StopSpellUnit (неуязвимость снята).
    struct NahidaT
        static thistype array m_NahidaT
        static integer MUI_NahidaT = -1
        unit c
        effect e // = h.shrineFx (уничтожает EndShrine)
        real r
        integer phase // 0 храм проявляется, 1 Spell 3-2, 2 Spell 3-3

        // Срабатывание храма: Dendro всем врагам внутри (без копирования 35 ур. — и так всем).
        // 30.11: тот же импульс, что и раз в секунду (ShrinePulse), отсчёт следующего — с этого момента.
        private static method NahidaT_DendroAll takes unit hero returns nothing
            local NahidaHero h = NahidaHeroOf(hero)
            if h == 0 then
                return
            endif
            set h.pulseClock = NahidaT_PulsePeriod // 1
            call h.ShrinePulse()
        endmethod

        static method NahidaT_Loop takes nothing returns nothing
            local thistype this
            local integer i = 0
            local real hold = NahidaT_CastTime + NahidaT_HoldTime // 0.9
            local real done = NahidaT_CastTime + NahidaT_Recovery
            loop
                exitwhen i > MUI_NahidaT
                set this = m_NahidaT[i]
                set r = RoundReal(r + 0.03, 2)
                if phase == 0 then
                    if r >= NahidaT_CastTime then // 0.75
                        set phase = 1
                        // 08.12: первый Dendro-импульс не здесь, а при выходе Нахиды из паузы (r >= done).
                        call BlzSetSpecialEffectAlpha(e, 255)
                        call BlzSetSpecialEffectTimeScale(e, 1.0)
                        call SetUnitTimeScale(c, 1.0)
                        call SetUnitAnimationByIndex(c, 10) // Spell 3-2
                    else
                        call BlzSetSpecialEffectAlpha(e, R2I(255.0*r/NahidaT_CastTime))
                    endif
                elseif phase == 1 and r >= hold then
                    set phase = 2
                    call SetUnitTimeScale(c, NahidaT_Anim3Speed) // 2
                    call SetUnitAnimationByIndex(c, 11) // Spell 3-3
                endif
                if r >= done or not NahidaAlive(c) then
                    if phase == 0 then
                        call BlzSetSpecialEffectAlpha(e, 255)
                        call BlzSetSpecialEffectTimeScale(e, 1.0)
                    endif
                    call StopSpellUnit(c)
                    // 08.12: урон храма начинается, когда Нахида вышла из паузы (1.25 с): первый Dendro всем внутри.
                    if r >= done and NahidaAlive(c) then
                        call NahidaT_DendroAll(c)
                    endif
                    set e = null
                    set c = null
                    set m_NahidaT[i] = m_NahidaT[MUI_NahidaT]
                    set MUI_NahidaT = MUI_NahidaT - 1
                    set i = i - 1
                    if MUI_NahidaT == -1 then
                        call NahidaTick_Off(3)
                    endif
                    call this.destroy()
                endif
                set i = i + 1
            endloop
        endmethod

        static method NahidaT_Start takes unit hero, real x, real y returns nothing
            local thistype this
            local NahidaHero h
            local integer rand = 0
            call Nahida_Register(hero)
            set h = NahidaHeroOf(hero)
            call h.EndShrine()
            set h.shrine = true
            set h.shrineX = x
            set h.shrineY = y
            set h.shrineEnd = NahidaNow() + NahidaT_Duration // 10
            set h.manaClock = 0.0
            set h.pulseClock = NahidaT_CastTime + NahidaT_Recovery + NahidaT_PulsePeriod // 08.12: первый импульс — при выходе из паузы (NahidaT_DendroAll)
            set h.shrineFx = EffectSpawn("war3mapImported\\wos_Nahida_LeafShield.mdx", x, y, 0.0, 1.0/NahidaT_CastTime, NahidaT_Aoe/NahidaT_ShrineRadius, 0.0) // Birth 1 с -> 0.75
            call BlzSetSpecialEffectAlpha(h.shrineFx, 0)
            call VisionTimed(GetOwningPlayer(hero), x, y, NahidaT_Aoe + Nahida_VisionExtra, NahidaT_Duration) // 1350 + 400
            call DecorRemove(hero, x, y, NahidaT_Aoe, NahidaT_Decor) // 1350, 50
            call h.ShrineStep(0.0) // бафф и бонусы — сразу
            set this = thistype.create()
            set MUI_NahidaT = MUI_NahidaT + 1
            set m_NahidaT[MUI_NahidaT] = this
            set c = hero
            set e = h.shrineFx
            set r = 0.0
            set phase = 0
            call StartSpellUnit(c) // Avul до конца анимации
            call SetUnitFacing(c, GAngle2(c, x, y)*bj_RADTODEG)
            call SetUnitTimeScale(c, NahidaT_Anim1Speed) // 1.56: 1.167 с -> 0.75
            call SetUnitAnimationByIndex(c, 9) // Spell 3-1
            call MakeSound("war3mapImported\\Hero_Nahida_T_Eff")
            set rand = GetRandomInt(1,3)
            if rand == 1 then
                call MakeSound("war3mapImported\\Hero_Nahida_T1")
            elseif rand == 2 then
                call MakeSound("war3mapImported\\Hero_Nahida_T2")
            endif
            if MUI_NahidaT == 0 then
                call NahidaTick_On(3)
            endif
        endmethod
    endstruct

    function NahidaT_Start takes unit hero, real x, real y returns nothing
        call NahidaT.NahidaT_Start(hero, x, y)
    endfunction

    // G (35 ур.): союзник не может умереть в течение NahidaG_Duration.
    //   Ниже порога NahidaG_RegenThreshold восстанавливает HP.
    function NahidaG_Start takes unit hero, unit ally returns boolean
        local integer a
        local integer rand = 0
        local NahidaHero h
        if GetHeroLevel(hero) < NahidaG_Level then // 35
            call DisplayTimedTextToPlayer(GetOwningPlayer(hero), 0.0, 0.0, 2.0, "|cffff6060Preserved Consciousness: hero level 35 required|r")
            return false
        endif
        if ally == null or not NahidaAlive(ally) or not IsUnitAlly(ally, GetOwningPlayer(hero)) then
            return false
        endif
        call Nahida_Register(hero)
        set h = NahidaHeroOf(hero)
        if h.gAlly != null and h.gAlly != ally and LoadInteger(NahidaTable, GetHandleId(h.gAlly), KEY_G_OWNER) == h then
            call NahidaG_End(h.gAlly)
        endif
        set a = GetHandleId(ally)
        call NahidaG_FxOff(a)
        call SaveInteger(NahidaTable, a, KEY_G_OWNER, h)
        call SaveReal(NahidaTable, a, KEY_G_END, NahidaNow() + NahidaG_Duration)
        call SaveEffectHandle(NahidaTable, a, KEY_G_FX, AddSpecialEffectTarget("war3mapImported\\wos_NahidaG_Irminsul.mdx", ally, "origin")) // ветвь Ирминсуля (build_nahida_g_branch.py)
        call SaveEffectHandle(NahidaTable, a, KEY_G_ROOTS, AddSpecialEffectTarget("war3mapImported\\wos_NahidaG_RootAura.mdx", ally, "origin")) // плоская аура корней Ирминсуля под целью (build_nahida_g_roots_burst.py)
        set h.gAlly = ally
        call SetAnimIndex(hero,0.03, 8)
        call MakeSound("war3mapImported\\Hero_Nahida_G_Eff")
         set rand = GetRandomInt(1,2)
            if rand == 1 then 
            call MakeSound("war3mapImported\\Hero_Nahida_G1")
            elseif rand == 2 then 
            call MakeSound("war3mapImported\\Hero_Nahida_G2")
            endif
        return true
    endfunction

    // Each entry snapshots both recipients of spell lifesteal.
    private function NahidaE_QueueHeal takes unit source, unit first, unit second, real amount returns nothing
        local integer i = NahidaE_QCount
        if i < NAHIDA_E_QUEUE_MAX and amount > 0.0 then
            set NahidaE_QSrc[i] = source
            set NahidaE_QDst[i] = first
            set NahidaE_QHealPartner[i] = second
            set NahidaE_QAmt[i] = amount
            set NahidaE_QCount = i + 1
        endif
    endfunction

    private function NahidaE_Flush takes nothing returns nothing
        local integer i = 0
        if NahidaE_QCount == 0 then
            return
        endif
        set NahidaE_Resolving = true
        loop
            exitwhen i >= NahidaE_QCount
            if GetUnitTypeId(NahidaE_QSrc[i]) != 0 then
                if NahidaAlive(NahidaE_QDst[i]) then
                    call SetHpCurrent2Quiet(NahidaE_QSrc[i], NahidaE_QDst[i], NahidaE_QAmt[i])
                endif
                if NahidaE_QHealPartner[i] != NahidaE_QDst[i] and NahidaAlive(NahidaE_QHealPartner[i]) then
                    call SetHpCurrent2Quiet(NahidaE_QSrc[i], NahidaE_QHealPartner[i], NahidaE_QAmt[i])
                endif
            endif
            set NahidaE_QSrc[i] = null
            set NahidaE_QDst[i] = null
            set NahidaE_QHealPartner[i] = null
            set i = i + 1
        endloop
        set NahidaE_QCount = 0
        set NahidaE_Resolving = false
    endfunction

    // DmgSys (перед последней фазой урона):
    //   Samsara: источник во сне — урон меньше; Tri-Karma: связанный враг получил урон элементального дебаффа;
    function Nahida_DamageHook takes unit source, unit target, real dmg, integer damageSourceId returns real
        local integer h
        local integer base
        local integer i
        local NahidaHero n
        if dmg <= 0.0 or source == null or target == null then
            return dmg
        endif
        set h = GetHandleId(source)
        set n = LoadInteger(NahidaTable, h, KEY_SAMSARA_OWNER)
        if n != 0 and LoadReal(NahidaTable, h, KEY_SAMSARA_END) > NahidaNow() and GetUnitAbilityLevel(source, NahidaR_Debuff_ID) > 0 then
            set dmg = dmg*(1.0 - LoadReal(NahidaTable, h, KEY_SAMSARA_CUT)/100.0)
        endif
        // W в храме T: Нахида с активным W внутри своего храма получает на 35% меньше урона.
        set n = NahidaHeroOf(target)
        if n != 0 and n.c == target and IsUnitEnemy(target, GetOwningPlayer(source)) and NahidaW.Find(target) != 0 and NahidaInShrine(n, target) then
            set dmg = dmg*(1.0 - NahidaW_ShrineDamageCut/100.0) // 35%
        endif
        // Tri-Karma: урон от элементального дебаффа (источник урона -101..-115 = ErzaPassive уровни).
        set base = DamageSourceBase(damageSourceId)
        if base <= -101 and base >= -115 then
            set i = 0
            loop
                exitwhen i > NahidaHero.MUI_NahidaHero
                set n = NahidaHero.m_NahidaHero[i]
                if NahidaAlive(n.c) and NahidaIsLinked(n, target) then
                    call NahidaTriKarma_Queue(n)
                endif
                set i = i + 1
            endloop
        endif
        return dmg
    endfunction

    private function NahidaG_PreventLethal takes unit target, real dmg returns real
        local integer h = GetHandleId(target)
        // Пока G активна, смертельный удар оставляет 1 HP.
        if dmg > 0.0 and HaveSavedReal(NahidaTable, h, KEY_G_END) and LoadReal(NahidaTable, h, KEY_G_END) > NahidaNow() then
            if dmg >= GetWidgetLife(target) - 1.0 then
                set dmg = RMaxBJ(0.0, GetWidgetLife(target) - 1.0) // не ниже 1 HP
            endif
        endif
        return dmg
    endfunction

    // DmgSys has resolved shields and damage modifiers.
    function NahidaE_OnDamage takes unit source, unit target, real damage, boolean spellHit returns nothing
        local NahidaHero link
        local real applied
        if NahidaE_Resolving or damage <= 0.0 then
            return
        endif
        set link = NahidaActiveAkasha(source)
        if link == 0 then
            return
        endif
        set applied = NahidaG_PreventLethal(target, damage)
        if spellHit then
            call NahidaE_QueueHeal(source, link.c, link.eAlly, RMinBJ(applied, GetWidgetLife(target))*link.eLifesteal)
        endif
        // 06.12: удар союзника тратит заряд (бафф 1 с) и вешает Dendro
        if source == link.eAlly and GetUnitAbilityLevel(source, NahidaE_ChargeBuff_ID) > 0 and IsUnitEnemy(target, GetOwningPlayer(link.c)) then
            call UnitRemoveAbility(source, NahidaE_ChargeBuff_ID)
            call NahidaDendro(link.c, target, NahidaE_ID)
        endif
    endfunction

    // Engine post-damage protection covers both halves of Akasha.
    private function Nahida_OnDamaged takes nothing returns boolean
        local unit target = GetTriggerUnit()
        local real damage = GetEventDamage()
        local real limited = NahidaG_PreventLethal(target, damage)
        if limited != damage then
            call BlzSetEventDamage(limited)
        endif
        set target = null
        return false
    endfunction

    // ==================== ТИК ВСЕХ СПОСОБНОСТЕЙ ====================
    private function NahidaTick_Loop takes nothing returns nothing
        if NahidaTick_Active[0] then
            call NahidaQ.NahidaQ_Loop()
        endif
        if NahidaTick_Active[1] then
            call NahidaW.NahidaW_Loop()
        endif
        if NahidaTick_Active[2] then
            call NahidaE_Flush()
            call ErzaNahida_FlushCopies()
            call NahidaTriKarma_Flush()
            call NahidaF_Flush()
            call NahidaHero.NahidaHero_Loop()
        endif
        if NahidaTick_Active[3] then
            call NahidaT.NahidaT_Loop()
        endif
    endfunction

    private function InitNahidaSpells takes nothing returns nothing
        local trigger postDamage = CreateTrigger()
        call TriggerRegisterAnyUnitEventBJ(postDamage, EVENT_PLAYER_UNIT_DAMAGED)
        call TriggerAddCondition(postDamage, Condition(function Nahida_OnDamaged))
        set postDamage = null
        set GearNahidaDebuffClear = Nahida_ClearDebuffs
        set NahidaTick_Callback = function NahidaTick_Loop
        call TriggerAddCondition(NahidaKeyTrigger, Condition(function NahidaW_OnKey))
    endfunction
endlibrary
