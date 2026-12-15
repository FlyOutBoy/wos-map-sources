library heroicon requires LocalMp3Player, AAINIT, GearSystems, WOSUI, optional AllyHeroAbilityUI
    globals
        // Hashed once at map load (was StringHash(...) on every call).
        private integer SH_CD_S = StringHash("cd s")
        private integer SH_CHAT_CD = StringHash("chat cd")
    endglobals
    globals
        integer firsttimecleardummy = 0
        trigger FrameClickHeroMain
        trigger FrameEnterHeroMain
        trigger FrameLeaveHeroMain
        trigger FrameBoxCheck
        trigger FrameSliderCheck
        framehandle FRAME_StatusHeroMain
        private boolean array StatusHeroesHidden
        private framehandle StatusTeamChrome
        private framehandle StatusTrainBox
        private framehandle StatusGameTimeBox
        private framehandle StatusTeam1Box
        private framehandle StatusTeam2Box
        private framehandle StatusRoundClockBox
        private framehandle StatusPortraitRoot
        private framehandle array StatusHpBar
        private framehandle array StatusMpBar
        private real array StatusLastHpPercent
        private real array StatusLastMpPercent
        framehandle FRAME_StatusHeroMain2
        integer Test_int = 0
        real Test_real = 0
        real MinCam = 2500
        real MaxCam = 6000 // 12.11: up to 6000 (settings file accepts 800..6000)
        framehandle FRAME_Chat0
        framehandle FRAME_Chat1
        framehandle FRAME_Chat2
        framehandle FRAME_Chat3
        framehandle FRAME_Chat4
        framehandle FRAME_Chat5
        framehandle FRAME_Chat6
        framehandle FRAME_Chat7
        framehandle FRAME_Chat8
        framehandle FRAME_Chat9
        framehandle FRAME_Chat10
        framehandle FRAME_Chat11
        framehandle FRAME_Chat12
        framehandle FRAME_ShopButtonCheck
        framehandle FRAME_ShopButtonText
        framehandle FRAME_LINK
        framehandle FRAME_LINK2
        framehandle FRAME_LINK4
        framehandle FRAME_TEST
        framehandle FRAME_TEST2
        framehandle FRAME_TEST3
        framehandle FRAME_TEST4
        framehandle FRAME_TEST5
        framehandle FRAME_TEST6
        framehandle FRAME_StatusHeroMain3
        framehandle FRAME_StatusHeroMain4
        framehandle array FRAME_StatusHero
        framehandle array FRAME_StatusHeroBack
        framehandle array FRAME_StatusHeroBack2
        framehandle array FRAME_StatusHeroTooltip
        framehandle array FRAME_StatusHeroTooltipText
        framehandle FRAME_DefaultClock
        framehandle FRAME_TopCheckbox
        framehandle FRAME_TopCheckboxString
        framehandle FRAME_CamSlider
        // 01.12: code sets of the camera slider echo back as synced SLIDER_VALUE_CHANGED; a late echo
        // (default / clamped min) overwrote the camera loaded from settings. SliderCheck ignores events
        // while this guard runs (started on every code set, all clients).
        timer WOS_CamEchoGuard = CreateTimer()
        framehandle FRAME_CamSliderString
        framehandle FRAME_CamSliderStringBack
        string array FRAME_StatusHeroStringIcon
        boolean array FRAME_StatusHeroStringPlayerShowBoolean
        framehandle array FRAME_StatusHeroStringPlayerName
        framehandle array FRAME_StatusHeroStringPlayerKill
        framehandle FRAME_StatusHeroStringPlayerTakenDamageMag
        framehandle FRAME_StatusHeroStringPlayerTakenDamagePhys
        framehandle FRAME_RoundCount
        framehandle FRAME_RoundTimer
        framehandle FRAME_GameTimer
        framehandle FRAME_Team1Rounds
        framehandle FRAME_Team2Rounds
        integer FRAME_RoundCountSecBasePrepare = 60
        integer FRAME_RoundCountSecBase = 59
        integer FRAME_RoundCountMinBase = 4
        integer FRAME_RoundCountSec = 30
        integer FRAME_RoundCountMin = 0
        integer FRAME_GameTimerSec = 0
        integer FRAME_GameTimerMin = 0
        integer FRAME_GameTimerHour = 0
        integer CurrentRound = 1
        integer Team1Round = 0
        integer Team2Round = 0
        integer MaxRounds = 10
        integer array PlayerAltPressed
        integer array PlayerKill
        integer TrainKill = 0
        integer array PlayerDeath
        integer array PlayerDamagePhys
        integer array PlayerDamageMag
        integer array PlayerDamagePhysAll
        integer array PlayerDamageMagAll
        integer array PlayerHeal
        integer array PlayerHealAll
        real array PlayerDamageTakenPhys
        real array PlayerDamageTakenMag
        real array PlayerDamageTakenPhysAll
        real array PlayerDamageTakenMagAll
        real array CameraSetup
        private integer array StatusLastHeroType
        private integer array StatusLastLeave
        // Checkpoint 24: red cross over a leaver's (greyed) hero icon.
        private framehandle array StatusLeaveCover
        private boolean array StatusLastDead
        private boolean array StatusLastVisible
        private boolean array StatusSlotInitialized
        private integer array StatusHeroHovered
        private integer array StatusHeroPendingReset
        private integer StatusLastTrainKill = -1
        private integer StatusLastTeam1Round = -1
        private integer StatusLastTeam2Round = -1
        private integer StatusLastMaxRounds = -1
        private boolean StatusHeroUICreated = false
        private timer StatusHeroUpdateTimer = null

        // Параметры компактной верхней панели. Центральная точка интерфейса Warcraft III — 0.40.
        private constant real STATUS_BAR_CENTER_X = 0.400
        // Табло опущено под строку Ping/FPS, а опции имеют отдельную высоту.
        // 14.12 UI Modern feedback 3: compact .350 x .032 strip at the top edge.
        private constant real STATUS_BAR_CENTER_Y = 0.584
        // Общая позиция блока Hide UI / Shop Key.
        // X расположен немного левее центра иконки 6-го игрока, Y поднят на 0.045.
        private constant real STATUS_OPTIONS_CENTER_X = 0.650
        private constant real STATUS_OPTIONS_CENTER_Y = 0.590
        // Общая позиция текста Round Ends / Round Start In относительно центра табло.
        private constant real STATUS_ROUND_TIMER_X = 0.000
        private constant real STATUS_ROUND_TIMER_Y = 0.011
        private constant real STATUS_HERO_SIZE = 0.020
        private constant real STATUS_HERO_STEP = 0.022
        private constant real STATUS_LEFT_FIRST = -0.152
        private constant real STATUS_RIGHT_SHIFT = 0.106
    endglobals

    // Rebuilds the final inventory cache without depending on trigger order.
    private function HeroIcon_RefreshItemCache takes unit whichUnit returns nothing
        local integer unitHandleId
        local integer slot = 0
        local item slotItem

        if whichUnit == null then
            return
        endif

        set unitHandleId = GetHandleId(whichUnit)
        call FlushChildHashtable(ItemCache, unitHandleId)
        loop
            exitwhen slot >= 6
            set slotItem = UnitItemInSlot(whichUnit, slot)
            if slotItem != null then
                call SaveBoolean(ItemCache, unitHandleId, GetItemTypeId(slotItem), true)
            endif
            set slotItem = null
            set slot = slot + 1
        endloop
    endfunction

    // Скрывает штатный индикатор дня/ночи, который иначе перекрывает центр табло.
    private function HideStandardClock takes nothing returns nothing
        set FRAME_DefaultClock = BlzGetFrameByName("TimeOfDayIndicator", 0)
        if FRAME_DefaultClock == null then
            set FRAME_DefaultClock = BlzGetFrameByName("TimeOfDayIndicatorFrame", 0)
        endif
        if FRAME_DefaultClock == null then
            set FRAME_DefaultClock = BlzGetFrameByName("DayNightClock", 0)
        endif
        if FRAME_DefaultClock != null then
            call BlzFrameSetVisible(FRAME_DefaultClock, false)
        endif
    endfunction

    // Возвращает только время без длинной подписи, чтобы центральный блок оставался миниатюрным.
    function StatusSetDamageDetailsVisible takes boolean visible returns nothing
        // 13.12 UI Modern: no game clock and no Train kills tab in the top strip
        // (Train kills is in the F2 header); the frames stay for old references.
        call WUI_Show(StatusGameTimeBox,false)
        call WUI_Show(StatusTrainBox,false)
    endfunction

    private function GetCompactGameTimerText takes nothing returns string
        local string minutes = I2S(FRAME_GameTimerMin)
        local string seconds = I2S(FRAME_GameTimerSec)

        if FRAME_GameTimerMin < 10 then
            set minutes = "0" + minutes
        endif
        if FRAME_GameTimerSec < 10 then
            set seconds = "0" + seconds
        endif

        if FRAME_GameTimerHour > 0 then
            return "|cfff4f8fc" + I2S(FRAME_GameTimerHour) + ":" + minutes + ":" + seconds + "|r"
        endif
        return "|cfff4f8fc" + minutes + ":" + seconds + "|r"
    endfunction
       
    private function UpdateStatusHeroSlotOptimized takes integer i returns nothing
        local unit u = Hero[i]
        local integer heroType
        local integer leaveState
        local boolean dead
        local boolean typeChanged
        local boolean shouldShow = u != null and (not CaptainMode or CapPickPhase >= 2)
        local string icon
        local boolean canInspect
        local real hp
        local real mp

        if not shouldShow then
            if StatusLastVisible[i] then
                call BlzFrameSetVisible(FRAME_StatusHero[i], false)
                set StatusLastVisible[i] = false
            endif
            if u == null then
                set StatusSlotInitialized[i] = false
                set StatusLastHeroType[i] = 0
                set StatusLastLeave[i] = -1
                set StatusLastDead[i] = false
            endif
            set u = null
            return
        endif
        // Allocated on every client (before any local-only early return).
        if StatusLeaveCover[i] == null and FRAME_StatusHeroBack[i] != null then
            set StatusLeaveCover[i] = BlzCreateFrameByType("BACKDROP", "WOSStatusLeaveCover", FRAME_StatusHeroBack[i], "", i)
            call BlzFrameSetAllPoints(StatusLeaveCover[i], FRAME_StatusHeroBack[i])
            call WUI_ThemeTexture(StatusLeaveCover[i], "UI\\WOS\\ban-cover.blp", 0, true)
            call BlzFrameSetEnable(StatusLeaveCover[i], false)
            call BlzFrameSetVisible(StatusLeaveCover[i], false)
        endif

        // Checkpoint 26d: a leaver is shown the same way to everyone - opaque
        // DISBTN icon with the ban cross on top, no HP / MP bars.
        if Leave[i] != 0 then
            call WUI_Show(StatusHpBar[i], false)
            call WUI_Show(StatusMpBar[i], false)
            if StatusLastLeave[i] != Leave[i] or not StatusSlotInitialized[i] then
                set heroType = GetUnitTypeId(u)
                set icon = BlzGetAbilityIcon(heroType)
                set FRAME_StatusHeroStringIcon[i] = icon
                call WUI_ThemeTexture(FRAME_StatusHeroBack[i], ConvertBTNtoDISBTN(icon), 0, false)
                call BlzFrameSetVisible(StatusLeaveCover[i], true)
                call WUI_ThemeText(FRAME_StatusHeroStringPlayerName[i], SplitName(FramePlayerFirstNameBase[i]))
                call WUI_ThemeText(FRAME_StatusHeroTooltipText[i], "|cffb7c0ca" + FramePlayerFirstNameBase[i] + "|r")
                call BlzFrameSetEnable(FRAME_StatusHero[i], false)
                set StatusLastLeave[i] = Leave[i]
                set StatusLastHeroType[i] = heroType
                set StatusSlotInitialized[i] = true
            endif
            if not StatusLastVisible[i] then
                call BlzFrameSetVisible(FRAME_StatusHero[i], true)
                set StatusLastVisible[i] = true
            endif
            set u = null
            return
        endif
        // Death is public. Hidden living enemies still keep type changes and vitals private.
        // Local presentation caches never alter unit/game state.
        set dead = IsUnitType(u, UNIT_TYPE_DEAD)
        set canInspect = IsPlayerAlly(GetLocalPlayer(), GetOwningPlayer(u)) or IsUnitVisible(u, GetLocalPlayer())
        // A BACKDROP resized to zero can retain its previous rendered width.
        // Hide only the HP fill on death; the slot and mana remain independent.
        if dead then
            call BlzFrameSetAlpha(StatusHpBar[i], 0)
        elseif canInspect then
            call BlzFrameSetAlpha(StatusHpBar[i], 255)
        endif
        // Public death/revival updates the cached portrait even outside vision.
        // Do not query a hidden living enemy's current hero type or vitals.
        if StatusSlotInitialized[i] and StatusLastDead[i] != dead then
            set icon = FRAME_StatusHeroStringIcon[i]
            if dead then
                call WUI_ThemeTexture(FRAME_StatusHeroBack[i], ConvertBTNtoDISBTN(icon), 0, false)
            else
                call WUI_ThemeTexture(FRAME_StatusHeroBack[i], icon, 0, false)
            endif
            set StatusLastDead[i] = dead
        endif
        if not canInspect then
            // Checkpoint 27e: an unseen enemy keeps a normal icon; only its
            // HP / MP bars are hidden (alpha on the slot also re-showed Back2).
            if dead then
                // Keep cached mana; never read hidden resource values.
                call WUI_SetValue(StatusHpBar[i], 0.00)
                set StatusLastHpPercent[i] = 0.00
                call WUI_Show(StatusHpBar[i], true)
                call WUI_Show(StatusMpBar[i], true)
            else
                call WUI_Show(StatusHpBar[i], false)
                call WUI_Show(StatusMpBar[i], false)
            endif
            set u = null
            return
        endif
        if dead then
            set hp = 0.00
        else
            // Keep a visible sliver for a living 1-HP survivor (Will of D.).
            set hp = RMaxBJ(2.00, 100.00 * GetWidgetLife(u) / RMaxBJ(1.00, I2R(BlzGetUnitMaxHP(u))))
        endif
        set mp = 100.00 * GetUnitState(u, UNIT_STATE_MANA) / RMaxBJ(1.00, I2R(BlzGetUnitMaxMana(u)))
        if hp != StatusLastHpPercent[i] then
            call WUI_SetValue(StatusHpBar[i], hp)
            set StatusLastHpPercent[i] = hp
        endif
        if mp != StatusLastMpPercent[i] then
            call WUI_SetValue(StatusMpBar[i], mp)
            set StatusLastMpPercent[i] = mp
        endif
        call WUI_Show(StatusHpBar[i], true)
        call WUI_Show(StatusMpBar[i], dead or BlzGetUnitMaxMana(u) > 0)

        set heroType = GetUnitTypeId(u)
        set leaveState = Leave[i]
        set dead = IsUnitType(u, UNIT_TYPE_DEAD)
        set typeChanged = not StatusSlotInitialized[i] or StatusLastHeroType[i] != heroType

        if typeChanged then
            set icon = BlzGetAbilityIcon(heroType)
            set FRAME_StatusHeroStringIcon[i] = icon
            call WUI_ThemeTexture(FRAME_StatusHeroBack2[i], icon, 0, false)
        else
            set icon = FRAME_StatusHeroStringIcon[i]
        endif

        if not StatusSlotInitialized[i] or typeChanged or StatusLastDead[i] != dead or StatusLastLeave[i] != leaveState then
            // Leaver: its own hero greyed out with the ban cross on top.
            call BlzFrameSetVisible(StatusLeaveCover[i], leaveState != 0)
            if leaveState != 0 then
                call WUI_ThemeTexture(FRAME_StatusHeroBack[i], ConvertBTNtoDISBTN(icon), 0, false)
            elseif dead then
                call WUI_ThemeTexture(FRAME_StatusHeroBack[i], ConvertBTNtoDISBTN(icon), 0, false)
            else
                call WUI_ThemeTexture(FRAME_StatusHeroBack[i], icon, 0, false)
            endif
        endif

        if not StatusSlotInitialized[i] or StatusLastLeave[i] != leaveState then
            if leaveState == 0 then
                call WUI_ThemeText(FRAME_StatusHeroStringPlayerName[i], SplitName(GetPlayerName(Player(i))))
                call WUI_ThemeText(FRAME_StatusHeroTooltipText[i], "|cffffffff" + GetPlayerName(Player(i)) + "|r")
                call BlzFrameSetEnable(FRAME_StatusHero[i], true)
            else
                call WUI_ThemeText(FRAME_StatusHeroStringPlayerName[i], SplitName(FramePlayerFirstNameBase[i]))
                call WUI_ThemeText(FRAME_StatusHeroTooltipText[i], "|cffb7c0ca" + FramePlayerFirstNameBase[i] + "|r")
                call BlzFrameSetEnable(FRAME_StatusHero[i], false)
            endif
        endif

        if not StatusLastVisible[i] then
            call BlzFrameSetVisible(FRAME_StatusHero[i], true)
            set StatusLastVisible[i] = true
        endif

        set StatusLastHeroType[i] = heroType
        set StatusLastLeave[i] = leaveState
        set StatusLastDead[i] = dead
        set StatusSlotInitialized[i] = true
        set u = null
    endfunction

    // ===== Checkpoint 21: swap request menu, offer popup, disabled states =====
    // Frames are created once on every client; visibility and content change
    // only for the local player. Every decision (rows, accept, decline, test
    // toggle) runs in synced frame-click events using deterministic data.
    globals
        framehandle WOS_SwapMenu = null
        framehandle array WOS_SwapMenuRow
        framehandle array WOS_SwapMenuIcon
        framehandle array WOS_SwapMenuName
        framehandle WOS_SwapMenuClose = null
        framehandle WOS_SwapMenuEmpty = null
        framehandle WOS_SwapOffer = null
        framehandle WOS_SwapOfferGlow = null
        framehandle WOS_SwapOfferShine = null
        framehandle WOS_SwapOfferText = null
        framehandle WOS_SwapOfferMine = null
        framehandle WOS_SwapOfferTheirs = null
        framehandle WOS_SwapAccept = null
        framehandle WOS_SwapDecline = null
        framehandle WOS_SwapGhost = null
        framehandle WOS_RepickGhost = null
        framehandle WOS_SwapTestToggle = null
        integer array WOS_SwapOfferFrom
        private constant string WOS_DISCORD_INVITE = "discord.gg/wos2"
        // TestMode only: false = old instant "replace hero", true = real flow.
        boolean array WOS_SwapTestReal
        trigger WOS_SwapUIClick = null
        timer WOS_SwapUITimer = null
        real WOS_SwapPulse = 0.00
        constant integer WOS_SWAP_ROWS = 4
        constant real WOS_SWAP_Y = 0.587
    endglobals

    // n-th swappable ally of pid (same order on every client), or -1.
    function WOS_SwapAllyAt takes integer pid, integer row returns integer
        local integer k = 0
        local integer found = 0
        loop
            exitwhen k >= 10
            if k != pid and IsPlayerAlly(Player(k), Player(pid)) and IsPlaying(Player(k)) and Hero[k] != null then
                if found == row then
                    return k
                endif
                set found = found + 1
            endif
            set k = k + 1
        endloop
        return -1
    endfunction

    // Whether the SWAP click should open the request menu (real flow).
    function WOS_SwapUsesMenu takes integer pid returns boolean
        return not TestMode or WOS_SwapTestReal[pid]
    endfunction

    function WOS_SwapMenuSetOpen takes player p, boolean open returns nothing
        local integer pid = GetPlayerId(p)
        local integer row = 0
        local integer ally = 0
        local integer count = 0
        local string array names
        local string array icons
        loop
            exitwhen row >= WOS_SWAP_ROWS
            set ally = WOS_SwapAllyAt(pid, row)
            set names[row] = ""
            set icons[row] = ""
            if ally >= 0 then
                set count = count + 1
                set names[row] = GetPlayerName(Player(ally))
                set icons[row] = BlzGetAbilityIcon(GetUnitTypeId(Hero[ally]))
            endif
            set row = row + 1
        endloop
        if GetLocalPlayer() == p then
            set row = 0
            loop
                exitwhen row >= WOS_SWAP_ROWS
                // 09.12b: rows stay while the menu slides back up (the menu hides them).
                call BlzFrameSetVisible(WOS_SwapMenuRow[row], names[row] != "")
                if names[row] != "" then
                    call WUI_ThemeTexture(WOS_SwapMenuIcon[row], icons[row], 0, true)
                    call WUI_ThemeText(WOS_SwapMenuName[row], WUI_TEXT + names[row] + "|r")
                endif
                set row = row + 1
            endloop
            call BlzFrameSetSize(WOS_SwapMenu, 0.150, 0.034 + I2R(IMaxBJ(1, count)) * 0.025)
            call BlzFrameSetVisible(WOS_SwapMenuEmpty, count == 0)
            call WUI_AnimSetVisible(WOS_SwapMenu, open)
        endif
    endfunction

    // Synced (called from the SWAP button click in WoS_Pick_Init).
    function WOS_SwapMenuToggle takes player p returns nothing
        local integer pid = GetPlayerId(p)
        local integer k = 0
        if FRAME_SwapActive[pid] == 0 then
            set FRAME_SwapActive[pid] = 1
            call WOS_SwapMenuSetOpen(p, true)
            // Allies are also highlighted on the team strip (clicking an ally
            // portrait there works too).
            loop
                exitwhen k == 10
                if IsPlayerAlly(Player(k), p) and Player(k) != p and IsPlaying3(Player(k)) then
                    if GetLocalPlayer() == p then
                        call BlzFrameSetVisible(FRAME_SwapSprite[k], true)
                        call BlzFrameSetVisible(FRAME_SwapSprite2[k], false)
                    endif
                endif
                set k = k + 1
            endloop
        else
            set FRAME_SwapActive[pid] = 0
            set SwapRequests[pid] = -1
            call WOS_SwapMenuSetOpen(p, false)
            loop
                exitwhen k == 10
                if GetLocalPlayer() == p then
                    call BlzFrameSetVisible(FRAME_SwapSprite[k], false)
                    call BlzFrameSetVisible(FRAME_SwapSprite2[k], false)
                endif
                set k = k + 1
            endloop
        endif
    endfunction

    // Synced: the request target sees a gold-framed offer with Accept/Decline.
    function WOS_SwapOfferShow takes integer target, integer from returns nothing
        local string text
        local string mine = ""
        local string theirs = ""
        if target < 0 or from < 0 then
            return
        endif
        set WOS_SwapOfferFrom[target] = from
        set text = WUI_GOLD + "SWAP REQUEST|r|n" + WUI_TEXT + GetPlayerName(Player(from)) + " offers to swap heroes.|r"
        if Hero[target] != null then
            set mine = BlzGetAbilityIcon(GetUnitTypeId(Hero[target]))
        endif
        if Hero[from] != null then
            set theirs = BlzGetAbilityIcon(GetUnitTypeId(Hero[from]))
        endif
        if GetLocalPlayer() == Player(target) then
            call WUI_ThemeText(WOS_SwapOfferText, text)
            call WUI_ThemeTexture(WOS_SwapOfferMine, mine, 0, true)
            call WUI_ThemeTexture(WOS_SwapOfferTheirs, theirs, 0, true)
            call WUI_AnimSetVisible(WOS_SwapOffer, true)
        endif
        set text = null
        set mine = null
        set theirs = null
    endfunction

    function WOS_SwapOfferHide takes integer target returns nothing
        if target < 0 then
            return
        endif
        set WOS_SwapOfferFrom[target] = -1
        if GetLocalPlayer() == Player(target) then
            call WUI_AnimSetVisible(WOS_SwapOffer, false)
        endif
    endfunction

       function SwapActions takes player p, player p2 returns nothing
    local integer pid = GetPlayerId(p)
    local integer pid2 = GetPlayerId(p2)
    local unit heroA
    local unit heroB
    local integer typeA
    local integer qbHeroA
    local integer qbHeroB
    local integer k = 0
    local integer typeB   
    local integer i = 0
    local integer savedCount = 0
    local integer array savedItems
    local integer array savedItems2
    local item it
    local integer countA = 0
local integer countB = 0
    local integer slot = 0
    if Round1Started == 0 then 
    if Hero[pid2] == null then
        call DisplayTimedTextToPlayer(p, 0, 0, 5, "|cfff4f8fcThis player has not picked a hero yet!|r")
        return
    endif
    if SwapRequests[pid2] == pid then
        set heroA = Hero[pid]
        set heroB = Hero[pid2]
        set qbHeroA = QB_Hero[pid]
        set qbHeroB = QB_Hero[pid2]
        set Hero[pid] = heroB
        set Hero[pid2] = heroA
        call SetFlyInit(Hero[pid])
        call SetFlyInit(Hero[pid2])
        loop
    exitwhen slot >= 6
    set it = UnitItemInSlot(heroA, slot)
    if it != null then
        set savedItems[countA] = GetItemTypeId(it)
        set countA = countA + 1
        call RemoveItem( it)
    endif
    set slot = slot + 1
endloop
set slot = 0
loop
    exitwhen slot >= 6
    set it = UnitItemInSlot(heroB, slot)
    if it != null then
        set savedItems2[countB] = GetItemTypeId(it)
        set countB = countB + 1
        call RemoveItem(it)
    endif
    set slot = slot + 1
endloop
// Р вЂ™Р С•РЎРѓРЎРѓРЎвЂљР В°Р Р…Р С•Р Р†Р В»Р ВµР Р…Р С‘Р Вµ Р С•РЎвЂљР Т‘Р ВµР В»РЎРЉР Р…РЎвЂ№Р СР С‘ РЎвЂ Р С‘Р С”Р В»Р В°Р СР С‘, Р С”Р В°Р В¶Р Т‘РЎвЂ№Р в„– Р С—Р С• РЎРѓР Р†Р С•Р ВµР СРЎС“ РЎРѓРЎвЂЎРЎвЂРЎвЂљРЎвЂЎР С‘Р С”РЎС“
set i = 0
loop
    exitwhen i >= countA
    call UnitAddItemById(heroB, savedItems[i])
    set savedItems[i] = 0
    set i = i + 1
endloop
set i = 0
loop
    exitwhen i >= countB
    call UnitAddItemById(heroA, savedItems2[i])
    set savedItems2[i] = 0
    set i = i + 1
endloop
        call HeroIcon_RefreshItemCache(heroA)
        call HeroIcon_RefreshItemCache(heroB)
        // 08.12 защита: флаги SetPlayerAbilityAvailable (скрытые подмены T2/Q2...) — у игрока,
        // не у юнита. Переносим их вместе с героями, иначе у нового владельца подмена видна.
        static if LIBRARY_AllyHeroAbilityUI then
            call AHUI_SwapHeroAbilityFlags(heroA, p, heroB, p2)
        endif
        call SetUnitOwner(heroA, p2, true)
        call SetUnitOwner(heroB, p, true)
        // После swap статистика должна ссылаться на новых героев владельцев.
        // Обмен разрешён до первого раунда, поэтому временный список предметов
        // безопасно начинается заново для обоих игроков.
        call SaveSystem_SetCurrentHero(p, Hero[pid])
        call SaveSystem_SetCurrentHero(p2, Hero[pid2])
        set typeA = GetUnitTypeId(heroA)
        set typeB = GetUnitTypeId(heroB)
        if qbHeroA == 0 then
            set qbHeroA = typeA
        endif
        if qbHeroB == 0 then
            set qbHeroB = typeB
        endif
        set WUI_ShopHeroRequest[pid] = qbHeroB
        set WUI_ShopHeroRequest[pid2] = qbHeroA
        call WUI_ThemeTexture(FRAME_PlayerPickBack[pid], BlzGetAbilityIcon(typeB), 0, false)
        call WUI_ThemeTexture(FRAME_PlayerPickBack[pid2], BlzGetAbilityIcon(typeA), 0, false)
        if GetLocalPlayer() == p then
            call ClearSelection()
            call SelectUnit(heroB, true)
            call PanCameraToTimed(GetUnitX(heroB), GetUnitY(heroB), 0.25)
        endif
        // Р С›Р В±Р Р…Р С•Р Р†Р В»РЎРЏР ВµР С Р Р†РЎвЂ№Р Т‘Р ВµР В»Р ВµР Р…Р С‘Р Вµ Р С‘ Р С”Р В°Р СР ВµРЎР‚РЎС“ Р Т‘Р В»РЎРЏ Р ВР С–РЎР‚Р С•Р С”Р В° Р вЂ Р В»Р С•Р С”Р В°Р В»РЎРЉР Р…Р С•
        if GetLocalPlayer() == p2 then
            call ClearSelection()
            call SelectUnit(heroA, true)
            call PanCameraToTimed(GetUnitX(heroA), GetUnitY(heroA), 0.25)
        endif
        set k = 0
        loop
        exitwhen k == 10 
        call DisplayTimedTextToPlayer(Player(k),0,0,5, GetPlayerName(p) + "|r |c00FF1111and|r " +  GetPlayerName(p2) + "|r |c00FF1111swapped heroes with each other!|r")
        set k = k + 1
        endloop
         set k = 0
         set FRAME_SwapActive[pid] = 0
         set FRAME_SwapActive[pid2] = 0
        loop
        exitwhen k == 10
        if GetLocalPlayer() == p or GetLocalPlayer() == p2 then 
        call BlzFrameSetVisible(FRAME_SwapSprite[k],false)
        call BlzFrameSetVisible(FRAME_SwapSprite2[k],false)
        if not CaptainDraftPreRoundUnlimitedSwap and not TestMode then
            call BlzFrameSetEnable(FRAME_Swap[k], false)
            call BlzFrameSetVisible(FRAME_Swap[k], false)
        endif
        endif
        set k = k + 1
        endloop
        // Captain Draft players may immediately start another swap request.
        // Only each local player's own button is restored.
        if CaptainDraftPreRoundUnlimitedSwap or TestMode then
            if GetLocalPlayer() == p then
                call BlzFrameSetEnable(FRAME_Swap[pid], true)
                call BlzFrameSetVisible(FRAME_Swap[pid], true)
            elseif GetLocalPlayer() == p2 then
                call BlzFrameSetEnable(FRAME_Swap[pid2], true)
                call BlzFrameSetVisible(FRAME_Swap[pid2], true)
            endif
        endif
        // Р РЋР В±РЎР‚Р В°РЎРѓРЎвЂ№Р Р†Р В°Р ВµР С Р В·Р В°Р С—РЎР‚Р С•РЎРѓРЎвЂ№ Р С•Р В±Р СР ВµР Р…Р В°
        set SwapRequests[pid] = -1
        set SwapRequests[pid2] = -1
        call WOS_SwapOfferHide(pid)
        call WOS_SwapOfferHide(pid2)
        call RecommenedItems(p)
        call RecommenedItems(p2)
    else
        // Р вЂўРЎРѓР В»Р С‘ Р Р†РЎРѓРЎвЂљРЎР‚Р ВµРЎвЂЎР Р…Р С•Р С–Р С• Р В·Р В°Р С—РЎР‚Р С•РЎРѓР В° Р Р…Р ВµРЎвЂљ РІР‚вЂќ РЎР‚Р ВµР С–Р С‘РЎРѓРЎвЂљРЎР‚Р С‘РЎР‚РЎС“Р ВµР С Р Р…Р В°РЎв‚¬ Р В·Р В°Р С—РЎР‚Р С•РЎРѓ
        set SwapRequests[pid] = pid2
        set k = 0
        loop
        exitwhen k == 10
        if GetLocalPlayer() == p then 
        call BlzFrameSetVisible(FRAME_SwapSprite[k],false)
        call BlzFrameSetVisible(FRAME_SwapSprite2[k],false)
        endif
        set k = k + 1
        endloop
        if GetLocalPlayer() == p then 
        call BlzFrameSetVisible(FRAME_SwapSprite2[pid2],true)
        endif
        if LoadInteger(hs,GetHandleId(p),SH_CD_S) == 0 then 
        call SaveInteger(hs,GetHandleId(p),SH_CD_S,1)
        call MyFlush(GetHandleId(p),SH_CD_S,0,10)
        if GetLocalPlayer() == p2 then 
        call StartSound(gg_snd_Swap)
        endif
        call DisplayTimedTextToPlayer(p2, 0, 0, 10, GetPlayerName(p) + "|r |c00FF1111wants to swap heroes with you - accept or decline in the window.|r")
        endif
        // The requested player gets the Accept / Decline window.
        call WOS_SwapOfferShow(pid2, pid)
        call DisplayTimedTextToPlayer(p, 0, 0, 1, "|c00FF1111Request sent. Waiting for |r"+GetPlayerName(p2) +"|c00FF1111 consent.|r")
    endif
    endif
    set it = null
    set heroA = null
    set heroB = null
endfunction
    // Synced clicks of the swap menu rows, close, offer buttons and test toggle.
    function WOS_SwapUIOnClick takes nothing returns nothing
        local framehandle clicked = BlzGetTriggerFrame()
        local player p = GetTriggerPlayer()
        local integer pid = GetPlayerId(p)
        local integer row = 0
        local integer ally = -1
        local integer from = -1
        loop
            exitwhen row >= WOS_SWAP_ROWS
            if clicked == WOS_SwapMenuRow[row] then
                set ally = WOS_SwapAllyAt(pid, row)
            endif
            set row = row + 1
        endloop
        if ally >= 0 then
            if Round1Started == 0 then
                call SwapActions(p, Player(ally))
            endif
            if FRAME_SwapActive[pid] != 0 then
                set FRAME_SwapActive[pid] = 0
            endif
            call WOS_SwapMenuSetOpen(p, false)
        elseif clicked == WOS_SwapMenuClose then
            call WOS_SwapMenuToggle(p)
        elseif clicked == WOS_SwapAccept then
            set from = WOS_SwapOfferFrom[pid]
            if from >= 0 and Round1Started == 0 and SwapRequests[from] == pid then
                call SwapActions(p, Player(from))
            endif
            call WOS_SwapOfferHide(pid)
        elseif clicked == WOS_SwapDecline then
            set from = WOS_SwapOfferFrom[pid]
            if from >= 0 then
                if SwapRequests[from] == pid then
                    set SwapRequests[from] = -1
                endif
                call DisplayTimedTextToPlayer(Player(from), 0, 0, 5, GetPlayerName(p) + "|r |c00FF1111declined the hero swap.|r")
                if GetLocalPlayer() == Player(from) then
                    call BlzFrameSetVisible(FRAME_SwapSprite2[pid], false)
                endif
            endif
            call WOS_SwapOfferHide(pid)
        elseif clicked == WOS_SwapTestToggle then
            set WOS_SwapTestReal[pid] = not WOS_SwapTestReal[pid]
            if GetLocalPlayer() == p then
                if WOS_SwapTestReal[pid] then
                    call WUI_SetButtonCaption(WOS_SwapTestToggle, "Request")
                else
                    call WUI_SetButtonCaption(WOS_SwapTestToggle, "Replace")
                endif
            endif
        endif
        set clicked = null
        set p = null
        call WUI_ResetClickedButtonFocus()
    endfunction

    // Local presentation tick: gold pulse of the offer window and the
    // disabled (ghost) SWAP / REPICK plates while the real buttons are off.
    function WOS_SwapUITick takes nothing returns nothing
        local integer pid = GetPlayerId(GetLocalPlayer())
        local boolean inGame = false
        local real wave = 0.00
        set WOS_SwapPulse = WOS_SwapPulse + 0.10
        if WOS_SwapPulse > 6.2832 then
            set WOS_SwapPulse = WOS_SwapPulse - 6.2832
        endif
        if pid < 10 then
            set inGame = Hero[pid] != null and BlzFrameIsVisible(FRAME_StatusHeroMain) and not BlzFrameIsVisible(FRAME_MAIN)
            call WUI_Show(WOS_SwapGhost, END1 == 0 and Round1Started == 0 and not BlzFrameIsVisible(FRAME_Swap[pid]))
            call WUI_Show(WOS_RepickGhost, false)
            call WUI_SetRepickSpace(FRAME_Repick[pid] != null and BlzFrameIsVisible(FRAME_Repick[pid]))
            call WUI_Show(WOS_SwapTestToggle, TestMode and inGame and BlzFrameIsVisible(FRAME_Swap[pid]))
            if Round1Started != 0 then
                if WUI_AnimShown(WOS_SwapOffer) then
                    call WUI_AnimSetVisible(WOS_SwapOffer, false)
                endif
                if WUI_AnimShown(WOS_SwapMenu) then
                    call WUI_AnimSetVisible(WOS_SwapMenu, false)
                endif
            endif
        endif
        // 08.12b: the gold halo/shine animation was replaced by the pick shine sprites (no per-tick resize).
    endfunction

    function WOS_SwapGhostPlate takes string name, string glyph, integer slot returns framehandle
        // Keep the unavailable swap slot painted while the real button loads.
        local framehandle plate = BlzCreateFrameByType("BUTTON", name, WUI_GetTopActionOwner(), "", 0)
        local framehandle part
        call WUI_RegisterPassiveFocus(plate)
        call WUI_DockLeftAction(plate, slot)
        call BlzFrameSetLevel(plate, 40)
        set part = BlzCreateFrameByType("BACKDROP", name + "Fill", plate, "", 0)
        call BlzFrameSetAllPoints(part, plate)
        call WUI_ThemeTexture(part, "UI\\WOS\\fill-disabled.blp", 0, true)
        call BlzFrameSetEnable(part, false)
        set part = BlzCreateFrameByType("BACKDROP", name + "Glyph", plate, "", 0)
        call BlzFrameSetPoint(part, FRAMEPOINT_TOPLEFT, plate, FRAMEPOINT_TOPLEFT, 0.003, -0.003)
        call BlzFrameSetPoint(part, FRAMEPOINT_BOTTOMRIGHT, plate, FRAMEPOINT_BOTTOMRIGHT, -0.003, 0.003)
        call WUI_ThemeTexture(part, glyph, 0, true)
        call BlzFrameSetEnable(part, false)
        set part = WUI_Border(name + "Edge", plate)
        call BlzFrameSetEnable(plate, false)
        call BlzFrameSetVisible(plate, slot == 3)
        set part = null
        return plate
    endfunction

    function WOS_CreateSwapUI takes nothing returns nothing
        local framehandle root = WUI_GetTopActionOwner()
        local framehandle part
        local integer row = 0
        set WOS_SwapUIClick = CreateTrigger()
        call TriggerAddAction(WOS_SwapUIClick, function WOS_SwapUIOnClick)
        loop
            exitwhen row >= 10
            set WOS_SwapOfferFrom[row] = -1
            set WOS_SwapTestReal[row] = false
            set row = row + 1
        endloop
        // Request menu: opens right under the SWAP button.
        set WOS_SwapMenu = BlzCreateFrameByType("BACKDROP", "WOSSwapMenu", root, "", 0)
        call WUI_ThemeTexture(WOS_SwapMenu, "UI\\WOS\\panel-soft.blp", 0, true)
        call BlzFrameClearAllPoints(WOS_SwapMenu)
        call BlzFrameSetAbsPoint(WOS_SwapMenu, FRAMEPOINT_TOPLEFT, WUI_LeftActionX(3) - 0.010, WOS_SWAP_Y - 0.016)
        call BlzFrameSetSize(WOS_SwapMenu, 0.150, 0.059)
        call BlzFrameSetLevel(WOS_SwapMenu, 70)
        set part = WUI_GoldFrame("WOSSwapMenuEdge", WOS_SwapMenu, 0.0032, 0.0070)
        set part = BlzCreateFrameByType("TEXT", "WOSSwapMenuTitle", WOS_SwapMenu, "", 0)
        call BlzFrameSetPoint(part, FRAMEPOINT_TOPLEFT, WOS_SwapMenu, FRAMEPOINT_TOPLEFT, 0.008, -0.006)
        call BlzFrameSetSize(part, 0.110, 0.012)
        call BlzFrameSetTextAlignment(part, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_LEFT)
        call BlzFrameSetScale(part, 0.80)
        call WUI_ThemeText(part, WUI_GOLD + "SWAP HERO WITH|r")
        call BlzFrameSetEnable(part, false)
        set WOS_SwapMenuClose = BlzCreateFrameByType("BUTTON", "WOSSwapMenuClose", WOS_SwapMenu, "WOSIconButtonTemplate", 0)
        call BlzFrameSetPoint(WOS_SwapMenuClose, FRAMEPOINT_TOPRIGHT, WOS_SwapMenu, FRAMEPOINT_TOPRIGHT, -0.005, -0.005)
        call BlzFrameSetSize(WOS_SwapMenuClose, 0.013, 0.013)
        set part = BlzCreateFrameByType("BACKDROP", "WOSSwapMenuCloseGlyph", WOS_SwapMenuClose, "", 0)
        call BlzFrameSetAllPoints(part, WOS_SwapMenuClose)
        call WUI_ThemeTexture(part, "UI\\WOS\\glyph-close.blp", 0, true)
        call BlzFrameSetEnable(part, false)
        call BlzTriggerRegisterFrameEvent(WOS_SwapUIClick, WOS_SwapMenuClose, FRAMEEVENT_CONTROL_CLICK)
        set WOS_SwapMenuEmpty = BlzCreateFrameByType("TEXT", "WOSSwapMenuEmpty", WOS_SwapMenu, "", 0)
        call BlzFrameSetPoint(WOS_SwapMenuEmpty, FRAMEPOINT_TOPLEFT, WOS_SwapMenu, FRAMEPOINT_TOPLEFT, 0.008, -0.022)
        call BlzFrameSetSize(WOS_SwapMenuEmpty, 0.134, 0.020)
        call BlzFrameSetScale(WOS_SwapMenuEmpty, 0.78)
        call WUI_ThemeText(WOS_SwapMenuEmpty, "|cff9aa0a8No ally has picked a hero yet.|r")
        call BlzFrameSetEnable(WOS_SwapMenuEmpty, false)
        set row = 0
        loop
            exitwhen row >= WOS_SWAP_ROWS
            set WOS_SwapMenuRow[row] = WUI_TextButton("WOSSwapMenuRow", WOS_SwapMenu, "", 0.136, 0.022)
            call BlzFrameClearAllPoints(WOS_SwapMenuRow[row])
            call BlzFrameSetPoint(WOS_SwapMenuRow[row], FRAMEPOINT_TOPLEFT, WOS_SwapMenu, FRAMEPOINT_TOPLEFT, 0.007, -0.022 - I2R(row) * 0.025)
            set WOS_SwapMenuIcon[row] = BlzCreateFrameByType("BACKDROP", "WOSSwapMenuIcon", WOS_SwapMenuRow[row], "", row)
            call BlzFrameSetPoint(WOS_SwapMenuIcon[row], FRAMEPOINT_LEFT, WOS_SwapMenuRow[row], FRAMEPOINT_LEFT, 0.003, 0.000)
            call BlzFrameSetSize(WOS_SwapMenuIcon[row], 0.017, 0.017)
            call BlzFrameSetEnable(WOS_SwapMenuIcon[row], false)
            set WOS_SwapMenuName[row] = BlzCreateFrameByType("TEXT", "WOSSwapMenuName", WOS_SwapMenuRow[row], "", row)
            call BlzFrameSetPoint(WOS_SwapMenuName[row], FRAMEPOINT_LEFT, WOS_SwapMenuRow[row], FRAMEPOINT_LEFT, 0.024, 0.000)
            call BlzFrameSetSize(WOS_SwapMenuName[row], 0.108, 0.016)
            call BlzFrameSetTextAlignment(WOS_SwapMenuName[row], TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_LEFT)
            call BlzFrameSetScale(WOS_SwapMenuName[row], 0.80)
            call BlzFrameSetEnable(WOS_SwapMenuName[row], false)
            call BlzTriggerRegisterFrameEvent(WOS_SwapUIClick, WOS_SwapMenuRow[row], FRAMEEVENT_CONTROL_CLICK)
            call BlzFrameSetVisible(WOS_SwapMenuRow[row], false)
            set row = row + 1
        endloop
        call BlzFrameSetVisible(WOS_SwapMenu, false)
        // 09.12b: the list drops out of the swap button (shop ease) and fades back up.
        call WUI_AnimRegister(WOS_SwapMenu, 300)
        call WUI_AnimSetDrop(WOS_SwapMenu, null, 2, WUI_LeftActionX(3) - 0.010, WOS_SWAP_Y - 0.016, 0.0, 0.050, false)
        // Offer popup for the requested player, under the team strip.
        set WOS_SwapOffer = BlzCreateFrameByType("BACKDROP", "WOSSwapOffer", root, "", 0)
        call WUI_AnimRegister(WOS_SwapOffer, 120)
        call WUI_AnimSetDrop(WOS_SwapOffer, null, 0, 0.400, 0.470, 0.0, 0.30, true)
        call WUI_Place(WOS_SwapOffer, 0.400, 0.470, 0.236, 0.090)
        call WUI_ThemeTexture(WOS_SwapOffer, "UI\\WOS\\panel-soft.blp", 0, true)
        call BlzFrameSetLevel(WOS_SwapOffer, 80)
        set part = WUI_OrnateBorder("WOSSwapOfferMetal", WOS_SwapOffer, 0.016)
        set WOS_SwapOfferText = BlzCreateFrameByType("TEXT", "WOSSwapOfferText", WOS_SwapOffer, "", 0)
        call BlzFrameSetPoint(WOS_SwapOfferText, FRAMEPOINT_TOP, WOS_SwapOffer, FRAMEPOINT_TOP, 0.000, -0.009)
        call BlzFrameSetSize(WOS_SwapOfferText, 0.210, 0.026)
        call BlzFrameSetTextAlignment(WOS_SwapOfferText, TEXT_JUSTIFY_TOP, TEXT_JUSTIFY_CENTER)
        call BlzFrameSetScale(WOS_SwapOfferText, 0.86)
        call BlzFrameSetEnable(WOS_SwapOfferText, false)
        set WOS_SwapOfferMine = BlzCreateFrameByType("BACKDROP", "WOSSwapOfferMine", WOS_SwapOffer, "", 0)
        call BlzFrameSetPoint(WOS_SwapOfferMine, FRAMEPOINT_CENTER, WOS_SwapOffer, FRAMEPOINT_CENTER, -0.030, -0.004)
        call BlzFrameSetSize(WOS_SwapOfferMine, 0.024, 0.024)
        set part = WUI_GoldFrame("WOSSwapOfferMineEdge", WOS_SwapOfferMine, 0.0028, 0.0000)
        set part = BlzCreateFrameByType("BACKDROP", "WOSSwapOfferArrow", WOS_SwapOffer, "", 0)
        call BlzFrameSetPoint(part, FRAMEPOINT_CENTER, WOS_SwapOffer, FRAMEPOINT_CENTER, 0.000, -0.004)
        call BlzFrameSetSize(part, 0.020, 0.020)
        call WUI_ThemeTexture(part, "UI\\WOS\\glyph-swap.blp", 0, true)
        call BlzFrameSetEnable(part, false)
        set WOS_SwapOfferTheirs = BlzCreateFrameByType("BACKDROP", "WOSSwapOfferTheirs", WOS_SwapOffer, "", 0)
        call BlzFrameSetPoint(WOS_SwapOfferTheirs, FRAMEPOINT_CENTER, WOS_SwapOffer, FRAMEPOINT_CENTER, 0.030, -0.004)
        call BlzFrameSetSize(WOS_SwapOfferTheirs, 0.024, 0.024)
        set part = WUI_GoldFrame("WOSSwapOfferTheirsEdge", WOS_SwapOfferTheirs, 0.0028, 0.0000)
        // 08.12b: pick shine (same model/transform as the Player Pick captain slot / protect glow,
        // scaled to the .024 icons) instead of the gold halo; children of the popup, so they hide with it.
        set WOS_SwapOfferGlow = BlzCreateFrameByType("SPRITE", "WOSSwapOfferGlow", WOS_SwapOffer, "WarCraftIIILogo", 0)
        call BlzFrameSetPoint(WOS_SwapOfferGlow, FRAMEPOINT_LEFT, WOS_SwapOfferMine, FRAMEPOINT_LEFT, 0.0000, 0.48)
        call BlzFrameSetSize(WOS_SwapOfferGlow, 1.00, 1.00)
        call BlzFrameSetScale(WOS_SwapOfferGlow, 0.72 * 0.024 / 0.026)
        call BlzFrameSetModel(WOS_SwapOfferGlow, "Pick\\wos_IconShine1.mdx", 0)
        call BlzFrameSetEnable(WOS_SwapOfferGlow, false)
        set WOS_SwapOfferShine = BlzCreateFrameByType("SPRITE", "WOSSwapOfferShine", WOS_SwapOffer, "WarCraftIIILogo", 1)
        call BlzFrameSetPoint(WOS_SwapOfferShine, FRAMEPOINT_LEFT, WOS_SwapOfferTheirs, FRAMEPOINT_LEFT, 0.0000, 0.48)
        call BlzFrameSetSize(WOS_SwapOfferShine, 1.00, 1.00)
        call BlzFrameSetScale(WOS_SwapOfferShine, 0.72 * 0.024 / 0.026)
        call BlzFrameSetModel(WOS_SwapOfferShine, "Pick\\wos_IconShine1.mdx", 0)
        call BlzFrameSetEnable(WOS_SwapOfferShine, false)
        set WOS_SwapAccept = WUI_TextButton("WOSSwapAccept", WOS_SwapOffer, "Accept", 0.090, 0.020)
        call BlzFrameClearAllPoints(WOS_SwapAccept)
        call BlzFrameSetPoint(WOS_SwapAccept, FRAMEPOINT_BOTTOMRIGHT, WOS_SwapOffer, FRAMEPOINT_BOTTOM, -0.004, 0.008)
        call WUI_SetButtonSelected(WOS_SwapAccept, true)
        set WOS_SwapDecline = WUI_TextButton("WOSSwapDecline", WOS_SwapOffer, "Decline", 0.090, 0.020)
        call BlzFrameClearAllPoints(WOS_SwapDecline)
        call BlzFrameSetPoint(WOS_SwapDecline, FRAMEPOINT_BOTTOMLEFT, WOS_SwapOffer, FRAMEPOINT_BOTTOM, 0.004, 0.008)
        call BlzTriggerRegisterFrameEvent(WOS_SwapUIClick, WOS_SwapAccept, FRAMEEVENT_CONTROL_CLICK)
        call BlzTriggerRegisterFrameEvent(WOS_SwapUIClick, WOS_SwapDecline, FRAMEEVENT_CONTROL_CLICK)
        call BlzFrameSetVisible(WOS_SwapOffer, false)
        // Disabled plates shown in place of SWAP / REPICK when they are off.
        set WOS_SwapGhost = WOS_SwapGhostPlate("WOSSwapGhost", "UI\\WOS\\glyph-swap-off.blp", 3)
        set WOS_RepickGhost = WOS_SwapGhostPlate("WOSRepickGhost", "UI\\WOS\\glyph-repick-off.blp", 4)
        call WUI_TooltipBelow(WOS_SwapGhost, "|cff9aa0a8SWAP|r|nAvailable before the first round with an ally who has a hero.")
        call WUI_TooltipBelow(WOS_RepickGhost, "|cff9aa0a8REPICK|r|nAvailable before the first round.")
        // TestMode switch next to SWAP: instant replace (old) or the real flow.
        set WOS_SwapTestToggle = WUI_TextButton("WOSSwapTestToggle", root, "Replace", 0.044, 0.010)
        call WUI_DockLeftAction(WOS_SwapTestToggle, 6)
        call WUI_SetButtonTextScale(WOS_SwapTestToggle, 0.56)
        call BlzTriggerRegisterFrameEvent(WOS_SwapUIClick, WOS_SwapTestToggle, FRAMEEVENT_CONTROL_CLICK)
        call WUI_TooltipBelow(WOS_SwapTestToggle, "|cfff4f8fcTEST MODE|r|nreplace: SWAP returns you to the hero pick (old test behaviour).|nrequest: SWAP opens the real ally request flow.")
        call BlzFrameSetVisible(WOS_SwapTestToggle, false)
        set WOS_SwapUITimer = CreateTimer()
        call TimerStart(WOS_SwapUITimer, 0.10, true, function WOS_SwapUITick)
        set root = null
        set part = null
    endfunction

    function OnClickStatusHero takes nothing returns nothing
        local framehandle clicked = BlzGetTriggerFrame()
        local integer i = 0
        local integer i2 = 0
        local string s
        local string s_name
        local integer id = 0
        local integer k2 = 0
        local integer end = 0
        local player p = GetTriggerPlayer()
        local integer pid = GetPlayerId(p)
        local item temp_item = null
        local integer number_hero
        local real x = 0.025
        local real y = -0.05
        local integer k = 0
        loop
            exitwhen i == 10
            if clicked == FRAME_StatusHero[i] then 
             if Round1Started == 0 and FRAME_SwapActive[pid] == 1 and IsPlayerAlly(Player(i),p) and Player(i) != p then 
             call SwapActions(p,Player(i))
             else
            if IsUnitVisible(Hero[i], p) then
                if GetLocalPlayer() == p then
                    call ClearSelection()
                    call SelectUnit(Hero[i], true)
                    call PanCameraToTimed(GetUnitX(Hero[i]), GetUnitY(Hero[i]), 0.25)
                endif
            endif            
            endif
            endif
            set i = i + 1
        endloop
        set s = null
        set s_name = null
        set p = null
        set temp_item = null
        call WUI_ResetClickedButtonFocus()
    endfunction
    function FormatK takes integer value returns string
        local integer thousands
        local integer remainder
        if value < 1000 then
            return I2S(value)
        endif
        set thousands = value / 1000
        set remainder = value - thousands * 1000
    // Р Т‘Р С• 100k РІР‚вЂќ Р С—Р С•Р С”Р В°Р В·РЎвЂ№Р Р†Р В°Р ВµР С Р С•Р Т‘Р Р…РЎС“ РЎвЂ Р С‘РЎвЂћРЎР‚РЎС“ Р С—Р С•РЎРѓР В»Р Вµ РЎвЂљР С•РЎвЂЎР С”Р С‘
        if value < 100000 then
            return I2S(thousands) + "." + I2S(remainder / 100) + "k"
        endif
    // 100k Р С‘ Р Р†РЎвЂ№РЎв‚¬Р Вµ РІР‚вЂќ Р В±Р ВµР В· Р Т‘РЎР‚Р С•Р В±Р ВµР в„–
        return I2S(thousands) + "k"
    endfunction

    // Компактная ширина плашки: небольшой отступ по краям текста ника.
    private function GetStatusHeroTooltipWidth takes string playerName returns real
        local real width = 0.008 + I2R(StringLength(playerName)) * 0.003

        if width < 0.030 then
            set width = 0.030
        elseif width > 0.115 then
            set width = 0.115
        endif
        return width
    endfunction

    function StatusHeroEnterItem takes nothing returns nothing
        local framehandle clicked = BlzGetTriggerFrame()
        local integer i = 0
        local integer hovered = -1
        local integer previous
        local player p = GetTriggerPlayer()
        local integer pid = GetPlayerId(p)

        loop
            exitwhen i == 10
            if clicked == FRAME_StatusHero[i] and Hero[i] != null then
                set hovered = i
            endif
            set i = i + 1
        endloop

        if hovered < 0 then
            set clicked = null
            set p = null
            return
        endif

        // Для одной и той же иконки событие обрабатывается только один раз.
        // Подсказка меняется лишь после перехода на другого героя.
        if StatusHeroHovered[pid] == hovered then
            set clicked = null
            set p = null
            return
        endif

        set previous = StatusHeroHovered[pid]
        set StatusHeroHovered[pid] = hovered
        set StatusHeroPendingReset[pid] = -1

        if GetLocalPlayer() == p then
            if previous >= 0 and previous < 10 then
                call BlzFrameSetVisible(FRAME_StatusHeroTooltip[previous], false)
            endif
            call BlzFrameSetVisible(FRAME_StatusHeroTooltip[hovered], true)
        endif

        set clicked = null
        set p = null
    endfunction

    function StatusHeroLeaveItem takes nothing returns nothing
        local framehandle clicked = BlzGetTriggerFrame()
        local player p = GetTriggerPlayer()
        local integer pid = GetPlayerId(p)
        local integer i = 0
        local integer leftIcon = -1

        loop
            exitwhen i == 10
            if clicked == FRAME_StatusHero[i] then
                set leftIcon = i
            endif
            set i = i + 1
        endloop

        if leftIcon >= 0 and StatusHeroHovered[pid] == leftIcon then
            if GetLocalPlayer() == p then
                call BlzFrameSetVisible(FRAME_StatusHeroTooltip[leftIcon], false)
            endif
            // Не даём ложному повторному ENTER сразу снова показать подсказку.
            set StatusHeroPendingReset[pid] = leftIcon
        endif

        set clicked = null
        set p = null
    endfunction
   
    private function UpdateLocalStatusDetails takes integer pid returns nothing
        local integer i = 0
        local real takenMag
        local real takenPhys

        if pid < 0 or pid >= 10 or Hero[pid] == null then
            return
        endif

        if FRAME_StatusHeroStringPlayerShowBoolean[pid] then
            // Нижняя строка всегда показывает статистику локального игрока.
            // После конца матча используем те же накопительные массивы, что и скорборд.
            if END1 == 1 then
                call WUI_ThemeText(FRAME_StatusHeroStringPlayerTakenDamageMag, "|cfff4f8fcDmg taken:|r |c004675FF" + FormatK(R2I(PlayerDamageTakenMagAll[pid])) + " Mag|r/|cffff0000" + FormatK(R2I(PlayerDamageTakenPhysAll[pid])) + " Phys|r")
            else
                call WUI_ThemeText(FRAME_StatusHeroStringPlayerTakenDamageMag, "|cfff4f8fcDmg taken:|r |c004675FF" + FormatK(R2I(PlayerDamageTakenMag[pid])) + " Mag|r/|cffff0000" + FormatK(R2I(PlayerDamageTakenPhys[pid])) + " Phys|r")
            endif

        else
            set takenMag = GetPlayerTakenMag(Player(pid))
            set takenPhys = GetPlayerTakenPhys(Player(pid))
            call WUI_ThemeText(FRAME_StatusHeroStringPlayerTakenDamageMag, "|cfff4f8fcDmg taken:|r |c004675FF" + R2SW(takenMag, 0, 1) + "%Mag|r/|cffff0000" + R2SW(takenPhys, 0, 1) + "%Phys|r")
        endif
    endfunction

    function PlayerStatusHeroPeriodic takes nothing returns nothing
        local integer i = 0
        local integer remaining
        local integer remainingStart
        local integer viewerPid = GetPlayerId(GetLocalPlayer())

        // Некоторые варианты стандартного интерфейса повторно показывают часы после обновления UI.
        if FRAME_DefaultClock != null then
            if BlzFrameIsVisible(FRAME_DefaultClock) then
                call BlzFrameSetVisible(FRAME_DefaultClock, false)
            endif
        endif

        loop
            exitwhen i == 10
            call UpdateStatusHeroSlotOptimized(i)
            if StatusHeroPendingReset[i] >= 0 then
                set StatusHeroHovered[i] = -1
                set StatusHeroPendingReset[i] = -1
            endif
            set i = i + 1
        endloop

        // Общие фреймы деталей нельзя обновлять по очереди для всех pid:
        // последний открывший панель игрок перезаписывал личный полученный урон.
        if not IsObserverSlot(viewerPid) then
            call UpdateLocalStatusDetails(viewerPid)
        endif

        call StatusSetDamageDetailsVisible(WUI_DamageDetailsShown())

        if StatusLastTrainKill != TrainKill then
            call WUI_ThemeText(FRAME_StatusHeroStringPlayerKill[10], "|cfff4f8fcTrain kills: " + I2S(TrainKill) + "|r")
            set StatusLastTrainKill = TrainKill
        endif

            
       

        // 09.12b: a new score fades the old number out and pops the new one in.
        if StatusLastTeam1Round != Team1Round then
            call WUI_TextPop(FRAME_Team1Rounds, "|cffff4040" + I2S(Team1Round) + "|r", 1.80)
            set StatusLastTeam1Round = Team1Round
        elseif StatusLastMaxRounds != MaxRounds then
            call WUI_ThemeText(FRAME_Team1Rounds, "|cffff4040" + I2S(Team1Round) + "|r")
        endif
        if StatusLastTeam2Round != Team2Round then
            call WUI_TextPop(FRAME_Team2Rounds, "|cff4080ff" + I2S(Team2Round) + "|r", 1.80)
            set StatusLastTeam2Round = Team2Round
        elseif StatusLastMaxRounds != MaxRounds then
            call WUI_ThemeText(FRAME_Team2Rounds, "|cff4080ff" + I2S(Team2Round) + "|r")
        endif
        set StatusLastMaxRounds = MaxRounds

        if RoundJustStarted == 1 then
            set RoundJustStarted = 0
            if (Time_RoundEnd - (Time_RoundEnd / 60) * 60) < 10 then
                call WUI_ThemeText(FRAME_RoundTimer, "ENDS|n|cfff4f8fc" + I2S(Time_RoundEnd / 60) + ":0" + I2S(Time_RoundEnd - (Time_RoundEnd / 60) * 60))
            else
                call WUI_ThemeText(FRAME_RoundTimer, "ENDS|n|cfff4f8fc" + I2S(Time_RoundEnd / 60) + ":" + I2S(Time_RoundEnd - (Time_RoundEnd / 60) * 60))
            endif
        elseif PrepJustStarted == 1 then
            set PrepJustStarted = 0
            if (TimeRound - (TimeRound / 60) * 60) < 10 then
                call WUI_ThemeText(FRAME_RoundTimer, "STARTS|n|cfff4f8fc" + I2S(TimeRound / 60) + ":0" + I2S(TimeRound - (TimeRound / 60) * 60))
            else
                call WUI_ThemeText(FRAME_RoundTimer, "STARTS|n|cfff4f8fc" + I2S(TimeRound / 60) + ":" + I2S(TimeRound - (TimeRound / 60) * 60))
            endif
        elseif CondArena == 1 then
            set remaining = Time_RoundEnd - R2I(TimeMove)
            if remaining < 0 then
                set remaining = 0
            endif
            if TimeMove == Time_RoundEnd - 1 then
                call WUI_ThemeText(FRAME_RoundTimer, "|c00FF0303ENDS NOW")
            elseif (remaining - (remaining / 60) * 60) < 10 then
                call WUI_ThemeText(FRAME_RoundTimer, "ENDS|n|cfff4f8fc" + I2S(remaining / 60) + ":0" + I2S(remaining - (remaining / 60) * 60))
            else
                call WUI_ThemeText(FRAME_RoundTimer, "ENDS|n|cfff4f8fc" + I2S(remaining / 60) + ":" + I2S(remaining - (remaining / 60) * 60))
            endif
        else
            set remainingStart = TimeRound - R2I(TimeMove)
            if remainingStart < 0 then
                set remainingStart = 0
            endif
            if remainingStart == TimeRound and TimeMove == 0 then
                if (Time_RoundEnd - (Time_RoundEnd / 60) * 60) < 10 then
                    call WUI_ThemeText(FRAME_RoundTimer, "ENDS|n|cfff4f8fc" + I2S(Time_RoundEnd / 60) + ":0" + I2S(Time_RoundEnd - (Time_RoundEnd / 60) * 60))
                else
                    call WUI_ThemeText(FRAME_RoundTimer, "ENDS|n|cfff4f8fc" + I2S(Time_RoundEnd / 60) + ":" + I2S(Time_RoundEnd - (Time_RoundEnd / 60) * 60))
                endif
            elseif TimeMove == TimeRound - 1 then
                call WUI_ThemeText(FRAME_RoundTimer, "|cfff4f8fcSTARTS NOW")
            elseif (remainingStart - (remainingStart / 60) * 60) < 10 then
                call WUI_ThemeText(FRAME_RoundTimer, "STARTS|n|cfff4f8fc" + I2S(remainingStart / 60) + ":0" + I2S(remainingStart - (remainingStart / 60) * 60))
            else
                call WUI_ThemeText(FRAME_RoundTimer, "STARTS|n|cfff4f8fc" + I2S(remainingStart / 60) + ":" + I2S(remainingStart - (remainingStart / 60) * 60))
            endif
        endif

        set FRAME_GameTimerSec = FRAME_GameTimerSec + 1
        if FRAME_GameTimerSec > 59 then
            set FRAME_GameTimerSec = 0
            set FRAME_GameTimerMin = FRAME_GameTimerMin + 1
            if FRAME_GameTimerMin > 59 then
                set FRAME_GameTimerMin = 0
                set FRAME_GameTimerHour = FRAME_GameTimerHour + 1
            endif
        endif

        if FRAME_GameTimerMin == 2 and FRAME_GameTimerSec == 0 and firsttimecleardummy == 0 then
            set i = 0
            loop
                exitwhen i > 32
                if Hero_ID0_Dummy[i] != null then
                    call RemoveUnit(Hero_ID0_Dummy[i])
                    set Hero_ID0_Dummy[i] = null
                endif
                if Hero_ID1_Dummy[i] != null then
                    call RemoveUnit(Hero_ID1_Dummy[i])
                    set Hero_ID1_Dummy[i] = null
                endif
                if Hero_ID2_Dummy[i] != null then
                    call RemoveUnit(Hero_ID2_Dummy[i])
                    set Hero_ID2_Dummy[i] = null
                endif
                if Hero_ID3_Dummy[i] != null then
                    call RemoveUnit(Hero_ID3_Dummy[i])
                    set Hero_ID3_Dummy[i] = null
                endif
                if Hero_ID4_Dummy[i] != null then
                    call RemoveUnit(Hero_ID4_Dummy[i])
                    set Hero_ID4_Dummy[i] = null
                endif
                set i = i + 1
            endloop
            set firsttimecleardummy = 1
        endif

        call WUI_ThemeText(FRAME_GameTimer, GetCompactGameTimerText())
    endfunction

    // Labels use zero offsets against their OWN boxes. Font scale never changes
    // the position of a score or timer, unlike scaled offsets from the team root.
    private function WOS_CreateRoundCounters takes nothing returns nothing
        local framehandle border
        set FRAME_RoundCount = BlzCreateFrameByType("TEXT", "MyPlayerName", FRAME_StatusHeroMain, "", 0)
        call BlzFrameSetPoint(FRAME_RoundCount, FRAMEPOINT_CENTER, FRAME_StatusHeroMain, FRAMEPOINT_CENTER, 0.000, 0.000)
        call WUI_ThemeText(FRAME_RoundCount, "Round: |cfff4f8fc" + I2S(CurrentRound) + "|r")
        call BlzFrameSetScale(FRAME_RoundCount, 0.75)
        call BlzFrameSetAlpha(FRAME_RoundCount, 255)
        call BlzFrameSetEnable(FRAME_RoundCount,false)
        call BlzFrameSetVisible(FRAME_RoundCount, false)
        set StatusRoundClockBox = WUI_Passive("WOSRoundClockBox", FRAME_StatusHeroMain)
        // 14.12: compact strip - smaller clock between the score boxes.
        call WUI_Place(StatusRoundClockBox, 0.400, 0.5890, 0.046, 0.019)
        set FRAME_RoundTimer = BlzCreateFrameByType("TEXT", "MyPlayerName", StatusRoundClockBox, "", 0)
        call BlzFrameSetPoint(FRAME_RoundTimer, FRAMEPOINT_CENTER, StatusRoundClockBox, FRAMEPOINT_CENTER, 0.000, 0.000)
        call WUI_ThemeText(FRAME_RoundTimer, "STARTS|n|cfff4f8fc" + I2S(TimeRound / 60) + ":00|r")
        call BlzFrameSetSize(FRAME_RoundTimer, 0.046 / 0.62, 0.019 / 0.62)
        call BlzFrameSetTextAlignment(FRAME_RoundTimer, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
        call BlzFrameSetScale(FRAME_RoundTimer, 0.62)
        call BlzFrameSetAlpha(FRAME_RoundTimer, 255)
        call BlzFrameSetEnable(FRAME_RoundTimer,false)
        call BlzFrameSetVisible(FRAME_RoundTimer, true)
        // Elapsed time hangs directly below the strip; train kills is docked
        // right under it (one compact two-line tab instead of two loose boxes).
        set StatusGameTimeBox = WUI_Panel("WOSGameTimeBox", FRAME_StatusHeroMain, 0.070, 0.0135)
        call WUI_Place(StatusGameTimeBox, 0.400, 0.5465, 0.070, 0.0135)
        // 13.12 UI Modern: the game time is not shown (not a top control either).
        call BlzFrameSetVisible(StatusGameTimeBox, false)
        set border = WUI_GoldFrame("WOSGameTimeMetal", StatusGameTimeBox, 0.0032, 0.0000)
        set FRAME_GameTimer = BlzCreateFrameByType("TEXT", "MyPlayerName", FRAME_StatusHeroMain, "", 0)
        call BlzFrameSetParent(FRAME_GameTimer, StatusGameTimeBox)
        call BlzFrameSetPoint(FRAME_GameTimer, FRAMEPOINT_CENTER, StatusGameTimeBox, FRAMEPOINT_CENTER, 0.000, 0.000)
        call BlzFrameSetTextAlignment(FRAME_GameTimer, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
        call WUI_ThemeText(FRAME_GameTimer, GetCompactGameTimerText())
        call BlzFrameSetAlpha(FRAME_GameTimer, 255)
        call BlzFrameSetScale(FRAME_GameTimer, 0.66)
        call BlzFrameSetEnable(FRAME_GameTimer,false)
        // 13.12 UI Modern: the text was created under the strip and only re-parented
        // to the (hidden) box - in game it kept showing "01:44". Hide it directly.
        call BlzFrameSetVisible(FRAME_GameTimer, false)
        set StatusTeam1Box = WUI_Panel("WOSTeam1ScoreBox", FRAME_StatusHeroMain, 0.022, 0.022)
        call BlzFrameSetPoint(StatusTeam1Box, FRAMEPOINT_CENTER, FRAME_StatusHeroMain, FRAMEPOINT_CENTER, -0.038, 0.003)
        set border = WUI_GoldFrame("WOSTeam1ScoreMetal", StatusTeam1Box, 0.0032, 0.0064)
        set FRAME_Team1Rounds = BlzCreateFrameByType("TEXT", "MyPlayerScore1", FRAME_StatusHeroMain, "", 0)
        call BlzFrameSetParent(FRAME_Team1Rounds, StatusTeam1Box)
        call BlzFrameSetPoint(FRAME_Team1Rounds, FRAMEPOINT_CENTER, StatusTeam1Box, FRAMEPOINT_CENTER, 0.000, 0.000)
        call BlzFrameSetSize(FRAME_Team1Rounds, 0.015, 0.015)
        call BlzFrameSetTextAlignment(FRAME_Team1Rounds, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
        call WUI_ThemeText(FRAME_Team1Rounds, "|cffff4040" + I2S(Team1Round) + "|r")
        call BlzFrameSetScale(FRAME_Team1Rounds, 1.40)
        call BlzFrameSetAlpha(FRAME_Team1Rounds, 255)
        call BlzFrameSetLevel(FRAME_Team1Rounds, 50)
        call BlzFrameSetVisible(FRAME_Team1Rounds, true)
        call BlzFrameSetEnable(FRAME_Team1Rounds,false)
        set StatusTeam2Box = WUI_Panel("WOSTeam2ScoreBox", FRAME_StatusHeroMain, 0.022, 0.022)
        call BlzFrameSetPoint(StatusTeam2Box, FRAMEPOINT_CENTER, FRAME_StatusHeroMain, FRAMEPOINT_CENTER, 0.038, 0.003)
        set border = WUI_GoldFrame("WOSTeam2ScoreMetal", StatusTeam2Box, 0.0032, 0.0064)
        set FRAME_Team2Rounds = BlzCreateFrameByType("TEXT", "MyPlayerScore2", FRAME_StatusHeroMain, "", 0)
        call BlzFrameSetParent(FRAME_Team2Rounds, StatusTeam2Box)
        call BlzFrameSetPoint(FRAME_Team2Rounds, FRAMEPOINT_CENTER, StatusTeam2Box, FRAMEPOINT_CENTER, 0.000, 0.000)
        call BlzFrameSetSize(FRAME_Team2Rounds, 0.015, 0.015)
        call BlzFrameSetTextAlignment(FRAME_Team2Rounds, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
        call WUI_ThemeText(FRAME_Team2Rounds, "|cff4080ff" + I2S(Team2Round) + "|r")
        call BlzFrameSetScale(FRAME_Team2Rounds, 1.40)
        call BlzFrameSetAlpha(FRAME_Team2Rounds, 255)
        call BlzFrameSetLevel(FRAME_Team2Rounds, 50)
        call BlzFrameSetVisible(FRAME_Team2Rounds, true)
        call BlzFrameSetEnable(FRAME_Team2Rounds,false)
        // Checkpoint 27: match length, quietly under the round clock between
        // the two score boxes.
        set border = BlzCreateFrameByType("TEXT", "WOSFirstToLabel", StatusRoundClockBox, "", 0)
        call BlzFrameSetPoint(border, FRAMEPOINT_TOP, StatusRoundClockBox, FRAMEPOINT_BOTTOM, 0.000, 0.0025)
        call BlzFrameSetSize(border, 0.060 / 0.52, 0.008 / 0.52)
        call BlzFrameSetScale(border, 0.52)
        call BlzFrameSetTextAlignment(border, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
        call WUI_ThemeText(border, "|cff9aa0a8FIRST TO|r |cfff4f8fc" + I2S(MaxRounds) + "|r |cff9aa0a8WINS|r")
        call BlzFrameSetEnable(border, false)
        set border = null
    endfunction

    // Presentation only. The synchronized event updates flags and dispatches
    // close listeners before entering here. No trigger dispatch or handles.
    private function WOS_ApplyTopHidden takes player viewer, boolean hidden returns nothing
        if GetLocalPlayer() != viewer then
            return
        endif
        // 13.12 UI Modern: Hide UI keeps its icon slot (right end of the top row)
        // in both states; only the glyph flips (collapse / expand).
        if hidden then
            call WUI_CollapseAllPanels()
            call WUI_PlaceRight(FRAME_TopCheckbox, WUI_TopActionOffset(7), WUI_TOP_ICON_Y, WUI_TOP_ICON_SIZE, WUI_TOP_ICON_SIZE)
        else
            call WUI_PlaceRight(FRAME_TopCheckbox, WUI_TopActionOffset(7), WUI_TOP_ICON_Y, WUI_TOP_ICON_SIZE, WUI_TOP_ICON_SIZE)
            call BlzFrameSetLevel(FRAME_TopCheckbox, WUI_TOP_STRIP_LEVEL + 1) // 09.12c
        endif
        call WUI_SetHideGlyph(hidden)
        call WUI_ShowTopControls(not hidden)
        call WUI_SetButtonSelected(FRAME_TopCheckbox, hidden)
    endfunction

    function CheckBoxCheck takes nothing returns nothing
        local framehandle clicked = BlzGetTriggerFrame()
        local integer i = GetPlayerId(GetTriggerPlayer())
        if clicked == FRAME_ShopButtonCheck then
            if BlzGetTriggerFrameEvent() == FRAMEEVENT_CONTROL_CLICK then
                set PlayerShopButton[i] = null
                call DisplayTextToPlayer(Player(i), 0, 0, "Press |c00FFFC01'Tab'|r or |c00FFFC01'I'|r or |c00FFFC01'B'|r to change Shop hotkey")
            endif
        endif
        if clicked == FRAME_TopCheckbox then
            set StatusHeroesHidden[i] = not StatusHeroesHidden[i]
            if StatusHeroesHidden[i] then
                call WUI_CloseTopFor(GetTriggerPlayer())
            endif
            call LocalMp3Player_SetTopVisible(GetTriggerPlayer(), not StatusHeroesHidden[i])
            call WOS_ApplyTopHidden(GetTriggerPlayer(), StatusHeroesHidden[i])
        endif
        set clicked = null
        call WUI_ResetClickedButtonFocus()
    endfunction
    // Every client moves its own camera slider to its own CameraSetup (direct
    // frame call only). The resulting value-changed event is synced and just
    // stores the same value again in SliderCheck.
    function WOS_SyncCamSlider takes nothing returns nothing
        if FRAME_CamSlider != null then
            call TimerStart(WOS_CamEchoGuard, 1.50, false, null)
            call WUI_FrameSetValue(FRAME_CamSlider, CameraSetup[GetPlayerId(GetLocalPlayer())])
        endif
    endfunction

    // Synced (Hotkeys menu): camera distance of player pid, clamped to MinCam..MaxCam;
    // every client then moves its own HUD slider to its own value.
    function WOS_SetCameraFor takes integer pid, real value returns nothing
        set value = RMaxBJ(MinCam, RMinBJ(MaxCam, value))
        set CameraSetup[pid] = value
        call SetCameraFieldForPlayer(Player(pid), CAMERA_FIELD_TARGET_DISTANCE, value, 0)
        call WOS_SyncCamSlider()
    endfunction

    function SliderCheck takes nothing returns nothing
        local real value = BlzGetTriggerFrameValue()
        local integer i = GetPlayerId(GetTriggerPlayer())
        if TimerGetRemaining(WOS_CamEchoGuard) > 0.0 then
            return // echo of a code set, not the player's drag
        endif
        set CameraSetup[i] = value
        call SetCameraFieldForPlayer(Player(i), CAMERA_FIELD_TARGET_DISTANCE, CameraSetup[i], 0)
    endfunction
    function BarCheck takes nothing returns nothing
        set Test_int = Test_int - 1
        call WUI_FrameSetValue(FRAME_TEST2, Test_int)
        set Test_real = Test_real - 0.1
        call WUI_ThemeText(FRAME_TEST6, "|cfff4f8fc" + R2SW(Test_real, 0, 2) + "|r")
    endfunction
private function OnEditBoxFocus takes nothing returns nothing
    if GetLocalPlayer() == GetTriggerPlayer() then
        call WUI_ThemeText(FRAME_LINK, "")
        call WUI_ThemeText(FRAME_LINK, WOS_DISCORD_INVITE)
    endif
endfunction

private function OnClickFrameLink takes nothing returns nothing
    if GetLocalPlayer() == GetTriggerPlayer() then
        if BlzGetTriggerFrame() == FRAME_LINK2 then
            call WUI_ThemeText(FRAME_LINK, "")
            call WUI_ThemeText(FRAME_LINK, WOS_DISCORD_INVITE)
            call WUI_SetLinkPopupOpen(WUI_LINK_DISCORD, true)
        else
            call WUI_SetLinkPopupOpen(WUI_LINK_DISCORD, false)
        endif
    endif
    call WUI_ReleaseClickFocus()
    if GetLocalPlayer() == GetTriggerPlayer() and BlzGetTriggerFrame() == FRAME_LINK2 then
        call BlzFrameSetFocus(FRAME_LINK, true)
    endif
endfunction

function WOS_CreateDiscordUI takes nothing returns nothing
    local framehandle parent = WUI_GetInfoRoot()
    local framehandle popup = WUI_Passive("WOSDiscordPopup", parent)
    local framehandle icon
    local framehandle border
    local trigger click = CreateTrigger()
    local trigger enter = CreateTrigger()
    local real width = 0.150
    local real fieldHeight = 0.022
    local real gap = 0.004

    set FRAME_LINK2 = BlzCreateFrameByType("BUTTON", "WOSDiscordOpen", parent, "", 0)
    call WUI_PlaceToolbar(FRAME_LINK2, 1, 0)
    set icon = BlzCreateFrameByType("BACKDROP", "WOSDiscordOpenIcon", FRAME_LINK2, "", 0)
    call BlzFrameSetAllPoints(icon, FRAME_LINK2)
    call WUI_ThemeTexture(icon, "UI\\WOS\\toolbar-community.blp", 0, true)
    call BlzFrameSetEnable(icon, false)
    set icon = BlzCreateFrameByType("BACKDROP", "WOSDiscordLogo", FRAME_LINK2, "", 0)
    call BlzFrameSetPoint(icon, FRAMEPOINT_CENTER, FRAME_LINK2, FRAMEPOINT_CENTER, 0.0, 0.0)
    call BlzFrameSetSize(icon, 0.023, 0.023)
    call WUI_ThemeTexture(icon, "UI\\WOS\\discord.blp", 0, true)
    call BlzFrameSetEnable(icon, false)
    call WUI_Tooltip(FRAME_LINK2, "|cfff4f8fcDISCORD|r|nClick to show the invite and QR code.")

    set FRAME_LINK4 = BlzCreateFrameByType("BUTTON", "WOSDiscordClose", parent, "", 0)
    call WUI_PlaceToolbar(FRAME_LINK4, 1, 0)
    set icon = BlzCreateFrameByType("BACKDROP", "WOSDiscordCloseIcon", FRAME_LINK4, "", 0)
    call BlzFrameSetAllPoints(icon, FRAME_LINK4)
    call WUI_ThemeTexture(icon, "UI\\WOS\\glyph-close.blp", 0, true)
    call BlzFrameSetEnable(icon, false)

    set FRAME_LINK = WUI_ThemeCreate("WOSEditBox", popup, 0, 9162)
    if FRAME_LINK == null then
        set FRAME_LINK = WUI_ThemeCreate("LMPLinkEditTemplate", popup, 0, 9162)
    endif
    // 09.12d: absolute, shift-aware place (same spot as BOTTOMRIGHT = toolbar
    // button TOPRIGHT + (0.030, 0.050)); the popup rises from below and fades in.
    call WUI_AnimRegister(popup, 60)
    call WUI_AnimSetMotion(popup, 0.8225 - width * 0.5, 0.1125 + (width + fieldHeight + gap) * 0.5, -0.045)
    call WUI_PlaceShift(popup, 0.8225 - width * 0.5, 0.1125 + (width + fieldHeight + gap) * 0.5, width, width + fieldHeight + gap)
    call BlzFrameSetLevel(popup, 20)
    call BlzFrameClearAllPoints(FRAME_LINK)
    call BlzFrameSetPoint(FRAME_LINK, FRAMEPOINT_BOTTOMLEFT, popup, FRAMEPOINT_BOTTOMLEFT, 0.0, 0.0)
    call BlzFrameSetSize(FRAME_LINK, width, fieldHeight)
    set border = WUI_GoldFrame("WOSDiscordFieldEdge", FRAME_LINK, 0.0030, 0.0060)
    call WUI_ThemeText(FRAME_LINK, WOS_DISCORD_INVITE)

    set icon = BlzCreateFrameByType("BACKDROP", "WOSDiscordQR", popup, "", 0)
    call BlzFrameSetPoint(icon, FRAMEPOINT_BOTTOMLEFT, FRAME_LINK, FRAMEPOINT_TOPLEFT, 0.0, gap)
    call BlzFrameSetSize(icon, width, width)
    call WUI_ThemeTexture(icon, "UI\\WOS\\discord-qr.tga", 0, true)
    call BlzFrameSetEnable(icon, false)
    set border = WUI_GoldFrame("WOSDiscordQREdge", icon, 0.0030, 0.0060)

    call BlzFrameSetVisible(popup, false)
    call BlzFrameSetVisible(FRAME_LINK4, false)
    call WUI_RegisterLinkPopup(WUI_LINK_DISCORD, FRAME_LINK2, FRAME_LINK4, FRAME_LINK, popup)
    call BlzTriggerRegisterFrameEvent(click, FRAME_LINK2, FRAMEEVENT_CONTROL_CLICK)
    call BlzTriggerRegisterFrameEvent(click, FRAME_LINK4, FRAMEEVENT_CONTROL_CLICK)
    call TriggerAddAction(click, function OnClickFrameLink)
    call BlzTriggerRegisterFrameEvent(enter, FRAME_LINK, FRAMEEVENT_EDITBOX_ENTER)
    call TriggerAddAction(enter, function OnEditBoxFocus)
    call WUI_ReleaseGhost(1)

    set parent = null
    set popup = null
    set icon = null
    set border = null
    set click = null
    set enter = null
endfunction

    function CreateStatusHeroUI takes nothing returns nothing
        local integer i = 0
        local integer i2 = 0
        local integer k = 0
        local real x = STATUS_LEFT_FIRST
        // 14.12 UI Modern feedback 3: .350 x .032 strip, icons centred at .587.
        local real y = 0.003
        local real r = 0.1
        local real r1 = 0.1
        local real r2 = 0.1
        local real r3 = 0.1
        local real rkek = 1
        local real rkek2 = 0
        local real rkek3 = 0
        local real rkek4 = 0
        local framehandle border
        if StatusHeroUICreated then
            return
        endif
        set StatusHeroUICreated = true
        // Separate frame trees get independent operation budgets and ticks.
        call WUI_QueueStartup(function LocalMp3Player_CreateUI)
        call HideStandardClock()
        set FrameClickHeroMain = CreateTrigger()
        set FrameEnterHeroMain = CreateTrigger()
        set FrameLeaveHeroMain = CreateTrigger()
        set FrameBoxCheck = CreateTrigger()
        set FrameSliderCheck = CreateTrigger()
        loop
            exitwhen i == bj_MAX_PLAYERS
            // -1 гарантирует первое срабатывание для любой иконки, включая игрока 0.
            set StatusHeroHovered[i] = -1
            set StatusHeroPendingReset[i] = -1
            set i = i + 1
        endloop
    // === Р вЂњР В»Р В°Р Р†Р Р…РЎвЂ№Р в„– Р С”Р С•Р Р…РЎвЂљР ВµР в„–Р Р…Р ВµРЎР‚ ===
        // Прозрачный контейнер: внешняя стандартная рамка больше не рисуется.
        set FRAME_StatusHeroMain = WUI_Passive("StatusHeroMain", WUI_GetRoot())
        call BlzFrameSetAbsPoint(FRAME_StatusHeroMain, FRAMEPOINT_CENTER, STATUS_BAR_CENTER_X, STATUS_BAR_CENTER_Y)
        call BlzFrameSetAlpha(FRAME_StatusHeroMain, 255)
        call BlzFrameSetSize(FRAME_StatusHeroMain, 0.350, 0.032)
        call BlzFrameSetLevel(FRAME_StatusHeroMain, 5)
        // Filled strip: translucent graphite (baked alpha) instead of an empty
        // rectangle; the flush rails sit exactly on its edge.
        set border = BlzCreateFrameByType("BACKDROP", "WOSTeamFill", FRAME_StatusHeroMain, "", 0)
        call BlzFrameSetAllPoints(border, FRAME_StatusHeroMain)
        call WUI_ThemeTexture(border, "UI\\WOS\\panel-soft.blp", 0, true)
        call BlzFrameSetEnable(border, false)
        call WUI_RegisterTopControl(border)
        set StatusTeamChrome = WUI_OrnateBorder("WOSTeamMetal", FRAME_StatusHeroMain, 0.012)
        call WUI_RegisterTopControl(StatusTeamChrome)
        set StatusPortraitRoot = BlzCreateFrameByType("FRAME", "WOSHeroPortraits", FRAME_StatusHeroMain, "", 0)
        call BlzFrameSetAllPoints(StatusPortraitRoot, FRAME_StatusHeroMain)
        call WUI_RegisterTopControl(StatusPortraitRoot)
        set FRAME_StatusHeroMain2 = BlzCreateFrameByType("FRAME", "WOSDamageSummary", WUI_GetRoot(), "", 0)
        call WUI_Place(FRAME_StatusHeroMain2, 0.505, WUI_HudY(0.117), 0.300, 0.016)
        set FRAME_StatusHeroMain3 = BlzCreateFrameByType("FRAME", "WOSTopOptions", WUI_GetRoot(), "", 0)
        // Checkpoint 24: covers only Hide UI + Shop Key; a wider container sat
        // over the Game Info button and swallowed its clicks.
        call WUI_PlaceRight(FRAME_StatusHeroMain3, WUI_TopActionOffset(7), WUI_TOP_ICON_Y, WUI_TOP_ICON_SIZE, WUI_TOP_ICON_SIZE)
        // Checkpoint 23: three equal buttons (Hide UI | Shop Key | Game Info).
        // 09.12e: the button itself is built by WOSUI at bootstrap next to Game
        // Info (same recipe, level before its edge). Built here (09.12c/d: level
        // 31, root parent) it still drew under the strip back panel (level 30).
        set FRAME_TopCheckbox = WUI_GetHideButton()
        if FRAME_TopCheckbox == null then
            set FRAME_TopCheckbox = WUI_TextButton("WOSHideHeroes", WUI_GetRoot(), "Hide UI", WUI_TOP_ROW_W, 0.015)
            call WUI_PlaceRight(FRAME_TopCheckbox, WUI_TopActionOffset(7), WUI_TOP_ICON_Y, WUI_TOP_ICON_SIZE, WUI_TOP_ICON_SIZE)
            call BlzFrameSetLevel(FRAME_TopCheckbox, WUI_TOP_STRIP_LEVEL + 1)
            call WUI_SetButtonTextScale(FRAME_TopCheckbox, WUI_TOP_ROW_TEXT)
            call WUI_SetButtonMinimal(FRAME_TopCheckbox)
        endif
        call BlzTriggerRegisterFrameEvent(FrameBoxCheck, FRAME_TopCheckbox, FRAMEEVENT_CONTROL_CLICK)
        call TriggerAddAction(FrameBoxCheck, function CheckBoxCheck)
        set FRAME_StatusHeroMain4 = BlzCreateFrameByType("FRAME", "WOSCameraControls", WUI_GetMinimapRoot(), "", 0)
        call BlzFrameSetPoint(FRAME_StatusHeroMain4, FRAMEPOINT_CENTER, BlzGetOriginFrame(ORIGIN_FRAME_GAME_UI, 0), FRAMEPOINT_CENTER, -0.30, -0.2225)//0.39 - 0, 215
        // Pure owner: children are placed absolutely. A 0.29 x 0.0225 box here
        // was a click-eating strip across the middle of the minimap.
        call BlzFrameSetSize(FRAME_StatusHeroMain4, 0.0001, 0.0001)
        // Gold/graphite vertical slider (WOSControls.fdf); stock scrollbar only
        // if the bundled definition could not be loaded.
        set FRAME_CamSlider = null
        if WUI_HasFrameDefinitions() then
            set FRAME_CamSlider = WUI_ThemeCreate("WOSVerticalSlider", FRAME_StatusHeroMain4, 0, 0)
        endif
        if FRAME_CamSlider == null then
            set FRAME_CamSlider = BlzCreateFrameByType("SLIDER", "CamSlider", FRAME_StatusHeroMain4, "QuestMainListScrollBar", 0)
        endif
        call BlzFrameClearAllPoints(FRAME_CamSlider)
        call BlzFrameSetPoint(FRAME_CamSlider, FRAMEPOINT_CENTER, BlzGetOriginFrame(ORIGIN_FRAME_GAME_UI, 0), FRAMEPOINT_CENTER, -0.21, -0.25)// - 0.205, -0.2225
        call BlzFrameSetSize(FRAME_CamSlider, 0.0145, 0.1 )
        call TimerStart(WOS_CamEchoGuard, 1.50, false, null)
        call WUI_FrameSetMinMaxValue(FRAME_CamSlider, MinCam, MaxCam)
        call BlzFrameSetStepSize(FRAME_CamSlider, 50)
        call BlzFrameSetAlpha(FRAME_CamSlider, 255)
        // Checkpoint 27b: start from the (possibly restored) camera distance.
        call WUI_FrameSetValue(FRAME_CamSlider, CameraSetup[GetPlayerId(GetLocalPlayer())])
        call BlzTriggerRegisterFrameEvent(FrameSliderCheck, FRAME_CamSlider, FRAMEEVENT_SLIDER_VALUE_CHANGED)
        call TriggerAddAction(FrameSliderCheck, function SliderCheck)
        set FRAME_CamSliderStringBack = BlzCreateFrameByType("BACKDROP", "MyStatusButtonIcon", FRAME_StatusHeroMain4, "", 0)
        call BlzFrameSetPoint(FRAME_CamSliderStringBack, FRAMEPOINT_CENTER, FRAME_StatusHeroMain4, FRAMEPOINT_CENTER, 0.0675, 0.0325 )// - 0.03 * i)        call BlzFrameSetAlpha(FRAME_CamSliderStringBack, 225)
        call BlzFrameSetSize(FRAME_CamSliderStringBack, 0.0165, 0.0165)
        call WUI_ThemeTexture(FRAME_CamSliderStringBack, "UI\\WOS\\glyph-camera.blp", 0, true)
        call BlzFrameSetAlpha(FRAME_CamSliderStringBack, 255)
        call BlzFrameSetEnable(FRAME_CamSliderStringBack, false)
        // 13.12 UI Modern: no slider strip next to the minimap any more; camera
        // distance lives in Settings. The frame stays (SaveLoad/Starts keep its value).
        call WUI_PlaceShiftLeft(FRAME_CamSlider, 0.150, 0.0875, 0.012, 0.063)
        call WUI_PlaceShiftLeft(FRAME_CamSliderStringBack, 0.150, 0.130, 0.0135, 0.0135)
        call BlzFrameSetVisible(FRAME_CamSlider, false)
        call BlzFrameSetVisible(FRAME_CamSliderStringBack, false)
        call WUI_Tooltip(FRAME_CamSlider, "|cfff4f8fcCAMERA DISTANCE|r|nDrag to zoom the camera in or out.")
        set i = 0
        set r = STATUS_HERO_STEP
       
        loop
            exitwhen i == 10
            set FRAME_StatusHeroStringPlayerShowBoolean[i] = false
            set FRAME_StatusHero[i] = BlzCreateFrameByType("BUTTON", "MyStatusButton", StatusPortraitRoot, "", 0)
            set FRAME_StatusHeroBack[i] = BlzCreateFrameByType("BACKDROP", "MyStatusButtonIcon", FRAME_StatusHero[i], "", 0)
            call BlzFrameSetAllPoints(FRAME_StatusHeroBack[i], FRAME_StatusHero[i])
            call BlzFrameSetPoint(FRAME_StatusHero[i], FRAMEPOINT_CENTER, StatusPortraitRoot, FRAMEPOINT_CENTER, x + r * k, y)
            call BlzFrameSetSize(FRAME_StatusHero[i], STATUS_HERO_SIZE, STATUS_HERO_SIZE)
            call BlzFrameSetLevel(FRAME_StatusHero[i], 10)
            call BlzFrameSetLevel(FRAME_StatusHeroBack[i], 10)
            call BlzFrameSetAlpha(FRAME_StatusHero[i], 255)
            call BlzFrameSetAlpha(FRAME_StatusHeroBack[i], 255)
            call BlzTriggerRegisterFrameEvent(FrameClickHeroMain, FRAME_StatusHero[i], FRAMEEVENT_CONTROL_CLICK)
            call WUI_ThemeTexture(FRAME_StatusHeroBack[i], "ReplaceableTextures\\CommandButtons\\BTNSelectHeroOn", 0, false)
            set StatusHpBar[i] = WUI_CreateFill("WOSHeroHp", FRAME_StatusHero[i], STATUS_HERO_SIZE, 0.002, 100.00, "UI\\WOS\\hp.blp")
            call BlzFrameSetPoint(StatusHpBar[i], FRAMEPOINT_TOPLEFT, FRAME_StatusHero[i], FRAMEPOINT_BOTTOMLEFT, 0.00, -0.001)
            set StatusMpBar[i] = WUI_CreateFill("WOSHeroMp", FRAME_StatusHero[i], STATUS_HERO_SIZE, 0.002, 100.00, "UI\\WOS\\mp.blp")
            call BlzFrameSetPoint(StatusMpBar[i], FRAMEPOINT_TOPLEFT, FRAME_StatusHero[i], FRAMEPOINT_BOTTOMLEFT, 0.00, -0.0035)
            set StatusLastHpPercent[i] = -1.00
            set StatusLastMpPercent[i] = -1.00
            set FRAME_StatusHeroBack2[i] = BlzCreateFrameByType("BACKDROP", "MyStatusButtonIcon", FRAME_StatusHero[i], "", 0)
            call BlzFrameSetSize(FRAME_StatusHeroBack2[i], 0.018, 0.018)
            call BlzFrameSetAlpha(FRAME_StatusHeroBack2[i], 0)
            // Checkpoint 27e: the small icon under a slot is never shown.
            call BlzFrameSetVisible(FRAME_StatusHeroBack2[i], false)
            call BlzFrameSetPoint(FRAME_StatusHeroBack2[i], FRAMEPOINT_CENTER, FRAME_StatusHero[i], FRAMEPOINT_CENTER, 0.000, -0.025)
            set FRAME_StatusHeroStringPlayerName[i] = BlzCreateFrameByType("TEXT", "MyPlayerName", FRAME_StatusHero[i], "", 0)
            call BlzFrameSetPoint(FRAME_StatusHeroStringPlayerName[i], FRAMEPOINT_CENTER, FRAME_StatusHero[i], FRAMEPOINT_BOTTOM, 0.000, -0.006)
            call WUI_ThemeText(FRAME_StatusHeroStringPlayerName[i], "|cfff4f8fc" + "" + "|r")
            call BlzFrameSetVisible(FRAME_StatusHeroStringPlayerName[i], false)

            // Простой ручной tooltip без системного обработчика, вызывавшего зависание клиента.
            set FRAME_StatusHeroTooltip[i] = WUI_Window("StatusHeroNameTooltip", StatusPortraitRoot, 0, 3000 + i)
            call BlzFrameSetPoint(FRAME_StatusHeroTooltip[i], FRAMEPOINT_TOP, FRAME_StatusHero[i], FRAMEPOINT_BOTTOM, 0.000, -0.003)
            call BlzFrameSetSize(FRAME_StatusHeroTooltip[i], GetStatusHeroTooltipWidth(GetPlayerName(Player(i))), 0.020)
            call BlzFrameSetAlpha(FRAME_StatusHeroTooltip[i], 230)
            call BlzFrameSetLevel(FRAME_StatusHeroTooltip[i], 60)
            set FRAME_StatusHeroTooltipText[i] = BlzCreateFrameByType("TEXT", "StatusHeroNameTooltipText", FRAME_StatusHeroTooltip[i], "", 3100 + i)
            call BlzFrameSetAllPoints(FRAME_StatusHeroTooltipText[i], FRAME_StatusHeroTooltip[i])
            call BlzFrameSetTextAlignment(FRAME_StatusHeroTooltipText[i], TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
            call BlzFrameSetScale(FRAME_StatusHeroTooltipText[i], 0.70)
            call WUI_ThemeText(FRAME_StatusHeroTooltipText[i], "|cffffffff" + GetPlayerName(Player(i)) + "|r")
            call BlzFrameSetLevel(FRAME_StatusHeroTooltipText[i], 61)
            call BlzFrameSetVisible(FRAME_StatusHeroTooltip[i], false)
            // Warcraft сам показывает и скрывает подсказку без ENTER/LEAVE.
            call BlzFrameSetTooltip(FRAME_StatusHero[i], FRAME_StatusHeroTooltip[i])

            if k >= 5 then
            set rkek2 = 0//
            else
            set rkek2 =0// x*((1-rkek)*(1-rkek+1))
            endif
            set FRAME_SwapSprite[i] = BlzCreateFrameByType("SPRITE", "justAName", FRAME_StatusHeroBack[i], "WarCraftIIILogo", 0)
            call BlzFrameSetPoint(FRAME_SwapSprite[i], FRAMEPOINT_LEFT, FRAME_StatusHero[i], FRAMEPOINT_LEFT, 0.02, 0.5 )
        call BlzFrameSetSize(FRAME_SwapSprite[i], 1., 1.)
        call BlzFrameSetScale(FRAME_SwapSprite[i], 1.)
        call BlzFrameSetModel(FRAME_SwapSprite[i], "Pick\\selecter5.mdx", 0)
        call BlzFrameSetVisible(FRAME_SwapSprite[i], false)
            set FRAME_SwapSprite2[i] = BlzCreateFrameByType("SPRITE", "justAName", FRAME_StatusHeroBack[i], "WarCraftIIILogo", 0)
            call BlzFrameSetPoint(FRAME_SwapSprite2[i], FRAMEPOINT_LEFT, FRAME_StatusHero[i], FRAMEPOINT_LEFT, 0.02, 0.5 )
        call BlzFrameSetSize(FRAME_SwapSprite2[i], 1., 1.)
        call BlzFrameSetScale(FRAME_SwapSprite2[i], 1.)
        call BlzFrameSetModel(FRAME_SwapSprite2[i], "Pick\\selecter6.mdx", 0)
        call BlzFrameSetVisible(FRAME_SwapSprite2[i], false)
            set rkek3 = (1-rkek+1)
            set k = k + 1
            if k == 5 then
                set x = x + STATUS_RIGHT_SHIFT
            endif
            set i = i + 1
        endloop
        set r2 = 0.012
        set r3 = 0.000
        set StatusTrainBox = WUI_Panel("WOSTrainKillsBox", FRAME_StatusHeroMain, 0.062, 0.0115)
        call WUI_Place(StatusTrainBox, 0.400, 0.5340, 0.062, 0.0115)
        // 13.12 UI Modern: Train kills moved to the F2 header; the tab stays hidden.
        call BlzFrameSetVisible(StatusTrainBox, false)
        set border = WUI_GoldFrame("WOSTrainKillsMetal", StatusTrainBox, 0.0030, 0.0000)
        set FRAME_StatusHero[10] = BlzCreateFrameByType("BUTTON", "MyStatusButton", StatusTrainBox, "", 0)
            set FRAME_StatusHeroBack[10] = BlzCreateFrameByType("BACKDROP", "MyStatusButtonIcon", FRAME_StatusHero[10], "", 0)
            call BlzFrameSetAllPoints(FRAME_StatusHeroBack[10], FRAME_StatusHero[10])
            call BlzFrameSetPoint(FRAME_StatusHero[10], FRAMEPOINT_CENTER, StatusTrainBox, FRAMEPOINT_CENTER, 0.000, 0.000)
            call BlzFrameSetSize(FRAME_StatusHero[10], 0.060, 0.011)
            call BlzFrameSetLevel(FRAME_StatusHero[10], 10)
            call BlzFrameSetLevel(FRAME_StatusHeroBack[10], 10)
            call BlzFrameSetAlpha(FRAME_StatusHero[10], 255)
            call BlzFrameSetAlpha(FRAME_StatusHeroBack[10], 255)
            call WUI_ThemeTexture(FRAME_StatusHeroBack[10], WUI_EMPTY_TEXTURE, 0, true)
            set FRAME_StatusHeroStringPlayerKill[10] = BlzCreateFrameByType("TEXT", "MyPlayerName", FRAME_StatusHero[10], "", 0)
            call BlzFrameSetPoint(FRAME_StatusHeroStringPlayerKill[10], FRAMEPOINT_CENTER, StatusTrainBox, FRAMEPOINT_CENTER, 0.000, 0.000)
            call BlzFrameSetTextAlignment(FRAME_StatusHeroStringPlayerKill[10], TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
            call WUI_ThemeText(FRAME_StatusHeroStringPlayerKill[10], "|cfff4f8fcTrain kills: " + I2S(TrainKill) + "|r")
            call BlzFrameSetScale(FRAME_StatusHeroStringPlayerKill[10], 0.58)
            
    call BlzFrameSetEnable(FRAME_StatusHero[10],false)
    call BlzFrameSetEnable(FRAME_StatusHeroBack[10],false)
    call BlzFrameSetEnable(FRAME_StatusHeroStringPlayerKill[10],false)
        set k = 5
        set FRAME_StatusHeroStringPlayerTakenDamageMag = BlzCreateFrameByType("TEXT", "MyPlayerName1", FRAME_StatusHeroMain2, "", 0)
        call BlzFrameSetAllPoints(FRAME_StatusHeroStringPlayerTakenDamageMag, FRAME_StatusHeroMain2)
        call WUI_ThemeText(FRAME_StatusHeroStringPlayerTakenDamageMag, "|cfff4f8fcDmg taken:|r |c004675FF" + I2S(0) + "%Mag|r/|cffff0000" + I2S(0) + "%Phys|r")
        call BlzFrameSetScale(FRAME_StatusHeroStringPlayerTakenDamageMag, 0.72)
        call BlzFrameSetTextAlignment(FRAME_StatusHeroStringPlayerTakenDamageMag, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
        call BlzFrameSetAlpha(FRAME_StatusHeroStringPlayerTakenDamageMag, 255)
        // Checkpoint 20: the per-player "Dmg taken" line is no longer drawn in
        // the HUD. Its writers stay intact (data is still in Stats/Scoreboard).
        call BlzFrameSetVisible(FRAME_StatusHeroStringPlayerTakenDamageMag, false)
        call BlzFrameSetVisible(FRAME_StatusHeroMain2, false)
        call WOS_CreateRoundCounters()
        call TriggerAddAction(FrameClickHeroMain, function OnClickStatusHero)
        call BlzFrameSetVisible(FRAME_StatusHeroMain, false)
        // Checkpoint 26: Hide UI / Shop Key stay visible from the mode selector on.
        call BlzFrameSetVisible(FRAME_StatusHeroMain4, true)
        
      
        
        set FRAME_ShopButtonCheck = WUI_TextButton("WOSShopHotkey", FRAME_StatusHeroMain3, "Shop Key", 0.056, 0.015)
        // Checkpoint 27: replaced by the rebindable key badge on the shop icon;
        // kept (hidden, off-screen) only because older code references it.
        call WUI_Place(FRAME_ShopButtonCheck, -0.50, -0.50, 0.056, 0.015)
        call BlzFrameSetVisible(FRAME_ShopButtonCheck, false)
        call WUI_SetButtonTextScale(FRAME_ShopButtonCheck, 0.74)
        call WUI_SetButtonMinimal(FRAME_ShopButtonCheck)
        call WUI_ReleaseGhost(2)
        call BlzTriggerRegisterFrameEvent(FrameBoxCheck, FRAME_ShopButtonCheck, FRAMEEVENT_CONTROL_CLICK)
        set x = 0.744
        set y = 0.060
        
        set r2 = 0.0275
        set r3 = 0.11
        set x = -0.12
        set y = 0.0275
        set k = 210
        set r1 = y
        /*set FRAME_Chat0 = BlzCreateFrameByType("BACKDROP", "MyIconButton", WUI_GetRoot(), "", 0)
        call BlzFrameSetAbsPoint(FRAME_Chat0,FRAMEPOINT_CENTER, 0.37,0.31 )// - 0.03 * i)
        call BlzFrameSetSize(FRAME_Chat0, 0.3, 0.15)
        call WUI_ThemeTexture(FRAME_Chat0,"war3mapimported\\border1.blp",0,true)
        call BlzFrameSetAlpha(FRAME_Chat0,145)
        set FRAME_Chat1 = BlzCreateFrameByType("GLUETEXTBUTTON", "MyHeroNameButton", FRAME_Chat0, "ScriptDialogButton", 0)
    call BlzFrameSetSize(FRAME_Chat1, r3, r2)
    call WUI_ThemeText(FRAME_Chat1, "Nah i'd win")
    call BlzFrameSetPoint(FRAME_Chat1,FRAMEPOINT_BOTTOMLEFT,FRAME_Chat0,FRAMEPOINT_CENTER, x, y)
    call BlzFrameSetAlpha(FRAME_Chat1,k)
        set y = y - 0.04
        set FRAME_Chat2 = BlzCreateFrameByType("GLUETEXTBUTTON", "MyHeroNameButton", FRAME_Chat0, "ScriptDialogButton", 0)
    call BlzFrameSetSize(FRAME_Chat2, r3, r2)
    call WUI_ThemeText(FRAME_Chat2, "Angry")
    call BlzFrameSetAlpha(FRAME_Chat2,k)
    call BlzFrameSetPoint(FRAME_Chat2,FRAMEPOINT_BOTTOMLEFT,FRAME_Chat0,FRAMEPOINT_CENTER, x, y)
    set y = y - 0.04
        set FRAME_Chat3 = BlzCreateFrameByType("GLUETEXTBUTTON", "MyHeroNameButton", FRAME_Chat0, "ScriptDialogButton", 0)
    call BlzFrameSetSize(FRAME_Chat3, r3, r2)
    call WUI_ThemeText(FRAME_Chat3, "Question")
    call BlzFrameSetAlpha(FRAME_Chat3,k)
    call BlzFrameSetPoint(FRAME_Chat3,FRAMEPOINT_BOTTOMLEFT,FRAME_Chat0,FRAMEPOINT_CENTER, x, y)
        set y = r1
        set x = x+ 0.1275
        set FRAME_Chat4 = BlzCreateFrameByType("GLUETEXTBUTTON", "MyHeroNameButton", FRAME_Chat0, "ScriptDialogButton", 0)
    call BlzFrameSetSize(FRAME_Chat4, r3, r2)
    call WUI_ThemeText(FRAME_Chat4, "Help")
    call BlzFrameSetAlpha(FRAME_Chat4,k)
    call BlzFrameSetPoint(FRAME_Chat4,FRAMEPOINT_BOTTOMLEFT,FRAME_Chat0,FRAMEPOINT_CENTER, x, y)
    set y = y - 0.04
    set FRAME_Chat5 = BlzCreateFrameByType("GLUETEXTBUTTON", "MyHeroNameButton", FRAME_Chat0, "ScriptDialogButton", 0)
    call BlzFrameSetSize(FRAME_Chat5, r3, r2)
    call WUI_ThemeText(FRAME_Chat5, "Cry")
    call BlzFrameSetAlpha(FRAME_Chat5,k)
    call BlzFrameSetPoint(FRAME_Chat5,FRAMEPOINT_BOTTOMLEFT,FRAME_Chat0,FRAMEPOINT_CENTER, x, y)
    set y = y - 0.04
    set FRAME_Chat6 = BlzCreateFrameByType("GLUETEXTBUTTON", "MyHeroNameButton", FRAME_Chat0, "ScriptDialogButton", 0)
    call BlzFrameSetSize(FRAME_Chat6, r3, r2)
    call WUI_ThemeText(FRAME_Chat6, "Heh")
    call BlzFrameSetAlpha(FRAME_Chat6,k)
    call BlzFrameSetPoint(FRAME_Chat6,FRAMEPOINT_BOTTOMLEFT,FRAME_Chat0,FRAMEPOINT_CENTER, x, y)
    
        call BlzTriggerRegisterFrameEvent(FrameLinkMain2, FRAME_Chat1, FRAMEEVENT_CONTROL_CLICK)
        call BlzTriggerRegisterFrameEvent(FrameLinkMain2, FRAME_Chat2, FRAMEEVENT_CONTROL_CLICK)
        call BlzTriggerRegisterFrameEvent(FrameLinkMain2, FRAME_Chat3, FRAMEEVENT_CONTROL_CLICK)
        call BlzTriggerRegisterFrameEvent(FrameLinkMain2, FRAME_Chat4, FRAMEEVENT_CONTROL_CLICK)
        call BlzTriggerRegisterFrameEvent(FrameLinkMain2, FRAME_Chat5, FRAMEEVENT_CONTROL_CLICK)        
        call BlzTriggerRegisterFrameEvent(FrameLinkMain2, FRAME_Chat6, FRAMEEVENT_CONTROL_CLICK)
    call BlzFrameSetVisible(FRAME_Chat0,false)   */
        //call WUI_ThemeTexture(FRAME_StatsMain, "UI\\Console\\ConsoleBackground.blp", 0, true)
         /* set FRAME_TEST = BlzCreateFrame("EscMenuControlBackdropTemplate", FRAME_TEST4, 0, 0)
        call BlzFrameSetAbsPoint(FRAME_TEST, FRAMEPOINT_CENTER, 0.07, 0.185)
        call BlzFrameSetSize(FRAME_TEST, 0.1, 0.019)
        set FRAME_TEST2 = BlzCreateFrameByType("STATUSBAR", "", FRAME_TEST4, "", 0)
        call BlzFrameSetSize(FRAME_TEST2, 0.1, 0.035)
        call BlzFrameSetScale(FRAME_TEST2, 0.5)
        call BlzFrameSetModel(FRAME_TEST2, "ui/feedback/XpBar/XpBarConsole.mdx", 0)
        call BlzFrameSetAbsPoint(FRAME_TEST2, FRAMEPOINT_CENTER, 0.05, 0.175)
        call WUI_FrameSetMinMaxValue(FRAME_TEST2, 0, 100)
        set Test_int = 100
        set Test_real = 11
        call WUI_FrameSetValue(FRAME_TEST2, Test_int)
        // Checkpoint 27d: BarCheck only animated the hidden FRAME_TEST demo bar
        // (and every BlzFrameSetValue runs the WOSUI bar hook) - not started.
        set FRAME_TEST3 = BlzCreateFrameByType("BACKDROP", "SS", FRAME_TEST4, "", 0)
        call BlzFrameSetAbsPoint(FRAME_TEST3, FRAMEPOINT_CENTER, 0.005, 0.18)
        call BlzFrameSetSize(FRAME_TEST3, 0.03, 0.03)
        call WUI_ThemeTexture(FRAME_TEST3, "ReplaceableTextures\\CommandButtons\\BTNHero_Tomioka_G", 0, false)
        set FRAME_TEST5 = BlzCreateFrameByType("TEXT", "MyPlayerName", FRAME_TEST4, "", 0)
        call BlzFrameSetAbsPoint(FRAME_TEST5, FRAMEPOINT_CENTER, 0.07, 0.185)
        call WUI_ThemeText(FRAME_TEST5, "|cfff4f8fc" + "1 Stack" + "|r")
        call BlzFrameSetScale(FRAME_TEST5, 0.9)
        set FRAME_TEST6 = BlzCreateFrameByType("TEXT", "MyPlayerName", FRAME_TEST4, "", 0)
        call BlzFrameSetAbsPoint(FRAME_TEST6, FRAMEPOINT_CENTER, 0.07, 0.17)
        call WUI_ThemeText(FRAME_TEST6, "|cfff4f8fc" + R2SW(Test_real, 0, 2) + "|r")
        call BlzFrameSetScale(FRAME_TEST6, 0.9) */ 
        set StatusHeroUpdateTimer = CreateTimer()
        call TimerStart(StatusHeroUpdateTimer, 1.00, true, function PlayerStatusHeroPeriodic)
        call WUI_QueueStartup(function WOS_CreateSwapUI)
    endfunction
endlibrary


//Code indented using The_Witcher's Script language Aligner
//Download the newest version and report bugs at www.hiveworkshop.com
