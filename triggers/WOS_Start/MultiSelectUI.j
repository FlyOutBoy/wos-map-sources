library MultiSelectUI initializer MSUI_Init requires WOSUI

// Own multi-select (group) panel, WOSUI style, shown when 2+ units are selected.
//
// Why not the native panel: Reforged 2.0 DESTROYS and RECREATES the native group
// buttons on selection changes (24 hidden buttons at start, 12 after the first
// multi-select) and they are not anchored to their container. A cached button handle
// then points to a deleted frame (crash) and looking them up again after a local
// selection would allocate frame handles locally (desync). The native panel is only
// hidden through its stable parent (bottomUI child 4, looked up synchronously at 0 s).
//
// Focus: the engine has no API for the active subgroup, so focus = "the panel keeps
// the group, the real selection is just the focused unit" (its command card shows,
// orders go to it). Click an icon / press the group hotkey (WOSUI channel
// WUI_HOTKEY_GROUP, default ~, rebindable) to focus; clicking the focused icon again,
// or cycling past the last unit, selects the whole group again.
//
// Sync: selection groups are fed ONLY by synced selection events, panel/focus state is
// updated by a synced timer and by synced click/key handlers, so every client holds the
// same unit references (no local handle refs -> no handle-id drift). Local code only
// paints frames for the local player and changes the local selection.
globals
    private constant real MSUI_PERIOD = 0.05
    private constant real MSUI_UPDATE_PERIOD = 0.10
    private constant real MSUI_PRUNE_PERIOD = 0.50
    private constant integer MSUI_MAX = 12
    private constant integer MSUI_PER_ROW = 6
    private constant integer MSUI_RETRIES = 50
    private constant integer MSUI_GROUP_CHILD = 4
    private constant real MSUI_GAP = 0.002
    private constant real MSUI_BAR_H = 0.003
    // Active unit: full size + thin yellow border OVER the icon edge (portrait stays
    // visible); the others are drawn MSUI_INACTIVE_SCALE smaller, WC3 style.
    private constant string MSUI_FOCUS_TEXTURE = "ReplaceableTextures\\TeamColor\\TeamColor04.blp"
    private constant real MSUI_FOCUS_LINE = 0.0016
    private constant real MSUI_INACTIVE_SCALE = 0.85
    // Solid team-colour textures: BACKDROP frames ignore vertex colours.
    private constant string MSUI_HP_TEXTURE = "ReplaceableTextures\\TeamColor\\TeamColor06.blp"
    private constant string MSUI_MP_TEXTURE = "ReplaceableTextures\\TeamColor\\TeamColor01.blp"
    // true = every player starts with the own panel at the "up" preset.
    private constant boolean MSUI_DEFAULT_UP = true
    // Presets: (x, y) = bottom-left of the first icon; rows grow upward by stepY,
    // HP/MP bars sit under each icon (stepY leaves room for them).
    // Icon ~0.024 (a bit larger than the stock debuff icons), raised above the buff row.
    private constant real MSUI_UP_X = 0.330
    private constant real MSUI_UP_Y = 0.135
    private constant real MSUI_UP_STEP_X = 0.026
    private constant real MSUI_UP_STEP_Y = 0.034
    // Summons/clones: checked one update later (dummies get Aloc right after creation).
    private constant integer MSUI_LOCUST = 'Aloc'
    // "left": widescreen strip left of the minimap (off-screen on 4:3 monitors).
    private constant real MSUI_LEFT_X = -0.132
    private constant real MSUI_LEFT_Y = 0.012
    private constant real MSUI_LEFT_STEP_X = 0.022
    private constant real MSUI_LEFT_STEP_Y = 0.029

    // Native panel parent (stable frame), hidden while the own panel is enabled.
    private framehandle MSUI_DetailParent = null
    private framehandle MSUI_NativeGroup = null
    private integer MSUI_Tries = 0
    private timer MSUI_CacheTimer = null

    // Own frames (synced creation).
    private boolean MSUI_Built = false
    private framehandle array MSUI_Slot
    private framehandle array MSUI_Icon
    private framehandle array MSUI_Edge
    // 4 border lines per slot: index slot * 4 + side.
    private framehandle array MSUI_Line
    private framehandle array MSUI_HpBack
    private framehandle array MSUI_Hp
    private framehandle array MSUI_Mp
    private framehandle MSUI_More = null
    private framehandle MSUI_KeyHolder = null
    private framehandle MSUI_MoveButton = null
    private integer MSUI_LocalTogether = -1
    private trigger MSUI_ClickTrigger = null
    private trigger MSUI_KeyTrigger = null

    // Synced per-player state.
    private group array MSUI_Sel
    private group array MSUI_Panel
    private unit array MSUI_Focus
    private integer array MSUI_SeenSig
    private integer array MSUI_AppliedSig
    // Own focus change in flight: the selection we asked for and how many update
    // ticks to wait for its synced events (stale states must not undo the focus).
    private integer array MSUI_ExpectSig
    private integer array MSUI_ExpectTicks
    // 05.12 v4: whole-group restore in two steps (hero alone, then the rest on the next update).
    private integer array MSUI_RestStep
    // 05.12: Update periods new summons wait for a stable own selection (0.1 s each).
    private constant integer MSUI_PENDING_WAIT = 15
    private integer array MSUI_PendingAge
    // 05.12: the ~ cycle began from the whole group (wraps back to it) or from one
    // unit (wraps back to the hero alone).
    private boolean array MSUI_CycleAll
    // 05.12 v5: several (not all) panel members selected -> keep the panel, selected
    // ones full size, the others translucent.
    private boolean array MSUI_Partial
    // 05.12 v5: group move mode. On: orders given to the focused unit are repeated
    // for the other panel members (move / attack / smart / stop / hold / patrol).
    private boolean array MSUI_Together
    // 05.12: switched by the player this game -> the saved settings record (R) no longer overrides it.
    private boolean array MSUI_TogetherTouched
    private boolean MSUI_Relay = false
    private integer MSUI_OrderId = 0
    private integer MSUI_OrderKind = 0
    private real MSUI_OrderX = 0.0
    private real MSUI_OrderY = 0.0
    private widget MSUI_OrderTarget = null
    private unit MSUI_OrderSource = null
    private boolean array MSUI_HasLayout
    private real array MSUI_X
    private real array MSUI_Y
    private real array MSUI_StepX
    private real array MSUI_StepY

    // Enumeration scratch (never a stored unit in local code).
    private integer MSUI_EnumIndex = 0
    private integer MSUI_EnumTarget = -1
    private integer MSUI_EnumPid = 0
    private integer MSUI_EnumSum = 0
    private integer MSUI_EnumMissing = 0
    private unit MSUI_Picked = null
    private group MSUI_Temp = null

    // Local-only paint state.
    private integer MSUI_LocalShown = 0
    private boolean MSUI_LocalVisible = false
    private boolean MSUI_LocalNativeHidden = false
    private real MSUI_LocalX = -1.0
    private real MSUI_LocalY = -1.0
    private real MSUI_LocalStepX = -1.0
    private real MSUI_LocalStepY = -1.0
    private integer array MSUI_LocalType
    // 05.12 v7: unit-type icon paths, filled only in synced code. Object-data reads
    // (BlzGetAbilityIcon) inside the local paint desynced on the first new type.
    private hashtable MSUI_IconCache = null
    // 05.12 v8: synced panel snapshot (pid * MSUI_SNAP + i), see MSUI_Snap.
    private constant integer MSUI_SNAP = 24
    private unit array MSUI_SnapUnit
    private integer array MSUI_SnapN
    private integer array MSUI_SnapTotal
    // 05.12 v9: B toggle: the part of the group selected before B (pid * MSUI_SNAP + i).
    private unit array MSUI_BUnit
    private integer array MSUI_BN
    // Cell centres + full icon size from the layout; per slot: shown state
    // (-1 unknown, 0 inactive, 1 active) and alpha.
    private real array MSUI_LocalCellX
    private real array MSUI_LocalCellY
    private real MSUI_LocalFull = 0.0
    private integer array MSUI_LocalState

    // Synced: units that entered the map for each owner, waiting one update.
    private group array MSUI_Pending
    private player MSUI_EnumPlayer = null
    private boolean MSUI_EnumAdded = false
endglobals

private function MSUI_Valid takes unit u returns boolean
    return u != null and GetUnitTypeId(u) != 0 and not IsUnitType(u, UNIT_TYPE_DEAD)
endfunction

// ---------------------------------------------------------------- public API

// Local: is the own panel shown for this client. Never use in game logic.
function MultiSelect_IsActiveLocal takes nothing returns boolean
    return MSUI_LocalVisible
endfunction

// Synced: the player's current selection as known from synced selection events.
// Safe for game logic; do not modify or destroy the returned group.
function MultiSelect_Selection takes player p returns group
    return MSUI_Sel[GetPlayerId(p)]
endfunction

// Synced: the group shown in the panel (kept while a member is focused).
function MultiSelect_PanelGroup takes player p returns group
    return MSUI_Panel[GetPlayerId(p)]
endfunction

// Synced: focused unit of the panel, null = whole group selected.
function MultiSelect_Focus takes player p returns unit
    return MSUI_Focus[GetPlayerId(p)]
endfunction

// Synced: own panel position. (x, y) = bottom-left of the first icon, 6 per row,
// rows grow upward; icon size = min(stepX, stepY - bars) - gap.
function MultiSelect_SetLayout takes player p, real x, real y, real stepX, real stepY returns nothing
    local integer pid = GetPlayerId(p)
    if stepX <= 0.010 then
        set stepX = MSUI_UP_STEP_X
    endif
    if stepY <= 0.010 then
        set stepY = stepX + 0.008
    endif
    set MSUI_HasLayout[pid] = true
    set MSUI_X[pid] = x
    set MSUI_Y[pid] = y
    set MSUI_StepX[pid] = stepX
    set MSUI_StepY[pid] = stepY
endfunction

// Synced: own panel off, native panel back.
function MultiSelect_ResetLayout takes player p returns nothing
    set MSUI_HasLayout[GetPlayerId(p)] = false
endfunction

// ---------------------------------------------------------------- group helpers (synced or local, no stored units)

private function MSUI_CountEnum takes nothing returns nothing
    if MSUI_Valid(GetEnumUnit()) then
        set MSUI_EnumIndex = MSUI_EnumIndex + 1
    endif
endfunction

private function MSUI_Count takes group g returns integer
    set MSUI_EnumIndex = 0
    call ForGroup(g, function MSUI_CountEnum)
    return MSUI_EnumIndex
endfunction

// Picks the MSUI_EnumTarget-th valid unit (same order/filter as the painter).
private function MSUI_PickEnum takes nothing returns nothing
    if MSUI_Valid(GetEnumUnit()) then
        if MSUI_EnumIndex == MSUI_EnumTarget then
            set MSUI_Picked = GetEnumUnit()
        endif
        set MSUI_EnumIndex = MSUI_EnumIndex + 1
    endif
endfunction

// Index of MSUI_Picked among the valid units, -1 if absent.
private function MSUI_IndexEnum takes nothing returns nothing
    if MSUI_Valid(GetEnumUnit()) then
        if GetEnumUnit() == MSUI_Picked then
            set MSUI_EnumTarget = MSUI_EnumIndex
        endif
        set MSUI_EnumIndex = MSUI_EnumIndex + 1
    endif
endfunction

// ---------------------------------------------------------------- synced selection tracking

// Synced only: remember the icon of a unit type once.
private function MSUI_CacheIcon takes unit u returns nothing
    local integer typeId = GetUnitTypeId(u)
    if typeId != 0 and not HaveSavedString(MSUI_IconCache, typeId, 0) then
        call SaveStr(MSUI_IconCache, typeId, 0, BlzGetAbilityIcon(typeId))
    endif
endfunction

// 05.12 v8: synced snapshot of the panel (same order/filter as MSUI_PickEnum) for
// the local painter and local selects: local code must never run ForGroup.
private function MSUI_SnapEnum takes nothing returns nothing
    local unit u = GetEnumUnit()
    local integer pid = MSUI_EnumPid
    call MSUI_CacheIcon(u)
    if MSUI_Valid(u) then
        if MSUI_SnapTotal[pid] < MSUI_SNAP then
            set MSUI_SnapUnit[pid * MSUI_SNAP + MSUI_SnapTotal[pid]] = u
        endif
        set MSUI_SnapTotal[pid] = MSUI_SnapTotal[pid] + 1
    endif
    set u = null
endfunction

// Synced only.
private function MSUI_Snap takes integer pid returns nothing
    local integer old = MSUI_SnapN[pid]
    local integer i
    set MSUI_SnapTotal[pid] = 0
    set MSUI_EnumPid = pid
    call ForGroup(MSUI_Panel[pid], function MSUI_SnapEnum)
    set i = MSUI_SnapTotal[pid]
    if i > MSUI_SNAP then
        set i = MSUI_SNAP
    endif
    set MSUI_SnapN[pid] = i
    loop
        exitwhen i >= old
        set MSUI_SnapUnit[pid * MSUI_SNAP + i] = null
        set i = i + 1
    endloop
endfunction

private function MSUI_OnSelect takes nothing returns nothing
    call GroupAddUnit(MSUI_Sel[GetPlayerId(GetTriggerPlayer())], GetTriggerUnit())
    call MSUI_CacheIcon(GetTriggerUnit())
endfunction

private function MSUI_OnDeselect takes nothing returns nothing
    call GroupRemoveUnit(MSUI_Sel[GetPlayerId(GetTriggerPlayer())], GetTriggerUnit())
endfunction

private function MSUI_SigEnum takes nothing returns nothing
    if MSUI_Valid(GetEnumUnit()) then
        set MSUI_EnumIndex = MSUI_EnumIndex + 1
        set MSUI_EnumSum = MSUI_EnumSum + GetHandleId(GetEnumUnit())
        set MSUI_Picked = GetEnumUnit()
    endif
endfunction

private function MSUI_MissingEnum takes nothing returns nothing
    if MSUI_Valid(GetEnumUnit()) and not IsUnitInGroup(GetEnumUnit(), MSUI_Panel[MSUI_EnumPid]) then
        set MSUI_EnumMissing = MSUI_EnumMissing + 1
    endif
endfunction

// Two passes: heroes first, so the hero is slot 0 = the default active unit.
// 06.12: only the player's own units go to the panel. A foreign unit in a 2+ selection
// is a stale entry (a missed deselect event), not a real group: another hero clicked
// while it lingered used to open the panel on that hero.
private function MSUI_CopyHeroEnum takes nothing returns nothing
    if MSUI_Valid(GetEnumUnit()) and IsUnitType(GetEnumUnit(), UNIT_TYPE_HERO) and GetOwningPlayer(GetEnumUnit()) == Player(MSUI_EnumPid) then
        call GroupAddUnit(MSUI_Panel[MSUI_EnumPid], GetEnumUnit())
    endif
endfunction

private function MSUI_CopyEnum takes nothing returns nothing
    if MSUI_Valid(GetEnumUnit()) and not IsUnitType(GetEnumUnit(), UNIT_TYPE_HERO) and GetOwningPlayer(GetEnumUnit()) == Player(MSUI_EnumPid) then
        call GroupAddUnit(MSUI_Panel[MSUI_EnumPid], GetEnumUnit())
    endif
endfunction

private function MSUI_ClearPanel takes integer pid returns nothing
    call GroupClear(MSUI_Panel[pid])
    set MSUI_Focus[pid] = null
    set MSUI_Partial[pid] = false
endfunction

private function MSUI_PruneEnum takes nothing returns nothing
    if not MSUI_Valid(GetEnumUnit()) then
        call GroupAddUnit(MSUI_Temp, GetEnumUnit())
    endif
endfunction

// 06.12: a hidden or Locust unit cannot be selected, but hiding it (ShowUnit / Aloc)
// sends no deselect event, so it lingered in the selection and counted as a 2nd unit.
private function MSUI_PruneSelEnum takes nothing returns nothing
    if not MSUI_Valid(GetEnumUnit()) or IsUnitHidden(GetEnumUnit()) or GetUnitAbilityLevel(GetEnumUnit(), MSUI_LOCUST) > 0 then
        call GroupAddUnit(MSUI_Temp, GetEnumUnit())
    endif
endfunction

private function MSUI_PruneDropSel takes nothing returns nothing
    call GroupRemoveUnit(MSUI_Sel[MSUI_EnumPid], GetEnumUnit())
    call GroupRemoveUnit(MSUI_Panel[MSUI_EnumPid], GetEnumUnit())
endfunction

// Synced timer: drop dead/removed units (same on every client).
private function MSUI_Prune takes nothing returns nothing
    local integer pid = 0
    loop
        exitwhen pid >= bj_MAX_PLAYERS
        call ForGroup(MSUI_Sel[pid], function MSUI_PruneSelEnum)
        set MSUI_EnumPid = pid
        call ForGroup(MSUI_Temp, function MSUI_PruneDropSel)
        call GroupClear(MSUI_Temp)
        // The panel keeps a hidden caster (Mirror Image), only dead/removed units leave it.
        call ForGroup(MSUI_Panel[pid], function MSUI_PruneEnum)
        call ForGroup(MSUI_Temp, function MSUI_PruneDropSel)
        call GroupClear(MSUI_Temp)
        if MSUI_Focus[pid] != null and not MSUI_Valid(MSUI_Focus[pid]) then
            set MSUI_Focus[pid] = null
        endif
        if MSUI_Count(MSUI_Panel[pid]) < 2 then
            call MSUI_ClearPanel(pid)
        endif
        call MSUI_Snap(pid)
        set pid = pid + 1
    endloop
endfunction

// ---------------------------------------------------------------- focus actions (synced callers)

// Synced: focus slot `index` of p's panel, or the whole group when index < 0.
// Only the selection change itself is local to p.
private function MSUI_FocusIndex takes player p, integer index returns nothing
    local integer pid = GetPlayerId(p)
    set MSUI_Partial[pid] = false
    if index < 0 then
        set MSUI_Focus[pid] = null
        set MSUI_EnumIndex = 0
        set MSUI_EnumSum = 0
        call ForGroup(MSUI_Panel[pid], function MSUI_SigEnum)
        set MSUI_ExpectSig[pid] = MSUI_EnumIndex * 7919 + MSUI_EnumSum
        set MSUI_ExpectTicks[pid] = 12
        // 05.12 v4: the engine keeps the active subgroup (command card / HUD) of the
        // previous selection while that unit type is still selected, so going from
        // the last summon straight to the group left the summon active. Step 1: the
        // hero (slot 0) alone; step 2 (next MSUI_Update) adds the rest.
        set MSUI_Picked = null
        set MSUI_EnumIndex = 0
        set MSUI_EnumTarget = 0
        call ForGroup(MSUI_Panel[pid], function MSUI_PickEnum)
        set MSUI_EnumTarget = -1
        // 2 = skip one update so the engine has drawn the hero-only selection.
        set MSUI_RestStep[pid] = 2
        if GetLocalPlayer() == p then
            call ClearSelection()
            if MSUI_Picked != null then
                call SelectUnit(MSUI_Picked, true)
            endif
        endif
        set MSUI_Picked = null
        return
    endif
    set MSUI_RestStep[pid] = 0
    set MSUI_Picked = null
    set MSUI_EnumIndex = 0
    set MSUI_EnumTarget = index
    call ForGroup(MSUI_Panel[pid], function MSUI_PickEnum)
    set MSUI_EnumTarget = -1
    if MSUI_Picked != null then
        set MSUI_Focus[pid] = MSUI_Picked
        set MSUI_ExpectSig[pid] = 7919 + GetHandleId(MSUI_Picked)
        set MSUI_ExpectTicks[pid] = 12
        if GetLocalPlayer() == p then
            call ClearSelection()
            call SelectUnit(MSUI_Picked, true)
        endif
    endif
    set MSUI_Picked = null
endfunction

// Synced: index of the focused unit in p's panel, -1 = whole group.
private function MSUI_FocusedIndex takes integer pid returns integer
    if MSUI_Focus[pid] == null then
        return -1
    endif
    set MSUI_Picked = MSUI_Focus[pid]
    set MSUI_EnumIndex = 0
    set MSUI_EnumTarget = -1
    call ForGroup(MSUI_Panel[pid], function MSUI_IndexEnum)
    set MSUI_Picked = null
    return MSUI_EnumTarget
endfunction

// ---------------------------------------------------------------- summons / clones (synced)

// A new own unit worth showing: alive, selectable, not a dummy or building.
private function MSUI_Showable takes unit u returns boolean
    return MSUI_Valid(u) and GetUnitAbilityLevel(u, MSUI_LOCUST) == 0 and not IsUnitHidden(u) and BlzIsUnitSelectable(u) and not IsUnitType(u, UNIT_TYPE_STRUCTURE)
endfunction

private function MSUI_OnEnter takes nothing returns nothing
    local unit u = GetTriggerUnit()
    local integer pid = GetPlayerId(GetOwningPlayer(u))
    if pid >= 0 and pid < bj_MAX_PLAYERS and GetPlayerController(Player(pid)) == MAP_CONTROL_USER then
        call GroupAddUnit(MSUI_Pending[pid], u)
    endif
    set u = null
endfunction

private function MSUI_PendingEnum takes nothing returns nothing
    local unit u = GetEnumUnit()
    local integer pid = MSUI_EnumPid
    if MSUI_Showable(u) and GetOwningPlayer(u) == MSUI_EnumPlayer and not IsUnitInGroup(u, MSUI_Panel[pid]) then
        call GroupAddUnit(MSUI_Panel[pid], u)
        set MSUI_EnumAdded = true
    endif
    set u = null
endfunction

// Synced: show the owner's new summons/clones in the panel at once. One own unit
// selected -> panel = [that unit, summons], focus stays on it (the sticky mode);
// panel already shown -> summons are appended (whole group: re-selected, hero last).
private function MSUI_TakePending takes integer pid, integer n, unit single returns nothing
    local player p = Player(pid)
    local boolean groupMode
    if FirstOfGroup(MSUI_Pending[pid]) == null then
        set MSUI_PendingAge[pid] = 0
        set p = null
        return
    endif
    set groupMode = MSUI_Count(MSUI_Panel[pid]) >= 2
    if not groupMode then
        if n != 1 or single == null or GetOwningPlayer(single) != p then
            // 05.12: Mirror Image (Bunshin Scroll) hides the caster (nothing selected),
            // then briefly selects caster + images before the item keeps only the hero.
            // Wait for a stable own single selection instead of dropping the summons;
            // drop at once only when one foreign unit is selected.
            set MSUI_PendingAge[pid] = MSUI_PendingAge[pid] + 1
            if n == 1 or MSUI_PendingAge[pid] > MSUI_PENDING_WAIT then
                call GroupClear(MSUI_Pending[pid])
                set MSUI_PendingAge[pid] = 0
            endif
            set p = null
            return
        endif
        call GroupClear(MSUI_Panel[pid])
        call GroupAddUnit(MSUI_Panel[pid], single)
    endif
    set MSUI_EnumPid = pid
    set MSUI_EnumPlayer = p
    set MSUI_EnumAdded = false
    call ForGroup(MSUI_Pending[pid], function MSUI_PendingEnum)
    call GroupClear(MSUI_Pending[pid])
    set MSUI_PendingAge[pid] = 0
    set MSUI_EnumPlayer = null
    if not groupMode then
        if MSUI_EnumAdded then
            set MSUI_Focus[pid] = single
            set MSUI_CycleAll[pid] = false
        else
            call GroupClear(MSUI_Panel[pid])
        endif
    elseif MSUI_EnumAdded and MSUI_Focus[pid] == null then
        call MSUI_FocusIndex(p, -1)
    endif
    set p = null
endfunction

// Synced timer: apply a selection only after it is stable for one period, so the
// short transient states of a selection change (all deselected, half selected)
// never reset the panel.
private function MSUI_Update takes nothing returns nothing
    local integer pid = 0
    local integer n
    local integer sig
    local integer k
    local unit single
    loop
        exitwhen pid >= bj_MAX_PLAYERS
        set MSUI_EnumIndex = 0
        set MSUI_EnumSum = 0
        set MSUI_Picked = null
        call ForGroup(MSUI_Sel[pid], function MSUI_SigEnum)
        set n = MSUI_EnumIndex
        set single = MSUI_Picked
        set MSUI_Picked = null
        set sig = n * 7919 + MSUI_EnumSum
        if not MSUI_HasLayout[pid] then
            // 05.12 v6: "-ms off" switches the whole system off for this player
            // (no own selection changes, no order relay, native group panel).
            call GroupClear(MSUI_Pending[pid])
            call MSUI_ClearPanel(pid)
            set MSUI_RestStep[pid] = 0
            set MSUI_ExpectTicks[pid] = 0
            set n = 0
            set sig = 0
            set MSUI_SeenSig[pid] = 0
            set MSUI_AppliedSig[pid] = 0
        endif
        call MSUI_TakePending(pid, n, single)
        if MSUI_RestStep[pid] > 1 then
            set MSUI_RestStep[pid] = MSUI_RestStep[pid] - 1
        elseif MSUI_RestStep[pid] == 1 and ((n == 1 and single != null and IsUnitInGroup(single, MSUI_Panel[pid])) or MSUI_ExpectTicks[pid] <= 8) then
            // Step 2 of the whole-group restore, once the hero-only selection has
            // synced (or after ~0.4 s): add the other panel members; the active
            // subgroup stays the hero's.
            set MSUI_RestStep[pid] = 0
            call MSUI_Snap(pid)
            if GetLocalPlayer() == Player(pid) then
                // Plain loop over the synced snapshot (ForGroup in a local block desyncs).
                set k = 1
                loop
                    exitwhen k >= MSUI_SnapN[pid]
                    call SelectUnit(MSUI_SnapUnit[pid * MSUI_SNAP + k], true)
                    set k = k + 1
                endloop
            endif
        endif
        if MSUI_ExpectTicks[pid] > 0 then
            // Wait for the selection we set ourselves (fast ~ presses used to jump back).
            if sig == MSUI_ExpectSig[pid] then
                set MSUI_ExpectTicks[pid] = 0
                set MSUI_SeenSig[pid] = sig
                set MSUI_AppliedSig[pid] = sig
            else
                set MSUI_ExpectTicks[pid] = MSUI_ExpectTicks[pid] - 1
            endif
        elseif sig != MSUI_SeenSig[pid] then
            set MSUI_SeenSig[pid] = sig
        elseif sig != MSUI_AppliedSig[pid] then
            set MSUI_AppliedSig[pid] = sig
            if n >= 2 then
                // Whole group selected: keep the panel order if it is the same set.
                set MSUI_EnumPid = pid
                set MSUI_EnumMissing = 0
                call ForGroup(MSUI_Sel[pid], function MSUI_MissingEnum)
                set MSUI_Partial[pid] = false
                if MSUI_EnumMissing == 0 and MSUI_Count(MSUI_Panel[pid]) > n then
                    // 05.12 v5: a part of the group: keep the panel, mark the selected ones.
                    set MSUI_Partial[pid] = true
                elseif MSUI_EnumMissing > 0 or MSUI_Count(MSUI_Panel[pid]) != n then
                    call GroupClear(MSUI_Panel[pid])
                    call ForGroup(MSUI_Sel[pid], function MSUI_CopyHeroEnum)
                    call ForGroup(MSUI_Sel[pid], function MSUI_CopyEnum)
                endif
                set MSUI_Focus[pid] = null
                if MSUI_Count(MSUI_Panel[pid]) < 2 then
                    // 06.12: fewer than 2 own units: no group (stale/foreign entries only).
                    call MSUI_ClearPanel(pid)
                endif
            elseif n == 1 and IsUnitInGroup(single, MSUI_Panel[pid]) and MSUI_Count(MSUI_Panel[pid]) >= 2 then
                // One member selected: keep the panel, focus on it.
                set MSUI_Partial[pid] = false
                set MSUI_Focus[pid] = single
                set MSUI_CycleAll[pid] = false
            elseif n == 0 then
                // 05.12: nothing selected (caster hidden by Mirror Image etc.): keep the
                // panel; the next real selection decides (dead units go via Prune).
            else
                call MSUI_ClearPanel(pid)
            endif
        endif
        // Synced: snapshot + icons of every panel member for the local painter.
        call MSUI_Snap(pid)
        set pid = pid + 1
    endloop
    set single = null
endfunction

// ---------------------------------------------------------------- local painting

private function MSUI_PlaceLocal takes integer pid returns nothing
    local integer i = 0
    local integer row
    local integer col
    local real size = RMinBJ(MSUI_StepX[pid], MSUI_StepY[pid] - 2.0 * MSUI_BAR_H - MSUI_GAP) - MSUI_GAP
    loop
        exitwhen i >= MSUI_MAX
        set row = i / MSUI_PER_ROW
        set col = i - row * MSUI_PER_ROW
        // (x, y) of the layout = bottom-left of the first full-size cell.
        set MSUI_LocalCellX[i] = MSUI_X[pid] + I2R(col) * MSUI_StepX[pid] + size * 0.5
        set MSUI_LocalCellY[i] = MSUI_Y[pid] + I2R(row) * MSUI_StepY[pid] + size * 0.5
        set MSUI_LocalState[i] = -1
        set i = i + 1
    endloop
    set MSUI_LocalFull = size
    set MSUI_LocalX = MSUI_X[pid]
    set MSUI_LocalY = MSUI_Y[pid]
    set MSUI_LocalStepX = MSUI_StepX[pid]
    set MSUI_LocalStepY = MSUI_StepY[pid]
endfunction

// Local: size the slot for its state (1 = active: full size + border; 2 = selected
// part of the group: full size; 3 = not selected while a part is: small, translucent).
private function MSUI_SizeSlot takes integer i, integer state returns nothing
    local real size = MSUI_LocalFull
    local integer k = 0
    local integer alpha = 255
    if state == 0 or state == 3 then
        set size = size * MSUI_INACTIVE_SCALE
    endif
    if state == 3 then
        set alpha = 110
    endif
    call BlzFrameSetAlpha(MSUI_Icon[i], alpha)
    call BlzFrameSetAlpha(MSUI_Edge[i], alpha)
    call BlzFrameSetAlpha(MSUI_HpBack[i], IMinBJ(alpha, 200))
    call BlzFrameClearAllPoints(MSUI_Slot[i])
    call BlzFrameSetAbsPoint(MSUI_Slot[i], FRAMEPOINT_CENTER, MSUI_LocalCellX[i], MSUI_LocalCellY[i])
    call BlzFrameSetSize(MSUI_Slot[i], size, size)
    call BlzFrameClearAllPoints(MSUI_HpBack[i])
    call BlzFrameSetPoint(MSUI_HpBack[i], FRAMEPOINT_TOPLEFT, MSUI_Slot[i], FRAMEPOINT_BOTTOMLEFT, 0.0, -0.001)
    call BlzFrameSetSize(MSUI_HpBack[i], size, 2.0 * MSUI_BAR_H)
    // Direct visibility: WUI_Show skips frames whose parent is hidden (it reads
    // BlzFrameIsVisible), so a line could stay "on" while its slot was hidden.
    loop
        exitwhen k >= 4
        call BlzFrameSetVisible(MSUI_Line[i * 4 + k], state == 1)
        set k = k + 1
    endloop
    set MSUI_LocalState[i] = state
endfunction

// Local: paint slot i with snapshot unit u (no ForGroup, no shared enum globals).
// Active = the focused unit, or slot 0 (the hero) while the whole group is selected.
private function MSUI_PaintSlot takes integer pid, integer i, unit u returns nothing
    local integer typeId
    local integer state = 0
    local unit focus = MSUI_Focus[pid]
    local real width
    local real maxLife
    local real maxMana
    if not MSUI_Valid(u) then
        // Died since the last snapshot: the next synced update drops it.
        set focus = null
        return
    endif
    if MSUI_Partial[pid] then
        if IsUnitInGroup(u, MSUI_Sel[pid]) then
            set state = 2
        else
            set state = 3
        endif
    elseif u == focus then
        set state = 1
    elseif focus != null then
        // 05.12 v6: one member focused -> the others are not selected: translucent.
        set state = 3
    elseif i == 0 then
        set state = 1
    endif
    if MSUI_LocalState[i] != state then
        call MSUI_SizeSlot(i, state)
    endif
    set typeId = GetUnitTypeId(u)
    // Local: read the synced cache only; not cached yet -> retry next tick.
    if MSUI_LocalType[i] != typeId and HaveSavedString(MSUI_IconCache, typeId, 0) then
        set MSUI_LocalType[i] = typeId
        call BlzFrameSetTexture(MSUI_Icon[i], LoadStr(MSUI_IconCache, typeId, 0), 0, true)
    endif
    set width = BlzFrameGetWidth(MSUI_Slot[i])
    set maxLife = GetUnitState(u, UNIT_STATE_MAX_LIFE)
    set maxMana = GetUnitState(u, UNIT_STATE_MAX_MANA)
    if maxLife > 0.0 then
        call BlzFrameSetSize(MSUI_Hp[i], RMaxBJ(0.001, width * GetWidgetLife(u) / maxLife), MSUI_BAR_H)
    endif
    if maxMana > 0.0 then
        call BlzFrameSetSize(MSUI_Mp[i], RMaxBJ(0.001, width * GetUnitState(u, UNIT_STATE_MANA) / maxMana), MSUI_BAR_H)
        call WUI_Show(MSUI_Mp[i], true)
    else
        call WUI_Show(MSUI_Mp[i], false)
    endif
    call WUI_Show(MSUI_Slot[i], true)
    call WUI_Show(MSUI_HpBack[i], true)
    set u = null
    set focus = null
endfunction

private function MSUI_HideLocal takes nothing returns nothing
    local integer i = 0
    loop
        exitwhen i >= MSUI_MAX
        call WUI_Show(MSUI_Slot[i], false)
        call WUI_Show(MSUI_HpBack[i], false)
        set i = i + 1
    endloop
    call WUI_Show(MSUI_More, false)
    call WUI_Show(MSUI_KeyHolder, false)
    call BlzFrameSetVisible(MSUI_MoveButton, false)
    set MSUI_LocalShown = 0
    set MSUI_LocalVisible = false
endfunction

// Synced timer, local body.
private function MSUI_Tick takes nothing returns nothing
    local integer pid = GetPlayerId(GetLocalPlayer())
    local integer n
    local integer i
    if not MSUI_Built then
        return
    endif
    if not MSUI_HasLayout[pid] then
        if MSUI_LocalVisible then
            call MSUI_HideLocal()
        endif
        if MSUI_LocalNativeHidden then
            call WUI_Show(MSUI_NativeGroup, true)
            set MSUI_LocalNativeHidden = false
        endif
        return
    endif
    if MSUI_NativeGroup != null and BlzFrameIsVisible(MSUI_NativeGroup) then
        call BlzFrameSetVisible(MSUI_NativeGroup, false)
        set MSUI_LocalNativeHidden = true
    endif
    // 05.12 v8: NO ForGroup/ForForce here (local body: ForGroup over a group of
    // another size than on the other clients desyncs). Read the synced snapshot.
    if MSUI_SnapTotal[pid] < 2 then
        if MSUI_LocalVisible then
            call MSUI_HideLocal()
        endif
        return
    endif
    if MSUI_LocalX != MSUI_X[pid] or MSUI_LocalY != MSUI_Y[pid] or MSUI_LocalStepX != MSUI_StepX[pid] or MSUI_LocalStepY != MSUI_StepY[pid] then
        call MSUI_PlaceLocal(pid)
    endif
    set n = MSUI_SnapN[pid]
    if n > MSUI_MAX then
        set n = MSUI_MAX
    endif
    set i = 0
    loop
        exitwhen i >= n
        call MSUI_PaintSlot(pid, i, MSUI_SnapUnit[pid * MSUI_SNAP + i])
        set i = i + 1
    endloop
    set i = n
    loop
        exitwhen i >= MSUI_LocalShown
        call WUI_Show(MSUI_Slot[i], false)
        call WUI_Show(MSUI_HpBack[i], false)
        set i = i + 1
    endloop
    set MSUI_LocalShown = n
    if MSUI_SnapTotal[pid] > MSUI_MAX then
        call BlzFrameSetText(MSUI_More, "+" + I2S(MSUI_SnapTotal[pid] - MSUI_MAX))
        call WUI_Show(MSUI_More, true)
    else
        call WUI_Show(MSUI_More, false)
    endif
    call WUI_Show(MSUI_KeyHolder, true)
    call BlzFrameSetVisible(MSUI_MoveButton, true)
    if IntegerTertiaryOp(MSUI_Together[pid], 1, 0) != MSUI_LocalTogether then
        set MSUI_LocalTogether = IntegerTertiaryOp(MSUI_Together[pid], 1, 0)
        call WUI_SetToggleState(MSUI_MoveButton, MSUI_Together[pid])
    endif
    set MSUI_LocalVisible = true
endfunction

// ---------------------------------------------------------------- input (synced)

// Click an icon: focus it; click the focused icon again: whole group.
private function MSUI_OnClick takes nothing returns nothing
    local player p = GetTriggerPlayer()
    local framehandle f = BlzGetTriggerFrame()
    local integer i = 0
    local integer slot = -1
    loop
        exitwhen i >= MSUI_MAX or slot >= 0
        if MSUI_Slot[i] == f then
            set slot = i
        endif
        set i = i + 1
    endloop
    if slot >= 0 and MSUI_Count(MSUI_Panel[GetPlayerId(p)]) >= 2 then
        set MSUI_CycleAll[GetPlayerId(p)] = false
        if slot == MSUI_FocusedIndex(GetPlayerId(p)) then
            call MSUI_FocusIndex(p, -1)
        else
            call MSUI_FocusIndex(p, slot)
        endif
    endif
    set p = null
    set f = null
    // Full reset: otherwise the clicked slot keeps the keyboard focus and ~ is lost.
    call WUI_ResetClickedButtonFocus()
endfunction

// Group hotkey (default ~), WC3 Tab style. With the whole group selected the hero
// (slot 0) is already the active one, so the first press goes to the 2nd unit:
// whole group -> 2nd -> 3rd -> ... -> last -> whole group.
private function MSUI_OnKey takes nothing returns nothing
    local player p = GetTriggerPlayer()
    local integer pid = GetPlayerId(p)
    local integer n = MSUI_Count(MSUI_Panel[pid])
    local integer next
    if n >= 2 then
        if MSUI_Focus[pid] == null then
            set MSUI_CycleAll[pid] = true
        endif
        set next = MSUI_FocusedIndex(pid) + 1
        if next == 0 then
            set next = 1
        endif
        if next >= n or next >= MSUI_MAX then
            // Back to where the cycle began: the whole group, or the hero alone.
            if MSUI_CycleAll[pid] then
                set next = -1
            else
                set next = 0
            endif
        endif
        call MSUI_FocusIndex(p, next)
    endif
    set p = null
endfunction

// Synced: restore the part saved by B (one unit = focus, several = partial).
private function MSUI_RestoreSaved takes player p returns nothing
    local integer pid = GetPlayerId(p)
    local integer i = 0
    local integer k = 0
    local integer sum = 0
    local unit u
    // Keep only members that are still valid and in the panel (compacted).
    loop
        exitwhen i >= MSUI_BN[pid]
        set u = MSUI_BUnit[pid * MSUI_SNAP + i]
        set MSUI_BUnit[pid * MSUI_SNAP + i] = null
        if MSUI_Valid(u) and IsUnitInGroup(u, MSUI_Panel[pid]) then
            set MSUI_BUnit[pid * MSUI_SNAP + k] = u
            set sum = sum + GetHandleId(u)
            set k = k + 1
        endif
        set i = i + 1
    endloop
    set MSUI_BN[pid] = k
    set u = null
    if k == 0 then
        call MSUI_FocusIndex(p, -1)
        return
    endif
    set MSUI_RestStep[pid] = 0
    set MSUI_ExpectSig[pid] = k * 7919 + sum
    set MSUI_ExpectTicks[pid] = 12
    if k == 1 then
        set MSUI_Partial[pid] = false
        set MSUI_Focus[pid] = MSUI_BUnit[pid * MSUI_SNAP]
    else
        set MSUI_Partial[pid] = true
        set MSUI_Focus[pid] = null
    endif
    if GetLocalPlayer() == p then
        // Plain loop over a synced array (no ForGroup in local code).
        call ClearSelection()
        set i = 0
        loop
            exitwhen i >= k
            call SelectUnit(MSUI_BUnit[pid * MSUI_SNAP + i], true)
            set i = i + 1
        endloop
    endif
endfunction

// 05.12 v5/v9: Select Group hotkey (B) is a toggle. A part selected (one unit or
// several) -> remember it, select the whole group; whole group selected -> back to
// the remembered part.
private function MSUI_OnSelectAllKey takes nothing returns nothing
    local player p = GetTriggerPlayer()
    local integer pid = GetPlayerId(p)
    local integer i = 0
    local integer k = 0
    local unit u
    if MSUI_Count(MSUI_Panel[pid]) < 2 then
        set p = null
        return
    endif
    if MSUI_Focus[pid] == null and not MSUI_Partial[pid] then
        if MSUI_BN[pid] > 0 then
            call MSUI_RestoreSaved(p)
        else
            call MSUI_FocusIndex(p, -1)
        endif
        set p = null
        return
    endif
    call MSUI_Snap(pid)
    loop
        exitwhen i >= MSUI_SnapN[pid]
        set u = MSUI_SnapUnit[pid * MSUI_SNAP + i]
        if IsUnitInGroup(u, MSUI_Sel[pid]) or u == MSUI_Focus[pid] then
            set MSUI_BUnit[pid * MSUI_SNAP + k] = u
            set k = k + 1
        endif
        set i = i + 1
    endloop
    set i = k
    loop
        exitwhen i >= MSUI_BN[pid]
        set MSUI_BUnit[pid * MSUI_SNAP + i] = null
        set i = i + 1
    endloop
    set MSUI_BN[pid] = k
    set u = null
    call MSUI_FocusIndex(p, -1)
    set p = null
endfunction

// ---------------------------------------------------------------- group move mode (synced)

function MultiSelect_TogetherOf takes integer pid returns boolean
    return MSUI_Together[pid]
endfunction

function MultiSelect_SetTogether takes integer pid, boolean on returns nothing
    set MSUI_Together[pid] = on
    set MSUI_TogetherTouched[pid] = true
endfunction

// Saved settings (SaveLoad record "R,0/1"): applied unless the player already switched it.
function MultiSelect_ApplySavedTogether takes integer pid, boolean on returns nothing
    if pid >= 0 and pid < bj_MAX_PLAYERS and not MSUI_TogetherTouched[pid] then
        set MSUI_Together[pid] = on
    endif
endfunction

private function MSUI_ToggleTogether takes player p returns nothing
    local integer pid = GetPlayerId(p)
    set MSUI_Together[pid] = not MSUI_Together[pid]
    set MSUI_TogetherTouched[pid] = true
    if MSUI_Together[pid] then
        call WUI_Notice(p, 2.50, WUI_GOLD + "Group move: together|r (orders to the focused unit go to the whole group)")
    else
        call WUI_Notice(p, 2.50, WUI_GOLD + "Group move: single|r (only the focused unit moves)")
    endif
endfunction

private function MSUI_OnMoveModeKey takes nothing returns nothing
    call MSUI_ToggleTogether(GetTriggerPlayer())
endfunction

private function MSUI_OnMoveModeClick takes nothing returns nothing
    call MSUI_ToggleTogether(GetTriggerPlayer())
    call WUI_ResetClickedButtonFocus()
endfunction

private function MSUI_RelayEnum takes nothing returns nothing
    local unit u = GetEnumUnit()
    if u != MSUI_OrderSource and MSUI_Valid(u) and GetWidgetLife(u) > 0.405 then
        if MSUI_OrderKind == 1 then
            call IssuePointOrderById(u, MSUI_OrderId, MSUI_OrderX, MSUI_OrderY)
        elseif MSUI_OrderKind == 2 then
            call IssueTargetOrderById(u, MSUI_OrderId, MSUI_OrderTarget)
        else
            call IssueImmediateOrderById(u, MSUI_OrderId)
        endif
    endif
    set u = null
endfunction

// Order events (synced). Only move-type orders of the focused unit, never spells.
private function MSUI_OnOrder takes nothing returns boolean
    local unit u
    local integer pid
    local integer id
    if MSUI_Relay then
        return false
    endif
    set u = GetTriggerUnit()
    set pid = GetPlayerId(GetOwningPlayer(u))
    if pid < 0 or pid >= bj_MAX_PLAYERS or not MSUI_Together[pid] or MSUI_Focus[pid] != u then
        set u = null
        return false
    endif
    set id = GetIssuedOrderId()
    if id != 851971 and id != 851972 and id != 851983 and id != 851986 and id != 851990 and id != 851993 then
        set u = null
        return false
    endif
    set MSUI_OrderId = id
    set MSUI_OrderSource = u
    if GetTriggerEventId() == EVENT_PLAYER_UNIT_ISSUED_POINT_ORDER then
        set MSUI_OrderKind = 1
        set MSUI_OrderX = GetOrderPointX()
        set MSUI_OrderY = GetOrderPointY()
    elseif GetTriggerEventId() == EVENT_PLAYER_UNIT_ISSUED_TARGET_ORDER then
        set MSUI_OrderKind = 2
        set MSUI_OrderTarget = GetOrderTarget()
    else
        set MSUI_OrderKind = 0
    endif
    set MSUI_Relay = true
    call ForGroup(MSUI_Panel[pid], function MSUI_RelayEnum)
    set MSUI_Relay = false
    set MSUI_OrderSource = null
    set MSUI_OrderTarget = null
    set u = null
    return false
endfunction

// ---------------------------------------------------------------- frames (synced)

private function MSUI_Build takes nothing returns nothing
    local framehandle root = WUI_GetRoot()
    local integer i = 0
    local trigger moveClick
    if MSUI_Built or root == null then
        set root = null
        return
    endif
    set MSUI_ClickTrigger = CreateTrigger()
    loop
        exitwhen i >= MSUI_MAX
        set MSUI_Slot[i] = BlzCreateFrameByType("BUTTON", "WOSGroupSlot", root, "", i)
        call BlzFrameSetLevel(MSUI_Slot[i], 6)
        set MSUI_Icon[i] = BlzCreateFrameByType("BACKDROP", "WOSGroupSlotIcon", MSUI_Slot[i], "", i)
        call BlzFrameSetAllPoints(MSUI_Icon[i], MSUI_Slot[i])
        call BlzFrameSetEnable(MSUI_Icon[i], false)
        set MSUI_Edge[i] = BlzCreateFrameByType("BACKDROP", "WOSGroupSlotEdge", MSUI_Slot[i], "", i)
        call BlzFrameSetAllPoints(MSUI_Edge[i], MSUI_Slot[i])
        call WUI_ThemeTexture(MSUI_Edge[i], WUI_ICON_FRAME, 0, true)
        call BlzFrameSetEnable(MSUI_Edge[i], false)
        // Focus border: 4 thin lines on the icon edge, the portrait stays visible.
        set MSUI_Line[i * 4] = BlzCreateFrameByType("BACKDROP", "WOSGroupSlotFocusT", MSUI_Slot[i], "", i)
        call BlzFrameSetPoint(MSUI_Line[i * 4], FRAMEPOINT_TOPLEFT, MSUI_Slot[i], FRAMEPOINT_TOPLEFT, 0.0, 0.0)
        call BlzFrameSetPoint(MSUI_Line[i * 4], FRAMEPOINT_BOTTOMRIGHT, MSUI_Slot[i], FRAMEPOINT_TOPRIGHT, 0.0, -MSUI_FOCUS_LINE)
        set MSUI_Line[i * 4 + 1] = BlzCreateFrameByType("BACKDROP", "WOSGroupSlotFocusB", MSUI_Slot[i], "", i)
        call BlzFrameSetPoint(MSUI_Line[i * 4 + 1], FRAMEPOINT_TOPLEFT, MSUI_Slot[i], FRAMEPOINT_BOTTOMLEFT, 0.0, MSUI_FOCUS_LINE)
        call BlzFrameSetPoint(MSUI_Line[i * 4 + 1], FRAMEPOINT_BOTTOMRIGHT, MSUI_Slot[i], FRAMEPOINT_BOTTOMRIGHT, 0.0, 0.0)
        set MSUI_Line[i * 4 + 2] = BlzCreateFrameByType("BACKDROP", "WOSGroupSlotFocusL", MSUI_Slot[i], "", i)
        call BlzFrameSetPoint(MSUI_Line[i * 4 + 2], FRAMEPOINT_TOPLEFT, MSUI_Slot[i], FRAMEPOINT_TOPLEFT, 0.0, 0.0)
        call BlzFrameSetPoint(MSUI_Line[i * 4 + 2], FRAMEPOINT_BOTTOMRIGHT, MSUI_Slot[i], FRAMEPOINT_BOTTOMLEFT, MSUI_FOCUS_LINE, 0.0)
        set MSUI_Line[i * 4 + 3] = BlzCreateFrameByType("BACKDROP", "WOSGroupSlotFocusR", MSUI_Slot[i], "", i)
        call BlzFrameSetPoint(MSUI_Line[i * 4 + 3], FRAMEPOINT_TOPLEFT, MSUI_Slot[i], FRAMEPOINT_TOPRIGHT, -MSUI_FOCUS_LINE, 0.0)
        call BlzFrameSetPoint(MSUI_Line[i * 4 + 3], FRAMEPOINT_BOTTOMRIGHT, MSUI_Slot[i], FRAMEPOINT_BOTTOMRIGHT, 0.0, 0.0)
        set MSUI_EnumIndex = 0
        loop
            exitwhen MSUI_EnumIndex >= 4
            call BlzFrameSetTexture(MSUI_Line[i * 4 + MSUI_EnumIndex], MSUI_FOCUS_TEXTURE, 0, true)
            call BlzFrameSetEnable(MSUI_Line[i * 4 + MSUI_EnumIndex], false)
            call BlzFrameSetVisible(MSUI_Line[i * 4 + MSUI_EnumIndex], false)
            set MSUI_EnumIndex = MSUI_EnumIndex + 1
        endloop
        set MSUI_HpBack[i] = BlzCreateFrameByType("BACKDROP", "WOSGroupSlotBars", root, "", i)
        call BlzFrameSetTexture(MSUI_HpBack[i], "Textures\\black32.blp", 0, true)
        call BlzFrameSetAlpha(MSUI_HpBack[i], 200)
        call BlzFrameSetEnable(MSUI_HpBack[i], false)
        set MSUI_Hp[i] = BlzCreateFrameByType("BACKDROP", "WOSGroupSlotHp", MSUI_HpBack[i], "", i)
        call BlzFrameSetPoint(MSUI_Hp[i], FRAMEPOINT_TOPLEFT, MSUI_HpBack[i], FRAMEPOINT_TOPLEFT, 0.0, 0.0)
        call BlzFrameSetTexture(MSUI_Hp[i], MSUI_HP_TEXTURE, 0, true)
        call BlzFrameSetEnable(MSUI_Hp[i], false)
        set MSUI_Mp[i] = BlzCreateFrameByType("BACKDROP", "WOSGroupSlotMp", MSUI_HpBack[i], "", i)
        call BlzFrameSetPoint(MSUI_Mp[i], FRAMEPOINT_BOTTOMLEFT, MSUI_HpBack[i], FRAMEPOINT_BOTTOMLEFT, 0.0, 0.0)
        call BlzFrameSetTexture(MSUI_Mp[i], MSUI_MP_TEXTURE, 0, true)
        call BlzFrameSetEnable(MSUI_Mp[i], false)
        call BlzFrameSetVisible(MSUI_Slot[i], false)
        call BlzFrameSetVisible(MSUI_HpBack[i], false)
        call BlzTriggerRegisterFrameEvent(MSUI_ClickTrigger, MSUI_Slot[i], FRAMEEVENT_CONTROL_CLICK)
        set MSUI_LocalType[i] = 0
        set MSUI_LocalState[i] = -1
        set i = i + 1
    endloop
    set MSUI_More = BlzCreateFrameByType("TEXT", "WOSGroupMore", root, "", 0)
    call BlzFrameSetPoint(MSUI_More, FRAMEPOINT_LEFT, MSUI_Slot[MSUI_PER_ROW - 1], FRAMEPOINT_RIGHT, 0.004, 0.0)
    call BlzFrameSetSize(MSUI_More, 0.030, 0.014)
    call BlzFrameSetEnable(MSUI_More, false)
    call BlzFrameSetVisible(MSUI_More, false)
    call TriggerAddAction(MSUI_ClickTrigger, function MSUI_OnClick)
    // Rebindable group hotkey: its key-cap badge sits left of the first icon and
    // shows/hides with the panel (display only; rebind in Settings > Group Focus).
    set MSUI_KeyHolder = WUI_Passive("WOSGroupKeyHolder", root)
    call BlzFrameSetSize(MSUI_KeyHolder, 0.012, 0.012)
    call BlzFrameSetPoint(MSUI_KeyHolder, FRAMEPOINT_RIGHT, MSUI_Slot[0], FRAMEPOINT_LEFT, -0.006, 0.0)
    call BlzFrameSetVisible(MSUI_KeyHolder, false)
    set MSUI_KeyTrigger = CreateTrigger()
    call TriggerAddAction(MSUI_KeyTrigger, function MSUI_OnKey)
    // onRelease: one step per press (holding the key does not spin through the group).
    call WUI_RegisterHotkeyEx(WUI_HOTKEY_GROUP, MSUI_KeyTrigger, OSKEY_OEM_3, "~", false, MSUI_KeyHolder, MSUI_KeyHolder, true)
    // 05.12 v5: move mode switch left of the ~ badge (shows with the panel).
    // 05.12 v9: same size and line as the ~ badge (anchored to the badge itself).
    set MSUI_MoveButton = WUI_ToggleButton("WOSGroupMoveMode", 0.300, 0.150, 0.0115, "UI\\WOS\\glyph-link.blp")
    call BlzFrameClearAllPoints(MSUI_MoveButton)
    if WUI_HotkeyBadgeFrame(WUI_HOTKEY_GROUP) != null then
        call BlzFrameSetPoint(MSUI_MoveButton, FRAMEPOINT_RIGHT, WUI_HotkeyBadgeFrame(WUI_HOTKEY_GROUP), FRAMEPOINT_LEFT, -0.002, 0.0)
    else
        call BlzFrameSetPoint(MSUI_MoveButton, FRAMEPOINT_RIGHT, MSUI_KeyHolder, FRAMEPOINT_LEFT, -0.003, 0.0)
    endif
    call WUI_Tooltip(MSUI_MoveButton, "|cfff4f8fcGROUP MOVE|r|nOn: an order to the focused unit (move, attack, stop, hold) goes to the whole group.|nOff: only the focused unit obeys.|nHotkey in Settings (default N).")
    call BlzFrameSetVisible(MSUI_MoveButton, false)
    set moveClick = CreateTrigger()
    call BlzTriggerRegisterFrameEvent(moveClick, MSUI_MoveButton, FRAMEEVENT_CONTROL_CLICK)
    call TriggerAddAction(moveClick, function MSUI_OnMoveModeClick)
    set moveClick = null
    // Settings-only keys (no badge): select the whole group, move mode.
    set MSUI_KeyTrigger = CreateTrigger()
    call TriggerAddAction(MSUI_KeyTrigger, function MSUI_OnSelectAllKey)
    call WUI_RegisterHotkeyEx(WUI_HOTKEY_SELECTALL, MSUI_KeyTrigger, OSKEY_X, "Alt+X", false, WUI_HiddenHotkeyParent(), WUI_HiddenHotkeyParent(), true)
    set MSUI_KeyTrigger = CreateTrigger()
    call TriggerAddAction(MSUI_KeyTrigger, function MSUI_OnMoveModeKey)
    call WUI_RegisterHotkeyEx(WUI_HOTKEY_MOVEMODE, MSUI_KeyTrigger, OSKEY_N, "N", false, WUI_HiddenHotkeyParent(), WUI_HiddenHotkeyParent(), true)
    set MSUI_KeyTrigger = null
    set MSUI_Built = true
    set root = null
endfunction

// ---------------------------------------------------------------- native panel lookup (synced)

// bottomUI child 4 must be the native group panel: exactly one child (its container).
private function MSUI_Cache takes nothing returns boolean
    local framehandle detail = BlzGetFrameByName("SimpleInfoPanelUnitDetail", 0)
    local framehandle g
    if MSUI_DetailParent == null and detail != null then
        set MSUI_DetailParent = BlzFrameGetParent(detail)
    endif
    set detail = null
    if MSUI_DetailParent == null or BlzFrameGetChildrenCount(MSUI_DetailParent) <= MSUI_GROUP_CHILD then
        return false
    endif
    set g = BlzFrameGetChild(MSUI_DetailParent, MSUI_GROUP_CHILD)
    if g == null or BlzFrameGetChildrenCount(g) != 1 then
        set g = null
        return false
    endif
    set MSUI_NativeGroup = g
    set g = null
    return true
endfunction

private function MSUI_TryCache takes nothing returns nothing
    if MSUI_Cache() then
        return
    endif
    set MSUI_Tries = MSUI_Tries + 1
    if MSUI_Tries < MSUI_RETRIES then
        call TimerStart(MSUI_CacheTimer, 0.10, false, function MSUI_TryCache)
    endif
endfunction

// Synced: after a load look the native panel up again (keeps the 0 s bottom UI first).
private function MSUI_OnLoad takes nothing returns nothing
    set MSUI_Tries = 0
    set MSUI_LocalNativeHidden = false
    call TimerStart(MSUI_CacheTimer, 0.00, false, function MSUI_TryCache)
endfunction

// ---------------------------------------------------------------- chat (synced)

// n-th space-separated word (0-based), "" if missing.
private function MSUI_Word takes string s, integer n returns string
    local integer len = StringLength(s)
    local integer i = 0
    local integer w = -1
    local integer start = 0
    local boolean inWord = false
    loop
        exitwhen i > len
        if i == len or SubString(s, i, i + 1) == " " then
            if inWord then
                set w = w + 1
                if w == n then
                    return SubString(s, start, i)
                endif
                set inWord = false
            endif
        elseif not inWord then
            set inWord = true
            set start = i
        endif
        set i = i + 1
    endloop
    return ""
endfunction

//   -ms x y    own position (bottom-left of the first icon), steps kept
//   -ms up     preset above the HUD        -ms left   preset left of the minimap
//   -ms reset  native panel back           -ms info   lookup / selection state
private function MSUI_OnChat takes nothing returns nothing
    local player p = GetTriggerPlayer()
    local integer pid = GetPlayerId(p)
    local string s = StringCase(GetEventPlayerChatString(), false)
    local string a
    local string b
    if SubString(s, 0, 3) != "-ms" or (StringLength(s) > 3 and SubString(s, 3, 4) != " ") then
        set p = null
        return
    endif
    set a = MSUI_Word(s, 1)
    set b = MSUI_Word(s, 2)
    if a == "reset" or a == "off" then
        call MultiSelect_ResetLayout(p)
        call DisplayTextToPlayer(p, 0, 0, "|cffffcc00[MSUI]|r off: native group panel, no group logic (-ms up = on again)")
    elseif a == "up" then
        call MultiSelect_SetLayout(p, MSUI_UP_X, MSUI_UP_Y, MSUI_UP_STEP_X, MSUI_UP_STEP_Y)
        call DisplayTextToPlayer(p, 0, 0, "|cffffcc00[MSUI]|r preset: up")
    elseif a == "left" then
        call MultiSelect_SetLayout(p, MSUI_LEFT_X, MSUI_LEFT_Y, MSUI_LEFT_STEP_X, MSUI_LEFT_STEP_Y)
        call DisplayTextToPlayer(p, 0, 0, "|cffffcc00[MSUI]|r preset: left")
    elseif a == "info" then
        call DisplayTextToPlayer(p, 0, 0, "|cffffcc00[MSUI]|r native panel found " + I2S(IntegerTertiaryOp(MSUI_NativeGroup != null, 1, 0)) + ", own frames " + I2S(IntegerTertiaryOp(MSUI_Built, 1, 0)) + ", selected " + I2S(MSUI_Count(MSUI_Sel[pid])) + ", panel " + I2S(MSUI_Count(MSUI_Panel[pid])) + ", focus " + I2S(MSUI_FocusedIndex(pid)))
    elseif a != "" and b != "" then
        if MSUI_HasLayout[pid] then
            call MultiSelect_SetLayout(p, S2R(a), S2R(b), MSUI_StepX[pid], MSUI_StepY[pid])
        else
            call MultiSelect_SetLayout(p, S2R(a), S2R(b), MSUI_UP_STEP_X, MSUI_UP_STEP_Y)
        endif
        call DisplayTextToPlayer(p, 0, 0, "|cffffcc00[MSUI]|r position: " + R2SW(MSUI_X[pid], 1, 3) + " " + R2SW(MSUI_Y[pid], 1, 3))
    else
        call DisplayTextToPlayer(p, 0, 0, "|cffffcc00[MSUI]|r -ms x y | -ms up | -ms left | -ms reset | -ms info")
    endif
    set p = null
endfunction

// ---------------------------------------------------------------- init

private function MSUI_Init takes nothing returns nothing
    local trigger chat = CreateTrigger()
    local trigger load = CreateTrigger()
    local trigger sel = CreateTrigger()
    local trigger desel = CreateTrigger()
    local trigger enter = CreateTrigger()
    local trigger order = CreateTrigger()
    local region world = CreateRegion()
    local integer pid = 0
    set MSUI_IconCache = InitHashtable()
    loop
        exitwhen pid >= bj_MAX_PLAYERS
        set MSUI_Sel[pid] = CreateGroup()
        set MSUI_Panel[pid] = CreateGroup()
        set MSUI_Pending[pid] = CreateGroup()
        if MSUI_DEFAULT_UP then
            call MultiSelect_SetLayout(Player(pid), MSUI_UP_X, MSUI_UP_Y, MSUI_UP_STEP_X, MSUI_UP_STEP_Y)
        endif
        call TriggerRegisterPlayerChatEvent(chat, Player(pid), "-ms", false)
        call TriggerRegisterPlayerUnitEvent(sel, Player(pid), EVENT_PLAYER_UNIT_SELECTED, null)
        call TriggerRegisterPlayerUnitEvent(desel, Player(pid), EVENT_PLAYER_UNIT_DESELECTED, null)
        call TriggerRegisterPlayerUnitEvent(order, Player(pid), EVENT_PLAYER_UNIT_ISSUED_POINT_ORDER, null)
        call TriggerRegisterPlayerUnitEvent(order, Player(pid), EVENT_PLAYER_UNIT_ISSUED_TARGET_ORDER, null)
        call TriggerRegisterPlayerUnitEvent(order, Player(pid), EVENT_PLAYER_UNIT_ISSUED_ORDER, null)
        set pid = pid + 1
    endloop
    set MSUI_Temp = CreateGroup()
    call TriggerAddAction(chat, function MSUI_OnChat)
    call TriggerAddAction(sel, function MSUI_OnSelect)
    call TriggerAddAction(desel, function MSUI_OnDeselect)
    call TriggerAddCondition(order, Condition(function MSUI_OnOrder))
    call RegionAddRect(world, GetWorldBounds())
    call TriggerRegisterEnterRegion(enter, world, null)
    call TriggerAddAction(enter, function MSUI_OnEnter)
    call TriggerRegisterGameEvent(load, EVENT_GAME_LOADED)
    call TriggerAddAction(load, function MSUI_OnLoad)
    set MSUI_CacheTimer = CreateTimer()
    // No frame lookups/creation in the initializer: native lookup in a 0 s timer,
    // own frames and the hotkey after the WOSUI bootstrap.
    call TimerStart(MSUI_CacheTimer, 0.00, false, function MSUI_TryCache)
    call WUI_OnReady(function MSUI_Build)
    call TimerStart(CreateTimer(), MSUI_PERIOD, true, function MSUI_Tick)
    call TimerStart(CreateTimer(), MSUI_UPDATE_PERIOD, true, function MSUI_Update)
    call TimerStart(CreateTimer(), MSUI_PRUNE_PERIOD, true, function MSUI_Prune)
    set chat = null
    set load = null
    set sel = null
    set desel = null
    set enter = null
    set world = null
endfunction

endlibrary
