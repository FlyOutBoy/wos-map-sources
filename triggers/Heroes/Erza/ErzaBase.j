library ErzaBase initializer ErzaOverload_TipInit uses GearSystems, ErzaQSpells
    globals
        // Hashed once at map load (was StringHash(...) on every call).
        private integer SH_ERZA_G2_ACTIVE = StringHash("erza g2 active")
        private integer SH_ERZA_G2_TYPE = StringHash("erza g2 type")
        private integer SH_E_ARMOR_ACTIVE = StringHash("e armor active")
        private integer SH_E_STACKS = StringHash("e stacks")
        private integer SH_G_ARMOR_ACTIVE = StringHash("g armor active")
        private integer SH_Q_ARMOR_ACTIVE = StringHash("q armor active")
        private integer SH_R_ARMOR_ACTIVE = StringHash("r armor active")
        private integer SH_SOUND_CD2 = StringHash("sound cd2")
        private integer SH_SOUND_CD3 = StringHash("sound cd3")
        private integer SH_SOUND_CD4 = StringHash("sound cd4")
        private integer SH_SOUND_CD5 = StringHash("sound cd5")
        private integer SH_SOUND_CD6 = StringHash("sound cd6")
        private integer SH_T_ARMOR_ACTIVE = StringHash("t armor active")
        private integer SH_W_ARMOR_ACTIVE = StringHash("w armor active")
    endglobals
    globals
//--------------------------------------Erza--------------------------------------------------------------
        integer Erza_ID = 'H00H'
        integer ErzaG_ID = 'A031'
        integer ErzaF_ID = 'A030'
        integer ErzaG2_ID = 'A049'
        integer ErzaUnitSkin_ID = 'H00H'
        real Erza_BaseScale = 1.25
        unit array Erza_12Dummy
        unit array Erza_25Dummy
//---------------Q ability-----------------------------------------------------
        integer ErzaQ_ID = 'A02V'
        integer ErzaQ_UnitSkin_ID = 'H00I'
        integer ErzaQ_ArmorStat_ID = 'A045'
        integer ErzaQ_ArmorStatHpBase = 100 // give + 100 hp when in armor at 1 lvl
        integer ErzaQ_ArmorStatHpStep = 50 // give + 100 hp when in armor for each next lvl
//---------------W ability-----------------------------------------------------
        integer ErzaW_ID = 'A02W'
        integer ErzaW_UnitSkin_ID = 'H00J'
        integer ErzaW_Regen0_ID = 'A048'
        integer ErzaW_Regen1_ID = 'A046'
        integer ErzaW_Regen2_ID = 'A043'
        integer ErzaW_Regen3_ID = 'A044'
        integer ErzaW_Regen4_ID = 'A047'
    //    real ErzaW_ArmorStatHpRegenBase = 10 // give + N hp / sec when in armor at 1 lvl
    //    real ErzaW_ArmorStatHpRegenStep = 5 // give + N hp / sec when in armor for each next lvl
//---------------E ability-----------------------------------------------------
        integer ErzaE_ID = 'A02X'
        integer ErzaE_UnitSkin_ID = 'H00K'
        real ErzaE_ArmorStatMpRegenBase = 1 // give + N mp / sec when in armor at 1 lvl
        real ErzaE_ArmorStatMpRegenStep = 0.5 // give + N mp / sec when in armor for each next lvl
        integer ErzaE_ArmorMS_LvLBase_ID = 1 // 2 = 20 ms, base bonus
        integer ErzaE_ArmorMS_LvLStep_ID = 1 // for each next lvl, base + (this * (ability lvl - 1))
//---------------R ability-----------------------------------------------------
        integer ErzaR_ID = 'A02Y'
        integer ErzaR_DummyElementalId = 'h0DI'
        unit array ErzaR_NatsuGrayDummy [10]
        integer ErzaR_UnitSkin_ID = 'H00L'
        integer ErzaR_ArmorStatHpBase = 200 // give + 100 hp when in armor at 1 lvl
        integer ErzaR_ArmorStatHpStep = 100 // give + 100 hp when in armor for each next lvl
        integer ErzaR_ArmorMS_LvLBase_ID = 3 // 2 = 20 ms, base bonus
        integer ErzaR_ArmorMS_LvLStep_ID = 1 // for each next lvl, base + (this * (ability lvl - 1))
        integer ErzaR_ArmorStatAS_ID = 'A041'
        integer ErzaR_ArmorStatEvade_ID = 'A040'
//---------------T ability-----------------------------------------------------
        integer ErzaT_ID = 'A02Z'
        integer ErzaT_UnitSkin_ID = 'H00M'
        integer ErzaT_ArmorStatHpBase = 800 // give + 100 hp when in armor at 1 lvl
        //real ErzaT_ArmorStatResistance = 12.5 // in % how much damage would be reduced, pierced by cloud
//---------------G_1 ability-----------------------------------------------------
        integer ErzaG1_UnitSkin_ID = 'H00Q'
        integer ErzaG1_ArmorStatHpBase = 1000 // give + 100 hp when in armor at 1 lvl
        //real ErzaG1_ArmorStatResistance = 10 // in % how much damage would be reduced, pierced by cloud
//---------------G_2 ability-----------------------------------------------------
        integer ErzaG2_UnitSkin_ID = 'H00R'
        integer ErzaG2_ArmorStatHpBase = 1000 // give + 100 hp when in armor at 1 lvl
//---------------Passive: Overload (09.12)-----------------------------------------
// Armor spells build a chain. Crossing an unlocked milestone heals once per chain.
        integer ErzaOverload_Level1 = 12
        integer ErzaOverload_Level2 = 25
        integer ErzaOverload_Level3 = 35
        integer ErzaOverload_Stacks1 = 6
        integer ErzaOverload_Stacks2 = 8
        integer ErzaOverload_Stacks3 = 10
        real ErzaOverload_Window = 6.0
        real ErzaOverload_MpRegen = 5.0
        real ErzaOverload_MoveSpeed1 = 7.5
        real ErzaOverload_MoveSpeed2 = 10.0
        real ErzaOverload_HpRestore = 1.25
        real ErzaOverload_CdrPerCast = 1.0
        real ErzaOverload_G2HpPerCast = 1.0 // 09.12e: % max HP per armor ability at the last milestone in Nakagami / Fairy (no cooldown cut there)
        integer ErzaOverload_FrameSlot = 7
        string ErzaOverload_Icon = "BTNHero_Erza_Icon"
        // 09.12: все цифры чёрные (цветные плохо читались), размер — KS_BuffTimer.SetText
        string ErzaOverload_ColorBase = "|cff000000"
        string ErzaOverload_Color1 = "|cff000000"
        string ErzaOverload_Color2 = "|cff000000"
        string ErzaOverload_Color3 = "|cff000000"
        unit array ErzaOverload_Unit
        private integer array ArmorSpell
        private hashtable FrenzyCooldown = InitHashtable()
        private hashtable ArmorForm = InitHashtable()
        integer array ErzaOverload_Stack
        real array ErzaOverload_Until
        integer array ErzaOverload_MsLv
        integer ErzaOverload_Active = 0
        boolean ErzaOverload_ListenerOn = false
    endglobals
   
    //----------------------------Erza-----------------------------------------------
     
    function ErzaBaseAbiBlock takes unit c, boolean b returns nothing
        local integer i = GetPlayerId(GetOwningPlayer(c))
        call SetPlayerAbilityAvailable(Player(i), ErzaQ_ID, b)
        call SetPlayerAbilityAvailable(Player(i), ErzaW_ID, b)
        call SetPlayerAbilityAvailable(Player(i), ErzaE_ID, b)
        call SetPlayerAbilityAvailable(Player(i), ErzaR_ID, b)
        call SetPlayerAbilityAvailable(Player(i), ErzaT_ID, b)
        if b == false then
            call DestroyEffect(EffectSpawn("war3mapimported\\wos_0706Red.mdl", GetUnitX(c), GetUnitY(c), 0, 1, 3.5, 110))
            call DestroyEffect(EffectSpawn("war3mapimported\\wos_mard effect 2.mdl", GetUnitX(c), GetUnitY(c), 0, 1, 1.35, 0))
        else
            if CheckCoordsInRect(gg_rct_Base, GetUnitX(c), GetUnitY(c)) == false then
                if GetRandomInt(1, 2) == 1 then
                    call MakeSound("war3mapImported\\Hero_Erza_F_Cancel")
                else
                    call MakeSound("war3mapImported\\Hero_Erza_F_Cancel2")
                endif
            endif
        endif
    endfunction
    // Armor swaps mirror the ordinary cooldown of shared slots. Remember the
    // original expiry separately so a Frenzy discount stays with its own spell.
    private function ErzaSharedRemaining takes unit c, integer id returns real
        local real remaining = BlzGetUnitAbilityCooldownRemaining(c, id)
        local integer h = GetHandleId(c)
        local real until = LoadReal(FrenzyCooldown, h, id)
        local real now
        if until > 0.0 then
            set now = TimerGetElapsed(HealRegenClock)
            if until > now and RAbsBJ(remaining - RMaxBJ(0.0, LoadReal(FrenzyCooldown, h, -id) - now)) < 0.10 then
                return until - now
            endif
            // A recast, reset or other cooldown change superseded the discount.
            call RemoveSavedReal(FrenzyCooldown, h, id)
            call RemoveSavedReal(FrenzyCooldown, h, -id)
        endif
        return remaining
    endfunction

    private function ErzaShareCooldown takes unit c, integer id, real remaining returns nothing
        local integer h = GetHandleId(c)
        if HaveSavedReal(FrenzyCooldown, h, id) then
            if RAbsBJ(ErzaSharedRemaining(c, id) - remaining) < 0.10 then
                return
            endif
            call RemoveSavedReal(FrenzyCooldown, h, id)
            call RemoveSavedReal(FrenzyCooldown, h, -id)
        endif
        call BlzStartUnitAbilityCooldown(c, id, remaining)
    endfunction

    function ErzaAbiArmorAdd takes unit c, integer id1, integer id2, integer id3, integer id4, integer id5, integer id6, boolean b, integer level returns nothing
        local integer i = GetPlayerId(GetOwningPlayer(c))
        local real cd
        local real cd2
        local real cd3
        if b == true then
            call SetPlayerAbilityAvailable(Player(i), id1, b)
            call SetPlayerAbilityAvailable(Player(i), id2, b)
            call SetPlayerAbilityAvailable(Player(i), id3, b)
            call SetPlayerAbilityAvailable(Player(i), id4, b)
            call SetPlayerAbilityAvailable(Player(i), id5, b)
            if id6 != 0 then
                call SetPlayerAbilityAvailable(Player(i), id6, b)
            endif
            if GetUnitAbilityLevel(c, id1) == 0 then
                call UnitAddAbility(c, id1)
                call UnitAddAbility(c, id2)
                call UnitAddAbility(c, id3)
                call UnitAddAbility(c, id4)
                call UnitAddAbility(c, id5)
                if id6 != 0 then
                    call UnitAddAbility(c, id6)
                    call UnitMakeAbilityPermanent(c, b, id6)
                endif
                call UnitMakeAbilityPermanent(c, b, id1)
                call UnitMakeAbilityPermanent(c, b, id2)
                call UnitMakeAbilityPermanent(c, b, id3)
                call UnitMakeAbilityPermanent(c, b, id4)
                call UnitMakeAbilityPermanent(c, b, id5)
                call SetUnitAbilityLevel(c, id1, level)
                call SetUnitAbilityLevel(c, id2, level)
                call SetUnitAbilityLevel(c, id3, level)
                call SetUnitAbilityLevel(c, id4, level)
                call SetUnitAbilityLevel(c, id5, level)
            else
                call SetUnitAbilityLevel(c, id1, level)
                call SetUnitAbilityLevel(c, id2, level)
                call SetUnitAbilityLevel(c, id3, level)
                call SetUnitAbilityLevel(c, id4, level)
                call SetUnitAbilityLevel(c, id5, level)
            endif
     //-------------------------------------------------------
            if id1 == Erza1Q_ID or id1 == Erza2Q_ID or id1 == Erza3Q_ID then
                set cd = ErzaSharedRemaining(c, Erza1Q_ID)
                set cd2 = ErzaSharedRemaining(c, Erza2Q_ID)
                set cd3 = ErzaSharedRemaining(c, Erza3Q_ID)
                if cd > 0 then
                    call ErzaShareCooldown(c, Erza2Q_ID, cd)
                    call ErzaShareCooldown(c, Erza3Q_ID, cd)
                elseif cd2 > 0 then
                    call ErzaShareCooldown(c, Erza1Q_ID, cd2)
                    call ErzaShareCooldown(c, Erza3Q_ID, cd2)
                elseif cd3 > 0 then
                    call ErzaShareCooldown(c, Erza1Q_ID, cd3)
                    call ErzaShareCooldown(c, Erza2Q_ID, cd3)
                endif
            endif
            if id4 == Erza2R_ID or id4 == Erza3R_ID then
                set cd2 = ErzaSharedRemaining(c, Erza2R_ID)
                set cd3 = ErzaSharedRemaining(c, Erza3R_ID)
                if cd2 > 0 then
                    call ErzaShareCooldown(c, Erza3R_ID, cd2)
                elseif cd3 > 0 then
                    call ErzaShareCooldown(c, Erza2R_ID, cd3)
                endif
            endif
            if id5 == Erza1T_ID or id5 == Erza2T_ID or id5 == Erza3T_ID then
                set cd = ErzaSharedRemaining(c, Erza1T_ID)
                set cd2 = ErzaSharedRemaining(c, Erza2T_ID)
                set cd3 = ErzaSharedRemaining(c, Erza3T_ID)
                if cd > 0 then
                    call ErzaShareCooldown(c, Erza2T_ID, cd)
                    call ErzaShareCooldown(c, Erza3T_ID, cd)
                elseif cd2 > 0 then
                    call ErzaShareCooldown(c, Erza1T_ID, cd2)
                    call ErzaShareCooldown(c, Erza3T_ID, cd2)
                elseif cd3 > 0 then
                    call ErzaShareCooldown(c, Erza1T_ID, cd3)
                    call ErzaShareCooldown(c, Erza2T_ID, cd3)
                endif
            endif
    //--------------R and T LoadInteger(hs,GetHandleId(c),StringHash("erza g2 type"))--------------------------------
            if id1 == Erza4Q_ID or id1 == Erza5Q_ID then
                set cd = ErzaSharedRemaining(c, Erza4Q_ID)
                set cd2 = ErzaSharedRemaining(c, Erza5Q_ID)
                if cd > 0 then
                    call ErzaShareCooldown(c, Erza5Q_ID, cd)
                elseif cd2 > 0 then
                    call ErzaShareCooldown(c, Erza4Q_ID, cd2)
                endif
            endif
            if id2 == Erza4W_ID or id2 == Erza5W_ID then
                set cd = ErzaSharedRemaining(c, Erza4W_ID)
                set cd2 = ErzaSharedRemaining(c, Erza5W_ID)
                if cd > 0 then
                    call ErzaShareCooldown(c, Erza5W_ID, cd)
                elseif cd2 > 0 then
                    call ErzaShareCooldown(c, Erza4W_ID, cd2)
                endif
            endif
            if id3 == Erza4E_ID or id3 == Erza5E_ID then
                set cd = ErzaSharedRemaining(c, Erza4E_ID)
                set cd2 = ErzaSharedRemaining(c, Erza5E_ID)
                if cd > 0 then
                    call ErzaShareCooldown(c, Erza5E_ID, cd)
                elseif cd2 > 0 then
                    call ErzaShareCooldown(c, Erza4E_ID, cd2)
                endif
            endif
            if id4 == Erza4R_ID or id4 == Erza5R_ID then
                set cd = ErzaSharedRemaining(c, Erza4R_ID)
                set cd2 = ErzaSharedRemaining(c, Erza5R_ID)
                if cd > 0 then
                    call ErzaShareCooldown(c, Erza5R_ID, cd)
                elseif cd2 > 0 then
                    call ErzaShareCooldown(c, Erza4R_ID, cd2)
                endif
            endif
            if id5 == Erza4T_ID or id5 == Erza5T_ID then
                set cd = ErzaSharedRemaining(c, Erza4T_ID)
                set cd2 = ErzaSharedRemaining(c, Erza5T_ID)
                if cd > 0 then
                    call ErzaShareCooldown(c, Erza5T_ID, cd)
                elseif cd2 > 0 then
                    call ErzaShareCooldown(c, Erza4T_ID, cd2)
                endif
            endif
    //-----------------------------------------------------------
        else
            call SetPlayerAbilityAvailable(Player(i), id1, b)
            call SetPlayerAbilityAvailable(Player(i), id2, b)
            call SetPlayerAbilityAvailable(Player(i), id3, b)
            call SetPlayerAbilityAvailable(Player(i), id4, b)
            call SetPlayerAbilityAvailable(Player(i), id5, b)
            if id6 != 0 then
                call SetPlayerAbilityAvailable(Player(i), id6, b)
            endif
        endif
    endfunction
    function ErzaF_Start takes unit c returns nothing
        local integer id = GetHandleId(c)
        local integer i = GetPlayerId(GetOwningPlayer(c))
        local integer sh1 = SH_Q_ARMOR_ACTIVE
        local integer sh2 = SH_W_ARMOR_ACTIVE
        local integer sh3 = SH_E_ARMOR_ACTIVE
        local integer sh4 = SH_R_ARMOR_ACTIVE
        local integer sh5 = SH_T_ARMOR_ACTIVE
        local integer sh6 = SH_G_ARMOR_ACTIVE
        local integer k
        local real hp = GetUnitState(c, UNIT_STATE_LIFE) / GetUnitState(c, UNIT_STATE_MAX_LIFE)
        local real cd
        local integer check = 0
        call IssueImmediateOrder(c, "stop")
        if GetUnitAbilityLevel(c, ErzaG2_ID) > 0 then
            call SetPlayerAbilityAvailable(GetOwningPlayer(c), ErzaG2_ID, true)
            call SetPlayerAbilityAvailable(GetOwningPlayer(c), ErzaG_ID, false)
        else
            call SetPlayerAbilityAvailable(GetOwningPlayer(c), ErzaG_ID, true)
        endif
        if LoadInteger(hs, id, sh1) == 1 then
            set check = 1
            call BlzSetUnitMaxHP(c, BlzGetUnitMaxHP(c) - ErzaQ_ArmorStatHpBase - (ErzaQ_ArmorStatHpStep * (GetUnitAbilityLevel(c, ErzaQ_ID) - 1)))
            call SetUnitState(c, UNIT_STATE_LIFE, GetUnitState(c, UNIT_STATE_MAX_LIFE) * hp)
            call UnitRemoveAbility(c, ErzaQ_ArmorStat_ID)
            call ErzaAbiArmorAdd(c, Erza1Q_ID, Erza1W_ID, Erza1E_ID, Erza1R_ID, Erza1T_ID, 0, false, GetUnitAbilityLevel(c, ErzaQ_ID))
            call ErzaBaseAbiBlock(c, true)
            call SaveInteger(hs, id, sh1, 0)
        elseif LoadInteger(hs, id, sh2) == 1 then
            call ErzaBaseAbiBlock(c, true)
            set check = 1
            call UnitRemoveAbility(c, ErzaW_Regen0_ID)
            call UnitRemoveAbility(c, ErzaW_Regen1_ID)
            call UnitRemoveAbility(c, ErzaW_Regen2_ID)
            call UnitRemoveAbility(c, ErzaW_Regen3_ID)
            call UnitRemoveAbility(c, ErzaW_Regen4_ID)
            //call BlzSetUnitRealField(c, UNIT_RF_HIT_POINTS_REGENERATION_RATE, BlzGetUnitRealField(c, UNIT_RF_HIT_POINTS_REGENERATION_RATE) - (ErzaW_ArmorStatHpRegenBase + (ErzaW_ArmorStatHpRegenStep * (GetUnitAbilityLevel(c, ErzaW_ID) - 1))))
            call ErzaAbiArmorAdd(c, Erza2Q_ID, Erza2W_ID, Erza2E_ID, Erza2R_ID, Erza2T_ID, 0, false, GetUnitAbilityLevel(c, ErzaW_ID))
            call SaveInteger(hs, id, sh2, 0)
        elseif LoadInteger(hs, id, sh3) == 1 then
            call ErzaBaseAbiBlock(c, true)
            set check = 1
            call AddSpellLevel(c, 'A01C', ErzaE_ArmorMS_LvLBase_ID + (ErzaE_ArmorMS_LvLStep_ID * (GetUnitAbilityLevel(c, ErzaW_ID) - 1)), false)
            call BlzSetUnitRealField(c, UNIT_RF_MANA_REGENERATION, BlzGetUnitRealField(c, UNIT_RF_MANA_REGENERATION) - (ErzaE_ArmorStatMpRegenBase + (ErzaE_ArmorStatMpRegenStep * (GetUnitAbilityLevel(c, ErzaE_ID) - 1))))
            call SaveInteger(hs, id, sh3, 0)
            call ErzaAbiArmorAdd(c, Erza3Q_ID, Erza3W_ID, Erza3E_ID, Erza3R_ID, Erza3T_ID, 0, false, GetUnitAbilityLevel(c, ErzaE_ID))
        elseif LoadInteger(hs, id, sh4) == 1 then
            call BlzSetUnitMaxHP(c, BlzGetUnitMaxHP(c) - (ErzaR_ArmorStatHpBase + (ErzaR_ArmorStatHpStep * (GetUnitAbilityLevel(c, ErzaR_ID) - 1))))
            call SetUnitState(c, UNIT_STATE_LIFE, GetUnitState(c, UNIT_STATE_MAX_LIFE) * hp)
            call AddSpellLevel(c, 'A01C', ErzaR_ArmorMS_LvLBase_ID + (ErzaR_ArmorMS_LvLStep_ID * (GetUnitAbilityLevel(c, ErzaR_ID) - 1)), false)
            call UnitRemoveAbility(c, ErzaR_ArmorStatAS_ID)
            call UnitRemoveAbility(c, ErzaR_ArmorStatEvade_ID)
            call ErzaBaseAbiBlock(c, true)
            set check = 1
            call SaveInteger(hs, id, sh4, 0)
            set k = LoadInteger(hs, GetHandleId(c), SH_E_STACKS)
            set cd = BlzGetUnitAbilityCooldown(c, Erza4E_ID, GetUnitAbilityLevel(c, Erza4E_ID) - 1)
            if k > 0 then
                call MyFlush(GetHandleId(c), SH_E_STACKS, 0, 1)
                call BlzStartUnitAbilityCooldown(c, Erza4E_ID, cd)
            endif
            call SaveInteger(hs, GetHandleId(c), SH_E_STACKS, 0)
            call ErzaAbiArmorAdd(c, Erza4Q_ID, Erza4W_ID, Erza4E_ID, Erza4R_ID, Erza4T_ID, Erza4F_ID, false, GetUnitAbilityLevel(c, ErzaR_ID))
        elseif LoadInteger(hs, id, sh5) == 1 then
            set check = 1
            call BlzSetUnitMaxHP(c, BlzGetUnitMaxHP(c) - ErzaT_ArmorStatHpBase)
            call SetUnitState(c, UNIT_STATE_LIFE, GetUnitState(c, UNIT_STATE_MAX_LIFE) * hp)
            call ErzaBaseAbiBlock(c, true)
            call SaveInteger(hs, id, sh5, 0)
            call ErzaAbiArmorAdd(c, Erza5Q_ID, Erza5W_ID, Erza5E_ID, Erza5R_ID, Erza5T_ID, Erza5F_ID, false, GetUnitAbilityLevel(c, ErzaT_ID))
        elseif LoadInteger(hs, id, sh6) == 1 then
            set check = 1
            call BlzSetUnitMaxHP(c, BlzGetUnitMaxHP(c) - ErzaT_ArmorStatHpBase)
            call SetUnitState(c, UNIT_STATE_LIFE, GetUnitState(c, UNIT_STATE_MAX_LIFE) * hp)
            call SaveInteger(hs, GetHandleId(c), SH_ERZA_G2_ACTIVE, 0)
            call ErzaBaseAbiBlock(c, true)
            call SaveInteger(hs, id, sh6, 0)
            call ErzaAbiArmorAdd(c, Erza6Q_ID, Erza6W_ID, Erza6E_ID, Erza6R_ID, Erza6T_ID, 0, false, GetUnitAbilityLevel(c, ErzaG2_ID))
            call ErzaAbiArmorAdd(c, Erza7Q_ID, Erza7W_ID, Erza7E_ID, Erza7R_ID, Erza7T_ID, 0, false, GetUnitAbilityLevel(c, ErzaG2_ID))
        endif
        // The synergy dummy belongs only to the R armor. Clear it on every
        // form exit as a safeguard against stale armor flags and repicks.
        if ErzaR_NatsuGrayDummy[i] != null then
            call RemoveUnit(ErzaR_NatsuGrayDummy[i])
            set ErzaR_NatsuGrayDummy[i] = null
        endif
        if check > 0 then
            call BlzSetUnitSkin(c, ErzaUnitSkin_ID)
            call FixAura(c)
            call DestroyEffect(AddSpecialEffectTarget("war3mapimported\\wos_[dz_spell]002_blue5.mdl", c, "origin"))
        endif
    endfunction
    function ErzaQ_Start takes unit c returns nothing
        local integer id = GetHandleId(c)
        local integer i = GetPlayerId(GetOwningPlayer(c))
        local integer sh = SH_Q_ARMOR_ACTIVE
        local real hp = GetUnitState(c, UNIT_STATE_LIFE) / GetUnitState(c, UNIT_STATE_MAX_LIFE)
        call BlzSetUnitSkin(c, ErzaQ_UnitSkin_ID)
        call FixAura(c)
        call SaveInteger(hs, id, sh, 1)
        call ErzaBaseAbiBlock(c, false)
        call Erza1ECheck_Start(c)
        if GetUnitAbilityLevel(c, ErzaG2_ID) > 0 then
            call SetPlayerAbilityAvailable(GetOwningPlayer(c), ErzaG2_ID, false)
            call SetPlayerAbilityAvailable(GetOwningPlayer(c), ErzaG_ID, true)
        endif
        call BlzSetUnitMaxHP(c, BlzGetUnitMaxHP(c) + ErzaQ_ArmorStatHpBase + (ErzaQ_ArmorStatHpStep * (GetUnitAbilityLevel(c, ErzaQ_ID) - 1)))
        call SetUnitState(c, UNIT_STATE_LIFE, GetUnitState(c, UNIT_STATE_MAX_LIFE) * hp)
        call UnitAddAbility(c, ErzaQ_ArmorStat_ID)
        call SetUnitAbilityLevel(c, ErzaQ_ArmorStat_ID, GetUnitAbilityLevel(c, ErzaQ_ID))
        if LoadInteger(hs, i, SH_SOUND_CD2) == 0 then
            call SaveInteger(hs, i, SH_SOUND_CD2, 1)
            call MyFlush(i, SH_SOUND_CD2, 0, 10)
            if GetRandomInt(1, 2) == 1 then
                call MakeSound("war3mapImported\\Hero_Erza1_Start")
            else
                call MakeSound("war3mapImported\\Hero_Erza1_Start2")
            endif
        endif
        call ErzaAbiArmorAdd(c, Erza1Q_ID, Erza1W_ID, Erza1E_ID, Erza1R_ID, Erza1T_ID, 0, true, GetUnitAbilityLevel(c, ErzaQ_ID))
    endfunction
    function ErzaW_Start takes unit c returns nothing
        local integer id = GetHandleId(c)
        local integer i = GetPlayerId(GetOwningPlayer(c))
        local integer sh = SH_W_ARMOR_ACTIVE
        //call BlzSetUnitRealField(c, UNIT_RF_HIT_POINTS_REGENERATION_RATE, BlzGetUnitRealField(c, UNIT_RF_HIT_POINTS_REGENERATION_RATE) + ErzaW_ArmorStatHpRegenBase + (ErzaW_ArmorStatHpRegenStep * (GetUnitAbilityLevel(c, ErzaW_ID) - 1)))
        if GetUnitAbilityLevel(c, ErzaW_ID) == 1 then
            call UnitAddAbility(c, ErzaW_Regen0_ID)
        elseif GetUnitAbilityLevel(c, ErzaW_ID) == 2 then
            call UnitAddAbility(c, ErzaW_Regen1_ID)
        elseif GetUnitAbilityLevel(c, ErzaW_ID) == 3 then
            call UnitAddAbility(c, ErzaW_Regen2_ID)
        elseif GetUnitAbilityLevel(c, ErzaW_ID) == 4 then
            call UnitAddAbility(c, ErzaW_Regen3_ID)
        elseif GetUnitAbilityLevel(c, ErzaW_ID) == 5 then
            call UnitAddAbility(c, ErzaW_Regen4_ID)
        endif
        if GetUnitAbilityLevel(c, ErzaG2_ID) > 0 then
            call SetPlayerAbilityAvailable(GetOwningPlayer(c), ErzaG2_ID, false)
            call SetPlayerAbilityAvailable(GetOwningPlayer(c), ErzaG_ID, true)
        endif
        call BlzSetUnitSkin(c, ErzaW_UnitSkin_ID)
        call FixAura(c)
        call SaveInteger(hs, id, sh, 1)
        call ErzaBaseAbiBlock(c, false)
        if LoadInteger(hs, i, SH_SOUND_CD3) == 0 then
            call SaveInteger(hs, i, SH_SOUND_CD3, 1)
            call MyFlush(i, SH_SOUND_CD3, 0, 10)
            call MakeSound("war3mapImported\\Hero_Erza2_Start")
        endif
        call ErzaAbiArmorAdd(c, Erza2Q_ID, Erza2W_ID, Erza2E_ID, Erza2R_ID, Erza2T_ID, 0, true, GetUnitAbilityLevel(c, ErzaW_ID))
    endfunction
    function ErzaE_Start takes unit c returns nothing
        local integer id = GetHandleId(c)
        local integer i = GetPlayerId(GetOwningPlayer(c))
        local integer sh = SH_E_ARMOR_ACTIVE
        call BlzSetUnitSkin(c, ErzaE_UnitSkin_ID)
        call FixAura(c)
        call SaveInteger(hs, id, sh, 1)
        call AddSpellLevel(c, 'A01C', ErzaE_ArmorMS_LvLBase_ID + (ErzaE_ArmorMS_LvLStep_ID * (GetUnitAbilityLevel(c, ErzaW_ID) - 1)), true)
        call BlzSetUnitRealField(c, UNIT_RF_MANA_REGENERATION, BlzGetUnitRealField(c, UNIT_RF_MANA_REGENERATION) + (ErzaE_ArmorStatMpRegenBase + (ErzaE_ArmorStatMpRegenStep * (GetUnitAbilityLevel(c, ErzaE_ID) - 1))))
        call ErzaBaseAbiBlock(c, false)
        if LoadInteger(hs, i, SH_SOUND_CD4) == 0 then
            call SaveInteger(hs, i, SH_SOUND_CD4, 1)
            call MyFlush(i, SH_SOUND_CD4, 0, 10)
            call MakeSound("war3mapImported\\Hero_Erza3_Start")
        endif
        if GetUnitAbilityLevel(c, ErzaG2_ID) > 0 then
            call SetPlayerAbilityAvailable(GetOwningPlayer(c), ErzaG2_ID, false)
            call SetPlayerAbilityAvailable(GetOwningPlayer(c), ErzaG_ID, true)
        endif
        call ErzaAbiArmorAdd(c, Erza3Q_ID, Erza3W_ID, Erza3E_ID, Erza3R_ID, Erza3T_ID, 0, true, GetUnitAbilityLevel(c, ErzaE_ID))
    endfunction
    function ErzaR_Start takes unit c returns nothing
        local integer id = GetHandleId(c)
        local integer i = GetPlayerId(GetOwningPlayer(c))
        local integer sh = SH_R_ARMOR_ACTIVE
        local integer stacks = 3 - LoadInteger(hs, GetHandleId(c), SH_E_STACKS)
        local real hp = GetUnitState(c, UNIT_STATE_LIFE) / GetUnitState(c, UNIT_STATE_MAX_LIFE)
        local real x = GetUnitX(c)
        local real y = GetUnitY(c)
        local group g = CreateGroup()
        local unit u = null
        local integer k2 = 0
        local integer k3 = 0
        call GroupEnumUnitsInRange(g, x, y, 1800, NoDecor_Cond)
        loop
            set u = FirstOfGroup(g)
            exitwhen u == null
            if IsUnitAlly(u, GetOwningPlayer(c)) and GetWidgetLife(u) > 0.405 and not IsUnitType(u, UNIT_TYPE_DEAD) and not IsUnitHidden(u) then
                if GetUnitTypeId(u) == Gray_ID1 or GetUnitTypeId(u) == Gray_ID2 then
                    set k2 = k2 + 1
                endif
                if GetUnitTypeId(u) == Natsu_ID then
                    set k3 = k3 + 1
                endif
            endif
            call GroupRemoveUnit(g, u)
        endloop
        if k2 > 0 and k3 > 0 then
            if ErzaR_NatsuGrayDummy[i] == null then
                set ErzaR_NatsuGrayDummy[i] = CreateUnit(GetOwningPlayer(c), ErzaR_DummyElementalId, x, y, 0)
            endif
        else
            if ErzaR_NatsuGrayDummy[i] != null then
                call RemoveUnit(ErzaR_NatsuGrayDummy[i])
                set ErzaR_NatsuGrayDummy[i] = null
            endif
        endif
        if GetUnitAbilityLevel(c, ErzaG2_ID) > 0 then
            call SetPlayerAbilityAvailable(GetOwningPlayer(c), ErzaG2_ID, false)
        else
            call SetPlayerAbilityAvailable(GetOwningPlayer(c), ErzaG_ID, false)
        endif
        call BlzSetUnitMaxHP(c, BlzGetUnitMaxHP(c) + (ErzaR_ArmorStatHpBase + (ErzaR_ArmorStatHpStep * (GetUnitAbilityLevel(c, ErzaR_ID) - 1))))
        call SetUnitState(c, UNIT_STATE_LIFE, GetUnitState(c, UNIT_STATE_MAX_LIFE) * hp)
        call AddSpellLevel(c, 'A01C', ErzaR_ArmorMS_LvLBase_ID + (ErzaR_ArmorMS_LvLStep_ID * (GetUnitAbilityLevel(c, ErzaR_ID) - 1)), true)
        call UnitAddAbility(c, ErzaR_ArmorStatAS_ID)
        call SetUnitAbilityLevel(c, ErzaR_ArmorStatAS_ID, GetUnitAbilityLevel(c, ErzaR_ID))
        call UnitAddAbility(c, ErzaR_ArmorStatEvade_ID)
        call SetPlayerAbilityAvailable(GetOwningPlayer(c), ErzaR_ArmorStatEvade_ID, false)
        call BlzSetUnitSkin(c, ErzaR_UnitSkin_ID)
        call FixAura(c)
        call SaveInteger(hs, id, sh, 1)
        call BlzSetAbilityIcon(Erza4E_ID, "ReplaceableTextures\\CommandButtons\\BTNHero_Erza4_E.blp")
        call ErzaBaseAbiBlock(c, false)
        if LoadInteger(hs, i, SH_SOUND_CD5) == 0 then
            call SaveInteger(hs, i, SH_SOUND_CD5, 1)
            call MyFlush(i, SH_SOUND_CD5, 0, 10)
            if GetRandomInt(1, 2) == 1 then
                call MakeSound("war3mapImported\\Hero_Erza4_Start")
            else
                call MakeSound("war3mapImported\\Hero_Erza4_Start2")
            endif
        endif
        if GetHeroLevel(c)>=25 then 
        call Erza4F_Start(c)
        endif
        call ErzaAbiArmorAdd(c, Erza4Q_ID, Erza4W_ID, Erza4E_ID, Erza4R_ID, Erza4T_ID, Erza4F_ID, true, GetUnitAbilityLevel(c, ErzaR_ID))
        call DestroyGroup(g)
        set g = null
        set u = null
    endfunction
    function ErzaT_Start takes unit c returns nothing
        local integer id = GetHandleId(c)
        local integer i = GetPlayerId(GetOwningPlayer(c))
        local integer sh = SH_T_ARMOR_ACTIVE
        local real hp = GetUnitState(c, UNIT_STATE_LIFE) / GetUnitState(c, UNIT_STATE_MAX_LIFE)
        call BlzSetUnitSkin(c, ErzaT_UnitSkin_ID)
        call FixAura(c)
        call SaveInteger(hs, id, sh, 1)
        call BlzSetUnitMaxHP(c, BlzGetUnitMaxHP(c) + ErzaT_ArmorStatHpBase)
        call SetUnitState(c, UNIT_STATE_LIFE, GetUnitState(c, UNIT_STATE_MAX_LIFE) * hp)
        call ErzaBaseAbiBlock(c, false)
        if LoadInteger(hs, i, SH_SOUND_CD6) == 0 then
            call SaveInteger(hs, i, SH_SOUND_CD6, 1)
            call MyFlush(i, SH_SOUND_CD6, 0, 8)
            if GetRandomInt(1, 2) == 1 then
                call MakeSound("war3mapImported\\Hero_Erza5_Start")
            else
                call MakeSound("war3mapImported\\Hero_Erza5_Start2")
            endif
        endif
        if GetUnitAbilityLevel(c, ErzaG2_ID) > 0 then
            call SetPlayerAbilityAvailable(GetOwningPlayer(c), ErzaG2_ID, false)
        else
            call SetPlayerAbilityAvailable(GetOwningPlayer(c), ErzaG_ID, false)
        endif
        call ErzaAbiArmorAdd(c, Erza5Q_ID, Erza5W_ID, Erza5E_ID, Erza5R_ID, Erza5T_ID, Erza5F_ID, true, GetUnitAbilityLevel(c, ErzaT_ID))
        if GetHeroLevel(c)>= 25 then 
        call Erza5Pas_Start(c, 0)
        endif
    endfunction
    function ErzaG2_Start takes unit c returns nothing
        local integer id = GetHandleId(c)
        local integer i = GetPlayerId(GetOwningPlayer(c))
        local integer k = 0
        local integer sh = SH_G_ARMOR_ACTIVE
        local real hp = GetUnitState(c, UNIT_STATE_LIFE) / GetUnitState(c, UNIT_STATE_MAX_LIFE)
            call SaveInteger(hs, GetHandleId(c), SH_ERZA_G2_ACTIVE, 1)
            call Erza6G_Start(c)
            if GetUnitAbilityLevel(c, ErzaG2_ID) > 0 then
            call SetPlayerAbilityAvailable(GetOwningPlayer(c), ErzaG2_ID, false)            
            call SetPlayerAbilityAvailable(GetOwningPlayer(c), ErzaG_ID, true)
        else
            call SetPlayerAbilityAvailable(GetOwningPlayer(c), ErzaG_ID, false)
        endif
        if LoadInteger(hs, GetHandleId(c), SH_ERZA_G2_TYPE) == 1 then
            call BlzSetUnitSkin(c, ErzaG1_UnitSkin_ID)
            call FixAura(c)
            call SaveInteger(hs, id, sh, 1)
            call BlzSetUnitMaxHP(c, BlzGetUnitMaxHP(c) + ErzaT_ArmorStatHpBase)
            call SetUnitState(c, UNIT_STATE_LIFE, GetUnitState(c, UNIT_STATE_MAX_LIFE) * hp)
            call ErzaBaseAbiBlock(c, false)
            call MakeSound("war3mapImported\\Hero_Erza6_G3")
            if LoadInteger(hs, i, SH_SOUND_CD6) == 0 then
                call SaveInteger(hs, i, SH_SOUND_CD6, 1)
                call MyFlush(i, SH_SOUND_CD6, 0, 0.1)
                call MakeSound("war3mapImported\\Hero_Erza6_Enter")
            endif
            call DestroyEffect(EffectSpawn("war3mapImported\\wos_123 (383)_yell.mdl", GetUnitX(c), GetUnitY(c), GetRandomReal(0, 359), 1.35, 0.7, 1))
            set k = 0
            loop
                exitwhen k == 6
                call DestroyEffect(EffectSpawn("war3mapImported\\wos_darkdustgroundeffect2fast.mdl", GetUnitX(c) + 390 * Cos(k * 60 * bj_DEGTORAD), GetUnitY(c) + 390 * Sin(k * 60 * bj_DEGTORAD), GetRandomReal(0, 359), 1, 2.5, 115))
                set k = k + 1
            endloop
            call ErzaAbiArmorAdd(c, Erza6Q_ID, Erza6W_ID, Erza6E_ID, Erza6R_ID, Erza6T_ID, 0, true, GetUnitAbilityLevel(c, ErzaG2_ID))
        else
            call ErzaAbiArmorAdd(c, Erza7Q_ID, Erza7W_ID, Erza7E_ID, Erza7R_ID, Erza7T_ID, 0, true, GetUnitAbilityLevel(c, ErzaG2_ID))
            call DestroyEffect(EffectSpawn("war3mapimported\\wos_JY-ZK_BM_Mine blasting-Lv-075.mdl", GetUnitX(c), GetUnitY(c), GetRandomReal(0, 359), 1.1, 1.75, 1))
            call BlzSetUnitSkin(c, ErzaG2_UnitSkin_ID)
            call FixAura(c)
            call SaveInteger(hs, id, sh, 1)
            call BlzSetUnitMaxHP(c, BlzGetUnitMaxHP(c) + ErzaT_ArmorStatHpBase)
            call SetUnitState(c, UNIT_STATE_LIFE, GetUnitState(c, UNIT_STATE_MAX_LIFE) * hp)
            call ErzaBaseAbiBlock(c, false)
            call MakeSound("war3mapImported\\Hero_Erza6_G3")
            if LoadInteger(hs, i, SH_SOUND_CD6) == 0 then
                call SaveInteger(hs, i, SH_SOUND_CD6, 1)
                call MyFlush(i, SH_SOUND_CD6, 0, 0.1)
                call MakeSound("war3mapImported\\Hero_Erza7_Enter")
            endif
        endif
        if GetUnitAbilityLevel(c, ErzaG2_ID) > 0 then
            call SetPlayerAbilityAvailable(GetOwningPlayer(c), ErzaG2_ID, false)
        else
            call SetPlayerAbilityAvailable(GetOwningPlayer(c), ErzaG_ID, false)
        endif
    endfunction



    // 09.12: the Requip Frenzy part of the F tooltip is built from the ErzaOverload_* constants (JSON text is replaced).

    private function ErzaOverload_Num takes real x returns string

        if x - I2R(R2I(x)) == 0.0 then

            return I2S(R2I(x))

        endif

        return R2SW(x, 1, 2)

    endfunction



    private function ErzaOverload_TipText takes nothing returns string

        local string s = "|cffffcc00Requip Frenzy (passive, level " + I2S(ErzaOverload_Level1) + "+)|r: every ability used inside an armor (not entering or leaving an armor) gives a stack; you have " + ErzaOverload_Num(ErzaOverload_Window) + " sec to use the next one (the timer waits while Erza is paused by a spell) or all stacks are lost."

        set s = s + "\nOn reaching each unlocked milestone, restore " + ErzaOverload_Num(ErzaOverload_HpRestore) + "% max HP once per chain."
        set s = s + "\n|cff33ff33Lv " + I2S(ErzaOverload_Level1) + ", " + I2S(ErzaOverload_Stacks1) + " stacks|r: +" + ErzaOverload_Num(ErzaOverload_MoveSpeed1) + "% movement speed and +" + ErzaOverload_Num(ErzaOverload_MpRegen) + "% mana regeneration while the chain lasts."
        set s = s + "\n|cffff9900Lv " + I2S(ErzaOverload_Level2) + ", " + I2S(ErzaOverload_Stacks2) + " stacks|r: movement speed increases to +" + ErzaOverload_Num(ErzaOverload_MoveSpeed2) + "%."
        set s = s + "\n|cffff2020Lv " + I2S(ErzaOverload_Level3) + ", " + I2S(ErzaOverload_Stacks3) + " stacks|r: each armor ability cuts the remaining cooldown of the other abilities in the same armor by " + ErzaOverload_Num(ErzaOverload_CdrPerCast) + " sec."
        set s = s + " In |cffffcc00Nakagami|r / |cffffcc00Fairy|r armor it restores " + ErzaOverload_Num(ErzaOverload_G2HpPerCast) + "% max HP instead."
        return s

    endfunction



    private function ErzaOverload_TipReplace takes string old returns string

        local string mark = "|cffffcc00Requip Frenzy"

        local integer n = StringLength(old)

        local integer m = StringLength(mark)

        local integer i = 0

        loop

            exitwhen i + m > n

            if SubString(old, i, i + m) == mark then

                return SubString(old, 0, i) + ErzaOverload_TipText()

            endif

            set i = i + 1

        endloop

        return old + "\n\n" + ErzaOverload_TipText()

    endfunction



    // Six slots per armor. A zero slot is unused or has no cast cooldown.
    private function RegisterArmorSpell takes integer form, integer slot, integer id returns nothing
        set ArmorSpell[form * 6 + slot] = id
        call SaveInteger(ArmorForm, 0, id, form)
    endfunction

    private function ErzaOverload_TipInit takes nothing returns nothing

        call RegisterArmorSpell(1, 0, Erza1Q_ID)
        call RegisterArmorSpell(1, 1, Erza1W_ID)
        call RegisterArmorSpell(1, 3, Erza1R_ID)
        call RegisterArmorSpell(1, 4, Erza1T_ID)
        call RegisterArmorSpell(2, 0, Erza2Q_ID)
        call RegisterArmorSpell(2, 1, Erza2W_ID)
        call RegisterArmorSpell(2, 2, Erza2E_ID)
        call RegisterArmorSpell(2, 3, Erza2R_ID)
        call RegisterArmorSpell(2, 4, Erza2T_ID)
        call RegisterArmorSpell(3, 0, Erza3Q_ID)
        call RegisterArmorSpell(3, 1, Erza3W_ID)
        call RegisterArmorSpell(3, 2, Erza3E_ID)
        call RegisterArmorSpell(3, 3, Erza3R_ID)
        call RegisterArmorSpell(3, 4, Erza3T_ID)
        call RegisterArmorSpell(4, 0, Erza4Q_ID)
        call RegisterArmorSpell(4, 1, Erza4W_ID)
        call RegisterArmorSpell(4, 2, Erza4E_ID)
        call RegisterArmorSpell(4, 3, Erza4R_ID)
        call RegisterArmorSpell(4, 4, Erza4T_ID)
        call RegisterArmorSpell(4, 5, Erza4F_ID)
        call RegisterArmorSpell(5, 0, Erza5Q_ID)
        call RegisterArmorSpell(5, 1, Erza5W_ID)
        call RegisterArmorSpell(5, 2, Erza5E_ID)
        call RegisterArmorSpell(5, 3, Erza5R_ID)
        call RegisterArmorSpell(5, 4, Erza5T_ID)
        call RegisterArmorSpell(5, 5, Erza5F_ID)
        call RegisterArmorSpell(6, 0, Erza6Q_ID)
        call RegisterArmorSpell(6, 1, Erza6W_ID)
        call RegisterArmorSpell(6, 2, Erza6E_ID)
        call RegisterArmorSpell(6, 3, Erza6R_ID)
        call RegisterArmorSpell(6, 4, Erza6T_ID)
        call RegisterArmorSpell(7, 0, Erza7Q_ID)
        call RegisterArmorSpell(7, 1, Erza7W_ID)
        call RegisterArmorSpell(7, 2, Erza7E_ID)
        call RegisterArmorSpell(7, 3, Erza7R_ID)
        call RegisterArmorSpell(7, 4, Erza7T_ID)
        call BlzSetAbilityExtendedTooltip(ErzaF_ID, ErzaOverload_TipReplace(BlzGetAbilityExtendedTooltip(ErzaF_ID, 0)), 0)

        call BlzSetAbilityResearchExtendedTooltip(ErzaF_ID, ErzaOverload_TipReplace(BlzGetAbilityResearchExtendedTooltip(ErzaF_ID, 0)), 0)

    endfunction



    //==================== Passive: Overload (09.12) ====================
    // Способность внутри брони (вход в броню Q/W/E/R/T/G2 и выход F не считаются).
    private function ErzaOverload_Cdr takes unit c, integer form, integer castId, real sec returns nothing
        local integer slot = form * 6
        local integer endSlot = slot + 6
        local integer id
        local real remaining
        local real now = TimerGetElapsed(HealRegenClock)
        local integer h = GetHandleId(c)
        loop
            exitwhen slot == endSlot
            set id = ArmorSpell[slot]
            if id != 0 and id != castId and GetUnitAbilityLevel(c, id) > 0 then
                set remaining = BlzGetUnitAbilityCooldownRemaining(c, id)
                if remaining > 0.0 then
                    if form <= 5 then
                        call SaveReal(FrenzyCooldown, h, id, now + ErzaSharedRemaining(c, id))
                        call SaveReal(FrenzyCooldown, h, -id, now + RMaxBJ(0.0, remaining - sec))
                    endif
                    if remaining <= sec then
                        call BlzEndUnitAbilityCooldown(c, id)
                    else
                        call BlzStartUnitAbilityCooldown(c, id, remaining - sec)
                    endif
                endif
            endif
            set slot = slot + 1
        endloop
    endfunction

    private function ErzaOverload_Text takes integer n returns string
        if n == ErzaOverload_Stacks3 then
            return ErzaOverload_Color3 + I2S(n) + "|r"
        elseif n == ErzaOverload_Stacks2 then
            return ErzaOverload_Color2 + I2S(n) + "|r"
        elseif n == ErzaOverload_Stacks1 then
            return ErzaOverload_Color1 + I2S(n) + "|r"
        endif
        return ErzaOverload_ColorBase + I2S(n) + "|r"
    endfunction

    private function ErzaOverload_Apply takes integer pid, unit c, real msPct returns nothing
        local integer lv = 0
        if msPct > 0.0 then
            call SaveReal(hs, GetHandleId(c), SH_ERZA_OVERLOAD_MPREGEN, ErzaOverload_MpRegen)
            set lv = IMaxBJ(1, R2I(GetUnitDefaultMoveSpeed(c)*msPct/100.0/10.0 + 0.5))
        else
            call RemoveSavedReal(hs, GetHandleId(c), SH_ERZA_OVERLOAD_MPREGEN)
        endif
        if lv != ErzaOverload_MsLv[pid] then
            if ErzaOverload_MsLv[pid] > 0 then
                call AddSpellLevel(c, 'A01C', ErzaOverload_MsLv[pid], false)
            endif
            if lv > 0 then
                call AddSpellLevel(c, 'A01C', lv, true)
            endif
            set ErzaOverload_MsLv[pid] = lv
        endif
    endfunction

    private function ErzaOverload_End takes integer pid returns nothing
        local unit c = ErzaOverload_Unit[pid]
        if c != null then
            call ErzaOverload_Apply(pid, c, 0.0)
            call MyFrameTimed(c, 0.0, ErzaOverload_Icon, ErzaOverload_FrameSlot)
            set ErzaOverload_Unit[pid] = null
            set ErzaOverload_Active = ErzaOverload_Active - 1
            if ErzaOverload_Active == 0 then
                call GearTimer03Release()
            endif
        endif
        set ErzaOverload_Stack[pid] = 0
        set c = null
    endfunction

    // Общий тик 0.03: окно истекло, Эрза умерла или пропала — стаки и бафф снимаются.
    private function ErzaOverload_Listener03 takes nothing returns boolean
        local integer pid = 0
        local unit c
        if ErzaOverload_Active <= 0 then
            return false
        endif
        loop
            exitwhen pid > 11
            set c = ErzaOverload_Unit[pid]
            if c != null then
                // 09.12: пока Эрза на паузе (анимация способности), окно продлевается — стаки не сгорают
                if IsUnitPaused(c) and GetUnitTypeId(c) != 0 then
                    set ErzaOverload_Until[pid] = ErzaOverload_Until[pid] + 0.03
                endif
                if GetUnitTypeId(c) == 0 or IsUnitType(c, UNIT_TYPE_DEAD) or ErzaOverload_Until[pid] <= TimerGetElapsed(HealRegenClock) then
                    call ErzaOverload_End(pid)
                endif
            endif
            set pid = pid + 1
        endloop
        set c = null
        return false
    endfunction

    // Вызывается из CastCheck для каждой способности брони.
    function ErzaOverload_OnCast takes unit c, integer id returns nothing
        local integer pid = GetPlayerId(GetOwningPlayer(c))
        local integer lvl = GetHeroLevel(c)
        local integer cap = ErzaOverload_Stacks1
        local integer n
        local integer previous
        local integer form = LoadInteger(ArmorForm, 0, id)
        if form == 0 or lvl < ErzaOverload_Level1 or pid > 11 or IsUnitIllusion(c) then
            return
        endif
        call RemoveSavedReal(FrenzyCooldown, GetHandleId(c), id)
        call RemoveSavedReal(FrenzyCooldown, GetHandleId(c), -id)
        if lvl >= ErzaOverload_Level3 then
            set cap = ErzaOverload_Stacks3
        elseif lvl >= ErzaOverload_Level2 then
            set cap = ErzaOverload_Stacks2
        endif
        if ErzaOverload_Unit[pid] != null and ErzaOverload_Unit[pid] != c then
            call ErzaOverload_End(pid)
        endif
        if ErzaOverload_Unit[pid] == null then
            set ErzaOverload_Unit[pid] = c
            set ErzaOverload_Stack[pid] = 0
            set ErzaOverload_Active = ErzaOverload_Active + 1
            if ErzaOverload_Active == 1 then
                call GearTimer03Acquire()
            endif
            if not ErzaOverload_ListenerOn then
                set ErzaOverload_ListenerOn = true
                call TriggerAddCondition(GearTimer03Listeners, Condition(function ErzaOverload_Listener03))
            endif
        endif
        set previous = ErzaOverload_Stack[pid]
        set n = IMinBJ(previous + 1, cap)
        set ErzaOverload_Stack[pid] = n
        set ErzaOverload_Until[pid] = TimerGetElapsed(HealRegenClock) + ErzaOverload_Window
        if n > previous and (n == ErzaOverload_Stacks1 or n == ErzaOverload_Stacks2 or n == ErzaOverload_Stacks3) then
            call SetHpCurrent(c, GetUnitState(c, UNIT_STATE_MAX_LIFE)*ErzaOverload_HpRestore/100.0)
            if n == ErzaOverload_Stacks1 then
                call ErzaOverload_Apply(pid, c, ErzaOverload_MoveSpeed1)
            elseif n == ErzaOverload_Stacks2 then
                call ErzaOverload_Apply(pid, c, ErzaOverload_MoveSpeed2)
            endif
        endif
        if lvl >= ErzaOverload_Level3 and n >= ErzaOverload_Stacks3 then
            if form >= 6 then
                // 09.12e: Nakagami (6) / Fairy (7) armor: max HP instead of the cooldown cut.
                call SetHpCurrent(c, GetUnitState(c, UNIT_STATE_MAX_LIFE)*ErzaOverload_G2HpPerCast/100.0)
            else
                call ErzaOverload_Cdr(c, form, id, ErzaOverload_CdrPerCast)
            endif
        endif
        call MyFrameTimedText(c, ErzaOverload_Window, ErzaOverload_Icon, ErzaOverload_FrameSlot, ErzaOverload_Text(n))
        call MyFrameTimedPauseCount(c, ErzaOverload_FrameSlot, true) // 09.12: полоска стоит в паузе, как и окно
    endfunction
endlibrary


//Code indented using The_Witcher's Script language Aligner
//Download the newest version and report bugs at www.hiveworkshop.com
