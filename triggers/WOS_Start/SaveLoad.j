library AAINIT initializer SaveSystem_EarlyInit requires WOS2BotCodec, WOSUI, LocalMp3Player, MultiSelectUI

//==============================================================================
// WOS2 LOCAL-ONLY SAVE
//
// Safety model:
// - the owner's profile is read once by a shared startup timer;
// - opening Career is an idempotent fallback if startup has not run yet;
// - career data is never sent between players; only the owner's own UI
//   settings file (hotkeys, camera, track, shop action modes) is synced once, so
//   every client registers the same restored key events;
// - match end adds to the cached profile and overwrites the same owner file;
// - career values never feed gameplay; settings apply only through agreed UI sync;
// - the match export is built only from already synchronized current-match state;
// - the old WOS2_v1/WOS2_v3/VIP files are never opened or overwritten.
//==============================================================================
private function IsGamePlayerSlot takes integer pid returns boolean
    return pid >= 0 and pid < 10
endfunction
private function IsObserverSlot takes integer pid returns boolean
    return pid >= 10 and pid <= 14
endfunction
private function IsActivePlayerSlot takes integer pid returns boolean
    return IsGamePlayerSlot(pid) and GetPlayerSlotState(Player(pid)) == PLAYER_SLOT_STATE_PLAYING and GetPlayerController(Player(pid)) == MAP_CONTROL_USER
endfunction
private function IsActiveObserverSlot takes integer pid returns boolean
    return IsObserverSlot(pid) and GetPlayerSlotState(Player(pid)) == PLAYER_SLOT_STATE_PLAYING and GetPlayerController(Player(pid)) == MAP_CONTROL_USER
endfunction
globals
    // Visual tooltip carrier. Saved files never call a map function while
    // Preloader runs; the returned buffer is parsed by the map afterwards.
    constant integer SAVE_ABILITY = 'ANdc'
    constant string  SAVE_LOCAL_FORMAT = "WOS2L5|"
    constant string  SAVE_LOCAL_VERSION = "V,6|"
    constant string  SAVE_LOCAL_EMPTY = "WOS2L5_EMPTY"
    constant string  SAVE_FOLDER = "save\\"
    constant string  SAVE_LOCAL_PREFIX = "WOS2_local4_"
    constant string  SAVE_BOT_PREFIX = "WOS2_bot_match_"
    constant integer SAVE_BOT_MAX_PLAYERS = 10
    constant integer SAVE_BOT_MAX_ITEMS = 60
    constant integer SAVE_MAX_IGNORED_ITEMS = 128
    constant integer SAVE_LOCAL_MAX_HEROES = 48
    constant integer SAVE_LOCAL_MAX_ITEMS = 240

    // These identities come only from the current synchronized lobby state.
    // No value from disk is ever copied into them.
    string array ss_Identity
    integer array ss_IdentityKeyA
    integer array ss_IdentityKeyB
    string array ss_Nickname
    integer array ss_LegacyKeyA
    integer array ss_LegacyKeyB
    boolean ss_LocalImportLegacyKeys = false

    // Независимый снимок WOSApp: только локальный интерфейс, без влияния на матч.
    boolean ss_AppLoaded = false
    boolean ss_AppInvalid = false
    boolean ss_AppHeader = false
    boolean ss_AppFooter = false
    integer ss_AppGames = 0
    integer ss_AppWins = 0
    integer ss_AppHeroCount = 0
    integer ss_AppRecordCount = 0
    integer array ss_AppHeroId
    integer array ss_AppHeroGames
    integer array ss_AppHeroWins
    integer array ss_AppCarrier
    string array ss_AppOriginalTooltip

    // Deliberately divergent LOCAL scalars. They may only be consumed by local
    // file output, local text or local frame rendering.
    integer ss_LocalOwnerPid = -1
    integer ss_LocalGames = 0
    integer ss_LocalWins = 0
    integer ss_LocalTrainDeaths = 0
    private integer ss_AppTrainDeaths = -1
    constant integer WOS_UI_WINTER_MATCHES = 50
    private constant integer WOS_UI_NOTICE_REVISION = 1
    private constant string WOS_UI_PROFILE_PREFIX = "WOS2UI2|"
    private string ss_UIProfilePath = null
    private constant string WOS_UI_NOTICE_FILE = "Wos2\\ui-notice-1.txt"
    private boolean ss_UIVisitRecorded = false
    private boolean array ss_UIWinterMatchEligible
    private boolean ss_UIWinterResultHandled = false
    private integer ss_UINoticeSeen = 0
    private integer ss_UISeasonGames = 0
    // 09.12e: second carrier ('Aroc') of the last small profile read (UI profile: achievements).
    private string ss_SmallProfileExtra = ""
    private boolean ss_UIWinterNoticeSeen = false
    private boolean ss_UIWinterSelected = false
    private framehandle ss_UIVisitBadge = null
    private framehandle ss_UIUnlockBadge = null
    private framehandle ss_UIStylesBadge = null
    private framehandle ss_UIWinterButton = null
    private framehandle ss_UIGoldStatus = null
    private framehandle ss_UIWinterStatus = null
    boolean ss_LocalResultPending = false
    boolean ss_LocalPendingWin = false
    boolean ss_LocalLoadFinished = false
    boolean ss_LocalHeaderLoaded = false
    boolean ss_LocalFooterLoaded = false
    boolean ss_LocalFooterRequired = false
    boolean ss_LocalLoadFailed = false
    boolean ss_LocalImportZeroKeys = false
    boolean ss_LocalLegacyImported = false
    boolean ss_LocalSaveWritten = false
    integer ss_LocalLoadedRecordCount = 0
    integer ss_LocalRejectedRecordCount = 0
    integer ss_LocalSavedRecordCount = 0

    // Sparse profile of this computer's owner only. These arrays intentionally
    // differ between clients and are never read by gameplay code.
    integer ss_LocalHeroCount = 0
    integer array ss_LocalHeroId
    integer array ss_LocalHeroGames
    integer array ss_LocalHeroWins
    integer array ss_LocalHeroRoundWins
    integer array ss_LocalHeroRoundLosses
    integer array ss_LocalHeroCombatGames
    integer array ss_LocalHeroTotalKills
    integer array ss_LocalHeroTotalDeaths
    integer array ss_LocalHeroBestKills
    integer array ss_LocalHeroBestDeaths
    integer array ss_LocalHeroBestKd100
    integer array ss_LocalLastBuild

    integer ss_LocalItemCount = 0
    integer array ss_LocalItemHeroId
    integer array ss_LocalItemId
    integer array ss_LocalItemFinalGames
    integer array ss_LocalItemFinalWins
    integer array ss_LocalItemUsedGames
    integer array ss_LocalItemUsedWins
    integer array ss_LocalRankScratch
    integer ss_LocalPayloadPos = 0

    // Small current-match accumulator. It stores only the local owner's result
    // until the final disk phase; nothing here comes from another save file.
    integer ss_LocalMatchHeroId = 0
    integer ss_LocalMatchKills = 0
    integer ss_LocalMatchDeaths = 0
    integer ss_LocalMatchRoundWins = 0
    integer ss_LocalMatchRoundLosses = 0
    integer array ss_LocalMatchBuild

    // Synchronized current-match registry. Unlike the local career cache,
    // every client has the same values here. It keeps participants after
    // PLAYER_SLOT_STATE_PLAYING becomes false, so the final bot export can
    // still contain players who left the match.
    boolean array ss_MatchParticipant
    boolean array ss_MatchLeft
    integer array ss_MatchLobbySlot
    integer array ss_MatchTeam
    integer array ss_MatchTeamSlot
    integer array ss_MatchVisualSlot
    string array ss_MatchStableName
    unit array ss_MatchHero
    integer array ss_MatchHeroId
    integer array ss_MatchRoundsPlayed
    integer array ss_MatchRoundWins
    integer array ss_MatchRoundLosses
    integer array ss_MatchItemId
    integer array ss_MatchKills
    integer array ss_MatchDeaths
    integer array ss_MatchTrainDeaths
    integer array ss_MatchDamagePhys
    integer array ss_MatchDamageMagic
    integer array ss_MatchHealing
    integer array ss_MatchTakenPhys
    integer array ss_MatchTakenMagic
    boolean array ss_MatchWin
    boolean ss_MatchTeamsReorganized = false
    trigger ss_MatchLeaveTrigger = null

    // Current-match export. These values are filled synchronously from the
    // current game only. They contain no loaded profile information.
    string ss_BotMatchId = ""
    boolean ss_BotExportStarted = false
    boolean ss_BotExportWritten = false
    integer ss_BotTeam1Rounds = 0
    integer ss_BotTeam2Rounds = 0
    integer ss_BotTrainKills = 0
    integer ss_BotPlayerCount = 0
    string array ss_BotPlayerLine
    string array ss_BotStatsLine
    string array ss_BotItemsLine
    integer ss_BotItemCount = 0
    integer array ss_BotItemId
    integer array ss_BotItemGames
    integer array ss_BotItemWins
    timer ss_BotWriteTimer = null
    integer ss_BotWritePhase = 0
    integer ss_BotWritePlayerIndex = 0
    integer ss_BotWritePlayerPart = 0
    integer ss_BotWriteItemIndex = 0
    string array ss_BotSealedLine
    integer ss_BotSealedCount = 0
    string ss_BotSealedHeader = ""

    integer ss_IgnoredItemCount = 0
    integer array ss_IgnoredItem

    timer ss_DeferredSaveTimer = null
    timer ss_StartupLoadTimer = null
    integer ss_DeferredSavePhase = 0
    boolean ss_Initialized = false
    trigger ss_ChatTrigger = null
    // Checkpoint 27b: UI settings beside the local4 career (own file, so the
    // career parser never sees an unknown record type).
    constant string  SAVE_SETTINGS_PREFIX = "WOS2_local4set_"
    constant string  SAVE_SETTINGS_FORMAT = "WOS2S1|"
    constant string  SAVE_SETTINGS_EMPTY = "WOS2S1_EMPTY"
    constant string  SAVE_SETTINGS_SYNC = "WOS2SET"
    trigger ss_SettingsSync = null
    timer ss_SettingsLoadTimer = null
    boolean ss_SettingsWritten = false
    // Local file-read guard: automatic finish must not replace an unread profile.
    boolean ss_SettingsReadReady = false
    string ss_SettingsLastPacket = ""
    // Career parsing runs in chunks of fresh threads (operation limit).
    constant integer SAVE_PARSE_CHUNK = 160
    trigger ss_ParseTrigger = null
    string ss_ParseBuffer = ""
    integer ss_ParseIndex = 0
    integer ss_ParseStart = 0
    integer ss_ParseLength = 0
endglobals

//==============================================================================
// LOCAL OWNER CAREER: OVERALL, HEROES AND ITEMS
//==============================================================================

function SaveSystem_PositiveModulo takes integer value, integer base returns integer
    local integer result = ModuloInteger(value, base)
    if result < 0 then
        set result = result + base
    endif
    return result
endfunction

// Одинаковый ник использует один профиль: цвета, VIP и BattleTag не входят в ключ.
function SaveSystem_NormalizeNickname takes string value returns string
    local string result = ""
    local string character
    local integer index = 0
    local integer length = StringLength(value)
    loop
        exitwhen index >= length
        set character = SubString(value, index, index + 1)
        if character == "#" then
            set index = length
        elseif SubString(value, index, index + 2) == "|c" or SubString(value, index, index + 2) == "|C" then
            set index = index + 10
        elseif SubString(value, index, index + 2) == "|r" or SubString(value, index, index + 2) == "|R" then
            set index = index + 2
        else
            set result = result + character
            set index = index + 1
        endif
    endloop
    loop
        exitwhen StringLength(result) == 0 or SubString(result, 0, 1) != " "
        set result = SubString(result, 1, StringLength(result))
    endloop
    loop
        exitwhen StringLength(result) == 0 or SubString(result, StringLength(result) - 1, StringLength(result)) != " "
        set result = SubString(result, 0, StringLength(result) - 1)
    endloop
    set result = StringCase(result, false)
    if StringLength(result) >= 5 and SubString(result, StringLength(result) - 5, StringLength(result)) == "[vip]" then
        set result = SubString(result, 0, StringLength(result) - 5)
    endif
    loop
        exitwhen StringLength(result) == 0 or SubString(result, StringLength(result) - 1, StringLength(result)) != " "
        set result = SubString(result, 0, StringLength(result) - 1)
    endloop
    return result
endfunction

function SaveSystem_EnsureIdentity takes integer pid returns nothing
    local string stableName
    if pid < 0 or pid >= 16 then
        return
    endif
    if ss_Identity[pid] == null or ss_Identity[pid] == "" then
        set stableName = GetPlayerName(Player(pid))
        if stableName == null or stableName == "" then
            set stableName = "Player" + I2S(pid)
        endif
        set ss_Identity[pid] = stableName
    endif
    if ss_Nickname[pid] == null or ss_Nickname[pid] == "" then
        set ss_Nickname[pid] = SaveSystem_NormalizeNickname(ss_Identity[pid])
        if ss_Nickname[pid] == "" then
            set ss_Nickname[pid] = "player" + I2S(pid)
        endif
        set ss_LegacyKeyA[pid] = StringHash("WOS2:LOCAL4:A:" + ss_Identity[pid])
        set ss_LegacyKeyB[pid] = StringHash("WOS2:LOCAL4:B:" + ss_Identity[pid])
        if ss_LegacyKeyA[pid] == 0 then
            set ss_LegacyKeyA[pid] = 19001
        endif
        if ss_LegacyKeyB[pid] == 0 then
            set ss_LegacyKeyB[pid] = 29001
        endif
    endif
    if ss_IdentityKeyA[pid] == 0 then
        set ss_IdentityKeyA[pid] = StringHash("WOS2:LOCAL4:A:" + ss_Nickname[pid])
        if ss_IdentityKeyA[pid] == 0 then
            set ss_IdentityKeyA[pid] = 19001
        endif
    endif
    if ss_IdentityKeyB[pid] == 0 then
        set ss_IdentityKeyB[pid] = StringHash("WOS2:LOCAL4:B:" + ss_Nickname[pid])
        if ss_IdentityKeyB[pid] == 0 then
            set ss_IdentityKeyB[pid] = 29001
        endif
    endif
endfunction

function SaveSystem_IsGreatestSponsor takes integer pid returns boolean
    local string name
    if pid < 0 or pid >= 10 then
        return false
    endif
    set name = ss_Nickname[pid]
    if name == null or name == "" then
        set name = SaveSystem_NormalizeNickname(GetPlayerName(Player(pid)))
    endif
    return name == "uriska" or name == "thundergear" or name == "zesu" or name == "soul" // 08.12: Soul - Greatest Sponsor
endfunction

// 04.12: normalized nickname (lower case, no #tag/colors/[VIP]) of pid.
private function SaveSystem_NickOf takes integer pid returns string
    local string name
    if pid < 0 or pid >= 10 then
        return ""
    endif
    set name = ss_Nickname[pid]
    if name == null or name == "" then
        set name = SaveSystem_NormalizeNickname(GetPlayerName(Player(pid)))
    endif
    return name
endfunction

// 04.12: VIP nicknames (VIPCheckLvl3 in Systems1) and hero buyers (WOS_HasBoughtPick in
// WoS_Pick_Init; Ricardo-only buyers are NOT buyers) - UI season matches count x2. Read-only copy of those lists.
function SaveSystem_IsUIVip takes integer pid returns boolean
    local string name = SaveSystem_NickOf(pid)
    if name == "thundergear" or name == "zesu" or name == "maseter" or name == "uriska" or name == "dspk" or name == "hansel" or name == "soul" then
        return true
    endif
    return name == "mato" or name == "head" or name == "luxun" or name == "soldierpl" or name == "soldierspl" or name == "chungabunga" or name == "dizmus"
endfunction

// 04.12: every UI style at once - Greatest Sponsors plus MaSeTeR, Soul and Hansel (UI only, no sponsor perks).
function SaveSystem_HasInstantUI takes integer pid returns boolean
    local string name = SaveSystem_NickOf(pid)
    return SaveSystem_IsGreatestSponsor(pid) or name == "maseter" or name == "soul" or name == "hansel"
endfunction

function SaveSystem_ProfileKeyA takes integer pid returns integer
    if ss_LocalImportLegacyKeys then
        return ss_LegacyKeyA[pid]
    endif
    return ss_IdentityKeyA[pid]
endfunction

function SaveSystem_ProfileKeyB takes integer pid returns integer
    if ss_LocalImportLegacyKeys then
        return ss_LegacyKeyB[pid]
    endif
    return ss_IdentityKeyB[pid]
endfunction

function SaveSystem_LocalRawFilePath takes integer pid returns string
    call SaveSystem_EnsureIdentity(pid)
    return SAVE_FOLDER + SAVE_LOCAL_PREFIX + I2S(ss_LegacyKeyA[pid]) + "_" + I2S(ss_LegacyKeyB[pid]) + ".txt"
endfunction

function SaveSystem_LocalChecksum takes integer pid, integer games, integer wins returns integer
    return SaveSystem_PositiveModulo(games*37 + wins*61 + SaveSystem_ProfileKeyA(pid)*3 + SaveSystem_ProfileKeyB(pid)*5 + 17041, 999983)
endfunction

function SaveSystem_LocalFilePath takes integer pid returns string
    call SaveSystem_EnsureIdentity(pid)
    return SAVE_FOLDER + SAVE_LOCAL_PREFIX + I2S(ss_IdentityKeyA[pid]) + "_" + I2S(ss_IdentityKeyB[pid]) + ".txt"
endfunction

function SaveSystem_LocalHeroChecksum takes integer pid, integer heroId, integer games, integer wins, integer roundWins, integer roundLosses, integer combatGames, integer kills, integer deaths, integer bestKills, integer bestDeaths, integer bestKd100 returns integer
    return SaveSystem_PositiveModulo(heroId*7 + games*11 + wins*13 + roundWins*17 + roundLosses*19 + combatGames*23 + kills*29 + deaths*31 + bestKills*37 + bestDeaths*41 + bestKd100*43 + SaveSystem_ProfileKeyA(pid) + SaveSystem_ProfileKeyB(pid) + 27011, 999983)
endfunction

function SaveSystem_LocalItemChecksum takes integer pid, integer heroId, integer itemId, integer finalGames, integer finalWins, integer usedGames, integer usedWins returns integer
    return SaveSystem_PositiveModulo(heroId*7 + itemId*11 + finalGames*17 + finalWins*19 + usedGames*23 + usedWins*29 + SaveSystem_ProfileKeyA(pid) + SaveSystem_ProfileKeyB(pid) + 37003, 999983)
endfunction

function SaveSystem_LocalBuildChecksum takes integer pid, integer heroId, integer slot, integer itemId returns integer
    return SaveSystem_PositiveModulo(heroId*13 + slot*31 + itemId*17 + SaveSystem_ProfileKeyA(pid) + SaveSystem_ProfileKeyB(pid) + 47017, 999983)
endfunction

function SaveSystem_LocalFindHero takes integer heroId returns integer
    local integer record = 0
    loop
        exitwhen record >= ss_LocalHeroCount
        if ss_LocalHeroId[record] == heroId then
            return record
        endif
        set record = record + 1
    endloop
    return -1
endfunction

function SaveSystem_LocalEnsureHero takes integer heroId returns integer
    local integer record = SaveSystem_LocalFindHero(heroId)
    local integer slot = 0
    if record >= 0 then
        return record
    endif
    if heroId == 0 or ss_LocalHeroCount >= SAVE_LOCAL_MAX_HEROES then
        return -1
    endif
    set record = ss_LocalHeroCount
    set ss_LocalHeroCount = ss_LocalHeroCount + 1
    set ss_LocalHeroId[record] = heroId
    set ss_LocalHeroGames[record] = 0
    set ss_LocalHeroWins[record] = 0
    set ss_LocalHeroRoundWins[record] = 0
    set ss_LocalHeroRoundLosses[record] = 0
    set ss_LocalHeroCombatGames[record] = 0
    set ss_LocalHeroTotalKills[record] = 0
    set ss_LocalHeroTotalDeaths[record] = 0
    set ss_LocalHeroBestKills[record] = 0
    set ss_LocalHeroBestDeaths[record] = 0
    set ss_LocalHeroBestKd100[record] = 0
    loop
        exitwhen slot >= 6
        set ss_LocalLastBuild[record*6 + slot] = 0
        set slot = slot + 1
    endloop
    return record
endfunction

function SaveSystem_LocalFindItem takes integer heroId, integer itemId returns integer
    local integer record = 0
    loop
        exitwhen record >= ss_LocalItemCount
        if ss_LocalItemHeroId[record] == heroId and ss_LocalItemId[record] == itemId then
            return record
        endif
        set record = record + 1
    endloop
    return -1
endfunction

function SaveSystem_LocalEnsureItem takes integer heroId, integer itemId returns integer
    local integer record = SaveSystem_LocalFindItem(heroId, itemId)
    if record >= 0 then
        return record
    endif
    if heroId == 0 or itemId == 0 or ss_LocalItemCount >= SAVE_LOCAL_MAX_ITEMS then
        return -1
    endif
    set record = ss_LocalItemCount
    set ss_LocalItemCount = ss_LocalItemCount + 1
    set ss_LocalItemHeroId[record] = heroId
    set ss_LocalItemId[record] = itemId
    set ss_LocalItemFinalGames[record] = 0
    set ss_LocalItemFinalWins[record] = 0
    set ss_LocalItemUsedGames[record] = 0
    set ss_LocalItemUsedWins[record] = 0
    return record
endfunction

// Declared before the profile updater because classic pjass does not allow a
// call to a function whose declaration appears later in the script.
function SaveSystem_LocalIsIgnoredItem takes integer itemId returns boolean
    local integer index = 0
    loop
        exitwhen index >= ss_IgnoredItemCount
        if ss_IgnoredItem[index] == itemId then
            return true
        endif
        set index = index + 1
    endloop
    return false
endfunction

function SaveSystem_LocalResetProfile takes nothing returns nothing
    set ss_LocalGames = 0
    set ss_LocalWins = 0
    set ss_LocalTrainDeaths = 0
    set ss_LocalHeroCount = 0
    set ss_LocalItemCount = 0
    set ss_LocalLoadedRecordCount = 0
    set ss_LocalRejectedRecordCount = 0
    set ss_LocalHeaderLoaded = false
    set ss_LocalFooterLoaded = false
    set ss_LocalFooterRequired = false
endfunction

// Header loader. The second checksum is accepted only to import the already
// produced WOS2_local4_0_0 file, whose identity keys were accidentally zero.
function SaveSystem_LocalCareerApply takes integer games, integer wins, integer checksum returns nothing
    local integer pid = GetPlayerId(GetLocalPlayer())
    local integer zeroKeyChecksum = SaveSystem_PositiveModulo(games*37 + wins*61 + 17041, 999983)
    if ss_LocalHeaderLoaded or games < 0 or wins < 0 or wins > games or (not ss_LocalImportZeroKeys and checksum != SaveSystem_LocalChecksum(pid, games, wins)) or (ss_LocalImportZeroKeys and checksum != zeroKeyChecksum) then
        set ss_LocalRejectedRecordCount = ss_LocalRejectedRecordCount + 1
        return
    endif
    set ss_LocalOwnerPid = pid
    set ss_LocalGames = games
    set ss_LocalWins = wins
    set ss_LocalHeaderLoaded = true
    set ss_LocalLoadedRecordCount = ss_LocalLoadedRecordCount + 1
endfunction

function SaveSystem_LocalCareerHeroApply takes integer heroId, integer games, integer wins, integer roundWins, integer roundLosses, integer combatGames, integer kills, integer deaths, integer bestKills, integer bestDeaths, integer bestKd100, integer checksum returns nothing
    local integer pid = GetPlayerId(GetLocalPlayer())
    local integer record
    local integer expected = SaveSystem_LocalHeroChecksum(pid, heroId, games, wins, roundWins, roundLosses, combatGames, kills, deaths, bestKills, bestDeaths, bestKd100)
    if heroId == 0 or games < 0 or wins < 0 or wins > games or roundWins < 0 or roundLosses < 0 or combatGames < 0 or kills < 0 or deaths < 0 or bestKills < 0 or bestDeaths < 0 or bestKd100 < 0 then
        set ss_LocalRejectedRecordCount = ss_LocalRejectedRecordCount + 1
        return
    endif
    if ss_LocalImportZeroKeys then
        set expected = SaveSystem_PositiveModulo(heroId*7 + games*11 + wins*13 + roundWins*17 + roundLosses*19 + combatGames*23 + kills*29 + deaths*31 + bestKills*37 + bestDeaths*41 + bestKd100*43 + 27011, 999983)
    endif
    if not ss_LocalHeaderLoaded or checksum != expected then
        set ss_LocalRejectedRecordCount = ss_LocalRejectedRecordCount + 1
        return
    endif
    set record = SaveSystem_LocalEnsureHero(heroId)
    if record < 0 then
        set ss_LocalRejectedRecordCount = ss_LocalRejectedRecordCount + 1
        return
    endif
    set ss_LocalHeroGames[record] = games
    set ss_LocalHeroWins[record] = wins
    set ss_LocalHeroRoundWins[record] = roundWins
    set ss_LocalHeroRoundLosses[record] = roundLosses
    set ss_LocalHeroCombatGames[record] = combatGames
    set ss_LocalHeroTotalKills[record] = kills
    set ss_LocalHeroTotalDeaths[record] = deaths
    set ss_LocalHeroBestKills[record] = bestKills
    set ss_LocalHeroBestDeaths[record] = bestDeaths
    set ss_LocalHeroBestKd100[record] = bestKd100
    set ss_LocalLoadedRecordCount = ss_LocalLoadedRecordCount + 1
endfunction

function SaveSystem_LocalCareerItemApply takes integer heroId, integer itemId, integer finalGames, integer finalWins, integer usedGames, integer usedWins, integer checksum returns nothing
    local integer pid = GetPlayerId(GetLocalPlayer())
    local integer record
    local integer expected = SaveSystem_LocalItemChecksum(pid, heroId, itemId, finalGames, finalWins, usedGames, usedWins)
    if heroId == 0 or itemId == 0 or finalGames < 0 or finalWins < 0 or finalWins > finalGames or usedGames < 0 or usedWins < 0 or usedWins > usedGames then
        set ss_LocalRejectedRecordCount = ss_LocalRejectedRecordCount + 1
        return
    endif
    if ss_LocalImportZeroKeys then
        set expected = SaveSystem_PositiveModulo(heroId*7 + itemId*11 + finalGames*17 + finalWins*19 + usedGames*23 + usedWins*29 + 37003, 999983)
    endif
    if not ss_LocalHeaderLoaded or checksum != expected then
        set ss_LocalRejectedRecordCount = ss_LocalRejectedRecordCount + 1
        return
    endif
    set record = SaveSystem_LocalEnsureItem(heroId, itemId)
    if record < 0 then
        set ss_LocalRejectedRecordCount = ss_LocalRejectedRecordCount + 1
        return
    endif
    set ss_LocalItemFinalGames[record] = finalGames
    set ss_LocalItemFinalWins[record] = finalWins
    set ss_LocalItemUsedGames[record] = usedGames
    set ss_LocalItemUsedWins[record] = usedWins
    set ss_LocalLoadedRecordCount = ss_LocalLoadedRecordCount + 1
endfunction

function SaveSystem_LocalCareerBuildApply takes integer heroId, integer slot, integer itemId, integer checksum returns nothing
    local integer pid = GetPlayerId(GetLocalPlayer())
    local integer record
    local integer expected = SaveSystem_LocalBuildChecksum(pid, heroId, slot, itemId)
    if ss_LocalImportZeroKeys then
        set expected = SaveSystem_PositiveModulo(heroId*13 + slot*31 + itemId*17 + 47017, 999983)
    endif
    if not ss_LocalHeaderLoaded or heroId == 0 or slot < 0 or slot >= 6 or itemId == 0 or checksum != expected then
        set ss_LocalRejectedRecordCount = ss_LocalRejectedRecordCount + 1
        return
    endif
    set record = SaveSystem_LocalEnsureHero(heroId)
    if record < 0 then
        set ss_LocalRejectedRecordCount = ss_LocalRejectedRecordCount + 1
        return
    endif
    set ss_LocalLastBuild[record*6 + slot] = itemId
    set ss_LocalLoadedRecordCount = ss_LocalLoadedRecordCount + 1
endfunction

// S2I silently converts missing/malformed fields to zero. Validate the complete
// record before any profile mutation, including its exact number of integers.
function SaveSystem_LocalPayloadHasFields takes string payload, integer fields returns boolean
    local integer index = 2
    local integer start = 2
    local integer count = 0
    local integer length = StringLength(payload)
    local string token
    loop
        exitwhen index > length
        if index == length or SubString(payload, index, index + 1) == "," then
            set token = SubString(payload, start, index)
            if token == "" or StringLength(token) > 11 or I2S(S2I(token)) != token then
                return false
            endif
            set count = count + 1
            set start = index + 1
        endif
        set index = index + 1
    endloop
    return count == fields
endfunction

function SaveSystem_LocalPayloadNextInt takes string payload returns integer
    local integer start = ss_LocalPayloadPos
    local integer length = StringLength(payload)
    loop
        exitwhen ss_LocalPayloadPos >= length or SubString(payload, ss_LocalPayloadPos, ss_LocalPayloadPos + 1) == ","
        set ss_LocalPayloadPos = ss_LocalPayloadPos + 1
    endloop
    set ss_LocalPayloadPos = ss_LocalPayloadPos + 1
    return S2I(SubString(payload, start, ss_LocalPayloadPos - 1))
endfunction

// Parse one record only after Preloader has completely returned. The generated
// file itself contains tooltip natives only and never invokes map code.
function SaveSystem_LocalCareerApplyPayload takes string payload returns nothing
    local string recordType
    local integer v0
    local integer v1
    local integer v2
    local integer v3
    local integer v4
    local integer v5
    local integer v6
    local integer v7
    local integer v8
    local integer v9
    local integer v10
    local integer v11
    if ss_LocalFooterLoaded or StringLength(payload) < 3 or StringLength(payload) > 240 or SubString(payload, 1, 2) != "," then
        set ss_LocalRejectedRecordCount = ss_LocalRejectedRecordCount + 1
        return
    endif
    set recordType = SubString(payload, 0, 1)
    if (recordType == "A" and not SaveSystem_LocalPayloadHasFields(payload, 3)) or (recordType == "H" and not SaveSystem_LocalPayloadHasFields(payload, 12)) or (recordType == "B" and not SaveSystem_LocalPayloadHasFields(payload, 4)) or (recordType == "I" and not SaveSystem_LocalPayloadHasFields(payload, 7)) or (recordType == "E" and not SaveSystem_LocalPayloadHasFields(payload, 2)) or (recordType == "V" and not SaveSystem_LocalPayloadHasFields(payload, 1)) or (recordType == "T" and not SaveSystem_LocalPayloadHasFields(payload, 2)) then
        set ss_LocalRejectedRecordCount = ss_LocalRejectedRecordCount + 1
        return
    endif
    set ss_LocalPayloadPos = 2
    if recordType == "N" then
        // Nickname of the profile (for WOS App file matching); not checked.
        return
    elseif recordType == "T" then
        set v0 = SaveSystem_LocalPayloadNextInt(payload)
        set v1 = SaveSystem_LocalPayloadNextInt(payload)
        if not ss_LocalHeaderLoaded or v0 < 0 or v1 != SaveSystem_LocalChecksum(GetPlayerId(GetLocalPlayer()), v0, 7) then
            set ss_LocalRejectedRecordCount = ss_LocalRejectedRecordCount + 1
        else
            set ss_LocalTrainDeaths = v0
            set ss_LocalLoadedRecordCount = ss_LocalLoadedRecordCount + 1
        endif
    elseif recordType == "V" then
        set v0 = SaveSystem_LocalPayloadNextInt(payload)
        if v0 != 6 or ss_LocalHeaderLoaded or ss_LocalFooterRequired then
            set ss_LocalRejectedRecordCount = ss_LocalRejectedRecordCount + 1
        else
            set ss_LocalFooterRequired = true
        endif
    elseif recordType == "A" then
        set v0 = SaveSystem_LocalPayloadNextInt(payload)
        set v1 = SaveSystem_LocalPayloadNextInt(payload)
        set v2 = SaveSystem_LocalPayloadNextInt(payload)
        call SaveSystem_LocalCareerApply(v0, v1, v2)
    elseif recordType == "H" then
        set v0 = SaveSystem_LocalPayloadNextInt(payload)
        set v1 = SaveSystem_LocalPayloadNextInt(payload)
        set v2 = SaveSystem_LocalPayloadNextInt(payload)
        set v3 = SaveSystem_LocalPayloadNextInt(payload)
        set v4 = SaveSystem_LocalPayloadNextInt(payload)
        set v5 = SaveSystem_LocalPayloadNextInt(payload)
        set v6 = SaveSystem_LocalPayloadNextInt(payload)
        set v7 = SaveSystem_LocalPayloadNextInt(payload)
        set v8 = SaveSystem_LocalPayloadNextInt(payload)
        set v9 = SaveSystem_LocalPayloadNextInt(payload)
        set v10 = SaveSystem_LocalPayloadNextInt(payload)
        set v11 = SaveSystem_LocalPayloadNextInt(payload)
        call SaveSystem_LocalCareerHeroApply(v0, v1, v2, v3, v4, v5, v6, v7, v8, v9, v10, v11)
    elseif recordType == "B" then
        set v0 = SaveSystem_LocalPayloadNextInt(payload)
        set v1 = SaveSystem_LocalPayloadNextInt(payload)
        set v2 = SaveSystem_LocalPayloadNextInt(payload)
        set v3 = SaveSystem_LocalPayloadNextInt(payload)
        call SaveSystem_LocalCareerBuildApply(v0, v1, v2, v3)
    elseif recordType == "I" then
        set v0 = SaveSystem_LocalPayloadNextInt(payload)
        set v1 = SaveSystem_LocalPayloadNextInt(payload)
        set v2 = SaveSystem_LocalPayloadNextInt(payload)
        set v3 = SaveSystem_LocalPayloadNextInt(payload)
        set v4 = SaveSystem_LocalPayloadNextInt(payload)
        set v5 = SaveSystem_LocalPayloadNextInt(payload)
        set v6 = SaveSystem_LocalPayloadNextInt(payload)
        call SaveSystem_LocalCareerItemApply(v0, v1, v2, v3, v4, v5, v6)
    elseif recordType == "E" then
        set v0 = SaveSystem_LocalPayloadNextInt(payload)
        set v1 = SaveSystem_LocalPayloadNextInt(payload)
        if not ss_LocalHeaderLoaded or v0 != ss_LocalLoadedRecordCount or v1 != SaveSystem_LocalChecksum(GetPlayerId(GetLocalPlayer()), v0, 0) then
            set ss_LocalRejectedRecordCount = ss_LocalRejectedRecordCount + 1
        else
            set ss_LocalFooterLoaded = true
        endif
    else
        set ss_LocalRejectedRecordCount = ss_LocalRejectedRecordCount + 1
    endif
endfunction

// One chunk of the career buffer per fresh thread (TriggerEvaluate), so a big
// career can never hit the operation limit while it is being read.
function SaveSystem_LocalCareerParseChunk takes nothing returns boolean
    local integer stop = IMinBJ(ss_ParseLength, ss_ParseIndex + SAVE_PARSE_CHUNK)
    local string payload
    loop
        exitwhen ss_ParseIndex >= stop
        if SubString(ss_ParseBuffer, ss_ParseIndex, ss_ParseIndex + 1) == "|" then
            set payload = SubString(ss_ParseBuffer, ss_ParseStart, ss_ParseIndex)
            if payload != "" then
                call SaveSystem_LocalCareerApplyPayload(payload)
            endif
            set ss_ParseStart = ss_ParseIndex + 1
        endif
        set ss_ParseIndex = ss_ParseIndex + 1
    endloop
    return false
endfunction

function SaveSystem_LocalCareerParseBuffer takes string buffer returns nothing
    local string payload
    set ss_ParseLength = StringLength(buffer)
    set ss_ParseStart = StringLength(SAVE_LOCAL_FORMAT)
    set ss_ParseIndex = ss_ParseStart
    if ss_ParseLength < ss_ParseStart or SubString(buffer, 0, ss_ParseStart) != SAVE_LOCAL_FORMAT then
        return
    endif
    set ss_ParseBuffer = buffer
    loop
        exitwhen ss_ParseIndex >= ss_ParseLength
        if ss_ParseTrigger != null then
            call TriggerEvaluate(ss_ParseTrigger)
        else
            call SaveSystem_LocalCareerParseChunk()
        endif
    endloop
    if ss_ParseStart < ss_ParseLength then
        set payload = SubString(buffer, ss_ParseStart, ss_ParseLength)
        if payload != "" then
            call SaveSystem_LocalCareerApplyPayload(payload)
        endif
    endif
    set ss_ParseBuffer = ""
endfunction


//==============================================================================
// CHUNKED PRELOAD STORAGE
// The Preloader runs only simple calls: a line like
//   BlzSetAbilityTooltip(id, BlzGetAbilityTooltip(id,0) + "...", 0)
// is not executed, so only the first record of a file was ever read back.
// Data is now cut into SAVE_CHUNK_SIZE pieces and each piece is written as a
// plain literal into the tooltip of its own stock item ability ('AIxx').
// Reading clears those tooltips, runs the file, joins the pieces in order and
// restores the original tooltips. Only abilities whose tooltip can really be
// written and read back are used (checked once, identical on every run).
//==============================================================================
globals
    integer array ss_ChunkId
    string array ss_ChunkCode
    string array ss_ChunkSaved
    integer ss_ChunkCount = 0
    boolean ss_ChunkReady = false
    string ss_ChunkBuffer = ""
    constant integer SAVE_CHUNK_SIZE = 180
    constant string SAVE_CHUNK_FREE = "~wos~"
    // 2026-10-19: in the real game a tooltip set on most stock abilities ('AIxx',
    // hero abilities) does not hold; only the ten APP1 carriers are proven. Files are
    // written in balanced parts (<path>, <path>_p1.txt, ...) of up to 10 pieces on
    // those carriers (only the ones that pass the set/get check); an empty part ends
    // the sequence. 'AIxx' are only read back from old single files.
    integer array ss_PartId
    string array ss_PartCode
    string array ss_PartSaved
    integer ss_PartCount = 0
    boolean ss_PartReady = false
    constant integer SAVE_CHUNK_MAX_PARTS = 16
    // Set when a save could not be written completely (no working carrier / too long).
    boolean ss_PartWarning = false
endglobals

function SaveSystem_ChunkInit takes nothing returns nothing
    local integer i = 0
    local integer kept = 0
    local string original
    if ss_ChunkReady then
        return
    endif
    set ss_ChunkReady = true
    set ss_ChunkId[0] = 'AIa1'
    set ss_ChunkCode[0] = "AIa1"
    set ss_ChunkId[1] = 'AIa2'
    set ss_ChunkCode[1] = "AIa2"
    set ss_ChunkId[2] = 'AIa6'
    set ss_ChunkCode[2] = "AIa6"
    set ss_ChunkId[3] = 'AIaa'
    set ss_ChunkCode[3] = "AIaa"
    set ss_ChunkId[4] = 'AIad'
    set ss_ChunkCode[4] = "AIad"
    set ss_ChunkId[5] = 'AIae'
    set ss_ChunkCode[5] = "AIae"
    set ss_ChunkId[6] = 'AIam'
    set ss_ChunkCode[6] = "AIam"
    set ss_ChunkId[7] = 'AIan'
    set ss_ChunkCode[7] = "AIan"
    set ss_ChunkId[8] = 'AIar'
    set ss_ChunkCode[8] = "AIar"
    set ss_ChunkId[9] = 'AIas'
    set ss_ChunkCode[9] = "AIas"
    set ss_ChunkId[10] = 'AIat'
    set ss_ChunkCode[10] = "AIat"
    set ss_ChunkId[11] = 'AIau'
    set ss_ChunkCode[11] = "AIau"
    set ss_ChunkId[12] = 'AIav'
    set ss_ChunkCode[12] = "AIav"
    set ss_ChunkId[13] = 'AIaz'
    set ss_ChunkCode[13] = "AIaz"
    set ss_ChunkId[14] = 'AIba'
    set ss_ChunkCode[14] = "AIba"
    set ss_ChunkId[15] = 'AIbb'
    set ss_ChunkCode[15] = "AIbb"
    set ss_ChunkId[16] = 'AIbd'
    set ss_ChunkCode[16] = "AIbd"
    set ss_ChunkId[17] = 'AIbf'
    set ss_ChunkCode[17] = "AIbf"
    set ss_ChunkId[18] = 'AIbg'
    set ss_ChunkCode[18] = "AIbg"
    set ss_ChunkId[19] = 'AIbh'
    set ss_ChunkCode[19] = "AIbh"
    set ss_ChunkId[20] = 'AIbk'
    set ss_ChunkCode[20] = "AIbk"
    set ss_ChunkId[21] = 'AIbl'
    set ss_ChunkCode[21] = "AIbl"
    set ss_ChunkId[22] = 'AIbm'
    set ss_ChunkCode[22] = "AIbm"
    set ss_ChunkId[23] = 'AIbr'
    set ss_ChunkCode[23] = "AIbr"
    set ss_ChunkId[24] = 'AIbs'
    set ss_ChunkCode[24] = "AIbs"
    set ss_ChunkId[25] = 'AIbt'
    set ss_ChunkCode[25] = "AIbt"
    set ss_ChunkId[26] = 'AIbx'
    set ss_ChunkCode[26] = "AIbx"
    set ss_ChunkId[27] = 'AIcb'
    set ss_ChunkCode[27] = "AIcb"
    set ss_ChunkId[28] = 'AIcd'
    set ss_ChunkCode[28] = "AIcd"
    set ss_ChunkId[29] = 'AIcf'
    set ss_ChunkCode[29] = "AIcf"
    set ss_ChunkId[30] = 'AIcl'
    set ss_ChunkCode[30] = "AIcl"
    set ss_ChunkId[31] = 'AIcm'
    set ss_ChunkCode[31] = "AIcm"
    set ss_ChunkId[32] = 'AIco'
    set ss_ChunkCode[32] = "AIco"
    set ss_ChunkId[33] = 'AIcs'
    set ss_ChunkCode[33] = "AIcs"
    set ss_ChunkId[34] = 'AIct'
    set ss_ChunkCode[34] = "AIct"
    set ss_ChunkId[35] = 'AIcy'
    set ss_ChunkCode[35] = "AIcy"
    set ss_ChunkId[36] = 'AId0'
    set ss_ChunkCode[36] = "AId0"
    set ss_ChunkId[37] = 'AId1'
    set ss_ChunkCode[37] = "AId1"
    set ss_ChunkId[38] = 'AId3'
    set ss_ChunkCode[38] = "AId3"
    set ss_ChunkId[39] = 'AId5'
    set ss_ChunkCode[39] = "AId5"
    set ss_ChunkId[40] = 'AId7'
    set ss_ChunkCode[40] = "AId7"
    set ss_ChunkId[41] = 'AId8'
    set ss_ChunkCode[41] = "AId8"
    set ss_ChunkId[42] = 'AIda'
    set ss_ChunkCode[42] = "AIda"
    set ss_ChunkId[43] = 'AIdb'
    set ss_ChunkCode[43] = "AIdb"
    set ss_ChunkId[44] = 'AIdc'
    set ss_ChunkCode[44] = "AIdc"
    set ss_ChunkId[45] = 'AIdd'
    set ss_ChunkCode[45] = "AIdd"
    set ss_ChunkId[46] = 'AIde'
    set ss_ChunkCode[46] = "AIde"
    set ss_ChunkId[47] = 'AIdf'
    set ss_ChunkCode[47] = "AIdf"
    set ss_ChunkId[48] = 'AIdg'
    set ss_ChunkCode[48] = "AIdg"
    set ss_ChunkId[49] = 'AIdi'
    set ss_ChunkCode[49] = "AIdi"
    set ss_ChunkId[50] = 'AIdm'
    set ss_ChunkCode[50] = "AIdm"
    set ss_ChunkId[51] = 'AIdn'
    set ss_ChunkCode[51] = "AIdn"
    set ss_ChunkId[52] = 'AIdp'
    set ss_ChunkCode[52] = "AIdp"
    set ss_ChunkId[53] = 'AIds'
    set ss_ChunkCode[53] = "AIds"
    set ss_ChunkId[54] = 'AIdv'
    set ss_ChunkCode[54] = "AIdv"
    set ss_ChunkId[55] = 'AIe2'
    set ss_ChunkCode[55] = "AIe2"
    set ss_ChunkId[56] = 'AIem'
    set ss_ChunkCode[56] = "AIem"
    set ss_ChunkId[57] = 'AIes'
    set ss_ChunkCode[57] = "AIes"
    set ss_ChunkId[58] = 'AIev'
    set ss_ChunkCode[58] = "AIev"
    set ss_ChunkId[59] = 'AIf2'
    set ss_ChunkCode[59] = "AIf2"
    set ss_ChunkId[60] = 'AIfa'
    set ss_ChunkCode[60] = "AIfa"
    set ss_ChunkId[61] = 'AIfb'
    set ss_ChunkCode[61] = "AIfb"
    set ss_ChunkId[62] = 'AIfc'
    set ss_ChunkCode[62] = "AIfc"
    set ss_ChunkId[63] = 'AIfd'
    set ss_ChunkCode[63] = "AIfd"
    set ss_ChunkId[64] = 'AIfe'
    set ss_ChunkCode[64] = "AIfe"
    set ss_ChunkId[65] = 'AIff'
    set ss_ChunkCode[65] = "AIff"
    set ss_ChunkId[66] = 'AIfg'
    set ss_ChunkCode[66] = "AIfg"
    set ss_ChunkId[67] = 'AIfh'
    set ss_ChunkCode[67] = "AIfh"
    set ss_ChunkId[68] = 'AIfi'
    set ss_ChunkCode[68] = "AIfi"
    set ss_ChunkId[69] = 'AIfl'
    set ss_ChunkCode[69] = "AIfl"
    set ss_ChunkId[70] = 'AIfm'
    set ss_ChunkCode[70] = "AIfm"
    set ss_ChunkId[71] = 'AIfn'
    set ss_ChunkCode[71] = "AIfn"
    set ss_ChunkId[72] = 'AIfo'
    set ss_ChunkCode[72] = "AIfo"
    set ss_ChunkId[73] = 'AIfr'
    set ss_ChunkCode[73] = "AIfr"
    set ss_ChunkId[74] = 'AIfs'
    set ss_ChunkCode[74] = "AIfs"
    set ss_ChunkId[75] = 'AIft'
    set ss_ChunkCode[75] = "AIft"
    set ss_ChunkId[76] = 'AIfu'
    set ss_ChunkCode[76] = "AIfu"
    set ss_ChunkId[77] = 'AIfw'
    set ss_ChunkCode[77] = "AIfw"
    set ss_ChunkId[78] = 'AIfx'
    set ss_ChunkCode[78] = "AIfx"
    set ss_ChunkId[79] = 'AIfz'
    set ss_ChunkCode[79] = "AIfz"
    set ss_ChunkId[80] = 'AIg2'
    set ss_ChunkCode[80] = "AIg2"
    set ss_ChunkId[81] = 'AIga'
    set ss_ChunkCode[81] = "AIga"
    set ss_ChunkId[82] = 'AIgd'
    set ss_ChunkCode[82] = "AIgd"
    set ss_ChunkId[83] = 'AIgf'
    set ss_ChunkCode[83] = "AIgf"
    set ss_ChunkId[84] = 'AIgm'
    set ss_ChunkCode[84] = "AIgm"
    set ss_ChunkId[85] = 'AIgo'
    set ss_ChunkCode[85] = "AIgo"
    set ss_ChunkId[86] = 'AIgu'
    set ss_ChunkCode[86] = "AIgu"
    set ss_ChunkId[87] = 'AIgx'
    set ss_ChunkCode[87] = "AIgx"
    set ss_ChunkId[88] = 'AIh1'
    set ss_ChunkCode[88] = "AIh1"
    set ss_ChunkId[89] = 'AIh2'
    set ss_ChunkCode[89] = "AIh2"
    set ss_ChunkId[90] = 'AIh3'
    set ss_ChunkCode[90] = "AIh3"
    set ss_ChunkId[91] = 'AIha'
    set ss_ChunkCode[91] = "AIha"
    set ss_ChunkId[92] = 'AIhb'
    set ss_ChunkCode[92] = "AIhb"
    set ss_ChunkId[93] = 'AIhe'
    set ss_ChunkCode[93] = "AIhe"
    set ss_ChunkId[94] = 'AIhl'
    set ss_ChunkCode[94] = "AIhl"
    set ss_ChunkId[95] = 'AIhs'
    set ss_ChunkCode[95] = "AIhs"
    set ss_ChunkId[96] = 'AIhw'
    set ss_ChunkCode[96] = "AIhw"
    set ss_ChunkId[97] = 'AIhx'
    set ss_ChunkCode[97] = "AIhx"
    set ss_ChunkId[98] = 'AIi1'
    set ss_ChunkCode[98] = "AIi1"
    set ss_ChunkId[99] = 'AIi2'
    set ss_ChunkCode[99] = "AIi2"
    set ss_ChunkId[100] = 'AIi6'
    set ss_ChunkCode[100] = "AIi6"
    set ss_ChunkId[101] = 'AIim'
    set ss_ChunkCode[101] = "AIim"
    set ss_ChunkId[102] = 'AIin'
    set ss_ChunkCode[102] = "AIin"
    set ss_ChunkId[103] = 'AIir'
    set ss_ChunkCode[103] = "AIir"
    set ss_ChunkId[104] = 'AIl2'
    set ss_ChunkCode[104] = "AIl2"
    set ss_ChunkId[105] = 'AIlb'
    set ss_ChunkCode[105] = "AIlb"
    set ss_ChunkId[106] = 'AIll'
    set ss_ChunkCode[106] = "AIll"
    set ss_ChunkId[107] = 'AIlm'
    set ss_ChunkCode[107] = "AIlm"
    set ss_ChunkId[108] = 'AIlp'
    set ss_ChunkCode[108] = "AIlp"
    set ss_ChunkId[109] = 'AIls'
    set ss_ChunkCode[109] = "AIls"
    set ss_ChunkId[110] = 'AIlu'
    set ss_ChunkCode[110] = "AIlu"
    set ss_ChunkId[111] = 'AIlx'
    set ss_ChunkCode[111] = "AIlx"
    set ss_ChunkId[112] = 'AIm1'
    set ss_ChunkCode[112] = "AIm1"
    set ss_ChunkId[113] = 'AIm2'
    set ss_ChunkCode[113] = "AIm2"
    set ss_ChunkId[114] = 'AIma'
    set ss_ChunkCode[114] = "AIma"
    set ss_ChunkId[115] = 'AImb'
    set ss_ChunkCode[115] = "AImb"
    set ss_ChunkId[116] = 'AImh'
    set ss_ChunkCode[116] = "AImh"
    set ss_ChunkId[117] = 'AImi'
    set ss_ChunkCode[117] = "AImi"
    set ss_ChunkId[118] = 'AImm'
    set ss_ChunkCode[118] = "AImm"
    set ss_ChunkId[119] = 'AImn'
    set ss_ChunkCode[119] = "AImn"
    loop
        exitwhen i >= 120
        set original = BlzGetAbilityTooltip(ss_ChunkId[i], 0)
        call BlzSetAbilityTooltip(ss_ChunkId[i], "wos#chunk", 0)
        if BlzGetAbilityTooltip(ss_ChunkId[i], 0) == "wos#chunk" then
            set ss_ChunkId[kept] = ss_ChunkId[i]
            set ss_ChunkCode[kept] = ss_ChunkCode[i]
            set kept = kept + 1
        endif
        call BlzSetAbilityTooltip(ss_ChunkId[i], original, 0)
        set i = i + 1
    endloop
    set ss_ChunkCount = kept
    set original = null
endfunction

function SaveSystem_ChunkBegin takes string text returns nothing
    set ss_ChunkBuffer = text
endfunction

function SaveSystem_ChunkAdd takes string text returns nothing
    set ss_ChunkBuffer = ss_ChunkBuffer + text
endfunction

function SaveSystem_PartInit takes nothing returns nothing
    local integer i = 0
    local integer kept = 0
    local string original
    if ss_PartReady then
        return
    endif
    set ss_PartReady = true
    set ss_PartId[0] = 'Amls'
    set ss_PartCode[0] = "Amls"
    set ss_PartId[1] = 'Aroc'
    set ss_PartCode[1] = "Aroc"
    set ss_PartId[2] = 'Amic'
    set ss_PartCode[2] = "Amic"
    set ss_PartId[3] = 'Amil'
    set ss_PartCode[3] = "Amil"
    set ss_PartId[4] = 'Aclf'
    set ss_PartCode[4] = "Aclf"
    set ss_PartId[5] = 'Acmg'
    set ss_PartCode[5] = "Acmg"
    set ss_PartId[6] = 'Adef'
    set ss_PartCode[6] = "Adef"
    set ss_PartId[7] = 'Adis'
    set ss_PartCode[7] = "Adis"
    set ss_PartId[8] = 'Afbt'
    set ss_PartCode[8] = "Afbt"
    set ss_PartId[9] = 'Afbk'
    set ss_PartCode[9] = "Afbk"
    loop
        exitwhen i >= 10
        set original = BlzGetAbilityTooltip(ss_PartId[i], 0)
        call BlzSetAbilityTooltip(ss_PartId[i], "wos#chunk", 0)
        if BlzGetAbilityTooltip(ss_PartId[i], 0) == "wos#chunk" then
            set ss_PartId[kept] = ss_PartId[i]
            set ss_PartCode[kept] = ss_PartCode[i]
            set kept = kept + 1
        endif
        call BlzSetAbilityTooltip(ss_PartId[i], original, 0)
        set i = i + 1
    endloop
    set ss_PartCount = kept
    set original = null
endfunction

// Part 0 keeps the original file name (older files stay readable).
function SaveSystem_ChunkPartPath takes string path, integer part returns string
    local integer length = StringLength(path)
    if part == 0 then
        return path
    endif
    if length > 4 and SubString(path, length - 4, length) == ".txt" then
        return SubString(path, 0, length - 4) + "_p" + I2S(part) + ".txt"
    endif
    return path + "_p" + I2S(part)
endfunction

// Writes the collected text (between PreloadGenStart and this call) and ends the file.
// The pieces are spread evenly over the parts (no tiny tail part); one empty part
// always follows the data, so stale older parts are never read.
function SaveSystem_ChunkFlush takes string path returns nothing
    local integer k
    local integer part = 0
    local integer pos = 0
    local integer length = StringLength(ss_ChunkBuffer)
    local integer pieces = (length + SAVE_CHUNK_SIZE - 1)/SAVE_CHUNK_SIZE
    local integer parts
    local integer size
    // Old 'AIxx' carriers are only read, but initialise them once here as well.
    call SaveSystem_ChunkInit()
    call SaveSystem_PartInit()
    if ss_PartCount == 0 then
        // No carrier holds a tooltip: keep the existing file instead of emptying it.
        set ss_PartWarning = true
        set ss_ChunkBuffer = ""
        return
    endif
    set parts = IMinBJ((pieces + ss_PartCount - 1)/ss_PartCount, SAVE_CHUNK_MAX_PARTS - 1)
    if pieces > parts*ss_PartCount then
        set ss_PartWarning = true
    endif
    loop
        // 17 pieces -> 9 + 8 (first parts take the remainder), never 16 + 1.
        set size = 0
        if part < parts then
            set size = IMinBJ(pieces/parts + IMinBJ(1, IMaxBJ(0, ModuloInteger(pieces, parts) - part)), ss_PartCount)
        endif
        if part > 0 then
            call PreloadGenClear()
            call PreloadGenStart()
        endif
        set k = 0
        loop
            exitwhen pos >= length or k >= size
            call Preload("\")\ncall BlzSetAbilityTooltip('" + ss_PartCode[k] + "',\"" + SubString(ss_ChunkBuffer, pos, IMinBJ(length, pos + SAVE_CHUNK_SIZE)) + "\",0)\n//")
            set pos = pos + SAVE_CHUNK_SIZE
            set k = k + 1
        endloop
        call PreloadGenEnd(SaveSystem_ChunkPartPath(path, part))
        set part = part + 1
        exitwhen k == 0 or part >= SAVE_CHUNK_MAX_PARTS
    endloop
    set ss_ChunkBuffer = ""
endfunction

// Local: "" when the file does not exist or holds nothing readable.
function SaveSystem_ChunkRead takes string path returns string
    local integer part = 0
    local integer k
    local integer filled
    local string piece
    local string result = ""
    local boolean legacy
    call SaveSystem_ChunkInit()
    call SaveSystem_PartInit()
    loop
        exitwhen part >= SAVE_CHUNK_MAX_PARTS or ss_PartCount == 0
        set k = 0
        loop
            exitwhen k >= ss_PartCount
            set ss_PartSaved[k] = BlzGetAbilityTooltip(ss_PartId[k], 0)
            // An empty string is not stored by the engine: mark unused slots instead.
            call BlzSetAbilityTooltip(ss_PartId[k], SAVE_CHUNK_FREE, 0)
            set k = k + 1
        endloop
        if part == 0 then
            set k = 0
            loop
                exitwhen k >= ss_ChunkCount
                set ss_ChunkSaved[k] = BlzGetAbilityTooltip(ss_ChunkId[k], 0)
                call BlzSetAbilityTooltip(ss_ChunkId[k], SAVE_CHUNK_FREE, 0)
                set k = k + 1
            endloop
        endif
        call Preloader(SaveSystem_ChunkPartPath(path, part))
        set filled = 0
        set k = 0
        loop
            exitwhen k >= ss_PartCount
            set piece = BlzGetAbilityTooltip(ss_PartId[k], 0)
            if filled == k and piece != null and piece != "" and piece != SAVE_CHUNK_FREE then
                set result = result + piece
                set filled = k + 1
            endif
            call BlzSetAbilityTooltip(ss_PartId[k], ss_PartSaved[k], 0)
            set ss_PartSaved[k] = null
            set k = k + 1
        endloop
        if part == 0 then
            // Old single-file format on the stock 'AIxx' carriers (only if no new pieces).
            set legacy = filled == 0
            set k = 0
            loop
                exitwhen k >= ss_ChunkCount
                set piece = BlzGetAbilityTooltip(ss_ChunkId[k], 0)
                // The first gap ends the old sequence.
                if legacy and piece != null and piece != "" and piece != SAVE_CHUNK_FREE then
                    set result = result + piece
                else
                    set legacy = false
                endif
                call BlzSetAbilityTooltip(ss_ChunkId[k], ss_ChunkSaved[k], 0)
                set ss_ChunkSaved[k] = null
                set k = k + 1
            endloop
        endif
        exitwhen filled == 0
        set part = part + 1
    endloop
    set piece = null
    return result
endfunction

function SaveSystem_WriteLocalHeader takes nothing returns nothing
    // Keep the L5 prefix for older maps; their parser skips the V/E extensions
    // and can still read A/H/B/I instead of resetting the career to zero.
    call SaveSystem_ChunkBegin(SAVE_LOCAL_FORMAT + SAVE_LOCAL_VERSION)
endfunction

function SaveSystem_WriteLocalPayload takes string payload returns nothing
    call SaveSystem_ChunkAdd(payload + "|")
endfunction

function SaveSystem_AppFilePath takes integer pid returns string
    call SaveSystem_EnsureIdentity(pid)
    return SAVE_FOLDER + "WOS2_app1_" + I2S(ss_IdentityKeyA[pid]) + "_" + I2S(ss_IdentityKeyB[pid]) + ".txt"
endfunction

function SaveSystem_AppFindHero takes integer heroId returns integer
    local integer index = 0
    loop
        exitwhen index >= ss_AppHeroCount
        if ss_AppHeroId[index] == heroId then
            return index
        endif
        set index = index + 1
    endloop
    return -1
endfunction

function SaveSystem_AppHeroChecksum takes integer pid, integer heroId, integer games, integer wins returns integer
    return SaveSystem_PositiveModulo(heroId*7 + games*11 + wins*13 + ss_IdentityKeyA[pid] + ss_IdentityKeyB[pid] + 57031, 999983)
endfunction

function SaveSystem_AppApplyPayload takes integer pid, string payload returns nothing
    local string kind = SubString(payload, 0, 1)
    local integer v0
    local integer v1
    local integer v2
    local integer v3
    if ss_AppInvalid then
        return
    endif
    if ss_AppFooter or SubString(payload, 1, 2) != "," or (kind == "A" and not SaveSystem_LocalPayloadHasFields(payload, 3)) or (kind == "H" and not SaveSystem_LocalPayloadHasFields(payload, 4)) or (kind == "E" and not SaveSystem_LocalPayloadHasFields(payload, 2)) then
        set ss_AppInvalid = true
        return
    endif
    set ss_LocalPayloadPos = 2
    set v0 = SaveSystem_LocalPayloadNextInt(payload)
    set v1 = SaveSystem_LocalPayloadNextInt(payload)
    if kind == "A" then
        set v2 = SaveSystem_LocalPayloadNextInt(payload)
        if ss_AppHeader or v0 < 0 or v0 > 10000000 or v1 < 0 or v1 > v0 or v2 != SaveSystem_LocalChecksum(pid, v0, v1) then
            set ss_AppInvalid = true
            return
        endif
        set ss_AppGames = v0
        set ss_AppWins = v1
        set ss_AppHeader = true
        set ss_AppRecordCount = 1
    elseif kind == "H" then
        set v2 = SaveSystem_LocalPayloadNextInt(payload)
        set v3 = SaveSystem_LocalPayloadNextInt(payload)
        if not ss_AppHeader or ss_AppHeroCount >= SAVE_LOCAL_MAX_HEROES or v0 <= 0 or v1 <= 0 or v1 > 10000000 or v2 < 0 or v2 > v1 or SaveSystem_AppFindHero(v0) >= 0 or v3 != SaveSystem_AppHeroChecksum(pid, v0, v1, v2) then
            set ss_AppInvalid = true
            return
        endif
        set ss_AppHeroId[ss_AppHeroCount] = v0
        set ss_AppHeroGames[ss_AppHeroCount] = v1
        set ss_AppHeroWins[ss_AppHeroCount] = v2
        set ss_AppHeroCount = ss_AppHeroCount + 1
        set ss_AppRecordCount = ss_AppRecordCount + 1
    elseif kind == "E" then
        if not ss_AppHeader or v0 != ss_AppRecordCount or v1 != SaveSystem_LocalChecksum(pid, v0, 0) then
            set ss_AppInvalid = true
            return
        endif
        set ss_AppFooter = true
    else
        set ss_AppInvalid = true
    endif
endfunction

//==============================================================================
// WOS2APP2: расширенный профиль WOS App (раунды, K/D, сборки, предметы, связи).
// Отдельный файл WOS2_app2_<A>_<B>.txt в тех же 'AIxx'-носителях, что и локальный
// сейв. Каждый чанк содержит только целые записи и разбирается в своём потоке
// (TriggerEvaluate), поэтому лимит операций не достигается. Запись S привязывает
// файл к уже принятому снимку WOS2APP1; при любой ошибке расширение отбрасывается.
//   S,games,wins,heroCount | X,h,rw,rl,cg,tk,td,bk,bd,bkd | L,h,(item,g,w)*
//   B,h,(item,g,w)* | R,h,type,(hero,g,w)* | E,records  (+ контрольная сумма)
// h — индекс героя в порядке H-записей APP1.
//==============================================================================
globals
    boolean ss_AppExtLoaded = false
    boolean ss_AppExtInvalid = false
    boolean ss_AppExtHeader = false
    boolean ss_AppExtFooter = false
    integer ss_AppExtRecords = 0
    integer ss_AppExtPid = 0
    integer ss_AppExtPiece = 0
    integer ss_AppExtChunkCount = 0
    string array ss_AppExtChunk
    trigger ss_AppExtTrigger = null
    integer array ss_AppTok
    integer ss_AppTokCount = 0
    boolean array ss_AppXHas
    integer array ss_AppX
    integer array ss_AppLastCount
    integer array ss_AppLastId
    integer array ss_AppLastGames
    integer array ss_AppLastWins
    integer array ss_AppBestCount
    integer array ss_AppBestId
    integer array ss_AppBestGames
    integer array ss_AppBestWins
    integer array ss_AppRelCount
    integer array ss_AppRelId
    integer array ss_AppRelGames
    integer array ss_AppRelWins
    constant integer SAVE_APP_EXT_MAX_TOKENS = 30
    // Сезоны (по дате матча на сервере): N — текущий сезон, W — сезон героя.
    integer ss_AppSeasonId = 0
    string ss_AppSeasonName = ""
    boolean array ss_AppWHas
    integer array ss_AppSeasonGames
    integer array ss_AppSeasonWins
    integer array ss_AppSeasonAvg
    integer array ss_AppSeasonCounted
    constant integer SAVE_APP_EXT_MAX_PARTS = 16
    // APP2 carriers: the ten APP1 carriers (filled in LoadAppProfile).
    integer array ss_AppExtId
    string array ss_AppExtSaved
endglobals

// Части WOS2_app2_<A>_<B>_<n>.txt, n = 0..SAVE_APP_EXT_MAX_PARTS-1, до 10 кусков на носителях APP1.
function SaveSystem_AppExtFilePath takes integer pid, integer part returns string
    call SaveSystem_EnsureIdentity(pid)
    return SAVE_FOLDER + "WOS2_app2_" + I2S(ss_IdentityKeyA[pid]) + "_" + I2S(ss_IdentityKeyB[pid]) + "_" + I2S(part) + ".txt"
endfunction

// Целые неотрицательные числа через запятую после "K,"; false — запись повреждена.
function SaveSystem_AppExtTokens takes string payload returns boolean
    local integer index = 2
    local integer start = 2
    local integer length = StringLength(payload)
    local string token
    set ss_AppTokCount = 0
    loop
        exitwhen index > length
        if index == length or SubString(payload, index, index + 1) == "," then
            set token = SubString(payload, start, index)
            if token == "" or StringLength(token) > 10 or ss_AppTokCount >= SAVE_APP_EXT_MAX_TOKENS or I2S(S2I(token)) != token or S2I(token) < 0 then
                return false
            endif
            set ss_AppTok[ss_AppTokCount] = S2I(token)
            set ss_AppTokCount = ss_AppTokCount + 1
            set start = index + 1
        endif
        set index = index + 1
    endloop
    return ss_AppTokCount >= 2
endfunction

function SaveSystem_AppExtChecksum takes integer kind, integer count returns integer
    local integer hash = kind
    local integer index = 0
    loop
        exitwhen index >= count
        set hash = ModuloInteger(hash*31 + ss_AppTok[index], 999983)
        set index = index + 1
    endloop
    return SaveSystem_PositiveModulo(hash + SaveSystem_PositiveModulo(ss_IdentityKeyA[ss_AppExtPid], 999983)*3 + SaveSystem_PositiveModulo(ss_IdentityKeyB[ss_AppExtPid], 999983)*5 + 23071, 999983)
endfunction

// Тройки (id,games,wins) с ss_AppTok[first]: id > 0, 1 <= games <= 10^7, wins <= games.
function SaveSystem_AppExtTriplesValid takes integer first, integer count returns boolean
    local integer index = first
    loop
        exitwhen index >= first + count*3
        if ss_AppTok[index] <= 0 or ss_AppTok[index + 1] <= 0 or ss_AppTok[index + 1] > 10000000 or ss_AppTok[index + 2] > ss_AppTok[index + 1] then
            return false
        endif
        set index = index + 3
    endloop
    return true
endfunction

function SaveSystem_AppExtApply takes string payload returns nothing
    local string kind = SubString(payload, 0, 1)
    local integer kindCode = 0
    local integer n
    local integer h
    local integer count
    local integer base
    local integer index = 0
    if ss_AppExtInvalid then
        return
    endif
    if kind == "S" then
        set kindCode = 1
    elseif kind == "X" then
        set kindCode = 2
    elseif kind == "L" then
        set kindCode = 3
    elseif kind == "B" then
        set kindCode = 4
    elseif kind == "R" then
        set kindCode = 5
    elseif kind == "E" then
        set kindCode = 6
    elseif kind == "N" then
        set kindCode = 7
    elseif kind == "W" then
        set kindCode = 8
    endif
    if kindCode == 0 or ss_AppExtFooter or SubString(payload, 1, 2) != "," then
        set ss_AppExtInvalid = true
        return
    endif
    if not SaveSystem_AppExtTokens(payload) then
        set ss_AppExtInvalid = true
        return
    endif
    set n = ss_AppTokCount - 1
    if ss_AppTok[n] != SaveSystem_AppExtChecksum(kindCode, n) or (kindCode != 1 and not ss_AppExtHeader) then
        set ss_AppExtInvalid = true
        return
    endif
    if kindCode == 1 then
        if ss_AppExtHeader or n != 3 or ss_AppTok[0] != ss_AppGames or ss_AppTok[1] != ss_AppWins or ss_AppTok[2] != ss_AppHeroCount then
            set ss_AppExtInvalid = true
            return
        endif
        set ss_AppExtHeader = true
    elseif kindCode == 6 then
        if n != 1 or ss_AppTok[0] != ss_AppExtRecords then
            set ss_AppExtInvalid = true
            return
        endif
        set ss_AppExtFooter = true
        return
    elseif kindCode == 7 then
        // N,id,символы имени (ASCII 32..126).
        if ss_AppSeasonId != 0 or n < 1 or n > 25 or ss_AppTok[0] <= 0 or ss_AppTok[0] > 100000 then
            set ss_AppExtInvalid = true
            return
        endif
        set ss_AppSeasonName = ""
        set index = 1
        loop
            exitwhen index >= n
            if ss_AppTok[index] < 32 or ss_AppTok[index] > 126 then
                set ss_AppExtInvalid = true
                set ss_AppSeasonName = ""
                return
            endif
            set ss_AppSeasonName = ss_AppSeasonName + SubString(" !?#$%&'()*+,-./0123456789:;<=>?@ABCDEFGHIJKLMNOPQRSTUVWXYZ[?]^_`abcdefghijklmnopqrstuvwxyz{?}~", ss_AppTok[index] - 32, ss_AppTok[index] - 31)
            set index = index + 1
        endloop
        set ss_AppSeasonId = ss_AppTok[0]
    else
        set h = ss_AppTok[0]
        if h >= ss_AppHeroCount then
            set ss_AppExtInvalid = true
            return
        endif
        if kindCode == 8 then
            // W,h,игры сезона,победы сезона,средний WR x100,сезонов в среднем.
            if n != 5 or ss_AppWHas[h] or ss_AppTok[1] > 10000000 or ss_AppTok[2] > ss_AppTok[1] or ss_AppTok[3] > 10000 or ss_AppTok[4] > 100000 then
                set ss_AppExtInvalid = true
                return
            endif
            set ss_AppSeasonGames[h] = ss_AppTok[1]
            set ss_AppSeasonWins[h] = ss_AppTok[2]
            set ss_AppSeasonAvg[h] = ss_AppTok[3]
            set ss_AppSeasonCounted[h] = ss_AppTok[4]
            set ss_AppWHas[h] = true
        elseif kindCode == 2 then
            if n != 9 or ss_AppXHas[h] or ss_AppTok[3] > 10000000 then
                set ss_AppExtInvalid = true
                return
            endif
            loop
                exitwhen index >= 8
                set ss_AppX[h*8 + index] = ss_AppTok[index + 1]
                set index = index + 1
            endloop
            set ss_AppXHas[h] = true
        elseif kindCode == 3 or kindCode == 4 then
            set count = (n - 1)/3
            if n < 4 or n > 19 or ModuloInteger(n - 1, 3) != 0 or not SaveSystem_AppExtTriplesValid(1, count) or (kindCode == 3 and ss_AppLastCount[h] > 0) or (kindCode == 4 and ss_AppBestCount[h] > 0) then
                set ss_AppExtInvalid = true
                return
            endif
            loop
                exitwhen index >= count
                if kindCode == 3 then
                    set ss_AppLastId[h*6 + index] = ss_AppTok[1 + index*3]
                    set ss_AppLastGames[h*6 + index] = ss_AppTok[2 + index*3]
                    set ss_AppLastWins[h*6 + index] = ss_AppTok[3 + index*3]
                else
                    set ss_AppBestId[h*6 + index] = ss_AppTok[1 + index*3]
                    set ss_AppBestGames[h*6 + index] = ss_AppTok[2 + index*3]
                    set ss_AppBestWins[h*6 + index] = ss_AppTok[3 + index*3]
                endif
                set index = index + 1
            endloop
            if kindCode == 3 then
                set ss_AppLastCount[h] = count
            else
                set ss_AppBestCount[h] = count
            endif
        else
            set count = (n - 2)/3
            set base = h*4 + ss_AppTok[1]
            if n < 5 or n > 17 or ModuloInteger(n - 2, 3) != 0 or ss_AppTok[1] > 3 or ss_AppRelCount[base] > 0 or not SaveSystem_AppExtTriplesValid(2, count) then
                set ss_AppExtInvalid = true
                return
            endif
            loop
                exitwhen index >= count
                set ss_AppRelId[base*5 + index] = ss_AppTok[2 + index*3]
                set ss_AppRelGames[base*5 + index] = ss_AppTok[3 + index*3]
                set ss_AppRelWins[base*5 + index] = ss_AppTok[4 + index*3]
                set index = index + 1
            endloop
            set ss_AppRelCount[base] = count
        endif
    endif
    set ss_AppExtRecords = ss_AppExtRecords + 1
endfunction

// Один чанк (<= 180 символов, только целые записи) на свежий поток.
function SaveSystem_AppExtParseChunk takes nothing returns boolean
    local string chunk = ss_AppExtChunk[ss_AppExtPiece]
    local integer length = StringLength(chunk)
    local integer position = 0
    local integer start = 0
    set ss_AppExtChunk[ss_AppExtPiece] = null
    set ss_AppExtPiece = ss_AppExtPiece + 1
    if ss_AppExtPiece == 1 then
        if SubString(chunk, 0, 9) != "WOS2APP2|" then
            set ss_AppExtInvalid = true
        endif
        set position = 9
        set start = 9
    endif
    if length <= start or SubString(chunk, length - 1, length) != "|" then
        set ss_AppExtInvalid = true
    endif
    loop
        exitwhen position >= length or ss_AppExtInvalid
        if SubString(chunk, position, position + 1) == "|" then
            call SaveSystem_AppExtApply(SubString(chunk, start, position))
            set start = position + 1
        endif
        set position = position + 1
    endloop
    set chunk = null
    return false
endfunction

// Читается один раз при старте, только после принятого WOS2APP1.
function SaveSystem_LoadAppExtended takes integer pid returns nothing
    local integer part = 0
    local integer k
    local integer filled
    local string piece
    // Стоковые 'AIxx' и героические способности в игре tooltip не держат: части
    // читаются на десяти носителях APP1; пустая часть завершает данные.
    set ss_AppExtId[0] = 'Amls'
    set ss_AppExtId[1] = 'Aroc'
    set ss_AppExtId[2] = 'Amic'
    set ss_AppExtId[3] = 'Amil'
    set ss_AppExtId[4] = 'Aclf'
    set ss_AppExtId[5] = 'Acmg'
    set ss_AppExtId[6] = 'Adef'
    set ss_AppExtId[7] = 'Adis'
    set ss_AppExtId[8] = 'Afbt'
    set ss_AppExtId[9] = 'Afbk'
    set ss_AppExtChunkCount = 0
    loop
        exitwhen part >= SAVE_APP_EXT_MAX_PARTS
        set k = 0
        loop
            exitwhen k >= 10
            set ss_AppExtSaved[k] = BlzGetAbilityTooltip(ss_AppExtId[k], 0)
            call BlzSetAbilityTooltip(ss_AppExtId[k], "WOS2APP_EMPTY", 0)
            set k = k + 1
        endloop
        call Preloader(SaveSystem_AppExtFilePath(pid, part))
        set filled = 0
        set k = 0
        loop
            exitwhen k >= 10
            set piece = BlzGetAbilityTooltip(ss_AppExtId[k], 0)
            if piece != null and piece != "" and piece != "WOS2APP_EMPTY" then
                if filled == k then
                    set ss_AppExtChunk[ss_AppExtChunkCount] = piece
                    set ss_AppExtChunkCount = ss_AppExtChunkCount + 1
                    set filled = k + 1
                else
                    // Дыра внутри части: дальнейшие куски сместились бы — расширение отвергается.
                    set ss_AppExtInvalid = true
                endif
            endif
            call BlzSetAbilityTooltip(ss_AppExtId[k], ss_AppExtSaved[k], 0)
            set ss_AppExtSaved[k] = null
            set k = k + 1
        endloop
        exitwhen filled == 0
        set part = part + 1
    endloop
    set piece = null
    if ss_AppExtChunkCount == 0 then
        return
    endif
    set ss_AppExtPid = pid
    set ss_AppExtPiece = 0
    loop
        exitwhen ss_AppExtPiece >= ss_AppExtChunkCount
        if ss_AppExtInvalid then
            set ss_AppExtChunk[ss_AppExtPiece] = null
            set ss_AppExtPiece = ss_AppExtPiece + 1
        elseif ss_AppExtTrigger != null then
            call TriggerEvaluate(ss_AppExtTrigger)
        else
            call SaveSystem_AppExtParseChunk()
        endif
    endloop
    set ss_AppExtLoaded = not ss_AppExtInvalid and ss_AppExtHeader and ss_AppExtFooter
endfunction

// Single-record, owner-local Preload reads share the existing APP1 carrier.
private function SaveSystem_ReadSmallProfile takes string path returns string
    local string original = BlzGetAbilityTooltip('Amls', 0)
    local string originalExtra = BlzGetAbilityTooltip('Aroc', 0)
    local string payload
    call BlzSetAbilityTooltip('Amls', SAVE_CHUNK_FREE, 0)
    call BlzSetAbilityTooltip('Aroc', SAVE_CHUNK_FREE, 0)
    call Preloader(path)
    set payload = BlzGetAbilityTooltip('Amls', 0)
    // 09.12e: optional second record of the same file (UI profile: achievements).
    set ss_SmallProfileExtra = BlzGetAbilityTooltip('Aroc', 0)
    call BlzSetAbilityTooltip('Amls', original, 0)
    call BlzSetAbilityTooltip('Aroc', originalExtra, 0)
    return payload
endfunction

// The optional sidecar is bound to the same APP1 games/wins snapshot.
private function SaveSystem_LoadAppTrainDeaths takes integer pid returns nothing
    local string path = SAVE_FOLDER + "WOS2_apptrain1_" + I2S(ss_IdentityKeyA[pid]) + "_" + I2S(ss_IdentityKeyB[pid]) + ".txt"
    local string payload = SaveSystem_ReadSmallProfile(path)
    local integer games
    local integer wins
    local integer deaths
    local integer checksum
    set ss_AppTrainDeaths = -1
    if SubString(payload, 0, 11) != "WOS2TRAIN1|" then
        return
    endif
    set payload = SubString(payload, 11, StringLength(payload))
    if SubString(payload, 0, 2) != "T," or not SaveSystem_LocalPayloadHasFields(payload, 4) then
        return
    endif
    set ss_LocalPayloadPos = 2
    set games = SaveSystem_LocalPayloadNextInt(payload)
    set wins = SaveSystem_LocalPayloadNextInt(payload)
    set deaths = SaveSystem_LocalPayloadNextInt(payload)
    set checksum = SaveSystem_LocalPayloadNextInt(payload)
    if games == ss_AppGames and wins == ss_AppWins and deaths >= 0 and checksum == SaveSystem_LocalChecksum(pid, deaths, SaveSystem_LocalChecksum(pid, games, wins)) then
        set ss_AppTrainDeaths = deaths
    endif
endfunction

function SaveSystem_LoadAppProfile takes integer pid returns nothing
    local integer index = 0
    local integer position = 9
    local integer start = 9
    local integer totalGames = 0
    local integer totalWins = 0
    local string buffer = ""
    local string part
    // Простые setter-носители FileIO. Все исходные tooltip возвращаются до разбора.
    set ss_AppCarrier[0] = 'Amls'
    set ss_AppCarrier[1] = 'Aroc'
    set ss_AppCarrier[2] = 'Amic'
    set ss_AppCarrier[3] = 'Amil'
    set ss_AppCarrier[4] = 'Aclf'
    set ss_AppCarrier[5] = 'Acmg'
    set ss_AppCarrier[6] = 'Adef'
    set ss_AppCarrier[7] = 'Adis'
    set ss_AppCarrier[8] = 'Afbt'
    set ss_AppCarrier[9] = 'Afbk'
    loop
        exitwhen index >= 10
        set ss_AppOriginalTooltip[index] = BlzGetAbilityTooltip(ss_AppCarrier[index], 0)
        call BlzSetAbilityTooltip(ss_AppCarrier[index], "WOS2APP_EMPTY", 0)
        set index = index + 1
    endloop
    call Preloader(SaveSystem_AppFilePath(pid))
    set index = 0
    loop
        exitwhen index >= 10
        set part = BlzGetAbilityTooltip(ss_AppCarrier[index], 0)
        if part != "WOS2APP_EMPTY" then
            set buffer = buffer + part
        endif
        call BlzSetAbilityTooltip(ss_AppCarrier[index], ss_AppOriginalTooltip[index], 0)
        set ss_AppOriginalTooltip[index] = null
        set index = index + 1
    endloop
    if buffer == "" then
        return
    endif
    if StringLength(buffer) > 2400 or SubString(buffer, 0, 9) != "WOS2APP1|" or SubString(buffer, StringLength(buffer) - 1, StringLength(buffer)) != "|" then
        set ss_AppInvalid = true
        return
    endif
    loop
        exitwhen position >= StringLength(buffer)
        if SubString(buffer, position, position + 1) == "|" then
            call SaveSystem_AppApplyPayload(pid, SubString(buffer, start, position))
            set start = position + 1
        endif
        set position = position + 1
    endloop
    set index = 0
    loop
        exitwhen index >= ss_AppHeroCount
        set totalGames = totalGames + ss_AppHeroGames[index]
        set totalWins = totalWins + ss_AppHeroWins[index]
        set index = index + 1
    endloop
    if not ss_AppHeader or not ss_AppFooter or totalGames != ss_AppGames or totalWins != ss_AppWins then
        set ss_AppInvalid = true
    endif
    set ss_AppLoaded = not ss_AppInvalid and ss_AppGames > 0
    if not ss_AppLoaded then
        set ss_AppHeroCount = 0
        set ss_AppGames = 0
        set ss_AppWins = 0
    else
        call SaveSystem_LoadAppExtended(pid)
        call SaveSystem_LoadAppTrainDeaths(pid)
    endif
endfunction

// Индекс героя в расширенном профиле WOS App или -1.
function SaveSystem_AppExtHero takes integer heroId returns integer
    if not ss_AppExtLoaded then
        return -1
    endif
    return SaveSystem_AppFindHero(heroId)
endfunction

// Название текущего сезона из WOS App ("" — сезонных данных нет).
function SaveSystem_GetSeasonName takes nothing returns string
    if ss_AppExtLoaded and ss_AppSeasonId > 0 then
        return ss_AppSeasonName
    endif
    return ""
endfunction

function SaveSystem_GetSeasonId takes nothing returns integer
    if ss_AppExtLoaded then
        return ss_AppSeasonId
    endif
    return 0
endfunction

// Есть ли сезонная запись героя (иначе UI показывает винрейт за всё время).
function SaveSystem_HasHeroSeason takes player whichPlayer, integer heroId returns boolean
    local integer record
    if whichPlayer != GetLocalPlayer() then
        return false
    endif
    set record = SaveSystem_AppExtHero(heroId)
    return record >= 0 and ss_AppWHas[record]
endfunction

// field: 0 — игры текущего сезона, 1 — победы, 2 — средний WR x100 (-1 нет сезонов с 5+ играми), 3 — число таких сезонов.
function SaveSystem_GetHeroSeasonValue takes player whichPlayer, integer heroId, integer field returns integer
    local integer record
    if whichPlayer != GetLocalPlayer() then
        return 0
    endif
    set record = SaveSystem_AppExtHero(heroId)
    if record < 0 or not ss_AppWHas[record] then
        if field == 2 then
            return -1
        endif
        return 0
    endif
    if field == 0 then
        return ss_AppSeasonGames[record]
    elseif field == 1 then
        return ss_AppSeasonWins[record]
    elseif field == 3 then
        return ss_AppSeasonCounted[record]
    endif
    if ss_AppSeasonCounted[record] == 0 then
        return -1
    endif
    return ss_AppSeasonAvg[record]
endfunction

function SaveSystem_GetHeroSeasonGames takes player whichPlayer, integer heroId returns integer
    return SaveSystem_GetHeroSeasonValue(whichPlayer, heroId, 0)
endfunction

function SaveSystem_GetHeroSeasonWins takes player whichPlayer, integer heroId returns integer
    return SaveSystem_GetHeroSeasonValue(whichPlayer, heroId, 1)
endfunction

function SaveSystem_GetHeroSeasonAvgWr100 takes player whichPlayer, integer heroId returns integer
    return SaveSystem_GetHeroSeasonValue(whichPlayer, heroId, 2)
endfunction

function SaveSystem_HasAppProfile takes nothing returns boolean
    return ss_AppLoaded
endfunction

function SaveSystem_CareerSource takes nothing returns string
    if ss_AppLoaded then
        return "WOSApp"
    endif
    return "Local"
endfunction

function SaveSystem_HeroCareerSource takes integer heroId returns string
    if ss_AppLoaded and SaveSystem_AppFindHero(heroId) >= 0 then
        return "WOSApp"
    endif
    return "Local"
endfunction

function SaveSystem_GetLocalGames takes nothing returns integer
    return ss_LocalGames
endfunction

function SaveSystem_GetLocalTrainDeaths takes nothing returns integer
    return ss_LocalTrainDeaths
endfunction

// App stats and local saves can contain the same matches. Use the active
// career source, falling back to the local count when the app has no telemetry.
function SaveSystem_GetCareerTrainDeaths takes nothing returns integer
    if ss_AppLoaded and ss_AppTrainDeaths >= 0 then
        return ss_AppTrainDeaths
    endif
    return ss_LocalTrainDeaths
endfunction

function SaveSystem_GetLocalWins takes nothing returns integer
    return ss_LocalWins
endfunction

function SaveSystem_GetLocalHeroGames takes integer heroId returns integer
    local integer record = SaveSystem_LocalFindHero(heroId)
    if record >= 0 then
        return ss_LocalHeroGames[record]
    endif
    return 0
endfunction

function SaveSystem_GetLocalHeroWins takes integer heroId returns integer
    local integer record = SaveSystem_LocalFindHero(heroId)
    if record >= 0 then
        return ss_LocalHeroWins[record]
    endif
    return 0
endfunction

function SaveSystem_LoadOwnCareerAtFinish takes nothing returns nothing
    local integer pid = GetPlayerId(GetLocalPlayer())
    local string originalTooltip = BlzGetAbilityTooltip(SAVE_ABILITY, 0)
    local string buffer
    local integer rejected
    if not IsGamePlayerSlot(pid) or ss_LocalLoadFinished then
        return
    endif
    set ss_LocalOwnerPid = pid
    call SaveSystem_EnsureIdentity(pid)
    call SaveSystem_LocalResetProfile()
    set buffer = SaveSystem_ChunkRead(SaveSystem_LocalFilePath(pid))
    if buffer == "" then
        set buffer = SAVE_LOCAL_EMPTY
    endif
    // Restore the shared object-data field before parsing any local payload.
    call BlzSetAbilityTooltip(SAVE_ABILITY, originalTooltip, 0)
    call SaveSystem_LocalCareerParseBuffer(buffer)
    if buffer != SAVE_LOCAL_EMPTY and (not ss_LocalHeaderLoaded or ss_LocalRejectedRecordCount > 0 or (ss_LocalFooterRequired and not ss_LocalFooterLoaded)) then
        // Preserve a damaged/unreadable existing file instead of overwriting it
        // with a one-game profile. Never expose a partially loaded career.
        set rejected = ss_LocalRejectedRecordCount + 1
        call SaveSystem_LocalResetProfile()
        set ss_LocalRejectedRecordCount = rejected
        set ss_LocalLoadFailed = true
    else
        set ss_LocalLegacyImported = (ss_LocalImportZeroKeys or ss_LocalImportLegacyKeys) and ss_LocalHeaderLoaded
    endif
    set ss_LocalImportZeroKeys = false
    set ss_LocalImportLegacyKeys = false
    call SaveSystem_LoadAppProfile(pid)
    set ss_LocalLoadFinished = true
endfunction

function SaveSystem_LocalApplyPendingMatch takes nothing returns nothing
    local integer heroRecord
    local integer itemRecord
    local integer slot = 0
    local integer previous
    local integer itemId
    local integer kd100
    local boolean duplicate
    set ss_LocalGames = ss_LocalGames + 1
    if ss_LocalPendingWin then
        set ss_LocalWins = ss_LocalWins + 1
    endif
    set ss_LocalTrainDeaths = ss_LocalTrainDeaths + ss_MatchTrainDeaths[GetPlayerId(GetLocalPlayer())]
    if ss_LocalMatchHeroId == 0 then
        return
    endif
    set heroRecord = SaveSystem_LocalEnsureHero(ss_LocalMatchHeroId)
    if heroRecord < 0 then
        return
    endif
    set ss_LocalHeroGames[heroRecord] = ss_LocalHeroGames[heroRecord] + 1
    if ss_LocalPendingWin then
        set ss_LocalHeroWins[heroRecord] = ss_LocalHeroWins[heroRecord] + 1
    endif
    set ss_LocalHeroRoundWins[heroRecord] = ss_LocalHeroRoundWins[heroRecord] + ss_LocalMatchRoundWins
    set ss_LocalHeroRoundLosses[heroRecord] = ss_LocalHeroRoundLosses[heroRecord] + ss_LocalMatchRoundLosses
    if ss_LocalMatchKills >= 0 and ss_LocalMatchDeaths >= 0 then
        if ss_LocalHeroCombatGames[heroRecord] == 0 or ss_LocalMatchDeaths < ss_LocalHeroBestDeaths[heroRecord] then
            set ss_LocalHeroBestDeaths[heroRecord] = ss_LocalMatchDeaths
        endif
        set ss_LocalHeroCombatGames[heroRecord] = ss_LocalHeroCombatGames[heroRecord] + 1
        set ss_LocalHeroTotalKills[heroRecord] = ss_LocalHeroTotalKills[heroRecord] + ss_LocalMatchKills
        set ss_LocalHeroTotalDeaths[heroRecord] = ss_LocalHeroTotalDeaths[heroRecord] + ss_LocalMatchDeaths
        if ss_LocalMatchKills > ss_LocalHeroBestKills[heroRecord] then
            set ss_LocalHeroBestKills[heroRecord] = ss_LocalMatchKills
        endif
        if ss_LocalMatchDeaths <= 0 then
            set kd100 = ss_LocalMatchKills*100
        else
            set kd100 = ss_LocalMatchKills*100/ss_LocalMatchDeaths
        endif
        if kd100 > ss_LocalHeroBestKd100[heroRecord] then
            set ss_LocalHeroBestKd100[heroRecord] = kd100
        endif
    endif
    loop
        exitwhen slot >= 6
        set itemId = ss_LocalMatchBuild[slot]
        set ss_LocalLastBuild[heroRecord*6 + slot] = itemId
        if itemId != 0 and not SaveSystem_LocalIsIgnoredItem(itemId) then
            set duplicate = false
            set previous = 0
            loop
                exitwhen previous >= slot
                if ss_LocalMatchBuild[previous] == itemId then
                    set duplicate = true
                    set previous = slot
                else
                    set previous = previous + 1
                endif
            endloop
            if not duplicate then
                set itemRecord = SaveSystem_LocalEnsureItem(ss_LocalMatchHeroId, itemId)
                if itemRecord >= 0 then
                    set ss_LocalItemFinalGames[itemRecord] = ss_LocalItemFinalGames[itemRecord] + 1
                    set ss_LocalItemUsedGames[itemRecord] = ss_LocalItemUsedGames[itemRecord] + 1
                    if ss_LocalPendingWin then
                        set ss_LocalItemFinalWins[itemRecord] = ss_LocalItemFinalWins[itemRecord] + 1
                        set ss_LocalItemUsedWins[itemRecord] = ss_LocalItemUsedWins[itemRecord] + 1
                    endif
                endif
            endif
        endif
        set slot = slot + 1
    endloop
endfunction

// Local cosmetic settings use a separate per-owner Preload file so game-end
// hotkey exports and WOS App writes cannot erase a visit or change of theme.
function SaveSystem_HasNewUI takes nothing returns boolean
    return ss_UINoticeSeen < WOS_UI_NOTICE_REVISION
endfunction

function SaveSystem_UIWinterGames takes nothing returns integer
    return ss_UISeasonGames
endfunction

function SaveSystem_UIWinterUnlocked takes nothing returns boolean
    return ss_UISeasonGames >= WOS_UI_WINTER_MATCHES
endfunction

private function SaveSystem_HasPermanentWinterUI takes nothing returns boolean
    return SaveSystem_UIWinterUnlocked() or SaveSystem_HasInstantUI(GetPlayerId(GetLocalPlayer()))
endfunction

function SaveSystem_HasNewWinterUI takes nothing returns boolean
    return SaveSystem_HasPermanentWinterUI() and not ss_UIWinterNoticeSeen
endfunction

function SaveSystem_RefreshUIProfile takes nothing returns nothing
    local boolean newUI = SaveSystem_HasNewUI()
    local boolean newWinter = SaveSystem_HasNewWinterUI()
    local boolean unlocked = TestMode or SaveSystem_HasPermanentWinterUI()
    if ss_UIVisitBadge == null then
        return
    endif
    call BlzFrameSetVisible(ss_UIVisitBadge, newUI)
    call BlzFrameSetVisible(ss_UIUnlockBadge, newWinter and not newUI)
    call BlzFrameSetVisible(ss_UIStylesBadge, newWinter)
    if WUI_ThemeIsWinter() then
        call BlzFrameSetText(ss_UIGoldStatus, "|cffcbd4deAvailable|r")
        call BlzFrameSetText(ss_UIWinterStatus, "|cff9be5b4Active|r")
    else
        call BlzFrameSetText(ss_UIGoldStatus, "|cff9be5b4Active|r")
        if unlocked then
            call BlzFrameSetText(ss_UIWinterStatus, "|cffcbd4deAvailable|r")
        else
            if SaveSystem_IsUIVip(GetPlayerId(GetLocalPlayer())) then
                call BlzFrameSetText(ss_UIWinterStatus, "|cffdbe7f3Locked   " + I2S(SaveSystem_UIWinterGames()) + " / " + I2S(WOS_UI_WINTER_MATCHES) + " matches|r  |cffffd36bVIP x2|r")
            else
                call BlzFrameSetText(ss_UIWinterStatus, "|cffdbe7f3Locked   " + I2S(SaveSystem_UIWinterGames()) + " / " + I2S(WOS_UI_WINTER_MATCHES) + " matches|r")
            endif
        endif
    endif
    call BlzFrameSetEnable(ss_UIWinterButton, unlocked)
endfunction

function SaveSystem_BindUIProfile takes framehandle visitBadge, framehandle unlockBadge, framehandle stylesBadge, framehandle winterButton, framehandle goldStatus, framehandle winterStatus returns nothing
    set ss_UIVisitBadge = visitBadge
    set ss_UIUnlockBadge = unlockBadge
    set ss_UIStylesBadge = stylesBadge
    set ss_UIWinterButton = winterButton
    set ss_UIGoldStatus = goldStatus
    set ss_UIWinterStatus = winterStatus
    call SaveSystem_RefreshUIProfile()
endfunction

// Bound to both hashes of the canonical lobby nickname. The mask keeps
// the count out of plain text and the tag detects changes or a renamed file.
private function SaveSystem_UIProfileMask takes string owner returns integer
    return SaveSystem_PositiveModulo(StringHash("WOS2:UI2:5831:MASK:" + owner), 997)
endfunction

private function SaveSystem_UIProfileRecord takes string owner, integer seen, integer encodedGames, integer winterSeen, integer theme returns string
    local string body = WOS_UI_PROFILE_PREFIX + "U," + I2S(seen) + "," + I2S(encodedGames) + "," + I2S(winterSeen) + "," + I2S(theme)
    return body + "," + I2S(StringHash("WOS2:UI2:2693:TAG:" + owner + ":" + body))
endfunction

// 09.12e: achievements live in the UI profile file as a second record ('Aroc'):
// Snowball Sniper = snowball hits on other players' heroes -> New Year Hat (STYLES).
// Masked and tagged by the owner's identity like the Winter UI count. TEST mode
// progress stays in memory (ss_AchSnowHits); only ss_AchSnowSaved is ever written.
globals
    constant integer WOS_ACH_SNOWBALL_GOAL = 50
    private constant string WOS_ACH_PREFIX = "WOS2ACH1|"
    private integer ss_AchSnowHits = 0
    private integer ss_AchSnowSaved = 0
endglobals

private function SaveSystem_AchMask takes string owner returns integer
    return SaveSystem_PositiveModulo(StringHash("WOS2:ACH:7417:MASK:" + owner), 9973)
endfunction

private function SaveSystem_AchRecord takes string owner, integer encodedHits returns string
    local string body = WOS_ACH_PREFIX + "A," + I2S(encodedHits)
    return body + "," + I2S(StringHash("WOS2:ACH:3301:TAG:" + owner + ":" + body))
endfunction

private function SaveSystem_AchParse takes string owner, string payload returns nothing
    local integer prefix = StringLength(WOS_ACH_PREFIX)
    local string fields
    local integer encoded
    local integer hits
    if SubString(payload, 0, prefix) != WOS_ACH_PREFIX then
        return
    endif
    set fields = SubString(payload, prefix, StringLength(payload))
    if SubString(fields, 0, 2) == "A," and SaveSystem_LocalPayloadHasFields(fields, 2) then
        set ss_LocalPayloadPos = 2
        set encoded = SaveSystem_LocalPayloadNextInt(fields)
        set hits = SaveSystem_PositiveModulo(encoded - SaveSystem_AchMask(owner), 9973)
        if encoded >= 0 and encoded < 9973 and hits <= WOS_ACH_SNOWBALL_GOAL and payload == SaveSystem_AchRecord(owner, encoded) then
            set ss_AchSnowSaved = hits
            set ss_AchSnowHits = IMaxBJ(ss_AchSnowHits, hits)
        endif
    endif
endfunction

private function SaveSystem_WriteUIProfile takes nothing returns nothing
    local integer pid = GetPlayerId(GetLocalPlayer())
    local string owner = I2S(ss_IdentityKeyA[pid]) + "_" + I2S(ss_IdentityKeyB[pid])
    local integer winterSeen = 0
    local integer theme = 1
    local string payload
    if ss_UIProfilePath == null then
        return
    endif
    if ss_UIWinterNoticeSeen then
        set winterSeen = 1
    endif
    if ss_UIWinterSelected then
        set theme = 2
    endif
    set payload = SaveSystem_UIProfileRecord(owner, ss_UINoticeSeen, ModuloInteger(ss_UISeasonGames + SaveSystem_UIProfileMask(owner), 997), winterSeen, theme)
    call PreloadGenClear()
    call PreloadGenStart()
    call Preload("\")\ncall BlzSetAbilityTooltip('Amls',\"" + payload + "\",0)\n//")
    set payload = SaveSystem_AchRecord(owner, ModuloInteger(ss_AchSnowSaved + SaveSystem_AchMask(owner), 9973))
    call Preload("\")\ncall BlzSetAbilityTooltip('Aroc',\"" + payload + "\",0)\n//")
    call PreloadGenEnd(ss_UIProfilePath)
    call PreloadGenClear()
    call SaveSystem_RefreshUIProfile()
endfunction

function SaveSystem_LoadUIProfile takes nothing returns nothing
    local integer pid = GetPlayerId(GetLocalPlayer())
    local integer prefix = StringLength(WOS_UI_PROFILE_PREFIX)
    local string owner
    local string payload
    local string fields
    local integer seen
    local integer games = 0
    local integer encodedGames
    local integer winterSeen
    local integer theme
    local boolean legacy = false
    local boolean valid = false
    local integer fieldCount = 5
    if ss_UIProfilePath != null or not IsGamePlayerSlot(pid) then
        return
    endif
    call SaveSystem_EnsureIdentity(pid)
    set owner = I2S(ss_IdentityKeyA[pid]) + "_" + I2S(ss_IdentityKeyB[pid])
    set ss_UIProfilePath = SAVE_FOLDER + "WOS2_ui2_" + owner + ".txt"
    set ss_UIVisitRecorded = SaveSystem_ChunkRead(WOS_UI_NOTICE_FILE) == I2S(WOS_UI_NOTICE_REVISION)
    if ss_UIVisitRecorded then
        set ss_UINoticeSeen = WOS_UI_NOTICE_REVISION
    endif
    set payload = SaveSystem_ReadSmallProfile(ss_UIProfilePath)
    call SaveSystem_AchParse(owner, ss_SmallProfileExtra)
    if payload == SAVE_CHUNK_FREE then
        // Import acknowledgement and appearance only. A legacy count was editable.
        set payload = SaveSystem_ReadSmallProfile(SAVE_FOLDER + "WOS2_ui037_" + owner + ".txt")
        set legacy = SubString(payload, 0, prefix) == "WOS2UI1|"
        set fieldCount = 4
    endif
    if legacy or SubString(payload, 0, prefix) == WOS_UI_PROFILE_PREFIX then
        set fields = SubString(payload, prefix, StringLength(payload))
        if SubString(fields, 0, 2) == "U," and SaveSystem_LocalPayloadHasFields(fields, fieldCount) then
            set ss_LocalPayloadPos = 2
            set seen = SaveSystem_LocalPayloadNextInt(fields)
            set encodedGames = SaveSystem_LocalPayloadNextInt(fields)
            set winterSeen = SaveSystem_LocalPayloadNextInt(fields)
            set theme = SaveSystem_LocalPayloadNextInt(fields)
            if legacy then
                set valid = encodedGames >= 0 and encodedGames <= WOS_UI_WINTER_MATCHES
            else
                set games = SaveSystem_PositiveModulo(encodedGames - SaveSystem_UIProfileMask(owner), 997)
                set valid = encodedGames >= 0 and encodedGames < 997 and games <= WOS_UI_WINTER_MATCHES and payload == SaveSystem_UIProfileRecord(owner, seen, encodedGames, winterSeen, theme)
            endif
            if valid and seen >= 0 and winterSeen >= 0 and winterSeen <= 1 and theme >= 1 and theme <= 2 then
                set ss_UINoticeSeen = IMaxBJ(ss_UINoticeSeen, seen)
                set ss_UISeasonGames = games
                set ss_UIWinterNoticeSeen = SaveSystem_HasPermanentWinterUI() and winterSeen == 1
                set ss_UIWinterSelected = ss_UIWinterNoticeSeen and theme == 2
                call WUI_ApplyTheme(ss_UIWinterSelected)
            endif
        endif
    endif
    call SaveSystem_RefreshUIProfile()
endfunction

// 09.12e, local API (UI window ACHIEVEMENTS / STYLES, snowball hits).
function SaveSystem_SnowballHits takes nothing returns integer
    call SaveSystem_LoadUIProfile()
    return ss_AchSnowHits
endfunction

function SaveSystem_HatUnlocked takes nothing returns boolean
    return SaveSystem_SnowballHits() >= WOS_ACH_SNOWBALL_GOAL
endfunction

// 09.12f: real games always write; TEST writes only for the developer nickname
// (ThunderGear), like the permanent Winter UI choice that TEST also saves.
function SaveSystem_SnowballSaves takes nothing returns boolean
    return not TestMode or SaveSystem_NickOf(GetPlayerId(GetLocalPlayer())) == "thundergear"
endfunction

// One more hit for the local player; returns the new count (no change at the goal).
function SaveSystem_AddSnowballHit takes nothing returns integer
    call SaveSystem_LoadUIProfile()
    if ss_AchSnowHits >= WOS_ACH_SNOWBALL_GOAL then
        return ss_AchSnowHits
    endif
    set ss_AchSnowHits = ss_AchSnowHits + 1
    if SaveSystem_SnowballSaves() and ss_UIProfilePath != null then
        set ss_AchSnowSaved = ss_AchSnowHits
        call SaveSystem_WriteUIProfile()
    endif
    return ss_AchSnowHits
endfunction

// TEST only ("-snow N"): in memory, written only for ThunderGear (SaveSystem_SnowballSaves).
function SaveSystem_TestSnowballHits takes integer hits returns nothing
    call SaveSystem_LoadUIProfile()
    if TestMode then
        set ss_AchSnowHits = IMaxBJ(0, IMinBJ(WOS_ACH_SNOWBALL_GOAL, hits))
        if SaveSystem_SnowballSaves() and ss_UIProfilePath != null then
            set ss_AchSnowSaved = ss_AchSnowHits
            call SaveSystem_WriteUIProfile()
        endif
    endif
endfunction

function SaveSystem_MarkUIOpened takes nothing returns nothing
    local boolean changed
    call SaveSystem_LoadUIProfile()
    if ss_UIProfilePath == null then
        return
    endif
    set changed = SaveSystem_HasNewUI() or SaveSystem_HasNewWinterUI()
    if not ss_UIVisitRecorded then
        // The notice follows this installation even when WE uses a different nickname.
        call PreloadGenClear()
        call PreloadGenStart()
        call SaveSystem_ChunkBegin(I2S(WOS_UI_NOTICE_REVISION))
        call SaveSystem_ChunkFlush(WOS_UI_NOTICE_FILE)
        call PreloadGenClear()
        set ss_UIVisitRecorded = true
    endif
    if changed then
        set ss_UINoticeSeen = WOS_UI_NOTICE_REVISION
        if SaveSystem_HasPermanentWinterUI() then
            set ss_UIWinterNoticeSeen = true
        endif
        call SaveSystem_WriteUIProfile()
    endif
endfunction

// Set once on the shared match-finalization path after checking the hero and match rules.
function SaveSystem_SetWinterMatchEligible takes integer pid, boolean eligible returns nothing
    set ss_UIWinterMatchEligible[pid] = eligible
endfunction

function SaveSystem_ChooseUITheme takes boolean winter returns boolean
    local boolean permanent
    call SaveSystem_LoadUIProfile()
    set permanent = SaveSystem_HasPermanentWinterUI()
    if TestMode and not permanent then
        // A test choice affects this match only, even if a UI visit is saved later.
        call WUI_ApplyTheme(winter)
        call SaveSystem_RefreshUIProfile()
        return true
    endif
    if ss_UIProfilePath == null or (winter and not permanent) then
        return false
    endif
    if winter != ss_UIWinterSelected or (winter and not ss_UIWinterNoticeSeen) then
        set ss_UIWinterSelected = winter
        if winter then
            set ss_UIWinterNoticeSeen = true
        endif
        call WUI_ApplyTheme(winter)
        call SaveSystem_WriteUIProfile()
    endif
    return true
endfunction

// This profile is independent of the local career. A rejected career keeps
// its result pending, so track Winter credit once per match here.
private function SaveSystem_RecordWinterMatch takes integer pid returns nothing
    if ss_UIWinterResultHandled or not ss_UIWinterMatchEligible[pid] then
        return
    endif
    set ss_UIWinterResultHandled = true
    call SaveSystem_LoadUIProfile()
    if SaveSystem_UIWinterUnlocked() then
        return
    endif
    if SaveSystem_IsUIVip(pid) then
        set ss_UISeasonGames = IMinBJ(WOS_UI_WINTER_MATCHES, ss_UISeasonGames + 2)
    else
        set ss_UISeasonGames = ss_UISeasonGames + 1
    endif
    call SaveSystem_WriteUIProfile()
endfunction

function SaveSystem_WriteOwnCareerAtFinish takes nothing returns nothing
    local integer pid = GetPlayerId(GetLocalPlayer())
    local integer checksum
    local integer record = 0
    local integer slot
    if not IsGamePlayerSlot(pid) then
        return
    endif
    call SaveSystem_RecordWinterMatch(pid)
    if not ss_LocalResultPending then
        return
    endif

    // Idempotent fallback only: do not re-read an already cached Preloader path.
    call SaveSystem_LoadOwnCareerAtFinish()
    if ss_LocalLoadFailed then
        return
    endif
    call SaveSystem_LocalApplyPendingMatch()
    set checksum = SaveSystem_LocalChecksum(pid, ss_LocalGames, ss_LocalWins)

    call PreloadGenClear()
    call PreloadGenStart()
    call SaveSystem_WriteLocalHeader()
    call SaveSystem_WriteLocalPayload("A," + I2S(ss_LocalGames) + "," + I2S(ss_LocalWins) + "," + I2S(checksum))
    set ss_LocalSavedRecordCount = 1
    call SaveSystem_WriteLocalPayload("N," + ss_Nickname[pid])
    call SaveSystem_WriteLocalPayload("T," + I2S(ss_LocalTrainDeaths) + "," + I2S(SaveSystem_LocalChecksum(pid, ss_LocalTrainDeaths, 7)))
    set ss_LocalSavedRecordCount = 2
    loop
        exitwhen record >= ss_LocalHeroCount
        set checksum = SaveSystem_LocalHeroChecksum(pid, ss_LocalHeroId[record], ss_LocalHeroGames[record], ss_LocalHeroWins[record], ss_LocalHeroRoundWins[record], ss_LocalHeroRoundLosses[record], ss_LocalHeroCombatGames[record], ss_LocalHeroTotalKills[record], ss_LocalHeroTotalDeaths[record], ss_LocalHeroBestKills[record], ss_LocalHeroBestDeaths[record], ss_LocalHeroBestKd100[record])
        call SaveSystem_WriteLocalPayload("H," + I2S(ss_LocalHeroId[record]) + "," + I2S(ss_LocalHeroGames[record]) + "," + I2S(ss_LocalHeroWins[record]) + "," + I2S(ss_LocalHeroRoundWins[record]) + "," + I2S(ss_LocalHeroRoundLosses[record]) + "," + I2S(ss_LocalHeroCombatGames[record]) + "," + I2S(ss_LocalHeroTotalKills[record]) + "," + I2S(ss_LocalHeroTotalDeaths[record]) + "," + I2S(ss_LocalHeroBestKills[record]) + "," + I2S(ss_LocalHeroBestDeaths[record]) + "," + I2S(ss_LocalHeroBestKd100[record]) + "," + I2S(checksum))
        set ss_LocalSavedRecordCount = ss_LocalSavedRecordCount + 1
        set slot = 0
        loop
            exitwhen slot >= 6
            if ss_LocalLastBuild[record*6 + slot] != 0 then
                set checksum = SaveSystem_LocalBuildChecksum(pid, ss_LocalHeroId[record], slot, ss_LocalLastBuild[record*6 + slot])
                call SaveSystem_WriteLocalPayload("B," + I2S(ss_LocalHeroId[record]) + "," + I2S(slot) + "," + I2S(ss_LocalLastBuild[record*6 + slot]) + "," + I2S(checksum))
                set ss_LocalSavedRecordCount = ss_LocalSavedRecordCount + 1
            endif
            set slot = slot + 1
        endloop
        set record = record + 1
    endloop
    set record = 0
    loop
        exitwhen record >= ss_LocalItemCount
        set checksum = SaveSystem_LocalItemChecksum(pid, ss_LocalItemHeroId[record], ss_LocalItemId[record], ss_LocalItemFinalGames[record], ss_LocalItemFinalWins[record], ss_LocalItemUsedGames[record], ss_LocalItemUsedWins[record])
        call SaveSystem_WriteLocalPayload("I," + I2S(ss_LocalItemHeroId[record]) + "," + I2S(ss_LocalItemId[record]) + "," + I2S(ss_LocalItemFinalGames[record]) + "," + I2S(ss_LocalItemFinalWins[record]) + "," + I2S(ss_LocalItemUsedGames[record]) + "," + I2S(ss_LocalItemUsedWins[record]) + "," + I2S(checksum))
        set ss_LocalSavedRecordCount = ss_LocalSavedRecordCount + 1
        set record = record + 1
    endloop
    // Version 6 requires an end marker, so a truncated tooltip/file cannot silently
    // replace a complete career with just its surviving first records.
    call SaveSystem_WriteLocalPayload("E," + I2S(ss_LocalSavedRecordCount) + "," + I2S(SaveSystem_LocalChecksum(pid, ss_LocalSavedRecordCount, 0)))
    call SaveSystem_ChunkFlush(SaveSystem_LocalFilePath(pid))
    call PreloadGenClear()

    set ss_LocalSaveWritten = true
    set ss_LocalResultPending = false
    set ss_LocalMatchHeroId = 0
    set ss_LocalMatchKills = 0
    set ss_LocalMatchDeaths = 0
    set ss_LocalMatchRoundWins = 0
    set ss_LocalMatchRoundLosses = 0
endfunction

// ===== Checkpoint 27b: UI settings (hotkeys, camera, last track) =====
function SaveSystem_SettingsFilePath takes integer pid returns string
    call SaveSystem_EnsureIdentity(pid)
    return SAVE_FOLDER + SAVE_SETTINGS_PREFIX + I2S(ss_IdentityKeyA[pid]) + "_" + I2S(ss_IdentityKeyB[pid]) + ".txt"
endfunction

function SaveSystem_WriteSettingsRecord takes string record returns nothing
    call SaveSystem_ChunkAdd(record + "|")
endfunction

// Local file write (match end, or the Save Settings button). Local only:
// PreloadGen touches no handles and nothing synced.
function SaveSystem_WriteSettingsFile takes nothing returns nothing
    local integer pid = GetPlayerId(GetLocalPlayer())
    local string data
    local integer index = 0
    local integer start = 0
    if not IsGamePlayerSlot(pid) then
        return
    endif
    set data = WUI_SavedSettingsString(pid) + "C," + I2S(R2I(CameraSetup[pid])) + "|M," + I2S(LocalMp3Player_GetCurrent(pid)) + "|S," + I2S(WUI_HudModeOf[pid]) + "|V," + I2S(IntegerTertiaryOp(WUI_VoiceOff[pid], 0, 1)) + "|A," + I2S(IntegerTertiaryOp(WUI_AutoSelectHero[pid], 1, 0)) + "|" + WUI_SettingsUIRecord(pid) + "F," + I2S(IntegerTertiaryOp(ShopFastBuy[pid], 1, 0) + IntegerTertiaryOp(ShopFastSell[pid], 2, 0)) + "|R," + I2S(IntegerTertiaryOp(MultiSelect_TogetherOf(pid), 1, 0)) + "|T," + I2S(WUI_MotionPrefsCode(pid)) + "|P," + I2S(IntegerTertiaryOp(WUI_CamFollowPref[pid], 1, 0)) + "|"
    call PreloadGenClear()
    call PreloadGenStart()
    call SaveSystem_ChunkBegin(SAVE_SETTINGS_FORMAT)
    loop
        exitwhen index >= StringLength(data)
        if SubString(data, index, index + 1) == "|" then
            call SaveSystem_WriteSettingsRecord(SubString(data, start, index))
            set start = index + 1
        endif
        set index = index + 1
    endloop
    call SaveSystem_ChunkFlush(SaveSystem_SettingsFilePath(pid))
    call PreloadGenClear()
endfunction

function SaveSystem_WriteSettings takes nothing returns nothing
    if ss_SettingsWritten or not ss_SettingsReadReady then
        return
    endif
    call SaveSystem_WriteSettingsFile()
    set ss_SettingsWritten = true
endfunction

//==============================================================================
// SAVE SETTINGS BUTTON (top-right row, right of Hide UI)
// The frame click sends a request; the existing sync event creates cooldown
// timers on every client. Only the requesting client writes its file and greys
// its own button for SAVE_BUTTON_COOLDOWN seconds.
//==============================================================================
globals
    framehandle ss_ResetButton = null
    boolean array ss_HotkeysReset
    framehandle ss_SaveButton = null
    boolean array ss_SaveButtonBusy
    timer array ss_SaveButtonTimer
    constant real SAVE_BUTTON_COOLDOWN = 3.00
    // Footer buttons of the Hotkeys menu (Save / Reset Keys).
    constant real SAVE_FOOTER_W = 0.090
    constant real SAVE_FOOTER_H = 0.022
endglobals

function SaveSystem_SaveButtonReady takes nothing returns nothing
    local timer t = GetExpiredTimer()
    local integer pid = 0
    loop
        exitwhen pid >= 16 or ss_SaveButtonTimer[pid] == t
        set pid = pid + 1
    endloop
    if pid >= 16 then
        set t = null
        return
    endif
    set ss_SaveButtonBusy[pid] = false
    if GetLocalPlayer() == Player(pid) then
        call BlzFrameSetEnable(ss_SaveButton, true)
        call WUI_SetButtonCaption(ss_SaveButton, "|cff10161eSave|r")
    endif
    set t = null
endfunction

function SaveSystem_SaveButtonRequest takes player p returns nothing
    local integer pid = GetPlayerId(p)
    if pid < 0 or pid >= 16 or ss_SaveButtonBusy[pid] then
        set p = null
        return
    endif
    set ss_SaveButtonBusy[pid] = true
    if ss_SaveButtonTimer[pid] == null then
        set ss_SaveButtonTimer[pid] = CreateTimer()
    endif
    call TimerStart(ss_SaveButtonTimer[pid], SAVE_BUTTON_COOLDOWN, false, function SaveSystem_SaveButtonReady)
    if GetLocalPlayer() == p then
        call SaveSystem_WriteSettingsFile()
        if IsGamePlayerSlot(pid) then
            set ss_SettingsReadReady = true
        endif
        call BlzFrameSetEnable(ss_SaveButton, false)
        call WUI_SetButtonCaption(ss_SaveButton, "|cff10161eSaved|r")
        call WUI_Notice(p, 4.00, "|cffffd36b[WoS]|r |cff7cd67cSettings saved|r")
    endif
    set p = null
endfunction

// UI event performs no agreed writes and allocates no gameplay handles.
function SaveSystem_OnSaveButton takes nothing returns nothing
    local player p = GetTriggerPlayer()
    if GetLocalPlayer() == p then
        if BlzGetTriggerFrame() == ss_ResetButton then
            call BlzSendSyncData("WOS2SAVE", "R")
        else
            call BlzSendSyncData("WOS2SAVE", "1")
        endif
    endif
    set p = null
    call WUI_ResetClickedButtonFocus()
endfunction

function SaveSystem_CreateSaveButton takes nothing returns nothing
    local trigger click = CreateTrigger()
    // 05.12: both live in the footer of the Hotkeys menu (WOSSettingsMenu docks
    // them there); created hidden, not part of the top-right row any more.
    set ss_SaveButton = WUI_TextButton("WOSSaveSettingsButton", WUI_GetRoot(), "Save", SAVE_FOOTER_W, SAVE_FOOTER_H)
    call WUI_SetButtonTextScale(ss_SaveButton, 0.90)
    call WUI_Tooltip(ss_SaveButton, "|cffd5b876SAVE SETTINGS|r|nSaves every hotkey on this page, Fast Buy/Fast Sell, camera, music, voice, HUD and panel preferences. Settings are also saved at match end.")
    call BlzFrameSetVisible(ss_SaveButton, false)
    call BlzTriggerRegisterFrameEvent(click, ss_SaveButton, FRAMEEVENT_CONTROL_CLICK)
    set ss_ResetButton = WUI_TextButton("WOSResetSettingsButton", WUI_GetRoot(), "Reset Keys", SAVE_FOOTER_W, SAVE_FOOTER_H)
    call WUI_SetButtonTextScale(ss_ResetButton, 0.90)
    call WUI_Tooltip(ss_ResetButton, "|cffd5b876RESET KEYS|r|nRestore all map hotkeys to their defaults for you. Press Save to keep them.")
    call BlzFrameSetVisible(ss_ResetButton, false)
    call BlzTriggerRegisterFrameEvent(click, ss_ResetButton, FRAMEEVENT_CONTROL_CLICK)
    call TriggerAddAction(click, function SaveSystem_OnSaveButton)
    set click = null
endfunction

// Next "a,b,c" field of a settings record starting at ss_LocalPayloadPos.
function SaveSystem_SettingsField takes string record returns string
    local integer start = ss_LocalPayloadPos
    loop
        exitwhen ss_LocalPayloadPos >= StringLength(record) or SubString(record, ss_LocalPayloadPos, ss_LocalPayloadPos + 1) == ","
        set ss_LocalPayloadPos = ss_LocalPayloadPos + 1
    endloop
    set ss_LocalPayloadPos = ss_LocalPayloadPos + 1
    return SubString(record, start, ss_LocalPayloadPos - 1)
endfunction

// Synced: one client sent its own saved settings; all clients apply them for
// that player (key events must be registered identically everywhere).
function SaveSystem_OnSettingsSync takes nothing returns nothing
    local player p = GetTriggerPlayer()
    local integer pid = GetPlayerId(p)
    local string data = BlzGetTriggerSyncData()
    local string record
    local string kind
    local integer index = 0
    local integer start = 0
    local integer a
    local string label
    local integer applied = 0
    local boolean hasCareer = false
    local boolean legacyF5 = false
    local boolean legacyX = false
    local boolean customSelect = false
    if pid < 0 or pid >= 10 then
        set p = null
        return
    endif
    if BlzGetTriggerSyncPrefix() == "WOS2SAVE" then
        if data == "1" then
            call SaveSystem_SaveButtonRequest(p)
        elseif data == "R" then
            set ss_HotkeysReset[pid] = true
            call WUI_ResetHotkeys(p)
        endif
        set p = null
        return
    endif
    // H,13 marks saves written by the chord-aware settings. Older saves used B
    // for group selection and could use F5 while Career was still hardcoded.
    if not ss_HotkeysReset[pid] then
        loop
            exitwhen index >= StringLength(data)
            if SubString(data, index, index + 1) == "|" then
                set record = SubString(data, start, index)
                set start = index + 1
                set kind = SubString(record, 0, 1)
                if kind == "H" or kind == "K" then
                    set ss_LocalPayloadPos = 2
                    set a = S2I(SaveSystem_SettingsField(record))
                    set label = SaveSystem_SettingsField(record)
                    if kind == "H" and a == WUI_HOTKEY_CAREER then
                        set hasCareer = true
                        call WUI_ApplySavedHotkey(p, a, label)
                    elseif label == "F5" then
                        set legacyF5 = true
                    endif
                    if kind == "H" and a == WUI_HOTKEY_SELECTALL and label != "B" then
                        set customSelect = true
                    elseif kind == "K" and label == "X" then
                        set legacyX = true
                    endif
                elseif record == "Y,F5" then
                    set legacyF5 = true
                elseif record == "Y,X" then
                    set legacyX = true
                endif
            endif
            set index = index + 1
        endloop
        if not hasCareer and legacyF5 then
            call WUI_ApplySavedHotkey(p, WUI_HOTKEY_CAREER, "Alt+F5")
        endif
        if not hasCareer and legacyX and not customSelect then
            call WUI_ApplySavedHotkey(p, WUI_HOTKEY_SELECTALL, "B")
        endif
        set index = 0
        set start = 0
    endif
    loop
        exitwhen index >= StringLength(data)
        if SubString(data, index, index + 1) == "|" then
            set record = SubString(data, start, index)
            set start = index + 1
            set kind = SubString(record, 0, 1)
            set ss_LocalPayloadPos = 2
            if (kind == "H" or kind == "K") and not ss_HotkeysReset[pid] then
                set a = S2I(SaveSystem_SettingsField(record))
                set label = SaveSystem_SettingsField(record)
                set applied = applied + 1
                if kind == "H" then
                    if not hasCareer and not legacyX and a == WUI_HOTKEY_SELECTALL and label == "B" then
                        set label = "Alt+X"
                    endif
                    call WUI_ApplySavedHotkey(p, a, label)
                else
                    call WUI_ApplySavedSlotKey(p, a, label)
                endif
            elseif kind == "G" then
                set label = SaveSystem_SettingsField(record)
                call WUI_ApplySavedNativeFG(pid, label, SaveSystem_SettingsField(record))
                set applied = applied + 1
            elseif kind == "Y" then
                // Ice Coffin item key (WUI_SetCoffinKey re-checks conflicts).
                set label = SaveSystem_SettingsField(record)
                if not ss_HotkeysReset[pid] and label != "" then
                    call WUI_SetCoffinKey(p, label, false)
                endif
                set applied = applied + 1
            elseif kind == "S" then
                set a = S2I(SaveSystem_SettingsField(record))
                // 15.12: mode 4 (portrait stats) was removed; old saves fall back to 2 columns.
                if a == 4 then
                    set a = 2
                endif
                if a >= 1 and a <= 3 and not WUI_ModeTouched[pid] then
                    set WUI_HudModeOf[pid] = a
                endif
                set applied = applied + 1
            elseif kind == "U" then
                call WUI_ApplySettingsUIRecord(pid, S2I(SaveSystem_SettingsField(record)))
                set applied = applied + 1
            elseif kind == "F" then
                // Owner file arrives through the existing agreed settings sync.
                // Two UI action modes, never a queue or an automatic purchase.
                set label = SaveSystem_SettingsField(record)
                if (label == "0" or label == "1" or label == "2" or label == "3") and record == "F," + label then
                    set a = S2I(label)
                    set ShopFastBuy[pid] = ModuloInteger(a, 2) == 1
                    set ShopFastSell[pid] = a >= 2
                    if GetLocalPlayer() == p then
                        if FRAME_FastBuyIcon != null then
                            if ShopFastBuy[pid] then
                                call WUI_ThemeTexture(FRAME_FastBuyIcon, "UI\\WOS\\toggle-on.blp", 0, true)
                            else
                                call WUI_ThemeTexture(FRAME_FastBuyIcon, "UI\\WOS\\toggle-off.blp", 0, true)
                            endif
                        endif
                        if FRAME_FastSellIcon != null then
                            if ShopFastSell[pid] then
                                call WUI_ThemeTexture(FRAME_FastSellIcon, "UI\\WOS\\toggle-on.blp", 0, true)
                            else
                                call WUI_ThemeTexture(FRAME_FastSellIcon, "UI\\WOS\\toggle-off.blp", 0, true)
                            endif
                        endif
                    endif
                    set applied = applied + 1
                endif
            elseif kind == "A" then
                set label = SaveSystem_SettingsField(record)
                if (label == "0" or label == "1") and record == "A," + label then
                    set WUI_AutoSelectHero[pid] = label == "1"
                    set applied = applied + 1
                endif
            elseif kind == "R" then
                // 05.12: group move mode (MultiSelectUI / Settings toggle 10).
                set label = SaveSystem_SettingsField(record)
                if (label == "0" or label == "1") and record == "R," + label then
                    call MultiSelect_ApplySavedTogether(pid, label == "1")
                    set applied = applied + 1
                endif
            elseif kind == "P" then
                // Optional in older profiles. Apply once through the synced HUD listener.
                if record == "P,0" or record == "P,1" then
                    set WUI_CamFollowPref[pid] = record == "P,1"
                    set WUI_CamFollowPending[pid] = true
                    set applied = applied + 1
                endif
            elseif kind == "T" then
                // 10.12: 1 = No animations, 2 = round transition off (Settings 11 / 12).
                set label = SaveSystem_SettingsField(record)
                if (label == "0" or label == "1" or label == "2" or label == "3") and record == "T," + label then
                    set a = S2I(label)
                    call WUI_ApplyMotionPrefs(pid, ModuloInteger(a, 2) == 1, a >= 2)
                    set applied = applied + 1
                endif
            elseif kind == "V" then
                set WUI_VoiceOff[pid] = S2I(SaveSystem_SettingsField(record)) == 0
                set applied = applied + 1
            elseif kind == "C" then
                set a = S2I(SaveSystem_SettingsField(record))
                set applied = applied + 1
                if a >= 800 and a <= 6000 then
                    set CameraSetup[pid] = I2R(a)
                    set WUI_SavedCamera[pid] = I2R(a)
                    call SetCameraFieldForPlayer(p, CAMERA_FIELD_TARGET_DISTANCE, CameraSetup[pid], 0)
                endif
            endif
        endif
        set index = index + 1
    endloop
    call WUI_ValidateRestoredHotkeys(p)
    if GetLocalPlayer() == p and data == ss_SettingsLastPacket and data != "" then
        // File-only local acknowledgement: automatic write requires the final packet.
        set ss_SettingsReadReady = true
    endif
    set WUI_SettingsRevision = WUI_SettingsRevision + 1
    call WUI_ApplyPanelPreferences()
    call WUI_RecenterHud() // 15.12b: loaded minimap / info flags change the block width
    if FRAME_CamSlider != null then
        call TimerStart(WOS_CamEchoGuard, 1.50, false, null)
        call WUI_FrameSetValue(FRAME_CamSlider, CameraSetup[GetPlayerId(GetLocalPlayer())])
    endif
    set p = null
endfunction

// Dedicated first-visit marker; its content never drives gameplay directly.
function SaveSystem_WritePlayedOnce takes nothing returns nothing
    call PreloadGenClear()
    call PreloadGenStart()
    call SaveSystem_ChunkBegin("1")
    call SaveSystem_ChunkFlush("Wos2\\playedonce.txt")
    call PreloadGenClear()
endfunction

function SaveSystem_ReadPlayedOnce takes nothing returns nothing
    if SaveSystem_ChunkRead("Wos2\\playedonce.txt") == "1" then
        call BlzSendSyncData("WOS2GUIDE", "P")
    else
        call BlzSendSyncData("WOS2GUIDE", "N")
    endif
endfunction

// The desktop app writes one AIcy carrier, even if another legacy
// carrier now comes first in the engine's readable carrier list.
private function SaveSystem_ReadSettingsPayload takes string path returns string
    local string payload = SaveSystem_ChunkRead(path)
    local string original
    if SubString(payload, 0, StringLength(SAVE_SETTINGS_FORMAT)) == SAVE_SETTINGS_FORMAT then
        return payload
    endif
    set original = BlzGetAbilityTooltip('AIcy', 0)
    call BlzSetAbilityTooltip('AIcy', SAVE_CHUNK_FREE, 0)
    call Preloader(path)
    set payload = BlzGetAbilityTooltip('AIcy', 0)
    call BlzSetAbilityTooltip('AIcy', original, 0)
    return payload
endfunction

// Local read; the owner then sends the settings once (BlzSendSyncData).
function SaveSystem_LoadSettings takes nothing returns nothing
    local integer pid = GetPlayerId(GetLocalPlayer())
    local string originalTooltip
    local string buffer
    local integer index
    local integer start
    local string record
    local string packet = ""
    local timer expired = GetExpiredTimer()
    if expired != null and expired == ss_SettingsLoadTimer then
        call PauseTimer(expired)
        call DestroyTimer(expired)
        set ss_SettingsLoadTimer = null
    endif
    set expired = null
    if not IsGamePlayerSlot(pid) then
        return
    endif
    call SaveSystem_LoadUIProfile()
    set originalTooltip = BlzGetAbilityTooltip(SAVE_ABILITY, 0)
    set buffer = SaveSystem_ReadSettingsPayload(SaveSystem_SettingsFilePath(pid))
    call BlzSetAbilityTooltip(SAVE_ABILITY, originalTooltip, 0)
    if StringLength(buffer) <= StringLength(SAVE_SETTINGS_FORMAT) or SubString(buffer, 0, StringLength(SAVE_SETTINGS_FORMAT)) != SAVE_SETTINGS_FORMAT then
        return
    endif
    set ss_SettingsReadReady = false
    set buffer = SubString(buffer, StringLength(SAVE_SETTINGS_FORMAT), StringLength(buffer))
    // The last track is local presentation only: restore it right here.
    set index = 0
    set start = 0
    loop
        exitwhen index >= StringLength(buffer)
        if SubString(buffer, index, index + 1) == "|" then
            set record = SubString(buffer, start, index)
            set start = index + 1
            // Send whole records in bounded packets; no truncation of old hotkeys.
            if StringLength(packet) + StringLength(record) + 1 > 250 then
                call BlzSendSyncData(SAVE_SETTINGS_SYNC, packet)
                set packet = ""
            endif
            set packet = packet + record + "|"
            if SubString(record, 0, 2) == "M," then
                call LocalMp3Player_SetCurrent(pid, S2I(SubString(record, 2, StringLength(record))))

            endif
        endif
        set index = index + 1
    endloop
    if StringLength(packet) > 0 then
        set ss_SettingsLastPacket = packet
        call BlzSendSyncData(SAVE_SETTINGS_SYNC, packet)
    endif
endfunction

// Public compatibility API. Startup and Career open use the same one-shot load.
function SaveSystem_FilePath takes integer pid returns string
    return SaveSystem_LocalFilePath(pid)
endfunction

function SaveSystem_LegacyFilePath takes integer pid returns string
    return ""
endfunction

function SaveSystem_LoadLocalPlayer takes integer pid returns nothing
    if not IsGamePlayerSlot(pid) or GetLocalPlayer() != Player(pid) or ss_LocalLoadFinished then
        return
    endif
    call SaveSystem_LoadOwnCareerAtFinish()
endfunction

function SaveSystem_InitLoad takes nothing returns nothing
    // Every client creates/destroys the same handle. Only the profile scalars
    // and restored tooltip contents differ locally; gameplay never reads them.
    local timer expired = GetExpiredTimer()
    if expired != null and expired == ss_StartupLoadTimer then
        call PauseTimer(expired)
        call DestroyTimer(expired)
        set ss_StartupLoadTimer = null
    endif
    set expired = null
    call SaveSystem_LoadLocalPlayer(GetPlayerId(GetLocalPlayer()))
endfunction

function SaveSystem_WriteFile takes integer pid returns nothing
endfunction

function SaveSystem_SaveLocalCacheNow takes nothing returns nothing
endfunction

function SaveSystem_SavePlayer takes player whichPlayer returns nothing
endfunction

//==============================================================================
// CURRENT-MATCH EXPORT FOR THE BOT / LOCAL ARCHIVE
//==============================================================================

function SaveSystem_IsIgnoredItem takes integer itemId returns boolean
    local integer i = 0
    loop
        exitwhen i >= ss_IgnoredItemCount
        if ss_IgnoredItem[i] == itemId then
            return true
        endif
        set i = i + 1
    endloop
    return false
endfunction

function SaveSystem_RegisterIgnoredItem takes integer itemId returns nothing
    if itemId != 0 and not SaveSystem_IsIgnoredItem(itemId) and ss_IgnoredItemCount < SAVE_MAX_IGNORED_ITEMS then
        set ss_IgnoredItem[ss_IgnoredItemCount] = itemId
        set ss_IgnoredItemCount = ss_IgnoredItemCount + 1
    endif
endfunction

function SaveSystem_IsMatchPid takes integer pid returns boolean
    return pid >= 0 and pid < SAVE_BOT_MAX_PLAYERS
endfunction

function SaveSystem_MatchEnsureParticipant takes integer pid, string stableName returns nothing
    if not SaveSystem_IsMatchPid(pid) then
        return
    endif
    if not ss_MatchParticipant[pid] then
        set ss_MatchParticipant[pid] = true
        set ss_MatchLeft[pid] = false
        set ss_MatchLobbySlot[pid] = pid
        set ss_MatchVisualSlot[pid] = pid
        set ss_MatchRoundsPlayed[pid] = 0
        set ss_MatchRoundWins[pid] = 0
        set ss_MatchRoundLosses[pid] = 0
        if pid < 5 then
            set ss_MatchTeam[pid] = 1
            set ss_MatchTeamSlot[pid] = pid + 1
        else
            set ss_MatchTeam[pid] = 2
            set ss_MatchTeamSlot[pid] = pid - 4
        endif
    endif
    if stableName == "" then
        set stableName = ss_Identity[pid]
    endif
    if stableName == "" then
        set stableName = GetPlayerName(Player(pid))
    endif
    if stableName == "" then
        set stableName = "Player" + I2S(pid)
    endif
    set ss_MatchStableName[pid] = stableName
endfunction

// Capture the authoritative human lobby roster before any local career work or
// hero-frame interaction. This makes the bot report identical on every client.
function SaveSystem_RegisterLobbyParticipants takes nothing returns nothing
    local integer pid = 0
    loop
        exitwhen pid >= SAVE_BOT_MAX_PLAYERS
        if GetPlayerSlotState(Player(pid)) == PLAYER_SLOT_STATE_PLAYING and GetPlayerController(Player(pid)) == MAP_CONTROL_USER then
            call SaveSystem_MatchEnsureParticipant(pid, ss_Identity[pid])
        endif
        set pid = pid + 1
    endloop
endfunction

function SaveSystem_MatchSnapshotHero takes integer pid, unit whichHero returns nothing
    local integer slot = 0
    local item whichItem
    local integer itemId
    local integer heroId
    if not SaveSystem_IsMatchPid(pid) or whichHero == null then
        return
    endif
    set heroId = GetUnitTypeId(whichHero)
    // If another leave trigger already removed the unit, keep the last valid
    // hero/item snapshot instead of replacing it with six zeroes.
    if heroId == 0 then
        return
    endif
    set ss_MatchHero[pid] = whichHero
    set ss_MatchHeroId[pid] = heroId
    loop
        exitwhen slot >= 6
        set itemId = 0
        set whichItem = UnitItemInSlot(whichHero, slot)
        if whichItem != null then
            set itemId = GetItemTypeId(whichItem)
            if SaveSystem_IsIgnoredItem(itemId) then
                set itemId = 0
            endif
        endif
        set ss_MatchItemId[pid*6 + slot] = itemId
        set whichItem = null
        set slot = slot + 1
    endloop
endfunction

// Called when Captain/player-pick mode has produced a new team layout. Clear
// the lobby defaults first so a player who left before being drafted remains
// explicitly unassigned instead of being written into the old lobby team.
function SaveSystem_BeginReorganizedTeams takes nothing returns nothing
    local integer pid = 0
    set ss_MatchTeamsReorganized = true
    loop
        exitwhen pid >= SAVE_BOT_MAX_PLAYERS
        if ss_MatchParticipant[pid] then
            set ss_MatchTeam[pid] = 0
            set ss_MatchTeamSlot[pid] = 0
            set ss_MatchVisualSlot[pid] = -1
        endif
        set pid = pid + 1
    endloop
endfunction

function SaveSystem_SetMatchTeamSlot takes integer pid, integer team, integer teamSlot, integer visualSlot returns nothing
    if not SaveSystem_IsMatchPid(pid) then
        return
    endif
    call SaveSystem_MatchEnsureParticipant(pid, ss_Identity[pid])
    if team != 1 and team != 2 then
        set team = 0
    endif
    if teamSlot < 0 then
        set teamSlot = 0
    endif
    if visualSlot < -1 or visualSlot >= SAVE_BOT_MAX_PLAYERS then
        set visualSlot = -1
    endif
    set ss_MatchTeam[pid] = team
    set ss_MatchTeamSlot[pid] = teamSlot
    set ss_MatchVisualSlot[pid] = visualSlot
endfunction

function SaveSystem_MarkMatchPlayerLeft takes integer pid returns nothing
    if not SaveSystem_IsMatchPid(pid) or not ss_MatchParticipant[pid] then
        return
    endif
    call SaveSystem_MatchSnapshotHero(pid, ss_MatchHero[pid])
    set ss_MatchLeft[pid] = true
endfunction

function SaveSystem_OnMatchPlayerLeave takes nothing returns nothing
    call SaveSystem_MarkMatchPlayerLeft(GetPlayerId(GetTriggerPlayer()))
endfunction

function SaveSystem_IsMatchParticipant takes integer pid returns boolean
    if not SaveSystem_IsMatchPid(pid) then
        return false
    endif
    return ss_MatchParticipant[pid]
endfunction

function SaveSystem_DidMatchPlayerLeave takes integer pid returns boolean
    if not SaveSystem_IsMatchPid(pid) then
        return false
    endif
    return ss_MatchLeft[pid]
endfunction

function SaveSystem_GetMatchTeam takes integer pid returns integer
    if not SaveSystem_IsMatchPid(pid) then
        return 0
    endif
    return ss_MatchTeam[pid]
endfunction

function SaveSystem_GetMatchTeamSlot takes integer pid returns integer
    if not SaveSystem_IsMatchPid(pid) then
        return 0
    endif
    return ss_MatchTeamSlot[pid]
endfunction

function SaveSystem_GetMatchVisualSlot takes integer pid returns integer
    if not SaveSystem_IsMatchPid(pid) then
        return -1
    endif
    return ss_MatchVisualSlot[pid]
endfunction

function SaveSystem_GetMatchRoundsPlayed takes integer pid returns integer
    if not SaveSystem_IsMatchPid(pid) then
        return 0
    endif
    return ss_MatchRoundsPlayed[pid]
endfunction

function SaveSystem_GetMatchHero takes integer pid returns unit
    if not SaveSystem_IsMatchPid(pid) then
        return null
    endif
    return ss_MatchHero[pid]
endfunction

function SaveSystem_GetMatchStableName takes integer pid returns string
    if not SaveSystem_IsMatchPid(pid) then
        return ""
    endif
    return ss_MatchStableName[pid]
endfunction

function SaveSystem_GetMatchHeroId takes integer pid returns integer
    if not SaveSystem_IsMatchPid(pid) then
        return 0
    endif
    return ss_MatchHeroId[pid]
endfunction

function SaveSystem_MatchSetFinalStats takes integer pid, boolean isWin, integer kills, integer deaths, integer damagePhys, integer damageMagic, integer healing, integer takenPhys, integer takenMagic returns nothing
    if not SaveSystem_IsMatchPid(pid) or not ss_MatchParticipant[pid] then
        return
    endif
    set ss_MatchWin[pid] = isWin
    if kills < 0 then
        set kills = 0
    endif
    if deaths < 0 then
        set deaths = 0
    endif
    if damagePhys < 0 then
        set damagePhys = 0
    endif
    if damageMagic < 0 then
        set damageMagic = 0
    endif
    if healing < 0 then
        set healing = 0
    endif
    if takenPhys < 0 then
        set takenPhys = 0
    endif
    if takenMagic < 0 then
        set takenMagic = 0
    endif
    // Combat totals are cumulative. Keeping the maximum also preserves a
    // snapshot made by a leave handler if another system later clears arrays.
    if kills > ss_MatchKills[pid] then
        set ss_MatchKills[pid] = kills
    endif
    if deaths > ss_MatchDeaths[pid] then
        set ss_MatchDeaths[pid] = deaths
    endif
    if damagePhys > ss_MatchDamagePhys[pid] then
        set ss_MatchDamagePhys[pid] = damagePhys
    endif
    if damageMagic > ss_MatchDamageMagic[pid] then
        set ss_MatchDamageMagic[pid] = damageMagic
    endif
    if healing > ss_MatchHealing[pid] then
        set ss_MatchHealing[pid] = healing
    endif
    if takenPhys > ss_MatchTakenPhys[pid] then
        set ss_MatchTakenPhys[pid] = takenPhys
    endif
    if takenMagic > ss_MatchTakenMagic[pid] then
        set ss_MatchTakenMagic[pid] = takenMagic
    endif
endfunction

function SaveSystem_BotSafeText takes string value returns string
    local integer i = 0
    local integer length = StringLength(value)
    local string result = ""
    local string ch
    if length > 48 then
        set length = 48
    endif
    loop
        exitwhen i >= length
        set ch = SubString(value, i, i + 1)
        if ch == "|" or ch == "=" or ch == "," or ch == "\"" or ch == "\\" or ch == "\n" or ch == "\r" then
            set result = result + "_"
        else
            set result = result + ch
        endif
        set i = i + 1
    endloop
    return result
endfunction

function SaveSystem_BotNonNegative takes integer value returns integer
    if value < 0 then
        return 0
    endif
    return value
endfunction

function SaveSystem_BotNewMatchId takes nothing returns string
    return I2S(GetRandomInt(10000000, 99999999)) + "-" + I2S(GetRandomInt(10000000, 99999999)) + "-" + I2S(GetRandomInt(10000000, 99999999)) + "-" + I2S(GetRandomInt(10000000, 99999999))
endfunction

function SaveSystem_BotExportBegin takes integer team1Rounds, integer team2Rounds returns nothing
    local integer i = 0
    if ss_BotExportStarted or ss_BotExportWritten then
        return
    endif
    set ss_BotMatchId = SaveSystem_BotNewMatchId()
    set ss_BotTeam1Rounds = SaveSystem_BotNonNegative(team1Rounds)
    set ss_BotTeam2Rounds = SaveSystem_BotNonNegative(team2Rounds)
    set ss_BotTrainKills = 0
    set ss_BotPlayerCount = 0
    set ss_BotItemCount = 0
    loop
        exitwhen i >= SAVE_BOT_MAX_PLAYERS
        set ss_BotPlayerLine[i] = ""
        set ss_BotStatsLine[i] = ""
        set ss_BotItemsLine[i] = ""
        set i = i + 1
    endloop
    set i = 0
    loop
        exitwhen i >= SAVE_BOT_MAX_ITEMS
        set ss_BotItemId[i] = 0
        set ss_BotItemGames[i] = 0
        set ss_BotItemWins[i] = 0
        set i = i + 1
    endloop
    set ss_BotExportStarted = true
endfunction

function SaveSystem_BotExportSetTrainKills takes integer trainKills returns nothing
    set ss_BotTrainKills = SaveSystem_BotNonNegative(trainKills)
endfunction

function SaveSystem_RecordTrainDeath takes unit whichHero returns nothing
    local integer pid
    if whichHero == null or not IsUnitType(whichHero, UNIT_TYPE_HERO) or IsUnitIllusion(whichHero) then
        return
    endif
    set pid = GetPlayerId(GetOwningPlayer(whichHero))
    if not IsGamePlayerSlot(pid) then
        return
    endif
    set ss_MatchTrainDeaths[pid] = ss_MatchTrainDeaths[pid] + 1
endfunction

function SaveSystem_BotAddItemResult takes integer itemId, boolean isWin returns nothing
    local integer i = 0
    if itemId == 0 or SaveSystem_IsIgnoredItem(itemId) then
        return
    endif
    loop
        exitwhen i >= ss_BotItemCount
        if ss_BotItemId[i] == itemId then
            set ss_BotItemGames[i] = ss_BotItemGames[i] + 1
            if isWin then
                set ss_BotItemWins[i] = ss_BotItemWins[i] + 1
            endif
            return
        endif
        set i = i + 1
    endloop
    if ss_BotItemCount < SAVE_BOT_MAX_ITEMS then
        set ss_BotItemId[ss_BotItemCount] = itemId
        set ss_BotItemGames[ss_BotItemCount] = 1
        if isWin then
            set ss_BotItemWins[ss_BotItemCount] = 1
        else
            set ss_BotItemWins[ss_BotItemCount] = 0
        endif
        set ss_BotItemCount = ss_BotItemCount + 1
    endif
endfunction

function SaveSystem_BotExportAddPlayer takes player whichPlayer, string stableName, unit whichHero, integer team, boolean isWin, integer kills, integer deaths, integer damagePhys, integer damageMagic, integer healing, integer takenPhys, integer takenMagic returns nothing
    local integer index = ss_BotPlayerCount
    local integer pid
    local integer heroId
    local integer winValue = 0
    local integer slot = 0
    local integer previous
    local integer itemId
    local integer previousItemId
    local boolean duplicate
    local item whichItem
    local item previousItem
    local string line
    local integer leftValue = 0
    if not ss_BotExportStarted or ss_BotExportWritten or index >= SAVE_BOT_MAX_PLAYERS or whichPlayer == null then
        return
    endif
    set pid = GetPlayerId(whichPlayer)
    call SaveSystem_MatchEnsureParticipant(pid, stableName)
    if whichHero != null then
        call SaveSystem_MatchSnapshotHero(pid, whichHero)
    endif
    if not ss_MatchParticipant[pid] then
        return
    endif
    set heroId = ss_MatchHeroId[pid]
    if stableName == "" then
        set stableName = ss_MatchStableName[pid]
    endif
    if ss_MatchTeam[pid] == 1 or ss_MatchTeam[pid] == 2 or ss_MatchTeamsReorganized then
        set team = ss_MatchTeam[pid]
    elseif team != 1 and team != 2 then
        set team = 0
    endif
    if isWin then
        set winValue = 1
    endif
    if ss_MatchLeft[pid] then
        set leftValue = 1
    endif
    call SaveSystem_MatchSetFinalStats(pid, isWin, kills, deaths, damagePhys, damageMagic, healing, takenPhys, takenMagic)

    set line = "PLAYER|n=" + I2S(index + 1) + "|pid=" + I2S(pid) + "|name=" + SaveSystem_BotSafeText(stableName)
    set line = line + "|team=" + I2S(team) + "|win=" + I2S(winValue) + "|hero_id=" + I2S(heroId)
    if heroId == 0 then
        set line = line + "|hero_name=Unknown"
    else
        set line = line + "|hero_name=" + SaveSystem_BotSafeText(GetObjectName(heroId))
    endif
    set line = line + "|left=" + I2S(leftValue)
    set line = line + "|lobby_slot=" + I2S(ss_MatchLobbySlot[pid]) + "|team_slot=" + I2S(ss_MatchTeamSlot[pid])
    set line = line + "|visual_slot=" + I2S(ss_MatchVisualSlot[pid])
    set ss_BotPlayerLine[index] = line

    set line = "STATS|n=" + I2S(index + 1) + "|pid=" + I2S(pid) + "|rounds_played=" + I2S(ss_MatchRoundsPlayed[pid])
    set line = line + "|round_wins=" + I2S(ss_MatchRoundWins[pid]) + "|round_losses=" + I2S(ss_MatchRoundLosses[pid])
    set line = line + "|kills=" + I2S(ss_MatchKills[pid]) + "|deaths=" + I2S(ss_MatchDeaths[pid])
    set line = line + "|train_deaths=" + I2S(ss_MatchTrainDeaths[pid])
    set line = line + "|damage_phys=" + I2S(ss_MatchDamagePhys[pid]) + "|damage_magic=" + I2S(ss_MatchDamageMagic[pid])
    set line = line + "|damage_total=" + I2S(ss_MatchDamagePhys[pid] + ss_MatchDamageMagic[pid])
    set line = line + "|heal=" + I2S(ss_MatchHealing[pid]) + "|taken_phys=" + I2S(ss_MatchTakenPhys[pid])
    set line = line + "|taken_magic=" + I2S(ss_MatchTakenMagic[pid]) + "|taken_total=" + I2S(ss_MatchTakenPhys[pid] + ss_MatchTakenMagic[pid])
    set ss_BotStatsLine[index] = line

    set line = "ITEMS|n=" + I2S(index + 1) + "|pid=" + I2S(pid)
    loop
        exitwhen slot >= 6
        set itemId = ss_MatchItemId[pid*6 + slot]
        set line = line + "|slot" + I2S(slot + 1) + "=" + I2S(itemId)
        if itemId != 0 then
            set duplicate = false
            set previous = 0
            loop
                exitwhen previous >= slot
                set previousItemId = ss_MatchItemId[pid*6 + previous]
                if previousItemId == itemId then
                    set duplicate = true
                    set previous = slot
                else
                    set previous = previous + 1
                endif
            endloop
            if not duplicate then
                call SaveSystem_BotAddItemResult(itemId, isWin)
            endif
        endif
        set slot = slot + 1
    endloop
    set ss_BotItemsLine[index] = line
    set ss_BotPlayerCount = index + 1
endfunction

function SaveSystem_BotExportWriteTick takes nothing returns nothing
    local timer expired = GetExpiredTimer()
    local integer i = 0
    local integer games
    local integer wins
    local integer reorganized = 0
    local string line

    if ss_BotWritePhase == 0 then
        set ss_BotSealedLine[ss_BotSealedCount] = WOS2BotCodec_SealLine("ID|value=" + ss_BotMatchId + "|format=WOS2_BOT_V2|scope=MATCH")
        set ss_BotSealedCount = ss_BotSealedCount + 1
        set ss_BotWritePhase = 1
    elseif ss_BotWritePhase == 1 then
        if ss_MatchTeamsReorganized then
            set reorganized = 1
        endif
        set ss_BotSealedLine[ss_BotSealedCount] = WOS2BotCodec_SealLine("MATCH|team1_rounds=" + I2S(ss_BotTeam1Rounds) + "|team2_rounds=" + I2S(ss_BotTeam2Rounds) + "|players=" + I2S(ss_BotPlayerCount) + "|schema=2|teams_reorganized=" + I2S(reorganized) + "|train_kills=" + I2S(ss_BotTrainKills))
        set ss_BotSealedCount = ss_BotSealedCount + 1
        set ss_BotWritePhase = 2
    elseif ss_BotWritePhase == 2 then
        if ss_BotWritePlayerIndex >= ss_BotPlayerCount then
            set ss_BotWritePhase = 3
        else
            if ss_BotWritePlayerPart == 0 then
                set line = ss_BotPlayerLine[ss_BotWritePlayerIndex]
                set ss_BotWritePlayerPart = 1
            elseif ss_BotWritePlayerPart == 1 then
                set line = ss_BotStatsLine[ss_BotWritePlayerIndex]
                set ss_BotWritePlayerPart = 2
            else
                set line = ss_BotItemsLine[ss_BotWritePlayerIndex]
                set ss_BotWritePlayerPart = 0
                set ss_BotWritePlayerIndex = ss_BotWritePlayerIndex + 1
            endif
            set ss_BotSealedLine[ss_BotSealedCount] = WOS2BotCodec_SealLine(line)
            set ss_BotSealedCount = ss_BotSealedCount + 1
        endif
    elseif ss_BotWritePhase == 3 then
        if ss_BotWriteItemIndex >= ss_BotItemCount then
            set ss_BotWritePhase = 4
        else
            set games = ss_BotItemGames[ss_BotWriteItemIndex]
            set wins = ss_BotItemWins[ss_BotWriteItemIndex]
            set line = "ITEM_RATE|item_id=" + I2S(ss_BotItemId[ss_BotWriteItemIndex]) + "|item_name=" + SaveSystem_BotSafeText(GetObjectName(ss_BotItemId[ss_BotWriteItemIndex]))
            set line = line + "|games=" + I2S(games) + "|wins=" + I2S(wins)
            if games > 0 then
                set line = line + "|winrate_pct=" + I2S(wins*100/games)
            else
                set line = line + "|winrate_pct=0"
            endif
            set ss_BotSealedLine[ss_BotSealedCount] = WOS2BotCodec_SealLine(line)
            set ss_BotSealedCount = ss_BotSealedCount + 1
            set ss_BotWriteItemIndex = ss_BotWriteItemIndex + 1
        endif
    elseif ss_BotWritePhase == 4 then
        set ss_BotSealedLine[ss_BotSealedCount] = WOS2BotCodec_SealLine("END|id=" + ss_BotMatchId)
        set ss_BotSealedCount = ss_BotSealedCount + 1
        set ss_BotWritePhase = 5
    elseif ss_BotWritePhase == 5 then
        set ss_BotSealedLine[ss_BotSealedCount] = WOS2BotCodec_EndLine()
        set ss_BotSealedCount = ss_BotSealedCount + 1
        set ss_BotWritePhase = 6
    else
        call PauseTimer(expired)
        call DestroyTimer(expired)
        set ss_BotWriteTimer = null
        call PreloadGenClear()
        call PreloadGenStart()
        call Preload(ss_BotSealedHeader)
        loop
            exitwhen i >= ss_BotSealedCount
            call Preload(ss_BotSealedLine[i])
            set ss_BotSealedLine[i] = ""
            set i = i + 1
        endloop
        call PreloadGenEnd(SAVE_FOLDER + SAVE_BOT_PREFIX + ss_BotMatchId + ".txt")
        call PreloadGenClear()
        set ss_BotSealedCount = 0
        set ss_BotSealedHeader = ""
        set ss_BotExportWritten = true
        set ss_BotExportStarted = false
    endif
    set expired = null
endfunction

function SaveSystem_BotExportWrite takes nothing returns nothing
    if not ss_BotExportStarted or ss_BotExportWritten or ss_BotMatchId == "" or ss_BotWriteTimer != null then
        return
    endif
    call WOS2BotCodec_Begin(ss_BotMatchId)
    set ss_BotSealedHeader = WOS2BotCodec_Header() + "|map_version=" + SaveSystem_BotSafeText(MAP_VERSION)
    set ss_BotWritePhase = 0
    set ss_BotWritePlayerIndex = 0
    set ss_BotWritePlayerPart = 0
    set ss_BotWriteItemIndex = 0
    set ss_BotSealedCount = 0
    set ss_BotWriteTimer = CreateTimer()
    call TimerStart(ss_BotWriteTimer, 0.03, true, function SaveSystem_BotExportWriteTick)
endfunction

// Both clients create and destroy exactly the same timer handle. Only the file
// payload differs locally. Phase 0 closes its PreloadGen session before phase 1.
function SaveSystem_DeferredSaveTick takes nothing returns nothing
    local timer expired = GetExpiredTimer()
    if ss_DeferredSavePhase == 0 then
        set ss_DeferredSavePhase = 1
        set expired = null
        call SaveSystem_WriteOwnCareerAtFinish()
        call SaveSystem_WriteSettings()
        return
    endif
    call PauseTimer(expired)
    call DestroyTimer(expired)
    set ss_DeferredSaveTimer = null
    set ss_DeferredSavePhase = 2
    set expired = null
    call SaveSystem_BotExportWrite()
endfunction

function SaveSystem_ScheduleDeferredWrites takes nothing returns nothing
    if ss_DeferredSaveTimer != null then
        return
    endif
    set ss_DeferredSavePhase = 0
    set ss_DeferredSaveTimer = CreateTimer()
    call TimerStart(ss_DeferredSaveTimer, 0.05, true, function SaveSystem_DeferredSaveTick)
endfunction

function SaveSystem_WritePendingPlayerFiles takes nothing returns nothing
    call SaveSystem_WriteOwnCareerAtFinish()
endfunction

// Local presentation only. Frames/timer/events are allocated by the shared UI-ready callback.
globals
    private framehandle array ss_HelpCard
    private framehandle array ss_HelpArrow
    private framehandle ss_HelpPanel = null
    private framehandle ss_HelpCountdown = null
    private timer ss_HelpTimer = null
    private boolean ss_HelpMarkerRead = false
    private boolean array ss_HelpEligible
    private boolean array ss_HelpHandled
endglobals

// Local callback only requests an authenticated synchronized close.
private function SaveSystem_HelpClose takes nothing returns nothing
    if ss_HelpPanel != null and WUI_AnimShown(ss_HelpPanel) then
        call BlzSendSyncData("WOS2GUIDE", "C")
    endif
endfunction

// Exclusive close runs on every client; no second packet or local state mutation.
private function SaveSystem_HelpAnchor takes nothing returns nothing
    local integer i = 0
    local framehandle target
    local real rightInset
    local real drop
    loop
        exitwhen i >= 5
        set target = WUI_GetHelpTarget(i)
        if target != null then
            call BlzFrameClearAllPoints(ss_HelpCard[i])
            call BlzFrameClearAllPoints(ss_HelpArrow[i])
            // Two endpoints stretch the arrow continuously from card to control.
            // Small overlap compensates transparent margins in the generated art.
            call BlzFrameSetSize(ss_HelpArrow[i], 0.014, 0.000)
            if i < 2 or i == 4 then
                // Targets are the Menu/Stats words, not their icon hit rectangles.
                // Right edge stays left of the next toolbar arrow's vertical line.
                set rightInset = 0.020
                set drop = 0.065 + I2R(i) * 0.060
                if i == 4 then
                    // Third top callout stays below Stats and inside the right edge.
                    set rightInset = 0.034
                    set drop = 0.205
                endif
                call BlzFrameSetPoint(ss_HelpCard[i], FRAMEPOINT_TOPRIGHT, target, FRAMEPOINT_BOTTOM, rightInset, -drop)
                call BlzFrameSetPoint(ss_HelpArrow[i], FRAMEPOINT_TOP, target, FRAMEPOINT_BOTTOM, 0.000, 0.005)
                call BlzFrameSetPoint(ss_HelpArrow[i], FRAMEPOINT_BOTTOM, ss_HelpCard[i], FRAMEPOINT_TOPRIGHT, -rightInset, -0.005)
            else
                call BlzFrameSetPoint(ss_HelpCard[i], FRAMEPOINT_BOTTOMLEFT, target, FRAMEPOINT_TOP, -0.035, 0.075)
                call BlzFrameSetPoint(ss_HelpArrow[i], FRAMEPOINT_TOP, ss_HelpCard[i], FRAMEPOINT_BOTTOMLEFT, 0.035, 0.005)
                call BlzFrameSetPoint(ss_HelpArrow[i], FRAMEPOINT_BOTTOM, target, FRAMEPOINT_TOP, 0.000, -0.006)
            endif
        endif
        call BlzFrameSetVisible(ss_HelpCard[i], target != null)
        call BlzFrameSetVisible(ss_HelpArrow[i], target != null)
        set i = i + 1
    endloop
    set target = null
endfunction

// Shared state; no exclusive-window callbacks and no modal registration.
private function SaveSystem_HelpShow takes integer pid, boolean automatic returns nothing
    if pid < 0 or pid >= 10 or ss_HelpPanel == null then
        return
    endif
    set ss_HelpHandled[pid] = true
    set ss_HelpOpen[pid] = true
    set ss_HelpLeft[pid] = 40.00
    if GetLocalPlayer() == Player(pid) then
        call SaveSystem_HelpAnchor()
        call WUI_ThemeText(ss_HelpCountdown, "|cffffd36b40|r  seconds  -  Esc / Close")
        call WUI_AnimSetVisible(ss_HelpPanel, true)
        // Same local, allocation-free file writer as Save Keys.
        call SaveSystem_WritePlayedOnce()
    endif
endfunction

private function SaveSystem_HelpSync takes nothing returns nothing
    local integer pid = GetPlayerId(GetTriggerPlayer())
    local string data = BlzGetTriggerSyncData()
    if pid < 0 or pid >= 10 then
        return
    endif
    if data == "N" then
        set ss_HelpEligible[pid] = true
    elseif data == "P" then
        set ss_HelpEligible[pid] = false
    elseif data == "C" then
        set ss_HelpOpen[pid] = false
        set ss_HelpLeft[pid] = 0.00
        if GetLocalPlayer() == Player(pid) then
            call WUI_AnimSetVisible(ss_HelpPanel, false)
        endif
    endif
endfunction

private function SaveSystem_HelpTick takes nothing returns nothing
    local integer pid = 0
    // All clients execute this bootstrap once, after every UI owner is ready.
    // Only file content is private; its status crosses the authenticated sync.
    if not ss_HelpMarkerRead then
        set ss_HelpMarkerRead = true
        call SaveSystem_ReadPlayedOnce()
        return
    endif
    loop
        exitwhen pid >= 10
        if ss_HelpEligible[pid] and not ss_HelpHandled[pid] and Hero[pid] != null then
            call SaveSystem_HelpShow(pid, true)
        elseif ss_HelpOpen[pid] then
            set ss_HelpLeft[pid] = RMaxBJ(0.00, ss_HelpLeft[pid] - 0.25)
            if ss_HelpLeft[pid] <= 0.00 then
                set ss_HelpOpen[pid] = false
            endif
            if GetLocalPlayer() == Player(pid) then
                call WUI_ThemeText(ss_HelpCountdown, "|cffffd36b" + I2S(R2I(ss_HelpLeft[pid] + 0.99)) + "|r  seconds  -  Esc / Close")
                call WUI_AnimSetVisible(ss_HelpPanel, ss_HelpOpen[pid])
            endif
        endif
        set pid = pid + 1
    endloop
endfunction

private function SaveSystem_HelpClick takes nothing returns nothing
    if GetLocalPlayer() == GetTriggerPlayer() then
        call SaveSystem_HelpClose()
    endif
    call WUI_ResetClickedButtonFocus()
endfunction

private function SaveSystem_HelpChat takes nothing returns nothing
    // Warcraft chat events are delivered to all clients with the same sender.
    call SaveSystem_HelpShow(GetPlayerId(GetTriggerPlayer()), false)
endfunction

private function SaveSystem_CreateHelp takes nothing returns nothing
    local framehandle text
    local framehandle closeButton
    local framehandle arrow
    local trigger click = CreateTrigger()
    local trigger chat = CreateTrigger()
    local trigger guideSync = CreateTrigger()
    local integer pid = 0
    set ss_HelpPanel = WUI_Window("WOSNewPlayerHelp", WUI_GetRoot(), 0, 0)
    call WUI_RegisterWindowPart(9, ss_HelpPanel)
    call WUI_Place(ss_HelpPanel, 0.400, 0.345, 0.340, 0.235)
    // Rises from slightly below while it fades (content is pinned to the panel).
    call WUI_AnimSetMotion(ss_HelpPanel, 0.400, 0.345, -0.022)
    call BlzFrameSetLevel(ss_HelpPanel, 180)
    set text = BlzCreateFrameByType("TEXT", "WOSHelpTitle", ss_HelpPanel, "", 0)
    call WUI_Pin(text, ss_HelpPanel, 0.000, 0.094, 0.310, 0.025)
    call BlzFrameSetTextAlignment(text, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
    call WUI_ThemeText(text, "|cffffd36bWELCOME TO WAR OF SOULS 2|r")
    call BlzFrameSetEnable(text, false)
    set arrow = WUI_Window("WOSHelpHotkeysCard", ss_HelpPanel, 0, 0)
    call WUI_Pin(arrow, ss_HelpPanel, 0.000, 0.012, 0.305, 0.112)
    set text = BlzCreateFrameByType("TEXT", "WOSHelpHotkeysText", arrow, "", 0)
    call WUI_Pin(text, arrow, 0.000, 0.000, 0.280, 0.095)
    call BlzFrameSetScale(text, 0.78)
    call WUI_ThemeText(text, "|cffffd36bMAKE THE CONTROLS YOURS|r|n|nOpen |cffffd36bHotkeys|r (top right): click a key tile, then press your new key. Occupied keys are rejected.|n|n|cffffd36bSave|r there keeps your bindings and interface preferences.|n|nPress |cffffd36bESC|r or Close to exit. Type |cffffd36b-help|r to reopen this guide.")
    call BlzFrameSetEnable(text, false)
    set ss_HelpCountdown = BlzCreateFrameByType("TEXT", "WOSHelpCountdown", ss_HelpPanel, "", 0)
    call WUI_Pin(ss_HelpCountdown, ss_HelpPanel, -0.040, -0.073, 0.230, 0.020)
    call BlzFrameSetScale(ss_HelpCountdown, 0.90)
    call BlzFrameSetTextAlignment(ss_HelpCountdown, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
    call BlzFrameSetEnable(ss_HelpCountdown, false)
    set closeButton = WUI_TextButton("WOSHelpClose", ss_HelpPanel, "Close (Esc)", 0.110, 0.025)
    call WUI_Pin(closeButton, ss_HelpPanel, 0.000, -0.099, 0.110, 0.025)
    call WUI_Tooltip(closeButton, "|cffd5b876CLOSE WINDOW|r|nHotkey: ESC")
    call BlzTriggerRegisterFrameEvent(click, closeButton, FRAMEEVENT_CONTROL_CLICK)
    call TriggerAddAction(click, function SaveSystem_HelpClick)
    loop
        exitwhen pid >= 5
        set ss_HelpCard[pid] = WUI_Window("WOSHelpCallout", ss_HelpPanel, 0, 0)
        call BlzFrameSetSize(ss_HelpCard[pid], 0.165, 0.060)
        set text = BlzCreateFrameByType("TEXT", "WOSHelpCalloutText", ss_HelpCard[pid], "", 0)
        call BlzFrameSetScale(text, 0.72)
        call WUI_Pin(text, ss_HelpCard[pid], 0.000, 0.000, 0.210, 0.067)
        if pid == 0 then
            call WUI_ThemeText(text, "|cffffd36bMENU & SETTINGS|r|nOpen the Warcraft menu here: Options, video, sound and game settings.")
        elseif pid == 1 then
            call WUI_ThemeText(text, "|cffffd36bMATCH STATISTICS [F2]|r|nTeam damage, healing, kills and items. F2 toggles the board; Esc closes it.")
        elseif pid == 2 then
            call WUI_ThemeText(text, "|cffffd36bEXTRA HERO STATS|r|nClick this button beside your portrait to cycle through 1, 2 or 3 stat columns.")
        elseif pid == 3 then
            call WUI_ThemeText(text, "|cffffd36bAUTO BUY|r|nTurn AUTOBUY on to build recommended items as you earn gold. Tab opens the shop.")
        else
            call WUI_ThemeText(text, "|cffffd36bWOS APP|r|nView global match statistics and set custom music for your games. Click WOS App to get the application link.")
        endif
        call BlzFrameSetEnable(text, false)
        call BlzFrameSetEnable(ss_HelpCard[pid], false)
        set ss_HelpArrow[pid] = BlzCreateFrameByType("BACKDROP", "WOSHelpArrow", ss_HelpPanel, "", 0)
        if pid < 2 or pid == 4 then
            call WUI_ThemeTexture(ss_HelpArrow[pid], "UI\\WOS\\help-arrow-up.blp", 0, true)
        else
            call WUI_ThemeTexture(ss_HelpArrow[pid], "UI\\WOS\\help-arrow-down.blp", 0, true)
        endif
        call BlzFrameSetEnable(ss_HelpArrow[pid], false)
        set pid = pid + 1
    endloop
    set pid = 0
    loop
        exitwhen pid >= 10
        call TriggerRegisterPlayerChatEvent(chat, Player(pid), "-help", true)
        call BlzTriggerRegisterPlayerSyncEvent(guideSync, Player(pid), "WOS2GUIDE", false)
        set pid = pid + 1
    endloop
    call TriggerAddAction(chat, function SaveSystem_HelpChat)
    call TriggerAddAction(guideSync, function SaveSystem_HelpSync)

    call BlzFrameSetVisible(ss_HelpPanel, false)
    set ss_HelpTimer = CreateTimer()
    call TimerStart(ss_HelpTimer, 0.25, true, function SaveSystem_HelpTick)
    set text = null
    set closeButton = null
    set arrow = null
    set click = null
    set chat = null
endfunction

//==============================================================================
// GAMEPLAY HOOKS: SAVE DATA NEVER ENTERS GAMEPLAY STATE
//==============================================================================

function SaveSystem_SetCurrentHero takes player whichPlayer, unit whichHero returns nothing
    local integer slot = 0
    local integer heroId = 0
    local integer pid
    if whichPlayer == null then
        return
    endif
    set pid = GetPlayerId(whichPlayer)
    if not IsGamePlayerSlot(pid) then
        return
    endif
    call SaveSystem_MatchEnsureParticipant(pid, ss_Identity[pid])
    if whichHero != null then
        set heroId = GetUnitTypeId(whichHero)
        call SaveSystem_MatchSnapshotHero(pid, whichHero)
    endif
    if GetLocalPlayer() != whichPlayer then
        return
    endif
    if heroId != ss_LocalMatchHeroId then
        set ss_LocalMatchHeroId = heroId
        set ss_LocalMatchRoundWins = 0
        set ss_LocalMatchRoundLosses = 0
        loop
            exitwhen slot >= 6
            set ss_LocalMatchBuild[slot] = 0
            set slot = slot + 1
        endloop
    endif
endfunction

function SaveSystem_ClearMatchItems takes integer pid returns nothing
endfunction

function SaveSystem_MarkItemUsed takes integer pid, integer itemId returns nothing
endfunction

function SaveSystem_OnItemAcquired takes unit whichHero, item whichItem returns nothing
endfunction

function SaveSystem_OnItemPickup takes nothing returns nothing
endfunction

function SaveSystem_RecordItemUsed takes integer source, integer heroId, integer itemId, boolean isWin returns nothing
endfunction

function SaveSystem_RecordItemFinal takes integer source, integer heroId, integer itemId, boolean isWin returns nothing
endfunction

function SaveSystem_RecordHeroRelation takes player whichPlayer, unit whichHero, unit otherHero, boolean isTeammate, boolean isWin returns nothing
endfunction

function SaveSystem_OnRoundEnd takes player whichPlayer, boolean isWin returns nothing
    local integer pid
    if whichPlayer == null then
        return
    endif
    set pid = GetPlayerId(whichPlayer)
    if not IsGamePlayerSlot(pid) then
        return
    endif
    if SaveSystem_IsMatchPid(pid) and ss_MatchParticipant[pid] and not ss_MatchLeft[pid] then
        set ss_MatchRoundsPlayed[pid] = ss_MatchRoundsPlayed[pid] + 1
        if isWin then
            set ss_MatchRoundWins[pid] = ss_MatchRoundWins[pid] + 1
        else
            set ss_MatchRoundLosses[pid] = ss_MatchRoundLosses[pid] + 1
        endif
        call SaveSystem_MatchSnapshotHero(pid, ss_MatchHero[pid])
    endif
    if GetLocalPlayer() != whichPlayer then
        return
    endif
    if isWin then
        set ss_LocalMatchRoundWins = ss_LocalMatchRoundWins + 1
    else
        set ss_LocalMatchRoundLosses = ss_LocalMatchRoundLosses + 1
    endif
endfunction

function SaveSystem_OnGameEndDetailed takes player whichPlayer, unit whichHero, boolean isWin, integer kills, integer deaths returns nothing
    local integer slot = 0
    local integer pid
    local item whichItem
    if whichPlayer == null then
        return
    endif
    set pid = GetPlayerId(whichPlayer)
    if not IsGamePlayerSlot(pid) then
        return
    endif
    if SaveSystem_IsMatchPid(pid) and ss_MatchParticipant[pid] then
        if whichHero == null then
            set whichHero = ss_MatchHero[pid]
        endif
        call SaveSystem_MatchSnapshotHero(pid, whichHero)
    endif
    // This branch changes only local scalars. It creates no handles and performs
    // no disk I/O. The synchronized final scheduler does the actual write later.
    if GetLocalPlayer() == whichPlayer and not ss_LocalResultPending and not ss_LocalSaveWritten then
        set ss_LocalOwnerPid = pid
        set ss_LocalPendingWin = isWin
        if whichHero != null then
            set ss_LocalMatchHeroId = GetUnitTypeId(whichHero)
        endif
        if kills < 0 then
            set kills = 0
        endif
        if deaths < 0 then
            set deaths = 0
        endif
        set ss_LocalMatchKills = kills
        set ss_LocalMatchDeaths = deaths
        loop
            exitwhen slot >= 6
            set ss_LocalMatchBuild[slot] = 0
            if whichHero != null then
                set whichItem = UnitItemInSlot(whichHero, slot)
                if whichItem != null then
                    set ss_LocalMatchBuild[slot] = GetItemTypeId(whichItem)
                endif
            endif
            set whichItem = null
            set slot = slot + 1
        endloop
        set ss_LocalResultPending = true
    endif
    set whichItem = null
endfunction

function SaveSystem_OnGameEndEx takes player whichPlayer, unit whichHero, boolean isWin returns nothing
    call SaveSystem_OnGameEndDetailed(whichPlayer, whichHero, isWin, -1, -1)
endfunction

function SaveSystem_OnGameEnd takes player whichPlayer, boolean isWin returns nothing
    call SaveSystem_OnGameEndDetailed(whichPlayer, null, isWin, -1, -1)
endfunction

//==============================================================================
// LOCAL CAREER GETTERS. Every non-zero result belongs to GetLocalPlayer only.
//==============================================================================

function SaveSystem_GetGamesPlayed takes player whichPlayer returns integer
    if whichPlayer == GetLocalPlayer() then
        if ss_AppLoaded then
            return ss_AppGames
        endif
        return ss_LocalGames
    endif
    return 0
endfunction

function SaveSystem_GetGamesWon takes player whichPlayer returns integer
    if whichPlayer == GetLocalPlayer() then
        if ss_AppLoaded then
            return ss_AppWins
        endif
        return ss_LocalWins
    endif
    return 0
endfunction

function SaveSystem_GetGamesLost takes player whichPlayer returns integer
    return SaveSystem_GetGamesPlayed(whichPlayer) - SaveSystem_GetGamesWon(whichPlayer)
endfunction

function SaveSystem_GetRoundWins takes player whichPlayer returns integer
    local integer record = 0
    local integer total = 0
    if whichPlayer != GetLocalPlayer() then
        return 0
    endif
    loop
        exitwhen record >= ss_LocalHeroCount
        set total = total + ss_LocalHeroRoundWins[record]
        set record = record + 1
    endloop
    return total
endfunction

function SaveSystem_GetRoundLosses takes player whichPlayer returns integer
    local integer record = 0
    local integer total = 0
    if whichPlayer != GetLocalPlayer() then
        return 0
    endif
    loop
        exitwhen record >= ss_LocalHeroCount
        set total = total + ss_LocalHeroRoundLosses[record]
        set record = record + 1
    endloop
    return total
endfunction

function SaveSystem_GetHeroGames takes player whichPlayer, integer heroId returns integer
    local integer record
    if whichPlayer != GetLocalPlayer() then
        return 0
    endif
    if ss_AppLoaded then
        set record = SaveSystem_AppFindHero(heroId)
        if record >= 0 then
            return ss_AppHeroGames[record]
        endif
    endif
    set record = SaveSystem_LocalFindHero(heroId)
    if record < 0 then
        return 0
    endif
    return ss_LocalHeroGames[record]
endfunction

function SaveSystem_GetRecordedHeroId takes player whichPlayer, integer rank returns integer
    local integer index = 0
    if whichPlayer != GetLocalPlayer() or rank < 1 then
        return 0
    endif
    if rank <= ss_LocalHeroCount then
        return ss_LocalHeroId[rank - 1]
    endif
    set rank = rank - ss_LocalHeroCount
    if ss_AppLoaded then
        loop
            exitwhen index >= ss_AppHeroCount
            if SaveSystem_LocalFindHero(ss_AppHeroId[index]) < 0 then
                set rank = rank - 1
                if rank == 0 then
                    return ss_AppHeroId[index]
                endif
            endif
            set index = index + 1
        endloop
    endif
    return 0
endfunction

function SaveSystem_GetHeroWins takes player whichPlayer, integer heroId returns integer
    local integer record
    if whichPlayer != GetLocalPlayer() then
        return 0
    endif
    if ss_AppLoaded then
        set record = SaveSystem_AppFindHero(heroId)
        if record >= 0 then
            return ss_AppHeroWins[record]
        endif
    endif
    set record = SaveSystem_LocalFindHero(heroId)
    if record < 0 then
        return 0
    endif
    return ss_LocalHeroWins[record]
endfunction

function SaveSystem_GetHeroExtraValue takes player whichPlayer, integer heroId, integer field returns integer
    local integer record
    if whichPlayer != GetLocalPlayer() then
        return 0
    endif
    set record = SaveSystem_AppExtHero(heroId)
    if record >= 0 and ss_AppXHas[record] and field >= 0 and field <= 7 then
        if field >= 2 or ss_AppX[record*8] + ss_AppX[record*8 + 1] > 0 then
            return ss_AppX[record*8 + field]
        endif
    endif
    set record = SaveSystem_LocalFindHero(heroId)
    if record < 0 then
        return 0
    endif
    if field == 0 then
        return ss_LocalHeroRoundWins[record]
    elseif field == 1 then
        return ss_LocalHeroRoundLosses[record]
    elseif field == 2 then
        return ss_LocalHeroCombatGames[record]
    elseif field == 3 then
        return ss_LocalHeroTotalKills[record]
    elseif field == 4 then
        return ss_LocalHeroTotalDeaths[record]
    elseif field == 5 then
        return ss_LocalHeroBestKills[record]
    elseif field == 6 then
        return ss_LocalHeroBestDeaths[record]
    endif
    return ss_LocalHeroBestKd100[record]
endfunction

function SaveSystem_GetHeroRoundWins takes player whichPlayer, integer heroId returns integer
    return SaveSystem_GetHeroExtraValue(whichPlayer, heroId, 0)
endfunction

function SaveSystem_GetHeroRoundLosses takes player whichPlayer, integer heroId returns integer
    return SaveSystem_GetHeroExtraValue(whichPlayer, heroId, 1)
endfunction

function SaveSystem_GetHeroCombatGames takes player whichPlayer, integer heroId returns integer
    return SaveSystem_GetHeroExtraValue(whichPlayer, heroId, 2)
endfunction

function SaveSystem_GetHeroTotalKills takes player whichPlayer, integer heroId returns integer
    return SaveSystem_GetHeroExtraValue(whichPlayer, heroId, 3)
endfunction

function SaveSystem_GetHeroTotalDeaths takes player whichPlayer, integer heroId returns integer
    return SaveSystem_GetHeroExtraValue(whichPlayer, heroId, 4)
endfunction

function SaveSystem_GetHeroBestKills takes player whichPlayer, integer heroId returns integer
    return SaveSystem_GetHeroExtraValue(whichPlayer, heroId, 5)
endfunction

function SaveSystem_GetHeroBestDeaths takes player whichPlayer, integer heroId returns integer
    return SaveSystem_GetHeroExtraValue(whichPlayer, heroId, 6)
endfunction

function SaveSystem_GetHeroBestKd100 takes player whichPlayer, integer heroId returns integer
    return SaveSystem_GetHeroExtraValue(whichPlayer, heroId, 7)
endfunction

function SaveSystem_GetGlobalGamesPlayed takes nothing returns integer
    return ss_LocalGames
endfunction

function SaveSystem_GetGlobalGamesWon takes nothing returns integer
    return ss_LocalWins
endfunction

function SaveSystem_GetGlobalHeroGames takes integer heroId returns integer
    local integer record = SaveSystem_LocalFindHero(heroId)
    if record < 0 then
        return 0
    endif
    return ss_LocalHeroGames[record]
endfunction

function SaveSystem_GetGlobalHeroWins takes integer heroId returns integer
    local integer record = SaveSystem_LocalFindHero(heroId)
    if record < 0 then
        return 0
    endif
    return ss_LocalHeroWins[record]
endfunction

function SaveSystem_GetGlobalHeroExtraValue takes integer heroId, integer field returns integer
    local integer record = SaveSystem_LocalFindHero(heroId)
    if record < 0 then
        return 0
    endif
    if field == 0 then
        return ss_LocalHeroRoundWins[record]
    elseif field == 1 then
        return ss_LocalHeroRoundLosses[record]
    elseif field == 2 then
        return ss_LocalHeroCombatGames[record]
    elseif field == 3 then
        return ss_LocalHeroTotalKills[record]
    elseif field == 4 then
        return ss_LocalHeroTotalDeaths[record]
    elseif field == 5 then
        return ss_LocalHeroBestKills[record]
    elseif field == 6 then
        return ss_LocalHeroBestDeaths[record]
    endif
    return ss_LocalHeroBestKd100[record]
endfunction

function SaveSystem_GetGlobalHeroRoundWins takes integer heroId returns integer
    return SaveSystem_GetGlobalHeroExtraValue(heroId, 0)
endfunction

function SaveSystem_GetGlobalHeroRoundLosses takes integer heroId returns integer
    return SaveSystem_GetGlobalHeroExtraValue(heroId, 1)
endfunction

function SaveSystem_GetGlobalHeroCombatGames takes integer heroId returns integer
    return SaveSystem_GetGlobalHeroExtraValue(heroId, 2)
endfunction

function SaveSystem_GetGlobalHeroTotalKills takes integer heroId returns integer
    return SaveSystem_GetGlobalHeroExtraValue(heroId, 3)
endfunction

function SaveSystem_GetGlobalHeroTotalDeaths takes integer heroId returns integer
    return SaveSystem_GetGlobalHeroExtraValue(heroId, 4)
endfunction

// Сервер знает только финальную сборку: "used" для предметов WOS App = финальная.
function SaveSystem_AppItemValue takes integer heroId, integer itemId, integer field returns integer
    local integer record = SaveSystem_AppExtHero(heroId)
    local integer index = 0
    if record < 0 or itemId == 0 then
        return -1
    endif
    loop
        exitwhen index >= 6
        if index < ss_AppBestCount[record] and ss_AppBestId[record*6 + index] == itemId then
            if field == 0 or field == 2 then
                return ss_AppBestGames[record*6 + index]
            endif
            return ss_AppBestWins[record*6 + index]
        endif
        if index < ss_AppLastCount[record] and ss_AppLastId[record*6 + index] == itemId then
            if field == 0 or field == 2 then
                return ss_AppLastGames[record*6 + index]
            endif
            return ss_AppLastWins[record*6 + index]
        endif
        set index = index + 1
    endloop
    return -1
endfunction

function SaveSystem_GetItemValue takes player whichPlayer, integer heroId, integer itemId, integer field returns integer
    local integer record
    if whichPlayer != GetLocalPlayer() then
        return 0
    endif
    set record = SaveSystem_AppItemValue(heroId, itemId, field)
    if record >= 0 then
        return record
    endif
    set record = SaveSystem_LocalFindItem(heroId, itemId)
    if record < 0 then
        return 0
    endif
    if field == 0 then
        return ss_LocalItemFinalGames[record]
    elseif field == 1 then
        return ss_LocalItemFinalWins[record]
    elseif field == 2 then
        return ss_LocalItemUsedGames[record]
    endif
    return ss_LocalItemUsedWins[record]
endfunction

function SaveSystem_RebuildGlobalItemCache takes nothing returns nothing
endfunction

function SaveSystem_GlobalItemCacheTick takes nothing returns nothing
endfunction

function SaveSystem_GetGlobalItemValue takes integer heroId, integer itemId, integer field returns integer
    local integer record = SaveSystem_LocalFindItem(heroId, itemId)
    if record < 0 then
        return 0
    endif
    if field == 0 then
        return ss_LocalItemFinalGames[record]
    elseif field == 1 then
        return ss_LocalItemFinalWins[record]
    elseif field == 2 then
        return ss_LocalItemUsedGames[record]
    endif
    return ss_LocalItemUsedWins[record]
endfunction

function SaveSystem_LocalBestItemIdMin takes integer heroId, integer rank, integer minGames returns integer
    local integer position = 0
    local integer record
    local integer check
    local integer games
    local integer wins
    local integer bestRecord
    local integer bestGames
    local integer bestWins
    local boolean alreadySelected
    if rank < 1 or rank > 12 then
        return 0
    endif
    loop
        exitwhen position >= rank
        set record = 0
        set bestRecord = -1
        set bestGames = 0
        set bestWins = 0
        loop
            exitwhen record >= ss_LocalItemCount
            if ss_LocalItemHeroId[record] == heroId then
                set games = ss_LocalItemFinalGames[record]
                set wins = ss_LocalItemFinalWins[record]
                set alreadySelected = false
                set check = 0
                loop
                    exitwhen check >= position
                    if ss_LocalRankScratch[check] == record then
                        set alreadySelected = true
                    endif
                    set check = check + 1
                endloop
                if not alreadySelected and games >= minGames then
                    if bestRecord < 0 or wins*bestGames > bestWins*games or (wins*bestGames == bestWins*games and games > bestGames) then
                        set bestRecord = record
                        set bestGames = games
                        set bestWins = wins
                    endif
                endif
            endif
            set record = record + 1
        endloop
        if bestRecord < 0 then
            return 0
        endif
        set ss_LocalRankScratch[position] = bestRecord
        set position = position + 1
    endloop
    return ss_LocalItemId[ss_LocalRankScratch[rank - 1]]
endfunction

function SaveSystem_GetGlobalBestItemIdMin takes integer heroId, integer rank, integer minGames returns integer
    return SaveSystem_LocalBestItemIdMin(heroId, rank, minGames)
endfunction

function SaveSystem_GetGlobalBestItemId takes integer heroId, integer rank returns integer
    local integer result = SaveSystem_LocalBestItemIdMin(heroId, rank, 2)
    if result == 0 then
        return SaveSystem_LocalBestItemIdMin(heroId, rank, 1)
    endif
    return result
endfunction

function SaveSystem_GetBestItemIdMin takes player whichPlayer, integer heroId, integer rank, integer minGames returns integer
    if whichPlayer != GetLocalPlayer() then
        return 0
    endif
    return SaveSystem_LocalBestItemIdMin(heroId, rank, minGames)
endfunction

function SaveSystem_GetBestItemId takes player whichPlayer, integer heroId, integer rank returns integer
    local integer result
    if whichPlayer != GetLocalPlayer() then
        return 0
    endif
    set result = SaveSystem_AppExtHero(heroId)
    if result >= 0 and ss_AppBestCount[result] > 0 then
        if rank >= 1 and rank <= ss_AppBestCount[result] then
            return ss_AppBestId[result*6 + rank - 1]
        endif
        return 0
    endif
    set result = SaveSystem_LocalBestItemIdMin(heroId, rank, 2)
    if result == 0 then
        return SaveSystem_LocalBestItemIdMin(heroId, rank, 1)
    endif
    return result
endfunction

function SaveSystem_GetLastBuildItemId takes player whichPlayer, integer heroId, integer slot returns integer
    local integer record
    if whichPlayer != GetLocalPlayer() or slot < 0 or slot >= 6 then
        return 0
    endif
    set record = SaveSystem_AppExtHero(heroId)
    if record >= 0 and ss_AppLastCount[record] > 0 then
        if slot < ss_AppLastCount[record] then
            return ss_AppLastId[record*6 + slot]
        endif
        return 0
    endif
    set record = SaveSystem_LocalFindHero(heroId)
    if record < 0 then
        return 0
    endif
    return ss_LocalLastBuild[record*6 + slot]
endfunction

// relationType: 0 GOOD AGAINST, 1 BAD AGAINST, 2 GOOD WITH, 3 BAD WITH (только WOS App).
function SaveSystem_GetBestRelationHeroId takes player whichPlayer, integer heroId, integer relationType, integer rank returns integer
    local integer record
    if whichPlayer != GetLocalPlayer() or relationType < 0 or relationType > 3 or rank < 1 or rank > 5 then
        return 0
    endif
    set record = SaveSystem_AppExtHero(heroId)
    if record < 0 then
        return 0
    endif
    set record = record*4 + relationType
    if rank > ss_AppRelCount[record] then
        return 0
    endif
    return ss_AppRelId[record*5 + rank - 1]
endfunction

// field: 0 — игры, 1 — победы.
function SaveSystem_GetRelationValue takes player whichPlayer, integer heroId, integer otherHeroId, integer relationType, integer field returns integer
    local integer record
    local integer index = 0
    if whichPlayer != GetLocalPlayer() or relationType < 0 or relationType > 3 or otherHeroId == 0 then
        return 0
    endif
    set record = SaveSystem_AppExtHero(heroId)
    if record < 0 then
        return 0
    endif
    set record = record*4 + relationType
    loop
        exitwhen index >= ss_AppRelCount[record]
        if ss_AppRelId[record*5 + index] == otherHeroId then
            if field == 0 then
                return ss_AppRelGames[record*5 + index]
            endif
            return ss_AppRelWins[record*5 + index]
        endif
        set index = index + 1
    endloop
    return 0
endfunction

function SaveSystem_GetRelationGames takes player whichPlayer, integer heroId, integer otherHeroId, integer relationType returns integer
    return SaveSystem_GetRelationValue(whichPlayer, heroId, otherHeroId, relationType, 0)
endfunction

function SaveSystem_GetRelationWins takes player whichPlayer, integer heroId, integer otherHeroId, integer relationType returns integer
    return SaveSystem_GetRelationValue(whichPlayer, heroId, otherHeroId, relationType, 1)
endfunction

function SaveSystem_GetItemFinalGames takes player whichPlayer, integer heroId, integer itemId returns integer
    return SaveSystem_GetItemValue(whichPlayer, heroId, itemId, 0)
endfunction

function SaveSystem_GetItemFinalWins takes player whichPlayer, integer heroId, integer itemId returns integer
    return SaveSystem_GetItemValue(whichPlayer, heroId, itemId, 1)
endfunction

function SaveSystem_GetItemUsedGames takes player whichPlayer, integer heroId, integer itemId returns integer
    return SaveSystem_GetItemValue(whichPlayer, heroId, itemId, 2)
endfunction

function SaveSystem_GetItemUsedWins takes player whichPlayer, integer heroId, integer itemId returns integer
    return SaveSystem_GetItemValue(whichPlayer, heroId, itemId, 3)
endfunction

function SaveSystem_GetGlobalItemFinalGames takes integer heroId, integer itemId returns integer
    return SaveSystem_GetGlobalItemValue(heroId, itemId, 0)
endfunction

function SaveSystem_GetGlobalItemFinalWins takes integer heroId, integer itemId returns integer
    return SaveSystem_GetGlobalItemValue(heroId, itemId, 1)
endfunction

function SaveSystem_GetGlobalItemUsedGames takes integer heroId, integer itemId returns integer
    return SaveSystem_GetGlobalItemValue(heroId, itemId, 2)
endfunction

function SaveSystem_GetGlobalItemUsedWins takes integer heroId, integer itemId returns integer
    return SaveSystem_GetGlobalItemValue(heroId, itemId, 3)
endfunction

function SaveSystem_IsLocalLoadFinished takes nothing returns boolean
    return ss_LocalLoadFinished
endfunction

function SaveSystem_GetLocalLoadedRecordCount takes nothing returns integer
    return ss_LocalLoadedRecordCount
endfunction

function SaveSystem_GetLocalRejectedRecordCount takes nothing returns integer
    return ss_LocalRejectedRecordCount
endfunction

function SaveSystem_GetLocalSavedRecordCount takes nothing returns integer
    return ss_LocalSavedRecordCount
endfunction

function SaveSystem_IsLocalSaveWritten takes nothing returns boolean
    return ss_LocalSaveWritten
endfunction

function SaveSystem_IsLocalLegacyImported takes nothing returns boolean
    return ss_LocalLegacyImported
endfunction

function SaveSystem_IsLocalLoadFailed takes nothing returns boolean
    return ss_LocalLoadFailed
endfunction

function SaveSystem_Percent takes integer wins, integer games returns integer
    if games <= 0 then
        return 0
    endif
    return wins*100/games
endfunction

//==============================================================================
// LOCAL TEXT COMMANDS
//==============================================================================

function SaveSystem_PrintStats takes player whichPlayer returns nothing
    call DisplayTextToPlayer(whichPlayer, 0.00, 0.00, "Карьера " + SaveSystem_CareerSource() + ": игр " + I2S(SaveSystem_GetGamesPlayed(whichPlayer)) + ", побед " + I2S(SaveSystem_GetGamesWon(whichPlayer)) + ".")
    if whichPlayer == GetLocalPlayer() then
        call DisplayTextToPlayer(whichPlayer, 0.00, 0.00, "Локально: игр " + I2S(ss_LocalGames) + ", побед " + I2S(ss_LocalWins) + ".")
    endif
endfunction

function SaveSystem_PrintHeroStats takes player whichPlayer returns nothing
    call DisplayTextToPlayer(whichPlayer, 0.00, 0.00, "Личная история героев сохранена локально. Подробности доступны в Career UI.")
endfunction

function SaveSystem_PrintItemStats takes player whichPlayer returns nothing
    call DisplayTextToPlayer(whichPlayer, 0.00, 0.00, "Личные предметы и последняя сборка сохранены локально. Подробности доступны в Career UI.")
endfunction

function SaveSystem_PrintStatsEnglish takes player whichPlayer returns nothing
    call SaveSystem_PrintStats(whichPlayer)
endfunction

function SaveSystem_PrintHeroStatsEnglish takes player whichPlayer returns nothing
    call SaveSystem_PrintHeroStats(whichPlayer)
endfunction

function SaveSystem_PrintItemStatsEnglish takes player whichPlayer returns nothing
    call SaveSystem_PrintItemStats(whichPlayer)
endfunction

function SaveSystem_PrintLoadInfo takes player whichPlayer returns nothing
    local integer pid
    local string status
    if whichPlayer == null or whichPlayer != GetLocalPlayer() then
        return
    endif
    set pid = GetPlayerId(whichPlayer)
    if not IsGamePlayerSlot(pid) then
        return
    endif
    if ss_LocalLoadFailed then
        set status = "|cffff7777Ошибка чтения; прежний файл сохранён.|r"
    elseif ss_LocalSaveWritten then
        set status = "|cff76d7a8Профиль сохранён.|r"
    elseif ss_LocalHeaderLoaded then
        set status = "|cff76d7a8Профиль загружен.|r"
    else
        set status = "Новый профиль: сохранение будет после завершения матча."
    endif
    call DisplayTextToPlayer(whichPlayer, 0.00, 0.00, status + " Файл: " + SaveSystem_LocalFilePath(pid))
    call DisplayTextToPlayer(whichPlayer, 0.00, 0.00, "Источник: " + SaveSystem_CareerSource() + "; файл WOSApp: " + SaveSystem_AppFilePath(pid))
    if ss_AppInvalid then
        call DisplayTextToPlayer(whichPlayer, 0.00, 0.00, "Профиль WOSApp отклонён; используется локальная карьера.")
    endif
    if ss_PartWarning then
        call DisplayTextToPlayer(whichPlayer, 0.00, 0.00, "|cffff7777Сейв записан не полностью: мало рабочих носителей.|r")
    endif
    if ss_AppExtLoaded then
        call DisplayTextToPlayer(whichPlayer, 0.00, 0.00, "WOSApp APP2: |cff76d7a8загружен|r.")
    elseif ss_AppExtInvalid or ss_AppExtChunkCount > 0 then
        call DisplayTextToPlayer(whichPlayer, 0.00, 0.00, "WOSApp APP2: |cffff7777отклонён|r.")
    endif
    call DisplayTextToPlayer(whichPlayer, 0.00, 0.00, "Игры: " + I2S(ss_LocalGames) + "; победы: " + I2S(ss_LocalWins) + "; записей загружено: " + I2S(ss_LocalLoadedRecordCount) + "; отклонено: " + I2S(ss_LocalRejectedRecordCount))
    call SaveSystem_LoadUIProfile()
    call DisplayTextToPlayer(whichPlayer, 0.00, 0.00, "Winter UI: " + I2S(ss_UISeasonGames) + " / " + I2S(WOS_UI_WINTER_MATCHES))
endfunction

function SaveSystem_OnChat takes nothing returns nothing
    local player whichPlayer = GetTriggerPlayer()
    local string message = GetEventPlayerChatString()
    if message == "-stats" then
        call SaveSystem_PrintStats(whichPlayer)
    elseif message == "-hstats" then
        call SaveSystem_PrintHeroStats(whichPlayer)
    elseif message == "-istats" then
        call SaveSystem_PrintItemStats(whichPlayer)
    elseif message == "-saveinfo" then
        call SaveSystem_PrintLoadInfo(whichPlayer)
    endif
    set whichPlayer = null
endfunction

function SaveSystem_RegisterChat takes nothing returns nothing
    local integer pid = 0
    if ss_ChatTrigger != null then
        return
    endif
    set ss_ChatTrigger = CreateTrigger()
    loop
        exitwhen pid >= SAVE_BOT_MAX_PLAYERS
        call TriggerRegisterPlayerChatEvent(ss_ChatTrigger, Player(pid), "-stats", true)
        call TriggerRegisterPlayerChatEvent(ss_ChatTrigger, Player(pid), "-hstats", true)
        call TriggerRegisterPlayerChatEvent(ss_ChatTrigger, Player(pid), "-istats", true)
        call TriggerRegisterPlayerChatEvent(ss_ChatTrigger, Player(pid), "-saveinfo", true)
        set pid = pid + 1
    endloop
    call TriggerAddAction(ss_ChatTrigger, function SaveSystem_OnChat)
endfunction

//==============================================================================
// INITIALIZATION: FREEZE LOBBY IDENTITIES, THEN LOAD FROM A SHARED TIMER
//==============================================================================

function SaveSystem_SetIdentity takes player whichPlayer, string stableName returns nothing
    local integer pid
    if whichPlayer == null then
        return
    endif
    set pid = GetPlayerId(whichPlayer)
    if not IsGamePlayerSlot(pid) then
        return
    endif
    if ss_Identity[pid] != null and ss_Identity[pid] != "" and ss_IdentityKeyA[pid] != 0 and ss_IdentityKeyB[pid] != 0 then
        return
    endif
    if stableName == null or stableName == "" then
        if ss_Identity[pid] != null and ss_Identity[pid] != "" then
            set stableName = ss_Identity[pid]
        else
            set stableName = GetPlayerName(whichPlayer)
        endif
    endif
    if stableName == null or stableName == "" then
        set stableName = "Player" + I2S(pid)
    endif
    set ss_Identity[pid] = stableName
    set ss_IdentityKeyA[pid] = 0
    set ss_IdentityKeyB[pid] = 0
    call SaveSystem_EnsureIdentity(pid)
endfunction

// Start the grace period after the last owner, not in the middle of the
// queue. F2, L, F3 and F4 register during the first six scoreboard slices.
private function SaveSystem_WaitForBindings takes nothing returns nothing
    if WUI_OwnersDone() then
        call TimerStart(ss_SettingsLoadTimer, 0.50, false, function SaveSystem_LoadSettings)
    else
        call TimerStart(ss_SettingsLoadTimer, 0.125, false, function SaveSystem_WaitForBindings)
    endif
endfunction

function SaveSystem_ScheduleSettings takes nothing returns nothing
    if ss_SettingsLoadTimer == null then
        set ss_SettingsLoadTimer = CreateTimer()
        call SaveSystem_WaitForBindings()
    endif
endfunction

function SaveSystem_Init takes nothing returns nothing
    local integer pid = 0
    if ss_Initialized then
        return
    endif
    set ss_Initialized = true
    loop
        exitwhen pid >= SAVE_BOT_MAX_PLAYERS
        if ss_Identity[pid] == null or ss_Identity[pid] == "" then
            call SaveSystem_SetIdentity(Player(pid), GetPlayerName(Player(pid)))
        endif
        call SaveSystem_EnsureIdentity(pid)
        set pid = pid + 1
    endloop
    call SaveSystem_RegisterLobbyParticipants()
    set ss_MatchLeaveTrigger = CreateTrigger()
    set pid = 0
    loop
        exitwhen pid >= SAVE_BOT_MAX_PLAYERS
        call TriggerRegisterPlayerEvent(ss_MatchLeaveTrigger, Player(pid), EVENT_PLAYER_LEAVE)
        set pid = pid + 1
    endloop
    call TriggerAddAction(ss_MatchLeaveTrigger, function SaveSystem_OnMatchPlayerLeave)
    // Let core HUD construction start before reading the career file.
    // Settings wait for the owners to register their hotkeys.
    set ss_StartupLoadTimer = CreateTimer()
    call TimerStart(ss_StartupLoadTimer, 1.25, false, function SaveSystem_InitLoad)
    // Checkpoint 27b: created on every client (same handles everywhere).
    set ss_ParseTrigger = CreateTrigger()
    call TriggerAddCondition(ss_ParseTrigger, Condition(function SaveSystem_LocalCareerParseChunk))
    set ss_AppExtTrigger = CreateTrigger()
    call TriggerAddCondition(ss_AppExtTrigger, Condition(function SaveSystem_AppExtParseChunk))
    set ss_SettingsSync = CreateTrigger()
    set pid = 0
    loop
        exitwhen pid >= 10
        call BlzTriggerRegisterPlayerSyncEvent(ss_SettingsSync, Player(pid), SAVE_SETTINGS_SYNC, false)
        call BlzTriggerRegisterPlayerSyncEvent(ss_SettingsSync, Player(pid), "WOS2SAVE", false)
        set pid = pid + 1
    endloop
    call TriggerAddAction(ss_SettingsSync, function SaveSystem_OnSettingsSync)
    // Settings after the UI owners registered their hotkeys (bootstrap 0.10).
    call WUI_OnReady(function SaveSystem_ScheduleSettings)
    call WUI_OnReady(function SaveSystem_CreateSaveButton)
    call WUI_OnReady(function SaveSystem_CreateHelp)
endfunction

//==============================================================================
// LEGACY API STUBS KEPT ONLY FOR SOURCE COMPATIBILITY
//==============================================================================

function SaveSystem_AlphabetIndex takes string ch returns integer
    return -1
endfunction

function SaveSystem_Keystream takes integer pos returns integer
    return 0
endfunction

function SaveSystem_Encrypt takes string plain returns string
    return plain
endfunction

function SaveSystem_Decrypt takes string cipher returns string
    return cipher
endfunction

function SaveSystem_Checksum takes string body returns integer
    return StringHash(body)
endfunction

function SaveSystem_LastDot takes string value returns integer
    return -1
endfunction

function SaveSystem_ParseToken takes string value returns string
    return ""
endfunction

function SaveSystem_ParseInt takes string value returns integer
    return 0
endfunction

function SaveSystem_MakeRecord takes string body returns string
    return body
endfunction

function SaveSystem_FindSource takes integer keyA, integer keyB returns integer
    return -1
endfunction

function SaveSystem_ClearSourceRecords takes integer source returns nothing
endfunction

function SaveSystem_EnsureSource takes integer keyA, integer keyB, integer incomingGames returns integer
    return -1
endfunction

function SaveSystem_PlayerSource takes integer pid returns integer
    return -1
endfunction

function SaveSystem_FindHeroRecord takes integer source, integer heroId returns integer
    return -1
endfunction

function SaveSystem_EnsureHeroRecord takes integer source, integer heroId returns integer
    return -1
endfunction

function SaveSystem_FindItemRecord takes integer source, integer heroId, integer itemId returns integer
    return -1
endfunction

function SaveSystem_EnsureItemRecord takes integer source, integer heroId, integer itemId returns integer
    return -1
endfunction

function SaveSystem_FindRelationRecord takes integer source, integer heroId, integer otherHeroId, boolean isTeammate returns integer
    return -1
endfunction

function SaveSystem_EnsureRelationRecord takes integer source, integer heroId, integer otherHeroId, boolean isTeammate returns integer
    return -1
endfunction

function SaveSystem_EncodeHeader takes integer source returns string
    return ""
endfunction

function SaveSystem_EncodeHeroRecord takes integer record returns string
    return ""
endfunction

function SaveSystem_EncodeItemRecord takes integer record returns string
    return ""
endfunction

function SaveSystem_EncodeLastBuildRecord takes integer record returns string
    return ""
endfunction

function SaveSystem_EncodeRelationRecord takes integer record returns string
    return ""
endfunction

function SaveSystem_ApplyEncryptedRecord takes string encrypted returns boolean
    return false
endfunction

function SaveSystem_LocalLoadRecord takes string encrypted returns nothing
endfunction

function SaveSystem_LocalLoadFinish takes nothing returns nothing
endfunction

function SaveSystem_LocalLoadAbilityRecord takes nothing returns nothing
endfunction

function SaveSystem_WriteEncryptedRecord takes string encrypted returns nothing
endfunction

function SaveSystem_LegacyParseNext takes string value returns integer
    return 0
endfunction

function SaveSystem_QueueLegacy takes integer pid, string value returns boolean
    return false
endfunction


// Start the save system 1 sec into the game - well before the mode window -
// so loading the career / settings never runs while the pick UI is built
// (Map_Start's later SaveSystem_Init call then does nothing).
private function SaveSystem_EarlyTick takes nothing returns nothing
    call DestroyTimer(GetExpiredTimer())
    call SaveSystem_Init()
endfunction

private function SaveSystem_EarlyInit takes nothing returns nothing
    call TimerStart(CreateTimer(), 1.00, false, function SaveSystem_EarlyTick)
endfunction

endlibrary
