library GearSystems initializer Init uses GearSystems2, DebuffBars
    function interface GearDebuffClearHook takes unit target returns nothing
    globals
        GearDebuffClearHook GearElementDebuffClear = 0
        GearDebuffClearHook GearNahidaDebuffClear = 0
        GearDebuffClearHook GearBarraganDebuffClear = 0
        // Hashed once at map load (was StringHash(...) on every call).
        private integer SH_SKILL_ALUCARD_R = StringHash("morph r")
        private integer SH_ASTA_E = StringHash("asta e")
        private integer SH_DEBUFF_IMMUNE = StringHash("debuff immune")
        private integer SH_ERZA_G2_ACTIVE = StringHash("erza g2 active")
        private integer SH_ERZA_G2_TYPE = StringHash("erza g2 type")
        private integer SH_FIRE_ARMOR_PAS = StringHash("fire armor pas")
        private integer SH_GOJO_E = StringHash("gojo e")
        private integer SH_INORI_E_ACTIVE = StringHash("Inori E Active")
        private integer SH_INORI_AURA_DISABLED = StringHash("Inori aura disabled")
        private integer SH_INORI_AURA_MODE_T = StringHash("mode t")
        boolean array WOS_HeroMusicOff // 03.12b: "-stopmusic" - hero ability music (Ricardo T2 soundtrack) muted for this player
        private integer SH_INORI_HEAL_AMP = StringHash("Inori Heal Amp") // % (Systems2 GetHealAmp / SetHpCurrent2WithSource)
        private integer SH_INORI_SPELL_VAMP = StringHash("Inori Spell Vamp") // % (DmgSys)
        private integer SH_INORI_AURA_CURRENT_T = StringHash("current t")
        private integer SH_KIT_TYPE = StringHash("kit type")
        private integer SH_MODE_G = StringHash("mode g")
        private integer SH_MODE_T = StringHash("mode t")
        private integer SH_NAOFUMI_SHIELD = StringHash("naofumi shield")
        private integer SH_PATRIOT_E = StringHash("patriot e")
        private integer SH_Q_ARMOR_ACTIVE = StringHash("q armor active")
        private integer SH_RAIDEN_T = StringHash("raiden t")
        private integer SH_RIMURU_EVOL_1 = StringHash("rimuru evol 1")
        private integer SH_RIMURU_EVOL_2 = StringHash("rimuru evol 2")
        private integer SH_SABER_W = StringHash("saber w")
        private integer SH_STYLE = StringHash("style")
        private integer SH_TOMIOKA_ADD_DMG = StringHash("tomioka add dmg")
            integer SH_DEEPWOOD_END = StringHash("deepwood memories end")
        integer SH_DEEPWOOD_FLOWER = StringHash("deepwood flower") // 08.12: 1 = the mark is from Flower of Paradise Lost
        integer SH_DREAMS_END = StringHash("dreams of wisdom end")
        integer SH_DREAMS_STACKS = StringHash("dreams of wisdom stacks")
endglobals

globals
    hashtable WOS_MiniUnits = InitHashtable()
    integer WOS_MiniCount = 0
    unit array WOS_MiniUnit
    unit array WOS_MiniSource
    string array WOS_MiniTexture
    string array WOS_MiniRound
    string array WOS_MiniRingPath
    // Classic dot mode (per player, WUI_MiniDotsOf, saved in the settings U record): Dot<colour>.blp, no portrait.
    string array WOS_MiniDotPath
    constant real WOS_MINI_DOT_SIZE = 0.0075
    // Frame pool drawn over the native minimap (WOS_MiniBuild).
    constant integer WOS_MINI_POOL = 24
    constant real WOS_MINI_SIZE = 0.012
    // Own marker: always white and larger. Direction arrows: small, tinted with the owner colour.
    constant real WOS_MINI_SELF_SCALE = 1.40
    constant real WOS_MINI_ARROW_SIZE = 0.0065
    framehandle array WOS_MiniArrow
    real array WOS_MiniLastX
    real array WOS_MiniLastY
    real array WOS_MiniMoveAge
    integer array WOS_MiniDir
    integer array WOS_MiniRgb
    framehandle WOS_MiniMap = null
    framehandle array WOS_MiniRingFrame
    framehandle array WOS_MiniFace
    boolean WOS_MiniFramesReady = false
    integer WOS_MiniShown = 0
    // Last values written to each pool slot (local presentation, may differ per client):
    // the 0.20 s redraw skips texture/level/size/point natives that would not change.
    // WOS_MiniSlotLevel 0 = slot never drawn (forces every write once).
    integer array WOS_MiniSlotLevel
    string array WOS_MiniSlotRing
    string array WOS_MiniSlotFace
    integer array WOS_MiniSlotFaceShown
    real array WOS_MiniSlotSize
    real array WOS_MiniSlotX
    real array WOS_MiniSlotY
    string array WOS_MiniSlotArrow
    integer array WOS_MiniSlotArrowRgb
    real array WOS_MiniSlotArrowSize
    // Round portrait table: button icon -> ReplaceableTextures\WOSMinimap\<icon>.
    string array WOS_MiniFrom
    string array WOS_MiniTo
    integer WOS_MiniTable = -1
    // Zoomed minimap (2026-11-12). The native minimap shows camera bounds + camera margins
    // (map start: bounds + 512/256 margins = the whole map). Per area a square VIEW around the rect
    // (side = max(w, h, WOS_MINI_MIN_SIDE)); camera bounds = view minus margins, so the native minimap
    // (its dots, pings, clicks) maps exactly onto the view, and BlzChangeMinimapTerrainTex swaps the
    // picture (tools/build_minimap_areas.py). Data synchronous, texture/bounds per local player.
    // Area 0 = whole map, 1 = gg_rct_Base, 2 = gg_rct_Arena, 3 = gg_rct_Cage (Kenjaku Prison Realm).
    constant real WOS_MINI_MIN_SIDE = 1280.00
    integer array WOS_MiniArea
    integer WOS_MiniTexLocal = -1 // local client only: area whose minimap picture is loaded (skip reloads)
    real array WOS_MiniViewMinX
    real array WOS_MiniViewMinY
    real array WOS_MiniViewMaxX
    real array WOS_MiniViewMaxY
    // Sukuna on the minimap: round icon fading in over the native ping + red safe-zone ring.
    framehandle WOS_SukunaMiniZone = null
    framehandle WOS_SukunaMiniIcon = null
    boolean WOS_SukunaMiniOn = false
    real WOS_SukunaMiniX = 0.00
    real WOS_SukunaMiniY = 0.00
    real WOS_SukunaMiniTarget = 0.00
    real WOS_SukunaMiniRadius = 0.00
    real WOS_SukunaMiniAge = 0.00
    group TransformCloneEnumGroup = CreateGroup()
    boolexpr TransformCloneFilterExpr = null
    unit TransformFilterHero = null
    integer TransformFilterHeroId = 0
    // Mera Mera Evolved shield (Items.j MeraShield_Start): remaining / max absorb amount on the hero handle
    integer SH_MERA_SHIELD = StringHash("mera shield")
    integer SH_MERA_SHIELD_MAX = StringHash("mera shield max")
endglobals

globals
    // UTF-8: complete Russian and Ukrainian alphabets, upper- and lowercase.
    string PlayerNameCyrillic = "АБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯЄІЇҐабвгдеёжзийклмнопрстуфхцчшщъыьэюяєіїґ"
endglobals
    globals
        unit array DummyPlayer2
        unit array DummyPlayer3
        private unit array BlackClover_Dummy
        unit array DummyDebuff1
        boolean ShowDmgTestText = true
        rect dummyrect 
        real decordmg
        unit decorunit
        boolexpr NoDecor_Cond
        effect array DBGEFFCLONE 
        integer array level_id
        integer Fire_ID = 'h008'
        integer FakeAbi2_ID = 'A01S'
        integer DummyE_ID = 'h00E'
        integer DummyR_ID = 'h00D'
        real decor_x 
        real decor_y 
        real decor_aoe 
        real str_hpregen = 0.2
        real int_mpregen = 0.15    
        real agi_as = 0.007 
        real agi_ms = 0.72 // war3mapMisc AgiMoveBonus (0.6 +20%); synced by tools/install_gameplay_constants.py
        real agi_def = 0.1
        real armor_resist = 0

        // Глобальная эффективность брони в процентах.
        // Менять силу всей брони в карте нужно только здесь:
        //   100.0 = текущая эффективность: 1 броня даёт +1% физического эффективного здоровья;
        //   125.0 = броня на 25% сильнее: 1 броня даёт +1.25% физического эффективного здоровья;
        //    75.0 = броня на 25% слабее: 1 броня даёт +0.75% физического эффективного здоровья;
        //     0.0 = броня не уменьшает физический урон.
        // Рекомендуемый диапазон для баланса: 75.0-150.0. Отрицательное значение ниже
        // безопасно считается как 0.0. Значения выше 200.0 делают броню очень сильной.
        // Ориентир для 21.1 брони (6.1 базовой + бафф 15):
        //   100.0 = 17.42% физического сопротивления;
        //   125.0 = 20.87% физического сопротивления;
        //   150.0 = 24.04% физического сопротивления.
        real ARMOR_EFFECTIVENESS_PERCENT = 105.0
        // Resistances (all in one place):
        // WOS_ARMOR_PER_AGI    - armor the engine gives per Agility point (gameplay constant);
        // WOS_PHYS_RES_PER_AGI - armor counted per Agility for physical resistance (+50% over native armor);
        // WOS_MAG_RES_PER_INT  - armor-equivalent per Intelligence for magic resistance.
        // Both use the armor formula: effective = value x ARMOR_EFFECTIVENESS_PERCENT / 100,
        // resistance = effective / (100 + effective).
        real WOS_ARMOR_PER_AGI = 0.1
        // 10.12: resist from Agility / Intelligence 0.15 -> 0.125 (~-17%, round value).
        real WOS_PHYS_RES_PER_AGI = 0.125
        real WOS_MAG_RES_PER_INT = 0.125
        real WOS_ITEM_MAG_RES_CAP = 70.0 // max sum of item magic resistance, straight %
        real WOS_ITEM_PHYS_RES_CAP = 70.0 // max sum of item physical resistance, straight %
        // RESIST CAP: change only here. Max of armor/Int resistance + item resistance
        // (they add up), %. Used by DamageBlock (damage + UI resist values) and by the
        // resist / Agility / Intelligence / shop DEFENSIVE tooltips.
        real WOS_RES_SUM_CAP = 80.0
        real HeroE_StaticDamage = 100.0 // 08.12b: flat damage added to every hero E (split over its ticks/hits)
        integer SH_ERZA_OVERLOAD_MPREGEN = StringHash("erza overload mpregen") // 09.12: Erza Overload 6+ stacks, % mana regeneration (GetMpRegen / HealAmp_Apply read)
        integer SH_RAIDEN_MORPH = StringHash("raiden morph") // 09.12: 1 while Raiden transforms into T / T2 (Raiden.j writes, DamageBlock reads)
        real Raiden_MorphResist = 50.0 // 09.12: % damage resist during that transformation (shared resist pool, cap WOS_RES_SUM_CAP)
        // 09.12 Chase (dash to a target), GearChaseBegin/End/Whiff/Time below DamageBlock helpers:
        // while a hero dashes at a target, a hit's total resistance below WOS_CHASE_RES_CAP % gains
        // up to WOS_CHASE_RES_ADD points, never above the cap. Buff A1D0/B0A0 "Charge" only shows it.
        real WOS_CHASE_RES_ADD = 30.0
        real WOS_CHASE_RES_CAP = 50.0
        real WOS_CHASE_MAX_TIME = 5.0 // safety: the chase state expires by itself (= buff duration)
        real WOS_CHASE_REFUND_CD = 60.0 // % of the full cooldown returned when the dash misses
        real WOS_CHASE_SLACK = 1200.0 // chase limit is at least start distance + this (target may run/blink)
        integer WOS_ChaseBuffAbi_ID = 'A1D0' // tools/stage_chase_buff.py (Ainf copy, cast by a dummy)
        integer WOS_ChaseBuff_ID = 'B0A0'
        timer WOS_ChaseClock = null
        integer SH_WOS_CHASE_UNTIL = StringHash("wos_chase_until")

        integer LetterCheck = 7
        rect REC     
       
        string array PlayerColor
    endglobals
    globals
    integer array HeroShopRegistry
    integer array HeroPickPage
    integer array HeroPickSlot
    integer HeroShopCount = 0
    boolean HeroShopRegistryReady = false

    // Общая test-mode логика размещена до Shop и Hero Pick.
    // 0 — обычный выбор, 1 — вражеский TestUnit, 2 — союзный TestAllyUnit.
    unit TestUnit = null
    unit TestAllyUnit = null
    integer array TestUnitPickMode
    player TestUnitController = null
    player TestAllyUnitController = null
    integer TestUnitPlayerId = 6
    integer TestAllyUnitPlayerId = 1
    integer TestUnitPickEnemy = 1
    integer TestUnitPickAlly = 2
    // Every test dummy, indexed by its owner slot (Hero[slot] == dummy):
    // 0 none, TestUnitPickEnemy / TestUnitPickAlly. TestUnit / TestAllyUnit are the
    // dummies in the reserved slots 6 / 1; extra dummies take free empty slots.
    integer array TestDummyMode
    player array TestDummyController
endglobals
// TestMode: any enemy/ally test dummy (reserved slot or an extra one).
function TestUnit_IsDummy takes unit u returns boolean
    local integer owner
    if u == null or not TestMode then
        return false
    endif
    if u == TestUnit or u == TestAllyUnit then
        return true
    endif
    set owner = GetPlayerId(GetOwningPlayer(u))
    return owner >= 0 and owner < 10 and TestDummyMode[owner] != 0 and Hero[owner] == u
endfunction
// Возвращает героя, с которым сейчас должны работать магазин и тестовые клавиши.
// В обычном режиме всегда возвращает Hero[pid].
// Чужие обычные герои и не-герои игнорируются.
function GetSelectedHeroForPlayer takes player p returns unit
    local integer pid = GetPlayerId(p)
    local unit selected = HeroChosen[pid]

    if TestMode and selected != null and IsUnitType(selected, UNIT_TYPE_HERO) then
        if selected == Hero[pid] or TestUnit_IsDummy(selected) then
            return selected
        endif
    endif

    return Hero[pid]
endfunction

// Synced: called on every client with the same player. Inside the local
// check there is only the native frame call; everything else runs on every
// client and touches only that player's frames internally.
function HideBottomUI takes player p, boolean b returns nothing
    if GetLocalPlayer() == p then
        call BlzHideOriginFrames(b)
    endif
    call WUI_SetOriginHidden(p, b)
    if not b then
        call WUI_RestoreCompactNative(p)
    endif
endfunction
function HideUIExceptTopMenu takes player p, boolean b returns nothing
    if GetLocalPlayer() == p then
        call BlzHideOriginFrames(b)
    endif
    call WUI_SetOriginHidden(p, b)
    if not b then
        call WUI_RestoreCompactNative(p)
    endif
    // The top bar with the menu buttons stays visible.
    call WUI_ShowNativeMenu(p)
endfunction
function GetStr takes unit c returns integer
local integer i
local integer id = GetPlayerId(GetOwningPlayer(c))
if c != Hero[id] then 
set i = GetHeroStr(Hero[id],true)
else
set i = GetHeroStr(c,true)
endif
return i
endfunction 
function GetAgi takes unit c returns integer
local integer i
local integer id = GetPlayerId(GetOwningPlayer(c))
if c != Hero[id] then 
set i = GetHeroAgi(Hero[id],true)
else
set i = GetHeroAgi(c,true)
endif
return i
endfunction 
function GetInt takes unit c returns integer
local integer i
local integer id = GetPlayerId(GetOwningPlayer(c))
if c != Hero[id] then 
set i = GetHeroInt(Hero[id],true)
else
set i = GetHeroInt(c,true)
endif
return i
endfunction 
function ConvertBTNtoDISBTN takes string path returns string
        local integer len = StringLength(path)
        local integer i = len - 1
        local string name = ""
    // Р СњР В°РЎвЂ¦Р С•Р Т‘Р С‘Р С Р С—Р С•РЎРѓР В»Р ВµР Т‘Р Р…Р С‘Р в„– РЎРѓР В»РЎРЊРЎв‚¬ '\'
        loop
            exitwhen i < 0 or SubString(path, i, i + 1) == "\\"
            set i = i - 1
        endloop
        if i >= 0 then
            set name = SubString(path, i + 1, len) // Р С‘Р СРЎРЏ РЎвЂћР В°Р в„–Р В»Р В° (Р Р…Р В°Р С—РЎР‚Р С‘Р СР ВµРЎР‚ "BTNAttack" Р С‘Р В»Р С‘ "DISBTNAttack")
        else
            set name = path
        endif
    // Р вЂўРЎРѓР В»Р С‘ Р С‘Р СРЎРЏ РЎС“Р В¶Р Вµ Р Р…Р В°РЎвЂЎР С‘Р Р…Р В°Р ВµРЎвЂљРЎРѓРЎРЏ РЎРѓ "DIS", Р Р…Р Вµ Р Т‘Р С•Р В±Р В°Р Р†Р В»РЎРЏР ВµР С Р Р†РЎвЂљР С•РЎР‚Р С•Р в„– РЎР‚Р В°Р В·
        if StringLength(name) >= 3 and SubString(name, 0, 3) == "DIS" then
            return "ReplaceableTextures\\CommandButtonsDisabled\\" + name
        endif
        return "ReplaceableTextures\\CommandButtonsDisabled\\DIS" + name
    endfunction
function IsGamePlayerSlot takes integer pid returns boolean
    return pid >= 0 and pid < 10
endfunction
function IsObserverSlot takes integer pid returns boolean
    return pid >= 10 and pid <= 14
endfunction
function IsActivePlayerSlot takes integer pid returns boolean
    return IsGamePlayerSlot(pid) and GetPlayerSlotState(Player(pid)) == PLAYER_SLOT_STATE_PLAYING and GetPlayerController(Player(pid)) == MAP_CONTROL_USER
endfunction
function IsActiveObserverSlot takes integer pid returns boolean
    return IsObserverSlot(pid) and GetPlayerSlotState(Player(pid)) == PLAYER_SLOT_STATE_PLAYING and GetPlayerController(Player(pid)) == MAP_CONTROL_USER
endfunction
function GetStatusColorBySlot takes integer slot returns string
    if slot == 0 then
        return "|c00FF0303"
    elseif slot == 1 then
        return "|c000042FF"
    elseif slot == 2 then
        return "|c001CE6B9"
    elseif slot == 3 then
        return "|c0054007F"
    elseif slot == 4 then
        return "|c00FFFC01"
    elseif slot == 5 then
        return "|c00FF8401"
    elseif slot == 6 then
        return "|c0020C000"
    elseif slot == 7 then
        return "|c00E55BB0"
    elseif slot == 8 then
        return "|c00959697"
    elseif slot == 9 then
        return "|c007EBFF1"
    endif
    return "|c00FFFFFF"
endfunction

function GetPlayerVisualColorString takes player p returns string
    local integer pid = GetPlayerId(p)

    if CaptainMode and CapPickPhase >= 4 then
        return GetStatusColorBySlot(PlayerVisualSlot[pid])
    endif

    return GetStatusColorBySlot(pid)
endfunction
function GetItemById takes unit u, integer itemId returns item
    local integer slot = 0
    local item it

    loop
        exitwhen slot > 5

        set it = UnitItemInSlot(u, slot)

        if GetItemTypeId(it) == itemId then
            return it
        endif

        set slot = slot + 1
    endloop

    return null
endfunction
function IsPlaying takes player p returns boolean 
return GetPlayerSlotState( p ) == PLAYER_SLOT_STATE_PLAYING and GetPlayerController( p ) == MAP_CONTROL_USER 
endfunction
function IsAllyExist takes player p returns boolean 
local boolean b = false
local integer id = GetPlayerId(p)
local integer k = 0
set k = 0
loop
 exitwhen k>=10
if IsPlayerAlly(Player(k),p) and Player(k) != p and IsPlaying(Player(k)) then 
set b = true 
endif
set k = k + 1
endloop
return b 
endfunction
function IsPlaying2 takes player p returns boolean 
return GetPlayerSlotState( p ) == PLAYER_SLOT_STATE_PLAYING 
endfunction
function IsPlaying3 takes player p returns boolean 
return Hero[GetPlayerId(p)] != null 
endfunction
    function NoDecor_Filter takes nothing returns boolean
        return GetWidgetLife(GetFilterUnit()) > 0.405 and IsUnitType(GetFilterUnit(), UNIT_TYPE_STRUCTURE) == false and IsUnitType(GetFilterUnit(), UNIT_TYPE_DEAD) == false and GetUnitAbilityLevel(GetFilterUnit(), 'Avul') == 0
    endfunction
    
function IsItemInInventory takes unit u, integer it returns integer
        local integer i = 0
        local item ti
        local integer count = 0
        loop
            exitwhen i > 5
            set ti = UnitItemInSlot(u, i)
            if GetItemTypeId(ti) == it then
               set count = count + 1
            endif
            set i = i + 1
        endloop
        set ti = null
        return count
    endfunction 

function RegisterShopHero takes integer heroId, integer page, integer slot returns nothing
    if heroId == 0 then
        return
    endif

    set HeroShopRegistry[HeroShopCount] = heroId
    set HeroPickPage[HeroShopCount] = page
    set HeroPickSlot[HeroShopCount] = slot
    set HeroShopCount = HeroShopCount + 1
endfunction

function InitHeroShopRegistry takes nothing returns nothing
    if HeroShopRegistryReady then
        return
    endif

    set HeroShopRegistryReady = true
    set HeroShopCount = 0

    // Keep this order stable: it is used by BuildItem and SellItem indexes.
    // Arguments: heroId, pick page, pick slot.
    call RegisterShopHero(Natsu_ID,       3, 0)  // shop 0
    call RegisterShopHero(Raiden_ID,      1, 0)  // shop 1
    call RegisterShopHero(Neuvillette_ID, 1, 1)  // shop 2
    call RegisterShopHero(Akainu_ID,      3, 3)  // Strength, like Laxus
    call RegisterShopHero(Kyoraku_ID,     2, 0)  // shop 4
    call RegisterShopHero(Erza_ID,        3, 1)  // shop 5
    call RegisterShopHero(Gojo_ID,        5, 0)  // shop 6
    call RegisterShopHero(Tomioka_ID,     6, 0)  // shop 7
    call RegisterShopHero(AlterSaber_ID,  6, 1)  // shop 8
    call RegisterShopHero(Kenjaku_ID,     5, 1)  // shop 9
    call RegisterShopHero(Inori_ID,       6, 2)  // shop 10
    call RegisterShopHero(Okarun_ID,      6, 3)  // shop 11
    call RegisterShopHero(Tsuna_ID,       6, 4)  // shop 12
    call RegisterShopHero(BazzB_ID,       2, 1)  // shop 13
    call RegisterShopHero(Takeshi_ID,     6, 5)  // shop 14
    call RegisterShopHero(DarkShiki_ID,   6, 6)  // shop 15
    call RegisterShopHero(Rimuru_ID,      6, 7)  // shop 16
    call RegisterShopHero(Harribel_ID,    2, 2)  // shop 17
    call RegisterShopHero(Barragan_ID,    2, 3)  // shop 18
    call RegisterShopHero(Starrk_ID,      2, 4)  // shop 19
    call RegisterShopHero(Alucard_ID,     6, 8) // shop 20
    call RegisterShopHero(Mahoraga_ID,    5, 2) // shop 21
    call RegisterShopHero(Toji_ID,    5, 3) // shop 21
    call RegisterShopHero(Kirito_ID,      6, 9) // shop 22
    call RegisterShopHero(Bambietta_ID,   2, 5)  // shop 23
    call RegisterShopHero(Asta_ID,        6, 10) // shop 24
    call RegisterShopHero(Patriot_ID,     1, 2)  // shop 25
    call RegisterShopHero(Brandish_ID,    3, 2)  // shop 26    
    call RegisterShopHero(Laxus_ID,    3, 3)  // shop 27    
    call RegisterShopHero(Ainz_ID,    6, 11)  // shop 28      
    call RegisterShopHero(Frieren_ID,    6, 12)  // shop 29
    // HERO TRANSFER: Milim / InitHeroShopRegistry
    call RegisterShopHero(Milim_ID, 6, 13)  // shop 30
    // HERO TRANSFER: Crocodile / InitHeroShopRegistry
    call RegisterShopHero(Crocodile_ID, 4, 1)  // shop 31
    // HERO TRANSFER: Frostnova / InitHeroShopRegistry
    call RegisterShopHero(Frostnova_ID, 1, 3)  // shop 32
    // HERO TRANSFER: Altair / InitHeroShopRegistry
    call RegisterShopHero(Altair_ID, 6, 14)  // shop 33
    // HERO TRANSFER: Nahida / InitHeroShopRegistry
    call RegisterShopHero(Nahida_ID, 1, 4)  // shop 34
    // HERO TRANSFER: Ricardo / InitHeroShopRegistry
    call RegisterShopHero(Ricardo_ID, 1, 5)  // shop 35
    // HERO TRANSFER: Chen / InitHeroShopRegistry
    call RegisterShopHero(Chen_ID, 1, 6)  // shop 36
endfunction

function SetHeroId takes integer page, integer slot, integer heroId returns nothing
    if page == 1 then
        set Hero_ID0[slot] = heroId
    elseif page == 2 then
        set Hero_ID1[slot] = heroId
    elseif page == 3 then
        set Hero_ID2[slot] = heroId
    elseif page == 4 then
        set Hero_ID3[slot] = heroId
    elseif page == 5 then
        set Hero_ID4[slot] = heroId
    elseif page == 6 then
        set Hero_ID5[slot] = heroId
    endif
endfunction
function GetRegisteredShopHero takes integer shopId returns integer
    call InitHeroShopRegistry()

    if shopId < 0 or shopId >= HeroShopCount then
        return 0
    endif

    return HeroShopRegistry[shopId]
endfunction

function FindRegisteredHeroShopId takes integer heroId returns integer
    local integer shopId = 0

    call InitHeroShopRegistry()

    loop
        exitwhen shopId >= HeroShopCount
        if HeroShopRegistry[shopId] == heroId then
            return shopId
        endif
        set shopId = shopId + 1
    endloop

    return -1
endfunction

// Compatibility wrapper for old index -> hero calls.
function GetShopId2 takes integer shopId returns integer
    return GetRegisteredShopHero(shopId)
endfunction

// Compatibility wrapper for old hero -> index calls.
// Unlike the old implementation, an unknown hero returns -1 instead of Natsu's index.
function GetShopId takes integer heroId returns integer
    return FindRegisteredHeroShopId(heroId)
endfunction

function RestoreHeroToPick takes integer heroId returns nothing
    local integer shopId = FindRegisteredHeroShopId(heroId)

    if shopId == -1 then
        return
    endif

    call SetHeroId(HeroPickPage[shopId], HeroPickSlot[shopId], heroId)
endfunction

// Compatibility wrapper for the old repick call.
function GetMainId takes integer heroId returns nothing
    call RestoreHeroToPick(heroId)
endfunction




// WOS MINIMAP ICONS BEGIN (tools/build_minimap_hero_icons.py)
function WOS_MinimapIcons_Init takes nothing returns nothing
    local integer n = 0
    set WOS_MiniFrom[n] = "ReplaceableTextures\\CommandButtons\\BTNHero_Ainz_Icon.blp"
    set WOS_MiniTo[n] = "ReplaceableTextures\\WOSMinimap\\BTNHero_Ainz_Icon.blp"
    set n = n + 1
    set WOS_MiniFrom[n] = "ReplaceableTextures\\CommandButtons\\BTNHero_Akainu_Icon.blp"
    set WOS_MiniTo[n] = "ReplaceableTextures\\WOSMinimap\\BTNHero_Akainu_Icon.blp"
    set n = n + 1
    set WOS_MiniFrom[n] = "ReplaceableTextures\\CommandButtons\\BTNHero_Altair_Icon.blp"
    set WOS_MiniTo[n] = "ReplaceableTextures\\WOSMinimap\\BTNHero_Altair_Icon.blp"
    set n = n + 1
    set WOS_MiniFrom[n] = "ReplaceableTextures\\CommandButtons\\BTNHero_AlterSaber_Icon.blp"
    set WOS_MiniTo[n] = "ReplaceableTextures\\WOSMinimap\\BTNHero_AlterSaber_Icon.blp"
    set n = n + 1
    set WOS_MiniFrom[n] = "ReplaceableTextures\\CommandButtons\\BTNHero_AlterSaber_Icon2.blp"
    set WOS_MiniTo[n] = "ReplaceableTextures\\WOSMinimap\\BTNHero_AlterSaber_Icon2.blp"
    set n = n + 1
    set WOS_MiniFrom[n] = "ReplaceableTextures\\CommandButtons\\BTNHero_Alucard_Icon.blp"
    set WOS_MiniTo[n] = "ReplaceableTextures\\WOSMinimap\\BTNHero_Alucard_Icon.blp"
    set n = n + 1
    set WOS_MiniFrom[n] = "ReplaceableTextures\\CommandButtons\\BTNHero_Asta_Icon.blp"
    set WOS_MiniTo[n] = "ReplaceableTextures\\WOSMinimap\\BTNHero_Asta_Icon.blp"
    set n = n + 1
    set WOS_MiniFrom[n] = "ReplaceableTextures\\CommandButtons\\BTNHero_Bambietta_Icon.blp"
    set WOS_MiniTo[n] = "ReplaceableTextures\\WOSMinimap\\BTNHero_Bambietta_Icon.blp"
    set n = n + 1
    set WOS_MiniFrom[n] = "ReplaceableTextures\\CommandButtons\\BTNHero_Barragan_Icon.blp"
    set WOS_MiniTo[n] = "ReplaceableTextures\\WOSMinimap\\BTNHero_Barragan_Icon.blp"
    set n = n + 1
    set WOS_MiniFrom[n] = "ReplaceableTextures\\CommandButtons\\BTNHero_BazzB_Icon.blp"
    set WOS_MiniTo[n] = "ReplaceableTextures\\WOSMinimap\\BTNHero_BazzB_Icon.blp"
    set n = n + 1
    set WOS_MiniFrom[n] = "ReplaceableTextures\\CommandButtons\\BTNHero_Brandish_Icon.blp"
    set WOS_MiniTo[n] = "ReplaceableTextures\\WOSMinimap\\BTNHero_Brandish_Icon.blp"
    set n = n + 1
    set WOS_MiniFrom[n] = "ReplaceableTextures\\CommandButtons\\BTNHero_Chen_Icon.blp"
    set WOS_MiniTo[n] = "ReplaceableTextures\\WOSMinimap\\BTNHero_Chen_Icon.blp"
    set n = n + 1
    set WOS_MiniFrom[n] = "ReplaceableTextures\\CommandButtons\\BTNHero_Crocodile_Icon.blp"
    set WOS_MiniTo[n] = "ReplaceableTextures\\WOSMinimap\\BTNHero_Crocodile_Icon.blp"
    set n = n + 1
    set WOS_MiniFrom[n] = "ReplaceableTextures\\CommandButtons\\BTNHero_DarkShiki_Icon.blp"
    set WOS_MiniTo[n] = "ReplaceableTextures\\WOSMinimap\\BTNHero_DarkShiki_Icon.blp"
    set n = n + 1
    set WOS_MiniFrom[n] = "ReplaceableTextures\\CommandButtons\\BTNHero_Erza1_Icon.blp"
    set WOS_MiniTo[n] = "ReplaceableTextures\\WOSMinimap\\BTNHero_Erza1_Icon.blp"
    set n = n + 1
    set WOS_MiniFrom[n] = "ReplaceableTextures\\CommandButtons\\BTNHero_Erza2_Icon.blp"
    set WOS_MiniTo[n] = "ReplaceableTextures\\WOSMinimap\\BTNHero_Erza2_Icon.blp"
    set n = n + 1
    set WOS_MiniFrom[n] = "ReplaceableTextures\\CommandButtons\\BTNHero_Erza3_Icon.blp"
    set WOS_MiniTo[n] = "ReplaceableTextures\\WOSMinimap\\BTNHero_Erza3_Icon.blp"
    set n = n + 1
    set WOS_MiniFrom[n] = "ReplaceableTextures\\CommandButtons\\BTNHero_Erza4_Icon.blp"
    set WOS_MiniTo[n] = "ReplaceableTextures\\WOSMinimap\\BTNHero_Erza4_Icon.blp"
    set n = n + 1
    set WOS_MiniFrom[n] = "ReplaceableTextures\\CommandButtons\\BTNHero_Erza5_Icon.blp"
    set WOS_MiniTo[n] = "ReplaceableTextures\\WOSMinimap\\BTNHero_Erza5_Icon.blp"
    set n = n + 1
    set WOS_MiniFrom[n] = "ReplaceableTextures\\CommandButtons\\BTNHero_Erza_G2_1.blp"
    set WOS_MiniTo[n] = "ReplaceableTextures\\WOSMinimap\\BTNHero_Erza_G2_1.blp"
    set n = n + 1
    set WOS_MiniFrom[n] = "ReplaceableTextures\\CommandButtons\\BTNHero_Erza_G2_2.blp"
    set WOS_MiniTo[n] = "ReplaceableTextures\\WOSMinimap\\BTNHero_Erza_G2_2.blp"
    set n = n + 1
    set WOS_MiniFrom[n] = "ReplaceableTextures\\CommandButtons\\BTNHero_Erza_Icon.blp"
    set WOS_MiniTo[n] = "ReplaceableTextures\\WOSMinimap\\BTNHero_Erza_Icon.blp"
    set n = n + 1
    set WOS_MiniFrom[n] = "ReplaceableTextures\\CommandButtons\\BTNHero_Frieren_Icon.blp"
    set WOS_MiniTo[n] = "ReplaceableTextures\\WOSMinimap\\BTNHero_Frieren_Icon.blp"
    set n = n + 1
    set WOS_MiniFrom[n] = "ReplaceableTextures\\CommandButtons\\BTNHero_Frostnova_Icon.blp"
    set WOS_MiniTo[n] = "ReplaceableTextures\\WOSMinimap\\BTNHero_Frostnova_Icon.blp"
    set n = n + 1
    set WOS_MiniFrom[n] = "ReplaceableTextures\\CommandButtons\\BTNHero_Gojo_Icon.blp"
    set WOS_MiniTo[n] = "ReplaceableTextures\\WOSMinimap\\BTNHero_Gojo_Icon.blp"
    set n = n + 1
    set WOS_MiniFrom[n] = "ReplaceableTextures\\CommandButtons\\BTNHero_Harribel_Icon.blp"
    set WOS_MiniTo[n] = "ReplaceableTextures\\WOSMinimap\\BTNHero_Harribel_Icon.blp"
    set n = n + 1
    set WOS_MiniFrom[n] = "ReplaceableTextures\\CommandButtons\\BTNHero_Inori_Icon.blp"
    set WOS_MiniTo[n] = "ReplaceableTextures\\WOSMinimap\\BTNHero_Inori_Icon.blp"
    set n = n + 1
    set WOS_MiniFrom[n] = "ReplaceableTextures\\CommandButtons\\BTNHero_Kenjaku_Icon.blp"
    set WOS_MiniTo[n] = "ReplaceableTextures\\WOSMinimap\\BTNHero_Kenjaku_Icon.blp"
    set n = n + 1
    set WOS_MiniFrom[n] = "ReplaceableTextures\\CommandButtons\\BTNHero_Kirito_Icon.blp"
    set WOS_MiniTo[n] = "ReplaceableTextures\\WOSMinimap\\BTNHero_Kirito_Icon.blp"
    set n = n + 1
    set WOS_MiniFrom[n] = "ReplaceableTextures\\CommandButtons\\BTNHero_Kyoraku_Icon.blp"
    set WOS_MiniTo[n] = "ReplaceableTextures\\WOSMinimap\\BTNHero_Kyoraku_Icon.blp"
    set n = n + 1
    set WOS_MiniFrom[n] = "ReplaceableTextures\\CommandButtons\\BTNHero_Laxus_Icon.blp"
    set WOS_MiniTo[n] = "ReplaceableTextures\\WOSMinimap\\BTNHero_Laxus_Icon.blp"
    set n = n + 1
    set WOS_MiniFrom[n] = "ReplaceableTextures\\CommandButtons\\BTNHero_Mahoraga_Icon.blp"
    set WOS_MiniTo[n] = "ReplaceableTextures\\WOSMinimap\\BTNHero_Mahoraga_Icon.blp"
    set n = n + 1
    set WOS_MiniFrom[n] = "ReplaceableTextures\\CommandButtons\\BTNHero_Milim_Icon.blp"
    set WOS_MiniTo[n] = "ReplaceableTextures\\WOSMinimap\\BTNHero_Milim_Icon.blp"
    set n = n + 1
    set WOS_MiniFrom[n] = "ReplaceableTextures\\CommandButtons\\BTNHero_Milim_T.blp"
    set WOS_MiniTo[n] = "ReplaceableTextures\\WOSMinimap\\BTNHero_Milim_T.blp"
    set n = n + 1
    set WOS_MiniFrom[n] = "ReplaceableTextures\\CommandButtons\\BTNHero_Nahida_Icon.blp"
    set WOS_MiniTo[n] = "ReplaceableTextures\\WOSMinimap\\BTNHero_Nahida_Icon.blp"
    set n = n + 1
    set WOS_MiniFrom[n] = "ReplaceableTextures\\CommandButtons\\BTNHero_Natsu_Icon.blp"
    set WOS_MiniTo[n] = "ReplaceableTextures\\WOSMinimap\\BTNHero_Natsu_Icon.blp"
    set n = n + 1
    set WOS_MiniFrom[n] = "ReplaceableTextures\\CommandButtons\\BTNHero_Neuvillette_Icon.blp"
    set WOS_MiniTo[n] = "ReplaceableTextures\\WOSMinimap\\BTNHero_Neuvillette_Icon.blp"
    set n = n + 1
    set WOS_MiniFrom[n] = "ReplaceableTextures\\CommandButtons\\BTNHero_Okarun_Icon.blp"
    set WOS_MiniTo[n] = "ReplaceableTextures\\WOSMinimap\\BTNHero_Okarun_Icon.blp"
    set n = n + 1
    set WOS_MiniFrom[n] = "ReplaceableTextures\\CommandButtons\\BTNHero_Patriot_Icon.blp"
    set WOS_MiniTo[n] = "ReplaceableTextures\\WOSMinimap\\BTNHero_Patriot_Icon.blp"
    set n = n + 1
    set WOS_MiniFrom[n] = "ReplaceableTextures\\CommandButtons\\BTNHero_Raiden_Icon.blp"
    set WOS_MiniTo[n] = "ReplaceableTextures\\WOSMinimap\\BTNHero_Raiden_Icon.blp"
    set n = n + 1
    set WOS_MiniFrom[n] = "ReplaceableTextures\\CommandButtons\\BTNHero_Ricardo_Icon.blp"
    set WOS_MiniTo[n] = "ReplaceableTextures\\WOSMinimap\\BTNHero_Ricardo_Icon.blp"
    set n = n + 1
    set WOS_MiniFrom[n] = "ReplaceableTextures\\CommandButtons\\BTNHero_Rimuru2_Icon.blp"
    set WOS_MiniTo[n] = "ReplaceableTextures\\WOSMinimap\\BTNHero_Rimuru2_Icon.blp"
    set n = n + 1
    set WOS_MiniFrom[n] = "ReplaceableTextures\\CommandButtons\\BTNHero_Rimuru3_Icon.blp"
    set WOS_MiniTo[n] = "ReplaceableTextures\\WOSMinimap\\BTNHero_Rimuru3_Icon.blp"
    set n = n + 1
    set WOS_MiniFrom[n] = "ReplaceableTextures\\CommandButtons\\BTNHero_Rimuru_Icon.blp"
    set WOS_MiniTo[n] = "ReplaceableTextures\\WOSMinimap\\BTNHero_Rimuru_Icon.blp"
    set n = n + 1
    set WOS_MiniFrom[n] = "ReplaceableTextures\\CommandButtons\\BTNHero_Starrk2_Icon.blp"
    set WOS_MiniTo[n] = "ReplaceableTextures\\WOSMinimap\\BTNHero_Starrk2_Icon.blp"
    set n = n + 1
    set WOS_MiniFrom[n] = "ReplaceableTextures\\CommandButtons\\BTNHero_Starrk_Icon.blp"
    set WOS_MiniTo[n] = "ReplaceableTextures\\WOSMinimap\\BTNHero_Starrk_Icon.blp"
    set n = n + 1
    set WOS_MiniFrom[n] = "ReplaceableTextures\\CommandButtons\\BTNHero_Takeshi2_Icon.blp"
    set WOS_MiniTo[n] = "ReplaceableTextures\\WOSMinimap\\BTNHero_Takeshi2_Icon.blp"
    set n = n + 1
    set WOS_MiniFrom[n] = "ReplaceableTextures\\CommandButtons\\BTNHero_Takeshi_Icon.blp"
    set WOS_MiniTo[n] = "ReplaceableTextures\\WOSMinimap\\BTNHero_Takeshi_Icon.blp"
    set n = n + 1
    set WOS_MiniFrom[n] = "ReplaceableTextures\\CommandButtons\\BTNHero_Toji_Icon.blp"
    set WOS_MiniTo[n] = "ReplaceableTextures\\WOSMinimap\\BTNHero_Toji_Icon.blp"
    set n = n + 1
    set WOS_MiniFrom[n] = "ReplaceableTextures\\CommandButtons\\BTNHero_Tomioka_Icon.blp"
    set WOS_MiniTo[n] = "ReplaceableTextures\\WOSMinimap\\BTNHero_Tomioka_Icon.blp"
    set n = n + 1
    set WOS_MiniFrom[n] = "ReplaceableTextures\\CommandButtons\\BTNHero_Tsuna_Icon.blp"
    set WOS_MiniTo[n] = "ReplaceableTextures\\WOSMinimap\\BTNHero_Tsuna_Icon.blp"
    set n = n + 1
    set WOS_MiniFrom[n] = "ReplaceableTextures\\CommandButtons\\BTNHero_Inori_T2.blp"
    set WOS_MiniTo[n] = "ReplaceableTextures\\WOSMinimap\\BTNHero_Inori_Icon.blp"
    set n = n + 1
    set WOS_MiniFrom[n] = "ReplaceableTextures\\CommandButtons\\BTNHero_Natsu_Icon2.blp"
    set WOS_MiniTo[n] = "ReplaceableTextures\\WOSMinimap\\BTNHero_Natsu_Icon.blp"
    set n = n + 1
    set WOS_MiniFrom[n] = "ReplaceableTextures\\CommandButtons\\BTNHero_Raiden_Icon2.blp"
    set WOS_MiniTo[n] = "ReplaceableTextures\\WOSMinimap\\BTNHero_Raiden_Icon.blp"
    set n = n + 1
    set WOS_MiniTable = n
endfunction
// WOS MINIMAP ICONS END

function WOS_MinimapRoundIcon takes string texture returns string
    local integer i = 0
    local integer key
    if WOS_MiniTable < 0 then
        call WOS_MinimapIcons_Init()
    endif
    set key = StringHash(texture)
    loop
        exitwhen i >= WOS_MiniTable
        if StringHash(WOS_MiniFrom[i]) == key then
            return WOS_MiniTo[i]
        endif
        set i = i + 1
    endloop
    return ""
endfunction

// Minimap terrain picture for an area (0 = the map's full picture).
function WOS_MiniAreaTexture takes integer area returns string
    if area == 1 then
        return "ReplaceableTextures\\WOSMinimap\\Area_Base.blp"
    elseif area == 2 then
        return "ReplaceableTextures\\WOSMinimap\\Area_Arena.blp"
    elseif area == 3 then
        return "ReplaceableTextures\\WOSMinimap\\Area_Cage.blp"
    endif
    return "war3mapImported\\war3mapMapTrue.blp"
endfunction

// Desync probe event note (2026-11-27). SYNC CODE ONLY (never inside a GetLocalPlayer block):
// one ring line "<sec>n <text>" between the 1 s beats, so the crashed player's file shows what
// happened right before the drop.
function WOS_ProbeNote takes string text returns nothing
    if not WOS_DESYNC_PROBE_ENABLED or WOS_ProbeClock == null then
        return
    endif
    set WOS_ProbeLine[ModuloInteger(WOS_ProbeTotal, WOS_PROBE_RING)] = I2S(R2I(TimerGetElapsed(WOS_ProbeClock))) + "n " + text
    set WOS_ProbeTotal = WOS_ProbeTotal + 1
endfunction

// Synchronous: store the player's view, then (local) lock the camera to view minus margins and
// swap the minimap picture. Area 0: the initial camera bounds and the full map picture.
function WOS_MiniSetArea takes integer pid, integer area, rect r returns nothing
    local real cx
    local real cy
    local real side
    local real bx1
    local real by1
    local real bx2
    local real by2
    if area == 0 or r == null then
        set area = 0
        set WOS_MiniViewMinX[pid] = GetRectMinX(bj_mapInitialPlayableArea)
        set WOS_MiniViewMinY[pid] = GetRectMinY(bj_mapInitialPlayableArea)
        set WOS_MiniViewMaxX[pid] = GetRectMaxX(bj_mapInitialPlayableArea)
        set WOS_MiniViewMaxY[pid] = GetRectMaxY(bj_mapInitialPlayableArea)
    else
        set cx = (GetRectMinX(r) + GetRectMaxX(r)) * 0.50
        set cy = (GetRectMinY(r) + GetRectMaxY(r)) * 0.50
        set side = RMaxBJ(WOS_MINI_MIN_SIDE, RMaxBJ(GetRectMaxX(r) - GetRectMinX(r), GetRectMaxY(r) - GetRectMinY(r)))
        set WOS_MiniViewMinX[pid] = cx - side * 0.50
        set WOS_MiniViewMinY[pid] = cy - side * 0.50
        set WOS_MiniViewMaxX[pid] = cx + side * 0.50
        set WOS_MiniViewMaxY[pid] = cy + side * 0.50
    endif
    set WOS_MiniArea[pid] = area
    call WOS_ProbeNote("cam p" + I2S(pid) + " a" + I2S(area))
    if GetLocalPlayer() == Player(pid) then
        if area == 0 then
            call SetCameraBoundsToRect(bj_mapInitialCameraBounds)
        else
            // 2026-11-27: margins grow with the camera distance; never pass inverted bounds
            // (min > max) - collapse to the view centre instead (round-start crash suspect).
            set bx1 = WOS_MiniViewMinX[pid] + GetCameraMargin(CAMERA_MARGIN_LEFT)
            set bx2 = WOS_MiniViewMaxX[pid] - GetCameraMargin(CAMERA_MARGIN_RIGHT)
            set by1 = WOS_MiniViewMinY[pid] + GetCameraMargin(CAMERA_MARGIN_BOTTOM)
            set by2 = WOS_MiniViewMaxY[pid] - GetCameraMargin(CAMERA_MARGIN_TOP)
            if bx1 > bx2 then
                set bx1 = (WOS_MiniViewMinX[pid] + WOS_MiniViewMaxX[pid]) * 0.50
                set bx2 = bx1
            endif
            if by1 > by2 then
                set by1 = (WOS_MiniViewMinY[pid] + WOS_MiniViewMaxY[pid]) * 0.50
                set by2 = by1
            endif
            call SetCameraBounds(bx1, by1, bx1, by2, bx2, by2, bx2, by1)
        endif
        // Load the minimap picture only when it actually changes.
        if WOS_MiniTexLocal != area then
            set WOS_MiniTexLocal = area
            call BlzChangeMinimapTerrainTex(WOS_MiniAreaTexture(area))
            call WUI_FitMinimap()
        endif
    endif
endfunction

// Local: fraction 0..1 of the minimap width/height for world x/y (the local player's view).
function WOS_MiniFracX takes real x returns real
    local integer pid = GetPlayerId(GetLocalPlayer())
    if WOS_MiniViewMaxX[pid] <= WOS_MiniViewMinX[pid] then
        return (x - GetRectMinX(bj_mapInitialPlayableArea)) / (GetRectMaxX(bj_mapInitialPlayableArea) - GetRectMinX(bj_mapInitialPlayableArea))
    endif
    return (x - WOS_MiniViewMinX[pid]) / (WOS_MiniViewMaxX[pid] - WOS_MiniViewMinX[pid])
endfunction

function WOS_MiniFracY takes real y returns real
    local integer pid = GetPlayerId(GetLocalPlayer())
    if WOS_MiniViewMaxY[pid] <= WOS_MiniViewMinY[pid] then
        return (y - GetRectMinY(bj_mapInitialPlayableArea)) / (GetRectMaxY(bj_mapInitialPlayableArea) - GetRectMinY(bj_mapInitialPlayableArea))
    endif
    return (y - WOS_MiniViewMinY[pid]) / (WOS_MiniViewMaxY[pid] - WOS_MiniViewMinY[pid])
endfunction

// Sukuna marker (synchronous state; drawn in WOS_UpdateHeroMinimap every 0.20 s).
function WOS_MiniSukunaShow takes real x, real y, real radius returns nothing
    if not WOS_SukunaMiniOn then
        set WOS_SukunaMiniAge = 0.00
    endif
    set WOS_SukunaMiniOn = true
    set WOS_SukunaMiniX = x
    set WOS_SukunaMiniY = y
    set WOS_SukunaMiniTarget = radius
    set WOS_SukunaMiniRadius = radius
endfunction

function WOS_MiniSukunaSetRadius takes real radius returns nothing
    set WOS_SukunaMiniTarget = radius
endfunction

function WOS_MiniSukunaHide takes nothing returns nothing
    set WOS_SukunaMiniOn = false
    if WOS_SukunaMiniIcon != null then
        call BlzFrameSetVisible(WOS_SukunaMiniIcon, false)
        call BlzFrameSetVisible(WOS_SukunaMiniZone, false)
    endif
endfunction

// Frame pool over the native minimap (minimapicon natives draw only models, a BLP
// portrait stayed invisible). Created synchronously once the UI is ready; only
// position/visibility/texture of the pool differ between clients.
function WOS_MiniBuild takes nothing returns nothing
    local integer k = 0
    set WOS_MiniMap = WUI_GetMinimapPlane()
    // Sukuna safe zone (under the hero icons) and Sukuna icon (above them).
    set WOS_SukunaMiniZone = BlzCreateFrameByType("BACKDROP", "WOSMiniSukunaZone", WOS_MiniMap, "", 0)
    call BlzFrameSetTexture(WOS_SukunaMiniZone, "ReplaceableTextures\\WOSMinimap\\SukunaZone.blp", 0, true)
    call BlzFrameSetLevel(WOS_SukunaMiniZone, 15)
    call BlzFrameSetEnable(WOS_SukunaMiniZone, false)
    call BlzFrameSetVisible(WOS_SukunaMiniZone, false)
    set WOS_SukunaMiniIcon = BlzCreateFrameByType("BACKDROP", "WOSMiniSukuna", WOS_MiniMap, "", 0)
    call BlzFrameSetTexture(WOS_SukunaMiniIcon, "ReplaceableTextures\\WOSMinimap\\Sukuna.blp", 0, true)
    call BlzFrameSetSize(WOS_SukunaMiniIcon, 0.018, 0.018)
    call BlzFrameSetLevel(WOS_SukunaMiniIcon, 25)
    call BlzFrameSetEnable(WOS_SukunaMiniIcon, false)
    call BlzFrameSetVisible(WOS_SukunaMiniIcon, false)
    // Standard player colours 0..23 (same table as tools/build_minimap_hero_icons.py).
    set WOS_MiniRgb[0] = 0xFF0303
    set WOS_MiniRgb[1] = 0x0042FF
    set WOS_MiniRgb[2] = 0x1CE6B9
    set WOS_MiniRgb[3] = 0x540081
    set WOS_MiniRgb[4] = 0xFFFC00
    set WOS_MiniRgb[5] = 0xFE8A0E
    set WOS_MiniRgb[6] = 0x20C000
    set WOS_MiniRgb[7] = 0xE55BB0
    set WOS_MiniRgb[8] = 0x959697
    set WOS_MiniRgb[9] = 0x7EBFF1
    set WOS_MiniRgb[10] = 0x106246
    set WOS_MiniRgb[11] = 0x4E2A04
    set WOS_MiniRgb[12] = 0x9B0000
    set WOS_MiniRgb[13] = 0x0000C3
    set WOS_MiniRgb[14] = 0x00EAFF
    set WOS_MiniRgb[15] = 0xBE00FE
    set WOS_MiniRgb[16] = 0xEBCD87
    set WOS_MiniRgb[17] = 0xF8A48B
    set WOS_MiniRgb[18] = 0xBFFF80
    set WOS_MiniRgb[19] = 0xDCB9EB
    set WOS_MiniRgb[20] = 0x282828
    set WOS_MiniRgb[21] = 0xEBF0FF
    set WOS_MiniRgb[22] = 0x00781E
    set WOS_MiniRgb[23] = 0xA46F33
    set k = 0
    loop
        exitwhen k >= WOS_MINI_POOL
        set WOS_MiniArrow[k] = BlzCreateFrameByType("BACKDROP", "WOSMiniHeroArrow", WOS_MiniMap, "", k)
        call BlzFrameSetSize(WOS_MiniArrow[k], WOS_MINI_ARROW_SIZE, WOS_MINI_ARROW_SIZE)
        call BlzFrameSetLevel(WOS_MiniArrow[k], 19)
        call BlzFrameSetEnable(WOS_MiniArrow[k], false)
        call BlzFrameSetAlpha(WOS_MiniArrow[k], 150)
        call BlzFrameSetVisible(WOS_MiniArrow[k], false)
        set WOS_MiniRingFrame[k] = BlzCreateFrameByType("BACKDROP", "WOSMiniHeroRing", WOS_MiniMap, "", k)
        call BlzFrameSetSize(WOS_MiniRingFrame[k], WOS_MINI_SIZE, WOS_MINI_SIZE)
        call BlzFrameSetLevel(WOS_MiniRingFrame[k], 20)
        call BlzFrameSetEnable(WOS_MiniRingFrame[k], false)
        set WOS_MiniFace[k] = BlzCreateFrameByType("BACKDROP", "WOSMiniHeroFace", WOS_MiniRingFrame[k], "", k)
        call BlzFrameSetAllPoints(WOS_MiniFace[k], WOS_MiniRingFrame[k])
        call BlzFrameSetEnable(WOS_MiniFace[k], false)
        call BlzFrameSetVisible(WOS_MiniRingFrame[k], false)
        set k = k + 1
    endloop
    set WOS_MiniFramesReady = true
endfunction

// Register synchronously; only frame visibility/position differ between clients.
// Heroes, their illusions and clones get the same round portrait of the source hero
// plus a ring in the owner's colour, so an illusion cannot be told apart on the minimap.
// Without a round portrait (unknown icon) the stock marker stays.
function WOS_RegisterHeroMinimap takes unit u, unit source returns nothing
    local integer index
    local string texture
    local string round
    if u == null or source == null or GetUnitTypeId(u) == 0 then
        return
    endif
    set index = LoadInteger(WOS_MiniUnits, GetHandleId(u), 0)
    set texture = BlzGetAbilityIcon(GetUnitTypeId(source))
    if texture == null or texture == "" then
        return
    endif
    if index != 0 and WOS_MiniTexture[index] == texture then
        return
    endif
    set round = WOS_MinimapRoundIcon(texture)
    if index == 0 then
        if round == "" then
            return
        endif
        set WOS_MiniCount = WOS_MiniCount + 1
        set index = WOS_MiniCount
        set WOS_MiniUnit[index] = u
        set WOS_MiniLastX[index] = GetUnitX(u)
        set WOS_MiniLastY[index] = GetUnitY(u)
        set WOS_MiniMoveAge[index] = 0.00
        set WOS_MiniDir[index] = 0
        call SaveInteger(WOS_MiniUnits, GetHandleId(u), 0, index)
    endif
    set WOS_MiniSource[index] = source
    set WOS_MiniTexture[index] = texture
    set WOS_MiniRound[index] = round
    set WOS_MiniRingPath[index] = "ReplaceableTextures\\WOSMinimap\\Ring" + I2S(GetHandleId(GetPlayerColor(GetOwningPlayer(u)))) + ".blp"
    set WOS_MiniDotPath[index] = "ReplaceableTextures\\WOSMinimap\\Dot" + I2S(GetHandleId(GetPlayerColor(GetOwningPlayer(u)))) + ".blp"
    // Morph into a form without a round portrait: back to the stock marker.
    call BlzSetUnitBooleanField(u, UNIT_BF_HERO_HIDE_HERO_MINIMAP_DISPLAY, round != "")
    call BlzSetUnitBooleanField(u, UNIT_BF_HIDE_MINIMAP_DISPLAY, round != "")
endfunction

function WOS_UpdateHeroMinimap takes nothing returns nothing
    local integer index = 1
    local integer shown = 0
    local unit u
    local player viewer = GetLocalPlayer()
    local real minX = GetRectMinX(bj_mapInitialPlayableArea)
    local real minY = GetRectMinY(bj_mapInitialPlayableArea)
    local real sizeX = GetRectMaxX(bj_mapInitialPlayableArea) - minX
    local real sizeY = GetRectMaxY(bj_mapInitialPlayableArea) - minY
    local integer lp = GetPlayerId(viewer)
    local real width
    local real height
    local real scaleX
    local real scaleY
    local real offsetX
    local real offsetY
    local real x
    local real y
    local real scale
    local string ring
    local player owner
    local boolean allyColors = GetAllyColorFilterState() != 0
    local boolean dots = WUI_MiniDotsOf[GetPlayerId(GetLocalPlayer())]
    local real markerSize = WOS_MINI_SIZE
    local real dx
    local real dy
    local real ang
    local real cx
    local real cy
    local real arrowSize
    local integer step
    local integer rgb
    local boolean isSelf
    local boolean fresh
    local string arrow
    // Sukuna: synchronous fade/shrink state, local drawing (whole map or arena view only).
    if WOS_SukunaMiniOn then
        set WOS_SukunaMiniAge = WOS_SukunaMiniAge + 0.20
        if WOS_SukunaMiniRadius > WOS_SukunaMiniTarget then
            set WOS_SukunaMiniRadius = RMaxBJ(WOS_SukunaMiniTarget, WOS_SukunaMiniRadius - 14.00)
        else
            set WOS_SukunaMiniRadius = WOS_SukunaMiniTarget
        endif
        if WOS_MiniFramesReady then
            set width = BlzFrameGetWidth(WOS_MiniMap)
            set height = BlzFrameGetHeight(WOS_MiniMap)
            set scale = RMinBJ(width, height)
            set x = (width - scale) * 0.50 + WOS_MiniFracX(WOS_SukunaMiniX) * scale
            set y = (height - scale) * 0.50 + WOS_MiniFracY(WOS_SukunaMiniY) * scale
            if WOS_MiniArea[lp] == 0 or WOS_MiniArea[lp] == 2 then
                call BlzFrameClearAllPoints(WOS_SukunaMiniIcon)
                call BlzFrameSetPoint(WOS_SukunaMiniIcon, FRAMEPOINT_CENTER, WOS_MiniMap, FRAMEPOINT_BOTTOMLEFT, x, y)
                call BlzFrameSetAlpha(WOS_SukunaMiniIcon, R2I(255.00 * RMinBJ(1.00, WOS_SukunaMiniAge / 2.00)))
                call BlzFrameClearAllPoints(WOS_SukunaMiniZone)
                call BlzFrameSetPoint(WOS_SukunaMiniZone, FRAMEPOINT_CENTER, WOS_MiniMap, FRAMEPOINT_BOTTOMLEFT, x, y)
                set scale = 2.00 * scale * (WOS_MiniFracX(WOS_SukunaMiniRadius) - WOS_MiniFracX(0.00))
                call BlzFrameSetSize(WOS_SukunaMiniZone, scale, scale)
                call BlzFrameSetAlpha(WOS_SukunaMiniZone, R2I(200.00 * RMinBJ(1.00, WOS_SukunaMiniAge / 2.00)))
                call BlzFrameSetVisible(WOS_SukunaMiniZone, true)
                call BlzFrameSetVisible(WOS_SukunaMiniIcon, true)
            else
                call BlzFrameSetVisible(WOS_SukunaMiniZone, false)
                call BlzFrameSetVisible(WOS_SukunaMiniIcon, false)
            endif
        endif
    endif
    if WOS_MiniCount == 0 and WOS_MiniShown == 0 then
        set viewer = null
        return
    endif
    // Synchronous bookkeeping: drop removed units (every client the same way).
    loop
        exitwhen index > WOS_MiniCount
        set u = WOS_MiniUnit[index]
        if GetUnitTypeId(u) == 0 then
            call RemoveSavedInteger(WOS_MiniUnits, GetHandleId(u), 0)
            set WOS_MiniUnit[index] = WOS_MiniUnit[WOS_MiniCount]
            set WOS_MiniSource[index] = WOS_MiniSource[WOS_MiniCount]
            set WOS_MiniTexture[index] = WOS_MiniTexture[WOS_MiniCount]
            set WOS_MiniRound[index] = WOS_MiniRound[WOS_MiniCount]
            set WOS_MiniRingPath[index] = WOS_MiniRingPath[WOS_MiniCount]
            set WOS_MiniDotPath[index] = WOS_MiniDotPath[WOS_MiniCount]
            set WOS_MiniLastX[index] = WOS_MiniLastX[WOS_MiniCount]
            set WOS_MiniLastY[index] = WOS_MiniLastY[WOS_MiniCount]
            set WOS_MiniMoveAge[index] = WOS_MiniMoveAge[WOS_MiniCount]
            set WOS_MiniDir[index] = WOS_MiniDir[WOS_MiniCount]
            if index < WOS_MiniCount then
                call SaveInteger(WOS_MiniUnits, GetHandleId(WOS_MiniUnit[index]), 0, index)
            endif
            set WOS_MiniUnit[WOS_MiniCount] = null
            set WOS_MiniSource[WOS_MiniCount] = null
            set WOS_MiniTexture[WOS_MiniCount] = null
            set WOS_MiniCount = WOS_MiniCount - 1
        else
            // Morphs use the source hero's current portrait for every clone too.
            call WOS_RegisterHeroMinimap(u, WOS_MiniSource[index])
            // Movement direction (16 steps) from the position change between ticks; the arrow
            // stays for 0.6 s after the hero stops moving. Presentation only, no game state.
            set dx = GetUnitX(u) - WOS_MiniLastX[index]
            set dy = GetUnitY(u) - WOS_MiniLastY[index]
            if dx * dx + dy * dy > 144.00 then
                set ang = Atan2(dy, dx)
                if ang < 0.00 then
                    set ang = ang + 6.2831853
                endif
                set step = R2I(ang * 2.546479 + 0.5)
                if step >= 16 then
                    set step = step - 16
                endif
                set WOS_MiniDir[index] = step
                set WOS_MiniMoveAge[index] = 0.60
            elseif WOS_MiniMoveAge[index] > 0.00 then
                set WOS_MiniMoveAge[index] = WOS_MiniMoveAge[index] - 0.20
            endif
            set WOS_MiniLastX[index] = GetUnitX(u)
            set WOS_MiniLastY[index] = GetUnitY(u)
            set index = index + 1
        endif
    endloop
    if not WOS_MiniFramesReady then
        set u = null
        set viewer = null
        return
    endif
    // Local presentation: project the local player's view (square: the whole map or an area,
    // the same square the native minimap shows) onto the minimap, letter-boxed and centred.
    set width = BlzFrameGetWidth(WOS_MiniMap)
    set height = BlzFrameGetHeight(WOS_MiniMap)
    if WOS_MiniViewMaxX[lp] > WOS_MiniViewMinX[lp] then
        set minX = WOS_MiniViewMinX[lp]
        set minY = WOS_MiniViewMinY[lp]
        set sizeX = WOS_MiniViewMaxX[lp] - minX
        set sizeY = WOS_MiniViewMaxY[lp] - minY
    endif
    set scaleX = RMinBJ(width / sizeX, height / sizeY)
    set scaleY = scaleX
    set offsetX = (width - sizeX * scaleX) * 0.50
    set offsetY = (height - sizeY * scaleY) * 0.50
    set index = 1
    loop
        exitwhen index > WOS_MiniCount or shown >= WOS_MINI_POOL
        set u = WOS_MiniUnit[index]
        set x = GetUnitX(u)
        set y = GetUnitY(u)
        // Outside the shown area (e.g. a hero in base while this viewer looks at the arena): hide.
        if WOS_MiniRound[index] != "" and x >= minX and x <= minX + sizeX and y >= minY and y <= minY + sizeY and GetWidgetLife(u) > 0.405 and not IsUnitHidden(u) and IsUnitVisible(u, viewer) and not IsUnitInvisible(u, viewer) then
            // Ally colour mode (minimap button): self blue, allies green, enemies red.
            set owner = GetOwningPlayer(u)
            set isSelf = owner == viewer
            set ring = WOS_MiniRingPath[index]
            if dots then
                set ring = WOS_MiniDotPath[index]
            endif
            if allyColors then
                if owner == viewer then
                    set ring = "1.blp"
                elseif IsPlayerAlly(owner, viewer) then
                    set ring = "2.blp"
                else
                    set ring = "0.blp"
                endif
                if dots then
                    set ring = "ReplaceableTextures\\WOSMinimap\\Dot" + ring
                else
                    set ring = "ReplaceableTextures\\WOSMinimap\\Ring" + ring
                endif
            elseif not isSelf and IsPlayerAlly(owner, viewer) then
                // Allies are always Warcraft teal (colour 2): marker, rim and arrow.
                if dots then
                    set ring = "ReplaceableTextures\\WOSMinimap\\Dot2.blp"
                else
                    set ring = "ReplaceableTextures\\WOSMinimap\\Ring2.blp"
                endif
            endif
            // Own hero: always a white marker, larger than the others.
            if isSelf then
                if dots then
                    set ring = "ReplaceableTextures\\WOSMinimap\\DotWhite.blp"
                else
                    set ring = "ReplaceableTextures\\WOSMinimap\\RingWhite.blp"
                endif
            endif
            set fresh = WOS_MiniSlotLevel[shown] == 0
            if fresh or WOS_MiniSlotRing[shown] != ring then
                set WOS_MiniSlotRing[shown] = ring
                call BlzFrameSetTexture(WOS_MiniRingFrame[shown], ring, 0, true)
            endif
            // The viewer's own marker is always drawn above every other marker.
            if isSelf then
                if WOS_MiniSlotLevel[shown] != 2 then
                    set WOS_MiniSlotLevel[shown] = 2
                    call BlzFrameSetLevel(WOS_MiniRingFrame[shown], 22)
                    call BlzFrameSetLevel(WOS_MiniFace[shown], 23)
                endif
            elseif WOS_MiniSlotLevel[shown] != 1 then
                set WOS_MiniSlotLevel[shown] = 1
                call BlzFrameSetLevel(WOS_MiniRingFrame[shown], 20)
                call BlzFrameSetLevel(WOS_MiniFace[shown], 21)
            endif
            // Dot mode (per player): small colour dot instead of the round portrait.
            if dots then
                set markerSize = WOS_MINI_DOT_SIZE
            else
                set markerSize = WOS_MINI_SIZE
            endif
            if isSelf then
                set markerSize = markerSize * WOS_MINI_SELF_SCALE
            endif
            if WOS_MiniSlotSize[shown] != markerSize then
                set WOS_MiniSlotSize[shown] = markerSize
                call BlzFrameSetSize(WOS_MiniRingFrame[shown], markerSize, markerSize)
            endif
            if dots and WOS_MiniSlotFaceShown[shown] != 2 then
                set WOS_MiniSlotFaceShown[shown] = 2
                call BlzFrameSetVisible(WOS_MiniFace[shown], false)
            elseif not dots and WOS_MiniSlotFaceShown[shown] != 1 then
                set WOS_MiniSlotFaceShown[shown] = 1
                call BlzFrameSetVisible(WOS_MiniFace[shown], true)
            endif
            if WOS_MiniSlotFace[shown] != WOS_MiniRound[index] then
                set WOS_MiniSlotFace[shown] = WOS_MiniRound[index]
                call BlzFrameSetTexture(WOS_MiniFace[shown], WOS_MiniRound[index], 0, true)
            endif
            // At a map edge the whole ring must remain inside the terrain.
            set cx = RMaxBJ(markerSize * 0.5, RMinBJ(width - markerSize * 0.5, offsetX + (x - minX) * scaleX))
            set cy = RMaxBJ(markerSize * 0.5, RMinBJ(height - markerSize * 0.5, offsetY + (y - minY) * scaleY))
            if fresh or WOS_MiniSlotX[shown] != cx or WOS_MiniSlotY[shown] != cy then
                set WOS_MiniSlotX[shown] = cx
                set WOS_MiniSlotY[shown] = cy
                call BlzFrameClearAllPoints(WOS_MiniRingFrame[shown])
                call BlzFrameSetPoint(WOS_MiniRingFrame[shown], FRAMEPOINT_CENTER, WOS_MiniMap, FRAMEPOINT_BOTTOMLEFT, cx, cy)
            endif
            call BlzFrameSetVisible(WOS_MiniRingFrame[shown], true)
            // Direction arrow: just outside the marker, tinted with the owner colour (subtle).
            if WOS_MiniMoveAge[index] > 0.00 then
                if isSelf then
                    set rgb = 0xFFFFFF
                elseif allyColors then
                    if IsPlayerAlly(owner, viewer) then
                        set rgb = WOS_MiniRgb[2]
                    else
                        set rgb = WOS_MiniRgb[0]
                    endif
                elseif IsPlayerAlly(owner, viewer) then
                    set rgb = WOS_MiniRgb[2]
                else
                    set rgb = WOS_MiniRgb[GetHandleId(GetPlayerColor(owner))]
                endif
                set step = WOS_MiniDir[index]
                set ang = I2R(step) * 0.3926991
                set arrowSize = WOS_MINI_ARROW_SIZE
                if isSelf then
                    set arrowSize = arrowSize * 1.20
                endif
                if fresh or WOS_MiniSlotArrowSize[shown] != arrowSize then
                    set WOS_MiniSlotArrowSize[shown] = arrowSize
                    call BlzFrameSetSize(WOS_MiniArrow[shown], arrowSize, arrowSize)
                endif
                set arrow = "ReplaceableTextures\\WOSMinimap\\Arrow" + I2S(step) + ".blp"
                if fresh or WOS_MiniSlotArrow[shown] != arrow then
                    set WOS_MiniSlotArrow[shown] = arrow
                    call BlzFrameSetTexture(WOS_MiniArrow[shown], arrow, 0, true)
                endif
                if fresh or WOS_MiniSlotArrowRgb[shown] != rgb then
                    set WOS_MiniSlotArrowRgb[shown] = rgb
                    call BlzFrameSetVertexColor(WOS_MiniArrow[shown], BlzConvertColor(255, rgb / 65536, ModuloInteger(rgb / 256, 256), ModuloInteger(rgb, 256)))
                endif
                call BlzFrameClearAllPoints(WOS_MiniArrow[shown])
                set cx = RMaxBJ(arrowSize * 0.5, RMinBJ(width - arrowSize * 0.5, cx + Cos(ang) * (markerSize * 0.5 + arrowSize * 0.30)))
                set cy = RMaxBJ(arrowSize * 0.5, RMinBJ(height - arrowSize * 0.5, cy + Sin(ang) * (markerSize * 0.5 + arrowSize * 0.30)))
                call BlzFrameSetPoint(WOS_MiniArrow[shown], FRAMEPOINT_CENTER, WOS_MiniMap, FRAMEPOINT_BOTTOMLEFT, cx, cy)
                call BlzFrameSetVisible(WOS_MiniArrow[shown], true)
            else
                call BlzFrameSetVisible(WOS_MiniArrow[shown], false)
            endif
            set shown = shown + 1
        endif
        set index = index + 1
    endloop
    set index = shown
    loop
        exitwhen index >= WOS_MiniShown
        call BlzFrameSetVisible(WOS_MiniRingFrame[index], false)
        call BlzFrameSetVisible(WOS_MiniArrow[index], false)
        set index = index + 1
    endloop
    set WOS_MiniShown = shown
    set u = null
    set owner = null
    set viewer = null
endfunction

// ===== Desync probe (22.11, diagnostic build) =====
// Read-only: no random calls (the synced random stream stays untouched), no handles besides one
// permanent group, nothing changes game state. Once per second every client adds one line to a ring:
// game time, gold sum of slots 0..9 (g), all units on the map (u=count/sum x+y/sum life),
// arena decor (d=count/sum life) and one hash of the 10 hero slots (x, y, life, mana).
// Every 2 s the ring goes to CustomMapData\save\WOS2_desync_probe.txt; on every player leave it is
// frozen into WOS2_desync_probe_leaveN.txt. Two players' files diverge at the first different line.
// Light: one line string per second; the file write reuses the stored lines (no new strings).
// Only the 1 s timer calls it (CP54: never from LearnHeroSpells). WOS_DESYNC_PROBE_ENABLED = false for releases.
globals
    constant boolean WOS_DESYNC_PROBE_ENABLED = false
    constant integer WOS_PROBE_RING = 90 // lines kept in the file: ~1 min of beats + event notes
    constant integer WOS_PROBE_MAX_SNAPSHOTS = 6 // leave files per game
    string array WOS_ProbeLine
    integer WOS_ProbeTotal = 0
    integer WOS_ProbeBeats = 0
    integer WOS_ProbeSnapshots = 0
    timer WOS_ProbeTimer = null
    timer WOS_ProbeClock = null
    group WOS_ProbeGroup = null
    integer WOS_ProbeDecorCount = 0
    integer WOS_ProbeDecorLife = 0
endglobals

function WOS_ProbeDecorEnum takes nothing returns nothing
    set WOS_ProbeDecorCount = WOS_ProbeDecorCount + 1
    set WOS_ProbeDecorLife = WOS_ProbeDecorLife + R2I(GetDestructableLife(GetEnumDestructable()))
endfunction

function WOS_ProbeMark takes string label returns nothing
    local integer i = 0
    local integer gold = 0
    local integer heroHash = 0
    local integer unitCount = 0
    local integer unitPos = 0
    local integer unitLife = 0
    local integer handles = 0
    local unit u = null
    local location l = null
    if not WOS_DESYNC_PROBE_ENABLED then
        return
    endif
    // Handle counter (2026-11-27): the newest free handle id; steady growth over the match = leak.
    set l = Location(0.00, 0.00)
    set handles = GetHandleId(l) - 0x100000
    call RemoveLocation(l)
    set l = null
    loop
        exitwhen i >= 10
        set gold = gold + GetPlayerState(Player(i), PLAYER_STATE_RESOURCE_GOLD)
        set u = Hero[i]
        if u != null and GetUnitTypeId(u) != 0 then
            // Integer wrap-around is the same on every client.
            set heroHash = heroHash * 31 + R2I(GetUnitX(u)) + 3 * R2I(GetUnitY(u)) + 7 * R2I(GetWidgetLife(u)) + 11 * R2I(GetUnitState(u, UNIT_STATE_MANA))
        else
            set heroHash = heroHash * 31 + 1
        endif
        set i = i + 1
    endloop
    // All units: count, position and life sums (order-independent).
    call GroupEnumUnitsInRect(WOS_ProbeGroup, bj_mapInitialPlayableArea, null)
    set i = BlzGroupGetSize(WOS_ProbeGroup) - 1
    loop
        exitwhen i < 0
        set u = BlzGroupUnitAt(WOS_ProbeGroup, i)
        if u != null then
            set unitCount = unitCount + 1
            set unitPos = unitPos + R2I(GetUnitX(u)) + R2I(GetUnitY(u))
            set unitLife = unitLife + R2I(GetWidgetLife(u))
        endif
        set i = i - 1
    endloop
    call GroupClear(WOS_ProbeGroup)
    // Arena decor: count of enumerated destructables and life sum.
    set WOS_ProbeDecorCount = 0
    set WOS_ProbeDecorLife = 0
    call EnumDestructablesInRect(gg_rct_Arena, null, function WOS_ProbeDecorEnum)
    set WOS_ProbeLine[ModuloInteger(WOS_ProbeTotal, WOS_PROBE_RING)] = I2S(R2I(TimerGetElapsed(WOS_ProbeClock))) + label + " g" + I2S(gold) + " u" + I2S(unitCount) + "/" + I2S(unitPos) + "/" + I2S(unitLife) + " d" + I2S(WOS_ProbeDecorCount) + "/" + I2S(WOS_ProbeDecorLife) + " h" + I2S(heroHash) + " k" + I2S(handles)
    set WOS_ProbeTotal = WOS_ProbeTotal + 1
    set u = null
endfunction

function WOS_ProbeWrite takes string path returns nothing
    local integer i
    if not WOS_DESYNC_PROBE_ENABLED then
        return
    endif
    set i = IMaxBJ(0, WOS_ProbeTotal - WOS_PROBE_RING)
    call PreloadGenClear()
    call PreloadGenStart()
    call Preload("WOS2 desync probe: sec+label g=gold u=units count/x+y/life d=arena decor count/life h=hero slots hash k=handle counter; n=event note")
    loop
        exitwhen i >= WOS_ProbeTotal
        call Preload(WOS_ProbeLine[ModuloInteger(i, WOS_PROBE_RING)]) // stored string, no new concatenation
        set i = i + 1
    endloop
    call PreloadGenEnd(path)
    call PreloadGenClear()
endfunction

// 1 s beat (synced timer): one line; the rolling file every 2 s, so it exists
// even if this client is cut off by a desync a moment later.
function WOS_ProbeTick takes nothing returns nothing
    if not WOS_DESYNC_PROBE_ENABLED then
        return
    endif
    set WOS_ProbeBeats = WOS_ProbeBeats + 1
    call WOS_ProbeMark("b")
    if ModuloInteger(WOS_ProbeBeats, 2) == 0 then
        call WOS_ProbeWrite("save\\WOS2_desync_probe.txt")
    endif
endfunction

// A desync drop arrives at the remaining clients as an ordinary leave.
function WOS_ProbeOnLeave takes nothing returns boolean
    if not WOS_DESYNC_PROBE_ENABLED or WOS_ProbeSnapshots >= WOS_PROBE_MAX_SNAPSHOTS then
        return false
    endif
    set WOS_ProbeSnapshots = WOS_ProbeSnapshots + 1
    call WOS_ProbeMark("leave p" + I2S(GetPlayerId(GetTriggerPlayer())))
    call WOS_ProbeWrite("save\\WOS2_desync_probe_leave" + I2S(WOS_ProbeSnapshots) + ".txt")
    return false
endfunction

// Called once from Init.
function WOS_ProbeStart takes nothing returns nothing
    local trigger t
    local integer i = 0
    if not WOS_DESYNC_PROBE_ENABLED or WOS_ProbeTimer != null then
        return
    endif
    set WOS_ProbeGroup = CreateGroup()
    set WOS_ProbeClock = CreateTimer()
    call TimerStart(WOS_ProbeClock, 1000000.00, false, null)
    set WOS_ProbeTimer = CreateTimer()
    call TimerStart(WOS_ProbeTimer, 1.00, true, function WOS_ProbeTick)
    set t = CreateTrigger()
    loop
        exitwhen i >= 10
        call TriggerRegisterPlayerEvent(t, Player(i), EVENT_PLAYER_LEAVE)
        set i = i + 1
    endloop
    call TriggerAddCondition(t, Condition(function WOS_ProbeOnLeave))
    set t = null
endfunction

    // 03.12: Support Form aura = InoriE_ResistPerRank x rank physical AND magic resistance (2/4/6/8/10%).
    function InoriE_AuraResistance takes unit u, boolean magic returns real
        local integer rank = 0
        if u == null then
            return 0.0
        endif
        if GetUnitAbilityLevel(u, InoriE_AuraRank6_ID) > 0 then
            set rank = 5
        elseif GetUnitAbilityLevel(u, InoriE_Aura_ID) > 0 then
            set rank = 5
        elseif GetUnitAbilityLevel(u, InoriE_AuraRank4_ID) > 0 then
            set rank = 4
        elseif GetUnitAbilityLevel(u, InoriE_AuraRank3_ID) > 0 then
            set rank = 3
        elseif GetUnitAbilityLevel(u, InoriE_AuraRank2_ID) > 0 then
            set rank = 2
        elseif GetUnitAbilityLevel(u, InoriE_AuraRank1_ID) > 0 then
            set rank = 1
        endif
        return InoriE_ResistPerRank * I2R(rank)
    endfunction

    function InoriE_ApplyAuraResistance takes unit u, real amount, integer damageType returns real
        if damageType < 0 or damageType > 2 then
            return amount
        endif
        set amount = amount * (1.0 - InoriE_AuraResistance(u, damageType == 1) / 100.0)
        return amount
    endfunction

    function Inori_GetResistancePenetration takes unit c returns real
        local integer sourceId
        local integer hid
        if c == null then
            return 0.00
        endif
        set sourceId = GetUnitTypeId(c)
        if (sourceId != Inori_ID and sourceId != Inori2_ID) or IsUnitIllusion(c) then
            return 0.00
        endif
        set hid = GetHandleId(c)
        if LoadInteger(hs, hid, SH_INORI_AURA_MODE_T) == 1 then
            return InoriT2_ResistPenetration
        elseif LoadInteger(hs, hid, SH_INORI_E_ACTIVE) == 1 then
            return InoriE_PenetrationPerRank * I2R(IMinBJ(5, GetUnitAbilityLevel(c, InoriE_ID)))
        endif
        return 0.00
    endfunction

    // Personal penetration subtracts flat resistance points without creating negative resistance.
    function Inori_ApplyResistancePenetration takes unit c, unit target, real amount, real baseAmount returns real
        local real penetration
        if amount >= baseAmount then
            return amount
        endif
        set penetration = Inori_GetResistancePenetration(c)
        if penetration <= 0.00 or not IsUnitEnemy(target, GetOwningPlayer(c)) then
            return amount
        endif
        return RMinBJ(baseAmount, amount + baseAmount * penetration / 100.0)
    endfunction

    // Allied aura only in Support Form (SH_INORI_E_ACTIVE = Offensive Form) and outside T2.
    function InoriE_UpdateAura takes unit c returns nothing
        local integer rank = IMinBJ(5, GetUnitAbilityLevel(c, InoriE_ID))
        local integer hid = GetHandleId(c)
        local boolean disabled = LoadInteger(hs, hid, SH_INORI_AURA_MODE_T) == 1 or rank == 0 or LoadInteger(hs, hid, SH_INORI_E_ACTIVE) == 1
        if rank > 0 then
            if GetUnitAbilityLevel(c, InoriEAlt2_ID) != rank then
                call SetUnitAbilityLevel(c, InoriEAlt2_ID, rank)
            endif
        endif
        if not HaveSavedBoolean(hs, hid, SH_INORI_AURA_DISABLED) or LoadBoolean(hs, hid, SH_INORI_AURA_DISABLED) != disabled then
            call SetPlayerAbilityAvailable(GetOwningPlayer(c), InoriEAlt2_ID, not disabled)
            if disabled or HaveSavedBoolean(hs, hid, SH_INORI_AURA_DISABLED) then
                call BlzUnitDisableAbility(c, InoriEAlt2_ID, disabled, disabled)
            endif
            call SaveBoolean(hs, hid, SH_INORI_AURA_DISABLED, disabled)
        endif
    endfunction

    globals
        private unit array InoriForm_AuraPending
        private timer InoriForm_AuraTimer = CreateTimer()
    endglobals

    private function InoriForm_AuraHide takes nothing returns nothing
        local integer i = 0
        loop
            exitwhen i >= bj_MAX_PLAYERS
            if InoriForm_AuraPending[i] != null then
                if GetUnitAbilityLevel(InoriForm_AuraPending[i], InoriT2_Aura_ID) > 0 then
                    call BlzUnitHideAbility(InoriForm_AuraPending[i], InoriT2_Aura_ID, true)
                endif
                set InoriForm_AuraPending[i] = null
            endif
            set i = i + 1
        endloop
    endfunction

    private function InoriForm_SyncPair takes unit c, integer baseId, integer altId, boolean offensive, boolean setAvail returns nothing
        local integer lvl = GetUnitAbilityLevel(c, baseId)
        if lvl <= 0 then
            return
        endif
        if GetUnitAbilityLevel(c, altId) == 0 then
            call UnitAddAbility(c, altId)
            call UnitMakeAbilityPermanent(c, true, altId)
        endif
        if GetUnitAbilityLevel(c, altId) != lvl then
            call SetUnitAbilityLevel(c, altId, lvl)
        endif
        if setAvail then
            call SetPlayerAbilityAvailable(GetOwningPlayer(c), baseId, not offensive)
            call SetPlayerAbilityAvailable(GetOwningPlayer(c), altId, offensive)
        endif
    endfunction

    private function InoriForm_SyncLevel takes unit c, integer baseId, integer altId returns nothing
        if GetUnitAbilityLevel(c, altId) > 0 and GetUnitAbilityLevel(c, baseId) > 0 and GetUnitAbilityLevel(c, altId) != GetUnitAbilityLevel(c, baseId) then
            call SetUnitAbilityLevel(c, altId, GetUnitAbilityLevel(c, baseId))
        endif
    endfunction

    // 03.12 Inori forms (G). SH_INORI_E_ACTIVE = 1 -> Offensive Form: Q/W/R are EQ/EW/ER, T is Mana Ascension (T2),
    // E is an enemy aura. Support Form: base Q/W/R, T1, allied E aura.
    // Called on spawn, level up, skill learn and form switch (adds missing alt abilities, syncs their levels).
    function InoriForm_Sync takes unit c returns nothing
        local integer hid = GetHandleId(c)
        local boolean offensive = LoadInteger(hs, hid, SH_INORI_E_ACTIVE) == 1
        local boolean modeT = LoadInteger(hs, hid, SH_INORI_AURA_MODE_T) == 1
        local boolean setAvail = not modeT // Mana Ascension owns the slots while active
        local boolean enemyAura
        local integer i
        local real aoe
        if c == null or GetUnitTypeId(c) != Inori_ID or IsUnitIllusion(c) then
            return
        endif
        if GetUnitAbilityLevel(c, InoriG_ID) == 0 then
            call UnitAddAbility(c, InoriG_ID)
            call UnitMakeAbilityPermanent(c, true, InoriG_ID)
        endif
        call InoriForm_SyncPair(c, InoriQ_ID, InoriQ2_ID, offensive, setAvail)
        call InoriForm_SyncPair(c, InoriW_ID, InoriW2_ID, offensive, setAvail)
        call InoriForm_SyncPair(c, InoriR_ID, InoriER_ID, offensive, setAvail)
        call InoriForm_SyncPair(c, InoriT_ID, InoriT2_ID, offensive, setAvail)
        // T2 form abilities learned meanwhile
        call InoriForm_SyncLevel(c, InoriQ_ID, InoriQ3_ID)
        call InoriForm_SyncLevel(c, InoriW_ID, InoriW3_ID)
        call InoriForm_SyncLevel(c, InoriE_ID, InoriE2_ID)
        call InoriForm_SyncLevel(c, InoriR_ID, InoriR2_ID)
        // R: the AoE marker follows the Lv. 35 radius
        if GetUnitAbilityLevel(c, InoriR_ID) > 0 then
            set aoe = InoriR_HealAoe
            if GetHeroLevel(c) >= 35 then
                set aoe = aoe + InoriR_HealAoeAdd
            endif
            set i = 0
            loop
                exitwhen i >= 5
                call BlzSetAbilityRealLevelField(BlzGetUnitAbility(c, InoriR_ID), ABILITY_RLF_AREA_OF_EFFECT, i, aoe)
                set i = i + 1
            endloop
        endif
        call InoriE_UpdateAura(c)
        // Keep the native zero-range ability in the form. Resistance penetration is handled by the damage source.
        set enemyAura = modeT or (offensive and GetUnitAbilityLevel(c, InoriE_ID) > 0)
        if enemyAura and GetUnitAbilityLevel(c, InoriT2_Aura_ID) == 0 then
            call UnitAddAbility(c, InoriT2_Aura_ID)
            call UnitMakeAbilityPermanent(c, true, InoriT2_Aura_ID)
            // hidden on the next frame: Sync also runs from frame clicks (pick, G window) - no hooked natives there
            set InoriForm_AuraPending[GetPlayerId(GetOwningPlayer(c))] = c
            call TimerStart(InoriForm_AuraTimer, 0.0, false, function InoriForm_AuraHide)
        elseif not enemyAura and GetUnitAbilityLevel(c, InoriT2_Aura_ID) > 0 then
            call UnitRemoveAbility(c, InoriT2_Aura_ID)
        endif
        // 03.12c E passives: Support Form heal amp, Offensive Form / T2 spell lifesteal
        set i = IMinBJ(5, GetUnitAbilityLevel(c, InoriE_ID))
        if i > 0 and not offensive and not modeT then
            call SaveReal(hs, hid, SH_INORI_HEAL_AMP, InoriE_HealAmpBase + InoriE_HealAmpStep * (i - 1))
        else
            call SaveReal(hs, hid, SH_INORI_HEAL_AMP, 0.0)
        endif
        set aoe = 0.0
        if i > 0 and (offensive or modeT) then
            if i == 1 then
                set aoe = InoriE_SpellVamp1
            elseif i == 2 then
                set aoe = InoriE_SpellVamp2
            elseif i == 3 then
                set aoe = InoriE_SpellVamp3
            elseif i == 4 then
                set aoe = InoriE_SpellVamp4
            else
                set aoe = InoriE_SpellVamp5
            endif
        endif
        call SaveReal(hs, hid, SH_INORI_SPELL_VAMP, aoe)
    endfunction

// ===== Hero skills without object-editor hero ability lists (15.11) =====
// Hero units have no "Hero abilities" (uhab) in object data: the stock learn
// button / learn order never appears. LearnHeroSpells registers the five base
// skills (Q..T); learning adds level 1 (UnitAddAbility) or the next level
// (SetUnitAbilityLevel), so GetUnitAbilityLevel == 0 still means "not learned"
// for every hero script. Free points are derived: hero level - learned levels;
// native skill points are kept at 0. The level schedule is object data
// arlv + (level - 1) * alsk (generated table below). Learning on the base is
// automatic (LearnHeroSpells), on the arena by the AHUI level strips.
globals
    hashtable HeroSkillLevelData = InitHashtable()
    boolean HeroSkillTableReady = false
    constant integer HERO_SKILL_DEFAULT_SKIP = 2
    integer SH_HERO_SKILL_BASE = StringHash("hero skill base")
    integer SH_HERO_SKILL_GRANTED = StringHash("hero skill granted")
    // Learned / unlearned skills of a player's hero: tooltips (UniversalTooltips poll) rebuild it.
    // A flag, not TriggerEvaluate: learning runs from frame clicks (check_wos_ui audit).
    unit array HeroSkill_ChangedUnit
    boolean HeroSkill_AnyChanged = false
endglobals

function HeroSkill_SetLevelInfo takes integer abilityId, integer levels, integer required, integer skip returns nothing
    call SaveInteger(HeroSkillLevelData, abilityId, 0, levels)
    call SaveInteger(HeroSkillLevelData, abilityId, 1, required)
    call SaveInteger(HeroSkillLevelData, abilityId, 2, skip)
endfunction

// Object-editor values (levels, arlv, alsk) of every hero skill: unlearned
// skills have no ability handle to read. Regenerate with
// tools/build_ability_level_table.py after editing abilities.
function HeroSkill_InitLevelTable takes nothing returns nothing
    // BEGIN GENERATED ABILITY LEVELS (tools/build_ability_level_table.py)
    call HeroSkill_SetLevelInfo('A11E', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A125', 5, 1, 0)
    call HeroSkill_SetLevelInfo('A11F', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A126', 5, 1, 0)
    call HeroSkill_SetLevelInfo('A120', 5, 6, 4)
    call HeroSkill_SetLevelInfo('A127', 5, 1, 0)
    call HeroSkill_SetLevelInfo('A121', 5, 10, 4)
    call HeroSkill_SetLevelInfo('A128', 5, 1, 0)
    call HeroSkill_SetLevelInfo('A122', 1, 25, 3)
    call HeroSkill_SetLevelInfo('A129', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A169', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A123', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A12A', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A124', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A12B', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A18A', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A18C', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A18D', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A18E', 5, 6, 4)
    call HeroSkill_SetLevelInfo('A18F', 5, 10, 4)
    call HeroSkill_SetLevelInfo('A18G', 1, 25, 3)
    call HeroSkill_SetLevelInfo('A18H', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A18I', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A1C7', 5, 1, 4)
    call HeroSkill_SetLevelInfo('AqC2', 5, 1, 0)
    call HeroSkill_SetLevelInfo('AqC3', 5, 1, 0)
    call HeroSkill_SetLevelInfo('A1C8', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A1C9', 5, 1, 0)
    call HeroSkill_SetLevelInfo('AwC3', 5, 1, 0)
    call HeroSkill_SetLevelInfo('A1CA', 5, 6, 4)
    call HeroSkill_SetLevelInfo('A1CB', 5, 10, 4)
    call HeroSkill_SetLevelInfo('ArC3', 5, 1, 0)
    call HeroSkill_SetLevelInfo('A1CD', 1, 25, 0)
    call HeroSkill_SetLevelInfo('A1CE', 1, 12, 0)
    call HeroSkill_SetLevelInfo('A1CF', 3, 12, 0)
    call HeroSkill_SetLevelInfo('A19U', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A19V', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A19W', 5, 6, 4)
    call HeroSkill_SetLevelInfo('A19X', 5, 10, 4)
    call HeroSkill_SetLevelInfo('A19Y', 1, 25, 0)
    call HeroSkill_SetLevelInfo('A19Z', 1, 25, 0)
    call HeroSkill_SetLevelInfo('A1A4', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A1A5', 1, 12, 0)
    call HeroSkill_SetLevelInfo('A116', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A117', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A118', 5, 6, 4)
    call HeroSkill_SetLevelInfo('A119', 5, 10, 4)
    call HeroSkill_SetLevelInfo('A11A', 1, 25, 3)
    call HeroSkill_SetLevelInfo('A11B', 1, 1, 3)
    call HeroSkill_SetLevelInfo('A0I7', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A0I8', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A0I9', 5, 6, 4)
    call HeroSkill_SetLevelInfo('A0IA', 5, 10, 4)
    call HeroSkill_SetLevelInfo('A0IB', 1, 25, 3)
    call HeroSkill_SetLevelInfo('A0IC', 1, 25, 3)
    call HeroSkill_SetLevelInfo('A0ID', 1, 12, 0)
    call HeroSkill_SetLevelInfo('A0IE', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A0FH', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A0FI', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A0FJ', 1, 1, 4)
    call HeroSkill_SetLevelInfo('A0FK', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A0FL', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A0FM', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A0FN', 1, 1, 4)
    call HeroSkill_SetLevelInfo('A0FO', 5, 6, 4)
    call HeroSkill_SetLevelInfo('A0FP', 5, 6, 4)
    call HeroSkill_SetLevelInfo('A0FQ', 1, 6, 4)
    call HeroSkill_SetLevelInfo('A0FR', 5, 10, 4)
    call HeroSkill_SetLevelInfo('A0FS', 5, 10, 0)
    call HeroSkill_SetLevelInfo('A0FT', 1, 25, 3)
    call HeroSkill_SetLevelInfo('A0FU', 1, 1, 4)
    call HeroSkill_SetLevelInfo('A0FV', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A000', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A001', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A002', 5, 6, 4)
    call HeroSkill_SetLevelInfo('A003', 5, 10, 4)
    call HeroSkill_SetLevelInfo('A004', 1, 25, 0)
    call HeroSkill_SetLevelInfo('A005', 1, 25, 0)
    call HeroSkill_SetLevelInfo('A0GF', 1, 1, 4)
    call HeroSkill_SetLevelInfo('A0GD', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A07R', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A07S', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A07T', 5, 6, 4)
    call HeroSkill_SetLevelInfo('A07U', 5, 10, 4)
    call HeroSkill_SetLevelInfo('A07V', 1, 25, 0)
    call HeroSkill_SetLevelInfo('A07W', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A0E7', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A0E8', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A0E9', 5, 6, 4)
    call HeroSkill_SetLevelInfo('A0EA', 5, 10, 4)
    call HeroSkill_SetLevelInfo('A0EB', 1, 25, 0)
    call HeroSkill_SetLevelInfo('A0EC', 1, 25, 0)
    call HeroSkill_SetLevelInfo('A0EE', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A0ED', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A0EF', 1, 12, 0)
    call HeroSkill_SetLevelInfo('A050', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A056', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A051', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A057', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A052', 5, 6, 4)
    call HeroSkill_SetLevelInfo('A058', 5, 6, 4)
    call HeroSkill_SetLevelInfo('A114', 5, 6, 4)
    call HeroSkill_SetLevelInfo('A053', 5, 10, 4)
    call HeroSkill_SetLevelInfo('A054', 1, 25, 0)
    call HeroSkill_SetLevelInfo('A05D', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A05A', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A05B', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A05C', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A05E', 1, 25, 0)
    call HeroSkill_SetLevelInfo('A055', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A0DY', 1, 25, 0)
    call HeroSkill_SetLevelInfo('A059', 1, 25, 0)
    call HeroSkill_SetLevelInfo('A08M', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A08N', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A08O', 5, 6, 4)
    call HeroSkill_SetLevelInfo('A08P', 5, 10, 4)
    call HeroSkill_SetLevelInfo('A08Q', 1, 25, 3)
    call HeroSkill_SetLevelInfo('A08R', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A0AM', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A0AN', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A0AO', 5, 6, 4)
    call HeroSkill_SetLevelInfo('A0AT', 5, 6, 4)
    call HeroSkill_SetLevelInfo('A0AP', 5, 10, 4)
    call HeroSkill_SetLevelInfo('A0AQ', 5, 10, 4)
    call HeroSkill_SetLevelInfo('A0AR', 1, 25, 3)
    call HeroSkill_SetLevelInfo('A0AS', 1, 12, 0)
    call HeroSkill_SetLevelInfo('A0B1', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A0B2', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A0B7', 1, 1, 4)
    call HeroSkill_SetLevelInfo('A0B3', 5, 6, 4)
    call HeroSkill_SetLevelInfo('A0BG', 1, 1, 4)
    call HeroSkill_SetLevelInfo('A0B4', 5, 10, 4)
    call HeroSkill_SetLevelInfo('A0B5', 1, 25, 3)
    call HeroSkill_SetLevelInfo('A0B6', 1, 25, 3)
    call HeroSkill_SetLevelInfo('A0B8', 4, 1, 0)
    call HeroSkill_SetLevelInfo('A0BH', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A0BI', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A0BJ', 5, 6, 4)
    call HeroSkill_SetLevelInfo('A0BQ', 5, 6, 4)
    call HeroSkill_SetLevelInfo('A0BP', 5, 10, 4)
    call HeroSkill_SetLevelInfo('A0BK', 5, 10, 4)
    call HeroSkill_SetLevelInfo('A0BN', 1, 10, 4)
    call HeroSkill_SetLevelInfo('A0BL', 1, 25, 3)
    call HeroSkill_SetLevelInfo('A0BM', 1, 25, 3)
    call HeroSkill_SetLevelInfo('A0F2', 1, 25, 0)
    call HeroSkill_SetLevelInfo('A0BO', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A0DE', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A0DF', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A0DG', 5, 6, 4)
    call HeroSkill_SetLevelInfo('A0DH', 5, 10, 4)
    call HeroSkill_SetLevelInfo('A0DI', 1, 25, 0)
    call HeroSkill_SetLevelInfo('A0DK', 1, 25, 0)
    call HeroSkill_SetLevelInfo('A0DJ', 1, 12, 0)
    call HeroSkill_SetLevelInfo('A00E', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A00F', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A00G', 5, 6, 4)
    call HeroSkill_SetLevelInfo('A00H', 5, 10, 4)
    call HeroSkill_SetLevelInfo('A00N', 5, 10, 4)
    call HeroSkill_SetLevelInfo('A00I', 1, 25, 0)
    call HeroSkill_SetLevelInfo('A00O', 1, 25, 0)
    call HeroSkill_SetLevelInfo('A00L', 1, 12, 0)
    call HeroSkill_SetLevelInfo('A00J', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A00K', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A02V', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A032', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A037', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A03C', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A03H', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A03N', 1, 1, 4)
    call HeroSkill_SetLevelInfo('A04A', 1, 1, 4)
    call HeroSkill_SetLevelInfo('A04F', 1, 1, 4)
    call HeroSkill_SetLevelInfo('A02W', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A033', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A038', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A03D', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A03I', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A03O', 1, 1, 4)
    call HeroSkill_SetLevelInfo('A04B', 1, 1, 4)
    call HeroSkill_SetLevelInfo('A04G', 1, 1, 4)
    call HeroSkill_SetLevelInfo('A02X', 5, 6, 4)
    call HeroSkill_SetLevelInfo('A034', 5, 6, 4)
    call HeroSkill_SetLevelInfo('A039', 5, 6, 4)
    call HeroSkill_SetLevelInfo('A03E', 5, 6, 4)
    call HeroSkill_SetLevelInfo('A03J', 5, 6, 4)
    call HeroSkill_SetLevelInfo('A03P', 1, 6, 4)
    call HeroSkill_SetLevelInfo('A04C', 1, 6, 4)
    call HeroSkill_SetLevelInfo('A04H', 1, 6, 4)
    call HeroSkill_SetLevelInfo('A02Y', 5, 10, 4)
    call HeroSkill_SetLevelInfo('A035', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A03A', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A03F', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A03K', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A03Q', 1, 1, 4)
    call HeroSkill_SetLevelInfo('A04D', 1, 1, 4)
    call HeroSkill_SetLevelInfo('A04I', 1, 1, 4)
    call HeroSkill_SetLevelInfo('A02Z', 1, 25, 0)
    call HeroSkill_SetLevelInfo('A036', 1, 1, 3)
    call HeroSkill_SetLevelInfo('A03B', 1, 1, 3)
    call HeroSkill_SetLevelInfo('A03G', 1, 1, 3)
    call HeroSkill_SetLevelInfo('A03L', 1, 1, 3)
    call HeroSkill_SetLevelInfo('A03R', 1, 1, 3)
    call HeroSkill_SetLevelInfo('A04E', 1, 1, 3)
    call HeroSkill_SetLevelInfo('A04J', 1, 25, 0)
    call HeroSkill_SetLevelInfo('A030', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A031', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A049', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A03M', 1, 1, 3)
    call HeroSkill_SetLevelInfo('A03S', 1, 1, 3)
    call HeroSkill_SetLevelInfo('A0EH', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A0EI', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A0EJ', 5, 6, 4)
    call HeroSkill_SetLevelInfo('A0EK', 5, 10, 4)
    call HeroSkill_SetLevelInfo('A0EL', 1, 25, 0)
    call HeroSkill_SetLevelInfo('A0EM', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A0ES', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A0F1', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A0ET', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A0EU', 1, 1, 4)
    call HeroSkill_SetLevelInfo('A0EV', 5, 6, 4)
    call HeroSkill_SetLevelInfo('A0EW', 5, 10, 4)
    call HeroSkill_SetLevelInfo('A0EX', 1, 25, 0)
    call HeroSkill_SetLevelInfo('A0EY', 1, 10, 4)
    call HeroSkill_SetLevelInfo('A0EZ', 2, 1, 0)
    call HeroSkill_SetLevelInfo('A06V', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A06W', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A06X', 5, 6, 4)
    call HeroSkill_SetLevelInfo('A06Y', 5, 10, 4)
    call HeroSkill_SetLevelInfo('A06Z', 1, 25, 0)
    call HeroSkill_SetLevelInfo('A070', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A01J', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A01L', 1, 1, 4)
    call HeroSkill_SetLevelInfo('A01Q', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A01K', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A01M', 1, 1, 4)
    call HeroSkill_SetLevelInfo('A01R', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A01N', 5, 6, 0)
    call HeroSkill_SetLevelInfo('A01O', 1, 6, 4)
    call HeroSkill_SetLevelInfo('A01P', 5, 10, 4)
    call HeroSkill_SetLevelInfo('A01S', 5, 10, 4)
    call HeroSkill_SetLevelInfo('A01X', 1, 25, 0)
    call HeroSkill_SetLevelInfo('A01T', 1, 25, 0)
    call HeroSkill_SetLevelInfo('A01U', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A09Q', 1, 6, 3)
    call HeroSkill_SetLevelInfo('A05I', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A05N', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A05O', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A05J', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A05P', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A05Q', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A05K', 5, 6, 4)
    call HeroSkill_SetLevelInfo('A05R', 5, 6, 4)
    call HeroSkill_SetLevelInfo('A05S', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A05L', 5, 10, 4)
    call HeroSkill_SetLevelInfo('A05T', 5, 10, 4)
    call HeroSkill_SetLevelInfo('A05M', 1, 25, 0)
    call HeroSkill_SetLevelInfo('A05V', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A05W', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A05U', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A0CD', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A0CE', 1, 1, 4)
    call HeroSkill_SetLevelInfo('A0CF', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A0CG', 1, 1, 4)
    call HeroSkill_SetLevelInfo('A0CH', 5, 6, 4)
    call HeroSkill_SetLevelInfo('A0CI', 1, 6, 4)
    call HeroSkill_SetLevelInfo('A0CJ', 1, 6, 4)
    call HeroSkill_SetLevelInfo('A16B', 1, 6, 4)
    call HeroSkill_SetLevelInfo('A0CK', 5, 10, 4)
    call HeroSkill_SetLevelInfo('A0CL', 1, 25, 0)
    call HeroSkill_SetLevelInfo('A0CM', 1, 1, 4)
    call HeroSkill_SetLevelInfo('A0CN', 1, 1, 4)
    call HeroSkill_SetLevelInfo('A021', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A022', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A023', 5, 6, 4)
    call HeroSkill_SetLevelInfo('A024', 5, 10, 4)
    call HeroSkill_SetLevelInfo('A025', 1, 25, 0)
    call HeroSkill_SetLevelInfo('A027', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A026', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A01F', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A05F', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A05G', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A029', 5, 6, 4)
    call HeroSkill_SetLevelInfo('A02A', 5, 10, 4)
    call HeroSkill_SetLevelInfo('A02B', 1, 25, 0)
    call HeroSkill_SetLevelInfo('A02C', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A115', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A02F', 3, 12, 0)
    call HeroSkill_SetLevelInfo('A19S', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A19T', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A05Z', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A067', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A068', 1, 1, 4)
    call HeroSkill_SetLevelInfo('A060', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A069', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A06A', 1, 1, 4)
    call HeroSkill_SetLevelInfo('A09S', 5, 6, 4)
    call HeroSkill_SetLevelInfo('A09T', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A061', 6, 6, 0)
    call HeroSkill_SetLevelInfo('A06U', 5, 6, 3)
    call HeroSkill_SetLevelInfo('A06D', 1, 1, 4)
    call HeroSkill_SetLevelInfo('A062', 5, 10, 4)
    call HeroSkill_SetLevelInfo('A06B', 5, 10, 4)
    call HeroSkill_SetLevelInfo('A06C', 1, 10, 4)
    call HeroSkill_SetLevelInfo('A063', 1, 25, 0)
    call HeroSkill_SetLevelInfo('A064', 1, 25, 0)
    call HeroSkill_SetLevelInfo('A06E', 1, 6, 3)
    call HeroSkill_SetLevelInfo('A065', 1, 12, 0)
    call HeroSkill_SetLevelInfo('A066', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A077', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A078', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A079', 5, 6, 4)
    call HeroSkill_SetLevelInfo('A07A', 5, 10, 4)
    call HeroSkill_SetLevelInfo('A07B', 1, 25, 0)
    call HeroSkill_SetLevelInfo('A07C', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A082', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A08C', 1, 1, 4)
    call HeroSkill_SetLevelInfo('A083', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A084', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A08D', 1, 1, 4)
    call HeroSkill_SetLevelInfo('A085', 5, 6, 4)
    call HeroSkill_SetLevelInfo('A08E', 1, 1, 4)
    call HeroSkill_SetLevelInfo('A086', 5, 10, 4)
    call HeroSkill_SetLevelInfo('A08F', 1, 1, 4)
    call HeroSkill_SetLevelInfo('A087', 1, 25, 0)
    call HeroSkill_SetLevelInfo('A088', 1, 25, 0)
    call HeroSkill_SetLevelInfo('A08G', 1, 1, 3)
    call HeroSkill_SetLevelInfo('A089', 1, 12, 0)
    call HeroSkill_SetLevelInfo('A08A', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A08B', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A08H', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A08S', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A08Z', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A093', 1, 1, 4)
    call HeroSkill_SetLevelInfo('A095', 1, 1, 4)
    call HeroSkill_SetLevelInfo('A08T', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A090', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A096', 1, 1, 4)
    call HeroSkill_SetLevelInfo('A08U', 5, 6, 4)
    call HeroSkill_SetLevelInfo('A091', 5, 6, 4)
    call HeroSkill_SetLevelInfo('A097', 1, 1, 4)
    call HeroSkill_SetLevelInfo('A08V', 5, 10, 4)
    call HeroSkill_SetLevelInfo('A092', 5, 10, 4)
    call HeroSkill_SetLevelInfo('A098', 1, 1, 4)
    call HeroSkill_SetLevelInfo('A08W', 1, 25, 0)
    call HeroSkill_SetLevelInfo('A08Y', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A099', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A08X', 2, 1, 0)
    call HeroSkill_SetLevelInfo('A09A', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A09D', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A09E', 1, 1, 4)
    call HeroSkill_SetLevelInfo('A09F', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A09G', 5, 6, 4)
    call HeroSkill_SetLevelInfo('A09H', 5, 10, 4)
    call HeroSkill_SetLevelInfo('A09I', 1, 25, 3)
    call HeroSkill_SetLevelInfo('A09J', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A0CO', 1, 1, 4)
    call HeroSkill_SetLevelInfo('A09V', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A0A3', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A0AA', 1, 1, 4)
    call HeroSkill_SetLevelInfo('A09W', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A0A4', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A0AB', 1, 1, 4)
    call HeroSkill_SetLevelInfo('A09Y', 5, 6, 4)
    call HeroSkill_SetLevelInfo('A0A5', 5, 6, 4)
    call HeroSkill_SetLevelInfo('A0AD', 1, 6, 4)
    call HeroSkill_SetLevelInfo('A0AC', 1, 6, 4)
    call HeroSkill_SetLevelInfo('A0AE', 1, 6, 4)
    call HeroSkill_SetLevelInfo('A0A0', 5, 10, 4)
    call HeroSkill_SetLevelInfo('A0A6', 5, 10, 4)
    call HeroSkill_SetLevelInfo('A0AF', 1, 10, 4)
    call HeroSkill_SetLevelInfo('A09Z', 1, 18, 3)
    call HeroSkill_SetLevelInfo('A0A7', 1, 25, 3)
    call HeroSkill_SetLevelInfo('A0AG', 1, 25, 3)
    call HeroSkill_SetLevelInfo('A0A1', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A0A8', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A0AH', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A0A2', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A0A9', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A0AI', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A113', 1, 10, 0)
    call HeroSkill_SetLevelInfo('A0C0', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A0C1', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A0C2', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A0C4', 5, 6, 4)
    call HeroSkill_SetLevelInfo('A0C5', 5, 10, 4)
    call HeroSkill_SetLevelInfo('A0C3', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A0C6', 1, 25, 3)
    call HeroSkill_SetLevelInfo('A0C7', 1, 25, 3)
    call HeroSkill_SetLevelInfo('A0C8', 1, 12, 0)
    call HeroSkill_SetLevelInfo('A0C9', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A0D3', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A0D4', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A0D5', 5, 6, 4)
    call HeroSkill_SetLevelInfo('A0E2', 1, 6, 4)
    call HeroSkill_SetLevelInfo('A0D6', 5, 10, 4)
    call HeroSkill_SetLevelInfo('A0D7', 1, 10, 4)
    call HeroSkill_SetLevelInfo('A0D8', 1, 25, 3)
    call HeroSkill_SetLevelInfo('A0D9', 1, 25, 3)
    call HeroSkill_SetLevelInfo('A0DA', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A0DB', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A0E3', 2, 6, 4)
    call HeroSkill_SetLevelInfo('A0DL', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A0DS', 1, 1, 4)
    call HeroSkill_SetLevelInfo('A0DM', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A0DT', 1, 1, 4)
    call HeroSkill_SetLevelInfo('A0DN', 5, 6, 4)
    call HeroSkill_SetLevelInfo('A0DO', 5, 10, 4)
    call HeroSkill_SetLevelInfo('A0DU', 1, 12, 4)
    call HeroSkill_SetLevelInfo('A0DP', 1, 25, 0)
    call HeroSkill_SetLevelInfo('A0DV', 1, 25, 0)
    call HeroSkill_SetLevelInfo('A0DR', 1, 1, 4)
    call HeroSkill_SetLevelInfo('A0DQ', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A0GK', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A0GL', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A0GM', 1, 1, 4)
    call HeroSkill_SetLevelInfo('A0GN', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A0GO', 1, 1, 4)
    call HeroSkill_SetLevelInfo('A0GP', 5, 6, 4)
    call HeroSkill_SetLevelInfo('A0GQ', 5, 10, 4)
    call HeroSkill_SetLevelInfo('A0GR', 1, 25, 3)
    call HeroSkill_SetLevelInfo('A0GT', 1, 25, 3)
    call HeroSkill_SetLevelInfo('A0GW', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A0GV', 1, 1, 4)
    call HeroSkill_SetLevelInfo('A0GU', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A0GY', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A0GZ', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A0H0', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A0H1', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A0H2', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A0H3', 5, 6, 4)
    call HeroSkill_SetLevelInfo('A0H4', 5, 10, 4)
    call HeroSkill_SetLevelInfo('A0H5', 1, 25, 0)
    call HeroSkill_SetLevelInfo('A0H6', 1, 1, 4)
    call HeroSkill_SetLevelInfo('A0H7', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A0H8', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A0HG', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A0HH', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A0HI', 5, 1, 4)
    call HeroSkill_SetLevelInfo('A0HJ', 5, 6, 4)
    call HeroSkill_SetLevelInfo('A0HK', 5, 10, 4)
    call HeroSkill_SetLevelInfo('A0HL', 1, 25, 3)
    call HeroSkill_SetLevelInfo('A0HM', 1, 25, 3)
    call HeroSkill_SetLevelInfo('A0HN', 1, 1, 0)
    call HeroSkill_SetLevelInfo('A0HO', 1, 1, 0)
    // END GENERATED ABILITY LEVELS
endfunction

// Deterministic data: safe to fill on first use from any context.
function HeroSkill_EnsureTable takes nothing returns nothing
    if not HeroSkillTableReady then
        set HeroSkillTableReady = true
        call HeroSkill_InitLevelTable()
    endif
endfunction

function HeroSkill_IsSkill takes integer abilityId returns boolean
    call HeroSkill_EnsureTable()
    return abilityId != 0 and HaveSavedInteger(HeroSkillLevelData, abilityId, 0)
endfunction

function HeroSkill_MaxLevel takes integer abilityId returns integer
    call HeroSkill_EnsureTable()
    if HaveSavedInteger(HeroSkillLevelData, abilityId, 0) then
        return IMaxBJ(1, LoadInteger(HeroSkillLevelData, abilityId, 0))
    endif
    return 1
endfunction

// Hero level needed for skill level `level` (1-based), Warcraft's formula:
// required + (level - 1) * skip, where skip 0 means the gameplay constant (2).
function HeroSkill_RequiredLevel takes integer abilityId, integer level returns integer
    local integer required = 1
    local integer skip = HERO_SKILL_DEFAULT_SKIP
    call HeroSkill_EnsureTable()
    if HaveSavedInteger(HeroSkillLevelData, abilityId, 1) then
        set required = IMaxBJ(1, LoadInteger(HeroSkillLevelData, abilityId, 1))
        if LoadInteger(HeroSkillLevelData, abilityId, 2) > 0 then
            set skip = LoadInteger(HeroSkillLevelData, abilityId, 2)
        endif
    endif
    return required + IMaxBJ(0, level - 1) * skip
endfunction

// Highest skill level this hero level allows (0 = still locked).
function HeroSkill_AllowedLevel takes integer abilityId, integer heroLevel returns integer
    local integer maximum = HeroSkill_MaxLevel(abilityId)
    local integer k = 0
    loop
        exitwhen k >= maximum or HeroSkill_RequiredLevel(abilityId, k + 1) > heroLevel
        set k = k + 1
    endloop
    return k
endfunction

function HeroSkill_Base takes unit hero, integer slot returns integer
    return LoadInteger(hs, GetHandleId(hero), SH_HERO_SKILL_BASE + slot)
endfunction

function HeroSkill_IsRegistered takes unit hero returns boolean
    return hero != null and HeroSkill_Base(hero, 0) != 0
endfunction

// Slot 0..4 (Q..T) of a registered base skill, -1 for anything else.
function HeroSkill_SlotOf takes unit hero, integer abilityId returns integer
    local integer slot = 0
    if hero == null or abilityId == 0 then
        return -1
    endif
    loop
        exitwhen slot >= 5
        if HeroSkill_Base(hero, slot) == abilityId then
            return slot
        endif
        set slot = slot + 1
    endloop
    return -1
endfunction

// Learned once, then removed by the hero script (Rimuru evolution): never re-added.
function HeroSkill_Replaced takes unit hero, integer slot, integer abilityId returns boolean
    return GetUnitAbilityLevel(hero, abilityId) == 0 and LoadBoolean(hs, GetHandleId(hero), SH_HERO_SKILL_GRANTED + slot)
endfunction

// Levels already paid for; a replaced skill counts as fully learned.
function HeroSkill_Spent takes unit hero returns integer
    local integer slot = 0
    local integer id = 0
    local integer total = 0
    loop
        exitwhen slot >= 5
        set id = HeroSkill_Base(hero, slot)
        if id != 0 then
            if HeroSkill_Replaced(hero, slot, id) then
                set total = total + HeroSkill_MaxLevel(id)
            else
                set total = total + GetUnitAbilityLevel(hero, id)
            endif
        endif
        set slot = slot + 1
    endloop
    return total
endfunction

// Both starting skills are available at level one. The second point is borrowed from level two.
function HeroSkill_Budget takes unit hero returns integer
    static if LIBRARY_ChenSpells then
        if GetUnitTypeId(hero) == Chen_ID and GetHeroLevel(hero) == 1 then
            return 2
        endif
    endif
    return GetHeroLevel(hero)
endfunction

function HeroSkill_Points takes unit hero returns integer
    if not HeroSkill_IsRegistered(hero) then
        return 0
    endif
    return IMaxBJ(0, HeroSkill_Budget(hero) - HeroSkill_Spent(hero))
endfunction

// Next level of a registered skill is open at the current hero level (points not checked).
function HeroSkill_NextOpen takes unit hero, integer slot, integer abilityId returns boolean
    local integer level = GetUnitAbilityLevel(hero, abilityId)
    if abilityId == 0 or HeroSkill_Replaced(hero, slot, abilityId) then
        return false
    endif
    return level < HeroSkill_MaxLevel(abilityId) and GetHeroLevel(hero) >= HeroSkill_RequiredLevel(abilityId, level + 1)
endfunction

function HeroSkill_CanLearn takes unit hero, integer abilityId returns boolean
    local integer slot = HeroSkill_SlotOf(hero, abilityId)
    if slot < 0 or HeroSkill_Points(hero) <= 0 then
        return false
    endif
    return HeroSkill_NextOpen(hero, slot, abilityId)
endfunction

// Any skill can take a point right now (hero indicator / tooltips).
function HeroSkill_HasLearnable takes unit hero returns boolean
    local integer slot = 0
    if HeroSkill_Points(hero) <= 0 then
        return false
    endif
    loop
        exitwhen slot >= 5
        if HeroSkill_NextOpen(hero, slot, HeroSkill_Base(hero, slot)) then
            return true
        endif
        set slot = slot + 1
    endloop
    return false
endfunction

function HeroSkill_NotifyChange takes unit hero returns nothing
    local integer pid = GetPlayerId(GetOwningPlayer(hero))
    if pid >= 0 and pid < 12 then
        set HeroSkill_ChangedUnit[pid] = hero
        set HeroSkill_AnyChanged = true
    endif
endfunction

// Stock skill points would bring back the native learn button.
function HeroSkill_ClearNativePoints takes unit hero returns nothing
    local integer points = GetHeroSkillPoints(hero)
    if points > 0 then
        call UnitModifySkillPoints(hero, -points)
    endif
endfunction

function AlucardQ_GetRange takes unit c, integer level returns real
    return AlucardQ_RangeBase + AlucardQ_RangeStep * (level - 1) + AlucardQ_RangePerHeroLevel * GetHeroLevel(c)
endfunction

function AlucardQ_GetFormRange takes unit caster, integer level returns real
    local real distance = AlucardQ_GetRange(caster, level)
    if LoadInteger(hs, GetHandleId(GetOwningPlayer(caster)), SH_SKILL_ALUCARD_R) == 1 then
        return distance + AlucardRQ_RangeBonus
    endif
    return distance
endfunction

function AlucardQ_SyncCastRange takes unit caster returns nothing
    local integer level = GetUnitAbilityLevel(caster, AlucardQ_ID)
    local ability q
    if level > 0 then
        set q = BlzGetUnitAbility(caster, AlucardQ_ID)
        call BlzSetAbilityRealLevelField(q, ABILITY_RLF_CAST_RANGE, level - 1, AlucardQ_GetFormRange(caster, level) + 100.0)
        set q = null
    endif
endfunction

function InoriQ_GetRange takes unit caster, integer level returns real
    return InoriQ_Range + InoriQ_RangeADD * (level - 1) + GetHeroInt(caster, true)
endfunction

function HeroSkill_LearnQuiet takes unit hero, integer abilityId returns boolean
    local integer slot = HeroSkill_SlotOf(hero, abilityId)
    local integer level = 0
    if slot < 0 or not HeroSkill_CanLearn(hero, abilityId) then
        return false
    endif
    set level = GetUnitAbilityLevel(hero, abilityId)
    if level == 0 then
        call UnitAddAbility(hero, abilityId)
        call UnitMakeAbilityPermanent(hero, true, abilityId)
        call SaveBoolean(hs, GetHandleId(hero), SH_HERO_SKILL_GRANTED + slot, true)
    else
        call SetUnitAbilityLevel(hero, abilityId, level + 1)
    endif
    static if LIBRARY_InoriSpells then
        if GetUnitTypeId(hero) == Inori_ID then
            call InoriForm_Sync(hero) // form alt abilities (EQ/EW/ER, T2) follow the learned levels
        endif
    endif
    if abilityId == AlucardQ_ID then
        call AlucardQ_SyncCastRange(hero)
    endif
    return true
endfunction

// Synced: one point into a skill (AHUI level strip click).
function HeroSkill_Learn takes unit hero, integer abilityId returns boolean
    if HeroSkill_LearnQuiet(hero, abilityId) then
        call HeroSkill_NotifyChange(hero)
        return true
    endif
    return false
endfunction

// Base auto-learn: the old SelectHeroSkill passes (T, R, E, W, Q) with derived points.
function HeroSkill_AutoLearn takes unit hero returns nothing
    local integer learnPass = 0
    local integer slot = 0
    local boolean changed = false
    local boolean learned = false
    if not HeroSkill_IsRegistered(hero) or HeroSkill_Points(hero) <= 0 then
        return
    endif
    loop
        exitwhen learnPass >= 5
        set learned = false
        set slot = 4
        loop
            exitwhen slot < 0
            if HeroSkill_LearnQuiet(hero, HeroSkill_Base(hero, slot)) then
                set learned = true
                set changed = true
            endif
            set slot = slot - 1
        endloop
        exitwhen not learned or HeroSkill_Points(hero) <= 0
        set learnPass = learnPass + 1
    endloop
    if changed then
        call HeroSkill_NotifyChange(hero)
    endif
endfunction

function HeroSkill_Register takes unit hero, integer q, integer w, integer e, integer r, integer t returns nothing
    local integer hid = GetHandleId(hero)
    if hero == null or q == 0 then
        return
    endif
    call SaveInteger(hs, hid, SH_HERO_SKILL_BASE, q)
    call SaveInteger(hs, hid, SH_HERO_SKILL_BASE + 1, w)
    call SaveInteger(hs, hid, SH_HERO_SKILL_BASE + 2, e)
    call SaveInteger(hs, hid, SH_HERO_SKILL_BASE + 3, r)
    call SaveInteger(hs, hid, SH_HERO_SKILL_BASE + 4, t)
endfunction

// Hero level went down (-lvl): a skill whose first level needs more is removed
// (it is locked again), higher levels drop to what the hero level allows, and
// with too few levels for the points the latest pass (Q first) gives one back.
function HeroSkill_ClampToLevel takes unit hero returns nothing
    local integer heroLevel = GetHeroLevel(hero)
    local integer slot = 0
    local integer id = 0
    local integer level = 0
    local integer allowed = 0
    local integer learned = 0
    local boolean reduced = false
    local boolean changed = false
    if not HeroSkill_IsRegistered(hero) then
        return
    endif
    loop
        exitwhen slot >= 5
        set id = HeroSkill_Base(hero, slot)
        set level = GetUnitAbilityLevel(hero, id)
        if id != 0 and level > 0 then
            set allowed = HeroSkill_AllowedLevel(id, heroLevel)
            if allowed <= 0 then
                call UnitRemoveAbility(hero, id)
                call SaveBoolean(hs, GetHandleId(hero), SH_HERO_SKILL_GRANTED + slot, false)
                set changed = true
            elseif level > allowed then
                call SetUnitAbilityLevel(hero, id, allowed)
                set changed = true
            endif
        endif
        set slot = slot + 1
    endloop
    loop
        set learned = 0
        set slot = 0
        loop
            exitwhen slot >= 5
            set learned = learned + GetUnitAbilityLevel(hero, HeroSkill_Base(hero, slot))
            set slot = slot + 1
        endloop
        exitwhen learned <= HeroSkill_Budget(hero)
        set reduced = false
        set slot = 0
        loop
            exitwhen slot >= 5 or reduced
            set id = HeroSkill_Base(hero, slot)
            set level = GetUnitAbilityLevel(hero, id)
            if id != 0 and level > 1 then
                call SetUnitAbilityLevel(hero, id, level - 1)
                set reduced = true
            elseif id != 0 and level == 1 then
                call UnitRemoveAbility(hero, id)
                call SaveBoolean(hs, GetHandleId(hero), SH_HERO_SKILL_GRANTED + slot, false)
                set reduced = true
            endif
            set slot = slot + 1
        endloop
        exitwhen not reduced
        set changed = true
    endloop
    call HeroSkill_ClearNativePoints(hero)
    if changed then
        call HeroSkill_NotifyChange(hero)
    endif
endfunction

static if LIBRARY_RicardoSpells then
    function Ricardo_UpdateAbilities takes unit hero returns nothing
        local integer heroLevel = GetHeroLevel(hero)
        local integer currentRank = GetUnitAbilityLevel(hero, RicardoG_ID)
        local integer rank = 1
        local real remaining
        if GetUnitAbilityLevel(hero, RicardoF_ID) == 0 then
            call UnitAddAbility(hero, RicardoF_ID)
            call UnitMakeAbilityPermanent(hero, true, RicardoF_ID)
        endif
        if heroLevel < RicardoG_Level then
            return
        endif
        if heroLevel >= RicardoG_Level3 then
            set rank = 3
        elseif heroLevel >= RicardoG_Level2 then
            set rank = 2
        endif
        if currentRank == 0 then
            call UnitAddAbility(hero, RicardoG_ID)
            call UnitMakeAbilityPermanent(hero, true, RicardoG_ID)
        endif
        if rank > 1 and rank != currentRank then
            set remaining = BlzGetUnitAbilityCooldownRemaining(hero, RicardoG_ID)
            call SetUnitAbilityLevel(hero, RicardoG_ID, rank)
            if remaining > 0.0 and BlzGetUnitAbilityCooldownRemaining(hero, RicardoG_ID) != remaining then
                call BlzStartUnitAbilityCooldown(hero, RicardoG_ID, remaining)
            endif
        endif
    endfunction
endif

function LearnHeroSpells takes unit c returns nothing
local integer id = GetUnitTypeId(c)
local integer i = 0
local integer q = 0
local integer w = 0
local integer e = 0
local integer r = 0
local integer t = 0
local integer check = 0
call TasAbilityChargeBox_RegisterHeroCounters(c)
call WOS_RegisterHeroMinimap(c, c)
if id == Raiden_ID then
call UnitAddAbility(c, RaidenG_ID)
call UnitMakeAbilityPermanent(c, true, RaidenG_ID)
call UnitAddAbility(c, RaidenF_ID)
call UnitMakeAbilityPermanent(c, true, RaidenF_ID)
set q = RaidenQ_ID
set w = RaidenW_ID
set e = RaidenE_ID
set r = RaidenR_ID
set t = RaidenT_ID
elseif id == Natsu_ID then
set q = NatsuQ_ID
set w = NatsuW_ID
set e = NatsuE_ID
set r = NatsuR_ID
set t = NatsuT_ID
elseif id == Frieren_ID then
set q = FrierenQ_ID
set w = FrierenW_ID
set e = FrierenE_ID
set r = FrierenR_ID
set t = FrierenT_ID
elseif id == Harribel_ID then
set q = HarribelQ_ID
set w = HarribelW_ID
set e = HarribelE_ID
set r = HarribelR_ID
set t = HarribelT_ID
elseif id == Toji_ID then
set q = TojiQ_ID
set w = TojiW_ID
set e = TojiE_ID
set r = TojiR_ID
set t = TojiT_ID
elseif id == Mahoraga_ID then
set q = MahoragaQ_ID
set w = MahoragaW_ID
set e = MahoragaE_ID
set r = MahoragaR_ID
set t = MahoragaT_ID
elseif id == Laxus_ID then
set q = LaxusQ_ID
set w = LaxusW_ID
set e = LaxusE_ID
set r = LaxusR_ID
set t = LaxusT_ID
elseif id == Bambietta_ID then
set q = BambiettaQ_ID
set w = BambiettaW_ID
set e = BambiettaE_ID
set r = BambiettaR_ID
set t = BambiettaT_ID
elseif id == Starrk_ID then
set q = StarrkQ_ID
set w = StarrkW_ID
set e = StarrkE_ID
set r = StarrkR_ID
set t = StarrkT_ID
elseif id == Ainz_ID then
set q = AinzQ_ID
set w = AinzW_ID
set e = AinzE_ID
set r = AinzR_ID
set t = AinzT_ID
elseif id == Barragan_ID then
set q = BarraganQ_ID
set w = BarraganW_ID
set e = BarraganE_ID
set r = BarraganR_ID
set t = BarraganT_ID
elseif id == Asta_ID then
set q = AstaQ_ID
set w = AstaW_ID
set e = AstaE_ID
set r = AstaR_ID
set t = AstaT_ID
elseif id == Brandish_ID then
set q = BrandishQ_ID
set w = BrandishW_ID
set e = BrandishE_ID
set r = BrandishR_ID
set t = BrandishT_ID
elseif id == Tsuna_ID then
set q = TsunaQ_ID
set w = TsunaW_ID
set e = TsunaE_ID
set r = TsunaR_ID
set t = TsunaT_ID
elseif id == Takeshi_ID then
set q = TakeshiQ_ID
set w = TakeshiW_ID
set e = TakeshiE_ID
set r = TakeshiR_ID
set t = TakeshiT_ID
elseif id == Neuvillette_ID then
set q = NeuvilletteQ_ID
set w = NeuvilletteW_ID
set e = NeuvilletteE_ID
set r = NeuvilletteR_ID
set t = NeuvilletteT_ID
elseif id == Patriot_ID then
set q = PatriotQ_ID
set w = PatriotW_ID
set e = PatriotE_ID
set r = PatriotR_ID
set t = PatriotT_ID
elseif id == DarkShiki_ID then
set q = DarkShikiQ_ID
set w = DarkShikiW_ID
set e = DarkShikiE_ID
set r = DarkShikiR_ID
set t = DarkShikiT_ID
elseif id == Kirito_ID then
set q = KiritoQ_ID
set w = KiritoW_ID
set e = KiritoE_ID
set r = KiritoR_ID
set t = KiritoT_ID
elseif id == Gojo_ID then
set q = GojoQ_ID
set w = GojoW_ID
set e = GojoE_ID
set r = GojoR_ID
set t = GojoT2_ID
elseif id == Tomioka_ID then
set q = TomiokaQ_ID
set w = TomiokaW_ID
set e = TomiokaE_ID
set r = TomiokaR_ID
set t = TomiokaT_ID
elseif id == AlterSaber_ID then
set q = AlterSaberQ_ID
set w = AlterSaberW_ID
set e = AlterSaberE_ID
set r = AlterSaberR_ID
set t = AlterSaberT_ID
elseif id == Alucard_ID then
set q = AlucardQ_ID
set w = AlucardW_ID
set e = AlucardE_ID
set r = AlucardR_ID
set t = AlucardT_ID
elseif id == BazzB_ID then
set q = BazzBQ_ID
set w = BazzBW_ID
set e = BazzBE_ID
set r = BazzBR_ID
set t = BazzBT_ID
elseif id == Erza_ID then
set q = ErzaQ_ID
set w = ErzaW_ID
set e = ErzaE_ID
set r = ErzaR_ID
set t = ErzaT_ID
elseif id == Okarun_ID then
set q = OkarunQ_ID
set w = OkarunW_ID
set e = OkarunE_ID
set r = OkarunR_ID
set t = OkarunT_ID
elseif id == Akainu_ID then
set q = AkainuQ_ID
set w = AkainuW_ID
set e = AkainuE_ID
set r = AkainuR_ID
set t = AkainuT_ID
elseif id == Kyoraku_ID then
   call SetPlayerAbilityAvailable(GetOwningPlayer(c), KyorakuTSkip_ID, false)
   call UnitRemoveAbility(c, KyorakuTSkip_ID)
   call SetPlayerAbilityAvailable(GetOwningPlayer(c), KyorakuQ_ID, true)
   call SetPlayerAbilityAvailable(GetOwningPlayer(c), KyorakuW_ID, true)
   call SetPlayerAbilityAvailable(GetOwningPlayer(c), KyorakuE_ID, true)
   call SetPlayerAbilityAvailable(GetOwningPlayer(c), KyorakuQ2_ID, false)
   call SetPlayerAbilityAvailable(GetOwningPlayer(c), KyorakuW2_ID, false)
   call SetPlayerAbilityAvailable(GetOwningPlayer( c), KyorakuE2_ID, false)
set q = KyorakuQ_ID
set w = KyorakuW_ID
set e = KyorakuE_ID
set r = KyorakuR_ID
set t = KyorakuT_ID
elseif id == Inori_ID then
set q = InoriQ_ID
set w = InoriW_ID
set e = InoriE_ID
set r = InoriR_ID
set t = InoriT_ID
elseif id == Rimuru_ID then
set q = RimuruQ_ID
set w = RimuruW_ID
set e = RimuruE_ID
set r = RimuruR_ID
set t = RimuruT_ID
elseif id == Kenjaku_ID then
set q = KenjakuQ_ID
set w = KenjakuW_ID
set e = KenjakuE_ID
set r = KenjakuR_ID
set t = KenjakuT_ID
// HERO TRANSFER: Milim / LearnHeroSpells
elseif id == Milim_ID then
set q = MilimQ_ID
set w = MilimW_ID
set e = MilimE_ID
set r = MilimR_ID
set t = MilimT_ID
// HERO TRANSFER: Crocodile / LearnHeroSpells
elseif id == Crocodile_ID then
set q = CrocodileQ_ID
set w = CrocodileW_ID
set e = CrocodileE_ID
set r = CrocodileR_ID
set t = CrocodileT_ID
// HERO TRANSFER: Frostnova / LearnHeroSpells
elseif id == Frostnova_ID then
set q = FrostnovaQ_ID
set w = FrostnovaW_ID
set e = FrostnovaE_ID
set r = FrostnovaR_ID
set t = FrostnovaT_ID
// HERO TRANSFER: Altair / LearnHeroSpells
elseif id == Altair_ID then
set q = AltairQ_ID
set w = AltairW_ID
set e = AltairE_ID
set r = AltairR_ID
set t = AltairT_ID
// HERO TRANSFER: Nahida / LearnHeroSpells
elseif id == Nahida_ID then
set q = NahidaQ_ID
set w = NahidaW_ID
set e = NahidaE_ID
set r = NahidaR_ID
set t = NahidaT_ID
// HERO TRANSFER: Ricardo / LearnHeroSpells
elseif id == Ricardo_ID then
set q = RicardoQ_ID
set w = RicardoW_ID
set e = RicardoE_ID
set r = RicardoR_ID
set t = RicardoT_ID
// HERO TRANSFER: Chen / LearnHeroSpells
elseif id == Chen_ID then
set q = ChenQ_ID
set w = ChenW_ID
set e = ChenE_ID
set r = ChenR_ID
set t = ChenT_ID
endif
// Навыки выдаются кодом (у юнитов героев нет hero_abilities): уровни по расписанию
// объекта (arlv/alsk) и очкам = уровень героя - изученные уровни. Скрытые
// SetPlayerAbilityAvailable навыки (формы Altair/Takeshi/Kenjaku) открывать не нужно.
call HeroSkill_Register(c, q, w, e, r, t)
call HeroSkill_ClearNativePoints(c)
call HeroSkill_AutoLearn(c)
if id == Alucard_ID then
    call AlucardQ_SyncCastRange(c)
endif
static if LIBRARY_RicardoSpells then
    if id == Ricardo_ID then
        call Ricardo_UpdateAbilities(c)
    endif
endif
static if LIBRARY_InoriSpells then
    if id == Inori_ID then
        call InoriForm_Sync(c) // 03.12: G (Support/Offensive Form) from level 1
    endif
endif
if id == Kenjaku_ID then
set q = KenjakuQ_ID
set w = KenjakuW_ID
set e = KenjakuE_ID
set r = KenjakuR_ID
set t = KenjakuT_ID
if LoadInteger(hs, GetHandleId(c), SH_KIT_TYPE) == 1 then 
call SetPlayerAbilityAvailable(GetOwningPlayer(c),q,false) 
call SetPlayerAbilityAvailable(GetOwningPlayer(c),w,false) 
call SetPlayerAbilityAvailable(GetOwningPlayer(c),e,false) 
call SetPlayerAbilityAvailable(GetOwningPlayer(c),r,false)
if GetUnitAbilityLevel(c,e)>0 then 
call UnitAddAbility(c,KenjakuE2_ID)
endif
if GetUnitAbilityLevel(c,r)>0 then 
call UnitAddAbility(c,KenjakuR2_ID)
endif
call SetUnitAbilityLevel(c,KenjakuQ2_ID,GetUnitAbilityLevel(c,q))
call SetUnitAbilityLevel(c,KenjakuQ3_ID,GetUnitAbilityLevel(c,q))
call SetUnitAbilityLevel(c,KenjakuW2_ID,GetUnitAbilityLevel(c,w))
call SetUnitAbilityLevel(c,KenjakuW3_ID,GetUnitAbilityLevel(c,w))
call SetUnitAbilityLevel(c,KenjakuE2_ID,GetUnitAbilityLevel(c,e))
call SetUnitAbilityLevel(c,KenjakuE3_ID,GetUnitAbilityLevel(c,e))
call SetUnitAbilityLevel(c,KenjakuR2_ID,GetUnitAbilityLevel(c,r))
endif
endif
if id == Takeshi_ID then 
if LoadInteger(hs, GetHandleId(GetOwningPlayer(c)), SH_STYLE) == 1 then
call SetPlayerAbilityAvailable(GetOwningPlayer(c),q,false)
call SetPlayerAbilityAvailable(GetOwningPlayer(c),w,false)
call SetPlayerAbilityAvailable(GetOwningPlayer(c),e,false)
call SetPlayerAbilityAvailable(GetOwningPlayer(c),r,false)
if GetUnitAbilityLevel(c,e)>0 then 
call UnitAddAbility(c,TakeshiE2_ID)
endif
if GetUnitAbilityLevel(c,r)>0 then 
call UnitAddAbility(c,TakeshiR2_ID)
endif
call SetUnitAbilityLevel(c,TakeshiQ2_ID,GetUnitAbilityLevel(c,q))
call SetUnitAbilityLevel(c,TakeshiQ3_ID,GetUnitAbilityLevel(c,q))
call SetUnitAbilityLevel(c,TakeshiW2_ID,GetUnitAbilityLevel(c,w))
call SetUnitAbilityLevel(c,TakeshiE2_ID,GetUnitAbilityLevel(c,e))
call SetUnitAbilityLevel(c,TakeshiR2_ID,GetUnitAbilityLevel(c,r))
endif
endif
if id == Patriot_ID and GetUnitLevel(c)>=25 then
set t = PatriotT_ID
if LoadInteger(hs, GetHandleId(c), SH_PATRIOT_E)== 1 then 
call SetPlayerAbilityAvailable(GetOwningPlayer(c),t,false)
if GetUnitAbilityLevel(c,PatriotT2_ID) == 0 then 
call UnitAddAbility(c,PatriotT2_ID)
endif
endif
endif
if HasCachedItem(c, 'I00Q') > 0 and GetItemCharges(UnitItemInSlot(c, IsItemInInventory3(c, 'I00Q'))) > 0 then
        call SetItemCharges(UnitItemInSlot(c, IsItemInInventory3(c, 'I00Q')), 0)
endif
 if HasCachedItem(c, 'I01K') > 0 and GetItemCharges(UnitItemInSlot(c, IsItemInInventory3(c, 'I01K'))) > 0 then
        call SetItemCharges(UnitItemInSlot(c, IsItemInInventory3(c, 'I01K')), 0)
endif
endfunction
function AddGold takes player p, integer gold, boolean b returns nothing
    if b then 
     call SetPlayerState(p, PLAYER_STATE_RESOURCE_GOLD, GetPlayerState(p,PLAYER_STATE_RESOURCE_GOLD)+gold)
     else
     call SetPlayerState(p, PLAYER_STATE_RESOURCE_GOLD, GetPlayerState(p,PLAYER_STATE_RESOURCE_GOLD)-gold)
     endif
    endfunction 
globals
    private integer array GT_Debt // borrower * 10 + lender
endglobals

function GT_RecordDebt takes integer lender, integer borrower, integer amount returns nothing
    local integer key = borrower * 10 + lender
    set GT_Debt[key] = GT_Debt[key] + amount
endfunction

function GT_DebtTotal takes integer borrower returns integer
    local integer lender = 0
    local integer total = 0
    loop
        exitwhen lender >= 10
        set total = total + GT_Debt[borrower * 10 + lender]
        set lender = lender + 1
    endloop
    return total
endfunction

function GT_ReceivableTotal takes integer lender returns integer
    local integer borrower = 0
    local integer total = 0
    loop
        exitwhen borrower >= 10
        set total = total + GT_Debt[borrower * 10 + lender]
        set borrower = borrower + 1
    endloop
    return total
endfunction

// Only the round award and a departing player's estate can pay debts.
function GT_SettleDebts takes integer borrower, integer award returns integer
    local integer lender = 0
    local integer key
    local integer paid
    loop
        exitwhen lender >= 10
        set key = borrower * 10 + lender
        if GT_Debt[key] > 0 then
            if GetPlayerSlotState(Player(lender)) != PLAYER_SLOT_STATE_PLAYING then
                set GT_Debt[key] = 0
            else
                set paid = IMinBJ(award, GT_Debt[key])
                if paid > 0 then
                    set GT_Debt[key] = GT_Debt[key] - paid
                    set award = award - paid
                    call AddGold(Player(lender), paid, true)
                endif
            endif
        endif
        set lender = lender + 1
    endloop
    return award
endfunction

function GT_SettleLeavingPlayer takes integer pid, integer estate returns integer
    local integer other = 0
    set estate = GT_SettleDebts(pid, estate)
    loop
        exitwhen other >= 10
        set GT_Debt[pid * 10 + other] = 0
        set GT_Debt[other * 10 + pid] = 0
        set other = other + 1
    endloop
    return estate
endfunction

function GetGold takes player p returns integer
return GetPlayerState(p,PLAYER_STATE_RESOURCE_GOLD)
endfunction 
function VIPCheckTournamentLosers takes string s returns boolean 
return false /*s=="ThunderGear" or s=="jafar2700" or s=="Alphamale" or s=="Vhixas" or s=="Noone" or s=="noharder" or s=="komelko" or s=="kimimaru" or s=="N1rvanaFlame" or s=="Sekai" or s=="ForeverEasy" or s=="Wuru" or s=="SuperVegeta" or s=="soldiersPL" /*
*/  or s=="Blacklight85" or s=="Tenbris"*/
endfunction
function VIPCheckTournamentTop1 takes string s returns boolean 
return s=="ThunderGear" //or s=="C130" or s=="Cruia" or s=="voteee" or s=="Kn0x0x1" or s=="DemetriusBR" 
endfunction
function VIPCheckTournamentTop2 takes string s returns boolean 
return s=="ThunderGear" //or s=="LavaShark" or s=="XaocAndTerin" or s=="Head" or s=="Sia" or s=="snyperlux" 
endfunction
function VIPCheckLvl1 takes string s returns boolean 
return s == "ThunderGear" or VIPCheckTournamentLosers(s)
endfunction
function VIPCheckLvl2 takes string s returns boolean 
return s == "ThunderGear" 
endfunction
function VIPCheckLvl3 takes string s returns boolean 
return s == "ThunderGear" or s == "Zesu"  or s == "MaSeTeR" or s == "Uriska" or s == "DSPK" or s == "Hansel" or s == "Soul" or VIPCheckTournamentTop1(s)  or VIPCheckTournamentTop2(s)
endfunction
function MouseOn takes player p returns nothing
local integer i = GetPlayerId(p)
call EnableTrigger(MouseTrig[i])
endfunction
    function MakeSound3 takes string s returns nothing
        call GearSoundPlay(s + ".mp3", 127, false, null)
    endfunction
    function MakeSoundLocal takes string s, player p returns nothing
        call GearSoundPlay(s + ".mp3", 127, true, p)
    endfunction
// Hell Blaze cannot be dispelled: stacks 0..7 from its buffs (B01S..B02F).
function HellBlaze_Stacks takes unit u returns integer
    if GetUnitAbilityLevel(u, 'B02F') > 0 then
        return 7
    elseif GetUnitAbilityLevel(u, 'B02E') > 0 then
        return 6
    elseif GetUnitAbilityLevel(u, 'B01W') > 0 then
        return 5
    elseif GetUnitAbilityLevel(u, 'B01V') > 0 then
        return 4
    elseif GetUnitAbilityLevel(u, 'B01U') > 0 then
        return 3
    elseif GetUnitAbilityLevel(u, 'B01T') > 0 then
        return 2
    elseif GetUnitAbilityLevel(u, 'B01S') > 0 then
        return 1
    endif
    return 0
endfunction

// Re-curse after a dispel, bypassing debuff immunity (it is not a new application).
function HellBlaze_Restore takes unit u, integer stacks returns nothing
    local integer i
    if stacks <= 0 or u == null or GetWidgetLife(u) <= 0.405 or HellBlaze_Stacks(u) >= stacks then
        return
    endif
    set i = GetPlayerId(GetOwningPlayer(u))
    if DummyDebuff1[i] == null or GetWidgetLife(DummyDebuff1[i]) < 1 then
        set DummyDebuff1[i] = CreateUnit(Player(i), 'h0C9', GetRectCenterX(gg_rct_Caster), GetRectCenterY(gg_rct_Caster), 0)
    endif
    if GetUnitAbilityLevel(DummyDebuff1[i], 'A0E6') == 0 then
        call UnitAddAbility(DummyDebuff1[i], 'A0E6')
    endif
    call SetUnitAbilityLevel(DummyDebuff1[i], 'A0E6', stacks)
    call IssueTargetOrder(DummyDebuff1[i], "curse", u)
endfunction

// Removes every negative buff except the undispellable item debuffs (15.11: Hell Blaze is dispellable now,
// not re-applied; Sukuna's Finger / Five Elements Seal / Inverted Spear are re-applied by their own 0.1 s tick).
function GearRemoveNegativeBuffs takes unit u returns nothing
    if TurboNeko_OwnCleanseTarget != u then
        call UnitRemoveAbility(u, TurboNekoEvolved_Buff_ID)
    endif
    call UnitRemoveBuffsEx(u, false, true, true, true, true, true, true)
endfunction

function DebuffClear takes unit c returns nothing
    if GearElementDebuffClear != 0 then
        call GearElementDebuffClear.evaluate(c)
    endif
    if GearNahidaDebuffClear != 0 then
        call GearNahidaDebuffClear.evaluate(c)
    endif
    if GearBarraganDebuffClear != 0 then
        call GearBarraganDebuffClear.evaluate(c)
    endif
    static if LIBRARY_AltairSpells then
        call UnitRemoveAbility(c, AltairW_Pierce_ID)
        call UnitRemoveAbility(c, AltairSE_Debuff_ID)
    endif
    static if LIBRARY_FrostnovaSpells then
        call UnitRemoveAbility(c, FrostnovaE_HealCutBuffID)
    endif
    call UnitRemoveAbility(c, 'B01Q') // Dark Holy Grail aura
    call UnitRemoveAbility(c, 'B062') // Inori Mana Ascension aura
call UnitRemoveAbility(c,'BEer')
/*
call UnitRemoveAbility(c,'B01S')
call UnitRemoveAbility(c,'B01T')
call UnitRemoveAbility(c,'B02E')
call UnitRemoveAbility(c,'B02F')
call UnitRemoveAbility(c,'B01U')
call UnitRemoveAbility(c,'B01V')
call UnitRemoveAbility(c,'B01W')*/

                    call UnitRemoveAbility(c,'B01A')
                    call UnitRemoveAbility(c,'B02Z')
                    call UnitRemoveAbility(c,'B03C')
                    call UnitRemoveAbility(c,'B030')
                    call UnitRemoveAbility(c,'B031')
                    call UnitRemoveAbility(c,'B032')
                    call UnitRemoveAbility(c,'B033')
                    call UnitRemoveAbility(c,'B034')
                    call UnitRemoveAbility(c,'B035')
                    call UnitRemoveAbility(c,TojiW_Debuff_ID)
                    call UnitRemoveAbility(c,'B02R')
                    call UnitRemoveAbility(c,DeathNote_Buff_ID)
                    
                    call UnitRemoveAbility(c,'B01G')
                    call UnitRemoveAbility(c,'B00T')
                    call UnitRemoveAbility(c,'B02U')
                    call UnitRemoveAbility(c,'B01H')
                    call UnitRemoveAbility(c,'B01I')
                    call UnitRemoveAbility(c,'B01J')
                    call UnitRemoveAbility(c,'B01K')
                    call UnitRemoveAbility(c,'B01L')
                    call UnitRemoveAbility(c,'B01M')
                    call UnitRemoveAbility(c,'B01N')
                    call UnitRemoveAbility(c,'B01E')
                    call UnitRemoveAbility(c,'B01F')
                    call UnitRemoveAbility(c,'B01D')
                    call UnitRemoveAbility(c,'B017')
                    call UnitRemoveAbility(c,'B00Y')
                    call UnitRemoveAbility(c,'Bslo')
                    call UnitRemoveAbility(c,'BNsi')
                    call UnitRemoveAbility(c,'BPSE')
                    call UnitRemoveAbility(c,'B002')
                    call UnitRemoveAbility(c,'B003')
                    call UnitRemoveAbility(c,'B00F')
                    call UnitRemoveAbility(c,'B00K')
                    call UnitRemoveAbility(c,'B00B')
                    call UnitRemoveAbility(c,'B006')
                    call UnitRemoveAbility(c,'B00T')
                    call UnitRemoveAbility(c,'B008')
                    call UnitRemoveAbility(c,'B00E')
                    call UnitRemoveAbility(c,'B00D')
                    call UnitRemoveAbility(c,'B00K')
                    call UnitRemoveAbility(c,'B00A')
                    call UnitRemoveAbility(c,'B00H')
                    call UnitRemoveAbility(c,'B009')
                    call UnitRemoveAbility(c,'B007')
                    // purely visual debuffs (no script state checks)
                    call UnitRemoveAbility(c,'B011') // Bankai Target
                    call UnitRemoveAbility(c,'B012') // Water Slow
                    call UnitRemoveAbility(c,'B019') // Aging
                    call UnitRemoveAbility(c,'B01A') // Aging
                    call UnitRemoveAbility(c,'B01B') // Aging
                    call UnitRemoveAbility(c,'B01C') // Aging
                    call UnitRemoveAbility(c,'B038') // Sesshou Sakura
                    call UnitRemoveAbility(c,'B041') // Ashisogi Jizo
                    // Script-linked debuffs. Heaven Severed and Altair Erased persist by design.
                    call UnitRemoveAbility(c,'B01S') // Hell Blaze 1-7
                    call UnitRemoveAbility(c,'B01T')
                    call UnitRemoveAbility(c,'B01U')
                    call UnitRemoveAbility(c,'B01V')
                    call UnitRemoveAbility(c,'B01W')
                    call UnitRemoveAbility(c,'B02E')
                    call UnitRemoveAbility(c,'B02F')
                    call UnitRemoveAbility(c,'B02B') // Command T Enemy
                    call UnitRemoveAbility(c,'B02H') // Ainz T
                    call UnitRemoveAbility(c,'B02T') // Mera Mera no Mi
                    call UnitRemoveAbility(c,'B03D') // Sand Mark
                    call UnitRemoveAbility(c,'B058') // Sukuna's Curse
                    call UnitRemoveAbility(c,'B059') // Five Elements Seal: Mana
                    call UnitRemoveAbility(c,'B061') // Five Elements Seal: Lock
                    call UnitRemoveAbility(c,'B05C') // Kairoseki
                    call UnitRemoveAbility(c,Samehada_Debuff_ID)
                    call UnitRemoveAbility(c,'B042') // Frostnova F 1-5
                    call UnitRemoveAbility(c,'B045')
                    call UnitRemoveAbility(c,'B046')
                    call UnitRemoveAbility(c,'B047')
                    call UnitRemoveAbility(c,'B048')
                    call UnitRemoveAbility(c,'B043') // Frostnova TF 1-5
                    call UnitRemoveAbility(c,'B049')
                    call UnitRemoveAbility(c,'B04A')
                    call UnitRemoveAbility(c,'B04B')
                    call UnitRemoveAbility(c,'B04C')
                    call UnitRemoveAbility(c,'B069') // elemental marks
                    call UnitRemoveAbility(c,'B06A')
                    call UnitRemoveAbility(c,'B06D')
                    call UnitRemoveAbility(c,'B06E')
                    call UnitRemoveAbility(c,'B06F')
                    call UnitRemoveAbility(c,'B070')
                    call UnitRemoveAbility(c,'B071')
                    call UnitRemoveAbility(c,'B072')
                    call UnitRemoveAbility(c,'B073')
                    call GearRemoveNegativeBuffs(c)
endfunction
// Снятие ПОЗИТИВНЫХ баффов (усиления/щиты/блоки) — пара к DebuffClear.
// Нативный UnitRemoveBuffs(c,true,false) не годится: почти все баффы карты на базе BHds и снимаются вместе с дебаффами.
// Не трогаем: B05D Ice Coffin (пауза+неуязвимость держатся без баффа), служебные метки без описания.
function BuffClear takes unit c returns nothing
    static if LIBRARY_NahidaSpells then
        call UnitRemoveAbility(c, NahidaE_Buff_ID)
    endif
    // Скорость / статы / резисты
    call UnitRemoveAbility(c,'B000') // Speed Increase
    call UnitRemoveAbility(c,'B001') // Witch Sin
    call UnitRemoveAbility(c,'B00C') // Nakagami Verdict +40% маг. рез.
    call UnitRemoveAbility(c,'B00L') // Turbo Speed
    call UnitRemoveAbility(c,'B00M') // Black Clover 1..6
    call UnitRemoveAbility(c,'B00N')
    call UnitRemoveAbility(c,'B00O')
    call UnitRemoveAbility(c,'B00P')
    call UnitRemoveAbility(c,'B00Q')
    call UnitRemoveAbility(c,'B00U')
    call UnitRemoveAbility(c,'B00Z') // Aggregate Art: Jiunoka
    call UnitRemoveAbility(c,'B01R') // Wrath Sin
    call UnitRemoveAbility(c,'B089') // Envy Sin
    call UnitRemoveAbility(c,'B01X') // Sarkaz Sorcery
    call UnitRemoveAbility(c,'B01Y')
    call UnitRemoveAbility(c,'B021')
    call UnitRemoveAbility(c,'B022')
    call UnitRemoveAbility(c,'B023')
    call UnitRemoveAbility(c,'B024')
    call UnitRemoveAbility(c,'B02A') // Command T Ally
    call UnitRemoveAbility(c,'B02C') // Command T Expansion
    call UnitRemoveAbility(c,'B02J') // Ainz: Fly .. Greater Full Potential
    call UnitRemoveAbility(c,'B02K')
    call UnitRemoveAbility(c,'B02L')
    call UnitRemoveAbility(c,'B02M')
    call UnitRemoveAbility(c,'B02N')
    call UnitRemoveAbility(c,'B02O')
    call UnitRemoveAbility(c,'B02Q') // Chogurt / Chogurt Evolved
    call UnitRemoveAbility(c,'B02Y')
    call UnitRemoveAbility(c,'B05E')
    call UnitRemoveAbility(c,'B036') // Toji Quick Move
    call UnitRemoveAbility(c,'B039') // Demon-Dweller Sword
    call UnitRemoveAbility(c,'B03A')
    call UnitRemoveAbility(c,'B03E') // Sand Speed
    call UnitRemoveAbility(c,'B03F') // Shun Shun Rikka
    call UnitRemoveAbility(c,'B040') // Frozen Heart Blessing
    call UnitRemoveAbility(c,'B04D') // Core Drill: Physical 1..5
    call UnitRemoveAbility(c,'B04E')
    call UnitRemoveAbility(c,'B04F')
    call UnitRemoveAbility(c,'B050')
    call UnitRemoveAbility(c,'B051')
    call UnitRemoveAbility(c,'B052') // Core Drill: Magic 1..5
    call UnitRemoveAbility(c,'B053')
    call UnitRemoveAbility(c,'B054')
    call UnitRemoveAbility(c,'B055')
    call UnitRemoveAbility(c,'B056')
    call UnitRemoveAbility(c,'B060') // Philosopher's Stone
    call UnitRemoveAbility(c,'B07B') // Angel's Blessing
    call UnitRemoveAbility(c,'B018') // Harribel Sacrifice
    // Ауры
    call UnitRemoveAbility(c,'B00I') // Void Aura
    call UnitRemoveAbility(c,'B064')
    call UnitRemoveAbility(c,'B065')
    call UnitRemoveAbility(c,'B066')
    call UnitRemoveAbility(c,'B067')
    call UnitRemoveAbility(c,'B068')
    call UnitRemoveAbility(c,'B013') // Holy Grail
    call UnitRemoveAbility(c,'B01P') // Dark Holy Grail
    // Щиты / блоки / иммунитеты / контрудары
    call UnitRemoveAbility(c,'B004') // Knight of Ruin
    call UnitRemoveAbility(c,'B005') // Naofumi Shield
    call UnitRemoveAbility(c,'B00G') // Daruma San Ga Koronda
    call UnitRemoveAbility(c,'B00J') // Song of Salvation
    call UnitRemoveAbility(c,'B079') // Song of Salvation: Resolve (Inori R Lv. 35 damage buff)
    call UnitRemoveAbility(c,'B00V') // Zero Point Breakthrough
    call UnitRemoveAbility(c,'B00W') // Mantello di Vongola Primo
    call UnitRemoveAbility(c,'B00X') // Utsushi Ame
    call UnitRemoveAbility(c,'B010') // Samidare
    call UnitRemoveAbility(c,'B014') // Great Sage Control
    call UnitRemoveAbility(c,'B015') // Raphael Control
    call UnitRemoveAbility(c,'B016') // Uriel Protect
    call UnitRemoveAbility(c,'B01O') // Divine Rush
    call UnitRemoveAbility(c,'B01Z') // Shield Up
    call UnitRemoveAbility(c,'B020')
    call UnitRemoveAbility(c,'B025') // Wound Reduction 1..5
    call UnitRemoveAbility(c,'B026')
    call UnitRemoveAbility(c,'B027')
    call UnitRemoveAbility(c,'B028')
    call UnitRemoveAbility(c,'B029')
    call UnitRemoveAbility(c,'B02D') // Guts Armor
    call UnitRemoveAbility(c,'B02G') // Susanoo Shield
    call UnitRemoveAbility(c,'B02I') // Body of Effulgent Beryl
    call UnitRemoveAbility(c,'B02P') // Undead Knight Protect
    call UnitRemoveAbility(c,'B02V') // Simple / Barrier / Greater Barrier
    call UnitRemoveAbility(c,'B02W')
    call UnitRemoveAbility(c,'B02X')
    call UnitRemoveAbility(c,'B057') // Armament Haki
    call UnitRemoveAbility(c,'B078') // Mera Mera Evolved fire shield
    call UnitRemoveAbility(c, SamehadaEvolved_Buff_ID)
    call UnitRemoveAbility(c,'B05A') // Tekkai
    call UnitRemoveAbility(c,'B05B') // Will of D.
    call SaveReal(hs, GetHandleId(c), SH_WILL_OF_D_END, 0.0) // защита Will of D. держится и в hashtable
    call UnitRemoveAbility(c,'B05F') // Mirror of Yata
    call UnitRemoveAbility(c,'B063') // Return by Death (снятие отменяет возврат)
    call UnitRemoveAbility(c,'B06B') // Thunder Bastion (стихийная активка на себя)
    call UnitRemoveAbility(c,'B0F0') // Frostnova E - Frozen Shelter
    call UnitRemoveAbility(c,'B0F3') // Song Shield
endfunction

function GearStripPositiveBuffs takes unit target returns nothing
    call UnitRemoveAbility(target, TurboNekoEvolved_Buff_ID)
    call UnitRemoveBuffs(target, true, false)
    call BuffClear(target)
    // Clear Naofumi's scripted shield state together with its native buff.
    call SaveInteger(hs, GetHandleId(target), SH_NAOFUMI_SHIELD, 0)
endfunction

function MouseOff takes player p returns nothing
local integer i = GetPlayerId(p)
call DisableTrigger(MouseTrig[i])
endfunction
function GetMouseX takes player p returns real
local integer i = GetPlayerId(p)
return MouseX[i]
endfunction
function GetMouseY takes player p returns real
local integer i = GetPlayerId(p)
return MouseY[i]
endfunction
function SetMouseX takes player p, real x returns nothing
local integer i = GetPlayerId(p)
set MouseX[i] = x
endfunction
function SetMouseY takes player p ,real y returns nothing
local integer i = GetPlayerId(p)
set MouseY[i] = y
endfunction
function GetLevelPas3Check takes unit c returns integer
local integer k = 0
local integer lvl = GetHeroLevel(c)
if lvl >= 35 then 
set k = 3
elseif lvl >= 25 then 
set k = 2
elseif lvl >= 12 then 
set k = 1
endif
return k
endfunction



function CreateTT_perm takes real x,real y ,real z ,real size, string s returns nothing
set bj_lastCreatedTextTag = CreateTextTag()
   // call SetTextTagLifespan(bj_lastCreatedTextTag, 0.9) // РЎвЂЎР ВµРЎР‚Р ВµР В· 0.5 РЎРѓР ВµР С” РЎС“Р Т‘Р В°Р В»Р С‘РЎвЂљРЎРѓРЎРЏ
   // call SetTextTagFadepoint(bj_lastCreatedTextTag, 0.45) // Р С”Р С•Р С–Р Т‘Р В° Р Р…Р В°РЎвЂЎР Р…Р ВµРЎвЂљ Р С—Р В»Р В°Р Р†Р Р…Р С• Р С‘РЎРѓРЎвЂЎР ВµР В·Р В°РЎвЂљРЎРЉ
    call SetTextTagPos(bj_lastCreatedTextTag, x,y, z) // Р С—Р С•Р В·Р С‘РЎвЂ Р С‘РЎРЏ (Р Р…Р В°Р С—РЎР‚Р С‘Р СР ВµРЎР‚ Р Р…Р В° РЎР‹Р Р…Р С‘РЎвЂљР Вµ)
    call SetTextTagText(bj_lastCreatedTextTag, s, size/1000) // РЎРѓР В°Р С РЎвЂљР ВµР С”РЎРѓРЎвЂљ Р С‘ РЎР‚Р В°Р В·Р СР ВµРЎР‚
    call SetTextTagPermanent(bj_lastCreatedTextTag, true) // Р Т‘Р ВµР В»Р В°Р ВµР С Р Р…Р ВµР С—Р С•РЎРѓРЎвЂљР С•РЎРЏР Р…Р Р…РЎвЂ№Р С
    call SetTextTagVisibility(bj_lastCreatedTextTag,true)
endfunction
    // Стадия 1 и выше: +20% к скорости передвижения.
    function AinzF_HasMoveSpeedBuff takes unit whichUnit returns boolean
        return AinzF_GetBuffStage(whichUnit) >= 1
    endfunction

    // Стадия 2 и выше: +8% к магическому урону.
    function AinzF_HasMagicDamageBuff takes unit whichUnit returns boolean
        return AinzF_GetBuffStage(whichUnit) >= 2
    endfunction

    // Стадия 3 и выше: -8% получаемого урона.
    function AinzF_HasDamageReductionBuff takes unit whichUnit returns boolean
        return AinzF_GetBuffStage(whichUnit) >= 3
    endfunction

    // Стадия 4 и выше: +10% к получаемому активному лечению.

    // Стадия 5 и выше: +15 здоровья в секунду.
    function AinzF_HasHpRegenBuff takes unit whichUnit returns boolean
        return AinzF_GetBuffStage(whichUnit) >= 5
    endfunction

    // Стадия 6: +15 ко всем характеристикам.
    function AinzF_HasAllStatsBuff takes unit whichUnit returns boolean
        return AinzF_GetBuffStage(whichUnit) >= 6
    endfunction
private function GrailHealRate takes unit target returns real
    if GetUnitAbilityLevel(target, 'B01P') > 0 then
        return DarkHolyGrail_HpRegen
    elseif GetUnitAbilityLevel(target, 'B013') > 0 then
        return HolyGrail_HpRegen
    endif
    return 0.00
endfunction

function GetHpRegenBase takes unit c returns real
local real result = BlzGetUnitRealField(c,UNIT_RF_HIT_POINTS_REGENERATION_RATE)+GetHeroStr(c,true)*str_hpregen+GrailHealRate(c)
if GetUnitAbilityLevel(c,'A048')> 0 then //erza w armor hp regen
set result = result + 2
endif
if AinzF_HasHpRegenBuff(c) then //erza w armor hp regen
set result = result + 15
endif
if GetUnitAbilityLevel(c,MilimT_HpRegenAbi)>0 then // holy grail item
set result = result + MilimT_HpRegenAbi_Amount
endif
if GetUnitAbilityLevel(c,'A046')> 0 then //erza w armor hp regen
set result = result + 8
endif
if GetUnitAbilityLevel(c,'A043')> 0 then //erza w armor hp regen
set result = result + 12
endif
if GetUnitAbilityLevel(c,'A044')> 0 then //erza w armor hp regen
set result = result + 16
endif
if GetUnitAbilityLevel(c,'A047')> 0 then //erza w armor hp regen
set result = result + 20
endif
if GetUnitAbilityLevel(c,AlterSaberR_Regen0)> 0 then //erza w armor hp regen
set result = result + 15
endif
if GetUnitAbilityLevel(c,AlterSaberR_Regen1)> 0 then //erza w armor hp regen
set result = result + 20
endif
if GetUnitAbilityLevel(c,AlterSaberR_Regen2)> 0 then //erza w armor hp regen
set result = result + 25
endif
if GetUnitAbilityLevel(c,AlterSaberR_Regen3)> 0 then //erza w armor hp regen
set result = result + 30
endif
if GetUnitAbilityLevel(c,AlterSaberR_Regen4)> 0 then //erza w armor hp regen
set result = result + 35
endif
if GetUnitAbilityLevel(c,HarribelE_Regen1_ID)> 0 then //hari
set result = result + 3
endif
if GetUnitAbilityLevel(c,HarribelE_Regen2_ID)> 0 then //hari
set result = result + 6
endif
if GetUnitAbilityLevel(c,HarribelE_Regen3_ID)> 0 then //hari
set result = result + 9
endif
if GetUnitAbilityLevel(c,HarribelE_Regen4_ID)> 0 then //hari
set result = result + 12
endif
if GetUnitAbilityLevel(c,HarribelE_Regen5_ID)> 0 then //hari
set result = result + 15
endif
if GetUnitAbilityLevel(c,InoriE_Regen1_ID)> 0 then //erza w armor hp regen
set result = result + 5
endif
if GetUnitAbilityLevel(c,InoriE_Regen2_ID)> 0 then //erza w armor hp regen
set result = result + 10
endif
if GetUnitAbilityLevel(c,InoriE_Regen3_ID)> 0 then //erza w armor hp regen
set result = result + 15
endif
if GetUnitAbilityLevel(c,InoriE_Regen4_ID)> 0 then //erza w armor hp regen
set result = result + 20
endif
if GetUnitAbilityLevel(c,InoriE_Regen5_ID)> 0 then //erza w armor hp regen
set result = result + 25
endif

return result 
endfunction
// Native Grail auras supply the move speed and buff. Area healing is applied and credited here.
private function GrailHealSource takes unit target, integer itemId, real radius returns unit
    local unit source
    local unit nearest = null
    local real distance
    local real best = radius
    local integer pid = 0
    loop
        exitwhen pid >= 10
        set source = Hero[pid]
        if source != null and GetWidgetLife(source) > 0.405 and IsUnitAlly(target, Player(pid)) and HasCachedItem(source, itemId) > 0 then
            set distance = SR2(source, target)
            if distance <= best and (nearest == null or distance < best) then
                set best = distance
                set nearest = source
            endif
        endif
        set pid = pid + 1
    endloop
    set source = nearest
    set nearest = null
    return source
endfunction

// Displayed/total regen: heal amplifiers (Ainz F, Shun Shun Rikka) also boost passive regen.
function GetHpRegen takes unit c returns real
 if CinderFang_IsActive(c) or GearPrisonBlocksHealing(c) then
  return 0.00
 endif
// Scripted restores (Elixir, HPS items, lifesteal, hero heals) are already amplified.
return GetHpRegenBase(c) * RMaxBJ(0.00, GetHealMultiplier(c)) + GetScriptHpRegen(c) // amps and all heal cuts (Grail, Inori T, Kirito T, Rimuru Q...)
endfunction
function GetMpRegenNative takes unit c returns real
 return BlzGetUnitRealField(c,UNIT_RF_MANA_REGENERATION)+GetHeroInt(c,true)*int_mpregen
endfunction
function GetMpRegenBase takes unit c returns real
 if GetUnitAbilityLevel(c,ChogurtEvolved_AuraBuff_ID) > 0 then // Chogurt Evolved aura (added by HealAmp_Apply)
  return GetMpRegenNative(c) + ChogurtEvolved_AuraMpRegen
 endif
 return GetMpRegenNative(c)
endfunction
function GetMpRegen takes unit c returns real
 if CinderFang_IsActive(c) then
  return 0.00
 endif
 if GetUnitAbilityLevel(c,FiveElementsSeal_Buff_ID) > 0 then // Five Elements Seal: no mana regeneration
  return 0.00
 endif
 return GetMpRegenBase(c) * (1.00 + GetManaAmp(c) + LoadReal(hs, GetHandleId(c), SH_ERZA_OVERLOAD_MPREGEN) / 100.0) + GetScriptMpRegen(c)
endfunction

globals
    // One shared 0.5 sec clock adds the amplified part of passive HP/MP regen
    // for picked heroes only (native regen cannot be multiplied directly).
    private timer HealAmp_Timer = CreateTimer()
    private constant real HEAL_AMP_PERIOD = 0.50
endglobals

private function GrailHealTick takes unit target, real multiplier returns nothing
    local unit source = null
    local real hp = GetWidgetLife(target)
    local real amount
    local integer kind
    if multiplier <= 0.00 or hp >= GetUnitState(target, UNIT_STATE_MAX_LIFE) or CheckCoordsInRect(gg_rct_Base, GetUnitX(target), GetUnitY(target)) then
        return
    endif
    if GetUnitAbilityLevel(target, 'B01P') > 0 then
        set source = GrailHealSource(target, 'I02B', 1500.00)
        set kind = HEAL_SOURCE_DARK_GRAIL
    endif
    if source == null and GetUnitAbilityLevel(target, 'B013') > 0 then
        set source = GrailHealSource(target, 'I021', 1200.00)
        set kind = HEAL_SOURCE_HOLY_GRAIL
    endif
    if source != null then
        if kind == HEAL_SOURCE_DARK_GRAIL then
            set amount = DarkHolyGrail_HpRegen
        else
            set amount = HolyGrail_HpRegen
        endif
        call SetWidgetLife(target, RMinBJ(GetUnitState(target, UNIT_STATE_MAX_LIFE), hp + amount * HEAL_AMP_PERIOD * multiplier))
        call CreditHealSource(source, (GetWidgetLife(target) - hp) * (1.00 - GetHealCut(target)), kind)
    endif
    set source = null
endfunction

private function HealAmp_Apply takes unit u returns nothing
    local real amp
    local real r
    local real mana
    if u == null or GetWidgetLife(u) <= 0.405 then
        return
    endif
    if CinderFang_IsActive(u) then
        return
    endif
    // Net multiplier on passive regen: amplifiers minus Hell Blaze stacks.
    set amp = GetHealMultiplierNoBlock(u) - 1.00 // BlockRegen cuts are applied by BlockRegen itself
    if amp != 0.00 and not GearPrisonBlocksHealing(u) and GetUnitState(u, UNIT_STATE_LIFE) < GetUnitState(u, UNIT_STATE_MAX_LIFE) then
        if GetUnitAbilityLevel(u, SukunaFinger_Buff_ID) > 0 then
            // Sukuna's Finger: the cancelled regeneration of this period also hurts (40%).
            call SukunaFinger_HealDamage(u, GetHpRegenBase(u) * HEAL_AMP_PERIOD)
        endif
        set r = (GetHpRegenBase(u) - GrailHealRate(u)) * RMaxBJ(-1.00, amp) * HEAL_AMP_PERIOD
        if r > 0.00 then
            call SetUnitState(u, UNIT_STATE_LIFE, GetUnitState(u, UNIT_STATE_LIFE) + r)
        elseif r < 0.00 then
            call SetUnitState(u, UNIT_STATE_LIFE, RMaxBJ(1.00, GetUnitState(u, UNIT_STATE_LIFE) + r))
        endif
    endif
    if GetWidgetLife(u) > 0.405 then
        call GrailHealTick(u, 1.00 + amp)
    endif
    if GetUnitAbilityLevel(u, FiveElementsSeal_Buff_ID) > 0 then
        // Five Elements Seal: cancel the native mana regeneration of this period.
        set r = GetMpRegenNative(u) * HEAL_AMP_PERIOD
        if r > 0.00 then
            call SetUnitState(u, UNIT_STATE_MANA, RMaxBJ(0.00, GetUnitState(u, UNIT_STATE_MANA) - r))
        endif
        return
    endif
    set amp = GetManaAmp(u) + LoadReal(hs, GetHandleId(u), SH_ERZA_OVERLOAD_MPREGEN) / 100.0 // 09.12: Erza Overload regen bonus
    // Apply the difference between effective and native mana regeneration.
    set r = (GetMpRegenBase(u) * (1.00 + amp) - GetMpRegenNative(u)) * HEAL_AMP_PERIOD
    set mana = GetUnitState(u, UNIT_STATE_MANA)
    if r != 0.00 and mana < GetUnitState(u, UNIT_STATE_MAX_MANA) then
        call SetUnitState(u, UNIT_STATE_MANA, RMaxBJ(0.00, mana + r))
        call GearManaScriptChange(u, mana)
    endif
endfunction

private function HealAmp_Tick takes nothing returns nothing
    local integer i = 0
    loop
        exitwhen i >= 10
        call HealAmp_Apply(Hero[i])
        set i = i + 1
    endloop
    if TestMode then
        call HealAmp_Apply(TestUnit)
        call HealAmp_Apply(TestAllyUnit)
    endif
endfunction

function HealAmp_StartClock takes nothing returns nothing
    call TimerStart(HealAmp_Timer, HEAL_AMP_PERIOD, true, function HealAmp_Tick)
endfunction
// AIsx/AIs2 and their MAIN copies. Isx1 is only valid for these templates.
private function IsAttackSpeedAbility takes integer id returns boolean
    return id == 'AIsx' or id == 'AIs2' or id == 'A006' or id == 'A041' or id == 'A0DC' or id == 'A0I2' /*
        */ or id == 'A111' or id == 'A112' or id == 'A165' or id == 'A199' or id == SamehadaEvolved_AS_ID /*
        */ or id == 'A17E' or id == 'A17F' or id == 'A180' or id == 'A181' /*
        */ or id == 'A182' or id == 'A183' or id == 'A184' or id == 'A185' or id == SinRush_AS_ID
endfunction

function GetAS takes unit c returns real
    local real base = BlzGetUnitAttackCooldown(c, 0)
    local real ias = GetHeroAgi(c, true) * agi_as
    local integer index = 0
    local ability ab
    loop
        set ab = BlzGetUnitAbilityByIndex(c, index)
        exitwhen ab == null
        if IsAttackSpeedAbility(BlzGetAbilityId(ab)) then
            // The native item attack speed templates use their first level.
            set ias = ias + BlzGetAbilityRealLevelField(ab, ABILITY_RLF_ATTACK_SPEED_INCREASE_ISX1, 0)
        endif
        set index = index + 1
    endloop
    set ab = null
    return base / (1.0 + RMaxBJ(-0.8, RMinBJ(4.0, ias)))
endfunction
function GetAttack takes unit c returns real
local real base = BlzGetUnitBaseDamage(c,0)
if GetUnitAbilityLevel(c,'A02J') > 0 then 
set base = base + (25*GetUnitAbilityLevel(c,'A02J')  )
endif
if GetUnitAbilityLevel(c,'A05X') > 0 then 
set base = base + (20*(GetUnitAbilityLevel(c,'A05X')-1)  )
endif
if GetUnitAbilityLevel(c,'A0BX') > 0 then 
set base = base + (20*GetUnitAbilityLevel(c,'A0BX')  )
endif
if GetUnitAbilityLevel(c,'A06N') > 0 then 
set base = base + (20*GetUnitAbilityLevel(c,'A06N')  )
endif
if GetUnitAbilityLevel(c,'A0DX') > 0 then 
set base = base + 200
endif
if GetUnitAbilityLevel(c,'A02P') > 0 then 
set base = base + 100
endif
if GetUnitAbilityLevel(c,'A0HU') > 0 then 
set base = base + 40
endif
if GetUnitAbilityLevel(c,'A0I4') > 0 then 
set base = base + 65
endif
if GetUnitAbilityLevel(c,Kusanagi_Atk_ID) > 0 then
set base = base + 65
endif
if GetUnitAbilityLevel(c,KusanagiGrade_Atk_ID) > 0 then
set base = base + 90
endif
if GetUnitAbilityLevel(c,Samehada_Atk_ID) > 0 then
set base = base + 30
endif
if GetUnitAbilityLevel(c,SamehadaEvolved_Atk_ID) > 0 then
set base = base + 45
endif
if GetUnitAbilityLevel(c,DemonDwellerSword_Atk_ID) > 0 then
set base = base + 30
endif
if GetUnitAbilityLevel(c,Lostvayne_Atk_ID) > 0 then
set base = base + 30
endif
if GetUnitAbilityLevel(c,DarkRepulser_Atk_ID) > 0 then
set base = base + 60
endif

return base 
endfunction
function AddHpRegen takes unit c, real r, boolean b returns nothing
if b == true then 
call BlzSetUnitRealField(c,UNIT_RF_HIT_POINTS_REGENERATION_RATE,BlzGetUnitRealField(c,UNIT_RF_HIT_POINTS_REGENERATION_RATE)+r)
else
call BlzSetUnitRealField(c,UNIT_RF_HIT_POINTS_REGENERATION_RATE,BlzGetUnitRealField(c,UNIT_RF_HIT_POINTS_REGENERATION_RATE)-r)
endif
endfunction
function GetAllStat takes unit c, boolean b returns integer
local integer s1 = GetHeroStr(c,b)
local integer s2 = GetHeroAgi(c,b)
local integer s3 = GetHeroInt(c,b)
local integer result = s1+s2+s3
return result
endfunction
function HasShieldPen takes unit c, unit td returns boolean
return false
endfunction
function AddSpellLevel takes unit c, integer id, integer lvl, boolean b returns nothing
if b == true then 
call SetUnitAbilityLevel(c,id,GetUnitAbilityLevel(c,id)+lvl)
else
call SetUnitAbilityLevel(c,id,GetUnitAbilityLevel(c,id)-lvl)
endif
endfunction


function IsRussianLetter takes string c returns boolean
    local integer i = 0
    local integer len = StringLength(PlayerNameCyrillic)

    if StringLength(c) != 2 then
        return false
    endif

    loop
        exitwhen i + 2 > len
        if SubString(PlayerNameCyrillic, i, i + 2) == c then
            return true
        endif
        set i = i + 2
    endloop

    return false
endfunction

function GetVisualLength takes string s returns integer
    local integer i = 0
    local integer len = StringLength(s)
    local integer visual = 0
    local string c

    loop
        exitwhen i >= len

        // Skip |cAARRGGBB without skipping the colored name itself.
        if i + 10 <= len and SubString(s, i, i + 2) == "|c" then
            set i = i + 10

        // Skip color reset.
        elseif i + 2 <= len and SubString(s, i, i + 2) == "|r" then
            set i = i + 2

        // Treat an existing line break as zero-width control code.
        elseif i + 2 <= len and SubString(s, i, i + 2) == "|n" then
            set i = i + 2

        elseif i + 2 <= len then
            set c = SubString(s, i, i + 2)
            if IsRussianLetter(c) then
                set visual = visual + 1
                set i = i + 2
            else
                set visual = visual + 1
                set i = i + 1
            endif
        else
            set visual = visual + 1
            set i = i + 1
        endif
    endloop

    return visual
endfunction

function SplitName takes string s returns string
    local integer i = 0
    local integer len = StringLength(s)
    local integer visual = 0
    local string c

    if GetVisualLength(s) <= LetterCheck then
        return s
    endif

    loop
        exitwhen i >= len

        if i + 10 <= len and SubString(s, i, i + 2) == "|c" then
            set i = i + 10

        elseif i + 2 <= len and SubString(s, i, i + 2) == "|r" then
            set i = i + 2

        elseif i + 2 <= len and SubString(s, i, i + 2) == "|n" then
            set i = i + 2

        elseif i + 2 <= len then
            set c = SubString(s, i, i + 2)
            if IsRussianLetter(c) then
                set visual = visual + 1
                set i = i + 2
            else
                set visual = visual + 1
                set i = i + 1
            endif
        else
            set visual = visual + 1
            set i = i + 1
        endif

        if visual == LetterCheck and i < len then
            return SubString(s, 0, i) + "|n" + SubString(s, i, len)
        endif
    endloop

    return s
endfunction

function SplitName2 takes string s returns string
    local integer i = 0
    local integer len = StringLength(s)
    local integer visual = 0
    local string c

    if GetVisualLength(s) <= 15 then
        return s
    endif

    loop
        exitwhen i >= len

        if i + 10 <= len and SubString(s, i, i + 2) == "|c" then
            set i = i + 10

        elseif i + 2 <= len and SubString(s, i, i + 2) == "|r" then
            set i = i + 2

        elseif i + 2 <= len and SubString(s, i, i + 2) == "|n" then
            set i = i + 2

        elseif i + 2 <= len then
            set c = SubString(s, i, i + 2)
            if IsRussianLetter(c) then
                set visual = visual + 1
                set i = i + 2
            else
                set visual = visual + 1
                set i = i + 1
            endif
        else
            set visual = visual + 1
            set i = i + 1
        endif

        if visual == 15 and i < len then
            return SubString(s, 0, i) + "|n" + SubString(s, i, len)
        endif
    endloop

    return s
endfunction

function SplitNameCheck takes string s returns boolean
    return GetVisualLength(s) > LetterCheck
endfunction


function AddMpRegen takes unit c, real r, boolean b returns nothing
if b == true then 
call BlzSetUnitRealField(c,UNIT_RF_MANA_REGENERATION,BlzGetUnitRealField(c,UNIT_RF_MANA_REGENERATION)+r)
else
call BlzSetUnitRealField(c,UNIT_RF_MANA_REGENERATION,BlzGetUnitRealField(c,UNIT_RF_MANA_REGENERATION)-r)
endif
endfunction
function GetMainStatValue takes unit c, boolean b returns integer
            local integer value = 0 
            if BlzGetUnitIntegerField(c, UNIT_IF_PRIMARY_ATTRIBUTE) == 1 then
            set value = GetHeroStr(c,b)
            elseif BlzGetUnitIntegerField(c, UNIT_IF_PRIMARY_ATTRIBUTE) == 3 then
            set value = GetHeroAgi(c,b)
            elseif BlzGetUnitIntegerField(c, UNIT_IF_PRIMARY_ATTRIBUTE) == 2 then
            set value = GetHeroInt(c,b)
            endif
            return value 
endfunction
function GetMainStatAgi takes unit c returns boolean
    local boolean b = false
    local integer value = 0
    if BlzGetUnitIntegerField(c, UNIT_IF_PRIMARY_ATTRIBUTE) == 3 then // agi
        set b = true
    endif
    if LoadInteger(hs, GetHandleId(c), SH_RIMURU_EVOL_2) == 1 then
        set b = true
    endif
    return b
endfunction
function GetMainStatStr takes unit c returns boolean
    local boolean b = false
    local integer value = 0
    if BlzGetUnitIntegerField(c, UNIT_IF_PRIMARY_ATTRIBUTE) == 1 then //str
        set b = true
    endif
   return b
endfunction
function GetMainStatInt takes unit c returns boolean
    local boolean b = false
    local integer value = 0
    if BlzGetUnitIntegerField(c, UNIT_IF_PRIMARY_ATTRIBUTE) == 2 then // int
        set b = true
    endif
    return b
endfunction
function OkarunEggCd takes unit c, integer id, real cd returns nothing 
    local real r2 = 0
    local integer check = 0
    if (GetMainStatInt(c) and HasCachedItem(c,'I011')>0) then
             set r2 = r2+(OkarunEggReduceCD/100)
            endif
            if GetMainStatAgi(c) and BlzGetUnitAbilityCooldownRemaining(c,'A0BZ')==0 and HasCachedItem(c,'I024')>0 then 
            set r2 = r2+(PrisonRealmReduceCD/100)
            set check = 1
            endif
            if r2>1 then 
            set r2 = 1
            endif
            if r2>0 then             
             call BlzStartUnitAbilityCooldown(c, id, cd*(1-r2))
             if check == 1 then              
             call BlzStartUnitAbilityCooldown(c, 'A0BZ', PrisonRealmCD )
             endif
             else
             call BlzStartUnitAbilityCooldown(c, id, cd)
            endif
    endfunction
// Held cooldown re-start (Inori W/R, Kenjaku R): Okarun Egg (INT) + reductions banked during the hold (HeldCd_*).
// minCd keeps the button locked while the hold lasts (> the re-start period).
function OkarunEggHoldCd takes unit c, integer id, real cd, real minCd returns nothing
    if GetMainStatInt(c) and HasCachedItem(c, 'I011') > 0 then
        set cd = cd*(1 - OkarunEggReduceCD/100)
    endif
    call BlzStartUnitAbilityCooldown(c, id, HeldCd_Apply(c, id, cd, minCd))
endfunction
     function OkarunEggCdReal takes unit c, real cd returns real
     local real r = cd
     local real r2 = 0
    if (GetMainStatInt(c) and HasCachedItem(c,'I011')>0) then
             set r2 = r2+(OkarunEggReduceCD/100)
            endif
            if GetMainStatAgi(c) and BlzGetUnitAbilityCooldownRemaining(c,'A0BZ')==0 and HasCachedItem(c,'I024')>0 then 
            set r2 = r2+(PrisonRealmReduceCD/100)
            endif
            if r2>1 then 
            set r2 = 1
            endif
            if (GetMainStatInt(c) and HasCachedItem(c,'I011')>0) or (GetMainStatAgi(c) and BlzGetUnitAbilityCooldownRemaining(c,'A0BZ')==0 and HasCachedItem(c,'I024')>0)   then
             set r = cd * (1-r2)
             else
            set r =  cd
            endif
           
            return r
    endfunction
    function RecommenedItems takes player p returns nothing
local integer i =GetPlayerId(p)
local integer i2 =GetPlayerId(p)*35
local integer id = GetUnitTypeId(Hero[i])
 if CaptainMode == true and CapPickPhase < 4  then 
    call PauseUnit(Hero[i],true)
    endif
   

// Clear the old hero's whole queue (up to SHOP_RECOMMENDED_COUNT) before writing the new recommendations.
// 30.11: REC_InitHero appends the Evolved version of every listed item at the end.
loop
    exitwhen i2 >= GetPlayerId(p)*35 + SHOP_RECOMMENDED_COUNT
    set ItemsPage0_ID[i2] = 0
    set i2 = i2 + 1
endloop
set i2 = GetPlayerId(p)*35

if id == Toji_ID then
    set ItemsPage0_ID[i2+0] = 'I00E' // Incursio
    set ItemsPage0_ID[i2+1] = 'I024' // Prison Realm (Active)
    set ItemsPage0_ID[i2+2] = 'I01M' // Nichirin Sword Whip
    set ItemsPage0_ID[i2+3] = 'I04C' // Ashisogi Jizo
    set ItemsPage0_ID[i2+4] = 'I042' // Shiki Knife Evolved
    set ItemsPage0_ID[i2+5] = 'I019' // Earth Power
endif
if id == Natsu_ID  then
    
    set ItemsPage0_ID[i2+0] = 'I01V' // tusk barrel    
    set ItemsPage0_ID[i2+1] = 'I00O' // urahara set
    set ItemsPage0_ID[i2+2] = 'I043' // Cup of Tea Evolved
    set ItemsPage0_ID[i2+3] = 'I00B' // Oken
    set ItemsPage0_ID[i2+4] = 'I024' // prison realm
    set ItemsPage0_ID[i2+5] = 'I03T' // hogyoku
endif
if id == Patriot_ID then
    set ItemsPage0_ID[i2+0] = 'I00O' // Urahara Set
    set ItemsPage0_ID[i2+1] = 'I024' // Prison Realm (Active)
    set ItemsPage0_ID[i2+2] = 'I01M' // Nichirin Sword Whip
    set ItemsPage0_ID[i2+3] = 'I00T' // Raikage Hat
    set ItemsPage0_ID[i2+4] = 'I01Q' // Ryujin Jakka
    set ItemsPage0_ID[i2+5] = 'I019' // Earth Power
endif
if id == Laxus_ID then
    set ItemsPage0_ID[i2+0] = 'I01K' // Frozen Heart
    set ItemsPage0_ID[i2+1] = 'I00O' // Urahara Set
    set ItemsPage0_ID[i2+2] = 'I02J' // Guts Armor
    set ItemsPage0_ID[i2+3] = 'I02L' // Rhitta
    set ItemsPage0_ID[i2+4] = 'I043' // Cup of Tea Evolved
    set ItemsPage0_ID[i2+5] = 'I03T' // Hogyoku
endif
if id == Alucard_ID then
    set ItemsPage0_ID[i2+0] = 'I00O' // Urahara Set
    set ItemsPage0_ID[i2+1] = 'I00T' // Raikage Hat
    set ItemsPage0_ID[i2+2] = 'I019' // Earth Power
    set ItemsPage0_ID[i2+3] = 'I01M' // Nichirin Sword Whip
    set ItemsPage0_ID[i2+4] = 'I01Q' // Ryujin Jakka
    set ItemsPage0_ID[i2+5] = 'I03T' // Hogyoku
endif
if id == Asta_ID then
    set ItemsPage0_ID[i2+0] = 'I00O' // Urahara Set
    set ItemsPage0_ID[i2+1] = 'I00T' // Raikage Hat
    set ItemsPage0_ID[i2+2] = 'I05B' // Ryujin Jakka Evolved
    set ItemsPage0_ID[i2+3] = 'I01M' // Nichirin Sword Whip
    set ItemsPage0_ID[i2+4] = 'I01Q' // Ryujin Jakka
    set ItemsPage0_ID[i2+5] = 'I03T' // Hogyoku
endif
if id == Mahoraga_ID then // 26.11: STR hero, same build as Laxus
    set ItemsPage0_ID[i2+0] = 'I01K' // Frozen Heart
    set ItemsPage0_ID[i2+1] = 'I00O' // Urahara Set
    set ItemsPage0_ID[i2+2] = 'I02J' // Guts Armor
    set ItemsPage0_ID[i2+3] = 'I02L' // Rhitta
    set ItemsPage0_ID[i2+4] = 'I043' // Cup of Tea Evolved
    set ItemsPage0_ID[i2+5] = 'I03T' // Hogyoku
endif
if id == DarkShiki_ID then
    
    
    set ItemsPage0_ID[i2+0] = 'I00O' // urahara set    
    set ItemsPage0_ID[i2+1] = 'I00T' // raikage set
    set ItemsPage0_ID[i2+2] = 'I043' // Cup of Tea Evolved
    set ItemsPage0_ID[i2+3] = 'I010' // Oken
    set ItemsPage0_ID[i2+4] = 'I024' // ryujin jakka
    set ItemsPage0_ID[i2+5] = 'I03T' // hogyoku
endif 
if id == Neuvillette_ID then
    set ItemsPage0_ID[i2+0] = 'I00O' // Urahara Set
    set ItemsPage0_ID[i2+1] = 'I01P' // Sogyo no Kotowari
    set ItemsPage0_ID[i2+2] = 'I023' // Quincy Cross
    set ItemsPage0_ID[i2+3] = 'I04E' // Core Drill
    set ItemsPage0_ID[i2+4] = 'I011' // Okarun Egg
    set ItemsPage0_ID[i2+5] = 'I03T' // Hogyoku
endif
if id == Barragan_ID then
    set ItemsPage0_ID[i2+0] = 'I00O' // Urahara Set
    set ItemsPage0_ID[i2+1] = 'I00H' // Black Heart
    set ItemsPage0_ID[i2+2] = 'I023' // Quincy Cross
    set ItemsPage0_ID[i2+3] = 'I01L' // True Zangetsu
    set ItemsPage0_ID[i2+4] = 'I011' // Okarun Egg
    set ItemsPage0_ID[i2+5] = 'I04E' // Core Drill
endif
if id == Rimuru_ID then
        
  set ItemsPage0_ID[i2+0] = 'I00O' // urahara set
    set ItemsPage0_ID[i2+1] = 'I00H' // kazekage hat
    set ItemsPage0_ID[i2+2] = 'I01B' // cup of tea
    set ItemsPage0_ID[i2+3] = 'I011' // okarun egg
    set ItemsPage0_ID[i2+4] = 'I01L' // kazekage hat
    set ItemsPage0_ID[i2+5] = 'I03T' // hogyoku
endif 
if id == Kyoraku_ID then
        
    set ItemsPage0_ID[i2+0] = 'I00O' // urahara set
    set ItemsPage0_ID[i2+1] = 'I01I' // kansho and bakuya
    set ItemsPage0_ID[i2+2] = 'I024' // kansho and bakuya
    set ItemsPage0_ID[i2+3] = 'I00Y' // fairy tail emblem
    set ItemsPage0_ID[i2+4] = 'I019' // earth power
    set ItemsPage0_ID[i2+5] = 'I03T' // hogyoku
endif 
if id == Kenjaku_ID then
       
    set ItemsPage0_ID[i2+0] = 'I00O' // urahara set
    set ItemsPage0_ID[i2+1] = 'I00H' // nichirin
    set ItemsPage0_ID[i2+2] = 'I011' // okarun egg
    set ItemsPage0_ID[i2+3] = 'I01L' // kazekage hat
    set ItemsPage0_ID[i2+4] = 'I00Y' // kazekage hat
    set ItemsPage0_ID[i2+5] = 'I03T' // hogyoku
endif 
if id == Okarun_ID then
    set ItemsPage0_ID[i2+0] = 'I00O' // Urahara Set
    set ItemsPage0_ID[i2+1] = 'I00H' // Black Heart
    set ItemsPage0_ID[i2+2] = 'I00Y' // Angel's Blessing
    set ItemsPage0_ID[i2+3] = 'I019' // Earth Power
    set ItemsPage0_ID[i2+4] = 'I011' // Okarun Egg
    set ItemsPage0_ID[i2+5] = 'I03T' // Hogyoku
endif
if id == Brandish_ID then
    set ItemsPage0_ID[i2+0] = 'I00O' // Urahara Set
    set ItemsPage0_ID[i2+1] = 'I00H' // Black Heart
    set ItemsPage0_ID[i2+2] = 'I02B' // Dark Holy Grail
    set ItemsPage0_ID[i2+3] = 'I04B' // Shun Shun Rikka
    set ItemsPage0_ID[i2+4] = 'I011' // Okarun Egg
    set ItemsPage0_ID[i2+5] = 'I03T' // Hogyoku
endif
if id == Inori_ID then
    set ItemsPage0_ID[i2+0] = 'I00O' // Urahara Set
    set ItemsPage0_ID[i2+1] = 'I011' // Okarun Egg
    set ItemsPage0_ID[i2+2] = 'I02B' // Dark Holy Grail
    set ItemsPage0_ID[i2+3] = 'I04B' // Shun Shun Rikka
    set ItemsPage0_ID[i2+4] = 'I00B' // Oken
    set ItemsPage0_ID[i2+5] = 'I00Y' // Angel's Blessing
endif
if id == Frieren_ID then
    set ItemsPage0_ID[i2+0] = 'I00O' // Urahara Set
    set ItemsPage0_ID[i2+1] = 'I00W' // Kurikara
    set ItemsPage0_ID[i2+2] = 'I01B' // Itachi Set
    set ItemsPage0_ID[i2+3] = 'I011' // Okarun Egg
    set ItemsPage0_ID[i2+4] = 'I01L' // True Zangetsu
    set ItemsPage0_ID[i2+5] = 'I03T' // Hogyoku
endif
if id == AlterSaber_ID then
    set ItemsPage0_ID[i2+0] = 'I00O' // Urahara Set
    set ItemsPage0_ID[i2+1] = 'I03Y' // Murasame
    set ItemsPage0_ID[i2+2] = 'I055' // Samehada
    set ItemsPage0_ID[i2+3] = 'I03X' // Demon Sword Lostvayne
    set ItemsPage0_ID[i2+4] = 'I051' // Naofumi Shield Evolved
    set ItemsPage0_ID[i2+5] = 'I049' // Chidori Kusanagi
endif
if id == Kirito_ID then
    set ItemsPage0_ID[i2+0] = 'I00O' // Urahara Set
    set ItemsPage0_ID[i2+1] = 'I03Y' // Murasame
    set ItemsPage0_ID[i2+2] = 'I075' // Dark Repulser
    set ItemsPage0_ID[i2+3] = 'I051' // Naofumi Shield Evolved
    set ItemsPage0_ID[i2+4] = 'I049' // Chidori Kusanagi
    set ItemsPage0_ID[i2+5] = 'I042' // Shiki Knife Evolved
endif
if id == Takeshi_ID then
    set ItemsPage0_ID[i2+0] = 'I00O' // Urahara Set
    set ItemsPage0_ID[i2+1] = 'I05A' // Fairy Tail Emblem Evolved
    set ItemsPage0_ID[i2+2] = 'I00T' // Raikage Hat
    set ItemsPage0_ID[i2+3] = 'I024' // Prison Realm (Active)
    set ItemsPage0_ID[i2+4] = 'I043' // Cup of Tea Evolved
    set ItemsPage0_ID[i2+5] = 'I03T' // Hogyoku
endif
if id == Tsuna_ID then
    set ItemsPage0_ID[i2+0] = 'I00O' // urahara set    
    set ItemsPage0_ID[i2+1] = 'I01I' // cup of tea  
    set ItemsPage0_ID[i2+2] = 'I043' // Cup of Tea Evolved
    set ItemsPage0_ID[i2+3] = 'I01L' // true zangetsu
    set ItemsPage0_ID[i2+4] = 'I00W' // true zangetsu
    set ItemsPage0_ID[i2+5] = 'I03T' // hogyoku
endif 
if id == Raiden_ID or id == Starrk_ID then
        
    set ItemsPage0_ID[i2+0] = 'I00E' // urahara set
    set ItemsPage0_ID[i2+1] = 'I024' // true zangetsu
    set ItemsPage0_ID[i2+2] = 'I01I' // cup of tea
    set ItemsPage0_ID[i2+3] = 'I01L' // black clover
    set ItemsPage0_ID[i2+4] = 'I00W' // kurikara
    set ItemsPage0_ID[i2+5] = 'I03T' // hogyoku
endif 
if id == BazzB_ID then
    set ItemsPage0_ID[i2+0] = 'I00E' // Incursio
    set ItemsPage0_ID[i2+1] = 'I05A' // Fairy Tail Emblem Evolved
    set ItemsPage0_ID[i2+2] = 'I01I' // Sword of Dracule Mihawk
    set ItemsPage0_ID[i2+3] = 'I01L' // True Zangetsu
    set ItemsPage0_ID[i2+4] = 'I06E' // Zanka no Tachi
    set ItemsPage0_ID[i2+5] = 'I03T' // Hogyoku
endif
if id == Bambietta_ID then
    set ItemsPage0_ID[i2+0] = 'I00E' // Incursio
    set ItemsPage0_ID[i2+1] = 'I05A' // Fairy Tail Emblem Evolved
    set ItemsPage0_ID[i2+2] = 'I01I' // Sword of Dracule Mihawk
    set ItemsPage0_ID[i2+3] = 'I01L' // True Zangetsu
    set ItemsPage0_ID[i2+4] = 'I042' // Shiki Knife Evolved
    set ItemsPage0_ID[i2+5] = 'I03T' // Hogyoku
endif
if id == Harribel_ID then
    set ItemsPage0_ID[i2+0] = 'I02B' // Dark Holy Grail
    set ItemsPage0_ID[i2+1] = 'I00O' // Urahara Set
    set ItemsPage0_ID[i2+2] = 'I01W' // Lust Sin Evolved
    set ItemsPage0_ID[i2+3] = 'I043' // Cup of Tea Evolved
    set ItemsPage0_ID[i2+4] = 'I01P' // Sogyo no Kotowari
    set ItemsPage0_ID[i2+5] = 'I03T' // Hogyoku
endif

if id == Gojo_ID then
    set ItemsPage0_ID[i2+0] = 'I00O' // Urahara Set
    set ItemsPage0_ID[i2+1] = 'I00H' // Black Heart
    set ItemsPage0_ID[i2+2] = 'I073' // Blood Pact Ring Evolved
    set ItemsPage0_ID[i2+3] = 'I011' // Okarun Egg
    set ItemsPage0_ID[i2+4] = 'I01N' // Hiraishin
    set ItemsPage0_ID[i2+5] = 'I03T' // Hogyoku
endif
if id == Ainz_ID then
    set ItemsPage0_ID[i2+0] = 'I00O' // Urahara Set
    set ItemsPage0_ID[i2+1] = 'I00H' // Black Heart
    set ItemsPage0_ID[i2+2] = 'I01B' // Itachi Set
    set ItemsPage0_ID[i2+3] = 'I011' // Okarun Egg
    set ItemsPage0_ID[i2+4] = 'I01L' // True Zangetsu
    set ItemsPage0_ID[i2+5] = 'I03T' // Hogyoku
endif
if id == Erza_ID then
    set ItemsPage0_ID[i2+0] = 'I00O' // Urahara Set
    set ItemsPage0_ID[i2+1] = 'I01I' // Sword of Dracule Mihawk
    set ItemsPage0_ID[i2+2] = 'I010' // Pochita
    set ItemsPage0_ID[i2+3] = 'I01M' // Nichirin Sword Whip
    set ItemsPage0_ID[i2+4] = 'I019' // Earth Power
    set ItemsPage0_ID[i2+5] = 'I03T' // Hogyoku
endif
if id == Tomioka_ID then
    set ItemsPage0_ID[i2+0] = 'I00O' // Urahara Set
    set ItemsPage0_ID[i2+1] = 'I01I' // Sword of Dracule Mihawk
    set ItemsPage0_ID[i2+2] = 'I043' // Cup of Tea Evolved
    set ItemsPage0_ID[i2+3] = 'I03Y' // Murasame
    set ItemsPage0_ID[i2+4] = 'I019' // Earth Power
    set ItemsPage0_ID[i2+5] = 'I024' // Prison Realm (Active)
endif
if id == Akainu_ID then
    set ItemsPage0_ID[i2+0] = 'I01K' // Frozen Heart
    set ItemsPage0_ID[i2+1] = 'I00O' // Urahara Set
    set ItemsPage0_ID[i2+2] = 'I02J' // Guts Armor
    set ItemsPage0_ID[i2+3] = 'I02L' // Rhitta
    set ItemsPage0_ID[i2+4] = 'I043' // Cup of Tea Evolved
    set ItemsPage0_ID[i2+5] = 'I03T' // Hogyoku
endif
// HERO TRANSFER: Milim / RecommenedItems
if id == Milim_ID then
    set ItemsPage0_ID[i2+0] = 'I00O' // Urahara Set
    set ItemsPage0_ID[i2+1] = 'I024' // Prison Realm (Active)
    set ItemsPage0_ID[i2+2] = 'I043' // Cup of Tea Evolved
    set ItemsPage0_ID[i2+3] = 'I00T' // Raikage Hat
    set ItemsPage0_ID[i2+4] = 'I01Q' // Ryujin Jakka
    set ItemsPage0_ID[i2+5] = 'I03T' // Hogyoku
endif
// HERO TRANSFER: Crocodile / RecommenedItems
if id == Crocodile_ID then
    set ItemsPage0_ID[i2+0] = 'I00O' // Urahara Set
    set ItemsPage0_ID[i2+1] = 'I024' // Prison Realm (Active)
    set ItemsPage0_ID[i2+2] = 'I043' // Cup of Tea Evolved
    set ItemsPage0_ID[i2+3] = 'I019' // Earth Power
    set ItemsPage0_ID[i2+4] = 'I04E' // Core Drill
    set ItemsPage0_ID[i2+5] = 'I03T' // Hogyoku
endif
// HERO TRANSFER: Frostnova / RecommenedItems
if id == Frostnova_ID then
    set ItemsPage0_ID[i2+0] = 'I00O' // Urahara Set
    set ItemsPage0_ID[i2+1] = 'I00H' // Black Heart
    set ItemsPage0_ID[i2+2] = 'I023' // Quincy Cross
    set ItemsPage0_ID[i2+3] = 'I01B' // Itachi Set
    set ItemsPage0_ID[i2+4] = 'I011' // Okarun Egg
    set ItemsPage0_ID[i2+5] = 'I00Y' // Angel's Blessing
endif
// HERO TRANSFER: Altair / RecommenedItems
if id == Altair_ID then
    // 30.11: no True Zangetsu; Evolved versions are appended by REC_InitHero.
    set ItemsPage0_ID[i2+0] = 'I00O' // Urahara Set
    set ItemsPage0_ID[i2+1] = 'I03Y' // Murasame
    set ItemsPage0_ID[i2+2] = 'I00H' // Black Heart
    set ItemsPage0_ID[i2+3] = 'I011' // Okarun Egg
    set ItemsPage0_ID[i2+4] = 'I00T' // Raikage Hat (+% physical damage)
    set ItemsPage0_ID[i2+5] = 'I023' // Quincy Cross
endif
// HERO TRANSFER: Nahida / RecommenedItems
if id == Nahida_ID then
    // 30.11: evolved items replace their base in the same slot (base + Pakkun +5).
    set ItemsPage0_ID[i2+0] = 'I00O' // Urahara Set
    set ItemsPage0_ID[i2+1] = 'I01Q' // Ryujin Jakka
    set ItemsPage0_ID[i2+2] = 'I00H' // Black Heart
    set ItemsPage0_ID[i2+3] = 'I082' // Irminsul Branch
    set ItemsPage0_ID[i2+4] = 'I05B' // Ryujin Jakka Evolved
    set ItemsPage0_ID[i2+5] = 'I079' // Urahara Set Evolved
    set ItemsPage0_ID[i2+6] = 'I07F' // Deepwood Memories
    set ItemsPage0_ID[i2+7] = 'I087' // Itachi Set Evolved
    set ItemsPage0_ID[i2+8] = 'I080' // Flower of Paradise Lost (Deepwood Memories upgrade)
endif
// HERO TRANSFER: Ricardo / RecommenedItems
if id == Ricardo_ID then
    set ItemsPage0_ID[i2+0] = 'I01K' // Frozen Heart
    set ItemsPage0_ID[i2+1] = 'I00O' // Urahara Set
    set ItemsPage0_ID[i2+2] = 'I02J' // Guts Armor
    set ItemsPage0_ID[i2+3] = 'I02L' // Rhitta
    set ItemsPage0_ID[i2+4] = 'I043' // Cup of Tea Evolved
    set ItemsPage0_ID[i2+5] = 'I03T' // Hogyoku
endif
// HERO TRANSFER: Chen / RecommenedItems
if id == Chen_ID then
    set ItemsPage0_ID[i2+0] = 'I00O' // Urahara Set
    set ItemsPage0_ID[i2+1] = 'I01I' // Sword of Dracule Mihawk
    set ItemsPage0_ID[i2+2] = 'I00M' // Cup of Tea
    set ItemsPage0_ID[i2+3] = 'I01M' // Nichirin Sword Whip
    set ItemsPage0_ID[i2+4] = 'I00T' // Raikage Hat
    set ItemsPage0_ID[i2+5] = 'I019' // Earth Power
endif
set ItemsFrameCurrentPage_ID[i] = 0
set ItemsCraftPlayerDebug_ID[i] = -1

// A new recommendation list always starts a new sequential autobuy queue.
set AutoBuyRecommendedIndex[i] = 0
set AutoBuyRecommendedUnitId[i] = GetHandleId(Hero[i])
set AutoBuyRecommendedDone[i] = false

endfunction

    
function GetPlayerColorString takes player p returns string
    local integer id = GetPlayerId(p)
    if id == 0 then
        return "|c00FF0303" // Р С™РЎР‚Р В°РЎРѓР Р…РЎвЂ№Р в„–
    elseif id == 1 then
        return "|c000042FF" // Р РЋР С‘Р Р…Р С‘Р в„–
    elseif id == 2 then
        return "|c001CE6B9" // Р вЂР С‘РЎР‚РЎР‹Р В·Р С•Р Р†РЎвЂ№Р в„–
    elseif id == 3 then
        return "|c0054007F" // Р В¤Р С‘Р С•Р В»Р ВµРЎвЂљР С•Р Р†РЎвЂ№Р в„–
    elseif id == 4 then
        return "|c00FFFC01" // Р вЂ“Р ВµР В»РЎвЂљРЎвЂ№Р в„–
    elseif id == 5 then
        return "|c00FF8401" // Р С›РЎР‚Р В°Р Р…Р В¶Р ВµР Р†РЎвЂ№Р в„–
    elseif id == 6 then
        return "|c0020C000" // Р вЂ”Р ВµР В»Р ВµР Р…РЎвЂ№Р в„–
    elseif id == 7 then
        return "|c00E55BB0" // Р В Р С•Р В·Р С•Р Р†РЎвЂ№Р в„–
    elseif id == 8 then
        return "|c00959697" // Р РЋР ВµРЎР‚РЎвЂ№Р в„–
    elseif id == 9 then
        return "|c007EBFF1" // Р РЋР Р†Р ВµРЎвЂљР В»Р С•-РЎРѓР С‘Р Р…Р С‘Р в„–
    elseif id == 10 then
        return "|c00106246" // Р СћР ВµР СР Р…Р С•-Р В·Р ВµР В»Р ВµР Р…РЎвЂ№Р в„–
    elseif id == 11 then
        return "|c004E2A04" // Р С™Р С•РЎР‚Р С‘РЎвЂЎР Р…Р ВµР Р†РЎвЂ№Р в„–
    endif
    return "|c00FFFFFF" // Р Т‘Р ВµРЎвЂћР С•Р В»РЎвЂљ Р В±Р ВµР В»РЎвЂ№Р в„–
endfunction
    
    function FrameEnable takes framehandle f,boolean b returns nothing
    call BlzFrameSetEnable(f,b)
    call BlzFrameSetVisible(f,b)
    endfunction
     
    function CheckAllow1 takes unit c returns boolean
        local integer i = GetUnitTypeId(c)
        return true//return i == Zaraki_ID or i == Barragan_ID or i == Kyoraku_ID or i == Kirito_ID or i == Harribel_ID or i == Starrk_ID or i == Brandish_ID or i == Askin_ID or i == DarkShiki_ID or i == Erza_ID or i == Ulquiorra_ID or i == AsNodt_ID or i == Alucard_ID or i == BazzB_ID or i == Tomioka_ID or i == Grimmjow_ID
    endfunction
    function CheckAllow2 takes unit c returns boolean
        local integer i = GetUnitTypeId(c)
        return i == Raiden_ID or i == Natsu_ID or i == Tomioka_ID  or i == Kenjaku_ID 
    endfunction
    function MissHp takes unit c, real r returns real
        return (((1 - (GetUnitState(c, UNIT_STATE_LIFE) / GetUnitState(c, UNIT_STATE_MAX_LIFE))) * r) * GetUnitState(c, UNIT_STATE_MAX_LIFE))
    endfunction

    function SetHpCurrent takes unit c, real r returns nothing
    if IsUnitType(c, UNIT_TYPE_DEAD) then // a dead hero must stay at 0 HP (heals, lifesteal)
        return
    endif
    if r > 0.0 then
        if GearPrisonBlocksHealing(c) then
            return
        endif
        set r = r * DendroRestorationFactor(c)
    endif
    call SetUnitState(c, UNIT_STATE_LIFE, GetUnitState(c, UNIT_STATE_LIFE) + r)
endfunction
globals
    // Damage numbers (moved from DmgSys.j; kind 0 phys red, 1 magic blue, 2 pure gold): hits on one target from one player of one kind merge into a
    // single text tag per window (DoT ticks and multi-hits were one tag per hit).
    constant real DMG_TEXT_WINDOW = 0.10
    constant integer DMG_TEXT_SLOTS = 64
    hashtable DmgTextIndex = InitHashtable()
    timer DmgTextTimer = CreateTimer()
    integer DmgTextCount = 0
    integer array DmgTextHid
    integer array DmgTextKey
    integer array DmgTextSource
    integer array DmgTextTarget
    integer array DmgTextKind
    integer array DmgTextAmount
    real array DmgTextX
    real array DmgTextY
    real array DmgTextAngle
endglobals

// Synced timer callback: creation stays synced, only visibility is local
// (source and target owners, like the heal numbers).
function DmgTextFlush takes nothing returns nothing
    local integer i = 0
    local integer localId = GetPlayerId(GetLocalPlayer())
    local texttag t
    local real a
    loop
        exitwhen i >= DmgTextCount
        call RemoveSavedInteger(DmgTextIndex, DmgTextHid[i], DmgTextKey[i])
        set t = CreateTextTag()
        set a = DmgTextAngle[i]
        if DmgTextKind[i] == 1 then
            call SetTextTagPos(t, DmgTextX[i] + 185.0 * Cos(a + 315.0 * bj_DEGTORAD), DmgTextY[i] - 185.0 * Sin(a + 315.0 * bj_DEGTORAD), 160)
            call SetTextTagText(t, I2S(DmgTextAmount[i]), 0.01825)
            call SetTextTagColor(t, 47, 99, 255, 255)
        elseif DmgTextKind[i] == 2 then // чистый урон: золотой
            call SetTextTagPos(t, DmgTextX[i] - 60.0, DmgTextY[i] + 185.0, 160)
            call SetTextTagText(t, I2S(DmgTextAmount[i]), 0.01825)
            call SetTextTagColor(t, 255, 200, 40, 255)
        else
            call SetTextTagPos(t, DmgTextX[i] + 185.0 * Cos(a + 45.0 * bj_DEGTORAD), DmgTextY[i] + 185.0 * Sin(a + 45.0 * bj_DEGTORAD), 160)
            call SetTextTagText(t, I2S(DmgTextAmount[i]), 0.01725)
            call SetTextTagColor(t, 255, 0, 0, 255)
        endif
        call SetTextTagLifespan(t, 0.9)
        call SetTextTagFadepoint(t, 0.45)
        call SetTextTagPermanent(t, false)
        call SetTextTagVelocity(t, 0, 0.1)
        call SetTextTagVisibility(t, localId == DmgTextTarget[i] or (localId == DmgTextSource[i] and IsVisibleToPlayer(DmgTextX[i], DmgTextY[i], GetLocalPlayer())))
        set i = i + 1
    endloop
    set DmgTextCount = 0
    set t = null
endfunction

// Per hit: one hashtable read (+ one write for a new slot), no handles or strings.
function DmgTextAdd takes unit c, unit td, integer sourcePid, integer targetPid, integer kind, integer amount returns nothing
    local integer hid = GetHandleId(td)
    local integer key = sourcePid * 3 + kind
    local integer slot = LoadInteger(DmgTextIndex, hid, key) - 1
    if slot < 0 then
        if DmgTextCount >= DMG_TEXT_SLOTS then
            call DmgTextFlush()
        endif
        set slot = DmgTextCount
        set DmgTextCount = DmgTextCount + 1
        call SaveInteger(DmgTextIndex, hid, key, slot + 1)
        set DmgTextHid[slot] = hid
        set DmgTextKey[slot] = key
        set DmgTextSource[slot] = sourcePid
        set DmgTextTarget[slot] = targetPid
        set DmgTextKind[slot] = kind
        set DmgTextAmount[slot] = 0
        set DmgTextAngle[slot] = GAngle(c, td)
        if slot == 0 then
            call TimerStart(DmgTextTimer, DMG_TEXT_WINDOW, false, function DmgTextFlush)
        endif
    endif
    set DmgTextAmount[slot] = DmgTextAmount[slot] + amount
    set DmgTextX[slot] = GetUnitX(td)
    set DmgTextY[slot] = GetUnitY(td)
endfunction
// Чистый урон: снимает HP мимо DmgSys/резистов (как EnvironmentHpLoss), цифра золотая.
function puredmg takes unit c, unit td, real dmg returns nothing
    local real before
    local integer amount
    if td == null or dmg <= 0.0 or GetWidgetLife(td) <= 0.405 then
        return
    endif
    set before = GetWidgetLife(td)
    call SetHpCurrent(td, -dmg)
    set amount = R2I(before - GetWidgetLife(td))
    call DamageMark_Add(td, before - GetWidgetLife(td)) // Return by Death counts pure damage too
    if ShowDmgTestText and amount > 0 then
        if c == null then
            set c = td
        endif
        call DmgTextAdd(c, td, GetPlayerId(GetOwningPlayer(c)), GetPlayerId(GetOwningPlayer(td)), 2, amount)
    endif
endfunction
    
    function DebugUnit takes unit c returns nothing
        if GetUnitAbilityLevel(c, 'Avul') == 0 then
            call UnitAddAbility(c, 'Avul')
        endif
        if IsUnitPaused(c) == false then
            call PauseUnit(c, true)
        endif
    endfunction
    
    function DebugUnit2 takes unit c returns nothing
        if IsUnitPaused(c) == false then
            call PauseUnit(c, true)
        endif
    endfunction
    function EffVision2 takes effect e, unit c returns nothing
        local integer k = 0
        loop
            exitwhen k == bj_MAX_PLAYER_SLOTS
            if IsUnitVisible(c, Player(k)) and IsPlayerAlly(Player(k),GetOwningPlayer(c)) then
                if GetLocalPlayer() == Player(k) then
                    call BlzSetSpecialEffectAlpha(e, 255)
                endif
            else
                if GetLocalPlayer() == Player(k) then
                    call BlzSetSpecialEffectAlpha(e, 0)
                endif
            endif
            set k = k + 1
        endloop
    endfunction
      
    function IsUnitDebuffed1 takes unit c returns boolean
        return GetUnitAbilityLevel(c, 'BUsp') > 0 or GetUnitAbilityLevel(c, 'BUsl') > 0 or GetUnitAbilityLevel(c, 'Bust') > 0 or GetUnitAbilityLevel(c, 'BPSE') > 0
    endfunction
   
    function SpellBoolCaster takes unit c returns boolean
        return GetWidgetLife(c) > 0.405 and GetUnitAbilityLevel(c, KenjakuF2_Prison_Abi_ID) == 0
    endfunction
    function SpellBool takes unit c returns boolean // enemy unit check before damage
        return GetWidgetLife(c) > 0.405 and GetUnitAbilityLevel(c, 'Avul') == 0 and GetUnitAbilityLevel(c, KenjakuF2_Prison_Abi_ID) == 0
    endfunction

    function Init takes nothing returns nothing
        local integer i = 0
        call WUI_OnReady(function WOS_MiniBuild)
        call WOS_ProbeStart() // 22.11: диагностика десинков, выключить в релизе (WOS_DESYNC_PROBE_ENABLED)
        call HealAmp_StartClock()
        loop
            exitwhen i == 10
            set DummyPlayer[i] = CreateUnit( Player( i ), 'h0C9', GetRectCenterX( gg_rct_Caster ), GetRectCenterY( gg_rct_Caster ), 0 )
            call UnitAddAbility(DummyPlayer[i], 'A1OA')
            call UnitAddAbility(DummyPlayer[i], 'A1OT')
            call UnitAddAbility(DummyPlayer[i], 'A1OB')
            call UnitAddAbility(DummyPlayer[i], 'A1P1')
            call UnitAddAbility(DummyPlayer[i], 'A01V')
            call UnitAddAbility(DummyPlayer[i], 'A1QY')
            set DummyPlayer2[i] = CreateUnit( Player( i ), 'h0C9', GetRectCenterX( gg_rct_Caster ), GetRectCenterY( gg_rct_Caster ), 0 )
            //set DummyPlayer2[i] = CreateUnit( Player( PLAYER_NEUTRAL_PASSIVE ), 'e003', GetRectCenterX( gg_rct_Caster ), GetRectCenterY( gg_rct_Caster ), 0 )
            set i = i + 1
        endloop
    endfunction
    
    function decorcheck1 takes destructable d returns boolean
        local integer i = GetDestructableTypeId(d)
        return i == 'B012' or i == 'B013' or i == 'B014' or i == 'B015' or i == 'B016' or i == 'B017' or i == 'B018' or i == 'B019' or i == 'B01A' or i == 'B01B' or i == 'B01C' or i == 'B01D' or i == 'B01E' or i == 'B024' or i == 'B025' or i == 'B026' or i == 'B027' or i == 'B028' or i == 'B029' or i == 'B030'
    endfunction
    function decordustcheck takes destructable d returns boolean
        local integer i = GetDestructableTypeId(d)
        return i == 'B001' or i == 'B002' or i == 'B00G' or i == 'B00H' or i == 'B00P' or i == 'B000' or i == 'B007' or i == 'B009' or i == 'B00F' or i == 'B00U' or i == 'B00V' or i == 'B00W' or i == 'B00X'
    endfunction
    function decorcheck takes destructable d returns boolean
        local boolean b = false
        local integer i = GetDestructableTypeId(d)
        if decorcheck1(d)  or i == 'B00H' or i == 'B00I' or i == 'B00J' or i == 'B006' or i == 'B00C' or i == 'B007' or i == 'B00B' or i == 'B004' or i == 'B010' or i == 'B00C' then
            set b = true
        endif
        return b
    endfunction    
    // Round reset: untouched decor is skipped (restoring every alive object replayed
    // its birth animation map-wide in one frame); only destroyed decor plays birth.
    function decordrevive takes nothing returns nothing
        local destructable d = GetEnumDestructable()
        local real life = GetDestructableLife(d)
        local real maxLife = GetDestructableMaxLife(d)
        if life < maxLife then
            call DestructableRestoreLife(d, maxLife, life <= 0.405)
        endif
        set d = null
    endfunction
    function GetPlayerTakenPhys takes player p returns real 
    local integer id = GetPlayerId(p)
    local real dmg1 = PlayerDamageTakenMag[id]+1
    local real dmg2 = PlayerDamageTakenPhys[id]+1
    local real dmg = dmg1+dmg2
    local real result = (dmg2/dmg)*100    
    return result
    endfunction
    function GetPlayerTakenMag takes player p returns real 
    local integer id = GetPlayerId(p)
    local real dmg1 = PlayerDamageTakenMag[id]+1
    local real dmg2 = PlayerDamageTakenPhys[id]+1
    local real dmg = dmg1+dmg2
    local real result = (dmg1/dmg)*100    
    return result
    endfunction
    function GroupDmg takes unit c, real x,real y,real aoe,real dmg  returns nothing
    local group g = CreateGroup()
    local unit u 
    local integer damageSource = GearDamageNextSource
    set GearDamageNextSource = 0
    call GroupEnumUnitsInRange( g , x , y , aoe , NoDecor_Cond)
                                loop
                                    set u = FirstOfGroup( g )
                                    exitwhen u == null 
                                    if SpellBool( u ) and IsUnitEnemy( u , GetOwningPlayer( c )) then
                                    call DamageSource(damageSource)
                                    call NextDmg(c, u, dmg,0,0.12)
                                    endif
                                    call GroupRemoveUnit( g , u )
                                endloop
                                call DestroyGroup(g)
                                set u = null
                                set g = null
    endfunction
    
    
globals
    private hashtable ItemPriceCache = InitHashtable()
endglobals

    function GetItemValue takes integer i returns integer
    local item a
    local integer g1 = GetPlayerState(Player(bj_PLAYER_NEUTRAL_EXTRA), PLAYER_STATE_RESOURCE_GOLD)
    local integer g2 = 0
    if i != 0 then
        if not HaveSavedInteger(ItemPriceCache, i, 0) then
            set a = UnitAddItemByIdSwapped(i, pricesell)
            call UnitDropItemTarget(pricesell, a, priceshop)
            set g2 = GetPlayerState(Player(bj_PLAYER_NEUTRAL_EXTRA), PLAYER_STATE_RESOURCE_GOLD) - g1
            call SaveInteger(ItemPriceCache, i, 0, g2)
            call SetPlayerState(Player(bj_PLAYER_NEUTRAL_EXTRA), PLAYER_STATE_RESOURCE_GOLD, GetPlayerState(Player(bj_PLAYER_NEUTRAL_EXTRA), PLAYER_STATE_RESOURCE_GOLD) - g2)
        else
            set g2 = LoadInteger(ItemPriceCache, i, 0)
        endif
    endif
    set a = null
    return R2I(g2)
endfunction     
    function IsItemInInventory4 takes unit u, integer it1 returns integer
        local integer i = 0
        local item ti
        local integer count = 0
        local integer count2 = 0
        local integer gold = 0
        loop
            exitwhen i > 5
            set ti = UnitItemInSlot(u, i)
            if GetItemTypeId(ti) == it1  then
                set count = count + 1
                if count > 1 then
                    if count2 == 0 then
                        call DisplayTimedTextToPlayer(GetOwningPlayer(u), 0, 0, 3, "|c00F20000You can't own more than one item of the same type!|r")
                        set count2 = count2 + 1
                    endif
                    set gold = GetItemValue(GetItemTypeId(ti))
                    call AddGold(GetOwningPlayer(u),R2I(gold*0.75),true)
                    call UnitRemoveItem(u, ti)
                    call RemoveItem(ti)
                    set count = count - 1
                endif
            endif
            set i = i + 1
        endloop
        set ti = null
        return count
    endfunction    
    function AutoSellConflictingItem takes unit u, item extra returns nothing
        call AddGold(GetOwningPlayer(u), GetItemValue(GetItemTypeId(extra)), true)
        call UnitRemoveItem(u, extra)
        call RemoveItem(extra)
    endfunction

      function IsItemInInventory42 takes unit u, integer it1, integer it2, integer it3 returns integer
        local integer i = 0
        local item ti
        local integer count = 0
        local integer count2 = 0
        loop
            exitwhen i > 5
            set ti = UnitItemInSlot(u, i)
            if GetItemTypeId(ti) == it1 or GetItemTypeId(ti) == it2 or GetItemTypeId(ti) == it3 then
                set count = count + 1
                if count > 1 then
                    if count2 == 0 then
                        call DisplayTimedTextToPlayer(GetOwningPlayer(u), 0, 0, 3, "|c00F20000You can't own more than one item of the same type!|r")
                        set count2 = count2 + 1
                    endif
                    call AutoSellConflictingItem(u, ti)
                    set count = count - 1
                endif
            endif
            set i = i + 1
        endloop
        set ti = null
        return count
        endfunction
    globals
        private group ArmamentHakiCleanseGroup = CreateGroup()
        private timer ArmamentHakiCleanseTimer = CreateTimer()
    endglobals
    // Armament Haki (both items, 06.12): 4 sec buff B057 = debuff immunity + DebuffClear every tick.
    // Ticks left are in hs (SH_ARMAMENT_HAKI_CLEANSE); 08.12: spent in pauses too (fixed 4 sec). A dispelled B057 is put back on the next tick (cannot be removed).
    private function ArmamentHaki_GiveBuff takes unit c returns nothing
        local unit d = CreateUnit(GetOwningPlayer(c),'h0C9',GetRectCenterX(gg_rct_Caster),GetRectCenterY(gg_rct_Caster),0)
        call UnitAddAbility(d,ArmamentHaki_BuffAbi_ID)
        call IssueTargetOrder(d,"innerfire",c)
        call MyRemoveUnit(d,0.5)
        set d = null
    endfunction
    private function ArmamentHaki_CleanseLoop takes nothing returns nothing
        local group g = CreateGroup()
        local unit u
        local integer h
        local integer left
        call GroupAddGroup(ArmamentHakiCleanseGroup, g)
        loop
            set u = FirstOfGroup(g)
            exitwhen u == null
            call GroupRemoveUnit(g, u)
            set h = GetHandleId(u)
            set left = LoadInteger(hs, h, SH_ARMAMENT_HAKI_CLEANSE)
            set left = left - 1 // 08.12: always 4 sec, pauses no longer extend the buff
            if left <= 0 or GetWidgetLife(u) < 0.405 or IsUnitType(u, UNIT_TYPE_DEAD) then
                call RemoveSavedInteger(hs, h, SH_ARMAMENT_HAKI_CLEANSE)
                call RemoveSavedInteger(hs, h, SH_ARMAMENT_HAKI_IMMUNE)
                call UnitRemoveAbility(u, ArmamentHaki_Buff_ID)
                call GroupRemoveUnit(ArmamentHakiCleanseGroup, u)
            else
                call SaveInteger(hs, h, SH_ARMAMENT_HAKI_CLEANSE, left)
                call SaveInteger(hs, h, SH_ARMAMENT_HAKI_IMMUNE, 1)
                call DebuffClear(u)
                // Dispelled: back on (the dummy needs a moment, so not more often than every 0.30 sec).
                if GetUnitAbilityLevel(u, ArmamentHaki_Buff_ID) == 0 and IntegerCdKey(u, SH_ARMAMENT_HAKI_REBUFF, 0.30) then
                    call ArmamentHaki_GiveBuff(u)
                endif
            endif
        endloop
        if FirstOfGroup(ArmamentHakiCleanseGroup) != null then
            call TimerStart(ArmamentHakiCleanseTimer, ArmamentHaki_CleanseTick, false, function ArmamentHaki_CleanseLoop)
        endif
        call DestroyGroup(g)
        set g = null
    endfunction
    // Registers only: DebuffClear runs from the timer (first tick at 0 sec), never on this call path.
    function ArmamentHaki_Cleanse takes unit c, real time returns nothing
        local boolean idle = FirstOfGroup(ArmamentHakiCleanseGroup) == null
        call SaveInteger(hs, GetHandleId(c), SH_ARMAMENT_HAKI_IMMUNE, 1)
        call SaveInteger(hs, GetHandleId(c), SH_ARMAMENT_HAKI_CLEANSE, IMaxBJ(LoadInteger(hs, GetHandleId(c), SH_ARMAMENT_HAKI_CLEANSE), R2I(time / ArmamentHaki_CleanseTick + 0.5) + 1))
        call GroupAddUnit(ArmamentHakiCleanseGroup, c)
        call IntegerCdKey(c, SH_ARMAMENT_HAKI_REBUFF, 0.30) // the dummy below is already on its way
        call ArmamentHaki_GiveBuff(c)
        call DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\Human\\Defend\\DefendCaster.mdl",c,"origin"))
        if idle then
            call TimerStart(ArmamentHakiCleanseTimer, 0.0, false, function ArmamentHaki_CleanseLoop)
        endif
    endfunction
    function DebuffImmune_Start takes unit c, integer level returns integer
local integer k = level 
local real cd = 0
local unit d
if GearCCProtected(c) then
    return 0
endif
if LoadInteger(hs,GetHandleId(c),SH_ERZA_G2_ACTIVE) >0 and LoadInteger(hs,GetHandleId(c),SH_ERZA_G2_TYPE) == 1 then
        set k = 0
        endif
        if GetUnitAbilityLevel(c,'B00J')> 0 then 
        set k = 0
        endif
        if GetUnitAbilityLevel(c,'A0E0')> 0 then 
        set k = 0
        endif
        if GetUnitAbilityLevel(c,'A0E1')> 0 then 
        set k = 0
        endif
        if GetUnitAbilityLevel(c,'B005')> 0 then 
        set k = 0
        endif
        if LoadInteger(hs,GetHandleId(c),SH_NAOFUMI_SHIELD) == 1 then 
        set k = 0
        endif
if GetUnitTypeId(c) == Rimuru_ID then 
if LoadInteger(hs,GetHandleId(c),SH_RIMURU_EVOL_1) == 1 or LoadInteger(hs,GetHandleId(c),SH_RIMURU_EVOL_2) == 1 then
if IntegerCdKey(c, SH_ICD_RIMURU_F_CD,OkarunEggCdReal(c,RimuruF2_CD)) then
if LoadInteger(hs,GetHandleId(c),SH_RIMURU_EVOL_2) == 1   then
call MyFrame(c,OkarunEggCdReal(c,RimuruF2_CD),"BTNHero_Rimuru3_F",false,0)
else
call MyFrame(c,OkarunEggCdReal(c,RimuruF2_CD),"BTNHero_Rimuru_F",false,0)
endif
if GetRandomInt(1,2) == 1 then 
call MakeSound("war3mapimported\\Hero_Rimuru_F")
else
call MakeSound("war3mapimported\\Hero_Rimuru_F2")
endif
set k = 0
endif
else
if BlzGetUnitAbilityCooldownRemaining(c,RimuruF_ID) == 0 then 
set k = 0
if GetRandomInt(1,2) == 1 then 
call MakeSound("war3mapimported\\Hero_Rimuru_F")
else
call MakeSound("war3mapimported\\Hero_Rimuru_F2")
endif
call PassiveCD_Start(c, RimuruF_ID, RimuruF_CD)
endif
endif
endif
if LoadInteger(hs,GetHandleId(c),SH_DEBUFF_IMMUNE) == 1 then 
set k = 0
endif
if k > 0 then
    if LoadInteger(hs,GetHandleId(c),SH_ARMAMENT_HAKI_IMMUNE) == 1 then
        set k = 0
    elseif HasCachedItem(c,ArmamentHakiEvolved_ID) > 0 and BlzGetUnitAbilityCooldownRemaining(c,ArmamentHakiEvolved_CD_ID) == 0 then
        set k = 0
        call BlzStartUnitAbilityCooldown(c,ArmamentHakiEvolved_CD_ID,ArmamentHakiEvolved_CD)
        call ArmamentHaki_Cleanse(c, ArmamentHaki_ImmuneTime) // 4 sec buff, see ArmamentHaki_CleanseLoop
    elseif HasCachedItem(c,ArmamentHaki_ID) > 0 and BlzGetUnitAbilityCooldownRemaining(c,ArmamentHaki_CD_ID) == 0 then
        set k = 0
        call BlzStartUnitAbilityCooldown(c,ArmamentHaki_CD_ID,ArmamentHaki_CD)
        // 10.12: the base Haki only cancels this one debuff; the 4 sec cleanse
        // buff is Evolved-only (the two items were identical).
    endif
endif
return k 
endfunction






































     function BuffUnit01 takes unit c, unit u, integer id,string s, integer level returns real
        local integer i
        local unit d
        local real duration
        // Enemy debuff: Armament Haki / debuff immunity blocks it (returns 0 duration)
        if c != null and c != u and IsUnitEnemy(u, GetOwningPlayer(c)) then
            if DebuffImmune_Start(u, 1) == 0 then
                return 0.0
            endif
        endif
        set i = GetPlayerId(GetOwningPlayer(u))
        set d = CreateUnit( Player( i ), 'h0C9', GetRectCenterX( gg_rct_Caster ), GetRectCenterY( gg_rct_Caster ), 0 )
            call UnitAddAbility(d, id)
            call SetUnitAbilityLevel(d, id, level)
            if IsUnitType(u, UNIT_TYPE_HERO) then
                set duration = BlzGetAbilityRealLevelField(BlzGetUnitAbility(d, id), ABILITY_RLF_DURATION_HERO, level - 1)
            else
                set duration = BlzGetAbilityRealLevelField(BlzGetUnitAbility(d, id), ABILITY_RLF_DURATION_NORMAL, level - 1)
            endif
            call SetUnitFacing(d, GAngle(d, u) * bj_RADTODEG)


            call IssueTargetOrder(d, s, u)
      call MyRemoveUnit(d,0.2)
      set d = null
        return duration
    endfunction
    function BuffUnit02 takes unit c, unit u, integer id,integer s, integer level returns nothing
        local integer i = GetPlayerId(GetOwningPlayer(u))
        local unit d = CreateUnit( Player( i ), 'h0C9', GetRectCenterX( gg_rct_Caster ), GetRectCenterY( gg_rct_Caster ), 0 )
            call UnitAddAbility(d, id)
            call SetUnitAbilityLevel(d, id, level)
            call SetUnitFacing(d, GAngle(d, u) * bj_RADTODEG)


            call IssueTargetOrderById(d, s, u)
      call MyRemoveUnit(d,0.2)
      set d = null
    endfunction
    function SilenceUnit takes unit c, unit u, real time returns nothing // min 0.5 , max 5.0 sec
        local integer i = GetPlayerId(GetOwningPlayer(u))
        local integer level
        if time > 0 then 
        set level= R2I(time / 0.5)
        if u != null and GetWidgetLife(u)>5 then
        if DummyPlayer[i] == null or GetWidgetLife(DummyPlayer[i]) < 1 then
            set DummyPlayer[i] = CreateUnit( Player( i ), 'h0C9', GetRectCenterX( gg_rct_Caster ), GetRectCenterY( gg_rct_Caster ), 0 )
            call UnitAddAbility(DummyPlayer[i], 'A01V')
        endif
        
        if level < 1 then
            set level = 1
        elseif level > 10 then
            set level = 10
        endif
        if HasCachedItem(u,'I020') >0 and BlzGetUnitAbilityCooldownRemaining(u,'A09U')==0 then // IntegerCd(u,"witch sin cd",25) then
        set level = 0        
        call DebuffClear(u)        
        call UnitAddAbility(u,'A0E1')
        call MyRemoveAbility(u,DefItem_ImmuneTime,'A0E1',1)
        call SetHpCurrent2(u,u,Jewel_HpRestore + GetUnitState(u,UNIT_STATE_MAX_LIFE)*Jewel_HpRestorePercent/100.0)
        call BlzStartUnitAbilityCooldown(u,'A09U',18)
        call MyRemoveEff(AddSpecialEffectTarget("war3mapImported\\wos_[tx]_sishu_d.mdl",u,"origin"),5)
        endif
        if GetUnitAbilityLevel(u,'B00J')>0 then  // inori R immune
        set level = 0
        endif
        set level = DebuffImmune_Start(u,level)  
        if LoadInteger(hs,GetHandleId(u),SH_ERZA_G2_ACTIVE) >0 and LoadInteger(hs,GetHandleId(u),SH_ERZA_G2_TYPE) == 1 then
        set level = 0
        endif
        if LoadInteger(hs,GetHandleId(u),SH_NAOFUMI_SHIELD) == 1 then 
        set level = 0
        endif
        if level > 0 and GetUnitAbilityLevel(u, ShunShunRikka_Buff_ID) > 0 then // Shun Shun Rikka aura
            set level = level - R2I(ShunShunRikka_CcReduce / 0.5 + 0.5)
        endif
        if level > 0 then
            if GetUnitAbilityLevel(DummyPlayer[i], 'A01V') == 0 then
                call UnitAddAbility(DummyPlayer[i], 'A01V')
            endif
            
            call SetUnitAbilityLevel(DummyPlayer[i], 'A01V', level)
            call SetUnitFacing(DummyPlayer[i], GAngle(DummyPlayer[i], u) * bj_RADTODEG)
            call DBar_Issue(DummyPlayer[i], u, 'A01V', level, DBAR_SILENCE, "drunkenhaze")
        endif
        endif
        endif
    endfunction
    function DecreaseArmorUnit takes unit c, unit u, integer level returns nothing // min 0.1 , max 3.0 sec
        local integer i = GetPlayerId(GetOwningPlayer(u))
        if DummyPlayer[i] == null or GetWidgetLife(DummyPlayer[i]) < 1 then
            set DummyPlayer[i] = CreateUnit( Player( i ), 'h0C9', GetRectCenterX( gg_rct_Caster ), GetRectCenterY( gg_rct_Caster ), 0 )
            call UnitAddAbility(DummyPlayer[i], 'A01H')
        endif
        if level < 1 then
            set level = 1
        elseif level > 30 then
            set level = 30
        endif
        if level > 0 then
            if GetUnitAbilityLevel(DummyPlayer[i], 'A01H') == 0 then
                call UnitAddAbility(DummyPlayer[i], 'A01H')
            endif
            call SetUnitAbilityLevel(DummyPlayer[i], 'A01H', level)
            call SetUnitFacing(DummyPlayer[i], GAngle(DummyPlayer[i], u) * bj_RADTODEG)
            call IssueTargetOrder(DummyPlayer[i], "faeriefire", u)
        endif
    endfunction
    function StunUnit takes unit c, unit u, real time returns nothing // min 0.1 , max 3.0 sec
        local integer i = GetPlayerId(GetOwningPlayer(u))
        local integer level = R2I(time * 10 )
        static if LIBRARY_ChenSpells then
            if GetUnitTypeId(u) == Chen_ID and GetHeroLevel(u) >= Chen_UpgradeLevel and LoadReal(ChenTable, GetHandleId(u), 6) > TimerGetElapsed(HealRegenClock) then
                return
            endif
        endif
        if u != null and GetWidgetLife(u)>5 then
        if DummyPlayer[i] == null or GetWidgetLife(DummyPlayer[i]) < 1 then
            set DummyPlayer[i] = CreateUnit( Player( i ), 'h0C9', GetRectCenterX( gg_rct_Caster ), GetRectCenterY( gg_rct_Caster ), 0 )
            call UnitAddAbility(DummyPlayer[i], 'A1OA')
        endif
      
        if level > 30 then
            set level = 30
        endif
        set level = DebuffImmune_Start(u,level)  
        if GetUnitAbilityLevel(u,'B00J')>0 then  // inori R immune
        set level = 0
        endif
        if LoadInteger(hs,GetHandleId(u),SH_NAOFUMI_SHIELD) == 1 then 
        set level = 0
        endif
        if LoadInteger(hs,GetHandleId(u),SH_ERZA_G2_ACTIVE) >0 and LoadInteger(hs,GetHandleId(u),SH_ERZA_G2_TYPE) == 1 then
        set level = 0
        endif
        if HasCachedItem(u,'I00L') >0 and BlzGetUnitAbilityCooldownRemaining(u,'A01D')==0 then // IntegerCd(u,"witch sin cd",25) then
        set level = 0
        call DebuffClear(u)
        call UnitAddAbility(u,'A0E0')
        call MyRemoveAbility(u,DefItem_ImmuneTime,'A0E0',1)
        
        call UnitAddAbility(u,'A019')
        call MyRemoveAbility(u,5,'A019',1)
        call BuffUnit01(u,u,'A01E',"innerfire",1)
        //call BlzSetItemBooleanField(UnitItemInSlot(u,IsItemInInventory3(u,'I00L')),ITEM_BF_ACTIVELY_USED,true)
        call BlzStartUnitAbilityCooldown(u,'A01D',25)
        //call BlzSetItemBooleanField(UnitItemInSlot(u,IsItemInInventory3(u,'I00L')),ITEM_BF_ACTIVELY_USED,false)
        call MyRemoveEff(AddSpecialEffectTarget("war3mapImported\\wos_[tx]_sishu_d.mdl",u,"origin"),5)
        endif
        if GetUnitTypeId(u) == Erza_ID and GetHeroLevel(u)>=12 then 
        if GetHeroLevel(u)>=35 then
        set level= level - 3
        elseif GetHeroLevel(u)>=24 then
        set level= level - 2
        else
        set level= level - 1
        endif
        endif
        if level > 0 and GetUnitAbilityLevel(u, ShunShunRikka_Buff_ID) > 0 then // Shun Shun Rikka aura
            set level = level - R2I(ShunShunRikka_StunReduce * 10 + 0.5)
        endif
        if level > 0 then
            if GetUnitAbilityLevel(DummyPlayer[i], 'A1OA') == 0 then
                call UnitAddAbility(DummyPlayer[i], 'A1OA')
            endif
            call SetUnitAbilityLevel(DummyPlayer[i], 'A1OA', level)
            call SetUnitFacing(DummyPlayer[i], GAngle(DummyPlayer[i], u) * bj_RADTODEG)
            call DBar_Issue(DummyPlayer[i], u, 'A1OA', level, DBAR_STUN, "thunderbolt")
        endif
        endif
    endfunction
    function DoomUnit takes unit c, unit u, real time returns nothing
        local integer i = GetPlayerId(GetOwningPlayer(u))
        local integer level = R2I(time / 0.5)
        if u != null and GetWidgetLife(u)>5 then
        
        if DummyPlayer[i] == null or GetWidgetLife(DummyPlayer[i]) < 1 then
            set DummyPlayer[i] = CreateUnit( Player( i ), 'h0C9', GetRectCenterX( gg_rct_Caster ), GetRectCenterY( gg_rct_Caster ), 0 )
            call UnitAddAbility(DummyPlayer[i], 'A1QY')
        endif
        if level < 1 then
            set level = 1
        elseif level > 30 then
            set level = 30
        endif
        set level = DebuffImmune_Start(u,level)  
        if level > 0 then
            if GetUnitAbilityLevel(DummyPlayer[i], 'A1QY') == 0 then
                call UnitAddAbility(DummyPlayer[i], 'A1QY')
            endif
            call SetUnitAbilityLevel(DummyPlayer[i], 'A1QY', level)
            call SetUnitFacing(DummyPlayer[i], GAngle(DummyPlayer[i], u) * bj_RADTODEG)


            call IssueTargetOrder(DummyPlayer[i], "doom", u)
        endif
        endif
    endfunction
    function RootUnit takes unit c, unit u, real time returns nothing // 0.25s increments, plus a dedicated 0.4s rank
        local integer i = GetPlayerId(GetOwningPlayer(u))
        local integer level = R2I(time / 0.25)
        local boolean shortRoot = RAbsBJ(time - 0.4) < 0.001
        if u != null and GetWidgetLife(u)>5 then
        if DummyPlayer[i] == null or GetWidgetLife(DummyPlayer[i]) < 1 then
            set DummyPlayer[i] = CreateUnit( Player( i ), 'h0C9', GetRectCenterX( gg_rct_Caster ), GetRectCenterY( gg_rct_Caster ), 0 )
            call UnitAddAbility(DummyPlayer[i], 'APPP')
        endif
        
        if level > 30 then
            set level = 30
        endif
        set level = DebuffImmune_Start(u,level)  
        if GetUnitAbilityLevel(u,'B00J')>0 then  // inori R immune
        set level = 0
        endif
        if HasCachedItem(u,'I020') >0 and BlzGetUnitAbilityCooldownRemaining(u,'A09U')==0 then // IntegerCd(u,"witch sin cd",25) then
        set level = 0        
        call DebuffClear(u)        
        call UnitAddAbility(u,'A0E1')
        call MyRemoveAbility(u,DefItem_ImmuneTime,'A0E1',1)
        call SetHpCurrent2(u,u,Jewel_HpRestore + GetUnitState(u,UNIT_STATE_MAX_LIFE)*Jewel_HpRestorePercent/100.0)
        call BlzStartUnitAbilityCooldown(u,'A09U',18)
        call MyRemoveEff(AddSpecialEffectTarget("war3mapImported\\wos_[tx]_sishu_d.mdl",u,"origin"),5)
        endif
        if LoadInteger(hs,GetHandleId(u),SH_ERZA_G2_ACTIVE) >0 and LoadInteger(hs,GetHandleId(u),SH_ERZA_G2_TYPE) == 1 then
        set level = 0
        endif
        if LoadInteger(hs,GetHandleId(u),SH_NAOFUMI_SHIELD) == 1 then 
        set level = 0
        endif
        if level > 0 and GetUnitAbilityLevel(u, ShunShunRikka_Buff_ID) > 0 then // Shun Shun Rikka aura
            set level = level - R2I(ShunShunRikka_CcReduce / 0.25 + 0.5)
        endif
        if level > 0 then
            if GetUnitAbilityLevel(DummyPlayer[i], 'APPP') == 0 then
                call UnitAddAbility(DummyPlayer[i], 'APPP')
            endif
            if shortRoot then
                set level = 31
            endif
            call SetUnitAbilityLevel(DummyPlayer[i], 'APPP', level)
            call SetUnitFacing(DummyPlayer[i], GAngle(DummyPlayer[i], u) * bj_RADTODEG)


            call DBar_Issue(DummyPlayer[i], u, 'APPP', level, DBAR_ROOT, "entanglingroots")
        endif
        endif
    endfunction
    // Percent: 5 to 95 in steps of 5 (19 tiers)
// Duration: 1, 2, 3, 4 seconds (4 options)
// Level mapping: level = (percentTier - 1) * 4 + durationIndex
//   percentTier  = (slowPercent / 5)        -> 1..19
//   durationIndex = duration                -> 1..4
// Example: 5% for 1s = level 1, 5% for 4s = level 4, 10% for 1s = level 5 ...

function GetSlowAbilityLevel takes integer slowPercent, integer duration returns integer
    local integer percentTier = slowPercent / 5       // e.g. 5->1, 10->2, 50->10
    local integer durationIndex = duration            // 1, 2, 3, or 4
    return (percentTier - 1) * 4 + durationIndex
endfunction

function SlowUnit takes unit c, unit u, integer percent, integer time returns nothing
    // percent: 5 to 95 in multiples of 5 (5, 10, 15 ... 95)
    // time:    1, 2, 3, or 4 seconds
    local integer i = GetPlayerId(GetOwningPlayer(u))
    local integer level

    // Frozen Heart aura: weaker slow, same duration.
    if u != null and GetUnitAbilityLevel(u, FrozenHeart_Buff_ID) > 0 then
        set percent = percent - FrozenHeart_SlowResist
        if percent < 5 then
            return
        endif
    endif
    set level = GetSlowAbilityLevel(percent, time)

    if u != null and GetWidgetLife(u)>5 then
        if DummyPlayer[i] == null or GetWidgetLife(DummyPlayer[i]) < 1 then
        set DummyPlayer[i] = CreateUnit( Player( i ), 'h0C9', GetRectCenterX( gg_rct_Caster ), GetRectCenterY( gg_rct_Caster ), 0 )
        call UnitAddAbility(DummyPlayer[i], 'A1OT')
    endif

    
    if level < 1 then
        set level = 1
    elseif level > 76 then
        set level = 76
    endif

    set level = DebuffImmune_Start(u, level)

    if GetUnitAbilityLevel(u, 'B00J') > 0 then  // inori R immune
        set level = 0
    endif
    if LoadInteger(hs, GetHandleId(u), SH_ERZA_G2_ACTIVE) > 0 and LoadInteger(hs, GetHandleId(u), SH_ERZA_G2_TYPE) == 1 then
        set level = 0
    endif
    if LoadInteger(hs, GetHandleId(u), SH_NAOFUMI_SHIELD) == 1 then
        set level = 0
    endif

    if level > 0 then
        if GetUnitAbilityLevel(DummyPlayer[i], 'A1OT') == 0 then
            call UnitAddAbility(DummyPlayer[i], 'A1OT')
        endif
        call SetUnitAbilityLevel(DummyPlayer[i], 'A1OT', level)
        call SetUnitFacing(DummyPlayer[i], GAngle(DummyPlayer[i], u) * bj_RADTODEG)


        call IssueTargetOrder(DummyPlayer[i], "slow", u)
    endif
    endif
endfunction
    function CurseUnit takes unit c, unit u, integer level returns nothing
        local integer i = GetPlayerId(GetOwningPlayer(u))
        if u != null and GetWidgetLife(u)>5 then
        if DummyPlayer[i] == null or GetWidgetLife(DummyPlayer[i]) < 1 then
            set DummyPlayer[i] = CreateUnit( Player( i ), 'h0C9', GetRectCenterX( gg_rct_Caster ), GetRectCenterY( gg_rct_Caster ), 0 )
            call UnitAddAbility(DummyPlayer[i], 'A1OB')
        endif
        set level = DebuffImmune_Start(u, level)
      
        if level > 0 then
            if GetUnitAbilityLevel(DummyPlayer[i], 'A1OB') == 0 then
                call UnitAddAbility(DummyPlayer[i], 'A1OB')
            endif
            call SetUnitAbilityLevel(DummyPlayer[i], 'A1OB', level)
            call SetUnitFacing(DummyPlayer[i], GAngle(DummyPlayer[i], u) * bj_RADTODEG)


            call IssueTargetOrder(DummyPlayer[i], "curse", u)
        endif
        endif
    endfunction
    function CurseUnit2 takes unit c, unit u, integer level returns nothing
        local integer i = GetPlayerId(GetOwningPlayer(u))
        if u != null and GetWidgetLife(u)>5 then
        if DummyPlayer3[i] == null or GetWidgetLife(DummyPlayer3[i]) < 1 then
            set DummyPlayer3[i] = CreateUnit( Player( i ), 'h0C9', GetRectCenterX( gg_rct_Caster ), GetRectCenterY( gg_rct_Caster ), 0 )
            call UnitAddAbility(DummyPlayer3[i], 'A07L')
        endif
       set level = DebuffImmune_Start(u, level)
        if level > 0 then
            if GetUnitAbilityLevel(DummyPlayer3[i], 'A07L') == 0 then
                call UnitAddAbility(DummyPlayer3[i], 'A07L')
            endif
            call SetUnitAbilityLevel(DummyPlayer3[i], 'A07L', level)
            call SetUnitFacing(DummyPlayer3[i], GAngle(DummyPlayer3[i], u) * bj_RADTODEG)


            call IssueTargetOrder(DummyPlayer3[i], "curse", u)
        endif
        endif
    endfunction
    function CurseUnitHellBlaze takes unit c, unit u, integer level returns nothing
        local integer i = GetPlayerId(GetOwningPlayer(u))
        if DummyDebuff1[i] == null or GetWidgetLife(DummyDebuff1[i]) < 1 then
            set DummyDebuff1[i] = CreateUnit( Player( i ), 'h0C9', GetRectCenterX( gg_rct_Caster ), GetRectCenterY( gg_rct_Caster ), 0 )
            call UnitAddAbility(DummyDebuff1[i], 'A0E6')
        endif
        set level = DebuffImmune_Start(u, level)
        if level > 0 then
            if GetUnitAbilityLevel(DummyDebuff1[i], 'A0E6') == 0 then
                call UnitAddAbility(DummyDebuff1[i], 'A0E6')
            endif
            call SetUnitAbilityLevel(DummyDebuff1[i], 'A0E6', level)
            call SetUnitFacing(DummyDebuff1[i], GAngle(DummyDebuff1[i], u) * bj_RADTODEG)


            call IssueTargetOrder(DummyDebuff1[i], "curse", u)
        endif
    endfunction
    // Hell Blaze, полные стаки (бафф B02F): -1.35% макс. маны каждую секунду, пока висит бафф (любой юнит).
    globals
        real HellBlaze_ManaBurnPercent = 1.35
        private timer HellBlazeBurn_Timer = CreateTimer()
        private unit array HellBlazeBurn_Unit
        private integer HellBlazeBurn_Count = 0
        private integer SH_HELLBLAZE_BURN = StringHash("hellblaze burn")
    endglobals

    private function HellBlazeBurn_Tick takes nothing returns nothing
        local integer i = 0
        local unit u
        loop
            exitwhen i >= HellBlazeBurn_Count
            set u = HellBlazeBurn_Unit[i]
            if GetUnitTypeId(u) != 0 and GetWidgetLife(u) > 0.405 and GetUnitAbilityLevel(u, 'B02F') > 0 then
                call SetMpCurrent(u, -GetUnitState(u, UNIT_STATE_MAX_MANA) * HellBlaze_ManaBurnPercent / 100.0)
                set i = i + 1
            else
                call SaveInteger(hs, GetHandleId(u), SH_HELLBLAZE_BURN, 0)
                set HellBlazeBurn_Count = HellBlazeBurn_Count - 1
                set HellBlazeBurn_Unit[i] = HellBlazeBurn_Unit[HellBlazeBurn_Count]
                set HellBlazeBurn_Unit[HellBlazeBurn_Count] = null
            endif
        endloop
        if HellBlazeBurn_Count == 0 then
            call PauseTimer(HellBlazeBurn_Timer)
        endif
        set u = null
    endfunction

    function HellBlazeBurn_Add takes unit u returns nothing
        if u == null or LoadInteger(hs, GetHandleId(u), SH_HELLBLAZE_BURN) == 1 then
            return
        endif
        call SaveInteger(hs, GetHandleId(u), SH_HELLBLAZE_BURN, 1)
        set HellBlazeBurn_Unit[HellBlazeBurn_Count] = u
        set HellBlazeBurn_Count = HellBlazeBurn_Count + 1
        if HellBlazeBurn_Count == 1 then
            call TimerStart(HellBlazeBurn_Timer, 1.00, true, function HellBlazeBurn_Tick)
        endif
    endfunction

    function BuffUnit1 takes unit c, unit u, integer level returns nothing
        local integer i = GetPlayerId(GetOwningPlayer(u))
        if DummyPlayer[i] == null or GetWidgetLife(DummyPlayer[i]) < 1 then
            set DummyPlayer[i] = CreateUnit( Player( i ), 'h0C9', GetRectCenterX( gg_rct_Caster ), GetRectCenterY( gg_rct_Caster ), 0 )
            call UnitAddAbility(DummyPlayer[i], 'A1P1')
        endif
        if level > 0 then
            if GetUnitAbilityLevel(DummyPlayer[i], 'A1P1') == 0 then
                call UnitAddAbility(DummyPlayer[i], 'A1P1')
            endif
            call SetUnitAbilityLevel(DummyPlayer[i], 'A1P1', level)
            call SetUnitFacing(DummyPlayer[i], GAngle(DummyPlayer[i], u) * bj_RADTODEG)


            call IssueTargetOrder(DummyPlayer[i], "innerfire", u)
        endif
    endfunction
    private function BlackClover_BuffId takes integer stacks returns integer
        if stacks == BlackClover_MaxStacks then
            return 'B00U'
        endif
        return 'B00M' + stacks - 1 // B00M through B00Q are the first five ranks.
    endfunction

    private function BlackClover_GetStacks takes unit u returns integer
        local integer stacks = BlackClover_MaxStacks
        loop
            exitwhen stacks == 0 or GetUnitAbilityLevel(u, BlackClover_BuffId(stacks)) > 0
            set stacks = stacks - 1
        endloop
        return stacks
    endfunction

    function BlackClover_AddDamage takes unit u, real dmg returns nothing
        local integer h = GetHandleId(u)
        local real total = LoadReal(hs, h, SH_BLACKCLOVER_DMG) + dmg
        local integer gained = R2I(total / BlackClover_StackDamage)
        local integer pid
        local integer currentStacks
        local unit dummy
        call SaveReal(hs, h, SH_BLACKCLOVER_DMG, total - I2R(gained) * BlackClover_StackDamage)
        if gained == 0 then
            return
        endif

        set currentStacks = BlackClover_GetStacks(u)
        set pid = GetPlayerId(GetOwningPlayer(u))
        set dummy = BlackClover_Dummy[pid]
        if dummy == null or GetWidgetLife(dummy) < 1 then
            set dummy = CreateUnit(Player(pid), 'h0C9', GetRectCenterX(gg_rct_Caster), GetRectCenterY(gg_rct_Caster), 0)
            set BlackClover_Dummy[pid] = dummy
            call UnitAddAbility(dummy, 'A07D')
        endif
        if currentStacks > 0 then
            call UnitRemoveAbility(u, BlackClover_BuffId(currentStacks))
        endif
        call SetUnitAbilityLevel(dummy, 'A07D', IMinBJ(BlackClover_MaxStacks, currentStacks + gained))
        call SetUnitFacing(dummy, GAngle(dummy, u) * bj_RADTODEG)
        call IssueTargetOrder(dummy, "innerfire", u)
        set dummy = null
    endfunction

function BlinkEff takes unit c returns nothing
call DestroyEffect(EffectSpawn("war3mapImported\\wos_Mdx_Effect_MirrorImage_Black.mdx", GetUnitX(c), GetUnitY(c), GetUnitFacing(c), 1, 1.8, GetUnitFlyHeight(c)))
endfunction
function BlinkEff2 takes unit c returns nothing
call DestroyEffect(EffectSpawnColor("war3mapImported\\wos_blackblink.mdx", GetUnitX(c), GetUnitY(c), GetUnitFacing(c)+90, 3, 1, GetUnitFlyHeight(c), 0, 0, 0, 125))
endfunction
private function Sign takes real px, real py, real ax, real ay, real bx, real by returns real
    return (px - bx)*(ay - by) - (ax - bx)*(py - by)
endfunction
private function PointInTriangle takes real px, real py, real ax, real ay, real bx, real by, real cx, real cy returns boolean
    local real s1 = Sign(px, py, ax, ay, bx, by)
    local real s2 = Sign(px, py, bx, by, cx, cy)
    local real s3 = Sign(px, py, cx, cy, ax, ay)
    return (s1 >= 0 and s2 >= 0 and s3 >= 0) or (s1 <= 0 and s2 <= 0 and s3 <= 0)
endfunction
function PlayerMsg takes string s, real r returns nothing
local integer i = 0
loop
exitwhen i == 10 
call DisplayTimedTextToPlayer(Player(i),0,0,r,s)
set i = i + 1
endloop
endfunction
function DamageTriangle takes unit c, real ax, real ay, real bx, real by, real cx, real cy, real dmg, integer dmgtype  returns nothing
    local group g = CreateGroup()
    local unit u
    local real minx = RMinBJ(ax, RMinBJ(bx, cx))
    local real maxx = RMaxBJ(ax, RMaxBJ(bx, cx))
    local real miny = RMinBJ(ay, RMinBJ(by, cy))
    local real maxy = RMaxBJ(ay, RMaxBJ(by, cy))
    local integer damageSource = GearDamageNextSource
    set GearDamageNextSource = 0
    set REC = Rect(minx, miny, maxx, maxy)
    call GroupEnumUnitsInRect(g, REC,  NoDecor_Cond)
    loop
        set u = FirstOfGroup(g)
        exitwhen u == null
        call GroupRemoveUnit(g, u)
        if SpellBool(u) and PointInTriangle(GetUnitX(u), GetUnitY(u), ax, ay, bx, by, cx, cy) and IsUnitEnemy(u,GetOwningPlayer(c)) then
        if dmgtype == 1 then 
        call DamageSource(damageSource)
        call dmgmag(c,u,dmg)
        elseif dmgtype == 0 then 
        call DamageSource(damageSource)
        call dmgphys(c,u,dmg)
        elseif dmgtype == 2 then 
        call DamageSource(damageSource)
        call dmgatk(c,u,dmg)
        elseif dmgtype == 3 then 
        call DamageSource(damageSource)
        call dmgmag(c,u,dmg)
        call SlowUnit(c,u,KenjakuE_SlowPercent,KenjakuE_SlowTime)
        endif
        endif
    endloop
    call DestroyGroup(g)
endfunction

 function AstaG_MagRes takes unit c returns real
   local integer i = GetHeroLevel(c)
   local real r = AstaG_MagRes6
   if i >=35 then 
   set r = AstaG_MagRes35
   elseif i >= 25 then 
   set r = AstaG_MagRes25
   elseif i >=12 then 
   set r = AstaG_MagRes12
   endif
   set r = 1-(r/100)
   return r
   endfunction
//=====================================================DMG SYSY====================================================================

// Полные щиты GearSystems отделены от обычных сопротивлений. typedmg всегда
// передаётся в общую функцию; сейчас эти четыре щита принимают все типы урона,
// как и в исходной логике. Для щита с ограничением достаточно заменить ALL.
function ApplyGearSystemFullShields takes unit c, unit td, real dmg, real triggerDmg, integer typedmg, boolean test returns real
    local player targetOwner = null
    local integer ownerHid = 0
    local integer itemSlot = -1
    local effect e = null

    if test then
        return dmg
    endif

    set targetOwner = GetOwningPlayer(td)
    set ownerHid = GetHandleId(targetOwner)

    // Tomioka F: все типы урона.
    if LoadInteger(hs, ownerHid, KEY_TOMIOKA_F_INVUL) == 1 then
        set dmg = ApplyFullDamageShield(c, td, dmg, triggerDmg, typedmg, DAMAGE_SHIELD_TYPE_ALL)
        call SaveInteger(hs, GetHandleId(td), KEY_TOMIOKA_F_DMG_ACT, 1)
    endif
   if LoadInteger(hs, ownerHid, KEY_INVUL) == 1 then
    set dmg = ApplyFullDamageShield(c, td, dmg, triggerDmg, typedmg, DAMAGE_SHIELD_TYPE_ALL)
endif

if LoadInteger(hs, ownerHid, KEY_SHIELD) == 1 then
    set dmg = ApplyFullDamageShield(c, td, dmg, triggerDmg, typedmg, DAMAGE_SHIELD_TYPE_ALL)
endif

    // B02G: все типы урона.
    if GetUnitAbilityLevel(td, 'B02G') > 0 then
        set dmg = ApplyFullDamageShield(c, td, dmg, triggerDmg, typedmg, DAMAGE_SHIELD_TYPE_ALL)
    endif

    // Turbo Neko: все типы урона.
    if GetUnitAbilityLevel(td, TurboNeko_Invul_ID) > 0 then
        set dmg = ApplyFullDamageShield(c, td, dmg, triggerDmg, typedmg, DAMAGE_SHIELD_TYPE_ALL)
    endif

    // Cup of Tea: все типы урона. Может работать одновременно с Tsuna G.
    set itemSlot = IsItemInInventory3(td, 'I00M')
    if itemSlot >= 0 /*
    */ and BlzGetUnitAbilityCooldownRemaining(td, 'A01W') == 0.0 /*
    */ and dmg >= GetItemCharges(UnitItemInSlot(td, itemSlot)) then
        set dmg = ApplyFullDamageShield(c, td, dmg, triggerDmg, typedmg, DAMAGE_SHIELD_TYPE_ALL)
        call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_teaeff.mdl", td, "chest"))
        call BlzStartUnitAbilityCooldown(td, 'A01W', CupOfTea_CD)
        call UnitRemoveAbility(td, 'A07Q')
        call MyRemoveAbility(td, CupOfTea_CD, 'A07Q', 0)
    endif
    set itemSlot = IsItemInInventory3(td, 'I043')
    if itemSlot >= 0 /*
    */ and BlzGetUnitAbilityCooldownRemaining(td, 'A01W') == 0.0 /*
    */ and dmg >= GetItemCharges(UnitItemInSlot(td, itemSlot)) then
        set dmg = ApplyFullDamageShield(c, td, dmg, triggerDmg, typedmg, DAMAGE_SHIELD_TYPE_ALL)
        call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_teaeff.mdl", td, "chest"))
        call BlzStartUnitAbilityCooldown(td, 'A01W', CupOfTeaEvolved_CD)
        call UnitRemoveAbility(td, 'A07Q')
        call MyRemoveAbility(td, CupOfTea_CD, 'A07Q', 0)
        call UnitAddAbility(td,'A0HZ')
        call MakeSound("war3mapimported\\Item_CupofTeaEvolved")
        set e = EffectSpawnColor("war3mapimported\\wos_effect pieces2.mdl", GetUnitX(td), GetUnitY(td), GetUnitFacing(td), 0, 0.01, 455, 255, 255, 255, 0)
                        call AnimDummyEff(e, 0.25, 0.65)
                        call ScaleEffDummy2(e, 0.35, 0.35, 0.01, 3.5)
                        call ColorEffDummy4(e, 0.35, 255, 255, 255, 0.2)
                        call ColorEffDummy3(e, 0.55, 255, 255, 255, 0.35)
                        set e = null
         call BlinkEff(td)
          call BlinkEff2(td)
        call PosUnit(td,GetUnitX(td)-375*Cos(GetUnitFacing(c)*bj_DEGTORAD),GetUnitY(td)-375*Sin(GetUnitFacing(c)*bj_DEGTORAD))
        call MyRemoveAbility(td, 1.5, 'A0HZ', 1)
        
    endif

    set targetOwner = null
    set e = null
    return dmg
endfunction

private function HeroChannelDamageFactor takes unit c returns real
    static if LIBRARY_CrocodileSpells then
        if GetUnitTypeId(c) == Crocodile_ID and LoadBoolean(hs, GetHandleId(c), SH_CROCODILE_T_CHANNEL) and GetWidgetLife(c) > 0.405 and not IsUnitIllusion(c) then
            if GetHeroLevel(c) >= CrocodileT_DamageReductionHeroLevel then
                return 1.0 - CrocodileT_DamageReduction35
            endif
            return 1.0 - CrocodileT_DamageReduction
        endif
    endif
    return 1.0
endfunction

function InvertedSpear_IsActive takes unit u returns boolean
    return LoadReal(hs, GetHandleId(u), SH_INVERTED_SPEAR_END) > TimerGetElapsed(HealRegenClock)
endfunction



// Mera Mera Evolved: amount shield absorbs final damage after resistances and full shields.
function MeraShield_Absorb takes unit source, unit td, real dmg returns real
    local integer hid = GetHandleId(td)
    local real remaining = LoadReal(hs, hid, SH_MERA_SHIELD)
    local real factor
    local real absorbed
    local real pierced = 0.0
    if remaining <= 0.0 then
        return dmg
    endif
    call SinRush_OnShieldHit(source, td, dmg)
    if WrathSinIsActive(source) then
        return dmg
    endif
    // Envy Sin active: this part of the hit bypasses the shield.
    if source != null and GetUnitAbilityLevel(source, EnvySin_Buff_ID) > 0 then
        set pierced = dmg * EnvySin_ActivePierce / 100.0
        set dmg = dmg - pierced
    endif
    set factor = SinShieldDamageFactor(source)
    set absorbed = RMinBJ(remaining, dmg * factor)
    call SaveReal(hs, hid, SH_MERA_SHIELD, remaining - absorbed)
    return pierced + RMaxBJ(0.0, dmg - absorbed / factor)
endfunction

    function DendroItems_MagicVulnerability takes unit target returns real
        if DendroItems_DeepwoodActive(target) then
            // 08.12: Deepwood Memories 15% -> 10%; Flower of Paradise Lost stays 15%
            if LoadInteger(hs, GetHandleId(target), SH_DEEPWOOD_FLOWER) == 1 then
                return 0.15
            endif
            return 0.10
        endif
        return 0.00
    endfunction

    function DreamsOfWisdom_Stacks takes unit hero returns integer
        local integer hid = GetHandleId(hero)
        if LoadReal(hs, hid, SH_DREAMS_END) > TimerGetElapsed(HealRegenClock) then
            return LoadInteger(hs, hid, SH_DREAMS_STACKS)
        endif
        return 0
    endfunction

    function DreamsOfWisdom_UpdateCharges takes unit hero, integer stacks returns nothing
        local integer slot = IsItemInInventory3(hero, DreamsOfWisdom_ID)
        if slot >= 0 then
            call SetItemCharges(UnitItemInSlot(hero, slot), stacks)
        endif
    endfunction

    function DendroItems_ResistanceFactor takes unit hero returns real
        return 1.00 - I2R(DreamsOfWisdom_Stacks(hero)) * 0.04
    endfunction

// 22.11: "+N physical resistance" of items (AId2 armor A016 +10, A0I6 +20, A02H +5) is a
// straight percentage like item magic resistance; DamageBlock takes it out of the armor formula.
function GetItemPhysResPoints takes unit u returns real
    local integer slot = 0
    local integer id
    local real points = 0.0
    loop
        exitwhen slot >= 6
        set id = GetItemTypeId(UnitItemInSlot(u, slot))
        if id == 'I00X' then // Emperor's Blue Armor
            set points = points + BlueEmperor_PhysRes
        elseif id == 'I02N' then // Susanoo Shield (26.11: own armor ability)
            set points = points + Susanoo_PhysRes
        elseif id == 'I00I' or id == 'I02Q' then // Midnight Cloak, Adamantine Armor
            set points = points + 10.0
        elseif id == 'I00U' or id == 'I03V' or id == 'I045' then // Hokage Hat (+Evolved), Avalon Evolved
            set points = points + 5.0
        endif
        set slot = slot + 1
    endloop
    return points
endfunction

// ===== 09.12 Chase: dash to a target (see WOS_CHASE_* globals) =====
function GearChaseNow takes nothing returns real
    if WOS_ChaseClock == null then
        set WOS_ChaseClock = CreateTimer()
        call TimerStart(WOS_ChaseClock, 1000000.0, false, null)
    endif
    return TimerGetElapsed(WOS_ChaseClock)
endfunction

function GearChaseActive takes unit u returns boolean
    return WOS_ChaseClock != null and LoadReal(hs, GetHandleId(u), SH_WOS_CHASE_UNTIL) > TimerGetElapsed(WOS_ChaseClock)
endfunction

// Call when the dash spell starts. The state ends at GearChaseEnd or after WOS_CHASE_MAX_TIME.
function GearChaseBegin takes unit c returns nothing
    if c == null then
        return
    endif
    call SaveReal(hs, GetHandleId(c), SH_WOS_CHASE_UNTIL, GearChaseNow() + WOS_CHASE_MAX_TIME)
    call BuffUnit01(c, c, WOS_ChaseBuffAbi_ID, "innerfire", 1)
endfunction

// Call when the dash spell ends (hit or miss). Safe to call twice.
function GearChaseEnd takes unit c returns nothing
    if c == null then
        return
    endif
    call SaveReal(hs, GetHandleId(c), SH_WOS_CHASE_UNTIL, 0.0)
    call UnitRemoveAbility(c, WOS_ChaseBuff_ID)
endfunction

// Dash time limit: the old limit, or enough time to cover start distance + WOS_CHASE_SLACK.
// startDelay = cast time before the dash moves; move = distance per 0.03 s tick.
function GearChaseTime takes unit c, unit td, real baseTime, real startDelay, real move returns real
    if c == null or td == null or move <= 0.0 then
        return baseTime
    endif
    return RMaxBJ(baseTime, startDelay + (SR2(c, td) + WOS_CHASE_SLACK) / move * 0.03)
endfunction

// The dash ran out of time without reaching its target: return WOS_CHASE_REFUND_CD % of the
// full cooldown and the whole mana cost of abilityId.
function GearChaseWhiff takes unit c, integer abilityId returns nothing
    local integer lvl
    local real full
    local real left
    local real mana
    local real before
    if c == null or GetWidgetLife(c) <= 0.405 or abilityId == 0 then
        return
    endif
    set lvl = GetUnitAbilityLevel(c, abilityId)
    if lvl > 0 then
        set full = BlzGetUnitAbilityCooldown(c, abilityId, lvl - 1)
        set left = BlzGetUnitAbilityCooldownRemaining(c, abilityId)
        if left > 0.0 then
            call BlzStartUnitAbilityCooldown(c, abilityId, RMaxBJ(0.01, left - full * WOS_CHASE_REFUND_CD / 100.0))
        endif
        set mana = I2R(BlzGetUnitAbilityManaCost(c, abilityId, lvl - 1))
        if mana > 0.0 then
            set before = GetUnitState(c, UNIT_STATE_MANA)
            call SetUnitState(c, UNIT_STATE_MANA, before + mana)
            call GearManaScriptChange(c, before)
        endif
    endif
    call GearChaseEnd(c)
endfunction

// During Charge, apply the same penetration to the combined resistance after
// the dash bonus is capped. Other hits retain their usual mitigation order.
function DamageAfterResistancePierce takes unit c, unit td, real dmg, real dmgbase, integer typedmg returns real
    local real flat = 0.0
    if dmg >= dmgbase then
        return dmg
    endif
    if typedmg == 1 then
        if c != null and HasCachedItem(c, 'I00R') > 0 then
            set dmg = dmg + (dmgbase - dmg) * KazekageHat_Decrease / 100.0
        endif
        if TrueZangetsu_IsActive(td) then
            set flat = TrueZangetsu_Decrease
        endif
    else
        if c != null and HasCachedItem(c, 'I00J') > 0 then
            set dmg = dmg + (dmgbase - dmg) * KanshoandBakuya_Decrease / 100.0
        endif
        if Nichirin_IsActive(td) then
            set flat = Nichirin_Decrease
        endif
    endif
    if GetUnitAbilityLevel(td, AinzT_Debuff_ID) > 0 then
        set flat = flat + AinzT_ResistReduce
    endif
    set dmg = RMinBJ(dmgbase, dmg + dmgbase * flat / 100.0)
    if typedmg >= 0 and typedmg <= 2 then
        set dmg = Inori_ApplyResistancePenetration(c, td, dmg, dmgbase)
    endif
    return dmg
endfunction

function DamageBlock takes unit c, unit td, real dmg, integer typedmg, boolean test returns real
    local real dmgbase = dmg
    // Копия защищена от вложенных событий урона, которые могут изменить global.
    local real shieldTriggerDmg = DamageShieldPierceTriggerDamage
    local real value
    local real armor
    // Суммарный магический резист только от предметов, в процентных пунктах.
    local real itemMagRes = 0.0
    // Item physical resistance (armor items), straight percentage points.
    local real itemPhysRes = 0.0
    // Intelligence magic resistance as a fraction (0..1); items add to it, see below.
    local real intMagRes = 0.0
    local real maxHp
    local real missingHp
    local real bonus
    local integer level
    local integer stacks
    local integer targetId = GetUnitTypeId(td)
    local integer targetHid = GetHandleId(td)
    local player targetOwner = GetOwningPlayer(td)
    local integer targetPid = GetPlayerId(targetOwner)
    local integer erzaType
    local boolean isMagic = typedmg == 1
    local boolean isPhysical = typedmg != 1
    local boolean charging = dmgbase > 0.0 and GearChaseActive(td)
    // 08.12b: buff/ability damage reductions ADD up (percentage points, capped by WOS_RES_SUM_CAP)
    // instead of multiplying each other (Brandish T 30 + Rimuru W3 50 = 80, was 1 - 0.7 x 0.5 = 65).
    // 09.12e: EVERY target resistance is now percentage points of ONE sum per damage family:
    // base (armor / Intelligence formula) + items (capped) + buffRes (both families)
    // + physPts / magPts (one family), capped by WOS_RES_SUM_CAP. Nothing multiplies
    // the base any more (Takeshi Cambio 29% + 10 = 39%, was x0.85 -> 39.7%; Oken physical,
    // Black Clover, Mahoraga T, Erza G2, Inori aura, Frostnova E, Alucard T ... the same).
    local real buffRes = 0.0
    local real physPts = 0.0
    local real magPts = 0.0

    // Mahoraga T.
    // Баффы находятся на атакующем c, а их сопротивление действует,
    // только когда получатель урона td является Махорагой.
    // Блок должен выполняться после сохранения исходного dmgbase и до
    // предметного пробития, чтобы I00J/I00R и дебаффы снижения резистов
    // могли пробивать накопленное сопротивление Махораги.
    if targetId == Mahoraga_ID and c != null then
        set stacks = 0

        if GetUnitAbilityLevel(c, MahoragaT_Abi_ID8) > 0 then
            set stacks = 8
        elseif GetUnitAbilityLevel(c, MahoragaT_Abi_ID7) > 0 then
            set stacks = 7
        elseif GetUnitAbilityLevel(c, MahoragaT_Abi_ID6) > 0 then
            set stacks = 6
        elseif GetUnitAbilityLevel(c, MahoragaT_Abi_ID5) > 0 then
            set stacks = 5
        elseif GetUnitAbilityLevel(c, MahoragaT_Abi_ID4) > 0 then
            set stacks = 4
        elseif GetUnitAbilityLevel(c, MahoragaT_Abi_ID3) > 0 then
            set stacks = 3
        elseif GetUnitAbilityLevel(c, MahoragaT_Abi_ID2) > 0 then
            set stacks = 2
        elseif GetUnitAbilityLevel(c, MahoragaT_Abi_ID1) > 0 then
            set stacks = 1
        endif

        if stacks > 0 then
            set buffRes = buffRes + stacks * MahoragaT_DamageReductionPerStack
        endif
    endif

    // Crocodile T/T2 channel resistance: before item penetration so I00J/I00R and
    // resist-reduction debuffs pierce it like any other resistance.
    static if LIBRARY_CrocodileSpells then
        if targetId == Crocodile_ID then
            set buffRes = buffRes + (1.0 - HeroChannelDamageFactor(td)) * 100.0
        endif
    endif
    // Neuvillette R: resistance while the hydro beam is firing (not during the cast).
    static if LIBRARY_NeuvilletteSpells then
        if targetId == Neuvillette_ID and LoadBoolean(hs, targetHid, SH_NEUV_R_CHANNEL) then
            set buffRes = buffRes + NeuvilletteR_ChannelResist
        endif
    endif
    // Inori FQ (Q in F mode): resistance for the whole cast, like Neuvillette R.
    static if LIBRARY_InoriSpells then
        if (targetId == Inori_ID or targetId == Inori2_ID) and LoadBoolean(hs, targetHid, SH_INORI_FQ_CHANNEL) then
            set buffRes = buffRes + InoriFQ_ChannelResist
        endif
    endif
    
    // Patriot E РІР‚вЂќ РЎРѓР С•Р С—РЎР‚Р С•РЎвЂљР С‘Р Р†Р В»Р ВµР Р…Р С‘Р Вµ Р В·Р В° Р Р…Р ВµР Т‘Р С•РЎРѓРЎвЂљР В°РЎР‹РЎвЂ°Р ВµР Вµ Р В·Р Т‘Р С•РЎР‚Р С•Р Р†РЎРЉР Вµ
    if targetId == Patriot_ID and LoadInteger(hs, targetHid, KEY_PATRIOT_E) == 0 then
        set level = GetUnitAbilityLevel(td, PatriotE_ID)

        if level > 0 then
            set maxHp = GetUnitState(td, UNIT_STATE_MAX_LIFE)

            if maxHp > 0.0 then
                set missingHp = 100.0 * (maxHp - GetUnitState(td, UNIT_STATE_LIFE)) / maxHp
                set stacks = R2I(missingHp / PatriotE_MissHpCountPercent)
                set bonus = PatriotE_DmgReductBase + PatriotE_DmgReductStep * (level - 1)
                set buffRes = buffRes + stacks * bonus
            endif
        endif
    endif

    // Р С›Р В±РЎвЂ°Р С‘Р Вµ РЎРѓР С•Р С—РЎР‚Р С•РЎвЂљР С‘Р Р†Р В»Р ВµР Р…Р С‘РЎРЏ Р С•РЎвЂљ Р В±Р В°РЎвЂћРЎвЂћР С•Р Р†
    if GetUnitAbilityLevel(td, 'B02C') > 0 then
        set buffRes = buffRes + 30.0
    endif
    if GetUnitAbilityLevel(td, RimuruW3_Buff_ID ) > 0 then
        set buffRes = buffRes + 50.0
    endif
    if GetUnitAbilityLevel(td, 'B005' ) > 0 then
        set buffRes = buffRes + 10.0
    endif
     if AinzF_HasDamageReductionBuff(td)  then
            set buffRes = buffRes + 8.0
        endif

    // Brandish E
    if LoadInteger(hs,GetHandleId(td),SH_ASTA_E)==1 then 
    set buffRes = buffRes + 35.0
    endif
    if GetUnitAbilityLevel(td, BrandishE_Buff1_ID) > 0 then
        set buffRes = buffRes + 8.0
    elseif GetUnitAbilityLevel(td, BrandishE_Buff2_ID) > 0 then
        set buffRes = buffRes + 10.0
    elseif GetUnitAbilityLevel(td, BrandishE_Buff3_ID) > 0 then
        set buffRes = buffRes + 12.0
    elseif GetUnitAbilityLevel(td, BrandishE_Buff4_ID) > 0 then
        set buffRes = buffRes + 14.0
    elseif GetUnitAbilityLevel(td, BrandishE_Buff5_ID) > 0 then
        set buffRes = buffRes + 16.0
    endif

    // Patriot F
    if GetUnitAbilityLevel(td, PatriotF_Buff1_ID) > 0 then
        set buffRes = buffRes + PatriotF_Buff1_Resist
    endif

    if GetUnitAbilityLevel(td, PatriotF_Buff2_ID) > 0 then
        set buffRes = buffRes + PatriotF_Buff2_Resist
    endif

    // Erza T РІР‚вЂќ Р В±Р В»Р С•Р С” Р С•РЎРѓРЎвЂљР В°Р Р†Р В»Р ВµР Р… Р Т‘Р В»РЎРЏ Р В±РЎС“Р Т‘РЎС“РЎвЂ°Р ВµР С–Р С• РЎРѓР С•Р С—РЎР‚Р С•РЎвЂљР С‘Р Р†Р В»Р ВµР Р…Р С‘РЎРЏ
    if targetId == Erza_ID /*
    */ and LoadInteger(hs, targetHid, KEY_T_ARMOR_ACTIVE) == 1 /*
    */ and not HasShieldPen(c, td) then
        // set dmg = dmg * (1.0 - ErzaT_ArmorStatResistance / 100.0)
    endif

    // Hell Blaze
    // Р вЂ™ РЎР‚Р ВµР В¶Р С‘Р СР Вµ test Р Р…Р ВµР В»РЎРЉР В·РЎРЏ Р Р…Р В°Р С”Р В»Р В°Р Т‘РЎвЂ№Р Р†Р В°РЎвЂљРЎРЉ Р С‘Р В»Р С‘ Р С•Р В±Р Р…Р С•Р Р†Р В»РЎРЏРЎвЂљРЎРЉ Р Т‘Р ВµР В±Р В°РЎвЂћРЎвЂћ.
    if not test  and c != null and HasCachedItem(c, 'I02F') > 0 then
        if GetUnitAbilityLevel(td, 'B02F') > 0 then
            set stacks = 7
        elseif GetUnitAbilityLevel(td, 'B02E') > 0 then
            set stacks = 7
            call UnitRemoveAbility(td, 'B02E')
        elseif GetUnitAbilityLevel(td, 'B01W') > 0 then
            set stacks = 6
            call UnitRemoveAbility(td, 'B01W')
        elseif GetUnitAbilityLevel(td, 'B01V') > 0 then
            set stacks = 5
            call UnitRemoveAbility(td, 'B01V')

        elseif GetUnitAbilityLevel(td, 'B01U') > 0 then
            set stacks = 4
            call UnitRemoveAbility(td, 'B01U')

        elseif GetUnitAbilityLevel(td, 'B01T') > 0 then
            set stacks = 3
            call UnitRemoveAbility(td, 'B01T')

        elseif GetUnitAbilityLevel(td, 'B01S') > 0 then
            set stacks = 2
            call UnitRemoveAbility(td, 'B01S')

        else
            set stacks = 1
        endif

        call CurseUnitHellBlaze(c, td, stacks)
        if stacks == 7 then
            call HellBlazeBurn_Add(td)
        endif
    endif

    // Р СџР ВµРЎР‚РЎРѓР С•Р Р…Р В°Р В»РЎРЉР Р…РЎвЂ№Р Вµ РЎРѓР С•Р С—РЎР‚Р С•РЎвЂљР С‘Р Р†Р В»Р ВµР Р…Р С‘РЎРЏ Р С–Р ВµРЎР‚Р С•Р ВµР Р†
    if targetId == Alucard_ID then
        if LoadInteger(hs, targetHid, KEY_ALUCARD_G3) == 1 then
            set buffRes = buffRes + 5.0
        endif

    elseif targetId == Takeshi_ID then
        if LoadInteger(hs, targetHid, KEY_MODE_G) == 1 then
            set buffRes = buffRes + TakeshiG_Resist
        endif
    endif

    if HasCachedItem(td, 'I013') > 0 then
        set buffRes = buffRes + BlackClover_BaseResist + BlackClover_StackReduce * I2R(BlackClover_GetStacks(td))
    endif

    // Harribel G2
    if LoadInteger(hs, targetHid, KEY_HARI_G2) == 1 then
        set buffRes = buffRes + Harribel_Pas_DmgReduct
    endif
    // 09.12: Raiden — while transforming into T / T2 (cast time, she is paused)
    if LoadInteger(hs, targetHid, SH_RAIDEN_MORPH) == 1 then
        set buffRes = buffRes + Raiden_MorphResist
    endif
    // 09.12e: resistances that used to be applied after the sum (Erza G2, Inori aura,
    // Dendro items, Frostnova E from DmgSys, Alucard T / T2 from DmgSys) join it here.
    // buffRes is no longer applied on its own: it is added to the family sum below.
    if targetId == Erza_ID and LoadInteger(hs, targetHid, KEY_ERZA_G2_ACTIVE) > 0 then
        set erzaType = LoadInteger(hs, targetHid, KEY_ERZA_G2_TYPE)
        if erzaType == 1 then
            set magPts = magPts + Erza6_MagicalDmgResist
        elseif erzaType == 2 then
            set physPts = physPts + Erza7_PhysicalDmgResist
        endif
    endif
    if typedmg >= 0 and typedmg <= 2 then
        set buffRes = buffRes + InoriE_AuraResistance(td, isMagic)
    endif
    static if LIBRARY_ItemsSpells then
        set buffRes = buffRes + (1.0 - DendroItems_ResistanceFactor(td)) * 100.0
    endif
    static if LIBRARY_FrostnovaSpells then
        if GetUnitAbilityLevel(td, FrostnovaE_ResistBuffID) > 0 and not InvertedSpear_IsActive(td) then
            set buffRes = buffRes + FrostnovaE_Resist * 100.0
        endif
    endif
    if targetId == Alucard_ID and c != null then
        if GetUnitAbilityLevel(c, AlucardT_Buff_ID) > 0 then
            set buffRes = buffRes + 75.0
        endif
        if GetUnitAbilityLevel(c, AlucardT2_Buff_ID) > 0 then
            set buffRes = buffRes + 30.0
        endif
    endif

    // Р вЂ™Р В°Р СР С—Р С‘РЎР‚Р С‘Р В·Р С Р С‘ РЎРѓР С•Р С—РЎР‚Р С•РЎвЂљР С‘Р Р†Р В»Р ВµР Р…Р С‘Р Вµ Р С—РЎР‚Р ВµР Т‘Р СР ВµРЎвЂљР В° I00B
    if HasCachedItem(td, 'I00B') > 0 then
        if not test then
            // Same base as before 09.12e: the hit after the buff reductions, before armor.
            call HPS(td, td, dmg * (1.0 - RMinBJ(buffRes, WOS_RES_SUM_CAP) / 100.0) * Oken_HealPercent / 100.0, 5.0) // Oken: 20% (26.11, was 15%)
        endif

        // Для магического урона предметный резист войдёт в общий пул ниже.
        // Для физического урона старое поведение предмета сохраняется.
        // 09.12e: physical adds resistance points too (was x0.88 on top).
        if isMagic then
            set itemMagRes = itemMagRes + Oken_MagRes
        else
            set physPts = physPts + Oken_PhysReduce
        endif
    endif

    // Р В¤Р С‘Р В·Р С‘РЎвЂЎР ВµРЎРѓР С”Р В°РЎРЏ Р Р†Р ВµРЎвЂљР С”Р В°
    if isPhysical then
    
    if targetId == Toji_ID then
        set physPts = physPts + RMinBJ(TojiG_ResMax,(GetHeroAgi(td,true) / TojiG_ResPerAgi) * TojiG_Res)
    endif
    if targetId == Akainu_ID and GetHeroLevel(td) >= 12 then
        set physPts = physPts + AkainuF_DamagePhysResist
    endif
    // Kenjaku dummy protection
    if targetId == KenjakuE2_Dummy_ID then
        if GetUnitAbilityLevel(Hero[targetPid], KenjakuE_ID) >= 5 then
            set physPts = physPts + 40.0
        endif
    elseif targetId == KenjakuQ2_Dummy_ID then
        if GetUnitAbilityLevel(Hero[targetPid], KenjakuQ_ID) >= 5 then
            set physPts = physPts + 40.0
        endif
    elseif targetId == KenjakuW2_Dummy_ID then
        if GetUnitAbilityLevel(Hero[targetPid], KenjakuW_ID) >= 5 then
            set physPts = physPts + 20.0
        endif
    endif
    if LoadInteger(hs, targetHid, KEY_BLUE_EMPEROR_RES) == 1 then
        set physPts = physPts + BlueEmperor_PhysReduce
    endif
    
        set itemPhysRes = GetItemPhysResPoints(td)
        set armor = BlzGetUnitArmor(td) - itemPhysRes
        // Agility counts 20% more for physical resistance than the engine's armor.
        if IsUnitType(td, UNIT_TYPE_HERO) then
            set armor = armor + I2R(GetHeroAgi(td, true)) * (WOS_PHYS_RES_PER_AGI - WOS_ARMOR_PER_AGI)
        endif

        if armor < 0.0 then
            set armor = 0.0
        endif

        // Формула после применения глобальной эффективности:
        // effectiveArmor = armor * ARMOR_EFFECTIVENESS_PERCENT / 100.0
        // resistance = effectiveArmor / (100.0 + effectiveArmor)
        // damage = damage / (1.0 + effectiveArmor / 100.0)
        // Деление на 10000.0 объединяет два процента:
        // armor / 100.0 и ARMOR_EFFECTIVENESS_PERCENT / 100.0.
        set value = ARMOR_EFFECTIVENESS_PERCENT

        if value < 0.0 then
            set value = 0.0
        endif
        
        set armor = armor * value / 10000.0
        // 05.12: item resistance ADDS percentage points to armor resistance
        // (28% + item 20 = 48%; was multiplied: 1 - 0.72 x 0.80 = 42.4%).
        // 09.12e: + every buff / form / item effect as points (buffRes, physPts), one cap.
        set armor = armor / (1.0 + armor) + RMinBJ(itemPhysRes, WOS_ITEM_PHYS_RES_CAP) / 100.0
        set value = armor + (buffRes + physPts) / 100.0

        // Blue Emperor activation (the projected hit must still be >= 100).
        if not test /*
        */ and LoadInteger(hs, targetHid, KEY_BLUE_EMPEROR_RES) != 1 /*
        */ and dmg * (1.0 - RMinBJ(value, WOS_RES_SUM_CAP / 100.0)) >= 100.0 /*
        */ and HasCachedItem(td, 'I00X') > 0 /*
        */ and BlzGetUnitAbilityCooldownRemaining(td, 'A04Q') == 0.0 then
            set value = value + BlueEmperor_PhysReduce / 100.0
            call SaveInteger(hs, targetHid, KEY_BLUE_EMPEROR_RES, 1)
            call MyFlush(targetHid, KEY_BLUE_EMPEROR_RES, 0, 4.0)
            call MyRemoveEff(AddSpecialEffectTarget("war3mapImported\\wos_sacred guard blue.mdl", td, "chest"), 4.0)
            call BlzStartUnitAbilityCooldown(td, 'A04Q', BlueEmperor_CD) // Emperor's Patience (26.11: 15, was 20)
        endif
        set dmg = dmg * (1.0 - RMinBJ(value, WOS_RES_SUM_CAP / 100.0))

        if TestMode == true and HaveSavedReal(hs, targetHid, KEY_PHYS_RES) then
    set value = LoadReal(hs, targetHid, KEY_PHYS_RES)

    if value < 0.0 then
        set value = 0.0
    elseif value > 1.0 then
        set value = 1.0
    endif

    set dmg = dmgbase * (1.0 - value)
endif


    // Р СљР В°Р С–Р С‘РЎвЂЎР ВµРЎРѓР С”Р В°РЎРЏ Р Р†Р ВµРЎвЂљР С”Р В°
    endif
    if isMagic then
        // Intelligence resists magic with the armor formula:
        // effectiveArmor = Int x WOS_MAG_RES_PER_INT x effectiveness.
        if IsUnitType(td, UNIT_TYPE_HERO) then
            set armor = I2R(GetHeroInt(td, true)) * WOS_MAG_RES_PER_INT * RMaxBJ(0.0, ARMOR_EFFECTIVENESS_PERCENT) / 10000.0
            // Applied together with item magic resistance below (additive).
            set intMagRes = armor / (1.0 + armor)
        endif
        // 09.12e: every magic resistance below is points of the one magic sum.
        // Asta G
        if targetId == Asta_ID and GetHeroLevel(td) >= 6 then
            set magPts = magPts + (1.0 - AstaG_MagRes(td)) * 100.0
        endif
        if GetUnitAbilityLevel(td, 'B02Y') > 0 then
            set magPts = magPts + ChogurtEvolved_DmgReduct
        elseif GetUnitAbilityLevel(td, 'B02Q') > 0 then
            set magPts = magPts + Chogurt_DmgReduct
        endif
        // Harribel E
        if GetUnitAbilityLevel(td, HarribelE_Regen1_ID) > 0 then
            set magPts = magPts + 4.0
        elseif GetUnitAbilityLevel(td, HarribelE_Regen2_ID) > 0 then
            set magPts = magPts + 6.0
        elseif GetUnitAbilityLevel(td, HarribelE_Regen3_ID) > 0 then
            set magPts = magPts + 8.0
        elseif GetUnitAbilityLevel(td, HarribelE_Regen4_ID) > 0 then
            set magPts = magPts + 10.0
        elseif GetUnitAbilityLevel(td, HarribelE_Regen5_ID) > 0 then
            set magPts = magPts + 12.0
        endif

        // Kenjaku dummy protection
        if targetId == KenjakuE2_Dummy_ID then
            if GetUnitAbilityLevel(Hero[targetPid], KenjakuE_ID) >= 5 then
                set magPts = magPts + 40.0
            endif
        elseif targetId == KenjakuW2_Dummy_ID then
            if GetUnitAbilityLevel(Hero[targetPid], KenjakuW_ID) >= 5 then
                set magPts = magPts + 40.0
            endif
        elseif targetId == KenjakuQ2_Dummy_ID then
            if GetUnitAbilityLevel(Hero[targetPid], KenjakuQ_ID) >= 5 then
                set magPts = magPts + 20.0
            endif
        endif

        // B00E is on the ATTACKER (its outgoing magic damage), not a resistance: stays a factor.
        if c != null and GetUnitAbilityLevel(c, 'B00E') > 0 then
            set dmg = dmg * 0.65
        endif

        if GetUnitAbilityLevel(td, 'B00C') > 0 then
            set magPts = magPts + 40.0
        endif

        if targetId == Natsu_ID and GetUnitCurrentOrder(td) == OrderId("creepheal") then
            set magPts = magPts + 25.0
        endif

        // Witch Sin proc (A019)
        if GetUnitAbilityLevel(td, 'A019') > 0 then
            set magPts = magPts + WitchSin_MagicReduce
        endif

        if HasCachedItem(td, 'I00K') > 0 then
            set itemMagRes = itemMagRes + 10.0
        endif

        if HasCachedItem(td, 'I00L') > 0 then
            set itemMagRes = itemMagRes + WitchSin_MagRes
        endif

        if HasCachedItem(td, 'I020') > 0 then
            set itemMagRes = itemMagRes + Jewel_MagRes
        endif

        // 22.11: item magic resistance is a straight percentage as the tooltips say
        // (was R / (100 + R): Oken 11 + Witch Sin 20 gave 23.7% instead of 31%).
        // The item sum is capped; Intelligence keeps the armor formula above.
        // 05.12: item magic resistance ADDS percentage points to Intelligence
        // resistance (28% + item 20 = 48%; was multiplied to 42.4%).
        // 09.12e: + every buff / form effect as points (buffRes, magPts), one cap.
        set value = intMagRes + RMinBJ(itemMagRes, WOS_ITEM_MAG_RES_CAP) / 100.0 + (buffRes + magPts) / 100.0
        set dmg = dmg * (1.0 - RMinBJ(value, WOS_RES_SUM_CAP / 100.0))

     if TestMode == true and HaveSavedReal(hs, targetHid, KEY_MAG_RES) then
    set value = LoadReal(hs, targetHid, KEY_MAG_RES)

    if value < 0.0 then
        set value = 0.0
    elseif value > 1.0 then
        set value = 1.0
    endif

    set dmg = dmgbase * (1.0 - value)
endif
        

    endif

    if not charging then
        set dmg = DamageAfterResistancePierce(c, td, dmg, dmgbase, typedmg)
    endif

    // 09.12e: Erza G2, Inori aura and Dendro items moved into the resistance sum above.
    // 09.12 Chase: while td dashes at a target, total resistance of this hit below WOS_CHASE_RES_CAP %
    // gains up to WOS_CHASE_RES_ADD points, never above the cap (30% -> 50%, 10% -> 40%, 60% -> 60%).
    if charging then
        set value = 1.0 - dmg / dmgbase
        if value < WOS_CHASE_RES_CAP / 100.0 then
            set value = value + RMinBJ(WOS_CHASE_RES_ADD, WOS_CHASE_RES_CAP - value * 100.0) / 100.0
            set dmg = dmgbase * (1.0 - value)
        endif
        set dmg = DamageAfterResistancePierce(c, td, dmg, dmgbase, typedmg)
    endif
    static if LIBRARY_ItemsSpells then
        if isMagic then
            set dmg = dmg + RMinBJ(RMaxBJ(0.0, dmgbase - dmg), dmgbase * DendroItems_MagicVulnerability(td))
        endif
    endif
    if dmg < dmgbase and GetUnitAbilityLevel(td, AkainuF_MagmaBuff) > 0 then
        set dmg = dmg + (dmgbase - dmg) * AkainuF_ResistanceLoss
    endif
    if InvertedSpear_IsActive(td) then
        set dmg = RMaxBJ(dmg, dmgbase)
    endif

    set dmg = ApplyGearSystemFullShields(c, td, dmg, shieldTriggerDmg, typedmg, test)
    if not test and dmg > 0 then
        set dmg = MeraShield_Absorb(c, td, dmg)
    endif

    set targetOwner = null

    return dmg
endfunction


// 09.12e: DamageBlock already sums every resistance (Frostnova E included).
// Two statements on purpose: a one-line function is inlined by JassHelper and the UI dispatch
// audit (tools/audit_wos_ui_dispatch.py) only allows DamageBlock behind GetPhysRes / GetMagRes.
function GetPhysRes takes unit c returns real
    local real taken = DamageBlock(null, c, 1.00, 2, true)
    return (1.0 - taken) * 100.0
endfunction
function GetMagRes takes unit c returns real
    local real taken = DamageBlock(null, c, 1.00, 1, true)
    return (1.0 - taken) * 100.0
endfunction
function GetAinzItemGoldCost takes unit c returns real
    if c == null then
        return 0.00
    endif
    return goldcost[GetPlayerId(GetOwningPlayer(c))]
endfunction

// Read-only outgoing modifiers shared by combat and selected-unit UI.
// Mahoraga T adaptation stacks (buffs B01G..B01N) on a unit, 0..8.
function MahoragaT_GetStacks takes unit u returns integer
    if GetUnitAbilityLevel(u, MahoragaT_Abi_ID8) > 0 then
        return 8
    elseif GetUnitAbilityLevel(u, MahoragaT_Abi_ID7) > 0 then
        return 7
    elseif GetUnitAbilityLevel(u, MahoragaT_Abi_ID6) > 0 then
        return 6
    elseif GetUnitAbilityLevel(u, MahoragaT_Abi_ID5) > 0 then
        return 5
    elseif GetUnitAbilityLevel(u, MahoragaT_Abi_ID4) > 0 then
        return 4
    elseif GetUnitAbilityLevel(u, MahoragaT_Abi_ID3) > 0 then
        return 3
    elseif GetUnitAbilityLevel(u, MahoragaT_Abi_ID2) > 0 then
        return 2
    elseif GetUnitAbilityLevel(u, MahoragaT_Abi_ID1) > 0 then
        return 1
    endif
    return 0
endfunction

// Core Drill stacks of one damage type (1 magic, 2 physical); 0 once expired.
function CoreDrill_GetStacks takes unit c, integer typedmg returns integer
    local integer h = GetHandleId(c)
    if not CoreDrill_ClockStarted then
        return 0
    endif
    if typedmg == 1 then
        if TimerGetElapsed(CoreDrill_Clock) < LoadReal(hs, h, SH_CORE_DRILL_MAG_END) then
            return LoadInteger(hs, h, SH_CORE_DRILL_MAG)
        endif
    elseif typedmg == 2 then
        if TimerGetElapsed(CoreDrill_Clock) < LoadReal(hs, h, SH_CORE_DRILL_PHYS_END) then
            return LoadInteger(hs, h, SH_CORE_DRILL_PHYS)
        endif
    endif
    return 0
endfunction

// Ranged heroes get reduced on-hit item effects via RangedOnHit_Factor.
// Explicit list: melee heroes keep 100% in every form (Asta T, Raiden T and other range-changing forms).
function ItemOnHitFactor takes unit c returns real
    local integer id = GetUnitTypeId(c)
    // Alucard, Alucard morph, Inori, Inori 2, Ainz, Frostnova, Frieren
    if id == 'H01Z' or id == 'H020' or id == 'H017' or id == 'H018' or id == 'H02E' or id == 'H002' or id == 'H02H' then
        return RangedOnHit_Factor
    endif
    return 1.0
endfunction
// 05.12: outgoing damage bonuses ADD UP (percentage points), then apply once:
// Itachi Set 20% + Gokon Tekko 13% = +33% (was multiplied: 1.20 x 1.13 = +35.6%).
// Reductions of outgoing damage (Brandish F debuff) still multiply separately.
function DamageCheckModifiers takes unit c, unit td, real dmg, integer typedmg returns real
    local integer sourceId = GetUnitTypeId(c)
    local integer sourceHid = GetHandleId(c)
    local integer level
    local integer stacks = 0
    local real maxHp
    local real missingHp
    local real value
    // Sum of all damage bonuses, in percent.
    local real amp = 0.0
    local integer targetId = GetUnitTypeId(td)
    local integer i = GetPlayerId(GetOwningPlayer(c))
    // Patriot E: bonus damage for missing health
    if sourceId == Patriot_ID and LoadInteger(hs, sourceHid, KEY_PATRIOT_E) == 1 then
        set level = GetUnitAbilityLevel(c, PatriotE_ID)

        if level > 0 then
            set maxHp = GetUnitState(c, UNIT_STATE_MAX_LIFE)

            if maxHp > 0.0 then
                set missingHp = 100.0 * (maxHp - GetUnitState(c, UNIT_STATE_LIFE)) / maxHp
                set stacks = R2I(missingHp / PatriotE_MissHpCountPercent)
                set value = PatriotE_DmgBonusBase + PatriotE_DmgBonusStep * (level - 1)
                set amp = amp + stacks * value
            endif
        endif
    endif
    if GetUnitAbilityLevel(c,BrandishF_Buff_ID)>0 then
        set amp = amp + BrandishF_DamageOutputIncrease
    endif
    static if LIBRARY_InoriSpells then
        // Inori R Lv. 35: allies left in the zone after a full song
        if GetUnitAbilityLevel(c, InoriR_DmgBuff_ID) > 0 then
            set amp = amp + InoriR_DmgBuffBonus
        endif
    endif
    // Reduction, not a bonus: stays a separate multiplier.
    if GetUnitAbilityLevel(c,BrandishF_Debuff_ID)>0 then
        set dmg = dmg - (dmg * (BrandishF_DamageOutputDecrease / 100))
    endif
    if sourceId == Ainz_ID and GetAinzItemGoldCost(c) > 20000.00 then
        set amp = amp + I2R(R2I((goldcost[i] - 20000.00) / 1000.00))
    endif
    // Alucard T
    if sourceId == Alucard_ID then
        if GetUnitAbilityLevel(td, AlucardT_Buff_ID) > 0 then
            set amp = amp + AlucardT_AdditionalDamageToTarget
        endif

        if GetUnitAbilityLevel(td, AlucardT2_Buff_ID) > 0 then
            set amp = amp + AlucardT_AdditionalDamageToTarget * AlucardT2_PercentageCrumwell / 100.0
        endif

        // Alucard G2: typedmg == 2 only
        if typedmg == 2 and LoadInteger(hs, sourceHid, KEY_ALUCARD_G2) == 1 then
            set amp = amp + 5.0
        endif
    endif

    // Physical damage (typedmg == 2)
    if typedmg == 2 then
        if GetUnitAbilityLevel(c, DemonDwellerSword_Phys_ID ) > 0 then
            set amp = amp + DemonDwellerSword_Bonus
        endif
        if HasCachedItem(c, 'I010') > 0 and GetMainStatAgi(c) then
            set amp = amp + 13.0
        endif

        if HasCachedItem(c, 'I01C') > 0 then // Gokon Tekko: +13% physical (was 10)
            set amp = amp + 13.0
        endif

        if HasCachedItem(c, RaikageHatEvolved_ID) > 0 and GearDamageActiveSource != RaikageHatEvolved_ID then
            set amp = amp + SetEvolved_Bonus
        elseif HasCachedItem(c, RaikageHat_ID) > 0 then
            set amp = amp + RaikageHat_Bonus
        endif
    endif

    // Attack / physical damage modifiers
    if typedmg == 0 or typedmg == 2 then
        if GetUnitAbilityLevel(c, PatriotW_Buff21_ID) > 0 then
            set amp = amp + 4.0
        endif

        if GetUnitAbilityLevel(c, PatriotW_Buff22_ID) > 0 then
            set amp = amp + 6.0
        endif

        if GetUnitAbilityLevel(c, PatriotW_Buff23_ID) > 0 then
            set amp = amp + 8.0
        endif

        if GetUnitAbilityLevel(c, PatriotW_Buff24_ID) > 0 then
            set amp = amp + 10.0
        endif

        if GetUnitAbilityLevel(c, PatriotW_Buff25_ID) > 0 then
            set amp = amp + 12.0
        endif

        if GetUnitAbilityLevel(td, ErzaWape_ID) > 0 then
            if HasCachedItem(c, KyokaSuigetsu_ID) > 0 then
                set amp = amp + ErzaWape_IncreaseDmg + KyokaSuigetsu_SteamBonus
            else
                set amp = amp + ErzaWape_IncreaseDmg
            endif
        endif
    endif

    // Magic damage
    if typedmg == 1 then
        if GetUnitAbilityLevel(c, DemonDwellerSword_Mag_ID) > 0 then
            set amp = amp + DemonDwellerSword_Bonus
        endif
        if HasCachedItem(c, 'I01C') > 0 and GetMainStatInt(c) then // Gokon Tekko: +13% magic (was 10)
            set amp = amp + 13.0
        endif
        if AinzF_HasMagicDamageBuff (c) then
            set amp = amp + 8.0
        endif
        if HasCachedItem(c, ItachiSetEvolved_ID) > 0 and GearDamageActiveSource != ItachiSetEvolved_ID then
            set amp = amp + SetEvolved_Bonus
        elseif HasCachedItem(c, ItachiSet_ID) > 0 then
            set amp = amp + ItachiSet_Bonus
        endif

        if HasCachedItem(c, 'I010') > 0 then
            set amp = amp + 13.0
        endif
    endif
    // Catalyze amplifies physical and magic hero hits. Universal damage keeps its own rules.
    if GetUnitAbilityLevel(td, ErzaQuicken_ID) > 0 and IsUnitType(c, UNIT_TYPE_HERO) and BlzGetEventDamageType() != DAMAGE_TYPE_UNIVERSAL then
        if HasCachedItem(c, Senbonzakura_ID) > 0 then
            set amp = amp + ErzaQuicken_DamageAmp * Senbonzakura_AmpMult // 01.12: 10% -> 30%
        else
            set amp = amp + ErzaQuicken_DamageAmp
        endif
    endif

    // Neuvillette F
    if sourceId == Neuvillette_ID then
        if GetUnitAbilityLevel(td, 'B009') > 0 or GetUnitAbilityLevel(td, 'B007') > 0 or GetUnitAbilityLevel(td, 'B00B') > 0 or LoadInteger(hs, GetHandleId(td), SH_WATER_PENDING) == 1 then
            set amp = amp + NeuvilletteF_DamageAdd

            if GetHeroLevel(c) >= 35 then
                set amp = amp + NeuvilletteF_DamageAdd35
            endif
        endif
    endif

    // Core Drill: live stacks of this damage type (read-only; stacks are added in DmgSys).
    if (typedmg == 1 or typedmg == 2) and HasCachedItem(c, CoreDrill_ID) > 0 then
        set stacks = CoreDrill_GetStacks(c, typedmg)
        if stacks > 0 then
            set amp = amp + stacks * CoreDrill_BonusPerStack
        endif
    endif

    // Mahoraga T: each adaptation debuff on the target adds +2% damage of his own abilities (not attacks/items).
    if sourceId == Mahoraga_ID and typedmg != 0 and not (GearDamageActiveSource >= 'I000' and GearDamageActiveSource <= 'Izzz') then
        set stacks = MahoragaT_GetStacks(td)
        if stacks > 0 then
            set amp = amp + stacks * MahoragaT_DamageBonusPerStack
        endif
    endif

    if amp != 0.0 then
        set dmg = dmg * (1.0 + amp / 100.0)
    endif
    return dmg
endfunction

// Combat keeps the original phase-1 listener dispatch; UI uses only the read-only formulas.
function DamageCheck takes unit c, unit td, real dmg, integer typedmg returns real
    return GearDamageRun(c, td, DamageCheckModifiers(c, td, dmg, typedmg), typedmg, 1)
endfunction



function SetActiveDonat takes integer pid, integer donatType, integer variant returns nothing
    set ActiveDonatType[pid] = donatType
    set ActiveDonatVariant[pid] = variant
endfunction

function DestroyHeroDonatEffects takes integer pid returns nothing
    call DestroyEffect(AttachDonat1[pid])
    call DestroyEffect(AttachDonat2[pid])
    call DestroyEffect(AttachDonat3[pid])
    call DestroyEffect(AttachDonat4[pid])
    set AttachDonat1[pid] = null
    set AttachDonat2[pid] = null
    set AttachDonat3[pid] = null
    set AttachDonat4[pid] = null
endfunction

// 09.12e: cosmetics catalogue (UI window -> STYLES). The VIP effects that used to be
// cycled with the arrow keys are picked here by index; ActiveDonatType = WOS_COS_TYPE + index
// (aura slot, one at a time). Head attachments use their own slot and stack with an aura.
// Need: 1..3 = VIP level, WOS_COS_NEED_SNOWBALL = achievement (local save, equipped via sync).
globals
    constant integer WOS_COS_TYPE = 100
    constant integer WOS_COS_COUNT = 14
    constant integer WOS_COS_NEED_SNOWBALL = 10
    string array WOS_CosName
    string array WOS_CosModel
    string array WOS_CosAttach
    string array WOS_CosPreview
    integer array WOS_CosNeed
    boolean array WOS_CosHead
    boolean WOS_CosReady = false
    integer array ActiveHeadCos // catalogue index + 1, 0 = none
    effect array AttachHead
endglobals

function WOS_CosDef takes integer index, string name, string model, string attach, string preview, integer need, boolean head returns nothing
    set WOS_CosName[index] = name
    set WOS_CosModel[index] = model
    set WOS_CosAttach[index] = attach
    set WOS_CosPreview[index] = preview
    set WOS_CosNeed[index] = need
    set WOS_CosHead[index] = head
endfunction

function WOS_CosInit takes nothing returns nothing
    if WOS_CosReady then
        return
    endif
    set WOS_CosReady = true
    call WOS_CosDef(0, "Aura I", "war3mapImported\\wos_scghmx (9).mdx", "origin", "war3mapImported\\wos_cos_prev_aura1.blp", 1, false)
    call WOS_CosDef(1, "Aura II", "war3mapImported\\wos_scghmx (6).mdx", "origin", "war3mapImported\\wos_cos_prev_aura2.blp", 2, false)
    call WOS_CosDef(2, "Flame Aura", "war3mapImported\\wos_firet1_aura.mdx", "origin", "war3mapImported\\wos_cos_prev_flame.blp", 2, false)
    call WOS_CosDef(3, "Sharingan", "war3mapImported\\wos_ncow_sfx_sharingan3tomoe.mdx", "origin", "war3mapImported\\wos_ncow_sfx_sharingan3tomoe_3.blp", 2, false)
    call WOS_CosDef(4, "Electro Seal", "war3mapImported\\wos_raidensymbol.mdx", "origin", "war3mapImported\\wos_Rune_7.blp", 2, false)
    call WOS_CosDef(5, "Umbrella I", "war3mapImported\\wos_qpanda_putong_san01.mdx", "origin", "war3mapImported\\wos_qpanda_putong_san01_0.blp", 3, false)
    call WOS_CosDef(6, "Umbrella II", "war3mapImported\\wos_qpanda_putong_san02.mdx", "origin", "war3mapImported\\wos_qpanda_putong_san02_0.blp", 3, false)
    call WOS_CosDef(7, "Umbrella III", "war3mapImported\\wos_qpanda_putong_san03.mdx", "origin", "war3mapImported\\wos_qpanda_putong_san03_0.blp", 3, false)
    call WOS_CosDef(8, "Umbrella IV", "war3mapImported\\wos_qpanda_putong_san04.mdx", "origin", "war3mapImported\\wos_qpanda_putong_san04_0.blp", 3, false)
    call WOS_CosDef(9, "Madara", "war3mapImported\\wos_sharin_mad.mdx", "origin", "war3mapImported\\wos_sharin_mad.blp", 3, false)
    call WOS_CosDef(10, "Itachi", "war3mapImported\\wos_sharin_ita.mdx", "origin", "war3mapImported\\wos_sharin_ita.blp", 3, false)
    call WOS_CosDef(11, "Sasuke", "war3mapImported\\wos_sharin_sas.mdx", "origin", "war3mapImported\\wos_sharin_sas.blp", 3, false)
    call WOS_CosDef(12, "Kakashi", "war3mapImported\\wos_sharin_kak.mdx", "origin", "war3mapImported\\wos_sharin_kak.blp", 3, false)
    call WOS_CosDef(13, "New Year Hat", "war3mapImported\\wos_cos_santahat.mdx", "head", "war3mapImported\\wos_cos_prev_hat.blp", WOS_COS_NEED_SNOWBALL, true)
endfunction

function WOS_CosVipLevel takes integer pid returns integer
    if VIPCheckLvl3(FramePlayerFirstName[pid]) then
        return 3
    elseif VIPCheckLvl2(FramePlayerFirstName[pid]) then
        return 2
    elseif VIPCheckLvl1(FramePlayerFirstName[pid]) then
        return 1
    endif
    return 0
endfunction

// Deterministic part of the access rule (same answer on every client). Achievement
// items return false here: their unlock lives in the owner's local save.
function WOS_CosAllowedSync takes integer pid, integer index returns boolean
    call WOS_CosInit()
    if index < 0 or index >= WOS_COS_COUNT then
        return false
    endif
    if TestMode then
        return true
    endif
    if WOS_CosNeed[index] >= 1 and WOS_CosNeed[index] <= 3 then
        return WOS_CosVipLevel(pid) >= WOS_CosNeed[index]
    endif
    return WOS_CosNeed[index] == 0
endfunction

function WOS_CosEquipped takes integer pid, integer index returns boolean
    if index < 0 or index >= WOS_COS_COUNT then
        return false
    endif
    if WOS_CosHead[index] then
        return ActiveHeadCos[pid] == index + 1
    endif
    return ActiveDonatType[pid] == WOS_COS_TYPE + index
endfunction

// Synced: toggles one catalogue item on the player's hero (the second click takes it off).
function WOS_CosEquip takes integer pid, integer index returns nothing
    local unit hero = Hero[pid]
    call WOS_CosInit()
    if index < 0 or index >= WOS_COS_COUNT then
        set hero = null
        return
    endif
    if WOS_CosHead[index] then
        call DestroyEffect(AttachHead[pid])
        set AttachHead[pid] = null
        if ActiveHeadCos[pid] == index + 1 then
            set ActiveHeadCos[pid] = 0
        else
            set ActiveHeadCos[pid] = index + 1
            if hero != null then
                set AttachHead[pid] = AddSpecialEffectTarget(WOS_CosModel[index], hero, WOS_CosAttach[index])
            endif
        endif
    else
        call DestroyHeroDonatEffects(pid)
        if ActiveDonatType[pid] == WOS_COS_TYPE + index then
            call SetActiveDonat(pid, 0, 0)
        else
            call SetActiveDonat(pid, WOS_COS_TYPE + index, 0)
            if hero != null then
                set AttachDonat1[pid] = AddSpecialEffectTarget(WOS_CosModel[index], hero, WOS_CosAttach[index])
            endif
        endif
    endif
    set hero = null
endfunction

function ClearCloneDonatEffect takes unit u returns nothing
    local integer hid = GetHandleId(u)
    local effect e = LoadEffectHandle(CloneVisualCache, hid, 0)
    if e != null then
        call DestroyEffect(e)
        call RemoveSavedHandle(CloneVisualCache, hid, 0)
    endif
    // 09.12e: head attachment copy (key 5; key 2 holds a boolean of the clone cache).
    set e = LoadEffectHandle(CloneVisualCache, hid, 5)
    if e != null then
        call DestroyEffect(e)
        call RemoveSavedHandle(CloneVisualCache, hid, 5)
    endif
    set e = null
endfunction

function ClearClonePassiveEffects takes unit u returns nothing
    local integer hid = GetHandleId(u)
    local integer count = LoadInteger(CloneVisualCache, hid, 1)
    local integer index = 0
    local effect e
    loop
        exitwhen index >= count
        set e = LoadEffectHandle(CloneVisualCache, hid, 10 + index)
        if e != null then
            call DestroyEffect(e)
            call RemoveSavedHandle(CloneVisualCache, hid, 10 + index)
        endif
        set index = index + 1
    endloop
    call SaveInteger(CloneVisualCache, hid, 1, 0)
    set e = null
endfunction

function ClearCloneVisualEffects takes unit u returns nothing
    call ClearCloneDonatEffect(u)
    call ClearClonePassiveEffects(u)
endfunction

function AddTrackedCloneEffect takes unit u, string model, string attach returns effect
    local integer hid = GetHandleId(u)
    local integer count = LoadInteger(CloneVisualCache, hid, 1)
    local effect e = AddSpecialEffectTarget(model, u, attach)
    call SaveEffectHandle(CloneVisualCache, hid, 10 + count, e)
    call SaveInteger(CloneVisualCache, hid, 1, count + 1)
    return e
endfunction

function CreateDonatEffect takes unit u, integer pid, integer donatType, integer variant returns effect
    if donatType >= WOS_COS_TYPE then
        call WOS_CosInit()
        if donatType - WOS_COS_TYPE < WOS_COS_COUNT then
            return AddSpecialEffectTarget(WOS_CosModel[donatType - WOS_COS_TYPE], u, WOS_CosAttach[donatType - WOS_COS_TYPE])
        endif
        return null
    endif
    if donatType == 1 then
        if VIPCheckLvl2(FramePlayerFirstName[pid]) or VIPCheckLvl3(FramePlayerFirstName[pid]) then
            if variant == 0 then
                return AddSpecialEffectTarget("war3mapimported\\wos_scghmx (6).mdx", u, "origin")
            elseif variant == 1 then
                return AddSpecialEffectTarget("war3mapimported\\wos_scghmx (9).mdx", u, "origin")
            elseif variant == 2 then
                return AddSpecialEffectTarget("war3mapimported\\wos_firet1_aura.mdl", u, "origin")
            endif
        elseif VIPCheckLvl1(FramePlayerFirstName[pid]) then
            return AddSpecialEffectTarget("war3mapImported\\wos_scghmx (9).mdl", u, "origin")
        endif
    elseif donatType == 2 then
        if VIPCheckLvl3(FramePlayerFirstName[pid]) then
            if variant == 0 then
                return AddSpecialEffectTarget("war3mapimported\\wos_qpanda_putong_san01.mdx", u, "origin")
            elseif variant == 1 then
                return AddSpecialEffectTarget("war3mapimported\\wos_qpanda_putong_san02.mdx", u, "origin")
            elseif variant == 2 then
                return AddSpecialEffectTarget("war3mapimported\\wos_qpanda_putong_san03.mdx", u, "origin")
            elseif variant == 3 then
                return AddSpecialEffectTarget("war3mapimported\\wos_qpanda_putong_san04.mdx", u, "origin")
            endif
        elseif VIPCheckLvl2(FramePlayerFirstName[pid]) then
            return AddSpecialEffectTarget("war3mapImported\\wos_scghmx (6).mdl", u, "origin")
        endif
    elseif donatType == 3 then
        if VIPCheckLvl3(FramePlayerFirstName[pid]) then
            if variant == 0 then
                return AddSpecialEffectTarget("war3mapImported\\wos_ncow_sfx_sharingan3tomoe.mdx", u, "origin")
            elseif variant == 1 then
                return AddSpecialEffectTarget("war3mapimported\\wos_sharin_mad.mdx", u, "origin")
            elseif variant == 2 then
                return AddSpecialEffectTarget("war3mapimported\\wos_sharin_ita.mdx", u, "origin")
            elseif variant == 3 then
                return AddSpecialEffectTarget("war3mapimported\\wos_sharin_sas.mdx", u, "origin")
            elseif variant == 4 then
                return AddSpecialEffectTarget("war3mapimported\\wos_sharin_kak.mdx", u, "origin")
            endif
        else
            return AddSpecialEffectTarget("war3mapImported\\wos_ncow_sfx_sharingan3tomoe.mdx", u, "origin")
        endif
    elseif donatType == 4 then
        return AddSpecialEffectTarget("war3mapImported\\wos_raidensymbol.mdx", u, "origin")
    endif
    return null
endfunction

function FixAura2 takes unit c returns nothing
    local integer pid
    local integer hid
    local integer donatType
    local integer variant
    local effect e
    if c == null then
        return
    endif
    set pid = GetPlayerId(GetOwningPlayer(c))
    if pid < 15 and Hero[pid] != null then
        call WOS_RegisterHeroMinimap(c, Hero[pid])
    endif
    set hid = GetHandleId(c)
    set donatType = ActiveDonatType[pid]
    set variant = ActiveDonatVariant[pid]
    if c == Hero[pid] then
        call DestroyHeroDonatEffects(pid)
        if donatType > 0 then
            set e = CreateDonatEffect(c, pid, donatType, variant)
            if donatType == 1 or donatType >= WOS_COS_TYPE then
                set AttachDonat1[pid] = e
            elseif donatType == 2 then
                set AttachDonat2[pid] = e
            elseif donatType == 3 then
                set AttachDonat3[pid] = e
            elseif donatType == 4 then
                set AttachDonat4[pid] = e
            endif
        endif
        // 09.12e: head attachment follows the hero (new hero, swap, re-pick).
        call DestroyEffect(AttachHead[pid])
        set AttachHead[pid] = null
        if ActiveHeadCos[pid] > 0 then
            call WOS_CosInit()
            set AttachHead[pid] = AddSpecialEffectTarget(WOS_CosModel[ActiveHeadCos[pid] - 1], c, WOS_CosAttach[ActiveHeadCos[pid] - 1])
        endif
    else
        call ClearCloneDonatEffect(c)
        if donatType > 0 then
            set e = CreateDonatEffect(c, pid, donatType, variant)
            if e != null then
                call SaveEffectHandle(CloneVisualCache, hid, 0, e)
            endif
        endif
        if ActiveHeadCos[pid] > 0 then
            call WOS_CosInit()
            set e = AddSpecialEffectTarget(WOS_CosModel[ActiveHeadCos[pid] - 1], c, WOS_CosAttach[ActiveHeadCos[pid] - 1])
            call SaveEffectHandle(CloneVisualCache, hid, 5, e)
        endif
    endif
    set e = null
endfunction

function FixHeroPas takes unit c returns nothing
    local integer id = GetUnitTypeId(c)
    local integer pid = GetPlayerId(GetOwningPlayer(c))
    local integer check = 0
    local integer heroHid
    local real x = GetUnitX(c)
    local real y = GetUnitY(c)
    local unit hero = Hero[pid]
    local effect e
    if hero == null then
        return
    endif
    set heroHid = GetHandleId(hero)
    if id == Okarun_ID and GetHeroLevel(hero) >= 6 then
        call AddTrackedCloneEffect(c, "war3mapimported\\wos_windwalk blood.mdx", "origin")
    elseif id == Inori_ID and GetHeroLevel(hero) >= 6 then
        if LoadInteger(hs, heroHid, SH_MODE_T) == 0 then
            if LoadInteger(hs, heroHid, SH_INORI_E_ACTIVE) == 1 then
                call AddTrackedCloneEffect(c, "war3mapimported\\Wos_InoriCrystall_atch.mdx", "hand right")
                call AddTrackedCloneEffect(c, "war3mapimported\\Wos_InoriCrystall_atch.mdx", "hand left")
            endif
        else
            call AddTrackedCloneEffect(c, "war3mapImported\\wos_file00002900.mdl", "origin")
        endif
    elseif id == AlterSaber_ID and LoadInteger(hs, heroHid, SH_SABER_W) == 1 then
        call AddTrackedCloneEffect(c, "war3mapImported\\wos_saber_attach.mdl", "weapon")
    elseif id == Harribel_ID and GetUnitAbilityLevel(hero, 'A0B0') > 0 then
        call AddTrackedCloneEffect(c, "war3mapImported\\wos_Shio_Super_Saiyan_JN_SS-2_2.mdl", "origin")
    elseif id == Kirito_ID and GetUnitAbilityLevel(hero, KiritoR_AS) > 0 then
        call AddUnitAnimationProperties(c, "alternate", true)
        call AddTrackedCloneEffect(c, "war3mapImported\\wos_aurapartblue.mdx", "origin")
        call AddTrackedCloneEffect(c, "war3mapImported\\wos_JN_22blue.mdx", "chest")
    elseif id == Tsuna_ID and LoadInteger(hs, heroHid, SH_MODE_G) == 1 then
        call AddTrackedCloneEffect(c, "war3mapImported\\wos_tsunaaura.mdl", "origin")
    elseif id == Rimuru_ID and (GetUnitAbilityLevel(c, RimuruG3_AgiBonus_ID) > 0 or GetUnitAbilityLevel(c, RimuruG3_IntBonus_ID) > 0) then
        call MyRemoveEff(AddSpecialEffectTarget("war3mapImported\\wos_BDEF (2313).mdx", c, "origin"), 15)
        call MyRemoveEff(AddSpecialEffectTarget("war3mapImported\\wos_blackwhiteaura_3.mdx", c, "origin"), 15)
    elseif id == Raiden_ID and LoadInteger(hs, heroHid, SH_RAIDEN_T) == 1 then
        call AddTrackedCloneEffect(c, "war3mapImported\\wos_JY-Shio_Super_Saiyan_JN_Zi.mdl", "origin")
        call AddUnitAnimationProperties(c, "alternate", true)
    elseif id == Natsu_ID then
        if LoadInteger(hs, heroHid, SH_MODE_G) == 1 then
            call EUTU2(EffectSpawn("war3mapImported\\wos_Raienryuu no Houkou.mdl", x, y, 1, 1, 1.35, 125), 15, 125, c)
            call EUTU2(EffectSpawn("war3mapImported\\wos_lb_hg2-E12B5.mdl", x, y, 1, 0.35, 0.5, 15), 15, 15, c)
            call EUTU2(EffectSpawn("war3mapImported\\wos_lb_hg2-E12B5.mdl", x, y, 90, 0.35, 0.4, 125), 125, 1, c)
        endif
        if GetUnitAbilityLevel(hero, NatsuF_Stats_ID) > 0 then
            call AddTrackedCloneEffect(c, "war3mapImported\\wos_by_wood_effect_order_dange_dbz_chaosaiguanghuan_1_3.mdl", "origin")
        endif
    elseif id == Erza_ID and LoadInteger(hs, heroHid, SH_Q_ARMOR_ACTIVE) == 1 and LoadInteger(hs, heroHid, SH_FIRE_ARMOR_PAS) == 1 then
        call AddTrackedCloneEffect(c, "war3mapImported\\wos_buff_fire_big2.mdx", "weapon")
    elseif id == Gojo_ID and LoadInteger(hs, heroHid, SH_GOJO_E) == 1 then
        if GetUnitAbilityLevel(hero, GojoE_ID) >= 3 then
            call EUTU2(EffectSpawn("war3mapimported\\wos_obr08 (479).mdl", x, y, GetRandomReal(0, 359), 0.5, 1.55, 1), 15, 3, c)
        endif
        call AddTrackedCloneEffect(c, "war3mapimported\\wos_GojoEye1.mdl", "origin")
    elseif id == Tomioka_ID and LoadInteger(hs, heroHid, SH_TOMIOKA_ADD_DMG) == 1 then
        call AddTrackedCloneEffect(c, "war3mapImported\\wos_aurapartblue.mdl", "origin")
    endif
    set hero = null
    set e = null
endfunction

function GetCloneSkin takes unit hero returns integer
    if GetUnitTypeId(hero) == Rimuru_ID then
        if GetUnitAbilityLevel(hero, RimuruQ3_ID) > 0 then
            return Rimuru3_ID
        elseif GetUnitAbilityLevel(hero, RimuruW2_ID) > 0 then
            return Rimuru2_ID
        endif
    endif
    return BlzGetUnitSkin(hero)
endfunction





function TransformCloneFilter takes nothing returns boolean
    local unit u = GetFilterUnit()
    local boolean result = u != TransformFilterHero /*
    */ and GetUnitTypeId(u) == TransformFilterHeroId /*
    */ and IsUnitIllusion(u)
    set u = null
    return result
endfunction
function InitTransformCloneFilter takes nothing returns nothing
    if TransformCloneFilterExpr == null then
        set TransformCloneFilterExpr = Condition(function TransformCloneFilter)
    endif
endfunction

// Replace SetIllusionColor. The original loops over 12 players although only
// GetLocalPlayer matters on each client.
function SetIllusionColor takes unit illusion, player owner returns nothing
    local player viewer = GetLocalPlayer()
    if viewer == owner or IsPlayerAlly(viewer, owner) then
        call SetUnitVertexColor(illusion, 100, 200, 255, 100)
    else
        call SetUnitVertexColor(illusion, 255, 255, 255, 255)
    endif
    set viewer = null
endfunction

// Replace FixModel. One permanent group and one cached filter replace
// CreateGroup/DestroyGroup plus enumeration of every owned summon.
function FixModel takes unit hero returns nothing
    local integer pid
    local integer revision
    local integer skin
    local integer cloneHid
    local player owner
    local unit clone

    if hero == null then
        return
    endif

    set owner = GetOwningPlayer(hero)
    set pid = GetPlayerId(owner)
    set revision = HeroCloneRevision[pid]
    set skin = GetCloneSkin(hero)
    set TransformFilterHero = hero
    set TransformFilterHeroId = GetUnitTypeId(hero)

    call GroupClear(TransformCloneEnumGroup)
    call GroupEnumUnitsOfPlayer(TransformCloneEnumGroup, owner, TransformCloneFilterExpr)

    loop
        set clone = FirstOfGroup(TransformCloneEnumGroup)
        exitwhen clone == null
        call GroupRemoveUnit(TransformCloneEnumGroup, clone)
        set cloneHid = GetHandleId(clone)

        if not LoadBoolean(CloneVisualCache, cloneHid, 2) /*
        */ or LoadInteger(CloneVisualCache, cloneHid, 3) != revision then
            call ClearCloneVisualEffects(clone)

            if BlzGetUnitSkin(clone) != skin then
                call BlzSetUnitSkin(clone, skin)
            endif

            call SetIllusionColor(clone, owner)
            call FixAura2(clone)
            call FixHeroPas(clone)
            call SaveBoolean(CloneVisualCache, cloneHid, 2, true)
            call SaveInteger(CloneVisualCache, cloneHid, 3, revision)
        endif
    endloop

    set TransformFilterHero = null
    set TransformFilterHeroId = 0
    set clone = null
    set owner = null
endfunction









function FixAura takes unit c returns nothing
    local integer pid
    local integer hid
    if c == null then
        return
    endif
    set pid = GetPlayerId(GetOwningPlayer(c))
    if c == Hero[pid] then
        set HeroCloneRevision[pid] = HeroCloneRevision[pid] + 1
        call FixAura2(c)
        call FixModel(c)
    else
        set hid = GetHandleId(c)
        call ClearCloneVisualEffects(c)
        call FixAura2(c)
        call FixHeroPas(c)
        call SaveBoolean(CloneVisualCache, hid, 2, true)
        call SaveInteger(CloneVisualCache, hid, 3, HeroCloneRevision[pid])
    endif
endfunction

function CleanupCloneVisuals takes nothing returns nothing
    local unit u = GetTriggerUnit()
    local integer hid = GetHandleId(u)
    if LoadBoolean(CloneVisualCache, hid, 2) then
        call ClearCloneVisualEffects(u)
        call FlushChildHashtable(CloneVisualCache, hid)
    endif
    set u = null
endfunction

function InitCloneVisualCleanup takes nothing returns nothing
    local trigger t = CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(t, EVENT_PLAYER_UNIT_DEATH)
    call TriggerAddAction(t, function CleanupCloneVisuals)
    set t = null
endfunction

    function GetUnitsCountInGroup takes group g3,real x,real y returns integer
    local group g = CreateGroup()
    local integer count = 0
    local unit u

    call GroupEnumUnitsInRange(g, x,y,5000, null)

    loop
        set u = FirstOfGroup(g)
        exitwhen u == null
        if IsUnitInGroup(u,g3) then 
        set count = count + 1
        endif
        call GroupRemoveUnit(g, u)
    endloop

    call DestroyGroup(g)
    set g = null
    set u = null

    return count
endfunction



//================================================================================================================================
endlibrary


//Code indented using The_Witcher's Script language Aligner
//Download the newest version and report bugs at www.hiveworkshop.com


