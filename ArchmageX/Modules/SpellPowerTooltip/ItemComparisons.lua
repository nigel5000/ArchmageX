local _, _AMX = ...; local M = _AMX and _AMX.Module and _AMX.Module("SpellPowerTooltip") or _AMX
local function Public(v) return not (issecretvalue and issecretvalue(v)) end
local function Number(v) return Public(v) and type(v)=="number" and v==v and math.abs(v)<math.huge end
local function Text(v) return Public(v) and type(v)=="string" and v~="" end
local function Table(v) return Public(v) and type(v)=="table" end
local function Read(fn,...)
    if type(fn)~="function" then return end
    local ok,v=pcall(fn,...)
    if ok and Public(v) then return v end
end
local function ItemAPI(key) return C_Item and C_Item[key] or _G[key] end
local schoolNames={[2]="Holy",[3]="Fire",[4]="Nature",[5]="Frost",[6]="Shadow",[7]="Arcane"}
local slots={INVTYPE_HEAD={1},INVTYPE_NECK={2},INVTYPE_SHOULDER={3},INVTYPE_CHEST={5},INVTYPE_ROBE={5},
    INVTYPE_WAIST={6},INVTYPE_LEGS={7},INVTYPE_FEET={8},INVTYPE_WRIST={9},INVTYPE_HAND={10},
    INVTYPE_FINGER={11,12},INVTYPE_TRINKET={13,14},INVTYPE_CLOAK={15},
    INVTYPE_WEAPON={16},INVTYPE_WEAPONMAINHAND={16},INVTYPE_2HWEAPON={16},
    INVTYPE_WEAPONOFFHAND={17},INVTYPE_SHIELD={17},INVTYPE_HOLDABLE={17},
    INVTYPE_RANGED={18},INVTYPE_RANGEDRIGHT={18},INVTYPE_THROWN={18},INVTYPE_RELIC={18}}
local slotLabels={[11]="Ring 1",[12]="Ring 2",[13]="Trinket 1",[14]="Trinket 2",[16]="Main hand",[17]="Off hand"}

local function EquipLocation(link)
    local fn=ItemAPI("GetItemInfoInstant")
    if type(fn)~="function" then return end
    local ok,id,_,_,location=pcall(fn,link)
    if ok and Number(id) and Text(location) then return location,id end
end

local function ItemStats(link)
    local raw=Read(ItemAPI("GetItemStats"),link)
    if not Table(raw) then return end
    local result={}
    for key,value in pairs(raw) do
        if not Text(key) or not Number(value) then return end
        result[key]=value
    end
    return result
end

local function Inventory(slot)
    if type(GetInventoryItemLink)~="function" then return false end
    local ok,link=pcall(GetInventoryItemLink,"player",slot)
    if not ok or not Public(link) or link~=nil and not Text(link) then return false end
    return true,link
end

local function AddStats(into,source,multiplier)
    for k,v in pairs(source) do into[k]=(into[k] or 0)+v*multiplier end
end

local function Sum(stats,...)
    local value=0
    for i=1,select("#",...) do value=value+(stats[select(i,...)] or 0) end
    return value
end

local function Name(link,slot)
    local name=link and link:match("|h%[(.-)%]|h")
    local label=slotLabels[slot] or "Equipped slot"
    if name then return label.." ("..name:gsub("[|%c]","")..")" end
    return label..(link and "" or " (empty)")
end

local function SlotDelta(candidate,location,slot)
    local ok,old=Inventory(slot)
    if not ok then return end
    local delta={}
    AddStats(delta,candidate,1)
    if old then
        local stats=ItemStats(old)
        if not stats then return end
        AddStats(delta,stats,-1)
    end
    if slot==17 then
        local known,main=Inventory(16)
        if not known then return end
        if main then
            local loc=EquipLocation(main)
            if not loc then return end
            if loc=="INVTYPE_2HWEAPON" then return nil,"Requires a one-handed main hand" end
        end
    elseif location=="INVTYPE_2HWEAPON" then
        local known,off=Inventory(17)
        if not known then return end
        if off then
            local stats=ItemStats(off)
            if not stats then return end
            AddStats(delta,stats,-1)
        end
    end
    return delta,Name(old,slot)
end

local function IsForever()
    if type(GetBuildInfo)~="function" then return false end
    local ok,_,_,_,interface=pcall(GetBuildInfo)
    return ok and Number(interface) and interface==16001
end

local function RatingDelta(index,delta,perPoint)
    if delta==0 then return 0 end
    local convert=GetCombatRatingBonusForCombatRatingValue
    local current=Read(GetCombatRating,index)
    if Number(current) and current+delta>=0 then
        local before=Read(convert,index,current)
        local after=Read(convert,index,current+delta)
        if Number(before) and Number(after) and math.abs(after-before)>0 then return after-before end
    end
    -- Forever uses linear ratings. Use the client's conversion on a
    -- nonnegative rating amount if the player rating isn't readable.
    local zero=Read(convert,index,0)
    local value=Read(convert,index,math.abs(delta))
    if Number(zero) and Number(value) and value>zero then
        return (delta<0 and -1 or 1)*(value-zero)
    end
    local currentBonus=Read(GetCombatRatingBonus,index)
    if Number(current) and current>0 and Number(currentBonus) and currentBonus>0 then return delta*currentBonus/current end
    if IsForever() and Number(perPoint) and perPoint>0 then return delta/perPoint end
end

local function IntellectCrit(delta)
    if delta==0 then return 0 end
    local index=Number(LE_UNIT_STAT_INTELLECT) and LE_UNIT_STAT_INTELLECT or 4
    if type(UnitStat)~="function" then return end
    local ok,_,intellect=pcall(UnitStat,"player",index)
    if not ok or not Number(intellect) or intellect+delta<0 then return end
    -- The native stat tooltip uses a fraction from the character's own
    -- class/level curve. Convert both ends rather than a fixed int ratio.
    local before=Read(GetSpellCritChanceFromStat,index,intellect)
    local after=Read(GetSpellCritChanceFromStat,index,intellect+delta)
    if Number(before) and Number(after) then return (after-before)*100 end
end

local function Snapshot()
    local data={power={}}
    for school=2,7 do
        local total=Read(GetSpellBonusDamage,school)
        if Number(total) then data.power[school]=total end
    end
    data.crit=Read(GetSpellCritChance)
    local mod=Read(GetSpellHitModifier)
    local rating=Read(GetCombatRatingBonus,Number(CR_HIT_SPELL) and CR_HIT_SPELL or 8)
    if Number(mod) and Number(rating) then data.hit=mod+rating end
    return data
end

local function Signed(v,decimals)
    if math.abs(v)<.0000001 then v=0 end
    return string.format(decimals and "%+.2f" or "%+g",v)
end

local function Metric(label,before,delta,chance,showDetails,relative)
    if not Number(delta) then return label.." change unavailable" end
    if math.abs(delta)<.0000001 then return nil end
    local positive=delta>0
    local direction=positive and "increase" or "decrease"
    local color=positive and "|cff00ff00" or "|cffff4040"
    local function Highlight(value) return color..value.."|r" end
    local prefix="This will "..Highlight(direction).." "..label.." by "
    local absolute=chance and (Highlight(("%.2f"):format(math.abs(delta))).." percentage points")
        or Highlight(("%g"):format(math.abs(delta)))
    if chance and not relative then absolute=Highlight(("%.2f%%"):format(math.abs(delta))) end
    if not Number(before) then
        return prefix..absolute.." (current total unavailable)"
    end
    local after=before+delta
    local detail
    if chance then detail=("%s pp; %.2f%% to %.2f%%"):format(Signed(delta,true),before,after)
    else detail=("%s; %g to %g"):format(Signed(delta),before,after) end
    if not relative then
        local totals=chance and ("%.2f%% to %.2f%%"):format(before,after) or ("%g to %g"):format(before,after)
        local extra=before>0 and (("%+.2f%% relative; "):format(delta/before*100)..totals) or totals
        return prefix..absolute..(showDetails and (" ("..extra..")") or "")
    end
    if before>0 then
        return prefix..Highlight(("%.2f%%"):format(math.abs(delta)/before*100))..(showDetails and (" ("..detail..")") or "")
    end
    -- A zero baseline cannot produce a relative-percent increase.
    return prefix..absolute..(showDetails and (" ("..detail..")") or "")
end

local function SpellComparisonLines(delta,current,showDetails,modes)
    local rows={}
    local power=Sum(delta,"ITEM_MOD_SPELL_POWER_SHORT","ITEM_MOD_SPELL_DAMAGE_DONE_SHORT")
    local minBefore,minAfter,complete=nil,nil,true
    local changes={}
    for school=2,7 do
        local specific=Sum(delta,"ITEM_MOD_"..schoolNames[school]:upper().."_DAMAGE_SHORT")
        changes[school]=specific
        local before=current.power[school]
        if Number(before) then
            minBefore=math.min(minBefore or before,before)
            minAfter=math.min(minAfter or (before+power+specific),before+power+specific)
        else complete=false end
    end
    -- The Forever character pane uses the smallest of the six displayed
    -- damage schools as general spell power; show changed school bonuses too.
    if complete then rows[#rows+1]=Metric("spell power",minBefore,minAfter-minBefore,false,showDetails,modes.powerRelative~=false)
    else rows[#rows+1]=Metric("spell power",nil,power,false,showDetails,modes.powerRelative~=false) end
    for school=2,7 do
        if changes[school]~=0 then
            rows[#rows+1]=Metric(schoolNames[school].." spell power",current.power[school],power+changes[school],false,showDetails,modes.powerRelative~=false)
        end
    end
    local int=Sum(delta,"ITEM_MOD_INTELLECT_SHORT")
    local critRating=Sum(delta,"ITEM_MOD_CRIT_RATING_SHORT","ITEM_MOD_CRIT_SPELL_RATING_SHORT","ITEM_MOD_SPELL_CRIT_RATING_SHORT")
    local hitRating=Sum(delta,"ITEM_MOD_HIT_RATING_SHORT","ITEM_MOD_HIT_SPELL_RATING_SHORT","ITEM_MOD_SPELL_HIT_RATING_SHORT")
    local critFromInt=IntellectCrit(int)
    local critFromRating=RatingDelta(Number(CR_CRIT_SPELL) and CR_CRIT_SPELL or 11,critRating,14)
    local hit=RatingDelta(Number(CR_HIT_SPELL) and CR_HIT_SPELL or 8,hitRating,10)
    local crit=Number(critFromInt) and Number(critFromRating) and critFromInt+critFromRating or nil
    rows[#rows+1]=Metric("spell critical strike",current.crit,crit,true,showDetails,modes.critRelative==true)
    rows[#rows+1]=Metric("spell hit",current.hit,hit,true,showDetails,modes.hitRelative==true)
    return rows
end

-- Keep the class policy separate from calculations. Hybrids see both
-- playstyles regardless of spec; ranged comparisons are useful for hunters.
local classGroups={
    MAGE={spell=true}, WARLOCK={spell=true}, PRIEST={spell=true},
    WARRIOR={melee=true}, ROGUE={melee=true},
    HUNTER={melee=true,ranged=true},
    PALADIN={spell=true,melee=true}, SHAMAN={spell=true,melee=true},
    DRUID={spell=true,melee=true},
}
local function ClassGroups()
    if type(UnitClass)=="function" then
        local ok,_,class=pcall(UnitClass,"player")
        if ok and Text(class) and classGroups[class] then return classGroups[class] end
    end
    return {spell=true}
end

local function StatValue(index)
    if type(UnitStat)~="function" then return end
    local ok,_,effective=pcall(UnitStat,"player",index)
    if ok and Number(effective) then return effective end
end
local function StatCurveDelta(fn,index,before,delta,multiplier)
    if delta==0 then return 0 end
    if not Number(before) or before+delta<0 then return end
    local a=Read(fn,index,before)
    local b=Read(fn,index,before+delta)
    if Number(a) and Number(b) then return (b-a)*(multiplier or 1) end
end
local function AddKnown(count,...)
    if select("#",...)~=count then return end
    local total=0
    for i=1,select("#",...) do
        local v=select(i,...)
        if not Number(v) then return end
        total=total+v
    end
    return total
end
local function AttackPower(fn)
    if type(fn)~="function" then return end
    local ok,a,b,c=pcall(fn,"player")
    if ok then return AddKnown(3,a,b,c) end
end
local function HitTotal(index,modifier)
    return AddKnown(2,Read(GetCombatRatingBonus,index),Read(modifier))
end
local function PhysicalSnapshot(groups)
    local strength=Number(LE_UNIT_STAT_STRENGTH) and LE_UNIT_STAT_STRENGTH or 1
    local agility=Number(LE_UNIT_STAT_AGILITY) and LE_UNIT_STAT_AGILITY or 2
    local current={strengthIndex=strength,agilityIndex=agility,
        strength=StatValue(strength),agility=StatValue(agility)}
    if groups.melee then
        current.ap=AttackPower(UnitAttackPower)
        current.meleeCrit=Read(GetCritChance)
        current.meleeHit=HitTotal(Number(CR_HIT_MELEE) and CR_HIT_MELEE or 6,GetHitModifier)
        current.apOverride=Read(GetOverrideAPBySpellPower)
    end
    if groups.ranged then
        current.rap=AttackPower(UnitRangedAttackPower)
        current.rangedCrit=Read(GetRangedCritChance)
        current.rangedHit=HitTotal(Number(CR_HIT_RANGED) and CR_HIT_RANGED or 7,GetRangedHitModifier)
    end
    return current
end
local function PhysicalComparisonLines(delta,current,showDetails,modes,groups)
    local rows={}
    local str=Sum(delta,"ITEM_MOD_STRENGTH_SHORT")
    local agi=Sum(delta,"ITEM_MOD_AGILITY_SHORT")
    local ap=Sum(delta,"ITEM_MOD_ATTACK_POWER_SHORT")
    local genericCrit=Sum(delta,"ITEM_MOD_CRIT_RATING_SHORT")
    local genericHit=Sum(delta,"ITEM_MOD_HIT_RATING_SHORT")
    -- The client supplies class/level-specific stat contribution curves.
    -- Never substitute a universal agility-to-crit/AP or rating ratio.
    local agiCrit=StatCurveDelta(GetCritChanceFromStat,current.agilityIndex,current.agility,agi,100)
    rows[#rows+1]=Metric("strength",current.strength,str,false,showDetails,modes.strengthRelative==true)
    rows[#rows+1]=Metric("agility",current.agility,agi,false,showDetails,modes.agilityRelative==true)
    if groups.melee then
        local meleeAP=Sum(delta,"ITEM_MOD_MELEE_ATTACK_POWER_SHORT")
        local apChange=AddKnown(4,ap,meleeAP,
            StatCurveDelta(GetAttackPowerForStat,current.strengthIndex,current.strength,str),
            StatCurveDelta(GetAttackPowerForStat,current.agilityIndex,current.agility,agi))
        -- Spell-power AP override effects are not a normal gear AP swap.
        if Number(current.apOverride) and current.apOverride>0 then
            if str~=0 or agi~=0 or ap~=0 or meleeAP~=0 or Sum(delta,"ITEM_MOD_SPELL_POWER_SHORT","ITEM_MOD_SPELL_DAMAGE_DONE_SHORT")~=0 then
                apChange=nil
            else apChange=0 end
        end
        local critRating=genericCrit+Sum(delta,"ITEM_MOD_CRIT_MELEE_RATING_SHORT","ITEM_MOD_MELEE_CRIT_RATING_SHORT")
        local hitRating=genericHit+Sum(delta,"ITEM_MOD_HIT_MELEE_RATING_SHORT","ITEM_MOD_MELEE_HIT_RATING_SHORT")
        local crit=AddKnown(2,agiCrit,RatingDelta(Number(CR_CRIT_MELEE) and CR_CRIT_MELEE or 9,critRating))
        local hit=RatingDelta(Number(CR_HIT_MELEE) and CR_HIT_MELEE or 6,hitRating)
        rows[#rows+1]=Metric("attack power",current.ap,apChange,false,showDetails,modes.attackPowerRelative~=false)
        rows[#rows+1]=Metric("melee critical strike",current.meleeCrit,crit,true,showDetails,modes.meleeCritRelative==true)
        rows[#rows+1]=Metric("melee hit",current.meleeHit,hit,true,showDetails,modes.meleeHitRelative==true)
    end
    if groups.ranged then
        local rap=AddKnown(3,ap,Sum(delta,"ITEM_MOD_RANGED_ATTACK_POWER_SHORT"),
            StatCurveDelta(GetRangedAttackPowerForStat,current.agilityIndex,current.agility,agi))
        local critRating=genericCrit+Sum(delta,"ITEM_MOD_CRIT_RANGED_RATING_SHORT","ITEM_MOD_RANGED_CRIT_RATING_SHORT")
        local hitRating=genericHit+Sum(delta,"ITEM_MOD_HIT_RANGED_RATING_SHORT","ITEM_MOD_RANGED_HIT_RATING_SHORT")
        local crit=AddKnown(2,agiCrit,RatingDelta(Number(CR_CRIT_RANGED) and CR_CRIT_RANGED or 10,critRating))
        local hit=RatingDelta(Number(CR_HIT_RANGED) and CR_HIT_RANGED or 7,hitRating)
        rows[#rows+1]=Metric("ranged attack power",current.rap,rap,false,showDetails,modes.rangedPowerRelative~=false)
        rows[#rows+1]=Metric("ranged critical strike",current.rangedCrit,crit,true,showDetails,modes.rangedCritRelative==true)
        rows[#rows+1]=Metric("ranged hit",current.rangedHit,hit,true,showDetails,modes.rangedHitRelative==true)
    end
    return rows
end

local function ComparisonLines(delta,spell,physical,showDetails,modes,groups)
    local spells=groups.spell and SpellComparisonLines(delta,spell,showDetails,modes) or {}
    local attacks=(groups.melee or groups.ranged) and PhysicalComparisonLines(delta,physical,showDetails,modes,groups) or {}
    if #spells==0 then return attacks end
    if #attacks==0 then return spells end
    local rows={"Spell"}
    for _,line in ipairs(spells) do rows[#rows+1]=line end
    rows[#rows+1]=" "
    rows[#rows+1]="Physical"
    for _,line in ipairs(attacks) do rows[#rows+1]=line end
    return rows
end

function M.ItemComparisonLines(link,showDetails,modes)
    modes=modes or {}
    if not Text(link) then return end
    local loc=EquipLocation(link)
    local targets=loc and slots[loc]
    if not targets then return end
    local candidate=ItemStats(link)
    if not candidate then return end
    if loc=="INVTYPE_WEAPON" and Read(CanDualWield)==true then targets={16,17} end
    local groups=ClassGroups()
    local spell=groups.spell and Snapshot()
    local physical=(groups.melee or groups.ranged) and PhysicalSnapshot(groups)
    local result={showDetails and "Estimated gear change (item stats)" or "Estimated gear change"}
    for _,slot in ipairs(targets) do
        local delta,label=SlotDelta(candidate,loc,slot)
        if delta then
            local rows=ComparisonLines(delta,spell,physical,showDetails,modes,groups)
            if #rows>0 then
                if #targets>1 then
                    if #result>1 then result[#result+1]=" " end
                    result[#result+1]="If replacing "..label..":"
                end
                for _,line in ipairs(rows) do result[#result+1]=line end
            end
        elseif label and #targets==1 then result[#result+1]=label end
    end
    return #result>1 and result or nil
end

function M.ItemTooltipLink(tip,data,info)
    if not Table(data) then return end
    if not Public(data.guid) or not Public(data.hyperlink) then return end
    if Text(data.guid) then
        local link=Read(ItemAPI("GetItemLinkByGUID"),data.guid)
        if Text(link) then return link end
    end
    if Text(data.hyperlink) then return data.hyperlink end
    if type(tip.GetItem)=="function" then
        local ok,_,link=pcall(tip.GetItem,tip)
        if ok and Text(link) then return link end
    end
    if Table(info) and Public(info.getterName) and Table(info.getterArgs) then
        local args=info.getterArgs
        if info.getterName=="GetBagItem" and Number(args[1]) and Number(args[2]) then
            return Read(C_Container and C_Container.GetContainerItemLink,args[1],args[2])
        elseif info.getterName=="GetInventoryItem" and Text(args[1]) and Number(args[2]) then
            return Read(GetInventoryItemLink,args[1],args[2])
        end
    end
    -- Do not substitute a base item ID for a missing instance hyperlink
    -- when the callback supplied a GUID (it may be a different suffix).
    if not data.guid and Number(data.id) and data.id>0 then return ("item:%d"):format(data.id) end
end
