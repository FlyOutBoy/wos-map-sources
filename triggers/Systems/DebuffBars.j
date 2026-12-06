library DebuffBars initializer DBar_Init
// Debuff icons above units, like command buttons on cooldown: ROOTED left,
// STUNNED centre, SILENCED right, between the HP bar (~350) and the
// "Shielded"/"Invul" titles (~590..740). Two models per debuff, attached to the
// unit's "origin" (tools/build_debuff_bar_models.py; slot position baked in):
//   war3mapImported\wos_dbar_icon_<type>.mdx  - icon + cooldown sweep, Stand 0..10 s
//   war3mapImported\wos_dbar_timer_<type>.mdx - countdown on the icon, Stand time a shows 50 - a
//
// The game clock drives both model poses. StunUnit / SilenceUnit / RootUnit
// record the configured duration of successful orders. A native buff with
// no recorded duration shows only its icon. Attachments follow unit visibility.
//
// Add a type: raise DBAR_TYPES, add a constant, fill the tables in DBar_Init,
// add the type to TYPES in the build script and use DBar_Issue.

globals
    constant integer DBAR_STUN = 0
    constant integer DBAR_SILENCE = 1
    constant integer DBAR_ROOT = 2
    constant integer DBAR_TYPES = 3

    constant integer DBAR_MAX = 48              // tracked units at once
    constant real DBAR_TICK = 0.025
    constant real DBAR_SCAN = 0.20              // hero scan for debuffs without a note
    constant real DBAR_PENDING_LIFE = 1.00      // a note waits this long for its buff

    constant real DBAR_BAR_SEQ = 10.0           // icon model Stand length (sweep), s
    constant real DBAR_TIMER_SEQ = 50.0         // timer model Stand length, s
    // true: divide the panel scale by the unit's model scale (only if attached
    // effects turn out to grow with the unit). Off: panels keep the model size.
    constant boolean DBAR_UNDO_UNIT_SCALE = false

    private hashtable DBar_Index = InitHashtable()
    private unit array DBar_Unit
    private boolean array DBar_Used
    private integer array DBar_Skin
    // per entry*DBAR_TYPES + type
    private boolean array DBar_Active
    private real array DBar_Start
    private real array DBar_End                 // <= 0: unknown duration
    private real array DBar_PendDur
    private real array DBar_PendAt
    private effect array DBar_Label             // icon + sweep
    private effect array DBar_Timer
    private integer array DBar_ShownTenths

    private integer DBar_UsedCount = 0
    private timer DBar_Clock = CreateTimer()
    private real DBar_Now = 0.00
    private real DBar_ScanLeft = 0.00
    private group DBar_Group = null
    private rect DBar_World = null
    private boolexpr DBar_ScanCond = null

    // type tables
    private string array DBar_Model
    private string array DBar_TimerModel
    private integer array DBar_BuffA
    private integer array DBar_BuffB
endglobals

private function DBar_HasBuff takes unit u, integer t returns boolean
    if DBar_BuffA[t] != 0 and GetUnitAbilityLevel(u, DBar_BuffA[t]) > 0 then
        return true
    endif
    return DBar_BuffB[t] != 0 and GetUnitAbilityLevel(u, DBar_BuffB[t]) > 0
endfunction

private function DBar_Find takes unit u returns integer
    if u != null and HaveSavedInteger(DBar_Index, GetHandleId(u), 0) then
        return LoadInteger(DBar_Index, GetHandleId(u), 0)
    endif
    return -1
endfunction

private function DBar_Alloc takes unit u returns integer
    local integer e = DBar_Find(u)
    local integer t
    local integer k
    if e >= 0 or u == null then
        return e
    endif
    set e = 0
    loop
        exitwhen e >= DBAR_MAX
        if not DBar_Used[e] then
            set DBar_Used[e] = true
            set DBar_Unit[e] = u
            set DBar_Skin[e] = BlzGetUnitSkin(u)
            set DBar_UsedCount = DBar_UsedCount + 1
            call SaveInteger(DBar_Index, GetHandleId(u), 0, e)
            set t = 0
            loop
                exitwhen t >= DBAR_TYPES
                set k = e * DBAR_TYPES + t
                set DBar_Active[k] = false
                set DBar_PendDur[k] = 0.00
                set DBar_End[k] = 0.00
                set t = t + 1
            endloop
            return e
        endif
        set e = e + 1
    endloop
    return -1
endfunction

// Hide first (alpha 0), then destroy: the models' 0.1 s Death is also fully
// transparent, so nothing lingers while the engine removes the effect.
private function DBar_Kill takes effect e returns nothing
    call BlzSetSpecialEffectAlpha(e, 0)
    call BlzSetSpecialEffectTimeScale(e, 1.00)
    call DestroyEffect(e)
endfunction

private function DBar_Clear takes integer k returns nothing
    if DBar_Label[k] != null then
        call DBar_Kill(DBar_Label[k])
        set DBar_Label[k] = null
    endif
    if DBar_Timer[k] != null then
        call DBar_Kill(DBar_Timer[k])
        set DBar_Timer[k] = null
    endif
endfunction

private function DBar_Free takes integer e returns nothing
    local integer t = 0
    loop
        exitwhen t >= DBAR_TYPES
        call DBar_Clear(e * DBAR_TYPES + t)
        set t = t + 1
    endloop
    if DBar_Unit[e] != null then
        call RemoveSavedInteger(DBar_Index, GetHandleId(DBar_Unit[e]), 0)
    endif
    set DBar_Unit[e] = null
    set DBar_Used[e] = false
    set DBar_UsedCount = IMaxBJ(0, DBar_UsedCount - 1)
endfunction

private function DBar_Note takes unit u, integer t, real duration returns nothing
    local integer e
    local integer k
    if u == null or duration <= 0.00 or t < 0 or t >= DBAR_TYPES then
        return
    endif
    set e = DBar_Alloc(u)
    if e < 0 then
        return
    endif
    set k = e * DBAR_TYPES + t
    set DBar_PendDur[k] = RMaxBJ(DBar_PendDur[k], duration)
    set DBar_PendAt[k] = TimerGetElapsed(DBar_Clock)
endfunction

// Snapshot the dummy's chosen ability level before issuing its order.
function DBar_Issue takes unit dummy, unit target, integer abilId, integer level, integer debuffType, string order returns nothing
    local ability a = BlzGetUnitAbility(dummy, abilId)
    local real duration
    if IsUnitType(target, UNIT_TYPE_HERO) then
        set duration = BlzGetAbilityRealLevelField(a, ABILITY_RLF_DURATION_HERO, level - 1)
    else
        set duration = BlzGetAbilityRealLevelField(a, ABILITY_RLF_DURATION_NORMAL, level - 1)
    endif
    if IssueTargetOrder(dummy, order, target) then
        call DBar_Note(target, debuffType, duration)
    endif
    set a = null
endfunction

// Sync: returns false when the entry can be released.
private function DBar_UpdateEntry takes integer e returns boolean
    local unit u = DBar_Unit[e]
    local integer t = 0
    local integer k
    local real newEnd
    local boolean any = false
    if u == null or GetUnitTypeId(u) == 0 or IsUnitType(u, UNIT_TYPE_DEAD) then
        set u = null
        return false
    endif
    loop
        exitwhen t >= DBAR_TYPES
        set k = e * DBAR_TYPES + t
        if DBar_HasBuff(u, t) then
            if DBar_PendDur[k] > 0.00 then
                set newEnd = DBar_Now + DBar_PendDur[k]
                if not DBar_Active[k] or DBar_End[k] <= DBar_Now or newEnd >= DBar_End[k] then
                    set DBar_Start[k] = DBar_Now
                    set DBar_End[k] = newEnd
                endif
                set DBar_PendDur[k] = 0.00
            elseif not DBar_Active[k] then
                set DBar_Start[k] = DBar_Now
                set DBar_End[k] = 0.00
            endif
            set DBar_Active[k] = true
            set any = true
        else
            set DBar_Active[k] = false
            if DBar_PendDur[k] > 0.00 then
                if DBar_Now - DBar_PendAt[k] > DBAR_PENDING_LIFE then
                    set DBar_PendDur[k] = 0.00
                else
                    set any = true
                endif
            endif
        endif
        set t = t + 1
    endloop
    set u = null
    return any
endfunction

private function DBar_Render takes integer e returns nothing
    local unit u = DBar_Unit[e]
    local integer t = 0
    local integer k
    local integer tenths
    local integer skin = BlzGetUnitSkin(u)
    local real scale = 1.00
    local real total
    local real left
    if DBAR_UNDO_UNIT_SCALE then
        set scale = BlzGetUnitRealField(u, UNIT_RF_SCALING_VALUE)
        if scale < 0.10 then
            set scale = 1.00
        endif
        set scale = 1.00 / scale
    endif
    loop
        exitwhen t >= DBAR_TYPES
        set k = e * DBAR_TYPES + t
        if skin != DBar_Skin[e] then
            call DBar_Clear(k)
        endif
        if DBar_Active[k] then
            if DBar_Label[k] == null then
                set DBar_Label[k] = AddSpecialEffectTarget(DBar_Model[t], u, "origin")
                call BlzSetSpecialEffectScale(DBar_Label[k], scale)
                call BlzSetSpecialEffectTimeScale(DBar_Label[k], 0.00)
                call BlzSetSpecialEffectTime(DBar_Label[k], DBAR_BAR_SEQ)
            endif
            set left = DBar_End[k] - DBar_Now
            if left > 0.00 then
                set total = DBar_End[k] - DBar_Start[k]
                call BlzSetSpecialEffectTime(DBar_Label[k], DBAR_BAR_SEQ * (1.00 - left / total))
                if DBar_Timer[k] == null then
                    set DBar_Timer[k] = AddSpecialEffectTarget(DBar_TimerModel[t], u, "origin")
                    call BlzSetSpecialEffectScale(DBar_Timer[k], scale)
                    call BlzSetSpecialEffectTimeScale(DBar_Timer[k], 0.00)
                    set DBar_ShownTenths[k] = -1
                endif
                // Seek to the middle of the digit keyframe interval.
                set tenths = IMinBJ(R2I(DBAR_TIMER_SEQ * 10.00), IMaxBJ(1, R2I(left * 10.00 + 0.999)))
                if tenths != DBar_ShownTenths[k] then
                    set DBar_ShownTenths[k] = tenths
                    call BlzSetSpecialEffectTime(DBar_Timer[k], RMinBJ(DBAR_TIMER_SEQ, DBAR_TIMER_SEQ - tenths * 0.10 + 0.05))
                endif
            elseif DBar_Timer[k] != null then
                // The native buff can outlast a known application.
                call DBar_Kill(DBar_Timer[k])
                set DBar_Timer[k] = null
                call BlzSetSpecialEffectTime(DBar_Label[k], DBAR_BAR_SEQ)
            endif
        elseif DBar_Label[k] != null then
            call DBar_Clear(k)
        endif
        set t = t + 1
    endloop
    set DBar_Skin[e] = skin
    set u = null
endfunction

private function DBar_ScanFilter takes nothing returns boolean
    local unit u = GetFilterUnit()
    local integer t = 0
    if IsUnitType(u, UNIT_TYPE_HERO) and not IsUnitType(u, UNIT_TYPE_DEAD) and DBar_Find(u) < 0 then
        loop
            exitwhen t >= DBAR_TYPES
            if DBar_HasBuff(u, t) then
                call DBar_Alloc(u)
                exitwhen true
            endif
            set t = t + 1
        endloop
    endif
    set u = null
    return false
endfunction

private function DBar_Tick takes nothing returns nothing
    local integer e = 0
    set DBar_Now = TimerGetElapsed(DBar_Clock)
    set DBar_ScanLeft = DBar_ScanLeft - DBAR_TICK
    if DBar_ScanLeft <= 0.00 then
        set DBar_ScanLeft = DBAR_SCAN
        call GroupEnumUnitsInRect(DBar_Group, DBar_World, DBar_ScanCond)
    endif
    if DBar_UsedCount == 0 then
        return
    endif
    loop
        exitwhen e >= DBAR_MAX
        if DBar_Used[e] then
            if DBar_UpdateEntry(e) then
                call DBar_Render(e)
            else
                call DBar_Free(e)
            endif
        endif
        set e = e + 1
    endloop
endfunction

private function DBar_Init takes nothing returns nothing
    set DBar_Model[DBAR_STUN] = "war3mapImported\\wos_dbar_icon_stunned.mdl"
    set DBar_TimerModel[DBAR_STUN] = "war3mapImported\\wos_dbar_timer_stunned.mdl"
    set DBar_BuffA[DBAR_STUN] = 'BPSE'     // storm bolt (StunUnit dummy)
    set DBar_BuffB[DBAR_STUN] = 'BSTN'     // generic stun

    set DBar_Model[DBAR_SILENCE] = "war3mapImported\\wos_dbar_icon_silenced.mdl"
    set DBar_TimerModel[DBAR_SILENCE] = "war3mapImported\\wos_dbar_timer_silenced.mdl"
    set DBar_BuffA[DBAR_SILENCE] = 'BNsi'  // SilenceUnit dummy
    set DBar_BuffB[DBAR_SILENCE] = 0

    set DBar_Model[DBAR_ROOT] = "war3mapImported\\wos_dbar_icon_rooted.mdl"
    set DBar_TimerModel[DBAR_ROOT] = "war3mapImported\\wos_dbar_timer_rooted.mdl"
    set DBar_BuffA[DBAR_ROOT] = 'BEer'     // RootUnit dummy (entangling roots)
    set DBar_BuffB[DBAR_ROOT] = 0

    set DBar_Group = CreateGroup()
    set DBar_World = GetWorldBounds()
    set DBar_ScanCond = Condition(function DBar_ScanFilter)
    call TimerStart(DBar_Clock, 1000000.00, false, null)
    call TimerStart(CreateTimer(), DBAR_TICK, true, function DBar_Tick)
endfunction

endlibrary
