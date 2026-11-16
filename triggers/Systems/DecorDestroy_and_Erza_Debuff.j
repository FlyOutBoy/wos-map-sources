library AAADest uses GearSystems, EnvironmentRoundRules
    globals
        // Hashed once at map load (was StringHash(...) on every call).
        private integer SH_DECOR_ADD = StringHash("decor add")
        private integer SH_DMG_STOP_MAG = StringHash("dmg stop mag")
        private integer SH_ERZA_G2_ACTIVE = StringHash("erza g2 active")
        private integer SH_ERZA_G2_MAG = StringHash("Erza G2 mag")
        private integer SH_ERZA_G2_PHYS = StringHash("Erza G2 phys")
        private integer SH_ERZA_G2_TYPE = StringHash("erza g2 type")
        private integer SH_FRIEREN_T_PUSH = StringHash("frieren t push")
        private integer SH_FRIEREN_T_PUSH_HIT = StringHash("frieren t push hit")
        private integer SH_HEIGHT_TD = StringHash("height td")
        private integer SH_LVL5 = StringHash("lvl5")
        private integer SH_MODE_G = StringHash("mode g")
        private integer SH_MURASAME_ACTIVE = StringHash("murasame active")
        // The Water buff lands a moment after the dummy cast: hits in the same instant read this mark.
        integer SH_WATER_PENDING = StringHash("water pending")
        integer SH_ICD_KYOKA = StringHash("icd kyoka")
        integer SH_ICD_KYOKA_STEAM = StringHash("icd kyoka steam")
        integer SH_FIRE_END = StringHash("fire end") // game time the Fire debuff on a unit runs out
        integer ErzaPassive_LastReaction = 0 // 15.11: reaction (4 Steam / 5 Overload / 6 Electrized) resolved by the last ErzaPassive call, else 0
        private integer SH_MURASAME_LEFT = StringHash("murasame left")
        private integer SH_MURASAME_BONUS = StringHash("murasame bonus")
        private integer SH_ASHISOGI_ACTIVE = StringHash("ashisogi active")
        private integer SH_NAOFUMI_SHIELD = StringHash("naofumi shield")
    endglobals
    globals
        integer ErzaElemntalAbi_ID = 'A03T'
        integer ErzaFire_ID = 'B006'
        integer ErzaWater_ID = 'B007'
        integer ErzaLightning_ID = 'B008'
        integer ErzaWape_ID = 'B009'
        real ErzaWape_IncreaseDmg = 12 // % additional physical damage taken while Steam is active
        integer ErzaWape_DecreaseArmor_ID = 'A04T'
        integer ErzaOverload_ID = 'B00A'
        integer ErzaElectrized_ID = 'B00B'
        hashtable TrainBreakerTable = InitHashtable() // [блокер поезда B017] -> юнит, чей DecorRemove его сломал (TrainOverload)
        integer ErzaNakagamiBuff = 'A04K'
        integer ErzaWater_Slow1 = 10 // percantage 30 = 30% slow
        integer ErzaWater_Slow2 = 20 // percantage 30 = 30% slow
        integer ErzaWater_Slow3 = 30 // percantage 30 = 30% slow
        integer ErzaWater_Slow4 = 30 // percantage 30 = 30% slow
        integer ErzaWater_Slow5 = 40 // percantage 30 = 30% slow
        real ErzaWater_DamageBase = 75// static damage each sec
        real ErzaFire_DamageBase = 30 // static damage each sec
        real ErzaFire_Duration = 4.0 // sec; Zanka no Tachi adds ZankaNoTachi_Extend
        real ErzaWater_Duration = 5.0 // sec; A03T level 2 (also set on the dummy before each cast)
        real ErzaElectrized_Duration = 5.0 // sec; A03T level 6 (also set on the dummy before each cast)
        real ErzaWape_Damage = 1 // x mainstat damage each one time
        real ErzaOverload_Damage = 1 // x mainstat damage each one time
        real ErzaElectrized_Damage = 0.3 // x mainstat damage each sec for buff duration time
        real ErzaOverload_Stun = 1 // increased stun when water + fire
        real ErzaLightning_Stun = 0.6 // stun time after end of buff
        real ErzaLightning_ManaBurnBase = 120 // burn mana after end of buff
        real ErzaLightning_ManaBurnStep = 20 // burn mana after end of buff for each next armor lvl
        unit array ErzaG2_Dummy [10]
        integer ErzaG2_DummyID = 'h00P'
        integer ErzaG2_ActivateDamageCond = 40000 // how much dmg need deal to activate G2
        unit array DummyPlayer4
        unit array DummyPlayer6

        // Dedicated timestamp cooldowns for destructables. Unlike IntegerCd,
        // this does not allocate a KS_Flush instance for every hit object.
        private hashtable DecorCooldownTable = InitHashtable()
        // Sources that wrote cooldowns this round; their rows are flushed on DecorRestore
        // (the table otherwise grew by one entry per source x decor for the whole game).
        private integer array DecorCooldownSources
        private integer DecorCooldownSourceCount = 0
        // Reused enumeration rects; a depth stack keeps nested DecorRemove calls safe.
        private rect array DecorEnumRects
        private integer DecorEnumDepth = 0
        // DecorRemove dedupe per source: repeat calls inside 0.09 s at nearly the same
        // spot only re-enumerated decor that is on its 0.42 s per-source cooldown anyway.
        private hashtable DecorCallTable = InitHashtable()
        private timer DecorCooldownClock = CreateTimer()
        private boolean DecorCooldownClockStarted = false
        boolexpr DecorAliveCond
        boolexpr AAADestNoDecorCond
        // Context is used only by the synchronous line enumeration below.
        private real DecorLineX
        private real DecorLineY
        private real DecorLineCos
        private real DecorLineSin
        private real DecorLineLength
        private real DecorLineRadius
        private hashtable DecorLineHits
        private integer DecorLineKey
    endglobals
    function SlowUnitErza takes unit c, unit u, integer lvl returns nothing // percent - from 10 to 80( all percentage, example 10, 20, 30, 40, 50, 60, 70, 80), time choose prefered time 2, 3, 4 sec only
        local integer i = GetPlayerId(GetOwningPlayer(u))
        if DummyPlayer4[i] == null or GetWidgetLife(DummyPlayer4[i]) < 1 then
            set DummyPlayer4[i] = CreateUnit( Player( i ), 'h0C9', GetRectCenterX( gg_rct_Caster ), GetRectCenterY( gg_rct_Caster ), 0 )
            call UnitAddAbility(DummyPlayer4[i], 'A03U')
        endif
        // Frozen Heart aura: weaker slow (rounded to the nearest 10% rank), same duration.
        if GetUnitAbilityLevel(u, FrozenHeart_Buff_ID) > 0 then
            set lvl = lvl - FrozenHeart_SlowResist
            if lvl < 5 then
                return
            endif
            set lvl = lvl + 5
        endif
        set lvl = R2I(lvl / 10)
        if lvl < 1 then
            set lvl = 1
        endif
        if lvl > 0 then
            if GetUnitAbilityLevel(DummyPlayer4[i], 'A03U') == 0 then
                call UnitAddAbility(DummyPlayer4[i], 'A03U')
            endif
            call SetUnitAbilityLevel(DummyPlayer4[i], 'A03U', lvl)
            call BlzSetUnitFacingEx(DummyPlayer4[i], GAngle(DummyPlayer4[i], u) * bj_RADTODEG)


            call IssueTargetOrder(DummyPlayer4[i], "slow", u)
        endif
    endfunction
    private function FormatK takes integer value returns string
        local integer thousands
        local integer remainder
        if value < 1000 then
            return I2S(value)
        endif
        set thousands = value / 1000
        set remainder = value - thousands * 1000
    // до 100k — показываем одну цифру после точки
        if value < 100000 then
            return I2S(thousands) + "." + I2S(remainder / 100) + "k"
        endif
    // 100k и выше — без дробей
        return I2S(thousands) + "k"
    endfunction
    private struct ErzaDebuffs
        integer damageSource
        integer itemRefreshes // one item-driven refresh per uninterrupted non-Fire debuff
        private static timer t_ErzaPas = CreateTimer( )
        private static integer array m_ErzaPas
        private static integer MUI_ErzaPas = -1
        private static timer t_2 = CreateTimer( )
        private static integer array m_2
        private static integer MUI_2 = -1
        private static timer t_3 = CreateTimer( )
        private static integer array m_3
        private static integer MUI_3 = -1
        unit d
        unit c
        unit td
        real x
        real y
        real r5
        integer id
        integer id2
        integer k
        integer k2
        integer k3
        integer check
        integer check2
        integer child_id
        integer value
        real rmax
        real r
        real r2
        real dmg
        effect e
        effect e2
        real a
        framehandle array frame2_pas1 [10]
        framehandle array frame2_pas2 [10]
        framehandle array frame2_pas3 [10]
        framehandle array frame2_pas4 [10]
        framehandle array frame2_pas5 [10]
        framehandle array frame2_pas6 [10]
        framehandle array frame2_pas7 [10]
        framehandle array frame2_pas8 [10]
        // Checkpoint 27: split bar - red = physical share (Nakagami, left),
        // blue = magical share (Armadura Fairy, right).
        framehandle array frame2_red [10]
        framehandle array frame2_blue [10]

        // value = physical share in % (50 = even). Local presentation only.
        method SetSplit takes real value returns nothing
            local real part = RMaxBJ(0.00, RMinBJ(100.00, value)) / 100.00
            call BlzFrameSetSize(frame2_red[k2], RMaxBJ(0.0002, 0.094 * part), 0.007)
            call BlzFrameSetSize(frame2_blue[k2], RMaxBJ(0.0002, 0.094 * (1.00 - part)), 0.007)
            call BlzFrameSetVisible(frame2_red[k2], part > 0.002)
            call BlzFrameSetVisible(frame2_blue[k2], part < 0.998)
            // Gold pick glow on the dominating side.
            call BlzFrameClearAllPoints(frame2_pas8[k2])
            if value > 50.5 then
                call BlzFrameSetPoint(frame2_pas8[k2], FRAMEPOINT_LEFT, frame2_pas4[k2], FRAMEPOINT_LEFT, 0.0000, 0.48)
            else
                call BlzFrameSetPoint(frame2_pas8[k2], FRAMEPOINT_LEFT, frame2_pas5[k2], FRAMEPOINT_LEFT, 0.0000, 0.48)
            endif
            if GetLocalPlayer() == Player(k2) then
                call BlzFrameSetVisible(frame2_pas8[k2], value > 50.5 or value < 49.5)
            endif
        endmethod
        private static method Loop_ErzaBar takes nothing returns nothing
            local thistype this
            local integer i = 0
            local integer phys
            local integer mag
            local integer result
            loop
                exitwhen i > MUI_3
                set this = m_3[i]
                if GetUnitTypeId(Hero[k2]) == id and Hero[k2] != null then
                    set r = r + 0.05
                    set r = RoundReal(r, 5)
                    if check == 0 then
                        set phys = LoadInteger(hs, GetHandleId(c), SH_ERZA_G2_PHYS)
                        set mag = LoadInteger(hs, GetHandleId(c), SH_ERZA_G2_MAG)
                        set result = phys + mag
                        if result > ErzaG2_ActivateDamageCond then
                            set result = ErzaG2_ActivateDamageCond
                            set check = 1
                            if ErzaG2_Dummy[k2] != null then
                                call RemoveUnit(ErzaG2_Dummy[k2])
                                set ErzaG2_Dummy[k2] = null
                            endif
                            set ErzaG2_Dummy[k2] = CreateUnit(GetOwningPlayer(c), ErzaG2_DummyID, x, y, 0)
                            call MakeSound("war3mapimported\\Hero_Erza_G2_1")
                            if mag <= phys then
                                call BlzFrameSetText(frame2_pas7[k2], "|c00FFFF00" + "Nakagami" + "|r")
                                call SaveInteger(hs, GetHandleId(c), SH_ERZA_G2_TYPE, 1) // nakagami
                                call this.SetSplit(99)
                                call BlzFrameSetTexture(frame2_pas4[k2], "ReplaceableTextures\\CommandButtons\\BTNHero_Erza_G2_1", 0, false)
                                call BlzFrameSetTexture(frame2_pas5[k2], "ReplaceableTextures\\CommandButtonsDisabled\\DISBTNHero_Erza_G2_2Pas", 0, false)
                                call BlzSetAbilityIcon(ErzaG2_ID, "ReplaceableTextures\\CommandButtons\\BTNHero_Erza_G2_1")
                            else
                                call this.SetSplit(0)
                                call BlzFrameSetText(frame2_pas7[k2], "|c00FFFF00" + "Armadura Fairy" + "|r")
                                call BlzFrameSetTexture(frame2_pas4[k2], "ReplaceableTextures\\CommandButtonsDisabled\\DISBTNHero_Erza_G2_1Pas", 0, false)
                                call BlzFrameSetTexture(frame2_pas5[k2], "ReplaceableTextures\\CommandButtons\\BTNHero_Erza_G2_2", 0, false)
                                call SaveInteger(hs, GetHandleId(c), SH_ERZA_G2_TYPE, 2) // armadura fairy
                                call BlzSetAbilityIcon(ErzaG2_ID, "ReplaceableTextures\\CommandButtons\\BTNHero_Erza_G2_2")
                            endif
                        endif
                        if check == 0 then
                            call BlzFrameSetText(frame2_pas7[k2], "|c00FFFF00" + FormatK(result - 2) + "/" + FormatK(ErzaG2_ActivateDamageCond) + "|r")
                            set result = R2I((I2R(phys) / I2R(phys + mag)) * 100)
                            if phys + mag < 3 then
                                call this.SetSplit(50)
                            else
                                call this.SetSplit(result)
                            endif
                        endif
                    elseif check == 1 then
                        if LoadInteger(hs, GetHandleId(c), SH_ERZA_G2_ACTIVE) == 1 then
                            if GetLocalPlayer() == GetOwningPlayer(c) then
                                call BlzFrameSetVisible(frame2_pas8[k2], false)
                                call BlzFrameSetVisible(frame2_pas1[k2], false)
                            endif
                            call SaveInteger(hs, GetHandleId(c), SH_ERZA_G2_PHYS, 1)
                            call SaveInteger(hs, GetHandleId(c), SH_ERZA_G2_MAG, 1)
                            set r = 0
                            call RemoveUnit(ErzaG2_Dummy[k2])
                            call this.SetSplit(50)
                            call BlzFrameSetTexture(frame2_pas4[k2], "ReplaceableTextures\\CommandButtons\\BTNHero_Erza_G2_1Pas", 0, false)
                            call BlzFrameSetTexture(frame2_pas5[k2], "ReplaceableTextures\\CommandButtons\\BTNHero_Erza_G2_2Pas", 0, false)
                            set check = 2
                        endif
                    elseif check == 2 then
                        if CondArena == 0 then
                            if GetLocalPlayer() == GetOwningPlayer(c) then
                                call BlzFrameSetVisible(frame2_pas1[k2], true)
                            endif
                            call SaveInteger(hs, GetHandleId(c), SH_ERZA_G2_PHYS, 1)
                            call SaveInteger(hs, GetHandleId(c), SH_ERZA_G2_MAG, 1)
                            set check = 0
                        endif
          
                    endif
                else
                    if GetLocalPlayer() == Player(k2) then
                        call BlzFrameSetVisible(frame2_pas1[k2], false)
                    endif
                    set c = null
                    set m_3[i] = m_3[MUI_3]
                    set MUI_3 = MUI_3 - 1
                    set i = i - 1 // revisit: the moved instance must not skip this tick
                    if MUI_3 == -1 then
                        call PauseTimer(t_3)
                    endif
                    call destroy()
                endif
                set i = i + 1
            endloop
        endmethod
        public static method ErzaBar_Start takes unit NewC returns nothing
            local thistype this = thistype.create()
            set MUI_3 = MUI_3 + 1
            set m_3[MUI_3] = this
            set c = NewC
            set r = 0
            set check = 0
            set r2 = 0
            set id = GetUnitTypeId(c)
            set k2 = GetPlayerId(GetOwningPlayer(c))
            call SaveInteger(hs, GetHandleId(c), SH_ERZA_G2_PHYS, 1)
            call SaveInteger(hs, GetHandleId(c), SH_ERZA_G2_MAG, 1)
            set k = LoadInteger(hs, id, child_id)
            set frame2_pas1[k2] = WUI_Window("WOSErzaOrigin", main_frame, 0, 0)
            call BlzFrameSetVisible(frame2_pas1[k2], false)
            if GetLocalPlayer() == GetOwningPlayer(c) then
                call BlzFrameSetVisible(frame2_pas1[k2], true)
            endif
            call BlzFrameSetSize(frame2_pas1[k2], 0.160, 0.030)
            // Checkpoint 27: every piece hangs from the panel (the dock moves it).
            set frame2_pas2[k2] = BlzCreateFrameByType("BACKDROP", "WOSOriginBack", frame2_pas1[k2], "", 0)
            call BlzFrameSetTexture(frame2_pas2[k2], "UI\\WOS\\bar-back.blp", 0, true)
            call BlzFrameSetPoint(frame2_pas2[k2], FRAMEPOINT_CENTER, frame2_pas1[k2], FRAMEPOINT_CENTER, 0.000, -0.0045)
            call BlzFrameSetSize(frame2_pas2[k2], 0.096, 0.009)
            call BlzFrameSetEnable(frame2_pas2[k2], false)
            // Old STATUSBAR kept hidden (nothing reads it any more).
            set frame2_pas3[k2] = BlzCreateFrameByType("STATUSBAR", "", frame2_pas1[k2], "", 0)
            call BlzFrameSetVisible(frame2_pas3[k2], false)
            set frame2_red[k2] = BlzCreateFrameByType("BACKDROP", "WOSOriginPhys", frame2_pas1[k2], "", 0)
            call BlzFrameSetTexture(frame2_red[k2], "ReplaceableTextures\\TeamColor\\TeamColor00.blp", 0, true)
            call BlzFrameSetPoint(frame2_red[k2], FRAMEPOINT_LEFT, frame2_pas2[k2], FRAMEPOINT_LEFT, 0.001, 0.000)
            call BlzFrameSetEnable(frame2_red[k2], false)
            call BlzFrameSetLevel(frame2_red[k2], 2)
            set frame2_blue[k2] = BlzCreateFrameByType("BACKDROP", "WOSOriginMag", frame2_pas1[k2], "", 0)
            call BlzFrameSetTexture(frame2_blue[k2], "ReplaceableTextures\\TeamColor\\TeamColor01.blp", 0, true)
            call BlzFrameSetPoint(frame2_blue[k2], FRAMEPOINT_RIGHT, frame2_pas2[k2], FRAMEPOINT_RIGHT, -0.001, 0.000)
            call BlzFrameSetEnable(frame2_blue[k2], false)
            call BlzFrameSetLevel(frame2_blue[k2], 2)
            set frame2_pas4[k2] = BlzCreateFrameByType("BACKDROP", "SS", frame2_pas1[k2], "", 0)
            call BlzFrameSetPoint(frame2_pas4[k2], FRAMEPOINT_CENTER, frame2_pas1[k2], FRAMEPOINT_CENTER, -0.064, 0.000)
            call BlzFrameSetSize(frame2_pas4[k2], 0.024, 0.024)
            call BlzFrameSetTexture(frame2_pas4[k2], "ReplaceableTextures\\CommandButtons\\BTNHero_Erza_G2_1Pas", 0, false)
            call BlzFrameSetEnable(frame2_pas4[k2], false)
            set frame2_pas5[k2] = BlzCreateFrameByType("BACKDROP", "SS", frame2_pas1[k2], "", 0)
            call BlzFrameSetPoint(frame2_pas5[k2], FRAMEPOINT_CENTER, frame2_pas1[k2], FRAMEPOINT_CENTER, 0.064, 0.000)
            call BlzFrameSetSize(frame2_pas5[k2], 0.024, 0.024)
            call BlzFrameSetTexture(frame2_pas5[k2], "ReplaceableTextures\\CommandButtons\\BTNHero_Erza_G2_2Pas", 0, false)
            call BlzFrameSetEnable(frame2_pas5[k2], false)
            set frame2_pas6[k2] = BlzCreateFrameByType("TEXT", "MyPlayerName", frame2_pas1[k2], "", 0)
            call BlzFrameSetScale(frame2_pas6[k2], 0.70)
            call BlzFrameSetPoint(frame2_pas6[k2], FRAMEPOINT_CENTER, frame2_pas1[k2], FRAMEPOINT_CENTER, 0.000, 0.0075 / 0.70)
            call BlzFrameSetSize(frame2_pas6[k2], 0.096 / 0.70, 0.011 / 0.70)
            call BlzFrameSetTextAlignment(frame2_pas6[k2], TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
            call BlzFrameSetText(frame2_pas6[k2], "|c00FFFF00" + "Second Origin:" + "|r")
            call BlzFrameSetEnable(frame2_pas6[k2], false)
            set frame2_pas7[k2] = BlzCreateFrameByType("TEXT", "MyPlayerName", frame2_pas1[k2], "", 0)
            call BlzFrameSetScale(frame2_pas7[k2], 0.62)
            // Offsets of a scaled frame are scaled too: divide by the scale.
            call BlzFrameSetPoint(frame2_pas7[k2], FRAMEPOINT_CENTER, frame2_pas1[k2], FRAMEPOINT_CENTER, 0.000, -0.0045 / 0.62)
            call BlzFrameSetSize(frame2_pas7[k2], 0.094 / 0.62, 0.009 / 0.62)
            call BlzFrameSetTextAlignment(frame2_pas7[k2], TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
            call BlzFrameSetText(frame2_pas7[k2], "|c00FFFF00" + "0/" + FormatK(ErzaG2_ActivateDamageCond) + "|r")
            call BlzFrameSetLevel(frame2_pas7[k2], 4)
            call BlzFrameSetEnable(frame2_pas7[k2], false)
            // Gold glow of the pick screen on the dominating icon.
            set frame2_pas8[k2] = BlzCreateFrameByType("SPRITE", "justAName", frame2_pas1[k2], "WarCraftIIILogo", 0)
            call BlzFrameSetSize(frame2_pas8[k2], 1., 1.)
            call BlzFrameSetScale(frame2_pas8[k2], 0.66)
            call BlzFrameSetModel(frame2_pas8[k2], "Pick\\wos_IconShine1.mdx", 0)
            call BlzFrameSetEnable(frame2_pas8[k2], false)
            call BlzFrameSetLevel(frame2_pas8[k2], 5)
            call BlzFrameSetVisible(frame2_pas8[k2], false)
            call this.SetSplit(50)
            call WUI_RegisterMeter(frame2_pas1[k2], k2, "ErzaSecondOrigin:" + I2S(k2))
            call WUI_RefreshDocks()
            if MUI_3 == 0 then
                call TimerStart(t_3, 0.05, true, function thistype.Loop_ErzaBar)
            endif
        endmethod
     
        private static method Loop_MyFlushStacks takes nothing returns nothing
            local thistype this
            local integer i = 0
            loop
                exitwhen i > MUI_2
                set this = m_2[i]
                if r < rmax then
                    set r = r + 0.05
                    set r = RoundReal(r, 5)
                    if rmax - r >= 0 then
                        call WUI_HeroProgress(c, Erza4E_ID, "Lightning Empress Stacks", rmax - r, rmax, true)
                    endif
                    if LoadInteger(hs, id, child_id) != k then
                        set r = 9999
                    endif
                else
                        call WUI_HeroProgress(c, Erza4E_ID, "Lightning Empress Stacks", 0.00, 0.00, true)
                    if r != 9999 then
                        call SaveInteger(hs, id, child_id, value)
                        call BlzSetAbilityIcon(Erza4E_ID, "ReplaceableTextures\\CommandButtons\\BTNHero_Erza4_E.blp")
                        call BlzStartUnitAbilityCooldown(c, Erza4E_ID, r5)
                    endif
                    set c = null
                    set m_2[i] = m_2[MUI_2]
                    set MUI_2 = MUI_2 - 1
                    set i = i - 1 // revisit: the moved instance must not skip this tick
                    if MUI_2 == -1 then
                        call PauseTimer(t_2)
                    endif
                    call destroy()
                endif
                set i = i + 1
            endloop
        endmethod
        public static method MyFlushStacks_Start takes unit NewC, integer NewId, integer NewChild_Id, integer NewValue, real NewRmax returns nothing
            local thistype this = thistype.create()
            set MUI_2 = MUI_2 + 1
            set m_2[MUI_2] = this
            set c = NewC
            set r = 0
            set r2 = 0
            set rmax = NewRmax
            set id = NewId
            set child_id = NewChild_Id
            set value = NewValue
            set k2 = GetPlayerId(GetOwningPlayer(c))
            set r5 = BlzGetUnitAbilityCooldown(c, Erza4E_ID, GetUnitAbilityLevel(c, Erza4E_ID) - 1)
            set k = LoadInteger(hs, id, child_id)
            call WUI_HeroProgress(c, Erza4E_ID, "Lightning Empress Stacks", 0.00, 0.00, true)


            call WUI_HeroProgress(c, Erza4E_ID, "Lightning Empress Stacks", rmax - r, rmax, true)

            call WUI_RefreshDocks()
            if MUI_2 == 0 then
                call TimerStart(t_2, 0.05, true, function thistype.Loop_MyFlushStacks)
            endif
        endmethod
        private static method Loop_Elemental takes nothing returns nothing
            local thistype this
            local integer i = 0
            local boolean alive
            loop
                exitwhen i > MUI_ErzaPas
                set this = m_ErzaPas[i]
                set r = r + 0.1
                // Murasame uses a tick counter; other instances end with their native buff.
                if k2 == 10 then
                    set alive = GetWidgetLife(td) > 0.405 and LoadReal(hs, GetHandleId(td), SH_MURASAME_LEFT) > 0
                else
                    set alive = GetWidgetLife(td) > 0.405 and GetUnitAbilityLevel(td, id) > 0
                endif
                if alive then
                    set r2 = r2 + 0.1
                    if r2 >= 1.0 then
                        set r2 = r2 - 1.0
                        if dmg != 0 then
                            if k2 == 6 then
                                call DestroyEffect(AddSpecialEffectTarget("war3mapimported\\wos_by_wood_effect_yubanmeiqin_lightning_dianjishanghai.mdx", td, "chest"))
                            endif
                            call SaveInteger(hs, GetHandleId(c), SH_DMG_STOP_MAG, 1)
                            call MyFlush(GetHandleId(c), SH_DMG_STOP_MAG, 0, 0.06)
                            if k2 == 9 then
                                call DamageSource(damageSource)
                                call dmgmag2(c, td, dmg, "kurikara")

                            elseif k2 == 10 then
                                // Bonus from attacks since the last tick lands on this tick.
                                set MurasameTrigger = true
                                call DamageSource(damageSource)
                                call dmgphys(c, td, dmg + LoadReal(hs, GetHandleId(td), SH_MURASAME_BONUS))
                                set MurasameTrigger = false
                                call SaveReal(hs, GetHandleId(td), SH_MURASAME_BONUS, 0)
                                call SaveReal(hs, GetHandleId(td), SH_MURASAME_LEFT, LoadReal(hs, GetHandleId(td), SH_MURASAME_LEFT) - 1)
                                call DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\Other\\Stampede\\StampedeMissileDeath.mdl",td,"chest"))
                            elseif k2 == 11 then
                                set AshisogiTrigger = true
                                call DamageSource(damageSource)
                                call dmgphys(c, td, dmg)
                                set AshisogiTrigger = false
                                call DestroyEffect(AddSpecialEffectTarget("Abilities\\Weapons\\PoisonSting\\PoisonStingTarget.mdl", td, "chest"))
                            else
                                call DamageSource(damageSource)
                                call dmgmag(c, td, dmg)
                            endif

                        endif
                    endif
                    if (k2 == 2 or k2 == 6 ) then
                        if GetUnitAbilityLevel(c, ErzaW_ID) == 1 then
                            call SlowUnitErza(c, td, ErzaWater_Slow1)
                        elseif GetUnitAbilityLevel(c, ErzaW_ID) == 2 then
                            call SlowUnitErza(c, td, ErzaWater_Slow2)
                        elseif GetUnitAbilityLevel(c, ErzaW_ID) == 3 then
                            call SlowUnitErza(c, td, ErzaWater_Slow3)
                        elseif GetUnitAbilityLevel(c, ErzaW_ID) == 4 then
                            call SlowUnitErza(c, td, ErzaWater_Slow4)
                        elseif GetUnitAbilityLevel(c, ErzaW_ID) == 5 then
                            call SlowUnitErza(c, td, ErzaWater_Slow5)
                        else
                            call SlowUnitErza(c, td, ErzaWater_Slow1)
                        endif
                    endif
                else
                    if k2 == 2 or k2 == 6 then
                        call UnitRemoveAbility(td, 'B012')
                    endif
                    if k2 == 3 and GetUnitTypeId(td) != Laxus_ID then
                        call SetMpCurrent(td, -(ErzaLightning_ManaBurnBase + (ErzaLightning_ManaBurnStep * (GetUnitAbilityLevel(c, ErzaE_ID) - 1))))
                        call StunUnit(c, td, ErzaLightning_Stun)
                        if check2 == 1 then
                            call DamageSource(damageSource)
                            call dmgmag(c, td, 300)

                            call DestroyEffect(EffectSpawn("war3mapImported\\wos_RedMissile.mdl", GetUnitX(td), GetUnitY(td), 1, 1, 3, 50))
                            call DestroyEffect(AddSpecialEffectTarget("war3mapimported\\wos_by_wood_effect_yubanmeiqin_lightning_dianjishanghaired.mdx", td, "chest"))
                        else
                            call DestroyEffect(AddSpecialEffectTarget("war3mapimported\\wos_by_wood_effect_yubanmeiqin_lightning_dianjishanghai.mdx", td, "chest"))
                        endif
                    endif
                    if k2 == 4 then
                        call UnitRemoveAbility(td, ErzaWape_DecreaseArmor_ID)
                    endif
                    call DestroyEffect(e2)
                    call UnitRemoveAbility(td, id)
                    if k2 == 10 then
                        call SaveInteger(hs, GetHandleId(td), SH_MURASAME_ACTIVE, 0)
                        call SaveReal(hs, GetHandleId(td), SH_MURASAME_LEFT, 0)
                        call SaveReal(hs, GetHandleId(td), SH_MURASAME_BONUS, 0)
                    elseif k2 == 11 then
                        call SaveInteger(hs, GetHandleId(td), SH_ASHISOGI_ACTIVE, 0)
                    endif
                    call DestroyEffect(e)
                    set c = null
                    set td = null
                    set e = null
                    set e2 = null
                    set m_ErzaPas[i] = m_ErzaPas[MUI_ErzaPas]
                    set MUI_ErzaPas = MUI_ErzaPas - 1
                    set i = i - 1 // revisit: the moved instance must not skip this tick
                    if MUI_ErzaPas == -1 then
                        call PauseTimer( t_ErzaPas )
                    endif
                    call destroy( )
                endif
                set i = i + 1
            endloop
        endmethod
    // Item damage may refresh once; ability damage is unrestricted. Fire has no refresh cap.
    public static method AllowApplication takes unit target, integer kind, boolean fromItem returns boolean
        local integer i = 0
        local thistype this
        if not fromItem or kind == 1 then
            return true
        endif
        loop
            exitwhen i > MUI_ErzaPas
            set this = m_ErzaPas[i]
            if td == target and k2 == kind then
                if itemRefreshes >= 1 then
                    return false
                endif
                set itemRefreshes = itemRefreshes + 1
                return true
            endif
            set i = i + 1
        endloop
        return true
    endmethod
    // Zanka no Tachi: a Fire re-application makes the running burn on td stronger.
    public static method FireStack takes unit target, real amount returns nothing
        local integer i = 0
        local thistype this
        loop
            exitwhen i > MUI_ErzaPas
            set this = m_ErzaPas[i]
            if td == target and k2 == 1 then
                set dmg = RMinBJ(dmg + amount, ZankaNoTachi_MaxDamage)
                return
            endif
            set i = i + 1
        endloop
    endmethod
    public static method ErzaPas_Start takes unit NewC, unit NewTd , integer NewId, integer NewSource returns nothing
        local thistype this
        local integer i = 0
        // One instance per target/kind; refreshing never duplicates its timer or visuals.
        if NewId != 7 and NewId != 8 then
            loop
                exitwhen i > MUI_ErzaPas
                set this = m_ErzaPas[i]
                if td == NewTd and k2 == NewId then
                    return
                endif
                set i = i + 1
            endloop
        endif
        set this = thistype.create( )
        set MUI_ErzaPas = MUI_ErzaPas + 1
        set m_ErzaPas[MUI_ErzaPas] = this
        set c = NewC
        set td = NewTd
        set r = 0
        set itemRefreshes = 0
        set e = null
        set e2 = null
        set x = GetUnitX(td)
        set y = GetUnitY(td)
        set dmg = 0
        set check2 = 0
        set k2 = NewId
        set damageSource = NewSource
        if NewId == 1 then
            set id = ErzaFire_ID
            set dmg = ErzaFire_DamageBase
            if HasCachedItem(c, ZankaNoTachi_ID) > 0 then
                set dmg = RMinBJ(ErzaFire_DamageBase + ZankaNoTachi_Stack, ZankaNoTachi_MaxDamage)
            endif
            set e = AddSpecialEffectTarget("war3mapImported\\wos_BY_Wood_Effect_Order_MuZhiBenYing_Fir_Huo_DiMianss2.mdl", td, "origin")
            // Narrower flames (the model is wider than a hero); height kept.
            call BlzSetSpecialEffectMatrixScale(e, 0.65, 0.65, 1.0)
        elseif NewId == 2 then
            set e = AddSpecialEffectTarget("war3mapImported\\wos_laz (167).mdl", td, "origin")
            if GetUnitAbilityLevel(c, ErzaW_ID) == 1 then
                call SlowUnitErza(c, td, ErzaWater_Slow1)
            elseif GetUnitAbilityLevel(c, ErzaW_ID) == 2 then
                call SlowUnitErza(c, td, ErzaWater_Slow2)
            elseif GetUnitAbilityLevel(c, ErzaW_ID) == 3 then
                call SlowUnitErza(c, td, ErzaWater_Slow3)
            elseif GetUnitAbilityLevel(c, ErzaW_ID) == 4 then
                call SlowUnitErza(c, td, ErzaWater_Slow4)
            elseif GetUnitAbilityLevel(c, ErzaW_ID) == 5 then
                call SlowUnitErza(c, td, ErzaWater_Slow5)
            else
                call SlowUnitErza(c, td, ErzaWater_Slow1)
            endif
            if IsUnitEnemy(td, GetOwningPlayer(c)) then
                call DamageSource(damageSource)
                call NextDmg(c, td, ErzaWater_DamageBase, 0, 0.15)
            endif
            set id = ErzaWater_ID
        elseif NewId == 3 then
            if LoadInteger(hs, GetHandleId(c), SH_MODE_G) > 0 and LoadInteger(hs, GetHandleId(c), SH_LVL5) > 0 then
                set e = AddSpecialEffectTarget("war3mapImported\\wos_Opdef (1005)2red.mdl", td, "origin")
                set check2 = 1
            else
                set e = AddSpecialEffectTarget("war3mapImported\\wos_Opdef (1005)2.mdl", td, "origin")
            endif
            set id = ErzaLightning_ID
            // Koko Gonryo Rikyu: the Lightning debuff deals main-stat damage every second.
            if HasCachedItem(c, KokoGonryo_ID) > 0 then
                set dmg = GetMainStatValue(c, true) * KokoGonryo_Damage
            endif
        elseif NewId == 4 then
            set id = ErzaWape_ID
            set e = AddSpecialEffectTarget("war3mapImported\\wos_steam.mdl", td, "origin")
            call UnitAddAbility(td, ErzaWape_DecreaseArmor_ID)
            call UnitMakeAbilityPermanent(td, true, ErzaWape_DecreaseArmor_ID)
            if IsUnitEnemy(td, GetOwningPlayer(c)) then
                call DamageSource(damageSource)
                call NextDmg(c, td, ErzaWape_Damage * GetMainStatValue(c, true), 0, 0.3)
            endif
        elseif NewId == 5 then
            set id = ErzaOverload_ID
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_WTW-whitethunder-Zi.mdl", x, y, GetRandomReal(0, 359), 1.5, 2, 0))
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_SasukeYh-41.mdl", x, y, GetRandomReal(0, 359), 1.5, 3, 75))
            // removed: wos_fire explosion-41.mdl is not imported
            if IsUnitEnemy(td, GetOwningPlayer(c)) then
                call DamageSource(damageSource)
                if HasCachedItem(c, Tobiume_ID) > 0 then
                    call NextDmg(c, td, ErzaOverload_Damage * Tobiume_DamageMult * GetMainStatValue(c, true), 0, 0.3)
                    call StunUnit(c, td, ErzaOverload_Stun + Tobiume_Stun)
                else
                    call NextDmg(c, td, ErzaOverload_Damage * GetMainStatValue(c, true), 0, 0.3)
                    call StunUnit(c, td, ErzaOverload_Stun)
                endif
            endif
        elseif NewId == 6 then
            set id = ErzaElectrized_ID
            set dmg = GetMainStatValue(c, true) * ErzaElectrized_Damage
            if HasCachedItem(c, Suzumebachi_ID) > 0 then
                set dmg = dmg * Suzumebachi_DamageMult
            endif
            set e2 = AddSpecialEffectTarget("war3mapImported\\wos_Opdef (1005)2.mdl", td, "origin")
            set e = AddSpecialEffectTarget("war3mapImported\\wos_laz (167).mdl", td, "origin")
            if GetUnitAbilityLevel(c, ErzaW_ID) == 1 then
                call SlowUnitErza(c, td, ErzaWater_Slow1)
            elseif GetUnitAbilityLevel(c, ErzaW_ID) == 2 then
                call SlowUnitErza(c, td, ErzaWater_Slow2)
            elseif GetUnitAbilityLevel(c, ErzaW_ID) == 3 then
                call SlowUnitErza(c, td, ErzaWater_Slow3)
            elseif GetUnitAbilityLevel(c, ErzaW_ID) == 4 then
                call SlowUnitErza(c, td, ErzaWater_Slow4)
            elseif GetUnitAbilityLevel(c, ErzaW_ID) == 5 then
                call SlowUnitErza(c, td, ErzaWater_Slow5)
            endif
        elseif NewId == 9 then
            set id = 'B00F'
            set dmg = GetUnitState(c, UNIT_STATE_MAX_MANA) * (Kurikara_MaxManaDmg / 100)
            set e = AddSpecialEffectTarget("war3mapImported\\wos_tx_huoyan.mdl", td, "origin")

        elseif NewId == 10 then
            set dmg = GetAttack(c) * Murasame_AttackDamage * ItemOnHitFactor(c)
            set e = AddSpecialEffectTarget("war3mapImported\\wos_blood impact.mdl", td, "origin")
            set id = 'B03C'
            call SaveInteger(hs, GetHandleId(td), SH_MURASAME_ACTIVE, 1)
        elseif NewId == 11 then
            set dmg = GetHeroAgi(c, true) * AshisogiJizo_DamageAgi
            set e = AddSpecialEffectTarget("Abilities\\Weapons\\PoisonSting\\PoisonStingTarget.mdl", td, "chest")
            set id = AshisogiJizo_Buff_ID
            call SaveInteger(hs, GetHandleId(td), SH_ASHISOGI_ACTIVE, 1)
        endif
    set r2 = 0.06
    if MUI_ErzaPas == 0 then
        call TimerStart( t_ErzaPas, 0.1, true, function thistype.Loop_Elemental )
    endif
endmethod
endstruct
function ErzaPassive takes unit c, unit u, integer level returns nothing // min 0.5 , max 5.0 sec
local integer i = GetPlayerId(GetOwningPlayer(u))
local integer id
local integer cancel = 0
local integer damageSource = DamageSourceBase(GearDamageNextSource)
local boolean fromItem = (damageSource >= 'I000' and damageSource <= 'Izzz') or ItemProcDamageDepth > 0
local unit d = DummyPlayer2[i]
local integer skip = 0
local real fireDur = ErzaFire_Duration
set GearDamageNextSource = 0
set ErzaPassive_LastReaction = 0
if level == 9 then
    set damageSource = 'I00W'
elseif level == 10 then
    set damageSource = 'I03Y'
elseif level == 11 then
    set damageSource = AshisogiJizo_ID
else
    set damageSource = -100-level
endif
// Laxus: любой Electro (молния и её реакции) сразу снимается и прокает пассивку (мана + -КД).
if GetUnitTypeId(u) == Laxus_ID and (level == 3 or level == 5 or level == 6 or level == 7 or level == 8) then
    if IsUnitIllusion(u) == false then
        call UnitRemoveAbility(u, ErzaLightning_ID)
        call UnitRemoveAbility(u, ErzaOverload_ID)
        call UnitRemoveAbility(u, ErzaElectrized_ID)
        call SetMpCurrent(u, Laxus_LightningManaRestore)
        call ReduceCooldown(u, LaxusG_ID, Laxus_LightningGReduceCD)
        call ReduceCooldown(u, LaxusQ_ID, Laxus_LightningQReduceCD)
        call ReduceCooldown(u, LaxusQ2_ID, Laxus_LightningQReduceCD)
    endif
    set d = null
    return
endif
if IsUnitVisible(u, Player(i)) == true and LoadInteger(hs, GetHandleId(u), SH_NAOFUMI_SHIELD) == 0 then
    if level >= 9 and level <= 11 then
        set d = DummyPlayer6[i]
    endif
    if d == null or GetWidgetLife(d) < 1 then
        if level >= 9 and level <= 11 then
            set DummyPlayer6[i] = CreateUnit( Player( i ), 'h0C9', GetRectCenterX( gg_rct_Caster ), GetRectCenterY( gg_rct_Caster ), 0 )
        else
            set DummyPlayer2[i] = CreateUnit( Player( i ), 'h0C9', GetRectCenterX( gg_rct_Caster ), GetRectCenterY( gg_rct_Caster ), 0 )
        endif
        if level == 9 then
            set d = DummyPlayer6[i]
            call UnitAddAbility(d, 'A0DZ')
        elseif level == 10 then
            set d = DummyPlayer6[i]
            call UnitAddAbility(d, 'A0I3')
        elseif level == 11 then
            set d = DummyPlayer6[i]
            call UnitAddAbility(d, AshisogiJizo_Curse_ID)
        else
            set d = DummyPlayer2[i]
            call UnitAddAbility(d, ErzaElemntalAbi_ID)
        endif
    endif
    // The DoT dummy is shared by Kurikara / Murasame / Ashisogi and all of them use
    // the "curse" order: keep only the curse of the current item on it.
    if level >= 9 and level <= 11 then
        if level == 9 then
            set id = 'A0DZ'
        elseif level == 10 then
            set id = 'A0I3'
        else
            set id = AshisogiJizo_Curse_ID
        endif
        if GetUnitAbilityLevel(d, id) == 0 then
            call UnitRemoveAbility(d, 'A0DZ')
            call UnitRemoveAbility(d, 'A0I3')
            call UnitRemoveAbility(d, AshisogiJizo_Curse_ID)
            call UnitAddAbility(d, id)
        endif
    endif
    if GetUnitTypeId(u) == Rimuru_ID and level == 1 then
        set level = 0
    endif
    if level > 0 and (level < 9 or level > 11) then
        set level = DebuffImmune_Start(u, level)
    endif
    if level > 0 and not ErzaDebuffs.AllowApplication(u, level, fromItem) then
        set d = null
        return
    endif
    if level > 0 then
        if GetUnitAbilityLevel(d, ErzaElemntalAbi_ID) == 0 and (level < 9 or level > 11) then
            call UnitAddAbility(d, ErzaElemntalAbi_ID)
        endif
        call SetUnitFacing(d, GAngle(d, u) * bj_RADTODEG)
        // Kyoka Suigetsu: a lone Fire or Water becomes Steam at once. Sogyo no Kotowari keeps its Water
        // (Water -> Lightning -> Electrized), so a holder of both only converts Fire.
        if (level == 1 or level == 2) and HasCachedItem(c, KyokaSuigetsu_ID) > 0 and IsUnitEnemy(u, GetOwningPlayer(c)) and GetUnitAbilityLevel(u, ErzaFire_ID) == 0 and GetUnitAbilityLevel(u, ErzaWater_ID) == 0 and GetUnitAbilityLevel(u, ErzaLightning_ID) == 0 and GetUnitAbilityLevel(u, ErzaWape_ID) == 0 and not (level == 2 and IsItemInInventory(c, 'I01P') > 0) and IntegerCdKey(u, SH_ICD_KYOKA_STEAM, KyokaSuigetsu_SteamCD) then
            set level = 4
        endif
        if level == 1 then
            set id = ErzaFire_ID
            if GetUnitAbilityLevel(u, ErzaWater_ID) > 0 then
                set level = 4
                set skip = 1
                call UnitRemoveAbility(u, ErzaFire_ID)
                call UnitRemoveAbility(u, ErzaWater_ID)
            endif
            if GetUnitAbilityLevel(u, ErzaLightning_ID) > 0 then
                set level = 5
                set skip = 1
                call UnitRemoveAbility(u, ErzaFire_ID)
                call UnitRemoveAbility(u, ErzaLightning_ID)
            endif
        elseif level == 2 then
            set id = ErzaWater_ID
            if GetUnitAbilityLevel(u, ErzaFire_ID) > 0 then
                set level = 4
                call UnitRemoveAbility(u, ErzaFire_ID)
                call UnitRemoveAbility(u, ErzaWater_ID)
                set skip = 1
            endif
            if GetUnitAbilityLevel(u, ErzaLightning_ID) > 0 then
                set level = 6
                set skip = 1
                call UnitRemoveAbility(u, ErzaWater_ID)
                call UnitRemoveAbility(u, ErzaLightning_ID)
            endif
        elseif level == 3 then
            set id = ErzaLightning_ID
            if GetUnitAbilityLevel(u, ErzaFire_ID) > 0 then
                set level = 5
                set skip = 1
                call UnitRemoveAbility(u, ErzaFire_ID)
                call UnitRemoveAbility(u, ErzaLightning_ID)
            endif
            if GetUnitAbilityLevel(u, ErzaWater_ID) > 0 then
                set level = 6
                set skip = 1
                call UnitRemoveAbility(u, ErzaWater_ID)
                call UnitRemoveAbility(u, ErzaLightning_ID)
            endif
        elseif level == 4 then
            set id = ErzaWape_ID
        elseif level == 5 then
            set id = ErzaOverload_ID
        elseif level == 6 then
            set id = ErzaElectrized_ID
        elseif level == 7 or level == 8 then
            set id = ErzaElectrized_ID
        elseif level == 9 then
            set id = 'B00F'
        elseif level == 10 then
            set id = 'B03C'
        elseif level == 11 then
            set id = AshisogiJizo_Buff_ID
        endif
        call SetUnitAbilityLevel(d, ErzaElemntalAbi_ID, level)
        if level >= 4 and level <= 6 then
            set ErzaPassive_LastReaction = level
        endif
        if (level < 9 or level > 11) and (GetUnitAbilityLevel(u, ErzaWape_ID) > 0 or GetUnitAbilityLevel(u, ErzaOverload_ID) > 0 or GetUnitAbilityLevel(u, ErzaElectrized_ID) > 0) then
            set cancel = 1
        endif
        // Zanka no Tachi: Fire always burns 6 sec (4 + Extend 2); the first one already deals 70 per sec.
        if level == 1 and skip == 0 and GetUnitAbilityLevel(u, ErzaFire_ID) == 0 and HasCachedItem(c, ZankaNoTachi_ID) > 0 then
            set fireDur = ErzaFire_Duration + ZankaNoTachi_Extend
        endif
        // Zanka no Tachi: Fire on a burning enemy strengthens the burn.
        if level == 1 and skip == 0 and GetUnitAbilityLevel(u, ErzaFire_ID) > 0 and HasCachedItem(c, ZankaNoTachi_ID) > 0 then
            call ErzaDebuffs.FireStack(u, ZankaNoTachi_Stack)
            // ...the burn restarts at its full 6 sec (it never adds up).
            set fireDur = ErzaFire_Duration + ZankaNoTachi_Extend
            // one burn per target: no extra effect per re-application
        endif
        // Attribution belongs to the resolved reaction, including Water + Raiden E.
        if level >= 1 and level <= 8 then
            set damageSource = -100-level
        endif
        // Kyoka Suigetsu: Fire or Water meeting Steam refreshes it and adds a burst.
        if (level == 1 or level == 2) and skip == 0 and GetUnitAbilityLevel(u, ErzaWape_ID) > 0 and HasCachedItem(c, KyokaSuigetsu_ID) > 0 and IsUnitEnemy(u, GetOwningPlayer(c)) and IntegerCdKey(u, SH_ICD_KYOKA, KyokaSuigetsu_CD) and ErzaDebuffs.AllowApplication(u, 4, fromItem) then
            call SetUnitAbilityLevel(d, ErzaElemntalAbi_ID, 4)
            call IssueTargetOrder(d, "curse", u)
            call SetUnitAbilityLevel(d, ErzaElemntalAbi_ID, level)
            call DamageSource(KyokaSuigetsu_ID)
            call NextDmg(c, u, KyokaSuigetsu_Bonus * GetMainStatValue(c, true), 0, 0.15)
            call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_steam.mdl", u, "origin"))
        endif
        if level == 7 or level == 8 then
            set cancel = 0
        endif
        if level == 10 then
            // Murasame/Ashisogi instances live while their tick counter runs.
            if LoadInteger(hs, GetHandleId(u), SH_MURASAME_ACTIVE) == 0 and cancel == 0 then
                call ErzaDebuffs.ErzaPas_Start(c, u, level, damageSource)
            endif
        elseif level == 11 then
            if LoadInteger(hs, GetHandleId(u), SH_ASHISOGI_ACTIVE) == 0 and cancel == 0 then
                call ErzaDebuffs.ErzaPas_Start(c, u, level, damageSource)
            endif
        elseif (GetUnitAbilityLevel(u, id) == 0 or skip == 1 ) and cancel == 0 and level != 7 and level != 8 then
            call ErzaDebuffs.ErzaPas_Start(c, u, level, damageSource)
        endif
        if cancel == 0 then
            // Fire lasts ErzaFire_Duration = 4 sec (Zanka no Tachi extends it); set on the caster dummy before the curse.
            if level == 1 then
                call BlzSetAbilityRealLevelField(BlzGetUnitAbility(d, ErzaElemntalAbi_ID), ABILITY_RLF_DURATION_HERO, 0, fireDur)
                call BlzSetAbilityRealLevelField(BlzGetUnitAbility(d, ErzaElemntalAbi_ID), ABILITY_RLF_DURATION_NORMAL, 0, fireDur)
                call SaveReal(hs, GetHandleId(u), SH_FIRE_END, TimerGetElapsed(HealRegenClock) + fireDur)
            endif
            // Water / Electrized durations come from code, not only from the object.
            if level == 2 then
                call BlzSetAbilityRealLevelField(BlzGetUnitAbility(d, ErzaElemntalAbi_ID), ABILITY_RLF_DURATION_HERO, 1, ErzaWater_Duration)
                call BlzSetAbilityRealLevelField(BlzGetUnitAbility(d, ErzaElemntalAbi_ID), ABILITY_RLF_DURATION_NORMAL, 1, ErzaWater_Duration)
            elseif level == 6 then
                call BlzSetAbilityRealLevelField(BlzGetUnitAbility(d, ErzaElemntalAbi_ID), ABILITY_RLF_DURATION_HERO, 5, ErzaElectrized_Duration)
                call BlzSetAbilityRealLevelField(BlzGetUnitAbility(d, ErzaElemntalAbi_ID), ABILITY_RLF_DURATION_NORMAL, 5, ErzaElectrized_Duration)
            endif
            if level == 2 or level == 6 then
                call SaveInteger(hs, GetHandleId(u), SH_WATER_PENDING, 1)
                call MyFlush(GetHandleId(u), SH_WATER_PENDING, 0, 0.3)
            endif


            call IssueTargetOrder(d, "curse", u)
            if level == 2 and IsItemInInventory(c, 'I01P') > 0 and IntegerCdKey(u, SH_ICD_CD_SOG, SogyoNoKotowari_CD) then
                   // call BlzStartUnitAbilityCooldown(c,'A09O',SogyoNoKotowari_CD)
                if GetUnitAbilityLevel(c, 'A07Z') == 0 then
                    call UnitAddAbility(c, 'A07Z')
                    call MyRemoveAbility(c, 10, 'A07Z', 1)
                endif
                call DamageSource('I01P')
                call ErzaPassive(c, u, 3)
            endif
        endif
    endif
endif
set d = null
endfunction
// Murasame bleed: the first hit bleeds for Murasame_Duration ticks; every further hit
// adds Murasame_StackFactor of a tick to the next tick (2026-11-11: no longer shortens the bleed, so fast
// attackers cannot restart a fresh full bleed every ~2 sec).
function Murasame_Start takes unit c, unit td returns nothing
local integer h = GetHandleId(td)
if LoadInteger(hs, h, SH_MURASAME_ACTIVE) == 1 and LoadReal(hs, h, SH_MURASAME_LEFT) > 0 then
    call SaveReal(hs, h, SH_MURASAME_BONUS, LoadReal(hs, h, SH_MURASAME_BONUS) + GetAttack(c) * Murasame_AttackDamage * Murasame_StackFactor * ItemOnHitFactor(c))
    call DestroyEffect(AddSpecialEffectTarget("war3mapImported\\wos_blood impact.mdl", td, "origin"))
    return
endif
call SaveReal(hs, h, SH_MURASAME_LEFT, Murasame_Duration)
call SaveReal(hs, h, SH_MURASAME_BONUS, 0)
call ErzaPassive(c, td, 10)
endfunction
// Ashisogi Jizo: dispellable poison debuff like Kurikara (native curse buff, 5 sec);
// a new hit refreshes it, never stacks.
function AshisogiJizo_Poison takes unit c, unit td returns nothing
call ErzaPassive(c, td, 11)
endfunction
function ErzaBuffNakagami_Start takes unit c, unit u returns nothing
local integer i = GetPlayerId(GetOwningPlayer(u))
if DummyPlayer2[i] == null or GetWidgetLife(DummyPlayer2[i]) < 1 then
    set DummyPlayer2[i] = CreateUnit( Player( i ), 'h0C9', GetRectCenterX( gg_rct_Caster ), GetRectCenterY( gg_rct_Caster ), 0 )
    call UnitAddAbility(DummyPlayer2[i], ErzaNakagamiBuff)
endif
if GetUnitAbilityLevel(DummyPlayer2[i], ErzaNakagamiBuff) == 0 then
    call UnitAddAbility(DummyPlayer2[i], ErzaNakagamiBuff)
endif
call SetUnitFacing(DummyPlayer2[i], GAngle(DummyPlayer2[i], u) * bj_RADTODEG)


call IssueTargetOrder(DummyPlayer2[i], "innerfire", u)
endfunction
function ErzaBar takes unit c returns nothing
call ErzaDebuffs.ErzaBar_Start(c)
endfunction
function ErzaStackRemoved takes unit erza, integer h_id, integer sh, integer value, real time returns nothing
call ErzaDebuffs.MyFlushStacks_Start(erza, h_id, sh, value, time)
endfunction
function GroupPush takes unit c, real x, real y, real aoe, real push_distance, real push_duration, real a, boolean all returns nothing
local group g = CreateGroup()
local unit u
local boolean b = true
call GroupEnumUnitsInRange( g , x , y , aoe , AAADestNoDecorCond)
loop
    set u = FirstOfGroup( g )
    exitwhen u == null
    if all == false then
        set b = IsUnitEnemy( u , GetOwningPlayer( c ))
    endif
    if SpellBool( u ) and b then
        if a == -2 then
            call MUE(u, push_distance, push_duration, GAngle2(u, x, y))
        elseif a == -1 then
            call MUE(u, push_distance, push_duration, GAngle3(x, y, u))
        else
            call MUE(u, push_distance, push_duration, a)
        endif
    endif
    call GroupRemoveUnit( g , u )
endloop
call DestroyGroup(g)
set u = null
set g = null
endfunction
function GroupPushEff takes unit c, real x, real y, real aoe, real push_distance, real push_duration, real a, boolean all, integer k returns nothing
local group g = CreateGroup()
local unit u
local integer damageSource = GearDamageNextSource
local boolean b = true
set GearDamageNextSource = 0
call GroupEnumUnitsInRange( g , x , y , aoe , AAADestNoDecorCond)
loop
    set u = FirstOfGroup( g )
    exitwhen u == null
    if all == false then
        set b = IsUnitEnemy( u , GetOwningPlayer( c ))
    endif
    if SpellBool( u ) and b then
        call DamageSource(damageSource)
        call ErzaPassive(c, u, k)
        if a == -2 then
            call MUE(u, push_distance, push_duration, GAngle2(u, x, y))
        elseif a == -1 then
            call MUE(u, push_distance, push_duration, GAngle3(x, y, u))
        else
            call MUE(u, push_distance, push_duration, a)
        endif
    endif
    call GroupRemoveUnit( g , u )
endloop
call DestroyGroup(g)
set u = null
set g = null
endfunction
function GroupDmgEff takes unit c, real x, real y, real aoe, real dmg, integer k returns nothing
local group g = CreateGroup()
local unit u
local integer damageSource = GearDamageNextSource
set GearDamageNextSource = 0
call GroupEnumUnitsInRange( g , x , y , aoe , AAADestNoDecorCond)
loop
    set u = FirstOfGroup( g )
    exitwhen u == null
    if SpellBool( u ) and IsUnitEnemy( u , GetOwningPlayer( c )) then
        call DamageSource(damageSource)
        call NextDmg(c, u, dmg, 0, 0.12)
        call DamageSource(damageSource)
        call ErzaPassive(c, u, k)
    endif
    call GroupRemoveUnit( g , u )
endloop
call DestroyGroup(g)
set u = null
set g = null
endfunction
function KurikaraFlame takes unit c, unit td returns nothing
call ErzaPassive(c, td, 9)
endfunction
function IsBuilding takes integer id returns boolean
return id == 'B005' or id == 'B00B' or id == 'B00C' or id == 'B00D' or id == 'B00E' or id == 'B00Q' or id == 'B00R' or id == 'B00J' or id == 'B00K' or id == 'B00L' or id == 'B00N' or id == 'B00M' or id == 'B01B'
endfunction
function IsBuildingFrieren takes integer id returns boolean
return id == 'B005' or id == 'B00B' or id == 'B00A' or id == 'B014' or id == 'B00Y' or id == 'B00T' or id == 'B00C' or id == 'B00D' or id == 'B00E' or id == 'B00Q' or id == 'B00R' or id == 'B00J' or id == 'B00K' or id == 'B00L' or id == 'B00N' or id == 'B00M' or id == 'B01B'
endfunction
    // One shared clock replaces thousands of short IntegerCd scheduler entries.
    // A Warcraft match will not approach this timer's expiration time.
function DecorAlive_Filter takes nothing returns boolean
return GetDestructableLife(GetFilterDestructable()) > 0.0 and GetDestructableTypeId(GetFilterDestructable()) != 'YTfb'
endfunction

private function DecorClockNow takes nothing returns real
if not DecorCooldownClockStarted then
    set DecorCooldownClockStarted = true
    call TimerStart(DecorCooldownClock, 1000000.0, false, null)
endif
return TimerGetElapsed(DecorCooldownClock)
endfunction

    // At most one expensive decor enumeration per 0.10 sec for each player.
    // Calls made by another unit/dummy of the same player share this limit.
   

private function DecorCooldownReady takes integer sourceId, destructable d, real cooldown returns boolean
local integer destructableId = GetHandleId(d)
local real now = DecorClockNow()

if now >= LoadReal(DecorCooldownTable, sourceId, destructableId) then
    if not HaveSavedBoolean(DecorCooldownTable, sourceId, 0) and DecorCooldownSourceCount < 8000 then
        call SaveBoolean(DecorCooldownTable, sourceId, 0, true)
        set DecorCooldownSources[DecorCooldownSourceCount] = sourceId
        set DecorCooldownSourceCount = DecorCooldownSourceCount + 1
    endif
    call SaveReal(DecorCooldownTable, sourceId, destructableId, now + cooldown)
    return true
endif

return false
endfunction
function decordestroy takes nothing returns nothing
local destructable d = GetEnumDestructable()
local unit source = decorunit
local integer sourceTypeId = GetUnitTypeId(source)
local integer sourceHandleId = GetHandleId(source)
local real damage = decordmg
local real centerX = decor_x
local real centerY = decor_y
local real radius = decor_aoe
local real x = GetDestructableX(d)
local real y = GetDestructableY(d)
local integer id = GetDestructableTypeId(d)
local integer k = 0
local integer k2 = 0
local real hp = GetDestructableLife(d)
local real f = 270 * bj_DEGTORAD
local real hpcheck = hp - damage
local real scale = 0.0
local real time = 0.42
local boolean b = true
local real r5 = 0.0
local integer frozenCount = 0
local integer hungryCount = 0
local integer itemSlot = -1
local integer charges = 0
local item trackedItem = null
if sourceTypeId == 'h005' then
    if SR0(centerX, centerY, x, y) > radius and hp > 0.0 then
        set b = true
        // Round-end zone hits every decor of the arena each 0.5 s: two slashes per decor
        // were hundreds of effects per pulse. One slash, on the breaking hit or ~1 in 4 pulses.
        if hp - damage <= 0.0 or GetRandomInt(1, 4) == 1 then
            set r5 = GetRandomReal( -0.35, -0.15)
            call DestroyEffect(EffectSpawn3("war3mapImported\\wos_az_jingzi_jiansheng01_e1_l2.mdl", x, y, GetRandomReal(0, 359), 1, 1.2, 300, r5))
        endif
    else
        set b = false
    endif
endif
if b then
    if sourceTypeId == Mahoraga_ID and IsBuilding(id) and LoadInteger(hs, sourceHandleId, SH_HEIGHT_TD) == 1 and hp > 0 then
        call SaveInteger(hs, sourceHandleId, SH_DECOR_ADD, 1)
    endif
            
    if IsBuildingFrieren(id) and LoadInteger(hs, sourceHandleId, SH_FRIEREN_T_PUSH) == 1 and hp > 0 then
        call StunUnit(source, source, FrierenT_Stun)
        call SaveInteger(hs, GetHandleId(source), SH_FRIEREN_T_PUSH_HIT, 1)
    endif
    if id == 'B015' or id == 'B017' then
        set time = 1
    endif
    if id == 'B013' then
        set time = 0.8
    endif
    if hp > 0.0 and DecorCooldownReady(sourceHandleId, d, time) then
        call SetDestructableLife(d, hp - damage)
        if hpcheck <= 0.0 and id == 'B017' then
            call SaveUnitHandle(TrainBreakerTable, GetHandleId(d), 0, source) // кто взорвал поезд: от его лица перегрузка
        endif
        if hpcheck <= 0.0 then
            set frozenCount = IsItemInInventory(source, 'I01K')
            set hungryCount = IsItemInInventory(source, 'I00Q')

                    // Preserve the original priority: Frozen Heart wins when
                    // both items are present.
            if frozenCount > 0 then
                if BlzGetUnitAbilityCooldownRemaining(source, 'A07N') == 0.0 then
                    set itemSlot = IsItemInInventory3(source, 'I01K')
                    set trackedItem = UnitItemInSlot(source, itemSlot)
                    set charges = GetItemCharges(trackedItem) + 1
                    call SetItemCharges(trackedItem, charges)
                    if charges >= FrozenHeart_stack then
                        call SetItemCharges(trackedItem, 0)
                        call BlzStartUnitAbilityCooldown(source, 'A07N', FrozenHeart_cd)
                    endif
                    call SetHpCurrent2(source, source, FrozenHeart_hp)
                    call SetMpCurrent(source, FrozenHeart_mp)
                endif
            elseif hungryCount > 0 then
                if BlzGetUnitAbilityCooldownRemaining(source, 'A02E') == 0.0 then
                    set itemSlot = IsItemInInventory3(source, 'I00Q')
                    set trackedItem = UnitItemInSlot(source, itemSlot)
                    set charges = GetItemCharges(trackedItem) + 1
                    call SetItemCharges(trackedItem, charges)
                    if charges >= HungrySin_stack then
                        call SetItemCharges(trackedItem, 0)
                        call BlzStartUnitAbilityCooldown(source, 'A02E', HungrySin_cd)
                    endif
                    call SetHpCurrent2(source, source, HungrySin_hp)
                    call SetMpCurrent(source, HungrySin_mp)
                endif
            endif
        endif
        // Same behaviour as before, written explicitly: B01A breaks on any hit, B019 when depleted.
        if id == 'B01A' or (id == 'B019' and hpcheck <= 0) then // inori crystall
            call SetDestructableAnimationSpeed(d, 3.15)
            call KillDestructable(d)
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_FantasyBattle (1644).mdx", x, y, 1, 1, 2, 30))
        endif
        if id == 'B00O' and hpcheck <= 0 then // explosive barrel
            call DestroyEffect(EffectSpawn("war3mapimported\\wos_GZ_jntxn (11)_R1-200.mdl", x, y, 1, 1, 0.65, 1))
            call ScaleDummy(UnitSpawn(Player(PLAYER_NEUTRAL_PASSIVE), Fire_ID, x, y, 1, 1, 1.75, 45, 9), 7.5, 1.75, 0.5)
            call DamageSource(-11)
            call GroupDmgEff(source, x, y, 350, 100.00 + IMaxBJ(0, GetEnvironmentRoundNumber() - 1) * 25.00, 1)
        endif
        if id == 'B00P' and hpcheck <= 0 then // simple barrel
            call DestroyEffect(EffectSpawn("Abilities\\Spells\\Orc\\WarStomp\\WarStompCaster.mdl", x, y, 1, 1, 1, 1))
            call DestroyEffect(EffectSpawn("war3mapimported\\wos_dustbrown.mdl", x, y, 1, 1, 1, 1))
        endif
        // Both leaf types burst only when destroyed (B007 used to spawn it on every hit).
        if (id == 'B007' or id == 'B009') and hpcheck <= 0 then // leaves
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_Razor_leaf-A392F3.mdl", x, y, 1, 1, 2, 95))
        endif
        if id == 'B005' or id == 'B00B' or id == 'B00C' or id == 'B00D' or id == 'B00E' then // red dom normal konoha and high and thin red konoha
            set scale = 1
            if id == 'B00D' or id == 'B00E' then
                set scale = 1.5
            endif
            if hpcheck > 0 then // simple barrel
                call DestroyEffect(EffectSpawn("war3mapImported\\wos_1baozha_90.mdl", x, y, GetRandomReal(0, 359), 1, scale, 2))
                call DestroyEffect(EffectSpawn("war3mapImported\\wos_1baozha_90.mdl", x, y, GetRandomReal(0, 359), 1, scale, 145))
                if id == 'B00B' then
                    call DestroyEffect(EffectSpawn("war3mapImported\\wos_1baozha_90.mdl", x, y, GetRandomReal(0, 359), 1, scale, 295))
                endif
            else
                call DestroyEffect(EffectSpawn("war3mapImported\\wos_fbt-dilie22.mdl", x, y, GetRandomReal(0, 359), 1, scale + 0.5, 1))
            endif
        endif
        if decordustcheck(d) and hpcheck <= 0 then // dust brown
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_dustbrown.mdl", x, y, GetRandomReal(0, 359), 1, 1, 1))
        endif
        if id == 'B013' then // gold bags
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_item_goldcredit.mdl", x, y, GetRandomReal(0, 359), 1, 1, 1))
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_item_goldcredit.mdl", x, y, GetRandomReal(0, 359), 1, 1, 1))
        endif
        if id == 'B01B' or id == 'B00N' then // gold bags
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_item_goldcredit.mdl", x + 180 * Cos(120 * bj_DEGTORAD), y + 180 * Sin(120 * bj_DEGTORAD), 120 + GetRandomReal(0, 359), 1, 6, 25))
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_item_goldcredit.mdl", x + 180 * Cos(240 * bj_DEGTORAD), y + 180 * Sin(240 * bj_DEGTORAD), 240 + GetRandomReal(0, 359), 1, 6, 25))
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_item_goldcredit.mdl", x + 180 * Cos(360 * bj_DEGTORAD), y + 180 * Sin(360 * bj_DEGTORAD), 360 + GetRandomReal(0, 359), 1, 6, 25))
        endif
        if id == 'B00A' then // poneglif
            if hpcheck <= 0 then
                call SetDestructableAnimationSpeed(d, 1.25)
                call DestroyEffect(EffectSpawn("war3mapImported\\wos_darkdustgroundeffect.mdl", x, y, GetRandomReal(0, 359), 1, 1, 151))
            else
                call DestroyEffect(EffectSpawn("war3mapImported\\wos_hit-juhuang1.mdl", x, y, GetRandomReal(0, 359), 1, 2.5, 61))
                call DestroyEffect(EffectSpawn("war3mapImported\\wos_T_dustgaraa2.mdl", x, y, GetRandomReal(0, 359), 0.7, 1.35, 1))
            endif
        endif
        if id == 'B00Q' or id == 'B00R' then // sand buildings
            if hpcheck <= 0 then
                call SetDestructableAnimationSpeed(d, 0.75)
                call DestroyEffect(EffectSpawn("war3mapImported\\wos_fbt-dilie22.mdl", x, y, GetRandomReal(0, 359), 1, 1.5, 1))
            endif
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_dizhen-qiquan.mdl", x, y, GetRandomReal(0, 359), 1, 1, 125))
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_dizhen-qiquan.mdl", x, y, GetRandomReal(0, 359), 1, 1, 415))
            if id == 'B00Q' then
                call DestroyEffect(EffectSpawn("war3mapImported\\wos_dizhen-qiquan.mdl", x, y, GetRandomReal(0, 359), 1, 1, 595))
            endif
        endif
        if id == 'B003' or id == 'B004' or id == 'B00Y' or id == 'B00S' then // metal hit
            if hpcheck <= 0 then
                if id == 'B00Y' or id == 'B00S' then
                    call DestroyEffect(EffectSpawn("war3mapImported\\wos_hit-juhuang1.mdl", x, y, GetRandomReal(0, 359), 1, 1.25, 45))
                endif
                if id == 'B00S' then
                    call DestroyEffect(EffectSpawn("war3mapImported\\wos_OPm (431232).mdl", x, y, 1, 1, 0.7, 1))
                    call DestroyEffect(EffectSpawn("war3mapImported\\wos_SasukeYh-41.mdl", x, y, 1, 1, 1.5, 55))
                    call DamageSource(-16)
                    call GroupDmgEff(source, x, y, 400, 100.00 + IMaxBJ(0, GetEnvironmentRoundNumber() - 1) * 25.00, 3)
                endif
                call DestroyEffect(EffectSpawn("war3mapImported\\wos_solaire_lightning_impact.mdl", x, y, GetRandomReal(0, 359), 0.4, 2.15, 51))
            endif
        endif
        if id == 'B014' or id == 'B015' or id == 'B017' then // busic
            if hpcheck > 0 then
                call DestroyEffect(EffectSpawn("war3mapImported\\wos_hit-juhuang1.mdl", x, y, GetRandomReal(0, 359), 1, 1.75, 45))
                call DestroyEffect(EffectSpawn("war3mapImported\\wos_solaire_lightning_impact.mdl", x, y, GetRandomReal(0, 359), 0.4, 2.15, 51))
            else
                call ScaleDummy(UnitSpawn(Player(PLAYER_NEUTRAL_PASSIVE), Fire_ID, x, y, 1, 1, 1.75, 45, 9), 7.5, 1.75, 0.5)
                if id == 'B014' then
                    call DamageSource(-15)
                    call GroupDmgEff(source, x, y, 500, 200.00 + IMaxBJ(0, GetEnvironmentRoundNumber() - 1) * 25.00, 5)
                    call DestroyEffect(EffectSpawn("war3mapImported\\wos_OPm (431232).mdl", x, y, 1, 1, 0.7, 1))
                    call DestroyEffect(EffectSpawn("war3mapImported\\wos_SasukeYh-41.mdl", x, y, 1, 1, 1.5, 55))
                else
                    call DamageSource(-13)
                    call GroupDmgEff(source, x, y, 500, 1000, 1)
                endif
                call DestroyEffect(EffectSpawn("war3mapImported\\wos_by_wood_effect_yuzhiboyou_unusual_fenshendabaopo_2.mdl", x, y, GetRandomReal(0, 359), 1, 2, 1))
            endif
        endif
        if id == 'B00T' then // gidrant
            if hpcheck <= 0 then
                call DamageSource(-17)
                call GroupDmgEff(source, x, y, 350, IMaxBJ(0, GetEnvironmentRoundNumber() - 1) * 25.00, 0)
                call GroupPushEff(source, x, y, 350, 350, 0.42, -1, true, 2)
                call DestroyEffect(EffectSpawn("war3mapImported\\wos_obr08 (171).mdl", x, y, GetRandomReal(0, 359), 0.75, 1.25, 1))
                call DestroyEffect(EffectSpawn("war3mapImported\\wos_LD2209 (129).mdl", x, y, GetRandomReal(0, 359), 0.4, 0.8, 1))
            endif
        endif
        if id == 'B00J' or id == 'B00K' or id == 'B00L' or id == 'B00N' or id == 'B00M' or id == 'B01B' then // red dom normal konoha and high and thin red konoha
            set k2 = 3
            set f = 800
            if id == 'B00K' then
                set k2 = 4
                set f = 1100
            endif
            if id == 'B00M' then
                set k2 = 5
                set f = 1600
            endif
            set k = 0
            loop
                exitwhen k == k2
                set scale = GetRandomReal(150, f)
                call DestroyEffect(EffectSpawn("war3mapImported\\wos_hit wave white.mdl", x, y, GetRandomReal(0, 359), 0.65, 2, scale))
                call DestroyEffect(EffectSpawn("war3mapImported\\wos_Effect Pieces.mdl", x, y, GetRandomReal(0, 359), 1, 3.25, scale - 110))
                call DestroyEffect(EffectSpawn("war3mapImported\\wos_Effect Pieces.mdl", x, y, GetRandomReal(0, 359), 1, 3.25, scale - 110))
                set k = k + 1
            endloop
            call SetDestructableAnimationSpeed(d, 1.15)
            if hpcheck <= 0 then // dust big
                call DestroyEffect(EffectSpawn("war3mapImported\\wos_shachen1.mdl", x, y, GetRandomReal(0, 359), 1, 1, 1))
            endif
        endif
            //call MyReviveDest(d,90)
    endif
endif
set trackedItem = null
set source = null
set d = null
endfunction
function decordestroyInori takes nothing returns nothing
local destructable d = GetEnumDestructable()
local integer id = GetDestructableTypeId(d)
if id == 'B01A' or id == 'B019' then // inori crystall
    call RemoveDestructable(d)
endif
set d = null
endfunction
// Round reset: damaged decor is queued in one read-only pass and restored in
// small batches over ~1.5 s, so the birth animations no longer land in one frame.
globals
    private constant real DECOR_RESTORE_PERIOD = 0.05
    private constant integer DECOR_RESTORE_TICKS = 30
    private constant integer DECOR_RESTORE_MAX = 8190
    private destructable array DecorRestoreQueue
    private integer DecorRestoreCount = 0
    private integer DecorRestoreNext = 0
    private integer DecorRestorePerTick = 1
    private timer DecorRestoreTimer = CreateTimer()
endglobals

private function DecorQueueDamaged takes nothing returns nothing
local destructable d = GetEnumDestructable()
if DecorRestoreCount < DECOR_RESTORE_MAX and GetDestructableLife(d) < GetDestructableMaxLife(d) then
    set DecorRestoreQueue[DecorRestoreCount] = d
    set DecorRestoreCount = DecorRestoreCount + 1
endif
set d = null
endfunction

private function DecorRestoreStep takes nothing returns nothing
local integer last = IMinBJ(DecorRestoreCount, DecorRestoreNext + DecorRestorePerTick)
local destructable d
local real life
local real maxLife
loop
    exitwhen DecorRestoreNext >= last
    set d = DecorRestoreQueue[DecorRestoreNext]
    set DecorRestoreQueue[DecorRestoreNext] = null
    // Removed meanwhile (Inori crystals...) or already whole: skip.
    if d != null and GetDestructableTypeId(d) != 0 then
        set life = GetDestructableLife(d)
        set maxLife = GetDestructableMaxLife(d)
        if life < maxLife then
            call DestructableRestoreLife(d, maxLife, life <= 0.405)
        endif
    endif
    set DecorRestoreNext = DecorRestoreNext + 1
endloop
set d = null
if DecorRestoreNext >= DecorRestoreCount then
    set DecorRestoreCount = 0
    set DecorRestoreNext = 0
else
    call TimerStart(DecorRestoreTimer, DECOR_RESTORE_PERIOD, false, function DecorRestoreStep)
endif
endfunction

function DecorRestore takes nothing returns nothing
local integer i = 0
// A restore still in progress is dropped: the new pass queues whatever is still damaged.
call PauseTimer(DecorRestoreTimer)
loop
    exitwhen DecorRestoreNext >= DecorRestoreCount
    set DecorRestoreQueue[DecorRestoreNext] = null
    set DecorRestoreNext = DecorRestoreNext + 1
endloop
set DecorRestoreCount = 0
set DecorRestoreNext = 0
call EnumDestructablesInRect( bj_mapInitialPlayableArea, null, function DecorQueueDamaged )
set DecorRestorePerTick = IMaxBJ(1, (DecorRestoreCount + DECOR_RESTORE_TICKS - 1) / DECOR_RESTORE_TICKS)
if DecorRestoreCount > 0 then
    call DecorRestoreStep()
endif
loop
    exitwhen i >= DecorCooldownSourceCount
    call FlushChildHashtable(DecorCooldownTable, DecorCooldownSources[i])
    set i = i + 1
endloop
set DecorCooldownSourceCount = 0
// Per-source call cache: drop it each round (dummies leave one row each).
call FlushParentHashtable(DecorCallTable)
set DecorCallTable = InitHashtable()
endfunction

private function DecorAcquireRect takes real minX, real minY, real maxX, real maxY returns rect
set DecorEnumDepth = DecorEnumDepth + 1
if DecorEnumRects[DecorEnumDepth] == null then
    set DecorEnumRects[DecorEnumDepth] = Rect(minX, minY, maxX, maxY)
else
    call SetRect(DecorEnumRects[DecorEnumDepth], minX, minY, maxX, maxY)
endif
return DecorEnumRects[DecorEnumDepth]
endfunction

private function DecorReleaseRect takes nothing returns nothing
set DecorEnumDepth = DecorEnumDepth - 1
endfunction
function PlayersMsg takes string s, real r returns nothing
local integer i = 0
loop
    exitwhen i == bj_MAX_PLAYER_SLOTS
    call DisplayTimedTextToPlayer(Player(i), 0, 0, r, s)
    set i = i + 1
endloop
endfunction
// Кто сломал блокер поезда B017 (null — никто, поезд взорвался сам). Запись снимается.
function TrainBreaker takes destructable blocker returns unit
local integer h = GetHandleId(blocker)
local unit breaker = LoadUnitHandle(TrainBreakerTable, h, 0)
call RemoveSavedHandle(TrainBreakerTable, h, 0)
if breaker != null and GetUnitTypeId(breaker) == 0 then
    set breaker = null
endif
return breaker
endfunction

// Взрыв любого поезда вешает перегрузку (элемент 5): врагам взорвавшего — от его лица,
// иначе (поезд взорвался сам или задет союзник взорвавшего) — от лица самой цели.
function TrainOverload takes unit breaker, unit u returns nothing
if breaker != null and IsUnitEnemy(u, GetOwningPlayer(breaker)) then
    call ErzaPassive(breaker, u, 5)
else
    call ErzaPassive(u, u, 5)
endif
endfunction

function DecorRemove takes unit c, real x, real y, real aoe, real dmg returns nothing
local rect enumRect
local integer h
local real now
local real dx
local real dy
    // Проверяем только корректность вызова. Общего кулдауна игрока здесь нет.
if c == null or aoe <= 0.0 then
    return
endif
set h = GetHandleId(c)
set now = DecorClockNow()
set dx = x - LoadReal(DecorCallTable, h, 1)
set dy = y - LoadReal(DecorCallTable, h, 2)
if now - LoadReal(DecorCallTable, h, 0) < 0.09 and aoe <= LoadReal(DecorCallTable, h, 3) and dmg <= LoadReal(DecorCallTable, h, 4) and dx * dx + dy * dy <= aoe * aoe * 0.09 then
    return
endif
call SaveReal(DecorCallTable, h, 0, now)
call SaveReal(DecorCallTable, h, 1, x)
call SaveReal(DecorCallTable, h, 2, y)
call SaveReal(DecorCallTable, h, 3, aoe)
call SaveReal(DecorCallTable, h, 4, dmg)
set decordmg = dmg
set decorunit = c
set decor_x = x
set decor_y = y
set decor_aoe = aoe
set enumRect = DecorAcquireRect(x - aoe, y - aoe, x + aoe, y + aoe)
call EnumDestructablesInRect(enumRect, DecorAliveCond, function decordestroy)
call DecorReleaseRect()
set enumRect = null
endfunction

private function DecorLineHit takes nothing returns nothing
    local destructable d = GetEnumDestructable()
    local integer id = GetHandleId(d)
    local real life = GetDestructableLife(d)
    local hashtable hits = DecorLineHits
    local integer key = DecorLineKey
    local real x = GetDestructableX(d)-DecorLineX
    local real y = GetDestructableY(d)-DecorLineY
    local real projection = RMaxBJ(0.0,RMinBJ(DecorLineLength,x*DecorLineCos+y*DecorLineSin))
    set x = x-projection*DecorLineCos
    set y = y-projection*DecorLineSin
    if x*x+y*y <= DecorLineRadius*DecorLineRadius and not LoadBoolean(DecorLineHits,DecorLineKey,GetHandleId(d)) then
        // Reuse the normal decor damage, drops, effects and respawn logic.
        call decordestroy()
        // A rejected hit (including the per-object cooldown) must stay eligible.
        if GetDestructableLife(d) < life then
            call SaveBoolean(hits,key,id,true)
        endif
    endif
    set hits = null
    set d = null
endfunction

function DecorRemoveLine takes unit c, real x, real y, real angle, real length, real aoe, real dmg, hashtable hits, integer key returns nothing
    local rect enumRect
    local real centerX = x+length*0.5*Cos(angle)
    local real centerY = y+length*0.5*Sin(angle)
    local real bound = aoe+length*0.5
    if c == null or aoe <= 0.0 or length < 0.0 or hits == null then
        return
    endif
    set DecorLineX = x
    set DecorLineY = y
    set DecorLineCos = Cos(angle)
    set DecorLineSin = Sin(angle)
    set DecorLineLength = length
    set DecorLineRadius = aoe
    set DecorLineHits = hits
    set DecorLineKey = key
    set decordmg = dmg
    set decorunit = c
    set decor_x = centerX
    set decor_y = centerY
    set decor_aoe = bound
    set enumRect = DecorAcquireRect(centerX-bound,centerY-bound,centerX+bound,centerY+bound)
    call EnumDestructablesInRect(enumRect,DecorAliveCond,function DecorLineHit)
    call DecorReleaseRect()
    set enumRect = null
    set DecorLineHits = null
endfunction

function DecorRemoveInori takes unit c, real x, real y, real aoe returns nothing
local rect enumRect

if aoe > 0.0 then
    set enumRect = DecorAcquireRect(x - aoe, y - aoe, x + aoe, y + aoe)
    call EnumDestructablesInRect(enumRect, null, function decordestroyInori)
    call DecorReleaseRect()
    set enumRect = null
endif
endfunction

function DecorRemove2 takes unit c, real x, real y, real aoe, real dmg returns nothing
set decor_x = x
set decor_y = y
set decor_aoe = aoe
set decordmg = dmg
set decorunit = c
call EnumDestructablesInRect(gg_rct_Arena, DecorAliveCond, function decordestroy)
endfunction
endlibrary


//Code indented using The_Witcher's Script language Aligner
//Download the newest version and report bugs at www.hiveworkshop.com
