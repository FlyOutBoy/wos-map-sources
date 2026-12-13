library AltairSpells initializer InitAltairSpells uses GearSystems, AAADest
    // =====================================================================================================
    // ALTAIR (Re:Creators), TEST-герой. Дизайн: Google Doc «Altair - Military Uniform Princess».
    // Две формы, переключаются G / SG (после смены 10 с нельзя переключиться обратно):
    //   Holopsicon      Q W E R T F G         — контроль поля, помощь и союзникам, и врагам.
    //   Sword Princess  SQ SW SE SR ST SF SG  — бой мечами, способности платят стаками мечей.
    //
    // КАК ЧИТАТЬ ФАЙЛ. Каждая способность = struct с понятным именем и двумя главными методами:
    //   AltairQ.AltairQ_Start  каст: заполняет экземпляр, ставит его в список, включает тик героя;
    //   AltairQ.AltairQ_Loop   тик 0.03 с: вся жизнь способности по времени (r == 0.15 — что-то случилось
    //                          на 0.15 с) и её конец (чистка + удаление из списка).
    // Цепочка вызова:  CastCheck.j -> функция AltairQ_Start (низ файла) -> AltairQ.AltairQ_Start
    //                  таймер героя 0.03 (AltairTick) -> AltairTick_Loop -> AltairQ.AltairQ_Loop
    // Если у способности несколько стадий (R), каждая стадия — отдельный метод StageN_<Что делает>.
    //
    // Как у Tomioka/Kyoraku: один таймер 0.03 на героя (AltairTick_On(k)/AltairTick_Off(k), k — номер способности),
    //   он идёт только пока хоть одна способность активна; список экземпляров m_<Имя>[0..MUI_<Имя>];
    //   удаление из середины — последний ставится на место удалённого, затем i = i - 1.
    //   Время r округляется RoundReal(r + 0.03, 2), поэтому сравнения r == 0.3 точные.
    // Поля: c = Altair, x/y = точка, r = прошло секунд, rmax = длительность, e = эффект, dmg = урон.
    // Движение: эффекты-снаряды — MoveEff2 (и конец, если следующая точка вне арены, PathableCheck);
    //   юниты — MoveUnit / MUE из GearSystems2. Эффекты создаются EffectSpawn / EffectSpawn3.
    // Справа от строк, где используются глобалы настроек, в комментарии написаны их значения.
    //
    // AltairTable (своя хеш-таблица) на герое: 0 AltairHero, 2 AltairR (запас копий), 3 AltairT, 4 AltairF,
    //   5 AltairSE, 6 AltairSR, 7 AltairST, 9 AltairWAura; на любом юните: 8 номер залпа R, который его уже задел.
    // Тип урона (typedmg, как в DmgSys): 0 атака, 1 магический, 2 физический, остальное — чистый.
    // =====================================================================================================
    globals
        // ==================== ТИК ГЕРОЯ (как у Tomioka) ====================
        // Номера k: 0 AltairSword, 1 AltairQBullet, 2 AltairQ, 3 AltairW, 5 AltairE, 6 AltairRVolley,
        //           7 AltairRCopy, 8 AltairR, 9 AltairT, 10 AltairF, 12 AltairSQ, 13 AltairSE,
        //           14 AltairSR, 15 AltairSTSword, 16 AltairST, 17 AltairHero (+ AltairTrain_Watch), 18 AltairVoice, 19 AltairWAura,
        //           20 AltairTrain (восстановленный E поезд), 21 AltairWCounter (меч щита W). GW и мечи GW — на своих таймерах (t_AltairGW, t_AltairGW_Blade).
        private timer AltairTick_Timer = CreateTimer()
        private boolean array AltairTick_Active
        private integer AltairTick_Users = 0
        private code AltairTick_Callback = null // задаёт AltairTick_Loop.onInit

        // ==================== COMMON ====================
        integer Altair_ID = 'H004'
        private hashtable AltairTable = InitHashtable()
        private group AltairGroup = CreateGroup() // общая группа перебора: заполняется и сразу опустошается
        private rect AltairEnumRect = Rect(0.0, 0.0, 0.0, 0.0) // общий прямоугольник для перебора декора
        private location AltairLoc = Location(0.0, 0.0) // для чтения высоты земли (AltairGroundZ)
        // Параметры для Enum-callback'ов декора: callback не принимает аргументов, поэтому всё через глобалы.
        private real AltairEnumX = 0.0
        private real AltairEnumY = 0.0
        private real AltairEnumRadius = 0.0
        private integer AltairEnumMaxClass = 0 // R: декор какого класса максимум можно забрать
        private boolean AltairEnumTrain = false // R: можно ли забрать поезд
        private integer array AltairHoloAbility // слоты 0-6 = Q W E R T F G (Holopsicon)
        private integer array AltairSwordAbility // слоты 0-6 = SQ SW SE SR ST SF SG (Sword Princess)
        integer Altair_FormHolopsicon = 0
        integer Altair_FormSword = 1
        real Altair_SwitchLock = 10.0 // КД G и SG после смены формы

        // ==================== Q: PPSH Spray (Holopsicon) ====================
        integer AltairQ_ID = 'A11E'
        real AltairQ_DamageIntBase = 1.0 // урон: 100 + Int x (1/2/3/4/5) физ. за 4 импульса (15.11; было Int x 3..7 + 75..175)
        real AltairQ_DamageIntStep = 1.0
        real AltairQ_DamageStatic = 100.0
        real AltairQ_DamageStaticStep = 0.0
        real AltairQ_Aoe = 300.0
        real AltairQ_LineStartAoe = 0.3 // линия урона от Altair до точки: радиус у Altair = 30% Aoe, к точке плавно до 100%
        real AltairQ_Decor = 20.0 // урон по декору
        real AltairQ_Stun = 0.5
        real AltairQ_DamageAt = 0.15 // на этой секунде урон
        real AltairQ_SprayTime = 0.6 // сколько длится очередь (пуля каждый тик)
        real AltairQ_BulletSpeed = 2600.0

        // ==================== W: Third / Ninth Movement (Holopsicon) ====================
        integer AltairW_ID = 'A11F'
        real AltairW_Speed = 3000.0 // скорость рывка
        real AltairW_Decor = 20.0
        real AltairW_ContactRange = 90.0 // на этой дистанции до цели — прибытие
        real AltairW_MaxDashTime = 0.93 // 08.12b: ~2750 (31x90); before 1.0 // 08.12: ~3000 (33 тика x 90), было 1.2 (~3600); рывок обрывается, если не догнал за это время
        real AltairW_Duration = 3.0 // блок союзника + лечение во времени: 3/4/5/6/7 с
        real AltairW_DurationStep = 1.0
        real AltairW_HealIntBase = 1.0 // лечение за всё время: Int x (1 + 0.25/ур.)
        real AltairW_HealIntStep = 0.25
        real AltairW_DamageIntBase = 1.0 // урон врагу: 100 + Int x (1/2/3/4/5) физ. (15.11; было Int x (2 + 0.4/ур.) + 50 + 25/ур.)
        real AltairW_DamageIntStep = 1.0
        real AltairW_DamageStatic = 100.0
        real AltairW_DamageStaticStep = 0.0
        // Эффекты рывка W (даммики: анимация по индексу работает только у юнита).
        constant string AltairW_FxModel = "war3mapImported\\wos_YC_HiyukiSprint.mdx"
        constant real AltairW_FxHeight = 50.0
        real AltairW_FxBack = 500.0 // на сколько позади цели (со стороны Altair) появляется летящий эффект
        real AltairW_FxSpeed = 5250.0 // скорость полёта эффекта к цели
        constant string AltairW_Fx2Model = "war3mapImported\\wos_file00000354.mdx"
        real AltairW_Fx2Back = 350.0
        real AltairW_Fx2Time = 1.5 // сколько живёт второй эффект
        constant integer AltairW_ShieldSpell_ID = 'A167'
        constant integer AltairW_ShieldBuff_ID = 'B076'
        constant real AltairW_ShieldMinDamage = 100.0
        integer AltairW_SelfShieldLevel = 25 // 16.11: с 25 ур. героя щит B076 получает и сама Altair — при касте W и на союзника, и на врага
        integer AltairW_DebuffSpell_ID = 'A168' // даммик (Slow без замедления): УСИЛЕННЫЙ дебафф B077 с 35 ур. героя, 3 с на всех уровнях
        integer AltairW_Debuff_ID = 'B077' // отмечает цель непрерывного снятия позитивных баффов
        real AltairW_ErasePeriod = 0.1 // «постоянно»
        integer AltairW_EnhancedLevel = 35 // с этого уровня героя Ninth Movement вешает B077
        real AltairW_EnhancedTime = 3.0 // длительность B077 (задана в объекте A168; здесь для справки)
        integer AltairW_PierceSpell_ID = 'A188' // даммик (Curse, как Toji T): дебафф B07D, уровни объекта 1..5 = 3..7 с; снимается диспелом
        integer AltairW_PierceLevel = 2 // 4 с (15.11)
        integer AltairW_PierceLevel35 = 5 // 7 с с AltairW_EnhancedLevel (35) уровня героя (+3 с)
        integer AltairW_Pierce_ID = 'B07D' // пока висит — все щиты цели пробиваются на 100% (LustSin в Systems2 профиля)
        // Щит союзника B076 (3 с): враг, ударивший союзника под щитом, получает падающий меч и урон через задержку.
        constant string AltairW_CounterModel = "war3mapImported\\wos_Moon_texiao_jundaozhouyu_01.mdl"
        // Модель: клинки x1.5 и анимация x1.5 быстрее запечены (tools/build_altair_w_counter_model.py):
        // клинки падают на 0.20-0.23 с, гаснут к 0.53 с, Death 1.33 с.
        real AltairW_CounterDelay = 0.21 // урон = момент, когда клинки достают цель
        real AltairW_CounterLife = 1.4 // сколько живёт эффект на груди врага (Death 1.33 с)
        real AltairW_CounterCooldown = 0.5 // один и тот же враг получает меч не чаще раза в 0.5 с
        private integer AltairW_CounterKey = StringHash("altair w counter") // IntegerCdKey на враге
        // Урон = урон W по врагу без статика: Int x (AltairW_DamageIntBase + AltairW_DamageIntStep/ур.) = Int x 1/2/3/4/5 физ.

        // ==================== E: Outline Origin (Holopsicon) ====================
        integer AltairE_ID = 'A120'
        real AltairE_Aoe = 747.5 // +15% (15.11; было 650)
        real AltairE_CooldownReduction = 5.0 // секунд снимается со всех КД всех юнитов в круге
        real AltairE_DamageIntBase = 1.5 // урон врагам: Int x (1.5 + 0.4/ур.) маг.
        real AltairE_DamageIntStep = 0.75
        real AltairE_AnimSpeed = 1.6 // скорость анимации каста (было 1.25)
        real AltairE_VoiceCooldown = 5.0 // озвучка E/SE не чаще раза в 5 с (на игрока)
        timer AltairE_VoiceClock = null // игровые часы для КД озвучки (TimerGetElapsed)
        real array AltairE_VoiceReadyAt // [pid] время часов, когда озвучка E снова доступна
        integer array AltairE_VoiceTurn // [pid] чередование реплик SE: GE1 -> GE2 -> GE1...
        real AltairE_DomeTime = 0.15 // на этой секунде появляется купол (было 0.24)
        real AltairE_StartTime = 0.27 // на этой секунде ОДИН импульс: урон, -КД, воскрешение декора (было 0.42)
        real AltairE_UnpauseTime = 0.42 // на этой секунде Altair снова управляема (раньше — только в конце)
        real AltairE_EndTime = 0.6 // death-анимация купола и конец (было 1.02)
        real AltairE_SphereScale = 1.25 // купол под AoE +15% (было 1.25)
        real AltairE_SphereHeight = 125.0 // купол приподнят над землёй
        real AltairE_BlockerRadius = 400.0 // юниты в этом радиусе от декора убираются на миг, чтобы декор воскрес
        // Поезд RoundEnd: сошедший с рельсов (не у конца тоннеля) запоминается, E в круге восстанавливает его (AltairTrain).
        real AltairE_TrainScanPeriod = 0.15 // как часто ищутся поезда (юниты нейтрала h00G / h02N)
        real AltairE_TrainWreckTime = 60.0 // сколько секунд E может вернуть сошедший поезд
        real AltairE_TrainStartSpeed = 1.0 // как у RoundEnd: старт 1, +0.5 за тик, максимум 75
        real AltairE_TrainAccel = 0.5
        real AltairE_TrainMaxSpeed = 75.0
        real AltairE_TrainMaxTime = 10.0 // RoundEnd rmax
        real AltairE_TrainFront = 550.0 // центр удара — на 550 впереди поезда
        real AltairE_TrainHitAoe = 275.0
        real AltairE_TrainStun = 1.5
        real AltairE_TrainPush = 15.0
        real AltairE_TrainBlastAoe = 650.0 // взрыв в конце тоннеля / при сходе
        real AltairE_TrainEndCheck = 580.0 // впереди непроходимо на этой дистанции — конец тоннеля
        integer AltairE_TrainCallLevel = 35 // 09.12: с этого уровня героя E у конца рельсов вызывает поезд
        real AltairE_TrainCallRange = 900.0 // 09.12: до точки спавна поезда RoundEnd (центр прямоугольника)
        // Сломанный декор, найденный в круге E (заполняет AltairE.AltairE_CollectDeadDecor).
        private destructable array AltairEDead
        private integer AltairEDeadCount = 0
        // Юниты, временно убранные с места декора (и где они стояли).
        private unit array AltairEMovedUnit
        private real array AltairEMovedX
        private real array AltairEMovedY

        // ==================== R: Factor Mimic (Holopsicon) ====================
        integer AltairR_ID = 'A121'
        real AltairR_Aoe = 600.0 // радиус маркера 1-го каста
        real AltairR_Window = 30.0 // сколько ждёт 2-й каст
        real AltairR_Cooldown = 16.0 // КД после залпа (или если окно истекло с копиями)
        real AltairR_EmptyCooldown = 5.0 // КД, если в маркере нечего копировать
        // Классы декора: 1 мелочь, 2 средний (машины, деревья), 3 небольшие здания, 4 большие здания, 5 поезд.
        integer array AltairR_MaxCopies // по уровню R (Init): 3/4/5/6/7 копий
        integer array AltairR_MaxClass // по уровню R (Init): 1/2/3/3/4 — до какого класса можно забрать
        integer AltairR_TrainHeroLevel = 35 // поезд можно поглотить только с этого уровня героя
        real AltairR_TrainRangeMult = 1.6 // копия поезда летит x1.6 (1750 -> 2800); было x2
        real AltairR_TrainBlastAoe = 650.0 // взрыв копии поезда: чистый урон поезда RoundEnd в этом радиусе
        real array AltairR_ClassDamage // по классу 1..5 (Init): 100/200/200/400/600 + Int x 0.1 физ. — урон взрыва
        real array AltairR_ClassAoe // по классу (Init): 200/260/320/400/500 — радиус взрыва
        real array AltairR_ClassWidth // по классу (Init): 120/170/240/320/360 — ширина пути
        real array AltairR_ClassStun // по классу (Init): 0.3/0.4/0.5/0.7/1.0 — стан взрыва
        real AltairR_DamageInt = 0.35 // + Int x 0.1 к урону взрыва любой копии (было x 1)
        real array AltairR_ContactInt // по уровню R (Init): 1/1.5/2/2.5/3 x Int физ. при касании в полёте
        integer AltairR_VolleySerial = 0 // номер залпа: AltairTable[враг][8] = последний залп, что его задел
        real AltairR_GateAt = 0.03 // R3: круг портала — в первом тике залпа (было 0.24 — копии ждали 0.6-0.9 с)
        real AltairR_FormAt = 0.03 // R3: все копии появляются в портале одновременно, сразу
        real AltairR_SpawnBack = 150.0 // R4: копия появляется за спиной Altair
        real AltairR_SpawnBackRandom = 60.0
        real AltairR_EmergeForward = 50.0 // R4: и выдвигается вперёд из портала
        real AltairR_EmergeTime = 0.09
        real AltairR_LaunchAt = 0.33 // R5: возраст копии, когда она вылетает (все разом)
        real AltairR_MinHitArea = 450.0 // минимальный радиус взрыва копии
        real AltairR_MinPathWidth = 475.0 // минимальный радиус захвата вдоль пути
        private constant real AltairR_CarryBehind = 40.0 // цель держится вплотную за копией
        private constant real AltairR_CarrySideStep = 40.0 // стягивание к линии полёта за тик
        private constant real AltairR_CarryCatchUp = 3.0 // догон отставшей цели: до 3 шагов копии за тик
        real AltairR_LaneStep = 200.0 // промежуток между соседними копиями поперёк
        real AltairR_PairOffset = 60.0 // пара «перегруз» (бочка + автомат) летит в 60 друг от друга
        real AltairR_ArenaAoe = 900.0 // арена B00I: радиус взрыва
        real AltairR_ArenaWidth = 600.0 // арена B00I: ширина пути
        real AltairR_AccelTime = 0.06 // R6: разгон после вылета
        real AltairR_ThrowSpeed = 2600.0
        real AltairR_ThrowSpeedRandom = 200.0
        real AltairR_AngleRandom = 0.0 // градусы разброса направления (0 = все параллельно)
        real AltairR_FlightRange = 1750.0
        real AltairR_FlightRangeRandom = 150.0
        real AltairR_TreeSpin = 9.0 // вращение (рад/с): деревья вокруг ствола
        real AltairR_TreeTilt = 0.35
        real AltairR_SmallSpin = 7.0
        real AltairR_MediumSpin = 4.0
        real AltairR_DecorSmall = 20.0 // урон по декору классов 1-2
        real AltairR_DecorHeavy = 100.0 // урон по декору классов 3-5
        real AltairR_PortalHeight = 400.0
        real AltairR_TakenRingBig = 1.4 // кольцо YC_BRS для классов 3-5
        real AltairR_TakenRingSmall = 0.42 // кольцо YC_BRS для классов 1-2
        real AltairR_DirtBig = 1.5
        real AltairR_DirtSmall = 0.3
        integer AltairR_AbsorbAnim = 6 // анимация 1-го каста
        integer AltairR_VolleyAnim = 11 // анимация 2-го каста
        real AltairR_HeavyFlightScale = 0.95
        real AltairR_SealZOffset = -200.0
        real AltairR_SealScale = 2.94
        real AltairR_SplashZOffset = 75.0
        real AltairR_SplashScale = 1.0
        real AltairR_GateSpeed = 3.0 // TimeScale круга портала
        real AltairR_PortalBack = 240.0 // портал за спиной Altair
        real AltairR_PortalSideMin = -350.0 // где в портале могут появиться копии (поперёк)
        real AltairR_PortalSideMax = 450.0
        real AltairR_PortalMinHeight = 240.0 // и по высоте
        real AltairR_PortalMaxHeight = 560.0
        real AltairR_HeavyLiftMin = 150.0 // классы 3-5 появляются выше
        real AltairR_HeavyLiftMax = 200.0
        real AltairR_HitPush = 450.0 // R6: толчок MUE при касании в полёте
        real AltairR_HitPushTime = 0.36
        real AltairR_HeavyTilt = 0.12
        real AltairR_LaunchScale = 0.7 // размер копии в портале (x размер объекта)
        real AltairR_FlightScale = 1.1 // размер в полёте
        real AltairR_HeavySpin = 2.5 // здания: вращение вокруг длинной оси
        real AltairR_HeavyLay = 1.5708 // здания летят лёжа (+90 градусов)
        real AltairR_GrowTime = 0.3
        integer AltairR_TrainDecorID = 'B017' // невидимый блокер, который едет за поездом раунда
        integer AltairR_TrainMetroID = 'h00G'
        integer AltairR_TrainThomasID = 'h02N'
        real AltairR_TrainSearch = 900.0
        integer AltairR_KindMetro = -1 // вид копии: индекс таблицы декора >= 0, поезда < 0
        integer AltairR_KindThomas = -2
        integer AltairR_FireBarrelID = 'B00O' // красная бочка: взрыв копии накладывает огонь (элемент 1)
        integer AltairR_VendingID = 'B00S' // автомат: взрыв копии накладывает молнию (элемент 3); огонь + молния = перегруз
        // Таблица копируемого декора (заполняется в Init): тип, модель, средний размер, класс 1-4.
        private integer array AltairDecorId
        private string array AltairDecorModel
        private real array AltairDecorScale
        private integer array AltairDecorClass
        private string array AltairDecorIcon
        private integer array AltairDecorIconGroup
        private integer AltairDecorCount = 0
        // Кандидаты 1-го каста (заполняет AltairR_CollectDecorInMarker).
        private destructable array AltairRCandidate
        private real array AltairRCandidateDistance
        private integer AltairRCandidateCount = 0
        // Декор, сломанный R, — его возвращает E (кольцо из 128 последних).
        private destructable array AltairRTaken
        private integer AltairRTakenNext = 0

        // ==================== T: Fate Reconstruction (Holopsicon) ====================
        integer AltairT_ID = 'A122'
        real AltairT_Aoe = 525.0 // радиус, в котором портал тянет и замедляет врагов (16.11: было 425; 06.12: 525 -> 575; 09.12: 450; 09.12e: 525, = AoE объекта A122)
        real AltairT_Decor = 50.0 // урон по декору в секунду вокруг открытого портала
        real AltairT_EnterRadius = 150.0 // 15.11: не используется — ручной вход убран, только втягивание
        integer AltairT_MaxMembers = 4
        real AltairT_Duration = 15.0 // 15.11: было 20
        real AltairT_DurationLevel35 = 3.0 // с 35 уровня +3 с (итого 18)
        real AltairT_Cooldown = 75.0 // = КД объекта A122 (было 60 — код перебивал объект)
        real AltairT_GrowTime = 1.5 // портал появляется и растёт 1.5 с; до этого никого не втягивает
        real AltairT_PullTime = 0.5 // втягивание врага: 0.5 с тянет к порталу, затем блинк в реалм (16.11: было 0.75 для всех)
        real AltairT_PullTimeAlly = 0.5 // втягивание союзника (и самой Altair) — 0.5 с
        real AltairT_PullStop = 120.0 // 16.11: втягивание останавливается на этом расстоянии от центра портала (не тащит сквозь портал)
        real AltairT_JumpEscape = 30.0 // за тик отдалился от портала больше чем на это (рывок/прыжок/блинк) — вырвался
        real AltairT_EscapeGrace = 1.5 // вырвавшегося столько секунд не втягивает снова
        real AltairT_AllyWalkAway = 3.0 // 16.11: не используется с 24.11 (союзники больше не втягиваются)
        real AltairT_NearRadius = 275.0 // 24.11: вход — стоит у портала (ближе этого) ... (09.12: было 250)
        real AltairT_NearTime = 0.51 // ... столько секунд подряд — сразу в реалме (03.12: было 0.75; 09.12e: 0.51 = 17 тиков; без баффа — и союзник, и враг; неуязвимых не берёт — CanPull)
        real AltairT_EnemyDragStep = 5.0 // 24.11: врага в AltairT_Aoe тянет к порталу (09.12: было 4 = ~133/с, стало ~167/с) ...
        real AltairT_EnemyDragStepMax = 14.0 // 09.12: ... и тяга растёт, пока враг в зоне: до 14 за тик (~467/с) ...
        real AltairT_DragRampTime = 1.0 // ... за столько секунд: уйти пешком можно только сразу, дальше — рывком/блинком. Неуязвимых не тянет (CanPull)
        // 09.12: тянет всех врагов в AltairT_Aoe без всякого баффа; сала больше нет — только замедление AltairT_SlowPercent на AltairT_SlowTime
        real AltairT_PulsePeriod = 0.15 // открытый портал каждые 0.15 с перенакладывает сало + замедление (1 с) врагам в AltairT_Aoe без сала
        real AltairT_EscapeRadius = 550.0 // 16.11: было 450. Втягивает юнитов под салом/замедлением в этом радиусе; ушёл дальше — телепорт отменён, дебаффы сняты
        real AltairT_PullStep = 20.0 // шаг втягивания за тик (~670 в секунду)
        real AltairT_SilenceTime = 0.8 // 15.11: было 1.0
        integer AltairT_SlowPercent = 40
        integer AltairT_SlowTime = 2 // 09.12: было 1 (вместе с салом); перенакладывается импульсом, когда истекает
        integer AltairT_AllyPullSpell_ID = 'A18B' // 15.11: даммик (Bloodlust без бонусов): союзникам вместо сала и замедления — бафф втягивания B07F на 1 с
        integer AltairT_AllyPull_ID = 'B07F' // бафф союзника «Fate Reconstruction»: пока висит — втягивается в реалм
        integer AltairT2_ID = 'A169' // T2 «Relocate Portal»: на месте T, пока реалм открыт (своя иконка BTNHero_Altair_T2)
        real AltairT2_StartCooldown = 0.0 // 16.11: было 10 — T2 доступна сразу (КД объекта A169 = 0, дальность 999999; цель только внутри gg_rct_Arena)
        // 10.12: T and T2 are channels (A122 / A169 follow-through 1.5 s). Broken channel:
        // T - no portal, T goes on AltairT_InterruptCooldown; T2 - the portal stays where it was.
        real AltairT_InterruptCooldown = 10.0
        string AltairT_ChannelOrder = "earthquake" // = base order of A122
        string AltairT2_ChannelOrder = "blizzard" // = base order of A169
        real AltairT2_AppearTime = 1.5 // перенос: старый портал гаснет за AltairT_RelocateFade (0.5), новый проявляется 1.5 с
        real AltairT_RealmSpread = 380.0 // разброс точек появления в реалме вокруг центра
        real AltairT_PortalScale = 9.6 // портал на арене: x3 от прежних 3.2
        real AltairT_PortalHeight = 690.0 // центр вертикального диска (было 230 при 3.2)
        real AltairT_GateScale = 1.92 // зеркальные врата внутри реалма остались прежними (3.2 x 0.6)
        real AltairT_GateHeight = 230.0
        constant string AltairT_Gate2Model = "war3mapImported\\wos_ZK_LM_BL_XWXL10.mdl" // второй эффект врат (эффект, не даммик); гаснет при закрытии
        real AltairT_Gate2Height = 400.0
        real AltairT_PortalEffScale = 1.275 // портал и врата wos_portal_divine1: было 1.5, на 15% меньше
        constant string AltairT_Gate3Model = "war3mapImported\\wos_YC_BlackHole.mdl" // третий эффект врат
        real AltairT_Gate3Height = 375.0
        real AltairT_Gate3Scale = 3.0
        real AltairT_Gate2Back = 25.0 // второй эффект врат сдвинут на 25 назад (от точки каста к Altair)
        real AltairT_RelocateFade = 0.5 // перенос: старые эффекты гаснут за 0.5 (новые проявляются за AltairT2_AppearTime)
        boolean AltairT_SelfCanEnter = true // может ли сама Altair войти в свой портал (по умолчанию нет)
        integer AltairTClose_ID = 'A18A' // кнопка «закрыть реалм» на месте G, пока реалм открыт (G без стаков нажать нельзя)
        // Иной мир: правый нижний угол арены TEST, обнесён непроходимой границей (строится в AltairT_BuildRealm).
        real AltairT_RealmMinX = 1920.0
        real AltairT_RealmMinY = -3392.0
        real AltairT_RealmMaxX = 3168.0
        real AltairT_RealmMaxY = -2240.0
        integer AltairT_RealmDecor = 14 // случайного декора внутри
        rect AltairT_Realm = null

        // ==================== F: The Vicissitudes of Fortune (Holopsicon) ====================
        integer AltairF_ID = 'A123'
        integer AltairF_BuffSpell_ID = 'A166' // способность-даммик (Bloodlust без бонусов): вешает бафф на Altair
        integer AltairF_Buff_ID = 'B075' // бафф F: пока он висит, F работает
        real AltairF_Duration = 5.0 // бафф снимается кодом через 4 с (15.11; было 6). КД 25, мана 125 — объект A123
        real AltairF_Cooldown35 = 20.0 // 09.12c: с 35 уровня героя КД F 20 вместо 25 (LvlUpCheck, BlzSetUnitAbilityCooldown)
        constant real AltairF_MinDamage = 150.0
        constant real AltairF_Reflect = 1.0
        constant real AltairF_DamagePerSword = 35.0
        constant integer AltairF_Swords = 7
        constant real AltairF_SwordMinStep = 60.0
        constant real AltairF_SwordMaxStep = 100.0
        constant real AltairF_TurnTime = 0.30
        constant real AltairF_FlightTime = 1.5
        constant string AltairF_SwordModel = "war3mapImported\\wos_Moon_texiao_jundaozhenlie_01_danti.mdx"

        // ==================== G: Meta Change (Holopsicon -> Sword Princess) ====================
        integer AltairG_ID = 'A124'
        integer AltairG_BurstBlades = 12 // мечей разлетается при смене формы
        integer AltairG_RequiredStacks = 3 // G серая (BlzUnitDisableAbility), пока стаков меньше; = AltairSQ_Cost (ставит Init)
        integer AltairG_EnterStacks = 6 // стаки за вход в Sword Princess

        // ==================== SQ: Sword Rush ====================
        integer AltairSQ_ID = 'A125'
        integer AltairSQ_Cost = 3
        real AltairSQ_Range = 1175.0 // ровно столько пролетает (последний шаг укорочен) = каст-рендж A125; было 1100 (+75)
        real AltairSQ_Speed = 3015.0 // рывок 13 тиков = 0.39 с (было 16 тиков = 0.48 с, на 0.09 с быстрее)
        real AltairSQ_Width = 150.0
        real AltairSQ_Decor = 20.0
        real AltairSQ_DamageIntBase = 1.5 // урон: 100 + Int x (1/1.5/2/2.5/3) физ. спелл + он-хит 0.5 атаки (15.11)
        real AltairSQ_DamageIntStep = 0.5
        real AltairSQ_DamageStatic = 100.0
        real AltairSQ_DamageAtk = 0.0
        real AltairSQ_OnHitAtk = 0.5 // каждый удар: эффекты атаки (DmgSys AttackCheck) как от атаки на 0.5 атаки, она же доп. урон

        // ==================== GW: Sword Volley (кнопка SW) ====================
        integer AltairSW_ID = 'A126'
        integer AltairSW_Cost = 6
        boolean AltairGW_IsInvul = false
        real AltairGW_CastTime = 0.45 // залп: все мечи вылетают разом
        real AltairGW_AppearTime = 0.21 // мечи проявляются (ColorEffDummy4) вместе с первым шариком заряда
        integer AltairGW_Swords = 7 // мечей в залпе
        real AltairGW_Spread = 9.5 // градусы между соседними мечами
        real AltairGW_DamageIntBase = 0.35 // урон КАЖДОГО меча: Int x (0.35 + 0.15/ур.) + 25; мечи бьют независимо
        real AltairGW_DamageIntStep = 0.15
        real AltairGW_DamageStatic = 25.0
        real AltairGW_Stun = 0.3 // стан от каждого меча
        real AltairGW_Aoe = 190.0 // касание врага в полёте: меч останавливается и взрывается
        real AltairGW_Aoe2 = 450.0 // взрыв: урон, стан и Stampede на задетых
        real AltairGW_RangeBase = 1250.0 // 06.12: +250 (было 1000)
        real AltairGW_RangeStep = 100.0
        real AltairGW_ShieldExtra = 0.15 // 06.12: щит (KEY_SHIELD) на касте GW и ещё 0.15 с после залпа; полоска «Shield» над героем
        real AltairGW_Move = 125.0 // шаг меча за тик 0.03 (одинаковый — залп летит ровным строем)
        real AltairGW_BladeTime = 2.9
        real AltairGW_Decor = 20.0
        real AltairGW_ExplosionDecor = 30.0
        private group AltairGW_Targets = CreateGroup()
        real AltairGW_OnHitAtk = 0.5 // первый меч залпа по цели: эффекты атаки (AttackCheck) как от атаки на 0.5 атаки, она же доп. урон; все мечи — физ. спелл
        real AltairGW_OnHitWindow = 0.6 // окно «один он-хит на цель за залп»
        private integer AltairGW_OnHitKey = StringHash("altair gw onhit") // IntegerCdKey на цели

        // ==================== SE: Spinning Swords ====================
        integer AltairSE_ID = 'A127'
        integer AltairSE_Cost = 2 // 2, then 3 and 4 on recast
        integer AltairSE_CostStep = 1
        integer AltairSE_CostMax = 3 // 06.12: было 4 — стаки от продления улетали слишком быстро (2 -> 3 -> 3...)
        integer AltairSE_MaxStacks = 6 // стаки = число нажатий, на кнопке «1/6», «2/6»...
        real AltairSE_Duration = 7.0 // кольцо живёт 7 с (06.12: было 6); пересоздание сбрасывает отсчёт в 0
        real AltairSE_Period = 0.75 // урон каждые 0.75/0.65/0.55/0.45/0.35 с по уровню на 1 стаке (15.11; было 0.25)
        real AltairSE_PeriodStep = -0.1
        real AltairSE_PeriodCut = 0.08 // интервал короче на 8% базового за дополнительный стак
        real AltairSE_Aoe = 340.0 // 06.12: +13% (было 300)
        real AltairSE_Decor = 30.0
        real AltairSE_Radius = 295.0 // 06.12: +13% (было 260), модели колец крупнее; радиус кольца мечей (модель jundaoluopan_02: 857 при scale 1)
        private constant real AltairSE_SpinSpeed = 0.6
        private constant real AltairSE_ExtraRingScale = 0.85 // кольца 3-го и 5-го стака на 15% меньше основы
        private constant real AltairSE_RingYawStep = 17.0
        real AltairSE_PowerStep = 0.18 // +18% базового урона за дополнительный стак
        real AltairSE_DamageIntBase = 0.7 // урон за удар: Int x (0.7/0.75/0.8/0.85/0.9), физ. спелл (15.11; было Int x (0.3 + 0.05/ур.) + атака x 0.15)
        real AltairSE_DamageIntStep = 0.05
        real AltairSE_DamageAtk = 0.0
        real AltairSE_OnHitCd = 1.0 // эффекты атаки (AttackCheck, 0.5 атаки) — не чаще раза в секунду на кольцо
        real AltairSE_OnHitAtk = 0.5
        integer AltairSE_DebuffSpell_ID = 'A189' // даммик (Cripple): атака врага, ударившего Altair, -30/40/50/60/70% на 3 с (B07E)
        integer AltairSE_Debuff_ID = 'B07E'
        private integer AltairSE_DebuffKey = StringHash("altair se debuff") // IntegerCdKey на враге: дебафф не чаще раза в 0.5 с

        // ==================== SR: Shield of Swords ====================
        integer AltairSR_ID = 'A128'
        integer AltairSR_Cost = 8
        real AltairSR_Duration = 2.0 // колесо мечей крутится перед Altair 2 с; она на паузе и неуязвима; S — отмена
        real AltairSR_Front = 240.0 // колесо выезжает из Altair и останавливается на этой дистанции (было 165, +75)
        integer AltairSR_Anim = 6 // анимация Altair на время щита
        real AltairSR_AnimSlowAt = 0.75 // через столько секунд анимация замедляется...
        real AltairSR_AnimSlowScale = 0.05 // ...до 5%; в конце скорость 1
        real AltairSR_Radius = 291.0 // радиус колеса (модель jundaoluopan_02: 857 при scale 1); +12% к 260
        real AltairSR_FadeTime = 0.3 // колесо проявляется за это время
        real AltairSR_SlideTime = 0.3 // колесо выезжает на AltairSR_Front за первую половину щита и стоит
        real AltairSR_AoeBack = 60.0 // урон достаёт от мечей колеса до чуть-чуть за спиной Altair
        real AltairSR_WheelHeight = 250.0 // высота центра колеса
        real AltairSR_SpinScale = 1.5 // скорость анимации колеса
        real AltairSR_Aoe = 75.0 // запас радиуса урона за колесом (толщина мечей)
        real AltairSR_Period = 0.3
        real AltairSR_OnHitCd = 0.5 // эффекты атаки (AttackCheck) не чаще раза в 0.5 с, как от атаки на AltairSR_OnHitAtk атаки (она же доп. урон)
        real AltairSR_OnHitAtk = 0.5
        real AltairSR_Decor = 20.0
        real AltairSR_DamageInt = 1.0 // урон В СЕКУНДУ: Int x 1 (удар раз в AltairSR_Period = Int x 0.3), физ. спелл (15.11; было Int x 0.15 + атака x 0.1 за удар)
        real AltairSR_DamageAtk = 0.0
        private integer AltairSR_EscKey = StringHash("esc") // MAIN: ButtonPressed.j ставит это по S, пока KEY_INVUL == 1
        private trigger AltairSR_KeyTrigger = CreateTrigger() // TEST и MAIN: своя клавиша S (AltairSR_OnStopKey)

        // ==================== ST: Rain of Swords ====================
        integer AltairST_ID = 'A129'
        integer AltairST_Cost = 30
        real AltairST_Duration = 2.0 // 22.11: было 3.0; урон/с поднят, итог в точке тот же (Int x 12)
        real AltairST_Height = 800.0 // высота, на которую Altair блинкует сразу при касте
        real AltairST_HeightWave = 25.0 // лёгкое покачивание в воздухе: 800 +- 25
        integer AltairST_Anim = 16 // анимация Altair в воздухе
        real AltairST_AnimSpeed = 0.8 // скорость анимации на время ST
        real AltairST_Aoe = 950.0 // круг дождя мечей (визуал), было 850 (15.11: 950, рендж нажатия A129 = 1650)
        real AltairST_FlyTime = 0.6 // полёт к точке каста (плавное торможение); дождь и урон уже идут
        real AltairST_RiseTime = 0.6 // плавный взлёт с земли до AltairST_Height (вместо мгновенного блинка)
        real AltairST_GrowFrom = 500.0 // область в начале полёта, за AltairST_GrowTime растёт до AltairST_Aoe
        real AltairST_GrowTime = 0.6
        constant string AltairST_SoulModel = "war3mapImported\\wos_Windwalk Blue Soul.mdl" // на origin Altair на всё время ST
        real AltairST_SoulAnimSpeed = 0.6
        real AltairST_SpawnPeriod = 0.03 // меч каждый тик: ~33 меча в секунду, ~100 за каст (только визуал)
        real AltairST_SwordScale = 3.0 // модель jundaozhouyu_01_danti: сабля ~60 x scale
        real AltairST_SwordStartZ = 500.0 // меч появляется на высоте Altair + 500 и падает до земли
        real AltairST_FallTime = 0.3 // падение до земли
        real AltairST_SwordHold = 0.4 // сколько меч торчит в земле перед исчезновением
        real AltairST_SoulTop = 140.0 // Blue Soul на верху меча: 48 x scale над точкой меча
        real AltairST_SoulScale = 0.7
        integer AltairST_SoundEvery = 3 // звук удара о землю у каждого 3-го меча
        integer AltairST_SoundVolume = 80
        real AltairST_DamageAoe = 850.0 // постоянный урон вокруг Altair (было 700, +150); в полёте — растущий радиус
        real AltairST_DamagePeriod = 0.2 // урон раз в 0.2 с (15 раз за 3 с)
        real AltairST_Decor = 50.0 // в секунду по всей площади дождя
        real AltairST_DamageInt = 6.0 // урон В СЕКУНДУ: Int x 6, физ. спелл. 2 с в точке = ровно Int x 12 (22.11: было 4 x 3 с); полёт 0.6 с — доп. урон
        real AltairST_DamageAtk = 0.0
        real AltairST_OnHitCd = 0.5 // эффекты атаки (AttackCheck, 0.5 атаки) не чаще раза в 0.5 с
        real AltairST_OnHitAtk = 0.5

        // ==================== SF: Endless Swords ====================
        integer AltairSF_ID = 'A12A'
        integer AltairSF_StackBonus = 15 // максимум стаков = уровень героя + 15 (50 на 35 уровне)
        real AltairSF_StackPeriod = 7.0 // +1 стак каждые 7/6/5/4/3 с: уровень героя 12+ / 18+ / 25+ / 30+ / 35 (15.11; было 6/5/4/3/2 с 1 ур.)
        integer AltairSF_StackStartLevel = 12 // до этого уровня (G ещё нет) стаки не копятся вовсе
        integer AltairSF_DeathStacks = 10 // +10 стаков за смерть любого героя, врага или союзника (было 8)
        integer AltairSF_UnitDeathStacks = 5 // +5 за смерть не героя или иллюзии
        real AltairSF_AttackTaken = 0.8 // тоггл: входящий урон -20%...
        real AltairSF_TakenPerSE = 0.02 // 09.12c: ...и ещё -2% за каждый активный стак SE (кольцо мечей, до 6 -> -32%)
        integer AltairSF_AttackCost = 2 // ...и каждая стоит 2 стака
        integer AltairSF_GuardBlades = 6 // сабли вокруг Altair, ровно по углу
        real AltairSF_GuardRadius = 110.0
        real AltairSF_GuardHeight = 120.0 // высота пивота сабли (остриё почти у земли)
        real AltairSF_GuardPitch = 90.0 // стоймя остриём вниз (если сабли вверх остриём — поставить -90)

        // ==================== SG: Meta Change (Sword Princess -> Holopsicon) ====================
        integer AltairSG_ID = 'A12B'

        // Форма Altair по игроку (0 Holopsicon, 1 Sword Princess): LearnHeroSpells (Systems1) после
        // автоизучения снова прячет Q..T, если игрок в Sword Princess.
        integer array Altair_PlayerForm
    endglobals

    // ==================== ТИК ГЕРОЯ: включить / выключить способность k ====================
    // Таймер 0.03 запускается, когда активна первая способность, и встаёт, когда выключена последняя.
    private function AltairTick_On takes integer k returns nothing
        if not AltairTick_Active[k] then
            set AltairTick_Active[k] = true
            set AltairTick_Users = AltairTick_Users + 1
            if AltairTick_Users == 1 then
                call TimerStart(AltairTick_Timer, 0.03, true, AltairTick_Callback)
            endif
        endif
    endfunction

    private function AltairTick_Off takes integer k returns nothing
        if AltairTick_Active[k] then
            set AltairTick_Active[k] = false
            set AltairTick_Users = AltairTick_Users - 1
            if AltairTick_Users <= 0 then
                set AltairTick_Users = 0
                call PauseTimer(AltairTick_Timer)
            endif
        endif
    endfunction

    // ==================== COMMON: короткие помощники (только то, чего нет в GearSystems) ====================
    // Высота земли в точке (для эффектов, которые держат абсолютную высоту: копии R, мечи ST/F).
    private function AltairGroundZ takes real x, real y returns real
        call MoveLocation(AltairLoc, x, y)
        return GetLocationZ(AltairLoc)
    endfunction

    // Жив ли юнит. Мёртвый герой может держать жизнь выше 0.405, поэтому проверяем ещё UNIT_TYPE_DEAD.
    private function AltairAlive takes unit whichUnit returns boolean
        return GetUnitTypeId(whichUnit) != 0 and not IsUnitType(whichUnit, UNIT_TYPE_DEAD) and GetWidgetLife(whichUnit) > 0.405
    endfunction

    // Таблица копируемого декора R (вызывается только из Init).
    private function AltairDecor takes integer id, string model, real scale, integer decorClass, string icon returns nothing
        local integer groupIndex = 0
        loop
            exitwhen groupIndex >= AltairDecorCount or AltairDecorIcon[groupIndex] == icon
            set groupIndex = groupIndex + 1
        endloop
        set AltairDecorIconGroup[AltairDecorCount] = groupIndex
        set AltairDecorIcon[AltairDecorCount] = icon
        set AltairDecorId[AltairDecorCount] = id
        set AltairDecorModel[AltairDecorCount] = model
        set AltairDecorScale[AltairDecorCount] = scale
        set AltairDecorClass[AltairDecorCount] = decorClass
        set AltairDecorCount = AltairDecorCount + 1
    endfunction

    // Индекс декора в таблице (-1 = такой декор R не копирует).
    private function AltairDecorIndex takes integer id returns integer
        local integer index = 0
        loop
            exitwhen index >= AltairDecorCount
            if AltairDecorId[index] == id then
                return index
            endif
            set index = index + 1
        endloop
        return -1
    endfunction

    // ==================== COMMON: заклинание Holopsicon из трёх кусков ====================
    // Длинная реплика «Holopsicon — N-я глава — название» разрезана на 3 коротких файла <base>a / <base>b / <base>c
    // (паузы между словами вырезаны). AltairVoice_Start играет «a» сразу, «b» через t2 секунд, «c» через t3
    // (t2 = длительность a, t3 = a + b). Файлы: W1 (Third), W2 (Ninth), E1 (Thirteenth), R1 (Twentieth), T1 (Twenty-third).
    private struct AltairVoice
        private static integer array m_AltairVoice
        private static integer MUI_AltairVoice = -1
        string base // путь без буквы куска, например "war3mapImported\\Hero_Altair_W1"
        real r // прошло с начала
        real t2 // когда играть кусок b
        real t3 // когда играть кусок c
        boolean playedB

        static method AltairVoice_Loop takes nothing returns nothing
            local thistype this
            local integer i = 0
            loop
                exitwhen i > MUI_AltairVoice
                set this = m_AltairVoice[i]
                set r = RoundReal(r + 0.03, 2)
                if not playedB and r >= t2 then
                    // КУСОК b: номер главы.
                    set playedB = true
                    call MakeSound(base + "b")
                elseif playedB and r >= t3 then
                    // КУСОК c: название — и конец.
                    call MakeSound(base + "c")
                    set m_AltairVoice[i] = m_AltairVoice[MUI_AltairVoice]
                    set MUI_AltairVoice = MUI_AltairVoice - 1
                    set i = i - 1
                    if MUI_AltairVoice == -1 then
                        call AltairTick_Off(18)
                    endif
                    call this.destroy()
                endif
                set i = i + 1
            endloop
        endmethod

        static method AltairVoice_Start takes string NewBase, real NewT2, real NewT3 returns nothing
            local thistype this = thistype.create()
            set MUI_AltairVoice = MUI_AltairVoice + 1
            set m_AltairVoice[MUI_AltairVoice] = this
            set base = NewBase
            set r = 0.0
            set t2 = NewT2
            set t3 = NewT3
            set playedB = false
            call MakeSound(base + "a") // КУСОК a: «Holopsicon»
            if MUI_AltairVoice == 0 then
                call AltairTick_On(18)
            endif
        endmethod
    endstruct

    // ==================== E / SE: КД озвучки ====================
    // true = можно говорить (и КД озвучки AltairE_VoiceCooldown = 5 с запущен).
    function AltairE_VoiceReady takes unit c returns boolean
        local integer pid = GetPlayerId(GetOwningPlayer(c))
        local real now
        if AltairE_VoiceClock == null then
            set AltairE_VoiceClock = CreateTimer()
            call TimerStart(AltairE_VoiceClock, 1000000.0, false, null)
        endif
        set now = TimerGetElapsed(AltairE_VoiceClock)
        if AltairE_VoiceReadyAt[pid] > 0.0 and now < AltairE_VoiceReadyAt[pid] then
            return false
        endif
        set AltairE_VoiceReadyAt[pid] = now + AltairE_VoiceCooldown
        return true
    endfunction

    // ==================== G: визуальные мечи при смене формы ====================
    private struct AltairSword
        private static integer array m_AltairSword
        private static integer MUI_AltairSword = -1
        effect e
        real a
        real d

        static method AltairSword_Loop takes nothing returns nothing
            local thistype this
            local integer i = 0
            local real step = 1200.0*0.03
            loop
                exitwhen i > MUI_AltairSword
                set this = m_AltairSword[i]
                set d = d + step
                if d < 260.0 and PathableCheck(GetEffX(e) + step*Cos(a), GetEffY(e) + step*Sin(a)) then
                    call MoveEff2(e, step, a)
                    set i = i + 1
                else
                    call ColorEffDummy3(e, 0.0, 255, 255, 255, 0.15)
                    set e = null
                    set m_AltairSword[i] = m_AltairSword[MUI_AltairSword]
                    set MUI_AltairSword = MUI_AltairSword - 1
                    if MUI_AltairSword == -1 then
                        call AltairTick_Off(0)
                    endif
                    call this.destroy()
                endif
            endloop
        endmethod

        static method AltairSword_Throw takes real NewX, real NewY, real NewAngle returns nothing
            local thistype this = thistype.create()
            set MUI_AltairSword = MUI_AltairSword + 1
            set m_AltairSword[MUI_AltairSword] = this
            set a = NewAngle
            set d = 0.0
            set e = EffectSpawn(AltairF_SwordModel, NewX, NewY, a*bj_RADTODEG, 1.0, 2.5, 90.0)
            call BlzSetSpecialEffectTime(e, 0.4)
            call BlzSetSpecialEffectTimeScale(e, 0.0)
            if MUI_AltairSword == 0 then
                call AltairTick_On(0)
            endif
        endmethod
    endstruct

    // GF: +1 стак меча каждые 6 / 5 / 4 / 3 / 2 с — уровень героя до 6 / 6+ / 12+ / 18+ / 25+.
    private function AltairSF_StackPeriodOf takes unit c returns real
        local integer level = GetHeroLevel(c)
        if level >= 35 then
            return AltairSF_StackPeriod - 4.0 // 3
        elseif level >= 30 then
            return AltairSF_StackPeriod - 3.0 // 4
        elseif level >= 25 then
            return AltairSF_StackPeriod - 2.0 // 5
        elseif level >= 18 then
            return AltairSF_StackPeriod - 1.0 // 6
        endif
        return AltairSF_StackPeriod // 7
    endfunction

    // ==================== COMMON: состояние героя (форма, стаки мечей, кнопки) ====================
    // Один экземпляр на Altair, живёт всю игру (AltairTable[герой][0]).
    // AltairHero_Register  первый каст/спавн: выдаёт кнопки обеих форм, показывает Holopsicon.
    // AltairHero_Loop      тик: +1 стак каждые AltairSF_StackPeriod, сброс КД отклонённого каста,
    //                      мечи-охранники SF, перерисовка кнопок Sword Princess раз в 0.09 с.
    // Сама смена формы (визуал, КД, разлёт мечей) — в функциях AltairG_Start / AltairSG_Start внизу файла.
    private struct AltairHero
        private static integer array m_AltairHero
        private static integer MUI_AltairHero = -1
        unit c
        integer form // Altair_FormHolopsicon = 0, Altair_FormSword = 1
        integer stacks // стаки мечей
        integer shownStacks // что написано на счётчике SF (-1 = перерисовать)
        real stackTimer // сколько накопилось до следующего стака
        boolean swordToggle // SF включён
        effect array guard[6] // мечи-охранники SF
        real guardAngle
        integer array holoLevel[7] // уровни Q..T на прошлой перерисовке (кнопки Sword Princess повторяют их)
        boolean array swordDisabled[7] // какие кнопки Sword Princess сейчас серые
        integer seCost // текущая цена SE: 2 -> 4 -> 6, пока кольцо живо (ставит AltairSE)
        integer refundAbility // снять КД этой способности на следующем тике (каст отклонён или G закрыл реалм)
        real refundCooldown // 0 = снять КД refundAbility; > 0 = поставить ему этот КД (R без копий: 5 с)
        boolean gDisabled // G серая: стаков меньше AltairG_RequiredStacks
        real refreshTimer

        static method AltairHero_Get takes unit u returns thistype
            return LoadInteger(AltairTable, GetHandleId(u), 0)
        endmethod

        method MaxStacks takes nothing returns integer
            return GetHeroLevel(c) + AltairSF_StackBonus // AltairSF_StackBonus = 15
        endmethod

        // Стаки всегда в пределах 0..уровень+15.
        method AddStacks takes integer amount returns nothing
            set stacks = IMinBJ(MaxStacks(), IMaxBJ(0, stacks + amount))
        endmethod

        // false = не хватает стаков (ничего не списано).
        method SpendStacks takes integer cost returns boolean
            if stacks < cost then
                return false
            endif
            set stacks = stacks - cost
            return true
        endmethod

        // Нативный КД встаёт уже после SPELL_EFFECT — поэтому снимаем его на следующем тике.
        method RefundCooldown takes integer abilityId returns nothing
            set refundAbility = abilityId
            set refundCooldown = 0.0
        endmethod

        // То же, но вместо снятия КД — свой КД (нативный встанет раньше, этот его перезапишет).
        method DelayCooldown takes integer abilityId, real cooldown returns nothing
            set refundAbility = abilityId
            set refundCooldown = cooldown
        endmethod

        // Каст отклонён: красное сообщение игроку и сброс КД.
        method RefuseCast takes integer abilityId, string reason returns nothing
            call RefundCooldown(abilityId)
            call DisplayTimedTextToPlayer(GetOwningPlayer(c), 0.0, 0.0, 2.0, "|cffff6060" + reason + "|r")
        endmethod

        // SF включён: 4 меча кружат вокруг героя (двигает AltairHero_Loop). Выключен: мечи гаснут.
        method SetSwordGuard takes boolean enabled returns nothing
            local integer slot = 0
            set swordToggle = enabled
            loop
                exitwhen slot >= AltairSF_GuardBlades // AltairSF_GuardBlades = 6
                if enabled and guard[slot] == null then
                    set guard[slot] = EffectSpawn("war3mapImported\\wos_Moon_texiao_jundaozhenlie_01_danti.mdl", GetUnitX(c), GetUnitY(c), 0.0, 1.0, 1.8, 90.0)
                elseif not enabled and guard[slot] != null then
                    call ColorEffDummy3(guard[slot], 0.0, 255, 255, 255, 0.2)
                    set guard[slot] = null
                endif
                set slot = slot + 1
            endloop
        endmethod



        // Прячет кнопки одной формы и показывает кнопки другой (SetPlayerAbilityAvailable — на всего игрока).
        method ApplyForm takes integer newForm returns nothing
            local integer slot = 0
            local player owner = GetOwningPlayer(c)
            set form = newForm
            set Altair_PlayerForm[GetPlayerId(owner)] = newForm
            loop
                exitwhen slot > 6
                call SetPlayerAbilityAvailable(owner, AltairHoloAbility[slot], form == Altair_FormHolopsicon)
                call SetPlayerAbilityAvailable(owner, AltairSwordAbility[slot], form == Altair_FormSword)
                set slot = slot + 1
            endloop
            if form == Altair_FormHolopsicon then
                call SetSwordGuard(false) // SF живёт только в Sword Princess
            endif
            set shownStacks = -1
            set owner = null
        endmethod

        // Уровни SQ..SR повторяют изученные Q..R; кнопка серая, если слот не изучен или не хватает стаков.
        // Счётчик стаков рисуется на кнопке SF (TasAbilityChargeBox).
        method RefreshSwordButtons takes nothing returns nothing
            local integer slot = 0
            local integer level
            local integer cost
            local boolean disable
            loop
                exitwhen slot > 4
                set level = GetUnitAbilityLevel(c, AltairHoloAbility[slot])
                if level != holoLevel[slot] then
                    set holoLevel[slot] = level
                    if level > 0 and slot < 4 then
                        call SetUnitAbilityLevel(c, AltairSwordAbility[slot], level)
                    endif
                endif
                if slot == 0 then
                    set cost = AltairSQ_Cost // 3
                elseif slot == 1 then
                    set cost = AltairSW_Cost // 6
                elseif slot == 2 then
                    set cost = seCost // 2 -> 4 -> 6
                elseif slot == 3 then
                    set cost = AltairSR_Cost // 8
                else
                    set cost = AltairST_Cost // 30
                endif
                set disable = level == 0 or stacks < cost
                if disable != swordDisabled[slot] then // нативку зовём только при изменении
                    set swordDisabled[slot] = disable
                    call BlzUnitDisableAbility(c, AltairSwordAbility[slot], disable, false)
                endif
                set slot = slot + 1
            endloop
            // SF: включить нельзя, пока стаков меньше AltairSF_AttackCost; включённую можно выключить всегда.
            set disable = not swordToggle and stacks < AltairSF_AttackCost // AltairSF_AttackCost = 2
            if disable != swordDisabled[5] then
                set swordDisabled[5] = disable
                call BlzUnitDisableAbility(c, AltairSwordAbility[5], disable, false)
            endif
            if stacks != shownStacks then
                set shownStacks = stacks
                call TasAbilityChargeBox_SetValue(c, AltairSF_ID, I2S(stacks))
            endif
            // G (Holopsicon -> Sword Princess) серая, пока стаков меньше AltairG_RequiredStacks («Requires» в подсказке).
            set disable = stacks < AltairG_RequiredStacks // AltairG_RequiredStacks = 6
            if disable != gDisabled then
                set gDisabled = disable
                call BlzUnitDisableAbility(c, AltairG_ID, disable, false)
            endif
        endmethod

        static method AltairHero_Loop takes nothing returns nothing
            local thistype this
            local integer i = 0
            local integer slot
            local real angle
            local real z
            loop
                exitwhen i > MUI_AltairHero
                set this = m_AltairHero[i]
                if GetUnitTypeId(c) != 0 then
                    // СТАКИ ПО ВРЕМЕНИ: только пока жива.
                    if AltairAlive(c) and GetHeroLevel(c) >= AltairSF_StackStartLevel then // с 12 уровня
                        set stackTimer = stackTimer + 0.03
                        if stackTimer >= AltairSF_StackPeriodOf(c) then // 7 / 6 / 5 / 4 / 3 по уровню героя
                            set stackTimer = 0.0
                            call AddStacks(1)
                        endif
                    endif
                    // СБРОС КД, заказанный RefundCooldown/RefuseCast.
                    if refundAbility != 0 then
                        if refundCooldown > 0.0 then
                            call BlzStartUnitAbilityCooldown(c, refundAbility, refundCooldown)
                        else
                            call BlzEndUnitAbilityCooldown(c, refundAbility)
                        endif
                        set refundAbility = 0
                        set refundCooldown = 0.0
                    endif
                    // SF выключается сам, если стаков не хватает на удар или Altair умерла.
                    if swordToggle and (stacks < AltairSF_AttackCost or not AltairAlive(c)) then // AltairSF_AttackCost = 2
                        call SetSwordGuard(false)
                    endif
                    // МЕЧИ-ОХРАННИКИ SF кружат вокруг героя (орбита, не снаряд — ставим позицию напрямую).
                    if swordToggle then
                        set z = BlzGetUnitZ(c) + GetUnitFlyHeight(c) // мечи на высоте Altair и в полёте
                        set guardAngle = guardAngle + 0.06
                        set slot = 0
                        loop
                            exitwhen slot >= AltairSF_GuardBlades // 6
                            set angle = guardAngle + slot*2.0*bj_PI/AltairSF_GuardBlades
                            call BlzSetSpecialEffectPosition(guard[slot], GetUnitX(c) + AltairSF_GuardRadius*Cos(angle), GetUnitY(c) + AltairSF_GuardRadius*Sin(angle), z + AltairSF_GuardHeight) // AltairSF_GuardRadius = 110, AltairSF_GuardHeight = 120
                            // Сабля стоит вертикально остриём вниз, плоскостью по ходу вращения.
                            call BlzSetSpecialEffectOrientation(guard[slot], angle + bj_PI/2.0, AltairSF_GuardPitch*bj_DEGTORAD, 0.0) // AltairSF_GuardPitch = 90
                            set slot = slot + 1
                        endloop
                    endif
                    // КНОПКИ раз в 0.09 с (не каждый тик — экономия нативов).
                    set refreshTimer = refreshTimer + 0.03
                    if refreshTimer >= 0.09 then
                        set refreshTimer = 0.0
                        call RefreshSwordButtons()
                    endif
                else
                    // КОНЕЦ: герой удалён из игры — убрать мечи SF и состояние.
                    call SetSwordGuard(false)
                    call RemoveSavedInteger(AltairTable, GetHandleId(c), 0)
                    set c = null
                    set m_AltairHero[i] = m_AltairHero[MUI_AltairHero]
                    set MUI_AltairHero = MUI_AltairHero - 1
                    set i = i - 1
                    if MUI_AltairHero == -1 then
                        call AltairTick_Off(17)
                    endif
                    call this.destroy()
                endif
                set i = i + 1
            endloop
        endmethod

        static method AltairHero_Register takes unit NewC returns thistype
            local thistype this = LoadInteger(AltairTable, GetHandleId(NewC), 0)
            local integer slot = 0
            if this != 0 then
                return this // уже зарегистрирована
            endif
            set this = thistype.create()
            set MUI_AltairHero = MUI_AltairHero + 1
            set m_AltairHero[MUI_AltairHero] = this
            set c = NewC
            set stacks = 0
            set shownStacks = -1
            set stackTimer = 0.0
            set swordToggle = false
            set guardAngle = 0.0
            set seCost = AltairSE_Cost // 2
            set refundAbility = 0
            set refundCooldown = 0.0
            set gDisabled = false
            set refreshTimer = 0.0
            loop
                exitwhen slot > 6
                set holoLevel[slot] = 0
                set swordDisabled[slot] = false
                if slot < 6 then
                    set guard[slot] = null
                endif
                // Q..T учит сам игрок; F и G, а также все кнопки Sword Princess выдаются здесь.
                if slot >= 5 then
                    call UnitAddAbility(c, AltairHoloAbility[slot])
                    call UnitMakeAbilityPermanent(c, true, AltairHoloAbility[slot])
                endif
                call UnitAddAbility(c, AltairSwordAbility[slot])
                call UnitMakeAbilityPermanent(c, true, AltairSwordAbility[slot])
                set slot = slot + 1
            endloop
            // Кнопка «закрыть реалм» T: лежит на герое, видна только пока реалм открыт (AltairT).
            call UnitAddAbility(c, AltairTClose_ID)
            call UnitMakeAbilityPermanent(c, true, AltairTClose_ID)
            call SetPlayerAbilityAvailable(GetOwningPlayer(c), AltairTClose_ID, false)
            // T2 «перенести портал»: на месте T, видна только пока реалм открыт.
            call UnitAddAbility(c, AltairT2_ID)
            call UnitMakeAbilityPermanent(c, true, AltairT2_ID)
            call SetPlayerAbilityAvailable(GetOwningPlayer(c), AltairT2_ID, false)
            // Клавиша S отменяет SR (AltairSR_OnStopKey).
            call BlzTriggerRegisterPlayerKeyEvent(AltairSR_KeyTrigger, GetOwningPlayer(c), OSKEY_S, 0, true)
            call SaveInteger(AltairTable, GetHandleId(c), 0, this)
            call ApplyForm(Altair_FormHolopsicon)
            if MUI_AltairHero == 0 then
                call AltairTick_On(17)
            endif
            return this
        endmethod

        // Death.j: смерть героя (кроме самой Altair) даёт каждой Altair AltairSF_DeathStacks,
        // не героя / иллюзии — AltairSF_UnitDeathStacks.
        static method AltairHero_OnHeroDeath takes unit dying, integer amount returns nothing
            local integer i = 0
            local thistype this
            loop
                exitwhen i > MUI_AltairHero
                set this = m_AltairHero[i]
                if c != dying and GetHeroLevel(c) >= AltairSF_StackStartLevel then // с 12 уровня
                    call AddStacks(amount) // 10 за героя, 5 за юнита
                endif
                set i = i + 1
            endloop
        endmethod
    endstruct

    // ==================== Q: PPSH Spray ====================
    // КАК РАБОТАЕТ Q:
    //   AltairQ.AltairQ_Start  герой разворачивается к точке, круг на земле, звук, считается урон.
    //   AltairQ.AltairQ_Loop   каждый тик летит пуля (AltairQBullet — только визуал), раз в 0.12 с вспышка ствола;
    //                          r == AltairQ_DamageAt (0.15) и ещё 3 раза через 0.15 — урон + стан врагам в AltairQ_Aoe и на линии до точки;
    //                          r == AltairQ_SprayTime (0.6) или смерть героя — конец.

    // Одна пуля: летит (MoveEff2) от ствола к точке в круге, в конце вспышка попадания. Урона не наносит.
    private struct AltairQBullet
        private static integer array m_AltairQBullet
        private static integer MUI_AltairQBullet = -1
        effect e
        real d // сколько ещё лететь
        real a // направление

        static method AltairQBullet_Loop takes nothing returns nothing
            local thistype this
            local integer i = 0
            local real step = AltairQ_BulletSpeed*0.03 // AltairQ_BulletSpeed = 2600
            loop
                exitwhen i > MUI_AltairQBullet
                set this = m_AltairQBullet[i]
                set d = d - step
                if d > 0.0 and PathableCheck(GetEffX(e) + step*Cos(a), GetEffY(e) + step*Sin(a)) then
                    call MoveEff2(e, step, a)
                else
                    // ПОПАДАНИЕ: пуля исчезает, вспышка и иногда пыль.
                    call DestroyEffect(EffectSpawn("war3mapImported\\wos_hit-juhuang1.mdl", GetEffX(e), GetEffY(e), GetRandomReal(0.0, 359.0), 1.5, 0.5,GetRandomReal(50,100)))
                    if GetRandomInt(1, 3) == 1 then
                        call DestroyEffect(EffectSpawn("war3mapImported\\wos_dustbrown.mdl", GetEffX(e), GetEffY(e), GetRandomReal(0.0, 359.0), 1.5, 0.4, 0.0))
                    endif
                    call DestroyEffect(e)
                    set e = null
                    set m_AltairQBullet[i] = m_AltairQBullet[MUI_AltairQBullet]
                    set MUI_AltairQBullet = MUI_AltairQBullet - 1
                    set i = i - 1
                    if MUI_AltairQBullet == -1 then
                        call AltairTick_Off(1)
                    endif
                    call this.destroy()
                endif
                set i = i + 1
            endloop
        endmethod

        static method AltairQBullet_Fire takes real fromX, real fromY, real toX, real toY returns nothing
            local thistype this = thistype.create()
            set MUI_AltairQBullet = MUI_AltairQBullet + 1
            set m_AltairQBullet[MUI_AltairQBullet] = this
            set a = Atan2(toY - fromY, toX - fromX)
            set d = SquareRoot((toX - fromX)*(toX - fromX) + (toY - fromY)*(toY - fromY))
            set e = EffectSpawn("war3mapImported\\wos_alucard bullet.mdl", fromX, fromY, a*bj_RADTODEG, 2.0, 0.8, 120.0)
            if MUI_AltairQBullet == 0 then
                call AltairTick_On(1)
            endif
        endmethod
    endstruct

    private struct AltairQ
        private static integer array m_AltairQ
        private static integer MUI_AltairQ = -1
        unit c
        real x // точка каста
        real y
        real r // прошло с каста
        real rmax // AltairQ_SprayTime
        integer flashCount // тики до следующей вспышки ствола
        real dmg

        static method AltairQ_Loop takes nothing returns nothing
            local thistype this
            local integer i = 0
            local real distance
            local real a
            local real muzzleX
            local real muzzleY
            local unit u
            local real sx
            local real sy
            local real dx
            local real dy
            local real len2
            local real t
            local real px
            local real py
            local real lineAoe
            local boolean inZone
            loop
                exitwhen i > MUI_AltairQ
                set this = m_AltairQ[i]
                if AltairAlive(c) and r <= rmax then
                    set r = RoundReal(r + 0.03, 2)
                    // Ствол — в 75 перед героем в сторону точки.
                    set a = GAngle2(c, x, y)
                    set muzzleX = GetUnitX(c) + 75.0*Cos(a)
                    set muzzleY = GetUnitY(c) + 75.0*Sin(a)
                    // УРОН на AltairQ_DamageAt.
                    if r == AltairQ_DamageAt then 
                    call SetUnitTimeScale(c,0.5)
                    call MakeSound("war3mapimported\\Hero_Altair_Q5")
                        call VisionTimed(GetOwningPlayer(c), x, y, AltairQ_Aoe*1.6, 2.0) // AltairQ_Aoe = 300
                    endif
                    if r == AltairQ_DamageAt or r == AltairQ_DamageAt+0.15 or r == AltairQ_DamageAt+0.3 or r == AltairQ_DamageAt+0.45 then // AltairQ_DamageAt = 0.15
                        call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_AFBpulverize.mdl",c,"hand left"))
                        // Зона = круг AltairQ_Aoe в точке + линия от Altair до точки, ширина (радиус) растёт
                        // от AltairQ_LineStartAoe*Aoe (0.3) у Altair до полного Aoe в конце. Враг — максимум 1 раз за цикл (4 цикла).
                        set sx = GetUnitX(c)
                        set sy = GetUnitY(c)
                        set dx = x - sx
                        set dy = y - sy
                        set len2 = dx*dx + dy*dy
                        call GroupEnumUnitsInRange(AltairGroup, (sx + x)*0.5, (sy + y)*0.5, SquareRoot(len2)*0.5 + AltairQ_Aoe, NoDecor_Cond) // AltairQ_Aoe = 300
                        loop
                            set u = FirstOfGroup(AltairGroup)
                            exitwhen u == null
                            call GroupRemoveUnit(AltairGroup, u)
                            set inZone = IsUnitInRangeXY(u, x, y, AltairQ_Aoe)
                            if not inZone and len2 > 1.0 then
                                set t = ((GetUnitX(u) - sx)*dx + (GetUnitY(u) - sy)*dy)/len2
                                if t >= 0.0 and t <= 1.0 then
                                    set px = sx + dx*t - GetUnitX(u)
                                    set py = sy + dy*t - GetUnitY(u)
                                    set lineAoe = AltairQ_Aoe*(AltairQ_LineStartAoe + (1.0 - AltairQ_LineStartAoe)*t) // 300 x (0.3 .. 1.0)
                                    set inZone = px*px + py*py <= lineAoe*lineAoe
                                endif
                            endif
                            if inZone and SpellBool(u) and IsUnitEnemy(u, GetOwningPlayer(c)) then
                                call DamageSource(AltairQ_ID)
                                call dmgphys(c, u, dmg) // физ.
                                call DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\Other\\Stampede\\StampedeMissileDeath.mdl", u, "chest"))
                                call StunUnit(c, u, AltairQ_Stun) // AltairQ_Stun = 0.5
                            endif
                        endloop
                        call DecorRemove(c, x, y, AltairQ_Aoe, AltairQ_Decor) // AltairQ_Aoe = 300, AltairQ_Decor = 20
                    endif
                    
                    // ПУЛЯ каждый тик в случайную точку круга (равномерно по площади — sqrt).
                    set distance = AltairQ_Aoe*SquareRoot(GetRandomReal(0.0, 1.0)) // AltairQ_Aoe = 300
                    set a = GetRandomReal(0.0, 2.0*bj_PI)
                    call AltairQBullet.AltairQBullet_Fire(muzzleX, muzzleY, x + distance*Cos(a), y + distance*Sin(a))
                    // ВСПЫШКА СТВОЛА каждые 4 тика (0.12 с).
                    set flashCount = flashCount - 1
                    if flashCount <= 0 then
                        set flashCount = 4
                        set a = GAngle2(c, x, y)
                        call DestroyEffect(EffectSpawn("war3mapImported\\wos_alucard bulletfire.mdl", muzzleX, muzzleY, a*bj_RADTODEG, 1.5, 0.8, 90.0))
                    endif
                else
                    call StopSpellUnit2(c)
                    // КОНЕЦ очереди (время вышло или Altair умерла).
                    set c = null
                    set m_AltairQ[i] = m_AltairQ[MUI_AltairQ]
                    set MUI_AltairQ = MUI_AltairQ - 1
                    set i = i - 1
                    if MUI_AltairQ == -1 then
                        call AltairTick_Off(2)
                    endif
                    call this.destroy()
                endif
                set i = i + 1
            endloop
            set u = null
        endmethod

        static method AltairQ_Start takes unit NewC, real NewX, real NewY returns nothing
            local thistype this = thistype.create()
            local integer lvl = IMaxBJ(1, GetUnitAbilityLevel(NewC, AltairQ_ID))
            set MUI_AltairQ = MUI_AltairQ + 1
            set m_AltairQ[MUI_AltairQ] = this
            set c = NewC
            set x = NewX
            set y = NewY
            set r = 0.0
            set rmax = AltairQ_SprayTime // 0.6
            set flashCount = 0 // первая вспышка на первом тике
            set dmg = GetHeroInt(c, true)*(AltairQ_DamageIntBase + AltairQ_DamageIntStep*(lvl - 1)) + AltairQ_DamageStatic + AltairQ_DamageStaticStep*(lvl - 1) // 100 + Int x (1 + 1/ур.)
            set dmg = dmg /4 
            call SetUnitFacing(c, GAngle2(c, x, y)*bj_RADTODEG)
            call StartSpellUnit2(c)
            call SetUnitTimeScale(c,1.5)
            call SetUnitAnimationByIndex(c,11)
            //call ColorEffDummy3(EffectSpawn("war3mapImported\\wos_yc_bluemorphcircle3.mdl", x, y, 0.0, 2.0, AltairQ_Aoe/220.0, 5.0), 0.25, 255, 255, 255, 0.35) // AltairQ_Aoe = 300
            call MakeSound("war3mapImported\\Hero_Altair_Q" + I2S(GetRandomInt(1, 3))) // Q1 «Глупец», Q2 «Попробуй ещё раз», Q3 «Увы, жаль»
            if MUI_AltairQ == 0 then
                call AltairTick_On(2)
            endif
        endmethod
    endstruct

    // ==================== W: Third / Ninth Movement ====================
    // КАК РАБОТАЕТ W:
    //   AltairW.AltairW_Start  рывок к цели (союзник или враг), вспышка на старте, герой «в касте» (StartSpellUnit2).
    //   AltairW.AltairW_Loop   MoveUnit со скоростью AltairW_Speed, шлейф образов (белые к союзнику, чёрные к врагу);
    //                          в AltairW_ContactRange — ПРИБЫТИЕ, вокруг цели лепестки:
    //                            союзник (Third Movement): снять дебаффы, бафф B076 на один удар от 100 урона, лечение во времени;
    //                            враг (Ninth Movement): снять все баффы и щиты, магический урон, дебафф B077
    //                              (AltairWAura.AltairWAura_Erase: пока он висит, новые баффы/щиты врага стираются);
    //                          после прибытия пауза рывка снимается.
    //                          На высоте AltairW_FxHeight: HiyukiSprint летит к цели с расстояния AltairW_FxBack,
    //                          второй эффект остаётся в AltairW_Fx2Back от точки каста по цели.
    //                          Конец: прибытие / AltairW_MaxDashTime / смерть одного из двоих.
    //   DmgSys снимает B076 после блока, Starts показывает щит по этому баффу.

    // Щит Third Movement на союзнике: AltairTable[союзник][10] = Altair, [11] = уровень W (для меча AltairWCounter).
    // Стирание Ninth Movement (AltairTable[герой][9]), только с AltairW_EnhancedLevel (35) уровня героя:
    //   B077 обозначает стирание. Тик снимает позитивные баффы цели каждые
    //   AltairW_ErasePeriod до конца 3-секундного окна. Обычный W снимает баффы один раз.
    private struct AltairWAura
        private static integer array m_AltairWAura
        private static integer MUI_AltairWAura = -1
        unit c
        unit td // враг под дебаффом (null = стирания нет)
        real r // сколько длится стирание
        real rmax // длительность дебаффа W (3..7 с)
        real erase // до следующего стирания баффов цели

        // Найти экземпляр этой Altair или создать пустой.
        static method AltairWAura_Get takes unit NewC returns thistype
            local thistype this = LoadInteger(AltairTable, GetHandleId(NewC), 9)
            if this == 0 then
                set this = thistype.create()
                set MUI_AltairWAura = MUI_AltairWAura + 1
                set m_AltairWAura[MUI_AltairWAura] = this
                set c = NewC
                set td = null
                call SaveInteger(AltairTable, GetHandleId(c), 9, this)
                if MUI_AltairWAura == 0 then
                    call AltairTick_On(19)
                endif
            endif
            return this
        endmethod


        static method AltairWAura_Loop takes nothing returns nothing
            local thistype this
            local integer i = 0
            loop
                exitwhen i > MUI_AltairWAura
                set this = m_AltairWAura[i]
                // ---------- СТИРАНИЕ (Ninth Movement) ----------
                if td != null then
                    set r = RoundReal(r + 0.03, 2)
                    if r >= rmax or not AltairAlive(td) then
                        set td = null
                    else
                        set erase = erase - 0.03
                        if erase <= 0.0 then
                            set erase = erase + AltairW_ErasePeriod
                            call GearStripPositiveBuffs(td)
                        endif
                    endif
                endif
                if td == null then
                    // КОНЕЦ: стирать некого.
                    call RemoveSavedInteger(AltairTable, GetHandleId(c), 9)
                    set c = null
                    set m_AltairWAura[i] = m_AltairWAura[MUI_AltairWAura]
                    set MUI_AltairWAura = MUI_AltairWAura - 1
                    set i = i - 1
                    if MUI_AltairWAura == -1 then
                        call AltairTick_Off(19)
                    endif
                    call this.destroy()
                endif
                set i = i + 1
            endloop
        endmethod

        // Из AltairW при прибытии к врагу: B077 и стирание новых баффов в течение заданного срока.
        static method AltairWAura_Erase takes unit NewC, unit NewTd, integer NewLvl, real duration returns nothing
            local thistype this = thistype.AltairWAura_Get(NewC)
            set td = NewTd
            set r = 0.0
            set rmax = duration
            set erase = AltairW_ErasePeriod
            call BuffUnit01(td, td, AltairW_DebuffSpell_ID, "slow", NewLvl)
        endmethod

    endstruct

    private struct AltairW
        private static integer array m_AltairW
        private static integer MUI_AltairW = -1
        unit c
        unit td // цель рывка
        effect e
        effect e2
        effect fx
        real fxX
        real fxY
        boolean dashDone // рывок закончен, ждём только fx
        boolean ally // союзник (Third Movement) или враг (Ninth Movement)
        integer lvl
        real r // прошло с каста
        real rmax // AltairW_MaxDashTime

        static method AltairW_Loop takes nothing returns nothing
            local thistype this
            local integer i = 0
            local real distance
            local real a
            local real duration
            local real x
            local real y
            local real fxStep = AltairW_FxSpeed*0.03
            loop
                exitwhen i > MUI_AltairW
                set this = m_AltairW[i]
                // Летящий эффект догоняет цель и держится в 50 над землёй.
                if fx != null then
                    set x = GetUnitX(td) - fxX
                    set y = GetUnitY(td) - fxY
                    if not AltairAlive(td) or x*x + y*y <= fxStep*fxStep then
                        call MyRemoveEff(fx, 0.3)
                        set fx = null
                    else
                        set a = Atan2(y, x)
                        set fxX = fxX + fxStep*Cos(a)
                        set fxY = fxY + fxStep*Sin(a)
                        call BlzSetSpecialEffectPosition(fx, fxX-350*Cos(a), fxY-350*Sin(a), AltairGroundZ(fxX, fxY) + AltairW_FxHeight)
                        call BlzSetSpecialEffectYaw(fx, a)
                    endif
                endif
                if not dashDone and AltairAlive(c) and AltairAlive(td) and r < rmax then
                    set r = RoundReal(r + 0.03, 2)
                    set distance = SR2(c, td)
                    set a = GAngle(c, td)
                    if distance > AltairW_ContactRange then // AltairW_ContactRange = 90
                        // РЫВОК: шаг не дальше, чем до половины дистанции контакта (не проскочить цель).
                        call MoveUnit(c, RMinBJ(AltairW_Speed*0.03, distance - AltairW_ContactRange*0.5), a) // AltairW_Speed = 2000
                        call DecorRemove(c, GetUnitX(c), GetUnitY(c), 120.0, AltairW_Decor) // AltairW_Decor = 20
                        call SetUnitFacing(c, a*bj_RADTODEG)
                    else
                        // ПРИБЫТИЕ.
                        set r = 9999.0 // на следующем тике — конец
                        set duration = AltairW_Duration + AltairW_DurationStep*(lvl - 1) // 3 + 1/ур.
                        set x = GetUnitX(td)
                        set y = GetUnitY(td)
                        if ally then
                            // Third Movement: сюжет переписан цветами — дебаффы сняты, блок, лечение во времени.
                            call GearRemoveNegativeBuffs(td)
                            call BuffUnit01(c, td, AltairW_ShieldSpell_ID, "bloodlust", lvl) // B076 на 3 с
                            // Кто наложил щит: враг, ударивший союзника под B076, получает меч (AltairWCounter).
                            call SaveUnitHandle(AltairTable, GetHandleId(td), 10, c)
                            call SaveInteger(AltairTable, GetHandleId(td), 11, lvl)
                            static if LIBRARY_WOSTestMinimalRuntime then
                                call TestAltairShieldWatch.evaluate(td)
                            endif
                            call HPS(c, td, GetHeroInt(c, true)*(AltairW_HealIntBase + AltairW_HealIntStep*(lvl - 1)), duration) // Int x (1 + 0.25/ур.)
                            call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_HealBlue.mdl", td, "origin"))
                            
                            call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_ZK_YC_danmu.mdl",td,"chest"))
                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_eff-yingxiong37.mdx", x, y, GetRandomReal(0.0, 359.0), 1.0, 2.5, 0.0))
                            call EffectSpawn2("war3mapImported\\wos_az_20200523153-1.mdx", x, y, GetRandomReal(0.0, 359.0), 1.0, 1, 0.0,0.75)
                        elseif SpellBool(td) and IsUnitEnemy(td, GetOwningPlayer(c)) then
                            // Ninth Movement: снимает позитивные баффы, затем наносит урон.
                            call GearStripPositiveBuffs(td)
                            call DamageSource(AltairW_ID)
                            call DestroyEffect(EffectSpawnColor("war3mapImported\\wos_FreezingRing.mdx", x, y, GetRandomReal(0.0, 359.0), 2.0, 2.5, 50.0,0,0,0,255))
                            //call EffectSpawnColor2("war3mapImported\\wos_ZK_BL_HBST6.mdl",x,y,1,1.5,0.55,1,0.21,111,125,150,180)
                            call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_ZK_YC_danmu.mdl",td,"chest"))
                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_eff-yingxiong37.mdx", x, y, GetRandomReal(0.0, 359.0), 1.0, 2.5, 0.0))
                            call EffectSpawn2("war3mapImported\\wos_az_20200523153-1.mdx", x, y, GetRandomReal(0.0, 359.0), 1.0, 1.5, 0.0,0.75)
                            call dmgphys(c, td, GetHeroInt(c, true)*(AltairW_DamageIntBase + AltairW_DamageIntStep*(lvl - 1)) + AltairW_DamageStatic + AltairW_DamageStaticStep*(lvl - 1)) // 100 + Int x (1 + 1/ур.), физ.
                            // Дебаффы врагу — после снятия баффов (иначе их сразу сотрёт):
                            //   Shield Break B07D на 4 с, с 35 ур. 7 с (снимается диспелом) — щиты цели пробиваются полностью;
                            //   с AltairW_EnhancedLevel (35) уровня — ещё Erased B077 на 3 с: позитивные баффы стираются постоянно.
                            if GetHeroLevel(c) >= AltairW_EnhancedLevel then
                                call BuffUnit01(c, td, AltairW_PierceSpell_ID, "curse", AltairW_PierceLevel35) // 7 с
                            else
                                call BuffUnit01(c, td, AltairW_PierceSpell_ID, "curse", AltairW_PierceLevel) // 4 с
                            endif
                            if GetHeroLevel(c) >= AltairW_EnhancedLevel then
                                call AltairWAura.AltairWAura_Erase(c, td, 1, AltairW_EnhancedTime) // AltairW_EnhancedTime = 3
                            endif
                        endif
                        // С AltairW_SelfShieldLevel (25) уровня героя: тот же щит B076 (блок + падающие мечи) — на саму Altair,
                        // независимо от того, союзник цель или враг.
                        if td != c and GetHeroLevel(c) >= AltairW_SelfShieldLevel and AltairAlive(c) then
                            call BuffUnit01(c, c, AltairW_ShieldSpell_ID, "bloodlust", lvl) // B076 на 3 с
                            call SaveUnitHandle(AltairTable, GetHandleId(c), 10, c)
                            call SaveInteger(AltairTable, GetHandleId(c), 11, lvl)
                            static if LIBRARY_WOSTestMinimalRuntime then
                                call TestAltairShieldWatch.evaluate(c)
                            endif
                        endif
                        call DecorRemove(c, x, y, 200.0, AltairW_Decor) // AltairW_Decor = 20
                        call VisionTimed(GetOwningPlayer(c), x, y, 500.0, 2.0)
                    endif
                elseif not dashDone then
                    // КОНЕЦ РЫВКА: герой снова управляем.
                    set dashDone = true
                    // 09.12e: Charge — не догнала (время вышло / цель погибла; прибытие ставит r = 9999):
                    // возврат WOS_CHASE_REFUND_CD % КД и всей маны W.
                    if r < 9998.0 then
                        call GearChaseWhiff(c, AltairW_ID)
                    endif
                    call GearChaseEnd(c)
                    call StopSpellUnit2(c)
                    call DestroyEffect(e)
                    call DestroyEffect(e2)
                    set e = null
                    set e2 = null
                endif
                if dashDone and fx == null then
                    // КОНЕЦ: рывок закончен и эффект долетел.
                    call DestroyEffect(e)
                    call DestroyEffect(e2)
                    set e = null
                    set e2 = null
                    set c = null
                    set td = null
                    set m_AltairW[i] = m_AltairW[MUI_AltairW]
                    set MUI_AltairW = MUI_AltairW - 1
                    set i = i - 1
                    if MUI_AltairW == -1 then
                        call AltairTick_Off(3)
                    endif
                    call this.destroy()
                endif
                set i = i + 1
            endloop
        endmethod

        // false = нет цели или цель — сама Altair (каст не засчитан).
        static method AltairW_Start takes unit NewC, unit NewTd returns boolean
            local thistype this
            local real a
            local real tx
            local real ty
            if NewTd == null or NewTd == NewC then
                return false
            endif
            set this = thistype.create()
            set MUI_AltairW = MUI_AltairW + 1
            set m_AltairW[MUI_AltairW] = this
            set c = NewC
            set td = NewTd
            set ally = IsUnitAlly(td, GetOwningPlayer(c))
            set lvl = IMaxBJ(1, GetUnitAbilityLevel(c, AltairW_ID))
            set r = 0.0
            set rmax = AltairW_MaxDashTime // 1.2
            // 09.12e: Charge — лимит рывка не меньше «стартовая дистанция + WOS_CHASE_SLACK» (90 за тик)
            set rmax = GearChaseTime(c, td, rmax, 0.0, AltairW_Speed*0.03)
            call GearChaseBegin(c)
            set dashDone = false
            // Эффекты считаются от цели в сторону Altair (a = от цели к герою).
            set tx = GetUnitX(c)
            set ty = GetUnitY(c)
            set a = GAngle(c, td)
            set fxX = tx - AltairW_FxBack*Cos(a)
            set fxY = ty - AltairW_FxBack*Sin(a)
            set fx = EffectSpawn(AltairW_FxModel, fxX, fxY, a*bj_RADTODEG + 180.0, 0.5, 1.0, AltairW_FxHeight)
            call BlzPlaySpecialEffect(fx, ANIM_TYPE_BIRTH)
            call EffectSpawn2(AltairW_Fx2Model, tx - AltairW_Fx2Back*Cos(a), ty - AltairW_Fx2Back*Sin(a), a*bj_RADTODEG + 180.0, 1.0, 0.6, AltairW_FxHeight, AltairW_Fx2Time)
            set e = AddSpecialEffectTarget("war3mapImported\\wos_blossomsmissile_red.mdl",c,"hand right")
            set e2 = AddSpecialEffectTarget("war3mapImported\\wos_blossomsmissile_red.mdl",c,"hand right")
            call StartSpellUnit2(c)
            call SetUnitAnimationByIndex(c, 7)
            if ally then
                call AltairVoice.AltairVoice_Start("war3mapImported\\Hero_Altair_W1", 1.04, 2.28) // «Holopsicon, Third Movement: Representation Exposition» (W1a 1.04 с, W1b 1.24 с)
            else
                call AltairVoice.AltairVoice_Start("war3mapImported\\Hero_Altair_W2", 0.88, 2.23) // «Holopsicon, Ninth Movement: Fate Restoration» (W2a 0.88 с, W2b 1.35 с)
            endif
            if MUI_AltairW == 0 then
                call AltairTick_On(3)
            endif
            return true
        endmethod
    endstruct

    // ==================== W: меч щита Third Movement ====================
    // Враг ударил союзника под щитом B076 (DmgSys -> Altair_ShieldCounter) -> над врагом падает меч
    // AltairW_CounterModel (на груди), через AltairW_CounterDelay (0.21 — падение в модели) магический урон от Altair,
    // наложившей щит. Один враг — не чаще раза в AltairW_CounterCooldown.
    private struct AltairWCounter
        private static integer array m_AltairWCounter
        private static integer MUI_AltairWCounter = -1
        unit c // Altair
        unit td // враг
        real r
        real dmg

        static method AltairWCounter_Loop takes nothing returns nothing
            local thistype this
            local integer i = 0
            loop
                exitwhen i > MUI_AltairWCounter
                set this = m_AltairWCounter[i]
                set r = RoundReal(r + 0.03, 2)
                if r >= AltairW_CounterDelay or not AltairAlive(td) then // AltairW_CounterDelay = 0.21
                    // УДАР клинков (если враг ещё жив): урон и кровь, как у Alucard W; затем конец.
                    if AltairAlive(td) and SpellBool(td) and GetUnitTypeId(c) != 0 then
                        call DamageSource(AltairW_ID)
                        call dmgphys(c, td, dmg) // меч щита W: физ.
                        call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_blood impact.mdl", td, "chest"))
                        call DestroyEffect(EffectSpawn("war3mapImported\\wos_claw blood splatter (1).mdl", GetUnitX(td), GetUnitY(td), GetRandomReal(0.0, 359.0), 2.0, 1.5, 155.0))
                    endif
                    set c = null
                    set td = null
                    set m_AltairWCounter[i] = m_AltairWCounter[MUI_AltairWCounter]
                    set MUI_AltairWCounter = MUI_AltairWCounter - 1
                    set i = i - 1
                    if MUI_AltairWCounter == -1 then
                        call AltairTick_Off(21)
                    endif
                    call this.destroy()
                endif
                set i = i + 1
            endloop
        endmethod

        static method AltairWCounter_Start takes unit attacker, unit ally returns nothing
            local thistype this
            local unit caster = LoadUnitHandle(AltairTable, GetHandleId(ally), 10)
            local integer lvl = IMaxBJ(1, LoadInteger(AltairTable, GetHandleId(ally), 11))
            if caster == null or not IntegerCdKey(attacker, AltairW_CounterKey, AltairW_CounterCooldown) then // 0.5 с на врага
                set caster = null
                return
            endif
            set this = thistype.create()
            set MUI_AltairWCounter = MUI_AltairWCounter + 1
            set m_AltairWCounter[MUI_AltairWCounter] = this
            set c = caster
            set td = attacker
            set r = 0.0
            set dmg = GetHeroInt(c, true)*(AltairW_DamageIntBase + AltairW_DamageIntStep*(lvl - 1)) // Int x 1/2/3/4/5 (как W по врагу, без статика)
            call EffectSpawnTarget(AltairW_CounterModel, td, "chest", GetRandomReal(0.0, 359.0), 1.0, 1.0, 0.0, AltairW_CounterLife) // клинки падают на грудь врага
            set caster = null
            if MUI_AltairWCounter == 0 then
                call AltairTick_On(21)
            endif
        endmethod
    endstruct

    // ==================== E: поезд RoundEnd (память сошедших и восстановленный поезд) ====================
    // КАК РАБОТАЕТ:
    //   AltairTrain_Watch   (тик героя, раз в AltairE_TrainScanPeriod) помнит каждый поезд нейтрала (h00G / h02N):
    //                       где он и куда едет. Поезд пропал не у конца тоннеля (впереди на AltairE_TrainEndCheck
    //                       проходимо) — значит сошёл с рельсов: «обломок» хранится AltairE_TrainWreckTime (60 с).
    //   AltairTrain_RestoreNear  (импульс E) каждый обломок в круге E — снова поезд того же вида и поворота.
    //   AltairTrain_Loop    восстановленный поезд — обычная логика RoundEnd: разгон 1 -> 75, невидимый B017 едет
    //                       за ним (его ломают способности, R копирует), удар на 550 впереди (275, стан 1.5, тянет),
    //                       в конце тоннеля / при сходе / через 10 с — взрыв 650. Бьёт ВСЕХ, Altair тоже.
    private struct AltairTrain
        private static integer array m_AltairTrain
        private static integer MUI_AltairTrain = -1
        // Слежение за поездами на карте.
        private static unit array watchUnit
        private static real array watchX
        private static real array watchY
        private static real array watchA // направление езды (рад)
        private static integer array watchType
        private static boolean array watchSeen
        private static integer watchCount = 0
        private static real scanTimer = 0.0
        // Обломки (сошедшие поезда), которые может вернуть E.
        private static real array wreckX
        private static real array wreckY
        private static real array wreckA
        private static integer array wreckType
        private static real array wreckTime
        private static integer wreckCount = 0
        unit d // поезд
        destructable blocker // B017 едет за поездом
        real a // направление езды (рад)
        real speed
        real r
        real dmg // удар носом
        real dmg2 // взрыв
        group hit // кого уже ударил

        // Направление езды: модель Metro смотрит назад (RoundEnd ставит поворот + 180), Thomas — вперёд.
        private static method TravelAngle takes unit train returns real
            if GetUnitTypeId(train) == AltairR_TrainMetroID then
                return (GetUnitFacing(train) + 180.0)*bj_DEGTORAD
            endif
            return GetUnitFacing(train)*bj_DEGTORAD
        endmethod

        static method AltairTrain_Watch takes nothing returns nothing
            local unit u
            local integer k
            local boolean found
            set scanTimer = scanTimer + 0.03
            if scanTimer < AltairE_TrainScanPeriod then // AltairE_TrainScanPeriod = 0.15
                return
            endif
            // Обломки стареют.
            set k = 0
            loop
                exitwhen k >= wreckCount
                set wreckTime[k] = wreckTime[k] - scanTimer
                if wreckTime[k] <= 0.0 then
                    set wreckCount = wreckCount - 1
                    set wreckX[k] = wreckX[wreckCount]
                    set wreckY[k] = wreckY[wreckCount]
                    set wreckA[k] = wreckA[wreckCount]
                    set wreckType[k] = wreckType[wreckCount]
                    set wreckTime[k] = wreckTime[wreckCount]
                else
                    set k = k + 1
                endif
            endloop
            set scanTimer = 0.0
            set k = 0
            loop
                exitwhen k >= watchCount
                set watchSeen[k] = false
                set k = k + 1
            endloop
            // Поезда нейтрала (у них Locust — ищем по игроку, не по радиусу).
            call GroupEnumUnitsOfPlayer(AltairGroup, Player(PLAYER_NEUTRAL_PASSIVE), null)
            loop
                set u = FirstOfGroup(AltairGroup)
                exitwhen u == null
                call GroupRemoveUnit(AltairGroup, u)
                if GetUnitTypeId(u) == AltairR_TrainMetroID or GetUnitTypeId(u) == AltairR_TrainThomasID then // 'h00G' / 'h02N'
                    set found = false
                    set k = 0
                    loop
                        exitwhen k >= watchCount or found
                        if watchUnit[k] == u then
                            set found = true
                        else
                            set k = k + 1
                        endif
                    endloop
                    if not found and watchCount < 16 then
                        set k = watchCount
                        set watchCount = watchCount + 1
                        set watchUnit[k] = u
                        set found = true
                    endif
                    if found then
                        set watchSeen[k] = true
                        set watchX[k] = GetUnitX(u)
                        set watchY[k] = GetUnitY(u)
                        set watchA[k] = thistype.TravelAngle(u)
                        set watchType[k] = GetUnitTypeId(u)
                    endif
                endif
            endloop
            // Пропавшие поезда: не у конца тоннеля -> обломок.
            set k = 0
            loop
                exitwhen k >= watchCount
                if not watchSeen[k] then
                    if wreckCount < 16 and PathableCheck(watchX[k] + AltairE_TrainEndCheck*Cos(watchA[k]), watchY[k] + AltairE_TrainEndCheck*Sin(watchA[k])) then // AltairE_TrainEndCheck = 580
                        set wreckX[wreckCount] = watchX[k]
                        set wreckY[wreckCount] = watchY[k]
                        set wreckA[wreckCount] = watchA[k]
                        set wreckType[wreckCount] = watchType[k]
                        set wreckTime[wreckCount] = AltairE_TrainWreckTime // 60
                        set wreckCount = wreckCount + 1
                    endif
                    set watchCount = watchCount - 1
                    set watchUnit[k] = watchUnit[watchCount]
                    set watchX[k] = watchX[watchCount]
                    set watchY[k] = watchY[watchCount]
                    set watchA[k] = watchA[watchCount]
                    set watchType[k] = watchType[watchCount]
                    set watchSeen[k] = watchSeen[watchCount]
                    set watchUnit[watchCount] = null
                else
                    set k = k + 1
                endif
            endloop
            set u = null
        endmethod

        // Чистый урон поезда (как EnvironmentHpLoss в RoundEnd: снимается HP, мимо резистов).
        private static method HpLoss takes unit u, real damage returns nothing
            call SetHpCurrent(u, -damage)
        endmethod

        // ВЗРЫВ поезда: 650 чистого урона всем, огонь, эффекты RoundEnd; поезд гаснет за 0.75 с.
        private method Explode takes nothing returns nothing
            local real x = GetUnitX(d)
            local real y = GetUnitY(d)
            local unit u
            local unit breaker = TrainBreaker(blocker) // null — сошёл сам (конец тоннеля / время)
            call SetUnitAnimation(d, "death")
            call ColorDummy3(d, 0.0, 255, 255, 255, 0.75)
            call GroupEnumUnitsInRange(AltairGroup, x, y, AltairE_TrainBlastAoe, NoDecor_Cond) // AltairE_TrainBlastAoe = 650
            loop
                set u = FirstOfGroup(AltairGroup)
                exitwhen u == null
                call GroupRemoveUnit(AltairGroup, u)
                if SpellBool(u) then
                    call puredmg(null, u, dmg2) // чистый, золотая цифра
                    call TrainOverload(breaker, u) // перегрузка: от взорвавшего или от самой цели
                endif
            endloop
            call ScaleDummy(UnitSpawn(Player(PLAYER_NEUTRAL_PASSIVE), Fire_ID, x, y, 1, 1, 1.75, 45, 9), 7.5, 1.75, 0.5)
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_t8_by_wood_effect_order_dange_daoguang_baozha_2_2_clear.mdl", x, y, GetRandomReal(0.0, 359.0), 1.0, 1.33, 1.0))
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_BY_Wood_Effect_OnePiece_AiSi_DaYanJieYanDi_2.mdl", x, y, GetRandomReal(0.0, 359.0), 1.0, 2.85, 1.0))
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_by_wood_effect_yuzhiboyou_unusual_fenshendabaopo_2.mdl", x, y, GetRandomReal(0.0, 359.0), 1.0, 2.0, 1.0))
            set u = null
            set breaker = null
        endmethod

        static method AltairTrain_Loop takes nothing returns nothing
            local thistype this
            local integer i = 0
            local real x
            local real y
            local real dx
            local real dy
            local boolean finish
            local unit u
            loop
                exitwhen i > MUI_AltairTrain
                set this = m_AltairTrain[i]
                set r = r + 0.03
                set finish = false
                if GetUnitTypeId(d) == 0 then
                    set finish = true // поезд убран со стороны (конец раунда)
                elseif GetDestructableLife(blocker) <= 0.405 or r > AltairE_TrainMaxTime or not PathableCheck(GetUnitX(d) + AltairE_TrainEndCheck*Cos(a), GetUnitY(d) + AltairE_TrainEndCheck*Sin(a)) then
                    // СХОД (B017 сломали) / 10 с / КОНЕЦ ТОННЕЛЯ: взрыв.
                    call this.Explode()
                    set finish = true
                else
                    // ЕДЕТ: разгон как у RoundEnd.
                    set speed = RMinBJ(AltairE_TrainMaxSpeed, speed + AltairE_TrainAccel) // 1 -> 75, +0.5 за тик
                    call MoveUnit2(d, speed, a)
                    // B017 за поездом: пересоздаётся после 80 пути, между пересозданиями жизнь доливается.
                    set dx = GetUnitX(d) - GetDestructableX(blocker)
                    set dy = GetUnitY(d) - GetDestructableY(blocker)
                    if dx*dx + dy*dy < 80.0*80.0 then
                        call SetDestructableLife(blocker, GetDestructableMaxLife(blocker))
                    else
                        call RemoveDestructable(blocker)
                        set blocker = CreateDestructable(AltairR_TrainDecorID, GetUnitX(d), GetUnitY(d), 0.0, 0.01, 0)
                    endif
                    // УДАР НОСОМ: на 550 впереди, радиус 275; каждого один раз урон и стан, все тянутся с поездом.
                    set x = GetUnitX(d) + AltairE_TrainFront*Cos(a) // AltairE_TrainFront = 550
                    set y = GetUnitY(d) + AltairE_TrainFront*Sin(a)
                    call GroupEnumUnitsInRange(AltairGroup, x, y, AltairE_TrainHitAoe, NoDecor_Cond) // AltairE_TrainHitAoe = 275
                    loop
                        set u = FirstOfGroup(AltairGroup)
                        exitwhen u == null
                        call GroupRemoveUnit(AltairGroup, u)
                        if SpellBool(u) then
                            if not IsUnitInGroup(u, hit) then
                                call GroupAddUnit(hit, u)
                                call puredmg(null, u, dmg) // чистый, золотая цифра
                                call StunUnit(u, u, AltairE_TrainStun) // 1.5
                                call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_A_[doft]hero_skeletonking_n2s_e_star.mdl", u, "chest"))
                            endif
                            call SetUnitPosition(u, x + AltairE_TrainPush*Cos(a), y + AltairE_TrainPush*Sin(a)) // AltairE_TrainPush = 15
                        endif
                    endloop
                endif
                if finish then
                    // КОНЕЦ: B017 убран; сам поезд гаснет (ColorDummy3 в Explode) или уже убран.
                    call RemoveDestructable(blocker)
                    call DestroyGroup(hit)
                    set blocker = null
                    set hit = null
                    set d = null
                    set m_AltairTrain[i] = m_AltairTrain[MUI_AltairTrain]
                    set MUI_AltairTrain = MUI_AltairTrain - 1
                    set i = i - 1
                    if MUI_AltairTrain == -1 then
                        call AltairTick_Off(20)
                    endif
                    call this.destroy()
                endif
                set i = i + 1
            endloop
            set u = null
        endmethod

        // Поезд вида NewType в точке, едет в сторону NewA — как будто его только что вызвал RoundEnd.
        static method AltairTrain_Start takes integer NewType, real NewX, real NewY, real NewA returns nothing
            local thistype this = thistype.create()
            local real facing
            local integer round = IMaxBJ(0, GetEnvironmentRoundNumber() - 1)
            local real upY = NewY
            local real downY = NewY
            // TEST-карты без путей RoundEnd: поезд остаётся на своей Y.
            static if not LIBRARY_WOSTestMinimalRuntime then
                set upY = GetRectCenterY(gg_rct_TrainLeftUp)
                set downY = GetRectCenterY(gg_rct_TrainLeftBottom)
            endif
            // На рельсы: пути горизонтальные (верхний / нижний, как спавн RoundEnd) — Y ставится на ближний путь,
            // направление строго 0 или 180 градусов (сошедший поезд мог развернуться при сходе).
            if Cos(NewA) >= 0.0 then
                set NewA = 0.0
            else
                set NewA = bj_PI
            endif
            if RAbsBJ(NewY - upY) <= RAbsBJ(NewY - downY) then
                set NewY = upY
            else
                set NewY = downY
            endif
            set facing = NewA*bj_RADTODEG
            set MUI_AltairTrain = MUI_AltairTrain + 1
            set m_AltairTrain[MUI_AltairTrain] = this
            if NewType == AltairR_TrainMetroID then
                set facing = facing + 180.0 // модель Metro смотрит назад
            endif
            set d = CreateUnit(Player(PLAYER_NEUTRAL_PASSIVE), NewType, NewX, NewY, facing)
            call ColorDummy4(d, 0.0, 255, 255, 255, 0.3)
            call SetUnitTimeScale(d, 2.0)
            set blocker = CreateDestructable(AltairR_TrainDecorID, NewX, NewY, 0.0, 0.01, 0)
            set a = NewA
            set speed = AltairE_TrainStartSpeed // 1
            set r = 0.0
            set hit = CreateGroup()
            set dmg = TRAIN_PUSH_BASE_DAMAGE + round*TRAIN_DAMAGE_PER_ROUND // 275 + 125 x (раунд - 1)
            set dmg2 = TRAIN_EXPLOSION_BASE_DAMAGE + round*TRAIN_DAMAGE_PER_ROUND // 475 + 125 x (раунд - 1)
            call MakeSound("war3mapimported\\TrainSound")
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_YC_BRS.mdl", NewX, NewY, 0.0, 1.0, AltairR_TakenRingBig, 0.0)) // AltairR_TakenRingBig = 1.4
            if MUI_AltairTrain == 0 then
                call AltairTick_On(20)
            endif
        endmethod

        // 09.12, импульс E с AltairE_TrainCallLevel (35) уровня: Altair у конца рельсов (точка спавна поезда
        // RoundEnd в радиусе AltairE_TrainCallRange) — из ближайшей точки выезжает ОДИН поезд к другому концу
        // путей (слева -> вправо, справа -> влево) с надписью «Train coming» и звуком поезда.
        static method AltairTrain_CallAtRailEnd takes unit c, real x, real y returns boolean
            local real best = AltairE_TrainCallRange * AltairE_TrainCallRange
            local real bx = 0.0
            local real by = 0.0
            local real ba = 0.0
            local boolean found = false
            local real dx
            local real dy
            local integer k = 0
            local rect spawn
            local integer kind = AltairR_TrainMetroID
            if GetHeroLevel(c) < AltairE_TrainCallLevel then
                return false
            endif
            static if not LIBRARY_WOSTestMinimalRuntime then
                loop
                    exitwhen k > 3
                    if k == 0 then
                        set spawn = gg_rct_TrainLeftUp
                    elseif k == 1 then
                        set spawn = gg_rct_TrainLeftBottom
                    elseif k == 2 then
                        set spawn = gg_rct_TrainRightUp
                    else
                        set spawn = gg_rct_TrainRightBottom
                    endif
                    set dx = GetRectCenterX(spawn) - x
                    set dy = GetRectCenterY(spawn) - y
                    if dx*dx + dy*dy <= best then
                        set best = dx*dx + dy*dy
                        set bx = GetRectCenterX(spawn)
                        set by = GetRectCenterY(spawn)
                        if k <= 1 then
                            set ba = 0.0 // слева: едет вправо
                        else
                            set ba = bj_PI // справа: едет влево
                        endif
                        set found = true
                    endif
                    set k = k + 1
                endloop
            endif
            set spawn = null
            if not found then
                return false
            endif
            if GetRandomInt(1, 2) == 2 then
                set kind = AltairR_TrainThomasID
            endif
            call thistype.AltairTrain_Start(kind, bx, by, ba) // + звук TrainSound
            call PlayersMsg("|c00FF0303Author:|r Train coming.", 3)
            return true
        endmethod

        // Импульс E: все обломки в круге — снова поезда.
        static method AltairTrain_RestoreNear takes real x, real y, real radius returns nothing
            local integer k = 0
            local real dx
            local real dy
            loop
                exitwhen k >= wreckCount
                set dx = wreckX[k] - x
                set dy = wreckY[k] - y
                if dx*dx + dy*dy <= radius*radius then
                    call thistype.AltairTrain_Start(wreckType[k], wreckX[k], wreckY[k], wreckA[k])
                    set wreckCount = wreckCount - 1
                    set wreckX[k] = wreckX[wreckCount]
                    set wreckY[k] = wreckY[wreckCount]
                    set wreckA[k] = wreckA[wreckCount]
                    set wreckType[k] = wreckType[wreckCount]
                    set wreckTime[k] = wreckTime[wreckCount]
                else
                    set k = k + 1
                endif
            endloop
        endmethod
    endstruct

    // ==================== E: Outline Origin ====================
    // КАК РАБОТАЕТ E (ускорена: один импульс, пауза снимается раньше):
    //   AltairE.AltairE_Start  анимация 11 со скоростью AltairE_AnimSpeed (1.6), звук, герой «в касте».
    //   AltairE.AltairE_Loop   r == AltairE_DomeTime (0.15): купол над Altair (поднят на AltairE_SphereHeight);
    //                          r == AltairE_StartTime (0.27): ОДИН импульс по кругу AltairE_Aoe —
    //                            всем героям (союзники, враги и сама Altair) -AltairE_CooldownReduction ко всем
    //                            геройским кнопкам (AltairE_ReduceHeroCooldowns), врагам ещё снятие позитивных
    //                            баффов и магический урон (один раз); декор в круге и всё, что забрал R, воскрешается;
    //                          r == AltairE_UnpauseTime (0.42): Altair снова управляема;
    //                          r == AltairE_EndTime (0.6): death-анимация купола, конец.
    //                          Если Altair умерла до импульса — купол убирается, импульса нет.
    //   AltairE_RestoreDecor идёт отдельным потоком (.execute): урон и КД импульса уже съели лимит операций,
    //   и в том же потоке воскрешение молча обрывалось. AltairE_CollectDeadDecor — callback перебора декора.
    //   Движок не воскрешает декор, пока на его месте стоят юниты: их на миг уносят в угол карты и возвращают.
    private struct AltairE
        private static integer array m_AltairE
        private static integer MUI_AltairE = -1
        unit c
        effect e // купол на Altair: создаётся на 0.15, death-анимация на 0.6
        real r // прошло с каста
        real rmax // AltairE_EndTime
        real dmg
        boolean paused // пауза каста ещё не снята

        // -AltairE_CooldownReduction ко всем ГЕРОЙСКИМ кнопкам юнита, кроме skipId (своя E у Altair).
        // Геройские кнопки любого героя (Q, Q2, Q3, W, W2 ... T, T2, F, G и их подмены) — это способности не от
        // предметов, стоящие в сетке команд на местах Q W E R (ряд 2, столбцы 0..3) и F G T (ряд 1, столбцы 1..3);
        // спрятанные вторые кнопки (SetPlayerAbilityAvailable) тоже лежат на юните и тоже перебираются.
        static method AltairE_ReduceHeroCooldowns takes unit whichUnit, real amount, integer skipId returns nothing
            local integer index = 0
            local ability spell = BlzGetUnitAbilityByIndex(whichUnit, 0)
            local integer id
            local integer bx
            local integer by
            loop
                exitwhen spell == null
                set id = BlzGetAbilityId(spell)
                if id != skipId and BlzGetUnitAbilityCooldownRemaining(whichUnit, id) > 0.0 and not BlzGetAbilityBooleanField(spell, ABILITY_BF_ITEM_ABILITY) then
                    set bx = BlzGetAbilityIntegerField(spell, ABILITY_IF_BUTTON_POSITION_NORMAL_X)
                    set by = BlzGetAbilityIntegerField(spell, ABILITY_IF_BUTTON_POSITION_NORMAL_Y)
                    if (by == 2 and bx >= 0 and bx <= 3) or (by == 1 and bx >= 1 and bx <= 3) then
                        call ReduceCooldown(whichUnit, id, amount)
                    endif
                endif
                set index = index + 1
                set spell = BlzGetUnitAbilityByIndex(whichUnit, index)
            endloop
            set spell = null
        endmethod

        // Callback EnumDestructablesInRect: сломанный декор в круге (служебные B016/B017/B018 не трогаем).
        static method AltairE_CollectDeadDecor takes nothing returns nothing
            local destructable decor = GetEnumDestructable()
            local integer id = GetDestructableTypeId(decor)
            local real dx = GetDestructableX(decor) - AltairEnumX
            local real dy = GetDestructableY(decor) - AltairEnumY
            if AltairEDeadCount < 256 and GetDestructableLife(decor) <= 0.405 and id != 0 and id != AltairR_TrainDecorID and id != 'B016' and id != 'B018' and dx*dx + dy*dy <= AltairEnumRadius*AltairEnumRadius then
                set AltairEDead[AltairEDeadCount] = decor
                set AltairEDeadCount = AltairEDeadCount + 1
            endif
            set decor = null
        endmethod

        // Воскрешение декора в круге AltairEnumX/Y/Radius + всего, что забрал R (кольцо AltairRTaken).
        static method AltairE_RestoreDecor takes nothing returns nothing
            local integer index = 0
            local integer moved
            local integer k
            local destructable decor
            local real x
            local real y
            local real dx
            local real dy
            local integer id
            local unit u
            local real parkX = GetRectMinX(bj_mapInitialPlayableArea) + 64.0 // угол карты, куда на миг уносим юнитов
            local real parkY = GetRectMinY(bj_mapInitialPlayableArea) + 64.0
            // 1) Собрать сломанный декор в круге.
            set AltairEDeadCount = 0
            call SetRect(AltairEnumRect, AltairEnumX - AltairEnumRadius, AltairEnumY - AltairEnumRadius, AltairEnumX + AltairEnumRadius, AltairEnumY + AltairEnumRadius)
            call EnumDestructablesInRect(AltairEnumRect, null, function thistype.AltairE_CollectDeadDecor)
            // 2) Забранное R тоже возвращается (даже если перебор области его не нашёл).
            loop
                exitwhen index >= 128
                set decor = AltairRTaken[index]
                if decor != null and AltairEDeadCount < 256 and GetDestructableLife(decor) <= 0.405 then
                    set id = GetDestructableTypeId(decor)
                    set dx = GetDestructableX(decor) - AltairEnumX
                    set dy = GetDestructableY(decor) - AltairEnumY
                    if id != 0 and dx*dx + dy*dy <= AltairEnumRadius*AltairEnumRadius then
                        set AltairEDead[AltairEDeadCount] = decor
                        set AltairEDeadCount = AltairEDeadCount + 1
                    endif
                endif
                set index = index + 1
            endloop
            // 3) Воскресить каждый (дубликаты из шага 2 к этому моменту уже живы — пропускаются).
            set index = 0
            loop
                exitwhen index >= AltairEDeadCount
                set decor = AltairEDead[index]
                set AltairEDead[index] = null
                if GetDestructableLife(decor) <= 0.405 then
                    set x = GetDestructableX(decor)
                    set y = GetDestructableY(decor)
                    call DestructableRestoreLife(decor, GetDestructableMaxLife(decor), true)
                    if GetDestructableLife(decor) <= 0.405 then
                        // Не воскрес — на месте декора стоят юниты: унести их в угол карты, воскресить, вернуть.
                        set moved = 0
                        call GroupEnumUnitsInRange(AltairGroup, x, y, AltairE_BlockerRadius, null) // AltairE_BlockerRadius = 400
                        loop
                            set u = FirstOfGroup(AltairGroup)
                            exitwhen u == null
                            call GroupRemoveUnit(AltairGroup, u)
                            if moved < 64 and GetUnitAbilityLevel(u, 'Aloc') == 0 and not IsUnitType(u, UNIT_TYPE_STRUCTURE) then
                                set AltairEMovedUnit[moved] = u
                                set AltairEMovedX[moved] = GetUnitX(u)
                                set AltairEMovedY[moved] = GetUnitY(u)
                                call SetUnitX(u, parkX)
                                call SetUnitY(u, parkY)
                                set moved = moved + 1
                            endif
                        endloop
                        call DestructableRestoreLife(decor, GetDestructableMaxLife(decor), true)
                        set k = 0
                        loop
                            exitwhen k >= moved
                            set u = AltairEMovedUnit[k]
                            set AltairEMovedUnit[k] = null
                            // Кто оказался внутри воскресшего декора — SetUnitPosition вытолкнет на свободное место.
                            if IsTerrainPathable(AltairEMovedX[k], AltairEMovedY[k], PATHING_TYPE_WALKABILITY) then
                                call SetUnitPosition(u, AltairEMovedX[k], AltairEMovedY[k])
                            else
                                call SetUnitX(u, AltairEMovedX[k])
                                call SetUnitY(u, AltairEMovedY[k])
                            endif
                            set k = k + 1
                        endloop
                    endif
                    // Метка восстановления: круг и часы над декором.
                        call DestroyEffect(EffectSpawn("war3mapImported\\wos_YC_BRS.mdl", x, y, 0.0, 1.0, 1, 0.0)) // AltairR_TakenRingBig = 1.4
                    
                endif
                set index = index + 1
            endloop
            set decor = null
            set u = null
        endmethod

        static method AltairE_Loop takes nothing returns nothing
            local thistype this
            local integer i = 0
            local real x
            local real y
            local unit u
            loop
                exitwhen i > MUI_AltairE
                set this = m_AltairE[i]
                if AltairAlive(c) and r < rmax then
                    set r = RoundReal(r + 0.03, 2)
                    set x = GetUnitX(c)
                    set y = GetUnitY(c)
                    // КУПОЛ 0.15: поза каста замирает, над Altair раскрывается купол.
                    if r == AltairE_DomeTime then // AltairE_DomeTime = 0.15
                        call SetUnitTimeScale(c, 0)
                        call DestroyEffect(EffectSpawn("war3mapImported\\wos_Moon_texiao_anqizhao_01.mdl", x, y, 0.0, 2, AltairE_SphereScale*5.8, AltairE_SphereHeight-100)) // AltairE_SphereScale = 1.4375, AltairE_SphereHeight = 125
                        set e = EffectSpawn("war3mapImported\\wos_Moon_texiao_SpaceLaceration_01 a.mdl", x, y, 0.0, 2, AltairE_SphereScale, AltairE_SphereHeight) // AltairE_SphereScale = 1.4375, AltairE_SphereHeight = 125
                        call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_AFBpulverize.mdl", c, "hand left"))
                    endif
                    // ИМПУЛЬС 0.27 (один раз): обзор, воскрешение декора, -КД героям, урон врагам.
                    if r == AltairE_StartTime then // AltairE_StartTime = 0.27
                        call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_AFBpulverize.mdl", c, "hand left"))
                        call BlzPlaySpecialEffect(e, ANIM_TYPE_STAND)
                        call VisionTimed(GetOwningPlayer(c), x, y, AltairE_Aoe*1.4, 2.0) // AltairE_Aoe = 747.5
                        // Восстановление декора — отдельным потоком (см. шапку).
                        set AltairEnumX = x
                        set AltairEnumY = y
                        set AltairEnumRadius = AltairE_Aoe // 747.5
                        call thistype.AltairE_RestoreDecor.execute()
                        // Сошедший поезд RoundEnd в круге снова едет к концу своего тоннеля (AltairTrain).
                        call AltairTrain.AltairTrain_RestoreNear(x, y, AltairE_Aoe) // AltairE_Aoe = 747.5
                        // 09.12: с 35 уровня у конца рельсов E вызывает поезд из ближайшей точки спавна.
                        call AltairTrain.AltairTrain_CallAtRailEnd(c, x, y)
                        // 15.11: без NoDecor_Cond — он отсекает Avul, а -КД нужен и неуязвимым героям (союзникам, самой Altair).
                        call GroupEnumUnitsInRange(AltairGroup, x, y, AltairE_Aoe, null) // AltairE_Aoe = 747.5
                        loop
                            set u = FirstOfGroup(AltairGroup)
                            exitwhen u == null
                            call GroupRemoveUnit(AltairGroup, u)
                            if AltairAlive(u) and not IsUnitType(u, UNIT_TYPE_STRUCTURE) and (GetUnitAbilityLevel(u, 'Avul') == 0 or IsUnitType(u, UNIT_TYPE_HERO)) then
                                // Герою (союзник, враг, сама Altair): геройские кнопки -5 с; своя E у Altair не трогается.
                                if IsUnitType(u, UNIT_TYPE_HERO) then
                                    call thistype.AltairE_ReduceHeroCooldowns(u, AltairE_CooldownReduction, AltairE_ID) // AltairE_CooldownReduction = 5
                                endif
                                if u != c then
                                    call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_AFBpulverize.mdl", u, "origin"))
                                    if SpellBool(u) and IsUnitEnemy(u, GetOwningPlayer(c)) then
                                        // Врагу: сняты позитивные эффекты, затем урон (один раз за каст).
                                        call BuffClear(u) // GearSystems: только позитивные баффы (UnitRemoveBuffs снял бы и BHds-дебаффы)
                                        call DamageSource(AltairE_ID)
                                        call dmgmag(c, u, dmg)
                                        call DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\Other\\Stampede\\StampedeMissileDeath.mdl", u, "chest"))
                                    endif
                                endif
                            endif
                        endloop
                    endif
                    // Купол держится на Altair.
                    if e != null then
                        call BlzSetSpecialEffectX(e, x)
                        call BlzSetSpecialEffectY(e, y)
                    endif
                    // ПАУЗА СНЯТА 0.42: Altair снова управляема, купол ещё догорает.
                    if r == AltairE_UnpauseTime and paused then // AltairE_UnpauseTime = 0.42
                        set paused = false
                        call StopSpellUnit2(c) // сам возвращает TimeScale 1
                    endif
                else
                    // КОНЕЦ 0.6 (или Altair умерла раньше): death-анимация купола.
                    if paused then
                        set paused = false
                        call StopSpellUnit2(c)
                    endif
                    if e != null then
                        call BlzSetSpecialEffectTimeScale(e, 1.55)
                        call BlzPlaySpecialEffect(e, ANIM_TYPE_DEATH)
                        call ColorEffDummy3(e, 0.3, 255, 255, 255, 0.25)
                        set e = null
                    endif
                    set c = null
                    set m_AltairE[i] = m_AltairE[MUI_AltairE]
                    set MUI_AltairE = MUI_AltairE - 1
                    set i = i - 1
                    if MUI_AltairE == -1 then
                        call AltairTick_Off(5)
                    endif
                    call this.destroy()
                endif
                set i = i + 1
            endloop
            set u = null
        endmethod

        static method AltairE_Start takes unit NewC returns nothing
            local thistype this = thistype.create()
            local integer lvl = IMaxBJ(1, GetUnitAbilityLevel(NewC, AltairE_ID))
            set MUI_AltairE = MUI_AltairE + 1
            set m_AltairE[MUI_AltairE] = this
            set c = NewC
            set r = 0.0
            set rmax = AltairE_EndTime // 0.6
            set e = null
            set paused = true
            set dmg = GetHeroInt(c, true)*(AltairE_DamageIntBase + AltairE_DamageIntStep*(lvl - 1)) + HeroE_StaticDamage // Int x (1.5 + 0.4/ур.) + 100 (08.12b)
            call StartSpellUnit2(c)
            call SetAnimIndex(c, 0.03, 11)
            call SetUnitTimeScale(c, AltairE_AnimSpeed) // AltairE_AnimSpeed = 1.6
            call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_AFBpulverize.mdl", c, "hand left"))
            if AltairE_VoiceReady(c) then // AltairE_VoiceCooldown = 5
                call AltairVoice.AltairVoice_Start("war3mapImported\\Hero_Altair_E1", 0.92, 2.34) // «Holopsicon, Thirteenth Movement: Outline Origin» (E1a 0.92 с, E1b 1.42 с)
            endif
            if MUI_AltairE == 0 then
                call AltairTick_On(5)
            endif
        endmethod
    endstruct

    // ==================== R: Factor Mimic ====================
    // СТАДИИ R (каждая — отдельный метод, читать сверху вниз):
    //   R1 ПОГЛОЩЕНИЕ     1-й каст. AltairR.AltairR_Start -> AltairR.Stage1_AbsorbDecor
    //                     Декор в круге AltairR_Aoe ломается (ближний первым) и запоминается как копии.
    //                     Лимит по уровню R: AltairR_MaxCopies 3/4/5/6/7, классы до AltairR_MaxClass 1/2/3/3/4.
    //                     Поезд можно поглотить с AltairR_TrainHeroLevel (35) уровня героя.
    //   R2 ОЖИДАНИЕ       AltairR.AltairR_Loop: копии ждут 2-й каст AltairR_Window (30 с).
    //   R3 ЗАЛП           2-й каст. AltairR.Stage3_FireVolley раскладывает копии по порталу
    //                     (пара «бочка + автомат» — рядом и подряд, ради перегруза) -> AltairRVolley:
    //                       r == AltairR_GateAt   Stage3_OpenPortalCircle — круг портала за спиной;
    //                       r >= AltairR_FormAt   Stage3_ReleaseCopies — все копии появляются вместе;
    //                       конец залпа            последняя копия выпущена — пауза героя снимается.
    //   R4 В ПОРТАЛЕ      AltairRCopy.Stage4_EmergeInPortal: копия выдвигается из портала и проявляется.
    //   R5 ВЫЛЕТ          Все копии вылетают на одном тике; одна из них закрывает круг портала.
    //   R6 ПОЛЁТ          AltairRCopy.Stage6_Fly + Stage6_HitEnemiesOnPath: разгон, вращение, рост;
    //                     каждого врага на пути — урон касанием раз за залп + толчок; тяжёлые тащат.
    //   R7 ВЗРЫВ          AltairRCopy.Stage7_Explode (конец пути или край арены): урон класса копии вокруг, стан,
    //                     родной эффект ломания; бочка — огонь, автомат — молния (вместе = перегруз);
    //                     поезд ещё бьёт чистым уроном поезда RoundEnd в AltairR_TrainBlastAoe.

    // R1: callback EnumDestructablesInRect — разрешённые уровнем кандидаты в круге (максимум 64).
    private function AltairR_CollectDecorInMarker takes nothing returns nothing
        local destructable decor = GetEnumDestructable()
        local real dx = GetDestructableX(decor) - AltairEnumX
        local real dy = GetDestructableY(decor) - AltairEnumY
        local integer id = GetDestructableTypeId(decor)
        local integer index
        if AltairRCandidateCount < 64 and GetDestructableLife(decor) > 0.405 and dx*dx + dy*dy <= AltairEnumRadius*AltairEnumRadius then
            set index = AltairDecorIndex(id)
            if (index >= 0 and AltairDecorClass[index] <= AltairEnumMaxClass) or (id == AltairR_TrainDecorID and AltairEnumTrain) then
                set AltairRCandidate[AltairRCandidateCount] = decor
                set AltairRCandidateDistance[AltairRCandidateCount] = dx*dx + dy*dy
                set AltairRCandidateCount = AltairRCandidateCount + 1
            endif
        endif
        set decor = null
    endfunction

    // R7: родной эффект ломания декора (как decordestroy, без урона/огня). Поезд — как взрыв поезда в RoundEnd.
    private function AltairR_NativeBreak takes integer id, real x, real y returns nothing
        local integer k = 0
        local integer count
        local real height
        local real top
        if id == AltairR_TrainDecorID then
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_t8_by_wood_effect_order_dange_daoguang_baozha_2_2_clear.mdl", x, y, GetRandomReal(0, 359), 1, 1.33, 1))
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_BY_Wood_Effect_OnePiece_AiSi_DaYanJieYanDi_2.mdl", x, y, GetRandomReal(0, 359), 1, 2.85, 1))
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_by_wood_effect_yuzhiboyou_unusual_fenshendabaopo_2.mdl", x, y, GetRandomReal(0, 359), 1, 2, 1))
            return
        endif
        if id == 'B01A' or id == 'B019' then // кристаллы Inori
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_FantasyBattle (1644).mdx", x, y, 1, 1, 2, 30))
        endif
        if id == 'B00O' then // взрывная бочка
            call DestroyEffect(EffectSpawn("war3mapimported\\wos_GZ_jntxn (11)_R1-200.mdl", x, y, 1, 1, 0.65, 1))
        endif
        if id == 'B00P' then // обычная бочка
            call DestroyEffect(EffectSpawn("Abilities\\Spells\\Orc\\WarStomp\\WarStompCaster.mdl", x, y, 1, 1, 1, 1))
        endif
        if id == 'B007' or id == 'B009' then // листва
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_Razor_leaf-A392F3.mdl", x, y, 1, 1, 2, 95))
        endif
        if id == 'B001' or id == 'B002' or id == 'B00G' or id == 'B00H' or id == 'B00P' or id == 'B000' or id == 'B007' or id == 'B009' or id == 'B00F' or id == 'B00U' or id == 'B00V' or id == 'B00W' or id == 'B00X' then // пыль
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_dustbrown.mdl", x, y, GetRandomReal(0, 359), 1, 1, 1))
        endif
        if id == 'B013' then // мешки золота
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_item_goldcredit.mdl", x, y, GetRandomReal(0, 359), 1, 1, 1))
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_item_goldcredit.mdl", x, y, GetRandomReal(0, 359), 1, 1, 1))
        endif
        if id == 'B01B' or id == 'B00N' then
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_item_goldcredit.mdl", x + 180 * Cos(120 * bj_DEGTORAD), y + 180 * Sin(120 * bj_DEGTORAD), 120 + GetRandomReal(0, 359), 1, 6, 25))
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_item_goldcredit.mdl", x + 180 * Cos(240 * bj_DEGTORAD), y + 180 * Sin(240 * bj_DEGTORAD), 240 + GetRandomReal(0, 359), 1, 6, 25))
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_item_goldcredit.mdl", x + 180 * Cos(360 * bj_DEGTORAD), y + 180 * Sin(360 * bj_DEGTORAD), 360 + GetRandomReal(0, 359), 1, 6, 25))
        endif
        if id == 'B00A' then // понеглиф
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_darkdustgroundeffect.mdl", x, y, GetRandomReal(0, 359), 1, 1, 151))
        endif
        if id == 'B00Q' or id == 'B00R' then // песчаные башни
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_dizhen-qiquan.mdl", x, y, GetRandomReal(0, 359), 1, 1, 125))
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_dizhen-qiquan.mdl", x, y, GetRandomReal(0, 359), 1, 1, 415))
            if id == 'B00Q' then
                call DestroyEffect(EffectSpawn("war3mapImported\\wos_dizhen-qiquan.mdl", x, y, GetRandomReal(0, 359), 1, 1, 595))
            endif
        endif
        if id == 'B003' or id == 'B004' or id == 'B00Y' or id == 'B00S' then // металл
            if id == 'B00Y' or id == 'B00S' then
                call DestroyEffect(EffectSpawn("war3mapImported\\wos_hit-juhuang1.mdl", x, y, GetRandomReal(0, 359), 1, 1.25, 45))
            endif
            if id == 'B00S' then
                call DestroyEffect(EffectSpawn("war3mapImported\\wos_OPm (431232).mdl", x, y, 1, 1, 0.7, 1))
                call DestroyEffect(EffectSpawn("war3mapImported\\wos_SasukeYh-41.mdl", x, y, 1, 1, 1.5, 55))
            endif
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_solaire_lightning_impact.mdl", x, y, GetRandomReal(0, 359), 0.4, 2.15, 51))
        endif
        if id == 'B014' then // машина
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_OPm (431232).mdl", x, y, 1, 1, 0.7, 1))
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_SasukeYh-41.mdl", x, y, 1, 1, 1.5, 55))
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_by_wood_effect_yuzhiboyou_unusual_fenshendabaopo_2.mdl", x, y, GetRandomReal(0, 359), 1, 2, 1))
        endif
        if id == 'B00T' then // гидрант
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_obr08 (171).mdl", x, y, GetRandomReal(0, 359), 0.75, 1.25, 1))
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_LD2209 (129).mdl", x, y, GetRandomReal(0, 359), 0.4, 0.8, 1))
        endif
        if id == 'B00J' or id == 'B00K' or id == 'B00L' or id == 'B00N' or id == 'B00M' or id == 'B01B' then // большие здания
            set count = 3
            set top = 800
            if id == 'B00K' then
                set count = 4
                set top = 1100
            endif
            if id == 'B00M' then
                set count = 5
                set top = 1600
            endif
            loop
                exitwhen k == count
                set height = GetRandomReal(150, top)
                call DestroyEffect(EffectSpawn("war3mapImported\\wos_hit wave white.mdl", x, y, GetRandomReal(0, 359), 0.65, 2, height))
                call DestroyEffect(EffectSpawn("war3mapImported\\wos_Effect Pieces.mdl", x, y, GetRandomReal(0, 359), 1, 3.25, height - 110))
                call DestroyEffect(EffectSpawn("war3mapImported\\wos_Effect Pieces.mdl", x, y, GetRandomReal(0, 359), 1, 3.25, height - 110))
                set k = k + 1
            endloop
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_shachen1.mdl", x, y, GetRandomReal(0, 359), 1, 1, 1))
        endif
    endfunction

    // ---------- R4-R7: одна КОПИЯ — в портале, вылет, полёт, взрыв ----------
    private struct AltairRCopy
        private static integer array m_AltairRCopy
        private static integer MUI_AltairRCopy = -1
        private static hashtable carryOwners = InitHashtable()
        private group pathTargets
        private group carried
        unit c
        effect e // модель копии
        effect seal // у последней копии залпа: круг портала, закрывается, когда она вылетает
        integer kind // индекс таблицы декора, или AltairR_KindMetro = -1 / AltairR_KindThomas = -2
        integer decorId
        integer decorClass // 1..5
        real baseScale // средний размер объекта
        real r // возраст копии
        boolean launched
        real fromX // где появилась (в портале)
        real fromY
        real holdX // куда выдвинулась перед вылетом
        real holdY
        real x // текущая позиция
        real y
        real z
        real prevX // позиция на прошлом тике (начало отрезка проверки пути)
        real prevY
        real startZ // высота в портале
        real endZ // высота земли в конце пути (копия плавно снижается к ней)
        real dirX
        real dirY
        real a // направление полёта
        real yaw // поворот модели (Metro смотрит задом)
        real spin // наклон / кувырок
        real spinSpeed
        real twist // деревья: вокруг ствола
        real twistSpeed
        real roll // здания: вокруг длинной оси
        real rollSpeed
        real stepPerTick // полная скорость за тик
        real d // пройдено
        real dmax // дальность (поезд x2)
        real dmg // урон взрыва
        real contactDmg // урон касанием (один раз на врага за залп)
        real decorDamage // урон по декору на пути и при взрыве
        integer volleyId // номер залпа (для «один раз на врага»)
        integer decorTick // декор на пути ломаем раз в 3 тика (шаг ~234 < ширины 475)

        // ---------- R4 В ПОРТАЛЕ: выдвигается вперёд на AltairR_EmergeForward и проявляется (ease-out) ----------
        method Stage4_EmergeInPortal takes nothing returns nothing
            local real progress = RMinBJ(1.0, r/AltairR_EmergeTime) // AltairR_EmergeTime = 0.09
            call BlzSetSpecialEffectAlpha(e, R2I(255.0*progress))
            set progress = 1.0 - (1.0 - progress)*(1.0 - progress) // быстро выходит и мягко тормозит
            set x = fromX + (holdX - fromX)*progress
            set y = fromY + (holdY - fromY)*progress
            call BlzSetSpecialEffectPosition(e, x, y, startZ)
        endmethod

        // ---------- R5 ВЫЛЕТ: вспышка на месте копии; последняя копия залпа закрывает круг портала ----------
        method Stage5_Launch takes nothing returns nothing
            set launched = true
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_blackblink.mdx", x, y, 0.0, 1.5, 0.7, startZ - AltairGroundZ(x, y)))
            if seal != null then
                call BlzSetSpecialEffectTimeScale(seal, AltairR_GateSpeed) // AltairR_GateSpeed = 3
                call DestroyEffect(seal)
                set seal = null
            endif
        endmethod

        private method CarryTargets takes real step returns nothing
            local integer i = BlzGroupGetSize(carried) - 1
            local unit u
            local real dx
            local real dy
            local real ahead
            local real forward
            local real side
            local real sideStep
            local player owner = GetOwningPlayer(c)
            loop
                exitwhen i < 0
                set u = BlzGroupUnitAt(carried, i)
                if SpellBool(u) and IsUnitEnemy(u, owner) and not GearCCProtected(u) then
                    set dx = GetUnitX(u) - x
                    set dy = GetUnitY(u) - y
                    set ahead = dx*dirX + dy*dirY
                    // Держим цель рядом с копией и доводим до точки взрыва.
                    set forward = RMinBJ(step + RMinBJ(step*AltairR_CarryCatchUp, RMaxBJ(0.0, -AltairR_CarryBehind - ahead)), RMaxBJ(0.0, dmax - d - ahead))
                    set side = dy*dirX - dx*dirY
                    set sideStep = RMaxBJ(-AltairR_CarrySideStep, RMinBJ(AltairR_CarrySideStep, side))
                    set dx = forward*dirX + sideStep*dirY
                    set dy = forward*dirY - sideStep*dirX
                    call MoveUnit(u, SquareRoot(dx*dx + dy*dy), Atan2(dy, dx))
                else
                    call RemoveSavedInteger(carryOwners, 0, GetHandleId(u))
                    call GroupRemoveUnit(carried, u)
                endif
                set i = i - 1
            endloop
            set u = null
            set owner = null
        endmethod

        // 22.11: юнит уже тащит другая копия, только если он и правда в её группе carried.
        // Запись carryOwners по GetHandleId остаётся, если юнит удалили во время переноса (иллюзия, клон):
        // ID переиспользуется, и без проверки новый юнит считался бы «занятым» (кандидат на десинк).
        private static method CarriedByOther takes unit u, integer uid returns boolean
            local thistype owner = LoadInteger(carryOwners, 0, uid)
            if owner != 0 and owner.carried != null and IsUnitInGroup(u, owner.carried) then
                return true
            endif
            call RemoveSavedInteger(carryOwners, 0, uid) // устаревшая запись
            return false
        endmethod

        // ---------- R6 ПУТЬ: проверка отрезка на каждом тике ----------
        private method Stage6_HitEnemiesOnPath takes real step returns nothing
            local real width = RMaxBJ(AltairR_MinPathWidth, AltairR_ClassWidth[decorClass])
            local real dx
            local real dy
            local real along
            local real nearest
            local boolean firstHit
            local unit u
            local integer uid
            local player owner = GetOwningPlayer(c)
            if decorId == 'B00I' then
                set width = RMaxBJ(width, AltairR_ArenaWidth)
            endif
            call GroupEnumUnitsInRange(pathTargets, (prevX + x)*0.5, (prevY + y)*0.5, width + step*0.5, NoDecor_Cond)
            loop
                set u = FirstOfGroup(pathTargets)
                exitwhen u == null
                call GroupRemoveUnit(pathTargets, u)
                if SpellBool(u) and IsUnitEnemy(u, owner) then
                    set dx = GetUnitX(u) - prevX
                    set dy = GetUnitY(u) - prevY
                    set along = dx*dirX + dy*dirY
                    set nearest = RMaxBJ(0.0, RMinBJ(step, along))
                    set dx = dx - nearest*dirX
                    set dy = dy - nearest*dirY
                    if dx*dx + dy*dy <= width*width then
                        set uid = GetHandleId(u)
                        set firstHit = LoadInteger(AltairTable, uid, 8) != volleyId
                        if firstHit then
                            call SaveInteger(AltairTable, uid, 8, volleyId)
                            call DamageSource(AltairR_ID)
                            call dmgphys(c, u, contactDmg) // физ.
                            call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_Opdef (571)2.mdl", u, "chest"))
                        endif
                        if not CarriedByOther(u, uid) and SpellBool(u) and not GearCCProtected(u) then
                            // Любая копия (все классы) тащит задетого врага за собой до точки взрыва.
                            call SaveInteger(carryOwners, 0, uid, this)
                            call GroupAddUnit(carried, u)
                        endif
                    endif
                endif
            endloop
            if carried != null then
                call CarryTargets(step)
            endif
            set decorTick = decorTick + 1
            if decorTick >= 3 then
                set decorTick = 0
                call DecorRemove(c, x, y, width, decorDamage)
            endif
            set owner = null
        endmethod

        private method ClearFlightTargets takes nothing returns nothing
            local unit u
            if carried != null then
                loop
                    set u = FirstOfGroup(carried)
                    exitwhen u == null
                    call RemoveSavedInteger(carryOwners, 0, GetHandleId(u))
                    call GroupRemoveUnit(carried, u)
                endloop
                call DestroyGroup(carried)
                set carried = null
            endif
            call DestroyGroup(pathTargets)
            set pathTargets = null
        endmethod

        // ---------- R6 ПОЛЁТ: движение + рост, снижение к земле, вращение ----------
        // true = долетела до конца пути или следующая точка за краем арены (тогда взрыв на месте).
        method Stage6_Fly takes real growTo returns boolean
            local real step = RMinBJ(dmax - d, stepPerTick*RMinBJ(1.0, (r - AltairR_LaunchAt + 0.03)/AltairR_AccelTime))
            local real progress
            if not PathableCheck(x + step*dirX, y + step*dirY) then
                return true // край арены
            endif
            set d = d + step
            set prevX = x
            set prevY = y
            set x = x + step*dirX
            set y = y + step*dirY
            // Рост при вылете: AltairR_LaunchScale -> growTo за AltairR_GrowTime.
            if r - AltairR_LaunchAt < AltairR_GrowTime + 0.03 then // AltairR_GrowTime = 0.3
                set progress = RMinBJ(1.0, (r - AltairR_LaunchAt + 0.03)/AltairR_GrowTime)
                call BlzSetSpecialEffectScale(e, baseScale*(AltairR_LaunchScale + (growTo - AltairR_LaunchScale)*progress)) // AltairR_LaunchScale = 0.7
            endif
            // Высота: от портала к земле в конце пути.
            set progress = RMinBJ(1.0, d/dmax)
            set z = startZ + (endZ - startZ)*progress
            call BlzSetSpecialEffectPosition(e, x, y, z)
            set spin = spin + spinSpeed*0.03
            set twist = twist + twistSpeed*0.03
            set roll = roll + rollSpeed*0.03
            call BlzSetSpecialEffectOrientation(e, yaw + twist, spin, roll)
            call Stage6_HitEnemiesOnPath(step)
            return progress >= 1.0
        endmethod

        // ---------- R7 ВЗРЫВ в конце пути ----------
        // Урон копии (база класса + Int) всем врагам в радиусе её класса, стан, родной эффект ломания.
        // Бочка B00O накладывает огонь (элемент 1), автомат B00S — молнию (элемент 3): если оба задели
        // одного врага, система элементов (AAADest, ErzaPassive) делает перегруз.
        // Поезд: ещё чистый урон поезда RoundEnd (475 + 125 за раунд после первого) в AltairR_TrainBlastAoe.
        // Вызывается .execute — свой поток (лимит операций).
        method Stage7_Explode takes nothing returns nothing
            local real aoe = RMaxBJ(AltairR_MinHitArea, AltairR_ClassAoe[decorClass]) // AltairR_MinHitArea = 450, AltairR_ClassAoe[1..5] = 200/260/320/400/500
            local real hitDamage = dmg
            local real trainDamage = TRAIN_EXPLOSION_BASE_DAMAGE + IMaxBJ(0, GetEnvironmentRoundNumber() - 1)*TRAIN_DAMAGE_PER_ROUND // 475 + 125 x (раунд - 1), как RoundEnd
            local unit u
            if decorId == 'B00I' then // арена: огромный взрыв
                set aoe = RMaxBJ(aoe, AltairR_ArenaAoe) // AltairR_ArenaAoe = 900
            endif
            if decorId == AltairR_FireBarrelID then // взрывная бочка бьёт сильнее и шире
                set aoe = aoe + 80.0
                set hitDamage = hitDamage*1.5
            endif
            // Визуал: родной эффект ломания + грязь + кольцо YC_BRS (размер по классу) + пыль.
            call AltairR_NativeBreak(decorId, x, y)
            if decorClass >= 3 then
                call DestroyEffect(EffectSpawn("war3mapImported\\wos_newdirtexnofire.mdl", x, y, GetRandomReal(0.0, 359.0), 1.0, AltairR_DirtBig, 1.0)) // AltairR_DirtBig = 1.5
                call DestroyEffect(EffectSpawn("war3mapImported\\wos_YC_BRS.mdl", x, y, 0.0, 1.0, AltairR_TakenRingBig, 0.0)) // AltairR_TakenRingBig = 1.4
            else
                call DestroyEffect(EffectSpawn("war3mapImported\\wos_newdirtexnofire.mdl", x, y, GetRandomReal(0.0, 359.0), 1.0, AltairR_DirtSmall, 1.0)) // AltairR_DirtSmall = 0.3
                call DestroyEffect(EffectSpawn("war3mapImported\\wos_YC_BRS.mdl", x, y, 0.0, 1.0, AltairR_TakenRingSmall, 0.0)) // AltairR_TakenRingSmall = 0.42
            endif
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_dustbrown.mdl", x, y, GetRandomReal(0.0, 359.0), 1.0, 0.6 + 0.2*decorClass, 1.0))
            // Урон взрыва, стан и элементы.
            call GroupEnumUnitsInRange(AltairGroup, x, y, aoe, NoDecor_Cond)
            loop
                set u = FirstOfGroup(AltairGroup)
                exitwhen u == null
                call GroupRemoveUnit(AltairGroup, u)
                if SpellBool(u) and IsUnitEnemy(u, GetOwningPlayer(c)) then
                    // 15.11: поезд (класс 5) физикой не бьёт — только чистый урон поезда + магия перегрузки ниже.
                    if decorClass != 5 then
                        call DamageSource(AltairR_ID)
                        call dmgphys(c, u, hitDamage) // физ.: бочка, гидрант, автомат, машина и любой декор
                    endif
                    call StunUnit(c, u, AltairR_ClassStun[decorClass]) // AltairR_ClassStun[1..5] = 0.3/0.4/0.5/0.7/1.0
                    call DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\Other\\Stampede\\StampedeMissileDeath.mdl", u, "chest"))
                    if decorId == AltairR_FireBarrelID then
                        call DamageSource(AltairR_ID)
                        call ErzaPassive(c, u, 1) // огонь
                    elseif decorId == AltairR_VendingID then
                        call DamageSource(AltairR_ID)
                        call ErzaPassive(c, u, 3) // молния
                    endif
                endif
            endloop
            // Поезд: дополнительный чистый урон, как если бы взорвали сам поезд.
            if decorClass == 5 then
                call GroupEnumUnitsInRange(AltairGroup, x, y, AltairR_TrainBlastAoe, NoDecor_Cond) // AltairR_TrainBlastAoe = 650
                loop
                    set u = FirstOfGroup(AltairGroup)
                    exitwhen u == null
                    call GroupRemoveUnit(AltairGroup, u)
                    if SpellBool(u) and IsUnitEnemy(u, GetOwningPlayer(c)) then
                        call DamageSource(AltairR_ID)
                        call puredmg(c, u, trainDamage) // чистый (золотая цифра)
                        call TrainOverload(c, u) // любой поезд при взрыве вешает перегрузку
                    endif
                endloop
            endif
            call DecorRemove(c, x, y, aoe, decorDamage)
            call VisionTimed(GetOwningPlayer(c), x, y, aoe*1.6, 2.0)
            set u = null
        endmethod

        static method AltairRCopy_Loop takes nothing returns nothing
            local thistype this
            local integer i = 0
            local real growTo
            local boolean finished
            loop
                exitwhen i > MUI_AltairRCopy
                set this = m_AltairRCopy[i]
                set r = RoundReal(r + 0.03, 2)
                set finished = false
                if not launched then
                    call Stage4_EmergeInPortal()
                    if r + 0.03 >= AltairR_LaunchAt then
                        call Stage5_Launch() // со следующего тика копия летит
                    endif
                else
                    set growTo = AltairR_FlightScale // 1.1
                    if decorClass >= 3 then
                        set growTo = AltairR_HeavyFlightScale // 0.95: здания и поезд почти в натуральную величину
                    endif
                    if Stage6_Fly(growTo) then
                        call this.Stage7_Explode.execute()
                        call ColorEffDummy3(e, 0, 255, 255, 255, 0.51) // модель проигрывает свою смерть и гаснет
                        set finished = true
                    endif
                endif
                if finished then
                    // КОНЕЦ копии.
                    call ClearFlightTargets()
                    if seal != null then
                        call DestroyEffect(seal)
                        set seal = null
                    endif
                    set e = null
                    set c = null
                    set m_AltairRCopy[i] = m_AltairRCopy[MUI_AltairRCopy]
                    set MUI_AltairRCopy = MUI_AltairRCopy - 1
                    set i = i - 1
                    if MUI_AltairRCopy == -1 then
                        call AltairTick_Off(7)
                    endif
                    call this.destroy()
                endif
                set i = i + 1
            endloop
        endmethod

        // Копия появляется невидимой за спиной Altair (в портале) и потом летит прямо по направлению каста.
        // NewSide — полоса поперёк портала, NewHeight — высота над землёй, NewRange — дальность (< 0 = случайная);
        // всё это раскладывает Stage3_FireVolley.
        static method AltairRCopy_Start takes unit NewC, integer NewKind, real NewAngle, real NewSide, real NewHeight, real NewRange, integer NewVolleyId, effect NewSeal returns nothing
            local thistype this = thistype.create()
            local real back = AltairR_SpawnBack + GetRandomReal(-AltairR_SpawnBackRandom, AltairR_SpawnBackRandom) // 150 +- 60
            local string model
            set MUI_AltairRCopy = MUI_AltairRCopy + 1
            set m_AltairRCopy[MUI_AltairRCopy] = this
            set c = NewC
            set kind = NewKind
            set seal = NewSeal
            // Что за объект: поезд (Metro / Thomas) или декор из таблицы.
            if kind == AltairR_KindMetro then
                set decorId = AltairR_TrainDecorID // 'B017'
                set decorClass = 5
                set baseScale = 1.0
                set model = "land_wos\\Train Metro.mdl"
            elseif kind == AltairR_KindThomas then
                set decorId = AltairR_TrainDecorID // 'B017'
                set decorClass = 5
                set baseScale = 3.15
                set model = "war3mapImported\\wos_Model Thomas.mdl"
            else
                set decorId = AltairDecorId[kind]
                set decorClass = AltairDecorClass[kind]
                set baseScale = AltairDecorScale[kind]
                set model = AltairDecorModel[kind]
            endif
            // Время и место в портале.
            set r = 0.0
            set launched = false
            set fromX = GetUnitX(c) - back*Cos(NewAngle) + NewSide*Cos(NewAngle + bj_PI/2.0)
            set fromY = GetUnitY(c) - back*Sin(NewAngle) + NewSide*Sin(NewAngle + bj_PI/2.0)
            set holdX = fromX + AltairR_EmergeForward*Cos(NewAngle) // AltairR_EmergeForward = 50
            set holdY = fromY + AltairR_EmergeForward*Sin(NewAngle)
            set pathTargets = CreateGroup()
            set carried = CreateGroup() // все классы тащат врагов
            set x = fromX
            set y = fromY
            set prevX = fromX
            set prevY = fromY
            set startZ = AltairGroundZ(fromX, fromY) + NewHeight
            if decorClass >= 3 then
                set startZ = startZ + GetRandomReal(AltairR_HeavyLiftMin, AltairR_HeavyLiftMax) // 150..200: здания и поезд выше
            endif
            set z = startZ
            // Полёт.
            set a = NewAngle + GetRandomReal(-AltairR_AngleRandom, AltairR_AngleRandom)*bj_DEGTORAD // AltairR_AngleRandom = 0
            set dirX = Cos(a)
            set dirY = Sin(a)
            if NewRange > 0.0 then
                set dmax = NewRange
            else
                set dmax = RMaxBJ(1.0, AltairR_FlightRange + GetRandomReal(-AltairR_FlightRangeRandom, AltairR_FlightRangeRandom)) // 1750 +- 150
            endif
            if decorClass == 5 then
                set dmax = dmax*AltairR_TrainRangeMult // поезд летит x1.6
            endif
            set stepPerTick = (AltairR_ThrowSpeed + GetRandomReal(-AltairR_ThrowSpeedRandom, AltairR_ThrowSpeedRandom))*0.03 // 2600 +- 200
            set d = 0.0
            set endZ = AltairGroundZ(holdX + dmax*dirX, holdY + dmax*dirY)
            // Урон.
            set dmg = AltairR_ClassDamage[decorClass] + AltairR_DamageInt*GetHeroInt(c, true) // AltairR_ClassDamage[1..5] = 100/200/200/400/600, AltairR_DamageInt = 0.1
            set volleyId = NewVolleyId
            set decorTick = 2 // первый тик полёта сразу ломает декор
            set contactDmg = GetHeroInt(c, true)* GetUnitAbilityLevel(c, AltairR_ID) // AltairR_ContactInt[1..5] = 1/1.5/2/2.5/3
            set decorDamage = AltairR_DecorSmall // 20
            if decorClass >= 3 then
                set decorDamage = AltairR_DecorHeavy // 100
            endif
            // Поворот модели и вращение: деревья вокруг ствола, мелкие кувыркаются, средние медленнее,
            // поезд летит ровно с наклоном носом вниз, здания — лёжа, крутясь вокруг длинной оси.
            set yaw = a
            if kind == AltairR_KindMetro then
                set yaw = yaw + bj_PI // модель Metro смотрит назад
            endif
            set spin = 0.0
            set spinSpeed = 0.0
            set twist = 0.0
            set twistSpeed = 0.0
            set roll = 0.0
            set rollSpeed = 0.0
            if decorId == 'B000' or decorId == 'B007' or decorId == 'B009' or decorId == 'B00F' then
                set spin = AltairR_TreeTilt // 0.35
                set twistSpeed = AltairR_TreeSpin*(GetRandomInt(0, 1)*2 - 1) // 9, в случайную сторону
            elseif decorClass == 1 then
                set spinSpeed = AltairR_SmallSpin // 7
            elseif decorClass == 2 then
                set spinSpeed = AltairR_MediumSpin // 4
            endif
            if decorClass == 5 then
                set spin = AltairR_HeavyTilt // 0.12
                if kind == AltairR_KindMetro then
                    set spin = -AltairR_HeavyTilt
                endif
            elseif decorClass >= 3 then
                set spin = AltairR_HeavyLay // 1.5708
                set rollSpeed = AltairR_HeavySpin*(GetRandomInt(0, 1)*2 - 1) // 2.5
            endif
            // Модель: маленькая и прозрачная, проявится в Stage4.
            set e = EffectSpawn(model, fromX, fromY, yaw*bj_RADTODEG, 1.0, baseScale*AltairR_LaunchScale, 0.0) // AltairR_LaunchScale = 0.7
            call BlzSetSpecialEffectOrientation(e, yaw, spin, 0.0)
            call BlzSetSpecialEffectZ(e, startZ)
            call BlzSetSpecialEffectAlpha(e, 0)
            if MUI_AltairRCopy == 0 then
                call AltairTick_On(7)
            endif
        endmethod
    endstruct

    // ---------- R3: ЗАЛП — держит героя на паузе, открывает круг портала, выпускает весь залп ----------
    private struct AltairRVolley
        private static integer array m_AltairRVolley
        private static integer MUI_AltairRVolley = -1
        unit c
        effect seal // круг портала (YC_BlackHole), закрывает последняя копия
        integer array kind[15] // копии по порядку выпуска
        real array side[15] // полоса поперёк портала для копии N
        real array height[15] // высота копии N
        real array range[15] // дальность копии N (< 0 = случайная)
        integer total
        integer volleyId
        real r // время залпа
        real a // направление залпа
        real gateX // центр портала за спиной
        real gateY

        // R3: круг портала раскрывается своей Birth, ускоренно.
        method Stage3_OpenPortalCircle takes nothing returns nothing
            set seal = EffectSpawn("war3mapImported\\wos_YC_BlackHole.mdx", gateX, gateY, a*bj_RADTODEG, AltairR_GateSpeed, AltairR_SealScale, AltairR_PortalHeight + AltairR_SealZOffset - 265.0) // AltairR_GateSpeed = 3, AltairR_SealScale = 2.94, AltairR_PortalHeight = 400, AltairR_SealZOffset = -200
            call BlzPlaySpecialEffect(seal, ANIM_TYPE_BIRTH)
        endmethod

        // Все экземпляры начинают отсчёт полёта в одном тике.
        private method Stage3_ReleaseCopies takes nothing returns nothing
            local integer slot = 0
            loop
                exitwhen slot >= total - 1
                call AltairRCopy.AltairRCopy_Start(c, kind[slot], a, side[slot], height[slot], range[slot], volleyId, null)
                set slot = slot + 1
            endloop
            call AltairRCopy.AltairRCopy_Start(c, kind[slot], a, side[slot], height[slot], range[slot], volleyId, seal)
            set seal = null
            set total = 0
        endmethod

        static method AltairRVolley_Loop takes nothing returns nothing
            local thistype this
            local integer i = 0
            loop
                exitwhen i > MUI_AltairRVolley
                set this = m_AltairRVolley[i]
                if AltairAlive(c) and total > 0 then
                    set r = RoundReal(r + 0.03, 2)
                    call DebugUnit2(c) // пауза могла слететь (развеивание и т.п.) — накладываем снова
                    if r == AltairR_GateAt then // AltairR_GateAt = 0.03
                        call Stage3_OpenPortalCircle()
                    endif
                    if r >= AltairR_FormAt then
                        call Stage3_ReleaseCopies()
                    endif
                else
                    // КОНЕЦ ЗАЛПА: все копии выпущены (или герой умер) — пауза снимается.
                    if seal != null then
                        call BlzSetSpecialEffectTimeScale(seal, AltairR_GateSpeed) // 3
                        call DestroyEffect(seal)
                        set seal = null
                    endif
                    call GearStopSpellPause(c, false)
                    set c = null
                    set m_AltairRVolley[i] = m_AltairRVolley[MUI_AltairRVolley]
                    set MUI_AltairRVolley = MUI_AltairRVolley - 1
                    set i = i - 1
                    if MUI_AltairRVolley == -1 then
                        call AltairTick_Off(6)
                    endif
                    call this.destroy()
                endif
                set i = i + 1
            endloop
        endmethod

        // Вспышка-линия на месте портала; герой разворачивается к цели и встаёт на паузу.
        // Копии (kind/side/height/range/total) заполняет Stage3_FireVolley сразу после вызова.
        static method AltairRVolley_Start takes unit NewC, real NewAngle returns thistype
            local thistype this = thistype.create()
            set MUI_AltairRVolley = MUI_AltairRVolley + 1
            set m_AltairRVolley[MUI_AltairRVolley] = this
            set c = NewC
            set a = NewAngle
            set total = 0
            set r = 0.0
            set seal = null
            set gateX = GetUnitX(c) - AltairR_PortalBack*Cos(a) // AltairR_PortalBack = 240
            set gateY = GetUnitY(c) - AltairR_PortalBack*Sin(a)
            // У вспышки есть только Death: DestroyEffect сразу проигрывает её один раз.
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_Moon_texiao_shumazhan_01.mdx", gateX, gateY, a*bj_RADTODEG, 1.25, AltairR_SplashScale, AltairR_PortalHeight + AltairR_SplashZOffset)) // AltairR_SplashScale = 1, AltairR_PortalHeight = 400, AltairR_SplashZOffset = 75
            call SetUnitFacing(c, a*bj_RADTODEG)
            call SetAnimIndex(c, 0.03, AltairR_VolleyAnim) // AltairR_VolleyAnim = 11
            call GearPauseSpellStart(c, false)
            if MUI_AltairRVolley == 0 then
                call AltairTick_On(6)
            endif
            return this
        endmethod
    endstruct

    // ---------- R1-R3: ЗАПАС КОПИЙ героя между 1-м и 2-м кастом (AltairTable[hero][2]) ----------
    private struct AltairR
        private static integer array m_AltairR
        private static integer MUI_AltairR = -1
        unit c
        integer stored // сколько копий в запасе
        integer array kind[15] // какие (индекс таблицы декора или поезд < 0)
        real r // сколько ещё ждёт 2-й каст
        real cooldown

        // Повторы одного типа складываются. Деревья и ограды имеют по одному общему слоту.
        method ShowStoredIcons takes real duration returns nothing
            local integer array count
            local integer grp = 0
            local integer slot = 0
            loop
                exitwhen grp >= AltairDecorCount
                set count[grp] = 0
                set grp = grp + 1
            endloop
            if duration > 0.0 then
                loop
                    exitwhen slot >= stored
                    set grp = AltairDecorIconGroup[kind[slot]]
                    set count[grp] = count[grp] + 1
                    set slot = slot + 1
                endloop
            endif
            set slot = 1
            set grp = 0
            loop
                exitwhen grp >= AltairDecorCount
                if count[grp] > 0 then
                    call MyFrameTimedText(c, duration, AltairDecorIcon[grp], slot, "|cffffd36b" + I2S(count[grp]) + "|r")
                    set slot = slot + 1
                endif
                set grp = grp + 1
            endloop
            loop
                exitwhen slot > 8
                call MyFrameTimedText(c, 0.0, AltairDecorIcon[0], slot, "")
                set slot = slot + 1
            endloop
        endmethod

        // ---------- R1 ПОГЛОЩЕНИЕ (1-й каст) ----------
        // Ломает разрешённый уровнем декор в круге — ближний первым — и запоминает копии. false = копировать нечего.
        static method Stage1_AbsorbDecor takes unit NewC, real NewX, real NewY returns boolean
            local thistype this
            local integer lvl = IMinBJ(5, IMaxBJ(1, GetUnitAbilityLevel(NewC, AltairR_ID)))
            local integer maxCopies = IMinBJ(15, AltairR_MaxCopies[lvl]) // по уровню R: 3/4/5/6/7
            local integer best
            local integer slot
            local integer id
            local integer decorClass
            local boolean trainTaken = false
            local destructable decor
            local real decorX
            local real decorY
            local unit train
            local real trainBest
            local real dx
            local real dy
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_Bronya_1.mdl", NewX, NewY, 0.0, 2.5, AltairR_Aoe/620.0, 5.0)) // AltairR_Aoe = 600
            // 1) Собрать кандидатов в круге (callback AltairR_CollectDecorInMarker).
            set AltairEnumX = NewX
            set AltairEnumY = NewY
            set AltairEnumRadius = AltairR_Aoe // 600
            set AltairEnumMaxClass = AltairR_MaxClass[lvl] // по уровню R: 1/2/3/3/4
            set AltairEnumTrain = GetHeroLevel(NewC) >= AltairR_TrainHeroLevel // поезд — с 35 уровня героя
            set AltairRCandidateCount = 0
            call SetRect(AltairEnumRect, NewX - AltairR_Aoe, NewY - AltairR_Aoe, NewX + AltairR_Aoe, NewY + AltairR_Aoe) // AltairR_Aoe = 600
            call EnumDestructablesInRect(AltairEnumRect, null, function AltairR_CollectDecorInMarker)
            if AltairRCandidateCount == 0 then
                return false
            endif
            set this = thistype.create()
            set MUI_AltairR = MUI_AltairR + 1
            set m_AltairR[MUI_AltairR] = this
            set c = NewC
            set stored = 0
            set r = AltairR_Window // 30
            set cooldown = AltairR_Cooldown
            call SetAnimIndex(c, 0.03, AltairR_AbsorbAnim) // AltairR_AbsorbAnim = 6
            // 2) Забирать ближайших, пока есть место. Поезд — не больше одного.
            loop
                exitwhen stored >= maxCopies or AltairRCandidateCount == 0
                set best = 0
                set slot = 1
                loop
                    exitwhen slot >= AltairRCandidateCount
                    if AltairRCandidateDistance[slot] < AltairRCandidateDistance[best] then
                        set best = slot
                    endif
                    set slot = slot + 1
                endloop
                set decor = AltairRCandidate[best]
                set id = GetDestructableTypeId(decor)
                if id != AltairR_TrainDecorID or not trainTaken then
                    set decorX = GetDestructableX(decor)
                    set decorY = GetDestructableY(decor)
                    if id == AltairR_TrainDecorID then
                        // Поезд: скин ближайшего поезда (Metro / Thomas). У поездов Locust — ищем по игроку, не по радиусу.
                        set trainTaken = true
                        set kind[stored] = AltairR_KindMetro
                        set decorClass = 5
                        set trainBest = AltairR_TrainSearch*AltairR_TrainSearch // AltairR_TrainSearch = 900
                        call GroupEnumUnitsOfPlayer(AltairGroup, Player(PLAYER_NEUTRAL_PASSIVE), null)
                        loop
                            set train = FirstOfGroup(AltairGroup)
                            exitwhen train == null
                            call GroupRemoveUnit(AltairGroup, train)
                            if GetUnitTypeId(train) == AltairR_TrainMetroID or GetUnitTypeId(train) == AltairR_TrainThomasID then // 'h00G' / 'h02N'
                                set dx = GetUnitX(train) - decorX
                                set dy = GetUnitY(train) - decorY
                                if dx*dx + dy*dy <= trainBest then
                                    set trainBest = dx*dx + dy*dy
                                    if GetUnitTypeId(train) == AltairR_TrainThomasID then
                                        set kind[stored] = AltairR_KindThomas
                                    else
                                        set kind[stored] = AltairR_KindMetro
                                    endif
                                endif
                            endif
                        endloop
                    else
                        set kind[stored] = AltairDecorIndex(id)
                        set decorClass = AltairDecorClass[kind[stored]]
                    endif
                    // Кольцо на месте забранного декора, оригинал ломается (вернёт сброс раунда или E).
                    if decorClass >= 3 then
                        call DestroyEffect(EffectSpawn("war3mapImported\\wos_YC_BRS.mdl", decorX, decorY, 0.0, 1.0, AltairR_TakenRingBig, 0.0)) // AltairR_TakenRingBig = 1.4
                    else
                        call DestroyEffect(EffectSpawn("war3mapImported\\wos_YC_BRS.mdl", decorX, decorY, 0.0, 1.0, AltairR_TakenRingSmall, 0.0)) // AltairR_TakenRingSmall = 0.42
                    endif
                    call KillDestructable(decor)
                    if id != AltairR_TrainDecorID then
                        set AltairRTaken[AltairRTakenNext] = decor // E сможет вернуть
                        set AltairRTakenNext = ModuloInteger(AltairRTakenNext + 1, 128)
                    endif
                    set stored = stored + 1
                endif
                // Убрать кандидата из списка (последний — на его место).
                set AltairRCandidateCount = AltairRCandidateCount - 1
                set AltairRCandidate[best] = AltairRCandidate[AltairRCandidateCount]
                set AltairRCandidateDistance[best] = AltairRCandidateDistance[AltairRCandidateCount]
                set AltairRCandidate[AltairRCandidateCount] = null
            endloop
            loop
                exitwhen AltairRCandidateCount == 0
                set AltairRCandidateCount = AltairRCandidateCount - 1
                set AltairRCandidate[AltairRCandidateCount] = null
            endloop
            set decor = null
            set train = null
            call SaveInteger(AltairTable, GetHandleId(c), 2, this)
            call this.ShowStoredIcons(AltairR_Window) // AltairR_Window = 30
            call AltairVoice.AltairVoice_Start("war3mapImported\\Hero_Altair_R1", 0.81, 2.42) // «Holopsicon, Twentieth Movement: Factor Mimic» (R1a 0.81 с, R1b 1.61 с)
            if MUI_AltairR == 0 then
                call AltairTick_On(8)
            endif
            return true
        endmethod

        // ---------- R3 ЗАЛП (2-й каст): разложить копии по порталу и передать их в AltairRVolley ----------
        method Stage3_FireVolley takes real NewX, real NewY returns nothing
            local integer slot = 0
            local real a = GAngle2(c, NewX, NewY)
            local AltairRVolley volley = AltairRVolley.AltairRVolley_Start(c, a)
            local real volleyTime = AltairR_FormAt + AltairR_LaunchAt
            // Полосы поперёк: шаг AltairR_LaneStep вокруг линии прицела, но не шире портала.
            local real spread = RMinBJ(AltairR_PortalSideMax - AltairR_PortalSideMin, (stored - 1)*AltairR_LaneStep) // ширина портала 800, шаг 200
            local real laneCenter = RMaxBJ(AltairR_PortalSideMin + spread*0.5, RMinBJ(AltairR_PortalSideMax - spread*0.5, 0.0))
            local real laneWidth = 0.0
            local real bandHeight = (AltairR_PortalMaxHeight - AltairR_PortalMinHeight)/stored // (560 - 240) / N
            local integer other
            local integer fireSlot = -1
            local integer boltSlot = -1
            local integer swapKind
            local real swap
            // 1) ПАРА «ПЕРЕГРУЗ»: красная бочка (огонь) и автомат (молния) — подряд, автомат сразу за бочкой.
            loop
                exitwhen slot >= stored
                if kind[slot] >= 0 then
                    if fireSlot < 0 and AltairDecorId[kind[slot]] == AltairR_FireBarrelID then
                        set fireSlot = slot
                    elseif boltSlot < 0 and AltairDecorId[kind[slot]] == AltairR_VendingID then
                        set boltSlot = slot
                    endif
                endif
                set slot = slot + 1
            endloop
            if fireSlot >= 0 and boltSlot >= 0 then
                if fireSlot == stored - 1 then
                    // Бочка последняя: поменять бочку и автомат местами, чтобы за бочкой было место.
                    set swapKind = kind[fireSlot]
                    set kind[fireSlot] = kind[boltSlot]
                    set kind[boltSlot] = swapKind
                    set other = fireSlot
                    set fireSlot = boltSlot
                    set boltSlot = other
                endif
                if boltSlot != fireSlot + 1 then
                    // Поставить автомат сразу за бочкой (тот, кто там стоял, встаёт на место автомата).
                    set swapKind = kind[fireSlot + 1]
                    set kind[fireSlot + 1] = kind[boltSlot]
                    set kind[boltSlot] = swapKind
                    set boltSlot = fireSlot + 1
                endif
            else
                set fireSlot = -1 // пары нет
            endif
            // 2) Полосы и высоты: N полос по ширине и N по высоте, с небольшим разбросом.
            if stored > 1 then
                set laneWidth = spread/(stored - 1)
            endif
            set slot = 0
            loop
                exitwhen slot >= stored
                set volley.kind[slot] = kind[slot]
                set volley.side[slot] = laneCenter + (slot - (stored - 1)*0.5 + GetRandomReal(-0.2, 0.2))*laneWidth
                set volley.height[slot] = AltairR_PortalMinHeight + (slot + 0.5 + GetRandomReal(-0.3, 0.3))*bandHeight // 240 + ...
                set volley.range[slot] = -1.0 // случайная дальность
                set slot = slot + 1
            endloop
            // 3) Перемешать полосы и высоты, для разного расположения копий в каждом залпе.
            set slot = stored - 1
            loop
                exitwhen slot <= 0
                set other = GetRandomInt(0, slot)
                set swap = volley.side[slot]
                set volley.side[slot] = volley.side[other]
                set volley.side[other] = swap
                set other = GetRandomInt(0, slot)
                set swap = volley.height[slot]
                set volley.height[slot] = volley.height[other]
                set volley.height[other] = swap
                set slot = slot - 1
            endloop
            // 4) Пара «перегруз» летит рядом (AltairR_PairOffset), на одной высоте и на одну дальность —
            //    взрывы почти в одной точке, огонь и молния ложатся на одних и тех же врагов.
            if fireSlot >= 0 then
                set volley.side[boltSlot] = RMaxBJ(AltairR_PortalSideMin, RMinBJ(AltairR_PortalSideMax, volley.side[fireSlot] + AltairR_PairOffset)) // AltairR_PairOffset = 60
                set volley.height[boltSlot] = volley.height[fireSlot]
                set volley.range[fireSlot] = AltairR_FlightRange // 1750
                set volley.range[boltSlot] = AltairR_FlightRange
            endif
            set volley.total = stored
            set AltairR_VolleySerial = AltairR_VolleySerial + 1 // новый залп: каждого врага снова можно задеть один раз
            set volley.volleyId = AltairR_VolleySerial
            call MakeSound("war3mapImported\\Hero_Altair_R" + I2S(GetRandomInt(2, 3))) // R2 «Это оружие — твои же копии», R3 «Раз есть врата, есть и выход»
            call VisionTimed(GetOwningPlayer(c), GetUnitX(c) + AltairR_FlightRange*0.5*Cos(a), GetUnitY(c) + AltairR_FlightRange*0.5*Sin(a), AltairR_FlightRange*0.6 + 300.0, 2.0 + volleyTime) // AltairR_FlightRange = 1750
            call BlzStartUnitAbilityCooldown(c, AltairR_ID, cooldown)
            // Запас пустеет: AltairR_Loop закроет его на следующем тике.
            set stored = 0
            call RemoveSavedInteger(AltairTable, GetHandleId(c), 2)
        endmethod

        // ---------- R2 ОЖИДАНИЕ: окно 2-го каста ----------
        // Истекло / копий нет / герой умер -> запас закрывается (с КД, если копии так и не выпустили).
        static method AltairR_Loop takes nothing returns nothing
            local thistype this
            local integer i = 0
            loop
                exitwhen i > MUI_AltairR
                set this = m_AltairR[i]
                set r = r - 0.03
                if stored == 0 or r <= 0.0 or not AltairAlive(c) then
                    if stored > 0 then
                        call BlzStartUnitAbilityCooldown(c, AltairR_ID, cooldown)
                    endif
                    call WUI_HeroProgress(c, AltairR_ID, "Factor Mimic", 0.0, 0.0, true)
                else
                    // Полоса: сколько ещё хранятся копии (окно 2-го каста) и сколько их.
                    call WUI_HeroProgressText(c, AltairR_ID, "Factor Mimic", r, AltairR_Window, true, "Copies: " + I2S(stored) + "  " + R2SW(r, 1, 0)) // AltairR_Window = 30
                endif
                if stored == 0 or r <= 0.0 or c == null or not AltairAlive(c) then
                    if c != null then
                        call this.ShowStoredIcons(0.0)
                    endif
                    set stored = 0
                    if LoadInteger(AltairTable, GetHandleId(c), 2) == this then
                        call RemoveSavedInteger(AltairTable, GetHandleId(c), 2)
                    endif
                    set c = null
                    set m_AltairR[i] = m_AltairR[MUI_AltairR]
                    set MUI_AltairR = MUI_AltairR - 1
                    set i = i - 1
                    if MUI_AltairR == -1 then
                        call AltairTick_Off(8)
                    endif
                    call this.destroy()
                endif
                set i = i + 1
            endloop
        endmethod

        // Вход каста: есть копии в запасе -> R3 залп, иначе -> R1 поглощение. false = копировать нечего.
        static method AltairR_Start takes unit NewC, real NewX, real NewY returns boolean
            local thistype this = LoadInteger(AltairTable, GetHandleId(NewC), 2)
            if this != 0 and stored > 0 then
                call Stage3_FireVolley(NewX, NewY)
                return true
            endif
            return Stage1_AbsorbDecor(NewC, NewX, NewY)
        endmethod
    endstruct

    // ==================== T: Fate Reconstruction ====================
    // КАК РАБОТАЕТ T:
    //   Реалм     AltairT_BuildRealm (из Init): правый нижний угол арены AltairT_RealmMin/Max, по краю — деревья
    //             и непроходимые блокеры YTfb (их не ломает DecorRemove), внутри — случайный декор. Выйти пешком нельзя.
    //             При активной тюрьме Kenjaku реалмом служит gg_rct_Cage.
    //   1-й каст  AltairT.AltairT_Start: портал в точке, зеркальные врата в реалме. Ближайшие юниты (союзники, враги
    //             и сама Altair; до AltairT_MaxMembers) втягиваются MoveUnit и через AltairT_PullTime оказываются в реалме.
    //   2-й каст  AltairT.AltairT_Start: один раз переносит портал; дальше кнопка T на КД до конца реалма.
    //   Тик       AltairT.AltairT_Loop: участники не выходят за рамки реалма; кто дошёл до открытого портала
    //             (включая Altair) — входит, пока есть места; декор у портала ломается раз в 1 с.
    //   Конец     AltairT_Close (время вышло / смерть Altair / G): всех вернуть к порталу, КД AltairT_Cooldown.
    //   Пока реалм открыт, G только закрывает его (форма не меняется) — см. функцию AltairG_Start.

    // Строит реалм один раз при загрузке карты: граница-деревья + блокеры, случайный декор внутри.
    private function AltairT_BuildRealm takes nothing returns nothing
        local real position = 0.0
        local integer placed = 0
        local integer index
        local real x
        local real y
        local real cx = (AltairT_RealmMinX + AltairT_RealmMaxX)*0.5
        local real cy = (AltairT_RealmMinY + AltairT_RealmMaxY)*0.5
        set AltairT_Realm = Rect(AltairT_RealmMinX, AltairT_RealmMinY, AltairT_RealmMaxX, AltairT_RealmMaxY) // 1920, -3392, 3168, -2240
        // Граница: непроходимые блокеры YTfb через каждые 32 по всему периметру (сплошная стена в обе стороны).
        loop
            exitwhen position > AltairT_RealmMaxX - AltairT_RealmMinX
            call CreateDestructable('YTfb', AltairT_RealmMinX + position, AltairT_RealmMinY, 0.0, 1.0, 0)
            call CreateDestructable('YTfb', AltairT_RealmMinX + position, AltairT_RealmMaxY, 0.0, 1.0, 0)
            set position = position + 32.0
        endloop
        set position = 0.0
        loop
            exitwhen position > AltairT_RealmMaxY - AltairT_RealmMinY
            call CreateDestructable('YTfb', AltairT_RealmMinX, AltairT_RealmMinY + position, 0.0, 1.0, 0)
            call CreateDestructable('YTfb', AltairT_RealmMaxX, AltairT_RealmMinY + position, 0.0, 1.0, 0)
            set position = position + 32.0
        endloop
        // Видимая граница: деревья через каждые 224 (могут ломаться — стену держат блокеры).
        set position = 0.0
        loop
            exitwhen position > AltairT_RealmMaxX - AltairT_RealmMinX
            call CreateDestructable('B007', AltairT_RealmMinX + position, AltairT_RealmMinY, GetRandomReal(0.0, 359.0), 3.0, 0)
            call CreateDestructable('B009', AltairT_RealmMinX + position, AltairT_RealmMaxY, GetRandomReal(0.0, 359.0), 3.0, 0)
            set position = position + 224.0
        endloop
        set position = 224.0
        loop
            exitwhen position >= AltairT_RealmMaxY - AltairT_RealmMinY
            call CreateDestructable('B000', AltairT_RealmMinX, AltairT_RealmMinY + position, GetRandomReal(0.0, 359.0), 3.0, 0)
            call CreateDestructable('B00F', AltairT_RealmMaxX, AltairT_RealmMinY + position, GetRandomReal(0.0, 359.0), 3.0, 0)
            set position = position + 224.0
        endloop
        // Внутри: случайный мелкий и средний декор (классы 1-2), не ближе 200 к краю и не в центре (там появляются юниты).
        loop
            exitwhen placed >= AltairT_RealmDecor // 14
            set x = GetRandomReal(AltairT_RealmMinX + 200.0, AltairT_RealmMaxX - 200.0)
            set y = GetRandomReal(AltairT_RealmMinY + 200.0, AltairT_RealmMaxY - 200.0)
            if (x - cx)*(x - cx) + (y - cy)*(y - cy) > (AltairT_RealmSpread + 120.0)*(AltairT_RealmSpread + 120.0) then // AltairT_RealmSpread = 380
                set index = GetRandomInt(0, AltairDecorCount - 1)
                if AltairDecorClass[index] <= 2 then
                    call CreateDestructable(AltairDecorId[index], x, y, GetRandomReal(0.0, 359.0), AltairDecorScale[index], 0)
                    set placed = placed + 1
                endif
            endif
        endloop
    endfunction

    private struct AltairT
        private static integer array m_AltairT
        private static integer MUI_AltairT = -1
        unit c
        rect realm
        real x // портал
        real y
        effect portal
        effect ground
        effect gate // зеркальные врата в реалме
        effect gate2 // второй эффект врат (AltairT_Gate2Model на AltairT_Gate2Height), гаснет при закрытии
        real r // сколько ещё открыт
        real rmax
        real pullTime // сколько ещё длится втягивание
        real formTime // сколько портал уже растёт (>= AltairT_GrowTime — открыт: втягивает и пускает)
        private real portalGrowDuration // 0, если рост закончился или отменён
        private integer portalAlpha
        real pulseTimer // до следующего импульса сала/замедления
        boolean relocated // портал уже переносили (хотя бы раз)
        group members // кто в реалме
        group pulling // кого сейчас втягивает
        group silenced // кому портал наложил сало: снимается через AltairT_SilenceTime (AltairTable[юнит][12] = момент снятия)
        integer memberCount // участники + втягиваемые
        real decorTimer
        real cooldown
        integer channel // 10.12: 0 none, 1 = T opening channel, 2 = T2 relocation channel
        real oldX // T2: portal place before the relocation (restored if the channel breaks)
        real oldY

        private method CanPull takes unit u returns boolean
            return AltairAlive(u) and SpellBool(u) and not BlzIsUnitInvulnerable(u) and not GearCCProtected(u)
        endmethod

        // Кто может войти: доступный для втягивания юнит (сама Altair — только при AltairT_SelfCanEnter),
        // не здание, не локуст, ещё не в реалме и не втягивается.
        // 16.11: только основные герои игроков (Hero[pid]) — крипы, клоны, иллюзии и призывы в реалм не входят.
        method CanEnter takes unit u returns boolean
            local integer pid = GetPlayerId(GetOwningPlayer(u))
            // 09.12e: TEST dummies (TestUnit / TestAllyUnit) count as heroes too — before they were
            // neither dragged nor pulled in (the drag sits behind CanEnter as well).
            if (pid >= 10 or Hero[pid] != u) and not TestUnit_IsDummy(u) then
                return false
            endif
            return (u != c or AltairT_SelfCanEnter) and CanPull(u) and not IsUnitType(u, UNIT_TYPE_STRUCTURE) and GetUnitAbilityLevel(u, 'Aloc') == 0 and not IsUnitInGroup(u, members) and not IsUnitInGroup(u, pulling) and not CheckCoordsInRect(realm, GetUnitX(u), GetUnitY(u))
        endmethod

        // Перенести юнита в случайную точку реалма, камеру его игрока — туда же.
        method TeleportIntoRealm takes unit u returns nothing
            local real angle = GetRandomReal(0.0, 2.0*bj_PI)
            local real distance = GetRandomReal(0.0, AltairT_RealmSpread) // AltairT_RealmSpread = 380
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_blackblink.mdx", GetUnitX(u), GetUnitY(u), 0.0, 1.0, 1.0, 0.0))
            call GroupAddUnit(members, u)
            call SetUnitPosition(u, GetRectCenterX(realm) + distance*Cos(angle), GetRectCenterY(realm) + distance*Sin(angle))
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_blackblink.mdx", GetUnitX(u), GetUnitY(u), 0.0, 1.0, 1.0, 0.0))
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_Cartethyia11.mdx", GetUnitX(u), GetUnitY(u), GetUnitFacing(u), 1.0, 1.2, 0.0))
            if GetLocalPlayer() == GetOwningPlayer(u) then
                call PanCameraToTimed(GetUnitX(u), GetUnitY(u), 0.0)
            endif
        endmethod

        // Врата у портала: gate (тот же портал), gate2 (XWXL10, чуть позади).
        // Врата проявляются вместе с порталом.
        private method PlaceGates takes nothing returns nothing
            local real a = GAngle2(c, x, y)
            set gate = EffectSpawnColor("war3mapImported\\wos_portal_divine1.mdx", x, y, (a + bj_PI)*bj_RADTODEG, 1.0, AltairT_PortalEffScale, 1.0, 255, 255, 255, 0)
            set gate2 = EffectSpawnColor(AltairT_Gate2Model, x - AltairT_Gate2Back*Cos(a), y - AltairT_Gate2Back*Sin(a), 0.0, 1.0, 1.0, AltairT_Gate2Height, 255, 255, 255, 0)
        endmethod

        // Only this portal instance owns its growth and fade-in. Keep the shared fade-in's alpha step.
        private method GrowPortal takes nothing returns nothing
            local real progress = RMinBJ(1.0, formTime/portalGrowDuration)
            local integer ticks = R2I(formTime/0.03 + 0.5)
            set portalAlpha = IMinBJ(255, ticks*R2I(255.0*0.03/portalGrowDuration + 1.0))
            if portal != null then
                call BlzSetSpecialEffectScale(portal, 0.01 + (AltairT_PortalEffScale - 0.01)*progress)
                call BlzSetSpecialEffectAlpha(portal, portalAlpha)
            endif
            if gate != null then
                call BlzSetSpecialEffectAlpha(gate, portalAlpha)
            endif
            if gate2 != null then
                call BlzSetSpecialEffectAlpha(gate2, portalAlpha)
            endif
            if progress >= 1.0 then
                set portalGrowDuration = 0.0
            endif
        endmethod

        // Все эффекты портала гаснут за fadeOut (закрытие 0.4, перенос AltairT_RelocateFade).
        method FadeGates takes real fadeOut returns nothing
            set portalGrowDuration = 0.0
            call ColorEffDummy3Alpha(portal, 0.0, 255, 255, 255, portalAlpha, fadeOut)
            call ColorEffDummy3(ground, 0.0, 255, 255, 255, fadeOut)
            call ColorEffDummy3Alpha(gate, 0.0, 255, 255, 255, portalAlpha, fadeOut)
            call ColorEffDummy3Alpha(gate2, 0.0, 255, 255, 255, portalAlpha, fadeOut)
            set portal = null
            set ground = null
            set gate = null
            set gate2 = null
        endmethod

        // Поставить портал: разлом VoidRift (горизонтальный диск, pitch -90 = стоймя, смотрит на Altair) и круг на земле.
        method PlacePortal takes real NewX, real NewY, real growTime returns nothing
            set x = NewX
            set y = NewY
            set formTime = 0.0 // пока растёт — не втягивает и не пускает
            set pulseTimer = 0.0
            set portalGrowDuration = growTime
            set portalAlpha = 0
            set portal = EffectSpawnColor("war3mapImported\\wos_portal_divine1.mdx", x, y, (GAngle2(c, x, y) + bj_PI)*bj_RADTODEG, 1.0, 0.01, 1.0, 255, 255, 255, 0)
           // call ColorEffDummy3(EffectSpawnScale("war3mapImported\\wos_whitering.mdx", x, y, 0.0, 1.0, 0.5, 10.0, 0.35, 0.5, 4.0), 0.25, 255, 255, 255, 0.35)
        endmethod

        // ИМПУЛЬС открытого портала (каждые AltairT_PulsePeriod = 0.15 с):
        //   1) враг в AltairT_Aoe без сала — сало + замедление на 1 с (перенакладывается, как только спадёт);
        //   2) любой юнит в AltairT_EscapeRadius (450) под салом (BNsi) или замедлением (Bslo) — начинает втягиваться
        //      (ближние первыми, до лимита мест); у каждого свой отсчёт AltairT_PullTime (AltairTable[юнит][11]).
        method Pulse takes nothing returns nothing
            local unit u
            local unit nearest
            local real best
            local real distance
            call GroupEnumUnitsInRange(AltairGroup, x, y, AltairT_Aoe, NoDecor_Cond) // AltairT_Aoe = 300
            loop
                set u = FirstOfGroup(AltairGroup)
                exitwhen u == null
                call GroupRemoveUnit(AltairGroup, u)
                if CanPull(u) and IsUnitEnemy(u, GetOwningPlayer(c)) and not IsUnitInGroup(u, members) and not EscapeGrace(u) then
                    // 09.12: сала больше нет. Замедление 40% на 2 с; перенакладывается, когда истекло
                    // (AltairTable[юнит][19] = когда истекает наше замедление).
                    if LoadReal(AltairTable, GetHandleId(u), 19) <= TimerGetElapsed(HealRegenClock) then
                        call SlowUnit(c, u, AltairT_SlowPercent, AltairT_SlowTime) // 40% на 2 с
                        call SaveReal(AltairTable, GetHandleId(u), 19, TimerGetElapsed(HealRegenClock) + I2R(AltairT_SlowTime) - 0.05)
                    endif
                endif
                // 09.12e: союзникам (и самой Altair) бафф B07F больше не вешается — вход и так без баффа (NearEnterTick).
            endloop
            // 24.11: быстрого втягивания (0.5 с рывком к порталу) больше нет — вход только через NearEnterTick.
            set u = null
            set nearest = null
        endmethod

        // 24.11: вход в реалм (каждый тик). Союзник (и сама Altair) — с баффом B07F; враг — под салом/замедлением
        // портала и не в EscapeGrace. Враг в AltairT_Aoe медленно тянется к порталу (AltairT_EnemyDragStep за тик,
        // не ближе AltairT_PullStop) — уйти пешком можно. Кто стоит ближе AltairT_NearRadius (250)
        // AltairT_NearTime (0.75) с подряд — сразу в реалм.
        // AltairTable[юнит][15] = сколько уже простоял, [16] = когда в последний раз был рядом (отошёл — отсчёт заново).
        method NearEnterTick takes nothing returns nothing
            local unit u
            local integer h
            local real d
            local boolean ok
            local real now = TimerGetElapsed(HealRegenClock)
            call GroupEnumUnitsInRange(AltairGroup, x, y, AltairT_Aoe, NoDecor_Cond)
            loop
                set u = FirstOfGroup(AltairGroup)
                exitwhen u == null
                call GroupRemoveUnit(AltairGroup, u)
                set ok = false
                if memberCount < AltairT_MaxMembers and CanEnter(u) then
                    // 03.12: вход впритык (AltairT_NearRadius) без баффа — и союзник, и враг (враг не в EscapeGrace)
                    if u == c or IsUnitAlly(u, GetOwningPlayer(c)) then
                        set ok = true
                    elseif IsUnitEnemy(u, GetOwningPlayer(c)) and not EscapeGrace(u) then
                        set ok = true
                        set d = SR3(u, x, y)
                        // тянет к порталу только врага под салом/замедлением портала.
                        // 09.12: тяга растёт со временем в зоне (AltairTable[юнит][17] = сколько тянет, [18] = последний тик;
                        // вышел из зоны или вырвался — отсчёт заново): AltairT_EnemyDragStep -> AltairT_EnemyDragStepMax за AltairT_DragRampTime.
                        if d > AltairT_PullStop then // 09.12: без условия на сало/замедление — тянет всегда
                            set h = GetHandleId(u)
                            if LoadReal(AltairTable, h, 18) < now - 0.07 then
                                call SaveReal(AltairTable, h, 17, 0.0)
                            endif
                            call SaveReal(AltairTable, h, 18, now)
                            call SaveReal(AltairTable, h, 17, LoadReal(AltairTable, h, 17) + 0.03)
                            call MoveUnit(u, RMinBJ(AltairT_EnemyDragStep + (AltairT_EnemyDragStepMax - AltairT_EnemyDragStep)*RMinBJ(1.0, LoadReal(AltairTable, h, 17)/AltairT_DragRampTime), d - AltairT_PullStop), Atan2(y - GetUnitY(u), x - GetUnitX(u)))
                        endif
                    endif
                endif
                if ok and SR3(u, x, y) > AltairT_NearRadius then
                    set ok = false
                endif
                if ok then
                    set h = GetHandleId(u)
                    if LoadReal(AltairTable, h, 16) < now - 0.07 then
                        call SaveReal(AltairTable, h, 15, 0.0)
                    endif
                    call SaveReal(AltairTable, h, 16, now)
                    call SaveReal(AltairTable, h, 15, LoadReal(AltairTable, h, 15) + 0.03)
                    if LoadReal(AltairTable, h, 15) + 0.001 >= AltairT_NearTime then
                        call RemoveSavedReal(AltairTable, h, 15)
                        call RemoveSavedReal(AltairTable, h, 16)
                        call UnitRemoveAbility(u, AltairT_AllyPull_ID)
                        set memberCount = memberCount + 1
                        if pullTime <= 0.0 then
                            set pullTime = 2.0
                            call MakeSound("war3mapImported\\Hero_Altair_T" + I2S(GetRandomInt(2, 4)))
                        endif
                        call TeleportIntoRealm(u)
                    endif
                endif
            endloop
            set u = null
        endmethod

        // Вырвавшегося (AltairTable[юнит][13] = до какого момента) портал AltairT_EscapeGrace не трогает.
        method EscapeGrace takes unit u returns boolean
            return LoadReal(AltairTable, GetHandleId(u), 13) > TimerGetElapsed(HealRegenClock)
        endmethod

        // Втягиваемый вырвался (дальше AltairT_EscapeRadius или рывком прочь от портала): телепорт отменён,
        // сало и замедление снимаются, AltairT_EscapeGrace (1.5 с) его не втягивает и не салит снова.
        method ReleasePull takes unit u, boolean escaped returns nothing
            call GroupRemoveUnit(pulling, u)
            call RemoveSavedReal(AltairTable, GetHandleId(u), 11)
            call RemoveSavedReal(AltairTable, GetHandleId(u), 14)
            set memberCount = memberCount - 1
            if escaped then
                call UnitRemoveAbility(u, 'BNsi')
                call UnitRemoveAbility(u, 'Bslo')
                call UnitRemoveAbility(u, AltairT_AllyPull_ID)
                call GroupRemoveUnit(silenced, u)
                call RemoveSavedReal(AltairTable, GetHandleId(u), 12)
                call SaveReal(AltairTable, GetHandleId(u), 13, TimerGetElapsed(HealRegenClock) + AltairT_EscapeGrace) // 1.5
            endif
        endmethod

        // Закрыть реалм: всех участников — к порталу (по кругу 130), эффекты гаснут, КД T.
        method AltairT_Close takes nothing returns nothing
            local integer slot = 0
            local integer index = 0
            local unit u
            // 16.11: обход по индексу, а не FirstOfGroup — удалённый юнит в группе давал null и обрывал цикл,
            // остальные участники застревали в реалме.
            call GroupClear(pulling)
            loop
                exitwhen index >= BlzGroupGetSize(members)
                set u = BlzGroupUnitAt(members, index)
                set index = index + 1
                if u != null and GetUnitTypeId(u) != 0 then
                    call DestroyEffect(EffectSpawn("war3mapImported\\wos_blackblink.mdx", GetUnitX(u), GetUnitY(u), 0.0, 1.0, 1.0, 0.0)) // ТП-эффект и там, откуда ушёл (реалм)
                    call SetUnitPosition(u, x + 130.0*Cos(slot*bj_PI/2.0), y + 130.0*Sin(slot*bj_PI/2.0))
                    call DestroyEffect(EffectSpawn("war3mapImported\\wos_blackblink.mdx", GetUnitX(u), GetUnitY(u), 0.0, 1.0, 1.0, 0.0))
                    if GetLocalPlayer() == GetOwningPlayer(u) then
                        call PanCameraToTimed(GetUnitX(u), GetUnitY(u), 0.0)
                    endif
                endif
                set slot = slot + 1
            endloop
            call GroupClear(members)
            set memberCount = 0
            set r = 0.0
            call FadeGates(0.4) // портал и все врата гаснут
            call ColorEffDummy3(EffectSpawnScale("war3mapImported\\wos_whitering.mdx", x, y, 0.0, 1.0, 0.5, 10.0, 0.35, 0.5, 4.0), 0.25, 255, 255, 255, 0.35)
            // Кнопка «закрыть реалм» уходит, G возвращается.
            call SetPlayerAbilityAvailable(GetOwningPlayer(c), AltairTClose_ID, false)
            call SetPlayerAbilityAvailable(GetOwningPlayer(c), AltairG_ID, true)
            // T2 (перенос) уходит, T возвращается на своё место.
            call SetPlayerAbilityAvailable(GetOwningPlayer(c), AltairT2_ID, false)
            call SetPlayerAbilityAvailable(GetOwningPlayer(c), AltairT_ID, true)
            call WUI_HeroProgressPublic(c, AltairT_ID, "Fate Reconstruction", 0.0, 0.0) // гасит глобальный таймер у всех
            call MakeSound("war3mapImported\\Hero_Altair_T5") // «Наслаждайтесь послевкусием»
            call BlzStartUnitAbilityCooldown(c, AltairT_ID, cooldown)
            call RemoveSavedInteger(AltairTable, GetHandleId(c), 3)
            set u = null
        endmethod

        // Открыт ли реалм этой Altair (для G).
        static method AltairT_IsOpen takes unit whichUnit returns boolean
            local thistype this = LoadInteger(AltairTable, GetHandleId(whichUnit), 3)
            return this != 0 and r > 0.0
        endmethod

        // G и смерть Altair закрывают реалм досрочно.
        static method AltairT_CloseFor takes unit whichUnit returns nothing
            local thistype this = LoadInteger(AltairTable, GetHandleId(whichUnit), 3)
            if this != 0 and r > 0.0 then
                call AltairT_Close()
            endif
        endmethod

        // 10.12: the T button turns into T2 only after the opening channel ends
        // (hiding the channeled ability at once would break the channel itself).
        private method ChannelOpened takes nothing returns nothing
            call SetPlayerAbilityAvailable(GetOwningPlayer(c), AltairT_ID, false)
            call SetPlayerAbilityAvailable(GetOwningPlayer(c), AltairT2_ID, true)
            call BlzEndUnitAbilityCooldown(c, AltairT2_ID)
            if AltairT2_StartCooldown > 0.0 then
                call BlzStartUnitAbilityCooldown(c, AltairT2_ID, AltairT2_StartCooldown)
            endif
        endmethod

        // 10.12: T2 broken -> the new portal fades, the old one is back at once (already open).
        private method RelocateRevert takes nothing returns nothing
            call FadeGates(0.2)
            call PlacePortal(oldX, oldY, 0.03)
            call PlaceGates()
            set formTime = AltairT_GrowTime
        endmethod

        // 10.12: per tick while a channel runs. true = the realm was closed (T broken).
        private method ChannelTick takes nothing returns boolean
            local integer order
            local real need = AltairT_GrowTime
            if channel == 0 then
                return false
            endif
            if channel == 1 then
                set order = OrderId(AltairT_ChannelOrder)
            else
                set order = OrderId(AltairT2_ChannelOrder)
                set need = AltairT2_AppearTime
            endif
            if GetUnitCurrentOrder(c) == order and formTime < need then
                return false // still channeling
            endif
            if formTime >= need - 0.10 then
                // Channel completed (its order ends together with the 1.5 s).
                if channel == 1 then
                    call ChannelOpened()
                endif
                set channel = 0
                return false
            endif
            if channel == 1 then
                set channel = 0
                set cooldown = AltairT_InterruptCooldown // 10 s instead of the full T cooldown
                call AltairT_Close()
                return true
            endif
            set channel = 0
            call RelocateRevert()
            return false
        endmethod

        static method AltairT_Loop takes nothing returns nothing
            local thistype this
            local integer i = 0
            local integer slot
            local unit u
            local real minX
            local real minY
            local real maxX
            local real maxY
            loop
                exitwhen i > MUI_AltairT
                set this = m_AltairT[i]
                if r > 0.0 then
                    set r = r - 0.03
                    if r <= 0.0 or not AltairAlive(c) then
                        call AltairT_Close()
                    elseif this.ChannelTick() then
                        // 10.12: opening channel broken - realm closed, T on 10 s CD.
                    else
                        // РОСТ: портал растёт AltairT_GrowTime (1.5 с); только потом салит, втягивает и пускает.
                        if formTime >= AltairT_GrowTime then
                            // ИМПУЛЬС раз в AltairT_PulsePeriod: враги в AltairT_Aoe — сало + замедление;
                            // кто под салом или замедлением (любым) — втягивается (пока есть места).
                            set pulseTimer = pulseTimer - 0.03
                            if pulseTimer <= 0.0 then
                                set pulseTimer = AltairT_PulsePeriod // 0.5
                                call this.Pulse()
                            endif
                            call this.NearEnterTick()
                        endif
                        if formTime < AltairT_GrowTime or portalGrowDuration > 0.0 then
                            set formTime = RoundReal(formTime + 0.03, 2)
                            if portalGrowDuration > 0.0 then
                                call GrowPortal()
                            endif
                        endif
                        // ВТЯГИВАНИЕ: каждый втягиваемый тянется к порталу AltairT_PullStep за тик своё AltairT_PullTime (0.5 с),
                        // затем блинк в реалм. Ушёл (рывком) дальше AltairT_EscapeRadius (450) — отпущен, дебаффы сняты.
                        set pullTime = pullTime - 0.03 // КД реплики втягивания
                        // САЛО ПОРТАЛА: через AltairT_SilenceTime (0.8) снимаем (SilenceUnit умеет только шаг 0.5 с).
                        set slot = BlzGroupGetSize(silenced) - 1
                        loop
                            exitwhen slot < 0
                            set u = BlzGroupUnitAt(silenced, slot)
                            if LoadReal(AltairTable, GetHandleId(u), 12) <= TimerGetElapsed(HealRegenClock) then
                                call UnitRemoveAbility(u, 'BNsi')
                                call GroupRemoveUnit(silenced, u)
                                call RemoveSavedReal(AltairTable, GetHandleId(u), 12)
                            endif
                            set slot = slot - 1
                        endloop
                        set slot = BlzGroupGetSize(pulling) - 1
                        loop
                            exitwhen slot < 0
                            set u = BlzGroupUnitAt(pulling, slot)
                            if not CanPull(u) then
                                // Защита, полученная во время втягивания, отменяет и движение, и телепорт.
                                call ReleasePull(u, false)
                            elseif GetUnitAbilityLevel(u, 'BNsi') == 0 and GetUnitAbilityLevel(u, 'Bslo') == 0 and GetUnitAbilityLevel(u, AltairT_AllyPull_ID) == 0 then
                                // 15.11: ни сала, ни замедления (сняли DebuffClear/диспелом) — втягивание прервано, в реалм
                                // не переносит; снова втянет только когда импульс наложит хоть один дебафф.
                                call ReleasePull(u, false)
                            elseif SR3(u, x, y) > AltairT_EscapeRadius or SR3(u, x, y) > LoadReal(AltairTable, GetHandleId(u), 14) + AltairT_JumpEscape then // 450 / рывок прочь > 30 за тик
                                call ReleasePull(u, true)
                            elseif (u == c or IsUnitAlly(u, GetOwningPlayer(c))) and SR3(u, x, y) > LoadReal(AltairTable, GetHandleId(u), 14) + AltairT_AllyWalkAway then
                                // 16.11: союзник идёт от портала (за тик сам отдалился > AltairT_AllyWalkAway = 3) — бафф B07F снят,
                                // не втягивает; AltairT_EscapeGrace (1.5 с) не накладывается снова.
                                call ReleasePull(u, true)
                            else
                                // 16.11: тянет только до AltairT_PullStop (120) от центра портала — со своей стороны,
                                // не проскакивая сквозь портал на заднюю сторону; шаг не длиннее оставшегося пути.
                                if SR3(u, x, y) > AltairT_PullStop then
                                    call MoveUnit(u, RMinBJ(AltairT_PullStep, SR3(u, x, y) - AltairT_PullStop), Atan2(y - GetUnitY(u), x - GetUnitX(u))) // AltairT_PullStep = 20 (~670/с)
                                endif
                                call SaveReal(AltairTable, GetHandleId(u), 14, SR3(u, x, y))
                                call SaveReal(AltairTable, GetHandleId(u), 11, LoadReal(AltairTable, GetHandleId(u), 11) - 0.03)
                                if LoadReal(AltairTable, GetHandleId(u), 11) <= 0.001 then
                                    call GroupRemoveUnit(pulling, u)
                                    call RemoveSavedReal(AltairTable, GetHandleId(u), 11)
                                    if pullTime <= 0.0 then
                                        set pullTime = 2.0
                                        call MakeSound("war3mapImported\\Hero_Altair_T" + I2S(GetRandomInt(2, 4))) // T2 «Добро пожаловать в мир богов», T3 «Я же говорила: это мир богов», T4 «Это не твоя история»
                                    endif
                                    call TeleportIntoRealm(u) // место уже посчитано в memberCount
                                endif
                            endif
                            set slot = slot - 1
                        endloop
                        // УДЕРЖАНИЕ: участники не выходят за рамки реалма (48 от края) — даже рывками.
                        set minX = GetRectMinX(realm) + 48.0
                        set minY = GetRectMinY(realm) + 48.0
                        set maxX = GetRectMaxX(realm) - 48.0
                        set maxY = GetRectMaxY(realm) - 48.0
                        set slot = 0
                        loop
                            exitwhen slot >= BlzGroupGetSize(members)
                            set u = BlzGroupUnitAt(members, slot)
                            if AltairAlive(u) and (GetUnitX(u) < minX or GetUnitX(u) > maxX or GetUnitY(u) < minY or GetUnitY(u) > maxY) then
                                call SetUnitX(u, RMaxBJ(minX, RMinBJ(maxX, GetUnitX(u))))
                                call SetUnitY(u, RMaxBJ(minY, RMinBJ(maxY, GetUnitY(u))))
                            endif
                            set slot = slot + 1
                        endloop
                        // 15.11: ручного входа (зашёл в портал — сразу внутри) больше нет: в реалм попадают только втягиванием.
                        // ДЕКОР у портала раз в 1 с.
                        set decorTimer = decorTimer + 0.03
                        if decorTimer >= 1.0 then
                            set decorTimer = decorTimer - 1.0
                            call DecorRemove(c, x, y, AltairT_Aoe, AltairT_Decor) // AltairT_Aoe = 300, AltairT_Decor = 50
                            call VisionTimed(GetOwningPlayer(c), x, y, AltairT_Aoe*2.0, 1.2) // AltairT_Aoe = 300
                        endif
                        // Глобальный таймер: счётчик занятых мест учитывает втягивание, портреты — уже перенесённых героев.
                        call WUI_HeroProgressPublicRoster(c, AltairT_ID, "Fate Reconstruction " + I2S(memberCount) + "/" + I2S(AltairT_MaxMembers), r, rmax, members)
                    endif
                endif
                if r <= 0.0 then
                    // КОНЕЦ.
                    call DestroyGroup(members)
                    call DestroyGroup(pulling)
                    call DestroyGroup(silenced)
                    set members = null
                    set pulling = null
                    set silenced = null
                    set realm = null
                    set c = null
                    set m_AltairT[i] = m_AltairT[MUI_AltairT]
                    set MUI_AltairT = MUI_AltairT - 1
                    set i = i - 1
                    if MUI_AltairT == -1 then
                        call AltairTick_Off(9)
                    endif
                    call this.destroy()
                endif
                set i = i + 1
            endloop
            set u = null
        endmethod

        // false = портал уже переносили (каст не засчитывается).
        static method AltairT_Start takes unit NewC, real NewX, real NewY returns boolean
            local thistype this = LoadInteger(AltairTable, GetHandleId(NewC), 3)
            local unit u
            local unit nearest
            local real best
            local real distance
            if this != 0 then
                return false // реалм уже открыт: перенос — кнопкой T2 (AltairT_Relocate)
            endif
            // 1-й КАСТ.
            set this = thistype.create()
            set MUI_AltairT = MUI_AltairT + 1
            set m_AltairT[MUI_AltairT] = this
            set c = NewC
            set realm = AltairT_Realm
            // Kenjaku: при активной Prison Realm иной мир — сама тюрьма (её жертвы могут присоединиться).
            static if LIBRARY_KenjakuSpells then
                call GroupEnumUnitsInRect(AltairGroup, gg_rct_Cage, null)
                loop
                    set u = FirstOfGroup(AltairGroup)
                    exitwhen u == null
                    call GroupRemoveUnit(AltairGroup, u)
                    if GetUnitAbilityLevel(u, KenjakuF2_Prison_Abi_ID) > 0 and AltairAlive(u) then
                        set realm = gg_rct_Cage
                    endif
                endloop
            endif
            set relocated = false
            set memberCount = 0
            set pullTime = 0.0 // втягивание начнёт первый импульс, когда портал вырастет
            set decorTimer = 1.0 // декор ломается на первом тике
            set members = CreateGroup()
            set pulling = CreateGroup()
            set silenced = CreateGroup()
            set cooldown = AltairT_Cooldown
            set rmax = AltairT_Duration // 15
            if GetHeroLevel(c) >= 35 then
                set rmax = rmax + AltairT_DurationLevel35 // +3 = 18
            endif
            set r = rmax
            call PlacePortal(NewX, NewY, AltairT_GrowTime) // растёт 1.5 с
            call AltairVoice.AltairVoice_Start("war3mapImported\\Hero_Altair_T1", 0.97, 2.52) // «Holopsicon, Twenty-third Movement: Fate Reconstruction» (T1a 0.97 с, T1b 1.55 с)
            // Врата у портала проявляются вместе с ростом портала (1.5 с), живут до закрытия/переноса.
            call PlaceGates()
            // Пока реалм открыт, на месте G — кнопка «закрыть реалм» (G требует стаки мечей).
            call SetPlayerAbilityAvailable(GetOwningPlayer(c), AltairG_ID, false)
            call SetPlayerAbilityAvailable(GetOwningPlayer(c), AltairTClose_ID, true)
            // На месте T — T2 «перенести портал»: 10.12 — только после ченнела (ChannelOpened),
            // иначе скрытие T сразу обрывает сам ченнел.
            set channel = 1
            call SaveInteger(AltairTable, GetHandleId(c), 3, this)
            if MUI_AltairT == 0 then
                call AltairTick_On(9)
            endif
            set u = null
            set nearest = null
            return true
        endmethod

        // T2: перенос портала (только внутри gg_rct_Arena). Старый гаснет за 0.5 с, новый растёт AltairT2_AppearTime (1.5 с);
        // втягивание прерывается (жертвы остаются снаружи), КД T2 — AltairT2_StartCooldown (объект A169).
        static method AltairT_Relocate takes unit NewC, real NewX, real NewY returns boolean
            local thistype this = LoadInteger(AltairTable, GetHandleId(NewC), 3)
            if this == 0 or r <= 0.0 or not CheckCoordsInRect(gg_rct_Arena, NewX, NewY) then
                return false
            endif
            set relocated = true
            set memberCount = memberCount - BlzGroupGetSize(pulling) // втягивание прерывается: места освобождаются
            call GroupClear(pulling)
            set pullTime = 0.0
            // 10.12: channel 1.5 s; broken -> RelocateRevert puts the portal back here.
            set oldX = x
            set oldY = y
            set channel = 2
            call FadeGates(AltairT_RelocateFade) // 0.5
            call PlacePortal(NewX, NewY, AltairT2_AppearTime) // 1.5
            call PlaceGates()
            return true
        endmethod
    endstruct

    // ==================== F: The Vicissitudes of Fortune ====================
    // B075 держит мечи за спиной Altair. Удар свыше 150 снимает бафф и запускает все мечи в атакующего.
    private struct AltairF
        private static integer array active
        private static integer last = -1
        unit c
        unit td
        real elapsed
        real damage
        integer damageType
        integer flying
        effect array blade[7]
        effect array soul[7]
        real array bx[7]
        real array by[7]
        real array bz[7]
        real array cruiseZ[7]
        real array forwardOffset[7]
        real array flightStep[7]
        real array launchAt[7]
        integer array launchOrder[7]
        real array spread[7]
        real array roll[7]

        private method PlaceSword takes integer k, real yaw, real pitch, real tilt returns nothing
            call BlzSetSpecialEffectPosition(blade[k], bx[k], by[k], bz[k])
            call BlzSetSpecialEffectOrientation(blade[k], yaw, pitch, tilt)
            call BlzSetSpecialEffectPosition(soul[k], bx[k], by[k], bz[k] - 45.0)
            call BlzSetSpecialEffectOrientation(soul[k], yaw, pitch, tilt)
        endmethod

        private method RemoveSword takes integer k returns nothing
            call DestroyEffect(blade[k])
            call DestroyEffect(soul[k])
            set blade[k] = null
            set soul[k] = null
        endmethod

        private method Formation takes real turnProgress returns nothing
            local integer k = 0
            local real yaw = GetUnitFacing(c)*bj_DEGTORAD
            local real facingX = Cos(yaw)
            local real facingY = Sin(yaw)
            local real x = GetUnitX(c) - 110.0*facingX
            local real y = GetUnitY(c) - 110.0*facingY
            local real z = BlzGetUnitZ(c) + GetUnitFlyHeight(c) // строй на высоте Altair и в полёте
            local real angle
            local real side
            local real turn
            loop
                exitwhen k == AltairF_Swords
                set angle = k*bj_PI/(AltairF_Swords - 1)
                set side = 65.0*Cos(angle)
                set bx[k] = x + forwardOffset[k]*facingX - side*facingY
                set by[k] = y + forwardOffset[k]*facingY + side*facingX
                set bz[k] = z + 150.0 + 105.0*Sin(angle)
                set cruiseZ[k] = RMinBJ(bz[k], z + 125.0)
                set turn = 0.0
                if td != null then
                    set turn = Atan2(GetUnitY(td) - by[k], GetUnitX(td) - bx[k]) - yaw
                    set turn = Atan2(Sin(turn), Cos(turn))
                endif
                call PlaceSword(k, yaw + turn*turnProgress, 0.0, 0.0)
                set k = k + 1
            endloop
        endmethod

        private method Hit takes nothing returns nothing
            // === ЭФФЕКТ ПОПАДАНИЯ F: добавлять модель здесь (цель — td) ===
            call DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\Other\\Stampede\\StampedeMissileDeath.mdl", td, "chest"))
            call DestroyEffect(AddSpecialEffectTarget("war3mapimported\\wos_longskill_point_39.mdx", td, "origin"))
            // === КОНЕЦ БЛОКА ЭФФЕКТА ПОПАДАНИЯ F ===
            if SpellBool(td) and IsUnitEnemy(td, GetOwningPlayer(c)) then
                call DamageSource(AltairF_ID)
                if damageType == 0 then
                    call dmgatk(c, td, damage)
                elseif damageType == 1 then
                    call dmgmag(c, td, damage)
                elseif damageType == 2 then
                    call dmgphys(c, td, damage)
                else
                    call spelldmg(c, td, damage)
                endif
            endif
        endmethod

        private method Fly takes nothing returns nothing
            local integer k = 0
            local real dx
            local real dy
            local real yaw
            local real flare
            local real acceleration
            local real step
            local real flightAge
            loop
                exitwhen k == AltairF_Swords or not AltairAlive(td)
                if blade[k] != null then
                    set dx = GetUnitX(td) - bx[k]
                    set dy = GetUnitY(td) - by[k]
                    set yaw = Atan2(dy, dx)
                    set flightAge = RoundReal(elapsed - launchAt[k], 2)
                    if flightAge < 0.0 then
                        call PlaceSword(k, yaw, 0.0, 0.0)
                    elseif flightAge >= AltairF_FlightTime then
                        call RemoveSword(k)
                        set flying = flying - 1
                    else
                        set acceleration = RMinBJ(1.0, flightAge/0.24)
                        set step = flightStep[k]*(0.20 + 0.80*acceleration)
                        if dx*dx + dy*dy <= step*step then
                            set bx[k] = GetUnitX(td)
                            set by[k] = GetUnitY(td)
                            set bz[k] = BlzGetUnitZ(td) + 60.0
                            call PlaceSword(k, yaw, 0.0, 0.0)
                            call RemoveSword(k)
                            set flying = flying - 1
                            call Hit()
                        else
                            set flare = RMaxBJ(0.0, 1.0 - flightAge/0.45)
                            set bx[k] = bx[k] + step*Cos(yaw + spread[k]*flare)
                            set by[k] = by[k] + step*Sin(yaw + spread[k]*flare)
                            set bz[k] = RMaxBJ(cruiseZ[k], bz[k] - 16.0)
                            set yaw = Atan2(GetUnitY(td) - by[k], GetUnitX(td) - bx[k])
                            call PlaceSword(k, yaw, 0.0, roll[k]*flare)
                        endif
                    endif
                endif
                set k = k + 1
            endloop
        endmethod

        static method AltairF_Loop takes nothing returns nothing
            local thistype this
            local integer i = 0
            local integer k
            local boolean finished
            loop
                exitwhen i > last
                set this = active[i]
                set elapsed = RoundReal(elapsed + 0.03, 2)
                if td == null then
                    if elapsed >= AltairF_Duration then // 4 с
                        call UnitRemoveAbility(c, AltairF_Buff_ID)
                    endif
                    set finished = not AltairAlive(c) or (elapsed > 0.3 and GetUnitAbilityLevel(c, AltairF_Buff_ID) == 0)
                    if not finished then
                        call Formation(0.0)
                        // Полоса щита: сколько ещё держится блок.
                        call WUI_HeroProgressText(c, AltairF_ID, "Shield: blocks a hit above " + I2S(R2I(AltairF_MinDamage)), AltairF_Duration - elapsed, AltairF_Duration, true, R2SW(RMaxBJ(0.0, AltairF_Duration - elapsed), 1, 1))
                    else
                        call WUI_HeroProgress(c, AltairF_ID, "Shield", 0.0, 0.0, true)
                    endif
                else
                    if AltairAlive(td) then
                        if elapsed <= AltairF_TurnTime then
                            call Formation(elapsed/AltairF_TurnTime)
                        else
                            call Fly()
                        endif
                    endif
                    set finished = flying == 0 or not AltairAlive(td)
                endif
                if finished then
                    if td == null then
                        call RemoveSavedInteger(AltairTable, GetHandleId(c), 4)
                    endif
                    set k = 0
                    loop
                        exitwhen k == AltairF_Swords
                        if blade[k] != null then
                            call RemoveSword(k)
                        endif
                        set k = k + 1
                    endloop
                    set c = null
                    set td = null
                    set active[i] = active[last]
                    set last = last - 1
                    if last == -1 then
                        call AltairTick_Off(10)
                    endif
                    call this.destroy()
                else
                    set i = i + 1
                endif
            endloop
        endmethod

        static method AltairF_Block takes unit target, unit source, real amount, integer incomingType returns boolean
            local thistype this = LoadInteger(AltairTable, GetHandleId(target), 4)
            local integer k = 0
            local real angle
            local integer remaining = AltairF_Swords
            local integer batchSize
            local integer index
            local real launchTime = AltairF_TurnTime + 0.03
            if this == 0 or amount <= AltairF_MinDamage or GetUnitAbilityLevel(target, AltairF_Buff_ID) == 0 then
                return false
            endif
            call UnitRemoveAbility(target, AltairF_Buff_ID)
            call RemoveSavedInteger(AltairTable, GetHandleId(target), 4)
            call WUI_HeroProgress(target, AltairF_ID, "Shield", 0.0, 0.0, true)
            call Formation(0.0)
            set td = source
            set elapsed = 0.0
            set flying = AltairF_Swords
            set damage = AltairF_DamagePerSword + amount*AltairF_Reflect/AltairF_Swords
            set damageType = incomingType
            loop
                exitwhen k == AltairF_Swords
                set launchOrder[k] = k
                set flightStep[k] = GetRandomReal(AltairF_SwordMinStep, AltairF_SwordMaxStep)
                set angle = GetRandomReal(12.5, 17.5) + 27.5*k/(AltairF_Swords - 1)
                set spread[k] = angle*bj_DEGTORAD
                if ModuloInteger(k, 2) == 0 then
                    set spread[k] = -spread[k]
                endif
                set roll[k] = GetRandomReal(-30.0, 30.0)*bj_DEGTORAD
                set k = k + 1
            endloop
            loop
                exitwhen remaining == 0
                set batchSize = IMinBJ(remaining, GetRandomInt(1, 3))
                loop
                    exitwhen batchSize == 0
                    set index = GetRandomInt(0, remaining - 1)
                    set launchAt[launchOrder[index]] = launchTime
                    set remaining = remaining - 1
                    set launchOrder[index] = launchOrder[remaining]
                    set batchSize = batchSize - 1
                endloop
                set launchTime = RoundReal(launchTime + 0.03, 2)
            endloop
            call MakeSound("war3mapImported\\Hero_Altair_F" + I2S(GetRandomInt(2, 3)))
            return true
        endmethod

        static method AltairF_Stop takes unit whichUnit returns nothing
            call UnitRemoveAbility(whichUnit, AltairF_Buff_ID)
        endmethod

        static method AltairF_Start takes unit NewC returns nothing
            local thistype this = LoadInteger(AltairTable, GetHandleId(NewC), 4)
            local integer k = 0
            call BuffUnit01(NewC, NewC, AltairF_BuffSpell_ID, "bloodlust", 1)
            call MakeSound("war3mapImported\\Hero_Altair_F1")
            call SetUnitAnimation(NewC, "spell")
            if this != 0 then
                set elapsed = 0.0
                return
            endif
            set this = thistype.create()
            set last = last + 1
            set active[last] = this
            set c = NewC
            set td = null
            set elapsed = 0.0
            loop
                exitwhen k == AltairF_Swords
                set forwardOffset[k] = GetRandomReal(100.0, 150.0)
                set blade[k] = AddSpecialEffect(AltairF_SwordModel, GetUnitX(c), GetUnitY(c))
                call ScaleEffDummy(blade[k], 0.3,0.01,1.0)
                set soul[k] = AddSpecialEffect("war3mapImported\\wos_AltairF_BlueSoul.mdx", GetUnitX(c), GetUnitY(c))
                call ScaleEffDummy(soul[k], 0.3,0.01,0.5)
                set k = k + 1
            endloop
            call Formation(0.0)
            call SaveInteger(AltairTable, GetHandleId(c), 4, this)
            if last == 0 then
                call AltairTick_On(10)
            endif
        endmethod
    endstruct

    // ==================== SQ: Sword Rush ====================
    // КАК РАБОТАЕТ SQ:
    //   AltairSQ.AltairSQ_Start  платит AltairSQ_Cost стаков, два строя сабель по бокам, рывок на AltairSQ_Range.
    //   AltairSQ.AltairSQ_Loop   MoveUnit героя (как Kirito Q, но никого не тянет), бьёт врагов в AltairSQ_Width
    //                            по линии по разу (как атака, on-hit предметы);
    //                            в конце пути / на краю арены / при смерти — финальный взмах, сабли сходятся в точку.
    private struct AltairSQ
        private static integer array m_AltairSQ
        private static integer MUI_AltairSQ = -1
        unit c
        real a // направление рывка
        real d // сколько ещё бежать
        real dmg
        effect e 
        real r 
        integer trailCount // тики до следующего образа шлейфа
        group hits // кого рывок уже ударил
        effect left // мечи по бокам
        effect right
        real r2
        static method AltairSQ_Loop takes nothing returns nothing
            local thistype this
            local integer i = 0
            local real step = AltairSQ_Speed*0.03 // AltairSQ_Speed = 3015
            local real x
            local real y
            local real r3 = GetRandomReal(-45,45)*bj_DEGTORAD
            local unit u
            loop
                exitwhen i > MUI_AltairSQ
                set this = m_AltairSQ[i]
                // Последний шаг — только остаток: путь ровно AltairSQ_Range, без перелёта за рендж нажатия.
                set step = RMinBJ(AltairSQ_Speed*0.03, d)
                if d > 0.0 and AltairAlive(c) and PathableCheck(GetUnitX(c) + step*Cos(a), GetUnitY(c) + step*Sin(a)) then
                    // РЫВОК: шаг, мечи по бокам (70 в стороны), шлейф образов раз в 2 тика.
                    set d = d - step
                    call MoveUnit(c, step, a)
                    set r = r +0.03
                    if r == 0.09 then
                    call MakeSound("war3mapimported\\Hero_Raiden_T_Atk3")
                    call DestroyEffect(EffectSpawn("war3mapImported\\wos_YC_BlackRockSprint.mdx", GetUnitX(c) + 0.0*Cos(a), GetUnitY(c) + 0.0*Sin(a), a*bj_RADTODEG, 0.85, 1.6, 1))
                    endif
                    set x = GetUnitX(c)
                    set y = GetUnitY(c)
                    if r2>0.0 then 
                    set r2 = 0
                    //call DestroyEffect(EffectSpawn("war3mapImported\\wos_AFBVergil4.mdl",x+120*Cos(a+r3),y+120*Sin(a+r3),a*bj_RADTODEG+GetRandomReal(-45,45),1,0.75,1))
                    else
                    set r2 = r2 + 0.03
                    endif
                    call BlzSetSpecialEffectPosition(left, x + 70.0*Cos(a + bj_PI/2.0), y + 70.0*Sin(a + bj_PI/2.0), BlzGetUnitZ(c) + 70.0)
                    call BlzSetSpecialEffectPosition(right, x + 70.0*Cos(a - bj_PI/2.0), y + 70.0*Sin(a - bj_PI/2.0), BlzGetUnitZ(c) + 70.0)
                    set trailCount = trailCount - 1
                    if trailCount <= 0 then
                        set trailCount = 2
                        //call DestroyEffect(EffectSpawn("war3mapImported\\wos_Mdx_Effect_MirrorImage_White.mdx", x, y, a*bj_RADTODEG, 1.5, 1.0, 0.0))
                    endif
                    // УРОН: каждого врага на пути один раз.
                    call GroupEnumUnitsInRange(AltairGroup, x, y, AltairSQ_Width, NoDecor_Cond) // AltairSQ_Width = 150
                    loop
                        set u = FirstOfGroup(AltairGroup)
                        exitwhen u == null
                        call GroupRemoveUnit(AltairGroup, u)
                        if SpellBool(u) and IsUnitEnemy(u, GetOwningPlayer(c)) and not IsUnitInGroup(u, hits) then
                            call GroupAddUnit(hits, u)
                            call DamageSource(AltairSQ_ID)
                            call dmgphys(c, u, dmg + GearAttackOnHit(c, u, GetAttack(c)*AltairSQ_OnHitAtk)) // физ. спелл; он-хит как от атаки на 0.5 атаки (AttackCheck)
                            call DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\Other\\Stampede\\StampedeMissileDeath.mdl", u, "chest"))
                        endif
                    endloop
                    call DecorRemove(c, x, y, AltairSQ_Width, AltairSQ_Decor) // AltairSQ_Width = 150, AltairSQ_Decor = 20
                else
                    // КОНЕЦ: финальный взмах, мечи гаснут, герой снова управляем.
                    call StopSpellUnit2(c)
                    call DestroyEffect(e)
                    call ColorEffDummy3(left, 0.0, 255, 255, 255, 0.15)
                    call ColorEffDummy3(right, 0.0, 255, 255, 255, 0.15)
                    call DestroyGroup(hits)
                    set left = null
                    set e = null
                    set right = null
                    set hits = null
                    set c = null
                    set m_AltairSQ[i] = m_AltairSQ[MUI_AltairSQ]
                    set MUI_AltairSQ = MUI_AltairSQ - 1
                    set i = i - 1
                    if MUI_AltairSQ == -1 then
                        call AltairTick_Off(12)
                    endif
                    call this.destroy()
                endif
                set i = i + 1
            endloop
            set u = null
        endmethod

        // false = не хватает стаков.
        static method AltairSQ_Start takes unit NewC, real NewX, real NewY returns boolean
            local AltairHero h = AltairHero.AltairHero_Get(NewC)
            local thistype this
            local integer lvl = IMaxBJ(1, GetUnitAbilityLevel(NewC, AltairSQ_ID))
            if not h.SpendStacks(AltairSQ_Cost) then // AltairSQ_Cost = 3
                call h.RefuseCast(AltairSQ_ID, "Not enough sword stacks")
                return false
            endif
            set this = thistype.create()
            set MUI_AltairSQ = MUI_AltairSQ + 1
            set m_AltairSQ[MUI_AltairSQ] = this
            set c = NewC
            set r = 0
            set a = GAngle2(c, NewX, NewY)
            set d = AltairSQ_Range // 1175
            set e = AddSpecialEffectTarget("war3mapImported\\wos_Windwalk Blue Soul.mdl", c, "hand right")
            set trailCount = 0
            set dmg = AltairSQ_DamageStatic + GetHeroInt(c, true)*(AltairSQ_DamageIntBase + AltairSQ_DamageIntStep*(lvl - 1)) + GetAttack(c)*AltairSQ_DamageAtk // 100 + Int x (1 + 0.5/ур.); +0.5 атаки — в он-хите
            set hits = CreateGroup()
            set left = EffectSpawn("war3mapImported\\wos_Moon_texiao_jundaozhenlie_01.mdl", GetUnitX(c), GetUnitY(c), a*bj_RADTODEG, 1.0, 2, 110.0) // строй из 7 сабель
            set right = EffectSpawn("war3mapImported\\wos_Moon_texiao_jundaozhenlie_01.mdl", GetUnitX(c), GetUnitY(c), a*bj_RADTODEG, 1.0, 2, 110.0)
            call StartSpellUnit2(c)
            call SetUnitFacing(c, a*bj_RADTODEG)
            call SetUnitAnimation(c, "attack")
            call VisionTimed(GetOwningPlayer(c), GetUnitX(c) + AltairSQ_Range*0.5*Cos(a), GetUnitY(c) + AltairSQ_Range*0.5*Sin(a), AltairSQ_Range*0.7, 1.5) // AltairSQ_Range = 1175
            call MakeSound("war3mapImported\\Hero_Altair_GQ" + I2S(GetRandomInt(1, 3)))
            if MUI_AltairSQ == 0 then
                call AltairTick_On(12)
            endif
            return true
        endmethod
    endstruct

    // ==================== GW: Sword Volley (кнопка SW, AltairSW_ID) ====================
    // КАК РАБОТАЕТ GW (по образцу Bambietta TQ):
    //   AltairGW.AltairGW_Start   платит AltairSW_Cost стаков, Altair замирает и заряжает залп
    //                             (3 вспышки на 0.21 / 0.27 / 0.33 с).
    //   AltairGW.AltairGW_Loop    r == AltairGW_AppearTime: веер из AltairGW_Swords мечей проявляется перед Altair
    //                             вместе с шариками; r == AltairGW_CastTime: каст окончен, мечи вылетают.
    //   AltairGW_Blade            один экземпляр = один меч (+ синяя душа из F): висит hold (до AltairGW_CastTime),
    //                             затем летит до AltairGW_Range или до первого врага (AltairGW_Aoe) и взрывается
    //                             по AltairGW_Aoe2: урон + стан AltairGW_Stun. Мечи бьют независимо —
    //                             впритык в одну цель попадают все.
    private struct AltairGW_Blade
        private static timer t_AltairGW_Blade = CreateTimer() // свой таймер 0.03 только для мечей GW
        private static integer array m_AltairGW_Blade
        private static integer MUI_AltairGW_Blade = -1
        unit c
        effect e // модель меча
        effect soul // синяя душа (как у мечей F), едет под мечом
        real x
        real y
        real z // высота меча
        real a // направление полёта
        real r // время жизни меча
        real r5 // пройдено
        real r7 // дальность
        real move // шаг за тик
        real dmg
        real hold // сколько меч висит перед Altair до вылета
        integer vision // счётчик тиков до обзора/декора

        method AltairGW_Blade_Place takes nothing returns nothing
            call BlzSetSpecialEffectPosition(soul, x, y, z - 45.0)
            call BlzSetSpecialEffectYaw(soul, a)
        endmethod

        // ВЗРЫВ меча (первый враг на пути или конец полёта): урон, стан и Stampede всем врагам в AltairGW_Aoe2.
        method AltairGW_Blade_Explode takes nothing returns nothing
            local player owner = GetOwningPlayer(c)
            local unit u
            if IntegerCdKey(c, SH_ICD_CD_S, 0.5) then
                call MakeSound("war3mapImported\\Hero_Altair_GW2")
            endif
            call BlzSetSpecialEffectTimeScale(e, 1.0)
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_YC_BlackRockCrack.mdl", x, y, a*bj_RADTODEG, 1.35, 1.0, 1.0))
            call DecorRemove(c, x, y, AltairGW_Aoe2, AltairGW_ExplosionDecor) // 450, 30
            call VisionTimed(owner, x, y, 1000.0, 1.5)
            call GroupEnumUnitsInRange(AltairGW_Targets, x, y, AltairGW_Aoe2, NoDecor_Cond) // AltairGW_Aoe2 = 450
            loop
                set u = FirstOfGroup(AltairGW_Targets)
                exitwhen u == null
                call GroupRemoveUnit(AltairGW_Targets, u)
                if SpellBool(u) and IsUnitEnemy(u, owner) then
                    call DamageSource(AltairSW_ID)
                    if IntegerCdKey(u, AltairGW_OnHitKey, AltairGW_OnHitWindow) then // AltairGW_OnHitWindow = 0.6
                        call dmgphys(c, u, dmg + GearAttackOnHit(c, u, GetAttack(c)*AltairGW_OnHitAtk)) // AltairGW_OnHitAtk = 0.5
                    else
                        call dmgphys(c, u, dmg)
                    endif
                    call StunUnit(c, u, AltairGW_Stun) // AltairGW_Stun = 0.3
                    call DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\Other\\Stampede\\StampedeMissileDeath.mdl", u, "chest")) // кровь на задетых
                endif
            endloop
            set owner = null
        endmethod

        // true = рядом с мечом враг (меч останавливается и взрывается).
        method AltairGW_Blade_Touch takes nothing returns boolean
            local player owner = GetOwningPlayer(c)
            local unit u
            local boolean found = false
            call GroupEnumUnitsInRange(AltairGW_Targets, x, y, AltairGW_Aoe, NoDecor_Cond) // AltairGW_Aoe = 190
            loop
                set u = FirstOfGroup(AltairGW_Targets)
                exitwhen u == null
                call GroupRemoveUnit(AltairGW_Targets, u)
                if not found and SpellBool(u) and IsUnitEnemy(u, owner) then
                    set found = true
                endif
            endloop
            set owner = null
            return found
        endmethod

        static method AltairGW_Blade_Loop takes nothing returns nothing
            local thistype this
            local integer i = 0
            local boolean finish
            local boolean explode
            loop
                exitwhen i > MUI_AltairGW_Blade
                set this = m_AltairGW_Blade[i]
                set r = RoundReal(r + 0.03, 2)
                set finish = not AltairAlive(c) or r > hold + AltairGW_BladeTime // AltairGW_BladeTime = 2.9
                set explode = false
                if not finish and r >= hold then // до вылета меч висит перед Altair
                    if r5 >= r7 or not PathableCheck(x + move*Cos(a), y + move*Sin(a)) then
                        // КОНЕЦ полёта: долетел AltairGW_Range или край арены.
                        set explode = true
                    else
                        call MoveEff(e, move, a)
                        set r5 = r5 + move
                        set x = GetEffX(e)
                        set y = GetEffY(e)
                        call AltairGW_Blade_Place()
                        if vision == 0 then
                            call VisionTimed(GetOwningPlayer(c), x, y, 700.0, 1.5)
                            call DecorRemove(c, x, y, AltairGW_Aoe, AltairGW_Decor) // 190, 20
                        endif
                        set vision = vision + 1
                        if vision >= 5 then
                            set vision = 0
                        endif
                        set explode = AltairGW_Blade_Touch()
                    endif
                endif
                if finish or explode then
                    if explode then
                        call AltairGW_Blade_Explode()
                    endif
                    call DestroyEffect(e)
                    call DestroyEffect(soul)
                    set e = null
                    set soul = null
                    set c = null
                    set m_AltairGW_Blade[i] = m_AltairGW_Blade[MUI_AltairGW_Blade]
                    set MUI_AltairGW_Blade = MUI_AltairGW_Blade - 1
                    set i = i - 1
                    if MUI_AltairGW_Blade == -1 then
                        call PauseTimer(t_AltairGW_Blade)
                    endif
                    call this.destroy()
                endif
                set i = i + 1
            endloop
        endmethod

        static method AltairGW_Blade_Start takes unit NewC, real NewAngle, real NewDmg, real NewHold returns nothing
            local thistype this = thistype.create()
            local effect fx
            set MUI_AltairGW_Blade = MUI_AltairGW_Blade + 1
            set m_AltairGW_Blade[MUI_AltairGW_Blade] = this
            set c = NewC
            set a = NewAngle
            set dmg = NewDmg
            set hold = NewHold
            set r = 0.0
            set r5 = 0.0
            set vision = 0
            set move = AltairGW_Move // 125 за тик
            set r7 = AltairGW_RangeBase + AltairGW_RangeStep*(GetUnitAbilityLevel(c, AltairSW_ID) - 1) // 1000 + 100/ур.
            set x = GetUnitX(c) + 90.0*Cos(a)
            set y = GetUnitY(c) + 90.0*Sin(a)
            // Меч и душа проявляются из прозрачности за время hold.
            set e = EffectSpawn("war3mapImported\\wos_AltairSW_Blade.mdx", x, y, a*bj_RADTODEG, 0.3, 1.35, 150.0) // масштаб меча 1.35
            call ColorEffDummy4(e, 0.0, 255, 255, 255, hold)
            set z = BlzGetLocalSpecialEffectZ(e)
            set soul = AddSpecialEffect("war3mapImported\\wos_AltairF_BlueSoul.mdx", x, y)
            call BlzSetSpecialEffectScale(soul, 0.6)
            call ColorEffDummy4(soul, 0.0, 255, 255, 255, hold)
            // Заряд: пушка на месте меча, смотрит по его направлению, плавно проявляется и гаснет к вылету.
            set fx = EffectSpawn("war3mapImported\\wos_YC_BRSLaserCannon.mdx", x, y, a*bj_RADTODEG, 2.0, 1.0, 150.0)
            call ColorEffDummy4(fx, 0.0, 255, 255, 255, hold)
            call MyRemoveEff(fx, hold)
            set fx = null
            call AltairGW_Blade_Place()
            if MUI_AltairGW_Blade == 0 then
                call TimerStart(t_AltairGW_Blade, 0.03, true, function thistype.AltairGW_Blade_Loop)
            endif
        endmethod
    endstruct

    private struct AltairGW
        private static timer t_AltairGW = CreateTimer() // свой таймер 0.03 только для каста GW
        private static integer array m_AltairGW
        private static integer MUI_AltairGW = -1
        unit c
        real a // направление каста
        real r // время каста
        real dmg // урон одного меча
        integer k // номер вспышки заряда
        real shieldEnd // 06.12: щит KEY_SHIELD до этого r (каст + AltairGW_ShieldExtra)
        effect shieldFx
        boolean casting // каст GW ещё идёт (до залпа)

        static method AltairGW_Loop takes nothing returns nothing
            local thistype this
            local integer i = 0
            local integer n
            loop
                exitwhen i > MUI_AltairGW
                set this = m_AltairGW[i]
                set r = RoundReal(r + 0.03, 2)
                // 06.12: ЩИТ (KEY_SHIELD) до shieldEnd = каст + AltairGW_ShieldExtra; смерть / пропажа — снят сразу.
                if shieldEnd > 0.0 then
                    if r >= shieldEnd or not AltairAlive(c) then
                        set shieldEnd = 0.0
                        if GetUnitTypeId(c) != 0 then
                            call SaveInteger(hs, GetHandleId(c), KEY_SHIELD, 0)
                            call WUI_HeroProgress(c, AltairSW_ID, "Shield", 0.0, 0.0, true)
                        endif
                        call DestroyEffect(shieldFx)
                        set shieldFx = null
                    else
                        call WUI_HeroProgress(c, AltairSW_ID, "Shield", shieldEnd - r, shieldEnd, true)
                    endif
                endif
                if casting then
                    if AltairAlive(c) then
                        if AltairGW_IsInvul then
                            call DebugUnit(c)
                        else
                            call DebugUnit2(c)
                        endif
                        // ПОЯВЛЕНИЕ: AltairGW_Swords мечей веером через AltairGW_Spread градусов; висят до AltairGW_CastTime.
                        if r == AltairGW_AppearTime then // 0.21
                            set n = 0
                            loop
                                exitwhen n == AltairGW_Swords // 7
                                call AltairGW_Blade.AltairGW_Blade_Start(c, a + (n - (AltairGW_Swords - 1)*0.5)*AltairGW_Spread*bj_DEGTORAD, dmg, AltairGW_CastTime - AltairGW_AppearTime) // AltairGW_Spread = 9.5, висят 0.45
                                set n = n + 1
                            endloop
                        endif
                    endif
                    // ЗАЛП: на AltairGW_CastTime мечи сами вылетают все разом, каст окончен (или Altair умерла — мечи гаснут сами).
                    if r >= AltairGW_CastTime or not AltairAlive(c) then // 0.45
                        set casting = false
                        if GetUnitTypeId(c) != 0 then
                            call SetUnitTimeScale(c, 1.0)
                            if AltairGW_IsInvul then
                                call StopSpellUnit(c)
                            else
                                call StopSpellUnit2(c)
                            endif
                        endif
                    endif
                endif
                if not casting and shieldEnd <= 0.0 then
                    // КОНЕЦ: каст закончен и щит снят.
                    set c = null
                    set m_AltairGW[i] = m_AltairGW[MUI_AltairGW]
                    set MUI_AltairGW = MUI_AltairGW - 1
                    set i = i - 1
                    if MUI_AltairGW == -1 then
                        call PauseTimer(t_AltairGW)
                    endif
                    call this.destroy()
                endif
                set i = i + 1
            endloop
        endmethod

        // false = не хватает стаков.
        static method AltairGW_Start takes unit NewC, real NewX, real NewY returns boolean
            local AltairHero h = AltairHero.AltairHero_Get(NewC)
            local thistype this
            local integer lvl
            if not h.SpendStacks(AltairSW_Cost) then // AltairSW_Cost = 6
                call h.RefuseCast(AltairSW_ID, "Not enough sword stacks")
                return false
            endif
            set this = thistype.create()
            set MUI_AltairGW = MUI_AltairGW + 1
            set m_AltairGW[MUI_AltairGW] = this
            set c = NewC
            set r = 0.0
            set k = -1
            set casting = true
            set a = GAngle2(c, NewX, NewY)
            set lvl = GetUnitAbilityLevel(c, AltairSW_ID)
            set dmg = GetHeroInt(c, true)*(AltairGW_DamageIntBase + AltairGW_DamageIntStep*(lvl - 1)) + AltairGW_DamageStatic // за меч: Int x (0.35 + 0.15/ур.) + 25
            if AltairGW_IsInvul then
                call StartSpellUnit(c)
            else
                call StartSpellUnit2(c)
            endif
            // 06.12: щит на коротком касте (гасит урон, пробивается как Laxus T / Ricardo T), видно полоской.
            set shieldEnd = AltairGW_CastTime + AltairGW_ShieldExtra
            call SaveInteger(hs, GetHandleId(c), KEY_SHIELD, 1)
            call WUI_HeroProgress(c, AltairSW_ID, "Shield", shieldEnd, shieldEnd, true)
            set shieldFx = AddSpecialEffectTarget("Abilities\\Spells\\Human\\Defend\\DefendCaster.mdl", c, "origin")
            call SetUnitFacing(c, a*bj_RADTODEG)
            if GetRandomInt(1, 2) == 1 then
                call SetUnitAnimationByIndex(c, 6)
            else
                call SetUnitAnimationByIndex(c, 7)
            endif
            call SetUnitTimeScale(c, 0.75*0.51)
            call MakeSound("war3mapImported\\Hero_Altair_GW1")
            if MUI_AltairGW == 0 then
                call TimerStart(t_AltairGW, 0.03, true, function thistype.AltairGW_Loop)
            endif
            return true
        endmethod
    endstruct

    // ==================== SE: Spinning Swords ====================
    // КАК РАБОТАЕТ SE:
    //   AltairSE.AltairSE_Start  платит seCost стаков мечей (2 -> 4 -> 6, пока кольцо живо). Первое нажатие создаёт
    //                            кольцо сабель вокруг героя; каждое следующее, пока кольцо живо, «пересоздаёт» его:
    //                            +1 стак (до AltairSE_MaxStacks), урон сильнее, новые кольца на 3-м и 5-м стаках,
    //                            отсчёт времени снова с 0. На кнопке SE (TasChargeBox) — «1/6», «2/6»...
    //   AltairSE.AltairSE_Loop   кольцо следует за героем, каждые AltairSE_Period урон по AltairSE_Aoe,
    //                            полоска времени (WUI_HeroProgress); через AltairSE_Duration (3 с) без пересоздания — конец.
    private struct AltairSE
        private static integer array m_AltairSE
        private static integer MUI_AltairSE = -1
        unit c
        real r // прошло с последнего нажатия
        real rmax // AltairSE_Duration
        integer stacks // 1..6: сколько раз кольцо создано/пересоздано
        real dmg
        real tickTimer
        real basePeriod // период удара на 1 стаке по уровню: 0.75 .. 0.35
        real procWait // до следующего удара с он-хитом
        private effect array ring[3]
        private integer ringCount

        private method UpdateRings takes nothing returns nothing
            local real x = GetUnitX(c)
            local real y = GetUnitY(c)
            local real z = BlzGetUnitZ(c) + GetUnitFlyHeight(c) // на одной высоте с Altair (и в полёте)
            local integer i = 0
            local real height
            loop
                exitwhen i == ringCount
                if stacks >= 5 then
                    if i == 0 then
                        set height = 70.0
                    elseif i == 1 then
                        set height = 135.0
                    else
                        set height = 180.0
                    endif
                elseif stacks >= 3 then
                    if i == 0 then
                        set height = 140.0
                    else
                        set height = 85.0
                    endif
                else
                    set height = 100.0
                endif
                if ring[i] == null then
                    if i == 0 then
                        set ring[i] = EffectSpawn("war3mapImported\\wos_Moon_texiao_jundaoluopan_02.mdl", x, y, 0.0, AltairSE_SpinSpeed, AltairSE_Radius/857.0, height) // AltairSE_SpinSpeed = 0.6
                    else
                        // Доп. кольца (3-й и 5-й стак): зеркальная модель _alt крутится в другую сторону, на 15% меньше.
                        set ring[i] = EffectSpawn("war3mapImported\\wos_Moon_texiao_jundaoluopan_02_alt.mdx", x, y, i*AltairSE_RingYawStep, AltairSE_SpinSpeed, AltairSE_Radius/857.0*AltairSE_ExtraRingScale, height) // 0.85
                    endif
                endif
                call BlzSetSpecialEffectPosition(ring[i], x, y, z + height)
                set i = i + 1
            endloop
        endmethod

        private method ClearRings takes nothing returns nothing
            local integer i = 0
            loop
                exitwhen i == ringCount
                call BlzPlaySpecialEffect(ring[i], ANIM_TYPE_DEATH)
                call ColorEffDummy3(ring[i], 0.3, 255, 255, 255, 0.2)
                set ring[i] = null
                set i = i + 1
            endloop
            set ringCount = 0
        endmethod

        static method AltairSE_Loop takes nothing returns nothing
            local thistype this
            local integer i = 0
            local AltairHero h
            local unit u
            local real period
            local boolean proc = false
            loop
                exitwhen i > MUI_AltairSE
                set this = m_AltairSE[i]
                // Пока Altair на паузе (свой каст, стан) — время кольца стоит: оно продлевается.
                if not IsUnitPaused(c) and GetUnitAbilityLevel(c, 'BSTN') == 0 and GetUnitAbilityLevel(c, 'BPSE') == 0 then
                    set r = r + 0.03
                endif
                if r < rmax and AltairAlive(c) then
                    // Кольцо держится на герое; полоска показывает, сколько осталось до конца.
                    call UpdateRings()
                    call WUI_HeroProgressText(c, AltairSE_ID, "Spinning Swords", rmax - r, rmax, true, R2SW(rmax - r, 1, 1)) // текст секунд каждый тик
                    // УРОН каждые period: интервал сокращается за каждый стак после первого; сила растёт со стаками.
                    set period = basePeriod*(1.0 - AltairSE_PeriodCut*(stacks - 1))
                    set procWait = procWait - 0.03
                    set tickTimer = tickTimer + 0.03
                    if tickTimer >= period then
                        set tickTimer = tickTimer - period
                        set proc = procWait <= 0.0
                        if proc then
                            set procWait = AltairSE_OnHitCd
                        endif
                        call GroupEnumUnitsInRange(AltairGroup, GetUnitX(c), GetUnitY(c), AltairSE_Aoe, NoDecor_Cond) // AltairSE_Aoe = 300
                        loop
                            set u = FirstOfGroup(AltairGroup)
                            exitwhen u == null
                            call GroupRemoveUnit(AltairGroup, u)
                            if SpellBool(u) and IsUnitEnemy(u, GetOwningPlayer(c)) then
                                call DamageSource(AltairSE_ID)
                                if proc then
                                    call dmgphys(c, u, dmg*(1.0 + AltairSE_PowerStep*(stacks - 1)) + GearAttackOnHit(c, u, GetAttack(c)*AltairSE_OnHitAtk)) // он-хит 0.5 атаки
                                else
                                    call dmgphys(c, u, dmg*(1.0 + AltairSE_PowerStep*(stacks - 1)))
                                endif
                                call DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\Other\\Stampede\\StampedeMissileDeath.mdl", u, "chest"))
                            endif
                        endloop
                        call DecorRemove(c, GetUnitX(c), GetUnitY(c), AltairSE_Aoe, AltairSE_Decor) // AltairSE_Aoe = 300, AltairSE_Decor = 30
                        call VisionTimed(GetOwningPlayer(c), GetUnitX(c), GetUnitY(c), AltairSE_Aoe*1.6, 0.5)
                    endif
                else
                    // КОНЕЦ: кольцо гаснет, стаки и цена сброшены, счётчик и полоска убраны.
                    call ClearRings()
                    call TasAbilityChargeBox_SetValue(c, AltairSE_ID, "")
                    call WUI_HeroProgress(c, AltairSE_ID, "Spinning Swords", 0.0, 0.0, true)
                    set h = AltairHero.AltairHero_Get(c)
                    if h != 0 then
                        set h.seCost = AltairSE_Cost // 2
                    endif
                    call RemoveSavedInteger(AltairTable, GetHandleId(c), 5)
                    set c = null
                    set m_AltairSE[i] = m_AltairSE[MUI_AltairSE]
                    set MUI_AltairSE = MUI_AltairSE - 1
                    set i = i - 1
                    if MUI_AltairSE == -1 then
                        call AltairTick_Off(13)
                    endif
                    call this.destroy()
                endif
                set i = i + 1
            endloop
            set u = null
        endmethod

        // false = не хватает стаков мечей.
        static method AltairSE_Start takes unit NewC returns boolean
            local AltairHero h = AltairHero.AltairHero_Get(NewC)
            local thistype this = LoadInteger(AltairTable, GetHandleId(NewC), 5)
            local integer lvl = IMaxBJ(1, GetUnitAbilityLevel(NewC, AltairSE_ID))
            local integer cost = h.seCost // 2 -> 4 -> 6
            local integer pid
            if not h.SpendStacks(cost) then
                call h.RefuseCast(AltairSE_ID, "Not enough sword stacks")
                return false
            endif
            if this == 0 then
                // Первое нажатие: новое кольцо (радиус AltairSE_Radius = 260; модель 857 при scale 1).
                set this = thistype.create()
                set MUI_AltairSE = MUI_AltairSE + 1
                set m_AltairSE[MUI_AltairSE] = this
                set c = NewC
                set stacks = 0
                set ringCount = 0
                set tickTimer = 0.0
                set procWait = 0.0
                call SaveInteger(AltairTable, GetHandleId(c), 5, this)
                if MUI_AltairSE == 0 then
                    call AltairTick_On(13)
                endif
            endif
            // Создание / пересоздание: +1 стак, отсчёт с 0, анимация кольца быстрее.
            set stacks = IMinBJ(AltairSE_MaxStacks, stacks + 1) // AltairSE_MaxStacks = 6
            set r = 0.0
            set rmax = AltairSE_Duration // 6
            set dmg = GetHeroInt(c, true)*(AltairSE_DamageIntBase + AltairSE_DamageIntStep*(lvl - 1)) + GetAttack(c)*AltairSE_DamageAtk // Int x (0.7 + 0.05/ур.)
            set basePeriod = AltairSE_Period + AltairSE_PeriodStep*(lvl - 1) // 0.75 / 0.65 / 0.55 / 0.45 / 0.35
            if stacks == 1 then
                set tickTimer = basePeriod // новое кольцо: первый удар сразу
            endif
            set ringCount = (stacks + 1)/2
            call UpdateRings()
            call TasAbilityChargeBox_SetValue(c, AltairSE_ID, I2S(stacks) + "/" + I2S(AltairSE_MaxStacks)) // «1/6», «2/6»...
            call ColorEffDummy3(EffectSpawnScale("war3mapImported\\wos_whitering.mdx", GetUnitX(c), GetUnitY(c), 0.0, 1.0, 0.5, 10.0, 0.2, 0.5, AltairSE_Aoe/110.0), 0.25, 255, 255, 255, 0.35) // AltairSE_Aoe = 300
            // Озвучка SE: строго по очереди GE1 / GE2, не чаще раза в 5 с (общий КД с E).
            if AltairE_VoiceReady(c) then
                set pid = GetPlayerId(GetOwningPlayer(c))
                set AltairE_VoiceTurn[pid] = 1 - AltairE_VoiceTurn[pid]
                call MakeSound("war3mapImported\\Hero_Altair_GE" + I2S(2 - AltairE_VoiceTurn[pid]))
            endif
            // Следующее пересоздание дороже.
            set h.seCost = IMinBJ(AltairSE_CostMax, cost + AltairSE_CostStep)
            return true
        endmethod
    endstruct

    // ==================== SR: Shield of Swords ====================
    // КАК РАБОТАЕТ SR:
    //   AltairSR.AltairSR_Start  платит AltairSR_Cost стаков; Altair на паузе (StartSpellUnit, Avul) и неуязвима
    //                            (KEY_INVUL: DmgSys блокирует удары); перед ней в сторону каста встаёт вертикальное
    //                            колесо сабель (jundaoluopan_02, pitch -90): проявляется за 0.3 с, выходит из неё
    //                            на AltairSR_Front (165) и там стоит.
    //   AltairSR.AltairSR_Loop   каждые AltairSR_Period небольшой урон врагам перед Altair (AltairSR_Aoe);
    //                            полоска времени; конец через AltairSR_Duration (2 с), при смерти или по клавише S.
    //   Отмена по S (как Tomioka F): AltairSR_OnStopKey — своя клавиша S (работает и в TEST),
    //   в MAIN тот же флаг «esc» ставит ButtonPressed.j, пока KEY_INVUL == 1.
    private struct AltairSR
        private static integer array m_AltairSR
        private static integer MUI_AltairSR = -1
        unit c
        real r // прошло с каста
        real rmax // AltairSR_Duration
        real a // направление щита
        real tickTimer
        real dmg
        real procWait // до следующего удара с он-хитом (AltairSR_OnHitCd)
        boolean cancel // нажата S
        effect e // колесо сабель
        real offset // текущее расстояние колеса от Altair
        boolean slowed // анимация уже замедлена

        static method AltairSR_Loop takes nothing returns nothing
            local thistype this
            local integer i = 0
            local real x
            local real y
            local unit u
            local boolean proc = false
            loop
                exitwhen i > MUI_AltairSR
                set this = m_AltairSR[i]
                set r = r + 0.03
                if r < rmax and AltairAlive(c) and not cancel and LoadInteger(hs, GetHandleId(c), AltairSR_EscKey) == 0 then
                    call WUI_HeroProgress(c, AltairSR_ID, "Shield of Swords", rmax - r, rmax, true)
                    // АНИМАЦИЯ: через AltairSR_AnimSlowAt (0.75 с) поза почти замирает — скорость AltairSR_AnimSlowScale (5%).
                    if not slowed and r >= AltairSR_AnimSlowAt then
                        set slowed = true
                        call SetUnitTimeScale(c, AltairSR_AnimSlowScale)
                    endif
                    // ДВИЖЕНИЕ: колесо выходит из Altair на AltairSR_Front за AltairSR_SlideTime и дальше стоит.
                    set offset = AltairSR_Front*RMinBJ(1.0, r/AltairSR_SlideTime) // 165 за 1 с
                    call BlzSetSpecialEffectPosition(e, GetUnitX(c) + offset*Cos(a), GetUnitY(c) + offset*Sin(a), BlzGetUnitZ(c) + AltairSR_WheelHeight) // AltairSR_WheelHeight = 250
                    // УРОН перед Altair каждые AltairSR_Period.
                    set tickTimer = tickTimer + 0.03
                    set procWait = procWait - 0.03
                    if tickTimer >= AltairSR_Period then // AltairSR_Period = 0.3
                        set tickTimer = tickTimer - AltairSR_Period
                        set proc = procWait <= 0.0
                        if proc then
                            set procWait = AltairSR_OnHitCd // 0.5
                        endif
                        // Зона урона: от мечей колеса (offset + AltairSR_Aoe) до AltairSR_AoeBack за спиной Altair.
                        set x = GetUnitX(c) + (offset + AltairSR_Aoe - AltairSR_AoeBack)*0.5*Cos(a)
                        set y = GetUnitY(c) + (offset + AltairSR_Aoe - AltairSR_AoeBack)*0.5*Sin(a)
                        // Воздух под Altair: kuosan3, 50% прозрачности, масштаб 0.75.
                        call DestroyEffect(EffectSpawnColor("war3mapImported\\wos_BY_Wood_Eff_Ord_YeYe_Wid_KuoSan_3.mdx", GetUnitX(c), GetUnitY(c), GetRandomReal(0.0, 359.0), 1, 1.75, 1.0, 255, 255, 255, 128))
                        // Вертикальный порыв ветра на высоте мечей колеса.
                        call ColorEffDummy3(EffectSpawn("war3mapImported\\wos_BY_Wood_Eff_Ord_YeYe_Wid_KuoSan_1.mdx", GetUnitX(c) + offset*Cos(a), GetUnitY(c) + offset*Sin(a), a*bj_RADTODEG, 1.25, 3.2, AltairSR_WheelHeight), 0.0, 155, 155, 155, 0.3)
                        call DecorRemove(c, x, y, (offset + AltairSR_Aoe + AltairSR_AoeBack)*0.5, AltairSR_Decor) // AltairSR_Decor = 20
                        call VisionTimed(GetOwningPlayer(c), x, y, 600.0, 0.5)
                        call GroupEnumUnitsInRange(AltairGroup, x, y, (offset + AltairSR_Aoe + AltairSR_AoeBack)*0.75, NoDecor_Cond) // на 165: радиус ~143
                        loop
                            set u = FirstOfGroup(AltairGroup)
                            exitwhen u == null
                            call GroupRemoveUnit(AltairGroup, u)
                            if SpellBool(u) and IsUnitEnemy(u, GetOwningPlayer(c)) then
                                call DamageSource(AltairSR_ID)
                                if proc then
                                    call dmgphys(c, u, dmg + GearAttackOnHit(c, u, GetAttack(c)*AltairSR_OnHitAtk)) // он-хит 0.5 атаки
                                else
                                    call dmgphys(c, u, dmg)
                                endif
                                call DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\Other\\Stampede\\StampedeMissileDeath.mdl", u, "chest"))
                            endif
                        endloop
                    endif
                else
                    // КОНЕЦ (время / смерть / S): колесо гаснет, неуязвимость и пауза сняты.
                    call BlzPlaySpecialEffect(e, ANIM_TYPE_DEATH)
                    call ColorEffDummy3(e, 0.3, 255, 255, 255, 0.2)
                    set e = null
                    call SaveInteger(hs, GetHandleId(c), KEY_INVUL, 0)
                    call SaveInteger(hs, GetHandleId(c), AltairSR_EscKey, 0)
                    call SetUnitTimeScale(c, 1.0) // скорость анимации восстановлена
                    call StopSpellUnit(c)
                    call WUI_HeroProgress(c, AltairSR_ID, "Shield of Swords (S - cancel)", 0.0, 0.0, true)
                    call RemoveSavedInteger(AltairTable, GetHandleId(c), 6)
                    set c = null
                    set m_AltairSR[i] = m_AltairSR[MUI_AltairSR]
                    set MUI_AltairSR = MUI_AltairSR - 1
                    set i = i - 1
                    if MUI_AltairSR == -1 then
                        call AltairTick_Off(14)
                    endif
                    call this.destroy()
                endif
                set i = i + 1
            endloop
            set u = null
        endmethod

        // Клавиша S игрока: его активный SR заканчивается на следующем тике.
        static method AltairSR_OnStopKey takes nothing returns nothing
            local integer i = 0
            local thistype this
            loop
                exitwhen i > MUI_AltairSR
                set this = m_AltairSR[i]
                if GetOwningPlayer(c) == GetTriggerPlayer() then
                    set cancel = true
                endif
                set i = i + 1
            endloop
        endmethod

        // false = не хватает стаков (или щит уже стоит — тогда каст не засчитан).
        static method AltairSR_Start takes unit NewC, real NewX, real NewY returns boolean
            local AltairHero h = AltairHero.AltairHero_Get(NewC)
            local thistype this = LoadInteger(AltairTable, GetHandleId(NewC), 6)
            if this != 0 then
                return false
            endif
            if not h.SpendStacks(AltairSR_Cost) then // AltairSR_Cost = 8
                call h.RefuseCast(AltairSR_ID, "Not enough sword stacks")
                return false
            endif
            set this = thistype.create()
            set MUI_AltairSR = MUI_AltairSR + 1
            set m_AltairSR[MUI_AltairSR] = this
            set c = NewC
            set r = 0.0
            set rmax = AltairSR_Duration // 2
            set a = GAngle2(c, NewX, NewY)
            set tickTimer = AltairSR_Period // 0.3: первый удар сразу
            set procWait = 0.0
            set cancel = false
            set slowed = false
            set dmg = (GetHeroInt(c, true)*AltairSR_DamageInt + GetAttack(c)*AltairSR_DamageAtk)*AltairSR_Period // Int x 1 в секунду -> x 0.3 за удар
            call StartSpellUnit(c) // пауза + неуязвимость (Avul)
            call SaveInteger(hs, GetHandleId(c), AltairSR_EscKey, 0)
            call SaveInteger(hs, GetHandleId(c), KEY_INVUL, 1) // неуязвима, пока стоит щит
            call SetUnitFacing(c, a*bj_RADTODEG)
            call SetUnitAnimationByIndex(c, AltairSR_Anim) // AltairSR_Anim = 6
            // Колесо: горизонтальное кольцо, pitch -90 = стоймя, плоскостью к направлению каста.
            // Колесо рождается в Altair (offset 0) и проявляется за AltairSR_FadeTime (0.3 с), выезжая вперёд.
            set offset = 0.0
            set e = EffectSpawn3("war3mapImported\\wos_Moon_texiao_jundaoluopan_02.mdl", GetUnitX(c), GetUnitY(c), a*bj_RADTODEG, AltairSR_SpinScale, AltairSR_Radius/915, AltairSR_WheelHeight, -90.0) // AltairSR_SpinScale = 1.5, AltairSR_Radius = 291, AltairSR_WheelHeight = 250
            call ColorEffDummy4(e, 0.0, 255, 255, 255, AltairSR_FadeTime)
            call ColorEffDummy3(EffectSpawnScale("war3mapImported\\wos_whitering.mdx", GetUnitX(c), GetUnitY(c), 0.0, 1.0, 0.5, 10.0, 0.2, 0.5, 2.0), 0.25, 255, 255, 255, 0.35)
            call MakeSound("war3mapImported\\Hero_Altair_GR" + I2S(GetRandomInt(1, 2)))
            call SaveInteger(AltairTable, GetHandleId(c), 6, this)
            if MUI_AltairSR == 0 then
                call AltairTick_On(14)
            endif
            return true
        endmethod

        private static method onInit takes nothing returns nothing
            call TriggerAddAction(AltairSR_KeyTrigger, function thistype.AltairSR_OnStopKey)
        endmethod
    endstruct

    // ==================== ST: Rain of Swords ====================
    // КАК РАБОТАЕТ ST:
    //   AltairST.AltairST_Start  каст НА ТОЧКУ. Платит AltairST_Cost стаков, Altair неуязвима (StartSpellUnit), плавно
    //                            взмывает до AltairST_Height (800) за AltairST_RiseTime, анимация AltairST_Anim (15) x 0.8,
    //                            на origin — Windwalk Blue Soul (AltairST_SoulModel) со скоростью анимации 0.6.
    //   AltairST.AltairST_Loop   0..AltairST_FlyTime (0.6 с): плавно (smoothstep) летит к точке каста; дождь и урон
    //                            уже идут — это ДОП. урон, область растёт с AltairST_GrowFrom (500) до AltairST_Aoe (850)
    //                            за AltairST_GrowTime (0.6 с). Затем ОСНОВНОЙ дождь AltairST_Duration (3 с) над точкой.
    //                            Держит высоту 800 +- AltairST_HeightWave; раз в AltairST_DamagePeriod (0.2 с)
    //                            бьёт всех врагов в текущей области вокруг Altair;
    //                            каждый тик роняет саблю с высоты Altair + 500 (AltairSTSword, только визуал);
    //                            раз в 1 с ломает декор; конец (полёт + 3 с) или смерть — посадка.
    //   AltairSTSword.AltairSTSword_Loop  сабля с Blue Soul на верху падает с AltairST_SwordStartZ (1000)
    //                            до земли за AltairST_FallTime (0.3 с), торчит AltairST_SwordHold и гаснет. Урона нет.

    // Одна падающая сабля ST (визуал). Модель jundaozhouyu_01_danti сама умеет падать только с 700 x scale,
    // поэтому её анимация заморожена на кадре «воткнута» (время 0.4, скорость 0), а падение ведёт код.
    private struct AltairSTSword
        private static integer array m_AltairSTSword
        private static integer MUI_AltairSTSword = -1
        private static integer soundCount = 0
        effect e // сабля
        effect soul // Blue Soul на верху сабли
        real x
        real y
        real groundZ
        real startZ // высота появления: Altair + AltairST_SwordStartZ
        real r // прошло с появления

        static method AltairSTSword_Loop takes nothing returns nothing
            local thistype this
            local integer i = 0
            local real z
            loop
                exitwhen i > MUI_AltairSTSword
                set this = m_AltairSTSword[i]
                set r = r + 0.03
                if r < AltairST_FallTime then // AltairST_FallTime = 0.3
                    // ПАДЕНИЕ: с высоты Altair + 500 до земли равномерно.
                    set z = groundZ + (startZ - groundZ)*(1.0 - r/AltairST_FallTime)
                    call BlzSetSpecialEffectZ(e, z)
                    call BlzSetSpecialEffectZ(soul, z + AltairST_SoulTop) // AltairST_SoulTop = 140
                else
                    // УДАР О ЗЕМЛЮ: только визуал, урон наносит AltairST по площади.
                    call BlzSetSpecialEffectZ(e, groundZ)
                    call DestroyEffect(soul)
                    set soul = null
                    //call DestroyEffect(EffectSpawn("war3mapImported\\wos_az_jingzi_jiansheng01_e1_l2.mdl", x, y, GetRandomReal(0.0, 359.0), 1.5, 0.6, 5.0))
                    if GetRandomInt(1, 3) == 1 then
                        call DestroyEffect(EffectSpawn("war3mapImported\\wos_YC_BlackRockCrack.mdl", x, y, GetRandomReal(0.0, 359.0), 1.35, 1.25, 1.0))
                        //call DestroyEffect(EffectSpawn("war3mapImported\\wos_dustbrown.mdl", x, y, GetRandomReal(0.0, 359.0), 1.5, 0.6, 0.0))
                    endif
                    call ColorEffDummy3(e, AltairST_SwordHold, 255, 255, 255, 0.2) // AltairST_SwordHold = 0.4
                    set soundCount = soundCount + 1
                    if soundCount >= AltairST_SoundEvery then // AltairST_SoundEvery = 3: ~11 звуков в секунду (пул ограничит наложение)
                        set soundCount = 0
                        call MakeSoundVolume("war3mapImported\\Hero_Raiden_T_Atk3", AltairST_SoundVolume) // AltairST_SoundVolume = 80
                    endif
                    set e = null
                    set m_AltairSTSword[i] = m_AltairSTSword[MUI_AltairSTSword]
                    set MUI_AltairSTSword = MUI_AltairSTSword - 1
                    set i = i - 1
                    if MUI_AltairSTSword == -1 then
                        call AltairTick_Off(15)
                    endif
                    call this.destroy()
                endif
                set i = i + 1
            endloop
        endmethod

        // Сабля появляется на высоте NewZ (Altair + 500) над случайной точкой круга (равномерно по площади) остриём вниз.
        static method AltairSTSword_Drop takes real centerX, real centerY, real radius, real NewZ returns nothing
            local thistype this = thistype.create()
            local real distance = radius*SquareRoot(GetRandomReal(0.0, 1.0)) // текущая область дождя (до AltairST_Aoe = 850)
            local real angle = GetRandomReal(0.0, 2.0*bj_PI)
            set MUI_AltairSTSword = MUI_AltairSTSword + 1
            set m_AltairSTSword[MUI_AltairSTSword] = this
            set x = centerX + distance*Cos(angle)
            set y = centerY + distance*Sin(angle)
            set groundZ = AltairGroundZ(x, y)
            set startZ = RMaxBJ(groundZ, NewZ)
            set r = 0.0
            set e = AddSpecialEffect("war3mapImported\\wos_Moon_texiao_jundaozhouyu_01_danti.mdl", x, y)
            call BlzSetSpecialEffectScale(e, AltairST_SwordScale) // AltairST_SwordScale = 3
            call BlzSetSpecialEffectYaw(e, GetRandomReal(0.0, 2.0*bj_PI))
            call BlzSetSpecialEffectTime(e, 0.4) // кадр «сабля внизу», дальше двигаем сами
            call BlzSetSpecialEffectTimeScale(e, 0.0)
            call BlzSetSpecialEffectZ(e, startZ)
            set soul = AddSpecialEffect("war3mapImported\\wos_AltairF_BlueSoul.mdx", x, y)
            call BlzSetSpecialEffectScale(soul, AltairST_SoulScale) // AltairST_SoulScale = 0.7
            call BlzSetSpecialEffectZ(soul, startZ + AltairST_SoulTop)
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_Opdef (571)2.mdl", x, y, GetRandomReal(0.0, 359.0), 1.35, 1, startZ + AltairST_SoulTop))
            if MUI_AltairSTSword == 0 then
                call AltairTick_On(15)
            endif
        endmethod
    endstruct

    private struct AltairST
        private static integer array m_AltairST
        private static integer MUI_AltairST = -1
        unit c
        real x // центр дождя = где Altair сейчас
        real y
        real sx // откуда взлетела
        real sy
        real tx // точка каста
        real ty
        real r // прошло с каста
        real rmax // AltairST_FlyTime + AltairST_Duration
        real dmg // урон В СЕКУНДУ; удар площадью = dmg x (время с прошлого удара) — сумма точная
        real damageTimer
        real dealtR // r прошлого удара
        real procWait // до следующего удара с он-хитом
        real spawnTimer // накопитель до следующей сабли
        real decorTimer
        real aoe // текущая область дождя: 500 -> 850
        real damageAoe // текущий радиус урона: 500 -> 850
        effect e // круг на земле
        effect soul // Windwalk Blue Soul на origin

        // УРОН: все враги в текущем радиусе damageAoe вокруг Altair.
        private method DamageAround takes real amount returns nothing
            local unit u
            local boolean proc = procWait <= 0.0
            if proc then
                set procWait = AltairST_OnHitCd // 0.5
            endif
            call GroupEnumUnitsInRange(AltairGroup, GetUnitX(c), GetUnitY(c), damageAoe, NoDecor_Cond) // до AltairST_DamageAoe = 850
            loop
                set u = FirstOfGroup(AltairGroup)
                exitwhen u == null
                call GroupRemoveUnit(AltairGroup, u)
                if SpellBool(u) and IsUnitEnemy(u, GetOwningPlayer(c)) then
                    call DamageSource(AltairST_ID)
                    if proc then
                        call dmgphys(c, u, amount + GearAttackOnHit(c, u, GetAttack(c)*AltairST_OnHitAtk)) // он-хит 0.5 атаки
                    else
                        call dmgphys(c, u, amount)
                    endif
                    call DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\Other\\Stampede\\StampedeMissileDeath.mdl", u, "chest"))
                endif
            endloop
            set u = null
        endmethod

        static method AltairST_Loop takes nothing returns nothing
            local thistype this
            local integer i = 0
            local real k
            local real nx
            local real ny
            loop
                exitwhen i > MUI_AltairST
                set this = m_AltairST[i]
                if AltairAlive(c) and r < rmax then
                    set r = RoundReal(r + 0.03, 2)
                    // ПОЛЁТ К ТОЧКЕ за AltairST_FlyTime (0.6 с): плавный старт и плавное торможение (smoothstep).
                    if r <= AltairST_FlyTime then
                        set k = r/AltairST_FlyTime
                        set k = k*k*(3.0 - 2.0*k)
                        set nx = sx + (tx - sx)*k
                        set ny = sy + (ty - sy)*k
                        if PathableCheck(nx, ny) then
                            call SetUnitX(c, nx)
                            call SetUnitY(c, ny)
                        endif
                    endif
                    set x = GetUnitX(c)
                    set y = GetUnitY(c)
                    // ОБЛАСТЬ растёт 500 -> 850 за AltairST_GrowTime (0.6 с), пока летит (это доп. урон).
                    set k = RMinBJ(1.0, r/AltairST_GrowTime)
                    set aoe = AltairST_GrowFrom + (AltairST_Aoe - AltairST_GrowFrom)*k // 500 -> 850
                    set damageAoe = AltairST_GrowFrom + (AltairST_DamageAoe - AltairST_GrowFrom)*k // 500 -> 850
                    // ВЫСОТА 800 +- 25 (лёгкое покачивание, период 1.5 с).
                    if r < AltairST_RiseTime then
                        // ВЗЛЁТ: плавно (smoothstep) с земли до 800 за AltairST_RiseTime (0.6 с).
                        set k = r/AltairST_RiseTime
                        call SetFly(c, AltairST_Height*k*k*(3.0 - 2.0*k)) // AltairST_Height = 800
                    else
                        call SetFly(c, AltairST_Height + AltairST_HeightWave*Sin((r - AltairST_RiseTime)*4.19)) // AltairST_Height = 800, AltairST_HeightWave = 25
                    endif
                    // DPS раз в 0.2 с.
                    set damageTimer = damageTimer + 0.03
                    set procWait = procWait - 0.03
                    if damageTimer >= AltairST_DamagePeriod then // AltairST_DamagePeriod = 0.2
                        set damageTimer = damageTimer - AltairST_DamagePeriod
                        call this.DamageAround(dmg*(r - dealtR)) // Int x 4 x прошедшее время
                        set dealtR = r
                    endif
                    // ДЕКОР раз в 1 с по всему кругу.
                    set decorTimer = decorTimer + 0.03
                    if decorTimer >= 1.0 then
                        set decorTimer = decorTimer - 1.0
                        call DecorRemove(c, x, y, aoe, AltairST_Decor) // до AltairST_Aoe = 850, AltairST_Decor = 50
                        call VisionTimed(GetOwningPlayer(c), x, y, aoe*1.4, 1.2)
                    endif
                    // САБЛИ каждые AltairST_SpawnPeriod (0.03 = каждый тик, ~33 в секунду), только визуал.
                    set spawnTimer = spawnTimer + 0.03
                    loop
                        exitwhen spawnTimer < AltairST_SpawnPeriod // AltairST_SpawnPeriod = 0.03
                        set spawnTimer = spawnTimer - AltairST_SpawnPeriod
                        call AltairSTSword.AltairSTSword_Drop(x, y, aoe, BlzGetUnitZ(c) + GetUnitFlyHeight(c) + AltairST_SwordStartZ) // Altair + 500
                    endloop
                    call WUI_HeroProgress(c, AltairST_ID, "Rain of Swords", rmax - r, rmax, true)
                else
                    // Остаток урона до конца дождя (сумма за 3 с в точке — ровно Int x 12).
                    if AltairAlive(c) and rmax > dealtR + 0.001 then
                        call this.DamageAround(dmg*(rmax - dealtR))
                        set dealtR = rmax
                    endif
                    // КОНЕЦ: посадка (на проходимое место), скорость анимации и неуязвимость возвращаются.
                    call SetFly(c, 0.0)
                    call SetUnitPosition(c, GetUnitX(c), GetUnitY(c))
                    call SetUnitTimeScale(c, 1.0)
                    call StopSpellUnit(c)
                    call DestroyEffect(soul)
                    set soul = null
                   // call ColorEffDummy3(e, 0.0, 255, 255, 255, 0.3)
                  //  set e = null
                    // Белое кольцо (wos_whitering) в конце убрано 15.11 по просьбе.
                    call WUI_HeroProgress(c, AltairST_ID, "Rain of Swords", 0.0, 0.0, true)
                    call RemoveSavedInteger(AltairTable, GetHandleId(c), 7)
                    set c = null
                    set m_AltairST[i] = m_AltairST[MUI_AltairST]
                    set MUI_AltairST = MUI_AltairST - 1
                    set i = i - 1
                    if MUI_AltairST == -1 then
                        call AltairTick_Off(16)
                    endif
                    call this.destroy()
                endif
                set i = i + 1
            endloop
        endmethod

        // false = не хватает стаков (или дождь уже идёт — тогда каст не засчитан).
        static method AltairST_Start takes unit NewC, real NewX, real NewY returns boolean
            local AltairHero h = AltairHero.AltairHero_Get(NewC)
            local thistype this = LoadInteger(AltairTable, GetHandleId(NewC), 7)
            if this != 0 then
                return false
            endif
            if not h.SpendStacks(AltairST_Cost) then // AltairST_Cost = 30
                call h.RefuseCast(AltairST_ID, "Not enough sword stacks")
                return false
            endif
            call MakeSound("war3mapImported\\Hero_Altair_GT" + I2S(GetRandomInt(1, 2)))
            set this = thistype.create()
            set MUI_AltairST = MUI_AltairST + 1
            set m_AltairST[MUI_AltairST] = this
            set c = NewC
            set x = GetUnitX(c)
            set y = GetUnitY(c)
            set sx = x
            set sy = y
            set tx = NewX
            set ty = NewY
            set r = 0.0
            set rmax = AltairST_FlyTime + AltairST_Duration // 0.6 полёт (доп. урон) + 3 основной дождь
            set aoe = AltairST_GrowFrom // 500
            set damageAoe = AltairST_GrowFrom
            set dmg = GetHeroInt(c, true)*AltairST_DamageInt + GetAttack(c)*AltairST_DamageAtk // Int x 4 в секунду
            set damageTimer = 0.0
            set dealtR = 0.0
            set procWait = 0.0
            set spawnTimer = 0.0
            set decorTimer = 1.0 // декор ломается на первом тике
           // set e = EffectSpawn("war3mapImported\\wos_yc_bluemorphcircle2.mdl", x, y, 0.0, 1.0, AltairST_Aoe/150.0, 5.0) // AltairST_Aoe = 700
            call StartSpellUnit(c) // неуязвимость на время дождя
            // ВЗЛЁТ: вспышка на земле, дальше Altair плавно взмывает (AltairST_Loop, AltairST_RiseTime).
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_blackblink.mdx", x, y, 0.0, 1.0, 1.2, 0.0))
            call SetUnitAnimationByIndex(c, AltairST_Anim) // AltairST_Anim = 15
            call SetUnitTimeScale(c, AltairST_AnimSpeed) // AltairST_AnimSpeed = 0.8
            call SetUnitFacing(c, GAngle2(c, tx, ty)*bj_RADTODEG)
            set soul = AddSpecialEffectTarget(AltairST_SoulModel, c, "origin")
            call BlzSetSpecialEffectTimeScale(soul, AltairST_SoulAnimSpeed) // 0.6
            //call EffectSpawn2("war3mapImported\\wos_Altair4.mdx", x, y, 0.0, 1.0, AltairST_Aoe/550.0, 0.0, 2.5) // AltairST_Aoe = 700
            call SaveInteger(AltairTable, GetHandleId(c), 7, this)
            if MUI_AltairST == 0 then
                call AltairTick_On(16)
            endif
            return true
        endmethod
    endstruct

    // ==================== SF: Endless Swords ====================
    // КАК РАБОТАЕТ SF:
    //   AltairSF.AltairSF_Start  тоггл 4 мечей-охранников (AltairHero.SetSwordGuard, вращает AltairHero_Loop).
    //   Пока включён: входящие атаки x AltairSF_AttackTaken, каждая стоит AltairSF_AttackCost стаков (Altair_IncomingDamage).
    //   Пассив: +1 стак раз в AltairSF_StackPeriod (AltairHero_Loop), +AltairSF_DeathStacks за смерть любого героя.
    private struct AltairSF
        static method AltairSF_Start takes unit NewC returns boolean
            local AltairHero h = AltairHero.AltairHero_Get(NewC)
            if not h.swordToggle and h.stacks < AltairSF_AttackCost then // AltairSF_AttackCost = 2
                call h.RefuseCast(AltairSF_ID, "Not enough sword stacks")
                return false
            endif
            call h.SetSwordGuard(not h.swordToggle)
            if h.swordToggle then
                call MakeSound("war3mapImported\\Hero_Altair_GF1")
            endif
            return true
        endmethod
    endstruct

    // ==================== ТИК ГЕРОЯ: что выполняется каждые 0.03 с ====================
    // Каждая способность — только пока она активна (AltairTick_Active[k]).
    private struct AltairTick_Loop extends array
        static method Loop takes nothing returns nothing
            if AltairTick_Active[0] then
                call AltairSword.AltairSword_Loop()
            endif
            if AltairTick_Active[1] then
                call AltairQBullet.AltairQBullet_Loop()
            endif
            if AltairTick_Active[2] then
                call AltairQ.AltairQ_Loop()
            endif
            if AltairTick_Active[3] then
                call AltairW.AltairW_Loop()
            endif
            if AltairTick_Active[5] then
                call AltairE.AltairE_Loop()
            endif
            if AltairTick_Active[6] then
                call AltairRVolley.AltairRVolley_Loop()
            endif
            if AltairTick_Active[7] then
                call AltairRCopy.AltairRCopy_Loop()
            endif
            if AltairTick_Active[8] then
                call AltairR.AltairR_Loop()
            endif
            if AltairTick_Active[9] then
                call AltairT.AltairT_Loop()
            endif
            if AltairTick_Active[10] then
                call AltairF.AltairF_Loop()
            endif
            if AltairTick_Active[12] then
                call AltairSQ.AltairSQ_Loop()
            endif
            if AltairTick_Active[13] then
                call AltairSE.AltairSE_Loop()
            endif
            if AltairTick_Active[14] then
                call AltairSR.AltairSR_Loop()
            endif
            if AltairTick_Active[15] then
                call AltairSTSword.AltairSTSword_Loop()
            endif
            if AltairTick_Active[16] then
                call AltairST.AltairST_Loop()
            endif
            if AltairTick_Active[17] then
                call AltairHero.AltairHero_Loop()
                call AltairTrain.AltairTrain_Watch() // поезда RoundEnd для E (сам считает свой период)
            endif
            if AltairTick_Active[18] then
                call AltairVoice.AltairVoice_Loop()
            endif
            if AltairTick_Active[19] then
                call AltairWAura.AltairWAura_Loop()
            endif
            if AltairTick_Active[20] then
                call AltairTrain.AltairTrain_Loop()
            endif
            if AltairTick_Active[21] then
                call AltairWCounter.AltairWCounter_Loop()
            endif
        endmethod

        private static method onInit takes nothing returns nothing
            set AltairTick_Callback = function thistype.Loop
        endmethod
    endstruct

    // Первый каст (и TestHero.j): состояние героя создаётся один раз.
    function Altair_Register takes unit hero returns nothing
        if GetUnitTypeId(hero) != Altair_ID or IsUnitIllusion(hero) then
            return
        endif
        // Только при первой регистрации: SetFlyInit сбрасывает высоту полёта (а Register зовётся на каждом касте).
        // Как при пике в MAIN: без трюка Arav SetFly не поднимает пешего героя (TEST создаёт его CreateUnit).
        if AltairHero.AltairHero_Get(hero) == 0 then
            call SetFlyInit(hero)
            // TEST: реалм T строится только когда тестируют саму Altair (17.11: в TEST других героев декора нет).
            static if LIBRARY_WOSTestMinimalRuntime then
                if AltairT_Realm == null then
                    call AltairT_BuildRealm()
                endif
            endif
        endif
        call AltairHero.AltairHero_Register(hero)
    endfunction

    // Начало раунда (LeavesBase, 15.11): +33% от максимума стаков мечей, с округлением вверх (Stacks_RoundRefillPercent).
    function Altair_RoundRefill takes unit hero returns nothing
        local AltairHero h = AltairHero.AltairHero_Get(hero)
        if h == 0 then
            return
        endif
        call h.AddStacks(Stacks_RoundRefillAmount(h.MaxStacks()))
    endfunction

    // TEST (Escape): полные стаки, сброс цены SE и КД ВСЕХ кнопок обеих форм, включая КД,
    // выставленные вручную (BlzStartUnitAbilityCooldown: R, T, G/SG-блок смены формы). Адаптер TEST
    // сам снимает только Q..G, кнопки Sword Princess — здесь.
    function Altair_ResetForTest takes unit hero returns nothing
        local AltairHero h
        local integer slot = 0
        call Altair_Register(hero)
        set h = AltairHero.AltairHero_Get(hero)
        if h != 0 then
            set h.stacks = h.MaxStacks()
            set h.seCost = AltairSE_Cost // 2
            set h.refundAbility = 0
        endif
        loop
            exitwhen slot > 6
            call BlzEndUnitAbilityCooldown(hero, AltairHoloAbility[slot])
            call BlzEndUnitAbilityCooldown(hero, AltairSwordAbility[slot])
            set slot = slot + 1
        endloop
    endfunction

    // Death.j: смерть Altair закрывает её реалм, гасит F и SF; смерть любого героя даёт стаки.
    function Altair_Death takes unit dying returns nothing
        local AltairHero h
        if GetUnitTypeId(dying) == Altair_ID then
            call AltairT.AltairT_CloseFor(dying)
            call AltairF.AltairF_Stop(dying)
            set h = AltairHero.AltairHero_Get(dying)
            if h != 0 then
                call h.SetSwordGuard(false)
            endif
        endif
        if IsUnitType(dying, UNIT_TYPE_HERO) and not IsUnitIllusion(dying) then
            call AltairHero.AltairHero_OnHeroDeath(dying, AltairSF_DeathStacks) // 10
        elseif GetUnitAbilityLevel(dying, 'Aloc') == 0 and not IsUnitType(dying, UNIT_TYPE_STRUCTURE) and GetOwningPlayer(dying) != Player(PLAYER_NEUTRAL_PASSIVE) then
            // Не герой или иллюзия (даммики с Locust, постройки и нейтральные поезда не в счёт).
            call AltairHero.AltairHero_OnHeroDeath(dying, AltairSF_UnitDeathStacks) // 5
        endif
    endfunction

    // DmgSys, входящий урон (до DamageCheck). Порядок проверок:
    //   F (удар свыше 150 — блок и залп мечей);
    //   SF-тоггл (атаки -15%, 2 стака за удар). LustSin = блок, который Lust Sin пробивает.
    //   Неуязвимость SR (KEY_INVUL) блокирует сам DmgSys — здесь её нет.
    function Altair_IncomingDamage takes unit source, unit target, real damage, integer damageType returns real
        local AltairHero h
        local boolean enemy
        local integer se
        if damage <= 0.0 or source == null or target == null then
            return damage
        endif
        set enemy = IsUnitEnemy(source, GetOwningPlayer(target))
        if GetUnitTypeId(target) != Altair_ID then
            return damage
        endif
        set h = AltairHero.AltairHero_Get(target)
        if h == 0 then
            return damage
        endif
        if enemy and AltairF.AltairF_Block(target, source, damage, damageType) then
            return LustSin(source, target, damage, damage)
        endif
        if h.swordToggle then
            // 09.12c: -20% (AltairSF_AttackTaken = 0.8) and -2% per active SE stack (ring 1..6).
            set se = LoadInteger(AltairTable, GetHandleId(target), 5)
            if se != 0 then
                set damage = damage*RMaxBJ(0.0, AltairSF_AttackTaken - AltairSF_TakenPerSE*AltairSE(se).stacks)
            else
                set damage = damage*AltairSF_AttackTaken
            endif
            call h.AddStacks(-AltairSF_AttackCost) // AltairSF_AttackCost = 2
        endif
        // GE (кольцо SE крутится): враг, ударивший Altair атакой, — атака -30..70% на 3 с (A189 -> B07E).
        if enemy and damageType == 0 and LoadInteger(AltairTable, GetHandleId(target), 5) != 0 and IntegerCdKey(source, AltairSE_DebuffKey, 0.5) then
            call BuffUnit01(target, source, AltairSE_DebuffSpell_ID, "cripple", IMaxBJ(1, GetUnitAbilityLevel(target, AltairSE_ID)))
        endif
        return damage
    endfunction

    // DmgSys (профиль TEST): враг ударил союзника под щитом W (B076) — до того, как щит снимется.
    function Altair_ShieldCounter takes unit source, unit target returns nothing
        if source != null and target != null and GetUnitAbilityLevel(target, AltairW_ShieldBuff_ID) > 0 and IsUnitEnemy(source, GetOwningPlayer(target)) then
            call AltairWCounter.AltairWCounter_Start(source, target)
        endif
    endfunction

    // ==================== ВХОДЫ ИЗ CastCheck.j ====================
    // Каждая функция: Altair_Register (состояние героя) -> <Способность>.<Способность>_Start.
    // false у SQ/SW/SE/SR/ST/R/T/W = каст не засчитан.
    function AltairQ_Start takes unit hero, real x, real y returns nothing
        call Altair_Register(hero)
        call AltairQ.AltairQ_Start(hero, x, y)
    endfunction

    function AltairW_Start takes unit hero, unit target returns boolean
        call Altair_Register(hero)
        return AltairW.AltairW_Start(hero, target)
    endfunction


    function AltairE_Start takes unit hero returns nothing
        call Altair_Register(hero)
        call AltairE.AltairE_Start(hero)
    endfunction

    function AltairR_HasCopies takes unit hero returns boolean
        local AltairR spell = LoadInteger(AltairTable, GetHandleId(hero), 2)
        return spell != 0 and spell.stored > 0
    endfunction

    // CastCheck computes the cooldown on cast. R/T start it when the spell ends.
    function Altair_SetDeferredCooldown takes unit hero, integer id, real cooldown returns nothing
        local AltairR factorMimic
        local AltairT realm
        if id == AltairR_ID then
            set factorMimic = LoadInteger(AltairTable, GetHandleId(hero), 2)
            set factorMimic.cooldown = cooldown
        else
            set realm = LoadInteger(AltairTable, GetHandleId(hero), 3)
            set realm.cooldown = cooldown
        endif
    endfunction

    function AltairR_Start takes unit hero, real x, real y returns boolean
        call Altair_Register(hero)
        if AltairR.AltairR_Start(hero, x, y) then
            return true
        endif
        // Копировать нечего: не сброс, а короткий КД AltairR_EmptyCooldown (5 с).
        call AltairHero.AltairHero_Get(hero).DelayCooldown(AltairR_ID, AltairR_EmptyCooldown)
        call DisplayTimedTextToPlayer(GetOwningPlayer(hero), 0.0, 0.0, 2.0, "|cffff6060Factor Mimic: no decorations to copy here|r")
        return false
    endfunction

    function AltairT_Start takes unit hero, real x, real y returns boolean
        call Altair_Register(hero)
        return AltairT.AltairT_Start(hero, x, y)
    endfunction

    // 2-й каст T (перенос портала) вне gg_rct_Arena отменяется ещё на SPELL_CAST (RootCancel_OnCast в CastCheck) — без оплаты и КД.
    function AltairT_RelocateBlocked takes unit hero, real x, real y returns boolean
        return LoadInteger(AltairTable, GetHandleId(hero), 3) != 0 and not CheckCoordsInRect(gg_rct_Arena, x, y)
    endfunction

    // T2: перенести открытый портал.
    function AltairT2_Start takes unit hero, real x, real y returns boolean
        call Altair_Register(hero)
        return AltairT.AltairT_Relocate(hero, x, y)
    endfunction

    // Кнопка «закрыть реалм» (на месте G, пока реалм T открыт).
    function AltairTClose_Start takes unit hero returns nothing
        call Altair_Register(hero)
        call AltairT.AltairT_CloseFor(hero)
    endfunction

    function AltairF_Start takes unit hero returns nothing
        call Altair_Register(hero)
        call AltairF.AltairF_Start(hero)
    endfunction

    // ---------- G: Meta Change (Holopsicon -> Sword Princess) ----------
    // Пока реалм T открыт — G только закрывает его: форма не меняется, КД G снимается, чтобы следующим
    // нажатием сменить форму. Иначе — смена формы:
    //   G серая, пока стаков меньше AltairG_RequiredStacks (6; AltairHero.RefreshSwordButtons);
    //   кнопки Sword Princess вместо Holopsicon (ApplyForm), +AltairG_EnterStacks (6) стаков, КД G и SG = Altair_SwitchLock,
    //   вспышка + образ + белое кольцо, 12 мечей разлетаются кругом (AltairSword без урона), звук.
    function AltairG_Start takes unit hero returns boolean
        local AltairHero h
        local integer slot = 0
        local real x = GetUnitX(hero)
        local real y = GetUnitY(hero)
        call Altair_Register(hero)
        set h = AltairHero.AltairHero_Get(hero)
        if AltairT.AltairT_IsOpen(hero) then
            call AltairT.AltairT_CloseFor(hero)
            call h.RefundCooldown(AltairG_ID)
            return false
        endif
        if h.stacks < AltairG_RequiredStacks then // кнопка серая, но на всякий случай (AltairG_RequiredStacks = 6)
            call h.RefuseCast(AltairG_ID, "Meta Change requires " + I2S(AltairG_RequiredStacks) + " sword stacks")
            return false
        endif
        call h.ApplyForm(Altair_FormSword)
        call h.AddStacks(AltairG_EnterStacks) // +6 стаков за вход в форму
        call DestroyEffect(EffectSpawn("war3mapImported\\wos_blackblink.mdx", x, y, GetUnitFacing(hero), 1.0, 1.2, 0.0))
        call DestroyEffect(EffectSpawn("war3mapImported\\wos_Mdx_Effect_MirrorImage_White.mdx", x, y, GetUnitFacing(hero), 1.0, 1.4, 0.0))
        call ColorEffDummy3(EffectSpawnScale("war3mapImported\\wos_whitering.mdx", x, y, 0.0, 1.0, 0.5, 10.0, 0.3, 0.5, 2.5), 0.25, 255, 255, 255, 0.35)
        loop
            exitwhen slot >= AltairG_BurstBlades // AltairG_BurstBlades = 12
            call AltairSword.AltairSword_Throw(x, y, slot*2.0*bj_PI/AltairG_BurstBlades)
            set slot = slot + 1
        endloop
        call SetUnitAnimation(hero, "spell")
        call MakeSound("war3mapImported\\Hero_Altair_G1")
        return true
    endfunction

    function AltairSQ_Start takes unit hero, real x, real y returns boolean
        call Altair_Register(hero)
        return AltairSQ.AltairSQ_Start(hero, x, y)
    endfunction

    function AltairSW_Start takes unit hero, real x, real y returns boolean
        call Altair_Register(hero)
        return AltairGW.AltairGW_Start(hero, x, y)
    endfunction

    function AltairSE_Start takes unit hero returns boolean
        call Altair_Register(hero)
        return AltairSE.AltairSE_Start(hero)
    endfunction

    function AltairSR_Start takes unit hero, real x, real y returns boolean
        call Altair_Register(hero)
        return AltairSR.AltairSR_Start(hero, x, y)
    endfunction

    // ST — каст на точку; CastCheck передаёт только героя, точку берём из события каста.
    function AltairST_Start takes unit hero returns boolean
        local real x = GetSpellTargetX()
        local real y = GetSpellTargetY()
        call Altair_Register(hero)
        if x == 0.0 and y == 0.0 then
            set x = GetUnitX(hero)
            set y = GetUnitY(hero)
        endif
        return AltairST.AltairST_Start(hero, x, y)
    endfunction

    function AltairSF_Start takes unit hero returns boolean
        call Altair_Register(hero)
        return AltairSF.AltairSF_Start(hero)
    endfunction

    // ---------- SG: Meta Change (Sword Princess -> Holopsicon) ----------
    // Кнопки Holopsicon вместо Sword Princess (ApplyForm гасит и SF), КД G и SG = Altair_SwitchLock,
    // вспышка + образ + белое кольцо + круг на земле, звук.
    function AltairSG_Start takes unit hero returns nothing
        local AltairHero h
        local real x = GetUnitX(hero)
        local real y = GetUnitY(hero)
        call Altair_Register(hero)
        set h = AltairHero.AltairHero_Get(hero)
        call h.ApplyForm(Altair_FormHolopsicon)
        call DestroyEffect(EffectSpawn("war3mapImported\\wos_blackblink.mdx", x, y, GetUnitFacing(hero), 1.0, 1.2, 0.0))
        call DestroyEffect(EffectSpawn("war3mapImported\\wos_Mdx_Effect_MirrorImage_White.mdx", x, y, GetUnitFacing(hero), 1.0, 1.4, 0.0))
        call ColorEffDummy3(EffectSpawnScale("war3mapImported\\wos_whitering.mdx", x, y, 0.0, 1.0, 0.5, 10.0, 0.3, 0.5, 2.5), 0.25, 255, 255, 255, 0.35)
        call SetUnitAnimation(hero, "spell")
        call MakeSound("war3mapImported\\Hero_Altair_GG1")
    endfunction

    private function InitAltairSpells takes nothing returns nothing
        set AltairG_RequiredStacks = AltairSQ_Cost // G доступна от цены SQ (3 стака)
        set AltairHoloAbility[0] = AltairQ_ID
        set AltairHoloAbility[1] = AltairW_ID
        set AltairHoloAbility[2] = AltairE_ID
        set AltairHoloAbility[3] = AltairR_ID
        set AltairHoloAbility[4] = AltairT_ID
        set AltairHoloAbility[5] = AltairF_ID
        set AltairHoloAbility[6] = AltairG_ID
        set AltairSwordAbility[0] = AltairSQ_ID
        set AltairSwordAbility[1] = AltairSW_ID
        set AltairSwordAbility[2] = AltairSE_ID
        set AltairSwordAbility[3] = AltairSR_ID
        set AltairSwordAbility[4] = AltairST_ID
        set AltairSwordAbility[5] = AltairSF_ID
        set AltairSwordAbility[6] = AltairSG_ID
        // R по уровню: сколько копий / до какого класса (1 мелочь, 2 машины/деревья, 3 небольшие здания, 4 всё).
        set AltairR_MaxCopies[1] = 3
        set AltairR_MaxCopies[2] = 4
        set AltairR_MaxCopies[3] = 5
        set AltairR_MaxCopies[4] = 6
        set AltairR_MaxCopies[5] = 7
        set AltairR_MaxClass[1] = 1
        set AltairR_MaxClass[2] = 2
        set AltairR_MaxClass[3] = 3
        set AltairR_MaxClass[4] = 3
        set AltairR_MaxClass[5] = 4
        // R по уровню: урон касанием x Int.
        set AltairR_ContactInt[1] = 1.0
        set AltairR_ContactInt[2] = 1.5
        set AltairR_ContactInt[3] = 2.0
        set AltairR_ContactInt[4] = 2.5
        set AltairR_ContactInt[5] = 3.0
        // R по классу декора 1..5: урон взрыва (+ Int), радиус взрыва, ширина пути, стан.
        set AltairR_ClassDamage[1] = 100.0
        set AltairR_ClassDamage[2] = 200.0
        set AltairR_ClassDamage[3] = 200.0
        set AltairR_ClassDamage[4] = 400.0
        set AltairR_ClassDamage[5] = 600.0
        set AltairR_ClassAoe[1] = 200.0
        set AltairR_ClassAoe[2] = 260.0
        set AltairR_ClassAoe[3] = 320.0
        set AltairR_ClassAoe[4] = 400.0
        set AltairR_ClassAoe[5] = 500.0
        set AltairR_ClassWidth[1] = 120.0
        set AltairR_ClassWidth[2] = 170.0
        set AltairR_ClassWidth[3] = 240.0
        set AltairR_ClassWidth[4] = 320.0
        set AltairR_ClassWidth[5] = 360.0
        set AltairR_ClassStun[1] = 0.3
        set AltairR_ClassStun[2] = 0.4
        set AltairR_ClassStun[3] = 0.5
        set AltairR_ClassStun[4] = 0.7
        set AltairR_ClassStun[5] = 1.0
        // Копируемый декор (модели/размеры как в object-data; B016/B017/B018 исключены), класс 1-4.
        call AltairDecor('B000', "land_wos\\000_Trees1.mdl", 3.0, 2, "BTNAltairPropB000")
        call AltairDecor('B001', "land_wos\\Wood Fence 1.mdl", 3.2, 1, "BTNAltairPropB001")
        call AltairDecor('B002', "land_wos\\Wood Fence 2.mdl", 3.2, 1, "BTNAltairPropB001")
        call AltairDecor('B003', "land_wos\\ironfencec1_2.mdl", 1.25, 1, "BTNAltairPropB001")
        call AltairDecor('B004', "land_wos\\ironfencec1_1.mdl", 1.25, 1, "BTNAltairPropB001")
        call AltairDecor('B005', "land_wos\\naruto_house1-1.mdl", 1.25, 3, "BTNAltairPropB005")
        call AltairDecor('B006', "land_wos\\ironfencec.mdl", 2.0, 1, "BTNAltairPropB001")
        call AltairDecor('B007', "land_wos\\000_Trees2.mdl", 3.0, 2, "BTNAltairPropB000")
        call AltairDecor('B008', "land_wos\\Pack Targets 1.mdl", 0.8, 1, "BTNAltairPropB008")
        call AltairDecor('B009', "land_wos\\000_Trees3.mdl", 3.0, 2, "BTNAltairPropB000")
        call AltairDecor('B00A', "land_wos\\Poneglyph.mdl", 0.85, 2, "BTNAltairPropB00A")
        call AltairDecor('B00B', "land_wos\\naruto_house2.mdl", 1.25, 3, "BTNAltairPropB00B")
        call AltairDecor('B00C', "land_wos\\naruto_house3.mdl", 1.25, 3, "BTNAltairPropB00C")
        call AltairDecor('B00D', "land_wos\\naruto_house5-1.mdl", 1.5, 4, "BTNAltairPropB00D")
        call AltairDecor('B00E', "land_wos\\naruto_house5-2.mdl", 1.5, 4, "BTNAltairPropB00E")
        call AltairDecor('B00F', "land_wos\\000_Trees0.mdl", 3.0, 2, "BTNAltairPropB000")
        call AltairDecor('B00G', "land_wos\\Wood Fence 4.mdl", 3.2, 1, "BTNAltairPropB001")
        call AltairDecor('B00H', "land_wos\\Wood Fence 3.mdl", 3.2, 1, "BTNAltairPropB001")
        call AltairDecor('B00I', "land_wos\\biwutai.mdl", 3.0, 3, "BTNAltairPropB00I")
        call AltairDecor('B00J', "land_wos\\city_abandonedbuilding_11.mdl", 5.0, 4, "BTNAltairPropB00J")
        call AltairDecor('B00K', "land_wos\\city_abandonedbuilding_13.mdl", 5.0, 4, "BTNAltairPropB00K")
        call AltairDecor('B00L', "land_wos\\city_abandonedbuilding_15.mdl", 4.5, 4, "BTNAltairPropB00L")
        call AltairDecor('B00M', "land_wos\\city_abandonedbuilding_17.mdl", 9.0, 4, "BTNAltairPropB00M")
        call AltairDecor('B00N', "land_wos\\city_abandonedbuilding_15_01.mdl", 4.5, 4, "BTNAltairPropB00N")
        call AltairDecor('B00O', "land_wos\\Barrel Explosive.mdl", 2.0, 1, "BTNAltairPropB00O")
        call AltairDecor('B00P', "land_wos\\Barrel.mdl", 2.0, 1, "BTNAltairPropB00P")
        call AltairDecor('B00Q', "land_wos\\Opdef17 (450).mdl", 2.4, 3, "BTNAltairPropB00Q")
        call AltairDecor('B00R', "land_wos\\Pirate island house.mdl", 0.75, 3, "BTNAltairPropB00R")
        call AltairDecor('B00S', "land_wos\\ZS-798.mdl", 1.0, 1, "BTNAltairPropB00S")
        call AltairDecor('B00T', "land_wos\\ZS-804.mdl", 1.5, 1, "BTNAltairPropB00T")
        call AltairDecor('B00U', "land_wos\\DBObox2.mdl", 0.5, 1, "BTNAltairPropB00U")
        call AltairDecor('B00V', "land_wos\\DBORRbox.mdl", 0.8, 1, "BTNAltairPropB00V")
        call AltairDecor('B00W', "land_wos\\ArcheryRange.mdl", 2.0, 1, "BTNAltairPropB00W")
        call AltairDecor('B00X', "land_wos\\ZS-797.mdl", 1.25, 1, "BTNAltairPropB00X")
        call AltairDecor('B00Y', "land_wos\\ZS-796.mdl", 1.25, 1, "BTNAltairPropB00Y")
        call AltairDecor('B00Z', "land_wos\\plastic table.mdl", 1.0, 1, "BTNAltairPropB00Z")
        call AltairDecor('B010', "land_wos\\plastic chair.mdl", 0.95, 1, "BTNAltairPropB010")
        call AltairDecor('B011', "land_wos\\huachi1.mdl", 1.25, 1, "BTNAltairPropB011")
        call AltairDecor('B012', "land_wos\\huachi4.mdl", 1.1, 1, "BTNAltairPropB012")
        call AltairDecor('B013', "land_wos\\File00006677.mdl", 1.5, 1, "BTNAltairPropB013")
        call AltairDecor('B014', "land_wos\\ZS-129.mdl", 1.5, 2, "BTNAltairPropB014")
        call AltairDecor('B015', "war3mapImported\\wos_Model Thomas.mdl", 1.0, 4, "BTNAltairPropB015")
        call AltairDecor('B019', "war3mapImported\\wos_jiejin.mdl", 0.55, 1, "BTNAltairPropB019")
        call AltairDecor('B01A', "war3mapImported\\Wos_InoriCrystall.mdl", 0.55, 1, "BTNAltairPropB01A")
        call AltairDecor('B01B', "land_wos\\city_abandonedbuilding_15_02.mdl", 4.5, 4, "BTNAltairPropB01B")
        // Реалм T. TEST: свой угол арены с оградой и декором (строится после таблицы декора — берёт из неё мелкий декор).
        // MAIN: готовый регион карты gg_rct_Cage, ничего не строится.
        // TEST: AltairT_BuildRealm зовёт Altair_Register (первая регистрация Altair), не Init.
        static if not LIBRARY_WOSTestMinimalRuntime then
            set AltairT_Realm = gg_rct_Cage
        endif
    endfunction
endlibrary
