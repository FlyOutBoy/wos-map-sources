library MinatoSpells initializer InitMinatoSpells uses GearSystems
//==========================================================================================
// Minato Namikaze — TEST hero (draft 2026-12-11, written outside the repo, NOT compiled).
// Style: test_map/heroes/Crocodile.j + Frostnova.j. One core loop on GearTimer03Listeners
// (Condition, lazy, returns false), private structs <Hero><Slot>_KS + public <Hero><Slot>_Start,
// damage only via dmgphys/dmgmag + DamageSource, checks via SpellBool/SpellBoolCaster.
// No TriggerEvaluate / TriggerExecute / ExecuteFunc in this file.
// Rawcodes below are PLACEHOLDERS (checked free in object-data on 2026-12-11) — confirm before use.
//==========================================================================================
    globals
//================================ Minato Core ========================================
        integer Minato_ID = 'H0MN'
        private hashtable MinatoTable = InitHashtable()
        private constant integer MinatoCore_DataKey = 0
        private constant real MinatoPeriod = 0.03
        private boolean MinatoListenerOn = false
        private real MinatoClock = 0.0 // own clock, advanced by the core loop
        private group MinatoScanGroup = null
        string MinatoSoundPath = "war3mapImported\\Hero_Minato_" // voice lines: Hero_Minato_<Slot>[_2]
        real Minato_CloneRange = 2500.0 // clone copies a cast only inside this range
        real Minato_ComboWindow = 2.0   // W+Q and E+W+R windows (sec)

//================================ Minato Mark (kunai / seal) ===========================
        integer MinatoMark_Buff_ID = 'BM00' // visual buff, target art = kunai mark (optional)
        string MinatoMark_UnitModel = "war3mapImported\\wos_Minato_SealMark.mdx" // Minato FX: seal with kunai over the target
        string MinatoMark_GroundModel = "war3mapImported\\wos_Minato_Kunai_Ground.mdx" // NEW: three-pronged kunai stuck in ground
        string MinatoMark_SealModel = "war3mapImported\\wos_Minato_SealG.mdx" // Minato FX: ground seal circle (G), attach "origin"
        real MinatoMark_GroundScale = 1.0

//================================ Minato Q — Flying Raijin kunai =======================
        integer MinatoQ_ID = 'AM00'
        integer MinatoQ2_ID = 'AM01'
        real MinatoQ_Range = 1100.0
        real MinatoQ_Speed = 60.0          // per 0.03 tick (2000/s)
        real MinatoQ_HitAoe = 90.0
        real MinatoQ_DamageAgiBase = 1.2
        real MinatoQ_DamageAgiStep = 0.3
        real MinatoQ_MarkBase = 5.0        // 5 / 6.25 / 7.5 / 8.75 / 10 sec
        real MinatoQ_MarkStep = 1.25
        integer MinatoQ_GroundLevel = 5    // from this level a missed kunai stays at the target point
        real MinatoQ_GroundDuration = 35.0 // 30-40 sec in the concept
        boolean MinatoQ_GroundOnHitToo = false // OPEN QUESTION: also leave a ground kunai when it hit someone
        real MinatoQ_CastTime = 0.18
        string MinatoQ_Model = "war3mapImported\\wos_Minato_Kunai_Fly.mdx" // NEW: flying three-pronged kunai
        real MinatoQ_ModelScale = 0.9
        real MinatoQ_Height = 60.0
        boolean MinatoQ2_ConsumeGround = true // Minato picks the ground kunai up after teleport
        real MinatoQ2_BehindOffset = 70.0
        string MinatoFlash_Model = "war3mapImported\\wos_Minato_Flash.mdx" // Minato FX: flash + pillar + formula ring
        string MinatoFlash2_Model = "" // second flash off: wos_Minato_Flash has its own ring ("war3mapImported\\wos_0713.mdl" in MAIN)

//================================ Minato W — Rasengan ==================================
        integer MinatoW_ID = 'AM02'
        integer MinatoW2_ID = 'AM03'
        real MinatoW_CastTime = 0.24
        real MinatoW_Aoe = 200.0
        real MinatoW_DamageAgiBase = 2.0
        real MinatoW_DamageAgiStep = 0.5
        real MinatoW_Knockback = 220.0
        real MinatoW_Stun = 0.5
        real MinatoW2_Window = 3.0          // W2 replaces W for this long after W
        real MinatoW2_Range = 700.0
        integer MinatoW2_InstantLevel = 5   // W2 without windup from this level
        real MinatoW2_DamageFactor = 0.8
        string MinatoW_HandModel = "war3mapImported\\wos_Minato_Rasengan.mdx" // NEW: small blue spiralling sphere
        string MinatoW_HitModel = "war3mapImported\\wos_Minato_RasenganHit.mdx" // Minato FX: built for z=40, scale = AoE/200
        real MinatoW_HandScale = 0.55

//================================ Minato E — Shadow Clone ==============================
        integer MinatoE_ID = 'AM04'        // native illusion ability on self (AIil-based), script finds the clone
        real MinatoE_CloneDamageBase = 30.0 // % of Minato's damage for copied casts: 30/35/40/45/50
        real MinatoE_CloneDamageStep = 5.0
        real MinatoE_SearchTime = 0.15
        integer MinatoE_MaxClones = 1
        string MinatoE_Smoke = "war3mapImported\\wos_Minato_ShadowClonePoof.mdx" // Minato FX: white smoke poof, 0.9 s

//================================ Minato R — Combination attack ========================
        integer MinatoR_ID = 'AM05'
        real MinatoR_Range = 600.0
        integer MinatoR_Hits = 4
        real MinatoR_HitInterval = 0.15
        real MinatoR_HitAgi = 0.6
        real MinatoR_FinalAgiBase = 2.0
        real MinatoR_FinalAgiStep = 0.5
        real MinatoR_Stun = 1.0
        real MinatoR_CloneOffset = 120.0
        real MinatoRasenSenkou_Factor = 1.8 // E+W+R combo multiplier for the final hit
        real MinatoRasenSenkou_Stun = 1.5
        real MinatoRasenSenkou_Aoe = 350.0

//================================ Minato T — Kurama Chakra Mode =========================
        integer MinatoT_ID = 'AM06'
        integer MinatoTQ_ID = 'AM07'
        integer MinatoTW_ID = 'AM08'
        integer MinatoTE_ID = 'AM09'
        integer MinatoTR_ID = 'AM0A'
        integer MinatoTT_ID = 'AM0B'
        real MinatoT_Duration = 15.0
        real MinatoT_DamageBonus = 0.15 // +15% outgoing damage while in mode (DmgSys hook)
        string MinatoT_AuraModel = "war3mapImported\\wos_Minato_KuramaCloak.mdx" // NEW: orange-gold cloak, black markings
        string MinatoT_AuraFallback = "war3mapImported\\wos_KusanagiAuraFire.mdx" // existing, until the new one exists
        integer MinatoTQ_Kunai = 3
        real MinatoTQ_Spread = 0.26 // rad between kunai
        real MinatoTW_Range = 900.0
        real MinatoTW_Aoe = 320.0
        real MinatoTW_DamageAgiBase = 3.0
        real MinatoTW_DamageAgiStep = 0.6
        integer MinatoTE_MaxClones = 2
        integer MinatoTR_Hits = 6
        real MinatoTR_Factor = 1.5
        real MinatoTT_ChannelTime = 1.2
        real MinatoTT_Speed = 36.0 // per tick (1200/s)
        real MinatoTT_Range = 1500.0
        real MinatoTT_Aoe = 450.0
        real MinatoTT_DamageAgiBase = 8.0
        real MinatoTT_DamageAgiStep = 2.0
        real MinatoTT_Stun = 1.0
        string MinatoTT_Model = "war3mapImported\\wos_Minato_Bijuudama.mdx" // NEW: black-purple sphere with dark ring
        string MinatoTT_Fallback = "war3mapImported\\wos_blacksphereexp.mdx" // existing
        string MinatoTT_Explosion = "war3mapImported\\wos_Minato_BijuudamaExplosion.mdx" // Minato FX: scale = AoE/250, 1.7 s

//================================ Minato G — Hiraishin Fuuinjutsu ======================
        integer MinatoG_ID = 'AM0C'
        real MinatoG_SealDuration = 20.0
        real MinatoG_AllyOffset = 90.0
    endglobals

//================================ Helpers ==============================================
    private function Minato_Sound takes string slot returns nothing
        if GetRandomInt(1,2) == 1 then
            call MakeSound(MinatoSoundPath+slot)
        else
            call MakeSound(MinatoSoundPath+slot+"_2")
        endif
    endfunction

    private function Minato_Flash takes real x, real y returns nothing
        call DestroyEffect(EffectSpawn(MinatoFlash_Model,x,y,0,1,1,0))
        if MinatoFlash2_Model != "" then
            call DestroyEffect(EffectSpawn(MinatoFlash2_Model,x,y,0,1,1,125))
        endif
    endfunction

    // Teleport with the yellow flash at both ends. Pathing-safe through PosUnit.
    private function Minato_Teleport takes unit u, real x, real y returns nothing
        call Minato_Flash(GetUnitX(u),GetUnitY(u))
        call BlinkEff(u)
        call PosUnit(u,x,y)
        call BlinkEff(u)
        call Minato_Flash(x,y)
    endfunction

    private function Minato_Agi takes unit hero returns real
        return I2R(GetHeroAgi(hero,true))
    endfunction

    private function Minato_IsEnemyTarget takes unit hero, unit u returns boolean
        return u != null and SpellBool(u) and IsUnitEnemy(u,GetOwningPlayer(hero)) and not IsUnitType(u,UNIT_TYPE_STRUCTURE)
    endfunction

    // Clone factor in percent of Minato's damage (E level).
    private function Minato_CloneFactor takes unit hero returns real
        local integer lvl = IMaxBJ(1,GetUnitAbilityLevel(hero,MinatoE_ID))
        return (MinatoE_CloneDamageBase+MinatoE_CloneDamageStep*(lvl-1))/100.0
    endfunction

//================================ Minato Mark ==========================================
    // One registry for kunai on the ground, kunai marks on units and G seals.
    private struct MinatoMark_KS
        static integer array m
        static integer MUI = -1
        unit hero    // owner (Minato)
        unit u       // marked unit, null for a ground kunai
        real x
        real y
        real left
        boolean seal // G seal (also valid for Q2)
        effect e

        static method Create takes unit hero, unit target, real x0, real y0, real duration, boolean isSeal returns thistype
            local thistype this
            local integer i = 0
            // Refresh an existing mark of the same owner on the same unit instead of stacking.
            if target != null then
                loop
                    exitwhen i > MUI
                    set this = m[i]
                    if hero == this.hero and u == target and seal == isSeal then
                        set left = RMaxBJ(left,duration)
                        return this
                    endif
                    set i = i + 1
                endloop
            endif
            set this = thistype.allocate()
            set MUI = MUI + 1
            set m[MUI] = this
            set this.hero = hero
            set u = target
            set x = x0
            set y = y0
            set left = duration
            set seal = isSeal
            if target != null then
                if isSeal then
                    set e = AddSpecialEffectTarget(MinatoMark_SealModel,target,"origin")
                else
                    set e = AddSpecialEffectTarget(MinatoMark_UnitModel,target,"overhead")
                endif
            else
                set e = EffectSpawn(MinatoMark_GroundModel,x,y,GetRandomReal(0,359),1,MinatoMark_GroundScale,0)
            endif
            return this
        endmethod

        method Clear takes nothing returns nothing
            call DestroyEffect(e)
            set e = null
            set hero = null
            set u = null
        endmethod

        static method RemoveAt takes integer i returns nothing
            local thistype this = m[i]
            call Clear()
            set m[i] = m[MUI]
            set MUI = MUI - 1
            call destroy()
        endmethod

        static method Loop takes nothing returns nothing
            local thistype this
            local integer i = 0
            loop
                exitwhen i > MUI
                set this = m[i]
                set left = left - MinatoPeriod
                if u != null then
                    set x = GetUnitX(u)
                    set y = GetUnitY(u)
                endif
                if left <= 0.0 or GetUnitTypeId(hero) == 0 or (u != null and (GetUnitTypeId(u) == 0 or IsUnitType(u,UNIT_TYPE_DEAD))) then
                    call RemoveAt(i)
                else
                    set i = i + 1
                endif
            endloop
        endmethod

        static method Count takes unit hero returns integer
            local integer i = 0
            local integer n = 0
            loop
                exitwhen i > MUI
                if thistype(m[i]).hero == hero then
                    set n = n + 1
                endif
                set i = i + 1
            endloop
            return n
        endmethod

        // Nearest mark of hero to the point; excludeUnit skips marks on that unit (G ally case).
        static method Nearest takes unit hero, real px, real py, unit excludeUnit returns thistype
            local thistype this
            local thistype best = 0
            local real bestD = 1000000000.0
            local real d
            local integer i = 0
            loop
                exitwhen i > MUI
                set this = m[i]
                if this.hero == hero and (u == null or u != excludeUnit) then
                    set d = (x-px)*(x-px)+(y-py)*(y-py)
                    if d < bestD then
                        set bestD = d
                        set best = this
                    endif
                endif
                set i = i + 1
            endloop
            return best
        endmethod

        static method HasOn takes unit hero, unit target returns boolean
            local integer i = 0
            loop
                exitwhen i > MUI
                if thistype(m[i]).hero == hero and thistype(m[i]).u == target then
                    return true
                endif
                set i = i + 1
            endloop
            return false
        endmethod

        static method ConsumeGround takes thistype mark returns nothing
            local integer i = 0
            loop
                exitwhen i > MUI
                if m[i] == mark then
                    call RemoveAt(i)
                    return
                endif
                set i = i + 1
            endloop
        endmethod

        static method ClearUnit takes unit dead returns nothing
            local thistype this
            local integer i = 0
            loop
                exitwhen i > MUI
                set this = m[i]
                if hero == dead or u == dead then
                    call RemoveAt(i)
                else
                    set i = i + 1
                endif
            endloop
        endmethod
    endstruct

//================================ Minato Core state =====================================
    private struct MinatoCore_KS
        static integer array m
        static integer MUI = -1
        unit c
        integer savedType
        unit array clone[2]
        real cloneSearch    // >0 while looking for a fresh illusion
        integer cloneLimit
        boolean kurama
        real kuramaLeft
        effect kuramaFx
        real w2Left
        real lastE
        real lastW
        real lastWHit
        boolean q2Shown

        static method Get takes unit u returns thistype
            return LoadInteger(MinatoTable,GetHandleId(u),MinatoCore_DataKey)
        endmethod

        static method Create takes unit NewC returns thistype
            local thistype this = thistype.allocate()
            set MUI = MUI + 1
            set m[MUI] = this
            if MUI == 0 then
                call GearTimer03Acquire()
            endif
            set c = NewC
            set savedType = GetUnitTypeId(NewC)
            set clone[0] = null
            set clone[1] = null
            set cloneSearch = 0.0
            set cloneLimit = MinatoE_MaxClones
            set kurama = false
            set kuramaLeft = 0.0
            set kuramaFx = null
            set w2Left = 0.0
            set lastE = -100.0
            set lastW = -100.0
            set lastWHit = -100.0
            set q2Shown = false
            call SaveInteger(MinatoTable,GetHandleId(NewC),MinatoCore_DataKey,this)
            return this
        endmethod

        method AliveClone takes integer i returns unit
            if clone[i] != null and (GetUnitTypeId(clone[i]) == 0 or IsUnitType(clone[i],UNIT_TYPE_DEAD)) then
                set clone[i] = null
            endif
            return clone[i]
        endmethod

        method CloneCount takes nothing returns integer
            local integer n = 0
            if AliveClone(0) != null then
                set n = n + 1
            endif
            if AliveClone(1) != null then
                set n = n + 1
            endif
            return n
        endmethod

        // Button swaps: flags only (SetPlayerAbilityAvailable), never BlzUnitHideAbility.
        method Swap takes integer base, integer alt, boolean useAlt returns nothing
            local player p = GetOwningPlayer(c)
            call SetPlayerAbilityAvailable(p,base,not useAlt)
            call SetPlayerAbilityAvailable(p,alt,useAlt)
            set p = null
        endmethod

        method RefreshButtons takes nothing returns nothing
            local boolean marks = MinatoMark_KS.Count(c) > 0
            local player p = GetOwningPlayer(c)
            if kurama then
                // Mode buttons replace Q/W/E/R/T; while marks exist TQ shows as Q2 (same rule as Q).
                call SetPlayerAbilityAvailable(p,MinatoQ_ID,false)
                call SetPlayerAbilityAvailable(p,MinatoW_ID,false)
                call SetPlayerAbilityAvailable(p,MinatoW2_ID,false)
                call SetPlayerAbilityAvailable(p,MinatoE_ID,false)
                call SetPlayerAbilityAvailable(p,MinatoR_ID,false)
                call SetPlayerAbilityAvailable(p,MinatoT_ID,false)
                call Swap(MinatoTQ_ID,MinatoQ2_ID,marks)
                call SetPlayerAbilityAvailable(p,MinatoTW_ID,true)
                call SetPlayerAbilityAvailable(p,MinatoTE_ID,true)
                call SetPlayerAbilityAvailable(p,MinatoTR_ID,true)
                call SetPlayerAbilityAvailable(p,MinatoTT_ID,true)
            else
                call SetPlayerAbilityAvailable(p,MinatoTQ_ID,false)
                call SetPlayerAbilityAvailable(p,MinatoTW_ID,false)
                call SetPlayerAbilityAvailable(p,MinatoTE_ID,false)
                call SetPlayerAbilityAvailable(p,MinatoTR_ID,false)
                call SetPlayerAbilityAvailable(p,MinatoTT_ID,false)
                call SetPlayerAbilityAvailable(p,MinatoE_ID,true)
                call SetPlayerAbilityAvailable(p,MinatoR_ID,true)
                call SetPlayerAbilityAvailable(p,MinatoT_ID,true)
                call Swap(MinatoQ_ID,MinatoQ2_ID,marks)
                call Swap(MinatoW_ID,MinatoW2_ID,w2Left > 0.0)
            endif
            set q2Shown = marks
            set p = null
        endmethod

        method SyncModeLevels takes nothing returns nothing
            call SetUnitAbilityLevel(c,MinatoQ2_ID,IMaxBJ(1,GetUnitAbilityLevel(c,MinatoQ_ID)))
            call SetUnitAbilityLevel(c,MinatoW2_ID,IMaxBJ(1,GetUnitAbilityLevel(c,MinatoW_ID)))
            call SetUnitAbilityLevel(c,MinatoTQ_ID,IMaxBJ(1,GetUnitAbilityLevel(c,MinatoQ_ID)))
            call SetUnitAbilityLevel(c,MinatoTW_ID,IMaxBJ(1,GetUnitAbilityLevel(c,MinatoW_ID)))
            call SetUnitAbilityLevel(c,MinatoTE_ID,IMaxBJ(1,GetUnitAbilityLevel(c,MinatoE_ID)))
            call SetUnitAbilityLevel(c,MinatoTR_ID,IMaxBJ(1,GetUnitAbilityLevel(c,MinatoR_ID)))
            call SetUnitAbilityLevel(c,MinatoTT_ID,IMaxBJ(1,GetUnitAbilityLevel(c,MinatoT_ID)))
        endmethod

        method AddPermanent takes integer id returns nothing
            if GetUnitAbilityLevel(c,id) == 0 then
                call UnitAddAbility(c,id)
                call UnitMakeAbilityPermanent(c,true,id)
            endif
        endmethod

        method EndKurama takes nothing returns nothing
            set kurama = false
            set kuramaLeft = 0.0
            call DestroyEffect(kuramaFx)
            set kuramaFx = null
            set cloneLimit = MinatoE_MaxClones
            call RefreshButtons()
        endmethod

        // Clone search: the native E/TE ability summons the illusion; take the first new one.
        method FindClone takes nothing returns nothing
            local unit u
            local integer slot
            if cloneSearch <= 0.0 then
                return
            endif
            set cloneSearch = cloneSearch - MinatoPeriod
            call GroupEnumUnitsInRange(MinatoScanGroup,GetUnitX(c),GetUnitY(c),800.0,null)
            loop
                set u = FirstOfGroup(MinatoScanGroup)
                exitwhen u == null
                call GroupRemoveUnit(MinatoScanGroup,u)
                if IsUnitIllusion(u) and GetOwningPlayer(u) == GetOwningPlayer(c) and GetUnitTypeId(u) == GetUnitTypeId(c) and u != AliveClone(0) and u != AliveClone(1) then
                    set slot = -1
                    if AliveClone(0) == null then
                        set slot = 0
                    elseif AliveClone(1) == null and cloneLimit >= 2 then
                        set slot = 1
                    endif
                    if slot == -1 then
                        // Over the limit: replace the older clone.
                        call KillUnit(clone[0])
                        set clone[0] = clone[1]
                        set slot = 1
                        if cloneLimit < 2 then
                            set clone[1] = null
                            set slot = 0
                        endif
                    endif
                    set clone[slot] = u
                    call SetUnitMoveSpeed(u,GetUnitMoveSpeed(c))
                    call DestroyEffect(AddSpecialEffectTarget(MinatoE_Smoke,u,"origin"))
                    set cloneSearch = 0.0
                    call GroupClear(MinatoScanGroup)
                    exitwhen true
                endif
            endloop
            set u = null
        endmethod
    endstruct

//================================ Minato Q — Flying Raijin kunai ========================
    private struct MinatoQ_KS
        static integer array m
        static integer MUI = -1
        unit src   // body that throws (Minato or clone)
        unit hero  // damage / mark owner (always Minato)
        effect e
        real x
        real y
        real a
        real dist
        real maxDist
        real dmg
        real delay
        boolean secondStep // W+Q combo: Minato teleports to the hit target
        boolean done

        static method Begin takes unit source, unit owner, real tx, real ty, real angle, real factor, boolean combo, real castDelay returns thistype
            local thistype this = thistype.allocate()
            set MUI = MUI + 1
            set m[MUI] = this
            set src = source
            set hero = owner
            set x = GetUnitX(source)
            set y = GetUnitY(source)
            set a = angle
            set dist = 0.0
            set maxDist = RMinBJ(MinatoQ_Range,SquareRoot((tx-x)*(tx-x)+(ty-y)*(ty-y)))
            if maxDist < 100.0 then
                set maxDist = 100.0
            endif
            set dmg = Minato_Agi(owner)*(MinatoQ_DamageAgiBase+MinatoQ_DamageAgiStep*(GetUnitAbilityLevel(owner,MinatoQ_ID)-1))*factor
            set delay = castDelay
            set secondStep = combo
            set done = false
            set e = null
            return this
        endmethod

        method Hit takes unit u returns nothing
            local integer lvl = GetUnitAbilityLevel(hero,MinatoQ_ID)
            local real ang
            call DamageSource(MinatoQ_ID)
            call dmgphys(hero,u,dmg)
            call MinatoMark_KS.Create(hero,u,0,0,MinatoQ_MarkBase+MinatoQ_MarkStep*(lvl-1),false)
            if secondStep and src == hero and SpellBoolCaster(hero) then
                // Hiraishin Second Step: appear behind the target and strike with Rasengan.
                set ang = Atan2(GetUnitY(u)-GetUnitY(hero),GetUnitX(u)-GetUnitX(hero))
                call Minato_Teleport(hero,GetUnitX(u)+MinatoQ2_BehindOffset*Cos(ang),GetUnitY(u)+MinatoQ2_BehindOffset*Sin(ang))
                call SetUnitFacing(hero,(ang+bj_PI)*bj_RADTODEG)
                call DestroyEffect(EffectSpawn(MinatoW_HitModel,GetUnitX(u),GetUnitY(u),0,1,0.8,40))
                call DamageSource(MinatoW_ID)
                call dmgmag(hero,u,Minato_Agi(hero)*(MinatoW_DamageAgiBase+MinatoW_DamageAgiStep*(GetUnitAbilityLevel(hero,MinatoW_ID)-1)))
                call StunUnit(hero,u,MinatoW_Stun+0.5)
                call MakeSound(MinatoSoundPath+"Combo_WQ")
            endif
        endmethod

        static method Loop takes nothing returns nothing
            local thistype this
            local integer i = 0
            local unit u
            local unit hit
            local real step
            local integer lvl
            loop
                exitwhen i > MUI
                set this = m[i]
                if delay > 0.0 then
                    set delay = delay - MinatoPeriod
                    if delay <= 0.0 then
                        set x = GetUnitX(src)
                        set y = GetUnitY(src)
                        set e = EffectSpawn(MinatoQ_Model,x,y,a*bj_RADTODEG,1,MinatoQ_ModelScale,MinatoQ_Height)
                    endif
                elseif not done then
                    set step = RMinBJ(MinatoQ_Speed,maxDist-dist)
                    set dist = dist + step
                    set x = x + step*Cos(a)
                    set y = y + step*Sin(a)
                    call BlzSetSpecialEffectX(e,x)
                    call BlzSetSpecialEffectY(e,y)
                    // First enemy in a small radius (ordered by distance to the kunai).
                    set hit = null
                    call GroupEnumUnitsInRange(MinatoScanGroup,x,y,MinatoQ_HitAoe,NoDecor_Cond)
                    loop
                        set u = FirstOfGroup(MinatoScanGroup)
                        exitwhen u == null
                        call GroupRemoveUnit(MinatoScanGroup,u)
                        if Minato_IsEnemyTarget(hero,u) and (hit == null or SR3(u,x,y) < SR3(hit,x,y)) then
                            set hit = u
                        endif
                    endloop
                    if hit != null then
                        call Hit(hit)
                        set done = true
                        set lvl = GetUnitAbilityLevel(hero,MinatoQ_ID)
                        if MinatoQ_GroundOnHitToo and lvl >= MinatoQ_GroundLevel and src == hero then
                            call MinatoMark_KS.Create(hero,null,x,y,MinatoQ_GroundDuration,false)
                        endif
                    elseif dist + 0.001 >= maxDist then
                        set done = true
                        set lvl = GetUnitAbilityLevel(hero,MinatoQ_ID)
                        if lvl >= MinatoQ_GroundLevel and src == hero then
                            call MinatoMark_KS.Create(hero,null,x,y,MinatoQ_GroundDuration,false)
                        endif
                    endif
                endif
                if done then
                    call DestroyEffect(e)
                    set e = null
                    set src = null
                    set hero = null
                    set m[i] = m[MUI]
                    set MUI = MUI - 1
                    call destroy()
                else
                    set i = i + 1
                endif
            endloop
            set u = null
            set hit = null
        endmethod
    endstruct

//================================ Minato W — Rasengan ==================================
    private struct MinatoW_KS
        static integer array m
        static integer MUI = -1
        unit src
        unit hero
        unit td
        effect hand
        real wait
        real dmg
        real aoe
        real stun
        integer sourceId
        boolean held // cast pause held on the real hero

        static method Begin takes unit source, unit owner, unit target, real factor, real windup, real radius, real dmgBase, integer srcId returns thistype
            local thistype this = thistype.allocate()
            set MUI = MUI + 1
            set m[MUI] = this
            set src = source
            set hero = owner
            set td = target
            set dmg = dmgBase*factor
            set wait = windup
            set aoe = radius
            set stun = MinatoW_Stun
            set sourceId = srcId
            set hand = AddSpecialEffectTarget(MinatoW_HandModel,source,"hand right")
            set held = false
            if source == owner and windup > 0.0 then
                call StartSpellUnit2(source)
                set held = true
            endif
            return this
        endmethod

        method Strike takes nothing returns nothing
            local unit u
            local real tx = GetUnitX(td)
            local real ty = GetUnitY(td)
            local real ang
            call DestroyEffect(EffectSpawn(MinatoW_HitModel,tx,ty,0,1,aoe/200.0,40))
            call GroupEnumUnitsInRange(MinatoScanGroup,tx,ty,aoe,NoDecor_Cond)
            loop
                set u = FirstOfGroup(MinatoScanGroup)
                exitwhen u == null
                call GroupRemoveUnit(MinatoScanGroup,u)
                if Minato_IsEnemyTarget(hero,u) then
                    call DamageSource(sourceId)
                    call dmgmag(hero,u,dmg)
                    set ang = Atan2(GetUnitY(u)-GetUnitY(src),GetUnitX(u)-GetUnitX(src))
                    call MoveUnit(u,MinatoW_Knockback,ang)
                    if src == hero then
                        call StunUnit(hero,u,stun)
                    endif
                endif
            endloop
            set u = null
        endmethod

        static method Loop takes nothing returns nothing
            local thistype this
            local integer i = 0
            local boolean finish
            loop
                exitwhen i > MUI
                set this = m[i]
                set wait = wait - MinatoPeriod
                set finish = false
                if not SpellBoolCaster(src) or GetUnitTypeId(td) == 0 or IsUnitType(td,UNIT_TYPE_DEAD) then
                    set finish = true
                elseif wait <= 0.0 then
                    call Strike()
                    set finish = true
                endif
                if finish then
                    if held then
                        call StopSpellUnit2(src)
                    endif
                    call DestroyEffect(hand)
                    set hand = null
                    set src = null
                    set hero = null
                    set td = null
                    set m[i] = m[MUI]
                    set MUI = MUI - 1
                    call destroy()
                else
                    set i = i + 1
                endif
            endloop
        endmethod
    endstruct

//================================ Minato R / TR — Combination attack ====================
    private struct MinatoR_KS
        static integer array m
        static integer MUI = -1
        unit hero
        unit td
        unit array body[3] // 0 Minato, 1-2 clones that joined
        integer bodies
        integer hitsLeft
        real wait
        real hitDmg
        real finalDmg
        real stun
        real finalAoe
        boolean rasenSenkou
        integer sourceId

        method Place takes integer k returns nothing
            local real ang = GetRandomReal(0,2*bj_PI)
            if body[k] == null then
                return
            endif
            call PosUnit(body[k],GetUnitX(td)+MinatoR_CloneOffset*Cos(ang),GetUnitY(td)+MinatoR_CloneOffset*Sin(ang))
            call SetUnitFacing(body[k],(ang+bj_PI)*bj_RADTODEG)
            call SetUnitAnimation(body[k],"attack")
            call DestroyEffect(EffectSpawn(MinatoFlash_Model,GetUnitX(body[k]),GetUnitY(body[k]),0,1,0.7,0))
        endmethod

        static method Begin takes unit owner, unit target, boolean strong, boolean combo returns thistype
            local thistype this = thistype.allocate()
            local MinatoCore_KS core = MinatoCore_KS.Get(owner)
            local integer lvl = GetUnitAbilityLevel(owner,MinatoR_ID)
            local real agi = Minato_Agi(owner)
            local unit cl
            local integer k = 0
            set MUI = MUI + 1
            set m[MUI] = this
            set hero = owner
            set td = target
            set body[0] = owner
            set body[1] = null
            set body[2] = null
            set bodies = 1
            // Clones in range join the combo (R alone if none).
            loop
                exitwhen k > 1
                set cl = core.AliveClone(k)
                if cl != null and SR2(owner,cl) <= Minato_CloneRange then
                    set body[bodies] = cl
                    set bodies = bodies + 1
                endif
                set k = k + 1
            endloop
            if strong then
                set hitsLeft = MinatoTR_Hits
                set sourceId = MinatoTR_ID
            else
                set hitsLeft = MinatoR_Hits
                set sourceId = MinatoR_ID
            endif
            set hitDmg = agi*MinatoR_HitAgi
            set finalDmg = agi*(MinatoR_FinalAgiBase+MinatoR_FinalAgiStep*(lvl-1))
            set stun = MinatoR_Stun
            set finalAoe = 0.0
            set rasenSenkou = combo
            if strong then
                set hitDmg = hitDmg*MinatoTR_Factor
                set finalDmg = finalDmg*MinatoTR_Factor
            endif
            if combo then
                // Rasen Senkou Chou Rinbukou Sanshiki: clones + Rasengan + Raijin.
                set finalDmg = finalDmg*MinatoRasenSenkou_Factor
                set stun = MinatoRasenSenkou_Stun
                set finalAoe = MinatoRasenSenkou_Aoe
                call MakeSound(MinatoSoundPath+"Combo_EWR")
            endif
            set wait = 0.0
            call Minato_Teleport(owner,GetUnitX(target),GetUnitY(target))
            set cl = null
            return this
        endmethod

        static method Loop takes nothing returns nothing
            local thistype this
            local integer i = 0
            local integer k
            local unit u
            local real factor
            loop
                exitwhen i > MUI
                set this = m[i]
                set wait = wait - MinatoPeriod
                if not SpellBoolCaster(hero) or GetUnitTypeId(td) == 0 or IsUnitType(td,UNIT_TYPE_DEAD) then
                    set hitsLeft = -1
                elseif wait <= 0.0 then
                    set wait = MinatoR_HitInterval
                    if hitsLeft > 0 then
                        // Each body blinks around the target and hits once.
                        set k = 0
                        loop
                            exitwhen k >= bodies
                            call Place(k)
                            set factor = 1.0
                            if k > 0 then
                                set factor = Minato_CloneFactor(hero)
                            endif
                            call DamageSource(sourceId)
                            call dmgphys(hero,td,hitDmg*factor)
                            set k = k + 1
                        endloop
                        set hitsLeft = hitsLeft - 1
                    elseif hitsLeft == 0 then
                        call DestroyEffect(EffectSpawn(MinatoW_HitModel,GetUnitX(td),GetUnitY(td),0,1,1.2,40))
                        if finalAoe > 0.0 then
                            call GroupEnumUnitsInRange(MinatoScanGroup,GetUnitX(td),GetUnitY(td),finalAoe,NoDecor_Cond)
                            loop
                                set u = FirstOfGroup(MinatoScanGroup)
                                exitwhen u == null
                                call GroupRemoveUnit(MinatoScanGroup,u)
                                if Minato_IsEnemyTarget(hero,u) then
                                    call DamageSource(sourceId)
                                    call dmgmag(hero,u,finalDmg*(1.0+Minato_CloneFactor(hero)*(bodies-1)))
                                    call StunUnit(hero,u,stun)
                                endif
                            endloop
                        else
                            call DamageSource(sourceId)
                            call dmgmag(hero,td,finalDmg*(1.0+Minato_CloneFactor(hero)*(bodies-1)))
                            call StunUnit(hero,td,stun)
                        endif
                        set hitsLeft = -1
                    endif
                endif
                if hitsLeft < 0 then
                    set hero = null
                    set td = null
                    set body[0] = null
                    set body[1] = null
                    set body[2] = null
                    set m[i] = m[MUI]
                    set MUI = MUI - 1
                    call destroy()
                else
                    set i = i + 1
                endif
            endloop
            set u = null
        endmethod
    endstruct

//================================ Minato TT — Bijuudama ================================
    private struct MinatoTT_KS
        static integer array m
        static integer MUI = -1
        unit hero
        effect e
        real x
        real y
        real a
        real dist
        real channel
        real dmg
        boolean held

        static method Begin takes unit owner, real tx, real ty returns thistype
            local thistype this = thistype.allocate()
            set MUI = MUI + 1
            set m[MUI] = this
            set hero = owner
            set a = Atan2(ty-GetUnitY(owner),tx-GetUnitX(owner))
            set x = GetUnitX(owner)+80.0*Cos(a)
            set y = GetUnitY(owner)+80.0*Sin(a)
            set dist = 0.0
            set channel = MinatoTT_ChannelTime
            set dmg = Minato_Agi(owner)*(MinatoTT_DamageAgiBase+MinatoTT_DamageAgiStep*(GetUnitAbilityLevel(owner,MinatoTT_ID)-1))
            set e = EffectSpawn(MinatoTT_Model,x,y,a*bj_RADTODEG,1,0.2,180)
            call StartSpellUnit2(owner)
            set held = true
            return this
        endmethod

        method Explode takes nothing returns nothing
            local unit u
            call DestroyEffect(EffectSpawn(MinatoTT_Explosion,x,y,0,1,MinatoTT_Aoe/250.0,0))
            call GroupEnumUnitsInRange(MinatoScanGroup,x,y,MinatoTT_Aoe,NoDecor_Cond)
            loop
                set u = FirstOfGroup(MinatoScanGroup)
                exitwhen u == null
                call GroupRemoveUnit(MinatoScanGroup,u)
                if Minato_IsEnemyTarget(hero,u) then
                    call DamageSource(MinatoTT_ID)
                    call dmgmag(hero,u,dmg)
                    call StunUnit(hero,u,MinatoTT_Stun)
                endif
            endloop
            set u = null
        endmethod

        static method Loop takes nothing returns nothing
            local thistype this
            local integer i = 0
            local boolean finish
            local unit u
            loop
                exitwhen i > MUI
                set this = m[i]
                set finish = false
                if channel > 0.0 then
                    set channel = channel - MinatoPeriod
                    // Grow above the hand while channelling.
                    call BlzSetSpecialEffectScale(e,0.2+1.0*(1.0-channel/MinatoTT_ChannelTime))
                    if not SpellBoolCaster(hero) then
                        set finish = true
                    elseif channel <= 0.0 and held then
                        call StopSpellUnit2(hero)
                        set held = false
                    endif
                else
                    set x = x + MinatoTT_Speed*Cos(a)
                    set y = y + MinatoTT_Speed*Sin(a)
                    set dist = dist + MinatoTT_Speed
                    call BlzSetSpecialEffectX(e,x)
                    call BlzSetSpecialEffectY(e,y)
                    // Explodes on the first enemy hero/unit touched or at max range.
                    call GroupEnumUnitsInRange(MinatoScanGroup,x,y,120.0,NoDecor_Cond)
                    loop
                        set u = FirstOfGroup(MinatoScanGroup)
                        exitwhen u == null
                        call GroupRemoveUnit(MinatoScanGroup,u)
                        if Minato_IsEnemyTarget(hero,u) then
                            set finish = true
                        endif
                    endloop
                    if dist >= MinatoTT_Range then
                        set finish = true
                    endif
                    if finish then
                        call Explode()
                    endif
                endif
                if finish then
                    if held then
                        call StopSpellUnit2(hero)
                    endif
                    call DestroyEffect(e)
                    set e = null
                    set hero = null
                    set m[i] = m[MUI]
                    set MUI = MUI - 1
                    call destroy()
                else
                    set i = i + 1
                endif
            endloop
            set u = null
        endmethod
    endstruct

//================================ Minato Core loop / registration =======================
    private function Minato_CoreLoop takes nothing returns boolean
        local MinatoCore_KS this
        local integer i = 0
        set MinatoClock = MinatoClock + MinatoPeriod
        loop
            exitwhen i > MinatoCore_KS.MUI
            set this = MinatoCore_KS.m[i]
            if GetUnitTypeId(this.c) != this.savedType then
                call MinatoMark_KS.ClearUnit(this.c)
                call RemoveSavedInteger(MinatoTable,GetHandleId(this.c),MinatoCore_DataKey)
                call DestroyEffect(this.kuramaFx)
                set this.kuramaFx = null
                set this.c = null
                set MinatoCore_KS.m[i] = MinatoCore_KS.m[MinatoCore_KS.MUI]
                set MinatoCore_KS.MUI = MinatoCore_KS.MUI - 1
                call this.destroy()
                if MinatoCore_KS.MUI == -1 then
                    call GearTimer03Release()
                endif
            else
                call this.FindClone()
                if this.kurama then
                    set this.kuramaLeft = this.kuramaLeft - MinatoPeriod
                    if this.kuramaLeft <= 0.0 or IsUnitType(this.c,UNIT_TYPE_DEAD) then
                        call this.EndKurama()
                    endif
                endif
                if this.w2Left > 0.0 then
                    set this.w2Left = this.w2Left - MinatoPeriod
                    if this.w2Left <= 0.0 and not this.kurama then
                        call this.Swap(MinatoW_ID,MinatoW2_ID,false)
                    endif
                endif
                if this.q2Shown != (MinatoMark_KS.Count(this.c) > 0) then
                    call this.RefreshButtons()
                endif
                set i = i + 1
            endif
        endloop
        call MinatoMark_KS.Loop()
        call MinatoQ_KS.Loop()
        call MinatoW_KS.Loop()
        call MinatoR_KS.Loop()
        call MinatoTT_KS.Loop()
        return false
    endfunction

    function Minato_Register takes unit c returns nothing
        local MinatoCore_KS this
        if c == null or IsUnitIllusion(c) or GetUnitTypeId(c) != Minato_ID or LoadInteger(MinatoTable,GetHandleId(c),MinatoCore_DataKey) != 0 then
            return
        endif
        if not MinatoListenerOn then
            set MinatoListenerOn = true
            set MinatoScanGroup = CreateGroup()
            call TriggerAddCondition(GearTimer03Listeners,Condition(function Minato_CoreLoop))
        endif
        set this = MinatoCore_KS.Create(c)
        // Alternate buttons are added up front and hidden with the player flag.
        call this.AddPermanent(MinatoQ2_ID)
        call this.AddPermanent(MinatoW2_ID)
        call this.AddPermanent(MinatoTQ_ID)
        call this.AddPermanent(MinatoTW_ID)
        call this.AddPermanent(MinatoTE_ID)
        call this.AddPermanent(MinatoTR_ID)
        call this.AddPermanent(MinatoTT_ID)
        call this.SyncModeLevels()
        call this.RefreshButtons()
    endfunction

    function Minato_IsRegistered takes unit c returns boolean
        return LoadInteger(MinatoTable,GetHandleId(c),MinatoCore_DataKey) != 0 and not IsUnitIllusion(c)
    endfunction

    private function Minato_Core takes unit c returns MinatoCore_KS
        call Minato_Register(c)
        return MinatoCore_KS.Get(c)
    endfunction

//================================ Public entry points (CastCheck) =======================
//---------------- Q: throw (Minato + clones copy at reduced damage) -----------------------
    function MinatoQ_Start takes unit c, real x, real y returns boolean
        local MinatoCore_KS core = Minato_Core(c)
        local boolean combo
        local integer k = 0
        local unit cl
        if core == 0 or not SpellBoolCaster(c) then
            return false
        endif
        set combo = MinatoClock - core.lastWHit <= Minato_ComboWindow
        call MinatoQ_KS.Begin(c,c,x,y,Atan2(y-GetUnitY(c),x-GetUnitX(c)),1.0,combo,MinatoQ_CastTime)
        loop
            exitwhen k > 1
            set cl = core.AliveClone(k)
            if cl != null and SR2(c,cl) <= Minato_CloneRange then
                call SetUnitAnimation(cl,"spell")
                call MinatoQ_KS.Begin(cl,c,x,y,Atan2(y-GetUnitY(cl),x-GetUnitX(cl)),Minato_CloneFactor(c),false,MinatoQ_CastTime)
            endif
            set k = k + 1
        endloop
        set core.lastWHit = -100.0
        call Minato_Sound("Q")
        set cl = null
        return true
    endfunction

//---------------- Q2: teleport to the mark nearest to the target point --------------------
    function MinatoQ2_Start takes unit c, real x, real y returns boolean
        local MinatoCore_KS core = Minato_Core(c)
        local MinatoMark_KS mark
        local real ang
        if core == 0 or not SpellBoolCaster(c) then
            return false
        endif
        set mark = MinatoMark_KS.Nearest(c,x,y,null)
        if mark == 0 then
            return false
        endif
        if mark.u != null then
            set ang = Atan2(mark.y-GetUnitY(c),mark.x-GetUnitX(c))
            call Minato_Teleport(c,mark.x+MinatoQ2_BehindOffset*Cos(ang),mark.y+MinatoQ2_BehindOffset*Sin(ang))
            call SetUnitFacing(c,(ang+bj_PI)*bj_RADTODEG)
        else
            call Minato_Teleport(c,mark.x,mark.y)
            if MinatoQ2_ConsumeGround then
                call MinatoMark_KS.ConsumeGround(mark)
            endif
        endif
        call Minato_Sound("Q2")
        call core.RefreshButtons()
        return true
    endfunction

//---------------- W: melee Rasengan; opens W2 for MinatoW2_Window ---------------------------
    function MinatoW_Start takes unit c, unit td returns boolean
        local MinatoCore_KS core = Minato_Core(c)
        local integer lvl = GetUnitAbilityLevel(c,MinatoW_ID)
        local real dmg = Minato_Agi(c)*(MinatoW_DamageAgiBase+MinatoW_DamageAgiStep*(lvl-1))
        local integer k = 0
        local unit cl
        if core == 0 or not SpellBoolCaster(c) or not Minato_IsEnemyTarget(c,td) then
            return false
        endif
        call MinatoW_KS.Begin(c,c,td,1.0,MinatoW_CastTime,MinatoW_Aoe,dmg,MinatoW_ID)
        loop
            exitwhen k > 1
            set cl = core.AliveClone(k)
            if cl != null and SR2(c,cl) <= Minato_CloneRange then
                call PosUnit(cl,GetUnitX(td)-90.0*Cos(GAngle(td,c)),GetUnitY(td)-90.0*Sin(GAngle(td,c)))
                call MinatoW_KS.Begin(cl,c,td,Minato_CloneFactor(c),MinatoW_CastTime,MinatoW_Aoe,dmg,MinatoW_ID)
            endif
            set k = k + 1
        endloop
        set core.lastW = MinatoClock
        set core.lastWHit = MinatoClock + MinatoW_CastTime
        set core.w2Left = MinatoW2_Window
        call core.Swap(MinatoW_ID,MinatoW2_ID,true)
        call Minato_Sound("W")
        set cl = null
        return true
    endfunction

//---------------- W2: teleport to a nearby enemy + Rasengan (lvl 5: no windup) -------------
    function MinatoW2_Start takes unit c, unit td returns boolean
        local MinatoCore_KS core = Minato_Core(c)
        local integer lvl = GetUnitAbilityLevel(c,MinatoW_ID)
        local real windup = MinatoW_CastTime
        local real ang
        if core == 0 or not SpellBoolCaster(c) or not Minato_IsEnemyTarget(c,td) or SR2(c,td) > MinatoW2_Range+50.0 then
            return false
        endif
        if lvl >= MinatoW2_InstantLevel then
            set windup = 0.0
        endif
        set ang = GAngle(td,c)
        call Minato_Teleport(c,GetUnitX(td)+80.0*Cos(ang),GetUnitY(td)+80.0*Sin(ang))
        call MinatoW_KS.Begin(c,c,td,MinatoW2_DamageFactor,windup,MinatoW_Aoe,Minato_Agi(c)*(MinatoW_DamageAgiBase+MinatoW_DamageAgiStep*(lvl-1)),MinatoW2_ID)
        set core.w2Left = 0.0
        set core.lastW = MinatoClock
        set core.lastWHit = MinatoClock + windup
        call core.Swap(MinatoW_ID,MinatoW2_ID,false)
        call Minato_Sound("W2")
        return true
    endfunction

//---------------- E / TE: shadow clone (native illusion + script search) -------------------
    function MinatoE_Start takes unit c returns boolean
        local MinatoCore_KS core = Minato_Core(c)
        if core == 0 then
            return false
        endif
        set core.cloneSearch = MinatoE_SearchTime
        set core.lastE = MinatoClock
        call DestroyEffect(EffectSpawn(MinatoE_Smoke,GetUnitX(c),GetUnitY(c),0,1,1,0))
        call Minato_Sound("E")
        return true
    endfunction

    function MinatoTE_Start takes unit c returns boolean
        local MinatoCore_KS core = Minato_Core(c)
        if core == 0 then
            return false
        endif
        set core.cloneLimit = MinatoTE_MaxClones
        return MinatoE_Start(c)
    endfunction

//---------------- R / TR: combination attack; E+W+R => Rasen Senkou -----------------------
    function MinatoR_Start takes unit c, unit td returns boolean
        local MinatoCore_KS core = Minato_Core(c)
        local boolean combo
        if core == 0 or not SpellBoolCaster(c) or not Minato_IsEnemyTarget(c,td) then
            return false
        endif
        set combo = core.lastE >= 0.0 and core.lastW >= core.lastE and MinatoClock - core.lastE <= Minato_ComboWindow*2.0 and MinatoClock - core.lastW <= Minato_ComboWindow
        call MinatoR_KS.Begin(c,td,false,combo)
        set core.lastE = -100.0
        set core.lastW = -100.0
        call Minato_Sound("R")
        return true
    endfunction

    function MinatoTR_Start takes unit c, unit td returns boolean
        local MinatoCore_KS core = Minato_Core(c)
        local boolean combo
        if core == 0 or not SpellBoolCaster(c) or not Minato_IsEnemyTarget(c,td) then
            return false
        endif
        set combo = core.lastE >= 0.0 and core.lastW >= core.lastE and MinatoClock - core.lastE <= Minato_ComboWindow*2.0 and MinatoClock - core.lastW <= Minato_ComboWindow
        call MinatoR_KS.Begin(c,td,true,combo)
        set core.lastE = -100.0
        set core.lastW = -100.0
        call Minato_Sound("TR")
        return true
    endfunction

//---------------- T: Kurama Chakra Mode --------------------------------------------------
    function MinatoT_Start takes unit c returns boolean
        local MinatoCore_KS core = Minato_Core(c)
        if core == 0 or core.kurama then
            return false
        endif
        set core.kurama = true
        set core.kuramaLeft = MinatoT_Duration
        set core.kuramaFx = AddSpecialEffectTarget(MinatoT_AuraModel,c,"origin")
        call core.SyncModeLevels()
        call core.RefreshButtons()
        call Minato_Sound("T")
        return true
    endfunction

//---------------- TQ: three kunai, no cast pause (attacks continue) ------------------------
    function MinatoTQ_Start takes unit c, real x, real y returns boolean
        local MinatoCore_KS core = Minato_Core(c)
        local real a
        local integer n = 0
        local integer k
        local unit cl
        if core == 0 or not SpellBoolCaster(c) then
            return false
        endif
        set a = Atan2(y-GetUnitY(c),x-GetUnitX(c))
        loop
            exitwhen n >= MinatoTQ_Kunai
            call MinatoQ_KS.Begin(c,c,GetUnitX(c)+MinatoQ_Range*Cos(a+(n-1)*MinatoTQ_Spread),GetUnitY(c)+MinatoQ_Range*Sin(a+(n-1)*MinatoTQ_Spread),a+(n-1)*MinatoTQ_Spread,1.0,false,0.0)
            set k = 0
            loop
                exitwhen k > 1
                set cl = core.AliveClone(k)
                if cl != null and SR2(c,cl) <= Minato_CloneRange then
                    call MinatoQ_KS.Begin(cl,c,GetUnitX(cl)+MinatoQ_Range*Cos(a+(n-1)*MinatoTQ_Spread),GetUnitY(cl)+MinatoQ_Range*Sin(a+(n-1)*MinatoTQ_Spread),a+(n-1)*MinatoTQ_Spread,Minato_CloneFactor(c),false,0.0)
                endif
                set k = k + 1
            endloop
            set n = n + 1
        endloop
        call Minato_Sound("TQ")
        set cl = null
        return true
    endfunction

//---------------- TW: targeted (long range) Rasengan ---------------------------------------
    function MinatoTW_Start takes unit c, unit td returns boolean
        local MinatoCore_KS core = Minato_Core(c)
        local integer lvl = GetUnitAbilityLevel(c,MinatoTW_ID)
        local real dmg = Minato_Agi(c)*(MinatoTW_DamageAgiBase+MinatoTW_DamageAgiStep*(lvl-1))
        local real ang
        local integer k = 0
        local unit cl
        if core == 0 or not SpellBoolCaster(c) or not Minato_IsEnemyTarget(c,td) then
            return false
        endif
        set ang = GAngle(td,c)
        call Minato_Teleport(c,GetUnitX(td)+80.0*Cos(ang),GetUnitY(td)+80.0*Sin(ang))
        call MinatoW_KS.Begin(c,c,td,1.0,MinatoW_CastTime,MinatoTW_Aoe,dmg,MinatoTW_ID)
        loop
            exitwhen k > 1
            set cl = core.AliveClone(k)
            if cl != null and SR2(c,cl) <= Minato_CloneRange then
                call PosUnit(cl,GetUnitX(td)-80.0*Cos(ang),GetUnitY(td)-80.0*Sin(ang))
                call MinatoW_KS.Begin(cl,c,td,Minato_CloneFactor(c),MinatoW_CastTime,MinatoTW_Aoe,dmg,MinatoTW_ID)
            endif
            set k = k + 1
        endloop
        set core.lastW = MinatoClock
        set core.lastWHit = MinatoClock + MinatoW_CastTime
        call Minato_Sound("TW")
        set cl = null
        return true
    endfunction

//---------------- TT: Bijuudama (clones never copy) ----------------------------------------
    function MinatoTT_Start takes unit c, real x, real y returns boolean
        local MinatoCore_KS core = Minato_Core(c)
        if core == 0 or not SpellBoolCaster(c) then
            return false
        endif
        call MinatoTT_KS.Begin(c,x,y)
        call Minato_Sound("TT")
        return true
    endfunction

//---------------- G: Hiraishin Fuuinjutsu --------------------------------------------------
    function MinatoG_Start takes unit c, unit td returns boolean
        local MinatoCore_KS core = Minato_Core(c)
        local MinatoMark_KS mark
        local real ang
        if core == 0 or td == null or GetUnitTypeId(td) == 0 then
            return false
        endif
        if IsUnitEnemy(td,GetOwningPlayer(c)) then
            if not Minato_IsEnemyTarget(c,td) then
                return false
            endif
            call MinatoMark_KS.Create(c,td,0,0,MinatoG_SealDuration,true)
        else
            // Ally: seal and pull the ally to the nearest kunai/mark (not the ally's own seal).
            call MinatoMark_KS.Create(c,td,0,0,MinatoG_SealDuration,true)
            set mark = MinatoMark_KS.Nearest(c,GetUnitX(td),GetUnitY(td),td)
            if mark != 0 and td != c then
                set ang = GetRandomReal(0,2*bj_PI)
                call Minato_Teleport(td,mark.x+MinatoG_AllyOffset*Cos(ang),mark.y+MinatoG_AllyOffset*Sin(ang))
            endif
        endif
        call core.RefreshButtons()
        call Minato_Sound("G")
        return true
    endfunction

//================================ System hooks ==========================================
    // DmgSys: outgoing damage while in Kurama mode (call once, next to CrocodileG_OffensiveDamage).
    function Minato_OutgoingDamage takes unit c, unit td, real amount returns real
        local MinatoCore_KS core
        if amount <= 0.0 or GetUnitTypeId(c) != Minato_ID or IsUnitIllusion(c) then
            return amount
        endif
        set core = MinatoCore_KS.Get(c)
        if core != 0 and core.kurama and IsUnitEnemy(td,GetOwningPlayer(c)) then
            return amount*(1.0+MinatoT_DamageBonus)
        endif
        return amount
    endfunction

    // Death.j: drop marks owned by / placed on the dead unit; end mode on death.
    function Minato_Death takes unit dead returns nothing
        local MinatoCore_KS core = MinatoCore_KS.Get(dead)
        call MinatoMark_KS.ClearUnit(dead)
        if core != 0 and core.kurama then
            call core.EndKurama()
        endif
    endfunction

    // LvlUpCheck / learn: keep alternate buttons on the same rank as their base.
    function Minato_OnLearn takes unit c returns nothing
        local MinatoCore_KS core = MinatoCore_KS.Get(c)
        if core != 0 then
            call core.SyncModeLevels()
        endif
    endfunction

    private function InitMinatoSpells takes nothing returns nothing
        // Registration is lazy (Minato_Register from the TEST start or first cast).
    endfunction
endlibrary
