globals
    hashtable ItemCache = InitHashtable()
endglobals
function debugcditem takes integer i returns boolean 
return i == 'I012' or i == 'I01P' or i == 'I01O' or i == 'I01Q' or i == 'I00M' or i == 'I00X' or i == 'I00L' or i == 'I01I' or i == MihawkEvolved_ID or i == 'I00H' or i == BlackHeartEvolved_ID or i == ItachiSetEvolved_ID or i == RaikageHatEvolved_ID or i == 'I020' or i == 'I023' or i == 'I024'
endfunction

// Item class Purchasable is the project's Agility catalogue class.
// Change only the carrier's ability instance; never the global object mana cost.
function Toji_FreeAgilityItem takes unit u, item it returns nothing
    local integer aid
    local integer rank
    local integer index = 0
    local ability ab = null
    static if LIBRARY_TojiSpells then
        if GetUnitTypeId(u) == Toji_ID and GetItemType(it) == ITEM_TYPE_PURCHASABLE then
            loop
                set ab = BlzGetItemAbilityByIndex(it, index)
                exitwhen ab == null
                set aid = BlzGetAbilityId(ab)
                set rank = 0
                loop
                    exitwhen rank >= IMaxBJ(1, BlzGetAbilityIntegerField(ab, ABILITY_IF_LEVELS))
                    call BlzSetUnitAbilityManaCost(u, aid, rank, 0)
                    set rank = rank + 1
                endloop
                set index = index + 1
            endloop
        endif
    endif
    set ab = null
endfunction

function RefreshItemCache takes unit u returns nothing
    local integer unitHid = GetHandleId(u)
    local integer slot = 0
    local item it

    // Удаляем старые данные об инвентаре этого юнита.
    call FlushChildHashtable(ItemCache, unitHid)

    loop
        exitwhen slot > 5

        set it = UnitItemInSlot(u, slot)

        if it != null then
            call SaveBoolean(ItemCache,unitHid,GetItemTypeId(it),true)
            if GetItemTypeId(it) == DreamsOfWisdom_ID then
                call SetItemCharges(it, DreamsOfWisdom_Stacks(u))
            endif
            call GearStackItemCharges(u, it)
            call Toji_FreeAgilityItem(u, it)
        endif

        set slot = slot + 1
    endloop

    set it = null
endfunction
function getdebugcditem_abi_id takes integer i returns integer
local integer id = 0
if i == 'I012' then 
set id = 'A04Y'
endif
if i == 'I01P' then 
set id = 'A081'
endif
if i == 'I01O' then 
set id = 'A07O'
endif
if i == 'I01Q' then 
set id = 'A080'
endif
if i == 'I00M' then 
set id = 'A01W'
endif
if i == 'I00X' then 
set id = 'A04Q'
endif
if i == 'I00L' then 
set id = 'A01D'
endif
if i == 'I01I' or i == MihawkEvolved_ID then 
set id = 'A07E'
endif
if i == 'I00H' or i == BlackHeartEvolved_ID then
set id = 'A01I'
endif
if i == ItachiSetEvolved_ID then
set id = ItachiSetEvolved_CD_ID
endif
if i == RaikageHatEvolved_ID then
set id = RaikageHatEvolved_CD_ID
endif
if i == 'I020' then 
set id = 'A09U'
endif
if i == 'I023' then 
set id = 'A0BY'
endif
if i == 'I024' then 
set id = 'A0BZ'
endif
return id
endfunction
// Match the shop's exclusive item classes. As with the mobility group, the
// earliest inventory slot stays equipped and later slots use the normal sale.
function ItemEnter_SellClassConflicts takes unit u, integer id returns nothing
    local integer family = ShopInventoryConflictClass(id)
    local integer slot = 0
    local boolean kept = false
    local boolean notified = false
    local item carried
    if family == 0 then
        return
    endif
    loop
        exitwhen slot >= 6
        set carried = UnitItemInSlot(u, slot)
        if ShopInventoryConflictClass(GetItemTypeId(carried)) == family then
            if kept then
                if not notified then
                    call DisplayTimedTextToPlayer(GetOwningPlayer(u), 0, 0, 3, "|c00F20000You can't own more than one item of the same type!|r")
                    set notified = true
                endif
                call AutoSellConflictingItem(u, carried)
            else
                set kept = true
            endif
        endif
        set slot = slot + 1
    endloop
    set carried = null
endfunction

// Defensive set (ShopIsDefensiveSetItem): dropping and picking up must not bypass the
// shop limit, so the picked-up item over SHOP_DEFENSIVE_SET_MAX is sold back.
function ItemEnter_SellDefensiveSetExtra takes unit u, item picked returns nothing
    local integer slot = 0
    local integer count = 0
    if not ShopIsDefensiveSetItem(GetItemTypeId(picked)) then
        return
    endif
    loop
        exitwhen slot >= 6
        if ShopIsDefensiveSetItem(GetItemTypeId(UnitItemInSlot(u, slot))) then
            set count = count + 1
        endif
        set slot = slot + 1
    endloop
    if count > SHOP_DEFENSIVE_SET_MAX then
        call DisplayTimedTextToPlayer(GetOwningPlayer(u), 0, 0, 3, "|c00F20000Defensive set: you can carry at most " + I2S(SHOP_DEFENSIVE_SET_MAX) + " of these items!|r")
        call AutoSellConflictingItem(u, picked)
    endif
endfunction

function Trig_ItemEnter_Actions takes nothing returns nothing
local unit c = GetTriggerUnit()
local item ti = GetManipulatedItem()
local integer id = GetItemTypeId(ti)
local integer i = GetPlayerId(GetOwningPlayer(c))
local integer k = 0
local real r = 0
local integer owner = GetItemUserData(ti)
local integer p = i+1
local integer check = 0
call TooltipApplyItemText(ti) // подсказка в инвентаре в стиле способностей (TooltipBuilder, кэш по типу)
// Scroll of Mastery: permanent +3 Str/Agi/Int, the scroll itself is consumed.
// Only the player's own hero: the shop price probe (pricesell) must keep the scroll to read its value.
if id == 'I04D' and i < 10 and c == Hero[i] then
    call SetHeroStr(c, GetHeroStr(c, false) + 3, true)
    call SetHeroAgi(c, GetHeroAgi(c, false) + 3, true)
    call SetHeroInt(c, GetHeroInt(c, false) + 3, true)
    call DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\Items\\AIam\\AIamTarget.mdl", c, "origin"))
    call RemoveItem(ti)
    set c = null
    set ti = null
    return
endif
if id == DreamsOfWisdom_ID then
    call AddMpRegen(c, 3, true)
endif
if id == 'I00C' then
call AddHpRegen(c,5,true) 
endif
if id == 'I03I' then
call AddHpRegen(c,10,true) 
endif
if id == 'I03J' then
call AddHpRegen(c,15,true) 
endif
if id == 'I03O' then
call AddHpRegen(c,20,true) 
endif
if id == 'I03P' then
call AddHpRegen(c,25,true) 
endif
if debugcditem(id) then 
set r = LoadReal(hs,GetHandleId(c),GearKey(GEAR_KEY_I2S, "", id))
set k = getdebugcditem_abi_id(id)
if r > 0 then 
if k == 'A01W' then 
call UnitRemoveAbility(c,'A07Q')
call MyRemoveAbility(c,r,'A07Q',0)
endif
call BlzStartUnitAbilityCooldown(c,k,r)
endif
endif

if id == HashiramaCells_ID then
call AddHpRegen(c,HashiramaCells_HpRegen,true)
endif
if id == 'I00Y' then
call AddHpRegen(c,20,true) 
endif
if id == 'I027' then
call AddHpRegen(c,2,true) 
endif
if id == 'I026' then
call AddMpRegen(c,2,true) 
endif
if id == 'I028' then
call AddMpRegen(c,4,true)
call AddHpRegen(c,5,true) 
endif
if id == 'I00H' then
//call AddHpRegen(c,5,true) 
endif
if id == 'I01I' then
endif
if id == 'I01B' then
endif
if id == 'I011' then
call AddHpRegen(c,15,true)
call AddMpRegen(c, 5, true)
endif
if id == 'I020' then
call AddHpRegen(c,25,true) // Jewel 26.11: was 15
endif
if id == 'I021' then
//call AddMpRegen(c,4,true) 
endif
if id == 'I024' then
call AddHpRegen(c,15,true)
call AddMpRegen(c, 5, true)
endif
if id == 'I025' then
call AddHpRegen(c,15,true)
call AddMpRegen(c, 5, true)
endif
if id == 'I00D' then
call AddMpRegen(c,2,true) 
endif
if id == 'I03K' then
call AddMpRegen(c,4,true) 
endif
if id == 'I03L' then
call AddMpRegen(c,6,true) 
endif
if id == 'I03M' then
call AddMpRegen(c,8,true) 
endif
if id == 'I03N' then
call AddMpRegen(c,10,true) 
endif
if id == 'I00O' then
call AddMpRegen(c,4,true) 
call AddSpellLevel(c,'A01C',7,true)
    endif
    if id == 'I01N' then
call AddHpRegen(c,10,true)
call AddSpellLevel(c,'A01C',7,true)
    endif
    if id == 'I00G' then
    call AddMpRegen(c,1,true) 
    endif
if id == 'I00T' then
endif
if id == Tekkai_ID then
call AddHpRegen(c,Tekkai_HpRegen,true)
endif
if id == 'I00E' then
call AddSpellLevel(c,'A01C',10,true)
call AddHpRegen(c,Incursio_HpRegen,true)
call AddMpRegen(c,Incursio_MpRegen,true)
endif
// 12.11 Evolved mobility: +30 ms and x2 regen of the base item.
if id == IncursioEvolved_ID then
call AddSpellLevel(c,'A01C',IncursioEvolved_MsLevels,true)
call AddHpRegen(c,IncursioEvolved_HpRegen,true)
call AddMpRegen(c,IncursioEvolved_MpRegen,true)
endif
if id == UraharaSetEvolved_ID then
call AddSpellLevel(c,'A01C',UraharaSetEvolved_MsLevels,true)
call AddMpRegen(c,UraharaSetEvolved_MpRegen,true)
endif
if id == HiraishinEvolved_ID then
call HiraishinEvolved_PickUp(c, ti)
call AddSpellLevel(c,'A01C',HiraishinEvolved_MsLevels,true)
call AddHpRegen(c,HiraishinEvolved_HpRegen,true)
endif
if id == 'I007' then 
call AddSpellLevel(c,'A01C',5,true)
endif
if id == 'I018' then
call AddMpRegen(c,4,true)
endif
if id == 'I017' then
call AddMpRegen(c,4,true)
call AddHpRegen(c,5,true) 
call AddSpellLevel(c,'A01C',2,true)
endif
if id == 'I03U' then
call AddMpRegen(c,6,true)
call AddHpRegen(c,15,true) 
call AddSpellLevel(c,'A01C',3,true)
endif
if id == 'I00N'  then
call AddSpellLevel(c,'A01C',4,true)
endif
if id == 'I00M'  then 
set k = GetItemCharges(UnitItemInSlot(Hero[i],IsItemInInventory3(Hero[i],'I00M')))
    if k== 0 then 
    // Cup of Tea starts at 500 damage threshold (stacks).
    set k = 500
    endif
    if k> 9999 then 
    set k = 9999
    endif
    call SetItemCharges(UnitItemInSlot(Hero[i],IsItemInInventory3(Hero[i],'I00M')),k)
    endif
    if id == 'I043' then 
set k = GetItemCharges(UnitItemInSlot(Hero[i],IsItemInInventory3(Hero[i],'I043')))
    if k== 0 then 
    // Crafted from a Cup of Tea: keep its stacks.
    set k = 1000
    if ShopCraftTeaCharges > 0 then
        set k = ShopCraftTeaCharges
        set ShopCraftTeaCharges = 0
    endif
    endif
    if k> 9999 then 
    set k = 9999
    endif
    call SetItemCharges(UnitItemInSlot(Hero[i],IsItemInInventory3(Hero[i],'I043')),k)
    endif
if i<10 and TestMode == false then 
//call SetItemDroppable(ti,false)
endif
    if owner == 0 then
        call SetItemUserData(ti,p)
    elseif owner != p then
    set check = 1
        call UnitRemoveItem(c,ti)
        call SetItemPosition(ti,GetUnitX(c),GetUnitY(c))
    endif
    if check == 0 then 
// Учёт статистики использует уже существующий ItemEnter-триггер.
// Вызов идёт после проверки владельца: отклонённый чужой предмет не считается.
//call SaveSystem_OnItemAcquired(c, ti)
call IsItemInInventory4(c,id)
call IsItemInInventory42(c,'I024','I025','ZZZZ')
call IsItemInInventory42(c,'I00E','I00O','I01N')
call IsItemInInventory42(c,IncursioEvolved_ID,UraharaSetEvolved_ID,HiraishinEvolved_ID)
call IsItemInInventory42(c,'I00E',UraharaSetEvolved_ID,HiraishinEvolved_ID)
call IsItemInInventory42(c,'I00O',IncursioEvolved_ID,HiraishinEvolved_ID)
call IsItemInInventory42(c,'I01N',IncursioEvolved_ID,UraharaSetEvolved_ID)
call IsItemInInventory42(c,'I00E',IncursioEvolved_ID,'ZZZZ')
call IsItemInInventory42(c,'I00O',UraharaSetEvolved_ID,'ZZZZ')
call IsItemInInventory42(c,'I01N',HiraishinEvolved_ID,'ZZZZ')
call IsItemInInventory42(c,Kairoseki_ID,KairosekiEvolved_ID,'ZZZZ')
call IsItemInInventory42(c,'I00J','I01M','ZZZZ')
call IsItemInInventory42(c,'I00R','I01L','ZZZZ')
call IsItemInInventory42(c,'I00V','I02A','ZZZZ') // Bunshin Scroll / Turbo Neko
call IsItemInInventory42(c,BunshinScrollEvolved_ID,TurboNekoEvolved_ID,'ZZZZ')
call IsItemInInventory42(c,'I00V',TurboNekoEvolved_ID,BunshinScrollEvolved_ID)
call IsItemInInventory42(c,'I02A',BunshinScrollEvolved_ID,TurboNekoEvolved_ID)
call IsItemInInventory42(c,ArmamentHaki_ID,ArmamentHakiEvolved_ID,'ZZZZ')
call IsItemInInventory42(c,'I00Z',NaofumiShieldEvolved_ID,'ZZZZ')
call IsItemInInventory42(c,'I012',FairyTailEvolved_ID,'ZZZZ')
call IsItemInInventory42(c,'I02H',YataMirrorEvolved_ID,'ZZZZ')
call IsItemInInventory42(c,'I040',PhilosopherEvolved_ID,'ZZZZ')
call IsItemInInventory42(c,'I02T','I03F','I03E')
call IsItemInInventory42(c,KusanagiFire_ID,KusanagiWater_ID,KusanagiElectro_ID) // one elemental Kusanagi
call ItemEnter_SellClassConflicts(c, id)
call ItemEnter_SellDefensiveSetExtra(c, ti)

 call AddAinzItemGoldCost(c, ti)
endif
call RefreshItemCache(c)
set ti = null
set c = null
endfunction

//=================================================================================
function InitTrig_ItemEnter takes nothing returns nothing
    set gg_trg_ItemEnter = CreateTrigger(  )
    call TriggerRegisterAnyUnitEventBJ( gg_trg_ItemEnter, EVENT_PLAYER_UNIT_PICKUP_ITEM )
    call TriggerAddAction( gg_trg_ItemEnter, function Trig_ItemEnter_Actions )
endfunction

