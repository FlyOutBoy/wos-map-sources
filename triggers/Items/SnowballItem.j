// 04.12: Snowball arena item (objects: tools/stage_snowball_item.py, assets: tools/build_snowball_assets.py).
//  * 10 spots inside gg_rct_Arena (random walkable points picked once at start, synced random);
//    a picked snowball respawns at its spot after Snowball_Respawn sec;
//  * one snowball per hero (a second one is put back on its spot; non-heroes cannot take it);
//  * a snowball that ends up on the ground (dropped, given away and dropped, hero died) melts (removed);
//  * active (A1C5, 0 mana, CD 8): throws a snowball up to 1600 in the aimed direction.
//    The first target (ally or enemy) is pushed 75. No damage or item procs.
library SnowballItem initializer Snowball_Init uses GearSystems, GearSystems2, FrostnovaSpells, ItemsSpells, optional WosCareerStats
    globals
        constant integer Snowball_Spots = 10
        real Snowball_Respawn = 5.0 // сек до нового снежка на точке после подбора
        private constant real Snowball_Push = 75.0
        private constant integer Snowball_PushTicks = 8
        real Snowball_Speed = 1300.0 // скорость полёта, в сек
        real Snowball_HitRadius = 85.0 // радиус попадания вокруг снежка
        real Snowball_Peak = 90.0 // высота дуги над стартовой высотой
        real Snowball_StartHeight = 100.0 // высота вылета (рука)
        real Snowball_FxHeight = 100.0 // высота эффекта попадания и разлома снежка
        real Snowball_MissileScale = 1.25
        string Snowball_MissileModel = "war3mapImported\\wos_Snowball.mdx"
        string Snowball_BurstModel = "war3mapImported\\wos_SnowballBurst.mdx" // вспышка снега 0.7 с
        real Snowball_MinFromCenter = 700.0 // точки спавна: кольцо вокруг центра арены
        real Snowball_MaxFromCenter = 3400.0
        real Snowball_RailClear = 260.0 // 04.12: no spots closer than this (Y) to a train track centre

        private real array SpotX
        private real array SpotY
        private item array SpotItem
        private timer array SpotTimer
        private item array MeltQueue
        private integer MeltCount = 0
        private timer MeltTimer = CreateTimer()
        private boolean Bouncing = false
        private item PathProbe = null
        private location ZLoc = Location(0.0, 0.0)
        private timer FlyTimer = CreateTimer()
        private group FlyGroup = CreateGroup()
    endglobals

    private function SpotOf takes item it returns integer
        local integer i = 0
        loop
            exitwhen i >= Snowball_Spots
            if SpotItem[i] == it then
                return i
            endif
            set i = i + 1
        endloop
        return -1
    endfunction

    private function SpawnAt takes integer i returns nothing
        if SpotItem[i] == null then
            set SpotItem[i] = CreateItem(Snowball_ItemID, SpotX[i], SpotY[i])
        endif
    endfunction

    private function OnRespawn takes nothing returns nothing
        local timer t = GetExpiredTimer()
        local integer i = 0
        loop
            exitwhen i >= Snowball_Spots
            if SpotTimer[i] == t then
                call SpawnAt(i)
                 call DestroyEffect(EffectSpawn(Snowball_BurstModel, SpotX[i], SpotY[i],1,1,1.25,100))
            endif
            set i = i + 1
        endloop
        set t = null
    endfunction

    private function HasOtherSnowball takes unit u, item it returns boolean
        local integer s = 0
        local item x
        loop
            exitwhen s >= bj_MAX_INVENTORY
            set x = UnitItemInSlot(u, s)
            if x != null and x != it and GetItemTypeId(x) == Snowball_ItemID then
                set x = null
                return true
            endif
            set s = s + 1
        endloop
        set x = null
        return false
    endfunction

    private function OnPickup takes nothing returns boolean
        local item it = GetManipulatedItem()
        local unit u = GetTriggerUnit()
        local integer i
        if GetItemTypeId(it) == Snowball_ItemID then
            set i = SpotOf(it)
            if not IsUnitType(u, UNIT_TYPE_HERO) or HasOtherSnowball(u, it) then
                // Put it back: a spot keeps its snowball, a loose one stays where it was.
                set Bouncing = true
                call UnitRemoveItem(u, it)
                set Bouncing = false
                if i >= 0 then
                    call SetItemPosition(it, SpotX[i], SpotY[i])
                endif
            elseif i >= 0 then
                set SpotItem[i] = null
                call TimerStart(SpotTimer[i], Snowball_Respawn, false, function OnRespawn)
            endif
        endif
        set it = null
        set u = null
        return false
    endfunction

    private function MeltNow takes nothing returns nothing
        local item it
        loop
            exitwhen MeltCount <= 0
            set MeltCount = MeltCount - 1
            set it = MeltQueue[MeltCount]
            set MeltQueue[MeltCount] = null
            // Only a snowball lying loose on the ground melts (not one handed over or back on its spot).
            if it != null and GetItemTypeId(it) == Snowball_ItemID and not IsItemOwned(it) and SpotOf(it) < 0 then
                call DestroyEffect(EffectSpawn(Snowball_BurstModel, GetItemX(it), GetItemY(it),1,1,1.25,100))
                call RemoveItem(it)
            endif
        endloop
        set it = null
    endfunction

    private function OnDrop takes nothing returns boolean
        local item it = GetManipulatedItem()
        if not Bouncing and GetItemTypeId(it) == Snowball_ItemID and MeltCount < 64 then
            set MeltQueue[MeltCount] = it
            set MeltCount = MeltCount + 1
            call TimerStart(MeltTimer, 0.0, false, function MeltNow)
        endif
        set it = null
        return false
    endfunction

    // ---------------------------------------------------------------- throw
    struct SnowballMissile
        private static thistype array list
        private static integer count = 0
        unit c
        effect e
        real x
        real y
        real a
        real done
        unit pushed
        integer pushTick

        private static method Hit takes thistype this, unit td returns nothing
            // Hit + break of the snowball at Snowball_FxHeight (100) above the ground, not on it.
            local effect impact = EffectSpawn(FrostnovaQ_ImpactModel, x, y, a * bj_RADTODEG, 1.0, 0.60, Snowball_FxHeight)
            call DestroyEffect(impact)
            call DestroyEffect(EffectSpawn(Snowball_BurstModel, x, y, a * bj_RADTODEG, 1.0, 1.0, Snowball_FxHeight))
            set pushed = td
            set pushTick = 0
            set impact = null
            call BlzSetSpecialEffectAlpha(e, 0)
            call DestroyEffect(e)
            set e = null
            // 09.12e: achievement Snowball Sniper - a hit on another player's hero (enemy or ally).
            static if LIBRARY_WosCareerStats then
                if td != null and c != null and IsUnitType(td, UNIT_TYPE_HERO) and not IsUnitIllusion(td) and GetOwningPlayer(td) != GetOwningPlayer(c) and GetPlayerId(GetOwningPlayer(td)) < 10 then
                    call WCS_SnowballHit(GetOwningPlayer(c))
                endif
            endif
            set c = null
        endmethod

        private method StepPush takes nothing returns boolean
            local real before
            local real after
            if pushed == null or GearCCProtected(pushed) or GetWidgetLife(pushed) <= 0.405 then
                set pushed = null
                return false
            endif
            set before = I2R(Snowball_PushTicks - pushTick) / I2R(Snowball_PushTicks)
            set pushTick = pushTick + 1
            set after = I2R(Snowball_PushTicks - pushTick) / I2R(Snowball_PushTicks)
            call MoveUnit3(pushed, Snowball_Push * (before * before - after * after), a)
            if pushTick == Snowball_PushTicks then
                set pushed = null
                return false
            endif
            return true
        endmethod

        private method StepFlight takes nothing returns boolean
            local real step = RMinBJ(Snowball_Speed * 0.03, Snowball_Range - done)
            local real nearest = Snowball_HitRadius * Snowball_HitRadius
            local real distance
            local real k
            local unit u
            local unit hit = null
            set done = done + step
            set x = x + step * Cos(a)
            set y = y + step * Sin(a)
            set k = done / Snowball_Range
            call MoveLocation(ZLoc, x, y)
            call BlzSetSpecialEffectPosition(e, x, y, GetLocationZ(ZLoc) + Snowball_StartHeight * (1.0 - k) + 40.0 * k + 4.0 * Snowball_Peak * k * (1.0 - k))
            call GroupEnumUnitsInRange(FlyGroup, x, y, Snowball_HitRadius, NoDecor_Cond)
            loop
                set u = FirstOfGroup(FlyGroup)
                exitwhen u == null
                call GroupRemoveUnit(FlyGroup, u)
                if u != c and GetWidgetLife(u) > 0.405 and not IsUnitType(u, UNIT_TYPE_DEAD) and GetUnitAbilityLevel(u, 'Aloc') == 0 and not IsUnitType(u, UNIT_TYPE_STRUCTURE) and IsUnitVisible(u, GetOwningPlayer(c)) then
                    set distance = (GetUnitX(u) - x) * (GetUnitX(u) - x) + (GetUnitY(u) - y) * (GetUnitY(u) - y)
                    if hit == null or distance < nearest then
                        set nearest = distance
                        set hit = u
                    endif
                endif
            endloop
            if hit != null or done >= Snowball_Range then
                call Hit(this, hit)
            endif
            set hit = null
            return e != null or pushed != null
        endmethod

        private static method Loop takes nothing returns nothing
            local integer i = 0
            local thistype this
            local boolean active
            loop
                exitwhen i >= count
                set this = list[i]
                if e != null then
                    set active = this.StepFlight()
                else
                    set active = this.StepPush()
                endif
                if active then
                    set i = i + 1
                else
                    call this.destroy()
                    set count = count - 1
                    set list[i] = list[count]
                endif
            endloop
            if count == 0 then
                call PauseTimer(FlyTimer)
            endif
        endmethod

        static method Start takes unit NewC, real tx, real ty returns nothing
            local thistype this = thistype.create()
            set c = NewC
            set x = GetUnitX(c)
            set y = GetUnitY(c)
            set a = GetUnitFacing(c) * bj_DEGTORAD
            if x != tx or y != ty then
                set a = Atan2(ty - y, tx - x)
            endif
            set done = 0.0
            set pushed = null
            set e = EffectSpawn(Snowball_MissileModel, x, y, a * bj_RADTODEG, 1.0, Snowball_MissileScale, Snowball_StartHeight)
            call SetUnitAnimation(c, "attack")
            call QueueUnitAnimation(c, "stand")
            set list[count] = this
            set count = count + 1
            if count == 1 then
                call TimerStart(FlyTimer, 0.03, true, function thistype.Loop)
            endif
        endmethod
    endstruct

    // CastAItems.ItemsCast hook (static if LIBRARY_SnowballItem).
    function Snowball_Throw takes unit c, unit td, real x, real y returns nothing
        if td != null then
            set x = GetUnitX(td)
            set y = GetUnitY(td)
        endif
        call SnowballMissile.Start(c, x, y)
    endfunction

    // ---------------------------------------------------------------- spots
    private function Walkable takes real x, real y returns boolean
        if not RectContainsCoords(gg_rct_Arena, x, y) or IsTerrainPathable(x, y, PATHING_TYPE_WALKABILITY) then
            return false
        endif
        // 04.12: not on the rails (two horizontal tracks, as RoundEnd/Altair train), right beside them is fine.
        static if not LIBRARY_WOSTestMinimalRuntime then
            if RAbsBJ(y - GetRectCenterY(gg_rct_TrainLeftUp)) < Snowball_RailClear or RAbsBJ(y - GetRectCenterY(gg_rct_TrainLeftBottom)) < Snowball_RailClear then
                return false
            endif
        endif
        call SetItemPosition(PathProbe, x, y)
        return RAbsBJ(GetItemX(PathProbe) - x) < 8.0 and RAbsBJ(GetItemY(PathProbe) - y) < 8.0
    endfunction

    private function PlaceSpots takes nothing returns nothing
        local real cx = GetRectCenterX(gg_rct_Arena)
        local real cy = GetRectCenterY(gg_rct_Arena)
        local integer i = 0
        local integer tries
        local real ang
        local real d
        local real x
        local real y
        set PathProbe = CreateItem('afac', cx, cy)
        loop
            exitwhen i >= Snowball_Spots
            set tries = 0
            loop
                set ang = (I2R(i) + GetRandomReal(0.15, 0.85)) * 2.0 * bj_PI / I2R(Snowball_Spots)
                set d = GetRandomReal(Snowball_MinFromCenter, Snowball_MaxFromCenter) * (1.0 - 0.02 * I2R(tries))
                set x = cx + d * Cos(ang)
                set y = cy + d * Sin(ang)
                exitwhen Walkable(x, y) or tries >= 40
                set tries = tries + 1
            endloop
            if tries >= 40 then
                set x = cx + GetRandomReal(-150.0, 150.0)
                set y = cy + GetRandomReal(-150.0, 150.0)
            endif
            set SpotX[i] = x
            set SpotY[i] = y
            set SpotTimer[i] = CreateTimer()
            call SpawnAt(i)
            set i = i + 1
        endloop
        call RemoveItem(PathProbe)
        set PathProbe = null
        call DestroyTimer(GetExpiredTimer())
    endfunction

    private function Snowball_Init takes nothing returns nothing
        local trigger pick = CreateTrigger()
        local trigger drop = CreateTrigger()
        local integer pid = 0
        loop
            exitwhen pid >= bj_MAX_PLAYER_SLOTS
            call TriggerRegisterPlayerUnitEvent(pick, Player(pid), EVENT_PLAYER_UNIT_PICKUP_ITEM, null)
            call TriggerRegisterPlayerUnitEvent(drop, Player(pid), EVENT_PLAYER_UNIT_DROP_ITEM, null)
            set pid = pid + 1
        endloop
        call TriggerAddCondition(pick, Condition(function OnPickup))
        call TriggerAddCondition(drop, Condition(function OnDrop))
        // Items are created after the map start (one-shot), not inside the library initializer.
        call TimerStart(CreateTimer(), 1.0, false, function PlaceSpots)
        set pick = null
        set drop = null
    endfunction
endlibrary
