library WOSUI initializer WUI_Init requires EnvironmentRoundRules

// Normal FRAME root only. Native SIMPLEFRAME commands/items keep their own tree.
globals

    private hashtable WUI_ThemeAssets = InitHashtable()
    private hashtable WUI_ThemeSlots = InitHashtable()
    private integer WUI_ThemeCount = 0
    private framehandle array WUI_ThemeFrame
    private framehandle array WUI_ThemeTemplateOwner
    private framehandle WUI_ThemeBindingOwner = null
    private string array WUI_ThemeBaseTexture
    private string array WUI_ThemeWinterTexture
    private integer array WUI_ThemeTextureFlags
    private boolean array WUI_ThemeTextureBlend
    private string array WUI_ThemeLabel
    private boolean WUI_ThemeWinter = false
    private timer WUI_ThemeEscTimer = CreateTimer()
    private boolean WUI_EscCached = false
    private framehandle array WUI_EscBack
    private framehandle array WUI_EscText
    private trigger WUI_PassiveFocusClick = null
    private hashtable WUI_PassiveFocusFrames = InitHashtable()
    private leaderboard WUI_ServiceBoard = null
    constant real WUI_AREA_TRANSITION_TIME = 0.85
    private constant real WUI_AreaWipeStep = 0.01
    private constant real WUI_AreaWipeIn = 0.18
    private constant real WUI_AreaWipeOut = 0.58
    private constant integer WUI_AreaWipeTicks = 85
    private timer WUI_AreaWipeTimer = CreateTimer()
    private integer array WUI_AreaWipeAge
    private boolean WUI_AreaWipeRunning = false
    // 09.12f: the right-to-left WOS sweep is the default again (3 light frames);
    // "-anim" switches to the static centre fade (and back).
    private boolean WUI_AreaWipeReduced = false
    private framehandle WUI_AreaWipeVeil = null
    private framehandle WUI_AreaWipeRim = null
    private framehandle WUI_AreaWipeLogo = null

    private framehandle WUI_Root = null
    private framehandle WUI_SimpleRoot = null
    private boolean WUI_FrameDefinitionsReady = false
    private boolean WUI_MusicDefinitionsReady = false
    private boolean WUI_ChargeDefinitionsReady = false
    private boolean WUI_TopVisible = true
    private framehandle WUI_TopActionOwner = null
    private integer WUI_RightDockCount = 0
    private framehandle array WUI_RightDockFrame
    private real array WUI_RightDockOffset
    private real array WUI_RightDockY
    private real array WUI_RightDockWidth
    private real array WUI_RightDockHeight
    private real WUI_RightViewport = 0.00
    private integer WUI_TopControlCount = 0
    private framehandle array WUI_TopControl
    private framehandle WUI_NativeBack = null
    private framehandle array WUI_EmptyAbility
    private framehandle array WUI_EmptyItem
    private hashtable WUI_ProgressKeys = InitHashtable()
    private integer WUI_ProgressCount = 0
    private framehandle array WUI_ProgressPanel
    private framehandle array WUI_ProgressCaption
    private framehandle array WUI_ProgressIcon
    private constant integer WUI_PROGRESS_ROSTER_SLOTS = 10
    private constant real WUI_PROGRESS_ROSTER_HEIGHT = 0.018
    private integer array WUI_ProgressRosterCount
    private integer array WUI_ProgressRosterType
    private framehandle array WUI_ProgressRosterIcon
    private boolean array WUI_ProgressPersistent
    private string array WUI_ProgressTitle
    private string array WUI_ProgressRawTitle
    // Hero meters are fed every 0.03 s by many loops: write natives only on change.
    private real array WUI_ProgressLastTotal
    private real array WUI_ProgressLastValue
    // Game time before which a hero meter fill is not redrawn again (0.10 s gate).
    private real array WUI_ProgressNextWrite
    private real array WUI_ProgressNextText
    private integer array WUI_ProgressTextKey
    private string array WUI_ProgressLastText
    private boolean array WUI_ProgressPublic
    private framehandle array WUI_ProgressBar
    private framehandle array WUI_ProgressValue
    private integer array WUI_ProgressOwner
    private unit array WUI_ProgressHero
    private integer array WUI_ProgressFresh
    private real array WUI_ProgressTime
    private integer array WUI_ProgressBuff
    private string array WUI_ProgressKey
    private unit array WUI_ProgressSubject
    private timer WUI_BootTimer = CreateTimer()
    private boolean WUI_Ready = false
    private constant real WUI_STAGE_PERIOD = 0.0625
    private timer WUI_ReadyDrainTimer = CreateTimer()
    private integer WUI_ReadyDrainIndex = 1
    private boolean WUI_ReadyDrainDone = false
    // Deferred startup builders still running (scoreboard rows, damage stats, tooltips).
    private integer WUI_StartupPending = 0
    private integer WUI_ReadyCount = 0
    private trigger array WUI_ReadyOwner
    // 09.12c: every owner runs in its own thread (own op limit). The second
    // action marks a finished owner; an owner killed by the op limit never
    // reaches it and is reported once all owners ran.
    private boolean WUI_ReadyOk = false
    private string WUI_ReadyFailed = ""
    private timer WUI_DockTimer = CreateTimer()
    // Checkpoint 24: the engine re-anchors the stock tooltip box on every show
    // (it then stretched to the right edge); a local fast timer pins it back.
    private timer WUI_TipTimer = CreateTimer()
    private boolean WUI_CoverClosed = false
    private hashtable WUI_DockKeys = InitHashtable()
    private integer WUI_DockCount = 0
    private framehandle array WUI_DockFrame
    private framehandle array WUI_DockLabel
    private integer array WUI_DockOwner
    private integer array WUI_DockKind
    private boolean array WUI_DockPlaced
    private real array WUI_DockX
    private real array WUI_DockY
    private framehandle WUI_TestPanel = null
    // 09.12b: page-wipe swap callbacks (created with their panels, synchronous).
    private trigger WUI_TestWipeTrig = null
    private trigger WUI_InfoWipeTrig = null
    private framehandle WUI_TestToggle = null
    private framehandle WUI_TestText = null
    private framehandle WUI_TestPrevious = null
    private framehandle WUI_TestNext = null
    private framehandle WUI_TestPageLabel = null
    private string array WUI_TestPage
    private integer WUI_TestPageIndex = 0
    // Checkpoint 27: wheel scrolls lines inside a page; pages change by buttons.
    private constant integer WUI_TEST_PAGES = 5
    private constant integer WUI_TEST_ROWS = 23
    private constant integer WUI_TEST_CHARS = 34
    private string array WUI_TestLine
    private integer array WUI_TestLineCount
    private integer WUI_TestOffset = 0
    private framehandle WUI_TestSlider = null
    private boolean WUI_TestSliderUpdating = false
    private integer WUI_TestEcho = 0
    private integer WUI_TestSliderMax = -1
    private integer WUI_TestSliderValue = -1
    private boolean WUI_TestOpen = false
    private boolean WUI_TestEnabled = false
    private integer WUI_RangeCoverCount = 0
    private framehandle array WUI_RangeCover
    private integer WUI_ModalCount = 0
    private framehandle array WUI_Modal
    private framehandle array WUI_Command
    // Stock cooldown sprite (child 0) of each command button, cached synchronously.
    private framehandle array WUI_CommandCD
    // Same for the six inventory buttons.
    private framehandle array WUI_ItemCD
    // Tas charge boxes on command/item buttons (never a cooldown sprite).
    private framehandle array WUI_ChargeBox
    private integer WUI_ChargeBoxCount = 0
    private constant boolean WUI_PIN_NATIVE_COOLDOWN = false
    private framehandle array WUI_Item
    private framehandle array WUI_System
    private framehandle WUI_SystemBar = null
    private framehandle array WUI_HeroButton
    private framehandle array WUI_MinimapButton
    private framehandle array WUI_HelpTarget
    private framehandle WUI_Menu = null
    private framehandle WUI_MenuLabel = null
    private framehandle WUI_MenuIcon = null
    private framehandle WUI_MenuBack = null
    private framehandle WUI_MenuCompactStyle = null
    private framehandle WUI_Orders = null
    // Orders drawer handle (move/stop/hold/attack/patrol). Hidden while false;
    // set to true to bring the tab back. Hotkeys keep working either way.
    boolean WUI_SHOW_ORDERS = false
    // Checkpoint 22: "Restart" button in the top-left corner (same as
    // Menu > End Game > Restart). Shown only when Player 1 plays alone (no
    // other human players). Set to false to hide it completely.
    boolean WUI_SHOW_RESTART = true
    private framehandle WUI_Restart = null
    // Gold/graphite skins drawn over the stock Menu/Allies/Log drawer buttons.
    private framehandle array WUI_MenuSkin
    private framehandle array WUI_MenuSkinFill
    private framehandle array WUI_MenuSkinText
    // Checkpoint 22: Menu/Allies/Log as one dropdown under the top-right panel.
    private framehandle WUI_MenuDrop = null
    private framehandle WUI_MenuDropMetal = null
    private boolean WUI_MenuHovered = false
    private framehandle WUI_MenuPushed = null
    private framehandle WUI_MenuHoverArt = null
    private framehandle WUI_MenuActive = null
    // 14.12 UI Modern feedback 5: right column hangs right under the toolbar strip
    // (toolbar bottom .574; was .540 with a gap).
    constant real WUI_MENU_DROP_TOP = 0.5735
    constant real WUI_MENU_ROW_STEP = 0.023
    private boolean WUI_MenuOpen = false
    // 03.12: Menu / Allies / Log as a permanent top-left row in the DAMAGE STATS
    // style (its old place, level with the coin / Kick / FF icons). The stock
    // buttons sit under passive FRAME skins, so clicks still reach them. The
    // top-right Menu button + dropdown are kept in code but hidden (false = old).
    constant boolean WUI_MENU_ROW = true
    constant real WUI_MENU_ROW_COIN_LEFT = 0.029
    // 13.12 UI Modern: Share / Kick / FF lost their captions - the narrow-screen
    // row sits right under the icons (bottom .572; was .568 under the captions);
    // its top (.561) stays under the first team portrait (.563) at 4:3.
    constant real WUI_MENU_ROW_TOOLBAR_BOTTOM = 0.5700
    private framehandle WUI_LeftStrip = null
    private boolean WUI_RepickSpace = false
    private framehandle array WUI_MenuRowSkin
    private framehandle array WUI_MenuRowButton
    private framehandle array WUI_MenuRowText
    private integer array WUI_MenuRowState
    private real WUI_MenuRowLeft = 0.0
    // 13.12 UI Modern: thin row (was .0256).
    private constant real WUI_MenuRowHeight = 0.020
    private real WUI_MenuRowCenterY = 0.589
    private real WUI_MenuRowItemW = 0.050
    private real WUI_MenuRowBottomY = 0.572
    private boolean WUI_OrdersOpen = false
    private boolean WUI_CompactCommands = false
    private framehandle WUI_Console = null
    private framehandle WUI_Portrait = null
    private framehandle WUI_PortraitOwner = null
    private integer WUI_PortraitSlot = -1
    private boolean WUI_PortraitShown = false
    private framehandle WUI_InvisLabel = null
    private framehandle WUI_InvisBacking = null
    private real WUI_FeedRight = -1.0
    private boolean WUI_InvisPortrait = false
    private framehandle WUI_SilenceLabel = null
    private boolean WUI_SilencePortrait = false
    private framehandle WUI_Resource = null
    private framehandle WUI_HeroBar = null
    private framehandle array WUI_HeroIndicator
    private framehandle WUI_HeroIndicatorOwner = null
    private framehandle WUI_DeadZone = null
    private framehandle WUI_HiddenDetails = null
    private framehandle WUI_Buffs = null
    private framehandle WUI_CommandBar = null
    private framehandle WUI_NativeDetail = null
    private framehandle WUI_NativeDetailParent = null
    // 09.12d: stock item detail strings (ground item / item selection) moved into
    // the HUD over the stats + ability block, wide instead of the stock column.
    private framehandle WUI_ItemInfoName = null
    private framehandle WUI_ItemInfoText = null
    private constant real WUI_ITEM_INFO_X = 0.4605
    private constant real WUI_ITEM_INFO_W = 0.300
    // Stock multi-selection panel (lower info panel child 4 -> container with 12
    // buttons, found with a frame probe). Cached synchronously, placed locally.
    private framehandle array WUI_GroupButton
    private integer WUI_GroupButtonCount = 0
    constant real WUI_GROUP_SIZE = 0.024
    constant real WUI_GROUP_STEP = 0.026
    constant real WUI_GROUP_Y = 0.124 // 13.12 UI Modern: .140 over the old .094 chassis
    private framehandle WUI_TopConsole = null
    private framehandle WUI_BottomConsole = null
    private framehandle WUI_NativeTooltip = null
    private timer WUI_NativeTimer = CreateTimer()
    private boolean WUI_NativeReady = false
    private hashtable WUI_Fills = InitHashtable()
    // Checkpoint 24: hero meter STATUSBARs have no model (nothing was drawn);
    // a purple BACKDROP fill follows their value through the hooks below.
    private hashtable WUI_BarInfo = InitHashtable()
    private hashtable WUI_ButtonStyle = InitHashtable()
    // Checkpoint 21: hero overlays (passives, meters, bankai/board docks) step
    // aside while a covering window (the shop) is open, and come back after.
    private framehandle WUI_CoverWatch = null
    private framehandle WUI_HeroLayer = null
    private boolean WUI_HeroLayerLocked = false
    private boolean WUI_DocksCovered = false
    private hashtable WUI_MeterEdges = InitHashtable()
    private boolean WUI_DockPlacing = false
    private integer WUI_DockTick = 0
    private boolean WUI_DockMinimapHidden = false
    private integer array WUI_NativeSlotState
    private integer array WUI_NativeSlotAge
    // Checkpoint 21: in-game hotkey rebinding. A channel is one rebindable
    // action (0 = team ping wheel, 1 = emote wheel). Keys are per player.
    constant integer WUI_HOTKEY_PING = 0
    constant integer WUI_HOTKEY_EMOTE = 1
    // Checkpoint 24: F2 statistics, F3 clear numbers, F4 load numbers.
    constant integer WUI_HOTKEY_STATS = 2
    constant integer WUI_HOTKEY_CLEAR = 3
    constant integer WUI_HOTKEY_LOAD = 4
    // Checkpoint 27: rebindable shop key (badge on the toolbar shop icon).
    constant integer WUI_HOTKEY_SHOP = 5
    // Channel 6 stays retired (old saves may hold "H,6,V" of the removed range hold):
    // it has no trigger, so such records are ignored and never saved again.
    // Damage Stats compact panel toggle (badge on the DAMAGE STATS bar).
    constant integer WUI_HOTKEY_DAMAGE = 7
    // MultiSelectUI: cycle focus through the own group panel (default ~).
    constant integer WUI_HOTKEY_GROUP = 8
    // 05.12 v5: Settings-only keys (badge parent hidden): select the whole group,
    // group move mode, camera follow, stock pause view.
    constant integer WUI_HOTKEY_SELECTALL = 9
    constant integer WUI_HOTKEY_MOVEMODE = 10
    constant integer WUI_HOTKEY_CAMFOLLOW = 11
    constant integer WUI_HOTKEY_PAUSEVIEW = 12
    constant integer WUI_HOTKEY_CAREER = 13
    private constant integer WUI_HOTKEY_CHANNELS = 14
    private framehandle WUI_HiddenKeyParent = null
    private boolean array WUI_HotkeyOnRelease
    private oskeytype array WUI_HotkeyDefaultKey
    private string array WUI_HotkeyDefaultName
    private oskeytype array WUI_HotkeyKey
    private integer array WUI_HotkeyMeta
    private integer array WUI_HotkeyDefaultMeta
    private string array WUI_HotkeyName
    private trigger array WUI_HotkeyTrigger
    // Native key events stay registered after rebinding. Scope by owner trigger,
    // player and physical key, including when Clear and Load share one trigger.
    private hashtable WUI_HotkeyRegistered = InitHashtable()
    private hashtable WUI_HotkeyHeld = InitHashtable()
    private hashtable WUI_HotkeyDispatch = InitHashtable()
    private boolean array WUI_HotkeyBothEdges
    private framehandle array WUI_HotkeyLabel
    private framehandle array WUI_HotkeyButton
    private trigger WUI_HotkeyClick = null
    private trigger array WUI_CaptureTrigger
    private integer array WUI_CaptureChannel
    private oskeytype array WUI_KeyCode
    private string array WUI_KeyLabel
    private integer WUI_KeyCount = 0
    private trigger WUI_ButtonEvents = null
    private integer WUI_TextButtonCount = 0
    // Checkpoint 22: stock command card hidden (pick/draft), local.
    private boolean WUI_OriginHidden = false
    private boolean array WUI_OriginHiddenOf
    // FRAME copies of the Menu / Allies / Log skins: the SIMPLEFRAME skins are
    // hidden together with the origin frames during the hero pick / draft.
    private framehandle array WUI_MenuSkinF
    // Checkpoint 26b: map preview shown where the minimap is while the pick
    // hides the origin frames (no bare hole in the HUD).
    private framehandle WUI_MinimapStub = null
    private framehandle array WUI_Ghost
    // Measured from screenshots: stock fill insets of the escape menu.
    constant real WUI_ESC_BUTTON_INSET_X = 0.0045
    constant real WUI_ESC_BUTTON_INSET_Y = 0.0040
    constant real WUI_ESC_PANEL_INSET = 0.0100
    // Checkpoint 23: per-slot hotkey editing is switched off for now (it did
    // not behave well); set true to bring the keyboard toggle back.
    constant boolean WUI_ENABLE_HOTKEYS = false
    private integer WUI_TooltipCount = 0
    // Top-right column: Game Info dropdown (under the Menu dropdown) and the
    // Test commands block always sit directly under whatever is open above.
    private integer WUI_InfoRoundSnapshot = 0
    private boolean WUI_InfoOpen = false
    private framehandle WUI_InfoButton = null
    // 09.12e: Hide UI is built here with the Game Info recipe (bootstrap, level
    // before the minimal edge); created later in CreateStatusHeroUI it stayed
    // under the level-30 strip panel. CreateStatusHeroUI only wires the click.
    private framehandle WUI_HideButton = null
    private framehandle WUI_InfoPanel = null
    private framehandle WUI_InfoTitle = null
    private framehandle WUI_InfoPageLabel = null
    private framehandle WUI_InfoPrev = null
    private framehandle WUI_InfoNext = null
    private framehandle array WUI_InfoIcon
    private framehandle array WUI_InfoText
    private integer WUI_InfoPage = 0
    // Elements and combos need two more rows than cores, decor and round end.
    constant integer WUI_INFO_ROWS = 6
    constant integer WUI_INFO_PAGES = 6 // 09.12f: + CHAT COMMANDS first
    constant real WUI_INFO_ROW_STEP = 0.052
    constant real WUI_INFO_HEIGHT = 0.256
    constant real WUI_INFO_ELEMENT_HEIGHT = WUI_INFO_HEIGHT + 2.0 * WUI_INFO_ROW_STEP
    // 05.12: Game Info is as wide as the TEST COMMANDS column; every page has
    // the same full height, text wraps and long sections continue on the next
    // page ("ELEMENTS (1/2)").
    constant real WUI_INFO_WIDTH = 0.180
    constant real WUI_INFO_PAGE_HEIGHT = 0.330
    constant real WUI_TEST_HEIGHT = 0.330
    // Pick / ban feed in the top-left corner (newest on top).
    constant integer WUI_FEED_LINES = 6
    private framehandle array WUI_FeedText
    private real array WUI_FeedAge
    // Checkpoint 24: extra collapsible panels of the right column (hero help
    // such as the Kyoraku bankai stages): header toggle + body.
    private framehandle array WUI_ColPanel
    private framehandle array WUI_ColToggle
    private real array WUI_ColHeight
    private boolean array WUI_ColActive
    boolean array WUI_HeroGuideHiddenOf
    private boolean array WUI_ColRemember
    private boolean array WUI_ColOpen
    private integer WUI_ColCount = 0
    private hashtable WUI_ColKeys = InitHashtable()
    private trigger WUI_ColClick = null
    private string array WUI_FeedMsg
    private framehandle WUI_StatsButton = null
    // ResourceBar anchors the right edge of the native Ping/FPS text.
    // Allow half its observed width (.120) to the right of screen centre.
    constant real WUI_FPS_X = 0.460
    constant real WUI_FPS_Y = 0.568
    private framehandle array WUI_ResourceText
    private framehandle array WUI_ResourceMouse
    private framehandle WUI_FpsLine = null
    private integer WUI_FpsTries = 0
    // Checkpoint 22: stock ally-colour minimap button, re-skinned and docked.
    constant integer WUI_ALLY_COLOR_BUTTON = 2
    // 13.12 UI Modern: no button column - ally colour, terrain and hero markers sit
    // stacked in the minimap's top-right corner (absolute: no HUD shift / squash).
    // 14.12 feedback 5: column between the map (right edge .110) and the frame (.130).
    constant real WUI_ALLY_COLOR_X = 0.120
    constant real WUI_ALLY_COLOR_Y = 0.0765
    constant real WUI_ALLY_COLOR_SIZE = 0.0135
    constant real WUI_TERRAIN_Y = 0.0915
    constant real WUI_MINI_DOTS_Y = 0.1065
    private framehandle WUI_AllyColor = null
    // Glyph variant per GetAllyColorFilterState(): the top gem changes with the mode.
    private framehandle WUI_AllyColorGlyph = null
    private integer WUI_AllyColorState = -1
    // Checkpoint 22: per-slot custom hotkeys (0..6 skills, 7..12 items).
    constant integer WUI_SLOT_KEYS = 13
    constant real WUI_TOGGLE_X = 0.2885
    constant real WUI_TOGGLE_VOICE_Y = 0.0400
    constant real WUI_TOGGLE_HOTKEY_Y = 0.0185
    constant real WUI_TOGGLE_SIZE = 0.018
    private oskeytype array WUI_SlotKey
    private string array WUI_SlotKeyName
    private boolean array WUI_HotkeyEdit
    private integer array WUI_SlotCapture
    private trigger array WUI_SlotCaptureTrigger
    private trigger WUI_SlotKeyTrigger = null
    // Synced item-slot key press for item code (Ice Coffin while stunned); set by ItemsAnime.
    trigger WUI_ItemKeyHook = null
    integer WUI_ItemKeyPlayer = -1
    integer WUI_ItemKeySlot = -1
    // Ice Coffin item key (ItemsAnime): custom key per player; null = digit of the slot it was picked up in.
    oskeytype array WUI_CoffinKey
    string array WUI_CoffinKeyName
    // Key events of every player's coffin keys; ItemsAnime adds the condition (no dispatch from WOSUI).
    trigger WUI_CoffinKeyTrigger = CreateTrigger()
    private boolean array WUI_CoffinKeyReg
    constant integer WUI_CAPTURE_COFFIN = 15
    private boolean array WUI_CoffinCapturing
    private trigger WUI_SlotClick = null
    private hashtable WUI_SlotKeyRegistered = InitHashtable()
    private framehandle WUI_HotkeyToggle = null
    private framehandle WUI_HotkeyHint = null
    private framehandle array WUI_SlotOverlay
    private framehandle array WUI_SlotOverlayEdge
    private framehandle array WUI_SlotBadge
    private framehandle array WUI_SlotBadgeText
    private boolean array WUI_SlotShown
    private real WUI_PulsePhase = 0.00
    // Checkpoint 20 bottom HUD: one ability row (QWERTFG) with level pips below.
    constant real WUI_HUD_Y = 0.042
    constant real WUI_PIP_Y = 0.0165
    // Checkpoint 25: wider stats column, the HUD grows 0.020 to the right.
    // 14.12 UI Modern feedback 3: smaller, tighter ability row (was .034 every .040).
    // Literal x of the right HUD part includes WUI_HUD_SHIFT_TRIM (drawn = x - trim).
    constant real WUI_COMMAND_X = 0.414
    constant real WUI_COMMAND_STEP = 0.0335
    constant real WUI_ICON_SIZE = 0.026
    // Checkpoint 22: items as large as the cell allows, "Inventory" above.
    // 2026-10-28: 0.008 gap between the rows (CHANGE / Quick Buy minus sit under a cell).
    // 2026-11-03: 0.88 of the stock 0.031 item art, like the ability buttons (0.034 of 0.039).
    // 15.12: items = the drawn ability art (.026 button, art ~.0227 inside its bevel),
    // grid pulled together and left towards the HP bar; a themed divider at
    // WUI_ITEM_DIVIDER_X separates it from the vitals, the HUD ends at WUI_HUD_RIGHT.
    constant real WUI_ITEM_SIZE = 0.023
    constant real WUI_ITEM_X = 0.6745
    constant real WUI_ITEM_STEP_X = 0.0262
    constant real WUI_ITEM_Y = 0.0615
    constant real WUI_ITEM_STEP_Y = 0.0330
    // Grid half width (centre column -> outer edge) for header pieces.
    constant real WUI_ITEM_HALF = 0.0377
    constant real WUI_ITEM_DIVIDER_X = 0.6330
    // Right edge of the main HUD panel / left edge of the info side (was .7290).
    constant real WUI_HUD_RIGHT = 0.7165
    // 15.12: hero progress meters span the item grid (left = grid edge, right =
    // HUD edge, = WUI_HUD_RIGHT - WUI_ITEM_X + WUI_ITEM_HALF). Offsets from the
    // panel centre; magnitudes are positive (the test VM skips negative globals).
    // 15.12b: compact centred meter - height = icon (.022), the icon fills the
    // left end (top, bottom and left edge); title and bar use the rest.
    // 15.12d: +.020 to the left (left edge about at the mana bar end).
    constant real WUI_METER_W = 0.110
    constant real WUI_METER_H = 0.022
    constant real WUI_METER_ICON_DX = 0.044
    constant real WUI_METER_BAR_X = 0.0105
    constant real WUI_METER_BAR_W = 0.081
    constant real WUI_METER_BAR_LEFT = 0.030
    constant real WUI_METER_LOW_Y = 0.0050
    constant real WUI_METER_TITLE_Y = 0.0045
    constant real WUI_METER_TITLE_W = 0.081
    constant real WUI_METER_TITLE_SCALE = 0.64
    // Long titles wrap (about 14 characters per line at this scale) and the
    // panel grows by one line height per extra line instead of shrinking the text.
    constant integer WUI_METER_LINE_CHARS = 22
    constant real WUI_METER_LINE_H = 0.0092
    // The stock inventory button is a .039 wrapper whose icon is only .031 and
    // sits in its TOP-LEFT corner (screenshots: icon 80% of the cell, shifted
    // up-left). Scale by the icon and shift the wrapper so the icon is centred.
    constant real WUI_NATIVE_ITEM_ICON = 0.031
    // SetSize at scale 1: a .0353 wrapper drew .0302 art, so the art is the
    // wrapper minus ~.005 - half of that is the shift.
    constant real WUI_NATIVE_ITEM_SHIFT = 0.0025
    // Item art at scale 1: 73 px against a 65 px (0.0273) cell in game.
    constant real WUI_NATIVE_ITEM_ART = 0.0307
    // Chassis (native graphite surface) and the minimap block to its left.
    constant real WUI_CHASSIS_LEFT = 0.160
    constant real WUI_CHASSIS_RIGHT = 0.830
    // 13.12 UI Modern: the chassis is drawn .078 high (was .094). HUD positions are
    // still written in the old .094 layout space; WUI_HudY squashes them when placed
    // (WUI_PlaceShiftGroup, natives), WUI_CHASSIS_TOP itself is the drawn top.
    constant real WUI_CHASSIS_TOP = 0.078
    constant real WUI_HUD_LAYOUT_TOP = 0.094
    // The left block (portrait, stats) follows the narrower minimap block (.160 -> .130):
    // WUI_HudLeft = WUI_SetHud's left - this trim (positive: the test VM skips negative globals).
    constant real WUI_HUD_LEFT_TRIM = 0.030
    // 14.12 UI Modern feedback 3: the part right of the stats is drawn this much to
    // the left of its literals (WUI_HudShift = WUI_SetHud shift - trim). Positive for the test VM.
    constant real WUI_HUD_SHIFT_TRIM = 0.104
    // 09.12: native (item/ability) tooltip: wider and lower so long item texts stay short and on screen.
    constant real WUI_NATIVE_TIP_WIDTH = 0.420
    constant real WUI_NATIVE_TIP_LIFT = 0.002 // bottom edge above the chassis top (was 0.010)
    // 09.12c: top-right strip (Stats/UI/App/Music, Game Info/Hide UI/Settings, TEST COMMANDS bar)
    // is drawn over the drawers below it (Game Info 20, TEST COMMANDS panel 24): they drop
    // from under it and rise back under it.
    constant integer WUI_TOP_STRIP_LEVEL = 30
    // Stats column modes (button next to the hero voice toggle): everything
    // right of the stats block moves by WUI_HudShift (local). Re-layout runs
    // only when the mode changes, never on a timer.
    // 14.12 UI Modern feedback 4: the stats plate is right of the minimap, the
    // portrait (group 0) right of it; third column = +this, simple = -.032.
    constant real WUI_STATS_COLUMN = 0.039
    // Stock buff icons ~15% larger than before, level with the gear buffs.
    constant real WUI_BUFF_SCALE = 1.52
    // 15.12: drawn size of a stock buff icon (screenshot: 52 px against the
    // 60 px .026 ability button, ~.0148 * WUI_BUFF_SCALE); gear buffs match it.
    constant real WUI_GEAR_BUFF_SIZE = 0.0225
    real WUI_HudShift = 0.00
    // 15.12b: the whole bottom block (minimap + HUD + info side) is centred on
    // the screen; WUI_HudCenterDX is already folded into WUI_HudShift/WUI_HudLeft,
    // the minimap block (absolute) adds it itself. Arg* = last WUI_SetHud input.
    real WUI_HudCenterDX = 0.00
    real WUI_HudArgShift = 0.00
    real WUI_HudArgLeft = 0.00
    boolean WUI_HudArgSet = false
    trigger WUI_PanelToggleTrig = null
    // Left block (minimap, portrait, stats) offset: with three stats columns
    // the whole bottom HUD moves left instead of growing to the right.
    real WUI_HudLeft = 0.00
    integer array WUI_ShiftGroup
    framehandle array WUI_RectFrame
    real array WUI_RectL
    real array WUI_RectB
    real array WUI_RectR
    real array WUI_RectT
    integer WUI_RectCount = 0
    integer WUI_HudMode = 2
    // Synced preferences; the singleton above is only this client's render mirror.
    integer array WUI_HudModeOf
    boolean array WUI_ModeTouched
    boolean array WUI_MinimapHiddenOf
    boolean array WUI_InfoHiddenOf
    boolean array WUI_MinimapTouched
    // 12.11: hero markers on the minimap per player: false = round portraits, true = classic colour dots.
    // Saved in the settings U record (bit 8), read by WOS_UpdateHeroMinimap (Systems1.j).
    boolean array WUI_MiniDotsOf
    boolean array WUI_MiniDotsTouched
    private framehandle WUI_MiniDotsToggle = null
    // 15.11: stock pause view (button over the top-left of the ability row): while the shown hero is
    // paused every QWERTFG slot is a black cell (no ShowCD timers, no chains). Settings U record bit 16.
    boolean array WUI_StockPauseOf
    boolean array WUI_StockPauseTouched
    private framehandle WUI_StockPauseToggle = null
    // 15.11b: = bar height, pressed to the gold divider (.3355): pause on the HP row, camera follow on the MP row.
    constant real WUI_STOCK_PAUSE_X = 0.39925
    constant real WUI_STOCK_PAUSE_Y = 0.0835
    constant real WUI_STOCK_PAUSE_SIZE = 0.011
    constant real WUI_CAM_FOLLOW_Y = 0.0697
    boolean array WUI_InfoTouched
    private framehandle array WUI_MinimapPart
    private integer WUI_MinimapPartCount = 0
    private framehandle array WUI_InfoPart
    private integer WUI_InfoPartCount = 0
    private framehandle WUI_MinimapNative = null
    private framehandle WUI_MinimapPlane = null
    private real WUI_MinimapBase = 0.00
    private framehandle WUI_Terrain = null
    private framehandle WUI_MinimapToggle = null
    private framehandle WUI_InfoToggle = null
    // 09.12b: absolutely placed divider of the info chrome; hidden while the shell slides.
    private framehandle WUI_InfoDivider = null
    private framehandle WUI_InventoryTitle = null
    private framehandle WUI_InfoOwner = null
    private framehandle WUI_MinimapOwner = null
    private framehandle WUI_InfoBack = null
    private framehandle WUI_InfoChrome = null
    // Saved camera distance per player (synced, 0 = none); Starts.j resets the
    // camera to BaseCam at 10 s and re-applies this right after.
    real array WUI_SavedCamera
    // Top-right row: Game Info | Hide UI | Hotkeys (05.12: Save Keys + Reset Keys
    // moved into the Hotkeys menu; the three buttons fill the same total width).
    // Centres measured from the right screen edge.
    constant real WUI_TOP_ROW_W = 0.0572
    constant real WUI_TOP_ROW_X1 = 0.15065
    constant real WUI_TOP_ROW_X2 = 0.08995
    constant real WUI_TOP_ROW_X3 = 0.02925
    constant real WUI_TOP_ROW_TEXT = 0.66
    // 13.12 UI Modern: top-right icon row (offsets from the right screen edge),
    // icon size, row centre.
    constant real WUI_TOP_ICON_FIRST = 0.172
    constant real WUI_TOP_ICON_STEP = 0.026
    constant real WUI_TOP_ICON_SIZE = 0.020
    // 14.12 feedback 5: strip top on the screen edge (.587 + .026 / 2 = .600).
    constant real WUI_TOP_ICON_Y = 0.587
    framehandle WUI_HideGlyph = null
    // Saved setting mirror (SaveLoad <-> HeroUnitPanelStats): hero voice muted.
    boolean array WUI_VoiceOff
    // Optional WOS2S1 A record: persistent own-hero auto selection (default off).
    boolean array WUI_CamFollowPref
    boolean array WUI_CamFollowPending
    boolean array WUI_AutoSelectHero
    framehandle array WUI_ShiftFrame
    real array WUI_ShiftBaseX
    real array WUI_ShiftBaseY
    real array WUI_ShiftBaseW
    real array WUI_ShiftBaseH
    integer WUI_ShiftCount = 0
    hashtable WUI_ShiftTable = InitHashtable()
    framehandle WUI_HudPanel = null
    // 13.12 UI Modern: smaller map, no camera-slider strip (camera distance: Settings).
    // 14.12 UI Modern feedback 5: smaller map (.122 -> .106); its three round
    // buttons get their own column right of it (they covered the map's right edge).
    constant real WUI_MINIMAP_SIZE = 0.106
    constant real WUI_MINIMAP_RIGHT = 0.130
    constant real WUI_MINIMAP_TOP = 0.114
    constant string WUI_PANEL_TEXTURE = "UI\\WOS\\panel.blp"
    constant string WUI_BORDER_TEXTURE = "UI\\WOS\\border.blp"
    constant string WUI_EMPTY_TEXTURE = "UI\\WOS\\empty.tga"
    constant string WUI_FILL_NORMAL = "UI\\WOS\\fill-normal.blp"
    constant string WUI_FILL_HOVER = "UI\\WOS\\fill-hover.blp"
    constant string WUI_FILL_PRESSED = "UI\\WOS\\fill-pressed.blp"
    constant string WUI_FILL_SELECTED = "UI\\WOS\\fill-selected.blp"
    constant real WUI_ORNAMENT_SCALE = 1.00
    constant string WUI_ICON_FRAME = "UI\\WOS\\icon-frame.blp"
    constant string WUI_ICON_FRAME_BAN = "UI\\WOS\\icon-frame-ban.blp"
    constant string WUI_GOLD = "|cfff4f8fc"
    constant string WUI_TEXT = "|cffe1e5eb"
    // CP44_SHARED_UI: passive state for direct cross-owner UI closing.
    boolean TMP_Open = false
    integer TMP_Hover = 0
    boolean TMP_WheelCancelled = false
    boolean TMP_ZHeld = false
    framehandle TMP_Panel = null
    framehandle TMP_Hint = null
    boolean array EmojiPanelOpen
    boolean EmojiHold = false
    integer EmojiHover = 0
    framehandle EmojiPanel = null
    framehandle EmojiCloseButton = null
    framehandle EmojiCooldownText = null
    framehandle EmojiHoverGlow = null
    framehandle EmojiPrev = null
    framehandle EmojiNext = null
    framehandle EmojiPageText = null
    // Local-only vote presentation; never used by shared voting decisions.
    integer MV_View = -1
    boolean array WOS_STATS_IsOpen
    boolean array lmpVisible
    boolean array ss_HelpOpen
    real array ss_HelpLeft
    boolean array WCS_IsOpen
    framehandle array WUI_WindowPart
    constant integer WUI_LINK_DISCORD = 0
    constant integer WUI_LINK_APP = 1
    private framehandle array WUI_LinkButton
    private framehandle array WUI_LinkCloseButton
    private framehandle array WUI_LinkField
    private framehandle array WUI_LinkPopup
    private boolean array WUI_LinkOpen
    framehandle array WUI_CareerTip
    integer WUI_CareerTipCount = 0
    integer array WUI_ShopHeroRequest
    integer WUI_SettingsRevision = 0
    private string array WUI_NativeFGKey
    integer WUI_HudRevision = 0
    integer WUI_ShopCloseSerial = 0
    integer WUI_ShopRenderSerial = 0
    trigger array TMP_TargetTrigger
    integer array TMP_TargetKind
    // One shared elapsed clock; no per-key timers or sync on rejected repeats.
    private timer WUI_InputClock = CreateTimer()
    private hashtable WUI_InputState = InitHashtable()
    private boolean WUI_ForwardingSlot = false
    boolean array TMP_KeyHeld
    real array TMP_TargetAge
    trigger array WUI_ShopRmbTrigger
    // CP44_SHARED_UI_END
    // Settings window (SettingsMenuUI): synced "open" flag per player; while it is
    // open hotkey/save notices go to its status line instead of the chat.
    boolean array WUI_SettingsOpen
    string array WUI_NoticeText
    integer array WUI_NoticeSerial
    // Input clock time of the last Esc that ended a hotkey capture: that Esc
    // only cancels the capture, it does not also close the windows.
    real array WUI_EscCaptureAt
endglobals

// ---------------------------------------------------------------------------
// Window open/close fade (local presentation only).
// Owners register a window root synchronously (WUI_AnimRegister) and call
// WUI_AnimSetVisible from their local branch instead of BlzFrameSetVisible.
// Only the root alpha eases (0 -> own alpha on open, back and then hidden on
// close). Every descendant's own alpha is captured at the start and written
// back when the motion ends, so translucent children / hover states survive
// whether the engine propagates or multiplies a parent's alpha. Alpha changes
// an owner makes during the motion are adopted instead of the stale capture
// (read-back within WUI_AnimTol of the forced value is the motion itself).
// Descendant handles are enumerated only by the synchronous rescan timer (all
// clients allocate the same handles); the local tick never looks frames up.
// If the descendant tree changed since the last scan (children-count
// signature) or did not fit the budget, the open/close runs without alpha:
// an untracked child would keep the motion's alpha for good (F2 white rows).
// Windows whose content is pinned to the root may also slide (WUI_AnimSetMotion).
// Press feedback: WUI_FxPress grows and fades a glow over a clicked control.
globals
    private constant integer WUI_ANIM_MAX = 72
    private constant integer WUI_ANIM_NODE_LIMIT = 32000
    private constant integer WUI_ANIM_STACK_LIMIT = 8000
    private constant real WUI_ANIM_STEP = 0.02
    private constant real WUI_ANIM_IN = 0.20
    private constant real WUI_ANIM_OUT = 0.14
    // 09.12e (FPS): moving a whole window tree (shop, F2, career, drawers) every 0.02 s
    // and the descendant alpha scan dropped the frame rate for ~1 s per open/close.
    // 09.12f: motion is ON by default again, optimised instead of removed:
    // - shop / F2 / career use the shell motion (WUI_ShellApply): their trees move
    //   twice per open/close instead of every tick;
    // - other slides skip steps the screen cannot show (WUI_ANIM_MIN_MOVE);
    // - only small windows (budget <= WUI_ANIM_FADE_CAP) are scanned and fade.
    // Local presentation flag: "-anim" makes everything instant, typed again turns it back on.
    boolean WUI_Motion = true
    // 10.12: SYNCED per-player settings (Settings toggles 11 / 12, saved as the
    // "T" record of the settings file; same value on every client).
    boolean array WUI_NoAnimOf // true = instant UI for that player (WUI_Motion follows it locally)
    boolean array WUI_RoundWipeOffOf // true = no round transition (wipe + camera flight) for that player
    private constant boolean WUI_ANIM_SCAN = true
    private constant integer WUI_FX_MAX = 8
    private constant real WUI_FX_TIME = 0.36
    // 09.12: thin theme halo (gold / winter) of four soft strips instead of the
    // heavy green command-button glow; it widens a little and fades.
    private constant string WUI_FX_TEXTURE_H = "UI\\WOS\\press-halo-h.blp"
    private constant string WUI_FX_TEXTURE_V = "UI\\WOS\\press-halo-v.blp"
    private constant real WUI_FX_LINE = 0.0085
    private constant real WUI_FX_PAD0 = 0.0010
    private constant real WUI_FX_PAD1 = 0.0060
    private constant real WUI_FX_ALPHA = 225.0
    private hashtable WUI_AnimTable = InitHashtable()
    private integer WUI_AnimCount = 0
    private framehandle array WUI_AnimFrame
    private integer array WUI_AnimFirst
    private integer array WUI_AnimCap
    private integer array WUI_AnimSize
    // 0 idle, 1 opening, 2 closing.
    private integer array WUI_AnimPhase
    // 0 hidden .. 1 fully shown.
    private real array WUI_AnimT
    private integer array WUI_AnimRootAlpha
    private boolean array WUI_AnimRootOk
    // Root alpha last written by the motion (-1 = none yet).
    private integer array WUI_AnimForced
    // Current motion leaves alpha alone (stale/truncated tree or alpha disabled).
    private boolean array WUI_AnimNoAlpha
    private boolean array WUI_AnimScanned
    private boolean array WUI_AnimTrunc
    private integer array WUI_AnimSig
    // Slide: anchor of the root (CENTER) and the offset at the hidden end.
    private boolean array WUI_AnimHasPlace
    private real array WUI_AnimMX
    private real array WUI_AnimMY
    private real array WUI_AnimDY
    private real array WUI_AnimOffset
    // 08.12b: horizontal slide (drawer from a screen edge) and slide-only windows (no fade).
    private real array WUI_AnimDX
    private real array WUI_AnimOffsetX
    private boolean array WUI_AnimSlideOnly
    private integer WUI_AnimNodeTop = 0
    private framehandle array WUI_AnimNode
    private integer array WUI_AnimNodeAlpha
    private boolean array WUI_AnimNodeOk
    private framehandle array WUI_AnimStack
    private integer WUI_AnimActive = 0
    private integer WUI_AnimScanNext = 1
    private boolean WUI_AnimStarted = false
    private boolean WUI_AnimAlphaOff = false
    private integer WUI_AnimTol = 3
    private integer WUI_AnimProbeErr = -1
    private integer WUI_AnimProbeOver = -1
    private timer WUI_AnimTimer = CreateTimer()
    private timer WUI_AnimScanTimer = CreateTimer()
    private trigger WUI_AnimScanThread = null
    // 09.12c: budgeted descendant scan (WUI_AnimScanWindow).
    private constant integer WUI_ANIM_SCAN_BUDGET = 80
    private framehandle array WUI_ScanBuf
    private integer WUI_ScanWin = 0
    private boolean WUI_ScanBegun = false
    private integer WUI_ScanSP = 0
    private integer WUI_ScanSize = 0
    private integer WUI_ScanSig = 0
    private boolean WUI_ScanTrunc = false
    // A window whose tree came back unchanged is rescanned less and less often
    // (skips 1, 2, 4 .. 32 rounds); any change rescans it every round again.
    private integer WUI_ScanGeneration = 1
    private integer array WUI_ScanCached
    private integer array WUI_ScanCalm
    private integer array WUI_ScanSkipLeft
    private framehandle array WUI_FxFrame
    private framehandle array WUI_FxTarget
    private real array WUI_FxT
    private integer WUI_FxNext = 0
    private integer WUI_FxActive = 0
    // 09.12: WOS2 veil reveal (F2). The window opens / closes at its own alpha
    // (no descendant alpha is touched -> no white rows); a theme veil with the
    // arena-wipe textures sweeps off it on open and back over it on close.
    private constant integer WUI_VEIL_MAX = 3
    private constant real WUI_VEIL_IN = 0.34
    private constant real WUI_VEIL_OUT = 0.24
    private constant integer WUI_VEIL_ALPHA = 238
    // 09.12: externally moved windows (shop drop from the top): timing only, no alpha.
    private constant real WUI_DROP_IN = 0.38
    private constant real WUI_DROP_OUT = 0.26
    private boolean array WUI_AnimVeil
    private boolean array WUI_AnimExternal
    private integer array WUI_AnimVeilSlot
    private framehandle array WUI_VeilFrame
    private framehandle array WUI_VeilRim
    private framehandle array WUI_VeilLogo
    private integer array WUI_VeilOwner
    // 09.12f (FPS): shell motion for the heavy windows (shop, F2, career). Their tree
    // (thousands of frames) is never moved per tick: the window waits off-screen while
    // a WOS2 card (a veil set) travels the window's own drop / slide path, then the
    // window lands at rest under the card and the card sweeps off. Close mirrors it.
    // Two tree relayouts per open / close instead of ~20.
    private boolean array WUI_AnimShell
    private constant real WUI_SHELL_IN = 0.40
    private constant real WUI_SHELL_OUT = 0.30
    // Part of the motion spent travelling (the rest is the veil sweep).
    private constant real WUI_SHELL_SPLIT = 0.55
    // Off-screen wait place (screen units below the rest place).
    private constant real WUI_SHELL_PARK = -1.60
    // 09.12f (FPS): slide steps under ~1 px (~3 px for big windows) are not redrawn.
    private constant real WUI_ANIM_MIN_MOVE = 0.0005
    private constant real WUI_ANIM_MIN_MOVE_BIG = 0.0015
    private constant integer WUI_ANIM_BIG_CAP = 1500
    // Only windows up to this descendant budget are scanned and fade.
    private constant integer WUI_ANIM_FADE_CAP = 800
    // 09.12b: drop / slide windows with the shop ease. Optional mover = the frame that
    // actually moves (F2 / career hang their absolutely placed content on an anchor);
    // point 0 CENTER, 1 TOP, 2 TOPLEFT, 3 BOTTOMLEFT.
    private boolean array WUI_AnimDrop
    private framehandle array WUI_AnimMover
    private integer array WUI_AnimPoint
    private boolean array WUI_AnimPlaced
    // Glide: WUI_Place moves of a shown frame ease to the new place (right column).
    private boolean array WUI_AnimGlide
    private real array WUI_AnimGX
    private real array WUI_AnimGY
    private boolean WUI_GlideAny = false
    // Page wipe (round-end style) on the reserved veil set WUI_VEIL_MAX.
    private constant real WUI_WIPE_TIME = 0.40
    private real WUI_WipeT = 0.0
    private integer WUI_WipeDir = 0
    private framehandle WUI_WipeRoot = null
    private trigger WUI_WipeMid = null
    private boolean WUI_WipeSwapped = false
    // Page swap due on the next tick (dispatched by WUI_AnimTick, not by frame code).
    private trigger WUI_WipeDue = null
    // Score pop: the old number fades out, the new one grows a little and settles.
    private constant integer WUI_POP_MAX = 4
    private constant real WUI_POP_OUT = 0.14
    private constant real WUI_POP_IN = 0.34
    private framehandle array WUI_PopFrame
    private string array WUI_PopText
    private real array WUI_PopScale
    private real array WUI_PopT
    private boolean array WUI_PopSwapped
    // Info panel shell slide (0 folded under the inventory .. 1 shown); dir 1 opening, -1 closing.
    private real WUI_InfoSlideE = 1.0
    private integer WUI_InfoSlideDir = 0
    // Top action peers (1 vote kick / FF, 2 send gold): one open at a time.
    private integer WUI_TopPeerOwner = 0
    private framehandle array WUI_TopPeerFrame
endglobals

private function WUI_AnimSlot takes framehandle frame returns integer
    if frame == null then
        return 0
    endif
    return LoadInteger(WUI_AnimTable, GetHandleId(frame), 0)
endfunction

// Synchronous (owner build code). cap = how many descendants may be tracked.
function WUI_AnimRegister takes framehandle frame, integer cap returns nothing
    local integer i
    if frame == null or WUI_AnimSlot(frame) != 0 or WUI_AnimCount >= WUI_ANIM_MAX then
        return
    endif
    if WUI_AnimNodeTop + cap > WUI_ANIM_NODE_LIMIT then
        set cap = WUI_ANIM_NODE_LIMIT - WUI_AnimNodeTop
    endif
    if cap < 0 then
        set cap = 0
    endif
    set WUI_AnimCount = WUI_AnimCount + 1
    set i = WUI_AnimCount
    call SaveInteger(WUI_AnimTable, GetHandleId(frame), 0, i)
    set WUI_AnimFrame[i] = frame
    set WUI_AnimFirst[i] = WUI_AnimNodeTop
    set WUI_AnimCap[i] = cap
    set WUI_AnimSize[i] = 0
    set WUI_AnimPhase[i] = 0
    set WUI_AnimT[i] = 1.0
    set WUI_AnimForced[i] = -1
    set WUI_AnimNodeTop = WUI_AnimNodeTop + cap
endfunction

// Synchronous: the root (placed with its CENTER at x, y) slides by dy while
// hidden; content must be pinned to the root. Later WUI_Place calls update x, y.
function WUI_AnimSetMotion takes framehandle frame, real x, real y, real dy returns nothing
    local integer i = WUI_AnimSlot(frame)
    if i == 0 then
        return
    endif
    set WUI_AnimHasPlace[i] = true
    set WUI_AnimMX[i] = x
    set WUI_AnimMY[i] = y
    set WUI_AnimDY[i] = dy
    set WUI_AnimPlaced[i] = true
endfunction

// 08.12b, synchronous: slide by (dx, dy) while hidden; slideOnly = the window keeps
// its alpha and only moves in from / out to a screen edge (drawer), no fade.
function WUI_AnimSetMotionEx takes framehandle frame, real x, real y, real dx, real dy, boolean slideOnly returns nothing
    local integer i = WUI_AnimSlot(frame)
    if i == 0 then
        return
    endif
    set WUI_AnimHasPlace[i] = true
    set WUI_AnimMX[i] = x
    set WUI_AnimMY[i] = y
    set WUI_AnimDX[i] = dx
    set WUI_AnimDY[i] = dy
    set WUI_AnimSlideOnly[i] = slideOnly
    set WUI_AnimPlaced[i] = true
endfunction

// 09.12b, synchronous: the window drops in / slides out like the shop (ease-out-back,
// no fade when slideOnly). mover = the frame that moves (null = the window itself);
// point 0 CENTER, 1 TOP, 2 TOPLEFT, 3 BOTTOMLEFT is the mover's anchor at x, y.
function WUI_AnimSetDrop takes framehandle frame, framehandle mover, integer point, real x, real y, real dx, real dy, boolean slideOnly returns nothing
    local integer i = WUI_AnimSlot(frame)
    if i == 0 then
        return
    endif
    call WUI_AnimSetMotionEx(frame, x, y, dx, dy, slideOnly)
    set WUI_AnimDrop[i] = true
    set WUI_AnimMover[i] = mover
    set WUI_AnimPoint[i] = point
endfunction

// Local or synchronous: a new hidden-end offset (Game Info leaves into TEST COMMANDS
// when both are open, otherwise it rises to the top).
function WUI_AnimSetAway takes framehandle frame, real dx, real dy returns nothing
    local integer i = WUI_AnimSlot(frame)
    if i != 0 then
        set WUI_AnimDX[i] = dx
        set WUI_AnimDY[i] = dy
    endif
endfunction

// Synchronous: later WUI_Place moves of the shown frame glide to the new place.
function WUI_AnimSetGlide takes framehandle frame returns nothing
    local integer i = WUI_AnimSlot(frame)
    if i != 0 then
        set WUI_AnimGlide[i] = true
        set WUI_AnimHasPlace[i] = true
    endif
endfunction

// WUI_Place hook: records the anchor of a sliding root, returns its live offset.
// A gliding shown frame keeps its drawn place and eases from there (WUI_GlideTick).
function WUI_AnimPlaceDY takes framehandle frame, real x, real y returns real
    local integer i = WUI_AnimSlot(frame)
    if i == 0 or not WUI_AnimHasPlace[i] then
        return 0.0
    endif
    if WUI_AnimGlide[i] then
        if WUI_Motion and WUI_AnimPlaced[i] and WUI_AnimStarted and BlzFrameIsVisible(frame) then
            set WUI_AnimGX[i] = WUI_AnimGX[i] + WUI_AnimMX[i] - x
            set WUI_AnimGY[i] = WUI_AnimGY[i] + WUI_AnimMY[i] - y
            if RAbsBJ(WUI_AnimGX[i]) < 0.0003 and RAbsBJ(WUI_AnimGY[i]) < 0.0003 then
                set WUI_AnimGX[i] = 0.0
                set WUI_AnimGY[i] = 0.0
            else
                set WUI_GlideAny = true
            endif
        else
            set WUI_AnimGX[i] = 0.0
            set WUI_AnimGY[i] = 0.0
        endif
    endif
    set WUI_AnimPlaced[i] = true
    set WUI_AnimMX[i] = x
    set WUI_AnimMY[i] = y
    return WUI_AnimOffset[i] + WUI_AnimGY[i]
endfunction

// WUI_Place hook (after WUI_AnimPlaceDY): live horizontal offset of a sliding root.
function WUI_AnimPlaceDX takes framehandle frame returns real
    local integer i = WUI_AnimSlot(frame)
    if i == 0 or not WUI_AnimHasPlace[i] then
        return 0.0
    endif
    return WUI_AnimOffsetX[i] + WUI_AnimGX[i]
endfunction

private function WUI_AnimPointOf takes integer point returns framepointtype
    if point == 1 then
        return FRAMEPOINT_TOP
    elseif point == 2 then
        return FRAMEPOINT_TOPLEFT
    elseif point == 3 then
        return FRAMEPOINT_BOTTOMLEFT
    endif
    return FRAMEPOINT_CENTER
endfunction

private function WUI_AnimPlaceNow takes integer i returns nothing
    local framehandle mover = WUI_AnimMover[i]
    if mover == null then
        set mover = WUI_AnimFrame[i]
    endif
    call BlzFrameClearAllPoints(mover)
    call BlzFrameSetAbsPoint(mover, WUI_AnimPointOf(WUI_AnimPoint[i]), WUI_AnimMX[i] + WUI_AnimOffsetX[i] + WUI_AnimGX[i], WUI_AnimMY[i] + WUI_AnimOffset[i] + WUI_AnimGY[i])
    set mover = null
endfunction

// Local or synchronous: a drop window placed by its owner's own layout (anchor point
// as set by WUI_AnimSetDrop) gets its new rest place; a running slide keeps going.
function WUI_AnimPlaceAt takes framehandle frame, real x, real y returns nothing
    local integer i = WUI_AnimSlot(frame)
    if i == 0 then
        return
    endif
    set WUI_AnimMX[i] = x
    set WUI_AnimMY[i] = y
    set WUI_AnimPlaced[i] = true
    call WUI_AnimPlaceNow(i)
endfunction

// 09.12c: a frame's own SetPoint offsets are multiplied by its own scale (AbsPoint is not).
// Windows whose parts hang on an anchor mover (F2, career) place scaled text through these,
// otherwise the text drifts toward the anchor (screen 0,0) by its scale.
function WUI_AnchoredScale takes framehandle frame returns real
    if frame != null and HaveSavedReal(WUI_AnimTable, GetHandleId(frame), 101) then
        return LoadReal(WUI_AnimTable, GetHandleId(frame), 101)
    endif
    return 1.0
endfunction

// CENTER of frame at (x, y) from the anchor's BOTTOMLEFT, in screen units.
function WUI_AnchoredAt takes framehandle frame, framehandle anchor, real x, real y returns nothing
    local integer h
    local real s
    if frame == null or anchor == null then
        return
    endif
    set h = GetHandleId(frame)
    set s = WUI_AnchoredScale(frame)
    if not HaveSavedHandle(WUI_AnimTable, h, 102) then
        call SaveFrameHandle(WUI_AnimTable, h, 102, anchor)
    endif
    call SaveReal(WUI_AnimTable, h, 103, x)
    call SaveReal(WUI_AnimTable, h, 104, y)
    call BlzFrameClearAllPoints(frame)
    call BlzFrameSetPoint(frame, FRAMEPOINT_CENTER, anchor, FRAMEPOINT_BOTTOMLEFT, x / s, y / s)
endfunction

// Scale of an anchored frame; an already placed frame keeps its screen place.
function WUI_AnchoredSetScale takes framehandle frame, real scale returns nothing
    local integer h
    if frame == null or scale <= 0.0 then
        return
    endif
    set h = GetHandleId(frame)
    call SaveReal(WUI_AnimTable, h, 101, scale)
    call BlzFrameSetScale(frame, scale)
    if HaveSavedHandle(WUI_AnimTable, h, 102) then
        call WUI_AnchoredAt(frame, LoadFrameHandle(WUI_AnimTable, h, 102), LoadReal(WUI_AnimTable, h, 103), LoadReal(WUI_AnimTable, h, 104))
    endif
endfunction

private function WUI_AnimMove takes integer i, real away returns nothing
    local real offset
    local real offsetX
    local real minMove = WUI_ANIM_MIN_MOVE
    if not WUI_AnimHasPlace[i] or not WUI_AnimPlaced[i] then
        return
    endif
    set offset = WUI_AnimDY[i] * away
    set offsetX = WUI_AnimDX[i] * away
    if WUI_AnimGX[i] == 0.0 and WUI_AnimGY[i] == 0.0 then
        if offset == WUI_AnimOffset[i] and offsetX == WUI_AnimOffsetX[i] then
            return
        endif
        // 09.12f (FPS): a step the screen cannot show is not worth relaying the whole
        // window out; the rest place (away 0) is always exact.
        if WUI_AnimCap[i] >= WUI_ANIM_BIG_CAP then
            set minMove = WUI_ANIM_MIN_MOVE_BIG
        endif
        if away != 0.0 and RAbsBJ(offset - WUI_AnimOffset[i]) < minMove and RAbsBJ(offsetX - WUI_AnimOffsetX[i]) < minMove then
            return
        endif
    endif
    set WUI_AnimOffset[i] = offset
    set WUI_AnimOffsetX[i] = offsetX
    call WUI_AnimPlaceNow(i)
endfunction

private function WUI_AnimSlides takes integer i returns boolean
    return WUI_AnimHasPlace[i] and (WUI_AnimDY[i] != 0.0 or WUI_AnimDX[i] != 0.0)
endfunction

// 09.12, synchronous: open / close behind a WOS2 veil instead of a fade.
function WUI_AnimSetVeil takes framehandle frame returns nothing
    local integer i = WUI_AnimSlot(frame)
    if i != 0 then
        set WUI_AnimVeil[i] = true
    endif
endfunction

// 09.12f, synchronous: a heavy window (shop, F2, career) opens / closes with the shell
// motion (WUI_ShellApply): its tree is moved twice per open / close, never per tick.
// Needs a drop / slide (WUI_AnimSetDrop) for the card's path.
function WUI_AnimSetShell takes framehandle frame returns nothing
    local integer i = WUI_AnimSlot(frame)
    if i != 0 then
        set WUI_AnimShell[i] = true
    endif
endfunction

// 09.12, synchronous: the owner moves the window itself from WUI_AnimAway
// (shop drop); the motion is timed but never touches alpha.
function WUI_AnimSetExternal takes framehandle frame returns nothing
    local integer i = WUI_AnimSlot(frame)
    if i != 0 then
        set WUI_AnimExternal[i] = true
    endif
endfunction

// Local: a free veil set for window i (pool built by WUI_FxCreatePool).
private function WUI_VeilAcquire takes integer i returns boolean
    local integer v = 0
    if WUI_AnimVeilSlot[i] != 0 then
        return true
    endif
    if WUI_VeilFrame[0] == null then
        return false
    endif
    loop
        exitwhen v >= WUI_VEIL_MAX
        if WUI_VeilOwner[v] == 0 then
            set WUI_VeilOwner[v] = i
            set WUI_AnimVeilSlot[i] = v + 1
            return true
        endif
        set v = v + 1
    endloop
    return false
endfunction

private function WUI_VeilRelease takes integer i returns nothing
    local integer v = WUI_AnimVeilSlot[i] - 1
    if v < 0 then
        return
    endif
    set WUI_AnimVeilSlot[i] = 0
    set WUI_VeilOwner[v] = 0
    call BlzFrameSetVisible(WUI_VeilFrame[v], false)
    call BlzFrameSetVisible(WUI_VeilRim[v], false)
    call BlzFrameSetVisible(WUI_VeilLogo[v], false)
endfunction

// Local: e = 0 covered .. 1 revealed. The veil covers [left + w * e, right],
// the gold / ice rim rides its edge and the WOS2 mark drifts with it.
private function WUI_VeilPaint takes integer i, real e returns nothing
    local integer v = WUI_AnimVeilSlot[i] - 1
    local framehandle root = WUI_AnimFrame[i]
    local real w
    local real h
    local real x
    local real a
    local real logoW
    if v < 0 then
        set root = null
        return
    endif
    set w = BlzFrameGetWidth(root)
    set h = BlzFrameGetHeight(root)
    if e >= 0.998 or w <= 0.001 or h <= 0.001 then
        call BlzFrameSetVisible(WUI_VeilFrame[v], false)
        call BlzFrameSetVisible(WUI_VeilRim[v], false)
        call BlzFrameSetVisible(WUI_VeilLogo[v], false)
        set root = null
        return
    endif
    if e < 0.0 then
        set e = 0.0
    endif
    set x = w * e
    call BlzFrameClearAllPoints(WUI_VeilFrame[v])
    call BlzFrameSetPoint(WUI_VeilFrame[v], FRAMEPOINT_TOPLEFT, root, FRAMEPOINT_TOPLEFT, x, 0.0)
    call BlzFrameSetPoint(WUI_VeilFrame[v], FRAMEPOINT_BOTTOMRIGHT, root, FRAMEPOINT_BOTTOMRIGHT, 0.0, 0.0)
    call BlzFrameSetAlpha(WUI_VeilFrame[v], WUI_VEIL_ALPHA)
    call BlzFrameSetVisible(WUI_VeilFrame[v], true)
    // Rim: fades in off the left edge and out before the right one.
    set a = RMinBJ(1.0, e / 0.06) * RMinBJ(1.0, (1.0 - e) / 0.18)
    call BlzFrameClearAllPoints(WUI_VeilRim[v])
    call BlzFrameSetPoint(WUI_VeilRim[v], FRAMEPOINT_TOPLEFT, root, FRAMEPOINT_TOPLEFT, x - 0.011, 0.003)
    call BlzFrameSetPoint(WUI_VeilRim[v], FRAMEPOINT_BOTTOMRIGHT, root, FRAMEPOINT_BOTTOMLEFT, x + 0.011, -0.003)
    call BlzFrameSetAlpha(WUI_VeilRim[v], R2I(235.0 * a + 0.5))
    call BlzFrameSetVisible(WUI_VeilRim[v], a > 0.01)
    // WOS2 mark: centred on the covered part, gone before the veil is half away.
    set a = 1.0 - e / 0.55
    if a > 0.0 and w - x > 0.06 then
        set logoW = RMinBJ(0.20, RMinBJ((w - x) * 0.70, h * 1.20))
        call BlzFrameSetSize(WUI_VeilLogo[v], logoW, logoW * 0.5)
        call BlzFrameClearAllPoints(WUI_VeilLogo[v])
        call BlzFrameSetPoint(WUI_VeilLogo[v], FRAMEPOINT_CENTER, root, FRAMEPOINT_CENTER, x * 0.5, 0.0)
        call BlzFrameSetAlpha(WUI_VeilLogo[v], R2I(255.0 * a * a + 0.5))
        call BlzFrameSetVisible(WUI_VeilLogo[v], true)
    else
        call BlzFrameSetVisible(WUI_VeilLogo[v], false)
    endif
    set root = null
endfunction

private function WUI_AnimInTime takes integer i returns real
    if WUI_AnimShell[i] then
        return WUI_SHELL_IN
    elseif WUI_AnimVeil[i] then
        return WUI_VEIL_IN
    elseif WUI_AnimExternal[i] or WUI_AnimDrop[i] then
        return WUI_DROP_IN
    endif
    return WUI_ANIM_IN
endfunction

private function WUI_AnimOutTime takes integer i returns real
    if WUI_AnimShell[i] then
        return WUI_SHELL_OUT
    elseif WUI_AnimVeil[i] then
        return WUI_VEIL_OUT
    elseif WUI_AnimExternal[i] or WUI_AnimDrop[i] then
        return WUI_DROP_OUT
    endif
    return WUI_ANIM_OUT
endfunction

// Local, read-only: children counts of the root and every tracked node.
private function WUI_AnimSignature takes integer i returns integer
    local integer n = WUI_AnimFirst[i]
    local integer last = n + WUI_AnimSize[i]
    local integer sum = BlzFrameGetChildrenCount(WUI_AnimFrame[i])
    loop
        exitwhen n >= last
        set sum = sum + BlzFrameGetChildrenCount(WUI_AnimNode[n])
        set n = n + 1
    endloop
    return sum
endfunction

// Local: the tracked tree still matches the window (safe to touch alpha).
private function WUI_AnimFresh takes integer i returns boolean
    if WUI_AnimAlphaOff or not WUI_AnimScanned[i] or WUI_AnimTrunc[i] then
        return false
    endif
    return WUI_AnimSignature(i) == WUI_AnimSig[i]
endfunction

// Local: adopt descendant alpha values an owner wrote during the motion.
private function WUI_AnimTrack takes integer i returns nothing
    local integer n = WUI_AnimFirst[i]
    local integer last = n + WUI_AnimSize[i]
    local integer forced = WUI_AnimForced[i]
    local integer a
    local integer d
    if forced < 0 or WUI_AnimNoAlpha[i] then
        return
    endif
    loop
        exitwhen n >= last
        set a = BlzFrameGetAlpha(WUI_AnimNode[n])
        set d = a - forced
        if d > WUI_AnimTol or d < -WUI_AnimTol then
            set d = a - WUI_AnimNodeAlpha[n]
            if d > 1 or d < -1 then
                set WUI_AnimNodeAlpha[n] = a
            endif
        endif
        set n = n + 1
    endloop
endfunction

// Local. A read within 1 of the previous capture keeps the previous value:
// repeated open/close never drifts on alpha read-back rounding.
private function WUI_AnimCapture takes integer i returns nothing
    local integer n = WUI_AnimFirst[i]
    local integer last = n + WUI_AnimSize[i]
    local integer a = BlzFrameGetAlpha(WUI_AnimFrame[i])
    local integer d
    if a <= 0 then
        set a = 255
    endif
    set d = a - WUI_AnimRootAlpha[i]
    if not WUI_AnimRootOk[i] or d > 1 or d < -1 then
        set WUI_AnimRootAlpha[i] = a
        set WUI_AnimRootOk[i] = true
    endif
    loop
        exitwhen n >= last
        set a = BlzFrameGetAlpha(WUI_AnimNode[n])
        set d = a - WUI_AnimNodeAlpha[n]
        if not WUI_AnimNodeOk[n] or d > 1 or d < -1 then
            set WUI_AnimNodeAlpha[n] = a
            set WUI_AnimNodeOk[n] = true
        endif
        set n = n + 1
    endloop
    set WUI_AnimForced[i] = -1
endfunction

// Local: root back to its place and own alpha, then every descendant top-down.
private function WUI_AnimRestore takes integer i returns nothing
    local integer n = WUI_AnimFirst[i]
    local integer last = n + WUI_AnimSize[i]
    call WUI_AnimMove(i, 0.0)
    if WUI_AnimNoAlpha[i] then
        set WUI_AnimForced[i] = -1
        return
    endif
    call WUI_AnimTrack(i)
    call BlzFrameSetAlpha(WUI_AnimFrame[i], WUI_AnimRootAlpha[i])
    loop
        exitwhen n >= last
        call BlzFrameSetAlpha(WUI_AnimNode[n], WUI_AnimNodeAlpha[n])
        set n = n + 1
    endloop
    set WUI_AnimForced[i] = -1
endfunction

// 0 hidden .. 1 shown, eased for the current direction.
private function WUI_AnimEase takes integer i returns real
    local real t = WUI_AnimT[i]
    if t < 0.0 then
        set t = 0.0
    elseif t > 1.0 then
        set t = 1.0
    endif
    if WUI_AnimVeil[i] then
        // Veil sweep: smoothstep both ways.
        return t * t * (3.0 - 2.0 * t)
    endif
    if WUI_AnimExternal[i] or WUI_AnimDrop[i] then
        if WUI_AnimPhase[i] == 2 then
            // Leaves slowly, then zips back up.
            return 1.0 - (1.0 - t) * (1.0 - t)
        endif
        // Drop: ease-out-back, a small settle past the resting place.
        set t = t - 1.0
        return 1.0 + 1.8 * t * t * t + 0.8 * t * t
    endif
    if WUI_AnimPhase[i] == 2 then
        // Close: smoothstep, leaves quickly at the end.
        return t * t * (3.0 - 2.0 * t)
    endif
    // Open: ease-out cubic.
    return 1.0 - (1.0 - t) * (1.0 - t) * (1.0 - t)
endfunction

// 09.12f, local: a shell window waits off-screen (park) or sits at its rest place.
// One relayout of the window tree per change, none while it stays put.
private function WUI_ShellPark takes integer i, boolean park returns nothing
    local real y = 0.0
    if not WUI_AnimHasPlace[i] or not WUI_AnimPlaced[i] then
        return
    endif
    if park then
        set y = WUI_SHELL_PARK
    endif
    if WUI_AnimOffset[i] == y and WUI_AnimOffsetX[i] == 0.0 and WUI_AnimGX[i] == 0.0 and WUI_AnimGY[i] == 0.0 then
        return
    endif
    set WUI_AnimOffset[i] = y
    set WUI_AnimOffsetX[i] = 0.0
    set WUI_AnimGX[i] = 0.0
    set WUI_AnimGY[i] = 0.0
    call WUI_AnimPlaceNow(i)
endfunction

// 09.12f, local: the WOS2 card over the window's rest rect, moved by (ox, oy).
// The card hangs on the root, so the root's own park offset is taken back out.
private function WUI_ShellPaint takes integer i, real ox, real oy returns nothing
    local integer v = WUI_AnimVeilSlot[i] - 1
    local framehandle root = WUI_AnimFrame[i]
    local real w
    local real h
    local real logoW
    if v < 0 then
        set root = null
        return
    endif
    set w = BlzFrameGetWidth(root)
    set h = BlzFrameGetHeight(root)
    if w <= 0.001 or h <= 0.001 then
        call BlzFrameSetVisible(WUI_VeilFrame[v], false)
        call BlzFrameSetVisible(WUI_VeilRim[v], false)
        call BlzFrameSetVisible(WUI_VeilLogo[v], false)
        set root = null
        return
    endif
    set ox = ox - WUI_AnimOffsetX[i]
    set oy = oy - WUI_AnimOffset[i]
    call BlzFrameClearAllPoints(WUI_VeilFrame[v])
    call BlzFrameSetPoint(WUI_VeilFrame[v], FRAMEPOINT_TOPLEFT, root, FRAMEPOINT_TOPLEFT, ox, oy)
    call BlzFrameSetPoint(WUI_VeilFrame[v], FRAMEPOINT_BOTTOMRIGHT, root, FRAMEPOINT_BOTTOMRIGHT, ox, oy)
    call BlzFrameSetAlpha(WUI_VeilFrame[v], WUI_VEIL_ALPHA)
    call BlzFrameSetVisible(WUI_VeilFrame[v], true)
    call BlzFrameSetVisible(WUI_VeilRim[v], false)
    // Same mark size / alpha WUI_VeilPaint starts the sweep with (no jump at the split).
    set logoW = RMinBJ(0.20, RMinBJ(w * 0.70, h * 1.20))
    call BlzFrameSetSize(WUI_VeilLogo[v], logoW, logoW * 0.5)
    call BlzFrameClearAllPoints(WUI_VeilLogo[v])
    call BlzFrameSetPoint(WUI_VeilLogo[v], FRAMEPOINT_CENTER, root, FRAMEPOINT_CENTER, ox, oy)
    call BlzFrameSetAlpha(WUI_VeilLogo[v], 255)
    call BlzFrameSetVisible(WUI_VeilLogo[v], true)
    set root = null
endfunction

// 09.12f, local. T 0..SPLIT: the card travels the window's path while the window
// (shown, so owners keep rendering it) waits off-screen. T SPLIT..1: the window is
// at rest and the card sweeps off it (WUI_VeilPaint). Close runs T back down.
private function WUI_ShellApply takes integer i returns nothing
    local real t = WUI_AnimT[i]
    local real u
    local real away
    if t < 0.0 then
        set t = 0.0
    elseif t > 1.0 then
        set t = 1.0
    endif
    if t < WUI_SHELL_SPLIT then
        set u = t / WUI_SHELL_SPLIT
        if WUI_AnimPhase[i] == 2 then
            // Leaves slowly, then zips away.
            set away = (1.0 - u) * (1.0 - u)
        else
            // Arrives with the drop ease (ease-out-back, a small settle).
            set u = u - 1.0
            set away = -(1.8 * u * u * u + 0.8 * u * u)
        endif
        call WUI_ShellPark(i, true)
        call WUI_ShellPaint(i, WUI_AnimDX[i] * away, WUI_AnimDY[i] * away)
    else
        set u = (t - WUI_SHELL_SPLIT) / (1.0 - WUI_SHELL_SPLIT)
        call WUI_ShellPark(i, false)
        call WUI_VeilPaint(i, u * u * (3.0 - 2.0 * u))
    endif
endfunction

private function WUI_AnimApply takes integer i returns nothing
    local real e
    local integer a
    if WUI_AnimShell[i] then
        call WUI_ShellApply(i)
        return
    endif
    set e = WUI_AnimEase(i)
    call WUI_AnimMove(i, 1.0 - e)
    if WUI_AnimVeil[i] then
        call WUI_VeilPaint(i, e)
    endif
    if WUI_AnimNoAlpha[i] then
        return
    endif
    // 09.12c: the drop ease overshoots 1.0 (position settle); alpha stops at the captured value.
    if e > 1.0 then
        set e = 1.0
    endif
    set a = R2I(I2R(WUI_AnimRootAlpha[i]) * e + 0.5)
    // Never 0: an owner writing alpha 0 must stay distinguishable.
    if a < 1 then
        set a = 1
    endif
    if a == WUI_AnimForced[i] then
        return
    endif
    call WUI_AnimTrack(i)
    call BlzFrameSetAlpha(WUI_AnimFrame[i], a)
    set WUI_AnimForced[i] = a
endfunction

private function WUI_AnimFinish takes integer i returns nothing
    if WUI_AnimPhase[i] == 2 then
        call BlzFrameSetVisible(WUI_AnimFrame[i], false)
        set WUI_AnimT[i] = 0.0
    else
        set WUI_AnimT[i] = 1.0
    endif
    // 09.12b: rest place both ways (a hidden mover anchor must not stay off-screen).
    call WUI_AnimMove(i, 0.0)
    set WUI_AnimPhase[i] = 0
    set WUI_AnimActive = WUI_AnimActive - 1
    call WUI_AnimRestore(i)
    call WUI_VeilRelease(i)
    set WUI_AnimNoAlpha[i] = false
endfunction

private function WUI_FxStep takes integer k returns nothing
    local real p = 1.0 - WUI_FxT[k] / WUI_FX_TIME
    local real e = 1.0 - (1.0 - p) * (1.0 - p) * (1.0 - p)
    local real pad = WUI_FX_PAD0 + (WUI_FX_PAD1 - WUI_FX_PAD0) * e
    local real fade = 1.0 - p
    local real rise = RMinBJ(1.0, p / 0.12)
    local framehandle target = WUI_FxTarget[k]
    call BlzFrameSetSize(WUI_FxFrame[k], BlzFrameGetWidth(target) + 2.0 * pad, BlzFrameGetHeight(target) + 2.0 * pad)
    call BlzFrameSetAlpha(WUI_FxFrame[k], R2I(WUI_FX_ALPHA * rise * fade * fade + 0.5))
    set target = null
endfunction

private function WUI_FxTick takes nothing returns nothing
    local integer k = 0
    loop
        exitwhen k >= WUI_FX_MAX
        if WUI_FxT[k] > 0.0 then
            set WUI_FxT[k] = WUI_FxT[k] - WUI_ANIM_STEP
            if WUI_FxT[k] <= 0.0 or not BlzFrameIsVisible(WUI_FxTarget[k]) then
                set WUI_FxT[k] = 0.0
                set WUI_FxActive = WUI_FxActive - 1
                call BlzFrameSetVisible(WUI_FxFrame[k], false)
                set WUI_FxTarget[k] = null
            else
                call WUI_FxStep(k)
            endif
        endif
        set k = k + 1
    endloop
endfunction

// Local presentation: a glow grows out of the pressed control and fades.
// Uses only the pool created by WUI_AnimStart; never looks frames up.
function WUI_FxPress takes framehandle target returns nothing
    local integer k
    local real w
    local real h
    if target == null or not WUI_Motion or not WUI_AnimStarted or WUI_FxFrame[0] == null then
        return
    endif
    // 09.12f: big click areas marked quiet (shop recipe tree / description) get no halo.
    if HaveSavedBoolean(WUI_PassiveFocusFrames, GetHandleId(target), 1) then
        return
    endif
    if not BlzFrameIsVisible(target) then
        return
    endif
    set w = BlzFrameGetWidth(target)
    set h = BlzFrameGetHeight(target)
    if w < 0.006 or h < 0.006 or w > 0.32 or h > 0.20 then
        return
    endif
    set k = WUI_FxNext
    set WUI_FxNext = WUI_FxNext + 1
    if WUI_FxNext >= WUI_FX_MAX then
        set WUI_FxNext = 0
    endif
    if WUI_FxT[k] <= 0.0 then
        set WUI_FxActive = WUI_FxActive + 1
    endif
    set WUI_FxT[k] = WUI_FX_TIME
    set WUI_FxTarget[k] = target
    call BlzFrameClearAllPoints(WUI_FxFrame[k])
    call BlzFrameSetPoint(WUI_FxFrame[k], FRAMEPOINT_CENTER, target, FRAMEPOINT_CENTER, 0.0, 0.0)
    call WUI_FxStep(k)
    call BlzFrameSetVisible(WUI_FxFrame[k], true)
endfunction

// 09.12b, local: shown gliding frames ease from their drawn place to the new one.
private function WUI_GlideTick takes nothing returns nothing
    local integer i = 1
    local boolean any = false
    loop
        exitwhen i > WUI_AnimCount
        if WUI_AnimGX[i] != 0.0 or WUI_AnimGY[i] != 0.0 then
            if BlzFrameIsVisible(WUI_AnimFrame[i]) then
                set WUI_AnimGX[i] = WUI_AnimGX[i] * 0.72
                set WUI_AnimGY[i] = WUI_AnimGY[i] * 0.72
            else
                set WUI_AnimGX[i] = 0.0
                set WUI_AnimGY[i] = 0.0
            endif
            if RAbsBJ(WUI_AnimGX[i]) < 0.0003 and RAbsBJ(WUI_AnimGY[i]) < 0.0003 then
                set WUI_AnimGX[i] = 0.0
                set WUI_AnimGY[i] = 0.0
            else
                set any = true
            endif
            if WUI_AnimPhase[i] == 0 and WUI_AnimPlaced[i] then
                call WUI_AnimPlaceNow(i)
            endif
        endif
        set i = i + 1
    endloop
    set WUI_GlideAny = any
endfunction

// 09.12d, local: a page change cross-fades the page content (text, icons, page
// label); the panel back and frame stay. p 0..0.5 the old page fades out, the page
// changes at 0.5 (onMid), p 0.5..1 the new page fades in from zero alpha.
private function WUI_WipeFade takes framehandle root, integer a returns nothing
    local integer k = 0
    if root == WUI_TestPanel then
        call BlzFrameSetAlpha(WUI_TestText, a)
        call BlzFrameSetAlpha(WUI_TestPageLabel, a)
    elseif root == WUI_InfoPanel then
        call BlzFrameSetAlpha(WUI_InfoTitle, a)
        call BlzFrameSetAlpha(WUI_InfoPageLabel, a)
        loop
            exitwhen k >= WUI_INFO_ROWS
            call BlzFrameSetAlpha(WUI_InfoIcon[k], a)
            call BlzFrameSetAlpha(WUI_InfoText[k], a)
            set k = k + 1
        endloop
    endif
endfunction

private function WUI_WipePaint takes real p returns nothing
    local real k
    if WUI_WipeRoot == null then
        return
    endif
    if p >= 1.0 then
        call WUI_WipeFade(WUI_WipeRoot, 255)
        return
    endif
    if p < 0.5 then
        set k = 1.0 - p * 2.0
    else
        set k = (p - 0.5) * 2.0
    endif
    set k = k * k * (3.0 - 2.0 * k)
    call WUI_WipeFade(WUI_WipeRoot, R2I(255.0 * k + 0.5))
endfunction

private function WUI_WipeTick takes nothing returns nothing
    set WUI_WipeT = WUI_WipeT + WUI_ANIM_STEP / WUI_WIPE_TIME
    if not WUI_WipeSwapped and (WUI_WipeT >= 0.5 or not BlzFrameIsVisible(WUI_WipeRoot)) then
        set WUI_WipeSwapped = true
        set WUI_WipeDue = WUI_WipeMid
    endif
    if WUI_WipeT >= 1.0 or not BlzFrameIsVisible(WUI_WipeRoot) then
        call WUI_WipePaint(1.0)
        set WUI_WipeRoot = null
        set WUI_WipeMid = null
    else
        call WUI_WipePaint(WUI_WipeT)
    endif
endfunction

// Local: turn the page of a shown panel with a content cross-fade; onMid (a
// condition that redraws the page) runs from the tick once the old page is out.
// A click during the fade-in mirrors it back into a fade-out (no alpha jump).
function WUI_PageWipe takes framehandle root, integer dir, trigger onMid returns nothing
    if root == null or not WUI_Motion or not WUI_AnimStarted or not BlzFrameIsVisible(root) then
        if WUI_WipeRoot != null then
            call WUI_WipePaint(1.0)
        endif
        set WUI_WipeRoot = null
        set WUI_WipeDue = onMid
        return
    endif
    if WUI_WipeRoot != null and WUI_WipeRoot != root then
        call WUI_WipePaint(1.0)
        set WUI_WipeT = 0.0
    elseif WUI_WipeRoot == null then
        set WUI_WipeT = 0.0
    elseif WUI_WipeT >= 0.5 then
        set WUI_WipeT = 1.0 - WUI_WipeT
    endif
    set WUI_WipeRoot = root
    set WUI_WipeDir = dir
    set WUI_WipeMid = onMid
    set WUI_WipeSwapped = false
    call WUI_WipePaint(WUI_WipeT)
endfunction

// 09.12b, local: the utility (info) panel shell slides under the inventory when
// folded and out of it when restored; its content shows once the shell has landed.
private function WUI_InfoShellPlace takes real e returns nothing
    local real back = (WUI_CHASSIS_RIGHT - WUI_HUD_RIGHT) * (1.0 - e)
    if WUI_InfoBack != null then
        call BlzFrameClearAllPoints(WUI_InfoBack)
        call BlzFrameSetAbsPoint(WUI_InfoBack, FRAMEPOINT_BOTTOMLEFT, WUI_HUD_RIGHT + WUI_HudShift - back, 0.000)
        call BlzFrameSetAbsPoint(WUI_InfoBack, FRAMEPOINT_TOPRIGHT, WUI_CHASSIS_RIGHT + WUI_HudShift - back, WUI_CHASSIS_TOP)
    endif
    if WUI_InfoChrome != null then
        call BlzFrameClearAllPoints(WUI_InfoChrome)
        call BlzFrameSetAbsPoint(WUI_InfoChrome, FRAMEPOINT_BOTTOMLEFT, WUI_HUD_RIGHT + WUI_HudShift - back, 0.000)
        call BlzFrameSetAbsPoint(WUI_InfoChrome, FRAMEPOINT_TOPRIGHT, WUI_CHASSIS_RIGHT + WUI_HudShift - back, WUI_CHASSIS_TOP)
    endif
endfunction

private function WUI_InfoSlideTick takes nothing returns nothing
    local real e
    set WUI_InfoSlideE = WUI_InfoSlideE + I2R(WUI_InfoSlideDir) * WUI_ANIM_STEP / 0.30
    if WUI_InfoSlideE >= 1.0 then
        set WUI_InfoSlideE = 1.0
        set WUI_InfoSlideDir = 0
        call WUI_InfoShellPlace(1.0)
        if WUI_InfoOwner != null then
            call BlzFrameSetVisible(WUI_InfoOwner, true)
        endif
        if WUI_InfoDivider != null then
            call BlzFrameSetVisible(WUI_InfoDivider, true)
        endif
        return
    elseif WUI_InfoSlideE <= 0.0 then
        set WUI_InfoSlideE = 0.0
        set WUI_InfoSlideDir = 0
        call WUI_InfoShellPlace(1.0)
        if WUI_InfoBack != null then
            call BlzFrameSetVisible(WUI_InfoBack, false)
        endif
        if WUI_InfoChrome != null then
            call BlzFrameSetVisible(WUI_InfoChrome, false)
        endif
        return
    endif
    set e = WUI_InfoSlideE
    // Out of the inventory: ease-out; back into it: ease-in.
    if WUI_InfoSlideDir > 0 then
        set e = 1.0 - (1.0 - e) * (1.0 - e) * (1.0 - e)
    else
        set e = e * e
    endif
    call WUI_InfoShellPlace(e)
endfunction

// Local: fold (show = false) or restore the info panel with the slide.
function WUI_InfoSlide takes boolean show returns nothing
    if not WUI_Motion or not WUI_AnimStarted or WUI_InfoBack == null then
        if WUI_InfoBack != null then
            if WUI_InfoSlideDir != 0 then
                // Motion switched off mid-slide: back to the resting place.
                call WUI_InfoShellPlace(1.0)
            endif
            call BlzFrameSetVisible(WUI_InfoBack, show)
        endif
        if WUI_InfoChrome != null then
            call BlzFrameSetVisible(WUI_InfoChrome, show)
        endif
        if WUI_InfoOwner != null then
            call BlzFrameSetVisible(WUI_InfoOwner, show)
        endif
        if WUI_InfoDivider != null then
            call BlzFrameSetVisible(WUI_InfoDivider, true)
        endif
        set WUI_InfoSlideE = 1.0
        if not show then
            set WUI_InfoSlideE = 0.0
        endif
        set WUI_InfoSlideDir = 0
        return
    endif
    if show then
        if WUI_InfoSlideE >= 1.0 and BlzFrameIsVisible(WUI_InfoBack) then
            return
        endif
        if not BlzFrameIsVisible(WUI_InfoBack) then
            set WUI_InfoSlideE = 0.0
            call WUI_InfoShellPlace(0.0)
        endif
        call BlzFrameSetVisible(WUI_InfoBack, true)
        if WUI_InfoChrome != null then
            call BlzFrameSetVisible(WUI_InfoChrome, true)
        endif
        if WUI_InfoDivider != null then
            call BlzFrameSetVisible(WUI_InfoDivider, false)
        endif
        set WUI_InfoSlideDir = 1
    else
        if WUI_InfoOwner != null then
            call BlzFrameSetVisible(WUI_InfoOwner, false)
        endif
        if WUI_InfoDivider != null then
            call BlzFrameSetVisible(WUI_InfoDivider, false)
        endif
        if not BlzFrameIsVisible(WUI_InfoBack) then
            set WUI_InfoSlideE = 0.0
            set WUI_InfoSlideDir = 0
            return
        endif
        set WUI_InfoSlideDir = -1
    endif
endfunction


private function WUI_AnimTick takes nothing returns nothing
    local integer i = 1
    if WUI_FxActive > 0 then
        call WUI_FxTick()
    endif
    if WUI_GlideAny then
        call WUI_GlideTick()
    endif
    if WUI_WipeRoot != null then
        call WUI_WipeTick()
    endif
    if WUI_WipeDue != null then
        set WUI_WipeMid = WUI_WipeDue
        set WUI_WipeDue = null
        call TriggerEvaluate(WUI_WipeMid)
    endif
    if WUI_InfoSlideDir != 0 then
        call WUI_InfoSlideTick()
    endif
    if WUI_PopFrame[0] != null or WUI_PopFrame[1] != null or WUI_PopFrame[2] != null or WUI_PopFrame[3] != null then
        call WUI_PopTick.evaluate()
    endif
    if WUI_AnimActive <= 0 then
        return
    endif
    loop
        exitwhen i > WUI_AnimCount
        if WUI_AnimPhase[i] == 1 then
            set WUI_AnimT[i] = WUI_AnimT[i] + WUI_ANIM_STEP / WUI_AnimInTime(i)
            if WUI_AnimT[i] >= 1.0 then
                call WUI_AnimFinish(i)
            else
                call WUI_AnimApply(i)
            endif
        elseif WUI_AnimPhase[i] == 2 then
            set WUI_AnimT[i] = WUI_AnimT[i] - WUI_ANIM_STEP / WUI_AnimOutTime(i)
            if WUI_AnimT[i] <= 0.0 then
                call WUI_AnimFinish(i)
            else
                call WUI_AnimApply(i)
            endif
        endif
        set i = i + 1
    endloop
endfunction

// 09.12c: windows that never fade their descendants (slide-only drawers, veil, the
// shop's own drop) never read the list. The flags come from synchronous build code.
// 09.12f: heavy windows (budget over WUI_ANIM_FADE_CAP, shell windows) are never scanned:
// they open without a descendant fade, so their trees are not walked at all.
private function WUI_AnimScanNeeded takes integer i returns boolean
    return WUI_ScanCached[i] != WUI_ScanGeneration and WUI_AnimFrame[i] != null and WUI_AnimCap[i] > 0 and WUI_AnimCap[i] <= WUI_ANIM_FADE_CAP and not WUI_AnimSlideOnly[i] and not WUI_AnimVeil[i] and not WUI_AnimShell[i] and not WUI_AnimExternal[i]
endfunction

// Synchronous thread (09.12c): walks at most WUI_ANIM_SCAN_BUDGET frames of the window
// being scanned into a staging list (preorder), then publishes the list in one step.
// Before: the whole tree (up to 6000 frames) in one tick every 0.10 s = periodic hitches.
// Handle lookups never depend on local state; only alpha writes do.
private function WUI_AnimScanWindow takes nothing returns boolean
    local integer i = WUI_ScanWin
    local integer cap
    local integer budget = WUI_ANIM_SCAN_BUDGET
    local integer first
    local integer oldSize
    local integer count
    local integer k
    local integer n
    local boolean moving
    local framehandle f
    if i <= 0 then
        return false
    endif
    // Leave headroom for the incremental pregame frame and tooltip builders.
    if WUI_StartupPending > 0 then
        set budget = 64
    endif
    set cap = WUI_AnimCap[i]
    if not WUI_ScanBegun then
        set WUI_ScanBegun = true
        set WUI_ScanSP = 0
        set WUI_ScanSize = 0
        set WUI_ScanTrunc = false
        set f = WUI_AnimFrame[i]
        set count = BlzFrameGetChildrenCount(f)
        set WUI_ScanSig = count
        set k = 0
        loop
            exitwhen k >= count or WUI_ScanSP >= WUI_ANIM_STACK_LIMIT
            set WUI_AnimStack[WUI_ScanSP] = BlzFrameGetChild(f, k)
            set WUI_ScanSP = WUI_ScanSP + 1
            set k = k + 1
        endloop
        if k < count then
            set WUI_ScanTrunc = true
        endif
    endif
    loop
        exitwhen WUI_ScanSP <= 0 or WUI_ScanSize >= cap or budget <= 0
        set WUI_ScanSP = WUI_ScanSP - 1
        set f = WUI_AnimStack[WUI_ScanSP]
        set WUI_AnimStack[WUI_ScanSP] = null
        if f != null then
            set WUI_ScanBuf[WUI_ScanSize] = f
            set WUI_ScanSize = WUI_ScanSize + 1
            set count = BlzFrameGetChildrenCount(f)
            set WUI_ScanSig = WUI_ScanSig + count
            set k = 0
            loop
                exitwhen k >= count or WUI_ScanSP >= WUI_ANIM_STACK_LIMIT
                set WUI_AnimStack[WUI_ScanSP] = BlzFrameGetChild(f, k)
                set WUI_ScanSP = WUI_ScanSP + 1
                set k = k + 1
            endloop
            if k < count then
                set WUI_ScanTrunc = true
            endif
        endif
        set budget = budget - 1
    endloop
    if WUI_ScanSP > 0 and WUI_ScanSize < cap then
        // Budget spent: the next scan step continues this window.
        set f = null
        return false
    endif
    if WUI_ScanSP > 0 then
        set WUI_ScanTrunc = true
    endif
    loop
        exitwhen WUI_ScanSP <= 0
        set WUI_ScanSP = WUI_ScanSP - 1
        set WUI_AnimStack[WUI_ScanSP] = null
    endloop
    // Publish: a moving window is restored with the old list and captured with the new.
    set moving = WUI_AnimPhase[i] != 0
    if moving then
        call WUI_AnimRestore(i)
    endif
    set first = WUI_AnimFirst[i]
    set oldSize = WUI_AnimSize[i]
    set n = 0
    loop
        exitwhen n >= WUI_ScanSize
        if WUI_AnimNode[first + n] != WUI_ScanBuf[n] then
            set WUI_AnimNodeOk[first + n] = false
            set WUI_AnimNode[first + n] = WUI_ScanBuf[n]
        endif
        set WUI_ScanBuf[n] = null
        set n = n + 1
    endloop
    loop
        exitwhen n >= oldSize
        set WUI_AnimNode[first + n] = null
        set WUI_AnimNodeOk[first + n] = false
        set n = n + 1
    endloop
    if WUI_AnimScanned[i] and WUI_ScanSize == oldSize and WUI_ScanSig == WUI_AnimSig[i] and not WUI_ScanTrunc then
        if WUI_ScanCalm[i] <= 0 then
            set WUI_ScanCalm[i] = 1
        elseif WUI_ScanCalm[i] < 32 then
            set WUI_ScanCalm[i] = WUI_ScanCalm[i] * 2
        endif
    else
        set WUI_ScanCalm[i] = 0
    endif
    // Cache stable trees once all owners have built their children. A new
    // shared construction batch invalidates this cache for every client.
    if WUI_StartupPending == 0 and WUI_ReadyDrainDone and (WUI_ScanCalm[i] >= 2 or WUI_ScanTrunc) then
        set WUI_ScanCached[i] = WUI_ScanGeneration
    endif
    set WUI_ScanSkipLeft[i] = WUI_ScanCalm[i]
    set WUI_AnimSize[i] = WUI_ScanSize
    set WUI_AnimSig[i] = WUI_ScanSig
    set WUI_AnimTrunc[i] = WUI_ScanTrunc
    set WUI_AnimScanned[i] = true
    if moving then
        call WUI_AnimCapture(i)
        call WUI_AnimApply(i)
    endif
    set WUI_ScanWin = 0
    set WUI_ScanBegun = false
    set f = null
    return false
endfunction

// Synchronous timer: continues the window being scanned, otherwise picks the next
// window that needs a list (round robin, windows without one are skipped).
private function WUI_AnimScanStep takes nothing returns nothing
    local integer tries = 0
    if WUI_AnimCount <= 0 or WUI_ReadyCount > 0 then
        return
    endif
    if WUI_ScanWin == 0 then
        loop
            exitwhen tries >= WUI_AnimCount or WUI_ScanWin != 0
            if WUI_AnimScanNext < 1 or WUI_AnimScanNext > WUI_AnimCount then
                set WUI_AnimScanNext = 1
            endif
            if WUI_AnimScanNeeded(WUI_AnimScanNext) then
                if WUI_ScanSkipLeft[WUI_AnimScanNext] > 0 then
                    set WUI_ScanSkipLeft[WUI_AnimScanNext] = WUI_ScanSkipLeft[WUI_AnimScanNext] - 1
                else
                    set WUI_ScanWin = WUI_AnimScanNext
                endif
            endif
            set WUI_AnimScanNext = WUI_AnimScanNext + 1
            set tries = tries + 1
        endloop
        if WUI_ScanWin == 0 then
            return
        endif
    endif
    call TriggerEvaluate(WUI_AnimScanThread)
endfunction

private function WUI_AnimProbeRead takes framehandle frame, integer value returns integer
    local integer d
    call BlzFrameSetAlpha(frame, value)
    set d = BlzFrameGetAlpha(frame) - value
    if d < 0 then
        return -d
    endif
    return d
endfunction

// "-uianim": read-back error, overwrite probe and per-window tree state.
private function WUI_AnimDebug takes nothing returns nothing
    local player p = GetTriggerPlayer()
    local integer i = 1
    local string s = "|cffffd36bUI anim|r tol " + I2S(WUI_AnimTol) + ", read err " + I2S(WUI_AnimProbeErr) + ", child after parent 100: " + I2S(WUI_AnimProbeOver)
    if WUI_AnimAlphaOff then
        set s = s + " |cffff6060alpha off|r"
    endif
    call DisplayTimedTextToPlayer(p, 0.0, 0.0, 30.0, s)
    set s = ""
    loop
        exitwhen i > WUI_AnimCount
        set s = s + "#" + I2S(i) + " " + I2S(WUI_AnimSize[i]) + "/" + I2S(WUI_AnimCap[i])
        if not WUI_AnimScanned[i] then
            set s = s + " new"
        elseif WUI_AnimTrunc[i] then
            set s = s + " |cffff6060full|r"
        endif
        set s = s + "  "
        if ModuloInteger(i, 6) == 0 or i == WUI_AnimCount then
            call DisplayTimedTextToPlayer(p, 0.0, 0.0, 30.0, s)
            set s = ""
        endif
        set i = i + 1
    endloop
    set p = null
endfunction

// Synchronous: alpha read-back calibration on an offscreen probe, press pool.
private function WUI_AnimCreateHelpers takes nothing returns nothing
    local framehandle probe = BlzCreateFrameByType("FRAME", "WOSAnimProbe", WUI_Root, "", 0)
    local framehandle child = BlzCreateFrameByType("BACKDROP", "WOSAnimProbeChild", probe, "", 0)
    local integer err = 0
    local integer k = 0
    local trigger chat = CreateTrigger()
    call BlzFrameSetVisible(probe, false)
    call BlzFrameClearAllPoints(probe)
    call BlzFrameSetAbsPoint(probe, FRAMEPOINT_CENTER, -0.30, -0.30)
    call BlzFrameSetSize(probe, 0.001, 0.001)
    set err = IMaxBJ(err, WUI_AnimProbeRead(child, 8))
    set err = IMaxBJ(err, WUI_AnimProbeRead(child, 35))
    set err = IMaxBJ(err, WUI_AnimProbeRead(child, 128))
    set err = IMaxBJ(err, WUI_AnimProbeRead(child, 205))
    set err = IMaxBJ(err, WUI_AnimProbeRead(child, 254))
    call BlzFrameSetAlpha(child, 13)
    call BlzFrameSetAlpha(probe, 100)
    set WUI_AnimProbeOver = BlzFrameGetAlpha(child)
    set WUI_AnimProbeErr = err
    set WUI_AnimTol = 3 + err
    // Unusable read-back: keep slides and press glows, never touch alpha.
    set WUI_AnimAlphaOff = err > 12
    // Press halo / window veil pools: WUI_FxCreatePool (needs the theme helpers).
    loop
        exitwhen k >= bj_MAX_PLAYER_SLOTS
        call TriggerRegisterPlayerChatEvent(chat, Player(k), "-uianim", true)
        set k = k + 1
    endloop
    call TriggerAddAction(chat, function WUI_AnimDebug)
    set probe = null
    set child = null
    set chat = null
endfunction

// Synchronous: after every UI owner has been built.
private function WUI_AnimStart takes nothing returns nothing
    if WUI_AnimStarted then
        return
    endif
    call WUI_AnimCreateHelpers()
    set WUI_AnimStarted = true
    set WUI_AnimScanThread = CreateTrigger()
    call TriggerAddCondition(WUI_AnimScanThread, Condition(function WUI_AnimScanWindow))
    // First pass also comes from the scan timer (no dispatch from frame startup).
    set WUI_AnimScanNext = 1
    call TimerStart(WUI_AnimTimer, WUI_ANIM_STEP, true, function WUI_AnimTick)
    if WUI_ANIM_SCAN then
        call TimerStart(WUI_AnimScanTimer, 0.10, true, function WUI_AnimScanStep)
    endif
endfunction

// Local: shown and not on its way out.
function WUI_AnimShown takes framehandle frame returns boolean
    local integer i = WUI_AnimSlot(frame)
    if frame == null then
        return false
    endif
    if i != 0 and WUI_AnimPhase[i] == 2 then
        return false
    endif
    return BlzFrameIsVisible(frame)
endfunction

// Local: 0 at rest .. 1 at the hidden end of a running open/close.
function WUI_AnimAway takes framehandle frame returns real
    local integer i = WUI_AnimSlot(frame)
    // 09.12f: a shell window is either at rest or parked off-screen, never in between.
    if i == 0 or WUI_AnimPhase[i] == 0 or WUI_AnimShell[i] then
        return 0.0
    endif
    return 1.0 - WUI_AnimEase(i)
endfunction

// 09.12f, local: an open / close motion is running (shell windows included).
function WUI_AnimMoving takes framehandle frame returns boolean
    local integer i = WUI_AnimSlot(frame)
    return i != 0 and WUI_AnimPhase[i] != 0
endfunction

// Local presentation: BlzFrameSetVisible with a fade (and slide) for registered frames.
function WUI_AnimSetVisible takes framehandle frame, boolean show returns nothing
    local integer i
    if frame == null then
        return
    endif
    set i = WUI_AnimSlot(frame)
    if i == 0 or not WUI_AnimStarted then
        call BlzFrameSetVisible(frame, show)
        return
    endif
    if not WUI_Motion then
        // 09.12e: instant. A motion left running by "-anim" ends at its rest place.
        if WUI_AnimPhase[i] != 0 then
            call WUI_AnimFinish(i)
        endif
        call BlzFrameSetVisible(frame, show)
        return
    endif
    if show then
        if WUI_AnimPhase[i] != 0 then
            // Reverse a close (or resume after a raw hide) from the current state.
            set WUI_AnimPhase[i] = 1
            if not BlzFrameIsVisible(frame) then
                call BlzFrameSetVisible(frame, true)
            endif
        elseif not BlzFrameIsVisible(frame) then
            set WUI_AnimNoAlpha[i] = WUI_AnimSlideOnly[i] or WUI_AnimVeil[i] or WUI_AnimShell[i] or WUI_AnimExternal[i] or not WUI_AnimFresh(i)
            if (WUI_AnimVeil[i] or WUI_AnimShell[i]) and not WUI_VeilAcquire(i) then
                set WUI_AnimNoAlpha[i] = false
                call BlzFrameSetVisible(frame, true)
                return
            endif
            if WUI_AnimNoAlpha[i] and not WUI_AnimSlides(i) and not WUI_AnimVeil[i] and not WUI_AnimShell[i] and not WUI_AnimExternal[i] then
                set WUI_AnimNoAlpha[i] = false
                call BlzFrameSetVisible(frame, true)
                return
            endif
            if not WUI_AnimNoAlpha[i] then
                call WUI_AnimCapture(i)
            endif
            set WUI_AnimT[i] = 0.0
            set WUI_AnimPhase[i] = 1
            set WUI_AnimActive = WUI_AnimActive + 1
            call WUI_AnimApply(i)
            call BlzFrameSetVisible(frame, true)
        endif
    else
        if WUI_AnimPhase[i] == 1 then
            set WUI_AnimPhase[i] = 2
        elseif WUI_AnimPhase[i] == 0 and BlzFrameIsVisible(frame) then
            set WUI_AnimNoAlpha[i] = WUI_AnimSlideOnly[i] or WUI_AnimVeil[i] or WUI_AnimShell[i] or WUI_AnimExternal[i] or not WUI_AnimFresh(i)
            if (WUI_AnimVeil[i] or WUI_AnimShell[i]) and not WUI_VeilAcquire(i) then
                set WUI_AnimNoAlpha[i] = false
                call BlzFrameSetVisible(frame, false)
                return
            endif
            if WUI_AnimNoAlpha[i] and not WUI_AnimSlides(i) and not WUI_AnimVeil[i] and not WUI_AnimShell[i] and not WUI_AnimExternal[i] then
                set WUI_AnimNoAlpha[i] = false
                call BlzFrameSetVisible(frame, false)
                return
            endif
            if not WUI_AnimNoAlpha[i] then
                call WUI_AnimCapture(i)
            endif
            set WUI_AnimT[i] = 1.0
            set WUI_AnimPhase[i] = 2
            set WUI_AnimActive = WUI_AnimActive + 1
        endif
    endif
endfunction

// Top action peers (1 vote kick / FF = window part 11, 2 send gold): one open at a
// time. Synchronous registration of the peer's panel.
function WUI_TopPeerRegister takes integer id, framehandle panel returns nothing
    set WUI_TopPeerFrame[id] = panel
endfunction

// Local: the peer still owns the slot (an owner closes itself when it lost it).
function WUI_TopPeerIs takes integer id returns boolean
    return WUI_TopPeerOwner == id
endfunction

// Local: id opens -> the other peers start closing at once (their owners follow on
// their next render through WUI_TopPeerIs).
function WUI_TopPeerClaim takes integer id returns nothing
    local integer k = 1
    set WUI_TopPeerOwner = id
    loop
        exitwhen k > 3
        if k != id and WUI_TopPeerFrame[k] != null then
            call WUI_AnimSetVisible(WUI_TopPeerFrame[k], false)
        endif
        set k = k + 1
    endloop
endfunction
// Local: hide at once (cancels a running fade and restores alpha).
function WUI_AnimHideNow takes framehandle frame returns nothing
    local integer i = WUI_AnimSlot(frame)
    if frame == null then
        return
    endif
    if i != 0 and WUI_AnimPhase[i] != 0 then
        set WUI_AnimPhase[i] = 2
        call WUI_AnimFinish(i)
    endif
    call BlzFrameSetVisible(frame, false)
endfunction


private function WUI_ThemeSlot takes framehandle target returns integer
    local integer id
    local integer slot
    if target == null then
        return 0
    endif
    set id = GetHandleId(target)
    set slot = LoadInteger(WUI_ThemeSlots, id, 0)
    if slot == 0 and WUI_ThemeCount < 8190 then
        set WUI_ThemeCount = WUI_ThemeCount + 1
        set slot = WUI_ThemeCount
        set WUI_ThemeFrame[slot] = target
        call SaveInteger(WUI_ThemeSlots, id, 0, slot)
    endif
    return slot
endfunction

private function WUI_ThemeSetRecordTexture takes integer slot returns nothing
    if WUI_ThemeWinter then
        call BlzFrameSetTexture(WUI_ThemeFrame[slot], WUI_ThemeWinterTexture[slot], WUI_ThemeTextureFlags[slot], WUI_ThemeTextureBlend[slot])
    else
        call BlzFrameSetTexture(WUI_ThemeFrame[slot], WUI_ThemeBaseTexture[slot], WUI_ThemeTextureFlags[slot], WUI_ThemeTextureBlend[slot])
    endif
endfunction

function WUI_ThemeTexture takes framehandle target, string path, integer flags, boolean blend returns nothing
    local integer key
    local string normal = null
    local string winter
    local integer slot
    if target == null then
        return
    endif
    if path != null and path != "" then
        set key = StringHash(StringCase(path, false))
        set normal = LoadStr(WUI_ThemeAssets, key, 0)
    endif
    if normal == null or normal == "" then
        set slot = LoadInteger(WUI_ThemeSlots, GetHandleId(target), 0)
        if slot > 0 then
            set WUI_ThemeBaseTexture[slot] = null
            set WUI_ThemeWinterTexture[slot] = null
        endif
        call BlzFrameSetTexture(target, path, flags, blend)
        return
    endif
    set winter = LoadStr(WUI_ThemeAssets, key, 1)
    set slot = WUI_ThemeSlot(target)
    if slot == 0 then
        if WUI_ThemeWinter then
            call BlzFrameSetTexture(target, winter, flags, blend)
        else
            call BlzFrameSetTexture(target, normal, flags, blend)
        endif
        return
    endif
    if WUI_ThemeBindingOwner != null then
        set WUI_ThemeTemplateOwner[slot] = WUI_ThemeBindingOwner
    endif
    set WUI_ThemeBaseTexture[slot] = normal
    set WUI_ThemeWinterTexture[slot] = winter
    set WUI_ThemeTextureFlags[slot] = flags
    set WUI_ThemeTextureBlend[slot] = blend
    call WUI_ThemeSetRecordTexture(slot)
endfunction

private function WUI_ThemeLabelText takes string text returns string
    if WUI_ThemeWinter then
        return text
    endif
    return "|cffd5b876" + SubString(text, 10, StringLength(text))
endfunction

// Local presentation state: true while THIS client shows the winter theme.
// Only for choosing between strings that were built synchronously.
function WUI_ThemeIsWinter takes nothing returns boolean
    return WUI_ThemeWinter
endfunction

function WUI_ThemeText takes framehandle target, string text returns nothing
    local integer slot
    if target == null then
        return
    endif
    if SubString(text, 0, 10) == "|cfff4f8fc" then
        set slot = WUI_ThemeSlot(target)
        if slot > 0 then
            set WUI_ThemeLabel[slot] = text
        endif
        call BlzFrameSetText(target, WUI_ThemeLabelText(text))
    else
        set slot = LoadInteger(WUI_ThemeSlots, GetHandleId(target), 0)
        if slot > 0 then
            set WUI_ThemeLabel[slot] = null
        endif
        call BlzFrameSetText(target, text)
    endif
endfunction

// 09.12b, local (WUI_AnimTick via .evaluate): score pop. The old number fades out
// (WUI_POP_OUT), then the new one fades in while it swells ~30 % and settles.
function WUI_PopTick takes nothing returns boolean
    local integer k = 0
    local real p
    loop
        exitwhen k >= WUI_POP_MAX
        if WUI_PopFrame[k] != null then
            set WUI_PopT[k] = WUI_PopT[k] + WUI_ANIM_STEP
            if WUI_PopT[k] < WUI_POP_OUT then
                call BlzFrameSetAlpha(WUI_PopFrame[k], R2I(255.0 * (1.0 - WUI_PopT[k] / WUI_POP_OUT) + 0.5))
            else
                if not WUI_PopSwapped[k] then
                    set WUI_PopSwapped[k] = true
                    call WUI_ThemeText(WUI_PopFrame[k], WUI_PopText[k])
                endif
                set p = (WUI_PopT[k] - WUI_POP_OUT) / WUI_POP_IN
                if p >= 1.0 then
                    call BlzFrameSetScale(WUI_PopFrame[k], WUI_PopScale[k])
                    call BlzFrameSetAlpha(WUI_PopFrame[k], 255)
                    set WUI_PopFrame[k] = null
                    set WUI_PopText[k] = null
                else
                    call BlzFrameSetScale(WUI_PopFrame[k], WUI_PopScale[k] * (1.0 + 0.30 * Sin(bj_PI * p)))
                    call BlzFrameSetAlpha(WUI_PopFrame[k], R2I(255.0 * RMinBJ(1.0, p / 0.35) + 0.5))
                endif
            endif
        endif
        set k = k + 1
    endloop
    return false
endfunction

// Local presentation: set a number with the pop (scale = the frame's normal scale).
// Same text -> nothing; a pop already running on the frame restarts with the new text.
function WUI_TextPop takes framehandle frame, string text, real scale returns nothing
    local integer k = 0
    local integer free = -1
    if frame == null then
        return
    endif
    if not WUI_Motion or not WUI_AnimStarted or not BlzFrameIsVisible(frame) then
        // A pop still running on this frame must not swap its older text in later.
        loop
            exitwhen k >= WUI_POP_MAX
            if WUI_PopFrame[k] == frame then
                call BlzFrameSetScale(frame, WUI_PopScale[k])
                call BlzFrameSetAlpha(frame, 255)
                set WUI_PopFrame[k] = null
                set WUI_PopText[k] = null
            endif
            set k = k + 1
        endloop
        call WUI_ThemeText(frame, text)
        return
    endif
    loop
        exitwhen k >= WUI_POP_MAX
        if WUI_PopFrame[k] == frame then
            set free = k
            exitwhen true
        elseif WUI_PopFrame[k] == null and free < 0 then
            set free = k
        endif
        set k = k + 1
    endloop
    if free < 0 then
        call WUI_ThemeText(frame, text)
        return
    endif
    set WUI_PopFrame[free] = frame
    set WUI_PopText[free] = text
    set WUI_PopScale[free] = scale
    set WUI_PopT[free] = 0.0
    set WUI_PopSwapped[free] = false
endfunction

private function WUI_ThemeNamed takes string name, integer context, string path returns nothing
    local framehandle part = BlzGetFrameByName(name, context)
    if part != null then
        call WUI_ThemeTexture(part, path, 0, true)
    endif
    set part = null
endfunction
private function WUI_ThemeBindTemplate takes string name, framehandle target, integer context returns nothing
    set WUI_ThemeBindingOwner = target
    if name == "LMPHorizontalSliderTemplate" then
        call WUI_ThemeNamed("LMPBar", context, "UI\\WOS\\slider-frost-clean-h.blp")
        call WUI_ThemeNamed("LMPBarDisabled", context, "UI\\WOS\\slider-frost-clean-h.blp")
        call WUI_ThemeNamed("LMPThumbBackdrop", context, "UI\\WOS\\slider-frost-thumb.blp")
        call WUI_ThemeNamed("LMPThumbDisabled", context, "UI\\WOS\\slider-frost-thumb.blp")
    elseif name == "LMPLinkEditTemplate" then
        call WUI_ThemeNamed("LMPLinkEditBack", context, "ui\\WOS\\button.blp")
    elseif name == "TasAbilityChargeBox" then
        call WUI_ThemeNamed("TasAbilityChargeBoxTexture", context, "ui\\WOS\\button.blp")
    elseif name == "WOSEditBox" then
        call WUI_ThemeNamed("WOSEditBoxBack", context, "ui\\WOS\\field.blp")
    elseif name == "WOSNativeEmptyAbility" then
        call WUI_ThemeNamed("WOSEmptyAbilityBack", context, "ui\\WOS\\slot-empty.blp")
        // 04.12: own 4 px edge - the 1 px border.blp line vanished per cell at ~47 px.
        call WUI_ThemeNamed("WOSEmptyAbilityBorder", context, "ui\\WOS\\slot-frame.blp")
    elseif name == "WOSNativeHUDSurface" then
        call WUI_ThemeNamed("WOSNativeHUDTexture", context, "ui\\WOS\\panel.blp")
    elseif name == "WOSNativeMenuSkin" then
        call WUI_ThemeNamed("WOSNativeMenuSkinEdge", context, "ui\\WOS\\border.blp")
        call WUI_ThemeNamed("WOSNativeMenuSkinFill", context, "ui\\WOS\\fill-normal.blp")
    elseif name == "WOSQBaddTemplate" then
        call WUI_ThemeNamed("WOSQBaddBack", context, "ui\\WOS\\QuickBuy\\qb-add-normal.blp")
        call WUI_ThemeNamed("WOSQBaddDisabled", context, "ui\\WOS\\QuickBuy\\qb-add-disabled.blp")
        call WUI_ThemeNamed("WOSQBaddPushed", context, "ui\\WOS\\QuickBuy\\qb-add-active.blp")
    elseif name == "WOSQBclearTemplate" then
        call WUI_ThemeNamed("WOSQBclearBack", context, "ui\\WOS\\QuickBuy\\qb-clear-normal.blp")
        call WUI_ThemeNamed("WOSQBclearDisabled", context, "ui\\WOS\\QuickBuy\\qb-clear-disabled.blp")
        call WUI_ThemeNamed("WOSQBclearPushed", context, "ui\\WOS\\QuickBuy\\qb-clear-active.blp")
    elseif name == "WOSQBhudremoveTemplate" then
        call WUI_ThemeNamed("WOSQBhudremoveBack", context, "ui\\WOS\\QuickBuy\\qb-hud-remove-normal.blp")
        call WUI_ThemeNamed("WOSQBhudremoveDisabled", context, "ui\\WOS\\QuickBuy\\qb-hud-remove-disabled.blp")
        call WUI_ThemeNamed("WOSQBhudremovePushed", context, "ui\\WOS\\QuickBuy\\qb-hud-remove-active.blp")
    elseif name == "WOSQBnextTemplate" then
        call WUI_ThemeNamed("WOSQBnextBack", context, "ui\\WOS\\QuickBuy\\qb-next-normal.blp")
        call WUI_ThemeNamed("WOSQBnextDisabled", context, "ui\\WOS\\QuickBuy\\qb-next-disabled.blp")
        call WUI_ThemeNamed("WOSQBnextPushed", context, "ui\\WOS\\QuickBuy\\qb-next-active.blp")
    elseif name == "WOSQBprevTemplate" then
        call WUI_ThemeNamed("WOSQBprevBack", context, "ui\\WOS\\QuickBuy\\qb-prev-normal.blp")
        call WUI_ThemeNamed("WOSQBprevDisabled", context, "ui\\WOS\\QuickBuy\\qb-prev-disabled.blp")
        call WUI_ThemeNamed("WOSQBprevPushed", context, "ui\\WOS\\QuickBuy\\qb-prev-active.blp")
    elseif name == "WOSQBrec-addTemplate" then
        call WUI_ThemeNamed("WOSQBrec-addBack", context, "ui\\WOS\\QuickBuy\\qb-rec-add-normal.blp")
        call WUI_ThemeNamed("WOSQBrec-addDisabled", context, "ui\\WOS\\QuickBuy\\qb-rec-add-disabled.blp")
        call WUI_ThemeNamed("WOSQBrec-addPushed", context, "ui\\WOS\\QuickBuy\\qb-rec-add-active.blp")
    elseif name == "WOSQBremoveTemplate" then
        call WUI_ThemeNamed("WOSQBremoveBack", context, "ui\\WOS\\QuickBuy\\qb-remove-normal.blp")
        call WUI_ThemeNamed("WOSQBremoveDisabled", context, "ui\\WOS\\QuickBuy\\qb-remove-disabled.blp")
        call WUI_ThemeNamed("WOSQBremovePushed", context, "ui\\WOS\\QuickBuy\\qb-remove-active.blp")
    elseif name == "WOSTextButtonTemplate" then
        call WUI_ThemeNamed("WOSTextButtonBack", context, "ui\\WOS\\fill-normal.blp")
        call WUI_ThemeNamed("WOSTextButtonDisabled", context, "ui\\WOS\\fill-disabled.blp")
        call WUI_ThemeNamed("WOSTextButtonPushed", context, "ui\\WOS\\fill-pressed.blp")
    elseif name == "WOSVerticalSlider" then
        call WUI_ThemeNamed("WOSVerticalSliderThumbBack", context, "UI\\WOS\\slider-frost-thumb.blp")
        call WUI_ThemeNamed("WOSVerticalSliderTrack", context, "UI\\WOS\\slider-frost-clean-v.blp")
    elseif name == "WOSTooltipBox" then
        call WUI_ThemeTexture(target, "UI\\Widgets\\ToolTips\\Human\\human-tooltip-background.blp", 0, true)
    endif
    set WUI_ThemeBindingOwner = null
endfunction

// Release registered children before the engine destroys a native frame tree.
function WUI_ThemeDestroy takes framehandle target returns nothing
    local integer slot = 1
    if target == null then
        return
    endif
    loop
        exitwhen slot > WUI_ThemeCount
        if WUI_ThemeFrame[slot] == target or WUI_ThemeTemplateOwner[slot] == target then
            call RemoveSavedInteger(WUI_ThemeSlots, GetHandleId(WUI_ThemeFrame[slot]), 0)
            set WUI_ThemeFrame[slot] = null
            set WUI_ThemeTemplateOwner[slot] = null
            set WUI_ThemeBaseTexture[slot] = null
            set WUI_ThemeWinterTexture[slot] = null
            set WUI_ThemeLabel[slot] = null
        endif
        set slot = slot + 1
    endloop
    call BlzDestroyFrame(target)
endfunction

function WUI_ThemeCreate takes string name, framehandle parent, integer level, integer context returns framehandle
    local framehandle target = BlzCreateFrame(name, parent, level, context)
    call WUI_ThemeBindTemplate(name, target, context)
    return target
endfunction

function WUI_ThemeCreateSimple takes string name, framehandle parent, integer context returns framehandle
    local framehandle target = BlzCreateSimpleFrame(name, parent, context)
    call WUI_ThemeBindTemplate(name, target, context)
    return target
endfunction

function WUI_ThemeCreateType takes string frameType, string name, framehandle parent, string template, integer context returns framehandle
    local framehandle target = BlzCreateFrameByType(frameType, name, parent, template, context)
    call WUI_ThemeBindTemplate(template, target, context)
    return target
endfunction

// 10.12 DESYNC FIX: the stock Esc / Allies / Log / Quit frames are looked up ONCE,
// synchronously, from WUI_Bootstrap. Before, the F9..F12/Esc key timer (a synced
// event, so every client ran it) did BlzGetFrameByName on frames that only the
// client who opened that menu had built -> a frame handle allocated on one
// client only -> desync (seen with a new player). Refresh uses cached handles.
private function WUI_ThemeEscCache takes nothing returns nothing
    if WUI_EscCached then
        return
    endif
    set WUI_EscCached = true
    set WUI_EscBack[0] = BlzGetFrameByName("EscMenuBackdrop", 0)
    set WUI_EscBack[1] = BlzGetFrameByName("EscMenuOptionsConfirmDialogBackdrop", 0)
    set WUI_EscBack[2] = BlzGetFrameByName("AllianceBackdrop", 0)
    set WUI_EscBack[3] = BlzGetFrameByName("ChatBackdrop", 0)
    set WUI_EscBack[4] = BlzGetFrameByName("LogBackdrop", 0)
    set WUI_EscBack[5] = BlzGetFrameByName("QuestBackdrop", 0)
    set WUI_EscBack[6] = BlzGetFrameByName("GameResultBackdrop", 0)
    set WUI_EscBack[7] = BlzGetFrameByName("GameSaveSplashBackdrop", 0)
    set WUI_EscBack[8] = BlzGetFrameByName("SuspendBackdrop", 0)
    set WUI_EscBack[9] = BlzGetFrameByName("UnresponsiveBackdrop", 0)
    set WUI_EscText[0] = BlzGetFrameByName("ConfirmQuitMessageText", 0)
    set WUI_EscText[1] = BlzGetFrameByName("ConfirmQuitQuitButtonText", 0)
    set WUI_EscText[2] = BlzGetFrameByName("ConfirmQuitCancelButtonText", 0)
endfunction

private function WUI_ThemeEscRefresh takes nothing returns nothing
    local integer color = BlzConvertColor(255, 252, 211, 18)
    local string backdrop = "UI\\WOS\\escape-christmas.blp"
    local integer k = 0
    // These stock backdrops share the EscMenuBackground skin key. The map's
    // fallback is gold, and the local theme swaps the art on the cached frames.
    if not WUI_EscCached then
        return
    endif
    loop
        exitwhen k > 9
        if WUI_EscBack[k] != null then
            call WUI_ThemeTexture(WUI_EscBack[k], backdrop, 0, true)
        endif
        set k = k + 1
    endloop
    if WUI_ThemeWinter then
        set color = BlzConvertColor(255, 235, 245, 255)
    endif
    set k = 0
    loop
        exitwhen k > 2
        if WUI_EscText[k] != null then
            call BlzFrameSetTextColor(WUI_EscText[k], color)
        endif
        set k = k + 1
    endloop
endfunction

private function WUI_ThemeEscKey takes nothing returns nothing
    call TimerStart(WUI_ThemeEscTimer, 0.06, false, function WUI_ThemeEscRefresh)
endfunction

// Local frame textures and text only. Profile and unlock policy are in AAINIT.
function WUI_ApplyTheme takes boolean winter returns nothing
    local integer slot = 1
    if WUI_ThemeWinter == winter then
        return
    endif
    set WUI_ThemeWinter = winter
    loop
        exitwhen slot > WUI_ThemeCount
        if WUI_ThemeBaseTexture[slot] != null then
            call WUI_ThemeSetRecordTexture(slot)
        endif
        if WUI_ThemeLabel[slot] != null then
            call BlzFrameSetText(WUI_ThemeFrame[slot], WUI_ThemeLabelText(WUI_ThemeLabel[slot]))
        endif
        set slot = slot + 1
    endloop
endfunction

private function WUI_ThemeRule takes string key, string normal, string winter returns nothing
    local integer hash = StringHash(StringCase(key, false))
    call SaveStr(WUI_ThemeAssets, hash, 0, normal)
    call SaveStr(WUI_ThemeAssets, hash, 1, winter)
endfunction

private function WUI_ThemeInit takes nothing returns nothing
    local trigger menu = CreateTrigger()
    local integer i = 0
    call WUI_ThemeRule("pick\\pickbutton_page_left.blp", "Pick\\PickButton_Page_Left.blp", "UI\\WOS\\Theme\\pick_pickbutton_page_left.blp")
    call WUI_ThemeRule("pick\\pickbutton_page_right.blp", "Pick\\PickButton_Page_Right.blp", "UI\\WOS\\Theme\\pick_pickbutton_page_right.blp")
    call WUI_ThemeRule("pick\\pickbutton_pick_manual.blp", "Pick\\PickButton_Pick_Manual.blp", "UI\\WOS\\Theme\\pick_pickbutton_pick_manual.blp")
    call WUI_ThemeRule("pick\\pickbutton_pick_random.blp", "Pick\\PickButton_Pick_Random.blp", "UI\\WOS\\Theme\\pick_pickbutton_pick_random.blp")
    call WUI_ThemeRule("pick\\repickbutton.blp", "Pick\\RepickButton.blp", "UI\\WOS\\Theme\\pick_repickbutton.blp")
    call WUI_ThemeRule("pick\\swapbutton.blp", "Pick\\SwapButton.blp", "UI\\WOS\\Theme\\pick_swapbutton.blp")
    call WUI_ThemeRule("replaceabletextures\\wosgold\\coin-256.blp", "ReplaceableTextures\\WOSGold\\coin-256.blp", "UI\\WOS\\Theme\\replaceabletextures_wosgold_coin-256.blp")
    call WUI_ThemeRule("ui\\widgets\\tooltips\\human\\human-tooltip-background.blp", "UI\\Widgets\\ToolTips\\Human\\human-tooltip-background.blp", "UI\\WOS\\Theme\\ui_widgets_tooltips_human_human-tooltip-background.blp")
    call WUI_ThemeRule("ui\\widgets\\tooltips\\human\\human-tooltip-background.dds", "UI\\Widgets\\ToolTips\\Human\\human-tooltip-background.dds", "UI\\WOS\\Theme\\ui_widgets_tooltips_human_human-tooltip-background.dds")
    call WUI_ThemeRule("ui\\widgets\\tooltips\\human\\human-tooltip-border.blp", "UI\\Widgets\\ToolTips\\Human\\human-tooltip-border.blp", "UI\\WOS\\Theme\\ui_widgets_tooltips_human_human-tooltip-border.blp")
    call WUI_ThemeRule("ui\\widgets\\tooltips\\human\\human-tooltip-border.dds", "UI\\Widgets\\ToolTips\\Human\\human-tooltip-border.dds", "UI\\WOS\\Theme\\ui_widgets_tooltips_human_human-tooltip-border.dds")
    call WUI_ThemeRule("ui\\wos\\attack-melee.blp", "ui\\WOS\\attack-melee.blp", "UI\\WOS\\Theme\\ui_wos_attack-melee.blp")
    call WUI_ThemeRule("ui\\wos\\attack-ranged.blp", "ui\\WOS\\attack-ranged.blp", "UI\\WOS\\Theme\\ui_wos_attack-ranged.blp")
    call WUI_ThemeRule("ui\\wos\\autobuy-off.blp", "ui\\WOS\\autobuy-off.blp", "UI\\WOS\\Theme\\ui_wos_autobuy-off.blp")
    call WUI_ThemeRule("ui\\wos\\autobuy-on.blp", "ui\\WOS\\autobuy-on.blp", "UI\\WOS\\Theme\\ui_wos_autobuy-on.blp")
    call WUI_ThemeRule("ui\\wos\\badge.blp", "ui\\WOS\\badge.blp", "UI\\WOS\\Theme\\ui_wos_badge.blp")
    call WUI_ThemeRule("ui\\wos\\bar-back.blp", "ui\\WOS\\bar-back.blp", "UI\\WOS\\Theme\\ui_wos_bar-back.blp")
    call WUI_ThemeRule("ui\\wos\\border.blp", "ui\\WOS\\border.blp", "UI\\WOS\\Theme\\ui_wos_border.blp")
    call WUI_ThemeRule("ui\\wos\\btn-buy.blp", "ui\\WOS\\btn-buy.blp", "UI\\WOS\\Theme\\ui_wos_btn-buy.blp")
    call WUI_ThemeRule("ui\\wos\\btn-sell.blp", "ui\\WOS\\btn-sell.blp", "UI\\WOS\\Theme\\ui_wos_btn-sell.blp")
    call WUI_ThemeRule("ui\\wos\\button.blp", "ui\\WOS\\button.blp", "UI\\WOS\\Theme\\ui_wos_button.blp")
    call WUI_ThemeRule("ui\\wos\\checked.blp", "ui\\WOS\\checked.blp", "UI\\WOS\\Theme\\ui_wos_checked.blp")
    call WUI_ThemeRule("ui\\wos\\damage-icon-edge.blp", "ui\\WOS\\damage-icon-edge.blp", "UI\\WOS\\Theme\\ui_wos_damage-icon-edge.blp")
    call WUI_ThemeRule("ui\\wos\\damage-row-edge.blp", "ui\\WOS\\damage-row-edge.blp", "UI\\WOS\\Theme\\ui_wos_damage-row-edge.blp")
    call WUI_ThemeRule("ui\\wos\\damage-window-edge.blp", "ui\\WOS\\damage-window-edge.blp", "UI\\WOS\\Theme\\ui_wos_damage-window-edge.blp")
    call WUI_ThemeRule("ui\\wos\\disabled.blp", "ui\\WOS\\disabled.blp", "UI\\WOS\\Theme\\ui_wos_disabled.blp")
    call WUI_ThemeRule("ui\\wos\\discord.blp", "ui\\WOS\\discord.blp", "UI\\WOS\\Theme\\ui_wos_discord.blp")
    call WUI_ThemeRule("ui\\wos\\divider-h.blp", "ui\\WOS\\divider-h.blp", "UI\\WOS\\Theme\\ui_wos_divider-h.blp")
    call WUI_ThemeRule("ui\\wos\\divider-v.blp", "ui\\WOS\\divider-v.blp", "UI\\WOS\\Theme\\ui_wos_divider-v.blp")
    call WUI_ThemeRule("ui\\wos\\drag-arrow-down.blp", "ui\\WOS\\drag-arrow-down.blp", "UI\\WOS\\Theme\\ui_wos_drag-arrow-down.blp")
    call WUI_ThemeRule("ui\\wos\\drag-arrow-left.blp", "ui\\WOS\\drag-arrow-left.blp", "UI\\WOS\\Theme\\ui_wos_drag-arrow-left.blp")
    call WUI_ThemeRule("ui\\wos\\drag-arrow-right.blp", "ui\\WOS\\drag-arrow-right.blp", "UI\\WOS\\Theme\\ui_wos_drag-arrow-right.blp")
    call WUI_ThemeRule("ui\\wos\\drag-arrow-up.blp", "ui\\WOS\\drag-arrow-up.blp", "UI\\WOS\\Theme\\ui_wos_drag-arrow-up.blp")
    call WUI_ThemeRule("ui\\wos\\esc-hover.blp", "ui\\WOS\\esc-hover.blp", "UI\\WOS\\Theme\\ui_wos_esc-hover.blp")
    call WUI_ThemeRule("ui\\wos\\escape-christmas.blp", "UI\\WOS\\panel.blp", "UI\\WOS\\Theme\\ui_wos_escape-christmas.blp")
    call WUI_ThemeRule("ui\\wos\\fastbuy-off.blp", "ui\\WOS\\fastbuy-off.blp", "UI\\WOS\\Theme\\ui_wos_fastbuy-off.blp")
    call WUI_ThemeRule("ui\\wos\\fastbuy-on.blp", "ui\\WOS\\fastbuy-on.blp", "UI\\WOS\\Theme\\ui_wos_fastbuy-on.blp")
    call WUI_ThemeRule("ui\\wos\\fastsell-off.blp", "ui\\WOS\\fastsell-off.blp", "UI\\WOS\\Theme\\ui_wos_fastsell-off.blp")
    call WUI_ThemeRule("ui\\wos\\fastsell-on.blp", "ui\\WOS\\fastsell-on.blp", "UI\\WOS\\Theme\\ui_wos_fastsell-on.blp")
    call WUI_ThemeRule("ui\\wos\\field.blp", "ui\\WOS\\field.blp", "UI\\WOS\\Theme\\ui_wos_field.blp")
    call WUI_ThemeRule("ui\\wos\\fill-disabled.blp", "ui\\WOS\\fill-disabled.blp", "UI\\WOS\\Theme\\ui_wos_fill-disabled.blp")
    call WUI_ThemeRule("ui\\wos\\fill-hover-blue.blp", "ui\\WOS\\fill-hover-blue.blp", "UI\\WOS\\Theme\\ui_wos_fill-hover-blue.blp")
    call WUI_ThemeRule("ui\\wos\\fill-hover.blp", "ui\\WOS\\fill-hover.blp", "UI\\WOS\\Theme\\ui_wos_fill-hover.blp")
    call WUI_ThemeRule("ui\\wos\\fill-normal.blp", "ui\\WOS\\fill-normal.blp", "UI\\WOS\\Theme\\ui_wos_fill-normal.blp")
    call WUI_ThemeRule("ui\\wos\\fill-pressed.blp", "ui\\WOS\\fill-pressed.blp", "UI\\WOS\\Theme\\ui_wos_fill-pressed.blp")
    call WUI_ThemeRule("ui\\wos\\fill-primary.blp", "ui\\WOS\\fill-primary.blp", "UI\\WOS\\Theme\\ui_wos_fill-primary.blp")
    call WUI_ThemeRule("ui\\wos\\fill-selected.blp", "ui\\WOS\\fill-selected.blp", "UI\\WOS\\Theme\\ui_wos_fill-selected.blp")
    call WUI_ThemeRule("ui\\wos\\flourish-l.blp", "ui\\WOS\\flourish-l.blp", "UI\\WOS\\Theme\\ui_wos_flourish-l.blp")
    call WUI_ThemeRule("ui\\wos\\flourish-r.blp", "ui\\WOS\\flourish-r.blp", "UI\\WOS\\Theme\\ui_wos_flourish-r.blp")
    call WUI_ThemeRule("ui\\wos\\gem.blp", "ui\\WOS\\gem.blp", "UI\\WOS\\Theme\\ui_wos_gem.blp")
    call WUI_ThemeRule("ui\\wos\\glyph-allycolor-1.blp", "ui\\WOS\\glyph-allycolor-1.blp", "UI\\WOS\\Theme\\ui_wos_glyph-allycolor-1.blp")
    call WUI_ThemeRule("ui\\wos\\glyph-allycolor-2.blp", "ui\\WOS\\glyph-allycolor-2.blp", "UI\\WOS\\Theme\\ui_wos_glyph-allycolor-2.blp")
    call WUI_ThemeRule("ui\\wos\\glyph-allycolor.blp", "ui\\WOS\\glyph-allycolor.blp", "UI\\WOS\\Theme\\ui_wos_glyph-allycolor.blp")
    call WUI_ThemeRule("ui\\wos\\glyph-camera.blp", "ui\\WOS\\glyph-camera.blp", "UI\\WOS\\Theme\\ui_wos_glyph-camera.blp")
    call WUI_ThemeRule("ui\\wos\\glyph-clear.blp", "ui\\WOS\\glyph-clear.blp", "UI\\WOS\\Theme\\ui_wos_glyph-clear.blp")
    call WUI_ThemeRule("ui\\wos\\glyph-close.blp", "ui\\WOS\\glyph-close.blp", "UI\\WOS\\Theme\\ui_wos_glyph-close.blp")
    call WUI_ThemeRule("ui\\wos\\glyph-collapse.blp", "ui\\WOS\\glyph-collapse.blp", "UI\\WOS\\Theme\\ui_wos_glyph-collapse.blp")
    call WUI_ThemeRule("ui\\wos\\glyph-cols1.blp", "ui\\WOS\\glyph-cols1.blp", "UI\\WOS\\Theme\\ui_wos_glyph-cols1.blp")
    call WUI_ThemeRule("ui\\wos\\glyph-cols2.blp", "ui\\WOS\\glyph-cols2.blp", "UI\\WOS\\Theme\\ui_wos_glyph-cols2.blp")
    call WUI_ThemeRule("ui\\wos\\glyph-cols3.blp", "ui\\WOS\\glyph-cols3.blp", "UI\\WOS\\Theme\\ui_wos_glyph-cols3.blp")
    call WUI_ThemeRule("ui\\wos\\glyph-crown.blp", "ui\\WOS\\glyph-crown.blp", "UI\\WOS\\Theme\\ui_wos_glyph-crown.blp")
    call WUI_ThemeRule("ui\\wos\\glyph-expand.blp", "ui\\WOS\\glyph-expand.blp", "UI\\WOS\\Theme\\ui_wos_glyph-expand.blp")
    call WUI_ThemeRule("ui\\wos\\glyph-hero-lock.blp", "ui\\WOS\\glyph-hero-lock.blp", "UI\\WOS\\Theme\\ui_wos_glyph-hero-lock.blp")
    call WUI_ThemeRule("ui\\wos\\arena-wipe-veil.blp", "UI\\WOS\\arena-wipe-veil.blp", "UI\\WOS\\Theme\\ui_wos_arena-wipe-veil.blp")
    call WUI_ThemeRule("ui\\wos\\arena-wipe-rim.blp", "UI\\WOS\\arena-wipe-rim.blp", "UI\\WOS\\Theme\\ui_wos_arena-wipe-rim.blp")
    call WUI_ThemeRule("ui\\wos\\arena-wipe-logo.blp", "UI\\WOS\\arena-wipe-logo.blp", "UI\\WOS\\Theme\\ui_wos_arena-wipe-logo.blp")
    // 13.12 UI Modern (F2): table rows, team plaques, damage share bar, tabs, header accent.
    call WUI_ThemeRule("ui\\wos\\row-a.blp", "UI\\WOS\\row-a.blp", "UI\\WOS\\Theme\\ui_wos_row-a.blp")
    call WUI_ThemeRule("ui\\wos\\row-b.blp", "UI\\WOS\\row-b.blp", "UI\\WOS\\Theme\\ui_wos_row-b.blp")
    call WUI_ThemeRule("ui\\wos\\row-self.blp", "UI\\WOS\\row-self.blp", "UI\\WOS\\Theme\\ui_wos_row-self.blp")
    call WUI_ThemeRule("ui\\wos\\team-red.blp", "UI\\WOS\\team-red.blp", "UI\\WOS\\Theme\\ui_wos_team-red.blp")
    call WUI_ThemeRule("ui\\wos\\team-blue.blp", "UI\\WOS\\team-blue.blp", "UI\\WOS\\Theme\\ui_wos_team-blue.blp")
    call WUI_ThemeRule("ui\\wos\\bar-dmg.blp", "UI\\WOS\\bar-dmg.blp", "UI\\WOS\\Theme\\ui_wos_bar-dmg.blp")
    call WUI_ThemeRule("ui\\wos\\tab-active.blp", "UI\\WOS\\tab-active.blp", "UI\\WOS\\Theme\\ui_wos_tab-active.blp")
    call WUI_ThemeRule("ui\\wos\\tab-idle.blp", "UI\\WOS\\tab-idle.blp", "UI\\WOS\\Theme\\ui_wos_tab-idle.blp")
    call WUI_ThemeRule("ui\\wos\\accent-h.blp", "UI\\WOS\\accent-h.blp", "UI\\WOS\\Theme\\ui_wos_accent-h.blp")
    // 09.12: tools/build_ui_motion_assets.py (press halo, VIP page accents).
    call WUI_ThemeRule("ui\\wos\\press-halo-h.blp", "UI\\WOS\\press-halo-h.blp", "UI\\WOS\\Theme\\ui_wos_press-halo-h.blp")
    call WUI_ThemeRule("ui\\wos\\press-halo-v.blp", "UI\\WOS\\press-halo-v.blp", "UI\\WOS\\Theme\\ui_wos_press-halo-v.blp")
    call WUI_ThemeRule("ui\\wos\\vip-sheen.blp", "UI\\WOS\\vip-sheen.blp", "UI\\WOS\\Theme\\ui_wos_vip-sheen.blp")
    call WUI_ThemeRule("ui\\wos\\vip-ribbon.blp", "UI\\WOS\\vip-ribbon.blp", "UI\\WOS\\Theme\\ui_wos_vip-ribbon.blp")
    call WUI_ThemeRule("ui\\wos\\glyph-ui.blp", "UI\\WOS\\glyph-ui.blp", "UI\\WOS\\Theme\\ui_wos_glyph-ui.blp")
    call WUI_ThemeRule("ui\\wos\\glyph-keyboard.blp", "ui\\WOS\\glyph-keyboard.blp", "UI\\WOS\\Theme\\ui_wos_glyph-keyboard.blp")
    call WUI_ThemeRule("ui\\wos\\glyph-link.blp", "ui\\WOS\\glyph-link.blp", "UI\\WOS\\Theme\\ui_wos_glyph-link.blp")
    call WUI_ThemeRule("ui\\wos\\glyph-load.blp", "ui\\WOS\\glyph-load.blp", "UI\\WOS\\Theme\\ui_wos_glyph-load.blp")
    call WUI_ThemeRule("ui\\wos\\glyph-menu.blp", "ui\\WOS\\glyph-menu.blp", "UI\\WOS\\Theme\\ui_wos_glyph-menu.blp")
    call WUI_ThemeRule("ui\\wos\\glyph-help.blp", "ui\\WOS\\glyph-help.blp", "UI\\WOS\\Theme\\ui_wos_glyph-help.blp")
    call WUI_ThemeRule("ui\\wos\\glyph-minimap-dots.blp", "ui\\WOS\\glyph-minimap-dots.blp", "UI\\WOS\\Theme\\ui_wos_glyph-minimap-dots.blp")
    call WUI_ThemeRule("ui\\wos\\glyph-minimap-icons.blp", "ui\\WOS\\glyph-minimap-icons.blp", "UI\\WOS\\Theme\\ui_wos_glyph-minimap-icons.blp")
    call WUI_ThemeRule("ui\\wos\\glyph-music.blp", "ui\\WOS\\glyph-music.blp", "UI\\WOS\\Theme\\ui_wos_glyph-music.blp")
    call WUI_ThemeRule("ui\\wos\\glyph-next.blp", "ui\\WOS\\glyph-next.blp", "UI\\WOS\\Theme\\ui_wos_glyph-next.blp")
    call WUI_ThemeRule("ui\\wos\\glyph-pause-stock-off.blp", "ui\\WOS\\glyph-pause-stock-off.blp", "UI\\WOS\\Theme\\ui_wos_glyph-pause-stock-off.blp")
    call WUI_ThemeRule("ui\\wos\\glyph-pause-stock-on.blp", "ui\\WOS\\glyph-pause-stock-on.blp", "UI\\WOS\\Theme\\ui_wos_glyph-pause-stock-on.blp")
    call WUI_ThemeRule("ui\\wos\\glyph-prev.blp", "ui\\WOS\\glyph-prev.blp", "UI\\WOS\\Theme\\ui_wos_glyph-prev.blp")
    call WUI_ThemeRule("ui\\wos\\glyph-repick-off.blp", "ui\\WOS\\glyph-repick-off.blp", "UI\\WOS\\Theme\\ui_wos_glyph-repick-off.blp")
    call WUI_ThemeRule("ui\\wos\\glyph-repick.blp", "ui\\WOS\\glyph-repick.blp", "UI\\WOS\\Theme\\ui_wos_glyph-repick.blp")
    call WUI_ThemeRule("ui\\wos\\glyph-stats.blp", "ui\\WOS\\glyph-stats.blp", "UI\\WOS\\Theme\\ui_wos_glyph-stats.blp")
    call WUI_ThemeRule("ui\\wos\\glyph-swap-off.blp", "ui\\WOS\\glyph-swap-off.blp", "UI\\WOS\\Theme\\ui_wos_glyph-swap-off.blp")
    call WUI_ThemeRule("ui\\wos\\glyph-swap.blp", "ui\\WOS\\glyph-swap.blp", "UI\\WOS\\Theme\\ui_wos_glyph-swap.blp")
    call WUI_ThemeRule("ui\\wos\\glyph-trash.blp", "ui\\WOS\\glyph-trash.blp", "UI\\WOS\\Theme\\ui_wos_glyph-trash.blp")
    // 15.12: F2 header train (tools/build_train_glyph.py).
    call WUI_ThemeRule("ui\\wos\\glyph-train.blp", "UI\\WOS\\glyph-train.blp", "UI\\WOS\\Theme\\ui_wos_glyph-train.blp")
    call WUI_ThemeRule("ui\\wos\\glyph-voice.blp", "ui\\WOS\\glyph-voice.blp", "UI\\WOS\\Theme\\ui_wos_glyph-voice.blp")
    call WUI_ThemeRule("ui\\wos\\heart.blp", "ui\\WOS\\heart.blp", "UI\\WOS\\Theme\\ui_wos_heart.blp")
    call WUI_ThemeRule("ui\\wos\\hover-glow.blp", "ui\\WOS\\hover-glow.blp", "UI\\WOS\\Theme\\ui_wos_hover-glow.blp")
    call WUI_ThemeRule("ui\\wos\\hover.blp", "ui\\WOS\\hover.blp", "UI\\WOS\\Theme\\ui_wos_hover.blp")
    // 14.12 UI Modern: the three bottom-HUD backings (main / minimap / info side)
    // use the frost m-panel-hud in winter instead of the 0.37b Christmas art.
    // Other Christmas art (shop, Esc menu, decorations) keeps its own files.
    call WUI_ThemeRule("ui\\wos\\hud-christmas.blp", "UI\\WOS\\panel.blp", "UI\\WOS\\Theme\\ui_wos_panel-hud.blp")
    call WUI_ThemeRule("ui\\wos\\hud-minimap-christmas.blp", "UI\\WOS\\panel.blp", "UI\\WOS\\Theme\\ui_wos_panel-hud.blp")
    call WUI_ThemeRule("ui\\wos\\hud-side-christmas.blp", "UI\\WOS\\panel.blp", "UI\\WOS\\Theme\\ui_wos_panel-hud.blp")
    call WUI_ThemeRule("ui\\wos\\icon-attack.blp", "ui\\WOS\\icon-attack.blp", "UI\\WOS\\Theme\\ui_wos_icon-attack.blp")
    call WUI_ThemeRule("ui\\wos\\icon-attackspeed.blp", "ui\\WOS\\icon-attackspeed.blp", "UI\\WOS\\Theme\\ui_wos_icon-attackspeed.blp")
    call WUI_ThemeRule("ui\\wos\\icon-frame.blp", "ui\\WOS\\icon-frame.blp", "UI\\WOS\\Theme\\ui_wos_icon-frame.blp")
    call WUI_ThemeRule("ui\\wos\\icon-hpregen.blp", "ui\\WOS\\icon-hpregen.blp", "UI\\WOS\\Theme\\ui_wos_icon-hpregen.blp")
    call WUI_ThemeRule("ui\\wos\\icon-magdmg.blp", "ui\\WOS\\icon-magdmg.blp", "UI\\WOS\\Theme\\ui_wos_icon-magdmg.blp")
    call WUI_ThemeRule("ui\\wos\\icon-magic.blp", "ui\\WOS\\icon-magic.blp", "UI\\WOS\\Theme\\ui_wos_icon-magic.blp")
    call WUI_ThemeRule("ui\\wos\\icon-magpen.blp", "ui\\WOS\\icon-magpen.blp", "UI\\WOS\\Theme\\ui_wos_icon-magpen.blp")
    call WUI_ThemeRule("ui\\wos\\icon-movespeed.blp", "ui\\WOS\\icon-movespeed.blp", "UI\\WOS\\Theme\\ui_wos_icon-movespeed.blp")
    call WUI_ThemeRule("ui\\wos\\icon-mpregen.blp", "ui\\WOS\\icon-mpregen.blp", "UI\\WOS\\Theme\\ui_wos_icon-mpregen.blp")
    call WUI_ThemeRule("ui\\wos\\icon-phys.blp", "ui\\WOS\\icon-phys.blp", "UI\\WOS\\Theme\\ui_wos_icon-phys.blp")
    call WUI_ThemeRule("ui\\wos\\icon-physdmg.blp", "ui\\WOS\\icon-physdmg.blp", "UI\\WOS\\Theme\\ui_wos_icon-physdmg.blp")
    call WUI_ThemeRule("ui\\wos\\icon-physpen.blp", "ui\\WOS\\icon-physpen.blp", "UI\\WOS\\Theme\\ui_wos_icon-physpen.blp")
    call WUI_ThemeRule("ui\\wos\\icon-range.blp", "ui\\WOS\\icon-range.blp", "UI\\WOS\\Theme\\ui_wos_icon-range.blp")
    call WUI_ThemeRule("ui\\wos\\info-panel-hide-off.blp", "ui\\WOS\\info-panel-hide-off.blp", "UI\\WOS\\Theme\\ui_wos_info-panel-hide-off.blp")
    call WUI_ThemeRule("ui\\wos\\info-panel-hide-on.blp", "ui\\WOS\\info-panel-hide-on.blp", "UI\\WOS\\Theme\\ui_wos_info-panel-hide-on.blp")
    call WUI_ThemeRule("ui\\wos\\keycap.blp", "ui\\WOS\\keycap.blp", "UI\\WOS\\Theme\\ui_wos_keycap.blp")
    call WUI_ThemeRule("ui\\wos\\line-h.blp", "ui\\WOS\\line-h.blp", "UI\\WOS\\Theme\\ui_wos_line-h.blp")
    call WUI_ThemeRule("ui\\wos\\line-v.blp", "ui\\WOS\\line-v.blp", "UI\\WOS\\Theme\\ui_wos_line-v.blp")
    call WUI_ThemeRule("ui\\wos\\menu-edge-button.blp", "ui\\WOS\\menu-edge-button.blp", "UI\\WOS\\Theme\\ui_wos_menu-edge-button.blp")
    call WUI_ThemeRule("ui\\wos\\menu-edge.blp", "ui\\WOS\\menu-edge.blp", "UI\\WOS\\Theme\\ui_wos_menu-edge.blp")
    call WUI_ThemeRule("ui\\wos\\menu-row.blp", "ui\\WOS\\menu-row.blp", "UI\\WOS\\Theme\\ui_wos_menu-row.blp")
    call WUI_ThemeRule("ui\\wos\\minimap-frame-bl.blp", "ui\\WOS\\minimap-frame-bl.blp", "UI\\WOS\\Theme\\ui_wos_minimap-frame-bl.blp")
    call WUI_ThemeRule("ui\\wos\\minimap-frame-bottom.blp", "ui\\WOS\\minimap-frame-bottom.blp", "UI\\WOS\\Theme\\ui_wos_minimap-frame-bottom.blp")
    call WUI_ThemeRule("ui\\wos\\minimap-frame-br.blp", "ui\\WOS\\minimap-frame-br.blp", "UI\\WOS\\Theme\\ui_wos_minimap-frame-br.blp")
    call WUI_ThemeRule("ui\\wos\\minimap-frame-left.blp", "ui\\WOS\\minimap-frame-left.blp", "UI\\WOS\\Theme\\ui_wos_minimap-frame-left.blp")
    call WUI_ThemeRule("ui\\wos\\minimap-frame-right.blp", "ui\\WOS\\minimap-frame-right.blp", "UI\\WOS\\Theme\\ui_wos_minimap-frame-right.blp")
    call WUI_ThemeRule("ui\\wos\\minimap-frame-tl.blp", "ui\\WOS\\minimap-frame-tl.blp", "UI\\WOS\\Theme\\ui_wos_minimap-frame-tl.blp")
    call WUI_ThemeRule("ui\\wos\\minimap-frame-top.blp", "ui\\WOS\\minimap-frame-top.blp", "UI\\WOS\\Theme\\ui_wos_minimap-frame-top.blp")
    call WUI_ThemeRule("ui\\wos\\minimap-frame-tr.blp", "ui\\WOS\\minimap-frame-tr.blp", "UI\\WOS\\Theme\\ui_wos_minimap-frame-tr.blp")
    call WUI_ThemeRule("ui\\wos\\minimap-hide-off.blp", "ui\\WOS\\minimap-hide-off.blp", "UI\\WOS\\Theme\\ui_wos_minimap-hide-off.blp")
    call WUI_ThemeRule("ui\\wos\\minimap-hide-on.blp", "ui\\WOS\\minimap-hide-on.blp", "UI\\WOS\\Theme\\ui_wos_minimap-hide-on.blp")
    call WUI_ThemeRule("ui\\wos\\minimap-terrain.blp", "ui\\WOS\\minimap-terrain.blp", "UI\\WOS\\Theme\\ui_wos_minimap-terrain.blp")
    call WUI_ThemeRule("ui\\wos\\ornate-bl.blp", "ui\\WOS\\ornate-bl.blp", "UI\\WOS\\Theme\\ui_wos_ornate-bl.blp")
    call WUI_ThemeRule("ui\\wos\\ornate-bottom.blp", "ui\\WOS\\ornate-bottom.blp", "UI\\WOS\\Theme\\ui_wos_ornate-bottom.blp")
    call WUI_ThemeRule("ui\\wos\\ornate-br.blp", "ui\\WOS\\ornate-br.blp", "UI\\WOS\\Theme\\ui_wos_ornate-br.blp")
    call WUI_ThemeRule("ui\\wos\\ornate-left.blp", "ui\\WOS\\ornate-left.blp", "UI\\WOS\\Theme\\ui_wos_ornate-left.blp")
    call WUI_ThemeRule("ui\\wos\\ornate-right.blp", "ui\\WOS\\ornate-right.blp", "UI\\WOS\\Theme\\ui_wos_ornate-right.blp")
    call WUI_ThemeRule("ui\\wos\\ornate-tl.blp", "ui\\WOS\\ornate-tl.blp", "UI\\WOS\\Theme\\ui_wos_ornate-tl.blp")
    call WUI_ThemeRule("ui\\wos\\ornate-top.blp", "ui\\WOS\\ornate-top.blp", "UI\\WOS\\Theme\\ui_wos_ornate-top.blp")
    call WUI_ThemeRule("ui\\wos\\ornate-tr.blp", "ui\\WOS\\ornate-tr.blp", "UI\\WOS\\Theme\\ui_wos_ornate-tr.blp")
    call WUI_ThemeRule("ui\\wos\\panel-soft.blp", "ui\\WOS\\panel-soft.blp", "UI\\WOS\\Theme\\ui_wos_panel-soft.blp")
    call WUI_ThemeRule("ui\\wos\\panel.blp", "ui\\WOS\\panel.blp", "UI\\WOS\\Theme\\ui_wos_panel.blp")
    call WUI_ThemeRule("ui\\wos\\pick-ban-off.blp", "ui\\WOS\\pick-ban-off.blp", "UI\\WOS\\Theme\\ui_wos_pick-ban-off.blp")
    call WUI_ThemeRule("ui\\wos\\pick-ban.blp", "ui\\WOS\\pick-ban.blp", "UI\\WOS\\Theme\\ui_wos_pick-ban.blp")
    call WUI_ThemeRule("ui\\wos\\pick-confirm-off.blp", "ui\\WOS\\pick-confirm-off.blp", "UI\\WOS\\Theme\\ui_wos_pick-confirm-off.blp")
    call WUI_ThemeRule("ui\\wos\\pick-confirm-wide-off.blp", "ui\\WOS\\pick-confirm-wide-off.blp", "UI\\WOS\\Theme\\ui_wos_pick-confirm-wide-off.blp")
    call WUI_ThemeRule("ui\\wos\\pick-confirm-wide.blp", "ui\\WOS\\pick-confirm-wide.blp", "UI\\WOS\\Theme\\ui_wos_pick-confirm-wide.blp")
    call WUI_ThemeRule("ui\\wos\\pick-confirm.blp", "ui\\WOS\\pick-confirm.blp", "UI\\WOS\\Theme\\ui_wos_pick-confirm.blp")
    call WUI_ThemeRule("ui\\wos\\pick-random-off.blp", "ui\\WOS\\pick-random-off.blp", "UI\\WOS\\Theme\\ui_wos_pick-random-off.blp")
    call WUI_ThemeRule("ui\\wos\\pick-random-wide-off.blp", "ui\\WOS\\pick-random-wide-off.blp", "UI\\WOS\\Theme\\ui_wos_pick-random-wide-off.blp")
    call WUI_ThemeRule("ui\\wos\\pick-random-wide.blp", "ui\\WOS\\pick-random-wide.blp", "UI\\WOS\\Theme\\ui_wos_pick-random-wide.blp")
    call WUI_ThemeRule("ui\\wos\\pick-random.blp", "ui\\WOS\\pick-random.blp", "UI\\WOS\\Theme\\ui_wos_pick-random.blp")
    call WUI_ThemeRule("ui\\wos\\pressed.blp", "ui\\WOS\\pressed.blp", "UI\\WOS\\Theme\\ui_wos_pressed.blp")
    call WUI_ThemeRule("ui\\wos\\quickbuy\\btnpas.blp", "ui\\WOS\\QuickBuy\\BTNPAS.blp", "UI\\WOS\\Theme\\ui_wos_quickbuy_btnpas.blp")
    call WUI_ThemeRule("ui\\wos\\quickbuy\\qb-add-active.blp", "ui\\WOS\\QuickBuy\\qb-add-active.blp", "UI\\WOS\\Theme\\ui_wos_quickbuy_qb-add-active.blp")
    call WUI_ThemeRule("ui\\wos\\quickbuy\\qb-add-disabled.blp", "ui\\WOS\\QuickBuy\\qb-add-disabled.blp", "UI\\WOS\\Theme\\ui_wos_quickbuy_qb-add-disabled.blp")
    call WUI_ThemeRule("ui\\wos\\quickbuy\\qb-add-hover.blp", "ui\\WOS\\QuickBuy\\qb-add-hover.blp", "UI\\WOS\\Theme\\ui_wos_quickbuy_qb-add-hover.blp")
    call WUI_ThemeRule("ui\\wos\\quickbuy\\qb-add-normal.blp", "ui\\WOS\\QuickBuy\\qb-add-normal.blp", "UI\\WOS\\Theme\\ui_wos_quickbuy_qb-add-normal.blp")
    call WUI_ThemeRule("ui\\wos\\quickbuy\\qb-bolt.blp", "ui\\WOS\\QuickBuy\\qb-bolt.blp", "UI\\WOS\\Theme\\ui_wos_quickbuy_qb-bolt.blp")
    call WUI_ThemeRule("ui\\wos\\quickbuy\\qb-clear-active.blp", "ui\\WOS\\QuickBuy\\qb-clear-active.blp", "UI\\WOS\\Theme\\ui_wos_quickbuy_qb-clear-active.blp")
    call WUI_ThemeRule("ui\\wos\\quickbuy\\qb-clear-disabled.blp", "ui\\WOS\\QuickBuy\\qb-clear-disabled.blp", "UI\\WOS\\Theme\\ui_wos_quickbuy_qb-clear-disabled.blp")
    call WUI_ThemeRule("ui\\wos\\quickbuy\\qb-clear-hover.blp", "ui\\WOS\\QuickBuy\\qb-clear-hover.blp", "UI\\WOS\\Theme\\ui_wos_quickbuy_qb-clear-hover.blp")
    call WUI_ThemeRule("ui\\wos\\quickbuy\\qb-clear-normal.blp", "ui\\WOS\\QuickBuy\\qb-clear-normal.blp", "UI\\WOS\\Theme\\ui_wos_quickbuy_qb-clear-normal.blp")
    call WUI_ThemeRule("ui\\wos\\quickbuy\\qb-drag.blp", "ui\\WOS\\QuickBuy\\qb-drag.blp", "UI\\WOS\\Theme\\ui_wos_quickbuy_qb-drag.blp")
    call WUI_ThemeRule("ui\\wos\\quickbuy\\qb-drop.blp", "ui\\WOS\\QuickBuy\\qb-drop.blp", "UI\\WOS\\Theme\\ui_wos_quickbuy_qb-drop.blp")
    call WUI_ThemeRule("ui\\wos\\quickbuy\\qb-error.blp", "ui\\WOS\\QuickBuy\\qb-error.blp", "UI\\WOS\\Theme\\ui_wos_quickbuy_qb-error.blp")
    call WUI_ThemeRule("ui\\wos\\quickbuy\\qb-first.blp", "ui\\WOS\\QuickBuy\\qb-first.blp", "UI\\WOS\\Theme\\ui_wos_quickbuy_qb-first.blp")
    call WUI_ThemeRule("ui\\wos\\quickbuy\\qb-gold.blp", "ui\\WOS\\QuickBuy\\qb-gold.blp", "UI\\WOS\\Theme\\ui_wos_quickbuy_qb-gold.blp")
    call WUI_ThemeRule("ui\\wos\\quickbuy\\qb-hud-remove-active.blp", "ui\\WOS\\QuickBuy\\qb-hud-remove-active.blp", "UI\\WOS\\Theme\\ui_wos_quickbuy_qb-hud-remove-active.blp")
    call WUI_ThemeRule("ui\\wos\\quickbuy\\qb-hud-remove-disabled.blp", "ui\\WOS\\QuickBuy\\qb-hud-remove-disabled.blp", "UI\\WOS\\Theme\\ui_wos_quickbuy_qb-hud-remove-disabled.blp")
    call WUI_ThemeRule("ui\\wos\\quickbuy\\qb-hud-remove-hover.blp", "ui\\WOS\\QuickBuy\\qb-hud-remove-hover.blp", "UI\\WOS\\Theme\\ui_wos_quickbuy_qb-hud-remove-hover.blp")
    call WUI_ThemeRule("ui\\wos\\quickbuy\\qb-hud-remove-normal.blp", "ui\\WOS\\QuickBuy\\qb-hud-remove-normal.blp", "UI\\WOS\\Theme\\ui_wos_quickbuy_qb-hud-remove-normal.blp")
    call WUI_ThemeRule("ui\\wos\\quickbuy\\qb-next-active.blp", "ui\\WOS\\QuickBuy\\qb-next-active.blp", "UI\\WOS\\Theme\\ui_wos_quickbuy_qb-next-active.blp")
    call WUI_ThemeRule("ui\\wos\\quickbuy\\qb-next-disabled.blp", "ui\\WOS\\QuickBuy\\qb-next-disabled.blp", "UI\\WOS\\Theme\\ui_wos_quickbuy_qb-next-disabled.blp")
    call WUI_ThemeRule("ui\\wos\\quickbuy\\qb-next-hover.blp", "ui\\WOS\\QuickBuy\\qb-next-hover.blp", "UI\\WOS\\Theme\\ui_wos_quickbuy_qb-next-hover.blp")
    call WUI_ThemeRule("ui\\wos\\quickbuy\\qb-next-normal.blp", "ui\\WOS\\QuickBuy\\qb-next-normal.blp", "UI\\WOS\\Theme\\ui_wos_quickbuy_qb-next-normal.blp")
    call WUI_ThemeRule("ui\\wos\\quickbuy\\qb-prev-active.blp", "ui\\WOS\\QuickBuy\\qb-prev-active.blp", "UI\\WOS\\Theme\\ui_wos_quickbuy_qb-prev-active.blp")
    call WUI_ThemeRule("ui\\wos\\quickbuy\\qb-prev-disabled.blp", "ui\\WOS\\QuickBuy\\qb-prev-disabled.blp", "UI\\WOS\\Theme\\ui_wos_quickbuy_qb-prev-disabled.blp")
    call WUI_ThemeRule("ui\\wos\\quickbuy\\qb-prev-hover.blp", "ui\\WOS\\QuickBuy\\qb-prev-hover.blp", "UI\\WOS\\Theme\\ui_wos_quickbuy_qb-prev-hover.blp")
    call WUI_ThemeRule("ui\\wos\\quickbuy\\qb-prev-normal.blp", "ui\\WOS\\QuickBuy\\qb-prev-normal.blp", "UI\\WOS\\Theme\\ui_wos_quickbuy_qb-prev-normal.blp")
    call WUI_ThemeRule("ui\\wos\\quickbuy\\qb-rec-add-active.blp", "ui\\WOS\\QuickBuy\\qb-rec-add-active.blp", "UI\\WOS\\Theme\\ui_wos_quickbuy_qb-rec-add-active.blp")
    call WUI_ThemeRule("ui\\wos\\quickbuy\\qb-rec-add-disabled.blp", "ui\\WOS\\QuickBuy\\qb-rec-add-disabled.blp", "UI\\WOS\\Theme\\ui_wos_quickbuy_qb-rec-add-disabled.blp")
    call WUI_ThemeRule("ui\\wos\\quickbuy\\qb-rec-add-hover.blp", "ui\\WOS\\QuickBuy\\qb-rec-add-hover.blp", "UI\\WOS\\Theme\\ui_wos_quickbuy_qb-rec-add-hover.blp")
    call WUI_ThemeRule("ui\\wos\\quickbuy\\qb-rec-add-normal.blp", "ui\\WOS\\QuickBuy\\qb-rec-add-normal.blp", "UI\\WOS\\Theme\\ui_wos_quickbuy_qb-rec-add-normal.blp")
    call WUI_ThemeRule("ui\\wos\\quickbuy\\qb-remove-active.blp", "ui\\WOS\\QuickBuy\\qb-remove-active.blp", "UI\\WOS\\Theme\\ui_wos_quickbuy_qb-remove-active.blp")
    call WUI_ThemeRule("ui\\wos\\quickbuy\\qb-remove-disabled.blp", "ui\\WOS\\QuickBuy\\qb-remove-disabled.blp", "UI\\WOS\\Theme\\ui_wos_quickbuy_qb-remove-disabled.blp")
    call WUI_ThemeRule("ui\\wos\\quickbuy\\qb-remove-hover.blp", "ui\\WOS\\QuickBuy\\qb-remove-hover.blp", "UI\\WOS\\Theme\\ui_wos_quickbuy_qb-remove-hover.blp")
    call WUI_ThemeRule("ui\\wos\\quickbuy\\qb-remove-normal.blp", "ui\\WOS\\QuickBuy\\qb-remove-normal.blp", "UI\\WOS\\Theme\\ui_wos_quickbuy_qb-remove-normal.blp")
    call WUI_ThemeRule("ui\\wos\\quickbuy\\qb-rim.blp", "ui\\WOS\\QuickBuy\\qb-rim.blp", "UI\\WOS\\Theme\\ui_wos_quickbuy_qb-rim.blp")
    call WUI_ThemeRule("ui\\wos\\selected.blp", "ui\\WOS\\selected.blp", "UI\\WOS\\Theme\\ui_wos_selected.blp")
    call WUI_ThemeRule("ui\\wos\\shop-catalogue.blp", "UI\\WOS\\panel.blp", "UI\\WOS\\Theme\\ui_wos_shop-catalogue.blp")
    call WUI_ThemeRule("ui\\wos\\shop-description.blp", "UI\\WOS\\panel.blp", "UI\\WOS\\Theme\\ui_wos_shop-description.blp")
    call WUI_ThemeRule("ui\\wos\\shop-festive.blp", "UI\\WOS\\panel.blp", "UI\\WOS\\Theme\\ui_wos_shop-festive.blp")
    call WUI_ThemeRule("ui\\wos\\shop-inventory.blp", "UI\\WOS\\panel.blp", "UI\\WOS\\Theme\\ui_wos_shop-inventory.blp")
    call WUI_ThemeRule("ui\\wos\\shop-quickbuy.blp", "UI\\WOS\\panel.blp", "UI\\WOS\\Theme\\ui_wos_shop-quickbuy.blp")
    call WUI_ThemeRule("ui\\wos\\shop-recipe.blp", "UI\\WOS\\panel.blp", "UI\\WOS\\Theme\\ui_wos_shop-recipe.blp")
    call WUI_ThemeRule("ui\\wos\\slider-clean-h.blp", "ui\\WOS\\slider-clean-h.blp", "UI\\WOS\\Theme\\ui_wos_slider-clean-h.blp")
    call WUI_ThemeRule("ui\\wos\\slider-clean-v.blp", "ui\\WOS\\slider-clean-v.blp", "UI\\WOS\\Theme\\ui_wos_slider-clean-v.blp")
    call WUI_ThemeRule("ui\\wos\\slider-frost-clean-h.blp", "UI\\WOS\\slider-clean-h.blp", "UI\\WOS\\Theme\\ui_wos_slider-frost-clean-h.blp")
    call WUI_ThemeRule("ui\\wos\\slider-frost-clean-v.blp", "UI\\WOS\\slider-clean-v.blp", "UI\\WOS\\Theme\\ui_wos_slider-frost-clean-v.blp")
    call WUI_ThemeRule("ui\\wos\\slider-frost-thumb.blp", "UI\\WOS\\slider-thumb.blp", "UI\\WOS\\Theme\\ui_wos_slider-frost-thumb.blp")
    call WUI_ThemeRule("ui\\wos\\slider-thumb.blp", "ui\\WOS\\slider-thumb.blp", "UI\\WOS\\Theme\\ui_wos_slider-thumb.blp")
    call WUI_ThemeRule("ui\\wos\\slider-track-h.blp", "ui\\WOS\\slider-track-h.blp", "UI\\WOS\\Theme\\ui_wos_slider-track-h.blp")
    call WUI_ThemeRule("ui\\wos\\slider-track.blp", "ui\\WOS\\slider-track.blp", "UI\\WOS\\Theme\\ui_wos_slider-track.blp")
    call WUI_ThemeRule("ui\\wos\\slot-empty.blp", "ui\\WOS\\slot-empty.blp", "UI\\WOS\\Theme\\ui_wos_slot-empty.blp")
    // 04.12: tools/build_shop_slot_textures.py
    call WUI_ThemeRule("ui\\wos\\slot-frame.blp", "UI\\WOS\\slot-frame.blp", "UI\\WOS\\Theme\\ui_wos_slot-frame.blp")
    call WUI_ThemeRule("ui\\wos\\shop-card.blp", "UI\\WOS\\shop-card.blp", "UI\\WOS\\Theme\\ui_wos_shop-card.blp")
    call WUI_ThemeRule("ui\\wos\\sell-fill.blp", "UI\\WOS\\sell-fill.blp", "UI\\WOS\\Theme\\ui_wos_sell-fill.blp")
    call WUI_ThemeRule("ui\\wos\\shop-card-wide.blp", "UI\\WOS\\shop-card-wide.blp", "UI\\WOS\\Theme\\ui_wos_shop-card-wide.blp")
    call WUI_ThemeRule("ui\\wos\\stat-agi.blp", "ui\\WOS\\stat-agi.blp", "UI\\WOS\\Theme\\ui_wos_stat-agi.blp")
    call WUI_ThemeRule("ui\\wos\\stat-int.blp", "ui\\WOS\\stat-int.blp", "UI\\WOS\\Theme\\ui_wos_stat-int.blp")
    call WUI_ThemeRule("ui\\wos\\stat-str.blp", "ui\\WOS\\stat-str.blp", "UI\\WOS\\Theme\\ui_wos_stat-str.blp")
    call WUI_ThemeRule("ui\\wos\\tab.blp", "ui\\WOS\\tab.blp", "UI\\WOS\\Theme\\ui_wos_tab.blp")
    call WUI_ThemeRule("ui\\wos\\toggle-off.blp", "ui\\WOS\\toggle-off.blp", "UI\\WOS\\Theme\\ui_wos_toggle-off.blp")
    call WUI_ThemeRule("ui\\wos\\toggle-on.blp", "ui\\WOS\\toggle-on.blp", "UI\\WOS\\Theme\\ui_wos_toggle-on.blp")
    call WUI_ThemeRule("ui\\wos\\toolbar-chat.blp", "ui\\WOS\\toolbar-chat.blp", "UI\\WOS\\Theme\\ui_wos_toolbar-chat.blp")
    call WUI_ThemeRule("ui\\wos\\toolbar-community.blp", "ui\\WOS\\toolbar-community.blp", "UI\\WOS\\Theme\\ui_wos_toolbar-community.blp")
    call WUI_ThemeRule("ui\\wos\\toolbar-emotes.blp", "ui\\WOS\\toolbar-emotes.blp", "UI\\WOS\\Theme\\ui_wos_toolbar-emotes.blp")
    call WUI_ThemeRule("ui\\wos\\toolbar-ping-muted.blp", "ui\\WOS\\toolbar-ping-muted.blp", "UI\\WOS\\Theme\\ui_wos_toolbar-ping-muted.blp")
    call WUI_ThemeRule("ui\\wos\\toolbar-ping.blp", "ui\\WOS\\toolbar-ping.blp", "UI\\WOS\\Theme\\ui_wos_toolbar-ping.blp")
    call WUI_ThemeRule("ui\\wos\\toolbar-shop.blp", "ui\\WOS\\toolbar-shop.blp", "UI\\WOS\\Theme\\ui_wos_toolbar-shop.blp")
    call WUI_ThemeRule("ui\\wos\\tooltip-edge.blp", "ui\\WOS\\tooltip-edge.blp", "UI\\WOS\\Theme\\ui_wos_tooltip-edge.blp")
    call WUI_ThemeRule("ui\\wos\\unchecked.blp", "ui\\WOS\\unchecked.blp", "UI\\WOS\\Theme\\ui_wos_unchecked.blp")
    call WUI_ThemeRule("ui\\wos\\vote-ff.blp", "ui\\WOS\\vote-ff.blp", "UI\\WOS\\Theme\\ui_wos_vote-ff.blp")
    call WUI_ThemeRule("ui\\wos\\vote-kick.blp", "ui\\WOS\\vote-kick.blp", "UI\\WOS\\Theme\\ui_wos_vote-kick.blp")
    call WUI_ThemeRule("ui\\wos\\wheel-base.blp", "ui\\WOS\\wheel-base.blp", "UI\\WOS\\Theme\\ui_wos_wheel-base.blp")
    call WUI_ThemeRule("ui\\wos\\wheel-ring.blp", "ui\\WOS\\wheel-ring.blp", "UI\\WOS\\Theme\\ui_wos_wheel-ring.blp")
    call WUI_ThemeRule("ui\\wos\\wos-app-link.blp", "ui\\WOS\\wos-app-link.blp", "UI\\WOS\\Theme\\ui_wos_wos-app-link.blp")
    call WUI_ThemeRule("wos\\discordicon", "WOS\\DiscordIcon.blp", "UI\\WOS\\Theme\\wos_discordicon.blp")
    call WUI_ThemeRule("wos\\discordicon.blp", "WOS\\DiscordIcon.blp", "UI\\WOS\\Theme\\wos_discordicon.blp")
    call WUI_ThemeRule("wos\\discordicon2", "WOS\\DiscordIcon2.blp", "UI\\WOS\\Theme\\wos_discordicon2.blp")
    call WUI_ThemeRule("wos\\discordicon2.blp", "WOS\\DiscordIcon2.blp", "UI\\WOS\\Theme\\wos_discordicon2.blp")
    loop
        exitwhen i >= bj_MAX_PLAYER_SLOTS
        call BlzTriggerRegisterPlayerKeyEvent(menu, Player(i), OSKEY_F9, 0, true)
        call BlzTriggerRegisterPlayerKeyEvent(menu, Player(i), OSKEY_F10, 0, true)
        call BlzTriggerRegisterPlayerKeyEvent(menu, Player(i), OSKEY_F11, 0, true)
        call BlzTriggerRegisterPlayerKeyEvent(menu, Player(i), OSKEY_F12, 0, true)
        call BlzTriggerRegisterPlayerKeyEvent(menu, Player(i), OSKEY_ESCAPE, 0, true)
        set i = i + 1
    endloop
    call TriggerAddAction(menu, function WUI_ThemeEscKey)
    set menu = null
endfunction



// Event-only cleanup for a LIVE button: owners must not destroy the triggering
// button (or its parent) before this call. Never pass cached/deferred handles.
// EDITBOX/slider/listbox callbacks deliberately do not call this helper.
// Mouse-up is used only by the Quick Buy button drag handler.
private function WUI_UpdateBarFill takes integer key, real value returns nothing
    local real low = LoadReal(WUI_BarInfo, key, 1)
    local real high = LoadReal(WUI_BarInfo, key, 0)
    local real part = 0.00
    if high > low then
        set part = RMaxBJ(0.00, RMinBJ(1.00, (value - low) / (high - low)))
    endif
    call SaveReal(WUI_BarInfo, key, 4, value)
    if HaveSavedHandle(WUI_BarInfo, key, 2) then
        call BlzFrameSetSize(LoadFrameHandle(WUI_BarInfo, key, 2), RMaxBJ(0.0002, LoadReal(WUI_BarInfo, key, 3) * part), 0.0060)
    endif
endfunction

private function WUI_OnSetMinMax takes framehandle frame, real minValue, real maxValue returns nothing
    local integer key = GetHandleId(frame)
    call SaveReal(WUI_BarInfo, key, 0, maxValue)
    call SaveReal(WUI_BarInfo, key, 1, minValue)
    if HaveSavedHandle(WUI_BarInfo, key, 2) then
        call WUI_UpdateBarFill(key, LoadReal(WUI_BarInfo, key, 4))
    endif
endfunction

private function WUI_OnSetBarValue takes framehandle frame, real value returns nothing
    local integer key = GetHandleId(frame)
    if HaveSavedReal(WUI_BarInfo, key, 0) then
        call WUI_UpdateBarFill(key, value)
    endif
endfunction

function WUI_FrameSetMinMaxValue takes framehandle frame, real low, real high returns nothing
    call WUI_OnSetMinMax(frame, low, high)
    call BlzFrameSetMinMaxValue(frame, low, high)
endfunction

function WUI_FrameSetValue takes framehandle frame, real value returns nothing
    call WUI_OnSetBarValue(frame, value)
    call BlzFrameSetValue(frame, value)
endfunction

// Already-created edit boxes can hold Warcraft focus after their parent is hidden.
function WUI_ReleaseShopTextFocus takes nothing returns nothing
    if FRAME_ShopSearchEditBox != null then
        call BlzFrameSetFocus(FRAME_ShopSearchEditBox, false)
    endif
    if FRAME_ShopVipLink != null then
        call BlzFrameSetFocus(FRAME_ShopVipLink, false)
    endif
endfunction

function WUI_ReleaseClickFocus takes nothing returns nothing
    local framehandle frame = BlzGetTriggerFrame()
    local frameeventtype ev = BlzGetTriggerFrameEvent()
    if frame != null and GetLocalPlayer() == GetTriggerPlayer() then
        if ev == FRAMEEVENT_CONTROL_CLICK or ev == FRAMEEVENT_CHECKBOX_CHECKED or ev == FRAMEEVENT_CHECKBOX_UNCHECKED or ev == FRAMEEVENT_MOUSE_UP then
            if ev != FRAMEEVENT_MOUSE_UP then
                // 09.12: passive controls get the same press halo (not a hover state).
                call WUI_FxPress(frame)
            endif
            call BlzFrameSetFocus(frame, false)
        endif
    endif
    set frame = null
    set ev = null
endfunction

// Hotkey/settings notice: the Settings window status line while it is open,
// otherwise the chat. Safe in synced code and inside a GetLocalPlayer block
// (it only writes per-player paint state and prints to that player).
function WUI_Notice takes player p, real duration, string message returns nothing
    local integer pid = GetPlayerId(p)
    if pid >= 0 and pid < 16 and WUI_SettingsOpen[pid] then
        set WUI_NoticeText[pid] = message
        set WUI_NoticeSerial[pid] = WUI_NoticeSerial[pid] + 1
    else
        call DisplayTimedTextToPlayer(p, 0, 0, duration, message)
    endif
endfunction

// Synced: close the Settings window of p (window part 15 hides at once for p,
// SettingsMenuUI follows the flag on its next tick).
function WUI_CloseSettingsFor takes player p returns nothing
    local integer pid = GetPlayerId(p)
    if pid < 0 or pid >= 16 or not WUI_SettingsOpen[pid] then
        return
    endif
    set WUI_SettingsOpen[pid] = false
    if GetLocalPlayer() == p and WUI_WindowPart[15] != null then
        call WUI_AnimSetVisible(WUI_WindowPart[15], false)
    endif
endfunction

// FIX12: only the LIVE interactive frame which delivered a real click.
// Call after business logic, before any destruction; never from deferred work.
// A deliberately disabled control stays disabled. No focus sink or SetFocus mix.
function WUI_ResetClickedButtonFocus takes nothing returns nothing
    local framehandle frame = BlzGetTriggerFrame()
    local frameeventtype ev = BlzGetTriggerFrameEvent()
    if frame != null and GetLocalPlayer() == GetTriggerPlayer() then
        if ev == FRAMEEVENT_CONTROL_CLICK or ev == FRAMEEVENT_CHECKBOX_CHECKED or ev == FRAMEEVENT_CHECKBOX_UNCHECKED then
            call WUI_FxPress(frame)
            // 09.12: like the shop path - the OS cursor is never moved
            // (BlzSetMousePos after the toggle made the mouse jump).
            if BlzFrameGetEnable(frame) then
                call BlzFrameSetEnable(frame, false)
                call BlzFrameSetEnable(frame, true)
            endif
        endif
    endif
    set frame = null
    set ev = null
endfunction

// Shop controls release their native focus without moving the OS cursor.
function WUI_ResetShopButtonFocus takes nothing returns nothing
    local framehandle frame = BlzGetTriggerFrame()
    local frameeventtype ev = BlzGetTriggerFrameEvent()
    if frame != null and GetLocalPlayer() == GetTriggerPlayer() then
        if ev == FRAMEEVENT_CONTROL_CLICK or ev == FRAMEEVENT_CHECKBOX_CHECKED or ev == FRAMEEVENT_CHECKBOX_UNCHECKED then
            // 09.12c: no press halo in the shop. The halo sits over the clicked
            // button for WUI_FX_TIME (0.36 s) and took the second click of a
            // double click (fast buy / fast sell window is 0.40 s).
            if BlzFrameGetEnable(frame) then
                call BlzFrameSetEnable(frame, false)
                call BlzFrameSetEnable(frame, true)
            endif
        endif
    endif
    set frame = null
    set ev = null
endfunction

// Agreed creation path only; ONE shared handler for passive BUTTON hit areas.
// Do not register a button here if its normal click handler already cleans up.
// 09.12f, synchronous: clicks on this frame never draw the press halo (WUI_FxPress).
// Used for large invisible click areas (shop recipe tree, description scroll).
function WUI_FxQuiet takes framehandle frame returns nothing
    if frame != null then
        call SaveBoolean(WUI_PassiveFocusFrames, GetHandleId(frame), 1, true)
    endif
endfunction

function WUI_RegisterPassiveFocus takes framehandle frame returns nothing
    local integer key
    if frame == null then
        return
    endif
    set key = GetHandleId(frame)
    if HaveSavedBoolean(WUI_PassiveFocusFrames, key, 0) then
        return
    endif
    if WUI_PassiveFocusClick == null then
        set WUI_PassiveFocusClick = CreateTrigger()
        call TriggerAddAction(WUI_PassiveFocusClick, function WUI_ReleaseClickFocus)
    endif
    call SaveBoolean(WUI_PassiveFocusFrames, key, 0, true)
    call BlzTriggerRegisterFrameEvent(WUI_PassiveFocusClick, frame, FRAMEEVENT_CONTROL_CLICK)
endfunction


// Geometry helpers precede the cached preference/menu presentation paths.
// Some clients report 0 width/height (minimised or windowed start): that put the
// left column (chat) in the screen centre. Fall back to 16:9, never narrower than 4:3.
function WUI_ScreenRight takes nothing returns real
    local integer w = BlzGetLocalClientWidth()
    local integer h = BlzGetLocalClientHeight()
    local real aspect = 16.0 / 9.0
    if w > 0 and h > 0 then
        set aspect = RMaxBJ(4.0 / 3.0, I2R(w) / I2R(h))
    endif
    return 0.400 + 0.300 * aspect
endfunction

// Framing uses the actual client width, including the widescreen gutters.
private function WUI_AreaWipeRect takes framehandle frame, real left, real right returns nothing
    call BlzFrameSetAbsPoint(frame, FRAMEPOINT_BOTTOMLEFT, left, 0.0)
    call BlzFrameSetAbsPoint(frame, FRAMEPOINT_TOPRIGHT, right, 0.600)
endfunction

private function WUI_AreaWipeEase takes real value returns real
    set value = RMaxBJ(0.0, RMinBJ(1.0, value))
    return value * value * (3.0 - 2.0 * value)
endfunction

private function WUI_PaintAreaWipe takes real time returns nothing
    local real screenRight = WUI_ScreenRight()
    local real screenLeft = 0.800 - screenRight
    local real left = screenLeft
    local real right = screenRight
    local real reveal = WUI_AreaWipeEase((time - WUI_AreaWipeOut) / (1.0 - WUI_AreaWipeOut))
    local real cover = WUI_AreaWipeEase(time / WUI_AreaWipeIn)
    local real logoAlpha = WUI_AreaWipeEase((time - 0.06) / 0.14) * (1.0 - reveal)
    local real rimX
    if WUI_AreaWipeReduced then
        call WUI_AreaWipeRect(WUI_AreaWipeVeil, screenLeft, screenRight)
        call BlzFrameSetAlpha(WUI_AreaWipeVeil, R2I(255.0 * cover * (1.0 - reveal)))
        call BlzFrameSetAbsPoint(WUI_AreaWipeLogo, FRAMEPOINT_CENTER, 0.400, 0.310)
        call BlzFrameSetVisible(WUI_AreaWipeRim, false)
    else
        set left = screenLeft + (screenRight - screenLeft) * reveal
        set right = screenLeft + (screenRight - screenLeft) * cover
        call WUI_AreaWipeRect(WUI_AreaWipeVeil, left, RMaxBJ(left + 0.0001, right))
        call BlzFrameSetAlpha(WUI_AreaWipeVeil, 255)
        set rimX = right
        if time >= WUI_AreaWipeOut then
            set rimX = left
        endif
        call WUI_AreaWipeRect(WUI_AreaWipeRim, RMaxBJ(screenLeft, rimX - 0.018), RMinBJ(screenRight + 0.0001, rimX + 0.018))
        call BlzFrameSetAlpha(WUI_AreaWipeRim, R2I(255.0 * (1.0 - reveal)))
        call BlzFrameSetVisible(WUI_AreaWipeRim, true)
        call BlzFrameSetAbsPoint(WUI_AreaWipeLogo, FRAMEPOINT_CENTER, 0.400 + 0.300 * reveal, 0.310)
    endif
    call BlzFrameSetAlpha(WUI_AreaWipeLogo, R2I(255.0 * logoAlpha))
endfunction

function WUI_CancelAreaWipe takes integer pid returns nothing
    set WUI_AreaWipeAge[pid] = 0
    if GetLocalPlayer() == Player(pid) and WUI_AreaWipeVeil != null then
        call BlzFrameSetVisible(WUI_AreaWipeVeil, false)
        call BlzFrameSetVisible(WUI_AreaWipeRim, false)
        call BlzFrameSetVisible(WUI_AreaWipeLogo, false)
    endif
endfunction

private function WUI_TickAreaWipe takes nothing returns nothing
    local integer pid = 0
    local integer step
    local boolean running = false
    loop
        exitwhen pid >= 10
        set step = WUI_AreaWipeAge[pid]
        if step >= WUI_AreaWipeTicks then
            call WUI_CancelAreaWipe(pid)
        elseif step > 0 then
            set running = true
            set WUI_AreaWipeAge[pid] = step + 1
            if GetLocalPlayer() == Player(pid) then
                call WUI_PaintAreaWipe(I2R(step) / I2R(WUI_AreaWipeTicks))
            endif
        endif
        set pid = pid + 1
    endloop
    if not running then
        call PauseTimer(WUI_AreaWipeTimer)
        set WUI_AreaWipeRunning = false
    endif
endfunction

function WUI_PlayAreaWipe takes integer pid returns boolean
    if WUI_AreaWipeVeil == null then
        return false
    endif
    if WUI_AreaWipeAge[pid] == 0 then
        set WUI_AreaWipeAge[pid] = 1
        if GetLocalPlayer() == Player(pid) then
            call WUI_PaintAreaWipe(0.0)
            call BlzFrameSetVisible(WUI_AreaWipeVeil, true)
            call BlzFrameSetVisible(WUI_AreaWipeLogo, true)
        endif
    else
        // Quick round resets reuse the existing cover and extend its hold.
        set WUI_AreaWipeAge[pid] = 1 + R2I(WUI_AreaWipeIn * I2R(WUI_AreaWipeTicks) + 0.5)
    endif
    if not WUI_AreaWipeRunning then
        set WUI_AreaWipeRunning = true
        call TimerStart(WUI_AreaWipeTimer, WUI_AreaWipeStep, true, function WUI_TickAreaWipe)
    endif
    return true
endfunction

// 09.12e: one local switch for every UI motion (windows, shop, F2, area sweep).
// 10.12: the "-anim" chat command is gone; Settings -> "No animations" calls this
// for the local player only (presentation state, nothing synced depends on it).
function WUI_SetMotionLocal takes boolean on returns nothing
    // The round transition has its own switch now (WUI_RoundWipeOffOf), so the
    // sweep keeps its normal look here.
    set WUI_Motion = on
endfunction

// 10.12, synced (Settings click / settings file): both switches of one player.
function WUI_ApplyMotionPrefs takes integer pid, boolean noAnim, boolean wipeOff returns nothing
    set WUI_NoAnimOf[pid] = noAnim
    set WUI_RoundWipeOffOf[pid] = wipeOff
    if GetLocalPlayer() == Player(pid) then
        call WUI_SetMotionLocal(not noAnim)
    endif
endfunction

// "T," record value: 1 = no animations, 2 = no round transition.
function WUI_MotionPrefsCode takes integer pid returns integer
    return IntegerTertiaryOp(WUI_NoAnimOf[pid], 1, 0) + IntegerTertiaryOp(WUI_RoundWipeOffOf[pid], 2, 0)
endfunction

private function WUI_NewAreaWipeLayer takes string name, string texture, integer level returns framehandle
    local framehandle frame = BlzCreateFrameByType("BACKDROP", name, WUI_Root, "", 0)
    call WUI_ThemeTexture(frame, texture, 0, true)
    call BlzFrameSetLevel(frame, level)
    call BlzFrameSetEnable(frame, false)
    call BlzFrameSetVisible(frame, false)
    return frame
endfunction

private function WUI_CreateAreaWipe takes nothing returns nothing
    set WUI_AreaWipeVeil = WUI_NewAreaWipeLayer("WOSAreaWipeVeil", "UI\\WOS\\arena-wipe-veil.blp", 130)
    set WUI_AreaWipeRim = WUI_NewAreaWipeLayer("WOSAreaWipeRim", "UI\\WOS\\arena-wipe-rim.blp", 131)
    set WUI_AreaWipeLogo = WUI_NewAreaWipeLayer("WOSAreaWipeLogo", "UI\\WOS\\arena-wipe-logo.blp", 132)
    call BlzFrameSetSize(WUI_AreaWipeLogo, 0.338, 0.169)
endfunction

// 03.12: index 0 was the Menu button; Stats / History / WOS App / Music (1..4)
// now share the whole 0.180 top-right panel (0.045 per slot).
function WUI_TopActionX takes integer index returns real
    if WUI_MENU_ROW then
        // 13.12 UI Modern: one row of seven icons (1 Stats, 2 UI, 3 WOS App,
        // 4 Music, 5 Settings, 6 Game Info, 7 Hide UI), step .026.
        return WUI_ScreenRight() - WUI_TOP_ICON_FIRST + I2R(index - 1) * WUI_TOP_ICON_STEP
    endif
    return WUI_ScreenRight() - 0.162 + I2R(index) * 0.036
endfunction

// A passive strip and label stay inside the original click target.
function WUI_IconCaption takes framehandle owner, string caption returns framehandle
    local framehandle band = BlzCreateFrameByType("BACKDROP", "WOSIconStrip", owner, "", 0)
    local framehandle text = BlzCreateFrameByType("TEXT", "WOSIconCaption", band, "", 0)
    call BlzFrameSetPoint(band, FRAMEPOINT_BOTTOM, owner, FRAMEPOINT_BOTTOM, 0.0, 0.0003)
    call BlzFrameSetSize(band, WUI_TOP_ICON_SIZE, 0.0065)
    call WUI_ThemeTexture(band, WUI_PANEL_TEXTURE, 0, true)
    call BlzFrameSetEnable(band, false)
    call BlzFrameSetScale(text, 0.53)
    call BlzFrameSetAllPoints(text, band)
    call BlzFrameSetTextAlignment(text, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
    call WUI_ThemeText(text, WUI_TEXT + caption + "|r")
    call BlzFrameSetEnable(text, false)
    set band = null
    return text
endfunction

// Offset from the right screen edge for WUI_PlaceRight (same slot as WUI_TopActionX).
function WUI_TopActionOffset takes integer index returns real
    if WUI_MENU_ROW then
        return WUI_TOP_ICON_FIRST - I2R(index - 1) * WUI_TOP_ICON_STEP
    endif
    return 0.162 - I2R(index) * 0.036
endfunction

function WUI_Place takes framehandle frame, real x, real y, real width, real height returns nothing
    local real dy
    if frame != null then
        // DY first: it records the new anchor (and the glide start) DX then reads.
        set dy = WUI_AnimPlaceDY(frame, x, y)
        call BlzFrameClearAllPoints(frame)
        call BlzFrameSetAbsPoint(frame, FRAMEPOINT_CENTER, x + WUI_AnimPlaceDX(frame), y + dy)
        call BlzFrameSetSize(frame, width, height)
    endif
endfunction


// UI cache only. Every frame already exists; field 9100 is reserved for docking.
// Child centred on its owner's centre (moves with a sliding owner).
function WUI_Pin takes framehandle child, framehandle owner, real x, real y, real width, real height returns nothing
    call BlzFrameClearAllPoints(child)
    call BlzFrameSetPoint(child, FRAMEPOINT_CENTER, owner, FRAMEPOINT_CENTER, x, y)
    call BlzFrameSetSize(child, width, height)
endfunction

function WUI_PlaceRight takes framehandle frame, real offset, real y, real width, real height returns nothing
    local integer slot
    if frame == null then
        return
    endif
    set slot = LoadInteger(WUI_ButtonStyle, GetHandleId(frame), 9100)
    if slot == 0 then
        set WUI_RightDockCount = WUI_RightDockCount + 1
        set slot = WUI_RightDockCount
        call SaveInteger(WUI_ButtonStyle, GetHandleId(frame), 9100, slot)
        set WUI_RightDockFrame[slot] = frame
    endif
    set WUI_RightDockOffset[slot] = offset
    set WUI_RightDockY[slot] = y
    set WUI_RightDockWidth[slot] = width
    set WUI_RightDockHeight[slot] = height
    call WUI_Place(frame, WUI_ScreenRight() - offset, y, width, height)
endfunction

function WUI_SetToggleState takes framehandle control, boolean on returns nothing
    local integer key = GetHandleId(control)
    if on then
        call WUI_ThemeTexture(LoadFrameHandle(WUI_ButtonStyle, key, 0), WUI_FILL_SELECTED, 0, true)
        call BlzFrameSetAlpha(LoadFrameHandle(WUI_ButtonStyle, key, 1), 255)
    else
        call WUI_ThemeTexture(LoadFrameHandle(WUI_ButtonStyle, key, 0), WUI_FILL_NORMAL, 0, true)
        call BlzFrameSetAlpha(LoadFrameHandle(WUI_ButtonStyle, key, 1), 140)
    endif
endfunction

function WUI_SetToggleGlyph takes framehandle control, string glyph returns nothing
    local framehandle icon = LoadFrameHandle(WUI_ButtonStyle, GetHandleId(control), 1)
    if icon != null then
        call WUI_ThemeTexture(icon, glyph, 0, true)
    endif
    set icon = null
endfunction

function WUI_GetInfoRoot takes nothing returns framehandle
    return WUI_InfoOwner
endfunction

function WUI_GetMinimapRoot takes nothing returns framehandle
    return WUI_MinimapOwner
endfunction

// The native terrain uses its original square and an explicit scale. Markers
// and pings use an unscaled plane so their offsets are in final HUD units.
function WUI_GetMinimapPlane takes nothing returns framehandle
    return WUI_MinimapPlane
endfunction

function WUI_FitMinimap takes nothing returns nothing
    if WUI_MinimapNative == null then
        return
    endif
    if WUI_MinimapBase == 0.00 then
        set WUI_MinimapBase = BlzFrameGetWidth(WUI_MinimapNative)
        if WUI_MinimapBase <= WUI_MINIMAP_SIZE or WUI_MinimapBase > 0.20 then
            set WUI_MinimapBase = 0.15
        endif
    endif
    call BlzFrameClearAllPoints(WUI_MinimapNative)
    call BlzFrameSetSize(WUI_MinimapNative, WUI_MinimapBase, WUI_MinimapBase)
    call BlzFrameSetScale(WUI_MinimapNative, WUI_MINIMAP_SIZE / WUI_MinimapBase)
    call BlzFrameSetAbsPoint(WUI_MinimapNative, FRAMEPOINT_BOTTOMLEFT, 0.004 + WUI_HudCenterDX, 0.004)
endfunction

function WUI_MinimapShown takes nothing returns boolean
    return not WUI_MinimapHiddenOf[GetPlayerId(GetLocalPlayer())]
endfunction

function WUI_GetTopActionOwner takes nothing returns framehandle
    return WUI_TopActionOwner
endfunction

function WUI_TopShown takes nothing returns boolean
    return WUI_TopVisible
endfunction

function WUI_InfoShown takes nothing returns boolean
    return not WUI_InfoHiddenOf[GetPlayerId(GetLocalPlayer())]
endfunction

// 15.12b: local. Horizontal offset that puts the middle of the visible bottom
// block (minimap if shown .. HUD / info side if shown) at the screen centre.
// shift / left are the trimmed WUI_SetHud values before the offset.
function WUI_HudCenterFor takes real shift, real left returns real
    local real l = 0.000
    local real r = WUI_HUD_RIGHT + shift
    if not WUI_MinimapShown() then
        set l = WUI_CHASSIS_LEFT + left
    endif
    if WUI_InfoShown() then
        set r = WUI_CHASSIS_RIGHT + shift
    endif
    return 0.400 - (l + r) * 0.50
endfunction

function WUI_RegisterMinimapPart takes framehandle part returns nothing
    if part != null then
        set WUI_MinimapPart[WUI_MinimapPartCount] = part
        set WUI_MinimapPartCount = WUI_MinimapPartCount + 1
        call BlzFrameSetVisible(part, WUI_MinimapShown())
    endif
endfunction

function WUI_RegisterInfoPart takes framehandle part returns nothing
    if part != null then
        set WUI_InfoPart[WUI_InfoPartCount] = part
        set WUI_InfoPartCount = WUI_InfoPartCount + 1
        call BlzFrameSetVisible(part, WUI_InfoShown())
    endif
endfunction

function WUI_ApplyPanelPreferences takes nothing returns nothing
    local integer i = 0
    local integer pid = GetPlayerId(GetLocalPlayer())
    local boolean minimap = WUI_MinimapShown()
    local boolean info = WUI_InfoShown()
    loop
        exitwhen i >= WUI_MinimapPartCount
        call BlzFrameSetVisible(WUI_MinimapPart[i], minimap)
        set i = i + 1
    endloop
    if WUI_MinimapNative != null then
        call WUI_FitMinimap()
        call BlzFrameSetVisible(WUI_MinimapNative, minimap and not WUI_OriginHidden)
    endif
    if WUI_MinimapPlane != null then
        call BlzFrameSetVisible(WUI_MinimapPlane, minimap and not WUI_OriginHidden)
    endif
    if WUI_MinimapStub != null then
        call BlzFrameSetVisible(WUI_MinimapStub, minimap and WUI_OriginHidden)
    endif
    if WUI_AllyColor != null then
        call BlzFrameSetVisible(WUI_AllyColor, minimap and not WUI_OriginHidden)
    endif
    if WUI_Terrain != null then
        call BlzFrameSetVisible(WUI_Terrain, minimap and not WUI_OriginHidden)
    endif
    if WUI_MiniDotsToggle != null then
        call BlzFrameSetVisible(WUI_MiniDotsToggle, minimap and not WUI_OriginHidden)
        call WUI_SetToggleState(WUI_MiniDotsToggle, WUI_MiniDotsOf[pid])
        if WUI_MiniDotsOf[pid] then
            call WUI_SetToggleGlyph(WUI_MiniDotsToggle, "UI\\WOS\\glyph-minimap-dots.blp")
        else
            call WUI_SetToggleGlyph(WUI_MiniDotsToggle, "UI\\WOS\\glyph-minimap-icons.blp")
        endif
    endif
    if WUI_StockPauseToggle != null then
        call WUI_SetToggleState(WUI_StockPauseToggle, WUI_StockPauseOf[pid])
        if WUI_StockPauseOf[pid] then
            call WUI_SetToggleGlyph(WUI_StockPauseToggle, "UI\\WOS\\glyph-pause-stock-on.blp")
        else
            call WUI_SetToggleGlyph(WUI_StockPauseToggle, "UI\\WOS\\glyph-pause-stock-off.blp")
        endif
    endif
    // 09.12b: the shell (back, chrome, content) slides out of / into the inventory.
    set i = 0
    loop
        exitwhen i >= WUI_InfoPartCount
        if WUI_InfoPart[i] != WUI_InfoBack and WUI_InfoPart[i] != WUI_InfoChrome and WUI_InfoPart[i] != WUI_InfoOwner then
            call BlzFrameSetVisible(WUI_InfoPart[i], info)
        endif
        set i = i + 1
    endloop
    call WUI_InfoSlide(info)
    if WUI_InventoryTitle != null then
        call BlzFrameSetVisible(WUI_InventoryTitle, info)
    endif
    if WUI_MinimapToggle != null then
        // 14.12 UI Modern feedback 5: the hide-minimap button is gone; Settings >
        // "Show minimap" switches it (same synced path). Handle and events kept.
        call BlzFrameSetVisible(WUI_MinimapToggle, false)
        call WUI_SetToggleState(WUI_MinimapToggle, WUI_MinimapHiddenOf[pid])
        if WUI_MinimapHiddenOf[pid] then
            call WUI_SetToggleGlyph(WUI_MinimapToggle, "UI\\WOS\\minimap-hide-on.blp")
        else
            call WUI_SetToggleGlyph(WUI_MinimapToggle, "UI\\WOS\\minimap-hide-off.blp")
        endif
    endif
    if WUI_InfoToggle != null then
        call BlzFrameSetVisible(WUI_InfoToggle, true)
        // Reuse one cached control. Clear the disappearing block when folded.
        if WUI_InfoHiddenOf[pid] then
            // 15.12: flush against the HUD right edge (was .7355, a .014 gap).
            call WUI_Place(WUI_InfoToggle, WUI_HUD_RIGHT + 0.0060 + WUI_HudShift, 0.0055, 0.010, 0.010)
        else
            call WUI_Place(WUI_InfoToggle, 0.8290 + WUI_HudShift, 0.0055, 0.010, 0.010)
        endif
        call WUI_SetToggleState(WUI_InfoToggle, WUI_InfoHiddenOf[pid])
        if WUI_InfoHiddenOf[pid] then
            call WUI_SetToggleGlyph(WUI_InfoToggle, "UI\\WOS\\info-panel-hide-off.blp")
        else
            call WUI_SetToggleGlyph(WUI_InfoToggle, "UI\\WOS\\info-panel-hide-on.blp")
        endif
    endif
    set i = 1
    loop
        exitwhen i > WUI_ColCount
        if WUI_ColRemember[i] then
            set WUI_ColOpen[i] = not WUI_HeroGuideHiddenOf[pid]
        endif
        call WUI_AnimSetVisible(WUI_ColPanel[i], WUI_ColActive[i] and WUI_ColOpen[i] and WUI_TopVisible)
        set i = i + 1
    endloop
endfunction

private function WUI_OnPanelToggle takes nothing returns nothing
    local integer pid = GetPlayerId(GetTriggerPlayer())
    if BlzGetTriggerFrame() == WUI_MinimapToggle then
        set WUI_MinimapHiddenOf[pid] = not WUI_MinimapHiddenOf[pid]
        set WUI_MinimapTouched[pid] = true
    elseif BlzGetTriggerFrame() == WUI_InfoToggle then
        set WUI_InfoHiddenOf[pid] = not WUI_InfoHiddenOf[pid]
        set WUI_InfoTouched[pid] = true
    elseif BlzGetTriggerFrame() == WUI_MiniDotsToggle then
        set WUI_MiniDotsOf[pid] = not WUI_MiniDotsOf[pid]
        set WUI_MiniDotsTouched[pid] = true
    elseif BlzGetTriggerFrame() == WUI_StockPauseToggle then
        set WUI_StockPauseOf[pid] = not WUI_StockPauseOf[pid]
        set WUI_StockPauseTouched[pid] = true
    endif
    // All clients apply their own presentation; no listener execution here.
    call WUI_ApplyPanelPreferences()
    call WUI_ResetClickedButtonFocus()
endfunction

// Synced (Hotkeys menu): 0 minimap hidden, 1 info panel hidden, 2 Common Info
// hidden, 3 classic dots instead of hero portraits on the minimap.
function WUI_SetPanelPref takes integer pid, integer kind, boolean on returns nothing
    if kind == 0 then
        set WUI_MinimapHiddenOf[pid] = on
        set WUI_MinimapTouched[pid] = true
    elseif kind == 1 then
        set WUI_InfoHiddenOf[pid] = on
        set WUI_InfoTouched[pid] = true
    elseif kind == 2 then
        set WUI_HeroGuideHiddenOf[pid] = on
    elseif kind == 3 then
        set WUI_MiniDotsOf[pid] = on
        set WUI_MiniDotsTouched[pid] = true
    elseif kind == 4 then
        // 05.12 v5: stock pause view (Settings switch / hotkey).
        set WUI_StockPauseOf[pid] = on
        set WUI_StockPauseTouched[pid] = true
    endif
    call WUI_ApplyPanelPreferences()
endfunction

// 05.12 v5: Pause View hotkey (synced key event).
private function WUI_OnPauseViewKey takes nothing returns nothing
    local player p = GetTriggerPlayer()
    local integer pid = GetPlayerId(p)
    call WUI_SetPanelPref(pid, 4, not WUI_StockPauseOf[pid])
    if WUI_StockPauseOf[pid] then
        call WUI_Notice(p, 2.00, WUI_GOLD + "Stock pause view: ON|r")
    else
        call WUI_Notice(p, 2.00, WUI_GOLD + "Stock pause view: OFF|r")
    endif
    set p = null
endfunction

function WUI_SettingsUIRecord takes integer pid returns string
    local integer flags = 0
    if WUI_MinimapHiddenOf[pid] then
        set flags = flags + 1
    endif
    if WUI_InfoHiddenOf[pid] then
        set flags = flags + 2
    endif
    if WUI_HeroGuideHiddenOf[pid] then
        set flags = flags + 4
    endif
    if WUI_MiniDotsOf[pid] then
        set flags = flags + 8
    endif
    if WUI_StockPauseOf[pid] then
        set flags = flags + 16
    endif
    return "U," + I2S(flags) + "|"
endfunction

function WUI_ApplySettingsUIRecord takes integer pid, integer flags returns nothing
    if flags < 0 or flags > 31 then
        return
    endif
    if not WUI_MinimapTouched[pid] then
        set WUI_MinimapHiddenOf[pid] = ModuloInteger(flags, 2) == 1
    endif
    if not WUI_InfoTouched[pid] then
        set WUI_InfoHiddenOf[pid] = ModuloInteger(flags, 4) >= 2
    endif
    set WUI_HeroGuideHiddenOf[pid] = ModuloInteger(flags, 8) >= 4
    if not WUI_MiniDotsTouched[pid] then
        set WUI_MiniDotsOf[pid] = ModuloInteger(flags, 16) >= 8
    endif
    if not WUI_StockPauseTouched[pid] then
        set WUI_StockPauseOf[pid] = flags >= 16
    endif
endfunction




// Library initializers register owners only. No frame native may run until the
// bootstrap timer fires in game time; every client allocates the same handles.
// One trigger per owner also keeps large UI builds in separate JASS threads.
private function WUI_OwnerFinished takes nothing returns nothing
    set WUI_ReadyOk = true
endfunction

function WUI_OnReady takes code callback returns nothing
    local trigger owner = CreateTrigger()
    call TriggerAddAction(owner, callback)
    call TriggerAddAction(owner, function WUI_OwnerFinished)
    if WUI_Ready then
        call TriggerExecute(owner)
        call DestroyTrigger(owner)
    else
        set WUI_ReadyCount = WUI_ReadyCount + 1
        set WUI_ReadyOwner[WUI_ReadyCount] = owner
    endif
    set owner = null
endfunction

// All WUI_OnReady owners have run (they run one per frame after the bootstrap).
function WUI_OwnersDone takes nothing returns boolean
    return WUI_ReadyDrainDone and WUI_ReadyCount == 0
endfunction

// Synced startup work counter: mode selection waits until it reaches zero.
function WUI_StartupBegin takes nothing returns nothing
    set WUI_ScanGeneration = WUI_ScanGeneration + 1
    set WUI_StartupPending = WUI_StartupPending + 1
endfunction

function WUI_StartupEnd takes nothing returns nothing
    set WUI_StartupPending = IMaxBJ(0, WUI_StartupPending - 1)
endfunction

function WUI_StartupComplete takes nothing returns boolean
    return WUI_OwnersDone() and WUI_StartupPending == 0
endfunction

function WUI_GetRoot takes nothing returns framehandle
    return WUI_Root
endfunction

function WUI_GetSimpleRoot takes nothing returns framehandle
    return WUI_SimpleRoot
endfunction

function WUI_HasMusicDefinitions takes nothing returns boolean
    return WUI_MusicDefinitionsReady
endfunction

function WUI_HasChargeDefinitions takes nothing returns boolean
    return WUI_ChargeDefinitionsReady
endfunction

function WUI_HasFrameDefinitions takes nothing returns boolean
    return WUI_FrameDefinitionsReady
endfunction

// Only decorative/background children are registered, never the round-clock root.
function WUI_RegisterTopControl takes framehandle control returns nothing
    set WUI_TopControlCount = WUI_TopControlCount + 1
    set WUI_TopControl[WUI_TopControlCount] = control
endfunction

// Cache agreed frame handles; runtime transitions only paint these surfaces.
// Shared shop transitions own activation; these triggers only sample local UI.
function WUI_SetShopRmb takes integer pid, boolean active returns nothing
    if pid >= 0 and pid < 10 and WUI_ShopRmbTrigger[pid] != null then
        if active then
            call EnableTrigger(WUI_ShopRmbTrigger[pid])
        else
            call DisableTrigger(WUI_ShopRmbTrigger[pid])
        endif
    endif
endfunction

function WUI_RegisterWindowPart takes integer index, framehandle frame returns nothing
    set WUI_WindowPart[index] = frame
    // Open/close fade; the value is the descendant budget. 8 (music open button)
    // and 14 (damage tooltip) stay instant.
    // 09.12f (FPS): shop (0), F2 (1) and career (10) use the shell motion.
    if index == 0 then
        call WUI_AnimRegister(frame, 6000)
        call WUI_AnimSetShell(frame)
    elseif index == 1 then
        call WUI_AnimRegister(frame, 5000)
        call WUI_AnimSetShell(frame)
    elseif index == 4 then
        call WUI_AnimRegister(frame, 1500)
    elseif index == 5 or index == 6 or index == 7 then
        call WUI_AnimRegister(frame, 60)
    elseif index == 9 then
        call WUI_AnimRegister(frame, 800)
    elseif index == 10 then
        call WUI_AnimRegister(frame, 4000)
        call WUI_AnimSetShell(frame)
    elseif index == 11 or index == 13 then
        call WUI_AnimRegister(frame, 400)
    elseif index == 12 or index == 15 then
        call WUI_AnimRegister(frame, 1500)
    endif
endfunction

function WUI_RegisterLinkPopup takes integer link, framehandle openButton, framehandle closeButton, framehandle field, framehandle popup returns nothing
    set WUI_LinkButton[link] = openButton
    set WUI_LinkCloseButton[link] = closeButton
    set WUI_LinkField[link] = field
    set WUI_LinkPopup[link] = popup
endfunction

// Only the viewer's cached frames and local presentation state change.
function WUI_SetLinkPopupOpen takes integer link, boolean opened returns nothing
    if WUI_LinkPopup[link] == null or WUI_LinkOpen[link] == opened then
        return
    endif
    set WUI_LinkOpen[link] = opened
    if not opened then
        call BlzFrameSetFocus(WUI_LinkField[link], false)
    endif
    // 09.12d: the Discord popup is an animated window (rises from below);
    // unregistered popups fall back to plain visibility.
    call WUI_AnimSetVisible(WUI_LinkPopup[link], opened)
    call BlzFrameSetVisible(WUI_LinkCloseButton[link], opened)
    call BlzFrameSetVisible(WUI_LinkButton[link], not opened)
endfunction

function WUI_RegisterCareerTip takes framehandle frame returns nothing
    set WUI_CareerTip[WUI_CareerTipCount] = frame
    set WUI_CareerTipCount = WUI_CareerTipCount + 1
endfunction

function WUI_CloseTopFor takes player viewer returns nothing
    local integer i = 0
    if GetLocalPlayer() == viewer then
        set WCS_IsOpen[GetPlayerId(viewer)] = false
        set WUI_ShopCloseSerial = WUI_ShopCloseSerial + 1
        if WUI_WindowPart[10] != null then
            call WUI_AnimSetVisible(WUI_WindowPart[10], false)
        endif
        loop
            exitwhen i >= WUI_CareerTipCount
            call BlzFrameSetVisible(WUI_CareerTip[i], false)
            set i = i + 1
        endloop
    endif
endfunction

// Cached frames only; called by the local presentation path.
// Cached native paint only. Pressed lasts for the press, Selected for the drawer.
private function WUI_RefreshMenuState takes nothing returns nothing
    if WUI_MenuActive != null then
        call BlzFrameSetVisible(WUI_MenuActive, WUI_MenuOpen and WUI_TopVisible)
    endif
    if WUI_MenuPushed != null then
        call BlzFrameSetVisible(WUI_MenuPushed, false)
    endif
    if WUI_MenuHoverArt != null then
        call BlzFrameSetVisible(WUI_MenuHoverArt, WUI_MenuHovered)
    endif
endfunction

private function WUI_LayoutPersistentMenu takes boolean expanded returns nothing
    if WUI_Menu == null then
        return
    endif
    // 03.12: the top-right Menu button is hidden; Menu / Allies / Log live in
    // the top-left row (WUI_LayoutMenuRow). Old layout below for WUI_MENU_ROW = false.
    if WUI_MENU_ROW then
        call BlzFrameSetVisible(WUI_Menu, false)
        return
    endif
    set WUI_MenuHovered = false
    call BlzFrameSetVisible(WUI_Menu, true)
    call BlzFrameClearAllPoints(WUI_MenuLabel)
    call BlzFrameSetPoint(WUI_MenuLabel, FRAMEPOINT_CENTER, WUI_Menu, FRAMEPOINT_CENTER, 0.00, 0.00)
    call BlzFrameSetSize(WUI_MenuLabel, 0.035 / 0.62, 0.010 / 0.62)
    call BlzFrameSetVisible(WUI_MenuIcon, expanded)
    call BlzFrameSetVisible(WUI_MenuBack, not expanded)
    call BlzFrameSetVisible(WUI_MenuCompactStyle, not expanded)
    call BlzFrameSetVisible(WUI_MenuActive, expanded and WUI_MenuOpen)
    call SaveBoolean(WUI_ButtonStyle, GetHandleId(WUI_Menu), 2, not expanded)
    if expanded then
        call WUI_ThemeText(WUI_MenuLabel, WUI_GOLD + "Menu|r")
        call BlzFrameSetScale(WUI_MenuLabel, 0.62)
        call WUI_PlaceRight(WUI_Menu, 0.162, 0.579, 0.035, 0.042)
        call BlzFrameSetPoint(WUI_MenuLabel, FRAMEPOINT_CENTER, WUI_Menu, FRAMEPOINT_CENTER, 0.00, -0.0135 / 0.62)
    else
        // Identical text-button style and selected fill to active Hide UI.
        call WUI_ThemeText(WUI_MenuLabel, WUI_TEXT + "Menu|r")
        call BlzFrameSetScale(WUI_MenuLabel, WUI_TOP_ROW_TEXT)
        call BlzFrameSetAllPoints(WUI_MenuLabel, WUI_Menu)
        call WUI_ThemeTexture(WUI_MenuBack, WUI_FILL_SELECTED, 0, true)
        // Menu, then Hide UI, in the folded top-right row.
        call WUI_PlaceRight(WUI_Menu, 0.094, 0.586, 0.056, 0.015)
    endif
    call WUI_RefreshMenuState()
endfunction

// Local cached presentation: folded dropdown shares BOTH button edges.
private function WUI_MenuDropTop takes nothing returns real
    if not WUI_TopVisible then
        return 0.586 - 0.015 * 0.5
    endif
    return WUI_MENU_DROP_TOP
endfunction

private function WUI_MenuDropLeft takes nothing returns real
    if not WUI_TopVisible then
        return WUI_ScreenRight() - 0.094 - 0.056 * 0.5
    endif
    return WUI_ScreenRight() - 0.180
endfunction

private function WUI_MenuDropRight takes nothing returns real
    if not WUI_TopVisible then
        return WUI_ScreenRight() - 0.034 + 0.056 * 0.5
    endif
    return WUI_ScreenRight()
endfunction

private function WUI_MenuDropX takes nothing returns real
    return (WUI_MenuDropLeft() + WUI_MenuDropRight()) * 0.5
endfunction

private function WUI_MenuButtonWidth takes nothing returns real
    return WUI_MenuDropRight() - WUI_MenuDropLeft() - 0.030
endfunction

function WUI_MenuRowY takes integer row returns real
    return WUI_MenuDropTop() - 0.0115 - I2R(row) * WUI_MENU_ROW_STEP
endfunction

// Existing native buttons and both skin families must move as one. No getters,
// new controls or event registrations in this runtime layout.
private function WUI_LayoutMenuDrop takes nothing returns nothing
    local integer i = 0
    local real left = WUI_MenuDropLeft()
    local real right = WUI_MenuDropRight()
    local real bottom = WUI_MenuRowY(2) - 0.0145
    loop
        exitwhen i >= 3
        if WUI_MenuOpen then
            call WUI_Place(WUI_System[i], WUI_MenuDropX(), WUI_MenuRowY(i), WUI_MenuButtonWidth(), 0.0185)
        endif
        call WUI_Place(WUI_MenuSkin[i], WUI_MenuDropX(), WUI_MenuRowY(i), right - left - 0.020, 0.0200)
        call WUI_Place(WUI_MenuSkinF[i], WUI_MenuDropX(), WUI_MenuRowY(i), right - left - 0.020, 0.0200)
        set i = i + 1
    endloop
    if WUI_MenuDrop != null then
        call BlzFrameClearAllPoints(WUI_MenuDrop)
        call BlzFrameSetAbsPoint(WUI_MenuDrop, FRAMEPOINT_BOTTOMLEFT, left, bottom)
        call BlzFrameSetAbsPoint(WUI_MenuDrop, FRAMEPOINT_TOPRIGHT, right, WUI_MenuDropTop())
    endif
    if WUI_MenuDropMetal != null then
        call BlzFrameClearAllPoints(WUI_MenuDropMetal)
        call BlzFrameSetAbsPoint(WUI_MenuDropMetal, FRAMEPOINT_BOTTOMLEFT, left, bottom)
        call BlzFrameSetAbsPoint(WUI_MenuDropMetal, FRAMEPOINT_TOPRIGHT, right, WUI_MenuDropTop())
    endif
endfunction

// One edge-anchored strip. Its children follow width changes without
// moving parked F2 controls back onto the screen.
private function WUI_LeftMenuWidth takes nothing returns real
    return RMinBJ(0.132, 0.090 + WUI_ScreenRight() - 0.800)
endfunction

function WUI_LeftActionX takes integer slot returns real
    return 0.800 - WUI_ScreenRight() + WUI_LeftMenuWidth() + 0.017 + I2R(slot) * WUI_TOP_ICON_STEP
endfunction

function WUI_DockLeftAction takes framehandle control, integer slot returns nothing
    call BlzFrameClearAllPoints(control)
    if slot < 5 then
        call BlzFrameSetPoint(control, FRAMEPOINT_CENTER, WUI_MenuRowButton[2], FRAMEPOINT_RIGHT, 0.014 + I2R(slot) * WUI_TOP_ICON_STEP, 0.0)
        call BlzFrameSetSize(control, WUI_TOP_ICON_SIZE, WUI_TOP_ICON_SIZE)
    elseif slot == 5 then
        call BlzFrameSetPoint(control, FRAMEPOINT_CENTER, WUI_MenuRowButton[2], FRAMEPOINT_RIGHT, 0.019, -0.0195)
        call BlzFrameSetSize(control, 0.030, 0.011)
    else
        call BlzFrameSetPoint(control, FRAMEPOINT_CENTER, WUI_MenuRowButton[2], FRAMEPOINT_RIGHT, 0.056, -0.0195)
        call BlzFrameSetSize(control, 0.040, 0.011)
    endif
endfunction

private function WUI_MenuRowGeometry takes nothing returns nothing
    set WUI_MenuRowLeft = 0.803 - WUI_ScreenRight()
    set WUI_MenuRowCenterY = WUI_TOP_ICON_Y
    set WUI_MenuRowBottomY = WUI_TOP_ICON_Y - 0.013
    set WUI_MenuRowItemW = (WUI_LeftMenuWidth() - 0.004) / 3.0
endfunction

private function WUI_MenuRowX takes integer i returns real
    return WUI_MenuRowLeft + WUI_MenuRowItemW * (0.5 + I2R(i)) + 0.002 * I2R(i)
endfunction

// Top of the free area under the Menu row: the DAMAGE STATS toggle starts there.
function WUI_MenuRowBottom takes nothing returns real
    if not WUI_MENU_ROW then
        return 0.598
    endif
    call WUI_MenuRowGeometry()
    return WUI_MenuRowBottomY
endfunction

// Width the DAMAGE STATS toggle may use under the row (no wider than the row
// on wide screens, so it stays clear of the Share / Kick / FF captions).
function WUI_MenuRowWidth takes nothing returns real
    if not WUI_MENU_ROW then
        return 0.190
    endif
    call WUI_MenuRowGeometry()
    return WUI_MenuRowItemW * 3.0 + 0.004
endfunction

private function WUI_MenuRowCaption takes integer i, boolean enabled returns string
    local string name = "Menu"
    local string key = "F10"
    local string color = "|cfff2f5fa"
    local string keyColor = "|cffe8bd71"
    if i == 1 then
        set name = "Allies"
        set key = "F11"
    elseif i == 2 then
        set name = "Log"
        set key = "F12"
    endif
    if not enabled then
        set color = "|cff6a6e76"
        set keyColor = "|cffa1947d"
    endif
    return color + name + "|r " + keyColor + key + "|r"
endfunction

// 09.12b: the stock Menu / Allies / Log buttons themselves take the click (they sit
// under the skins, which are passive). A trigger-forwarded click died while the
// game was paused (no trigger runs), so the pausing player could not reach Menu.
// This only repaints the themed Esc menu afterwards.
// 10.12: the passive skin did NOT let the click through (user could not press
// Menu / Allies / Log at all). The skin is a BUTTON again and forwards the click
// to the stock control locally; F10/F11/F12 keep working natively (also paused).
private function WUI_MenuRowClick takes nothing returns nothing
    local integer i = 0
    local framehandle clicked = BlzGetTriggerFrame()
    if GetLocalPlayer() == GetTriggerPlayer() then
        loop
            exitwhen i >= 3
            if clicked == WUI_MenuRowButton[i] and WUI_System[i] != null and BlzFrameGetEnable(WUI_System[i]) then
                call BlzFrameClick(WUI_System[i])
                exitwhen true
            endif
            set i = i + 1
        endloop
    endif
    call WUI_ThemeEscKey()
    call WUI_ReleaseClickFocus()
    set clicked = null
endfunction

// Keep the buttons anchored to Log. Only the background grows for Repick.
private function WUI_LayoutLeftStrip takes nothing returns nothing
    local real width = WUI_LeftMenuWidth() + 0.108
    if WUI_RepickSpace then
        set width = width + WUI_TOP_ICON_STEP
    endif
    call WUI_Place(WUI_LeftStrip, WUI_MenuRowLeft - 0.003 + width * 0.50, WUI_TOP_ICON_Y, width, WUI_TOP_ICON_SIZE + 0.006)
endfunction

function WUI_SetRepickSpace takes boolean shown returns nothing
    if shown != WUI_RepickSpace then
        set WUI_RepickSpace = shown
        call WUI_LayoutLeftStrip()
    endif
endfunction

// The stock buttons sit exactly under the passive skins (native clicks).
private function WUI_LayoutMenuRow takes nothing returns nothing
    local integer i = 0
    if not WUI_MENU_ROW then
        return
    endif
    call WUI_MenuRowGeometry()
    call WUI_LayoutLeftStrip()
    loop
        exitwhen i >= 3
        call WUI_Place(WUI_MenuRowButton[i], WUI_MenuRowX(i), WUI_MenuRowCenterY, WUI_MenuRowItemW, WUI_MenuRowHeight)
        if WUI_System[i] != null then
            call WUI_Place(WUI_System[i], WUI_MenuRowX(i), WUI_MenuRowCenterY, WUI_MenuRowItemW, WUI_MenuRowHeight)
        endif
        if WUI_MenuRowItemW >= 0.048 then
            call BlzFrameSetScale(WUI_MenuRowText[i], 0.88)
        else
            call BlzFrameSetScale(WUI_MenuRowText[i], RMinBJ(0.78, 16.5 * WUI_MenuRowItemW))
        endif
        // Captions depend on the slot width: repaint on the next refresh.
        set WUI_MenuRowState[i] = -1
        set i = i + 1
    endloop
endfunction

// Local (0.10 s dock tick): keep the stock buttons shown (pick hides origin
// frames) and mirror their enabled state + a local mouse hover on the skins.
private function WUI_RefreshMenuRow takes nothing returns nothing
    local integer i = 0
    local integer state
    local real mx
    local real my
    if not WUI_MENU_ROW or WUI_MenuRowSkin[0] == null then
        return
    endif
    if WUI_SystemBar != null and not BlzFrameIsVisible(WUI_SystemBar) then
        call BlzFrameSetVisible(WUI_SystemBar, true)
    endif
    set mx = BlzPixelToFrameX(BlzGetMouseScreenPosX())
    set my = BlzPixelToFrameY(BlzGetMouseScreenPosY())
    loop
        exitwhen i >= 3
        if WUI_System[i] != null then
            if not BlzFrameIsVisible(WUI_System[i]) then
                call BlzFrameSetVisible(WUI_System[i], true)
            endif
            // Stock caption ("Log (F12)") is wider than the slot and showed
            // around the skin: the skin draws its own caption.
            if BlzFrameGetText(WUI_System[i]) != "" then
                call WUI_ThemeText(WUI_System[i], "")
            endif
            if not BlzFrameGetEnable(WUI_System[i]) then
                set state = 2
            elseif RAbsBJ(mx - WUI_MenuRowX(i)) <= WUI_MenuRowItemW * 0.5 and RAbsBJ(my - WUI_MenuRowCenterY) <= WUI_MenuRowHeight * 0.5 then
                set state = 1
            else
                set state = 0
            endif
            if state != WUI_MenuRowState[i] then
                set WUI_MenuRowState[i] = state
                call BlzFrameSetEnable(WUI_MenuRowButton[i], state != 2)
                if state == 2 then
                    // 14.12 feedback 5: opaque fill (fill-disabled let the stock button show).
                    call WUI_ThemeTexture(WUI_MenuRowSkin[i], WUI_FILL_NORMAL, 0, true)
                elseif state == 1 then
                    call WUI_ThemeTexture(WUI_MenuRowSkin[i], "UI\\WOS\\fill-hover-blue.blp", 0, true)
                else
                    call WUI_ThemeTexture(WUI_MenuRowSkin[i], WUI_FILL_NORMAL, 0, true)
                endif
                call WUI_ThemeText(WUI_MenuRowText[i], WUI_MenuRowCaption(i, state != 2))
            endif
        endif
        set i = i + 1
    endloop
endfunction

// Startup only: the 0.10 dock tick begins after every OnReady owner ran
// (seconds). Until then the game could re-show the stock captions around the
// skins; this one-off timer keeps the row clean and removes itself.
private function WUI_MenuRowStartupTick takes nothing returns nothing
    call WUI_RefreshMenuRow()
    if WUI_ReadyDrainDone then
        call PauseTimer(GetExpiredTimer())
        call DestroyTimer(GetExpiredTimer())
    endif
endfunction

function WUI_MenuDropBottom takes nothing returns real
    if WUI_MenuOpen then
        return WUI_MenuRowY(2) - 0.0145
    endif
    return WUI_MenuDropTop()
endfunction

function WUI_LayoutRightColumn takes nothing returns nothing
    local real top = WUI_MenuDropBottom()
    // 14.12 feedback 5: as wide as the toolbar strip above it (.185).
    local real x = WUI_ScreenRight() - 0.0925
    local real leftX = WUI_ScreenRight() - 0.274
    local real y = top
    local real leftY = top
    local real need
    local real infoHeight = WUI_INFO_PAGE_HEIGHT
    local real px
    local real py
    local integer i = 1
    local boolean testShown = WUI_TestToggle != null and BlzFrameIsVisible(WUI_TestToggle)
    local boolean testOpen = testShown and WUI_TestOpen
    local real ph = WUI_TEST_HEIGHT - 0.018
    // The TEST COMMANDS panel keeps its own fixed geometry; 09.12b: its content is
    // pinned to the panel, which slides in from the right edge.
    if WUI_TestToggle != null then
        call WUI_Place(WUI_TestToggle, x, y - 0.009, 0.185, 0.018)
        call WUI_Place(WUI_TestPanel, x, y - 0.018 - ph * 0.5, 0.185, ph)
        call WUI_Pin(WUI_TestText, WUI_TestPanel, -0.005, 0.009, 0.156, WUI_TEST_HEIGHT - 0.055)
        if WUI_TestSlider != null then
            call WUI_Pin(WUI_TestSlider, WUI_TestPanel, 0.081, 0.009, 0.008, WUI_TEST_HEIGHT - 0.065)
        endif
        call WUI_Pin(WUI_TestPrevious, WUI_TestPanel, -0.080, 0.0115 - ph * 0.5, 0.014, 0.014)
        call WUI_Pin(WUI_TestNext, WUI_TestPanel, 0.080, 0.0115 - ph * 0.5, 0.014, 0.014)
        // Scaled (0.64) label: zero offsets between < and >, so scale cannot shift it.
        call BlzFrameClearAllPoints(WUI_TestPageLabel)
        call BlzFrameSetPoint(WUI_TestPageLabel, FRAMEPOINT_LEFT, WUI_TestPrevious, FRAMEPOINT_RIGHT, 0.0, 0.0)
        call BlzFrameSetPoint(WUI_TestPageLabel, FRAMEPOINT_RIGHT, WUI_TestNext, FRAMEPOINT_LEFT, 0.0, 0.0)
        call BlzFrameSetSize(WUI_TestPageLabel, 0.0, 0.012 / 0.64)
        if testShown then
            set y = y - 0.018
            if testOpen then
                set y = y - (WUI_TEST_HEIGHT - 0.018)
            endif
        endif
    endif
    if WUI_InfoPanel != null then
        // The larger help text sits beside open test commands to stay above the HUD.
        // 09.12b: beside them it comes out of / goes back into the TEST COMMANDS
        // column; alone it drops from under the top strip and rises back.
        if testOpen then
            call WUI_AnimSetAway(WUI_InfoPanel, x - leftX, 0.0)
        else
            call WUI_AnimSetAway(WUI_InfoPanel, 0.0, 0.30)
        endif
        if testOpen then
            call WUI_Place(WUI_InfoPanel, leftX - (WUI_INFO_WIDTH - 0.185) * 0.5, leftY - infoHeight * 0.5, WUI_INFO_WIDTH, infoHeight)
            if WUI_InfoOpen then
                set leftY = leftY - infoHeight
            endif
        else
            call WUI_Place(WUI_InfoPanel, x - (WUI_INFO_WIDTH - 0.185) * 0.5, y - infoHeight * 0.5, WUI_INFO_WIDTH, infoHeight)
            if WUI_InfoOpen then
                set y = y - infoHeight
            endif
        endif
        call WUI_AnimSetVisible(WUI_InfoPanel, WUI_InfoOpen and WUI_TopVisible)
    endif
    loop
        exitwhen i > WUI_ColCount
        if WUI_ColActive[i] then
            set need = 0.018
            if WUI_ColOpen[i] then
                set need = need + WUI_ColHeight[i]
            endif
            if y - need >= 0.165 then
                set px = x
                set py = y
                set y = y - need
            else
                set px = leftX
                set py = leftY
                set leftY = leftY - need
            endif
            call WUI_Place(WUI_ColToggle[i], px, py - 0.009, 0.185, 0.018)
            call WUI_Place(WUI_ColPanel[i], px, py - 0.018 - WUI_ColHeight[i] * 0.5, 0.185, WUI_ColHeight[i])
        endif
        set i = i + 1
    endloop
endfunction

function WUI_DamageDetailsShown takes nothing returns boolean
    return WUI_WindowPart[12] != null and WUI_AnimShown(WUI_WindowPart[12])
endfunction

function WUI_ShowTopControls takes boolean visible returns nothing
    local integer i = 1
    set WUI_TopVisible = visible
    loop
        exitwhen i > WUI_TopControlCount
        call BlzFrameSetVisible(WUI_TopControl[i], visible)
        set i = i + 1
    endloop
    if not visible then
        set WUI_MenuOpen = false
        set i = 0
        loop
            exitwhen i >= 4
            if WUI_MenuSkin[i] != null then
                call BlzFrameSetVisible(WUI_MenuSkin[i], false)
            endif
            // The permanent Menu row stays usable with the top UI folded.
            if not WUI_MENU_ROW then
                call BlzFrameSetVisible(WUI_System[i], false)
            endif
            set i = i + 1
        endloop
        if WUI_MenuDrop != null then
            call BlzFrameSetVisible(WUI_MenuDrop, false)
            call BlzFrameSetVisible(WUI_MenuDropMetal, false)
            call BlzFrameSetVisible(WUI_MenuActive, false)
        endif
        call WUI_AnimSetVisible(WUI_TestPanel, false)
        call BlzFrameSetVisible(WUI_TestToggle, false)
        if WUI_InfoPanel != null then
            call WUI_AnimSetVisible(WUI_InfoPanel, false)
        endif
    else
        if WUI_InfoPanel != null then
            call WUI_AnimSetVisible(WUI_InfoPanel, WUI_InfoOpen)
        endif
        call BlzFrameSetVisible(WUI_TestToggle, WUI_TestEnabled)
        call WUI_AnimSetVisible(WUI_TestPanel, WUI_TestEnabled and WUI_TestOpen)
    endif
    // Right-column hero panels follow Hide UI too.
    set i = 1
    loop
        exitwhen i > WUI_ColCount
        call BlzFrameSetVisible(WUI_ColToggle[i], WUI_ColActive[i] and visible)
        call WUI_AnimSetVisible(WUI_ColPanel[i], WUI_ColActive[i] and WUI_ColOpen[i] and visible)
        set i = i + 1
    endloop
    call WUI_ApplyPanelPreferences()
    call WUI_LayoutPersistentMenu(visible)
    call WUI_LayoutMenuDrop()
    call WUI_LayoutRightColumn()
endfunction

// Normal FRAME coordinates extend beyond the 4:3 safe area on wide displays.
// These are presentation-only values; frame allocation stays identical on clients.

// Checkpoint 23: five slots - Menu, Stats (F2), History, Link, Music.

function WUI_GetHideButton takes nothing returns framehandle
    return WUI_HideButton
endfunction

function WUI_GetStatsButton takes nothing returns framehandle
    return WUI_StatsButton
endfunction

// BACKDROP containers never track mouse input. This remains true even if custom
// FDF loading fails. Real pixel alpha hides only their image, never their children.
// Vertex alpha on a BACKDROP is ignored by some Warcraft builds.
function WUI_Passive takes string name, framehandle parent returns framehandle
    local framehandle container = BlzCreateFrameByType("BACKDROP", name, parent, "", 0)
    call WUI_ThemeTexture(container, WUI_EMPTY_TEXTURE, 0, true)
    return container
endfunction

// Keep the stock skill-point glow attached to the replacement portrait. The
// engine re-shows these indicators after level-ups even with HeroBar hidden.
function WUI_BindHeroIndicator takes framehandle owner returns nothing
    local integer i = 0
    set WUI_HeroIndicatorOwner = owner
    loop
        exitwhen i >= 7
        set WUI_HeroIndicator[i] = BlzGetOriginFrame(ORIGIN_FRAME_HERO_BUTTON_INDICATOR, i)
        if WUI_HeroIndicator[i] != null then
            call BlzFrameSetVisible(WUI_HeroIndicator[i], false)
            call BlzFrameClearAllPoints(WUI_HeroIndicator[i])
            if i == 0 and owner != null then
                call BlzFrameSetParent(WUI_HeroIndicator[i], owner)
                call BlzFrameSetPoint(WUI_HeroIndicator[i], FRAMEPOINT_BOTTOMLEFT, owner, FRAMEPOINT_BOTTOMLEFT, 0.00, 0.00)
                call BlzFrameSetSize(WUI_HeroIndicator[i], 0.039, 0.039)
                // Checkpoint 20 HUD portrait is .050 square.
                call BlzFrameSetScale(WUI_HeroIndicator[i], 0.050 / 0.039)
            else
                call BlzFrameSetAbsPoint(WUI_HeroIndicator[i], FRAMEPOINT_CENTER, -0.20, -0.20)
            endif
        endif
        set i = i + 1
    endloop
endfunction

// Checkpoint 27d: set visibility only when it changes (periodic owners call
// these every tick; redundant BlzFrameSetVisible calls are not free).
// NOTE: BlzFrameIsVisible is false while ANY parent is hidden, so a hide of a child
// under an already hidden parent is skipped. Hide children before their parent.
function WUI_Show takes framehandle frame, boolean visible returns nothing
    if frame != null and BlzFrameIsVisible(frame) != visible then
        call BlzFrameSetVisible(frame, visible)
    endif
endfunction

function WUI_ShowHeroIndicator takes boolean visible returns nothing
    local integer i = 0
    loop
        exitwhen i >= 7
        if WUI_HeroIndicator[i] != null then
            call WUI_Show(WUI_HeroIndicator[i], visible and i == 0 and WUI_HeroIndicatorOwner != null)
        endif
        set i = i + 1
    endloop
endfunction


// Cooldown children are created lazily for the local selection. Do not enumerate
// them here: the first getter would reserve a handle on only that client.
// The cached native button wrapper supplies the item/command scale below.

// Six existing toolbar actions share one grid and one mouse-target size.
// Right HUD block: gold row on top, then a 3x2 grid of equal square targets.
// A frame right of the stats block (group 0) or in the left block (group 1):
// remembered with its unshifted centre and re-placed by WUI_SetHud.
// 13.12 UI Modern: HUD layout y (old .094 chassis) -> drawn y. The chassis band is
// squashed to WUI_CHASSIS_TOP; frames docked above it drop by the difference.
// Sizes are not squashed (icons stay square).
function WUI_HudY takes real y returns real
    if y <= WUI_HUD_LAYOUT_TOP then
        return y * WUI_CHASSIS_TOP / WUI_HUD_LAYOUT_TOP
    elseif y < 0.200 then
        return y - (WUI_HUD_LAYOUT_TOP - WUI_CHASSIS_TOP)
    endif
    return y
endfunction

// Pass x without WUI_HudShift / WUI_HudLeft, y in the HUD layout space (WUI_HudY).
// Group 2 (13.12): absolute, neither shifted nor squashed (minimap corner buttons).
function WUI_PlaceShiftGroup takes framehandle frame, real x, real y, real width, real height, integer shiftGroup returns nothing
    local integer i
    if frame == null then
        return
    endif
    // O(1) lookup (a linear search made big owners hit the op limit).
    set i = LoadInteger(WUI_ShiftTable, GetHandleId(frame), 0) - 1
    if i < 0 then
        set i = WUI_ShiftCount
        set WUI_ShiftCount = WUI_ShiftCount + 1
        call SaveInteger(WUI_ShiftTable, GetHandleId(frame), 0, i + 1)
    endif
    set WUI_ShiftFrame[i] = frame
    set WUI_ShiftBaseX[i] = x
    set WUI_ShiftBaseY[i] = y
    set WUI_ShiftBaseW[i] = width
    set WUI_ShiftBaseH[i] = height
    set WUI_ShiftGroup[i] = shiftGroup
    if shiftGroup == 2 then
        call WUI_Place(frame, x + WUI_HudCenterDX, y, width, height)
    elseif shiftGroup == 1 then
        call WUI_Place(frame, x + WUI_HudLeft, WUI_HudY(y), width, height)
    else
        call WUI_Place(frame, x + WUI_HudShift, WUI_HudY(y), width, height)
    endif
endfunction

function WUI_PlaceShift takes framehandle frame, real x, real y, real width, real height returns nothing
    call WUI_PlaceShiftGroup(frame, x, y, width, height, 0)
endfunction

function WUI_PlaceShiftLeft takes framehandle frame, real x, real y, real width, real height returns nothing
    call WUI_PlaceShiftGroup(frame, x, y, width, height, 1)
endfunction

// Minimap-block frame given by two absolute corners. 13.12 UI Modern: the minimap
// stays at the screen's HUD edge; WUI_HudLeft only moves the portrait/stats block.
function WUI_RectShiftLeft takes framehandle frame, real left, real bottom, real right, real top returns nothing
    if frame == null then
        return
    endif
    set WUI_RectFrame[WUI_RectCount] = frame
    set WUI_RectL[WUI_RectCount] = left
    set WUI_RectB[WUI_RectCount] = bottom
    set WUI_RectR[WUI_RectCount] = right
    set WUI_RectT[WUI_RectCount] = top
    set WUI_RectCount = WUI_RectCount + 1
    call BlzFrameClearAllPoints(frame)
    call BlzFrameSetAbsPoint(frame, FRAMEPOINT_BOTTOMLEFT, left + WUI_HudCenterDX, bottom)
    call BlzFrameSetAbsPoint(frame, FRAMEPOINT_TOPRIGHT, right + WUI_HudCenterDX, top)
endfunction

// Stock buff bar (SIMPLEFRAME): its scale also multiplies the absolute point
// and the size, so both are given divided by the scale.
function WUI_PlaceBuffBar takes nothing returns nothing
    if WUI_Buffs != null then
        call WUI_Place(WUI_Buffs, (0.671 + WUI_HudShift) / WUI_BUFF_SCALE, WUI_HudY(0.164) / WUI_BUFF_SCALE, 0.255 / WUI_BUFF_SCALE, 0.024 / WUI_BUFF_SCALE)
    endif
endfunction

// Once, synchronously: pull the stock buff icons closer (half the stock gap).
// Only touches children that look like icons; otherwise the stock layout stays.
function WUI_TightenBuffBar takes nothing returns nothing
    local integer count
    local integer i = 0
    local framehandle child
    local real width
    if WUI_Buffs == null then
        return
    endif
    set count = BlzFrameGetChildrenCount(WUI_Buffs)
    if count < 2 or count > 16 then
        return
    endif
    set child = BlzFrameGetChild(WUI_Buffs, 0)
    set width = BlzFrameGetWidth(child)
    if width < 0.005 or width > 0.05 then
        set child = null
        return
    endif
    loop
        exitwhen i >= count
        set child = BlzFrameGetChild(WUI_Buffs, i)
        call BlzFrameClearAllPoints(child)
        call BlzFrameSetPoint(child, FRAMEPOINT_TOPLEFT, WUI_Buffs, FRAMEPOINT_TOPLEFT, I2R(i) * width * 1.18, 0.00)
        set i = i + 1
    endloop
    set child = null
endfunction

function WUI_PlaceToolbar takes framehandle control, integer column, integer row returns nothing
    // 13.12 UI Modern: .023 cells, rows spread a little so the squashed rows keep a gap.
    call WUI_PlaceShift(control, 0.750 + I2R(column) * 0.030, 0.0505 - I2R(row) * 0.031, 0.023, 0.023)
endfunction

function WUI_ItemX takes integer index returns real
    return WUI_ITEM_X + WUI_HudShift + I2R(ModuloInteger(index, 3) - 1) * WUI_ITEM_STEP_X
endfunction

function WUI_ItemY takes integer index returns real
    return WUI_ITEM_Y - I2R(index / 3) * WUI_ITEM_STEP_Y
endfunction

// Native wrappers contain fixed-size art, cooldowns, hotkeys and mouse buttons.
// Resize the entire wrapper subtree; changing just its width leaves stock art.
function WUI_PlaceNativeButton takes framehandle control, real x, real y, real size returns nothing
    if control != null then
        // 0.34g way (back 2026-11-03): SetSize only shrank the button frame,
        // the icon art stayed stock 0.039. The scale shrinks art and cooldown.
        call BlzFrameSetScale(control, size / 0.039)
        // y in the HUD layout space (13.12 UI Modern, WUI_HudY).
        call WUI_Place(control, x, WUI_HudY(y), 0.039, 0.039)
    endif
endfunction

// The item art sits in the top-left of its button. SetSize does not resize the
// art (stock ~0.0307 at scale 1, screenshots 2026-11-03/04), only the scale does.
// The wrapper keeps the same on-screen box as the unscaled layout (its size is
// divided by the scale; 0.34g shows absolute points are not scaled).
function WUI_PlaceNativeItem takes framehandle control, real x, real y, real size returns nothing
    local real scale = size / WUI_NATIVE_ITEM_ART
    local real box = size + 2.00 * WUI_NATIVE_ITEM_SHIFT
    if control != null then
        call BlzFrameSetScale(control, scale)
        call BlzFrameClearAllPoints(control)
        // y in the HUD layout space (13.12 UI Modern, WUI_HudY).
        call BlzFrameSetAbsPoint(control, FRAMEPOINT_CENTER, x + WUI_NATIVE_ITEM_SHIFT, WUI_HudY(y) - WUI_NATIVE_ITEM_SHIFT)
        call BlzFrameSetSize(control, box / scale, box / scale)
    endif
endfunction

function WUI_Panel takes string name, framehandle parent, real width, real height returns framehandle
    local framehandle panel = BlzCreateFrameByType("BACKDROP", name, parent, "", 0)
    call BlzFrameSetSize(panel, width, height)
    call WUI_ThemeTexture(panel, WUI_PANEL_TEXTURE, 0, true)
    return panel
endfunction

// Textured bars belong to the normal FRAME family with their HUD/text parent.
// STATUSBAR is an animated model; it cannot display a fill texture this way.
function WUI_CreateFill takes string name, framehandle parent, real width, real height, real maximum, string texture returns framehandle
    local framehandle fill = BlzCreateFrameByType("BACKDROP", name, parent, "", 0)
    local integer key = GetHandleId(fill)
    call WUI_ThemeTexture(fill, texture, 0, true)
    call BlzFrameSetSize(fill, width, height)
    call BlzFrameSetEnable(fill, false)
    call SaveReal(WUI_Fills, key, 0, maximum)
    call SaveReal(WUI_Fills, key, 1, width)
    call SaveReal(WUI_Fills, key, 2, height)
    call SaveReal(WUI_Fills, key, 3, maximum)
    return fill
endfunction

function WUI_Border takes string name, framehandle owner returns framehandle
    local framehandle edge = BlzCreateFrameByType("BACKDROP", name, owner, "", 0)
    call BlzFrameSetAllPoints(edge, owner)
    // Checkpoint 25: the 1px border texture stretched over big windows became
    // a blurry yellow band; windows keep only their fill + ornate rails.
    call WUI_ThemeTexture(edge, WUI_EMPTY_TEXTURE, 0, true)
    call BlzFrameSetEnable(edge, false)
    return edge
endfunction

private function WUI_Piece takes string name, framehandle parent, string texture returns framehandle
    local framehandle piece = BlzCreateFrameByType("BACKDROP", name, parent, "", 0)
    call WUI_ThemeTexture(piece, texture, 0, true)
    call BlzFrameSetEnable(piece, false)
    return piece
endfunction

// Checkpoint 20 ornament contract: the rail CENTRE lies exactly on the owner's
// edge, so the fill behind it always reaches the metal (no transparent gap and
// no frame that looks smaller than the real control). Rails are created first;
// the ornate corners draw over their joints. Fractions come from the corner art:
// horizontal rail centre .293c (top) / .307c (bottom), vertical .207c (sides),
// rail texture thickness .125c. Corners overhang outward, never the hit area.
// mask bits: 1 top-left, 2 top-right, 4 bottom-left, 8 bottom-right corner.
function WUI_OrnateBorderPathEx takes string name, framehandle owner, real corner, integer mask, string prefix returns framehandle
    local framehandle edge = WUI_Passive(name, owner)
    local framehandle piece
    local real c = corner * WUI_ORNAMENT_SCALE
    local real rail = c * 0.125
    call BlzFrameSetAllPoints(edge, owner)
    call BlzFrameSetEnable(edge, false)
    set piece = WUI_Piece(name + "Top", edge, prefix + "top.blp")
    call BlzFrameSetPoint(piece, FRAMEPOINT_LEFT, owner, FRAMEPOINT_TOPLEFT, c * 0.70, 0.00)
    call BlzFrameSetPoint(piece, FRAMEPOINT_RIGHT, owner, FRAMEPOINT_TOPRIGHT, -c * 0.70, 0.00)
    call BlzFrameSetSize(piece, 0.00, rail)
    set piece = WUI_Piece(name + "Bottom", edge, prefix + "bottom.blp")
    call BlzFrameSetPoint(piece, FRAMEPOINT_LEFT, owner, FRAMEPOINT_BOTTOMLEFT, c * 0.70, 0.00)
    call BlzFrameSetPoint(piece, FRAMEPOINT_RIGHT, owner, FRAMEPOINT_BOTTOMRIGHT, -c * 0.70, 0.00)
    call BlzFrameSetSize(piece, 0.00, rail)
    // Mask bits 16/32 omit internal left/right rails of split HUD owners.
    if ModuloInteger(mask, 32) < 16 then
        set piece = WUI_Piece(name + "Left", edge, prefix + "left.blp")
        call BlzFrameSetPoint(piece, FRAMEPOINT_TOP, owner, FRAMEPOINT_TOPLEFT, 0.00, -c * 0.66)
        call BlzFrameSetPoint(piece, FRAMEPOINT_BOTTOM, owner, FRAMEPOINT_BOTTOMLEFT, 0.00, c * 0.66)
        call BlzFrameSetSize(piece, rail, 0.00)
    endif
    if ModuloInteger(mask, 64) < 32 then
        set piece = WUI_Piece(name + "Right", edge, prefix + "right.blp")
        call BlzFrameSetPoint(piece, FRAMEPOINT_TOP, owner, FRAMEPOINT_TOPRIGHT, 0.00, -c * 0.66)
        call BlzFrameSetPoint(piece, FRAMEPOINT_BOTTOM, owner, FRAMEPOINT_BOTTOMRIGHT, 0.00, c * 0.66)
        call BlzFrameSetSize(piece, rail, 0.00)
    endif
    if ModuloInteger(mask, 2) == 1 then
        set piece = WUI_Piece(name + "tl", edge, prefix + "tl.blp")
        call BlzFrameSetPoint(piece, FRAMEPOINT_TOPLEFT, owner, FRAMEPOINT_TOPLEFT, -c * 0.207, c * 0.293)
        call BlzFrameSetSize(piece, c, c)
    endif
    if ModuloInteger(mask, 4) >= 2 then
        set piece = WUI_Piece(name + "tr", edge, prefix + "tr.blp")
        call BlzFrameSetPoint(piece, FRAMEPOINT_TOPRIGHT, owner, FRAMEPOINT_TOPRIGHT, c * 0.207, c * 0.293)
        call BlzFrameSetSize(piece, c, c)
    endif
    if ModuloInteger(mask, 8) >= 4 then
        set piece = WUI_Piece(name + "bl", edge, prefix + "bl.blp")
        call BlzFrameSetPoint(piece, FRAMEPOINT_BOTTOMLEFT, owner, FRAMEPOINT_BOTTOMLEFT, -c * 0.207, -c * 0.307)
        call BlzFrameSetSize(piece, c, c)
    endif
    if mask >= 8 then
        set piece = WUI_Piece(name + "br", edge, prefix + "br.blp")
        call BlzFrameSetPoint(piece, FRAMEPOINT_BOTTOMRIGHT, owner, FRAMEPOINT_BOTTOMRIGHT, c * 0.207, -c * 0.307)
        call BlzFrameSetSize(piece, c, c)
    endif
    set piece = null
    return edge
endfunction

function WUI_OrnateBorderEx takes string name, framehandle owner, real corner, integer mask returns framehandle
    return WUI_OrnateBorderPathEx(name, owner, corner, mask, "UI\\WOS\\ornate-")
endfunction

function WUI_OrnateBorder takes string name, framehandle owner, real corner returns framehandle
    return WUI_OrnateBorderEx(name, owner, corner, 15)
endfunction

// Kept for existing callers: windows now use the same flush rails.
function WUI_OrnateWindow takes string name, framehandle owner, real corner returns framehandle
    return WUI_OrnateBorder(name, owner, corner)
endfunction

// Edge for buttons, slots and small boxes (see checkpoint 27 note inside).
function WUI_GoldFrame takes string name, framehandle owner, real thickness, real gem returns framehandle
    // Checkpoint 27: every former bevel + corner-gem frame is the quiet edge of
    // the top-right block: soft fading gold divider lines, no gems. The size
    // arguments are kept for the existing callers.
    local framehandle edge = WUI_Passive(name, owner)
    local framehandle piece
    call BlzFrameSetAllPoints(edge, owner)
    call BlzFrameSetEnable(edge, false)
    set piece = WUI_Piece(name + "T", edge, "UI\\WOS\\divider-h.blp")
    call BlzFrameSetPoint(piece, FRAMEPOINT_LEFT, owner, FRAMEPOINT_TOPLEFT, 0.00, 0.00)
    call BlzFrameSetPoint(piece, FRAMEPOINT_RIGHT, owner, FRAMEPOINT_TOPRIGHT, 0.00, 0.00)
    call BlzFrameSetSize(piece, 0.00, 0.003)
    call BlzFrameSetAlpha(piece, 170)
    set piece = WUI_Piece(name + "B", edge, "UI\\WOS\\divider-h.blp")
    call BlzFrameSetPoint(piece, FRAMEPOINT_LEFT, owner, FRAMEPOINT_BOTTOMLEFT, 0.00, 0.00)
    call BlzFrameSetPoint(piece, FRAMEPOINT_RIGHT, owner, FRAMEPOINT_BOTTOMRIGHT, 0.00, 0.00)
    call BlzFrameSetSize(piece, 0.00, 0.003)
    call BlzFrameSetAlpha(piece, 170)
    set piece = WUI_Piece(name + "L", edge, "UI\\WOS\\divider-v.blp")
    call BlzFrameSetPoint(piece, FRAMEPOINT_TOP, owner, FRAMEPOINT_TOPLEFT, 0.00, 0.00)
    call BlzFrameSetPoint(piece, FRAMEPOINT_BOTTOM, owner, FRAMEPOINT_BOTTOMLEFT, 0.00, 0.00)
    call BlzFrameSetSize(piece, 0.003, 0.00)
    call BlzFrameSetAlpha(piece, 170)
    set piece = WUI_Piece(name + "R", edge, "UI\\WOS\\divider-v.blp")
    call BlzFrameSetPoint(piece, FRAMEPOINT_TOP, owner, FRAMEPOINT_TOPRIGHT, 0.00, 0.00)
    call BlzFrameSetPoint(piece, FRAMEPOINT_BOTTOM, owner, FRAMEPOINT_BOTTOMRIGHT, 0.00, 0.00)
    call BlzFrameSetSize(piece, 0.003, 0.00)
    call BlzFrameSetAlpha(piece, 170)
    set piece = null
    return edge
endfunction

// Checkpoint 22: gold bevel frame over a square icon (replaces the stock BTN
// bevel that showed through). Band is 8.6% of the size, so it hides the BTN
// edge while the icon art stays fully visible. Passive: never takes the mouse.
function WUI_IconFrame takes framehandle owner, string texture returns framehandle
    local framehandle edge = BlzCreateFrameByType("BACKDROP", "WOSIconFrame", owner, "", 0)
    call BlzFrameSetAllPoints(edge, owner)
    call WUI_ThemeTexture(edge, texture, 0, true)
    call BlzFrameSetEnable(edge, false)
    return edge
endfunction

// Passive vertical/horizontal gold separators between HUD sections.
function WUI_Divider takes string name, framehandle parent, real x, real y, real length, boolean vertical returns framehandle
    local framehandle line
    if vertical then
        set line = WUI_Piece(name, parent, "UI\\WOS\\divider-v.blp")
        call WUI_Place(line, x, y, 0.004, length)
    else
        set line = WUI_Piece(name, parent, "UI\\WOS\\divider-h.blp")
        call WUI_Place(line, x, y, length, 0.004)
    endif
    return line
endfunction

function WUI_Window takes string name, framehandle parent, integer layer, integer context returns framehandle
    local framehandle panel = BlzCreateFrameByType("BACKDROP", name, parent, "", context)
    local framehandle edge = WUI_Border(name + "Edge", panel)
    call WUI_ThemeTexture(panel, WUI_PANEL_TEXTURE, 0, true)
    call BlzFrameSetLevel(panel, layer)
    set edge = null
    return panel
endfunction

// Same window with a see-through fill (pick screens: the chat must stay readable).
// Frame alpha is inherited by children, so only a separate fill layer is faded;
// it is created before the border so the gold edge stays on top.
globals
    constant integer WUI_GLASS_ALPHA = 165
endglobals
function WUI_GlassWindow takes string name, framehandle parent, integer layer, integer context returns framehandle
    local framehandle panel = BlzCreateFrameByType("BACKDROP", name, parent, "", context)
    local framehandle fill = BlzCreateFrameByType("BACKDROP", name + "Glass", panel, "", context)
    local framehandle edge
    call WUI_ThemeTexture(panel, "UI\\WOS\\empty.tga", 0, true)
    call BlzFrameSetAllPoints(fill, panel)
    call WUI_ThemeTexture(fill, WUI_PANEL_TEXTURE, 0, true)
    call BlzFrameSetAlpha(fill, WUI_GLASS_ALPHA)
    call BlzFrameSetEnable(fill, false)
    set edge = WUI_Border(name + "Edge", panel)
    call BlzFrameSetLevel(panel, layer)
    set fill = null
    set edge = null
    return panel
endfunction



// Existing hero owners keep their state, values and visibility. Only presentation
// is shared. WUI_Pin (defined after WUI_Place) allocates no handles.

function WUI_HeroMeter takes framehandle panel, framehandle back, framehandle bar, framehandle icon, framehandle title, framehandle value returns nothing
    local framehandle edge = null
    call BlzFrameSetSize(panel, WUI_METER_W, WUI_METER_H)
    // Closed gold frame on all four sides (the old border lost its top edge).
    // Created once per panel; owners call this synchronously at creation.
    if not HaveSavedBoolean(WUI_MeterEdges, GetHandleId(panel), 0) then
        call SaveBoolean(WUI_MeterEdges, GetHandleId(panel), 0, true)
        set edge = WUI_GoldFrame("WOSHeroMeterEdge", panel, 0.0032, 0.0070)
        set edge = null
    endif
    call WUI_ThemeTexture(back, "UI\\WOS\\bar-back.blp", 0, true)
    call WUI_Pin(back, panel, WUI_METER_BAR_X, -WUI_METER_LOW_Y, WUI_METER_BAR_W, 0.007)
    call BlzFrameSetScale(bar, 1.00)
    // Checkpoint 24: purple fill (meter.tga is a thin rail and looked empty).
    call WUI_ThemeTexture(bar, "UI\\WOS\\meter-fill.blp", 0, true)
    call BlzFrameSetLevel(back, 1)
    call BlzFrameSetLevel(bar, 2)
    call BlzFrameSetLevel(title, 3)
    call BlzFrameSetLevel(value, 3)
    if HaveSavedReal(WUI_Fills, GetHandleId(bar), 0) then
        // 15.12: the fill grows to the narrower meter bar.
        call SaveReal(WUI_Fills, GetHandleId(bar), 1, WUI_METER_BAR_W)
        call BlzFrameClearAllPoints(bar)
        call BlzFrameSetPoint(bar, FRAMEPOINT_LEFT, panel, FRAMEPOINT_CENTER, -WUI_METER_BAR_LEFT, -WUI_METER_LOW_Y)
    else
        call WUI_Pin(bar, panel, WUI_METER_BAR_X, -WUI_METER_LOW_Y, WUI_METER_BAR_W, 0.007)
        if not HaveSavedHandle(WUI_BarInfo, GetHandleId(bar), 2) then
            set edge = BlzCreateFrameByType("BACKDROP", "WOSMeterFill", panel, "", 0)
            call WUI_ThemeTexture(edge, "UI\\WOS\\meter-fill.blp", 0, true)
            call BlzFrameSetPoint(edge, FRAMEPOINT_LEFT, panel, FRAMEPOINT_CENTER, -WUI_METER_BAR_LEFT, -WUI_METER_LOW_Y)
            call BlzFrameSetEnable(edge, false)
            call BlzFrameSetLevel(edge, 2)
            call SaveFrameHandle(WUI_BarInfo, GetHandleId(bar), 2, edge)
            call SaveReal(WUI_BarInfo, GetHandleId(bar), 3, WUI_METER_BAR_W)
            if not HaveSavedReal(WUI_BarInfo, GetHandleId(bar), 0) then
                call SaveReal(WUI_BarInfo, GetHandleId(bar), 0, 1.00)
                call SaveReal(WUI_BarInfo, GetHandleId(bar), 1, 0.00)
            endif
            call WUI_UpdateBarFill(GetHandleId(bar), BlzFrameGetValue(bar))
            set edge = null
        endif
    endif
    call WUI_Pin(icon, panel, -WUI_METER_ICON_DX, 0.000, WUI_METER_H, WUI_METER_H)
    call BlzFrameSetScale(title, WUI_METER_TITLE_SCALE)
    call SaveReal(WUI_MeterEdges, GetHandleId(panel), 6, WUI_METER_TITLE_SCALE)
    call WUI_Pin(title, panel, WUI_METER_BAR_X / WUI_METER_TITLE_SCALE, WUI_METER_TITLE_Y / WUI_METER_TITLE_SCALE, WUI_METER_TITLE_W / WUI_METER_TITLE_SCALE, 0.011 / WUI_METER_TITLE_SCALE)
    call BlzFrameSetTextAlignment(title, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
    call BlzFrameSetScale(value, 0.66)
    // Checkpoint 25: offsets of a scaled frame are scaled too - divide, so the
    // time sits on the bar instead of floating above it.
    call WUI_Pin(value, panel, WUI_METER_BAR_X / 0.66, -WUI_METER_LOW_Y / 0.66, WUI_METER_BAR_W / 0.66, 0.009 / 0.66)
    call BlzFrameSetTextAlignment(value, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
    // Checkpoint 26b: remember the parts so a meter whose owner later
    // re-anchors pieces with absolute points can be pinned back (docks move).
    call SaveFrameHandle(WUI_MeterEdges, GetHandleId(panel), 1, back)
    call SaveFrameHandle(WUI_MeterEdges, GetHandleId(panel), 2, bar)
    call SaveFrameHandle(WUI_MeterEdges, GetHandleId(panel), 3, icon)
    call SaveFrameHandle(WUI_MeterEdges, GetHandleId(panel), 4, title)
    call SaveFrameHandle(WUI_MeterEdges, GetHandleId(panel), 5, value)
    call SaveFrameHandle(WUI_MeterEdges, GetHandleId(panel), 10, panel)
    call SaveFrameHandle(WUI_MeterEdges, GetHandleId(back), 10, panel)
    call SaveFrameHandle(WUI_MeterEdges, GetHandleId(bar), 10, panel)
    call SaveFrameHandle(WUI_MeterEdges, GetHandleId(icon), 10, panel)
    call SaveFrameHandle(WUI_MeterEdges, GetHandleId(title), 10, panel)
    call SaveFrameHandle(WUI_MeterEdges, GetHandleId(value), 10, panel)
endfunction

// Checkpoint 27c: no BlzFrameSetAbsPoint hook any more (JassHelper turns a hook
// into a TriggerEvaluate on every call - 140 call sites, many per tick, caused
// stutter). WUI_RefreshDocks re-pins registered meters once per second instead.
// Checkpoint 27d: points only (no textures / sizes / fills like WUI_HeroMeter).
// 15.12: drawn meter height = base (one row .025 / dual .0375) + roster strip (9) + wrapped title lines (11).
private function WUI_MeterHeight takes framehandle panel returns real
    local integer id = GetHandleId(panel)
    local real height = LoadReal(WUI_MeterEdges, id, 7)
    if height <= 0.00 then
        set height = WUI_METER_H
    endif
    return height + LoadReal(WUI_MeterEdges, id, 9) + LoadReal(WUI_MeterEdges, id, 11)
endfunction

// Greedy word wrap estimate of a meter title (WUI_METER_LINE_CHARS per line, at most 4 lines).
private function WUI_MeterTitleLines takes string text returns integer
    local integer length = StringLength(text)
    local integer i = 0
    local integer lines = 1
    local integer lineLength = 0
    local integer wordLength = 0
    local boolean gap
    loop
        exitwhen i > length
        set gap = i == length
        if not gap then
            set gap = SubString(text, i, i + 1) == " "
        endif
        if gap then
            if wordLength > 0 then
                if lineLength == 0 then
                    set lineLength = wordLength
                elseif lineLength + 1 + wordLength <= WUI_METER_LINE_CHARS then
                    set lineLength = lineLength + 1 + wordLength
                else
                    set lines = lines + 1
                    set lineLength = wordLength
                endif
                loop
                    exitwhen lineLength <= WUI_METER_LINE_CHARS
                    set lines = lines + 1
                    set lineLength = lineLength - WUI_METER_LINE_CHARS
                endloop
                set wordLength = 0
            endif
        else
            set wordLength = wordLength + 1
        endif
        set i = i + 1
    endloop
    return IMinBJ(lines, 4)
endfunction

private function WUI_RepinMeter takes framehandle panel returns boolean
    local integer id = GetHandleId(panel)
    local real titleScale = LoadReal(WUI_MeterEdges, id, 6)
    local real valueScale = LoadReal(WUI_MeterEdges, id, 8)
    local real lowerY = -WUI_METER_LOW_Y
    local real titleY = WUI_METER_TITLE_Y
    local real dualY = 0.0005
    local real rosterOffset = LoadReal(WUI_MeterEdges, id, 9) * 0.50
    // 15.12: wrapped title lines grow the panel upwards; the title keeps its
    // centre and grows, the rows below it move down by half the extra height.
    local real wrap = LoadReal(WUI_MeterEdges, id, 11)
    local framehandle bar
    local framehandle value
    if valueScale <= 0.00 then
        set valueScale = 0.66
    endif
    if not HaveSavedHandle(WUI_MeterEdges, id, 1) then
        return false
    endif
    if LoadReal(WUI_MeterEdges, id, 7) > 0.00 then
        set lowerY = -0.0105
        set titleY = 0.012
        set dualY = dualY - wrap * 0.50
        call WUI_Pin(LoadFrameHandle(WUI_MeterEdges, id, 20), panel, WUI_METER_BAR_X, dualY, WUI_METER_BAR_W, 0.008)
        call BlzFrameClearAllPoints(LoadFrameHandle(WUI_MeterEdges, id, 21))
        call BlzFrameSetPoint(LoadFrameHandle(WUI_MeterEdges, id, 21), FRAMEPOINT_LEFT, panel, FRAMEPOINT_CENTER, -WUI_METER_BAR_LEFT, dualY)
        call WUI_Pin(LoadFrameHandle(WUI_MeterEdges, id, 22), panel, WUI_METER_BAR_X / 0.66, dualY / 0.66, WUI_METER_BAR_W / 0.66, 0.009 / 0.66)
    endif
    set lowerY = lowerY + rosterOffset - wrap * 0.50
    set titleY = titleY + rosterOffset
    call WUI_Pin(LoadFrameHandle(WUI_MeterEdges, id, 1), panel, WUI_METER_BAR_X, lowerY, WUI_METER_BAR_W, 0.007)
    set bar = LoadFrameHandle(WUI_MeterEdges, id, 2)
    if HaveSavedReal(WUI_Fills, GetHandleId(bar), 0) then
        call BlzFrameClearAllPoints(bar)
        call BlzFrameSetPoint(bar, FRAMEPOINT_LEFT, panel, FRAMEPOINT_CENTER, -WUI_METER_BAR_LEFT, lowerY)
    else
        call WUI_Pin(bar, panel, WUI_METER_BAR_X, lowerY, WUI_METER_BAR_W, 0.007)
    endif
    call WUI_Pin(LoadFrameHandle(WUI_MeterEdges, id, 3), panel, -WUI_METER_ICON_DX, rosterOffset, WUI_METER_H, WUI_METER_H)
    if titleScale <= 0.00 then
        set titleScale = WUI_METER_TITLE_SCALE
    endif
    call WUI_Pin(LoadFrameHandle(WUI_MeterEdges, id, 4), panel, WUI_METER_BAR_X / titleScale, titleY / titleScale, WUI_METER_TITLE_W / titleScale, (0.011 + wrap) / titleScale)
    set value = LoadFrameHandle(WUI_MeterEdges, id, 5)
    call WUI_Pin(value, panel, WUI_METER_BAR_X / valueScale, lowerY / valueScale, WUI_METER_BAR_W / valueScale, 0.009 / valueScale)
    if HaveSavedHandle(WUI_BarInfo, GetHandleId(bar), 2) then
        call BlzFrameClearAllPoints(LoadFrameHandle(WUI_BarInfo, GetHandleId(bar), 2))
        call BlzFrameSetPoint(LoadFrameHandle(WUI_BarInfo, GetHandleId(bar), 2), FRAMEPOINT_LEFT, panel, FRAMEPOINT_CENTER, -WUI_METER_BAR_LEFT, lowerY)
    endif
    set bar = null
    set value = null
    return true
endfunction

// 15.12: a title that wraps grows the meter by whole lines (presentation only,
// no handles; safe inside a local block). Docks re-stack on the next refresh.
function WUI_MeterFitTitle takes framehandle panel, string text returns nothing
    local integer id = GetHandleId(panel)
    local integer index = 1
    local real extra = I2R(WUI_MeterTitleLines(text) - 1) * WUI_METER_LINE_H
    if panel == null or (HaveSavedReal(WUI_MeterEdges, id, 11) and LoadReal(WUI_MeterEdges, id, 11) == extra) then
        return
    endif
    call SaveReal(WUI_MeterEdges, id, 11, extra)
    call BlzFrameSetSize(panel, WUI_METER_W, WUI_MeterHeight(panel))
    call WUI_RepinMeter(panel)
    loop
        exitwhen index > WUI_DockCount
        set WUI_DockPlaced[index] = false
        set index = index + 1
    endloop
endfunction

// Registration is synchronous. Per-client visibility, coordinates and movement
// belong only to presentation; they never feed casting, charges or game timers.
function WUI_RegisterDock takes framehandle panel, framehandle label, integer owner, integer kind, string key returns nothing
    local integer index = LoadInteger(WUI_DockKeys, StringHash(key), 0)
    if panel == null then
        return
    endif
    if index == 0 then
        set WUI_DockCount = WUI_DockCount + 1
        set index = WUI_DockCount
        call SaveInteger(WUI_DockKeys, StringHash(key), 0, index)
    elseif WUI_DockFrame[index] != null and WUI_DockFrame[index] != panel then
        call BlzFrameSetVisible(WUI_DockFrame[index], false)
        if WUI_DockLabel[index] != null then
            call BlzFrameSetVisible(WUI_DockLabel[index], false)
        endif
    endif
    set WUI_DockFrame[index] = panel
    set WUI_DockLabel[index] = label
    set WUI_DockOwner[index] = owner
    set WUI_DockKind[index] = kind
    set WUI_DockPlaced[index] = false
endfunction

function WUI_RegisterMeter takes framehandle panel, integer owner, string key returns nothing
    call WUI_RegisterDock(panel, null, owner, 0, key)
endfunction

function WUI_RegisterPublicMeter takes framehandle panel, string key returns nothing
    call WUI_RegisterDock(panel, null, -1, 2, key)
endfunction

function WUI_RegisterBuff takes framehandle panel, framehandle label, integer owner, string key returns nothing
    call WUI_RegisterDock(panel, label, owner, 1, key)
endfunction

// Checkpoint 26: a replaced/repicked hero leaves no passive meters above the
// minimap. Presentation only; hero state and timers are untouched.
function WUI_ReleaseHeroMeters takes integer owner returns nothing
    local integer index = 1
    loop
        exitwhen index > WUI_DockCount
        if WUI_DockKind[index] == 0 and WUI_DockOwner[index] == owner and WUI_DockFrame[index] != null then
            call BlzFrameSetVisible(WUI_DockFrame[index], false)
            set WUI_DockPlaced[index] = false
        endif
        set index = index + 1
    endloop
    // Forget the old hero's progress meters at once (not after their freshness runs out).
    set index = 1
    loop
        exitwhen index > WUI_ProgressCount
        if WUI_ProgressOwner[index] == owner and not WUI_ProgressPublic[index] then
            call BlzFrameSetVisible(WUI_ProgressPanel[index], false)
            set WUI_ProgressFresh[index] = 0
            set WUI_ProgressTime[index] = 0.00
            set WUI_ProgressHero[index] = null
            set WUI_ProgressSubject[index] = null
        endif
        set index = index + 1
    endloop
endfunction

function WUI_SimpleBorder takes framehandle owner returns nothing
    local framehandle edge = BlzCreateFrameByType("SIMPLESTATUSBAR", "WOSBuffBorder", owner, "", 0)
    call BlzFrameSetAllPoints(edge, owner)
    call WUI_ThemeTexture(edge, WUI_BORDER_TEXTURE, 0, true)
    call WUI_FrameSetMinMaxValue(edge, 0.00, 100.00)
    call WUI_FrameSetValue(edge, 100.00)
    call BlzFrameSetEnable(edge, false)
    set edge = null
endfunction

function WUI_RegisterModal takes framehandle panel returns nothing
    set WUI_ModalCount = WUI_ModalCount + 1
    set WUI_Modal[WUI_ModalCount] = panel
endfunction

// The shop window (or any covering window) whose visibility hides hero overlays.
// TEST presentation-only registry; these persistent frames are created on all clients.
function WUI_RegisterRangeCover takes framehandle panel returns nothing
    set WUI_RangeCoverCount = WUI_RangeCoverCount + 1
    set WUI_RangeCover[WUI_RangeCoverCount] = panel
endfunction

// Read-only local gate shared with TEST range presentation. No new frames.

function WUI_RangePreviewBlocked takes nothing returns boolean
    local integer i = 1
    if WUI_OriginHidden or WUI_HeroLayerLocked or WUI_InfoOpen or WUI_MenuOpen or WUI_HotkeyEdit[GetPlayerId(GetLocalPlayer())] then
        return true
    endif
    if WUI_CoverWatch != null and BlzFrameIsVisible(WUI_CoverWatch) then
        return true
    endif
    loop
        exitwhen i > WUI_ModalCount
        if WUI_Modal[i] != null and BlzFrameIsVisible(WUI_Modal[i]) then
            return true
        endif
        set i = i + 1
    endloop
    set i = 1
    loop
        exitwhen i > WUI_RangeCoverCount
        if BlzFrameIsVisible(WUI_RangeCover[i]) then
            return true
        endif
        set i = i + 1
    endloop
    return false
endfunction

// Callers pass tooltip titles with a hard-coded " [Level 1]" that ignores the
// real rank; the bar shows the ability name only.
private function WUI_StripLevel takes string title returns string
    local integer i = 0
    local integer n = StringLength(title) - 7
    loop
        exitwhen i > n
        if SubString(title, i, i + 7) == " [Level" then
            return SubString(title, 0, i)
        endif
        set i = i + 1
    endloop
    return title
endfunction

// Called from synchronized spell loops with their REAL remaining phase time.
// Frame allocation/registration is shared; only its owner's presentation is local.
// Freshness hides interrupted/replaced/dead instances even if their loop ends early.
private function WUI_RenderHeroProgress takes unit hero, integer abilityId, string title, real remaining, real total, boolean seconds, string valueText, boolean publicMeter, boolean persistent returns nothing
    local integer pid
    local integer index
    local framehandle back = null
    local framehandle icon = null
    local framehandle caption = null
    local real captionScale
    local real shown
    if hero == null or not WUI_Ready then
        return
    endif
    set pid = GetPlayerId(GetOwningPlayer(hero))
    if pid >= 10 or Hero[pid] != hero then
        return
    endif
    set index = LoadInteger(WUI_ProgressKeys, pid, abilityId)
    if index == 0 and (remaining > 0.00 or not seconds) and total > 0.00 then
        set WUI_ProgressCount = WUI_ProgressCount + 1
        set index = WUI_ProgressCount
        call SaveInteger(WUI_ProgressKeys, pid, abilityId, index)
        set WUI_ProgressOwner[index] = pid
        set WUI_ProgressPanel[index] = WUI_Window("WOSAbilityProgress", WUI_Root, 0, 0)
        set back = BlzCreateFrameByType("BACKDROP", "WOSProgressBack", WUI_ProgressPanel[index], "", 0)
        set WUI_ProgressBar[index] = BlzCreateFrameByType("STATUSBAR", "WOSProgressBar", WUI_ProgressPanel[index], "", 0)
        set icon = BlzCreateFrameByType("BACKDROP", "WOSProgressIcon", WUI_ProgressPanel[index], "", 0)
        set WUI_ProgressIcon[index] = icon
        call WUI_ThemeTexture(icon, BlzGetAbilityIcon(abilityId), 0, true)
        set caption = BlzCreateFrameByType("TEXT", "WOSProgressCaption", WUI_ProgressPanel[index], "", 0)
        set WUI_ProgressCaption[index] = caption
        set WUI_ProgressPublic[index] = publicMeter
        set WUI_ProgressValue[index] = BlzCreateFrameByType("TEXT", "WOSProgressValue", WUI_ProgressPanel[index], "", 0)
        call BlzFrameSetEnable(back, false)
        call BlzFrameSetEnable(WUI_ProgressBar[index], false)
        call BlzFrameSetEnable(icon, false)
        call BlzFrameSetEnable(caption, false)
        call BlzFrameSetEnable(WUI_ProgressValue[index], false)
        call WUI_HeroMeter(WUI_ProgressPanel[index], back, WUI_ProgressBar[index], icon, caption, WUI_ProgressValue[index])
        // 15.12: fixed caption scale; long titles wrap (WUI_MeterFitTitle on the first label).
        set captionScale = WUI_METER_TITLE_SCALE
        if publicMeter then
            call WUI_RegisterPublicMeter(WUI_ProgressPanel[index], "ability-progress:" + I2S(abilityId) + ":" + I2S(pid))
        else
            call WUI_RegisterMeter(WUI_ProgressPanel[index], pid, "ability-progress:" + I2S(abilityId) + ":" + I2S(pid))
        endif
        call BlzFrameSetVisible(WUI_ProgressPanel[index], false)
        set WUI_ProgressLastTotal[index] = -1.00
        set WUI_ProgressLastValue[index] = -1.00
        set WUI_ProgressTextKey[index] = -2147483647
    endif
    if index > 0 then
        set WUI_ProgressHero[index] = hero
        if publicMeter or GetLocalPlayer() == Player(pid) then
            set WUI_ProgressPersistent[index] = persistent
            set WUI_ProgressTime[index] = 0.00
            set WUI_ProgressFresh[index] = 3
            if (seconds and remaining <= 0.00) or total <= 0.00 or IsUnitType(hero, UNIT_TYPE_DEAD) then
                set WUI_ProgressFresh[index] = 0
                call BlzFrameSetVisible(WUI_ProgressPanel[index], false)
                set WUI_ProgressTextKey[index] = -2147483647
            else
                if WUI_ProgressRawTitle[index] != title then
                    set WUI_ProgressRawTitle[index] = title
                    // A new phase shows its own label at once.
                    set WUI_ProgressNextText[index] = 0.00
                    set WUI_ProgressTitle[index] = WUI_StripLevel(title)
                    call WUI_ThemeText(WUI_ProgressCaption[index], "|cffffd36b" + WUI_ProgressTitle[index] + "|r")
                    call WUI_MeterFitTitle(WUI_ProgressPanel[index], WUI_ProgressTitle[index])
                endif
                if WUI_ProgressLastTotal[index] != total then
                    set WUI_ProgressLastTotal[index] = total
                    set WUI_ProgressLastValue[index] = -1.00
                    call WUI_FrameSetMinMaxValue(WUI_ProgressBar[index], 0, total)
                endif
                // Spell loops call this every 0.03 s; each write resizes the fill frame.
                // Redraw at most every 0.10 s and after 1/50 of the bar; ends always.
                set shown = RMaxBJ(0.00, remaining)
                if WUI_ProgressLastValue[index] != shown then
                    if WUI_ProgressLastValue[index] < 0.00 or shown <= 0.00 or shown >= total or (RAbsBJ(shown - WUI_ProgressLastValue[index]) >= total / 50.00 and TimerGetElapsed(WUI_InputClock) >= WUI_ProgressNextWrite[index]) then
                        set WUI_ProgressLastValue[index] = shown
                        set WUI_ProgressNextWrite[index] = TimerGetElapsed(WUI_InputClock) + 0.10
                        call WUI_FrameSetValue(WUI_ProgressBar[index], shown)
                    endif
                endif
                // Text only when the shown number changes, never a new string per tick.
                if valueText != "" then
                    // Custom labels (mana %, stacks) follow the same 0.10 s gate as the fill.
                    if WUI_ProgressTextKey[index] != -1 or (WUI_ProgressLastText[index] != valueText and TimerGetElapsed(WUI_InputClock) >= WUI_ProgressNextText[index]) then
                        set WUI_ProgressNextText[index] = TimerGetElapsed(WUI_InputClock) + 0.10
                        set WUI_ProgressTextKey[index] = -1
                        set WUI_ProgressLastText[index] = valueText
                        call WUI_ThemeText(WUI_ProgressValue[index], "|cfff4f8fc" + valueText + "|r")
                    endif
                elseif seconds then
                    // 0.2 s text steps: five text writes per second at most.
                    if WUI_ProgressTextKey[index] != R2I(remaining * 5.0 + 0.5) then
                        set WUI_ProgressTextKey[index] = R2I(remaining * 5.0 + 0.5)
                        call WUI_ThemeText(WUI_ProgressValue[index], "|cfff4f8fc" + R2SW(I2R(WUI_ProgressTextKey[index]) / 5.0, 0, 1) + "s|r")
                    endif
                elseif WUI_ProgressTextKey[index] != R2I(remaining) * 65536 + R2I(total) then
                    set WUI_ProgressTextKey[index] = R2I(remaining) * 65536 + R2I(total)
                    call WUI_ThemeText(WUI_ProgressValue[index], "|cfff4f8fc" + I2S(R2I(remaining)) + " / " + I2S(R2I(total)) + "|r")
                endif
                if BlzFrameIsVisible(WUI_ProgressPanel[index]) == WUI_OriginHidden then
                    call BlzFrameSetVisible(WUI_ProgressPanel[index], not WUI_OriginHidden)
                endif
            endif
        endif
    endif
    set back = null
    set icon = null
    set caption = null
endfunction

// Use from shared gameplay callbacks only, including the first zero-valued counter.
function WUI_HeroProgress takes unit hero, integer abilityId, string title, real remaining, real total, boolean seconds returns nothing
    call WUI_RenderHeroProgress(hero, abilityId, title, remaining, total, seconds, "", false, false)
endfunction

// Custom values (percentages, timer + stacks) reuse the same keyed panel and clock.
function WUI_HeroProgressText takes unit hero, integer abilityId, string title, real remaining, real total, boolean seconds, string valueText returns nothing
    call WUI_RenderHeroProgress(hero, abilityId, title, remaining, total, seconds, valueText, false, false)
endfunction

// Change artwork without changing the ability key, expiry or other hero meters.
function WUI_HeroProgressIcon takes unit hero, integer abilityId, string texture returns nothing
    local integer pid = GetPlayerId(GetOwningPlayer(hero))
    local integer index = LoadInteger(WUI_ProgressKeys, pid, abilityId)
    if index > 0 and (WUI_ProgressPublic[index] or GetLocalPlayer() == Player(pid)) then
        call WUI_ThemeTexture(WUI_ProgressIcon[index], texture, 0, true)
    endif
endfunction

// Charge meters share allocation/docking; only cached colour and text size vary.
function WUI_HeroProgressCharge takes unit hero, integer abilityId, string title, real charge, real maximum, boolean overcharged returns nothing
    local integer pid = GetPlayerId(GetOwningPlayer(hero))
    local integer index
    local framehandle fill
    local string texture = "UI\\WOS\\meter-fill.blp"
    local real scale = 0.66
    call WUI_RenderHeroProgress(hero, abilityId, title, charge, maximum, false, R2SW(charge, 0, 1) + "%", false, false)
    set index = LoadInteger(WUI_ProgressKeys, pid, abilityId)
    if index > 0 and GetLocalPlayer() == Player(pid) then
        if overcharged then
            set texture = "UI\\WOS\\meter-fill-red.blp"
            set scale = 0.92
        endif
        call WUI_ThemeTexture(WUI_ProgressBar[index], texture, 0, true)
        set fill = LoadFrameHandle(WUI_BarInfo, GetHandleId(WUI_ProgressBar[index]), 2)
        if fill != null then
            call WUI_ThemeTexture(fill, texture, 0, true)
        endif
        call SaveReal(WUI_MeterEdges, GetHandleId(WUI_ProgressPanel[index]), 8, scale)
        call BlzFrameSetScale(WUI_ProgressValue[index], scale)
        call WUI_RepinMeter(WUI_ProgressPanel[index])
    endif
    set fill = null
endfunction

// Public spell events retain their original visibility for all players.
function WUI_HeroProgressPublic takes unit hero, integer abilityId, string title, real remaining, real total returns nothing
    call WUI_RenderHeroProgress(hero, abilityId, title, remaining, total, true, "", true, false)
endfunction

// A synchronized spell supplies the units that have already entered its realm.
function WUI_HeroProgressPublicRoster takes unit hero, integer abilityId, string title, real remaining, real total, group members returns nothing
    local integer index
    local integer count = 0
    local integer slot = 0
    local integer key
    local integer unitType
    local integer previousCount
    local integer memberCount
    local real extraHeight = 0.00
    local unit member
    local framehandle panel
    call WUI_HeroProgressPublic(hero, abilityId, title, remaining, total)
    if hero == null or not WUI_Ready then
        return
    endif
    set index = LoadInteger(WUI_ProgressKeys, GetPlayerId(GetOwningPlayer(hero)), abilityId)
    if index == 0 or WUI_ProgressFresh[index] == 0 then
        return
    endif
    set panel = WUI_ProgressPanel[index]
    set previousCount = WUI_ProgressRosterCount[index]
    set memberCount = BlzGroupGetSize(members)
    loop
        exitwhen slot >= memberCount or count == WUI_PROGRESS_ROSTER_SLOTS
        set member = BlzGroupUnitAt(members, slot)
        if member != null then
            set unitType = GetUnitTypeId(member)
            if unitType != 0 and not IsUnitType(member, UNIT_TYPE_DEAD) then
                set key = index * WUI_PROGRESS_ROSTER_SLOTS + count
                if WUI_ProgressRosterIcon[key] == null then
                    set WUI_ProgressRosterIcon[key] = BlzCreateFrameByType("BACKDROP", "WOSProgressRosterIcon", panel, "", 0)
                    call BlzFrameSetEnable(WUI_ProgressRosterIcon[key], false)
                    call BlzFrameSetLevel(WUI_ProgressRosterIcon[key], 3)
                endif
                if WUI_ProgressRosterType[key] != unitType then
                    set WUI_ProgressRosterType[key] = unitType
                    call WUI_ThemeTexture(WUI_ProgressRosterIcon[key], BlzGetAbilityIcon(unitType), 0, true)
                endif
                if count >= previousCount then
                    call BlzFrameSetVisible(WUI_ProgressRosterIcon[key], true)
                endif
                set count = count + 1
            endif
        endif
        set slot = slot + 1
    endloop
    if count != previousCount then
        set WUI_ProgressRosterCount[index] = count
        if (count == 0) != (previousCount == 0) then
            if count > 0 then
                set extraHeight = WUI_PROGRESS_ROSTER_HEIGHT
            endif
            call SaveReal(WUI_MeterEdges, GetHandleId(panel), 9, extraHeight)
            call BlzFrameSetSize(panel, WUI_METER_W, WUI_MeterHeight(panel))
            call WUI_RepinMeter(panel)
        endif
        set slot = 0
        loop
            exitwhen slot >= IMaxBJ(count, previousCount)
            set key = index * WUI_PROGRESS_ROSTER_SLOTS + slot
            if slot < count then
                // 15.12: the narrower meter packs the roster icons tighter.
                call WUI_Pin(WUI_ProgressRosterIcon[key], panel, (I2R(slot) - I2R(count - 1) * 0.50) * RMinBJ(0.013, (WUI_METER_W - 0.006) / I2R(count)), 0.0015 - WUI_METER_H * 0.50 - LoadReal(WUI_MeterEdges, GetHandleId(panel), 11) * 0.50, RMinBJ(0.012, (WUI_METER_W - 0.006) / I2R(count) - 0.001), RMinBJ(0.012, (WUI_METER_W - 0.006) / I2R(count) - 0.001))
            else
                call BlzFrameSetVisible(WUI_ProgressRosterIcon[key], false)
            endif
            set slot = slot + 1
        endloop
    endif
    set member = null
    set panel = null
endfunction

// Event-driven resources persist until an explicit close, death or hero replacement.
function WUI_HeroProgressCounter takes unit hero, integer abilityId, string title, real value, real maximum returns nothing
    call WUI_RenderHeroProgress(hero, abilityId, title, value, maximum, false, "", false, true)
endfunction

// One dock entry, two independently filled rows; allocation is shared.
// Adds (or re-shows) the upper red row on an already rendered meter.
private function WUI_HeroDualRow takes unit hero, integer abilityId, real amount, real maximum, string valueText returns nothing
    local integer index
    local integer i
    local integer key
    local framehandle panel
    local framehandle fill
    local framehandle label
    if hero == null or not WUI_Ready then
        return
    endif
    if GetPlayerId(GetOwningPlayer(hero)) >= 10 or Hero[GetPlayerId(GetOwningPlayer(hero))] != hero then
        return
    endif
    set index = LoadInteger(WUI_ProgressKeys, GetPlayerId(GetOwningPlayer(hero)), abilityId)
    if index == 0 then
        return
    endif
    set panel = WUI_ProgressPanel[index]
    set key = GetHandleId(panel)
    if not HaveSavedHandle(WUI_MeterEdges, key, 21) then
        call SaveFrameHandle(WUI_MeterEdges, key, 20, WUI_Piece("WOSDualBack", panel, "UI\\WOS\\bar-back.blp"))
        call SaveFrameHandle(WUI_MeterEdges, key, 21, WUI_CreateFill("WOSDualFill", panel, WUI_METER_BAR_W, 0.008, RMaxBJ(1.00, maximum), "UI\\WOS\\meter-fill-red.blp"))
        call SaveFrameHandle(WUI_MeterEdges, key, 22, BlzCreateFrameByType("TEXT", "WOSDualValue", panel, "", 0))
        call BlzFrameSetEnable(LoadFrameHandle(WUI_MeterEdges, key, 22), false)
        call BlzFrameSetLevel(LoadFrameHandle(WUI_MeterEdges, key, 20), 1)
        call BlzFrameSetLevel(LoadFrameHandle(WUI_MeterEdges, key, 21), 2)
        call BlzFrameSetLevel(LoadFrameHandle(WUI_MeterEdges, key, 22), 4)
        call BlzFrameSetScale(LoadFrameHandle(WUI_MeterEdges, key, 22), 0.66)
        call BlzFrameSetTextAlignment(LoadFrameHandle(WUI_MeterEdges, key, 22), TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
    endif
    if LoadReal(WUI_MeterEdges, key, 7) <= 0.00 then
        call SaveReal(WUI_MeterEdges, key, 7, 0.0375)
        call BlzFrameSetVisible(LoadFrameHandle(WUI_MeterEdges, key, 20), true)
        call BlzFrameSetVisible(LoadFrameHandle(WUI_MeterEdges, key, 21), true)
        call BlzFrameSetVisible(LoadFrameHandle(WUI_MeterEdges, key, 22), true)
        call BlzFrameSetSize(panel, WUI_METER_W, WUI_MeterHeight(panel))
        call WUI_RepinMeter(panel)
        set i = 1
        loop
            exitwhen i > WUI_DockCount
            set WUI_DockPlaced[i] = false
            set i = i + 1
        endloop
    endif
    // Same gate as the lower row: explicit text changes and the ends always land,
    // otherwise at most every 0.10 s after 1/50 of the bar (slots 23-26).
    if HaveSavedReal(WUI_MeterEdges, key, 23) and LoadReal(WUI_MeterEdges, key, 24) == maximum and LoadStr(WUI_MeterEdges, key, 26) == valueText then
        if LoadReal(WUI_MeterEdges, key, 23) == amount then
            set panel = null
            return
        endif
        if amount > 0.00 and amount < maximum and (RAbsBJ(amount - LoadReal(WUI_MeterEdges, key, 23)) < maximum / 50.00 or TimerGetElapsed(WUI_InputClock) < LoadReal(WUI_MeterEdges, key, 25)) then
            set panel = null
            return
        endif
    endif
    call SaveReal(WUI_MeterEdges, key, 23, amount)
    call SaveReal(WUI_MeterEdges, key, 24, maximum)
    call SaveReal(WUI_MeterEdges, key, 25, TimerGetElapsed(WUI_InputClock) + 0.10)
    call SaveStr(WUI_MeterEdges, key, 26, valueText)
    set fill = LoadFrameHandle(WUI_MeterEdges, key, 21)
    set label = LoadFrameHandle(WUI_MeterEdges, key, 22)
    if valueText == "" then
        set valueText = I2S(R2I(amount)) + " / " + I2S(R2I(maximum))
    endif
    if GetLocalPlayer() == GetOwningPlayer(hero) then
        call BlzFrameSetSize(fill, WUI_METER_BAR_W * RMaxBJ(0.0001, RMinBJ(1.00, amount / RMaxBJ(1.00, maximum))), 0.008)
        call WUI_ThemeText(label, "|cffffefca" + valueText + "|r")
    endif
    set panel = null
    set fill = null
    set label = null
endfunction

// valueText overrides the upper (red) row label; "" keeps "amount / maximum".
function WUI_HeroProgressDualText takes unit hero, integer abilityId, string title, real remaining, real duration, real amount, real maximum, string valueText returns nothing
    call WUI_HeroProgress(hero, abilityId, title, remaining, duration, true)
    call WUI_HeroDualRow(hero, abilityId, amount, maximum, valueText)
endfunction

// Persistent counter (lower row: value / maximum) plus the red upper row.
function WUI_HeroProgressDualCounter takes unit hero, integer abilityId, string title, real value, real maximum, real amount, real amountMax, string valueText returns nothing
    call WUI_HeroProgressCounter(hero, abilityId, title, value, maximum)
    call WUI_HeroDualRow(hero, abilityId, amount, amountMax, valueText)
endfunction

// Back to the one-row meter: hides the red row and restores the panel height. Shared call.
function WUI_HeroProgressSingle takes unit hero, integer abilityId returns nothing
    local integer index
    local integer key
    local integer i
    local framehandle panel
    if hero == null or not WUI_Ready or GetPlayerId(GetOwningPlayer(hero)) >= 10 then
        return
    endif
    set index = LoadInteger(WUI_ProgressKeys, GetPlayerId(GetOwningPlayer(hero)), abilityId)
    if index == 0 then
        return
    endif
    set panel = WUI_ProgressPanel[index]
    set key = GetHandleId(panel)
    if HaveSavedHandle(WUI_MeterEdges, key, 21) and LoadReal(WUI_MeterEdges, key, 7) > 0.00 then
        call SaveReal(WUI_MeterEdges, key, 7, 0.00)
        call BlzFrameSetVisible(LoadFrameHandle(WUI_MeterEdges, key, 20), false)
        call BlzFrameSetVisible(LoadFrameHandle(WUI_MeterEdges, key, 21), false)
        call BlzFrameSetVisible(LoadFrameHandle(WUI_MeterEdges, key, 22), false)
        call BlzFrameSetSize(panel, WUI_METER_W, WUI_MeterHeight(panel))
        call WUI_RepinMeter(panel)
        set i = 1
        loop
            exitwhen i > WUI_DockCount
            set WUI_DockPlaced[i] = false
            set i = i + 1
        endloop
    endif
    set panel = null
endfunction

function WUI_HeroProgressDual takes unit hero, integer abilityId, string title, real remaining, real duration, real amount, real maximum returns nothing
    call WUI_HeroProgressDualText(hero, abilityId, title, remaining, duration, amount, maximum, "")
endfunction

// Called from shared hero callbacks. Allocate once on every client; only render locally.
function WUI_HeroProgressThresholds takes unit hero, integer abilityId, real maximum, real first, real second, real third, boolean dual returns nothing
    local integer index
    local integer key
    local integer i = 0
    local real threshold
    local real y = -WUI_METER_LOW_Y
    local real half = 0.0035
    local real x
    local boolean shown
    local framehandle panel
    local framehandle mark
    local framehandle mark2
    local framehandle row = null
    if hero == null or not WUI_Ready or maximum <= 0.00 then
        return
    endif
    set index = LoadInteger(WUI_ProgressKeys, GetPlayerId(GetOwningPlayer(hero)), abilityId)
    if index == 0 then
        return
    endif
    set panel = WUI_ProgressPanel[index]
    set key = GetHandleId(panel)
    set row = LoadFrameHandle(WUI_MeterEdges, key, 1)
    if dual then
        set y = 0.0005
        set half = 0.0040
        set row = LoadFrameHandle(WUI_MeterEdges, key, 20)
    endif
    loop
        exitwhen i >= 3
        set threshold = first
        if i == 1 then
            set threshold = second
        elseif i == 2 then
            set threshold = third
        endif
        // Two short white ticks just above and below the row: a line across the
        // fill hid the "787 / 3000" text and blended with it.
        set mark = LoadFrameHandle(WUI_MeterEdges, key, 30 + i)
        if mark == null then
            set mark = WUI_Piece("WOSDamageThreshold", panel, "Textures\\white.blp")
            call BlzFrameSetEnable(mark, false)
            call BlzFrameSetLevel(mark, 4)
            call BlzFrameSetVisible(mark, false)
            call SaveFrameHandle(WUI_MeterEdges, key, 30 + i, mark)
            set mark2 = WUI_Piece("WOSDamageThresholdLow", panel, "Textures\\white.blp")
            call BlzFrameSetEnable(mark2, false)
            call BlzFrameSetLevel(mark2, 4)
            call BlzFrameSetVisible(mark2, false)
            call SaveFrameHandle(WUI_MeterEdges, key, 33 + i, mark2)
        endif
        set mark2 = LoadFrameHandle(WUI_MeterEdges, key, 33 + i)
        if GetLocalPlayer() == GetOwningPlayer(hero) then
            // A threshold at the bar end is the frame edge itself, so no mark there.
            set x = -WUI_METER_BAR_LEFT + WUI_METER_BAR_W * RMinBJ(1.00, threshold / maximum)
            set shown = threshold > 0.00 and threshold < maximum * 0.99
            // 15.12d: ticks hang on the row itself; a wrapped title moves the row down.
            if row != null then
                call WUI_Pin(mark, row, x - WUI_METER_BAR_X, half + 0.0013, 0.0024, 0.0024)
                call WUI_Pin(mark2, row, x - WUI_METER_BAR_X, -half - 0.0013, 0.0024, 0.0024)
            else
                call WUI_Pin(mark, panel, x, y + half + 0.0013, 0.0024, 0.0024)
                call WUI_Pin(mark2, panel, x, y - half - 0.0013, 0.0024, 0.0024)
            endif
            call BlzFrameSetVisible(mark, shown)
            call BlzFrameSetVisible(mark2, shown)
        endif
        set i = i + 1
    endloop
    set panel = null
    set mark = null
    set mark2 = null
    set row = null
endfunction

// 09.12: one timeline notch (slot 0..9) on a progress bar, same look as the thresholds.
// value is in bar units (for countdowns pass total - elapsed); value <= 0 or >= maximum hides it.
// Frames are created for every player; only pin/visibility are local.
function WUI_HeroProgressMark takes unit hero, integer abilityId, integer slot, real maximum, real value returns nothing
    local integer index
    local integer key
    local real x
    local boolean shown
    local framehandle panel
    local framehandle mark
    local framehandle mark2
    local framehandle row = null
    if hero == null or not WUI_Ready or maximum <= 0.00 or slot < 0 or slot > 9 then
        return
    endif
    set index = LoadInteger(WUI_ProgressKeys, GetPlayerId(GetOwningPlayer(hero)), abilityId)
    if index == 0 then
        return
    endif
    set panel = WUI_ProgressPanel[index]
    set key = GetHandleId(panel)
    set mark = LoadFrameHandle(WUI_MeterEdges, key, 40 + slot)
    if mark == null then
        set mark = WUI_Piece("WOSDamageThreshold", panel, "Textures\\white.blp")
        call BlzFrameSetEnable(mark, false)
        call BlzFrameSetLevel(mark, 4)
        call BlzFrameSetVisible(mark, false)
        call SaveFrameHandle(WUI_MeterEdges, key, 40 + slot, mark)
        set mark2 = WUI_Piece("WOSDamageThresholdLow", panel, "Textures\\white.blp")
        call BlzFrameSetEnable(mark2, false)
        call BlzFrameSetLevel(mark2, 4)
        call BlzFrameSetVisible(mark2, false)
        call SaveFrameHandle(WUI_MeterEdges, key, 50 + slot, mark2)
    endif
    set mark2 = LoadFrameHandle(WUI_MeterEdges, key, 50 + slot)
    if GetLocalPlayer() == GetOwningPlayer(hero) then
        set x = -WUI_METER_BAR_LEFT + WUI_METER_BAR_W * RMinBJ(1.00, RMaxBJ(0.00, value) / maximum)
        set shown = value > 0.00 and value < maximum * 0.99
        set row = LoadFrameHandle(WUI_MeterEdges, key, 1)
        if row != null then
            call WUI_Pin(mark, row, x - WUI_METER_BAR_X, 0.0035 + 0.0013, 0.0024, 0.0024)
            call WUI_Pin(mark2, row, x - WUI_METER_BAR_X, -0.0035 - 0.0013, 0.0024, 0.0024)
        else
            call WUI_Pin(mark, panel, x, -WUI_METER_LOW_Y + 0.0035 + 0.0013, 0.0024, 0.0024)
            call WUI_Pin(mark2, panel, x, -WUI_METER_LOW_Y - 0.0035 - 0.0013, 0.0024, 0.0024)
        endif
        call BlzFrameSetVisible(mark, shown)
        call BlzFrameSetVisible(mark2, shown)
    endif
    set panel = null
    set mark = null
    set mark2 = null
    set row = null
endfunction

// Fixed windows (MyFlush/MyRemoveAbility/native timed life) share the HUD clock.
// Called synchronously; deadlines/conditions below are presentation-only.
function WUI_HeroDuration takes unit hero, integer abilityId, string title, real duration, integer requiredBuff, string requiredKey, unit subject returns nothing
    local integer index
    local integer pid
    if hero == null then
        return
    endif
    set pid = GetPlayerId(GetOwningPlayer(hero))
    call WUI_HeroProgress(hero, abilityId, title, duration, duration, true)
    set index = LoadInteger(WUI_ProgressKeys, pid, abilityId)
    if index > 0 and GetLocalPlayer() == Player(pid) then
        set WUI_ProgressTime[index] = duration
        set WUI_ProgressBuff[index] = requiredBuff
        set WUI_ProgressKey[index] = requiredKey
        set WUI_ProgressSubject[index] = subject
    endif
endfunction

private function WUI_ExpireProgress takes nothing returns nothing
    local integer index = 1
    local integer pid = GetPlayerId(GetLocalPlayer())
    loop
        exitwhen index > WUI_ProgressCount
        if (WUI_ProgressOwner[index] == pid or WUI_ProgressPublic[index]) and WUI_ProgressFresh[index] > 0 then
            if WUI_ProgressTime[index] > 0.00 then
                set WUI_ProgressTime[index] = RMaxBJ(0.00, WUI_ProgressTime[index] - 0.10)
                if (WUI_ProgressBuff[index] > 0 and GetUnitAbilityLevel(WUI_ProgressHero[index], WUI_ProgressBuff[index]) == 0) or (WUI_ProgressKey[index] != "" and LoadInteger(hs, GetHandleId(WUI_ProgressHero[index]), StringHash(WUI_ProgressKey[index])) == 0) or WUI_ProgressSubject[index] == null or GetWidgetLife(WUI_ProgressSubject[index]) <= 0.405 then
                    set WUI_ProgressTime[index] = 0.00
                endif
                if WUI_ProgressTime[index] > 0.00 then
                    set WUI_ProgressFresh[index] = 3
                    if BlzFrameIsVisible(WUI_ProgressPanel[index]) == WUI_OriginHidden then
                        call BlzFrameSetVisible(WUI_ProgressPanel[index], not WUI_OriginHidden)
                    endif
                    call WUI_FrameSetValue(WUI_ProgressBar[index], WUI_ProgressTime[index])
                    call WUI_ThemeText(WUI_ProgressValue[index], "|cfff4f8fc" + R2SW(WUI_ProgressTime[index], 0, 1) + "s|r")
                    set WUI_ProgressLastValue[index] = WUI_ProgressTime[index]
                    set WUI_ProgressTextKey[index] = -2147483647
                else
                    set WUI_ProgressFresh[index] = 1
                endif
            endif
            if not WUI_ProgressPersistent[index] then
                set WUI_ProgressFresh[index] = WUI_ProgressFresh[index] - 1
            endif
            if WUI_ProgressFresh[index] == 0 or Hero[WUI_ProgressOwner[index]] != WUI_ProgressHero[index] or IsUnitType(WUI_ProgressHero[index], UNIT_TYPE_DEAD) then
                call BlzFrameSetVisible(WUI_ProgressPanel[index], false)
                set WUI_ProgressFresh[index] = 0
                set WUI_ProgressTime[index] = 0.00
                set WUI_ProgressHero[index] = null
                set WUI_ProgressSubject[index] = null
            endif
        endif
        set index = index + 1
    endloop
endfunction

function WUI_RegisterCover takes framehandle watched returns nothing
    set WUI_CoverWatch = watched
endfunction

// Parent of legacy hero frames (Starts.j main_frame).
function WUI_RegisterHeroLayer takes framehandle layer returns nothing
    set WUI_HeroLayer = layer
endfunction

// Final scoreboard: the hero layer stays hidden for good.
function WUI_LockHeroLayer takes nothing returns nothing
    set WUI_HeroLayerLocked = true
    if WUI_HeroLayer != null then
        call BlzFrameSetVisible(WUI_HeroLayer, false)
    endif
endfunction

// Local. Moves a slider and returns how many SLIDER_VALUE_CHANGED events this
// produced. Every programmatic change comes back later as a synced event (an
// "echo"); owners count them and drop that many events, otherwise several
// echoes in flight keep bouncing the value back and forth forever (FPS fell
// to zero the longer you scrolled).
function WUI_SliderSet takes framehandle slider, real low, real high, real value returns integer
    local integer echoes = 0
    local real before = BlzFrameGetValue(slider)
    call WUI_FrameSetMinMaxValue(slider, low, high)
    if R2I(BlzFrameGetValue(slider) + 0.50) != R2I(before + 0.50) then
        set echoes = 1
        set before = BlzFrameGetValue(slider)
    endif
    if R2I(before + 0.50) != R2I(value + 0.50) then
        call WUI_FrameSetValue(slider, value)
        set echoes = echoes + 1
    endif
    return echoes
endfunction

// Native weapon type4 is magic (including Raiden/Starrk forms).
function WUI_AttackDamageColor takes unit whichUnit returns string
    if whichUnit != null and GetUnitTypeId(whichUnit) != 0 then
        if BlzGetUnitWeaponIntegerField(whichUnit, UNIT_WEAPON_IF_ATTACK_ATTACK_TYPE, 0) == 4 then
            return "|cff7caefa"
        endif
    endif
    return "|cffff8a73"
endfunction

// Stock attack text contains its own white/green codes; recolor the entire number.
function WUI_AttackDamageText takes unit whichUnit, string value returns string
    local integer i = 0
    local integer length = StringLength(value)
    local string plain = ""
    local string colorToken
    local string rest
    local integer dash = -1
    local integer low
    local integer high
    loop
        exitwhen i >= length
        set colorToken = SubString(value, i, i + 2)
        if (colorToken == "|c" or colorToken == "|C") and i + 10 <= length then
            set i = i + 10
        elseif colorToken == "|r" or colorToken == "|R" then
            set i = i + 2
        else
            set plain = plain + SubString(value, i, i + 1)
            set i = i + 1
        endif
    endloop
    // 14.12 UI Modern feedback 5: one number. Heroes have a fixed attack (1d1,
    // "126 - 126 +30"); any other range shows its rounded mean.
    set length = StringLength(plain)
    set i = 1
    loop
        exitwhen i + 3 > length
        if SubString(plain, i, i + 3) == " - " then
            set dash = i
            exitwhen true
        endif
        set i = i + 1
    endloop
    if dash > 0 then
        set rest = SubString(plain, dash + 3, length)
        set i = 0
        loop
            exitwhen i >= StringLength(rest) or SubString(rest, i, i + 1) == " "
            set i = i + 1
        endloop
        set low = S2I(SubString(plain, 0, dash))
        set high = S2I(SubString(rest, 0, i))
        if low > 0 and high >= low then
            set plain = I2S(R2I(I2R(low + high) * 0.50 + 0.50)) + SubString(rest, i, StringLength(rest))
        endif
    endif
    return WUI_AttackDamageColor(whichUnit) + plain + "|r"
endfunction

function WUI_SetText takes framehandle frame, string value returns nothing
    if BlzFrameGetText(frame) != value then
        call WUI_ThemeText(frame, value)
    endif
endfunction

// A plain FRAME owns tooltip visibility. Keep all art/text below this gate;
// a tooltip BACKDROP itself can be clipped/malformed outside the 4:3 area.
// Shared creation only. Starts hidden before any art is allocated.
// Inset-panel callers must explicitly show it after construction.
function WUI_TooltipBox takes framehandle parent, real width, real height returns framehandle
    local framehandle box = BlzCreateFrameByType("FRAME", "WOSTooltipRoot", parent, "", 0)
    local framehandle surface = null
    call BlzFrameSetVisible(box, false)
    if WUI_FrameDefinitionsReady then
        set WUI_TooltipCount = WUI_TooltipCount + 1
        set surface = WUI_ThemeCreate("WOSTooltipBox", box, 0, 6000 + WUI_TooltipCount)
    endif
    if surface == null then
        set surface = WUI_Panel("WOSToolbarTooltip", box, width, height)
        call WUI_Border("WOSToolbarTooltipBorder", surface)
    endif
    call BlzFrameSetSize(box, width, height)
    call BlzFrameSetAllPoints(surface, box)
    call BlzFrameSetEnable(surface, false)
    call BlzFrameSetEnable(box, false)
    set surface = null
    return box
endfunction

// 15.12: the box hugs its text. Width stays fixed (wrapping), height follows the
// line count: the text gets width only (engine auto height), the box is pinned
// around it with the padding. The text is anchored to the owner instead of the box.
private function WUI_TooltipFit takes framehandle box, framehandle text, real width, real padX, real padY returns nothing
    call BlzFrameClearAllPoints(box)
    call BlzFrameSetSize(text, (width - 2.00 * padX) / 0.66, 0.00)
    call BlzFrameSetPoint(box, FRAMEPOINT_TOPLEFT, text, FRAMEPOINT_TOPLEFT, -padX, padY)
    call BlzFrameSetPoint(box, FRAMEPOINT_BOTTOMRIGHT, text, FRAMEPOINT_BOTTOMRIGHT, padX, -padY)
endfunction

function WUI_TooltipSized takes framehandle owner, string label, real width, real height, real padX, real padY, real offset returns nothing
    local framehandle box = WUI_TooltipBox(WUI_Root, width, height)
    local framehandle text = BlzCreateFrameByType("TEXT", "WOSToolbarTooltipText", box, "", 0)
    local framehandle edge = null
    call BlzFrameSetVisible(box, false)
    call BlzFrameSetScale(text, 0.66)
    call BlzFrameSetPoint(text, FRAMEPOINT_BOTTOMRIGHT, owner, FRAMEPOINT_TOPRIGHT, -padX, offset + padY)
    call WUI_TooltipFit(box, text, width, padX, padY)
    call BlzFrameSetTextAlignment(text, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
    call WUI_ThemeText(text, WUI_TEXT + label + "|r")
    call BlzFrameSetEnable(text, false)
    call BlzFrameSetLevel(box, 60)
    call BlzFrameSetTooltip(owner, box)
    call BlzFrameSetVisible(box, false)
    set box = null
    set text = null
    set edge = null
endfunction

function WUI_TooltipBelowSized takes framehandle owner, string label, real width, real height, real padX, real padY, real offset returns nothing
    local framehandle box = WUI_TooltipBox(WUI_Root, width, height)
    local framehandle text = BlzCreateFrameByType("TEXT", "WOSToolbarTooltipText", box, "", 0)
    local framehandle edge = null
    call BlzFrameSetVisible(box, false)
    call BlzFrameSetScale(text, 0.66)
    call BlzFrameSetPoint(text, FRAMEPOINT_TOPRIGHT, owner, FRAMEPOINT_BOTTOMRIGHT, -padX, -offset - padY)
    call WUI_TooltipFit(box, text, width, padX, padY)
    call BlzFrameSetTextAlignment(text, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
    call WUI_ThemeText(text, WUI_TEXT + label + "|r")
    call BlzFrameSetEnable(text, false)
    call BlzFrameSetLevel(box, 60)
    call BlzFrameSetTooltip(owner, box)
    call BlzFrameSetVisible(box, false)
    set box = null
    set text = null
    set edge = null
endfunction

// Owners publish their existing controls; guide arrows follow real anchors/HUD shifts.
function WUI_RegisterHelpTarget takes integer index, framehandle control returns nothing
    set WUI_HelpTarget[index] = control
endfunction

function WUI_GetHelpTarget takes integer index returns framehandle
    if index == 0 then
        return WUI_MenuLabel
    endif
    return WUI_HelpTarget[index]
endfunction

function WUI_Tooltip takes framehandle owner, string label returns nothing
    call WUI_TooltipSized(owner, label, 0.170, 0.038, 0.006, 0.004, 0.010)
endfunction

function WUI_TooltipBelowEx takes framehandle owner, string label, boolean leftward returns nothing
    local real width = 0.170
    local real height = 0.038
    local framehandle box
    local framehandle text
    if owner == WUI_Restart then
        set width = 0.210
        set height = 0.056
    endif
    set box = WUI_TooltipBox(WUI_Root, width, height)
    set text = BlzCreateFrameByType("TEXT", "WOSToolbarTooltipText", box, "", 0)
    call BlzFrameSetScale(text, 0.66)
    if leftward then
        // Checkpoint 26: top-right controls open their tooltip down-left so
        // it never runs past the right screen edge.
        call BlzFrameSetPoint(text, FRAMEPOINT_TOPRIGHT, owner, FRAMEPOINT_BOTTOMRIGHT, -0.036, -0.014)
    else
        call BlzFrameSetPoint(text, FRAMEPOINT_TOPLEFT, owner, FRAMEPOINT_BOTTOMLEFT, 0.006, -0.014)
    endif
    call BlzFrameSetVisible(box, false)
    call WUI_TooltipFit(box, text, width, 0.006, 0.004)
    call BlzFrameSetTextAlignment(text, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
    call WUI_ThemeText(text, WUI_TEXT + label + "|r")
    call BlzFrameSetEnable(text, false)
    call BlzFrameSetLevel(box, 60)
    call BlzFrameSetTooltip(owner, box)
    call BlzFrameSetVisible(box, false)
    set box = null
    set text = null
endfunction

function WUI_TooltipBelow takes framehandle owner, string label returns nothing
    call WUI_TooltipBelowEx(owner, label, false)
endfunction

function WUI_TooltipBelowLeft takes framehandle owner, string label returns nothing
    call WUI_TooltipBelowEx(owner, label, true)
endfunction

// ===== Checkpoint 21: rebindable hotkeys =====
private function WUI_AddKey takes oskeytype key, string label returns nothing
    set WUI_KeyCount = WUI_KeyCount + 1
    set WUI_KeyCode[WUI_KeyCount] = key
    set WUI_KeyLabel[WUI_KeyCount] = label
endfunction

private function WUI_InitKeyTable takes nothing returns nothing
    local integer keyCode = 65
    local string letters = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
    if WUI_KeyCount > 0 then
        return
    endif
    // Track every base key; stock bindings are checked for the exact chord.
    loop
        exitwhen keyCode > 90
        call WUI_AddKey(ConvertOsKeyType(keyCode), SubString(letters, keyCode - 65, keyCode - 64))
        set keyCode = keyCode + 1
    endloop
    set keyCode = 48
    loop
        exitwhen keyCode > 57
        set WUI_KeyCount = WUI_KeyCount + 1
        set WUI_KeyCode[WUI_KeyCount] = ConvertOsKeyType(keyCode)
        set WUI_KeyLabel[WUI_KeyCount] = I2S(keyCode - 48)
        set keyCode = keyCode + 1
    endloop
    call WUI_AddKey(OSKEY_OEM_3, "~")
    call WUI_AddKey(OSKEY_TAB, "TAB")
    call WUI_AddKey(OSKEY_CAPSLOCK, "CAPS")
    call WUI_AddKey(OSKEY_OEM_7, "'")
    call WUI_AddKey(OSKEY_OEM_1, ";")
    call WUI_AddKey(OSKEY_OEM_4, "[")
    call WUI_AddKey(OSKEY_OEM_6, "]")
    // F1..F9 (F10-F12 stay with the game menu).
    set keyCode = 112
    loop
        exitwhen keyCode > 120
        set WUI_KeyCount = WUI_KeyCount + 1
        set WUI_KeyCode[WUI_KeyCount] = ConvertOsKeyType(keyCode)
        set WUI_KeyLabel[WUI_KeyCount] = "F" + I2S(keyCode - 111)
        set keyCode = keyCode + 1
    endloop
endfunction

private function WUI_PanelMeta takes string name returns integer
    if SubString(name, 0, 10) == "Alt+Shift+" then
        return 5
    elseif SubString(name, 0, 4) == "Alt+" then
        return 4
    elseif SubString(name, 0, 6) == "Shift+" then
        return 1
    endif
    return 0
endfunction

private function WUI_PanelBase takes string name, integer meta returns string
    if meta == 5 then
        return SubString(name, 10, StringLength(name))
    elseif meta == 4 then
        return SubString(name, 4, StringLength(name))
    elseif meta == 1 then
        return SubString(name, 6, StringLength(name))
    endif
    return name
endfunction

private function WUI_PanelName takes string base, integer meta returns string
    if meta == 5 then
        return "Alt+Shift+" + base
    elseif meta == 4 then
        return "Alt+" + base
    elseif meta == 1 then
        return "Shift+" + base
    endif
    return base
endfunction

private function WUI_PanelKeyReserved takes oskeytype key, integer meta returns boolean
    local integer keyCode = GetHandleId(key)
    if key == OSKEY_OEM_4 or key == OSKEY_OEM_6 then
        return true
    endif
    if meta == 0 then
        return key == OSKEY_F6 or key == OSKEY_F8 or key == OSKEY_F9 or key == OSKEY_Q or key == OSKEY_W or key == OSKEY_E or key == OSKEY_R or key == OSKEY_T or key == OSKEY_F or key == OSKEY_G
    endif
    if key == OSKEY_TAB then
        return true
    endif
    if meta >= 4 and (key == OSKEY_F4 or key == OSKEY_Q or key == OSKEY_A or key == OSKEY_S or key == OSKEY_L or key == OSKEY_F or key == OSKEY_H or key == OSKEY_C or key == OSKEY_G or key == OSKEY_T or key == OSKEY_O) then
        return true
    endif
    return ModuloInteger(meta, 2) == 1 and ((keyCode >= 48 and keyCode <= 57) or key == OSKEY_Q or key == OSKEY_W or key == OSKEY_E or key == OSKEY_R or key == OSKEY_T or key == OSKEY_F or key == OSKEY_G or key == OSKEY_A or key == OSKEY_S or key == OSKEY_H or key == OSKEY_M or key == OSKEY_P)
endfunction

function WUI_GetHotkey takes integer channel, integer pid returns oskeytype
    return WUI_HotkeyKey[channel * 16 + pid]
endfunction

// Owners that hide their control temporarily hide its rebind badge with it (null before registration).
function WUI_SetHotkeyBadgeShown takes integer channel, boolean shown returns nothing
    if WUI_HotkeyButton[channel] != null then
        call BlzFrameSetVisible(WUI_HotkeyButton[channel], shown)
    endif
endfunction

function WUI_GetHotkeyName takes integer channel, integer pid returns string
    return WUI_HotkeyName[channel * 16 + pid]
endfunction

// Checkpoint 27b: the key cap grows with the key name (K / F2 / TAB).
private function WUI_SizeHotkeyBadge takes integer channel, string name returns nothing
    if WUI_HotkeyButton[channel] == null then
        return
    endif

    if StringLength(name) >= 5 then
        call BlzFrameSetSize(WUI_HotkeyButton[channel], 0.006 + 0.0035 * I2R(StringLength(name)), 0.0115)
        return
    endif
    if channel == WUI_HOTKEY_STATS then
        if StringLength(name) >= 3 then
            call BlzFrameSetSize(WUI_HotkeyButton[channel], 0.0170, 0.0080)
        elseif StringLength(name) == 2 then
            call BlzFrameSetSize(WUI_HotkeyButton[channel], 0.0130, 0.0080)
        else
            call BlzFrameSetSize(WUI_HotkeyButton[channel], 0.0100, 0.0080)
        endif
        return
    endif
    if StringLength(name) >= 3 then
        call BlzFrameSetSize(WUI_HotkeyButton[channel], 0.0190, 0.0115)
    elseif StringLength(name) == 2 then
        call BlzFrameSetSize(WUI_HotkeyButton[channel], 0.0145, 0.0110)
    else
        call BlzFrameSetSize(WUI_HotkeyButton[channel], 0.0115, 0.0115)
    endif
endfunction

// Key-cap badge of a hotkey channel (null before its WUI_RegisterHotkeyEx), for anchoring.
function WUI_HotkeyBadgeFrame takes integer channel returns framehandle
    return WUI_HotkeyButton[channel]
endfunction

// Shared key-down gate per trigger/player/key. Key-up only clears the latch.
// A physical hold runs once; even synthetic down/up cycles are capped at 10 Hz.
function WUI_AcceptKeyDown takes nothing returns boolean
    local integer scope = GetHandleId(GetTriggeringTrigger())
    local integer key = GetPlayerId(GetTriggerPlayer())*256+GetHandleId(BlzGetTriggerPlayerKey())
    local real now
    if not BlzGetTriggerPlayerIsKeyDown() then
        call SaveBoolean(WUI_InputState,scope,key,false)
        return false
    endif
    if LoadBoolean(WUI_InputState,scope,key) then
        return false
    endif
    call SaveBoolean(WUI_InputState,scope,key,true)
    set now = TimerGetElapsed(WUI_InputClock)
    if now < LoadReal(WUI_InputState,scope,key) then
        return false
    endif
    call SaveReal(WUI_InputState,scope,key,now+0.10)
    return true
endfunction

// Keep the chord from key-down so releasing Alt or Shift before the key
// still releases the original action. A hold dispatches at most once.
private function WUI_HotkeyFilter takes nothing returns boolean
    local oskeytype key = BlzGetTriggerPlayerKey()
    local trigger source = GetTriggeringTrigger()
    local integer pid
    local integer scope
    local integer physical
    local integer channel = 0
    local integer held
    local integer meta
    if key == null or GetTriggerPlayer() == null then
        set source = null
        set key = null
        return true
    endif
    set pid = GetPlayerId(GetTriggerPlayer())
    set scope = GetHandleId(source)
    set physical = pid * 256 + GetHandleId(key)
    if not LoadBoolean(WUI_HotkeyRegistered, scope, physical) then
        set source = null
        set key = null
        return true
    endif
    call RemoveSavedInteger(WUI_HotkeyDispatch, scope, physical)
    set held = LoadInteger(WUI_HotkeyHeld, scope, physical)
    if BlzGetTriggerPlayerIsKeyDown() then
        if held != 0 then
            set source = null
            set key = null
            return false
        endif
        set held = -1
        set meta = BlzGetTriggerPlayerMetaKey()
        if WUI_CaptureChannel[pid] < 0 and WUI_SlotCapture[pid] < 0 and not WUI_CoffinCapturing[pid] then
            loop
                exitwhen channel >= WUI_HOTKEY_CHANNELS
                if WUI_HotkeyTrigger[channel] == source and key == WUI_HotkeyKey[channel * 16 + pid] and meta == WUI_HotkeyMeta[channel * 16 + pid] then
                    set held = channel + 1
                    exitwhen true
                endif
                set channel = channel + 1
            endloop
        endif
        call SaveInteger(WUI_HotkeyHeld, scope, physical, held)
        if held > 0 and not WUI_HotkeyOnRelease[held - 1] then
            call SaveInteger(WUI_HotkeyDispatch, scope, physical, held)
            set source = null
            set key = null
            return true
        endif
    else
        call RemoveSavedInteger(WUI_HotkeyHeld, scope, physical)
        // 09.12: after a click on a shop control Warcraft keeps keyboard focus on it and
        // TAB key-down is eaten by its focus traversal - only the release arrives, so TAB
        // had to be pressed twice. A release with no seen key-down (held == 0, not the
        // -1 "consumed" mark of a rebind) still dispatches an on-release channel for TAB or F2.
        // A capture or a consumed key-down must still suppress the release.
        if held == 0 and (key == OSKEY_TAB or key == OSKEY_F2) and WUI_CaptureChannel[pid] < 0 and WUI_SlotCapture[pid] < 0 and not WUI_CoffinCapturing[pid] then
            set meta = BlzGetTriggerPlayerMetaKey()
            loop
                exitwhen channel >= WUI_HOTKEY_CHANNELS
                if WUI_HotkeyOnRelease[channel] and WUI_HotkeyTrigger[channel] == source and key == WUI_HotkeyKey[channel * 16 + pid] and meta == WUI_HotkeyMeta[channel * 16 + pid] then
                    set held = channel + 1
                    exitwhen true
                endif
                set channel = channel + 1
            endloop
        endif
        if held > 0 and key == WUI_HotkeyKey[(held - 1) * 16 + pid] and (WUI_HotkeyBothEdges[held - 1] or (WUI_HotkeyOnRelease[held - 1] and WUI_CaptureChannel[pid] < 0 and WUI_SlotCapture[pid] < 0 and not WUI_CoffinCapturing[pid])) then
            call SaveInteger(WUI_HotkeyDispatch, scope, physical, held)
            set source = null
            set key = null
            return true
        endif
    endif
    set source = null
    set key = null
    return false
endfunction

function WUI_HotkeyEventIs takes integer channel, integer pid returns boolean
    return LoadInteger(WUI_HotkeyDispatch, GetHandleId(GetTriggeringTrigger()), pid * 256 + GetHandleId(BlzGetTriggerPlayerKey())) == channel + 1
endfunction

private function WUI_RegisterKeyFor takes integer channel, player p, oskeytype key returns nothing
    local integer scope = GetHandleId(WUI_HotkeyTrigger[channel])
    local integer physical = GetPlayerId(p) * 256 + GetHandleId(key)
    local integer meta = 0
    if LoadBoolean(WUI_HotkeyRegistered, scope, physical) then
        return
    endif
    call SaveBoolean(WUI_HotkeyRegistered, scope, physical, true)
    loop
        exitwhen meta > 15
        call BlzTriggerRegisterPlayerKeyEvent(WUI_HotkeyTrigger[channel], p, key, meta, true)
        call BlzTriggerRegisterPlayerKeyEvent(WUI_HotkeyTrigger[channel], p, key, meta, false)
        set meta = meta + 1
    endloop
endfunction

// Synced: a key was pressed while this player was choosing a new hotkey.
private function WUI_BindingConflict takes integer pid, integer channel, integer slot, oskeytype key, integer meta, string name returns string
    local integer other = 0
    local string title
    if channel != WUI_CAPTURE_COFFIN and key != null and WUI_CoffinKey[pid] == key then
        return name + " is already used by Ice Coffin"
    endif
    loop
        exitwhen other >= WUI_HOTKEY_CHANNELS
        if other != channel and WUI_HotkeyKey[other * 16 + pid] == key and (meta < 0 or WUI_HotkeyMeta[other * 16 + pid] == meta) then
            if other == WUI_HOTKEY_SHOP then
                set title = "Shop"
            elseif other == WUI_HOTKEY_PING then
                set title = "Pings"
            elseif other == WUI_HOTKEY_EMOTE then
                set title = "Emotes"
            elseif other == WUI_HOTKEY_STATS then
                set title = "Stats"
            elseif other == WUI_HOTKEY_DAMAGE then
                set title = "Damage Stats"
            elseif other == WUI_HOTKEY_GROUP then
                set title = "Group Focus"
            elseif other == WUI_HOTKEY_SELECTALL then
                set title = "Select Group"
            elseif other == WUI_HOTKEY_MOVEMODE then
                set title = "Group Move"
            elseif other == WUI_HOTKEY_CAMFOLLOW then
                set title = "Camera Follow"
            elseif other == WUI_HOTKEY_PAUSEVIEW then
                set title = "Pause View"
            elseif other == WUI_HOTKEY_CAREER then
                set title = "Career"
            else
                set title = "Stats Clear/Load"
            endif
            return name + " is already used by " + title
        endif
        set other = other + 1
    endloop
    set other = 0
    loop
        exitwhen other >= WUI_SLOT_KEYS
        if other != slot then
            if WUI_SlotKey[pid * WUI_SLOT_KEYS + other] == key then
                return name + " is already used by skill/item slot " + I2S(other + 1)
            elseif other < 7 and meta <= 0 and name == SubString("QWERTFG", other, other + 1) then
                return name + " is already used by a stock skill"
            endif
        endif
        set other = other + 1
    endloop
    return ""
endfunction

private function WUI_OnCapture takes nothing returns nothing
    local player p = GetTriggerPlayer()
    local integer pid = GetPlayerId(p)
    local integer channel = WUI_CaptureChannel[pid]
    local oskeytype key = BlzGetTriggerPlayerKey()
    local integer meta = BlzGetTriggerPlayerMetaKey()
    local integer i = 1
    local string name = ""
    local string conflict = ""
    call DisableTrigger(GetTriggeringTrigger())
    set WUI_CaptureChannel[pid] = -1
    if key == OSKEY_ESCAPE then
        set WUI_EscCaptureAt[pid] = TimerGetElapsed(WUI_InputClock)
    elseif channel >= 0 then
        loop
            exitwhen i > WUI_KeyCount
            if WUI_KeyCode[i] == key then
                set name = WUI_PanelName(WUI_KeyLabel[i], meta)
                exitwhen true
            endif
            set i = i + 1
        endloop
        if WUI_PanelKeyReserved(key, meta) then
            set conflict = name + " is reserved by Warcraft III or Windows"
        elseif name != "" then
            set conflict = WUI_BindingConflict(pid, channel, -1, key, meta, name)
        endif
        if name != "" and conflict == "" then
            set WUI_HotkeyKey[channel * 16 + pid] = key
            set WUI_HotkeyMeta[channel * 16 + pid] = meta
            set WUI_HotkeyName[channel * 16 + pid] = name
            call WUI_RegisterKeyFor(channel, p, key)
            // The assignment keystroke itself must not open or toggle a panel.
            call SaveInteger(WUI_HotkeyHeld, GetHandleId(WUI_HotkeyTrigger[channel]), pid * 256 + GetHandleId(key), -1)
            call WUI_Notice(p, 3.00, WUI_GOLD + "Hotkey changed to " + name + "|r")
        elseif conflict != "" then
            call WUI_Notice(p, 4.00, "|cffff7a6a" + conflict + ". Hotkey unchanged.|r")
        endif
    endif
    if channel >= 0 and GetLocalPlayer() == p then
        call WUI_ThemeText(WUI_HotkeyLabel[channel], WUI_GOLD + WUI_HotkeyName[channel * 16 + pid] + "|r")
        call WUI_SizeHotkeyBadge(channel, WUI_HotkeyName[channel * 16 + pid])
    endif
    set p = null
    set key = null
endfunction

// Synced click on a hotkey badge: the next letter/digit becomes the hotkey.
// Cached local rendering helpers precede capture handlers: direct calls only.
function WUI_SlotKeyLabel takes integer pid, integer slot returns string
    // 05.12: custom slot keys are live again (set in Settings), with or without
    // the old HUD edit mode (WUI_ENABLE_HOTKEYS).
    if WUI_SlotKeyName[pid * WUI_SLOT_KEYS + slot] == null then
        return ""
    endif
    return WUI_SlotKeyName[pid * WUI_SLOT_KEYS + slot]
endfunction

function WUI_SlotDefaultKey takes integer slot returns string
    return SubString("QWERTFG", slot, slot + 1)
endfunction

function WUI_SlotShownKey takes integer pid, integer slot returns string
    local string label = WUI_SlotKeyLabel(pid, slot)
    if label != "" then
        return label
    elseif slot == 5 or slot == 6 then
        set label = WUI_NativeFGKey[pid * 2 + slot - 5]
        if label != null and label != "" then
            return label
        endif
        return WUI_SlotDefaultKey(slot)
    elseif slot < 7 then
        return WUI_SlotDefaultKey(slot)
    endif
    return "-"
endfunction

private function WUI_ValidNativeKeyLabel takes string label returns boolean
    local integer i = 0
    local integer length = StringLength(label)
    local integer j
    local string ch
    local string allowed = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789+[];'~`"
    if length < 1 or length > 24 then
        return false
    endif
    set label = StringCase(label, true)
    loop
        exitwhen i >= length
        set ch = SubString(label, i, i + 1)
        set j = 0
        loop
            exitwhen j >= StringLength(allowed) or SubString(allowed, j, j + 1) == ch
            set j = j + 1
        endloop
        if j == StringLength(allowed) then
            return false
        endif
        set i = i + 1
    endloop
    return true
endfunction

function WUI_ApplySavedNativeFG takes integer pid, string fKey, string gKey returns nothing
    if WUI_ValidNativeKeyLabel(fKey) and WUI_ValidNativeKeyLabel(gKey) then
        set WUI_NativeFGKey[pid * 2] = fKey
        set WUI_NativeFGKey[pid * 2 + 1] = gKey
    endif
endfunction

private function WUI_RefreshSlotBadges takes nothing returns nothing
    local integer pid = GetPlayerId(GetLocalPlayer())
    local integer slot = 0
    local string label
    local boolean editing = WUI_HotkeyEdit[pid]
    local boolean capture
    // The optional slot editor may not have been built yet.
    if WUI_SlotOverlay[0] == null or WUI_HotkeyHint == null then
        return
    endif
    loop
        exitwhen slot >= WUI_SLOT_KEYS
        set label = WUI_SlotKeyName[pid * WUI_SLOT_KEYS + slot]
        if label == null then
            set label = ""
        endif
        set capture = editing and WUI_SlotCapture[pid] == slot
        call BlzFrameClearAllPoints(WUI_SlotBadge[slot])
        if editing then
            // Edit mode: the key in the middle of the icon, readable.
            call BlzFrameSetPoint(WUI_SlotBadge[slot], FRAMEPOINT_CENTER, WUI_SlotOverlay[slot], FRAMEPOINT_CENTER, 0.00, 0.00)
            call BlzFrameSetSize(WUI_SlotBadge[slot], 0.019, 0.019)
            call BlzFrameSetScale(WUI_SlotBadgeText[slot], 1.00)
            if capture then
                call WUI_ThemeText(WUI_SlotBadgeText[slot], "|cff7ee870?|r")
            elseif label != "" then
                call WUI_ThemeText(WUI_SlotBadgeText[slot], WUI_GOLD + label + "|r")
            else
                call WUI_ThemeText(WUI_SlotBadgeText[slot], WUI_TEXT + WUI_SlotShownKey(pid, slot) + "|r")
            endif
            call BlzFrameSetVisible(WUI_SlotBadge[slot], true)
        else
            // Play: skills show their key through AllyHeroAbilityUI; items
            // keep a small corner badge for a custom key.
            call BlzFrameSetPoint(WUI_SlotBadge[slot], FRAMEPOINT_CENTER, WUI_SlotOverlay[slot], FRAMEPOINT_TOPRIGHT, -0.0035, -0.0035)
            call BlzFrameSetSize(WUI_SlotBadge[slot], 0.0115, 0.0115)
            call BlzFrameSetScale(WUI_SlotBadgeText[slot], 0.62)
            call WUI_ThemeText(WUI_SlotBadgeText[slot], WUI_GOLD + label + "|r")
            call BlzFrameSetVisible(WUI_SlotBadge[slot], slot >= 7 and label != "")
        endif
        call BlzFrameSetVisible(WUI_SlotOverlay[slot], editing or (slot < 7 and WUI_SlotShown[slot] and label != ""))
        call BlzFrameSetVisible(WUI_SlotOverlayEdge[slot], editing)
        if capture then
            call BlzFrameSetAlpha(WUI_SlotOverlayEdge[slot], 255)
        else
            call BlzFrameSetAlpha(WUI_SlotOverlayEdge[slot], 120)
        endif
        set slot = slot + 1
    endloop
    call BlzFrameSetVisible(WUI_HotkeyHint, editing)
    if WUI_HotkeyToggle != null then
        call WUI_SetToggleState(WUI_HotkeyToggle, editing)
    endif
    set label = null
endfunction

private function WUI_CancelPendingCapture takes player p returns nothing
    local integer pid = GetPlayerId(p)
    local integer channel = WUI_CaptureChannel[pid]
    if WUI_CaptureTrigger[pid] != null then
        call DestroyTrigger(WUI_CaptureTrigger[pid])
        set WUI_CaptureTrigger[pid] = null
    endif
    if WUI_SlotCaptureTrigger[pid] != null then
        call DestroyTrigger(WUI_SlotCaptureTrigger[pid])
        set WUI_SlotCaptureTrigger[pid] = null
    endif
    set WUI_CaptureChannel[pid] = -1
    set WUI_SlotCapture[pid] = -1
    set WUI_CoffinCapturing[pid] = false
    if GetLocalPlayer() == p then
        if channel >= 0 and channel < WUI_HOTKEY_CHANNELS then
            call WUI_ThemeText(WUI_HotkeyLabel[channel], WUI_GOLD + WUI_HotkeyName[channel * 16 + pid] + "|r")
        endif
        call WUI_RefreshSlotBadges()
    endif
endfunction

// Synced: the next key press of p becomes the hotkey of `channel` (badge click,
// or a tile of the Hotkeys menu).
function WUI_BeginHotkeyCapture takes player p, integer channel returns nothing
    local integer pid = GetPlayerId(p)
    local integer i = 1
    if channel >= 0 and channel < WUI_HOTKEY_CHANNELS and pid >= 0 and pid < 16 then
        call WUI_CancelPendingCapture(p)
        if WUI_CaptureTrigger[pid] != null then
            call DisableTrigger(WUI_CaptureTrigger[pid])
        endif
        set WUI_CaptureTrigger[pid] = CreateTrigger()
        set WUI_CaptureChannel[pid] = channel
        loop
            exitwhen i > WUI_KeyCount
            call BlzTriggerRegisterPlayerKeyEvent(WUI_CaptureTrigger[pid], p, WUI_KeyCode[i], 0, true)
            call BlzTriggerRegisterPlayerKeyEvent(WUI_CaptureTrigger[pid], p, WUI_KeyCode[i], 1, true)
            call BlzTriggerRegisterPlayerKeyEvent(WUI_CaptureTrigger[pid], p, WUI_KeyCode[i], 4, true)
            call BlzTriggerRegisterPlayerKeyEvent(WUI_CaptureTrigger[pid], p, WUI_KeyCode[i], 5, true)
            set i = i + 1
        endloop
        call BlzTriggerRegisterPlayerKeyEvent(WUI_CaptureTrigger[pid], p, OSKEY_ESCAPE, 0, true)
        call TriggerAddAction(WUI_CaptureTrigger[pid], function WUI_OnCapture)
        if GetLocalPlayer() == p then
            call WUI_ThemeText(WUI_HotkeyLabel[channel], "|cff7ee870?|r")
        endif
        call WUI_Notice(p, 4.00, WUI_GOLD + "Press a key or hold Alt / Shift for a combination. Esc keeps the current one.|r")
    endif
endfunction

private function WUI_OnHotkeyBadge takes nothing returns nothing
    local player p = GetTriggerPlayer()
    local integer channel = 0
    loop
        exitwhen channel >= WUI_HOTKEY_CHANNELS
        if BlzGetTriggerFrame() == WUI_HotkeyButton[channel] then
            exitwhen true
        endif
        set channel = channel + 1
    endloop
    call WUI_BeginHotkeyCapture(p, channel)
    set p = null
    call WUI_ResetClickedButtonFocus()

endfunction

// Read-only accessors for the Hotkeys menu (synced state, safe anywhere).
function WUI_HotkeyNameOf takes integer pid, integer channel returns string
    local string name = WUI_HotkeyName[channel * 16 + pid]
    if name == null then
        return ""
    endif
    return name
endfunction

function WUI_HotkeyCapturing takes integer pid, integer channel returns boolean
    return WUI_CaptureChannel[pid] == channel and channel >= 0
endfunction

// Owner side (synchronous, once): its key trigger, default key, whether key
// release also fires, and the control whose corner shows the key badge.
// Ex: the badge is a child of `parent` (it hides with it) and `onRelease`
// fires once per press on key-up (toggle windows / actions).
// 05.12 v5: hidden parent for keys that are rebound only in Settings (no badge).
// Synced creation (called from WUI_OnReady owners).
function WUI_HiddenHotkeyParent takes nothing returns framehandle
    if WUI_HiddenKeyParent == null then
        set WUI_HiddenKeyParent = BlzCreateFrameByType("FRAME", "WOSHiddenKeyParent", WUI_Root, "", 0)
        call BlzFrameSetSize(WUI_HiddenKeyParent, 0.001, 0.001)
        call BlzFrameSetAbsPoint(WUI_HiddenKeyParent, FRAMEPOINT_CENTER, 0.400, 0.300)
        call BlzFrameSetEnable(WUI_HiddenKeyParent, false)
        call BlzFrameSetVisible(WUI_HiddenKeyParent, false)
    endif
    return WUI_HiddenKeyParent
endfunction

function WUI_RegisterHotkeyEx takes integer channel, trigger keyTrigger, oskeytype defaultKey, string defaultName, boolean bothEdges, framehandle owner, framehandle parent, boolean onRelease returns nothing
    local integer pid = 0
    local framehandle part
    call WUI_InitKeyTable()
    // One filter condition per owner trigger (CLEAR and LOAD share one).
    set pid = 0
    loop
        exitwhen pid >= WUI_HOTKEY_CHANNELS
        exitwhen WUI_HotkeyTrigger[pid] == keyTrigger
        set pid = pid + 1
    endloop
    if pid >= WUI_HOTKEY_CHANNELS and keyTrigger != null then
        call TriggerAddCondition(keyTrigger, Condition(function WUI_HotkeyFilter))
    endif
    set pid = 0
    set WUI_HotkeyDefaultKey[channel] = defaultKey
    set WUI_HotkeyDefaultName[channel] = defaultName
    set WUI_HotkeyDefaultMeta[channel] = WUI_PanelMeta(defaultName)
    set WUI_HotkeyTrigger[channel] = keyTrigger
    set WUI_HotkeyBothEdges[channel] = bothEdges
    set WUI_HotkeyOnRelease[channel] = onRelease
    loop
        exitwhen pid >= 16
        set WUI_HotkeyKey[channel * 16 + pid] = defaultKey
        set WUI_HotkeyName[channel * 16 + pid] = defaultName
        set WUI_HotkeyMeta[channel * 16 + pid] = WUI_HotkeyDefaultMeta[channel]
        set WUI_CaptureChannel[pid] = -1
        call WUI_RegisterKeyFor(channel, Player(pid), defaultKey)
        set pid = pid + 1
    endloop
    if WUI_HotkeyClick == null then
        set WUI_HotkeyClick = CreateTrigger()
        call TriggerAddAction(WUI_HotkeyClick, function WUI_OnHotkeyBadge)
    endif
    // Small key-cap badge over the owner's bottom-right corner.
    if channel == WUI_HOTKEY_SHOP or channel == WUI_HOTKEY_EMOTE or channel == WUI_HOTKEY_PING then
        set parent = WUI_InfoOwner
    endif
    set WUI_HotkeyButton[channel] = BlzCreateFrameByType("BUTTON", "WOSHotkeyBadge", parent, "", channel)
    if channel == WUI_HOTKEY_STATS then
        // Off the Stats icon: a click on the icon must open F2, not rebind.
        call BlzFrameSetPoint(WUI_HotkeyButton[channel], FRAMEPOINT_LEFT, owner, FRAMEPOINT_RIGHT, -0.0040, -0.0070)
    else
        if channel == WUI_HOTKEY_DAMAGE then
            // Inside the right end of the DAMAGE STATS bar, clear of its caption.
            call BlzFrameSetPoint(WUI_HotkeyButton[channel], FRAMEPOINT_RIGHT, owner, FRAMEPOINT_RIGHT, -0.0040, 0.0000)
        elseif channel == WUI_HOTKEY_SHOP then
            // "TAB" is wide: lower and further right, clear of the cart.
            call BlzFrameSetPoint(WUI_HotkeyButton[channel], FRAMEPOINT_BOTTOMRIGHT, owner, FRAMEPOINT_BOTTOMRIGHT, 0.0075, -0.0045)
        else
            call BlzFrameSetPoint(WUI_HotkeyButton[channel], FRAMEPOINT_BOTTOMRIGHT, owner, FRAMEPOINT_BOTTOMRIGHT, 0.0030, -0.0020)
        endif
    endif
    call WUI_SizeHotkeyBadge(channel, defaultName)
    call BlzFrameSetLevel(WUI_HotkeyButton[channel], 30)
    set part = BlzCreateFrameByType("BACKDROP", "WOSHotkeyBadgeBack", WUI_HotkeyButton[channel], "", channel)
    call BlzFrameSetAllPoints(part, WUI_HotkeyButton[channel])
    call WUI_ThemeTexture(part, "UI\\WOS\\keycap.blp", 0, true)
    call BlzFrameSetEnable(part, false)
    set WUI_HotkeyLabel[channel] = BlzCreateFrameByType("TEXT", "WOSHotkeyBadgeText", WUI_HotkeyButton[channel], "", channel)
    call BlzFrameSetAllPoints(WUI_HotkeyLabel[channel], WUI_HotkeyButton[channel])
    call BlzFrameSetTextAlignment(WUI_HotkeyLabel[channel], TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
    call BlzFrameSetScale(WUI_HotkeyLabel[channel], 0.62)

    call WUI_ThemeText(WUI_HotkeyLabel[channel], WUI_GOLD + defaultName + "|r")
    call BlzFrameSetEnable(WUI_HotkeyLabel[channel], false)
    call BlzTriggerRegisterFrameEvent(WUI_HotkeyClick, WUI_HotkeyButton[channel], FRAMEEVENT_CONTROL_CLICK)
    // 05.12: rebinding moved to the Hotkeys menu. The small badge is display
    // only, so it never swallows a click meant for the control under it.
    call BlzFrameSetEnable(WUI_HotkeyButton[channel], false)
    // Controls at the very top of the screen open their tooltip downwards.
    if channel == WUI_HOTKEY_DAMAGE then
        // The DAMAGE STATS bar sits at the left screen edge: open to the right.
        call WUI_TooltipBelow(WUI_HotkeyButton[channel], "|cfff4f8fcHOTKEY|r|nClick, then press a letter, digit or F1-F9 to rebind.")
    elseif channel == WUI_HOTKEY_STATS then
        call WUI_TooltipBelowLeft(WUI_HotkeyButton[channel], "|cfff4f8fcHOTKEY|r|nClick, then press a letter, digit or F1-F9 to rebind.")
    else
        call WUI_Tooltip(WUI_HotkeyButton[channel], "|cfff4f8fcHOTKEY|r|nClick, then press a letter, digit or F1-F9 to rebind.")
    endif
    set part = null
endfunction

function WUI_RegisterHotkey takes integer channel, trigger keyTrigger, oskeytype defaultKey, string defaultName, boolean bothEdges, framehandle owner returns nothing
    call WUI_RegisterHotkeyEx(channel, keyTrigger, defaultKey, defaultName, bothEdges, owner, WUI_Root, false)
endfunction

// Menu / Allies / Log skins mirror the stock buttons' enabled state.
private function WUI_RefreshMenuSkins takes nothing returns nothing
    local integer i = 0
    local boolean enabled
    local framehandle fill
    local framehandle text
    if WUI_MENU_ROW then
        call WUI_RefreshMenuRow()
        return
    endif
    if not WUI_MenuOpen then
        return
    endif
    loop
        exitwhen i >= 3
        if WUI_MenuSkin[i] != null and WUI_System[i] != null then
            // A later BlzHideOriginFrames(true) (pick start) hides them again.
            if not BlzFrameIsVisible(WUI_System[i]) then
                call BlzFrameSetVisible(WUI_System[i], true)
            endif
            set enabled = BlzFrameGetEnable(WUI_System[i])
            set fill = WUI_MenuSkinFill[i]
            set text = WUI_MenuSkinText[i]
            if enabled then
                // Checkpoint 25b: local mouse test (no network events) gives
                // the rows the blue hover of the stock game menu.
                if RAbsBJ(BlzPixelToFrameX(BlzGetMouseScreenPosX()) - WUI_MenuDropX()) <= WUI_MenuButtonWidth() * 0.5 and RAbsBJ(BlzPixelToFrameY(BlzGetMouseScreenPosY()) - WUI_MenuRowY(i)) <= 0.00925 then
                    call WUI_ThemeTexture(fill, "UI\\WOS\\fill-hover-blue.blp", 0, true)
                else
                    call WUI_ThemeTexture(fill, WUI_FILL_NORMAL, 0, true)
                endif
                if i == 0 then
                    call WUI_SetText(text, WUI_TEXT + "Menu  |cfff4f8fc[F10]|r")
                elseif i == 1 then
                    call WUI_SetText(text, WUI_TEXT + "Allies  |cfff4f8fc[F11]|r")
                else
                    call WUI_SetText(text, WUI_TEXT + "Log  |cfff4f8fc[F12]|r")
                endif
            else
                call WUI_ThemeTexture(fill, "UI\\WOS\\fill-disabled.blp", 0, true)
                if i == 0 then
                    call WUI_SetText(text, "|cff6a6e76Menu  [F10]|r")
                elseif i == 1 then
                    call WUI_SetText(text, "|cff6a6e76Allies  [F11]|r")
                else
                    call WUI_SetText(text, "|cff6a6e76Log  [F12]|r")
                endif
            endif
        endif
        set i = i + 1
    endloop
    set fill = null
    set text = null
endfunction



// Local: Game Info dropdown, then Test commands, each flush under the block
// above it (Menu dropdown when open, else the top-right panel).
// Local: the right column under the top-right block (Menu dropdown when open):
// TEST COMMANDS, Game Info, then hero panels. Whatever does not fit above the
// HUD goes into a second column on its left (Game Info always does when the
// test commands are open, so the two stand side by side).

private function WUI_ColumnApply takes integer i returns nothing
    call BlzFrameSetVisible(WUI_ColToggle[i], WUI_ColActive[i] and WUI_TopVisible)
    call WUI_AnimSetVisible(WUI_ColPanel[i], WUI_ColActive[i] and WUI_ColOpen[i] and WUI_TopVisible)
endfunction

// Local: the owner says whether its panel is wanted right now (replaces its
// own BlzFrameSetVisible on the panel); the header toggle collapses it.
function WUI_ColumnShow takes framehandle panel, boolean show returns nothing
    local integer i = LoadInteger(WUI_ColKeys, GetHandleId(panel), 0)
    if i == 0 then
        call BlzFrameSetVisible(panel, show)
        return
    endif
    set WUI_ColActive[i] = show
    call WUI_ColumnApply(i)
    call WUI_LayoutRightColumn()
endfunction

private function WUI_OnColumnToggle takes nothing returns nothing
    local integer i = LoadInteger(WUI_ColKeys, GetHandleId(BlzGetTriggerFrame()), 1)
    if GetLocalPlayer() == GetTriggerPlayer() and i > 0 then
        set WUI_ColOpen[i] = not WUI_ColOpen[i]
        if WUI_ColRemember[i] then
            set WUI_HeroGuideHiddenOf[GetPlayerId(GetTriggerPlayer())] = not WUI_ColOpen[i]
        endif
        call WUI_ColumnApply(i)
        call WUI_LayoutRightColumn()
    endif
    call WUI_ResetClickedButtonFocus()
endfunction

// Synced (Settings window): Common Info shown/hidden exactly like its own header
// toggle, applied at once (collapse + right column re-layout) for that player.
function WUI_SetCommonInfoHidden takes integer pid, boolean hidden returns nothing
    local integer i = 1
    set WUI_HeroGuideHiddenOf[pid] = hidden
    if GetLocalPlayer() == Player(pid) then
        loop
            exitwhen i > WUI_ColCount
            if WUI_ColRemember[i] then
                set WUI_ColOpen[i] = not hidden
                call WUI_ColumnApply(i)
            endif
            set i = i + 1
        endloop
        call WUI_LayoutRightColumn()
    endif
endfunction


private function WUI_RefreshHelpVisibility takes nothing returns nothing
    local integer i = 1
    local boolean visible = WUI_TopVisible and WUI_TestEnabled
    loop
        exitwhen i > WUI_ModalCount
        if WUI_Modal[i] != null and BlzFrameIsVisible(WUI_Modal[i]) then
            set visible = false
        endif
        set i = i + 1
    endloop
    if BlzFrameIsVisible(WUI_TestToggle) != visible or WUI_AnimShown(WUI_TestPanel) != (visible and WUI_TestOpen) then
        call BlzFrameSetVisible(WUI_TestToggle, visible)
        call WUI_LayoutRightColumn()
        call WUI_AnimSetVisible(WUI_TestPanel, visible and WUI_TestOpen)
    endif
endfunction

private function WUI_RefreshViewport takes nothing returns nothing
    local real right
    local integer i = 1
    if WUI_RightDockCount == 0 then
        return
    endif
    set right = WUI_ScreenRight()
    if RAbsBJ(right - WUI_RightViewport) < 0.0001 then
        return
    endif
    set WUI_RightViewport = right
    call WUI_FitMinimap()
    loop
        exitwhen i > WUI_RightDockCount
        call WUI_Place(WUI_RightDockFrame[i], right - WUI_RightDockOffset[i], WUI_RightDockY[i], WUI_RightDockWidth[i], WUI_RightDockHeight[i])
        set i = i + 1
    endloop
    call WUI_LayoutMenuDrop()
    call WUI_LayoutMenuRow()
    call WUI_LayoutRightColumn()
endfunction

// Native UI can hide passive SIMPLEFRAME cells while a hero is paused/casting.
// Restore cached surfaces only; never recreate or move live command buttons.
private function WUI_RestoreEmptyCells takes nothing returns nothing
    local integer slot = 0
    if not WUI_NativeReady or WUI_OriginHidden then
        return
    endif
    if WUI_SimpleRoot != null and not BlzFrameIsVisible(WUI_SimpleRoot) then
        call BlzFrameSetVisible(WUI_SimpleRoot, true)
    endif
    loop
        exitwhen slot >= 7
        if WUI_EmptyAbility[slot] != null and BlzFrameIsVisible(WUI_EmptyAbility[slot]) != WUI_CompactCommands then
            call BlzFrameSetVisible(WUI_EmptyAbility[slot], WUI_CompactCommands)
        endif
        if slot < 6 and WUI_EmptyItem[slot] != null and not BlzFrameIsVisible(WUI_EmptyItem[slot]) then
            call BlzFrameSetVisible(WUI_EmptyItem[slot], true)
        endif
        set slot = slot + 1
    endloop
endfunction

function WUI_RefreshDocks takes nothing returns nothing
    local integer playerId = GetPlayerId(GetLocalPlayer())
    local integer index = 1
    local real meterOffset = 0.00
    local real meterHeight
    local integer buffSlot = 0
    local integer publicSlot = 0
    local real publicY = 0.5145
    local real publicRowExtra = 0.00
    local real publicExtra
    local integer column
    local integer row
    local real x
    local real y
    local real buffY = 0.144
    local boolean covered = WUI_CoverWatch != null and BlzFrameIsVisible(WUI_CoverWatch)
    local integer publicTotal = 0
    local integer heroButton = 0
    local boolean minimapHidden = not WUI_MinimapShown()
    local boolean meterAnchorChanged = minimapHidden != WUI_DockMinimapHidden
    call WUI_RestoreEmptyCells()
    call WUI_ExpireProgress()
    call WUI_RefreshViewport()
    set WUI_DockMinimapHidden = minimapHidden
    call WUI_RefreshHelpVisibility()
    set WUI_DockPlacing = true
    // Checkpoint 24: shared control re-shows stock hero buttons (a stray green
    // HP pip appeared under the team strip); keep the whole hero bar hidden.
    if WUI_HeroBar != null and BlzFrameIsVisible(WUI_HeroBar) then
        call BlzFrameSetVisible(WUI_HeroBar, false)
    endif
    loop
        exitwhen heroButton >= 7
        if WUI_HeroButton[heroButton] != null and BlzFrameIsVisible(WUI_HeroButton[heroButton]) then
            call BlzFrameSetVisible(WUI_HeroButton[heroButton], false)
        endif
        set heroButton = heroButton + 1
    endloop
    call WUI_RefreshMenuSkins()
    if WUI_OrdersOpen then
        set buffY = 0.181
    endif
    if covered != WUI_DocksCovered then
        set WUI_DocksCovered = covered
        if WUI_HeroLayer != null and not WUI_HeroLayerLocked then
            call BlzFrameSetVisible(WUI_HeroLayer, not covered)
        endif
    endif
    // Checkpoint 24: public meters (Kyoraku bankai, Kenjaku prison realm...)
    // hang right under the Train kills tab: one centred, two side by side
    // with their edges meeting under its middle.
    loop
        exitwhen index > WUI_DockCount
        if WUI_DockKind[index] == 2 and WUI_DockFrame[index] != null and BlzFrameIsVisible(WUI_DockFrame[index]) then
            set publicTotal = publicTotal + 1
        endif
        set index = index + 1
    endloop
    set index = 1
    loop
        exitwhen index > WUI_DockCount
        if WUI_DockOwner[index] == playerId or WUI_DockOwner[index] == -1 then
            if covered and WUI_DockFrame[index] != null and BlzFrameIsVisible(WUI_DockFrame[index]) then
                // Park off-screen; the owner's own visibility state is untouched.
                if WUI_DockPlaced[index] then
                    call BlzFrameClearAllPoints(WUI_DockFrame[index])
                    call BlzFrameSetAbsPoint(WUI_DockFrame[index], FRAMEPOINT_CENTER, -0.50, -0.50)
                    if WUI_DockLabel[index] != null then
                        call WUI_Place(WUI_DockLabel[index], -0.50, -0.50, 0.025, 0.010)
                    endif
                    set WUI_DockPlaced[index] = false
                endif
            elseif BlzFrameIsVisible(WUI_DockFrame[index]) then
                if WUI_DockKind[index] == 0 then
                    set meterHeight = WUI_MeterHeight(WUI_DockFrame[index])
                    // 13.12 UI Modern: a strip on the HUD top edge, stacked upwards.
                    // 14.12 feedback 5: at the right end of the HUD (right edge .005
                    // inside the chassis), clear of the unit buff bar and the timed
                    // buffs over the stats / portrait (it covered them at the left).
                    // 15.12: the meter spans the item grid; its right edge is the HUD
                    // panel edge (info folded) or .0045 inside the chassis.
                    set x = WUI_CHASSIS_RIGHT + WUI_HudShift - 0.0045 - WUI_METER_W * 0.50
                    if not WUI_InfoShown() or WUI_HeroGuideHiddenOf[playerId] then
                        set x = WUI_HUD_RIGHT + WUI_HudShift - WUI_METER_W * 0.50
                    endif
                    // 15.12b: bottom edge .002 above the HUD (compact meter).
                    set y = WUI_CHASSIS_TOP + 0.002 + meterOffset + meterHeight * 0.50
                    if meterAnchorChanged then
                        // Snap both directions; repin cached children, not new frames.
                        set WUI_DockPlaced[index] = false
                    endif
                    set meterOffset = meterOffset + meterHeight + 0.005
                elseif WUI_DockKind[index] == 1 then
                    // Timed buffs match the enlarged stock icons. Seven fit
                    // above the portrait; additional buffs wrap one row up.
                    set column = ModuloInteger(buffSlot, 7)
                    set row = (buffSlot - column) / 7
                    // 15.12: as large as the stock buff icons (WUI_GEAR_BUFF_SIZE) and
                    // spaced like the tightened stock bar (1.18 x icon); same left edge
                    // and centre line as before.
                    set x = 0.1658 + WUI_GEAR_BUFF_SIZE * 0.50 + WUI_HudLeft + I2R(column) * WUI_GEAR_BUFF_SIZE * 1.18
                    set y = WUI_CHASSIS_TOP + 0.020 + I2R(row) * WUI_GEAR_BUFF_SIZE * 1.18
                    set buffSlot = buffSlot + 1
                    if not WUI_DockPlaced[index] then
                        call BlzFrameSetSize(WUI_DockFrame[index], WUI_GEAR_BUFF_SIZE, WUI_GEAR_BUFF_SIZE)
                    endif
                else
                    set column = ModuloInteger(publicSlot, 2)
                    set row = (publicSlot - column) / 2
                    if publicTotal - row * 2 == 1 then
                        set x = 0.400
                    else
                        set x = 0.400 - WUI_METER_W * 0.50 + I2R(column) * WUI_METER_W
                    endif
                    set publicExtra = WUI_MeterHeight(WUI_DockFrame[index]) - WUI_METER_H
                    set y = publicY - publicExtra * 0.50
                    set publicRowExtra = RMaxBJ(publicRowExtra, publicExtra)
                    if column == 1 then
                        set publicY = publicY - WUI_METER_H - 0.002 - publicRowExtra
                        set publicRowExtra = 0.00
                    endif
                    set publicSlot = publicSlot + 1
                endif
                if not WUI_DockPlaced[index] then
                    set WUI_DockX[index] = x
                    set WUI_DockY[index] = y
                else
                    set x = WUI_DockX[index] + (x - WUI_DockX[index]) * 0.60
                    set y = WUI_DockY[index] + (y - WUI_DockY[index]) * 0.60
                endif
                if RAbsBJ(x - WUI_DockX[index]) > 0.0001 or RAbsBJ(y - WUI_DockY[index]) > 0.0001 or not WUI_DockPlaced[index] then
                    // Checkpoint 27e: pieces are re-pinned only when the panel
                    // appears or moves (no periodic re-layout).
                    if WUI_DockKind[index] == 0 and not WUI_DockPlaced[index] then
                        call WUI_RepinMeter(WUI_DockFrame[index])
                    endif
                    call BlzFrameClearAllPoints(WUI_DockFrame[index])
                    call BlzFrameSetAbsPoint(WUI_DockFrame[index], FRAMEPOINT_CENTER, x, y)
                    set WUI_DockX[index] = x
                    set WUI_DockY[index] = y
                    if WUI_DockLabel[index] != null then
                        call WUI_Place(WUI_DockLabel[index], x, y - 0.0038, 0.025, 0.010)
                        call BlzFrameSetScale(WUI_DockLabel[index], 0.66)
                    endif
                endif
                set WUI_DockPlaced[index] = true
            else
                set WUI_DockPlaced[index] = false
            endif
        endif
        set index = index + 1
    endloop
    set WUI_DockPlacing = false
endfunction


function WUI_SetButtonText takes framehandle control, string value returns nothing
    call WUI_SetText(LoadFrameHandle(WUI_ButtonStyle, GetHandleId(control), 1), value)
endfunction

function WUI_SetButtonCaption takes framehandle control, string caption returns nothing
    call WUI_ThemeText(LoadFrameHandle(WUI_ButtonStyle, GetHandleId(control), 1), WUI_TEXT + caption + "|r")
endfunction

function WUI_SetButtonTextScale takes framehandle control, real scale returns nothing
    call BlzFrameSetScale(LoadFrameHandle(WUI_ButtonStyle, GetHandleId(control), 1), scale)
endfunction

// 03.12: caption frame of a WUI_TextButton (shop filter chips re-anchor it).
function WUI_ButtonText takes framehandle control returns framehandle
    return LoadFrameHandle(WUI_ButtonStyle, GetHandleId(control), 1)
endfunction

function WUI_SetValue takes framehandle frame, real value returns nothing
    local integer key = GetHandleId(frame)
    local real maximum
    if HaveSavedReal(WUI_Fills, key, 0) then
        set maximum = LoadReal(WUI_Fills, key, 0)
        set value = RMaxBJ(0.00, RMinBJ(maximum, value))
        if LoadReal(WUI_Fills, key, 3) != value then
            call BlzFrameSetSize(frame, LoadReal(WUI_Fills, key, 1) * value / RMaxBJ(0.01, maximum), LoadReal(WUI_Fills, key, 2))
            call SaveReal(WUI_Fills, key, 3, value)
        endif
    elseif BlzFrameGetValue(frame) != value then
        call WUI_FrameSetValue(frame, value)
    endif
endfunction

// Local: change a WUI_CreateFill bar's full width; the next WUI_SetValue resizes it.
function WUI_SetFillWidth takes framehandle frame, real width returns nothing
    local integer key = GetHandleId(frame)
    if HaveSavedReal(WUI_Fills, key, 0) and LoadReal(WUI_Fills, key, 1) != width then
        call SaveReal(WUI_Fills, key, 1, width)
        call SaveReal(WUI_Fills, key, 3, -1.00)
    endif
endfunction

// For new heroes: one synchronous add, then update/show from the existing owner.
// Legacy meters attach to the same dock without replacing their frame references.
struct WOSHeroMeter
    framehandle panel
    framehandle back
    framehandle bar
    framehandle icon
    framehandle title
    framehandle value
    integer owner

    static method add takes integer playerId, string key, string iconPath, string caption, real maximum returns thistype
        local thistype this = thistype.allocate()
        set owner = playerId
        set panel = WUI_Window("WOSHeroMeter", WUI_GetRoot(), 0, 0)
        set back = BlzCreateFrameByType("BACKDROP", "WOSMeterBack", panel, "", 0)
        set bar = WUI_CreateFill("WOSMeterFill", panel, WUI_METER_BAR_W, 0.007, maximum, "UI\\WOS\\meter.blp")
        set icon = BlzCreateFrameByType("BACKDROP", "WOSMeterIcon", panel, "", 0)
        set title = BlzCreateFrameByType("TEXT", "WOSMeterTitle", panel, "", 0)
        set value = BlzCreateFrameByType("TEXT", "WOSMeterValue", panel, "", 0)
        call WUI_ThemeTexture(icon, iconPath, 0, true)
        call WUI_ThemeText(title, WUI_GOLD + caption + "|r")
        call WUI_HeroMeter(panel, back, bar, icon, title, value)
        call WUI_MeterFitTitle(panel, caption)
        call BlzFrameSetVisible(panel, false)
        call WUI_RegisterMeter(panel, owner, key)
        return this
    endmethod

    method update takes real amount, string caption returns nothing
        call WUI_SetValue(bar, amount)
        call WUI_SetText(value, WUI_TEXT + caption + "|r")
    endmethod

    method show takes boolean visible returns nothing
        if GetPlayerId(GetLocalPlayer()) == owner then
            call BlzFrameSetVisible(panel, visible)
        endif
        call WUI_RefreshDocks()
    endmethod

    method onDestroy takes nothing returns nothing
        local integer index = 1
        loop
            exitwhen index > WUI_DockCount
            if WUI_DockFrame[index] == panel then
                set WUI_DockFrame[index] = null
                set WUI_DockLabel[index] = null
                set WUI_DockOwner[index] = -2
            endif
            set index = index + 1
        endloop
        call FlushChildHashtable(WUI_Fills, GetHandleId(bar))
        call WUI_ThemeDestroy(panel)
        set panel = null
        set back = null
        set bar = null
        set icon = null
        set title = null
        set value = null
    endmethod
endstruct

// Portrait X uses the full viewport 0..0.8, unlike normal centred 4:3 frames.
// Reassert after selection/engine layout changes; reuse the HUD tick, no timer.
function WUI_PinNativePortrait takes nothing returns nothing
    local integer width = BlzGetLocalClientWidth()
    local integer height = BlzGetLocalClientHeight()
    local real factor
    local real left
    local real bottom
    if WUI_Portrait == null or WUI_PortraitOwner == null or WUI_PortraitSlot < 0 or width <= 0 or height <= 0 then
        return
    endif
    set factor = 4.00 * I2R(height) / (3.00 * I2R(width))
    if WUI_ShiftGroup[WUI_PortraitSlot] == 1 then
        set left = WUI_ShiftBaseX[WUI_PortraitSlot] + WUI_HudLeft - WUI_ShiftBaseW[WUI_PortraitSlot] * 0.50
    else
        // 14.12: portrait right of the stats plate moves with the right HUD part.
        set left = WUI_ShiftBaseX[WUI_PortraitSlot] + WUI_HudShift - WUI_ShiftBaseW[WUI_PortraitSlot] * 0.50
    endif
    // Raised 3.5% of its height: hero art sat on the frame's bottom edge.
    set bottom = WUI_HudY(WUI_ShiftBaseY[WUI_PortraitSlot]) - WUI_ShiftBaseH[WUI_PortraitSlot] * 0.465
    call BlzEnableUIAutoPosition(false)
    call BlzFrameSetParent(WUI_Portrait, WUI_PortraitOwner)
    call BlzFrameClearAllPoints(WUI_Portrait)
    call BlzFrameSetScale(WUI_Portrait, 1.00)
    call BlzFrameSetAbsPoint(WUI_Portrait, FRAMEPOINT_BOTTOMLEFT, 0.40 + (left - 0.40) * factor, bottom)
    call BlzFrameSetAbsPoint(WUI_Portrait, FRAMEPOINT_TOPRIGHT, 0.40 + (left + WUI_ShiftBaseW[WUI_PortraitSlot] - 0.40) * factor, bottom + WUI_ShiftBaseH[WUI_PortraitSlot])
    call BlzFrameSetEnable(WUI_Portrait, true)
endfunction

// The engine keeps the selected unit's animated portrait up to date.
// ORIGIN_FRAME_PORTRAIT is reserved during the synchronous controls bootstrap.
function WUI_BindNativePortrait takes framehandle parent returns framehandle
    // Keep engine portrait input: unit-target spells resolve the selected unit.
    // Only passive decorations may cover this surface.
    if WUI_InvisBacking == null then
        // A separate dark translucent strip keeps the label pixels crisp.
        set WUI_InvisBacking = BlzCreateFrameByType("BACKDROP", "WOSInvisBacking", parent, "", 0)
        call WUI_ThemeTexture(WUI_InvisBacking, "UI\\WOS\\bar-back.blp", 0, true)
        call WUI_Pin(WUI_InvisBacking, parent, 0.00, -0.0175, 0.049, 0.013)
        call BlzFrameSetVertexColor(WUI_InvisBacking, BlzConvertColor(115, 0, 0, 0))
        call BlzFrameSetLevel(WUI_InvisBacking, 19)
        call BlzFrameSetEnable(WUI_InvisBacking, false)
        call BlzFrameSetVisible(WUI_InvisBacking, false)
        set WUI_InvisLabel = BlzCreateFrameByType("BACKDROP", "WOSInvisLabel", parent, "", 0)
        call WUI_ThemeTexture(WUI_InvisLabel, "UI\\WOS\\invis-label.blp", 0, true)
        call WUI_Pin(WUI_InvisLabel, parent, 0.00, -0.0175, 0.049, 0.013)
        call BlzFrameSetLevel(WUI_InvisLabel, 20)
        call BlzFrameSetEnable(WUI_InvisLabel, false)
        call BlzFrameSetVisible(WUI_InvisLabel, false)
    endif
    if WUI_SilenceLabel == null then
        // Transparent lettering is centered over the native portrait; INVIS stays below.
        set WUI_SilenceLabel = BlzCreateFrameByType("BACKDROP", "WOSSilenceLabel", parent, "", 0)
        call WUI_ThemeTexture(WUI_SilenceLabel, "UI\\WOS\\silence-label.blp", 0, true)
        call WUI_Pin(WUI_SilenceLabel, parent, 0.00, 0.0018, 0.059, 0.016)
        call BlzFrameSetLevel(WUI_SilenceLabel, 20)
        call BlzFrameSetEnable(WUI_SilenceLabel, false)
        call BlzFrameSetVisible(WUI_SilenceLabel, false)
    endif
    if WUI_Portrait != null then
        set WUI_PortraitOwner = parent
        set WUI_PortraitSlot = LoadInteger(WUI_ShiftTable, GetHandleId(parent), 0) - 1
        call BlzFrameSetLevel(parent, 10)
        call WUI_PinNativePortrait()
    endif
    return WUI_Portrait
endfunction

function WUI_ShowNativePortrait takes boolean visible returns nothing
    set WUI_PortraitShown = visible
    if visible then
        call WUI_PinNativePortrait()
    endif
    call WUI_Show(WUI_Portrait, visible)
    call WUI_Show(WUI_InvisLabel, visible and WUI_InvisPortrait)
    call WUI_Show(WUI_InvisBacking, visible and WUI_InvisPortrait)
    call WUI_Show(WUI_SilenceLabel, visible and WUI_SilencePortrait)
endfunction

// Presence is authoritative for the granted permanent invisibility abilities.
// Object data: A03W (Erza water), A0HZ (Evolved Cup of Tea), Apiv (Toji R).
function WUI_UnitHasInvisibility takes unit u returns boolean
    return u != null and (GetUnitAbilityLevel(u, 'Apiv') > 0 or GetUnitAbilityLevel(u, 'A03W') > 0 or GetUnitAbilityLevel(u, 'A0HZ') > 0 or GetUnitAbilityLevel(u, 'Binv') > 0 or GetUnitAbilityLevel(u, 'BOwk') > 0 or IsUnitInvisible(u, GetOwningPlayer(u)))
endfunction

// SilenceUnit delivers BNsi; watch the native buff so expiry/dispels restore UI together.
function WUI_UnitSilenced takes unit u returns boolean
    return u != null and GetUnitAbilityLevel(u, 'BNsi') > 0
endfunction

function WUI_SetPortraitSilenced takes boolean silenced returns nothing
    set WUI_SilencePortrait = silenced
    call WUI_Show(WUI_SilenceLabel, silenced and WUI_Portrait != null and BlzFrameIsVisible(WUI_Portrait))
endfunction

// Selected-unit presentation; grant/removal restores the portrait on the next HUD tick.
function WUI_SetPortraitInvisible takes boolean invisible returns nothing
    if WUI_InvisPortrait != invisible then
        set WUI_InvisPortrait = invisible
        if invisible then
            call BlzFrameSetAlpha(WUI_Portrait, 85)
        else
            call BlzFrameSetAlpha(WUI_Portrait, 255)
        endif
    endif
    call WUI_Show(WUI_InvisLabel, invisible and WUI_Portrait != null and BlzFrameIsVisible(WUI_Portrait))
    call WUI_Show(WUI_InvisBacking, invisible and WUI_Portrait != null and BlzFrameIsVisible(WUI_Portrait))
endfunction

function WUI_ShowNativeBuffs takes boolean visible returns nothing
    call WUI_Show(WUI_Buffs, visible)
endfunction


function WUI_StyleButton takes framehandle control returns nothing
    // These five children are backdrops/highlight, never the native text string.
    if control == null then
        return
    endif
    if BlzFrameGetChildrenCount(control) < 5 then
        return
    endif
    call WUI_ThemeTexture(BlzFrameGetChild(control, 0), "UI\\WOS\\button.blp", 0, true)
    call WUI_ThemeTexture(BlzFrameGetChild(control, 1), "UI\\WOS\\pressed.blp", 0, true)
    call WUI_ThemeTexture(BlzFrameGetChild(control, 2), "UI\\WOS\\disabled.blp", 0, true)
    call WUI_ThemeTexture(BlzFrameGetChild(control, 3), "UI\\WOS\\disabled.blp", 0, true)
    call BlzFrameSetAlpha(BlzFrameGetChild(control, 4), 110)
endfunction

function WUI_HideNativeDeadZone takes nothing returns nothing
    if WUI_DeadZone != null then
        call BlzFrameSetVisible(WUI_DeadZone, false)
    endif
endfunction

function WUI_CommandSlot takes integer slot returns integer
    if slot < 4 then
        return slot + 8
    elseif slot == 4 then
        return 7
    endif
    return slot
endfunction

// All seven hero abilities share one row; F/G continue to the right of QWERT.
function WUI_AbilityY takes integer slot returns real
    return WUI_HUD_Y
endfunction

function WUI_AbilityX takes integer slot returns real
    return WUI_COMMAND_X + WUI_HudShift + I2R(slot) * WUI_COMMAND_STEP
endfunction

// The stock cooldown sprite keeps its own engine anchor; when the button is
// re-scaled/re-placed (new ability, morph, swap) it could detach and grow in the
// middle of the screen. Pin it to the button centre. An explicit child scale is
// absolute (not multiplied by the button's), so it gets the button's icon size.
private function WUI_PinCommandCooldown takes integer i returns nothing
    local real size = WUI_ICON_SIZE
    if WUI_Command[i] != null and WUI_CommandCD[i] != null then
        call BlzFrameClearAllPoints(WUI_CommandCD[i])
        // Models ignore frame size; Tasyen: scale = button width / 0.039.
        call BlzFrameSetAllPoints(WUI_CommandCD[i], WUI_Command[i])
        call BlzFrameSetScale(WUI_CommandCD[i], size / 0.039)
    endif
endfunction

function WUI_LayoutCommands takes boolean compact returns nothing
    local integer i = 0
    local integer slot
    local real y
    // Checkpoint 27d: native buttons are re-placed here; forget the cache.
    set WUI_NativeSlotState[0] = 0
    set WUI_NativeSlotState[1] = 0
    set WUI_NativeSlotState[2] = 0
    set WUI_NativeSlotState[3] = 0
    set WUI_NativeSlotState[4] = 0
    set WUI_NativeSlotState[5] = 0
    set WUI_NativeSlotState[6] = 0
    set WUI_CompactCommands = compact
    loop
        exitwhen i >= 7
        if WUI_EmptyAbility[i] != null then
            call BlzFrameSetVisible(WUI_EmptyAbility[i], compact)
        endif
        set i = i + 1
    endloop
    set i = 0
    loop
        exitwhen i >= 12
        if compact and i < 5 and not WUI_OrdersOpen then
            call WUI_PlaceNativeButton(WUI_Command[i], -0.20, -0.20, WUI_ICON_SIZE)
        elseif compact and i < 5 then
            // Orders drawer: a single row directly above the chassis tab.
            call WUI_PlaceNativeButton(WUI_Command[i], WUI_AbilityX(i), 0.137, WUI_ICON_SIZE)
        elseif not compact and i < 5 and not WUI_OrdersOpen then
            // Stock orders (move/stop/hold/attack/patrol) stay hidden for units too;
            // the orders drawer still opens them.
            call WUI_PlaceNativeButton(WUI_Command[i], -0.20, -0.20, WUI_ICON_SIZE)
        elseif not compact and i < 5 then
            call WUI_PlaceNativeButton(WUI_Command[i], WUI_AbilityX(i), 0.137, WUI_ICON_SIZE)
        elseif not compact then
            // Ordinary units, shop and learn cards keep the other 7 slots.
            set y = 0.015
            if i < 6 then
                set y = 0.047
            endif
            // Both rows remain below MP; alternative cards cannot cover vitals.
            call WUI_PlaceNativeButton(WUI_Command[i], WUI_AbilityX(ModuloInteger(i, 6)), y, WUI_ICON_SIZE)
        endif
        set i = i + 1
    endloop
    if compact then
        set slot = 0
        loop
            exitwhen slot >= 7
            call WUI_PlaceNativeButton(WUI_Command[WUI_CommandSlot(slot)], WUI_AbilityX(slot), WUI_AbilityY(slot), WUI_ICON_SIZE)
            set slot = slot + 1
        endloop
    endif
    set i = 0
    loop
        exitwhen i >= 12
        call WUI_PinCommandCooldown(i)
        set i = i + 1
    endloop
endfunction



// Local: open/close the dropdown (stock buttons, skins, surface, rails and
// the "active" look of the Menu icon move together).
// Synced call; only the given player's client changes its frames.
function WUI_ShowNativeMenu takes player p returns nothing
    if WUI_SystemBar != null and GetLocalPlayer() == p then
        call BlzFrameSetVisible(WUI_SystemBar, true)
    endif
    if WUI_System[0] != null and GetLocalPlayer() == p then
        call BlzFrameSetVisible(WUI_System[0], true)
    endif
endfunction

private function WUI_SetMenuDrop takes boolean open returns nothing
    local integer i = 0
    set WUI_MenuOpen = open
    if open and WUI_SystemBar != null then
        call BlzFrameSetVisible(WUI_SystemBar, true)
    endif
    loop
        exitwhen i >= 3
        if open then
            // Hero pick / draft hide the origin frames (stock menu buttons
            // included); the dropdown must still work there (leave the lobby).
            call BlzFrameSetVisible(WUI_System[i], true)
        elseif WUI_MENU_ROW then
            // 09.12b: the row's click targets stay under their skins.
            call WUI_Place(WUI_System[i], WUI_MenuRowX(i), WUI_MenuRowCenterY, WUI_MenuRowItemW, WUI_MenuRowHeight)
        else
            call WUI_Place(WUI_System[i], -0.20, -0.20, 0.110, 0.021)
        endif
        if WUI_MenuSkin[i] != null then
            call BlzFrameSetVisible(WUI_MenuSkin[i], open)
        endif
        if WUI_MenuSkinF[i] != null then
            call BlzFrameSetVisible(WUI_MenuSkinF[i], open and WUI_OriginHidden)
        endif
        set i = i + 1
    endloop
    if WUI_MenuDrop != null then
        call BlzFrameSetVisible(WUI_MenuDrop, open)
    endif
    if WUI_MenuDropMetal != null then
        call BlzFrameSetVisible(WUI_MenuDropMetal, open)
    endif
    if WUI_MenuActive != null then
        call BlzFrameSetVisible(WUI_MenuActive, open and WUI_TopVisible)
    endif
    call WUI_LayoutMenuDrop()
    call WUI_LayoutRightColumn()
    call WUI_RefreshMenuState()
endfunction

private function WUI_ControlClick takes nothing returns nothing
    local integer i = 0
    if GetLocalPlayer() == GetTriggerPlayer() then
        if BlzGetTriggerFrame() == WUI_Menu then
            if BlzGetTriggerFrameEvent() == FRAMEEVENT_MOUSE_ENTER then
                set WUI_MenuHovered = true
                call WUI_RefreshMenuState()
            elseif BlzGetTriggerFrameEvent() == FRAMEEVENT_MOUSE_LEAVE then
                set WUI_MenuHovered = false
                call WUI_RefreshMenuState()
            else
                call WUI_SetMenuDrop(not WUI_MenuOpen)

                call WUI_RefreshMenuState()
            endif
        else
            set WUI_OrdersOpen = not WUI_OrdersOpen
            call WUI_LayoutCommands(WUI_CompactCommands)
        endif
    endif
    call WUI_ResetClickedButtonFocus()
endfunction

// The cooldown sprite of a native command/item button. The Tas charge boxes
// (TasBox.j context 0-11, Ice Coffin badges 40-45) are SetAllPoints children
// of the same buttons and also 0.039 wide: caching one as the "cooldown" gave
// it the cooldown scale and alpha 0, so the counters vanished on all heroes.
private function WUI_FindNativeCooldown takes framehandle owner returns framehandle
    local integer i = 0
    local integer count = 0
    local integer ctx
    local framehandle child
    local boolean box
    set count = BlzFrameGetChildrenCount(owner)
    loop
        exitwhen i >= count
        set child = BlzFrameGetChild(owner, i)
        if child != null and BlzFrameGetWidth(child) >= 0.020 then
            set box = false
            set ctx = 0
            loop
                exitwhen ctx > 45 or box
                if ctx < 12 or ctx >= 40 then
                    set box = child == BlzGetFrameByName("TasAbilityChargeBox", ctx)
                endif
                set ctx = ctx + 1
            endloop
            set ctx = 1
            loop
                exitwhen ctx > WUI_ChargeBoxCount or box
                set box = child == WUI_ChargeBox[ctx]
                set ctx = ctx + 1
            endloop
            if not box then
                return child
            endif
        endif
        set i = i + 1
    endloop
    return null
endfunction

// Synchronous: TasBox / Ice Coffin register each box they create on a native
// button. A box cached earlier as a "cooldown" is released and made visible.
function WUI_RegisterChargeBox takes framehandle box returns nothing
    local integer i = 0
    if box == null then
        return
    endif
    set WUI_ChargeBoxCount = WUI_ChargeBoxCount + 1
    set WUI_ChargeBox[WUI_ChargeBoxCount] = box
    loop
        exitwhen i >= 12
        if WUI_CommandCD[i] == box then
            set WUI_CommandCD[i] = null
        endif
        if i < 6 and WUI_ItemCD[i] == box then
            set WUI_ItemCD[i] = null
        endif
        set i = i + 1
    endloop
    call BlzFrameSetScale(box, 1.00)
    call BlzFrameSetAlpha(box, 255)
endfunction

private function WUI_CacheNativeSlots takes nothing returns nothing
    local integer i = 0
    local framehandle child
    loop
        exitwhen i >= 12
        set WUI_Command[i] = BlzGetFrameByName("CommandButton_" + I2S(i), 0)
        if WUI_Command[i] == null then
            set WUI_Command[i] = BlzGetOriginFrame(ORIGIN_FRAME_COMMAND_BUTTON, i)
        endif
        // 2026-11-03: off for command buttons - the Tas boxes vanished on every
        // hero. The shared model now uses the actual HUD slot dimensions.
        if WUI_PIN_NATIVE_COOLDOWN and WUI_CommandCD[i] == null and WUI_Command[i] != null then
            // Charge labels are smaller; only the full-size model is the cooldown.
            set child = WUI_FindNativeCooldown(WUI_Command[i])
            if child != null then
                set WUI_CommandCD[i] = child
                call WUI_PinCommandCooldown(i)
            endif
        endif
        set i = i + 1
    endloop
    set child = null
    set i = 0
    loop
        exitwhen i >= 6
        set WUI_Item[i] = BlzGetFrameByName("InventoryButton_" + I2S(i), 0)
        if WUI_Item[i] == null then
            set WUI_Item[i] = BlzGetOriginFrame(ORIGIN_FRAME_ITEM_BUTTON, i)
        endif
        if WUI_PIN_NATIVE_COOLDOWN and WUI_ItemCD[i] == null and WUI_Item[i] != null then
            set child = WUI_FindNativeCooldown(WUI_Item[i])
            if child != null then
                set WUI_ItemCD[i] = child
                call WUI_PlaceNativeItem(WUI_Item[i], WUI_ItemX(i), WUI_ItemY(i), WUI_ITEM_SIZE)
            endif
        endif
        set i = i + 1
    endloop
    set child = null
endfunction

// Local, presentation only: compact column above the ability row.
private function WUI_PinNativeTooltip takes nothing returns nothing
    if WUI_NativeTooltip == null or not BlzFrameIsVisible(WUI_NativeTooltip) then
        return
    endif
    call BlzFrameClearAllPoints(WUI_NativeTooltip)
    call BlzFrameSetAbsPoint(WUI_NativeTooltip, FRAMEPOINT_BOTTOMLEFT, 0.296, 0.150)
    call BlzFrameSetAbsPoint(WUI_NativeTooltip, FRAMEPOINT_BOTTOMRIGHT, 0.598, 0.150)
endfunction

private function WUI_ParkNamed takes string name returns nothing
    local framehandle f = BlzGetFrameByName(name, 0)
    // (unused since checkpoint 25c - never touch SimpleFontStrings)
    set f = null
endfunction

// ResourceBarFrame children 0..3 are the gold/lumber/upkeep/food mouse
// listeners (Tasyen's Access Frames by Child table), not its SimpleFontStrings
// or textures. Cache only these four during the synced, deferred bootstrap.
// Never walk the remaining children: the engine-owned FPS line must survive.
private function WUI_CacheResourceMouse takes nothing returns nothing
    local integer i = 0
    local integer count = 0
    if WUI_Resource != null then
        set count = BlzFrameGetChildrenCount(WUI_Resource)
    endif
    loop
        exitwhen i >= 4
        set WUI_ResourceMouse[i] = null
        if i < count then
            set WUI_ResourceMouse[i] = BlzFrameGetChild(WUI_Resource, i)
        endif
        set i = i + 1
    endloop
endfunction

// Keep the bar visible for /fps /ping /apm and preserve its measured offset.
// Transparent resource icons still have active hover listeners; disabling
// their SIMPLEFRAME parent does not remove those listeners. Hide the cached
// mouse frames only, including after the engine restores origin frames.
// Never hide/alpha/re-anchor resource SimpleFontStrings or unknown children:
// those operations were combined in the loading-crash regression (25b/25c).
function WUI_ParkResourceBar takes nothing returns nothing
    local integer i = 0
    if WUI_Resource == null then
        return
    endif
    call BlzFrameSetVisible(WUI_Resource, true)
    call BlzFrameClearAllPoints(WUI_Resource)
    // Offset from the parent bar to the end of its Ping/FPS child.
    call BlzFrameSetAbsPoint(WUI_Resource, FRAMEPOINT_TOPRIGHT, WUI_FPS_X + 0.44, WUI_FPS_Y + 0.03)
    loop
        exitwhen i >= 4
        if WUI_ResourceMouse[i] != null then
            call BlzFrameSetVisible(WUI_ResourceMouse[i], false)
        endif
        set i = i + 1
    endloop
endfunction

// Local: the engine writes the numbers only when a value changes; clear them
// again (SimpleFontString: text only, never visibility or alpha).
function WUI_BlankResourceTexts takes nothing returns nothing
    local integer i = 0
    loop
        exitwhen i >= 4
        if WUI_ResourceText[i] != null and BlzFrameGetText(WUI_ResourceText[i]) != "" then
            call WUI_ThemeText(WUI_ResourceText[i], "")
        endif
        set i = i + 1
    endloop
endfunction

// Local-safe: only re-places already cached handles.
function WUI_PlaceGroupButtons takes nothing returns nothing
    local integer i = 0
    local real x = WUI_COMMAND_X + WUI_HudShift - WUI_ICON_SIZE * 0.50
    loop
        exitwhen i >= WUI_GroupButtonCount
        call BlzFrameClearAllPoints(WUI_GroupButton[i])
        call BlzFrameSetAbsPoint(WUI_GroupButton[i], FRAMEPOINT_BOTTOMLEFT, x + I2R(i) * WUI_GROUP_STEP, WUI_GROUP_Y)
        call BlzFrameSetSize(WUI_GroupButton[i], WUI_GROUP_SIZE, WUI_GROUP_SIZE)
        set i = i + 1
    endloop
endfunction

// Synced only (native install, UNITSTAT_Update): GetChild must never run in a local block.
function WUI_CacheGroupButtons takes nothing returns nothing
    local framehandle panel
    local framehandle box
    local integer i = 0
    if WUI_GroupButtonCount > 0 or WUI_NativeDetailParent == null or BlzFrameGetChildrenCount(WUI_NativeDetailParent) < 5 then
        return
    endif
    set panel = BlzFrameGetChild(WUI_NativeDetailParent, 4)
    if BlzFrameGetChildrenCount(panel) == 1 then
        set box = BlzFrameGetChild(panel, 0)
        if BlzFrameGetChildrenCount(box) == 12 then
            loop
                exitwhen i >= 12
                set WUI_GroupButton[i] = BlzFrameGetChild(box, i)
                set i = i + 1
            endloop
            set WUI_GroupButtonCount = 12
            call WUI_PlaceGroupButtons()
        endif
    endif
    set panel = null
    set box = null
endfunction

// Cached frames only (looked up synchronously in WUI_InstallNativeLayout).
private function WUI_PlaceItemInfo takes nothing returns nothing
    if WUI_ItemInfoName != null then
        call BlzFrameClearAllPoints(WUI_ItemInfoName)
        call BlzFrameSetAbsPoint(WUI_ItemInfoName, FRAMEPOINT_TOP, WUI_ITEM_INFO_X + WUI_HudShift, WUI_CHASSIS_TOP - 0.004)
    endif
    if WUI_ItemInfoText != null then
        call BlzFrameClearAllPoints(WUI_ItemInfoText)
        call BlzFrameSetAbsPoint(WUI_ItemInfoText, FRAMEPOINT_TOP, WUI_ITEM_INFO_X + WUI_HudShift, WUI_CHASSIS_TOP - 0.020)
        call BlzFrameSetSize(WUI_ItemInfoText, WUI_ITEM_INFO_W, 0.0)
    endif
endfunction

function WUI_InstallNativeLayout takes nothing returns nothing
    local integer i = 0
    local framehandle detail = BlzGetFrameByName("SimpleInfoPanelUnitDetail", 0)
    local framehandle cover = BlzGetFrameByName("SimpleInventoryCover", 0)
    local framehandle minimap = BlzGetOriginFrame(ORIGIN_FRAME_MINIMAP, 0)
    local framehandle label = BlzGetFrameByName("InventoryText", 0)
    local framehandle systemBar = BlzGetFrameByName("UpperButtonBarFrame", 0)
    if WUI_NativeReady or WUI_SimpleRoot == null then
        set detail = null
        set cover = null
        set minimap = null
        return
    endif
    set WUI_CommandBar = BlzGetFrameByName("CommandBarFrame", 0)
    if detail != null then
        set WUI_NativeDetailParent = BlzFrameGetParent(detail)
    endif
    // Reforged 2+ puts the whole stock lower UI under ConsoleBottomBar.
    // Never infer/reparent a container from one command/item slot: those may
    // not exist before selection, or its immediate parent may be a wrapper.
    if WUI_CommandBar == null or WUI_NativeDetailParent == null then
        set detail = null
        set cover = null
        set minimap = null
        return
    endif
    call WUI_CacheNativeSlots()
    call WUI_CacheGroupButtons()
    // Do not move a SIMPLEFRAME into the normal FRAME hierarchy.
    call BlzFrameSetParent(WUI_CommandBar, WUI_SimpleRoot)
    call BlzFrameSetParent(WUI_NativeDetailParent, WUI_SimpleRoot)
    call BlzFrameSetLevel(WUI_CommandBar, 2)
    call BlzFrameSetLevel(WUI_NativeDetailParent, 2)
    if systemBar != null then
        call BlzFrameSetParent(systemBar, WUI_SimpleRoot)
    endif
    if WUI_NativeTooltip != null then
        call BlzFrameSetParent(WUI_NativeTooltip, WUI_SimpleRoot)
        call BlzFrameClearAllPoints(WUI_NativeTooltip)
        // Compact column over the ability row: both bottom corners fix the
        // width (0.236), so long descriptions wrap instead of spanning the HUD.
        // Checkpoint 25: ONE anchor (the engine's own bottom-right) plus a
        // fixed width: nothing to stretch and no per-frame re-pinning, so
        // tooltips no longer jump from the old spot to the new one.
        call BlzFrameSetAbsPoint(WUI_NativeTooltip, FRAMEPOINT_BOTTOMRIGHT, WUI_CHASSIS_RIGHT + WUI_HudShift - 0.004, WUI_CHASSIS_TOP + WUI_NATIVE_TIP_LIFT)
        call BlzFrameSetSize(WUI_NativeTooltip, WUI_NATIVE_TIP_WIDTH, 0.050)
    endif
    set WUI_HiddenDetails = BlzCreateFrameByType("SIMPLEFRAME", "WOSHiddenNativeDetails", WUI_SimpleRoot, "", 0)
    call BlzFrameSetVisible(WUI_HiddenDetails, false)
    if detail != null then
        // Keep real status icons/tooltips when the large unit detail panel is hidden.
        if WUI_Buffs != null then
            call BlzFrameSetParent(WUI_Buffs, WUI_SimpleRoot)
            // Stock buffs sit above the chassis, right of seven gear-buff slots.
            // A SIMPLEFRAME's scale multiplies its absolute point too, so the
            // point is divided by the scale (1.5 without it sent them flying).
            call BlzFrameSetScale(WUI_Buffs, WUI_BUFF_SCALE)
            call WUI_PlaceBuffBar()
            call WUI_TightenBuffBar()
        endif
        call BlzFrameSetParent(detail, WUI_HiddenDetails)
    endif
    if cover != null then
        call BlzFrameSetAlpha(cover, 0)
    endif
    if label != null then
        call WUI_ThemeText(label, "")
    endif
    call BlzEnableUIAutoPosition(false)
    if minimap != null then
        set WUI_MinimapNative = minimap
        call WUI_FitMinimap()
    endif
    loop
        exitwhen i >= 6
        call WUI_PlaceNativeItem(WUI_Item[i], WUI_ItemX(i), WUI_ItemY(i), WUI_ITEM_SIZE)
        set i = i + 1
    endloop
    set WUI_ItemInfoName = BlzGetFrameByName("SimpleItemNameValue", 0)
    set WUI_ItemInfoText = BlzGetFrameByName("SimpleItemDescriptionValue", 0)
    call WUI_PlaceItemInfo()
    if WUI_Console != null then
        call BlzFrameSetVisible(WUI_Console, false)
    endif
    if WUI_TopConsole != null then
        call BlzFrameSetVisible(WUI_TopConsole, false)
    endif
    if WUI_BottomConsole != null then
        call BlzFrameSetVisible(WUI_BottomConsole, false)
    endif
    call BlzFrameSetVisible(WUI_CommandBar, true)
    call BlzFrameSetVisible(WUI_NativeDetailParent, true)
    if systemBar != null then
        call BlzFrameSetVisible(systemBar, true)
    endif
    if WUI_Portrait != null then
        call WUI_PinNativePortrait()
        call BlzFrameSetVisible(WUI_Portrait, WUI_PortraitShown)
    endif
    if WUI_Resource != null then
        call WUI_ParkResourceBar()
    endif
    if WUI_HeroBar != null then
        call BlzFrameSetVisible(WUI_HeroBar, false)
    endif
    call WUI_HideNativeDeadZone()
    set i = 0
    loop
        exitwhen i >= 5
        set cover = BlzGetOriginFrame(ORIGIN_FRAME_MINIMAP_BUTTON, i)
        // Checkpoint 22: the ally-colour button (Alt+A, stock index 2) stays,
        // docked under the camera slider in the minimap block's right strip.
        if cover != null and i == WUI_ALLY_COLOR_BUTTON then
            set WUI_AllyColor = cover
            call BlzFrameSetVisible(cover, true)
            call WUI_Place(cover, WUI_ALLY_COLOR_X + WUI_HudCenterDX, WUI_ALLY_COLOR_Y, WUI_ALLY_COLOR_SIZE, WUI_ALLY_COLOR_SIZE)
        elseif cover != null and i == 1 then
            call WUI_Place(cover, WUI_ALLY_COLOR_X + WUI_HudCenterDX, WUI_TERRAIN_Y, WUI_ALLY_COLOR_SIZE, WUI_ALLY_COLOR_SIZE)
            call BlzFrameSetVisible(cover, true)
        elseif cover != null then
            call BlzFrameSetVisible(cover, false)
        endif
        set i = i + 1
    endloop
    if minimap != null then
        call BlzFrameSetVisible(minimap, true)
    endif
    set WUI_NativeReady = true
    set detail = null
    set cover = null
    set minimap = null
    set systemBar = null
    call WUI_ApplyPanelPreferences()
endfunction



// Placeholder overlays never intercept orders. Empty/unlearned logical slots
// move the native occupant out of the row (including the stock learn button).
function WUI_ShowNativeAbilitySlot takes integer slot, boolean visible returns nothing
    local integer state = 2
    if not WUI_CompactCommands or slot < 0 or slot >= 7 then
        return
    endif
    // Checkpoint 27d: AllyHeroAbilityUI calls this for every slot every 0.15 s.
    // Re-placing and re-scaling a native button subtree is expensive, so it is
    // done on a state change and otherwise only every ~2 s (engine resets).
    if visible then
        set state = 1
    endif
    // Re-placing a live button every ~2 s made its cooldown sprite and digits
    // jump for a frame; only a real state change moves it now (a UI reset is
    // re-laid out by WUI_LayoutCommands, which clears this cache).
    if WUI_NativeSlotState[slot] == state then
        return
    endif
    if state == 1 and WUI_NativeSlotState[slot] == 3 then
        // Held through a pause: already placed and pinned, only show the sprite.
        set WUI_NativeSlotState[slot] = 1
        if WUI_CommandCD[WUI_CommandSlot(slot)] != null then
            call BlzFrameSetAlpha(WUI_CommandCD[WUI_CommandSlot(slot)], 255)
        endif
        return
    endif
    set WUI_NativeSlotState[slot] = state
    set WUI_NativeSlotAge[slot] = 0
    if visible then
        call WUI_PlaceNativeButton(WUI_Command[WUI_CommandSlot(slot)], WUI_AbilityX(slot), WUI_AbilityY(slot), WUI_ICON_SIZE)
    else
        call WUI_PlaceNativeButton(WUI_Command[WUI_CommandSlot(slot)], -0.20, -0.20, WUI_ICON_SIZE)
    endif
    // Hidden/shown (pause, swap) buttons leave the cooldown sprite at its old
    // engine anchor for a few seconds; re-pin it with the button.
    call WUI_PinCommandCooldown(WUI_CommandSlot(slot))
    // A paused hero's card is emptied by the engine, which then draws the
    // sprite at its stock-grid anchor (a blue square beside F). Alpha, not
    // visibility, so the engine's own cooldown show/hide stays untouched.
    if WUI_CommandCD[WUI_CommandSlot(slot)] != null then
        if visible then
            call BlzFrameSetAlpha(WUI_CommandCD[WUI_CommandSlot(slot)], 255)
        else
            call BlzFrameSetAlpha(WUI_CommandCD[WUI_CommandSlot(slot)], 0)
        endif
    endif
endfunction

// Paused hero: the button stays in its own cell under the placeholder icon.
// Parked off-screen, its cooldown sprite flashed at the stock anchor (G) when
// the pause ended, until the next 0.25 s refresh moved the button back.
function WUI_HoldNativeAbilitySlot takes integer slot returns nothing
    if not WUI_CompactCommands or slot < 0 or slot >= 7 or WUI_NativeSlotState[slot] == 3 then
        return
    endif
    if WUI_NativeSlotState[slot] != 1 then
        call WUI_PlaceNativeButton(WUI_Command[WUI_CommandSlot(slot)], WUI_AbilityX(slot), WUI_AbilityY(slot), WUI_ICON_SIZE)
        call WUI_PinCommandCooldown(WUI_CommandSlot(slot))
    endif
    set WUI_NativeSlotState[slot] = 3
    set WUI_NativeSlotAge[slot] = 0
    if WUI_CommandCD[WUI_CommandSlot(slot)] != null then
        call BlzFrameSetAlpha(WUI_CommandCD[WUI_CommandSlot(slot)], 0)
    endif
endfunction

// Solid state fill of a text button (the engine still draws its hover on top).
function WUI_SetButtonFill takes framehandle control, string texture returns nothing
    call WUI_ThemeTexture(LoadFrameHandle(WUI_ButtonStyle, GetHandleId(control), 0), texture, 0, true)
endfunction

function WUI_SetButtonSelected takes framehandle control, boolean selected returns nothing
    local integer key = GetHandleId(control)
    call SaveBoolean(WUI_ButtonStyle, key, 2, selected)
    if selected then
        call WUI_ThemeTexture(LoadFrameHandle(WUI_ButtonStyle, key, 0), WUI_FILL_SELECTED, 0, true)
    else
        call WUI_ThemeTexture(LoadFrameHandle(WUI_ButtonStyle, key, 0), WUI_FILL_NORMAL, 0, true)
    endif
endfunction

// Checkpoint 25: local. Opening the shop closes the dropdown, Game Info and
// TEST COMMANDS; opening F2 closes the dropdown (Scoreboard calls this).
function WUI_CloseMenuDrop takes nothing returns nothing
    if WUI_MenuOpen then
        call WUI_SetMenuDrop(false)
    endif
    // Closed from outside (Esc, shop, F2): no MOUSE_LEAVE follows, so the
    // hover art would stay stuck on the Menu button.
    if WUI_MenuHovered then
        set WUI_MenuHovered = false
        call WUI_RefreshMenuState()
    endif
endfunction

function WUI_CloseTopPanels takes nothing returns nothing
    call WUI_CloseMenuDrop()
    if WUI_InfoOpen then
        set WUI_InfoOpen = false
        if WUI_InfoButton != null then
            call WUI_SetButtonSelected(WUI_InfoButton, false)
        endif
    endif
    if WUI_TestOpen and WUI_TestPanel != null then
        set WUI_TestOpen = false
        call WUI_AnimSetVisible(WUI_TestPanel, false)
    endif
    call WUI_LayoutRightColumn()
endfunction

// Checkpoint 27: Hide UI folds every top-right section as if closed (menu
// drawer, TEST COMMANDS, Game Info, hero column panels), so nothing is left
// hanging in the air when the UI comes back.
function WUI_CollapseAllPanels takes nothing returns nothing
    local integer i = 1
    loop
        exitwhen i > WUI_ColCount
        set WUI_ColOpen[i] = false
        call WUI_ColumnApply(i)
        set i = i + 1
    endloop
    call WUI_CloseTopPanels()
endfunction

private function WUI_WatchCover takes nothing returns nothing
    local boolean covered = WUI_CoverWatch != null and BlzFrameIsVisible(WUI_CoverWatch)
    call WUI_BlankResourceTexts()
    if covered and not WUI_CoverClosed then
        call WUI_CloseTopPanels()
    endif
    set WUI_CoverClosed = covered

endfunction


private function WUI_ButtonHover takes nothing returns nothing
    local framehandle control = BlzGetTriggerFrame()
    local integer key = GetHandleId(control)
    if GetLocalPlayer() == GetTriggerPlayer() and not LoadBoolean(WUI_ButtonStyle, key, 3) then
        if BlzGetTriggerFrameEvent() == FRAMEEVENT_MOUSE_ENTER then
            call WUI_ThemeTexture(LoadFrameHandle(WUI_ButtonStyle, key, 0), WUI_FILL_HOVER, 0, true)
        else
            call WUI_SetButtonSelected(control, LoadBoolean(WUI_ButtonStyle, key, 2))
        endif
    endif
    set control = null
endfunction

private function WUI_CreateTextButton takes string name, framehandle parent, string caption, real width, real height, string tradeSkin returns framehandle
    local framehandle control = null
    local framehandle back = null
    local framehandle text = null
    local boolean engineHover = false
    // Preferred: FDF template whose hover highlight is drawn by the engine, so
    // hovering raises no (network-synced) frame events at all.
    if WUI_FrameDefinitionsReady then
        set WUI_TextButtonCount = WUI_TextButtonCount + 1
        set control = WUI_ThemeCreate("WOSTextButtonTemplate", parent, 0, 7000 + WUI_TextButtonCount)
        if control != null then
            set back = BlzGetFrameByName("WOSTextButtonBack", 7000 + WUI_TextButtonCount)
        endif
        set engineHover = control != null and back != null
    endif
    if not engineHover then
        set control = BlzCreateFrameByType("BUTTON", name, parent, "", 0)
        set back = BlzCreateFrameByType("BACKDROP", name + "Back", control, "", 0)
        call BlzFrameSetAllPoints(back, control)
        call WUI_ThemeTexture(back, WUI_FILL_NORMAL, 0, true)
        call BlzFrameSetEnable(back, false)
    endif
    set text = BlzCreateFrameByType("TEXT", name + "Text", control, "", 0)
    call BlzFrameSetSize(control, width, height)
    call BlzFrameSetAllPoints(text, control)
    call BlzFrameSetTextAlignment(text, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
    call BlzFrameSetScale(text, 0.90)
    call WUI_ThemeText(text, WUI_TEXT + caption + "|r")
    call BlzFrameSetEnable(text, false)
    call SaveFrameHandle(WUI_ButtonStyle, GetHandleId(control), 0, back)
    call SaveFrameHandle(WUI_ButtonStyle, GetHandleId(control), 1, text)
    if tradeSkin != null then
        call WUI_SetButtonFill(control, tradeSkin + "-disabled.blp")
        if engineHover then
            call WUI_ThemeNamed("WOSTextButtonDisabled", 7000 + WUI_TextButtonCount, tradeSkin + "-disabled.blp")
            call WUI_ThemeNamed("WOSTextButtonPushed", 7000 + WUI_TextButtonCount, tradeSkin + "-pressed.blp")
        else
            call SaveBoolean(WUI_ButtonStyle, GetHandleId(control), 3, true)
        endif
    endif
    if not engineHover then
        if WUI_ButtonEvents == null then
            set WUI_ButtonEvents = CreateTrigger()
            call TriggerAddAction(WUI_ButtonEvents, function WUI_ButtonHover)
        endif
        call BlzTriggerRegisterFrameEvent(WUI_ButtonEvents, control, FRAMEEVENT_MOUSE_ENTER)
        call BlzTriggerRegisterFrameEvent(WUI_ButtonEvents, control, FRAMEEVENT_MOUSE_LEAVE)
    endif
    // The gold hairline is centred on the real button edge: what the player
    // sees as the frame is exactly the clickable rectangle.
    set back = WUI_GoldFrame(name + "Metal", control, 0.0032, RMinBJ(0.0090, height * 0.40))
    call SaveFrameHandle(WUI_ButtonStyle, GetHandleId(control), 2, back)
    set back = null
    set text = null
    return control
endfunction

function WUI_TextButton takes string name, framehandle parent, string caption, real width, real height returns framehandle
    return WUI_CreateTextButton(name, parent, caption, width, height, null)
endfunction

function WUI_TradeButton takes string name, framehandle parent, string caption, real width, real height, string action returns framehandle
    return WUI_CreateTextButton(name, parent, caption, width, height, "UI\\WOS\\trade-" + action)
endfunction

// 13.12 UI Modern: a top-row text button (Settings, Game Info, Hide UI) shown as
// a square glyph icon in slot `index` of the top-right row; same button, clicks
// and tooltip. Returns the glyph (Hide UI swaps it).
function WUI_TopIconButton takes framehandle control, string glyph, integer index returns framehandle
    local framehandle icon = BlzCreateFrameByType("BACKDROP", "WOSTopIconGlyph", control, "", 0)
    call WUI_SetButtonCaption(control, "")
    call WUI_PlaceRight(control, WUI_TopActionOffset(index), WUI_TOP_ICON_Y, WUI_TOP_ICON_SIZE, WUI_TOP_ICON_SIZE)
    call BlzFrameSetPoint(icon, FRAMEPOINT_TOPLEFT, control, FRAMEPOINT_TOPLEFT, 0.002, -0.002)
    call BlzFrameSetPoint(icon, FRAMEPOINT_BOTTOMRIGHT, control, FRAMEPOINT_BOTTOMRIGHT, -0.002, 0.002)
    call WUI_ThemeTexture(icon, glyph, 0, true)
    call BlzFrameSetEnable(icon, false)
    return icon
endfunction

// Local: Hide UI glyph = collapse while the top UI is shown, expand while folded.
function WUI_SetHideGlyph takes boolean hidden returns nothing
    if WUI_HideGlyph == null then
        return
    endif
    if hidden then
        call WUI_ThemeTexture(WUI_HideGlyph, "UI\\WOS\\glyph-expand.blp", 0, true)
    else
        call WUI_ThemeTexture(WUI_HideGlyph, "UI\\WOS\\glyph-collapse.blp", 0, true)
    endif
endfunction

// Checkpoint 26: quiet variant for the top-right text buttons (Hide UI, Shop
// Key, Game Info, TEST COMMANDS): the bevel + corner gems give way to the soft
// fading gold lines of the HUD stat dividers.
// Soft divider-line frame around any owner (buttons, top actions panel).
function WUI_MinimalEdge takes framehandle control returns nothing
    local framehandle piece
    set piece = WUI_Piece("WOSMinimalTop", control, "UI\\WOS\\divider-h.blp")
    call BlzFrameSetPoint(piece, FRAMEPOINT_LEFT, control, FRAMEPOINT_TOPLEFT, 0.00, 0.00)
    call BlzFrameSetPoint(piece, FRAMEPOINT_RIGHT, control, FRAMEPOINT_TOPRIGHT, 0.00, 0.00)
    call BlzFrameSetSize(piece, 0.00, 0.003)
    call BlzFrameSetAlpha(piece, 170)
    set piece = WUI_Piece("WOSMinimalBottom", control, "UI\\WOS\\divider-h.blp")
    call BlzFrameSetPoint(piece, FRAMEPOINT_LEFT, control, FRAMEPOINT_BOTTOMLEFT, 0.00, 0.00)
    call BlzFrameSetPoint(piece, FRAMEPOINT_RIGHT, control, FRAMEPOINT_BOTTOMRIGHT, 0.00, 0.00)
    call BlzFrameSetSize(piece, 0.00, 0.003)
    call BlzFrameSetAlpha(piece, 170)
    set piece = WUI_Piece("WOSMinimalLeft", control, "UI\\WOS\\divider-v.blp")
    call BlzFrameSetPoint(piece, FRAMEPOINT_TOP, control, FRAMEPOINT_TOPLEFT, 0.00, 0.00)
    call BlzFrameSetPoint(piece, FRAMEPOINT_BOTTOM, control, FRAMEPOINT_BOTTOMLEFT, 0.00, 0.00)
    call BlzFrameSetSize(piece, 0.003, 0.00)
    call BlzFrameSetAlpha(piece, 170)
    set piece = WUI_Piece("WOSMinimalRight", control, "UI\\WOS\\divider-v.blp")
    call BlzFrameSetPoint(piece, FRAMEPOINT_TOP, control, FRAMEPOINT_TOPRIGHT, 0.00, 0.00)
    call BlzFrameSetPoint(piece, FRAMEPOINT_BOTTOM, control, FRAMEPOINT_BOTTOMRIGHT, 0.00, 0.00)
    call BlzFrameSetSize(piece, 0.003, 0.00)
    call BlzFrameSetAlpha(piece, 170)
    set piece = null
endfunction

function WUI_SetButtonMinimal takes framehandle control returns nothing
    local framehandle metal
    local framehandle piece
    if control == null then
        return
    endif
    set metal = LoadFrameHandle(WUI_ButtonStyle, GetHandleId(control), 2)
    if metal != null then
        call BlzFrameSetVisible(metal, false)
    endif
    call WUI_MinimalEdge(control)
    set metal = null
endfunction

// 14.12 UI Modern feedback 5: the Settings / Game Info / Hide UI square (fill +
// minimal edge) under the other top-row icons too (Stats, Career, WOS App,
// Music). Call right after the button is created and BEFORE its glyph: the later
// sibling (glyph) draws over the tile.
function WUI_TopIconTile takes framehandle control returns nothing
    local framehandle tile
    if control == null then
        return
    endif
    set tile = BlzCreateFrameByType("BACKDROP", "WOSTopIconTile", control, "", 0)
    call BlzFrameSetAllPoints(tile, control)
    call WUI_ThemeTexture(tile, WUI_FILL_NORMAL, 0, true)
    call BlzFrameSetEnable(tile, false)
    call WUI_MinimalEdge(tile)
    set tile = null
endfunction

// The glyph inset like WUI_TopIconButton's (the tile edge stays free).
function WUI_TopIconInset takes framehandle control, framehandle icon returns nothing
    if control == null or icon == null then
        return
    endif
    call BlzFrameClearAllPoints(icon)
    call BlzFrameSetPoint(icon, FRAMEPOINT_TOPLEFT, control, FRAMEPOINT_TOPLEFT, 0.002, -0.002)
    call BlzFrameSetPoint(icon, FRAMEPOINT_BOTTOMRIGHT, control, FRAMEPOINT_BOTTOMRIGHT, -0.002, 0.002)
endfunction

// Synchronous, once per panel: header "TITLE  +/-" and the panel's height.
function WUI_RegisterColumnPanelEx takes framehandle panel, string title, real height, boolean remember, boolean opened returns nothing
    local integer i
    if panel == null or LoadInteger(WUI_ColKeys, GetHandleId(panel), 0) != 0 then
        return
    endif
    set WUI_ColCount = WUI_ColCount + 1
    set i = WUI_ColCount
    set WUI_ColPanel[i] = panel
    set WUI_ColHeight[i] = height
    set WUI_ColActive[i] = false
    set WUI_ColRemember[i] = remember
    set WUI_ColOpen[i] = opened
    set WUI_ColToggle[i] = WUI_TextButton("WOSColumnToggle", WUI_Root, title + "  +/-", 0.180, 0.018)
    call WUI_SetButtonTextScale(WUI_ColToggle[i], 0.78)
    // Checkpoint 26b: hero column panels (e.g. Kyoraku BANKAI STAGES) get the
    // same quiet edge as TEST COMMANDS.
    call WUI_SetButtonMinimal(WUI_ColToggle[i])
    call WUI_MinimalEdge(panel)
    call SaveInteger(WUI_ColKeys, GetHandleId(panel), 0, i)
    call SaveInteger(WUI_ColKeys, GetHandleId(WUI_ColToggle[i]), 1, i)
    if WUI_ColClick == null then
        set WUI_ColClick = CreateTrigger()
        call TriggerAddAction(WUI_ColClick, function WUI_OnColumnToggle)
    endif
    call BlzTriggerRegisterFrameEvent(WUI_ColClick, WUI_ColToggle[i], FRAMEEVENT_CONTROL_CLICK)
    // Common Info / hero panels fade when expanded or collapsed; 09.12b: and glide
    // down / up when TEST COMMANDS or Game Info above them open or close.
    call WUI_AnimRegister(panel, 300)
    call WUI_AnimSetGlide(panel)
    call WUI_AnimRegister(WUI_ColToggle[i], 0)
    call WUI_AnimSetGlide(WUI_ColToggle[i])
    call WUI_ColumnApply(i)
    call WUI_LayoutRightColumn()
endfunction


function WUI_RegisterColumnPanel takes framehandle panel, string title, real height returns nothing
    call WUI_RegisterColumnPanelEx(panel,title,height,true,not WUI_HeroGuideHiddenOf[GetPlayerId(GetLocalPlayer())])
endfunction

function WUI_ColumnHeight takes framehandle panel, real height returns nothing
    local integer i = LoadInteger(WUI_ColKeys,GetHandleId(panel),0)
    if i > 0 and WUI_ColHeight[i] != height then
        set WUI_ColHeight[i] = height
        call WUI_LayoutRightColumn()
    endif
endfunction

// ===== Checkpoint 22: toggles, origin-frame state, per-slot hotkeys =====
// Synced: every client calls this with the same player (HideBottomUI /
// HideUIExceptTopMenu). Inside the local check only direct frame calls; no
// hook on BlzHideOriginFrames any more (a hook ran TriggerEvaluate locally).
function WUI_SetOriginHidden takes player p, boolean hide returns nothing
    local integer i = 0
    set WUI_OriginHiddenOf[GetPlayerId(p)] = hide
    set WUI_OriginHidden = WUI_OriginHiddenOf[GetPlayerId(GetLocalPlayer())]
    if GetLocalPlayer() == p then
        if WUI_MinimapStub != null then
            call BlzFrameSetVisible(WUI_MinimapStub, hide and WUI_MinimapShown())
        endif
        if WUI_MinimapNative != null then
            call WUI_FitMinimap()
            call BlzFrameSetVisible(WUI_MinimapNative, not hide and WUI_MinimapShown())
        endif
        if WUI_MinimapPlane != null then
            call BlzFrameSetVisible(WUI_MinimapPlane, not hide and WUI_MinimapShown())
        endif
    endif
    loop
        exitwhen i >= 3
        if WUI_MenuSkinF[i] != null and GetLocalPlayer() == p then
            call BlzFrameSetVisible(WUI_MenuSkinF[i], hide and WUI_MenuOpen)
        endif
        set i = i + 1
    endloop
endfunction

// True while the stock command card is hidden (hero pick / draft): learned
// skills are then drawn by AllyHeroAbilityUI instead of the native buttons.
function WUI_NativeCommandsHidden takes nothing returns boolean
    return WUI_OriginHidden
endfunction

function WUI_IsHotkeyEditing takes nothing returns boolean
    return WUI_HotkeyEdit[GetPlayerId(GetLocalPlayer())]
endfunction

// Square toggle: graphite fill, gold glyph, flush gold frame. ON = warm gold
// fill and full-bright glyph; OFF = plain fill and a dimmed glyph.
function WUI_ToggleButton takes string name, real x, real y, real size, string glyph returns framehandle
    local framehandle control = BlzCreateFrameByType("BUTTON", name, WUI_Root, "", 0)
    local framehandle back = BlzCreateFrameByType("BACKDROP", name + "Back", control, "", 0)
    local framehandle icon = BlzCreateFrameByType("BACKDROP", name + "Glyph", control, "", 0)
    local framehandle edge
    call WUI_Place(control, x, y, size, size)
    call BlzFrameSetLevel(control, 40)
    call BlzFrameSetAllPoints(back, control)
    call WUI_ThemeTexture(back, WUI_FILL_NORMAL, 0, true)
    call BlzFrameSetEnable(back, false)
    call BlzFrameSetPoint(icon, FRAMEPOINT_TOPLEFT, control, FRAMEPOINT_TOPLEFT, size * 0.14, -size * 0.14)
    call BlzFrameSetPoint(icon, FRAMEPOINT_BOTTOMRIGHT, control, FRAMEPOINT_BOTTOMRIGHT, -size * 0.14, size * 0.14)
    call WUI_ThemeTexture(icon, glyph, 0, true)
    call BlzFrameSetAlpha(icon, 140)
    call BlzFrameSetEnable(icon, false)
    set edge = WUI_GoldFrame(name + "Edge", control, 0.0026, RMinBJ(0.0060, size * 0.32))
    call SaveFrameHandle(WUI_ButtonStyle, GetHandleId(control), 0, back)
    call SaveFrameHandle(WUI_ButtonStyle, GetHandleId(control), 1, icon)
    set back = null
    set icon = null
    set edge = null
    return control
endfunction

// Local presentation only.


// Local presentation only: swaps the glyph of a WUI_ToggleButton.


// Slots 0..6 = QWERTFG ability row, 7..12 = inventory 1..6.
private function WUI_SlotX takes integer slot returns real
    if slot < 7 then
        return WUI_AbilityX(slot)
    endif
    return WUI_ItemX(slot - 7)
endfunction

private function WUI_SlotY takes integer slot returns real
    if slot < 7 then
        return WUI_HUD_Y
    endif
    return WUI_ItemY(slot - 7)
endfunction

private function WUI_SlotSize takes integer slot returns real
    if slot < 7 then
        return WUI_ICON_SIZE
    endif
    return WUI_ITEM_SIZE
endfunction

private function WUI_SlotTarget takes integer slot returns framehandle
    if slot < 7 then
        return WUI_Command[WUI_CommandSlot(slot)]
    endif
    return WUI_Item[slot - 7]
endfunction

function WUI_RangeNativeItemVisible takes integer slot returns boolean
    return slot >= 0 and slot < 6 and WUI_Item[slot] != null and BlzFrameIsVisible(WUI_Item[slot])
endfunction

function WUI_RangeNativeSlotVisible takes integer slot returns boolean
    return WUI_Command[WUI_CommandSlot(slot)] != null and BlzFrameIsVisible(WUI_Command[WUI_CommandSlot(slot)])
endfunction


private function WUI_SlotTitle takes integer slot returns string
    if slot < 7 then
        return "skill " + WUI_SlotDefaultKey(slot)
    endif
    return "item " + I2S(slot - 6)
endfunction

// AllyHeroAbilityUI tells which skill slots it currently draws for the own
// hero instead of the native button (custom key / pick / edit mode). Local.
function WUI_SetSlotCustomShown takes integer slot, boolean shown returns nothing
    local integer pid = GetPlayerId(GetLocalPlayer())
    if slot < 0 or slot >= 7 or WUI_SlotShown[slot] == shown or WUI_SlotOverlay[slot] == null then
        set WUI_SlotShown[slot] = shown
        return
    endif
    set WUI_SlotShown[slot] = shown
    call BlzFrameSetVisible(WUI_SlotOverlay[slot], WUI_HotkeyEdit[pid] or (shown and WUI_SlotKeyName[pid * WUI_SLOT_KEYS + slot] != ""))
endfunction

// Local pulse of the slot that is waiting for its key.
private function WUI_CapturePulse takes nothing returns nothing
    local integer pid = GetPlayerId(GetLocalPlayer())
    local integer slot = WUI_SlotCapture[pid]
    if not WUI_HotkeyEdit[pid] or slot < 0 or slot >= WUI_SLOT_KEYS then
        set WUI_PulsePhase = 0.00
        return
    endif
    set WUI_PulsePhase = WUI_PulsePhase + 0.65
    if WUI_PulsePhase > 6.2832 then
        set WUI_PulsePhase = WUI_PulsePhase - 6.2832
    endif
    call BlzFrameSetAlpha(WUI_SlotOverlayEdge[slot], 150 + R2I(105.00 * Sin(WUI_PulsePhase)))
endfunction

// Local: press the slot. Skills: the stock hotkey (ForceUIKey) opens the same
// cast/targeting as the real key; items: click the native item button.
private function WUI_UseSlot takes integer slot returns nothing
    if WUI_ForwardingSlot then
        return
    endif
    set WUI_ForwardingSlot = true
    if slot < 7 then
        // Click the command button itself: ForceUIKey(Q...) depends on the
        // player's key layout (grid keys sent it to the wrong button).
        if WUI_Command[WUI_CommandSlot(slot)] != null then
            call BlzFrameClick(WUI_Command[WUI_CommandSlot(slot)])
        else
            call ForceUIKey(WUI_SlotDefaultKey(slot))
        endif
    elseif WUI_Item[slot - 7] != null then
        if TMP_Open then
            set TMP_Open = false
            call BlzFrameSetVisible(TMP_Panel, false)
        endif
        call BlzFrameClick(WUI_Item[slot - 7])
    endif
    set WUI_ForwardingSlot = false
endfunction

// Agreed input events only. Precreated one-shot click listener; no mouse movement.
function WUI_StopPingTarget takes player viewer returns nothing
    local integer pid = GetPlayerId(viewer)
    set TMP_TargetKind[pid] = 0
    set TMP_TargetAge[pid] = 0.00
    if TMP_TargetTrigger[pid] != null then
        call DisableTrigger(TMP_TargetTrigger[pid])
    endif
    if GetLocalPlayer() == viewer and TMP_Hint != null then
        call BlzFrameSetVisible(TMP_Hint, false)
    endif
endfunction

// Synced: a bound key was pressed (outside edit mode).
private function WUI_OnSlotKey takes nothing returns nothing
    local player p = GetTriggerPlayer()
    local integer pid = GetPlayerId(p)
    local oskeytype key = BlzGetTriggerPlayerKey()
    local integer slot = 0
    local integer found = -1
    if pid >= 16 or WUI_HotkeyEdit[pid] or WUI_SlotCapture[pid] >= 0 then
        set p = null
        set key = null
        return
    endif
    loop
        exitwhen slot >= WUI_SLOT_KEYS
        if WUI_SlotKey[pid * WUI_SLOT_KEYS + slot] == key then
            set found = slot
            exitwhen true
        endif
        set slot = slot + 1
    endloop
    if found >= 7 then
        call WUI_StopPingTarget(p)
    endif
    if found >= 7 and WUI_ItemKeyHook != null then
        set WUI_ItemKeyPlayer = pid
        set WUI_ItemKeySlot = found - 7
        call TriggerEvaluate(WUI_ItemKeyHook)
    endif
    if found >= 0 and GetLocalPlayer() == p then
        call WUI_UseSlot(found)
    endif
    set p = null
    set key = null
endfunction

private function WUI_RegisterSlotKey takes player p, oskeytype key returns nothing
    local integer pid = GetPlayerId(p)
    local integer meta = 0
    if LoadBoolean(WUI_SlotKeyRegistered, pid, GetHandleId(key)) then
        return
    endif
    call SaveBoolean(WUI_SlotKeyRegistered, pid, GetHandleId(key), true)
    loop
        exitwhen meta > 15
        call BlzTriggerRegisterPlayerKeyEvent(WUI_SlotKeyTrigger, p, key, meta, true)
        call BlzTriggerRegisterPlayerKeyEvent(WUI_SlotKeyTrigger, p, key, meta, false)
        set meta = meta + 1
    endloop
endfunction

// Why a key cannot be used ("" = free).
private function WUI_SlotKeyConflict takes integer pid, integer slot, oskeytype key, string name returns string
    local integer other = 0
    local string conflict = WUI_BindingConflict(pid, -1, slot, key, -1, name)
    if conflict != "" then
        return conflict
    endif
    if name == "" then
        return "only letters and digits can be used"
    elseif name == "Q" or name == "W" or name == "E" or name == "R" or name == "T" or name == "F" or name == "G" then
        return name + " is a stock skill key (Q W E R T F G)"
    elseif name == "A" or name == "S" or name == "H" or name == "M" or name == "P" then
        return name + " is a stock order key (A S H M P)"
    elseif name == "B" or name == "I" then
        return name + " opens the shop (B I Tab Space)"
    endif
    loop
        exitwhen other >= WUI_SLOT_KEYS
        if other != slot and WUI_SlotKey[pid * WUI_SLOT_KEYS + other] == key then
            return name + " is already used by " + WUI_SlotTitle(other)
        endif
        set other = other + 1
    endloop
    return ""
endfunction

// Synced: the key pressed while a slot was waiting for its new hotkey.
private function WUI_OnSlotCapture takes nothing returns nothing
    local player p = GetTriggerPlayer()
    local integer pid = GetPlayerId(p)
    local integer slot = WUI_SlotCapture[pid]
    local oskeytype key = BlzGetTriggerPlayerKey()
    local integer i = 1
    local string name = ""
    local string conflict
    call DisableTrigger(GetTriggeringTrigger())
    set WUI_SlotCapture[pid] = -1
    if slot >= 0 then
        if key == OSKEY_BACKSPACE then
            set WUI_SlotKey[pid * WUI_SLOT_KEYS + slot] = null
            set WUI_SlotKeyName[pid * WUI_SLOT_KEYS + slot] = ""
            call WUI_Notice(p, 1.00, WUI_GOLD + "Custom hotkey of " + WUI_SlotTitle(slot) + " removed.|r")
        elseif key == OSKEY_ESCAPE then
            set WUI_EscCaptureAt[pid] = TimerGetElapsed(WUI_InputClock)
            call WUI_Notice(p, 1.00, WUI_TEXT + "Hotkey unchanged.|r")
        else
            loop
                exitwhen i > WUI_KeyCount
                if WUI_KeyCode[i] == key then
                    set name = WUI_KeyLabel[i]
                endif
                set i = i + 1
            endloop
            if slot < 7 and name == WUI_SlotDefaultKey(slot) then
                // Choosing the stock key again simply removes the custom one.
                set WUI_SlotKey[pid * WUI_SLOT_KEYS + slot] = null
                set WUI_SlotKeyName[pid * WUI_SLOT_KEYS + slot] = ""
                call WUI_Notice(p, 1.00, WUI_GOLD + WUI_SlotTitle(slot) + " uses its stock key again.|r")
            elseif WUI_PanelKeyReserved(key, 0) then
                call WUI_Notice(p, 4.00, "|cffff7a6a" + name + " is reserved. Hotkey unchanged.|r")
            else
                set conflict = WUI_SlotKeyConflict(pid, slot, key, name)
                if conflict == "" then
                    set WUI_SlotKey[pid * WUI_SLOT_KEYS + slot] = key
                    set WUI_SlotKeyName[pid * WUI_SLOT_KEYS + slot] = name
                    call WUI_RegisterSlotKey(p, key)
                    call WUI_Notice(p, 1.00, WUI_GOLD + "Hotkey changed: " + WUI_SlotTitle(slot) + " -> " + name + "|r")
                else
                    call WUI_Notice(p, 4.00, "|cffff7a6aKey taken: " + conflict + ".|r|n" + WUI_TEXT + "Taken: Q W E R T F G, A S H M P, B I, your ping/emote keys and keys of other slots.|r")
                endif
            endif
        endif
    endif
    if GetLocalPlayer() == p then
        call WUI_RefreshSlotBadges()
    endif
    set p = null
    set key = null
endfunction

// ===== Checkpoint 27b: saved settings (local4 settings file, AAINIT) =====
// Key from its label ("K", "F2", "TAB", "Q"...); null when unknown.
function WUI_KeyByLabel takes string label returns oskeytype
    local integer i = 1
    call WUI_InitKeyTable()
    loop
        exitwhen i > WUI_KeyCount
        if WUI_KeyLabel[i] == label then
            return WUI_KeyCode[i]
        endif
        set i = i + 1
    endloop
    if label == "Q" then
        return OSKEY_Q
    elseif label == "W" then
        return OSKEY_W
    elseif label == "E" then
        return OSKEY_E
    elseif label == "R" then
        return OSKEY_R
    elseif label == "T" then
        return OSKEY_T
    elseif label == "F" then
        return OSKEY_F
    elseif label == "G" then
        return OSKEY_G
    endif
    return null
endfunction

// Synced: key events (both edges, any modifiers) for one of p's coffin keys, once per key.
function WUI_RegisterCoffinKey takes integer pid, oskeytype key returns nothing
    local integer meta = 0
    if key == null or pid < 0 or pid >= 16 or GetHandleId(key) < 0 or GetHandleId(key) >= 256 then
        return
    endif
    if WUI_CoffinKeyReg[pid * 256 + GetHandleId(key)] then
        return
    endif
    set WUI_CoffinKeyReg[pid * 256 + GetHandleId(key)] = true
    loop
        exitwhen meta > 15
        call BlzTriggerRegisterPlayerKeyEvent(WUI_CoffinKeyTrigger, Player(pid), key, meta, true)
        call BlzTriggerRegisterPlayerKeyEvent(WUI_CoffinKeyTrigger, Player(pid), key, meta, false)
        set meta = meta + 1
    endloop
endfunction

// Ice Coffin key is free for p: not a map/skill/item/stock key ("" = free).
function WUI_CoffinKeyConflict takes integer pid, oskeytype key, string name returns string
    if key == null or name == "" then
        return "only letters, digits and F1-F9 can be used"
    endif
    return WUI_SlotKeyConflict(pid, -1, key, name)
endfunction

// Synced: set (label) or clear ("" = slot digit) p's Ice Coffin key. Returns false when refused.
function WUI_SetCoffinKey takes player p, string label, boolean announce returns boolean
    local integer pid = GetPlayerId(p)
    local oskeytype key = null
    local string conflict
    if pid < 0 or pid >= 16 then
        return false
    endif
    if label != "" then
        set key = WUI_KeyByLabel(label)
        if key != WUI_CoffinKey[pid] then
            set WUI_CoffinKey[pid] = null
            set conflict = WUI_CoffinKeyConflict(pid, key, label)
            if conflict != "" then
                set WUI_CoffinKey[pid] = WUI_KeyByLabel(WUI_CoffinKeyName[pid])
                if announce then
                    call WUI_Notice(p, 4.00, "|cffff7a6aKey taken: " + conflict + ". Ice Coffin hotkey unchanged.|r")
                endif
                set key = null
                return false
            endif
        endif
    endif
    set WUI_CoffinKey[pid] = key
    set WUI_CoffinKeyName[pid] = label
    call WUI_RegisterCoffinKey(pid, key)
    if announce then
        if label == "" then
            call WUI_Notice(p, 3.00, WUI_GOLD + "Ice Coffin hotkey: the number of the slot it was picked up in.|r " + WUI_TEXT + "Settings > Save keeps it.|r")
        else
            call WUI_Notice(p, 3.00, WUI_GOLD + "Ice Coffin hotkey changed to " + label + "|r " + WUI_TEXT + "Settings > Save keeps it.|r")
        endif
    endif
    set key = null
    return true
endfunction

function WUI_IsCoffinCapturing takes integer pid returns boolean
    return pid >= 0 and pid < 16 and WUI_CoffinCapturing[pid]
endfunction

// Synced: the key pressed after CHANGE on the Ice Coffin item. Backspace = slot digit.
private function WUI_OnCoffinCapture takes nothing returns nothing
    local player p = GetTriggerPlayer()
    local integer pid = GetPlayerId(p)
    local oskeytype key = BlzGetTriggerPlayerKey()
    local integer i = 1
    local string name = ""
    call DisableTrigger(GetTriggeringTrigger())
    if pid >= 0 and pid < 16 and WUI_CoffinCapturing[pid] then
        // Consume assignment until key-up, even if registration dispatches this same event.
        call SaveBoolean(WUI_InputState, GetHandleId(WUI_CoffinKeyTrigger), pid*256+GetHandleId(key), true)
        set WUI_CoffinCapturing[pid] = false
        if key == OSKEY_BACKSPACE then
            call WUI_SetCoffinKey(p, "", true)
        elseif key == OSKEY_ESCAPE then
            call WUI_Notice(p, 1.00, WUI_TEXT + "Ice Coffin hotkey unchanged.|r")
        else
            loop
                exitwhen i > WUI_KeyCount
                if WUI_KeyCode[i] == key then
                    set name = WUI_KeyLabel[i]
                endif
                set i = i + 1
            endloop
            if name == "" or WUI_PanelKeyReserved(key, 0) then
                call WUI_Notice(p, 3.00, "|cffff7a6aChoose an available key. Ice Coffin hotkey unchanged.|r")
            else
                call WUI_SetCoffinKey(p, name, true)
            endif
        endif
    endif
    set p = null
    set key = null
endfunction

// Synced click on CHANGE under the Ice Coffin item: the next key becomes its hotkey.
function WUI_BeginCoffinCapture takes player p returns nothing
    local integer pid = GetPlayerId(p)
    local integer i = 1
    if pid < 0 or pid >= 16 then
        return
    endif
    call WUI_CancelPendingCapture(p)
    call WUI_InitKeyTable()
    set WUI_CaptureTrigger[pid] = CreateTrigger()
    set WUI_CoffinCapturing[pid] = true
    loop
        exitwhen i > WUI_KeyCount
        call BlzTriggerRegisterPlayerKeyEvent(WUI_CaptureTrigger[pid], p, WUI_KeyCode[i], 0, true)
        set i = i + 1
    endloop
    call BlzTriggerRegisterPlayerKeyEvent(WUI_CaptureTrigger[pid], p, OSKEY_ESCAPE, 0, true)
    call BlzTriggerRegisterPlayerKeyEvent(WUI_CaptureTrigger[pid], p, OSKEY_BACKSPACE, 0, true)
    call TriggerAddAction(WUI_CaptureTrigger[pid], function WUI_OnCoffinCapture)
    call WUI_Notice(p, 4.00, WUI_GOLD + "Ice Coffin: press a new hotkey (letter, digit or F1-F9).|r " + WUI_TEXT + "Backspace = slot number, Esc keeps the current one.|r")
endfunction

// Synced (sync-data handler): restore one saved channel hotkey of p.
function WUI_ApplySavedHotkey takes player p, integer channel, string label returns nothing
    local integer pid = GetPlayerId(p)
    local integer meta = WUI_PanelMeta(label)
    local oskeytype key = WUI_KeyByLabel(WUI_PanelBase(label, meta))
    if key == null or channel < 0 or channel >= WUI_HOTKEY_CHANNELS or pid >= 16 or WUI_HotkeyTrigger[channel] == null then
        set key = null
        return
    endif
    set WUI_HotkeyKey[channel * 16 + pid] = key
    set WUI_HotkeyName[channel * 16 + pid] = label
    set WUI_HotkeyMeta[channel * 16 + pid] = meta
    call WUI_RegisterKeyFor(channel, p, key)
    if GetLocalPlayer() == p and WUI_HotkeyLabel[channel] != null then
        call WUI_ThemeText(WUI_HotkeyLabel[channel], WUI_GOLD + label + "|r")
        call WUI_SizeHotkeyBadge(channel, label)
    endif
    set key = null
endfunction

// Synced: restore one saved custom slot key (skills 0-6, items 7-12).
function WUI_ApplySavedSlotKey takes player p, integer slot, string label returns nothing
    local integer pid = GetPlayerId(p)
    local oskeytype key = WUI_KeyByLabel(label)
    if key == null or slot < 0 or slot >= WUI_SLOT_KEYS then
        set key = null
        return
    endif
    // An older saved item/skill key keeps priority over the newer Damage Stats default.
    if WUI_HotkeyKey[WUI_HOTKEY_DAMAGE * 16 + pid] == key then
        set WUI_HotkeyKey[WUI_HOTKEY_DAMAGE * 16 + pid] = null
        set WUI_HotkeyName[WUI_HOTKEY_DAMAGE * 16 + pid] = ""
        if GetLocalPlayer() == p and WUI_HotkeyLabel[WUI_HOTKEY_DAMAGE] != null then
            call WUI_ThemeText(WUI_HotkeyLabel[WUI_HOTKEY_DAMAGE], "")
        endif
        call WUI_Notice(p, 6.00, WUI_GOLD + "Damage Stats hotkey " + label + " is used by your saved key.|r " + WUI_TEXT + "Choose another one in Settings.|r")
    endif
    if WUI_SlotKeyConflict(pid, slot, key, label) == "" then
        set WUI_SlotKey[pid * WUI_SLOT_KEYS + slot] = key
        set WUI_SlotKeyName[pid * WUI_SLOT_KEYS + slot] = label
        call WUI_RegisterSlotKey(p, key)
    endif
    if GetLocalPlayer() == p then
        call WUI_RefreshSlotBadges()
    endif
    set key = null
endfunction

// Agreed owner-only reset. Default events were registered at bootstrap;
// retain used-key history so old custom events remain filtered as stale.
function WUI_ResetHotkeys takes player p returns nothing
    local integer pid = GetPlayerId(p)
    local integer channel = 0
    local integer slot = 0
    if pid < 0 or pid >= 10 then
        return
    endif
    if WUI_CaptureTrigger[pid] != null then
        call DisableTrigger(WUI_CaptureTrigger[pid])
    endif
    if WUI_SlotCaptureTrigger[pid] != null then
        call DisableTrigger(WUI_SlotCaptureTrigger[pid])
    endif
    set WUI_CaptureChannel[pid] = -1
    set WUI_SlotCapture[pid] = -1
    set WUI_HotkeyEdit[pid] = false
    set WUI_CoffinCapturing[pid] = false
    set WUI_CoffinKey[pid] = null
    set WUI_CoffinKeyName[pid] = ""
    loop
        exitwhen channel >= WUI_HOTKEY_CHANNELS
        if WUI_HotkeyTrigger[channel] != null and WUI_HotkeyDefaultKey[channel] != null then
            set WUI_HotkeyKey[channel * 16 + pid] = WUI_HotkeyDefaultKey[channel]
            set WUI_HotkeyName[channel * 16 + pid] = WUI_HotkeyDefaultName[channel]
            set WUI_HotkeyMeta[channel * 16 + pid] = WUI_HotkeyDefaultMeta[channel]
            if GetLocalPlayer() == p and WUI_HotkeyLabel[channel] != null then
                call WUI_ThemeText(WUI_HotkeyLabel[channel], WUI_GOLD + WUI_HotkeyDefaultName[channel] + "|r")
                call WUI_SizeHotkeyBadge(channel, WUI_HotkeyDefaultName[channel])
            endif
        endif
        set channel = channel + 1
    endloop
    loop
        exitwhen slot >= WUI_SLOT_KEYS
        set WUI_SlotKey[pid * WUI_SLOT_KEYS + slot] = null
        set WUI_SlotKeyName[pid * WUI_SLOT_KEYS + slot] = ""
        set slot = slot + 1
    endloop
    if GetLocalPlayer() == p then
        if WUI_HotkeyToggle != null then
            call WUI_RefreshSlotBadges()
        endif
        call WUI_Notice(p, 3.00, WUI_GOLD + "Hotkeys restored to defaults.|r " + WUI_TEXT + "Press Save in Settings to keep them.|r")
    endif
endfunction

// Local: "H,channel,label|" per hotkey and "K,slot,label|" per custom slot key.
// Validate the complete restored packet, not each record against temporary
// defaults: a valid F3/F4 permutation must survive loading.
function WUI_ValidateRestoredHotkeys takes player p returns nothing
    local integer pid = GetPlayerId(p)
    local integer channel = 0
    local oskeytype key
    loop
        exitwhen channel >= WUI_HOTKEY_CHANNELS
        set key = WUI_HotkeyKey[channel * 16 + pid]
        if key != null and WUI_BindingConflict(pid, channel, -1, key, WUI_HotkeyMeta[channel * 16 + pid], WUI_HotkeyName[channel * 16 + pid]) != "" then
            call WUI_ResetHotkeys(p)
            call WUI_Notice(p, 6.00, "|cffff7a6aDuplicate hotkeys in saved settings. Hotkeys reset to defaults; other settings kept.|r")
            set key = null
            return
        endif
        set channel = channel + 1
    endloop
    set key = null
endfunction

function WUI_SavedSettingsString takes integer pid returns string
    local string result = ""
    local integer i = 0
    loop
        exitwhen i >= WUI_HOTKEY_CHANNELS
        if WUI_HotkeyName[i * 16 + pid] != null and WUI_HotkeyName[i * 16 + pid] != "" then
            set result = result + "H," + I2S(i) + "," + WUI_HotkeyName[i * 16 + pid] + "|"
        endif
        set i = i + 1
    endloop
    set i = 0
    loop
        exitwhen i >= WUI_SLOT_KEYS
        if WUI_SlotKeyName[pid * WUI_SLOT_KEYS + i] != null and WUI_SlotKeyName[pid * WUI_SLOT_KEYS + i] != "" then
            set result = result + "K," + I2S(i) + "," + WUI_SlotKeyName[pid * WUI_SLOT_KEYS + i] + "|"
        endif
        set i = i + 1
    endloop
    if WUI_NativeFGKey[pid * 2] != null and WUI_NativeFGKey[pid * 2 + 1] != null then
        set result = result + "G," + WUI_NativeFGKey[pid * 2] + "," + WUI_NativeFGKey[pid * 2 + 1] + "|"
    endif
    if WUI_CoffinKeyName[pid] != null and WUI_CoffinKeyName[pid] != "" then
        set result = result + "Y," + WUI_CoffinKeyName[pid] + "|"
    endif
    return result
endfunction

private function WUI_StartSlotCapture takes player p, integer slot returns nothing
    local integer pid = GetPlayerId(p)
    local integer i = 1
    call WUI_CancelPendingCapture(p)
    if WUI_SlotCaptureTrigger[pid] != null then
        call DisableTrigger(WUI_SlotCaptureTrigger[pid])
    endif
    set WUI_SlotCaptureTrigger[pid] = CreateTrigger()
    set WUI_SlotCapture[pid] = slot
    loop
        exitwhen i > WUI_KeyCount
        call BlzTriggerRegisterPlayerKeyEvent(WUI_SlotCaptureTrigger[pid], p, WUI_KeyCode[i], 0, true)
        set i = i + 1
    endloop
    // Q W E R T F G: re-picking a stock key resets the slot.
    call BlzTriggerRegisterPlayerKeyEvent(WUI_SlotCaptureTrigger[pid], p, OSKEY_Q, 0, true)
    call BlzTriggerRegisterPlayerKeyEvent(WUI_SlotCaptureTrigger[pid], p, OSKEY_W, 0, true)
    call BlzTriggerRegisterPlayerKeyEvent(WUI_SlotCaptureTrigger[pid], p, OSKEY_E, 0, true)
    call BlzTriggerRegisterPlayerKeyEvent(WUI_SlotCaptureTrigger[pid], p, OSKEY_R, 0, true)
    call BlzTriggerRegisterPlayerKeyEvent(WUI_SlotCaptureTrigger[pid], p, OSKEY_T, 0, true)
    call BlzTriggerRegisterPlayerKeyEvent(WUI_SlotCaptureTrigger[pid], p, OSKEY_F, 0, true)
    call BlzTriggerRegisterPlayerKeyEvent(WUI_SlotCaptureTrigger[pid], p, OSKEY_G, 0, true)
    call BlzTriggerRegisterPlayerKeyEvent(WUI_SlotCaptureTrigger[pid], p, OSKEY_ESCAPE, 0, true)
    call BlzTriggerRegisterPlayerKeyEvent(WUI_SlotCaptureTrigger[pid], p, OSKEY_BACKSPACE, 0, true)
    call TriggerAddAction(WUI_SlotCaptureTrigger[pid], function WUI_OnSlotCapture)
    call WUI_Notice(p, 6.00, WUI_GOLD + "Choose a hotkey for " + WUI_SlotTitle(slot) + ":|r " + WUI_TEXT + "press a letter or digit  (Esc - cancel, Backspace - remove)|r")
    if GetLocalPlayer() == p then
        set WUI_PulsePhase = 0.00
    endif
endfunction

// Synced (Hotkeys menu): rebind skill/item slot 0..12 without the edit mode.
function WUI_BeginSlotCapture takes player p, integer slot returns nothing
    if slot >= 0 and slot < WUI_SLOT_KEYS and GetPlayerId(p) < 16 then
        call WUI_StartSlotCapture(p, slot)
    endif
endfunction

function WUI_SlotCapturing takes integer pid, integer slot returns boolean
    return WUI_SlotCapture[pid] == slot and slot >= 0
endfunction

function WUI_CoffinCapturingOf takes integer pid returns boolean
    return WUI_CoffinCapturing[pid]
endfunction

// Synced: toggle click, slot click while editing, or a mouse click on a
// custom-drawn skill outside edit mode (casts it like the real button).
private function WUI_OnSlotClick takes nothing returns nothing
    local player p = GetTriggerPlayer()
    local integer pid = GetPlayerId(p)
    local framehandle clicked = BlzGetTriggerFrame()
    local integer slot = 0
    if pid >= 16 then
        set p = null
        set clicked = null
        call WUI_ResetClickedButtonFocus()
        return
    endif
    if clicked == WUI_HotkeyToggle then
        call WUI_CancelPendingCapture(p)
        set WUI_HotkeyEdit[pid] = not WUI_HotkeyEdit[pid]
        if WUI_SlotCaptureTrigger[pid] != null then
            call DisableTrigger(WUI_SlotCaptureTrigger[pid])
        endif
        set WUI_SlotCapture[pid] = -1
        if WUI_HotkeyEdit[pid] then
            call WUI_Notice(p, 4.00, WUI_GOLD + "Hotkey mode:|r " + WUI_TEXT + "click a skill or an item, then press its new key. Click the keyboard button again when done.|r")
        else
            call WUI_Notice(p, 1.50, WUI_GOLD + "Hotkey mode closed.|r")
        endif
    else
        loop
            exitwhen slot >= WUI_SLOT_KEYS
            if clicked == WUI_SlotOverlay[slot] then
                exitwhen true
            endif
            set slot = slot + 1
        endloop
        if slot < WUI_SLOT_KEYS then
            if WUI_HotkeyEdit[pid] then
                call WUI_StartSlotCapture(p, slot)
            elseif GetLocalPlayer() == p then
                call WUI_UseSlot(slot)
            endif
        endif
    endif
    if GetLocalPlayer() == p then
        call WUI_RefreshSlotBadges()
    endif
    set p = null
    set clicked = null
    call WUI_ResetClickedButtonFocus()
endfunction

// Allocated once on every client (WUI_OnReady). Toggle sits in the free right
// part of the stats column (next to the STR/AGI/INT rows).
private function WUI_CreateHotkeyEditor takes nothing returns nothing
    local integer slot = 0
    local integer pid = 0
    local framehandle part
    local real x
    local real y
    local real size
    call WUI_InitKeyTable()
    if WUI_SlotKeyTrigger == null then
        set WUI_SlotKeyTrigger = CreateTrigger()
        call TriggerAddCondition(WUI_SlotKeyTrigger, Condition(function WUI_AcceptKeyDown))
        call TriggerAddAction(WUI_SlotKeyTrigger, function WUI_OnSlotKey)
    endif
    set WUI_SlotClick = CreateTrigger()
    call TriggerAddAction(WUI_SlotClick, function WUI_OnSlotClick)
    loop
        exitwhen pid >= 16
        set WUI_SlotCapture[pid] = -1
        set WUI_HotkeyEdit[pid] = false
        set slot = 0
        loop
            exitwhen slot >= WUI_SLOT_KEYS
            set WUI_SlotKeyName[pid * WUI_SLOT_KEYS + slot] = ""
            set slot = slot + 1
        endloop
        set pid = pid + 1
    endloop
    set WUI_HotkeyToggle = WUI_ToggleButton("WOSHotkeyToggle", WUI_TOGGLE_X, WUI_TOGGLE_HOTKEY_Y, WUI_TOGGLE_SIZE, "UI\\WOS\\glyph-keyboard.blp")
    call WUI_Tooltip(WUI_HotkeyToggle, "|cfff4f8fcCHANGE HOTKEYS|r|nClick an ability or item, then press a key.|nEsc cancels, Backspace removes it.|nClick here again to finish.")
    call BlzTriggerRegisterFrameEvent(WUI_SlotClick, WUI_HotkeyToggle, FRAMEEVENT_CONTROL_CLICK)
    set slot = 0
    loop
        exitwhen slot >= WUI_SLOT_KEYS
        set x = WUI_SlotX(slot)
        set y = WUI_SlotY(slot)
        set size = WUI_SlotSize(slot)
        // Edit overlay above the icon (normal frames draw over native buttons,
        // so the click never reaches the ability/item while editing).
        set WUI_SlotOverlay[slot] = BlzCreateFrameByType("BUTTON", "WOSHotkeySlot", WUI_Root, "", slot)
        call WUI_PlaceShift(WUI_SlotOverlay[slot], x - WUI_HudShift, y, size, size)
        call BlzFrameSetLevel(WUI_SlotOverlay[slot], 45)
        set WUI_SlotOverlayEdge[slot] = BlzCreateFrameByType("BACKDROP", "WOSHotkeySlotEdge", WUI_SlotOverlay[slot], "", slot)
        call BlzFrameSetPoint(WUI_SlotOverlayEdge[slot], FRAMEPOINT_TOPLEFT, WUI_SlotOverlay[slot], FRAMEPOINT_TOPLEFT, -0.0025, 0.0025)
        call BlzFrameSetPoint(WUI_SlotOverlayEdge[slot], FRAMEPOINT_BOTTOMRIGHT, WUI_SlotOverlay[slot], FRAMEPOINT_BOTTOMRIGHT, 0.0025, -0.0025)
        call WUI_ThemeTexture(WUI_SlotOverlayEdge[slot], "UI\\WOS\\learn-glow.blp", 0, true)
        call BlzFrameSetEnable(WUI_SlotOverlayEdge[slot], false)
        call BlzTriggerRegisterFrameEvent(WUI_SlotClick, WUI_SlotOverlay[slot], FRAMEEVENT_CONTROL_CLICK)
        call BlzFrameSetVisible(WUI_SlotOverlay[slot], false)
        // Custom key badge in the top-right corner (the stock key letter stays
        // top-left), shown whenever a custom key is bound.
        set WUI_SlotBadge[slot] = BlzCreateFrameByType("BACKDROP", "WOSHotkeySlotBadge", WUI_Root, "", slot)
        call BlzFrameSetPoint(WUI_SlotBadge[slot], FRAMEPOINT_CENTER, WUI_SlotOverlay[slot], FRAMEPOINT_TOPRIGHT, -0.0035, -0.0035)
        call BlzFrameSetSize(WUI_SlotBadge[slot], 0.0115, 0.0115)
        call WUI_ThemeTexture(WUI_SlotBadge[slot], "UI\\WOS\\keycap.blp", 0, true)
        call BlzFrameSetLevel(WUI_SlotBadge[slot], 46)
        call BlzFrameSetEnable(WUI_SlotBadge[slot], false)
        set WUI_SlotBadgeText[slot] = BlzCreateFrameByType("TEXT", "WOSHotkeySlotBadgeText", WUI_SlotBadge[slot], "", slot)
        call BlzFrameSetAllPoints(WUI_SlotBadgeText[slot], WUI_SlotBadge[slot])
        call BlzFrameSetTextAlignment(WUI_SlotBadgeText[slot], TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
        call BlzFrameSetScale(WUI_SlotBadgeText[slot], 0.62)
        call BlzFrameSetEnable(WUI_SlotBadgeText[slot], false)
        call BlzFrameSetVisible(WUI_SlotBadge[slot], false)
        set slot = slot + 1
    endloop
    // Hint plate above the ability row while editing.
    set WUI_HotkeyHint = WUI_Panel("WOSHotkeyHint", WUI_Root, 0.330, 0.022)
    call WUI_PlaceShift(WUI_HotkeyHint, 0.5465, 0.1095, 0.330, 0.022)
    call WUI_ThemeTexture(WUI_HotkeyHint, "UI\\WOS\\panel-soft.blp", 0, true)
    call BlzFrameSetEnable(WUI_HotkeyHint, false)
    set part = WUI_GoldFrame("WOSHotkeyHintEdge", WUI_HotkeyHint, 0.0030, 0.0070)
    set part = BlzCreateFrameByType("TEXT", "WOSHotkeyHintText", WUI_HotkeyHint, "", 0)
    call BlzFrameSetAllPoints(part, WUI_HotkeyHint)
    call BlzFrameSetTextAlignment(part, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
    call BlzFrameSetScale(part, 0.74)
    call WUI_ThemeText(part, WUI_GOLD + "HOTKEY MODE|r  " + WUI_TEXT + "click a skill or item, press a key  |  Esc cancel  |  Backspace remove  |  keyboard button = done|r")
    call BlzFrameSetEnable(part, false)
    call BlzFrameSetVisible(WUI_HotkeyHint, false)
    set part = null
endfunction

// One opaque native-family graphite surface (below native buttons), placed by
// its two corners. Context ids are fixed so every client allocates the same.
private function WUI_NativeSurface takes integer context, real left, real bottom, real right, real top returns framehandle
    local framehandle surface = WUI_ThemeCreateSimple("WOSNativeHUDSurface", WUI_SimpleRoot, context)
    local framehandle texture = BlzGetFrameByName("WOSNativeHUDTexture", context)
    local string background = WUI_PANEL_TEXTURE
    if context == 9050 then
        set background = "UI\\WOS\\hud-christmas.blp"
    elseif context == 9056 then
        set background = "UI\\WOS\\hud-side-christmas.blp"
    elseif context == 9051 then
        set background = "UI\\WOS\\hud-minimap-christmas.blp"
    endif
    call BlzFrameClearAllPoints(surface)
    call BlzFrameSetAbsPoint(surface, FRAMEPOINT_BOTTOMLEFT, left, bottom)
    call BlzFrameSetAbsPoint(surface, FRAMEPOINT_TOPRIGHT, right, top)
    call BlzFrameSetLevel(surface, 1)
    if texture != null then
        call WUI_ThemeTexture(texture, background, 0, true)
    endif
    call BlzFrameSetVisible(surface, true)
    set texture = null
    return surface
endfunction

private function WUI_NativeSlot takes integer context, real x, real y, real size returns framehandle
    local framehandle slot = WUI_ThemeCreateSimple("WOSNativeEmptyAbility", WUI_SimpleRoot, context)
    call WUI_PlaceShift(slot, x - WUI_HudShift, y, size, size)
    call BlzFrameSetLevel(slot, 1)
    return slot
endfunction

// Layout (4:3 units). Left to right: minimap block | portrait | stats | vitals +
// one ability row + pips | 3x2 items | gold + 3x2 toolbar. No transparent gaps:
// every section sits on the same graphite chassis, separated by thin dividers.

private function WUI_CreatePanelToggles takes nothing returns nothing
    local trigger events = CreateTrigger()
    local trigger pauseKey = null
    set WUI_MinimapToggle = WUI_ToggleButton("WOSHideMinimap", 0.17325, 0.0875, 0.011, "UI\\WOS\\minimap-hide-off.blp")
    call WUI_PlaceShiftLeft(WUI_MinimapToggle, 0.17325, 0.0875, 0.011, 0.011)
    call WUI_TooltipSized(WUI_MinimapToggle, "|cfff4f8fcHIDE MINIMAP|r|nHide or show the minimap and its controls.", 0.170, 0.047, 0.007, 0.007, 0.018)
    set WUI_InfoToggle = WUI_ToggleButton("WOSHideInfoPanel", 0.8290, 0.0055, 0.010, "UI\\WOS\\info-panel-hide-on.blp")
    // 09.12b: the toggle glides along with the sliding info shell.
    call WUI_AnimRegister(WUI_InfoToggle, 20)
    call WUI_AnimSetGlide(WUI_InfoToggle)
    call WUI_PlaceShift(WUI_InfoToggle, 0.8290, 0.0055, 0.010, 0.010)
    call WUI_TooltipSized(WUI_InfoToggle, "|cfff4f8fcHIDE INFO PANEL|r|nFold the utility panel. Gold moves to the inventory header. Click again to restore it.", 0.190, 0.070, 0.007, 0.007, 0.090)
    // 12.11: hero markers toggle (round icons / colour dots) above the terrain button, next to ally colours.
    // 13.12 UI Modern: stacked in the minimap's top-right corner (group 2: absolute).
    set WUI_MiniDotsToggle = WUI_ToggleButton("WOSMinimapDots", WUI_ALLY_COLOR_X, WUI_MINI_DOTS_Y, WUI_ALLY_COLOR_SIZE, "UI\\WOS\\glyph-minimap-icons.blp")
    call WUI_PlaceShiftGroup(WUI_MiniDotsToggle, WUI_ALLY_COLOR_X, WUI_MINI_DOTS_Y, WUI_ALLY_COLOR_SIZE, WUI_ALLY_COLOR_SIZE, 2)
    call WUI_TooltipSized(WUI_MiniDotsToggle, "|cfff4f8fcHERO MARKERS|r|nSwitch heroes on the minimap between round hero icons and classic colour dots. Your choice is saved with your settings.", 0.190, 0.060, 0.007, 0.007, 0.018)
    call BlzTriggerRegisterFrameEvent(events, WUI_MinimapToggle, FRAMEEVENT_CONTROL_CLICK)
    call BlzTriggerRegisterFrameEvent(events, WUI_InfoToggle, FRAMEEVENT_CONTROL_CLICK)
    call BlzTriggerRegisterFrameEvent(events, WUI_MiniDotsToggle, FRAMEEVENT_CONTROL_CLICK)
    // 15.11: stock pause view, top-left corner of the ability block (left of the HP/MP bars).
    set WUI_StockPauseToggle = WUI_ToggleButton("WOSStockPause", WUI_STOCK_PAUSE_X, WUI_STOCK_PAUSE_Y, WUI_STOCK_PAUSE_SIZE, "UI\\WOS\\glyph-pause-stock-off.blp")
    call WUI_PlaceShift(WUI_StockPauseToggle, WUI_STOCK_PAUSE_X, WUI_STOCK_PAUSE_Y, WUI_STOCK_PAUSE_SIZE, WUI_STOCK_PAUSE_SIZE)
    call WUI_TooltipSized(WUI_StockPauseToggle, "|cfff4f8fcSTOCK PAUSE VIEW|r|nWhile your hero is paused, every ability slot (Q W E R T F G) becomes a black cell like in stock Warcraft: no cooldown timers and no chains. Click again to restore the normal view. Saved with your settings.", 0.200, 0.072, 0.007, 0.007, 0.018)
    call BlzTriggerRegisterFrameEvent(events, WUI_StockPauseToggle, FRAMEEVENT_CONTROL_CLICK)
    call TriggerAddAction(events, function WUI_OnPanelToggle)
    // 15.12b: WUI_RecenterHud is added as a second action after WUI_SetHud exists.
    set WUI_PanelToggleTrig = events
    // 05.12 v5: Pause View hotkey (default U), rebound in Settings only.
    set pauseKey = CreateTrigger()
    call TriggerAddAction(pauseKey, function WUI_OnPauseViewKey)
    call WUI_RegisterHotkeyEx(WUI_HOTKEY_PAUSEVIEW, pauseKey, OSKEY_U, "U", false, WUI_HiddenHotkeyParent(), WUI_HiddenHotkeyParent(), false)
    set pauseKey = null
    set events = null
endfunction

private function WUI_CreateHUDChrome takes nothing returns nothing
    local framehandle panel
    local framehandle edge
    local integer slot = 0
    // Normal FRAMEs draw over native SIMPLEFRAME buttons. Their ornament center
    // must remain empty; opaque surfaces are created in the native family.
    if WUI_SimpleRoot != null and WUI_FrameDefinitionsReady then
        set WUI_NativeBack = WUI_NativeSurface(9050, WUI_CHASSIS_LEFT + WUI_HudLeft, 0.000, WUI_HUD_RIGHT + WUI_HudShift, WUI_CHASSIS_TOP)
        // 09.12d: below the empty item/ability cells (level 1). At the same level the
        // opaque gold panel drew over the cells (the winter HUD art let them show).
        call BlzFrameSetLevel(WUI_NativeBack, 0)
        set WUI_InfoBack = WUI_NativeSurface(9056, WUI_HUD_RIGHT + WUI_HudShift, 0.000, WUI_CHASSIS_RIGHT + WUI_HudShift, WUI_CHASSIS_TOP)
        call WUI_RegisterInfoPart(WUI_InfoBack)
        set edge = WUI_NativeSurface(9055, 0.000, 0.000, WUI_MINIMAP_RIGHT, WUI_MINIMAP_TOP)
        call WUI_ThemeTexture(BlzGetFrameByName("WOSNativeHUDTexture", 9055), "UI\\WOS\\minimap-background-black.blp", 0, true)
        call BlzFrameSetLevel(edge, 0)
        call WUI_RectShiftLeft(edge, 0.000, 0.000, WUI_MINIMAP_RIGHT, WUI_MINIMAP_TOP)
        call WUI_RegisterMinimapPart(edge)
        // Minimap block: fill only around the native minimap (never under it),
        // so the stock minimap keeps its own draw level.
        set edge = WUI_NativeSurface(9051, 0.004 + WUI_MINIMAP_SIZE, 0.000, WUI_MINIMAP_RIGHT, WUI_MINIMAP_TOP)
        call WUI_RectShiftLeft(edge, 0.004 + WUI_MINIMAP_SIZE, 0.000, WUI_MINIMAP_RIGHT, WUI_MINIMAP_TOP)
        call WUI_RegisterMinimapPart(edge)
        set edge = WUI_NativeSurface(9052, 0.000, 0.004 + WUI_MINIMAP_SIZE, 0.004 + WUI_MINIMAP_SIZE, WUI_MINIMAP_TOP)
        call WUI_RectShiftLeft(edge, 0.000, 0.004 + WUI_MINIMAP_SIZE, 0.004 + WUI_MINIMAP_SIZE, WUI_MINIMAP_TOP)
        call WUI_RegisterMinimapPart(edge)
        set edge = WUI_NativeSurface(9053, 0.000, 0.000, 0.004, 0.004 + WUI_MINIMAP_SIZE)
        call WUI_RectShiftLeft(edge, 0.000, 0.000, 0.004, 0.004 + WUI_MINIMAP_SIZE)
        call WUI_RegisterMinimapPart(edge)
        set edge = WUI_NativeSurface(9054, 0.004, 0.000, 0.004 + WUI_MINIMAP_SIZE, 0.004)
        call WUI_RectShiftLeft(edge, 0.004, 0.000, 0.004 + WUI_MINIMAP_SIZE, 0.004)
        call WUI_RegisterMinimapPart(edge)
        loop
            exitwhen slot >= 7
            set WUI_EmptyAbility[slot] = WUI_NativeSlot(9060 + slot, WUI_AbilityX(slot), WUI_AbilityY(slot), WUI_ICON_SIZE)
            call BlzFrameSetVisible(WUI_EmptyAbility[slot], WUI_CompactCommands)
            set slot = slot + 1
        endloop
        // Recessed empty item cells below the six native item buttons.
        set slot = 0
        loop
            exitwhen slot >= 6
            set edge = WUI_NativeSlot(9070 + slot, WUI_ItemX(slot), WUI_ItemY(slot), WUI_ITEM_SIZE)
            set WUI_EmptyItem[slot] = edge
            set slot = slot + 1
        endloop
    endif
    // Transparent normal-family ornaments only (never opaque over native buttons).
    set panel = WUI_Passive("WOSHUDSurface", WUI_Root)
    call BlzFrameClearAllPoints(panel)
    call BlzFrameSetAbsPoint(panel, FRAMEPOINT_BOTTOMLEFT, WUI_CHASSIS_LEFT + WUI_HudLeft, 0.000)
    call BlzFrameSetAbsPoint(panel, FRAMEPOINT_TOPRIGHT, WUI_HUD_RIGHT + WUI_HudShift, WUI_CHASSIS_TOP)
    call BlzFrameSetEnable(panel, false)
    set edge = WUI_OrnateBorderEx("WOSHUDMetal", panel, 0.022, 33)
    set WUI_HudPanel = panel
    set WUI_InfoChrome = WUI_Passive("WOSInfoChrome", WUI_Root)
    call BlzFrameSetEnable(WUI_InfoChrome, false)
    call BlzFrameSetAbsPoint(WUI_InfoChrome, FRAMEPOINT_BOTTOMLEFT, WUI_HUD_RIGHT + WUI_HudShift, 0.000)
    call BlzFrameSetAbsPoint(WUI_InfoChrome, FRAMEPOINT_TOPRIGHT, WUI_CHASSIS_RIGHT + WUI_HudShift, WUI_CHASSIS_TOP)
    set edge = WUI_OrnateBorderEx("WOSInfoMetal", WUI_InfoChrome, 0.022, 26)
    call WUI_RegisterInfoPart(WUI_InfoChrome)
    // 14.12 UI Modern feedback 4: stats plate | portrait (moves with the plate).
    set edge = WUI_Divider("WOSHUDDivider", panel, 0.3340, 0.047, 0.064, true)
    call WUI_PlaceShift(edge, 0.3340, 0.047, 0.004, 0.064)
    // Inventory dividers reach down past the lowered bottom item row.
    set edge = WUI_Divider("WOSHUDDivider", panel, WUI_HUD_RIGHT, 0.0435, 0.068, true)
    call WUI_PlaceShift(edge, WUI_HUD_RIGHT, 0.0435, 0.004, 0.068)
    // 15.12: vitals + ability row | inventory (themed like stats | portrait).
    set edge = WUI_Divider("WOSHUDDivider", panel, WUI_ITEM_DIVIDER_X, 0.0435, 0.068, true)
    call WUI_PlaceShift(edge, WUI_ITEM_DIVIDER_X, 0.0435, 0.004, 0.068)
    set edge = WUI_Divider("WOSHUDDivider", WUI_InfoChrome, 0.7790, 0.0655, 0.084, false)
    call WUI_PlaceShift(edge, 0.7790, 0.0655, 0.084, 0.004)
    set WUI_InfoDivider = edge
    // "INVENTORY" title with gold flourishes above the 3x2 item grid.
    set edge = BlzCreateFrameByType("TEXT", "WOSInventoryTitle", panel, "", 0)
    set WUI_InventoryTitle = edge
    // Scale also shrinks the box, so size / scale keeps a .068 wide label.
    // Right part of the header: the Autobuy toggle sits on the left.
    call WUI_PlaceShift(edge, WUI_ITEM_X + 0.0163, 0.0855, 0.046 / 0.58, 0.011 / 0.58)
    call BlzFrameSetScale(edge, 0.58)
    call BlzFrameSetTextAlignment(edge, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
    call WUI_ThemeText(edge, "|cffe9cf8fINVENTORY|r")
    call BlzFrameSetEnable(edge, false)
    set panel = WUI_Passive("WOSMinimapSurface", WUI_MinimapOwner)
    call WUI_RectShiftLeft(panel, 0.000, 0.000, WUI_MINIMAP_RIGHT, WUI_MINIMAP_TOP)
    call BlzFrameSetEnable(panel, false)
    call WUI_RegisterMinimapPart(panel)
    set edge = WUI_OrnateBorderPathEx("WOSMinimapMetal", panel, 0.024, 7, "UI\\WOS\\minimap-frame-")
    set WUI_MinimapStub = BlzCreateFrameByType("BACKDROP", "WOSMinimapStub", panel, "", 0)
    call WUI_RectShiftLeft(WUI_MinimapStub, 0.004, 0.004, 0.004 + WUI_MINIMAP_SIZE, 0.004 + WUI_MINIMAP_SIZE)
    call WUI_ThemeTexture(WUI_MinimapStub, "war3mapImported\\war3mapMapTrue.blp", 0, true)
    call BlzFrameSetEnable(WUI_MinimapStub, false)
    call BlzFrameSetVisible(WUI_MinimapStub, WUI_OriginHidden and WUI_MinimapShown())
    // Ally-colour button skin: passive backdrops only, so clicks and the
    // stock tooltip still belong to the native button underneath.
    set edge = WUI_Piece("WOSAllyColorFill", panel, WUI_FILL_NORMAL)
    call WUI_PlaceShiftGroup(edge, WUI_ALLY_COLOR_X, WUI_ALLY_COLOR_Y, WUI_ALLY_COLOR_SIZE, WUI_ALLY_COLOR_SIZE, 2)
    set edge = WUI_Piece("WOSAllyColorGlyph", panel, "UI\\WOS\\glyph-allycolor.blp")
    call WUI_PlaceShiftGroup(edge, WUI_ALLY_COLOR_X, WUI_ALLY_COLOR_Y, WUI_ALLY_COLOR_SIZE - 0.003, WUI_ALLY_COLOR_SIZE - 0.003, 2)
    set WUI_AllyColorGlyph = edge
    set edge = WUI_Passive("WOSAllyColorEdgeOwner", panel)
    call WUI_PlaceShiftGroup(edge, WUI_ALLY_COLOR_X, WUI_ALLY_COLOR_Y, WUI_ALLY_COLOR_SIZE, WUI_ALLY_COLOR_SIZE, 2)
    call BlzFrameSetEnable(edge, false)
    set edge = WUI_GoldFrame("WOSAllyColorEdge", edge, 0.0026, 0.0050)
    set edge = WUI_Piece("WOSTerrainFill", panel, WUI_FILL_NORMAL)
    call WUI_PlaceShiftGroup(edge, WUI_ALLY_COLOR_X, WUI_TERRAIN_Y, WUI_ALLY_COLOR_SIZE, WUI_ALLY_COLOR_SIZE, 2)
    set edge = WUI_Piece("WOSTerrainGlyph", panel, "UI\\WOS\\minimap-terrain.blp")
    call WUI_PlaceShiftGroup(edge, WUI_ALLY_COLOR_X, WUI_TERRAIN_Y, WUI_ALLY_COLOR_SIZE - 0.003, WUI_ALLY_COLOR_SIZE - 0.003, 2)
    set edge = WUI_Passive("WOSTerrainEdgeOwner", panel)
    call WUI_PlaceShiftGroup(edge, WUI_ALLY_COLOR_X, WUI_TERRAIN_Y, WUI_ALLY_COLOR_SIZE, WUI_ALLY_COLOR_SIZE, 2)
    set edge = WUI_GoldFrame("WOSTerrainEdge", edge, 0.0026, 0.0050)
    if WUI_Terrain != null then
        call WUI_Tooltip(WUI_Terrain, "|cfff4f8fcMINIMAP TERRAIN|r|nToggle terrain background on the minimap.")
    endif
    call WUI_CreatePanelToggles()
    call WUI_ApplyPanelPreferences()
    set panel = null
    set edge = null
endfunction

private function WUI_TryNativeLayout takes nothing returns nothing
    call WUI_InstallNativeLayout()
    if WUI_NativeReady then
        call PauseTimer(WUI_NativeTimer)
        call WUI_LayoutCommands(WUI_CompactCommands)
    endif
endfunction

function WUI_StartNativeLayout takes nothing returns nothing
    call WUI_TryNativeLayout()
    if not WUI_NativeReady then
        call TimerStart(WUI_NativeTimer, 0.25, true, function WUI_TryNativeLayout)
    endif
endfunction

// Hero-pick/draft owners call BlzHideOriginFrames(false) when returning to play.
// That engine call restores stock bars too; reapply the compact skin afterwards.
// Synced call (Systems1 HideBottomUI): every client runs it, only the given
// player's client re-applies its own presentation (cached frames only, no
// lookups, no handle creation).
function WUI_RestoreCompactNative takes player p returns nothing
    local integer i = 0
    if not WUI_NativeReady or GetLocalPlayer() != p then
        return
    endif
    if WUI_Console != null then
        call BlzFrameSetVisible(WUI_Console, false)
    endif
    if WUI_TopConsole != null then
        call BlzFrameSetVisible(WUI_TopConsole, false)
    endif
    if WUI_BottomConsole != null then
        call BlzFrameSetVisible(WUI_BottomConsole, false)
    endif
    if WUI_Resource != null then
        call WUI_ParkResourceBar()
    endif
    if WUI_HeroBar != null then
        call BlzFrameSetVisible(WUI_HeroBar, false)
    endif
    if WUI_Portrait != null then
        call WUI_PinNativePortrait()
        call BlzFrameSetVisible(WUI_Portrait, WUI_PortraitShown)
    endif
    call BlzFrameSetVisible(WUI_CommandBar, true)
    call BlzFrameSetVisible(WUI_NativeDetailParent, true)
    call WUI_HideNativeDeadZone()
    // The engine re-shows the minimap buttons with the origin frames.
    set i = 0
    loop
        exitwhen i >= 5
        if WUI_MinimapButton[i] != null then
            call BlzFrameSetVisible(WUI_MinimapButton[i], i == WUI_ALLY_COLOR_BUTTON or i == 1)
        endif
        set i = i + 1
    endloop
    if WUI_AllyColor != null then
        call WUI_Place(WUI_AllyColor, WUI_ALLY_COLOR_X + WUI_HudCenterDX, WUI_ALLY_COLOR_Y, WUI_ALLY_COLOR_SIZE, WUI_ALLY_COLOR_SIZE)
    endif
    if WUI_Terrain != null then
        call WUI_Place(WUI_Terrain, WUI_ALLY_COLOR_X + WUI_HudCenterDX, WUI_TERRAIN_Y, WUI_ALLY_COLOR_SIZE, WUI_ALLY_COLOR_SIZE)
    endif
    if WUI_NativeBack != null then
        call BlzFrameSetVisible(WUI_NativeBack, true)
    endif
    call WUI_LayoutCommands(WUI_CompactCommands)
    call WUI_ApplyPanelPreferences()
endfunction

private function WUI_CreateControls takes nothing returns nothing
    local integer i = 0
    local framehandle text
    local framehandle back
    local framehandle label
    local trigger events = CreateTrigger()
    set WUI_InfoOwner = WUI_Passive("WOSInfoOwner", WUI_Root)
    call WUI_Place(WUI_InfoOwner, 0.00, 0.00, 0.0001, 0.0001)
    call BlzFrameSetEnable(WUI_InfoOwner, true)
    call WUI_RegisterInfoPart(WUI_InfoOwner)
    set WUI_MinimapOwner = WUI_Passive("WOSMinimapOwner", WUI_Root)
    call WUI_Place(WUI_MinimapOwner, 0.00, 0.00, 0.0001, 0.0001)
    call BlzFrameSetEnable(WUI_MinimapOwner, true)
    call WUI_RegisterMinimapPart(WUI_MinimapOwner)
    set WUI_Console = BlzGetFrameByName("ConsoleUIBackdrop", 0)
    set WUI_TopConsole = BlzGetFrameByName("ConsoleTopBar", 0)
    set WUI_BottomConsole = BlzGetFrameByName("ConsoleBottomBar", 0)
    set WUI_NativeTooltip = BlzGetOriginFrame(ORIGIN_FRAME_UBERTOOLTIP, 0)
    // Keep the engine-owned unit-message region untouched (CP55 crash dumps).
    // Pick/ban announcements use our TEXT frames in WUI_CreateFeed instead.
    set WUI_Portrait = BlzGetOriginFrame(ORIGIN_FRAME_PORTRAIT, 0)
    set WUI_Resource = BlzGetFrameByName("ResourceBarFrame", 0)
    set WUI_ResourceText[0] = BlzGetFrameByName("ResourceBarGoldText", 0)
    set WUI_ResourceText[1] = BlzGetFrameByName("ResourceBarLumberText", 0)
    set WUI_ResourceText[2] = BlzGetFrameByName("ResourceBarSupplyText", 0)
    set WUI_ResourceText[3] = BlzGetFrameByName("ResourceBarUpkeepText", 0)
    call WUI_CacheResourceMouse()
    set WUI_HeroBar = BlzGetOriginFrame(ORIGIN_FRAME_HERO_BAR, 0)
    set WUI_SystemBar = BlzGetFrameByName("UpperButtonBarFrame", 0)
    set i = 0
    loop
        exitwhen i >= 7
        set WUI_HeroButton[i] = BlzGetOriginFrame(ORIGIN_FRAME_HERO_BUTTON, i)
        set i = i + 1
    endloop
    set i = 0
    loop
        exitwhen i >= 5
        set WUI_MinimapButton[i] = BlzGetOriginFrame(ORIGIN_FRAME_MINIMAP_BUTTON, i)
        set i = i + 1
    endloop
    set WUI_MinimapNative = BlzGetOriginFrame(ORIGIN_FRAME_MINIMAP, 0)
    call WUI_FitMinimap()
    set WUI_MinimapPlane = WUI_Passive("WOSMinimapPlane", WUI_MinimapOwner)
    call WUI_RectShiftLeft(WUI_MinimapPlane, 0.004, 0.004, 0.004 + WUI_MINIMAP_SIZE, 0.004 + WUI_MINIMAP_SIZE)
    call BlzFrameSetEnable(WUI_MinimapPlane, false)
    call BlzFrameSetVisible(WUI_MinimapPlane, not WUI_OriginHidden)
    set WUI_Terrain = WUI_MinimapButton[1]
    set WUI_Buffs = BlzGetOriginFrame(ORIGIN_FRAME_UNIT_PANEL_BUFF_BAR, 0)
    // A native SimpleFontString cannot safely receive visibility/alpha calls.
    set label = BlzGetOriginFrame(ORIGIN_FRAME_UNIT_PANEL_BUFF_BAR_LABEL, 0)
    if label != null then
        call WUI_ThemeText(label, "")
    endif
    if WUI_SimpleRoot != null then
        if BlzFrameGetChildrenCount(WUI_SimpleRoot) > 5 then
            set WUI_DeadZone = BlzFrameGetChild(WUI_SimpleRoot, 5)
        endif
    endif
    call WUI_CacheNativeSlots()
    set i = 0
    loop
        exitwhen i >= 4
        set WUI_System[i] = BlzGetOriginFrame(ORIGIN_FRAME_SYSTEM_BUTTON, i)
        set i = i + 1
    endloop
    set WUI_LeftStrip = WUI_Panel("WOSLeftStrip", WUI_Root, 0.240, 0.026)
    call BlzFrameSetLevel(WUI_LeftStrip, 0)
    call BlzFrameSetEnable(WUI_LeftStrip, false)
    call WUI_MinimalEdge(WUI_LeftStrip)
    // One passive graphite strip integrates menu, stats, link and music.
    set back = WUI_Panel("WOSTopActionsPanel", WUI_Root, 0.180, 0.072)
    // 13.12 UI Modern: a slim strip under the single icon row.
    call WUI_PlaceRight(back, (WUI_TOP_ICON_FIRST + 0.013) * 0.50, WUI_TOP_ICON_Y, WUI_TOP_ICON_FIRST + 0.013, WUI_TOP_ICON_SIZE + 0.006)
    call BlzFrameSetLevel(back, WUI_TOP_STRIP_LEVEL)
    call BlzFrameSetEnable(back, false)
    call WUI_RegisterTopControl(back)
    // Checkpoint 26b: quiet edge like the text buttons below it.
    call WUI_MinimalEdge(back)
    set WUI_Menu = WUI_TextButton("WOSCompactMenu", WUI_Root, "Menu", 0.056, 0.015)
    if WUI_FrameDefinitionsReady then
        set WUI_MenuPushed = BlzGetFrameByName("WOSTextButtonPushed", 7000 + WUI_TextButtonCount)
        set WUI_MenuHoverArt = BlzGetFrameByName("WOSTextButtonHover", 7000 + WUI_TextButtonCount)
    endif
    set WUI_MenuBack = LoadFrameHandle(WUI_ButtonStyle, GetHandleId(WUI_Menu), 0)
    call BlzFrameSetVisible(WUI_MenuBack, false)
    call BlzFrameSetVisible(LoadFrameHandle(WUI_ButtonStyle, GetHandleId(WUI_Menu), 2), false)
    set WUI_MenuCompactStyle = WUI_Passive("WOSCompactMenuStyle", WUI_Menu)
    call BlzFrameSetAllPoints(WUI_MenuCompactStyle, WUI_Menu)
    call BlzFrameSetEnable(WUI_MenuCompactStyle, false)
    call WUI_MinimalEdge(WUI_MenuCompactStyle)
    call BlzFrameSetVisible(WUI_MenuCompactStyle, false)
    call WUI_PlaceRight(WUI_Menu, 0.162, 0.579, 0.035, 0.042)
    set text = LoadFrameHandle(WUI_ButtonStyle, GetHandleId(WUI_Menu), 1)
    set WUI_MenuLabel = text
    call BlzFrameClearAllPoints(text)
    call BlzFrameSetPoint(text, FRAMEPOINT_CENTER, WUI_Menu, FRAMEPOINT_CENTER, 0.00, -0.0135 / 0.62)
    call BlzFrameSetSize(text, 0.035 / 0.62, 0.010 / 0.62)
    call BlzFrameSetTextAlignment(text, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
    call WUI_ThemeText(text, WUI_GOLD + "Menu|r")
    call BlzFrameSetScale(text, 0.62)
    call BlzFrameSetEnable(text, false)
    // Active (open) look: warm gold plate behind the glyph + label.
    set WUI_MenuActive = BlzCreateFrameByType("BACKDROP", "WOSMenuActive", WUI_Menu, "", 0)
    call BlzFrameSetAllPoints(WUI_MenuActive, WUI_Menu)
    call WUI_ThemeTexture(WUI_MenuActive, "UI\\WOS\\learn-glow.blp", 0, true)
    call BlzFrameSetEnable(WUI_MenuActive, false)
    call BlzFrameSetVisible(WUI_MenuActive, false)
    // Checkpoint 22: gold glyph like Stats / Link / Music next to it.
    set back = BlzCreateFrameByType("BACKDROP", "WOSMenuGlyphIcon", WUI_Menu, "", 0)
    set WUI_MenuIcon = back
    call BlzFrameSetPoint(back, FRAMEPOINT_CENTER, WUI_Menu, FRAMEPOINT_CENTER, 0.00, 0.006)
    call BlzFrameSetSize(back, 0.024, 0.024)
    call WUI_ThemeTexture(back, "UI\\WOS\\glyph-menu.blp", 0, true)
    call BlzFrameSetEnable(back, false)
    set i = 0
    loop
        exitwhen i >= 4
        set text = BlzCreateFrameByType("TEXT", "WOSTopActionLabel", WUI_Root, "", i)
        call WUI_RegisterTopControl(text)
        call WUI_PlaceRight(text, WUI_TopActionOffset(i + 1), WUI_TOP_ICON_Y - 0.0195, 0.034 / 0.62, 0.010 / 0.62)
        call BlzFrameSetLevel(text, WUI_TOP_STRIP_LEVEL + 1)
        call BlzFrameSetScale(text, 0.62)
        call BlzFrameSetTextAlignment(text, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
        call BlzFrameSetEnable(text, false)
        // 13.12 UI Modern: icons only (names live in the tooltips); the label
        // frames stay as the help targets right under the icons.
        if i == 0 then
            // Help points at the visible word, below the icon/button hit box.
            call WUI_RegisterHelpTarget(1, text)
        elseif i == 2 then
            call WUI_RegisterHelpTarget(4, text)
        endif
        call WUI_ThemeText(text, "")
        set i = i + 1
    endloop
    // Stats = the F2 statistics window (Scoreboard registers the click).
    set WUI_StatsButton = BlzCreateFrameByType("BUTTON", "WOSTopStatsButton", WUI_Root, "WOSIconButtonTemplate", 0)
    call WUI_RegisterTopControl(WUI_StatsButton)
    call WUI_PlaceRight(WUI_StatsButton, WUI_TopActionOffset(1), WUI_TOP_ICON_Y, WUI_TOP_ICON_SIZE, WUI_TOP_ICON_SIZE)
    call BlzFrameSetLevel(WUI_StatsButton, WUI_TOP_STRIP_LEVEL + 1)
    call WUI_TopIconTile(WUI_StatsButton)
    set back = BlzCreateFrameByType("BACKDROP", "WOSTopStatsIcon", WUI_StatsButton, "", 0)
    call WUI_TopIconInset(WUI_StatsButton, back)
    call WUI_ThemeTexture(back, "UI\\WOS\\glyph-stats.blp", 0, true)
    call BlzFrameSetEnable(back, false)
    // The F2 badge is the rebindable hotkey badge (Scoreboard registers it).
    call WUI_TooltipBelowLeft(WUI_StatsButton, "|cfff4f8fcSTATISTICS|r|nDamage, healing and items of every player.")
    // Drawer handle: a small styled tab sitting on the chassis top rail.
    set WUI_Orders = WUI_TextButton("WOSOrderDrawer", WUI_Root, "Orders", 0.056, 0.014)
    call WUI_PlaceShift(WUI_Orders, 0.6025, 0.1015, 0.056, 0.014)
    call WUI_SetButtonTextScale(WUI_Orders, 0.72)
    call WUI_SetButtonCaption(WUI_Orders, WUI_GOLD + "Orders")
    call BlzFrameSetVisible(WUI_Orders, WUI_SHOW_ORDERS)
    // 03.12: top-right Menu button hidden (WUI_MENU_ROW); its events stay off.
    if not WUI_MENU_ROW then
        call BlzTriggerRegisterFrameEvent(events, WUI_Menu, FRAMEEVENT_CONTROL_CLICK)
        call BlzTriggerRegisterFrameEvent(events, WUI_Menu, FRAMEEVENT_MOUSE_ENTER)
        call BlzTriggerRegisterFrameEvent(events, WUI_Menu, FRAMEEVENT_MOUSE_LEAVE)
    endif
    call BlzTriggerRegisterFrameEvent(events, WUI_Orders, FRAMEEVENT_CONTROL_CLICK)
    call TriggerAddAction(events, function WUI_ControlClick)
    set i = 0
    loop
        exitwhen i >= 4
        call WUI_Place(WUI_System[i], -0.20, -0.20, 0.110, 0.021)
        set i = i + 1
    endloop
    // Native-family skins (WOSControls.fdf) sit above the stock buttons; they
    // have no button, so clicks still reach the real Menu/Allies/Log buttons.
    set i = 0
    loop
        exitwhen i >= 3
        set WUI_MenuSkin[i] = null
        if WUI_SimpleRoot != null and WUI_FrameDefinitionsReady then
            set WUI_MenuSkin[i] = WUI_ThemeCreateSimple("WOSNativeMenuSkin", WUI_SimpleRoot, 9080 + i)
        endif
        if WUI_MenuSkin[i] != null then
            call WUI_Place(WUI_MenuSkin[i], WUI_ScreenRight() - 0.090, WUI_MenuRowY(i), 0.160, 0.0200)
            call BlzFrameSetLevel(WUI_MenuSkin[i], 8)
            // Each row is a separate bevelled button (8:1 art, no stretching).
            call WUI_ThemeTexture(BlzGetFrameByName("WOSNativeMenuSkinEdge", 9080 + i), "UI\\WOS\\menu-row.blp", 0, true)
            set WUI_MenuSkinFill[i] = BlzGetFrameByName("WOSNativeMenuSkinFill", 9080 + i)
            set WUI_MenuSkinText[i] = BlzGetFrameByName("WOSNativeMenuSkinText", 9080 + i)
            set text = WUI_MenuSkinText[i]
            if i == 0 then
                call WUI_ThemeText(text, "Menu  |cfff4f8fc[F10]|r")
            elseif i == 1 then
                call WUI_ThemeText(text, "Allies  |cfff4f8fc[F11]|r")
            else
                call WUI_ThemeText(text, "Log  |cfff4f8fc[F12]|r")
            endif
            call BlzFrameSetVisible(WUI_MenuSkin[i], false)
        endif
        // FRAME twin (passive: clicks still reach the stock button below).
        set WUI_MenuSkinF[i] = BlzCreateFrameByType("BACKDROP", "WOSMenuSkinFrame", WUI_Root, "", i)
        call WUI_Place(WUI_MenuSkinF[i], WUI_ScreenRight() - 0.090, WUI_MenuRowY(i), 0.160, 0.0200)
        call WUI_ThemeTexture(WUI_MenuSkinF[i], WUI_FILL_NORMAL, 0, true)
        call BlzFrameSetLevel(WUI_MenuSkinF[i], 45)
        call BlzFrameSetEnable(WUI_MenuSkinF[i], false)
        set label = BlzCreateFrameByType("BACKDROP", "WOSMenuSkinFrameEdge", WUI_MenuSkinF[i], "", i)
        call BlzFrameSetAllPoints(label, WUI_MenuSkinF[i])
        call WUI_ThemeTexture(label, "UI\\WOS\\menu-row.blp", 0, true)
        call BlzFrameSetEnable(label, false)
        set label = BlzCreateFrameByType("TEXT", "WOSMenuSkinFrameText", WUI_MenuSkinF[i], "", i)
        call BlzFrameSetAllPoints(label, WUI_MenuSkinF[i])
        call BlzFrameSetTextAlignment(label, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
        call BlzFrameSetScale(label, 0.95)
        call BlzFrameSetEnable(label, false)
        if i == 0 then
            call WUI_ThemeText(label, WUI_TEXT + "Menu  |cfff4f8fc[F10]|r")
        elseif i == 1 then
            call WUI_ThemeText(label, WUI_TEXT + "Allies  |cfff4f8fc[F11]|r")
        else
            call WUI_ThemeText(label, WUI_TEXT + "Log  |cfff4f8fc[F12]|r")
        endif
        call BlzFrameSetVisible(WUI_MenuSkinF[i], false)
        set i = i + 1
    endloop
    // 03.12: permanent Menu / Allies / Log row in the DAMAGE STATS style
    // (fill + minimal edge). Forward clicks to the real system controls.
    if WUI_MENU_ROW then
        set events = CreateTrigger()
        call TriggerAddAction(events, function WUI_MenuRowClick)
        set i = 0
        loop
            exitwhen i >= 3
            set WUI_MenuRowState[i] = -1
            // 10.12: BUTTON hit area again (the 09.12b passive FRAME blocked the
            // stock button below); the click is forwarded in WUI_MenuRowClick.
            set WUI_MenuRowButton[i] = BlzCreateFrameByType("BUTTON", "WOSMenuRowButton", WUI_Root, "", i)
            call BlzFrameSetLevel(WUI_MenuRowButton[i], 45)
            call BlzTriggerRegisterFrameEvent(events, WUI_MenuRowButton[i], FRAMEEVENT_CONTROL_CLICK)
            set WUI_MenuRowSkin[i] = BlzCreateFrameByType("BACKDROP", "WOSMenuRowSkin", WUI_MenuRowButton[i], "", i)
            call BlzFrameSetAllPoints(WUI_MenuRowSkin[i], WUI_MenuRowButton[i])
            call WUI_ThemeTexture(WUI_MenuRowSkin[i], WUI_FILL_NORMAL, 0, true)
            call BlzFrameSetLevel(WUI_MenuRowSkin[i], 45)
            call BlzFrameSetEnable(WUI_MenuRowSkin[i], false)
            call WUI_MinimalEdge(WUI_MenuRowSkin[i])
            set label = BlzCreateFrameByType("TEXT", "WOSMenuRowText", WUI_MenuRowSkin[i], "", i)
            set WUI_MenuRowText[i] = label
            call BlzFrameSetAllPoints(label, WUI_MenuRowSkin[i])
            call BlzFrameSetTextAlignment(label, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
            call BlzFrameSetEnable(label, false)
            if WUI_System[i] != null then
                call BlzFrameSetVisible(WUI_System[i], true)
                // Stock caption ("Log [F12]") spilled around the skin at start.
                call WUI_ThemeText(WUI_System[i], "")
            endif
            set i = i + 1
        endloop
        call WUI_LayoutMenuRow()
        call WUI_RefreshMenuRow()
        call TimerStart(CreateTimer(), 0.10, true, function WUI_MenuRowStartupTick)
    endif
    // One native-family surface under the three rows (native buttons draw
    // above it), flush ornate rails outside and thin dividers between rows.
    if WUI_SimpleRoot != null and WUI_FrameDefinitionsReady then
        set WUI_MenuDrop = WUI_NativeSurface(9090, WUI_ScreenRight() - 0.180, WUI_MenuRowY(2) - 0.0145, WUI_ScreenRight(), WUI_MENU_DROP_TOP)
        call BlzFrameSetLevel(WUI_MenuDrop, 1)
        call BlzFrameSetVisible(WUI_MenuDrop, false)
    endif
    set WUI_MenuDropMetal = WUI_Passive("WOSMenuDropFrame", WUI_Root)
    call BlzFrameClearAllPoints(WUI_MenuDropMetal)
    call BlzFrameSetAbsPoint(WUI_MenuDropMetal, FRAMEPOINT_BOTTOMLEFT, WUI_ScreenRight() - 0.180, WUI_MenuRowY(2) - 0.0145)
    call BlzFrameSetAbsPoint(WUI_MenuDropMetal, FRAMEPOINT_TOPRIGHT, WUI_ScreenRight(), WUI_MENU_DROP_TOP)
    call BlzFrameSetEnable(WUI_MenuDropMetal, false)
    // Same quiet edge as the top-right action block above it.
    call WUI_MinimalEdge(WUI_MenuDropMetal)
    call BlzFrameSetVisible(WUI_MenuDropMetal, false)
    // Clear inherited text-button anchors before the first visible frame.
    // Use the same cached renderer as subsequent Hide UI transitions.
    call WUI_LayoutPersistentMenu(WUI_TopVisible)
    set text = null
    set back = null
    set label = null
    set events = null
endfunction

// Only for a solo session: Player 1 is the one human player in the game.
private function WUI_RestartAllowed takes nothing returns boolean
    local integer i = 1
    if not WUI_SHOW_RESTART or GetPlayerSlotState(Player(0)) != PLAYER_SLOT_STATE_PLAYING or GetPlayerController(Player(0)) != MAP_CONTROL_USER then
        return false
    endif
    loop
        exitwhen i >= bj_MAX_PLAYERS
        if GetPlayerSlotState(Player(i)) == PLAYER_SLOT_STATE_PLAYING and GetPlayerController(Player(i)) == MAP_CONTROL_USER then
            return false
        endif
        set i = i + 1
    endloop
    return true
endfunction

// Restart the map (stock RestartGame, no score screen).
private function WUI_RestartClick takes nothing returns nothing
    if GetTriggerPlayer() != Player(0) or not WUI_RestartAllowed() then
        call WUI_ReleaseClickFocus()
        return
    endif
    if GetLocalPlayer() == GetTriggerPlayer() then
        call BlzFrameSetEnable(WUI_Restart, false)
    endif
    // Restart replaces the entire UI: release the live button before handing off.
    call WUI_ReleaseClickFocus()
    call RestartGame(false)
endfunction

private function WUI_CreateRestart takes nothing returns nothing
    local trigger click
    // Synced condition (same on every client), so the frame is created only
    // in a solo game of Player 1 and never shows for anybody else.
    if not WUI_RestartAllowed() then
        return
    endif
    set WUI_Restart = WUI_TextButton("WOSRestartButton", WUI_Root, "Restart", 0.030, 0.010)
    call WUI_DockLeftAction(WUI_Restart, 5)
    call WUI_SetButtonTextScale(WUI_Restart, 0.56)
    call WUI_SetButtonCaption(WUI_Restart, WUI_GOLD + "Restart")
    call WUI_TooltipBelow(WUI_Restart, "|cfff4f8fcRESTART|r|nRestart map.|nRestart works only in single-player mode.")
    // Solo Restart remains available when the top UI is folded.
    set click = CreateTrigger()
    call BlzTriggerRegisterFrameEvent(click, WUI_Restart, FRAMEEVENT_CONTROL_CLICK)
    call TriggerAddAction(click, function WUI_RestartClick)
    set click = null
endfunction

private function WUI_TestClick takes nothing returns nothing
    call WUI_CloseSettingsFor(GetTriggerPlayer())
    if GetLocalPlayer() == GetTriggerPlayer() then
        set WUI_TestOpen = not WUI_TestOpen
        // 09.12b: the layout first (Game Info / hero panels glide), then the panel
        // drops from under the TEST COMMANDS bar or rises back under it (09.12c).
        call WUI_LayoutRightColumn()
        call WUI_AnimSetVisible(WUI_TestPanel, WUI_TestOpen)
    endif
    call WUI_ReleaseClickFocus()
endfunction

function WUI_ShowTestHelp takes boolean enabled returns nothing
    set WUI_TestEnabled = enabled
    call WUI_RefreshHelpVisibility()
endfunction

// Visible characters of a line (colour codes skipped) -> wrapped rows.
private function WUI_TestRows takes string line returns integer
    local integer i = 0
    local integer length = StringLength(line)
    local integer visible = 0
    loop
        exitwhen i >= length
        if SubString(line, i, i + 2) == "|c" then
            set i = i + 10
        elseif SubString(line, i, i + 2) == "|r" then
            set i = i + 2
        else
            set visible = visible + 1
            set i = i + 1
        endif
    endloop
    if visible <= WUI_TEST_CHARS then
        return 1
    endif
    return (visible + WUI_TEST_CHARS - 1) / WUI_TEST_CHARS
endfunction

private function WUI_TestSplit takes integer page returns nothing
    local string text = WUI_TestPage[page]
    local integer i = 0
    local integer start = 0
    local integer count = 0
    local integer length = StringLength(text)
    loop
        exitwhen i > length
        if i == length or SubString(text, i, i + 2) == "|n" then
            set WUI_TestLine[page * 40 + count] = SubString(text, start, i)
            set count = count + 1
            set i = i + 2
            set start = i
        else
            set i = i + 1
        endif
        exitwhen count >= 40
    endloop
    set WUI_TestLineCount[page] = count
endfunction

// Largest first line that still lets the rest of the page fit.
private function WUI_TestMaxOffset takes integer page returns integer
    local integer i = WUI_TestLineCount[page] - 1
    local integer rows = 0
    loop
        exitwhen i < 0
        set rows = rows + WUI_TestRows(WUI_TestLine[page * 40 + i])
        if rows > WUI_TEST_ROWS then
            return i + 1
        endif
        set i = i - 1
    endloop
    return 0
endfunction

// Local presentation only.
private function WUI_TestRender takes nothing returns nothing
    local integer page = WUI_TestPageIndex
    local integer maximum = WUI_TestMaxOffset(page)
    local integer i
    local integer rows = 0
    local string text = ""
    set WUI_TestOffset = IMaxBJ(0, IMinBJ(WUI_TestOffset, maximum))
    set i = WUI_TestOffset
    loop
        exitwhen i >= WUI_TestLineCount[page]
        set rows = rows + WUI_TestRows(WUI_TestLine[page * 40 + i])
        exitwhen rows > WUI_TEST_ROWS and i > WUI_TestOffset
        if i > WUI_TestOffset then
            set text = text + "|n"
        endif
        set text = text + WUI_TestLine[page * 40 + i]
        set i = i + 1
    endloop
    call WUI_SetText(WUI_TestText, text)
    call WUI_SetText(WUI_TestPageLabel, I2S(page + 1) + " / " + I2S(WUI_TEST_PAGES) + "  -  mouse wheel: scroll")
    if WUI_TestSlider != null then
        call WUI_Show(WUI_TestSlider, maximum > 0)
        if maximum > 0 then
            set WUI_TestEcho = WUI_TestEcho + WUI_SliderSet(WUI_TestSlider, 0.00, I2R(maximum), I2R(maximum - WUI_TestOffset))
        endif
    endif
endfunction

// 09.12b, local (wipe midpoint): draw the page chosen by < / >.
private function WUI_TestWipeMid takes nothing returns boolean
    call WUI_TestRender()
    return false
endfunction

private function WUI_TestScroll takes nothing returns nothing
    local framehandle source = BlzGetTriggerFrame()
    local integer page
    if GetLocalPlayer() == GetTriggerPlayer() then
        if source == WUI_TestPrevious or source == WUI_TestNext then
            // 09.12b: the page turns behind a round-end style wipe.
            set page = WUI_TestPageIndex
            if source == WUI_TestPrevious then
                set WUI_TestPageIndex = IMaxBJ(0, WUI_TestPageIndex - 1)
            else
                set WUI_TestPageIndex = IMinBJ(WUI_TEST_PAGES - 1, WUI_TestPageIndex + 1)
            endif
            set WUI_TestOffset = 0
            if page != WUI_TestPageIndex then
                if source == WUI_TestNext then
                    call WUI_PageWipe(WUI_TestPanel, 1, WUI_TestWipeTrig)
                else
                    call WUI_PageWipe(WUI_TestPanel, -1, WUI_TestWipeTrig)
                endif
            endif
            set source = null
            call WUI_ReleaseClickFocus()
            return
        elseif source == WUI_TestSlider and BlzGetTriggerFrameEvent() == FRAMEEVENT_SLIDER_VALUE_CHANGED then
            // Checkpoint 27e: a programmatic SetValue also fires this (synced)
            // event; ignore it when it does not change the offset, otherwise
            // render -> SetValue -> event looped forever (frame drops).
            if WUI_TestEcho > 0 then
                set WUI_TestEcho = WUI_TestEcho - 1
                set source = null
                call WUI_ReleaseClickFocus()
                return
            endif
            if WUI_TestMaxOffset(WUI_TestPageIndex) - R2I(BlzGetTriggerFrameValue() + 0.5) == WUI_TestOffset then
                set source = null
                call WUI_ReleaseClickFocus()
                return
            endif
            set WUI_TestOffset = WUI_TestMaxOffset(WUI_TestPageIndex) - R2I(BlzGetTriggerFrameValue() + 0.5)
        elseif BlzGetTriggerFrameValue() > 0.00 then
            set WUI_TestOffset = WUI_TestOffset - 1
        else
            set WUI_TestOffset = WUI_TestOffset + 1
        endif
        call WUI_TestRender()
    endif
    set source = null
    call WUI_ReleaseClickFocus()
endfunction

private function WUI_CreateTestHelp takes nothing returns nothing
    local framehandle back
    local trigger events = CreateTrigger()
    local trigger scroll = CreateTrigger()
    local integer i
    // 04.12: one command per entry - command line (gold) + description line (grey).
    // 05.12: taller panel, related sections merged (5 pages instead of 7).
    set WUI_TestPage[0] = "|cfff4f8fcUNITS & DUMMIES|r|n|cffffcc00Arrow Left|r|n|cffb8c0ccCreate an enemy on the left.|r|n|n|cffffcc00Arrow Right|r|n|cffb8c0ccCreate a wounded ally.|r|n|n|cffffcc00-remove|r|n|cffb8c0ccRemove the selected enemy or allied test dummy.|r|n|n|cffffcc00Arrow Down|r|n|cffb8c0ccRoot yourself for 2 seconds.|r|n|n|cffffcc00Arrow Up|r|n|cffb8c0ccStun yourself for 2 seconds.|r|n|n|cffb8c0ccEach pick adds one more dummy on a free player slot; when none is free, the selected dummy is replaced.|r"
    set WUI_TestPage[1] = "|cfff4f8fcRECOVERY & LEVEL|r|n|cffffcc00Esc|r|n|cffb8c0ccRestore HP, MP and cooldowns.|r|n|n|cffffcc00Hold Esc (0.15s+)|r|n|cffb8c0ccMaximum level.|r|n|n|cffffcc00-lvl X|r|n|cffb8c0ccSet level of the selected unit, e.g. -lvl 35.|r|n|n|cffffcc00-killme|r|n|cffb8c0ccKill your hero after a delay.|r|n|n|cfff4f8fcSELF EFFECTS|r|n|cffffcc00-slow|r|n|cffb8c0ccSlow yourself by 50% for 4s.|r|n|n|cffffcc00-silence|r|n|cffb8c0ccSilence yourself for 3s.|r|n|n|cffffcc00-s1 / -s2|r|n|cffb8c0ccRimuru: skip to the next form (-s1 first, then -s2).|r"
    set WUI_TestPage[2] = "|cfff4f8fcSELECTED UNIT STATS|r|n|cffffcc00-pr X|r|n|cffb8c0ccSet physical resistance %.|r|n|n|cffffcc00-mr X|r|n|cffb8c0ccSet magical resistance %.|r|n|n|cffffcc00-hp X / -mp X|r|n|cffb8c0ccSet current HP / MP.|r|n|n|cffffcc00-set hp X / -set mp X|r|n|cffb8c0ccSet MAX HP / MP (e.g. a test dummy).|r|n|n|cffffcc00-X|r|n|cffb8c0ccPlay animation X, e.g. -0.|r|n|n|cffb8c0ccSelect your hero or an enemy before a unit command.|r"
    set WUI_TestPage[3] = "|cfff4f8fcINTERFACE|r|n|cffffcc00-help|r|n|cffb8c0ccOpen the beginner guide.|r|n|n|cffffcc00Tab|r|n|cffb8c0ccShop; try Autobuy if you are new.|r|n|n|cffffcc00F2|r|n|cffb8c0ccOpen or close statistics.|r|n|n|cffffcc00F3 / F4|r|n|cffb8c0ccClear / load damage statistics.|r|n|n|cfff4f8fcROUND EVENTS & SHOP|r|n|cffffcc00-sukuna|r|n|cffb8c0ccSummon the round ender.|r|n|n|cffffcc00-train|r|n|cffb8c0ccLaunch the trains right now (as at round end).|r|n|n|cffb8c0ccYou can also buy shop items for a selected enemy.|r"
    set WUI_TestPage[4] = "|cfff4f8fcPINGS, EMOTES & MUSIC|r|n|cffffcc00Z|r|n|cffb8c0ccClick an order, then click the map to ping.|r|n|n|cffffcc00K|r|n|cffb8c0ccOpen the emote palette.|r|n|n|cffffcc00-stopmusic|r|n|cffb8c0ccMute hero ability music (e.g. Ricardo T2 soundtrack) for you; type again to turn it back on.|r"
    // Ordinary text needs no lazy-loaded stock FDF template.
    // Checkpoint 20: the block starts BELOW the Menu drawer (lowest drawer row
    // bottom is .4485), so opening Menu in Test Mode is never covered.
    set WUI_TestPanel = BlzCreateFrameByType("BUTTON", "WOSTestHelpPanel", WUI_Root, "", 0)
    call WUI_RegisterPassiveFocus(WUI_TestPanel)
    // 09.12c: drops from under its TEST COMMANDS bar (the strip is drawn over it) and rises
    // back under it; glides with the column; drawn over Game Info (level 20).
    call WUI_AnimRegister(WUI_TestPanel, 0)
    call WUI_AnimSetDrop(WUI_TestPanel, null, 0, WUI_ScreenRight() - 0.100, 0.3245, 0.0, 0.30, true)
    call WUI_AnimSetGlide(WUI_TestPanel)
    call BlzFrameSetLevel(WUI_TestPanel, 24)
    call WUI_Place(WUI_TestPanel, WUI_ScreenRight() - 0.100, 0.3245, 0.188, 0.205)
    set back = WUI_Panel("WOSTestHelpBack", WUI_TestPanel, 0.188, 0.205)
    call BlzFrameSetAllPoints(back, WUI_TestPanel)
    call WUI_ThemeTexture(back, "UI\\WOS\\panel-soft.blp", 0, true)
    call BlzFrameSetEnable(back, false)
    // Checkpoint 26b: quiet divider edge like the top actions block.
    call WUI_MinimalEdge(WUI_TestPanel)
    set WUI_TestText = BlzCreateFrameByType("TEXT", "WOSTestHelpText", WUI_TestPanel, "", 0)
    call WUI_Place(WUI_TestText, WUI_ScreenRight() - 0.100, 0.3355, 0.172, 0.170)
    call BlzFrameSetTextAlignment(WUI_TestText, TEXT_JUSTIFY_TOP, TEXT_JUSTIFY_LEFT)
    call BlzFrameSetScale(WUI_TestText, 0.80)
    call WUI_ThemeText(WUI_TestText, WUI_TestPage[0])
    call BlzFrameSetEnable(WUI_TestText, false)
    set WUI_TestPageLabel = BlzCreateFrameByType("TEXT", "WOSTestPageLabel", WUI_TestPanel, "", 0)
    // Size in scaled units (scale 0.64), otherwise the hint was cut off.
    call WUI_Place(WUI_TestPageLabel, WUI_ScreenRight() - 0.100, 0.2335, 0.140 / 0.64, 0.012 / 0.64)
    call BlzFrameSetTextAlignment(WUI_TestPageLabel, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
    call BlzFrameSetScale(WUI_TestPageLabel, 0.64)
    call WUI_ThemeText(WUI_TestPageLabel, "1 / 5  -  mouse wheel: scroll")
    call BlzFrameSetEnable(WUI_TestPageLabel, false)
    set WUI_TestPrevious = WUI_TextButton("WOSTestPrevious", WUI_TestPanel, "<", 0.014, 0.014)
    call WUI_SetButtonMinimal(WUI_TestPrevious)
    set WUI_TestNext = WUI_TextButton("WOSTestNext", WUI_TestPanel, ">", 0.014, 0.014)
    call WUI_SetButtonMinimal(WUI_TestNext)
    call WUI_Place(WUI_TestPrevious, WUI_ScreenRight() - 0.183, 0.2335, 0.014, 0.014)
    call WUI_Place(WUI_TestNext, WUI_ScreenRight() - 0.017, 0.2335, 0.014, 0.014)
    set WUI_TestToggle = WUI_TextButton("WOSTestHelpToggle", WUI_Root, "TEST COMMANDS  +/-", 0.180, 0.018)
    call WUI_AnimRegister(WUI_TestToggle, 0)
    call WUI_AnimSetGlide(WUI_TestToggle)
    call BlzFrameSetLevel(WUI_TestToggle, WUI_TOP_STRIP_LEVEL)
    call WUI_Place(WUI_TestToggle, WUI_ScreenRight() - 0.100, 0.4385, 0.188, 0.018)
    call WUI_SetButtonTextScale(WUI_TestToggle, 0.80)
    call WUI_SetButtonMinimal(WUI_TestToggle)
    call BlzTriggerRegisterFrameEvent(events, WUI_TestToggle, FRAMEEVENT_CONTROL_CLICK)
    call TriggerAddAction(events, function WUI_TestClick)
    set WUI_TestWipeTrig = CreateTrigger()
    call TriggerAddCondition(WUI_TestWipeTrig, Condition(function WUI_TestWipeMid))
    call BlzTriggerRegisterFrameEvent(scroll, WUI_TestPanel, FRAMEEVENT_MOUSE_WHEEL)
    call BlzTriggerRegisterFrameEvent(scroll, WUI_TestPrevious, FRAMEEVENT_CONTROL_CLICK)
    call BlzTriggerRegisterFrameEvent(scroll, WUI_TestNext, FRAMEEVENT_CONTROL_CLICK)
    // Checkpoint 27: styled vertical slider for long pages.
    if WUI_FrameDefinitionsReady then
        set WUI_TestSlider = WUI_ThemeCreate("WOSVerticalSlider", WUI_TestPanel, 0, 9153)
    endif
    if WUI_TestSlider != null then
        call BlzFrameSetStepSize(WUI_TestSlider, 1.00)
        call BlzFrameSetLevel(WUI_TestSlider, 20)
        call BlzFrameSetVisible(WUI_TestSlider, false)
        // The slider handles the wheel itself (value changed); no second wheel handler.
        call BlzTriggerRegisterFrameEvent(scroll, WUI_TestSlider, FRAMEEVENT_SLIDER_VALUE_CHANGED)
    endif
    call TriggerAddAction(scroll, function WUI_TestScroll)
    set i = 0
    loop
        exitwhen i >= WUI_TEST_PAGES
        call WUI_TestSplit(i)
        set i = i + 1
    endloop
    call WUI_TestRender()
    call WUI_ShowTestHelp(false)
    set back = null
    set events = null
    set scroll = null
endfunction

// ===== Checkpoint 22: stock FPS / Ping / APM line =====
// Its frame name is not documented, so it is found by its text and moved
// under the team strip (left half, the strip itself covered it). Local only:
// no frame is created, only an existing string is re-anchored.
private function WUI_HasFps takes string text returns boolean
    local integer i = 0
    local integer length = StringLength(text)
    loop
        exitwhen i + 3 > length
        if SubString(text, i, i + 3) == "FPS" or SubString(text, i, i + 3) == "fps" then
            return true
        endif
        set i = i + 1
    endloop
    return false
endfunction

private function WUI_FindFps takes framehandle parent, integer depth returns framehandle
    local integer i = 0
    local integer count
    local framehandle child
    local framehandle found = null
    if parent == null or depth > 5 then
        return null
    endif
    set count = BlzFrameGetChildrenCount(parent)
    loop
        exitwhen i >= count or found != null
        set child = BlzFrameGetChild(parent, i)
        if child != null then
            if WUI_HasFps(BlzFrameGetText(child)) then
                set found = child
            else
                set found = WUI_FindFps(child, depth + 1)
            endif
        endif
        set i = i + 1
    endloop
    set child = null
    return found
endfunction

private function WUI_DockFpsTick takes nothing returns nothing
    local framehandle line = null
    set WUI_FpsTries = WUI_FpsTries + 1
    // The player may type /fps at any time: keep watching the parked bar.
    set line = null
    if line != null and line != WUI_FpsLine then
        set WUI_FpsLine = line
        call BlzFrameClearAllPoints(line)
        call BlzFrameSetAbsPoint(line, FRAMEPOINT_LEFT, WUI_FPS_X, WUI_FPS_Y)
        call BlzFrameSetSize(line, 0.200, 0.012)
    endif
    set line = null
endfunction

// Stock escape-menu art is installed through CustomSkin at build time.
// No lazy stock-frame lookups or conditional frame creation after startup.

globals
    private constant real WUI_INFO_TEXT_W = 0.142
    private constant integer WUI_INFO_CHARS = 25
    private constant real WUI_INFO_LINE = 0.0118
    private constant real WUI_INFO_TOP = 0.030
    private constant real WUI_INFO_BOTTOM = 0.026
    private string array WUI_InfoBufIcon
    private string array WUI_InfoBufText
    private real array WUI_InfoBufHeight
    private integer WUI_InfoBufCount = 0
    private string WUI_InfoSecTitle = ""
    private integer array WUI_InfoPartStart
    private integer WUI_InfoViewCount = WUI_INFO_PAGES
endglobals

// Buffers one entry of the section being filled (WUI_InfoFillSection).
private function WUI_InfoRow takes integer row, string icon, string name, string text returns nothing
    if row >= WUI_INFO_ROWS or icon == "" then
        return
    endif
    // Checkpoint 25: full texture paths (the map's own BTN icons).
    set WUI_InfoBufIcon[row] = icon
    set WUI_InfoBufText[row] = WUI_GOLD + name + "|r|n" + WUI_TEXT + text + "|r"
    set WUI_InfoBufCount = IMaxBJ(WUI_InfoBufCount, row + 1)
endfunction

// Wrapped lines of a text in the info column (colour codes skipped, |n breaks).
private function WUI_InfoLines takes string text returns integer
    local integer i = 0
    local integer length = StringLength(text)
    local integer visible = 0
    local integer lines = 0
    loop
        exitwhen i > length
        if i == length or SubString(text, i, i + 2) == "|n" then
            set lines = lines + IMaxBJ(1, (visible + WUI_INFO_CHARS - 1) / WUI_INFO_CHARS)
            set visible = 0
            set i = i + 2
        elseif SubString(text, i, i + 2) == "|c" then
            set i = i + 10
        elseif SubString(text, i, i + 2) == "|r" then
            set i = i + 2
        else
            set visible = visible + 1
            set i = i + 1
        endif
    endloop
    return lines
endfunction

private function WUI_InfoCurrentDamage takes integer base, integer step returns string
    return "|n|cfff4f8fc(Current damage: " + I2S(base + IMaxBJ(0, WUI_InfoRoundSnapshot - 1) * step) + ")|r"
endfunction

// Local.
// Shared presentation catalogue: Game Info and Damage Stats use identical art.
function WUI_InfoSourceIcon takes integer sourceId returns string
    if sourceId == -101 or sourceId == -10 then
        return "ReplaceableTextures\\CommandButtons\\BTNElem_Fire.blp"
    elseif sourceId == -102 then
        return "ReplaceableTextures\\CommandButtons\\BTNElem_Water.blp"
    elseif sourceId == -103 then
        return "ReplaceableTextures\\CommandButtons\\BTNElem_Lightning.blp"
    elseif sourceId == -104 then
        return "ReplaceableTextures\\CommandButtons\\BTNElem_Wape.blp"
    elseif sourceId == -105 then
        return "ReplaceableTextures\\CommandButtons\\BTNElem_Overload.blp"
    elseif sourceId == -106 or sourceId == -107 or sourceId == -108 then
        return "ReplaceableTextures\\CommandButtons\\BTNElem_Electrized.blp"
    elseif sourceId == -112 then
        return "ReplaceableTextures\\CommandButtons\\BTNElem_Dendro.blp"
    elseif sourceId == -113 then
        return "ReplaceableTextures\\CommandButtons\\BTNElem_Burning.blp"
    elseif sourceId == -114 then
        return "ReplaceableTextures\\CommandButtons\\BTNElem_Bloom.blp"
    elseif sourceId == -115 then
        return "ReplaceableTextures\\CommandButtons\\BTNElem_Quicken.blp"
    elseif sourceId == -11 then
        return "ReplaceableTextures\\CommandButtons\\BTNDECOR_Barrel.blp"
    elseif sourceId == -16 then
        return "ReplaceableTextures\\CommandButtons\\BTNDECOR_WENDING.blp"
    elseif sourceId == -15 then
        return "ReplaceableTextures\\CommandButtons\\BTNDECOR_CAR.blp"
    elseif sourceId == -17 then
        return "ReplaceableTextures\\CommandButtons\\BTNDECOR_Hydrant.blp"
    elseif sourceId == -12 or sourceId == -13 then
        return "ReplaceableTextures\\CommandButtons\\BTNDECOR_TRAIN.blp"
    elseif sourceId == -14 then
        return "ReplaceableTextures\\CommandButtons\\BTNDECOR_TimeLIMIT.blp"
    endif
    return ""
endfunction

private function WUI_InfoFillSection takes integer section returns nothing
    set WUI_InfoBufCount = 0
    // 09.12f: chat commands come first (page 1); the other sections follow as before.
    if section == 0 then
        set WUI_InfoSecTitle = WUI_GOLD + "CHAT COMMANDS|r"
        // 10.12: "-anim" replaced by the Settings switch "No animations".
        call WUI_InfoRow(0, "UI\\WOS\\vote-ff.blp", "-ff  |cfff4f8fcSURRENDER|r", "Type -ff in chat: YES to your team's surrender vote, or start one (same as the white flag).")
        call WUI_InfoRow(1, "UI\\WOS\\vote-kick.blp", "-yes  |cfff4f8fcVOTE KICK|r", "Type -yes in chat during a vote kick: same as pressing YES in the vote window.")
        call WUI_InfoRow(2, "Music\\Music_Pause.blp", "-stopmusic  |cfff4f8fcMUSIC OFF|r", "Mutes hero ability music (e.g. Ricardo T2 soundtrack) for you only; type again to turn it back on.")
        call WUI_InfoRow(3, "UI\\WOS\\toolbar-chat.blp", "No animations  |cfff4f8fcSETTINGS|r", "Window slides and fades are switched off in Settings -> Interface -> No animations (for you only).")
        return
    endif
    set section = section - 1
    if section == 0 then
        set WUI_InfoSecTitle = WUI_GOLD + "ELEMENTS|r"
        call WUI_InfoRow(0, WUI_InfoSourceIcon(-101), "Fire  |cff7caefa[MAGIC]|r", I2S(R2I(ErzaFire_DamageBase)) + " magic damage per second for " + R2SW(ErzaFire_Duration, 0, 0) + " s.")
        call WUI_InfoRow(1, WUI_InfoSourceIcon(-102), "Water  |cff7caefa[MAGIC]|r", I2S(R2I(ErzaWater_DamageBase)) + " magic damage on hit, " + I2S(ErzaWater_Slow1) + "% slow for 2 s; lasts " + R2SW(ErzaWater_Duration, 0, 0) + " s.")
        call WUI_InfoRow(2, WUI_InfoSourceIcon(-103), "Lightning", "no damage: after 4 s a " + R2SW(ErzaLightning_Stun, 0, 1) + " s stun and " + I2S(R2I(ErzaLightning_ManaBurnBase)) + " mana burned.")
        call WUI_InfoRow(3, WUI_InfoSourceIcon(-112), "Dendro", "-" + R2SW(ErzaDendro_RegenCut, 0, 0) + "% HP and MP regeneration and restoration for " + R2SW(ErzaDendro_Duration, 0, 0) + " sec.")
        call WUI_InfoRow(4, "UI\\WOS\\toolbar-chat.blp", "Debuff refresh", "Items: one refresh per debuff. Abilities and Fire: unlimited.")
        call WUI_InfoRow(5, "ReplaceableTextures\\CommandButtons\\BTNElem_Fire.blp", "Item effects", "Debuffs/poison cannot chain items. Exceptions: Quincy bonus and Core Drill stacks; Koko Lightning triggers Tachikaze. No self-procs.")
    elseif section == 1 then
        set WUI_InfoSecTitle = WUI_GOLD + "ELEMENT COMBOS|r"
        call WUI_InfoRow(0, WUI_InfoSourceIcon(-104), "Vape (Water + Fire)  |cff7caefa[MAGIC]|r", R2SW(ErzaWape_Damage, 0, 1) + " x main stat magic damage, +" + R2SW(ErzaWape_IncreaseDmg, 0, 0) + "% physical damage taken for 4 s.")
        call WUI_InfoRow(1, WUI_InfoSourceIcon(-105), "Overload (Lightning + Fire)  |cff7caefa[MAGIC]|r", R2SW(ErzaOverload_Damage, 0, 1) + " x main stat magic damage, " + R2SW(ErzaOverload_Stun, 0, 1) + " s stun (4 s lockout).")
        call WUI_InfoRow(2, WUI_InfoSourceIcon(-106), "Electrized (Lightning + Water)  |cff7caefa[MAGIC]|r", R2SW(ErzaElectrized_Damage, 0, 1) + " x main stat magic damage per second for " + R2SW(ErzaElectrized_Duration, 0, 0) + " s (Erza W also slows).")
        call WUI_InfoRow(3, WUI_InfoSourceIcon(-113), "Burning (Dendro + Fire)", R2SW(ErzaBurning_Damage, 0, 2) + " x main stat magic damage every " + R2SW(ErzaBurning_Tick, 0, 1) + " sec for " + R2SW(ErzaBurning_Duration, 0, 0) + " sec.")
        call WUI_InfoRow(4, WUI_InfoSourceIcon(-114), "Bloom (Dendro + Water)  |cff7caefa[MAGIC]|r", "Spawns a Dendro Core (" + R2SW(ErzaCore_Damage, 0, 1) + "x main stat magic burst, Fire/Lightning " + R2SW(ErzaCore_Damage*ErzaBurgeon_DamageMult, 0, 1) + "x) at most once per target every 2 sec. Bloom does not block new elements.")
        call WUI_InfoRow(5, WUI_InfoSourceIcon(-115), "Quicken (Dendro + Lightning)", "Catalyze for " + R2SW(ErzaQuicken_Duration, 0, 0) + " sec: +" + R2SW(ErzaQuicken_DamageAmp, 0, 0) + "% physical and magic damage from heroes. Hits slow by 80% for 1 sec, once every 2 sec.")
    elseif section == 2 then
        set WUI_InfoSecTitle = WUI_GOLD + "DENDRO CORES|r"
        call WUI_InfoRow(0, WUI_InfoSourceIcon(-114), "Dendro Core  |cff7caefa[MAGIC]|r", "Bursts " + R2SW(ErzaCore_Life, 0, 2) + " s after it appears: " + R2SW(ErzaCore_Damage, 0, 1) + "x the creator's main stat as magic damage within " + I2S(R2I(ErzaCore_Aoe)) + ". While alive it slows the creator's enemies within " + I2S(R2I(ErzaCore_SlowAoe)) + " by " + I2S(ErzaCore_SlowPercent) + "%.")
        call WUI_InfoRow(1, WUI_InfoSourceIcon(-114), "Hit lock", "A hit does not pop the core at once: it locks it for 0.2 s so an element can still land. Fire or Lightning in that window wins over the plain burst.")
        call WUI_InfoRow(2, WUI_InfoSourceIcon(-113), "Burgeon (Fire + core)  |cff7caefa[MAGIC]|r", R2SW(ErzaCore_Damage*ErzaBurgeon_DamageMult, 0, 1) + "x the creator's main stat as magic damage (core " + R2SW(ErzaCore_Damage, 0, 1) + "x + " + R2SW(ErzaCore_Damage*(ErzaBurgeon_DamageMult - 1.0), 0, 1) + "x) within " + I2S(R2I(ErzaCore_Aoe*ErzaBurgeon_AoeMult)) + ". Fire from an item or ability bursts the core at once.")
        call WUI_InfoRow(3, WUI_InfoSourceIcon(-106), "Hyperbloom (Lightning + core)  |cff7caefa[MAGIC]|r", R2SW(ErzaCore_Damage*ErzaHyperbloom_DamageMult, 0, 1) + "x the creator's main stat as magic damage to one random enemy within " + I2S(R2I(ErzaHyperbloom_Range)) + " (projectile). Lightning must come from the creator's team.")
        call WUI_InfoRow(4, WUI_InfoSourceIcon(-114), "Core limit", "Each player can have up to 3 cores. Creating another bursts the oldest. The victim's team cannot pop the core.")
    elseif section == 3 then
        set WUI_InfoSecTitle = WUI_GOLD + "DESTRUCTIBLE DECOR|r"
        call WUI_InfoRow(0, WUI_InfoSourceIcon(-11), "Red barrel  |cff7caefa[MAGIC]|r", "100 base magic damage in 350 range; +25 each next round. Sets the ground on fire." + WUI_InfoCurrentDamage(100, 25))
        call WUI_InfoRow(1, WUI_InfoSourceIcon(-16), "Vending machine  |cff7caefa[MAGIC]|r", "100 base magic damage in 400 range; +25 each next round. Applies Lightning." + WUI_InfoCurrentDamage(100, 25))
        call WUI_InfoRow(2, WUI_InfoSourceIcon(-15), "Car  |cff7caefa[MAGIC]|r", "200 base magic damage in 500 range; +25 each next round. Burns." + WUI_InfoCurrentDamage(200, 25))
        call WUI_InfoRow(3, WUI_InfoSourceIcon(-17), "Hydrant", "0 base magic damage; +25 each next round. Knockback in 350 range; applies Water." + WUI_InfoCurrentDamage(0, 25))
    else
        set WUI_InfoSecTitle = WUI_GOLD + "ROUND END|r"
        call WUI_InfoRow(0, WUI_InfoSourceIcon(-12), "Train  |cffd58cff[PURE]|r", I2S(TRAIN_PUSH_BASE_DAMAGE) + " base pure push damage; +" + I2S(TRAIN_DAMAGE_PER_ROUND) + " each next round. Every 60s; 30s during round end." + WUI_InfoCurrentDamage(TRAIN_PUSH_BASE_DAMAGE, TRAIN_DAMAGE_PER_ROUND))
        call WUI_InfoRow(1, WUI_InfoSourceIcon(-12), "Train wreck  |cffd58cff[PURE]|r", I2S(TRAIN_EXPLOSION_BASE_DAMAGE) + " base pure explosion damage in 650 range; +" + I2S(TRAIN_DAMAGE_PER_ROUND) + " each next round." + WUI_InfoCurrentDamage(TRAIN_EXPLOSION_BASE_DAMAGE, TRAIN_DAMAGE_PER_ROUND))
        call WUI_InfoRow(2, WUI_InfoSourceIcon(-14), "Time limit  |cffd58cff[PURE]|r", "Outside the circle: 1% target max HP per second; +0.5% each second, up to 15%.")
        // 09.12f: -ff / -stopmusic moved to CHAT COMMANDS (page 1).
    endif
endfunction

// Local: lay out the rows from..to-1 of the filled section on the page.
private function WUI_InfoPlaceRows takes integer from, integer to returns nothing
    local integer k = 0
    local real y = WUI_INFO_TOP
    loop
        exitwhen k >= WUI_INFO_ROWS
        if from + k < to then
            call WUI_ThemeTexture(WUI_InfoIcon[k], WUI_InfoBufIcon[from + k], 0, true)
            call BlzFrameClearAllPoints(WUI_InfoIcon[k])
            call BlzFrameSetPoint(WUI_InfoIcon[k], FRAMEPOINT_TOPLEFT, WUI_InfoPanel, FRAMEPOINT_TOPLEFT, 0.007, -y - 0.001)
            call BlzFrameClearAllPoints(WUI_InfoText[k])
            call BlzFrameSetPoint(WUI_InfoText[k], FRAMEPOINT_TOPLEFT, WUI_InfoPanel, FRAMEPOINT_TOPLEFT, 0.033, -y)
            call BlzFrameSetSize(WUI_InfoText[k], WUI_INFO_TEXT_W, WUI_InfoBufHeight[from + k])
            call WUI_ThemeText(WUI_InfoText[k], WUI_InfoBufText[from + k])
            call BlzFrameSetVisible(WUI_InfoIcon[k], true)
            call BlzFrameSetVisible(WUI_InfoText[k], true)
            set y = y + WUI_InfoBufHeight[from + k] + 0.005
        else
            call BlzFrameSetVisible(WUI_InfoIcon[k], false)
            call BlzFrameSetVisible(WUI_InfoText[k], false)
        endif
        set k = k + 1
    endloop
endfunction

// Local: page WUI_InfoPage of the paginated sections; false if it does not exist.
private function WUI_InfoRenderPage takes nothing returns boolean
    local integer section = 0
    local integer view = 0
    local integer parts
    local integer part
    local integer i
    local real used
    local real room = WUI_INFO_PAGE_HEIGHT - WUI_INFO_TOP - WUI_INFO_BOTTOM
    local boolean found = false
    loop
        exitwhen section >= WUI_INFO_PAGES
        call WUI_InfoFillSection(section)
        set i = 0
        set used = 0.00
        set parts = 1
        set WUI_InfoPartStart[0] = 0
        loop
            exitwhen i >= WUI_InfoBufCount
            set WUI_InfoBufHeight[i] = RMaxBJ(0.024, I2R(WUI_InfoLines(WUI_InfoBufText[i])) * WUI_INFO_LINE + 0.002)
            if used > 0.00 and used + WUI_InfoBufHeight[i] > room then
                set WUI_InfoPartStart[parts] = i
                set parts = parts + 1
                set used = 0.00
            endif
            set used = used + WUI_InfoBufHeight[i] + 0.005
            set i = i + 1
        endloop
        set WUI_InfoPartStart[parts] = WUI_InfoBufCount
        set part = 0
        loop
            exitwhen part >= parts
            if view == WUI_InfoPage then
                if parts > 1 then
                    call WUI_ThemeText(WUI_InfoTitle, WUI_InfoSecTitle + WUI_GOLD + "  (" + I2S(part + 1) + "/" + I2S(parts) + ")|r")
                else
                    call WUI_ThemeText(WUI_InfoTitle, WUI_InfoSecTitle)
                endif
                call WUI_InfoPlaceRows(WUI_InfoPartStart[part], WUI_InfoPartStart[part + 1])
                set found = true
            endif
            set view = view + 1
            set part = part + 1
        endloop
        set section = section + 1
    endloop
    set WUI_InfoViewCount = IMaxBJ(1, view)
    return found
endfunction

// Local.
private function WUI_InfoShowPage takes nothing returns nothing
    if not WUI_InfoRenderPage() then
        set WUI_InfoPage = 0
        call WUI_InfoRenderPage()
    endif
    call WUI_ThemeText(WUI_InfoPageLabel, WUI_GOLD + I2S(WUI_InfoPage + 1) + " / " + I2S(WUI_InfoViewCount) + "|r")
endfunction

// 09.12b, local (wipe midpoint): draw the Game Info page chosen by < / >.
private function WUI_InfoWipeMid takes nothing returns boolean
    call WUI_InfoShowPage()
    call WUI_LayoutRightColumn()
    return false
endfunction

// Shared round-start caller. No per-tick damage calculation or extra timer.
function WUI_GameInfoRoundStart takes nothing returns nothing
    local integer roundNumber = GetEnvironmentRoundNumber()
    if WUI_InfoRoundSnapshot == roundNumber then
        return
    endif
    set WUI_InfoRoundSnapshot = roundNumber
    if WUI_InfoPanel != null and WUI_InfoOpen then  // 05.12: pages are paginated views now
        call WUI_InfoShowPage()
    endif
endfunction

private function WUI_InfoClick takes nothing returns nothing
    if BlzGetTriggerFrame() == WUI_InfoButton then
        call WUI_CloseSettingsFor(GetTriggerPlayer())
    endif
    if GetLocalPlayer() == GetTriggerPlayer() then
        if BlzGetTriggerFrame() == WUI_InfoButton then
            set WUI_InfoOpen = not WUI_InfoOpen
            call WUI_SetButtonSelected(WUI_InfoButton, WUI_InfoOpen)
            call WUI_InfoShowPage()
            call WUI_LayoutRightColumn()
        elseif BlzGetTriggerFrame() == WUI_InfoNext then
            set WUI_InfoPage = ModuloInteger(WUI_InfoPage + 1, WUI_InfoViewCount)
            call WUI_PageWipe(WUI_InfoPanel, 1, WUI_InfoWipeTrig)
        else
            set WUI_InfoPage = ModuloInteger(WUI_InfoPage + WUI_InfoViewCount - 1, WUI_InfoViewCount)
            call WUI_PageWipe(WUI_InfoPanel, -1, WUI_InfoWipeTrig)
        endif
    endif
    call WUI_ResetClickedButtonFocus()
endfunction

// ===== Checkpoint 23: pick / ban feed (top-left) =====
// Replaces the chat lines of picks, bans and draft phases in every mode.
// Synced callers; every client shows the same lines.
private function WUI_LayoutFeed takes nothing returns nothing
    local real right
    local integer i = 0
    if WUI_FeedText[0] == null then
        return
    endif
    set right = WUI_ScreenRight()
    if WUI_FeedRight != right then
        set WUI_FeedRight = right
        loop
            exitwhen i >= WUI_FEED_LINES
            call BlzFrameClearAllPoints(WUI_FeedText[i])
            // Just right of the centre clock box (right edge ~.434); clamp on a narrow client.
            call BlzFrameSetAbsPoint(WUI_FeedText[i], FRAMEPOINT_LEFT, RMinBJ(0.442,right-0.250), 0.540-I2R(i)*0.015)
            set i = i+1
        endloop
    endif
endfunction

private function WUI_FeedTick takes nothing returns nothing
    local integer i = 0
    call WUI_LayoutFeed()
    loop
        exitwhen i >= WUI_FEED_LINES
        if WUI_FeedAge[i] > 0.00 then
            set WUI_FeedAge[i] = WUI_FeedAge[i] - 0.25
            if WUI_FeedAge[i] <= 0.00 then
                call BlzFrameSetVisible(WUI_FeedText[i], false)
            elseif WUI_FeedAge[i] < 1.00 then
                call BlzFrameSetAlpha(WUI_FeedText[i], R2I(255.00 * WUI_FeedAge[i]))
            endif
        endif
        set i = i + 1
    endloop
endfunction

function WUI_Feed takes string message, real seconds returns nothing
    local integer i = WUI_FEED_LINES - 1
    if WUI_FeedText[0] == null then
        set i = bj_MAX_PLAYER_SLOTS - 1
        loop
            exitwhen i < 0
            call DisplayTimedTextToPlayer(Player(i), 0, 0, seconds, message)
            set i = i - 1
        endloop
        return
    endif
    // Newest line on top; older ones move down.
    loop
        exitwhen i <= 0
        set WUI_FeedAge[i] = WUI_FeedAge[i - 1]
        set WUI_FeedMsg[i] = WUI_FeedMsg[i - 1]
        call WUI_ThemeText(WUI_FeedText[i], WUI_FeedMsg[i])
        call BlzFrameSetVisible(WUI_FeedText[i], WUI_FeedAge[i] > 0.00)
        call BlzFrameSetAlpha(WUI_FeedText[i], 255)
        set i = i - 1
    endloop
    set WUI_FeedAge[0] = RMaxBJ(8.00, seconds)
    set WUI_FeedMsg[0] = message
    call WUI_ThemeText(WUI_FeedText[0], message)
    call BlzFrameSetAlpha(WUI_FeedText[0], 255)
    call BlzFrameSetVisible(WUI_FeedText[0], true)
endfunction

// 04.12: kill feed (KillFeed.j) sits right under the visible feed lines. Newest line is on top and
// older ones expire first, so the shown lines are always 0..n-1. Local value (some notices are per team).
function WUI_FeedLinesShown takes nothing returns integer
    local integer n = 0
    loop
        exitwhen n >= WUI_FEED_LINES or WUI_FeedText[n] == null or WUI_FeedAge[n] <= 0.00
        set n = n + 1
    endloop
    return n
endfunction

// Left edge of the feed column (KillFeed.j aligns to it).
function WUI_FeedLeft takes nothing returns real
    return RMinBJ(0.442, WUI_ScreenRight() - 0.250)
endfunction

private function WUI_CreateFeed takes nothing returns nothing
    local integer i = 0
    loop
        exitwhen i >= WUI_FEED_LINES
        set WUI_FeedText[i] = BlzCreateFrameByType("TEXT", "WOSFeedLine", WUI_Root, "", i)
        call BlzFrameClearAllPoints(WUI_FeedText[i])
        call BlzFrameSetSize(WUI_FeedText[i], 0.240 / 0.86, 0.014 / 0.86)
        call BlzFrameSetScale(WUI_FeedText[i], 0.86)
        call BlzFrameSetTextAlignment(WUI_FeedText[i], TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_LEFT)
        call BlzFrameSetEnable(WUI_FeedText[i], false)
        call BlzFrameSetLevel(WUI_FeedText[i], 80)
        call BlzFrameSetVisible(WUI_FeedText[i], false)
        set WUI_FeedAge[i] = 0.00
        set i = i + 1
    endloop
    call WUI_LayoutFeed()
    call TimerStart(CreateTimer(), 0.25, true, function WUI_FeedTick)
endfunction

private function WUI_CreateGameInfo takes nothing returns nothing
    local trigger click = CreateTrigger()
    local integer i = 0
    local real x = WUI_ScreenRight() - 0.090
    local framehandle part
    set WUI_InfoButton = WUI_TextButton("WOSGameInfoButton", WUI_Root, "Game Info", WUI_TOP_ROW_W, 0.015)
    call BlzFrameSetLevel(WUI_InfoButton, WUI_TOP_STRIP_LEVEL + 1)
    call WUI_SetButtonTextScale(WUI_InfoButton, WUI_TOP_ROW_TEXT)
    call WUI_SetButtonMinimal(WUI_InfoButton)
    // 13.12 UI Modern: icon of the top-right row; 14.12 feedback 5: "?" glyph,
    // slot 5 (help | settings | hide UI at the right end).
    set part = WUI_TopIconButton(WUI_InfoButton, "UI\\WOS\\glyph-help.blp", 5)
    call WUI_RegisterTopControl(WUI_InfoButton)
    call WUI_TooltipBelowLeft(WUI_InfoButton, "|cfff4f8fcGAME INFO|r|nElements, destructible decor and round end.")
    // Not a top control: it must stay visible while the top UI is folded.
    set WUI_HideButton = WUI_TextButton("WOSHideHeroes", WUI_Root, "Hide UI", WUI_TOP_ROW_W, 0.015)
    call BlzFrameSetLevel(WUI_HideButton, WUI_TOP_STRIP_LEVEL + 1)
    call WUI_SetButtonTextScale(WUI_HideButton, WUI_TOP_ROW_TEXT)
    call WUI_SetButtonMinimal(WUI_HideButton)
    // 13.12 UI Modern: icon 7 (right end of the row), also while folded.
    set WUI_HideGlyph = WUI_TopIconButton(WUI_HideButton, "UI\\WOS\\glyph-collapse.blp", 7)
    call WUI_TooltipBelowLeft(WUI_HideButton, "|cfff4f8fcHIDE UI|r|nHide or show the top panels and windows; press again to bring them back.")
    set WUI_InfoPanel = BlzCreateFrameByType("BUTTON", "WOSGameInfoPanel", WUI_Root, "", 0)
    call WUI_RegisterPassiveFocus(WUI_InfoPanel)
    call WUI_AnimRegister(WUI_InfoPanel, 600)
    // 09.12b: drop from under the top strip (or out of TEST COMMANDS), glide with the column.
    call WUI_AnimSetDrop(WUI_InfoPanel, null, 0, x - (WUI_INFO_WIDTH - 0.180) * 0.5, 0.410, 0.0, 0.30, true)
    call WUI_AnimSetGlide(WUI_InfoPanel)
    call WUI_Place(WUI_InfoPanel, x - (WUI_INFO_WIDTH - 0.180) * 0.5, 0.410, WUI_INFO_WIDTH, WUI_INFO_PAGE_HEIGHT)
    call BlzFrameSetLevel(WUI_InfoPanel, 20)
    set part = BlzCreateFrameByType("BACKDROP", "WOSGameInfoBack", WUI_InfoPanel, "", 0)
    call BlzFrameSetAllPoints(part, WUI_InfoPanel)
    call WUI_ThemeTexture(part, "UI\\WOS\\panel-soft.blp", 0, true)
    call BlzFrameSetEnable(part, false)
    call WUI_MinimalEdge(WUI_InfoPanel)
    set WUI_InfoTitle = BlzCreateFrameByType("TEXT", "WOSGameInfoTitle", WUI_InfoPanel, "", 0)
    call BlzFrameSetPoint(WUI_InfoTitle, FRAMEPOINT_TOP, WUI_InfoPanel, FRAMEPOINT_TOP, 0.00, -0.006)
    call BlzFrameSetSize(WUI_InfoTitle, WUI_INFO_WIDTH - 0.020, 0.016)
    call BlzFrameSetFont(WUI_InfoTitle, "Fonts\\FRIZQT__.TTF", 0.0105, 0)
    call BlzFrameSetTextAlignment(WUI_InfoTitle, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
    call BlzFrameSetEnable(WUI_InfoTitle, false)
    loop
        exitwhen i >= WUI_INFO_ROWS
        set WUI_InfoIcon[i] = BlzCreateFrameByType("BACKDROP", "WOSGameInfoIcon", WUI_InfoPanel, "", i)
        call BlzFrameSetPoint(WUI_InfoIcon[i], FRAMEPOINT_TOPLEFT, WUI_InfoPanel, FRAMEPOINT_TOPLEFT, 0.007, -0.030 - I2R(i) * 0.040)
        call BlzFrameSetSize(WUI_InfoIcon[i], 0.022, 0.022)
        call BlzFrameSetEnable(WUI_InfoIcon[i], false)
        // Text block centred on its icon: name on the first line, the
        // description below (up to two more lines).
        set WUI_InfoText[i] = BlzCreateFrameByType("TEXT", "WOSGameInfoText", WUI_InfoPanel, "", i)
        call BlzFrameSetPoint(WUI_InfoText[i], FRAMEPOINT_TOPLEFT, WUI_InfoIcon[i], FRAMEPOINT_TOPRIGHT, 0.004, 0.001)
        call BlzFrameSetSize(WUI_InfoText[i], WUI_INFO_TEXT_W, 0.040)
        call BlzFrameSetFont(WUI_InfoText[i], "Fonts\\FRIZQT__.TTF", 0.0088, 0)
        call BlzFrameSetTextAlignment(WUI_InfoText[i], TEXT_JUSTIFY_TOP, TEXT_JUSTIFY_LEFT)
        call BlzFrameSetEnable(WUI_InfoText[i], false)
        set i = i + 1
    endloop
    set WUI_InfoPrev = WUI_TextButton("WOSGameInfoPrev", WUI_InfoPanel, "<", 0.014, 0.014)
    call WUI_SetButtonMinimal(WUI_InfoPrev)
    call BlzFrameSetPoint(WUI_InfoPrev, FRAMEPOINT_BOTTOMLEFT, WUI_InfoPanel, FRAMEPOINT_BOTTOMLEFT, 0.006, 0.005)
    set WUI_InfoNext = WUI_TextButton("WOSGameInfoNext", WUI_InfoPanel, ">", 0.014, 0.014)
    call WUI_SetButtonMinimal(WUI_InfoNext)
    call BlzFrameSetPoint(WUI_InfoNext, FRAMEPOINT_BOTTOMRIGHT, WUI_InfoPanel, FRAMEPOINT_BOTTOMRIGHT, -0.006, 0.005)
    set WUI_InfoPageLabel = BlzCreateFrameByType("TEXT", "WOSGameInfoPage", WUI_InfoPanel, "", 0)
    call BlzFrameSetPoint(WUI_InfoPageLabel, FRAMEPOINT_BOTTOM, WUI_InfoPanel, FRAMEPOINT_BOTTOM, 0.00, 0.007)
    call BlzFrameSetSize(WUI_InfoPageLabel, 0.060 / 0.66, 0.012 / 0.66)
    call BlzFrameSetScale(WUI_InfoPageLabel, 0.66)
    call BlzFrameSetTextAlignment(WUI_InfoPageLabel, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
    call BlzFrameSetEnable(WUI_InfoPageLabel, false)
    call BlzTriggerRegisterFrameEvent(click, WUI_InfoButton, FRAMEEVENT_CONTROL_CLICK)
    call BlzTriggerRegisterFrameEvent(click, WUI_InfoPrev, FRAMEEVENT_CONTROL_CLICK)
    set WUI_InfoWipeTrig = CreateTrigger()
    call TriggerAddCondition(WUI_InfoWipeTrig, Condition(function WUI_InfoWipeMid))
    call BlzTriggerRegisterFrameEvent(click, WUI_InfoNext, FRAMEEVENT_CONTROL_CLICK)
    call TriggerAddAction(click, function WUI_InfoClick)
    call WUI_InfoShowPage()
    call BlzFrameSetVisible(WUI_InfoPanel, false)
    set click = null
    set part = null
endfunction

// Checkpoint 26g: passive placeholders of the controls that are created only
// after the mode is chosen (Link, Music, Discord, Hide UI, Shop Key). They are
// drawn at UI startup so the whole interface appears at once, take no mouse
// input and are hidden by WUI_ReleaseGhost when the real control exists.
private function WUI_GhostIcon takes string name, string texture, real x, real y, real size returns framehandle
    local framehandle icon = BlzCreateFrameByType("BACKDROP", name, WUI_Root, "", 0)
    call WUI_PlaceRight(icon, WUI_ScreenRight() - x, y, size, size)
    call WUI_ThemeTexture(icon, texture, 0, true)
    call BlzFrameSetEnable(icon, false)
    return icon
endfunction

private function WUI_GhostText takes string name, string caption, real offset returns framehandle
    local framehandle back = BlzCreateFrameByType("BACKDROP", name, WUI_Root, "", 0)
    local framehandle text = BlzCreateFrameByType("TEXT", name + "Text", back, "", 0)
    call WUI_PlaceRight(back, offset, 0.5495, WUI_TOP_ROW_W, 0.015)
    call WUI_ThemeTexture(back, WUI_FILL_NORMAL, 0, true)
    call BlzFrameSetEnable(back, false)
    call BlzFrameSetAllPoints(text, back)
    call BlzFrameSetTextAlignment(text, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
    call BlzFrameSetScale(text, 0.90 * 0.74)
    call WUI_ThemeText(text, WUI_TEXT + caption + "|r")
    call BlzFrameSetEnable(text, false)
    call WUI_MinimalEdge(back)
    set text = null
    return back
endfunction

// Local: moves everything right of the stats block (registered frames, stock
// command/item buttons, chassis right edge) and lets owners re-place theirs.
function WUI_SetHud takes real shift, real left returns nothing
    local integer i = 0
    set WUI_HudArgShift = shift
    set WUI_HudArgLeft = left
    set WUI_HudArgSet = true
    set left = left - WUI_HUD_LEFT_TRIM
    set shift = shift - WUI_HUD_SHIFT_TRIM
    // 15.12b: centre the bottom block on the screen.
    set WUI_HudCenterDX = WUI_HudCenterFor(shift, left)
    set left = left + WUI_HudCenterDX
    set shift = shift + WUI_HudCenterDX
    set WUI_HudShift = shift
    set WUI_HudLeft = left
    call WUI_PinNativePortrait()
    call WUI_PlaceGroupButtons()
    loop
        exitwhen i >= WUI_ShiftCount
        if WUI_ShiftGroup[i] == 2 then
            call WUI_Place(WUI_ShiftFrame[i], WUI_ShiftBaseX[i] + WUI_HudCenterDX, WUI_ShiftBaseY[i], WUI_ShiftBaseW[i], WUI_ShiftBaseH[i])
        elseif WUI_ShiftGroup[i] == 1 then
            call WUI_Place(WUI_ShiftFrame[i], WUI_ShiftBaseX[i] + left, WUI_HudY(WUI_ShiftBaseY[i]), WUI_ShiftBaseW[i], WUI_ShiftBaseH[i])
        else
            call WUI_Place(WUI_ShiftFrame[i], WUI_ShiftBaseX[i] + shift, WUI_HudY(WUI_ShiftBaseY[i]), WUI_ShiftBaseW[i], WUI_ShiftBaseH[i])
        endif
        set i = i + 1
    endloop
    // Minimap block: absolute (13.12 UI Modern), see WUI_RectShiftLeft.
    set i = 0
    loop
        exitwhen i >= WUI_RectCount
        call BlzFrameClearAllPoints(WUI_RectFrame[i])
        call BlzFrameSetAbsPoint(WUI_RectFrame[i], FRAMEPOINT_BOTTOMLEFT, WUI_RectL[i] + WUI_HudCenterDX, WUI_RectB[i])
        call BlzFrameSetAbsPoint(WUI_RectFrame[i], FRAMEPOINT_TOPRIGHT, WUI_RectR[i] + WUI_HudCenterDX, WUI_RectT[i])
        set i = i + 1
    endloop
    if WUI_AllyColor != null then
        call WUI_Place(WUI_AllyColor, WUI_ALLY_COLOR_X + WUI_HudCenterDX, WUI_ALLY_COLOR_Y, WUI_ALLY_COLOR_SIZE, WUI_ALLY_COLOR_SIZE)
    endif
    if WUI_NativeBack != null then
        call BlzFrameClearAllPoints(WUI_NativeBack)
        call BlzFrameSetAbsPoint(WUI_NativeBack, FRAMEPOINT_BOTTOMLEFT, WUI_CHASSIS_LEFT + left, 0.000)
        call BlzFrameSetAbsPoint(WUI_NativeBack, FRAMEPOINT_TOPRIGHT, WUI_HUD_RIGHT + shift, WUI_CHASSIS_TOP)
    endif
    if WUI_HudPanel != null then
        call BlzFrameClearAllPoints(WUI_HudPanel)
        call BlzFrameSetAbsPoint(WUI_HudPanel, FRAMEPOINT_BOTTOMLEFT, WUI_CHASSIS_LEFT + left, 0.000)
        call BlzFrameSetAbsPoint(WUI_HudPanel, FRAMEPOINT_TOPRIGHT, WUI_HUD_RIGHT + shift, WUI_CHASSIS_TOP)
    endif
    if WUI_InfoBack != null then
        call BlzFrameClearAllPoints(WUI_InfoBack)
        call BlzFrameSetAbsPoint(WUI_InfoBack, FRAMEPOINT_BOTTOMLEFT, WUI_HUD_RIGHT + shift, 0.000)
        call BlzFrameSetAbsPoint(WUI_InfoBack, FRAMEPOINT_TOPRIGHT, WUI_CHASSIS_RIGHT + shift, WUI_CHASSIS_TOP)
    endif
    if WUI_InfoChrome != null then
        call BlzFrameClearAllPoints(WUI_InfoChrome)
        call BlzFrameSetAbsPoint(WUI_InfoChrome, FRAMEPOINT_BOTTOMLEFT, WUI_HUD_RIGHT + shift, 0.000)
        call BlzFrameSetAbsPoint(WUI_InfoChrome, FRAMEPOINT_TOPRIGHT, WUI_CHASSIS_RIGHT + shift, WUI_CHASSIS_TOP)
    endif
    if WUI_Terrain != null then
        call WUI_Place(WUI_Terrain, WUI_ALLY_COLOR_X + WUI_HudCenterDX, WUI_TERRAIN_Y, WUI_ALLY_COLOR_SIZE, WUI_ALLY_COLOR_SIZE)
    endif
    if WUI_NativeTooltip != null then
        call BlzFrameClearAllPoints(WUI_NativeTooltip)
        call BlzFrameSetAbsPoint(WUI_NativeTooltip, FRAMEPOINT_BOTTOMRIGHT, WUI_CHASSIS_RIGHT + shift - 0.004, WUI_CHASSIS_TOP + WUI_NATIVE_TIP_LIFT)
        call BlzFrameSetSize(WUI_NativeTooltip, WUI_NATIVE_TIP_WIDTH, 0.050)
    endif
    set i = 0
    loop
        exitwhen i >= 6
        if WUI_Item[i] != null then
            call WUI_PlaceNativeItem(WUI_Item[i], WUI_ItemX(i), WUI_ItemY(i), WUI_ITEM_SIZE)
        endif
        set i = i + 1
    endloop
    call WUI_PlaceItemInfo()
    call WUI_LayoutCommands(WUI_CompactCommands)
    call WUI_PlaceBuffBar()
    set WUI_HudRevision = WUI_HudRevision + 1
    call WUI_ApplyPanelPreferences()
endfunction

function WUI_SetHudShift takes real shift returns nothing
    call WUI_SetHud(shift, WUI_HudArgLeft)
endfunction

// 15.12b: local. Re-centre the bottom block after the minimap or the info side
// was shown / hidden (both change its width). No handles; safe everywhere.
function WUI_RecenterHud takes nothing returns nothing
    if WUI_HudArgSet and RAbsBJ(WUI_HudCenterFor(WUI_HudArgShift - WUI_HUD_SHIFT_TRIM, WUI_HudArgLeft - WUI_HUD_LEFT_TRIM) - WUI_HudCenterDX) > 0.0001 then
        call WUI_SetHud(WUI_HudArgShift, WUI_HudArgLeft)
    endif
endfunction

private function WUI_CreateGhostControls takes nothing returns nothing
    local framehandle part
    set WUI_Ghost[0] = WUI_GhostIcon("WOSGhostLink", "UI\\WOS\\wos-app-link.blp", WUI_TopActionX(3), 0.584, 0.022)
    set WUI_Ghost[1] = WUI_GhostIcon("WOSGhostMusic", "UI\\WOS\\glyph-music.blp", WUI_TopActionX(4), 0.584, 0.022)
    set WUI_Ghost[2] = BlzCreateFrameByType("BACKDROP", "WOSGhostDiscord", WUI_InfoOwner, "", 0)
    call WUI_PlaceToolbar(WUI_Ghost[2], 1, 0)
    call WUI_ThemeTexture(WUI_Ghost[2], "UI\\WOS\\toolbar-community.blp", 0, true)
    call BlzFrameSetEnable(WUI_Ghost[2], false)
    // Inherit panel preferences without re-showing an already released ghost.
    call BlzFrameSetParent(WUI_Ghost[2], WUI_InfoOwner)
    set part = BlzCreateFrameByType("BACKDROP", "WOSGhostDiscordIcon", WUI_Ghost[2], "", 0)
    call BlzFrameSetAllPoints(part, WUI_Ghost[2])
    call WUI_ThemeTexture(part, "UI\\WOS\\discord.blp", 0, true)
    call BlzFrameSetEnable(part, false)
    // 09.12e: no Hide UI ghost; the real button exists from bootstrap (WUI_HideButton).
    set part = null
endfunction

// 0 Link + Music, 1 Discord, 2 Hide UI + Shop Key.
function WUI_ReleaseGhost takes integer which returns nothing
    if which == 0 then
        call BlzFrameSetVisible(WUI_Ghost[0], false)
        call BlzFrameSetVisible(WUI_Ghost[1], false)
    elseif which == 1 then
        call BlzFrameSetVisible(WUI_Ghost[2], false)
    else
        call BlzFrameSetVisible(WUI_Ghost[3], false)
    endif
endfunction

// Alt+A and the button click belong to the engine; the mode is per client,
// so only the local texture follows it (no sync event).
private function WUI_WatchAllyColor takes nothing returns nothing
    local integer state = GetAllyColorFilterState()
    if state == WUI_AllyColorState or WUI_AllyColorGlyph == null then
        return
    endif
    set WUI_AllyColorState = state
    if state == 1 then
        call WUI_ThemeTexture(WUI_AllyColorGlyph, "UI\\WOS\\glyph-allycolor-1.blp", 0, true)
    elseif state == 2 then
        call WUI_ThemeTexture(WUI_AllyColorGlyph, "UI\\WOS\\glyph-allycolor-2.blp", 0, true)
    else
        call WUI_ThemeTexture(WUI_AllyColorGlyph, "UI\\WOS\\glyph-allycolor.blp", 0, true)
    endif
endfunction

private function WUI_CoreTick takes nothing returns nothing
    call WUI_WatchCover()
    call WUI_CapturePulse()
    call WUI_WatchAllyColor()
    call WUI_RefreshDocks()
endfunction

private function WUI_FxStrip takes framehandle box, string texture, integer k returns framehandle
    local framehandle strip = BlzCreateFrameByType("BACKDROP", "WOSPressHaloStrip", box, "", k)
    call WUI_ThemeTexture(strip, texture, 0, true)
    call BlzFrameSetEnable(strip, false)
    return strip
endfunction

private function WUI_VeilLayer takes string name, string texture, integer level, integer k returns framehandle
    local framehandle frame = BlzCreateFrameByType("BACKDROP", name, WUI_Root, "", k)
    call WUI_ThemeTexture(frame, texture, 0, true)
    call BlzFrameSetLevel(frame, level)
    call BlzFrameSetEnable(frame, false)
    call BlzFrameSetVisible(frame, false)
    return frame
endfunction

// 09.12, synchronous: press halo pool (a passive box with four soft theme strips
// centred on its edges; the box alpha fades all four) and the window veil sets.
private function WUI_FxCreatePool takes nothing returns nothing
    local integer k = 0
    local real t = WUI_FX_LINE * 0.5
    local framehandle box
    local framehandle strip
    if WUI_FxFrame[0] != null or WUI_Root == null then
        return
    endif
    loop
        exitwhen k >= WUI_FX_MAX
        set box = BlzCreateFrameByType("FRAME", "WOSPressHalo", WUI_Root, "", k)
        call BlzFrameSetLevel(box, 250)
        call BlzFrameSetEnable(box, false)
        call BlzFrameSetSize(box, 0.02, 0.02)
        set strip = WUI_FxStrip(box, WUI_FX_TEXTURE_H, k * 4)
        call BlzFrameSetPoint(strip, FRAMEPOINT_TOPLEFT, box, FRAMEPOINT_TOPLEFT, -t, t)
        call BlzFrameSetPoint(strip, FRAMEPOINT_BOTTOMRIGHT, box, FRAMEPOINT_TOPRIGHT, t, -t)
        set strip = WUI_FxStrip(box, WUI_FX_TEXTURE_H, k * 4 + 1)
        call BlzFrameSetPoint(strip, FRAMEPOINT_TOPLEFT, box, FRAMEPOINT_BOTTOMLEFT, -t, t)
        call BlzFrameSetPoint(strip, FRAMEPOINT_BOTTOMRIGHT, box, FRAMEPOINT_BOTTOMRIGHT, t, -t)
        set strip = WUI_FxStrip(box, WUI_FX_TEXTURE_V, k * 4 + 2)
        call BlzFrameSetPoint(strip, FRAMEPOINT_TOPLEFT, box, FRAMEPOINT_TOPLEFT, -t, t)
        call BlzFrameSetPoint(strip, FRAMEPOINT_BOTTOMRIGHT, box, FRAMEPOINT_BOTTOMLEFT, t, -t)
        set strip = WUI_FxStrip(box, WUI_FX_TEXTURE_V, k * 4 + 3)
        call BlzFrameSetPoint(strip, FRAMEPOINT_TOPLEFT, box, FRAMEPOINT_TOPRIGHT, -t, t)
        call BlzFrameSetPoint(strip, FRAMEPOINT_BOTTOMRIGHT, box, FRAMEPOINT_BOTTOMRIGHT, t, -t)
        call BlzFrameSetVisible(box, false)
        set WUI_FxFrame[k] = box
        set k = k + 1
    endloop
    set k = 0
    // Sets 0 .. WUI_VEIL_MAX - 1 serve windows, set WUI_VEIL_MAX the page wipe.
    loop
        exitwhen k > WUI_VEIL_MAX
        set WUI_VeilFrame[k] = WUI_VeilLayer("WOSWindowVeil", "UI\\WOS\\arena-wipe-veil.blp", 140, k)
        set WUI_VeilRim[k] = WUI_VeilLayer("WOSWindowVeilRim", "UI\\WOS\\arena-wipe-rim.blp", 141, k)
        set WUI_VeilLogo[k] = WUI_VeilLayer("WOSWindowVeilLogo", "UI\\WOS\\arena-wipe-logo.blp", 142, k)
        set WUI_VeilOwner[k] = 0
        set k = k + 1
    endloop
    set box = null
    set strip = null
endfunction

private function WUI_DrainReadyStep takes nothing returns nothing
    local integer index = WUI_ReadyDrainIndex
    // Negative slots run the HUD before any registered window. Never catch up
    // multiple owners on the same callback, even after a long frame.
    if index <= 0 then
        set WUI_ReadyDrainIndex = index + 1
        call TimerStart(WUI_ReadyDrainTimer, WUI_STAGE_PERIOD, false, function WUI_DrainReadyStep)
        if index == -7 then
            call WUI_CreateTestHelp()
        elseif index == -6 then
            call WUI_CreateControls()
        elseif index == -5 then
            call WUI_WatchAllyColor()
            call WUI_CreateRestart()
            call WUI_CreateFeed()
        elseif index == -4 then
            call WUI_CreateGameInfo()
        elseif index == -3 then
            call WUI_CreateGhostControls()
            call WUI_LayoutRightColumn()
        elseif index == -2 then
            call WUI_CreateHUDChrome()
        elseif index == -1 then
            call WUI_CreateAreaWipe()
            if WUI_PanelToggleTrig != null then
                call TriggerAddAction(WUI_PanelToggleTrig, function WUI_RecenterHud)
            endif
        else
            set WUI_Ready = true
            if WUI_ENABLE_HOTKEYS then
                call WUI_CreateHotkeyEditor()
            endif
        endif
        return
    endif
    if index <= WUI_ReadyCount then
        set WUI_ReadyDrainIndex = index + 1
        set WUI_ReadyOk = false
        call TriggerExecute(WUI_ReadyOwner[index])
        if not WUI_ReadyOk then
            set WUI_ReadyFailed = WUI_ReadyFailed + " #" + I2S(index)
        endif
        call DestroyTrigger(WUI_ReadyOwner[index])
        set WUI_ReadyOwner[index] = null
        call TimerStart(WUI_ReadyDrainTimer, WUI_STAGE_PERIOD, false, function WUI_DrainReadyStep)
        return
    endif
    if WUI_ReadyFailed != "" then
        call DisplayTimedTextToPlayer(GetLocalPlayer(), 0.0, 0.0, 30.0, "|cffff7070WOS UI: interface part" + WUI_ReadyFailed + " of " + I2S(WUI_ReadyCount) + " stopped while loading (op limit). Please report this number.|r")
    endif
    set WUI_ReadyCount = 0
    set WUI_ReadyDrainIndex = 1
    set WUI_ReadyFailed = ""
    if WUI_ReadyDrainDone then
        return
    endif
    set WUI_ReadyDrainDone = true
    call TimerStart(WUI_DockTimer, 0.10, true, function WUI_CoreTick)
    call WUI_FxCreatePool()
    call WUI_AnimStart()
endfunction

// The shop and picker register at 6 and 10 seconds, after OnReady has
// switched to immediate execution. Reuse the queue without restarting the HUD.
function WUI_QueueStartup takes code callback returns nothing
    local trigger owner = CreateTrigger()
    set WUI_ScanGeneration = WUI_ScanGeneration + 1
    call TriggerAddAction(owner, callback)
    call TriggerAddAction(owner, function WUI_OwnerFinished)
    set WUI_ReadyCount = WUI_ReadyCount + 1
    set WUI_ReadyOwner[WUI_ReadyCount] = owner
    if WUI_ReadyDrainDone and WUI_ReadyCount == 1 then
        call TimerStart(WUI_ReadyDrainTimer, WUI_STAGE_PERIOD, false, function WUI_DrainReadyStep)
    endif
    set owner = null
endfunction

private function WUI_Bootstrap takes nothing returns nothing
    local framehandle board
    local framehandle part
    call TimerStart(WUI_InputClock,10000000.0,false,null)
    call DestroyTimer(WUI_BootTimer)
    set WUI_BootTimer = null
    // Same dependency order as the backup: templates first, then UI owners.
    // Engine templates already exist in-game; reloading them causes duplicate definitions.
    set WUI_FrameDefinitionsReady = BlzLoadTOCFile("UI\\WOS\\Templates.toc")
    set WUI_MusicDefinitionsReady = WUI_FrameDefinitionsReady
    set WUI_ChargeDefinitionsReady = WUI_FrameDefinitionsReady
    // Each owner checks its definitions; mode controls retain their passive fallback.
    set WUI_SimpleRoot = BlzGetFrameByName("ConsoleUI", 0)
    // 10.12: stock Esc/Allies/Log frames - one synchronous lookup (desync fix).
    call WUI_ThemeEscCache()
    // Keep the service board ROOT visible: hidden parents hide their children.
    // Its visual children alone are hidden. No players' existing boards are replaced.
    set WUI_ServiceBoard = CreateLeaderboardBJ(bj_FORCE_ALL_PLAYERS, "WOS UI")
    call LeaderboardSetSizeByItemCount(WUI_ServiceBoard, 0)
    call LeaderboardDisplay(WUI_ServiceBoard, true)
    set board = BlzGetFrameByName("Leaderboard", 0)
    if board == null then
        set board = BlzGetOriginFrame(ORIGIN_FRAME_GAME_UI, 0)
    else
        call BlzFrameSetSize(board, 0.00, 0.00)
        set part = BlzGetFrameByName("LeaderboardBackdrop", 0)
        if part != null then
            call BlzFrameSetVisible(part, false)
        endif
        set part = BlzGetFrameByName("LeaderboardTitle", 0)
        if part != null then
            call WUI_ThemeText(part, "")
        endif
    endif
    set WUI_Root = WUI_Passive("WOSIndependentRoot", board)
    call WUI_Place(WUI_Root, 0.00, 0.00, 0.0001, 0.0001)
    // Never disable the ancestor of interactive controls.
    call BlzFrameSetEnable(WUI_Root, true)
    call BlzFrameSetVisible(WUI_Root, true)
    // One shared passive FRAME parent preserves child availability on Hide UI.
    set WUI_TopActionOwner = BlzCreateFrameByType("FRAME", "WOSTopActions", WUI_Root, "", 0)
    call BlzFrameSetLevel(WUI_TopActionOwner, WUI_TOP_STRIP_LEVEL + 1)
    call WUI_RegisterTopControl(WUI_TopActionOwner)
    call BlzFrameSetVisible(WUI_TopActionOwner, WUI_TopVisible)
    set WUI_HudLeft = 0.00 - WUI_HUD_LEFT_TRIM
    set WUI_HudShift = 0.00 - WUI_HUD_SHIFT_TRIM
    call SetAllyColorFilterState(2)
    set WUI_ReadyDrainIndex = -7
    call TimerStart(WUI_ReadyDrainTimer, WUI_STAGE_PERIOD, false, function WUI_DrainReadyStep)
    // The FPS line appears only once the game shows it; look for it a while.
    set board = null
    set part = null
endfunction

private function WUI_BootTheme takes nothing returns nothing
    call WUI_ThemeInit()
    call TimerStart(WUI_BootTimer, WUI_STAGE_PERIOD, false, function WUI_Bootstrap)
endfunction

// Register synchronously. Opening is local presentation; cancellation sends nothing.
// 0 = team ping wheel, 1 = emote wheel.
function WUI_EnterWheel takes integer kind returns nothing
    local integer pid = GetPlayerId(GetLocalPlayer())
    if kind == 0 then
        set EmojiPanelOpen[pid] = false
        set EmojiHold = false
        set EmojiHover = 0
        if EmojiPanel != null then
            call BlzFrameSetVisible(EmojiPanel, false)
            call BlzFrameSetVisible(EmojiCloseButton, false)
            call BlzFrameSetVisible(EmojiCooldownText, false)
            call BlzFrameSetVisible(EmojiHoverGlow, false)
            call BlzFrameSetVisible(EmojiPrev, false)
            call BlzFrameSetVisible(EmojiNext, false)
            call BlzFrameSetVisible(EmojiPageText, false)
        endif
    elseif kind == 1 then
        set TMP_WheelCancelled = TMP_ZHeld
        set TMP_Open = false
        set TMP_Hover = 0
        if TMP_Panel != null then
            call BlzFrameSetVisible(TMP_Panel, false)
            call BlzFrameSetVisible(TMP_Hint, false)
        endif
    endif
endfunction

// Direct agreed transitions. 0=shop, 1=statistics, 2=music, 3=guide, 4=settings,
// 5=career (UI) window (09.12b: exclusive with all of them).
// Called only from agreed key/frame/unit/sync events, never inside a local branch.
// Every owner closes shared state for the same explicit viewer before drawing locally.
function WUI_EnterExclusiveWindow takes integer kind, player viewer returns nothing
    local integer pid = GetPlayerId(viewer)
    local boolean hadStats
    if viewer == null or kind < -1 or kind > 5 then
        return
    endif
    if kind != 4 then
        call WUI_CloseSettingsFor(viewer)
    endif
    call WUI_StopPingTarget(viewer)
    set hadStats = WOS_STATS_IsOpen[pid]
    if kind != 0 then
        set Shop_Active[pid] = false
    endif
    call WUI_SetShopRmb(pid, kind == 0 and Shop_Active[pid])
    if kind != 1 then
        set WOS_STATS_IsOpen[pid] = false
    endif
    if kind != 2 then
        set lmpVisible[pid] = false
    endif
    if kind != 3 then
        set ss_HelpOpen[pid] = false
        set ss_HelpLeft[pid] = 0.00
    endif
    if GetLocalPlayer() == viewer then
        if WUI_WindowPart[12] != null then
            call WUI_AnimSetVisible(WUI_WindowPart[12], false)
        endif
        if kind != 0 then
            set WUI_ShopCloseSerial = WUI_ShopCloseSerial + 1
            if WUI_WindowPart[0] != null then
                call WUI_ReleaseShopTextFocus()
                call WUI_AnimSetVisible(WUI_WindowPart[0], false)
            endif
        endif
        if kind != 1 then
            if WUI_WindowPart[1] != null then
                call WUI_AnimSetVisible(WUI_WindowPart[1], false)
            endif
            if hadStats then
                if pid < 10 and FRAME_Swap[pid] != null and FRAME_Repick[pid] != null then
                    call WUI_DockLeftAction(FRAME_Swap[pid], 3)
                    call WUI_DockLeftAction(FRAME_Repick[pid], 4)
                endif
            endif
        endif
        if kind != 2 and WUI_WindowPart[4] != null then
            call WUI_AnimSetVisible(WUI_WindowPart[4], false)
            call WUI_AnimSetVisible(WUI_WindowPart[5], false)
            call WUI_AnimSetVisible(WUI_WindowPart[6], false)
            call WUI_AnimSetVisible(WUI_WindowPart[7], false)
            call BlzFrameSetVisible(WUI_WindowPart[8], WUI_TopVisible)
        endif
        if kind != 3 and WUI_WindowPart[9] != null then
            call WUI_AnimSetVisible(WUI_WindowPart[9], false)
        endif
        if kind != 5 and WUI_WindowPart[10] != null then
            call WUI_AnimSetVisible(WUI_WindowPart[10], false)
        endif
    endif
endfunction

// Escape depends on local capture state; only its authenticated request is local.
private function WUI_OnExclusiveCloseSync takes nothing returns nothing
    if BlzGetTriggerSyncData() == "-1" then
        call WUI_EnterExclusiveWindow(-1, GetTriggerPlayer())
        if GetLocalPlayer() == GetTriggerPlayer() then
            set MV_View = -1
            if WUI_WindowPart[11] != null then
                call WUI_AnimSetVisible(WUI_WindowPart[11], false)
            endif
        endif
    endif
endfunction

private function WUI_OnWindowEscape takes nothing returns nothing
    local integer pid = GetPlayerId(GetTriggerPlayer())
    if GetLocalPlayer() == GetTriggerPlayer() and not WUI_HotkeyEdit[pid] and WUI_CaptureChannel[pid] < 0 and WUI_SlotCapture[pid] < 0 and (WUI_EscCaptureAt[pid] <= 0.0 or TimerGetElapsed(WUI_InputClock) - WUI_EscCaptureAt[pid] > 0.35) then
        // Presentation starts closing immediately; the existing sync still closes shared modal state.
        if WUI_WindowPart[12] != null then
            call WUI_AnimSetVisible(WUI_WindowPart[12], false)
        endif
        // The compact Damage Stats panel (part 13) stays open; Esc closes only its details window.
        if WUI_WindowPart[14] != null then
            call BlzFrameSetVisible(WUI_WindowPart[14], false)
        endif
        call WUI_SetLinkPopupOpen(WUI_LINK_DISCORD, false)
        call WUI_SetLinkPopupOpen(WUI_LINK_APP, false)
        call BlzSendSyncData("WUIWCLOSE", "-1")
        call WUI_CloseMenuDrop()
    endif
endfunction

private function WUI_InitWindowEscape takes nothing returns nothing
    local trigger keys = CreateTrigger()
    local trigger stateSync = CreateTrigger()
    local integer pid = 0
    local integer meta
    loop
        exitwhen pid >= bj_MAX_PLAYER_SLOTS
        call BlzTriggerRegisterPlayerSyncEvent(stateSync, Player(pid), "WUIWCLOSE", false)
        set meta = 0
        loop
            exitwhen meta >= 16
            call BlzTriggerRegisterPlayerKeyEvent(keys, Player(pid), OSKEY_ESCAPE, meta, true)
            call BlzTriggerRegisterPlayerKeyEvent(keys, Player(pid), OSKEY_ESCAPE, meta, false)
            set meta = meta + 1
        endloop
        set pid = pid + 1
    endloop
    call TriggerAddCondition(keys, Condition(function WUI_AcceptKeyDown))
    call TriggerAddAction(keys, function WUI_OnWindowEscape)
    call TriggerAddAction(stateSync, function WUI_OnExclusiveCloseSync)
    set stateSync = null
    set keys = null
endfunction

private function WUI_Init takes nothing returns nothing
    local integer i = 0
    loop
        exitwhen i >= bj_MAX_PLAYER_SLOTS
        set WUI_HudModeOf[i] = 2
        set WUI_CaptureChannel[i] = -1
        set WUI_SlotCapture[i] = -1
        set i = i + 1
    endloop
    // Custom skill/item keys (Settings window) fire through this trigger; keys are
    // registered per player when bound or restored from the saved settings.
    if WUI_SlotKeyTrigger == null then
        set WUI_SlotKeyTrigger = CreateTrigger()
        call TriggerAddCondition(WUI_SlotKeyTrigger, Condition(function WUI_AcceptKeyDown))
        call TriggerAddAction(WUI_SlotKeyTrigger, function WUI_OnSlotKey)
    endif
    // TEST keeps stock Warcraft frames; retain input defaults and gameplay APIs.
    static if LIBRARY_WOSTestNativeUI then
        return
    endif
    call WUI_OnReady(function WUI_InitWindowEscape)
    call TimerStart(WUI_BootTimer, 0.50, false, function WUI_BootTheme)
endfunction

endlibrary
