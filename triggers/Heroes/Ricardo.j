library RicardoSpells initializer InitRicardoSpells uses GearSystems, AAADest
    // =====================================================================================================
    // RICARDO (Limbus Company, Big Brother of the Middle), Сила, ближний бой.
    // Дизайн: Desktop/RIcardo/BIG_BROTHER_OF_THE_MIDDLE_RICARDO.txt, гифки там же.
    //   Q Punching  W Kicking  E Watch Your Back!  R Promised Suffering
    //   T MY HAIR COUPONS (+ пассив: враг с 10 метками -> T2 до захвата или конца раунда)  T2 COMPLETE AND TOTAL EXTERMINATION
    //   F The Book of Vengeance (метки Vendetta)  G Payback (контратака, с 12 ур.) + пассив Vengeance Tattoos
    //
    // КАК ЧИТАТЬ ФАЙЛ (как Altair). Способность = struct с двумя главными методами:
    //   RicardoQ.RicardoQ_Start  каст: заполняет экземпляр, ставит в список, включает тик героя;
    //   RicardoQ.RicardoQ_Loop   тик 0.03 с: вся жизнь способности по времени (r == 0.36 — удар на 0.36 с) и конец.
    // Вся логика способности написана прямо в её _Start/_Loop (рывок, урон, Bleed, эффекты) — без вспомогательных функций.
    // Цепочка:  CastCheck.j -> RicardoQ_Start (низ файла) -> RicardoQ.RicardoQ_Start
    //           таймер героя 0.03 (RicardoTick) -> RicardoTick_Loop -> RicardoQ.RicardoQ_Loop
    // Рывковые способности: phase 0 = рывок к цели (до Ricardo_Contact), phase 1 = удары (r считается с касания).
    // Время r округляется RoundReal(r + 0.03, 2), поэтому сравнения r == 0.36 точные (кратно 0.03).
    // Справа от строк, где используются глобалы настроек, в комментарии написаны их значения.
    //
    // ОБЩИЕ МЕХАНИКИ (код в общих системах — только static if LIBRARY_RicardoSpells):
    //   Bleed   — кровоток как у Murasame (02.12, код здесь: RicardoBleed_Loop, тик 11). Накладывают все удары Q..G,
    //             только если у Рикардо изучена R: 5 срабатываний — на каждый каст способности/предмета врагом
    //             (Ricardo_OnCast из CastCheck) и сами раз в 5 с (без кастов — 2 раза), урон по уровню R
    //             50/75/100/125/150 + Сила x 0.1..0.5; повторное наложение — снова 5 срабатываний и 10 с.
    //             Иконка = бафф B08A (снят диспелом — кровоток кончается), на враге капли крови.
    //   Vendetta— метки на враге (RicardoTable 2/3), код прямо в DmgSys: враг бьёт Рикардо или союзного
    //             героя рядом (900) -> урон копится (3), каждые 500 — +1 метка и счётчик в 0 (03.12, было раз в 1 с);
    //             убийство союзника -> 10 меток (код прямо в Death.j). Число меток видно по баффу с цифрой 1..10.
    //             Не снимаются, живут до конца раунда (WoS_Pick_Init -> Ricardo_RoundEnd) или до удара T2 (у всех врагов).
    //   G-пассив— +2% урона Рикардо за каждую метку цели (до 20%), там же в DmgSys.
    //   T-пассив— враг набрал 10 меток: КД T -20 с, T заменяется на T2 до захвата T2 или конца раунда (промах — КД 8 с), играет музыка (КД входа в T2 35 с).
    // RicardoTable на юните: 0 осталось срабатываний Bleed, 1 кто наложил Bleed (unit), 2 метки Vendetta, 3 урон к следующей метке,
    //   14 тиков подряд без баффа Bleed (даммик ещё летит / диспел), 15 тип юнита при создании знака, 16 проходы чистки меток,
    //   12 до срабатывания Bleed (с), 13 капли крови Bleed (effect), 17 до конца Bleed (с, 10 с);
    //   на Рикардо: 4 щит G (HP), 5 щит G до (время), 6 экземпляр стойки G, 7 КД входа в T2 до, 8 КД меток за убийство до,
    //   9 экземпляр окна T2 (RicardoVengeance), 10 зарегистрирован; на враге 11 — знак Vendetta над головой (effect).
    //   Метки снимаются только T2 (задетым), концом раунда и в TEST — стрелкой вниз (все метки).
    // Время для КД (метки, пассив T) — TimerGetElapsed(RicardoClock).
    // Тип урона: всё физическое (dmgphys).
    // =====================================================================================================
    globals
        // ==================== ТИК ГЕРОЯ ====================
        // Номера k: 1 RicardoQ, 2 RicardoW, 3 RicardoE, 4 RicardoR, 5 RicardoT, 6 RicardoT2, 7 RicardoG, 8 RicardoVengeance,
        //           9 RicardoVendetta_Loop (пока есть враги с метками), 10 RicardoRage (бафф на время BGM),
        //           11 RicardoBleed_Loop (пока на ком-то идёт кровоток).
        private timer RicardoTick_Timer = CreateTimer()
        private boolean array RicardoTick_Active
        private integer RicardoTick_Users = 0
        private code RicardoTick_Callback = null // задаёт RicardoTick_Loop.onInit
        private timer RicardoRoundResetTimer = CreateTimer()
        private boolean RicardoRoundResetPending = false

        // ==================== COMMON ====================
        integer Ricardo_ID = 'H02O'
        hashtable RicardoTable = InitHashtable() // публичный: читают DmgSys / CastCheck / Death
        private group RicardoGroup = CreateGroup() // общая группа перебора: заполняется и сразу опустошается
        group RicardoHeroes = CreateGroup() // все зарегистрированные Рикардо (для F)
        private group RicardoMarked = CreateGroup() // все, у кого есть метки Vendetta (для конца раунда)
        timer RicardoClock = CreateTimer() // часы: TimerGetElapsed (запущен в Init на 1 000 000 с)
        private sound RicardoMusic = null // саундтрек T-пассива (создаётся при регистрации Рикардо)
        private real RicardoMusicEnd = 0.0
        private real RicardoActivationVoiceEnd = 0.0
        // Округлённые вверх длительности MP3 и шаг тика 0.03 с для второй реплики.
        private constant real RicardoMusicDuration = 30.05
        private constant real RicardoActivationVoiceDelay = 0.69
        private constant real RicardoActivationVoiceDuration = 1.71
        real Ricardo_DashSpeed = 2000.0 // скорость рывков Q W E (в секунду)
        real Ricardo_Contact = 130.0 // дистанция удара
        real Ricardo_DashTime = 0.6 // рывок дольше — способность обрывается (цель убежала / стена)
        // 03.12: запас +1 к КАЖДОМУ удару — WC3 и Damage Stats округляют урон каждого удара вниз,
        //   поэтому многоударные способности (Q 4, E 4, R 5 частей, Bleed 5 тиков) теряли больше; запас растёт с числом ударов.
        real Ricardo_HitPad = 1.0

        // ==================== BLEED (кровоток, как Murasame) ====================
        integer RicardoBleedSpell_ID = 'A1A6' // даммик Acri -> бафф B08A, 12 с (кровоток снимает его сам через 10 с)
        integer RicardoBleedBuff_ID = 'B08A'
        integer RicardoBleed_Ticks = 5 // срабатываний за наложение; новое наложение — снова 5
        real RicardoBleed_Every = 5.0 // 06.12: само раз в 5 с (было 2) -> без кастов 2 срабатывания за 10 с
        real RicardoBleed_Duration = 10.0 // 06.12: кровоток длится 10 с (RicardoTable 17), даже если срабатывания остались
        real RicardoBleed_Flat = 20.0 // 03.12b статика 20/40/60/80/100 (было 50/75/100/125/150) + Сила x 0.1/0.2/0.3/0.4/0.5
        real RicardoBleed_FlatStep = 20.0
        real RicardoBleed_Str = 0.1 // x уровень R
        private group RicardoBleeding = CreateGroup() // все, на ком идёт кровоток (тик 11)

        // ==================== Q: Punching ====================
        integer RicardoQ_ID = 'A19U'
        real RicardoQ_Flat = 125.0 // урон всех 4 ударов: 125 + Сила x 1/2/3/4/5
        real RicardoQ_StrBase = 1.0
        real RicardoQ_StrStep = 1.0
        integer RicardoQ_Hits = 4
        real RicardoQ_Decor = 15.0
        string RicardoQ_HandModel = "war3mapImported\\wos_Ricardo_Charge60.mdx" // эффект на руках: копия wos_Ricardo_Charge на 60% размера

        // ==================== W: Kicking ====================
        integer RicardoW_ID = 'A19V'
        real RicardoW_Flat = 150.0 // урон всех 3 пинков: 150 + Сила x 1/2/3/4/5
        real RicardoW_StrBase = 1.0
        real RicardoW_StrStep = 1.0
        integer RicardoW_Hits = 3
        real RicardoW_Push = 350.0 // третий (сильный) пинок отбрасывает на 350 за 0.3 с (как Tsuna Q)
        real RicardoW_Hold = 110.0 // цель держится спереди на 110 (как Tsuna Q)
        real RicardoW_Move = 7.0 // толчок цели за тик 0.03 (~233/с, +60 за W), направление — ПКМ (можно вести зажатой)
        real RicardoW_SeqAt = 0.15 // серия из 3 ударов (Hero_Ricardo_W1) стартует через 0.15 после касания — под пинки
        private trigger array RicardoW_MouseTrig // ПКМ: down/up/move только пока идёт W (синк-события, недолго)
        private boolean array RicardoW_Rmb // ПКМ зажата
        private integer array RicardoW_MouseUsers // сколько W игрока сейчас рулят
        real RicardoW_Nudge = 35.0 // тычок вперёд на 1-м и 2-м пинке
        real RicardoW_DashStep = 60.0 // рывок за тик 0.03 (2000/с; 02.12 медленнее, было 90 = 3000/с)
        integer RicardoW_SlowPercent = 30 // и замедляет на 30% на 2 с
        integer RicardoW_SlowTime = 2
        real RicardoW_Decor = 15.0
        real RicardoW_Range = 1000.0 // рывок к точке каста до 1000 (анимация 11); никого — W просто заканчивается
        real RicardoW_Catch = 180.0 // ловит первого врага в радиусе 180 от Рикардо (как Tsuna Q)
        real RicardoW_ContactStun = 0.3 // 08.12: вместо паузы цели — стан от касания до первого пинка (0.21)
        real RicardoW_KickStun = 0.4 // 08.12: стан на каждом пинке (0.21 / 0.57 / 0.9 — окна по 0.33–0.36)

        // ==================== E: Watch Your Back! ====================
        integer RicardoE_ID = 'A19W'
        real RicardoE_StrBase = 2.0 // урон всего E (4 части по 25%): Сила x 2/3/4/5/6
        real RicardoE_StrStep = 1.0
        real RicardoE_Stun = 0.5 // 06.12: было 0.75. Стан в конце E (на добивании); до него цель держит стан с касания (03.12b: без паузы)
        // Тайминги E замедлены на 20% (×1.25, кратно 0.03).
        real RicardoE_AnimSpeed = 1.04 // анимация 10 (spell slam two): 1.3 x 0.8
        real RicardoE_Hit1 = 0.18 // проход 1: касание цели
        real RicardoE_Pass1End = 0.33 // проход 1: выход за цель
        real RicardoE_ThrowAt = 0.45 // начало броска
        real RicardoE_Pass2 = 0.15 // проход 2: от касания до выхода за цель
        real RicardoE_End = 1.5
        real RicardoE_Through = 150.0 // проходит сквозь цель и выходит за неё на 150
        real RicardoE_MaxGap = 400.0 // 06.12: дальше — перед проходом 2 Рикардо сразу рядом с целью (без протяжки через карту)
        real RicardoE_Throw = 200.0 // бросок по параболе себе за спину на 200
        real RicardoE_ThrowTime = 0.48
        real RicardoE_ThrowHeight = 220.0
        real RicardoE_DeathSpeed = 1.7 // death цели (~0.83 с) укладывается в полёт 0.48
        real RicardoE_StrikeDelay = 0.18 // удар как в Q через 0.18 с после приземления
        boolean RicardoE_Debug = false // TEST: сообщения о SetFly цели
        real RicardoE_Aoe = 250.0 // декор вокруг приземления
        real RicardoE_Decor = 30.0

        // ==================== R: Promised Suffering ====================
        integer RicardoR_ID = 'A19X'
        real RicardoR_StrBase = 4.0 // урон цели (пинок, бросок, втаптывание, стомп): Сила x 4/5/6/7/8
        real RicardoR_StrStep = 1.0
        real RicardoR_AoeStrBase = 1.0 // стомп ещё и по остальным вокруг цели: Сила x (1 + 0.5/ур.)
        real RicardoR_AoeStrStep = 0.5
        real RicardoR_Aoe = 250.0 // небольшая площадь стомпа: урон остальным и стан всем
        real RicardoR_Stun = 0.5 // 06.12: было 0.75. Стан всем в RicardoR_Aoe после удара ногой
        real RicardoR_Shake = 4.0 // тряска экрана кастеру и владельцу цели на ударе ногой (CameraSetEQNoise, ощутимая)
        real RicardoR_ShakeTime = 0.5 // ... на 0.5 с
        real RicardoR_Contact = 40.0 // R подбегает к цели впритык (40), на касании подтягивается ровно на 40
        real RicardoR_Decor = 40.0
        // Схема R по RicardoR.gif (02.12): пинок насквозь (анимация 9) -> цель на спине -> БРОСОК ЧЕРЕЗ СЕБЯ и втаптывание
        // (анимация 5 "spell three": взлёт 0.19, переворот 0.38, лежит на цели 0.5–0.94) -> прыжок, зависание и стомп ногой
        // (анимация 14 "Spell Throw": взлёт 0.19, зависание 0.37, удар 0.56). Времена анимаций — на скорости 1.0.
        real RicardoR_DashSpeed = 3000.0 // рывок R к цели (рендж 450) быстрый, как W
        real RicardoR_KickDmg = 0.2 // пинок насквозь: 20% урона цели (затем 30% бросок, 2 x 5% втаптывание, 40% стомп)
        real RicardoR_KickAt = 0.18 // момент пинка в анимации 9
        real RicardoR_PassDist = 60.0 // после пинка Рикардо проходит сквозь цель и встаёт за ней на 60 — цель у него за спиной
        real RicardoR_GrabAt = 0.3 // захват цели на спину, старт анимации 5
        real RicardoR_SlamSpeed = 1.25 // скорость анимации 5 (бросок через себя + втаптывание)
        real RicardoR_ThrowRise = 200.0 // взлёт Рикардо с целью на спине (анимация 5: 0..0.19)
        real RicardoR_ThrowRadius = 120.0 // цель летит по дуге через голову Рикардо (от спины вперёд в землю)
        real RicardoR_ThrowFrom = 0.12 // начало дуги броска (с анимации 5)
        real RicardoR_SlamAt = 0.5 // удар цели о землю (с анимации 5) — Рикардо ложится на неё
        real RicardoR_SlamDmg = 0.3 // 30% урона на удар о землю
        real RicardoR_TrampleDmg = 0.05 // втаптывание: 2 удара по 5% (0.62 и 0.78 с анимации 5)
        real RicardoR_GetUpAt = 0.94 // Рикардо встаёт (с анимации 5) -> прыжок для стомпа
        real RicardoR_DiveSpeed = 0.75 // скорость анимации 14 (прыжок, зависание, стомп); удар ногой на 0.555/0.75 = 0.74 с
        real RicardoR_JumpHeight = 210.0 // высота прыжка перед стомпом (02.12 ниже, было 290)
        real RicardoR_LeapBack = 120.0 // прыжок назад от цели на 120 (затем пике в неё)
        string RicardoR_FootModel = "war3mapImported\\wos_Ricardo_Charge.mdx" // эффект рук Q (полный размер) на ноги перед пике
        real RicardoR_End = 0.33 // после удара ногой до конца каста (всего ~2 с от захвата)
        // Пыль финального удара: копия dilie2big (T Зараки), частицы взлетают на ~60 вместо ~380 (scratchpad make_dilie2.py).
        string RicardoR_DustModel = "war3mapImported\\wos_FBT-dilie2big_2.mdx"
        real RicardoR_DustScale = 0.8 // чуть меньше (было 1)
        string RicardoR_GoldModel ="war3mapImported\\wos_RicardoVFX_GoldImpact.mdx" // жёлтый удар по RicardoR.gif (о землю и ногой)

        // ==================== T: MY HAIR COUPOOOOOOOOONS!!! ====================
        integer RicardoT_ID = 'A19Y'
        // 2026-12-02: инстант без прыжка (RicardoT1.gif): заряд стоя, удар кулаком в землю под собой.
        integer RicardoT_Anim = 3 // 'spell one' 1.58 с: руки в стороны 0.2–0.45, присед 0.55, нижняя точка (кулак в земле) 0.65–0.8
        real RicardoT_AnimSpeed = 0.87 // 0.65/0.87 -> кулак в земле на 0.75 с (02.12: быстрее, было 0.66/0.99)
        real RicardoT_Windup = 0.75 // заряд на груди и щит (KEY_SHIELD) до удара
        real RicardoT_Gather = 0.33 // молнии стягиваются к Рикардо (руки разведены)
        real RicardoT_Gather2 = 0.54 // вторая молния (присед)
        real RicardoT_End = 1.2 // конец каста (анимация встаёт на скорости 1)
        real RicardoT_Str = 9.0 // урон: Сила x 9
        real RicardoT_Aoe = 650.0
        real RicardoT_Push = 200.0 // отброс без стана
        real RicardoT_Decor = 80.0
        // Тряска экрана на ударе (T и T2, 02.12): рывок RicardoT_ShakeHit в момент удара, затем слабее RicardoT2_Shake.
        // CameraSetEQNoise: амплитуда = 2 x сила, частота = сила x 10^min(сила, 5) — 6.0 почти в 8 раз резче прежних 3.0.
        real RicardoT_ShakeHit = 6.0
        real RicardoT_ShakeHitTime = 0.3
        real RicardoT_ShakeTime = 0.6 // T: вся тряска от удара (кастеру и владельцам задетых героев)
        string RicardoT_ChargeModel = "war3mapImported\\wos_RicardoVFX_HairCharge.mdx" // вихрь под ногами на заряде
        string RicardoT_BoltModel = "war3mapImported\\wos_RicardoVFX_SkyBolt.mdx" // молния с неба (высота 900 x масштаб)
        string RicardoT_LightningModel = "war3mapImported\\wos_RicardoVFX_LightningRadial.mdx" // вспышка, молнии по земле до 340
        string RicardoT_CrystalModel = "war3mapImported\\wos_RicardoVFX_CrystalBurst.mdx" // кристаллы из земли до 300
        // пассив (окно T2)
        integer RicardoVengeanceSpell_ID = 'A1A9' // даммик Ablo -> бафф B08D на 12 с, обновляется пока открыто окно
        // 02.12: окно T2 без таймера — T заменена на T2, пока T2 кого-то не схватит (метки сгорают) или не кончится раунд.
        real RicardoT_BuffCheck = 0.99 // иконка B08D (даммик на 12 с) возвращается, пока окно открыто
        real RicardoT2_MissCooldown = 8.0 // T2 никого не задела -> КД 8 с, окно остаётся
        // бафф на время BGM (первое окно T2 за раунд)
        real RicardoRage_Time = 30.0 // длина BGM
        real RicardoRage_Regen = 20.0 // реген HP (09.12: было 40)
        integer RicardoRage_Stats = 10 // ко всем статам (09.12: было 20)
        real RicardoRage_MoveSpeed = 522.0 // полный мувспид
        real RicardoT2_EntryCooldown = 40.0 // 03.12: = КД пассивки F (A1A4, Aexh как у Патриота), пока идёт — окно T2 не открывается
        real RicardoT_CooldownCut = 20.0 // КД T уменьшается на 20 с

        // ==================== T2: COMPLETE AND TOTAL EXTERMINATION!!! ====================
        integer RicardoT2_ID = 'A19Z'
        // 2026-12-02: по точке (RicardoT2-2.gif, Ricardo_T2_GrabThrow.gif): рывок в ауре G (ПКМ рулит, как W),
        // задел врага -> раскрутка вокруг себя и взлёт в небо; метка приземления ведётся курсором, в неё бьют молнии;
        // 0.99 — цель брошена в метку, Рикардо пикирует следом фиолетовым столбом и вбивает её стомпом (1.29).
        real RicardoT2_DashSpeed = 3600.0 // 108 за тик (02.12 быстрее, было 2400)
        real RicardoT2_Range = 1100.0
        real RicardoT2_Catch = 180.0 // ловит первого врага в 180 от Рикардо
        real RicardoT2_Spin = 0.3 // захват: цель делает оборот вокруг Рикардо (золотые дуги)
        real RicardoT2_CarrySpeed = 1500.0
        real RicardoT2_Grab = 1.00 // время наведения после захвата (06.12: полёт на 0.5 с короче, было 1.50)
        real RicardoT2_Throw = 700.0 // максимальная дальность приземления от текущей позиции
        real RicardoT2_RiseTime = 0.54
        real RicardoT2_DiveTime = 0.30
        real RicardoT2_DiveSoundLead = 0.50 // 06.12: свист пике (T2_6) нарастает ~0.5 с — стартует заранее, чтобы пик пришёлся на спуск
        real RicardoT2_DiveAnimSpeed = 0.68 // к удару анимация доходит до позы с захватом (0.70 с)
        real RicardoT2_BoltEvery = 0.24 // молния с неба в метку
        real RicardoT2_HoverAt = 0.6 // с 0.6 анимация прыжка замедляется до 0.15 (зависание у вершины)
        real RicardoT2_End = 1.81 // удар на 1.30, затем восстановление (06.12: было 2.31 / 1.80)
        real RicardoT2_JumpHeight = 650.0
        string RicardoT2_AuraModel = "war3mapImported\\wos_File00001666.mdx" // аура G на всё T2
        // 03.12: метка приземления = кольцо из превью AoE (наведение на кнопку) с крупным плюсом внутри
        //   (tools/build_ricardo_aim.py); радиус модели 512 при масштабе 1, кольцо = RicardoT2_Aoe x RicardoT2_AimSize.
        string RicardoT2_AimModel = "war3mapImported\\wos_RicardoAim.mdx"
        real RicardoT2_AimSize = 1.0
        string RicardoT2_PillarModel = "war3mapImported\\wos_RicardoVFX_DivePillars.mdx" // косые столбы пике (вдоль направления)
        real RicardoT2_HoldDist = 90.0 // цель в руке: 90 перед Рикардо
        real RicardoT2_HoldZ = 171.0 // макс. подъём тела Рикардо в анимации прыжка (замер модели), цель на этом уровне
        real RicardoT2_MainStr = 11.0 // урон основной цели: Сила x 11 (08.12, было 12)
        real RicardoT2_AoeStr = 9.0 // остальным в радиусе: как T (Сила x 9)
        real RicardoT2_Aoe = 450.0
        real RicardoT2_MainStun = 2.0
        real RicardoT2_AoeStun = 1.0 // на 50% меньше
        real RicardoT2_Decor = 100.0
        integer RicardoT2_JumpAnim = 7 // анимация прыжка с целью
        real RicardoT2_Shake = 3.0 // тряска экрана кастеру и владельцу цели после стомпа (первые 0.3 с — RicardoT_ShakeHit 6)
        real RicardoT2_ShakeTime = 1.0 // ... на 1 с
        // Крепление на Рикардо в T2 и G: фиолетовая копия Okarun F (wos_Windwalk Blood), поднята на 250 в модели
        // (tools/build_ricardo_windwalk.py).
        string Ricardo_WindwalkModel = "war3mapImported\\wos_RicardoWindwalk.mdx"

        // ==================== F: The Book of Vengeance ====================
        integer RicardoF_ID = 'A1A4'
        constant integer RicardoF_CooldownLevel = 35
        constant real RicardoF_CooldownCut = 1.0
        private integer array RicardoF_CooldownSlots
        // 03.12: бафф на каждое число меток (иконка с цифрой 1..10, tools/stage_ricardo_vendetta_stacks.py):
        //   [1] A1A7 -> B08B, [2..10] A1BC..A1C4 -> B094..B09C (даммики Acri, 600 с, только иконка). Заполняет Init.
        integer array RicardoVendettaSpell_IDs
        integer array RicardoVendettaBuff_IDs
        integer RicardoF_MaxMarks = 10
        real RicardoF_MarkDamage = 1000.0 // 08.12: x2 (было 500). Метка за каждые 1000 урона врага по Рикардо/союзникам рядом (RicardoTable 3 — накопленный урон)
        // Знак Vendetta над головой врага (эффект, а не бафф — диспел его не снимает): растёт со стаками, на 10 — красный.
        string RicardoVendetta_Model = "war3mapImported\\wos_RicardoVFX_VendettaMark.mdx"
        real RicardoVendetta_Scale = 0.6 // масштаб знака: 0.6 + 0.06 за метку (10 меток = 1.2)
        real RicardoVendetta_ScaleStep = 0.06
        real RicardoVendetta_IconCheck = 0.99 // снятую иконку B08B вернуть (раз в 0.99 с)
        private real RicardoVendetta_Timer = 0.0
        real RicardoF_Radius = 900.0 // союзные герои рядом с Рикардо
        real RicardoF_KillCooldown = 40.0 // 10 меток убийце союзника, не чаще раза в 40 с (08.12, было 20)

        // ==================== G: Payback ====================
        integer RicardoG_ID = 'A1A5'
        constant string RicardoG_ShieldModel = "war3mapImported\\wos_RicardoG_ShieldSilent.mdx"
        integer RicardoGuardSpell_ID = 'A1A8' // даммик Ablo -> бафф B08C (1.5 с)
        integer RicardoGuardBuff_ID = 'B08C'
        constant integer RicardoG_Level = 12
        constant integer RicardoG_Level2 = 25
        constant integer RicardoG_Level3 = 35
        real RicardoG_Guard = 1.5 // стойка: удар врага в это время -> контратака (02.12: +0.5, было 0.99)
        real RicardoG_ShieldMissing = 0.15 // щит 15% потерянного HP на 3 с
        real RicardoG_ShieldTime = 3.0
        real RicardoG_CounterStr = 3.0
        real RicardoG_CounterStrStep = 0.5 // контратака: Сила x 3/3.5/4 (03.12, было 3/4/5)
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

    // 06.12: кнопка T или T2 в слоте T — через SetPlayerAbilityAvailable (флаг, повтор безопасен).
    //   Раньше BlzUnitHideAbility (счётчик): промах T2 каждый раз заново показывал T2, и конец раунда
    //   (одно «скрыть») её уже не убирал — T2 оставалась со старта следующего раунда.
    //   Порядок: сначала запретить текущую кнопку, потом разрешить другую.
    function Ricardo_ShowT2 takes unit hero, boolean showT2 returns nothing
        local player p
        if GetUnitTypeId(hero) == 0 then
            return
        endif
        set p = GetOwningPlayer(hero)
        if showT2 then
            call SetPlayerAbilityAvailable(p, RicardoT_ID, false)
            call SetPlayerAbilityAvailable(p, RicardoT2_ID, true)
        else
            call SetPlayerAbilityAvailable(p, RicardoT2_ID, false)
            call SetPlayerAbilityAvailable(p, RicardoT_ID, true)
        endif
        set p = null
    endfunction

    // Перемещение без коллизии (SetUnitX/Y), но только внутри арены/клетки (PathableCheck), как MoveUnit/PosUnit.
    //   03.12: бросок R через голову у края карты выкидывал врага за арену — он застревал там до конца раунда.
    //   Точка за границей — юнит остаётся на последней допустимой позиции.
    private function RicardoMove takes unit u, real x, real y returns nothing
        if PathableCheck(x, y) then
            call SetUnitX(u, x)
            call SetUnitY(u, y)
        endif
    endfunction

    // ==================== VENDETTA: метки на враге ====================
    private function RicardoF_ShortenCooldown takes unit hero, integer abilityId, real remaining returns nothing
        if remaining > RicardoF_CooldownCut then
            call BlzStartUnitAbilityCooldown(hero, abilityId, remaining - RicardoF_CooldownCut)
        elseif remaining > 0.0 then
            call BlzEndUnitAbilityCooldown(hero, abilityId)
        endif
    endfunction

    function RicardoF_OnMark takes unit hero returns nothing
        local integer i = 0
        local integer count = 0
        local integer abilityId
        local integer picked = 0
        local integer tAbility = RicardoT_ID
        local integer otherTAbility = RicardoT2_ID
        local integer heroHandle
        local real remaining
        local real pickedRemaining = 0.0
        local real now
        local real entryEnd
        if GetHeroLevel(hero) < RicardoF_CooldownLevel then
            return
        endif
        set heroHandle = GetHandleId(hero)
        if LoadInteger(RicardoTable, heroHandle, 9) != 0 then
            set tAbility = RicardoT2_ID
            set otherTAbility = RicardoT_ID
        endif
        loop
            exitwhen i == 6
            set abilityId = RicardoF_CooldownSlots[i]
            // Only the currently displayed T-slot ability participates in the draw.
            if abilityId == RicardoT_ID then
                set abilityId = tAbility
            endif
            set remaining = BlzGetUnitAbilityCooldownRemaining(hero, abilityId)
            if remaining > 0.0 then
                set count = count + 1
                if count == 1 or GetRandomInt(1, count) == 1 then
                    set picked = abilityId
                    set pickedRemaining = remaining
                endif
            endif
            set i = i + 1
        endloop
        if picked != 0 then
            call RicardoF_ShortenCooldown(hero, picked, pickedRemaining)
            if picked == tAbility then
                call RicardoF_ShortenCooldown(hero, otherTAbility, BlzGetUnitAbilityCooldownRemaining(hero, otherTAbility))
                // 03.12b: the T2 entry cooldown is just the F cooldown
                if BlzGetUnitAbilityCooldownRemaining(hero, RicardoF_ID) > 0.0 then
                    call RicardoF_ShortenCooldown(hero, RicardoF_ID, BlzGetUnitAbilityCooldownRemaining(hero, RicardoF_ID))
                endif
            endif
        endif
    endfunction

    // Бафф с цифрой = числу меток (RicardoVendettaBuff_IDs[marks]); остальные 9 сняты. marks 0 — сняты все.
    //   Наложение идёт даммиком (BuffUnit01): если бафф ещё «в полёте», лишний снимет следующий проход тика 9.
    private function RicardoVendetta_Icon takes unit td, integer marks returns nothing
        local integer i = 1
        loop
            exitwhen i > RicardoF_MaxMarks // 10
            if i != marks and GetUnitAbilityLevel(td, RicardoVendettaBuff_IDs[i]) > 0 then
                call UnitRemoveAbility(td, RicardoVendettaBuff_IDs[i])
            endif
            set i = i + 1
        endloop
        if marks > 0 and not IsUnitType(td, UNIT_TYPE_DEAD) and GetUnitAbilityLevel(td, RicardoVendettaBuff_IDs[marks]) == 0 then
            call BuffUnit01(null, td, RicardoVendettaSpell_IDs[marks], "cripple", 1) // только иконка
        endif
    endfunction

    // Знак над головой (RicardoTable 11): растёт со стаками, на 10 краснеет. Пересоздаётся, если его нет или враг сменил
    //   тип юнита (трансформация снимает прикреплённые эффекты — «бафф висит, а знака не видно»); тип — RicardoTable 15.
    private function RicardoVendetta_Visual takes unit td, integer marks returns nothing
        local integer h = GetHandleId(td)
        local effect e = LoadEffectHandle(RicardoTable, h, 11)
        if e != null and LoadInteger(RicardoTable, h, 15) != GetUnitTypeId(td) then
            call DestroyEffect(e)
            set e = null
        endif
        if e == null then
            set e = AddSpecialEffectTarget(RicardoVendetta_Model, td, "overhead")
            call SaveEffectHandle(RicardoTable, h, 11, e)
            call SaveInteger(RicardoTable, h, 15, GetUnitTypeId(td))
        endif
        call BlzSetSpecialEffectScale(e, RicardoVendetta_Scale + RicardoVendetta_ScaleStep*marks) // 0.6 + 0.06 за метку
        if marks >= RicardoF_MaxMarks then // 10
            call BlzSetSpecialEffectColor(e, 255, 70, 70)
        else
            call BlzSetSpecialEffectColor(e, 255, 255 - 12*marks, 255)
        endif
        set e = null
    endfunction

    // RicardoVendetta_Set: marks -> RicardoTable 2, бафф с цифрой (RicardoVendetta_Icon), знак над головой (RicardoVendetta_Visual);
    //   вспышка, звук монеты, всплывающий текст. Порог 10 (окно T2) проверяют вызывающие.
    function RicardoVendetta_Set takes unit td, integer marks returns nothing
        local integer h = GetHandleId(td)
        local texttag tag
        set marks = IMaxBJ(1, IMinBJ(RicardoF_MaxMarks, marks)) // 1..10
        call SaveInteger(RicardoTable, h, 2, marks)
        call RemoveSavedInteger(RicardoTable, h, 16)
        call GroupAddUnit(RicardoMarked, td)
        call RicardoVendetta_Icon(td, marks)
        call RicardoVendetta_Visual(td, marks)
        if marks >= RicardoF_MaxMarks then // 10
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_purple wave explosion.mdx", GetUnitX(td), GetUnitY(td), 0.0, 1.0, 0.5, 0.0))
        endif
        call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_mh_tx-ba-symh-hit11Purple_3.mdx", td, "chest"))
        call MakeSound("war3mapImported\\Hero_Ricardo_F1") // limbus-company-coin (E:\Download)
        set tag = CreateTextTag()
        call SetTextTagText(tag, "Vendetta " + I2S(marks), 0.020)
        call SetTextTagPosUnit(tag, td, 60.0)
        call SetTextTagColor(tag, 200, 80, 255, 255)
        call SetTextTagVelocity(tag, 0.0, 0.03)
        call SetTextTagPermanent(tag, false)
        call SetTextTagLifespan(tag, 1.2)
        call SetTextTagFadepoint(tag, 0.8)
        call RicardoTick_On(9)
        set tag = null
    endfunction

    // Все метки цели сгорают: T2 (все враги), конец раунда, TEST — стрелка вниз. Накопленный к метке урон тоже обнуляется.
    //   Юнит остаётся в RicardoMarked с 0 меток ещё 2 прохода тика 9: даммик мог наложить бафф уже после снятия
    //   (раньше такой бафф висел 600 с без знака над головой).
    private function RicardoVendetta_Clear takes unit td returns nothing
        local integer h = GetHandleId(td)
        local effect e = LoadEffectHandle(RicardoTable, h, 11)
        call SaveInteger(RicardoTable, h, 2, 0)
        call SaveReal(RicardoTable, h, 3, 0.0)
        call SaveInteger(RicardoTable, h, 16, 0)
        call RicardoVendetta_Icon(td, 0)
        if e != null then
            call DestroyEffect(e)
            call RemoveSavedHandle(RicardoTable, h, 11)
        endif
        call RicardoTick_On(9)
        set e = null
    endfunction

    // 03.12: смерть Рикардо — метки Vendetta сгорают у всех его врагов (если союзного живого Рикардо с F больше нет).
    function Ricardo_Death takes unit td returns nothing
        local integer i
        local unit u
        local player owner
        if GetUnitTypeId(td) != Ricardo_ID or IsUnitIllusion(td) then
            return
        endif
        set owner = GetOwningPlayer(td)
        set i = BlzGroupGetSize(RicardoHeroes) - 1
        loop
            exitwhen i < 0
            set u = BlzGroupUnitAt(RicardoHeroes, i)
            if u != td and not IsUnitType(u, UNIT_TYPE_DEAD) and GetUnitTypeId(u) != 0 and IsUnitAlly(u, owner) and GetUnitAbilityLevel(u, RicardoF_ID) > 0 then
                set u = null
                set owner = null
                return
            endif
            set i = i - 1
        endloop
        set i = BlzGroupGetSize(RicardoMarked) - 1
        loop
            exitwhen i < 0
            set u = BlzGroupUnitAt(RicardoMarked, i)
            if LoadInteger(RicardoTable, GetHandleId(u), 2) > 0 and IsUnitEnemy(u, owner) then
                call RicardoVendetta_Clear(u)
            endif
            set i = i - 1
        endloop
        set u = null
        set owner = null
    endfunction

    // Тик 9 (раз в 0.99 с): метки неснимаемые — бафф с цифрой, снятый диспелом / смертью, возвращается, лишние снимаются,
    //   знак над головой пересоздаётся после трансформации. 0 меток — 2 прохода чистки, затем юнит выходит из списка.
    //   Пустой список — тик выключается.
    private function RicardoVendetta_Loop takes nothing returns nothing
        local integer i
        local integer h
        local integer marks
        local unit u
        set RicardoVendetta_Timer = RicardoVendetta_Timer + 0.03
        if RicardoVendetta_Timer < RicardoVendetta_IconCheck then // 0.99
            return
        endif
        set RicardoVendetta_Timer = 0.0
        set i = BlzGroupGetSize(RicardoMarked) - 1
        if i < 0 then
            call RicardoTick_Off(9)
            return
        endif
        loop
            exitwhen i < 0
            set u = BlzGroupUnitAt(RicardoMarked, i)
            set h = GetHandleId(u)
            set marks = LoadInteger(RicardoTable, h, 2)
            if GetUnitTypeId(u) == 0 then
                call GroupRemoveUnit(RicardoMarked, u)
            elseif marks <= 0 then
                call RicardoVendetta_Icon(u, 0)
                if LoadInteger(RicardoTable, h, 16) >= 1 then
                    call RemoveSavedInteger(RicardoTable, h, 16)
                    call GroupRemoveUnit(RicardoMarked, u)
                else
                    call SaveInteger(RicardoTable, h, 16, 1)
                endif
            elseif not IsUnitType(u, UNIT_TYPE_DEAD) then
                call RicardoVendetta_Icon(u, marks)
                call RicardoVendetta_Visual(u, marks)
            endif
            set i = i - 1
        endloop
        set u = null
    endfunction

    // Конец раунда и TEST (стрелка вниз): метки сгорают у всех.
    private function RicardoVendetta_ClearAll takes nothing returns nothing
        local integer i = BlzGroupGetSize(RicardoMarked) - 1
        loop
            exitwhen i < 0
            call RicardoVendetta_Clear(BlzGroupUnitAt(RicardoMarked, i))
            set i = i - 1
        endloop
    endfunction

    // T2 (03.12): при ударе T2 метки сгорают у ВСЕХ врагов Рикардо, а не только у задетых —
    //   иначе враг с 10 метками держал T2 открытой и мог снова открыть её с любого урона.
    private function RicardoVendetta_ClearEnemies takes player owner returns nothing
        local integer i = BlzGroupGetSize(RicardoMarked) - 1
        local unit u
        loop
            exitwhen i < 0
            set u = BlzGroupUnitAt(RicardoMarked, i)
            if GetUnitTypeId(u) != 0 and IsUnitEnemy(u, owner) then
                call RicardoVendetta_Clear(u)
            endif
            set i = i - 1
        endloop
        set u = null
    endfunction

    // Damage Stats (03.12): доля урона от G-пассива (+2% за метку) идёт отдельной строкой «Payback [Tattoos: <скилл>]»,
    //   в скобках — что она усилила. Ключ варианта создаётся один раз (DamageSourceVariant кэширует).
    function Ricardo_TattooSource takes integer sourceId returns integer
        local integer base = DamageSourceBase(sourceId)
        if base == RicardoQ_ID then
            return DamageSourceVariant(RicardoG_ID, 1, "Tattoos: Q")
        elseif base == RicardoW_ID then
            return DamageSourceVariant(RicardoG_ID, 2, "Tattoos: W")
        elseif base == RicardoE_ID then
            return DamageSourceVariant(RicardoG_ID, 3, "Tattoos: E")
        elseif base == RicardoR_ID then
            return DamageSourceVariant(RicardoG_ID, 4, "Tattoos: R")
        elseif base == RicardoT_ID then
            return DamageSourceVariant(RicardoG_ID, 5, "Tattoos: T")
        elseif base == RicardoT2_ID then
            return DamageSourceVariant(RicardoG_ID, 6, "Tattoos: T2")
        elseif base == RicardoG_ID then
            return DamageSourceVariant(RicardoG_ID, 7, "Tattoos: G")
        elseif base == RicardoBleedSpell_ID then
            return DamageSourceVariant(RicardoG_ID, 8, "Tattoos: Bleed")
        endif
        return 0
    endfunction

    // ==================== BLEED: кровоток (как Murasame) ====================
    // Наложение — прямо в ударах Q W E R T T2 G (только с изученной R): RicardoTable 0 = 5 срабатываний, 1 = Рикардо,
    //   12 = 5 с до срабатывания, 17 = 10 с до конца, 13 = капли крови на враге; враг в RicardoBleeding, тик 11.
    // Тик 11: раз в 5 с урон по ТЕКУЩЕМУ уровню R наложившего (50/75/100/125/150 + Сила x 0.1/0.2/0.3/0.4/0.5), минус срабатывание.
    //   КОНЕЦ: 10 с прошло, 5 срабатываний прошло, враг умер или бафф B08A снят диспелом — бафф и капли снимаются.
    private function RicardoBleed_Loop takes nothing returns nothing
        local integer i = BlzGroupGetSize(RicardoBleeding) - 1
        local integer h
        local integer n
        local integer lvl
        local real t
        local unit u
        local unit src
        local effect e
        if i < 0 then
            call RicardoTick_Off(11)
            return
        endif
        loop
            exitwhen i < 0
            set u = BlzGroupUnitAt(RicardoBleeding, i)
            set h = GetHandleId(u)
            set n = LoadInteger(RicardoTable, h, 0)
            // Бафф пропал: диспел — только если его нет 0.3 с подряд (03.12: даммик BuffUnit01 накладывает его
            //   не мгновенно, и кровоток иногда обрывался раньше последнего срабатывания).
            if GetUnitTypeId(u) != 0 and GetUnitAbilityLevel(u, RicardoBleedBuff_ID) == 0 then
                call SaveInteger(RicardoTable, h, 14, LoadInteger(RicardoTable, h, 14) + 1)
            else
                call SaveInteger(RicardoTable, h, 14, 0)
            endif
            if GetUnitTypeId(u) == 0 or IsUnitType(u, UNIT_TYPE_DEAD) or GetWidgetLife(u) <= 0.405 or LoadInteger(RicardoTable, h, 14) >= 10 then
                set n = 0 // умер / диспел
            else
                set t = LoadReal(RicardoTable, h, 12) - 0.03
                if t <= 0.001 then
                    // СРАБАТЫВАНИЕ.
                    set t = RicardoBleed_Every // 5
                    set n = n - 1
                    call SaveInteger(RicardoTable, h, 0, n)
                    set src = LoadUnitHandle(RicardoTable, h, 1)
                    set lvl = GetUnitAbilityLevel(src, RicardoR_ID)
                    if src != null and GetUnitTypeId(src) != 0 and lvl > 0 then
                        call DamageSource(RicardoBleedSpell_ID)
                        call dmgphys(src, u, RicardoBleed_Flat + RicardoBleed_FlatStep*(lvl - 1) + GetHeroStr(src, true)*RicardoBleed_Str*lvl + Ricardo_HitPad) // 50 + 25/ур., Сила x 0.1 x ур.
                    endif
                    call DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\Other\\Stampede\\StampedeMissileDeath.mdl", u, "chest"))
                    call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_blood impact.mdx", u, "chest"))
                    set src = null
                endif
                call SaveReal(RicardoTable, h, 12, t)
                // 10 с прошло — конец, даже если срабатывания остались. Запас 0.06 с: последнее
                // пассивное срабатывание на 10-й секунде успевает пройти раньше конца.
                set t = LoadReal(RicardoTable, h, 17) - 0.03
                call SaveReal(RicardoTable, h, 17, t)
                if t <= -0.06 then
                    set n = 0
                endif
            endif
            if n <= 0 then
                // КОНЕЦ КРОВОТОКА.
                if GetUnitTypeId(u) != 0 then
                    call UnitRemoveAbility(u, RicardoBleedBuff_ID)
                endif
                set e = LoadEffectHandle(RicardoTable, h, 13)
                if e != null then
                    call DestroyEffect(e)
                    call RemoveSavedHandle(RicardoTable, h, 13)
                endif
                call RemoveSavedHandle(RicardoTable, h, 1)
                call RemoveSavedInteger(RicardoTable, h, 14)
                call RemoveSavedReal(RicardoTable, h, 17)
                call SaveInteger(RicardoTable, h, 0, 0)
                call GroupRemoveUnit(RicardoBleeding, u)
            endif
            set i = i - 1
        endloop
        set u = null
        set src = null
        set e = null
    endfunction

    // CastCheck (02.12): враг с кровотоком кастует способность или предмет — срабатывание сразу
    //   (ставим «до срабатывания» = 0, тик 11 бьёт в ближайшие 0.03 с и снова отсчитывает 5 с). Без кастов — само раз в 5 с.
    function Ricardo_OnCast takes unit caster returns nothing
        local integer h = GetHandleId(caster)
        if LoadInteger(RicardoTable, h, 0) > 0 and GetUnitAbilityLevel(caster, RicardoBleedBuff_ID) > 0 and IsUnitInGroup(caster, RicardoBleeding) then
            call SaveReal(RicardoTable, h, 12, 0.0)
        endif
    endfunction

    // ==================== BGM-бафф (30 с, пока играет BGM) ====================
    // 03.12b: -stopmusic (WOS_HeroMusicOff, Systems1) - the soundtrack is muted only for that player (local volume, no desync).
    function RicardoMusic_ApplyVolume takes nothing returns nothing
        local integer vol = 127
        if RicardoMusic == null then
            return
        endif
        if WOS_HeroMusicOff[GetPlayerId(GetLocalPlayer())] then
            set vol = 0
        endif
        call SetSoundVolume(RicardoMusic, vol)
    endfunction

    // RicardoRage_Start: +20 реген HP, +10 Сила/Ловкость/Разум, скорость 522 (держится каждый тик).
    // Loop: по истечении RicardoRage_Time — всё снимается, скорость возвращается к стандартной.
    private struct RicardoRage
        private static integer array m_RicardoRage
        private static integer MUI_RicardoRage = -1
        unit c
        real r
        effect e
        static method RicardoRage_Loop takes boolean roundEnded returns nothing
            local thistype this
            local integer i = 0
            loop
                exitwhen i > MUI_RicardoRage
                set this = m_RicardoRage[i]
                set r = RoundReal(r + 0.03, 2)
                if not roundEnded and r < RicardoRage_Time and GetUnitTypeId(c) != 0 then
                    // Таймер бафа над панелью героя (03.12; WUI сам рисует не чаще раза в 0.10 с).
                    call WUI_HeroProgress(c, RicardoT_ID, "Soundtrack", RicardoRage_Time - r, RicardoRage_Time, true) // 30
                    // 03.12b: скорость 522 раньше не применялась (только сброс в конце) — держим базу каждый тик
                    if GetUnitMoveSpeed(c) < RicardoRage_MoveSpeed then
                        call SetUnitMoveSpeed(c, RicardoRage_MoveSpeed)
                    endif
                endif
                if roundEnded or r >= RicardoRage_Time or GetUnitTypeId(c) == 0 then
                    // КОНЕЦ: бонусы сняты.
                    if GetUnitTypeId(c) != 0 then
                        call WUI_HeroProgress(c, RicardoT_ID, "Soundtrack", 0.0, 0.0, true)
                        call AddHpRegen(c, RicardoRage_Regen, false) // 40
                        call AddSpellLevel(c, 'A01C', 20, false)
                        call SetHeroStr(c, GetHeroStr(c, false) - RicardoRage_Stats, true) // 20
                        call SetHeroAgi(c, GetHeroAgi(c, false) - RicardoRage_Stats, true)
                        call SetHeroInt(c, GetHeroInt(c, false) - RicardoRage_Stats, true)
                        call SetUnitMoveSpeed(c, GetUnitDefaultMoveSpeed(c))
                    endif
                    call DestroyEffect(e)
                    set c = null
                    set e = null 
                    set m_RicardoRage[i] = m_RicardoRage[MUI_RicardoRage]
                    set MUI_RicardoRage = MUI_RicardoRage - 1
                    set i = i - 1
                    if MUI_RicardoRage == -1 then
                        call RicardoTick_Off(10)
                    endif
                    call this.destroy()
                endif
                set i = i + 1
            endloop
        endmethod

        static method RicardoRage_Start takes unit NewC returns nothing
            local thistype this = thistype.create()
            set MUI_RicardoRage = MUI_RicardoRage + 1
            set m_RicardoRage[MUI_RicardoRage] = this
            set c = NewC
            set r = 0.0
            call AddSpellLevel(c, 'A01C', 20, true)
            call AddHpRegen(c, RicardoRage_Regen, true) // 40
            call SetHeroStr(c, GetHeroStr(c, false) + RicardoRage_Stats, true) // 20
            call SetHeroAgi(c, GetHeroAgi(c, false) + RicardoRage_Stats, true)
            call SetHeroInt(c, GetHeroInt(c, false) + RicardoRage_Stats, true)
            call SetUnitMoveSpeed(c, RicardoRage_MoveSpeed) // 522
            set e =AddSpecialEffectTarget("war3mapImported\\wos_1baise_4p1.mdx",c,"origin")
            if MUI_RicardoRage == 0 then
                call RicardoTick_On(10)
            endif
        endmethod
    endstruct

    // ==================== T-пассив: окно T2 (до захвата T2 или конца раунда) ====================
    // RicardoVengeance_Start: КД T -20 с, кнопка T2 вместо T, бафф B08D, музыка.
    // Захват и конец раунда возвращают кнопку T. Промах оставляет окно T2 открытым.
    struct RicardoVengeance
        private static integer array m_RicardoVengeance
        private static integer MUI_RicardoVengeance = -1
        unit c
        real r
        real bt // до проверки иконки B08D
        boolean closed
        boolean activationVoice

        static method RicardoVengeance_Loop takes boolean roundEnded returns nothing
            local thistype this
            local integer i = 0
            loop
                exitwhen i > MUI_RicardoVengeance
                set this = m_RicardoVengeance[i]
                if roundEnded or closed or GetUnitTypeId(c) == 0 then
                    if GetUnitTypeId(c) != 0 then
                        call Ricardo_ShowT2(c, false)
                        call UnitRemoveAbility(c, 'B08D')
                    endif
                    call RemoveSavedInteger(RicardoTable, GetHandleId(c), 9)
                    set c = null
                    set m_RicardoVengeance[i] = m_RicardoVengeance[MUI_RicardoVengeance]
                    set MUI_RicardoVengeance = MUI_RicardoVengeance - 1
                    set i = i - 1
                    if MUI_RicardoVengeance == -1 then
                        call RicardoTick_Off(8)
                    endif
                    call this.destroy()
                else
                    set r = RoundReal(r + 0.03, 2)
                    if activationVoice and r == RicardoActivationVoiceDelay then
                        set RicardoActivationVoiceEnd = TimerGetElapsed(RicardoClock) + RicardoActivationVoiceDuration
                        call MakeSound("war3mapImported\\Hero_Ricardo_T2_9")
                    endif
                    set bt = RoundReal(bt - 0.03, 2)
                    if bt <= 0.0 then
                        set bt = RicardoT_BuffCheck
                        if GetUnitAbilityLevel(c, 'B08D') == 0 and not IsUnitType(c, UNIT_TYPE_DEAD) then
                            call BuffUnit01(c, c, RicardoVengeanceSpell_ID, "bloodlust", 1)
                        endif
                    endif
                endif
                set i = i + 1
            endloop
        endmethod

        static method RicardoVengeance_Start takes unit NewC returns nothing
            local thistype this
            local integer h = GetHandleId(NewC)
            local real cd
            local real now = TimerGetElapsed(RicardoClock)
            static if not LIBRARY_TestHeroAdapter then
                if CondArena != 1 then
                    return
                endif
            endif
            if GetUnitAbilityLevel(NewC, RicardoT_ID) == 0 or GetUnitTypeId(NewC) == 0 or IsUnitType(NewC, UNIT_TYPE_DEAD) or GetWidgetLife(NewC) <= 0.405 or BlzGetUnitAbilityCooldownRemaining(NewC, RicardoF_ID) > 0.0 then
                return
            endif
            // 03.12c: окно T2 ещё открыто (T2 не использована), а 10 меток набраны заново и КД F прошёл —
            //   режим музыки запускается снова (КД F, BGM + Rage), окно остаётся тем же.
            if LoadInteger(RicardoTable, h, 9) != 0 then
                call PassiveCD_Start(NewC, RicardoF_ID, RicardoT2_EntryCooldown)
                call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_JY-Shio_Super_Saiyan_JN_Zi.mdx", NewC, "origin"))
                if RicardoMusicEnd <= now and RicardoActivationVoiceEnd <= now then
                    set this = LoadInteger(RicardoTable, h, 9)
                    set this.r = 0.0
                    set this.activationVoice = true
                    set RicardoMusicEnd = now + RicardoMusicDuration
                    set RicardoActivationVoiceEnd = now + RicardoActivationVoiceDelay
                    if RicardoMusic == null then
                        set RicardoMusic = CreateSound("war3mapImported\\Hero_Ricardo_Music1.mp3", false, false, false, 10, 10, "DefaultEAXON")
                    endif
                    call RicardoMusic_ApplyVolume()
                    call StartSound(RicardoMusic)
                    call RicardoRage.RicardoRage_Start(NewC)
                    call MakeSound("war3mapImported\\Hero_Ricardo_T2_1")
                endif
                return
            endif
            // 03.12: окно открыто -> пассивка F уходит в КД 40 с (видно на кнопке F); таймер входа = тот же КД
            call PassiveCD_Start(NewC, RicardoF_ID, RicardoT2_EntryCooldown) // 03.12b: КД входа = только КД F
            set cd = BlzGetUnitAbilityCooldownRemaining(NewC, RicardoT_ID)
            if cd > 0.0 then
                call BlzStartUnitAbilityCooldown(NewC, RicardoT_ID, RMaxBJ(0.01, cd - RicardoT_CooldownCut)) // 20
            endif
            set this = thistype.create()
            set MUI_RicardoVengeance = MUI_RicardoVengeance + 1
            set m_RicardoVengeance[MUI_RicardoVengeance] = this
            set c = NewC
            set r = 0.0
            set bt = RicardoT_BuffCheck
            set closed = false
            set activationVoice = RicardoMusicEnd <= now and RicardoActivationVoiceEnd <= now
            call SaveInteger(RicardoTable, h, 9, this)
            call Ricardo_ShowT2(NewC, true)
            call BuffUnit01(NewC, NewC, RicardoVengeanceSpell_ID, "bloodlust", 1)
            call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_JY-Shio_Super_Saiyan_JN_Zi.mdx", NewC, "origin"))
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_purple wave explosion.mdx", GetUnitX(NewC), GetUnitY(NewC), 0.0, 1.0, 0.6, 0.0))
            // Повторный вход в T2 не перезапускает звук предыдущей активации.
            if activationVoice then
                set RicardoMusicEnd = now + RicardoMusicDuration
                set RicardoActivationVoiceEnd = now + RicardoActivationVoiceDelay
                if RicardoMusic == null then
                    set RicardoMusic = CreateSound("war3mapImported\\Hero_Ricardo_Music1.mp3", false, false, false, 10, 10, "DefaultEAXON")
                endif
                call RicardoMusic_ApplyVolume() // 127 (30 с, -10 LUFS); 0 у игроков с -stopmusic
                call StartSound(RicardoMusic)
                call RicardoRage.RicardoRage_Start(NewC) // бафф на время BGM
                call MakeSound("war3mapImported\\Hero_Ricardo_T2_1")
            endif
            if MUI_RicardoVengeance == 0 then
                call RicardoTick_On(8)
            endif
        endmethod
    endstruct

    // ==================== Q: Punching ====================
    // КАК РАБОТАЕТ Q:
    //   Start  рывок к цели (до Ricardo_Contact), герой «в касте».
    //   Loop   касание -> анимация spell one; 4 удара на 0.27 / 0.45 / 1.05 / 1.32 (жёлтая дуга + фиолетовая вспышка),
    //          последний удар — Bleed (с изученной R); КОНЕЦ на 1.44 (или цель умерла / убежала).
    private struct RicardoQ
        private static integer array m_RicardoQ
        private static integer MUI_RicardoQ = -1
        unit c
        unit td
        integer phase // 0 рывок, 1 удары
        real r // прошло (в фазе)
        real dmg // урон одного удара
        real dashMax // 09.12: лимит погони (GearChaseTime)

        static method RicardoQ_Loop takes nothing returns nothing
            local thistype this
            local integer i = 0
            local boolean finish
            local real x
            local real y
            local real angle
            local real dist
            loop
                exitwhen i > MUI_RicardoQ
                set this = m_RicardoQ[i]
                set finish = GetUnitTypeId(c) == 0 or IsUnitType(c, UNIT_TYPE_DEAD) or GetWidgetLife(c) <= 0.405 or GetUnitTypeId(td) == 0 or IsUnitType(td, UNIT_TYPE_DEAD) or GetWidgetLife(td) <= 0.405
                if not finish then
                    set r = RoundReal(r + 0.03, 2)
                    // РЫВОК К ЦЕЛИ (и в фазе ударов цель держим перед собой).
                    set dist = SR2(c, td)
                    set angle = GAngle(c, td)
                    call SetUnitFacing(c, angle*bj_RADTODEG)
                    if dist > Ricardo_Contact then // 130
                        call MoveUnit(c, RMinBJ(Ricardo_DashSpeed*0.03, dist - Ricardo_Contact + 1.0), angle) // 2000
                    endif
                    if phase == 0 then
                        if SR2(c, td) <= Ricardo_Contact + 1.0 then
                            set phase = 1
                            set r = 0.0
                            call SetUnitTimeScale(c, 1.30)
                            call SetUnitAnimationByIndex(c, 10) // spell one
                            // Серия ударов Q (3 удара: 0 / 0.45 / 1.05 от начала файла) — с касания, под удары 0.45 / 1.05.
                            call MakeSound("war3mapImported\\Hero_Ricardo_Q1")
                        elseif r >= dashMax then // 0.6 (09.12: + запас погони)
                            set finish = true
                        endif
                    else
                        // УДАРЫ.
                        if r == 0.27 or r == 0.45 or r == 1.05 or r == 1.32 then
                            if SpellBool(td) then
                                call DamageSource(RicardoQ_ID)
                                call dmgphys(c, td, dmg + Ricardo_HitPad)
                            endif
                            set angle = GAngle(c, td)
                            set x = GetUnitX(c) + 60.0*Cos(angle)
                            set y = GetUnitY(c) + 60.0*Sin(angle)
                            if r == 0.27 then
                                call DestroyEffect(AddSpecialEffectTarget(RicardoQ_HandModel, c, "hand left"))
                            elseif r == 1.05 then
                                call DestroyEffect(AddSpecialEffectTarget(RicardoQ_HandModel, c, "hand right"))
                            endif
                            call StunUnit(c, td, 0.2)
                            call SetAnim(td, 0.03, "death")
                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_az_hitheavy.mdx", x, y, angle*bj_RADTODEG, 0.5, 1.45, 55))
                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_BDEF (124)2.mdx", x, y, GetRandomReal(0, 359), 0.5, 1.5, 45))
                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_acg_bbb.mdx", x, y, angle*bj_RADTODEG, 1.85, 0.85, 115))
                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_mh_tx-ba-symh-hit11Purple_3.mdx", x, y, angle, 1, 1, 100))
                            call DecorRemove(c, GetUnitX(td), GetUnitY(td), 150.0, RicardoQ_Decor) // RicardoQ_Decor = 15
                            if r == 1.32 then
                                // BLEED (только с изученной R): 5 срабатываний за 10 с, повтор — заново. Иммунитет к дебаффам (BuffUnit01 = 0) — нет.
                                if GetUnitAbilityLevel(c, RicardoR_ID) > 0 and SpellBool(td) and IsUnitEnemy(td, GetOwningPlayer(c)) then
                                    if BuffUnit01(c, td, RicardoBleedSpell_ID, "cripple", 1) > 0.0 then
                                        call SaveInteger(RicardoTable, GetHandleId(td), 0, RicardoBleed_Ticks) // 5
                                        call SaveUnitHandle(RicardoTable, GetHandleId(td), 1, c)
                                        call SaveReal(RicardoTable, GetHandleId(td), 12, RicardoBleed_Every) // 5
                                        call SaveReal(RicardoTable, GetHandleId(td), 17, RicardoBleed_Duration) // 10
                                        if LoadEffectHandle(RicardoTable, GetHandleId(td), 13) == null then
                                            call SaveEffectHandle(RicardoTable, GetHandleId(td), 13, AddSpecialEffectTarget("war3mapImported\\wos_blood impact.mdx", td, "origin"))
                                        endif
                                        call GroupAddUnit(RicardoBleeding, td)
                                        call RicardoTick_On(11)
                                        call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_blood impact.mdx", td, "chest"))
                                        call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_0718.mdx", td, "chest"))
                                    endif
                                endif
                                call MakeSound("war3mapImported\\Hero_Ricardo_Q4")
                            else
                                call MakeSound("war3mapImported\\Hero_Ricardo_Q" + I2S(GetRandomInt(2, 3)))
                            endif
                        endif
                        if r >= 1.44 then
                            set finish = true
                        endif
                    endif
                endif
                if finish then
                    // КОНЕЦ.
                    if phase == 0 then
                        call GearChaseWhiff(c, RicardoQ_ID)
                    endif
                    call GearChaseEnd(c)
                    call StopSpellUnit2(c)
                    set c = null
                    set td = null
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
            set td = NewU
            set phase = 0
            set r = 0.0
            set dmg = (RicardoQ_Flat + GetHeroStr(c, true)*(RicardoQ_StrBase + RicardoQ_StrStep*(lvl - 1)))/RicardoQ_Hits // (125 + Сила x 1/2/3/4/5) / 4
            set dashMax = GearChaseTime(c, td, Ricardo_DashTime, 0.0, Ricardo_DashSpeed*0.03)
            call GearChaseBegin(c) // 09.12: бафф рывка держится и во время ударов
            call StartSpellUnit2(c)
            call VisionTimed(GetOwningPlayer(c), GetUnitX(td), GetUnitY(td), 400.0, 2.0)
            call SetUnitAnimationByIndex(c, 11) // spell one
            call DestroyEffect(AddSpecialEffectTarget(RicardoQ_HandModel, c, "hand left"))
            if MUI_RicardoQ == 0 then
                call RicardoTick_On(1)
            endif
        endmethod
    endstruct

    // ==================== W: Kicking ====================
    // КАК РАБОТАЕТ W (руление как Toji Q2):
    //   Start  по точке/юниту (как Tsuna Q): рывок к точке каста (до 1000, 90 за тик, анимация 11); первый враг в радиусе 180 — цель,
    //          пинки начинаются только после касания; никого не задел — W заканчивается без ударов.
    //          ПКМ во время W (свой триггер down/up/move, только пока идёт W) поворачивает рывок и толчок;
    //          зажатая ПКМ ведёт направление за курсором. Звук: рывок — W2, серия ударов W1 — с касания (+0.15).
    //   Loop   касание -> spell two; цель в ПАУЗЕ до третьего пинка, держится спереди на 110 и толкается вперёд (по клику мыши);
    //          пинки на 0.21 / 0.57 / 0.9; третий — сильный: отброс 350 за 0.3 с, замедление 30% на 2 с,
    //          Bleed (с изученной R), новый эффект KickFinisher; КОНЕЦ на 1.14.
    private struct RicardoW
        private static integer array m_RicardoW
        private static integer MUI_RicardoW = -1
        unit c
        unit td
        integer phase // -1 рывок вперёд (поиск), 0 рывок к цели (старый таргет), 1 пинки
        real r
        effect e
        effect e2
        real dmg // урон одного пинка
        boolean held // цель толкается (SpellBool на касании)
        real fa // направление рывка/толчка (рад)
        real fd // пройдено в поиске
        real mx // последний клик мыши
        real my

        // ПКМ во время W (обработчик события триггера): клик и движение мыши с зажатой ПКМ пишут точку в MouseX/MouseY
        // (клик по UI = 0,0 — мимо).
        static method RicardoW_MouseEvent takes nothing returns boolean
            local integer pid = GetPlayerId(GetTriggerPlayer())
            local eventid ev = GetTriggerEventId()
            local real x = BlzGetTriggerPlayerMouseX()
            local real y = BlzGetTriggerPlayerMouseY()
            if ev == EVENT_PLAYER_MOUSE_UP then
                if BlzGetTriggerPlayerMouseButton() == MOUSE_BUTTON_TYPE_RIGHT then
                    set RicardoW_Rmb[pid] = false
                endif
            elseif ev == EVENT_PLAYER_MOUSE_DOWN then
                if BlzGetTriggerPlayerMouseButton() == MOUSE_BUTTON_TYPE_RIGHT then
                    set RicardoW_Rmb[pid] = true
                    if x != 0.0 or y != 0.0 then
                        call SetMouseX(GetTriggerPlayer(), x)
                        call SetMouseY(GetTriggerPlayer(), y)
                    endif
                endif
            elseif RicardoW_Rmb[pid] and (x != 0.0 or y != 0.0) then
                call SetMouseX(GetTriggerPlayer(), x)
                call SetMouseY(GetTriggerPlayer(), y)
            endif
            set ev = null
            return false
        endmethod

        // 2026-12-02: тот же ПКМ-триггер для рывка T2 (счётчик общий с W).
        static method RicardoW_MouseAcquire takes player p returns nothing
            local integer pid = GetPlayerId(p)
            set RicardoW_MouseUsers[pid] = RicardoW_MouseUsers[pid] + 1
            if RicardoW_MouseTrig[pid] == null then
                set RicardoW_Rmb[pid] = false
                set RicardoW_MouseTrig[pid] = CreateTrigger()
                call TriggerRegisterPlayerEvent(RicardoW_MouseTrig[pid], p, EVENT_PLAYER_MOUSE_DOWN)
                call TriggerRegisterPlayerEvent(RicardoW_MouseTrig[pid], p, EVENT_PLAYER_MOUSE_UP)
                call TriggerRegisterPlayerEvent(RicardoW_MouseTrig[pid], p, EVENT_PLAYER_MOUSE_MOVE)
                call TriggerAddCondition(RicardoW_MouseTrig[pid], Condition(function thistype.RicardoW_MouseEvent))
            endif
        endmethod

        static method RicardoW_MouseRelease takes player p returns nothing
            local integer pid = GetPlayerId(p)
            set RicardoW_MouseUsers[pid] = RicardoW_MouseUsers[pid] - 1
            if RicardoW_MouseUsers[pid] <= 0 and RicardoW_MouseTrig[pid] != null then
                set RicardoW_MouseUsers[pid] = 0
                set RicardoW_Rmb[pid] = false
                call DestroyTrigger(RicardoW_MouseTrig[pid])
                set RicardoW_MouseTrig[pid] = null
            endif
        endmethod

        static method RicardoW_Loop takes nothing returns nothing
            local thistype this
            local integer i = 0
            local integer k
            local integer pid
            local boolean finish
            local player p
            local unit t
            local real x
            local real y
            local real d
            local real bd
            local real dist
            local real ang
            loop
                exitwhen i > MUI_RicardoW
                set this = m_RicardoW[i]
                set p = GetOwningPlayer(c)
                set finish = GetUnitTypeId(c) == 0 or IsUnitType(c, UNIT_TYPE_DEAD) or GetWidgetLife(c) <= 0.405
                if not finish and phase >= 0 then
                    set finish = GetUnitTypeId(td) == 0 or IsUnitType(td, UNIT_TYPE_DEAD) or GetWidgetLife(td) <= 0.405
                endif
                if not finish then
                    set r = RoundReal(r + 0.03, 2)
                    if phase == -1 then
                        // РЫВОК ВПЕРЁД: первый враг на пути становится целью.
                        // ПКМ: новый клик / зажатая ПКМ -> новое направление (точка дальше 50 от Рикардо).
                        if GetMouseX(p) != mx or GetMouseY(p) != my then
                            set mx = GetMouseX(p)
                            set my = GetMouseY(p)
                            if SR3(c, mx, my) > 50.0 then
                                set fa = GAngle2(c, mx, my)
                            endif
                        endif
                        call SetUnitFacing(c, fa*bj_RADTODEG)
                        set k = 0
                        loop
                            // ПОИСК: ближайший враг в радиусе RicardoW_Catch (180) от Рикардо.
                            set td = null
                            set bd = RicardoW_Catch + 1.0
                            call GroupEnumUnitsInRange(RicardoGroup, GetUnitX(c), GetUnitY(c), RicardoW_Catch, NoDecor_Cond) // 180
                            loop
                                set t = FirstOfGroup(RicardoGroup)
                                exitwhen t == null
                                call GroupRemoveUnit(RicardoGroup, t)
                                if SpellBool(t) and IsUnitEnemy(t, p) then
                                    set d = SR2(c, t)
                                    if d < bd then
                                        set bd = d
                                        set td = t
                                    endif
                                endif
                            endloop
                            exitwhen td != null or k == 1
                            // Никого — шаг рывка и поиск ещё раз.
                            set x = GetUnitX(c) + RicardoW_DashStep*Cos(fa) // 90
                            set y = GetUnitY(c) + RicardoW_DashStep*Sin(fa)
                            set fd = fd + RicardoW_DashStep
                            if fd > RicardoW_Range or not PathableCheck(x, y) then // 1000
                                set finish = true
                            else
                                call RicardoMove(c, x, y)
                            endif
                            exitwhen finish
                            set k = 1
                        endloop
                        if td != null and not finish then
                            // КАСАНИЕ: цель спереди, мышь сброшена на цель (клик до этого не крутит).
                            set phase = 1
                            set r = 0.0
                            set held = SpellBool(td)
                            set fa = GAngle(c, td)
                            set mx = GetUnitX(td)
                            set my = GetUnitY(td)
                            call SetMouseX(p, mx)
                            call SetMouseY(p, my)
                            call SetUnitTimeScale(c, 1)
                            call SetUnitAnimationByIndex(c, 9)
                            call VisionTimed(p, GetUnitX(td), GetUnitY(td), 400.0, 2.0)
                            if held then
                                // 08.12: вместо паузы — стан до первого пинка (0.21), дальше стан на каждом пинке.
                                call StunUnit(c, td, RicardoW_ContactStun) // 0.3
                            endif
                        endif
                    elseif phase == 0 then
                        // РЫВОК К ЦЕЛИ (если W прожата по цели).
                        set dist = SR2(c, td)
                        set ang = GAngle(c, td)
                        call SetUnitFacing(c, ang*bj_RADTODEG)
                        if dist > Ricardo_Contact then // 130
                            call MoveUnit(c, RMinBJ(Ricardo_DashSpeed*0.03, dist - Ricardo_Contact + 1.0), ang) // 2000
                        endif
                        if SR2(c, td) <= Ricardo_Contact + 1.0 then
                            // КАСАНИЕ: цель спереди, мышь сброшена на цель.
                            set phase = 1
                            set r = 0.0
                            set held = SpellBool(td)
                            set fa = GAngle(c, td)
                            set mx = GetUnitX(td)
                            set my = GetUnitY(td)
                            call SetMouseX(p, mx)
                            call SetMouseY(p, my)
                            call SetUnitTimeScale(c, 1)
                            call SetUnitAnimationByIndex(c, 9)
                            call VisionTimed(p, GetUnitX(td), GetUnitY(td), 400.0, 2.0)
                            if held then
                                // 08.12: вместо паузы — стан до первого пинка (0.21), дальше стан на каждом пинке.
                                call StunUnit(c, td, RicardoW_ContactStun) // 0.3
                            endif
                        elseif r >= Ricardo_DashTime then // 0.6
                            set finish = true
                        endif
                    else
                        // ТОЛЧОК: цель спереди на RicardoW_Hold (110), едет по направлению клика.
                        if r < 0.9 then
                            if GetMouseX(p) != mx or GetMouseY(p) != my then
                                set mx = GetMouseX(p)
                                set my = GetMouseY(p)
                                if SR3(c, mx, my) > 50.0 then
                                    set fa = GAngle2(c, mx, my)
                                endif
                            endif
                            call SetUnitFacing(c, fa*bj_RADTODEG)
                            if held then
                                call MoveUnit(td, RicardoW_Move, fa) // 7 за тик
                                call PosUnit(c, GetUnitX(td) - RicardoW_Hold*Cos(fa), GetUnitY(td) - RicardoW_Hold*Sin(fa))
                            else
                                // цель не толкается — Рикардо догоняет её
                                set dist = SR2(c, td)
                                set ang = GAngle(c, td)
                                call SetUnitFacing(c, ang*bj_RADTODEG)
                                if dist > Ricardo_Contact then // 130
                                    call MoveUnit(c, RMinBJ(Ricardo_DashSpeed*0.03, dist - Ricardo_Contact + 1.0), ang) // 2000
                                endif
                            endif
                        endif
                        if r == 0.3 or r == 0.69 then
                            call SetUnitAnimationByIndex(c, 9)
                        endif
                        if r == RicardoW_SeqAt then
                            // Серия ударов W (3 удара: 0 / 0.40 / 0.85 от начала файла) — под пинки 0.21 / 0.57 / 0.9.
                            call MakeSound("war3mapImported\\Hero_Ricardo_W1")
                        endif
                        // ПИНКИ.
                        if r == 0.21 or r == 0.57 or r == 0.9 then
                            set x = GetUnitX(td)
                            set y = GetUnitY(td)
                            call SetUnitTimeScale(c, 0.5)
                            if held and r < 0.9 then
                                call MoveUnit(td, RicardoW_Nudge, fa) // 35
                                call PosUnit(c, GetUnitX(td) - RicardoW_Hold*Cos(fa), GetUnitY(td) - RicardoW_Hold*Sin(fa))
                            endif
                            if SpellBool(td) then
                                call DamageSource(RicardoW_ID)
                                call dmgphys(c, td, dmg + Ricardo_HitPad)
                            endif
                            // 08.12: стан на каждом пинке (0.4 перекрывает окна 0.21->0.57->0.9).
                            if held and SpellBool(td) then
                                call StunUnit(c, td, RicardoW_KickStun) // 0.4
                            endif
                            call DecorRemove(c, x, y, 150.0, RicardoW_Decor) // RicardoW_Decor = 15
                            call EffectSpawn2("war3mapImported\\wos_FateT8.mdx", x + 150*Cos(fa), y + 150*Sin(fa), fa*bj_RADTODEG, 1.0, 0.85, 75.0, 0.3)
                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_az_hitheavy.mdx", x, y, fa*bj_RADTODEG, 0.5, 2.45, 55))
                            //call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_VFX_DarkSlash.mdx", td, "chest"))
                            call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_0718.mdx", td, "chest"))
                            call DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\Other\\Stampede\\StampedeMissileDeath.mdl", td, "chest"))
                            if r == 0.9 then
                                // ТРЕТИЙ — СИЛЬНЫЙ ПИНОК: отброс дальше + замедление + Bleed.
                                call DestroyEffect(EffectSpawn("war3mapImported\\wos_zz-fire-ore-hit1-zihei.mdx", x, y, fa*bj_RADTODEG, 1.2, 1.1, 60.0))
                                call DestroyEffect(EffectSpawn("war3mapImported\\wos_az_hitheavy.mdx", x, y, fa*bj_RADTODEG, 0.5, 1.45, 55))
                                call DestroyEffect(EffectSpawn("war3mapImported\\wos_BDEF (124)2.mdx", x, y, GetRandomReal(0, 359), 0.5, 1.5, 45))
                                call DestroyEffect(EffectSpawn("war3mapImported\\wos_YC_CrossFlashred.mdx", x + 25*Cos(fa), y + 25*Sin(fa), 1, 1.15, 1.475, 125))
                                call DestroyEffect(EffectSpawn("war3mapImported\\wos_cf2.mdx", x + 25*Cos(fa), y + 25*Sin(fa), 1, 1., 1.475, 1))
                                if SpellBool(td) then
                                    call MUE(td, RicardoW_Push, 0.3, fa) // RicardoW_Push = 350
                                    call SlowUnit(c, td, RicardoW_SlowPercent, RicardoW_SlowTime) // 30%, 2 с
                                endif
                                // BLEED (только с изученной R): 5 срабатываний за 10 с, повтор — заново. Иммунитет к дебаффам (BuffUnit01 = 0) — нет.
                                if GetUnitAbilityLevel(c, RicardoR_ID) > 0 and SpellBool(td) and IsUnitEnemy(td, p) then
                                    if BuffUnit01(c, td, RicardoBleedSpell_ID, "cripple", 1) > 0.0 then
                                        call SaveInteger(RicardoTable, GetHandleId(td), 0, RicardoBleed_Ticks) // 5
                                        call SaveUnitHandle(RicardoTable, GetHandleId(td), 1, c)
                                        call SaveReal(RicardoTable, GetHandleId(td), 12, RicardoBleed_Every) // 5
                                        call SaveReal(RicardoTable, GetHandleId(td), 17, RicardoBleed_Duration) // 10
                                        if LoadEffectHandle(RicardoTable, GetHandleId(td), 13) == null then
                                            call SaveEffectHandle(RicardoTable, GetHandleId(td), 13, AddSpecialEffectTarget("war3mapImported\\wos_blood impact.mdx", td, "origin"))
                                        endif
                                        call GroupAddUnit(RicardoBleeding, td)
                                        call RicardoTick_On(11)
                                        call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_blood impact.mdx", td, "chest"))
                                    endif
                                endif
                                call MakeSound("war3mapImported\\Hero_Ricardo_W4")
                            else
                                call MakeSound("war3mapImported\\Hero_Ricardo_W3")
                            endif
                        endif
                        if r >= 1.14 then
                            set finish = true
                        endif
                    endif
                endif
                if finish then
                    // КОНЕЦ: триггер мыши игрока снимается, когда его последняя W закончилась.
                    set pid = GetPlayerId(p)
                    set RicardoW_MouseUsers[pid] = RicardoW_MouseUsers[pid] - 1
                    if RicardoW_MouseUsers[pid] <= 0 and RicardoW_MouseTrig[pid] != null then
                        set RicardoW_MouseUsers[pid] = 0
                        set RicardoW_Rmb[pid] = false
                        call DestroyTrigger(RicardoW_MouseTrig[pid])
                        set RicardoW_MouseTrig[pid] = null
                    endif
                    call DestroyEffect(e)
                    call DestroyEffect(e2)
                    call StopSpellUnit2(c)
                    set c = null
                    set td = null
                    set e = null
                    set e2 = null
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
            set p = null
            set t = null
        endmethod

        static method RicardoW_Start takes unit NewC, unit NewU returns nothing
            local thistype this = thistype.create()
            local integer lvl = IMaxBJ(1, GetUnitAbilityLevel(NewC, RicardoW_ID))
            local player p = GetOwningPlayer(NewC)
            local integer pid = GetPlayerId(p)
            set MUI_RicardoW = MUI_RicardoW + 1
            set m_RicardoW[MUI_RicardoW] = this
            set c = NewC
            set td = null // цель = первый враг на пути (как Tsuna Q), даже если W прожата по юниту
            set phase = -1
            set r = 0.0
            set held = false
            set fd = 0.0
            // Направление — на точку/юнит каста (событие каста ещё активно: зовётся из CastCheck).
            if NewU != null then
                set mx = GetUnitX(NewU)
                set my = GetUnitY(NewU)
            else
                set mx = GetSpellTargetX()
                set my = GetSpellTargetY()
            endif
            if SR3(c, mx, my) > 10.0 then
                set fa = GAngle2(c, mx, my)
            else
                set fa = GetUnitFacing(c)*bj_DEGTORAD
            endif
            call SetUnitFacing(c, fa*bj_RADTODEG)
            // Мышь: точка каста, чтобы старый клик не развернул рывок; ПКМ дальше крутит.
            set mx = GetUnitX(c) + 1000.0*Cos(fa)
            set my = GetUnitY(c) + 1000.0*Sin(fa)
            call SetMouseX(p, mx)
            call SetMouseY(p, my)
            // Триггер мыши игрока (ПКМ down/up/move) — пока у него идёт хоть одна W.
            set RicardoW_MouseUsers[pid] = RicardoW_MouseUsers[pid] + 1
            if RicardoW_MouseTrig[pid] == null then
                set RicardoW_Rmb[pid] = false
                set RicardoW_MouseTrig[pid] = CreateTrigger()
                call TriggerRegisterPlayerEvent(RicardoW_MouseTrig[pid], p, EVENT_PLAYER_MOUSE_DOWN)
                call TriggerRegisterPlayerEvent(RicardoW_MouseTrig[pid], p, EVENT_PLAYER_MOUSE_UP)
                call TriggerRegisterPlayerEvent(RicardoW_MouseTrig[pid], p, EVENT_PLAYER_MOUSE_MOVE)
                call TriggerAddCondition(RicardoW_MouseTrig[pid], Condition(function thistype.RicardoW_MouseEvent))
            endif
            set e = AddSpecialEffectTarget("Abilities\\Weapons\\AvengerMissile\\AvengerMissile.mdx", c, "hand right")
            set e2 = AddSpecialEffectTarget("Abilities\\Weapons\\AvengerMissile\\AvengerMissile.mdx", c, "hand left")
            set dmg = (RicardoW_Flat + GetHeroStr(c, true)*(RicardoW_StrBase + RicardoW_StrStep*(lvl - 1)))/RicardoW_Hits // (150 + Сила x 1/2/3/4/5) / 3
            call StartSpellUnit2(c)
            call SetUnitTimeScale(c, 1.30)
            call SetUnitAnimationByIndex(c, 11) // spell one
            // Рывок — одиночный sfx W (серия ударов W1 — только после касания, на RicardoW_SeqAt).
            call MakeSound("war3mapImported\\Hero_Ricardo_W2")
            if MUI_RicardoW == 0 then
                call RicardoTick_On(2)
            endif
            set p = null
        endmethod
    endstruct

    // ==================== E: Watch Your Back! ====================
    // КАК РАБОТАЕТ E:
    //   Start  рывок к цели, Рикардо неуязвим (StartSpellUnit / Avul) до конца E.
    //   Loop   касание -> анимация 10 (spell slam two) x1.04, цель в паузе (уязвима). Тайминги модели (x1.04 -> игровое время):
    //          выпад 0.12–0.24 (~0.17), подъём рук 0.48–0.60 (~0.5), разворот 0.78–1.02 (~0.75–0.98).
    //          0.00–0.33 ПРОХОД 1: насквозь через цель (на 0.18 — касание, 25% урона), выходит за неё на 150;
    //          0.45 БРОСОК: разворот к цели, цель летит по параболе (220, 0.48 с) над Рикардо за его спину на 200,
    //               играет death (x1.7); 0.93 ПРИЗЕМЛЕНИЕ: 25% урона, трещина + пыль (цель всё ещё в паузе);
    //          1.11 (через 0.18) УДАР как в Q + ПРОХОД 2: анимация 10 заново, рывок насквозь через цель:
    //               пауза снята, 25% + 25% урона, стан 1 с, Bleed; выход за неё на 150; КОНЕЦ на 1.5.
    private struct RicardoE
        private static integer array m_RicardoE
        private static integer MUI_RicardoE = -1
        unit c
        unit td
        integer phase // 0 рывок, 1 приём
        real r
        real dmg // урон одной части (всего 4 части по 25%)
        boolean held // цель можно бросать (SpellBool на касании)
        real a // направление прохода сквозь цель
        real t0 // начало прохода (r)
        real x0 // проход: старт -> цель -> за цель
        real y0
        real x1
        real y1
        real x2
        real y2
        real ux // бросок: откуда -> куда
        real uy
        real tx
        real ty
        real land // время приземления (0.93)
        real strike // время удара (1.11)
        real dashMax // 09.12: лимит погони (GearChaseTime)

        static method RicardoE_Loop takes nothing returns nothing
            local thistype this
            local integer i = 0
            local boolean finish
            local boolean move
            local real d
            local real f
            local real x
            local real y
            local real dist
            local real ang
            loop
                exitwhen i > MUI_RicardoE
                set this = m_RicardoE[i]
                set finish = GetUnitTypeId(c) == 0 or IsUnitType(c, UNIT_TYPE_DEAD) or GetWidgetLife(c) <= 0.405 or GetUnitTypeId(td) == 0 or IsUnitType(td, UNIT_TYPE_DEAD) or GetWidgetLife(td) <= 0.405
                if not finish then
                    set r = RoundReal(r + 0.03, 2)
                    if phase == 0 then
                        // РЫВОК.
                        set dist = SR2(c, td)
                        set ang = GAngle(c, td)
                        call SetUnitFacing(c, ang*bj_RADTODEG)
                        if dist > Ricardo_Contact then // 130
                            call MoveUnit(c, RMinBJ(Ricardo_DashSpeed*0.03, dist - Ricardo_Contact + 1.0), ang) // 2000
                        endif
                        if SR2(c, td) <= Ricardo_Contact + 1.0 then
                            set phase = 1
                            set r = 0.0
                            set held = SpellBool(td)
                            if held then
                                // Цель в паузе до приземления (уязвима). Тест-враги не проходят SetFlyInit на старте.
                                // 03.12b: без паузы — цель держит стан до добивания (strike ~1.11 с + запас), на добивании стан RicardoE_Stun
                                call StunUnit(c, td, strike + 0.12)
                                if not LoadBoolean(RicardoTable, GetHandleId(td), 11) then
                                    call SaveBoolean(RicardoTable, GetHandleId(td), 11, true)
                                    call SetFlyInit(td)
                                endif
                            endif
                            if RicardoE_Debug then
                                call DisplayTextToPlayer(GetOwningPlayer(c), 0, 0, "E: held=" + I2S(IntegerTertiaryOp(held, 1, 0)) + " fly=" + R2S(GetUnitFlyHeight(td)) + " defFly=" + R2S(GetUnitDefaultFlyHeight(td)))
                            endif
                            // ПРОХОД 1: от Рикардо до цели и дальше на RicardoE_Through (150), разворот по ходу.
                            set a = GAngle(c, td)
                            set x0 = GetUnitX(c)
                            set y0 = GetUnitY(c)
                            set x1 = GetUnitX(td)
                            set y1 = GetUnitY(td)
                            set x2 = x1 + RicardoE_Through*Cos(a) // 150
                            set y2 = y1 + RicardoE_Through*Sin(a)
                            if not PathableCheck(x2, y2) then
                                set x2 = x1
                                set y2 = y1
                            endif
                            set t0 = r
                            call BlzSetUnitFacingEx(c, a*bj_RADTODEG)
                            call SetUnitTimeScale(c, RicardoE_AnimSpeed) // 1.04
                            call SetUnitAnimationByIndex(c, 10) // spell slam two
                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_zk_shiki_dash.mdx", GetUnitX(c), GetUnitY(c), a*bj_RADTODEG, 1.0, 0.40, 100.0))
                            call MakeSound("war3mapImported\\Hero_Ricardo_E1")
                        elseif r >= dashMax then // 0.6 (09.12: + запас погони)
                            set finish = true
                        endif
                    else
                        // ПРОХОД 1: насквозь (0.18 касание, выход за цель к 0.33). SetUnitX/Y — без коллизии.
                        if r <= RicardoE_Pass1End then // 0.33
                            set move = true
                            // 08.12: проход 1 идёт к ТЕКУЩЕЙ позиции цели (ушла — Рикардо следует за ней).
                            set x1 = GetUnitX(td)
                            set y1 = GetUnitY(td)
                            set x2 = x1 + RicardoE_Through*Cos(a) // 150
                            set y2 = y1 + RicardoE_Through*Sin(a)
                            if not PathableCheck(x2, y2) then
                                set x2 = x1
                                set y2 = y1
                            endif
                            if r > t0 and r <= RicardoE_Hit1 then // 0.18
                                set f = (r - t0)/(RicardoE_Hit1 - t0)
                                set x = x0 + (x1 - x0)*f
                                set y = y0 + (y1 - y0)*f
                            elseif r > RicardoE_Hit1 and r <= RicardoE_Pass1End then
                                set f = (r - RicardoE_Hit1)/(RicardoE_Pass1End - RicardoE_Hit1)
                                set x = x1 + (x2 - x1)*f
                                set y = y1 + (y2 - y1)*f
                            else
                                set move = false
                            endif
                            if move and PathableCheck(x, y) then
                                call RicardoMove(c, x, y)
                            endif
                        endif
                        if r == RicardoE_Hit1 then
                            if SpellBool(td) then
                                call DamageSource(RicardoE_ID)
                                call dmgphys(c, td, dmg + Ricardo_HitPad)
                            endif
                            // Вспышки удара как в Q (на цели, по направлению прохода).
                            set x = GetUnitX(td)
                            set y = GetUnitY(td)
                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_az_hitheavy.mdx", x, y, a*bj_RADTODEG, 0.5, 1.45, 55))
                            call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_VFX_DarkSlash.mdx", td, "chest"))
                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_acg_bbb.mdx", x, y, a*bj_RADTODEG, 1.85, 0.85, 115))
                            call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_0718.mdx", td, "chest"))
                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_mh_tx-ba-symh-hit11Purple_3.mdx", x, y, a*bj_RADTODEG, 1, 1, 100))
                            call MakeSound("war3mapImported\\Hero_Ricardo_E4") // RicardoEsfx2
                        elseif r == RicardoE_ThrowAt then // 0.45
                            // БРОСОК за спину: Рикардо лицом к цели, цель летит над ним на 200 по ходу прохода.
                            // 08.12: цель ушла дальше RicardoE_MaxGap (400) — Рикардо сам оказывается рядом с ней,
                            //   а не тащит её бросок к себе через полкарты.
                            if SR2(c, td) > RicardoE_MaxGap then // 400
                                set x = GetUnitX(td) + RicardoE_Through*Cos(a) // 150 за целью, как после прохода 1
                                set y = GetUnitY(td) + RicardoE_Through*Sin(a)
                                if not PathableCheck(x, y) then
                                    set x = GetUnitX(td)
                                    set y = GetUnitY(td)
                                endif
                                call BlinkEff(c)
                                call RicardoMove(c, x, y)
                                call BlinkEff(c)
                            endif
                            call BlzSetUnitFacingEx(c, a*bj_RADTODEG + 180.0)
                            set ux = GetUnitX(td)
                            set uy = GetUnitY(td)
                            set d = RicardoE_Throw // 200
                            loop
                                set tx = GetUnitX(c) + d*Cos(a)
                                set ty = GetUnitY(c) + d*Sin(a)
                                exitwhen d <= 0.0 or PathableCheck(tx, ty)
                                set d = d - 25.0
                            endloop
                            if d <= 0.0 then
                                set tx = GetUnitX(c)
                                set ty = GetUnitY(c)
                            endif
                            if held then
                                call SetUnitTimeScale(td, RicardoE_DeathSpeed) // 1.7
                                call SetAnim(td, 0.03, "death")
                                call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_VFX_DarkSlash.mdx", td, "chest"))
                            endif
                            call MakeSound("war3mapImported\\Hero_Ricardo_E2")
                        endif
                        if held and r > RicardoE_ThrowAt and r <= land then
                            // ПОЛЁТ ЦЕЛИ по параболе (она схвачена — мимо защиты от контроля).
                            set f = (r - RicardoE_ThrowAt)/RicardoE_ThrowTime // 0.48
                            call RicardoMove(td, ux + (tx - ux)*f, uy + (ty - uy)*f)
                            set d = Parabola(RicardoE_ThrowHeight, RicardoE_ThrowTime, r - RicardoE_ThrowAt) // 220
                            call SetFly(td, d)
                            if RicardoE_Debug and (r == RoundReal(RicardoE_ThrowAt + 0.03, 2) or r == RoundReal(RicardoE_ThrowAt + RicardoE_ThrowTime*0.5, 2)) then
                                call DisplayTextToPlayer(GetOwningPlayer(c), 0, 0, "E: setfly " + R2S(d) + " -> " + R2S(GetUnitFlyHeight(td)) + " Arav=" + I2S(GetUnitAbilityLevel(td, 'Arav')))
                            endif
                        endif
                        if r == land then
                            // ПРИЗЕМЛЕНИЕ.
                            set x = GetUnitX(td)
                            set y = GetUnitY(td)
                            if held then
                                call SetFly(td, 0.0) // пауза остаётся до добивания
                            endif
                            if SpellBool(td) then
                                call DamageSource(RicardoE_ID)
                                call dmgphys(c, td, dmg + Ricardo_HitPad)
                            endif
                            call MyRemoveEff(EffectSpawn("war3mapImported\\wos_YC_BlackRockCrack.mdx", x, y, GetRandomReal(0.0, 360.0), 1.0, 0.18, 0.0), 1.2)
                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_mirrorzi_effect_ansekuosanbo.mdx", x, y, 0.0, 0.9, 2, 0.0))
                            call DecorRemove(c, x, y, RicardoE_Aoe, RicardoE_Decor) // RicardoE_Aoe = 250, RicardoE_Decor = 30
                            call MakeSound("war3mapImported\\Hero_Ricardo_E3") // RicardoEsfx1 — приземление
                            // ПРОХОД 2: анимация 10 заново, рывок насквозь от Рикардо через цель и дальше на 150.
                            // 06.12: цель далеко (ушла/телепортировалась, не была схвачена) — Рикардо сразу оказывается
                            //   рядом с ней (на Ricardo_Contact со своей стороны), а не тянется к ней через всю карту.
                            if SR2(c, td) > RicardoE_MaxGap then // 400
                                set a = GAngle(td, c)
                                set x = GetUnitX(td) + Ricardo_Contact*Cos(a)
                                set y = GetUnitY(td) + Ricardo_Contact*Sin(a)
                                if not PathableCheck(x, y) then
                                    set x = GetUnitX(td)
                                    set y = GetUnitY(td)
                                endif
                                call BlinkEff(c)
                                call RicardoMove(c, x, y)
                                call BlinkEff(c)
                            endif
                            set a = GAngle(c, td)
                            set x0 = GetUnitX(c)
                            set y0 = GetUnitY(c)
                            set x1 = GetUnitX(td)
                            set y1 = GetUnitY(td)
                            set x2 = x1 + RicardoE_Through*Cos(a) // 150
                            set y2 = y1 + RicardoE_Through*Sin(a)
                            if not PathableCheck(x2, y2) then
                                set x2 = x1
                                set y2 = y1
                            endif
                            set t0 = r
                            call BlzSetUnitFacingEx(c, a*bj_RADTODEG)
                            call SetUnitTimeScale(c, RicardoE_AnimSpeed) // 1.04
                            call SetUnitAnimationByIndex(c, 10) // spell slam two
                            call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_Ricardo_Charge.mdx", c, "hand right"))
                        endif
                        if r > land and r <= strike + RicardoE_Pass2 then // 0.15
                            // ПРОХОД 2: t0..strike — до цели, strike..strike+0.15 — за цель.
                            set move = true
                            if r > t0 and r <= strike then
                                set f = (r - t0)/(strike - t0)
                                set x = x0 + (x1 - x0)*f
                                set y = y0 + (y1 - y0)*f
                            elseif r > strike and r <= strike + RicardoE_Pass2 then
                                set f = (r - strike)/RicardoE_Pass2
                                set x = x1 + (x2 - x1)*f
                                set y = y1 + (y2 - y1)*f
                            else
                                set move = false
                            endif
                            if move and PathableCheck(x, y) then
                                call RicardoMove(c, x, y)
                            endif
                        endif
                        if r == strike then
                            // УДАР как в Q (насквозь): пауза снята, 2 части урона, стан 1 с, Bleed.
                            if held then
                                call SetUnitTimeScale(td, 1.0) // 03.12b: паузы нет, только скорость анимации назад
                            endif
                            if SpellBool(td) then
                                call DamageSource(RicardoE_ID)
                                call dmgphys(c, td, dmg*2.0 + Ricardo_HitPad)
                            endif
                            if SpellBool(td) then
                                call StunUnit(c, td, RicardoE_Stun)
                                call SetAnim(td, 0.03, "death")
                            endif
                            set x = GetUnitX(td)
                            set y = GetUnitY(td)
                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_az_hitheavy.mdx", x, y, a*bj_RADTODEG, 0.5, 1.45, 55))
                            call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_VFX_DarkSlash.mdx", td, "chest"))
                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_acg_bbb.mdx", x, y, a*bj_RADTODEG, 1.85, 0.85, 115))
                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_mh_tx-ba-symh-hit11Purple_3.mdx", x, y, a*bj_RADTODEG, 1, 1, 100))
                            // Вспышка на земле (новый эффект GroundFlash).
                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_T_kyaru_skill02purple.mdx", x, y, a*bj_RADTODEG, 1.5, 0.35, 0.0))
                            call DecorRemove(c, x, y, 150.0, RicardoE_Decor) // RicardoE_Decor = 30
                            // BLEED (только с изученной R): 5 срабатываний за 10 с, повтор — заново. Иммунитет к дебаффам (BuffUnit01 = 0) — нет.
                            if GetUnitAbilityLevel(c, RicardoR_ID) > 0 and SpellBool(td) and IsUnitEnemy(td, GetOwningPlayer(c)) then
                                if BuffUnit01(c, td, RicardoBleedSpell_ID, "cripple", 1) > 0.0 then
                                    call SaveInteger(RicardoTable, GetHandleId(td), 0, RicardoBleed_Ticks) // 5
                                    call SaveUnitHandle(RicardoTable, GetHandleId(td), 1, c)
                                    call SaveReal(RicardoTable, GetHandleId(td), 12, RicardoBleed_Every) // 5
                                    call SaveReal(RicardoTable, GetHandleId(td), 17, RicardoBleed_Duration) // 10
                                    if LoadEffectHandle(RicardoTable, GetHandleId(td), 13) == null then
                                        call SaveEffectHandle(RicardoTable, GetHandleId(td), 13, AddSpecialEffectTarget("war3mapImported\\wos_blood impact.mdx", td, "origin"))
                                    endif
                                    call GroupAddUnit(RicardoBleeding, td)
                                    call RicardoTick_On(11)
                                    call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_blood impact.mdx", td, "chest"))
                                endif
                            endif
                            call MakeSound("war3mapImported\\Hero_Ricardo_E5") // RicardoEsfx3 — добивание
                        endif
                        if r >= RicardoE_End then // 1.5
                            set finish = true
                        endif
                    endif
                endif
                if finish then
                    // КОНЕЦ.
                    if phase == 1 and held and r < strike then
                        if r < land then
                            call SetFly(td, 0.0) // оборвали в полёте
                        endif
                        if GetUnitTypeId(td) != 0 then
                            call SetUnitTimeScale(td, 1.0) // 03.12b: оборвали до добивания — паузы нет, стан доигрывает
                        endif
                    endif
                    if phase == 0 then
                        call GearChaseWhiff(c, RicardoE_ID)
                    endif
                    call GearChaseEnd(c)
                    call StopSpellUnit(c) // снимает Avul
                    set c = null
                    set td = null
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
            set td = NewU
            set phase = 0
            set r = 0.0
            set dmg = (GetHeroStr(c, true)*(RicardoE_StrBase + RicardoE_StrStep*(lvl - 1)) + HeroE_StaticDamage)*0.25 // Сила x 2/3/4/5/6 / 4 (08.12b: + E static 100)
            set held = false
            set land = RoundReal(RicardoE_ThrowAt + RicardoE_ThrowTime, 2) // 0.93
            set strike = RoundReal(land + RicardoE_StrikeDelay, 2) // 1.11
            set dashMax = GearChaseTime(c, td, Ricardo_DashTime, 0.0, Ricardo_DashSpeed*0.03)
            call GearChaseBegin(c) // 09.12: бафф рывка держится и во время приёма
            call StartSpellUnit2(c) // пауза без Avul
            call VisionTimed(GetOwningPlayer(c), GetUnitX(td), GetUnitY(td), 400.0, 2.0)
            if MUI_RicardoE == 0 then
                call RicardoTick_On(3)
            endif
        endmethod
    endstruct

    // ==================== R: Promised Suffering ====================
    // КАК РАБОТАЕТ R (по RicardoR.gif, 02.12):
    //   Start  рывок к цели (до 450). Рикардо неуязвим (KEY_INVUL + Avul) до конца каста (02.12, было Shielded).
    //   Loop   0 РЫВОК (3000/с) впритык (40);
    //          5 ПИНОК НАСКВОЗЬ (анимация 9): на 0.18 — 20% урона, цель в паузе; Рикардо проходит сквозь цель
    //            и встаёт за ней на 60 — цель у него за спиной;
    //          1 БРОСОК ЧЕРЕЗ СЕБЯ (анимация 5 на 1.25, время ниже — по анимации): 0..0.19 взлёт на 200 с целью на спине,
    //            0.12..0.5 цель летит по дуге через голову Рикардо вперёд и головой в землю;
    //            0.5 — УДАР О ЗЕМЛЮ: 30% урона, жёлтая вспышка, пыль, разлом, Рикардо ложится на цель;
    //            0.62 / 0.78 — ВТАПТЫВАНИЕ: 2 удара по 5%; цель лежит (death, заморожена) до стомпа;
    //          3 ПРЫЖОК И СТОМП (анимация 14 на 0.75): 0.94 Рикардо встаёт и прыгает назад-вверх (120, 290),
    //            зависает у вершины и пикирует ногой в ТЕКУЩУЮ позицию цели;
    //          4 УДАР НОГОЙ: 40% урона цели (всего R = Сила x 4/5/6/7/8) + урон остальным в 250, стан 1 с всем в 250, Bleed цели, жёлтый столб и фиолетовый взрыв,
    //            тряска экрана кастеру и владельцу цели 0.5 с (экземпляр доживает её в фазе 6);
    //          КОНЕЦ через 0.33 после удара (неуязвимость снимается).
    private struct RicardoR
        private static integer array m_RicardoR
        private static integer MUI_RicardoR = -1
        unit c
        unit td
        integer phase // 0 рывок, 5 пинок, 1 бросок через себя + втаптывание, 3 прыжок и пике, 4 добивание, 6 тряска после каста
        real ka // направление броска (рад): от Рикардо к цели в момент касания
        boolean held // цель уязвима к контролю — её позицией и высотой управляем мы (пауза)
        boolean slammed // цель уже ударилась о землю (лежит)
        integer trample // сколько ударов втаптывания уже было
        integer pose // поза цели: 0 обычная, 1 death на 1.7, 2 death заморожен (лежит)
        boolean paused // цель в PauseUnit от R (снимается только в RicardoR_Release)
        real r
        real dmg // урон цели
        real aoeDmg // урон последнего удара по площади
        real bx // точка Рикардо за целью (база броска)
        real by
        real cx // точка начала пике
        real cy
        real tx // позиция цели (куда бьёт Рикардо)
        real ty
        player p1 // владелец Рикардо и цели — им трясётся экран
        player p2
        real shake // осталось тряски экрана (с); экземпляр живёт (фаза 6), пока трясётся

        // Отпустить цель: высота 0, скорость анимации 1, пауза снята (после стомпа или при прерывании R).
        // 02.12b: пауза снимается по своему флагу paused (не зависит от held), поза death сбрасывается в stand —
        // иначе живая цель оставалась лежать в последнем кадре death («вечная пауза»).
        method RicardoR_Release takes nothing returns nothing
            if GetUnitTypeId(td) != 0 then
                if held then
                    call SetFly(td, 0.0)
                endif
                if paused then
                    call StopSpellUnit2(td) // пара к StartSpellUnit2 на касании
                endif
                if pose != 0 then
                    call SetUnitTimeScale(td, 1.0)
                    call SetUnitAnimation(td, "stand")
                endif
            endif
            set held = false
            set paused = false
            set pose = 0
        endmethod

        static method RicardoR_Loop takes nothing returns nothing
            local thistype this
            local integer i = 0
            local integer k
            local boolean finish
            local effect ef
            local unit e
            local real f
            local real a
            local real hc
            local real th
            local real dist
            local real ang
            loop
                exitwhen i > MUI_RicardoR
                set this = m_RicardoR[i]
                set finish = phase != 6 and (GetUnitTypeId(c) == 0 or IsUnitType(c, UNIT_TYPE_DEAD) or GetWidgetLife(c) <= 0.405 or GetUnitTypeId(td) == 0 or IsUnitType(td, UNIT_TYPE_DEAD) or GetWidgetLife(td) <= 0.405)
                if phase != 6 and not finish then
                    set r = RoundReal(r + 0.03, 2)
                    if paused then
                        call DebugUnit2(td) // пауза цели держится, даже если чужой StopSpellUnit2 её снял
                    endif
                    if phase == 0 then
                        // РЫВОК впритык к цели.
                        set dist = SR2(c, td)
                        set ang = GAngle(c, td)
                        call SetUnitFacing(c, ang*bj_RADTODEG)
                        if dist > RicardoR_Contact then // 40
                            call MoveUnit(c, RMinBJ(RicardoR_DashSpeed*0.03, dist - RicardoR_Contact), ang) // 3000
                        endif
                        if SR2(c, td) <= RicardoR_Contact + 1.0 or (dist <= Ricardo_Contact and r >= Ricardo_DashTime) then
                            // КАСАНИЕ: пинок насквозь (анимация 9), цель в паузе.
                            set phase = 5
                            set r = 0.0
                            set ka = GAngle(c, td)
                            call SetUnitFacing(c, ka*bj_RADTODEG)
                            set held = SpellBool(td)
                            if held then
                                // Цель в паузе до стомпа (уязвима): StartSpellUnit2 -> DebugUnit2 каждый тик -> StopSpellUnit2
                                // в RicardoR_Release. Тест-враги не проходят SetFlyInit на старте.
                                call StartSpellUnit2(td)
                                set paused = true
                                if not LoadBoolean(RicardoTable, GetHandleId(td), 11) then
                                    call SaveBoolean(RicardoTable, GetHandleId(td), 11, true)
                                    call SetFlyInit(td)
                                endif
                            endif
                            call SetUnitTimeScale(c, 1.0)
                            call SetUnitAnimationByIndex(c, 9)
                            call MakeSound("war3mapImported\\Hero_Ricardo_R1")
                            call MakeSound("war3mapImported\\Hero_Ricardo_R5") // 2-я фраза RicardoR
                        elseif r >= Ricardo_DashTime then // 0.6
                            set finish = true
                        endif
                    elseif phase == 5 then
                        if r == RicardoR_KickAt then // 0.18
                            // ПИНОК НАСКВОЗЬ: 20% урона, фиолетовый разрез; Рикардо проскакивает за цель.
                            if SpellBool(td) then
                                call DamageSource(RicardoR_ID)
                                call dmgphys(c, td, dmg*RicardoR_KickDmg + Ricardo_HitPad) // 20%
                            endif
                            call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_EnergyBurstb.mdx", td, "chest"))
                            call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_VFX_DarkSlash.mdx", td, "chest"))
                            // 02.12: KickThrust (золотая спираль) убран — лишний
                            call MakeSound("war3mapImported\\Hero_Ricardo_R2") // тяжёлый удар — пинок
                        endif
                        if r > RicardoR_KickAt then
                            // ПРОХОД СКВОЗЬ ЦЕЛЬ: за 0.12 с Рикардо встаёт за ней на 60 (цель за спиной).
                            set bx = GetUnitX(td) + RicardoR_PassDist*Cos(ka) // 60
                            set by = GetUnitY(td) + RicardoR_PassDist*Sin(ka)
                            set f = RMinBJ(1.0, (r - RicardoR_KickAt)/(RicardoR_GrabAt - RicardoR_KickAt))
                            call RicardoMove(c, GetUnitX(c) + (bx - GetUnitX(c))*f, GetUnitY(c) + (by - GetUnitY(c))*f)
                        endif
                        if r >= RicardoR_GrabAt then // 0.3
                            // ЗАХВАТ НА СПИНУ: анимация 5 — взлёт, переворот вперёд и удар о землю.
                            set phase = 1
                            set r = 0.0
                            set slammed = false
                            set trample = 0
                            call RicardoMove(c, bx, by)
                            call SetUnitFacing(c, ka*bj_RADTODEG)
                            call SetUnitTimeScale(c, RicardoR_SlamSpeed) // 1.25
                            call SetUnitAnimationByIndex(c, 5)
                            call MakeSound("war3mapImported\\Hero_Ricardo_R3")
                        endif
                    elseif phase == 1 then
                        // БРОСОК ЧЕРЕЗ СЕБЯ И ВТАПТЫВАНИЕ. a — время анимации 5 (на скорости 1.0).
                        set a = r*RicardoR_SlamSpeed
                        // Высота Рикардо: взлёт до 200 к 0.19, падение вперёд к SlamAt (0.5), дальше лежит на цели.
                        if a <= 0.19 then
                            set hc = RicardoR_ThrowRise*Sin(a/0.19*bj_PI*0.5) // 200
                        elseif a < RicardoR_SlamAt then
                            set f = (a - 0.19)/(RicardoR_SlamAt - 0.19)
                            set hc = RicardoR_ThrowRise*(1.0 - f*f)
                        else
                            set hc = 0.0
                        endif
                        call SetFly(c, hc)
                        if not slammed then
                            // Рикардо переворачивается вперёд на 60 (ложится на цель).
                            set f = RMaxBJ(0.0, RMinBJ(1.0, (a - 0.19)/(RicardoR_SlamAt - 0.19)))
                            call RicardoMove(c, bx + 60.0*f*Cos(ka), by + 60.0*f*Sin(ka))
                            if held then
                                // Цель по дуге через голову Рикардо: угол от PI (за спиной) через верх к -1.1 (впереди, в земле).
                                set f = RMaxBJ(0.0, RMinBJ(1.0, (a - RicardoR_ThrowFrom)/(RicardoR_SlamAt - RicardoR_ThrowFrom))) // 0.12 .. 0.5
                                set f = Pow(f, 1.3) // разгон к удару
                                set th = bj_PI - f*(bj_PI + 1.1)
                                call RicardoMove(td, GetUnitX(c) + RicardoR_ThrowRadius*Cos(th)*Cos(ka), GetUnitY(c) + RicardoR_ThrowRadius*Cos(th)*Sin(ka)) // 120
                                call SetFly(td, RMaxBJ(0.0, hc + 90.0 + RicardoR_ThrowRadius*Sin(th)))
                                if f >= 0.55 and pose == 0 then
                                    // Головой вниз: death на 1.7 (как в E).
                                    set pose = 1
                                    call SetUnitTimeScale(td, RicardoE_DeathSpeed) // 1.7
                                    call SetAnim(td, 0.03, "death")
                                endif
                            endif
                            if a >= RicardoR_SlamAt then
                                // УДАР О ЗЕМЛЮ: 30% урона, цель лежит под Рикардо.
                                set slammed = true
                                set tx = GetUnitX(td)
                                set ty = GetUnitY(td)
                                if held then
                                    call SetFly(td, 0.0)
                                endif
                                if SpellBool(td) then
                                    call DamageSource(RicardoR_ID)
                                    call dmgphys(c, td, dmg*RicardoR_SlamDmg + Ricardo_HitPad) // 30%
                                endif
                                // Как в гифке: бело-жёлтая вспышка -> фиолетовый взрыв, пыль по сторонам.
                                call DestroyEffect(EffectSpawn(RicardoR_GoldModel, tx, ty, ka*bj_RADTODEG, 1.0, 0.85, 0.0))
                                call DestroyEffect(EffectSpawn("war3mapImported\\wos_1baozha_92.mdx", tx, ty, GetRandomReal(0, 359), 0.75, 1.1, 0))
                                call DestroyEffect(EffectSpawn("war3mapImported\\wos_ZarakiWCrack1.mdx", tx, ty, GetRandomReal(0, 359), 1.25, 0.9, 0))
                                call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_EnergyBurstb.mdx", td, "chest"))
                                set k = 0
                                loop
                                    exitwhen k > 1
                                    set ef = EffectSpawn("war3mapimported\\wos_T_dustgaraa2.mdx", tx + 90*Cos(ka + bj_PI*0.5*(2*k - 1)), ty + 90*Sin(ka + bj_PI*0.5*(2*k - 1)), GetRandomReal(0, 359), 1.85, 1.0, 0.0)
                                    call BlzSetSpecialEffectMatrixScale(ef, 0.7, 0.7, 0.9)
                                    call DestroyEffect(ef)
                                    set k = k + 1
                                endloop
                                set ef = null
                                call DecorRemove(c, tx, ty, RicardoR_Aoe, RicardoR_Decor*0.5) // RicardoR_Aoe = 250, RicardoR_Decor = 40
                                call MakeSound("war3mapImported\\Hero_Ricardo_R" + I2S(GetRandomInt(2, 3)))
                                call MakeSound("war3mapImported\\Hero_Ricardo_E3") // удар о землю (как приземление E)
                            endif
                        else
                            // ВТАПТЫВАНИЕ: Рикардо лежит на цели, 2 удара. Через 0.45 с death цели замораживается (лежит).
                            if held and pose == 1 and a >= RicardoR_SlamAt + 0.45*RicardoR_SlamSpeed then
                                set pose = 2 // кадр death заморожен — цель лежит
                                call SetUnitTimeScale(td, 0.0)
                            endif
                            if (trample == 0 and a >= 0.62) or (trample == 1 and a >= 0.78) then
                                set trample = trample + 1
                                if SpellBool(td) then
                                    call DamageSource(RicardoR_ID)
                                    call dmgphys(c, td, dmg*RicardoR_TrampleDmg + Ricardo_HitPad) // 5%
                                endif
                                call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_VFX_DarkSlash.mdx", td, "chest"))
                                call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_0718.mdx", td, "chest"))
                                call DestroyEffect(EffectSpawn("war3mapImported\\wos_ZarakiWCrack1.mdx", GetUnitX(td), GetUnitY(td), GetRandomReal(0, 359), 1.5, 0.6 + 0.2*trample, 0))
                                call MakeSound("war3mapImported\\Hero_Ricardo_W3")
                            endif
                            if a >= RicardoR_GetUpAt then // 0.94
                                // ПРЫЖОК: анимация 14 — взлёт назад-вверх, зависание, пике ногой.
                                set phase = 3
                                set r = 0.0
                                set cx = GetUnitX(c)
                                set cy = GetUnitY(c)
                                call SetUnitTimeScale(c, RicardoR_DiveSpeed) // 0.75
                                call SetUnitAnimationByIndex(c, 14)
                                call MakeSound("war3mapImported\\Hero_Ricardo_R6") // 3-я фраза RicardoR
                                call DestroyEffect(EffectSpawn("war3mapImported\\wos_RicardoVFX_BackDash.mdx", cx, cy, ka*bj_RADTODEG + 180.0, 1.0, 1.0, 20.0))
                            endif
                        endif
                    elseif phase == 3 then
                        // a — время анимации 14: 0..0.19 взлёт назад на 120 и вверх на 290, до 0.37 зависание, 0.37..0.555 пике в цель.
                        set a = r*RicardoR_DiveSpeed
                        set tx = GetUnitX(td) - 70*Cos(ka)
                        set ty = GetUnitY(td) - 70*Sin(ka)
                        if a <= 0.19 then
                            set f = Sin(a/0.19*bj_PI*0.5)
                            call RicardoMove(c, cx - RicardoR_LeapBack*f*Cos(ka), cy - RicardoR_LeapBack*f*Sin(ka)) // 120
                            call SetFly(c, RicardoR_JumpHeight*f) // 290
                            if a + 0.03*RicardoR_DiveSpeed > 0.19 then
                                set cx = GetUnitX(c) // точка начала пике
                                set cy = GetUnitY(c)
                            endif
                        elseif a < 0.37 then
                            call SetFly(c, RicardoR_JumpHeight)
                            if a + 0.03*RicardoR_DiveSpeed >= 0.37 then
                                // Эффект рук Q на обе ноги перед пике.
                                // Эффект рук Q только на ударную (правую) ногу: в анимации 14 бьёт правая (выносится на 150 вперёд).
                                call DestroyEffect(AddSpecialEffectTarget(RicardoR_FootModel, c, "foot right"))
                            endif
                        else
                            set f = RMinBJ(1.0, (a - 0.37)/(0.555 - 0.37))
                            call RicardoMove(c, cx + (tx - cx)*f*f, cy + (ty - cy)*f*f)
                            call SetFly(c, RicardoR_JumpHeight*(1.0 - f*f))
                        endif
                        call SetUnitFacing(c, Atan2(GetUnitY(td) - GetUnitY(c), GetUnitX(td) - GetUnitX(c))*bj_RADTODEG)
                        if a >= 0.555 then
                            // УДАР НОГОЙ ВНИЗ: 40% урона цели, остальным в небольшой площади 250 — свой урон; стан 1 с всем, Bleed цели.
                            set phase = 4
                            set r = 0.0
                            call SetFly(c, 0.0)
                            call RicardoMove(c, tx, ty)
                            call this.RicardoR_Release()
                            if SpellBool(td) then
                                call DamageSource(RicardoR_ID)
                                call dmgphys(c, td, dmg*0.4 + Ricardo_HitPad)
                            endif
                            call GroupEnumUnitsInRange(RicardoGroup, tx, ty, RicardoR_Aoe, NoDecor_Cond) // RicardoR_Aoe = 250
                            loop
                                set e = FirstOfGroup(RicardoGroup)
                                exitwhen e == null
                                call GroupRemoveUnit(RicardoGroup, e)
                                if e != td and SpellBool(e) and IsUnitEnemy(e, GetOwningPlayer(c)) then
                                    call DamageSource(RicardoR_ID)
                                    call dmgphys(c, e, aoeDmg + Ricardo_HitPad)
                                    if SpellBool(e) then
                                        call StunUnit(c, e, RicardoR_Stun)
                                    endif
                                endif
                            endloop
                            if SpellBool(td) then
                                // 09.12: стан цели держится до конца R и ещё RicardoR_Stun после (в конце R — повторно)
                                call StunUnit(c, td, RicardoR_End + RicardoR_Stun) // (без death: в гифке враг после стомпа стоит)
                            endif
                            // ТРЯСКА ЭКРАНА кастеру и владельцу цели на RicardoR_ShakeTime (0.5).
                            set p1 = GetOwningPlayer(c)
                            set p2 = GetOwningPlayer(td)
                            set shake = RicardoR_ShakeTime
                            call CameraSetEQNoiseForPlayer(p1, RicardoR_Shake) // 4
                            if p2 != p1 then
                                call CameraSetEQNoiseForPlayer(p2, RicardoR_Shake)
                            endif
                            // BLEED (только с изученной R): 5 срабатываний за 10 с, повтор — заново. Иммунитет к дебаффам (BuffUnit01 = 0) — нет.
                            if GetUnitAbilityLevel(c, RicardoR_ID) > 0 and SpellBool(td) and IsUnitEnemy(td, GetOwningPlayer(c)) then
                                if BuffUnit01(c, td, RicardoBleedSpell_ID, "cripple", 1) > 0.0 then
                                    call SaveInteger(RicardoTable, GetHandleId(td), 0, RicardoBleed_Ticks) // 5
                                    call SaveUnitHandle(RicardoTable, GetHandleId(td), 1, c)
                                    call SaveReal(RicardoTable, GetHandleId(td), 12, RicardoBleed_Every) // 5
                                    call SaveReal(RicardoTable, GetHandleId(td), 17, RicardoBleed_Duration) // 10
                                    if LoadEffectHandle(RicardoTable, GetHandleId(td), 13) == null then
                                        call SaveEffectHandle(RicardoTable, GetHandleId(td), 13, AddSpecialEffectTarget("war3mapImported\\wos_blood impact.mdx", td, "origin"))
                                    endif
                                    call GroupAddUnit(RicardoBleeding, td)
                                    call RicardoTick_On(11)
                                    call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_blood impact.mdx", td, "chest"))
                                endif
                            endif
                            // ФИНАЛЬНЫЙ УДАР (гифка #78–#92): жёлтый столб -> фиолетовый взрыв baozha, Zaraki-слэм, втаптывание, пыль.
                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_1baozha_92.mdx", tx, ty, GetRandomReal(0, 359), 0.55, 1.75, 0)) // фиолетовая копия 1baozha_90
                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_1baozha_92.mdx", tx, ty, GetRandomReal(0, 359), 0.55, 2.25, 0))
                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_ZarakiWCrack1.mdx", tx, ty, GetRandomReal(0, 359), 1.25, 1.1, 0))
                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_RicardoVFX_GroundSlam.mdx", tx, ty, ka*bj_RADTODEG, 1.0, 1.2, 0.0))
                            // Жёлтый удар из RicardoR.gif: бело-золотая вспышка, наклонный столб по пике, искры (генератор build_ricardo_effects.py).
                            call DestroyEffect(EffectSpawn(RicardoR_GoldModel, tx, ty, ka*bj_RADTODEG, 1.0, 1.25, 0.0))
                            call MyRemoveEff(EffectSpawn("war3mapImported\\wos_YC_BlackRockCrack.mdx", tx, ty, GetRandomReal(0.0, 360.0), 1.0, 0.25, 0.0), 1.5)
                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_mirrorzi_effect_ansekuosanbo.mdx", tx, ty, 0.0, 0.9, 1.6, 0.0))
                            // Пыль из T Зараки (D:\...\Maps\Reg Exp\Zaraki.w3x: FBT-dilie2big, там скорость 0.2) масштаба 1 — вместо 3 x dustgaraa2.
                            call DestroyEffect(EffectSpawn(RicardoR_DustModel, tx, ty, GetRandomReal(0, 359), 0.2, RicardoR_DustScale, 5.0)) // 0.8
                            set ef = null
                            call DecorRemove(c, tx, ty, RicardoR_Aoe, RicardoR_Decor) // RicardoR_Aoe = 250, RicardoR_Decor = 40
                            call MakeSound("war3mapImported\\Hero_Ricardo_E3")
                        endif
                    elseif phase == 4 and r >= RicardoR_End then // 0.33
                        // СТОМП в конце R: Zaraki-слэм + вспышка по земле.
                        call DestroyEffect(EffectSpawn("war3mapImported\\wos_ZarakiWCrack1.mdx", GetUnitX(c), GetUnitY(c), GetRandomReal(0, 359), 1.5, 0.8, 0))
                        call DestroyEffect(EffectSpawn("war3mapImported\\wos_RicardoVFX_GroundFlash.mdx", GetUnitX(c), GetUnitY(c), 0.0, 1.0, 1.0, 0.0))
                        call MakeSound("war3mapImported\\Hero_Ricardo_R4")
                        // 09.12: стан цели по окончанию R (обновляется, даже если стан со стомпа не прошёл)
                        if SpellBool(td) and IsUnitEnemy(td, GetOwningPlayer(c)) then
                            call StunUnit(c, td, RicardoR_Stun)
                        endif
                        set finish = true
                    endif
                endif
                if shake > 0.0 then
                    // ТРЯСКА ЭКРАНА идёт RicardoR_ShakeTime (0.5) от удара ногой — дольше каста (0.33).
                    set shake = RoundReal(shake - 0.03, 2)
                    if shake <= 0.0 then
                        call CameraClearNoiseForPlayer(p1)
                        if p2 != p1 then
                            call CameraClearNoiseForPlayer(p2)
                        endif
                        if phase == 6 then
                            set finish = true
                        endif
                    endif
                endif
                if finish and phase != 6 then
                    // КОНЕЦ КАСТА: цель отпущена, неуязвимость снимается, высоты сбрасываются.
                    call this.RicardoR_Release()
                    if GetUnitTypeId(c) != 0 then
                        call SetFly(c, 0.0)
                        call SetUnitTimeScale(c, 1.0)
                    endif
                    call SaveInteger(hs, GetHandleId(c), KEY_INVUL, 0)
                    if GetUnitTypeId(c) != 0 then
                        call StopSpellUnit(c) // снимает Avul
                    endif
                    if shake > 0.0 then
                        set phase = 6 // экземпляр живёт, пока трясётся экран
                        set finish = false
                    endif
                endif
                if finish then
                    // КОНЕЦ: экземпляр удаляется.
                    set p1 = null
                    set p2 = null
                    set c = null
                    set td = null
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
            set ef = null
        endmethod

        static method RicardoR_Start takes unit NewC, unit NewU returns nothing
            local thistype this = thistype.create()
            local integer lvl = IMaxBJ(1, GetUnitAbilityLevel(NewC, RicardoR_ID))
            set MUI_RicardoR = MUI_RicardoR + 1
            set m_RicardoR[MUI_RicardoR] = this
            set c = NewC
            set td = NewU
            set phase = 0
            set held = false
            set slammed = false
            set trample = 0
            set pose = 0
            set paused = false
            set r = 0.0
            set shake = 0.0
            set p1 = null
            set p2 = null
            set dmg = GetHeroStr(c, true)*(RicardoR_StrBase + RicardoR_StrStep*(lvl - 1)) // Сила x 4/5/6/7/8
            set aoeDmg = GetHeroStr(c, true)*(RicardoR_AoeStrBase + RicardoR_AoeStrStep*(lvl - 1)) // Сила x (1 + 0.5/ур.)
            call SaveInteger(hs, GetHandleId(c), KEY_INVUL, 1) // неуязвим на всё время R (02.12, было Shielded)
            call StartSpellUnit(c) // + Avul: не выбирается целью и не контролится (снимает StopSpellUnit в конце)
            call VisionTimed(GetOwningPlayer(c), GetUnitX(td), GetUnitY(td), 500.0, 3.0)
            if MUI_RicardoR == 0 then
                call RicardoTick_On(4)
            endif
        endmethod
    endstruct

    // ==================== T: MY HAIR COUPOOOOOOOOONS!!! ====================
    // КАК РАБОТАЕТ T (2026-12-02: инстант без прыжка, по RicardoT1.gif):
    //   Start  стоит на месте: 'spell one' (RicardoT_Anim = 3) на скорости 0.87, щит (KEY_SHIELD + кольцо),
    //          заряд на груди и вихрь HairCharge под ногами.
    //   Loop   0.33 / 0.54 — молнии бьют в Рикардо сверху (руки разведены, потом присед);
    //          0.75 — кулак в землю под собой: щит снят, Сила x 5 в радиусе 650, отброс 200 (без стана), Bleed, тряска экрана;
    //          белая вспышка с розовыми молниями (LightningRadial), кристаллы из земли по кругу (CrystalBurst),
    //          фиолетовый взрыв, трещины, пыль; КОНЕЦ на 1.2.
    private struct RicardoT
        private static integer array m_RicardoT
        private static integer MUI_RicardoT = -1
        unit c
        real x // точка удара: под кулаком Рикардо
        real y
        real r
        real dmg
        effect e // заряд на груди
        effect e2 // вихрь у кисти
        effect e3 // вихрь HairCharge под ногами
        effect sh // кольцо щита на заряде
        boolean ended // каст закончен; экземпляр живёт, пока трясётся экран
        real shake // осталось тряски экрана (с)
        integer pmask // кому трясётся экран: бит 2^id игрока (Рикардо + владельцы задетых героев)

        method RicardoT_Charge takes nothing returns nothing
            if e != null then
                call DestroyEffect(e)
                set e = null
            endif
            if e2 != null then
                call DestroyEffect(e2)
                set e2 = null
            endif
            if e3 != null then
                call DestroyEffect(e3)
                set e3 = null
            endif
            if sh != null then
                call DestroyEffect(sh)
                set sh = null
            endif
        endmethod

        static method RicardoT_Loop takes nothing returns nothing
            local thistype this
            local integer i = 0
            local unit u
            local real a
            local integer k
            local integer bit
            loop
                exitwhen i > MUI_RicardoT
                set this = m_RicardoT[i]
                if not ended and GetUnitTypeId(c) != 0 and not IsUnitType(c, UNIT_TYPE_DEAD) and GetWidgetLife(c) > 0.405 and r < RicardoT_End then
                    set r = RoundReal(r + 0.03, 2)
                    if r == RicardoT_Gather or r == RicardoT_Gather2 then // 0.33 руки разведены, 0.54 присед
                        // Молния сверху в Рикардо, вспышка молний у его ног.
                        call DestroyEffect(EffectSpawn(RicardoT_BoltModel, GetUnitX(c), GetUnitY(c), GetRandomReal(0, 359), 1.2, 0.5, 0.0))
                        call DestroyEffect(EffectSpawn(RicardoT_LightningModel, GetUnitX(c), GetUnitY(c), GetRandomReal(0, 359), 1.4, 0.35, 0.0))
                        if r == RicardoT_Gather then
                            call MakeSound("war3mapImported\\Hero_Ricardo_T2")
                        endif
                    endif
                    if r == RicardoT_Windup then // 0.99
                        // КУЛАК В ЗЕМЛЮ под собой. Щит снят, анимация встаёт на обычной скорости.
                        call SaveInteger(hs, GetHandleId(c), KEY_SHIELD, 0)
                        call SetUnitTimeScale(c, 1.0)
                        set pmask = R2I(Pow(2.0, GetPlayerId(GetOwningPlayer(c))) + 0.5) // тряска экрана: Рикардо + владельцы задетых героев
                        call this.RicardoT_Charge()
                        set a = GetUnitFacing(c)*bj_DEGTORAD
                        set x = GetUnitX(c) + 50.0*Cos(a)
                        set y = GetUnitY(c) + 50.0*Sin(a)
                        call GroupEnumUnitsInRange(RicardoGroup, x, y, RicardoT_Aoe, NoDecor_Cond) // RicardoT_Aoe = 650
                        loop
                            set u = FirstOfGroup(RicardoGroup)
                            exitwhen u == null
                            call GroupRemoveUnit(RicardoGroup, u)
                            if SpellBool(u) and IsUnitEnemy(u, GetOwningPlayer(c)) then
                                call DamageSource(RicardoT_ID)
                                call dmgphys(c, u, dmg + Ricardo_HitPad)
                                call MUE(u, RicardoT_Push, 0.3, GAngle3(x, y, u)) // RicardoT_Push = 200, без стана
                                if IsUnitType(u, UNIT_TYPE_HERO) then
                                    set bit = R2I(Pow(2.0, GetPlayerId(GetOwningPlayer(u))) + 0.5)
                                    if ModuloInteger(pmask/bit, 2) == 0 then
                                        set pmask = pmask + bit // владельцу задетого героя тоже трясётся экран
                                    endif
                                endif
                                // BLEED (только с изученной R): 5 срабатываний за 10 с, повтор — заново. Иммунитет к дебаффам (BuffUnit01 = 0) — нет.
                                if GetUnitAbilityLevel(c, RicardoR_ID) > 0 and BuffUnit01(c, u, RicardoBleedSpell_ID, "cripple", 1) > 0.0 then
                                    call SaveInteger(RicardoTable, GetHandleId(u), 0, RicardoBleed_Ticks) // 5
                                    call SaveUnitHandle(RicardoTable, GetHandleId(u), 1, c)
                                    call SaveReal(RicardoTable, GetHandleId(u), 12, RicardoBleed_Every) // 5
                                    call SaveReal(RicardoTable, GetHandleId(u), 17, RicardoBleed_Duration) // 10
                                    if LoadEffectHandle(RicardoTable, GetHandleId(u), 13) == null then
                                        call SaveEffectHandle(RicardoTable, GetHandleId(u), 13, AddSpecialEffectTarget("war3mapImported\\wos_blood impact.mdx", u, "origin"))
                                    endif
                                    call GroupAddUnit(RicardoBleeding, u)
                                    call RicardoTick_On(11)
                                    call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_blood impact.mdx", u, "chest"))
                                endif
                            endif
                        endloop
                        // Вспышка и молнии (кадр 56 гифки), фиолетовый взрыв с кольцом пыли (60), кристаллы по кругу (64–72).
                        call DestroyEffect(EffectSpawn(RicardoT_LightningModel, x, y, GetRandomReal(0, 359), 1.0, RicardoT_Aoe/400.0, 0.0)) // радиус молний 340 x 1.6
                        call DestroyEffect(EffectSpawn(RicardoT_CrystalModel, x, y, GetRandomReal(0, 359), 1.0, RicardoT_Aoe/340.0, 0.0)) // кристаллы до 300 x 1.9
                        call DestroyEffect(EffectSpawn("war3mapimported\\wos_OPM (513)purple.mdx", x, y, GetRandomReal(0, 359), 1.5, RicardoT_Aoe/800.0, 0.0))
                        call DestroyEffect(EffectSpawn("war3mapImported\\wos_ZarakiWCrack1.mdx", x, y, GetRandomReal(0, 359), 1.25, 1.1, 0))
                        call DestroyEffect(EffectSpawn("war3mapImported\\wos_T_kyaru_skill02purple.mdx", x, y, 1, 1.5, 0.55, 0.0))
                        call EffectSpawn2("war3mapImported\\wos_Ricardo_T1.mdx", x, y, GetRandomReal(0, 359), 1.85, 3.0, 0.0, 1.8)
                        set k = 0
                        loop
                            exitwhen k > 1
                            call EffectSpawn2("war3mapImported\\wos_kamni_lite.mdx", x, y, GetRandomReal(0, 359), 1.0 - k*0.1, 0.8 + k*0.4, 0, 0.35)
                            call DestroyEffect(EffectSpawn("war3mapimported\\wos_T_dustgaraa2.mdx", x, y, GetRandomReal(0, 359), 1.85 - k*0.2, 2.0 + k*0.8, 0))
                            set k = k + 1
                        endloop
                        call DecorRemove(c, x, y, RicardoT_Aoe, RicardoT_Decor) // RicardoT_Aoe = 650, RicardoT_Decor = 80
                        call VisionTimed(GetOwningPlayer(c), x, y, RicardoT_Aoe*1.5, 3.0)
                        call MakeSound("war3mapImported\\Hero_Ricardo_T2_7") // stagger-limbus-company (E:\Download), вместо T3
                        // ТРЯСКА ЭКРАНА: резкий рывок RicardoT_ShakeHit (6) на 0.3 с, потом слабее до RicardoT_ShakeTime (0.6).
                        set shake = RicardoT_ShakeTime
                        set k = 0
                        set bit = 1
                        loop
                            exitwhen k >= bj_MAX_PLAYER_SLOTS
                            if ModuloInteger(pmask/bit, 2) == 1 then
                                call CameraSetEQNoiseForPlayer(Player(k), RicardoT_ShakeHit) // 6
                            endif
                            set bit = bit*2
                            set k = k + 1
                        endloop
                    endif
                elseif not ended then
                    // КОНЕЦ КАСТА (время вышло или Рикардо умер). Экземпляр доживает тряску экрана.
                    set ended = true
                    call SaveInteger(hs, GetHandleId(c), KEY_SHIELD, 0)
                    call this.RicardoT_Charge()
                    if GetUnitTypeId(c) != 0 then
                        call SetUnitTimeScale(c, 1.0)
                    endif
                    call StopSpellUnit2(c)
                endif
                if shake > 0.0 then
                    set shake = RoundReal(shake - 0.03, 2)
                    if shake == RoundReal(RicardoT_ShakeTime - RicardoT_ShakeHitTime, 2) or shake <= 0.0 then // 0.3 — слабее, 0 — стоп
                        set k = 0
                        set bit = 1
                        loop
                            exitwhen k >= bj_MAX_PLAYER_SLOTS
                            if ModuloInteger(pmask/bit, 2) == 1 then
                                if shake <= 0.0 then
                                    call CameraClearNoiseForPlayer(Player(k))
                                else
                                    call CameraSetEQNoiseForPlayer(Player(k), RicardoT2_Shake) // 3
                                endif
                            endif
                            set bit = bit*2
                            set k = k + 1
                        endloop
                    endif
                endif
                if ended and shake <= 0.0 then
                    // КОНЕЦ: экземпляр удаляется.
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

        // NewX/NewY (точка каста) не используются: T — инстант, удар под себя.
        static method RicardoT_Start takes unit NewC, real NewX, real NewY returns nothing
            local thistype this = thistype.create()
            set MUI_RicardoT = MUI_RicardoT + 1
            set m_RicardoT[MUI_RicardoT] = this
            set c = NewC
            set x = GetUnitX(c)
            set y = GetUnitY(c)
            set r = 0.0
            set dmg = GetHeroStr(c, true)*RicardoT_Str // Сила x 9
            set ended = false
            set shake = 0.0
            set pmask = 0
            call SaveInteger(hs, GetHandleId(c), KEY_SHIELD, 1) // щит на заряде (02.12, было неуязвим): гасит урон, пробивается как Laxus T
            set sh = AddSpecialEffectTarget("war3mapImported\\wos_File00001666.mdx", c, "origin") // кольцо щита (как G)
            call StartSpellUnit2(c)
            call SetUnitTimeScale(c, RicardoT_AnimSpeed) // 0.66
            call SetUnitAnimationByIndex(c, RicardoT_Anim) // 3 'spell one'
            set e = AddSpecialEffectTarget("war3mapImported\\wos_ChuShou_BY_Wood_Effect_Glow_GuiPaiQiGong_XuLiPurple.mdx", c, "chest")
            set e2 = AddSpecialEffectTarget("war3mapImported\\wos_RicardoWindwalk.mdx", c, "hand right")
            set e3 = AddSpecialEffectTarget(RicardoT_ChargeModel, c, "origin")
            call VisionTimed(GetOwningPlayer(c), x, y, RicardoT_Aoe*1.5, 3.0)
            call MakeSound("war3mapImported\\Hero_Ricardo_T1")
            call MakeSound("war3mapImported\\Hero_Ricardo_T2_5")
            call MakeSound("war3mapImported\\Hero_Ricardo_T2_3")
            if MUI_RicardoT == 0 then
                call RicardoTick_On(5)
            endif
        endmethod
    endstruct

    // ==================== T2: COMPLETE AND TOTAL EXTERMINATION!!! ====================
    // Рывок до 1100 по ПКМ. Захват закрывает окно T2 и поднимает обоих.
    // На выбор приземления 1.5 с: ПКМ задаёт направление движения и точку,
    // метка остаётся в 700 от текущей позиции. Затем оба пикируют 0.3 с.
    // Подъём тела Рикардо над его точкой в анимации прыжка T2 (wos_Ricardo.mdx, 'spell four one', индекс 7, масштаб 1).
    // Замер по скиннингу модели (центр меша): стойка 91 -> 169 / 235 / 262 на 140 / 280 / 421 мс анимации.
    // Время анимации от захвата: до 0.6 с скорость 0.6, дальше 0.15 (зависание); с броска (RicardoT2_Grab) — анимация 14.
    function RicardoT2_BodyRise takes real r returns real
        local real t
        if r >= RicardoT2_Grab + 0.09 then // тело выпрямилось после начала пике
            return 0.0
        elseif r >= RicardoT2_Grab then
            return RicardoT2_HoldZ*(1.0 - (r - RicardoT2_Grab)/0.09) // 3 тика сглаживания
        endif
        if r <= 0.6 then
            set t = r*600.0
        else
            set t = 360.0 + (r - 0.6)*150.0
        endif
        if t <= 140.0 then
            return 78.0*t/140.0
        elseif t <= 280.0 then
            return 78.0 + 66.0*(t - 140.0)/140.0
        elseif t <= 421.0 then
            return 144.0 + 27.0*(t - 280.0)/141.0
        endif
        return RicardoT2_HoldZ // 171
    endfunction

    private struct RicardoT2
        private static integer array m_RicardoT2
        private static integer MUI_RicardoT2 = -1
        unit c
        unit td
        // Фазы T2 (каждый переход — один раз, при смене phase; r — время от захвата):
        //   0 РЫВОК к точке (поиск)    -> 1 на касании (r = 0); никого до 1000 — конец
        //   1 ОБОРОТ, ВЗЛЁТ, ЗАВИСАНИЕ -> 2 при r >= RicardoT2_Grab (1.00): метка зафиксирована, цель брошена
        //   2 БРОСОК И ПИКЕ            -> 3 при r >= RicardoT2_Grab + RicardoT2_DiveTime (1.30): СТОМП (урон один раз)
        //   3 ПОСЛЕ УДАРА              -> конец каста при r >= RicardoT2_End (1.81)
        //   4 ТРЯСКА ЭКРАНА после конца каста -> экземпляр удаляется при r >= 1.30 + RicardoT2_ShakeTime
        integer phase
        real r
        real a // направление на метку
        real x // метка приземления
        real y
        real tx // цель в момент броска
        real ty
        real th
        real drop // высота Рикардо в начале пике
        real fa // направление рывка (рад)
        real fd // пройдено рывком
        real mx // последний клик ПКМ
        real my
        integer bt // тики до следующей молнии в метку
        boolean rmb // держит ПКМ-триггер от начала рывка до пике
        boolean paused // цель в StartSpellUnit2 от захвата до стомпа (снимается только StopSpellUnit2 — иначе вечная пауза)
        effect mark // метка приземления
        effect ww // крепление Ricardo_WindwalkModel на всё T2
        effect aura // аура G на всё T2
        boolean shake // приземлились: тряска экрана идёт RicardoT2_ShakeTime
        player p1 // владелец Рикардо (запомнен: юнит может пропасть во время тряски)
        player p2 // владелец цели (тоже трясётся)

        // Захват: окно T2 закрывается (на ближайшем тике кнопка T возвращается), метки задетых сгорят на стомпе.
        method RicardoT2_CloseWindow takes nothing returns nothing
            local integer window = LoadInteger(RicardoTable, GetHandleId(c), 9)
            if window != 0 then
                set RicardoVengeance(window).closed = true
            endif
        endmethod

        method RicardoT2_FreeMouse takes nothing returns nothing
            if rmb then
                set rmb = false
                call RicardoW.RicardoW_MouseRelease(p1)
            endif
        endmethod

        static method RicardoT2_Loop takes boolean roundEnded returns nothing
            local thistype this
            local integer i = 0
            local boolean finish
            local player owner
            local unit e
            local real d
            local real dist
            local real ang
            local real f
            local real cx
            local real cy
            local real dx
            local real dy
            local real near
            local real far
            local integer k
            loop
                exitwhen i > MUI_RicardoT2
                set this = m_RicardoT2[i]
                set owner = GetOwningPlayer(c)
                set finish = roundEnded or GetUnitTypeId(c) == 0 or IsUnitType(c, UNIT_TYPE_DEAD) or GetWidgetLife(c) <= 0.405
                if not finish and phase > 0 and phase < 3 then
                    set finish = GetUnitTypeId(td) == 0 or IsUnitType(td, UNIT_TYPE_DEAD)
                endif
                if not finish then
                    set r = RoundReal(r + 0.03, 2)
                    if paused then
                        call DebugUnit2(td) // пауза цели держится до стомпа
                    endif
                    if phase == 0 then
                        // РЫВОК К ТОЧКЕ. ПКМ: новый клик / зажатая ПКМ -> новое направление (точка дальше 50 от Рикардо).
                        if GetMouseX(owner) != mx or GetMouseY(owner) != my then
                            set mx = GetMouseX(owner)
                            set my = GetMouseY(owner)
                            if SR3(c, mx, my) > 50.0 then
                                set fa = GAngle2(c, mx, my)
                            endif
                        endif
                        call SetUnitFacing(c, fa*bj_RADTODEG)
                        set k = 0
                        loop
                            // ПОИСК: ближайший враг в RicardoT2_Catch (180) от Рикардо; нет — шаг рывка и ещё раз.
                            set td = null
                            set d = RicardoT2_Catch + 1.0
                            call GroupEnumUnitsInRange(RicardoGroup, GetUnitX(c), GetUnitY(c), RicardoT2_Catch, NoDecor_Cond) // 180
                            loop
                                set e = FirstOfGroup(RicardoGroup)
                                exitwhen e == null
                                call GroupRemoveUnit(RicardoGroup, e)
                                if SpellBool(e) and IsUnitEnemy(e, owner) and SR2(c, e) < d then
                                    set d = SR2(c, e)
                                    set td = e
                                endif
                            endloop
                            exitwhen td != null or k == 1
                            set f = RMinBJ(RicardoT2_DashSpeed*0.03, RicardoT2_Range - fd)
                            set ang = GetUnitX(c) + f*Cos(fa)
                            set dist = GetUnitY(c) + f*Sin(fa)
                            if f <= 0.0 or not PathableCheck(ang, dist) then
                                set finish = true
                            else
                                set fd = fd + f
                                call RicardoMove(c, ang, dist)
                            endif
                            exitwhen finish
                            set k = k + 1
                        endloop
                        if r == 0.09 or r == 0.24 or r == 0.39 or r == 0.54 then
                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_RicardoVFX_BackDash.mdx", GetUnitX(c), GetUnitY(c), fa*bj_RADTODEG, 1.0, 1.3, 30.0))
                        endif
                        if td != null and not finish then
                            // ЗАХВАТ: пробил насквозь, раскручивает цель вокруг себя и взлетает. Метка — под целью, дальше её ведёт курсор.
                            set phase = 1
                            set r = 0.0
                            set bt = 0
                            call this.RicardoT2_CloseWindow()
                            // Рикардо неуязвим с захвата до конца каста (на рывке был уязвим).
                            call SaveInteger(hs, GetHandleId(c), KEY_INVUL, 1)
                            call UnitAddAbility(c, 'Avul')
                            call SaveInteger(hs, GetHandleId(td), KEY_INVUL, 1)
                            if SpellBool(td) then
                                call StunUnit(c, td, 3.0)
                            endif
                            set a = GAngle(c, td)
                            set x = GetUnitX(td)
                            set y = GetUnitY(td)
                            set mark = EffectSpawn(RicardoT2_AimModel, x, y, 0.0, 1.0, 0.01, 3.0)
                            call ScaleEffDummy(mark, 0.3, 0.01, RicardoT2_Aoe*RicardoT2_AimSize/512.0) // кольцо = радиус удара 450 x 1.0
                            set f = RicardoT2_CarrySpeed*RicardoT2_Grab + 300.0
                            call SetMouseX(owner, GetUnitX(c) + f*Cos(fa))
                            call SetMouseY(owner, GetUnitY(c) + f*Sin(fa))
                            call StartSpellUnit2(td) // пара: StopSpellUnit2(td) на стомпе или при обрыве
                            set paused = true
                            set p2 = GetOwningPlayer(td)
                            call SetUnitTimeScale(c, 0.6)
                            call SetUnitAnimationByIndex(c, RicardoT2_JumpAnim) // 7
                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_RicardoVFX_PunchSweep.mdx", GetUnitX(c), GetUnitY(c), a*bj_RADTODEG, 1.0, 1.2, 60.0))
                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_purple wave explosion.mdx", GetUnitX(c), GetUnitY(c), 0.0, 1.0, 0.7, 0.0))
                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_az_hitheavy.mdx", GetUnitX(td), GetUnitY(td), a*bj_RADTODEG, 0.5, 1.6, 60.0))
                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_BY_Wood_Effect_Order_DanGe_Stf_DaJi_1_3Purple.mdx", GetUnitX(td), GetUnitY(td), a*bj_RADTODEG, 1.2, 1.0, 60.0))
                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_darkdustgroundeffect2fast.mdx", GetUnitX(c), GetUnitY(c), a*bj_RADTODEG, 1.0, 1.0, 0.0))
                            call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_VFX_DarkSlash.mdx", td, "chest"))
                            call MakeSound("war3mapImported\\Hero_Ricardo_T2_3")
                            call MakeSound("war3mapImported\\Hero_Ricardo_T2_2") // 1-я фраза RicardoT2-4 — на захвате
                            call SetUnitAnimation(td, "death")
                            call SetUnitTimeScale(td, 0.25)
                        endif
                    elseif phase == 1 then
                        // Подъём и перенос цели. ПКМ ведёт Рикардо и метку приземления.
                        if r <= RicardoT2_RiseTime then // 0.54
                            call SetFly(c, RicardoT2_JumpHeight*Sin(bj_PI*0.5*r/RicardoT2_RiseTime)) // 650
                        endif
                        if r >= RicardoT2_HoverAt and r < RicardoT2_HoverAt + 0.03 then // 0.6, один тик
                            call SetUnitTimeScale(c, 0.15) // зависание у вершины
                        endif
                        if r >= RicardoT2_Grab - RicardoT2_DiveSoundLead and r < RicardoT2_Grab - RicardoT2_DiveSoundLead + 0.03 then // 0.5, один тик
                            call MakeSound("war3mapImported\\Hero_Ricardo_T2_6") // свист пике (раньше на 1.00 — звучал уже после стомпа)
                        endif
                        if r == 0.03 or r == 0.18 then
                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_RicardoVFX_ThrowArc.mdx", GetUnitX(c), GetUnitY(c), (a + bj_PI*0.5*r/0.15)*bj_RADTODEG, 1.2, 1.1, GetUnitFlyHeight(c)))
                        endif
                        set d = GetMouseX(owner)
                        set dist = GetMouseY(owner)
                        set cx = GetUnitX(c)
                        set cy = GetUnitY(c)
                        set dx = d - cx
                        set dy = dist - cy
                        set f = SquareRoot(dx*dx + dy*dy)
                        if f > 0.0 then
                            set near = RMinBJ(f, RicardoT2_CarrySpeed*0.03)/f
                            if PathableCheck(cx + near*dx, cy + near*dy) then
                                set cx = cx + near*dx
                                set cy = cy + near*dy
                                call RicardoMove(c, cx, cy)
                            endif
                        endif
                        // Ограничиваем метку от новой позиции героя после шага.
                        set dx = d - cx
                        set dy = dist - cy
                        set f = SquareRoot(dx*dx + dy*dy)
                        set near = 1.0
                        if f > RicardoT2_Throw then
                            set near = RicardoT2_Throw/f
                        endif
                        if not PathableCheck(cx + near*dx, cy + near*dy) then
                            set far = near
                            set near = 0.0
                            set k = 0
                            loop
                                exitwhen k == 8
                                set f = (near + far)*0.5
                                if PathableCheck(cx + f*dx, cy + f*dy) then
                                    set near = f
                                else
                                    set far = f
                                endif
                                set k = k + 1
                            endloop
                        endif
                        set x = cx + near*dx
                        set y = cy + near*dy
                        call BlzSetSpecialEffectPosition(mark, x, y, 3.0)
                        if SR3(c, x, y) > 10.0 then
                            set a = GAngle2(c, x, y)
                        endif
                        // Молнии с неба в метку (каждые 0.24 с).
                        set bt = bt - 1
                        if bt <= 0 then
                            set bt = R2I(RicardoT2_BoltEvery/0.03 + 0.5) // 8 тиков
                            call DestroyEffect(EffectSpawn(RicardoT_BoltModel, x, y, GetRandomReal(0, 359), 1.3, 0.8, 0.0))
                        endif
                        // ЦЕЛЬ В РУКЕ: первые 0.3 с делает оборот вокруг Рикардо, потом перед ним (в сторону метки).
                        set ang = a + 2.0*bj_PI*RMinBJ(1.0, r/RicardoT2_Spin)
                        call SetUnitFacing(c, ang*bj_RADTODEG)
                        call RicardoMove(td, GetUnitX(c) + RicardoT2_HoldDist*Cos(ang), GetUnitY(c) + RicardoT2_HoldDist*Sin(ang)) // 90
                        call SetFly(td, GetUnitFlyHeight(c) + RicardoT2_BodyRise(r))
                        if r >= RicardoT2_Grab then // 1.00 — переход 1 -> 2 (один раз)
                            // ПИКЕ ВМЕСТЕ: метка зафиксирована, Рикардо с целью в руках падает в неё за 0.3 с
                            // (обе точки сходятся в одну к 1.30); анимация 7 продолжается — полулёжа с захватом к удару.
                            set phase = 2
                            call this.RicardoT2_FreeMouse()
                            set tx = GetUnitX(td)
                            set ty = GetUnitY(td)
                            set th = GetUnitFlyHeight(td)
                            set mx = GetUnitX(c) // старт Рикардо (mx/my после рывка свободны)
                            set my = GetUnitY(c)
                            set drop = GetUnitFlyHeight(c)
                            call SetUnitFacing(c, a*bj_RADTODEG)
                            call DestroyEffect(EffectSpawn(RicardoT2_PillarModel, x, y, a*bj_RADTODEG, 1.6, 0.7, 0.0))
                            // анимация 7 на ~0.50 с, поза с захватом — с 0.70 с
                            call SetUnitTimeScale(c, RicardoT2_DiveAnimSpeed)
                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_RicardoVFX_ThrowArc.mdx", GetUnitX(c), GetUnitY(c), a*bj_RADTODEG, 1.4, 1.2, GetUnitFlyHeight(c)))
                            call MakeSound("war3mapImported\\Hero_Ricardo_T2_4")
                            call MakeSound("war3mapImported\\Hero_Ricardo_T2_10") // 2-я фраза RicardoT2-4 — на броске (единственный вызов TT10)
                        endif
                    elseif phase == 2 then
                        // ПИКЕ (1.00 .. 1.30): одна кривая с ускорением f^2; Рикардо летит в метку, цель — у него в руках,
                        // отступ захвата (tx/ty от Рикардо) сходится в 0: в землю оба влетают в одну точку.
                        set f = RMinBJ(1.0, (r - RicardoT2_Grab)/RicardoT2_DiveTime) // 0.3
                        set f = f*f
                        set d = mx + (x - mx)*f
                        set dist = my + (y - my)*f
                        call RicardoMove(c, d, dist)
                        call SetFly(c, drop*(1.0 - f))
                        call RicardoMove(td, d + (tx - mx)*(1.0 - f), dist + (ty - my)*(1.0 - f))
                        call SetFly(td, th*(1.0 - f))
                    endif
                    if phase == 2 and r >= RicardoT2_Grab + RicardoT2_DiveTime then // 1.30 — переход 2 -> 3 (один раз)
                        // СТОМП: урон и стан проходят ровно один раз — фаза сразу становится 3.
                        set phase = 3
                        call SetFly(c, 0.0)
                        call SetFly(td, 0.0)
                        call RicardoMove(td, x, y)
                        if paused then
                            call StopSpellUnit2(td) // пауза с захвата снята (дальше — стан 2 с)
                            set paused = false
                        endif
                        call SetUnitTimeScale(td, 1.0) // после замедленной анимации захвата
                        call SetUnitAnimation(td, "stand")
                        if mark != null then
                            call DestroyEffect(mark)
                            set mark = null
                        endif
                        call SaveInteger(hs, GetHandleId(td), KEY_INVUL, 0)
                        call SetUnitTimeScale(c, 1.0)
                        call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_Ricardo_Charge.mdx", c, "foot right"))
                        // Косые столбы вдоль пике, кристаллы, молнии (кадры 85–130 гифки) + прежний удар о землю.
                        call DestroyEffect(EffectSpawn(RicardoT2_PillarModel, x, y, a*bj_RADTODEG, 1.0, 1.15, 0.0))
                        call DestroyEffect(EffectSpawn(RicardoT_CrystalModel, x, y, GetRandomReal(0, 359), 1.0, RicardoT2_Aoe/320.0, 0.0)) // до 300 x 1.4
                        call DestroyEffect(EffectSpawn(RicardoT_LightningModel, x, y, GetRandomReal(0, 359), 0.9, RicardoT2_Aoe/300.0, 0.0))
                        call DestroyEffect(EffectSpawn(RicardoT_BoltModel, x, y, GetRandomReal(0, 359), 1.0, 1.0, 0.0))
                        call DestroyEffect(EffectSpawn("war3mapimported\\wos_saberalterqcpurple.mdx", x, y, GetRandomReal(0, 359), 0.75, 2.75, 0))
                        call DestroyEffect(EffectSpawn("war3mapImported\\wos_ZarakiWCrack1.mdx", x, y, GetRandomReal(0, 359), 1.25, 1.3, 0))
                        call DestroyEffect(EffectSpawn("war3mapImported\\wos_UltimateDarkFlash.mdx", x, y, GetRandomReal(0, 359), 1.0, 1.2, 0.0))
                        set k = 0
                        loop
                            exitwhen k > 1
                            call EffectSpawn2("war3mapImported\\wos_kamni_lite.mdx", x, y, GetRandomReal(0, 359), 1.5 - k*0.1, 0.8 + k*0.4, 0, 0.35)
                            call DestroyEffect(EffectSpawn("war3mapimported\\wos_T_dustgaraa2.mdx", x, y, GetRandomReal(0, 359), 2.35 - k*0.2, 2.0 + k*0.8, 0))
                            set k = k + 1
                        endloop
                        set shake = true
                        call CameraSetEQNoiseForPlayer(p1, RicardoT_ShakeHit) // 6 — резкий рывок на ударе, через 0.3 с слабее (3)
                        if p2 != null and p2 != p1 then
                            call CameraSetEQNoiseForPlayer(p2, RicardoT_ShakeHit)
                        endif
                        call GroupEnumUnitsInRange(RicardoGroup, x, y, RicardoT2_Aoe, NoDecor_Cond) // RicardoT2_Aoe = 450
                        loop
                            set e = FirstOfGroup(RicardoGroup)
                            exitwhen e == null
                            call GroupRemoveUnit(RicardoGroup, e)
                            if SpellBool(e) and IsUnitEnemy(e, owner) then
                                call DamageSource(RicardoT2_ID)
                                if e == td then
                                    call dmgphys(c, e, GetHeroStr(c, true)*RicardoT2_MainStr + Ricardo_HitPad) // Сила x 12
                                    call StunUnit(c, e, RicardoT2_MainStun) // 2
                                else
                                    call dmgphys(c, e, GetHeroStr(c, true)*RicardoT2_AoeStr + Ricardo_HitPad) // Сила x 9
                                    call StunUnit(c, e, RicardoT2_AoeStun) // 1
                                endif
                                // BLEED (только с изученной R): 5 срабатываний за 10 с, повтор — заново. Иммунитет к дебаффам (BuffUnit01 = 0) — нет.
                                if GetUnitAbilityLevel(c, RicardoR_ID) > 0 and BuffUnit01(c, e, RicardoBleedSpell_ID, "cripple", 1) > 0.0 then
                                    call SaveInteger(RicardoTable, GetHandleId(e), 0, RicardoBleed_Ticks) // 5
                                    call SaveUnitHandle(RicardoTable, GetHandleId(e), 1, c)
                                    call SaveReal(RicardoTable, GetHandleId(e), 12, RicardoBleed_Every) // 5
                                    call SaveReal(RicardoTable, GetHandleId(e), 17, RicardoBleed_Duration) // 10
                                    if LoadEffectHandle(RicardoTable, GetHandleId(e), 13) == null then
                                        call SaveEffectHandle(RicardoTable, GetHandleId(e), 13, AddSpecialEffectTarget("war3mapImported\\wos_blood impact.mdx", e, "origin"))
                                    endif
                                    call GroupAddUnit(RicardoBleeding, e)
                                    call RicardoTick_On(11)
                                    call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_blood impact.mdx", e, "chest"))
                                endif
                            endif
                        endloop
                        // Метки Vendetta сгорают у ВСЕХ врагов (урон выше уже получил бонус G-пассива).
                        call RicardoVendetta_ClearEnemies(owner)
                        call DestroyEffect(EffectSpawn("war3mapImported\\wos_T_kyaru_skill02purple.mdx", x, y, a*bj_RADTODEG, 1.2, 0.9, 0.0))
                        call DestroyEffect(EffectSpawn("war3mapImported\\wos_OPm (513)purple.mdx", x, y, 0.0, 1.5, 1, 0.0))
                        call DestroyEffect(EffectSpawn("war3mapImported\\wos_YC_Shockwave_b.mdx", x, y, 0.0, 1.0, 2, 0.0))
                        call DecorRemove(c, x, y, RicardoT2_Aoe, RicardoT2_Decor) // RicardoT2_Aoe = 450, RicardoT2_Decor = 100
                        call VisionTimed(owner, x, y, RicardoT2_Aoe*1.5, 3.0)
                        call MakeSound("war3mapImported\\Hero_Ricardo_T2_7")
                    endif
                    if shake and r == RoundReal(RicardoT2_Grab + RicardoT2_DiveTime + RicardoT_ShakeHitTime, 2) then // короткая тряска при ударе закончилась
                        // ТРЯСКА слабее после рывка на ударе: RicardoT2_Shake (3) до конца RicardoT2_ShakeTime.
                        call CameraSetEQNoiseForPlayer(p1, RicardoT2_Shake)
                        if p2 != null and p2 != p1 then
                            call CameraSetEQNoiseForPlayer(p2, RicardoT2_Shake)
                        endif
                    endif
                    if phase == 3 and r >= RicardoT2_End then // 1.81
                        set finish = true
                    endif
                endif
                if finish and phase != 4 then
                    // КОНЕЦ КАСТА: неуязвимость и полёт сняты, курсор отпущен, аура и крепление сняты.
                    call SaveInteger(hs, GetHandleId(c), KEY_INVUL, 0)
                    if phase >= 1 and GetUnitTypeId(c) != 0 and not (roundEnded and RectContainsUnit(gg_rct_Base, c)) then
                        call UnitRemoveAbility(c, 'Avul') // с захвата; на базе уже действует её неуязвимость
                    endif
                    call SetFly(c, 0.0)
                    call SetUnitTimeScale(c, 1.0)
                    if td != null and phase >= 1 then
                        call SaveInteger(hs, GetHandleId(td), KEY_INVUL, 0)
                        call SetFly(td, 0.0)
                        if paused then
                            call StopSpellUnit2(td) // T2 оборвана до стомпа
                            set paused = false
                        endif
                        call SetUnitTimeScale(td, 1.0)
                        if phase < 3 then
                            call SetUnitAnimation(td, "stand")
                        endif
                    endif
                    if mark != null then
                        call DestroyEffect(mark)
                        set mark = null
                    endif
                    if ww != null then
                        call DestroyEffect(ww)
                        set ww = null
                    endif
                    if aura != null then
                        call DestroyEffect(aura)
                        set aura = null
                    endif
                    call this.RicardoT2_FreeMouse()
                    call StopSpellUnit2(c)
                    if not roundEnded and phase == 0 and GetUnitTypeId(c) != 0 then
                        // ПРОМАХ: никого не задел — окно T2 остаётся (кнопка T2 явно возвращается), КД 8 с поверх КД из CastCheck.
                        if LoadInteger(RicardoTable, GetHandleId(c), 9) != 0 then
                            call Ricardo_ShowT2(c, true) // уже показана — ничего не делает
                        endif
                        call BlzStartUnitAbilityCooldown(c, RicardoT2_ID, RicardoT2_MissCooldown) // 8
                    endif
                    if shake and not roundEnded then
                        set phase = 4 // экземпляр живёт, пока трясётся экран
                        set finish = false
                    endif
                endif
                if phase == 4 and r >= RicardoT2_Grab + RicardoT2_DiveTime + RicardoT2_ShakeTime then // 1.30 + 1
                    set finish = true
                endif
                if finish then
                    // КОНЕЦ: тряска снята.
                    if shake then
                        call CameraClearNoiseForPlayer(p1)
                        if p2 != null and p2 != p1 then
                            call CameraClearNoiseForPlayer(p2)
                        endif
                    endif
                    set p1 = null
                    set p2 = null
                    set c = null
                    set td = null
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

        // По точке (A19Z — Point Target); если всё же прожата по юниту — рывок в его сторону.
        static method RicardoT2_Start takes unit NewC, unit NewU returns nothing
            local thistype this = thistype.create()
            set MUI_RicardoT2 = MUI_RicardoT2 + 1
            set m_RicardoT2[MUI_RicardoT2] = this
            set c = NewC
            set td = null
            set phase = 0
            set r = 0.0
            set fd = 0.0
            set bt = 0
            set paused = false
            set mark = null
            set shake = false
            set p1 = GetOwningPlayer(c)
            set p2 = null
            // Направление — на точку/юнит каста (событие каста ещё активно: зовётся из CastCheck).
            if NewU != null then
                set mx = GetUnitX(NewU)
                set my = GetUnitY(NewU)
            else
                set mx = GetSpellTargetX()
                set my = GetSpellTargetY()
            endif
            if SR3(c, mx, my) > 10.0 then
                set fa = GAngle2(c, mx, my)
            else
                set fa = GetUnitFacing(c)*bj_DEGTORAD
            endif
            set a = fa
            call SetUnitFacing(c, fa*bj_RADTODEG)
            // Мышь: точка по направлению рывка, чтобы старый клик не развернул его; ПКМ дальше крутит (триггер W).
            set mx = GetUnitX(c) + RicardoT2_Range*Cos(fa)
            set my = GetUnitY(c) + RicardoT2_Range*Sin(fa)
            call SetMouseX(p1, mx)
            call SetMouseY(p1, my)
            set rmb = true
            call RicardoW.RicardoW_MouseAcquire(p1)
            set ww = AddSpecialEffectTarget(Ricardo_WindwalkModel, c, "chest")
            set aura = AddSpecialEffectTarget(RicardoT2_AuraModel, c, "origin")
            // 02.12: каст окно НЕ закрывает — закрывает захват (RicardoT2_CloseWindow); промах -> КД 8 с.
            // На рывке Рикардо уязвим (02.12); неуязвимость — с захвата цели.
            call StartSpellUnit2(c)
            call SetUnitTimeScale(c, 1.3)
            call SetUnitAnimationByIndex(c, 11) // как рывок W
            call VisionTimed(p1, GetUnitX(c) + 600.0*Cos(fa), GetUnitY(c) + 600.0*Sin(fa), 700.0, 3.0)
            call MakeSound("war3mapImported\\Hero_Ricardo_T2_5")
            call MakeSound("war3mapImported\\Hero_Ricardo_T2_3")
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_zk_shiki_dash.mdx", GetUnitX(c), GetUnitY(c), fa*bj_RADTODEG, 1.0, 0.40, 100.0))
            call DestroyEffect(EffectSpawn(RicardoT_BoltModel, GetUnitX(c), GetUnitY(c), GetRandomReal(0, 359), 1.3, 0.6, 0.0))
            if MUI_RicardoT2 == 0 then
                call RicardoTick_On(6)
            endif
        endmethod
    endstruct

    // ==================== G: Payback ====================
    // КАК РАБОТАЕТ G:
    //   Start  стойка 1.5 с (Spell + бафф B08C, обновляется на 0.75), щит 15% потерянного HP на 3 с (RicardoTable 4/5, кольцо на герое).
    //   DmgSys: враг-герой ударил в стойке -> phase = 1: Рикардо неуязвим (KEY_INVUL + Avul), рывок к врагу 2600/с.
    //   Loop   касание -> контратака Сила x 3, Bleed, снятие всех дебаффов (spell five); неуязвимость снята.
    //          КОНЕЦ на 3 с (щит снимается).
    struct RicardoG
        private static integer array m_RicardoG
        private static integer MUI_RicardoG = -1
        unit c
        unit td // кого контратакуем (null — ещё никого)
        integer phase // 0 стойка, 1 рывок, 2 после удара
        real r
        real r2 
        real phaseR // время в фазе рывка
        real counterStr
        effect e // кольцо щита
        effect ww // крепление Ricardo_WindwalkModel на всё G (3 с)

        static method RicardoG_Loop takes nothing returns nothing
            local thistype this
            local integer i = 0
            local integer h
            local real dist
            local real ang
            loop
                exitwhen i > MUI_RicardoG
                set this = m_RicardoG[i]
                set h = GetHandleId(c)
                if GetUnitTypeId(c) != 0 and not IsUnitType(c, UNIT_TYPE_DEAD) and GetWidgetLife(c) > 0.405 and r < RicardoG_ShieldTime then // 3
                    set r = RoundReal(r + 0.03, 2)
                    if phase == 0 then 
                    if r2 > 0.24 then 
                    set r2 = 0
                    call DestroyEffect(AddSpecialEffectTarget(RicardoG_ShieldModel, c, "origin"))
                    else
                    set r2 = r2 + 0.03
                    endif
                    endif
                    if phase == 1 then
                        // РЫВОК К ОБИДЧИКУ: неуязвим (KEY_INVUL ставит DmgSys, Avul — здесь на первом тике рывка).
                        if phaseR == 0.0 then
                            call UnitAddAbility(c, 'Avul')
                        endif
                        set phaseR = phaseR + 0.03
                        if GetUnitTypeId(td) == 0 or IsUnitType(td, UNIT_TYPE_DEAD) or GetWidgetLife(td) <= 0.405 or phaseR > Ricardo_DashTime then // 0.6
                            set phase = 2
                            call SaveInteger(hs, h, KEY_INVUL, 0)
                            call UnitRemoveAbility(c, 'Avul')
                            call StopSpellUnit2(c)
                        else
                            set dist = SR2(c, td)
                            set ang = GAngle(c, td)
                            call SetUnitFacing(c, ang*bj_RADTODEG)
                            if dist > Ricardo_Contact then // 130
                                call MoveUnit(c, RMinBJ(RicardoG_DashSpeed*0.03, dist - Ricardo_Contact + 1.0), ang) // 2600
                            endif
                            if SR2(c, td) <= Ricardo_Contact + 1.0 then
                                // КОНТРАТАКА.
                                set phase = 2
                                call SaveInteger(hs, h, KEY_INVUL, 0)
                                call UnitRemoveAbility(c, 'Avul')
                                call DebuffClear(c)
                                call SetUnitTimeScale(c, 1.5)
                                call SetUnitAnimationByIndex(c, 8) // spell five
                                if SpellBool(td) then
                                    call DamageSource(RicardoG_ID)
                                    call dmgphys(c, td, GetHeroStr(c, true)*counterStr + Ricardo_HitPad)
                                endif
                                // BLEED (только с изученной R): 5 срабатываний за 10 с, повтор — заново. Иммунитет к дебаффам (BuffUnit01 = 0) — нет.
                                if GetUnitAbilityLevel(c, RicardoR_ID) > 0 and SpellBool(td) and IsUnitEnemy(td, GetOwningPlayer(c)) then
                                    if BuffUnit01(c, td, RicardoBleedSpell_ID, "cripple", 1) > 0.0 then
                                        call SaveInteger(RicardoTable, GetHandleId(td), 0, RicardoBleed_Ticks) // 5
                                        call SaveUnitHandle(RicardoTable, GetHandleId(td), 1, c)
                                        call SaveReal(RicardoTable, GetHandleId(td), 12, RicardoBleed_Every) // 5
                                        call SaveReal(RicardoTable, GetHandleId(td), 17, RicardoBleed_Duration) // 10
                                        if LoadEffectHandle(RicardoTable, GetHandleId(td), 13) == null then
                                            call SaveEffectHandle(RicardoTable, GetHandleId(td), 13, AddSpecialEffectTarget("war3mapImported\\wos_blood impact.mdx", td, "origin"))
                                        endif
                                        call GroupAddUnit(RicardoBleeding, td)
                                        call RicardoTick_On(11)
                                        call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_blood impact.mdx", td, "chest"))
                                    endif
                                endif
                                call DestroyEffect(EffectSpawn("war3mapImported\\wos_az_hitheavy.mdx", GetUnitX(td), GetUnitY(td), GetUnitFacing(c), 0.5, 1.6, 60.0))
                                call DestroyEffect(EffectSpawn("war3mapImported\\wos_BY_Wood_Effect_Order_DanGe_Stf_DaJi_1_3Purple.mdx", GetUnitX(td), GetUnitY(td), GetUnitFacing(c), 1.2, 1.0, 60.0))
                                call DecorRemove(c, GetUnitX(td), GetUnitY(td), 200.0, RicardoG_Decor) // RicardoG_Decor = 20
                                call MakeSound("war3mapImported\\Hero_Ricardo_G3")
                                call StopSpellUnit2(c)
                            endif
                        endif
                    elseif phase == 0 and r == 0.75 then
                        // Иконка стойки B08C (даммик на 1 с) обновляется — стойка длится 1.5 с.
                        call BuffUnit01(c, c, RicardoGuardSpell_ID, "bloodlust", 1)
                    elseif phase == 0 and r >= RicardoG_Guard then // 1.5
                        // СТОЙКА ЗАКОНЧИЛАСЬ БЕЗ УДАРА.
                        set phase = 2
                        call UnitRemoveAbility(c, 'B08C')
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
                        if GetUnitTypeId(c) != 0 then
                            call UnitRemoveAbility(c, 'Avul')
                        endif
                    endif
                    if phase == 0 then
                        if GetUnitTypeId(c) != 0 then
                            call UnitRemoveAbility(c, 'B08C')
                        endif
                        call StopSpellUnit2(c)
                    endif
                    if e != null then
                        call DestroyEffect(e)
                        set e = null
                    endif
                    call DestroyEffect(ww)
                    set ww = null
                    set c = null
                    set td = null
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
            set td = null
            set phase = 0
            set r = 0.0
            set phaseR = 0.0
            set counterStr = RicardoG_CounterStr + RicardoG_CounterStrStep*(GetUnitAbilityLevel(c, RicardoG_ID) - 1)
            call SaveInteger(RicardoTable, h, 6, this)
            call SaveReal(RicardoTable, h, 4, (GetUnitState(c, UNIT_STATE_MAX_LIFE) - GetWidgetLife(c))*RicardoG_ShieldMissing) // 15%
            set e = AddSpecialEffectTarget(RicardoG_ShieldModel, c, "origin")
            set ww = AddSpecialEffectTarget(Ricardo_WindwalkModel, c, "chest")
            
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
            if RicardoRoundResetPending then
                return
            endif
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
                call RicardoT2.RicardoT2_Loop(false)
            endif
            if RicardoTick_Active[7] then
                call RicardoG.RicardoG_Loop()
            endif
            if RicardoTick_Active[8] then
                call RicardoVengeance.RicardoVengeance_Loop(false)
            endif
            if RicardoTick_Active[9] then
                call RicardoVendetta_Loop()
            endif
            if RicardoTick_Active[10] then
                call RicardoRage.RicardoRage_Loop(false)
            endif
            if RicardoTick_Active[11] then
                call RicardoBleed_Loop()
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
        if RicardoMusic == null then // BGM заранее: первый запуск не ждёт декодирования mp3
            set RicardoMusic = CreateSound("war3mapImported\\Hero_Ricardo_Music1.mp3", false, false, false, 10, 10, "DefaultEAXON")
        endif
        if GetUnitAbilityLevel(hero, RicardoT2_ID) == 0 then
            call UnitAddAbility(hero, RicardoT2_ID)
            call UnitMakeAbilityPermanent(hero, true, RicardoT2_ID)
        endif
        call Ricardo_ShowT2(hero, false) // T2 недоступна до окна мести
    endfunction

    // TEST (Escape): КД пассива и T2 сбросить. Адаптер TEST сам снимает КД Q..G.
    // 02.12: окно T2 Escape больше НЕ закрывает (T2 живёт до захвата или конца раунда; метки — стрелка вниз).
    function Ricardo_ResetForTest takes unit hero returns nothing
        call Ricardo_Register(hero)
        call SaveReal(RicardoTable, GetHandleId(hero), 7, 0.0)
        call BlzEndUnitAbilityCooldown(hero, RicardoT2_ID)
        // BGM не трогаем: играет до конца трека, следующее окно T2 включит его снова.
    endfunction

    private function Ricardo_ApplyRoundReset takes nothing returns nothing
        call RicardoVengeance.RicardoVengeance_Loop(true)
        call RicardoT2.RicardoT2_Loop(true)
        call RicardoRage.RicardoRage_Loop(true)
        call RicardoVendetta_ClearAll()
        if RicardoMusic != null then
            call StopSound(RicardoMusic, false, true)
        endif
        set RicardoMusicEnd = 0.0
        set RicardoActivationVoiceEnd = 0.0
        set RicardoRoundResetPending = false
    endfunction

    // PrepareStart работает с фреймами. Хуки видимости и отмена каста идут
    // с отдельного 0-секундного таймера, как общий сброс героев на базе.
    function Ricardo_RoundEnd takes nothing returns nothing
        set RicardoRoundResetPending = true
        call TimerStart(RicardoRoundResetTimer, 0.0, false, function Ricardo_ApplyRoundReset)
    endfunction

    // TEST: стрелка вниз — снять все метки Vendetta.
    private function Ricardo_TestArrowDown takes nothing returns nothing
        call RicardoVendetta_ClearAll()
        call DisplayTimedTextToPlayer(GetTriggerPlayer(), 0, 0, 2.0, "Vendetta: все метки сняты")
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
        static if not LIBRARY_TestHeroAdapter then
            if CondArena != 1 then
                return
            endif
        endif
        call Ricardo_Register(hero)
        call RicardoT2.RicardoT2_Start(hero, target)
    endfunction

    function RicardoG_Start takes unit hero returns nothing
        call Ricardo_Register(hero)
        call RicardoG.RicardoG_Start(hero)
    endfunction

    private function InitRicardoSpells takes nothing returns nothing
        local trigger t
        local integer i = 0
        set RicardoF_CooldownSlots[0] = RicardoQ_ID
        set RicardoF_CooldownSlots[1] = RicardoW_ID
        set RicardoF_CooldownSlots[2] = RicardoE_ID
        set RicardoF_CooldownSlots[3] = RicardoR_ID
        set RicardoF_CooldownSlots[4] = RicardoT_ID
        set RicardoF_CooldownSlots[5] = RicardoG_ID
        // Баффы меток 1..10 (object-data/ricardo-vendetta-ids.json).
        set RicardoVendettaSpell_IDs[1] = 'A1A7'
        set RicardoVendettaBuff_IDs[1] = 'B08B'
        set RicardoVendettaSpell_IDs[2] = 'A1BC'
        set RicardoVendettaBuff_IDs[2] = 'B094'
        set RicardoVendettaSpell_IDs[3] = 'A1BD'
        set RicardoVendettaBuff_IDs[3] = 'B095'
        set RicardoVendettaSpell_IDs[4] = 'A1BE'
        set RicardoVendettaBuff_IDs[4] = 'B096'
        set RicardoVendettaSpell_IDs[5] = 'A1BF'
        set RicardoVendettaBuff_IDs[5] = 'B097'
        set RicardoVendettaSpell_IDs[6] = 'A1C0'
        set RicardoVendettaBuff_IDs[6] = 'B098'
        set RicardoVendettaSpell_IDs[7] = 'A1C1'
        set RicardoVendettaBuff_IDs[7] = 'B099'
        set RicardoVendettaSpell_IDs[8] = 'A1C2'
        set RicardoVendettaBuff_IDs[8] = 'B09A'
        set RicardoVendettaSpell_IDs[9] = 'A1C3'
        set RicardoVendettaBuff_IDs[9] = 'B09B'
        set RicardoVendettaSpell_IDs[10] = 'A1C4'
        set RicardoVendettaBuff_IDs[10] = 'B09C'
        call TimerStart(RicardoClock, 1000000.0, false, null)
        // Только в TEST-карте (библиотека TestHeroAdapter есть лишь там): стрелка вниз снимает метки Vendetta.
        static if LIBRARY_TestHeroAdapter then
            set t = CreateTrigger()
            loop
                exitwhen i > 11
                call TriggerRegisterPlayerKeyEventBJ(t, Player(i), bj_KEYEVENTTYPE_DEPRESS, bj_KEYEVENTKEY_DOWN)
                set i = i + 1
            endloop
            call TriggerAddAction(t, function Ricardo_TestArrowDown)
        endif
        set t = null
    endfunction
endlibrary
