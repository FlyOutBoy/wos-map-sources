library BrolySpells initializer InitBrolySpells uses GearSystems
    // =====================================================================================================
    // BROLY FX TEST (11.12.2026): витрина эффектов BrolyFX (зелёный LSSJ), не герой.
    // Героя Броли и его способностей в проекте нет; манекен — герой тестового старта (Ch'en, H02P).
    // Модели: war3mapImported\wos_BrolyFX_*.mdx (+ wos_BrolyFX_*.blp, 256px), импорт в Heroes/Broly.w3x.
    // Чат:
    //   -fx            список моделей
    //   -fx N [S]      проиграть модель N (1..13) у героя, S — масштаб (по умолчанию 1)
    // Разовые модели: Stand == Death, DestroyEffect сразу. Длительные держатся BrolyFX_Hold[N] с (MyRemoveEff),
    // затем проигрывается Death. Снаряды летят вперёд по взгляду героя 700/с (общий тик 0.03) и взрываются.
    // =====================================================================================================
    globals
        integer Broly_ID = 'H02P' // манекен: герой тестового старта
        private constant integer FX_ONESHOT = 0   // разовый в точке у героя
        private constant integer FX_FRONT = 1     // разовый в точке перед героем (400)
        private constant integer FX_SUSTAIN = 2   // длительный в точке у героя
        private constant integer FX_ATTACH = 3    // длительный на юните (Attach, Attach2)
        private constant integer FX_MISSILE = 4   // снаряд
        private string array BrolyFX_Name
        private integer array BrolyFX_Kind
        private real array BrolyFX_Hold
        private real array BrolyFX_Z
        private string array BrolyFX_Attach
        private string array BrolyFX_Attach2
        private string array BrolyFX_Impact
        private integer BrolyFX_Count = 0
        private unit Broly_Hero = null
        private boolean BrolyFX_ListenerOn = false
        // снаряды
        private integer BrolyFX_M = 0
        private effect array BrolyFX_MEff
        private real array BrolyFX_MA
        private real array BrolyFX_MLeft
        private real array BrolyFX_MScale
        private string array BrolyFX_MImpact
        real BrolyFX_MSpeed = 21.0 // за тик 0.03 (700/с)
        real BrolyFX_MRange = 1050.0
        real BrolyFX_MHeight = 90.0
        real BrolyFX_Front = 400.0
    endglobals

    private function Add takes string name, integer kind, real hold, real z, string attach, string attach2, string impact returns nothing
        set BrolyFX_Count = BrolyFX_Count + 1
        set BrolyFX_Name[BrolyFX_Count] = name
        set BrolyFX_Kind[BrolyFX_Count] = kind
        set BrolyFX_Hold[BrolyFX_Count] = hold
        set BrolyFX_Z[BrolyFX_Count] = z
        set BrolyFX_Attach[BrolyFX_Count] = attach
        set BrolyFX_Attach2[BrolyFX_Count] = attach2
        set BrolyFX_Impact[BrolyFX_Count] = impact
    endfunction

    private function Path takes string name returns string
        return "war3mapImported\\wos_BrolyFX_" + name + ".mdx"
    endfunction

    private function List takes nothing returns nothing
        local integer i = 1
        local string s = "|cff7CFC00BrolyFX|r: -fx N [масштаб]"
        loop
            exitwhen i > BrolyFX_Count
            set s = s + "\n" + I2S(i) + " " + BrolyFX_Name[i]
            set i = i + 1
        endloop
        call PlayerMsg(s, 30.0)
    endfunction

    // общий тик 0.03 (GearTimer03Listeners): полёт снарядов
    private function BrolyFX_Listener03 takes nothing returns boolean
        local integer i = 1
        local integer last
        loop
            exitwhen i > BrolyFX_M
            call MoveEff2(BrolyFX_MEff[i], BrolyFX_MSpeed, BrolyFX_MA[i]) // 21 (700/с)
            set BrolyFX_MLeft[i] = BrolyFX_MLeft[i] - BrolyFX_MSpeed
            if BrolyFX_MLeft[i] <= 0.0 then
                if BrolyFX_MImpact[i] != "" then
                    call DestroyEffect(EffectSpawn(Path(BrolyFX_MImpact[i]), GetEffX(BrolyFX_MEff[i]), GetEffY(BrolyFX_MEff[i]), BrolyFX_MA[i]*bj_RADTODEG, 1.0, BrolyFX_MScale[i], 0))
                endif
                call DestroyEffect(BrolyFX_MEff[i])
                set last = BrolyFX_M
                set BrolyFX_MEff[i] = BrolyFX_MEff[last]
                set BrolyFX_MA[i] = BrolyFX_MA[last]
                set BrolyFX_MLeft[i] = BrolyFX_MLeft[last]
                set BrolyFX_MScale[i] = BrolyFX_MScale[last]
                set BrolyFX_MImpact[i] = BrolyFX_MImpact[last]
                set BrolyFX_MEff[last] = null
                set BrolyFX_M = last - 1
                if BrolyFX_M == 0 then
                    call GearTimer03Release()
                endif
            else
                set i = i + 1
            endif
        endloop
        return false
    endfunction

    private function Fire takes integer n, real a, real scale returns nothing
        if BrolyFX_M >= 60 then
            return
        endif
        set BrolyFX_M = BrolyFX_M + 1
        set BrolyFX_MEff[BrolyFX_M] = EffectSpawn(Path(BrolyFX_Name[n]), GetUnitX(Broly_Hero) + 60.0*Cos(a), GetUnitY(Broly_Hero) + 60.0*Sin(a), a*bj_RADTODEG, 1.0, scale, BrolyFX_MHeight) // 90
        set BrolyFX_MA[BrolyFX_M] = a
        set BrolyFX_MLeft[BrolyFX_M] = BrolyFX_MRange // 1050
        set BrolyFX_MScale[BrolyFX_M] = scale
        set BrolyFX_MImpact[BrolyFX_M] = BrolyFX_Impact[n]
        if BrolyFX_M == 1 then
            call GearTimer03Acquire()
        endif
    endfunction

    private function Play takes integer n, real scale returns nothing
        local unit u = Broly_Hero
        local real x = GetUnitX(u)
        local real y = GetUnitY(u)
        local real a = GetUnitFacing(u)*bj_DEGTORAD
        local integer k = BrolyFX_Kind[n]
        local effect e
        local integer i
        if k == FX_ONESHOT then
            call DestroyEffect(EffectSpawn(Path(BrolyFX_Name[n]), x, y, a*bj_RADTODEG, 1.0, scale, BrolyFX_Z[n]))
        elseif k == FX_FRONT then
            call DestroyEffect(EffectSpawn(Path(BrolyFX_Name[n]), x + BrolyFX_Front*Cos(a), y + BrolyFX_Front*Sin(a), a*bj_RADTODEG, 1.0, scale, BrolyFX_Z[n])) // 400
        elseif k == FX_SUSTAIN then
            call MyRemoveEff(EffectSpawn(Path(BrolyFX_Name[n]), x, y, a*bj_RADTODEG, 1.0, scale, BrolyFX_Z[n]), BrolyFX_Hold[n])
        elseif k == FX_ATTACH then
            set e = EffectSpawnTarget(Path(BrolyFX_Name[n]), u, BrolyFX_Attach[n], 0, 1.0, scale, 0, BrolyFX_Hold[n])
            call BlzSetSpecialEffectScale(e, scale)
            if BrolyFX_Attach2[n] != "" then
                set e = EffectSpawnTarget(Path(BrolyFX_Name[n]), u, BrolyFX_Attach2[n], 0, 1.0, scale, 0, BrolyFX_Hold[n])
                call BlzSetSpecialEffectScale(e, scale)
            endif
        elseif k == FX_MISSILE then
            if BrolyFX_Name[n] == "KiBlast_Missile" then
                set i = -2
                loop
                    exitwhen i > 2
                    call Fire(n, a + i*0.12, scale) // веер из 5
                    set i = i + 1
                endloop
            else
                call Fire(n, a, scale)
            endif
        endif
        call PlayerMsg("BrolyFX " + I2S(n) + ": " + BrolyFX_Name[n] + " x" + R2SW(scale, 1, 2), 5.0)
        set e = null
        set u = null
    endfunction

    private function OnChat takes nothing returns nothing
        local string s = GetEventPlayerChatString()
        local integer len = StringLength(s)
        local integer i = 3
        local integer j
        local integer n
        local real scale = 1.0
        if SubString(s, 0, 3) != "-fx" or Broly_Hero == null then
            return
        endif
        loop
            exitwhen i >= len or SubString(s, i, i + 1) != " "
            set i = i + 1
        endloop
        if i >= len then
            call List()
            return
        endif
        set j = i
        loop
            exitwhen j >= len or SubString(s, j, j + 1) == " "
            set j = j + 1
        endloop
        set n = S2I(SubString(s, i, j))
        if j < len then
            set scale = S2R(SubString(s, j + 1, len))
            if scale <= 0.0 then
                set scale = 1.0
            endif
        endif
        if n < 1 or n > BrolyFX_Count then
            call List()
            return
        endif
        call Play(n, scale)
    endfunction

    function Broly_Register takes unit hero returns nothing
        set Broly_Hero = hero
        if not BrolyFX_ListenerOn then
            set BrolyFX_ListenerOn = true
            call TriggerAddCondition(GearTimer03Listeners, Condition(function BrolyFX_Listener03))
        endif
        call List()
    endfunction

    private function InitBrolySpells takes nothing returns nothing
        local trigger t = CreateTrigger()
        //  name                       kind         hold  z      attach        attach2       impact
        call Add("OmegaBlaster_Full", FX_ONESHOT, 0.0, 0.0, "", "", "")
        call Add("OmegaBlaster_Charge", FX_SUSTAIN, 3.6, 420.0, "", "", "")
        call Add("OmegaBlaster_Missile", FX_MISSILE, 0.0, 0.0, "", "", "OmegaBlaster_Explosion")
        call Add("OmegaBlaster_Explosion", FX_FRONT, 0.0, 0.0, "", "", "")
        call Add("EraserCannon_Hand", FX_ATTACH, 3.0, 0.0, "hand right", "hand left", "")
        call Add("EraserCannon_Missile", FX_MISSILE, 0.0, 0.0, "", "", "EraserCannon_Impact")
        call Add("EraserCannon_Impact", FX_FRONT, 0.0, 0.0, "", "", "")
        call Add("KiBlast_Missile", FX_MISSILE, 0.0, 0.0, "", "", "")
        call Add("LSSJ_Aura", FX_ATTACH, 8.0, 0.0, "origin", "", "")
        call Add("LSSJ_Transform", FX_ONESHOT, 0.0, 0.0, "", "", "")
        call Add("Lightning_Crackle", FX_ATTACH, 6.0, 0.0, "chest", "hand right", "")
        call Add("BlasterMeteor_Shell", FX_SUSTAIN, 4.0, 0.0, "", "", "")
        call Add("GiganticRoar_Nova", FX_ONESHOT, 0.0, 0.0, "", "", "")
        call TriggerRegisterPlayerChatEvent(t, Player(0), "-fx", false)
        call TriggerAddAction(t, function OnChat)
        set t = null
    endfunction
endlibrary
