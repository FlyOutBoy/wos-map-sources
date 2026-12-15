globals
    framehandle WOS_ModeRoot = null
    // Checkpoint 22: live countdown in the mode selector hint.
    framehandle WOS_ModeHint = null
    integer WOS_ModeSecondsLeft = 35
    timer WOS_ModeCountdown = null
    boolean WOS_ModeStarted = false
    framehandle WOS_LoadStrip = null
    framehandle WOS_LoadButton = null
    constant real WOS_LOAD_TEXT_SCALE = 1.70
    constant real WOS_LOAD_INNER = 0.188
    constant real WOS_LOAD_ROW = 0.020
    constant real WOS_LOAD_TEAM = 0.024
    framehandle WOS_LoadCount = null
    framehandle WOS_LoadFill = null
    framehandle array WOS_LoadRow
    framehandle array WOS_LoadStatus
    boolean array WOS_LoadLeft
    boolean array WOS_LoadReady
    boolean WOS_LoadSettling = false
    timer WOS_LoadPoll = null
    timer WOS_LoadDeadline = null
    timer WOS_LoadSample = null
    // Shared sample counter. Camera readings below it are local only.
    integer WOS_LoadSamples = 0
    real WOS_LocalLastDepth = 0.0
    integer WOS_LocalChanges = 0
    integer WOS_LocalIdle = 0
    integer WOS_LocalLongestIdle = 0
    integer WOS_LocalStable = 0
    boolean WOS_InitialCameraSync = true
    framehandle array WOS_ModeButton
    dialog udg_ModeDialog
    button udg_TestButton
    button udg_NormalButton
    button udg_CaptainButton
    button udg_CaptainDraftButton
    boolean TestMode = false
    boolean CaptainMode = false
    boolean CaptainDraftMode = false
    integer PickedMode = 0
    real array poscamx 
    real array poscamy 
    texttag  ShopInfo 
    string array PlayerShopBut
    integer PlayersAmount = 0
    boolean musicenabled = false
    boolean ModeSystemsInitialized = false
    group MeraMeraEnumGroup = null
    timer CamSetupTimer = null
    integer array WOS_CameraArea
    integer array WOS_CameraWipeTarget
    timer array WOS_CameraTravelTimer
    framehandle main_frame 
    timer RegenTimer = null
    timer FullShieldEffectTimer = null
    timer FullShieldFollowTimer = null
    boolean FullShieldFollowRunning = false
    effect array ShieldEff
    unit array ShieldEffTarget
    string FullShieldEffectModel = "war3mapimported\\wos_title_shielded.mdl"
    effect array OutsideBaseInvulEff
    unit array OutsideBaseInvulEffTarget
    // Skin the title effects were attached to: a transform (skin/morph) drops
    // attachments, so a changed skin re-creates them.
    integer array ShieldEffSkin
    integer array OutsideBaseInvulEffSkin
    string OutsideBaseInvulEffectModel = "war3mapimported\\wos_title_invul.mdl"
integer KEY_PHYS_RES
integer KEY_MAG_RES
integer KEY_PATRIOT_E
integer KEY_ALUCARD_G2
integer KEY_ALUCARD_G3
integer KEY_MODE_G
integer KEY_HARI_G2
integer KEY_BLUE_EMPEROR_RES
integer KEY_ERZA_G2_TYPE
integer KEY_ERZA_G2_ACTIVE
integer KEY_T_ARMOR_ACTIVE
integer KEY_TOMIOKA_F_INVUL
integer KEY_TOMIOKA_F_DMG_ACT
integer KEY_ZERO_KAI
integer KEY_INVUL
integer KEY_SHIELD
integer KEY_GOJO_E
integer KEY_YAMAMOTO_FR
integer KEY_PATRIOT_EE
integer KEY_E_ARMOR_ACTIVE
integer KEY_DMG_B_E
integer KEY_MODE_DEF
integer KEY_INSTINCT
integer KEY_RIMURU_F
integer KEY_RT
    integer KEY_DEF_T
    integer KEY_IMM_F
endglobals
function CreateKeys takes nothing returns nothing 
set KEY_PHYS_RES         = StringHash("phys res")
set KEY_MAG_RES          = StringHash("mag res")
set KEY_PATRIOT_E        = StringHash("patriot e")
set KEY_ALUCARD_G2 = StringHash("alucard g2")
set KEY_ALUCARD_G3 = StringHash("alucard g3")
set KEY_MODE_G           = StringHash("mode g")
set KEY_HARI_G2          = StringHash("hari g 2")
set KEY_BLUE_EMPEROR_RES = StringHash("blue emperor res")
set KEY_ERZA_G2_TYPE     = StringHash("erza g2 type")
set KEY_ERZA_G2_ACTIVE   = StringHash("erza g2 active")
set KEY_T_ARMOR_ACTIVE      = StringHash("t armor active")
set KEY_TOMIOKA_F_INVUL     = StringHash("tomioka f invul")
set KEY_TOMIOKA_F_DMG_ACT   = StringHash("tomioka f dmg act")
set KEY_ZERO_KAI            = StringHash("zero kai")
set KEY_INVUL               = StringHash("invul")
set KEY_SHIELD              = StringHash("shield")
set KEY_GOJO_E              = StringHash("gojo e")
set KEY_YAMAMOTO_FR         = StringHash("yamamoto fr")
set KEY_PATRIOT_EE          = StringHash("patriot ee")
set KEY_E_ARMOR_ACTIVE      = StringHash("e armor active")
set KEY_DMG_B_E             = StringHash("dmg b e")
set KEY_MODE_DEF            = StringHash("mode def")
set KEY_INSTINCT            = StringHash("instinct")
set KEY_RIMURU_F            = StringHash("rimuru f")
set KEY_RT    = StringHash("rt")
set KEY_DEF_T = StringHash("def t")
set KEY_IMM_F = StringHash("imm f")
endfunction 

function HasFullShieldVisual takes unit u returns boolean
    local integer unitHid
    local integer playerHid
    local integer unitId

    if u == null or GetUnitTypeId(u) == 0 then
        return false
    endif
    // Invulnerable (Avul) units show only the invul title, never "Shielded".
    if GetUnitAbilityLevel(u, 'Avul') > 0 then
        return false
    endif

    set unitHid = GetHandleId(u)
    set playerHid = GetHandleId(GetOwningPlayer(u))
    set unitId = GetUnitTypeId(u)

    static if LIBRARY_ChenSpells then
        if unitId == Chen_ID and (LoadReal(ChenTable, unitHid, 6) > TimerGetElapsed(HealRegenClock)) then
            return true
        endif
    endif
    // Unit states are stored under the hero handle.
    if LoadInteger(hs, unitHid, KEY_INVUL) == 1 or LoadInteger(hs, unitHid, KEY_SHIELD) == 1 then
        return true
    endif

    // These two states are explicitly stored under the owning-player handle.
    if LoadInteger(hs, playerHid, KEY_TOMIOKA_F_INVUL) == 1 then
        return true
    endif
    if GetUnitAbilityLevel(u, 'B02G') > 0 or GetUnitAbilityLevel(u, TurboNeko_Invul_ID) > 0 then
        return true
    endif

    // Full blocks represented by buffs/abilities on the damaged unit.
    static if LIBRARY_AltairSpells then
        if GetUnitAbilityLevel(u, AltairW_ShieldBuff_ID) > 0 then
            return true
        endif
    endif
    static if LIBRARY_FrostnovaSpells then
        if GetUnitAbilityLevel(u, FrostnovaT_ShieldBuffID) > 0 then
            return true
        endif
    endif
    // Ricardo G: стойка контратаки (бафф B08C) — удар врага в неё полностью блокируется и отражается.
    static if LIBRARY_RicardoSpells then
        if GetUnitAbilityLevel(u, RicardoGuardBuff_ID) > 0 then
            return true
        endif
    endif
    if GetUnitAbilityLevel(u, AinzF_Buff0_ID) > 0 /*
    */ or GetUnitAbilityLevel(u, AlterSaberEBuff_ID) > 0 /*
    */ or GetUnitAbilityLevel(u, KyorakuR_BuffId) > 0 /*
    */ or GetUnitAbilityLevel(u, Erza3E_DamageImmune_ID) > 0 or GetUnitAbilityLevel(u, Erza3E_DamageImmune_ID) > 0 or GetUnitAbilityLevel(u, FrierenG_BuffID1) > 0 or GetUnitAbilityLevel(u, FrierenG_BuffID2) > 0 or GetUnitAbilityLevel(u, FrierenG_BuffID3) > 0 then
        return true
    endif

    if LoadInteger(hs, unitHid, KEY_PATRIOT_EE) == 1 then
        return true
    endif

    // Erza mana shield. It blocks while the channel/order and stored shield pool exist.
    if GetUnitCurrentOrder(u) == OrderId("autoharvestlumber") /*
    */ and LoadInteger(hs, unitHid, KEY_E_ARMOR_ACTIVE) == 1 /*
    */ and LoadReal(hs, unitHid, KEY_DMG_B_E) > 0.0 then
        return true
    endif

    if unitId == Gojo_ID and LoadInteger(hs, unitHid, KEY_GOJO_E) == 1 then
        return true
    endif

    if unitId == Takeshi_ID then
        if GetUnitAbilityLevel(u, TakeshiQ3_Buff_ID) > 0 /*
        */ or LoadInteger(hs, playerHid, KEY_YAMAMOTO_FR) == 1 /*
        */ or LoadInteger(hs, unitHid, KEY_DEF_T) == 1 then
            return true
        endif
    endif

    if unitId == Tsuna_ID then
        if LoadInteger(hs, unitHid, KEY_MODE_DEF) == 1 then
            return true
        endif
        /*if LoadReal(hs, unitHid, KEY_INSTINCT) > 0.0 /*
        */ and BlzGetUnitAbilityCooldownRemaining(u, FakeAbi_ID) <= 0.0 then
            return true
        endif*/
    endif

    if unitId == Rimuru_ID then
        if LoadInteger(hs, unitHid, KEY_RIMURU_F) == 1 /*
        */ or GetUnitAbilityLevel(u, RimuruQ2_Buff_ID) > 0 /*
        */ or GetUnitAbilityLevel(u, RimuruF3_Buff_ID) > 0 then
            return true
        endif
    endif

    // Cup of Tea is a full shield only while its shared cooldown is ready.
    if BlzGetUnitAbilityCooldownRemaining(u, 'A01W') <= 0.0 then
        return HasCachedItem(u, 'I00M') > 0 or HasCachedItem(u, 'I043') > 0
    endif

    return false
endfunction

// The title is a free effect, not an "origin" attachment, so hero animations never move it.
function FollowFullShieldEffects takes nothing returns nothing
    local integer i = 0
    local integer alive = 0
    local unit u
    loop
        exitwhen i == 10
        set u = ShieldEffTarget[i]
        if ShieldEff[i] != null and u != null then
            call BlzSetSpecialEffectPosition(ShieldEff[i], GetUnitX(u), GetUnitY(u), BlzGetUnitZ(u))
            if IsUnitHidden(u) then
                call BlzSetSpecialEffectAlpha(ShieldEff[i], 0)
            else
                call BlzSetSpecialEffectAlpha(ShieldEff[i], 255)
            endif
            set alive = alive + 1
        endif
        set i = i + 1
    endloop
    if alive == 0 then
        call PauseTimer(FullShieldFollowTimer)
        set FullShieldFollowRunning = false
    endif
    set u = null
endfunction

function UpdateFullShieldEffects takes nothing returns nothing
    local integer i = 0
    local unit u
    local integer skin

    loop
        exitwhen i == 10
        set u = Hero[i]
        set skin = 0
        if u != null then
            set skin = BlzGetUnitSkin(u)
        endif
        if ShieldEff[i] != null and ShieldEffSkin[i] != skin then
            call DestroyEffect(ShieldEff[i])
            set ShieldEff[i] = null
        endif
        if OutsideBaseInvulEff[i] != null and OutsideBaseInvulEffSkin[i] != skin then
            call DestroyEffect(OutsideBaseInvulEff[i])
            set OutsideBaseInvulEff[i] = null
        endif

        // Hero[i] can be replaced; never leave the old effect attached to the old unit.
        if ShieldEff[i] != null and ShieldEffTarget[i] != u then
            call DestroyEffect(ShieldEff[i])
            set ShieldEff[i] = null
            set ShieldEffTarget[i] = null
        endif

        if u != null and HasFullShieldVisual(u) then
            if ShieldEff[i] == null then
                set ShieldEff[i] = AddSpecialEffect(FullShieldEffectModel, GetUnitX(u), GetUnitY(u))
                set ShieldEffTarget[i] = u
                set ShieldEffSkin[i] = skin
                call BlzSetSpecialEffectPosition(ShieldEff[i], GetUnitX(u), GetUnitY(u), BlzGetUnitZ(u))
                if not FullShieldFollowRunning then
                    set FullShieldFollowRunning = true
                    call TimerStart(FullShieldFollowTimer, 0.03, true, function FollowFullShieldEffects)
                endif
            endif
        elseif ShieldEff[i] != null then
            call DestroyEffect(ShieldEff[i])
            set ShieldEff[i] = null
            set ShieldEffTarget[i] = null
        endif

        // Show a separate invulnerability effect only while Avul exists outside the base.
        if OutsideBaseInvulEff[i] != null and OutsideBaseInvulEffTarget[i] != u then
            call DestroyEffect(OutsideBaseInvulEff[i])
            set OutsideBaseInvulEff[i] = null
            set OutsideBaseInvulEffTarget[i] = null
        endif

        if u != null /*
        */ and GetUnitAbilityLevel(u, 'Avul') > 0 /*
        */ and not CheckCoordsInRect(gg_rct_Base, GetUnitX(u), GetUnitY(u)) then
            if OutsideBaseInvulEff[i] == null then
                set OutsideBaseInvulEff[i] = AddSpecialEffectTarget(OutsideBaseInvulEffectModel, u, "origin")
                set OutsideBaseInvulEffTarget[i] = u
                set OutsideBaseInvulEffSkin[i] = skin
            endif
        elseif OutsideBaseInvulEff[i] != null then
            call DestroyEffect(OutsideBaseInvulEff[i])
            set OutsideBaseInvulEff[i] = null
            set OutsideBaseInvulEffTarget[i] = null
        endif

        set i = i + 1
    endloop

    set u = null
endfunction

function TestComm takes nothing returns nothing
    if ModeSystemsInitialized then
        return
    endif
    set ModeSystemsInitialized = true
    call WUI_ShowTestHelp(TestMode)
endfunction

function MusicInit takes nothing returns nothing
    local timer expired = GetExpiredTimer()
    if expired != null then
        call DestroyTimer(expired)
    endif
    if musicenabled then
        set expired = null
        return
    endif

    // РЎРЅР°С‡Р°Р»Р° СЃС‚Р°РЅРґР°СЂС‚РЅР°СЏ РјСѓР·С‹РєР° РєР°СЂС‚С‹ РґР»СЏ РІСЃРµС… РєР»РёРµРЅС‚РѕРІ.
    call StopMusic(false)
    call ClearMapMusic()
    call SetMapMusic("war3mapImported\\King Gnu - SPECIALZ.mp3", false, 0)
    call PlayMusic("war3mapImported\\King Gnu - SPECIALZ.mp3")

    set musicenabled = true
    set expired = null
endfunction
// The frame selector and timeout use one authoritative mode transition.
function WOS_SelectMode takes integer mode returns nothing
    if PickedMode != 0 or mode < 1 or mode > 4 then
        return
    endif
    set PickedMode = mode
    if WOS_LoadStrip != null then
        call BlzFrameSetVisible(WOS_LoadStrip, false)
    endif
    set TestMode = mode == 2
    call SaveSystem_RefreshUIProfile()
    set CaptainMode = mode == 3
    set CaptainDraftMode = mode == 4
    set CaptainDraftPreRoundUnlimitedSwap = CaptainDraftMode
    if TestMode then
        static if LIBRARY_DamageStats then
            static if DAMAGE_STATS_ENABLED then
                call DamageStatsEnableForTest()
            endif
        endif
        call TestComm()
    elseif CaptainMode then
        call PlayersMsg("Player Pick Mode activated", 1)
    elseif CaptainDraftMode then
        call PlayersMsg("Captain Draft Mode activated", 1)
        call CaptainDraft_PlayConfiguredSound(CaptainDraftSoundModeStart)
    else
    endif
    if WOS_ModeRoot != null then
        call BlzFrameSetVisible(WOS_ModeRoot, false)
    endif
    if PlayersAmount < 2 then
        call TimerStart(CreateTimer(), 1.00, false, function MusicInit)
    endif
    call SetFloatGameState(GAME_STATE_TIME_OF_DAY, 8.00)
    call Map_Start()
    if CaptainDraftMode then
        call CaptainDraft_StartFirstSideVote()
    endif
endfunction

function WOS_ModeHintText takes nothing returns string
    return WUI_TEXT + "Host selects a mode - Normal in |r" + WUI_GOLD + I2S(WOS_ModeSecondsLeft) + "s|r"
endfunction

function WOS_ModeCountdownTick takes nothing returns nothing
    set WOS_ModeSecondsLeft = IMaxBJ(0, WOS_ModeSecondsLeft - 1)
    if PickedMode != 0 or WOS_ModeSecondsLeft <= 0 then
        call PauseTimer(WOS_ModeCountdown)
    endif
    if WOS_ModeHint != null then
        call BlzFrameSetText(WOS_ModeHint, WOS_ModeHintText())
    endif
endfunction

function CheckPickedMode takes nothing returns nothing
    call DestroyTimer(GetExpiredTimer())
    call WOS_SelectMode(1)
endfunction

function WOS_ModeFrameClick takes nothing returns nothing
    local integer i = 0
    if GetTriggerPlayer() != Player(0) then
        call WUI_ReleaseClickFocus()
        return
    endif
    loop
        exitwhen i >= 4
        if BlzGetTriggerFrame() == WOS_ModeButton[i] then
            if i == 0 then
                call WOS_SelectMode(1)
            elseif i == 1 then
                call WOS_SelectMode(3)
            elseif i == 2 then
                call WOS_SelectMode(4)
            else
                call WOS_SelectMode(2)
            endif
            call WUI_ReleaseClickFocus()
            return
        endif
        set i = i + 1
    endloop
    call WUI_ReleaseClickFocus()
endfunction

// Checkpoint 20: real sizes (no parent scale), flush gold frames. Every
// button's visible frame is exactly its clickable rectangle.
function WOS_CreateModeSelector takes nothing returns nothing
    local integer i = 0
    local string caption
    local framehandle panel
    local framehandle title
    local trigger events = CreateTrigger()
    set WOS_ModeRoot = WUI_Passive("WOSModeSelector", WUI_GetRoot())
    call WUI_RegisterModal(WOS_ModeRoot)
    call BlzFrameSetLevel(WOS_ModeRoot, 30)
    set panel = WUI_Window("WOSModePanel", WOS_ModeRoot, 1, 0)
    call WUI_Place(panel, 0.400, 0.330, 0.330, 0.300)
    set title = WUI_OrnateBorder("WOSModeMetal", panel, 0.030)
    set title = BlzCreateFrameByType("TEXT", "WOSModeTitle", panel, "", 0)
    call WUI_Place(title, 0.400, 0.452, 0.280, 0.022)
    call BlzFrameSetScale(title, 1.45)
    call BlzFrameSetTextAlignment(title, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
    call BlzFrameSetText(title, WUI_GOLD + "CHOOSE GAME MODE|r")
    call BlzFrameSetEnable(title, false)
    set title = BlzCreateFrameByType("TEXT", "WOSModeHint", panel, "", 0)
    set WOS_ModeHint = title
    call WUI_Place(title, 0.400, 0.431, 0.280, 0.016)
    call BlzFrameSetScale(title, 1.05)
    call BlzFrameSetTextAlignment(title, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
    call BlzFrameSetText(title, WOS_ModeHintText())
    call BlzFrameSetEnable(title, false)
    set title = WUI_Divider("WOSModeDivider", panel, 0.400, 0.418, 0.240, false)
    loop
        exitwhen i >= 4
        if i == 0 then
            set caption = "Normal Mode"
        elseif i == 1 then
            set caption = "Player Pick Mode"
        elseif i == 2 then
            set caption = "Captain Draft Mode"
        else
            set caption = "Test Mode"
        endif
        set WOS_ModeButton[i] = WUI_TextButton("WOSModeButton" + I2S(i), panel, caption, 0.264, 0.040)
        call WUI_Place(WOS_ModeButton[i], 0.400, 0.386 - I2R(i) * 0.054, 0.264, 0.040)
        call WUI_SetButtonTextScale(WOS_ModeButton[i], 1.35)
        call BlzTriggerRegisterFrameEvent(events, WOS_ModeButton[i], FRAMEEVENT_CONTROL_CLICK)
        if GetLocalPlayer() != Player(0) then
            call BlzFrameSetEnable(WOS_ModeButton[i], false)
        endif
        set i = i + 1
    endloop
    call TriggerAddAction(events, function WOS_ModeFrameClick)
    // Allocate/register on every client; only Player 1 sees the selector.
    if PickedMode != 0 or GetLocalPlayer() != Player(0) then
        call BlzFrameSetVisible(WOS_ModeRoot, false)
    endif
    set panel = null
    set title = null
    set events = null
endfunction

function MeraMeraNoMi takes unit hero returns nothing
local unit target = null
local player owner = null
local real pct = MeraMera_MaxHpDamage
local real dmg = 0
local integer src = 'I02G'
local integer id = GetPlayerId(GetOwningPlayer(hero))
if HasCachedItem(hero, MeraMeraEvolved_ID) > 0 then // Evolved aura bonuses
set pct = pct + MeraMeraEvolved_MaxHpDamageBonus
set src = MeraMeraEvolved_ID
endif
set dmg = MeraMera_Damage + (GetUnitState(hero,UNIT_STATE_MAX_LIFE)*(pct/100))
if src == MeraMeraEvolved_ID then
set dmg = dmg + MeraMeraEvolved_DamageBonus
if dmg > MeraMera_MaxDamage + MeraMeraEvolved_MaxDamageBonus then
set dmg = MeraMera_MaxDamage + MeraMeraEvolved_MaxDamageBonus
endif
elseif dmg> MeraMera_MaxDamage then 
set dmg = MeraMera_MaxDamage
endif
if MeraMeraDummy[id] == null then 
set MeraMeraDummy[id] = CreateUnit( Player( id ), 'h0C9', GetRectCenterX( gg_rct_Caster ), GetRectCenterY( gg_rct_Caster ), 0 )
call UnitAddAbility(MeraMeraDummy[id], 'A0GG')
call SetUnitAbilityLevel(MeraMeraDummy[id], 'A0GG', 1)
endif
if hero == null or GetWidgetLife(hero) <= 2 or IsUnitType(hero,UNIT_TYPE_DEAD) then
return
endif
set owner = GetOwningPlayer(hero)
if MeraMeraEnumGroup == null then
set MeraMeraEnumGroup = CreateGroup()
else
call GroupClear(MeraMeraEnumGroup)
endif
call GroupEnumUnitsInRange(MeraMeraEnumGroup,GetUnitX(hero),GetUnitY(hero),MeraMera_Aoe,null)
loop
set target = FirstOfGroup(MeraMeraEnumGroup)
exitwhen target == null
call GroupRemoveUnit(MeraMeraEnumGroup,target)
if IsUnitEnemy(target,owner) and GetWidgetLife(target) > 0.405 and not IsUnitType(target,UNIT_TYPE_DEAD) and GetUnitAbilityLevel(target,'Avul') == 0 and GetUnitAbilityLevel(target,'B02T')<1 then
call DamageSource(src)
call dmgmag(hero,target,dmg)
call SetUnitFacing(MeraMeraDummy[id], GAngle(MeraMeraDummy[id], target) * bj_RADTODEG)
call IssueTargetOrder(MeraMeraDummy[id], "curse", target)        
call DestroyEffect(AddSpecialEffectTarget("war3mapimported\\wos_t_immolationreddamage.mdl",target,"origin"))
endif
endloop
set owner = null
set target = null
endfunction

function Regen takes nothing returns nothing
    local integer i = 0
    local unit u
    local real x
    local real y
     local real z  = 650
    
    loop
        exitwhen i == 10
        if IsActivePlayerSlot(i) then
        set u = Hero[i]        
        if u != null and Leave[i] == 0 then
            set x = GetUnitX(u)
            set y = GetUnitY(u)
            if GetUnitTypeId(u) == Toji_ID then
                call TojiStartZeroMana(u)
            endif
        //    if GetUnitTypeId(u)== Toji_ID and GetHeroInt(u,true)>0 then 
        //call SetHeroInt(u,GetHeroInt(u,true)-GetHeroInt(u,true),true)
       // endif
       // if GetUnitTypeId(u)== Toji_ID and GetUnitState(u,UNIT_STATE_MAX_MANA)>0 then 
       // call BlzSetUnitMaxMana(u,1)
       // call SetUnitState(u,UNIT_STATE_MANA,999)
        //call UnitAddAbility(u,'A0HF')
       // endif
       // call FixModel(u)
       if CondArena == 0 then
                if not CheckCoordsInRect(gg_rct_Base, x, y) then
                    call SetUnitPosition(u, GetRectCenterX(gg_rct_Pick), GetRectCenterY(gg_rct_Pick))
                endif
                call LearnHeroSpells(u)
                static if LIBRARY_ChenSpells then
                    call Chen_Request(u)
                endif
               // call DebuffClear(u)
                if GetUnitAbilityLevel(u, 'Avul') == 0 then
                    call UnitAddAbility(u, 'Avul')
                endif
                else
       if HasCachedItem(u,'I02G') > 0 or HasCachedItem(u,MeraMeraEvolved_ID) > 0 then
        call MeraMeraNoMi(u)
       endif
          if AinzF_HasHpRegenBuff(u) then
            call SetHpCurrent2Quiet(u,u,15)
        endif
        
       if GetUnitAbilityLevel(u,'A0F9')>0 and BlzGetUnitAbilityCooldownRemaining(u,'A0F9')==0 then 
        call SetHpCurrent2Quiet(u,u,ElixirOfLife_HpRegen)
       endif
       if GetUnitAbilityLevel(u,'B01P')> 0 then 
        call SetHpCurrent2Quiet(u,u,DarkHolyGrail_HpRegen)
        call SetMpCurrentQuiet(u,DarkHolyGrail_MpRegen)
        elseif GetUnitAbilityLevel(u,'B013')> 0 then 
        call SetHpCurrent2Quiet(u,u,HolyGrail_HpRegen)
        call SetMpCurrentQuiet(u,HolyGrail_MpRegen)
        endif
        endif
        
        endif
        endif
        set i = i + 1
    endloop
   
   
    set u = null
endfunction
function WOS_MinimapSummon takes nothing returns nothing
    local unit u = GetSummonedUnit()
    local integer pid = GetPlayerId(GetOwningPlayer(u))
    if pid < 15 and IsUnitIllusion(u) and Hero[pid] != null then
        call WOS_RegisterHeroMinimap(u, Hero[pid])
        if GetUnitTypeId(u) == GetUnitTypeId(Hero[pid]) then
            call SetUnitMoveSpeed(u, GetUnitMoveSpeed(Hero[pid]))
        endif
    endif
    set u = null
endfunction

function WOS_CameraRect takes integer area returns rect
    if area == 1 then
        return gg_rct_Base
    elseif area == 2 then
        return gg_rct_Arena
    elseif area == 3 then
        return gg_rct_Cage
    endif
    return null
endfunction

function WOS_FinishCameraTravel takes nothing returns nothing
    local timer expired = GetExpiredTimer()
    local integer pid = 0
    loop
        exitwhen pid >= 10
        if WOS_CameraTravelTimer[pid] == expired then
            call WOS_MiniSetArea(pid, WOS_CameraWipeTarget[pid], WOS_CameraRect(WOS_CameraWipeTarget[pid]))
            set WOS_CameraWipeTarget[pid] = 0
            exitwhen true
        endif
        set pid = pid + 1
    endloop
    set expired = null
endfunction

function WOS_UpdateArenaCamera takes integer pid returns nothing
    local unit u = Hero[pid]
    local integer area = 0
    local rect r = null
    local real x = 0.00
    local real y = 0.00
    local boolean travel
    // Slots 1-10 with a hero: camera bounds + zoomed minimap follow where the hero is
    // (2026-11-12). Dead -> arena; base -> base; Kenjaku Prison Realm (gg_rct_Cage) -> cage;
    // arena -> arena. Anywhere else (pick, test/train areas) and observers: whole map, no lock.
    if pid < 10 and u != null and GetUnitTypeId(u) != 0 then
        set x = GetUnitX(u)
        set y = GetUnitY(u)
        if IsUnitType(u, UNIT_TYPE_DEAD) or GetWidgetLife(u) <= 0.405 then
            set area = 2
        elseif CheckCoordsInRect(gg_rct_Cage, x, y) then
            set area = 3
        elseif CheckCoordsInRect(gg_rct_Base, x, y) then
            set area = 1
        elseif CheckCoordsInRect(gg_rct_Arena, x, y) then
            set area = 2
        endif
    endif
    if WOS_CameraWipeTarget[pid] != 0 and WOS_CameraWipeTarget[pid] != area then
        call PauseTimer(WOS_CameraTravelTimer[pid])
        set WOS_CameraWipeTarget[pid] = 0
        call WUI_CancelAreaWipe(pid)
    endif
    if WOS_CameraArea[pid] != area then
        // 10.12: the round transition (wipe veil + camera flight) is on by default;
        // Settings -> "Round transition" OFF (WUI_RoundWipeOffOf, synced) snaps the camera.
        set travel = not WUI_RoundWipeOffOf[pid] and area > 0 and area <= 2 and WOS_CameraArea[pid] > 0 and WOS_CameraArea[pid] <= 2 and not IsUnitType(u, UNIT_TYPE_DEAD) and GetWidgetLife(u) > 0.405
        set WOS_CameraArea[pid] = area
        set r = WOS_CameraRect(area)
        if r != null and not CheckCoordsInRect(r, x, y) then
            set x = GetRectCenterX(r)
            set y = GetRectCenterY(r)
        endif
        if travel then
            call WUI_PlayAreaWipe(pid)
            if WOS_CameraTravelTimer[pid] == null then
                set WOS_CameraTravelTimer[pid] = CreateTimer()
            endif
            set WOS_CameraWipeTarget[pid] = area
            // The old area bounds would clamp the pan before it reaches the new zone.
            if GetLocalPlayer() == Player(pid) then
                call SetCameraBoundsToRect(bj_mapInitialCameraBounds)
            endif
            call PanCameraToTimedForPlayer(Player(pid), x, y, WUI_AREA_TRANSITION_TIME)
            call TimerStart(WOS_CameraTravelTimer[pid], WUI_AREA_TRANSITION_TIME, false, function WOS_FinishCameraTravel)
        else
            call WOS_MiniSetArea(pid, area, r)
            if u != null and GetUnitTypeId(u) != 0 then
                call PanCameraToTimedForPlayer(Player(pid), x, y, 0.0)
            endif
        endif
    endif
    set u = null
    set r = null
endfunction

function CamSetup takes nothing returns nothing
    local integer i = 0
    local unit u
    local real x
    local real y
    loop
        exitwhen i == 15
        if IsActivePlayerSlot(i) or IsActiveObserverSlot(i) then
            call WOS_UpdateArenaCamera(i)
            set u = Hero[i]
            if u != null and Leave[i] == 0 and CondArena != 0 and not IsUnitType(u, UNIT_TYPE_DEAD) then
                set x = GetUnitX(u)
                set y = GetUnitY(u)
                if CheckCoordsInRect(gg_rct_Arena, x, y) or CheckCoordsInRect(gg_rct_Cage, x, y) then
                    if SR3(u, poscamx[i], poscamy[i]) > 75 then
                        set poscamx[i] = x
                        set poscamy[i] = y
                        if PlayerVision[i] != null then
                            call DestroyFogModifier(PlayerVision[i])
                        endif
                        set PlayerVision[i] = CreateFogModifierRadius(Player(i), FOG_OF_WAR_VISIBLE, x, y, 1800, true, false)
                        call FogModifierStart(PlayerVision[i])
                    endif
                elseif PlayerVision[i] != null then
                    call DestroyFogModifier(PlayerVision[i])
                    set PlayerVision[i] = null
                endif
            elseif PlayerVision[i] != null then
                call DestroyFogModifier(PlayerVision[i])
                set PlayerVision[i] = null
            endif
            // Re-apply only when the engine actually changed the field: a 0 s field set every
            // 0.20 s interrupted the smooth F1 / double-click camera pan to the hero.
            if GetLocalPlayer() == Player(i) then
                if RAbsBJ(GetCameraField(CAMERA_FIELD_TARGET_DISTANCE) - CameraSetup[i]) > 1.0 then
                    call SetCameraField(CAMERA_FIELD_TARGET_DISTANCE, CameraSetup[i], 0)
                endif
                if GetCameraField(CAMERA_FIELD_FARZ) < 49999.0 then
                    call SetCameraField(CAMERA_FIELD_FARZ, 50000, 0)
                endif
            endif
        elseif PlayerVision[i] != null then
            call DestroyFogModifier(PlayerVision[i])
            set PlayerVision[i] = null
        endif
        set i = i + 1
    endloop
    if WOS_InitialCameraSync and FRAME_CamSlider != null then
        set WOS_InitialCameraSync = false
        call TimerStart(WOS_CamEchoGuard, 1.50, false, null)
        call WUI_FrameSetValue(FRAME_CamSlider, CameraSetup[GetPlayerId(GetLocalPlayer())])
    endif
    call WOS_UpdateHeroMinimap()
    set u = null
endfunction
// The roster stays visible through mode selection. Only synced events update
// the totals. A leave event can precede the slot state change in the engine.
function WOS_LoadRefresh takes nothing returns nothing
    local integer pid = 0
    local integer total = 0
    local integer ready = 0
    if WOS_LoadStrip == null or PickedMode != 0 then
        return
    endif
    loop
        exitwhen pid >= 10
        if WOS_LoadStatus[pid] != null and not WOS_LoadLeft[pid] then
            set total = total + 1
            if WOS_LoadReady[pid] then
                set ready = ready + 1
                call WUI_ThemeText(WOS_LoadStatus[pid], "|cff80e3b1READY|r")
            elseif WOS_ModeStarted then
                call WUI_ThemeText(WOS_LoadStatus[pid], "|cffffb18aTIMEOUT|r")
            else
                call WUI_ThemeText(WOS_LoadStatus[pid], WUI_GOLD + "LOADING|r")
            endif
        endif
        set pid = pid + 1
    endloop
    call WUI_ThemeText(WOS_LoadCount, WUI_TEXT + I2S(ready) + " / " + I2S(total) + "  READY|r")
    call BlzFrameSetVisible(WOS_LoadFill, ready > 0)
    if ready > 0 then
        call BlzFrameSetSize(WOS_LoadFill, WOS_LOAD_INNER * I2R(ready) / I2R(total), 0.003)
    endif
    call BlzFrameSetVisible(WOS_LoadStrip, total > 0)
endfunction

function WOS_LoadMark takes integer pid returns nothing
    if not WOS_LoadSettling or WOS_ModeStarted or not IsActivePlayerSlot(pid) or WOS_LoadReady[pid] or WOS_LoadLeft[pid] then
        return
    endif
    set WOS_LoadReady[pid] = true
    call WOS_LoadRefresh()
    if WOS_LoadButton != null and GetLocalPlayer() == Player(pid) then
        call BlzFrameSetVisible(WOS_LoadButton, false)
    endif
endfunction

function WOS_LoadLeave takes nothing returns nothing
    local integer pid = GetPlayerId(GetTriggerPlayer())
    if WOS_LoadStatus[pid] != null and PickedMode == 0 then
        set WOS_LoadLeft[pid] = true
        call WUI_ThemeText(WOS_LoadStatus[pid], "|cffc1c7d1LEFT|r")
        call BlzFrameSetAlpha(WOS_LoadRow[pid], 155)
        call WOS_LoadRefresh()
    endif
endfunction

function WOS_LoadSync takes nothing returns nothing
    if BlzGetTriggerSyncData() == "1" then
        call WOS_LoadMark(GetPlayerId(GetTriggerPlayer()))
    endif
endfunction

// CONTROL_CLICK already arrives on every client. No mouse-move traffic.
function WOS_LoadClick takes nothing returns nothing
    call WOS_LoadMark(GetPlayerId(GetTriggerPlayer()))
    call WUI_ReleaseClickFocus()
endfunction

function WOS_LoadText takes string name, framehandle parent, real x, real y, real width, real scale, string value returns framehandle
    local framehandle text = BlzCreateFrameByType("TEXT", name, parent, "", 0)
    call WUI_Pin(text, parent, x, y, width / scale, 0.016 / scale)
    call BlzFrameSetScale(text, scale)
    call BlzFrameSetTextAlignment(text, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_LEFT)
    call BlzFrameSetEnable(text, false)
    call WUI_ThemeText(text, value)
    return text
endfunction

function WOS_LoadBand takes string name, framehandle parent, real y, real height, string texture returns framehandle
    local framehandle band = BlzCreateFrameByType("BACKDROP", name, parent, "", 0)
    call WUI_Pin(band, parent, 0.000, y, WOS_LOAD_INNER, height)
    call WUI_ThemeTexture(band, texture, 0, true)
    call BlzFrameSetEnable(band, false)
    return band
endfunction

function WOS_LoadPlayerRow takes integer pid, integer row, real y returns nothing
    local string texture = "UI\\WOS\\row-a.blp"
    local string nick = GetPlayerName(Player(pid))
    local real scale = 0.84
    local framehandle part
    // Same themed bindings on all clients, only the highlight varies by viewer.
    if GetLocalPlayer() == Player(pid) then
        set texture = "UI\\WOS\\row-self.blp"
    elseif ModuloInteger(row, 2) == 1 then
        set texture = "UI\\WOS\\row-b.blp"
    endif
    set WOS_LoadRow[pid] = WOS_LoadBand("WOSLoadRow", WOS_LoadStrip, y, WOS_LOAD_ROW - 0.001, texture)
    set part = BlzCreateFrameByType("BACKDROP", "WOSLoadColor", WOS_LoadRow[pid], "", pid)
    call WUI_Pin(part, WOS_LoadRow[pid], -0.089, 0.000, 0.002, 0.012)
    call BlzFrameSetTexture(part, "ReplaceableTextures\\TeamColor\\TeamColor0" + I2S(pid) + ".blp", 0, true)
    call BlzFrameSetEnable(part, false)
    if GetVisualLength(nick) > 16 then
        set scale = 0.70
    endif
    set part = WOS_LoadText("WOSLoadName", WOS_LoadRow[pid], -0.019, 0.000, 0.128, scale, WUI_TEXT + nick + "|r")
    set WOS_LoadStatus[pid] = WOS_LoadText("WOSLoadStatus", WOS_LoadRow[pid], 0.068, 0.000, 0.042, 0.68, "")
    call BlzFrameSetTextAlignment(WOS_LoadStatus[pid], TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_RIGHT)
    set part = null
endfunction

function WOS_CreateLoadStrip takes nothing returns nothing
    local integer pid = 0
    local integer team = 0
    local integer rows = 0
    local real height = 0.039
    local real y
    local framehandle part
    local trigger clicks = CreateTrigger()
    // Reserve a header only for teams with players. The tallest roster fits
    // beside the mode panel even at 4:3 (x .014-.218, y .193-.480).
    loop
        exitwhen pid >= 10
        if ModuloInteger(pid, 5) == 0 then
            set rows = 0
        endif
        if IsActivePlayerSlot(pid) then
            if rows == 0 then
                set height = height + WOS_LOAD_TEAM
            endif
            set rows = rows + 1
            set height = height + WOS_LOAD_ROW
        endif
        set pid = pid + 1
    endloop
    set WOS_LoadStrip = WUI_Window("WOSLoadStrip", WUI_GetRoot(), 28, 0)
    call WUI_Place(WOS_LoadStrip, 0.116, 0.480 - height * 0.50, 0.204, height)
    call BlzFrameSetEnable(WOS_LoadStrip, false)
    set part = WUI_OrnateBorder("WOSLoadMetal", WOS_LoadStrip, 0.022)
    set y = height * 0.50
    set part = WOS_LoadText("WOSLoadTitle", WOS_LoadStrip, -0.047, y - 0.015, 0.088, 0.94, WUI_GOLD + "PLAYERS|r")
    set WOS_LoadCount = WOS_LoadText("WOSLoadCount", WOS_LoadStrip, 0.046, y - 0.007, 0.090, 0.79, "")
    call BlzFrameSetTextAlignment(WOS_LoadCount, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_RIGHT)
    set part = WOS_LoadBand("WOSLoadTrack", WOS_LoadStrip, y - 0.028, 0.003, "UI\\WOS\\bar-back.blp")
    set WOS_LoadFill = BlzCreateFrameByType("BACKDROP", "WOSLoadFill", part, "", 0)
    call BlzFrameSetPoint(WOS_LoadFill, FRAMEPOINT_LEFT, part, FRAMEPOINT_LEFT, 0.000, 0.000)
    call WUI_ThemeTexture(WOS_LoadFill, "UI\\WOS\\bar-dmg.blp", 0, true)
    call BlzFrameSetEnable(WOS_LoadFill, false)
    set y = y - 0.043
    loop
        exitwhen team >= 2
        set pid = team * 5
        set rows = 0
        loop
            exitwhen pid >= team * 5 + 5
            if IsActivePlayerSlot(pid) then
                if rows == 0 then
                    if team == 0 then
                        set part = WOS_LoadBand("WOSLoadTeamRed", WOS_LoadStrip, y, 0.018, "UI\\WOS\\team-red.blp")
                        set part = WOS_LoadText("WOSLoadTeam", part, 0.000, 0.000, 0.178, 0.76, "|cffff8989TEAM 1|r   " + WUI_TEXT + "Wos Enjoyers|r")
                    else
                        set part = WOS_LoadBand("WOSLoadTeamBlue", WOS_LoadStrip, y, 0.018, "UI\\WOS\\team-blue.blp")
                        set part = WOS_LoadText("WOSLoadTeam", part, 0.000, 0.000, 0.178, 0.76, "|cff87bbffTEAM 2|r   " + WUI_TEXT + "Wos Haters|r")
                    endif
                    set y = y - WOS_LOAD_TEAM
                endif
                call WOS_LoadPlayerRow(pid, rows, y)
                set rows = rows + 1
                set y = y - WOS_LOAD_ROW
            endif
            set pid = pid + 1
        endloop
        set team = team + 1
    endloop
    call WOS_LoadRefresh()
    if PickedMode != 0 then
        call BlzFrameSetVisible(WOS_LoadStrip, false)
    endif
    // 15.12: plate twice the old 0.105 x 0.028, caption scaled to match.
    set WOS_LoadButton = WUI_TextButton("WOSLoadReady", WUI_GetRoot(), "LOADING...", 0.210, 0.056)
    call WUI_Place(WOS_LoadButton, 0.400, 0.315, 0.210, 0.056)
    call WUI_SetButtonTextScale(WOS_LoadButton, WOS_LOAD_TEXT_SCALE)
    call BlzFrameSetLevel(WOS_LoadButton, 28)
    call BlzFrameSetEnable(WOS_LoadButton, false)
    call BlzTriggerRegisterFrameEvent(clicks, WOS_LoadButton, FRAMEEVENT_CONTROL_CLICK)
    call TriggerAddAction(clicks, function WOS_LoadClick)
    if not IsActivePlayerSlot(GetPlayerId(GetLocalPlayer())) or WOS_ModeStarted or WOS_LoadReady[GetPlayerId(GetLocalPlayer())] then
        call BlzFrameSetVisible(WOS_LoadButton, false)
    endif
    set part = null
    set clicks = null
endfunction

// JASS has no native FPS counter. Sample progress of a short local camera
// interpolation beyond the map, without touching zoom, target or orientation.
// Only the sender's sync message can affect shared readiness.
function WOS_SampleLoad takes nothing returns nothing
    local integer pid = GetPlayerId(GetLocalPlayer())
    local real depth = GetCameraField(CAMERA_FIELD_FARZ)
    local real pulse
    set WOS_LoadSamples = WOS_LoadSamples + 1
    // 15.12: READY breathes (alpha + caption size, ~1.2 s period) so the player
    // sees it is the button to press. Presentation only, no handles created.
    if WOS_LoadButton != null then
        set pulse = 0.5 + 0.5 * Sin(WOS_LoadSamples * 0.1653)
        call BlzFrameSetAlpha(WOS_LoadButton, 150 + R2I(105.0 * pulse))
        call WUI_SetButtonTextScale(WOS_LoadButton, WOS_LOAD_TEXT_SCALE + 0.18 * pulse)
    endif
    if RAbsBJ(depth - WOS_LocalLastDepth) > 0.01 then
        set WOS_LocalChanges = WOS_LocalChanges + 1
        set WOS_LocalIdle = 0
    else
        set WOS_LocalIdle = WOS_LocalIdle + 1
        set WOS_LocalLongestIdle = IMaxBJ(WOS_LocalLongestIdle, WOS_LocalIdle)
    endif
    set WOS_LocalLastDepth = depth
    if ModuloInteger(WOS_LoadSamples, 32) != 0 then
        return
    endif
    if WOS_LocalChanges >= 18 and WOS_LocalLongestIdle <= 5 then
        set WOS_LocalStable = WOS_LocalStable + 1
    else
        set WOS_LocalStable = 0
    endif
    // 15.12: no "flat camera" fallback any more. A freeze also leaves the far
    // plane unchanged, so it used to count as ready. Readiness is now only two
    // smooth seconds in a row, the READY click, or the shared 60 s deadline.
    if IsActivePlayerSlot(pid) and not WOS_LoadReady[pid] and WOS_LocalStable >= 2 then
        call BlzSendSyncData("WOSRDY", "1")
    endif
    set WOS_LocalChanges = 0
    set WOS_LocalIdle = 0
    set WOS_LocalLongestIdle = 0
    if ModuloInteger(WOS_LoadSamples, 64) == 0 then
        call SetCameraField(CAMERA_FIELD_FARZ, 50128.0, 1.0)
    else
        call SetCameraField(CAMERA_FIELD_FARZ, 50000.0, 1.0)
    endif
endfunction

// Required mode/pick timers must not depend on optional camera/UI setup.
function WOS_BeginModeSelection takes nothing returns nothing
    if WOS_ModeStarted then
        return
    endif
    set WOS_ModeStarted = true
    call PauseTimer(WOS_LoadPoll)
    call DestroyTimer(WOS_LoadPoll)
    call PauseTimer(WOS_LoadDeadline)
    call DestroyTimer(WOS_LoadDeadline)
    if WOS_LoadSample != null then
        call PauseTimer(WOS_LoadSample)
        call DestroyTimer(WOS_LoadSample)
        call SetCameraField(CAMERA_FIELD_FARZ, 50000.0, 0.0)
    endif
    if WOS_LoadButton != null then
        call BlzFrameSetVisible(WOS_LoadButton, false)
    endif
    call TimerStart(CreateTimer(), 35.00, false, function CheckPickedMode)
    set WOS_ModeCountdown = CreateTimer()
    call TimerStart(WOS_ModeCountdown, 1.00, true, function WOS_ModeCountdownTick)
    call WUI_OnReady(function WOS_CreateModeSelector)
    call WOS_LoadRefresh()
endfunction

function WOS_ModeDelayExpired takes nothing returns nothing
    local integer pid = 0
    local boolean everyone = true
    if WOS_ModeStarted or not WOS_PickPrebuilt or not WUI_StartupComplete() then
        return
    endif
    if not WOS_LoadSettling then
        set WOS_LoadSettling = true
        if WOS_LoadButton != null then
            call WUI_SetButtonText(WOS_LoadButton, "READY")
            call BlzFrameSetEnable(WOS_LoadButton, true)
        endif
        set WOS_LocalLastDepth = GetCameraField(CAMERA_FIELD_FARZ)
        call SetCameraField(CAMERA_FIELD_FARZ, 50128.0, 1.0)
        set WOS_LoadSample = CreateTimer()
        call TimerStart(WOS_LoadSample, 0.03125, true, function WOS_SampleLoad)
    endif
    loop
        exitwhen pid >= 10
        if IsActivePlayerSlot(pid) then
            if not WOS_LoadReady[pid] then
                set everyone = false
            endif
        endif
        set pid = pid + 1
    endloop
    if everyone then
        call WOS_BeginModeSelection()
    endif
endfunction

function InitTrig_ModeDialog takes nothing returns nothing
    local trigger t = CreateTrigger()
    local trigger minimapSummon = CreateTrigger()
    local real x  
    local real y 
    local real z  = 650
    local integer i = 0
    local integer k2 = 0
    local real r = 200
local real r2 = 265
local real a = 270 *bj_DEGTORAD
local real fly = 300
local real scale = 20
    // 10 s: the pick window and status bar are now prebuilt before the selector.
    call TimerStart(WOS_LoadPoll, 0.25, true, function WOS_ModeDelayExpired)
    call WOS_PickPrebuild()
                set main_frame = BlzCreateFrameByType("BACKDROP", "SS", WUI_GetRoot(), "", 0)
                call WUI_RegisterHeroLayer(main_frame)
             //   call BlzFrameSetAbsPoint(frame_pas1[k2], FRAMEPOINT_CENTER, 0.055, 0.18)
            //    call BlzFrameSetSize(frame_pas1[k2], 0.135, 0.035)
// Permanent instruction texttags are now in the scrollable TestMode panel.
// HUD "+N" = next round gold (lumber); round 1 ends with 2000 + 2 * 250.
set k2 = 2500
set i = 0
loop
exitwhen i == 15
set CameraSetup[i] = BaseCam
// A camera distance loaded from the player's settings file wins over the default.
if WUI_SavedCamera[i] > 0 then
    set CameraSetup[i] = WUI_SavedCamera[i]
endif
set Shop_Active[i] = false
call WUI_SetShopRmb(i, false)
set PlayerShopBut[i] = "TAB"
set Hero[i] = null
  if IsActivePlayerSlot(i) then
//call SaveSystem_PrintStats(Player(i))
set PlayersAmount = PlayersAmount + 1
call SetPlayerState(Player(i),PLAYER_STATE_RESOURCE_LUMBER,k2)
endif
call SetCameraFieldForPlayer(Player(i), CAMERA_FIELD_TARGET_DISTANCE, CameraSetup[i], 0)
call SetCameraFieldForPlayer(Player(i), CAMERA_FIELD_FARZ, 50000, 0)
call PanCameraToTimedForPlayer(Player(i),GetRectCenterX(gg_rct_Base),GetRectCenterY(gg_rct_Base),0)
set i = i + 1
endloop
    call TasAbilityChargeBox_Init()
    call TriggerRegisterAnyUnitEventBJ(minimapSummon, EVENT_PLAYER_UNIT_SUMMON)
    call TriggerAddAction(minimapSummon, function WOS_MinimapSummon)
    set minimapSummon = null
    // Map music starts during loading for every lobby size: in solo it used to start
    // 1 s after the mode choice and the MP3 load stalled the game for 2-3 s.
    call MusicInit()
    set AAADestNoDecorCond = Condition(function NoDecor_Filter)
    set CamSetupTimer = CreateTimer()
    set RegenTimer = CreateTimer()
    call TimerStart(CamSetupTimer,0.20,true,function CamSetup )
    call TimerStart(RegenTimer,1.00,true,function Regen )
    call FogMaskEnable(false)
     set NoDecor_Cond = Condition(function NoDecor_Filter)
     set DecorAliveCond = Condition(function DecorAlive_Filter)
     call CreateKeys()
     set FullShieldEffectTimer = CreateTimer()
     set FullShieldFollowTimer = CreateTimer()
     call TimerStart(FullShieldEffectTimer, 0.10, true, function UpdateFullShieldEffects)
     call InitCloneVisualCleanup()
     call InitTransformCloneFilter()
     set t = null
endfunction
//===========================================================================
function InitTrig_Starts takes nothing returns nothing
    local trigger sync = CreateTrigger()
    local trigger leaveEvent = CreateTrigger()
    local integer pid = 0
    set WOS_LoadPoll = CreateTimer()
    set WOS_LoadDeadline = CreateTimer()
    call TimerStart(WOS_LoadDeadline, 60.00, false, function WOS_BeginModeSelection)
    loop
        exitwhen pid >= 10
        call BlzTriggerRegisterPlayerSyncEvent(sync, Player(pid), "WOSRDY", false)
        call TriggerRegisterPlayerEvent(leaveEvent, Player(pid), EVENT_PLAYER_LEAVE)
        set pid = pid + 1
    endloop
    call TriggerAddAction(sync, function WOS_LoadSync)
    call TriggerAddAction(leaveEvent, function WOS_LoadLeave)
    set leaveEvent = null
    set sync = null
    call WUI_OnReady(function WOS_CreateLoadStrip)
    set gg_trg_Starts = CreateTrigger(  )
    call TriggerRegisterTimerEvent(gg_trg_Starts, 10, false)
    call TriggerAddAction( gg_trg_Starts, function InitTrig_ModeDialog )
endfunction
