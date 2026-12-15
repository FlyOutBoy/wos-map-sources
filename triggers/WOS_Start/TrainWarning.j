library WosTrainWarning initializer WTW_Init requires WOSUI
// 09.12e: minimal train warning under the "Train kills" tab. For 10 s before the
// train spawns a small locomotive glides along a thin track to the start marker
// (no text). Synced: the 1 s ticks come from the game loop (WoS_Pick_Init) on every
// client; only the visibility follows the local Hide UI state.
// Assets: tools/build_cosmetics_assets.py (wos_ui_train*.blp).

globals
    private constant real WTW_X = 0.400
    // 13.12 UI Modern: the Train kills tab and the time box are gone - the
    // warning takes the old clock place under the portraits (was .5195 under the tab).
    // 14.12: right under the compact .032 strip (bottom .568), above the Ping/FPS line.
    private constant real WTW_Y = 0.5615
    private constant real WTW_W = 0.104
    private constant real WTW_H = 0.010
    private constant real WTW_TRAIN_W = 0.022
    private constant real WTW_TRAIN_H = 0.0099
    private constant real WTW_MARK = 0.007 // right end of the track: the start marker
    private constant real WTW_STEP = 0.03
    private constant integer WTW_LEAD = 10
    private constant string WTW_TEX_TRACK = "war3mapImported\\wos_ui_train_track.blp"
    private constant string WTW_TEX_TRAIN = "war3mapImported\\wos_ui_train.blp"
    private constant string WTW_TEX_HOT = "war3mapImported\\wos_ui_train_hot.blp"
    private framehandle WTW_Box = null
    private framehandle WTW_Track = null
    private framehandle WTW_Train = null
    private timer WTW_Timer = null
    private boolean WTW_Running = false
    private boolean WTW_Hot = false
    private integer WTW_Left = 0
    private real WTW_Frac = 0.0
    private real WTW_Age = 0.0
    private real WTW_Out = -1.0
endglobals

private function WTW_Paint takes nothing returns nothing
    local real p = (I2R(WTW_LEAD - WTW_Left) + RMinBJ(WTW_Frac, 1.0)) / I2R(WTW_LEAD)
    local real a = RMinBJ(1.0, WTW_Age / 0.30)
    local integer alpha
    local boolean hot = WTW_Left <= 3
    if WTW_Box == null then
        return
    endif
    if WTW_Out >= 0.0 then
        set a = a * RMaxBJ(0.0, 1.0 - WTW_Out / 0.35)
    endif
    set p = RMaxBJ(0.0, RMinBJ(1.0, p))
    call BlzFrameClearAllPoints(WTW_Train)
    call BlzFrameSetPoint(WTW_Train, FRAMEPOINT_LEFT, WTW_Box, FRAMEPOINT_LEFT, p * (WTW_W - WTW_MARK - WTW_TRAIN_W), 0.0)
    if hot != WTW_Hot then
        set WTW_Hot = hot
        if hot then
            call BlzFrameSetTexture(WTW_Train, WTW_TEX_HOT, 0, true)
        else
            call BlzFrameSetTexture(WTW_Train, WTW_TEX_TRAIN, 0, true)
        endif
    endif
    set alpha = R2I(255.0 * a)
    call BlzFrameSetAlpha(WTW_Track, R2I(I2R(alpha) * 0.85))
    call BlzFrameSetAlpha(WTW_Train, alpha)
    // Local only: follows Hide UI (the Train kills tab hides with the top strip).
    call BlzFrameSetVisible(WTW_Box, alpha > 0 and WUI_TopShown())
endfunction

private function WTW_Stop takes nothing returns nothing
    call PauseTimer(WTW_Timer)
    set WTW_Running = false
    set WTW_Out = -1.0
    call BlzFrameSetVisible(WTW_Box, false)
endfunction

private function WTW_Step takes nothing returns nothing
    set WTW_Age = WTW_Age + WTW_STEP
    set WTW_Frac = WTW_Frac + WTW_STEP
    if WTW_Out >= 0.0 then
        set WTW_Out = WTW_Out + WTW_STEP
    elseif WTW_Left <= 1 and WTW_Frac >= 1.45 then
        // Arrived at the marker (the train has spawned): short hold, then fade.
        set WTW_Out = 0.0
    elseif WTW_Left > 1 and WTW_Frac >= 1.8 then
        // Ticks stopped (round over / timer reset): fade away.
        set WTW_Out = 0.0
    endif
    if WTW_Out >= 0.35 then
        call WTW_Stop()
        return
    endif
    call WTW_Paint()
endfunction

// remaining = whole seconds until the train spawns (1..10 shows the warning).
function WOS_TrainWarnTick takes integer remaining returns nothing
    if WTW_Box == null or remaining < 1 or remaining > WTW_LEAD then
        return
    endif
    if not WTW_Running or WTW_Out >= 0.0 then
        set WTW_Age = 0.0
        set WTW_Out = -1.0
        set WTW_Running = true
        call TimerStart(WTW_Timer, WTW_STEP, true, function WTW_Step)
    endif
    set WTW_Left = remaining
    set WTW_Frac = 0.0
    call WTW_Paint()
endfunction

private function WTW_Create takes nothing returns nothing
    set WTW_Box = BlzCreateFrameByType("FRAME", "WOSTrainWarn", WUI_GetRoot(), "", 0)
    call WUI_Place(WTW_Box, WTW_X, WTW_Y, WTW_W, WTW_H)
    call BlzFrameSetLevel(WTW_Box, 35)
    call BlzFrameSetEnable(WTW_Box, false)
    set WTW_Track = BlzCreateFrameByType("BACKDROP", "WOSTrainWarnTrack", WTW_Box, "", 0)
    call BlzFrameSetAllPoints(WTW_Track, WTW_Box)
    call BlzFrameSetTexture(WTW_Track, WTW_TEX_TRACK, 0, true)
    call BlzFrameSetEnable(WTW_Track, false)
    set WTW_Train = BlzCreateFrameByType("BACKDROP", "WOSTrainWarnTrain", WTW_Box, "", 0)
    call BlzFrameSetSize(WTW_Train, WTW_TRAIN_W, WTW_TRAIN_H)
    call BlzFrameSetPoint(WTW_Train, FRAMEPOINT_LEFT, WTW_Box, FRAMEPOINT_LEFT, 0.0, 0.0)
    call BlzFrameSetTexture(WTW_Train, WTW_TEX_TRAIN, 0, true)
    call BlzFrameSetEnable(WTW_Train, false)
    call BlzFrameSetVisible(WTW_Box, false)
    set WTW_Timer = CreateTimer()
endfunction

private function WTW_Init takes nothing returns nothing
    call WUI_OnReady(function WTW_Create)
endfunction

endlibrary
