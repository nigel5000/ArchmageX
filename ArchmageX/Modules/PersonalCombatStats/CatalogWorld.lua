local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("PersonalCombatStats") or _AMX
local xpAwards,xpHints,moneyAwards,moneyHints={},{},{},{}
local itemPending,consumables={},{}
local spellNames,itemInfoCache={},{}
local itemInfoCount,itemInfoLimit=0,512
local skills,reputations,questSeen={}, {}, {}
local bagScan,worldScan,lastGear,lastAmmo,lastShards,lastPetDead,lastPetExists
local bagsDirty,skillsDirty,repDirty,gearDirty,hasHealthPotion=true,true,true,true,false
local potionCheckAt,lastShardCheck,lastAmmoCheck=nil,nil,nil
local itemConsumableCache,itemConsumableCount={},0
local worldPlayerClass,worldClassChecked=nil,false
local function WorldPlayerClass()
    if not worldClassChecked then
        worldClassChecked=true
        if type(UnitClass)=="function" then
            local ok,_,cls=pcall(UnitClass,"player")
            if ok and PCS.CatalogText(cls) then worldPlayerClass=cls end
        end
    end
    return worldPlayerClass
end
local fishingLoot,fishingCounted,craftingLoot,postage
local hooks={}
function PCS.ClearCatalogMoneyEvidence()
    moneyAwards,moneyHints={},{}
    hooks.tradeIn,hooks.tradeOut=nil,nil
    PCS.ClearMerchantEvidence()
end
local recentDiscoveries,templateCache={},{}
local killXPTemplates={"COMBATLOG_XPGAIN_FIRSTPERSON","COMBATLOG_XPGAIN_FIRSTPERSON_GROUP","COMBATLOG_XPGAIN_FIRSTPERSON_RAID",
    "COMBATLOG_XPGAIN_FIRSTPERSON_UNNAMED","COMBATLOG_XPGAIN_FIRSTPERSON_UNNAMED_GROUP","COMBATLOG_XPGAIN_FIRSTPERSON_UNNAMED_RAID"}
for _,n in ipairs({1,2,4,5}) do
    local key="COMBATLOG_XPGAIN_EXHAUSTION"..n
    for _,suffix in ipairs({"","_GROUP","_RAID"}) do killXPTemplates[#killXPTemplates+1]=key..suffix end
end
local function At() return PCS.Read(GetTime) or 0 end
local function Valid(value) return PCS.Number(value) and value>=0 end
local function APIs(tableName,method,legacy)
    local object=_G[tableName]
    return PCS.CatalogPublicTable(object) and type(object[method])=="function" and object[method] or _G[legacy or ""]
end
local function PlainNumber(text)
    if not PCS.CatalogText(text) then return end
    local value=tonumber((text:gsub("[^%d]","")))
    return Valid(value) and value or nil
end
local function TemplatePattern(template)
    if not PCS.CatalogText(template) then return end
    local result,kinds,arguments={},{},{}
    local i=1
    while i<=#template do
        local part=template:sub(i)
        local positional,kind=part:match("^%%(%d+)%$([sd])")
        local ordinary=part:match("^%%([sd])")
        if kind or ordinary then
            kind=kind or ordinary;kinds[#kinds+1]=kind
            arguments[tonumber(positional) or #kinds]=#kinds
            result[#result+1]=kind=="d" and "([%d%.,%s\194\160\226\128\175]+)" or "(.-)"
            i=i+(positional and #positional+3 or 2)
        elseif part:sub(1,2)=="%%" then result[#result+1]="%%";i=i+2
        else
            local char=template:sub(i,i)
            result[#result+1]=char:match("[%^%$%(%)%%%.%[%]%*%+%-%?]") and "%"..char or char
            i=i+1
        end
    end
    return "^"..table.concat(result).."$",kinds,arguments
end
local function MatchTemplate(message,key)
    if not PCS.CatalogText(message) then return end
    local template=PCS.CatalogText(_G[key])
    if not template then return end
    local cached=templateCache[key]
    if not cached or cached.template~=template then
        local pattern,kinds,arguments=TemplatePattern(template)
        cached={template=template,pattern=pattern,kinds=kinds,arguments=arguments};templateCache[key]=cached
    end
    local pattern,kinds=cached.pattern,cached.kinds
    local values={message:match(pattern)}
    if #values==0 then return end
    local numbers={}
    for i,kind in ipairs(kinds) do if kind=="d" then numbers[#numbers+1]=PlainNumber(values[i]) end end
    return numbers,values,cached.arguments
end
local function CleanQueue(queue)
    for i=#queue,1,-1 do if At()-queue[i].at>2 or queue[i].amount<=0 then table.remove(queue,i) end end
end
local function MatchEvidence(award,hint)
    if not hint.exact then return math.min(award.amount,hint.amount) end
    if award.amount==hint.amount then return award.amount end
    -- One merchant update can report several sales even if wallet events
    -- arrive individually. Match each listed sale price once in that case.
    if hint.prices then
        for i,price in ipairs(hint.prices) do
            if price==award.amount then table.remove(hint.prices,i);return price end
        end
    end
end
local function Reconcile(awards,hints,other)
    CleanQueue(awards);CleanQueue(hints)
    for _,hint in ipairs(hints) do
        for _,award in ipairs(awards) do
            local amount
            if award.amount>0 and hint.amount>0 and math.abs(award.at-hint.at)<=1.5 and (not hint.direction or hint.direction==award.direction) then
                amount=MatchEvidence(award,hint)
            end
            if amount then
                PCS.CatalogEach(function(data,owner)
                    PCS.CatalogChange(data,award.other or other,-amount)
                    PCS.CatalogChange(data,hint.key,amount)
                    local definition=PCS.rowDefinitions[hint.key]
                    if definition and definition.provider then data.enabled[definition.provider]=true end
                    if hint.key=="xpKills" then
                        local scopeKey=owner==PCS.history.cumulative and "Cumulative" or owner.level and "Level "..owner.level or "Session "..(owner.id or PCS.history.liveID)
                        hint.counted=hint.counted or {}
                        if not hint.counted[scopeKey] then hint.counted[scopeKey]=true;PCS.CatalogChange(data,"killXPAwards",1) end
                    end
                    if hint.mobName then
                        data.enabled.enemyXP=true
                        data.flags.enemyXP="XP awards identify the enemy name, not its level. These awards stay in a separate Level Unavailable bucket."
                        PCS.CatalogMap(data,"enemyXP",hint.mobName.." - Level Unavailable","xp",amount)
                    end
                    if hint.rested and hint.original and hint.original>0 then
                        data.enabled.restedBonus=true;PCS.CatalogChange(data,"restedEarned",amount*hint.rested/hint.original)
                    end
                end,award.context)
                if award.direction=="earned" and PCS.db.excludeUncategorizedIncome then PCS.FeedMarkRow("goldEarned") end
                award.amount=award.amount-amount;hint.amount=hint.amount-amount
                if award.direction then
                    PCS.ArchiveEvent("money_source",award.context,hint.key,amount,award.direction)
                end
                if award.direction and (hint.key=="moneyVendorSales" or hint.key=="moneyRepairs") then
                    local tracker=LevelTracker
                    if type(tracker)=="table" and type(tracker.RecordMerchantMilestone)=="function" then
                        tracker.RecordMerchantMilestone(hint.key,amount)
                    end
                end
            end
        end
    end
    CleanQueue(awards);CleanQueue(hints)
end
function PCS.CatalogXP(amount,context)
    if not Valid(amount) or amount==0 then return end
    PCS.CatalogAdd("xpOther",amount,nil,context)
    PCS.CatalogAdd("largestXPAward",amount,"max",context)
    xpAwards[#xpAwards+1]={amount=amount,at=At(),context=context}
    Reconcile(xpAwards,xpHints,"xpOther")
    if PCS.CatalogXPWindow then PCS.CatalogXPWindow(amount,context) end
end
function PCS.CatalogXPHint(key,amount,rested,mobName,marker)
    if not Valid(amount) or amount==0 then return end
    if marker~=false then PCS.LevelXPHint(key,amount,mobName) end
    xpHints[#xpHints+1]={key=key,amount=amount,at=At(),rested=Valid(rested) and rested<=amount and rested or nil,original=amount,mobName=PCS.CatalogText(mobName)}
    Reconcile(xpAwards,xpHints,"xpOther")
end
local function DiscoverXP(message)
    local numbers=MatchTemplate(message,"ERR_ZONE_EXPLORED_XP")
    if not numbers then return end
    local now=At()
    for text,at in pairs(recentDiscoveries) do
        if now-at>1.2 then recentDiscoveries[text]=nil end
    end
    -- Some clients deliver both the center-screen notice and the chat line.
    if recentDiscoveries[message] then return end
    recentDiscoveries[message]=now
    PCS.CatalogEnable("exploration");PCS.CatalogAdd("areasDiscovered",1)
    if numbers[1] then PCS.CatalogXPHint("xpExploration",numbers[1]) end
end
function PCS.CatalogMoney(key,amount)
    if not Valid(amount) or amount==0 then return end
    local other=key=="earned" and "moneyOtherIn" or "moneyOtherOut"
    PCS.CatalogEnable("money")
    PCS.CatalogAdd(other,amount)
    local context=PCS.CaptureEventHistoryContext(PCS.HistoryContext())
    PCS.ArchiveEvent("wallet",context,key,amount)
    moneyAwards[#moneyAwards+1]={amount=amount,at=At(),context=context,direction=key,other=other}
    Reconcile(moneyAwards,moneyHints)
    PCS.CatalogCore("goldNet",key=="earned" and amount or -amount)
end
function PCS.CatalogMoneyHint(key,amount,direction,prices)
    if not Valid(amount) or amount==0 then return end
    local definition=PCS.rowDefinitions[key]
    if definition and definition.provider then PCS.CatalogEnable(definition.provider) end
    moneyHints[#moneyHints+1]={key=key,amount=amount,at=At(),direction=direction,exact=true,prices=prices}
    Reconcile(moneyAwards,moneyHints)
end
local function ItemInfo(item)
    if itemInfoCache[item] then return itemInfoCache[item] end
    local info=PCS.CatalogCall(APIs("C_Item","GetItemInfo","GetItemInfo"),item)
    if not info or not PCS.CatalogText(info[1]) or not Valid(info[3]) or not Valid(info[11]) then return end
    local value={name=info[1],quality=info[3],price=info[11],class=PCS.Number(info[12]) and info[12] or nil,subclass=PCS.Number(info[13]) and info[13] or nil}
    if itemInfoCount>=itemInfoLimit then itemInfoCache={};itemInfoCount=0 end
    itemInfoCache[item]=value;itemInfoCount=itemInfoCount+1;return value
end
local function ItemMetadata(entry)
    local info=ItemInfo(entry.id)
    if not info then return false end
    PCS.CatalogEnable("itemInfo")
    PCS.CatalogEach(function(data)
        PCS.CatalogChange(data,"vendorValueLooted",info.price*entry.count)
        PCS.CatalogChange(data,"bestDrop",info.price,"max");PCS.CatalogChange(data,"bestStack",info.price*entry.count,"max")
        PCS.CatalogMap(data,"quality",PCS.CatalogText(_G["ITEM_QUALITY"..info.quality.."_DESC"]) or ({[0]="Poor",[1]="Common",[2]="Uncommon",[3]="Rare",[4]="Epic",[5]="Legendary"})[info.quality] or "Quality "..info.quality,"items",entry.count)
        if info.class==7 then
            local key=info.subclass==5 and "clothCollected" or info.subclass==6 and "leatherCollected" or
                info.subclass==7 and "oreCollected" or info.subclass==9 and "herbsCollected"
            if key then PCS.CatalogChange(data,key,entry.count) end
        elseif info.class==9 then PCS.CatalogChange(data,"recipesFound",entry.count) end
    end,entry.context)
    return true
end
function PCS.CatalogLoot(item,count,created)
    if not PCS.Number(item) or not Valid(count) or count==0 then return end
    local context=PCS.HistoryContext()
    PCS.ArchiveEvent(created and "item_created" or "item_looted",context,item,count,not not fishingLoot)
    if created then if PCS.CatalogCreatedItem then PCS.CatalogCreatedItem(item,count) end;return end
    PCS.CatalogAdd("itemsLooted",count,nil,context)
    PCS.CatalogEach(function(data) PCS.CatalogMap(data,"items",tostring(item),"items",count) end,context)
    if fishingLoot then
        PCS.CatalogAdd("fishCaught",count)
        if not fishingCounted then PCS.CatalogAdd("fishingSuccesses",1);fishingCounted=true end
    end
    local entry={id=item,count=count,context=context}
    if not ItemMetadata(entry) then
        itemPending[#itemPending+1]=entry
        PCS.CatalogAdd("pendingItemInfo",1,nil,context)
        local request=APIs("C_Item","RequestLoadItemDataByID")
        if type(request)=="function" then pcall(request,item) end
    end
end
local function ContainerInfo(bag,slot)
    if C_Container and type(C_Container.GetContainerItemInfo)=="function" then
        local info=PCS.Read(C_Container.GetContainerItemInfo,bag,slot)
        if PCS.CatalogPublicTable(info) and PCS.Number(info.itemID) and Valid(info.stackCount) then
            return info.itemID,info.stackCount
        end
    else
        local info=PCS.CatalogCall(GetContainerItemInfo,bag,slot)
        if info and Valid(info[2]) and PCS.CatalogText(info[7]) then
            local id=tonumber(info[7]:match("item:(%d+)"));if id then return id,info[2] end
        end
    end
end
local function SpellName(id)
    if spellNames[id] then return spellNames[id] end
    local name=PCS.CatalogText(PCS.Read(C_Spell and C_Spell.GetSpellName,id)) or PCS.CatalogText(PCS.Read(GetSpellInfo,id))
    if name then spellNames[id]=name end
    return name
end
local CONSUMABLE_GROUPS={
    healthPotion={17534,17535,439,440,441,2024},
    manaPotion={17530,17531,437,438,2023},
    bandage={746,1159,3267,3268,7926,7927,10838,10839,18608,18610},
    food={433,434,435,1127,1129,1131,10256,18229},
    drink={430,431,432,1133,1135,1137,10250,18233},
}
local CONSUMABLE_BY_SPELL_ID={}
for kind,ids in pairs(CONSUMABLE_GROUPS) do
    for _,known in ipairs(ids) do CONSUMABLE_BY_SPELL_ID[known]=kind end
end
local CONSUMABLE_FIELDS={healthPotion="healthPotions",manaPotion="manaPotions",bandage="bandages",food="foodConsumed",drink="drinksConsumed"}
local function ConsumableKind(id,name,spell)
    if spell and CONSUMABLE_BY_SPELL_ID[spell] then return CONSUMABLE_BY_SPELL_ID[spell] end
    if not name then return end
    for kind,ids in pairs(CONSUMABLE_GROUPS) do
        for _,known in ipairs(ids) do if name==SpellName(known) then return kind end end
    end
end
local healthPotionIDs={}
local snapBagFree,snapBagUsed,snapGrayVal,snapGrayPend,snapReadyPotion=0,0,0,false,false
local function ApplyBagSnap(data)
    data.snap.bagFree=snapBagFree;data.snap.bagUsed=snapBagUsed
    data.snap.grayBagValue=snapGrayVal;data.snap.grayBagPending=snapGrayPend
end
local function ApplyReadyPotionSnap(data)
    data.snap.readyHealthPotion=snapReadyPotion
end
local function CheckHealthPotionReady()
    local ready=false
    if hasHealthPotion then
        local cdFn=APIs("C_Item","GetItemCooldown","GetItemCooldown")
        for id in pairs(healthPotionIDs) do
            local cooldown=PCS.CatalogCall(cdFn,id)
            if cooldown and Valid(cooldown[1]) and Valid(cooldown[2]) and PCS.Public(cooldown[3]) and (cooldown[3]==true or cooldown[3]==1) then
                PCS.CatalogEnable("potionReadiness")
                if cooldown[1]==0 or cooldown[1]+cooldown[2]<=At() then ready=true;break end
            end
        end
    end
    snapReadyPotion=ready
    PCS.CatalogEach(ApplyReadyPotionSnap)
end
local function Bags()
    local slotsAPI=APIs("C_Container","GetContainerNumSlots","GetContainerNumSlots")
    if type(slotsAPI)~="function" then return end
    bagsDirty=false
    local free,total,gray,readable=0,0,0,true
    local pending=false
    local anyHealthPotion=false
    for k in pairs(healthPotionIDs) do healthPotionIDs[k]=nil end
    local freeFn=APIs("C_Container","GetContainerNumFreeSlots","GetContainerNumFreeSlots")
    local spellFn=APIs("C_Item","GetItemSpell","GetItemSpell")
    for bag=0,4 do
        local slots=PCS.Read(slotsAPI,bag)
        if not Valid(slots) or slots>1000 then readable=false;break end
        total=total+slots
        local available=PCS.Read(freeFn,bag)
        if Valid(available) and available<=slots then free=free+available else readable=false end
        for slot=1,slots do
            local id,count=ContainerInfo(bag,slot)
            if id then
                local info=ItemInfo(id)
                if info and info.quality==0 then gray=gray+info.price*count elseif not info then pending=true end
                local cached=itemConsumableCache[id]
                if cached==nil then
                    local spellInfo=PCS.CatalogCall(spellFn,id)
                    if spellInfo and PCS.CatalogText(spellInfo[1]) and PCS.Number(spellInfo[2]) then
                        local kind=ConsumableKind(id,spellInfo[1],spellInfo[2])
                        cached=kind and {kind=kind,id=id,spell=spellInfo[2],name=spellInfo[1]} or false
                    else
                        cached=false
                    end
                    if itemConsumableCount>=1024 then itemConsumableCache={};itemConsumableCount=0 end
                    itemConsumableCache[id]=cached;itemConsumableCount=itemConsumableCount+1
                end
                if cached then
                    consumables[cached.spell]=cached
                    if cached.kind=="healthPotion" then healthPotionIDs[id]=true;anyHealthPotion=true end
                    PCS.CatalogEnable("consumables")
                end
            end
        end
    end
    hasHealthPotion=anyHealthPotion
    if readable then
        PCS.CatalogEnable("bags")
        snapBagFree,snapBagUsed,snapGrayVal,snapGrayPend=free,total-free,gray,pending
        PCS.CatalogEach(ApplyBagSnap)
    end
    CheckHealthPotionReady()
end
function PCS.CatalogConsumableCast(spell,name)
    local info=consumables[spell]
    local kind=info and info.kind or ConsumableKind(nil,name,spell)
    if not kind then return end
    PCS.CatalogEnable("consumables");PCS.CatalogAdd("consumablesUsed",1)
    local field=CONSUMABLE_FIELDS[kind]
    if field then PCS.CatalogAdd(field,1) end
end
local classSpells={
    openers={8676,703,1833},finishers={2098,5171,1943,408,8647},poisonApplications={2823,8679,3408,5761},
    foodConjured={587},waterConjured={5504},manaGems={5405,10052,10057,10058},evocations={12051},blinks={1953},
    executes={5308},shouts={6673,1160,5246,12323},shotsFired={75,3044,1978,19434,56641,2643,1510,3045},
    petRevives={982},lifeTaps={1454},healthstones={6262,6263,5720,5723,11732,11733},demonSummons={688,697,712,691,1122,18540},
    shieldCasts={17},wandAttacks={5019},healingCasts={2050,2061,2060,139,596,32546,635,19750,85673,5185,8936,774,740,331,8004,1064},
    sealChanges={21084,20154,20164,20165,20166,20375},judgments={20271},blessings={19740,19742,19746,19977,20911,1038,6940,1022,1044},layOnHands={633},
    weaponImbues={8017,8018,8024,8033,8232,51730},reincarnations={20608,21169},rebirths={20484}}
function PCS.CatalogClassApplicable(id)
    local required=PCS.catalogClassByField[id]
    if not required then return true end
    local info=PCS.CatalogCall(UnitClass,"player")
    if not info or not PCS.CatalogText(info[2]) then return false,"The character's class is not readable." end
    return info[2]==required,"This stat applies to "..required.." characters."
end
function PCS.CatalogClassCast(spell,name)
    PCS.CatalogEnable("classCasts")
    for field,ids in pairs(classSpells) do
        for _,known in ipairs(ids) do
            if spell==known or name==SpellName(known) then
                local applies=PCS.CatalogClassApplicable(field)
                if applies then PCS.CatalogAdd(field,1);if field=="finishers" and PCS.CatalogFinisher then PCS.CatalogFinisher() end end
                break
            end
        end
    end
end
function PCS.CatalogGatherCast(spell,name)
    for _,id in ipairs({2366,2575,8613}) do
        if spell==id or name==SpellName(id) then PCS.CatalogEnable("gathering");PCS.CatalogAdd("gatherActions",1);return end
    end
end
local function SkillScan()
    local countFn=C_SkillInfo and C_SkillInfo.GetNumSkillLines or GetNumSkillLines
    local count=PCS.Read(countFn);if not Valid(count) or count>1000 then return end
    PCS.CatalogEnable("skills")
    local seen={}
    for index=1,count do
        local name,rank,header
        if C_SkillInfo and type(C_SkillInfo.GetSkillLineInfo)=="function" then
            local info=PCS.Read(C_SkillInfo.GetSkillLineInfo,index)
            if PCS.CatalogPublicTable(info) then name,rank,header=info.name,info.rank,info.isHeader end
        else
            local info=PCS.CatalogCall(GetSkillLineInfo,index)
            if info then name,rank,header=info[1],info[4],info[2] end
        end
        if PCS.CatalogText(name) and PCS.Public(header) and header~=true and Valid(rank) then
            seen[name]=true
            local old=skills[name]
            if old and rank~=old then PCS.ArchiveEvent("skill",nil,name,old,rank) end
            if old and rank>old then
                local delta=rank-old;PCS.CatalogAdd("skillPoints",delta)
                PCS.CatalogEach(function(data) PCS.CatalogMap(data,"skills",name,"points",delta) end)
            end
            skills[name]=rank
        end
    end
    for key in pairs(skills) do if not seen[key] then skills[key]=nil end end
end
local function ReputationScan()
    local countFn=APIs("C_Reputation","GetNumFactions","GetNumFactions")
    local count=PCS.Read(countFn);if not Valid(count) or count>2000 then return end
    local any=false
    for index=1,count do
        local name,value,header
        if C_Reputation and type(C_Reputation.GetFactionDataByIndex)=="function" then
            local info=PCS.Read(C_Reputation.GetFactionDataByIndex,index)
            if PCS.CatalogPublicTable(info) then name,value,header=info.name,info.currentStanding,info.isHeader end
        else
            local info=PCS.CatalogCall(GetFactionInfo,index)
            if info then name,value,header=info[1],info[6],info[9] end
        end
        if PCS.CatalogText(name) and PCS.Number(value) and PCS.Public(header) and header~=true then
            any=true
            local old=reputations[name]
            if old and value~=old then PCS.ArchiveEvent("reputation",nil,name,old,value) end
            if old and value>old then
                PCS.CatalogAdd("reputationPoints",value-old)
                PCS.CatalogEach(function(data) PCS.CatalogMap(data,"reputation",name,"points",value-old) end)
            end
            reputations[name]=value
        end
    end
    if any then PCS.CatalogEnable("reputation") end
    local info=PCS.CatalogCall(GetWatchedFactionInfo)
    if info and PCS.CatalogText(info[1]) and PCS.Number(info[4]) and PCS.Number(info[5]) then
        PCS.CatalogEach(function(data) data.snap.watchedFaction=info[1];data.snap.reputationRemaining=math.max(0,info[4]-info[5]) end)
    elseif C_Reputation and type(C_Reputation.GetWatchedFactionData)=="function" then
        local watched=PCS.Read(C_Reputation.GetWatchedFactionData)
        if PCS.CatalogPublicTable(watched) and PCS.CatalogText(watched.name) and PCS.Number(watched.nextReactionThreshold) and PCS.Number(watched.currentStanding) then
            PCS.CatalogEach(function(data) data.snap.watchedFaction=watched.name;data.snap.reputationRemaining=math.max(0,watched.nextReactionThreshold-watched.currentStanding) end)
        end
    end
end
local function Hash(text)
    local hash=5381
    for i=1,#text do hash=(hash*33+text:byte(i))%4294967296 end
    return string.format("%08x",hash)
end
local function EquipmentScan()
    if type(GetInventoryItemLink)~="function" or PCS.Read(UnitAffectingCombat,"player")~=false then return end
    local links,talents={},{}
    for slot=1,19 do links[slot]=PCS.CatalogText(PCS.Read(GetInventoryItemLink,"player",slot)) or "Empty" end
    local tabs=PCS.Read(GetNumTalentTabs)
    if Valid(tabs) and tabs<=10 then
        for tab=1,tabs do
            local count=PCS.Read(GetNumTalents,tab)
            if Valid(count) and count<=100 then
                for index=1,count do
                    local info=PCS.CatalogCall(GetTalentInfo,tab,index)
                    if info and PCS.CatalogText(info[1]) and Valid(info[5]) and info[5]>0 then talents[#talents+1]=info[1]..": "..info[5] end
                end
            end
        end
    end
    local signature=Hash(table.concat(links,"|")..table.concat(talents,"|"))
    if signature==lastGear then return end
    lastGear=signature
    PCS.CatalogEnable("equipment")
    local key=PCS.FormatTimestamp(PCS.CurrentTimestamp()).." ["..signature.."]"
    PCS.ArchiveEvent("equipment",nil,key)
    PCS.CatalogEach(function(data)
        data.snap.gearKey=key
        data.maps.gear=data.maps.gear or {}
        data.maps.gear[key]=data.maps.gear[key] or {items=links,talents=talents,when=PCS.CurrentTimestamp(),changes=1,xp=0,kills=0,goldNet=0,online=0}
    end)
end
local worldPollDt,worldRested=0,nil
local function ApplyWorldRested(data) data.snap.restedRemaining=worldRested end
local function ApplyWorldDt(data)
    if data.snap.bagFree==0 then PCS.CatalogChange(data,"fullBagTime",worldPollDt) end
    if data.snap.gearKey then PCS.CatalogMap(data,"gear",data.snap.gearKey,"online",worldPollDt) end
end
function PCS.CatalogFlushSnapshots()
    Bags();SkillScan();ReputationScan();EquipmentScan()
    skillsDirty,repDirty,gearDirty=false,false,false
    if PCS.CatalogCraftTick then PCS.CatalogCraftTick() end
end
function PCS.CatalogPollWorld(at,dt)
    if PCS.CatalogCraftTick then PCS.CatalogCraftTick() end
    local wallet=PCS.Read(GetMoney)
    if Valid(wallet) then PCS.CatalogAdd("highestWallet",wallet,"max") end
    local rested=PCS.Read(GetXPExhaustion)
    if Valid(rested) then PCS.CatalogEnable("rested");worldRested=rested;PCS.CatalogEach(ApplyWorldRested) end
    if (bagsDirty and (not bagScan or at-bagScan>=0.5)) or not bagScan then
        bagScan=at;potionCheckAt=at;Bags()
    elseif hasHealthPotion and (not potionCheckAt or at-potionCheckAt>=2) then
        potionCheckAt=at;CheckHealthPotionReady()
    end
    if not worldScan or at-worldScan>=30 or skillsDirty or repDirty or gearDirty then
        local periodic=not worldScan or at-worldScan>=30
        if periodic then worldScan=at end
        if periodic or skillsDirty then skillsDirty=false;SkillScan() end
        if periodic or repDirty then repDirty=false;ReputationScan() end
        if periodic or gearDirty then gearDirty=false;EquipmentScan() end
    end
    if dt>0 then
        worldPollDt=dt
        PCS.CatalogEach(ApplyWorldDt)
    end
    local cls=WorldPlayerClass()
    if GetTotemInfo and (cls=="SHAMAN" or cls==nil) then
        for slot=1,4 do
            local info=PCS.CatalogCall(GetTotemInfo,slot)
            if info and PCS.Public(info[1]) and info[1]==true and PCS.CatalogText(info[2]) and PCS.Number(info[3]) then
                local token=info[2]..":"..info[3]
                hooks.totems=hooks.totems or {}
                if hooks.totems[slot]~=token then
                    hooks.totems[slot]=token;PCS.CatalogEnable("totems")
                    PCS.CatalogEach(function(data) PCS.CatalogMap(data,"totems",info[2],"casts",1) end)
                end
            elseif info and PCS.Public(info[1]) and info[1]==false and hooks.totems then hooks.totems[slot]=nil end
        end
    end
    local exists=PCS.Read(UnitExists,"pet")
    if type(exists)=="boolean" then
        PCS.CatalogEnable("pet")
        if lastPetExists==false and exists then PCS.CatalogAdd("petSummons",1) end
        local dead=exists and PCS.Read(UnitIsDeadOrGhost,"pet")
        if dead==true and lastPetDead==false then PCS.CatalogAdd("petDeaths",1) end
        lastPetExists,lastPetDead=exists,dead
    end
    if (cls=="WARLOCK" or cls==nil) and (not lastShardCheck or at-lastShardCheck>=1.0 or bagsDirty) then
        lastShardCheck=at
        local shards=PCS.Read(APIs("C_Item","GetItemCount","GetItemCount"),6265)
        if Valid(shards) then
            PCS.CatalogEnable("shards")
            if lastShards then
                if shards>lastShards then PCS.CatalogAdd("shardsGained",shards-lastShards)
                elseif shards<lastShards then PCS.CatalogAdd("shardsConsumed",lastShards-shards) end
            end
            lastShards=shards
        end
    end
    if (cls=="HUNTER" or cls=="ROGUE" or cls=="WARRIOR" or cls==nil) and (not lastAmmoCheck or at-lastAmmoCheck>=0.5) then
        lastAmmoCheck=at
        local ammo=PCS.Read(GetInventoryItemCount,"player",0)
        if Valid(ammo) then
            PCS.CatalogEnable("ammo")
            if lastAmmo and ammo<lastAmmo then PCS.CatalogAdd("ammoConsumed",lastAmmo-ammo) end
            lastAmmo=ammo
        end
    end
    local regen=PCS.regeneration and PCS.regeneration.manaPer5
    if dt>0 and regen and PCS.Public(regen.mode) and regen.mode=="suppressed" then PCS.CatalogEnable("regenState");PCS.CatalogAdd("reducedManaTime",dt) end
end
local function Hook(name,callback)
    if type(hooksecurefunc)=="function" and type(_G[name])=="function" then
        return pcall(hooksecurefunc,name,callback)
    end
end
function PCS.CatalogWorldEvent(event,a,...)
    if PCS.CatalogCraftEvent then PCS.CatalogCraftEvent(event,a,...) end
    if PCS.CatalogFinancialEvent then PCS.CatalogFinancialEvent(event) end
    local args={...}
    if event=="QUEST_TURNED_IN" then
        -- Each event is a completed turn-in. Repeatable quests may legitimately
        -- be submitted more than once in the same second.
        if PCS.Number(a) then PCS.CatalogAdd("questsCompleted",1) end
        if Valid(args[1]) then PCS.CatalogXPHint("xpQuests",args[1]) end
        if Valid(args[2]) then PCS.CatalogMoneyHint("moneyQuests",args[2],"earned") end
    elseif event=="CHAT_MSG_COMBAT_XP_GAIN" then
        for _,key in ipairs(killXPTemplates) do
            local numbers,values,arguments=MatchTemplate(a,key)
            if numbers and numbers[1] then
                local bonus=key:find("EXHAUSTION[12]") and values[3] and values[3]:match("^%+[%d%., ]+$") and PlainNumber(values[3])
                -- The plain "you gain XP" variant has no mob or group
                -- evidence and can accompany a quest reward.
                local mobName=not key:find("UNNAMED",1,true) and values[arguments[1]] or nil
                PCS.CatalogXPHint("xpKills",numbers[1],bonus or nil,mobName,key~="COMBATLOG_XPGAIN_FIRSTPERSON_UNNAMED")
                break
            end
        end
    elseif event=="UI_INFO_MESSAGE" then
        if PCS.CatalogText(args[1]) and PCS.CatalogText(ERR_TRADE_COMPLETE) and args[1]==ERR_TRADE_COMPLETE then
            if Valid(hooks.tradeIn) then PCS.CatalogMoneyHint("moneyTradeIn",hooks.tradeIn,"earned") end
            if Valid(hooks.tradeOut) then PCS.CatalogMoneyHint("moneyTradeOut",hooks.tradeOut,"lost") end
            hooks.tradeIn,hooks.tradeOut=nil,nil
        end
        DiscoverXP(args[1])
    elseif event=="CHAT_MSG_SYSTEM" then
        DiscoverXP(a)
    elseif event=="CHAT_MSG_LOOT" and PCS.CatalogText(a) then
        for _,key in ipairs({"LOOT_ITEM_SELF_MULTIPLE","LOOT_ITEM_SELF","LOOT_ITEM_PUSHED_SELF_MULTIPLE","LOOT_ITEM_PUSHED_SELF","LOOT_ITEM_CREATED_SELF_MULTIPLE","LOOT_ITEM_CREATED_SELF"}) do
            local numbers=MatchTemplate(a,key)
            if numbers then
                local item=tonumber(a:match("|Hitem:(%d+)"))
                if item then PCS.CatalogLoot(item,numbers[1] or 1,key:find("CREATED",1,true)~=nil) end
                break
            end
        end
    elseif event=="GET_ITEM_INFO_RECEIVED" or event=="ITEM_DATA_LOAD_RESULT" then
        if PCS.Number(a) then
            if itemInfoCache[a] then itemInfoCache[a]=nil;itemInfoCount=itemInfoCount-1 end
        else itemInfoCache={};itemInfoCount=0 end
        for i=#itemPending,1,-1 do
            local entry=itemPending[i]
            if PCS.Number(a) and entry.id==a and ItemMetadata(entry) then PCS.CatalogAdd("pendingItemInfo",-1,nil,entry.context);table.remove(itemPending,i) end
        end
    elseif event=="BAG_UPDATE_DELAYED" then bagsDirty=true
    elseif event=="SKILL_LINES_CHANGED" or event=="CHAT_MSG_SKILL" then skillsDirty=false;SkillScan()
    elseif event=="UPDATE_FACTION" then repDirty=false;ReputationScan()
    elseif event=="PLAYER_EQUIPMENT_CHANGED" or event=="PLAYER_TALENT_UPDATE" or event=="CHARACTER_POINTS_CHANGED" then gearDirty=false;EquipmentScan()
    elseif event=="LOOT_OPENED" then
        fishingLoot=PCS.Read(IsFishingLoot)==true;fishingCounted=false
        if type(IsFishingLoot)=="function" then PCS.CatalogEnable("fishing") end
        local lootMoney=0
        local count=PCS.Read(GetNumLootItems)
        if Valid(count) and count<100 then
            for slot=1,count do
                local isMoney=false -- Quantity is not assumed to be copper; actual loot chat identifies money.
                local info=PCS.CatalogCall(GetLootSlotInfo,slot)
                if isMoney==true and info and Valid(info[3]) then lootMoney=lootMoney+info[3] end
            end
        end
        hooks.lootMoney=lootMoney
        if type(GetNumLootItems)=="function" and type(GetLootSlotInfo)=="function" and type(LootSlotIsCoin)=="function" then PCS.CatalogEnable("moneyLoot") end
    elseif event=="CHAT_MSG_MONEY" then
        if PCS.CatalogLootMoney then PCS.CatalogLootMoney(a) end
    elseif event=="LOOT_CLOSED" then fishingLoot=false;hooks.lootMoney=nil
    elseif event=="UI_ERROR_MESSAGE" then
        if PCS.CatalogText(args[1]) and PCS.CatalogText(ERR_INV_FULL) and args[1]==ERR_INV_FULL then PCS.CatalogAdd("lootFailed",1) end
    elseif event=="TRADE_MONEY_CHANGED" or event=="PLAYER_TRADE_MONEY" or event=="TRADE_ACCEPT_UPDATE" then
        hooks.tradeOut=PCS.Read(GetPlayerTradeMoney);hooks.tradeIn=PCS.Read(GetTargetTradeMoney)
    end
end
function PCS.InitializeCatalogWorld(frame)
    for _,event in ipairs({"QUEST_TURNED_IN","CHAT_MSG_COMBAT_XP_GAIN","CHAT_MSG_SYSTEM","UI_INFO_MESSAGE","CHAT_MSG_LOOT","CHAT_MSG_MONEY","GET_ITEM_INFO_RECEIVED","ITEM_DATA_LOAD_RESULT",
        "BAG_UPDATE_DELAYED","SKILL_LINES_CHANGED","CHAT_MSG_SKILL","UPDATE_FACTION","PLAYER_EQUIPMENT_CHANGED","PLAYER_TALENT_UPDATE","CHARACTER_POINTS_CHANGED",
        "LOOT_OPENED","LOOT_CLOSED","UI_ERROR_MESSAGE","MERCHANT_SHOW","MERCHANT_UPDATE","TRADE_MONEY_CHANGED","PLAYER_TRADE_MONEY","TRADE_ACCEPT_UPDATE"}) do
        local ok=pcall(frame.RegisterEvent,frame,event)
        if ok then
            if event=="QUEST_TURNED_IN" then PCS.CatalogEnable("quest")
            elseif event=="CHAT_MSG_LOOT" then PCS.CatalogEnable("loot")
            elseif event=="UI_ERROR_MESSAGE" then PCS.CatalogEnable("inventoryErrors")
            elseif event=="TRADE_MONEY_CHANGED" or event=="PLAYER_TRADE_MONEY" or event=="TRADE_ACCEPT_UPDATE" then PCS.CatalogEnable("tradeSources") end
        end
    end
    if type(APIs("C_MerchantFrame","GetItemInfo","GetMerchantItemInfo"))=="function" and
        Hook("BuyMerchantItem",function(index,count)
            if not PCS.Number(index) or not PCS.Public(count) then return end
            local price,stack
            local info=PCS.Read(C_MerchantFrame and C_MerchantFrame.GetItemInfo,index)
            if PCS.CatalogPublicTable(info) then
                price,stack=info.price,info.stackCount
            else
                local legacy=PCS.CatalogCall(GetMerchantItemInfo,index)
                if legacy then price,stack=legacy[3],legacy[4] end
            end
            if Valid(price) and Valid(stack) and stack>0 and (count==nil or Valid(count)) then
                PCS.CatalogMoneyHint("moneyVendorPurchases",price*(count or stack)/stack,"lost")
            end
        end) then PCS.CatalogEnable("moneyVendorPurchases") end
    if Hook("TakeTaxiNode",function(index)
        local price=PCS.Read(TaxiNodeCost,index);if Valid(price) then PCS.CatalogMoneyHint("moneyFlights",price,"lost") end
    end) then PCS.CatalogEnable("moneyFlights") end
    if Hook("BuyTrainerService",function(index)
        local price=PCS.Read(GetTrainerServiceCost,index);if Valid(price) then PCS.CatalogMoneyHint("moneyTraining",price,"lost") end
    end) then PCS.CatalogEnable("moneyTraining") end
    itemPending=PCS.CatalogPublicTable(PCS.db.catalogPendingItems) and PCS.db.catalogPendingItems or {}
    PCS.db.catalogPendingItems=itemPending
    if type(APIs("C_Item","GetItemInfo","GetItemInfo"))=="function" then PCS.CatalogEnable("itemInfo") end
    if C_UnitAuras and type(C_UnitAuras.GetAuraDataByIndex)=="function" then PCS.CatalogEnable("auras") end
    if PCS.InitializeCatalogFinance then PCS.InitializeCatalogFinance(frame) end
    if PCS.InitializeCatalogCraft then PCS.InitializeCatalogCraft(frame) end
    Bags();SkillScan();ReputationScan();EquipmentScan()
end
