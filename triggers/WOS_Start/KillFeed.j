library WOSKillFeed initializer KF_Init requires GearSystems, WOSUI
// Kill feed (2026-12-04), HotS style: [killer] sword [victim], replaces the "X killed Y" chat line.
// Rows sit right under the WUI feed (Vote kick / picks), newest on top, up to KF_ROWS, KF_LIFE seconds.
// Animation: the row slides in from the right, the killer portrait swells and the sword swings at the
// victim, a white swoosh cuts it, the victim shakes, darkens and gets a red slash.
// Round 256x256 portraits: ReplaceableTextures\WOSKillfeed\<button icon>.blp (tools/build_killfeed_icons.py,
// same names as WOSMinimap). Rims: gold = you, blue = ally, red = enemy (per viewer); the beam is blue
// when an ally of the viewer killed, red otherwise.
// Callers are synced (Death.j, Patriot E). Frames are created once in WUI_OnReady; per viewer only
// textures/colours are set inside GetLocalPlayer blocks (constant strings, direct frame calls).
// The 0.03 s timer runs only while a row animates or slides; otherwise 0.10 s; stops when empty.
globals
    private constant integer KF_ROWS = 4
    private constant real KF_LIFE = 3.00 // 04.12b: было 7 с
    private constant real KF_FADE = 0.45
    private constant real KF_ICON = 0.032
    private constant real KF_VICTIM_DX = 0.068 // victim centre from killer centre
    private constant real KF_ROW_H = 0.040
    private constant real KF_SWORD = 0.022
    private constant real KF_HIT = 0.34 // moment the sword reaches the victim
    private constant real KF_FAST = 0.03
    private constant real KF_SLOW = 0.10
    private constant string KF_DIR = "ReplaceableTextures\\WOSKillfeed\\"
    private constant string KF_MINI_DIR = "ReplaceableTextures\\WOSMinimap\\"
    private string array KF_RingTex // 0 enemy, 1 ally, 2 self
    private framehandle array KF_Back
    private framehandle array KF_Beam
    private framehandle array KF_KFace
    private framehandle array KF_KRing
    private framehandle array KF_VFace
    private framehandle array KF_VRing
    private framehandle array KF_Sword
    private framehandle array KF_Cross
    private framehandle array KF_Slash
    private real array KF_Age // < 0: free slot
    private real array KF_Y
    private boolean array KF_YSet
    private integer array KF_Order // position -> slot, 0 = newest
    private integer KF_Count = 0
    private boolean KF_Ready = false
    private timer KF_Timer = null
    private real KF_Period = 0.00
    // 04.12b: multikill banner for the killer only (DOUBLE KILL .. RAMPAGE), HotS-style punch-in with shake.
    // Kills of enemy heroes within KF_MULTI_WINDOW of the previous one chain; level 5 = RAMPAGE (repeats).
    // Textures/voice: tools/build_multikill_assets.py (war3mapImported\wos_multikill_<2..5>.mp3).
    // Banner frames per player 0..9, shown only on the owner's client (others never set them visible).
    private constant real KF_MULTI_WINDOW = 10.00
    private constant real KF_BAN_LIFE = 2.40
    private constant real KF_BAN_FADE = 0.45
    private constant real KF_BAN_W = 0.300
    private constant real KF_BAN_H = 0.075
    private constant real KF_BAN_X = 0.400
    private constant real KF_BAN_Y = 0.415
    private constant real KF_BAN_HIT = 0.14 // the text lands
    private timer KF_Clock = null
    private real array KF_LastKill
    private integer array KF_Streak
    private string array KF_MultiTex
    private string array KF_MultiSound
    private integer array KF_MultiRgb
    private framehandle array KF_BText
    private framehandle array KF_BBurst
    private framehandle array KF_BFlare
    private real array KF_BAge // < 0: hidden
    private integer array KF_BLevel
endglobals

// Round portrait for a unit (killer or victim); square button icon when the table has none.
private function KF_FaceTexture takes unit u returns string
    local string texture = BlzGetAbilityIcon(GetUnitTypeId(u))
    local string round
    if texture == null or texture == "" then
        return "ReplaceableTextures\\CommandButtons\\BTNSelectHeroOn.blp"
    endif
    set round = WOS_MinimapRoundIcon(texture)
    if round == "" then
        return texture
    endif
    return KF_DIR + SubString(round, StringLength(KF_MINI_DIR), StringLength(round))
endfunction

private function KF_Ease takes real p returns real
    if p <= 0.00 then
        return 0.00
    elseif p >= 1.00 then
        return 1.00
    endif
    set p = 1.00 - p
    return 1.00 - p * p * p
endfunction

private function KF_Clamp01 takes real p returns real
    if p < 0.00 then
        return 0.00
    elseif p > 1.00 then
        return 1.00
    endif
    return p
endfunction

private function KF_Place takes framehandle f, real x, real y, real size returns nothing
    call BlzFrameSetAbsPoint(f, FRAMEPOINT_CENTER, x, y)
    call BlzFrameSetSize(f, size, size)
endfunction

private function KF_ShowSlot takes integer s, boolean flag returns nothing
    call BlzFrameSetVisible(KF_Back[s], flag)
    call BlzFrameSetVisible(KF_Beam[s], flag)
    call BlzFrameSetVisible(KF_KFace[s], flag)
    call BlzFrameSetVisible(KF_KRing[s], flag)
    call BlzFrameSetVisible(KF_VFace[s], flag)
    call BlzFrameSetVisible(KF_VRing[s], flag)
    call BlzFrameSetVisible(KF_Sword[s], flag)
    call BlzFrameSetVisible(KF_Cross[s], flag)
    call BlzFrameSetVisible(KF_Slash[s], flag)
endfunction

// Draw one row. Returns true while it still animates (intro or vertical slide).
private function KF_Draw takes integer s, real x0, real targetY, real dt returns boolean
    local real age = KF_Age[s]
    local real a = KF_Clamp01(age / 0.18)
    local real slide = 0.050 * (1.00 - KF_Ease(age / 0.24))
    local real t1 = KF_Clamp01((age - 0.16) / (KF_HIT + 0.08 - 0.16))
    local real swing = Sin(bj_PI * t1)
    local real tc = KF_Clamp01((age - KF_HIT) / 0.10)
    local real ts = (age - (KF_HIT - 0.04)) / 0.22
    local real tk = KF_Clamp01((age - KF_HIT) / 0.42)
    local real shake = 0.00
    local real kx
    local real vx
    local real y
    local integer alpha
    local integer v
    local boolean moving = false
    if age > KF_LIFE - KF_FADE then
        set a = RMinBJ(a, KF_Clamp01((KF_LIFE - age) / KF_FADE))
    endif
    set alpha = R2I(255.00 * a)
    // Vertical position: glide to the target (rows move down when a new kill arrives).
    if not KF_YSet[s] then
        set KF_Y[s] = targetY
        set KF_YSet[s] = true
    elseif RAbsBJ(targetY - KF_Y[s]) > 0.0004 then
        set KF_Y[s] = KF_Y[s] + (targetY - KF_Y[s]) * RMinBJ(1.00, dt * 14.00)
        set moving = true
    else
        set KF_Y[s] = targetY
    endif
    set y = KF_Y[s]
    set kx = x0 + KF_ICON * 0.5 + slide
    set vx = kx + KF_VICTIM_DX
    if tk > 0.00 and tk < 1.00 then
        set shake = 0.0032 * Sin(age * 75.00) * (1.00 - tk)
    endif
    // Strip and team beam.
    call BlzFrameSetAbsPoint(KF_Back[s], FRAMEPOINT_CENTER, kx + KF_VICTIM_DX * 0.5 + 0.006, y)
    call BlzFrameSetAlpha(KF_Back[s], alpha)
    call BlzFrameSetAbsPoint(KF_Beam[s], FRAMEPOINT_LEFT, kx, y)
    call BlzFrameSetAlpha(KF_Beam[s], R2I(I2R(alpha) * (0.55 + 0.45 * swing)))
    // Killer: swells with the swing.
    call KF_Place(KF_KFace[s], kx, y, KF_ICON * (1.00 + 0.26 * swing))
    call KF_Place(KF_KRing[s], kx, y, KF_ICON * 1.10 * (1.00 + 0.26 * swing))
    call BlzFrameSetAlpha(KF_KFace[s], alpha)
    call BlzFrameSetAlpha(KF_KRing[s], alpha)
    // Sword: lunges toward the victim and grows, then settles between the portraits.
    call KF_Place(KF_Sword[s], kx + KF_VICTIM_DX * 0.5 + 0.012 * swing, y + 0.004 * swing, KF_SWORD * (1.00 + 0.40 * swing))
    call BlzFrameSetAlpha(KF_Sword[s], alpha)
    // Victim: shakes and darkens after the hit.
    set v = 255 - R2I(140.00 * KF_Clamp01((age - KF_HIT) / 0.30))
    call KF_Place(KF_VFace[s], vx + shake, y, KF_ICON)
    call KF_Place(KF_VRing[s], vx + shake, y, KF_ICON * 1.10)
    call BlzFrameSetVertexColor(KF_VFace[s], BlzConvertColor(alpha, v, v, v))
    call BlzFrameSetAlpha(KF_VFace[s], alpha)
    call BlzFrameSetAlpha(KF_VRing[s], alpha)
    // Red slash stamps down from 1.5x at the hit.
    if tc > 0.00 then
        call KF_Place(KF_Cross[s], vx + shake, y, KF_ICON * (1.50 - 0.40 * KF_Ease(tc)))
        call BlzFrameSetAlpha(KF_Cross[s], R2I(I2R(alpha) * tc))
        call BlzFrameSetVisible(KF_Cross[s], true)
    else
        call BlzFrameSetVisible(KF_Cross[s], false)
    endif
    // White swoosh across the victim.
    if ts > 0.00 and ts < 1.00 then
        call KF_Place(KF_Slash[s], vx, y, KF_ICON * (1.00 + 0.55 * ts))
        call BlzFrameSetAlpha(KF_Slash[s], R2I(255.00 * (1.00 - ts)))
        call BlzFrameSetVisible(KF_Slash[s], true)
    else
        call BlzFrameSetVisible(KF_Slash[s], false)
    endif
    return moving or age < 0.90 or age > KF_LIFE - KF_FADE
endfunction

// Multikill banner of player p. Synced math; only the owner ever has these frames visible, so the
// rest of the clients animate invisible frames (no per-client branching here).
private function KF_DrawBanner takes integer p returns nothing
    local real age = KF_BAge[p]
    local integer lvl = KF_BLevel[p]
    local real a = KF_Clamp01(age / KF_BAN_HIT)
    local real s
    local real amp = 0.00
    local real tk
    local real tb = (age - (KF_BAN_HIT - 0.02)) / 0.50
    local real tf = (age - (KF_BAN_HIT - 0.04)) / 0.60
    local real x = KF_BAN_X
    local real y = KF_BAN_Y
    // Punch-in: 2.2x -> 0.9x when it lands, settle to 1.0; RAMPAGE keeps pulsing.
    if age < KF_BAN_HIT then
        set s = 2.20 - 1.30 * KF_Ease(age / KF_BAN_HIT)
    elseif age < KF_BAN_HIT + 0.12 then
        set s = 0.90 + 0.10 * KF_Ease((age - KF_BAN_HIT) / 0.12)
    else
        set s = 1.00
        if lvl >= 5 then
            set s = 1.00 + 0.035 * Sin((age - KF_BAN_HIT) * 10.00)
        endif
    endif
    // Fade out while drifting up a little.
    if age > KF_BAN_LIFE - KF_BAN_FADE then
        set tk = KF_Clamp01((KF_BAN_LIFE - age) / KF_BAN_FADE)
        set a = RMinBJ(a, tk)
        set y = y + 0.012 * (1.00 - tk)
    endif
    // Shake on impact, stronger for higher levels (RAMPAGE keeps a light tremble).
    if age >= KF_BAN_HIT then
        set tk = KF_Clamp01((age - KF_BAN_HIT) / 0.55)
        set amp = (0.0012 + 0.0011 * I2R(lvl)) * (1.00 - tk)
        if lvl >= 5 then
            set amp = amp + 0.0007
        endif
    endif
    set x = x + amp * Sin(age * 83.00)
    set y = y + amp * Cos(age * 71.00)
    call BlzFrameSetAbsPoint(KF_BText[p], FRAMEPOINT_CENTER, x, y)
    call BlzFrameSetSize(KF_BText[p], KF_BAN_W * s, KF_BAN_H * s)
    call BlzFrameSetAlpha(KF_BText[p], R2I(255.00 * a))
    // Ray burst behind the text.
    if tb > 0.00 and tb < 1.00 then
        call BlzFrameSetAbsPoint(KF_BBurst[p], FRAMEPOINT_CENTER, KF_BAN_X, KF_BAN_Y)
        call BlzFrameSetSize(KF_BBurst[p], 0.08 + 0.20 * KF_Ease(tb), 0.08 + 0.20 * KF_Ease(tb))
        call BlzFrameSetAlpha(KF_BBurst[p], R2I(230.00 * (1.00 - tb)))
    else
        call BlzFrameSetAlpha(KF_BBurst[p], 0)
    endif
    // Horizontal light streak.
    if tf > 0.00 and tf < 1.00 then
        call BlzFrameSetAbsPoint(KF_BFlare[p], FRAMEPOINT_CENTER, KF_BAN_X, KF_BAN_Y - KF_BAN_H * 0.28)
        call BlzFrameSetSize(KF_BFlare[p], 0.05 + 0.45 * KF_Ease(tf), 0.014)
        call BlzFrameSetAlpha(KF_BFlare[p], R2I(255.00 * (1.00 - tf)))
    else
        call BlzFrameSetAlpha(KF_BFlare[p], 0)
    endif
endfunction

// Advance all rows by dt; returns the timer period needed next (0 = nothing shown).
private function KF_Step takes real dt returns real
    local real x0
    local real top
    local integer pos = 0
    local integer s
    local boolean fast = false
    local integer kept = 0
    if not KF_Ready then
        return 0.00
    endif
    set x0 = WUI_FeedLeft()
    set top = 0.530 - 0.015 * I2R(WUI_FeedLinesShown())
    loop
        exitwhen pos >= KF_Count
        set s = KF_Order[pos]
        set KF_Age[s] = KF_Age[s] + dt
        if KF_Age[s] >= KF_LIFE then
            set KF_Age[s] = -1.00
            call KF_ShowSlot(s, false)
        else
            set KF_Order[kept] = s
            if KF_Draw(s, x0, top - KF_ROW_H * I2R(kept), dt) then
                set fast = true
            endif
            set kept = kept + 1
        endif
        set pos = pos + 1
    endloop
    set KF_Count = kept
    // Multikill banners (the whole banner life is animation -> fast tick).
    set s = 0
    loop
        exitwhen s >= 10
        if KF_BAge[s] >= 0.00 then
            set KF_BAge[s] = KF_BAge[s] + dt
            if KF_BAge[s] >= KF_BAN_LIFE then
                set KF_BAge[s] = -1.00
                call BlzFrameSetVisible(KF_BText[s], false)
                call BlzFrameSetVisible(KF_BBurst[s], false)
                call BlzFrameSetVisible(KF_BFlare[s], false)
            else
                call KF_DrawBanner(s)
                set fast = true
            endif
        endif
        set s = s + 1
    endloop
    if KF_Count == 0 and not fast then
        return 0.00
    elseif fast then
        return KF_FAST
    endif
    return KF_SLOW
endfunction

private function KF_Tick takes nothing returns nothing
    local real period = KF_Step(KF_Period)
    if period != KF_Period then
        set KF_Period = period
        if period <= 0.00 then
            call PauseTimer(KF_Timer)
        else
            call TimerStart(KF_Timer, period, true, function KF_Tick)
        endif
    endif
endfunction

// Synced: count the chain of enemy hero kills of player kp and show the banner + voice to kp only.
private function KF_Multi takes integer kp, integer vp returns nothing
    local real now = TimerGetElapsed(KF_Clock)
    local integer lvl
    local player owner
    if kp < 0 or kp >= 10 or vp == kp or not IsPlayerEnemy(Player(kp), Player(vp)) then
        return
    endif
    if KF_Streak[kp] > 0 and now - KF_LastKill[kp] <= KF_MULTI_WINDOW then
        set KF_Streak[kp] = KF_Streak[kp] + 1
    else
        set KF_Streak[kp] = 1
    endif
    set KF_LastKill[kp] = now
    if KF_Streak[kp] < 2 then
        return
    endif
    set lvl = IMinBJ(KF_Streak[kp], 5)
    set owner = Player(kp)
    set KF_BLevel[kp] = lvl
    set KF_BAge[kp] = 0.00
    call BlzFrameSetTexture(KF_BText[kp], KF_MultiTex[lvl], 0, true)
    call BlzFrameSetVertexColor(KF_BBurst[kp], KF_MultiRgb[lvl])
    call BlzFrameSetVertexColor(KF_BFlare[kp], KF_MultiRgb[lvl])
    call BlzFrameSetAlpha(KF_BText[kp], 0)
    call BlzFrameSetAlpha(KF_BBurst[kp], 0)
    call BlzFrameSetAlpha(KF_BFlare[kp], 0)
    if GetLocalPlayer() == owner then
        call BlzFrameSetVisible(KF_BBurst[kp], true)
        call BlzFrameSetVisible(KF_BFlare[kp], true)
        call BlzFrameSetVisible(KF_BText[kp], true)
    endif
    call GearSoundPlay(KF_MultiSound[lvl], 127, true, owner)
    set owner = null
endfunction

// killer: any unit (dummies/summons/illusions resolve to the owner's hero); victim: the dead hero.
function KillFeed_Add takes unit killer, unit victim returns nothing
    local integer kp
    local integer vp
    local integer s
    local integer i
    local integer pos
    local integer kRing
    local integer vRing
    local integer beam
    local player viewer
    local string kTex
    local string vTex
    if killer == null or victim == null then
        return
    endif
    set kp = GetPlayerId(GetOwningPlayer(killer))
    set vp = GetPlayerId(GetOwningPlayer(victim))
    if (not IsUnitType(killer, UNIT_TYPE_HERO) or IsUnitIllusion(killer)) and kp >= 0 and kp < 10 then
        if Hero[kp] != null and GetUnitTypeId(Hero[kp]) != 0 then
            set killer = Hero[kp]
        endif
    endif
    if not KF_Ready then
        return
    endif
    set kTex = KF_FaceTexture(killer)
    set vTex = KF_FaceTexture(victim)
    // Free slot, or the oldest row when all are busy.
    set s = -1
    set i = 0
    loop
        exitwhen i >= KF_ROWS
        if KF_Age[i] < 0.00 then
            set s = i
            exitwhen true
        endif
        set i = i + 1
    endloop
    if s < 0 then
        set KF_Count = KF_Count - 1
        set s = KF_Order[KF_Count]
    endif
    set pos = KF_Count
    loop
        exitwhen pos <= 0
        set KF_Order[pos] = KF_Order[pos - 1]
        set pos = pos - 1
    endloop
    set KF_Order[0] = s
    set KF_Count = KF_Count + 1
    set KF_Age[s] = 0.00
    set KF_YSet[s] = false
    call BlzFrameSetTexture(KF_KFace[s], kTex, 0, true)
    call BlzFrameSetTexture(KF_VFace[s], vTex, 0, true)
    // Rims and beam per viewer (constant strings, computed outside the local blocks).
    set i = 0
    loop
        exitwhen i >= bj_MAX_PLAYER_SLOTS
        set viewer = Player(i)
        set kRing = 0
        set vRing = 0
        set beam = BlzConvertColor(255, 255, 60, 46)
        if i == kp then
            set kRing = 2
            set beam = BlzConvertColor(255, 255, 200, 60)
        elseif IsPlayerAlly(Player(kp), viewer) then
            set kRing = 1
            set beam = BlzConvertColor(255, 60, 155, 255)
        endif
        if i == vp then
            set vRing = 2
        elseif IsPlayerAlly(Player(vp), viewer) then
            set vRing = 1
        endif
        if GetLocalPlayer() == viewer then
            call BlzFrameSetTexture(KF_KRing[s], KF_RingTex[kRing], 0, true)
            call BlzFrameSetTexture(KF_VRing[s], KF_RingTex[vRing], 0, true)
            call BlzFrameSetVertexColor(KF_Beam[s], beam)
        endif
        set i = i + 1
    endloop
    call BlzFrameSetVertexColor(KF_VFace[s], BlzConvertColor(255, 255, 255, 255))
    call BlzFrameSetVisible(KF_Cross[s], false)
    call BlzFrameSetVisible(KF_Slash[s], false)
    call BlzFrameSetAlpha(KF_Back[s], 0)
    call BlzFrameSetVisible(KF_Back[s], true)
    call BlzFrameSetVisible(KF_Beam[s], true)
    call BlzFrameSetVisible(KF_KFace[s], true)
    call BlzFrameSetVisible(KF_KRing[s], true)
    call BlzFrameSetVisible(KF_VFace[s], true)
    call BlzFrameSetVisible(KF_VRing[s], true)
    call BlzFrameSetVisible(KF_Sword[s], true)
    call KF_Multi(kp, vp)
    call KF_Step(0.00)
    if KF_Period != KF_FAST then
        set KF_Period = KF_FAST
        call TimerStart(KF_Timer, KF_FAST, true, function KF_Tick)
    endif
    set viewer = null
endfunction

private function KF_Backdrop takes string name, integer s, string texture, integer level returns framehandle
    local framehandle f = BlzCreateFrameByType("BACKDROP", name, WUI_GetRoot(), "", s)
    if texture != "" then
        call BlzFrameSetTexture(f, texture, 0, true)
    endif
    call BlzFrameSetLevel(f, level)
    call BlzFrameSetEnable(f, false)
    call BlzFrameSetVisible(f, false)
    return f
endfunction

private function KF_Build takes nothing returns nothing
    local integer s = 0
    loop
        exitwhen s >= KF_ROWS
        set KF_Back[s] = KF_Backdrop("WOSKillFeedBack", s, KF_DIR + "KF_Back.blp", 70)
        call BlzFrameSetSize(KF_Back[s], KF_VICTIM_DX + KF_ICON * 2.40, KF_ICON * 1.40)
        set KF_Beam[s] = KF_Backdrop("WOSKillFeedBeam", s, KF_DIR + "KF_Beam.blp", 71)
        call BlzFrameSetSize(KF_Beam[s], KF_VICTIM_DX * 1.05, KF_ICON * 0.36)
        set KF_KFace[s] = KF_Backdrop("WOSKillFeedKiller", s, "", 72)
        set KF_KRing[s] = KF_Backdrop("WOSKillFeedKillerRing", s, KF_RingTex[0], 73)
        set KF_VFace[s] = KF_Backdrop("WOSKillFeedVictim", s, "", 72)
        set KF_VRing[s] = KF_Backdrop("WOSKillFeedVictimRing", s, KF_RingTex[0], 73)
        set KF_Cross[s] = KF_Backdrop("WOSKillFeedCross", s, KF_DIR + "KF_Cross.blp", 74)
        set KF_Sword[s] = KF_Backdrop("WOSKillFeedSword", s, KF_DIR + "KF_Sword.blp", 75)
        set KF_Slash[s] = KF_Backdrop("WOSKillFeedSlash", s, KF_DIR + "KF_Slash.blp", 76)
        set KF_Age[s] = -1.00
        set s = s + 1
    endloop
    // Multikill banners: burst and streak under the text, above the HUD feed.
    set s = 0
    loop
        exitwhen s >= 10
        set KF_BBurst[s] = KF_Backdrop("WOSMultiKillBurst", s, KF_DIR + "KF_Burst.blp", 84)
        set KF_BFlare[s] = KF_Backdrop("WOSMultiKillFlare", s, KF_DIR + "KF_Flare.blp", 85)
        set KF_BText[s] = KF_Backdrop("WOSMultiKillText", s, KF_MultiTex[2], 86)
        set KF_BAge[s] = -1.00
        set s = s + 1
    endloop
    set KF_Timer = CreateTimer()
    set KF_Period = 0.00
    set KF_Ready = true
endfunction

private function KF_Init takes nothing returns nothing
    set KF_RingTex[0] = KF_DIR + "KF_RingEnemy.blp"
    set KF_RingTex[1] = KF_DIR + "KF_RingAlly.blp"
    set KF_RingTex[2] = KF_DIR + "KF_RingSelf.blp"
    set KF_MultiTex[2] = KF_DIR + "KF_Multi2.blp"
    set KF_MultiTex[3] = KF_DIR + "KF_Multi3.blp"
    set KF_MultiTex[4] = KF_DIR + "KF_Multi4.blp"
    set KF_MultiTex[5] = KF_DIR + "KF_Multi5.blp"
    set KF_MultiSound[2] = "war3mapImported\\wos_multikill_2.mp3" // DOUBLE KILL
    set KF_MultiSound[3] = "war3mapImported\\wos_multikill_3.mp3" // TRIPLE KILL
    set KF_MultiSound[4] = "war3mapImported\\wos_multikill_4.mp3" // ULTRA KILL
    set KF_MultiSound[5] = "war3mapImported\\wos_multikill_5.mp3" // RAMPAGE
    set KF_MultiRgb[2] = BlzConvertColor(255, 90, 200, 255)
    set KF_MultiRgb[3] = BlzConvertColor(255, 190, 110, 255)
    set KF_MultiRgb[4] = BlzConvertColor(255, 255, 150, 40)
    set KF_MultiRgb[5] = BlzConvertColor(255, 255, 45, 45)
    set KF_Clock = CreateTimer()
    call TimerStart(KF_Clock, 1000000.00, false, null)
    call WUI_OnReady(function KF_Build)
endfunction

endlibrary
