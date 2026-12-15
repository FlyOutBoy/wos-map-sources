library AAUniversalTooltips initializer Init requires GearSystems, TooltipBuilder, WOSUI
    globals
        // Hashed once at map load (was StringHash(...) on every call).
        private integer SH_BARRAGAN_T = StringHash("barragan t")
        private integer SH_UT_MILIM_G_DMG = StringHash("milim g dmg")
        private integer SH_MODE_G = StringHash("mode g")
        private integer SH_MODE_R = StringHash("mode r")
        private integer SH_MORPH_E = StringHash("morph e")
        private integer SH_MORPH_R = StringHash("morph r")
        private integer SH_MORPH_T = StringHash("morph t")
        private integer SH_REV_Q = StringHash("rev q")
        private integer SH_STARK_T = StringHash("stark t")
    endglobals

    globals
        private hashtable HT_DATA = null
        private hashtable HT_DESC = null
        private hashtable HT_TIMERS = null
        private constant string NL = "|n"

        private unit TOOLTIP_FIELD_PROBE = null
        private unit array WATCHED_HERO
        private timer POLL_TIMER = null
        // Four metadata jobs per step. Pause for late UI batches.
        private constant real UTB_INIT_PERIOD = 0.0625
        private constant integer UTB_INIT_BATCH = 4
        private string array UTB_InitJobs
        private integer UTB_InitJobCount = 0
        private integer UTB_InitJobIndex = 1
        private boolean UTB_InitComplete = false
        private integer array UTB_PendingTips
        private integer UTB_PendingCount = 0

        private constant integer POLL_KEY_TYPE     = -101
        private constant integer POLL_KEY_STR      = -102
        private constant integer POLL_KEY_AGI      = -103
        private constant integer POLL_KEY_INT      = -104
        private constant integer POLL_KEY_ATTACK   = -105
        private constant integer POLL_KEY_NORMAL   = -106
        private constant integer POLL_KEY_MAGIC    = -107
        private constant integer POLL_KEY_PHYSICAL = -108

        private constant integer TIMER_KEY_PENDING = -201
        private constant real POLL_PERIOD = 5.00
        private integer POLL_SLOT = 0
        
        private timer array TPool
        private integer TCount = 0
    endglobals

    //===========================================================================
    // Снятие ограничений высоты контейнеров тултипов (UI Frame API)
    //===========================================================================
    private function FixTooltipBoxSize takes nothing returns nothing
        local framehandle tooltip = BlzGetFrameByName("CommandBarTooltip", 0)
        local framehandle tooltipText = BlzGetFrameByName("CommandBarTooltipText", 0)
        local framehandle itemTooltip = BlzGetFrameByName("InventoryBarTooltip", 0)
        local framehandle itemTooltipText = BlzGetFrameByName("InventoryBarTooltipText", 0)
        
        if tooltipText != null then
            call BlzFrameSetSize(tooltipText, 0.28, 0.0)
        endif
        if tooltip != null then
            call BlzFrameSetSize(tooltip, 0.28, 0.0)
            call BlzFrameClearAllPoints(tooltip)
            call BlzFrameSetAbsPoint(tooltip, FRAMEPOINT_BOTTOMLEFT, 0.256, 0.106)
        endif
        
        if itemTooltipText != null then
            call BlzFrameSetSize(itemTooltipText, 0.28, 0.0)
        endif
        if itemTooltip != null then
            call BlzFrameSetSize(itemTooltip, 0.28, 0.0)
            call BlzFrameClearAllPoints(itemTooltip)
            call BlzFrameSetAbsPoint(itemTooltip, FRAMEPOINT_BOTTOMLEFT, 0.256, 0.106)
        endif
        
        set tooltipText = null
        set tooltip = null
        set itemTooltipText = null
        set itemTooltip = null
    endfunction

    private function InitTooltipFrameFix takes nothing returns nothing
        call WUI_OnReady(function FixTooltipBoxSize)
    endfunction

    //===========================================================================
    // Утилиты таймеров и форматирования
    //===========================================================================
    private function GetT takes nothing returns timer
        if TCount > 0 then
            set TCount = TCount - 1
            return TPool[TCount]
        endif
        return CreateTimer()
    endfunction

    private function RelT takes timer t returns nothing
        call PauseTimer(t)
        call FlushChildHashtable(HT_TIMERS, GetHandleId(t))
        set TPool[TCount] = t
        set TCount = TCount + 1
    endfunction

    private function FormatReal takes real x returns string
        if (x - R2I(x) == 0.0) then
            return I2S(R2I(x))
        endif
        return R2SW(x, 1, 2)
    endfunction
    // 09.12: "a / b / c / d / e" for a 5-level value base + step * (level - 1)
    public function T_Steps5 takes real base, real step returns string
        return FormatReal(base) + " / " + FormatReal(base + step) + " / " + FormatReal(base + step * 2) + " / " + FormatReal(base + step * 3) + " / " + FormatReal(base + step * 4)
    endfunction
    
    // 09.12: "<L:a/b/c/d/e>" (level-highlighted) from base + step.
    public function T_L5 takes real base, real step returns string
        return "<L:" + FormatReal(base) + "/" + FormatReal(base + step) + "/" + FormatReal(base + step * 2) + "/" + FormatReal(base + step * 3) + "/" + FormatReal(base + step * 4) + ">"
    endfunction
    
    // 09.12: Charge (dash at a target) line, built from the GearSystems chase constants.
    // Abilities are listed in UTB_RegisterChase; SpellData.create/createAlt append the line.
    public function T_Charge takes boolean refund returns string
        local string s = "|cfff4f8fcCharge:|r while dashing at the target, damage resistance below " + FormatReal(WOS_CHASE_RES_CAP) + "% is raised by up to +" + FormatReal(WOS_CHASE_RES_ADD) + "% (max " + FormatReal(WOS_CHASE_RES_CAP) + "% before resistance penetration). The chase reaches at least the start distance + " + FormatReal(WOS_CHASE_SLACK) + "."
        if refund then
            set s = s + " On a miss, " + FormatReal(WOS_CHASE_REFUND_CD) + "% of the cooldown and all mana are returned."
        endif
        return s + "|n"
    endfunction

    public function T_Invul takes real val returns string
        if val == 0 then 
            return "" 
        endif
        return "|cffff3333Iframe: " + FormatReal(val) + " sec|r|n"
    endfunction

    public function T_Bonus takes string source, string text returns string
        if text == "" then 
            return "" 
        endif
        if source == "Winter's Scar" then
            return "|n|cffffa500[" + source + "]:|r " + text + "|n"
        endif
        return "|cffffa500[" + source + "]:|r " + text + "|n"
    endfunction

    public function T_Prop takes string name, real val returns string
        if val == 0 then 
            return "" 
        endif
        return "|cfff4f8fc" + name + ":|r " + I2S(R2I(val)) + "|n"
    endfunction
    
    public function T_PropS takes string name, string val returns string
        if val == "" or val == null then
            return ""
        endif
        if name == "Iframe" then
            return "|cffff3333Iframe: " + val + "|r|n"
        endif
        return "|cfff4f8fc" + name + ":|r " + val + "|n"
    endfunction

    public function T_Dur takes string name, real val returns string
        if val == 0 then 
            return "" 
        endif
        return "|cfff4f8fc" + name + ":|r " + FormatReal(val) + " sec|n"
    endfunction

    public function T_Stun takes real val returns string
        if val == 0 then 
            return "" 
        endif
        return "|cfff4f8fcStun:|r " + FormatReal(val) + " sec|n"
    endfunction

    public function T_Push takes real val returns string
        if val == 0 then 
            return "" 
        endif
        return "|cfff4f8fcKnockback:|r " + I2S(R2I(val)) + "|n"
    endfunction

    public function T_Rad takes real val returns string
        if val == 0 then 
            return "" 
        endif
        return "|cfff4f8fcRadius:|r " + I2S(R2I(val)) + "|n"
    endfunction

    public function T_RadExp takes real val, real exp returns string
        if val == 0 then 
            return "" 
        endif
        if exp == 0 then 
            return "|cfff4f8fcRadius:|r " + I2S(R2I(val)) + "|n" 
        endif
        return "|cfff4f8fcRadius:|r " + I2S(R2I(val)) + " (Explosion " + I2S(R2I(exp)) + ")|n"
    endfunction

    public function T_Slow takes real percent, real dur returns string
        if percent <= 0.0 or dur <= 0.0 then
            return ""
        endif
        return "|cfff4f8fcSlow:|r " + FormatReal(percent) + "% for " + FormatReal(dur) + " sec|n"
    endfunction

    public function T_Root takes real dur returns string
        if dur == 0 then 
            return "" 
        endif
        return "|cfff4f8fcRoot:|r " + FormatReal(dur) + " sec|n"
    endfunction

    public function T_Silence takes real dur returns string
        if dur == 0 then 
            return "" 
        endif
        return "|cfff4f8fcSilence:|r " + FormatReal(dur) + " sec|n"
    endfunction
    
    public function T_Element takes integer elem returns string
        if elem == 1 then
            return "|cfff4f8fcApplies:|r Fire debuff|n"
        elseif elem == 2 then
            return "|cfff4f8fcApplies:|r Water debuff|n"
        elseif elem == 3 then
            return "|cfff4f8fcApplies:|r Electro debuff|n"
        elseif elem == 12 then
            return "|cfff4f8fcApplies:|r Dendro debuff|n"
        endif
        return ""
    endfunction
    
    public function T_Cast takes real val returns string
        if val == 0 then 
            return "" 
        endif
        return "|cfff4f8fcCast Time:|r " + FormatReal(val) + " sec|n"
    endfunction

    public function T_Duration takes real val returns string
        if val == 0 then 
            return "" 
        endif
        return "|cfff4f8fcDuration:|r " + FormatReal(val) + " sec|n"
    endfunction

    public function T_CastInvul takes real val returns string
        if val == 0 then 
            return "" 
        endif
        return T_Cast(val) + T_Invul(val)
    endfunction

    public function T_DurationInvul takes real val returns string
        if val == 0 then 
            return "" 
        endif
        return T_Duration(val) + T_Invul(val)
    endfunction
    
    public function FormatInt takes real val returns string
        return I2S(R2I(val))
    endfunction

    public function T_Decor takes real val returns string
        return I2S(R2I(val))
    endfunction

    public function T_DecorExp takes real baseDmg, real expDmg returns string
        return I2S(R2I(baseDmg)) + " (Explosion " + I2S(R2I(expDmg)) + ")"
    endfunction

    public function T_DecorFlight takes real baseDmg, real flightDmg, real expDmg returns string
        return I2S(R2I(baseDmg)) + " (Flight " + I2S(R2I(flightDmg)) + " / Explosion " + I2S(R2I(expDmg)) + ")"
    endfunction

    public function T_DecorAoe takes real dmg, real aoe returns string
        return I2S(R2I(dmg)) + " (Radius " + I2S(R2I(aoe)) + ")"
    endfunction
    
    public function T_DurAuto takes real val, boolean isInvul returns string
        if val == 0 then 
            return "" 
        endif
        if isInvul then
            return T_Duration(val) + T_Invul(val)
        endif
        return "|cfff4f8fcDuration:|r " + FormatReal(val) + " sec|n"
    endfunction

    public function T_CastAuto takes real val, boolean isInvul returns string
        if val == 0 then 
            return "" 
        endif
        if isInvul then
            return T_Cast(val) + T_Invul(val)
        endif
        return "|cfff4f8fcCast Time:|r " + FormatReal(val) + " sec|n"
    endfunction

    // Keep cast and active protection distinct without printing Iframe twice.
    public function T_CastDurationAuto takes real castTime, boolean castInvul, real duration, boolean activeInvul returns string
        if castInvul and activeInvul and castTime > 0.0 and duration > 0.0 then
            return T_CastAuto(castTime, false) + T_DurAuto(duration, false) + T_PropS("Iframe", FormatReal(castTime) + " sec (cast), " + FormatReal(duration) + " sec (active)")
        endif
        return T_CastAuto(castTime, castInvul) + T_DurAuto(duration, activeInvul)
    endfunction

    public function T_InvulAuto takes real val, boolean isInvul returns string
        if not isInvul or val == 0 then 
            return "" 
        endif
        return T_Invul(val)
    endfunction
    
    public function T_Debuff takes string debuffName returns string
        if debuffName == "" or debuffName == null then
            return ""
        endif
        return "|cfff4f8fcApplies:|r " + debuffName + " debuff|n"
    endfunction

    //===========================================================================
    // Парсеры и Нормализация
    //===========================================================================
    private function GetListElement takes string list, integer index returns string
        local integer i = 0
        local integer len = StringLength(list)
        local integer start = 0
        local integer current = 1
        local string char = ""
        
        if index <= 0 then
            return list
        endif
        
        loop
            exitwhen i >= len
            set char = SubString(list, i, i + 1)
            if char == "/" then
                if current == index then
                    return SubString(list, start, i)
                endif
                set start = i + 1
                set current = current + 1
            endif
            set i = i + 1
        endloop
        
        return SubString(list, start, len)
    endfunction

    private function ResolveLevelTags takes string src, integer lvl returns string
        local integer i = 0
        local integer len = 0
        local integer startPos = -1
        local integer endPos = -1
        local string listStr = ""
        local string result = src
        
        if src == "" or src == null then
            return ""
        endif


        
        loop
            set len = StringLength(result)
            set i = 0
            set startPos = -1
            set endPos = -1
            
            loop
                exitwhen i > len - 3
                if SubString(result, i, i + 3) == "<L:" then
                    set startPos = i
                    exitwhen true
                endif
                set i = i + 1
            endloop
            
            exitwhen startPos == -1
            
            set i = startPos + 3
            loop
                exitwhen i >= len
                if SubString(result, i, i + 1) == ">" then
                    set endPos = i
                    exitwhen true
                endif
                set i = i + 1
            endloop
            
            if endPos != -1 then
                set listStr = SubString(result, startPos + 3, endPos)
                set result = SubString(result, 0, startPos) + GetListElement(listStr, lvl) + SubString(result, endPos + 1, len)
            else
                exitwhen true
            endif
        endloop
        
        return result
    endfunction

    private function ParseLevelTags takes string src, integer lvl returns string
        local integer key
        local string result
        if src == "" or src == null then
            return ""
        endif
        set key = StringHash(src)
        // A template without level tags has the same result for every rank.
        set result = LoadStr(HT_DESC, key, 0)
        if result == src then
            return src
        endif
        set result = LoadStr(HT_DESC, key, lvl)
        if result == null then
            set result = ResolveLevelTags(src, lvl)
            if result == src then
                call SaveStr(HT_DESC, key, 0, result)
            else
                call SaveStr(HT_DESC, key, lvl, result)
            endif
        endif
        return result
    endfunction

    private function StringReplace takes string src, string oldStr, string newStr returns string
        local integer i = 0
        local integer start = 0
        local integer len = StringLength(src)
        local integer oldLen = StringLength(oldStr)
        local string result = ""
        if oldLen == 0 then
            return src
        endif
        loop
            exitwhen i > len - oldLen
            if SubString(src, i, i + oldLen) == oldStr then
                set result = result + SubString(src, start, i) + newStr
                set i = i + oldLen
                set start = i
            else
                set i = i + 1
            endif
        endloop
        if start == 0 then
            return src
        endif
        return result + SubString(src, start, len)
    endfunction

    private function NormalizeDesc takes string s returns string
        local integer len = StringLength(s)
        local integer i = 0
        local integer start = 0
        local integer endPos
        local string res = ""
        local string c
        if s == null or s == "" then
            return ""
        endif
        loop
            exitwhen i >= len
            set c = SubString(s, i, i + 1)
            if c == "\n" or c == "\r" then
                set res = res + SubString(s, start, i)
                if c == "\n" then
                    set res = res + "|n"
                endif
                set start = i + 1
            endif
            set i = i + 1
        endloop
        if start != 0 then
            set s = res + SubString(s, start, len)
            set len = StringLength(s)
        endif
        set endPos = len
        loop
            exitwhen endPos == 0
            if SubString(s, endPos - 1, endPos) == " " then
                set endPos = endPos - 1
            elseif endPos >= 2 and SubString(s, endPos - 2, endPos) == "|n" then
                set endPos = endPos - 2
            else
                exitwhen true
            endif
        endloop
        if endPos == len then
            return s
        endif
        return SubString(s, 0, endPos)
    endfunction

    private function LoreOnly takes string text returns string
        // 04.12: old object texts bake the stats block with a yellow marker (|cffffcc00) - cut both.
        local integer i = 0
        local integer limit = StringLength(text)-30
        loop
            exitwhen i > limit
            if SubString(text,i,i+4) == "|n|n" and SubString(text,i+14,i+30) == "Ability Stats:|r" then
                if SubString(text,i+4,i+14) == "|cfff4f8fc" or SubString(text,i+4,i+14) == "|cffffcc00" then
                    return SubString(text,0,i)
                endif
            endif
            set i = i+1
        endloop
        return text
    endfunction

    private function CaptureDesc takes integer abilId returns nothing
        if not HaveSavedString(HT_DATA, abilId, 9999) then
            // Object Data also contains a complete static fallback. Keep only
            // its lore when adding live hero damage and item cooldown changes.
            call SaveStr(HT_DATA, abilId, 9999, NormalizeDesc(LoreOnly(BlzGetAbilityExtendedTooltip(abilId, 0))))
        endif
    endfunction

    public function GetDesc takes integer abilId returns string
        if HaveSavedString(HT_DATA, abilId, 9999) then
            return LoadStr(HT_DATA, abilId, 9999)
        endif
        return NormalizeDesc(LoreOnly(BlzGetAbilityExtendedTooltip(abilId, 0)))
    endfunction

    private function FormulaStr takes integer statType, real statBase, real statStep, real staticBase, real staticStep, integer lvl returns string
        local string statName = ""
        local string s = ""
        local real st = 0.0
        
        if statType == 1 then
            set statName = "Strength"
        elseif statType == 2 then
            set statName = "Agility"
        elseif statType == 3 then
            set statName = "Intelligence"
        elseif statType == 4 then
            set statName = "Attack"
        endif

        if (statBase != 0.0 or statStep != 0.0) then
            set s = statName + " x " + FormatReal(statBase + statStep * (lvl - 1))
            set st = staticBase + staticStep * (lvl - 1)
            if (st != 0.0) then
                set s = s + " + " + FormatReal(st)
            endif
        else
            set s = FormatReal(staticBase + staticStep * (lvl - 1))
        endif
        return s
    endfunction

    private function FormulaList takes integer statType, real statBase, real statStep, real staticBase, real staticStep, integer maxLv returns string
        local string statName = ""
        local string s = ""
        local integer i = 1
        local boolean sameStat = (statStep == 0.0)
        local boolean sameStatic = (staticStep == 0.0)
        
        if statType == 1 then
            set statName = "Strength"
        elseif statType == 2 then
            set statName = "Agility"
        elseif statType == 3 then
            set statName = "Intelligence"
        elseif statType == 4 then
            set statName = "Attack"
        endif

        if (statBase != 0.0 or statStep != 0.0) then
            set s = statName + " x "
            if sameStat then
                set s = s + FormatReal(statBase)
            else
                loop
                    exitwhen i > maxLv
                    if (i > 1) then
                        set s = s + "/"
                    endif
                    set s = s + FormatReal(statBase + statStep * (i - 1))
                    set i = i + 1
                endloop
            endif
            
            if (staticBase != 0.0 or staticStep != 0.0) then
                set s = s + " + "
                if sameStatic then
                    set s = s + FormatReal(staticBase)
                else
                    set i = 1
                    loop
                        exitwhen i > maxLv
                        if (i > 1) then
                            set s = s + "/"
                        endif
                        set s = s + FormatReal(staticBase + staticStep * (i - 1))
                        set i = i + 1
                    endloop
                endif
            endif
        else
            if sameStatic then
                set s = FormatReal(staticBase)
            else
                loop
                    exitwhen i > maxLv
                    if (i > 1) then
                        set s = s + "/"
                    endif
                    set s = s + FormatReal(staticBase + staticStep * (i - 1))
                    set i = i + 1
                endloop
            endif
        endif
        return s
    endfunction

    // Same numeric source for the builder and the TEST range presentation.
    private function ReadCastRange takes ability ab, integer level returns real
        if ab == null or level < 1 then
            return 0.0
        endif
        return BlzGetAbilityRealLevelField(ab, ABILITY_RLF_CAST_RANGE, level - 1)
    endfunction

// TEST-only read-only presentation of actual hero distance formulas.
// All values come from hero globals/state; never alter native cast limits or RNG.


function ARules_GetPreviewSource takes integer abilId returns integer
    if abilId == InoriEAlt_ID or abilId == InoriEE_ID then
        return InoriE_ID
    elseif abilId == InoriT3_ID then
        return InoriT_ID
    elseif abilId == KyorakuT0_ID or abilId == KyorakuT1_ID or abilId == KyorakuT2_ID or abilId == KyorakuT3_ID or abilId == KyorakuT5_ID or abilId == KyorakuTSkip_ID then
        return KyorakuT_ID
    elseif abilId == TsunaT2_ID then
        return TsunaT_ID
    endif
    return abilId
endfunction

function ARules_GetCastRange takes unit hero, integer abilId, ability ab, integer level returns real
    local integer uid = GetHandleId(hero)
    local integer owner = GetHandleId(GetOwningPlayer(hero))
    local real radius
    if ab == null or level <= 0 then
        return 0.0
    endif
    if abilId == StarrkQ_ID then
        if LoadInteger(hs, uid, SH_STARK_T) == 1 then
            return BlzGetAbilityRealLevelField(ab, ABILITY_RLF_CAST_RANGE, level - 1)
        endif
        set radius = StarrkQ_RangeBase + StarrkQ_RangeStep * (level - 1)
        if LoadInteger(hs, owner, SH_MORPH_E) != 0 then
            set radius = radius + StarrkEQ_RangeBonus
        endif
        return radius
    elseif abilId == HarribelQ_ID then
        if LoadInteger(hs, owner, SH_MORPH_E) != 0 then
            return HarribelQ_RangeBase
        endif
        return HarribelQ_RangeBase + HarribelQ_RangeStep * (level - 1)
    elseif abilId == HarribelR2_ID then
        return HarribelER_RangeBase + HarribelER_RangeStep * (GetUnitAbilityLevel(hero, HarribelR_ID) - 1)
    elseif abilId == BarraganQ_ID then
        set radius = BarraganQ_RangeBase + BarraganQ_RangeStep * (level - 1)
        if LoadInteger(hs, owner, SH_MORPH_E) != 0 then
            set radius = radius + BarraganEQ_RangeAdd
            // Both E variants spawn 150 forward and advance a full step before
            // testing the strict > limit: 70 for EQ, 140 for ETQ.
            if LoadInteger(hs, uid, SH_BARRAGAN_T) > 0 then
                return 150.0 + (R2I(radius / 140.0) + 1) * 140.0
            endif
            return 150.0 + (R2I(radius / 70.0) + 1) * 70.0
        endif
        return radius
    elseif abilId == TsunaQ_ID then
        if GetUnitAbilityLevel(hero, TsunaW_Buff_ID) > 0 then
            return TsunaQ_Range + TsunaWQ_AddRange
        endif
        return TsunaQ_Range
    elseif abilId == AlterSaberQ_ID then
        if LoadInteger(hs, uid, SH_MODE_R) > 0 then
            return AlterSaberRQ_Range
        endif
        return AlterSaberQ_Range
    elseif abilId == AlucardQ_ID then
        return AlucardQ_GetFormRange(hero, level)
    elseif abilId == AlucardE_ID then
        set radius = AlucardE_RangeBase + AlucardE_RangeStep * (level - 1)
        if LoadInteger(hs, owner, SH_MORPH_R) == 1 then
            set radius = radius - 350.0
        endif
        return radius
    elseif abilId == BambiettaQ_ID then
        if LoadInteger(hs, owner, SH_MORPH_T) > 0 then
            // Random projectile spread is displayed by its maximum envelope.
            return BambiettaTQ_RangeBase + BambiettaTQ_RangeStep * (level - 1) + 150.0
        endif
        return BambiettaQ_RangeBase + BambiettaQ_RangeStep * (level - 1)
    elseif abilId == BambiettaW_ID then
        return BambiettaW_RangeBase + BambiettaW_RangeStep * (level - 1) + 200.0
    elseif abilId == BambiettaE_ID then
        if LoadInteger(hs, owner, SH_MORPH_T) > 0 then
            return BambiettaTE_RangeBase + BambiettaTE_RangeStep * (level - 1) + 650.0
        endif
        return BambiettaE_RangeBase + BambiettaE_RangeStep * (level - 1) + 350.0
    elseif abilId == InoriQ_ID then
        return InoriQ_GetRange(hero, level)
    elseif abilId == InoriQ2_ID then
        return InoriEQ_Range + InoriEQ_RangeStep * level
    elseif abilId == InoriQ3_ID then
        return InoriEQ_Range + InoriEQ_RangeStep * IMaxBJ(1, IMaxBJ(level, GetUnitAbilityLevel(hero, InoriQ_ID))) // 15.12: как оффенсив Q
    elseif abilId == InoriR2_ID then
        return InoriR2_MaxRange
    elseif abilId == NatsuQ_ID then
        if LoadInteger(hs, uid, SH_MODE_G) > 0 then
            if LoadInteger(hs, uid, SH_REV_Q) > 0 then
                return NatsuQ_Range3
            endif
            return NatsuQ_Range2
        endif
        return NatsuQ_Range
    elseif abilId == AstaQ_ID then
        // Projectile starts 200 behind the hero; final blast center is 425
        // ahead of it. Preserve the source's net +225 endpoint offset.
        return AstaQ_RangeBase + AstaQ_RangeStep * (level - 1) + 225.0
    elseif abilId == AstaQ2_ID then
        return AstaQ2_RangeBase + AstaQ2_RangeStep * (level - 1) + 225.0
    elseif abilId == AstaW_ID then
        return AstaW_RangeBase + AstaW_RangeStep * (level - 1)
    elseif abilId == LaxusQ2_ID then
        return LaxusQ_Range2
    elseif abilId == MahoragaE_ID then
        return MahoragaE_Range + MahoragaE_ClickRangeBonus
    elseif abilId == MahoragaE3_ID or abilId == MahoragaGE2_ID then
        return MahoragaE3_Range
    elseif abilId == TsunaE_ID then
        return TsunaE_RangeBase + TsunaE_RangeAdd * (level - 1)
    elseif abilId == DarkShikiQ_ID then
        return DarkShikiQ_RangeBase + DarkShikiQ_RangeStep * (level - 1)
    elseif abilId == FrostnovaR_ID then
        return FrostnovaR_Range
    elseif abilId == RaidenQ_ID and LoadInteger(hs, uid, StringHash("raiden t")) > 0 then
        return RaidenTQ_Range
    elseif abilId == FrierenW2_ID then
        return FrierenW2_Range
    elseif abilId == FrierenT2_ID then
        return FrierenT2_Range
    elseif abilId == FrierenQ_ID then
        return FrierenQ_RangeBase + FrierenQ_RangeStep * (level - 1)
    elseif abilId == KiritoQ_ID then
        return KiritoQ_RangeBase + KiritoQ_RangeStep * (level - 1)
    elseif abilId == MilimE_ID then
        return MilimE_RangeBase + MilimE_RangeStep * (level - 1)
    elseif abilId == OkarunQ_ID then
        return OkarunQ_RangeBase + OkarunQ_RangeStep * (level - 1)
    elseif abilId == PatriotQ_ID then
        return PatriotQ_RangeBase + PatriotQ_RangeStep * (level - 1)
    elseif abilId == PatriotR_ID then
        return PatriotR_RangeBase + PatriotR_RangeStep * (level - 1)
    elseif abilId == RimuruQ_ID then
        return RimuruQ_RangeBase + RimuruQ_RangeStep * (level - 1)
    elseif abilId == RimuruE_ID then
        return RimuruE_Range
    elseif abilId == RimuruE4_ID then
        return RimuruE4_Range
    elseif abilId == RimuruW2_ID then
        return RimuruW2_Range
    elseif abilId == TakeshiQ_ID then
        return TakeshiQ_RangeBase + TakeshiQ_RangeStep * (level - 1)
    elseif abilId == TojiW_ID then
        return TojiW_RangeBase + TojiW_RangeStep * (level - 1)
    elseif abilId == TojiE_ID then
        return TojiE_RangeBase + TojiE_RangeStep * (level - 1)
    elseif abilId == GojoQ_ID then
        if level >= 3 then
            return GojoQLvl2_Range
        endif
    elseif abilId == GojoW_ID then
        if level >= 3 then
            return GojoWLvl2_Range
        endif
    elseif abilId == GojoW2_ID then
        return GojoWLvl3_Range
    elseif abilId == AlterSaberW2_ID then
        return AlterSaberW2_Range
    elseif abilId == BarraganT2_ID then
        return BarraganT2_Range
    elseif abilId == CrocodileQ_ID then
        return CrocodileQ_Distance
    elseif abilId == CrocodileE_ID then
        return CrocodileE_Distance
    elseif abilId == Erza2R_ID then
        return Erza2R_Range
    elseif abilId == Erza3T_ID then
        return Erza3T_Range
    elseif abilId == Erza5W_ID then
        return Erza5W_Range
    elseif abilId == Erza6Q_ID then
        return Erza6Q_Range
    elseif abilId == Erza7Q_ID then
        return Erza7Q_Range
    elseif abilId == MilimQ_ID then
        return MilimQ_Range
    elseif abilId == MilimT2_ID then
        return MilimT2_BeamRange
    elseif abilId == NatsuT_ID then
        return NatsuT_Range
    elseif abilId == OkarunR_ID then
        return OkarunR_Range
    elseif abilId == RaidenE_ID then
        return RaidenE_Range
    elseif abilId == TakeshiW_ID then
        return TakeshiW_Range + TakeshiW_RangeStep * (level - 1)
    elseif abilId == TakeshiGQ_ID then
        return TakeshiGQ_Range
    elseif abilId == TsunaQ2_ID then
        return TsunaQ2_MissileRange
    elseif abilId == TsunaW3_ID then
        return TsunaW3_Range
    endif
    // Native live field already covers Barragan W and all untouched point/unit
    // casts. Push/pull, attack, leash/search and secondary travel are not cast range.
    return BlzGetAbilityRealLevelField(ab, ABILITY_RLF_CAST_RANGE, level - 1)
endfunction

// Click range (red circle / first Range number): the live native cast range,
// i.e. where the Object Editor lets the player click. Scripted travel, spawn
// offsets and areas belong to the white reach (ARules_GetCastRange + impact).
function ARules_GetClickRange takes unit hero, integer abilId, ability ab, integer level returns real
    if ab == null or level <= 0 then
        return 0.0
    endif
    return BlzGetAbilityRealLevelField(ab, ABILITY_RLF_CAST_RANGE, level - 1)
endfunction


    // The builder and circle share the audited live hero formulas.
    private function ReadHeroCastRange takes unit hero, integer abilId, ability ab, integer level returns real
        return ARules_GetCastRange(hero, abilId, ab, level)
    endfunction

    private function ListRealField takes ability ab, abilityreallevelfield field, integer minLv, integer maxLv returns string
        local string s = ""
        local real v = 0.0
        local real first = 0.0
        local boolean same = true
        local integer i = minLv
        if (ab == null) then
            return ""
        endif
        loop
            exitwhen i > maxLv
            if field == ABILITY_RLF_CAST_RANGE then
                set v = ReadCastRange(ab, i)
            else
                set v = BlzGetAbilityRealLevelField(ab, field, i - 1)
            endif
            if (i == minLv) then
                set first = v
            elseif (v != first) then
                set same = false
            endif
            if (i > minLv) then
                set s = s + "/"
            endif
            set s = s + FormatReal(v)
            set i = i + 1
        endloop
        if (same) then
            return FormatReal(first)
        endif
        return s
    endfunction

    private function ListCooldown takes integer abilId, integer minLv, integer maxLv returns string
        local string s = ""
        local real v = 0.0
        local real first = 0.0
        local boolean same = true
        local integer i = minLv
        loop
            exitwhen i > maxLv
            set v = BlzGetAbilityCooldown(abilId, i - 1)
            if (i == minLv) then
                set first = v
            elseif (v != first) then
                set same = false
            endif
            if (i > minLv) then
                set s = s + "/"
            endif
            set s = s + FormatReal(v)
            set i = i + 1
        endloop
        if (same) then
            return FormatReal(first)
        endif
        return s
    endfunction

    private function ListMana takes integer abilId, integer minLv, integer maxLv returns string
        local string s = ""
        local integer v = 0
        local integer first = 0
        local boolean same = true
        local integer i = minLv
        loop
            exitwhen i > maxLv
            set v = BlzGetAbilityManaCost(abilId, i - 1)
            if (i == minLv) then
                set first = v
            elseif (v != first) then
                set same = false
            endif
            if (i > minLv) then
                set s = s + "/"
            endif
            set s = s + I2S(v)
            set i = i + 1
        endloop
        if (same) then
            return I2S(first)
        endif
        return s
    endfunction

    //===========================================================================
    // База Данных Способностей и Героев
    //===========================================================================
    // Shared notices are placed after lore and before the first stat block.
    private function FilterIframe takes string text, boolean notices returns string
        local integer i = 0
        local integer start = 0
        local integer length = StringLength(text)
        local string line
        local string result = ""
        loop
            exitwhen i > length
            if i == length or SubString(text, i, i+2) == "|n" then
                set line = SubString(text, start, i)
                if (SubString(line, 0, 17) == "|cffff3333Iframe:") == notices then
                    if result != "" then
                        set result = result + "|n"
                    endif
                    set result = result + line
                endif
                set i = i+2
                set start = i
            else
                set i = i+1
            endif
        endloop
        set i = StringLength(result)
        loop
            exitwhen i < 2 or SubString(result, i-2, i) != "|n"
            set result = SubString(result, 0, i-2)
            set i = i-2
        endloop
        return result
    endfunction

    struct SpellData
        integer abilId
        integer maxLv
        integer dmgType
        integer statType
        real statBase
        real statStep
        real staticBase
        real staticStep
        string mecha
        string bonus
        integer formId = 0
        real bMult1 = 0.0
        real bMult2 = 0.0

        integer dmgType2 = 0
        string dmgName2 = ""
        integer statType2 = 0
        real statBase2 = 0.0
        real statStep2 = 0.0
        real staticBase2 = 0.0
        real staticStep2 = 0.0
        string decor = ""
        boolean cdAfterDur = false
        // Ability whose cooldown the tooltip shows (0 = this ability), e.g. Gojo T2 -> Purple.
        integer cdFrom = 0
        boolean previewChannel = false
        boolean previewDirected = false
        boolean initialTipsQueued = false
        // > 0: the object's cast range is only a "click anywhere" range (99999);
        // tooltip and preview show this real reach instead, with no click ring.
        real fixedReach = 0.0

        method setFixedReach takes real reach returns thistype
            set this.fixedReach = reach
            return this
        endmethod

        // Appends mechanic lines (Iframe, Duration...) to an existing registration.
        method addMech takes string s returns thistype
            if s == "" or s == null then
                return this
            endif
            if this.mecha != "" and this.mecha != null and SubString(this.mecha, StringLength(this.mecha) - 2, StringLength(this.mecha)) != "|n" then
                set this.mecha = this.mecha + "|n"
            endif
            if this.mecha == null then
                set this.mecha = ""
            endif
            set this.mecha = this.mecha + s
            call this.QueueInitialTips()
            return this
        endmethod

        // Static (learn/level) Range line: none for self-centred instants,
        // the real reach for "click anywhere" spells, else the object cast range.
        method staticRange takes ability ab, integer fromLv, integer toLv returns string
            if this.fixedReach > 0.0 then
                return FormatReal(this.fixedReach)
            endif
            if this.previewChannel and not this.previewDirected then
                return ""
            endif
            return ListRealField(ab, ABILITY_RLF_CAST_RANGE, fromLv, toLv)
        endmethod

        method setPreviewDirected takes nothing returns thistype
            set this.previewDirected = true
            return this
        endmethod

        method setPreviewChannel takes nothing returns thistype
            set this.previewChannel = true
            return this
        endmethod

        method setBonusMults takes real m1, real m2 returns thistype
            set this.bMult1 = m1
            set this.bMult2 = m2
            return this
        endmethod

        method setSecondDamage takes integer dmgType, string name, integer statType, real sBase, real sStep, real stBase, real stStep returns thistype
            set this.dmgType2 = dmgType
            set this.dmgName2 = name
            set this.statType2 = statType
            set this.statBase2 = sBase
            set this.statStep2 = sStep
            set this.staticBase2 = stBase
            set this.staticStep2 = stStep
            call this.QueueInitialTips()
            return this
        endmethod

        method setDecor takes string d returns thistype
            set this.decor = d
            call this.QueueInitialTips()
            return this
        endmethod

        method setCdAfterDuration takes boolean flag returns thistype
            set this.cdAfterDur = flag
            call this.QueueInitialTips()
            return this
        endmethod

        method setCooldownFrom takes integer abilId returns thistype
            set this.cdFrom = abilId
            call this.QueueInitialTips()
            return this
        endmethod

        private method QueueInitialTips takes nothing returns nothing
            if this.formId != 0 then
                return
            endif
            if UTB_InitComplete then
                call this.SetInitialTips()
            elseif not this.initialTipsQueued then
                set this.initialTipsQueued = true
                set UTB_PendingTips[UTB_PendingCount] = this
                set UTB_PendingCount = UTB_PendingCount + 1
            endif
        endmethod

        method SetInitialTips takes nothing returns nothing
            local string mechanic
            local string bonus
            local string desc
            local TooltipBuilder builder
            local integer i = 1
            local unit dummy
            local ability ab
            local string descBody
            local string descIframe
            local string bns

            if this.formId != 0 then
                return
            endif

            set desc = GetDesc(this.abilId)
            set descBody = FilterIframe(desc, false)
            set descIframe = FilterIframe(desc, true)
            set dummy = TOOLTIP_FIELD_PROBE
            set bns = this.bonus

            if (this.bMult1 != 0.0) then
                set bns = StringReplace(bns, "<V1>", "0")
            endif
            if (this.bMult2 != 0.0) then
                set bns = StringReplace(bns, "<V2>", "0")
            endif

            set ab = null
            if this.fixedReach <= 0.0 and (not this.previewChannel or this.previewDirected) then
                call UnitAddAbility(dummy, this.abilId)
                set ab = BlzGetUnitAbility(dummy, this.abilId)
            endif

            // Меню изучения (V)
            set builder = TooltipBuilder.create()
            set mechanic = ParseLevelTags(this.mecha, 0)
            set bonus = ParseLevelTags(bns, 0)
            call builder.addDescription(descBody)
            call builder.addBonus(FilterIframe(bonus, false))
            call builder.addIframe(descIframe)
            call builder.addIframe(FilterIframe(bonus, true))
            call builder.addIframe(FilterIframe(mechanic, true))
            if (this.statBase != 0 or this.statStep != 0 or this.staticBase != 0 or this.staticStep != 0) then
                call builder.addDamage(this.dmgType, FormulaList(this.statType, this.statBase, this.statStep, this.staticBase, this.staticStep, this.maxLv))
            endif
            if (this.dmgType2 != 0) then
                call builder.addCustomDamage(this.dmgType2, this.dmgName2, FormulaList(this.statType2, this.statBase2, this.statStep2, this.staticBase2, this.staticStep2, this.maxLv))
            endif
            call builder.addRange(this.staticRange(ab, 1, this.maxLv))
            call builder.addMechanic(FilterIframe(mechanic, false))
            if this.cdFrom != 0 then
                call builder.addCooldownEx(ListCooldown(this.cdFrom, 1, 1), this.cdAfterDur)
            else
                call builder.addCooldownEx(ListCooldown(this.abilId, 1, this.maxLv), this.cdAfterDur)
            endif
            if (this.decor != "") then
                call builder.addDecorDamage(ParseLevelTags(this.decor, 0))
            endif
            // No mana line: Warcraft already shows the mana cost in the tooltip header.

            loop
                exitwhen i > this.maxLv
                call builder.applyToAbilityLearn(this.abilId, i)
                set i = i + 1
            endloop
            call builder.destroy()

            // The picker reads research text. RefreshSkill builds the live
            // tooltip only for learned levels and caches its stat/range keys.
            if UTB_InitComplete then
                // Изученная способность на панели
                set i = 1
                loop
                    exitwhen i > this.maxLv
                    set builder = TooltipBuilder.create()
                    set mechanic = ParseLevelTags(this.mecha, i)
                    set bonus = ParseLevelTags(bns, i)
                    call builder.addDescription(descBody)
                    call builder.addBonus(FilterIframe(bonus, false))
                    call builder.addIframe(descIframe)
                    call builder.addIframe(FilterIframe(bonus, true))
                    call builder.addIframe(FilterIframe(mechanic, true))
                    if (this.statBase != 0 or this.statStep != 0 or this.staticBase != 0 or this.staticStep != 0) then
                        call builder.addDamage(this.dmgType, FormulaStr(this.statType, this.statBase, this.statStep, this.staticBase, this.staticStep, i))
                    endif
                    if (this.dmgType2 != 0) then
                        call builder.addCustomDamage(this.dmgType2, this.dmgName2, FormulaStr(this.statType2, this.statBase2, this.statStep2, this.staticBase2, this.staticStep2, i))
                    endif
                    call builder.addRange(this.staticRange(ab, i, i))
                    call builder.addMechanic(FilterIframe(mechanic, false))
                    if this.cdFrom != 0 then
                        call builder.addCooldownEx(ListCooldown(this.cdFrom, 1, 1), this.cdAfterDur)
                    else
                        call builder.addCooldownEx(ListCooldown(this.abilId, i, i), this.cdAfterDur)
                    endif
                    if (this.decor != "") then
                        call builder.addDecorDamage(ParseLevelTags(this.decor, i))
                    endif
                    call builder.applyToAbility(this.abilId, i)
                    call builder.destroy()
                    set i = i + 1
                endloop
            endif
            if ab != null then
                call UnitRemoveAbility(dummy, this.abilId)
            endif
            set dummy = null
            set ab = null
        endmethod

        static method create takes integer abilId, integer maxLv, integer dmgType, integer statType, real aBase, real aStep, real sBase, real sStep, string mecha, string bonus returns thistype
            local thistype this = thistype.allocate()
            set this.abilId = abilId
            set this.maxLv = maxLv
            set this.dmgType = dmgType
            set this.statType = statType
            set this.statBase = aBase
            set this.statStep = aStep
            set this.staticBase = sBase
            set this.staticStep = sStep
            set this.mecha = mecha
            set this.bonus = bonus

            set this.bMult1 = 0.0
            set this.bMult2 = 0.0
            set this.dmgType2 = 0
            set this.dmgName2 = ""
            set this.statType2 = 0
            set this.statBase2 = 0.0
            set this.statStep2 = 0.0
            set this.staticBase2 = 0.0
            set this.staticStep2 = 0.0
            set this.decor = ""
            set this.cdAfterDur = false
            set this.cdFrom = 0

            call SaveInteger(HT_DATA, abilId, 0, this)
            if HaveSavedInteger(HT_DATA, abilId, 7777) then // 09.12: Charge line
                set this.mecha = this.mecha + T_Charge(LoadInteger(HT_DATA, abilId, 7777) == 2)
            endif
            call CaptureDesc(abilId)
            call this.QueueInitialTips()
            return this
        endmethod
        
        static method createSimple takes integer abilId, integer maxLv, integer dmgType, integer statType, real aBase, real aStep, string mecha, string bonus returns thistype
            return thistype.create(abilId, maxLv, dmgType, statType, aBase, aStep, 0.0, 0.0, mecha, bonus)
        endmethod

        static method createUtility takes integer abilId, integer maxLv, string mecha, string bonus returns thistype
            return thistype.create(abilId, maxLv, 0, 0, 0.0, 0.0, 0.0, 0.0, mecha, bonus)
        endmethod

        static method createAlt takes integer abilId, integer formId, integer maxLv, integer dmgType, integer statType, real aBase, real aStep, real sBase, real sStep, string mecha, string bonus returns thistype
            local thistype this = thistype.allocate()
            set this.abilId = abilId
            set this.formId = formId
            set this.maxLv = maxLv
            set this.dmgType = dmgType
            set this.statType = statType
            set this.statBase = aBase
            set this.statStep = aStep
            set this.staticBase = sBase
            set this.staticStep = sStep
            set this.mecha = mecha
            set this.bonus = bonus

            set this.bMult1 = 0.0
            set this.bMult2 = 0.0
            set this.dmgType2 = 0
            set this.dmgName2 = ""
            set this.statType2 = 0
            set this.statBase2 = 0.0
            set this.statStep2 = 0.0
            set this.staticBase2 = 0.0
            set this.staticStep2 = 0.0
            set this.decor = ""
            set this.cdAfterDur = false
            set this.cdFrom = 0

            if HaveSavedInteger(HT_DATA, abilId, 7777) then // 09.12: Charge line
                set this.mecha = this.mecha + T_Charge(LoadInteger(HT_DATA, abilId, 7777) == 2)
            endif
            call CaptureDesc(abilId)
            call SaveInteger(HT_DATA, abilId, formId, this)
            return this
        endmethod

        static method createUtilityAlt takes integer abilId, integer formId, integer maxLv, string mecha, string bonus returns thistype
            return thistype.createAlt(abilId, formId, maxLv, 0, 0, 0.0, 0.0, 0.0, 0.0, mecha, bonus)
        endmethod
    endstruct

    struct HeroData
        integer heroId
        integer formId
        integer array abilities[50]
        integer count = 0

        private method push takes integer abilId returns nothing
            if abilId != 0 and this.count < 50 then
                set this.abilities[this.count] = abilId
                set this.count = this.count + 1
            endif
        endmethod

        static method create takes integer heroId, integer formId, integer a1, integer a2, integer a3, integer a4, integer a5, integer a6, integer a7, integer a8, integer a9, integer a10 returns thistype
            local thistype this = thistype.allocate()
            set this.heroId = heroId
            set this.formId = formId
            set this.count = 0
            
            call this.push(a1)
            call this.push(a2)
            call this.push(a3)
            call this.push(a4)
            call this.push(a5)
            call this.push(a6)
            call this.push(a7)
            call this.push(a8)
            call this.push(a9)
            call this.push(a10)
            
            call SaveInteger(HT_DATA, heroId, 1000 + formId, this)
            return this
        endmethod

        method addExtra takes integer a1, integer a2, integer a3, integer a4, integer a5, integer a6, integer a7, integer a8, integer a9, integer a10 returns thistype
            call this.push(a1)
            call this.push(a2)
            call this.push(a3)
            call this.push(a4)
            call this.push(a5)
            call this.push(a6)
            call this.push(a7)
            call this.push(a8)
            call this.push(a9)
            call this.push(a10)
            return this
        endmethod
    endstruct

    function converttypedmg takes integer k returns integer 
        local integer i = 0
        if k == 1 then 
            set i = 2
        elseif k == 2 then 
            set i = 1
        endif
        return i
    endfunction

    private function PreviewMechanic takes unit hero, SpellData data, integer level returns string
        local string text
        // Same template, rank and Lv35 flag always give the same text: cached. The 5 s tooltip
        // poll asks for every ability of every hero, and resolving is a SubString per character.
        // Children <= -1002 of HT_DESC never meet ParseLevelTags (0..rank) or the radius cache (-7);
        // slot - 500 keeps the template the text was built from.
        local integer slot = -1002 - level * 2
        if GetHeroLevel(hero) >= 35 then
            set slot = slot - 1
        endif
        if HaveSavedString(HT_DESC, data, slot) and LoadStr(HT_DESC, data, slot - 500) == data.mecha then
            return LoadStr(HT_DESC, data, slot)
        endif
        set text = ParseLevelTags(data.mecha, level)
        // This heal grows at Lv35 in the hero implementation. Keep both the
        // displayed builder Radius and preview tied to the same hero constants.
        if data.abilId == InoriR_ID and GetHeroLevel(hero) >= 35 then
            set text = StringReplace(text, T_Rad(InoriR_HealAoe), T_Rad(InoriR_HealAoe + InoriR_HealAoeAdd))
        endif
        if data.abilId == GojoR_ID and GetHeroLevel(hero) >= 35 then
            set text = StringReplace(text, T_Rad(GojoR_DamageAoe), T_Rad(GojoR_DamageAoe + GojoR_35lvl_AddAoe))
        endif
        if data.abilId == InoriT_ID then
            set text = StringReplace(text, T_Rad(InoriT_DamageAoe), T_Rad(InoriT_DamageMaxAoe))
        endif
        if data.abilId == TsunaW2_ID then
            set text = StringReplace(text, T_RadExp(TsunaW_DamageAoe, TsunaW_DamageAoe + TsunaW_DamageAoeAdd * 5.0), T_Rad(TsunaW_DamageAoe + TsunaW_DamageAoeAdd * 5.0 + 25.0))
        endif
        call SaveStr(HT_DESC, data, slot, text)
        call SaveStr(HT_DESC, data, slot - 500, data.mecha)
        return text
    endfunction

    private function ReadMechanicRadius takes string text returns real
        local integer i = 0
        local integer start
        local integer size = StringLength(text)
        local string c
        local real radius = 0.0
        // Cached per text (child -7 of HT_DESC): the poll and the range preview re-read the
        // same mechanic lines, and the scan below is a SubString per character.
        local integer key = StringHash(text)
        if size > 0 and HaveSavedReal(HT_DESC, key, -7) and LoadStr(HT_DESC, key, -7) == text then
            return LoadReal(HT_DESC, key, -7)
        endif
        loop
            exitwhen i + 7 > size
            if SubString(text, i, i + 7) == "Radius:" then
                set i = i + 7
                if SubString(text, i, i + 2) == "|r" then
                    set i = i + 2
                endif
                loop
                    exitwhen i >= size or SubString(text, i, i + 1) != " "
                    set i = i + 1
                endloop
                set start = i
                loop
                    exitwhen i >= size
                    set c = SubString(text, i, i + 1)
                    exitwhen not (c == "0" or S2I(c) > 0 or c == "." or (i == start and c == "-"))
                    set i = i + 1
                endloop
                set radius = S2R(SubString(text, start, i))
                if SubString(text, i, i + 12) == " (Explosion " then
                    set i = i + 12
                    set start = i
                    loop
                        exitwhen i >= size
                        set c = SubString(text, i, i + 1)
                        exitwhen not (c == "0" or S2I(c) > 0 or c == ".")
                        set i = i + 1
                    endloop
                    set radius = RMaxBJ(radius, S2R(SubString(text, start, i)))
                endif
                exitwhen true
            endif
            set i = i + 1
        endloop
        if size > 0 then
            call SaveStr(HT_DESC, key, -7, text)
            call SaveReal(HT_DESC, key, -7, radius)
        endif
        return radius
    endfunction

    private function HasAreaImpact takes SpellData data, string text returns boolean
        local integer i = 0
        local integer size = StringLength(text)
        if data.statBase != 0.0 or data.statStep != 0.0 or data.staticBase != 0.0 or data.staticStep != 0.0 or data.statBase2 != 0.0 or data.statStep2 != 0.0 or data.staticBase2 != 0.0 or data.staticStep2 != 0.0 then
            return true
        endif
        set text = StringCase(text, false)
        loop
            exitwhen i >= size
            if SubString(text, i, i + 4) == "heal" or SubString(text, i, i + 7) == "damage:" or SubString(text, i, i + 9) == "mana burn" then
                return true
            endif
            set i = i + 1
        endloop
        return false
    endfunction

    // Read-only outer hit envelopes. Native cast limits and combat queries stay independent.
    private function ARules_CeilSteps takes real distance, real step returns integer
        local integer n
        if step <= 0.0 then
            return 0
        endif
        set n = R2I(distance / step)
        if I2R(n) * step < distance then
            set n = n + 1
        endif
        return n
    endfunction

    // Beam samples in Starrk/Frieren: include launch offset and the last damage sample.
    private function ARules_BeamEnvelope takes real limit, integer kind, real hitRadius returns real
        local real distance = 0.0
        local real scale = 1.0
        local real origin = 85.0
        local real sampled = 0.0
        local real offset
        local integer n = 0
        local integer k
        local integer phase = 0
        local boolean done
        if kind != 0 then
            set distance = 70.0
            set origin = 150.0
            set scale = 1.2
            if kind == 2 then
                set scale = 7.25
                set phase = 1
            endif
        endif
        loop
            set done = distance >= limit
            set n = n + 1
            if kind == 0 then
                set offset = 18.0 + scale * 9.0
                set distance = distance + offset * 2.0
                set scale = scale + 0.67
            else
                set k = 0
                loop
                    exitwhen k == 2
                    if n < 3 then
                        set distance = distance + 9.0 + scale * 8.0
                    else
                        set distance = distance + 18.0 + scale * 9.0
                    endif
                    if kind == 2 then
                        set scale = scale + 0.01
                    else
                        set scale = scale + 0.5
                    endif
                    set k = k + 1
                endloop
            endif
            if ModuloInteger(n, 3) == phase then
                set sampled = distance
            endif
            exitwhen done or n == 64
        endloop
        return origin + sampled + hitRadius * 0.5
    endfunction

    private function ARules_BreathEnvelope takes real limit, real speed, boolean morph returns real
        local real distance = 0.0
        local integer n = 0
        loop
            exitwhen distance >= limit or n == 64
            set distance = distance + speed
            if morph and speed < 140.0 then
                set speed = speed + 10.0
            endif
            if ModuloInteger(n, 2) == 0 then
                set speed = speed + 5.0
            endif
            set n = n + 1
        endloop
        return distance
    endfunction

    private function ARules_GetImpactReach takes unit hero, integer abilId, integer level, real center, real hitRadius returns real
        local integer uid = GetHandleId(hero)
        local integer owner = GetHandleId(GetOwningPlayer(hero))
        local real limit
        local real distance
        local real counted
        local real speed
        local real lastSpeed
        local real explosion
        local real flight
        local integer n
        if center <= 0.0 then
            return 0.0
        endif
        if abilId == RimuruT3_ID then
            // Megido falls on the clicked point: preview the clickable cast range.
            return center
        elseif abilId == DarkShikiT_ID then
            return DarkShikiT_ProjectileOffset + DarkShikiT_Range + DarkShikiT_AoE * 0.5
        elseif abilId == DarkShikiQ_ID then
            return DarkShikiQ_RangeBase + DarkShikiQ_RangeStep * (level - 1) + DarkShikiQ_DamageAoe * 0.5
        elseif abilId == TojiW_ID then
            return TojiW_RangeBase + TojiW_RangeStep * (level - 1) + 75.0 + TojiW_DamageAoe * 0.5
        elseif abilId == TojiE_ID then
            return TojiE_RangeBase + TojiE_RangeStep * (level - 1) + TojiE_HitAoe * 0.5
        elseif abilId == CrocodileQ_ID then
            return CrocodileQ_Distance + CrocodileQ_Aoe * 0.5
        elseif abilId == CrocodileE_ID then
            return CrocodileE_Distance + CrocodileE_Aoe * 0.5
        elseif abilId == KiritoQ_ID then
            set limit = KiritoQ_RangeBase + KiritoQ_RangeStep * (level - 1)
            return (ARules_CeilSteps(limit, 120.0) - 1) * 120.0 + KiritoQ_DamageAoe * 0.5
        elseif abilId == AstaW_ID then
            set limit = AstaW_RangeBase + AstaW_RangeStep * (level - 1)
            return (ARules_CeilSteps(limit, 120.0) - 1) * 120.0 + AstaW_DamageAoe * 0.5
        elseif abilId == AlucardQ_ID then
            if LoadInteger(hs, owner, SH_MORPH_R) == 1 then
                return (ARules_CeilSteps(AlucardQ_GetFormRange(hero, level), 85.0) + 1) * 85.0 + 130.0 + AlucardRQ_DamageAoe * 0.5
            endif
            set limit = AlucardQ_GetFormRange(hero, level)
            return (ARules_CeilSteps(limit, 120.0) + 1) * 120.0 + 130.0 + AlucardQ_DamageAoe * 0.5
        elseif abilId == InoriQ_ID then
            set limit = InoriQ_Range + InoriQ_RangeADD * (level - 1) + GetHeroInt(hero, true)
            return (ARules_CeilSteps(limit, 150.0) + 1) * 150.0 + 30.0 + InoriQ_DamageAoe * 0.5
        elseif abilId == RimuruQ_ID then
            set limit = RimuruQ_RangeBase + RimuruQ_RangeStep * (level - 1)
            return (ARules_CeilSteps(limit, 100.0) - 1) * 100.0 + 150.0 + RimuruQ_DamageAoe * 0.5
        elseif abilId == RimuruE_ID then
            set n = ARules_CeilSteps(RimuruE_Range, 110.0)
            return 90.0 + I2R(n) * 110.0 + (RimuruE_DamageAoe + I2R(n) * RimuruE_DamageAoeAdd) * 0.5
        elseif abilId == RimuruE4_ID then
            return 180.0 + ARules_BreathEnvelope(RimuruE4_Range, 125.0, false) + RimuruE4_DamageAoe * 0.5
        elseif abilId == RimuruW2_ID then
            return RimuruW2_Range * 0.95 + RimiruW2_Aoe * 0.5
        elseif abilId == TsunaQ_ID then
            set limit = TsunaQ_Range
            if GetUnitAbilityLevel(hero, TsunaW_Buff_ID) > 0 then
                set limit = limit + TsunaWQ_AddRange
            endif
            return (R2I(limit / TsunaQ_DashSpeed) + 1) * TsunaQ_DashSpeed + (TsunaQ_DamageAoe + 25.0) * 0.5
        elseif abilId == TsunaQ2_ID then
            // The later missile requires an acquired target; this is the initial dash envelope.
            return (R2I(TsunaQ2_Range / TsunaQ2_DashSpeed) + 1) * TsunaQ2_DashSpeed + (TsunaQ2_DamageAoe + 25.0) * 0.5
        elseif abilId == TakeshiQ_ID then
            set limit = TakeshiQ_RangeBase + TakeshiQ_RangeStep * (level - 1)
            return ARules_CeilSteps(limit, 80.0) * 80.0 + 135.0 + TakeshiQ_DamageAoe * 0.5
        elseif abilId == TakeshiW_ID then
            // 09.12: range grows per level; the last steps fly at 120 * TakeshiW_EndSpeedMult
            set limit = TakeshiW_Range + TakeshiW_RangeStep * (level - 1)
            return limit + 2.0 * 120.0 * TakeshiW_EndSpeedMult + 110.0 + TakeshiW_DamageAoe * 0.5
        elseif abilId == MilimE_ID then
            return MilimE_RangeBase + MilimE_RangeStep * (level - 1) + 300.0 + MilimE_DamageAoe * 0.5
        elseif abilId == HarribelQ_ID then
            if LoadInteger(hs, owner, SH_MORPH_E) > 0 then
                return 80.0 + 19.0 * HarribelQ_RangeBase / 17.0 + HarribelEQ_AoeFinal * 0.5
            endif
            set limit = HarribelQ_RangeBase + HarribelQ_RangeStep * (level - 1)
            return 35.0 + 19.0 * limit / 16.0 + 150.0 + HarribelQ_DamageAoeFinal * 0.5
        elseif abilId == NatsuQ_ID then
            set limit = center
            set distance = NatsuQ_DamageAoe
            if LoadInteger(hs, uid, SH_REV_Q) > 0 then
                set distance = distance + 175.0
            elseif LoadInteger(hs, uid, SH_MODE_G) > 0 then
                set distance = distance + 150.0
            endif
            return 180.0 + ARules_BreathEnvelope(limit, 60.0, limit != NatsuQ_Range) + distance * 0.5
        elseif abilId == NatsuT_ID then
            return 140.0 + (R2I(NatsuT_Range / 120.0) + 1) * 120.0 + NatsuT_DamageAoe * 0.5
        elseif abilId == StarrkQ_ID then
            if LoadInteger(hs, uid, SH_STARK_T) == 1 then
                return center
            elseif LoadInteger(hs, owner, SH_MORPH_E) == 1 then
                return ARules_BeamEnvelope(center, 1, StarrkQ_DamageAoe * StarrkEQ_AoeMultiplier)
            endif
            return ARules_BeamEnvelope(center, 0, StarrkQ_DamageAoe)
        elseif abilId == FrierenQ_ID then
            return ARules_BeamEnvelope(center, 2, FrierenQ_DamageAoe * StarrkEQ_AoeMultiplier)
        elseif abilId == LaxusQ2_ID then
            set distance = 180.0
            set speed = 180.0
            set n = 0
            set counted = I2R(ModuloInteger(R2I(LaxusQ2_CastTime / 0.03 + 0.01), 3))
            if counted == 2.0 then
                set counted = 0.0
            else
                set counted = 1.0
            endif
            loop
                exitwhen distance >= LaxusQ_Range2 or n == 64
                if counted > 0.0 then
                    set speed = speed + 5.0
                    set counted = 0.0
                else
                    set counted = 1.0
                endif
                set distance = distance + speed
                set n = n + 1
            endloop
            return 10.0 + distance + LaxusQ2_DamageAoe2 * 0.5
        elseif abilId == PatriotQ_ID then
            set limit = PatriotQ_RangeBase + PatriotQ_RangeStep * (level - 1)
            set counted = 0.0
            set distance = 0.0
            set speed = 100.0
            set n = 0
            loop
                exitwhen counted >= limit or n == 64
                set distance = distance + speed
                set speed = RMaxBJ(80.0, speed - 1.25)
                set counted = counted + speed
                set n = n + 1
            endloop
            return 150.0 + distance + PatriotQ_DamageAoe2 * 0.5
        elseif abilId == Erza2R_ID then
            // Last 0.09 damage sample precedes the last two movement ticks.
            return Erza2R_Range * 0.75 + Erza2R_DamageAoe * 0.5
        elseif abilId == AstaQ_ID or abilId == AstaQ2_ID then
            set limit = AstaQ_RangeBase + AstaQ_RangeStep * (level - 1)
            if abilId == AstaQ2_ID then
                set limit = AstaQ2_RangeBase + AstaQ2_RangeStep * (level - 1)
            endif
            set counted = 0.0
            set distance = 0.0
            set speed = 80.0
            set lastSpeed = speed
            set n = 0
            loop
                exitwhen counted >= limit or n == 64
                set lastSpeed = speed
                set distance = distance + speed
                set speed = RMinBJ(100.0, speed + 1.25)
                set counted = counted + speed
                set n = n + 1
            endloop
            if abilId == AstaQ2_ID then
                set explosion = SquareRoot((distance + 225.0) * (distance + 225.0) + 2500.0) + AstaQ2_DamageAoe2 * 0.5
                set flight = SquareRoot((distance - lastSpeed + 230.0) * (distance - lastSpeed + 230.0) + 2500.0) + AstaQ2_DamageAoe * 0.5
            else
                set explosion = distance + 325.0 + AstaQ_DamageAoe2 * 0.5
                set flight = distance - lastSpeed + 330.0 + AstaQ_DamageAoe * 0.5
            endif
            return RMaxBJ(explosion, flight)
        endif
        // A directed hit at a reachable point can affect units outside that point's cast circle.
        return center + hitRadius * 0.5
    endfunction


    // Instant Channel + actual damage/healing area => builder Radius.
    // Self-heals with no Radius (Kenjaku Q / Mahoraga R) intentionally return 0.
    public function GetPreviewRadius takes unit hero, integer abilId returns real
        local SpellData data
        local integer level
        local integer formId
        local integer sourceId
        local ability ab
        local real radius = 0.0
        local string text
        local integer targetMode
        local real impactPadding
        if HT_DATA == null or hero == null or abilId == 0 then
            return 0.0
        endif
        set level = GetUnitAbilityLevel(hero, abilId)
        if level <= 0 then
            return 0.0
        endif
        if abilId == InoriE_ID or abilId == InoriE2_ID then
            return 0.0
        endif
        set formId = LoadInteger(HT_DATA, GetHandleId(hero), 8888)
        set sourceId = ARules_GetPreviewSource(abilId)
        set data = LoadInteger(HT_DATA, sourceId, formId)
        if data == 0 then
            set data = LoadInteger(HT_DATA, sourceId, 0)
        endif
        if data == 0 then
            return 0.0
        endif
        if data.fixedReach > 0.0 then
            return data.fixedReach
        endif
        // Starrk G: the current "no allies within" area (1000/800/600 by level, as StarrkG_Aoe).
        if abilId == StarrkG_ID then
            if GetHeroLevel(hero) >= 35 then
                return StarkG_Aoe35
            elseif GetHeroLevel(hero) >= 25 then
                return StarkG_Aoe25
            elseif GetHeroLevel(hero) >= 12 then
                return StarkG_Aoe12
            endif
            return 0.0
        endif
        set ab = BlzGetUnitAbility(hero, abilId)
        if ab != null then
            // Channel target mode comes from the exported object data. Heroes
            // never mutate Ncl2; ignore unused editor levels above "levels".
            if data.previewChannel and not data.previewDirected then
                set text = PreviewMechanic(hero, data, level)
                // Utility areas (mana restore/shield, resistance aura, purge)
                // are real areas too. A self buff without Radius still yields 0.
                set radius = ReadMechanicRadius(text)
            else
                set radius = ReadHeroCastRange(hero, abilId, ab, level)
                set text = PreviewMechanic(hero, data, level)
                set targetMode = BlzGetAbilityIntegerLevelField(ab, ABILITY_ILF_TARGET_TYPE, level - 1)
                set impactPadding = 0.0
                // Unit-target search/jump/aura radii do not extend initial target acquisition.
                if targetMode == 2 or targetMode == 3 then
                    set impactPadding = ReadMechanicRadius(text)
                endif
                set radius = ARules_GetImpactReach(hero, abilId, level, radius, impactPadding)
            endif
        endif
        set ab = null
        return radius
    endfunction

    // Red circle: where the ability can be clicked. Self-centred channels
    // (no target) have no click range; only their area is previewed.
    public function GetPreviewCastRange takes unit hero, integer abilId returns real
        local SpellData data
        local integer level
        local integer formId
        local integer sourceId
        local ability ab
        local real range = 0.0
        if HT_DATA == null or hero == null or abilId == 0 then
            return 0.0
        endif
        set level = GetUnitAbilityLevel(hero, abilId)
        if level <= 0 then
            return 0.0
        endif
        set formId = LoadInteger(HT_DATA, GetHandleId(hero), 8888)
        set sourceId = ARules_GetPreviewSource(abilId)
        set data = LoadInteger(HT_DATA, sourceId, formId)
        if data == 0 then
            set data = LoadInteger(HT_DATA, sourceId, 0)
        endif
        if data == 0 or (data.previewChannel and not data.previewDirected) or data.fixedReach > 0.0 then
            return 0.0
        endif
        set ab = BlzGetUnitAbility(hero, abilId)
        if ab != null then
            set range = ARules_GetClickRange(hero, abilId, ab, level)
        endif
        set ab = null
        return range
    endfunction

    // Local hover readers use numbers already computed by the shared tooltip refresh.
    public function GetCachedPreviewRadius takes unit hero, integer abilId returns real
        if HT_DATA != null and GetUnitAbilityLevel(hero, abilId) > 0 then
            // The Support Form aura is a separate button from the learned E passive.
            if abilId == InoriEAlt2_ID then
                return InoriE_AuraRange
            endif
            if not HaveSavedReal(HT_DATA, GetHandleId(hero), abilId + 5000000) then
                return LoadReal(HT_DATA, GetHandleId(hero), ARules_GetPreviewSource(abilId) + 5000000)
            endif
            return LoadReal(HT_DATA, GetHandleId(hero), abilId + 5000000)
        endif
        return 0.0
    endfunction

    public function GetCachedPreviewCastRange takes unit hero, integer abilId returns real
        if HT_DATA != null and GetUnitAbilityLevel(hero, abilId) > 0 then
            return LoadReal(HT_DATA, GetHandleId(hero), abilId + 7000000)
        endif
        return 0.0
    endfunction

    // Tooltip Range: click range, then the actual reach (travel, offsets, area) in brackets.
    private function FormatRangePair takes real clickRange, real reach returns string
        if clickRange <= 0.0 then
            return FormatReal(reach)
        endif
        if reach > 0.0 and R2I(reach) != R2I(clickRange) then
            return FormatReal(clickRange) + " (" + FormatReal(reach) + ")"
        endif
        return FormatReal(clickRange)
    endfunction

    // Only abilities registered with this builder, including its form fallback.
    // Read live instance data, not the global tooltip text or an ability-ID table.
    public function GetDisplayedRange takes unit hero, integer abilId returns real
        return GetPreviewRadius(hero, abilId)
    endfunction

    private function RefreshSkill takes unit hero, integer abilId returns nothing
        local integer lvl
        local ability ab
        local SpellData data
        local real formulaBase = 0.0
        local real heroStat = 0.0
        local real heroStat2 = 0.0
        local TooltipBuilder builder
        local string dmgStr = ""
        local string dmgStr2 = ""
        local real cdBase = 0.0
        local real cdReal = 0.0
        local string cdStr = ""
        local integer formId
        local string bns = ""
        local string mechanic
        local string description
        
        local integer heroHandle
        local integer keyStat
        local integer keyCd
        local integer keyLvl
        local integer keyDamage
        local real previewRadius
        local real clickRange
        local integer milimSteps
        local real milimDamage
        local real statKey = 0.0
        local integer lvlKey

        if (abilId == 0) then
            return
        endif
        
        set lvl = GetUnitAbilityLevel(hero, abilId)
if lvl <= 0 then
    return
endif

set formId = LoadInteger(HT_DATA, GetHandleId(hero), 8888)

set data = LoadInteger(HT_DATA, abilId, formId)

if data == 0 then
    set data = LoadInteger(HT_DATA, abilId, 0)
endif

if data == 0 then
    return
endif
        
        set ab = BlzGetUnitAbility(hero, abilId)
        
        // 1. Расчет основного урона
        if (data.statType == 1) then
            set heroStat = I2R(GetHeroStr(hero, true))
        elseif (data.statType == 2) then
            set heroStat = I2R(GetHeroAgi(hero, true))
        elseif (data.statType == 3) then
            set heroStat = I2R(GetHeroInt(hero, true))
        elseif (data.statType == 4) then
            set heroStat = GetAttack(hero) 
        endif

        // Formula only: never run combat modifiers to print a changing number.
        set formulaBase = data.statBase
        if abilId == MilimT2_ID or abilId == MilimQ_ID then
            set milimSteps = 0
            set milimDamage = LoadReal(hs, GetHandleId(hero), SH_UT_MILIM_G_DMG)
            if milimDamage >= MilimG_DamagetoStats1 then
                set milimSteps = milimSteps + 1
            endif
            if milimDamage >= MilimG_DamagetoStats2 then
                set milimSteps = milimSteps + 1
            endif
            if milimDamage >= MilimG_DamagetoStats3 then
                set milimSteps = milimSteps + 1
            endif
            if abilId == MilimQ_ID then
                set formulaBase = formulaBase + MilimQ_ThresholdAgiBonus * I2R(milimSteps)
            elseif GetHeroLevel(hero) >= 35 then
                set formulaBase = formulaBase + MilimT2_ThresholdAgiBonus * I2R(milimSteps)
            endif
        endif

        // 2. Расчет дополнительного урона
        if (data.dmgType2 != 0) then
            if (data.statType2 == 1) then
                set heroStat2 = I2R(GetHeroStr(hero, true))
            elseif (data.statType2 == 2) then
                set heroStat2 = I2R(GetHeroAgi(hero, true))
            elseif (data.statType2 == 3) then
                set heroStat2 = I2R(GetHeroInt(hero, true))
            elseif (data.statType2 == 4) then
                set heroStat2 = GetAttack(hero) 
            endif
            
        endif

        if data.cdFrom != 0 then
            set cdBase = BlzGetAbilityCooldown(data.cdFrom, 0)
            set cdReal = cdBase
            if GetUnitAbilityLevel(hero, data.cdFrom) > 0 then
                set cdReal = BlzGetUnitAbilityCooldown(hero, data.cdFrom, 0)
            endif
        else
            set cdBase = BlzGetAbilityCooldown(abilId, lvl - 1)
            set cdReal = BlzGetUnitAbilityCooldown(hero, abilId, lvl - 1)
        endif

        set heroHandle = GetHandleId(hero)
        set keyStat = abilId           
        set keyCd = abilId + 1000000   
        set keyLvl = abilId + 2000000  
        set keyDamage = abilId + 3000000 
        
        set previewRadius = GetPreviewRadius(hero, abilId)
        set clickRange = GetPreviewCastRange(hero, abilId)
        call SaveReal(HT_DATA, heroHandle, abilId + 5000000, previewRadius)
        call SaveReal(HT_DATA, heroHandle, abilId + 7000000, clickRange)
        // The text shows formulas, not live damage: the hero stat only matters for <V1>/<V2>.
        // Keying on it rebuilt every tooltip (char-by-char filters) on each buff/stack change.
        if data.bMult1 != 0.0 or data.bMult2 != 0.0 then
            set statKey = heroStat
        endif
        // Lv35 rewrites some mechanic radii (PreviewMechanic) without an ability rank change.
        set lvlKey = lvl
        if GetHeroLevel(hero) >= 35 then
            set lvlKey = lvl + 1000
        endif
        if HaveSavedReal(HT_DATA, heroHandle, keyStat) then
            if (data.statBase != 0.0 or data.staticBase != 0.0 or cdBase > 0.0) then
                if (LoadReal(HT_DATA, heroHandle, keyStat) == statKey) and (LoadReal(HT_DATA, heroHandle, keyCd) == cdReal) and (LoadInteger(HT_DATA, heroHandle, keyLvl) == lvlKey) and (LoadReal(HT_DATA, heroHandle, keyDamage) == formulaBase) and HaveSavedReal(HT_DATA, heroHandle, abilId + 4000000) and (LoadReal(HT_DATA, heroHandle, abilId + 4000000) == previewRadius) and (LoadReal(HT_DATA, heroHandle, abilId + 6000000) == clickRange) then
                    set ab = null
                    return 
                endif
            endif
        endif
        
        call SaveReal(HT_DATA, heroHandle, keyStat, statKey)
        call SaveReal(HT_DATA, heroHandle, keyCd, cdReal)
        call SaveInteger(HT_DATA, heroHandle, keyLvl, lvlKey)
        call SaveReal(HT_DATA, heroHandle, keyDamage, formulaBase)
        call SaveReal(HT_DATA, heroHandle, abilId + 4000000, previewRadius)
        call SaveReal(HT_DATA, heroHandle, abilId + 6000000, clickRange)

        if (data.statBase != 0 or data.statStep != 0 or data.staticBase != 0 or data.staticStep != 0) then
            if (data.statType != 0) then
                set dmgStr = FormulaStr(data.statType, formulaBase, data.statStep, data.staticBase, data.staticStep, lvl)
            else
                set dmgStr = FormatReal(data.staticBase + data.staticStep * (lvl - 1))
            endif
        endif
        
        if (data.dmgType2 != 0) then
            if (data.statType2 != 0) then
                set dmgStr2 = FormulaStr(data.statType2, data.statBase2, data.statStep2, data.staticBase2, data.staticStep2, lvl)
            else
                set dmgStr2 = FormatReal(data.staticBase2 + data.staticStep2 * (lvl - 1))
            endif
        endif
        
        set cdStr = FormatReal(cdBase)
        if (cdReal > 0 and cdReal != cdBase) then
            set cdStr = cdStr + " (" + FormatReal(cdReal) + ")"
        endif
        
        set bns = data.bonus
        if (data.bMult1 != 0.0) then
            set bns = StringReplace(bns, "<V1>", I2S(R2I(heroStat * data.bMult1)))
        endif
        if (data.bMult2 != 0.0) then
            set bns = StringReplace(bns, "<V2>", I2S(R2I(heroStat * data.bMult2)))
        endif
        
        set builder = TooltipBuilder.create()
        set description = GetDesc(abilId)
        set bns = ParseLevelTags(bns, lvl)
        set mechanic = PreviewMechanic(hero, data, lvl)
        call builder.addDescription(FilterIframe(description, false))
        call builder.addBonus(FilterIframe(bns, false))
        call builder.addIframe(FilterIframe(description, true))
        call builder.addIframe(FilterIframe(bns, true))
        call builder.addIframe(FilterIframe(mechanic, true))
        
        if (dmgStr != "") then
            call builder.addDamage(data.dmgType, dmgStr)
        endif
        
        if (dmgStr2 != "") then
            call builder.addCustomDamage(data.dmgType2, data.dmgName2, dmgStr2)
        endif
        
        // Self-centred instants have no range: their area is the Radius line.
        if clickRange > 0.0 or data.fixedReach > 0.0 then
            call builder.addRange(FormatRangePair(clickRange, previewRadius))
        endif
        call builder.addMechanic(FilterIframe(mechanic, false))
        call builder.addCooldownEx(cdStr, data.cdAfterDur)

        if (data.decor != "") then
            call builder.addDecorDamage(ParseLevelTags(data.decor, lvl))
        endif
        
        call builder.applyToAbility(abilId, lvl)
        call builder.destroy()
        
        set ab = null
    endfunction
    
    public function UpdateHeroTooltips takes unit hero returns nothing
        local integer heroId = GetUnitTypeId(hero)
        local integer formId = LoadInteger(HT_DATA, GetHandleId(hero), 8888)
        local HeroData hData = 0
        local integer i = 0
        
        if HaveSavedInteger(HT_DATA, heroId, 1000 + formId) then
            set hData = LoadInteger(HT_DATA, heroId, 1000 + formId)
        elseif HaveSavedInteger(HT_DATA, heroId, 1000) then
            set hData = LoadInteger(HT_DATA, heroId, 1000)
        endif

        if hData != 0 then
            loop
                exitwhen i >= hData.count
                call RefreshSkill(hero, hData.abilities[i])
                set i = i + 1
            endloop
        endif
    endfunction

    // Read-only guide text: no unit mutation, struct allocation or native handles.
    public function GetFormGuide takes integer abilId, integer formId returns string
        local SpellData data = LoadInteger(HT_DATA, abilId, formId)
        if data == 0 then
            return ""
        endif
        return GetDesc(abilId) + "|n" + data.bonus + "|nDamage: " + FormulaList(data.statType, data.statBase, data.statStep, data.staticBase, data.staticStep, data.maxLv) + "|n" + ParseLevelTags(data.mecha, 0)
    endfunction

    public function SetUnitForm takes unit hero, integer formId returns nothing
        call FlushChildHashtable(HT_DATA, GetHandleId(hero))
        call SaveInteger(HT_DATA, GetHandleId(hero), 8888, formId)
        call UpdateHeroTooltips(hero)
    endfunction

    private function CheckAndSavePreviewState takes unit u returns boolean
        local integer hid = GetHandleId(u)
        local integer unitType = GetUnitTypeId(u)
        local real str = I2R(GetHeroStr(u, true))
        local real agi = I2R(GetHeroAgi(u, true))
        local real int = I2R(GetHeroInt(u, true))
        local real attack = GetAttack(u)
        local boolean changed = false

        if not HaveSavedInteger(HT_DATA, hid, POLL_KEY_TYPE) then
            set changed = true
        elseif LoadInteger(HT_DATA, hid, POLL_KEY_TYPE) != unitType then
            set changed = true
        elseif LoadReal(HT_DATA, hid, POLL_KEY_STR) != str then
            set changed = true
        elseif LoadReal(HT_DATA, hid, POLL_KEY_AGI) != agi then
            set changed = true
        elseif LoadReal(HT_DATA, hid, POLL_KEY_INT) != int then
            set changed = true
        elseif LoadReal(HT_DATA, hid, POLL_KEY_ATTACK) != attack then
            set changed = true
        endif

        if changed then
            call SaveInteger(HT_DATA, hid, POLL_KEY_TYPE, unitType)
            call SaveReal(HT_DATA, hid, POLL_KEY_STR, str)
            call SaveReal(HT_DATA, hid, POLL_KEY_AGI, agi)
            call SaveReal(HT_DATA, hid, POLL_KEY_INT, int)
            call SaveReal(HT_DATA, hid, POLL_KEY_ATTACK, attack)
        endif

        return changed
    endfunction

    private function OnRefreshTimeout takes nothing returns nothing
        local timer t = GetExpiredTimer()
        local integer timerId = GetHandleId(t)
        local unit u = LoadUnitHandle(HT_TIMERS, timerId, 0)
        local boolean stateWasChanged
        
        if (u != null) then
            call SaveBoolean(HT_TIMERS, GetHandleId(u), TIMER_KEY_PENDING, false)
            if GetUnitTypeId(u) != 0 then
                call UpdateHeroTooltips(u)
                set stateWasChanged = CheckAndSavePreviewState(u)
            endif
        endif
        
        call RelT(t)
        set t = null
        set u = null
    endfunction

    public function RequestHeroTooltipUpdate takes unit u returns nothing
        local integer hid
        local integer pid
        local timer t

        if u == null or not HaveSavedInteger(HT_DATA, GetUnitTypeId(u), 1000) then
            return
        endif

        set hid = GetHandleId(u)
        set pid = GetPlayerId(GetOwningPlayer(u))

        if pid >= 0 and pid <= 11 then
            set WATCHED_HERO[pid] = u
        endif

        if not LoadBoolean(HT_TIMERS, hid, TIMER_KEY_PENDING) then
            call SaveBoolean(HT_TIMERS, hid, TIMER_KEY_PENDING, true)
            set t = GetT()
            call SaveUnitHandle(HT_TIMERS, GetHandleId(t), 0, u)
            // Round start/end (level-ups, stat resets) asks for every hero at once:
            // stagger by owner so all tooltip texts are not rebuilt in one frame.
            if pid >= 0 and pid <= 11 then
                call TimerStart(t, 0.05 + 0.04 * I2R(pid), false, function OnRefreshTimeout)
            else
                call TimerStart(t, 0.05, false, function OnRefreshTimeout)
            endif
        endif

        set t = null
    endfunction

    // Skills are learned by code (no EVENT_PLAYER_HERO_SKILL): HeroSkill_NotifyChange marks the hero.
    private function FlushHeroSkillChanges takes nothing returns nothing
        local integer i = 0
        if not HeroSkill_AnyChanged then
            return
        endif
        set HeroSkill_AnyChanged = false
        loop
            exitwhen i >= 12
            if HeroSkill_ChangedUnit[i] != null then
                call RequestHeroTooltipUpdate(HeroSkill_ChangedUnit[i])
                set HeroSkill_ChangedUnit[i] = null
            endif
            set i = i + 1
        endloop
    endfunction

    private function OnHeroEvent takes nothing returns nothing
        call FlushHeroSkillChanges()
        call RequestHeroTooltipUpdate(GetTriggerUnit())
    endfunction

    // Shared5-second poll (item/level/form changes still update immediately): refresh tooltip text even if only a dynamic
    // range/area changed (E-state, radius modifier), with unchanged attributes.
    private function CheckAndSaveRangeState takes unit hero returns boolean
        local integer formId = LoadInteger(HT_DATA, GetHandleId(hero), 8888)
        local HeroData data = LoadInteger(HT_DATA, GetUnitTypeId(hero), 1000 + formId)
        local integer i = 0
        local integer abilityId
        local integer key
        local real radius
        local boolean changed = false
        if data == 0 then
            set data = LoadInteger(HT_DATA, GetUnitTypeId(hero), 1000)
        endif
        if data != 0 then
            loop
                exitwhen i >= data.count
                set abilityId = data.abilities[i]
                set key = abilityId + 5000000
                set radius = GetPreviewRadius(hero, abilityId)
                if not HaveSavedReal(HT_DATA, GetHandleId(hero), key) or LoadReal(HT_DATA, GetHandleId(hero), key) != radius then
                    call SaveReal(HT_DATA, GetHandleId(hero), key, radius)
                    set changed = true
                endif
                // Click range changes with morph flags and live cast-range writes.
                set radius = GetPreviewCastRange(hero, abilityId)
                if not HaveSavedReal(HT_DATA, GetHandleId(hero), key + 2000000) or LoadReal(HT_DATA, GetHandleId(hero), key + 2000000) != radius then
                    call SaveReal(HT_DATA, GetHandleId(hero), key + 2000000, radius)
                    set changed = true
                endif
                set i = i + 1
            endloop
        endif
        return changed
    endfunction

    // Poll one slot at a time. Keep the same five-second rate per hero,
    // and service skill-learn notifications on the next slot.
    private function OnPollTimeout takes nothing returns nothing
        local integer i = POLL_SLOT
        local unit u = Hero[i]
        local boolean rangeChanged
        set POLL_SLOT = ModuloInteger(i + 1, 12)
        call FlushHeroSkillChanges()
        if u == null then
            set u = WATCHED_HERO[i]
        endif
        if u != null and GetUnitTypeId(u) != 0 then
            set rangeChanged = CheckAndSaveRangeState(u)
            if CheckAndSavePreviewState(u) or rangeChanged then
                call RequestHeroTooltipUpdate(u)
            endif
        endif
        set u = null
    endfunction

    function WOS_UTB_Init_001_CrocodileQ_ID takes nothing returns nothing

        // Crocodile: MAIN abilities A0I7-A0IE; Q/W/E/R have five levels.
        call SpellData.create(CrocodileQ_ID, 5, 1, 2, CrocodileQ_DamageAgiBase, CrocodileQ_DamageAgiStep, CrocodileQ_DamageStatic, 0.0, T_Rad(CrocodileQ_Aoe) + T_Slow(I2R(CrocodileQ_Slow), I2R(CrocodileQ_SlowTime)) + T_Dur("Sand Mark", CrocodileSand_Duration) + T_Dur("Ground Sand", CrocodileSand_GroundDuration) + T_PropS("Ground Sand Slow", FormatInt(CrocodileSand_Slow) + "% / " + FormatInt(CrocodileSand_SlowLevel25) + "% / " + FormatInt(CrocodileSand_SlowLevel35) + "% at Hero Lv. 1 / " + FormatInt(CrocodileSand_SecondSlowHeroLevel) + " / " + FormatInt(CrocodileSand_ThirdSlowHeroLevel) + "; applies to all ground sand"), T_Bonus("W Combo", "Detonates quicksand for extra damage and stun.")).setPreviewChannel().setPreviewDirected().setDecor("15 / 25")
    endfunction

    function WOS_UTB_Init_002_CrocodileW_ID takes nothing returns nothing
        call SpellData.createSimple(CrocodileW_ID, 5, 1, 2, CrocodileW_DamageAgi, 0.0, T_Dur("Cast Time", CrocodileW_CastTime) + T_Dur("Zone Activation", CrocodileW_BaseActivationTime + CrocodileW_ExtraActivationTime) + T_PropS("Radius", I2S(R2I(CrocodileW_AoeBase)) + " / " + I2S(R2I(CrocodileW_AoeBase + CrocodileW_AoeStep)) + " / " + I2S(R2I(CrocodileW_AoeBase + CrocodileW_AoeStep * 2)) + " / " + I2S(R2I(CrocodileW_AoeBase + CrocodileW_AoeStep * 3)) + " / " + I2S(R2I(CrocodileW_Aoe))) + T_Dur("Duration", CrocodileW_Duration) + T_Prop("Hits", I2R(CrocodileW_Hits)) + T_Slow(I2R(CrocodileW_Slow), CrocodileW_Duration) + T_Prop("Max Passive Mana Burns", I2R(CrocodileW_ManaBurnHits)) + T_Dur("Ground Sand", CrocodileSand_GroundDuration) + T_PropS("Ground Sand Slow", FormatInt(CrocodileSand_Slow) + "% / " + FormatInt(CrocodileSand_SlowLevel25) + "% / " + FormatInt(CrocodileSand_SlowLevel35) + "% at Hero Lv. 1 / " + FormatInt(CrocodileSand_SecondSlowHeroLevel) + " / " + FormatInt(CrocodileSand_ThirdSlowHeroLevel) + "; applies to all ground sand"), T_Bonus("Q Combo", FormatReal(CrocodileW_ComboStunEarly) + " sec stun and a partial pull; Agility x " + FormatReal(CrocodileW_ComboDamageAgi) + " physical damage from Q Lv. " + I2S(CrocodileW_ComboDamageQLevel) + ".") + T_Bonus("Hero Lv. " + I2S(CrocodileW_ComboFullLevel), "Q Combo stun " + FormatReal(CrocodileW_ComboStun) + " sec and pulls enemies up to " + I2S(R2I(CrocodileW_ComboPullRangeFactor * 100)) + "% of the way to the center.") + T_Bonus("R Combo", "Extends both abilities by " + FormatReal(CrocodileWR_DurationBonus) + " sec.") + T_Bonus("Hero Lv. 35", "Cast pause is halved. Zone activates after " + FormatReal(CrocodileW_BaseActivationTime) + " sec. Applies Q's " + FormatReal(CrocodileSand_Duration) + " sec sand mark; marked enemies leave ground sand as they move.")).setPreviewChannel().setPreviewDirected().setDecor("20")
    endfunction

    function WOS_UTB_Init_003_CrocodileE_ID takes nothing returns nothing
        call SpellData.create(CrocodileE_ID, 5, 1, 2, CrocodileE_DamageAgiBase, CrocodileE_DamageAgiStep, CrocodileE_StaticDamage, 0.0, T_Rad(CrocodileE_Aoe) + T_Invul(CrocodileE_Duration) + T_Prop("Dash Range", CrocodileE_Distance) + T_PropS("Charges", "1 (2 from ability Lv. " + I2S(CrocodileE_SecondChargeLevel) + "); 3 at Hero Lv. " + FormatInt(CrocodileE_ThirdChargeHeroLevel)) + T_PropS("Recharge", "Matches ability cooldown") + T_Dur("Use Cooldown", CrocodileE_UseCD) + T_Prop("Hits", I2R(CrocodileE_HitTicks)) + T_Dur("Ground Sand", CrocodileSand_GroundDuration) + T_PropS("Ground Sand Slow", FormatInt(CrocodileSand_Slow) + "% / " + FormatInt(CrocodileSand_SlowLevel25) + "% / " + FormatInt(CrocodileSand_SlowLevel35) + "% at Hero Lv. 1 / " + FormatInt(CrocodileSand_SecondSlowHeroLevel) + " / " + FormatInt(CrocodileSand_ThirdSlowHeroLevel) + "; applies to all ground sand"), "").setPreviewChannel().setPreviewDirected().setDecor("20")
    endfunction

    function WOS_UTB_Init_004_CrocodileR_ID takes nothing returns nothing
        call SpellData.createSimple(CrocodileR_ID, 5, 1, 2, CrocodileR_DamageAgi, CrocodileR_DamageStep, T_RadExp(CrocodileR_StartAoe, CrocodileR_EndAoe) + T_Dur("Duration", CrocodileR_Duration) + T_Prop("Hits per Target", I2R(CrocodileR_Hits)) + T_Dur("Damage Window", CrocodileR_HitDuration) + T_PropS("After Hits", "Pull only, toward the center") + T_Stun(CrocodileR_StunTime) + T_Dur("Ground Sand", CrocodileSand_GroundDuration) + T_PropS("Ground Sand Slow", FormatInt(CrocodileSand_Slow) + "% / " + FormatInt(CrocodileSand_SlowLevel25) + "% / " + FormatInt(CrocodileSand_SlowLevel35) + "% at Hero Lv. 1 / " + FormatInt(CrocodileSand_SecondSlowHeroLevel) + " / " + FormatInt(CrocodileSand_ThirdSlowHeroLevel) + "; applies to all ground sand"), T_Bonus("W Combo", "Combines with quicksand; extends both abilities by " + FormatReal(CrocodileWR_DurationBonus) + " sec.") + T_Bonus("Hero Lv. 35", "Applies Q's " + FormatReal(CrocodileSand_Duration) + " sec sand mark; marked enemies leave ground sand as they move.")).setPreviewChannel().setPreviewDirected().setDecor("50").addMech(T_CastAuto(CrocodileR_CastTime, true))
    endfunction

    function WOS_UTB_Init_005_CrocodileT_ID takes nothing returns nothing
        call SpellData.createSimple(CrocodileT_ID, 1, 1, 2, CrocodileT2_DamageAgi, 0.0, T_Rad(CrocodileT_MaxAoe) + T_PropS("Damage Source", "T2 detonation") + T_Dur("Channel", CrocodileT_Duration) + T_Dur("Spread", CrocodileT_SpreadTime) + T_PropS("Mana Drain", FormatReal(CrocodileT_ManaDrain*100.0) + "% Max MP / sec; up to " + FormatReal(CrocodileT_ManaDrain*100.0*CrocodileT_Duration) + "% over " + FormatReal(CrocodileT_Duration) + " sec; no passive mana burn") + T_PropS("Damage Reduction", FormatReal(CrocodileT_DamageReduction*100.0) + "% (" + FormatReal(CrocodileT_DamageReduction35*100.0) + "% from Hero Lv. " + I2S(CrocodileT_DamageReductionHeroLevel) + ")") + T_Dur("T2 Unlock", CrocodileT2_UnlockTime) + T_Dur("Ground Sand", CrocodileSand_GroundDuration) + T_PropS("Ground Sand Slow", FormatInt(CrocodileSand_Slow) + "% / " + FormatInt(CrocodileSand_SlowLevel25) + "% / " + FormatInt(CrocodileSand_SlowLevel35) + "% at Hero Lv. 1 / " + FormatInt(CrocodileSand_SecondSlowHeroLevel) + " / " + FormatInt(CrocodileSand_ThirdSlowHeroLevel) + "; applies to all ground sand"), "Immune to crowd control while channeling. T2 detonates active sand. From Hero Lv. 35: applies Q's 5 sec sand mark; marked enemies leave ground sand as they move.").setPreviewChannel().setDecor("100")
    endfunction

    function WOS_UTB_Init_006_CrocodileT2_ID takes nothing returns nothing
        call SpellData.createSimple(CrocodileT2_ID, 1, 1, 2, CrocodileT2_DamageAgi, 0.0, T_Dur("Availability", CrocodileT2_Window) + T_Dur("Explosion Delay", CrocodileT2_Delay), "Each enemy inside active sand takes damage once. Removes the detonated sand.").setPreviewChannel()
    endfunction

    function WOS_UTB_Init_007_CrocodileF_ID takes nothing returns nothing
        call SpellData.createSimple(CrocodileF_ID, 1, 0, 2, CrocodileF_DamageAgi, 0.0, T_Prop("Required Hero Level", I2R(CrocodileF_MinHeroLevel)) + T_Prop("Max Stacks", I2R(CrocodileF_MaxStacks)) + T_Prop("Attack Range", CrocodileF_Range) + T_PropS("Attack Speed", "+" + FormatReal(CrocodileF_AttackSpeed*100.0) + "%") + T_Dur("Cooldown", CrocodileF_InternalCD) + T_Dur("Ground Sand", CrocodileSand_GroundDuration) + T_PropS("Ground Sand Slow", FormatInt(CrocodileSand_Slow) + "% / " + FormatInt(CrocodileSand_SlowLevel25) + "% / " + FormatInt(CrocodileSand_SlowLevel35) + "% at Hero Lv. 1 / " + FormatInt(CrocodileSand_SecondSlowHeroLevel) + " / " + FormatInt(CrocodileSand_ThirdSlowHeroLevel) + "; applies to all ground sand"), "Enhanced normal attack. Each successful cast grants one stack from the required hero level. Three stacks launch three blades with triple damage; each enemy is hit once.").setDecor("20 / 50")
    endfunction

    function WOS_UTB_Init_008_CrocodileG_ID takes nothing returns nothing
        call SpellData.createUtility(CrocodileG_ID, 1, T_PropS("Spell Mana Drain", FormatReal(CrocodileG_ManaDrain*100.0) + "% Max MP per hit") + T_PropS("Damage Bonus", FormatReal(CrocodileG_MissingScale*100.0) + "% per 1% missing target mana, up to " + FormatReal(CrocodileG_MaxBonus*100.0) + "%") + T_Prop("Sand Movement Speed", I2R(CrocodileG_MoveSpeed)), "Movement speed bonus applies while standing on active sand.")
    endfunction

    function WOS_UTB_Init_009_Crocodile_ID takes nothing returns nothing
        local HeroData form
        set form = HeroData.create(Crocodile_ID, 0, CrocodileQ_ID, CrocodileW_ID, CrocodileE_ID, CrocodileR_ID, CrocodileT_ID, CrocodileF_ID, CrocodileG_ID, 0, 0, 0)
        call form.addExtra(CrocodileT2_ID, 0, 0, 0, 0, 0, 0, 0, 0, 0)
    endfunction

    function WOS_UTB_Init_010_AkainuQ_ID takes nothing returns nothing

        // ===========================================================================
        // 1. Сакадзуки Акаину (Akainu_ID) -> Strength (1)
        // ===========================================================================
        // --- БАЗОВЫЕ СПОСОБНОСТИ ---
        call SpellData.create(AkainuQ_ID, 5, 1, 1, AkainuQ_DamageStrBase, AkainuQ_DamageStrStep, AkainuQ_Damage2StaticBase, AkainuQ_Damage2StaticStep, T_Rad(AkainuQ_DamageAoe) + T_CastAuto(AkainuQ_CastTime, AkainuQ_IsInvul) + T_Stun(AkainuQ_Stun) + T_Push(AkainuQ_PushRange) + T_Dur("Push Duration", AkainuQ_PushDuration), "").setDecor(T_Decor(AkainuQ_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_011_AkainuW_ID takes nothing returns nothing
        call SpellData.create(AkainuW_ID, 5, 2, 1, AkainuW_DamageStrBase, AkainuW_DamageStrStep, AkainuW_Damage2StaticBase, AkainuW_Damage2StaticStep, T_Prop("Punches", AkainuW_Fists) + T_Prop("Search Radius", AkainuW_DamageAoe) + T_RadExp(0, AkainuW_DamageAoePunch) + T_CastAuto(AkainuW_CastTime, AkainuW_IsInvul) + T_Slow(AkainuW_Slow, AkainuW_Duration), "").setDecor(T_DecorExp(AkainuW_DecorFlightDamage, AkainuW_DecorImpactDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_012_AkainuE_ID takes nothing returns nothing
        call SpellData.create(AkainuE_ID, 5, 2, 1, AkainuE_DamageStrBase, AkainuE_DamageStrStep, HeroE_StaticDamage, 0.0, T_Rad(AkainuE_DamageAoe) + T_CastAuto(AkainuE_CastTime, AkainuE_IsInvul), "").setDecor(T_Decor(AkainuE_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_013_AkainuR_ID takes nothing returns nothing
        call SpellData.createSimple(AkainuR_ID, 5, 1, 1, AkainuR_DamageStrBase, AkainuR_DamageStrStep, T_Rad(AkainuR_DamageAoe) + T_CastAuto(AkainuR_CastTime, AkainuR_IsInvul) + T_Stun(AkainuR_Stun) + T_Push(AkainuR_PushRange) + T_Dur("Push Duration", AkainuR_PushDuration), "").setDecor(T_Decor(AkainuR_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_014_AkainuT_ID takes nothing returns nothing
        call SpellData.createSimple(AkainuT_ID, 1, 2, 1, AkainuT_DamageStrBase, 0.0, T_Prop("Meteors", AkainuT_Fists) + T_Dur("Barrage", I2R(AkainuT_Fists) * AkainuT_FistPeriod) + T_Prop("Aimed Meteors", I2R(AkainuT_AimedFists)) + T_Dur("Meteor Interval", AkainuT_FistPeriod) + T_PropS("Targeting", "Up to " + I2S(AkainuT_AimedFists) + " meteors spawn over an enemy in the area; all others are random") + T_Prop("Area Radius", AkainuT_DamageAoe) + T_RadExp(0, AkainuT_DamageAoePunch) + T_CastAuto(AkainuT_CastTime, AkainuT_IsInvul) + T_Dur("Meteor Shower Duration", I2R(AkainuT_Fists) * AkainuT_FistPeriod) + T_Slow(AkainuT_Slow, AkainuT_Duration), "").setDecor(T_Decor(AkainuT_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_015_AkainuF_ID takes nothing returns nothing
        call SpellData.createUtility(AkainuF_ID, 1, T_PropS("Physical Resist and 'Magma' from Lv. 12", FormatInt(AkainuF_DamagePhysResist) + "%"), T_Bonus("Magma", "Damaging abilities ignite enemies for 5 sec. Each second deals Strength x " + FormatReal(AkainuF_MagmaDamage) + " magic damage. Reduces their current physical and magic resistance by 30% (50% becomes 35%). Hits refresh the duration. From Lv. 35, basic attacks also apply Magma."))
    endfunction

    function WOS_UTB_Init_016_Akainu_ID takes nothing returns nothing
        local HeroData form
        // --- РЕГИСТРАЦИЯ НАБОРА СПОСОБНОСТЕЙ ГЕРОЯ ---
        set form = HeroData.create(Akainu_ID, 0, AkainuQ_ID, AkainuW_ID, AkainuE_ID, AkainuR_ID, AkainuT_ID, AkainuF_ID, 0, 0, 0, 0)
    endfunction

    function WOS_UTB_Init_017_AinzQ_ID takes nothing returns nothing
        
        // ===========================================================================
        // 2. Аинз Оал Гоун (Ainz_ID) -> Интеллект (3)
        // ===========================================================================
        // --- ФОРМА 0 (БАЗОВАЯ) ---
        call SpellData.create(AinzQ_ID, 5, 2, 3, AinzQ_DamageIntBase, AinzQ_DamageIntStep, AinzQ_Damage2StaticBase, AinzQ_Damage2StaticStep, T_Rad(AinzQ_DamageAoe) + T_Prop("Trigger Radius", AinzQ_MineTriggerAoe) + T_Dur("Mine Lifetime", AinzQ_MineDuration) + T_Prop("Chain Radius", AinzQ_MineChainAoe) + T_Prop("Min Spacing", AinzQ_MineMinDistance), T_Bonus("Dozen Layer Buffs (F)", "Chanting unlocks Ring of Mines (Q2) for " + FormatInt(AinzF_Q2Duration) + " sec") + T_Bonus("Chain Reaction", "Detonation triggers all armed mines within " + FormatInt(AinzQ_MineChainAoe) + " AoE") + T_Bonus("T Mode", "Replaced by Twin Dragon Lightning (Q3)")).setDecor(T_Decor(AinzQ_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_018_AinzW_ID takes nothing returns nothing
        call SpellData.create(AinzW_ID, 5, 1, 3, AinzW2_DamageIntBase, AinzW2_DamageIntStep, AinzW2_Damage2StaticBase, AinzW2_Damage2StaticStep, T_PropS("Knights Summoned", "<L:1/2/3/4/5>") + T_PropS("Knight HP", "<L:" + I2S(AinzW_SummonHpBase) + "/" + I2S(AinzW_SummonHpBase + AinzW_SummonHpStep) + "/" + I2S(AinzW_SummonHpBase + AinzW_SummonHpStep*2) + "/" + I2S(AinzW_SummonHpBase + AinzW_SummonHpStep*3) + "/" + I2S(AinzW_SummonHpBase + AinzW_SummonHpStep*4) + ">") + T_Dur("Duration", AinzW_Duration) + T_Prop("Hit Radius", AinzW_KnightHitAoe), T_Bonus("Active (W2)", "Orders closest Knight to charge or protect an ally") + T_Bonus("Active (W3)", "Orders up to " + I2S(AinzW_ChargeKnights) + " Knights to charge in formation") + T_Bonus("T Mode", "Replaced by Negative Burst (W4)")).setDecor(T_Decor(AinzW_DecorDamage)).setPreviewChannel()
    endfunction

    function WOS_UTB_Init_019_AinzE_ID takes nothing returns nothing
        call SpellData.createSimple(AinzE_ID, 5, 1, 3, AinzE_DamageIntBase, AinzE_DamageIntStep, T_PropS("E bonus", "+" + FormatInt(HeroE_StaticDamage) + " damage in total, split over the hits") + T_Prop("Wall Length", AinzE_WallLength) + T_Prop("Wall Width", AinzE_RectWidth) + T_PropS("Duration", "<L:" + FormatReal(AinzE_DurationBase) + "/" + FormatReal(AinzE_DurationBase+AinzE_DurationStep) + "/" + FormatReal(AinzE_DurationBase+AinzE_DurationStep*2) + "/" + FormatReal(AinzE_DurationBase+AinzE_DurationStep*3) + "/" + FormatReal(AinzE_DurationBase+AinzE_DurationStep*4) + "> sec") + T_Slow(I2R(AinzE_Slow), 1.0), T_Bonus("Wall Collision", "Enemies pushed into wall take Int x " + FormatReal(AinzE_WallHitDamageInt) + " Mag. Dmg and are stunned for " + FormatReal(AinzE_WallHitStun) + " sec") + T_Bonus("Ability Lv. 5", "Unlocks Hold of Ribs (E2)") + T_Bonus("T Mode", "Replaced by Black Hole (E3)")).setDecor(T_Decor(AinzE_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_020_AinzR_ID takes nothing returns nothing
        call SpellData.create(AinzR_ID, 5, 2, 3, AinzR_DamageIntBase, AinzR_DamageIntStep, AinzR_Damage2StaticBase, AinzR_Damage2StaticStep, T_Rad(AinzR_DamageAoe) + T_CastAuto(AinzR_CastTime, AinzR_IsInvul) + T_Element(AinzR_Debuff), T_Bonus("T Mode", "Replaced by Cry of the Banshee (R2)")).setDecor(T_Decor(AinzR_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_021_AinzT_ID takes nothing returns nothing
        call SpellData.createUtility(AinzT_ID, 1, T_Dur("Chant Duration", AinzT_Duration) + T_Dur("T Mode Duration", AinzT_AddDuration) + T_Rad(AinzT_DamageAoe) + T_PropS("All Resistances Reduction", "-" + FormatInt(AinzT_ResistReduce) + "%") + T_Dur("Cooldown Reduction", AinzT_ReduceCd), T_Bonus("Empowerment", "Super-Tier Q, W, E and R inherit the remaining cooldowns, reduced by " + FormatReal(AinzT_ReduceCd) + " sec") + T_Bonus("Death Toll", "After " + FormatReal(AinzT_Duration) + " sec chant, shreds enemy resistances in a massive area for " + FormatInt(AinzT_AddDuration) + " sec")).setDecor(T_Decor(AinzT_DecorDamage)).setPreviewChannel().addMech(T_PropS("Iframe", FormatReal(AinzT_ReleaseTime) + " sec (on chant completion)"))
    endfunction

    function WOS_UTB_Init_022_AinzF_ID takes nothing returns nothing
        call SpellData.createUtility(AinzF_ID, 1, T_PropS("Channeling", FormatReal(AinzF_Channel12) + " / " + FormatReal(AinzF_Channel25) + " sec / unlimited (Hero Lv. 12 / 25 / 35)") + T_Dur("Q2 Duration", AinzF_Q2Duration), T_Bonus("Chant Layers", "Grants up to " + I2S(AinzF_Layers) + " cumulative combat buffs during channeling and unlocks Ring of Mines (Q2)")).setPreviewChannel()
    endfunction

    function WOS_UTB_Init_023_AinzG_ID takes nothing returns nothing
        call SpellData.create(AinzG_ID, 1, 2, 3, AinzG_DamageIntBase, AinzG_DamageIntStep, 0.0, 0.0, T_Rad(AinzG_Aoe) + T_CastDurationAuto(AinzG_PrepareTime, AinzG_IsInvul, AinzG_Duration, AinzG_IsInvul) + T_Prop("Pulses", AinzG_DamageCount) + T_Dur("Pulse Interval", AinzG_DamagePeriod), "").setDecor(T_Decor(AinzG_DecorDamage)).setPreviewChannel()
    endfunction

    function WOS_UTB_Init_024_AinzQ2_ID takes nothing returns nothing
        // --- ДОПОЛНИТЕЛЬНЫЕ И СВЯЗАННЫЕ СПОСОБНОСТИ ---
        call SpellData.create(AinzQ2_ID, 5, 2, 3, AinzQ_DamageIntBase, AinzQ_DamageIntStep, AinzQ_Damage2StaticBase, AinzQ_Damage2StaticStep, T_Rad(AinzQ_DamageAoe) + T_Prop("Ring Radius", AinzQ2_MineOffset) + T_Prop("Mines Placed", AinzQ2_MineCount) + T_Dur("Mine Lifetime", AinzQ2_MineDuration), T_Bonus("Formation", "Places " + I2S(AinzQ2_MineCount) + " mines in a ring around target area")).setDecor(T_Decor(AinzQ2_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_025_AinzW2_ID takes nothing returns nothing
        call SpellData.create(AinzW2_ID, 5, 1, 3, AinzW2_DamageIntBase, AinzW2_DamageIntStep, AinzW2_Damage2StaticBase, AinzW2_Damage2StaticStep, T_Prop("Charge Range", AinzW_KnightRunRange) + T_Prop("Hit Radius", AinzW_KnightHitAoe), T_Bonus("Target Ally", "Grants protective shield. When ally is attacked, nearest Knight teleports and counter-charges attacker") + T_Bonus("Wall Collision", "Enemies pushed into Wall of Skeleton (E) take Int x " + FormatReal(AinzE_WallHitDamageInt) + " Mag. Dmg and are stunned for " + FormatReal(AinzE_WallHitStun) + " sec")).setDecor(T_Decor(AinzW2_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_026_AinzW3_ID takes nothing returns nothing
        call SpellData.create(AinzW3_ID, 5, 1, 3, AinzW2_DamageIntBase, AinzW2_DamageIntStep, AinzW2_Damage2StaticBase, AinzW2_Damage2StaticStep, T_Prop("Charge Range", AinzW_KnightRunRange) + T_Prop("Hit Radius", AinzW_KnightHitAoe) + T_Prop("Knights", I2R(AinzW_ChargeKnights)), T_Bonus("Formation Charge", "Teleports up to " + I2S(AinzW_ChargeKnights) + " living Knights in line and charges together") + T_Bonus("Wall Collision", "Enemies pushed into Wall of Skeleton (E) take Int x " + FormatReal(AinzE_WallHitDamageInt) + " Mag. Dmg and are stunned for " + FormatReal(AinzE_WallHitStun) + " sec")).setDecor(T_Decor(AinzW3_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_027_AinzE2_ID takes nothing returns nothing
        call SpellData.createSimple(AinzE2_ID, 5, 1, 3, AinzE2_DamageIntBase, AinzE2_DamageIntStep, T_Root(AinzE2_RootDuration) + T_Dur("Damage Interval", AinzE2_DamagePeriod), T_Bonus("Ability Lv. 5", "Traps target inside bone cage, dealing continuous physical damage")).setDecor(T_Decor(AinzE2_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_028_AinzQ3_ID takes nothing returns nothing
        // --- СПОСОБНОСТИ T-РЕЖИМА (The Goal of All Life is Death) ---
        call SpellData.create(AinzQ3_ID, 5, 2, 3, AinzTQ_DamageIntBase, 0.0, 0.0, 0.0, T_RadExp(AinzTQ_DamageAoe, AinzTQ_DamageAoe2) + T_CastAuto(AinzTQ_CastTime, AinzTQ_IsInvul) + T_Prop("Max Bounces", AinzTQ_MaxChain) + T_Prop("Search Range", AinzTQ_SearchAoe), T_Bonus("Form", "|cff00BFFFT Mode: Twin Dragon Lightning|r")).setDecor(T_Decor(AinzTQ_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_029_AinzW4_ID takes nothing returns nothing
        call SpellData.create(AinzW4_ID, 5, 1, 3, AinzTW_DamageIntBase, 0.0, 0.0, 0.0, T_Rad(AinzTW_DamageAoe) + T_CastAuto(AinzTW_CastTime, AinzTW_IsInvul) + T_Slow(I2R(AinzTW_Slow), I2R(AinzTW_Duration)), T_Bonus("Form", "|cff00BFFFT Mode: Negative Burst|r")).setDecor(T_Decor(AinzTW_DecorDamage)).setPreviewChannel()
    endfunction

    function WOS_UTB_Init_030_AinzE3_ID takes nothing returns nothing
        call SpellData.create(AinzE3_ID, 5, 2, 3, AinzTE_DamageIntBase, 0.0, 0.0, 0.0, T_Rad(AinzTE_DamageAoe) + T_Cast(AinzTE_CastTime) + T_DurAuto(AinzTE_Duration, AinzTE_IsInvul) + T_Prop("Pulses", AinzTE_PulseCount) + T_Prop("Pull Range", AinzTE_PullMaxRange), T_Bonus("Form", "|cff00BFFFT Mode: Black Hole|r")).setDecor(T_Decor(AinzTE_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_031_AinzR2_ID takes nothing returns nothing
        call SpellData.create(AinzR2_ID, 5, 2, 3, AinzTR_DamageIntBase, AinzTR_DamageIntStep, 0.0, 0.0, T_Prop("Max Range", AinzTR_MaxRange) + T_CastAuto(AinzTR_CastTime, AinzTR_IsInvul) + T_Push(AinzR_PushRange), T_Bonus("Form", "|cff00BFFFT Mode: Cry of the Banshee|r") + T_Bonus("Wall Collision", "Enemies pushed into Wall of Skeleton (E) take Int x " + FormatReal(AinzE_WallHitDamageInt) + " Mag. Dmg and are stunned for " + FormatReal(AinzE_WallHitStun) + " sec")).setDecor(T_Decor(AinzTR_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_032_Ainz_ID takes nothing returns nothing
        local HeroData form
        // --- РЕГИСТРАЦИЯ НАБОРОВ СПОСОБНОСТЕЙ ГЕРОЯ ---
        // Форма 0: Базовый набор
        set form = HeroData.create(Ainz_ID, 0, AinzQ_ID, AinzW_ID, AinzE_ID, AinzR_ID, AinzT_ID, AinzF_ID, AinzG_ID, AinzQ2_ID, AinzW2_ID, AinzW3_ID)
        call form.addExtra(AinzE2_ID, AinzQ3_ID, AinzW4_ID, AinzE3_ID, AinzR2_ID, 0, 0, 0, 0, 0)
    endfunction

    function WOS_UTB_Init_033_Ainz_ID takes nothing returns nothing
        local HeroData form
        // Форма 1: Режим The Goal of All Life is Death
        set form = HeroData.create(Ainz_ID, 1, AinzQ3_ID, AinzW4_ID, AinzE3_ID, AinzR2_ID, AinzT_ID, AinzF_ID, AinzG_ID, 0, 0, 0)
    endfunction

    function WOS_UTB_Init_034_LaxusQ_ID takes nothing returns nothing
        
        // ===========================================================================
        // 3. Лексус Дреяр (Laxus_ID) -> Сила (1)
        // ===========================================================================
        // --- ФОРМА 0 (БАЗОВАЯ) ---
        call SpellData.create(LaxusQ_ID, 5, 2, 1, LaxusQ_DamageStrBase, LaxusQ_DamageStrStep, LaxusQ_Damage2StaticBase, LaxusQ_Damage2StaticStep, T_Rad(LaxusQ_DamageAoe) + T_CastAuto(LaxusQ_CastTime, LaxusQ_IsInvul), T_Bonus("Dragon Slayer Mode", "Replaced by piercing beam Raienryuu Roar (Q2)") + T_Bonus("Red Lightning Mode (Lv. 35)", "Roar gains additional +Str x " + FormatReal(LaxusGQ2_DamageStrBonus) + " damage")).setDecor(T_Decor(LaxusQ_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_035_LaxusW_ID takes nothing returns nothing
        call SpellData.create(LaxusW_ID, 5, 1, 1, LaxusW_DamageStrBase, LaxusW_DamageStrStep, LaxusW_Damage2StaticBase, LaxusW_Damage2StaticStep, T_CastAuto(LaxusW_CastTime, LaxusW_IsInvul) + T_Stun(LaxusW_Stun) + T_Push(LaxusW_PushRange), T_Bonus("Ability Lv. 5", "Landing the strike unlocks Roaring Thunder Crush (W2) for " + FormatReal(LaxusW2_AvailableDuration) + " sec") + T_Bonus("Dragon Slayer Mode", "Applies Electro debuff") + T_Bonus("Red Lightning Mode (Lv. 35)", "Deals additional +Str x " + FormatReal(LaxusGW_DamageStrBonus2) + " damage")).setDecor(T_Decor(LaxusW_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_036_LaxusE_ID takes nothing returns nothing
        call SpellData.create(LaxusE_ID, 5, 1, 1, LaxusE_DamageStrBase, LaxusE_DamageStrStep, LaxusE_Damage2StaticBase, LaxusE_Damage2StaticStep, T_Rad(LaxusE_DamageAoe) + T_CastAuto(LaxusE_CastTime, LaxusE_IsInvul) + T_Element(LaxusE_Debuff) + T_Slow(I2R(LaxusE_Slow), I2R(LaxusE_Duration)), T_Bonus("Red Lightning Mode (Lv. 35)", "Deals additional +Str x " + FormatReal(LaxusGE_DamageStrBonus2) + " damage")).setDecor(T_Decor(LaxusE_DecorDamage)).setPreviewChannel()
    endfunction

    function WOS_UTB_Init_037_LaxusR_ID takes nothing returns nothing
        call SpellData.create(LaxusR_ID, 5, 2, 1, LaxusR_DamageStrBase, LaxusR_DamageStrStep, LaxusR_Damage2StaticBase, LaxusR_Damage2StaticStep, T_RadExp(LaxusR_DamageAoe, LaxusR_DamageAoe2) + T_CastAuto(LaxusR_CastTime, LaxusR_IsInvul) + T_Stun(LaxusR_Stun), T_Bonus("Splash Damage", FormatReal(LaxusR_SplashFactor * 100.0) + "% to secondary enemies") + T_Bonus("Electrified Target", "+" + FormatInt(LaxusR_DamageBonus) + "% Damage against targets with Electro debuff") + T_Bonus("Synergy (Natsu)", "Targeting ally Natsu (Lv. 25+) awakens his Raienryuu Mode for " + FormatReal(LaxusR_NatsuModeTime) + " sec (" + FormatReal(LaxusR_NatsuModeCD) + " sec CD)") + T_Bonus("Dragon Slayer Mode", "Deals +Str x " + FormatReal(LaxusGR_DamageStrBonus) + " damage and applies Electro debuff") + T_Bonus("Red Lightning Mode (Lv. 35)", "Deals additional +Str x " + FormatReal(LaxusGR_DamageStrBonus2) + " damage (+Str x " + FormatReal(LaxusGR_DamageStrBonus + LaxusGR_DamageStrBonus2) + " total bonus)")).setDecor(T_DecorExp(LaxusR_DecorDamage, LaxusR_ExplosionDecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_038_LaxusT_ID takes nothing returns nothing
        call SpellData.createSimple(LaxusT_ID, 1, 2, 1, LaxusT_DamageStrBase, 0.0, T_Rad(LaxusT_DamageAoe) + T_CastAuto(LaxusT_CastTime, LaxusT_IsInvul) + T_Silence(LaxusT_Silence), "").setDecor(T_Decor(LaxusT_DecorDamage)).setPreviewChannel()
    endfunction

    function WOS_UTB_Init_039_LaxusG_ID takes nothing returns nothing
        call SpellData.createUtility(LaxusG_ID, 2, T_PropS("Lightning Absorption", "Incoming Electro restores " + FormatReal(Laxus_LightningManaRestore) + " mana and reduces G cooldown by " + FormatReal(Laxus_LightningGReduceCD) + " sec and Q (both forms) cooldown by " + FormatReal(Laxus_LightningQReduceCD) + " sec; prevents its stun and mana burn") + T_Dur("Duration", LaxusG_Duration) + T_PropS("Empowerment", "Replaces Q with Raienryuu Roar (Q2)|nAll abilities and attacks apply Electro debuff|n+" + I2S(LaxusG_MsLevels * 10) + " movement speed, +" + I2S(LaxusG_AttackSpeedPct) + "% attack speed"), T_Bonus("Lv. 35 Red Lightning", "+" + FormatInt(LaxusG_HpBonus35) + " Max HP, +" + I2S(LaxusG_MsLevels35 * 10) + " movement speed, +" + I2S(LaxusG_AttackSpeedPct35) + "% attack speed, transforms into Red Lightning Mode and adds +Str x 1.0 damage to all abilities")).setDecor(T_Decor(LaxusG_DecorDamage)).setPreviewChannel()
    endfunction

    function WOS_UTB_Init_040_LaxusF_ID takes nothing returns nothing
        call SpellData.createSimple(LaxusF_ID, 1, 1, 1, LaxusF_DamageStrBase, 0.0, T_CastAuto(LaxusF_CastTime, LaxusF_IsInvul) + T_Element(LaxusF_Debuff) + T_Stun(LaxusF_Stun) + T_Push(LaxusF_PushRange), T_Bonus("Lv. 25 Instinct", "Unlocks when an ally within " + FormatInt(LaxusF_AoeSearch) + " takes " + FormatInt(LaxusF_DmgPorog) + "+ damage (" + FormatReal(LaxusF_ProcCD) + " sec CD)|nActive: Teleports in lightning form and counter-strikes") + T_Bonus("Red Lightning Mode (Lv. 35)", "Deals additional +Str x " + FormatReal(LaxusGF_DamageStrBonus2) + " damage")).setDecor(T_Decor(LaxusF_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_041_LaxusQ2_ID takes nothing returns nothing

        // --- ДОПОЛНИТЕЛЬНЫЕ СПОСОБНОСТИ ФОРМЫ 0 ---
        call SpellData.create(LaxusQ2_ID, 5, 2, 1, LaxusQ_DamageStrBase, LaxusQ_DamageStrStep, LaxusQ_Damage2StaticBase, LaxusQ_Damage2StaticStep, T_RadExp(LaxusQ2_DamageAoe, LaxusQ2_DamageAoe2) + T_CastAuto(LaxusQ2_CastTime, LaxusQ2_IsInvul) + T_Element(LaxusQ2_Debuff), T_Bonus("Dragon Slayer Mode", "Replaces Lightning Strike during transformation") + T_Bonus("Red Lightning Mode (Lv. 35)", "Deals additional +Str x " + FormatReal(LaxusGQ2_DamageStrBonus) + " damage")).setDecor(T_DecorExp(LaxusQ2_DecorDamage, LaxusQ2_ExplosionDecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_042_LaxusW2_ID takes nothing returns nothing
        call SpellData.create(LaxusW2_ID, 1, 1, 1, LaxusW2_DamageStrBase, 0.0, 0.0, 0.0, T_Rad(LaxusW2_DamageAoe) + T_CastAuto(LaxusW2_CastTime, LaxusW2_IsInvul) + T_Stun(LaxusW2_Stun), T_Bonus("Combo Activation", "Available for " + FormatReal(LaxusW2_AvailableDuration) + " sec after landing Lightning Dragon Jaw (W)") + T_Bonus("Dragon Slayer Mode", "Applies Electro debuff") + T_Bonus("Red Lightning Mode (Lv. 35)", "Both strikes deal additional +Str x " + FormatReal(LaxusGW2_DamageStrBonus2) + " damage")).setSecondDamage(2, "Mag. Damage (Primary target):", 1, LaxusW2_DamageStrBase2, 0.0, 0.0, 0.0).setDecor(T_Decor(LaxusW2_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_043_LaxusQ2_ID takes nothing returns nothing

        // --- ФОРМА 1 (LIGHTNING DRAGON SLAYER MODE - MODE G) ---
        call SpellData.createAlt(LaxusQ2_ID, 1, 5, 2, 1, LaxusQ_DamageStrBase, LaxusQ_DamageStrStep, LaxusQ_Damage2StaticBase, LaxusQ_Damage2StaticStep, T_RadExp(LaxusQ2_DamageAoe, LaxusQ2_DamageAoe2) + T_CastAuto(LaxusQ2_CastTime, LaxusQ2_IsInvul) + T_Element(LaxusQ2_Debuff), T_Bonus("Form", "|cff9933ffDragon Slayer Mode|r") + T_Bonus("Red Lightning Mode (Lv. 35)", "Gains additional +Str x " + FormatReal(LaxusGQ2_DamageStrBonus) + " damage")).setDecor(T_DecorExp(LaxusQ2_DecorDamage, LaxusQ2_ExplosionDecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_044_LaxusW_ID takes nothing returns nothing
        call SpellData.createAlt(LaxusW_ID, 1, 5, 1, 1, LaxusW_DamageStrBase, LaxusW_DamageStrStep, LaxusW_Damage2StaticBase, LaxusW_Damage2StaticStep, T_CastAuto(LaxusW_CastTime, LaxusW_IsInvul) + T_Element(LaxusW_Debuff) + T_Stun(LaxusW_Stun) + T_Push(LaxusW_PushRange), T_Bonus("Form", "|cff9933ffDragon Slayer Mode|r") + T_Bonus("Ability Lv. 5", "Landing the strike unlocks Roaring Thunder Crush (W2) for " + FormatReal(LaxusW2_AvailableDuration) + " sec") + T_Bonus("Red Lightning Mode (Lv. 35)", "Deals additional +Str x " + FormatReal(LaxusGW_DamageStrBonus2) + " damage")).setDecor(T_Decor(LaxusW_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_045_LaxusW2_ID takes nothing returns nothing
        call SpellData.createAlt(LaxusW2_ID, 1, 1, 1, 1, LaxusW2_DamageStrBase, 0.0, 0.0, 0.0, T_Rad(LaxusW2_DamageAoe) + T_CastAuto(LaxusW2_CastTime, LaxusW2_IsInvul) + T_Element(LaxusW2_Debuff) + T_Stun(LaxusW2_Stun), T_Bonus("Form", "|cff9933ffDragon Slayer Mode|r") + T_Bonus("Red Lightning Mode (Lv. 35)", "Both strikes deal additional +Str x " + FormatReal(LaxusGW2_DamageStrBonus2) + " damage")).setSecondDamage(2, "Mag. Damage (Primary target):", 1, LaxusW2_DamageStrBase2, 0.0, 0.0, 0.0).setDecor(T_Decor(LaxusW2_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_046_LaxusE_ID takes nothing returns nothing
        call SpellData.createAlt(LaxusE_ID, 1, 5, 1, 1, LaxusE_DamageStrBase, LaxusE_DamageStrStep, LaxusE_Damage2StaticBase, LaxusE_Damage2StaticStep, T_Rad(LaxusE_DamageAoe) + T_CastAuto(LaxusE_CastTime, LaxusE_IsInvul) + T_Element(LaxusE_Debuff) + T_Slow(I2R(LaxusE_Slow), I2R(LaxusE_Duration)), T_Bonus("Form", "|cff9933ffDragon Slayer Mode|r") + T_Bonus("Red Lightning Mode (Lv. 35)", "Deals additional +Str x " + FormatReal(LaxusGE_DamageStrBonus2) + " damage")).setDecor(T_Decor(LaxusE_DecorDamage)).setPreviewChannel()
    endfunction

    function WOS_UTB_Init_047_LaxusR_ID takes nothing returns nothing
        call SpellData.createAlt(LaxusR_ID, 1, 5, 2, 1, LaxusR_DamageStrBase + LaxusGR_DamageStrBonus, LaxusR_DamageStrStep, LaxusR_Damage2StaticBase, LaxusR_Damage2StaticStep, T_RadExp(LaxusR_DamageAoe, LaxusR_DamageAoe2) + T_CastAuto(LaxusR_CastTime, LaxusR_IsInvul) + T_Element(3) + T_Stun(LaxusR_Stun), T_Bonus("Form", "|cff9933ffDragon Slayer Mode|r") + T_Bonus("Splash Damage", FormatReal(LaxusR_SplashFactor * 100.0) + "% to secondary enemies") + T_Bonus("Electrified Target", "+" + FormatInt(LaxusR_DamageBonus) + "% Damage against targets with Electro debuff") + T_Bonus("Red Lightning Mode (Lv. 35)", "Deals additional +Str x " + FormatReal(LaxusGR_DamageStrBonus2) + " damage")).setDecor(T_DecorExp(LaxusR_DecorDamage, LaxusR_ExplosionDecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_048_LaxusF_ID takes nothing returns nothing
        call SpellData.createAlt(LaxusF_ID, 1, 1, 1, 1, LaxusF_DamageStrBase, 0.0, 0.0, 0.0, T_CastAuto(LaxusF_CastTime, LaxusF_IsInvul) + T_Element(LaxusF_Debuff) + T_Stun(LaxusF_Stun) + T_Push(LaxusF_PushRange), T_Bonus("Form", "|cff9933ffDragon Slayer Mode|r") + T_Bonus("Red Lightning Mode (Lv. 35)", "Deals additional +Str x " + FormatReal(LaxusGF_DamageStrBonus2) + " damage")).setDecor(T_Decor(LaxusF_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_049_LaxusQ2_ID takes nothing returns nothing

        // --- ФОРМА 2 (RED LIGHTNING DRAGON MODE - LV. 35) ---
        call SpellData.createAlt(LaxusQ2_ID, 2, 5, 2, 1, LaxusQ_DamageStrBase + LaxusGQ2_DamageStrBonus, LaxusQ_DamageStrStep, LaxusQ_Damage2StaticBase, LaxusQ_Damage2StaticStep, T_RadExp(LaxusQ2_DamageAoe, LaxusQ2_DamageAoe2) + T_CastAuto(LaxusGQ_CastTime, LaxusQ2_IsInvul) + T_Element(LaxusQ2_Debuff), T_Bonus("Form", "|cffFF0000Red Lightning Mode|r") + T_Bonus("Red Dragon Core", "Infused with Red Lightning; maximum roar power unlocked")).setDecor(T_DecorExp(LaxusQ2_DecorDamage, LaxusQ2_ExplosionDecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_050_LaxusW_ID takes nothing returns nothing
        call SpellData.createAlt(LaxusW_ID, 2, 5, 1, 1, LaxusW_DamageStrBase + LaxusGW_DamageStrBonus2, LaxusW_DamageStrStep, LaxusW_Damage2StaticBase, LaxusW_Damage2StaticStep, T_CastAuto(LaxusW_CastTime, LaxusW_IsInvul) + T_Element(LaxusW_Debuff) + T_Stun(LaxusW_Stun) + T_Push(LaxusW_PushRange), T_Bonus("Form", "|cffFF0000Red Lightning Mode|r") + T_Bonus("Ability Lv. 5", "Landing the strike unlocks Roaring Thunder Crush (W2) for " + FormatReal(LaxusW2_AvailableDuration) + " sec")).setDecor(T_Decor(LaxusW_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_051_LaxusW2_ID takes nothing returns nothing
        call SpellData.createAlt(LaxusW2_ID, 2, 1, 1, 1, LaxusW2_DamageStrBase + LaxusGW2_DamageStrBonus2, 0.0, 0.0, 0.0, T_Rad(LaxusW2_DamageAoe) + T_CastAuto(LaxusW2_CastTime, LaxusW2_IsInvul) + T_Element(LaxusW2_Debuff) + T_Stun(LaxusW2_Stun), T_Bonus("Form", "|cffFF0000Red Lightning Mode|r") + T_Bonus("Red Dragon Core", "Full devastating double impact")).setSecondDamage(2, "Mag. Damage (Primary target):", 1, LaxusW2_DamageStrBase2 + LaxusGW2_DamageStrBonus2, 0.0, 0.0, 0.0).setDecor(T_Decor(LaxusW2_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_052_LaxusE_ID takes nothing returns nothing
        call SpellData.createAlt(LaxusE_ID, 2, 5, 1, 1, LaxusE_DamageStrBase + LaxusGE_DamageStrBonus2, LaxusE_DamageStrStep, LaxusE_Damage2StaticBase, LaxusE_Damage2StaticStep, T_Rad(LaxusE_DamageAoe) + T_CastAuto(LaxusE_CastTime, LaxusE_IsInvul) + T_Element(LaxusE_Debuff) + T_Slow(I2R(LaxusE_Slow), I2R(LaxusE_Duration)), T_Bonus("Form", "|cffFF0000Red Lightning Mode|r")).setDecor(T_Decor(LaxusE_DecorDamage)).setPreviewChannel()
    endfunction

    function WOS_UTB_Init_053_LaxusR_ID takes nothing returns nothing
        call SpellData.createAlt(LaxusR_ID, 2, 5, 2, 1, LaxusR_DamageStrBase + LaxusGR_DamageStrBonus + LaxusGR_DamageStrBonus2, LaxusR_DamageStrStep, LaxusR_Damage2StaticBase, LaxusR_Damage2StaticStep, T_RadExp(LaxusR_DamageAoe, LaxusR_DamageAoe2) + T_CastAuto(LaxusR_CastTime, LaxusR_IsInvul) + T_Element(3) + T_Stun(LaxusR_Stun), T_Bonus("Form", "|cffFF0000Red Lightning Mode|r") + T_Bonus("Splash Damage", FormatReal(LaxusR_SplashFactor * 100.0) + "% to secondary enemies") + T_Bonus("Electrified Target", "+" + FormatInt(LaxusR_DamageBonus) + "% Damage against targets with Electro debuff")).setDecor(T_DecorExp(LaxusR_DecorDamage, LaxusR_ExplosionDecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_054_LaxusF_ID takes nothing returns nothing
        call SpellData.createAlt(LaxusF_ID, 2, 1, 1, 1, LaxusF_DamageStrBase + LaxusGF_DamageStrBonus2, 0.0, 0.0, 0.0, T_CastAuto(LaxusF_CastTime, LaxusF_IsInvul) + T_Element(LaxusF_Debuff) + T_Stun(LaxusF_Stun) + T_Push(LaxusF_PushRange), T_Bonus("Form", "|cffFF0000Red Lightning Mode|r")).setDecor(T_Decor(LaxusF_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_055_Laxus_ID takes nothing returns nothing
        local HeroData form

        // --- РЕГИСТРАЦИЯ НАБОРОВ КНОПОК ПО ФОРМАМ ---
        set form = HeroData.create(Laxus_ID, 0, LaxusQ_ID, LaxusW_ID, LaxusE_ID, LaxusR_ID, LaxusT_ID, LaxusF_ID, LaxusG_ID, LaxusQ2_ID, LaxusW2_ID, 0)
    endfunction

    function WOS_UTB_Init_056_Laxus_ID takes nothing returns nothing
        local HeroData form
        set form = HeroData.create(Laxus_ID, 1, LaxusQ2_ID, LaxusW_ID, LaxusE_ID, LaxusR_ID, LaxusT_ID, LaxusF_ID, LaxusG_ID, LaxusW2_ID, 0, 0)
    endfunction

    function WOS_UTB_Init_057_Laxus_ID takes nothing returns nothing
        local HeroData form
        set form = HeroData.create(Laxus_ID, 2, LaxusQ2_ID, LaxusW_ID, LaxusE_ID, LaxusR_ID, LaxusT_ID, LaxusF_ID, LaxusG_ID, LaxusW2_ID, 0, 0)
    endfunction

    function WOS_UTB_Init_058_BrandishQ_ID takes nothing returns nothing
        
        // ===========================================================================
        // 4. Брандиш (Brandish_ID) -> Интеллект (3)
        // ===========================================================================
        // --- БАЗОВЫЕ СПОСОБНОСТИ ---
        call SpellData.create(BrandishQ_ID, 5, 1, 3, BrandishQ_DamageIntBase, BrandishQ_DamageIntStep, BrandishQ_Damage2StaticBase, BrandishQ_Damage2StaticStep, T_Rad(BrandishQ_DamageAoe) + T_Push(BrandishQ_PushRange) + T_CastAuto(BrandishQ_CastTime, BrandishQ_IsInvul) + T_Dur("Wave Travel", BrandishQ_Duration), "").setDecor(T_Decor(BrandishQ_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_059_BrandishW_ID takes nothing returns nothing
        call SpellData.create(BrandishW_ID, 5, 1, 3, BrandishW_DamageIntBase, BrandishW_DamageIntStep, BrandishW_Damage2StaticBase, BrandishW_Damage2StaticStep, T_Rad(BrandishW_DamageAoe) + T_PropS("Delay", "<L:" + FormatReal(BrandishW_DelayBase) + "/" + FormatReal(BrandishW_DelayBase-BrandishW_DelayStep) + "/" + FormatReal(BrandishW_DelayBase-BrandishW_DelayStep*2) + "/" + FormatReal(BrandishW_DelayBase-BrandishW_DelayStep*3) + "/" + FormatReal(BrandishW_DelayBase-BrandishW_DelayStep*4) + "> sec") + T_Root(BrandishW_RootDuration), "").setDecor(T_Decor(BrandishW_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_060_BrandishE_ID takes nothing returns nothing
        call SpellData.createUtility(BrandishE_ID, 5, T_PropS("Heal per sec", "Intelligence x " + FormatReal(BrandishE_HealIntBase)) + T_PropS("Duration", "<L:" + FormatReal(BrandishE_DurationBase) + "/" + FormatReal(BrandishE_DurationBase+BrandishE_DurationStep) + "/" + FormatReal(BrandishE_DurationBase+BrandishE_DurationStep*2) + "/" + FormatReal(BrandishE_DurationBase+BrandishE_DurationStep*3) + "/" + FormatReal(BrandishE_DurationBase+BrandishE_DurationStep*4) + "> sec") + T_PropS("Damage Reduction", FormatInt(BrandishE_DamageDecrease) + "%"), "").setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_061_BrandishR_ID takes nothing returns nothing
        call SpellData.createSimple(BrandishR_ID, 5, 1, 3, BrandishR_DamageIntBase, BrandishR_DamageIntStep, T_Rad(BrandishR_DamageAoe) + T_Dur("Delay", BrandishR_Delay) + T_Slow(BrandishR_Slow, BrandishR_SlowDuration), "").setDecor(T_Decor(BrandishR_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_062_BrandishT_ID takes nothing returns nothing
        call SpellData.createSimple(BrandishT_ID, 1, 1, 3, BrandishT_DamageIntBase, 0.0, T_Rad(BrandishT_DamageAoe) + T_CastAuto(BrandishT_CastTime, BrandishT_IsInvul) + T_PropS("Size Increase", "+" + FormatInt(BrandishT_ScaleIncrease) + "%"), T_Bonus("Lv. 35", "Moving triggers shockwaves dealing Intelligence x " + FormatReal(BrandishT_DamageIntBase2) + " damage")).setDecor(T_Decor(BrandishT_DecorDamage)).setPreviewChannel()
    endfunction

    function WOS_UTB_Init_063_BrandishF_ID takes nothing returns nothing
        call SpellData.createUtility(BrandishF_ID, 1, T_PropS("Ally Size", "+" + FormatInt(BrandishF_DamageOutputIncreaseScale) + "%") + T_PropS("Ally Damage", "+" + FormatInt(BrandishF_DamageOutputIncrease) + "%") + T_PropS("Enemy Size", "-" + FormatInt(BrandishF_DamageOutputDecreaseScale) + "%") + T_PropS("Enemy Damage", "-" + FormatInt(BrandishF_DamageOutputDecrease) + "%") + T_Dur("Duration", BrandishF_Time), "").setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_064_Brandish_ID takes nothing returns nothing
        local HeroData form
        // --- РЕГИСТРАЦИЯ НАБОРА СПОСОБНОСТЕЙ ГЕРОЯ ---
        set form = HeroData.create(Brandish_ID, 0, BrandishQ_ID, BrandishW_ID, BrandishE_ID, BrandishR_ID, BrandishT_ID, BrandishF_ID, 0, 0, 0, 0)
    endfunction

    function WOS_UTB_Init_065_PatriotQ_ID takes nothing returns nothing
        
        // ===========================================================================
        // 5. Патриот (Patriot_ID) -> Ловкость (2)
        // ===========================================================================
        // --- БАЗОВЫЕ СПОСОБНОСТИ (МАРШЕВАЯ СТОЙКА) ---
        call SpellData.create(PatriotQ_ID, 5, 1, 2, PatriotQ_DamageAgiBase, PatriotQ_DamageAgiStep, PatriotQ_Damage2StaticBase, PatriotQ_Damage2StaticStep, T_RadExp(PatriotQ_DamageAoe, PatriotQ_DamageAoe2) + T_PropS("Projectile Range", "<L:" + FormatInt(PatriotQ_RangeBase) + "/" + FormatInt(PatriotQ_RangeBase + PatriotQ_RangeStep) + "/" + FormatInt(PatriotQ_RangeBase + PatriotQ_RangeStep * 2) + "/" + FormatInt(PatriotQ_RangeBase + PatriotQ_RangeStep * 3) + "/" + FormatInt(PatriotQ_RangeBase + PatriotQ_RangeStep * 4) + ">") + T_CastAuto(PatriotQ_CastTime, PatriotQ_IsInvul) + T_Slow(PatriotQ_SlowPercent, PatriotQ_SlowDuration), T_Bonus("Ruination Stance (E)", "Empowers strike (+Agility x " + FormatReal(PatriotQ_RuinationAgiBonus) + ") and removes flight slow") + T_Bonus("Shield Combo", "Passing through W, R, or T detonates the zone early and Stuns enemies for " + FormatReal(PatriotQ_StunDuration) + " sec")).setDecor(T_DecorExp(PatriotQ_DecorDamage, PatriotQ_DecorExpDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_066_PatriotW_ID takes nothing returns nothing
        call SpellData.create(PatriotW_ID, 5, 2, 2, PatriotW_DamageAgiBase, PatriotW_DamageAgiStep, PatriotW_Damage2StaticBase, PatriotW_Damage2StaticStep, T_Rad(PatriotW_DamageAoe) + T_PropS("Heal", "Agility x " + FormatReal(PatriotW_HealAgiBase)) + T_PropS("Pulses", "<L:" + FormatInt(PatriotW_DurationBase) + "/" + FormatInt(PatriotW_DurationBase + PatriotW_DurationStep) + "/" + FormatInt(PatriotW_DurationBase + PatriotW_DurationStep * 2) + "/" + FormatInt(PatriotW_DurationBase + PatriotW_DurationStep * 3) + "/" + FormatInt(PatriotW_DurationBase + PatriotW_DurationStep * 4) + ">") + T_Dur("Pulse Interval", PatriotW_PulseInterval) + T_Dur("Activation Delay", PatriotW_CastTime), T_Bonus("Spear Detonation (Q)", "Throwing Q into the zone instantly detonates all remaining pulses")).setDecor(T_DecorExp(PatriotW_DecorDamage, PatriotW_DecorExpDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_067_PatriotE_ID takes nothing returns nothing
        call SpellData.createUtility(PatriotE_ID, 5, T_PropS("Q Cooldown Reduction", "<L:" + FormatReal(PatriotE_CDReductBase + PatriotE_CDReductStep * 0) + "/" + FormatReal(PatriotE_CDReductBase + PatriotE_CDReductStep * 1) + "/" + FormatReal(PatriotE_CDReductBase + PatriotE_CDReductStep * 2) + "/" + FormatReal(PatriotE_CDReductBase + PatriotE_CDReductStep * 3) + "/" + FormatReal(PatriotE_CDReductBase + PatriotE_CDReductStep * 4) + "> sec") + T_PropS("R Cooldown Reduction", FormatReal(PatriotE_CDReductR) + " sec (Lv. 35)"), T_Bonus("Stance Switch", "Toggles between Marching Stance (Defensive) and Ruination Stance (Offensive)|nSwaps F and T abilities") + T_Bonus("Perseverance (EE)", "Survives lethal damage for " + FormatReal(PatriotEE_Duration) + " sec with max offensive power")).setPreviewChannel()
    endfunction

    function WOS_UTB_Init_068_PatriotR_ID takes nothing returns nothing
        call SpellData.create(PatriotR_ID, 5, 1, 2, PatriotR_DamageAgiBase, PatriotR_DamageAgiStep, 0.0, 0.0, T_Rad(PatriotR_DamageAoe) + T_PropS("March Range", "<L:" + FormatInt(PatriotR_RangeBase) + "/" + FormatInt(PatriotR_RangeBase + PatriotR_RangeStep) + "/" + FormatInt(PatriotR_RangeBase + PatriotR_RangeStep * 2) + "/" + FormatInt(PatriotR_RangeBase + PatriotR_RangeStep * 3) + "/" + FormatInt(PatriotR_RangeBase + PatriotR_RangeStep * 4) + ">") + T_CastDurationAuto(PatriotR_CastTime, PatriotR_IsInvul, PatriotR_Duration, PatriotR_IsInvul), T_Bonus("Phalanx Wall", "Soldiers plant shields at destination for " + FormatReal(PatriotR_Duration) + " sec, dealing Agility x <L:" + FormatReal(PatriotR2_DamageAgiBase) + "/" + FormatReal(PatriotR2_DamageAgiBase + PatriotR2_DamageAgiStep) + "/" + FormatReal(PatriotR2_DamageAgiBase + PatriotR2_DamageAgiStep * 2) + "/" + FormatReal(PatriotR2_DamageAgiBase + PatriotR2_DamageAgiStep * 3) + "/" + FormatReal(PatriotR2_DamageAgiBase + PatriotR2_DamageAgiStep * 4) + "> damage (4 ticks)") + T_Bonus("Ruination Stance (E)", "March reverses direction: soldiers spawn at max range and pull enemies toward Patriot") + T_Bonus("Spear Trigger (Q)", "Hit with Q to instantly trigger the standing phase")).setDecor(T_Decor(PatriotR_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_069_PatriotT_ID takes nothing returns nothing
        call SpellData.createSimple(PatriotT_ID, 1, 1, 2, PatriotT_DamageAgiBase, 0.0, T_Rad(PatriotT_DamageAoe) + T_CastAuto(PatriotT_CastTime, PatriotT_IsInvul) + T_Dur("Duration", PatriotT_Duration) + T_Dur("Damage Interval", PatriotT_Interval) + T_PropS("Wall", "enemies inside are pulled back to " + FormatInt(PatriotT_DamageAoe - PatriotT_EdgeInset) + " from the center"), T_Bonus("Ruination Stance (E)", "Replaced by Catastrophic Javelin (T2)") + T_Bonus("Lv. 35 Vanguard", "Outer barrier impact deals bonus +" + FormatInt(PatriotT_AttackPct35) + "% Attack damage")).setDecor(T_Decor(PatriotT_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_070_PatriotF_ID takes nothing returns nothing
        call SpellData.createUtility(PatriotF_ID, 1, T_Rad(PatriotF_AoE) + T_Dur("Duration", PatriotF_Duration) + T_Push(PatriotF_Push) + T_PropS("Damage Resistance", FormatInt(PatriotF_Buff1_Resist) + "%"), T_Bonus("Shield March", "Marches forward guided by mouse, pushing enemies aside") + T_Bonus("Ruination Stance (E)", "Replaced by Offensive Advance (F2)") + T_Bonus("Lv. 25 Fortitude", "Continuously cleanses all negative debuffs") + T_Bonus("Lv. 35 Bulwark", "Grants +" + FormatInt(PatriotF_Buff2_Resist) + "% damage resistance to nearby allies")).setDecor(T_Decor(PatriotF_DecorDamage)).setPreviewChannel()
    endfunction

    function WOS_UTB_Init_071_PatriotG_ID takes nothing returns nothing
        call SpellData.createSimple(PatriotG_ID, 1, 2, 2, PatriotG_DamageAgiBase, 0.0, T_PropS("Marching CD", FormatReal(PatriotG_CD_Def) + " sec") + T_PropS("Ruination CD", FormatReal(PatriotG_CD_Atk) + " sec"), T_Bonus("Passive Strike", "Deals magical damage on attack with stance-dependent cooldown") + T_Bonus("Lv. 35 Mastery", "Q, R, T, and T2 trigger passive strike on enemy hit"))
    endfunction

    function WOS_UTB_Init_072_PatriotT2_ID takes nothing returns nothing

        // --- СПОСОБНОСТИ СТОЙКИ СОКРУШЕНИЯ (СВОИ ID В РЕДАКТОРЕ) ---
        call SpellData.createSimple(PatriotT2_ID, 1, 1, 2, PatriotT2_DamageAgiBase, 0.0, T_Rad(PatriotT2_DamageAoe) + T_CastDurationAuto(PatriotT2_CastTime, PatriotT2_IsInvul, PatriotT2_Duration, false), T_Bonus("Form", "|cff9933ffRuination Stance|r") + T_Bonus("Catastrophic Strike", "Aims up to " + FormatReal(PatriotT2_CastTime) + " sec before launching spear into orbit, crushing target location")).setDecor(T_Decor(PatriotT2_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_073_PatriotF2_ID takes nothing returns nothing
        call SpellData.createUtility(PatriotF2_ID, 1, T_Rad(PatriotF_AoE) + T_Dur("Duration", PatriotF_Duration) + T_Push(PatriotF_Push) + T_PropS("Damage Resistance", FormatInt(PatriotF_Buff1_Resist) + "%"), T_Bonus("Form", "|cff9933ffRuination Stance|r") + T_Bonus("Aggressive Advance", "Guides march toward cursor while maintaining high crowd control")).setDecor(T_Decor(PatriotF_DecorDamage))
    endfunction

    function WOS_UTB_Init_074_PatriotQ_ID takes nothing returns nothing

        // --- МОДИФИКАТОРЫ ДЛЯ ОБЩИХ СПОСОБНОСТЕЙ (ФОРМА 1) ---
        call SpellData.createAlt(PatriotQ_ID, 1, 5, 1, 2, PatriotQ_DamageAgiBase + PatriotQ_RuinationAgiBonus, PatriotQ_DamageAgiStep, PatriotQ_Damage2StaticBase, PatriotQ_Damage2StaticStep, T_RadExp(PatriotQ_DamageAoe, PatriotQ_DamageAoe2) + T_PropS("Projectile Range", "<L:" + FormatInt(PatriotQ_RangeBase) + "/" + FormatInt(PatriotQ_RangeBase + PatriotQ_RangeStep) + "/" + FormatInt(PatriotQ_RangeBase + PatriotQ_RangeStep * 2) + "/" + FormatInt(PatriotQ_RangeBase + PatriotQ_RangeStep * 3) + "/" + FormatInt(PatriotQ_RangeBase + PatriotQ_RangeStep * 4) + ">") + T_CastAuto(PatriotQ_CastTime, PatriotQ_IsInvul), T_Bonus("Form", "|cff9933ffRuination Stance|r") + T_Bonus("Mechanic", "Piercing throw deals enhanced damage without flight slow") + T_Bonus("Shield Combo", "Passing through W, R, or T detonates the zone early and Stuns enemies for " + FormatReal(PatriotQ_StunDuration) + " sec")).setDecor(T_DecorExp(PatriotQ_DecorDamage, PatriotQ_DecorExpDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_075_PatriotW_ID takes nothing returns nothing
        call SpellData.createAlt(PatriotW_ID, 1, 5, 2, 2, PatriotW_DamageAgiBase, PatriotW_DamageAgiStep, PatriotW_Damage2StaticBase, PatriotW_Damage2StaticStep, T_Rad(PatriotW_DamageAoe) + T_PropS("Heal", "Agility x " + FormatReal(PatriotW_HealAgiBase)) + T_PropS("Pulses", "<L:" + FormatInt(PatriotW_DurationBase) + "/" + FormatInt(PatriotW_DurationBase + PatriotW_DurationStep) + "/" + FormatInt(PatriotW_DurationBase + PatriotW_DurationStep * 2) + "/" + FormatInt(PatriotW_DurationBase + PatriotW_DurationStep * 3) + "/" + FormatInt(PatriotW_DurationBase + PatriotW_DurationStep * 4) + ">") + T_Dur("Pulse Interval", PatriotW_PulseInterval) + T_Dur("Activation Delay", PatriotW_CastTime), T_Bonus("Form", "|cff9933ffRuination Stance|r") + T_Bonus("Spear Detonation (Q)", "Throwing Q into the zone instantly detonates all remaining pulses")).setDecor(T_DecorExp(PatriotW_DecorDamage, PatriotW_DecorExpDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_076_PatriotR_ID takes nothing returns nothing
        call SpellData.createAlt(PatriotR_ID, 1, 5, 1, 2, PatriotR_DamageAgiBase, PatriotR_DamageAgiStep, 0.0, 0.0, T_Rad(PatriotR_DamageAoe) + T_PropS("March Range", "<L:" + FormatInt(PatriotR_RangeBase) + "/" + FormatInt(PatriotR_RangeBase + PatriotR_RangeStep) + "/" + FormatInt(PatriotR_RangeBase + PatriotR_RangeStep * 2) + "/" + FormatInt(PatriotR_RangeBase + PatriotR_RangeStep * 3) + "/" + FormatInt(PatriotR_RangeBase + PatriotR_RangeStep * 4) + ">") + T_CastDurationAuto(PatriotER_CastTime, PatriotR_IsInvul, PatriotR_Duration, PatriotR_IsInvul), T_Bonus("Form", "|cff9933ffRuination Stance|r") + T_Bonus("Reverse Pull", "Phalanx spawns at target location and marches inward, pulling enemies across full distance") + T_Bonus("Phalanx Wall", "Soldiers plant shields for " + FormatReal(PatriotR_Duration) + " sec, dealing Agility x <L:" + FormatReal(PatriotR2_DamageAgiBase) + "/" + FormatReal(PatriotR2_DamageAgiBase + PatriotR2_DamageAgiStep) + "/" + FormatReal(PatriotR2_DamageAgiBase + PatriotR2_DamageAgiStep * 2) + "/" + FormatReal(PatriotR2_DamageAgiBase + PatriotR2_DamageAgiStep * 3) + "/" + FormatReal(PatriotR2_DamageAgiBase + PatriotR2_DamageAgiStep * 4) + "> damage (4 ticks)")).setDecor(T_Decor(PatriotR_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_077_PatriotQ_ID takes nothing returns nothing

        // --- МОДИФИКАТОРЫ ДЛЯ ФОРМЫ 2 (LAST STAND / PERSEVERANCE) ---
        call SpellData.createAlt(PatriotQ_ID, 2, 5, 1, 2, PatriotQ_DamageAgiBase + PatriotQ_RuinationAgiBonus, PatriotQ_DamageAgiStep, PatriotQ_Damage2StaticBase, PatriotQ_Damage2StaticStep, T_RadExp(PatriotQ_DamageAoe, PatriotQ_DamageAoe2) + T_CastAuto(PatriotQ_CastTime, PatriotQ_IsInvul), T_Bonus("Form", "|cffFF0000Perseverance Stance|r") + T_Bonus("Last Stand", "Lethal surge active: Patriot fights for " + FormatReal(PatriotEE_Duration) + " sec before collapsing")).setDecor(T_DecorExp(PatriotQ_DecorDamage, PatriotQ_DecorExpDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_078_PatriotT2_ID takes nothing returns nothing
        call SpellData.createAlt(PatriotT2_ID, 2, 1, 1, 2, PatriotT2_DamageAgiBase, 0.0, 0.0, 0.0, T_Rad(PatriotT2_DamageAoe) + T_CastDurationAuto(PatriotT2_CastTime, PatriotT2_IsInvul, PatriotT2_Duration, false), T_Bonus("Form", "|cffFF0000Perseverance Stance|r") + T_Bonus("Catastrophic Strike", "Final devastating spear throw at target coordinate")).setDecor(T_Decor(PatriotT2_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_079_Patriot_ID takes nothing returns nothing
        local HeroData form

        // --- РЕГИСТРАЦИЯ НАБОРОВ СПОСОБНОСТЕЙ ГЕРОЯ ---
        set form = HeroData.create(Patriot_ID, 0, PatriotQ_ID, PatriotW_ID, PatriotE_ID, PatriotR_ID, PatriotT_ID, PatriotF_ID, PatriotG_ID, PatriotT2_ID, PatriotF2_ID, 0)
    endfunction

    function WOS_UTB_Init_080_Patriot_ID takes nothing returns nothing
        local HeroData form
        set form = HeroData.create(Patriot_ID, 1, PatriotQ_ID, PatriotW_ID, PatriotE_ID, PatriotR_ID, PatriotT2_ID, PatriotF2_ID, PatriotG_ID, 0, 0, 0)
    endfunction

    function WOS_UTB_Init_081_Patriot_ID takes nothing returns nothing
        local HeroData form
        set form = HeroData.create(Patriot_ID, 2, PatriotQ_ID, PatriotW_ID, PatriotE_ID, PatriotR_ID, PatriotT2_ID, PatriotF2_ID, PatriotG_ID, 0, 0, 0)
    endfunction

    function WOS_UTB_Init_082_KiritoQ_ID takes nothing returns nothing
        
        
        
        // ----------------------------------------------------------
        // 9. Кирито ('H023') -> Ловкость (2)
        // ----------------------------------------------------------
        call SpellData.create(KiritoQ_ID, 5, 1, 2, KiritoQ_DamageAgiBase, KiritoQ_DamageAgiStep, KiritoQ_Damage2StaticBase, KiritoQ_Damage2StaticStep, T_Rad(KiritoQ_DamageAoe) + T_Stun(KiritoQ_StunDuration), T_Bonus("R Mode", "Drags every enemy hit along the dash (otherwise carries only the first target)")).setPreviewChannel().setPreviewDirected().setDecor("25")
    endfunction

    function WOS_UTB_Init_083_KiritoW_ID takes nothing returns nothing
        call SpellData.create(KiritoW_ID, 5, 1, 2, KiritoW_DamageAgiBase, KiritoW_DamageAgiStep, KiritoW_Damage2StaticBase, KiritoW_Damage2StaticStep, T_Rad(KiritoW_DamageAoe) + T_Slow(KiritoW_Slow, KiritoW_SlowDuration), T_Bonus("R Mode", "+200 AoE, Agility x " + FormatReal(KiritoRW_AdditionalDamageAgi) + " Bonus Damage")).setPreviewChannel().setDecor("40").addMech(T_Invul(0.42))
    endfunction

    function WOS_UTB_Init_084_KiritoE_ID takes nothing returns nothing
        call SpellData.create(KiritoE_ID, 5, 1, 2, KiritoE_DamageAgiBase, KiritoE_DamageAgiStep, KiritoE_Damage2StaticBase, KiritoE_Damage2StaticStep, T_Rad(KiritoE_DamageAoe) + T_PropS("Clone Duration", FormatReal(KiritoE_Duration) + " / " + FormatReal(KiritoE_Duration + KiritoE_DurationStep) + " / " + FormatReal(KiritoE_Duration + KiritoE_DurationStep * 2) + " / " + FormatReal(KiritoE_Duration + KiritoE_DurationStep * 3) + " / " + FormatReal(KiritoE_Duration + KiritoE_DurationStep * 4) + " sec"), "Creates 4 shadow clones" + T_Bonus("Lv. 35", "Can dash to clones " + I2S(KiritoE_Teleports35) + " times per cast")).setPreviewChannel().setPreviewDirected().setDecor("25")
    endfunction

    function WOS_UTB_Init_085_KiritoR_ID takes nothing returns nothing
        
        call SpellData.createSimple(KiritoR_ID, 5, 1, 2, KiritoR_DamageAgiBase * KiritoR_QuickHitDamageFactor, KiritoR_DamageAgiStep * KiritoR_QuickHitDamageFactor, "Duration: <L:" + FormatReal(KiritoR_DurationBase) + "/" + FormatReal(KiritoR_DurationBase + KiritoR_DurationStep) + "/" + FormatReal(KiritoR_DurationBase + KiritoR_DurationStep * 2) + "/" + FormatReal(KiritoR_DurationBase + KiritoR_DurationStep * 3) + "/" + FormatReal(KiritoR_DurationBase + KiritoR_DurationStep * 4) + "> sec|n" + T_Rad(KiritoR_DamageAoe) + "|nEach attack: instant strike + poke " + FormatReal(KiritoR_PokeAgi) + "x Agi, blinks to the target (CD " + FormatReal(KiritoR_BlinkCD) + " sec). Each quick hit stuns " + FormatReal(KiritoR_StunDuration) + " sec." + T_PropS("Attack Speed", "+" + I2S(KiritoR_ASPerStack) + "% per R hit, up to +" + I2S(KiritoR_ASStacks * KiritoR_ASPerStack) + "%")+ T_PropS("After Combo", "Up to " + FormatReal(KiritoR_PostComboDuration) + " sec of R mode remain"), T_Bonus("Final Strike (" + I2S(KiritoR_QuickAttacks + 1) + "th, invulnerable)", "Agility x <L:" + FormatReal(KiritoR_Damage2AgiBase) + "/" + FormatReal(KiritoR_Damage2AgiBase + KiritoR_Damage2AgiStep) + "/" + FormatReal(KiritoR_Damage2AgiBase + KiritoR_Damage2AgiStep * 2) + "/" + FormatReal(KiritoR_Damage2AgiBase + KiritoR_Damage2AgiStep * 3) + "/" + FormatReal(KiritoR_Damage2AgiBase + KiritoR_Damage2AgiStep * 4) + "> Dmg")).setPreviewChannel().setDecor("20")
    endfunction

    function WOS_UTB_Init_086_KiritoT_ID takes nothing returns nothing
        
        call SpellData.createSimple(KiritoT_ID, 1, 1, 2, KiritoT_DamageAgiBase, 0.0, T_Rad(KiritoT_DamageAoe) + "Blocks " + FormatReal(KiritoT_BlockHpRegenAmount) + "% HP Regen for " + FormatReal(KiritoT_BlockHpRegenTime) + " sec", "").setPreviewChannel().setPreviewDirected().addMech(T_PropS("Iframe", "1.8 sec (Kirito and the target)"))
    endfunction

    function WOS_UTB_Init_087_KiritoF_ID takes nothing returns nothing
        call SpellData.createUtility(KiritoF_ID, 1, "Swaps positions with target", "").setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_088_KiritoG_ID takes nothing returns nothing
        call SpellData.createUtility(KiritoG_ID, 1, "Passive|nHeal: Agility x " + FormatReal(KiritoG_Heal) + " every " + FormatReal(KiritoG_Time) + " sec", T_Bonus("Hero Lv. 35", "Each cast of Kirito's own ability brings the next heal " + FormatReal(KiritoG_CastReduce35) + " sec closer. The R2 follow-up brings it " + FormatReal(KiritoG_R2CastReduce35) + " sec closer."))
    endfunction

    function WOS_UTB_Init_089_KiritoE2_ID takes nothing returns nothing
        
        call SpellData.createUtility(KiritoE2_ID, 1, "Teleports to a shadow clone", "").setPreviewChannel().setDecor("25").addMech(T_PropS("Iframe", "during the dash"))
    endfunction

    function WOS_UTB_Init_090_KiritoR2_ID takes nothing returns nothing
        call SpellData.createSimple(KiritoR2_ID, 5, 1, 4, 1.0, 0.0, "Final Strike of Starburst Stream", "").setPreviewChannel().setPreviewDirected().setDecor("25").addMech(T_Invul(0.8))
    endfunction

    function WOS_UTB_Init_091_KiritoR_AS takes nothing returns nothing
        call SpellData.createUtility(KiritoR_AS, 1, "Attack Speed buff from R", "")
    endfunction

    function WOS_UTB_Init_092_KiritoT2_ID takes nothing returns nothing
        call SpellData.createSimple(KiritoT2_ID, 1, 1, 2, KiritoT2_DamageAgiBase, 0.0, T_Rad(800) + T_Stun(KiritoT2_Stun), "").setPreviewChannel().setPreviewDirected().setDecor("50").addMech(T_Invul(1.02))
    endfunction

    function WOS_UTB_Init_093_KiritoG2_ID takes nothing returns nothing
        call SpellData.createUtility(KiritoG2_ID, 1, "Toggle: Teleport to Closest/Farthest clone", "").setPreviewChannel()
    endfunction

    function WOS_UTB_Init_094_Kirito_ID takes nothing returns nothing
        local HeroData form

        set form = HeroData.create(Kirito_ID, 0, KiritoQ_ID, KiritoW_ID, KiritoE_ID, KiritoR_ID, KiritoT_ID, KiritoF_ID, KiritoG_ID, KiritoE2_ID, KiritoR2_ID, KiritoR_AS)
        call form.addExtra(KiritoT2_ID, KiritoG2_ID, 0, 0, 0, 0, 0, 0, 0, 0)
    endfunction

    function WOS_UTB_Init_095_AlucardQ_ID takes nothing returns nothing
        
        // ===================================
        // 10. Алукард (Alucard_ID) -> Ловкость (2)
        // ===================================
        call SpellData.create(AlucardQ_ID, 5, 1, 2, AlucardQ_DamageAgiBase, AlucardQ_DamageAgiStep, AlucardQ_Damage2StaticBase, AlucardQ_Damage2StaticStep, T_Rad(AlucardQ_DamageAoe), T_Bonus("Ability Lv. 5", "Unlocks Q2") + T_Bonus("Passive", "+" + FormatReal(AlucardQ_RangePerHeroLevel) + " range for each hero level")).setPreviewChannel().setPreviewDirected().setDecor("25 / 50")
    endfunction

    function WOS_UTB_Init_096_AlucardW_ID takes nothing returns nothing
        call SpellData.create(AlucardW_ID, 5, 1, 2, AlucardW_DamageAgiBase, AlucardW_DamageAgiStep, AlucardW_Damage2StaticBase, AlucardW_Damage2StaticStep, "Heal: Agility x <L:" + FormatReal(AlucardW_SelfHealAgiBase) + "/" + FormatReal(AlucardW_SelfHealAgiBase+AlucardW_SelfHealAgiStep) + "/" + FormatReal(AlucardW_SelfHealAgiBase+AlucardW_SelfHealAgiStep*2) + "/" + FormatReal(AlucardW_SelfHealAgiBase+AlucardW_SelfHealAgiStep*3) + "/" + FormatReal(AlucardW_SelfHealAgiBase+AlucardW_SelfHealAgiStep*4) + ">", T_Bonus("Hero Lv. 35", "Heal +" + FormatReal(AlucardW_SelfHealAgi35) + "x Agility.")).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_097_AlucardE_ID takes nothing returns nothing
        call SpellData.create(AlucardE_ID, 5, 1, 2, AlucardE_DamageAgiBase, AlucardE_DamageAgiStep, AlucardE_DamageStatic + HeroE_StaticDamage, 0.0, T_Rad(AlucardE_DamageAoe) + T_Slow(AlucardE_Slow, AlucardE_Duration), "").setPreviewChannel().setPreviewDirected().setDecor("25 / 100")
    endfunction

    function WOS_UTB_Init_098_AlucardR_ID takes nothing returns nothing
        call SpellData.createUtility(AlucardR_ID, 5, "Duration: <L:" + FormatReal(AlucardR_DurationBase) + "/" + FormatReal(AlucardR_DurationBase+AlucardR_DurationStep) + "/" + FormatReal(AlucardR_DurationBase+AlucardR_DurationStep*2) + "/" + FormatReal(AlucardR_DurationBase+AlucardR_DurationStep*3) + "/" + FormatReal(AlucardR_DurationBase+AlucardR_DurationStep*4) + "> sec|nEnhances Q, W, E abilities", "").setPreviewChannel().setDecor("10")
    endfunction

    function WOS_UTB_Init_099_AlucardT_ID takes nothing returns nothing
        call SpellData.createUtility(AlucardT_ID, 1, T_Dur("Duration", AlucardT_Duration) + "Damage Amp to target: " + FormatReal(AlucardT_AdditionalDamageToTarget) + "%|nDamage Resistance: 75%|nLifesteal: " + FormatReal(AlucardT_Heal) + "%|nAlucard Q/W/E hitting marked target: -" + FormatReal(AlucardT_CDReduce) + "% remaining CD (once per cast)", "").setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_100_AlucardF_ID takes nothing returns nothing
        call SpellData.createUtility(AlucardF_ID, 1, "Passive|nFacing target within " + I2S(R2I(AlucardF_MSBonusAngleCap)) + " deg grants MS|nGrants vision (" + I2S(R2I(AlucardF_VisionAoe)) + " AoE) for " + FormatReal(AlucardF_VisionTime) + " sec|n" + T_Dur("Vision CD", AlucardF_Cooldown), "")
    endfunction

    function WOS_UTB_Init_101_AlucardG_ID takes nothing returns nothing
        call SpellData.createUtility(AlucardG_ID, 1, "Passive|n< " + I2S(R2I(AlucardG_HpCond1)) + "% HP: Immune to Slow|n< " + I2S(R2I(AlucardG_HpCond2)) + "% HP: Immune to Attacks|n< " + I2S(R2I(AlucardG_HpCond3)) + "% HP: Immune to Debuffs", "")
    endfunction

    function WOS_UTB_Init_102_AlucardQ_ID takes nothing returns nothing
        
        call SpellData.createAlt(AlucardQ_ID, 1, 5, 1, 2, AlucardQ_DamageAgiBase, AlucardQ_DamageAgiStep, AlucardQ_Damage2StaticBase, AlucardQ_Damage2StaticStep, T_Rad(AlucardRQ_DamageAoe) + "Below " + I2S(R2I(AlucardRQ_HpToAddDamageCondition)) + "% HP: +" + FormatReal(AlucardRQ_AddDamageFromMissedHp) + "% Missing HP Dmg", T_Bonus("Form", "|cffFF0000Release State|r")).setPreviewChannel().setPreviewDirected().setDecor("25 / 50")
    endfunction

    function WOS_UTB_Init_103_AlucardE_ID takes nothing returns nothing
        call SpellData.createAlt(AlucardE_ID, 1, 5, 1, 2, AlucardE_DamageAgiBase + AlucardRE_DamageAgiIncrease, AlucardE_DamageAgiStep, AlucardE_DamageStatic + HeroE_StaticDamage, 0.0, T_Rad(AlucardE_DamageAoe) + T_Slow(AlucardE_Slow, AlucardE_Duration) + "Continuous Knockback", T_Bonus("Form", "|cffFF0000Release State|r")).setPreviewChannel().setPreviewDirected().setDecor("25 / 100")
    endfunction

    function WOS_UTB_Init_104_AlucardQ2_ID takes nothing returns nothing
        
        call SpellData.create(AlucardQ2_ID, 5, 1, 2, AlucardQ2_DamageAgiBase, AlucardQ2_DamageAgiStep, AlucardQ2_Damage2StaticBase, AlucardQ2_Damage2StaticStep, T_Stun(AlucardQ2_StunTime) + T_Dur("Cast window", AlucardQ_TimeBeforeQ2Expire), "").setPreviewChannel().setDecor("25")
    endfunction

    function WOS_UTB_Init_105_AlucardW2_ID takes nothing returns nothing
        call SpellData.createSimple(AlucardW2_ID, 5, 1, 2, AlucardRW_DamageAgiBase, AlucardRW_DamageAgiStep, T_Rad(AlucardRW_DamageAoe) + T_Dur("Duration", AlucardRW_Duration + 0.33) + "Speed: " + I2S(R2I(AlucardRW_Speed)) + "|nHP Cost: " + FormatReal(AlucardRW_HpCost) + "% Current HP", "").setPreviewChannel().setDecor("20").addMech(T_Invul(AlucardRW_Duration + 0.33))
    endfunction

    function WOS_UTB_Init_106_AlucardT2_ID takes nothing returns nothing
        call SpellData.createSimple(AlucardT2_ID, 1, 1, 2, AlucardT2_DamageAgiBase, 0.0, T_Rad(AlucardT2_DamageAoe) + T_Cast(0.25) + "(Expands by " + I2S(R2I(AlucardT2_DamageAoeStep)) + " x4)|nHP Cost: " + FormatReal(AlucardT2_HpCost) + "% Current HP|nLesser Approval: " + FormatReal(AlucardT_Duration / 2) + " sec, +" + FormatReal(AlucardT_AdditionalDamageToTarget * (AlucardT2_PercentageCrumwell / 100)) + "% Dmg Amp, " + FormatReal(AlucardT2_Heal) + "% Lifesteal", "").setPreviewChannel().setDecor("100")
    endfunction

    function WOS_UTB_Init_107_Alucard_ID takes nothing returns nothing
        local HeroData form
        
        set form = HeroData.create(Alucard_ID, 0, AlucardQ_ID, AlucardW_ID, AlucardE_ID, AlucardR_ID, AlucardT_ID, AlucardF_ID, AlucardG_ID, AlucardQ2_ID, AlucardW2_ID, AlucardT2_ID)
    endfunction

    function WOS_UTB_Init_108_Alucard_ID takes nothing returns nothing
        local HeroData form
        set form = HeroData.create(Alucard_ID, 1, AlucardQ_ID, AlucardW_ID, AlucardE_ID, AlucardR_ID, AlucardT_ID, AlucardF_ID, AlucardG_ID, AlucardQ2_ID, AlucardW2_ID, AlucardT2_ID)
    endfunction

    function WOS_UTB_Init_109_StarrkQ_ID takes nothing returns nothing
        
        // ===================================
        // 11. Старрк (Starrk_ID) -> Ловкость (2)
        // ===================================
        call SpellData.create(StarrkQ_ID, 5, 2, 2, StarrkQ_DamageAgiBase, StarrkQ_DamageAgiStep, StarrkQ_Damage2StaticBase, StarrkQ_Damage2StaticStep, T_Rad(StarrkQ_DamageAoe) + T_Cast(StarrkQ_CastTime), "") .setPreviewChannel().setPreviewDirected().setDecor("20 / 50 / 100")
    endfunction

    function WOS_UTB_Init_110_StarrkW_ID takes nothing returns nothing
        call SpellData.create(StarrkW_ID, 5, 1, 2, StarrkW_DamageAgiBase, StarrkW_DamageAgiStep, StarrkW_Damage2StaticBase, StarrkW_Damage2StaticStep, T_Rad(StarrkW_DamageAoe) + T_Stun(StarrkW_StunDuration), "").setPreviewChannel().setPreviewDirected().setDecor("20 / 25 / 50")
    endfunction

    function WOS_UTB_Init_111_StarrkE_ID takes nothing returns nothing
        call SpellData.createUtility(StarrkE_ID, 5, "Duration: <L:" + FormatReal(StarrkE_DurationBase) + "/" + FormatReal(StarrkE_DurationBase+StarrkE_DurationStep) + "/" + FormatReal(StarrkE_DurationBase+StarrkE_DurationStep*2) + "/" + FormatReal(StarrkE_DurationBase+StarrkE_DurationStep*3) + "/" + FormatReal(StarrkE_DurationBase+StarrkE_DurationStep*4) + "> sec|nBonus MS: " + I2S(StarrkE_MS) + "%|nAttack Range: " + I2S(R2I(StarrkE_AttackRange)), T_Bonus("Lv. 35", "Reduces R Cooldown by " + I2S(R2I(StarrkE_ReduceR_CD)) + " sec"))        .setPreviewChannel().setDecor("20")
    endfunction

    function WOS_UTB_Init_112_StarrkR_ID takes nothing returns nothing
        call SpellData.createSimple(StarrkR_ID, 5, 2, 2, StarrkR_DamageAgiBase, StarrkR_DamageAgiStep, T_Rad(StarrkR_DamageAoe), "").setPreviewChannel().setPreviewDirected().setDecor("50")
    endfunction

    function WOS_UTB_Init_113_StarrkT_ID takes nothing returns nothing
        call SpellData.createSimple(StarrkT_ID, 1, 2, 2, StarrkT_DamageAgiBase, 0.0, T_Dur("Duration", StarrkT_Duration) + T_Prop("Search Radius", StarrkT_SearchAoe), "Summons wolves that hunt down enemies").setPreviewChannel().addMech(T_Invul(0.5))
    endfunction

    function WOS_UTB_Init_114_StarrkF_ID takes nothing returns nothing
        call SpellData.createUtility(StarrkF_ID, 1, "Ends Wolf State early", "").setPreviewChannel()
    endfunction

    function WOS_UTB_Init_115_StarrkG_ID takes nothing returns nothing
        call SpellData.createUtility(StarrkG_ID, 1, "Passive (Unlocks at Lv. 12)|nCondition: No allies within " + I2S(R2I(StarkG_Aoe12)) + "/" + I2S(R2I(StarkG_Aoe25)) + "/" + I2S(R2I(StarkG_Aoe35)) + " range|nOn Cast (3+ sec CD):|n- Restores 1.00/1.20/1.40% Max HP & MP|n- Grants +4 Agi, +2 Str/Int for " + I2S(R2I(StarkG_TimeStatAdd)) + " sec|n- Max Stacks: 3/5/7", "").setPreviewChannel()
    endfunction

    function WOS_UTB_Init_116_StarrkQ_ID takes nothing returns nothing

        call SpellData.createAlt(StarrkQ_ID, 1, 5, 2, 2, StarrkQ_DamageAgiBase + StarrkQ_DamageMorphIntImprove, StarrkQ_DamageAgiStep, StarrkQ_Damage2StaticBase, StarrkQ_Damage2StaticStep, T_Rad(StarrkQ_DamageAoe * StarrkEQ_AoeMultiplier) + T_Cast(StarrkEQ_CastTime) + T_Push(StarrkEQ_PushDistance), T_Bonus("Form", "|cffFF0000Release State|r")).setPreviewChannel().setPreviewDirected().setDecor("20 / 50 / 100")
    endfunction

    function WOS_UTB_Init_117_StarrkW_ID takes nothing returns nothing
        call SpellData.createAlt(StarrkW_ID, 1, 5, 1, 2, StarrkW_DamageAgiBase + StarrkEW_DamageMorphIntImprove, StarrkW_DamageAgiStep, StarrkW_Damage2StaticBase, StarrkW_Damage2StaticStep, T_Rad(StarrkEW_DamageAoe) + T_Prop("Strikes", StarrkEW_AttackCount), T_Bonus("Form", "|cffFF0000Release State|r")).setPreviewChannel().setPreviewDirected().setDecor("20 / 25 / 50")
    endfunction

    function WOS_UTB_Init_118_StarrkQ_ID takes nothing returns nothing
        
        call SpellData.createAlt(StarrkQ_ID, 2, 5, 2, 2, StarrkQ_DamageAgiBase + StarrkQ_DamageMorphIntImprove + StarrkQ_DamageTIntImprove, StarrkQ_DamageAgiStep, StarrkQ_Damage2StaticBase, StarrkQ_Damage2StaticStep, T_Rad(StarrkTQ_Aoe) + T_Cast(StarrkTQ_CastTime) + "Consumes up to 2 nearby wolves on cast.", T_Bonus("Form", "|cffFF0000Wolf State|r")).setPreviewChannel().setPreviewDirected().setDecor("20 / 50 / 100")
    endfunction

    function WOS_UTB_Init_119_StarrkW_ID takes nothing returns nothing
        call SpellData.createAlt(StarrkW_ID, 2, 5, 1, 2, StarrkW_DamageAgiBase + StarrkEW_DamageMorphIntImprove + StarrkTW_DamageImprove, StarrkW_DamageAgiStep, StarrkW_Damage2StaticBase, StarrkW_Damage2StaticStep, T_Rad(StarrkEW_DamageAoe), T_Bonus("Form", "|cffFF0000Wolf State|r")).setPreviewChannel().setPreviewDirected().setDecor("20 / 25 / 50")
    endfunction

    function WOS_UTB_Init_120_StarrkE2_ID takes nothing returns nothing
        
        call SpellData.createUtility(StarrkE2_ID, 5, "Dash Distance: <L:" + I2S(R2I(StarrkE2_RangeBase)) + "/" + I2S(R2I(StarrkE2_RangeBase+StarrkE2_RangeStep)) + "/" + I2S(R2I(StarrkE2_RangeBase+StarrkE2_RangeStep*2)) + "/" + I2S(R2I(StarrkE2_RangeBase+StarrkE2_RangeStep*3)) + "/" + I2S(R2I(StarrkE2_RangeBase+StarrkE2_RangeStep*3)) + ">", T_Bonus("Form", "|cffFF0000Release State|r")).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_121_StarrkR2_ID takes nothing returns nothing
        call SpellData.createSimple(StarrkR2_ID, 5, 2, 2, StarrkR2_DamageAgiBase, StarrkR2_DamageAgiStep, T_Rad(StarrkR2_DamageAoe) + T_Cast(StarrkR2_CastTime) + T_Dur("Duration", 3.0) + T_Slow(StarrkR2_Slow, StarrkR2_SlowDuration), "").setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_122_StarrkT2_ID takes nothing returns nothing
        call SpellData.createSimple(StarrkT2_ID, 1, 2, 2, StarrkT_DamageAgiBase2, 0.0, T_Rad(StarrkT_DamageAoe) + "Damage is multiplied by the number of active wolves (Max 10)", T_Bonus("Form", "|cffFF0000Wolf State|r")).setPreviewChannel().setPreviewDirected().setDecor("100")
    endfunction

    function WOS_UTB_Init_123_StarrkR3_ID takes nothing returns nothing
        call SpellData.createSimple(StarrkR3_ID, 1, 2, 2, StarrkTR_DamageAgiBase, 0.0, T_Rad(StarrkT_DamageAoe) + T_Invul(1.6) + "Damage is multiplied by the number of active wolves (Max 10)", T_Bonus("Form", "|cffFF0000Wolf State|r")).setPreviewChannel().setDecor("50")
    endfunction

    function WOS_UTB_Init_124_Starrk_ID takes nothing returns nothing
        local HeroData form
        
        set form = HeroData.create(Starrk_ID, 0, StarrkQ_ID, StarrkW_ID, StarrkE_ID, StarrkR_ID, StarrkT_ID, StarrkF_ID, StarrkG_ID, StarrkE2_ID, StarrkR2_ID, StarrkT2_ID)
        call form.addExtra(StarrkR3_ID, 0, 0, 0, 0, 0, 0, 0, 0, 0)
    endfunction

    function WOS_UTB_Init_125_Starrk_ID takes nothing returns nothing
        local HeroData form
        
        set form = HeroData.create(Starrk_ID, 1, StarrkQ_ID, StarrkW_ID, StarrkE_ID, StarrkR_ID, StarrkT_ID, StarrkF_ID, StarrkG_ID, StarrkE2_ID, StarrkR2_ID, StarrkT2_ID)
        call form.addExtra(StarrkR3_ID, 0, 0, 0, 0, 0, 0, 0, 0, 0)
    endfunction

    function WOS_UTB_Init_126_Starrk_ID takes nothing returns nothing
        local HeroData form

        set form = HeroData.create(Starrk_ID, 2, StarrkQ_ID, StarrkW_ID, StarrkE_ID, StarrkR_ID, StarrkT_ID, StarrkF_ID, StarrkG_ID, StarrkE2_ID, StarrkR2_ID, StarrkT2_ID)
        call form.addExtra(StarrkR3_ID, 0, 0, 0, 0, 0, 0, 0, 0, 0)
    endfunction

    function WOS_UTB_Init_127_TakeshiQ_ID takes nothing returns nothing
        
        // ===================================
        // 12. Такеши Ямамото (Takeshi_ID) -> Ловкость (2)
        // ===================================
        call SpellData.create(TakeshiQ_ID, 5, 1, 2, TakeshiQ_DamageAgiBase, TakeshiQ_DamageAgiStep, TakeshiQ_Damage2StaticBase, TakeshiQ_Damage2StaticStep, T_Rad(TakeshiQ_DamageAoe), T_Bonus("State", "|cffFF3333Offensive State|r")).setPreviewChannel().setPreviewDirected().setDecor("25")
    endfunction

    function WOS_UTB_Init_128_TakeshiW_ID takes nothing returns nothing
        call SpellData.create(TakeshiW_ID, 5, 1, 2, TakeshiW_DamageAgiBase, TakeshiW_DamageAgiStep, TakeshiW_Damage2StaticBase, TakeshiW_Damage2StaticStep, T_Rad(TakeshiW_DamageAoe) + T_Push(TakeshiW_PushRange) + T_Stun(TakeshiW_Stun), T_Bonus("State", "|cffFF3333Offensive State|r")).setPreviewChannel().setPreviewDirected().setDecor("40")
    endfunction

    function WOS_UTB_Init_129_TakeshiE_ID takes nothing returns nothing
        call SpellData.create(TakeshiE_ID, 5, 1, 2, TakeshiE_DamageAgiBase, TakeshiE_DamageAgiStep, HeroE_StaticDamage, 0.0, T_Rad(TakeshiE_DamageAoe), T_Bonus("State", "|cffFF3333Offensive State|r")).setPreviewChannel().setPreviewDirected().setDecor("40").addMech(T_PropS("Iframe", "during the dash"))
    endfunction

    function WOS_UTB_Init_130_TakeshiR_ID takes nothing returns nothing
        call SpellData.createSimple(TakeshiR_ID, 5, 2, 2, TakeshiR_DamageAgiBase, TakeshiR_DamageAgiStep, T_Rad(TakeshiR_DamageAoe) + T_Stun(TakeshiR_Stun), T_Bonus("State", "|cffFF3333Offensive State|r")).setPreviewChannel().setPreviewDirected().setDecor("100").addMech(T_PropS("Iframe", "during the dash (up to 2.2 sec)"))
    endfunction

    function WOS_UTB_Init_131_TakeshiT_ID takes nothing returns nothing
        call SpellData.createUtility(TakeshiT_ID, 1, T_Rad(TakeshiT_DamageAoe) + T_Dur("Duration", TakeshiT_Duration) + T_Slow(TakeshiT_Slow, TakeshiT_SlowDuration), "Reduces all CDs by " + FormatReal(TakeshiT_ReduceCD) + " sec per second|nAdds Agility x" + FormatReal(TakeshiT_AddDmg) + " to abilities").setPreviewChannel().setPreviewDirected().setDecor("100").addMech(T_PropS("Iframe", "during the strikes"))
    endfunction

    function WOS_UTB_Init_132_TakeshiF_ID takes nothing returns nothing
        call SpellData.createUtility(TakeshiF_ID, 1, "Switches between Offensive and Defensive styles", "")
    endfunction

    function WOS_UTB_Init_133_TakeshiG_ID takes nothing returns nothing
        call SpellData.createUtility(TakeshiG_ID, 1, "Passive|nDealing " + I2S(R2I(TakeshiG_TakenDamageToEnter)) + " damage to enemy heroes (after resistances) unlocks Vongola Primo Form|nIn the form: +" + FormatReal(TakeshiG_Resist) + "% Physical and Magic Resistance, all CDs reduced by " + FormatReal(TakeshiG_ReduceCD) + " sec on entering|nWith a full gauge, every enemy hero hit by his abilities adds " + FormatReal(TakeshiG_ExtendPerCast) + " sec to the form (up to +" + I2S(R2I(TakeshiG_ExtendMax)) + " sec)", "").setPreviewChannel().setDecor("50").addMech(T_PropS("Iframe", "during the transformation"))
    endfunction

    function WOS_UTB_Init_134_TakeshiQ2_ID takes nothing returns nothing
        
        call SpellData.createUtility(TakeshiQ2_ID, 5, T_Rad(TakeshiQ2_Aoe) + T_Push(TakeshiQ2_PushDistance) + T_Stun(TakeshiQ2_Stun), "Lv. 12: Unlocks Utsushi Ame (Q3)|n" + T_Bonus("State", "|cff00FFFFDefensive State|r")).setPreviewChannel().setDecor("30")
    endfunction

    function WOS_UTB_Init_135_TakeshiQ3_ID takes nothing returns nothing
        call SpellData.createSimple(TakeshiQ3_ID, 1, 1, 2, TakeshiQ3_DamageAgiBase, 0.0, T_Stun(TakeshiQ3_Stun), T_Bonus("State", "|cff00FFFFDefensive State|r")).setPreviewChannel().addMech(T_Invul(0.9))
    endfunction

    function WOS_UTB_Init_136_TakeshiW2_ID takes nothing returns nothing
        call SpellData.create(TakeshiW2_ID, 5, 1, 2, TakeshiW2_DamageAgiBase, TakeshiW2_DamageAgiStep, TakeshiW2_Damage2StaticBase, TakeshiW2_Damage2StaticStep, "", T_Bonus("State", "|cff00FFFFDefensive State|r")).setPreviewChannel()
    endfunction

    function WOS_UTB_Init_137_TakeshiE2_ID takes nothing returns nothing
        call SpellData.createUtility(TakeshiE2_ID, 5, T_Dur("Blink duration", TakeshiE2_Duration), T_Bonus("State", "|cff00FFFFDefensive State|r")).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_138_TakeshiR2_ID takes nothing returns nothing
        call SpellData.createUtility(TakeshiR2_ID, 5, "Duration: <L:" + FormatReal(TakeshiR2_DurationBase) + "/" + FormatReal(TakeshiR2_DurationBase+TakeshiR2_DurationStep) + "/" + FormatReal(TakeshiR2_DurationBase+TakeshiR2_DurationStep*2) + "/" + FormatReal(TakeshiR2_DurationBase+TakeshiR2_DurationStep*3) + "/" + FormatReal(TakeshiR2_DurationBase+TakeshiR2_DurationStep*4) + "> sec", T_Bonus("State", "|cff00FFFFDefensive State|r")).setPreviewChannel().setDecor("20")
    endfunction

    function WOS_UTB_Init_139_TakeshiG2_ID takes nothing returns nothing
        
        call SpellData.createUtility(TakeshiG2_ID, 1, T_Dur("Duration", TakeshiG_Duration) + "Physical and Magic Resistance: +" + FormatReal(TakeshiG_Resist) + "%|nReduces all CDs by " + FormatReal(TakeshiG_ReduceCD) + " sec|nUnlocks ultimate abilities", "")
    endfunction

    function WOS_UTB_Init_140_TakeshiGQ_ID takes nothing returns nothing
        call SpellData.createSimple(TakeshiGQ_ID, 1, 1, 2, TakeshiGQ_DamageAgiBase, 0.0, T_Rad(TakeshiGQ_DamageAoe) + T_Stun(TakeshiGQ_Stun), T_Bonus("Form", "|cffFF6600Primo Form|r")).setPreviewChannel().setPreviewDirected().setDecor("25")
    endfunction

    function WOS_UTB_Init_141_TakeshiGW_ID takes nothing returns nothing
        call SpellData.createSimple(TakeshiGW_ID, 1, 1, 2, TakeshiGW_DamageAgiBase, 0.0, T_Rad(TakeshiGW_DamageAoe) + T_Dur("Summon Duration", TakeshiGW_Time), T_Bonus("Form", "|cffFF6600Primo Form|r")).setPreviewChannel().setPreviewDirected().setDecor("50")
    endfunction

    function WOS_UTB_Init_142_TakeshiGE_ID takes nothing returns nothing
        call SpellData.createSimple(TakeshiGE_ID, 1, 2, 2, TakeshiGE_DamageAgiBase, 0.0, T_Rad(TakeshiGE_DamageAoe), T_Bonus("Form", "|cffFF6600Primo Form|r")).setPreviewChannel().setDecor("50").addMech(T_Invul(0.99))
    endfunction

    function WOS_UTB_Init_143_TakeshiGR_ID takes nothing returns nothing
        call SpellData.createSimple(TakeshiGR_ID, 1, 2, 2, TakeshiGR_DamageAgiBase, 0.0, T_Rad(TakeshiGR_DamageAoe) + T_Stun(TakeshiGR_Stun), T_Bonus("Form", "|cffFF6600Primo Form|r")).setPreviewChannel().setDecor("100").addMech(T_PropS("Iframe", "up to 3 sec"))
    endfunction

    function WOS_UTB_Init_144_TakeshiGF_ID takes nothing returns nothing
        call SpellData.createSimple(TakeshiGF_ID, 1, 1, 2, TakeshiGF_DamageAgiBase, 0.0, T_Root(TakeshiGF_Root), T_Bonus("Form", "|cffFF6600Primo Form|r")).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_145_Takeshi_ID takes nothing returns nothing
        local HeroData form

        set form = HeroData.create(Takeshi_ID, 0, TakeshiQ_ID, TakeshiW_ID, TakeshiE_ID, TakeshiR_ID, TakeshiT_ID, TakeshiG_ID, TakeshiF_ID, TakeshiQ2_ID, TakeshiW2_ID, TakeshiE2_ID)
        call form.addExtra(TakeshiR2_ID, TakeshiG2_ID, TakeshiGQ_ID, TakeshiGW_ID, TakeshiGE_ID, TakeshiGR_ID, TakeshiGF_ID, TakeshiQ3_ID, 0, 0)
    endfunction

    function WOS_UTB_Init_146_BarraganQ_ID takes nothing returns nothing
        
        // ===================================
        // 13. Барраган (Barragan_ID) -> Интеллект (3)
        // ===================================
        call SpellData.create(BarraganQ_ID, 5, 2, 3, BarraganQ_DamageIntBase, BarraganQ_DamageIntStep, BarraganQ_Damage2StaticBase, BarraganQ_Damage2StaticStep, T_Rad(BarraganQ_DamageAoe) + T_Cast(BarraganQ_CastTime), T_Bonus("Lv. 35", "Applies Senescencia (G) passive")).setPreviewChannel().setPreviewDirected().setDecor("25 / 50 / 100")
    endfunction

    function WOS_UTB_Init_147_BarraganW_ID takes nothing returns nothing
        call SpellData.create(BarraganW_ID, 5, 1, 3, BarraganW_DamageIntBase, BarraganW_DamageIntStep, BarraganW_Damage2StaticBase, BarraganW_Damage2StaticStep, T_Rad(BarraganW_DamageAoe), T_Bonus("Ability Lv. 5", "Unlocks W2")).setPreviewChannel().setPreviewDirected().setDecor("40 / 80")
    endfunction

    function WOS_UTB_Init_148_BarraganE_ID takes nothing returns nothing
        call SpellData.createUtility(BarraganE_ID, 5, "Duration: <L:" + FormatReal(BarraganE_DurationBase) + "/" + FormatReal(BarraganE_DurationBase+BarraganE_DurationStep) + "/" + FormatReal(BarraganE_DurationBase+BarraganE_DurationStep*2) + "/" + FormatReal(BarraganE_DurationBase+BarraganE_DurationStep*3) + "/" + FormatReal(BarraganE_DurationBase+BarraganE_DurationStep*4) + "> sec|nBonus Max HP: <L:" + I2S(BarraganE_HP_Base) + "/" + I2S(BarraganE_HP_Base+BarraganE_HP_Step) + "/" + I2S(BarraganE_HP_Base+BarraganE_HP_Step*2) + "/" + I2S(BarraganE_HP_Base+BarraganE_HP_Step*3) + "/" + I2S(BarraganE_HP_Base+BarraganE_HP_Step*4) + ">" + T_PropS("Physical Resistance", "<L:2/4/6/8/10>"), T_Bonus("Lv. 35", "Reduces R Cooldown by " + I2S(R2I(BarraganE_ReduceR_CD)) + " sec")).setPreviewChannel().setDecor("25")
    endfunction

    function WOS_UTB_Init_149_BarraganR_ID takes nothing returns nothing
        call SpellData.create(BarraganR_ID, 5, 2, 3, BarraganR_DamageIntBase, BarraganR_DamageIntStep, BarraganR_Damage2StaticBase, BarraganR_Damage2StaticStep, T_Rad(BarraganR_DamageAoe) + "|cffff3333Iframe: <L:" + FormatReal(BarraganR_DamageInvulBase) + "/" + FormatReal(BarraganR_DamageInvulBase+BarraganR_DamageInvulStep) + "/" + FormatReal(BarraganR_DamageInvulBase+BarraganR_DamageInvulStep*2) + "/" + FormatReal(BarraganR_DamageInvulBase+BarraganR_DamageInvulStep*3) + "/" + FormatReal(BarraganR_DamageInvulBase+BarraganR_DamageInvulStep*4) + "> sec|r|nRestores " + FormatReal(BarraganR_ManaRestore) + "% Max MP|n" + T_Slow(BarraganR_Slow, BarraganR_SlowDuration), "").setPreviewChannel().setDecor("35")
    endfunction

    function WOS_UTB_Init_150_BarraganT_ID takes nothing returns nothing
        call SpellData.createUtility(BarraganT_ID, 1, T_Dur("Duration", BarraganT_Duration) + "Enhances Q and E2 abilities", "Can only be cast in Release State").setPreviewChannel()
    endfunction

    function WOS_UTB_Init_151_BarraganG_ID takes nothing returns nothing
        call SpellData.create(BarraganG_ID, 1, 2, 3, BarraganG_DamageIntBase, 0.0, BarraganG_Damage2Static_6, 0.0, "Passive (Senescencia)|nBurns enemies over " + FormatReal(BarraganG_DamageDuration) + " sec. Stacks up to " + I2S(BarraganG_MaxStacks) + " times; each stack adds the base damage again and +" + FormatReal(BarraganG_DamageIntStack) + "x INT. Each hit refreshes the burn; attacks in Release State with T active add 2 stacks. Removed by debuff cleanse",T_Bonus("Lv. 25", "Base Damage " + I2S(R2I(BarraganG_Damage2Static_25)) + "|nLv. 35: Base Damage " + I2S(R2I(BarraganG_Damage2Static_35)) + ", added to Release State abilities"))
    endfunction

    function WOS_UTB_Init_152_BarraganW2_ID takes nothing returns nothing
        call SpellData.create(BarraganW2_ID, 5, 1, 3, BarraganW2_DamageIntBase, 0.0, BarraganW2_Damage2StaticBase, 0.0, T_Rad(BarraganW2_DamageAoe), "").setPreviewChannel().setDecor("50").addMech(T_Invul(0.42))
    endfunction

    function WOS_UTB_Init_153_BarraganE2_ID takes nothing returns nothing
        call SpellData.createSimple(BarraganE2_ID, 5, 1, 3, BarraganE2_DamageIntBase, 0.0, T_Rad(BarraganE2_DamageAoe), T_Bonus("Form", "|cffFF0000Release State|r")).setPreviewChannel().setPreviewDirected().setDecor("60")
    endfunction

    function WOS_UTB_Init_154_BarraganT2_ID takes nothing returns nothing
        call SpellData.create(BarraganT2_ID, 1, 2, 3, BarraganT2_DamageIntBase, 0.0, BarraganT2_Damage2StaticBase, 0.0, T_Rad(BarraganT2_DamageAoe) + T_Stun(BarraganT2_StunDuration), T_Bonus("Form", "|cffFF0000Release State|r")).setPreviewChannel().setPreviewDirected().setDecor("100").addMech(T_Invul(0.81))
    endfunction

    function WOS_UTB_Init_155_BarraganQ_ID takes nothing returns nothing
        
        call SpellData.createAlt(BarraganQ_ID, 1, 5, 2, 3, BarraganQ_DamageIntBase + BarraganQ_DamageMorphIntImprove, BarraganQ_DamageIntStep, BarraganQ_Damage2StaticBase, BarraganQ_Damage2StaticStep, T_Rad(BarraganQ_DamageAoe) + T_Cast(BarraganEQ_CastTime) + T_Prop("Bonus Range", BarraganEQ_RangeAdd), T_Bonus("Lv. 35", "Applies Senescencia (G) passive|n") + T_Bonus("Form", "|cffFF0000Release State|r")).setPreviewChannel().setPreviewDirected().setDecor("25 / 50 / 100")
    endfunction

    function WOS_UTB_Init_156_BarraganQ_ID takes nothing returns nothing
        call SpellData.createAlt(BarraganQ_ID, 2, 5, 2, 3, BarraganQ_DamageIntBase + BarraganQ_DamageMorphIntImprove + BarraganQ_DamageTIntImprove, BarraganQ_DamageIntStep, BarraganQ_Damage2StaticBase, BarraganQ_Damage2StaticStep, T_Rad(BarraganQ_DamageAoe) + T_Cast(BarraganTQ_CastTime) + T_Stun(BarraganETQ_Stun) + T_Prop("Bonus Range", BarraganEQ_RangeAdd), T_Bonus("Lv. 35", "Applies Senescencia (G) passive|n") + T_Bonus("Form", "|cffFF0000Enhanced Release State|r")).setPreviewChannel().setPreviewDirected().setDecor("25 / 50 / 100").addMech(T_Invul(BarraganTQ_CastTime + BarraganEQ_CastTime + 0.096))
    endfunction

    function WOS_UTB_Init_157_BarraganW_ID takes nothing returns nothing
        call SpellData.createAlt(BarraganW_ID, 1, 5, 2, 3, BarraganW_DamageIntBase + BarraganW_DamageMorphIntImprove, BarraganW_DamageIntStep, BarraganW_Damage2StaticBase, BarraganW_Damage2StaticStep, T_Rad(BarraganW_DamageAoe) + T_Slow(BarraganW_Slow, BarraganW_SlowDuration), T_Bonus("Lv. 35", "Applies Senescencia (G) passive|n") + T_Bonus("Form", "|cffFF0000Release State|r")).setPreviewChannel().setPreviewDirected().setDecor("40 / 80")
    endfunction

    function WOS_UTB_Init_158_BarraganR_ID takes nothing returns nothing
        call SpellData.createAlt(BarraganR_ID, 1, 5, 2, 3, BarraganER_DamageIntBase, BarraganER_DamageIntStep, BarraganER_Damage2StaticBase, BarraganER_Damage2StaticStep, T_Rad(BarraganER_DamageAoe) + T_Dur("Damage over Time", BarraganER_DamageDuration) + T_Slow(BarraganR_Slow, BarraganR_SlowDuration), T_Bonus("Lv. 35", "Applies Senescencia (G) passive|n") + T_Bonus("Form", "|cffFF0000Release State|r")).setPreviewChannel().setDecor("35")
    endfunction

    function WOS_UTB_Init_159_BarraganE2_ID takes nothing returns nothing
        call SpellData.createAlt(BarraganE2_ID, 2, 5, 1, 3, BarraganE2_DamageIntBase + BarraganE2_DamageIntBaseTAdd, 0.0, 0.0, 0.0, T_Rad(BarraganE2_DamageAoe) + T_Stun(BarraganE2T_Stun), T_Bonus("Lv. 35", "Applies Senescencia (G) passive|n") + T_Bonus("Form", "|cffFF0000Enhanced Release State|r")).setPreviewChannel().setPreviewDirected().setDecor("60")
    endfunction

    function WOS_UTB_Init_160_Barragan_ID takes nothing returns nothing
        local HeroData form
        
        set form = HeroData.create(Barragan_ID, 0, BarraganQ_ID, BarraganW_ID, BarraganE_ID, BarraganR_ID, BarraganT_ID, BarraganG_ID, BarraganW2_ID, BarraganE2_ID, BarraganT2_ID, 0)
    endfunction

    function WOS_UTB_Init_161_Barragan_ID takes nothing returns nothing
        local HeroData form
        set form = HeroData.create(Barragan_ID, 1, BarraganQ_ID, BarraganW_ID, BarraganE_ID, BarraganR_ID, BarraganT_ID, BarraganG_ID, BarraganW2_ID, BarraganE2_ID, BarraganT2_ID, 0)
    endfunction

    function WOS_UTB_Init_162_Barragan_ID takes nothing returns nothing
        local HeroData form
        set form = HeroData.create(Barragan_ID, 2, BarraganQ_ID, BarraganW_ID, BarraganE_ID, BarraganR_ID, BarraganT_ID, BarraganG_ID, BarraganW2_ID, BarraganE2_ID, BarraganT2_ID, 0)
    endfunction

    function WOS_UTB_Init_163_MahoragaQ_ID takes nothing returns nothing
        
        // ===================================
        // 14. Махорага (Mahoraga_ID) -> Сила (1)
        // ===================================
        call SpellData.create(MahoragaQ_ID, 5, 1, 1, MahoragaQ_DamageAgiBase, MahoragaQ_DamageAgiStep, MahoragaQ_Damage2StaticBase, MahoragaQ_Damage2StaticStep, T_Rad(MahoragaQ_DamageAoe) + T_Stun(MahoragaQ_Stun), T_Bonus("Lv. " + I2S(MahoragaQ2_UnlockLevel), "Unlocks Q2 for " + I2S(R2I(MahoragaQ2_TimeSwap)) + " sec on hit")).setPreviewChannel().setPreviewDirected().setDecor("25")
    endfunction

    function WOS_UTB_Init_164_MahoragaW_ID takes nothing returns nothing
        call SpellData.create(MahoragaW_ID, 5, 1, 1, MahoragaW_DamageAgiBase, MahoragaW_DamageAgiStep, MahoragaW_Damage2StaticBase, MahoragaW_Damage2StaticStep, T_Rad(MahoragaW_DamageAoe) + T_Slow(MahoragaW_Slow, MahoragaW_SlowDuration), T_Bonus("T", I2S(MahoragaW2_RequiredStacks) + " Adaptation Stacks: Unlocks W2")).setPreviewChannel().setDecor("50")
    endfunction

    function WOS_UTB_Init_165_MahoragaE_ID takes nothing returns nothing
        call SpellData.create(MahoragaE_ID, 5, 1, 1, MahoragaE_DamageAgiBase, MahoragaE_DamageAgiStep, HeroE_StaticDamage, 0.0, T_Rad(MahoragaE_DamageAoe), T_Bonus("Lv. 25", "Unlocks E2 for " + I2S(R2I(MahoragaE2_TimeSwap)) + " sec")).setPreviewChannel().setPreviewDirected().setDecor("100").addMech(T_Invul(1.2))
    endfunction

    function WOS_UTB_Init_166_MahoragaR_ID takes nothing returns nothing
        call SpellData.createUtility(MahoragaR_ID, 5, "Heal: Strength x <L:" + FormatReal(MahoragaR_HealAgiBase) + "/" + FormatReal(MahoragaR_HealAgiBase+MahoragaR_HealAgiStep) + "/" + FormatReal(MahoragaR_HealAgiBase+MahoragaR_HealAgiStep*2) + "/" + FormatReal(MahoragaR_HealAgiBase+MahoragaR_HealAgiStep*3) + "/" + FormatReal(MahoragaR_HealAgiBase+MahoragaR_HealAgiStep*4) + ">|n" + T_Dur("Duration", MahoragaR_Duration) + T_PropS("Heal Ticks", "every " + FormatReal(MahoragaR_HealPeriod) + " sec"), T_Bonus("Lv. 35", "Dispels debuffs and grants Debuff Immunity")).setPreviewChannel()
    endfunction

    function WOS_UTB_Init_167_MahoragaT_ID takes nothing returns nothing
        call SpellData.createUtility(MahoragaT_ID, 1, "Passive (Adaptation)|nTaking " + I2S(MahoragaT_DamageToReduceCD) + " damage grants an Adaptation stack (Max 8)|nEach stack grants " + FormatReal(MahoragaT_DamageReductionPerStack) + "% Damage Reduction (up to " + FormatReal(MahoragaT_DamageReductionPerStack * 8) + "%)|nBase stack: once per " + FormatReal(MahoragaT_StackICD) + " sec per enemy|nEach adaptation debuff on an enemy increases Mahoraga's ability damage against it by " + FormatReal(MahoragaT_DamageBonusPerStack) + "%", T_Bonus("Lv. 35", "A stack every " + I2S(MahoragaT_DamageToReduceCD35) + " damage; base stack once per " + FormatReal(MahoragaT_StackICD35) + " sec")).setDecor("100").addMech(T_PropS("Iframe", "during the dash (up to 2 sec)"))
    endfunction

    function WOS_UTB_Init_168_MahoragaF_ID takes nothing returns nothing
        call SpellData.createSimple(MahoragaF_ID, 1, 1, 1, MahoragaF_DamageAgiBase, 0.0, T_Rad(MahoragaF_DamageAoe) + T_Push(MahoragaF_PushRange), "").setPreviewChannel().setPreviewDirected().setDecor("100")
    endfunction

    function WOS_UTB_Init_169_MahoragaG_ID takes nothing returns nothing
        call SpellData.createSimple(MahoragaG_ID, 1, 1, 1, MahoragaG_DamageAgiBase, 0.0, "", T_Bonus("E3", "Unlocks on a target with at least " + I2S(MahoragaE3_RequiredStacks) + " Adaptation stacks")).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_170_MahoragaQ2_ID takes nothing returns nothing
        
        call SpellData.createSimple(MahoragaQ2_ID, 5, 1, 1, MahoragaQ2_DamageAgiBase, 0.0, T_Rad(MahoragaQ2_DamageAoe) + T_Stun(MahoragaQ2_Stun), "").setPreviewChannel().setDecor("25")
    endfunction

    function WOS_UTB_Init_171_MahoragaW2_ID takes nothing returns nothing
        call SpellData.createSimple(MahoragaW2_ID, 5, 1, 1, MahoragaW2_DamageAgiBase, 0.0, T_Stun(MahoragaW2_Stun), T_Bonus("E3", "Always unlocks after the knock-up (no Adaptation stacks needed, E3 cooldown is reset)")).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_172_MahoragaE2_ID takes nothing returns nothing
        call SpellData.createSimple(MahoragaE2_ID, 5, 1, 1, MahoragaE2_DamageAgiBase, 0.0, T_Rad(MahoragaE2_DamageAoe), "").setPreviewChannel().setDecor("25")
    endfunction

    function WOS_UTB_Init_173_MahoragaE3_ID takes nothing returns nothing
        call SpellData.createSimple(MahoragaE3_ID, 5, 1, 1, MahoragaE3_DamageAgiBase, 0.0, T_Rad(MahoragaE3_DamageAoe) + T_Prop("Bonus Damage to Buildings %", MahoragaE3_DamageAddForBuildings), "").setPreviewChannel().setDecor("100").addMech(T_PropS("Iframe", "1.5 sec (Mahoraga and the target)"))
    endfunction

    function WOS_UTB_Init_493_MahoragaGE2_ID takes nothing returns nothing
        call SpellData.createSimple(MahoragaGE2_ID, 1, 1, 1, MahoragaE3_DamageAgiBase, 0.0, T_Rad(MahoragaE3_DamageAoe) + T_Prop("Bonus Damage to Buildings %", MahoragaE3_DamageAddForBuildings), T_Bonus("After G", "Replaces E for " + I2S(R2I(MahoragaGE2_Window)) + " sec when Cursed Cleave hits a target with at least " + I2S(MahoragaE3_RequiredStacks) + " Adaptation stacks")).setPreviewChannel()
    endfunction

    function WOS_UTB_Init_174_Mahoraga_ID takes nothing returns nothing
        local HeroData form
        
        set form = HeroData.create(Mahoraga_ID, 0, MahoragaQ_ID, MahoragaW_ID, MahoragaE_ID, MahoragaR_ID, MahoragaT_ID, MahoragaF_ID, MahoragaG_ID, MahoragaQ2_ID, MahoragaW2_ID, MahoragaE2_ID)
        call form.addExtra(MahoragaE3_ID, MahoragaGE2_ID, 0, 0, 0, 0, 0, 0, 0, 0)
    endfunction

    function WOS_UTB_Init_175_HarribelQ_ID takes nothing returns nothing
        
        // ===================================
        // 15. Тия Харрибел (Harribel_ID) -> Ловкость (2)
        // ===================================
        call SpellData.create(HarribelQ_ID, 5, 2, 2, HarribelQ_DamageAgiBase, HarribelQ_DamageAgiStep, HarribelQ_Damage2StaticBase, HarribelQ_Damage2StaticStep, T_Rad(HarribelQ_DamageAoe) + T_Cast(HarribelQ_CastTime), "").setPreviewChannel().setPreviewDirected().setDecor("20 / 25 / 40 / 50")
    endfunction

    function WOS_UTB_Init_176_HarribelW_ID takes nothing returns nothing
        call SpellData.create(HarribelW_ID, 5, 1, 2, HarribelW_DamageAgiBase, HarribelW_DamageAgiStep, HarribelW_Damage2StaticBase, HarribelW_Damage2StaticStep, T_Stun(HarribelW_StunDuration), "").setPreviewChannel().setPreviewDirected().setDecor("25 / 60")
    endfunction

    function WOS_UTB_Init_177_HarribelE_ID takes nothing returns nothing
        call SpellData.createUtility(HarribelE_ID, 5, "Duration: <L:" + FormatReal(HarribelE_DurationBase) + "/" + FormatReal(HarribelE_DurationBase+HarribelE_DurationStep) + "/" + FormatReal(HarribelE_DurationBase+HarribelE_DurationStep*2) + "/" + FormatReal(HarribelE_DurationBase+HarribelE_DurationStep*3) + "/" + FormatReal(HarribelE_DurationBase+HarribelE_DurationStep*4) + "> sec", T_Bonus("Lv. 35", "Reduces R Cooldown by " + I2S(R2I(HarribelE_ReduceR_CD)) + " sec")).setPreviewChannel().setDecor("20")
    endfunction

    function WOS_UTB_Init_178_HarribelR_ID takes nothing returns nothing
        call SpellData.createSimple(HarribelR_ID, 5, 1, 2, HarribelR_DamageAgiBase, HarribelR_DamageAgiStep, T_Rad(HarribelR_DamageAoe) + T_Cast(HarribelR_CastDelay), "").setPreviewChannel().setDecor("40 / 50").addMech(T_Invul(1.02 + HarribelR_CastDelay))
    endfunction

    function WOS_UTB_Init_179_HarribelT_ID takes nothing returns nothing
        call SpellData.createSimple(HarribelT_ID, 1, 2, 2, HarribelT_DamageAgiBase, 0.0, T_Rad(HarribelT_DamageAoe), "").setPreviewChannel().setPreviewDirected().setDecor("100").addMech(T_PropS("Iframe", "until landing (~2.3 sec)"))
    endfunction

    function WOS_UTB_Init_180_HarribelG_ID takes nothing returns nothing
        call SpellData.createUtility(HarribelG_ID, 1, "Passive (Sacrifice)|nRestores " + FormatReal(Harribel_Pas_RestoreHp1) + "/" + FormatReal(Harribel_Pas_RestoreHp2) + "/" + FormatReal(Harribel_Pas_RestoreHp3) + "% Max HP when an ally hero dies (Lv. 12/25/35)", T_Bonus("Stores", "Up to 1000/2000/3000 allied damage (Lv. 1/25/35) to grant buffs"))
    endfunction

    function WOS_UTB_Init_181_HarribelQ_ID takes nothing returns nothing
        
        call SpellData.createAlt(HarribelQ_ID, 1, 5, 2, 2, HarribelQ_DamageAgiBase, HarribelQ_DamageAgiStep, HarribelQ_Damage2StaticBase, HarribelQ_Damage2StaticStep, T_Rad(HarribelEQ_AoeFinal) + T_Cast(HarribelEQ_CastTime), T_Bonus("Form", "|cffFF0000Release State|r")).setPreviewChannel().setPreviewDirected().setDecor("20 / 25 / 40 / 50")
    endfunction

    function WOS_UTB_Init_182_HarribelW_ID takes nothing returns nothing
        call SpellData.createAlt(HarribelW_ID, 1, 5, 1, 2, HarribelW_DamageAgiBase, HarribelW_DamageAgiStep, HarribelW_Damage2StaticBase, HarribelW_Damage2StaticStep, T_Rad(HarribelEW_DamageAoe) + T_Stun(HarribelW_StunDuration) + T_PropS("Max Charge Bonus", "2x Agility; 4x at Hero Lv. 35") + T_Dur("Max Charge Time", HarribelEW_MaxCastDuration), T_Bonus("Form", "|cffFF0000Release State|r")).setPreviewChannel().setPreviewDirected().setDecor("25 / 60").addMech(T_PropS("Iframe", "during the dash after the charge is released"))
    endfunction

    function WOS_UTB_Init_183_HarribelE2_ID takes nothing returns nothing
        call SpellData.create(HarribelE2_ID, 5, 1, 2, HarribelEE_DamageAgiBase, HarribelEE_DamageAgiStep, HeroE_StaticDamage, 0.0, T_Rad(HarribelEE_DamageAoe) + T_Push(HarribelEE_PushRange), T_Bonus("Form", "|cffFF0000Release State|r")).setPreviewChannel().setDecor("60")
    endfunction

    function WOS_UTB_Init_184_HarribelR2_ID takes nothing returns nothing
        call SpellData.createSimple(HarribelR2_ID, 5, 2, 2, HarribelER_DamageAgiBase, HarribelER_DamageAgiStep, T_Rad(HarribelER_DamageAoeFinal) + "Projectiles: <L:" + I2S(HarribelER_BulletsNumberBase) + "/" + I2S(HarribelER_BulletsNumberBase+HarribelER_BulletsNumberStep) + "/" + I2S(HarribelER_BulletsNumberBase+HarribelER_BulletsNumberStep*2) + "/" + I2S(HarribelER_BulletsNumberBase+HarribelER_BulletsNumberStep*3) + "/" + I2S(HarribelER_BulletsNumberBase+HarribelER_BulletsNumberStep*4) + ">", T_Bonus("Form", "|cffFF0000Release State|r")).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_185_Harribel_ID takes nothing returns nothing
        local HeroData form
        
        set form = HeroData.create(Harribel_ID, 0, HarribelQ_ID, HarribelW_ID, HarribelE_ID, HarribelR_ID, HarribelT_ID, HarribelG_ID, HarribelE2_ID, HarribelR2_ID, 0, 0)
    endfunction

    function WOS_UTB_Init_186_Harribel_ID takes nothing returns nothing
        local HeroData form
        set form = HeroData.create(Harribel_ID, 1, HarribelQ_ID, HarribelW_ID, HarribelE_ID, HarribelR_ID, HarribelT_ID, HarribelG_ID, HarribelE2_ID, HarribelR2_ID, 0, 0)
    endfunction

    function WOS_UTB_Init_187_TsunaQ_ID takes nothing returns nothing
        
        // ===========================================================================
        // ===========================================================================
        // 16. Тсунаеши Савада (Tsuna_ID) -> Ловкость (2)
        // ===========================================================================
        // --- БАЗОВАЯ ФОРМА (Form 0) ---
        call SpellData.create(TsunaQ_ID, 5, 1, 2, TsunaQ_DamageAgiBase, TsunaQ_DamageAgiStep, TsunaQ_DamageStaticBase, TsunaQ_DamageStaticStep, T_Rad(TsunaQ_DamageAoe) + T_Push(TsunaQ_PushRange), T_Bonus("W Buff", "Adds " + FormatInt(TsunaWQ_AddRange) + " Range") + T_Bonus("G Buff", "Transforms into Hyper Burning Axle")).setDecor(T_Decor(TsunaQ_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_188_TsunaW_ID takes nothing returns nothing
        call SpellData.create(TsunaW_ID, 5, 2, 2, TsunaW_DamageAgiBase, TsunaW_DamageAgiStep, TsunaW_Damage2StaticBase, TsunaW_Damage2StaticStep, T_Dur("Stance Duration", TsunaW_BuffDuration) + T_Root(TsunaW_Root), T_Bonus("Stance Effect", "Replaces with an offensive strike (W2)|nAttacks deal bonus damage and root")).addMech(T_PropS("Iframe", "0.6 sec (Hero Lv. 35)"))
    endfunction

    function WOS_UTB_Init_189_TsunaW2_ID takes nothing returns nothing
        call SpellData.create(TsunaW2_ID, 5, 2, 2, TsunaW2_DamageAgiBase, TsunaW2_DamageAgiStep, TsunaW2_Damage2StaticBase, TsunaW2_Damage2StaticStep, T_RadExp(TsunaW_DamageAoe, TsunaW_DamageAoe + TsunaW_DamageAoeAdd * 5) + T_Root(TsunaW2_Root), "").setDecor(T_Decor(TsunaW2_DecorDamage)).setPreviewChannel()
    endfunction

    function WOS_UTB_Init_190_TsunaE_ID takes nothing returns nothing
        call SpellData.create(TsunaE_ID, 5, 2, 2, TsunaE_DamageAgiBase, TsunaE_DamageAgiStep, HeroE_StaticDamage, 0.0, T_RadExp(TsunaE_DamageAoe, TsunaE_DamageAoeFinal) + T_Cast(TsunaE_CastTime), "").setDecor(T_DecorExp(TsunaE_DecorDamage, TsunaE_ExplosionDecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_191_TsunaR_ID takes nothing returns nothing
        call SpellData.createSimple(TsunaR_ID, 5, 2, 2, TsunaR_DamageAgiBase, TsunaR_DamageAgiStep, T_DurationInvul(TsunaR_Duration) + T_Slow(I2R(TsunaR_Slow), I2R(TsunaR_SlowDuration)) + T_Prop("Strikes", I2R(TsunaR_Ticks)), "").setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_192_TsunaT_ID takes nothing returns nothing
        call SpellData.createSimple(TsunaT_ID, 1, 2, 2, TsunaT_DamageAgiBase, 0.0, T_Rad(TsunaT_DamageAoe) + T_Dur("Earliest Release", TsunaT_ReleaseTime) + T_PropS("Release Power", "50% minimum; 100% at 1.5 sec") + T_DurationInvul(TsunaT_Duration) + T_Slow(I2R(TsunaT_Slow), I2R(TsunaT_SlowDuration)) + T_Prop("Strikes", I2R(TsunaT_Ticks)), T_Bonus("Lv. 35", "Damage grows with each charge% above 100%, up to " + FormatInt(TsunaT_OverchargeDmgPct) + "% after " + FormatReal(TsunaT_OverchargeTime) + " sec")).setDecor(T_Decor(TsunaT_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_193_TsunaF_ID takes nothing returns nothing
        call SpellData.createUtility(TsunaF_ID, 1, T_Rad(TsunaF_Aoe) + "Dodge Chance: <L:" + FormatReal(TsunaF_Chance12) + "/" + FormatReal(TsunaF_Chance12) + "/" + FormatReal(TsunaF_Chance12) + "/" + FormatReal(TsunaF_Chance25) + "/" + FormatReal(TsunaF_Chance35) + ">%|nHit Bonus: +" + FormatReal(TsunaF_SkillSuccessfulAtkBonusAdd) + "% for " + FormatReal(TsunaF_StackDuration) + " sec|n" + T_Dur("Cooldown", TsunaF_CD12), T_Bonus("Lv. 25", FormatReal(TsunaF_Chance25) + "% Dodge, CD " + FormatReal(TsunaF_CD25) + "s") + T_Bonus("Lv. 35", FormatReal(TsunaF_Chance35) + "% Dodge, CD " + FormatReal(TsunaF_CD35) + "s"))
    endfunction

    function WOS_UTB_Init_194_TsunaG_ID takes nothing returns nothing
        call SpellData.createUtility(TsunaG_ID, 1, T_Duration(TsunaG_Duration) + "Converts " + FormatReal(TsunaG_DamagetoMana) + "% damage to MP|n" + T_Dur("Stats Duration", TsunaG_StatsRemoveSec), T_Bonus("Absorption", FormatInt(TsunaG_DamagetoStats1) + "/" + FormatInt(TsunaG_DamagetoStats2) + "/" + FormatInt(TsunaG_DamagetoStats3) + " damage unlocks stats") + T_Bonus("Lv. 35", "Max absorption unlocks Vongola Gear")).setPreviewChannel()
    endfunction

    function WOS_UTB_Init_195_TsunaQ2_ID takes nothing returns nothing
        // --- ФОРМА VONGOLA GEAR: GQ/GW/GE/GR/GT ---
        // GQ: рывок, полёт снаряда и отдельный магический урон финального взрыва.
        call SpellData.createAlt(TsunaQ2_ID, 1, 1, 1, 2, TsunaQ2_DamageAgiBase, TsunaQ2_DamageAgiStep, TsunaQ2_DamageStaticBase, TsunaQ2_DamageStaticStep, T_RadExp(TsunaQ2_DamageAoe, TsunaQ2_ExplosionAoeFinal) + T_Prop("Dash Range", TsunaQ2_Range) + T_Prop("Projectile Range", TsunaQ2_MissileRange) + T_Prop("Flight Radius", TsunaQ2_ExplosionAoe) + T_Invul(0.45) + T_Push(TsunaQ2_PushRange), T_Bonus("Form", "|cffFF6600Vongola Gear|r")).setSecondDamage(2, "Mag. Damage (Explosion):", 2, TsunaQ2_ExplosionAgiBase, 0.0, 0.0, 0.0).setDecor(T_DecorFlight(TsunaQ2_DecorDamage, TsunaQ2_MissileDecorDamage, TsunaQ2_ExplosionDecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_196_TsunaW3_ID takes nothing returns nothing
        // GW: две сферы летят к цели и наносят урон по пути и при взрыве.
        call SpellData.createAlt(TsunaW3_ID, 1, 1, 2, 2, TsunaW3_DamageAgiBase, 0.0, 0.0, 0.0, T_RadExp(TsunaW3_DamageAoe, TsunaW3_DamageAoeFinal) + T_Prop("Projectiles", 2.0) + T_Prop("Projectile Range", TsunaW3_Range) + T_Cast(TsunaW3_CastTime), T_Bonus("Form", "|cffFF6600Vongola Gear|r")).setDecor(T_DecorExp(TsunaW3_DecorDamage, TsunaW3_ExplosionDecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_197_TsunaE2_ID takes nothing returns nothing
        // GE: линейный луч с указанной длиной, шириной зоны и оглушением.
        call SpellData.createAlt(TsunaE2_ID, 1, 1, 2, 2, TsunaE2_DamageAgiBase, 0.0, 0.0, 0.0, T_Rad(TsunaE2_DamageAoe) + T_Prop("Beam Length", TsunaE2_Range) + T_Cast(TsunaE2_CastTime) + T_Stun(TsunaE2_StunDuration), T_Bonus("Form", "|cffFF6600Vongola Gear|r")).setDecor(T_Decor(TsunaE2_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_198_TsunaR2_ID takes nothing returns nothing
        // GR: сближение с точкой, вращение вокруг неё и притягивание врагов.
        call SpellData.createAlt(TsunaR2_ID, 1, 1, 2, 2, TsunaR2_DamageAgiBase, 0.0, 0.0, 0.0, T_Rad(TsunaR2_Aoe) + T_Dur("Max Dash Time", TsunaR2_DashMaxDuration) + T_DurationInvul(TsunaR2_Duration) + T_Slow(I2R(TsunaR2_Slow), I2R(TsunaR2_SlowDuration)) + T_Push(TsunaR2_PullRange) + T_Dur("Pull Duration", TsunaR2_PullDuration) + T_Prop("Strikes", I2R(TsunaR2_Ticks)), T_Bonus("Form", "|cffFF6600Vongola Gear|r")).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_199_TsunaT3_ID takes nothing returns nothing
        // GT: заряжаемый луч с процентом эффектов формы и контролем цели.
        call SpellData.createAlt(TsunaT3_ID, 1, 1, 2, 2, TsunaT2_DamageAgiBase, 0.0, 0.0, 0.0, T_Rad(TsunaT2_DamageAoe) + T_CastDurationAuto(1.5, true, 1.8, true) + T_Silence(TsunaT2_SilenceDuration) + T_Slow(I2R(TsunaT2_Slow), I2R(TsunaT2_SlowDuration)) + T_Prop("Strikes", 13), T_Bonus("Form", "|cffFF6600Vongola Gear|r")).setDecor(T_Decor(100.0)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_200_TsunaG2_ID takes nothing returns nothing
        call SpellData.createUtility(TsunaG2_ID, 1, T_Duration(TsunaG2_Duration) + T_CastInvul(TsunaG2_CastTime) + "Reduces ongoing CDs by " + FormatReal(TsunaG2_ReduceCD) + " sec", T_Bonus("Form", "|cffFF6600Vongola Gear|r")).setDecor(T_DecorAoe(TsunaG2_TransformDecorDamage, TsunaG2_TransformDecorAoe)).setPreviewChannel()
    endfunction

    function WOS_UTB_Init_201_TsunaG3_ID takes nothing returns nothing
        // G3: защитный купол; при завершении взрывается и оглушает врагов в радиусе.
        call SpellData.createUtility(TsunaG3_ID, 1, T_Rad(TsunaG3_DamageAoe) + T_Dur("Barrier Duration", TsunaG3_Duration) + T_Stun(TsunaG3_StunDuration) + "Ending barrier explodes and stuns nearby enemies", T_Bonus("Form", "|cffFF6600Vongola Gear|r")).setDecor(T_Decor(TsunaG3_DecorDamage)).setPreviewChannel()
    endfunction

    function WOS_UTB_Init_202_Tsuna_ID takes nothing returns nothing
        local HeroData form
        // Регистрация обеих форм
        set form = HeroData.create(Tsuna_ID, 0, TsunaQ_ID, TsunaW_ID, TsunaW2_ID, TsunaE_ID, TsunaR_ID, TsunaT_ID, TsunaF_ID, TsunaG_ID, TsunaG2_ID, 0)
    endfunction

    function WOS_UTB_Init_203_Tsuna_ID takes nothing returns nothing
        local HeroData form
        set form = HeroData.create(Tsuna_ID, 1, TsunaQ2_ID, TsunaW3_ID, TsunaE2_ID, TsunaR2_ID, TsunaT3_ID, TsunaF_ID, TsunaG3_ID, 0, 0, 0)
    endfunction

    function WOS_UTB_Init_204_RimuruQ_ID takes nothing returns nothing
        
        
        // ===================================
        // 17. Римуру Темпест (Rimuru_ID) -> Интеллект (3)
        // ===================================
        call SpellData.create(RimuruQ_ID, 5, 1, 3, RimuruQ_DamageIntBase, RimuruQ_DamageIntStep, RimuruQ_Damage2StaticBase, RimuruQ_Damage2StaticStep, T_Rad(RimuruQ_DamageAoe), "").setPreviewChannel().setPreviewDirected().setDecor("20")
    endfunction

    function WOS_UTB_Init_205_RimuruW_ID takes nothing returns nothing
        call SpellData.create(RimuruW_ID, 5, 1, 3, RimuruW_DamageIntBase, RimuruW_DamageIntStep, RimuruW_Damage2StaticBase, RimuruW_Damage2StaticStep, T_Root(RimiruW_Root), "").setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_206_RimuruE_ID takes nothing returns nothing
        call SpellData.create(RimuruE_ID, 5, 2, 3, RimuruE_DamageIntBase, RimuruE_DamageIntStep, HeroE_StaticDamage, 0.0, T_Rad(RimuruE_DamageAoe) + "(Expands by " + I2S(R2I(RimuruE_DamageAoeAdd)) + ")|n" + T_Slow(RimuruE_SlowPercent, RimuruE_SlowTime), "").setPreviewChannel().setPreviewDirected().setDecor("20").addMech(T_Invul(2.1))
    endfunction

    function WOS_UTB_Init_207_RimuruR_ID takes nothing returns nothing
        call SpellData.createSimple(RimuruR_ID, 5, 1, 3, RimuruR_DamageIntBase, RimuruR_DamageIntStep, "Single Target Damage", "").setPreviewChannel().setPreviewDirected().addMech(T_PropS("Iframe", "1.5 sec (after a 0.6 sec windup)"))
    endfunction

    function WOS_UTB_Init_208_RimuruT_ID takes nothing returns nothing
        call SpellData.createSimple(RimuruT_ID, 1, 2, 3, RimuruT_DamageIntBase, 0.0, T_Rad(RimuruT_DamageAoe), "").setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_209_RimuruF_ID takes nothing returns nothing
        call SpellData.createUtility(RimuruF_ID, 1, T_Dur("Cooldown", RimuruF_CD), "")
    endfunction

    function WOS_UTB_Init_210_RimuruG_ID takes nothing returns nothing
        call SpellData.createUtility(RimuruG_ID, 1, "Passive|nTaking damage drops restorative orbs", T_Bonus("Absorbing", I2S(RimuruEvol1_MagiculeDmg) + " damage unlocks Demon Lord Evolution"))
    endfunction

    function WOS_UTB_Init_211_RimuruQ2_ID takes nothing returns nothing
        
        call SpellData.createSimple(RimuruQ2_ID, 5, 2, 3, RimuruQ2_DamageIntBase, RimuruQ2_DamageIntStep, "Dodges next " + I2S(RimuruQ2_NumberofDodges) + " attacks|nHeal Reduction: " + FormatReal(RimuruQ2_DebuffHealReduce) + "% for " + FormatReal(RimuruQ2_DurationDebuff) + " sec", T_Bonus("Mag. Burn", "|cffccccccIntelligence x <L:" + FormatReal(RimuruQ2_DamageIntBurnBase) + "/" + FormatReal(RimuruQ2_DamageIntBurnBase+RimuruQ2_DamageIntBurnStep) + "/" + FormatReal(RimuruQ2_DamageIntBurnBase+RimuruQ2_DamageIntBurnStep*2) + "/" + FormatReal(RimuruQ2_DamageIntBurnBase+RimuruQ2_DamageIntBurnStep*3) + "/" + FormatReal(RimuruQ2_DamageIntBurnBase+RimuruQ2_DamageIntBurnStep*4) + "> (<V1>)|r")).setBonusMults(RimuruQ2_DamageIntBurnBase, RimuruQ2_DamageIntBurnStep).setPreviewChannel()
    endfunction

    function WOS_UTB_Init_212_RimuruW2_ID takes nothing returns nothing
        call SpellData.create(RimuruW2_ID, 5, 1, 3, RimuruW2_DamageIntBase, RimuruW2_DamageIntStep, RimuruW2_Damage2StaticBase, RimuruW2_Damage2StaticStep, T_Rad(RimiruW2_Aoe) + T_Root(RimiruW2_Root), "").setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_213_RimuruE2_ID takes nothing returns nothing
        call SpellData.createSimple(RimuruE2_ID, 5, 2, 3, RimuruE2_DamageIntBase, RimuruE2_DamageIntStep, T_Rad(RimuruE2_DamageAoe) + T_Stun(RimuruE2_Stun), "").setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_214_RimuruR2_ID takes nothing returns nothing
        call SpellData.createSimple(RimuruR2_ID, 5, 2, 3, RimuruR2_DamageIntBase, RimuruR2_DamageIntStep, T_Rad(RimuruR2_DamageAoe) + T_Slow(RimuruR2_Slow, RimuruR2_SlowDuration), "").setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_215_RimuruT2_ID takes nothing returns nothing
        call SpellData.createSimple(RimuruT2_ID, 1, 2, 3, RimuruT2_DamageIntBase, 0.0, T_Rad(RimuruT2_DamageAoe) + T_Root(RimuruT2_Root) + T_Slow(RimuruT2_SlowPercent, RimuruT2_SlowTime), "").setPreviewChannel().setPreviewDirected().setDecor("25")
    endfunction

    function WOS_UTB_Init_216_RimuruF2_ID takes nothing returns nothing
        call SpellData.createSimple(RimuruF2_ID, 1, 2, 3, RimuruF2_DamageIntBase, 0.0, T_Rad(RimiruF2_Aoe) + T_Push(RimiruF2_PushRange), "").setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_217_RimuruG2_ID takes nothing returns nothing
        call SpellData.createUtility(RimuruG2_ID, 1, "Passive Evolution", T_Bonus("Gathering", I2S(RimuruEvol2_Counter) + " souls unlocks True Dragon Evolution"))
    endfunction

    function WOS_UTB_Init_218_RimuruQ3_ID takes nothing returns nothing
        
        call SpellData.createSimple(RimuruQ3_ID, 5, 1, 3, RimuruQ3_DamageIntBase, 0.0, "Teleports to target and strikes", T_Bonus("Mag. Burn", "|cffccccccIntelligence x " + FormatReal(RimuruQ3_DamageIntBurnBase) + " (<V1>)|r")).setBonusMults(RimuruQ3_DamageIntBurnBase, 0.0).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_219_RimuruW3_ID takes nothing returns nothing
        call SpellData.createUtility(RimuruW3_ID, 5, T_Rad(RimiruW3_Aoe) + T_Dur("Duration", RimiruW3_Duration) + "Draws enemies into the center", "").setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_220_RimuruE3_ID takes nothing returns nothing
        call SpellData.createSimple(RimuruE3_ID, 5, 2, 3, RimuruE5_DamageIntBase, 0.0, T_Rad(RimuruE5_DamageAoe) + T_Stun(RimuruE5_Stun), "Replaced by Ifrite Flame Attack after cast").setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_221_RimuruE4_ID takes nothing returns nothing
        call SpellData.createSimple(RimuruE4_ID, 5, 2, 3, RimuruE4_DamageIntBase, 0.0, T_Rad(RimuruE4_DamageAoe), "Replaced by Ultimate Skill Veldora after cast").setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_222_RimuruE5_ID takes nothing returns nothing
        call SpellData.createSimple(RimuruE5_ID, 5, 2, 3, RimuruE3_DamageIntBase, 0.0, T_Rad(RimuruE3_DamageAoe) + T_Slow(RimuruE3_SlowPercent, RimuruE3_SlowTime), "Replaced by Black Flame Erruption after cast").setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_223_RimuruR3_ID takes nothing returns nothing
        call SpellData.createSimple(RimuruR3_ID, 5, 2, 3, RimuruR3_DamageIntBase, 0.0, T_Rad(RimuruR3_DamageAoe) + "Lifesteal: " + FormatReal(RimuruR3_Lifesteal) + "% of damage dealt|n", "").setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_224_RimuruT3_ID takes nothing returns nothing
        call SpellData.createSimple(RimuruT3_ID, 1, 2, 3, RimuruT3_DamageIntBase, 0.0, T_Rad(RimuruT3_DamageAoe) + "Duration: 6.5 sec|nTicks: 4", "")
    endfunction

    function WOS_UTB_Init_225_RimuruF3_ID takes nothing returns nothing
        call SpellData.createUtility(RimuruF3_ID, 1, "Dodges next " + I2S(RimuruQ2_NumberofDodges) + " attacks|nReduces Q Cooldown by " + FormatReal(RimiruF3_ReduceQCdTime) + " sec per dodge", "").setPreviewChannel()
    endfunction

    function WOS_UTB_Init_226_RimuruG3_ID takes nothing returns nothing
        call SpellData.createUtility(RimuruG3_ID, 1, T_Dur("Buff Duration", RimuruG3_BonusDuration) + "|nFor the buff duration G becomes Black Flame (copy of 2R, damage of level 5, 30 sec cooldown)", "").setPreviewChannel()
    endfunction

    function WOS_UTB_Init_227_Rimuru_ID takes nothing returns nothing
        local HeroData form
        
        set form = HeroData.create(Rimuru_ID, 0, RimuruQ_ID, RimuruW_ID, RimuruE_ID, RimuruR_ID, RimuruT_ID, RimuruF_ID, RimuruG_ID, RimuruQ2_ID, RimuruW2_ID, RimuruE2_ID)
        call form.addExtra(RimuruR2_ID, RimuruT2_ID, RimuruF2_ID, RimuruG2_ID, RimuruQ3_ID, RimuruW3_ID, RimuruE3_ID, RimuruE4_ID, RimuruE5_ID, RimuruR3_ID)
        call form.addExtra(RimuruT3_ID, RimuruF3_ID, RimuruG3_ID, RimuruG3_2_ID, 0, 0, 0, 0, 0, 0)
    endfunction

    function WOS_UTB_Init_228_DarkShikiQ_ID takes nothing returns nothing
        
        // ===================================
        // 18. Дарк Шики / Рёги (DarkShiki_ID) -> Ловкость (2)
        // ===================================
        call SpellData.create(DarkShikiQ_ID, 5, 1, 2, DarkShikiQ_DamageAgiBase, DarkShikiQ_DamageAgiStep, DarkShikiQ_Damage2StaticBase, DarkShikiQ_Damage2StaticStep, T_Rad(DarkShikiQ_DamageAoe), T_Bonus("Unlocks Q2", "Return to cast position (<L:" + FormatReal(DarkShikiQ_BackToPosDurationBase) + "/" + FormatReal(DarkShikiQ_BackToPosDurationBase+DarkShikiQ_BackToPosDurationStep) + "/" + FormatReal(DarkShikiQ_BackToPosDurationBase+DarkShikiQ_BackToPosDurationStep*2) + "/" + FormatReal(DarkShikiQ_BackToPosDurationBase+DarkShikiQ_BackToPosDurationStep*3) + "/" + FormatReal(DarkShikiQ_BackToPosDurationBase+DarkShikiQ_BackToPosDurationStep*4) + "> sec window)")).setPreviewChannel().setPreviewDirected().setDecor("20")
    endfunction

    function WOS_UTB_Init_229_DarkShikiW_ID takes nothing returns nothing
        call SpellData.create(DarkShikiW_ID, 5, 1, 2, DarkShikiW_DamageAgiBase, DarkShikiW_DamageAgiStep, DarkShikiW_Damage2StaticBase, DarkShikiW_Damage2StaticStep, "", "").setPreviewChannel().setPreviewDirected().setDecor("20")
    endfunction

    function WOS_UTB_Init_230_DarkShikiE_ID takes nothing returns nothing
        call SpellData.create(DarkShikiE_ID, 5, 1, 2, DarkShikiE_DamageAgiBase, DarkShikiE_DamageAgiStep, HeroE_StaticDamage, 0.0, T_Cast(DarkShikiE_Windup) + T_Stun(DarkShikiE_Stun), "").setPreviewChannel().setPreviewDirected().setDecor("20")
    endfunction

    function WOS_UTB_Init_231_DarkShikiR_ID takes nothing returns nothing
        call SpellData.createSimple(DarkShikiR_ID, 5, 1, 2, DarkShikiR_DamageAgiBase, DarkShikiR_DamageAgiStep, T_Rad(DarkShikiR_DamageAoe), "").setPreviewChannel().setPreviewDirected().setDecor("50").addMech(T_PropS("Hits", I2S(DarkShikiR_Hits) + " over " + FormatReal(DarkShikiR_Hits * DarkShikiR_HitInterval) + " sec (passive mark: 1 target per cast)")).addMech(T_Invul(0.45 + RMaxBJ(0.3, DarkShikiR_Hits * DarkShikiR_HitInterval + 0.06)))
    endfunction

    function WOS_UTB_Init_232_DarkShikiT_ID takes nothing returns nothing
        call SpellData.createSimple(DarkShikiT_ID, 1, 1, 2, DarkShikiT_DamageAgiBase, 0.0, T_Rad(DarkShikiT_AoE) + T_Cast(DarkShikiT_Windup), "").setPreviewChannel().setPreviewDirected().setDecor("50")
    endfunction

    function WOS_UTB_Init_233_DarkShikiG_ID takes nothing returns nothing
        call SpellData.createSimple(DarkShikiG_ID, 1, 1, 2, DarkShikiG_DamageAgiBase, 0.0, T_Rad(DarkShikiG_DamageAoe) + T_Cast(DarkShikiG_CastTime), "").setPreviewChannel().setDecor("50").addMech(T_Invul(DarkShikiG_CastTime))
    endfunction

    function WOS_UTB_Init_234_DarkShikiF_ID takes nothing returns nothing
        call SpellData.createUtility(DarkShikiF_ID, 1, "Passive|nDamaging abilities mark the first enemy hero damaged for " + FormatReal(DarkShikiG_Time) + " sec.|nEach of the first three marks deals Agility x " + FormatReal(DarkShikiG_Damage) + " damage.|nAt 4 stacks, deals Agility x " + FormatReal(DarkShikiG_StackFinalDamage) + " and silences for " + FormatReal(DarkShikiG_StackFinalSilenceDuration) + " sec.", T_Bonus("Lv. 35", "+" + FormatReal(DarkShikiG_Time35BonusAdd) + " sec duration, +" + FormatReal(DarkShikiG_Damage35BonusAdd) + "x Agi per mark, +" + FormatReal(DarkShikiG_StackFinalDamage35BonusAdd) + "x Agi Final Dmg"))
    endfunction

    function WOS_UTB_Init_235_DarkShikiQ2_ID takes nothing returns nothing
        call SpellData.createUtility(DarkShikiQ2_ID, 5, "Returns to the initial cast position", "").setPreviewChannel()
    endfunction

    function WOS_UTB_Init_236_DarkShiki_ID takes nothing returns nothing
        local HeroData form
        
        set form = HeroData.create(DarkShiki_ID, 0, DarkShikiQ_ID, DarkShikiW_ID, DarkShikiE_ID, DarkShikiR_ID, DarkShikiT_ID, DarkShikiF_ID, DarkShikiG_ID, DarkShikiQ2_ID, 0, 0)
    endfunction

    function WOS_UTB_Init_237_BazzBQ_ID takes nothing returns nothing
        
        // ===========================================================================
        // 19. Базз-Би (BazzB_ID) -> Ловкость (2)
        // ===========================================================================
        // --- БАЗОВЫЕ СПОСОБНОСТИ ---
        call SpellData.create(BazzBQ_ID, 5, 2, 2, BazzBQ_DamageAgiBase, BazzBQ_DamageAgiStep, BazzBQ_Damage2StaticBase, BazzBQ_Damage2StaticStep, T_Rad(BazzBQ_DamageAoe) + T_CastAuto(BazzBQ_CastTime, BazzBQ_IsInvul), "").setDecor(T_Decor(BazzBQ_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_238_BazzBW_ID takes nothing returns nothing
        call SpellData.create(BazzBW_ID, 5, 2, 2, BazzBW_DamageAgiBase, BazzBW_DamageAgiStep, BazzBW_Damage2StaticBase, BazzBW_Damage2StaticStep, T_Rad(BazzBW_DamageAoe) + T_CastAuto(BazzBW_CastTime, BazzBW_IsInvul), T_Bonus("Splash Damage", FormatReal(BazzB_TargetSplashFactor * 100.0) + "% to secondary enemies")).setDecor(T_Decor(BazzBW_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_239_BazzBE_ID takes nothing returns nothing
        call SpellData.create(BazzBE_ID, 5, 2, 2, BazzBE_DamageAgiBase, BazzBE_DamageAgiStep, HeroE_StaticDamage, 0.0, T_Rad(BazzBE_DamageAoe) + T_Push(BazzBE_PushRange) + T_CastAuto(BazzBE_CastTime, BazzBE_IsInvul), T_Bonus("Burner Finger 3", "Dispels all debuffs upon explosion")).setDecor(T_Decor(BazzBE_DecorDamage)).setPreviewChannel()
    endfunction

    function WOS_UTB_Init_240_BazzBR_ID takes nothing returns nothing
        call SpellData.createSimple(BazzBR_ID, 5, 2, 2, BazzBR_DamageAgiBase, BazzBR_DamageAgiStep, T_Rad(BazzBR_DamageAoe) + T_Stun(BazzBR_StunDuration) + T_CastAuto(BazzBR_CastTime, BazzBR_IsInvul), T_Bonus("Splash Damage", FormatReal(BazzB_TargetSplashFactor * 100.0) + "% to secondary enemies")).setDecor(T_Decor(BazzBR_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_241_BazzBT_ID takes nothing returns nothing
        call SpellData.createSimple(BazzBT_ID, 1, 2, 2, BazzBT_DamageAgiBase, 0.0, T_Rad(BazzBT_DamageAoe) + T_Push(BazzBT_Push) + T_Cast(BazzBT_CastTime) + T_Dur("Wave Duration", BazzBT_Duration), T_Bonus("Invulnerability", "Begins after " + FormatReal(BazzBT_WindupDelay) + " sec.")).setDecor(T_Decor(BazzBT_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_242_BazzBG_ID takes nothing returns nothing
        call SpellData.createUtility(BazzBG_ID, 1, "", T_Bonus("The Heat", "Casting abilities reduces all cooldowns by " + FormatReal(BazzBG_CdReduce1) + "/" + FormatReal(BazzBG_CdReduce2) + "/" + FormatReal(BazzBG_CdReduce3) + " sec (Lv. 12/25/35)") + T_Bonus("Lv. " + I2S(BazzB_FireLevel), "All damaging abilities apply the Fire debuff."))
    endfunction

    function WOS_UTB_Init_243_BazzB_ID takes nothing returns nothing
        local HeroData form
        // --- РЕГИСТРАЦИЯ НАБОРА СПОСОБНОСТЕЙ ГЕРОЯ ---
        set form = HeroData.create(BazzB_ID, 0, BazzBQ_ID, BazzBW_ID, BazzBE_ID, BazzBR_ID, BazzBT_ID, BazzBG_ID, 0, 0, 0, 0)
    endfunction

    function WOS_UTB_Init_244_NeuvilletteQ_ID takes nothing returns nothing
        
        // ===========================================================================
        // 20. Невиллет (Neuvillette_ID) -> Интеллект (3)
        // ===========================================================================
        // --- БАЗОВЫЕ СПОСОБНОСТИ ---
        call SpellData.create(NeuvilletteQ_ID, 5, 2, 3, NeuvilletteQ_DamageIntBase, NeuvilletteQ_DamageIntStep, NeuvilletteQ_DamageStaticBase, NeuvilletteQ_DamageStaticStep, T_Rad(NeuvilletteQ_DamageAoe) + T_CastAuto(NeuvilletteQ_CastTime, NeuvilletteQ_IsInvul), T_Bonus("Lv. 35", "Applies Water debuff")).setDecor(T_Decor(NeuvilletteQ_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_245_NeuvilletteW_ID takes nothing returns nothing
        call SpellData.create(NeuvilletteW_ID, 5, 1, 3, NeuvilletteW_DamageIntBase, NeuvilletteW_DamageIntStep, NeuvilletteW_Damage2StaticBase, NeuvilletteW_Damage2StaticStep, T_Rad(NeuvilletteW_DamageAoe) + T_CastAuto(NeuvilletteW_CastTime, NeuvilletteW_IsInvul), "").setDecor(T_Decor(NeuvilletteW_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_246_NeuvilletteE_ID takes nothing returns nothing
        call SpellData.create(NeuvilletteE_ID, 5, 2, 3, NeuvilletteE_DamageIntBase, NeuvilletteE_DamageIntStep, HeroE_StaticDamage, 0.0, T_PropS("Radius", "<L:" + FormatInt(NeuvilletteE_DamageAoeBase) + "/" + FormatInt(NeuvilletteE_DamageAoeBase+NeuvilletteE_DamageAoeStep) + "/" + FormatInt(NeuvilletteE_DamageAoeBase+NeuvilletteE_DamageAoeStep*2) + "/" + FormatInt(NeuvilletteE_DamageAoeBase+NeuvilletteE_DamageAoeStep*3) + "/" + FormatInt(NeuvilletteE_DamageAoeBase+NeuvilletteE_DamageAoeStep*4) + ">") + T_DurAuto(NeuvilletteE_Duration, NeuvilletteE_IsInvul) + T_Dur("Damage Interval", NeuvilletteE_DamageInterval) + T_PropS("Slow", "<L:" + FormatInt(NeuvilletteE_SlowBase) + "/" + FormatInt(NeuvilletteE_SlowBase+NeuvilletteE_SlowAdd) + "/" + FormatInt(NeuvilletteE_SlowBase+NeuvilletteE_SlowAdd*2) + "/" + FormatInt(NeuvilletteE_SlowBase+NeuvilletteE_SlowAdd*3) + "/" + FormatInt(NeuvilletteE_SlowBase+NeuvilletteE_SlowAdd*4) + ">% for " + FormatInt(NeuvilletteE_SlowDuration) + " sec") + T_Element(2), "").setDecor(T_Decor(NeuvilletteE_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_247_NeuvilletteR_ID takes nothing returns nothing
        call SpellData.createSimple(NeuvilletteR_ID, 5, 2, 3, NeuvilletteR_DamageIntBase, NeuvilletteR_DamageIntStep, T_Rad(NeuvilletteR_DamageAoe) + T_CastDurationAuto(NeuvilletteR_CastTime, NeuvilletteR_IsInvul, NeuvilletteR_Duration, false) + T_Dur("Damage Interval", NeuvilletteR_DamageInterval) + T_Push(NeuvilletteR_PushRange) + T_PropS("Damage Resistance", FormatInt(NeuvilletteR_ChannelResist) + "% while the beam fires"),T_Bonus("Lv. 35", "Applies Water debuff")).setDecor(T_Decor(NeuvilletteR_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_248_NeuvilletteT_ID takes nothing returns nothing
        call SpellData.createSimple(NeuvilletteT_ID, 1, 2, 3, NeuvilletteT_DamageIntBase, 0.0, T_Prop("Pillars", NeuvilletteT_PillarsCount) + T_Cast(0.70) + T_Prop("Pillar Radius", NeuvilletteT_DamageAoePillar) + T_Prop("Search Area", NeuvilletteT_DamageAoe) + T_DurAuto(NeuvilletteT_Duration, NeuvilletteT_IsInvul) + T_Slow(NeuvilletteT_Slow, NeuvilletteT_Duration) + T_PropS("R CD Reduction", FormatInt(NeuvilletteT_ReduceRCd_Sec) + " sec") + T_Element(2), "").setDecor(T_Decor(NeuvilletteT_DecorDamage)).setPreviewChannel()
    endfunction

    function WOS_UTB_Init_249_NeuvilletteF_ID takes nothing returns nothing
        call SpellData.createUtility(NeuvilletteF_ID, 1, "Damage Increase: +" + FormatInt(NeuvilletteF_DamageAdd) + "%", T_Bonus("Lv. " + I2S(NeuvilletteF_LifestealLevel) + " Grade", FormatInt(NeuvilletteF_Lifesteal) + "% Lifesteal against targets with a Water debuff") + T_Bonus("Lv. 35 Grade", "+" + FormatInt(NeuvilletteF_DamageAdd35) + "% Damage (Total " + FormatInt(NeuvilletteF_DamageAdd + NeuvilletteF_DamageAdd35) + "%), Lifesteal " + FormatInt(NeuvilletteF_Lifesteal35) + "%"))
    endfunction

    function WOS_UTB_Init_250_Neuvillette_ID takes nothing returns nothing
        local HeroData form
        // --- РЕГИСТРАЦИЯ НАБОРА СПОСОБНОСТЕЙ ГЕРОЯ ---
        set form = HeroData.create(Neuvillette_ID, 0, NeuvilletteQ_ID, NeuvilletteW_ID, NeuvilletteE_ID, NeuvilletteR_ID, NeuvilletteT_ID, NeuvilletteF_ID, 0, 0, 0, 0)
    endfunction

    function WOS_UTB_Init_251_OkarunQ_ID takes nothing returns nothing
        
        // ===================================
        // 22. Окарун (Okarun_ID) -> Интеллект (3)
        // ===================================
        call SpellData.create(OkarunQ_ID, 5, 1, 3, OkarunQ_DamageIntBase, OkarunQ_DamageIntStep, OkarunQ_Damage2StaticBase, OkarunQ_Damage2StaticStep, T_RadExp(OkarunQ_DamageAoe, OkarunQ_DamageAoeFinal) + T_Push(OkarunQ_PushRange), "Damage increased by <L:" + I2S(R2I(OkarunQ_DamageSpeedBonusBase)) + "/" + I2S(R2I(OkarunQ_DamageSpeedBonusBase+OkarunQ_DamageSpeedBonusStep)) + "/" + I2S(R2I(OkarunQ_DamageSpeedBonusBase+OkarunQ_DamageSpeedBonusStep*2)) + "/" + I2S(R2I(OkarunQ_DamageSpeedBonusBase+OkarunQ_DamageSpeedBonusStep*3)) + "/" + I2S(R2I(OkarunQ_DamageSpeedBonusBase+OkarunQ_DamageSpeedBonusStep*4)) + ">% of Current Speed").setPreviewChannel().setPreviewDirected().setDecor("50 / 100")
    endfunction

    function WOS_UTB_Init_252_OkarunW_ID takes nothing returns nothing
        call SpellData.create(OkarunW_ID, 5, 1, 3, OkarunW_DamageIntBase, OkarunW_DamageIntStep, OkarunW_Damage2StaticBase, OkarunW_Damage2StaticStep, T_Stun(OkarunW_Stun) + T_Push(OkarunW_PushRange), "").setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_253_OkarunE_ID takes nothing returns nothing
        call SpellData.create(OkarunE_ID, 5, 2, 3, OkarunE_DamageIntBase, OkarunE_DamageIntStep, HeroE_StaticDamage, 0.0, T_Push(OkarunE_PushRange), "Damage increased by " + I2S(R2I(OkarunE_DamageSpeedBonus)) + "% of Current Speed").setPreviewChannel().setPreviewDirected().setDecor("50")
    endfunction

    function WOS_UTB_Init_254_OkarunR_ID takes nothing returns nothing
        call SpellData.createSimple(OkarunR_ID, 5, 1, 3, OkarunR_DamageIntBase, OkarunR_DamageIntStep, T_Prop("Dash Range", OkarunR_Range) + T_PropS("Wind-up", FormatReal(OkarunR_PrepTime) + " sec, then a fast dash; no hit - no combo") + "Throws target " + I2S(R2I(OkarunR_PushFly)) + " units in the air and knocks back " + I2S(R2I(OkarunR_PushRange)) + " units|n" + T_Stun(OkarunR_StunFinal) + T_PropS("Iframe", "wind-up and combo, not during the dash"), "Damage increased by <L:" + I2S(R2I(OkarunR_DamageSpeedBonusBase)) + "/" + I2S(R2I(OkarunR_DamageSpeedBonusBase+OkarunR_DamageSpeedBonusStep)) + "/" + I2S(R2I(OkarunR_DamageSpeedBonusBase+OkarunR_DamageSpeedBonusStep*2)) + "/" + I2S(R2I(OkarunR_DamageSpeedBonusBase+OkarunR_DamageSpeedBonusStep*3)) + "/" + I2S(R2I(OkarunR_DamageSpeedBonusBase+OkarunR_DamageSpeedBonusStep*4)) + ">% of Current Speed").setPreviewChannel().setPreviewDirected().setDecor("25")
    endfunction

    function WOS_UTB_Init_255_OkarunT_ID takes nothing returns nothing
        call SpellData.createSimple(OkarunT_ID, 1, 1, 3, OkarunT_DamageIntBase, 0.0, T_Rad(OkarunT_DamageAoe) + T_Slow(OkarunT_Slow, OkarunT_SlowDuration) + "Movement Speed: " + FormatReal(OkarunT_MoveSpeed) + " (fixed; does not decay) for " + FormatReal(OkarunT_Buff_Duration) + " sec|n" + T_PropS("Ram (while buffed)", "enemies within " + FormatInt(OkarunT_PushAoe) + " are knocked " + FormatInt(OkarunT_PushRange) + " to the side and take Intelligence x " + FormatReal(OkarunT_PushDamageInt) + " magic damage (once per " + FormatReal(OkarunT_PushInterval) + " sec per enemy)"), "").setPreviewChannel().setPreviewDirected().setDecor("100").addMech(T_Invul(3))
    endfunction

    function WOS_UTB_Init_256_OkarunF_ID takes nothing returns nothing
        call SpellData.createUtility(OkarunF_ID, 1, "Passive|nRunning builds up total Movement Speed up to " + FormatInt(OkarunF_MaxSpeed0) + "/" + FormatInt(OkarunF_MaxSpeed1) + "/" + FormatInt(OkarunF_MaxSpeed2) + "/" + FormatInt(OkarunF_MaxSpeed3) + "/" + FormatInt(OkarunF_MaxSpeed4) + " at Hero Lv. 6/12/18/25/35|nAccelerates by " + FormatReal(OkarunF_AddSpeedPercentPerSec) + "% per sec|nDecelerates by " + FormatReal(OkarunF_DecreaseSpeedPercentPerSec) + "% per tick when stopped", "")
    endfunction

    function WOS_UTB_Init_257_Okarun_ID takes nothing returns nothing
        local HeroData form
        
        set form = HeroData.create(Okarun_ID, 0, OkarunQ_ID, OkarunW_ID, OkarunE_ID, OkarunR_ID, OkarunT_ID, OkarunF_ID, 0, 0, 0, 0)
    endfunction

    function WOS_UTB_Init_258_InoriQ_ID takes nothing returns nothing
        
        // ===================================
        // 23. Инори (Inori_ID) -> Интеллект (3)
        // ===================================
        call SpellData.create(InoriQ_ID, 5, 2, 3, InoriQ_DamageIntBase, InoriQ_DamageIntStep, InoriQ_Damage2StaticBase, InoriQ_Damage2StaticStep, T_Rad(InoriQ_DamageAoe) + T_PropS("Damage Resistance", FormatInt(InoriFQ_ChannelResist) + "% during the cast (F mode)"), "").setPreviewChannel().setPreviewDirected().setDecor("25 / 50")
    endfunction

    function WOS_UTB_Init_259_InoriW_ID takes nothing returns nothing
        call SpellData.create(InoriW_ID, 5, 2, 3, InoriW_DamageIntBase, InoriW_DamageIntStep, InoriW_DamageStaticBase, InoriW_DamageStaticStep, "Enemy Target: Stuns for " + FormatReal(InoriW_Stun) + " sec|nAlly Target: Heals for Intelligence x <L:" + FormatReal(InoriW_HealBaseInt) + "/" + FormatReal(InoriW_HealBaseInt+InoriW_HealStepInt) + "/" + FormatReal(InoriW_HealBaseInt+InoriW_HealStepInt*2) + "/" + FormatReal(InoriW_HealBaseInt+InoriW_HealStepInt*3) + "/" + FormatReal(InoriW_HealBaseInt+InoriW_HealStepInt*4) + "> + <L:" + FormatReal(InoriW_HealBaseStatic) + "/" + FormatReal(InoriW_HealBaseStatic+InoriW_HealStaticStep) + "/" + FormatReal(InoriW_HealBaseStatic+InoriW_HealStaticStep*2) + "/" + FormatReal(InoriW_HealBaseStatic+InoriW_HealStaticStep*3) + "/" + FormatReal(InoriW_HealBaseStatic+InoriW_HealStaticStep*4) + "> over 7.5 sec|nCooldown starts after healing ends", T_Bonus("Lv. 35", "Ally-target healing: +Intelligence x " + FormatReal(InoriW_Heal35BonusInt) + ". Allies within " + I2S(R2I(InoriW_Heal35Aoe)) + " of the target are healed for " + I2S(R2I(InoriW_Heal35Share * 100)) + "% of it")).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_260_InoriE_ID takes nothing returns nothing
        local string resistance = FormulaList(0, 0.0, 0.0, InoriE_ResistPerRank, InoriE_ResistPerRank, 5)
        local string healing = FormulaList(0, 0.0, 0.0, InoriE_HealAmpBase, InoriE_HealAmpStep, 5)
        local string maxResistance = FormatReal(InoriE_ResistPerRank * 5)
        local string maxHealing = FormatReal(InoriE_HealAmpBase + InoriE_HealAmpStep * 4)
        call SpellData.createUtility(InoriEAlt2_ID, 6, T_Rad(InoriE_AuraRange) + "Allies gain <L:" + resistance + "/" + maxResistance + ">% physical and magic resistance.|nInori's outgoing and incoming healing increases by <L:" + healing + "/" + maxHealing + ">%.", "").setPreviewChannel()
    endfunction

    function WOS_UTB_Init_260_InoriOffense takes nothing returns nothing
        local string penetration = FormulaList(0, 0.0, 0.0, InoriE_PenetrationPerRank, InoriE_PenetrationPerRank, 5)
        call SpellData.createUtility(InoriE_ID, 5, "Offensive Form: Inori's damage ignores up to <L:" + penetration + ">% physical and magic resistance.|nSpell lifesteal: <L:" + FormatReal(InoriE_SpellVamp1) + "/" + FormatReal(InoriE_SpellVamp2) + "/" + FormatReal(InoriE_SpellVamp3) + "/" + FormatReal(InoriE_SpellVamp4) + "/" + FormatReal(InoriE_SpellVamp5) + ">% (only damage of Inori's own abilities; items do not count)|nMana Ascension: penetration increases to " + FormatReal(InoriT2_ResistPenetration) + "%.", "")
    endfunction

    function WOS_UTB_Init_261_InoriR_ID takes nothing returns nothing
        call SpellData.createUtility(InoriR_ID, 5, "Upkeep: <L:10/15/20/25/30> mana per second. Ends when mana runs out.|nChannel: " + I2S(R2I(InoriR_HealTime)) + " sec (Lv. 35: " + I2S(R2I(InoriR_ChannelTime)) + " sec). Stopping the channel ends the song|n" + T_Prop("Cast Range", InoriR_CastRangeBase) + "(+" + I2S(R2I(InoriR_CastRangeStep)) + " per level)|n" + T_Rad(InoriR_HealAoe) + "Heals allies in the target area for Intelligence x <L:" + FormatReal(InoriR_HealIntBase) + "/" + FormatReal(InoriR_HealIntBase+InoriR_HealIntStep) + "/" + FormatReal(InoriR_HealIntBase+InoriR_HealIntStep*2) + "/" + FormatReal(InoriR_HealIntBase+InoriR_HealIntStep*3) + "/" + FormatReal(InoriR_HealIntBase+InoriR_HealIntStep*4) + "> + <L:" + FormatReal(InoriR_HealStaticBase) + "/" + FormatReal(InoriR_HealStaticBase+InoriR_HealStaticStep) + "/" + FormatReal(InoriR_HealStaticBase+InoriR_HealStaticStep*2) + "/" + FormatReal(InoriR_HealStaticBase+InoriR_HealStaticStep*3) + "/" + FormatReal(InoriR_HealStaticBase+InoriR_HealStaticStep*4) + "> per sec", T_Bonus("Lv. 35", "+" + I2S(R2I(InoriR_HealAoeAdd)) + " Radius. After " + I2S(R2I(InoriR_HealTime)) + " sec the zone turns red for " + I2S(R2I(InoriR_DmgBuffPhase)) + " more sec of channel: healing x" + FormatReal(InoriR_RedHealShare) + " and every " + I2S(R2I(InoriR_DmgBuffPulse)) + " sec allies inside get +" + I2S(R2I(InoriR_DmgBuffBonus)) + "% damage dealt for " + I2S(R2I(InoriR_DmgBuffDuration)) + " sec and immunity to debuffs for " + FormatReal(InoriR_ImmunityDuration) + " sec.")).setPreviewChannel().setDecor("40")
    endfunction

    function WOS_UTB_Init_262_InoriT_ID takes nothing returns nothing
        call SpellData.createSimple(InoriT_ID, 1, 2, 3, InoriT_DamageIntBase, 0.0, T_Rad(InoriT_DamageAoe) + "(Max " + I2S(R2I(InoriT_DamageMaxAoe)) + ")|n" + T_Root(InoriT_RootTime) + "|nFinal wave: root in " + I2S(R2I(InoriT_WaveRange)) + " range|nBeams: Intelligence x " + FormatReal(InoriT2_DamageIntBase) + ", " + I2S(R2I(InoriT2_DamageAoeBeam)) + " radius|nVirus: -80% healing, -60% mana restoration", "").setPreviewChannel().addMech(T_Invul(InoriT_CastTime))
    endfunction

    function WOS_UTB_Init_263_InoriF_ID takes nothing returns nothing
        call SpellData.createUtility(InoriF_ID, 1, "Dashes forward " + I2S(R2I(InoriF_PushRange)) + " units|nReduces Q Cooldown by " + I2S(R2I(InoriF_QCdCut)) + " sec (both forms)", T_Bonus("Lv. " + I2S(InoriF_ShardLevel), "Offensive Form / T2: fires one crystal at each visible enemy encountered within " + I2S(R2I(InoriF_ShardRange)) + " range during the dash. Intelligence x" + FormatReal(InoriF_ShardInt) + " magic damage each") + T_Bonus("Lv. " + I2S(InoriF_StunLevel), "The next basic attack stuns the target for " + FormatReal(InoriF_StunTime) + " sec")).setPreviewChannel()
    endfunction

    function WOS_UTB_Init_264_InoriG_ID takes nothing returns nothing
        call SpellData.createUtility(InoriG_ID, 1, "Opens the form menu: Support Form (start) or Offensive Form|nSupport: base Q/W/R, allied E aura, T = Apocalypse Virus|nOffensive: Q/W/R become Resonant Spear / Twin Crystal Strike / Resonant Slice, E grants Inori resistance penetration and spell lifesteal, T = Mana Ascension, crystal attacks|nCannot be changed during Mana Ascension", "").setPreviewChannel()
    endfunction

    function WOS_UTB_Init_265_InoriT2_ID takes nothing returns nothing
        call SpellData.createSimple(InoriT2_ID, 1, 2, 3, InoriT2_DamageIntBase, 0.0, T_Prop("Beam Radius", InoriT2_DamageAoeBeam) + T_Dur("Duration", InoriT2_Duration), T_Bonus("Offensive Form", "Inori's damage ignores up to " + FormatReal(InoriT2_ResistPenetration) + "% physical and magic resistance.")).setPreviewChannel().setDecor("50").addMech(T_Invul(InoriT_CastTime))
    endfunction

    function WOS_UTB_Init_266_InoriQ2_ID takes nothing returns nothing
        
        call SpellData.create(InoriQ2_ID, 5, 2, 3, InoriEQ_DamageIntBase, InoriEQ_DamageIntStep, InoriEQ_Damage2StaticBase, InoriEQ_Damage2StaticStep, T_Rad(InoriEQ_DamageAoe) + T_Cast(InoriEQ_CastTime) + T_Stun(InoriEQ_Stun), T_Bonus("Push", "Enemies are pushed no farther than " + FormatReal(InoriEQ_PushBase) + " / " + FormatReal(InoriEQ_PushBase + InoriEQ_PushStep) + " / " + FormatReal(InoriEQ_PushBase + InoriEQ_PushStep * 2) + " / " + FormatReal(InoriEQ_PushBase + InoriEQ_PushStep * 3) + " / " + FormatReal(InoriEQ_PushBase + InoriEQ_PushStep * 4) + " range from Inori's position.")).setPreviewChannel().setPreviewDirected().setDecor("110")
    endfunction

    function WOS_UTB_Init_267_InoriW2_ID takes nothing returns nothing
        call SpellData.create(InoriW2_ID, 5, 2, 3, InoriEW_DamageIntBase, InoriEW_DamageIntStep, InoriEW_DamageStaticBase, InoriEW_DamageStaticStep, T_Cast(InoriEW_Windup) + T_Stun(InoriEW_Stun), "").setPreviewChannel().setPreviewDirected().setDecor("50")
    endfunction

    function WOS_UTB_Init_268_InoriER_ID takes nothing returns nothing
        call SpellData.createSimple(InoriER_ID, 5, 2, 3, InoriER_DamageIntBase, InoriER_DamageIntStep, T_Rad(InoriER_DamageAoe), "").setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_269_InoriQ3_ID takes nothing returns nothing
        call SpellData.create(InoriQ3_ID, 1, 2, 3, InoriTQ_DamageIntBase, InoriTQ_DamageIntStep, InoriTQ_Damage2StaticBase, InoriTQ_Damage2StaticStep, T_Rad(InoriTQ_DamageAoe) + T_Stun(InoriTQ_Stun), "").setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_270_InoriW3_ID takes nothing returns nothing
        call SpellData.create(InoriW3_ID, 1, 2, 3, InoriTW_DamageIntBase, InoriTW_DamageIntStep, InoriTW_DamageStaticBase, InoriTW_DamageStaticStep, T_Rad(InoriTW_DamageAoe) + T_Stun(InoriTW_Stun), "").setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_271_InoriR2_ID takes nothing returns nothing
        call SpellData.createSimple(InoriR2_ID, 5, 2, 3, InoriR2_DamageIntBase, InoriR2_DamageIntStep, T_Rad(InoriR2_DamageAoe) + "(Grows by " + I2S(R2I(InoriR2_DamageAoeAdd)) + ")|n" + T_Stun(InoriR2_Stun), "").setPreviewChannel().setPreviewDirected().setDecor("100").addMech(T_PropS("Shield", "Shielded for 2.22 sec. Can be pierced."))
    endfunction

    function WOS_UTB_Init_272_Inori_ID takes nothing returns nothing
        local HeroData form
        
        set form = HeroData.create(Inori_ID, 0, InoriQ_ID, InoriW_ID, InoriE_ID, InoriR_ID, InoriT_ID, InoriF_ID, InoriG_ID, InoriT2_ID, InoriQ2_ID, InoriW2_ID)
        call form.addExtra(InoriER_ID, InoriQ3_ID, InoriW3_ID, InoriR2_ID, InoriE2_ID, InoriEAlt2_ID, 0, 0, 0, 0)
    endfunction

    function WOS_UTB_Init_273_KenjakuQ_ID takes nothing returns nothing
        
        // ===================================
        // 24. Кендзяку (Kenjaku_ID) -> Интеллект (3)
        // ===================================
        call SpellData.createUtility(KenjakuQ_ID, 5, "Heal: Intelligence x <L:" + FormatReal(KenjakuQ_HealIntBase) + "/" + FormatReal(KenjakuQ_HealIntBase+KenjakuQ_HealIntStep) + "/" + FormatReal(KenjakuQ_HealIntBase+KenjakuQ_HealIntStep*2) + "/" + FormatReal(KenjakuQ_HealIntBase+KenjakuQ_HealIntStep*3) + "/" + FormatReal(KenjakuQ_HealIntBase+KenjakuQ_HealIntStep*4) + "> + " + FormatReal(KenjakuQ_HealStaticBase) + " over " + FormatReal(KenjakuQ_Duration) + " sec|nReduces Q3/W3/E3 cooldowns by " + FormatReal(KenjakuQ_ReduceQ3W3E3_CD) + " sec", T_Bonus("Lv. 25", "Heal increased by Intelligence x " + FormatReal(KenjakuQ_HealInt25lvlBonus) + " and reduces cooldowns by additional " + FormatReal(KenjakuQ_Reduce25lvlBonusQ3W3E3_CD) + " sec")).setPreviewChannel()
    endfunction

    function WOS_UTB_Init_274_KenjakuW_ID takes nothing returns nothing
        call SpellData.create(KenjakuW_ID, 5, 1, 3, KenjakuW_DamageIntBase, KenjakuW_DamageIntStep, KenjakuW_DamageStaticBase, KenjakuW_DamageStaticStep, T_Stun(KenjakuW_StunForPunch), "").setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_275_KenjakuE_ID takes nothing returns nothing
        call SpellData.create(KenjakuE_ID, 5, 2, 3, KenjakuE_DamageIntBase, KenjakuE_DamageIntStep, KenjakuE_Damage2StaticBase + HeroE_StaticDamage, KenjakuE_Damage2StaticStep, T_Rad(KenjakuE_DamageAoe) + T_Slow(KenjakuE_SlowPercent, KenjakuE_SlowTime), "").setPreviewChannel().setDecor("40").addMech(T_Invul(KenjakuE_DurationBase + 0.27))
    endfunction

    function WOS_UTB_Init_276_KenjakuR_ID takes nothing returns nothing
        call SpellData.createUtility(KenjakuR_ID, 5, "Summons up to 4 pillars|nPillar Duration: <L:" + FormatReal(KenjakuR_ColumnBase) + "/" + FormatReal(KenjakuR_ColumnBase+KenjakuR_ColumnStep) + "/" + FormatReal(KenjakuR_ColumnBase+KenjakuR_ColumnStep*2) + "/" + FormatReal(KenjakuR_ColumnBase+KenjakuR_ColumnStep*3) + "/" + FormatReal(KenjakuR_ColumnBase+KenjakuR_ColumnStep*4) + "> sec|nBarrier Duration: <L:" + FormatReal(KenjakuR_BarrierBase) + "/" + FormatReal(KenjakuR_BarrierBase+KenjakuR_BarrierStep) + "/" + FormatReal(KenjakuR_BarrierBase+KenjakuR_BarrierStep*2) + "/" + FormatReal(KenjakuR_BarrierBase+KenjakuR_BarrierStep*3) + "/" + FormatReal(KenjakuR_BarrierBase+KenjakuR_BarrierStep*4) + "> sec|nCooldown starts after ability ends", "").setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_277_KenjakuT_ID takes nothing returns nothing
        call SpellData.createSimple(KenjakuT_ID, 1, 2, 3, KenjakuT_DamageIntBase, 0.0, T_Rad(KenjakuT_DamageAoe) + T_DurationInvul(3.42) +T_Slow(KenjakuT_SlowPercent, KenjakuT_SlowTime), "").setPreviewChannel().setPreviewDirected().setDecor("100")
    endfunction

    function WOS_UTB_Init_278_KenjakuF_ID takes nothing returns nothing
        call SpellData.createUtility(KenjakuF_ID, 1, T_Rad(KenjakuF2_Aoe) + "Activation Time: " + FormatReal(KenjakuF2_CastTime) + " sec|nSeal Duration: " + FormatReal(KenjakuF2_SealTime) + " sec", "").setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_279_KenjakuF2_ID takes nothing returns nothing
        call SpellData.createUtility(KenjakuF2_ID, 1, "", "").setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_280_KenjakuG_ID takes nothing returns nothing
        call SpellData.createUtility(KenjakuG_ID, 1, "Toggles abilities between Base and Spirit Summons", "")
    endfunction

    function WOS_UTB_Init_281_KenjakuQ2_ID takes nothing returns nothing
        
        call SpellData.createUtility(KenjakuQ2_ID, 5, "Summons Spirit|nCost: " + I2S(KenjakuQ2_CostCurse) + " Curse Stacks|nHP: <L:" + I2S(KenjakuQ2_SummonHpBase) + "/" + I2S(KenjakuQ2_SummonHpBase+KenjakuQ2_SummonHpStep) + "/" + I2S(KenjakuQ2_SummonHpBase+KenjakuQ2_SummonHpStep*2) + "/" + I2S(KenjakuQ2_SummonHpBase+KenjakuQ2_SummonHpStep*3) + "/" + I2S(KenjakuQ2_SummonHpBase+KenjakuQ2_SummonHpStep*4) + ">", "").setPreviewChannel().setDecor("50")
    endfunction

    function WOS_UTB_Init_282_KenjakuW2_ID takes nothing returns nothing
        call SpellData.createUtility(KenjakuW2_ID, 5, "Summons Spirit|nCost: " + I2S(KenjakuW2_CostCurse) + " Curse Stacks|nHP: <L:" + I2S(KenjakuW2_SummonHpBase) + "/" + I2S(KenjakuW2_SummonHpBase+KenjakuW2_SummonHpStep) + "/" + I2S(KenjakuW2_SummonHpBase+KenjakuW2_SummonHpStep*2) + "/" + I2S(KenjakuW2_SummonHpBase+KenjakuW2_SummonHpStep*3) + "/" + I2S(KenjakuW2_SummonHpBase+KenjakuW2_SummonHpStep*4) + ">", "").setPreviewChannel().setDecor("40")
    endfunction

    function WOS_UTB_Init_283_KenjakuE2_ID takes nothing returns nothing
        call SpellData.createUtility(KenjakuE2_ID, 5, "Summons Spirit|nCost: " + I2S(KenjakuE2_CostCurse) + " Curse Stacks|nHP: <L:" + I2S(KenjakuE2_SummonHpBase) + "/" + I2S(KenjakuE2_SummonHpBase+KenjakuE2_SummonHpStep) + "/" + I2S(KenjakuE2_SummonHpBase+KenjakuE2_SummonHpStep*2) + "/" + I2S(KenjakuE2_SummonHpBase+KenjakuE2_SummonHpStep*3) + "/" + I2S(KenjakuE2_SummonHpBase+KenjakuE2_SummonHpStep*4) + ">", "").setPreviewChannel().setDecor("40")
    endfunction

    function WOS_UTB_Init_284_KenjakuQ3_ID takes nothing returns nothing
        call SpellData.create(KenjakuQ3_ID, 5, 1, 3, KenjakuQ2_DamageIntBase, KenjakuQ2_DamageIntStep, KenjakuQ2_DamageStaticBase, KenjakuQ2_DamageStaticStep, "Spirit Attack|n" + T_Rad(KenjakuQ2_DamageAoe) + T_Slow(KenjakuQ2_SlowPercent, KenjakuQ2_SlowTime), T_Bonus("Lv. 35", "+ Intelligence x " + FormatReal(Kenjaku_35lvlDamageIntCreepSpellAdd) + " Damage")).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_285_KenjakuW3_ID takes nothing returns nothing
        call SpellData.create(KenjakuW3_ID, 5, 2, 3, KenjakuW2_DamageIntBase, KenjakuW2_DamageIntStep, KenjakuW2_DamageStaticBase, KenjakuW2_DamageStaticStep, "Spirit Attack|n" + T_Rad(KenjakuW2_DamageAoe) + T_Stun(KenjakuW2_Stun), T_Bonus("Lv. 35", "+ Intelligence x " + FormatReal(Kenjaku_35lvlDamageIntCreepSpellAdd) + " Damage")).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_286_KenjakuE3_ID takes nothing returns nothing
        call SpellData.create(KenjakuE3_ID, 5, 2, 3, KenjakuE2_DamageIntBase, KenjakuE2_DamageIntStep, KenjakuE2_Damage2StaticBase, KenjakuE2_Damage2StaticStep, "Spirit Attack", T_Bonus("Lv. 35", "+ Intelligence x " + FormatReal(Kenjaku_35lvlDamageIntCreepSpellAdd) + " Damage")).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_287_KenjakuR2_ID takes nothing returns nothing
        call SpellData.createSimple(KenjakuR2_ID, 5, 2, 3, KenjakuR2_DamageIntBase, KenjakuR2_DamageIntStep, T_Rad(KenjakuR2_DamageAoe) + T_Stun(KenjakuR2_Stun), "Damage increased by Intelligence x " + FormatReal(KenjakuR2_DamageIntBonusPerCurse) + " per Curse Stack").setPreviewChannel().setPreviewDirected().setDecor("100")
    endfunction

    function WOS_UTB_Init_288_Kenjaku_ID takes nothing returns nothing
        local HeroData form
        
        set form = HeroData.create(Kenjaku_ID, 0, KenjakuQ_ID, KenjakuW_ID, KenjakuE_ID, KenjakuR_ID, KenjakuT_ID, KenjakuF_ID, KenjakuG_ID, KenjakuQ2_ID, KenjakuW2_ID, KenjakuE2_ID)
        call form.addExtra(KenjakuF2_ID, KenjakuQ3_ID, KenjakuW3_ID, KenjakuE3_ID, KenjakuR2_ID, 0, 0, 0, 0, 0)
    endfunction

    function WOS_UTB_Init_289_AlterSaberQ_ID takes nothing returns nothing
        
        // ===================================
        // 25. Альтер Сейбер (AlterSaber_ID) -> Ловкость (2)
        // ===================================
        call SpellData.create(AlterSaberQ_ID, 5, 1, 2, AlterSaberQ_DamageAgiBase, AlterSaberQ_DamageAgiStep, AlterSaberQ_Damage2StaticBase, AlterSaberQ_Damage2StaticStep, T_RadExp(AlterSaberQ_DamageAoe, AlterSaberQ_DamageAoe2) + T_Push(AlterSaberQ_PushRange) + T_PropS("Cast Time (base form)", "<L:0.39/0.36/0.33/0.30/0.27> sec"), T_Bonus("Morph", "+Attack x " + FormatReal(AlterSaberRQ_DamageAttackBonus) + " Bonus Damage")).setPreviewChannel().setPreviewDirected().setDecor("20 / 30 / 40")
    endfunction

    function WOS_UTB_Init_290_AlterSaberW_ID takes nothing returns nothing
        call SpellData.create(AlterSaberW_ID, 5, 1, 2, AlterSaberComboW_DamageAgiBase, AlterSaberComboW_DamageAgiStep, 100.0, 0.0, T_Stun(AlterSaberComboW_Stun) + T_PropS("Cast Time", "<L:0.30/0.27/0.24/0.21/0.18> sec"), "").setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_291_AlterSaberE_ID takes nothing returns nothing
        call SpellData.create(AlterSaberE_ID, 5, 2, 2, AlterSaberE_DamageAgiBase, AlterSaberE_DamageAgiStep, AlterSaberE_Damage2StaticBase, AlterSaberE_Damage2StaticStep, "Buff Duration: 1.5 sec|n" + T_Prop("Beam Radius", AlterSaberE_DamageAoe) + T_Prop("Beam Range", AlterSaberE_Mag_Range) + " (Magical Damage)|n" + T_Prop("Melee Dash Range", AlterSaberE_RangeCheck) + " (Physical Damage)", "").setPreviewChannel()
    endfunction

    function WOS_UTB_Init_292_AlterSaberR_ID takes nothing returns nothing
        call SpellData.createUtility(AlterSaberR_ID, 5, "Morph Duration: <L:" + I2S(AlterSaberR_DurationBase) + "/" + I2S(AlterSaberR_DurationBase+AlterSaberR_DurationStep) + "/" + I2S(AlterSaberR_DurationBase+AlterSaberR_DurationStep*2) + "/" + I2S(AlterSaberR_DurationBase+AlterSaberR_DurationStep*3) + "/" + I2S(AlterSaberR_DurationBase+AlterSaberR_DurationStep*4) + "> sec|n" + T_Dur("Transformation", AlterSaberR_MorphTime), "").setPreviewChannel().setDecor("50")
    endfunction

    function WOS_UTB_Init_293_AlterSaberT_ID takes nothing returns nothing
        call SpellData.createSimple(AlterSaberT_ID, 1, 2, 2, AlterSaberT_DamageAgiBase, 0.0, T_Rad(AlterSaberT_DamageAoe), T_Bonus("Mana Burn", FormatReal(AlterSaberF_ManaToT) + "% of the mana burned by F (passive On) is stored and added to the next T damage. The stored bonus is shown on the T button and resets after T.")).setPreviewChannel().setPreviewDirected().setDecor("100")
    endfunction

    function WOS_UTB_Init_294_AlterSaberF_ID takes nothing returns nothing
        call SpellData.createUtility(AlterSaberF_ID, 1, "Toggle (F)|nAlways: " + FormatReal(AlterSaberF_DamageFromCurrentMana) + "% Current Mana as bonus attack damage|nOn: each hit also burns " + FormatReal(AlterSaberF_ManaBurnBase) + "% Current Mana (" + FormatReal(AlterSaberF_ManaBurnMorph) + "% in R form) and deals x" + FormatReal(AlterSaberF_BurnDamageMultiplier) + " of the burned mana as bonus damage; " + FormatReal(AlterSaberF_ManaToT) + "% of the burned mana is added to the next T damage", "Hero Lv. 35: attacks reduce Q cooldown by 1 sec")
    endfunction

    function WOS_UTB_Init_295_AlterSaberG_On takes nothing returns nothing
        call SpellData.createUtility(AlterSaberG_On_ID, 1, "ON|nNext ready attack deals bonus magic damage. Q can spend the charge for 75% of that damage as physical damage.|nPress G to turn Off.", "")
    endfunction

    function WOS_UTB_Init_295_AlterSaberG_Off takes nothing returns nothing
        call SpellData.createUtility(AlterSaberG_Off_ID, 1, "OFF|nPress G to enable the bonus attack and Q damage.", "")
    endfunction

    function WOS_UTB_Init_295_AlterSaberG_ID takes nothing returns nothing
        call SpellData.create(AlterSaberG_ID, 3, 2, 2, AlterSaberG_DamageAgiBase, AlterSaberG_DamageAgiStep, AlterSaberG_Damage2StaticBase, AlterSaberG_Damage2StaticStep, "Cooldown: <L:" + I2S(R2I(AlterSaberG_CD_Base)) + "/" + I2S(R2I(AlterSaberG_CD_Base-AlterSaberG_CD_Step)) + "/" + I2S(R2I(AlterSaberG_CD_Base-AlterSaberG_CD_Step*2)) + "> sec", "")
    endfunction

    function WOS_UTB_Init_296_AlterSaberW2_ID takes nothing returns nothing
        call SpellData.create(AlterSaberW2_ID, 5, 2, 2, AlterSaberW2_DamageAgiBase, AlterSaberW2_DamageAgiStep, AlterSaberW2_Damage2StaticBase, AlterSaberW2_Damage2StaticStep, T_Rad(AlterSaberW2_DamageAoe), "").setPreviewChannel().setPreviewDirected().setDecor("50")
    endfunction

    function WOS_UTB_Init_297_AlterSaberRR_ID takes nothing returns nothing
        call SpellData.createSimple(AlterSaberRR_ID, 5, 1, 2, AlterSaberRR_DamageAgiBase, AlterSaberRR_DamageAgiStep, T_Rad(AlterSaberRR_Aoe) + T_Dur("Area Duration", AlterSaberRR_Time) + T_Dur("Root Duration", AlterSaberRR_RootDurationBase), "").setPreviewChannel().setDecor("50")
    endfunction

    function WOS_UTB_Init_298_AlterSaberComboE_ID takes nothing returns nothing
        call SpellData.createSimple(AlterSaberComboE_ID, 5, 1, 2, AlterSaberComboE_DamageAgiBase, AlterSaberComboE_DamageAgiStep, T_Rad(AlterSaberComboE_Aoe), "").setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_299_AlterSaber_ID takes nothing returns nothing
        local HeroData form
        
        set form = HeroData.create(AlterSaber_ID, 0, AlterSaberQ_ID, AlterSaberW_ID, AlterSaberE_ID, AlterSaberR_ID, AlterSaberT_ID, AlterSaberF_ID, AlterSaberG_ID, AlterSaberW2_ID, AlterSaberRR_ID, AlterSaberComboE_ID)
    endfunction

    function WOS_UTB_Init_300_RaidenQ_ID takes nothing returns nothing
        
        // ===========================================================================
        // 26. Райдэн (Raiden_ID) -> Ловкость (2)
        // ===========================================================================
        // --- БАЗОВАЯ ФОРМА (Form 0) ---
        call SpellData.create(RaidenQ_ID, 5, 1, 2, RaidenQ_DamageAgiBase, RaidenQ_DamageAgiStep, RaidenQ_Damage2StaticBase, RaidenQ_Damage2StaticStep, T_Rad(RaidenQ_DamageAoe) + T_CastAuto(RaidenQ_CastTime, RaidenQ_IsInvul) + T_Stun(RaidenQ_StunTime) + T_Push(RaidenQ_PushRange), T_Bonus("Passive Synergy", "Each slash counts as a basic attack for Thunder Blade (G)") + T_Bonus("Morph (T)", "Piercing Dash dealing Magic Damage (+Agility x " + FormatReal(RaidenTQ_DamageAgiBonus) + ")") + T_Bonus("Morph (TT)", "Piercing Dash dealing Magic Damage (+Agility x " + FormatReal(RaidenTTQ_DamageAgiBonus) + ")")).setDecor(T_Decor(RaidenQ_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_301_RaidenW_ID takes nothing returns nothing
        call SpellData.createUtility(RaidenW_ID, 5, T_PropS("|cff33ccffAttack Bonus Damage", "Agility x <L:" + FormatReal(RaidenW_DamageAgiBase) + "/" + FormatReal(RaidenW_DamageAgiBase+RaidenW_DamageAgiStep) + "/" + FormatReal(RaidenW_DamageAgiBase+RaidenW_DamageAgiStep*2) + "/" + FormatReal(RaidenW_DamageAgiBase+RaidenW_DamageAgiStep*3) + "/" + FormatReal(RaidenW_DamageAgiBase+RaidenW_DamageAgiStep*4) + "> + " + FormatReal(RaidenW_Damage2StaticBase*2)) + T_PropS("|cff33ccffSpell Bonus Damage", "Agility x <L:" + FormatReal(RaidenTW_DamageAgiBase) + "/" + FormatReal(RaidenTW_DamageAgiBase+RaidenTW_DamageAgiStep) + "/" + FormatReal(RaidenTW_DamageAgiBase+RaidenTW_DamageAgiStep*2) + "/" + FormatReal(RaidenTW_DamageAgiBase+RaidenTW_DamageAgiStep*3) + "/" + FormatReal(RaidenTW_DamageAgiBase+RaidenTW_DamageAgiStep*4) + "> + " + FormatReal(RaidenW_Damage2StaticBase)) + T_Dur("Duration", RaidenW_Duration) + T_PropS("Bonus Movement Speed", FormatInt((RaidenW_MoveSpeedBonus - 1.0) * 100.0) + "%") + T_PropS("Mana Restore", FormatInt(RaidenW_ManaRestore) + "% Max Mana over " + FormatInt(RaidenW_ManaRestoreSec) + " sec"), T_Bonus("Synergy (G)", "Reduces required attacks for Thunder Blade to 2") + T_Bonus("Morph (T)", "Converts into periodic AoE lightning strikes") + T_Bonus("Morph (TT)", "+Agility x " + FormatReal(RaidenTTW_DamageAgiBonus) + " Lightning Dmg, " + FormatInt(RaidenTTW_DamageAoeCheck) + " Radius and chaotic Arena Strikes") + T_Bonus("Hero Lv. 35", "Hits apply Lightning") + T_Bonus("Special", "Buff ends immediately upon entering Morph")).setDecor(T_Decor(RaidenW_DecorDamage)).setCdAfterDuration(true).setPreviewChannel()
    endfunction

    function WOS_UTB_Init_302_RaidenE_ID takes nothing returns nothing
        call SpellData.create(RaidenE_ID, 5, 2, 2, RaidenE_DamageAgiBase, RaidenE_DamageAgiStep, RaidenE_Damage2StaticBase, RaidenE_Damage2StaticStep, T_Rad(RaidenE_DamageAoe) + T_CastAuto(RaidenE_CastTime, RaidenE_IsInvul) + T_Slow(RaidenE_Slow, RaidenE_Duration) + T_Push(RaidenE_PushRange), T_PropS("Iframe", "during Morph (T)") + T_Bonus("Morph (T)", "Shadow barrage (Radius " + FormatInt(RaidenTE_DamageAoe) + ", +Agility x " + FormatReal(RaidenTE_DamageAgiBonus) + " Dmg)") + T_Bonus("Morph (TT)", "Cataclysmic cleave (+Agility x " + FormatReal(RaidenTTE_DamageAgiBonus) + " Dmg) revealing 3000 range")).setDecor(T_Decor(RaidenE_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_303_RaidenR_ID takes nothing returns nothing
        call SpellData.create(RaidenR_ID, 5, 2, 2, RaidenR_DamageAgiBase, RaidenR_DamageAgiStep, RaidenR_Damage2StaticBase, RaidenR_Damage2StaticStep, T_Rad(RaidenR_DamageAoe) + T_CastAuto(RaidenR_CastTime, RaidenR_IsInvul) + T_Stun(RaidenR_StunTime), T_Bonus("Morph (T)", "Stun increased to " + FormatReal(RaidenTR_StunTime) + " sec (+Agility x " + FormatReal(RaidenTR_DamageAgiBonus) + " Dmg)") + T_Bonus("Morph (TT)", "Cursor-guided strike with teleport, " + FormatReal(RaidenTTR_StunTime) + " sec Stun (+Agility x " + FormatReal(RaidenTTR_DamageAgiBonus) + " Dmg)")).setDecor(T_Decor(RaidenR_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_304_RaidenT_ID takes nothing returns nothing
        call SpellData.createUtility(RaidenT_ID, 1, T_CastDurationAuto(RaidenT_CastTime, RaidenT_IsInvul, RaidenT_Duration, RaidenT_IsInvul) + T_Dur("Cooldown Reduction (W/E/R)", RaidenTT_RemoveCd) + T_Prop("Bonus Attack Damage", RaidenT_AdditionalDmg) + T_PropS("Bonus Attack Speed", "+30%") + T_PropS("Mana Restore Per Hit", FormatReal(RaidenT_AddManaPerHit) + "% Max Mana") + T_PropS("Resist While Transforming", FormatReal(Raiden_MorphResist) + "%"), T_Bonus("Morph", "Converts attacks to Magic, enhances basic abilities") + T_Bonus("Requirement (TT)", "Unlocks True God Ascension at Hero Level 35")).setPreviewChannel()
    endfunction

    function WOS_UTB_Init_305_RaidenTT_ID takes nothing returns nothing
        call SpellData.createUtility(RaidenTT_ID, 1, T_CastAuto(RaidenTT_CastTime, RaidenTT_IsInvul) + T_Dur("Duration Bonus", RaidenTT_AddDuration) + T_PropS("Q Cooldown", "Instantly resets to 0 sec") + T_Dur("Cooldown Reduction (W/E/R)", RaidenTT_RemoveCd) + T_PropS("Resist While Transforming", FormatReal(Raiden_MorphResist) + "%") + "Attack Range: +" + I2S(R2I(RaidenTT_AttackRangeBonus)) + "|n", T_Bonus("True God", "Removes T's +50 attack damage. Extends Morph, resets Q cooldown and ascends abilities to God tier")).setPreviewChannel()
    endfunction

    function WOS_UTB_Init_306_RaidenF_ID takes nothing returns nothing
        call SpellData.createUtility(RaidenF_ID, 1, T_Slow(RaidenF_Slow, RaidenF_SlowDuration), T_Bonus("Trigger Condition", "Becomes available after Thunder Blade (G) triggers") + T_Bonus("Target", "Blink to an ally or enemy. Only enemies are slowed.") + T_Bonus("Hero Lv. 12 / 25 / 35", "Each threshold grants +" + FormatInt(RaidenF_RangePerTier) + " cast range and -" + FormatInt(RaidenF_CooldownPerTier) + " sec cooldown.")).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_307_RaidenG_ID takes nothing returns nothing
        call SpellData.createSimple(RaidenG_ID, 5, 2, 2, RaidenG_AgiDMG, 0.0, T_Prop("Trigger Attacks", RaidenG_CountAtkToTrigger), T_Bonus("Bloodlust Buff", "Grants AS and MS buff on trigger (scales at Lv. 12 / 25 / 35)") + T_Bonus("Synergy (W)", "Required attacks reduced to 2 while Eye of Judgment is active") + T_Bonus("Unlock", "Enables Thunder Step (F) for 1 use"))
    endfunction

    function WOS_UTB_Init_308_RaidenQ_ID takes nothing returns nothing
        // --- ФОРМА MUSOU SHINSETSU (Form 1) ---
        call SpellData.createAlt(RaidenQ_ID, 1, 5, 2, 2, RaidenQ_DamageAgiBase + RaidenTQ_DamageAgiBonus, RaidenQ_DamageAgiStep, RaidenQ_Damage2StaticBase, RaidenQ_Damage2StaticStep, T_Rad(RaidenQ_DamageAoe) + T_CastAuto(RaidenQ_CastTime, RaidenQ_IsInvul) + T_Stun(RaidenQ_StunTime) + T_Push(RaidenQ_PushRange), T_Bonus("Form", "|cff9933ffMusou Form|r") + T_Bonus("Mechanic", "Pierces through all enemies in the path") + T_Bonus("Morph (TT)", "Increases dash speed and damage (+Agility x " + FormatReal(RaidenTTQ_DamageAgiBonus - RaidenTQ_DamageAgiBonus) + ")")).setDecor(T_Decor(RaidenTQ_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_309_RaidenW_ID takes nothing returns nothing
        call SpellData.createAlt(RaidenW_ID, 1, 5, 2, 2, RaidenTW_DamageAgiBase, RaidenTW_DamageAgiStep, RaidenW_Damage2StaticBase, RaidenW_Damage2StaticStep, T_Rad(RaidenTW_DamageAoeCheck) + T_Dur("Duration", RaidenW_Duration) + T_Dur("Strike Interval", RaidenTW_StrikeInterval), T_Bonus("Form", "|cff9933ffMusou Form (AoE Lightning Strikes)|r") + T_Bonus("Synergy (G)", "Required attacks for G reduced to 2") + T_Bonus("Morph (TT)", "+Agility x " + FormatReal(RaidenTTW_DamageAgiBonus) + " Lightning Dmg, " + FormatInt(RaidenTTW_DamageAoeCheck) + " Radius and chaotic Arena Strikes") + T_Bonus("Hero Lv. 35", "Hits apply Lightning") + T_Bonus("Special", "Buff ends immediately when Morph expires")).setDecor(T_Decor(RaidenW_DecorDamage)).setCdAfterDuration(true).setPreviewChannel()
    endfunction

    function WOS_UTB_Init_310_RaidenE_ID takes nothing returns nothing
        call SpellData.createAlt(RaidenE_ID, 1, 5, 2, 2, RaidenE_DamageAgiBase + RaidenTE_DamageAgiBonus, RaidenE_DamageAgiStep, RaidenE_Damage2StaticBase, RaidenE_Damage2StaticStep, T_Rad(RaidenTE_DamageAoe) + T_CastDurationAuto(RaidenE_CastTime, RaidenE_IsInvul, RaidenTE_Duration, true) + T_Slow(RaidenE_Slow, RaidenE_Duration), T_Bonus("Form", "|cff9933ffMusou Form|r") + T_Bonus("Morph (TT)", "Replaces with a massive dimensional wave (+Agility x " + FormatReal(RaidenTTE_DamageAgiBonus - RaidenTE_DamageAgiBonus) + " Dmg) revealing 3000 range")).setDecor(T_Decor(RaidenTE_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_311_RaidenR_ID takes nothing returns nothing
        call SpellData.createAlt(RaidenR_ID, 1, 5, 2, 2, RaidenR_DamageAgiBase + RaidenTR_DamageAgiBonus, RaidenR_DamageAgiStep, RaidenR_Damage2StaticBase, RaidenR_Damage2StaticStep, T_Rad(RaidenR_DamageAoe) + T_CastAuto(RaidenTR_CastTime, RaidenTR_IsInvul) + T_Stun(RaidenTR_StunTime), T_Bonus("Form", "|cff9933ffMusou Form|r") + T_Bonus("Enhancement", "Stun duration doubled to " + FormatReal(RaidenTR_StunTime) + " sec") + T_Bonus("Morph (TT)", "Cursor-guided strike with teleport, Stun increased to " + FormatReal(RaidenTTR_StunTime) + " sec (+Agility x " + FormatReal(RaidenTTR_DamageAgiBonus - RaidenTR_DamageAgiBonus) + " Dmg)")).setDecor(T_Decor(RaidenTR_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_312_RaidenQ_ID takes nothing returns nothing
        // --- ФОРМА TRUE GOD (Form 2) ---
        call SpellData.createAlt(RaidenQ_ID, 2, 5, 2, 2, RaidenQ_DamageAgiBase + RaidenTTQ_DamageAgiBonus, RaidenQ_DamageAgiStep, RaidenQ_Damage2StaticBase, RaidenQ_Damage2StaticStep, T_Rad(RaidenQ_DamageAoe) + T_CastAuto(RaidenQ_CastTime, RaidenQ_IsInvul) + T_Stun(RaidenQ_StunTime) + T_Push(RaidenQ_PushRange), T_Bonus("Form", "|cffFF0000True God Form|r") + T_Bonus("Mechanic", "High-speed piercing lightning dash")).setDecor(T_Decor(RaidenTTQ_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_313_RaidenW_ID takes nothing returns nothing
        call SpellData.createAlt(RaidenW_ID, 2, 5, 2, 2, RaidenTW_DamageAgiBase + RaidenTTW_DamageAgiBonus, RaidenTW_DamageAgiStep, RaidenW_Damage2StaticBase, RaidenW_Damage2StaticStep, T_Rad(RaidenTTW_DamageAoeCheck) + T_CastAuto(RaidenTTW_CastTime, RaidenTTW_IsInvul) + T_Dur("Strike Interval", RaidenTW_StrikeInterval) + T_PropS("|cff33ccffArena Strikes", "Agility x <L:" + FormatReal(RaidenArena_DamageAgiBase) + "/" + FormatReal(RaidenArena_DamageAgiBase+RaidenArena_DamageAgiStep) + "/" + FormatReal(RaidenArena_DamageAgiBase+RaidenArena_DamageAgiStep*2) + "/" + FormatReal(RaidenArena_DamageAgiBase+RaidenArena_DamageAgiStep*3) + "/" + FormatReal(RaidenArena_DamageAgiBase+RaidenArena_DamageAgiStep*4) + "> + <L:" + FormatReal(RaidenArena_StaticBase) + "/" + FormatReal(RaidenArena_StaticBase+RaidenArena_StaticStep) + "/" + FormatReal(RaidenArena_StaticBase+RaidenArena_StaticStep*2) + "/" + FormatReal(RaidenArena_StaticBase+RaidenArena_StaticStep*3) + "/" + FormatReal(RaidenArena_StaticBase+RaidenArena_StaticStep*4) + "> Mag. Damage") + T_Dur("Duration", RaidenW_Duration) + T_PropS("Bonus Movement Speed", FormatInt((RaidenW_MoveSpeedBonus - 1.0) * 100.0) + "%"), T_Bonus("Form", "|cffFF0000True God Form|r") + T_Bonus("Synergy (G)", "Required attacks for Thunder Blade reduced to 2") + T_Bonus("Global Strike", "Rains lightning randomly across the entire arena every " + FormatReal(RaidenTTW_ArenaInterval) + " sec") + T_Bonus("Hero Lv. 35", "Hits apply Lightning") + T_Bonus("Special", "Buff ends immediately when Morph expires")).setDecor(T_Decor(RaidenTTW_ArenaDecorDamage)).setCdAfterDuration(true).setPreviewChannel()
    endfunction

    function WOS_UTB_Init_314_RaidenE_ID takes nothing returns nothing
        call SpellData.createAlt(RaidenE_ID, 2, 5, 2, 2, RaidenE_DamageAgiBase + RaidenTTE_DamageAgiBonus, RaidenE_DamageAgiStep, RaidenE_Damage2StaticBase, RaidenE_Damage2StaticStep, T_Rad(RaidenE_DamageAoe) + T_CastAuto(RaidenE_CastTime, RaidenE_IsInvul) + T_Slow(RaidenE_Slow, RaidenE_Duration) + T_Push(RaidenE_PushRange), T_Bonus("Form", "|cffFF0000True God Form|r") + T_Bonus("Mechanic", "Fires a massive dimensional wave granting vision up to 3000 range")).setDecor(T_Decor(RaidenTTE_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_315_RaidenR_ID takes nothing returns nothing
        call SpellData.createAlt(RaidenR_ID, 2, 5, 2, 2, RaidenR_DamageAgiBase + RaidenTTR_DamageAgiBonus, RaidenR_DamageAgiStep, RaidenR_Damage2StaticBase, RaidenR_Damage2StaticStep, T_Rad(RaidenR_DamageAoe * 1.15) + T_CastAuto(RaidenTTR_CastTime, RaidenTTR_IsInvul) + T_Stun(RaidenTTR_StunTime), T_Bonus("Form", "|cffFF0000True God Form|r") + T_Bonus("Cursor Control", "Reticle follows mouse cursor for 1.2 sec, then teleports Raiden to strike")).setDecor(T_Decor(RaidenTTR_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_316_Raiden_ID takes nothing returns nothing
        local HeroData form
        // --- РЕГИСТРАЦИЯ ФОРМ ГЕРОЯ (КАК У БАМБИЕТТЫ) ---
        set form = HeroData.create(Raiden_ID, 0, RaidenQ_ID, RaidenW_ID, RaidenE_ID, RaidenR_ID, RaidenT_ID, RaidenF_ID, RaidenG_ID, RaidenTT_ID, 0, 0)
    endfunction

    function WOS_UTB_Init_317_Raiden_ID takes nothing returns nothing
        local HeroData form
        set form = HeroData.create(Raiden_ID, 1, RaidenQ_ID, RaidenW_ID, RaidenE_ID, RaidenR_ID, RaidenTT_ID, RaidenF_ID, RaidenG_ID, 0, 0, 0)
    endfunction

    function WOS_UTB_Init_318_Raiden_ID takes nothing returns nothing
        local HeroData form
        set form = HeroData.create(Raiden_ID, 2, RaidenQ_ID, RaidenW_ID, RaidenE_ID, RaidenR_ID, 0, RaidenF_ID, RaidenG_ID, 0, 0, 0)
    endfunction

    function WOS_UTB_Init_319_Raiden_Morph_ID takes nothing returns nothing
        local HeroData form
        set form = HeroData.create(Raiden_Morph_ID, 2, RaidenQ_ID, RaidenW_ID, RaidenE_ID, RaidenR_ID, 0, RaidenF_ID, RaidenG_ID, 0, 0, 0)
    endfunction

    function WOS_UTB_Init_320_NatsuQ_ID takes nothing returns nothing
        
        // ===================================
        // 27. Нацу (Natsu_ID) -> Ловкость (2)
        // ===================================
        call SpellData.create(NatsuQ_ID, 5, 2, 2, NatsuQ_DamageAgiBase, NatsuQ_DamageAgiStep, NatsuQ_Damage2StaticBase, NatsuQ_Damage2StaticStep, T_Rad(NatsuQ_DamageAoe), T_Bonus("Raienryuu", "+ Agility x " + FormatReal(NatsuGQ_DamageAgiBonus) + " Damage|nEnhanced Roar: + Agility x " + FormatReal(NatsuGQ2_DamageAgiBonus) + " Damage and applies Overload")).setPreviewChannel().setPreviewDirected().setDecor("20 / 50 / 100")
    endfunction

    function WOS_UTB_Init_321_NatsuW_ID takes nothing returns nothing
        call SpellData.create(NatsuW_ID, 5, 1, 2, NatsuW_DamageAgiBase, NatsuW_DamageAgiStep, NatsuW_Damage2StaticBase, NatsuW_Damage2StaticStep, T_Push(NatsuW_PushRange) + T_Stun(NatsuW_Stun), T_Bonus("Raienryuu", "+ Agility x " + FormatReal(NatsuGW_DamageAgiBonus) + " Damage")).setPreviewChannel().setPreviewDirected().setDecor("20")
    endfunction

    function WOS_UTB_Init_322_NatsuE_ID takes nothing returns nothing
        call SpellData.create(NatsuE_ID, 5, 2, 2, NatsuE_DamageAgiBase, NatsuE_DamageAgiStep, NatsuE_Damage2StaticBase, NatsuE_Damage2StaticStep, T_Rad(NatsuE_DamageAoe) + T_Slow(NatsuE_Slow, NatsuE_Duration), T_Bonus("Raienryuu", "+ Agility x " + FormatReal(NatsuGE_DamageAgiBonus) + " Damage and applies Overload")).setPreviewChannel().setPreviewDirected().setDecor("25 / 50").addMech(T_Invul(1.02))
    endfunction

    function WOS_UTB_Init_323_NatsuR_ID takes nothing returns nothing
        call SpellData.create(NatsuR_ID, 5, 1, 2, NatsuR_DamageAgiBase, NatsuR_DamageAgiStep, NatsuR_Damage2StaticBase, NatsuR_Damage2StaticStep, T_Push(NatsuR_PushRange), T_Bonus("Raienryuu", "+ Agility x " + FormatReal(NatsuGR_DamageAgiBonus) + " Damage and Stuns for " + FormatReal(NatsuR_Stun) + " sec|nConsecutive Casts: Damage increases by " + FormatReal(NatsuR_BonusAdd) + "% (Max " + FormatReal(NatsuR_BonusMax) + "%)")).setPreviewChannel().setPreviewDirected().setDecor("10").addMech(T_PropS("Iframe", "2.7 sec (Natsu and the target)"))
    endfunction

    function WOS_UTB_Init_324_NatsuT_ID takes nothing returns nothing
        call SpellData.createSimple(NatsuT_ID, 1, 2, 2, NatsuT_DamageAgiBase, 0.0, T_Rad(NatsuT_DamageAoe) + T_Push(NatsuT_PushRange), T_Bonus("Raienryuu", "+ Agility x " + FormatReal(NatsuGT_DamageAgiBonus) + " Damage")).setPreviewChannel().setPreviewDirected().setDecor("100")
    endfunction

    function WOS_UTB_Init_325_NatsuG_ID takes nothing returns nothing
        call SpellData.createUtility(NatsuG_ID, 1, T_Rad(NatsuG_Aoe) + "Absorbs nearby fire to restore Mana. Removes only the Fire debuff from Natsu and nearby allies. Each flame absorbed or Fire debuff removed reduces ongoing Q/W/E cooldowns by " + FormatReal(NatsuG_CdReduceTime) + " sec", T_Bonus("Lv. 25", "Unlocks Raienryuu Mode (G)")).setPreviewChannel()
    endfunction

    function WOS_UTB_Init_326_NatsuG2_ID takes nothing returns nothing
        call SpellData.createUtility(NatsuG2_ID, 1, T_Dur("Duration", NatsuG_Duration) + T_Dur("Cooldown", NatsuG_Cd) + "Enters Mode Raienryuu, enhancing Q/W/E/R/T abilities", "").setPreviewChannel()
    endfunction

    function WOS_UTB_Init_327_NatsuF_ID takes nothing returns nothing
        call SpellData.createUtility(NatsuF_ID, 1, "Passive (Unlocks at Lv. " + I2S(NatsuF_LvlCheck) + ")|nActivates Flame of Emotion when an ally within " + I2S(R2I(NatsuF_AoeSearch)) + " range takes severe damage (" + FormatReal(NatsuF_AllyDamageHigh) + "% MAX HP or drops below " + FormatReal(NatsuF_AllyDamageLow) + "% HP)|n" + T_Rad(NatsuF_AoeSearch) + T_Dur("Duration", NatsuF_Duration) + T_Dur("Cooldown", NatsuF_Cd), T_Bonus("Effect", "Replaces R and T with enhanced versions and resets their cooldowns")).setPreviewChannel()
    endfunction

    function WOS_UTB_Init_328_NatsuFR_ID takes nothing returns nothing
        call SpellData.create(NatsuFR_ID, 5, 1, 2, NatsuFR_DamageAgiBase, NatsuFR_DamageAgiStep, NatsuFR_Damage2StaticBase, NatsuFR_Damage2StaticStep, T_Stun(NatsuFR_Stun), "").setPreviewChannel().setPreviewDirected().setDecor("40 / 100").addMech(T_PropS("Iframe", "up to 4 sec"))
    endfunction

    function WOS_UTB_Init_329_NatsuFT_ID takes nothing returns nothing
        call SpellData.createSimple(NatsuFT_ID, 1, 2, 2, NatsuFT_DamageAgiBase, 0.0, T_Stun(NatsuFT_Stun), "").setPreviewChannel().setPreviewDirected().setDecor("100").addMech(T_PropS("Iframe", "up to 6 sec"))
    endfunction

    function WOS_UTB_Init_330_Natsu_ID takes nothing returns nothing
        local HeroData form
        
        set form = HeroData.create(Natsu_ID, 0, NatsuQ_ID, NatsuW_ID, NatsuE_ID, NatsuR_ID, NatsuT_ID, NatsuF_ID, NatsuG_ID, NatsuG2_ID, NatsuFR_ID, NatsuFT_ID)
    endfunction

    function WOS_UTB_Init_331_KyorakuQ_ID takes nothing returns nothing
        
        // ===================================
        // 28. Кёраку (Kyoraku_ID) -> Ловкость (2)
        // ===================================
        call SpellData.create(KyorakuQ_ID, 5, 1, 2, KyorakuQ_DamageAgiBase, KyorakuQ_DamageAgiStep, KyorakuQ_Damage2StaticBase, KyorakuQ_Damage2StaticStep, T_Rad(KyorakuQ_DamageAoe), "").setPreviewChannel().setPreviewDirected().setDecor("40")
    endfunction

    function WOS_UTB_Init_332_KyorakuW_ID takes nothing returns nothing
        call SpellData.create(KyorakuW_ID, 5, 1, 2, KyorakuW_DamageAgiBase, KyorakuW_DamageAgiStep, KyorakuW_Damage2StaticBase, KyorakuW_Damage2StaticStep, T_Rad(KyorakuW_DamageAoe) + "Shadow Area: <L:" + I2S(R2I(KyorakuW_ShadowAoeBase)) + "/" + I2S(R2I(KyorakuW_ShadowAoeBase+KyorakuW_ShadowAoeStep)) + "/" + I2S(R2I(KyorakuW_ShadowAoeBase+KyorakuW_ShadowAoeStep*2)) + "/" + I2S(R2I(KyorakuW_ShadowAoeBase+KyorakuW_ShadowAoeStep*3)) + "/" + I2S(R2I(KyorakuW_ShadowAoeBase+KyorakuW_ShadowAoeStep*4)) + ">|n" + T_Prop("Shadow Duration", KyorakuW_ShadowDuration) + T_PropS("Cast Time", "<L:0.57/0.54/0.51/0.48/0.45> sec") + T_PropS("Emerge Time", "<L:0.33/0.30/0.27/0.24/0.21> sec"), T_Bonus("Effect", "Unlocks secondary shadow abilities Q2, W2, and E2") + T_Bonus("Lv. 35", "Invulnerable during the cast and emergence.")).setPreviewChannel().setPreviewDirected().setDecor("40")
    endfunction

    function WOS_UTB_Init_333_KyorakuE_ID takes nothing returns nothing
        call SpellData.create(KyorakuE_ID, 5, 2, 2, KyorakuE_DamageAgiBase, KyorakuE_DamageAgiStep, KyorakuE_Damage2StaticBase, KyorakuE_Damage2StaticStep, T_Rad(KyorakuE_DamageAoe) + T_Dur("Duration", KyorakuE_DurationBase), T_Bonus("Lv. 25", "Unlocks E2 ability.")).setPreviewChannel().setPreviewDirected().setDecor("30")
    endfunction

    function WOS_UTB_Init_334_KyorakuR_ID takes nothing returns nothing
        call SpellData.create(KyorakuR_ID, 5, 1, 2, KyorakuR_DamageAgiBase, KyorakuR_DamageAgiStep, KyorakuR_Damage2StaticBase, KyorakuR_Damage2StaticStep, T_Stun(KyorakuR_Stun), "").setPreviewChannel().addMech(T_Invul(1.45))
    endfunction

    function WOS_UTB_Init_335_KyorakuT_ID takes nothing returns nothing
        call SpellData.createUtility(KyorakuT_ID, 1, T_Rad(KyorakuT_DamageAoe), "|cfff4f8fcAct 1: Reverses " + FormatReal(KyorakuT_Dan1_Reverse * 100) + "% damage|r|n|cffff0000Act 2: Deals Agility x " + FormatReal(KyorakuT_Dan2_DamageAgi) + " Physical Damage per sec and heals " + FormatReal(KyorakuT_Dan2_KyorakuSelfHealEnter) + "% Max HP per each debuff from act 1|r|n|cFF00BFFFAct 3: Deals Agility x " + FormatReal(KyorakuT_Dan3_Dmg) + " Magical Damage per sec and drains " + FormatReal(KyorakuT_Dan3_ManaBurn) + "% Max Mana per sec|r|nFinal Act: Deals Agility x " + FormatReal(KyorakuT_DanFinal_Dmg) + " Physical Damage and stuns for " + FormatReal(KyorakuT_DanFinal_Stun) + " sec").setPreviewChannel().addMech(T_Invul(3.75))
    endfunction

    function WOS_UTB_Init_336_KyorakuF_ID takes nothing returns nothing
        call SpellData.createSimple(KyorakuF_ID, 1, 2, 2, KyorakuF_DamageAgiBase, 0.0, T_Rad(KyorakuF_DamageAoe) + T_Silence(KyorakuF_SilenceDuration), "").setPreviewChannel().setDecor("100")
    endfunction

    function WOS_UTB_Init_337_KyorakuQ2_ID takes nothing returns nothing
        call SpellData.createSimple(KyorakuQ2_ID, 5, 1, 2, KyorakuQ2_DamageAgiBase, KyorakuQ2_DamageAgiStep, "Shadow Attack", "").setPreviewChannel()
    endfunction

    function WOS_UTB_Init_338_KyorakuW2_ID takes nothing returns nothing
        call SpellData.createUtility(KyorakuW2_ID, 5, "Speed: " + I2S(R2I(KyorakuW2_Speed)) + "|n" + T_Dur("Duration", KyorakuW2_Duration), "").setPreviewChannel().addMech(T_Invul(KyorakuW2_Duration))
    endfunction

    function WOS_UTB_Init_339_KyorakuE2_ID takes nothing returns nothing
        call SpellData.create(KyorakuE2_ID, 5, 1, 2, KyorakuE2_DamageAgiBase, KyorakuE2_DamageAgiStep, KyorakuE2_Damage2StaticBase, KyorakuE2_Damage2StaticStep, T_Rad(KyorakuE2_DamageAoe) + T_Stun(KyorakuE2_Stun), "").setPreviewChannel().setPreviewDirected().addMech(T_Invul(KyorakuE2_FlyTime))
    endfunction

    function WOS_UTB_Init_340_KyorakuT4_ID takes nothing returns nothing
        call SpellData.createSimple(KyorakuT4_ID, 1, 1, 2, KyorakuT_DanFinal_Dmg, 0.0, T_Stun(KyorakuT_DanFinal_Stun), "").setPreviewChannel().setPreviewDirected().setDecor("100").addMech(T_PropS("Iframe", "until the final strike lands"))
    endfunction

    function WOS_UTB_Init_341_Kyoraku_ID takes nothing returns nothing
        local HeroData form
        
        set form = HeroData.create(Kyoraku_ID, 0, KyorakuQ_ID, KyorakuW_ID, KyorakuE_ID, KyorakuR_ID, KyorakuT_ID, KyorakuF_ID, KyorakuQ2_ID, KyorakuW2_ID, KyorakuE2_ID, KyorakuT4_ID)
        call form.addExtra(KyorakuE4_ID, 0, 0, 0, 0, 0, 0, 0, 0, 0)
    endfunction

    function WOS_UTB_Init_342_TomiokaQ_ID takes nothing returns nothing
        
        // ===================================
        // 29. Томиока Гию (Tomioka_ID) -> Ловкость (2)
        // ===================================
        call SpellData.create(TomiokaQ_ID, 5, 1, 2, TomiokaQ_DamageAgiBase, TomiokaQ_DamageAgiStep, TomiokaQ_Damage2StaticBase, TomiokaQ_Damage2StaticStep, T_Rad(TomiokaQ_DamageAoe) + T_Stun(TomiokaQ_Stun), T_Bonus("Combo W+Q", "Stun increased to " + FormatReal(TomiokaCombo_WQ_Stun) + " sec")).setPreviewChannel().setPreviewDirected().setDecor("25")
    endfunction

    function WOS_UTB_Init_343_TomiokaW_ID takes nothing returns nothing
        call SpellData.create(TomiokaW_ID, 5, 1, 2, TomiokaW_DamageAgiBase, TomiokaW_DamageAgiStep, TomiokaW_Damage2StaticBase, TomiokaW_Damage2StaticStep, T_Rad(TomiokaW_DamageAoe) + T_Push(TomiokaW_PushRange) + T_Slow(TomiokaW_Slow, TomiokaW_Duration), T_Bonus("Combo Q+W", "Knockback increased by " + I2S(R2I(TomiokaCombo_QW_PushRange)))).setPreviewChannel().setPreviewDirected().setDecor("40").addMech(T_PropS("Iframe", "up to " + FormatReal(TomiokaW_MaxDuration) + " sec (Hero Lv. " + I2S(TomiokaW_InvulHeroLevel) + "+)"))
    endfunction

    function WOS_UTB_Init_344_TomiokaE_ID takes nothing returns nothing
        call SpellData.createSimple(TomiokaE_ID, 5, 4, 4, TomiokaE_DamageAtkBase, TomiokaE_DamageAtkStep, T_PropS("E bonus", "+" + FormatInt(HeroE_StaticDamage) + " damage in total, split over the hits") + T_PropS("Hit Type", "Autoattack damage per strike; each strike can trigger attack effects") + T_Rad(TomiokaE_DamageAoe) + "Extra strike: +1 per " + I2S(Tomioka_G_EStacksPerHit) + " Flowing Water stacks|nStrikes: <L:" + I2S(TomiokaE_AtkCountBase) + "/" + I2S(IMinBJ(TomiokaE_AtkCountMax, TomiokaE_AtkCountBase+TomiokaE_AtkCountStep)) + "/" + I2S(IMinBJ(TomiokaE_AtkCountMax, TomiokaE_AtkCountBase+TomiokaE_AtkCountStep*2)) + "/" + I2S(IMinBJ(TomiokaE_AtkCountMax, TomiokaE_AtkCountBase+TomiokaE_AtkCountStep*3)) + "/" + I2S(IMinBJ(TomiokaE_AtkCountMax, TomiokaE_AtkCountBase+TomiokaE_AtkCountStep*4)) + ">", T_Bonus("Combo Q+E", "Each strike stuns for " + FormatReal(TomiokaCombo_QE_Stun) + " sec|nCombo W+E: Strikes slow by " + I2S(TomiokaCombo_WE_Slow) + "% for " + I2S(TomiokaCombo_WE_SlowDuration) + " sec")).setPreviewChannel().setPreviewDirected().setDecor("25").addMech(T_PropS("Iframe", "during the strike series"))
    endfunction

    function WOS_UTB_Init_345_TomiokaR_ID takes nothing returns nothing
        call SpellData.createSimple(TomiokaR_ID, 5, 1, 2, TomiokaR_DamageAgiBase, TomiokaR_DamageAgiStep, T_Rad(TomiokaR_DamageAoe) + "Pulls enemies towards the center (Duration: 2.62 sec)", "").setPreviewChannel().setDecor("50")
    endfunction

    function WOS_UTB_Init_346_TomiokaT_ID takes nothing returns nothing
        call SpellData.createSimple(TomiokaT_ID, 1, 2, 2, TomiokaT_DamageAgiBase, 0.0, T_Rad(TomiokaT_DamageAoe) + T_Push(350), "").setPreviewChannel().setPreviewDirected().setDecor("100").addMech(T_PropS("Iframe", "until the final strike"))
    endfunction

    function WOS_UTB_Init_347_TomiokaF_ID takes nothing returns nothing
        call SpellData.createSimple(TomiokaF_ID, 1, 2, 2, TomiokaF_DamageAgiBase, 0.0, T_Rad(TomiokaF_DamageAoe) + T_Dur("Duration", TomiokaF_Duration) + "Grants a Shield", "").setPreviewChannel().setDecor("40")
    endfunction

    function WOS_UTB_Init_348_TomiokaG_ID takes nothing returns nothing
        call SpellData.createUtility(TomiokaG_ID, 1, "Passive|nCasting spells grants stacks (Max " + I2S(Tomioka_G_AddDamageMaxStacks) + ")|n" + T_Dur("Buff Duration", Tomioka_G_BuffDuration) + "When the buff expires, loses 1 stack (never more) and the timer restarts|nEvery " + I2S(Tomioka_G_EStacksPerHit) + " stacks grants E one additional strike|n", T_Bonus("Bonus Damage", "Agility x " + FormatReal(Tomioka_G_AddDamageBase) + " + " + FormatReal(Tomioka_G_AddDamageStep) + " per additional stack"))
    endfunction

    function WOS_UTB_Init_349_Tomioka_ID takes nothing returns nothing
        local HeroData form
        
        set form = HeroData.create(Tomioka_ID, 0, TomiokaQ_ID, TomiokaW_ID, TomiokaE_ID, TomiokaR_ID, TomiokaT_ID, TomiokaF_ID, TomiokaG_ID, 0, 0, 0)
    endfunction

    function WOS_UTB_Init_350_FrierenQ_ID takes nothing returns nothing
        
        // ===================================
        // 30. Фрирен (Frieren_ID) -> Интеллект (3)
        // ===================================
        call SpellData.create(FrierenQ_ID, 5, 2, 3, FrierenQ_DamageIntBase, FrierenQ_DamageIntStep, FrierenQ_Damage2StaticBase, FrierenQ_Damage2StaticStep, T_Rad(FrierenQ_DamageAoe) + T_Cast(FrierenQ_CastTime), T_Bonus("Morph (T)", "Replaced by Enhanced Zoltraak (Radius " + I2S(R2I(FrierenQ3_DamageAoe)) + ", Int x " + FormatReal(FrierenQ3_DamageIntBase) + " Damage)")).setPreviewChannel().setPreviewDirected().setDecor("50")
    endfunction

    function WOS_UTB_Init_351_FrierenW_ID takes nothing returns nothing
        call SpellData.create(FrierenW_ID, 5, 2, 3, FrierenW_DamageIntBase, FrierenW_DamageIntStep, FrierenW_Damage2StaticBase, FrierenW_Damage2StaticStep, T_Rad(FrierenW_DamageAoe) + T_Stun(FrierenW_Stun), T_Bonus("Morph (T)", "Replaced by massive AoE strike (Radius " + I2S(R2I(FrierenW2_DamageAoe)) + ")")).setPreviewChannel().setPreviewDirected().setDecor("20 / 25")
    endfunction

    function WOS_UTB_Init_352_FrierenE_ID takes nothing returns nothing
        call SpellData.create(FrierenE_ID, 5, 2, 3, FrierenE_DamageIntBase, FrierenE_DamageIntStep, FrierenE_Damage2StaticBase, FrierenE_Damage2StaticStep, T_Prop("Pillar Radius", FrierenE_DamageAoe) + T_Prop("Pillars", I2R(FrierenE_Columns)) + "Spawn Distance: 275 - 455|n" + T_Slow(FrierenE_Slow, FrierenE_Duration), T_Bonus("Morph (T)", "Spawn Distance 355 - 665, Pillar Radius increased by " + I2S(R2I(FrierenTE_DamageAoeIncrease)) + "% and deals + Int x " + FormatReal(FrierenTE_DamageIncrease) + " Damage")).setPreviewChannel().setDecor("50")
    endfunction

    function WOS_UTB_Init_353_FrierenR_ID takes nothing returns nothing
        call SpellData.createUtility(FrierenR_ID, 5, "Duration: <L:8/10/12/14/16> sec|n" + T_Prop("Clone Mirror Range", FrierenR_CloneRangeCast) + T_PropS("Clone spell damage", T_L5(FrierenR_SpellDamageBase, FrierenR_SpellDamageStep) + "%") + T_PropS("Clone damage taken", "<L:250/225/200/175/150>%") + T_PropS("Golem spell damage", T_L5(FrierenR_SpellDamageBase + FrierenTR_SpellDamageBonus, FrierenR_SpellDamageStep) + "%"), T_Bonus("Morph (T)", "Replaced by a Golem drop (Radius " + I2S(R2I(FrierenTR_DamageAoe)) + ", Stun " + FormatReal(FrierenTR_Stun) + " sec, Golem Duration: " + FormatReal(FrierenTR_Duration) + " sec, Int x " + FormatReal(FrierenTR_DamageIntBase) + " Damage)")).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_354_FrierenT_ID takes nothing returns nothing
        call SpellData.createSimple(FrierenT_ID, 1, 1, 3, FrierenT_DamageIntBase, 0.0, T_Rad(FrierenT_DamageAoe) + T_Dur("Duration", FrierenT_Duration) + "Reduces basic abilities cooldowns by " + FormatReal(FrierenT_ReduceCD) + " sec", T_Bonus("Height of Magic", "Enters mode, greatly enhancing all basic abilities")).setPreviewChannel().setDecor("20 / 50").addMech(T_Invul(0.6))
    endfunction

    function WOS_UTB_Init_355_FrierenF_ID takes nothing returns nothing
        call SpellData.createUtility(FrierenF_ID, 1, "Passive: Gathers magic stacks over time or when allies are nearby", T_Bonus("Morph (T)", "Places a mark that stores " + FormatReal(FrierenTF_RememberDamage) + "% of damage dealt by Frieren, exploding afterwards"))
    endfunction

    function WOS_UTB_Init_356_FrierenG_ID takes nothing returns nothing
        call SpellData.createUtility(FrierenG_ID, 1, T_Rad(FrierenG_DamageAoe) + "Consumes Magic Stacks to grant a protective buff|n" + T_Dur("Barrier Duration", FrierenG_ShieldDuration), "").setPreviewChannel().setDecor("50")
    endfunction

    function WOS_UTB_Init_357_FrierenQ2_ID takes nothing returns nothing
        call SpellData.create(FrierenQ2_ID, 5, 2, 3, FrierenQ2_DamageIntBase, FrierenQ2_DamageIntStep, FrierenQ2_Damage2StaticBase, FrierenQ2_Damage2StaticStep, "Secondary Zoltraak attack", "").setPreviewChannel().setDecor("10")
    endfunction

    function WOS_UTB_Init_358_FrierenQ3_ID takes nothing returns nothing
        call SpellData.create(FrierenQ3_ID, 5, 2, 3, FrierenQ3_DamageIntBase, FrierenQ3_DamageIntStep, FrierenQ3_Damage2StaticBase, FrierenQ3_Damage2StaticStep, T_Rad(FrierenQ3_DamageAoe), "").setPreviewChannel().setPreviewDirected().addMech(T_Invul(0.75))
    endfunction

    function WOS_UTB_Init_359_FrierenW2_ID takes nothing returns nothing
        call SpellData.create(FrierenW2_ID, 5, 2, 3, FrierenW2_DamageIntBase, 0.0, FrierenW2_Damage2StaticBase, 0.0, T_Rad(FrierenW2_DamageAoe) + T_Dur("Orb Growth", FrierenW2_GrowTime) + "Stationary orb at the target point; deals damage only after it has formed.|n" + T_PropS("Hits per target", "Up to " + I2S(FrierenW2_MaxHits) + ", at least " + FormatReal(FrierenW2_HitWindow) + " sec apart. Repeat hit: " + FormatReal(FrierenW2_RepeatDamage * 100.0) + "% damage"), T_Bonus("With Clone", "Creates one orb with double radius and adds the summon spell damage share from R.")).setPreviewChannel().setPreviewDirected().setDecor("50")
    endfunction

    function WOS_UTB_Init_360_FrierenT2_ID takes nothing returns nothing
        call SpellData.createSimple(FrierenT2_ID, 1, 2, 3, FrierenT2_DamageIntBase, 0.0, T_Rad(FrierenT2_DamageAoe) + T_Cast(FrierenT2_CastTime) + T_Dur("Effect Growth", FrierenT2_GrowTime) + T_Slow(FrierenT2_Slow, FrierenT2_SlowDuration), "").setPreviewChannel().setPreviewDirected().setDecor("50")
    endfunction

    function WOS_UTB_Init_361_FrierenTF_ID takes nothing returns nothing
        call SpellData.createSimple(FrierenTF_ID, 1, 2, 3, 0.0, 0.0, "Stores " + FormatReal(FrierenTF_RememberDamage) + "% of Frieren's damage and explodes", "").setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_362_Frieren_ID takes nothing returns nothing
        local HeroData form
        
        set form = HeroData.create(Frieren_ID, 0, FrierenQ_ID, FrierenW_ID, FrierenE_ID, FrierenR_ID, FrierenT_ID, FrierenF_ID, FrierenG_ID, FrierenQ2_ID, FrierenQ3_ID, FrierenW2_ID)
        call form.addExtra(FrierenT2_ID, FrierenTF_ID, 0, 0, 0, 0, 0, 0, 0, 0)
    endfunction

    function WOS_UTB_Init_363_TojiQ_ID takes nothing returns nothing
        
            
        // ===========================================================================
        // 31. Тоджи Фушигуро (Toji_ID) -> Ловкость (2)
        // ===========================================================================
        // --- БАЗОВЫЕ СПОСОБНОСТИ ---
        call SpellData.create(TojiQ_ID, 5, 1, 2, TojiQ_DamageAgiBase, TojiQ_DamageAgiStep, TojiQ_Damage2StaticBase, TojiQ_Damage2StaticStep, T_Prop("Attack Range", TojiQ_AttackRange) + T_Prop("Strikes", 2) + T_CastAuto(TojiQ_CastTime, TojiQ_IsInvul) + T_Dur("Chase Max Duration", TojiQ_ChaseMaxDuration), T_Bonus("Arsenal (F)", "Switchable Q|nQ2 unlocks at Lv. " + FormatInt(TojiArsenalQ2HeroLevel) + ", Q3 at Lv. " + FormatInt(TojiArsenalQ3HeroLevel))).setDecor(T_Decor(TojiQ_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_364_TojiW_ID takes nothing returns nothing
        call SpellData.create(TojiW_ID, 5, 1, 2, TojiW_DamageAgiBase, TojiW_DamageAgiStep, TojiW_Damage2StaticBase, TojiW_Damage2StaticStep, T_Prop("Projectile Radius", TojiW_DamageAoe) + T_PropS("Projectile Range", "<L:" + FormatInt(TojiW_RangeBase) + "/" + FormatInt(TojiW_RangeBase+TojiW_RangeStep) + "/" + FormatInt(TojiW_RangeBase+TojiW_RangeStep*2) + "/" + FormatInt(TojiW_RangeBase+TojiW_RangeStep*3) + "/" + FormatInt(TojiW_RangeBase+TojiW_RangeStep*4) + ">") + T_PropS("Chain Duration", "Applied debuff duration; pauses with the target") + T_Prop("Max Tether Distance", TojiW_ChainMaxRange), T_Bonus("On Hit", "Replaced by Chain Whip (W2) while chain is connected")).setDecor(T_Decor(TojiW_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_365_TojiE_ID takes nothing returns nothing
        call SpellData.createUtility(TojiE_ID, 5, T_Prop("Charges", TojiE_MaxCharges) + T_PropS("Dash Range", "<L:" + FormatInt(TojiE_RangeBase) + "/" + FormatInt(TojiE_RangeBase+TojiE_RangeStep) + "/" + FormatInt(TojiE_RangeBase+TojiE_RangeStep*2) + "/" + FormatInt(TojiE_RangeBase+TojiE_RangeStep*3) + "/" + FormatInt(TojiE_RangeBase+TojiE_RangeStep*4) + ">") + T_DurAuto(TojiE_DashDuration, TojiE_IsInvul), T_Bonus("Lv. 25 Heavenly Body", "Deals " + FormatReal(TojiE_Level25DamageAtk) + "% ATK + Agility x " + FormatReal(TojiE_Level25DamageAgi) + " damage in " + FormatInt(TojiE_HitAoe) + " AoE, throws enemies " + FormatInt(TojiE_Level25ThrowRange) + " range, and empowers next ability by +Agility x " + FormatReal(TojiE_NextAbilityAgiBonus) + " for " + FormatReal(TojiE_BuffDuration) + " sec")).setDecor(T_Decor(TojiE_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_366_TojiR_ID takes nothing returns nothing
        call SpellData.create(TojiR_ID, 5, 1, 2, TojiR_DamageAgiBase, TojiR_DamageAgiStep, TojiR_DamageStaticBase, TojiR_DamageStaticStep, T_Rad(TojiR_Aoe) + T_PropS("Duration", "<L:" + FormatReal(TojiR_DurationBase) + "/" + FormatReal(TojiR_DurationBase+TojiR_DurationStep) + "/" + FormatReal(TojiR_DurationBase+TojiR_DurationStep*2) + "/" + FormatReal(TojiR_DurationBase+TojiR_DurationStep*3) + "/" + FormatReal(TojiR_DurationBase+TojiR_DurationStep*4) + "> sec") + T_Dur("Damage Interval", TojiR_DamageInterval) + T_Slow(TojiR_SlowPercent, TojiR_SlowDuration), "").setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_367_TojiT_ID takes nothing returns nothing
        call SpellData.createSimple(TojiT_ID, 1, 1, 2, TojiT_DamageAgi, 0.0, T_Rad(TojiT_DamageAoe) + T_DurAuto(TojiT_Duration, TojiT_IsInvul) + T_Prop("Strikes", TojiT_HitCount) + T_Dur("Hit Interval", TojiT_HitInterval) + T_PropS("Pierces Shields", "10 sec"), "").setDecor(T_Decor(TojiT_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_368_TojiF_ID takes nothing returns nothing
        call SpellData.createUtility(TojiF_ID, 1, "Cycles between 3 weapons in inventory curse:|n1. Split Soul Katana (Q)|n2. Playful Cloud (Q2 - Lv. " + FormatInt(TojiArsenalQ2HeroLevel) + ")|n3. Inverted Spear of Heaven (Q3 - Lv. " + FormatInt(TojiArsenalQ3HeroLevel) + ")", "").setPreviewChannel()
    endfunction

    function WOS_UTB_Init_369_TojiG_ID takes nothing returns nothing
        call SpellData.create(TojiG_ID, 1, 1, 2, TojiG_DamageAgiBase, TojiG_DamageAgiStep, TojiG_DamageStaticBase, TojiG_DamageStaticStep, T_Prop("Hit Radius", TojiG_DamageAoe+25.0) + T_CastAuto(TojiG_CastTime, TojiG_IsInvul) + T_Stun(TojiG_StunTime) + T_Dur("Max Flight Time", TojiG_MaxFlightTime), T_Bonus("Cursed Tool Mark", "Applies Mark (10 sec). Each subsequent ability hit on the target adds +1 stack (Max 5)|nEach stack amplifies ability damage by +" + FormatReal(TojiG_DamageIncreasePerStack) + "%") + T_Bonus("Lv. 35 Grade", "Reduces all abilities cooldown by " + FormatReal(TojiG_CdReduce) + "%") + T_Bonus("Agility Items", "Active items from the Agility class cost no mana for Toji")).setDecor(T_Decor(TojiG_DecorDamage))
    endfunction

    function WOS_UTB_Init_370_TojiQ2_ID takes nothing returns nothing
        // --- ДОПОЛНИТЕЛЬНЫЕ И СВЯЗАННЫЕ СПОСОБНОСТИ ---
        call SpellData.create(TojiQ2_ID, 5, 1, 2, TojiQ2_DamageAgiBase, TojiQ2_DamageAgiStep, TojiQ2_Damage2StaticBase, TojiQ2_Damage2StaticStep, T_Rad(TojiQ2_DamageAoe) + T_Prop("Reach Range", TojiQ2_ReachRange) + T_Prop("Strikes", TojiQ2_DamageCount) + T_Dur("Damage Interval", TojiQ2_DamageInterval) + T_Dur("Spin Duration", TojiQ2_ExtraRunDuration) + T_Dur("Mini Stun", TojiQ2_MiniStun), T_Bonus("Arsenal (Lv. 12)", "Damage is split across 4 strikes while dragging the target toward cursor")).setDecor(T_Decor(TojiQ2_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_371_TojiQ3_ID takes nothing returns nothing
        call SpellData.create(TojiQ3_ID, 5, 1, 2, TojiQ3_DamageAgiBase, TojiQ3_DamageAgiStep, TojiQ3_DamageStaticBase, TojiQ3_DamageStaticStep, T_CastAuto(TojiQ3_CastTime, TojiQ3_IsInvul) + T_Stun(TojiQ3_Stun), T_Bonus("Arsenal (Lv. 25)", "Teleports behind target and delivers a devastating single pierce")).setDecor(T_Decor(TojiQ3_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_372_TojiW2_ID takes nothing returns nothing
        call SpellData.createUtility(TojiW2_ID, 5, T_Prop("Center Pull", TojiW2_CenterPullRange) + T_Prop("Side Pull", TojiW2_SidePullRange) + T_Prop("Inward Step", TojiW2_SideInwardRange) + T_Dur("Pull Duration", TojiW2_PullDuration), T_Bonus("Chain Pull", "Center click pulls target straight in; Side click whips target sideways")).setDecor(T_Decor(TojiW2_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_373_TojiG2_ID takes nothing returns nothing
        call SpellData.create(TojiG2_ID, 1, 1, 2, TojiG_DamageAgiBase, TojiG_DamageAgiStep, TojiG_DamageStaticBase, TojiG_DamageStaticStep, T_Prop("Hit Radius", TojiG_DamageAoe+25.0) + T_CastAuto(TojiG_CastTime, TojiG_IsInvul) + T_Stun(TojiG_StunTime) + T_Dur("Max Flight Time", TojiG_MaxFlightTime), T_Bonus("Cursed Tool Mark", "Applies Mark (10 sec). Each subsequent ability hit on the target adds +1 stack (Max 5)|nEach stack amplifies ability damage by +" + FormatReal(TojiG_DamageIncreasePerStack) + "%") + T_Bonus("Lv. 35 Grade", "Reduces all abilities cooldown by " + FormatReal(TojiG_CdReduce) + "%") + T_Bonus("Agility Items", "Active items from the Agility class cost no mana for Toji")).setDecor(T_Decor(TojiG_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_374_Toji_ID takes nothing returns nothing
        local HeroData form
        // --- РЕГИСТРАЦИЯ НАБОРА СПОСОБНОСТЕЙ ГЕРОЯ ---
        set form = HeroData.create(Toji_ID, 0, TojiQ_ID, TojiW_ID, TojiE_ID, TojiR_ID, TojiT_ID, TojiF_ID, TojiG_ID, TojiQ2_ID, TojiQ3_ID, TojiW2_ID)
        call form.addExtra(TojiG2_ID, 0, 0, 0, 0, 0, 0, 0, 0, 0)
    endfunction

    function WOS_UTB_Init_375_MilimQ_ID takes nothing returns nothing

        // ===========================================================================
        // 32. Милим Нава (Milim_ID) -> Ловкость (2)
        // ===========================================================================
        // --- БАЗОВЫЕ СПОСОБНОСТИ ---
        call SpellData.create(MilimQ_ID, 5, 1, 2, MilimQ_DamageAgiBase, MilimQ_DamageAgiStep, MilimQ_Damage2StaticBase, MilimQ_Damage2StaticStep, T_Prop("Dash Range", MilimQ_Range) + T_Rad(MilimQ_DamageAoe2) + T_Push(MilimQ_PushRange) + T_Dur("Knockback Duration", MilimQ_PushDuration), T_Bonus("True Form (T)", "+Agility x 1 damage") + T_Bonus("Passive thresholds", "Each reached passive damage threshold adds Agility x " + FormatReal(MilimQ_ThresholdAgiBonus) + " damage (up to Agility x " + FormatReal(MilimQ_ThresholdAgiBonus * 3.00) + ")")).setPreviewChannel().setPreviewDirected().setDecor("20 / 25")
    endfunction

    function WOS_UTB_Init_376_MilimW_ID takes nothing returns nothing
        call SpellData.create(MilimW_ID, 5, 1, 2, MilimW_DamageAgiBase, MilimW_DamageAgiStep, MilimW_Damage2StaticBase, MilimW_Damage2StaticStep, T_Rad(MilimW_DamageAoe) + T_Push(MilimW_PushRange) + T_Dur("Knockback Duration", MilimW_PushTime) + T_Dur("W2 Window", MilimW_TimetoSwapAbi), T_Bonus("Ability Lv. 5", "Unlocks Drago Fear (W2) after landing") + T_Bonus("True Form (T)", "+Agility x 1 damage")).setPreviewChannel().setPreviewDirected().setDecor("40")
    endfunction

    function WOS_UTB_Init_377_MilimE_ID takes nothing returns nothing
        call SpellData.create(MilimE_ID, 5, 2, 2, MilimE_DamageAgiBase, MilimE_DamageAgiStep, HeroE_StaticDamage, 0.0, T_Rad(MilimE_DamageAoe) + T_PropS("Travel Range", "<L:" + FormatInt(MilimE_RangeBase) + "/" + FormatInt(MilimE_RangeBase+MilimE_RangeStep) + "/" + FormatInt(MilimE_RangeBase+MilimE_RangeStep*2) + "/" + FormatInt(MilimE_RangeBase+MilimE_RangeStep*3) + "/" + FormatInt(MilimE_RangeBase+MilimE_RangeStep*4) + ">"), T_Bonus("True Form (T)", "+Agility x 1 damage")).setPreviewChannel().setPreviewDirected().setDecor("40")
    endfunction

    function WOS_UTB_Init_378_MilimR_ID takes nothing returns nothing
        call SpellData.createSimple(MilimR_ID, 5, 2, 2, MilimR_DamageAgiBase, MilimR_DamageAgiStep, T_Rad(MilimR_DamageAoe) + T_Prop("Carry Radius", MilimR_CarryAoe) + T_Slow(I2R(MilimR_Slow), I2R(MilimR_SlowDuration)), T_Bonus("Projectile", "Enemies caught by the travelling star are carried toward its destination") + T_Bonus("True Form (T)", "+Agility x 1 damage")).setPreviewChannel().setPreviewDirected().setDecor("40").addMech(T_Invul(1.5))
    endfunction

    function WOS_UTB_Init_379_MilimT_ID takes nothing returns nothing
        call SpellData.createUtility(MilimT_ID, 1, T_Dur("Duration", MilimT_Duration) + T_Prop("Bonus Max HP", I2R(MilimT_MaxHpBonus)) + T_Prop("HP Regen", MilimT_HpRegenAbi_Amount), T_Bonus("True Form", "Adds Agility x 1 damage to Q/W/W2/E/R and unlocks Drago Nova (T2)")).setPreviewChannel().setDecor("50")
    endfunction

    function WOS_UTB_Init_380_MilimF_ID takes nothing returns nothing
        call SpellData.createUtility(MilimF_ID, 1, T_PropS("Detection", "Reveals invisible units around Milim") + T_PropS("Detection Radius", "1400"), "")
    endfunction

    function WOS_UTB_Init_381_MilimG_ID takes nothing returns nothing
        call SpellData.createUtility(MilimG_ID, 1, T_PropS("Mana Restore", "5% of damage taken") + T_PropS("Damage Thresholds", FormatInt(MilimG_DamagetoStats1) + "/" + FormatInt(MilimG_DamagetoStats2) + "/" + FormatInt(MilimG_DamagetoStats3)), T_Bonus("Lv. 12 / 25 / 35", "At each threshold gains +7 / +14 / +21 All Stats until the end of the round") + T_Bonus("Lv. 35 Drago Nova", "Each reached damage threshold adds Agility x " + FormatReal(MilimT2_ThresholdAgiBonus) + " total T2 damage (up to Agility x " + FormatReal(MilimT2_ThresholdAgiBonus * 3.00) + ")") + T_Bonus("Q", "Each reached threshold adds Agility x " + FormatReal(MilimQ_ThresholdAgiBonus) + " Q damage"))
    endfunction

    function WOS_UTB_Init_382_MilimW2_ID takes nothing returns nothing

        // --- ДОПОЛНИТЕЛЬНЫЕ И СВЯЗАННЫЕ СПОСОБНОСТИ ---
        call SpellData.createSimple(MilimW2_ID, 5, 2, 3, MilimW2_DamageAgiBase, MilimW2_DamageAgiStep, T_Rad(MilimW2_DamageAoe) + T_Slow(I2R(MilimW2_Slow), I2R(MilimW2_SlowDuration)) + T_Prop("Pull Distance", MilimW2_TightRange) + T_Dur("Pull Duration", MilimW2_TightDuration), T_Bonus("Drago Fear", "Pulls nearby enemies toward Milim") + T_Bonus("True Form (T)", "+Agility x 1 bonus damage")).setPreviewChannel().setDecor("35")
    endfunction

    function WOS_UTB_Init_383_MilimT2_ID takes nothing returns nothing
        call SpellData.createSimple(MilimT2_ID, 1, 2, 2, MilimT2_DamageAgiBase, 0.0, T_Rad(MilimT2_DamageAoe) + T_Cast(MilimT2_ChargeTime) + T_Dur("Beam Duration", MilimT2_BeamDuration) + T_Prop("Beam Range", MilimT2_BeamRange) + T_Prop("Damage Ticks", I2R(MilimT2_DamageTicks)) + T_Prop("Lv. 35 AGI per threshold", MilimT2_ThresholdAgiBonus) + T_Slow(I2R(MilimT2_Slow), I2R(MilimT2_SlowDuration)), T_Bonus("Drago Nova", "Fires a steerable stardust beam; RMB changes its direction during the beam") + T_Bonus("Lv. 35", "Each reached passive damage threshold adds Agility x " + FormatReal(MilimT2_ThresholdAgiBonus) + " total damage")).setPreviewChannel().setPreviewDirected().setDecor("100").addMech(T_Invul(MilimT2_ChargeTime + MilimT2_BeamDuration))
    endfunction

    function WOS_UTB_Init_384_Milim_ID takes nothing returns nothing
        local HeroData form

        set form = HeroData.create(Milim_ID, 0, MilimQ_ID, MilimW_ID, MilimE_ID, MilimR_ID, MilimT_ID, MilimF_ID, MilimG_ID, MilimW2_ID, MilimT2_ID, 0)
    endfunction

    function WOS_UTB_Init_385_ErzaQ_ID takes nothing returns nothing
        

        // ===================================
        // 31. Эрза Скарлет (Erza_ID) -> Ловкость (2)
        // ===================================

        // --- БАЗОВАЯ ФОРМА (СМЕНА ДОСПЕХОВ) ---
        call SpellData.createUtility(ErzaQ_ID, 1, "Bonus Max HP: <L:" + I2S(ErzaQ_ArmorStatHpBase) + "/" + I2S(ErzaQ_ArmorStatHpBase+ErzaQ_ArmorStatHpStep) + "/" + I2S(ErzaQ_ArmorStatHpBase+ErzaQ_ArmorStatHpStep*2) + "/" + I2S(ErzaQ_ArmorStatHpBase+ErzaQ_ArmorStatHpStep*3) + "/" + I2S(ErzaQ_ArmorStatHpBase+ErzaQ_ArmorStatHpStep*4) + ">", "").setPreviewChannel()
    endfunction

    function WOS_UTB_Init_386_ErzaW_ID takes nothing returns nothing
        call SpellData.createUtility(ErzaW_ID, 1, "Grants Bonus HP Regeneration", "").setPreviewChannel()
    endfunction

    function WOS_UTB_Init_387_ErzaE_ID takes nothing returns nothing
        call SpellData.createUtility(ErzaE_ID, 1, "Bonus Movement Speed: <L:" + I2S(ErzaE_ArmorMS_LvLBase_ID*10) + "/" + I2S((ErzaE_ArmorMS_LvLBase_ID+ErzaE_ArmorMS_LvLStep_ID)*10) + "/" + I2S((ErzaE_ArmorMS_LvLBase_ID+ErzaE_ArmorMS_LvLStep_ID*2)*10) + "/" + I2S((ErzaE_ArmorMS_LvLBase_ID+ErzaE_ArmorMS_LvLStep_ID*3)*10) + "/" + I2S((ErzaE_ArmorMS_LvLBase_ID+ErzaE_ArmorMS_LvLStep_ID*4)*10) + ">|nBonus Mana Regen: <L:" + FormatReal(ErzaE_ArmorStatMpRegenBase) + "/" + FormatReal(ErzaE_ArmorStatMpRegenBase+ErzaE_ArmorStatMpRegenStep) + "/" + FormatReal(ErzaE_ArmorStatMpRegenBase+ErzaE_ArmorStatMpRegenStep*2) + "/" + FormatReal(ErzaE_ArmorStatMpRegenBase+ErzaE_ArmorStatMpRegenStep*3) + "/" + FormatReal(ErzaE_ArmorStatMpRegenBase+ErzaE_ArmorStatMpRegenStep*4) + "> / sec", "").setPreviewChannel()
    endfunction

    function WOS_UTB_Init_388_ErzaR_ID takes nothing returns nothing
        call SpellData.createUtility(ErzaR_ID, 1, "Bonus Max HP: <L:" + I2S(ErzaR_ArmorStatHpBase) + "/" + I2S(ErzaR_ArmorStatHpBase+ErzaR_ArmorStatHpStep) + "/" + I2S(ErzaR_ArmorStatHpBase+ErzaR_ArmorStatHpStep*2) + "/" + I2S(ErzaR_ArmorStatHpBase+ErzaR_ArmorStatHpStep*3) + "/" + I2S(ErzaR_ArmorStatHpBase+ErzaR_ArmorStatHpStep*4) + ">|nBonus Movement Speed: <L:" + I2S(ErzaR_ArmorMS_LvLBase_ID*10) + "/" + I2S((ErzaR_ArmorMS_LvLBase_ID+ErzaR_ArmorMS_LvLStep_ID)*10) + "/" + I2S((ErzaR_ArmorMS_LvLBase_ID+ErzaR_ArmorMS_LvLStep_ID*2)*10) + "/" + I2S((ErzaR_ArmorMS_LvLBase_ID+ErzaR_ArmorMS_LvLStep_ID*3)*10) + "/" + I2S((ErzaR_ArmorMS_LvLBase_ID+ErzaR_ArmorMS_LvLStep_ID*4)*10) + ">|nGrants Bonus Attack Speed and Evasion", "").setPreviewChannel()
    endfunction

    function WOS_UTB_Init_389_ErzaT_ID takes nothing returns nothing
        call SpellData.createUtility(ErzaT_ID, 1, "Bonus Max HP: " + I2S(ErzaT_ArmorStatHpBase), "").setPreviewChannel()
    endfunction

    function WOS_UTB_Init_390_ErzaG_ID takes nothing returns nothing
        call SpellData.createUtility(ErzaG_ID, 1, "Bonus Max HP: " + I2S(ErzaG1_ArmorStatHpBase) + "|nMagic Resistance: " + FormatReal(Erza6_MagicalDmgResist) + "%|n" + T_Dur("Duration", Erza6_ArmorDuration), "")
    endfunction

    function WOS_UTB_Init_391_ErzaG2_ID takes nothing returns nothing
        call SpellData.createUtility(ErzaG2_ID, 1, "Bonus Max HP: " + I2S(ErzaG2_ArmorStatHpBase) + "|nPhysical Resistance: " + FormatReal(Erza7_PhysicalDmgResist) + "%", "").setPreviewChannel()
    endfunction

    function WOS_UTB_Init_392_Erza1Q_ID takes nothing returns nothing

        // --- ФОРМА 1: HEAVEN'S WHEEL (Q) ---
        call SpellData.create(Erza1Q_ID, 5, 1, 2, Erza1Q_DamageAgiBase, Erza1Q_DamageAgiStep, Erza1Q_Damage2StaticBase, Erza1Q_Damage2StaticStep, T_Rad(Erza1Q_DamageAoe), "").setPreviewChannel().setPreviewDirected().setDecor("20")
    endfunction

    function WOS_UTB_Init_393_Erza1W_ID takes nothing returns nothing
        call SpellData.create(Erza1W_ID, 5, 1, 2, Erza1W_DamageAgiBase, Erza1W_DamageAgiStep, Erza1W_Damage2StaticBase, Erza1W_Damage2StaticStep, T_Rad(Erza1W_DamageAoe), "").setPreviewChannel().setPreviewDirected().setDecor("40")
    endfunction

    function WOS_UTB_Init_394_Erza1E_ID takes nothing returns nothing
        call SpellData.create(Erza1E_ID, 5, 2, 2, Erza1E_DamageAgiBase, Erza1E_DamageAgiStep, HeroE_StaticDamage, 0.0, T_Rad(Erza1E_DamageAoe) + "Cooldown: <L:" + FormatReal(Erza1E_CD_TIME_Base) + "/" + FormatReal(Erza1E_CD_TIME_Base-Erza1E_CD_TIME_Step) + "/" + FormatReal(Erza1E_CD_TIME_Base-Erza1E_CD_TIME_Step*2) + "/" + FormatReal(Erza1E_CD_TIME_Base-Erza1E_CD_TIME_Step*3) + "/" + FormatReal(Erza1E_CD_TIME_Base-Erza1E_CD_TIME_Step*4) + "> sec", T_Bonus("Passive", "Casting Q or W triggers an automatic magical explosion around Erza.")).setDecor("20")
    endfunction

    function WOS_UTB_Init_395_Erza1R_ID takes nothing returns nothing
        call SpellData.createSimple(Erza1R_ID, 5, 2, 2, Erza1R_DamageAgiBase, Erza1R_DamageAgiStep, T_Rad(Erza1R_DamageAoe) + T_Dur("Duration", Erza1R_Duration), "|cFFFF4500[Flame Zone]|r Deals damage every 1 sec.|n" + T_Bonus("Synergy", "Summons a Fire Element if Natsu or Gray are nearby.")).setPreviewChannel().setDecor("20")
    endfunction

    function WOS_UTB_Init_396_Erza1T_ID takes nothing returns nothing
        call SpellData.createSimple(Erza1T_ID, 1, 2, 2, Erza1T_DamageAgiBase, 0.0, T_Rad(Erza1T_DamageAoe) + T_Stun(Erza1T_Stun), T_Bonus("Flame Zone Combo", "If cast within R's zone, releases a phoenix dealing Agility x " + FormatReal(Erza1T2_DamageAgiBase) + " Damage.")).setPreviewChannel().setPreviewDirected().setDecor("50")
    endfunction

    function WOS_UTB_Init_397_Erza2Q_ID takes nothing returns nothing

        // --- ФОРМА 2: BLACK WING (W) ---
        call SpellData.create(Erza2Q_ID, 5, 1, 2, Erza2Q_DamageAgiBase, Erza2Q_DamageAgiStep, Erza2Q_Damage2StaticBase, Erza2Q_Damage2StaticStep, T_Rad(Erza2Q_DamageAoe), "").setPreviewChannel().setPreviewDirected().setDecor("20")
    endfunction

    function WOS_UTB_Init_398_Erza2W_ID takes nothing returns nothing
        call SpellData.createUtility(Erza2W_ID, 5, T_Rad(Erza2W_Aoe) + T_Push(Erza2W_PushDistance) + T_Dur("Jump Duration", Erza2W_DurationBase), "Applies Water debuff to enemies.|nGrants nearby allies Bonus Physical Resistance, Invisibility, and heals " + FormatReal(Erza2W_AllyBuffHealBase) + " HP over " + FormatReal(Erza2W_AllyBuffDurationBase) + " sec.").setPreviewChannel().setDecor("20")
    endfunction

    function WOS_UTB_Init_399_Erza2E_ID takes nothing returns nothing
        call SpellData.createUtility(Erza2E_ID, 5, T_Rad(Erza2E_Aoe), "Applies Water debuff to enemies.").setPreviewChannel().setPreviewDirected().setDecor("20")
    endfunction

    function WOS_UTB_Init_400_Erza2R_ID takes nothing returns nothing
        call SpellData.createSimple(Erza2R_ID, 5, 1, 2, Erza2R_DamageAgiBase, Erza2R_DamageAgiStep, T_Rad(Erza2R_DamageAoe) + T_Prop("Dash Range", Erza2R_Range), "Applies Fire debuff to enemies.").setPreviewChannel().setPreviewDirected().setDecor("50")
    endfunction

    function WOS_UTB_Init_401_Erza2T_ID takes nothing returns nothing
        call SpellData.createSimple(Erza2T_ID, 1, 2, 2, Erza2T_DamageAgiBase, 0.0, T_Rad(Erza2T_DamageAoe), "Applies Water debuff to enemies.").setPreviewChannel().setPreviewDirected().setDecor("70")
    endfunction

    function WOS_UTB_Init_402_Erza3Q_ID takes nothing returns nothing

        // --- ФОРМА 3: FLIGHT ARMOR (E) ---
        call SpellData.create(Erza3Q_ID, 5, 2, 2, Erza3Q_DamageAgiBase, Erza3Q_DamageAgiStep, Erza3Q_Damage2StaticBase, Erza3Q_Damage2StaticStep, T_Rad(Erza3Q_DamageAoe), "").setPreviewChannel().setPreviewDirected().setDecor("40")
    endfunction

    function WOS_UTB_Init_403_Erza3W_ID takes nothing returns nothing
        call SpellData.createUtility(Erza3W_ID, 5, T_Rad(Erza3W_Aoe) + "Area Duration: <L:" + FormatReal(Erza3W_AreaDurationBase) + "/" + FormatReal(Erza3W_AreaDurationBase+Erza3W_AreaDurationStep) + "/" + FormatReal(Erza3W_AreaDurationBase+Erza3W_AreaDurationStep*2) + "/" + FormatReal(Erza3W_AreaDurationBase+Erza3W_AreaDurationStep*3) + "/" + FormatReal(Erza3W_AreaDurationBase+Erza3W_AreaDurationStep*4) + "> sec", "After " + FormatReal(Erza3W_AbilityDelay) + " sec, restores <L:" + FormatReal(Erza3W_ManarestoreBase) + "/" + FormatReal(Erza3W_ManarestoreBase+Erza3W_ManarestoreStep) + "/" + FormatReal(Erza3W_ManarestoreBase+Erza3W_ManarestoreStep*2) + "/" + FormatReal(Erza3W_ManarestoreBase+Erza3W_ManarestoreStep*3) + "/" + FormatReal(Erza3W_ManarestoreBase+Erza3W_ManarestoreStep*4) + ">% Max Mana.|n|cFF00BFFFAura:|r Boosts allies' Speed, slows enemies, and summons a Lightning Elemental.").setPreviewChannel().setDecor("20 / 50")
    endfunction

    function WOS_UTB_Init_404_Erza3E_ID takes nothing returns nothing
        call SpellData.createUtility(Erza3E_ID, 5, T_Rad(Erza3E_Aoe), T_Bonus("Mana Shield", "Grants Damage Immunity to nearby allies. Channeling breaks if Mana falls below " + FormatReal(Erza3E_ManaShieldOff) + "%.")).setPreviewChannel().setDecor("20")
    endfunction

    function WOS_UTB_Init_405_Erza3R_ID takes nothing returns nothing
        call SpellData.createSimple(Erza3R_ID, 5, 2, 2, Erza3R_DamageAgiBase, Erza3R_DamageAgiStep, T_Rad(Erza3R_DamageAoe) + T_Stun(Erza3R_Stun) + T_Dur("Duration", 2.12), "Deals damage every 1 sec.").setPreviewChannel().setPreviewDirected().setDecor("50").addMech(T_Invul(2.12))
    endfunction

    function WOS_UTB_Init_406_Erza3T_ID takes nothing returns nothing
        call SpellData.createSimple(Erza3T_ID, 1, 2, 2, Erza3T_DamageAgiBase, 0.0, T_Rad(Erza3T_DamageAoe) + T_Cast(Erza3T_CastTime) + T_Stun(Erza3T_Stun) + T_Push(Erza3T_PushDistance), "").setPreviewChannel().setPreviewDirected().setDecor("80 / 100")
    endfunction

    function WOS_UTB_Init_407_Erza4Q_ID takes nothing returns nothing

        // --- ФОРМА 4: LIGHTNING EMPRESS (R) / ELEMENTAL SWORDS ---
        call SpellData.create(Erza4Q_ID, 5, 1, 2, Erza4Q_DamageAgiBase, Erza4Q_DamageAgiStep, Erza4Q_Damage2StaticBase, Erza4Q_Damage2StaticStep, T_Rad(Erza4Q_DamageAoe), "").setPreviewChannel().setPreviewDirected().setDecor("40")
    endfunction

    function WOS_UTB_Init_408_Erza4W_ID takes nothing returns nothing
        call SpellData.create(Erza4W_ID, 5, 1, 2, Erza4W_DamageAgiBase, Erza4W_DamageAgiStep, Erza4W_DamageStatic, 0.0, T_Rad(Erza4W_DamageAoe), "").setPreviewChannel().setPreviewDirected().setDecor("40")
    endfunction

    function WOS_UTB_Init_409_Erza4E_ID takes nothing returns nothing
        call SpellData.create(Erza4E_ID, 5, 1, 2, Erza4E_DamageAgiFastBase, Erza4E_DamageAgiFastStep, HeroE_StaticDamage, 0.0, T_Rad(Erza4E_DamageAoe) + "Stun: " + FormatReal(Erza4E_Stun) + " sec per tick", T_PropS("Iframe", "at 3 stacks") + T_Bonus("Chargeable", "3 Stacks: Casts instantly and deals Agility x <L:" + FormatReal(Erza4E_DamageAgiLongBase) + "/" + FormatReal(Erza4E_DamageAgiLongBase+Erza4E_DamageAgiLongStep) + "/" + FormatReal(Erza4E_DamageAgiLongBase+Erza4E_DamageAgiLongStep*2) + "/" + FormatReal(Erza4E_DamageAgiLongBase+Erza4E_DamageAgiLongStep*3) + "/" + FormatReal(Erza4E_DamageAgiLongBase+Erza4E_DamageAgiLongStep*4) + ">.")).setPreviewChannel().setDecor("50")
    endfunction

    function WOS_UTB_Init_410_Erza4R_ID takes nothing returns nothing
        call SpellData.createSimple(Erza4R_ID, 5, 2, 2, Erza4R_DamageAgiBase, Erza4R_DamageAgiStep, T_Rad(Erza4R_DamageAoe), "").setPreviewChannel().setPreviewDirected().setDecor("100")
    endfunction

    function WOS_UTB_Init_411_Erza4T_ID takes nothing returns nothing
        call SpellData.createSimple(Erza4T_ID, 1, 2, 2, Erza4T_DamageAgiBase, 0.0, T_Rad(Erza4T_DamageAoe) + T_Stun(Erza4T_Stun), T_Bonus("Benihizakura Buff", "Duration: " + FormatReal(Erza4TT_Duration) + " sec. Adds Agility x " + FormatReal(Erza4TT_AdditionalAgiDmgPerAtk) + " Magical Damage to auto-attacks.")).setPreviewChannel().setPreviewDirected().setDecor("100").addMech(T_Invul(1.35))
    endfunction

    function WOS_UTB_Init_412_Erza4F_ID takes nothing returns nothing
        call SpellData.createUtility(Erza4F_ID, 1, T_Dur("Duration", Erza4F_Duration), T_Bonus("Elemental Absorption", "Absorbs ambient elements or Natsu/Gray's magic to imbue swords.|n|cfff4f8fc1 Element:|r +" + I2S(Erza4F_AttackDamageAdd_1Element) + " ATK, +" + FormatReal(Erza4F_AddErzaSpellDamage_1Element) + "% Spell DMG|n|cfff4f8fc2 Elements:|r +" + I2S(Erza4F_AttackDamageAdd_2Element) + " ATK, +" + FormatReal(Erza4F_AddErzaSpellDamage_2Element) + "% Spell DMG|n|cFFFF4500Natsu + Gray:|r +" + I2S(Erza4F_AttackDamageAdd_NatsuGray) + " ATK, +" + FormatReal(Erza4F_AddErzaSpellDamage_NatsuGray) + "% Spell DMG")).setPreviewChannel()
    endfunction

    function WOS_UTB_Init_413_Erza5Q_ID takes nothing returns nothing

        // --- ФОРМА 5: NAKAGAMI (T) ---
        call SpellData.createSimple(Erza5Q_ID, 1, 1, 2, Erza5Q_DamageAgiBase, 0.0, T_Rad(Erza5Q_DamageAoe), "").setPreviewChannel().setPreviewDirected().setDecor("50")
    endfunction

    function WOS_UTB_Init_414_Erza5W_ID takes nothing returns nothing
        call SpellData.createSimple(Erza5W_ID, 1, 1, 2, Erza5W_DamageAgiBase, 0.0, T_Rad(Erza5W_DamageAoe) + T_Prop("Sword Flight Distance", Erza5W_Range), "").setPreviewChannel().setDecor("50").addMech(T_Invul(2.1))
    endfunction

    function WOS_UTB_Init_415_Erza5E_ID takes nothing returns nothing
        call SpellData.createSimple(Erza5E_ID, 1, 2, 2, Erza5E_DamageAgiBase, 0.0, T_Rad(Erza5E_DamageAoe) + T_Cast(Erza5E_CastTime), T_Bonus("Nakagami Shield", "Grants Damage Immunity.")).setPreviewChannel().setPreviewDirected().setDecor("80")
    endfunction

    function WOS_UTB_Init_416_Erza5R_ID takes nothing returns nothing
        call SpellData.createSimple(Erza5R_ID, 1, 2, 2, Erza5R_DamageAgiBase, 0.0, T_Rad(Erza5R_DamageAoe) + T_Cast(Erza5R_CastTime) + T_Dur("Sword Barrage", 2.1), "").setPreviewChannel().setPreviewDirected().setDecor("50")
    endfunction

    function WOS_UTB_Init_417_Erza5T_ID takes nothing returns nothing
        call SpellData.createSimple(Erza5T_ID, 1, 1, 2, Erza5T_DamageAgiBase, 0.0, T_Rad(Erza5T_DamageAoe) + T_Stun(Erza5T_Stun), "").setPreviewChannel().setPreviewDirected().setDecor("100").addMech(T_PropS("Iframe", "1.83 sec (Erza and the target)"))
    endfunction

    function WOS_UTB_Init_418_Erza5F_ID takes nothing returns nothing
        call SpellData.createSimple(Erza5F_ID, 1, 1, 2, Erza5F_DamageAgiBase, 0.0, T_Rad(Erza5F_DamageAoe), "").setPreviewChannel().setPreviewDirected().setDecor("50")
    endfunction

    function WOS_UTB_Init_419_Erza6Q_ID takes nothing returns nothing

        // --- ФОРМА 6: PURGATORY (G1) ---
        call SpellData.createSimple(Erza6Q_ID, 1, 1, 2, Erza6Q_DamageAgiBase, 0.0, T_Rad(Erza6Q_DamageAoe) + T_Prop("Dash Range", Erza6Q_Range), "").setPreviewChannel().setPreviewDirected().setDecor("20 / 50")
    endfunction

    function WOS_UTB_Init_420_Erza6W_ID takes nothing returns nothing
        call SpellData.createSimple(Erza6W_ID, 1, 1, 2, Erza6W_DamageAgiBase, 0.0, T_Rad(Erza6W_DamageAoe), "").setPreviewChannel().setDecor("100").addMech(T_Invul(0.51))
    endfunction

    function WOS_UTB_Init_421_Erza6E_ID takes nothing returns nothing
        call SpellData.createSimple(Erza6E_ID, 1, 1, 2, Erza6E_DamageAgiBase, 0.0, T_Rad(Erza6E_DamageAoe), T_Bonus("Passive", "Automatically triggers when an enemy enters " + I2S(R2I(Erza6E_RangePassiveWork)) + " range.")).setPreviewChannel().setPreviewDirected().setDecor("50").addMech(T_PropS("Iframe", "0.51 sec (Erza and the target)"))
    endfunction

    function WOS_UTB_Init_422_Erza6R_ID takes nothing returns nothing
        call SpellData.createUtility(Erza6R_ID, 1, T_Rad(Erza6R_Aoe) + T_Silence(Erza6R_Silence), "").setPreviewChannel().setDecor("20")
    endfunction

    function WOS_UTB_Init_423_Erza6T_ID takes nothing returns nothing
        call SpellData.createSimple(Erza6T_ID, 1, 1, 2, Erza6T_DamageAgiBase, 0.0, T_Rad(Erza6T_DamageAoe), "").setPreviewChannel().setPreviewDirected().setDecor("100").addMech(T_Invul(2.01))
    endfunction

    function WOS_UTB_Init_424_Erza7Q_ID takes nothing returns nothing

        // --- ФОРМА 7: CLEAR HEART CLOTHING (G2) ---
        call SpellData.createSimple(Erza7Q_ID, 1, 2, 2, Erza7Q_DamageAgiBase, 0.0, T_Rad(Erza7Q_DamageAoe) + T_Prop("Dash Range", Erza7Q_Range) + T_Push(Erza7Q_PushRange), "").setPreviewChannel().setPreviewDirected().setDecor("50")
    endfunction

    function WOS_UTB_Init_425_Erza7W_ID takes nothing returns nothing
        call SpellData.createSimple(Erza7W_ID, 1, 2, 2, Erza7W_DamageAgiBase, 0.0, T_Rad(Erza7W_DamageAoe), "").setPreviewChannel().setPreviewDirected().setDecor("50 / 100")
    endfunction

    function WOS_UTB_Init_426_Erza7E_ID takes nothing returns nothing
        call SpellData.createSimple(Erza7E_ID, 1, 2, 2, Erza7E_DamageAgiBase, 0.0, T_Rad(Erza7E_DamageAoe) + T_Stun(1.50), T_Bonus("Passive", "Automatically triggers when an enemy enters " + I2S(R2I(Erza7E_RangePassiveWork)) + " range.")).setPreviewChannel().setPreviewDirected().setDecor("40").addMech(T_PropS("Iframe", "up to 1.2 sec"))
    endfunction

    function WOS_UTB_Init_427_Erza7R_ID takes nothing returns nothing
        call SpellData.createSimple(Erza7R_ID, 1, 2, 2, Erza7R_DamageAgiBase, 0.0, T_Rad(Erza7R_Aoe) + T_Push(Erza7R_PushRange), "Restores " + I2S(R2I(Erza7R_ManaRestore)) + "% Max Mana.").setPreviewChannel().setDecor("20").addMech(T_Invul(2.11))
    endfunction

    function WOS_UTB_Init_428_Erza7T_ID takes nothing returns nothing
        call SpellData.createSimple(Erza7T_ID, 1, 2, 2, Erza7T_DamageAgiBase, 0.0, T_Rad(Erza7T_DamageAoe) + T_Stun(Erza7T_Stun), "").setPreviewChannel().setPreviewDirected().setDecor("100").addMech(T_PropS("Iframe", "up to 2.01 sec"))
    endfunction

    function WOS_UTB_Init_429_Erza_ID takes nothing returns nothing
        local HeroData form

        // Регистрация всех 44 способностей Эрзы
        set form = HeroData.create(Erza_ID, 0, ErzaQ_ID, ErzaW_ID, ErzaE_ID, ErzaR_ID, ErzaT_ID, ErzaG_ID, ErzaG2_ID, Erza1Q_ID, Erza1W_ID, Erza1E_ID)
        call form.addExtra(Erza1R_ID, Erza1T_ID, Erza2Q_ID, Erza2W_ID, Erza2E_ID, Erza2R_ID, Erza2T_ID, Erza3Q_ID, Erza3W_ID, Erza3E_ID)
        call form.addExtra(Erza3R_ID, Erza3T_ID, Erza4Q_ID, Erza4W_ID, Erza4E_ID, Erza4R_ID, Erza4T_ID, Erza4F_ID, Erza5Q_ID, Erza5W_ID)
        call form.addExtra(Erza5E_ID, Erza5R_ID, Erza5T_ID, Erza5F_ID, Erza6Q_ID, Erza6W_ID, Erza6E_ID, Erza6R_ID, Erza6T_ID, Erza7Q_ID)
        call form.addExtra(Erza7W_ID, Erza7E_ID, Erza7R_ID, Erza7T_ID, 0, 0, 0, 0, 0, 0)
    endfunction

    function WOS_UTB_Init_430_AstaQ_ID takes nothing returns nothing
        

        // ===========================================================================
        // XX. Аста (Asta_ID) -> Ловкость (2)
        // ===========================================================================
        // --- БАЗОВАЯ ФОРМА (Form 0) ---
        call SpellData.create(AstaQ_ID, 5, 1, 2, AstaQ_DamageAgiBase, AstaQ_DamageAgiStep, AstaQ_Damage2StaticBase, AstaQ_Damage2StaticStep, T_PropS("Projectile Range", T_Steps5(AstaQ_RangeBase, AstaQ_RangeStep)) + T_RadExp(AstaQ_DamageAoe, AstaQ_DamageAoe2) + T_CastDurationAuto(AstaQ_CastTime, AstaQ_IsInvul, AstaQ_Duration, AstaQ_IsInvul) + T_Push(150), T_Bonus("Demon Form (T)", "Increases AoE by +" + FormatInt(AstaTQ_AoeBonus) + "% and amplifies damage (+Agility x " + FormatReal(AstaTQ_DmgBonus) + ")") + T_Bonus("Lv. 5 Mastery", "Replaced by Double Slash (Q2) for " + FormatReal(AstaQ_TimeSwap) + " sec after cast")).setDecor(T_DecorExp(AstaQ_DecorDamage, AstaQ_DecorExpDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_431_AstaW_ID takes nothing returns nothing
        call SpellData.create(AstaW_ID, 5, 1, 2, AstaW_DamageAgiBase, AstaW_DamageAgiStep, AstaW_Damage2StaticBase, AstaW_Damage2StaticStep, T_PropS("Dash Range", "<L:" + FormatInt(AstaW_RangeBase) + "/" + FormatInt(AstaW_RangeBase+AstaW_RangeStep) + "/" + FormatInt(AstaW_RangeBase+AstaW_RangeStep*2) + "/" + FormatInt(AstaW_RangeBase+AstaW_RangeStep*3) + "/" + FormatInt(AstaW_RangeBase+AstaW_RangeStep*4) + ">") + T_Rad(AstaW_DamageAoe) + T_CastDurationAuto(AstaW_CastTime, AstaW_IsInvul, AstaW_Duration, AstaW_IsInvul) + T_Push(AstaW_PushRange), T_Bonus("Demon Form (T)", "Amplifies damage (+Agility x " + FormatReal(AstaTW_DmgBonus) + ") and triggers an explosive slam in " + FormatInt(AstaW_DamageAoe2) + " AoE on completion") + T_Bonus("Lv. 5 Mastery", "Replaced by Black Hurricane (W2) for " + FormatReal(AstaW_TimeSwap) + " sec after cast")).setDecor(T_Decor(AstaW_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_432_AstaE_ID takes nothing returns nothing
        call SpellData.create(AstaE_ID, 5, 1, 2, AstaE_DamageAgiBase, AstaE_DamageAgiStep, AstaE_DamageStatic, 0.0, T_Rad(AstaE_DamageAoe) + T_Dur("Duration", AstaE_Duration) + T_Dur("Damage Interval", AstaE_Interval) + T_Push(100) + T_PropS("Control", "Steerable with mouse cursor"), T_Bonus("Demon Form (T)", "Increases AoE by +" + FormatInt(AstaTE_AoeBonus) + "% and adds +Agility x " + FormatReal(AstaE_DamageAgiStep) + " damage per hit") + T_Bonus("Lv. 35 Grade", "Increases movement speed during spin by +" + FormatInt(AstaE_35_bonuspeed) + "%")).setDecor(T_Decor(AstaE_DecorDamage)).setPreviewChannel()
    endfunction

    function WOS_UTB_Init_433_AstaR_ID takes nothing returns nothing
        call SpellData.create(AstaR_ID, 5, 1, 2, AstaR_DamageAgiBase, AstaR_DamageAgiStep, 0.0, 0.0, T_Rad(AstaR_DamageAoe) + T_CastDurationAuto(AstaR_CastTime, AstaR_IsInvul, AstaR_Duration, AstaR_IsInvul) + T_Push(AstaR_PushRange), T_Bonus("Demon Form (T)", "Replaced by Black Divider Strike (R2)")).setDecor(T_Decor(AstaR_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_434_AstaT_ID takes nothing returns nothing
        call SpellData.createUtility(AstaT_ID, 1, T_Dur("Duration", AstaT_Duration) + "Attack Range: +" + I2S(R2I(AstaT_AttackRangeBonus)) + "|n", T_Bonus("Demon Form", "Transforms for " + FormatReal(AstaT_Duration) + " sec, empowering basic abilities and replacing R with R2") + T_Bonus("Lv. 35 Grade", "Unlocks Cataclysm Slam (T2) during transformation")).setDecor(T_Decor(AstaT_DecorDamage)).setPreviewChannel()
    endfunction

    function WOS_UTB_Init_435_AstaF_ID takes nothing returns nothing
        call SpellData.createUtility(AstaF_ID, 1, T_Rad(AstaF_AoE) + T_Dur("Duration", AstaF_Duration) + T_Dur("Pulse Interval", AstaF_Interval) + T_PropS("Mana Burn", FormatReal(AstaF_ManaSteal / 4.0) + "% Max MP per pulse to enemies") + T_PropS("Ally Mana Burn", "within " + FormatInt(AstaF_AllyManaAoE) + ", up to " + FormatInt(AstaF_AllyManaCap) + "% Max MP") + T_PropS("Purge", "Cleanses all debuffs from allies"), T_Bonus("Mobile Cast", "Can be cast while moving without interruption")).setPreviewChannel()
    endfunction

    function WOS_UTB_Init_436_AstaG_ID takes nothing returns nothing
        call SpellData.createUtility(AstaG_ID, 1, T_PropS("Magic Resistance", FormatInt(AstaG_MagRes6) + "% / " + FormatInt(AstaG_MagRes12) + "% / " + FormatInt(AstaG_MagRes25) + "% / " + FormatInt(AstaG_MagRes35) + "%"), T_Bonus("Anti-Magic Passive", "Permanently grants spell resistance, scaling at Hero Lv. 6 / 12 / 25 / 35"))
    endfunction

    function WOS_UTB_Init_437_AstaQ2_ID takes nothing returns nothing

        // --- ВТОРИЧНЫЕ СПОСОБНОСТИ (Form 0) ---
        call SpellData.create(AstaQ2_ID, 5, 1, 2, AstaQ2_DamageAgiBase, AstaQ2_DamageAgiStep, AstaQ2_Damage2StaticBase, AstaQ2_Damage2StaticStep, T_PropS("Projectile Range", T_Steps5(AstaQ2_RangeBase, AstaQ2_RangeStep)) + T_RadExp(AstaQ2_DamageAoe, AstaQ2_DamageAoe2) + T_PropS("Explosion Damage", FormatInt(AstaQ2_ExplosionDamageFactor * 100.0) + "% of wave damage") + T_Prop("Strikes", 2) + T_CastDurationAuto(AstaQ2_CastTime, AstaQ2_IsInvul, AstaQ2_Duration, AstaQ2_IsInvul) + T_Push(150), T_Bonus("Demon Form (T)", "Increases AoE by +" + FormatInt(AstaTQ_AoeBonus) + "% and amplifies damage (+Agility x " + FormatReal(AstaTQ_DmgBonus) + ")")).setDecor(T_DecorExp(AstaQ2_DecorDamage, AstaQ2_DecorExpDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_438_AstaW2_ID takes nothing returns nothing
        call SpellData.create(AstaW2_ID, 5, 1, 2, AstaW2_DamageAgiBase, AstaW2_DamageAgiStep, AstaW2_Damage2StaticBase, AstaW2_Damage2StaticStep, T_Rad(AstaW2_DamageAoe) + T_CastDurationAuto(AstaW2_CastTime, AstaW2_IsInvul, AstaW2_Duration, AstaW2_IsInvul) + T_Stun(AstaW2_Stun) + T_Push(400), T_Bonus("Demon Form (T)", "Amplifies damage (+Agility x " + FormatReal(AstaTW_DmgBonus) + ")")).setDecor(T_Decor(AstaW2_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_439_AstaR2_ID takes nothing returns nothing
        call SpellData.create(AstaR2_ID, 1, 1, 2, AstaR2_DamageAgiBase, AstaR2_DamageAgiStep, 0.0, 0.0, T_Rad(AstaR2_DamageAoe) + T_CastAuto(AstaR2_CastTime, AstaR2_IsInvul) + T_Silence(AstaR2_Silence), T_Bonus("Demon Form (T)", "Locks both Asta and target during execution; active only during Demon Form")).setDecor(T_Decor(AstaR2_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_440_AstaT2_ID takes nothing returns nothing
        call SpellData.create(AstaT2_ID, 1, 1, 2, AstaT2_DamageAgiBase, 0.0, 0.0, 0.0, T_Rad(AstaT2_DamageAoe) + T_CastAuto(AstaT2_CastTime, AstaT2_IsInvul) + T_PropS("Purge", "Cleanses all debuffs from allies"), T_Bonus("Lv. 35 Grade", "Unlocks at Hero Lv. 35; usable once per Demon Form")).setDecor(T_Decor(AstaT2_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_441_AstaQ_ID takes nothing returns nothing

        // --- ДЕМОНИЧЕСКАЯ ФОРМА (Form 1) ---
        call SpellData.createAlt(AstaQ_ID, 1, 5, 1, 2, AstaQ_DamageAgiBase + AstaTQ_DmgBonus, AstaQ_DamageAgiStep, AstaQ_Damage2StaticBase, AstaQ_Damage2StaticStep, T_PropS("Projectile Range", T_Steps5(AstaQ_RangeBase, AstaQ_RangeStep)) + T_RadExp(AstaQ_DamageAoe * (1.0 + AstaTQ_AoeBonus / 100.0), AstaQ_DamageAoe2 * (1.0 + AstaTQ_AoeBonus / 100.0)) + T_CastDurationAuto(AstaQ_CastTime, AstaQ_IsInvul, AstaQ_Duration, AstaQ_IsInvul) + T_Push(150), T_Bonus("Form", "|cff9933ffDemon Form|r") + T_Bonus("Lv. 5 Mastery", "Replaced by Double Slash (Q2) for " + FormatReal(AstaQ_TimeSwap) + " sec after cast")).setDecor(T_DecorExp(AstaQ_DecorDamage, AstaQ_DecorExpDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_442_AstaQ2_ID takes nothing returns nothing
        call SpellData.createAlt(AstaQ2_ID, 1, 5, 1, 2, AstaQ2_DamageAgiBase + AstaTQ_DmgBonus, AstaQ2_DamageAgiStep, AstaQ2_Damage2StaticBase, AstaQ2_Damage2StaticStep, T_PropS("Projectile Range", T_Steps5(AstaQ2_RangeBase, AstaQ2_RangeStep)) + T_RadExp(AstaQ2_DamageAoe * (1.0 + AstaTQ_AoeBonus / 100.0), AstaQ2_DamageAoe2 * (1.0 + AstaTQ_AoeBonus / 100.0)) + T_PropS("Explosion Damage", FormatInt(AstaQ2_ExplosionDamageFactor * 100.0) + "% of wave damage") + T_Prop("Strikes", 2) + T_CastDurationAuto(AstaQ2_CastTime, AstaQ2_IsInvul, AstaQ2_Duration, AstaQ2_IsInvul) + T_Push(150), T_Bonus("Form", "|cff9933ffDemon Form|r")).setDecor(T_DecorExp(AstaQ2_DecorDamage, AstaQ2_DecorExpDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_443_AstaW_ID takes nothing returns nothing
        call SpellData.createAlt(AstaW_ID, 1, 5, 1, 2, AstaW_DamageAgiBase + AstaTW_DmgBonus, AstaW_DamageAgiStep, AstaW_Damage2StaticBase, AstaW_Damage2StaticStep, T_PropS("Dash Range", "<L:" + FormatInt(AstaW_RangeBase) + "/" + FormatInt(AstaW_RangeBase+AstaW_RangeStep) + "/" + FormatInt(AstaW_RangeBase+AstaW_RangeStep*2) + "/" + FormatInt(AstaW_RangeBase+AstaW_RangeStep*3) + "/" + FormatInt(AstaW_RangeBase+AstaW_RangeStep*4) + ">") + T_RadExp(AstaW_DamageAoe, AstaW_DamageAoe2) + T_CastDurationAuto(AstaW_CastTime, AstaW_IsInvul, AstaW_Duration, AstaW_IsInvul) + T_Push(AstaW_PushRange), T_Bonus("Form", "|cff9933ffDemon Form|r") + T_Bonus("Cataclysm Slam", "Explodes in " + FormatInt(AstaW_DamageAoe2) + " AoE on completion, pinning primary target") + T_Bonus("Lv. 5 Mastery", "Replaced by Black Hurricane (W2) for " + FormatReal(AstaW_TimeSwap) + " sec after cast")).setDecor(T_Decor(AstaW_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_444_AstaW2_ID takes nothing returns nothing
        call SpellData.createAlt(AstaW2_ID, 1, 5, 1, 2, AstaW2_DamageAgiBase + AstaTW_DmgBonus, AstaW2_DamageAgiStep, AstaW2_Damage2StaticBase, AstaW2_Damage2StaticStep, T_Rad(AstaW2_DamageAoe) + T_CastDurationAuto(AstaW2_CastTime, AstaW2_IsInvul, AstaW2_Duration, AstaW2_IsInvul) + T_Stun(AstaW2_Stun) + T_Push(400), T_Bonus("Form", "|cff9933ffDemon Form|r")).setDecor(T_Decor(AstaW2_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_445_AstaE_ID takes nothing returns nothing
        call SpellData.createAlt(AstaE_ID, 1, 5, 1, 2, AstaE_DamageAgiBase + AstaE_DamageAgiStep, AstaE_DamageAgiStep, AstaE_DamageStatic, 0.0, T_Rad(AstaE_DamageAoe * (1.0 + AstaTE_AoeBonus / 100.0)) + T_Dur("Duration", AstaE_Duration) + T_Dur("Damage Interval", AstaE_Interval) + T_Push(100) + T_PropS("Control", "Steerable with mouse cursor"), T_Bonus("Form", "|cff9933ffDemon Form|r") + T_Bonus("Lv. 35 Grade", "Increases movement speed during spin by +" + FormatInt(AstaE_35_bonuspeed) + "%")).setDecor(T_Decor(AstaE_DecorDamage)).setPreviewChannel()
    endfunction

    function WOS_UTB_Init_446_AstaR2_ID takes nothing returns nothing
        call SpellData.createAlt(AstaR2_ID, 1, 1, 1, 2, AstaR2_DamageAgiBase, 0.0, 0.0, 0.0, T_Rad(AstaR2_DamageAoe) + T_CastAuto(AstaR2_CastTime, AstaR2_IsInvul) + T_Silence(AstaR2_Silence), T_Bonus("Form", "|cff9933ffDemon Form|r")).setDecor(T_Decor(AstaR2_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_447_AstaT_ID takes nothing returns nothing
        call SpellData.createAlt(AstaT_ID, 1, 1, 0, 0, 0.0, 0.0, 0.0, 0.0, T_Dur("Duration", AstaT_Duration) + "Attack Range: +" + I2S(R2I(AstaT_AttackRangeBonus)) + "|n", T_Bonus("Form", "|cff9933ffDemon Form|r") + T_Bonus("Lv. 35 Grade", "Unlocks Cataclysm Slam (T2)")).setDecor(T_Decor(AstaT_DecorDamage)).setPreviewChannel()
    endfunction

    function WOS_UTB_Init_448_AstaT2_ID takes nothing returns nothing
        call SpellData.createAlt(AstaT2_ID, 1, 1, 1, 2, AstaT2_DamageAgiBase, 0.0, 0.0, 0.0, T_Rad(AstaT2_DamageAoe) + T_CastAuto(AstaT2_CastTime, AstaT2_IsInvul) + T_PropS("Purge", "Cleanses all debuffs from allies"), T_Bonus("Form", "|cff9933ffDemon Form|r") + T_Bonus("Lv. 35 Grade", "Unlocks at Hero Lv. 35")).setDecor(T_Decor(AstaT2_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_449_AstaF_ID takes nothing returns nothing
        call SpellData.createAlt(AstaF_ID, 1, 1, 0, 0, 0.0, 0.0, 0.0, 0.0, T_Rad(AstaF_AoE) + T_Dur("Duration", AstaF_Duration) + T_Dur("Pulse Interval", AstaF_Interval) + T_PropS("Mana Burn", FormatReal(AstaF_ManaSteal / 4.0) + "% Max MP per pulse to enemies") + T_PropS("Ally Mana Burn", "within " + FormatInt(AstaF_AllyManaAoE) + ", up to " + FormatInt(AstaF_AllyManaCap) + "% Max MP") + T_PropS("Purge", "Cleanses all debuffs from allies"), T_Bonus("Form", "|cff9933ffDemon Form|r")).setPreviewChannel()
    endfunction

    function WOS_UTB_Init_450_AstaG_ID takes nothing returns nothing
        call SpellData.createAlt(AstaG_ID, 1, 1, 0, 0, 0.0, 0.0, 0.0, 0.0, T_PropS("Magic Resistance", FormatInt(AstaG_MagRes6) + "% / " + FormatInt(AstaG_MagRes12) + "% / " + FormatInt(AstaG_MagRes25) + "% / " + FormatInt(AstaG_MagRes35) + "%"), T_Bonus("Form", "|cff9933ffDemon Form|r") + T_Bonus("Anti-Magic Passive", "Permanently grants spell resistance, scaling at Hero Lv. 6 / 12 / 25 / 35"))
    endfunction

    function WOS_UTB_Init_451_Asta_ID takes nothing returns nothing
        local HeroData form

        // --- РЕГИСТРАЦИЯ НАБОРОВ КНОПОК ГЕРОЯ ---
        set form = HeroData.create(Asta_ID, 0, AstaQ_ID, AstaW_ID, AstaE_ID, AstaR_ID, AstaT_ID, AstaF_ID, AstaG_ID, AstaQ2_ID, AstaW2_ID, AstaR2_ID)
        call form.addExtra(AstaT2_ID, 0, 0, 0, 0, 0, 0, 0, 0, 0)
    endfunction

    function WOS_UTB_Init_452_Asta_ID takes nothing returns nothing
        local HeroData form
        set form = HeroData.create(Asta_ID, 1, AstaQ_ID, AstaW_ID, AstaE_ID, AstaR2_ID, AstaT_ID, AstaF_ID, AstaG_ID, AstaT2_ID, AstaQ2_ID, AstaW2_ID)
        call form.addExtra(0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
    endfunction

    function WOS_UTB_Init_453_GojoQ_ID takes nothing returns nothing
        
        // ===================================
        // 7. Годжо Сатору (Gojo_ID) -> Интеллект (3)
        // ===================================
        call SpellData.create(GojoQ_ID, 5, 1, 3, GojoQ_DamageIntBase, GojoQ_DamageIntStep, GojoQ_Damage2StaticBase, GojoQ_Damage2StaticStep, "Radius: <L:" + I2S(R2I(GojoQ_DamageAoe)) + "/" + I2S(R2I(GojoQ_DamageAoe)) + "/" + I2S(R2I(GojoQLvl2_DamageAoe)) + "/" + I2S(R2I(GojoQLvl2_DamageAoe)) + "/" + I2S(R2I(GojoQLvl3_DamageAoe)) + ">|n" + T_Push(GojoQ_PushRange), "").setPreviewChannel().setPreviewDirected().setDecor("20 / 50 / 100")
    endfunction

    function WOS_UTB_Init_454_GojoW_ID takes nothing returns nothing
        call SpellData.create(GojoW_ID, 5, 2, 3, GojoW_DamageIntBase, GojoW_DamageIntStep, GojoW_Damage2StaticBase, GojoW_Damage2StaticStep, "Radius: <L:" + I2S(R2I(GojoW_DamageAoe)) + "/" + I2S(R2I(GojoW_DamageAoe)) + "/" + I2S(R2I(GojoWLvl2_DamageAoe)) + "/" + I2S(R2I(GojoWLvl2_DamageAoe)) + "/" + I2S(R2I(GojoWLvl3_DamageAoe)) + ">|n" + T_Push(GojoW_PushRange), "").setPreviewChannel().setPreviewDirected().setDecor("20 / 50 / 100").addMech(T_PropS("Iframe", "1.59 sec (Lv. 5)"))
    endfunction

    function WOS_UTB_Init_455_GojoE_ID takes nothing returns nothing
        call SpellData.createUtility(GojoE_ID, 5, "Duration: <L:" + FormatReal(GojoE_Duration) + "/" + FormatReal(GojoE_Duration+GojoE_AddDuration) + "/" + FormatReal(GojoE_Duration+GojoE_AddDuration*2) + "/" + FormatReal(GojoE_Duration+GojoE_AddDuration*3) + "/" + FormatReal(GojoE_MaxDuration) + "> sec", T_Bonus("Ability Lv. 5", "Free for " + FormatReal(GojoE_MaxDuration) + " sec, then drains " + FormatReal(GojoE_Lvl5Manacost) + "% Max Mana per sec with no time limit. Ends below 100 mana or when cancelled"))
    endfunction

    function WOS_UTB_Init_456_GojoR_ID takes nothing returns nothing
        call SpellData.createSimple(GojoR_ID, 5, 2, 3, GojoR_DamageIntFirst, GojoR_DamageIntFirst, T_Rad(GojoR_DamageAoe) + "Duration: <L:" + FormatReal(GojoR_DurationBase) + "/" + FormatReal(GojoR_DurationBase+GojoR_DurationStep) + "/" + FormatReal(GojoR_DurationBase+GojoR_DurationStep*2) + "/" + FormatReal(GojoR_DurationBase+GojoR_DurationStep*3) + "/" + FormatReal(GojoR_DurationBase+GojoR_DurationStep*4) + "> sec|n" + T_Stun(GojoR_StunTime) + "Tick Damage: Intelligence x <L:" + FormatReal(GojoR_DamageIntBase) + "/" + FormatReal(GojoR_DamageIntBase+GojoR_DamageIntStep) + "/" + FormatReal(GojoR_DamageIntBase+GojoR_DamageIntStep*2) + "/" + FormatReal(GojoR_DamageIntBase+GojoR_DamageIntStep*3) + "/" + FormatReal(GojoR_DamageIntBase+GojoR_DamageIntStep*4) + "> every 1.8 sec", T_Bonus("Lv. 35", "+" + I2S(R2I(GojoR_35lvl_AddAoe)) + " Radius")).setPreviewChannel().setPreviewDirected().setDecor("50 / 100").addMech(T_Invul(1.5))
    endfunction

    function WOS_UTB_Init_457_GojoT_ID takes nothing returns nothing
        call SpellData.createSimple(GojoT_ID, 1, 2, 3, GojoT_DamageIntBase, 0.0, T_Rad(GojoT_DamageAoe) + T_Push(GojoT_PushRange), "").setPreviewChannel().setPreviewDirected().setDecor("100").addMech(T_Invul(4.89))
    endfunction

    function WOS_UTB_Init_458_GojoF_ID takes nothing returns nothing
        call SpellData.createUtility(GojoF_ID, 1, "Passive|nMana Restore: " + FormatReal(Gojo_F_ManaRestore) + "% for " + FormatReal(Gojo_F_ManaRestoreTime) + " sec", "")
    endfunction

    function WOS_UTB_Init_459_GojoQ2_ID takes nothing returns nothing
        call SpellData.create(GojoQ2_ID, 1, 1, 3, GojoQ_DamageIntBase + (GojoQ_DamageIntStep * 6.0), 0.0, GojoQ_Damage2StaticBase + (GojoQ_Damage2StaticStep * 5.0), 0.0, T_Rad(GojoQLvl3_DamageAoe) + "Pulls enemies towards the center", "").setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_460_GojoW2_ID takes nothing returns nothing
        call SpellData.create(GojoW2_ID, 1, 2, 3, GojoW_DamageIntBase + (GojoW_DamageIntStep * 6.0), 0.0, GojoW_Damage2StaticBase + (GojoW_Damage2StaticStep * 5.0), 0.0, T_Rad(GojoWLvl3_DamageAoe), "").setPreviewChannel().setPreviewDirected().addMech(T_Invul(1.2))
    endfunction

    function WOS_UTB_Init_461_GojoE2_ID takes nothing returns nothing
        call SpellData.createUtility(GojoE2_ID, 1, "Cancels the active Eternity effect.", "").setPreviewChannel()
    endfunction

    function WOS_UTB_Init_462_GojoRQ_ID takes nothing returns nothing
        call SpellData.createSimple(GojoRQ_ID, 5, 1, 4, GojoRQ_Damage, 0.0, T_Rad(GojoRQ_DamageAoe) + T_Stun(GojoRQ_Stun), "").setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_463_GojoRW_ID takes nothing returns nothing
        call SpellData.createUtility(GojoRW_ID, 5, "", "").setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_464_GojoRR_ID takes nothing returns nothing
        call SpellData.createUtility(GojoRR_ID, 5, "", "").setPreviewChannel()
    endfunction

    function WOS_UTB_Init_465_GojoT2_ID takes nothing returns nothing
        call SpellData.createSimple(GojoT2_ID, 1, 2, 3, GojoT_DamageIntBase, 0.0, T_Rad(GojoT_DamageAoe) + T_Push(GojoT_PushRange), "").setCooldownFrom(GojoT_ID).setPreviewChannel()
    endfunction

    function WOS_UTB_Init_466_Gojo_ID takes nothing returns nothing
        local HeroData form
        
        set form = HeroData.create(Gojo_ID, 0, GojoQ_ID, GojoW_ID, GojoE_ID, GojoR_ID, GojoT2_ID, GojoF_ID, GojoQ2_ID, GojoW2_ID, GojoE2_ID, GojoRR_ID)
        call form.addExtra(GojoT_ID, GojoRQ_ID, GojoRW_ID, GojoRCancel_ID, 0, 0, 0, 0, 0, 0)
    endfunction

    function WOS_UTB_Init_467_BambiettaQ_ID takes nothing returns nothing
        
        // ===========================================================================
        // 8. Бамбиетта Бастербайн (Bambietta_ID) -> Ловкость (2)
        // ===========================================================================
        // --- БАЗОВАЯ ФОРМА (Form 0) ---
        // --- БАЗОВАЯ ФОРМА (Form 0) ---
        call SpellData.create(BambiettaQ_ID, 5, 2, 2, BambiettaQ_DamageAgiBase, BambiettaQ_DamageAgiStep, BambiettaQ_Damage2StaticBase, BambiettaQ_Damage2StaticStep, T_RadExp(BambiettaQ_DamageAoe, BambiettaQ_DamageAoe2) + T_CastAuto(BambiettaQ_CastTime, BambiettaQ_IsInvul), T_Bonus("Vollstandig (T)", "Increases damage (+Agility x " + FormatInt(BambiettaTQ_DamageAgiBase - BambiettaQ_DamageAgiBase) + "), +" + FormatInt(BambiettaTQ_RangeBase - BambiettaQ_RangeBase) + " Range and fires 3 shells")).setDecor(T_DecorExp(BambiettaQ_DecorDamage, BambiettaQ_ExplosionDecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_468_BambiettaW_ID takes nothing returns nothing
        call SpellData.create(BambiettaW_ID, 5, 2, 2, BambiettaW_DamageAgiBase, BambiettaW_DamageAgiStep, BambiettaW_Damage2StaticBase, BambiettaW_Damage2StaticStep, T_RadExp(BambiettaW_DamageAoe, BambiettaW_DamageAoe2) + T_CastAuto(BambiettaW_CastTime, BambiettaW_IsInvul) + T_Prop("Shells", 5), T_Bonus("Vollstandig (T)", "Transforms into a dash with homing explosions (+Agility x " + FormatInt(BambiettaTW_DamageAgiBase - BambiettaW_DamageAgiBase) + ")")).setDecor(T_DecorExp(BambiettaW_DecorDamage, BambiettaW_ExplosionDecorDamage)).setPreviewChannel()
    endfunction

    function WOS_UTB_Init_469_BambiettaE_ID takes nothing returns nothing
        call SpellData.create(BambiettaE_ID, 5, 2, 2, BambiettaE_DamageAgiBase, BambiettaE_DamageAgiStep, HeroE_StaticDamage, 0.0, T_RadExp(BambiettaE_DamageAoe, BambiettaE_DamageAoe2) + T_CastAuto(BambiettaE_CastTime, BambiettaE_IsInvul) + T_Slow(I2R(BambiettaE_Slow), I2R(BambiettaE_SlowDuration)) + T_Prop("Shells", 3), T_Bonus("Vollstandig (T)", "Fires " + I2S(BambiettaTE_Shells) + " mini-bombs with micro-stun")).setDecor(T_DecorExp(BambiettaE_DecorDamage, BambiettaE_ExplosionDecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_470_BambiettaR_ID takes nothing returns nothing
        call SpellData.createSimple(BambiettaR_ID, 5, 2, 2, BambiettaR_DamageAgiBase, BambiettaR_DamageAgiStep, T_Rad(BambiettaR_DamageAoe) + T_CastDurationAuto(BambiettaR_CastTime, BambiettaR_IsInvul, BambiettaR_Duration, BambiettaR_IsInvul) + T_Push(BambiettaR_PushRange), T_Bonus("Vollstandig (T)", "Increases damage (+Agility x " + FormatInt(BambiettaTR_DamageAgiBase - BambiettaR_DamageAgiBase) + "), Radius (" + FormatInt(BambiettaTR_DamageAoe) + ") and Knockback (" + FormatInt(BambiettaTR_PushRange) + ")")).setDecor(T_Decor(BambiettaR_DecorDamage)).setPreviewChannel()
    endfunction

    function WOS_UTB_Init_471_BambiettaT_ID takes nothing returns nothing
        call SpellData.createUtility(BambiettaT_ID, 1, T_Duration(BambiettaT_Duration) + T_CastAuto(BambiettaT_CastTime, BambiettaT_IsInvul) + "Reduces active skill cooldowns by " + FormatInt(BambiettaT_ReduceCD) + " sec|nGrants 2 charges of The Explode (G)", T_Bonus("Form", "Unlocks Vollstandig skills and Rain of Carnage (T2)")).setDecor(T_Decor(BambiettaT_DecorDamage)).setPreviewChannel()
    endfunction

    function WOS_UTB_Init_472_BambiettaG_ID takes nothing returns nothing
        call SpellData.createUtility(BambiettaG_ID, 1, T_Rad(400.0) + "Base Damage: Agility x" + FormatReal(BambiettaG_DamageAgi) + "|n" + T_Dur("Recharge CD", BambiettaG_CD), T_Bonus("Lv. " + I2S(BambiettaG_Lvl_Stacks), "Stores " + I2S(BambiettaG_Stacks25) + " charges") + T_Bonus("Vollstandig (T)", "Stores " + I2S(BambiettaG_StacksT) + " charges")).setDecor(T_Decor(BambiettaG_DecorDamage))
    endfunction

    function WOS_UTB_Init_473_BambiettaQ_ID takes nothing returns nothing

        // --- ФОРМА VOLLSTANDIG (Form 1) ---
        call SpellData.createAlt(BambiettaQ_ID, 1, 5, 2, 2, BambiettaTQ_DamageAgiBase, BambiettaTQ_DamageAgiStep, BambiettaQ_Damage2StaticBase, BambiettaQ_Damage2StaticStep, T_RadExp(BambiettaTQ_DamageAoe, BambiettaTQ_DamageAoe2) + T_CastAuto(BambiettaTQ_CastTime, BambiettaTQ_IsInvul) + T_Prop("Shells", 3), T_Bonus("Form", "|cffFF0000Vollstandig Form|r")).setDecor(T_DecorExp(BambiettaTQ_DecorDamage, BambiettaTQ_ExplosionDecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_474_BambiettaW_ID takes nothing returns nothing
        call SpellData.createAlt(BambiettaW_ID, 1, 5, 2, 2, BambiettaTW_DamageAgiBase, BambiettaTW_DamageAgiStep, BambiettaW_Damage2StaticBase, BambiettaW_Damage2StaticStep, T_RadExp(BambiettaTW_DamageAoe, BambiettaTW_DamageAoe2) + T_CastDurationAuto(BambiettaTW_CastTime, BambiettaTW_IsInvul, BambiettaTW_Duration, BambiettaTW_IsInvul), T_Bonus("Form", "|cffFF0000Vollstandig Form|r")).setDecor(T_Decor(BambiettaTW_DecorDamage)).setPreviewChannel()
    endfunction

    function WOS_UTB_Init_475_BambiettaE_ID takes nothing returns nothing
        call SpellData.createAlt(BambiettaE_ID, 1, 5, 2, 2, BambiettaTE_DamageAgiBase * I2R(BambiettaTE_Shells) / BambiettaTE_DamageDivisor, BambiettaTE_DamageAgiStep * I2R(BambiettaTE_Shells) / BambiettaTE_DamageDivisor, 0.0, 0.0, T_Rad(BambiettaTE_DamageAoe) + T_CastDurationAuto(BambiettaTE_CastTime, BambiettaTE_IsInvul, BambiettaTE_Duration, BambiettaTE_IsInvul) + T_Stun(BambiettaTE_Stun) + T_Slow(I2R(BambiettaE_Slow), I2R(BambiettaE_SlowDuration)) + T_Prop("Shells", I2R(BambiettaTE_Shells)), T_Bonus("Form", "|cffFF0000Vollstandig Form|r")).setDecor(T_Decor(BambiettaTE_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_476_BambiettaR_ID takes nothing returns nothing
        call SpellData.createAlt(BambiettaR_ID, 1, 5, 2, 2, BambiettaTR_DamageAgiBase, BambiettaTR_DamageAgiStep, 0.0, 0.0, T_Rad(BambiettaTR_DamageAoe) + T_CastDurationAuto(BambiettaTR_CastTime, BambiettaTR_IsInvul, BambiettaTR_Duration, BambiettaTR_IsInvul) + T_Push(BambiettaTR_PushRange), T_Bonus("Form", "|cffFF0000Vollstandig Form|r")).setDecor(T_Decor(BambiettaTR_DecorDamage)).setPreviewChannel()
    endfunction

    function WOS_UTB_Init_477_BambiettaT2_ID takes nothing returns nothing
        call SpellData.createSimple(BambiettaT2_ID, 1, 2, 2, BambiettaTT_DamageAgiBase, 0.0, T_RadExp(BambiettaTT_DamageAoe, BambiettaTT_DamageAoe2) + T_Dur("Duration", BambiettaTT_Duration) + T_PropS("Iframe", FormatReal(BambiettaTT_Duration - 0.9) + " sec (from 0.9 sec until landing)") + T_Prop("Explosions", 21), T_Bonus("Form", "|cffFF0000Vollstandig Form|r")).setDecor(T_Decor(BambiettaTT_DecorDamage)).setPreviewChannel()
    endfunction

    function WOS_UTB_Init_478_Bambietta_ID takes nothing returns nothing
        local HeroData form

        // Регистрация обеих форм
        set form = HeroData.create(Bambietta_ID, 0, BambiettaQ_ID, BambiettaW_ID, BambiettaE_ID, BambiettaR_ID, BambiettaT_ID, BambiettaG_ID, 0, 0, 0, 0)
    endfunction

    function WOS_UTB_Init_479_Bambietta_ID takes nothing returns nothing
        local HeroData form
        set form = HeroData.create(Bambietta_ID, 1, BambiettaQ_ID, BambiettaW_ID, BambiettaE_ID, BambiettaR_ID, BambiettaT2_ID, BambiettaG_ID, 0, 0, 0, 0)
    endfunction

    function WOS_UTB_Init_480_Bambietta2_ID takes nothing returns nothing
        local HeroData form
        set form = HeroData.create(Bambietta2_ID, 1, BambiettaQ_ID, BambiettaW_ID, BambiettaE_ID, BambiettaR_ID, BambiettaT2_ID, BambiettaG_ID, 0, 0, 0, 0)
    endfunction

    function WOS_UTB_Init_481_KyorakuE4_ID takes nothing returns nothing
        call SpellData.createSimple(KyorakuE4_ID, 5, 2, 2, KyorakuE4_DamageAgi, 0.0, T_Rad(KyorakuE_DamageAoe) + T_PropS("Slashes", I2S(KyorakuE4_Slashes)) + T_Prop("Max distance to the cage", KyorakuE4_MaxRange) + T_Prop("Flight past the center", KyorakuE4_FlyPast), T_Bonus("Lv. " + I2S(KyorakuE4_Level), "Replaces E while the Bushogoma cage exists")).setPreviewChannel()
    endfunction

    function WOS_UTB_Init_482_RimuruG3_2_ID takes nothing returns nothing
        call SpellData.createSimple(RimuruG3_2_ID, 1, 2, 3, RimuruR2_DamageIntBase + RimuruR2_DamageIntStep * 4, 0.0, T_Rad(RimuruR2_DamageAoe) + T_Slow(RimuruR2_Slow, RimuruR2_SlowDuration), "").setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_483_AlterSaberF_Active_ID takes nothing returns nothing
        call SpellData.createUtility(AlterSaberF_Active_ID, 1, "Toggle (F)|nAlways: " + FormatReal(AlterSaberF_DamageFromCurrentMana) + "% Current Mana as bonus attack damage|nOn: each hit also burns " + FormatReal(AlterSaberF_ManaBurnBase) + "% Current Mana (" + FormatReal(AlterSaberF_ManaBurnMorph) + "% in R form) and deals x" + FormatReal(AlterSaberF_BurnDamageMultiplier) + " of the burned mana as bonus damage; " + FormatReal(AlterSaberF_ManaToT) + "% of the burned mana is added to the next T damage", "Hero Lv. 35: attacks reduce Q cooldown by 1 sec")
    endfunction

    // One job per ability: a single Frostnova job exceeded the op limit and skipped T/F/HeroData.
    function WOS_UTB_Init_484_FrostnovaQ_ID takes nothing returns nothing
        call SpellData.create(FrostnovaQ_ID, 5, 2, 3, FrostnovaQ_DamageIntBase, FrostnovaQ_DamageIntStep, FrostnovaQ_DamageStatic, 0.0, T_Rad(FrostnovaQ_Aoe) + T_Dur("Between Throws", FrostnovaQ_UseCooldown) + T_Stun(FrostnovaQ_Stun) + T_PropS("Charges", "<L:2/3/4/5/6>") + T_Dur("Recharge", FrostnovaQ_Recharge), T_Bonus("Hero Lv. 35", "+" + FormatInt(FrostnovaQ_RangeBonus35) + " range.") + T_Bonus("Winter's Scar", "Pierces enemies, +" + I2S(R2I((FrostnovaTQ_SpeedMultiplier - 1.0) * 100.0 + 0.5)) + "% speed.")).setDecor(T_Decor(FrostnovaQ_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_485_FrostnovaW_ID takes nothing returns nothing
        call SpellData.create(FrostnovaW_ID, 5, 2, 3, FrostnovaW_DamageIntBase, FrostnovaW_DamageIntStep, FrostnovaW_DamageStatic, 0.0, T_Rad(FrostnovaW_Aoe) + T_CastAuto(FrostnovaW_Preparation, FrostnovaW_IsInvul) + T_Push(FrostnovaW_Push), "Knockback weakens the farther the wave travels (x" + FormatReal(FrostnovaW_PushFalloff) + " at max range)." + T_Bonus("Hero Lv. 25", "+" + FormatInt((FrostnovaW_SpeedBonus25 - 1.0) * 100.0) + "% wave speed.") + T_Bonus("Hero Lv. 35", "+" + FormatInt(FrostnovaW_RangeBonus35) + " range.") + T_Bonus("Winter's Scar", "3 waves, knockback " + FormatInt(FrostnovaTW_Push) + "; does not push enemies out of Icefield.") + T_PropS("Iframe", FormatReal(FrostnovaW_Preparation) + " sec (Winter's Scar)")).setDecor(T_Decor(FrostnovaW_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_486_FrostnovaE_ID takes nothing returns nothing
        call SpellData.createSimple(FrostnovaE_ID, 5, 2, 3, FrostnovaE_BurstDamageIntBase, FrostnovaE_BurstDamageIntStep, T_PropS("E bonus", "+" + FormatInt(HeroE_StaticDamage) + " damage in total, split over the hits") + T_Cast(FrostnovaE_Preparation) + T_PropS("Field damage / sec", "INT x <L:0.30/0.35/0.40/0.45/0.50>") + T_Rad(FrostnovaE_Aoe) + T_Dur("Field", FrostnovaE_Duration) + T_PropS("HP regen in field / sec", T_L5(FrostnovaE_HpRegenStep, FrostnovaE_HpRegenStep)), "Removes Frostnova's debuffs. Inside the field: enemies get -" + FormatInt(FrostnovaE_HealCut * 100.0) + "% healing, Frostnova takes -" + FormatInt(FrostnovaE_Resist * 100.0) + "% damage and regenerates HP." + T_Bonus("Winter's Scar", "Burst stuns for " + FormatReal(FrostnovaTE_Stun) + " sec when the cast ends. Aura (" + FormatInt(FrostnovaTE_Aoe) + "): INT x " + FormatReal(FrostnovaTE_DamageInt) + "/sec.")).setDecor(T_Decor(FrostnovaE_DecorDamage)).setPreviewChannel()
    endfunction

    function WOS_UTB_Init_487_FrostnovaR_ID takes nothing returns nothing
        call SpellData.createSimple(FrostnovaR_ID, 5, 2, 3, FrostnovaR_DamageIntBase, FrostnovaR_DamageIntStep, T_Rad(FrostnovaR_Aoe) + T_Cast(FrostnovaR_Formation) + T_PropS("Duration", T_L5(FrostnovaR_Duration, FrostnovaR_DurationStep) + " sec") + T_PropS("Total damage", "INT x <L:" + FormatReal(FrostnovaR_DamageIntBase * FrostnovaR_Duration) + "/" + FormatReal((FrostnovaR_DamageIntBase + FrostnovaR_DamageIntStep) * (FrostnovaR_Duration + FrostnovaR_DurationStep)) + "/" + FormatReal((FrostnovaR_DamageIntBase + FrostnovaR_DamageIntStep * 2) * (FrostnovaR_Duration + FrostnovaR_DurationStep * 2)) + "/" + FormatReal((FrostnovaR_DamageIntBase + FrostnovaR_DamageIntStep * 3) * (FrostnovaR_Duration + FrostnovaR_DurationStep * 3)) + "/" + FormatReal((FrostnovaR_DamageIntBase + FrostnovaR_DamageIntStep * 4) * (FrostnovaR_Duration + FrostnovaR_DurationStep * 4)) + ">"), "+INT x " + FormatReal(FrostnovaR_StackDamageInt) + " damage per second for each Yeti Princess stack on the target." + T_Bonus("Winter's Scar", "Root " + FormatReal(FrostnovaTR_StartRoot) + " sec on cast; exiting into the " + FormatInt(FrostnovaTR_ExitBand) + "-range outer band roots for " + FormatReal(FrostnovaTR_ExitRoot) + " sec (once per target per field). Random bursts every " + FormatReal(FrostnovaTR_BurstPeriod) + " sec: INT x " + FormatReal(FrostnovaTR_BurstDamageInt) + " in " + FormatInt(FrostnovaTR_BurstAoe) + ".")).setDecor(T_Decor(FrostnovaR_DecorDamage)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_488_FrostnovaT_ID takes nothing returns nothing
        call SpellData.createUtility(FrostnovaT_ID, 1, T_Dur("Duration", FrostnovaT_Duration) + T_Dur("Shield", FrostnovaT_ShieldDuration) + T_Prop("W/E/R cooldown cut", FrostnovaT_CooldownReduction), "Refills Q, cuts W/E/R cooldowns. Shield blocks one hit. A new verse cast with Q, W or E renews it.").setPreviewChannel()
    endfunction

    function WOS_UTB_Init_489_FrostnovaF_ID takes nothing returns nothing
        call SpellData.createUtility(FrostnovaF_ID, 1, T_Prop("Max stacks", I2R(FrostnovaF_MaxStacks)), "5% slow per stack, " + FormatReal(FrostnovaF_Duration) + " sec, INT x " + FormatReal(FrostnovaF_DamageInt) + " magic damage/stack/sec (from Hero Lv. " + I2S(FrostnovaF_RequiredLevel) + "). Stacks carry into Winter's Scar." + T_Bonus("Winter's Scar", "Works from Lv. 1: 6% per stack, " + FormatReal(FrostnovaTF_Duration) + " sec, INT x " + FormatReal(FrostnovaTF_DamageInt) + " magic damage/stack/sec. Dispellable.") + T_Bonus("Hero Lv. 35", "INT x " + FormatReal(FrostnovaF_DamageInt35) + " per stack/sec; Winter's Scar INT x " + FormatReal(FrostnovaTF_DamageInt35) + "."))
    endfunction

    function WOS_UTB_Init_490_Frostnova takes nothing returns nothing
        local HeroData form
        set form = HeroData.create(Frostnova_ID, 0, FrostnovaQ_ID, FrostnovaW_ID, FrostnovaE_ID, FrostnovaR_ID, FrostnovaT_ID, FrostnovaF_ID, 0, 0, 0, 0)
    endfunction

    function WOS_UTB_Init_491_InoriE2_ID takes nothing returns nothing
        call SpellData.createUtility(InoriE2_ID, 1, "Inori's damage ignores up to " + FormatReal(InoriT2_ResistPenetration) + "% physical and magic resistance.|nEvery " + FormatReal(InoriT2_BeamInterval + 0.03) + " sec, an Apocalypse beam hits a random point within " + I2S(R2I(InoriT_CrystalMaxRange)) + " range: Intelligence x " + FormatReal(InoriT2_DamageIntBase) + " magic damage", "")
    endfunction

    function WOS_UTB_Init_492_FrierenTR_ID takes nothing returns nothing
        call SpellData.createAlt(FrierenR_ID, 1, 5, 1, 3, FrierenTR_DamageIntBase, 0.0, 0.0, 0.0, T_Rad(FrierenTR_DamageAoe) + T_Stun(FrierenTR_Stun) + T_Dur("Golem Duration", FrierenTR_Duration), "Drops a golem at the target point. Impact deals physical damage and stuns enemies. The golem remains as a summon; it does not mirror Frieren's spells.").setPreviewChannel().setPreviewDirected()
    endfunction

    // Altair (Re:Creators): one job per ability (op limit).
    function WOS_UTB_Init_494_AltairQ_ID takes nothing returns nothing
        call SpellData.create(AltairQ_ID, 5, 1, 3, AltairQ_DamageIntBase, AltairQ_DamageIntStep, AltairQ_DamageStatic, AltairQ_DamageStaticStep, T_Rad(AltairQ_Aoe) + T_Stun(AltairQ_Stun), "Physical damage is the total of the burst (4 pulses).").setDecor(T_Decor(AltairQ_Decor)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_495_AltairW_ID takes nothing returns nothing
        call SpellData.create(AltairW_ID, 5, 1, 3, AltairW_DamageIntBase, AltairW_DamageIntStep, AltairW_DamageStatic, AltairW_DamageStaticStep, T_PropS("Shield Break", "4 sec"), T_Bonus("Ally", "Shield blocks one hit of " + FormatInt(AltairW_ShieldMinDamage) + "+ for 3 sec; heals INT x <L:1/1.25/1.5/1.75/2> over <L:3/4/5/6/7> sec. Enemies hitting the ally take INT x <L:1/2/3/4/5> physical damage from falling blades.") + T_Bonus("Hero Lv. " + I2S(AltairW_SelfShieldLevel), "Altair also gains the shield, whether W targets an ally or an enemy.") + T_Bonus("Hero Lv. 35", "Shield Break +3 sec (7 sec). Enemy is Erased for " + FormatReal(AltairW_EnhancedTime) + " sec: positive buffs are removed constantly.")).setDecor(T_Decor(AltairW_Decor)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_496_AltairE_ID takes nothing returns nothing
        call SpellData.create(AltairE_ID, 5, 2, 3, AltairE_DamageIntBase, AltairE_DamageIntStep, HeroE_StaticDamage, 0.0, T_Rad(AltairE_Aoe) + T_PropS("Hero cooldowns", "-" + FormatInt(AltairE_CooldownReduction) + " sec"), "Restores destroyed decorations and a derailed round-end train in the area.").setPreviewChannel()
    endfunction

    function WOS_UTB_Init_497_AltairR_ID takes nothing returns nothing
        call SpellData.createSimple(AltairR_ID, 5, 1, 3, 1.0, 0.5, T_Rad(AltairR_Aoe) + T_PropS("Copies", "<L:3/4/5/6/7>") + T_Prop("Throw range", AltairR_FlightRange) + T_Dur("Copies kept", AltairR_Window) + T_Dur("Cooldown after volley", AltairR_Cooldown), "Phys. damage above: each copy in flight hits an enemy once and carries it to the blast." + T_Bonus("Explosion", "100 / 200 / 200 / 400 by object size + INT x " + FormatReal(AltairR_DamageInt) + " physical damage and a stun. Barrels, hydrants, vending machines and cars explode too (red barrel x1.5); barrel + vending machine = Overload.") + T_Bonus("Nothing to copy", FormatInt(AltairR_EmptyCooldown) + " sec cooldown.") + T_Bonus("Hero Lv. 35", "Can copy the round-end train: x" + FormatReal(AltairR_TrainRangeMult) + " range; its blast deals only the train's pure damage (no physical) and applies Overload.")).setDecor(T_Decor(AltairR_DecorSmall) + " (buildings, train: " + T_Decor(AltairR_DecorHeavy) + ")").setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_498_AltairT_ID takes nothing returns nothing
        call SpellData.createUtility(AltairT_ID, 1, T_PropS("Units", "up to " + I2S(AltairT_MaxMembers)) + T_Rad(AltairT_Aoe) + T_Prop("Enter range", AltairT_NearRadius) + T_Dur("Enter time", AltairT_NearTime) + T_Dur("Duration", AltairT_Duration) + T_Dur("Portal grows", AltairT_GrowTime) + T_Slow(AltairT_SlowPercent, AltairT_SlowTime), "The open portal slows enemies within " + FormatInt(R2I(AltairT_Aoe)) + " (renewed when it runs out). Every enemy within " + FormatInt(R2I(AltairT_Aoe)) + " is dragged toward the portal, faster the longer they stay (" + FormatInt(R2I(AltairT_EnemyDragStep / 0.03)) + " to " + FormatInt(R2I(AltairT_EnemyDragStepMax / 0.03)) + " per sec over " + FormatReal(AltairT_DragRampTime) + " sec): walking away works only right away, later only a dash or blink saves them. Invulnerable heroes are not pulled. Any hero, ally or enemy (not invulnerable), that stays within " + FormatInt(R2I(AltairT_NearRadius)) + " of the portal for " + FormatReal(AltairT_NearTime) + " sec in a row is blinked into the realm; stepping out restarts the count." + T_Bonus("Channel", "Altair channels while the portal grows (" + FormatReal(AltairT_GrowTime) + " sec). Interrupted: no portal, T goes on a " + FormatInt(R2I(AltairT_InterruptCooldown)) + " sec cooldown.") + T_Bonus("Relocate (T2)", "While the realm is open, T becomes Relocate Portal: no cooldown, any distance, only inside the Arena; the old portal fades in " + FormatReal(AltairT_RelocateFade) + " sec, the new one appears in " + FormatReal(AltairT2_AppearTime) + " sec.") + T_Bonus("Close (G)", "Ends the realm early.") + T_Bonus("Hero Lv. 35", "+" + FormatInt(AltairT_DurationLevel35) + " sec (" + FormatInt(AltairT_Duration + AltairT_DurationLevel35) + " sec).")).setDecor(T_Decor(AltairT_Decor) + " / sec")
    endfunction

    function WOS_UTB_Init_499_AltairF_ID takes nothing returns nothing
        call SpellData.createUtility(AltairF_ID, 1, T_Prop("Blocks a hit above", AltairF_MinDamage) + T_PropS("Swords", I2S(AltairF_Swords)) + T_Dur("Duration", AltairF_Duration), T_Bonus("Hero level 35", "Cooldown " + FormatReal(AltairF_Cooldown35) + " sec.") + T_Bonus("Sword stacks", "From hero level " + I2S(AltairSF_StackStartLevel) + ": +1 every 7 / 6 / 5 / 4 / 3 sec (hero level 12 / 18 / 25 / 30 / 35), +" + I2S(AltairSF_DeathStacks) + " per hero death, +" + I2S(AltairSF_UnitDeathStacks) + " per unit death. Max: hero level + " + I2S(AltairSF_StackBonus) + "."))
    endfunction

    function WOS_UTB_Init_500_AltairG_ID takes nothing returns nothing
        call SpellData.createUtility(AltairG_ID, 1, T_PropS("Requires", I2S(AltairG_RequiredStacks) + " sword stacks") + T_PropS("On entry", "+" + I2S(AltairG_EnterStacks) + " sword stacks") + T_Dur("Form lock", Altair_SwitchLock), "")
    endfunction

    function WOS_UTB_Init_501_AltairSQ_ID takes nothing returns nothing
        call SpellData.create(AltairSQ_ID, 5, 1, 3, AltairSQ_DamageIntBase, AltairSQ_DamageIntStep, AltairSQ_DamageStatic, 0.0, T_PropS("Cost", I2S(AltairSQ_Cost) + " sword stacks"),"Physical spell. Every hit also triggers attack effects as a hit for " + FormatReal(AltairSQ_OnHitAtk) + " x attack (bonus damage).").setDecor(T_Decor(AltairSQ_Decor)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_502_AltairSW_ID takes nothing returns nothing
        call SpellData.create(AltairSW_ID, 5, 1, 3, AltairGW_DamageIntBase, AltairGW_DamageIntStep, AltairGW_DamageStatic, 0.0, T_PropS("Cost", I2S(AltairSW_Cost) + " sword stacks") + T_PropS("Swords", I2S(AltairGW_Swords)) + T_Rad(AltairGW_Aoe2) + T_Stun(AltairGW_Stun) + T_PropS("Sword Flight", "<L:1250/1350/1450/1550/1650>") + T_Dur("Shield", AltairGW_CastTime + AltairGW_ShieldExtra), "Physical damage per sword. A shield absorbs damage during the cast. The first sword on each target triggers attack effects as a hit for " + FormatReal(AltairGW_OnHitAtk) + " x attack (bonus damage).").setDecor(T_Decor(AltairGW_ExplosionDecor)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_503_AltairSE_ID takes nothing returns nothing
        call SpellData.createSimple(AltairSE_ID, 5, 1, 3, AltairSE_DamageIntBase, AltairSE_DamageIntStep, T_PropS("Cost", I2S(AltairSE_Cost) + " / " + I2S(AltairSE_CostMax) + " sword stacks") + T_Rad(AltairSE_Aoe) + T_Dur("Duration", AltairSE_Duration) + T_PropS("Hit every", "<L:0.75/0.65/0.55/0.45/0.35> sec"), T_Bonus("Recast", "Up to " + I2S(AltairSE_MaxStacks) + " stacks. Each additional stack reduces the base tick interval by " + FormatReal(100.0 * AltairSE_PeriodCut) + "% and adds " + FormatReal(100.0 * AltairSE_PowerStep) + "% base damage.") + T_Bonus("Attack effects", "As a hit for " + FormatReal(AltairSE_OnHitAtk) + " x attack, at most once per " + FormatReal(AltairSE_OnHitCd) + " sec.") + T_Bonus("Attackers", "-<L:30/40/50/60/70>% attack damage for 3 sec.")).setDecor(T_Decor(AltairSE_Decor)).setPreviewChannel()
    endfunction

    function WOS_UTB_Init_504_AltairSR_ID takes nothing returns nothing
        call SpellData.createSimple(AltairSR_ID, 5, 1, 3, AltairSR_DamageInt, 0.0, T_PropS("Cost", I2S(AltairSR_Cost) + " sword stacks") + T_Invul(AltairSR_Duration) + T_Dur("Hit every", AltairSR_Period), "Damage is per second. Attack effects as a hit for " + FormatReal(AltairSR_OnHitAtk) + " x attack (bonus damage), at most once per " + FormatReal(AltairSR_OnHitCd) + " sec. Press S to end it early.").setDecor(T_Decor(AltairSR_Decor)).setPreviewChannel().setPreviewDirected().setFixedReach(AltairSR_Front)
    endfunction

    function WOS_UTB_Init_505_AltairST_ID takes nothing returns nothing
        call SpellData.createSimple(AltairST_ID, 1, 1, 3, AltairST_DamageInt, 0.0, T_PropS("Cost", I2S(AltairST_Cost) + " sword stacks") + T_Rad(AltairST_Aoe) + T_Invul(AltairST_Duration), "Physical damage per second: " + FormatReal(AltairST_Duration) + " sec at the point = INT x " + FormatReal(AltairST_DamageInt*AltairST_Duration) + ". The flight to the point is bonus damage. Attack effects as a hit for " + FormatReal(AltairST_OnHitAtk) + " x attack, at most once per " + FormatReal(AltairST_OnHitCd) + " sec.").setDecor(T_Decor(AltairST_Decor)).setPreviewChannel()
    endfunction

    function WOS_UTB_Init_506_AltairSF_ID takes nothing returns nothing
        call SpellData.createUtility(AltairSF_ID, 1, T_PropS("Max stacks", "hero level + " + I2S(AltairSF_StackBonus)) + T_PropS("+1 stack every", "7 / 6 / 5 / 4 / 3 sec (hero level 12 / 18 / 25 / 30 / 35)") + T_PropS("Hero death", "+" + I2S(AltairSF_DeathStacks) + " stacks (enemy or ally)") + T_PropS("Unit / illusion death", "+" + I2S(AltairSF_UnitDeathStacks) + " stacks"), T_Bonus("Stacks", "Gained from hero level " + I2S(AltairSF_StackStartLevel) + " in both forms.") + T_Bonus("Toggle", "Altair takes " + I2S(R2I((1.0 - AltairSF_AttackTaken) * 100.0 + 0.5)) + "% less damage, +" + I2S(R2I(AltairSF_TakenPerSE * 100.0 + 0.5)) + "% for each active stack of the sword ring (E, up to " + I2S(AltairSE_MaxStacks) + "); each hit costs " + I2S(AltairSF_AttackCost) + " stacks."))
    endfunction

    function WOS_UTB_Init_507_AltairSG_ID takes nothing returns nothing
        call SpellData.createUtility(AltairSG_ID, 1, T_Dur("Form lock", Altair_SwitchLock), "")
    endfunction

    function WOS_UTB_Init_508_AltairTClose_ID takes nothing returns nothing
        call SpellData.createUtility(AltairTClose_ID, 1, "", "")
    endfunction

    function WOS_UTB_Init_509_AltairT2_ID takes nothing returns nothing
        call SpellData.createUtility(AltairT2_ID, 1, T_Dur("Old portal fades", AltairT_RelocateFade) + T_Dur("New portal appears", AltairT2_AppearTime), "Channel " + FormatReal(AltairT2_AppearTime) + " sec: interrupted, the portal stays where it was. Only inside the Arena. The pull in progress is cancelled.").setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_510_Altair takes nothing returns nothing
        local HeroData form
        // Holopsicon and Sword Princess use different ability IDs: one set holds both forms.
        set form = HeroData.create(Altair_ID, 0, AltairQ_ID, AltairW_ID, AltairE_ID, AltairR_ID, AltairT_ID, AltairF_ID, AltairG_ID, AltairTClose_ID, AltairT2_ID, 0)
        call form.addExtra(AltairSQ_ID, AltairSW_ID, AltairSE_ID, AltairSR_ID, AltairST_ID, AltairSF_ID, AltairSG_ID, 0, 0, 0)
    endfunction

    // Nahida (Genshin Impact, MAIN 17.11): one job per ability, numbers from the globals of Heroes/Nahida.j.
    function WOS_UTB_Init_511_NahidaQ_ID takes nothing returns nothing
        call SpellData.create(NahidaQ_ID, 5, 2, 3, NahidaQ_DamageIntBase, NahidaQ_DamageIntStep, NahidaQ_DamageFlat, 0.0, T_Rad(NahidaQ_Aoe) + T_Element(12), T_Bonus("Hero Lv. " + I2S(NahidaQ_RootLevel), "Root " + FormatReal(NahidaQ_RootTime) + " sec.")).setDecor(T_Decor(NahidaQ_Decor)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_512_NahidaW_ID takes nothing returns nothing
        call SpellData.create(NahidaW_ID, 5, 2, 3, NahidaW_MarkDamageIntBase, NahidaW_MarkDamageIntStep, NahidaW_MarkDamageFlat, 0.0, T_Dur("Spins", NahidaW_Duration) + T_PropS("Link", "<L:" + FormulaList(0, 0.0, 0.0, NahidaW_LinkBase, NahidaW_LinkStep, 5) + "> sec") + T_PropS("Tri-Karma", "INT x <L:" + FormulaList(0, 0.0, 0.0, NahidaW_TriggerIntBase, NahidaW_TriggerIntStep, 5) + "> to all linked, once per " + FormatReal(NahidaW_TriggerCd) + " sec.") + T_Element(12), T_Bonus("In Shrine", "Marks every enemy inside. While spinning inside her Shrine Nahida takes " + FormatReal(NahidaW_ShrineDamageCut) + "% less damage.") + T_Bonus("Hero Lv. " + I2S(NahidaW_ReplicateLevel), "Elements copy to all linked. Line +" + I2S(R2I(NahidaW_Lv35Range)) + " range.")).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_513_NahidaE_ID takes nothing returns nothing
        call SpellData.createUtility(NahidaE_ID, 5, T_PropS("Duration", T_L5(NahidaE_DurationBase, NahidaE_DurationStep) + " sec") + T_PropS("Dendro", "Every " + FormatReal(NahidaE_ChargeInterval) + " sec the linked ally gains a charge for 1 sec; its next hit consumes it and applies Dendro (<L:6/7/8/9/10> charges)") + T_PropS("Spell lifesteal", "<L:" + FormulaList(0, 0.0, 0.0, NahidaE_LifestealBase, NahidaE_LifestealStep, 5) + ">% split evenly between both") + T_PropS("HP regen", "+<L:" + FormulaList(0, 0.0, 0.0, NahidaE_RegenBase, NahidaE_RegenStep, 5) + "> HP/sec to both"), T_Bonus("Target", "Allied hero, illusion or Nahida herself. Dispelling either buff ends the link.")).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_514_NahidaR_ID takes nothing returns nothing
        call SpellData.createUtility(NahidaR_ID, 5, T_PropS("Damage dealt", "-<L:" + FormulaList(0, 0.0, 0.0, NahidaR_CutBase, NahidaR_CutStep, 5) + ">%") + T_PropS("Duration", T_L5(NahidaR_DurationBase, NahidaR_DurationStep) + " sec") + T_Element(12), T_Bonus("Hero Lv. " + I2S(NahidaR_ShrineLevel), "Cast inside her Shrine: puts every enemy within " + I2S(R2I(NahidaR_ShrineAoe)) + " of the target to sleep.")).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_515_NahidaT_ID takes nothing returns nothing
        call SpellData.createUtility(NahidaT_ID, 1, T_Rad(NahidaT_Aoe) + T_Dur("Duration", NahidaT_Duration) + T_PropS("Allies", "+" + I2S(NahidaT_MainStat) + " main stat, " + FormatReal(NahidaT_ManaPct) + "% mana/sec") + T_PropS("Reactions", "x" + FormatReal(NahidaT_ReactionMult)) + T_PropS("Every " + FormatReal(NahidaT_PulsePeriod) + " sec", "Dendro on all enemies inside, starting when Nahida finishes the cast") + T_Element(12), "").setDecor(T_Decor(NahidaT_Decor)).setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_516_NahidaF_ID takes nothing returns nothing
        call SpellData.createUtility(NahidaF_ID, 1, T_Prop("Aura", NahidaF_Range) + T_PropS("Trigger", "Dendro applied/reapplied or a Dendro reaction by Nahida or an allied hero in the aura") + T_PropS("Hero Lv. " + I2S(NahidaF_AllyLevel), "all allied heroes in the aura restore too") + T_PropS("Hero Lv. " + I2S(NahidaF_Lv35Level), "restore x" + FormatReal(NahidaF_Lv35Mult)) + T_PropS("Restore", FormatReal(NahidaF_HpPct) + "% HP, " + FormatReal(NahidaF_ManaPct) + "% mana"), "")
    endfunction

    function WOS_UTB_Init_517_NahidaG_ID takes nothing returns nothing
        call SpellData.createUtility(NahidaG_ID, 1, T_PropS("Requires", "hero level " + I2S(NahidaG_Level)) + T_Dur("Cannot die", NahidaG_Duration) + T_PropS("Below " + FormatReal(NahidaG_RegenThreshold) + "% HP", "regenerates " + FormatReal(NahidaG_RegenPerSecond) + "% max HP per sec"), "").setPreviewChannel().setPreviewDirected()
    endfunction

    function WOS_UTB_Init_518_Nahida takes nothing returns nothing
        local HeroData form
        set form = HeroData.create(Nahida_ID, 0, NahidaQ_ID, NahidaW_ID, NahidaE_ID, NahidaR_ID, NahidaT_ID, NahidaF_ID, NahidaG_ID, 0, 0, 0)
    endfunction

    function WOS_UTB_Init_519_RicardoQ_ID takes nothing returns nothing
        static if LIBRARY_RicardoSpells then
            call SpellData.create(RicardoQ_ID, 5, 1, 1, RicardoQ_StrBase, RicardoQ_StrStep, RicardoQ_Flat, 0.0, T_Prop("Hits", I2R(RicardoQ_Hits)), "").setDecor(T_Decor(RicardoQ_Decor)).setPreviewChannel().setPreviewDirected()
        endif
    endfunction

    function WOS_UTB_Init_519_RicardoW_ID takes nothing returns nothing
        static if LIBRARY_RicardoSpells then
            call SpellData.create(RicardoW_ID, 5, 1, 1, RicardoW_StrBase, RicardoW_StrStep, RicardoW_Flat, 0.0, T_Prop("Hits", I2R(RicardoW_Hits)) + T_Prop("Catch Radius", RicardoW_Catch) + T_Stun(RicardoW_KickStun) + T_Push(RicardoW_Push) + T_Slow(I2R(RicardoW_SlowPercent), I2R(RicardoW_SlowTime)), "").setDecor(T_Decor(RicardoW_Decor)).setPreviewChannel().setPreviewDirected()
        endif
    endfunction

    function WOS_UTB_Init_519_RicardoE_ID takes nothing returns nothing
        static if LIBRARY_RicardoSpells then
            call SpellData.create(RicardoE_ID, 5, 1, 1, RicardoE_StrBase, RicardoE_StrStep, HeroE_StaticDamage, 0.0, T_Prop("Throw Distance", RicardoE_Throw) + T_Stun(RicardoE_Stun), "").setDecor(T_Decor(RicardoE_Decor)).setPreviewChannel().setPreviewDirected()
        endif
    endfunction

    function WOS_UTB_Init_519_RicardoR_ID takes nothing returns nothing
        static if LIBRARY_RicardoSpells then
            call SpellData.createSimple(RicardoR_ID, 5, 1, 1, RicardoR_StrBase, RicardoR_StrStep, T_Rad(RicardoR_Aoe) + T_PropS("Stun", "splash " + FormatReal(RicardoR_Stun) + " sec; the target is stunned until R ends, then " + FormatReal(RicardoR_Stun) + " sec more") + T_PropS("Iframe", "Throughout the attack"), "").setSecondDamage(1, "Phys. Damage (Splash):", 1, RicardoR_AoeStrBase, RicardoR_AoeStrStep, 0.0, 0.0).setDecor(T_Decor(RicardoR_Decor)).setPreviewChannel().setPreviewDirected()
        endif
    endfunction

    function WOS_UTB_Init_519_RicardoT_ID takes nothing returns nothing
        static if LIBRARY_RicardoSpells then
            call SpellData.createSimple(RicardoT_ID, 1, 1, 1, RicardoT_Str, 0.0, T_Rad(RicardoT_Aoe) + T_Cast(RicardoT_Windup) + T_Push(RicardoT_Push) + T_Prop("Hero Level", 25) + T_Dur("T2 Entry CD (F cooldown)", RicardoT2_EntryCooldown), T_Bonus("Vendetta", "At " + I2S(RicardoF_MaxMarks) + " marks (F off cooldown), cut T's cooldown by " + FormatReal(RicardoT_CooldownCut) + " sec and unlock T2 until a grab or round end.") + T_Bonus("Soundtrack", "+" + I2S(RicardoRage_Stats) + " all stats and +" + FormatReal(RicardoRage_Regen) + " HP regen for " + FormatReal(RicardoRage_Time) + " sec. Reaching or refreshing " + I2S(RicardoF_MaxMarks) + " marks again with F off cooldown restarts it, even if T2 is still unlocked.")).setDecor(T_Decor(RicardoT_Decor)).setPreviewChannel()
        endif
    endfunction

    function WOS_UTB_Init_519_RicardoT2_ID takes nothing returns nothing
        static if LIBRARY_RicardoSpells then
            call SpellData.createSimple(RicardoT2_ID, 1, 1, 1, RicardoT2_MainStr, 0.0, T_Prop("Catch Radius", RicardoT2_Catch) + T_Prop("Landing Range", RicardoT2_Throw) + T_Prop("Carry Speed", RicardoT2_CarrySpeed) + T_Dur("Aim Time", RicardoT2_Grab) + T_Rad(RicardoT2_Aoe) + T_Stun(RicardoT2_MainStun) + T_Dur("Splash Stun", RicardoT2_AoeStun) + T_PropS("Iframe", "Ricardo and the target after the grab") + T_Dur("CD on Miss", RicardoT2_MissCooldown), "").setSecondDamage(1, "Phys. Damage (Splash):", 1, RicardoT2_AoeStr, 0.0, 0.0, 0.0).setDecor(T_Decor(RicardoT2_Decor)).setPreviewChannel().setPreviewDirected()
        endif
    endfunction

    function WOS_UTB_Init_519_RicardoF_ID takes nothing returns nothing
        static if LIBRARY_RicardoSpells then
            call SpellData.createUtility(RicardoF_ID, 1, T_Prop("Ally Radius", RicardoF_Radius) + T_Prop("Max Marks", I2R(RicardoF_MaxMarks)) + T_Prop("Damage per Mark", RicardoF_MarkDamage) + T_Dur("Ally Death Trigger CD", RicardoF_KillCooldown), T_Bonus("Vendetta", "An enemy hero gains a mark for every " + FormatReal(RicardoF_MarkDamage) + " damage it deals to Ricardo or nearby allied heroes. An allied hero's killer receives full marks (also for kills by area spells, summons or illusions - the owner's hero gets them). T2 clears marks from all enemies; Ricardo's death and round end clear all marks.") + T_Bonus("Cooldown", "When 10 marks open the T2 window, this passive goes on a " + I2S(R2I(RicardoT2_EntryCooldown)) + " sec cooldown; while it is on cooldown the T2 window cannot open again.") + T_Bonus("Lv. " + I2S(RicardoF_CooldownLevel), "Applying or refreshing Vendetta on any target shortens one active cooldown at random (Q, W, E, R, G or the current T/T2) by " + FormatReal(RicardoF_CooldownCut) + " sec. If the current T-slot skill is chosen, the other T skill and the T2 entry timer also lose time if they are running.")).setPreviewChannel() // круг Ally Radius 900 вокруг Рикардо
        endif
    endfunction

    function WOS_UTB_Init_519_RicardoG_ID takes nothing returns nothing
        static if LIBRARY_RicardoSpells then
            call SpellData.createSimple(RicardoG_ID, 3, 1, 1, RicardoG_CounterStr, RicardoG_CounterStrStep, T_PropS("Hero Level", "<L:" + I2S(RicardoG_Level) + "/" + I2S(RicardoG_Level2) + "/" + I2S(RicardoG_Level3) + ">") + T_Dur("Counter Window", RicardoG_Guard) + T_Dur("Shield Duration", RicardoG_ShieldTime) + T_PropS("Shield", FormatReal(100.0 * RicardoG_ShieldMissing) + "% missing HP") + T_PropS("Iframe", "During the counter dash"), T_Bonus("Vengeance Tattoos", "+" + FormatReal(100.0 * RicardoG_MarkBonus) + "% damage from Ricardo's abilities per mark on the target.")).setDecor(T_Decor(RicardoG_Decor)).setPreviewChannel()
        endif
    endfunction

    function WOS_UTB_Init_519_Ricardo takes nothing returns nothing
        static if LIBRARY_RicardoSpells then
            call HeroData.create(Ricardo_ID, 0, RicardoQ_ID, RicardoW_ID, RicardoE_ID, RicardoR_ID, RicardoT_ID, RicardoF_ID, RicardoG_ID, RicardoT2_ID, 0, 0)
        endif
    endfunction

    function WOS_UTB_Init_520_ChenQ_ID takes nothing returns nothing
        static if LIBRARY_ChenSpells then
            call SpellData.create(ChenQ_ID, 5, 1, 2, ChenQ_AgiBase, ChenQ_AgiStep, ChenQ_Flat, ChenQ_FlatStep, "", "")
        endif
    endfunction

    function WOS_UTB_Init_520_ChenW_ID takes nothing returns nothing
        static if LIBRARY_ChenSpells then
            call SpellData.create(ChenW_ID, 5, 1, 2, ChenW_AgiBase, ChenW_AgiStep, ChenW_Flat, ChenW_FlatStep, T_Stun(ChenW_Stun), "")
        endif
    endfunction

    function WOS_UTB_Init_520_ChenW2_ID takes nothing returns nothing
        static if LIBRARY_ChenSpells then
            call SpellData.create(ChenW2_ID, 5, 1, 2, ChenW_AgiBase, ChenW_AgiStep, ChenW_Flat, ChenW_FlatStep, T_Stun(ChenW_Stun), "")
        endif
    endfunction

    function WOS_UTB_Init_520_ChenE_ID takes nothing returns nothing
        static if LIBRARY_ChenSpells then
            call SpellData.create(ChenE_ID, 5, 1, 2, ChenE_AgiBase, ChenE_AgiStep, HeroE_StaticDamage, ChenE_FlatStep, T_Stun(ChenE_Stun), "")
        endif
    endfunction

    function WOS_UTB_Init_520_ChenR_ID takes nothing returns nothing
        static if LIBRARY_ChenSpells then
            call SpellData.create(ChenR_ID, 5, 1, 2, ChenR_AgiBase, ChenR_AgiStep, ChenR_Flat, ChenR_FlatStep, T_Rad(ChenR_Aoe), "")
            call SpellData.create(ChenRCost_ID, 5, 1, 2, ChenR_AgiBase, ChenR_AgiStep, ChenR_Flat, ChenR_FlatStep, T_Rad(ChenR_Aoe), "")
        endif
    endfunction

    function WOS_UTB_Init_520_ChenT_ID takes nothing returns nothing
        static if LIBRARY_ChenSpells then
            call SpellData.create(ChenT_ID, 1, 2, 2, ChenT_Agi, 0.0, 0.0, 0.0, T_Rad(ChenT_Aoe), "").setSecondDamage(2, "Final dive", 2, ChenT_FinalAgi, 0.0, 0.0, 0.0)
        endif
    endfunction

    function WOS_UTB_Init_520_ChenQ2_ID takes nothing returns nothing
        static if LIBRARY_ChenSpells then
            call SpellData.create(ChenQ2_ID, 5, 1, 2, ChenAir_QAgi, 0.0, 0.0, 0.0, "", "")
        endif
    endfunction

    function WOS_UTB_Init_520_ChenQ3_ID takes nothing returns nothing
        static if LIBRARY_ChenSpells then
            call SpellData.create(ChenQ3_ID, 5, 1, 2, ChenQ3_Agi, 0.0, 0.0, 0.0, "", "")
        endif
    endfunction

    function WOS_UTB_Init_520_ChenAirW_ID takes nothing returns nothing
        static if LIBRARY_ChenSpells then
            call SpellData.create(ChenAirW_ID, 5, 1, 2, ChenAir_KickAgi, ChenAir_KickStep, ChenAir_KickFlat, 0.0, "", "")
        endif
    endfunction

    function WOS_UTB_Init_520_ChenAirR_ID takes nothing returns nothing
        static if LIBRARY_ChenSpells then
            call SpellData.create(ChenAirR_ID, 5, 1, 2, ChenR_AgiBase*ChenAir_Passes, ChenR_AgiStep*ChenAir_Passes, 0.0, 0.0, "", "")
            call SpellData.create(ChenAirRCost_ID, 5, 1, 2, ChenR_AgiBase*ChenAir_Passes, ChenR_AgiStep*ChenAir_Passes, 0.0, 0.0, "", "")
        endif
    endfunction

    function WOS_UTB_Init_520_ChenF_ID takes nothing returns nothing
        static if LIBRARY_ChenSpells then
            call SpellData.createUtility(ChenF_ID, 1, T_Prop("Hero Level", 12), "")
        endif
    endfunction

    function WOS_UTB_Init_520_ChenG_ID takes nothing returns nothing
        static if LIBRARY_ChenSpells then
            call SpellData.createUtility(ChenG_ID, 3, T_Dur("Duration", ChenG_Duration) + T_PropS("Shield Pierce", "<L:30/35/40>%"), "")
        endif
    endfunction

    function WOS_UTB_Init_520_Chen takes nothing returns nothing
        local HeroData form
        static if LIBRARY_ChenSpells then
            set form = HeroData.create(Chen_ID, 0, ChenQ_ID, ChenW_ID, ChenE_ID, ChenR_ID, ChenT_ID, ChenF_ID, ChenG_ID, ChenW2_ID, 0, 0)
            call form.addExtra(ChenQ2_ID, ChenQ3_ID, ChenAirW_ID, ChenAirR_ID, ChenRCost_ID, ChenAirRCost_ID, 0, 0, 0, 0)
        endif
    endfunction

    private function InitTooltipQueue takes nothing returns nothing
        set UTB_InitJobs[1] = "WOS_UTB_Init_001_CrocodileQ_ID"
        set UTB_InitJobs[2] = "WOS_UTB_Init_002_CrocodileW_ID"
        set UTB_InitJobs[3] = "WOS_UTB_Init_003_CrocodileE_ID"
        set UTB_InitJobs[4] = "WOS_UTB_Init_004_CrocodileR_ID"
        set UTB_InitJobs[5] = "WOS_UTB_Init_005_CrocodileT_ID"
        set UTB_InitJobs[6] = "WOS_UTB_Init_006_CrocodileT2_ID"
        set UTB_InitJobs[7] = "WOS_UTB_Init_007_CrocodileF_ID"
        set UTB_InitJobs[8] = "WOS_UTB_Init_008_CrocodileG_ID"
        set UTB_InitJobs[9] = "WOS_UTB_Init_009_Crocodile_ID"
        set UTB_InitJobs[10] = "WOS_UTB_Init_010_AkainuQ_ID"
        set UTB_InitJobs[11] = "WOS_UTB_Init_011_AkainuW_ID"
        set UTB_InitJobs[12] = "WOS_UTB_Init_012_AkainuE_ID"
        set UTB_InitJobs[13] = "WOS_UTB_Init_013_AkainuR_ID"
        set UTB_InitJobs[14] = "WOS_UTB_Init_014_AkainuT_ID"
        set UTB_InitJobs[15] = "WOS_UTB_Init_015_AkainuF_ID"
        set UTB_InitJobs[16] = "WOS_UTB_Init_016_Akainu_ID"
        set UTB_InitJobs[17] = "WOS_UTB_Init_017_AinzQ_ID"
        set UTB_InitJobs[18] = "WOS_UTB_Init_018_AinzW_ID"
        set UTB_InitJobs[19] = "WOS_UTB_Init_019_AinzE_ID"
        set UTB_InitJobs[20] = "WOS_UTB_Init_020_AinzR_ID"
        set UTB_InitJobs[21] = "WOS_UTB_Init_021_AinzT_ID"
        set UTB_InitJobs[22] = "WOS_UTB_Init_022_AinzF_ID"
        set UTB_InitJobs[23] = "WOS_UTB_Init_023_AinzG_ID"
        set UTB_InitJobs[24] = "WOS_UTB_Init_024_AinzQ2_ID"
        set UTB_InitJobs[25] = "WOS_UTB_Init_025_AinzW2_ID"
        set UTB_InitJobs[26] = "WOS_UTB_Init_026_AinzW3_ID"
        set UTB_InitJobs[27] = "WOS_UTB_Init_027_AinzE2_ID"
        set UTB_InitJobs[28] = "WOS_UTB_Init_028_AinzQ3_ID"
        set UTB_InitJobs[29] = "WOS_UTB_Init_029_AinzW4_ID"
        set UTB_InitJobs[30] = "WOS_UTB_Init_030_AinzE3_ID"
        set UTB_InitJobs[31] = "WOS_UTB_Init_031_AinzR2_ID"
        set UTB_InitJobs[32] = "WOS_UTB_Init_032_Ainz_ID"
        set UTB_InitJobs[33] = "WOS_UTB_Init_033_Ainz_ID"
        set UTB_InitJobs[34] = "WOS_UTB_Init_034_LaxusQ_ID"
        set UTB_InitJobs[35] = "WOS_UTB_Init_035_LaxusW_ID"
        set UTB_InitJobs[36] = "WOS_UTB_Init_036_LaxusE_ID"
        set UTB_InitJobs[37] = "WOS_UTB_Init_037_LaxusR_ID"
        set UTB_InitJobs[38] = "WOS_UTB_Init_038_LaxusT_ID"
        set UTB_InitJobs[39] = "WOS_UTB_Init_039_LaxusG_ID"
        set UTB_InitJobs[40] = "WOS_UTB_Init_040_LaxusF_ID"
        set UTB_InitJobs[41] = "WOS_UTB_Init_041_LaxusQ2_ID"
        set UTB_InitJobs[42] = "WOS_UTB_Init_042_LaxusW2_ID"
        set UTB_InitJobs[43] = "WOS_UTB_Init_043_LaxusQ2_ID"
        set UTB_InitJobs[44] = "WOS_UTB_Init_044_LaxusW_ID"
        set UTB_InitJobs[45] = "WOS_UTB_Init_045_LaxusW2_ID"
        set UTB_InitJobs[46] = "WOS_UTB_Init_046_LaxusE_ID"
        set UTB_InitJobs[47] = "WOS_UTB_Init_047_LaxusR_ID"
        set UTB_InitJobs[48] = "WOS_UTB_Init_048_LaxusF_ID"
        set UTB_InitJobs[49] = "WOS_UTB_Init_049_LaxusQ2_ID"
        set UTB_InitJobs[50] = "WOS_UTB_Init_050_LaxusW_ID"
        set UTB_InitJobs[51] = "WOS_UTB_Init_051_LaxusW2_ID"
        set UTB_InitJobs[52] = "WOS_UTB_Init_052_LaxusE_ID"
        set UTB_InitJobs[53] = "WOS_UTB_Init_053_LaxusR_ID"
        set UTB_InitJobs[54] = "WOS_UTB_Init_054_LaxusF_ID"
        set UTB_InitJobs[55] = "WOS_UTB_Init_055_Laxus_ID"
        set UTB_InitJobs[56] = "WOS_UTB_Init_056_Laxus_ID"
        set UTB_InitJobs[57] = "WOS_UTB_Init_057_Laxus_ID"
        set UTB_InitJobs[58] = "WOS_UTB_Init_058_BrandishQ_ID"
        set UTB_InitJobs[59] = "WOS_UTB_Init_059_BrandishW_ID"
        set UTB_InitJobs[60] = "WOS_UTB_Init_060_BrandishE_ID"
        set UTB_InitJobs[61] = "WOS_UTB_Init_061_BrandishR_ID"
        set UTB_InitJobs[62] = "WOS_UTB_Init_062_BrandishT_ID"
        set UTB_InitJobs[63] = "WOS_UTB_Init_063_BrandishF_ID"
        set UTB_InitJobs[64] = "WOS_UTB_Init_064_Brandish_ID"
        set UTB_InitJobs[65] = "WOS_UTB_Init_065_PatriotQ_ID"
        set UTB_InitJobs[66] = "WOS_UTB_Init_066_PatriotW_ID"
        set UTB_InitJobs[67] = "WOS_UTB_Init_067_PatriotE_ID"
        set UTB_InitJobs[68] = "WOS_UTB_Init_068_PatriotR_ID"
        set UTB_InitJobs[69] = "WOS_UTB_Init_069_PatriotT_ID"
        set UTB_InitJobs[70] = "WOS_UTB_Init_070_PatriotF_ID"
        set UTB_InitJobs[71] = "WOS_UTB_Init_071_PatriotG_ID"
        set UTB_InitJobs[72] = "WOS_UTB_Init_072_PatriotT2_ID"
        set UTB_InitJobs[73] = "WOS_UTB_Init_073_PatriotF2_ID"
        set UTB_InitJobs[74] = "WOS_UTB_Init_074_PatriotQ_ID"
        set UTB_InitJobs[75] = "WOS_UTB_Init_075_PatriotW_ID"
        set UTB_InitJobs[76] = "WOS_UTB_Init_076_PatriotR_ID"
        set UTB_InitJobs[77] = "WOS_UTB_Init_077_PatriotQ_ID"
        set UTB_InitJobs[78] = "WOS_UTB_Init_078_PatriotT2_ID"
        set UTB_InitJobs[79] = "WOS_UTB_Init_079_Patriot_ID"
        set UTB_InitJobs[80] = "WOS_UTB_Init_080_Patriot_ID"
        set UTB_InitJobs[81] = "WOS_UTB_Init_081_Patriot_ID"
        set UTB_InitJobs[82] = "WOS_UTB_Init_082_KiritoQ_ID"
        set UTB_InitJobs[83] = "WOS_UTB_Init_083_KiritoW_ID"
        set UTB_InitJobs[84] = "WOS_UTB_Init_084_KiritoE_ID"
        set UTB_InitJobs[85] = "WOS_UTB_Init_085_KiritoR_ID"
        set UTB_InitJobs[86] = "WOS_UTB_Init_086_KiritoT_ID"
        set UTB_InitJobs[87] = "WOS_UTB_Init_087_KiritoF_ID"
        set UTB_InitJobs[88] = "WOS_UTB_Init_088_KiritoG_ID"
        set UTB_InitJobs[89] = "WOS_UTB_Init_089_KiritoE2_ID"
        set UTB_InitJobs[90] = "WOS_UTB_Init_090_KiritoR2_ID"
        set UTB_InitJobs[91] = "WOS_UTB_Init_091_KiritoR_AS"
        set UTB_InitJobs[92] = "WOS_UTB_Init_092_KiritoT2_ID"
        set UTB_InitJobs[93] = "WOS_UTB_Init_093_KiritoG2_ID"
        set UTB_InitJobs[94] = "WOS_UTB_Init_094_Kirito_ID"
        set UTB_InitJobs[95] = "WOS_UTB_Init_095_AlucardQ_ID"
        set UTB_InitJobs[96] = "WOS_UTB_Init_096_AlucardW_ID"
        set UTB_InitJobs[97] = "WOS_UTB_Init_097_AlucardE_ID"
        set UTB_InitJobs[98] = "WOS_UTB_Init_098_AlucardR_ID"
        set UTB_InitJobs[99] = "WOS_UTB_Init_099_AlucardT_ID"
        set UTB_InitJobs[100] = "WOS_UTB_Init_100_AlucardF_ID"
        set UTB_InitJobs[101] = "WOS_UTB_Init_101_AlucardG_ID"
        set UTB_InitJobs[102] = "WOS_UTB_Init_102_AlucardQ_ID"
        set UTB_InitJobs[103] = "WOS_UTB_Init_103_AlucardE_ID"
        set UTB_InitJobs[104] = "WOS_UTB_Init_104_AlucardQ2_ID"
        set UTB_InitJobs[105] = "WOS_UTB_Init_105_AlucardW2_ID"
        set UTB_InitJobs[106] = "WOS_UTB_Init_106_AlucardT2_ID"
        set UTB_InitJobs[107] = "WOS_UTB_Init_107_Alucard_ID"
        set UTB_InitJobs[108] = "WOS_UTB_Init_108_Alucard_ID"
        set UTB_InitJobs[109] = "WOS_UTB_Init_109_StarrkQ_ID"
        set UTB_InitJobs[110] = "WOS_UTB_Init_110_StarrkW_ID"
        set UTB_InitJobs[111] = "WOS_UTB_Init_111_StarrkE_ID"
        set UTB_InitJobs[112] = "WOS_UTB_Init_112_StarrkR_ID"
        set UTB_InitJobs[113] = "WOS_UTB_Init_113_StarrkT_ID"
        set UTB_InitJobs[114] = "WOS_UTB_Init_114_StarrkF_ID"
        set UTB_InitJobs[115] = "WOS_UTB_Init_115_StarrkG_ID"
        set UTB_InitJobs[116] = "WOS_UTB_Init_116_StarrkQ_ID"
        set UTB_InitJobs[117] = "WOS_UTB_Init_117_StarrkW_ID"
        set UTB_InitJobs[118] = "WOS_UTB_Init_118_StarrkQ_ID"
        set UTB_InitJobs[119] = "WOS_UTB_Init_119_StarrkW_ID"
        set UTB_InitJobs[120] = "WOS_UTB_Init_120_StarrkE2_ID"
        set UTB_InitJobs[121] = "WOS_UTB_Init_121_StarrkR2_ID"
        set UTB_InitJobs[122] = "WOS_UTB_Init_122_StarrkT2_ID"
        set UTB_InitJobs[123] = "WOS_UTB_Init_123_StarrkR3_ID"
        set UTB_InitJobs[124] = "WOS_UTB_Init_124_Starrk_ID"
        set UTB_InitJobs[125] = "WOS_UTB_Init_125_Starrk_ID"
        set UTB_InitJobs[126] = "WOS_UTB_Init_126_Starrk_ID"
        set UTB_InitJobs[127] = "WOS_UTB_Init_127_TakeshiQ_ID"
        set UTB_InitJobs[128] = "WOS_UTB_Init_128_TakeshiW_ID"
        set UTB_InitJobs[129] = "WOS_UTB_Init_129_TakeshiE_ID"
        set UTB_InitJobs[130] = "WOS_UTB_Init_130_TakeshiR_ID"
        set UTB_InitJobs[131] = "WOS_UTB_Init_131_TakeshiT_ID"
        set UTB_InitJobs[132] = "WOS_UTB_Init_132_TakeshiF_ID"
        set UTB_InitJobs[133] = "WOS_UTB_Init_133_TakeshiG_ID"
        set UTB_InitJobs[134] = "WOS_UTB_Init_134_TakeshiQ2_ID"
        set UTB_InitJobs[135] = "WOS_UTB_Init_135_TakeshiQ3_ID"
        set UTB_InitJobs[136] = "WOS_UTB_Init_136_TakeshiW2_ID"
        set UTB_InitJobs[137] = "WOS_UTB_Init_137_TakeshiE2_ID"
        set UTB_InitJobs[138] = "WOS_UTB_Init_138_TakeshiR2_ID"
        set UTB_InitJobs[139] = "WOS_UTB_Init_139_TakeshiG2_ID"
        set UTB_InitJobs[140] = "WOS_UTB_Init_140_TakeshiGQ_ID"
        set UTB_InitJobs[141] = "WOS_UTB_Init_141_TakeshiGW_ID"
        set UTB_InitJobs[142] = "WOS_UTB_Init_142_TakeshiGE_ID"
        set UTB_InitJobs[143] = "WOS_UTB_Init_143_TakeshiGR_ID"
        set UTB_InitJobs[144] = "WOS_UTB_Init_144_TakeshiGF_ID"
        set UTB_InitJobs[145] = "WOS_UTB_Init_145_Takeshi_ID"
        set UTB_InitJobs[146] = "WOS_UTB_Init_146_BarraganQ_ID"
        set UTB_InitJobs[147] = "WOS_UTB_Init_147_BarraganW_ID"
        set UTB_InitJobs[148] = "WOS_UTB_Init_148_BarraganE_ID"
        set UTB_InitJobs[149] = "WOS_UTB_Init_149_BarraganR_ID"
        set UTB_InitJobs[150] = "WOS_UTB_Init_150_BarraganT_ID"
        set UTB_InitJobs[151] = "WOS_UTB_Init_151_BarraganG_ID"
        set UTB_InitJobs[152] = "WOS_UTB_Init_152_BarraganW2_ID"
        set UTB_InitJobs[153] = "WOS_UTB_Init_153_BarraganE2_ID"
        set UTB_InitJobs[154] = "WOS_UTB_Init_154_BarraganT2_ID"
        set UTB_InitJobs[155] = "WOS_UTB_Init_155_BarraganQ_ID"
        set UTB_InitJobs[156] = "WOS_UTB_Init_156_BarraganQ_ID"
        set UTB_InitJobs[157] = "WOS_UTB_Init_157_BarraganW_ID"
        set UTB_InitJobs[158] = "WOS_UTB_Init_158_BarraganR_ID"
        set UTB_InitJobs[159] = "WOS_UTB_Init_159_BarraganE2_ID"
        set UTB_InitJobs[160] = "WOS_UTB_Init_160_Barragan_ID"
        set UTB_InitJobs[161] = "WOS_UTB_Init_161_Barragan_ID"
        set UTB_InitJobs[162] = "WOS_UTB_Init_162_Barragan_ID"
        set UTB_InitJobs[163] = "WOS_UTB_Init_163_MahoragaQ_ID"
        set UTB_InitJobs[164] = "WOS_UTB_Init_164_MahoragaW_ID"
        set UTB_InitJobs[165] = "WOS_UTB_Init_165_MahoragaE_ID"
        set UTB_InitJobs[166] = "WOS_UTB_Init_166_MahoragaR_ID"
        set UTB_InitJobs[167] = "WOS_UTB_Init_167_MahoragaT_ID"
        set UTB_InitJobs[168] = "WOS_UTB_Init_168_MahoragaF_ID"
        set UTB_InitJobs[169] = "WOS_UTB_Init_169_MahoragaG_ID"
        set UTB_InitJobs[170] = "WOS_UTB_Init_170_MahoragaQ2_ID"
        set UTB_InitJobs[171] = "WOS_UTB_Init_171_MahoragaW2_ID"
        set UTB_InitJobs[172] = "WOS_UTB_Init_172_MahoragaE2_ID"
        set UTB_InitJobs[173] = "WOS_UTB_Init_173_MahoragaE3_ID"
        set UTB_InitJobs[174] = "WOS_UTB_Init_493_MahoragaGE2_ID"
        set UTB_InitJobs[175] = "WOS_UTB_Init_174_Mahoraga_ID"
        set UTB_InitJobs[176] = "WOS_UTB_Init_175_HarribelQ_ID"
        set UTB_InitJobs[177] = "WOS_UTB_Init_176_HarribelW_ID"
        set UTB_InitJobs[178] = "WOS_UTB_Init_177_HarribelE_ID"
        set UTB_InitJobs[179] = "WOS_UTB_Init_178_HarribelR_ID"
        set UTB_InitJobs[180] = "WOS_UTB_Init_179_HarribelT_ID"
        set UTB_InitJobs[181] = "WOS_UTB_Init_180_HarribelG_ID"
        set UTB_InitJobs[182] = "WOS_UTB_Init_181_HarribelQ_ID"
        set UTB_InitJobs[183] = "WOS_UTB_Init_182_HarribelW_ID"
        set UTB_InitJobs[184] = "WOS_UTB_Init_183_HarribelE2_ID"
        set UTB_InitJobs[185] = "WOS_UTB_Init_184_HarribelR2_ID"
        set UTB_InitJobs[186] = "WOS_UTB_Init_185_Harribel_ID"
        set UTB_InitJobs[187] = "WOS_UTB_Init_186_Harribel_ID"
        set UTB_InitJobs[188] = "WOS_UTB_Init_187_TsunaQ_ID"
        set UTB_InitJobs[189] = "WOS_UTB_Init_188_TsunaW_ID"
        set UTB_InitJobs[190] = "WOS_UTB_Init_189_TsunaW2_ID"
        set UTB_InitJobs[191] = "WOS_UTB_Init_190_TsunaE_ID"
        set UTB_InitJobs[192] = "WOS_UTB_Init_191_TsunaR_ID"
        set UTB_InitJobs[193] = "WOS_UTB_Init_192_TsunaT_ID"
        set UTB_InitJobs[194] = "WOS_UTB_Init_193_TsunaF_ID"
        set UTB_InitJobs[195] = "WOS_UTB_Init_194_TsunaG_ID"
        set UTB_InitJobs[196] = "WOS_UTB_Init_195_TsunaQ2_ID"
        set UTB_InitJobs[197] = "WOS_UTB_Init_196_TsunaW3_ID"
        set UTB_InitJobs[198] = "WOS_UTB_Init_197_TsunaE2_ID"
        set UTB_InitJobs[199] = "WOS_UTB_Init_198_TsunaR2_ID"
        set UTB_InitJobs[200] = "WOS_UTB_Init_199_TsunaT3_ID"
        set UTB_InitJobs[201] = "WOS_UTB_Init_200_TsunaG2_ID"
        set UTB_InitJobs[202] = "WOS_UTB_Init_201_TsunaG3_ID"
        set UTB_InitJobs[203] = "WOS_UTB_Init_202_Tsuna_ID"
        set UTB_InitJobs[204] = "WOS_UTB_Init_203_Tsuna_ID"
        set UTB_InitJobs[205] = "WOS_UTB_Init_204_RimuruQ_ID"
        set UTB_InitJobs[206] = "WOS_UTB_Init_205_RimuruW_ID"
        set UTB_InitJobs[207] = "WOS_UTB_Init_206_RimuruE_ID"
        set UTB_InitJobs[208] = "WOS_UTB_Init_207_RimuruR_ID"
        set UTB_InitJobs[209] = "WOS_UTB_Init_208_RimuruT_ID"
        set UTB_InitJobs[210] = "WOS_UTB_Init_209_RimuruF_ID"
        set UTB_InitJobs[211] = "WOS_UTB_Init_210_RimuruG_ID"
        set UTB_InitJobs[212] = "WOS_UTB_Init_211_RimuruQ2_ID"
        set UTB_InitJobs[213] = "WOS_UTB_Init_212_RimuruW2_ID"
        set UTB_InitJobs[214] = "WOS_UTB_Init_213_RimuruE2_ID"
        set UTB_InitJobs[215] = "WOS_UTB_Init_214_RimuruR2_ID"
        set UTB_InitJobs[216] = "WOS_UTB_Init_215_RimuruT2_ID"
        set UTB_InitJobs[217] = "WOS_UTB_Init_216_RimuruF2_ID"
        set UTB_InitJobs[218] = "WOS_UTB_Init_217_RimuruG2_ID"
        set UTB_InitJobs[219] = "WOS_UTB_Init_218_RimuruQ3_ID"
        set UTB_InitJobs[220] = "WOS_UTB_Init_219_RimuruW3_ID"
        set UTB_InitJobs[221] = "WOS_UTB_Init_220_RimuruE3_ID"
        set UTB_InitJobs[222] = "WOS_UTB_Init_221_RimuruE4_ID"
        set UTB_InitJobs[223] = "WOS_UTB_Init_222_RimuruE5_ID"
        set UTB_InitJobs[224] = "WOS_UTB_Init_223_RimuruR3_ID"
        set UTB_InitJobs[225] = "WOS_UTB_Init_224_RimuruT3_ID"
        set UTB_InitJobs[226] = "WOS_UTB_Init_225_RimuruF3_ID"
        set UTB_InitJobs[227] = "WOS_UTB_Init_226_RimuruG3_ID"
        set UTB_InitJobs[228] = "WOS_UTB_Init_227_Rimuru_ID"
        set UTB_InitJobs[229] = "WOS_UTB_Init_228_DarkShikiQ_ID"
        set UTB_InitJobs[230] = "WOS_UTB_Init_229_DarkShikiW_ID"
        set UTB_InitJobs[231] = "WOS_UTB_Init_230_DarkShikiE_ID"
        set UTB_InitJobs[232] = "WOS_UTB_Init_231_DarkShikiR_ID"
        set UTB_InitJobs[233] = "WOS_UTB_Init_232_DarkShikiT_ID"
        set UTB_InitJobs[234] = "WOS_UTB_Init_233_DarkShikiG_ID"
        set UTB_InitJobs[235] = "WOS_UTB_Init_234_DarkShikiF_ID"
        set UTB_InitJobs[236] = "WOS_UTB_Init_235_DarkShikiQ2_ID"
        set UTB_InitJobs[237] = "WOS_UTB_Init_236_DarkShiki_ID"
        set UTB_InitJobs[238] = "WOS_UTB_Init_237_BazzBQ_ID"
        set UTB_InitJobs[239] = "WOS_UTB_Init_238_BazzBW_ID"
        set UTB_InitJobs[240] = "WOS_UTB_Init_239_BazzBE_ID"
        set UTB_InitJobs[241] = "WOS_UTB_Init_240_BazzBR_ID"
        set UTB_InitJobs[242] = "WOS_UTB_Init_241_BazzBT_ID"
        set UTB_InitJobs[243] = "WOS_UTB_Init_242_BazzBG_ID"
        set UTB_InitJobs[244] = "WOS_UTB_Init_243_BazzB_ID"
        set UTB_InitJobs[245] = "WOS_UTB_Init_244_NeuvilletteQ_ID"
        set UTB_InitJobs[246] = "WOS_UTB_Init_245_NeuvilletteW_ID"
        set UTB_InitJobs[247] = "WOS_UTB_Init_246_NeuvilletteE_ID"
        set UTB_InitJobs[248] = "WOS_UTB_Init_247_NeuvilletteR_ID"
        set UTB_InitJobs[249] = "WOS_UTB_Init_248_NeuvilletteT_ID"
        set UTB_InitJobs[250] = "WOS_UTB_Init_249_NeuvilletteF_ID"
        set UTB_InitJobs[251] = "WOS_UTB_Init_250_Neuvillette_ID"
        set UTB_InitJobs[252] = "WOS_UTB_Init_251_OkarunQ_ID"
        set UTB_InitJobs[253] = "WOS_UTB_Init_252_OkarunW_ID"
        set UTB_InitJobs[254] = "WOS_UTB_Init_253_OkarunE_ID"
        set UTB_InitJobs[255] = "WOS_UTB_Init_254_OkarunR_ID"
        set UTB_InitJobs[256] = "WOS_UTB_Init_255_OkarunT_ID"
        set UTB_InitJobs[257] = "WOS_UTB_Init_256_OkarunF_ID"
        set UTB_InitJobs[258] = "WOS_UTB_Init_257_Okarun_ID"
        set UTB_InitJobs[259] = "WOS_UTB_Init_258_InoriQ_ID"
        set UTB_InitJobs[260] = "WOS_UTB_Init_259_InoriW_ID"
        set UTB_InitJobs[261] = "WOS_UTB_Init_260_InoriE_ID"
        set UTB_InitJobs[262] = "WOS_UTB_Init_260_InoriOffense"
        set UTB_InitJobs[263] = "WOS_UTB_Init_261_InoriR_ID"
        set UTB_InitJobs[264] = "WOS_UTB_Init_262_InoriT_ID"
        set UTB_InitJobs[265] = "WOS_UTB_Init_263_InoriF_ID"
        set UTB_InitJobs[266] = "WOS_UTB_Init_264_InoriG_ID"
        set UTB_InitJobs[267] = "WOS_UTB_Init_265_InoriT2_ID"
        set UTB_InitJobs[268] = "WOS_UTB_Init_266_InoriQ2_ID"
        set UTB_InitJobs[269] = "WOS_UTB_Init_267_InoriW2_ID"
        set UTB_InitJobs[270] = "WOS_UTB_Init_268_InoriER_ID"
        set UTB_InitJobs[271] = "WOS_UTB_Init_269_InoriQ3_ID"
        set UTB_InitJobs[272] = "WOS_UTB_Init_270_InoriW3_ID"
        set UTB_InitJobs[273] = "WOS_UTB_Init_271_InoriR2_ID"
        set UTB_InitJobs[274] = "WOS_UTB_Init_272_Inori_ID"
        set UTB_InitJobs[275] = "WOS_UTB_Init_273_KenjakuQ_ID"
        set UTB_InitJobs[276] = "WOS_UTB_Init_274_KenjakuW_ID"
        set UTB_InitJobs[277] = "WOS_UTB_Init_275_KenjakuE_ID"
        set UTB_InitJobs[278] = "WOS_UTB_Init_276_KenjakuR_ID"
        set UTB_InitJobs[279] = "WOS_UTB_Init_277_KenjakuT_ID"
        set UTB_InitJobs[280] = "WOS_UTB_Init_278_KenjakuF_ID"
        set UTB_InitJobs[281] = "WOS_UTB_Init_279_KenjakuF2_ID"
        set UTB_InitJobs[282] = "WOS_UTB_Init_280_KenjakuG_ID"
        set UTB_InitJobs[283] = "WOS_UTB_Init_281_KenjakuQ2_ID"
        set UTB_InitJobs[284] = "WOS_UTB_Init_282_KenjakuW2_ID"
        set UTB_InitJobs[285] = "WOS_UTB_Init_283_KenjakuE2_ID"
        set UTB_InitJobs[286] = "WOS_UTB_Init_284_KenjakuQ3_ID"
        set UTB_InitJobs[287] = "WOS_UTB_Init_285_KenjakuW3_ID"
        set UTB_InitJobs[288] = "WOS_UTB_Init_286_KenjakuE3_ID"
        set UTB_InitJobs[289] = "WOS_UTB_Init_287_KenjakuR2_ID"
        set UTB_InitJobs[290] = "WOS_UTB_Init_288_Kenjaku_ID"
        set UTB_InitJobs[291] = "WOS_UTB_Init_289_AlterSaberQ_ID"
        set UTB_InitJobs[292] = "WOS_UTB_Init_290_AlterSaberW_ID"
        set UTB_InitJobs[293] = "WOS_UTB_Init_291_AlterSaberE_ID"
        set UTB_InitJobs[294] = "WOS_UTB_Init_292_AlterSaberR_ID"
        set UTB_InitJobs[295] = "WOS_UTB_Init_293_AlterSaberT_ID"
        set UTB_InitJobs[296] = "WOS_UTB_Init_294_AlterSaberF_ID"
        set UTB_InitJobs[297] = "WOS_UTB_Init_295_AlterSaberG_On"
        set UTB_InitJobs[298] = "WOS_UTB_Init_295_AlterSaberG_Off"
        set UTB_InitJobs[299] = "WOS_UTB_Init_295_AlterSaberG_ID"
        set UTB_InitJobs[300] = "WOS_UTB_Init_296_AlterSaberW2_ID"
        set UTB_InitJobs[301] = "WOS_UTB_Init_297_AlterSaberRR_ID"
        set UTB_InitJobs[302] = "WOS_UTB_Init_298_AlterSaberComboE_ID"
        set UTB_InitJobs[303] = "WOS_UTB_Init_299_AlterSaber_ID"
        set UTB_InitJobs[304] = "WOS_UTB_Init_300_RaidenQ_ID"
        set UTB_InitJobs[305] = "WOS_UTB_Init_301_RaidenW_ID"
        set UTB_InitJobs[306] = "WOS_UTB_Init_302_RaidenE_ID"
        set UTB_InitJobs[307] = "WOS_UTB_Init_303_RaidenR_ID"
        set UTB_InitJobs[308] = "WOS_UTB_Init_304_RaidenT_ID"
        set UTB_InitJobs[309] = "WOS_UTB_Init_305_RaidenTT_ID"
        set UTB_InitJobs[310] = "WOS_UTB_Init_306_RaidenF_ID"
        set UTB_InitJobs[311] = "WOS_UTB_Init_307_RaidenG_ID"
        set UTB_InitJobs[312] = "WOS_UTB_Init_308_RaidenQ_ID"
        set UTB_InitJobs[313] = "WOS_UTB_Init_309_RaidenW_ID"
        set UTB_InitJobs[314] = "WOS_UTB_Init_310_RaidenE_ID"
        set UTB_InitJobs[315] = "WOS_UTB_Init_311_RaidenR_ID"
        set UTB_InitJobs[316] = "WOS_UTB_Init_312_RaidenQ_ID"
        set UTB_InitJobs[317] = "WOS_UTB_Init_313_RaidenW_ID"
        set UTB_InitJobs[318] = "WOS_UTB_Init_314_RaidenE_ID"
        set UTB_InitJobs[319] = "WOS_UTB_Init_315_RaidenR_ID"
        set UTB_InitJobs[320] = "WOS_UTB_Init_316_Raiden_ID"
        set UTB_InitJobs[321] = "WOS_UTB_Init_317_Raiden_ID"
        set UTB_InitJobs[322] = "WOS_UTB_Init_318_Raiden_ID"
        set UTB_InitJobs[323] = "WOS_UTB_Init_319_Raiden_Morph_ID"
        set UTB_InitJobs[324] = "WOS_UTB_Init_320_NatsuQ_ID"
        set UTB_InitJobs[325] = "WOS_UTB_Init_321_NatsuW_ID"
        set UTB_InitJobs[326] = "WOS_UTB_Init_322_NatsuE_ID"
        set UTB_InitJobs[327] = "WOS_UTB_Init_323_NatsuR_ID"
        set UTB_InitJobs[328] = "WOS_UTB_Init_324_NatsuT_ID"
        set UTB_InitJobs[329] = "WOS_UTB_Init_325_NatsuG_ID"
        set UTB_InitJobs[330] = "WOS_UTB_Init_326_NatsuG2_ID"
        set UTB_InitJobs[331] = "WOS_UTB_Init_327_NatsuF_ID"
        set UTB_InitJobs[332] = "WOS_UTB_Init_328_NatsuFR_ID"
        set UTB_InitJobs[333] = "WOS_UTB_Init_329_NatsuFT_ID"
        set UTB_InitJobs[334] = "WOS_UTB_Init_330_Natsu_ID"
        set UTB_InitJobs[335] = "WOS_UTB_Init_331_KyorakuQ_ID"
        set UTB_InitJobs[336] = "WOS_UTB_Init_332_KyorakuW_ID"
        set UTB_InitJobs[337] = "WOS_UTB_Init_333_KyorakuE_ID"
        set UTB_InitJobs[338] = "WOS_UTB_Init_334_KyorakuR_ID"
        set UTB_InitJobs[339] = "WOS_UTB_Init_335_KyorakuT_ID"
        set UTB_InitJobs[340] = "WOS_UTB_Init_336_KyorakuF_ID"
        set UTB_InitJobs[341] = "WOS_UTB_Init_337_KyorakuQ2_ID"
        set UTB_InitJobs[342] = "WOS_UTB_Init_338_KyorakuW2_ID"
        set UTB_InitJobs[343] = "WOS_UTB_Init_339_KyorakuE2_ID"
        set UTB_InitJobs[344] = "WOS_UTB_Init_340_KyorakuT4_ID"
        set UTB_InitJobs[345] = "WOS_UTB_Init_341_Kyoraku_ID"
        set UTB_InitJobs[346] = "WOS_UTB_Init_342_TomiokaQ_ID"
        set UTB_InitJobs[347] = "WOS_UTB_Init_343_TomiokaW_ID"
        set UTB_InitJobs[348] = "WOS_UTB_Init_344_TomiokaE_ID"
        set UTB_InitJobs[349] = "WOS_UTB_Init_345_TomiokaR_ID"
        set UTB_InitJobs[350] = "WOS_UTB_Init_346_TomiokaT_ID"
        set UTB_InitJobs[351] = "WOS_UTB_Init_347_TomiokaF_ID"
        set UTB_InitJobs[352] = "WOS_UTB_Init_348_TomiokaG_ID"
        set UTB_InitJobs[353] = "WOS_UTB_Init_349_Tomioka_ID"
        set UTB_InitJobs[354] = "WOS_UTB_Init_350_FrierenQ_ID"
        set UTB_InitJobs[355] = "WOS_UTB_Init_351_FrierenW_ID"
        set UTB_InitJobs[356] = "WOS_UTB_Init_352_FrierenE_ID"
        set UTB_InitJobs[357] = "WOS_UTB_Init_353_FrierenR_ID"
        set UTB_InitJobs[358] = "WOS_UTB_Init_354_FrierenT_ID"
        set UTB_InitJobs[359] = "WOS_UTB_Init_355_FrierenF_ID"
        set UTB_InitJobs[360] = "WOS_UTB_Init_356_FrierenG_ID"
        set UTB_InitJobs[361] = "WOS_UTB_Init_357_FrierenQ2_ID"
        set UTB_InitJobs[362] = "WOS_UTB_Init_358_FrierenQ3_ID"
        set UTB_InitJobs[363] = "WOS_UTB_Init_359_FrierenW2_ID"
        set UTB_InitJobs[364] = "WOS_UTB_Init_360_FrierenT2_ID"
        set UTB_InitJobs[365] = "WOS_UTB_Init_361_FrierenTF_ID"
        set UTB_InitJobs[366] = "WOS_UTB_Init_362_Frieren_ID"
        set UTB_InitJobs[367] = "WOS_UTB_Init_363_TojiQ_ID"
        set UTB_InitJobs[368] = "WOS_UTB_Init_364_TojiW_ID"
        set UTB_InitJobs[369] = "WOS_UTB_Init_365_TojiE_ID"
        set UTB_InitJobs[370] = "WOS_UTB_Init_366_TojiR_ID"
        set UTB_InitJobs[371] = "WOS_UTB_Init_367_TojiT_ID"
        set UTB_InitJobs[372] = "WOS_UTB_Init_368_TojiF_ID"
        set UTB_InitJobs[373] = "WOS_UTB_Init_369_TojiG_ID"
        set UTB_InitJobs[374] = "WOS_UTB_Init_370_TojiQ2_ID"
        set UTB_InitJobs[375] = "WOS_UTB_Init_371_TojiQ3_ID"
        set UTB_InitJobs[376] = "WOS_UTB_Init_372_TojiW2_ID"
        set UTB_InitJobs[377] = "WOS_UTB_Init_373_TojiG2_ID"
        set UTB_InitJobs[378] = "WOS_UTB_Init_374_Toji_ID"
        set UTB_InitJobs[379] = "WOS_UTB_Init_375_MilimQ_ID"
        set UTB_InitJobs[380] = "WOS_UTB_Init_376_MilimW_ID"
        set UTB_InitJobs[381] = "WOS_UTB_Init_377_MilimE_ID"
        set UTB_InitJobs[382] = "WOS_UTB_Init_378_MilimR_ID"
        set UTB_InitJobs[383] = "WOS_UTB_Init_379_MilimT_ID"
        set UTB_InitJobs[384] = "WOS_UTB_Init_380_MilimF_ID"
        set UTB_InitJobs[385] = "WOS_UTB_Init_381_MilimG_ID"
        set UTB_InitJobs[386] = "WOS_UTB_Init_382_MilimW2_ID"
        set UTB_InitJobs[387] = "WOS_UTB_Init_383_MilimT2_ID"
        set UTB_InitJobs[388] = "WOS_UTB_Init_384_Milim_ID"
        set UTB_InitJobs[389] = "WOS_UTB_Init_385_ErzaQ_ID"
        set UTB_InitJobs[390] = "WOS_UTB_Init_386_ErzaW_ID"
        set UTB_InitJobs[391] = "WOS_UTB_Init_387_ErzaE_ID"
        set UTB_InitJobs[392] = "WOS_UTB_Init_388_ErzaR_ID"
        set UTB_InitJobs[393] = "WOS_UTB_Init_389_ErzaT_ID"
        set UTB_InitJobs[394] = "WOS_UTB_Init_390_ErzaG_ID"
        set UTB_InitJobs[395] = "WOS_UTB_Init_391_ErzaG2_ID"
        set UTB_InitJobs[396] = "WOS_UTB_Init_392_Erza1Q_ID"
        set UTB_InitJobs[397] = "WOS_UTB_Init_393_Erza1W_ID"
        set UTB_InitJobs[398] = "WOS_UTB_Init_394_Erza1E_ID"
        set UTB_InitJobs[399] = "WOS_UTB_Init_395_Erza1R_ID"
        set UTB_InitJobs[400] = "WOS_UTB_Init_396_Erza1T_ID"
        set UTB_InitJobs[401] = "WOS_UTB_Init_397_Erza2Q_ID"
        set UTB_InitJobs[402] = "WOS_UTB_Init_398_Erza2W_ID"
        set UTB_InitJobs[403] = "WOS_UTB_Init_399_Erza2E_ID"
        set UTB_InitJobs[404] = "WOS_UTB_Init_400_Erza2R_ID"
        set UTB_InitJobs[405] = "WOS_UTB_Init_401_Erza2T_ID"
        set UTB_InitJobs[406] = "WOS_UTB_Init_402_Erza3Q_ID"
        set UTB_InitJobs[407] = "WOS_UTB_Init_403_Erza3W_ID"
        set UTB_InitJobs[408] = "WOS_UTB_Init_404_Erza3E_ID"
        set UTB_InitJobs[409] = "WOS_UTB_Init_405_Erza3R_ID"
        set UTB_InitJobs[410] = "WOS_UTB_Init_406_Erza3T_ID"
        set UTB_InitJobs[411] = "WOS_UTB_Init_407_Erza4Q_ID"
        set UTB_InitJobs[412] = "WOS_UTB_Init_408_Erza4W_ID"
        set UTB_InitJobs[413] = "WOS_UTB_Init_409_Erza4E_ID"
        set UTB_InitJobs[414] = "WOS_UTB_Init_410_Erza4R_ID"
        set UTB_InitJobs[415] = "WOS_UTB_Init_411_Erza4T_ID"
        set UTB_InitJobs[416] = "WOS_UTB_Init_412_Erza4F_ID"
        set UTB_InitJobs[417] = "WOS_UTB_Init_413_Erza5Q_ID"
        set UTB_InitJobs[418] = "WOS_UTB_Init_414_Erza5W_ID"
        set UTB_InitJobs[419] = "WOS_UTB_Init_415_Erza5E_ID"
        set UTB_InitJobs[420] = "WOS_UTB_Init_416_Erza5R_ID"
        set UTB_InitJobs[421] = "WOS_UTB_Init_417_Erza5T_ID"
        set UTB_InitJobs[422] = "WOS_UTB_Init_418_Erza5F_ID"
        set UTB_InitJobs[423] = "WOS_UTB_Init_419_Erza6Q_ID"
        set UTB_InitJobs[424] = "WOS_UTB_Init_420_Erza6W_ID"
        set UTB_InitJobs[425] = "WOS_UTB_Init_421_Erza6E_ID"
        set UTB_InitJobs[426] = "WOS_UTB_Init_422_Erza6R_ID"
        set UTB_InitJobs[427] = "WOS_UTB_Init_423_Erza6T_ID"
        set UTB_InitJobs[428] = "WOS_UTB_Init_424_Erza7Q_ID"
        set UTB_InitJobs[429] = "WOS_UTB_Init_425_Erza7W_ID"
        set UTB_InitJobs[430] = "WOS_UTB_Init_426_Erza7E_ID"
        set UTB_InitJobs[431] = "WOS_UTB_Init_427_Erza7R_ID"
        set UTB_InitJobs[432] = "WOS_UTB_Init_428_Erza7T_ID"
        set UTB_InitJobs[433] = "WOS_UTB_Init_429_Erza_ID"
        set UTB_InitJobs[434] = "WOS_UTB_Init_430_AstaQ_ID"
        set UTB_InitJobs[435] = "WOS_UTB_Init_431_AstaW_ID"
        set UTB_InitJobs[436] = "WOS_UTB_Init_432_AstaE_ID"
        set UTB_InitJobs[437] = "WOS_UTB_Init_433_AstaR_ID"
        set UTB_InitJobs[438] = "WOS_UTB_Init_434_AstaT_ID"
        set UTB_InitJobs[439] = "WOS_UTB_Init_435_AstaF_ID"
        set UTB_InitJobs[440] = "WOS_UTB_Init_436_AstaG_ID"
        set UTB_InitJobs[441] = "WOS_UTB_Init_437_AstaQ2_ID"
        set UTB_InitJobs[442] = "WOS_UTB_Init_438_AstaW2_ID"
        set UTB_InitJobs[443] = "WOS_UTB_Init_439_AstaR2_ID"
        set UTB_InitJobs[444] = "WOS_UTB_Init_440_AstaT2_ID"
        set UTB_InitJobs[445] = "WOS_UTB_Init_441_AstaQ_ID"
        set UTB_InitJobs[446] = "WOS_UTB_Init_442_AstaQ2_ID"
        set UTB_InitJobs[447] = "WOS_UTB_Init_443_AstaW_ID"
        set UTB_InitJobs[448] = "WOS_UTB_Init_444_AstaW2_ID"
        set UTB_InitJobs[449] = "WOS_UTB_Init_445_AstaE_ID"
        set UTB_InitJobs[450] = "WOS_UTB_Init_446_AstaR2_ID"
        set UTB_InitJobs[451] = "WOS_UTB_Init_447_AstaT_ID"
        set UTB_InitJobs[452] = "WOS_UTB_Init_448_AstaT2_ID"
        set UTB_InitJobs[453] = "WOS_UTB_Init_449_AstaF_ID"
        set UTB_InitJobs[454] = "WOS_UTB_Init_450_AstaG_ID"
        set UTB_InitJobs[455] = "WOS_UTB_Init_451_Asta_ID"
        set UTB_InitJobs[456] = "WOS_UTB_Init_452_Asta_ID"
        set UTB_InitJobs[457] = "WOS_UTB_Init_453_GojoQ_ID"
        set UTB_InitJobs[458] = "WOS_UTB_Init_454_GojoW_ID"
        set UTB_InitJobs[459] = "WOS_UTB_Init_455_GojoE_ID"
        set UTB_InitJobs[460] = "WOS_UTB_Init_456_GojoR_ID"
        set UTB_InitJobs[461] = "WOS_UTB_Init_457_GojoT_ID"
        set UTB_InitJobs[462] = "WOS_UTB_Init_458_GojoF_ID"
        set UTB_InitJobs[463] = "WOS_UTB_Init_459_GojoQ2_ID"
        set UTB_InitJobs[464] = "WOS_UTB_Init_460_GojoW2_ID"
        set UTB_InitJobs[465] = "WOS_UTB_Init_461_GojoE2_ID"
        set UTB_InitJobs[466] = "WOS_UTB_Init_462_GojoRQ_ID"
        set UTB_InitJobs[467] = "WOS_UTB_Init_463_GojoRW_ID"
        set UTB_InitJobs[468] = "WOS_UTB_Init_464_GojoRR_ID"
        set UTB_InitJobs[469] = "WOS_UTB_Init_465_GojoT2_ID"
        set UTB_InitJobs[470] = "WOS_UTB_Init_466_Gojo_ID"
        set UTB_InitJobs[471] = "WOS_UTB_Init_467_BambiettaQ_ID"
        set UTB_InitJobs[472] = "WOS_UTB_Init_468_BambiettaW_ID"
        set UTB_InitJobs[473] = "WOS_UTB_Init_469_BambiettaE_ID"
        set UTB_InitJobs[474] = "WOS_UTB_Init_470_BambiettaR_ID"
        set UTB_InitJobs[475] = "WOS_UTB_Init_471_BambiettaT_ID"
        set UTB_InitJobs[476] = "WOS_UTB_Init_472_BambiettaG_ID"
        set UTB_InitJobs[477] = "WOS_UTB_Init_473_BambiettaQ_ID"
        set UTB_InitJobs[478] = "WOS_UTB_Init_474_BambiettaW_ID"
        set UTB_InitJobs[479] = "WOS_UTB_Init_475_BambiettaE_ID"
        set UTB_InitJobs[480] = "WOS_UTB_Init_476_BambiettaR_ID"
        set UTB_InitJobs[481] = "WOS_UTB_Init_477_BambiettaT2_ID"
        set UTB_InitJobs[482] = "WOS_UTB_Init_478_Bambietta_ID"
        set UTB_InitJobs[483] = "WOS_UTB_Init_479_Bambietta_ID"
        set UTB_InitJobs[484] = "WOS_UTB_Init_480_Bambietta2_ID"
        set UTB_InitJobs[485] = "WOS_UTB_Init_481_KyorakuE4_ID"
        set UTB_InitJobs[486] = "WOS_UTB_Init_482_RimuruG3_2_ID"
        set UTB_InitJobs[487] = "WOS_UTB_Init_483_AlterSaberF_Active_ID"
        set UTB_InitJobs[488] = "WOS_UTB_Init_484_FrostnovaQ_ID"
        set UTB_InitJobs[489] = "WOS_UTB_Init_485_FrostnovaW_ID"
        set UTB_InitJobs[490] = "WOS_UTB_Init_486_FrostnovaE_ID"
        set UTB_InitJobs[491] = "WOS_UTB_Init_487_FrostnovaR_ID"
        set UTB_InitJobs[492] = "WOS_UTB_Init_488_FrostnovaT_ID"
        set UTB_InitJobs[493] = "WOS_UTB_Init_489_FrostnovaF_ID"
        set UTB_InitJobs[494] = "WOS_UTB_Init_490_Frostnova"
        set UTB_InitJobs[495] = "WOS_UTB_Init_491_InoriE2_ID"
        set UTB_InitJobs[496] = "WOS_UTB_Init_492_FrierenTR_ID"
        set UTB_InitJobs[497] = "WOS_UTB_Init_494_AltairQ_ID"
        set UTB_InitJobs[498] = "WOS_UTB_Init_495_AltairW_ID"
        set UTB_InitJobs[499] = "WOS_UTB_Init_496_AltairE_ID"
        set UTB_InitJobs[500] = "WOS_UTB_Init_497_AltairR_ID"
        set UTB_InitJobs[501] = "WOS_UTB_Init_498_AltairT_ID"
        set UTB_InitJobs[502] = "WOS_UTB_Init_499_AltairF_ID"
        set UTB_InitJobs[503] = "WOS_UTB_Init_500_AltairG_ID"
        set UTB_InitJobs[504] = "WOS_UTB_Init_501_AltairSQ_ID"
        set UTB_InitJobs[505] = "WOS_UTB_Init_502_AltairSW_ID"
        set UTB_InitJobs[506] = "WOS_UTB_Init_503_AltairSE_ID"
        set UTB_InitJobs[507] = "WOS_UTB_Init_504_AltairSR_ID"
        set UTB_InitJobs[508] = "WOS_UTB_Init_505_AltairST_ID"
        set UTB_InitJobs[509] = "WOS_UTB_Init_506_AltairSF_ID"
        set UTB_InitJobs[510] = "WOS_UTB_Init_507_AltairSG_ID"
        set UTB_InitJobs[511] = "WOS_UTB_Init_508_AltairTClose_ID"
        set UTB_InitJobs[512] = "WOS_UTB_Init_509_AltairT2_ID"
        set UTB_InitJobs[513] = "WOS_UTB_Init_510_Altair"
        set UTB_InitJobs[514] = "WOS_UTB_Init_511_NahidaQ_ID"
        set UTB_InitJobs[515] = "WOS_UTB_Init_512_NahidaW_ID"
        set UTB_InitJobs[516] = "WOS_UTB_Init_513_NahidaE_ID"
        set UTB_InitJobs[517] = "WOS_UTB_Init_514_NahidaR_ID"
        set UTB_InitJobs[518] = "WOS_UTB_Init_515_NahidaT_ID"
        set UTB_InitJobs[519] = "WOS_UTB_Init_516_NahidaF_ID"
        set UTB_InitJobs[520] = "WOS_UTB_Init_517_NahidaG_ID"
        set UTB_InitJobs[521] = "WOS_UTB_Init_518_Nahida"
        set UTB_InitJobs[522] = "WOS_UTB_Init_519_RicardoQ_ID"
        set UTB_InitJobs[523] = "WOS_UTB_Init_519_RicardoW_ID"
        set UTB_InitJobs[524] = "WOS_UTB_Init_519_RicardoE_ID"
        set UTB_InitJobs[525] = "WOS_UTB_Init_519_RicardoR_ID"
        set UTB_InitJobs[526] = "WOS_UTB_Init_519_RicardoT_ID"
        set UTB_InitJobs[527] = "WOS_UTB_Init_519_RicardoT2_ID"
        set UTB_InitJobs[528] = "WOS_UTB_Init_519_RicardoF_ID"
        set UTB_InitJobs[529] = "WOS_UTB_Init_519_RicardoG_ID"
        set UTB_InitJobs[530] = "WOS_UTB_Init_519_Ricardo"
        set UTB_InitJobs[531] = "WOS_UTB_Init_520_ChenQ_ID"
        set UTB_InitJobs[532] = "WOS_UTB_Init_520_ChenW_ID"
        set UTB_InitJobs[533] = "WOS_UTB_Init_520_ChenW2_ID"
        set UTB_InitJobs[534] = "WOS_UTB_Init_520_ChenE_ID"
        set UTB_InitJobs[535] = "WOS_UTB_Init_520_ChenR_ID"
        set UTB_InitJobs[536] = "WOS_UTB_Init_520_ChenT_ID"
        set UTB_InitJobs[537] = "WOS_UTB_Init_520_ChenQ2_ID"
        set UTB_InitJobs[538] = "WOS_UTB_Init_520_ChenQ3_ID"
        set UTB_InitJobs[539] = "WOS_UTB_Init_520_ChenAirW_ID"
        set UTB_InitJobs[540] = "WOS_UTB_Init_520_ChenAirR_ID"
        set UTB_InitJobs[541] = "WOS_UTB_Init_520_ChenF_ID"
        set UTB_InitJobs[542] = "WOS_UTB_Init_520_ChenG_ID"
        set UTB_InitJobs[543] = "WOS_UTB_Init_520_Chen"
        set UTB_InitJobCount = 543
        set UTB_InitJobIndex = 1
    endfunction

    function WOS_UTB_FlushInitialTips takes nothing returns nothing
        local SpellData data
        loop
            exitwhen UTB_PendingCount == 0
            set UTB_PendingCount = UTB_PendingCount - 1
            set data = UTB_PendingTips[UTB_PendingCount]
            set UTB_PendingTips[UTB_PendingCount] = 0
            set data.initialTipsQueued = false
            call data.SetInitialTips()
        endloop
    endfunction

    private function InitTooltipStep takes nothing returns nothing
        local integer batch = 0
        if not WUI_OwnersDone() then
            call TimerStart(GetExpiredTimer(), 0.125, false, function InitTooltipStep)
            return
        endif
        loop
            exitwhen batch >= UTB_INIT_BATCH or UTB_InitJobIndex > UTB_InitJobCount
            // ExecuteFunc gives each ability/form a fresh operation budget.
            call ExecuteFunc(UTB_InitJobs[UTB_InitJobIndex])
            call ExecuteFunc("WOS_UTB_FlushInitialTips")
            set UTB_InitJobs[UTB_InitJobIndex] = null
            set UTB_InitJobIndex = UTB_InitJobIndex + 1
            set batch = batch + 1
        endloop
        if UTB_InitJobIndex > UTB_InitJobCount then
            set UTB_InitComplete = true
            call DestroyTimer(GetExpiredTimer())
            call WUI_StartupEnd()
            return
        endif
        // One-shot re-armed: a periodic 0.01 timer caught up after slow frames and
        // ran dozens of jobs in one frame during the startup UI build.
        call TimerStart(GetExpiredTimer(), UTB_INIT_PERIOD, false, function InitTooltipStep)
    endfunction

    // ===========================================================================
    // Инициализация событий и фонового таймера
    // ===========================================================================
    // 09.12: abilities with the Charge (chase) mechanic: 2 = miss refund (GearChaseWhiff), 1 = resistance only.
    // Keep in sync with GearChaseBegin / GearChaseWhiff calls in triggers/Heroes.
    private function UTB_RegisterChase takes nothing returns nothing
        call SaveInteger(HT_DATA, AkainuQ_ID, 7777, 2)
        call SaveInteger(HT_DATA, AltairW_ID, 7777, 2) // 09.12e
        call SaveInteger(HT_DATA, BazzBR_ID, 7777, 2) // 10.12
        call SaveInteger(HT_DATA, FrierenQ3_ID, 7777, 2) // 10.12
        call SaveInteger(HT_DATA, RimuruQ2_ID, 7777, 2) // 10.12
        call SaveInteger(HT_DATA, AlterSaberE_ID, 7777, 2)
        call SaveInteger(HT_DATA, AlterSaberW_ID, 7777, 2)
        call SaveInteger(HT_DATA, AstaR_ID, 7777, 2)
        call SaveInteger(HT_DATA, AstaW2_ID, 7777, 2)
        call SaveInteger(HT_DATA, DarkShikiE_ID, 7777, 2)
        call SaveInteger(HT_DATA, Erza1T_ID, 7777, 2)
        call SaveInteger(HT_DATA, Erza2T_ID, 7777, 2)
        call SaveInteger(HT_DATA, Erza4T_ID, 7777, 2)
        call SaveInteger(HT_DATA, Erza5Q_ID, 7777, 2)
        call SaveInteger(HT_DATA, Erza5T_ID, 7777, 2)
        call SaveInteger(HT_DATA, HarribelW_ID, 7777, 2)
        call SaveInteger(HT_DATA, InoriW_ID, 7777, 2)
        call SaveInteger(HT_DATA, InoriW2_ID, 7777, 2)
        call SaveInteger(HT_DATA, KenjakuW_ID, 7777, 2)
        call SaveInteger(HT_DATA, LaxusF_ID, 7777, 2)
        call SaveInteger(HT_DATA, LaxusW_ID, 7777, 2)
        call SaveInteger(HT_DATA, MahoragaG_ID, 7777, 2)
        call SaveInteger(HT_DATA, MahoragaQ_ID, 7777, 2)
        call SaveInteger(HT_DATA, MahoragaW2_ID, 7777, 2)
        call SaveInteger(HT_DATA, NatsuFR_ID, 7777, 2)
        call SaveInteger(HT_DATA, NatsuFT_ID, 7777, 2)
        call SaveInteger(HT_DATA, NatsuW_ID, 7777, 2)
        call SaveInteger(HT_DATA, OkarunE_ID, 7777, 2)
        call SaveInteger(HT_DATA, OkarunW_ID, 7777, 2)
        call SaveInteger(HT_DATA, RicardoE_ID, 7777, 2)
        call SaveInteger(HT_DATA, RicardoQ_ID, 7777, 2)
        call SaveInteger(HT_DATA, StarrkW_ID, 7777, 2)
        call SaveInteger(HT_DATA, TakeshiGF_ID, 7777, 2)
        call SaveInteger(HT_DATA, TakeshiR_ID, 7777, 2)
        call SaveInteger(HT_DATA, TakeshiW2_ID, 7777, 2)
        call SaveInteger(HT_DATA, TojiQ2_ID, 7777, 2)
        call SaveInteger(HT_DATA, TojiQ_ID, 7777, 2)
        call SaveInteger(HT_DATA, TomiokaQ_ID, 7777, 2)
        call SaveInteger(HT_DATA, TomiokaT_ID, 7777, 2)
        call SaveInteger(HT_DATA, TsunaR_ID, 7777, 2)
        call SaveInteger(HT_DATA, RaidenQ_ID, 7777, 1)
        call SaveInteger(HT_DATA, DarkShikiW_ID, 7777, 1)
        call SaveInteger(HT_DATA, AlucardW_ID, 7777, 1)
        call SaveInteger(HT_DATA, RimuruQ3_ID, 7777, 1)
        call SaveInteger(HT_DATA, Erza7E_ID, 7777, 1)
        call SaveInteger(HT_DATA, Erza7T_ID, 7777, 1)
    endfunction

    private function Init takes nothing returns nothing
        local trigger t = CreateTrigger()
        local integer i = 0
        
        set HT_DESC = InitHashtable()
        set HT_DATA = InitHashtable()
        set HT_TIMERS = InitHashtable()
        call UTB_RegisterChase()
        
        call InitTooltipFrameFix()

        set TOOLTIP_FIELD_PROBE = CreateUnit(Player(15), 'hfoo', 0.0, 0.0, 0.0)
        call ShowUnit(TOOLTIP_FIELD_PROBE, false)
        call PauseUnit(TOOLTIP_FIELD_PROBE, true)
        
        call InitTooltipQueue()
        call WUI_StartupBegin()
        call TimerStart(CreateTimer(), 0.125, false, function InitTooltipStep)

        loop
            exitwhen i > 11
            call TriggerRegisterPlayerUnitEvent(t, Player(i), EVENT_PLAYER_HERO_LEVEL, null)
            call TriggerRegisterPlayerUnitEvent(t, Player(i), EVENT_PLAYER_HERO_SKILL, null)
            call TriggerRegisterPlayerUnitEvent(t, Player(i), EVENT_PLAYER_UNIT_PICKUP_ITEM, null)
            call TriggerRegisterPlayerUnitEvent(t, Player(i), EVENT_PLAYER_UNIT_DROP_ITEM, null)
            call TriggerRegisterPlayerUnitEvent(t, Player(i), EVENT_PLAYER_UNIT_USE_ITEM, null)
            set i = i + 1
        endloop
        call TriggerAddAction(t, function OnHeroEvent)

        set POLL_TIMER = CreateTimer()
        call TimerStart(POLL_TIMER, POLL_PERIOD / 12.0, true, function OnPollTimeout)
    endfunction
        
endlibrary
