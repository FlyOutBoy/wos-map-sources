//===========================================================================
// WOS2 Career Statistics
//===========================================================================
library WosCareerStats initializer WCS_Init requires AAINIT, heroicon, WOSUI, GearSystems

globals
    constant integer WCS_PRIORITY_GAMES = 50 // 03.12c: games on a hero for priority pick on it (WoS_Pick_Init)
    private constant integer WCS_PLAYER_COUNT = 10
    private constant integer WCS_CATEGORY_COUNT = 6
    private constant integer WCS_HERO_SLOT_COUNT = 30
    private constant integer WCS_HERO_COLUMN_COUNT = 6
    private constant integer WCS_LAST_ITEM_COUNT = 6
    private constant integer WCS_BEST_ITEM_COUNT = 6
    private constant integer WCS_RELATION_ROW_COUNT = 4
    private constant integer WCS_RELATION_SLOT_COUNT = 5

    private constant real WCS_PANEL_X = 0.400
    private constant real WCS_PANEL_Y = 0.315
    // Checkpoint 23: the whole window is laid out 1.2x larger around its
    // centre (WCS_X / WCS_Y / WCS_S), with a readable minimum text scale.
    private constant real WCS_ZOOM = 1.20
    private constant real WCS_MIN_TEXT = 0.62
    private constant real WCS_PANEL_WIDTH = 0.350 * WCS_ZOOM
    private constant real WCS_PANEL_HEIGHT = 0.265 * WCS_ZOOM
    private constant real WCS_OPEN_SIZE = 0.022

    private constant string WCS_TEX_BLACK = WUI_PANEL_TEXTURE
    private constant string WCS_TEX_CLOSE = "Music\\Music_Close.blp"
    private constant string WCS_TEX_EMPTY = "Pick\\wos_stat"
    private constant string WCS_TEX_OPEN = "UI\\WOS\\glyph-ui.blp"

    private framehandle WCS_Main = null
    // 09.12b: window parts hang on this anchor (BOTTOMLEFT at 0, 0 = the old absolute
    // coordinates), so the whole career window slides up from the bottom menu.
    private framehandle WCS_Anchor = null
    private framehandle WCS_OpenButton = null
    private framehandle WCS_OpenIcon = null
    private framehandle WCS_UIVisitBadge = null
    private framehandle WCS_UIUnlockBadge = null
    private framehandle WCS_StylesBadge = null
    private framehandle WCS_StylesButton = null
    private framehandle WCS_StylesPage = null
    private framehandle array WCS_ThemeButton
    private framehandle array WCS_ThemeStatus
    private trigger WCS_ThemeTrigger = null
    private framehandle WCS_CloseButton = null
    private framehandle WCS_CloseIcon = null
    private framehandle WCS_HomeButton = null
    private framehandle WCS_HeroesButton = null
    private framehandle WCS_Title = null
    private framehandle WCS_HomePage = null
    private framehandle WCS_HeroesPage = null
    private framehandle WCS_DetailPage = null

    private framehandle WCS_HomeOverall = null
    private framehandle WCS_HomeHero = null
    // Career window layout (2026-10-19): label / value columns, hero icon cards,
    // a most-played strip and short fixed-size tooltips (no per-character sizing).
    private constant integer WCS_TOP_HERO_COUNT = 6
    private constant integer WCS_TOP_HERO_SCAN = 64
    private constant string WCS_LABEL = "|cffc9b98a"
    private constant string WCS_MUTED = "|cff8a96a3"
    private framehandle WCS_HomeSource = null
    private framehandle WCS_HomeOverallLabels = null
    private framehandle WCS_HomeHeroIconFrame = null
    private framehandle WCS_HomeHeroName = null
    private framehandle WCS_HomeHeroLabels = null
    private framehandle WCS_HomeHeroValues = null
    private framehandle WCS_HomeTopEmpty = null
    // Rank by finished games (the profile counter only grows at the end of a match).
    private framehandle WCS_RankText = null
    private framehandle WCS_RankNext = null
    private framehandle WCS_RankBack = null
    private framehandle WCS_RankFill = null
    private constant real WCS_RANK_BAR_WIDTH = 0.300
    private constant real WCS_LEVEL_BAR_WIDTH = 0.236
    // Blend textures rank-fill-<rank>-<step>.tga (BlzFrameSetVertexColor does not tint BACKDROPs).
    private constant string WCS_TEX_RANK_FILL = "UI\\WOS\\rank-fill-0-0.blp"
    private constant string WCS_TEX_RANK_GOLD = "UI\\WOS\\rank-gold.blp"
    private framehandle WCS_LevelText = null
    private framehandle WCS_LevelBack = null
    private framehandle WCS_LevelFill = null
    private constant integer WCS_RANK_MAX = 5
    private framehandle WCS_RankSensor = null
    private framehandle WCS_RankTooltip = null
    private framehandle WCS_RankTooltipText = null
    private framehandle array WCS_TopHeroButton
    private framehandle array WCS_TopHeroIcon
    private framehandle array WCS_TopHeroText
    private framehandle array WCS_TopHeroTooltip
    private framehandle array WCS_TopHeroTooltipText
    private integer array WCS_TopHeroId
    private integer array WCS_TopHeroGames
    private framehandle WCS_DetailSubtitle = null
    private framehandle array WCS_DetailCardLabels
    private framehandle array WCS_DetailCardValues
    private framehandle array WCS_RelationEmpty
    private framehandle WCS_LastItemsEmpty = null
    private framehandle WCS_BestItemsEmpty = null

    private framehandle array WCS_CategoryButton
    private framehandle array WCS_CategoryIcon
    private framehandle array WCS_CategoryTooltip
    private framehandle array WCS_HeroButton
    private framehandle array WCS_HeroIcon
    private framehandle array WCS_HeroName
    private framehandle array WCS_HeroStatBack
    private framehandle array WCS_HeroStat
    private framehandle array WCS_HeroTooltip
    private framehandle array WCS_HeroTooltipText
    private integer array WCS_VisibleHeroId

    private framehandle WCS_DetailHeroIcon = null
    private framehandle WCS_DetailHeroName = null
    private framehandle WCS_DetailPersonal = null
    private framehandle WCS_DetailAverage = null
    private framehandle WCS_DetailBest = null
    private framehandle WCS_DetailLastTitle = null
    private framehandle WCS_DetailBestItemsTitle = null
    private framehandle array WCS_LastItemButton
    private framehandle array WCS_LastItemIcon
    private framehandle array WCS_LastItemText
    private framehandle array WCS_LastItemTooltip
    private framehandle array WCS_LastItemTooltipText
    private framehandle array WCS_BestItemButton
    private framehandle array WCS_BestItemIcon
    private framehandle array WCS_BestItemText
    private framehandle array WCS_BestItemTooltip
    private framehandle array WCS_BestItemTooltipText
    private framehandle array WCS_RelationTitle
    private framehandle array WCS_RelationButton
    private framehandle array WCS_RelationIcon
    private framehandle array WCS_RelationTooltip
    private framehandle array WCS_RelationTooltipText
    private framehandle array WCS_RelationText

    private trigger WCS_OpenTrigger = null
    private trigger WCS_CloseTrigger = null
    private trigger WCS_HomeTrigger = null
    private trigger WCS_HeroesTrigger = null
    private trigger WCS_CategoryTrigger = null
    private trigger WCS_HeroTrigger = null
    private trigger WCS_HotkeyTrigger = null
    private timer WCS_CatalogTimer = null

    // Hero_ID0..5 are a live pick pool: ReloadAfterPick/ban code replaces a
    // taken hero with 12. Career UI needs the original immutable catalogue.
    private integer array WCS_CatalogHeroId
    private boolean WCS_CatalogReady = false
    // heroId -> category + 1 once the catalogue is frozen (was a 6x30 scan per lookup;
    // the OTHER page repeated it per slot and per recorded hero and hit the op limit).
    private hashtable WCS_CategoryTable = InitHashtable()
    private integer array WCS_ExtraList
    private integer array WCS_Page
    private integer array WCS_Category
    private integer array WCS_DetailHeroId
    // Эти значения намеренно могут различаться между клиентами. Они читаются
    // только локальным UI и никогда не участвуют в игровой логике.
    private framehandle WCS_LastCreatedTooltip = null

    // 09.12e: ACHIEVEMENTS tab, scrollable STYLES (themes + cosmetics), unlock toast.
    private constant integer WCS_ACH_COUNT = 2
    private constant string WCS_SYNC_PREFIX = "WOSCOS"
    private constant string WCS_TEX_ACH_FILL = "war3mapImported\\wos_ach_fill.blp"
    private constant string WCS_TEX_ACH_DONE = "war3mapImported\\wos_ach_fill_done.blp"
    private constant real WCS_VIEW_TOP = 0.414
    private constant real WCS_VIEW_BOTTOM = 0.190
    private constant real WCS_SCROLL_STEP = 0.033
    private constant integer WCS_TOAST_IN = 8
    // 09.12f: 0.5 s shorter on screen (5.5 s in all).
    private constant integer WCS_TOAST_HOLD = 118
    private constant integer WCS_TOAST_OUT = 12
    private framehandle WCS_AchButton = null
    private framehandle WCS_AchPage = null
    private framehandle array WCS_AchFill
    private framehandle array WCS_AchProgress
    private framehandle array WCS_AchState
    private framehandle WCS_StyleScroll = null
    private framehandle WCS_StyleWheel = null
    // 09.12f: draggable gold slider (value = steps left to the bottom; top = max).
    private framehandle WCS_StyleSlider = null
    private trigger WCS_SliderTrigger = null
    private integer WCS_StyleSteps = 0
    private integer WCS_StyleStep = 0 // local
    private integer WCS_StyleEcho = 0 // local
    private framehandle WCS_StyleHint = null
    private framehandle array WCS_StyleGroup
    private real array WCS_StyleGroupLow
    private real array WCS_StyleGroupHigh
    private integer WCS_StyleGroupCount = 0
    private real WCS_StyleScrollMax = 0.0
    private framehandle array WCS_CosButton
    private framehandle array WCS_CosLock
    private framehandle array WCS_CosEdge
    private framehandle array WCS_CosMark
    private framehandle array WCS_CosTip
    private framehandle array WCS_CosTipBox
    private trigger WCS_CosTrigger = null
    private trigger WCS_WheelTrigger = null
    private framehandle WCS_Toast = null
    private framehandle WCS_ToastIcon = null
    private framehandle WCS_ToastTitle = null
    private framehandle WCS_ToastReward = null
    private timer WCS_ToastTimer = null
    private boolean WCS_ToastRunning = false
    private integer WCS_ToastTick = 0
    private integer WCS_ToastEnd = 0
    private integer array WCS_ToastFrom
    private boolean array WCS_ToastOn
endglobals

private function WCS_CategoryName takes integer category returns string
    if category == 1 then
        return "GACHA"
    elseif category == 2 then
        return "BLEACH"
    elseif category == 3 then
        return "FAIRY TAIL"
    elseif category == 4 then
        return "ONE PIECE"
    elseif category == 5 then
        return "JUJUTSU KAISEN"
    endif
    return "OTHER"
endfunction

private function WCS_CategoryTexture takes integer category returns string
    if category == 1 then
        return "UI\\WOS\\pick-logo-gacha.blp"
    elseif category == 2 then
        return "UI\\WOS\\pick-logo-bleach.blp"
    elseif category == 3 then
        return "UI\\WOS\\pick-logo-fairytail.blp"
    elseif category == 4 then
        return "UI\\WOS\\pick-logo-onepiece.blp"
    elseif category == 5 then
        return "UI\\WOS\\pick-logo-jujutsu.blp"
    endif
    return "UI\\WOS\\pick-logo-other.blp"
endfunction

private function WCS_X takes real x returns real
    return WCS_PANEL_X + (x - WCS_PANEL_X) * WCS_ZOOM
endfunction

private function WCS_Y takes real y returns real
    return WCS_PANEL_Y + (y - WCS_PANEL_Y) * WCS_ZOOM
endfunction

private function WCS_S takes real value returns real
    return value * WCS_ZOOM
endfunction

private function WCS_Percent takes integer wins, integer games returns string
    if games <= 0 then
        return "N/A"
    endif
    return I2S(wins*100/games) + "%"
endfunction

// Винрейт героя: за текущий сезон WOS App (если в нём есть игры), иначе за всё время.
private function WCS_HeroRate takes player viewer, integer heroId, integer wins, integer games returns string
    local integer seasonGames = SaveSystem_GetHeroSeasonGames(viewer, heroId)
    if seasonGames > 0 then
        return WCS_Percent(SaveSystem_GetHeroSeasonWins(viewer, heroId), seasonGames)
    endif
    return WCS_Percent(wins, games)
endfunction

// Средний винрейт по сезонам с 5+ играми на герое.
private function WCS_HeroAverage takes player viewer, integer heroId returns string
    local integer value = SaveSystem_GetHeroSeasonAvgWr100(viewer, heroId)
    if value < 0 then
        return "N/A"
    endif
    return I2S((value + 50)/100) + "%"
endfunction

// Строки подсказки: всё время + сезон + средний по сезонам.
// 03.12c: 50+ games on a hero unlock priority pick on it.
private function WCS_PriorityLine takes integer games returns string
    if games >= WCS_PRIORITY_GAMES then
        return "|cff76d7a8Priority pick: unlocked|r (" + I2S(WCS_PRIORITY_GAMES) + "+ games)"
    endif
    return "|cffc8c8c8Priority pick: " + I2S(WCS_PRIORITY_GAMES - games) + " more games (at " + I2S(WCS_PRIORITY_GAMES) + ")|r"
endfunction

private function WCS_HeroRateLines takes player viewer, integer heroId, integer wins, integer games returns string
    local string result = "Games: " + I2S(games) + "   Wins: " + I2S(wins) + "\nAll time: " + WCS_Percent(wins, games)
    if SaveSystem_HasHeroSeason(viewer, heroId) then
        set result = result + "\nSeason: " + WCS_Percent(SaveSystem_GetHeroSeasonWins(viewer, heroId), SaveSystem_GetHeroSeasonGames(viewer, heroId)) + " (" + I2S(SaveSystem_GetHeroSeasonGames(viewer, heroId)) + " games)\nSeasons average: " + WCS_HeroAverage(viewer, heroId)
    endif
    return result // OFF-0312d VET50: + "\n" + WCS_PriorityLine(games)
endfunction

private function WCS_Decimal100 takes integer value returns string
    local integer whole = value/100
    local integer fraction = ModuloInteger(value, 100)
    if fraction < 0 then
        set fraction = -fraction
    endif
    if fraction < 10 then
        return I2S(whole) + ".0" + I2S(fraction)
    endif
    return I2S(whole) + "." + I2S(fraction)
endfunction

private function WCS_CreateText takes framehandle parent, real x, real y, real width, real height, real scale, textaligntype horizontal, string value, integer context returns framehandle
    local framehandle result = BlzCreateFrameByType("TEXT", "WcsText", parent, "", context)
    local real shown = RMaxBJ(scale * WCS_ZOOM, WCS_MIN_TEXT)
    // 09.12c: scale-aware anchor point (offsets of a scaled frame are scaled too).
    call WUI_AnchoredSetScale(result, shown)
    call WUI_AnchoredAt(result, WCS_Anchor, WCS_X(x), WCS_Y(y))
    // Scale shrinks the box too: keep the zoomed on-screen box size.
    call BlzFrameSetSize(result, WCS_S(width) * scale / shown, WCS_S(height) * scale / shown)
    call BlzFrameSetTextAlignment(result, TEXT_JUSTIFY_MIDDLE, horizontal)
    call WUI_ThemeText(result, value)
    return result
endfunction

private function WCS_CreateBackdrop takes framehandle parent, real x, real y, real width, real height, integer alpha, integer context returns framehandle
    local framehandle result = BlzCreateFrameByType("BACKDROP", "WcsBackdrop", parent, "", context)
    call BlzFrameSetPoint(result, FRAMEPOINT_CENTER, WCS_Anchor, FRAMEPOINT_BOTTOMLEFT, WCS_X(x), WCS_Y(y))
    call BlzFrameSetSize(result, WCS_S(width), WCS_S(height))
    call WUI_ThemeTexture(result, WCS_TEX_BLACK, 0, true)
    call BlzFrameSetAlpha(result, alpha)
    return result
endfunction

private function WCS_CreateIconButton takes framehandle parent, real x, real y, real size, integer context returns framehandle
    local framehandle result = BlzCreateFrameByType("BUTTON", "WcsIconButton", parent, "WOSIconButtonTemplate", context)
    call BlzFrameSetPoint(result, FRAMEPOINT_CENTER, WCS_Anchor, FRAMEPOINT_BOTTOMLEFT, WCS_X(x), WCS_Y(y))
    call BlzFrameSetSize(result, WCS_S(size), WCS_S(size))
    return result
endfunction

private function WCS_CreateIcon takes framehandle buttonFrame, string texture, integer context returns framehandle
    local framehandle result = BlzCreateFrameByType("BACKDROP", "WcsIcon", buttonFrame, "", context)
    call BlzFrameSetAllPoints(result, buttonFrame)
    call WUI_ThemeTexture(result, texture, 0, true)
    return result
endfunction

// Same gold text button as Hide UI / Shop Key.
private function WCS_CreateTextButton takes framehandle parent, real x, real y, real width, real height, string value, integer context returns framehandle
    local framehandle buttonFrame = WUI_TextButton("WcsTextButton", parent, value, WCS_S(width), WCS_S(height) * 0.80)
    call BlzFrameClearAllPoints(buttonFrame)
    call BlzFrameSetPoint(buttonFrame, FRAMEPOINT_CENTER, WCS_Anchor, FRAMEPOINT_BOTTOMLEFT, WCS_X(x), WCS_Y(y))
    call BlzFrameSetSize(buttonFrame, WCS_S(width), WCS_S(height) * 0.80)
    call WUI_SetButtonTextScale(buttonFrame, 0.86)
    return buttonFrame
endfunction

// Card: dark fill + gold header line text; returns nothing (frames are static).
private function WCS_CreateCard takes framehandle parent, real x, real y, real width, real height, string title, integer context returns nothing
    local framehandle header
    set header = WCS_CreateBackdrop(parent, x, y, width, height, 165, context)
    set header = WCS_CreateBackdrop(parent, x, y + height*0.5 - 0.0075, width - 0.004, 0.013, 230, context + 1)
    call WUI_ThemeTexture(header, WUI_FILL_NORMAL, 0, true)
    set header = WCS_CreateText(parent, x, y + height*0.5 - 0.0075, width - 0.006, 0.012, 0.56, TEXT_JUSTIFY_CENTER, "|cffffd36b" + title + "|r", context + 2)
    set header = null
endfunction

private function WCS_GetLiveHeroId takes integer category, integer slot returns integer
    if category == 1 then
        return Hero_ID0[slot]
    elseif category == 2 then
        return Hero_ID1[slot]
    elseif category == 3 then
        return Hero_ID2[slot]
    elseif category == 4 then
        return Hero_ID3[slot]
    elseif category == 5 then
        return Hero_ID4[slot]
    elseif category == 6 then
        return Hero_ID5[slot]
    endif
    return 0
endfunction

private function WCS_GetHeroId takes integer category, integer slot returns integer
    if category < 1 or category > WCS_CATEGORY_COUNT or slot < 0 or slot >= WCS_HERO_SLOT_COUNT then
        return 0
    endif
    if WCS_CatalogReady then
        return WCS_CatalogHeroId[(category - 1)*WCS_HERO_SLOT_COUNT + slot]
    endif
    return WCS_GetLiveHeroId(category, slot)
endfunction

private function WCS_CaptureHeroCatalog takes nothing returns boolean
    local integer category = 1
    local integer slot
    local integer heroId
    local integer heroCount = 0
    local boolean alreadyMutated = false
    if WCS_CatalogReady then
        return true
    endif

    // Hero IDs are filled by MyHeroIdInit about one second after map start.
    // Never freeze an empty or already modified (12) pick pool.
    loop
        exitwhen category > WCS_CATEGORY_COUNT
        set slot = 0
        loop
            exitwhen slot >= WCS_HERO_SLOT_COUNT
            set heroId = WCS_GetLiveHeroId(category, slot)
            if heroId == 12 then
                set alreadyMutated = true
            elseif heroId != 0 then
                set heroCount = heroCount + 1
            endif
            set slot = slot + 1
        endloop
        set category = category + 1
    endloop
    if heroCount == 0 or alreadyMutated then
        return false
    endif

    set category = 1
    loop
        exitwhen category > WCS_CATEGORY_COUNT
        set slot = 0
        loop
            exitwhen slot >= WCS_HERO_SLOT_COUNT
            set heroId = WCS_GetLiveHeroId(category, slot)
            set WCS_CatalogHeroId[(category - 1)*WCS_HERO_SLOT_COUNT + slot] = heroId
            if heroId != 0 and heroId != 12 and not HaveSavedInteger(WCS_CategoryTable, heroId, 0) then
                call SaveInteger(WCS_CategoryTable, heroId, 0, category + 1)
            endif
            set slot = slot + 1
        endloop
        set category = category + 1
    endloop
    set WCS_CatalogReady = true
    return true
endfunction

private function WCS_CatalogTick takes nothing returns nothing
    local timer catalogTimer = GetExpiredTimer()
    if WCS_CaptureHeroCatalog() then
        call PauseTimer(catalogTimer)
        call DestroyTimer(catalogTimer)
        set WCS_CatalogTimer = null
    endif
    set catalogTimer = null
endfunction

private function WCS_FindHeroCategory takes integer heroId returns integer
    local integer category = 1
    local integer slot
    if heroId == 0 or heroId == 12 then
        return 0
    endif
    if WCS_CatalogReady then
        return IMaxBJ(0, LoadInteger(WCS_CategoryTable, heroId, 0) - 1)
    endif
    loop
        exitwhen category > WCS_CATEGORY_COUNT
        set slot = 0
        loop
            exitwhen slot >= WCS_HERO_SLOT_COUNT
            if WCS_GetHeroId(category, slot) == heroId then
                return category
            endif
            set slot = slot + 1
        endloop
        set category = category + 1
    endloop
    return 0
endfunction

private function WCS_GetExtraHeroId takes player viewer, integer rank, integer excludedHeroId returns integer
    local integer recordRank = 1
    local integer found = 0
    local integer heroId
    loop
        set heroId = SaveSystem_GetRecordedHeroId(viewer, recordRank)
        exitwhen heroId == 0
        if heroId != 12 and heroId != excludedHeroId and WCS_FindHeroCategory(heroId) == 0 then
            set found = found + 1
            if found == rank then
                return heroId
            endif
        endif
        set recordRank = recordRank + 1
    endloop
    return 0
endfunction

private function WCS_CreateTooltip takes framehandle owner, real width, real height, integer context returns framehandle
    // Checkpoint 23: shared tooltip box with a drawn gold edge.
    // Wider frame around the text: the gold edge no longer touches the letters.
    local framehandle tooltip = WUI_TooltipBox(WUI_GetRoot(), width + 0.018, height + 0.012)
    local framehandle label = BlzCreateFrameByType("TEXT", "WcsTooltipText", tooltip, "", context)
    call BlzFrameSetPoint(tooltip, FRAMEPOINT_BOTTOM, owner, FRAMEPOINT_TOP, 0.0, 0.003)
    call BlzFrameSetLevel(tooltip, 90)
    call BlzFrameSetPoint(label, FRAMEPOINT_TOPLEFT, tooltip, FRAMEPOINT_TOPLEFT, 0.011, -0.008)
    call BlzFrameSetPoint(label, FRAMEPOINT_BOTTOMRIGHT, tooltip, FRAMEPOINT_BOTTOMRIGHT, -0.011, 0.008)
    call BlzFrameSetTextAlignment(label, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
    call BlzFrameSetScale(label, 0.85)
    call BlzFrameSetEnable(label, false)
    call WUI_ThemeText(label, "")
    call BlzFrameSetVisible(tooltip, false)
    call BlzFrameSetTooltip(owner, tooltip)
    call WUI_RegisterCareerTip(tooltip)
    set WCS_LastCreatedTooltip = tooltip
    set tooltip = null
    return label
endfunction

private function WCS_HideTooltips takes integer pid returns nothing
    local integer index = 0
    if pid < 0 or pid >= WCS_PLAYER_COUNT or GetLocalPlayer() != Player(pid) then
        return
    endif
    loop
        exitwhen index >= WCS_CATEGORY_COUNT
        if WCS_CategoryTooltip[index] != null then
            call BlzFrameSetVisible(WCS_CategoryTooltip[index], false)
        endif
        set index = index + 1
    endloop
    set index = 0
    loop
        exitwhen index >= WCS_HERO_SLOT_COUNT
        if WCS_HeroTooltip[index] != null then
            call BlzFrameSetVisible(WCS_HeroTooltip[index], false)
        endif
        set index = index + 1
    endloop
    set index = 0
    loop
        exitwhen index >= WCS_LAST_ITEM_COUNT
        if WCS_LastItemTooltip[index] != null then
            call BlzFrameSetVisible(WCS_LastItemTooltip[index], false)
        endif
        set index = index + 1
    endloop
    set index = 0
    loop
        exitwhen index >= WCS_BEST_ITEM_COUNT
        if WCS_BestItemTooltip[index] != null then
            call BlzFrameSetVisible(WCS_BestItemTooltip[index], false)
        endif
        set index = index + 1
    endloop
    set index = 0
    loop
        exitwhen index >= WCS_RELATION_ROW_COUNT*WCS_RELATION_SLOT_COUNT
        if WCS_RelationTooltip[index] != null then
            call BlzFrameSetVisible(WCS_RelationTooltip[index], false)
        endif
        set index = index + 1
    endloop
    if WCS_RankTooltip != null then
        call BlzFrameSetVisible(WCS_RankTooltip, false)
    endif
    set index = 0
    loop
        exitwhen index >= WOS_COS_COUNT
        if WCS_CosTipBox[index] != null then
            call BlzFrameSetVisible(WCS_CosTipBox[index], false)
        endif
        set index = index + 1
    endloop
    set index = 0
    loop
        exitwhen index >= WCS_TOP_HERO_COUNT
        if WCS_TopHeroTooltip[index] != null then
            call BlzFrameSetVisible(WCS_TopHeroTooltip[index], false)
        endif
        set index = index + 1
    endloop
endfunction

private function WCS_SetPage takes integer pid, integer page returns nothing
    if pid < 0 or pid >= WCS_PLAYER_COUNT or GetLocalPlayer() != Player(pid) then
        return
    endif
    if page < 0 or page > 4 then
        set page = 0
    endif
    set WCS_Page[pid] = page
    call WCS_HideTooltips(pid)
    call BlzFrameSetVisible(WCS_HomePage, page == 0)
    call BlzFrameSetVisible(WCS_HeroesPage, page == 1)
    call BlzFrameSetVisible(WCS_DetailPage, page == 2)
    call BlzFrameSetVisible(WCS_StylesPage, page == 3)
    if WCS_AchPage != null then
        call BlzFrameSetVisible(WCS_AchPage, page == 4)
    endif
endfunction

// Rank ladder by finished games (index 0..WCS_RANK_MAX); 1000 games = top rank.
private function WCS_RankFloor takes integer rank returns integer
    if rank <= 0 then
        return 0
    elseif rank == 1 then
        return 50
    elseif rank == 2 then
        return 100
    elseif rank == 3 then
        return 250
    elseif rank == 4 then
        return 500
    endif
    return 1000
endfunction

// Rank colour stops (smooth blend between them on the status bar).
private function WCS_RankRed takes integer rank returns integer
    if rank <= 0 then
        return 86
    elseif rank == 1 then
        return 255
    elseif rank == 2 then
        return 72
    elseif rank == 3 then
        return 176
    elseif rank == 4 then
        return 255
    endif
    return 255
endfunction

private function WCS_RankGreen takes integer rank returns integer
    if rank <= 0 then
        return 214
    elseif rank == 1 then
        return 150
    elseif rank == 2 then
        return 168
    elseif rank == 3 then
        return 96
    elseif rank == 4 then
        return 82
    endif
    return 206
endfunction

private function WCS_RankBlue takes integer rank returns integer
    if rank <= 0 then
        return 92
    elseif rank == 1 then
        return 40
    elseif rank == 2 then
        return 255
    elseif rank == 3 then
        return 255
    elseif rank == 4 then
        return 82
    endif
    return 74
endfunction

private function WCS_RankName takes integer rank returns string
    if rank <= 0 then
        return "|cff56d65cNOOB|r"
    elseif rank == 1 then
        return "|cffff9628NORMAL|r"
    elseif rank == 2 then
        return "|cff48a8ffADVANCED|r"
    elseif rank == 3 then
        return "|cffb060ffEXPERT|r"
    elseif rank == 4 then
        return "|cffff5252MASTER|r"
    endif
    return "|cffffce4aSOUL KING|r"
endfunction

private function WCS_RankOf takes integer games returns integer
    local integer rank = 0
    loop
        exitwhen rank >= WCS_RANK_MAX or games < WCS_RankFloor(rank + 1)
        set rank = rank + 1
    endloop
    return rank
endfunction

// Local: status bar (the whole ladder, colour blends rank to rank), level bar
// (games inside the current rank) and the ladder tooltip.
private function WCS_UpdateRank takes integer games returns nothing
    local integer rank = WCS_RankOf(games)
    local integer low = WCS_RankFloor(rank)
    local integer high = WCS_RankFloor(rank + 1)
    local integer step = WCS_RANK_MAX
    local real part = 1.0
    local real status
    local integer red
    local integer green
    local integer blue
    local string ladder = ""
    if rank < WCS_RANK_MAX and high > low then
        set part = I2R(games - low) / I2R(high - low)
    endif
    if part < 0.0 then
        set part = 0.0
    elseif part > 1.0 then
        set part = 1.0
    endif
    // Equal segment per rank on the status bar.
    set status = (I2R(rank) + part) / I2R(WCS_RANK_MAX)
    if rank >= WCS_RANK_MAX then
        set status = 1.0
    endif
    call WUI_ThemeText(WCS_RankText, "|cffffffffSTATUS|r   " + WCS_RankName(rank))
    call WUI_ThemeText(WCS_RankNext, "")
    if rank >= WCS_RANK_MAX then
        call WUI_ThemeTexture(WCS_RankFill, WCS_TEX_RANK_GOLD, 0, true)
        call WUI_ThemeTexture(WCS_LevelFill, WCS_TEX_RANK_GOLD, 0, true)
    else
        // Status colour blends toward the next rank (10 steps per rank).
        set red = R2I(part * 9.0 + 0.5)
        call WUI_ThemeTexture(WCS_RankFill, "UI\\WOS\\rank-fill-" + I2S(rank) + "-" + I2S(red) + ".blp", 0, true)
        call WUI_ThemeTexture(WCS_LevelFill, "UI\\WOS\\rank-fill-" + I2S(rank) + "-0.blp", 0, true)
    endif
    call BlzFrameSetVisible(WCS_RankFill, status > 0.001)
    call BlzFrameSetSize(WCS_RankFill, RMaxBJ(0.001, WCS_S(WCS_RANK_BAR_WIDTH) * status), WCS_S(0.012))
    // Level = finished games out of the next rank threshold.
    if rank < WCS_RANK_MAX then
        call WUI_ThemeText(WCS_LevelText, "|cffffffffLEVEL  " + I2S(games) + " / " + I2S(high) + "|r")
    else
        call WUI_ThemeText(WCS_LevelText, "|cffffffffLEVEL  " + I2S(games) + "  MAX|r")
    endif
    call BlzFrameSetVisible(WCS_LevelFill, part > 0.001)
    call BlzFrameSetSize(WCS_LevelFill, RMaxBJ(0.001, WCS_S(WCS_LEVEL_BAR_WIDTH) * part), WCS_S(0.009))
    // Ladder, top rank first; the current one is marked.
    loop
        exitwhen step < 0
        if step == rank then
            set ladder = ladder + "|cffffffff>  |r" + WCS_RankName(step) + "   |cffffffff" + I2S(WCS_RankFloor(step)) + "+ games|r"
        else
            set ladder = ladder + "    " + WCS_RankName(step) + "   " + WCS_MUTED + I2S(WCS_RankFloor(step)) + "+ games|r"
        endif
        if step > 0 then
            set ladder = ladder + "\n"
        endif
        set step = step - 1
    endloop
    if rank < WCS_RANK_MAX then
        set ladder = ladder + "\n\n" + WCS_MUTED + "Next: |r" + WCS_RankName(rank + 1) + WCS_MUTED + " in " + I2S(high - games) + " games|r"
    endif
    call WUI_ThemeText(WCS_RankTooltipText, "|cffffd36bRANK LADDER|r\n" + WCS_MUTED + "Finished games, counted at match end.|r\n\n" + ladder)
endfunction

// Local: up to WCS_TOP_HERO_COUNT recorded heroes with the most games.
private function WCS_FillTopHeroes takes player viewer returns integer
    local integer rank = 1
    local integer count = 0
    local integer heroId
    local integer games
    local integer index
    loop
        exitwhen rank > WCS_TOP_HERO_SCAN
        set heroId = SaveSystem_GetRecordedHeroId(viewer, rank)
        exitwhen heroId == 0
        if heroId != 12 then
            set games = SaveSystem_GetHeroGames(viewer, heroId)
            if games > 0 then
                // Insertion into the short sorted list.
                set index = count
                if count < WCS_TOP_HERO_COUNT then
                    set count = count + 1
                elseif games <= WCS_TopHeroGames[WCS_TOP_HERO_COUNT - 1] then
                    set index = -1
                else
                    set index = WCS_TOP_HERO_COUNT - 1
                endif
                loop
                    exitwhen index <= 0 or WCS_TopHeroGames[index - 1] >= games
                    set WCS_TopHeroGames[index] = WCS_TopHeroGames[index - 1]
                    set WCS_TopHeroId[index] = WCS_TopHeroId[index - 1]
                    set index = index - 1
                endloop
                if index >= 0 then
                    set WCS_TopHeroGames[index] = games
                    set WCS_TopHeroId[index] = heroId
                endif
            endif
        endif
        set rank = rank + 1
    endloop
    return count
endfunction

private function WCS_UpdateHome takes integer pid returns nothing
    local player viewer = null
    local integer games
    local integer wins
    local integer heroId = 0
    local integer heroGames
    local integer heroWins
    local integer count
    local integer slot = 0
    if pid < 0 or pid >= WCS_PLAYER_COUNT or GetLocalPlayer() != Player(pid) then
        return
    endif
    set viewer = Player(pid)
    set games = SaveSystem_GetGamesPlayed(viewer)
    set wins = SaveSystem_GetGamesWon(viewer)
    if Hero[pid] != null then
        set heroId = GetUnitTypeId(Hero[pid])
    endif
    call WCS_UpdateRank(games)
    if SaveSystem_GetSeasonName() != "" then
        call WUI_ThemeText(WCS_HomeSource, WCS_MUTED + "Source: " + SaveSystem_CareerSource() + "|r   |cffffd36b" + SaveSystem_GetSeasonName() + "|r")
    else
        call WUI_ThemeText(WCS_HomeSource, WCS_MUTED + "Source: " + SaveSystem_CareerSource() + "|r")
    endif
    call WUI_ThemeText(WCS_HomeOverallLabels, WCS_LABEL + "Games\nWins\nLosses\nWin rate\nLocal games\nLocal win rate\nKilled by the train|r")
    call WUI_ThemeText(WCS_HomeOverall, "|cffffffff" + I2S(games) + "|r\n|cff76d7a8" + I2S(wins) + "|r\n|cffff7777" + I2S(games - wins) + "|r\n|cffffd36b" + WCS_Percent(wins, games) + "|r\n|cffffffff" + I2S(SaveSystem_GetLocalGames()) + "|r\n|cffffffff" + WCS_Percent(SaveSystem_GetLocalWins(), SaveSystem_GetLocalGames()) + "|r\n|cffff9a5a" + I2S(SaveSystem_GetCareerTrainDeaths()) + "|r")
    if SaveSystem_IsLocalLoadFailed() and not SaveSystem_HasAppProfile() then
        call WUI_ThemeText(WCS_HomeOverallLabels, "")
        call WUI_ThemeText(WCS_HomeOverall, "")
        call WUI_ThemeText(WCS_HomeSource, "|cffff7777Profile unavailable - saved progress kept.|r")
    endif
    if heroId == 0 then
        call BlzFrameSetVisible(WCS_HomeHeroIconFrame, false)
        call WUI_ThemeText(WCS_HomeHeroName, "")
        call WUI_ThemeText(WCS_HomeHeroLabels, "")
        call WUI_ThemeText(WCS_HomeHeroValues, "")
        call WUI_ThemeText(WCS_HomeHero, WCS_MUTED + "No hero selected yet.|r")
    else
        set heroGames = SaveSystem_GetHeroGames(viewer, heroId)
        set heroWins = SaveSystem_GetHeroWins(viewer, heroId)
        call BlzFrameSetVisible(WCS_HomeHeroIconFrame, true)
        call WUI_ThemeTexture(WCS_HomeHeroIconFrame, BlzGetAbilityIcon(heroId), 0, false)
        call WUI_ThemeText(WCS_HomeHeroName, "|cffffffff" + GetObjectName(heroId) + "|r")
        call WUI_ThemeText(WCS_HomeHero, "")
        call WUI_ThemeText(WCS_HomeHeroLabels, WCS_LABEL + "Games\nWins\nSeason win rate\nSeasons average|r")
        call WUI_ThemeText(WCS_HomeHeroValues, "|cffffffff" + I2S(heroGames) + "|r\n|cff76d7a8" + I2S(heroWins) + "|r\n|cffffd36b" + WCS_HeroRate(viewer, heroId, heroWins, heroGames) + "|r\n|cffffffff" + WCS_HeroAverage(viewer, heroId) + "|r")
    endif
    set count = WCS_FillTopHeroes(viewer)
    call BlzFrameSetVisible(WCS_HomeTopEmpty, count == 0)
    loop
        exitwhen slot >= WCS_TOP_HERO_COUNT
        if slot < count then
            set heroId = WCS_TopHeroId[slot]
            set heroGames = WCS_TopHeroGames[slot]
            set heroWins = SaveSystem_GetHeroWins(viewer, heroId)
            call BlzFrameSetVisible(WCS_TopHeroButton[slot], true)
            call WUI_ThemeTexture(WCS_TopHeroIcon[slot], BlzGetAbilityIcon(heroId), 0, false)
            call WUI_ThemeText(WCS_TopHeroText[slot], "|cffffffff" + I2S(heroGames) + "|r " + WCS_LABEL + WCS_HeroRate(viewer, heroId, heroWins, heroGames) + "|r")
            call WUI_ThemeText(WCS_TopHeroTooltipText[slot], "|cffffd36b" + GetObjectName(heroId) + "|r\n" + WCS_HeroRateLines(viewer, heroId, heroWins, heroGames))
        else
            call BlzFrameSetVisible(WCS_TopHeroButton[slot], false)
            call WUI_ThemeText(WCS_TopHeroText[slot], "")
        endif
        set slot = slot + 1
    endloop
    set viewer = null
endfunction

private function WCS_UpdateHeroes takes integer pid returns nothing
    local player viewer = null
    local integer slot = 0
    local integer heroId
    local integer currentHeroId = 0
    local integer extraRank = 1
    local integer extraCount = 0
    local integer extraNext = 0
    local integer games
    local integer wins
    local boolean currentExtraPlaced = false
    if pid < 0 or pid >= WCS_PLAYER_COUNT or GetLocalPlayer() != Player(pid) then
        return
    endif
   set viewer = Player(pid)
    if Hero[pid] != null then
        set currentHeroId = GetUnitTypeId(Hero[pid])
    endif
    call WUI_ThemeText(WCS_Title, "|cffffd36bHEROES / " + WCS_CategoryName(WCS_Category[pid]) + "|r")
    // OTHER: recorded heroes outside the catalogue, collected in one pass.
    if WCS_Category[pid] == 6 then
        loop
            exitwhen extraRank > 64 or extraCount >= WCS_HERO_SLOT_COUNT
            set heroId = SaveSystem_GetRecordedHeroId(viewer, extraRank)
            exitwhen heroId == 0
            if heroId != 12 and heroId != currentHeroId and WCS_FindHeroCategory(heroId) == 0 then
                set WCS_ExtraList[extraCount] = heroId
                set extraCount = extraCount + 1
            endif
            set extraRank = extraRank + 1
        endloop
    endif
    loop
        exitwhen slot >= WCS_HERO_SLOT_COUNT
        set heroId = WCS_GetHeroId(WCS_Category[pid], slot)
        if heroId == 12 then
            set heroId = 0
        endif
        // Герои, которых нет в статических Hero_ID0..5, не теряются:
        // текущий и сохранённые профили занимают свободные ячейки OTHER.
        if WCS_Category[pid] == 6 and heroId == 0 then
            if currentHeroId != 0 and WCS_FindHeroCategory(currentHeroId) == 0 and not currentExtraPlaced then
                set heroId = currentHeroId
                set currentExtraPlaced = true
            elseif extraNext < extraCount then
                set heroId = WCS_ExtraList[extraNext]
                set extraNext = extraNext + 1
            endif
        endif
        set WCS_VisibleHeroId[slot] = heroId
        if heroId == 0 then
            call BlzFrameSetVisible(WCS_HeroButton[slot], false)
            call BlzFrameSetVisible(WCS_HeroName[slot], false)
            call WUI_ThemeText(WCS_HeroName[slot], "")
            call WUI_ThemeText(WCS_HeroTooltipText[slot], "")
            call BlzFrameSetVisible(WCS_HeroStatBack[slot], false)
        else
            set games = SaveSystem_GetHeroGames(viewer, heroId)
            set wins = SaveSystem_GetHeroWins(viewer, heroId)
            call BlzFrameSetVisible(WCS_HeroButton[slot], true)
            call BlzFrameSetVisible(WCS_HeroName[slot], true)
            call WUI_ThemeTexture(WCS_HeroIcon[slot], BlzGetAbilityIcon(heroId), 0, false)
            call WUI_ThemeText(WCS_HeroName[slot], GetObjectName(heroId))
            call BlzFrameSetVisible(WCS_HeroStatBack[slot], games > 0)
            if games > 0 then
                call WUI_ThemeText(WCS_HeroStat[slot], "|cffffffff" + I2S(games) + "|r |cffffd36b" + WCS_HeroRate(viewer, heroId, wins, games) + "|r")
            endif
            call WUI_ThemeText(WCS_HeroTooltipText[slot], "|cffffd36b" + GetObjectName(heroId) + "|r\n" + WCS_HeroRateLines(viewer, heroId, wins, games) + "\n|cff9aa7b4Click for details.|r")
        endif
        set slot = slot + 1
    endloop
    set viewer = null
endfunction

private function WCS_ItemDescription takes integer itemId returns string
    local string tooltip = BlzGetAbilityTooltip(itemId, 0)
    local string description = BlzGetAbilityExtendedTooltip(itemId, 0)
    if tooltip == "" and description == "" then
        return "|cff9aa7b4No object description available.|r"
    endif
    if tooltip == "" then
        return description
    endif
    if description == "" or description == tooltip then
        return tooltip
    endif
    set description = tooltip + "\n" + description
    return description
endfunction

// Item descriptions vary a lot in length. Estimate wrapped line count at the
// tooltip's fixed readable width and resize only the local frame backdrop.
private function WCS_ItemTooltipHeight takes string value returns real
    local integer length = StringLength(value)
    local integer index = 0
    local integer column = 0
    local integer lines = 1
    local real height
    loop
        exitwhen index >= length
        if SubString(value, index, index + 1) == "\n" then
            set lines = lines + 1
            set column = 0
        else
            set column = column + 1
            if column >= 43 then
                set lines = lines + 1
                set column = 0
            endif
        endif
        set index = index + 1
    endloop
    set height = 0.018 + I2R(lines)*0.0072
    if height < 0.058 then
        set height = 0.058
    elseif height > 0.190 then
        set height = 0.190
    endif
    return height
endfunction

private function WCS_UpdateLastItem takes integer slot, integer heroId, player viewer returns nothing
    local integer itemId = SaveSystem_GetLastBuildItemId(viewer, heroId, slot)
    local integer finalGames
    local integer finalWins
    local integer usedGames
    local integer usedWins
    local string tooltipText
    if viewer == null or GetLocalPlayer() != viewer then
        return
    endif
    if itemId == 0 then
        call BlzFrameSetVisible(WCS_LastItemButton[slot], false)
        call WUI_ThemeText(WCS_LastItemText[slot], "")
        return
    endif
    set finalGames = SaveSystem_GetItemFinalGames(viewer, heroId, itemId)
    set finalWins = SaveSystem_GetItemFinalWins(viewer, heroId, itemId)
    set usedGames = SaveSystem_GetItemUsedGames(viewer, heroId, itemId)
    set usedWins = SaveSystem_GetItemUsedWins(viewer, heroId, itemId)
    call BlzFrameSetVisible(WCS_LastItemButton[slot], true)
    call WUI_ThemeTexture(WCS_LastItemIcon[slot], BlzGetAbilityIcon(itemId), 0, false)
    call WUI_ThemeText(WCS_LastItemText[slot], WCS_LABEL + WCS_Percent(finalWins, finalGames) + "|r")
    set tooltipText = "|cffffd36b" + GetObjectName(itemId) + "|r\nIn final build: " + WCS_Percent(finalWins, finalGames) + " wins (" + I2S(finalGames) + ")\nUsed: " + WCS_Percent(usedWins, usedGames) + " wins (" + I2S(usedGames) + ")"
    call WUI_ThemeText(WCS_LastItemTooltipText[slot], tooltipText)
endfunction

private function WCS_UpdateBestItem takes integer slot, integer heroId, player viewer returns nothing
    local integer itemId = SaveSystem_GetBestItemId(viewer, heroId, slot + 1)
    local integer finalGames
    local integer finalWins
    local integer usedGames
    local integer usedWins
    local string tooltipText
    if viewer == null or GetLocalPlayer() != viewer then
        return
    endif
    if itemId == 0 then
        call BlzFrameSetVisible(WCS_BestItemButton[slot], false)
        call WUI_ThemeText(WCS_BestItemText[slot], "")
        return
    endif
    set finalGames = SaveSystem_GetItemFinalGames(viewer, heroId, itemId)
    set finalWins = SaveSystem_GetItemFinalWins(viewer, heroId, itemId)
    set usedGames = SaveSystem_GetItemUsedGames(viewer, heroId, itemId)
    set usedWins = SaveSystem_GetItemUsedWins(viewer, heroId, itemId)
    call BlzFrameSetVisible(WCS_BestItemButton[slot], true)
    call WUI_ThemeTexture(WCS_BestItemIcon[slot], BlzGetAbilityIcon(itemId), 0, false)
    call WUI_ThemeText(WCS_BestItemText[slot], "|cffffd36b" + WCS_Percent(finalWins, finalGames) + "|r")
    set tooltipText = "|cffffd36b" + GetObjectName(itemId) + "|r\nIn final build: " + WCS_Percent(finalWins, finalGames) + " wins (" + I2S(finalGames) + ")\nUsed: " + WCS_Percent(usedWins, usedGames) + " wins (" + I2S(usedGames) + ")"
    call WUI_ThemeText(WCS_BestItemTooltipText[slot], tooltipText)
endfunction

private function WCS_RelationName takes integer relationType returns string
    if relationType == 0 then
        return "GOOD AGAINST"
    elseif relationType == 1 then
        return "BAD AGAINST"
    elseif relationType == 2 then
        return "GOOD WITH"
    endif
    return "BAD WITH"
endfunction

private function WCS_UpdateRelations takes integer heroId, player viewer returns nothing
    local integer relationType = 0
    local integer slot
    local integer index
    local integer otherHeroId
    local integer games
    local integer wins
    if viewer == null or GetLocalPlayer() != viewer then
        return
    endif
    loop
        exitwhen relationType >= WCS_RELATION_ROW_COUNT
        call BlzFrameSetVisible(WCS_RelationEmpty[relationType], SaveSystem_GetBestRelationHeroId(viewer, heroId, relationType, 1) == 0)
        set slot = 0
        loop
            exitwhen slot >= WCS_RELATION_SLOT_COUNT
            set index = relationType*WCS_RELATION_SLOT_COUNT + slot
            set otherHeroId = SaveSystem_GetBestRelationHeroId(viewer, heroId, relationType, slot + 1)
            if otherHeroId == 0 then
                call BlzFrameSetVisible(WCS_RelationButton[index], false)
                call WUI_ThemeText(WCS_RelationTooltipText[index], "")
                call WUI_ThemeText(WCS_RelationText[index], "")
            else
                set games = SaveSystem_GetRelationGames(viewer, heroId, otherHeroId, relationType)
                set wins = SaveSystem_GetRelationWins(viewer, heroId, otherHeroId, relationType)
                call BlzFrameSetVisible(WCS_RelationButton[index], true)
                call WUI_ThemeTexture(WCS_RelationIcon[index], BlzGetAbilityIcon(otherHeroId), 0, false)
                call WUI_ThemeText(WCS_RelationTooltipText[index], "|cffffd36b" + GetObjectName(otherHeroId) + "|r\n" + I2S(games) + " games, " + WCS_Percent(wins, games) + " wins")
                call WUI_ThemeText(WCS_RelationText[index], WCS_LABEL + WCS_Percent(wins, games) + "|r")
            endif
            set slot = slot + 1
        endloop
        set relationType = relationType + 1
    endloop
endfunction

private function WCS_UpdateDetail takes integer pid returns nothing
    local player viewer = Player(pid)
    local integer heroId = WCS_DetailHeroId[pid]
    local integer games = SaveSystem_GetHeroGames(viewer, heroId)
    local integer wins = SaveSystem_GetHeroWins(viewer, heroId)
    local integer combatGames = SaveSystem_GetHeroCombatGames(viewer, heroId)
    local integer kills = SaveSystem_GetHeroTotalKills(viewer, heroId)
    local integer deaths = SaveSystem_GetHeroTotalDeaths(viewer, heroId)
    local integer averageKills = 0
    local integer averageDeaths = 0
    local integer slot = 0
    if pid < 0 or pid >= WCS_PLAYER_COUNT or GetLocalPlayer() != Player(pid) then
        set viewer = null
        return
    endif
    if heroId == 0 then
        call WCS_SetPage(pid, 1)
        set viewer = null
        return
    endif
    if combatGames > 0 then
        set averageKills = kills*100/combatGames
        set averageDeaths = deaths*100/combatGames
    endif
    call WUI_ThemeText(WCS_Title, "|cffffd36bHERO DETAILS|r")
    call WUI_ThemeTexture(WCS_DetailHeroIcon, BlzGetAbilityIcon(heroId), 0, false)
    call WUI_ThemeText(WCS_DetailHeroName, "|cffffd36b" + GetObjectName(heroId) + "|r")
    if SaveSystem_HasHeroSeason(viewer, heroId) then
        call WUI_ThemeText(WCS_DetailSubtitle, WCS_MUTED + SaveSystem_HeroCareerSource(heroId) + ":|r |cffffffff" + I2S(games) + " games|r  " + WCS_LABEL + "season|r |cffffd36b" + WCS_HeroRate(viewer, heroId, wins, games) + "|r  " + WCS_LABEL + "avg|r |cffffffff" + WCS_HeroAverage(viewer, heroId) + "|r")
    else
        call WUI_ThemeText(WCS_DetailSubtitle, WCS_MUTED + SaveSystem_HeroCareerSource(heroId) + ":|r |cffffffff" + I2S(games) + " games|r  " + WCS_LABEL + "win rate|r |cffffd36b" + WCS_Percent(wins, games) + "|r")
    endif
// OFF-0312d VET50:     if games >= WCS_PRIORITY_GAMES then
// OFF-0312d VET50:         call WUI_ThemeText(WCS_DetailHeroName, "|cffffd36b" + GetObjectName(heroId) + "|r  |cff76d7a8PRIORITY PICK|r")
// OFF-0312d VET50:     else
// OFF-0312d VET50:         call WUI_ThemeText(WCS_DetailHeroName, "|cffffd36b" + GetObjectName(heroId) + "|r  |cff9a9a9aPriority pick: " + I2S(WCS_PRIORITY_GAMES - games) + " more games|r")
// OFF-0312d VET50:     endif
    call WUI_ThemeText(WCS_DetailCardLabels[0], WCS_LABEL + "Wins\nLosses\nLocal|r")
    call WUI_ThemeText(WCS_DetailCardValues[0], "|cff76d7a8" + I2S(wins) + "|r\n|cffff7777" + I2S(games - wins) + "|r\n|cffffffff" + I2S(SaveSystem_GetLocalHeroGames(heroId)) + "|r")
    if combatGames > 0 then
        call WUI_ThemeText(WCS_DetailCardLabels[2], WCS_LABEL + "Kills\nDeaths\nGames|r")
        call WUI_ThemeText(WCS_DetailCardValues[2], "|cffffffff" + WCS_Decimal100(averageKills) + "\n" + WCS_Decimal100(averageDeaths) + "\n" + I2S(combatGames) + "|r")
        call WUI_ThemeText(WCS_DetailCardLabels[3], WCS_LABEL + "Kills\nLow deaths\nK/D|r")
        call WUI_ThemeText(WCS_DetailCardValues[3], "|cffffffff" + I2S(SaveSystem_GetHeroBestKills(viewer, heroId)) + "\n" + I2S(SaveSystem_GetHeroBestDeaths(viewer, heroId)) + "\n" + WCS_Decimal100(SaveSystem_GetHeroBestKd100(viewer, heroId)) + "|r")
    else
        call WUI_ThemeText(WCS_DetailCardLabels[2], "")
        call WUI_ThemeText(WCS_DetailCardValues[2], "")
        call WUI_ThemeText(WCS_DetailCardLabels[3], "")
        call WUI_ThemeText(WCS_DetailCardValues[3], "")
        call WUI_ThemeText(WCS_DetailCardLabels[2], WCS_MUTED + "No data yet|r")
        call WUI_ThemeText(WCS_DetailCardLabels[3], WCS_MUTED + "No data yet|r")
    endif
    call WCS_UpdateRelations(heroId, viewer)
    call BlzFrameSetVisible(WCS_LastItemsEmpty, SaveSystem_GetLastBuildItemId(viewer, heroId, 0) == 0)
    call BlzFrameSetVisible(WCS_BestItemsEmpty, SaveSystem_GetBestItemId(viewer, heroId, 1) == 0)
    loop
        exitwhen slot >= WCS_LAST_ITEM_COUNT
        call WCS_UpdateLastItem(slot, heroId, viewer)
        set slot = slot + 1
    endloop
    set slot = 0
    loop
        exitwhen slot >= WCS_BEST_ITEM_COUNT
        call WCS_UpdateBestItem(slot, heroId, viewer)
        set slot = slot + 1
    endloop
    set viewer = null
endfunction

// ===== 09.12e: ACHIEVEMENTS + scrollable STYLES (cosmetics) =====

private function WCS_AchTitle takes integer index returns string
    if index == 0 then
        return "Snowball Sniper"
    endif
    return "Winter Veteran"
endfunction

private function WCS_AchText takes integer index returns string
    if index == 0 then
        return "Hit enemy or allied heroes with a snowball " + I2S(WOS_ACH_SNOWBALL_GOAL) + " times."
    endif
    return "Finish " + I2S(WOS_UI_WINTER_MATCHES) + " matches (VIP & hero buyers: x2)."
endfunction

private function WCS_AchReward takes integer index returns string
    if index == 0 then
        return "New Year Hat"
    endif
    return "UI 2 Winter"
endfunction

private function WCS_AchGoal takes integer index returns integer
    if index == 0 then
        return WOS_ACH_SNOWBALL_GOAL
    endif
    return WOS_UI_WINTER_MATCHES
endfunction

// Local profile values.
private function WCS_AchValue takes integer index returns integer
    if index == 0 then
        return SaveSystem_SnowballHits()
    endif
    return SaveSystem_UIWinterGames()
endfunction

private function WCS_AchIcon takes integer index returns string
    if index == 0 then
        return "ReplaceableTextures\\CommandButtons\\BTNItem_Snowball.blp"
    endif
    return "war3mapImported\\wos_ach_winter.blp"
endfunction

private function WCS_AchRowY takes integer index returns real
    return 0.378 - I2R(index) * 0.072
endfunction

private function WCS_RefreshAchievements takes integer pid returns nothing
    local integer i = 0
    local integer value
    local integer goal
    local real f
    if pid < 0 or pid >= WCS_PLAYER_COUNT or GetLocalPlayer() != Player(pid) or WCS_AchPage == null then
        return
    endif
    loop
        exitwhen i >= WCS_ACH_COUNT
        set goal = WCS_AchGoal(i)
        set value = IMinBJ(goal, IMaxBJ(0, WCS_AchValue(i)))
        set f = I2R(value) / I2R(goal)
        if value >= goal then
            call BlzFrameSetTexture(WCS_AchFill[i], WCS_TEX_ACH_DONE, 0, true)
            call WUI_ThemeText(WCS_AchState[i], "|cff76d7a8COMPLETED|r")
        else
            call BlzFrameSetTexture(WCS_AchFill[i], WCS_TEX_ACH_FILL, 0, true)
            call WUI_ThemeText(WCS_AchState[i], "|cff8a96a3" + I2S(goal - value) + " to go|r")
        endif
        call WUI_ThemeText(WCS_AchProgress[i], "|cfff4f8fc" + I2S(value) + " / " + I2S(goal) + "|r")
        if f > 0.0 then
            call BlzFrameClearAllPoints(WCS_AchFill[i])
            call BlzFrameSetPoint(WCS_AchFill[i], FRAMEPOINT_LEFT, WCS_Anchor, FRAMEPOINT_BOTTOMLEFT, WCS_X(0.2335), WCS_Y(WCS_AchRowY(i)))
            call BlzFrameSetSize(WCS_AchFill[i], WCS_S(0.333 * f), WCS_S(0.057))
            call BlzFrameSetVisible(WCS_AchFill[i], true)
        else
            call BlzFrameSetVisible(WCS_AchFill[i], false)
        endif
        set i = i + 1
    endloop
endfunction

private function WCS_VipName takes integer need returns string
    if need >= 3 then
        return "VIP III"
    elseif need == 2 then
        return "VIP II"
    endif
    return "VIP I"
endfunction

// Local (reads the local achievement profile).
private function WCS_CosHowTo takes integer index returns string
    local integer need = WOS_CosNeed[index]
    if need == WOS_COS_NEED_SNOWBALL then
        return "achievement |cffffd36bSnowball Sniper|r|cffb8c0cc - hit heroes with snowballs " + I2S(WOS_ACH_SNOWBALL_GOAL) + " times (" + I2S(IMinBJ(SaveSystem_SnowballHits(), WOS_ACH_SNOWBALL_GOAL)) + " / " + I2S(WOS_ACH_SNOWBALL_GOAL) + ")."
    elseif need >= 1 and need <= 3 then
        return "|cffffd36b" + WCS_VipName(need) + "|r|cffb8c0cc or higher (VIP page in the shop).|r"
    endif
    return ""
endfunction

private function WCS_RefreshStyles takes integer pid returns nothing
    local integer i = 0
    local boolean open
    local boolean worn
    local string tip
    if pid < 0 or pid >= WCS_PLAYER_COUNT or GetLocalPlayer() != Player(pid) or WCS_CosButton[0] == null then
        return
    endif
    loop
        exitwhen i >= WOS_COS_COUNT
        if WOS_CosNeed[i] == WOS_COS_NEED_SNOWBALL then
            set open = TestMode or SaveSystem_HatUnlocked()
        else
            set open = WOS_CosAllowedSync(pid, i)
        endif
        set worn = WOS_CosEquipped(pid, i)
        call BlzFrameSetVisible(WCS_CosLock[i], not open)
        call BlzFrameSetVisible(WCS_CosEdge[i], worn)
        call BlzFrameSetVisible(WCS_CosMark[i], worn)
        set tip = "|cffffd36b" + WOS_CosName[i] + "|r"
        if WOS_CosHead[i] then
            set tip = tip + "  |cff8a96a3head - worn together with an effect|r"
        endif
        if not open then
            set tip = tip + "|n|cffff7070Locked|r|n|cffb8c0ccHow to get: |r" + WCS_CosHowTo(i)
        elseif worn then
            set tip = tip + "|n|cff76d7a8Worn|r|cffb8c0cc - click to take it off.|r"
        else
            set tip = tip + "|n|cffb8c0ccClick to wear it.|r"
        endif
        call WUI_ThemeText(WCS_CosTip[i], tip)
        set i = i + 1
    endloop
endfunction

private function WCS_RefreshOpen takes integer pid returns nothing
    if pid < 0 or pid >= WCS_PLAYER_COUNT or GetLocalPlayer() != Player(pid) or not WCS_IsOpen[pid] then
        return
    endif
    if WCS_Page[pid] == 4 then
        call WCS_RefreshAchievements(pid)
    elseif WCS_Page[pid] == 3 then
        call WCS_RefreshStyles(pid)
    endif
endfunction

// Local: moves the scroll anchor of the STYLES content; groups only show fully inside the view.
private function WCS_StyleApplyScroll takes nothing returns nothing
    local integer g = 0
    local real s
    if WCS_StyleScroll == null then
        return
    endif
    set WCS_StyleStep = IMaxBJ(0, IMinBJ(WCS_StyleSteps, WCS_StyleStep))
    set s = RMinBJ(WCS_StyleScrollMax, I2R(WCS_StyleStep) * WCS_SCROLL_STEP)
    call BlzFrameClearAllPoints(WCS_StyleScroll)
    call BlzFrameSetPoint(WCS_StyleScroll, FRAMEPOINT_BOTTOMLEFT, WCS_Anchor, FRAMEPOINT_BOTTOMLEFT, 0.0, WCS_S(s))
    loop
        exitwhen g >= WCS_StyleGroupCount
        call BlzFrameSetVisible(WCS_StyleGroup[g], WCS_StyleGroupLow[g] + s >= WCS_VIEW_BOTTOM - 0.002 and WCS_StyleGroupHigh[g] + s <= WCS_VIEW_TOP + 0.002)
        set g = g + 1
    endloop
    if WCS_StyleHint != null then
        call BlzFrameSetVisible(WCS_StyleHint, s < 0.01)
    endif
endfunction

// Local: wheel step -> content + slider. A programmatic slider move comes back as a
// synced SLIDER_VALUE_CHANGED (echo); WUI_SliderSet counts them and OnStyleSlider drops them.
private function WCS_OnStyleWheel takes nothing returns nothing
    if GetLocalPlayer() == GetTriggerPlayer() and WCS_StyleScroll != null then
        call WCS_HideTooltips(GetPlayerId(GetTriggerPlayer()))
        if BlzGetTriggerFrameValue() > 0.0 then
            set WCS_StyleStep = WCS_StyleStep - 1
        else
            set WCS_StyleStep = WCS_StyleStep + 1
        endif
        call WCS_StyleApplyScroll()
        if WCS_StyleSlider != null then
            set WCS_StyleEcho = WCS_StyleEcho + WUI_SliderSet(WCS_StyleSlider, 0.0, I2R(WCS_StyleSteps), I2R(WCS_StyleSteps - WCS_StyleStep))
        endif
    endif
endfunction

// Local: the slider was dragged/clicked (top = max value).
private function WCS_OnStyleSlider takes nothing returns nothing
    if GetLocalPlayer() != GetTriggerPlayer() or WCS_StyleScroll == null then
        return
    endif
    if WCS_StyleEcho > 0 then
        set WCS_StyleEcho = WCS_StyleEcho - 1
        return
    endif
    set WCS_StyleStep = WCS_StyleSteps - R2I(BlzGetTriggerFrameValue() + 0.50)
    call WCS_HideTooltips(GetPlayerId(GetTriggerPlayer()))
    call WCS_StyleApplyScroll()
endfunction

private function WCS_CosIndex takes framehandle source returns integer
    local integer i = 0
    loop
        exitwhen i >= WOS_COS_COUNT
        if WCS_CosButton[i] == source then
            return i
        endif
        set i = i + 1
    endloop
    return -1
endfunction

// Synced click. VIP items are checked by name (same on every client) and put on at once;
// an achievement item is unlocked in the owner's local save, so the owner sends a sync.
private function WCS_OnCosmetic takes nothing returns nothing
    local player p = GetTriggerPlayer()
    local integer pid = GetPlayerId(p)
    local integer index = WCS_CosIndex(BlzGetTriggerFrame())
    if index >= 0 and pid >= 0 and pid < WCS_PLAYER_COUNT then
        if WOS_CosNeed[index] == WOS_COS_NEED_SNOWBALL and not TestMode then
            if GetLocalPlayer() == p then
                if SaveSystem_HatUnlocked() then
                    call BlzSendSyncData(WCS_SYNC_PREFIX, "E" + I2S(index))
                else
                    call DisplayTimedTextToPlayer(p, 0.0, 0.0, 5.0, "|cffff7070Locked:|r |cffb8c0cc" + WOS_CosName[index] + " - |r" + WCS_CosHowTo(index))
                endif
            endif
        elseif WOS_CosAllowedSync(pid, index) then
            call WOS_CosEquip(pid, index)
            call WCS_RefreshStyles(pid)
        elseif GetLocalPlayer() == p then
            call DisplayTimedTextToPlayer(p, 0.0, 0.0, 5.0, "|cffff7070Locked:|r |cffb8c0cc" + WOS_CosName[index] + " - |r" + WCS_CosHowTo(index))
        endif
    endif
    set p = null
    call WUI_ReleaseClickFocus()
endfunction

// Local paint of the unlock toast: drops in and fades, holds, fades out.
private function WCS_ToastPaint takes integer age returns nothing
    local real e = 1.0
    local real a = 1.0
    if WCS_Toast == null then
        return
    endif
    if age < WCS_TOAST_IN then
        set e = I2R(age) / I2R(WCS_TOAST_IN)
        set e = 1.0 - (1.0 - e) * (1.0 - e)
        set a = e
    elseif age >= WCS_TOAST_IN + WCS_TOAST_HOLD then
        set a = 1.0 - I2R(age - WCS_TOAST_IN - WCS_TOAST_HOLD) / I2R(WCS_TOAST_OUT)
    endif
    if a <= 0.0 then
        call BlzFrameSetVisible(WCS_Toast, false)
        return
    endif
    call BlzFrameClearAllPoints(WCS_Toast)
    call BlzFrameSetAbsPoint(WCS_Toast, FRAMEPOINT_CENTER, 0.400, 0.462 + (1.0 - e) * 0.022)
    call BlzFrameSetAlpha(WCS_Toast, R2I(255.0 * a))
    call BlzFrameSetVisible(WCS_Toast, true)
endfunction

// Synced timer (started from the synced unlock message); paints only the local toast.
private function WCS_ToastStep takes nothing returns nothing
    local integer pid = 0
    local integer age
    set WCS_ToastTick = WCS_ToastTick + 1
    loop
        exitwhen pid >= WCS_PLAYER_COUNT
        if WCS_ToastOn[pid] then
            set age = WCS_ToastTick - WCS_ToastFrom[pid]
            if age >= WCS_TOAST_IN + WCS_TOAST_HOLD + WCS_TOAST_OUT then
                set WCS_ToastOn[pid] = false
            endif
            if GetLocalPlayer() == Player(pid) then
                call WCS_ToastPaint(age)
            endif
        endif
        set pid = pid + 1
    endloop
    if WCS_ToastTick >= WCS_ToastEnd then
        call PauseTimer(WCS_ToastTimer)
        set WCS_ToastRunning = false
    endif
endfunction

private function WCS_ToastShow takes integer pid, integer ach returns nothing
    if WCS_Toast == null or WCS_ToastTimer == null then
        return
    endif
    if not WCS_ToastRunning then
        set WCS_ToastRunning = true
        set WCS_ToastTick = 0
        call TimerStart(WCS_ToastTimer, 0.04, true, function WCS_ToastStep)
    endif
    set WCS_ToastFrom[pid] = WCS_ToastTick
    set WCS_ToastOn[pid] = true
    set WCS_ToastEnd = WCS_ToastTick + WCS_TOAST_IN + WCS_TOAST_HOLD + WCS_TOAST_OUT + 1
    if GetLocalPlayer() == Player(pid) then
        call BlzFrameSetTexture(WCS_ToastIcon, WCS_AchIcon(ach), 0, true)
        call WUI_ThemeText(WCS_ToastTitle, "|cfff4f8fc" + WCS_AchTitle(ach) + "|r")
        call WUI_ThemeText(WCS_ToastReward, "|cff8a96a3Reward:|r |cff76d7a8" + WCS_AchReward(ach) + "|r|cff8a96a3  -  UI > STYLES|r")
        call WCS_ToastPaint(0)
        call StartSound(bj_questCompletedSound)
        call WCS_RefreshOpen(pid)
    endif
endfunction

// Synced: "E<index>" puts on / takes off an achievement item, "A<id>" announces an unlock.
private function WCS_OnSync takes nothing returns nothing
    local player p = GetTriggerPlayer()
    local integer pid = GetPlayerId(p)
    local string data = BlzGetTriggerSyncData()
    local string kind = SubString(data, 0, 1)
    local integer value = S2I(SubString(data, 1, StringLength(data)))
    call WOS_CosInit()
    if pid >= 0 and pid < WCS_PLAYER_COUNT then
        if kind == "E" then
            if value >= 0 and value < WOS_COS_COUNT and WOS_CosNeed[value] == WOS_COS_NEED_SNOWBALL then
                call WOS_CosEquip(pid, value)
                call WCS_RefreshStyles(pid)
            endif
        elseif kind == "A" then
            if value >= 0 and value < WCS_ACH_COUNT then
                call DisplayTimedTextToPlayer(GetLocalPlayer(), 0.0, 0.0, 8.0, "|cffffd36bACHIEVEMENT|r  " + GetPlayerName(p) + " |cffb8c0ccunlocked|r |cfff4f8fc" + WCS_AchTitle(value) + "|r|cff8a96a3  -  reward:|r |cff76d7a8" + WCS_AchReward(value) + "|r")
                call WCS_ToastShow(pid, value)
            endif
        endif
    endif
    set p = null
endfunction

// Synced snowball hit on another player's hero (SnowballItem). Counting is local.
function WCS_SnowballHit takes player owner returns nothing
    if owner == null or GetLocalPlayer() != owner then
        return
    endif
    if SaveSystem_SnowballHits() >= WOS_ACH_SNOWBALL_GOAL then
        return
    endif
    if SaveSystem_AddSnowballHit() >= WOS_ACH_SNOWBALL_GOAL then
        call BlzSendSyncData(WCS_SYNC_PREFIX, "A0")
    endif
    call WCS_RefreshOpen(GetPlayerId(owner))
endfunction

// TEST: "-snow N" sets the Snowball Sniper progress (saved only for ThunderGear).
private function WCS_OnSnowTest takes nothing returns nothing
    local player p = GetTriggerPlayer()
    local integer before
    local string note = "test, not saved"
    if TestMode and GetLocalPlayer() == p then
        set before = SaveSystem_SnowballHits()
        call SaveSystem_TestSnowballHits(S2I(SubString(GetEventPlayerChatString(), 6, 12)))
        if before < WOS_ACH_SNOWBALL_GOAL and SaveSystem_SnowballHits() >= WOS_ACH_SNOWBALL_GOAL then
            call BlzSendSyncData(WCS_SYNC_PREFIX, "A0")
        endif
        if SaveSystem_SnowballSaves() then
            set note = "test, saved"
        endif
        call DisplayTimedTextToPlayer(p, 0.0, 0.0, 3.0, "Snowball Sniper (" + note + "): " + I2S(SaveSystem_SnowballHits()) + " / " + I2S(WOS_ACH_SNOWBALL_GOAL))
        call WCS_RefreshOpen(GetPlayerId(p))
    endif
    set p = null
endfunction

private function WCS_UpdateForPlayer takes integer pid returns nothing
    if pid < 0 or pid >= WCS_PLAYER_COUNT or GetLocalPlayer() != Player(pid) then
        return
    endif
    if WCS_Page[pid] == 0 then
        call WUI_ThemeText(WCS_Title, "|cffffd36bCAREER STATISTICS|r")
        call WCS_UpdateHome(pid)
    elseif WCS_Page[pid] == 1 then
        call WCS_UpdateHeroes(pid)
    elseif WCS_Page[pid] == 2 then
        call WCS_UpdateDetail(pid)
    elseif WCS_Page[pid] == 3 then
        call WUI_ThemeText(WCS_Title, "|cffffd36bINTERFACE STYLES|r")
        call WCS_RefreshStyles(pid)
        call WCS_StyleApplyScroll()
    else
        call WUI_ThemeText(WCS_Title, "|cffffd36bACHIEVEMENTS|r")
        call WCS_RefreshAchievements(pid)
    endif
endfunction

private function WCS_SetOpen takes player viewer, boolean open returns nothing
    local integer pid
    if viewer == null or GetLocalPlayer() != viewer then
        return
    endif
    set pid = GetPlayerId(viewer)
    if pid < 0 or pid >= WCS_PLAYER_COUNT then
        return
    endif
    set WCS_IsOpen[pid] = open
    if open then
        call SaveSystem_MarkUIOpened()
        // Only this client's cumulative profile is read. The loader has no sync
        // native and never exposes its values to gameplay or other players.
        // Startup already loads this owner cache; opening only draws cached data.
        // Keep the last local page. Every frame mutation below is protected by
        // the direct GetLocalPlayer owner check above.
        call WCS_SetPage(pid, WCS_Page[pid])
        call WCS_UpdateForPlayer(pid)
        call WUI_AnimSetVisible(WCS_Main, true)
    else
        call WCS_HideTooltips(pid)
        call WUI_AnimSetVisible(WCS_Main, false)
    endif
endfunction

private function WCS_OnOpen takes nothing returns nothing
    local player viewer = GetTriggerPlayer()
    // 09.12b, agreed click: the UI window is exclusive with shop / F2 / music / guide /
    // settings (they close it, it closes them).
    call WUI_EnterExclusiveWindow(5, viewer)
    if GetLocalPlayer() != GetTriggerPlayer() then
        set viewer = null
        call WUI_ReleaseClickFocus()
        return
    endif
    // Shown state, not WCS_IsOpen: another window may have closed it meanwhile.
    call WCS_SetOpen(viewer, not WUI_AnimShown(WCS_Main))
    set viewer = null
    call WUI_ReleaseClickFocus()
endfunction

private function WCS_OnClose takes nothing returns nothing
    local player viewer = null
    if GetLocalPlayer() != GetTriggerPlayer() then
        call WUI_ReleaseClickFocus()
        return
    endif
    set viewer = GetTriggerPlayer()
    call WCS_SetOpen(viewer, false)
    set viewer = null
    call WUI_ReleaseClickFocus()
endfunction

private function WCS_OnStyles takes nothing returns nothing
    local integer pid = GetPlayerId(GetTriggerPlayer())
    if GetTriggerPlayer() == GetLocalPlayer() and pid < WCS_PLAYER_COUNT then
        call WCS_SetPage(pid, 3)
        call WCS_UpdateForPlayer(pid)
    endif
    call WUI_ReleaseClickFocus()
endfunction

private function WCS_OnAchievements takes nothing returns nothing
    local integer pid = GetPlayerId(GetTriggerPlayer())
    if GetTriggerPlayer() == GetLocalPlayer() and pid < WCS_PLAYER_COUNT then
        call WCS_SetPage(pid, 4)
        call WCS_UpdateForPlayer(pid)
    endif
    call WUI_ReleaseClickFocus()
endfunction

private function WCS_OnTheme takes nothing returns nothing
    if GetTriggerPlayer() == GetLocalPlayer() then
        call SaveSystem_ChooseUITheme(BlzGetTriggerFrame() == WCS_ThemeButton[1])
    endif
    call WUI_ReleaseClickFocus()
endfunction

private function WCS_OnThemeChat takes nothing returns nothing
    local player viewer = GetTriggerPlayer()
    if viewer == GetLocalPlayer() and (GetPlayerId(viewer) < WCS_PLAYER_COUNT or TestMode) then
        if not SaveSystem_ChooseUITheme(GetEventPlayerChatString() == "-ui2") then
            call DisplayTimedTextToPlayer(viewer, 0.0, 0.0, 4.0, "Winter UI unlocks after " + I2S(WOS_UI_WINTER_MATCHES) + " completed matches (VIP and hero buyers: x2). " + I2S(SaveSystem_UIWinterGames()) + " completed.")
        endif
    endif
    set viewer = null
endfunction

private function WCS_OnHome takes nothing returns nothing
    local player viewer = null
    local integer pid = 0
    if GetLocalPlayer() != GetTriggerPlayer() then
        call WUI_ReleaseClickFocus()
        return
    endif
    set viewer = GetTriggerPlayer()
set pid = GetPlayerId(viewer)
    if pid >= 0 and pid < WCS_PLAYER_COUNT then
        call WCS_SetPage(pid, 0)
        call WCS_UpdateForPlayer(pid)
    endif
    set viewer = null
    call WUI_ReleaseClickFocus()
endfunction

private function WCS_OnHeroes takes nothing returns nothing
    local player viewer = null
    local integer pid = 0
    local integer heroId = 0
    local integer category
    if GetLocalPlayer() != GetTriggerPlayer() then
        call WUI_ReleaseClickFocus()
        return
    endif
    set viewer = GetTriggerPlayer()
set pid = GetPlayerId(viewer)
    if pid >= 0 and pid < WCS_PLAYER_COUNT then
        if Hero[pid] != null then
            set heroId = GetUnitTypeId(Hero[pid])
            set category = WCS_FindHeroCategory(heroId)
            if category > 0 then
                set WCS_Category[pid] = category
            else
                set WCS_Category[pid] = 6
            endif
        endif
        call WCS_SetPage(pid, 1)
        call WCS_UpdateForPlayer(pid)
    endif
    set viewer = null
    call WUI_ReleaseClickFocus()
endfunction

private function WCS_OnCategory takes nothing returns nothing
    local player viewer = null
    local integer pid 
    local framehandle clicked = null
    local integer category = 1
    if GetLocalPlayer() != GetTriggerPlayer() then
        call WUI_ReleaseClickFocus()
        return
    endif
    set clicked = BlzGetTriggerFrame()
        set viewer = GetTriggerPlayer()
       set pid = GetPlayerId(viewer)
    if pid >= 0 and pid < WCS_PLAYER_COUNT then
        loop
            exitwhen category > WCS_CATEGORY_COUNT
            if clicked == WCS_CategoryButton[category - 1] then
                set WCS_Category[pid] = category
                call WCS_SetPage(pid, 1)
                call WCS_UpdateForPlayer(pid)
                set category = WCS_CATEGORY_COUNT + 1
            else
                set category = category + 1
            endif
        endloop
    endif
    set clicked = null
    set viewer = null
    call WUI_ReleaseClickFocus()
endfunction

private function WCS_OnHero takes nothing returns nothing
    local player viewer = null
    local integer pid 
    local framehandle clicked = null
    local integer slot = 0
    if GetLocalPlayer() != GetTriggerPlayer() then
        call WUI_ReleaseClickFocus()
        return
    endif
        set clicked = BlzGetTriggerFrame()
        set viewer = GetTriggerPlayer()
       set pid = GetPlayerId(viewer)
    if pid >= 0 and pid < WCS_PLAYER_COUNT then
        loop
            exitwhen slot >= WCS_HERO_SLOT_COUNT
            if clicked == WCS_HeroButton[slot] and WCS_VisibleHeroId[slot] != 0 then
                set WCS_DetailHeroId[pid] = WCS_VisibleHeroId[slot]
                call WCS_SetPage(pid, 2)
                call WCS_UpdateForPlayer(pid)
                set slot = WCS_HERO_SLOT_COUNT
            else
                set slot = slot + 1
            endif
        endloop
    endif
    set clicked = null
    set viewer = null
    call WUI_ReleaseClickFocus()
endfunction

private function WCS_OnHotkey takes nothing returns nothing
    local player viewer = GetTriggerPlayer()
    local integer pid = GetPlayerId(viewer)
    // The key event itself is local; this handler changes UI state only.
    // 09.12b: player key events reach every client (like the shop TAB), so the
    // agreed exclusive switch runs before the local branch.
    call WUI_EnterExclusiveWindow(5, viewer)
    if GetLocalPlayer() != GetTriggerPlayer() then
        set viewer = null
        return
    endif
    if pid >= 0 and pid < WCS_PLAYER_COUNT then
        call WCS_SetOpen(viewer, not WUI_AnimShown(WCS_Main))
    endif
    set viewer = null
endfunction

private function WCS_CreateHomePage takes nothing returns nothing
    local integer slot = 0
    local real x
    local framehandle tooltipText
    // Rank line and progress bar (finished games).
    // Status bar: the whole rank ladder.
    set WCS_RankBack = WCS_CreateBackdrop(WCS_HomePage, 0.400, 0.398, WCS_RANK_BAR_WIDTH + 0.004, 0.016, 220, 8382)
    set WCS_RankFill = BlzCreateFrameByType("BACKDROP", "WcsRankFill", WCS_RankBack, "", 8383)
    call BlzFrameSetPoint(WCS_RankFill, FRAMEPOINT_LEFT, WCS_RankBack, FRAMEPOINT_LEFT, WCS_S(0.002), 0.0)
    call BlzFrameSetSize(WCS_RankFill, 0.001, WCS_S(0.012))
    call WUI_ThemeTexture(WCS_RankFill, WCS_TEX_RANK_FILL, 0, true)
    call BlzFrameSetEnable(WCS_RankFill, false)
    call WUI_GoldFrame("WcsRankEdge", WCS_RankBack, 0.0014, 0.0000)
    // Status text sits on the bar.
    set WCS_RankText = WCS_CreateText(WCS_HomePage, 0.400, 0.398, WCS_RANK_BAR_WIDTH, 0.014, 0.66, TEXT_JUSTIFY_CENTER, "", 8380)
    set WCS_RankNext = WCS_CreateText(WCS_HomePage, 0.400, 0.398, 0.010, 0.010, 0.50, TEXT_JUSTIFY_CENTER, "", 8381)
    call BlzFrameSetLevel(WCS_RankText, 5)
    call BlzFrameSetEnable(WCS_RankText, false)
    // Level bar: finished games out of the next rank threshold, text on the bar.
    set WCS_LevelBack = WCS_CreateBackdrop(WCS_HomePage, 0.400, 0.380, WCS_LEVEL_BAR_WIDTH + 0.004, 0.013, 220, 8387)
    set WCS_LevelFill = BlzCreateFrameByType("BACKDROP", "WcsLevelFill", WCS_LevelBack, "", 8388)
    call BlzFrameSetPoint(WCS_LevelFill, FRAMEPOINT_LEFT, WCS_LevelBack, FRAMEPOINT_LEFT, WCS_S(0.002), 0.0)
    call BlzFrameSetSize(WCS_LevelFill, 0.001, WCS_S(0.009))
    call WUI_ThemeTexture(WCS_LevelFill, WCS_TEX_RANK_FILL, 0, true)
    call BlzFrameSetEnable(WCS_LevelFill, false)
    call WUI_GoldFrame("WcsLevelEdge", WCS_LevelBack, 0.0012, 0.0000)
    set WCS_LevelText = WCS_CreateText(WCS_HomePage, 0.400, 0.380, WCS_LEVEL_BAR_WIDTH, 0.011, 0.58, TEXT_JUSTIFY_CENTER, "", 8386)
    call BlzFrameSetLevel(WCS_LevelText, 5)
    call BlzFrameSetEnable(WCS_LevelText, false)
    // Invisible hover sensor over both bars: ladder tooltip.
    set WCS_RankSensor = BlzCreateFrameByType("BUTTON", "WcsRankSensor", WCS_HomePage, "", 8384)
    call BlzFrameSetPoint(WCS_RankSensor, FRAMEPOINT_CENTER, WCS_Anchor, FRAMEPOINT_BOTTOMLEFT, WCS_X(0.400), WCS_Y(0.389))
    call BlzFrameSetSize(WCS_RankSensor, WCS_S(WCS_RANK_BAR_WIDTH + 0.006), WCS_S(0.034))
    set WCS_RankTooltipText = WCS_CreateTooltip(WCS_RankSensor, 0.200, 0.098, 8385)
    set WCS_RankTooltip = WCS_LastCreatedTooltip
    call BlzFrameSetScale(WCS_RankTooltipText, 0.74)
    call BlzFrameSetTextAlignment(WCS_RankTooltipText, TEXT_JUSTIFY_TOP, TEXT_JUSTIFY_LEFT)
    // Left card: whole career.
    call WCS_CreateCard(WCS_HomePage, 0.318, 0.313, 0.150, 0.100, "YOUR CAREER", 8300)
    set WCS_HomeSource = WCS_CreateText(WCS_HomePage, 0.318, 0.344, 0.140, 0.010, 0.48, TEXT_JUSTIFY_CENTER, "", 8304)
    set WCS_HomeOverallLabels = WCS_CreateText(WCS_HomePage, 0.318, 0.303, 0.126, 0.066, 0.70, TEXT_JUSTIFY_LEFT, "", 8305)
    set WCS_HomeOverall = WCS_CreateText(WCS_HomePage, 0.318, 0.303, 0.126, 0.066, 0.70, TEXT_JUSTIFY_RIGHT, "", 8310)
    // Right card: selected hero with its icon.
    call WCS_CreateCard(WCS_HomePage, 0.482, 0.313, 0.150, 0.100, "SELECTED HERO", 8306)
    set WCS_HomeHeroIconFrame = BlzCreateFrameByType("BACKDROP", "WcsHomeHeroIcon", WCS_HomePage, "", 8312)
    call BlzFrameSetPoint(WCS_HomeHeroIconFrame, FRAMEPOINT_CENTER, WCS_Anchor, FRAMEPOINT_BOTTOMLEFT, WCS_X(0.427), WCS_Y(0.334))
    call BlzFrameSetSize(WCS_HomeHeroIconFrame, WCS_S(0.026), WCS_S(0.026))
    call WUI_ThemeTexture(WCS_HomeHeroIconFrame, WCS_TEX_EMPTY, 0, true)
    set tooltipText = WUI_IconFrame(WCS_HomeHeroIconFrame, WUI_ICON_FRAME)
    set WCS_HomeHeroName = WCS_CreateText(WCS_HomePage, 0.497, 0.334, 0.104, 0.020, 0.66, TEXT_JUSTIFY_LEFT, "", 8313)
    set WCS_HomeHeroLabels = WCS_CreateText(WCS_HomePage, 0.482, 0.293, 0.126, 0.044, 0.70, TEXT_JUSTIFY_LEFT, "", 8314)
    set WCS_HomeHeroValues = WCS_CreateText(WCS_HomePage, 0.482, 0.293, 0.126, 0.044, 0.70, TEXT_JUSTIFY_RIGHT, "", 8315)
    set WCS_HomeHero = WCS_CreateText(WCS_HomePage, 0.482, 0.303, 0.130, 0.060, 0.70, TEXT_JUSTIFY_CENTER, "", 8311)
    // Bottom strip: most played heroes.
    call WCS_CreateCard(WCS_HomePage, 0.400, 0.226, 0.314, 0.062, "MOST PLAYED", 8320)
    set WCS_HomeTopEmpty = WCS_CreateText(WCS_HomePage, 0.400, 0.219, 0.200, 0.012, 0.58, TEXT_JUSTIFY_CENTER, WCS_MUTED + "No matches recorded yet|r", 8324)
    loop
        exitwhen slot >= WCS_TOP_HERO_COUNT
        set x = 0.290 + I2R(slot)*0.044
        set WCS_TopHeroButton[slot] = WCS_CreateIconButton(WCS_HomePage, x, 0.222, 0.024, 8330 + slot)
        set WCS_TopHeroIcon[slot] = WCS_CreateIcon(WCS_TopHeroButton[slot], WCS_TEX_EMPTY, 8340 + slot)
        set tooltipText = WUI_IconFrame(WCS_TopHeroButton[slot], WUI_ICON_FRAME)
        set WCS_TopHeroText[slot] = WCS_CreateText(WCS_HomePage, x, 0.201, 0.042, 0.010, 0.46, TEXT_JUSTIFY_CENTER, "", 8350 + slot)
        set WCS_TopHeroTooltipText[slot] = WCS_CreateTooltip(WCS_TopHeroButton[slot], 0.120, 0.038, 8360 + slot)
        set WCS_TopHeroTooltip[slot] = WCS_LastCreatedTooltip
        call BlzFrameSetVisible(WCS_TopHeroButton[slot], false)
        set slot = slot + 1
    endloop
    set tooltipText = null
endfunction

private function WCS_CreateHeroesPage takes nothing returns nothing
    local integer category = 0
    local integer slot = 0
    local integer row
    local integer column
    local real x
    local real y
    local framehandle tooltipText
    loop
        exitwhen category >= WCS_CATEGORY_COUNT
        set x = 0.264
        set y = 0.390 - I2R(category)*0.036
        set WCS_CategoryButton[category] = WCS_CreateIconButton(WCS_HeroesPage, x, y, 0.025, 8400 + category)
        // 4:1 franchise plates (same art as the hero pick).
        call BlzFrameSetSize(WCS_CategoryButton[category], WCS_S(0.064), WCS_S(0.016))
        set WCS_CategoryIcon[category] = WCS_CreateIcon(WCS_CategoryButton[category], WCS_CategoryTexture(category + 1), 8410 + category)
        // No hover tooltip: the logo already names the franchise (the box covered the next logo).
        set WCS_CategoryTooltip[category] = null
        call BlzTriggerRegisterFrameEvent(WCS_CategoryTrigger, WCS_CategoryButton[category], FRAMEEVENT_CONTROL_CLICK)
        set category = category + 1
    endloop
    loop
        exitwhen slot >= WCS_HERO_SLOT_COUNT
        set row = slot/WCS_HERO_COLUMN_COUNT
        set column = ModuloInteger(slot, WCS_HERO_COLUMN_COUNT)
        set x = 0.306 + I2R(column)*0.047
        set y = 0.390 - I2R(row)*0.043
        set WCS_HeroButton[slot] = WCS_CreateIconButton(WCS_HeroesPage, x, y + 0.004, 0.028, 9100 + slot)
        set WCS_HeroIcon[slot] = WCS_CreateIcon(WCS_HeroButton[slot], WCS_TEX_EMPTY, 9200 + slot)
        set tooltipText = WUI_IconFrame(WCS_HeroButton[slot], WUI_ICON_FRAME)
        set WCS_HeroName[slot] = WCS_CreateText(WCS_HeroesPage, x, y - 0.016, 0.045, 0.011, 0.56, TEXT_JUSTIFY_CENTER, "", 9300 + slot)
        // Short career line over the bottom of the icon: games / win rate.
        set WCS_HeroStatBack[slot] = BlzCreateFrameByType("BACKDROP", "WcsHeroStatBack", WCS_HeroButton[slot], "", 9500 + slot)
        call BlzFrameSetPoint(WCS_HeroStatBack[slot], FRAMEPOINT_BOTTOMLEFT, WCS_HeroButton[slot], FRAMEPOINT_BOTTOMLEFT, WCS_S(0.0020), WCS_S(0.0020))
        call BlzFrameSetPoint(WCS_HeroStatBack[slot], FRAMEPOINT_TOPRIGHT, WCS_HeroButton[slot], FRAMEPOINT_BOTTOMRIGHT, -WCS_S(0.0020), WCS_S(0.0110))
        call WUI_ThemeTexture(WCS_HeroStatBack[slot], WCS_TEX_BLACK, 0, true)
        call BlzFrameSetAlpha(WCS_HeroStatBack[slot], 200)
        call BlzFrameSetEnable(WCS_HeroStatBack[slot], false)
        set WCS_HeroStat[slot] = BlzCreateFrameByType("TEXT", "WcsHeroStat", WCS_HeroStatBack[slot], "", 9600 + slot)
        call BlzFrameSetAllPoints(WCS_HeroStat[slot], WCS_HeroStatBack[slot])
        call BlzFrameSetScale(WCS_HeroStat[slot], 0.62)
        call BlzFrameSetTextAlignment(WCS_HeroStat[slot], TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
        call BlzFrameSetEnable(WCS_HeroStat[slot], false)
        call BlzFrameSetVisible(WCS_HeroStatBack[slot], false)
        set WCS_HeroTooltipText[slot] = WCS_CreateTooltip(WCS_HeroButton[slot], 0.160, 0.055, 9400 + slot)
        set WCS_HeroTooltip[slot] = WCS_LastCreatedTooltip
        // Hidden until a category fills the slot (no placeholder icons on first open).
        call BlzFrameSetVisible(WCS_HeroButton[slot], false)
        call BlzFrameSetVisible(WCS_HeroName[slot], false)
        call BlzTriggerRegisterFrameEvent(WCS_HeroTrigger, WCS_HeroButton[slot], FRAMEEVENT_CONTROL_CLICK)
        set slot = slot + 1
    endloop
    set tooltipText = null
endfunction

private function WCS_CreateDetailPage takes nothing returns nothing
    local integer relationType = 0
    local integer slot = 0
    local integer index
    local integer card = 0
    local real x
    local real y
    local framehandle tooltipText
    // Header: icon, name, one-line summary.
    set WCS_DetailHeroIcon = BlzCreateFrameByType("BACKDROP", "WcsDetailHeroIcon", WCS_DetailPage, "", 8710)
    call BlzFrameSetPoint(WCS_DetailHeroIcon, FRAMEPOINT_CENTER, WCS_Anchor, FRAMEPOINT_BOTTOMLEFT, WCS_X(0.256), WCS_Y(0.392))
    call BlzFrameSetSize(WCS_DetailHeroIcon, WCS_S(0.032), WCS_S(0.032))
    set tooltipText = WUI_IconFrame(WCS_DetailHeroIcon, WUI_ICON_FRAME)
    set WCS_DetailHeroName = WCS_CreateText(WCS_DetailPage, 0.364, 0.399, 0.170, 0.018, 0.90, TEXT_JUSTIFY_LEFT, "", 8711)
    set WCS_DetailSubtitle = WCS_CreateText(WCS_DetailPage, 0.364, 0.384, 0.170, 0.010, 0.52, TEXT_JUSTIFY_LEFT, "", 8712)
    // Three stat cards across the old four-card span (ROUNDS removed; indices 0/2/3 kept).
    loop
        exitwhen card >= 4
        if card != 1 then
            set x = 0.29158 + I2R(IMaxBJ(card - 1, 0))*0.10867
            if card == 0 then
                call WCS_CreateCard(WCS_DetailPage, x, 0.336, 0.10417, 0.060, "MATCHES", 8700 + card*4)
            elseif card == 2 then
                call WCS_CreateCard(WCS_DetailPage, x, 0.336, 0.10417, 0.060, "AVERAGES", 8700 + card*4)
            else
                call WCS_CreateCard(WCS_DetailPage, x, 0.336, 0.10417, 0.060, "BEST", 8700 + card*4)
            endif
            set WCS_DetailCardLabels[card] = WCS_CreateText(WCS_DetailPage, x, 0.327, 0.092, 0.036, 0.52, TEXT_JUSTIFY_LEFT, "", 8720 + card)
            set WCS_DetailCardValues[card] = WCS_CreateText(WCS_DetailPage, x, 0.327, 0.092, 0.036, 0.52, TEXT_JUSTIFY_RIGHT, "", 8724 + card)
        endif
        set card = card + 1
    endloop
    // Kept for the old text paths (unused text, hidden).
    set WCS_DetailPersonal = WCS_DetailCardValues[0]
    set WCS_DetailAverage = WCS_DetailCardValues[2]
    set WCS_DetailBest = WCS_DetailCardValues[3]
    // Relations: four groups in a row under the cards.
    loop
        exitwhen relationType >= WCS_RELATION_ROW_COUNT
        set x = 0.278 + I2R(relationType)*0.0815
        call WCS_CreateCard(WCS_DetailPage, x, 0.276, 0.077, 0.044, WCS_RelationName(relationType), 8730 + relationType*4)
        set WCS_RelationTitle[relationType] = null
        set WCS_RelationEmpty[relationType] = WCS_CreateText(WCS_DetailPage, x, 0.270, 0.070, 0.010, 0.46, TEXT_JUSTIFY_CENTER, WCS_MUTED + "No data yet|r", 8790 + relationType)
        set slot = 0
        loop
            exitwhen slot >= WCS_RELATION_SLOT_COUNT
            set index = relationType*WCS_RELATION_SLOT_COUNT + slot
            set WCS_RelationButton[index] = WCS_CreateIconButton(WCS_DetailPage, x + I2R(slot - 2)*0.0142, 0.270, 0.0128, 8740 + index)
            set WCS_RelationText[index] = WCS_CreateText(WCS_DetailPage, x + I2R(slot - 2)*0.0142, 0.258, 0.0150, 0.007, 0.34, TEXT_JUSTIFY_CENTER, "", 8840 + index)
            set WCS_RelationIcon[index] = WCS_CreateIcon(WCS_RelationButton[index], WCS_TEX_EMPTY, 8770 + index)
            set tooltipText = WCS_CreateTooltip(WCS_RelationButton[index], 0.120, 0.034, 8800 + index)
            set WCS_RelationTooltipText[index] = tooltipText
            set WCS_RelationTooltip[index] = WCS_LastCreatedTooltip
            call BlzFrameSetScale(tooltipText, 0.70)
            call BlzFrameSetVisible(WCS_RelationButton[index], false)
            set slot = slot + 1
        endloop
        set relationType = relationType + 1
    endloop
    // Items: last match build (left) and best win rate (right).
    call WCS_CreateCard(WCS_DetailPage, 0.318, 0.218, 0.155, 0.060, "LAST MATCH BUILD", 8900)
    call WCS_CreateCard(WCS_DetailPage, 0.482, 0.218, 0.155, 0.060, "BEST WIN RATE", 8950)
    set WCS_DetailLastTitle = null
    set WCS_DetailBestItemsTitle = null
    set WCS_LastItemsEmpty = WCS_CreateText(WCS_DetailPage, 0.318, 0.212, 0.140, 0.010, 0.50, TEXT_JUSTIFY_CENTER, WCS_MUTED + "No data yet|r", 8904)
    set WCS_BestItemsEmpty = WCS_CreateText(WCS_DetailPage, 0.482, 0.212, 0.140, 0.010, 0.50, TEXT_JUSTIFY_CENTER, WCS_MUTED + "No data yet|r", 8954)
    set slot = 0
    loop
        exitwhen slot >= WCS_LAST_ITEM_COUNT
        set x = 0.318 + (I2R(slot) - 2.5)*0.0235
        set WCS_LastItemButton[slot] = WCS_CreateIconButton(WCS_DetailPage, x, 0.216, 0.0195, 8910 + slot)
        set WCS_LastItemIcon[slot] = WCS_CreateIcon(WCS_LastItemButton[slot], WCS_TEX_EMPTY, 8920 + slot)
        set WCS_LastItemText[slot] = WCS_CreateText(WCS_DetailPage, x, 0.198, 0.032, 0.008, 0.40, TEXT_JUSTIFY_CENTER, "", 8930 + slot)
        set tooltipText = WCS_CreateTooltip(WCS_LastItemButton[slot], 0.140, 0.040, 8940 + slot)
        set WCS_LastItemTooltipText[slot] = tooltipText
        set WCS_LastItemTooltip[slot] = WCS_LastCreatedTooltip
        call BlzFrameSetScale(tooltipText, 0.70)
        call BlzFrameSetVisible(WCS_LastItemButton[slot], false)
        set slot = slot + 1
    endloop
    set slot = 0
    loop
        exitwhen slot >= WCS_BEST_ITEM_COUNT
        set x = 0.482 + (I2R(slot) - 2.5)*0.0235
        set WCS_BestItemButton[slot] = WCS_CreateIconButton(WCS_DetailPage, x, 0.216, 0.0195, 8960 + slot)
        set WCS_BestItemIcon[slot] = WCS_CreateIcon(WCS_BestItemButton[slot], WCS_TEX_EMPTY, 8980 + slot)
        set WCS_BestItemText[slot] = WCS_CreateText(WCS_DetailPage, x, 0.198, 0.032, 0.008, 0.40, TEXT_JUSTIFY_CENTER, "", 9000 + slot)
        set tooltipText = WCS_CreateTooltip(WCS_BestItemButton[slot], 0.140, 0.040, 9020 + slot)
        set WCS_BestItemTooltipText[slot] = tooltipText
        set WCS_BestItemTooltip[slot] = WCS_LastCreatedTooltip
        call BlzFrameSetScale(tooltipText, 0.70)
        call BlzFrameSetVisible(WCS_BestItemButton[slot], false)
        set slot = slot + 1
    endloop
    set tooltipText = null
endfunction

private function WCS_NoticeBadge takes framehandle parent, string texture, integer context returns framehandle
    local framehandle badge = BlzCreateFrameByType("BACKDROP", "WcsNotice", parent, "", context)
    call BlzFrameSetPoint(badge, FRAMEPOINT_CENTER, parent, FRAMEPOINT_TOPRIGHT, -0.001, -0.002)
    call BlzFrameSetSize(badge, 0.010, 0.010)
    call BlzFrameSetTexture(badge, texture, 0, true)
    call BlzFrameSetLevel(badge, 103)
    call BlzFrameSetEnable(badge, false)
    call BlzFrameSetVisible(badge, false)
    return badge
endfunction

private function WCS_ScrollPin takes framehandle frame, real x, real y returns nothing
    call BlzFrameClearAllPoints(frame)
    call BlzFrameSetPoint(frame, FRAMEPOINT_CENTER, WCS_StyleScroll, FRAMEPOINT_BOTTOMLEFT, WCS_X(x), WCS_Y(y))
endfunction

// WCS_CreateText on the STYLES scroll anchor.
private function WCS_ScrollText takes framehandle parent, real x, real y, real width, real height, real scale, textaligntype horizontal, string value, integer context returns framehandle
    local framehandle result = BlzCreateFrameByType("TEXT", "WcsText", parent, "", context)
    local real shown = RMaxBJ(scale * WCS_ZOOM, WCS_MIN_TEXT)
    call WUI_AnchoredSetScale(result, shown)
    call WUI_AnchoredAt(result, WCS_StyleScroll, WCS_X(x), WCS_Y(y))
    call BlzFrameSetSize(result, WCS_S(width) * scale / shown, WCS_S(height) * scale / shown)
    call BlzFrameSetTextAlignment(result, TEXT_JUSTIFY_MIDDLE, horizontal)
    call BlzFrameSetEnable(result, false)
    call WUI_ThemeText(result, value)
    return result
endfunction

// One scroll row: shown only while it is fully inside the view (low..high = content y).
// 09.12f: a visibility holder only. It used to span the whole page (SetAllPoints) and sat
// over the wheel receiver, so the wheel never reached it; now it is a dot (children keep
// their own points on the scroll anchor) and disabled.
private function WCS_StyleGroupNew takes real low, real high returns framehandle
    local framehandle g = BlzCreateFrameByType("FRAME", "WcsStyleGroup", WCS_StylesPage, "", 9840 + WCS_StyleGroupCount)
    call BlzFrameSetPoint(g, FRAMEPOINT_CENTER, WCS_Anchor, FRAMEPOINT_BOTTOMLEFT, WCS_X(0.230), WCS_Y(0.200))
    call BlzFrameSetSize(g, 0.0001, 0.0001)
    call BlzFrameSetLevel(g, 2)
    set WCS_StyleGroup[WCS_StyleGroupCount] = g
    set WCS_StyleGroupLow[WCS_StyleGroupCount] = low
    set WCS_StyleGroupHigh[WCS_StyleGroupCount] = high
    set WCS_StyleGroupCount = WCS_StyleGroupCount + 1
    return g
endfunction

private function WCS_CreateThemeCard takes integer index, real x, string label, string texture, framehandle cards, framehandle buttons, framehandle status returns nothing
    local framehandle backdrop = WCS_CreateBackdrop(cards, x, 0.325, 0.137, 0.088, 255, 9730 + index)
    call WCS_ScrollPin(backdrop, x, 0.325)
    call WUI_ThemeTexture(backdrop, WUI_FILL_NORMAL, 0, true)
    // An enabled backdrop takes the mouse wheel (MusicPlayer's list relies on it).
    call BlzFrameSetEnable(backdrop, false)
    set backdrop = WCS_CreateBackdrop(cards, x, 0.325, 0.131, 0.082, 255, 9732 + index)
    call WCS_ScrollPin(backdrop, x, 0.325)
    call WUI_ThemeTexture(backdrop, texture, 0, true)
    call BlzFrameSetEnable(backdrop, false)
    set WCS_ThemeButton[index] = WCS_CreateTextButton(buttons, x, 0.264, 0.112, 0.028, label, 9734 + index)
    call WCS_ScrollPin(WCS_ThemeButton[index], x, 0.264)
    set WCS_ThemeStatus[index] = WCS_ScrollText(status, x, 0.239, 0.136, 0.018, 0.64, TEXT_JUSTIFY_CENTER, "", 9736 + index)
    call BlzTriggerRegisterFrameEvent(WCS_ThemeTrigger, WCS_ThemeButton[index], FRAMEEVENT_CONTROL_CLICK)
    call BlzTriggerRegisterFrameEvent(WCS_WheelTrigger, WCS_ThemeButton[index], FRAMEEVENT_MOUSE_WHEEL)
    set backdrop = null
endfunction

// Small card like the UI cards: preview picture, lock veil, gold edge + tick when worn.
private function WCS_CreateCosCard takes integer index, framehandle row, real x, real y returns nothing
    local framehandle b = BlzCreateFrameByType("BUTTON", "WcsCosButton", row, "WOSIconButtonTemplate", 9850 + index)
    local framehandle part
    call BlzFrameSetSize(b, WCS_S(0.044), WCS_S(0.044))
    call WCS_ScrollPin(b, x, y)
    set WCS_CosButton[index] = b
    set part = BlzCreateFrameByType("BACKDROP", "WcsCosBack", b, "", 9850 + index)
    call BlzFrameSetAllPoints(part, b)
    call WUI_ThemeTexture(part, WUI_FILL_NORMAL, 0, true)
    call BlzFrameSetEnable(part, false)
    set part = BlzCreateFrameByType("BACKDROP", "WcsCosPreview", b, "", 9850 + index)
    call BlzFrameSetPoint(part, FRAMEPOINT_TOPLEFT, b, FRAMEPOINT_TOPLEFT, 0.003, -0.003)
    call BlzFrameSetPoint(part, FRAMEPOINT_BOTTOMRIGHT, b, FRAMEPOINT_BOTTOMRIGHT, -0.003, 0.003)
    call BlzFrameSetTexture(part, WOS_CosPreview[index], 0, true)
    call BlzFrameSetEnable(part, false)
    set WCS_CosLock[index] = BlzCreateFrameByType("BACKDROP", "WcsCosLock", b, "", 9850 + index)
    call BlzFrameSetAllPoints(WCS_CosLock[index], b)
    call BlzFrameSetTexture(WCS_CosLock[index], "war3mapImported\\wos_cos_locked.blp", 0, true)
    call BlzFrameSetEnable(WCS_CosLock[index], false)
    set WCS_CosEdge[index] = WUI_GoldFrame("WcsCosEdge", b, 0.0032, 0.0)
    call BlzFrameSetVisible(WCS_CosEdge[index], false)
    set WCS_CosMark[index] = BlzCreateFrameByType("BACKDROP", "WcsCosMark", b, "", 9850 + index)
    call BlzFrameSetPoint(WCS_CosMark[index], FRAMEPOINT_CENTER, b, FRAMEPOINT_TOPRIGHT, -0.005, -0.005)
    call BlzFrameSetSize(WCS_CosMark[index], 0.013, 0.013)
    call BlzFrameSetTexture(WCS_CosMark[index], "UI\\WOS\\checked.blp", 0, true)
    call BlzFrameSetEnable(WCS_CosMark[index], false)
    call BlzFrameSetVisible(WCS_CosMark[index], false)
    set part = WCS_ScrollText(row, x, y - 0.030, 0.064, 0.012, 0.52, TEXT_JUSTIFY_CENTER, "|cffdbe7f3" + WOS_CosName[index] + "|r", 9850 + index)
    set WCS_CosTip[index] = WCS_CreateTooltip(b, 0.190, 0.062, 9880 + index)
    set WCS_CosTipBox[index] = WCS_LastCreatedTooltip
    call BlzTriggerRegisterFrameEvent(WCS_CosTrigger, b, FRAMEEVENT_CONTROL_CLICK)
    call BlzTriggerRegisterFrameEvent(WCS_WheelTrigger, b, FRAMEEVENT_MOUSE_WHEEL)
    set part = null
    set b = null
endfunction

// STYLES: interface themes on top, VIP effects and head attachments below (mouse wheel).
private function WCS_CreateStylesPage takes nothing returns nothing
    local framehandle g = null
    local framehandle part
    local framehandle cards
    local framehandle buttons
    local framehandle status
    local integer i = 0
    local integer n = 0
    local real y
    local real view = WCS_VIEW_TOP - WCS_VIEW_BOTTOM
    call WOS_CosInit()
    set WCS_CosTrigger = CreateTrigger()
    call TriggerAddAction(WCS_CosTrigger, function WCS_OnCosmetic)
    set WCS_WheelTrigger = CreateTrigger()
    call TriggerAddAction(WCS_WheelTrigger, function WCS_OnStyleWheel)
    // Empty spots of the page scroll too: a bare button under the content takes the wheel.
    set WCS_StyleWheel = BlzCreateFrameByType("BUTTON", "WcsStyleWheel", WCS_StylesPage, "", 9839)
    call BlzFrameSetPoint(WCS_StyleWheel, FRAMEPOINT_CENTER, WCS_Anchor, FRAMEPOINT_BOTTOMLEFT, WCS_X(0.400), WCS_Y((WCS_VIEW_TOP + WCS_VIEW_BOTTOM) * 0.5))
    call BlzFrameSetSize(WCS_StyleWheel, WCS_S(0.346), WCS_S(view))
    call BlzFrameSetAlpha(WCS_StyleWheel, 0)
    call BlzFrameSetLevel(WCS_StyleWheel, 1)
    call BlzFrameSetEnable(WCS_StyleWheel, true)
    call WUI_RegisterPassiveFocus(WCS_StyleWheel)
    call BlzTriggerRegisterFrameEvent(WCS_WheelTrigger, WCS_StyleWheel, FRAMEEVENT_MOUSE_WHEEL)
    set WCS_StyleScroll = BlzCreateFrameByType("FRAME", "WcsStyleScroll", WCS_StylesPage, "", 9838)
    call BlzFrameSetSize(WCS_StyleScroll, 0.001, 0.001)
    call BlzFrameSetPoint(WCS_StyleScroll, FRAMEPOINT_BOTTOMLEFT, WCS_Anchor, FRAMEPOINT_BOTTOMLEFT, 0.0, 0.0)
    call BlzFrameSetEnable(WCS_StyleScroll, false)

    set g = WCS_StyleGroupNew(0.391, 0.405)
    set part = WCS_ScrollText(g, 0.400, 0.398, 0.300, 0.012, 0.60, TEXT_JUSTIFY_CENTER, "|cffc9b98aINTERFACE|r", 9841)
    set cards = WCS_StyleGroupNew(0.281, 0.369)
    set buttons = WCS_StyleGroupNew(0.252, 0.276)
    set status = WCS_StyleGroupNew(0.230, 0.248)
    call WCS_CreateThemeCard(0, 0.327, "UI 1   Gold", "UI\\WOS\\ui-preview-gold.blp", cards, buttons, status)
    call WCS_CreateThemeCard(1, 0.473, "UI 2   Winter", "UI\\WOS\\ui-preview-winter.blp", cards, buttons, status)
    // 04.12: VIP matches count double toward the Winter UI unlock (SaveSystem_IsUIVip).
    set g = WCS_StyleGroupNew(0.198, 0.218)
    set part = WCS_ScrollText(g, 0.400, 0.208, 0.300, 0.020, 0.64, TEXT_JUSTIFY_CENTER, "|cffffd36bVIP & hero buyers:|r |cffdbe7f3matches count x2 toward UI 2 Winter|r", 9738)

    set g = WCS_StyleGroupNew(0.172, 0.186)
    set part = WCS_ScrollText(g, 0.400, 0.179, 0.330, 0.012, 0.60, TEXT_JUSTIFY_CENTER, "|cffc9b98aEFFECTS|r   |cff8a96a3click to wear, click again to take it off|r", 9842)
    loop
        exitwhen i >= WOS_COS_COUNT
        if not WOS_CosHead[i] then
            set y = 0.140 - I2R(n / 5) * 0.066
            if ModuloInteger(n, 5) == 0 then
                set g = WCS_StyleGroupNew(y - 0.036, y + 0.022)
            endif
            call WCS_CreateCosCard(i, g, 0.268 + I2R(ModuloInteger(n, 5)) * 0.066, y)
            set n = n + 1
        endif
        set i = i + 1
    endloop
    // Header under the names of the last effects row (row low = y - 0.036).
    set y = 0.140 - I2R((n + 4) / 5 - 1) * 0.066 - 0.050
    set g = WCS_StyleGroupNew(y - 0.007, y + 0.007)
    set part = WCS_ScrollText(g, 0.400, y, 0.330, 0.012, 0.60, TEXT_JUSTIFY_CENTER, "|cffc9b98aATTACHMENTS|r   |cff8a96a3head - worn together with an effect|r", 9843)
    set y = y - 0.040
    set i = 0
    set n = 0
    loop
        exitwhen i >= WOS_COS_COUNT
        if WOS_CosHead[i] then
            if ModuloInteger(n, 5) == 0 then
                if n > 0 then
                    set y = y - 0.066
                endif
                set g = WCS_StyleGroupNew(y - 0.036, y + 0.022)
            endif
            call WCS_CreateCosCard(i, g, 0.268 + I2R(ModuloInteger(n, 5)) * 0.066, y)
            set n = n + 1
        endif
        set i = i + 1
    endloop
    set WCS_StyleScrollMax = RMaxBJ(0.0, WCS_VIEW_BOTTOM - (y - 0.036))
    set WCS_StyleSteps = R2I(WCS_StyleScrollMax / WCS_SCROLL_STEP + 0.999)

    // 09.12f: the same gold slider as the shop / music list: drag the thumb or click the track.
    if WUI_HasFrameDefinitions() then
        set WCS_StyleSlider = WUI_ThemeCreate("WOSVerticalSlider", WCS_StylesPage, 0, 9844)
    endif
    if WCS_StyleSlider == null then
        set WCS_StyleSlider = BlzCreateFrameByType("SLIDER", "WcsStyleSlider", WCS_StylesPage, "QuestMainListScrollBar", 9844)
    endif
    call BlzFrameSetPoint(WCS_StyleSlider, FRAMEPOINT_CENTER, WCS_Anchor, FRAMEPOINT_BOTTOMLEFT, WCS_X(0.566), WCS_Y((WCS_VIEW_TOP + WCS_VIEW_BOTTOM) * 0.5))
    call BlzFrameSetSize(WCS_StyleSlider, WCS_S(0.009), WCS_S(view))
    call WUI_FrameSetMinMaxValue(WCS_StyleSlider, 0.0, I2R(WCS_StyleSteps))
    call BlzFrameSetStepSize(WCS_StyleSlider, 1.0)
    call WUI_FrameSetValue(WCS_StyleSlider, I2R(WCS_StyleSteps))
    call BlzFrameSetLevel(WCS_StyleSlider, 20)
    set WCS_SliderTrigger = CreateTrigger()
    call TriggerAddAction(WCS_SliderTrigger, function WCS_OnStyleSlider)
    call BlzTriggerRegisterFrameEvent(WCS_SliderTrigger, WCS_StyleSlider, FRAMEEVENT_SLIDER_VALUE_CHANGED)
    set WCS_StyleHint = WCS_CreateText(WCS_StylesPage, 0.400, 0.1905, 0.300, 0.010, 0.50, TEXT_JUSTIFY_CENTER, "|cff8a96a3scroll down: effects & attachments|r", 9846)
    call BlzFrameSetEnable(WCS_StyleHint, false)
    call WCS_StyleApplyScroll()
    set part = null
    set g = null
    set cards = null
    set buttons = null
    set status = null
endfunction

private function WCS_CreateAchRow takes integer index returns nothing
    local real y = WCS_AchRowY(index)
    local framehandle part = WCS_CreateBackdrop(WCS_AchPage, 0.400, y, 0.336, 0.060, 215, 9800 + index * 10)
    call BlzFrameSetEnable(part, false)
    // Progress bar on the row's background (width = progress), under the texts.
    set WCS_AchFill[index] = BlzCreateFrameByType("BACKDROP", "WcsAchFill", WCS_AchPage, "", 9801 + index * 10)
    call BlzFrameSetTexture(WCS_AchFill[index], WCS_TEX_ACH_FILL, 0, true)
    call BlzFrameSetEnable(WCS_AchFill[index], false)
    call BlzFrameSetVisible(WCS_AchFill[index], false)
    set part = BlzCreateFrameByType("FRAME", "WcsAchEdgeOwner", WCS_AchPage, "", 9802 + index * 10)
    call BlzFrameSetPoint(part, FRAMEPOINT_CENTER, WCS_Anchor, FRAMEPOINT_BOTTOMLEFT, WCS_X(0.400), WCS_Y(y))
    call BlzFrameSetSize(part, WCS_S(0.336), WCS_S(0.060))
    call BlzFrameSetEnable(part, false)
    call WUI_GoldFrame("WcsAchEdge", part, 0.0024, 0.0)
    set part = WCS_CreateBackdrop(WCS_AchPage, 0.257, y, 0.040, 0.040, 255, 9803 + index * 10)
    call BlzFrameSetTexture(part, WCS_AchIcon(index), 0, true)
    call BlzFrameSetEnable(part, false)
    set part = WCS_CreateText(WCS_AchPage, 0.372, y + 0.017, 0.176, 0.014, 0.66, TEXT_JUSTIFY_LEFT, "|cffffd36b" + WCS_AchTitle(index) + "|r", 9804 + index * 10)
    call BlzFrameSetEnable(part, false)
    set part = WCS_CreateText(WCS_AchPage, 0.372, y - 0.001, 0.176, 0.020, 0.54, TEXT_JUSTIFY_LEFT, "|cffb8c0cc" + WCS_AchText(index) + "|r", 9805 + index * 10)
    call BlzFrameSetEnable(part, false)
    set part = WCS_CreateText(WCS_AchPage, 0.372, y - 0.020, 0.176, 0.012, 0.54, TEXT_JUSTIFY_LEFT, "|cff8a96a3Reward:|r |cff76d7a8" + WCS_AchReward(index) + "|r", 9806 + index * 10)
    call BlzFrameSetEnable(part, false)
    set WCS_AchProgress[index] = WCS_CreateText(WCS_AchPage, 0.522, y + 0.008, 0.080, 0.018, 0.80, TEXT_JUSTIFY_CENTER, "", 9807 + index * 10)
    call BlzFrameSetEnable(WCS_AchProgress[index], false)
    set WCS_AchState[index] = WCS_CreateText(WCS_AchPage, 0.522, y - 0.013, 0.080, 0.012, 0.54, TEXT_JUSTIFY_CENTER, "", 9808 + index * 10)
    call BlzFrameSetEnable(WCS_AchState[index], false)
    set part = null
endfunction

private function WCS_CreateAchievementsPage takes nothing returns nothing
    local integer i = 0
    local framehandle part
    set WCS_AchPage = BlzCreateFrameByType("FRAME", "WcsAchPage", WCS_Main, "", 9799)
    call BlzFrameSetAllPoints(WCS_AchPage, WCS_Main)
    call BlzFrameSetLevel(WCS_AchPage, 1)
    call BlzFrameSetVisible(WCS_AchPage, false)
    loop
        exitwhen i >= WCS_ACH_COUNT
        call WCS_CreateAchRow(i)
        set i = i + 1
    endloop
    set part = WCS_CreateText(WCS_AchPage, 0.400, 0.205, 0.320, 0.014, 0.56, TEXT_JUSTIFY_CENTER, "|cff8a96a3Rewards appear in|r |cffc9b98aSTYLES|r|cff8a96a3. Progress is saved on this PC.|r", 9798)
    call BlzFrameSetEnable(part, false)
    set part = null
endfunction

// Unlock toast under the top bar (fades in from above, then out).
private function WCS_CreateToast takes nothing returns nothing
    local framehandle part
    set WCS_Toast = WUI_Panel("WcsAchToast", WUI_GetRoot(), 0.250, 0.048)
    call BlzFrameSetAbsPoint(WCS_Toast, FRAMEPOINT_CENTER, 0.400, 0.462)
    call BlzFrameSetLevel(WCS_Toast, 40)
    call BlzFrameSetEnable(WCS_Toast, false)
    call WUI_GoldFrame("WcsAchToastEdge", WCS_Toast, 0.0030, 0.0060)
    set WCS_ToastIcon = BlzCreateFrameByType("BACKDROP", "WcsAchToastIcon", WCS_Toast, "", 0)
    call BlzFrameSetPoint(WCS_ToastIcon, FRAMEPOINT_LEFT, WCS_Toast, FRAMEPOINT_LEFT, 0.008, 0.0)
    call BlzFrameSetSize(WCS_ToastIcon, 0.034, 0.034)
    call BlzFrameSetEnable(WCS_ToastIcon, false)
    set part = BlzCreateFrameByType("TEXT", "WcsAchToastHead", WCS_Toast, "", 0)
    call BlzFrameSetPoint(part, FRAMEPOINT_TOPLEFT, WCS_Toast, FRAMEPOINT_TOPLEFT, 0.050, -0.006)
    call BlzFrameSetSize(part, 0.190, 0.010)
    call BlzFrameSetFont(part, "Fonts\\FRIZQT__.TTF", 0.0078, 0)
    call BlzFrameSetTextAlignment(part, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_LEFT)
    call BlzFrameSetEnable(part, false)
    call WUI_ThemeText(part, "|cffc9b98aACHIEVEMENT UNLOCKED|r")
    set WCS_ToastTitle = BlzCreateFrameByType("TEXT", "WcsAchToastTitle", WCS_Toast, "", 0)
    call BlzFrameSetPoint(WCS_ToastTitle, FRAMEPOINT_LEFT, WCS_Toast, FRAMEPOINT_LEFT, 0.050, 0.001)
    call BlzFrameSetSize(WCS_ToastTitle, 0.190, 0.016)
    call BlzFrameSetFont(WCS_ToastTitle, "Fonts\\FRIZQT__.TTF", 0.0125, 0)
    call BlzFrameSetTextAlignment(WCS_ToastTitle, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_LEFT)
    call BlzFrameSetEnable(WCS_ToastTitle, false)
    set WCS_ToastReward = BlzCreateFrameByType("TEXT", "WcsAchToastReward", WCS_Toast, "", 0)
    call BlzFrameSetPoint(WCS_ToastReward, FRAMEPOINT_BOTTOMLEFT, WCS_Toast, FRAMEPOINT_BOTTOMLEFT, 0.050, 0.006)
    call BlzFrameSetSize(WCS_ToastReward, 0.190, 0.010)
    call BlzFrameSetFont(WCS_ToastReward, "Fonts\\FRIZQT__.TTF", 0.0078, 0)
    call BlzFrameSetTextAlignment(WCS_ToastReward, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_LEFT)
    call BlzFrameSetEnable(WCS_ToastReward, false)
    call BlzFrameSetVisible(WCS_Toast, false)
    set WCS_ToastTimer = CreateTimer()
    set part = null
endfunction

private function WCS_CreateUI takes nothing returns nothing
    local framehandle gameUI = WUI_GetRoot()
    local integer pid = 0
    local trigger styles = CreateTrigger()
    local trigger themeChat = CreateTrigger()
    local trigger achTab = null
    local trigger sync = null
    local trigger snowTest = null
    set WCS_Anchor = BlzCreateFrameByType("FRAME", "WcsAnchor", gameUI, "", 8199)
    call BlzFrameSetSize(WCS_Anchor, 0.001, 0.001)
    call BlzFrameSetAbsPoint(WCS_Anchor, FRAMEPOINT_BOTTOMLEFT, 0.000, 0.000)
    call BlzFrameSetEnable(WCS_Anchor, false)
    set WCS_OpenButton = WCS_CreateIconButton(gameUI, WUI_TopActionX(2), WUI_TOP_ICON_Y, WUI_TOP_ICON_SIZE, 8200)
    // Top-bar position is screen space, not the zoomed career window space.
    // 14.12 UI Modern feedback 5: square tile under the glyph like every top-row icon.
    call WUI_PlaceRight(WCS_OpenButton, WUI_TopActionOffset(2), WUI_TOP_ICON_Y, WUI_TOP_ICON_SIZE, WUI_TOP_ICON_SIZE)
    call WUI_TopIconTile(WCS_OpenButton)
    call WUI_RegisterTopControl(WCS_OpenButton)
    // 13.12 UI Modern: the icon row has no captions - the name is in the tooltip.
    call WUI_TooltipBelowLeft(WCS_OpenButton, "|cfff4f8fcUI|r|nCareer, achievements and cosmetics.")

    set WCS_OpenIcon = WCS_CreateIcon(WCS_OpenButton, WCS_TEX_OPEN, 8201)
    call WUI_TopIconInset(WCS_OpenButton, WCS_OpenIcon)
    call BlzFrameSetVisible(WCS_OpenButton, false)
    call BlzFrameSetLevel(WCS_OpenButton, 100)
    call BlzFrameSetLevel(WCS_OpenIcon, 101)
    call BlzFrameSetEnable(WCS_OpenIcon, false)
    set WCS_UIVisitBadge = WCS_NoticeBadge(WCS_OpenButton, "UI\\WOS\\ui-notice-red.blp", 9720)
    set WCS_UIUnlockBadge = WCS_NoticeBadge(WCS_OpenButton, "UI\\WOS\\ui-notice-gold.blp", 9721)

    set WCS_Main = WUI_Window("WOSCareerWindow", gameUI, 0, 8210)
    call WUI_RegisterWindowPart(10, WCS_Main)
    // 09.12b: rises from below the bottom menu to its place and sinks back (shop ease).
    // 09.12c: native HUD surfaces are SIMPLEFRAMEs and every FRAME window draws over them,
    // so the window cannot pass under the HUD: slide the anchor without polling the alpha of every achievement and cosmetic.
    call WUI_AnimSetDrop(WCS_Main, WCS_Anchor, 3, 0.000, 0.000, 0.000, -0.045, true)
    call WUI_RegisterRangeCover(WCS_Main)
    call BlzFrameSetPoint(WCS_Main, FRAMEPOINT_CENTER, WCS_Anchor, FRAMEPOINT_BOTTOMLEFT, WCS_PANEL_X, WCS_PANEL_Y)
    call BlzFrameSetSize(WCS_Main, WCS_PANEL_WIDTH, WCS_PANEL_HEIGHT)
    set WCS_CloseIcon = WUI_OrnateWindow("WOSCareerMetal", WCS_Main, 0.024)
    // КРИТИЧНО: панель изначально всегда скрыта.
call BlzFrameSetVisible(WCS_Main, false)
    set WCS_Title = WCS_CreateText(WCS_Main, 0.513, 0.432, 0.104, 0.018, 0.68, TEXT_JUSTIFY_CENTER, "|cffffd36bCAREER STATISTICS|r", 8211)

    // Shop-style close button: graphite fill, gold X, gold hairline.
    set WCS_CloseButton = BlzCreateFrameByType("BUTTON", "WcsCloseButton", WCS_Main, "", 8212)
    call BlzFrameSetPoint(WCS_CloseButton, FRAMEPOINT_CENTER, WCS_Anchor, FRAMEPOINT_BOTTOMLEFT, WCS_PANEL_X + WCS_PANEL_WIDTH * 0.5 - 0.016, WCS_PANEL_Y + WCS_PANEL_HEIGHT * 0.5 - 0.016)
    call BlzFrameSetSize(WCS_CloseButton, 0.016, 0.016)
    set WCS_CloseIcon = WCS_CreateIcon(WCS_CloseButton, WUI_FILL_NORMAL, 8213)
    set WCS_CloseIcon = BlzCreateFrameByType("BACKDROP", "WcsCloseGlyph", WCS_CloseButton, "", 8215)
    call BlzFrameSetPoint(WCS_CloseIcon, FRAMEPOINT_TOPLEFT, WCS_CloseButton, FRAMEPOINT_TOPLEFT, 0.003, -0.003)
    call BlzFrameSetPoint(WCS_CloseIcon, FRAMEPOINT_BOTTOMRIGHT, WCS_CloseButton, FRAMEPOINT_BOTTOMRIGHT, -0.003, 0.003)
    call WUI_ThemeTexture(WCS_CloseIcon, "UI\\WOS\\glyph-close.blp", 0, true)
    call BlzFrameSetEnable(WCS_CloseIcon, false)
    call WUI_GoldFrame("WcsCloseEdge", WCS_CloseButton, 0.0026, 0.0000)
    // 09.12e: four tabs (ACHIEVEMENTS added); the title moved right and lost "WOS2".
    set WCS_HomeButton = WCS_CreateTextButton(WCS_Main, 0.250, 0.430, 0.046, 0.024, "HOME", 8214)
    set WCS_HeroesButton = WCS_CreateTextButton(WCS_Main, 0.302, 0.430, 0.054, 0.024, "HEROES", 8216)
    set WCS_StylesButton = WCS_CreateTextButton(WCS_Main, 0.357, 0.430, 0.052, 0.024, "STYLES", 9722)
    set WCS_AchButton = WCS_CreateTextButton(WCS_Main, 0.425, 0.430, 0.080, 0.024, "ACHIEVEMENTS", 9797)
    set WCS_StylesBadge = WCS_NoticeBadge(WCS_StylesButton, "UI\\WOS\\ui-notice-gold.blp", 9723)
    set WCS_HomePage = BlzCreateFrameByType("FRAME", "WcsHomePage", WCS_Main, "", 8230)
    set WCS_HeroesPage = BlzCreateFrameByType("FRAME", "WcsHeroesPage", WCS_Main, "", 8231)
    set WCS_DetailPage = BlzCreateFrameByType("FRAME", "WcsDetailPage", WCS_Main, "", 8232)
    set WCS_StylesPage = BlzCreateFrameByType("FRAME", "WcsStylesPage", WCS_Main, "", 9724)
    call BlzFrameSetAllPoints(WCS_StylesPage, WCS_Main)
    call BlzFrameSetLevel(WCS_StylesPage, 1)
    call BlzFrameSetVisible(WCS_StylesPage, false)
    call BlzFrameSetAllPoints(WCS_HomePage, WCS_Main)
    call BlzFrameSetAllPoints(WCS_HeroesPage, WCS_Main)
    call BlzFrameSetAllPoints(WCS_DetailPage, WCS_Main)
    call BlzFrameSetLevel(WCS_HomePage, 1)
    call BlzFrameSetLevel(WCS_HeroesPage, 1)
    call BlzFrameSetLevel(WCS_DetailPage, 1)

    // Navigation is deliberately above every page container so pages cannot
    // intercept HOME, HEROES, or CLOSE mouse events.
    call BlzFrameSetLevel(WCS_Title, 90)
    call BlzFrameSetLevel(WCS_HomeButton, 100)
    call BlzFrameSetLevel(WCS_HeroesButton, 100)
    call BlzFrameSetLevel(WCS_StylesButton, 100)
    call BlzFrameSetLevel(WCS_AchButton, 100)
    call BlzFrameSetLevel(WCS_CloseButton, 100)
    call BlzFrameSetLevel(WCS_CloseIcon, 101)

    set WCS_OpenTrigger = CreateTrigger()
    set WCS_CloseTrigger = CreateTrigger()
    set WCS_HomeTrigger = CreateTrigger()
    set WCS_HeroesTrigger = CreateTrigger()
    set WCS_CategoryTrigger = CreateTrigger()
    set WCS_HeroTrigger = CreateTrigger()
    set WCS_HotkeyTrigger = CreateTrigger()
    call BlzTriggerRegisterFrameEvent(WCS_OpenTrigger, WCS_OpenButton, FRAMEEVENT_CONTROL_CLICK)
    call BlzTriggerRegisterFrameEvent(WCS_CloseTrigger, WCS_CloseButton, FRAMEEVENT_CONTROL_CLICK)
    call BlzTriggerRegisterFrameEvent(WCS_HomeTrigger, WCS_HomeButton, FRAMEEVENT_CONTROL_CLICK)
    call BlzTriggerRegisterFrameEvent(WCS_HeroesTrigger, WCS_HeroesButton, FRAMEEVENT_CONTROL_CLICK)
    call TriggerAddAction(WCS_OpenTrigger, function WCS_OnOpen)
    call TriggerAddAction(WCS_CloseTrigger, function WCS_OnClose)
    call TriggerAddAction(WCS_HomeTrigger, function WCS_OnHome)
    call TriggerAddAction(WCS_HeroesTrigger, function WCS_OnHeroes)
    call TriggerAddAction(WCS_CategoryTrigger, function WCS_OnCategory)
    call TriggerAddAction(WCS_HeroTrigger, function WCS_OnHero)
    call TriggerAddAction(WCS_HotkeyTrigger, function WCS_OnHotkey)
    call WUI_RegisterHotkeyEx(WUI_HOTKEY_CAREER, WCS_HotkeyTrigger, OSKEY_F5, "F5", false, WUI_HiddenHotkeyParent(), WUI_HiddenHotkeyParent(), true)

    set WCS_ThemeTrigger = CreateTrigger()
    call TriggerAddAction(WCS_ThemeTrigger, function WCS_OnTheme)
    call BlzTriggerRegisterFrameEvent(styles, WCS_StylesButton, FRAMEEVENT_CONTROL_CLICK)
    call TriggerAddAction(styles, function WCS_OnStyles)
    call TriggerAddAction(themeChat, function WCS_OnThemeChat)
    call WCS_CreateStylesPage()
    call WCS_CreateAchievementsPage()
    call WCS_CreateToast()
    set achTab = CreateTrigger()
    call BlzTriggerRegisterFrameEvent(achTab, WCS_AchButton, FRAMEEVENT_CONTROL_CLICK)
    call TriggerAddAction(achTab, function WCS_OnAchievements)
    set sync = CreateTrigger()
    call TriggerAddAction(sync, function WCS_OnSync)
    set snowTest = CreateTrigger()
    call TriggerAddAction(snowTest, function WCS_OnSnowTest)
    call SaveSystem_BindUIProfile(WCS_UIVisitBadge, WCS_UIUnlockBadge, WCS_StylesBadge, WCS_ThemeButton[1], WCS_ThemeStatus[0], WCS_ThemeStatus[1])
    call WCS_CreateHomePage()
    call WCS_CreateHeroesPage()
    call WCS_CreateDetailPage()
    loop
        exitwhen pid >= WCS_PLAYER_COUNT
        set WCS_Page[pid] = 0
        set WCS_Category[pid] = 1
        set WCS_DetailHeroId[pid] = 0
        set WCS_IsOpen[pid] = false
        set pid = pid + 1
    endloop
    // Initial visibility is also applied per client without storing
    // GetLocalPlayer() in any variable.
    set pid = 0
    loop
        exitwhen pid >= WCS_PLAYER_COUNT
        if GetLocalPlayer() == Player(pid) then
            if GetPlayerId(GetLocalPlayer()) < WCS_PLAYER_COUNT then
    call BlzFrameSetVisible(WCS_OpenButton, true)
else

    call BlzFrameSetVisible(WCS_OpenButton, false)
    call BlzFrameSetVisible(WCS_Main, false)
endif
        endif
        set pid = pid + 1
    endloop
    set pid = 0
    loop
        exitwhen pid >= bj_MAX_PLAYER_SLOTS
        call TriggerRegisterPlayerChatEvent(themeChat, Player(pid), "-ui1", true)
        call TriggerRegisterPlayerChatEvent(themeChat, Player(pid), "-ui2", true)
        call TriggerRegisterPlayerChatEvent(snowTest, Player(pid), "-snow ", false)
        call BlzTriggerRegisterPlayerSyncEvent(sync, Player(pid), WCS_SYNC_PREFIX, false)
        set pid = pid + 1
    endloop
    set styles = null
    set themeChat = null
    set achTab = null
    set sync = null
    set snowTest = null
    set gameUI = null
endfunction

private function WCS_StartUI takes nothing returns nothing
    call WCS_CreateUI()
    // MyHeroIdInit fills all pages atomically from the map's 1-second trigger.
    // Retry until at least one real ID exists and no pick/ban has written 12.
    set WCS_CatalogTimer = CreateTimer()
    call TimerStart(WCS_CatalogTimer, 0.10, true, function WCS_CatalogTick)
endfunction

private function WCS_Init takes nothing returns nothing
    call WUI_OnReady(function WCS_StartUI)
endfunction

endlibrary
