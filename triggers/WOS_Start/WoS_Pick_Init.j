globals
    // Hashed once at map load (was StringHash(...) on every call).
        integer SH_WoS_Pick_Init_FMULT = StringHash("FMult")
        integer SH_WoS_Pick_Init_INORI_E = StringHash("Inori E")
        integer SH_WoS_Pick_Init_KENJAKUF_STARTED = StringHash("KenjakuF Started")
        integer SH_WoS_Pick_Init_TMULT = StringHash("TMult")
        integer SH_WoS_Pick_Init_ZERO_KAI_DMG = StringHash("zero kai dmg")
endglobals
// WoS Hero Pick — основной код с вынесенным Captain Mode.
// Требуется отдельный CaptainMode_Module.j, подключённый перед этим кодом.
// Все ветки GetLocalPlayer содержат только прямые операции BlzFrame*.

globals
    integer array BanCandidateHero
    integer BanLockTime = 3
    boolean BanSelectionLocked = false
    framehandle FRAME_BanLockNotice = null
endglobals
globals
    constant string MAP_VERSION = "0.38"
endglobals
globals
    integer MaxHeroBans = 4          // Р РЋР С“Р В РЎвЂќР В РЎвЂўР В Р’В»Р РЋР Р‰Р В РЎвЂќР В РЎвЂў Р В РЎвЂ“Р В Р’ВµР РЋР вЂљР В РЎвЂўР В Р’ВµР В Р вЂ  Р В Р’В±Р В Р’В°Р В Р вЂ¦Р В РЎвЂР РЋРІР‚С™Р РЋР С“Р РЋР РЏ Р В Р’В·Р В Р’В° Р В РЎвЂР В РЎвЂ“Р РЋР вЂљР РЋРЎвЂњ Р Р†Р вЂљРІР‚Сњ Р В РЎВР В Р’ВµР В Р вЂ¦Р РЋР РЏР В РІвЂћвЂ“ Р РЋРІР‚С™Р РЋРЎвЂњР РЋРІР‚С™
    // =========================================================================
    // BAN IMMUNITY: put the three protected hero rawcodes here.
    // Example: integer BanImmuneHero1 = 'H00A'
    // Leave a slot equal to 0 when it is not used.
    integer BanImmuneHero1 = Chen_ID // New hero
    integer BanImmuneHero2 = 0
    integer BanImmuneHero3 = 0
    // =========================================================================
    integer CanPickRandom = 0
    integer array BanProposalHero    // pid -> Р В РЎвЂ”Р РЋР вЂљР В Р’ВµР В РўвЂР В Р’В»Р В РЎвЂўР В Р’В¶Р В Р’ВµР В Р вЂ¦Р В Р вЂ¦Р РЋРІР‚в„–Р В РІвЂћвЂ“ Р В Р вЂ¦Р В Р’В° Р В Р’В±Р В Р’В°Р В Р вЂ¦ hero type id (0 = Р В Р вЂ¦Р В Р’ВµР РЋРІР‚С™ Р В РЎвЂ”Р РЋР вЂљР В Р’ВµР В РўвЂР В Р’В»Р В РЎвЂўР В Р’В¶Р В Р’ВµР В Р вЂ¦Р В РЎвЂР РЋР РЏ)
    integer array BanCandidatePid    // Р В Р вЂ Р РЋР вЂљР В Р’ВµР В РЎВР В Р’ВµР В Р вЂ¦Р В Р вЂ¦Р РЋРІР‚в„–Р В РІвЂћвЂ“ Р РЋР С“Р В РЎвЂ”Р В РЎвЂР РЋР С“Р В РЎвЂўР В РЎвЂќ pid Р РЋР С“ Р В Р’В°Р В РЎвЂќР РЋРІР‚С™Р В РЎвЂР В Р вЂ Р В Р вЂ¦Р РЋРІР‚в„–Р В РЎВ Р В РЎвЂ”Р РЋР вЂљР В Р’ВµР В РўвЂР В Р’В»Р В РЎвЂўР В Р’В¶Р В Р’ВµР В Р вЂ¦Р В РЎвЂР В Р’ВµР В РЎВ
    integer BanCandidateCount = 0
    integer array BannedHeroType
    // Keeps the original hero type for a slot after SetHeroId replaces it with 12.
    // Without this array ReloadHeroPage only sees 12 and cannot build the DISBTN path.
    integer array BanLockedHeroTypeBySlot
    integer BannedHeroCount = 0
    boolean BanPhaseActive = false   // Р В РЎвЂР В РўвЂР РЋРІР‚ВР РЋРІР‚С™ Р В Р’В°Р В Р вЂ¦Р В РЎвЂР В РЎВР В Р’В°Р РЋРІР‚В Р В РЎвЂР РЋР РЏ/Р РЋР вЂљР В РЎвЂўР В Р’В·Р РЋРІР‚в„–Р В РЎвЂ“Р РЋР вЂљР РЋРІР‚в„–Р РЋРІвЂљВ¬ Р В Р’В±Р В Р’В°Р В Р вЂ¦Р В Р’В° Р В РЎвЂ”Р РЋР вЂљР РЋР РЏР В РЎВР В РЎвЂў Р РЋР С“Р В Р’ВµР В РІвЂћвЂ“Р РЋРІР‚РЋР В Р’В°Р РЋР С“
    boolean BanPhaseTriggered = false // Р РЋРІР‚С›Р В Р’В°Р В Р’В·Р В Р’В° Р В Р’В±Р В Р’В°Р В Р вЂ¦Р В Р’В° Р РЋРЎвЂњР В Р’В¶Р В Р’Вµ Р В Р’В±Р РЋРІР‚в„–Р В Р’В»Р В Р’В° Р В Р’В·Р В Р’В°Р В РЎвЂ”Р РЋРЎвЂњР РЋРІР‚В°Р В Р’ВµР В Р вЂ¦Р В Р’В° Р В РЎвЂўР В РўвЂР В РЎвЂР В Р вЂ¦ Р РЋР вЂљР В Р’В°Р В Р’В·
    integer BanRevealIndex = 0
    integer BanRevealStep = 0
    integer BanRevealTotalSteps = 0
    integer BanPhaseStage = 0        // 0 = Р В Р вЂ Р РЋР вЂљР В Р’В°Р РЋРІР‚В°Р В Р’ВµР В Р вЂ¦Р В РЎвЂР В Р’Вµ, 1 = Р В РЎвЂ”Р В Р’В°Р РЋРЎвЂњР В Р’В·Р В Р’В° Р В РЎвЂ”Р В РЎвЂўР РЋР С“Р В Р’В»Р В Р’Вµ Р В РЎвЂ”Р В РЎвЂўР В РЎвЂќР В Р’В°Р В Р’В·Р В Р’В° Р РЋР вЂљР В Р’ВµР В Р’В·Р РЋРЎвЂњР В Р’В»Р РЋР Р‰Р РЋРІР‚С™Р В Р’В°Р РЋРІР‚С™Р В Р’В°
    integer BanLastBannedPid = -1
    framehandle FRAME_BanSpinSprite
    framehandle array FRAME_BanHighlight
endglobals
globals
integer RoundJustStarted = 0
integer PrepJustStarted = 0
boolean TestRepickRoundEndPending = false
code TestRepickRoundEndAction = null
integer array TestPrimaryDeadTicks
    integer PlayerCountValue = 0
    integer Round1Started = 0
    unit array Hero
    unit array HeroChosen


    integer Time_Sukuna = 120
    integer Time_RoundEnd = 270
    integer array PickedOnce
    integer AddRandom = 500
    trigger FrameClick

    oskeytype array PlayerShopButton
    integer firstroundinit = 0
    integer ComebackStat1 = 'A0CS'
    integer ComebackStat2 = 'A0CT'
    integer ComebackStat3 = 'A0CU'
    integer ComebackStat4 = 'A0CV'
    integer ComebackStat5 = 'A0CW'
    framehandle array FRAME_Repick
    framehandle array FRAME_RepickHover
    framehandle array FRAME_RepickText
    framehandle array FRAME_Swap
    framehandle array FRAME_SwapSprite
    framehandle array FRAME_SwapSprite2
    integer array FRAME_SwapActive
    integer array SwapRequests
    framehandle array FRAME_SwapHover
    framehandle array FRAME_SwapText
    framehandle FRAME_MAIN
    framehandle FRAME_MAIN2
    framehandle FRAME_MAIN3
    framehandle FRAME_HeroAttribute
    framehandle FRAME_HeroAttackType
    framehandle FRAME_HeroStr
    framehandle FRAME_HeroAgi
    framehandle FRAME_HeroInt
    framehandle FRAME_HeroAtk
    framehandle FRAME_HeroArmor
    framehandle FRAME_HeroMS
    framehandle FRAME_HeroAS
    framehandle FRAME_HeroRange = null
    framehandle FRAME_HeroMagRes = null
    framehandle WOS_PickMainHit = null
    // Small HUD icons in front of the right-side stats: ATK RNG PR MR MS AS.
    framehandle array WOS_PickCellIcon
    framehandle WOS_PickMainTipText = null
    unit WOS_PickExtraUnit = null
    integer WOS_PickExtraStat = 0
    player WOS_PickExtraPlayer = null
    framehandle FRAME_HeroPortraitBorder
    framehandle FRAME_HeroName
    framehandle FRAME_HeroNameBack
    framehandle FRAME_TimerToStart
    framehandle FRAME_SpellTooltip
    framehandle FRAME_SpellTooltipName
    framehandle FRAME_SpellTooltipBack
    framehandle FRAME_HeroModel
    framehandle FRAME_HeroModel2
    framehandle array FRAME_Pick
    framehandle array FRAME_ICON_Pick
    framehandle array FRAME_ICON
    framehandle array FRAME_ICON2
    framehandle array Frame_PageHeroList
    framehandle array Frame_PageHeroListImage
    framehandle array FRAME_ICON5
    framehandle array FRAME_ICON6
    // Нативные tooltip-фреймы Q/W/E/R/T/F/G. Движок сам показывает и скрывает их.
    framehandle array FRAME_AbilityTooltip
    framehandle array FRAME_AbilityTooltipText
    // Служебное состояние для предварительного заполнения tooltip при выборе героя.
    // На события мыши эта логика больше не подписана.
    integer GuideTooltipRefreshSlot = -1
    player GuideTooltipRefreshPlayer = null
    framehandle array FRAME_AbiText
    framehandle array FRAME_PlayerPickText
    framehandle FRAME_PlayerPickDifficultText
    // Checkpoint 21: difficulty plaque on the portrait (owns the text frame),
    // stat medallions and the gold underline of the primary attribute.
    framehandle FRAME_PlayerPickAnimePlate = null
    framehandle FRAME_PlayerPickAnimeText = null
    framehandle FRAME_PlayerPickDifficultPlate = null
    framehandle array WOS_PickStatIcon
    framehandle array WOS_PickPrimaryMark
    hashtable WOS_PickStats = InitHashtable()
    framehandle array FRAME_PlayerPickTextUpperBack
    framehandle array FRAME_PlayerPickTextUpper
    framehandle array FRAME_PlayerPick
    string array FRAME_PlayerPickString
    framehandle array FRAME_PlayerPickBack
    integer array PlayerSoundCurrent
    integer array PlayerFrameCurrent_ID
    framehandle array PlayerFrameCurrentFrame_ID
    integer array PlayerFrameCurrentPage_ID
    sound array PlayerSoundIntro_ID
    integer array Hero_ID0
    unit array Hero_ID0_Dummy
    integer array Hero_ID1
    unit array Hero_ID1_Dummy
    integer array Hero_ID2
    unit array Hero_ID2_Dummy
    integer array Hero_ID3
    unit array Hero_ID3_Dummy
    integer array Hero_ID4
    unit array Hero_ID4_Dummy
    integer array Hero_ID5
    unit array Hero_ID5_Dummy
    timer IntroStart1
    timer TojiZeroManaTimer = null
    integer TimeMove = 0
    integer PrePickTime = 25 // 08.12b: was 20 (+5 sec to ban); shared Normal / Player Pick ban countdown
    boolean PickPhaseActive = false
    real BaseCam = 3800
    integer TimeRound = 120
    integer array PC_R
    integer array PC_G
    integer array PC_B
    integer END1 = 0
    integer END2 = 0
    integer END3 = 0
    boolean BotStatsNineWinCheckDone = false
    boolean BotStatsNineWinEligible = false
    integer BotStatsPlayersAtNineWins = 0
    integer MaxHeroes = 0
    fogmodifier array PlayerVision
    integer WOS_ForfeitTeam = 0
    integer CondArena = 0 // 0 - prepare, 1 - arena
    string array FramePlayerFirstNameBase
    string array FramePlayerFirstName
    integer RandomAllPlayers = 0 // Р РЋР РЉР РЋРІР‚С™Р В Р’В° Р В РЎвЂ”Р В Р’ВµР РЋР вЂљР В Р’ВµР В РЎВР В Р’ВµР В Р вЂ¦Р В Р вЂ¦Р В Р’В°Р РЋР РЏ Р В РЎвЂўР РЋРІР‚С™Р В Р вЂ Р В Р’ВµР РЋРІР‚РЋР В Р’В°Р В Р’ВµР РЋРІР‚С™ Р В Р’В·Р В Р’В° Р В РЎвЂўР В РўвЂР В Р вЂ¦Р В РЎвЂўР РЋР вЂљР В Р’В°Р В Р’В·Р В РЎвЂўР В Р вЂ Р В РЎвЂўР В Р’Вµ Р РЋР С“Р РЋР вЂљР В Р’В°Р В Р’В±Р В Р’В°Р РЋРІР‚С™Р РЋРІР‚в„–Р В Р вЂ Р В Р’В°Р В Р вЂ¦Р В РЎвЂР В Р’Вµ Р РЋР вЂљР В Р’В°Р В Р вЂ¦Р В РўвЂР В РЎвЂўР В РЎВР В Р’В° Р В РўвЂР В Р’В»Р РЋР РЏ Р В Р вЂ Р РЋР С“Р В Р’ВµР РЋРІР‚В¦ Р В РЎвЂ”Р В РЎвЂў Р В РЎвЂР РЋР С“Р РЋРІР‚С™Р В Р’ВµР РЋРІР‚РЋР В Р’ВµР В Р вЂ¦Р В РЎвЂР РЋР вЂ№ Р РЋРІР‚С™Р В Р’В°Р В РІвЂћвЂ“Р В РЎВР В Р’ВµР РЋР вЂљР В Р’В° Р В РЎвЂ”Р В РЎвЂР В РЎвЂќР В Р’В°
    integer FirstTime = 0 // Р В РЎвЂ”Р В Р’ВµР РЋР вЂљР В Р’ВµР В РЎВР В Р’ВµР В Р вЂ¦Р В Р вЂ¦Р В Р’В°Р РЋР РЏ Р В РўвЂР В Р’В»Р РЋР РЏ Р РЋРІР‚С›Р В РЎвЂР В РЎвЂќР РЋР С“Р В Р’В° Р В РЎвЂ”Р В Р’ВµР РЋР вЂљР В Р вЂ Р В РЎвЂўР В РЎвЂ“Р В РЎвЂў Р В РўвЂР В РЎвЂўР В Р’В»Р В РЎвЂ“Р В РЎвЂўР В РЎвЂ“Р В РЎвЂў Р В РЎвЂўР РЋРІР‚С™Р РЋР С“Р РЋРІР‚РЋР В Р’ВµР РЋРІР‚С™Р В Р’В° Р РЋРІР‚С™Р В Р’В°Р В РІвЂћвЂ“Р В РЎВР В Р’ВµР РЋР вЂљР В Р’В°, Р В РЎвЂќР В РЎвЂўР В РЎвЂ“Р В РўвЂР В Р’В° Р В Р’В±Р РЋРЎвЂњР В РўвЂР В Р’ВµР РЋРІР‚С™ Р РЋР вЂљР В Р’В°Р В Р вЂ Р В Р вЂ¦Р В Р’В° Р В Р’ВµР В РўвЂР В РЎвЂР В Р вЂ¦Р В РЎвЂР РЋРІР‚В Р В Р’Вµ Р РЋРІР‚С™Р В Р’В°Р В РІвЂћвЂ“Р В РЎВР В Р’ВµР РЋР вЂљ Р В Р’В±Р РЋРЎвЂњР В РўвЂР В Р’ВµР РЋРІР‚С™ Р РЋР С“Р РЋРІР‚РЋР В РЎвЂР РЋРІР‚С™Р В Р’В°Р РЋРІР‚С™Р РЋР Р‰ Р В РЎвЂ”Р В РЎвЂў Р В РЎвЂўР В Р’В±Р РЋРІР‚в„–Р РЋРІР‚РЋР В Р вЂ¦Р В РЎвЂўР В РЎВР РЋРЎвЂњ
    real r_ping = 1
    real r_train = 1
endglobals
// Captain Mode: функция SetPlayerVisualPosition перенесена в CaptainMode_Module.j

// Captain Mode: функция MarkStatusPlayerLeft перенесена в CaptainMode_Module.j

// Captain Mode: функция RearrangeTeamUI перенесена в CaptainMode_Module.j
// Captain Mode: функция SetTeamAlliances перенесена в CaptainMode_Module.j

// Captain Mode: функция GetCurrentCaptainPid перенесена в CaptainMode_Module.j

// Captain Mode: функция UpdatePickText перенесена в CaptainMode_Module.j

// Captain Mode: функция AddPlayerToTeam перенесена в CaptainMode_Module.j

// Captain Mode: функция RandomPickRemaining перенесена в CaptainMode_Module.j

// CapPickPlayerTime Р В РЎвЂўР В Р’В±Р РЋР вЂ°Р РЋР РЏР В Р вЂ Р В Р’В»Р В Р’ВµР В Р вЂ¦Р В Р’В° Р В РЎСџР В РІР‚СћР В Р’В Р В РІР‚в„ўР В РЎвЂєР В РІвЂћСћ Р Р†Р вЂљРІР‚Сњ Р В Р вЂ Р В Р вЂ¦Р РЋРЎвЂњР РЋРІР‚С™Р РЋР вЂљР В РЎвЂ Р В РЎвЂР В Р вЂ¦Р В Р’В»Р В Р’В°Р В РІвЂћвЂ“Р В Р вЂ¦ Р В Р’В»Р В РЎвЂўР В РЎвЂ“Р В РЎвЂР В РЎвЂќР В Р’В° Р В РЎвЂ”Р В Р’ВµР РЋР вЂљР В Р’ВµР РЋРІР‚В¦Р В РЎвЂўР В РўвЂР В Р’В° Р РЋРІР‚В¦Р В РЎвЂўР В РўвЂР В Р’В°
// Captain Mode: функция CapPickPlayerTime перенесена в CaptainMode_Module.j

// NextPickTurn Р В РЎвЂўР В Р’В±Р РЋР вЂ°Р РЋР РЏР В Р вЂ Р В Р’В»Р В Р’ВµР В Р вЂ¦Р В Р’В° Р В РЎСџР В РЎвЂєР В Р Р‹Р В РІР‚С”Р В РІР‚Сћ Р Р†Р вЂљРІР‚Сњ Р В Р вЂ Р РЋРІР‚в„–Р В Р’В·Р РЋРІР‚в„–Р В Р вЂ Р В Р’В°Р В Р’ВµР РЋРІР‚С™Р РЋР С“Р РЋР РЏ Р РЋРІР‚С™Р В РЎвЂўР В Р’В»Р РЋР Р‰Р В РЎвЂќР В РЎвЂў Р В РЎвЂР В Р’В· CapOnPlayerClick
// Captain Mode: функция NextPickTurn перенесена в CaptainMode_Module.j
// Captain Mode: функция CapOnPlayerClick перенесена в CaptainMode_Module.j
// Captain Mode: функция PlayerUpdateIcon перенесена в CaptainMode_Module.j
// Captain Mode: функция CreatePlayerPickUI перенесена в CaptainMode_Module.j
// ============================================================================
// Р В Р’В Р Р†Р вЂљРЎС›Р В Р’В Р СћРІР‚ВР В Р’В Р РЋРІР‚ВР В Р’В Р В РІР‚В¦Р В Р Р‹Р Р†Р вЂљРІвЂћвЂ“Р В Р’В Р Р†РІР‚С›РІР‚вЂњ Р В Р’В Р СћРІР‚ВР В Р’В Р РЋРІР‚СћР В Р Р‹Р В РЎвЂњР В Р Р‹Р Р†Р вЂљРЎв„ўР В Р Р‹Р РЋРІР‚СљР В Р’В Р РЋРІР‚вЂќ Р В Р’В Р РЋРІР‚Сњ Р В Р Р‹Р Р†Р вЂљРЎв„ўР В Р’В Р вЂ™Р’В°Р В Р’В Р вЂ™Р’В±Р В Р’В Р вЂ™Р’В»Р В Р’В Р РЋРІР‚ВР В Р Р‹Р Р†Р вЂљР’В Р В Р’В Р вЂ™Р’В°Р В Р’В Р РЋР’В Р В Р’В Р РЋРІР‚вЂњР В Р’В Р вЂ™Р’ВµР В Р Р‹Р В РІР‚С™Р В Р’В Р РЋРІР‚СћР В Р’В Р вЂ™Р’ВµР В Р’В Р В РІР‚В .
// Р В Р’В Р РЋРЎС™Р В Р’В Р РЋРІР‚СћР В Р’В Р В РІР‚В Р В Р Р‹Р Р†Р вЂљРІвЂћвЂ“Р В Р’В Р Р†РІР‚С›РІР‚вЂњ Р В Р’В Р РЋРІР‚вЂњР В Р’В Р вЂ™Р’ВµР В Р Р‹Р В РІР‚С™Р В Р’В Р РЋРІР‚СћР В Р’В Р Р†РІР‚С›РІР‚вЂњ Р В Р’В Р СћРІР‚ВР В Р’В Р РЋРІР‚СћР В Р’В Р вЂ™Р’В±Р В Р’В Р вЂ™Р’В°Р В Р’В Р В РІР‚В Р В Р’В Р вЂ™Р’В»Р В Р Р‹Р В Р РЏР В Р’В Р вЂ™Р’ВµР В Р Р‹Р Р†Р вЂљРЎв„ўР В Р Р‹Р В РЎвЂњР В Р Р‹Р В Р РЏ Р В Р’В Р В РІР‚В  Hero_IDX[slot] Р В Р’В Р РЋРІР‚СњР В Р’В Р вЂ™Р’В°Р В Р’В Р РЋРІР‚Сњ Р В Р Р‹Р В РІР‚С™Р В Р’В Р вЂ™Р’В°Р В Р’В Р В РІР‚В¦Р В Р Р‹Р В Р вЂ°Р В Р Р‹Р Р†РІР‚С™Р’В¬Р В Р’В Р вЂ™Р’Вµ, Р В Р’В Р В РІР‚В¦Р В Р’В Р РЋРІР‚Сћ Р В Р’В Р В РІР‚В Р В Р Р‹Р В РЎвЂњР В Р’В Р вЂ™Р’Вµ Р В Р’В Р РЋРІР‚СћР В Р’В Р вЂ™Р’В±Р В Р Р‹Р Р†Р вЂљР’В°Р В Р’В Р РЋРІР‚ВР В Р’В Р вЂ™Р’Вµ Р В Р Р‹Р В РЎвЂњР В Р’В Р РЋРІР‚ВР В Р Р‹Р В РЎвЂњР В Р Р‹Р Р†Р вЂљРЎв„ўР В Р’В Р вЂ™Р’ВµР В Р’В Р РЋР’ВР В Р Р‹Р Р†Р вЂљРІвЂћвЂ“
// (Р В Р Р‹Р В РЎвЂњР В Р Р‹Р Р†Р вЂљРЎв„ўР В Р Р‹Р В РІР‚С™Р В Р’В Р вЂ™Р’В°Р В Р’В Р В РІР‚В¦Р В Р’В Р РЋРІР‚ВР В Р Р‹Р Р†Р вЂљР’В Р В Р Р‹Р Р†Р вЂљРІвЂћвЂ“, Р В Р Р‹Р В РІР‚С™Р В Р’В Р вЂ™Р’В°Р В Р’В Р В РІР‚В¦Р В Р’В Р СћРІР‚ВР В Р’В Р РЋРІР‚СћР В Р’В Р РЋР’В, Р В Р’В Р РЋРІР‚вЂќР В Р’В Р РЋРІР‚ВР В Р’В Р РЋРІР‚Сњ Р В Р’В Р РЋРІР‚В Р В Р’В Р вЂ™Р’В±Р В Р’В Р вЂ™Р’В°Р В Р’В Р В РІР‚В¦) Р В Р Р‹Р Р†Р вЂљРЎв„ўР В Р’В Р вЂ™Р’ВµР В Р’В Р РЋРІР‚вЂќР В Р’В Р вЂ™Р’ВµР В Р Р‹Р В РІР‚С™Р В Р Р‹Р В Р вЂ° Р В Р’В Р В РІР‚В¦Р В Р’В Р вЂ™Р’В°Р В Р Р‹Р Р†Р вЂљР’В¦Р В Р’В Р РЋРІР‚СћР В Р’В Р СћРІР‚ВР В Р Р‹Р В Р РЏР В Р Р‹Р Р†Р вЂљРЎв„ў Р В Р’В Р вЂ™Р’ВµР В Р’В Р РЋРІР‚вЂњР В Р’В Р РЋРІР‚Сћ Р В Р’В Р вЂ™Р’В°Р В Р’В Р В РІР‚В Р В Р Р‹Р Р†Р вЂљРЎв„ўР В Р’В Р РЋРІР‚СћР В Р’В Р РЋР’ВР В Р’В Р вЂ™Р’В°Р В Р Р‹Р Р†Р вЂљРЎв„ўР В Р’В Р РЋРІР‚ВР В Р Р‹Р Р†Р вЂљР Р‹Р В Р’В Р вЂ™Р’ВµР В Р Р‹Р В РЎвЂњР В Р’В Р РЋРІР‚СњР В Р’В Р РЋРІР‚В.
// ===== Checkpoint 22: ban slots between the two team rows =====
// Shared by the normal pick, Player Pick Mode and Captain Draft (a library so
// Captain_Draft.j, which precedes this file, can call it). Frames are allocated
// once on every client; only textures/text/visibility change afterwards.
library WOSPickBans requires GearSystems, WOSUI
    globals
        constant integer WOS_PICK_BAN_MAX = 8
        constant real WOS_PICK_BAN_Y = 0.155
        constant real WOS_PICK_BAN_SIZE = 0.026
        framehandle WOS_PickBanPlate = null
        framehandle WOS_PickBanTitle = null
        framehandle array WOS_PickBanButton
        framehandle array WOS_PickBanIcon
        framehandle array WOS_PickBanSlash
        framehandle array WOS_PickBanEdge
        framehandle array WOS_PickBanName
        framehandle array WOS_PickBanFx
        framehandle array WOS_PickBanTipText
        integer WOS_PickBanCount = 0
        boolean WOS_PickBanShowNames = true
        framehandle WOS_PickTimerPlate = null
        constant real WOS_PICK_TIMER_X = 0.181
        constant real WOS_PICK_TIMER_Y = 0.5190
        constant real WOS_PICK_TIMER_W = 0.156
        timer WOS_VoiceClock = null
        real array WOS_VoiceReady
    endglobals

    // Checkpoint 23: up to 6 bans in one row; more go into two rows so the
    // row never reaches the team icons.
    function WOS_PickBanPerRow takes nothing returns integer
        if WOS_PickBanCount > 6 then
            return (WOS_PickBanCount + 1) / 2
        endif
        return IMaxBJ(WOS_PickBanCount, 1)
    endfunction

    function WOS_PickBanSize takes nothing returns real
        if WOS_PickBanCount > 6 then
            return 0.020
        endif
        return WOS_PICK_BAN_SIZE
    endfunction

    function WOS_PickBanX takes integer index returns real
        local integer perRow = WOS_PickBanPerRow()
        local integer column = ModuloInteger(index, perRow)
        local real step = 0.034
        if perRow > 1 then
            set step = RMinBJ(0.034, 0.140 / I2R(perRow - 1))
        endif
        return 0.420 + (I2R(column) - I2R(perRow - 1) * 0.5) * step
    endfunction

    function WOS_PickBanY takes integer index returns real
        if WOS_PickBanCount > 6 then
            if index < WOS_PickBanPerRow() then
                return WOS_PICK_BAN_Y + 0.0115
            endif
            return WOS_PICK_BAN_Y - 0.0115
        endif
        return WOS_PICK_BAN_Y
    endfunction

    function WOS_PickBanSet takes integer index, integer heroId, integer proposer returns nothing
        if index < 0 or index >= WOS_PICK_BAN_MAX or WOS_PickBanIcon[index] == null then
            return
        endif
        if heroId == 0 then
            call WUI_ThemeTexture(WOS_PickBanIcon[index], "ReplaceableTextures\\CommandButtons\\BTNHero_Placeholder", 0, false)
            call WUI_ThemeTexture(WOS_PickBanEdge[index], WUI_ICON_FRAME, 0, true)
            call BlzFrameSetVisible(WOS_PickBanSlash[index], false)
            call WUI_ThemeText(WOS_PickBanName[index], "")
            call WUI_ThemeText(WOS_PickBanTipText[index], "")
        else
            call WUI_ThemeTexture(WOS_PickBanIcon[index], BlzGetAbilityIcon(heroId), 0, false)
            call WUI_ThemeTexture(WOS_PickBanEdge[index], WUI_ICON_FRAME_BAN, 0, true)
            call BlzFrameSetVisible(WOS_PickBanSlash[index], true)
            call WUI_ThemeText(WOS_PickBanTipText[index], "|cffff7a6aBANNED|r  " + WUI_TEXT + GetObjectName(heroId) + "|r")
            if WOS_PickBanShowNames and proposer >= 0 and proposer < 12 then
                call WUI_ThemeText(WOS_PickBanName[index], SplitName(GetPlayerName(Player(proposer))))
            else
                call WUI_ThemeText(WOS_PickBanName[index], "")
            endif
        endif
    endfunction

    function WOS_PickBanClear takes nothing returns nothing
        local integer i = 0
        loop
            exitwhen i >= WOS_PICK_BAN_MAX
            call WOS_PickBanSet(i, 0, -1)
            set i = i + 1
        endloop
    endfunction

    function WOS_PickBanFlash takes integer index returns nothing
        if index >= 0 and index < WOS_PICK_BAN_MAX and WOS_PickBanFx[index] != null then
            call BlzFrameSetVisible(WOS_PickBanFx[index], true)
            call BlzFrameSetSpriteAnimate(WOS_PickBanFx[index], 0, 0)
        endif
    endfunction

    function WOS_PickBanHideFx takes nothing returns nothing
        local integer i = 0
        loop
            exitwhen i >= WOS_PICK_BAN_MAX
            if WOS_PickBanFx[i] != null then
                call BlzFrameSetVisible(WOS_PickBanFx[i], false)
            endif
            set i = i + 1
        endloop
    endfunction

    // count = number of ban slots for the current mode; names = show who
    // proposed each ban (normal / Player Pick Mode), never in Captain Draft.
    function WOS_PickBanLayout takes integer count, boolean names returns nothing
        local integer i = 0
        local real x
        local real width
        if WOS_PickBanPlate == null then
            return
        endif
        set WOS_PickBanCount = IMinBJ(IMaxBJ(count, 0), WOS_PICK_BAN_MAX)
        set WOS_PickBanShowNames = names
        set width = WOS_PickBanX(WOS_PickBanPerRow() - 1) - WOS_PickBanX(0) + WOS_PickBanSize() + 0.016
        call WUI_Place(WOS_PickBanPlate, 0.420, 0.1515, RMaxBJ(width, 0.060), 0.046)
        call BlzFrameSetVisible(WOS_PickBanPlate, WOS_PickBanCount > 0)
        loop
            exitwhen i >= WOS_PICK_BAN_MAX
            set x = WOS_PickBanX(i)
            call WUI_Place(WOS_PickBanButton[i], x, WOS_PickBanY(i), WOS_PickBanSize(), WOS_PickBanSize())
            // Proposer name hangs from just below the icon (two short lines max).
            call BlzFrameClearAllPoints(WOS_PickBanName[i])
            call BlzFrameSetAbsPoint(WOS_PickBanName[i], FRAMEPOINT_TOP, x, WOS_PickBanY(i) - WOS_PickBanSize() * 0.5 - 0.0015)
            call BlzFrameSetSize(WOS_PickBanName[i], 0.042 / 0.52, 0.024 / 0.52)
            call BlzFrameSetVisible(WOS_PickBanButton[i], i < WOS_PickBanCount)
            call BlzFrameSetVisible(WOS_PickBanName[i], i < WOS_PickBanCount and names)
            if i >= WOS_PickBanCount then
                call BlzFrameSetVisible(WOS_PickBanFx[i], false)
            endif
            set i = i + 1
        endloop
    endfunction

    // Called once from WOS_LayoutHeroPick (parent = the pick window).
    function WOS_CreatePickBans takes framehandle parent returns nothing
        local integer i = 0
        local framehandle part
        local framehandle tip
        if WOS_PickBanPlate != null then
            return
        endif
        set WOS_PickBanPlate = BlzCreateFrameByType("BACKDROP", "WOSPickBanPlate", parent, "", 0)
        call WUI_ThemeTexture(WOS_PickBanPlate, "UI\\WOS\\panel-soft.blp", 0, true)
        call BlzFrameSetEnable(WOS_PickBanPlate, false)
        call BlzFrameSetLevel(WOS_PickBanPlate, 2)
        set part = WUI_GoldFrame("WOSPickBanPlateEdge", WOS_PickBanPlate, 0.0030, 0.0070)
        set WOS_PickBanTitle = BlzCreateFrameByType("TEXT", "WOSPickBanTitle", WOS_PickBanPlate, "", 0)
        call BlzFrameSetPoint(WOS_PickBanTitle, FRAMEPOINT_BOTTOM, WOS_PickBanPlate, FRAMEPOINT_TOP, 0.00, 0.002)
        call BlzFrameSetSize(WOS_PickBanTitle, 0.080, 0.012)
        call BlzFrameSetTextAlignment(WOS_PickBanTitle, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
        call BlzFrameSetScale(WOS_PickBanTitle, 0.80)
        call WUI_ThemeText(WOS_PickBanTitle, "|cffe0614cB A N S|r")
        call BlzFrameSetEnable(WOS_PickBanTitle, false)
        loop
            exitwhen i >= WOS_PICK_BAN_MAX
            set WOS_PickBanButton[i] = BlzCreateFrameByType("BUTTON", "WOSPickBanSlot", WOS_PickBanPlate, "", i)
            call WUI_RegisterPassiveFocus(WOS_PickBanButton[i])
            call BlzFrameSetLevel(WOS_PickBanButton[i], 3)
            set WOS_PickBanIcon[i] = BlzCreateFrameByType("BACKDROP", "WOSPickBanIcon", WOS_PickBanButton[i], "", i)
            call BlzFrameSetAllPoints(WOS_PickBanIcon[i], WOS_PickBanButton[i])
            call BlzFrameSetEnable(WOS_PickBanIcon[i], false)
            set WOS_PickBanSlash[i] = BlzCreateFrameByType("BACKDROP", "WOSPickBanSlash", WOS_PickBanButton[i], "", i)
            call BlzFrameSetPoint(WOS_PickBanSlash[i], FRAMEPOINT_TOPLEFT, WOS_PickBanButton[i], FRAMEPOINT_TOPLEFT, 0.0, 0.0)
            call BlzFrameSetPoint(WOS_PickBanSlash[i], FRAMEPOINT_BOTTOMRIGHT, WOS_PickBanButton[i], FRAMEPOINT_BOTTOMRIGHT, 0.0, 0.0)
            call WUI_ThemeTexture(WOS_PickBanSlash[i], "UI\\WOS\\ban-cover.blp", 0, true)
            call BlzFrameSetAlpha(WOS_PickBanSlash[i], 255)
            call BlzFrameSetEnable(WOS_PickBanSlash[i], false)
            set WOS_PickBanEdge[i] = WUI_IconFrame(WOS_PickBanButton[i], WUI_ICON_FRAME)
            set WOS_PickBanName[i] = BlzCreateFrameByType("TEXT", "WOSPickBanName", WOS_PickBanPlate, "", i)
            call BlzFrameSetTextAlignment(WOS_PickBanName[i], TEXT_JUSTIFY_TOP, TEXT_JUSTIFY_CENTER)
            call BlzFrameSetScale(WOS_PickBanName[i], 0.52)
            call BlzFrameSetEnable(WOS_PickBanName[i], false)
            set WOS_PickBanFx[i] = BlzCreateFrameByType("SPRITE", "WOSPickBanFx", WOS_PickBanPlate, "WarCraftIIILogo", i)
            call BlzFrameSetPoint(WOS_PickBanFx[i], FRAMEPOINT_CENTER, WOS_PickBanButton[i], FRAMEPOINT_CENTER, 0.0, 0.0)
            call BlzFrameSetSize(WOS_PickBanFx[i], 0.01, 0.01)
            call BlzFrameSetLevel(WOS_PickBanFx[i], 10)
            call BlzFrameSetScale(WOS_PickBanFx[i], 0.0008)
            call BlzFrameSetModel(WOS_PickBanFx[i], "war3mapImported\\wos_az_ui_baoji.mdl", 0)
            call BlzFrameSetEnable(WOS_PickBanFx[i], false)
            call BlzFrameSetVisible(WOS_PickBanFx[i], false)
            // Hero-name tooltip; the handle stays attached for the whole game.
            set tip = WUI_Panel("WOSPickBanTip", WOS_PickBanPlate, 0.110, 0.018)
            call BlzFrameSetPoint(tip, FRAMEPOINT_BOTTOM, WOS_PickBanButton[i], FRAMEPOINT_TOP, 0.0, 0.004)
            call BlzFrameSetLevel(tip, 40)
            set part = WUI_GoldFrame("WOSPickBanTipEdge", tip, 0.0026, 0.0000)
            set WOS_PickBanTipText[i] = BlzCreateFrameByType("TEXT", "WOSPickBanTipText", tip, "", i)
            call BlzFrameSetAllPoints(WOS_PickBanTipText[i], tip)
            call BlzFrameSetTextAlignment(WOS_PickBanTipText[i], TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
            call BlzFrameSetScale(WOS_PickBanTipText[i], 0.78)
            call BlzFrameSetEnable(WOS_PickBanTipText[i], false)
            call BlzFrameSetTooltip(WOS_PickBanButton[i], tip)
            call BlzFrameSetVisible(tip, false)
            set i = i + 1
        endloop
        call WOS_PickBanClear()
        set part = null
        set tip = null
    endfunction

    // Captain Draft (and any non-pick owner) moves the round timer here too.
    // Checkpoint 25b: tall = the hero grid reaches the top of the preview
    // column (normal modes); Captain Draft keeps the short grid under its
    // status plate. Buttons stay at the bottom either way.
    function WOS_PickGridLayout takes boolean tall returns nothing
        local integer i = 0
        local real top = 0.477
        local real step = 0.041
        if FRAME_MAIN2 == null then
            return
        endif
        if tall then
            call WUI_Place(FRAME_MAIN2, 0.375, 0.365, 0.222, 0.330)
            set top = 0.492
            set step = 0.0435
        else
            call WUI_Place(FRAME_MAIN2, 0.375, 0.362, 0.222, 0.304)
        endif
        loop
            exitwhen i >= 30
            if FRAME_ICON[i] != null then
                call WUI_Place(FRAME_ICON[i], 0.293 + I2R(ModuloInteger(i, 5)) * 0.041, top - I2R(i / 5) * step, 0.036, 0.036)
            endif
            set i = i + 1
        endloop
    endfunction

    function WOS_PickTimerPlace takes framehandle plate, framehandle text, real x, real y, real width returns nothing
        if plate != null then
            call WUI_Place(plate, x, y, width, 0.020)
        endif
        if text != null then
            call BlzFrameClearAllPoints(text)
            call BlzFrameSetAbsPoint(text, FRAMEPOINT_CENTER, x, y)
            call BlzFrameSetSize(text, (width - 0.008) / 0.84, 0.016)
            call BlzFrameSetScale(text, 0.84)
            call BlzFrameSetTextAlignment(text, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
        endif
    endfunction

function WOS_HeroVoicePath takes integer heroId, integer i returns string
    // Compared with the hero type constants: the picker replaces a picked
    // hero's Hero_IDx slot with 12, so those arrays cannot identify it later.
    if heroId == Raiden_ID then
        if i == 0 then
            return "war3mapimported\\Hero_Raiden_Intro1"
        elseif i == 1 then
            return "war3mapimported\\Hero_Raiden_Intro2"
        elseif i == 2 then
            return "war3mapimported\\Hero_Raiden_Intro3"
        elseif i == 3 then
            return "war3mapimported\\Hero_Raiden_Intro4"
        elseif i == 4 then
            return "war3mapimported\\Hero_Raiden_Intro5"
        endif
    elseif heroId == Neuvillette_ID then
        if i == 0 then
            return "war3mapimported\\Hero_Neuvillette_Pick1"
        elseif i == 1 then
            return "war3mapimported\\Hero_Neuvillette_Pick2"
        elseif i == 2 then
            return "war3mapimported\\Hero_Neuvillette_Pick3"
        elseif i == 3 then
            return "war3mapimported\\Hero_Neuvillette_Pick4"
        elseif i == 4 then
            return "war3mapimported\\Hero_Neuvillette_Pick5"
        endif
    elseif heroId == Patriot_ID then
        if i == 0 then
            return "war3mapimported\\Hero_Patriot_Pick1"
        elseif i == 1 then
            return "war3mapimported\\Hero_Patriot_Pick2"
        elseif i == 2 then
            return "war3mapimported\\Hero_Patriot_Pick3"
        elseif i == 3 then
            return "war3mapimported\\Hero_Patriot_Pick4"
        elseif i == 4 then
            return "war3mapimported\\Hero_Patriot_Pick5"
        endif
    elseif heroId == Kyoraku_ID then
        if i == 0 then
            return "war3mapimported\\Hero_Kyoraku_Pick1"
        elseif i == 1 then
            return "war3mapimported\\Hero_Kyoraku_Pick2"
        elseif i == 2 then
            return "war3mapimported\\Hero_Kyoraku_Pick3"
        elseif i == 3 then
            return "war3mapimported\\Hero_Kyoraku_Pick4"
        elseif i == 4 then
            return "war3mapimported\\Hero_Kyoraku_Pick5"
        endif
    elseif heroId == BazzB_ID then
        if i == 0 then
            return "war3mapimported\\Hero_BazzB_Pick1"
        elseif i == 1 then
            return "war3mapimported\\Hero_BazzB_Pick2"
        elseif i == 2 then
            return "war3mapimported\\Hero_BazzB_Pick3"
        elseif i == 3 then
            return "war3mapimported\\Hero_BazzB_Pick4"
        elseif i == 4 then
            return "war3mapimported\\Hero_BazzB_Pick5"
        endif
    elseif heroId == Harribel_ID then
        if i == 0 then
            return "war3mapimported\\Hero_Harribel_Pick1"
        elseif i == 1 then
            return "war3mapimported\\Hero_Harribel_Pick2"
        elseif i == 2 then
            return "war3mapimported\\Hero_Harribel_Pick3"
        elseif i == 3 then
            return "war3mapimported\\Hero_Harribel_Pick4"
        elseif i == 4 then
            return "war3mapimported\\Hero_Harribel_Pick5"
        endif
    elseif heroId == Barragan_ID then
        if i == 0 then
            return "war3mapimported\\Hero_Barragan_Pick1"
        elseif i == 1 then
            return "war3mapimported\\Hero_Barragan_Pick2"
        elseif i == 2 then
            return "war3mapimported\\Hero_Barragan_Pick3"
        elseif i == 3 then
            return "war3mapimported\\Hero_Barragan_Pick4"
        elseif i == 4 then
            return "war3mapimported\\Hero_Barragan_Pick5"
        endif
    elseif heroId == Starrk_ID then
        if i == 0 then
            return "war3mapimported\\Hero_Starrk_Pick1"
        elseif i == 1 then
            return "war3mapimported\\Hero_Starrk_Pick2"
        elseif i == 2 then
            return "war3mapimported\\Hero_Starrk_Pick3"
        elseif i == 3 then
            return "war3mapimported\\Hero_Starrk_Pick4"
        elseif i == 4 then
            return "war3mapimported\\Hero_Starrk_Pick5"
        endif
    elseif heroId == Bambietta_ID then
        if i == 0 then
            return "war3mapimported\\Hero_Bambietta_Pick1"
        elseif i == 1 then
            return "war3mapimported\\Hero_Bambietta_Pick2"
        elseif i == 2 then
            return "war3mapimported\\Hero_Bambietta_Pick3"
        elseif i == 3 then
            return "war3mapimported\\Hero_Bambietta_Pick4"
        elseif i == 4 then
            return "war3mapimported\\Hero_Bambietta_TT"
        endif
    elseif heroId == Natsu_ID then
        if i == 0 then
            return "war3mapimported\\Hero_Natsu_Pick1"
        elseif i == 1 then
            return "war3mapimported\\Hero_Natsu_Pick2"
        elseif i == 2 then
            return "war3mapimported\\Hero_Natsu_Pick3"
        elseif i == 3 then
            return "war3mapimported\\Hero_Natsu_Pick4"
        elseif i == 4 then
            return "war3mapimported\\Hero_Natsu_Pick5"
        endif
    elseif heroId == Erza_ID then
        if i == 0 then
            return "war3mapimported\\Hero_Erza_Start"
        elseif i == 1 then
            return "war3mapimported\\Hero_Erza_Pick1"
        elseif i == 2 then
            return "war3mapimported\\Hero_Erza_Start2"
        elseif i == 3 then
            return "war3mapimported\\Hero_Erza_Pick3"
        elseif i == 4 then
            return "war3mapimported\\Hero_Erza_Pick2"
        endif
    elseif heroId == Brandish_ID then
        if i == 0 then
            return "war3mapimported\\Hero_Brandish_Pick1"
        elseif i == 1 then
            return "war3mapimported\\Hero_Brandish_Pick2"
        elseif i == 2 then
            return "war3mapimported\\Hero_Brandish_Pick3"
        elseif i == 3 then
            return "war3mapimported\\Hero_Brandish_Pick4"
        elseif i == 4 then
            return "war3mapimported\\Hero_Brandish_Pick5"
        endif
    elseif heroId == Laxus_ID then
        if i == 0 then
            return "war3mapimported\\Hero_Laxus_Pick1"
        elseif i == 1 then
            return "war3mapimported\\Hero_Laxus_Pick2"
        elseif i == 2 then
            return "war3mapimported\\Hero_Laxus_Pick3"
        elseif i == 3 then
            return "war3mapimported\\Hero_Laxus_Pick4"
        elseif i == 4 then
            return "war3mapimported\\Hero_Laxus_Pick5"
        endif
    elseif heroId == Akainu_ID then
        if i == 0 then
            return "war3mapimported\\Hero_Akainu_Pick1"
        elseif i == 1 then
            return "war3mapimported\\Hero_Akainu_Pick2"
        elseif i == 2 then
            return "war3mapimported\\Hero_Akainu_Pick3"
        elseif i == 3 then
            return "war3mapimported\\Hero_Akainu_Pick4"
        elseif i == 4 then
            return "war3mapimported\\Hero_Akainu_Pick5"
        endif
    elseif heroId == Gojo_ID then
        if i == 0 then
            return "war3mapimported\\Hero_Gojo_E3"
        elseif i == 1 then
            return "war3mapimported\\Hero_Gojo_E1"
        elseif i == 2 then
            return "war3mapimported\\Hero_Gojo_R1"
        elseif i == 3 then
            return "war3mapimported\\Hero_Gojo_RE"
        elseif i == 4 then
            return "war3mapimported\\Hero_Gojo_RW1"
        endif
    elseif heroId == Tomioka_ID then
        if i == 0 then
            return "war3mapimported\\Hero_Tomioka_Pick1"
        elseif i == 1 then
            return "war3mapimported\\Hero_Tomioka_Pick2"
        elseif i == 2 then
            return "war3mapimported\\Hero_Tomioka_Pick3"
        elseif i == 3 then
            return "war3mapimported\\Hero_Tomioka_Pick4"
        elseif i == 4 then
            return "war3mapimported\\Hero_Tomioka_Pick5"
        endif
    elseif heroId == AlterSaber_ID then
        if i == 0 then
            return "war3mapimported\\Hero_AlterSaber_Pick1"
        elseif i == 1 then
            return "war3mapimported\\Hero_AlterSaber_Pick2"
        elseif i == 2 then
            return "war3mapimported\\Hero_AlterSaber_Pick3"
        elseif i == 3 then
            return "war3mapimported\\Hero_AlterSaber_Pick4"
        elseif i == 4 then
            return "war3mapimported\\Hero_AlterSaber_Pick5"
        endif
    elseif heroId == Kenjaku_ID then
        if i == 0 then
            return "war3mapimported\\Hero_Kenjaku_Pick1"
        elseif i == 1 then
            return "war3mapimported\\Hero_Kenjaku_Pick2"
        elseif i == 2 then
            return "war3mapimported\\Hero_Kenjaku_Pick3"
        elseif i == 3 then
            return "war3mapimported\\Hero_Kenjaku_Pick4"
        elseif i == 4 then
            return "war3mapimported\\Hero_Kenjaku_Pick5"
        endif
    elseif heroId == Inori_ID then
        if i == 0 then
            return "war3mapimported\\Hero_Inori_Pick1"
        elseif i == 1 then
            return "war3mapimported\\Hero_Inori_Pick2"
        elseif i == 2 then
            return "war3mapimported\\Hero_Inori_Pick3"
        elseif i == 3 then
            return "war3mapimported\\Hero_Inori_Pick4"
        elseif i == 4 then
            return "war3mapimported\\Hero_Inori_Pick5"
        endif
    elseif heroId == Okarun_ID then
        if i == 0 then
            return "war3mapimported\\Hero_Okarun_Pick1"
        elseif i == 1 then
            return "war3mapimported\\Hero_Okarun_Pick2"
        elseif i == 2 then
            return "war3mapimported\\Hero_Okarun_Pick3"
        elseif i == 3 then
            return "war3mapimported\\Hero_Okarun_Pick4"
        elseif i == 4 then
            return "war3mapimported\\Hero_Okarun_Pick5"
        endif
    elseif heroId == Tsuna_ID then
        if i == 0 then
            return "war3mapimported\\Hero_Tsuna_Pick1"
        elseif i == 1 then
            return "war3mapimported\\Hero_Tsuna_Pick2"
        elseif i == 2 then
            return "war3mapimported\\Hero_Tsuna_Pick3"
        elseif i == 3 then
            return "war3mapimported\\Hero_Tsuna_Pick4"
        elseif i == 4 then
            return "war3mapimported\\Hero_Tsuna_Pick5"
        endif
    elseif heroId == Takeshi_ID then
        if i == 0 then
            return "war3mapimported\\Hero_Takeshi_Pick1"
        elseif i == 1 then
            return "war3mapimported\\Hero_Takeshi_Pick2"
        elseif i == 2 then
            return "war3mapimported\\Hero_Takeshi_Pick3"
        elseif i == 3 then
            return "war3mapimported\\Hero_Takeshi_Pick4"
        elseif i == 4 then
            return "war3mapimported\\Hero_Takeshi_Pick5"
        endif
    elseif heroId == DarkShiki_ID then
        if i == 0 then
            return "war3mapimported\\Hero_DarkShiki_R01"
        elseif i == 1 then
            return "war3mapimported\\Hero_DarkShiki_T"
        elseif i == 2 then
            return "war3mapimported\\Hero_DarkShiki_W03"
        elseif i == 3 then
            return "war3mapimported\\Hero_DarkShiki_E01"
        elseif i == 4 then
            return "war3mapimported\\Hero_DarkShiki_R02"
        endif
    elseif heroId == Rimuru_ID then
        if i == 0 then
            return "war3mapimported\\Hero_Rimuru_Pick1"
        elseif i == 1 then
            return "war3mapimported\\Hero_Rimuru_Pick2"
        elseif i == 2 then
            return "war3mapimported\\Hero_Rimuru_Pick3"
        elseif i == 3 then
            return "war3mapimported\\Hero_Rimuru_Pick4"
        elseif i == 4 then
            return "war3mapimported\\Hero_Rimuru_Pick5"
        endif
    elseif heroId == Alucard_ID then
        if i == 0 then
            return "war3mapimported\\Hero_Alucard_Pick"
        elseif i == 1 then
            return "war3mapimported\\Hero_Alucard_E2"
        elseif i == 2 then
            return "war3mapimported\\Hero_Alucard_Q05"
        elseif i == 3 then
            return "war3mapimported\\Hero_Alucard_W01"
        elseif i == 4 then
            return "war3mapimported\\Hero_Alucard_Q2 01"
        endif
    elseif heroId == Mahoraga_ID then
        if i == 0 then
            return "war3mapimported\\Hero_Mahoraga_Pick1"
        elseif i == 1 then
            return "war3mapimported\\Hero_Mahoraga_Pick2"
        elseif i == 2 then
            return "war3mapimported\\Hero_Mahoraga_Pick3"
        elseif i == 3 then
            return "war3mapimported\\Hero_Mahoraga_Pick4"
        elseif i == 4 then
            return "war3mapimported\\Hero_Mahoraga_Pick5"
        endif
    elseif heroId == Toji_ID then
        if i == 0 then
            return "war3mapimported\\Hero_Toji_Pick1"
        elseif i == 1 then
            return "war3mapimported\\Hero_Toji_Pick2"
        elseif i == 2 then
            return "war3mapimported\\Hero_Toji_Pick3"
        elseif i == 3 then
            return "war3mapimported\\Hero_Toji_Pick4"
        elseif i == 4 then
            return "war3mapimported\\Hero_Toji_Pick5"
        endif
    elseif heroId == Kirito_ID then
        if i == 0 then
            return "war3mapimported\\Hero_Kirito_Pick1"
        elseif i == 1 then
            return "war3mapimported\\Hero_Kirito_Pick2"
        elseif i == 2 then
            return "war3mapimported\\Hero_Kirito_Pick3"
        elseif i == 3 then
            return "war3mapimported\\Hero_Kirito_Pick4"
        elseif i == 4 then
            return "war3mapimported\\Hero_Kirito_Pick5"
        endif
    elseif heroId == Asta_ID then
        if i == 0 then
            return "war3mapimported\\Hero_Asta_Pick1"
        elseif i == 1 then
            return "war3mapimported\\Hero_Asta_Pick2"
        elseif i == 2 then
            return "war3mapimported\\Hero_Asta_Pick3"
        elseif i == 3 then
            return "war3mapimported\\Hero_Asta_Pick4"
        elseif i == 4 then
            return "war3mapimported\\Hero_Asta_Pick5"
        endif
    elseif heroId == Ainz_ID then
        if i == 0 then
            return "war3mapimported\\Hero_Ainz_Pick1"
        elseif i == 1 then
            return "war3mapimported\\Hero_Ainz_Pick2"
        elseif i == 2 then
            return "war3mapimported\\Hero_Ainz_Pick3"
        elseif i == 3 then
            return "war3mapimported\\Hero_Ainz_Pick4"
        elseif i == 4 then
            return "war3mapimported\\Hero_Ainz_Pick5"
        endif
    elseif heroId == Frieren_ID then
        if i == 0 then
            return "war3mapimported\\Hero_Frieren_Pick1"
        elseif i == 1 then
            return "war3mapimported\\Hero_Frieren_Pick2"
        elseif i == 2 then
            return "war3mapimported\\Hero_Frieren_Pick3"
        elseif i == 3 then
            return "war3mapimported\\Hero_Frieren_Pick4"
        elseif i == 4 then
            return "war3mapimported\\Hero_Frieren_Pick5"
        endif
    
    // HERO TRANSFER: Milim / OnClick sounds
    elseif heroId == Milim_ID then
        if i == 0 then
            return "war3mapimported\\Hero_Milim_Pick1"
        elseif i == 1 then
            return "war3mapimported\\Hero_Milim_Pick2"
        elseif i == 2 then
            return "war3mapimported\\Hero_Milim_Pick3"
        elseif i == 3 then
            return "war3mapimported\\Hero_Milim_Pick4"
        elseif i == 4 then
            return "war3mapimported\\Hero_Milim_Pick5"
        endif
    // HERO TRANSFER: Crocodile / OnClick sounds
    elseif heroId == Crocodile_ID then
        if i == 0 then
            return "war3mapimported\\Hero_Crocodile_Pick1"
        elseif i == 1 then
            return "war3mapimported\\Hero_Crocodile_Pick2"
        elseif i == 2 then
            return "war3mapimported\\Hero_Crocodile_Pick3"
        elseif i == 3 then
            return "war3mapimported\\Hero_Crocodile_Pick4"
        elseif i == 4 then
            return "war3mapimported\\Hero_Crocodile_Pick5"
        endif
    // HERO TRANSFER: Frostnova / OnClick sounds
    elseif heroId == Frostnova_ID then
        return "war3mapimported\\Hero_Frostnova_Pick" + I2S(i + 1)
    // HERO TRANSFER: Altair / OnClick sounds
    elseif heroId == Altair_ID then
        if i == 0 then
            return "war3mapimported\\Hero_Altair_Pick1"
        elseif i == 1 then
            return "war3mapimported\\Hero_Altair_Pick2"
        elseif i == 2 then
            return "war3mapimported\\Hero_Altair_Pick3"
        elseif i == 3 then
            return "war3mapimported\\Hero_Altair_Pick4"
        elseif i == 4 then
            return "war3mapimported\\Hero_Altair_Pick5"
        endif
    // HERO TRANSFER: Nahida / OnClick sounds
    elseif heroId == Nahida_ID then
        if i == 0 then
            return "war3mapimported\\Hero_Nahida_Pick1"
        elseif i == 1 then
            return "war3mapimported\\Hero_Nahida_Pick2"
        elseif i == 2 then
            return "war3mapimported\\Hero_Nahida_Pick3"
        elseif i == 3 then
            return "war3mapimported\\Hero_Nahida_Pick4"
        elseif i == 4 then
            return "war3mapimported\\Hero_Nahida_Pick5"
        endif
    // HERO TRANSFER: Ricardo / OnClick sounds
    elseif heroId == Ricardo_ID then
        if i == 0 then
            return "war3mapimported\\Hero_Ricardo_Pick1"
        elseif i == 1 then
            return "war3mapimported\\Hero_Ricardo_Pick2"
        elseif i == 2 then
            return "war3mapimported\\Hero_Ricardo_Pick3"
        elseif i == 3 then
            return "war3mapimported\\Hero_Ricardo_Pick4"
        elseif i == 4 then
            return "war3mapimported\\Hero_Ricardo_Pick5"
        endif
    // HERO TRANSFER: Chen / OnClick sounds
    elseif heroId == Chen_ID then
        if i == 0 then
            return "war3mapimported\\Hero_Chen_Pick1"
        elseif i == 1 then
            return "war3mapimported\\Hero_Chen_Pick2"
        elseif i == 2 then
            return "war3mapimported\\Hero_Chen_Pick3"
        elseif i == 3 then
            return "war3mapimported\\Hero_Chen_Pick4"
        elseif i == 4 then
            return "war3mapimported\\Hero_Chen_Pick5"
        endif
    endif
    return ""
endfunction

function WOS_PlayNextHeroVoice takes player p, integer heroId returns nothing
    local integer pid = GetPlayerId(p)
    local integer i = PlayerSoundCurrent[pid]
    local string path = WOS_HeroVoicePath(heroId, i)
    local real now
    if WOS_VoiceClock == null then
        set WOS_VoiceClock = CreateTimer()
        call TimerStart(WOS_VoiceClock, 100000.00, false, null)
    endif
    set now = TimerGetElapsed(WOS_VoiceClock)
    if path == "" or now < WOS_VoiceReady[pid] then
        return
    endif
    set PlayerSoundCurrent[pid] = PlayerSoundCurrent[pid] + 1
    if PlayerSoundCurrent[pid] > 4 then
        set PlayerSoundCurrent[pid] = 0
    endif
    call MakeSoundLocal(path, p)
    // DESYNC FIX: GetSoundFileDuration is per client (sound off / not loaded
    // returns other values). WOS_VoiceReady decides whether MakeSoundLocal
    // creates a sound handle, so it must be identical everywhere: fixed gap.
    set WOS_VoiceReady[pid] = now + 2.50
endfunction

endlibrary

function GetHeroId takes integer page, integer slot returns integer
    if page == 1 then
        return Hero_ID0[slot]
    elseif page == 2 then
        return Hero_ID1[slot]
    elseif page == 3 then
        return Hero_ID2[slot]
    elseif page == 4 then
        return Hero_ID3[slot]
    elseif page == 5 then
        return Hero_ID4[slot]
    elseif page == 6 then
        return Hero_ID5[slot]
    endif
    return 0
endfunction


function GetHeroDummy takes integer page, integer slot returns unit
    if page == 1 then
        return Hero_ID0_Dummy[slot]
    elseif page == 2 then
        return Hero_ID1_Dummy[slot]
    elseif page == 3 then
        return Hero_ID2_Dummy[slot]
    elseif page == 4 then
        return Hero_ID3_Dummy[slot]
    elseif page == 5 then
        return Hero_ID4_Dummy[slot]
    elseif page == 6 then
        return Hero_ID5_Dummy[slot]
    endif
    return null
endfunction

// ===== Checkpoint 21: object-data fallback for the pick stat card =====
// Field order: 0 STR, 1 AGI, 2 INT, 3-5 gain per level x100, 6 primary
// (UNIT_IF_PRIMARY_ATTRIBUTE: 1 STR, 2 INT, 3 AGI), 7 melee, 8 damage,
// 9 armor x100, 10 move speed, 11 attack cooldown x100.
function WOS_PickStatRow takes integer unitId, integer str, integer agi, integer int, integer strGain, integer agiGain, integer intGain, integer primary, integer melee, integer damage, integer armor, integer speed, integer cooldown, integer range returns nothing
    call SaveInteger(WOS_PickStats, unitId, 0, str)
    call SaveInteger(WOS_PickStats, unitId, 1, agi)
    call SaveInteger(WOS_PickStats, unitId, 2, int)
    call SaveInteger(WOS_PickStats, unitId, 3, strGain)
    call SaveInteger(WOS_PickStats, unitId, 4, agiGain)
    call SaveInteger(WOS_PickStats, unitId, 5, intGain)
    call SaveInteger(WOS_PickStats, unitId, 6, primary)
    call SaveInteger(WOS_PickStats, unitId, 7, melee)
    call SaveInteger(WOS_PickStats, unitId, 8, damage)
    call SaveInteger(WOS_PickStats, unitId, 9, armor)
    call SaveInteger(WOS_PickStats, unitId, 10, speed)
    call SaveInteger(WOS_PickStats, unitId, 11, cooldown)
    call SaveInteger(WOS_PickStats, unitId, 12, range)
endfunction

// Regenerate with tools/build_pick_stat_table.py after editing hero units.
function WOS_PickStatsInit takes nothing returns nothing
    // BEGIN GENERATED PICK STATS (tools/build_pick_stat_table.py)
    call WOS_PickStatRow('H000', 15, 30, 15, 165, 185, 175, 3, 1, 20, 0, 310, 140, 145)
    call WOS_PickStatRow('H01C', 15, 15, 30, 185, 175, 160, 2, 1, 20, 0, 310, 160, 125)
    call WOS_PickStatRow('H02A', 10, 32, 18, 210, 175, 150, 3, 1, 20, 0, 280, 160, 135)
    call WOS_PickStatRow('H002', 15, 15, 30, 120, 185, 185, 2, 0, 10, 0, 290, 180, 550)
    call WOS_PickStatRow('H005', 15, 15, 30, 145, 185, 185, 2, 0, 10, 0, 290, 200, 550)
    call WOS_PickStatRow('H02O', 26, 16, 14, 220, 160, 130, 1, 1, 20, 0, 320, 150, 125)
    call WOS_PickStatRow('H02P', 15, 30, 15, 175, 215, 165, 3, 1, 20, 400, 325, 140, 125)
    call WOS_PickStatRow('H00U', 15, 35, 10, 190, 150, 150, 3, 1, 20, 400, 325, 140, 125)
    call WOS_PickStatRow('H01G', 20, 25, 15, 190, 245, 115, 3, 1, 20, 0, 270, 160, 125)
    call WOS_PickStatRow('H01P', 15, 25, 20, 180, 240, 120, 3, 1, 20, 400, 315, 140, 125)
    call WOS_PickStatRow('H01R', 20, 15, 25, 175, 150, 180, 2, 1, 20, 0, 300, 160, 145)
    call WOS_PickStatRow('H01X', 15, 30, 15, 175, 200, 150, 3, 1, 20, 0, 290, 170, 125)
    call WOS_PickStatRow('H026', 15, 23, 22, 170, 185, 150, 3, 1, 20, 0, 280, 160, 135)
    call WOS_PickStatRow('H001', 17, 28, 15, 185, 250, 120, 3, 1, 20, 400, 315, 140, 125)
    call WOS_PickStatRow('H00H', 20, 25, 15, 180, 180, 160, 3, 1, 20, 400, 305, 140, 125)
    call WOS_PickStatRow('H02B', 15, 20, 25, 175, 125, 210, 2, 1, 20, 0, 300, 160, 125)
    call WOS_PickStatRow('H02C', 22, 21, 17, 215, 185, 170, 1, 1, 20, 0, 290, 160, 125)
    call WOS_PickStatRow('H01A', 20, 30, 10, 195, 190, 130, 3, 1, 20, 0, 280, 160, 125)
    call WOS_PickStatRow('H02M', 15, 30, 15, 165, 185, 175, 3, 1, 20, 0, 310, 140, 145)
    call WOS_PickStatRow('H009', 15, 15, 30, 180, 175, 170, 2, 1, 20, 0, 280, 160, 125)
    call WOS_PickStatRow('H010', 10, 10, 40, 140, 175, 210, 2, 1, 20, 0, 300, 160, 125)
    call WOS_PickStatRow('H021', 25, 20, 15, 185, 180, 165, 1, 1, 20, 0, 300, 160, 125)
    call WOS_PickStatRow('H02J', 20, 30, 0, 240, 250, 0, 3, 1, 20, 0, 330, 160, 125)
    call WOS_PickStatRow('H00A', 15, 25, 20, 175, 185, 175, 3, 1, 20, 400, 335, 140, 125)
    call WOS_PickStatRow('H00B', 15, 30, 15, 205, 180, 120, 3, 1, 20, 400, 325, 140, 145)
    call WOS_PickStatRow('H017', 16, 20, 24, 180, 160, 180, 2, 0, 10, 0, 300, 200, 550)
    call WOS_PickStatRow('H01B', 15, 15, 30, 160, 155, 180, 2, 1, 20, 400, 325, 140, 125)
    call WOS_PickStatRow('H01D', 15, 30, 15, 175, 215, 165, 3, 1, 20, 400, 325, 140, 125)
    call WOS_PickStatRow('H01H', 18, 30, 12, 190, 195, 140, 3, 1, 20, 400, 325, 140, 125)
    call WOS_PickStatRow('H01K', 15, 25, 20, 190, 200, 135, 3, 1, 20, 400, 325, 140, 125)
    call WOS_PickStatRow('H01M', 15, 15, 30, 180, 180, 180, 2, 1, 20, 0, 275, 160, 135)
    call WOS_PickStatRow('H01Z', 18, 30, 12, 185, 195, 145, 3, 0, 20, 0, 280, 180, 550)
    call WOS_PickStatRow('H023', 15, 25, 20, 185, 175, 165, 3, 1, 20, 400, 325, 140, 125)
    call WOS_PickStatRow('H028', 20, 30, 10, 192, 190, 140, 3, 1, 20, 0, 280, 140, 165)
    call WOS_PickStatRow('H02E', 13, 15, 30, 145, 185, 160, 2, 0, 10, 0, 290, 180, 550)
    call WOS_PickStatRow('H02H', 15, 15, 30, 145, 185, 185, 2, 0, 10, 0, 290, 180, 550)
    call WOS_PickStatRow('H02K', 20, 25, 15, 185, 190, 160, 3, 1, 20, 400, 305, 140, 125)
    call WOS_PickStatRow('H004', 15, 15, 30, 145, 185, 185, 2, 1, 10, 0, 290, 170, 125)
    // END GENERATED PICK STATS
endfunction

function WOS_PickStat takes integer unitId, integer field returns integer
    return LoadInteger(WOS_PickStats, unitId, field)
endfunction

function WOS_PickHundredths takes integer value returns string
    return R2SW(I2R(value) / 100.00, 0, 2)
endfunction

function WOS_StatIconPath takes integer primary returns string
    if primary == 1 then
        return "UI\\WOS\\stat-str.blp"
    elseif primary == 3 then
        return "UI\\WOS\\stat-agi.blp"
    endif
    return "UI\\WOS\\stat-int.blp"
endfunction

// Stat medallions follow the stat lines; the primary underline is set per pick.
function WOS_ShowPickStatDecor takes boolean visible returns nothing
    local integer i = 0
    loop
        exitwhen i >= 3
        if WOS_PickStatIcon[i] != null then
            call BlzFrameSetVisible(WOS_PickStatIcon[i], visible)
            if not visible then
                call BlzFrameSetVisible(WOS_PickPrimaryMark[i], false)
            endif
        endif
        set i = i + 1
    endloop
    if FRAME_HeroRange != null then
        call BlzFrameSetVisible(FRAME_HeroRange, visible)
        call BlzFrameSetVisible(FRAME_HeroMagRes, visible)
        set i = 0
        loop
            exitwhen i >= 6
            call BlzFrameSetVisible(WOS_PickCellIcon[i], visible)
            set i = i + 1
        endloop
    endif
endfunction

// Resistance shown on the pick card: armor -> % like DamageBlock.
function WOS_PickResPct takes real armor returns real
    local real effective = RMaxBJ(0.00, armor) * RMaxBJ(0.00, ARMOR_EFFECTIVENESS_PERCENT) / 100.00
    return 100.00 * effective / (100.00 + effective)
endfunction

// Extra pick stats (RANGE, PHYS RES, MAG RES). Runs in its own thread
// Called directly from OnClick; no runtime thread dispatch in the
// operation budget. Input: WOS_PickExtraUnit/Stat/Player.
function WOS_PickExtraUpdate takes nothing returns nothing
    local unit d = WOS_PickExtraUnit
    local integer statId = WOS_PickExtraStat
    local string phys
    local string mag
    local string range
    local integer primary
    local integer mainRow
    local string mainName
    if FRAME_HeroRange == null then
        set d = null
        return
    endif
    if d != null and GetUnitTypeId(d) != 0 then
        set phys = R2SW(WOS_PickResPct(BlzGetUnitArmor(d) + I2R(BlzGetUnitIntegerField(d, UNIT_IF_AGILITY)) * (WOS_PHYS_RES_PER_AGI - WOS_ARMOR_PER_AGI)), 1, 1)
        set mag = R2SW(WOS_PickResPct(I2R(BlzGetUnitIntegerField(d, UNIT_IF_INTELLIGENCE)) * WOS_MAG_RES_PER_INT), 1, 1)
        set range = I2S(R2I(BlzGetUnitWeaponRealField(d, UNIT_WEAPON_RF_ATTACK_RANGE, 0)))
    else
        set phys = R2SW(WOS_PickResPct(I2R(WOS_PickStat(statId, 9)) / 100.00 + I2R(WOS_PickStat(statId, 1)) * WOS_PHYS_RES_PER_AGI), 1, 1)
        set mag = R2SW(WOS_PickResPct(I2R(WOS_PickStat(statId, 2)) * WOS_MAG_RES_PER_INT), 1, 1)
        set range = I2S(WOS_PickStat(statId, 12))
    endif
    if d != null and GetUnitTypeId(d) != 0 then
        set primary = BlzGetUnitIntegerField(d, UNIT_IF_PRIMARY_ATTRIBUTE)
    else
        set primary = WOS_PickStat(statId, 6)
    endif
    if GetLocalPlayer() == WOS_PickExtraPlayer then
        if primary == 1 then
            set mainName = "|cffff8a83Strength|r"
            set mainRow = 0
        elseif primary == 3 then
            set mainName = "|cff7cd67cAgility|r"
            set mainRow = 1
        else
            set mainName = "|cff7caefaIntelligence|r"
            set mainRow = 2
        endif
        if WOS_PickMainTipText != null then
            call WUI_ThemeText(WOS_PickMainTipText, "|cfff4f8fcMAIN STAT|r|n" + mainName + " is this hero's main stat: it adds attack damage and its growth matters most.")
        endif
        if WOS_PickPrimaryMark[mainRow] != null then
            call BlzFrameSetVisible(WOS_PickPrimaryMark[mainRow], true)
        endif
        call WUI_ThemeText(FRAME_HeroArmor, "|cffff8a83PR|r  |cffffffff" + phys + "%|r")
        call WUI_ThemeText(FRAME_HeroMagRes, "|cff7caefaMR|r  |cffffffff" + mag + "%|r")
        call WUI_ThemeText(FRAME_HeroRange, "|cfff4f8fcRNG|r  |cffffffff" + range + "|r")
    endif
    set d = null
endfunction

// Created in its own WUI_OnReady thread after the pick shell.
function WOS_PickExtraCreate takes nothing returns nothing
    local framehandle box
    local integer i
    set FRAME_HeroRange = BlzCreateFrameByType("TEXT", "MyHeroStatButton", FRAME_MAIN3, "ScriptDialogButton", 0)
    call BlzFrameSetVisible(FRAME_HeroRange, false)
    set FRAME_HeroMagRes = BlzCreateFrameByType("TEXT", "MyHeroStatButton", FRAME_MAIN3, "ScriptDialogButton", 0)
    call BlzFrameSetVisible(FRAME_HeroMagRes, false)
    set i = 0
    loop
        exitwhen i >= 6
        set WOS_PickCellIcon[i] = BlzCreateFrameByType("BACKDROP", "WOSPickCellIcon", FRAME_MAIN3, "", i)
        call BlzFrameSetEnable(WOS_PickCellIcon[i], false)
        call BlzFrameSetLevel(WOS_PickCellIcon[i], 6)
        call BlzFrameSetVisible(WOS_PickCellIcon[i], false)
        set i = i + 1
    endloop
    call WUI_ThemeTexture(WOS_PickCellIcon[0], "UI\\WOS\\icon-attack.blp", 0, true)
    call WUI_ThemeTexture(WOS_PickCellIcon[1], "UI\\WOS\\icon-range.blp", 0, true)
    call WUI_ThemeTexture(WOS_PickCellIcon[2], "UI\\WOS\\icon-phys.blp", 0, true)
    call WUI_ThemeTexture(WOS_PickCellIcon[3], "UI\\WOS\\icon-magic.blp", 0, true)
    call WUI_ThemeTexture(WOS_PickCellIcon[4], "UI\\WOS\\icon-movespeed.blp", 0, true)
    call WUI_ThemeTexture(WOS_PickCellIcon[5], "UI\\WOS\\icon-attackspeed.blp", 0, true)
    // Hover over the main stat medallion: engine tooltip (no mouse events).
    set WOS_PickMainHit = BlzCreateFrameByType("BUTTON", "WOSPickMainStatHit", FRAME_HeroAttribute, "", 0)
    call WUI_RegisterPassiveFocus(WOS_PickMainHit)
    call BlzFrameSetAllPoints(WOS_PickMainHit, FRAME_HeroAttribute)
    set box = WUI_TooltipBox(WUI_GetRoot(), 0.170, 0.040)
    call BlzFrameSetPoint(box, FRAMEPOINT_BOTTOMLEFT, WOS_PickMainHit, FRAMEPOINT_TOPLEFT, 0.00, 0.006)
    set WOS_PickMainTipText = BlzCreateFrameByType("TEXT", "WOSPickMainStatTip", box, "", 0)
    call BlzFrameSetPoint(WOS_PickMainTipText, FRAMEPOINT_CENTER, box, FRAMEPOINT_CENTER, 0.00, 0.00)
    call BlzFrameSetSize(WOS_PickMainTipText, 0.158 / 0.70, 0.032 / 0.70)
    call BlzFrameSetScale(WOS_PickMainTipText, 0.70)
    call BlzFrameSetTextAlignment(WOS_PickMainTipText, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
    call BlzFrameSetEnable(WOS_PickMainTipText, false)
    call BlzFrameSetLevel(box, 60)
    call BlzFrameSetTooltip(WOS_PickMainHit, box)
    call BlzFrameSetVisible(box, false)
    set box = null
endfunction

function FindHeroPage takes integer heroId returns integer
    local integer page = 1
    local integer slot
    loop
        exitwhen page > 6
        set slot = 0
        loop
            exitwhen slot == 30
            if GetHeroId(page, slot) == heroId then
                return page
            endif
            set slot = slot + 1
        endloop
        set page = page + 1
    endloop
    return 0
endfunction

function IsHeroAvailableForPick takes integer heroId returns boolean
    local integer page = 1
    local integer slot = 0
    if heroId == 0 or heroId == 12 then
        return false
    endif
    loop
        exitwhen page > 6
        set slot = 0
        loop
            exitwhen slot == 30
            if GetHeroId(page, slot) == heroId then
                return true
            endif
            set slot = slot + 1
        endloop
        set page = page + 1
    endloop
    return false
endfunction
function IsHeroIdBanProposed takes integer heroId, integer excludePid returns boolean
    local integer i = 0
    loop
        exitwhen i == 10
        if i != excludePid and BanProposalHero[i] == heroId then
            return true
        endif
        set i = i + 1
    endloop
    return false
endfunction

function IsCaptainPlayer takes integer pid returns boolean
    return CaptainMode and pid >= 0 and pid < 10 and (pid == CaptainPid1 or pid == CaptainPid2)
endfunction

function IsHeroTypeBanned takes integer heroId returns boolean
    local integer i = 0
    loop
        exitwhen i >= BannedHeroCount
        if BannedHeroType[i] == heroId then
            return true
        endif
        set i = i + 1
    endloop
    return false
endfunction

// 03.12: buyers' priority pick, buyer check marks and the VIP hero protection.
globals
    boolean WOS_PriorityWindow = false     // last pre-pick second: buyers may confirm early
    integer array WOS_PriorityGranted      // pid -> hero granted by the new-hero buyer line in PrepareStart
    integer array WOS_ProtectHero          // pid -> hero protected from bans by Uriska/Zesu/ThunderGear (0 = none)
    timer WOS_ProtectClock = null          // 08.12: game clock for the protect cooldown
    real array WOS_ProtectLast             // pid -> clock time of the last protect / unprotect
    boolean array WOS_ProtectUsed
    real WOS_ProtectCooldown = 7.0
    framehandle WOS_ProtectButton = null
    framehandle WOS_ProtectButtonIcon = null
    framehandle array WOS_ProtectGlow      // grid slot -> gold shine (protected hero)
    framehandle array WOS_PriorityMark     // grid slot -> buyer check mark
    framehandle WOS_PriorityBadge = null   // check mark + caption under the Q..G icons
    framehandle WOS_PriorityBadgeText = null
    integer array WOS_PriorityChoice        // 03.12c: VIP (any-hero) pre-chosen priority hero, handed over in the priority second
    framehandle WOS_PrioChoiceButton = null // under W in the hero panel
    framehandle WOS_PrioChoiceIcon = null
endglobals

// Any hero with priority pick + the right to protect one hero from bans.
function WOS_PriorityAnyHero takes integer pid returns boolean
    return SaveSystem_IsGreatestSponsor(pid)
endfunction

// Buyers: the hero may be confirmed in the last pre-pick second (permanent).
// 03.12c: 50+ games on a hero (History, all time) = priority pick on that hero. The count is local
// (save file), so each client sends its own list once ("WOS2VET") and everyone stores it here.
globals
    hashtable WOS_VetTable = InitHashtable()
    trigger WOS_VetSync = null
    boolean WOS_VetSentEarly = false
endglobals

function WOS_IsVeteranHero takes integer pid, integer heroId returns boolean
    if pid < 0 or pid >= 10 or heroId == 0 or heroId == 12 then
        return false
    endif
    return LoadBoolean(WOS_VetTable, pid, heroId)
endfunction

// Bought priority (the buyers list); WOS_HasPriorityPick adds the 50-games veterans.
function WOS_HasBoughtPick takes integer pid, integer heroId returns boolean
    local string n
    if pid < 0 or pid >= 10 or heroId == 0 or heroId == 12 then
        return false
    endif
    if WOS_PriorityAnyHero(pid) then
        return true
    endif
    set n = StringCase(FramePlayerFirstName[pid], false)
    if heroId == Ricardo_ID and (n == "c130" or n == "demetriusbr" or n == "knox0x1" or n == "kn0x0x1" or n == "cruia" or n == "voteee") then
        return true
    endif
    // 04.12: C130 - only Ricardo (above) and Milim, no other buyer perks.
    if n == "c130" then
        return heroId == Milim_ID
    endif
    if n == "soul" then
        return heroId == Frieren_ID or heroId == Nahida_ID or heroId == Altair_ID
    elseif n == "mato" then
        return heroId == Kirito_ID
    elseif n == "head" then
        return heroId == AlterSaber_ID
    elseif n == "luxun" then
        return heroId == BazzB_ID or heroId == Takeshi_ID or heroId == Bambietta_ID
    elseif n == "soldierpl" or n == "soldierspl" then
        return heroId == Frostnova_ID or heroId == Patriot_ID or heroId == Chen_ID
    elseif n == "chungabunga" then
        return heroId == Mahoraga_ID
    elseif n == "dspk" then
        return heroId == Inori_ID
    elseif n == "hansel" then
        return heroId == Alucard_ID or heroId == Starrk_ID or heroId == Barragan_ID or heroId == Harribel_ID or heroId == Crocodile_ID or heroId == Ainz_ID
    elseif n == "dizmus" then
        return heroId == Asta_ID
    endif
    return false
endfunction

// 03.12b: who may protect a hero from bans - the 3 VIPs (any hero) and buyers (one of
// their own heroes). 04.12: Ricardo buyers (C130, DemetriusBR, Knox, Cruia, voteee) may protect
// Ricardo too (they still get no other buyer perks, e.g. no x2 UI matches).
function WOS_IsProtectBuyer takes integer pid returns boolean
    local string n
    if WOS_PriorityAnyHero(pid) then
        return true
    endif
    if pid < 0 or pid >= 10 then
        return false
    endif
    set n = StringCase(FramePlayerFirstName[pid], false)
    // 08.12: Ricardo-only buyers (DemetriusBR, Knox, Cruia, voteee) keep the early pick but no protection.
    if n == "c130" then
        return true
    endif
    return n == "soul" or n == "mato" or n == "head" or n == "luxun" or n == "soldierpl" or n == "soldierspl" or n == "chungabunga" or n == "dspk" or n == "hansel" or n == "dizmus"
endfunction

function WOS_HasPriorityPick takes integer pid, integer heroId returns boolean
    return WOS_HasBoughtPick(pid, heroId) // OFF-0312d VET50: or WOS_IsVeteranHero(pid, heroId)
endfunction


function WOS_CanProtectHero takes integer pid, integer heroId returns boolean
    local string n
    // 08.12: Ricardo - only C130 and Zesu may protect him (other Ricardo buyers: early pick only).
    if heroId == Ricardo_ID then
        if pid < 0 or pid >= 10 then
            return false
        endif
        set n = StringCase(FramePlayerFirstName[pid], false)
        return n == "c130" or n == "zesu" or n == "soul" // 08.12b: Soul = Zesu perks
    endif
    if WOS_PriorityAnyHero(pid) then
        return heroId != 0 and heroId != 12
    endif
    // 04.12: Ricardo is protectable by its buyers (WOS_HasBoughtPick is true for Ricardo only for them).
    return WOS_IsProtectBuyer(pid) and WOS_HasBoughtPick(pid, heroId)
endfunction

function WOS_CanPriorityConfirm takes integer pid, integer heroId returns boolean
    if heroId == 0 or heroId == 12 then
        return false
    endif
    return WOS_HasPriorityPick(pid, heroId) or (pid >= 0 and pid < 10 and heroId == WOS_PriorityGranted[pid])
endfunction

// 03.12c: buyers (their heroes) and the top 3 (any hero) may confirm from the start of the preparation,
// except while the ban roulette spins (BanPhaseActive). 50-games veterans wait for the priority second.
// Priority / early pick never protects a hero from bans (protection = crown button only).
// 04.12: no early pick while bans are open - only in the "Time to pick" countdown after the roulette
// (CanPickRandom = 1 is set by EndBanPhase), so a pick can no longer cancel ban proposals.
function WOS_CanEarlyPick takes integer pid, integer heroId returns boolean
    if PickPhaseActive or BanPhaseActive or not BanPhaseTriggered or CanPickRandom == 0 or TestMode or CaptainDraftMode then
        return false
    endif
    if pid < 0 or pid >= 10 or TestUnitPickMode[pid] != 0 or not IsHeroAvailableForPick(heroId) then
        return false
    endif
    if WOS_PriorityWindow and WOS_CanPriorityConfirm(pid, heroId) then
        return true
    endif
    return WOS_HasBoughtPick(pid, heroId)
endfunction

function WOS_IsHeroProtected takes integer heroId returns boolean
    local integer i = 0
    if heroId == 0 or heroId == 12 then
        return false
    endif
    loop
        exitwhen i >= 10
        if WOS_ProtectHero[i] == heroId then
            return true
        endif
        set i = i + 1
    endloop
    return false
endfunction

// Protection exists only while bans are proposed / rolled (not in Test / Captain Draft).
function WOS_ProtectPhase takes nothing returns boolean
    return not TestMode and not CaptainDraftMode and not PickPhaseActive and (not BanPhaseTriggered or BanPhaseActive)
endfunction

function IsHeroBanImmune takes integer heroId returns boolean
    if heroId == 0 or heroId == 12 then
        return false
    endif
    return heroId == BanImmuneHero1 or heroId == BanImmuneHero2 or heroId == BanImmuneHero3 or WOS_IsHeroProtected(heroId)
endfunction

function GetBanLockedHeroType takes integer page, integer slot returns integer
    return BanLockedHeroTypeBySlot[(page - 1) * 30 + slot]
endfunction


function ReloadHeroPage takes integer page, player p returns nothing
    local integer i = 0
    local integer id
    local integer pid = GetPlayerId(p)
    local integer lockedHeroId
    local boolean isProposed
    local boolean isImmuneLocked
    local boolean isDraftLocked
    local boolean frameEnabled
    local string iconPath
    local boolean anyHero = WOS_PriorityAnyHero(pid)
    local boolean protectPhase = WOS_ProtectPhase()
    local boolean glow
    local boolean mark
    loop
        exitwhen i == 30
        set id = GetHeroId(page, i)
        set glow = false
        set mark = false
        set lockedHeroId = 0
        set isProposed = false
        set isImmuneLocked = false
        set isDraftLocked = false
        set frameEnabled = false
        set iconPath = "ReplaceableTextures\\CommandButtons\\BTNHero_Placeholder"

        if id != 0 and id != 12 then
            set isProposed = BanProposalHero[pid] == id or IsHeroIdBanProposed(id, pid)
            if CaptainDraftMode then
                set isImmuneLocked = CaptainDraftStage == 1 and CaptainDraft_IsBanImmune(id)
            else
                // 03.12: a VIP-protected hero glows instead of greying out
                set isImmuneLocked = not TestMode and IsHeroBanImmune(id) and not WOS_IsHeroProtected(id) and (not BanPhaseTriggered or BanPhaseActive)
            endif
            set isDraftLocked = CaptainDraftMode and CaptainDraft_HeroUsed(id)
            set iconPath = BlzGetAbilityIcon(id)
            if isProposed or isImmuneLocked or isDraftLocked then
                set iconPath = ConvertBTNtoDISBTN(iconPath)
                // 03.12: Uriska/Zesu/ThunderGear may open a proposed hero to protect it
                if isProposed and not isImmuneLocked and not isDraftLocked and protectPhase and not BanPhaseTriggered and WOS_CanProtectHero(pid, id) then
                    set frameEnabled = true
                endif
            else
                set frameEnabled = true
            endif
            set glow = protectPhase and WOS_IsHeroProtected(id)
            set mark = not anyHero and WOS_HasPriorityPick(pid, id)
        elseif id == 12 then
            set lockedHeroId = GetBanLockedHeroType(page, i)
            if lockedHeroId != 0 then
                set iconPath = ConvertBTNtoDISBTN(BlzGetAbilityIcon(lockedHeroId))
            else
                set iconPath = "ReplaceableTextures\\CommandButtons\\BTNCancel"
            endif
        endif

        if GetLocalPlayer() == p then
            call WUI_ThemeTexture(FRAME_ICON2[i], iconPath, 0, false)
            call BlzFrameSetEnable(FRAME_ICON[i], frameEnabled)
            if WOS_ProtectGlow[i] != null then
                call BlzFrameSetVisible(WOS_ProtectGlow[i], glow)
                call BlzFrameSetVisible(WOS_PriorityMark[i], mark)
            endif
        endif
        set i = i + 1
    endloop
    if GetLocalPlayer() == p and WOS_ProtectButton != null then
        call BlzFrameSetVisible(WOS_ProtectButton, WOS_IsProtectBuyer(pid) and protectPhase and not BanPhaseTriggered and not IsObserverSlot(pid))
        call BlzFrameSetVisible(WOS_PrioChoiceButton, WOS_PriorityAnyHero(pid) and not TestMode and not CaptainDraftMode and not PickPhaseActive and not IsObserverSlot(pid))
        if WOS_PriorityChoice[pid] != 0 then
            call WUI_ThemeTexture(WOS_PrioChoiceIcon, BlzGetAbilityIcon(WOS_PriorityChoice[pid]), 0, false)
        else
            call WUI_ThemeTexture(WOS_PrioChoiceIcon, "ReplaceableTextures\\CommandButtons\\BTNHero_Placeholder", 0, false)
        endif
    endif
endfunction
function RefreshAllPlayersHeroPage takes nothing returns nothing
    local integer i = 0
    loop
        exitwhen i == 15
        if GetPlayerSlotState( Player( i ) ) == PLAYER_SLOT_STATE_PLAYING and GetPlayerController( Player( i ) ) == MAP_CONTROL_USER then
        call ReloadHeroPage(PlayerFrameCurrentPage_ID[i], Player(i))
        endif
        set i = i + 1
    endloop
endfunction

globals
    hashtable WOS_PreviewTable = InitHashtable()
    framehandle array WOS_PreviewButton
    // Client presentation only; never used to choose, create or modify a hero.
    integer WOS_PreviewHero = 0
    integer WOS_PreviewForm = 0
    boolean WOS_PreviewReady = false
endglobals

function WOS_PreviewData takes integer heroId, integer form, string title, string portrait, integer q, integer w, integer e, integer r, integer t, integer f, integer g returns nothing
    local integer key = form * 32
    call SaveInteger(WOS_PreviewTable, heroId, -1, IMaxBJ(LoadInteger(WOS_PreviewTable, heroId, -1), form + 1))
    call SaveStr(WOS_PreviewTable, heroId, key, title)
    call SaveStr(WOS_PreviewTable, heroId, key + 1, portrait)
    call SaveInteger(WOS_PreviewTable, heroId, key + 10, q)
    call SaveInteger(WOS_PreviewTable, heroId, key + 11, w)
    call SaveInteger(WOS_PreviewTable, heroId, key + 12, e)
    call SaveInteger(WOS_PreviewTable, heroId, key + 13, r)
    call SaveInteger(WOS_PreviewTable, heroId, key + 14, t)
    call SaveInteger(WOS_PreviewTable, heroId, key + 15, f)
    call SaveInteger(WOS_PreviewTable, heroId, key + 16, g)
endfunction

// Per form (stride 32): title/portrait 0..1, formula form 2, ability IDs 10..16,
// key captions 17..23, explicit icons for reused ability IDs 24..30.
function WOS_PreviewLabels takes integer heroId, integer form, string a, string b, string c, string d, string e, string f, string g returns nothing
    local integer key = form * 32
    call SaveStr(WOS_PreviewTable, heroId, key + 17, a)
    call SaveStr(WOS_PreviewTable, heroId, key + 18, b)
    call SaveStr(WOS_PreviewTable, heroId, key + 19, c)
    call SaveStr(WOS_PreviewTable, heroId, key + 20, d)
    call SaveStr(WOS_PreviewTable, heroId, key + 21, e)
    call SaveStr(WOS_PreviewTable, heroId, key + 22, f)
    call SaveStr(WOS_PreviewTable, heroId, key + 23, g)
endfunction

// Local presentation only. No unit mutation, frame creation or trigger dispatch.
function WOS_PreviewRender takes nothing returns nothing
    local integer i = 0
    local integer count = LoadInteger(WOS_PreviewTable, WOS_PreviewHero, -1)
    local integer key = WOS_PreviewForm * 32
    local integer guide = LoadInteger(WOS_PreviewTable, WOS_PreviewHero, key + 2)
    local integer abilityId
    local string label
    local string title
    local string details
    local string icon
    local string variant
    if not WOS_PreviewReady then
        return
    endif
    loop
        exitwhen i >= 8
        call BlzFrameSetVisible(WOS_PreviewButton[i], count > 1 and i < count)
        if count > 1 and i < count then
            set title = LoadStr(WOS_PreviewTable, WOS_PreviewHero, i * 32)
            call WUI_SetButtonCaption(WOS_PreviewButton[i], title)
            if title == "Alternative" then
                call WUI_SetButtonTextScale(WOS_PreviewButton[i], 0.47)
            else
                call WUI_SetButtonTextScale(WOS_PreviewButton[i], 0.62)
            endif
            call WUI_SetToggleState(WOS_PreviewButton[i], i == WOS_PreviewForm)
        endif
        set i = i + 1
    endloop
    if count > 0 then
        call WUI_ThemeTexture(FRAME_HeroModel, LoadStr(WOS_PreviewTable, WOS_PreviewHero, key + 1), 0, true)
    endif
    set i = 0
    loop
        exitwhen i >= 7
        set label = LoadStr(WOS_PreviewTable, WOS_PreviewHero, key + 17 + i)
        if label == null or label == "" then
            set label = SubString("QWERTFG", i, i + 1)
        endif
        call WUI_ThemeText(FRAME_AbiText[i], label)
        set abilityId = LoadInteger(WOS_PreviewTable, WOS_PreviewHero, key + 10 + i)
        call BlzFrameSetVisible(FRAME_ICON5[i], count == 0 or abilityId != 0)
        call BlzFrameSetEnable(FRAME_ICON5[i], count == 0 or abilityId != 0)
        if abilityId != 0 then
            set icon = LoadStr(WOS_PreviewTable, WOS_PreviewHero, key + 24 + i)
            if icon == null or icon == "" then
                set icon = BlzGetAbilityIcon(abilityId)
            endif
            call WUI_ThemeTexture(FRAME_ICON6[i], icon, 0, true)
            set title = BlzGetAbilityResearchTooltip(abilityId, 0)
            set details = BlzGetAbilityResearchExtendedTooltip(abilityId, 0)
            if title == null or title == "" or title == "Tool tip missing!" then
                set title = BlzGetAbilityTooltip(abilityId, 0)
            endif
            // Ch'en's non-learnable forms retain legacy research text in the editor.
            if details == null or details == "" or details == "Tool tip missing!" or (WOS_PreviewHero == 'H02P' and WOS_PreviewForm > 0) then
                set details = BlzGetAbilityExtendedTooltip(abilityId, 0)
            endif
            if guide > 0 then
                set variant = AAUniversalTooltips_GetFormGuide(abilityId, guide)
                if variant != null and variant != "" then
                    set details = variant
                endif
            endif
            if abilityId == GojoRCancel_ID then
                set details = "End the active domain early."
            endif
            call WUI_ThemeText(FRAME_AbilityTooltipText[i], title + "|n|n" + details)
        elseif count > 0 then
            call WUI_ThemeText(FRAME_AbilityTooltipText[i], "")
        endif
        set i = i + 1
    endloop
endfunction

function WOS_PreviewSelect takes integer heroId returns nothing
    set WOS_PreviewHero = heroId
    set WOS_PreviewForm = 0
    call WOS_PreviewRender()
endfunction

function WOS_PreviewClear takes nothing returns nothing
    call WOS_PreviewSelect(0)
endfunction

function ReloadAfterPick takes player p returns nothing
    local integer k = 0
    local integer k3 = 0
    local integer k2 = 0
    local integer pid = GetPlayerId(p)
    local integer result = -1
    set k = 1
    loop
        exitwhen k > 6 or result != -1
        set k3 = 0
        loop
            exitwhen k3 == 30 or result != -1
            if PlayerFrameCurrent_ID[pid] == GetHeroId(k, k3) then
                set result = k3
                call SetHeroId(k, k3, 12)
            endif
            set k3 = k3 + 1
        endloop
        set k = k + 1
    endloop
    if result != -1 then
        set k2 = 0
        loop
            exitwhen k2 == 15
            if PlayerFrameCurrentPage_ID[pid] == PlayerFrameCurrentPage_ID[k2] then
                if GetLocalPlayer() == Player(k2) then
                    call WUI_ThemeTexture(FRAME_ICON2[result], "ReplaceableTextures\\CommandButtons\\BTNCancel", 0, false)
                    call BlzFrameSetEnable(FRAME_ICON[result], false)
                endif
            endif
            set k2 = k2 + 1
        endloop
    endif
    set k = 0
    loop
        exitwhen k == 10
        if k != pid then
            if PlayerFrameCurrent_ID[pid] == PlayerFrameCurrent_ID[k] then
                set PlayerFrameCurrent_ID[k] = 0
                if GetLocalPlayer() == Player(k) then
                    call WUI_ThemeTexture(FRAME_ICON6[0], "ReplaceableTextures\\CommandButtons\\BTNSelectHeroOn", 0, false)
                    call WUI_ThemeTexture(FRAME_ICON6[1], "ReplaceableTextures\\CommandButtons\\BTNSelectHeroOn", 0, false)
                    call WUI_ThemeTexture(FRAME_ICON6[2], "ReplaceableTextures\\CommandButtons\\BTNSelectHeroOn", 0, false)
                    call WUI_ThemeTexture(FRAME_ICON6[3], "ReplaceableTextures\\CommandButtons\\BTNSelectHeroOn", 0, false)
                    call WUI_ThemeTexture(FRAME_ICON6[4], "ReplaceableTextures\\CommandButtons\\BTNSelectHeroOn", 0, false)
                    call WUI_ThemeTexture(FRAME_ICON6[5], "ReplaceableTextures\\CommandButtons\\BTNSelectHeroOn", 0, false)
                    call WUI_ThemeTexture(FRAME_ICON6[6], "ReplaceableTextures\\CommandButtons\\BTNSelectHeroOn", 0, false)
                    call BlzFrameSetVisible(FRAME_ICON5[5], true)
                    call BlzFrameSetVisible(FRAME_ICON5[6], true)
                    call BlzFrameSetVisible(FRAME_PlayerPickDifficultPlate, false)
                    call BlzFrameSetVisible(FRAME_PlayerPickAnimePlate, false)
                    call BlzFrameSetVisible(FRAME_ICON6[5], true)
                    call BlzFrameSetVisible(FRAME_ICON6[6], true)
                    call BlzFrameSetEnable(FRAME_ICON5[5], true)
                    call BlzFrameSetEnable(FRAME_ICON5[6], true)
                    call WUI_ThemeTexture(FRAME_HeroModel, "Textures\\black32.blp", 0, false)
                    call BlzFrameSetVisible(FRAME_HeroAttribute, false)
                    call BlzFrameSetVisible(FRAME_HeroAttackType, false)
                    call BlzFrameSetVisible(FRAME_HeroStr, false)
                    call WOS_ShowPickStatDecor(false)
                    call BlzFrameSetVisible(FRAME_HeroAgi, false)
                    call BlzFrameSetVisible(FRAME_HeroInt, false)
                    call BlzFrameSetVisible(FRAME_HeroAtk, false)
                    call BlzFrameSetVisible(FRAME_HeroArmor, false)
                    call BlzFrameSetVisible(FRAME_HeroMS, false)
                    call BlzFrameSetVisible(FRAME_HeroAS, false)
                    call WUI_SetButtonCaption(FRAME_HeroName, "Hero Name")
                call WOS_PreviewClear()
                endif
//call ReloadHeroPage(PlayerFrameCurrentPage_ID[k], Player(k))
            endif

        endif
        set k = k + 1
    endloop
   
endfunction

// Тоджи не использует ману. Один общий таймер обслуживает все игровые слоты,
// поэтому повторный выбор и смена владельца не создают новые таймеры.
function TojiZeroManaPeriodic takes nothing returns nothing
    local integer pid = 0
    local unit u

    loop
        exitwhen pid >= 10
        set u = Hero[pid]

        if u != null and GetUnitTypeId(u) == Toji_ID then
            // Сначала убираем максимум, затем текущее значение.
            // Это исправляет повторное появление маны после снятия предметов
            // с интеллектом и пересчёта максимального запаса маны.
            call BlzSetUnitMaxMana(u, 0)
            call SetUnitState(u, UNIT_STATE_MANA, 0.0)
        endif

        set pid = pid + 1
    endloop

    set u = null
endfunction

function TojiStartZeroMana takes unit u returns nothing
    if u == null or GetUnitTypeId(u) != Toji_ID then
        return
    endif

    // Обнуляем сразу при создании, не ожидая первого тика.
    call BlzSetUnitMaxMana(u, 0)
    call SetUnitState(u, UNIT_STATE_MANA, 0.0)

    if TojiZeroManaTimer == null then
        set TojiZeroManaTimer = CreateTimer()
        call TimerStart(TojiZeroManaTimer, 0.10, true, function TojiZeroManaPeriodic)
    endif
endfunction

function CaptainDraft_ClearHeroPreview takes integer pid returns nothing
    local integer i = 0
    if pid < 0 or pid >= 10 or GetLocalPlayer() != Player(pid) then
        return
    endif
    loop
        exitwhen i >= 7
        call WUI_ThemeTexture(FRAME_ICON6[i], "ReplaceableTextures\\CommandButtons\\BTNSelectHeroOn", 0, false)
        set i = i + 1
    endloop
    call BlzFrameSetVisible(FRAME_ICON5[5], true)
    call BlzFrameSetVisible(FRAME_ICON5[6], true)
    call BlzFrameSetVisible(FRAME_ICON6[5], true)
    call BlzFrameSetVisible(FRAME_ICON6[6], true)
    call BlzFrameSetEnable(FRAME_ICON5[5], true)
    call BlzFrameSetEnable(FRAME_ICON5[6], true)
    call WUI_ThemeTexture(FRAME_HeroModel, "Textures\\black32.blp", 0, false)
    call BlzFrameSetVisible(FRAME_HeroAttribute, false)
    call BlzFrameSetVisible(FRAME_HeroAttackType, false)
    call BlzFrameSetVisible(FRAME_HeroStr, false)
    call WOS_ShowPickStatDecor(false)
    call BlzFrameSetVisible(FRAME_HeroAgi, false)
    call BlzFrameSetVisible(FRAME_HeroInt, false)
    call BlzFrameSetVisible(FRAME_HeroAtk, false)
    call BlzFrameSetVisible(FRAME_HeroArmor, false)
    call BlzFrameSetVisible(FRAME_HeroMS, false)
    call BlzFrameSetVisible(FRAME_HeroAS, false)
    call BlzFrameSetVisible(FRAME_PlayerPickDifficultPlate, false)
    call BlzFrameSetVisible(FRAME_PlayerPickAnimePlate, false)
    call WUI_SetButtonCaption(FRAME_HeroName, "Hero Name")
                call WOS_PreviewClear()
endfunction

function CaptainDraft_ApplyPending takes nothing returns nothing
    local integer i = 0
    local integer selectedHero = 0

    if CaptainDraftFinished then
        call CaptainDraft_CloseUI()
    endif

    if CaptainDraftPagesDirty then
        set CaptainDraftPagesDirty = false
        // Clear stale previews before rebuilding the page. ReloadHeroPage
        // disables every hero already banned or picked by Captain Draft.
        set i = 0
        loop
            exitwhen i >= 10
            set selectedHero = PlayerFrameCurrent_ID[i]
            if selectedHero != 0 and selectedHero != 12 and CaptainDraft_HeroUsed(selectedHero) then
                set PlayerFrameCurrent_ID[i] = 0
                call CaptainDraft_ClearHeroPreview(i)
            endif
            set i = i + 1
        endloop
        call RefreshAllPlayersHeroPage()
        set i = 0
    endif

    if CaptainDraftPostCreatePending then
        set CaptainDraftPostCreatePending = false
        loop
            exitwhen i >= 10
            if Hero[i] != null then
                call TojiStartZeroMana(Hero[i])
            endif
            set i = i + 1
        endloop
    endif
endfunction


// Закрывает существующий экран выбора, не удаляя основного героя игрока.
function TestUnit_CloseHeroPicker takes player p returns nothing
    local integer pid = GetPlayerId(p)
    local integer mode = TestUnitPickMode[pid]
    local unit selected = null

    if TestUnit_IsDummy(HeroChosen[pid]) and TestDummyMode[GetPlayerId(GetOwningPlayer(HeroChosen[pid]))] == mode then
        // The dummy just created (or replaced) by this picker.
        set selected = HeroChosen[pid]
    elseif mode == TestUnitPickAlly then
        set selected = TestAllyUnit
    else
        set selected = TestUnit
    endif

    set TestUnitPickMode[pid] = 0
    set PlayerFrameCurrent_ID[pid] = 0
    call HideBottomUI(p, false)

    if GetLocalPlayer() == p then
        call BlzFrameSetVisible(FRAME_MAIN, false)
        call BlzFrameSetVisible(FRAME_StatusHeroMain, true)
        call BlzFrameSetVisible(FRAME_StatusHeroMain2, true)
        call BlzFrameSetVisible(FRAME_StatusHeroMain3, true)
        call BlzFrameSetVisible(FRAME_StatusHeroMain4, true)
        call BlzFrameSetEnable(FRAME_Pick[3], true)
    endif

    if selected != null then
        set HeroChosen[pid] = selected
        call RecommenedItems(p)
        call SelectUnitForPlayerSingle(selected, p)
    endif

    set selected = null
endfunction

function TestUnit_OpenHeroPicker takes player p, integer mode returns nothing
    local integer pid = GetPlayerId(p)

    if TestMode == false or Hero[pid] == null then
        return
    endif

    // Эти два слота используются как владельцы тестовых героев.
    if IsObserverSlot(pid) or pid == TestUnitPlayerId or pid == TestAllyUnitPlayerId then
        call DisplayTimedTextToPlayer(p, 0, 0, 3, "Players 2 and 7 are reserved for test heroes")
        return
    endif

    set TestUnitPickMode[pid] = mode
    set PlayerFrameCurrent_ID[pid] = 0
    if PlayerFrameCurrentPage_ID[pid] < 1 or PlayerFrameCurrentPage_ID[pid] > 6 then
        set PlayerFrameCurrentPage_ID[pid] = 1
    endif

    // В тестовом режиме разрешаем использовать для теста тип своего героя.
    call GetMainId(GetUnitTypeId(Hero[pid]))
    call HideBottomUI(p, true)
    set Shop_Active[pid] = false
    call WUI_SetShopRmb(pid, false)

    if GetLocalPlayer() == p then
        call BlzFrameSetVisible(FRAME_ShopMAIN, false)
        call BlzFrameSetVisible(FRAME_MAIN, true)
        call BlzFrameSetVisible(FRAME_StatusHeroMain, false)
        call BlzFrameSetVisible(FRAME_StatusHeroMain2, false)
        call BlzFrameSetVisible(FRAME_StatusHeroMain4, true)
        call BlzFrameSetEnable(FRAME_Pick[2], true)
        call BlzFrameSetEnable(FRAME_Pick[3], false)
        call BlzFrameSetEnable(FRAME_Pick[4], false)
    endif

    call ReloadHeroPage(PlayerFrameCurrentPage_ID[pid], p)
endfunction

function TestUnit_ToggleHeroPicker takes player p, integer mode returns nothing
    local integer pid = GetPlayerId(p)

    if TestUnitPickMode[pid] == mode then
        call TestUnit_CloseHeroPicker(p)
    else
        call TestUnit_OpenHeroPicker(p, mode)
    endif
endfunction

// Настраивает отношение владельца тестового героя к управляющему игроку.
function TestUnit_ConfigureControl takes player controller, integer ownerId, boolean allied returns nothing
    local player owner = Player(ownerId)
    local player previousController = TestDummyController[ownerId]
    local integer mode = TestUnitPickEnemy
    local integer i = 0

    if allied then
        set mode = TestUnitPickAlly
    endif
    if previousController == null then
        if ownerId == TestAllyUnitPlayerId then
            set previousController = TestAllyUnitController
        elseif ownerId == TestUnitPlayerId then
            set previousController = TestUnitController
        endif
    endif

    if previousController != null and previousController != controller then
        call SetPlayerAlliance(owner, previousController, ALLIANCE_SHARED_VISION, false)
        call SetPlayerAlliance(previousController, owner, ALLIANCE_SHARED_VISION, false)
        call SetPlayerAlliance(owner, previousController, ALLIANCE_SHARED_CONTROL, false)
        call SetPlayerAlliance(owner, previousController, ALLIANCE_SHARED_ADVANCED_CONTROL, false)
    endif

     call SetPlayerAlliance(owner, controller, ALLIANCE_PASSIVE, allied)
     call SetPlayerAlliance(controller, owner, ALLIANCE_PASSIVE, allied)
     // Native shared sight follows real positions continuously, including enemy tests.
     call SetPlayerAlliance(owner, controller, ALLIANCE_SHARED_VISION, true)
     call SetPlayerAlliance(controller, owner, ALLIANCE_SHARED_VISION, true)
     call SetPlayerAlliance(Player(TestUnitPlayerId), Player(TestAllyUnitPlayerId), ALLIANCE_SHARED_VISION, true)
     call SetPlayerAlliance(Player(TestAllyUnitPlayerId), Player(TestUnitPlayerId), ALLIANCE_SHARED_VISION, true)
     call SetPlayerAlliance(owner, controller, ALLIANCE_SHARED_CONTROL, true)
     // Checkpoint 24: plain shared control only - advanced control made the
     // stock "Team resources" board pop up at the top right.
     call SetPlayerAlliance(owner, controller, ALLIANCE_SHARED_ADVANCED_CONTROL, false)

    // Several dummies: same-mode dummies are allies, enemy vs ally dummies fight.
    loop
        exitwhen i >= 10
        if i != ownerId and TestDummyMode[i] != 0 and Hero[i] != null then
            call SetPlayerAlliance(owner, Player(i), ALLIANCE_PASSIVE, TestDummyMode[i] == mode)
            call SetPlayerAlliance(Player(i), owner, ALLIANCE_PASSIVE, TestDummyMode[i] == mode)
            call SetPlayerAlliance(owner, Player(i), ALLIANCE_SHARED_VISION, true)
            call SetPlayerAlliance(Player(i), owner, ALLIANCE_SHARED_VISION, true)
        endif
        set i = i + 1
    endloop

    set TestDummyController[ownerId] = controller
    if ownerId == TestAllyUnitPlayerId then
        set TestAllyUnitController = controller
    elseif ownerId == TestUnitPlayerId then
        set TestUnitController = controller
    endif

    set previousController = null
    set owner = null
endfunction

// Extra dummy owner: an empty slot without a real player, hero or other dummy.
// The reserved slot of the opposite mode stays free for its own dummy.
function TestUnit_ExtraSlotFree takes integer i, integer mode returns boolean
    if i < 0 or i >= 10 or Hero[i] != null or TestDummyMode[i] != 0 or IsActivePlayerSlot(i) then
        return false
    endif
    if mode == TestUnitPickAlly then
        return i != TestUnitPlayerId
    endif
    return i != TestAllyUnitPlayerId
endfunction

// Reserved slot (6 enemy / 1 ally) first; if it is taken, another free slot:
// enemies prefer the controller's opposite team, allies its own team.
// -1 = no free slot (the caller replaces an existing dummy).
function TestUnit_PickOwner takes integer pid, integer mode returns integer
    local integer reserved = TestUnitPlayerId
    local integer first = 5
    local integer i = 0
    if mode == TestUnitPickAlly then
        set reserved = TestAllyUnitPlayerId
    endif
    if TestDummyMode[reserved] == 0 and (Hero[reserved] == null or not IsActivePlayerSlot(reserved)) then
        return reserved
    endif
    // pid 0..4 = first team. Enemy: other team first; ally: same team first.
    if (pid < 5) == (mode == TestUnitPickAlly) then
        set first = 0
    endif
    loop
        exitwhen i >= 10
        if TestUnit_ExtraSlotFree(ModuloInteger(first + i, 10), mode) then
            return ModuloInteger(first + i, 10)
        endif
        set i = i + 1
    endloop
    return -1
endfunction

// Пересоздание по rawcode переносит модель и способности выбранного героя.
// Слот занят → новый даммик на свободном игроке; свободных нет → заменяется
// выбранный даммик этого типа (иначе даммик зарезервированного слота).
function TestUnit_CreateSelectedHero takes player controller, integer heroId, integer mode returns nothing
    local integer pid = GetPlayerId(controller)
    local integer ownerId = TestUnitPlayerId
    local boolean allied = false
    local unit oldUnit = null
    local unit created
    local unit chosen = HeroChosen[pid]
    local real offset = 700.0
    local real x = GetRectCenterX(gg_rct_Pick)
    local real y = GetRectCenterY(gg_rct_Pick)
    local real facing = 0.0
    local integer extra = 0
    local integer i = 0

    if IsObserverSlot(GetPlayerId(controller)) then
        return
    endif
    if mode == TestUnitPickAlly then
        set ownerId = TestAllyUnitPlayerId
        set allied = true
        set offset = 300.0
    endif

    set i = TestUnit_PickOwner(pid, mode)
    if i >= 0 then
        set ownerId = i
    elseif chosen != null and TestUnit_IsDummy(chosen) and TestDummyMode[GetPlayerId(GetOwningPlayer(chosen))] == mode then
        set ownerId = GetPlayerId(GetOwningPlayer(chosen))
        set oldUnit = chosen
    elseif allied then
        set oldUnit = TestAllyUnit
    else
        set oldUnit = TestUnit
    endif
    if oldUnit == null and TestDummyMode[ownerId] != 0 then
        set oldUnit = Hero[ownerId]
    endif
    set chosen = null

    // Each further dummy of a mode stands a bit further along the line.
    set i = 0
    loop
        exitwhen i >= 10
        if i != ownerId and TestDummyMode[i] == mode and Hero[i] != null then
            set extra = extra + 1
        endif
        set i = i + 1
    endloop

    if Hero[pid] != null then
        set x = GetUnitX(Hero[pid]) - offset
        set y = GetUnitY(Hero[pid]) + I2R(extra) * 180.0
    endif

    // При смене типа сохраняем позицию и направление соответствующего тестового героя.
    if oldUnit != null then
        set x = GetUnitX(oldUnit)
        set y = GetUnitY(oldUnit)
        set facing = GetUnitFacing(oldUnit)
        if GetUnitTypeId(oldUnit) == Erza_ID then
            call ErzaF_Start(oldUnit)
        endif
        call WUI_ReleaseHeroMeters(ownerId)
        call RemoveUnit(oldUnit)
    elseif Hero[ownerId] != null then
        call WUI_ReleaseHeroMeters(ownerId)
        call RemoveUnit(Hero[ownerId])
    endif

    set Hero[ownerId] = null
    set level_id[ownerId] = 0
    if ownerId == TestAllyUnitPlayerId then
        set TestAllyUnit = null
    elseif ownerId == TestUnitPlayerId then
        set TestUnit = null
    endif

    set created = CreateUnit(Player(ownerId), heroId, x, y, facing)
    set Hero[ownerId] = created
    set TestDummyMode[ownerId] = mode
    call BlzSetUnitRealField(created, UNIT_RF_SIGHT_RADIUS, 1800.0)
    call Crocodile_InitializeHero(created)
    if ownerId == TestAllyUnitPlayerId then
        set TestAllyUnit = created
    elseif ownerId == TestUnitPlayerId then
        set TestUnit = created
    endif

    // 35-й уровень даёт LearnHeroSpells достаточно очков для всех навыков.
    call SetHeroLevel(created, 35, false)
    call SetFlyInit(created)
    call LearnHeroSpells(created)
    static if LIBRARY_ChenSpells then
        call Chen_Request(created)
    endif
    call TojiStartZeroMana(created)
    call BlzSetUnitMaxHP(created, 100000)
    if heroId != Toji_ID then
        call BlzSetUnitMaxMana(created, 1000)
        call SetMpCurrent(created, 9999)
    endif
    call SetHpCurrent(created, 99999999)
    call TestUnit_ConfigureControl(controller, ownerId, allied)

    // Сохраняем прежнее поведение союзной Erza и оставляем союзного тестового
    // героя с половиной здоровья для проверки лечения и защитных способностей.
    if allied then
        if heroId == Erza_ID then
            call IssueImmediateOrder(created, "acidbomb")
        endif
        call DamageSource(-3)
        call dmgmag(Hero[pid], created, GetUnitState(created, UNIT_STATE_MAX_LIFE) * 0.5)
    endif

    set HeroChosen[pid] = created
    call EUTU2_3(EffectSpawn("Abilities\\Spells\\Human\\MassTeleport\\MassTeleportTarget.mdl", x, y, facing, 0.85, 1.45, 0), 2.5, 0, created)

    set created = null
    set oldUnit = null
endfunction

// 03.12: "-remove" (TestMode) - deletes the selected enemy or allied test dummy and frees its player slot.
function TestUnit_RemoveSelected takes player controller returns nothing
    local integer pid = GetPlayerId(controller)
    local unit u = HeroChosen[pid]
    local integer ownerId
    local player owner
    local player ctrl
    local integer i = 0
    if not TestMode or u == null or not TestUnit_IsDummy(u) then
        call DisplayTimedTextToPlayer(controller, 0, 0, 3, "|cfff4f8fc-remove:|r select an enemy or allied test dummy first.")
        set u = null
        return
    endif
    set ownerId = GetPlayerId(GetOwningPlayer(u))
    set owner = Player(ownerId)
    call DestroyEffect(AddSpecialEffect("Abilities\\Spells\\Human\\MassTeleport\\MassTeleportCaster.mdl", GetUnitX(u), GetUnitY(u)))
    if GetUnitTypeId(u) == Erza_ID then
        call ErzaF_Start(u)
    endif
    call WUI_ReleaseHeroMeters(ownerId)
    call RemoveUnit(u)
    set Hero[ownerId] = null
    set level_id[ownerId] = 0
    set TestDummyMode[ownerId] = 0
    if ownerId == TestAllyUnitPlayerId then
        set TestAllyUnit = null
    elseif ownerId == TestUnitPlayerId then
        set TestUnit = null
    endif
    // revoke the control / vision given to its controller
    set ctrl = TestDummyController[ownerId]
    if ctrl != null then
        call SetPlayerAlliance(owner, ctrl, ALLIANCE_SHARED_CONTROL, false)
        call SetPlayerAlliance(owner, ctrl, ALLIANCE_SHARED_ADVANCED_CONTROL, false)
        call SetPlayerAlliance(owner, ctrl, ALLIANCE_SHARED_VISION, false)
        call SetPlayerAlliance(ctrl, owner, ALLIANCE_SHARED_VISION, false)
    endif
    set TestDummyController[ownerId] = null
    // nobody keeps the removed dummy as the selected test hero
    loop
        exitwhen i >= bj_MAX_PLAYERS
        if HeroChosen[i] == u then
            set HeroChosen[i] = Hero[i]
        endif
        set i = i + 1
    endloop
    call DisplayTimedTextToPlayer(controller, 0, 0, 3, "|cfff4f8fc-remove:|r test dummy removed.")
    set u = null
    set owner = null
    set ctrl = null
endfunction
function RandomPick takes player p returns nothing
    local integer i = 0
    local integer id = 0
    local integer k = GetRandomInt(0, 9)
    local integer k2 = 0
    local integer k3 = 0
    local integer pid = GetPlayerId(p)
    local real BaseX = GetRectCenterX(gg_rct_Pick)
    local real BaseY = GetRectCenterY(gg_rct_Pick)
    local boolean canShowSwap = IsAllyExist(p) or TestMode == true or CaptainDraftPreRoundUnlimitedSwap
    if IsObserverSlot(pid) then
        return
    endif
    if Hero[pid] == null and GetPlayerSlotState( Player( pid ) ) == PLAYER_SLOT_STATE_PLAYING and GetPlayerController( Player( pid ) ) == MAP_CONTROL_USER then
        // Reservoir sampling: Р В Р Р‹Р В РІР‚С™Р В Р’В Р вЂ™Р’В°Р В Р’В Р В РІР‚В Р В Р’В Р В РІР‚В¦Р В Р’В Р РЋРІР‚СћР В Р’В Р РЋР’ВР В Р’В Р вЂ™Р’ВµР В Р Р‹Р В РІР‚С™Р В Р’В Р В РІР‚В¦Р В Р’В Р РЋРІР‚Сћ Р В Р’В Р В РІР‚В Р В Р Р‹Р Р†Р вЂљРІвЂћвЂ“Р В Р’В Р вЂ™Р’В±Р В Р’В Р РЋРІР‚ВР В Р Р‹Р В РІР‚С™Р В Р’В Р вЂ™Р’В°Р В Р’В Р вЂ™Р’ВµР В Р Р‹Р Р†Р вЂљРЎв„ў Р В Р’В Р вЂ™Р’В»Р В Р Р‹Р В РІР‚в„–Р В Р’В Р вЂ™Р’В±Р В Р’В Р РЋРІР‚СћР В Р’В Р РЋРІР‚вЂњР В Р’В Р РЋРІР‚Сћ Р В Р’В Р СћРІР‚ВР В Р’В Р РЋРІР‚СћР В Р Р‹Р В РЎвЂњР В Р Р‹Р Р†Р вЂљРЎв„ўР В Р Р‹Р РЋРІР‚СљР В Р’В Р РЋРІР‚вЂќР В Р’В Р В РІР‚В¦Р В Р’В Р РЋРІР‚СћР В Р’В Р РЋРІР‚вЂњР В Р’В Р РЋРІР‚Сћ Р В Р’В Р РЋРІР‚вЂњР В Р’В Р вЂ™Р’ВµР В Р Р‹Р В РІР‚С™Р В Р’В Р РЋРІР‚СћР В Р Р‹Р В Р РЏ.
        // MaxHeroes Р В Р’В Р РЋРІР‚В Р В Р Р‹Р В РІР‚С™Р В Р Р‹Р РЋРІР‚СљР В Р Р‹Р Р†Р вЂљР Р‹Р В Р’В Р В РІР‚В¦Р В Р’В Р вЂ™Р’В°Р В Р Р‹Р В Р РЏ Р В Р Р‹Р Р†Р вЂљР’В Р В Р’В Р вЂ™Р’ВµР В Р’В Р РЋРІР‚вЂќР В Р’В Р РЋРІР‚СћР В Р Р‹Р Р†Р вЂљР Р‹Р В Р’В Р РЋРІР‚СњР В Р’В Р вЂ™Р’В° k == 0 ... k == 26 Р В Р’В Р вЂ™Р’В±Р В Р’В Р РЋРІР‚СћР В Р’В Р вЂ™Р’В»Р В Р Р‹Р В Р вЂ°Р В Р Р‹Р Р†РІР‚С™Р’В¬Р В Р’В Р вЂ™Р’Вµ Р В Р’В Р В РІР‚В¦Р В Р’В Р вЂ™Р’Вµ Р В Р’В Р В РІР‚В¦Р В Р Р‹Р РЋРІР‚СљР В Р’В Р вЂ™Р’В¶Р В Р’В Р В РІР‚В¦Р В Р Р‹Р Р†Р вЂљРІвЂћвЂ“.
        set i = 1
        set k = 0
        loop
            exitwhen i > 6
            set k3 = 0
            loop
                exitwhen k3 == 30
                set id = GetHeroId(i, k3)
                if id != 0 and id != 12 then
                    set k = k + 1
                    if GetRandomInt(1, k) == 1 then
                        set k2 = id
                    endif
                endif
                set k3 = k3 + 1
            endloop
            set i = i + 1
        endloop
        if k2 == 0 then
            call DisplayTimedTextToPlayer(p, 0, 0, 2, "No heroes available for random pick")
            return
        endif
        set PlayerFrameCurrentPage_ID[pid] = FindHeroPage(k2)
        if k2 == Hero_ID0[0] then
            set FRAME_PlayerPickString[pid] = "Raiden Ei"
            call MakeSoundLocal("war3mapimported\\Hero_Raiden_Intro3", p)
        elseif k2 == Hero_ID0[1] then
            call MakeSoundLocal("war3mapimported\\Hero_Neuvillette_Pick2", p)
            set FRAME_PlayerPickString[pid] = "Neuvillette"
        elseif k2 == Hero_ID0[2] then
            call MakeSoundLocal("war3mapimported\\Hero_Patriot_Pick5", p)
            set FRAME_PlayerPickString[pid] = "Patriot"
        elseif k2 == Hero_ID1[0] then
            call MakeSoundLocal("war3mapimported\\Hero_Kyoraku_Pick2", p)
            set FRAME_PlayerPickString[pid] = "Kyoraku Shunsui"
        elseif k2 == Hero_ID1[1] then
            call MakeSoundLocal("war3mapimported\\Hero_BazzB_Pick2", p)
            set FRAME_PlayerPickString[pid] = "BazzB"
        elseif k2 == Hero_ID1[2] then
            call MakeSoundLocal("war3mapimported\\Hero_Harribel_Pick1", p)
            set FRAME_PlayerPickString[pid] = "Harribel"
        elseif k2 == Hero_ID1[3] then
            call MakeSoundLocal("war3mapimported\\Hero_Barragan_Pick1", p)
            set FRAME_PlayerPickString[pid] = "Barragan"
        elseif k2 == Hero_ID1[4] then
            call MakeSoundLocal("war3mapimported\\Hero_Starrk_Pick3", p)
            set FRAME_PlayerPickString[pid] = "Starrk"
        elseif k2 == Hero_ID1[5] then
            call MakeSoundLocal("war3mapimported\\Hero_Bambietta_TT", p)
            set FRAME_PlayerPickString[pid] = "Bambietta"
        elseif k2 == Hero_ID2[0] then
            set k2 = Hero_ID2[0]
            call MakeSoundLocal("war3mapimported\\Hero_Natsu_Pick3", p)
            set FRAME_PlayerPickString[pid] = "Natsu Dragneel"
            set NatsuPicked = true
        elseif k2 == Hero_ID2[1] then
            call MakeSoundLocal("war3mapimported\\Hero_Erza_Start2", p)
            set FRAME_PlayerPickString[pid] = "Erza Scarlet"
        elseif k2 == Hero_ID2[2] then
            call MakeSoundLocal("war3mapimported\\Hero_Brandish_Pick2", p)
            set FRAME_PlayerPickString[pid] = "Brandish"
        elseif k2 == Hero_ID2[3] then
            call MakeSoundLocal("war3mapimported\\Hero_Laxus_Pick2", p)
            set FRAME_PlayerPickString[pid] = "Laxus"
            set LaxusPicked = true
        elseif k2 == Hero_ID3[0] then
            call MakeSoundLocal("war3mapimported\\Hero_Akainu_Pick5", p)
            set FRAME_PlayerPickString[pid] = "Sakazuki Akainu"
        elseif k2 == Hero_ID4[0] then
            call MakeSoundLocal("war3mapimported\\Hero_Gojo_E3", p)
            set FRAME_PlayerPickString[pid] = "Satoru Gojo"
        elseif k2 == Hero_ID5[0] then
            call MakeSoundLocal("war3mapimported\\Hero_Tomioka_Pick2", p)
            set FRAME_PlayerPickString[pid] = "Giyu Tomioka"
        elseif k2 == Hero_ID5[1] then
            call MakeSoundLocal("war3mapimported\\Hero_AlterSaber_Pick5", p)
            set FRAME_PlayerPickString[pid] = "Alter Saber"
        elseif k2 == Hero_ID4[1] then
            call MakeSoundLocal("war3mapimported\\Hero_Kenjaku_Pick1", p)
            set FRAME_PlayerPickString[pid] = "Kenjaku"
        elseif k2 == Hero_ID5[2] then
            call MakeSoundLocal("war3mapimported\\Hero_Inori_Pick4", p)
            set FRAME_PlayerPickString[pid] = "Yuzuriha Inori"
        elseif k2 == Hero_ID5[3] then
            call MakeSoundLocal("war3mapimported\\Hero_Okarun_Pick2", p)
            set FRAME_PlayerPickString[pid] = "Okarun"
        elseif k2 == Hero_ID5[4] then
            call MakeSoundLocal("war3mapimported\\Hero_Tsuna_Pick5", p)
            set FRAME_PlayerPickString[pid] = "Tsuna"
        elseif k2 == Hero_ID5[5] then
            call MakeSoundLocal("war3mapimported\\Hero_Takeshi_Pick1", p)
            set FRAME_PlayerPickString[pid] = "Takeshi"
        elseif k2 == Hero_ID5[6] then
            call MakeSoundLocal("war3mapimported\\Hero_DarkShiki_R01", p)
            set FRAME_PlayerPickString[pid] = "DarkShiki"
        elseif k2 == Hero_ID5[7] then
            call MakeSoundLocal("war3mapimported\\Hero_Rimuru_Pick2", p)
            set FRAME_PlayerPickString[pid] = "Rimuru"
        elseif k2 == Hero_ID5[8] then
            call MakeSoundLocal("war3mapimported\\Hero_Alucard_Pick", p)
            set FRAME_PlayerPickString[pid] = "Alucard"
        elseif k2 == Hero_ID4[2] then
            call MakeSoundLocal("war3mapimported\\Hero_Mahoraga_Pick5", p)
            set FRAME_PlayerPickString[pid] = "Mahoraga"
        elseif k2 == Hero_ID4[3] then // 04.12: was Hero_ID4[2] (Mahoraga's slot) - Toji got Mahoraga's line
            call MakeSoundLocal("war3mapimported\\Hero_Toji_Pick5", p)
            set FRAME_PlayerPickString[pid] = "Toji"
        elseif k2 == Hero_ID5[9] then
            call MakeSoundLocal("war3mapimported\\Hero_Kirito_Pick2", p)
            set FRAME_PlayerPickString[pid] = "Kirito"
        elseif k2 == Hero_ID5[10] then
            call MakeSoundLocal("war3mapimported\\Hero_Asta_Pick2", p)
            set FRAME_PlayerPickString[pid] = "Asta"
        elseif k2 == Hero_ID5[11] then
            call MakeSoundLocal("war3mapimported\\Hero_Ainz_Pick1", p)
            set FRAME_PlayerPickString[pid] = "Ainz"
        elseif k2 == Hero_ID5[12] then
            call MakeSoundLocal("war3mapimported\\Hero_Frieren_Pick1", p)
            set FRAME_PlayerPickString[pid] = "Frieren"
        // HERO TRANSFER: Milim / RandomPick
        elseif k2 == Hero_ID5[13] then
            set FRAME_PlayerPickString[pid] = "Milim"
            call MakeSoundLocal("war3mapimported\\Hero_Milim_Pick1", p)
        // HERO TRANSFER: Crocodile / RandomPick
        elseif k2 == Hero_ID3[1] then
            set FRAME_PlayerPickString[pid] = "Crocodile"
            // 04.12: random played Pick1 (0.77 s clip reported as Patriot's voice); same line as the manual pick now.
            call MakeSoundLocal("war3mapimported\\Hero_Crocodile_Pick2", p)
        // HERO TRANSFER: Frostnova / RandomPick
        elseif k2 == Hero_ID0[3] then
            set FRAME_PlayerPickString[pid] = "Frostnova"
            call MakeSoundLocal("war3mapimported\\Hero_Frostnova_Pick1", p) // 06.12: random had no voice
        // HERO TRANSFER: Altair / RandomPick
        elseif k2 == Hero_ID5[14] then
            set FRAME_PlayerPickString[pid] = "Altair"
            call MakeSoundLocal("war3mapimported\\Hero_Altair_Pick1", p)
        // HERO TRANSFER: Nahida / RandomPick
        elseif k2 == Hero_ID0[4] then
            set FRAME_PlayerPickString[pid] = "Nahida"
            call MakeSoundLocal("war3mapimported\\Hero_Nahida_Pick1", p)
        // HERO TRANSFER: Ricardo / RandomPick
        elseif k2 == Hero_ID0[5] then
            set FRAME_PlayerPickString[pid] = "Ricardo"
            call MakeSoundLocal("war3mapimported\\Hero_Ricardo_Pick1", p)
        // HERO TRANSFER: Chen / RandomPick
        elseif k2 == Hero_ID0[6] then
            set FRAME_PlayerPickString[pid] = "Chen"
            call MakeSoundLocal("war3mapimported\\Hero_Chen_Pick1", p)
        endif
        call MakeSoundLocal("Pick\\PickPick2",p)
        set PickedOnce[pid] = PickedOnce[pid] + 1
        set PlayerFrameCurrent_ID[pid] = k2
        if GetLocalPlayer() == p then
    call BlzFrameSetVisible(EmojiMuteButton, true)
call BlzFrameSetVisible(EmojiToggle, true)
    endif
       
        set Hero[pid] = CreateUnit(p, PlayerFrameCurrent_ID[pid], BaseX, BaseY, 270)
        call Crocodile_InitializeHero(Hero[pid])
        call SetHeroLevel(Hero[pid], 2, false)
        call SetFlyInit(Hero[pid])
        call LearnHeroSpells(Hero[pid])
        static if LIBRARY_ChenSpells then
            call Chen_Request(Hero[pid])
        endif
        call TojiStartZeroMana(Hero[pid])
        call WUI_ThemeTexture(FRAME_PlayerPickBack[pid], BlzGetAbilityIcon(PlayerFrameCurrent_ID[pid]), 0, false)
       
        call HideBottomUI(Player(pid), false)
        call PanCameraToTimedForPlayer(p, BaseX, BaseY, 0.25)
        call SetCameraFieldForPlayer(p, CAMERA_FIELD_TARGET_DISTANCE, 3500, 0.25)
        call SelectUnitForPlayerSingle(Hero[pid], p)
        if GetLocalPlayer() == p then
            call BlzFrameSetVisible(FRAME_MAIN, false)
            call BlzFrameSetVisible(FRAME_StatusHeroMain, true)
            call BlzFrameSetVisible(FRAME_StatusHeroMain2, true)
            call BlzFrameSetVisible(FRAME_StatusHeroMain3, true)
            call BlzFrameSetVisible(FRAME_StatusHeroMain4, true)
            if PickedOnce[pid] == 1 then
                call BlzFrameSetEnable(FRAME_Repick[pid], true)
                call BlzFrameSetVisible(FRAME_Repick[pid], true)
            endif
            if canShowSwap and (PickedOnce[pid] == 1 or TestMode) then
                call BlzFrameSetEnable(FRAME_Swap[pid], true)
                call BlzFrameSetVisible(FRAME_Swap[pid], true)
            endif
        endif
        call RecommenedItems(p)
        
        call SaveSystem_SetCurrentHero(p, Hero[pid])
        call QB_OnHero(pid, PlayerFrameCurrent_ID[pid])
         call ReloadAfterPick(p)
          set PlayerFrameCurrent_ID[pid] = 0
        if PickedOnce[pid] == 1 then
            call AddGold(p, AddRandom, true)
            call WUI_Feed( GetPlayerColorString(p) + GetPlayerName(p) + "|r randomed |cfff4f8fc" + BlzGetUnitStringField(Hero[pid], UNIT_SF_NAME) + " and gain +" + I2S(AddRandom) + " gold|r", 1 )
        else
            call WUI_Feed( GetPlayerColorString(p) + GetPlayerName(p) + "|r repicked |cfff4f8fc" + BlzGetUnitStringField(Hero[pid], UNIT_SF_NAME) + " and lost -" + I2S(R2I(AddRandom / 2)) + " gold|r", 1 )
        endif
        call EUTU2_3(EffectSpawn("Abilities\\Spells\\Human\\MassTeleport\\MassTeleportTarget.mdl", GetUnitX(Hero[pid]), GetUnitY(Hero[pid]), 270, 0.85, 1.45, 0), 2.5, 0, Hero[pid])
        
    endif
endfunction
// Repick removes the primary hero before the picker opens; finish active combat now.
function TestUnit_EndRoundForRepick takes nothing returns nothing
    if TestMode and CondArena == 1 and END1 == 0 then
        set TestRepickRoundEndPending = true
        call TimerStart(IntroStart1, 0.0, false, TestRepickRoundEndAction)
    endif
endfunction

function Repick takes player p returns nothing
    local integer i = 0
    local integer k = GetRandomInt(0, 9)
    local integer k2 = 0
    local integer pid = GetPlayerId(p)
    local item array savedItems
    local integer savedCount = 0
    local item it
    local integer slot = 0
    local integer id = GetUnitTypeId(Hero[pid])
    if IsObserverSlot(pid) then
        return
    endif
    call BlzFrameSetEnable(FRAME_Repick[pid], false)
    call BlzFrameSetVisible(FRAME_Repick[pid], false)
    // Save and drop all items from hero
    loop
        exitwhen slot >= 6
        set it = UnitItemInSlot(Hero[pid], slot)
        if it != null then
            set savedItems[savedCount] = it
            set savedCount = savedCount + 1
            call UnitRemoveItem(Hero[pid], it)
        endif
        set slot = slot + 1
    endloop
    if GetUnitTypeId(Hero[pid]) == Erza_ID then
        call ErzaF_Start(Hero[pid])
    endif
    call WUI_ReleaseHeroMeters(pid)
    call RemoveUnit(Hero[pid])
    set Hero[pid] = null
    call TestUnit_EndRoundForRepick()
    set level_id[pid] = 0
    call AddGold(p, R2I(AddRandom / 2), false)
    call RandomPick(p)
    call GetMainId(id)
    // Restore saved items to new hero
    set i = 0
    loop
        exitwhen i >= savedCount
        call UnitAddItem(Hero[pid], savedItems[i])
        set savedItems[i] = null
        set i = i + 1
    endloop
endfunction
function UpdateBanProposalSlot takes integer pid returns nothing
local integer heroId = BanProposalHero[pid]

if heroId == 0 and Hero[pid] != null and GetUnitTypeId(Hero[pid]) != 0 then
call WUI_ThemeTexture(FRAME_PlayerPickBack[pid],BlzGetAbilityIcon(GetUnitTypeId(Hero[pid])),0,false) // 03.12c: early pick
elseif heroId == 0 then
call WUI_ThemeTexture(FRAME_PlayerPickBack[pid],"ReplaceableTextures\\CommandButtons\\BTNHero_Placeholder",0,false)
elseif IsHeroTypeBanned(heroId) then
call WUI_ThemeTexture(FRAME_PlayerPickBack[pid],ConvertBTNtoDISBTN(BlzGetAbilityIcon(heroId)),0,false)
else
call WUI_ThemeTexture(FRAME_PlayerPickBack[pid],BlzGetAbilityIcon(heroId),0,false)
endif
endfunction

function WOS_DisableBanProposalButton takes player p returns nothing
    if GetLocalPlayer() == p then
        call BlzFrameSetEnable(FRAME_Pick[4], false)
        call BlzFrameSetEnable(FRAME_ICON_Pick[4], false)
        call WUI_ThemeTexture(FRAME_ICON_Pick[4], "UI\\WOS\\pick-ban-off.blp", 0, true)
    endif
endfunction

// Existing proposals freeze at three seconds; an empty slot may still submit once.
function WOS_LockBanSelection takes integer timeLeft returns nothing
    local integer pid = 0
    if BanSelectionLocked or timeLeft > BanLockTime or timeLeft <= 0 or CanPickRandom != 0 or PickPhaseActive or BanPhaseActive or BanPhaseTriggered or TestMode or CaptainDraftMode then
        return
    endif
    set BanSelectionLocked = true
    call WUI_ThemeText(FRAME_BanLockNotice, "|cffffd36b" + I2S(BanLockTime) + " SECONDS LEFT|r|n|cffffffffBan choices cannot be changed or cancelled.|r")
    call BlzFrameSetVisible(FRAME_BanLockNotice, true)
    loop
        exitwhen pid >= 10
        if BanProposalHero[pid] != 0 then
            call WOS_DisableBanProposalButton(Player(pid))
        endif
        set pid = pid + 1
    endloop
endfunction

// The three-second cutoff owns changes/cancellation; the phase end owns new submissions.
// A stale shared candidate must give feedback instead of silently losing a click.
function WOS_ProposeHeroBan takes player p returns nothing
    local integer pid = GetPlayerId(p)
    local integer id = PlayerFrameCurrent_ID[pid]
    if TestMode or IsObserverSlot(pid) or PickPhaseActive or BanPhaseActive or BanPhaseTriggered then
        return
    endif
    if BanSelectionLocked and BanProposalHero[pid] != 0 then
        call DisplayTimedTextToPlayer(p, 0, 0, 2, "|cffff6060Ban choice locked: you can no longer change or cancel it.|r")
    elseif id == 0 or id == 12 then
        call DisplayTimedTextToPlayer(p, 0, 0, 2, "|cffff6060Select a hero to ban first.|r")
    elseif IsHeroBanImmune(id) then
        call DisplayTimedTextToPlayer(p, 0, 0, 2, "|cffff6060This hero is protected from bans.|r")
    elseif BanProposalHero[pid] == id then
        set BanProposalHero[pid] = 0
        call MakeSoundLocal("Pick\\PickCount5", p)
        call UpdateBanProposalSlot(pid)
        call RefreshAllPlayersHeroPage()
    elseif not IsHeroAvailableForPick(id) then
        call DisplayTimedTextToPlayer(p, 0, 0, 2, "|cffff6060This hero is no longer available.|r")
    elseif IsHeroIdBanProposed(id, pid) then
        call DisplayTimedTextToPlayer(p, 0, 0, 2, "|cffff6060Another player already proposed this hero. Choose a different hero.|r")
    else
        set BanProposalHero[pid] = id
        if BanSelectionLocked then
            call WOS_DisableBanProposalButton(p)
        endif
        call MakeSoundLocal("Pick\\PickCount3", p)
        call UpdateBanProposalSlot(pid)
        call RefreshAllPlayersHeroPage()
    endif
endfunction

// 03.12: Uriska/Zesu/ThunderGear protect one hero from bans (gold shine). It cancels
// every ban proposal on that hero; those players may propose another (not this one).
// 03.12c: VIP (Uriska/Zesu/ThunderGear) marks the previewed hero as the priority pick; in the priority
// second it becomes the selected hero and Confirm takes it at once. Same hero again - cleared.
function WOS_PriorityChoiceClick takes player p returns nothing
    local integer pid = GetPlayerId(p)
    local integer id = PlayerFrameCurrent_ID[pid]
    if IsObserverSlot(pid) or not WOS_PriorityAnyHero(pid) or TestMode or CaptainDraftMode or PickPhaseActive then
        return
    endif
    if WOS_PriorityChoice[pid] != 0 and (WOS_PriorityChoice[pid] == id or id == 0 or id == 12) then
        set WOS_PriorityChoice[pid] = 0
        call MakeSoundLocal("Pick\\PickCount5", p)
        call DisplayTimedTextToPlayer(p, 0, 0, 3, "|cffffd36bPriority pick|r cleared.")
    elseif id == 0 or id == 12 then
        call DisplayTimedTextToPlayer(p, 0, 0, 2, "|cffff6060Select a hero for your priority pick first.|r")
        return
    elseif not IsHeroAvailableForPick(id) then
        call DisplayTimedTextToPlayer(p, 0, 0, 2, "|cffff6060This hero is no longer available.|r")
        return
    else
        set WOS_PriorityChoice[pid] = id
        call MakeSoundLocal("Pick\\PickCount3", p)
        call DisplayTimedTextToPlayer(p, 0, 0, 4, "|cffffd36bPriority pick:|r " + GetObjectName(id) + " - it is selected for you in the priority second, press CONFIRM.")
    endif
    if GetLocalPlayer() == p then
        if WOS_PriorityChoice[pid] != 0 then
            call WUI_ThemeTexture(WOS_PrioChoiceIcon, BlzGetAbilityIcon(WOS_PriorityChoice[pid]), 0, false)
        else
            call WUI_ThemeTexture(WOS_PrioChoiceIcon, "ReplaceableTextures\\CommandButtons\\BTNHero_Placeholder", 0, false)
        endif
    endif
endfunction

function WOS_ProtectHeroClick takes player p returns nothing
    local integer pid = GetPlayerId(p)
    local integer id = PlayerFrameCurrent_ID[pid]
    local integer j = 0
    if IsObserverSlot(pid) or not WOS_IsProtectBuyer(pid) or not WOS_ProtectPhase() or BanPhaseTriggered then
        return
    endif
    if id == 0 or id == 12 then
        call DisplayTimedTextToPlayer(p, 0, 0, 2, "|cffff6060Select a hero to protect first.|r")
        return
    endif
    // 03.12b: buyers protect only one of their own heroes (not Ricardo); the 3 VIPs - any hero
    if WOS_ProtectHero[pid] != id and IsHeroBanImmune(id) then
        call DisplayTimedTextToPlayer(p, 0, 0, 2, "|cffff6060This hero is already protected from bans.|r")
        return
    endif
    if WOS_ProtectHero[pid] != id and not WOS_CanProtectHero(pid, id) then
        call DisplayTimedTextToPlayer(p, 0, 0, 2, "|cffff6060You can protect only a hero you own.|r")
        return
    endif
    // 08.12: one protected hero per player - remove the current one before protecting another.
    if WOS_ProtectHero[pid] != 0 and WOS_ProtectHero[pid] != id then
        call DisplayTimedTextToPlayer(p, 0, 0, 3, "|cffff6060You already protect|r |cffffd36b" + GetObjectName(WOS_ProtectHero[pid]) + "|r|cffff6060. Remove that protection first.|r")
        return
    endif
    // 08.12: protect / unprotect (and its chat message) at most once per 7 sec.
    if WOS_ProtectClock == null then
        set WOS_ProtectClock = CreateTimer()
        call TimerStart(WOS_ProtectClock, 100000.0, false, null)
    endif
    if WOS_ProtectUsed[pid] and TimerGetElapsed(WOS_ProtectClock) - WOS_ProtectLast[pid] < WOS_ProtectCooldown then
        call DisplayTimedTextToPlayer(p, 0, 0, 2, "|cffff6060Protection can be changed again in " + I2S(R2I(WOS_ProtectCooldown - (TimerGetElapsed(WOS_ProtectClock) - WOS_ProtectLast[pid])) + 1) + " sec.|r")
        return
    endif
    if WOS_ProtectHero[pid] == id then
        set WOS_ProtectUsed[pid] = true
        set WOS_ProtectLast[pid] = TimerGetElapsed(WOS_ProtectClock)
        set WOS_ProtectHero[pid] = 0
        call MakeSoundLocal("Pick\\PickCount5", p)
        call DisplayTimedTextToPlayer(GetLocalPlayer(), 0, 0, 4, "|cffffd36b" + FramePlayerFirstName[pid] + "|r removed the protection from |cffffd36b" + GetObjectName(id) + "|r.")
        call RefreshAllPlayersHeroPage()
        return
    endif
    if not IsHeroAvailableForPick(id) then
        call DisplayTimedTextToPlayer(p, 0, 0, 2, "|cffff6060This hero is no longer available.|r")
        return
    endif
    if WOS_IsHeroProtected(id) then
        call DisplayTimedTextToPlayer(p, 0, 0, 2, "|cffff6060This hero is already protected.|r")
        return
    endif
    set WOS_ProtectHero[pid] = id
    set WOS_ProtectUsed[pid] = true
    set WOS_ProtectLast[pid] = TimerGetElapsed(WOS_ProtectClock)
    loop
        exitwhen j >= 10
        if BanProposalHero[j] == id then
            set BanProposalHero[j] = 0
            call UpdateBanProposalSlot(j)
            if j != pid then
                call DisplayTimedTextToPlayer(Player(j), 0, 0, 6, "|cffffd36b" + FramePlayerFirstName[pid] + "|r protected |cffffd36b" + GetObjectName(id) + "|r: your ban was cancelled. Choose another hero to ban.")
            endif
            if GetLocalPlayer() == Player(j) then
                call BlzFrameSetEnable(FRAME_Pick[4], true)
                call BlzFrameSetEnable(FRAME_ICON_Pick[4], true)
                call WUI_ThemeTexture(FRAME_ICON_Pick[4], "UI\\WOS\\pick-ban.blp", 0, true)
            endif
        endif
        set j = j + 1
    endloop
    call MakeSoundLocal("Pick\\PickCount3", p)
    call DisplayTimedTextToPlayer(GetLocalPlayer(), 0, 0, 5, "|cffffd36b" + FramePlayerFirstName[pid] + "|r protected |cffffd36b" + GetObjectName(id) + "|r from bans.")
    call RefreshAllPlayersHeroPage()
endfunction

// Checkpoint 22: pick voice lines in turn (index 0..4), local to p. Used by
// the hero name button in the picker and by the HUD portrait toggle.

// Voice line i (0..4) of a hero, in turn, only for p. A new line can start
// only when the previous one is almost over (its length - 0.5 s).

function WOS_FinishPickerClick takes nothing returns nothing
    local framehandle frame = BlzGetTriggerFrame()
    if frame == FRAME_Pick[2] or frame == FRAME_Pick[3] or frame == FRAME_Pick[4] or frame == FRAME_Repick[GetPlayerId(GetTriggerPlayer())] or frame == FRAME_Swap[GetPlayerId(GetTriggerPlayer())] then
        call WUI_ResetClickedButtonFocus()
    else
        call WUI_ReleaseClickFocus()
    endif
    set frame = null
endfunction

// Hero franchise captions; sources: assets/UI/WOS/hero-anime.json.
function WOS_HeroAnime takes string hero returns string
    if hero == "Kyoraku" or hero == "Harribel" or hero == "Barragan" or hero == "Starrk" or hero == "Bambietta" or hero == "BazzB" then
        return "Bleach"
    elseif hero == "Natsu" or hero == "Erza" or hero == "Brandish" or hero == "Laxus" then
        return "Fairy Tail"
    elseif hero == "Akainu" or hero == "Crocodile" then
        return "One Piece"
    elseif hero == "Gojo" or hero == "Kenjaku" or hero == "Mahoraga" or hero == "Toji" then
        return "Jujutsu Kaisen"
    elseif hero == "Rimuru" or hero == "Milim" then
        return "That Time I Got Reincarnated as a Slime"
    elseif hero == "Tsuna" or hero == "Takeshi" then
        return "Reborn!"
    elseif hero == "Raiden" or hero == "Neuvillette" or hero == "Nahida" then
        return "Genshin Impact"
    elseif hero == "Ricardo" then
        return "Limbus Company"
    elseif hero == "Chen" or hero == "Patriot" or hero == "Frostnova" then
        return "Arknights"
    elseif hero == "AlterSaber" then
        return "Fate/stay night [Heaven's Feel]"
    elseif hero == "Inori" then
        return "Guilty Crown"
    elseif hero == "Okarun" then
        return "DAN DA DAN"
    elseif hero == "Tomioka" then
        return "Demon Slayer: Kimetsu no Yaiba"
    elseif hero == "DarkShiki" then
        return "Tsukihime"
    elseif hero == "Alucard" then
        return "Hellsing Ultimate"
    elseif hero == "Kirito" then
        return "Sword Art Online"
    elseif hero == "Asta" then
        return "Black Clover"
    elseif hero == "Ainz" then
        return "Overlord"
    elseif hero == "Frieren" then
        return "Frieren: Beyond Journey's End"
    elseif hero == "Altair" then
        return "Re:Creators"
    endif
    return ""
endfunction

function WOS_PreviewClick takes nothing returns nothing
    local integer i = 0
    if GetLocalPlayer() == GetTriggerPlayer() then
        loop
            exitwhen i >= 8
            if BlzGetTriggerFrame() == WOS_PreviewButton[i] and i < LoadInteger(WOS_PreviewTable, WOS_PreviewHero, -1) then
                set WOS_PreviewForm = i
                call WOS_PreviewRender()
            endif
            set i = i + 1
        endloop
    endif
    call WUI_ReleaseClickFocus()
endfunction

function WOS_PreviewInit takes nothing returns nothing
    local integer i = 0
    local trigger clicks
    local framehandle edge
    if WOS_PreviewReady then
        return
    endif
    call WOS_PreviewData(Rimuru_ID, 0, "Base", "war3mapImported\\wos_Rimuru_port.blp", RimuruQ_ID, RimuruW_ID, RimuruE_ID, RimuruR_ID, RimuruT_ID, RimuruF_ID, RimuruG_ID)
    call WOS_PreviewData(Rimuru_ID, 1, "Form2", "war3mapImported\\wos_Rimuru2_port.blp", RimuruQ2_ID, RimuruW2_ID, RimuruE2_ID, RimuruR2_ID, RimuruT2_ID, RimuruF2_ID, RimuruG2_ID)
    call WOS_PreviewData(Rimuru_ID, 2, "Form3", "war3mapImported\\wos_Rimuru3_port.blp", RimuruQ3_ID, RimuruW3_ID, RimuruE3_ID, RimuruR3_ID, RimuruT3_ID, RimuruF3_ID, RimuruG3_ID)
    call WOS_PreviewData(Rimuru_ID, 3, "Alternative", "war3mapImported\\wos_Rimuru_port.blp", RimuruE4_ID, RimuruE5_ID, RimuruG3_2_ID, 0, 0, 0, 0)
    call WOS_PreviewLabels(Rimuru_ID, 3, "E4", "E5", "G3", "", "", "", "")
    call WOS_PreviewData(Erza_ID, 0, "Base", "war3mapImported\\wos_Erza_port.blp", ErzaQ_ID, ErzaW_ID, ErzaE_ID, ErzaR_ID, ErzaT_ID, ErzaF_ID, ErzaG_ID)
    call WOS_PreviewData(Erza_ID, 1, "Q Form", "war3mapImported\\wos_ErzaQ_port.blp", Erza1Q_ID, Erza1W_ID, Erza1E_ID, Erza1R_ID, Erza1T_ID, ErzaF_ID, ErzaG_ID)
    call WOS_PreviewData(Erza_ID, 2, "W Form", "war3mapImported\\wos_ErzaW_port.blp", Erza2Q_ID, Erza2W_ID, Erza2E_ID, Erza2R_ID, Erza2T_ID, ErzaF_ID, ErzaG_ID)
    call WOS_PreviewData(Erza_ID, 3, "E Form", "war3mapImported\\wos_ErzaE_port.blp", Erza3Q_ID, Erza3W_ID, Erza3E_ID, Erza3R_ID, Erza3T_ID, ErzaF_ID, ErzaG_ID)
    call WOS_PreviewData(Erza_ID, 4, "R Form", "war3mapImported\\wos_ErzaR_port.blp", Erza4Q_ID, Erza4W_ID, Erza4E_ID, Erza4R_ID, Erza4T_ID, ErzaF_ID, Erza4F_ID)
    call WOS_PreviewData(Erza_ID, 5, "T Form", "war3mapImported\\wos_ErzaT_port.blp", Erza5Q_ID, Erza5W_ID, Erza5E_ID, Erza5R_ID, Erza5T_ID, ErzaF_ID, Erza5F_ID)
    call WOS_PreviewData(Erza_ID, 6, "G1 Form", "war3mapImported\\wos_ErzaNakagami_port.blp", Erza6Q_ID, Erza6W_ID, Erza6E_ID, Erza6R_ID, Erza6T_ID, ErzaF_ID, ErzaG2_ID)
    call WOS_PreviewLabels(Erza_ID, 6, "Q", "W", "E", "R", "T", "F", "G2")
    call WOS_PreviewData(Erza_ID, 7, "G2 Form", "war3mapImported\\wos_ErzaFairy_port.blp", Erza7Q_ID, Erza7W_ID, Erza7E_ID, Erza7R_ID, Erza7T_ID, ErzaF_ID, ErzaG2_ID)
    call WOS_PreviewLabels(Erza_ID, 7, "Q", "W", "E", "R", "T", "F", "G2")
    call WOS_PreviewData(Altair_ID, 0, "Kit1", "war3mapImported\\wos_Altair_port.blp", AltairQ_ID, AltairW_ID, AltairE_ID, AltairR_ID, AltairT_ID, AltairF_ID, AltairG_ID)
    call WOS_PreviewData(Altair_ID, 1, "Kit2", "war3mapImported\\wos_Altair_port.blp", AltairSQ_ID, AltairSW_ID, AltairSE_ID, AltairSR_ID, AltairST_ID, AltairSF_ID, AltairSG_ID)
    call WOS_PreviewData(Altair_ID, 2, "Alternative", "war3mapImported\\wos_Altair_port.blp", AltairT2_ID, AltairTClose_ID, 0, 0, 0, 0, 0)
    call WOS_PreviewLabels(Altair_ID, 2, "T2", "G", "", "", "", "", "")
    call WOS_PreviewData(Takeshi_ID, 0, "Kit1", "war3mapImported\\wos_Takeshi_port.blp", TakeshiQ_ID, TakeshiW_ID, TakeshiE_ID, TakeshiR_ID, TakeshiT_ID, TakeshiF_ID, TakeshiG_ID)
    call WOS_PreviewData(Takeshi_ID, 1, "Kit2", "war3mapImported\\wos_Takeshi_port.blp", TakeshiQ2_ID, TakeshiW2_ID, TakeshiE2_ID, TakeshiR2_ID, TakeshiT_ID, TakeshiF_ID, TakeshiG_ID)
    call WOS_PreviewData(Takeshi_ID, 2, "Cambio", "war3mapImported\\wos_Takeshi2_port.blp", TakeshiGQ_ID, TakeshiGW_ID, TakeshiGE_ID, TakeshiGR_ID, TakeshiT_ID, TakeshiGF_ID, TakeshiG2_ID)
    call WOS_PreviewData(Takeshi_ID, 3, "Alternative", "war3mapImported\\wos_Takeshi_port.blp", TakeshiQ3_ID, 0, 0, 0, 0, 0, 0)
    call WOS_PreviewLabels(Takeshi_ID, 3, "Q3", "", "", "", "", "", "")
    call WOS_PreviewData(Tsuna_ID, 0, "Base", "war3mapImported\\wos_Tsuna_port.blp", TsunaQ_ID, TsunaW_ID, TsunaE_ID, TsunaR_ID, TsunaT_ID, TsunaF_ID, TsunaG_ID)
    call WOS_PreviewData(Tsuna_ID, 1, "Form2", "war3mapImported\\wos_Tsuna2_port.blp", TsunaQ2_ID, TsunaW3_ID, TsunaE2_ID, TsunaR2_ID, TsunaT3_ID, TsunaF_ID, TsunaG3_ID)
    call SaveInteger(WOS_PreviewTable, Tsuna_ID, 34, 1)
    call WOS_PreviewData(Tsuna_ID, 2, "Alternative", "war3mapImported\\wos_Tsuna_port.blp", TsunaW2_ID, TsunaT2_ID, TsunaG2_ID, 0, 0, 0, 0)
    call WOS_PreviewLabels(Tsuna_ID, 2, "W2", "T2", "G2", "", "", "", "")
    call WOS_PreviewData(Ainz_ID, 0, "Base", "war3mapImported\\wos_Ainz_port.blp", AinzQ_ID, AinzW_ID, AinzE_ID, AinzR_ID, AinzT_ID, AinzF_ID, AinzG_ID)
    call WOS_PreviewData(Ainz_ID, 1, "T Form", "war3mapImported\\wos_Ainz_port.blp", AinzQ3_ID, AinzW4_ID, AinzE3_ID, AinzR2_ID, AinzT_ID, AinzF_ID, AinzG_ID)
    call WOS_PreviewData(Ainz_ID, 2, "Alternative", "war3mapImported\\wos_Ainz_port.blp", AinzQ2_ID, AinzW2_ID, AinzW3_ID, AinzE2_ID, 0, 0, 0)
    call WOS_PreviewLabels(Ainz_ID, 2, "Q2", "W2", "W3", "E2", "", "", "")
    call WOS_PreviewData(Kenjaku_ID, 0, "Kit1", "war3mapImported\\wos_Kenjaku_port.blp", KenjakuQ_ID, KenjakuW_ID, KenjakuE_ID, KenjakuR_ID, KenjakuT_ID, KenjakuF_ID, KenjakuG_ID)
    call WOS_PreviewData(Kenjaku_ID, 1, "Kit2", "war3mapImported\\wos_Kenjaku_port.blp", KenjakuQ2_ID, KenjakuW2_ID, KenjakuE2_ID, KenjakuR2_ID, KenjakuT_ID, KenjakuF2_ID, KenjakuG_ID)
    call WOS_PreviewData(Kenjaku_ID, 2, "Summons", "war3mapImported\\wos_Kenjaku_port.blp", KenjakuQ3_ID, KenjakuW3_ID, KenjakuE3_ID, 0, 0, 0, 0)
    call WOS_PreviewLabels(Kenjaku_ID, 2, "Q3", "W3", "E3", "", "", "", "")
    call WOS_PreviewData(Kyoraku_ID, 0, "Base", "war3mapImported\\wos_Kyoraku_port.blp", KyorakuQ_ID, KyorakuW_ID, KyorakuE_ID, KyorakuR_ID, KyorakuT_ID, KyorakuF_ID, 0)
    call WOS_PreviewData(Kyoraku_ID, 1, "W Kit", "war3mapImported\\wos_Kyoraku_port.blp", KyorakuQ2_ID, KyorakuW2_ID, KyorakuE2_ID, KyorakuE4_ID, 0, 0, 0)
    call WOS_PreviewLabels(Kyoraku_ID, 1, "Q2", "W2", "E2", "E4", "", "", "")
    call WOS_PreviewData(Kyoraku_ID, 2, "Bankai", "war3mapImported\\wos_Kyoraku_port.blp", KyorakuT0_ID, KyorakuT1_ID, KyorakuT2_ID, KyorakuT3_ID, KyorakuT4_ID, KyorakuT5_ID, KyorakuTSkip_ID)
    call WOS_PreviewLabels(Kyoraku_ID, 2, "T0", "T1", "T2", "T3", "G4", "T5", "Skip")
    call WOS_PreviewData(Toji_ID, 0, "Base", "war3mapImported\\wos_Toji_port.blp", TojiQ_ID, TojiW_ID, TojiE_ID, TojiR_ID, TojiT_ID, TojiF_ID, TojiG_ID)
    call WOS_PreviewData(Toji_ID, 1, "Q Chain", "war3mapImported\\wos_Toji_port.blp", TojiQ_ID, TojiQ2_ID, TojiQ3_ID, 0, 0, 0, 0)
    call WOS_PreviewLabels(Toji_ID, 1, "Q1", "Q2", "Q3", "", "", "", "")
    call WOS_PreviewData(Toji_ID, 2, "Alternative", "war3mapImported\\wos_Toji_port.blp", TojiW2_ID, TojiG2_ID, 0, 0, 0, 0, 0)
    call WOS_PreviewLabels(Toji_ID, 2, "W2", "G2", "", "", "", "", "")
    call WOS_PreviewData(Inori_ID, 0, "Support", "war3mapImported\\wos_Inori_port.blp", InoriQ_ID, InoriW_ID, InoriE_ID, InoriR_ID, InoriT_ID, InoriF_ID, InoriG_ID)
    call WOS_PreviewData(Inori_ID, 1, "Offense", "war3mapImported\\wos_Inori_port.blp", InoriQ2_ID, InoriW2_ID, InoriE_ID, InoriER_ID, InoriT2_ID, InoriF_ID, InoriG_ID)
    call WOS_PreviewData(Inori_ID, 2, "Mana", "war3mapImported\\wos_Inori_port2.blp", InoriQ3_ID, InoriW3_ID, InoriE2_ID, InoriR2_ID, InoriT3_ID, InoriF_ID, InoriG_ID)
    call WOS_PreviewData(Inori_ID, 3, "Alternative", "war3mapImported\\wos_Inori_port.blp", InoriEAlt2_ID, InoriEE_ID, 0, 0, 0, 0, 0)
    call WOS_PreviewLabels(Inori_ID, 3, "E", "EE", "", "", "", "", "")
    call WOS_PreviewData(Frieren_ID, 0, "Base", "war3mapImported\\wos_Frieren_port.blp", FrierenQ_ID, FrierenW_ID, FrierenE_ID, FrierenR_ID, FrierenT_ID, FrierenF_ID, FrierenG_ID)
    call WOS_PreviewData(Frieren_ID, 1, "T Form", "war3mapImported\\wos_Frieren_port.blp", FrierenQ_ID, FrierenW2_ID, FrierenE_ID, FrierenR_ID, FrierenT2_ID, FrierenTF_ID, FrierenG_ID)
    call SaveInteger(WOS_PreviewTable, Frieren_ID, 34, 1)
    call WOS_PreviewData(Frieren_ID, 2, "Alternative", "war3mapImported\\wos_Frieren_port.blp", FrierenQ2_ID, FrierenQ3_ID, 0, 0, 0, 0, 0)
    call WOS_PreviewLabels(Frieren_ID, 2, "Q2", "Q3", "", "", "", "", "")
    call WOS_PreviewData(Natsu_ID, 0, "Base", "war3mapImported\\Wos_Natsu_port.blp", NatsuQ_ID, NatsuW_ID, NatsuE_ID, NatsuR_ID, NatsuT_ID, NatsuF_ID, NatsuG_ID)
    call WOS_PreviewData(Natsu_ID, 1, "F Kit", "war3mapImported\\Wos_Natsu_port.blp", 0, 0, 0, NatsuFR_ID, NatsuFT_ID, 0, 0)
    call WOS_PreviewLabels(Natsu_ID, 1, "", "", "", "FR", "FT", "", "")
    call WOS_PreviewData(Natsu_ID, 2, "G Kit", "war3mapImported\\wos_Natsu_port.blp", NatsuQ_ID, NatsuW_ID, NatsuE_ID, NatsuR_ID, NatsuT_ID, NatsuF_ID, NatsuG2_ID)
    call WOS_PreviewLabels(Natsu_ID, 2, "GQ", "GW", "GE", "GR", "GT", "F", "G2")
    call SaveStr(WOS_PreviewTable, Natsu_ID, 88, "ReplaceableTextures\\CommandButtons\\BTNHero_Natsu_GQ.blp")
    call SaveStr(WOS_PreviewTable, Natsu_ID, 89, "ReplaceableTextures\\CommandButtons\\BTNHero_Natsu_GW.blp")
    call SaveStr(WOS_PreviewTable, Natsu_ID, 90, "ReplaceableTextures\\CommandButtons\\BTNHero_Natsu_GE.blp")
    call SaveStr(WOS_PreviewTable, Natsu_ID, 91, "ReplaceableTextures\\CommandButtons\\BTNHero_Natsu_GR.blp")
    call SaveStr(WOS_PreviewTable, Natsu_ID, 92, "ReplaceableTextures\\CommandButtons\\BTNHero_Natsu_GT.blp")
    call WOS_PreviewData(Starrk_ID, 0, "Base", "war3mapImported\\wos_Starrk_Port.blp", StarrkQ_ID, StarrkW_ID, StarrkE_ID, StarrkR_ID, StarrkT_ID, 0, StarrkG_ID)
    call WOS_PreviewData(Starrk_ID, 1, "T Kit", "war3mapImported\\wos_Starrk2_Port.blp", StarrkQ_ID, StarrkW_ID, StarrkE2_ID, StarrkR3_ID, StarrkT2_ID, StarrkF_ID, StarrkG_ID)
    call WOS_PreviewLabels(Starrk_ID, 1, "TQ", "TW", "E2", "R3", "T2", "F", "G")
    call SaveInteger(WOS_PreviewTable, Starrk_ID, 34, 2)
    call SaveStr(WOS_PreviewTable, Starrk_ID, 56, "ReplaceableTextures\\CommandButtons\\BTNHero_Starrk_TQ.blp")
    call SaveStr(WOS_PreviewTable, Starrk_ID, 57, "ReplaceableTextures\\CommandButtons\\BTNHero_Starrk_TW.blp")
    call WOS_PreviewData(Starrk_ID, 2, "E Kit", "war3mapImported\\wos_Starrk_port.blp", StarrkQ_ID, StarrkW_ID, StarrkE_ID, StarrkR2_ID, StarrkT_ID, 0, StarrkG_ID)
    call WOS_PreviewLabels(Starrk_ID, 2, "EQ", "EW", "E", "R2", "T", "", "G")
    call SaveInteger(WOS_PreviewTable, Starrk_ID, 66, 1)
    call SaveStr(WOS_PreviewTable, Starrk_ID, 88, "ReplaceableTextures\\CommandButtons\\BTNHero_Starrk_EQ.blp")
    call SaveStr(WOS_PreviewTable, Starrk_ID, 89, "ReplaceableTextures\\CommandButtons\\BTNHero_Starrk_EW.blp")
    call WOS_PreviewData(Gojo_ID, 0, "Base", "war3mapImported\\wos_Gojo_port.blp", GojoQ_ID, GojoW_ID, GojoE_ID, GojoR_ID, GojoT_ID, GojoF_ID, 0)
    call WOS_PreviewData(Gojo_ID, 1, "R Kit", "war3mapImported\\wos_Gojo_port.blp", GojoRQ_ID, GojoRW_ID, GojoE_ID, GojoRR_ID, GojoT_ID, GojoF_ID, GojoRCancel_ID)
    call WOS_PreviewLabels(Gojo_ID, 1, "RQ", "RW", "E", "RR", "T", "", "G")
    call WOS_PreviewData(Gojo_ID, 2, "Alternative", "war3mapImported\\wos_Gojo_port.blp", GojoQ2_ID, GojoW2_ID, GojoE2_ID, GojoT2_ID, 0, 0, 0)
    call WOS_PreviewLabels(Gojo_ID, 2, "Q2", "W2", "E2", "T2", "", "", "")
    static if LIBRARY_ChenSpells then
        call WOS_PreviewData(Chen_ID, 0, "Base", "war3mapImported\\wos_Chen_port.blp", ChenQ_ID, ChenW_ID, ChenE_ID, ChenR_ID, ChenT_ID, ChenF_ID, ChenG_ID)
        call WOS_PreviewData(Chen_ID, 1, "Alternative", "war3mapImported\\wos_Chen_port.blp", ChenQ2_ID, ChenQ3_ID, ChenW2_ID, ChenAirR_ID, ChenAirW_ID, 0, 0)
        call WOS_PreviewLabels(Chen_ID, 1, "Q2", "Q3", "W2", "R2", "EW", "", "")
    endif
    static if LIBRARY_RicardoSpells then
        call WOS_PreviewData(Ricardo_ID, 0, "Base", "war3mapImported\\wos_Ricardo_port.blp", RicardoQ_ID, RicardoW_ID, RicardoE_ID, RicardoR_ID, RicardoT_ID, RicardoF_ID, RicardoG_ID)
        call WOS_PreviewData(Ricardo_ID, 1, "T2", "war3mapImported\\wos_Ricardo_port.blp", RicardoQ_ID, RicardoW_ID, RicardoE_ID, RicardoR_ID, RicardoT2_ID, RicardoF_ID, RicardoG_ID)
    endif
    call WOS_PreviewData(Nahida_ID, 0, "Base", "war3mapImported\\wos_Nahida_port.blp", NahidaQ_ID, NahidaW_ID, NahidaE_ID, NahidaR_ID, NahidaT_ID, NahidaF_ID, NahidaG_ID)
    call WOS_PreviewData(Frostnova_ID, 0, "Base", "war3mapImported\\wos_Frostnova_port.blp", FrostnovaQ_ID, FrostnovaW_ID, FrostnovaE_ID, FrostnovaR_ID, FrostnovaT_ID, FrostnovaF_ID, 0)
    call WOS_PreviewData(Crocodile_ID, 0, "Base", "war3mapImported\\wos_Crocodile_port.blp", CrocodileQ_ID, CrocodileW_ID, CrocodileE_ID, CrocodileR_ID, CrocodileT_ID, CrocodileF_ID, CrocodileG_ID)
    call WOS_PreviewData(Crocodile_ID, 1, "Alternative", "war3mapImported\\wos_Crocodile_port.blp", CrocodileT2_ID, 0, 0, 0, 0, 0, 0)
    call WOS_PreviewLabels(Crocodile_ID, 1, "T2", "", "", "", "", "", "")
    call WOS_PreviewData(Raiden_ID, 0, "Base", "war3mapImported\\wos_Raiden_port.blp", RaidenQ_ID, RaidenW_ID, RaidenE_ID, RaidenR_ID, RaidenT_ID, RaidenF_ID, RaidenG_ID)
    call WOS_PreviewData(Raiden_ID, 1, "T Kit", "war3mapImported\\wos_Raiden_port.blp", RaidenQ_ID, RaidenW_ID, RaidenE_ID, RaidenR_ID, RaidenTT_ID, RaidenF_ID, RaidenG_ID)
    call WOS_PreviewLabels(Raiden_ID, 1, "TQ", "TW", "TE", "TR", "TT", "F", "G")
    call SaveInteger(WOS_PreviewTable, Raiden_ID, 34, 1)
    call WOS_PreviewData(Raiden_ID, 2, "TT Kit", "war3mapImported\\wos_Raiden_port.blp", RaidenQ_ID, RaidenW_ID, RaidenE_ID, RaidenR_ID, 0, RaidenF_ID, RaidenG_ID)
    call WOS_PreviewLabels(Raiden_ID, 2, "Q", "W", "E", "R", "", "F", "G")
    call SaveInteger(WOS_PreviewTable, Raiden_ID, 66, 2)
    call WOS_PreviewData(Neuvillette_ID, 0, "Base", "war3mapImported\\wos_Neuvillette_port.blp", NeuvilletteQ_ID, NeuvilletteW_ID, NeuvilletteE_ID, NeuvilletteR_ID, NeuvilletteT_ID, NeuvilletteF_ID, 0)
    call WOS_PreviewData(Patriot_ID, 0, "Base", "war3mapImported\\wos_Patriot_port.blp", PatriotQ_ID, PatriotW_ID, PatriotE_ID, PatriotR_ID, PatriotT_ID, PatriotF_ID, PatriotG_ID)
    call WOS_PreviewData(Patriot_ID, 1, "E Kit", "war3mapImported\\wos_Patriot_port.blp", PatriotQ_ID, PatriotW_ID, PatriotE_ID, PatriotR_ID, PatriotT2_ID, PatriotF2_ID, PatriotG_ID)
    call WOS_PreviewLabels(Patriot_ID, 1, "Q", "W", "E", "R", "T2", "F2", "G")
    call SaveInteger(WOS_PreviewTable, Patriot_ID, 34, 1)
    call SaveStr(WOS_PreviewTable, Patriot_ID, 58, "ReplaceableTextures\\CommandButtons\\BTNHero_Patriot_E2.blp")
    call WOS_PreviewData(Patriot_ID, 2, "EE Kit", "war3mapImported\\wos_Patriot_port.blp", PatriotQ_ID, PatriotW_ID, PatriotE_ID, PatriotR_ID, PatriotT2_ID, PatriotF2_ID, PatriotG_ID)
    call WOS_PreviewLabels(Patriot_ID, 2, "Q", "W", "E", "R", "T2", "F2", "G")
    call SaveInteger(WOS_PreviewTable, Patriot_ID, 66, 2)
    call SaveStr(WOS_PreviewTable, Patriot_ID, 90, "ReplaceableTextures\\CommandButtons\\BTNHero_Patriot_E2.blp")
    call WOS_PreviewData(BazzB_ID, 0, "Base", "war3mapImported\\wos_BazzB_port.blp", BazzBQ_ID, BazzBW_ID, BazzBE_ID, BazzBR_ID, BazzBT_ID, 0, BazzBG_ID)
    call WOS_PreviewData(Harribel_ID, 0, "Base", "war3mapImported\\wos_Harribel_port.blp", HarribelQ_ID, HarribelW_ID, HarribelE_ID, HarribelR_ID, HarribelT_ID, 0, HarribelG_ID)
    call WOS_PreviewData(Harribel_ID, 1, "E Kit", "war3mapImported\\wos_Harribel2_port.blp", HarribelQ_ID, HarribelW_ID, HarribelE2_ID, HarribelR2_ID, HarribelT_ID, 0, HarribelG_ID)
    call WOS_PreviewLabels(Harribel_ID, 1, "EQ", "EW", "E2", "R2", "T", "", "G")
    call SaveInteger(WOS_PreviewTable, Harribel_ID, 34, 1)
    call SaveStr(WOS_PreviewTable, Harribel_ID, 56, "ReplaceableTextures\\CommandButtons\\BTNHero_Harribel_EQ.blp")
    call SaveStr(WOS_PreviewTable, Harribel_ID, 57, "ReplaceableTextures\\CommandButtons\\BTNHero_Harribel_EW.blp")
    call WOS_PreviewData(Barragan_ID, 0, "Base", "war3mapImported\\wos_Barragan_port.blp", BarraganQ_ID, BarraganW_ID, BarraganE_ID, BarraganR_ID, BarraganT_ID, 0, BarraganG_ID)
    call WOS_PreviewData(Barragan_ID, 1, "E Kit", "war3mapImported\\wos_Barragan2_port.blp", BarraganQ_ID, BarraganW_ID, BarraganE2_ID, BarraganR_ID, BarraganT_ID, 0, BarraganG_ID)
    call WOS_PreviewLabels(Barragan_ID, 1, "EQ", "EW", "E2", "ER", "T", "", "G")
    call SaveInteger(WOS_PreviewTable, Barragan_ID, 34, 1)
    call SaveStr(WOS_PreviewTable, Barragan_ID, 56, "ReplaceableTextures\\CommandButtons\\BTNHero_Barragan_EQ.blp")
    call SaveStr(WOS_PreviewTable, Barragan_ID, 57, "ReplaceableTextures\\CommandButtons\\BTNHero_Barragan_EW.blp")
    call SaveStr(WOS_PreviewTable, Barragan_ID, 59, "ReplaceableTextures\\CommandButtons\\BTNHero_Barragan_ER.blp")
    call WOS_PreviewData(Barragan_ID, 2, "ET Kit", "war3mapImported\\wos_Barragan2_port.blp", BarraganQ_ID, BarraganW2_ID, BarraganE2_ID, BarraganR_ID, BarraganT2_ID, 0, BarraganG_ID)
    call WOS_PreviewLabels(Barragan_ID, 2, "ETQ", "W2", "E2", "R", "T2", "", "G")
    call SaveInteger(WOS_PreviewTable, Barragan_ID, 66, 2)
    call SaveStr(WOS_PreviewTable, Barragan_ID, 88, "ReplaceableTextures\\CommandButtons\\BTNHero_Barragan_ETQ.blp")
    call WOS_PreviewData(Bambietta_ID, 0, "Base", "war3mapImported\\wos_Bambietta_port.blp", BambiettaQ_ID, BambiettaW_ID, BambiettaE_ID, BambiettaR_ID, BambiettaT_ID, 0, BambiettaG_ID)
    call WOS_PreviewData(Bambietta_ID, 1, "T Kit", "war3mapImported\\wos_Bambietta2_port.blp", BambiettaQ_ID, BambiettaW_ID, BambiettaE_ID, BambiettaR_ID, BambiettaT2_ID, 0, BambiettaG_ID)
    call WOS_PreviewLabels(Bambietta_ID, 1, "TQ", "TW", "TE", "TR", "T2", "", "G")
    call SaveInteger(WOS_PreviewTable, Bambietta_ID, 34, 1)
    call SaveStr(WOS_PreviewTable, Bambietta_ID, 56, "ReplaceableTextures\\CommandButtons\\BTNHero_Bambietta_TQ.blp")
    call SaveStr(WOS_PreviewTable, Bambietta_ID, 57, "ReplaceableTextures\\CommandButtons\\BTNHero_Bambietta_TW.blp")
    call SaveStr(WOS_PreviewTable, Bambietta_ID, 58, "ReplaceableTextures\\CommandButtons\\BTNHero_Bambietta_TE.blp")
    call SaveStr(WOS_PreviewTable, Bambietta_ID, 59, "ReplaceableTextures\\CommandButtons\\BTNHero_Bambietta_TR.blp")
    call WOS_PreviewData(Brandish_ID, 0, "Base", "war3mapImported\\wos_Brandish_port.blp", BrandishQ_ID, BrandishW_ID, BrandishE_ID, BrandishR_ID, BrandishT_ID, BrandishF_ID, 0)
    call WOS_PreviewData(Laxus_ID, 0, "Base", "war3mapImported\\wos_Laxus_port.blp", LaxusQ_ID, LaxusW_ID, LaxusE_ID, LaxusR_ID, LaxusT_ID, LaxusF_ID, LaxusG_ID)
    call WOS_PreviewData(Laxus_ID, 1, "Alternative", "war3mapImported\\wos_Laxus_port.blp", LaxusQ2_ID, LaxusW2_ID, 0, 0, 0, 0, 0)
    call WOS_PreviewLabels(Laxus_ID, 1, "Q2", "W2", "", "", "", "", "")
    call WOS_PreviewData(Laxus_ID, 2, "G1", "war3mapImported\\wos_Laxus_port.blp", LaxusQ2_ID, LaxusW_ID, LaxusW2_ID, LaxusE_ID, LaxusR_ID, LaxusF_ID, LaxusG_ID)
    call WOS_PreviewLabels(Laxus_ID, 2, "GQ", "GW", "GW2", "GE", "GR", "GF", "G")
    call SaveInteger(WOS_PreviewTable, Laxus_ID, 66, 1)
    call SaveStr(WOS_PreviewTable, Laxus_ID, 88, "ReplaceableTextures\\CommandButtons\\BTNHero_Laxus_GQ.blp")
    call SaveStr(WOS_PreviewTable, Laxus_ID, 89, "ReplaceableTextures\\CommandButtons\\BTNHero_Laxus_GW.blp")
    call SaveStr(WOS_PreviewTable, Laxus_ID, 90, "ReplaceableTextures\\CommandButtons\\BTNHero_Laxus_GW2.blp")
    call SaveStr(WOS_PreviewTable, Laxus_ID, 91, "ReplaceableTextures\\CommandButtons\\BTNHero_Laxus_GE.blp")
    call SaveStr(WOS_PreviewTable, Laxus_ID, 92, "ReplaceableTextures\\CommandButtons\\BTNHero_Laxus_GR.blp")
    call SaveStr(WOS_PreviewTable, Laxus_ID, 93, "ReplaceableTextures\\CommandButtons\\BTNHero_Laxus_GF.blp")
    call WOS_PreviewData(Laxus_ID, 3, "G2", "war3mapImported\\wos_Laxus_port.blp", LaxusQ2_ID, LaxusW_ID, LaxusW2_ID, LaxusE_ID, LaxusR_ID, LaxusF_ID, LaxusG_ID)
    call WOS_PreviewLabels(Laxus_ID, 3, "GQ", "GW", "GW2", "GE", "GR", "GF", "G")
    call SaveInteger(WOS_PreviewTable, Laxus_ID, 98, 2)
    call SaveStr(WOS_PreviewTable, Laxus_ID, 120, "ReplaceableTextures\\CommandButtons\\BTNHero_Laxus_GQ.blp")
    call SaveStr(WOS_PreviewTable, Laxus_ID, 121, "ReplaceableTextures\\CommandButtons\\BTNHero_Laxus_GW.blp")
    call SaveStr(WOS_PreviewTable, Laxus_ID, 122, "ReplaceableTextures\\CommandButtons\\BTNHero_Laxus_GW2.blp")
    call SaveStr(WOS_PreviewTable, Laxus_ID, 123, "ReplaceableTextures\\CommandButtons\\BTNHero_Laxus_GE.blp")
    call SaveStr(WOS_PreviewTable, Laxus_ID, 124, "ReplaceableTextures\\CommandButtons\\BTNHero_Laxus_GR.blp")
    call SaveStr(WOS_PreviewTable, Laxus_ID, 125, "ReplaceableTextures\\CommandButtons\\BTNHero_Laxus_GF.blp")
    call WOS_PreviewData(Akainu_ID, 0, "Base", "war3mapImported\\wos_Akainu_port.blp", AkainuQ_ID, AkainuW_ID, AkainuE_ID, AkainuR_ID, AkainuT_ID, AkainuF_ID, 0)
    call WOS_PreviewData(Mahoraga_ID, 0, "Base", "war3mapImported\\wos_Mahoraga_port.blp", MahoragaQ_ID, MahoragaW_ID, MahoragaE_ID, MahoragaR_ID, MahoragaT_ID, MahoragaF_ID, MahoragaG_ID)
    call WOS_PreviewData(Mahoraga_ID, 1, "Alternative", "war3mapImported\\wos_Mahoraga_port.blp", MahoragaQ2_ID, MahoragaW2_ID, MahoragaE2_ID, MahoragaE3_ID, MahoragaGE2_ID, 0, 0)
    call WOS_PreviewLabels(Mahoraga_ID, 1, "Q2", "W2", "E2", "E3", "GE2", "", "")
    call WOS_PreviewData(Tomioka_ID, 0, "Base", "war3mapImported\\wos_Tomioka_port.blp", TomiokaQ_ID, TomiokaW_ID, TomiokaE_ID, TomiokaR_ID, TomiokaT_ID, TomiokaF_ID, TomiokaG_ID)
    call WOS_PreviewData(AlterSaber_ID, 0, "Base", "war3mapImported\\wos_AlterSaber_port.blp", AlterSaberQ_ID, AlterSaberW_ID, AlterSaberE_ID, AlterSaberR_ID, AlterSaberT_ID, AlterSaberF_ID, AlterSaberG_ID)
    call WOS_PreviewData(AlterSaber_ID, 1, "Alternative", "war3mapImported\\wos_AlterSaber_port.blp", AlterSaberComboE_ID, AlterSaberW2_ID, AlterSaberRR_ID, AlterSaberF_Active_ID, AlterSaberG_On_ID, AlterSaberG_Off_ID, 0)
    call WOS_PreviewLabels(AlterSaber_ID, 1, "W", "W2", "RR", "F", "G+", "G-", "")
    call WOS_PreviewData(AlterSaber_ID, 2, "R Kit", "war3mapImported\\wos_AlterSaber2_port.blp", AlterSaberQ_ID, AlterSaberW2_ID, AlterSaberE_ID, AlterSaberRR_ID, AlterSaberT_ID, AlterSaberF_Active_ID, AlterSaberG_ID)
    call WOS_PreviewLabels(AlterSaber_ID, 2, "RQ", "W2", "E", "RR", "T", "F", "G")
    call SaveStr(WOS_PreviewTable, AlterSaber_ID, 88, "ReplaceableTextures\\CommandButtons\\BTNHero_AlterSaber_RQ.blp")
    call WOS_PreviewData(Okarun_ID, 0, "Base", "war3mapImported\\wos_Okarun_port.blp", OkarunQ_ID, OkarunW_ID, OkarunE_ID, OkarunR_ID, OkarunT_ID, OkarunF_ID, 0)
    call WOS_PreviewData(DarkShiki_ID, 0, "Base", "war3mapImported\\wos_DarkShiki_port.blp", DarkShikiQ_ID, DarkShikiW_ID, DarkShikiE_ID, DarkShikiR_ID, DarkShikiT_ID, DarkShikiF_ID, DarkShikiG_ID)
    call WOS_PreviewData(DarkShiki_ID, 1, "Alternative", "war3mapImported\\wos_DarkShiki_port.blp", DarkShikiQ2_ID, 0, 0, 0, 0, 0, 0)
    call WOS_PreviewLabels(DarkShiki_ID, 1, "Q2", "", "", "", "", "", "")
    call WOS_PreviewData(Alucard_ID, 0, "Base", "war3mapImported\\wos_Alucard_port.blp", AlucardQ_ID, AlucardW_ID, AlucardE_ID, AlucardR_ID, AlucardT_ID, AlucardF_ID, AlucardG_ID)
    call WOS_PreviewData(Alucard_ID, 1, "Alternative", "war3mapImported\\wos_Alucard_port.blp", AlucardQ2_ID, AlucardW2_ID, AlucardT2_ID, 0, 0, 0, 0)
    call WOS_PreviewLabels(Alucard_ID, 1, "Q2", "R2", "T2", "", "", "", "")
    call WOS_PreviewData(Alucard_ID, 2, "R Kit", "war3mapImported\\wos_Alucard_port.blp", AlucardQ_ID, AlucardW_ID, AlucardE_ID, AlucardW2_ID, AlucardT_ID, AlucardF_ID, AlucardG_ID)
    call WOS_PreviewLabels(Alucard_ID, 2, "RQ", "W", "RE", "R2", "T", "F", "G")
    call SaveInteger(WOS_PreviewTable, Alucard_ID, 66, 1)
    call SaveStr(WOS_PreviewTable, Alucard_ID, 88, "ReplaceableTextures\\CommandButtons\\BTNHero_Alucard_RQ.blp")
    call SaveStr(WOS_PreviewTable, Alucard_ID, 90, "ReplaceableTextures\\CommandButtons\\BTNHero_Alucard_RE.blp")
    call WOS_PreviewData(Kirito_ID, 0, "Base", "war3mapImported\\wos_Kirito_port.blp", KiritoQ_ID, KiritoW_ID, KiritoE_ID, KiritoR_ID, KiritoT_ID, KiritoF_ID, KiritoG_ID)
    call WOS_PreviewData(Kirito_ID, 1, "Alternative", "war3mapImported\\wos_Kirito_port.blp", KiritoE2_ID, KiritoR2_ID, KiritoT2_ID, KiritoG2_ID, 0, 0, 0)
    call WOS_PreviewLabels(Kirito_ID, 1, "E2", "R2", "T2", "G2", "", "", "")
    call WOS_PreviewData(Asta_ID, 0, "Base", "war3mapImported\\wos_Asta_port.blp", AstaQ_ID, AstaW_ID, AstaE_ID, AstaR_ID, AstaT_ID, AstaF_ID, AstaG_ID)
    call WOS_PreviewData(Asta_ID, 1, "Alternative", "war3mapImported\\wos_Asta_port.blp", AstaQ2_ID, AstaW2_ID, AstaR2_ID, AstaT2_ID, 0, 0, 0)
    call WOS_PreviewLabels(Asta_ID, 1, "Q2", "W2", "R2", "T2", "", "", "")
    call WOS_PreviewData(Asta_ID, 2, "T Kit", "war3mapImported\\wos_Asta_port.blp", AstaQ_ID, AstaW_ID, AstaE_ID, AstaR2_ID, AstaT_ID, AstaF_ID, AstaG_ID)
    call WOS_PreviewLabels(Asta_ID, 2, "Q", "W", "E", "R2", "T", "F", "G")
    call SaveInteger(WOS_PreviewTable, Asta_ID, 66, 1)
    call WOS_PreviewData(Milim_ID, 0, "Base", "war3mapImported\\wos_Milim_port.blp", MilimQ_ID, MilimW_ID, MilimE_ID, MilimR_ID, MilimT_ID, MilimF_ID, MilimG_ID)
    call WOS_PreviewData(Milim_ID, 1, "Alternative", "war3mapImported\\wos_Milim_port.blp", MilimW2_ID, MilimT2_ID, 0, 0, 0, 0, 0)
    call WOS_PreviewLabels(Milim_ID, 1, "W2", "T2", "", "", "", "", "")
    set clicks = CreateTrigger()
    call TriggerAddAction(clicks, function WOS_PreviewClick)
    loop
        exitwhen i >= 8
        set WOS_PreviewButton[i] = WUI_TextButton("WOSHeroForm", FRAME_MAIN3, "", 0.032, 0.018)
        call WUI_Place(WOS_PreviewButton[i], 0.714, 0.481 - I2R(i) * 0.020, 0.032, 0.018)
        call WUI_SetButtonTextScale(WOS_PreviewButton[i], 0.62)
        set edge = WUI_GoldFrame("WOSHeroFormEdge", WOS_PreviewButton[i], 0.002, 0.000)
        call BlzFrameSetLevel(WOS_PreviewButton[i], 12)
        call BlzFrameSetVisible(WOS_PreviewButton[i], false)
        call BlzTriggerRegisterFrameEvent(clicks, WOS_PreviewButton[i], FRAMEEVENT_CONTROL_CLICK)
        set i = i + 1
    endloop
    set WOS_PreviewReady = true
    if WOS_PreviewHero != 0 then
        call WOS_PreviewRender()
    endif
    set edge = null
    set clicks = null
endfunction

function GuideRefreshAbilityTooltip takes nothing returns nothing
    local integer i = 0
    local integer i2 = 0
    local string s
    local string s_name
    local string tooltipTitle = ""
    local string tooltipExtended = ""
    local string tooltipText = ""
    local integer id = 0
    local integer end = 0
    local player p = GuideTooltipRefreshPlayer
    local integer pid = 0
    local integer hoverSlot = GuideTooltipRefreshSlot
    local integer number_hero
    local real x = 0.025
    local real y = -0.05
    local integer k = 0
    local unit d = null

    // Функция вызывается только программно после выбора героя.
    if p == null or hoverSlot < 0 or hoverSlot >= 7 then
        set p = null
        return
    endif
    set pid = GetPlayerId(p)

    if hoverSlot < 7 then
        if GetLocalPlayer() == p then
            call WUI_ThemeText(FRAME_AbilityTooltipText[hoverSlot], "")
        endif
        if PlayerFrameCurrent_ID[pid] == Hero_ID0[0] then
            set i = 0
            set d = Hero_ID0_Dummy[i]
            if hoverSlot == 0 then
                set id = RaidenQ_ID
            elseif hoverSlot == 1 then
                set id = RaidenW_ID
            elseif hoverSlot == 2 then
                set id = RaidenE_ID
            elseif hoverSlot == 3 then
                set id = RaidenR_ID
            elseif hoverSlot == 4 then
                set id = RaidenT_ID
            elseif hoverSlot == 5 then
                set id = RaidenF_ID
            elseif hoverSlot == 6 then
                set id = RaidenG_ID
            endif
        elseif PlayerFrameCurrent_ID[pid] == Hero_ID0[1] then
            set i = 1
            set d = Hero_ID0_Dummy[i]
            if hoverSlot == 0 then
                set id = NeuvilletteQ_ID
            elseif hoverSlot == 1 then
                set id = NeuvilletteW_ID
            elseif hoverSlot == 2 then
                set id = NeuvilletteE_ID
            elseif hoverSlot == 3 then
                set id = NeuvilletteR_ID
            elseif hoverSlot == 4 then
                set id = NeuvilletteT_ID
            elseif hoverSlot == 5 then
                set id = NeuvilletteF_ID
            endif
        elseif PlayerFrameCurrent_ID[pid] == Hero_ID0[2] then
            set i = 2
            set d = Hero_ID0_Dummy[i]
            if hoverSlot == 0 then
                set id = PatriotQ_ID
            elseif hoverSlot == 1 then
                set id = PatriotW_ID
            elseif hoverSlot == 2 then
                set id = PatriotE_ID
            elseif hoverSlot == 3 then
                set id = PatriotR_ID
            elseif hoverSlot == 4 then
                set id = PatriotT_ID
            elseif hoverSlot == 5 then
                set id = PatriotF_ID
            elseif hoverSlot == 6 then
                set id = PatriotG_ID
            endif
        elseif PlayerFrameCurrent_ID[pid] == Hero_ID1[0] then
            set i = 0
            set d = Hero_ID1_Dummy[i]
            if hoverSlot == 0 then
                set id = KyorakuQ_ID
            elseif hoverSlot == 1 then
                set id = KyorakuW_ID
            elseif hoverSlot == 2 then
                set id = KyorakuE_ID
            elseif hoverSlot == 3 then
                set id = KyorakuR_ID
            elseif hoverSlot == 4 then
                set id = KyorakuT_ID
            elseif hoverSlot == 5 then
                set id = KyorakuF_ID
            endif
        elseif PlayerFrameCurrent_ID[pid] == Hero_ID1[1] then
            set i = 1
            set d = Hero_ID1_Dummy[i]
            if hoverSlot == 0 then
                set id = BazzBQ_ID
            elseif hoverSlot == 1 then
                set id = BazzBW_ID
            elseif hoverSlot == 2 then
                set id = BazzBE_ID
            elseif hoverSlot == 3 then
                set id = BazzBR_ID
            elseif hoverSlot == 4 then
                set id = BazzBT_ID
            elseif hoverSlot == 6 then
                set id = BazzBG_ID
            endif
        elseif PlayerFrameCurrent_ID[pid] == Hero_ID1[2] then
            set i = 2
            set d = Hero_ID1_Dummy[i]
            if hoverSlot == 0 then
                set id = HarribelQ_ID
            elseif hoverSlot == 1 then
                set id = HarribelW_ID
            elseif hoverSlot == 2 then
                set id = HarribelE_ID
            elseif hoverSlot == 3 then
                set id = HarribelR_ID
            elseif hoverSlot == 4 then
                set id = HarribelT_ID
            elseif hoverSlot == 6 then
                set id = HarribelG_ID
            endif
        elseif PlayerFrameCurrent_ID[pid] == Hero_ID1[3] then
            set i = 3
            set d = Hero_ID1_Dummy[i]
            if hoverSlot == 0 then
                set id = BarraganQ_ID
            elseif hoverSlot == 1 then
                set id = BarraganW_ID
            elseif hoverSlot == 2 then
                set id = BarraganE_ID
            elseif hoverSlot == 3 then
                set id = BarraganR_ID
            elseif hoverSlot == 4 then
                set id = BarraganT_ID
            elseif hoverSlot == 6 then
                set id = BarraganG_ID
            endif
        elseif PlayerFrameCurrent_ID[pid] == Hero_ID1[4] then
            set i = 4
            set d = Hero_ID1_Dummy[i]
            if hoverSlot == 0 then
                set id = StarrkQ_ID
            elseif hoverSlot == 1 then
                set id = StarrkW_ID
            elseif hoverSlot == 2 then
                set id = StarrkE_ID
            elseif hoverSlot == 3 then
                set id = StarrkR_ID
            elseif hoverSlot == 4 then
                set id = StarrkT_ID
            elseif hoverSlot == 6 then
                set id = StarrkG_ID
            endif
        elseif PlayerFrameCurrent_ID[pid] == Hero_ID1[5] then
            set i = 5
            set d = Hero_ID1_Dummy[i]
            if hoverSlot == 0 then
                set id = BambiettaQ_ID
            elseif hoverSlot == 1 then
                set id = BambiettaW_ID
            elseif hoverSlot == 2 then
                set id = BambiettaE_ID
            elseif hoverSlot == 3 then
                set id = BambiettaR_ID
            elseif hoverSlot == 4 then
                set id = BambiettaT_ID
            elseif hoverSlot == 6 then
                set id = BambiettaG_ID
            endif
        elseif PlayerFrameCurrent_ID[pid] == Hero_ID2[0] then
            set i = 0
            set d = Hero_ID2_Dummy[i]
            if hoverSlot == 0 then
                set id = NatsuQ_ID
            elseif hoverSlot == 1 then
                set id = NatsuW_ID
            elseif hoverSlot == 2 then
                set id = NatsuE_ID
            elseif hoverSlot == 3 then
                set id = NatsuR_ID
            elseif hoverSlot == 4 then
                set id = NatsuT_ID
            elseif hoverSlot == 5 then
                set id = NatsuF_ID
            elseif hoverSlot == 6 then
                set id = NatsuG_ID
            endif
        elseif PlayerFrameCurrent_ID[pid] == Hero_ID2[1] then
            set i = 1
            set d = Hero_ID2_Dummy[i]
            if hoverSlot == 0 then
                set id = ErzaQ_ID
                if GetLocalPlayer() == p then
                    call WUI_ThemeTexture(FRAME_HeroModel, "war3mapimported\\wos_ErzaQ_port", 0, false)
                endif
            elseif hoverSlot == 1 then
                set id = ErzaW_ID
                if GetLocalPlayer() == p then
                    call WUI_ThemeTexture(FRAME_HeroModel, "war3mapimported\\wos_ErzaW_port", 0, false)
                endif
            elseif hoverSlot == 2 then
                set id = ErzaE_ID
                if GetLocalPlayer() == p then
                    call WUI_ThemeTexture(FRAME_HeroModel, "war3mapimported\\wos_ErzaE_port", 0, false)
                endif
            elseif hoverSlot == 3 then
                set id = ErzaR_ID
                if GetLocalPlayer() == p then
                    call WUI_ThemeTexture(FRAME_HeroModel, "war3mapimported\\wos_ErzaR_port", 0, false)
                endif
            elseif hoverSlot == 4 then
                set id = ErzaT_ID
                if GetLocalPlayer() == p then
                    call WUI_ThemeTexture(FRAME_HeroModel, "war3mapimported\\wos_ErzaT_port", 0, false)
                endif
            elseif hoverSlot == 5 then
                set id = ErzaF_ID
                if GetLocalPlayer() == p then
                    call WUI_ThemeTexture(FRAME_HeroModel, "war3mapimported\\wos_Erza_port", 0, false)
                endif
            elseif hoverSlot == 6 then
                set id = ErzaG_ID
                if GetLocalPlayer() == p then
                    call WUI_ThemeTexture(FRAME_HeroModel, "war3mapimported\\wos_Erza_port", 0, false)
                endif
            endif
        elseif PlayerFrameCurrent_ID[pid] == Hero_ID2[2] then
            set i = 2
            set d = Hero_ID2_Dummy[i]
            if hoverSlot == 0 then
                set id = BrandishQ_ID
            elseif hoverSlot == 1 then
                set id = BrandishW_ID
            elseif hoverSlot == 2 then
                set id = BrandishE_ID
            elseif hoverSlot == 3 then
                set id = BrandishR_ID
            elseif hoverSlot == 4 then
                set id = BrandishT_ID
            elseif hoverSlot == 5 then
                set id = BrandishF_ID
            endif
        elseif PlayerFrameCurrent_ID[pid] == Hero_ID2[3] then
            set i = 3
            set d = Hero_ID2_Dummy[i]
            if hoverSlot == 0 then
                set id = LaxusQ_ID
            elseif hoverSlot == 1 then
                set id = LaxusW_ID
            elseif hoverSlot == 2 then
                set id = LaxusE_ID
            elseif hoverSlot == 3 then
                set id = LaxusR_ID
            elseif hoverSlot == 4 then
                set id = LaxusT_ID
            elseif hoverSlot == 5 then
                set id = LaxusF_ID
            elseif hoverSlot == 6 then
                set id = LaxusG_ID
            endif
        elseif PlayerFrameCurrent_ID[pid] == Hero_ID3[0] then
            set i = 0
            set d = Hero_ID3_Dummy[i]
            if hoverSlot == 0 then
                set id = AkainuQ_ID
            elseif hoverSlot == 1 then
                set id = AkainuW_ID
            elseif hoverSlot == 2 then
                set id = AkainuE_ID
            elseif hoverSlot == 3 then
                set id = AkainuR_ID
            elseif hoverSlot == 4 then
                set id = AkainuT_ID
            elseif hoverSlot == 5 then
                set id = AkainuF_ID
            endif
        elseif PlayerFrameCurrent_ID[pid] == Hero_ID4[0] then
            set i = 0
            set d = Hero_ID4_Dummy[i]
            if hoverSlot == 0 then
                set id = GojoQ_ID
            elseif hoverSlot == 1 then
                set id = GojoW_ID
            elseif hoverSlot == 2 then
                set id = GojoE_ID
            elseif hoverSlot == 3 then
                set id = GojoR_ID
            elseif hoverSlot == 4 then
                set id = GojoT_ID
            elseif hoverSlot == 5 then
                set id = GojoF_ID
            endif
        elseif PlayerFrameCurrent_ID[pid] == Hero_ID5[0] then
            set i = 0
            set d = Hero_ID5_Dummy[i]
            if hoverSlot == 0 then
                set id = TomiokaQ_ID
            elseif hoverSlot == 1 then
                set id = TomiokaW_ID
            elseif hoverSlot == 2 then
                set id = TomiokaE_ID
            elseif hoverSlot == 3 then
                set id = TomiokaR_ID
            elseif hoverSlot == 4 then
                set id = TomiokaT_ID
            elseif hoverSlot == 5 then
                set id = TomiokaF_ID
            elseif hoverSlot == 6 then
                set id = TomiokaG_ID
            endif
        elseif PlayerFrameCurrent_ID[pid] == Hero_ID5[1] then
            set i = 1
            set d = Hero_ID5_Dummy[i]
            if hoverSlot == 0 then
                set id = AlterSaberQ_ID
            elseif hoverSlot == 1 then
                set id = AlterSaberW_ID
            elseif hoverSlot == 2 then
                set id = AlterSaberE_ID
            elseif hoverSlot == 3 then
                set id = AlterSaberR_ID
            elseif hoverSlot == 4 then
                set id = AlterSaberT_ID
            elseif hoverSlot == 5 then
                set id = AlterSaberF_ID
            elseif hoverSlot == 6 then
                set id = AlterSaberG_ID
            endif
        elseif PlayerFrameCurrent_ID[pid] == Hero_ID4[1] then
            set i = 1
            set d = Hero_ID4_Dummy[i]
            if hoverSlot == 0 then
                set id = KenjakuQ_ID
            elseif hoverSlot == 1 then
                set id = KenjakuW_ID
            elseif hoverSlot == 2 then
                set id = KenjakuE_ID
            elseif hoverSlot == 3 then
                set id = KenjakuR_ID
            elseif hoverSlot == 4 then
                set id = KenjakuT_ID
            elseif hoverSlot == 5 then
                set id = KenjakuF_ID
            elseif hoverSlot == 6 then
                set id = KenjakuG_ID
            endif
        elseif PlayerFrameCurrent_ID[pid] == Hero_ID5[2] then
            set i = 2
            set d = Hero_ID5_Dummy[i]
            if hoverSlot == 0 then
                set id = InoriQ_ID
            elseif hoverSlot == 1 then
                set id = InoriW_ID
            elseif hoverSlot == 2 then
                set id = InoriE_ID
            elseif hoverSlot == 3 then
                set id = InoriR_ID
            elseif hoverSlot == 4 then
                set id = InoriT_ID
            elseif hoverSlot == 5 then
                set id = InoriF_ID
            elseif hoverSlot == 6 then
                set id = InoriG_ID
            endif
        elseif PlayerFrameCurrent_ID[pid] == Hero_ID5[3] then
            set i = 3
            set d = Hero_ID5_Dummy[i]
            if hoverSlot == 0 then
                set id = OkarunQ_ID
            elseif hoverSlot == 1 then
                set id = OkarunW_ID
            elseif hoverSlot == 2 then
                set id = OkarunE_ID
            elseif hoverSlot == 3 then
                set id = OkarunR_ID
            elseif hoverSlot == 4 then
                set id = OkarunT_ID
            elseif hoverSlot == 5 then
                set id = OkarunF_ID
            endif
        elseif PlayerFrameCurrent_ID[pid] == Hero_ID5[4] then
            set i = 4
            set d = Hero_ID5_Dummy[i]
            if hoverSlot == 0 then
                set id = TsunaQ_ID
            elseif hoverSlot == 1 then
                set id = TsunaW_ID
            elseif hoverSlot == 2 then
                set id = TsunaE_ID
            elseif hoverSlot == 3 then
                set id = TsunaR_ID
            elseif hoverSlot == 4 then
                set id = TsunaT_ID
            elseif hoverSlot == 5 then
                set id = TsunaF_ID
            elseif hoverSlot == 6 then
                set id = TsunaG_ID
            endif
        elseif PlayerFrameCurrent_ID[pid] == Hero_ID5[5] then
            set i = 5
            set d = Hero_ID5_Dummy[i]
            if hoverSlot == 0 then
                set id = TakeshiQ_ID
            elseif hoverSlot == 1 then
                set id = TakeshiW_ID
            elseif hoverSlot == 2 then
                set id = TakeshiE_ID
            elseif hoverSlot == 3 then
                set id = TakeshiR_ID
            elseif hoverSlot == 4 then
                set id = TakeshiT_ID
            elseif hoverSlot == 5 then
                set id = TakeshiF_ID
            elseif hoverSlot == 6 then
                set id = TakeshiG_ID
            endif
        elseif PlayerFrameCurrent_ID[pid] == Hero_ID5[6] then
            set i = 6
            set d = Hero_ID5_Dummy[i]
            if hoverSlot == 0 then
                set id = DarkShikiQ_ID
            elseif hoverSlot == 1 then
                set id = DarkShikiW_ID
            elseif hoverSlot == 2 then
                set id = DarkShikiE_ID
            elseif hoverSlot == 3 then
                set id = DarkShikiR_ID
            elseif hoverSlot == 4 then
                set id = DarkShikiT_ID
            elseif hoverSlot == 5 then
                set id = DarkShikiF_ID
            elseif hoverSlot == 6 then
                set id = DarkShikiG_ID
            endif
        elseif PlayerFrameCurrent_ID[pid] == Hero_ID5[7] then
            set i = 7
            set d = Hero_ID5_Dummy[i]
            if hoverSlot == 0 then
                set id = RimuruQ_ID
            elseif hoverSlot == 1 then
                set id = RimuruW_ID
            elseif hoverSlot == 2 then
                set id = RimuruE_ID
            elseif hoverSlot == 3 then
                set id = RimuruR_ID
            elseif hoverSlot == 4 then
                set id = RimuruT_ID
            elseif hoverSlot == 5 then
                set id = RimuruF_ID
            elseif hoverSlot == 6 then
                set id = RimuruG_ID
            endif
        elseif PlayerFrameCurrent_ID[pid] == Hero_ID5[8] then
            set i = 8
            set d = Hero_ID5_Dummy[i]
            if hoverSlot == 0 then
                set id = AlucardQ_ID
            elseif hoverSlot == 1 then
                set id = AlucardW_ID
            elseif hoverSlot == 2 then
                set id = AlucardE_ID
            elseif hoverSlot == 3 then
                set id = AlucardR_ID
            elseif hoverSlot == 4 then
                set id = AlucardT_ID
            elseif hoverSlot == 5 then
                set id = AlucardF_ID
            elseif hoverSlot == 6 then
                set id = AlucardG_ID
            endif
        elseif PlayerFrameCurrent_ID[pid] == Hero_ID4[2] then
            set i = 2
            set d = Hero_ID4_Dummy[i]
            if hoverSlot == 0 then
                set id = MahoragaQ_ID
            elseif hoverSlot == 1 then
                set id = MahoragaW_ID
            elseif hoverSlot == 2 then
                set id = MahoragaE_ID
            elseif hoverSlot == 3 then
                set id = MahoragaR_ID
            elseif hoverSlot == 4 then
                set id = MahoragaT_ID
            elseif hoverSlot == 5 then
                set id = MahoragaF_ID
            elseif hoverSlot == 6 then
                set id = MahoragaG_ID
            endif
        elseif PlayerFrameCurrent_ID[pid] == Hero_ID4[3] then
            set i = 3
            set d = Hero_ID4_Dummy[i]
            if hoverSlot == 0 then
                set id = TojiQ_ID
            elseif hoverSlot == 1 then
                set id = TojiW_ID
            elseif hoverSlot == 2 then
                set id = TojiE_ID
            elseif hoverSlot == 3 then
                set id = TojiR_ID
            elseif hoverSlot == 4 then
                set id = TojiT_ID
            elseif hoverSlot == 5 then
                set id = TojiF_ID
            elseif hoverSlot == 6 then
                set id = TojiG_ID
            endif
        elseif PlayerFrameCurrent_ID[pid] == Hero_ID5[9] then
            set i = 9
            set d = Hero_ID5_Dummy[i]
            if hoverSlot == 0 then
                set id = KiritoQ_ID
            elseif hoverSlot == 1 then
                set id = KiritoW_ID
            elseif hoverSlot == 2 then
                set id = KiritoE_ID
            elseif hoverSlot == 3 then
                set id = KiritoR_ID
            elseif hoverSlot == 4 then
                set id = KiritoT_ID
            elseif hoverSlot == 5 then
                set id = KiritoF_ID
            elseif hoverSlot == 6 then
                set id = KiritoG_ID
            endif
        elseif PlayerFrameCurrent_ID[pid] == Hero_ID5[10] then
            set i = 10
            set d = Hero_ID5_Dummy[i]
            if hoverSlot == 0 then
                set id = AstaQ_ID
            elseif hoverSlot == 1 then
                set id = AstaW_ID
            elseif hoverSlot == 2 then
                set id = AstaE_ID
            elseif hoverSlot == 3 then
                set id = AstaR_ID
            elseif hoverSlot == 4 then
                set id = AstaT_ID
            elseif hoverSlot == 5 then
                set id = AstaF_ID
            elseif hoverSlot == 6 then
                set id = AstaG_ID
            endif
        elseif PlayerFrameCurrent_ID[pid] == Hero_ID5[11] then
            set i = 11
            set d = Hero_ID5_Dummy[i]
            if hoverSlot == 0 then
                set id = AinzQ_ID
            elseif hoverSlot == 1 then
                set id = AinzW_ID
            elseif hoverSlot == 2 then
                set id = AinzE_ID
            elseif hoverSlot == 3 then
                set id = AinzR_ID
            elseif hoverSlot == 4 then
                set id = AinzT_ID
            elseif hoverSlot == 5 then
                set id = AinzF_ID
            elseif hoverSlot == 6 then
                set id = AinzG_ID
            endif
        elseif PlayerFrameCurrent_ID[pid] == Hero_ID5[12] then
            set i = 12
            set d = Hero_ID5_Dummy[i]
            if hoverSlot == 0 then
                set id = FrierenQ_ID
            elseif hoverSlot == 1 then
                set id = FrierenW_ID
            elseif hoverSlot == 2 then
                set id = FrierenE_ID
            elseif hoverSlot == 3 then
                set id = FrierenR_ID
            elseif hoverSlot == 4 then
                set id = FrierenT_ID
            elseif hoverSlot == 5 then
                set id = FrierenF_ID
            elseif hoverSlot == 6 then
                set id = FrierenG_ID
            endif
        // HERO TRANSFER: Milim / GuideRefreshAbilityTooltip
        elseif PlayerFrameCurrent_ID[pid] == Hero_ID5[13] then
            set i = 13
            set d = Hero_ID5_Dummy[i]
            if hoverSlot == 0 then
                set id = MilimQ_ID
            elseif hoverSlot == 1 then
                set id = MilimW_ID
            elseif hoverSlot == 2 then
                set id = MilimE_ID
            elseif hoverSlot == 3 then
                set id = MilimR_ID
            elseif hoverSlot == 4 then
                set id = MilimT_ID
            elseif hoverSlot == 5 then
                set id = MilimF_ID
            elseif hoverSlot == 6 then
                set id = MilimG_ID
            endif
        // HERO TRANSFER: Crocodile / GuideRefreshAbilityTooltip
        elseif PlayerFrameCurrent_ID[pid] == Hero_ID3[1] then
            set i = 1
            set d = Hero_ID3_Dummy[i]
            if hoverSlot == 0 then
                set id = CrocodileQ_ID
            elseif hoverSlot == 1 then
                set id = CrocodileW_ID
            elseif hoverSlot == 2 then
                set id = CrocodileE_ID
            elseif hoverSlot == 3 then
                set id = CrocodileR_ID
            elseif hoverSlot == 4 then
                set id = CrocodileT_ID
            elseif hoverSlot == 5 then
                set id = CrocodileF_ID
            elseif hoverSlot == 6 then
                set id = CrocodileG_ID
            endif
        // HERO TRANSFER: Frostnova / GuideRefreshAbilityTooltip
        elseif PlayerFrameCurrent_ID[pid] == Hero_ID0[3] then
            set i = 3
            set d = Hero_ID0_Dummy[i]
            if hoverSlot == 0 then
                set id = FrostnovaQ_ID
            elseif hoverSlot == 1 then
                set id = FrostnovaW_ID
            elseif hoverSlot == 2 then
                set id = FrostnovaE_ID
            elseif hoverSlot == 3 then
                set id = FrostnovaR_ID
            elseif hoverSlot == 4 then
                set id = FrostnovaT_ID
            elseif hoverSlot == 5 then
                set id = FrostnovaF_ID
            endif
        // HERO TRANSFER: Altair / GuideRefreshAbilityTooltip
        elseif PlayerFrameCurrent_ID[pid] == Hero_ID5[14] then
            set i = 14
            set d = Hero_ID5_Dummy[i]
            if hoverSlot == 0 then
                set id = AltairQ_ID
            elseif hoverSlot == 1 then
                set id = AltairW_ID
            elseif hoverSlot == 2 then
                set id = AltairE_ID
            elseif hoverSlot == 3 then
                set id = AltairR_ID
            elseif hoverSlot == 4 then
                set id = AltairT_ID
            elseif hoverSlot == 5 then
                set id = AltairF_ID
            elseif hoverSlot == 6 then
                set id = AltairG_ID
            endif
        // HERO TRANSFER: Nahida / GuideRefreshAbilityTooltip
        elseif PlayerFrameCurrent_ID[pid] == Hero_ID0[4] then
            set i = 4
            set d = Hero_ID0_Dummy[i]
            if hoverSlot == 0 then
                set id = NahidaQ_ID
            elseif hoverSlot == 1 then
                set id = NahidaW_ID
            elseif hoverSlot == 2 then
                set id = NahidaE_ID
            elseif hoverSlot == 3 then
                set id = NahidaR_ID
            elseif hoverSlot == 4 then
                set id = NahidaT_ID
            elseif hoverSlot == 5 then
                set id = NahidaF_ID
            elseif hoverSlot == 6 then
                set id = NahidaG_ID
            endif
        // HERO TRANSFER: Ricardo / GuideRefreshAbilityTooltip
        elseif PlayerFrameCurrent_ID[pid] == Hero_ID0[5] then
            set i = 5
            set d = Hero_ID0_Dummy[i]
            if hoverSlot == 0 then
                set id = RicardoQ_ID
            elseif hoverSlot == 1 then
                set id = RicardoW_ID
            elseif hoverSlot == 2 then
                set id = RicardoE_ID
            elseif hoverSlot == 3 then
                set id = RicardoR_ID
            elseif hoverSlot == 4 then
                set id = RicardoT_ID
            elseif hoverSlot == 5 then
                set id = RicardoF_ID
            elseif hoverSlot == 6 then
                set id = RicardoG_ID
            endif
        // HERO TRANSFER: Chen / GuideRefreshAbilityTooltip
        elseif PlayerFrameCurrent_ID[pid] == Hero_ID0[6] then
            set i = 6
            set d = Hero_ID0_Dummy[i]
            if hoverSlot == 0 then
                set id = ChenQ_ID
            elseif hoverSlot == 1 then
                set id = ChenW_ID
            elseif hoverSlot == 2 then
                set id = ChenE_ID
            elseif hoverSlot == 3 then
                set id = ChenR_ID
            elseif hoverSlot == 4 then
                set id = ChenT_ID
            elseif hoverSlot == 5 then
                set id = ChenF_ID
            elseif hoverSlot == 6 then
                set id = ChenG_ID
            endif
        endif
        if id != 0 then
            // Read the same global research text written by UniversalTooltips.
            // A preview dummy may still hold its original ability field values.
            set tooltipTitle = BlzGetAbilityResearchTooltip(id, 0)
            set tooltipExtended = BlzGetAbilityResearchExtendedTooltip(id, 0)
            if tooltipTitle == null or tooltipTitle == "" or tooltipTitle == "Tool tip missing!" then
                set tooltipTitle = BlzGetAbilityTooltip(id, 0)
            endif
            if tooltipExtended == null or tooltipExtended == "" or tooltipExtended == "Tool tip missing!" then
                set tooltipExtended = BlzGetAbilityExtendedTooltip(id, 0)
            endif
            set tooltipText = tooltipTitle + "|n|n" + tooltipExtended
            if GetLocalPlayer() == p then
                call WUI_ThemeText(FRAME_AbilityTooltipText[hoverSlot], tooltipText)
            endif
        endif
    endif
    set i = 0
    set d = null
    set p = null
endfunction

function OnClick takes nothing returns nothing
    local framehandle clicked = BlzGetTriggerFrame()
    local integer i = 0
    local integer i2 = 0
    local string s
    local string s_name
    local string iconQ
    local string iconW
    local string iconE
    local string iconR
    local string iconT
    local string iconF
    local string iconG
    local string heroModelPath
    local string heroStrText
    local string heroAgiText
    local string heroIntText
    local string heroAtkText
    local string heroArmorText
    local string heroMoveSpeedText
    local string heroAttackSpeedText
    local boolean frameFEnabled
    local boolean frameGEnabled
    local boolean heroIsMelee
    local integer heroPrimaryAttribute
    local integer statId = 0
    local integer id = 0
    local integer end = 0
    local integer k3 = 0
    local player p = GetTriggerPlayer()
    local integer pid = GetPlayerId(p)
    local boolean canShowSwap = IsAllyExist(p) or TestMode == true or CaptainDraftPreRoundUnlimitedSwap
    local boolean testUnitPickHandled = false
    local boolean prioHero = false
    local boolean prioWindow = false
    local boolean prioConfirm = false
    local integer number_hero
    local real x = 0.025
    local real y = -0.05
    local real BaseX
    local integer b = 0
    local real BaseY
    local unit d = null
    local integer k = 0
    // Press glow on the clicked pick control (local presentation, pooled frames).
    if GetLocalPlayer() == p then
        call WUI_FxPress(clicked)
    endif
    // Observers may browse pages and hero information, but all gameplay actions
    // in the picker are read-only for player slots 11-15.
    if IsObserverSlot(pid) and (clicked == FRAME_Repick[pid] or clicked == FRAME_Swap[pid] or clicked == FRAME_Pick[2] or clicked == FRAME_Pick[3] or clicked == FRAME_Pick[4]) then
        set clicked = null
        set p = null
        call WOS_FinishPickerClick()
        return
    endif
    if CaptainDraftMode then
        call CaptainDraft_HideLegacyUI()
    endif
    if CaptainDraftMode and CaptainDraftStage == 0 and (clicked == FRAME_Pick[2] or clicked == FRAME_Pick[3] or clicked == FRAME_Pick[4]) then
        set clicked = null
        set p = null
        call WOS_FinishPickerClick()
        return
    endif
    // The separate Dota-style captain draft owns the confirm button and the
    // large bottom claim slots. Keep it ahead of the regular pick/repick logic so
    // a captain click can never fall through into the normal picker.
    if CaptainDraftMode and CaptainDraftStage == 1 and clicked == FRAME_Pick[4] then
        call CaptainDraft_Confirm(pid)
        call CaptainDraft_ApplyPending()
        set clicked = null
        set p = null
        call WOS_FinishPickerClick()
        return
    endif
    if CaptainDraftMode and CaptainDraftStage == 2 and clicked == FRAME_Pick[2] then
        call CaptainDraft_Confirm(pid)
        call CaptainDraft_ApplyPending()
        set clicked = null
        set p = null
        call WOS_FinishPickerClick()
        return
    endif
    if CaptainDraftMode and CaptainDraftStage == 3 then
        set k = 0
        loop
            exitwhen k >= 10
            if clicked == FRAME_PlayerPick[k] then
                call CaptainDraft_Claim(pid, k)
                if CaptainDraftFinishPending then
                    call CaptainDraft_Finish()
                endif
                call CaptainDraft_ApplyPending()
                set clicked = null
                set p = null
                call WOS_FinishPickerClick()
                return
            endif
            set k = k + 1
        endloop
    endif
    if clicked == FRAME_Repick[pid] then
        call Repick(p)
    endif
    if clicked == FRAME_Swap[pid] then
        // Real flow: a small menu of allies opens under SWAP; the chosen ally
        // gets an Accept / Decline window. In TestMode a toggle next to SWAP
        // switches between this flow and the old instant "replace hero".
        if WOS_SwapUsesMenu(pid) then
            call WOS_SwapMenuToggle(p)
        else
        // TestMode: return player to pick screen
            if Hero[pid] != null then
                if GetUnitTypeId(Hero[pid]) == Erza_ID then
                    call ErzaF_Start(Hero[pid])
                endif
                call WUI_ReleaseHeroMeters(pid)
                call RemoveUnit(Hero[pid])
                set Hero[pid] = null
                set level_id[pid] = 0
            endif
            call TestUnit_EndRoundForRepick()
            if GetLocalPlayer() == Player(pid) then
                call BlzFrameSetVisible(FRAME_MAIN, true)
                call BlzFrameSetVisible(FRAME_StatusHeroMain, false)
                call BlzFrameSetVisible(FRAME_StatusHeroMain2, false)
                call BlzFrameSetVisible(FRAME_StatusHeroMain4, true)
            endif
            call HideBottomUI(Player(pid), true)
            set Shop_Active[pid] = false
            call WUI_SetShopRmb(pid, false)
            if GetLocalPlayer() == p then
                call BlzFrameSetVisible(FRAME_ShopMAIN, false)
            endif
            call BlzFrameSetEnable(FRAME_Repick[pid], false)
            call BlzFrameSetVisible(FRAME_Repick[pid], false)
            call BlzFrameSetEnable(FRAME_Swap[pid], false)
            call BlzFrameSetVisible(FRAME_Swap[pid], false)
        // Restore hero slots on the pick page so player can re-pick
            set PlayerFrameCurrent_ID[pid] = 0
            call ReloadHeroPage(PlayerFrameCurrentPage_ID[pid], Player(pid))
        endif
    endif
    set k = 0
    if clicked == Frame_PageHeroList[0] or clicked == Frame_PageHeroList[1] or clicked == Frame_PageHeroList[2] or clicked == Frame_PageHeroList[3] or clicked == Frame_PageHeroList[4] or clicked == Frame_PageHeroList[5] then
        set PlayerFrameCurrent_ID[pid] = 0
        call MakeSoundLocal("Pick\\PickCount5",p)
        if GetLocalPlayer() == p then
            call WUI_ThemeTexture(FRAME_ICON6[0], "ReplaceableTextures\\CommandButtons\\BTNSelectHeroOn", 0, false)
            call WUI_ThemeTexture(FRAME_ICON6[1], "ReplaceableTextures\\CommandButtons\\BTNSelectHeroOn", 0, false)
            call WUI_ThemeTexture(FRAME_ICON6[2], "ReplaceableTextures\\CommandButtons\\BTNSelectHeroOn", 0, false)
            call WUI_ThemeTexture(FRAME_ICON6[3], "ReplaceableTextures\\CommandButtons\\BTNSelectHeroOn", 0, false)
            call WUI_ThemeTexture(FRAME_ICON6[4], "ReplaceableTextures\\CommandButtons\\BTNSelectHeroOn", 0, false)
            call WUI_ThemeTexture(FRAME_ICON6[5], "ReplaceableTextures\\CommandButtons\\BTNSelectHeroOn", 0, false)
            call WUI_ThemeTexture(FRAME_ICON6[6], "ReplaceableTextures\\CommandButtons\\BTNSelectHeroOn", 0, false)
            call BlzFrameSetVisible(FRAME_ICON5[5], true)
            call BlzFrameSetVisible(FRAME_ICON5[6], true)
            call BlzFrameSetVisible(FRAME_ICON6[5], true)
            call BlzFrameSetVisible(FRAME_ICON6[6], true)
            call BlzFrameSetEnable(FRAME_ICON5[5], true)
            call BlzFrameSetEnable(FRAME_ICON5[6], true)
            call WUI_ThemeTexture(FRAME_HeroModel, "Textures\\black32.blp", 0, false)
            call BlzFrameSetVisible(FRAME_HeroAttribute, false)
            call BlzFrameSetVisible(FRAME_HeroAttackType, false)
            call BlzFrameSetVisible(FRAME_HeroStr, false)
            call WOS_ShowPickStatDecor(false)
            call BlzFrameSetVisible(FRAME_HeroAgi, false)
            call BlzFrameSetVisible(FRAME_PlayerPickDifficultPlate, false)
            call BlzFrameSetVisible(FRAME_PlayerPickAnimePlate, false)
            call BlzFrameSetVisible(FRAME_HeroInt, false)
            call BlzFrameSetVisible(FRAME_HeroAtk, false)
            call BlzFrameSetVisible(FRAME_HeroArmor, false)
            call BlzFrameSetVisible(FRAME_HeroMS, false)
            call BlzFrameSetVisible(FRAME_HeroAS, false)
            call WUI_SetButtonCaption(FRAME_HeroName, "Hero Name")
                call WOS_PreviewClear()
        endif
        if clicked == Frame_PageHeroList[0] then
            set PlayerFrameCurrentPage_ID[pid] = 1
        elseif clicked == Frame_PageHeroList[1] then
            set PlayerFrameCurrentPage_ID[pid] = 2
        elseif clicked == Frame_PageHeroList[2] then
            set PlayerFrameCurrentPage_ID[pid] = 3
        elseif clicked == Frame_PageHeroList[3] then
            set PlayerFrameCurrentPage_ID[pid] = 4
        elseif clicked == Frame_PageHeroList[4] then
            set PlayerFrameCurrentPage_ID[pid] = 5
        elseif clicked == Frame_PageHeroList[5] then
            set PlayerFrameCurrentPage_ID[pid] = 6
        endif
        call ReloadHeroPage(PlayerFrameCurrentPage_ID[pid], p)
    endif
  
 
if clicked == FRAME_Pick[4] then
    call WOS_ProposeHeroBan(p)
endif
if clicked == WOS_PrioChoiceButton then
    call WOS_PriorityChoiceClick(p)
endif
if clicked == WOS_ProtectButton then
    call WOS_ProtectHeroClick(p)
endif

    set k3 = 0
    loop
        exitwhen k3 == 30
        if clicked == FRAME_ICON[k3] then
        call MakeSoundLocal("Pick\\PickCount6",p)
            if PlayerFrameCurrentPage_ID[pid] == 1 and Hero_ID0[k3] != 0 and Hero_ID0[k3] != 12 then
                if k3 == 0 then
                    set s = "Raiden"
                    set s_name = "Raiden Ei"
                    if GetLocalPlayer() == p then
                        call WUI_ThemeText(FRAME_PlayerPickDifficultText, "|c00FFFC01Difficulty: " + "|c0028E800Easy|r")
                    endif
                    set b = 2
                elseif k3 == 1 then
                    set b = 4
                    set s = "Neuvillette"
                    set s_name = "Neuvillette"
                    if GetLocalPlayer() == p then
                        call WUI_ThemeText(FRAME_PlayerPickDifficultText, "|c00FFFC01Difficulty: " + "|c0028E800Easy|r")
                    endif
                 elseif k3 == 2 then
                    set b = 2
                    set s = "Patriot"
                    set s_name = "Patriot"
                    if GetLocalPlayer() == p then
                        call WUI_ThemeText(FRAME_PlayerPickDifficultText, "|c00FFFC01Difficulty: " + "|c00FF0303Hard|r")
                    endif
                // HERO TRANSFER: Frostnova / OnClick details
                elseif GetHeroId(PlayerFrameCurrentPage_ID[pid], k3) == Frostnova_ID then
                    set s = "Frostnova"
                    set b = 4
                    set s_name = "Frostnova"
                    if GetLocalPlayer() == p then
                        call WUI_ThemeText(FRAME_PlayerPickDifficultText, "|c00FFFC01Difficulty: " + "|c00FF9428Normal|r")
                    endif
                // HERO TRANSFER: Nahida / OnClick details
                elseif GetHeroId(PlayerFrameCurrentPage_ID[pid], k3) == Nahida_ID then
                    set s = "Nahida"
                    set b = 2
                    set s_name = "Nahida"
                    if GetLocalPlayer() == p then
                        call WUI_ThemeText(FRAME_PlayerPickDifficultText, "|c00FFFC01Difficulty: " + "|c0028E800Easy|r")
                    endif
                // HERO TRANSFER: Ricardo / OnClick details
                elseif GetHeroId(PlayerFrameCurrentPage_ID[pid], k3) == Ricardo_ID then
                    set s = "Ricardo"
                    set b = 2
                    set s_name = "Ricardo"
                    if GetLocalPlayer() == p then
                        call WUI_ThemeText(FRAME_PlayerPickDifficultText, "|c00FFFC01Difficulty: " + "|c00FF0303Hard|r")
                    endif
                // HERO TRANSFER: Chen / OnClick details
                elseif GetHeroId(PlayerFrameCurrentPage_ID[pid], k3) == Chen_ID then
                    set s = "Chen"
                    set b = 2
                    set s_name = "Ch'en"
                    if GetLocalPlayer() == p then
                        call WUI_ThemeText(FRAME_PlayerPickDifficultText, "|c00FFFC01Difficulty: " + "|c00FF0303Hard|r")
                    endif
                endif
                set PlayerFrameCurrent_ID[pid] = Hero_ID0[k3]
                set d = Hero_ID0_Dummy[k3]
            elseif PlayerFrameCurrentPage_ID[pid] == 2 and Hero_ID1[k3] != 0 then
                if k3 == 0 then
                    set b = 4
                    set s = "Kyoraku"
                    set s_name = "Kyoraku Shunsui"
                    if GetLocalPlayer() == p then
                        call WUI_ThemeText(FRAME_PlayerPickDifficultText, "|c00FFFC01Difficulty: " + "|c00FF0303Hard|r")
                    endif
                elseif k3 == 1 then
                    set b = 3
                    set s = "BazzB"
                    set s_name = "BazzB"
                    if GetLocalPlayer() == p then
                        call WUI_ThemeText(FRAME_PlayerPickDifficultText, "|c00FFFC01Difficulty: " + "|c0028E800Easy|r")
                    endif
                elseif k3 == 2 then
                    set b = 3
                    set s = "Harribel"
                    set s_name = "Harribel"
                    if GetLocalPlayer() == p then
                        call WUI_ThemeText(FRAME_PlayerPickDifficultText, "|c00FFFC01Difficulty: " + "|c0028E800Easy|r")
                    endif
                elseif k3 == 3 then
                    set b = 3
                    set s = "Barragan"
                    set s_name = "Barragan"
                    if GetLocalPlayer() == p then
                        call WUI_ThemeText(FRAME_PlayerPickDifficultText, "|c00FFFC01Difficulty: " + "|c0028E800Easy|r")
                    endif
                elseif k3 == 4 then
                    set b = 3
                    set s = "Starrk"
                    set s_name = "Starrk"
                    if GetLocalPlayer() == p then
                        call WUI_ThemeText(FRAME_PlayerPickDifficultText, "|c00FFFC01Difficulty: " + "|c00FF9428Normal|r")
                    endif
                elseif k3 == 5 then
                    set b = 3
                    set s = "Bambietta"
                    set s_name = "Bambietta"
                    if GetLocalPlayer() == p then
                        call WUI_ThemeText(FRAME_PlayerPickDifficultText, "|c00FFFC01Difficulty: " + "|c0028E800Easy|r")
                    endif
                endif
                set PlayerFrameCurrent_ID[pid] = Hero_ID1[k3]
                set d = Hero_ID1_Dummy[k3]
            elseif PlayerFrameCurrentPage_ID[pid] == 3 and Hero_ID2[k3] != 0 then
                if k3 == 0 then
                    set b = 2
                    set s = "Natsu"
                    set s_name = "Natsu Dragneel"
                    if GetLocalPlayer() == p then
                        call WUI_ThemeText(FRAME_PlayerPickDifficultText, "|c00FFFC01Difficulty: " + "|c0028E800Easy|r")
                    endif
                elseif k3 == 1 then
                    set b = 2
                    set s = "Erza"
                    set s_name = "Erza Scarlet"
                    if GetLocalPlayer() == p then
                        call WUI_ThemeText(FRAME_PlayerPickDifficultText, "|c00FFFC01Difficulty: " + "|c00FF0303Hard|r")
                    endif
                elseif k3 == 2 then
                    set b = 4
                    set s = "Brandish"
                    set s_name = "Brandish"
                    if GetLocalPlayer() == p then
                        call WUI_ThemeText(FRAME_PlayerPickDifficultText, "|c00FFFC01Difficulty: " + "|c0028E800Easy|r")
                    endif
                elseif k3 == 3 then
                    set b = 2
                    set s = "Laxus"
                    set s_name = "Laxus"
                    if GetLocalPlayer() == p then
                        call WUI_ThemeText(FRAME_PlayerPickDifficultText, "|c00FFFC01Difficulty: " + "|c0028E800Easy|r")
                    endif
                endif
                set PlayerFrameCurrent_ID[pid] = Hero_ID2[k3]
                set d = Hero_ID2_Dummy[k3]
            elseif PlayerFrameCurrentPage_ID[pid] == 4 and Hero_ID3[k3] != 0 then
                if k3 == 0 then
                    set b = 4
                    set s = "Akainu"
                    set s_name = "Sakazuki Akainu"
                    if GetLocalPlayer() == p then
                        call WUI_ThemeText(FRAME_PlayerPickDifficultText, "|c00FFFC01Difficulty: " + "|c0028E800Easy|r")
                    endif
                // HERO TRANSFER: Crocodile / OnClick details
                elseif GetHeroId(PlayerFrameCurrentPage_ID[pid], k3) == Crocodile_ID then
                    set s = "Crocodile"
                    set b = 2
                    set s_name = "Crocodile"
                    if GetLocalPlayer() == p then
                        call WUI_ThemeText(FRAME_PlayerPickDifficultText, "|c00FFFC01Difficulty: " + "|c0028E800Easy|r")
                    endif
                endif
                set PlayerFrameCurrent_ID[pid] = Hero_ID3[k3]
                set d = Hero_ID3_Dummy[k3]
            elseif (PlayerFrameCurrentPage_ID[pid] == 5 and Hero_ID4[k3] != 0) or (PlayerFrameCurrentPage_ID[pid] == 6 and Hero_ID5[k3] != 0) then
                if GetHeroId(PlayerFrameCurrentPage_ID[pid], k3) == Gojo_ID then
                    set s = "Gojo"
                    set b = 4
                    set s_name = "Satoru Gojo"
                    if GetLocalPlayer() == p then
                        call WUI_ThemeText(FRAME_PlayerPickDifficultText, "|c00FFFC01Difficulty: " + "|c00FF9428Normal|r")
                    endif
                elseif GetHeroId(PlayerFrameCurrentPage_ID[pid], k3) == Tomioka_ID then
                    set s = "Tomioka"
                    set b = 2
                    set s_name = "Giyu Tomioka"
                    if GetLocalPlayer() == p then
                        call WUI_ThemeText(FRAME_PlayerPickDifficultText, "|c00FFFC01Difficulty: " + "|c0028E800Easy|r")
                    endif
                elseif GetHeroId(PlayerFrameCurrentPage_ID[pid], k3) == AlterSaber_ID then
                    set s = "AlterSaber"
                    set b = 2
                    set s_name = "Alter Saber"
                    if GetLocalPlayer() == p then
                        call WUI_ThemeText(FRAME_PlayerPickDifficultText, "|c00FFFC01Difficulty: " + "|c0028E800Easy|r")
                    endif
                elseif GetHeroId(PlayerFrameCurrentPage_ID[pid], k3) == Kenjaku_ID then
                    set s = "Kenjaku"
                    set b = 2
                    set s_name = "Kenjaku"
                    if GetLocalPlayer() == p then
                        call WUI_ThemeText(FRAME_PlayerPickDifficultText, "|c00FFFC01Difficulty: " + "|c00FF0303Hard|r")
                    endif
                elseif GetHeroId(PlayerFrameCurrentPage_ID[pid], k3) == Inori_ID then
                    set s = "Inori"
                    set b = 2
                    set s_name = "Inori"
                    if GetLocalPlayer() == p then
                        call WUI_ThemeText(FRAME_PlayerPickDifficultText, "|c00FFFC01Difficulty: " + "|c00FF9428Normal|r")
                    endif
                elseif GetHeroId(PlayerFrameCurrentPage_ID[pid], k3) == Okarun_ID then
                    set s = "Okarun"
                    set b = 4
                    set s_name = "Okarun"
                    if GetLocalPlayer() == p then
                        call WUI_ThemeText(FRAME_PlayerPickDifficultText, "|c00FFFC01Difficulty: " + "|c00FF9428Normal|r")
                    endif
                elseif GetHeroId(PlayerFrameCurrentPage_ID[pid], k3) == Tsuna_ID then
                    set s = "Tsuna"
                    set b = 2
                    set s_name = "Tsuna"
                    if GetLocalPlayer() == p then
                        call WUI_ThemeText(FRAME_PlayerPickDifficultText, "|c00FFFC01Difficulty: " + "|c00FF9428Normal|r")
                    endif
                elseif GetHeroId(PlayerFrameCurrentPage_ID[pid], k3) == Takeshi_ID then
                    set s = "Takeshi"
                    set b = 2
                    set s_name = "Takeshi"
                    if GetLocalPlayer() == p then
                        call WUI_ThemeText(FRAME_PlayerPickDifficultText, "|c00FFFC01Difficulty: " + "|c00FF0303Hard|r")
                    endif
                elseif GetHeroId(PlayerFrameCurrentPage_ID[pid], k3) == DarkShiki_ID then
                    set s = "DarkShiki"
                    set b = 2
                    set s_name = "DarkShiki"
                    if GetLocalPlayer() == p then
                        call WUI_ThemeText(FRAME_PlayerPickDifficultText, "|c00FFFC01Difficulty: " + "|c0028E800Easy|r")
                    endif
                elseif GetHeroId(PlayerFrameCurrentPage_ID[pid], k3) == Rimuru_ID then
                    set s = "Rimuru"
                    set b = 2
                    set s_name = "Rimuru"
                    if GetLocalPlayer() == p then
                        call WUI_ThemeText(FRAME_PlayerPickDifficultText, "|c00FFFC01Difficulty: " + "|c00FF0303Hard|r")
                    endif
                elseif GetHeroId(PlayerFrameCurrentPage_ID[pid], k3) == Alucard_ID then
                    set s = "Alucard"
                    set b = 2
                    set s_name = "Alucard"
                    if GetLocalPlayer() == p then
                        call WUI_ThemeText(FRAME_PlayerPickDifficultText, "|c00FFFC01Difficulty: " + "|c00FF9428Normal|r")
                    endif
                elseif GetHeroId(PlayerFrameCurrentPage_ID[pid], k3) == Mahoraga_ID then
                    set s = "Mahoraga"
                    set b = 2
                    set s_name = "Mahoraga"
                    if GetLocalPlayer() == p then
                        call WUI_ThemeText(FRAME_PlayerPickDifficultText, "|c00FFFC01Difficulty: " + "|c0028E800Easy|r")
                    endif
                elseif GetHeroId(PlayerFrameCurrentPage_ID[pid], k3) == Toji_ID then
                    set s = "Toji"
                    set b = 2
                    set s_name = "Toji"
                    if GetLocalPlayer() == p then
                        call WUI_ThemeText(FRAME_PlayerPickDifficultText, "|c00FFFC01Difficulty: " + "|c00FF9428Normal|r")
                    endif
                elseif GetHeroId(PlayerFrameCurrentPage_ID[pid], k3) == Kirito_ID then
                    set s = "Kirito"
                    set b = 2
                    set s_name = "Kirito"
                    if GetLocalPlayer() == p then
                        call WUI_ThemeText(FRAME_PlayerPickDifficultText, "|c00FFFC01Difficulty: " + "|c00FF0303Hard|r")
                    endif
                elseif GetHeroId(PlayerFrameCurrentPage_ID[pid], k3) == Asta_ID then
                    set s = "Asta"
                    set b = 2
                    set s_name = "Asta"
                    if GetLocalPlayer() == p then
                        call WUI_ThemeText(FRAME_PlayerPickDifficultText, "|c00FFFC01Difficulty: " + "|c00FF9428Normal|r")
                    endif
                elseif GetHeroId(PlayerFrameCurrentPage_ID[pid], k3) == Ainz_ID then
                    set s = "Ainz"
                    set b = 2
                    set s_name = "Ainz"
                    if GetLocalPlayer() == p then
                        call WUI_ThemeText(FRAME_PlayerPickDifficultText, "|c00FFFC01Difficulty: " + "|c00FF9428Normal|r")
                    endif
                elseif GetHeroId(PlayerFrameCurrentPage_ID[pid], k3) == Frieren_ID then
                    set s = "Frieren"
                    set b = 2
                    set s_name = "Frieren"
                    if GetLocalPlayer() == p then
                        call WUI_ThemeText(FRAME_PlayerPickDifficultText, "|c00FFFC01Difficulty: " + "|c0028E800Easy|r")
                    endif
                
                
                // HERO TRANSFER: Milim / OnClick details
                elseif GetHeroId(PlayerFrameCurrentPage_ID[pid], k3) == Milim_ID then
                    set s = "Milim"
                    set b = 2
                    set s_name = "Milim"
                    if GetLocalPlayer() == p then
                        call WUI_ThemeText(FRAME_PlayerPickDifficultText, "|c00FFFC01Difficulty: " + "|c0028E800Easy|r")
                    endif
                // HERO TRANSFER: Altair / OnClick details
                elseif GetHeroId(PlayerFrameCurrentPage_ID[pid], k3) == Altair_ID then
                    set s = "Altair"
                    set b = 2
                    set s_name = "Altair"
                    if GetLocalPlayer() == p then
                        call WUI_ThemeText(FRAME_PlayerPickDifficultText, "|c00FFFC01Difficulty: " + "|c00FF0303Hard|r")
                    endif
                endif
                set PlayerFrameCurrent_ID[pid] = GetHeroId(PlayerFrameCurrentPage_ID[pid], k3)
                set d = GetHeroDummy(PlayerFrameCurrentPage_ID[pid], k3)
            endif
            set iconQ = "ReplaceableTextures\\CommandButtons\\BTNHero_" + s + "_Q"
            set iconW = "ReplaceableTextures\\CommandButtons\\BTNHero_" + s + "_W"
            set iconE = "ReplaceableTextures\\CommandButtons\\BTNHero_" + s + "_E"
            set iconR = "ReplaceableTextures\\CommandButtons\\BTNHero_" + s + "_R"
            set iconT = "ReplaceableTextures\\CommandButtons\\BTNHero_" + s + "_T"
            set iconF = "ReplaceableTextures\\CommandButtons\\BTNHero_Placeholder"
            set iconG = "ReplaceableTextures\\CommandButtons\\BTNHero_Placeholder"
            set frameFEnabled = false
            set frameGEnabled = false
            if b == 2 then
                set iconF = "ReplaceableTextures\\CommandButtons\\BTNHero_" + s + "_F"
                set iconG = "ReplaceableTextures\\CommandButtons\\BTNHero_" + s + "_G"
                set frameFEnabled = true
                set frameGEnabled = true
            elseif b == 3 then
                set iconG = "ReplaceableTextures\\CommandButtons\\BTNHero_" + s + "_G"
                set frameGEnabled = true
            elseif b == 4 then
                set iconF = "ReplaceableTextures\\CommandButtons\\BTNHero_" + s + "_F"
                // Checkpoint 27b: Gojo's Six Eyes moved from G to F; its icon
                // file keeps the old _G name.
                if s == "Gojo" then
                    set iconF = "ReplaceableTextures\\CommandButtons\\BTNHero_Gojo_G"
                endif
                set frameFEnabled = true
            endif
            set heroModelPath = "war3mapimported\\wos_" + s + "_port"
            // Live dummy when it exists; object-data table otherwise (a missing
            // dummy used to show zeros and made every hero look ranged).
            if d != null and GetUnitTypeId(d) != 0 then
                set heroIsMelee = IsUnitType(d, UNIT_TYPE_MELEE_ATTACKER)
                set heroPrimaryAttribute = BlzGetUnitIntegerField(d, UNIT_IF_PRIMARY_ATTRIBUTE)
                set heroStrText = "|cffff8a83STR|r  |cffffffff" + I2S(BlzGetUnitIntegerField(d, UNIT_IF_STRENGTH)) + "|r  |cff9aa0a8+" + R2SW(BlzGetUnitRealField(d, UNIT_RF_STRENGTH_PER_LEVEL), 0, 2) + " / lvl|r"
                set heroAgiText = "|cff7cd67cAGI|r  |cffffffff" + I2S(BlzGetUnitIntegerField(d, UNIT_IF_AGILITY)) + "|r  |cff9aa0a8+" + R2SW(BlzGetUnitRealField(d, UNIT_RF_AGILITY_PER_LEVEL), 0, 2) + " / lvl|r"
                set heroIntText = "|cff7caefaINT|r  |cffffffff" + I2S(BlzGetUnitIntegerField(d, UNIT_IF_INTELLIGENCE)) + "|r  |cff9aa0a8+" + R2SW(BlzGetUnitRealField(d, UNIT_RF_INTELLIGENCE_PER_LEVEL), 0, 2) + " / lvl|r"
                set heroAtkText = "|cfff4f8fcATK|r  " + WUI_AttackDamageText(d, I2S(BlzGetUnitWeaponIntegerField(d, UNIT_WEAPON_IF_ATTACK_DAMAGE_BASE, 0)))
                set heroArmorText = "|cfff4f8fcDEF|r  |cffffffff" + R2SW(BlzGetUnitArmor(d), 0, 2) + "|r"
                set heroMoveSpeedText = "|cfff4f8fcMS|r  |cffffffff" + I2S(R2I(GetUnitDefaultMoveSpeed(d))) + "|r"
                set heroAttackSpeedText = "|cfff4f8fcAS|r  |cffffffff" + R2SW(BlzGetUnitWeaponRealField(d, UNIT_WEAPON_RF_ATTACK_BASE_COOLDOWN, 0), 0, 2) + "s|r"
            else
                set statId = PlayerFrameCurrent_ID[pid]
                set heroIsMelee = WOS_PickStat(statId, 7) == 1
                set heroPrimaryAttribute = WOS_PickStat(statId, 6)
                set heroStrText = "|cffff8a83STR|r  |cffffffff" + I2S(WOS_PickStat(statId, 0)) + "|r  |cff9aa0a8+" + WOS_PickHundredths(WOS_PickStat(statId, 3)) + " / lvl|r"
                set heroAgiText = "|cff7cd67cAGI|r  |cffffffff" + I2S(WOS_PickStat(statId, 1)) + "|r  |cff9aa0a8+" + WOS_PickHundredths(WOS_PickStat(statId, 4)) + " / lvl|r"
                set heroIntText = "|cff7caefaINT|r  |cffffffff" + I2S(WOS_PickStat(statId, 2)) + "|r  |cff9aa0a8+" + WOS_PickHundredths(WOS_PickStat(statId, 5)) + " / lvl|r"
                set heroAtkText = "|cfff4f8fcATK|r  " + WUI_AttackDamageText(null, I2S(WOS_PickStat(statId, 8)))
                set heroArmorText = "|cfff4f8fcDEF|r  |cffffffff" + WOS_PickHundredths(WOS_PickStat(statId, 9)) + "|r"
                set heroMoveSpeedText = "|cfff4f8fcMS|r  |cffffffff" + I2S(WOS_PickStat(statId, 10)) + "|r"
                set heroAttackSpeedText = "|cfff4f8fcAS|r  |cffffffff" + WOS_PickHundredths(WOS_PickStat(statId, 11)) + "s|r"
            endif
            if GetLocalPlayer() == p then
                call WUI_ThemeTexture(FRAME_ICON6[0], iconQ, 0, false)
                call WUI_ThemeTexture(FRAME_ICON6[1], iconW, 0, false)
                call WUI_ThemeTexture(FRAME_ICON6[2], iconE, 0, false)
                call WUI_ThemeTexture(FRAME_ICON6[3], iconR, 0, false)
                call WUI_ThemeTexture(FRAME_ICON6[4], iconT, 0, false)
                call WUI_ThemeTexture(FRAME_ICON6[5], iconF, 0, false)
                call WUI_ThemeTexture(FRAME_ICON6[6], iconG, 0, false)
                call BlzFrameSetEnable(FRAME_ICON5[5], frameFEnabled)
                call BlzFrameSetEnable(FRAME_ICON5[6], frameGEnabled)
                if CaptainDraftMode then
                    call BlzFrameSetVisible(FRAME_PlayerPickDifficultPlate, false)
                    call BlzFrameSetVisible(FRAME_PlayerPickAnimePlate, false)
                else
                    call BlzFrameSetVisible(FRAME_PlayerPickDifficultPlate, true)
                    call BlzFrameSetVisible(FRAME_PlayerPickAnimePlate, true)
                endif
                call BlzFrameSetVisible(FRAME_HeroAttribute, true)
                call BlzFrameSetVisible(FRAME_HeroAttackType, true)
                call BlzFrameSetVisible(FRAME_HeroStr, true)
                call WOS_ShowPickStatDecor(true)
                call BlzFrameSetVisible(FRAME_HeroAgi, true)
                call BlzFrameSetVisible(FRAME_HeroInt, true)
                call BlzFrameSetVisible(FRAME_HeroAtk, true)
                call BlzFrameSetVisible(FRAME_HeroArmor, true)
                call BlzFrameSetVisible(FRAME_HeroMS, true)
                call BlzFrameSetVisible(FRAME_HeroAS, true)
                call WUI_ThemeTexture(FRAME_HeroModel, heroModelPath, 0, false)
                call WUI_SetButtonCaption(FRAME_HeroName, s_name)
                call WUI_ThemeText(FRAME_PlayerPickAnimeText, "|cffffd36b" + WOS_HeroAnime(s) + "|r")
                call BlzFrameSetSize(FRAME_PlayerPickAnimePlate, RMinBJ(0.164, RMaxBJ(0.112, I2R(StringLength(WOS_HeroAnime(s))) * 0.0036)), 0.0165)
                call BlzFrameSetScale(FRAME_PlayerPickAnimeText, RMinBJ(0.82, RMinBJ(0.164, RMaxBJ(0.112, I2R(StringLength(WOS_HeroAnime(s))) * 0.0036)) * 190.0 / I2R(IMaxBJ(1, StringLength(WOS_HeroAnime(s))))))
                call WUI_ThemeText(FRAME_HeroStr, heroStrText)
                call WUI_ThemeText(FRAME_HeroAgi, heroAgiText)
                call WUI_ThemeText(FRAME_HeroInt, heroIntText)
                call WUI_ThemeText(FRAME_HeroAtk, heroAtkText)
                call WUI_ThemeText(FRAME_HeroArmor, heroArmorText)
                call WUI_ThemeText(FRAME_HeroMS, heroMoveSpeedText)
                call WUI_ThemeText(FRAME_HeroAS, heroAttackSpeedText)
                if heroIsMelee then
                    call WUI_ThemeTexture(FRAME_HeroAttackType, "UI\\WOS\\attack-melee.blp", 0, true)
                else
                    call WUI_ThemeTexture(FRAME_HeroAttackType, "UI\\WOS\\attack-ranged.blp", 0, true)
                endif
                // Primary attribute: medallion by the name + gold underline on its row.
                call WUI_ThemeTexture(FRAME_HeroAttribute, WOS_StatIconPath(heroPrimaryAttribute), 0, true)
                call BlzFrameSetVisible(WOS_PickPrimaryMark[0], false)
                call BlzFrameSetVisible(WOS_PickPrimaryMark[1], false)
                call BlzFrameSetVisible(WOS_PickPrimaryMark[2], false)
            endif
            set WOS_PickExtraUnit = d
            set WOS_PickExtraStat = PlayerFrameCurrent_ID[pid]
            set WOS_PickExtraPlayer = p
            call WOS_PickExtraUpdate()

            // Заполняем все семь нативных подсказок один раз при выборе героя.
            // Во время последующего наведения пользовательский код не выполняется.
            set GuideTooltipRefreshPlayer = p
            set GuideTooltipRefreshSlot = 0
            loop
                exitwhen GuideTooltipRefreshSlot == 7
                call GuideRefreshAbilityTooltip()
                set GuideTooltipRefreshSlot = GuideTooltipRefreshSlot + 1
            endloop
            set GuideTooltipRefreshSlot = -1
            set GuideTooltipRefreshPlayer = null
            if GetLocalPlayer() == p then
                call WOS_PreviewSelect(PlayerFrameCurrent_ID[pid])
            endif
            // 03.12: buyer badge; in the priority second Confirm follows the previewed hero
            set prioHero = not TestMode and WOS_HasPriorityPick(pid, PlayerFrameCurrent_ID[pid])
            set prioWindow = not PickPhaseActive and not TestMode and not CaptainDraftMode and TestUnitPickMode[pid] == 0
            set prioConfirm = WOS_CanEarlyPick(pid, PlayerFrameCurrent_ID[pid])
            if GetLocalPlayer() == p then
                if WOS_PriorityBadge != null then
                    call BlzFrameSetVisible(WOS_PriorityBadge, prioHero)
                    call BlzFrameSetVisible(WOS_PriorityBadgeText, prioHero)
                endif
                if prioWindow then
                    call BlzFrameSetEnable(FRAME_Pick[2], prioConfirm)
                    if prioConfirm then
                        call WUI_ThemeTexture(FRAME_ICON_Pick[2], "UI\\WOS\\pick-confirm-wide.blp", 0, true)
                    else
                        call WUI_ThemeTexture(FRAME_ICON_Pick[2], "UI\\WOS\\pick-confirm-wide-off.blp", 0, true)
                    endif
                endif
            endif
        endif
        set k3 = k3 + 1
    endloop
    if clicked == FRAME_HeroName then
        call WOS_PlayNextHeroVoice(p, PlayerFrameCurrent_ID[pid])
    endif
    if clicked == FRAME_Pick[3] then
        if TestUnitPickMode[pid] != 0 then
            call DisplayTimedTextToPlayer(p, 0, 0, 2, "Choose the TestUnit hero manually")
        else
            call RandomPick(p)
        endif
    endif

    // В тестовом режиме кнопка Pick создаёт выбранного тестового героя, не заменяя Hero[pid].
    if clicked == FRAME_Pick[2] and TestUnitPickMode[pid] != 0 and PlayerFrameCurrent_ID[pid] != 0 and PlayerFrameCurrent_ID[pid] != 12 then
        set id = PlayerFrameCurrent_ID[pid]
        call MakeSoundLocal("Pick\\PickPick1", p)
        call TestUnit_CreateSelectedHero(p, id, TestUnitPickMode[pid])
        call TestUnit_CloseHeroPicker(p)
        set testUnitPickHandled = true
    endif

    if clicked == FRAME_Pick[2] and testUnitPickHandled == false and PlayerFrameCurrent_ID[pid] != 0 and PlayerFrameCurrent_ID[pid] != 12 then
        set id = PlayerFrameCurrent_ID[pid]
        // 03.12: before the pick phase only buyers confirm, and only their heroes
        if not PickPhaseActive and not TestMode and not CaptainDraftMode and not WOS_CanEarlyPick(pid, id) then
            call DisplayTimedTextToPlayer(p, 0, 0, 2, "|cffff6060Priority pick: this hero is not yours. Wait for the pick phase.|r")
            call WOS_FinishPickerClick()
            return
        endif
        // 03.12c: early pick during the bans - the picker's own proposal and every proposal on this hero are cancelled
        if not PickPhaseActive then
            set i = 0
            loop
                exitwhen i >= 10
                if BanProposalHero[i] != 0 and (i == pid or BanProposalHero[i] == id) then
                    set BanProposalHero[i] = 0
                    call UpdateBanProposalSlot(i)
                    if i != pid then
                        call DisplayTimedTextToPlayer(Player(i), 0, 0, 5, "|cffffd36b" + GetObjectName(id) + "|r was picked: your ban was cancelled. Choose another hero to ban.")
                        if GetLocalPlayer() == Player(i) then
                            call BlzFrameSetEnable(FRAME_Pick[4], true)
                            call BlzFrameSetEnable(FRAME_ICON_Pick[4], true)
                            call WUI_ThemeTexture(FRAME_ICON_Pick[4], "UI\\WOS\\pick-ban.blp", 0, true)
                        endif
                    endif
                endif
                set i = i + 1
            endloop
            set WOS_PriorityChoice[pid] = 0
        endif
        if not IsHeroAvailableForPick(id) then
            set PlayerFrameCurrent_ID[pid] = 0
            call ReloadHeroPage(PlayerFrameCurrentPage_ID[pid], p)
            call DisplayTimedTextToPlayer(p, 0, 0, 2, "This hero has already been picked")
            call WOS_FinishPickerClick()
            return
        endif
        set BaseX = GetRectCenterX(gg_rct_Pick)
        set BaseY = GetRectCenterY(gg_rct_Pick)
        call MakeSoundLocal("Pick\\PickPick1",p)
        set Hero[pid] = CreateUnit(p, id, BaseX, BaseY, 270)
        call Crocodile_InitializeHero(Hero[pid])
        call SetFlyInit(Hero[pid])
        //
       // call BlzFrameSetEnable(FRAME_ICON[0], false)
       // call BlzFrameSetEnable(FRAME_ICON2[0], false)
        call WUI_ThemeTexture(FRAME_PlayerPickBack[pid], BlzGetAbilityIcon(id), 0, false)
        if id == Hero_ID0[0] then
            set FRAME_PlayerPickString[pid] = "Raiden Ei"
            call MakeSoundLocal("war3mapimported\\Hero_Raiden_Intro3", p)
        elseif id == Hero_ID0[1] then
            set FRAME_PlayerPickString[pid] = "Neuvillette"
            call MakeSoundLocal("war3mapimported\\Hero_Neuvillette_Pick2", p)
        elseif id == Hero_ID0[2] then
            set FRAME_PlayerPickString[pid] = "Patriot"
            call MakeSoundLocal("war3mapimported\\Hero_Patriot_Pick2", p)
        elseif id == Hero_ID1[0] then
            set FRAME_PlayerPickString[pid] = "Kyoraku"
            call MakeSoundLocal("war3mapimported\\Hero_Kyoraku_Pick2", p)
        elseif id == Hero_ID1[1] then
            set FRAME_PlayerPickString[pid] = "BazzB"
            call MakeSoundLocal("war3mapimported\\Hero_BazzB_Pick2", p)
        elseif id == Hero_ID1[2] then
            set FRAME_PlayerPickString[pid] = "Harribel"
            call MakeSoundLocal("war3mapimported\\Hero_Harribel_Pick1", p)
        elseif id == Hero_ID1[3] then
            set FRAME_PlayerPickString[pid] = "Barragan"
            call MakeSoundLocal("war3mapimported\\Hero_Barragan_Pick1", p)
        elseif id == Hero_ID1[4] then
            set FRAME_PlayerPickString[pid] = "Starrk"
            call MakeSoundLocal("war3mapimported\\Hero_Starrk_Pick3", p)
        elseif id == Hero_ID1[5] then
            set FRAME_PlayerPickString[pid] = "Bambietta"
            call MakeSoundLocal("war3mapimported\\Hero_Bambietta_Pick3", p)
        elseif id == Hero_ID2[0] then
            set FRAME_PlayerPickString[pid] = "Natsu"
            set NatsuPicked = true
            call MakeSoundLocal("war3mapimported\\Hero_Natsu_Pick3", p)
        elseif id == Hero_ID2[1] then
            set FRAME_PlayerPickString[pid] = "Erza"
            call MakeSoundLocal("war3mapimported\\Hero_Erza_Start2", p)
        elseif id == Hero_ID2[2] then
            set FRAME_PlayerPickString[pid] = "Brandish"
            call MakeSoundLocal("war3mapimported\\Hero_Brandish_Pick3", p)
        elseif id == Hero_ID2[3] then
            set FRAME_PlayerPickString[pid] = "Laxus"
            set LaxusPicked = true
            call MakeSoundLocal("war3mapimported\\Hero_Laxus_Pick3", p)
        elseif id == Hero_ID3[0] then
            set FRAME_PlayerPickString[pid] = "Akainu"
            call MakeSoundLocal("war3mapimported\\Hero_Akainu_Pick5", p)
        elseif id == Hero_ID4[0] then
            set FRAME_PlayerPickString[pid] = "Gojo"
            call MakeSoundLocal("war3mapimported\\Hero_Gojo_E3", p)
        elseif id == Hero_ID5[0] then
            set FRAME_PlayerPickString[pid] = "Giyu"
            call MakeSoundLocal("war3mapimported\\Hero_Tomioka_Pick2", p)
        elseif id == Hero_ID5[1] then
            set FRAME_PlayerPickString[pid] = "AlterSaber"
            call MakeSoundLocal("war3mapimported\\Hero_AlterSaber_Pick5", p)
        elseif id == Hero_ID4[1] then
            set FRAME_PlayerPickString[pid] = "Kenjaku"
            call MakeSoundLocal("war3mapimported\\Hero_Kenjaku_Pick1", p)
        elseif id == Hero_ID5[2] then
            set FRAME_PlayerPickString[pid] = "Inori"
            call MakeSoundLocal("war3mapimported\\Hero_Inori_Pick4", p)
        elseif id == Hero_ID5[3] then
            set FRAME_PlayerPickString[pid] = "Okarun"
            call MakeSoundLocal("war3mapimported\\Hero_Okarun_Pick2", p)
        elseif id == Hero_ID5[4] then
            set FRAME_PlayerPickString[pid] = "Tsuna"
            call MakeSoundLocal("war3mapimported\\Hero_Tsuna_Pick5", p)
        elseif id == Hero_ID5[5] then
            set FRAME_PlayerPickString[pid] = "Takeshi"
            call MakeSoundLocal("war3mapimported\\Hero_Takeshi_Pick2", p)
        elseif id == Hero_ID5[6] then
            set FRAME_PlayerPickString[pid] = "DarkShiki"
            call MakeSoundLocal("war3mapimported\\Hero_DarkShiki_R01", p)
        elseif id == Hero_ID5[7] then
            set FRAME_PlayerPickString[pid] = "Rimuru"
            call MakeSoundLocal("war3mapimported\\Hero_Rimuru_Pick2", p)
        elseif id == Hero_ID5[8] then
            set FRAME_PlayerPickString[pid] = "Alucard"
            call MakeSoundLocal("war3mapimported\\Hero_Alucard_Pick", p)
        elseif id == Hero_ID4[2] then
            set FRAME_PlayerPickString[pid] = "Mahoraga"
            call MakeSoundLocal("war3mapimported\\Hero_Mahoraga_Pick5", p)
        elseif id == Hero_ID4[3] then
            set FRAME_PlayerPickString[pid] = "Toji"
            call MakeSoundLocal("war3mapimported\\Hero_Toji_Pick5", p)
        elseif id == Hero_ID5[9] then
            set FRAME_PlayerPickString[pid] = "Kirito"
            call MakeSoundLocal("war3mapimported\\Hero_Kirito_Pick1", p)
        elseif id == Hero_ID5[10] then
            set FRAME_PlayerPickString[pid] = "Asta"
            call MakeSoundLocal("war3mapimported\\Hero_Asta_Pick1", p)
        elseif id == Hero_ID5[11] then
            set FRAME_PlayerPickString[pid] = "Ainz"
            call MakeSoundLocal("war3mapimported\\Hero_Ainz_Pick2", p)
        elseif id == Hero_ID5[12] then
            set FRAME_PlayerPickString[pid] = "Frieren"
            call MakeSoundLocal("war3mapimported\\Hero_Frieren_Pick2", p)
        // HERO TRANSFER: Milim / OnClick confirm
        elseif id == Hero_ID5[13] then
            set FRAME_PlayerPickString[pid] = "Milim"
            call MakeSoundLocal("war3mapimported\\Hero_Milim_Pick2", p)
        // HERO TRANSFER: Crocodile / OnClick confirm
        elseif id == Hero_ID3[1] then
            set FRAME_PlayerPickString[pid] = "Crocodile"
            call MakeSoundLocal("war3mapimported\\Hero_Crocodile_Pick2", p)
        // HERO TRANSFER: Frostnova / OnClick confirm
        elseif id == Hero_ID0[3] then
            set FRAME_PlayerPickString[pid] = "Frostnova"
            call MakeSoundLocal("war3mapimported\\Hero_Frostnova_Pick1", p) // 06.12: confirm had no voice
        // HERO TRANSFER: Altair / OnClick confirm
        elseif id == Hero_ID5[14] then
            set FRAME_PlayerPickString[pid] = "Altair"
            call MakeSoundLocal("war3mapimported\\Hero_Altair_Pick2", p)
        // HERO TRANSFER: Nahida / OnClick confirm
        elseif id == Hero_ID0[4] then
            set FRAME_PlayerPickString[pid] = "Nahida"
            call MakeSoundLocal("war3mapimported\\Hero_Nahida_Pick2", p)
        // HERO TRANSFER: Ricardo / OnClick confirm
        elseif id == Hero_ID0[5] then
            set FRAME_PlayerPickString[pid] = "Ricardo"
            call MakeSoundLocal("war3mapimported\\Hero_Ricardo_Pick2", p)
        // HERO TRANSFER: Chen / OnClick confirm
        elseif id == Hero_ID0[6] then
            set FRAME_PlayerPickString[pid] = "Chen"
            call MakeSoundLocal("war3mapimported\\Hero_Chen_Pick2", p)
        endif
       // set Hero_ID0[0] = 12
       // call WUI_ThemeTexture(FRAME_ICON2[0], "ReplaceableTextures\\CommandButtons\\BTNCancel", 0, false) 
        if GetLocalPlayer() == p then
    call BlzFrameSetVisible(EmojiMuteButton, true)
call BlzFrameSetVisible(EmojiToggle, true)
    endif
        call HideBottomUI(Player(pid), false)
        set PlayerVision[pid] = CreateFogModifierRadius(Player(pid), FOG_OF_WAR_VISIBLE, BaseX, BaseY, 1800, true, false)
        call FogModifierStart(PlayerVision[pid])
        call PanCameraToTimedForPlayer(p, BaseX, BaseY, 0.25)
        call SetCameraFieldForPlayer(p, CAMERA_FIELD_TARGET_DISTANCE, 3500, 0.25)
        call SelectUnitForPlayerSingle(Hero[pid], p)
        if GetLocalPlayer() == p then
            if canShowSwap then
                call BlzFrameSetEnable(FRAME_Swap[pid], true)
                call BlzFrameSetVisible(FRAME_Swap[pid], true)
            endif
            call BlzFrameSetVisible(FRAME_MAIN, false)
            call BlzFrameSetVisible(FRAME_StatusHeroMain, true)
            call BlzFrameSetVisible(FRAME_StatusHeroMain2, true)
            call BlzFrameSetVisible(FRAME_StatusHeroMain3, true)
            call BlzFrameSetVisible(FRAME_StatusHeroMain4, true)
        endif
        call RecommenedItems(p)
        call SaveSystem_SetCurrentHero(p, Hero[pid])
        call QB_OnHero(pid, id)
        call EUTU2_3(EffectSpawn("Abilities\\Spells\\Human\\MassTeleport\\MassTeleportTarget.mdl", GetUnitX(Hero[pid]), GetUnitY(Hero[pid]), 270, 0.85, 1.45, 0), 2.5, 0, Hero[pid])
        call SetHeroLevel(Hero[pid], 2, false)
        call LearnHeroSpells(Hero[pid])
        static if LIBRARY_ChenSpells then
            call Chen_Request(Hero[pid])
        endif
        call TojiStartZeroMana(Hero[pid])
        
        call ReloadAfterPick(p)
        
        set PlayerFrameCurrent_ID[pid] = 0
        call WUI_Feed( GetPlayerColorString(p) + GetPlayerName(p) + "|r picked |cfff4f8fc" + BlzGetUnitStringField(Hero[pid], UNIT_SF_NAME) + "|r", 1 )
    endif
    set s = null
    set d = null
    set s_name = null
    set p = null
    call WOS_FinishPickerClick()
endfunction
// Создаёт постоянную нативную подсказку для одной кнопки способности.
// BlzFrameSetTooltip сам отслеживает реальный вход и выход курсора.
function GuideCreateAbilityTooltip takes integer slot returns nothing
    local framehandle tooltip = WUI_Window("AbilityNativeTooltip", FRAME_MAIN3, 0, 8000 + slot)
    local framehandle tooltipText = BlzCreateFrameByType("TEXT", "AbilityNativeTooltipText", tooltip, "", 8100 + slot)

    call BlzFrameSetAbsPoint(tooltip, FRAMEPOINT_CENTER, 0.645, 0.39)
    call BlzFrameSetSize(tooltip, 0.19, 0.19)
    call BlzFrameSetAlpha(tooltip, 235)
    call BlzFrameSetLevel(tooltip, 50)

    call BlzFrameSetAllPoints(tooltipText, tooltip)
    call BlzFrameSetTextAlignment(tooltipText, TEXT_JUSTIFY_TOP, TEXT_JUSTIFY_CENTER)
    call BlzFrameSetScale(tooltipText, 1.00)
    call WUI_ThemeText(tooltipText, "")

    call BlzFrameSetVisible(tooltip, false)
    call BlzFrameSetTooltip(FRAME_ICON5[slot], tooltip)

    set FRAME_AbilityTooltip[slot] = tooltip
    set FRAME_AbilityTooltipText[slot] = tooltipText
    set tooltipText = null
    set tooltip = null
endfunction

// Relocate the existing controls only; catalogue IDs, votes and click owners stay intact.
// Left-aligned stat line inside the preview card.
function WOS_PickStatLine takes framehandle line, real left, real y, real width returns nothing
    call BlzFrameClearAllPoints(line)
    call BlzFrameSetAbsPoint(line, FRAMEPOINT_LEFT, left, y)
    call BlzFrameSetSize(line, width, 0.013)
    call BlzFrameSetScale(line, 1.00)
    call BlzFrameSetTextAlignment(line, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_LEFT)
    call BlzFrameSetEnable(line, false)
    // Above the stat card panel (level 1), otherwise the card hides the text.
    call BlzFrameSetLevel(line, 6)
endfunction

// Square icon button (repick/swap): graphite fill, gold glyph, flush gold frame
// and a caption below. The original BUTTON and its click owner are unchanged.
function WOS_StylePickIconButton takes framehandle control, framehandle fill, framehandle oldText, string glyph, integer slot returns nothing
    local framehandle part
    call WUI_DockLeftAction(control, slot)
    call WUI_ThemeTexture(fill, WUI_FILL_NORMAL, 0, true)
    call BlzFrameSetAllPoints(fill, control)
    set part = BlzCreateFrameByType("BACKDROP", "WOSPickIconGlyph", control, "", 0)
    call BlzFrameSetPoint(part, FRAMEPOINT_TOPLEFT, control, FRAMEPOINT_TOPLEFT, 0.003, -0.003)
    call BlzFrameSetPoint(part, FRAMEPOINT_BOTTOMRIGHT, control, FRAMEPOINT_BOTTOMRIGHT, -0.003, 0.003)
    call WUI_ThemeTexture(part, glyph, 0, true)
    call BlzFrameSetEnable(part, false)
    set part = WUI_GoldFrame("WOSPickIconEdge", control, 0.0036, 0.0070)
    call WUI_ThemeTexture(oldText, WUI_EMPTY_TEXTURE, 0, true)
    call BlzFrameSetVisible(oldText, false)
    set part = null
endfunction

// Right-side stat cell: HUD icon, then smaller text; the width is in scaled
// units so a long value (RNG 600, AS 1.50s) still fits on narrow screens.
function WOS_PickStatCell takes framehandle line, framehandle icon, real left, real y returns nothing
    call WOS_PickStatLine(line, left + 0.0080, y, 0.046 / 0.68)
    call BlzFrameSetScale(line, 0.68)
    if icon != null then
        call BlzFrameClearAllPoints(icon)
        call BlzFrameSetAbsPoint(icon, FRAMEPOINT_CENTER, left + 0.0035, y)
        call BlzFrameSetSize(icon, 0.0095, 0.0095)
    endif
endfunction

function WOS_PickExtraLayout takes nothing returns nothing
    if FRAME_HeroRange == null then
        return
    endif
    call WOS_PickStatCell(FRAME_HeroAtk, WOS_PickCellIcon[0], 0.6150, 0.3155)
    call WOS_PickStatCell(FRAME_HeroArmor, WOS_PickCellIcon[2], 0.6150, 0.2995)
    call WOS_PickStatCell(FRAME_HeroMS, WOS_PickCellIcon[4], 0.6150, 0.2835)
    call WOS_PickStatCell(FRAME_HeroRange, WOS_PickCellIcon[1], 0.6665, 0.3155)
    call WOS_PickStatCell(FRAME_HeroMagRes, WOS_PickCellIcon[3], 0.6665, 0.2995)
    call WOS_PickStatCell(FRAME_HeroAS, WOS_PickCellIcon[5], 0.6665, 0.2835)
    call BlzFrameSetScale(FRAME_HeroStr, 0.77)
    call BlzFrameSetScale(FRAME_HeroAgi, 0.77)
    call BlzFrameSetScale(FRAME_HeroInt, 0.77)
endfunction

function WOS_LayoutHeroPick takes nothing returns nothing
    local integer i = 0
    local real x
    local real y
    local framehandle part
    call WUI_Place(FRAME_MAIN, 0.420, 0.331, 0.656, 0.426)
    call WUI_Place(FRAME_MAIN2, 0.375, 0.362, 0.222, 0.304)
    // Checkpoint 20 preview column (.493-.733): name, large portrait, a framed
    // two-column stat card, then all seven abilities in one row.
    call WUI_Place(FRAME_MAIN3, 0.613, 0.365, 0.240, 0.330)
    // Checkpoint 27b: normal / test pick - name plate a little lower and
    // flatter, inside the panel's top edge (.530). Captain Draft re-lays this
    // row level with its timer plates (CaptainDraft_LayoutHeroInfo).
    call WUI_Place(FRAME_HeroName, 0.613, 0.5145, 0.168, 0.020)
    call BlzFrameSetScale(FRAME_HeroName, 1.00)
    call WUI_Place(FRAME_HeroAttribute, 0.514, 0.5145, 0.022, 0.022)
    call WUI_Place(FRAME_HeroAttackType, 0.712, 0.5145, 0.022, 0.022)
    call WUI_Place(FRAME_HeroModel, 0.613, 0.4180, 0.156, 0.156)
    call BlzFrameSetScale(FRAME_HeroPortraitBorder, 1.00)
    call WUI_Pin(FRAME_HeroPortraitBorder, FRAME_HeroModel, 0.000, 0.000, 0.164, 0.164)
    call BlzFrameSetLevel(FRAME_HeroPortraitBorder, 1)
    call BlzFrameSetEnable(FRAME_HeroPortraitBorder, false)
    set part = WUI_Panel("WOSPickStatCard", FRAME_MAIN3, 0.222, 0.054)
    call WUI_Place(part, 0.613, 0.2995, 0.222, 0.054)
    call BlzFrameSetLevel(part, 0)
    call BlzFrameSetEnable(part, false)
    set part = WUI_GoldFrame("WOSPickStatCardEdge", part, 0.0036, 0.0070)
    set part = WUI_Divider("WOSPickStatCardDivider", FRAME_MAIN3, 0.6105, 0.2995, 0.044, true)
    // Left column: medallion + "STR  15  +1.65 / lvl"; the primary attribute
    // label gets a gold underline with a charcoal glow (replaces the old *).
    call WOS_PickStatLine(FRAME_HeroStr, 0.5215, 0.3155, 0.088)
    call WOS_PickStatLine(FRAME_HeroAgi, 0.5215, 0.2995, 0.088)
    call WOS_PickStatLine(FRAME_HeroInt, 0.5215, 0.2835, 0.088)
    loop
        exitwhen i >= 3
        set WOS_PickStatIcon[i] = BlzCreateFrameByType("BACKDROP", "WOSPickStatIcon", FRAME_MAIN3, "", i)
        call WUI_Place(WOS_PickStatIcon[i], 0.5135, 0.3155 - I2R(i) * 0.016, 0.0115, 0.0115)
        set WOS_PickPrimaryMark[i] = BlzCreateFrameByType("BACKDROP", "WOSPickPrimaryMark", FRAME_MAIN3, "", i)
        call WUI_Place(WOS_PickPrimaryMark[i], 0.5305, 0.3155 - I2R(i) * 0.016 - 0.0058, 0.024, 0.0056)
        call WUI_ThemeTexture(WOS_PickPrimaryMark[i], "UI\\WOS\\stat-underline.blp", 0, true)
        call BlzFrameSetLevel(WOS_PickStatIcon[i], 6)
        call BlzFrameSetLevel(WOS_PickPrimaryMark[i], 5)
        call BlzFrameSetEnable(WOS_PickStatIcon[i], false)
        call BlzFrameSetEnable(WOS_PickPrimaryMark[i], false)
        call BlzFrameSetVisible(WOS_PickStatIcon[i], false)
        call BlzFrameSetVisible(WOS_PickPrimaryMark[i], false)
        set i = i + 1
    endloop
    set i = 0
    call WUI_ThemeTexture(WOS_PickStatIcon[0], "UI\\WOS\\stat-str.blp", 0, true)
    call WUI_ThemeTexture(WOS_PickStatIcon[1], "UI\\WOS\\stat-agi.blp", 0, true)
    call WUI_ThemeTexture(WOS_PickStatIcon[2], "UI\\WOS\\stat-int.blp", 0, true)
    // Right side: three rows, two values per row
    // (ATK | RANGE, PHYS RES | MAG RES, MS | AS); RANGE/MAG RES in WOS_PickExtraLayout.
    call WOS_PickStatLine(FRAME_HeroAtk, 0.6150, 0.3155, 0.058)
    call WOS_PickStatLine(FRAME_HeroArmor, 0.6150, 0.2995, 0.058)
    call WOS_PickStatLine(FRAME_HeroMS, 0.6150, 0.2835, 0.058)
    call WOS_PickStatLine(FRAME_HeroAS, 0.6690, 0.2835, 0.058)
    call BlzFrameSetScale(FRAME_HeroStr, 0.82)
    call BlzFrameSetScale(FRAME_HeroAgi, 0.82)
    call BlzFrameSetScale(FRAME_HeroInt, 0.82)
    call BlzFrameSetScale(FRAME_HeroAtk, 0.80)
    call BlzFrameSetScale(FRAME_HeroArmor, 0.80)
    call BlzFrameSetScale(FRAME_HeroMS, 0.80)
    call BlzFrameSetScale(FRAME_HeroAS, 0.80)
    // Difficulty is a plaque set into the bottom edge of the hero portrait.
    set FRAME_PlayerPickDifficultPlate = BlzCreateFrameByType("BACKDROP", "WOSPickDifficultyPlate", FRAME_MAIN3, "", 0)
    set FRAME_PlayerPickAnimePlate = BlzCreateFrameByType("BACKDROP", "WOSPickAnimePlate", FRAME_MAIN3, "", 0)
    call WUI_Place(FRAME_PlayerPickAnimePlate, 0.613, 0.495, 0.112, 0.0165)
    call WUI_ThemeTexture(FRAME_PlayerPickAnimePlate, "UI\\WOS\\panel-soft.blp", 0, true)
    call BlzFrameSetLevel(FRAME_PlayerPickAnimePlate, 7)
    call BlzFrameSetEnable(FRAME_PlayerPickAnimePlate, false)
    call WUI_GoldFrame("WOSPickAnimeEdge", FRAME_PlayerPickAnimePlate, 0.0030, 0.0060)
    set FRAME_PlayerPickAnimeText = BlzCreateFrameByType("TEXT", "WOSPickAnimeText", FRAME_PlayerPickAnimePlate, "", 0)
    call BlzFrameSetAllPoints(FRAME_PlayerPickAnimeText, FRAME_PlayerPickAnimePlate)
    call BlzFrameSetTextAlignment(FRAME_PlayerPickAnimeText, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
    call BlzFrameSetEnable(FRAME_PlayerPickAnimeText, false)
    call BlzFrameSetLevel(FRAME_PlayerPickAnimeText, 8)
    call WUI_Place(FRAME_PlayerPickDifficultPlate, 0.613, 0.3435, 0.112, 0.0165)
    call WUI_ThemeTexture(FRAME_PlayerPickDifficultPlate, "UI\\WOS\\panel-soft.blp", 0, true)
    call BlzFrameSetLevel(FRAME_PlayerPickDifficultPlate, 7)
    call BlzFrameSetEnable(FRAME_PlayerPickDifficultPlate, false)
    set part = WUI_GoldFrame("WOSPickDifficultyEdge", FRAME_PlayerPickDifficultPlate, 0.0030, 0.0060)
    call BlzFrameSetParent(FRAME_PlayerPickDifficultText, FRAME_PlayerPickDifficultPlate)
    call BlzFrameClearAllPoints(FRAME_PlayerPickDifficultText)
    call BlzFrameSetPoint(FRAME_PlayerPickDifficultText, FRAMEPOINT_CENTER, FRAME_PlayerPickDifficultPlate, FRAMEPOINT_CENTER, 0.00, 0.00)
    call BlzFrameSetSize(FRAME_PlayerPickDifficultText, 0.112, 0.0165)
    call BlzFrameSetScale(FRAME_PlayerPickDifficultText, 0.82)
    call BlzFrameSetTextAlignment(FRAME_PlayerPickDifficultText, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
    call BlzFrameSetEnable(FRAME_PlayerPickDifficultText, false)
    call BlzFrameSetLevel(FRAME_PlayerPickDifficultText, 8)
    call BlzFrameSetVisible(FRAME_PlayerPickDifficultText, true)
    call BlzFrameSetVisible(FRAME_PlayerPickDifficultPlate, false)
    call BlzFrameSetVisible(FRAME_PlayerPickAnimePlate, false)
    // Checkpoint 22: the round timer has its own framed plate in the top-left
    // corner, above the franchise logos (it used to float in the title row).
    set WOS_PickTimerPlate = BlzCreateFrameByType("BACKDROP", "WOSPickTimerPlate", FRAME_MAIN, "", 0)
    call WUI_ThemeTexture(WOS_PickTimerPlate, "UI\\WOS\\panel-soft.blp", 0, true)
    call BlzFrameSetEnable(WOS_PickTimerPlate, false)
    call BlzFrameSetLevel(WOS_PickTimerPlate, 6)
    set part = WUI_GoldFrame("WOSPickTimerEdge", WOS_PickTimerPlate, 0.0030, 0.0070)
    call BlzFrameSetParent(FRAME_TimerToStart, WOS_PickTimerPlate)
    call BlzFrameSetLevel(FRAME_TimerToStart, 7)
    call WOS_PickTimerPlace(WOS_PickTimerPlate, FRAME_TimerToStart, WOS_PICK_TIMER_X, WOS_PICK_TIMER_Y, WOS_PICK_TIMER_W)
    loop
        exitwhen i >= 30
        call WUI_Place(FRAME_ICON[i], 0.293 + I2R(ModuloInteger(i, 5)) * 0.041, 0.477 - I2R(i / 5) * 0.041, 0.036, 0.036)
        // Gold bevel frame over the hero icon (the stock BTN bevel is hidden).
        set part = WUI_IconFrame(FRAME_ICON[i], WUI_ICON_FRAME)
        set i = i + 1
    endloop
    call WOS_PickGridLayout(not CaptainDraftMode)
    set i = 0
    loop
        exitwhen i >= 6
        // New gold franchise plates are 4:1.
        call WUI_Place(Frame_PageHeroList[i], 0.181, 0.476 - I2R(i) * 0.049, 0.156, 0.039)
        set i = i + 1
    endloop
    call WUI_ThemeTexture(Frame_PageHeroListImage[0], "UI\\WOS\\pick-logo-gacha.blp", 0, true)
    call WUI_ThemeTexture(Frame_PageHeroListImage[1], "UI\\WOS\\pick-logo-bleach.blp", 0, true)
    call WUI_ThemeTexture(Frame_PageHeroListImage[2], "UI\\WOS\\pick-logo-fairytail.blp", 0, true)
    call WUI_ThemeTexture(Frame_PageHeroListImage[3], "UI\\WOS\\pick-logo-onepiece.blp", 0, true)
    call WUI_ThemeTexture(Frame_PageHeroListImage[4], "UI\\WOS\\pick-logo-jujutsu.blp", 0, true)
    call WUI_ThemeTexture(Frame_PageHeroListImage[5], "UI\\WOS\\pick-logo-other.blp", 0, true)
    // Checkpoint 24: there is never a second hero page, so the page arrows
    // stay hidden; confirm / random / ban spread over the grid's width.
    call BlzFrameSetVisible(FRAME_Pick[0], false)
    call BlzFrameSetVisible(FRAME_Pick[1], false)
    call WUI_Place(FRAME_Pick[0], -0.50, -0.50, 0.031, 0.031)
    call WUI_Place(FRAME_Pick[1], -0.50, -0.50, 0.031, 0.031)
    set i = 2
    loop
        exitwhen i >= 5
        if i < 4 then
            // Two-cell centers, +2% width; all three controls share .034 height.
            call WUI_Place(FRAME_Pick[i], 0.293 + 0.0205 + I2R(i - 2) * 0.082, 0.236, 0.0785, 0.034)
        else
            call WUI_Place(FRAME_Pick[i], 0.293 + I2R(i - 2) * 0.082, 0.236, 0.034, 0.034)
        endif
        set i = i + 1
    endloop
    set i = 0
    loop
        exitwhen i >= 7
        // QWERT F G in ONE row under the stat card (same order as the HUD).
        set x = 0.520 + I2R(i) * 0.031
        set y = 0.2515
        call WUI_Place(FRAME_ICON5[i], x, y, 0.027, 0.027)
        set part = WUI_GoldFrame("WOSPickAbilityEdge", FRAME_ICON5[i], 0.0030, 0.0000)
        call BlzFrameClearAllPoints(FRAME_AbiText[i])
        call BlzFrameSetPoint(FRAME_AbiText[i], FRAMEPOINT_TOP, FRAME_ICON5[i], FRAMEPOINT_BOTTOM, 0.00, -0.002)
        call BlzFrameSetScale(FRAME_AbiText[i], 0.67)
        // Description overlays the portrait + stat card (.214 x .232) with an
        // inner margin, so long texts have room and never spill outside.
        call WUI_Place(FRAME_AbilityTooltip[i], 0.613, 0.3925, 0.226, 0.232)
        call WUI_ThemeTexture(FRAME_AbilityTooltip[i], WUI_PANEL_TEXTURE, 0, true)
        call BlzFrameSetAlpha(FRAME_AbilityTooltip[i], 250)
        set part = WUI_GoldFrame("WOSPickTooltipEdge", FRAME_AbilityTooltip[i], 0.0040, 0.0080)
        call BlzFrameClearAllPoints(FRAME_AbilityTooltipText[i])
        call BlzFrameSetPoint(FRAME_AbilityTooltipText[i], FRAMEPOINT_TOPLEFT, FRAME_AbilityTooltip[i], FRAMEPOINT_TOPLEFT, 0.009, -0.009)
        call BlzFrameSetPoint(FRAME_AbilityTooltipText[i], FRAMEPOINT_BOTTOMRIGHT, FRAME_AbilityTooltip[i], FRAMEPOINT_BOTTOMRIGHT, -0.009, 0.009)
        call BlzFrameSetScale(FRAME_AbilityTooltipText[i], 0.80)
        set i = i + 1
    endloop
    set i = 0
    loop
        exitwhen i >= 10
        // Checkpoint 22: teams hug the window edges; the ban row sits between.
        // Checkpoint 24: rows sit inside the window's inner frame, a bit
        // closer to the centre, with a clear gap to the ban plate.
        set x = 0.124 + I2R(i) * 0.040
        if i >= 5 then
            set x = 0.556 + I2R(i - 5) * 0.040
        endif
        call WUI_Place(FRAME_PlayerPick[i], x, 0.155, 0.030, 0.030)
        set part = WUI_IconFrame(FRAME_PlayerPick[i], WUI_ICON_FRAME)
        call BlzFrameSetLevel(part, 2)
        call BlzFrameClearAllPoints(FRAME_PlayerPickText[i])
        call BlzFrameSetAbsPoint(FRAME_PlayerPickText[i], FRAMEPOINT_TOP, x, 0.1385)
        call BlzFrameSetSize(FRAME_PlayerPickText[i], 0.039 / 0.60, 0.024 / 0.60)
        call BlzFrameSetTextAlignment(FRAME_PlayerPickText[i], TEXT_JUSTIFY_TOP, TEXT_JUSTIFY_CENTER)
        call BlzFrameSetScale(FRAME_PlayerPickText[i], 0.60)
        // Docked to the left end of the team strip; when unavailable, the
        // heroicon library shows disabled plates in the same spots.
        call WOS_StylePickIconButton(FRAME_Repick[i], FRAME_RepickHover[i], FRAME_RepickText[i], "UI\\WOS\\glyph-repick.blp", 4)
        call WOS_StylePickIconButton(FRAME_Swap[i], FRAME_SwapHover[i], FRAME_SwapText[i], "UI\\WOS\\glyph-swap.blp", 3)
        call WUI_TooltipBelow(FRAME_Repick[i], "|cfff4f8fcREPICK|r|nReturn to the hero selection (costs " + I2S(R2I(AddRandom / 2)) + " gold).")
        call WUI_TooltipBelow(FRAME_Swap[i], "|cfff4f8fcSWAP|r|nChoose an ally; they accept or decline.")
        set i = i + 1
    endloop
    call WOS_CreatePickBans(FRAME_MAIN)
    call WOS_PickBanLayout(MaxHeroBans, true)
    set part = null
endfunction

// 03.12c: each client sends the heroes its own player has 50+ games on (History, all time).
// Called synchronously on every client; only the local data is read. Lists only add, so a resend is harmless.
function WOS_VeteranSend takes nothing returns nothing
    local integer page = 1
    local integer slot
    local integer id
    local string packet = ""
    local player p = GetLocalPlayer()
    if TestMode or GetPlayerId(p) >= 10 then
        set p = null
        return
    endif
    loop
        exitwhen page > 6
        set slot = 0
        loop
            exitwhen slot >= 30
            set id = GetHeroId(page, slot)
            if id == 12 then
                set id = GetBanLockedHeroType(page, slot)
            endif
            if id != 0 and id != 12 and SaveSystem_GetHeroGames(p, id) >= WCS_PRIORITY_GAMES then
                if StringLength(packet) > 230 then
                    call BlzSendSyncData("WOS2VET", packet)
                    set packet = ""
                endif
                set packet = packet + I2S(id) + ","
            endif
            set slot = slot + 1
        endloop
        set page = page + 1
    endloop
    if packet != "" then
        call BlzSendSyncData("WOS2VET", packet)
    endif
    set p = null
endfunction

function WOS_VeteranOnSync takes nothing returns nothing
    local integer pid = GetPlayerId(GetTriggerPlayer())
    local string data = BlzGetTriggerSyncData()
    local integer i = 0
    local integer start = 0
    local integer id
    if pid < 0 or pid >= 10 then
        return
    endif
    loop
        exitwhen i >= StringLength(data)
        if SubString(data, i, i + 1) == "," then
            set id = S2I(SubString(data, start, i))
            if id != 0 and id != 12 then
                call SaveBoolean(WOS_VetTable, pid, id, true)
            endif
            set start = i + 1
        endif
        set i = i + 1
    endloop
    call ReloadHeroPage(PlayerFrameCurrentPage_ID[pid], Player(pid))
endfunction

// 03.12: created synchronously with the picker grid (all clients); shown locally.
function WOS_CreatePriorityUi takes nothing returns nothing
    local integer i = 0
    loop
        exitwhen i >= 30
        // Same shine/transform as the Player Pick captain slot, scaled to the .036 grid icon.
        set WOS_ProtectGlow[i] = BlzCreateFrameByType("SPRITE", "WOSProtectGlow", FRAME_MAIN2, "WarCraftIIILogo", i)
        call BlzFrameSetPoint(WOS_ProtectGlow[i], FRAMEPOINT_LEFT, FRAME_ICON[i], FRAMEPOINT_LEFT, 0.0000, 0.48)
        call BlzFrameSetSize(WOS_ProtectGlow[i], 1.00, 1.00)
        call BlzFrameSetScale(WOS_ProtectGlow[i], 0.72 * 0.036 / 0.027)
        call BlzFrameSetModel(WOS_ProtectGlow[i], "Pick\\wos_IconShine1.mdx", 0)
        call BlzFrameSetLevel(WOS_ProtectGlow[i], 8)
        call BlzFrameSetEnable(WOS_ProtectGlow[i], false)
        call BlzFrameSetVisible(WOS_ProtectGlow[i], false)
        set WOS_PriorityMark[i] = BlzCreateFrameByType("BACKDROP", "WOSPriorityMark", FRAME_ICON[i], "", i)
        call BlzFrameSetPoint(WOS_PriorityMark[i], FRAMEPOINT_TOPRIGHT, FRAME_ICON[i], FRAMEPOINT_TOPRIGHT, 0.002, 0.002)
        call BlzFrameSetSize(WOS_PriorityMark[i], 0.013, 0.013)
        call WUI_ThemeTexture(WOS_PriorityMark[i], "UI\\WOS\\checked.blp", 0, true)
        call BlzFrameSetLevel(WOS_PriorityMark[i], 9)
        call BlzFrameSetEnable(WOS_PriorityMark[i], false)
        call BlzFrameSetVisible(WOS_PriorityMark[i], false)
        set i = i + 1
    endloop
    // Protect button (03.12c): in the hero panel layer (FRAME_MAIN3) under Q, clickable; VIPs and buyers only.
    set WOS_ProtectButton = BlzCreateFrameByType("BUTTON", "MyIconButton", FRAME_MAIN3, "WOSIconButtonTemplate", 0)
    set WOS_ProtectButtonIcon = BlzCreateFrameByType("BACKDROP", "MyIconButtonIcon", WOS_ProtectButton, "", 0)
    call BlzFrameSetAllPoints(WOS_ProtectButtonIcon, WOS_ProtectButton)
    call WUI_ThemeTexture(WOS_ProtectButtonIcon, "UI\\WOS\\glyph-crown.blp", 0, true)
    call BlzFrameSetEnable(WOS_ProtectButtonIcon, false)
    call WUI_Place(WOS_ProtectButton, 0.520, 0.2135, 0.020, 0.020)
    call BlzFrameSetLevel(WOS_ProtectButton, 20)
    call BlzTriggerRegisterFrameEvent(FrameClick, WOS_ProtectButton, FRAMEEVENT_CONTROL_CLICK)
    call WUI_Tooltip(WOS_ProtectButton, "|cffffd36bPROTECT HERO|r|nThe selected hero cannot be banned (gold shine). Buyers: one of your own heroes.|nCancels bans already proposed on it. Click again to remove.")
    call BlzFrameSetVisible(WOS_ProtectButton, false)
    // 03.12c: VIP priority hero button under W (same panel layer as the crown, so it stays clickable).
    set WOS_PrioChoiceButton = BlzCreateFrameByType("BUTTON", "MyIconButton", FRAME_MAIN3, "WOSIconButtonTemplate", 0)
    set WOS_PrioChoiceIcon = BlzCreateFrameByType("BACKDROP", "MyIconButtonIcon", WOS_PrioChoiceButton, "", 0)
    call BlzFrameSetAllPoints(WOS_PrioChoiceIcon, WOS_PrioChoiceButton)
    call WUI_ThemeTexture(WOS_PrioChoiceIcon, "ReplaceableTextures\\CommandButtons\\BTNHero_Placeholder", 0, false)
    call BlzFrameSetEnable(WOS_PrioChoiceIcon, false)
    call WUI_Place(WOS_PrioChoiceButton, 0.551, 0.2135, 0.020, 0.020)
    call BlzFrameSetLevel(WOS_PrioChoiceButton, 20)
    call BlzTriggerRegisterFrameEvent(FrameClick, WOS_PrioChoiceButton, FRAMEEVENT_CONTROL_CLICK)
    call WUI_Tooltip(WOS_PrioChoiceButton, "|cffffd36bPRIORITY HERO|r|nMark the selected hero as your priority pick.|nIn the priority second it is selected for you - press CONFIRM. Click again to clear.")
    call BlzFrameSetVisible(WOS_PrioChoiceButton, false)
    // Buyer badge under the Q..G ability row.
    set WOS_PriorityBadge = BlzCreateFrameByType("BACKDROP", "WOSPriorityBadge", FRAME_MAIN3, "", 0)
    call WUI_Place(WOS_PriorityBadge, 0.5725, 0.2135, 0.014, 0.014)
    call BlzFrameSetLevel(WOS_PriorityBadge, 20)
    call WUI_ThemeTexture(WOS_PriorityBadge, "UI\\WOS\\checked.blp", 0, true)
    call BlzFrameSetEnable(WOS_PriorityBadge, false)
    call BlzFrameSetVisible(WOS_PriorityBadge, false)
    set WOS_PriorityBadgeText = BlzCreateFrameByType("TEXT", "WOSPriorityBadgeText", FRAME_MAIN3, "", 0)
    call BlzFrameSetPoint(WOS_PriorityBadgeText, FRAMEPOINT_LEFT, WOS_PriorityBadge, FRAMEPOINT_RIGHT, 0.003, 0.0)
    call BlzFrameSetSize(WOS_PriorityBadgeText, 0.150, 0.014)
    call BlzFrameSetTextAlignment(WOS_PriorityBadgeText, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_LEFT)
    call WUI_ThemeText(WOS_PriorityBadgeText, "|cffffd36bPriority pick|r |cffc8c8c8(purchased)|r")
    call BlzFrameSetLevel(WOS_PriorityBadgeText, 20)
    call BlzFrameSetEnable(WOS_PriorityBadgeText, false)
    call BlzFrameSetVisible(WOS_PriorityBadgeText, false)
endfunction

// Created synchronously with the picker; the cutoff only shows this existing text.
function WOS_CreateBanLockNotice takes nothing returns nothing
    set FRAME_BanLockNotice = BlzCreateFrameByType("TEXT", "WOSBanLockNotice", WUI_GetRoot(), "", 0)
    call BlzFrameSetPoint(FRAME_BanLockNotice, FRAMEPOINT_TOPLEFT, WUI_GetRoot(), FRAMEPOINT_TOPLEFT, 0.012, -0.035)
    call BlzFrameSetSize(FRAME_BanLockNotice, 0.380, 0.034)
    call BlzFrameSetTextAlignment(FRAME_BanLockNotice, TEXT_JUSTIFY_TOP, TEXT_JUSTIFY_LEFT)
    call BlzFrameSetScale(FRAME_BanLockNotice, 0.90)
    call BlzFrameSetLevel(FRAME_BanLockNotice, 12500)
    call BlzFrameSetEnable(FRAME_BanLockNotice, false)
    call BlzFrameSetVisible(FRAME_BanLockNotice, false)
endfunction

function WOS_CreatePickShell takes nothing returns nothing
    local integer i = 0
    local integer i2 = 0
    local integer k = 0
    local real x = 0.025
    local real y = -0.05
    local framehandle border
    set FrameClick = CreateTrigger()
    call WOS_CreateBanLockNotice()

    call WOS_PickStatsInit()
    // === Р В РІР‚СљР В Р’В»Р В Р’В°Р В Р вЂ Р В Р вЂ¦Р РЋРІР‚в„–Р В РІвЂћвЂ“ Р В РЎвЂќР В РЎвЂўР В Р вЂ¦Р РЋРІР‚С™Р В Р’ВµР В РІвЂћвЂ“Р В Р вЂ¦Р В Р’ВµР РЋР вЂљ ===
    set FRAME_MAIN = WUI_GlassWindow("WOSWindow", WUI_GetRoot(), 0, 0)
    call WUI_RegisterModal(FRAME_MAIN)
    call WUI_Place(FRAME_MAIN, 0.420, 0.331, 0.656, 0.426)
    set FRAME_MAIN2 = WUI_GlassWindow("WOSWindow", FRAME_MAIN, 1, 0)
    call WUI_Place(FRAME_MAIN2, 0.380, 0.362, 0.222, 0.304)
    set FRAME_MAIN3 = WUI_GlassWindow("WOSWindow", FRAME_MAIN, 1, 0)
    set border = WUI_OrnateWindow("WOSPickMainMetal", FRAME_MAIN, 0.029)
    set border = WUI_OrnateWindow("WOSPickCatalogueMetal", FRAME_MAIN2, 0.021)
    set border = WUI_OrnateWindow("WOSPickPreviewMetal", FRAME_MAIN3, 0.021)
    call WUI_Place(FRAME_MAIN3, 0.608, 0.362, 0.230, 0.304)
    set FRAME_HeroName = WUI_TextButton("WOSPickHeroName", FRAME_MAIN3, "Hero Name", 0.159, 0.024)
    call BlzFrameSetAbsPoint(FRAME_HeroName, FRAMEPOINT_CENTER, 0.645, 0.51)
    call BlzFrameSetSize(FRAME_HeroName, 0.15, 0.03)
    call WUI_SetButtonCaption(FRAME_HeroName, "Hero Name")
                call WOS_PreviewClear()
    call BlzTriggerRegisterFrameEvent(FrameClick, FRAME_HeroName, FRAMEEVENT_CONTROL_CLICK)
    set FRAME_PlayerPickDifficultText = BlzCreateFrameByType("TEXT", "MyHeroNameButton", FRAME_MAIN3, "ScriptDialogButton", 0)
    call BlzFrameSetAbsPoint(FRAME_PlayerPickDifficultText, FRAMEPOINT_CENTER, 0.395, 0.0675)
    call BlzFrameSetSize(FRAME_PlayerPickDifficultText, 0.095, 0.055)
    call WUI_ThemeText(FRAME_PlayerPickDifficultText, "")
    call BlzFrameSetScale(FRAME_PlayerPickDifficultText, 2.4)
    call BlzFrameSetVisible(FRAME_PlayerPickDifficultPlate, false)
    call BlzFrameSetVisible(FRAME_PlayerPickAnimePlate, false)
    call BlzFrameSetLevel(FRAME_PlayerPickDifficultText, 4)
    set FRAME_HeroModel = BlzCreateFrameByType("BACKDROP", "Port", FRAME_MAIN3, "", 0)
    call BlzFrameSetAbsPoint(FRAME_HeroModel, FRAMEPOINT_CENTER, 0.645, 0.39)
    call BlzFrameSetSize(FRAME_HeroModel, 0.19, 0.19)
    call WUI_ThemeTexture(FRAME_HeroModel, "Textures\\black32.blp", 0, false)
    // Модель также остается прозрачной для событий мыши.
    call BlzFrameSetEnable(FRAME_HeroModel, false)
    call BlzFrameSetLevel(FRAME_HeroModel, 2) // Р В РЎвЂ”Р В РЎвЂўР В Р вЂ Р В Р’ВµР РЋР вЂљР РЋРІР‚В¦ Р В РЎвЂќР В РЎвЂўР В Р вЂ¦Р РЋРІР‚С™Р В Р’ВµР В РІвЂћвЂ“Р В Р вЂ¦Р В Р’ВµР РЋР вЂљР В Р’В°
    set border = WUI_Window("WOSPickPortraitSurface", FRAME_MAIN3, 1, 0)
    set FRAME_HeroPortraitBorder = border
    set border = WUI_OrnateBorder("WOSPickPortraitMetal", FRAME_HeroPortraitBorder, 0.012)
    set FRAME_HeroAttribute = BlzCreateFrameByType("BACKDROP", "attribute", FRAME_MAIN3, "", 0)
    call BlzFrameSetAbsPoint(FRAME_HeroAttribute, FRAMEPOINT_CENTER, 0.54, 0.5075)
    call BlzFrameSetSize(FRAME_HeroAttribute, 0.0375, 0.0375)
    call WUI_ThemeTexture(FRAME_HeroAttribute, "Textures\\black32.blp", 0, true)
    call BlzFrameSetVisible(FRAME_HeroAttribute, false)
    call BlzFrameSetLevel(FRAME_HeroAttribute, 2) // Р В РЎвЂ”Р В РЎвЂўР В Р вЂ Р В Р’ВµР РЋР вЂљР РЋРІР‚В¦ Р В РЎвЂќР В РЎвЂўР В Р вЂ¦Р РЋРІР‚С™Р В Р’ВµР В РІвЂћвЂ“Р В Р вЂ¦Р В Р’ВµР РЋР вЂљР В Р’В°
    set FRAME_HeroAttackType = BlzCreateFrameByType("BACKDROP", "atk", FRAME_MAIN3, "", 0)
    call BlzFrameSetAbsPoint(FRAME_HeroAttackType, FRAMEPOINT_CENTER, 0.755, 0.51)
    call BlzFrameSetSize(FRAME_HeroAttackType, 0.0315, 0.0315)
    call WUI_ThemeTexture(FRAME_HeroAttackType, "Textures\\black32.blp", 0, true)
    call BlzFrameSetVisible(FRAME_HeroAttackType, false)
    call BlzFrameSetLevel(FRAME_HeroAttackType, 2) // Р В РЎвЂ”Р В РЎвЂўР В Р вЂ Р В Р’ВµР РЋР вЂљР РЋРІР‚В¦ Р В РЎвЂќР В РЎвЂўР В Р вЂ¦Р РЋРІР‚С™Р В Р’ВµР В РІвЂћвЂ“Р В Р вЂ¦Р В Р’ВµР РЋР вЂљР В Р’В°
    set FRAME_HeroStr = BlzCreateFrameByType("TEXT", "MyHeroStatButton", FRAME_MAIN3, "ScriptDialogButton", 0)
    call BlzFrameSetAbsPoint(FRAME_HeroStr, FRAMEPOINT_CENTER, 0.5955, 0.245)
    call BlzFrameSetSize(FRAME_HeroStr, 0.1, 0.05)
    call BlzFrameSetVisible(FRAME_HeroStr, false)
    call WOS_ShowPickStatDecor(false)
    call BlzFrameSetScale(FRAME_HeroStr, 1.4)
    set FRAME_HeroAgi = BlzCreateFrameByType("TEXT", "MyHeroStatButton", FRAME_MAIN3, "ScriptDialogButton", 0)
    call BlzFrameSetAbsPoint(FRAME_HeroAgi, FRAMEPOINT_CENTER, 0.5955, 0.225)
    call BlzFrameSetSize(FRAME_HeroAgi, 0.1, 0.05)
    call BlzFrameSetVisible(FRAME_HeroAgi, false)
    call BlzFrameSetScale(FRAME_HeroAgi, 1.4)
    set FRAME_HeroInt = BlzCreateFrameByType("TEXT", "MyHeroStatButton", FRAME_MAIN3, "ScriptDialogButton", 0)
    call BlzFrameSetAbsPoint(FRAME_HeroInt, FRAMEPOINT_CENTER, 0.5955, 0.205)
    call BlzFrameSetSize(FRAME_HeroInt, 0.1, 0.05)
    call BlzFrameSetVisible(FRAME_HeroInt, false)
    call BlzFrameSetScale(FRAME_HeroInt, 1.4)
    set FRAME_HeroAtk = BlzCreateFrameByType("TEXT", "MyHeroStatButton", FRAME_MAIN3, "ScriptDialogButton", 0)
    call BlzFrameSetAbsPoint(FRAME_HeroAtk, FRAMEPOINT_CENTER, 0.665, 0.256)
    call BlzFrameSetSize(FRAME_HeroAtk, 0.1, 0.05)
    call BlzFrameSetVisible(FRAME_HeroAtk, false)
    call BlzFrameSetScale(FRAME_HeroAtk, 1.1)
    set FRAME_HeroArmor = BlzCreateFrameByType("TEXT", "MyHeroStatButton", FRAME_MAIN3, "ScriptDialogButton", 0)
    call BlzFrameSetAbsPoint(FRAME_HeroArmor, FRAMEPOINT_CENTER, 0.665, 0.241)
    call BlzFrameSetSize(FRAME_HeroArmor, 0.1, 0.05)
    call BlzFrameSetVisible(FRAME_HeroArmor, false)
    call BlzFrameSetScale(FRAME_HeroArmor, 1.1)
    set FRAME_HeroMS = BlzCreateFrameByType("TEXT", "MyHeroStatButton", FRAME_MAIN3, "ScriptDialogButton", 0)
    call BlzFrameSetAbsPoint(FRAME_HeroMS, FRAMEPOINT_CENTER, 0.665, 0.226)
    call BlzFrameSetSize(FRAME_HeroMS, 0.1, 0.05)
    call BlzFrameSetVisible(FRAME_HeroMS, false)
    call BlzFrameSetScale(FRAME_HeroMS, 1.1)
    set FRAME_HeroAS = BlzCreateFrameByType("TEXT", "MyHeroStatButton", FRAME_MAIN3, "ScriptDialogButton", 0)
    call BlzFrameSetAbsPoint(FRAME_HeroAS, FRAMEPOINT_CENTER, 0.665, 0.211)
    call BlzFrameSetSize(FRAME_HeroAS, 0.1, 0.05)
    call BlzFrameSetVisible(FRAME_HeroAS, false)
    call BlzFrameSetScale(FRAME_HeroAS, 1.1)

endfunction

function WOS_CreatePickCatalogue takes nothing returns nothing
    local integer i = 0
    local integer i2 = 0
    local integer k = 0
    local real x = 0.025
    local real y = -0.05
    local framehandle border
    set i = 0
    loop
        exitwhen i == bj_MAX_PLAYERS
        set PlayerFrameCurrentPage_ID[i] = 0 // Р РЋРЎвЂњР РЋР С“Р РЋРІР‚С™Р В Р’В°Р В Р вЂ¦Р В Р’В°Р В Р вЂ Р В Р’В»Р В РЎвЂР В Р вЂ Р В Р’В°Р В Р’ВµР В РЎВ Р В Р вЂ Р РЋР С“Р В Р’ВµР РЋРІР‚В¦ Р В РЎвЂР В РЎвЂ“Р РЋР вЂљР В РЎвЂўР В РЎвЂќР В РЎвЂўР В Р вЂ  Р В Р вЂ¦Р В Р’В° 0 Р РЋР вЂљР В Р’В°Р В Р’В·Р В РўвЂР В Р’ВµР В Р’В» Р В РЎвЂ“Р В Р’ВµР РЋР вЂљР В РЎвЂўР В Р вЂ 
        set i = i + 1
    endloop

    set i = 0
    set k = 0
    loop
        exitwhen k == 5
        set FRAME_Pick[k] = BlzCreateFrameByType("BUTTON", "MyIconButton", FRAME_MAIN2, "WOSIconButtonTemplate", 0)
        set FRAME_ICON_Pick[k] = BlzCreateFrameByType("BACKDROP", "MyIconButtonIcon", FRAME_Pick[k], "", 0)
        call BlzFrameSetAllPoints(FRAME_ICON_Pick[k], FRAME_Pick[k])
        call BlzFrameSetPoint(FRAME_Pick[k], FRAMEPOINT_LEFT, FRAME_MAIN2, FRAMEPOINT_TOPLEFT, x + 0.05 * k, -0.3525 )// - 0.03 * i)
        call BlzFrameSetSize(FRAME_Pick[k], 0.05, 0.05)
        if k == 0 then
            call WUI_ThemeTexture(FRAME_ICON_Pick[k], "Pick\\PickButton_Page_Left", 0, true)
            call BlzFrameSetSize(FRAME_Pick[k], 0.037, 0.037)
        elseif k == 1 then
            call WUI_ThemeTexture(FRAME_ICON_Pick[k], "Pick\\PickButton_Page_Right", 0, true)
            call BlzFrameSetSize(FRAME_Pick[k], 0.037, 0.037)
        elseif k == 2 then
            call WUI_ThemeTexture(FRAME_ICON_Pick[k], "UI\\WOS\\pick-confirm-wide-off.blp", 0, true)
        elseif k == 3 then
            call WUI_ThemeTexture(FRAME_ICON_Pick[k], "UI\\WOS\\pick-random-wide-off.blp", 0, true)
            // Keep Random attached to the pick panel itself. This avoids the
            // accumulated TOPLEFT offset moving it on 16:10 resolutions.
            call BlzFrameClearAllPoints(FRAME_Pick[k])
            call BlzFrameSetPoint(FRAME_Pick[k], FRAMEPOINT_BOTTOM, FRAME_MAIN2, FRAMEPOINT_BOTTOM, 0.05, 0.0225)
        elseif k == 4 then
            call WUI_ThemeTexture(FRAME_ICON_Pick[k], "UI\\WOS\\pick-ban.blp", 0, true)
            call BlzFrameSetSize(FRAME_Pick[k], 0.05, 0.05)
        endif
        // disable ALL pick buttons initially, enable after pre-pick
        if k == 1 or k == 0 then
            call BlzFrameSetEnable(FRAME_Pick[k], false)
            call BlzFrameSetEnable(FRAME_ICON_Pick[k], false)
        endif
        if k == 2 then // manual pick - disabled until pre - pick ends
            call BlzFrameSetEnable(FRAME_Pick[k], false)
        endif
        if k == 3 then // random - disabled until 1 sec before pre - pick ends
            call BlzFrameSetEnable(FRAME_Pick[k], false)
        endif
        if k == 4 then
            call BlzFrameSetEnable(FRAME_Pick[k], true)
        endif
        call BlzTriggerRegisterFrameEvent(FrameClick, FRAME_Pick[k], FRAMEEVENT_CONTROL_CLICK)
        set k = k + 1
    endloop
    set k = 0
    set i = 0
    loop
        exitwhen i == 30
        // Р В РЎв„ўР В Р’В»Р В РЎвЂР В РЎвЂќР В Р’В°Р В Р’В±Р В Р’ВµР В Р’В»Р РЋР Р‰Р В Р вЂ¦Р РЋРІР‚в„–Р В РІвЂћвЂ“ Р РЋРІР‚С›Р РЋР вЂљР В Р’ВµР В РІвЂћвЂ“Р В РЎВ (Р В РЎвЂќР В Р вЂ¦Р В РЎвЂўР В РЎвЂ”Р В РЎвЂќР В Р’В°)
        set FRAME_ICON[i] = BlzCreateFrameByType("BUTTON", "MyIconButton", FRAME_MAIN2, "WOSIconButtonTemplate", 0)
        set FRAME_ICON2[i] = BlzCreateFrameByType("BACKDROP", "MyIconButtonIcon", FRAME_ICON[i], "", 0)
        call WUI_ThemeTexture(FRAME_ICON[i], "ReplaceableTextures\\CommandButtons\\BTNSelectHeroOn", 0, false)
        call BlzFrameSetAllPoints(FRAME_ICON2[i], FRAME_ICON[i])
        call BlzFrameSetPoint(FRAME_ICON[i], FRAMEPOINT_LEFT, FRAME_MAIN2, FRAMEPOINT_TOPLEFT, x + 0.05 * k, y )// - 0.03 * i)
    //call BlzFrameSetAbsPoint(FRAME_ICON[i], FRAMEPOINT_CENTER, -0.11, 0.21)
        call BlzFrameSetSize(FRAME_ICON[i], 0.05, 0.05)
        if true then//Hero_ID0[i] != 0 then
            call WUI_ThemeTexture(FRAME_ICON2[i], BlzGetAbilityIcon(Hero_ID0[i]), 0, false)
            call BlzTriggerRegisterFrameEvent(FrameClick, FRAME_ICON[i], FRAMEEVENT_CONTROL_CLICK)
            call WUI_ThemeTexture(FRAME_ICON2[i], "ReplaceableTextures\\CommandButtons\\BTNHero_Placeholder", 0, false)
            call BlzFrameSetEnable(FRAME_ICON2[i], false)
            call BlzFrameSetEnable(FRAME_ICON[i], false)
        endif
        // Р В РЎв„ўР В Р’В»Р В РЎвЂР В РЎвЂќ
        set k = k + 1
        set i = i + 1
        if i == 5 or i == 10 or i == 15 or i == 20 or i == 25 or i == 30 then
            set k = 0
            set y = y - 0.05
        endif
    endloop
    call WOS_CreatePriorityUi()
// OFF-0312d VET50:     set WOS_VetSync = CreateTrigger()
// OFF-0312d VET50:     set k = 0
// OFF-0312d VET50:     loop
// OFF-0312d VET50:         exitwhen k >= 10
// OFF-0312d VET50:         call BlzTriggerRegisterPlayerSyncEvent(WOS_VetSync, Player(k), "WOS2VET", false)
// OFF-0312d VET50:         set k = k + 1
// OFF-0312d VET50:     endloop
// OFF-0312d VET50:     call TriggerAddAction(WOS_VetSync, function WOS_VeteranOnSync)

endfunction

function WOS_CreatePickCategories takes nothing returns nothing
    local integer i = 0
    local integer i2 = 0
    local integer k = 0
    local real x = 0.025
    local real y = -0.05
    local framehandle border
    set i2 = 0
    set y = -0.06
    set x = 0.03
    set i = 0
    loop
        exitwhen i == 6
        // Р В РЎв„ўР В Р’В»Р В РЎвЂР В РЎвЂќР В Р’В°Р В Р’В±Р В Р’ВµР В Р’В»Р РЋР Р‰Р В Р вЂ¦Р РЋРІР‚в„–Р В РІвЂћвЂ“ Р РЋРІР‚С›Р РЋР вЂљР В Р’ВµР В РІвЂћвЂ“Р В РЎВ (Р В РЎвЂќР В Р вЂ¦Р В РЎвЂўР В РЎвЂ”Р В РЎвЂќР В Р’В°)
        set Frame_PageHeroList[i] = BlzCreateFrameByType("BUTTON", "MyIconButton", FRAME_MAIN2, "WOSIconButtonTemplate", 0)
        set Frame_PageHeroListImage[i] = BlzCreateFrameByType("BACKDROP", "MyIconButtonIcon", Frame_PageHeroList[i], "", 0)
        call WUI_ThemeTexture(Frame_PageHeroList[i], "ReplaceableTextures\\CommandButtons\\BTNSelectHeroOn", 0, false)
        call BlzFrameSetAllPoints(Frame_PageHeroListImage[i], Frame_PageHeroList[i])
        call BlzFrameSetPoint(Frame_PageHeroList[i], FRAMEPOINT_LEFT, FRAME_MAIN, FRAMEPOINT_TOPLEFT, x, y )
        call BlzFrameSetSize(Frame_PageHeroList[i], 0.185, 0.05)
        if i == 0 then
            call WUI_ThemeTexture(Frame_PageHeroListImage[i], "Pick\\Pick_Gacha.blp", 0, true)
        elseif i == 1 then
            call WUI_ThemeTexture(Frame_PageHeroListImage[i], "Pick\\Pick_Bleach.blp", 0, true)
        elseif i == 2 then
            call WUI_ThemeTexture(Frame_PageHeroListImage[i], "Pick\\Pick_FairyTail.blp", 0, true)
        elseif i == 3 then
            call WUI_ThemeTexture(Frame_PageHeroListImage[i], "Pick\\Pick_OnePiece.blp", 0, true)
        elseif i == 4 then
            call WUI_ThemeTexture(Frame_PageHeroListImage[i], "Pick\\Pick_JujutsuKaisen.blp", 0, true)
        elseif i == 5 then
            call WUI_ThemeTexture(Frame_PageHeroListImage[i], "Pick\\Pick_Other.blp", 0, true)
        else
            call WUI_ThemeTexture(Frame_PageHeroListImage[i], "ReplaceableTextures\\CommandButtons\\BTNSelectHeroOn", 0, true)
        endif
       // call BlzFrameSetLevel(Frame_PageHeroListImage[i],10)
    // Р В РЎв„ўР В Р’В»Р В РЎвЂР В РЎвЂќ
        call BlzTriggerRegisterFrameEvent(FrameClick, Frame_PageHeroList[i], FRAMEEVENT_CONTROL_CLICK)
        set i = i + 1
        set y = y - 0.065
    endloop
    set i = 0
    loop
        exitwhen i == 10
        set FRAME_Repick[i] = BlzCreateFrameByType("BUTTON", "MyIconButton", WUI_GetTopActionOwner(), "WOSIconButtonTemplate", 0)
        call BlzFrameSetSize(FRAME_Repick[i], 0.05, 0.05)
        call BlzTriggerRegisterFrameEvent(FrameClick, FRAME_Repick[i], FRAMEEVENT_CONTROL_CLICK)
        set FRAME_RepickHover[i] = BlzCreateFrameByType("BACKDROP", "MyIconButtonIcon", FRAME_Repick[i], "", 0)
        call WUI_ThemeTexture(FRAME_RepickHover[i], "Pick\\RepickButton", 0, true)
        call BlzFrameSetAllPoints(FRAME_RepickHover[i], FRAME_Repick[i])
        call WUI_Place(FRAME_Repick[i], 0.018, 0.552, 0.027, 0.027)
        set FRAME_RepickText[i] = BlzCreateFrameByType("BACKDROP", "MyIconButtonIcon", FRAME_Repick[i], "", 0)
        call WUI_ThemeTexture(FRAME_RepickText[i], "Pick\\RepickButtonText", 0, true)
        call BlzFrameSetSize(FRAME_RepickText[i], 0.06, 0.02)
        call BlzFrameSetPoint(FRAME_RepickText[i], FRAMEPOINT_LEFT, FRAME_Repick[i], FRAMEPOINT_TOPLEFT, 0., -0.0575 )
        call BlzFrameSetEnable(FRAME_Repick[i], false)
        call BlzFrameSetVisible(FRAME_Repick[i], false)
        set FRAME_Swap[i] = BlzCreateFrameByType("BUTTON", "MyIconButton", WUI_GetTopActionOwner(), "WOSIconButtonTemplate", 0)
        call BlzFrameSetSize(FRAME_Swap[i], 0.04, 0.04)
        call BlzTriggerRegisterFrameEvent(FrameClick, FRAME_Swap[i], FRAMEEVENT_CONTROL_CLICK)
        set FRAME_SwapHover[i] = BlzCreateFrameByType("BACKDROP", "MyIconButtonIcon", FRAME_Swap[i], "", 0)
        call WUI_ThemeTexture(FRAME_SwapHover[i], "Pick\\SwapButton", 0, true)
        call BlzFrameSetAllPoints(FRAME_SwapHover[i], FRAME_Swap[i])
        call WUI_Place(FRAME_Swap[i], 0.052, 0.552, 0.027, 0.027)
        set FRAME_SwapText[i] = BlzCreateFrameByType("BACKDROP", "MyIconButtonIcon", FRAME_Swap[i], "", 0)
        call WUI_ThemeTexture(FRAME_SwapText[i], "Pick\\SwapButtonText", 0, true)
        call BlzFrameSetSize(FRAME_SwapText[i], 0.055, 0.0175)
        call BlzFrameSetPoint(FRAME_SwapText[i], FRAMEPOINT_LEFT, FRAME_Swap[i], FRAMEPOINT_TOPLEFT, -0.005, -0.0525 )
        call BlzFrameSetEnable(FRAME_Swap[i], false)
        call BlzFrameSetVisible(FRAME_Swap[i], false)
        set i = i + 1
    endloop

endfunction

function WOS_CreatePickAbilities takes nothing returns nothing
    local integer i = 0
    local integer i2 = 0
    local integer k = 0
    local real x = 0.025
    local real y = -0.05
    local framehandle border
    set y = 0.05
    set x = 0.03
    set i = 0
    loop
        exitwhen i == 7
        // Р В РЎв„ўР В Р’В»Р В РЎвЂР В РЎвЂќР В Р’В°Р В Р’В±Р В Р’ВµР В Р’В»Р РЋР Р‰Р В Р вЂ¦Р РЋРІР‚в„–Р В РІвЂћвЂ“ Р РЋРІР‚С›Р РЋР вЂљР В Р’ВµР В РІвЂћвЂ“Р В РЎВ (Р В РЎвЂќР В Р вЂ¦Р В РЎвЂўР В РЎвЂ”Р В РЎвЂќР В Р’В°)
        set FRAME_ICON5[i] = BlzCreateFrameByType("BUTTON", "MyIconButton", FRAME_MAIN3, "WOSIconButtonTemplate", 0)
        call WUI_RegisterPassiveFocus(FRAME_ICON5[i])
        set FRAME_ICON6[i] = BlzCreateFrameByType("BACKDROP", "MyIconButtonIcon", FRAME_ICON5[i], "", 0)
        call WUI_ThemeTexture(FRAME_ICON5[i], "ReplaceableTextures\\CommandButtons\\BTNSelectHeroOn", 0, false)
        call BlzFrameSetAllPoints(FRAME_ICON6[i], FRAME_ICON5[i])
        call BlzFrameSetLevel(FRAME_ICON5[i], 5)
        call BlzFrameSetPoint(FRAME_ICON5[i], FRAMEPOINT_LEFT, FRAME_MAIN3, FRAMEPOINT_BOTTOMLEFT, x, y )// - 0.03 * i)
    //call BlzFrameSetAbsPoint(FRAME_ICON[i], FRAMEPOINT_CENTER, -0.11, 0.21)
        call BlzFrameSetSize(FRAME_ICON5[i], 0.035, 0.035)
        call WUI_ThemeTexture(FRAME_ICON6[i], "ReplaceableTextures\\CommandButtons\\BTNSelectHeroOn", 0, false)
        call GuideCreateAbilityTooltip(i)
        set FRAME_AbiText[i] = BlzCreateFrameByType("TEXT", "MyIconTextAbi", FRAME_ICON5[i], "", 0)
        if i < 5 then
            call BlzFrameSetPoint(FRAME_AbiText[i], FRAMEPOINT_BOTTOM, FRAME_ICON5[i], FRAMEPOINT_BOTTOMLEFT, (x + 0.017 + 0.03) - ( 0.059 + 0.05 * I2R(i) ), (y - 0.055) - 0.0065 )// - 0.03 * i)
        else
            call BlzFrameSetPoint(FRAME_AbiText[i], FRAMEPOINT_BOTTOM, FRAME_ICON5[i], FRAMEPOINT_BOTTOMLEFT, (x + 0.017 + 0.03) - ( -0.04 + 0.05 * I2R(i) ), (y - 0.055) - 0.0575 )// - 0.03 * i)
        endif
        call BlzFrameSetTextAlignment(FRAME_AbiText[i], TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
        call BlzFrameSetSize(FRAME_AbiText[i], 0.040, 0.015)
        if i == 0 then
            call WUI_ThemeText(FRAME_AbiText[i], "Q")
        elseif i == 1 then
            call WUI_ThemeText(FRAME_AbiText[i], "W")
        elseif i == 2 then
            call WUI_ThemeText(FRAME_AbiText[i], "E")
        elseif i == 3 then
            call WUI_ThemeText(FRAME_AbiText[i], "R")
        elseif i == 4 then
            call WUI_ThemeText(FRAME_AbiText[i], "T")
        elseif i == 5 then
            call WUI_ThemeText(FRAME_AbiText[i], "F")
        elseif i == 6 then
            call WUI_ThemeText(FRAME_AbiText[i], "G")
        endif
        // Q/W/E/R/T/F/G используются только для нативного hover-tooltip.
        // CONTROL_CLICK намеренно не регистрируется: нажатие не вызывает OnClick.
        set i = i + 1
        if i == 5 then
            set y = 0.1
            set x = 0.13
        endif
        set x = x + 0.05
    endloop

endfunction

function WOS_CreatePickPlayers takes nothing returns nothing
    local integer i = 0
    local integer i2 = 0
    local integer k = 0
    local real x = 0.025
    local real y = -0.05
    local framehandle border
    set y = 0.06
    set x = 0.04
    set i = 0
    loop
        exitwhen i == 10
        // Р В РЎв„ўР В Р’В»Р В РЎвЂР В РЎвЂќР В Р’В°Р В Р’В±Р В Р’ВµР В Р’В»Р РЋР Р‰Р В Р вЂ¦Р РЋРІР‚в„–Р В РІвЂћвЂ“ Р РЋРІР‚С›Р РЋР вЂљР В Р’ВµР В РІвЂћвЂ“Р В РЎВ (Р В РЎвЂќР В Р вЂ¦Р В РЎвЂўР В РЎвЂ”Р В РЎвЂќР В Р’В°)        
        set FRAME_PlayerPick[i] = BlzCreateFrameByType("BUTTON", "MyPickTeamButton", FRAME_MAIN, "", 0)
        call BlzFrameSetSize(FRAME_PlayerPick[i], 0.035, 0.035)
        call WUI_ThemeTexture(FRAME_PlayerPick[i], "ReplaceableTextures\\CommandButtons\\BTNSelectHeroOn", 0, false)
        set FRAME_PlayerPickBack[i] = BlzCreateFrameByType("BACKDROP", "MyPickTeamButton", FRAME_PlayerPick[i], "", 0)
        call BlzFrameSetSize(FRAME_PlayerPickBack[i], 0.035, 0.035)
        call BlzFrameSetAllPoints(FRAME_PlayerPickBack[i], FRAME_PlayerPick[i])
        call BlzFrameSetLevel(FRAME_PlayerPick[i], 3)
        call BlzFrameSetLevel(FRAME_PlayerPickBack[i], 1)
        if i >= 5 then
            call BlzFrameSetPoint(FRAME_PlayerPick[i], FRAMEPOINT_LEFT, FRAME_MAIN, FRAMEPOINT_BOTTOMLEFT, x + 0.275, y )// - 0.03 * i)
        else
            call BlzFrameSetPoint(FRAME_PlayerPick[i], FRAMEPOINT_LEFT, FRAME_MAIN, FRAMEPOINT_BOTTOMLEFT, x, y )// - 0.03 * i)
        endif
        call WUI_ThemeTexture(FRAME_PlayerPickBack[i], "ReplaceableTextures\\CommandButtons\\BTNHero_Placeholder", 0, false)
        set FRAME_PlayerPickText[i] = BlzCreateFrameByType("TEXT", "MyIconTextAbi", FRAME_PlayerPick[i], "", 0)
        if SplitNameCheck(GetPlayerName(Player(i))) then
            call BlzFrameSetPoint(FRAME_PlayerPickText[i], FRAMEPOINT_BOTTOM, FRAME_PlayerPick[i], FRAMEPOINT_BOTTOMLEFT, (x + 0.017 + 0.03) - ( 0.069 + 0.05 * I2R(i) ), (y - 0.0575) - 0.025 )// - 0.03 * i)
        else
            call BlzFrameSetPoint(FRAME_PlayerPickText[i], FRAMEPOINT_BOTTOM, FRAME_PlayerPick[i], FRAMEPOINT_BOTTOMLEFT, (x + 0.017 + 0.03) - ( 0.069 + 0.05 * I2R(i) ), (y - 0.0575) - 0.0165 )// - 0.03 * i)
        endif
        call BlzFrameSetTextAlignment(FRAME_PlayerPickText[i], TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
        call BlzFrameSetSize(FRAME_PlayerPickText[i], 0.0, 0.0)
        call WUI_ThemeText(FRAME_PlayerPickText[i], SplitName(GetPlayerName(Player(i))))
        if CaptainDraftMode then
            call WUI_ThemeText(FRAME_PlayerPickText[i], "")
            call BlzFrameSetVisible(FRAME_PlayerPickText[i], false)
            call BlzFrameSetEnable(FRAME_PlayerPick[i], false)
            call BlzTriggerRegisterFrameEvent(FrameClick, FRAME_PlayerPick[i], FRAMEEVENT_CONTROL_CLICK)
        endif
        set i = i + 1
        set x = x + 0.05
    endloop
    
    set FRAME_BanSpinSprite = BlzCreateFrameByType("SPRITE", "justAName", FRAME_MAIN, "WarCraftIIILogo", 0)
    call BlzFrameSetSize(FRAME_BanSpinSprite, 1., 1.)
    call BlzFrameSetScale(FRAME_BanSpinSprite, 0.87) // random-ban spin over the slot: 13% smaller than 1.0
    call BlzFrameSetModel(FRAME_BanSpinSprite, "Pick\\wos_IconShine2.mdx", 0)
    call BlzFrameSetVisible(FRAME_BanSpinSprite, false)

    set i = 0
    loop
        exitwhen i == 10
        set FRAME_BanHighlight[i] = BlzCreateFrameByType("SPRITE", "justAName", FRAME_MAIN, "WarCraftIIILogo", 0)
        call BlzFrameSetPoint(FRAME_BanHighlight[i], FRAMEPOINT_CENTER, FRAME_PlayerPick[i], FRAMEPOINT_CENTER, 0, 0)
        call BlzFrameSetSize(FRAME_BanHighlight[i], 0.01, 0.01)
        call BlzFrameSetLevel(FRAME_BanHighlight[i],10)
        call BlzFrameSetScale(FRAME_BanHighlight[i], 0.00078) // random-ban glow: was 0.001, too wide around the slot
        call BlzFrameSetModel(FRAME_BanHighlight[i], "war3mapImported\\wos_az_ui_baoji.mdl", 0)
        call BlzFrameSetVisible(FRAME_BanHighlight[i], true)
        set i = i + 1
    endloop
    set FRAME_TimerToStart = BlzCreateFrameByType("TEXT", "TextT", FRAME_MAIN2, "", 0)
    call BlzFrameSetPoint(FRAME_TimerToStart, FRAMEPOINT_BOTTOM, FRAME_MAIN2, FRAMEPOINT_BOTTOMLEFT, -0.055, 0.26 )// - 0.03 * i)
    if TestMode == true then
        call WUI_ThemeText(FRAME_TimerToStart, "|cfff4f8fcChoose a hero|r")
    else
        call WUI_ThemeText(FRAME_TimerToStart, "|c00FF0303Time to ban: "+I2S(PrePickTime)+"|r")
    endif
    call BlzFrameSetSize(FRAME_TimerToStart, 0.1, 0.005)
    call BlzFrameSetScale(FRAME_TimerToStart, 1.5)
    call BlzFrameSetEnable(FRAME_TimerToStart,false)
    call TriggerAddAction(FrameClick, function OnClick)


endfunction

// Fresh synchronous JASS threads prevent a large frame build from exhausting
// the caller's operation budget before handlers and final layout are installed.
globals
    // The pick window is built during startup (hidden), before mode selection, so
    // choosing a mode only applies the mode-dependent bits and shows it.
    boolean WOS_PickPrebuildQueued = false
    boolean WOS_PickPrebuilt = false
    boolean WOS_PickShowPending = false
endglobals

// Mode-dependent parts of the pick window (the owners ran before the mode existed).
function WOS_PickApplyMode takes nothing returns nothing
    local integer i = 0
    // Catalogue controls were built with the normal ban defaults before mode selection.
    if TestMode and not CaptainDraftMode then
        set TimeMove = PrePickTime
        set PickPhaseActive = true
        set WOS_PriorityWindow = false
        set CanPickRandom = 1
        call BlzFrameSetEnable(FRAME_Pick[4], false)
        call BlzFrameSetEnable(FRAME_ICON_Pick[4], false)
        call BlzFrameSetEnable(FRAME_Pick[2], true)
        call BlzFrameSetEnable(FRAME_Pick[3], true)
        call WUI_ThemeTexture(FRAME_ICON_Pick[2], "UI\\WOS\\pick-confirm-wide.blp", 0, true)
        call WUI_ThemeTexture(FRAME_ICON_Pick[3], "UI\\WOS\\pick-random-wide.blp", 0, true)
        call WUI_ThemeTexture(FRAME_ICON_Pick[4], "UI\\WOS\\pick-ban-off.blp", 0, true)
    endif
    call WOS_PickGridLayout(not CaptainDraftMode)
    if CaptainDraftMode then
        loop
            exitwhen i == 10
            call WUI_ThemeText(FRAME_PlayerPickText[i], "")
            call BlzFrameSetVisible(FRAME_PlayerPickText[i], false)
            call BlzFrameSetEnable(FRAME_PlayerPick[i], false)
            call BlzTriggerRegisterFrameEvent(FrameClick, FRAME_PlayerPick[i], FRAMEEVENT_CONTROL_CLICK)
            set i = i + 1
        endloop
    endif
    if TestMode == true then
        call WUI_ThemeText(FRAME_TimerToStart, "|cfff4f8fcChoose a hero|r")
    else
        call WUI_ThemeText(FRAME_TimerToStart, "|c00FF0303Time to ban: "+I2S(PrePickTime)+"|r")
    endif
endfunction

function WOS_PickShowPrebuilt takes nothing returns nothing
    local integer i = 0
    call WOS_PickApplyMode()
    call BlzFrameSetVisible(FRAME_MAIN, true)
    if TestMode and not CaptainDraftMode then
        loop
            exitwhen i >= 10
            if IsActivePlayerSlot(i) then
                if PlayerFrameCurrentPage_ID[i] == 0 then
                    set PlayerFrameCurrentPage_ID[i] = 1
                endif
                call ReloadHeroPage(PlayerFrameCurrentPage_ID[i], Player(i))
            endif
            set i = i + 1
        endloop
    endif
endfunction

function WOS_PickPrebuildDone takes nothing returns nothing
    set WOS_PickPrebuilt = true
    if WOS_PickShowPending then
        call WOS_PickShowPrebuilt()
    else
        call BlzFrameSetVisible(FRAME_MAIN, false)
    endif
endfunction

function CreateUI takes nothing returns nothing
    if WOS_PickPrebuilt then
        call WOS_PickShowPrebuilt()
        return
    elseif WOS_PickPrebuildQueued then
        set WOS_PickShowPending = true
        return
    endif
    call WUI_OnReady(function WOS_CreatePickShell)
    call WUI_OnReady(function WOS_CreatePickCatalogue)
    call WUI_OnReady(function WOS_CreatePickCategories)
    call WUI_OnReady(function WOS_CreatePickAbilities)
    call WUI_OnReady(function WOS_CreatePickPlayers)
    call WUI_OnReady(function WOS_LayoutHeroPick)
    call WUI_OnReady(function WOS_PreviewInit)
    call WUI_OnReady(function WOS_PickExtraCreate)
    call WUI_OnReady(function WOS_PickExtraLayout)
    call WUI_OnReady(function CaptainDraft_CreateUI)
endfunction

// Map init (Starts): queue the pick window and the status bar with the other UI owners.
function WOS_PickBuildHiddenShell takes nothing returns nothing
    call WOS_CreatePickShell()
    call BlzFrameSetVisible(FRAME_MAIN, false)
endfunction

function WOS_PickPrebuild takes nothing returns nothing
    if WOS_PickPrebuildQueued or WOS_PickPrebuilt then
        return
    endif
    set WOS_PickPrebuildQueued = true
    call WUI_QueueStartup(function WOS_PickBuildHiddenShell)
    call WUI_QueueStartup(function WOS_CreatePickCatalogue)
    call WUI_QueueStartup(function WOS_CreatePickCategories)
    call WUI_QueueStartup(function WOS_CreatePickAbilities)
    call WUI_QueueStartup(function WOS_CreatePickPlayers)
    call WUI_QueueStartup(function WOS_LayoutHeroPick)
    call WUI_QueueStartup(function WOS_PreviewInit)
    call WUI_QueueStartup(function WOS_PickExtraCreate)
    call WUI_QueueStartup(function WOS_PickExtraLayout)
    call WUI_QueueStartup(function CaptainDraft_CreateUI)
    call WUI_QueueStartup(function WOS_PickPrebuildDone)
    // Status bar / music button do not depend on the mode (guarded, built once).
    call WUI_QueueStartup(function CreateStatusHeroUI)
endfunction
// Captain Mode: функция SetVoteStackTexture перенесена в CaptainMode_Module.j
// Captain Mode: функция ResetCapVotes перенесена в CaptainMode_Module.j
// Captain Mode: функция PrepareNormalPick перенесена в CaptainMode_Module.j
// Captain Mode: функция DetermineCaptain2 перенесена в CaptainMode_Module.j
// Captain Mode: функция CapPickTime2 перенесена в CaptainMode_Module.j
// Captain Mode: функция DetermineCaptain перенесена в CaptainMode_Module.j
// Captain Mode: функция CapPickTime перенесена в CaptainMode_Module.j
// Captain Mode: функция CapOnClick перенесена в CaptainMode_Module.j
// Captain Mode: функция CreateCaptainUI перенесена в CaptainMode_Module.j
function InitTrig_UI takes nothing returns nothing
    if CaptainDraftMode == true then
        call CreateUI()
    elseif CaptainMode == true then
        call CreateCaptainUI()
    else
        call CreateUI()
    endif
    // The fifth ConsoleUI child is the stock dead-zone overlay. It otherwise
    // steals mouse focus from ally-side buttons while the draft is open.
    call WUI_HideNativeDeadZone()
endfunction
// Captain Mode: функция IsInTeam1 перенесена в CaptainMode_Module.j

// Считает игроков по тем же командам и состояниям, которые использует сама
// карта. Это не зависит от того, успел ли внутренний реестр сейва обновиться.
function CountBotMatchTeamPlayers takes integer whichTeam returns integer
    local integer pid = 0
    local integer result = 0

    loop
        exitwhen pid >= 10
        if GetPlayerSlotState(Player(pid)) == PLAYER_SLOT_STATE_PLAYING and GetPlayerController(Player(pid)) == MAP_CONTROL_USER then
            if Hero[pid] != null and Leave[pid] == 0 then
                if whichTeam == 1 and IsInTeam1(pid) then
                    set result = result + 1
                elseif whichTeam == 2 and not IsInTeam1(pid) then
                    set result = result + 1
                endif
            endif
        endif
        set pid = pid + 1
    endloop

    return result
endfunction

// После контрольной отметки результат больше не зависит от выходов игроков
// во время последнего раунда.
function CanSaveBotMatchStats takes nothing returns boolean
    return BotStatsNineWinCheckDone and BotStatsNineWinEligible
endfunction

// Как только любая команда набрала девять побед по раундам, запоминает число
// оставшихся игроков. В нормальном матче это начало потенциально последнего
// раунда. Повторно значение не пересчитывается.
globals
    // Career: an enemy was still in the game when a team reached 9 round wins.
    boolean array WOS_CareerEnemyAtNine
endglobals

function WOS_IsActiveMatchPlayer takes integer pid returns boolean
    return GetPlayerSlotState(Player(pid)) == PLAYER_SLOT_STATE_PLAYING and GetPlayerController(Player(pid)) == MAP_CONTROL_USER and Hero[pid] != null and Leave[pid] == 0
endfunction

function WOS_SnapshotCareerEnemiesAtNine takes nothing returns nothing
    local integer pid = 0
    local integer other
    loop
        exitwhen pid >= 10
        set WOS_CareerEnemyAtNine[pid] = false
        set other = 0
        loop
            exitwhen other >= 10
            if other != pid and IsInTeam1(other) != IsInTeam1(pid) and WOS_IsActiveMatchPlayer(other) then
                set WOS_CareerEnemyAtNine[pid] = true
            endif
            set other = other + 1
        endloop
        set pid = pid + 1
    endloop
endfunction

function CheckBotStatsEligibilityAtNineWins takes nothing returns nothing
    if BotStatsNineWinCheckDone then
        return
    endif
    if Team1Round >= 9 or Team2Round >= 9 then
        set BotStatsNineWinCheckDone = true
        call WOS_SnapshotCareerEnemiesAtNine()
        set BotStatsPlayersAtNineWins = CountBotMatchTeamPlayers(1) + CountBotMatchTeamPlayers(2)
        set BotStatsNineWinEligible = BotStatsPlayersAtNineWins >= 8
    endif
endfunction

// Повторно передаёт актуальных героев системе сохранений перед финальным
// снимком. Вызов идемпотентный и не добавляет матч или победу сам по себе.
function RefreshBotMatchParticipants takes nothing returns nothing
    local integer pid = 0

    call SaveSystem_RegisterLobbyParticipants()
    loop
        exitwhen pid >= 10
        if Hero[pid] != null then
            call SaveSystem_SetCurrentHero(Player(pid), Hero[pid])
        endif
        set pid = pid + 1
    endloop
endfunction

// A match counts for the career / rank only with more than 4 participants and at
// least one enemy still in the game (not left) at the end.
function WOS_CareerMatchCounts takes integer pid returns boolean
    local integer otherPid = 0
    local integer count = 0
    local integer team = SaveSystem_GetMatchTeam(pid)
    local boolean enemyActive = false
    loop
        exitwhen otherPid >= 10
        if SaveSystem_IsMatchParticipant(otherPid) then
            set count = count + 1
            if otherPid != pid and team > 0 and SaveSystem_GetMatchTeam(otherPid) != team and GetPlayerSlotState(Player(otherPid)) == PLAYER_SLOT_STATE_PLAYING then
                set enemyActive = true
            endif
        endif
        set otherPid = otherPid + 1
    endloop
    // Enemies who were in the game at 9 round wins and left before the end still count.
    return count > 4 and (enemyActive or WOS_CareerEnemyAtNine[pid])
endfunction

// Фиксирует результат и всех доигравших героев лобби для личных matchup/team
// строк. Вызывается синхронно; локальный файл внутри AAINIT пишет только владелец.
function SaveCareerMatchResult takes integer pid, boolean isWin returns nothing
    local integer otherPid = 0
    local integer team = 0
    local boolean isTeammate
    local unit savedHero
    local unit otherHero
    local boolean careerCounts

    if pid < 0 or pid >= 10 or not SaveSystem_IsMatchParticipant(pid) then
        return
    endif

    set team = SaveSystem_GetMatchTeam(pid)
    set savedHero = SaveSystem_GetMatchHero(pid)
    set careerCounts = WOS_CareerMatchCounts(pid)
    call SaveSystem_SetWinterMatchEligible(pid, savedHero != null and careerCounts and CanSaveBotMatchStats() and not TestMode)
    if not careerCounts then
        // Server export keeps its own rules; the local career / rank skips this match.
        call SaveSystem_BotExportAddPlayer(Player(pid), SaveSystem_GetMatchStableName(pid), savedHero, team, isWin, PlayerKill[pid], PlayerDeath[pid], PlayerDamagePhysAll[pid], PlayerDamageMagAll[pid], PlayerHealAll[pid], R2I(PlayerDamageTakenPhysAll[pid]), R2I(PlayerDamageTakenMagAll[pid]))
        set savedHero = null
        return
    endif
    loop
        exitwhen otherPid >= 10
        if otherPid != pid and SaveSystem_IsMatchParticipant(otherPid) then
            set otherHero = SaveSystem_GetMatchHero(otherPid)
            if savedHero != null and otherHero != null then
                set isTeammate = team > 0 and team == SaveSystem_GetMatchTeam(otherPid)
                call SaveSystem_RecordHeroRelation(Player(pid), savedHero, otherHero, isTeammate, isWin)
            endif
        endif
        set otherHero = null
        set otherPid = otherPid + 1
    endloop

    call SaveSystem_OnGameEndDetailed(Player(pid), savedHero, isWin, PlayerKill[pid], PlayerDeath[pid])
    call SaveSystem_BotExportAddPlayer(Player(pid), SaveSystem_GetMatchStableName(pid), savedHero, team, isWin, PlayerKill[pid], PlayerDeath[pid], PlayerDamagePhysAll[pid], PlayerDamageMagAll[pid], PlayerHealAll[pid], R2I(PlayerDamageTakenPhysAll[pid]), R2I(PlayerDamageTakenMagAll[pid]))

    set savedHero = null
    set otherHero = null
endfunction

function LockBannedHero takes integer heroId returns nothing
    local integer page = 1
    local integer slot
    local boolean found = false
    if heroId == 0 or heroId == 12 or IsHeroTypeBanned(heroId) or IsHeroBanImmune(heroId) then
        return
    endif
    loop
        exitwhen page > 6
        set slot = 0
        loop
            exitwhen slot == 30
            if GetHeroId(page, slot) == heroId then
                set BanLockedHeroTypeBySlot[(page - 1) * 30 + slot] = heroId
                call SetHeroId(page, slot, 12)
                set found = true
            endif
            set slot = slot + 1
        endloop
        set page = page + 1
    endloop
    if found then
        set BannedHeroType[BannedHeroCount] = heroId
        set BannedHeroCount = BannedHeroCount + 1
    endif
endfunction

function LockCaptainBanProposal takes integer pid returns nothing
    local integer heroId = 0
    if pid < 0 or pid >= 10 then
        return
    endif
    if not IsCaptainPlayer(pid) or BannedHeroCount >= MaxHeroBans then
        return
    endif
    set heroId = BanProposalHero[pid]
    if heroId != 0 and not IsHeroBanImmune(heroId) and IsHeroAvailableForPick(heroId) then
        call LockBannedHero(heroId)
        if BannedHeroCount > 0 and BannedHeroType[BannedHeroCount - 1] == heroId then
            call WOS_PickBanSet(BannedHeroCount - 1, heroId, pid)
            call WOS_PickBanFlash(BannedHeroCount - 1)
        endif
        call UpdateBanProposalSlot(pid)
        call WUI_Feed("|c00FF0303Captain guaranteed ban:|r " + GetObjectName(heroId), 1)
    endif
endfunction

function LockCaptainBanProposals takes nothing returns nothing
    if not CaptainMode then
        return
    endif
    call LockCaptainBanProposal(CaptainPid1)
    if CaptainPid2 != CaptainPid1 then
        call LockCaptainBanProposal(CaptainPid2)
    endif
endfunction

function BuildBanCandidateList takes nothing returns nothing
local integer pid = 0
set BanCandidateCount = 0
loop
exitwhen pid >= 10
// В Captain Mode капитаны уже получили гарантированные баны и в рулетку не входят.
if not IsCaptainPlayer(pid) and GetPlayerSlotState(Player(pid)) == PLAYER_SLOT_STATE_PLAYING and GetPlayerController(Player(pid)) == MAP_CONTROL_USER and BanProposalHero[pid] != 0 and not IsHeroBanImmune(BanProposalHero[pid]) and IsHeroAvailableForPick(BanProposalHero[pid]) then
set BanCandidatePid[BanCandidateCount] = pid
set BanCandidateHero[BanCandidateCount] = BanProposalHero[pid]
set BanCandidateCount = BanCandidateCount + 1
endif
set pid = pid + 1
endloop
endfunction


function ShowBanSpriteOnSlot takes integer pid returns nothing
    call BlzFrameClearAllPoints(FRAME_BanSpinSprite)
    
    call BlzFrameSetPoint(FRAME_BanSpinSprite, FRAMEPOINT_LEFT, FRAME_PlayerPick[pid], FRAMEPOINT_LEFT, -0.0012, 0.48 )
    call BlzFrameSetLevel(FRAME_BanSpinSprite, 10)
    call BlzFrameSetVisible(FRAME_BanSpinSprite, true)
    call WUI_ThemeText(FRAME_TimerToStart, "|c00FF0303Banning heroes...|r")
endfunction
function EndBanPhase takes nothing returns nothing
    local integer i = 0
    local integer time = 0
    set BanPhaseActive = false
    set TimeMove = PrePickTime - 5
    set time = PrePickTime -TimeMove
    call StartSound(gg_snd_BattleNetTick)
    call WUI_ThemeText(FRAME_TimerToStart, "|cfff4f8fcTime to pick: " + I2S(time) + "|r")
    set CanPickRandom = 1
    call BlzFrameSetVisible(FRAME_BanSpinSprite, false)
    call WOS_PickBanHideFx()

    // First clear every proposal. ReloadHeroPage checks the complete
    // BanProposalHero array, so refreshing inside this loop would leave
    // proposals from players with greater indices temporarily locked.
    loop
        exitwhen i == 10
        set BanProposalHero[i] = 0
        set i = i + 1
    endloop

    // Now no rejected proposal can disable an icon. Heroes selected by the
    // random ban remain locked because LockBannedHero replaced their IDs with 12.
    set i = 0
    loop
        exitwhen i == 10
        call UpdateBanProposalSlot(i) // 03.12c: placeholder, or the hero of an early picker
        set i = i + 1
    endloop
    call RefreshAllPlayersHeroPage()
    call WUI_ThemeTexture(FRAME_ICON_Pick[4], "UI\\WOS\\pick-ban-off.blp", 0, true)
    call BlzFrameSetEnable(FRAME_Pick[4], false)
    call BlzFrameSetEnable(FRAME_ICON_Pick[4], false)
endfunction
function MusicBan takes nothing returns nothing
local integer i  = GetRandomInt(1,7)
if i == 1 then 
call MakeSound("war3mapimported\\Ban_1")
elseif i == 2 then 
call MakeSound("war3mapimported\\Ban_2")
elseif i == 3 then 
call MakeSound("war3mapimported\\Ban_3")
elseif i == 4 then 
call MakeSound("war3mapimported\\Ban_4")
elseif i == 5 then 
call MakeSound("war3mapimported\\Ban_5")
elseif i == 6 then 
call MakeSound("war3mapimported\\Ban_6")
elseif i == 7 then 
call MakeSound("war3mapimported\\Ban_7")
endif
endfunction 
// Р В РІР‚СћР В РўвЂР В РЎвЂР В Р вЂ¦Р В Р’В°Р РЋР РЏ Р РЋР С“Р В Р’В°Р В РЎВР В РЎвЂўР В РЎвЂ”Р В Р’В»Р В Р’В°Р В Р вЂ¦Р В РЎвЂР РЋР вЂљР РЋРЎвЂњР РЋР вЂ№Р РЋРІР‚В°Р В Р’В°Р РЋР РЏ Р РЋРІР‚С›Р РЋРЎвЂњР В Р вЂ¦Р В РЎвЂќР РЋРІР‚В Р В РЎвЂР РЋР РЏ Р Р†Р вЂљРІР‚Сњ Р В РЎвЂќР РЋР вЂљР РЋРЎвЂњР РЋРІР‚С™Р В РЎвЂР РЋРІР‚С™ Р РЋР С“Р В РЎвЂ”Р РЋР вЂљР В Р’В°Р В РІвЂћвЂ“Р РЋРІР‚С™, Р В РЎвЂ”Р В РЎвЂўР РЋРІР‚С™Р В РЎвЂўР В РЎВ "Р В РЎвЂ”Р РЋР вЂљР В РЎвЂР В Р’В·Р В Р’ВµР В РЎВР В Р’В»Р РЋР РЏР В Р’ВµР РЋРІР‚С™",
// Р В РўвЂР В Р’ВµР РЋР вЂљР В Р’В¶Р В РЎвЂР РЋРІР‚С™ Р В РЎвЂ”Р В Р’В°Р РЋРЎвЂњР В Р’В·Р РЋРЎвЂњ 3 Р РЋР С“Р В Р’ВµР В РЎвЂќ, Р В РЎвЂ”Р В РЎвЂўР РЋРІР‚С™Р В РЎвЂўР В РЎВ Р В Р’В»Р В РЎвЂР В Р’В±Р В РЎвЂў Р В Р’В·Р В Р’В°Р В РЎвЂ”Р РЋРЎвЂњР РЋР С“Р В РЎвЂќР В Р’В°Р В Р’ВµР РЋРІР‚С™ Р РЋР С“Р В Р’В»Р В Р’ВµР В РўвЂР РЋРЎвЂњР РЋР вЂ№Р РЋРІР‚В°Р В РЎвЂР В РІвЂћвЂ“ Р В Р’В±Р В Р’В°Р В Р вЂ¦, Р В Р’В»Р В РЎвЂР В Р’В±Р В РЎвЂў Р В Р’В·Р В Р’В°Р В Р вЂ Р В Р’ВµР РЋР вЂљР РЋРІвЂљВ¬Р В Р’В°Р В Р’ВµР РЋРІР‚С™ Р РЋРІР‚С›Р В Р’В°Р В Р’В·Р РЋРЎвЂњ.
// Checkpoint 23: when every remaining proposal fits into the free ban slots,
// all of them are banned at once (no roulette).
function BanUniqueCandidateCount takes nothing returns integer
local integer i = 0
local integer j
local integer count = 0
local boolean seen
loop
exitwhen i >= BanCandidateCount
set seen = false
set j = 0
loop
exitwhen j >= i or seen
set seen = BanCandidateHero[j] == BanCandidateHero[i]
set j = j + 1
endloop
if not seen then
set count = count + 1
endif
set i = i + 1
endloop
return count
endfunction

function BanInstantFinish takes nothing returns nothing
local integer i = 0
call DestroyTimer(GetExpiredTimer())
loop
exitwhen i >= 10
call BlzFrameSetVisible(FRAME_BanHighlight[i],false)
set i = i + 1
endloop
call WOS_PickBanHideFx()
call EndBanPhase()
endfunction

function BanAllCandidatesNow takes nothing returns boolean
local integer i = 0
local integer pid
local integer heroId
if BanCandidateCount == 0 or BannedHeroCount + BanUniqueCandidateCount() > MaxHeroBans then
return false
endif
call BlzFrameSetVisible(FRAME_BanSpinSprite,false)
loop
exitwhen i >= BanCandidateCount
set pid = BanCandidatePid[i]
set heroId = BanCandidateHero[i]
if IsHeroAvailableForPick(heroId) then
call LockBannedHero(heroId)
if BannedHeroCount > 0 and BannedHeroType[BannedHeroCount - 1] == heroId then
call WOS_PickBanSet(BannedHeroCount - 1, heroId, pid)
call WOS_PickBanFlash(BannedHeroCount - 1)
endif
call WUI_Feed("|c00FF0303Banned hero:|r "+GetObjectName(heroId),1)
endif
call BlzFrameSetVisible(FRAME_BanHighlight[pid],true)
call BlzFrameSetSpriteAnimate(FRAME_BanHighlight[pid],0,0)
set BanProposalHero[pid] = 0
call UpdateBanProposalSlot(pid)
set i = i + 1
endloop
set BanCandidateCount = 0
call RefreshAllPlayersHeroPage()
call MusicBan()
call WUI_ThemeText(FRAME_TimerToStart,"|c00FF0303Heroes banned|r")
call TimerStart(CreateTimer(),2.0,false,function BanInstantFinish)
return true
endfunction

function BanPhaseTick takes nothing returns nothing
local timer t = GetExpiredTimer()
local integer pid = 0
local integer heroId = 0
local integer i = 0
local real delay = 0.0
call PauseTimer(t)
call DestroyTimer(t)
if BanPhaseStage == 0 then
set BanRevealIndex = BanRevealIndex + 1
if BanRevealIndex >= BanCandidateCount then
set BanRevealIndex = 0
endif
call ShowBanSpriteOnSlot(BanCandidatePid[BanRevealIndex])
set BanRevealStep = BanRevealStep + 1
call MakeSound("Pick\\PickCount2")
if BanRevealStep >= BanRevealTotalSteps then
set pid = BanCandidatePid[BanRevealIndex]
set heroId = BanCandidateHero[BanRevealIndex]
set BanLastBannedPid = pid
call BlzFrameSetVisible(FRAME_BanSpinSprite,false)
call BlzFrameSetVisible(FRAME_BanHighlight[pid],true)
call BlzFrameSetSpriteAnimate(FRAME_BanHighlight[pid],0,0)
call LockBannedHero(heroId)
if BannedHeroCount > 0 and BannedHeroType[BannedHeroCount - 1] == heroId then
call WOS_PickBanSet(BannedHeroCount - 1, heroId, pid)
call WOS_PickBanFlash(BannedHeroCount - 1)
endif
call UpdateBanProposalSlot(pid)
call RefreshAllPlayersHeroPage()
call MusicBan()
call WUI_Feed("|c00FF0303Banned hero:|r "+GetObjectName(heroId),1)
set BanPhaseStage = 1
call WUI_ThemeText(FRAME_TimerToStart,"|c00FF0303Banned: "+GetObjectName(heroId)+"|r")
call TimerStart(CreateTimer(),2.0,false,function BanPhaseTick)
else
set delay = 0.10+(I2R(BanRevealStep)/I2R(BanRevealTotalSteps))*0.30
call TimerStart(CreateTimer(),delay,false,function BanPhaseTick)
endif
else
if BanLastBannedPid >= 0 then
call BlzFrameSetVisible(FRAME_BanHighlight[BanLastBannedPid],false)
endif
call WOS_PickBanHideFx()
loop
exitwhen i >= 10
if BanProposalHero[i] == BannedHeroType[BannedHeroCount-1] then
set BanProposalHero[i] = 0
endif
set i = i + 1
endloop
call BuildBanCandidateList()
if BannedHeroCount >= MaxHeroBans or BanCandidateCount == 0 then
call EndBanPhase()
elseif BanAllCandidatesNow() then
// all remaining proposals banned at once
else
set BanRevealIndex = GetRandomInt(0,BanCandidateCount-1)
set BanRevealStep = 0
set BanRevealTotalSteps = 14+GetRandomInt(0,6)
set BanPhaseStage = 0
call ShowBanSpriteOnSlot(BanCandidatePid[BanRevealIndex])
call TimerStart(CreateTimer(),0.12,false,function BanPhaseTick)
endif
endif
set t = null
endfunction


function StartBanPhase takes nothing returns nothing
    call BlzFrameSetVisible(FRAME_BanLockNotice, false)
    // OFF-0312d VET50: call WOS_VeteranSend() // 03.12c: resend before the priority second (save surely loaded by now)
    // Сначала фиксируются капитанские предложения. Рулетка разыгрывает только
    // оставшиеся места до общего лимита MaxHeroBans.
    set BannedHeroCount = 0
    call WOS_PickBanClear()
    call LockCaptainBanProposals()
    call BuildBanCandidateList()
    call RefreshAllPlayersHeroPage()
    if BannedHeroCount >= MaxHeroBans or BanCandidateCount == 0 or MaxHeroBans <= 0 then
        call EndBanPhase()
        return
    endif
    set BanPhaseActive = true
    call WUI_Feed("|cfff4f8fcHero ban phase starting!|r", 2)
    if BanAllCandidatesNow() then
        return
    endif
    set BanRevealIndex = GetRandomInt(0, BanCandidateCount - 1)
    set BanRevealStep = 0
    set BanRevealTotalSteps = 14 + GetRandomInt(0, 6)
    set BanPhaseStage = 0
    call ShowBanSpriteOnSlot(BanCandidatePid[BanRevealIndex])
    call TimerStart(CreateTimer(), 0.12, false, function BanPhaseTick)
endfunction
globals
    // Pick chat: until every hero is picked the stock chat messages sit in a framed
    // left panel (all/ally channels stay native: JASS cannot read a chat recipient).
    framehandle PickChat_Panel = null
    framehandle PickChat_Header = null
    framehandle PickChat_Chat = null
    trigger PickChat_Click = null
    boolean PickChat_On = false
    // Local presentation: the viewer folded the panel (header stays).
    boolean PickChat_Collapsed = false
    // Final statistics screen: the chat column widens up to the squeezed board.
    boolean PickChat_Final = false
    framehandle PickChat_Notes = null
endglobals

// Points / visibility of frames that exist on every client; safe in a local block.
// Left screen edge (as Damage Stats) to the pick window; top level with the pick window.
function PickChat_Apply takes nothing returns nothing
    local real left = 0.802 - WUI_ScreenRight()
    local real right = RMaxBJ(left + 0.120, 0.086)
    if PickChat_Final then
        // Left edge of the expanded board (shifted left, x1.15 scale) is ~.107.
        set right = RMaxBJ(left + 0.120, 0.100)
    endif
    if PickChat_Chat == null then
        return
    endif
    call BlzFrameClearAllPoints(PickChat_Header)
    call BlzFrameSetAbsPoint(PickChat_Header, FRAMEPOINT_TOPLEFT, left, 0.544)
    call BlzFrameSetAbsPoint(PickChat_Header, FRAMEPOINT_BOTTOMRIGHT, right, 0.526)
    call BlzFrameClearAllPoints(PickChat_Panel)
    call BlzFrameSetAbsPoint(PickChat_Panel, FRAMEPOINT_TOPLEFT, left, 0.524)
    call BlzFrameSetAbsPoint(PickChat_Panel, FRAMEPOINT_BOTTOMRIGHT, right, 0.150)
    call BlzFrameClearAllPoints(PickChat_Chat)
    if PickChat_On then
        call BlzFrameSetVisible(PickChat_Header, true)
        call BlzFrameSetVisible(PickChat_Panel, not PickChat_Collapsed)
        call BlzFrameSetAbsPoint(PickChat_Chat, FRAMEPOINT_TOPLEFT, left + 0.008, 0.516)
        call BlzFrameSetAbsPoint(PickChat_Chat, FRAMEPOINT_BOTTOMRIGHT, right - 0.006, 0.158)
        call BlzFrameSetVisible(PickChat_Chat, not PickChat_Collapsed)
        if PickChat_Final and PickChat_Notes != null then
            // System notices (surrender vote...) share the column, below the chat.
            call BlzFrameClearAllPoints(PickChat_Notes)
            call BlzFrameSetAbsPoint(PickChat_Notes, FRAMEPOINT_TOPLEFT, left + 0.008, 0.250)
            call BlzFrameSetAbsPoint(PickChat_Notes, FRAMEPOINT_BOTTOMRIGHT, right - 0.006, 0.158)
            call BlzFrameClearAllPoints(PickChat_Chat)
            call BlzFrameSetAbsPoint(PickChat_Chat, FRAMEPOINT_TOPLEFT, left + 0.008, 0.516)
            call BlzFrameSetAbsPoint(PickChat_Chat, FRAMEPOINT_BOTTOMRIGHT, right - 0.006, 0.258)
        endif
        if PickChat_Collapsed then
            call WUI_SetButtonText(PickChat_Header, "CHAT  +")
        else
            call WUI_SetButtonText(PickChat_Header, "CHAT  -")
        endif
    else
        call BlzFrameSetVisible(PickChat_Header, false)
        call BlzFrameSetVisible(PickChat_Panel, false)
        // Usual chat place: flush with the left screen edge, above the lower HUD.
        call BlzFrameSetAbsPoint(PickChat_Chat, FRAMEPOINT_BOTTOMLEFT, left + 0.004, WUI_CHASSIS_TOP + 0.090)
        call BlzFrameSetAbsPoint(PickChat_Chat, FRAMEPOINT_TOPRIGHT, left + 0.620, WUI_CHASSIS_TOP + 0.330)
        call BlzFrameSetVisible(PickChat_Chat, true)
    endif
endfunction

function PickChat_OnClick takes nothing returns nothing
    if GetLocalPlayer() == GetTriggerPlayer() then
        set PickChat_Collapsed = not PickChat_Collapsed
        call PickChat_Apply()
    endif
    call WUI_ResetClickedButtonFocus()
endfunction

// Synchronous: frames are created once on every client. The panel is only a gold
// edge without fill: a filled backdrop is drawn over the stock chat text.
function PickChat_Build takes nothing returns nothing
    set PickChat_Chat = BlzGetOriginFrame(ORIGIN_FRAME_CHAT_MSG, 0)
    set PickChat_Panel = BlzCreateFrameByType("FRAME", "WOSPickChat", WUI_GetRoot(), "", 0)
    call BlzFrameSetSize(PickChat_Panel, 0.170, 0.378)
    call WUI_GoldFrame("WOSPickChatEdge", PickChat_Panel, 0.004, 0.008)
    set PickChat_Header = WUI_TextButton("WOSPickChatToggle", WUI_GetRoot(), "CHAT  -", 0.170, 0.018)
    call WUI_SetButtonMinimal(PickChat_Header)
    call WUI_SetButtonTextScale(PickChat_Header, 0.80)
    set PickChat_Click = CreateTrigger()
    call TriggerAddAction(PickChat_Click, function PickChat_OnClick)
    call BlzTriggerRegisterFrameEvent(PickChat_Click, PickChat_Header, FRAMEEVENT_CONTROL_CLICK)
    call BlzFrameSetVisible(PickChat_Header, false)
    call BlzFrameSetVisible(PickChat_Panel, false)
endfunction

// Synced (pick timer): on while heroes are being picked, off once RandomAllPlayers is set.
// Damage Stats (same left column) is hidden for exactly that time.
function PickChat_Sync takes boolean active returns nothing
    if active == PickChat_On then
        return
    endif
    static if LIBRARY_DamageStats then
        static if DAMAGE_STATS_ENABLED then
            call DamageStatsSetPickHidden(active)
        endif
    endif
    if PickChat_Chat == null then
        if not active or WUI_GetRoot() == null then
            return
        endif
        call PickChat_Build()
    endif
    set PickChat_On = active
    call PickChat_Apply()
endfunction

// Called right after WOS_STATS_ShowFinal on every client: fills the freed left side.
function PickChat_FinalShow takes nothing returns nothing
    set PickChat_Final = true
    set PickChat_Notes = BlzGetOriginFrame(ORIGIN_FRAME_UNIT_MSG, 0)
    set PickChat_Collapsed = false
    if PickChat_On then
        call PickChat_Apply()
    else
        call PickChat_Sync(true)
    endif
endfunction

// Test summons/shared-control allies never keep a round alive after all human heroes die.
function TestUnit_PrimaryDefeated takes nothing returns boolean
    local integer i = 0
    local integer primary = 0
    local integer waiting = 0
    local unit u
    loop
        exitwhen i >= 10
        set u = Hero[i]
        if IsActivePlayerSlot(i) and GetPlayerController(Player(i)) == MAP_CONTROL_USER and (u == null or not TestUnit_IsDummy(u)) and Leave[i] == 0 then
            set primary = primary+1
            if u == null or GetUnitTypeId(u) == 0 then
                // A removed primary cannot revive; no death grace is needed.
                set TestPrimaryDeadTicks[i] = 4
            elseif IsUnitType(u, UNIT_TYPE_DEAD) or GetWidgetLife(u) <= 0.405 then
                set TestPrimaryDeadTicks[i] = TestPrimaryDeadTicks[i]+1
            else
                set TestPrimaryDeadTicks[i] = 0
            endif
            if TestPrimaryDeadTicks[i] < 4 then
                set waiting = waiting+1
            endif
        else
            set TestPrimaryDeadTicks[i] = 0
        endif
        set i = i+1
    endloop
    set u = null
    return primary > 0 and waiting == 0
endfunction

function PrepareStart takes nothing returns nothing
    local timer t = GetExpiredTimer()
    local boolean prio = false
    local integer i = 0
    local integer i2 = 0
    local integer i3 = 0
    local integer i4 = 0
    local integer k1 = 0
    local integer k2 = 0
    local integer k3 = 0
    local integer k = 0
    local real x1
    local integer check2 = 0
    local real y1
    local real x2
    local real y2
    local integer timeLeft
    local integer reward = 0
    if TestRepickRoundEndPending then
        // The zero-delay repick tick reuses this timer; resume its normal cadence.
        call TimerStart(IntroStart1, 1.0, true, function PrepareStart)
    endif
    // The Dota-style captain draft is a self-contained pre-game state machine.
    // Tick it once per second and do not let the legacy picker consume the
    // same timer while the draft is active.
    if CaptainDraftMode and not CaptainDraftFinished then
        call CaptainDraft_Tick()
        call CaptainDraft_ApplyPending()
        set t = null
        return
    endif
    if CaptainDraftPreRoundUnlimitedSwap then
        call CaptainDraft_RefreshPreRoundSwapButtons()
    endif
    if ((CapPickPhase == 2 or CapPickPhase == 4) and CaptainMode == true) or CaptainMode == false then
        if BanPhaseActive == false then
            set TimeMove = TimeMove + 1
        endif
    endif
    if END1 == 0 then
        // A queued unanimous surrender uses the existing round-end branch from base too.
        if CondArena == 0 and WOS_ForfeitTeam == 0 then
            if TestMode == true and PickPhaseActive == false then
                set TimeMove = PrePickTime
            endif
// Pre-pick phase: first 10 seconds
if PickPhaseActive == false then
    if BanPhaseActive then
        return   // Р В Р вЂ Р РЋР С“Р РЋРІР‚В Р В Р’В·Р В Р’В°Р В РЎВР В РЎвЂўР РЋР вЂљР В РЎвЂўР В Р’В¶Р В Р’ВµР В Р вЂ¦Р В РЎвЂў, Р В РЎвЂ”Р В РЎвЂўР В РЎвЂќР В Р’В° Р В РЎвЂќР РЋР вЂљР РЋРЎвЂњР РЋРІР‚С™Р В РЎвЂР РЋРІР‚С™Р РЋР С“Р РЋР РЏ/Р В РЎвЂ”Р В РЎвЂўР В РЎвЂќР В Р’В°Р В Р’В·Р РЋРІР‚в„–Р В Р вЂ Р В Р’В°Р В Р’ВµР РЋРІР‚С™Р РЋР С“Р РЋР РЏ Р В Р’В±Р В Р’В°Р В Р вЂ¦
    endif
    set timeLeft = PrePickTime - TimeMove
// OFF-0312d VET50:     if not WOS_VetSentEarly then
// OFF-0312d VET50:         set WOS_VetSentEarly = true
// OFF-0312d VET50:         call WOS_VeteranSend() // 03.12c: 50-games priority list (grid check marks during bans)
// OFF-0312d VET50:     endif
    if timeLeft > 0 then
    if CanPickRandom == 0 then 
        call WUI_ThemeText(FRAME_TimerToStart, "|c00FF0303Time to ban: " + I2S(timeLeft) + "|r")
        else
    call StartSound(gg_snd_BattleNetTick)
        call WUI_ThemeText(FRAME_TimerToStart, "|cfff4f8fcTime to pick: " + I2S(timeLeft) + "|r")
        endif
        call WOS_LockBanSelection(timeLeft)
        if timeLeft == 1 and CanPickRandom == 1 then
            // 03.12: priority second - buyers (WOS_HasPriorityPick) may confirm their hero early
            set WOS_PriorityWindow = true
            set i = 0
            loop
                exitwhen i == 10
                set WOS_PriorityGranted[i] = 0
                // HERO TRANSFER: new-hero buyer (tools/hero_transfer.py rewrites this condition)
                if (FramePlayerFirstName[i] == "ThunderGear" or FramePlayerFirstName[i] == "soldiersPL") and (PlayerFrameCurrent_ID[i] == Chen_ID) then
                    set WOS_PriorityGranted[i] = PlayerFrameCurrent_ID[i]
                endif
                // 03.12c: the VIP's pre-chosen priority hero becomes the selected hero for this second
                if WOS_PriorityAnyHero(i) and WOS_PriorityChoice[i] != 0 and IsHeroAvailableForPick(WOS_PriorityChoice[i]) then
                    set PlayerFrameCurrent_ID[i] = WOS_PriorityChoice[i]
                    call DisplayTimedTextToPlayer(Player(i), 0, 0, 3, "|cffffd36bPriority pick:|r " + GetObjectName(WOS_PriorityChoice[i]) + " - press CONFIRM now!")
                endif
                set prio = WOS_CanPriorityConfirm(i, PlayerFrameCurrent_ID[i]) and IsHeroAvailableForPick(PlayerFrameCurrent_ID[i])
                if GetLocalPlayer() == Player(i) then
                    call WUI_ThemeTexture(FRAME_ICON_Pick[3], "UI\\WOS\\pick-random-wide.blp", 0, true)
                    call BlzFrameSetEnable(FRAME_Pick[3], true)
                    if prio then
                        call WUI_ThemeTexture(FRAME_ICON_Pick[2], "UI\\WOS\\pick-confirm-wide.blp", 0, true)
                        call BlzFrameSetEnable(FRAME_Pick[2], true)
                    endif
                endif
                set i = i + 1
            endloop
        endif
    endif
    if TimeMove >= PrePickTime then
        if BanPhaseTriggered == false and TestMode == false then
            set BanPhaseTriggered = true
            set i = 0
            loop
                exitwhen i == 10
                if GetLocalPlayer() == Player(i) then
                    call BlzFrameSetEnable(FRAME_Pick[4], false)
                    call BlzFrameSetEnable(FRAME_ICON_Pick[4], false)                    
                call WUI_ThemeTexture(FRAME_ICON_Pick[4], "UI\\WOS\\pick-ban-off.blp", 0, true)
                endif
                set i = i + 1
            endloop
            call StartBanPhase()
            return
        endif
        set PickPhaseActive = true
        set WOS_PriorityWindow = false
        call WUI_ThemeText(FRAME_TimerToStart, "|cfff4f8fcTime Left: " + I2S(R2I(FRAME_RoundCountSecBasePrepare) - R2I(TimeMove) + PrePickTime) + "|r")
        set i = 0
        loop
            exitwhen i == 10
            if GetLocalPlayer() == Player(i) then
                call BlzFrameSetEnable(FRAME_Pick[2], true)
                call WUI_ThemeTexture(FRAME_ICON_Pick[2], "UI\\WOS\\pick-confirm-wide.blp", 0, true)
                call WUI_ThemeTexture(FRAME_ICON_Pick[3], "UI\\WOS\\pick-random-wide.blp", 0, true)
                call WUI_ThemeTexture(FRAME_ICON_Pick[4], "UI\\WOS\\pick-ban-off.blp", 0, true)
                call BlzFrameSetEnable(FRAME_Pick[3], true)
            endif
            set i = i + 1
        endloop
        call RefreshAllPlayersHeroPage()
    endif
    return
endif
           
// Normal pick phase timer update
            if TestMode == true then
                call WUI_ThemeText(FRAME_TimerToStart, "|cfff4f8fcChoose a hero|r")
            else
                call WUI_ThemeText(FRAME_TimerToStart, "|cfff4f8fcTime Left: " + I2S(R2I(FRAME_RoundCountSecBasePrepare) - R2I(TimeMove) + PrePickTime) + "|r")
            endif
            // Проверяем ВСЕХ реально играющих игроков 0..9.
// Не зависит от CaptainMode.
if TimeMove <= FRAME_RoundCountSecBasePrepare + PrePickTime and RandomAllPlayers == 0 then
    set i = 0
    set i2 = 0 // сколько уже выбрали героя
    set i3 = 0 // сколько всего живых игровых слотов

    loop
        exitwhen i == 10

        if GetPlayerSlotState(Player(i)) == PLAYER_SLOT_STATE_PLAYING and GetPlayerController(Player(i)) == MAP_CONTROL_USER then
            set i3 = i3 + 1

            if Hero[i] != null then
                set i2 = i2 + 1
            endif
        endif

        set i = i + 1
    endloop

    // Все реальные игроки выбрали героев.
    if i3 > 0 and i2 == i3 then

        // Это нужно только для Captain Mode.
        if CaptainMode == true then
            call CreatePlayerPickUI()
            set check2 = 1
        endif

        // Мгновенно заканчиваем пик.
        set TimeMove = FRAME_RoundCountSecBasePrepare + PrePickTime
    endif
endif
            if TimeMove == FRAME_RoundCountSecBasePrepare + PrePickTime and RandomAllPlayers == 0 then
                // Keep the existing post-pick window and add 30 seconds before round one.
                set TimeRound = TimeRound + 30
                set RandomAllPlayers = 1
                call PickChat_Sync(false)
                set i = 0
                loop
                    exitwhen i == 10
                    call RandomPick(Player(i))
                    set i = i + 1
                endloop
                set i = 10
                loop
                    exitwhen i == bj_MAX_PLAYERS
                    if GetLocalPlayer() == Player(i) then
            call BlzFrameSetVisible(FRAME_MAIN, false)
            call BlzFrameSetVisible(FRAME_StatusHeroMain, true)
            call BlzFrameSetVisible(FRAME_StatusHeroMain2, true)
            call BlzFrameSetVisible(FRAME_StatusHeroMain3, true)
            call BlzFrameSetVisible(FRAME_StatusHeroMain4, true)
        endif
                    call HideBottomUI(Player(i), false)
                    call SetCameraFieldForPlayer(Player(i), CAMERA_FIELD_TARGET_DISTANCE, 3500, 0.25)
                    set i = i + 1
                endloop
                
                if CaptainMode == true and check2 == 0 then
                    call CreatePlayerPickUI()
                    set check2 = 1
                endif
            endif
            set i = 0
            loop
                exitwhen i == 10
                if Hero[i] != null and Leave[i] == 0 then
                    if GetUnitAbilityLevel(Hero[i], 'Avul') == 0 then
                        call UnitAddAbility(Hero[i], 'Avul')
                    endif
                    call SetFly(Hero[i], 0)
                    if IsUnitType(Hero[i], UNIT_TYPE_DEAD) then
                        call ReviveHero(Hero[i], GetUnitX(Hero[i]), GetUnitY(Hero[i]), true)
                        call SetScale(Hero[i],1)
                    endif
                    if CheckCoordsInRect(gg_rct_Base, GetUnitX(Hero[i]), GetUnitY(Hero[i])) == false then
                        call SetUnitPosition(Hero[i], GetRectCenterX(gg_rct_Pick), GetRectCenterY(gg_rct_Pick))
                    endif
                endif
                set i = i + 1
            endloop
            if TimeMove == TimeRound then
                // Finish the opening purchase before combat closes the shop.
                if firstroundinit == 0 then
                    set Round1Started = 1
                    call ShopForceFirstRoundAutoBuy()
                endif
                set i = 0
                loop
                    exitwhen i == 10
                    set TestPrimaryDeadTicks[i] = 0
                    set i = i + 1
                endloop
                set RoundJustStarted = 1
                set CondArena = 1
                call WUI_GameInfoRoundStart()
                call SukunaResetSpawn()
                set r_train = 1
                set inststart = 0
                set firstroundinit = firstroundinit + 1
                if firstroundinit == 1 then
                    set Round1Started = 1
                    set CaptainDraftPreRoundUnlimitedSwap = false
                    call PauseTimer(FrameCapTimer2)
                endif
                if (Time_RoundEnd - (Time_RoundEnd/60)*60) < 10 then
    call WUI_ThemeText(FRAME_RoundTimer, "ENDS|n|cfff4f8fc" + I2S(Time_RoundEnd/60) + ":0" + I2S(Time_RoundEnd - (Time_RoundEnd/60)*60))
else
    call WUI_ThemeText(FRAME_RoundTimer, "ENDS|n|cfff4f8fc" + I2S(Time_RoundEnd/60) + ":" + I2S(Time_RoundEnd - (Time_RoundEnd/60)*60))
endif
                set k1 = GetRandomInt(1, 4)
                if k1 == 1 then
                    set x1 = GetRectCenterX(gg_rct_Spawn1)
                    set y1 = GetRectCenterY(gg_rct_Spawn1)
                elseif k1 == 2 then
                    set x1 = GetRectCenterX(gg_rct_Spawn2)
                    set y1 = GetRectCenterY(gg_rct_Spawn2)
                elseif k1 == 3 then
                    set x1 = GetRectCenterX(gg_rct_Spawn3)
                    set y1 = GetRectCenterY(gg_rct_Spawn3)
                elseif k1 == 4 then
                    set x1 = GetRectCenterX(gg_rct_Spawn4)
                    set y1 = GetRectCenterY(gg_rct_Spawn4)
                endif
                loop
                    set k1 = GetRandomInt(1, 4)
                    if k1 == 1 then
                        set x2 = GetRectCenterX(gg_rct_Spawn1)
                        set y2 = GetRectCenterY(gg_rct_Spawn1)
                    elseif k1 == 2 then
                        set x2 = GetRectCenterX(gg_rct_Spawn2)
                        set y2 = GetRectCenterY(gg_rct_Spawn2)
                    elseif k1 == 3 then
                        set x2 = GetRectCenterX(gg_rct_Spawn3)
                        set y2 = GetRectCenterY(gg_rct_Spawn3)
                    elseif k1 == 4 then
                        set x2 = GetRectCenterX(gg_rct_Spawn4)
                        set y2 = GetRectCenterY(gg_rct_Spawn4)
                    endif
                    exitwhen x2 != x1
                endloop
                set FRAME_RoundCountSecBasePrepare = 60
                    set TimeRound = FRAME_RoundCountSecBasePrepare

                set FirstTime = 1
                set FRAME_RoundCountSec = 0
                set FRAME_RoundCountMin = 0
    call WUI_ThemeText(FRAME_RoundTimer, "|cfff4f8fcSTARTS NOW")
                set TimeMove = 1
                if TestMode == false then
                    call BlzFrameSetEnable(FRAME_ShopItemInventorySlot[6], false)
                    call BlzFrameSetEnable(FRAME_ShopItemInventorySlot[7], false)
                    call BlzFrameSetVisible(FRAME_ShopItemInventorySlot[6], false)
                    call BlzFrameSetVisible(FRAME_ShopItemInventorySlot[7], false)
                endif
                call DecorRestore()
                set i = 0
                loop
                    exitwhen i == 10
                    // Kenjaku curse stacks start at every round start for a hero
                    // that has not started them yet (picked/replaced/swapped later).
                    if GetUnitTypeId(Hero[i]) == Kenjaku_ID and not LoadBoolean(hs, GetHandleId(Hero[i]), SH_WoS_Pick_Init_KENJAKUF_STARTED) then
                        call KenjakuF2_Start(Hero[i])
                    endif
                    if firstroundinit == 1 then
                        call BlzFrameSetEnable(FRAME_Repick[i], false)
                        call BlzFrameSetVisible(FRAME_Repick[i], false)
                        call BlzFrameSetVisible(FRAME_SwapSprite[i], false)
                        call BlzFrameSetVisible(FRAME_SwapSprite2[i], false)
                        set FRAME_SwapActive[i] = 0
                        set SwapRequests[i] = -1
                        if TestMode == false then
                            call BlzFrameSetEnable(FRAME_Swap[i], false)
                            call BlzFrameSetVisible(FRAME_Swap[i], false)
                        endif
                    endif
                    if Hero[i] != null and Leave[i] == 0 then
                        if TestMode == false then 
                        if IsInTeam1(i) then
                            call SetUnitPosition(Hero[i], x1, y1)
                        else
                            call SetUnitPosition(Hero[i], x2, y2)
                        endif
                        else
                            call SetUnitPosition(Hero[i], x1, y1)
                        endif
                        if GetUnitTypeId(Hero[i]) == Takeshi_ID then
                            call TakeshiGOff_Start(Hero[i])
                        endif
                        if GetUnitTypeId(Hero[i]) == Milim_ID or GetUnitTypeId(Hero[i]) == Milim2_ID then
                            call MilimGOff_Start(Hero[i])
                        endif
                        call SaveReal(hs, GetHandleId(Hero[i]), SH_WoS_Pick_Init_ZERO_KAI_DMG, 0)
                        if GetUnitTypeId(Hero[i]) == Inori_ID then
                            call SaveInteger(hs, GetHandleId(Hero[i]), SH_WoS_Pick_Init_INORI_E, 0)
                            if inori_frame_pas1[i] != null then
                                if GetLocalPlayer() == Player(i) then
                                    call BlzFrameSetVisible(inori_frame_pas1[i], false)
                                endif
                            endif
                        endif
                        call DestroyFogModifier(PlayerVision[i])
                        set PlayerVision[i] = CreateFogModifierRadius(Player(i), FOG_OF_WAR_VISIBLE, GetUnitX(Hero[i]), GetUnitY(Hero[i]), 1800, true, false)
                        call FogModifierStart(PlayerVision[i])
                        call SelectUnitForPlayerSingle(Hero[i], Player(i))
                    endif
                    set i = i + 1
                endloop
            endif
        else
            if TestMode == false and r_ping > 9 then
                set r_ping = 1
                set i = 0
                loop
                    exitwhen i == 10
                    if Hero[i] != null and Leave[i] == 0 and IsUnitType(Hero[i], UNIT_TYPE_DEAD) == false then
                        call PingMinimapEx(GetUnitX(Hero[i]), GetUnitY(Hero[i]), 5, PC_R[i], PC_G[i], PC_B[i], false)
                    endif
                    set i = i + 1
                endloop
            else
                set r_ping = r_ping + 1
            endif
            if TestMode == false and ((TimeMove < Time_Sukuna and r_train > 59) or (TimeMove >= Time_Sukuna and r_train > 29)) then
                set r_train = 1
                set i = 0
                call TrainStart()
            else
                set r_train = r_train + 1
                // 09.12e: train warning (last 10 s) under the Train kills tab; the spawn above fires at r_train = limit + 1.
                if TestMode == false then
                    if TimeMove < Time_Sukuna then
                        call WOS_TrainWarnTick(61 - R2I(r_train))
                    else
                        call WOS_TrainWarnTick(31 - R2I(r_train))
                    endif
                endif
            endif
            set i = 0
            set k1 = 0
            set k2 = 0
            loop
                exitwhen i == 10
                if Hero[i] != null and Leave[i] == 0 and (CheckCoordsInRect(gg_rct_Arena, GetUnitX(Hero[i]), GetUnitY(Hero[i])) or CheckCoordsInRect(gg_rct_Cage, GetUnitX(Hero[i]), GetUnitY(Hero[i]))) and IsUnitType(Hero[i], UNIT_TYPE_DEAD) == false then
                    if IsInTeam1(i) then
                        set k1 = k1 + 1
                    else
                        set k2 = k2 + 1
                    endif
                endif
                set i = i + 1
            endloop
            if WOS_ForfeitTeam != 0 then
                if WOS_ForfeitTeam == 1 then
                    set Team2Round = Team2Round + 10
                else
                    set Team1Round = Team1Round + 10
                endif
                set k = 1
                set k3 = 0
                loop
                    exitwhen k3 >= 10
                    call SaveSystem_OnRoundEnd(Player(k3), (WOS_ForfeitTeam == 1 and not IsInTeam1(k3)) or (WOS_ForfeitTeam == 2 and IsInTeam1(k3)))
                    set k3 = k3 + 1
                endloop
                set WOS_ForfeitTeam = 0
            else
            if TestMode == true then
                if TestRepickRoundEndPending or TestUnit_PrimaryDefeated() then
                    set k = 1
                endif
            else
                if k2 == 0 and k1 > 0 then
                    set k = 1
                    set Team1Round = Team1Round + 1
                    set k3 = 0
                    loop
                        exitwhen k3 == 10
                        if IsInTeam1(k3) then
                            call SaveSystem_OnRoundEnd(Player(k3), true)
                        else
                            call SaveSystem_OnRoundEnd(Player(k3), false)
                        endif
                        set k3 = k3 + 1
                    endloop
                    call PlayersMsg(GetPlayerColorString(Player(0)) + "Team 1|r win round", 1)
                endif
                if k1 == 0 and k2 > 0 then
                    set k = 1
                    set Team2Round = Team2Round + 1
                    set k3 = 0
                    loop
                        exitwhen k3 == 10
                        if IsInTeam1(k3) then
                            call SaveSystem_OnRoundEnd(Player(k3), false)
                        else
                            call SaveSystem_OnRoundEnd(Player(k3), true)
                        endif
                        set k3 = k3 + 1
                    endloop
                    call PlayersMsg(GetPlayerColorString(Player(1)) + "Team 2|r win round", 1)
                endif
                if k1 == 0 and k2 == 0 then
                    set k = 1
                    call PlayersMsg("|c00FFFFFFDraw|r", 2)
                    set Team2Round = Team2Round + 1
                    set Team1Round = Team1Round + 1
                    set k3 = 0
                    loop
                        exitwhen k3 == 10
                        call SaveSystem_OnRoundEnd(Player(k3), true)
                        set k3 = k3 + 1
                    endloop
                endif
            endif
            endif
            call CheckBotStatsEligibilityAtNineWins()
            if TestMode then
                set TimeMove = TimeMove - 1
            endif
            if not TestMode and TimeMove == Time_Sukuna - 15 then
                call SukunaWarnSpawn()
            endif
            if TimeMove == Time_Sukuna then
                call SukunaEnd()
            endif
            if TimeMove == Time_RoundEnd or k == 1 then
                set TestRepickRoundEndPending = false
                set PrepJustStarted = 1
                set CondArena = 0
                set TimeMove = 1
                if Team1Round >= MaxRounds or Team2Round >= MaxRounds then
                    set i = 0
                    set i2 = 0
                    set END1 = 1
                    loop
                        exitwhen i == 10
                        if GetPlayerSlotState( Player( i ) ) == PLAYER_SLOT_STATE_PLAYING and GetPlayerController( Player( i ) ) == MAP_CONTROL_USER then
                            set i2 = i2 + 1
                        endif
                        set i = i + 1
                    endloop
                    set i = 0
                    // Ограничение относится только к файлу статистики бота.
                    // Личная локальная карьера ниже продолжает сохраняться.
                    call RefreshBotMatchParticipants()
                   // if CanSaveBotMatchStats() then
                        call SaveSystem_BotExportBegin(Team1Round, Team2Round)
                        call SaveSystem_BotExportSetTrainKills(TrainKill)
                   // else
                      //  call PlayersMsg("|cfff4f8fcBot stats not recorded: fewer than 8 players at the 9-win checkpoint (" + I2S(BotStatsPlayersAtNineWins) + ").|r", 10)
                    //endif
                  set i = 0
loop
    exitwhen i == 10
    set FRAME_StatusHeroStringPlayerShowBoolean[i] = true

    if SaveSystem_IsMatchParticipant(i) then
        if Team1Round >= MaxRounds then
            call SaveCareerMatchResult(i, SaveSystem_GetMatchTeam(i) == 1)
        elseif Team2Round >= MaxRounds then
            call SaveCareerMatchResult(i, SaveSystem_GetMatchTeam(i) == 2)
        endif
    endif

    set i = i + 1
endloop
                  set x1 = (GetRectCenterX(gg_rct_Chest) - 500 * Cos(180 * bj_DEGTORAD) + 1150 * Cos(270 * bj_DEGTORAD))
                    set y1 = (GetRectCenterY(gg_rct_Chest) - 500 * Sin(180 * bj_DEGTORAD) + 1150 * Sin(270 * bj_DEGTORAD))
                    if Team1Round >= MaxRounds then
                        call CreateTT_perm(x1, y1, 1050, 50, "|c00FFFC01First team|r |c00FF0303win |r")
                        call PlayerMsg("|cfff4f8fcFirst team|r " + "|c00FF0303win the game|r", 1)
                    elseif Team2Round >= MaxRounds then
                        call CreateTT_perm(x1, y1, 1050, 50, "|c00FFFC01Second team|r |c00FF0303win |r")
                        call PlayerMsg("|cfff4f8fcSecond team|r " + "|c00FF0303win the game|r", 1)
                    endif
                    // Финал: скрываем обычный интерфейс и показываем подробное табло.
                    set i = 0
                    loop
                        exitwhen i == 10
                       // call HideBottomUI(Player(i), true)
                        set i = i + 1
                    endloop
                    call WUI_LockHeroLayer()
                    call WOS_STATS_ShowFinal()
                    call PickChat_FinalShow()
                    // Один последовательный таймер: сначала полностью закрывает
                    // личный сейв, на следующем тике отдельно пишет бот-файл.
                    call SaveSystem_ScheduleDeferredWrites()
                endif
                call DecorRestore()
                // Пораундовый лог (источники урона + сборка) — до сброса бакета Round.
                static if LIBRARY_RoundLog then
                    call RoundLog_Capture(CurrentRound, Team1Round, Team2Round, Team1Round >= MaxRounds or Team2Round >= MaxRounds)
                endif
                static if LIBRARY_DamageStats then
                    static if DAMAGE_STATS_ENABLED then
                        call DamageStatsNextRound()
                    endif
                endif
                set CurrentRound = CurrentRound + 1
                static if LIBRARY_ItemsSpells then
                    call ItemsAnime_RoundEnd()
                endif
                static if LIBRARY_RicardoSpells then
                    call Ricardo_RoundEnd() // метки Vendetta живут до конца раунда
                endif
                static if LIBRARY_AlterSaberSpells then
                    call AlterSaber_RoundEnd() // 08.12b: stored F -> T bonus resets every round
                endif
                static if LIBRARY_HeroUnitPanelStats then
                    call UNITSTAT_CamFollowRoundEnd()
                endif
                set r_ping = 1
                set r_train   = 1
                //call WUI_ThemeText(FRAME_Team1Rounds, "|cffff0000" + I2S(Team1Round) + "/" + I2S(MaxRounds) + "|r")
               // call WUI_ThemeText(FRAME_Team2Rounds, "|c002F63FF" + I2S(Team2Round) + "/" + I2S(MaxRounds) + "|r")
                call WUI_ThemeText(FRAME_RoundCount, "Round: |cfff4f8fc" + I2S(CurrentRound) + "|r")
                set FRAME_RoundCountSec = 0
                set FRAME_RoundCountMin = 0
                call BlzFrameSetEnable(FRAME_ShopItemInventorySlot[6], true)
                call BlzFrameSetEnable(FRAME_ShopItemInventorySlot[7], true)
                call BlzFrameSetVisible(FRAME_ShopItemInventorySlot[6], true)
                call BlzFrameSetVisible(FRAME_ShopItemInventorySlot[7], true)
                set i = 0
                set k2 = 2500
                //set reward = 2500
                set reward = 2000 + CurrentRound * 250
                set GoldReceiveHardCap = GoldReceiveHardCap + GoldReceiveHardCapIncrease
                set LoanSendLimit = LoanSendLimit + LoanSendLimitIncrease
                if reward > 5000 then
                    set reward = 5000
                endif
                set k2 = reward+250
               //set reward = 2500
                //set k2 = 750 + (CurrentRound + 1) * 300
                if k2 > 5000 then
                    set k2 = 5000
                endif
                 /* 
                if (Team2Round - Team1Round) > 4 then
                    set k3 = (Team2Round - Team1Round)
                    if k3 > 8 then
                        set k3 = 9
                    endif
                    set k3 = (k3 - 4) * 10
                    call PlayerMsg(GetPlayerColorString(Player(0)) + "Team 1|r loose too much and gain some help +|c00FFFC01" + I2S(k3) + "|r all stats|r", 10)
                elseif (Team1Round - Team2Round) > 4 then
                    set k3 = (Team1Round - Team2Round)
                    set k3 = (k3 - 4) * 10
                    call PlayerMsg(GetPlayerColorString(Player(1)) + "Team 2|r loose too much and gain some help +|c00FFFC01" + I2S(k3) + "|r all stats|r", 10)
                endif */ 
                loop
                    exitwhen i == 10
                    if Hero[i] != null and Leave[i] == 0 then
                        call SetPlayerState(Player(i), PLAYER_STATE_RESOURCE_LUMBER, k2)
                        if GetUnitTypeId(Hero[i]) == Inori_ID then
                            call SaveInteger(hs, GetHandleId(Hero[i]), SH_WoS_Pick_Init_INORI_E, 0)
                        endif
                        if HasCachedItem(Hero[i],SusanooShield_Item_ID) > 0 then
                        call SetItemCharges(UnitItemInSlot(Hero[i], IsItemInInventory3(Hero[i], SusanooShield_Item_ID)), 0)
                        endif
                        call SetUnitPosition(Hero[i], GetRectCenterX(gg_rct_Pick), GetRectCenterY(gg_rct_Pick))
                        if GetUnitTypeId(Hero[i]) == Erza_ID then
                            call ErzaF_Start(Hero[i])
                        endif
                        if GetUnitTypeId(Hero[i]) == Takeshi_ID then
                            call TakeshiGOff_Start(Hero[i])
                        endif
                        if GetUnitTypeId(Hero[i]) == Milim_ID or GetUnitTypeId(Hero[i]) == Milim2_ID then
                            call MilimGOff_Start(Hero[i])
                        endif
                        call SaveReal(hs, GetHandleId(Hero[i]), SH_WoS_Pick_Init_ZERO_KAI_DMG, 0)
                        static if LIBRARY_WOSGoldTransfer then
                            if END1 == 0 then
                                call AddGold(Player(i), GT_SettleDebts(i, reward), true)
                            else
                                call AddGold(Player(i), reward, true)
                            endif
                        else
                            call AddGold(Player(i), reward, true)
                        endif
                        if GetHeroLevel(Hero[i]) >= 30 then
                            call SetHeroLevel(Hero[i], GetHeroLevel(Hero[i]) + 5, true)
                        else
                            call SetHeroLevel(Hero[i], GetHeroLevel(Hero[i]) + 4, true)
                        endif
                        call SetFly(Hero[i], 0)
                        if IsUnitType(Hero[i], UNIT_TYPE_DEAD) then
                            call ReviveHero(Hero[i], GetUnitX(Hero[i]), GetUnitY(Hero[i]), true)

                        endif
                        call SetScale(Hero[i],1)
                        call SaveReal(hs, GetHandleId(Hero[i]), SH_WoS_Pick_Init_TMULT,1)
                        call SaveReal(hs, GetHandleId(Hero[i]), SH_WoS_Pick_Init_FMULT,1)
                         /* 
                        if i < 5 then
                            set k3 = Team2Round - Team1Round
                        else
                            set k3 = Team1Round - Team2Round
                        endif
                        if k3 > 4 then
                            call UnitAddAbility(Hero[i], ComebackStat1)
                        else
                            call UnitRemoveAbility(Hero[i], ComebackStat1)
                        endif
                        if k3 > 5 then
                            call UnitAddAbility(Hero[i], ComebackStat2)
                        else
                            call UnitRemoveAbility(Hero[i], ComebackStat2)
                        endif
                        if k3 > 6 then
                            call UnitAddAbility(Hero[i], ComebackStat3)
                        else
                            call UnitRemoveAbility(Hero[i], ComebackStat3)
                        endif
                        if k3 > 7 then
                            call UnitAddAbility(Hero[i], ComebackStat4)
                        else
                            call UnitRemoveAbility(Hero[i], ComebackStat4)
                        endif
                        if k3 > 8 then
                            call UnitAddAbility(Hero[i], ComebackStat5)
                        else
                            call UnitRemoveAbility(Hero[i], ComebackStat5)
                        endif */ 
                        
                        call SelectUnitForPlayerSingle(Hero[i], Player(i))
                        call PanCameraToTimedForPlayer(Player(i), GetRectCenterX(gg_rct_Pick), GetRectCenterY(gg_rct_Pick), 0.25)
                    endif
                    set i = i + 1
                endloop
                // 01.12: once on arrival at the base — force unpause, invulnerability off, debuffs off.
                call KM_BaseResetAllLater()
                set TransferClearMax = true
            endif
        endif
    else
        set END2 = END2 + 1
        if END2 == 20 then
            if Team1Round >= MaxRounds then
                set i = 0
                set i2 = 0
                loop
                    exitwhen i == 10
                    if IsInTeam1(i) then
                        call StartSoundForPlayerBJ(Player(i), gg_snd_Win)
                        call CustomVictoryBJ(Player(i), true, true)
                    else
                        call StartSoundForPlayerBJ(Player(i), gg_snd_Loose)
                        call CustomDefeatBJ(Player(i), "GG")
                    endif
                    set i = i + 1
                endloop
            elseif Team2Round >= MaxRounds then
                set i = 0
                set i2 = 0
                loop
                    exitwhen i == 10
                    if IsInTeam1(i) then
                        call StartSoundForPlayerBJ(Player(i), gg_snd_Loose)
                        call CustomDefeatBJ(Player(i), "GG")
                    else
                        call StartSoundForPlayerBJ(Player(i), gg_snd_Win)
                        call CustomVictoryBJ(Player(i), true, true)
                    endif
                    set i = i + 1
                endloop
            endif
        endif
    endif
    set t = null
endfunction


// Chat builds frames in its own timer thread, never on the round clock.
function PickChat_Start takes nothing returns nothing
    call DestroyTimer(GetExpiredTimer())
    call PickChat_Sync(RandomAllPlayers == 0 or PickChat_Final)
endfunction

function initmapstart takes nothing returns nothing
    local integer i = 0 // 0 - Р В РЎвЂќР РЋР вЂљР В Р’В°Р РЋР С“Р В Р вЂ¦Р РЋРІР‚в„–Р В РІвЂћвЂ“ Р В РЎвЂР В РЎвЂ“Р РЋР вЂљР В РЎвЂўР В РЎвЂќ
    local integer i2 = 0
    // Reuse the mode's one-shot timer. Arm it before any optional UI work.
    set IntroStart1 = GetExpiredTimer()
    call TimerStart(IntroStart1, 1.0, true, function PrepareStart)
    set TestRepickRoundEndAction = function PrepareStart
    call TimerStart(CreateTimer(), 0.25, false, function PickChat_Start)
    loop
        exitwhen i == bj_MAX_PLAYERS
        if IsActivePlayerSlot(i) then
            set PlayerCountValue = PlayerCountValue + 1
            call AddGold(Player(i), 2500, true)
        endif
        call SetCameraFieldForPlayer(Player(i), CAMERA_FIELD_TARGET_DISTANCE, BaseCam, 0)
        if IsActiveObserverSlot(i) then
            call PanCameraToTimedForPlayer(Player(i), GetRectCenterX(gg_rct_Base), GetRectCenterY(gg_rct_Base), 0)
        endif
        set i = i + 1
    endloop
   // call InitAllyCDTimer()
    set i = 0
    loop
        exitwhen i == bj_MAX_PLAYERS
        call BlzTriggerRegisterPlayerKeyEvent( gg_trg_ButtonPressed, Player(i), OSKEY_R, 0, false )
        call BlzTriggerRegisterPlayerKeyEvent( gg_trg_ButtonPressed, Player(i), OSKEY_T, 0, false )
        call BlzTriggerRegisterPlayerKeyEvent( gg_trg_ButtonPressed, Player(i), OSKEY_F, 0, false )
        call BlzTriggerRegisterPlayerKeyEvent( gg_trg_ButtonPressed, Player(i), OSKEY_K, 0, false )
        call BlzTriggerRegisterPlayerKeyEvent( gg_trg_ButtonPressed, Player(i), OSKEY_S, 0, true )
        call BlzTriggerRegisterPlayerKeyEvent( gg_trg_ButtonPressed, Player(i), OSKEY_S, 0, false )
        // F1 has no ButtonPressed branch: no extra synced event on hero select.
        // F3 / F4 are rebindable hotkeys of the statistics window (Scoreboard.j).
        call BlzTriggerRegisterPlayerKeyEvent( gg_trg_ButtonPressed, Player(i), OSKEY_B, 0, false )
        call BlzTriggerRegisterPlayerKeyEvent( gg_trg_ButtonPressed, Player(i), OSKEY_TAB, 0, false )
        call BlzTriggerRegisterPlayerKeyEvent( gg_trg_ButtonPressed, Player(i), OSKEY_0, 0, false )
        call BlzTriggerRegisterPlayerKeyEvent( gg_trg_ButtonPressed, Player(i), OSKEY_I, 0, false )
        call BlzTriggerRegisterPlayerKeyEvent( gg_trg_ButtonPressed, Player(i), OSKEY_1, 2, false )
        call BlzTriggerRegisterPlayerKeyEvent( gg_trg_ButtonPressed, Player(i), OSKEY_2, 2, false )
        call BlzTriggerRegisterPlayerKeyEvent( gg_trg_ButtonPressed, Player(i), OSKEY_3, 2, false )
        call BlzTriggerRegisterPlayerKeyEvent( gg_trg_ButtonPressed, Player(i), OSKEY_4, 2, false )
        call BlzTriggerRegisterPlayerKeyEvent( gg_trg_ButtonPressed, Player(i), OSKEY_5, 2, false )
        call BlzTriggerRegisterPlayerKeyEvent( gg_trg_ButtonPressed, Player(i), OSKEY_6, 2, false )
        call BlzTriggerRegisterPlayerKeyEvent( gg_trg_ButtonPressed_ESC, Player(i), OSKEY_ESCAPE, 0, true )
        call BlzTriggerRegisterPlayerKeyEvent( gg_trg_ButtonUnPressed_ESC, Player(i), OSKEY_ESCAPE, 0, false )
        set i = i + 1
    endloop
    //call MyHeroIdInit()
    call InitTrig_UI()
    call CreateStatusHeroUI()
    set i = 10
    loop
        exitwhen i >= 15
        if IsActiveObserverSlot(i) then
            set PlayerFrameCurrentPage_ID[i] = 1
            call ReloadHeroPage(1, Player(i))
        endif
        set i = i + 1
    endloop
    //set Hero[6] =  CreateUnit(Player(6),'Hpal',GetRectCenterX(gg_rct_Arena),GetRectCenterY(gg_rct_Arena),1)
endfunction
function RemoveHashTag takes string s returns string
    local integer i = 0
    local integer len = StringLength(s)
    loop
        exitwhen i >= len
        if SubString(s, i, i + 1) == "#" then
            // Р В Р вЂ Р В РЎвЂўР В Р’В·Р В Р вЂ Р РЋР вЂљР В Р’В°Р РЋРІР‚В°Р В Р’В°Р В Р’ВµР В РЎВ Р РЋР С“Р РЋРІР‚С™Р РЋР вЂљР В РЎвЂўР В РЎвЂќР РЋРЎвЂњ Р В РІР‚СњР В РЎвЂє #
            return SubString(s, 0, i)
        endif
        set i = i + 1
    endloop
    return s
endfunction

// Unique implementation name avoids colliding with an older INITSS trigger
// that may still contain SetupObserverHpBarDiplomacy inside the map.
function ApplyObserverHpBarDiplomacy takes nothing returns nothing
    local integer observerPid = 10
    local integer gamePid
    local boolean teamOne
    local boolean pickedTeamsReady

    // В обычной игре команды совпадают с исходными слотами. В Player Pick
    // FullTeam1/FullTeam2 уже содержат фактически собранные составы.
    set pickedTeamsReady = CaptainMode == true and FullTeam1Size > 0 and FullTeam2Size > 0

    loop
        exitwhen observerPid >= 15
        set gamePid = 0
        loop
            exitwhen gamePid >= 10
            if pickedTeamsReady then
                set teamOne = IsInTeam1(gamePid)
            else
                set teamOne = gamePid < 5
            endif

            call SetPlayerAlliance(Player(observerPid), Player(gamePid), ALLIANCE_PASSIVE, teamOne)
            call SetPlayerAlliance(Player(gamePid), Player(observerPid), ALLIANCE_PASSIVE, false)

            call SetPlayerAlliance(Player(observerPid), Player(gamePid), ALLIANCE_HELP_REQUEST, false)
            call SetPlayerAlliance(Player(gamePid), Player(observerPid), ALLIANCE_HELP_REQUEST, false)
            call SetPlayerAlliance(Player(observerPid), Player(gamePid), ALLIANCE_HELP_RESPONSE, false)
            call SetPlayerAlliance(Player(gamePid), Player(observerPid), ALLIANCE_HELP_RESPONSE, false)
            call SetPlayerAlliance(Player(observerPid), Player(gamePid), ALLIANCE_SHARED_XP, false)
            call SetPlayerAlliance(Player(gamePid), Player(observerPid), ALLIANCE_SHARED_XP, false)
            call SetPlayerAlliance(Player(observerPid), Player(gamePid), ALLIANCE_SHARED_SPELLS, false)
            call SetPlayerAlliance(Player(gamePid), Player(observerPid), ALLIANCE_SHARED_SPELLS, false)
            call SetPlayerAlliance(Player(observerPid), Player(gamePid), ALLIANCE_SHARED_CONTROL, false)
            call SetPlayerAlliance(Player(gamePid), Player(observerPid), ALLIANCE_SHARED_CONTROL, false)
            call SetPlayerAlliance(Player(observerPid), Player(gamePid), ALLIANCE_SHARED_ADVANCED_CONTROL, false)
            call SetPlayerAlliance(Player(gamePid), Player(observerPid), ALLIANCE_SHARED_ADVANCED_CONTROL, false)
            call SetPlayerAlliance(Player(observerPid), Player(gamePid), ALLIANCE_SHARED_VISION, false)
            call SetPlayerAlliance(Player(gamePid), Player(observerPid), ALLIANCE_SHARED_VISION, false)

            set gamePid = gamePid + 1
        endloop
        set observerPid = observerPid + 1
    endloop
endfunction

// Restore the two normal gameplay sides without touching dedicated observer
// slots.  This is deliberately called before either Captain/Player Pick mode
// can replace the sides with its drafted FullTeam arrays.
function SetupDefaultGameplayDiplomacy takes nothing returns nothing
    local integer pid = 0
    local integer other = 0
    local boolean sameTeam

    loop
        exitwhen pid >= 10
        set other = 0
        loop
            exitwhen other >= 10
            if pid != other then
                set sameTeam = (pid < 5 and other < 5) or (pid >= 5 and other >= 5)
                call SetPlayerAllianceStateBJ(Player(pid), Player(other), bj_ALLIANCE_UNALLIED)
                if sameTeam then
                    call SetPlayerAllianceStateBJ(Player(pid), Player(other), bj_ALLIANCE_ALLIED_VISION)
                endif
            endif
            set other = other + 1
        endloop
        set pid = pid + 1
    endloop
endfunction

function Map_Start takes nothing returns nothing
    local integer i = 0
    local integer k = 0
    set PlayerColor[0] = "|cffff0303"
    set PlayerColor[1] = "|cff0042ff"
    set PlayerColor[2] = "|cff1be7ba"
    set PlayerColor[3] = "|cff550081"
    set PlayerColor[4] = "|cfffefc00"
    set PlayerColor[5] = "|cfffe890d"
    set PlayerColor[6] = "|cff21bf00"
    set PlayerColor[7] = "|cffe45caf"
    set PlayerColor[8] = "|cff939596"
    set PlayerColor[9] = "|cff7ebff1"
    if TestMode == true then 
      //  call FogModifierStart(CreateFogModifierRect(Player(1), FOG_OF_WAR_VISIBLE, gg_rct_Arena, true, false))
      //  call FogModifierStart(CreateFogModifierRect(Player(6), FOG_OF_WAR_VISIBLE, gg_rct_Arena, true, false))
    endif    
           
                
    call TriggerAddAction(Frame_clickKyoraku, function KyorakuFrameClick)
    loop
        exitwhen i == bj_MAX_PLAYERS
        set FRAME_SwapActive[i] = 0
        set EffectActive[i] = false
        call FogModifierStart(CreateFogModifierRect(Player(i), FOG_OF_WAR_VISIBLE, gg_rct_Base, true, false))
        call FogModifierStart(CreateFogModifierRect(Player(i), FOG_OF_WAR_VISIBLE, gg_rct_Cage, true, false))
        call FogModifierStart(CreateFogModifierRect(Player(i), FOG_OF_WAR_VISIBLE, gg_rct_Metro, true, false))
        if IsObserverSlot(i) then
            // Dedicated observers always see the complete playable map.
            call FogModifierStart(CreateFogModifierRect(Player(i), FOG_OF_WAR_VISIBLE, bj_mapInitialPlayableArea, true, false))
            // They are deliberately outside both gameplay teams: no resource
            // transfer, shared control, shared spells or alliance interaction.
            set k = 0
            loop
                exitwhen k == 10
                call SetPlayerAlliance(Player(i), Player(k), ALLIANCE_PASSIVE, false)
                call SetPlayerAlliance(Player(k), Player(i), ALLIANCE_PASSIVE, false)
                call SetPlayerAlliance(Player(i), Player(k), ALLIANCE_HELP_REQUEST, false)
                call SetPlayerAlliance(Player(k), Player(i), ALLIANCE_HELP_REQUEST, false)
                call SetPlayerAlliance(Player(i), Player(k), ALLIANCE_HELP_RESPONSE, false)
                call SetPlayerAlliance(Player(k), Player(i), ALLIANCE_HELP_RESPONSE, false)
                call SetPlayerAlliance(Player(i), Player(k), ALLIANCE_SHARED_XP, false)
                call SetPlayerAlliance(Player(k), Player(i), ALLIANCE_SHARED_XP, false)
                call SetPlayerAlliance(Player(i), Player(k), ALLIANCE_SHARED_SPELLS, false)
                call SetPlayerAlliance(Player(k), Player(i), ALLIANCE_SHARED_SPELLS, false)
                call SetPlayerAlliance(Player(i), Player(k), ALLIANCE_SHARED_VISION, false)
                call SetPlayerAlliance(Player(k), Player(i), ALLIANCE_SHARED_VISION, false)
                call SetPlayerAlliance(Player(i), Player(k), ALLIANCE_SHARED_CONTROL, false)
                call SetPlayerAlliance(Player(k), Player(i), ALLIANCE_SHARED_CONTROL, false)
                call SetPlayerAlliance(Player(i), Player(k), ALLIANCE_SHARED_ADVANCED_CONTROL, false)
                call SetPlayerAlliance(Player(k), Player(i), ALLIANCE_SHARED_ADVANCED_CONTROL, false)
                set k = k + 1
            endloop
        endif
        set FramePlayerFirstNameBase[i] = GetPlayerName(Player(i))
        if IsGamePlayerSlot(i) then
            call SaveSystem_SetIdentity(Player(i), FramePlayerFirstNameBase[i])
            if SaveSystem_IsGreatestSponsor(i) then
                call DisplayTimedTextToPlayer(Player(i), 0.0, 0.0, 14.0, "|cffffd36bGreatest Sponsor|r\nThank you for supporting War of Souls 2. You have my deepest respect and gratitude. As one of our Greatest Sponsors, you have permanent priority picks, hero ban protection, and access to every UI style.")
            elseif SaveSystem_HasInstantUI(i) then
                call DisplayTimedTextToPlayer(Player(i), 0.0, 0.0, 14.0, "|cffffd36bVIP|r\nThank you for supporting War of Souls 2! Every UI style (UI 2 Winter included) is unlocked for you right away.")
            elseif SaveSystem_IsUIVip(i) then
                call DisplayTimedTextToPlayer(Player(i), 0.0, 0.0, 14.0, "|cffffd36bVIP / Hero buyer|r\nThank you for supporting War of Souls 2! Your matches count |cffffd36bx2|r toward unlocking UI 2 Winter (" + I2S(WOS_UI_WINTER_MATCHES) + " matches). Open the UI tab to see your progress.")
            endif
        endif

        call SetPlayerName(Player(i), RemoveHashTag(GetPlayerName(Player(i))))
        set FramePlayerFirstName[i] = GetPlayerName(Player(i))
        if VIPCheckLvl3(FramePlayerFirstName[i]) then
    call CustomChat_SetPlayerAccessLevel(Player(i), 3)
elseif VIPCheckLvl2(FramePlayerFirstName[i]) then
    call CustomChat_SetPlayerAccessLevel(Player(i), 2)
elseif VIPCheckLvl1(FramePlayerFirstName[i]) then
    call CustomChat_SetPlayerAccessLevel(Player(i), 1)
else
    call CustomChat_SetPlayerAccessLevel(Player(i), 0)
endif
        call HideBottomUI(Player(i), true)
        set PlayerShopButton[i] = OSKEY_TAB
        if TestMode == true and i < 10 then
            call AddGold(Player(i), 98750, true)
        endif
        set i = i + 1
    endloop

    // Map_Start resets observer diplomacy above. Reapply the asymmetric
    // relation here so observers get green HP bars for team 1 and red HP
    // bars for team 2 without shared vision, control, XP or spells.
    call SetupDefaultGameplayDiplomacy()
    call ApplyObserverHpBarDiplomacy()

    set i = 0
    loop
        exitwhen i == 10
        set SwapRequests[i] = -1
        if i < 10 then
            if VIPCheckLvl3(FramePlayerFirstName[i]) then
                if FramePlayerFirstName[i] == "Uriska" then
                    call SetPlayerName(Player(i), FramePlayerFirstName[i] + "|cffe45caf[VIP]|r")
                elseif FramePlayerFirstName[i] == "Zesu" then
                    call SetPlayerName(Player(i), FramePlayerFirstName[i] + "|c009428FF[VIP]|r")
                else
                    call SetPlayerName(Player(i), FramePlayerFirstName[i] + "|c00FFFF00[VIP]|r") // 06.12: yellow restored (theme pass made it near-white)
                endif
            endif
        endif
        set i = i + 1
    endloop
    // Replace the pick preview with the actual gameplay minimap terrain.
    call BlzChangeMinimapTerrainTex("war3mapImported\\war3mapMapTrue.blp")
    call WUI_FitMinimap()
    // Per-player base/arena camera bounds are maintained by CamSetup.
// 0 Red
    // Own threads (normally already done 1 sec into the game): the mode
    // click thread also opens the pick and must stay under the op limit.
    call Emoji_Init()
    call SaveSystem_Init()
    call SaveSystem_RegisterChat()
    
    
    set PC_R[0] = 255
    set PC_G[0] = 0
    set PC_B[0] = 0
    // 1 Blue
    set PC_R[1] = 0
    set PC_G[1] = 0
    set PC_B[1] = 255
    // 2 Teal
    set PC_R[2] = 0
    set PC_G[2] = 255
    set PC_B[2] = 255
    // 3 Purple
    set PC_R[3] = 128
    set PC_G[3] = 0
    set PC_B[3] = 128
    // 4 Yellow
    set PC_R[4] = 255
    set PC_G[4] = 255
    set PC_B[4] = 0
    // 5 Orange
    set PC_R[5] = 255
    set PC_G[5] = 128
    set PC_B[5] = 0
    // 6 Green
    set PC_R[6] = 0
    set PC_G[6] = 255
    set PC_B[6] = 0
    // 7 Pink
    set PC_R[7] = 255
    set PC_G[7] = 0
    set PC_B[7] = 255
    // 8 Gray
    set PC_R[8] = 128
    set PC_G[8] = 128
    set PC_B[8] = 128
    // 9 Light Blue
    set PC_R[9] = 0
    set PC_G[9] = 191
    set PC_B[9] = 255
    // 10 Dark Green
    set PC_R[10] = 0
    set PC_G[10] = 128
    set PC_B[10] = 0
    call TimerStart(CreateTimer(), 0.1, false, function initmapstart)
endfunction


//Code indented using The_Witcher's Script language Aligner
//Download the newest version and report bugs at www.hiveworkshop.com
