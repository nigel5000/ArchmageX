local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("LevelTracker") or _AMX
local recentDiscoveries,templateCache={},{}
local killXPTemplates={"COMBATLOG_XPGAIN_FIRSTPERSON","COMBATLOG_XPGAIN_FIRSTPERSON_GROUP","COMBATLOG_XPGAIN_FIRSTPERSON_RAID",
    "COMBATLOG_XPGAIN_FIRSTPERSON_UNNAMED","COMBATLOG_XPGAIN_FIRSTPERSON_UNNAMED_GROUP","COMBATLOG_XPGAIN_FIRSTPERSON_UNNAMED_RAID"}
for _,n in ipairs({1,2,4,5}) do
    local key="COMBATLOG_XPGAIN_EXHAUSTION"..n
    for _,suffix in ipairs({"","_GROUP","_RAID"}) do killXPTemplates[#killXPTemplates+1]=key..suffix end
end
local function At() return PCS.Read(GetTime) or 0 end
local function Valid(value) return PCS.Number(value) and value>=0 end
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

function PCS.LevelXPSource(event,a,...)
    if event=="QUEST_TURNED_IN" then
        PCS.LevelXPHint("xpQuests",...)
    elseif event=="CHAT_MSG_COMBAT_XP_GAIN" then
        for _,key in ipairs(killXPTemplates) do
            local numbers,values,arguments=MatchTemplate(a,key)
            if numbers and numbers[1] then
                local mob=not key:find("UNNAMED",1,true) and values[arguments[1]] or nil
                if key~="COMBATLOG_XPGAIN_FIRSTPERSON_UNNAMED" then PCS.LevelXPHint("xpKills",numbers[1],mob) end
                if mob and numbers[1]>0 then PCS.RecordMilestoneXP(mob) end
                break
            end
        end
    else
        if event=="UI_INFO_MESSAGE" then a=... end
        local numbers=MatchTemplate(a,"ERR_ZONE_EXPLORED_XP")
        if not numbers or not numbers[1] then return end
        local now=At()
        for text,stamp in pairs(recentDiscoveries) do if now-stamp>1.2 then recentDiscoveries[text]=nil end end
        if recentDiscoveries[a] then return end
        recentDiscoveries[a]=now
        PCS.LevelXPHint("xpExploration",numbers[1])
    end
end

-- Skill messages and skill-line changes can describe the same gain in either
-- order. Seed readable ranks from the client and retain this cache only in RAM.
local kinds=PCS.levelMilestoneKind
local skillKinds,ranks,rankChat,skillIcons={},{},{},{}
for _,kind in pairs(PCS.tradeSkillKinds) do
    skillKinds[PCS.levelMilestoneTypes[kind].label:lower()]=kind
end
local weapons={[43]="Swords",[44]="Axes",[45]="Bows",[46]="Guns",[54]="Maces",[55]="Two-Handed Swords",
    [118]="Dual Wield",[136]="Staves",[160]="Two-Handed Maces",[162]="Unarmed",[172]="Two-Handed Axes",
    [173]="Daggers",[176]="Thrown",[226]="Crossbows",[228]="Wands",[229]="Polearms",[473]="Fist Weapons"}
for _,name in pairs(weapons) do skillKinds[name:lower()]=kinds.weaponSkill end
for _,name in ipairs({"Comprehension","Mage Comprehension","Lockpicking","Poisons","Beast Training","Feral Combat"}) do
    skillKinds[name:lower()]=kinds.classSkill
end
local skillSpells={comprehension=435563,["mage comprehension"]=435563,lockpicking=1804,unarmed=203,
    swords=201,axes=196,bows=264,guns=266,maces=198,daggers=1180,staves=227,["two-handed swords"]=202,
    ["two-handed axes"]=197,["two-handed maces"]=199,wands=5009,crossbows=5011,polearms=200,thrown=2567}

local function Text(value) return PCS.CatalogText(value) end
local function Info(value) return PCS.Public(value) and type(value)=="table" and value end
local function Positive(value) return PCS.Number(value) and value>0 and value==math.floor(value) and value end
local function SkillKind(name)
    return Text(name) and skillKinds[name:lower()]
end

local function SkillEvent(kind,tag,id,icon,title,stamp,quantity)
    if not kind or not stamp then return end
    local clean=PCS.LevelMilestoneName(title)
    if not clean then return end
    local payload=string.format("%s:%d:%d:%d:%s",tag,id or 0,Positive(icon) or 0,quantity or 1,clean)
    if #payload<=160 then PCS.RecordLevelMilestone(kind,payload,stamp) end
end

local function Rank(name,rank,kind,icon,capture,chat)
    if not kind or not Text(name) or not Positive(rank) then return end
    local key=name:lower()
    local previous=ranks[key]
    skillKinds[key]=kind
    if Positive(icon) then skillIcons[key]=icon end
    if capture==false then return end -- Discover localized names without consuming a pending gain.
    if chat then
        rankChat[key]=At()
        if previous and rank<=previous then return end
    elseif previous and rank<previous and rankChat[key] and At()-rankChat[key]<3 then return end
    ranks[key]=rank
    if capture and (previous and rank>previous or not previous and chat) then
        local texture=skillIcons[key]
        if not texture and skillSpells[key] then texture=PCS.Read(C_Spell and C_Spell.GetSpellTexture or GetSpellTexture,skillSpells[key]) end
        SkillEvent(kind,"rank",rank,texture,name.." "..rank,capture())
    end
end

local function ScanSkills(capture)
    local api=C_SkillInfo or {}
    local total=PCS.Read(api.GetNumSkillLines or GetNumSkillLines)
    local class=Text(PCS.Read(UnitClass,"player"))
    local header
    local seen={}
    local function Observe(name,rank,kind,icon)
        if Text(name) and kind and Positive(rank) and not seen[name] then
            seen[name]=true
            Rank(name,rank,kind,icon,capture)
        end
    end
    for i=1,Positive(total) and math.min(total,512) or 0 do
        local data=PCS.CatalogCall(api.GetSkillLineInfo or GetSkillLineInfo,i)
        local row=data and Info(data[1])
        local name,isHeader,rank,line,icon
        if row then
            name=Text(row.skillName) or Text(row.name)
            isHeader=row.isHeader;rank=Positive(row.skillRank) or Positive(row.rank)
            line=Positive(row.skillLineID) or Positive(row.skillID);icon=row.iconID
        elseif data then name,isHeader,rank=Text(data[1]),data[2],data[4] end
        if PCS.Public(isHeader) then
            if isHeader then header=name
            elseif name then
                local kind=PCS.tradeSkillKinds[line] or (weapons[line] and kinds.weaponSkill) or SkillKind(name)
                if not kind and header and (header=="Class Skills" or header==_G.CLASS_SKILLS or header==class) then kind=kinds.classSkill end
                if not kind and header and (header=="Weapon Skills" or header==_G.WEAPON_SKILLS) then kind=kinds.weaponSkill end
                Observe(name,rank,kind,icon)
            end
        end
    end
    -- Forever can keep weapon lines collapsed in the Skills panel.
    if api.GetSkillLineInfoByID then
        for id in pairs(weapons) do
            local row=Info(PCS.Read(api.GetSkillLineInfoByID,id))
            if row then Observe(Text(row.skillName) or Text(row.name),Positive(row.skillRank) or Positive(row.rank),kinds.weaponSkill,row.iconID) end
        end
    end
    local profs=PCS.CatalogCall(GetProfessions)
    for i=1,profs and profs.n or 0 do
        if Positive(profs[i]) then
            local p=PCS.CatalogCall(GetProfessionInfo,profs[i])
            if p then Observe(p[1],p[3],PCS.tradeSkillKinds[Positive(p[7])] or SkillKind(p[1]),p[2]) end
        end
    end
end

local scanPending
function PCS.ScheduleSkillScan() scanPending=true end
function PCS.PollSkillScan(capture)
    if scanPending then scanPending=nil;ScanSkills(capture) end
end

local gatherSpells={[2575]=kinds.mining,[2576]=kinds.mining,[3564]=kinds.mining,[10248]=kinds.mining,
    [2366]=kinds.herbalism,[2368]=kinds.herbalism,[3570]=kinds.herbalism,[11993]=kinds.herbalism,
    [8613]=kinds.skinning,[8617]=kinds.skinning,[8618]=kinds.skinning,[10768]=kinds.skinning,[13262]=kinds.enchanting}
local gatherNames={mining=kinds.mining,skinning=kinds.skinning,["herb gathering"]=kinds.herbalism,
    herbalism=kinds.herbalism,disenchant=kinds.enchanting}
local gather,loot,craft
local Output
local receipts,nativeResults={},{}
local trainerOpen,trainerClosedAt,trainerTradeskill=false,nil,false
local trainerName,trainerCatalog=nil,{}
local trainerSuppressUntil=0
local pendingTrainerBuys,recentTrained,pendingSpellEnrich={},{},{}
local trainerHooked=false

function PCS.SuppressClassTrainer(seconds)
    local untilAt=At()+(PCS.Number(seconds) and seconds or 3)
    if untilAt>trainerSuppressUntil then trainerSuppressUntil=untilAt end
end

function PCS.ResetTradeContext(seed)
    gather,loot,craft,scanPending=nil,nil,nil,nil
    receipts,nativeResults={},{}
    trainerOpen,trainerClosedAt,trainerTradeskill=false,nil,false
    trainerName,trainerCatalog=nil,{}
    pendingTrainerBuys,recentTrained,pendingSpellEnrich={},{},{}
    if seed then
        if PCS.InvalidateSpellBookCache then PCS.InvalidateSpellBookCache() end
        PCS.SuppressClassTrainer(2.5)
        ranks,rankChat={},{};ScanSkills(nil)
        for id,kind in pairs(gatherSpells) do
            local name=Text(PCS.Read(C_Spell and C_Spell.GetSpellName or GetSpellInfo,id))
            if name then gatherNames[name:lower()]=kind end
        end
    end
end

local function ItemID(link)
    return Text(link) and tonumber(link:match("item:(%d+)"))
end
local function SpellName(spell)
    return Text(PCS.Read(C_Spell and C_Spell.GetSpellName or GetSpellInfo,spell))
end

local function SelectedOutput(spell,item,selection,itemLink,recipeLink,recipeInfo,skillLine)
    local index=Positive(PCS.Read(selection))
    if not index then return end
    local output=ItemID(PCS.Read(itemLink,index))
    local link=Text(PCS.Read(recipeLink,index))
    local selected=link and tonumber(link:match("enchant:(%d+)") or link:match("spell:(%d+)"))
    local name=Text(PCS.Read(recipeInfo,index))
    if (item and output==item) or (spell and (selected==spell or not selected and name and name==SpellName(spell))) then
        return SkillKind(PCS.Read(skillLine)),output
    end
end

local function SelectedRecipe(spell,item)
    local kind,output=SelectedOutput(spell,item,GetTradeSkillSelectionIndex,GetTradeSkillItemLink,GetTradeSkillRecipeLink,GetTradeSkillInfo,GetTradeSkillLine)
    if kind then return kind,output end
    return SelectedOutput(spell,item,GetCraftSelectionIndex,GetCraftItemLink,GetCraftRecipeLink,GetCraftInfo,GetCraftDisplaySkillLine)
end

local function Recipe(spell)
    local api=C_TradeSkillUI or {}
    local info=Info(PCS.Read(api.GetProfessionInfoByRecipeID,spell))
    local recipe=Info(PCS.Read(api.GetRecipeInfo,spell))
    if not info and recipe and Positive(recipe.recipeID)==spell then info=Info(PCS.Read(api.GetBaseProfessionInfo)) end
    local kind=info and (PCS.tradeSkillKinds[Positive(info.parentProfessionID)] or PCS.tradeSkillKinds[Positive(info.professionID)]
        or SkillKind(info.professionName) or SkillKind(info.parentProfessionName))
    if kind then
        local schematic=Info(PCS.Read(api.GetRecipeSchematic,spell,false))
        local output=schematic and Positive(schematic.outputItemID) or ItemID(PCS.Read(api.GetRecipeItemLink,spell))
        if not output then
            local item=Info(PCS.Read(api.GetRecipeOutputItemData,spell))
            output=item and Positive(item.itemID)
        end
        return kind,output
    end
    -- The classic recipe pane exposes the selected recipe and output links.
    return SelectedRecipe(spell,nil)
end

local function ConfirmGather(capture)
    if not loot or loot.confirmed then return end
    local stamp=capture()
    if not stamp then return end
    loot.confirmed=true
    SkillEvent(loot.kind,"gather",0,nil,PCS.levelMilestoneTypes[loot.kind].label,stamp)
    for _,entry in ipairs(loot.waiting) do Output(loot.kind,entry[1],entry[2],entry[3],"Gathered",stamp,loot.icons[entry[1]]) end
    loot.waiting=nil
end

function PCS.TradeCast(event,cast,spell,capture)
    if not Positive(spell) then return end
    if event=="UNIT_SPELLCAST_FAILED" or event=="UNIT_SPELLCAST_FAILED_QUIET" or event=="UNIT_SPELLCAST_INTERRUPTED" then
        if gather and gather.spell==spell and (not gather.cast or not Text(cast) or gather.cast==cast) then
            if loot and loot.gather==gather and not loot.confirmed then loot=nil end
            gather=nil
        end
        if craft and craft.spell==spell then craft=nil end
        return
    end
    if event~="UNIT_SPELLCAST_START" and event~="UNIT_SPELLCAST_SUCCEEDED" then return end
    local start=event=="UNIT_SPELLCAST_START"
    if not start and gather and gather.spell==spell and (not gather.cast or not Text(cast) or gather.cast==cast) then
        gather.at,gather.success=At(),true
        if loot and loot.gather==gather then ConfirmGather(capture);gather=nil end
        return
    end
    if not start and craft and craft.spell==spell and not craft.success then craft.success=true;craft.at=At();return end
    gather,craft=nil,nil
    local name=SpellName(spell)
    local kind=gatherSpells[spell] or (name and gatherNames[name:lower()])
    if kind then
        if not start and loot and not loot.closed and loot.kind==kind then return end
        gather={kind=kind,spell=spell,cast=Text(cast),at=At(),success=not start};return
    end
    -- Crafting has a cast time. Avoid recipe lookups on every instant combat spell.
    if start or Positive(PCS.Read(GetTradeSkillSelectionIndex)) or Positive(PCS.Read(GetCraftSelectionIndex))
        or PCS.Read(C_TradeSkillUI and C_TradeSkillUI.IsTradeSkillReady)==true then
        local output
        kind,output=Recipe(spell)
        if kind then craft={kind=kind,spell=spell,output=output,at=At(),success=not start} end
    end
end

local function OpenLoot(capture)
    if loot and not loot.closed then return end
    loot=nil
    local fishing=PCS.Read(IsFishingLoot)==true
    local kind=fishing and kinds.fishing or gather and At()-gather.at<=8 and gather.kind
    if not kind then return end
    loot={kind=kind,gather=gather,items={},icons={},waiting={}}
    if fishing or gather.success then ConfirmGather(capture);gather=nil end
end

local function LootSlots()
    local n=Positive(PCS.Read(GetNumLootItems))
    if not loot or not n then return end
    local items={}
    for slot=1,math.min(n,100) do
        local id=ItemID(PCS.Read(GetLootSlotLink,slot))
        local info=id and PCS.CatalogCall(GetLootSlotInfo,slot)
        if info and Positive(info[3]) then
            items[id]=(items[id] or 0)+info[3]
            loot.icons[id]=Positive(info[1]) or loot.icons[id]
        end
    end
    for id,qty in pairs(items) do
        if loot.items[id]==nil then loot.items[id]=qty end
    end
end

Output=function(kind,id,quantity,label,verb,stamp,icon)
    local api=C_Item or {}
    local name=Text(label) or Text(PCS.Read(api.GetItemNameByID or GetItemInfo,id)) or ("Item "..id)
    SkillEvent(kind,verb=="Created" and "craft" or "loot",id,icon or PCS.TradeItemTexture(id),
        verb.." "..name..(quantity>1 and (" ×"..quantity) or ""),stamp,quantity)
end

local function Created(id,quantity,label,source,capture)
    local now=At()
    local kind=craft and now-craft.at<=10 and (not craft.output or craft.output==id) and craft.kind
    kind=kind or SelectedRecipe(nil,id)
    -- The second notification may arrive after the next cast starts. Match
    -- quantities across channels; repeated crafts on one channel all count.
    local remaining=quantity
    local i=1
    while i<=#receipts do
        local r=receipts[i]
        if now-r.at>5 then table.remove(receipts,i)
        elseif remaining>0 and r.id==id and r.source~=source and (not kind or r.kind==kind) then
            local paired=math.min(remaining,r.quantity)
            r.quantity,remaining=r.quantity-paired,remaining-paired
            if r.quantity==0 then table.remove(receipts,i) else i=i+1 end
        else i=i+1 end
    end
    if remaining==0 or not kind then return end
    local stamp=capture()
    if not stamp then return end
    Output(kind,id,remaining,label,"Created",stamp)
    receipts[#receipts+1]={at=now,id=id,source=source,kind=kind,quantity=remaining}
end

function PCS.TradeEvent(event,value,capture)
    if event=="SKILL_LINES_CHANGED" then PCS.ScheduleSkillScan()
    elseif event=="CHAT_MSG_SKILL" then
        local nums,values,args=MatchTemplate(value,"ERR_SKILL_UP_SI")
        if nums then
            local name=values[args[1]]
            if name and not SkillKind(name) then
                ScanSkills(false)
            end
            Rank(name,nums[1],SkillKind(name),nil,capture,true)
        end
    elseif event=="LOOT_READY" or event=="LOOT_OPENED" then OpenLoot(capture);LootSlots()
    elseif event=="LOOT_CLOSED" then
        if loot then loot.closed=At() end
        if not loot or loot.confirmed then gather=nil end
    elseif event=="TRADE_SKILL_ITEM_CRAFTED_RESULT" and Info(value) then
        if Positive(value.itemID) and Positive(value.quantity) then
            local recipe=Positive(value.recipeID) or Positive(value.recipeSpellID)
            if recipe and (not craft or craft.spell~=recipe or At()-craft.at>10) then
                local kind,output=Recipe(recipe)
                craft=kind and {spell=recipe,kind=kind,output=output,at=At(),success=true} or nil
            end
            local guid=Text(value.itemGUID)
            if guid then
                local now=At()
                for key,t in pairs(nativeResults) do if now-t>5 then nativeResults[key]=nil end end
                local token=guid..":"..value.itemID..":"..value.quantity..":"..(Positive(value.operationID) or 0)
                    ..(PCS.Public(value.bonusCraft) and value.bonusCraft==true and ":bonus" or "")
                if nativeResults[token] then return end
                nativeResults[token]=now
            end
            Created(value.itemID,value.quantity,nil,"native",capture)
        end
    elseif event=="CHAT_MSG_LOOT" and Text(value) then
        local id=ItemID(value)
        if not id then return end
        local name=value:match("|h%[([^%]]+)%]|h")
        for _,key in ipairs({"LOOT_ITEM_CREATED_SELF_MULTIPLE","LOOT_ITEM_CREATED_SELF","LOOT_ITEM_SELF_MULTIPLE","LOOT_ITEM_SELF",
            "LOOT_ITEM_PUSHED_SELF_MULTIPLE","LOOT_ITEM_PUSHED_SELF"}) do
            local nums=MatchTemplate(value,key)
            if nums then
                local quantity=Positive(nums[1]) or 1
                if key:find("CREATED",1,true) then Created(id,quantity,name,"chat",capture)
                elseif loot and (not loot.closed or At()-loot.closed<=2) and (loot.items[id] or 0)>=quantity then
                    loot.items[id]=loot.items[id]-quantity
                    if loot.confirmed then Output(loot.kind,id,quantity,name,"Gathered",capture(),loot.icons[id])
                    else loot.waiting[#loot.waiting+1]={id,quantity,name} end
                end
                return
            end
        end
    end
end

local function IsTradeSkillKind(kind)
    return kind~=nil and kind~=kinds.weaponSkill and kind~=kinds.classSkill
end

local function SplitRankName(text)
    if not Text(text) then return nil,nil end
    local base,paren=text:match("^(.-)%s*%(([^%(%)]+)%)$")
    if base and base~="" and paren and paren~="" then return base,paren end
    return text,nil
end

local function PruneTrainerQueues(now)
    local i=1
    while i<=#pendingTrainerBuys do
        if now-pendingTrainerBuys[i].at>4 then table.remove(pendingTrainerBuys,i) else i=i+1 end
    end
    i=1
    while i<=#recentTrained do
        if now-recentTrained[i].at>2.5 then table.remove(recentTrained,i) else i=i+1 end
    end
    i=1
    while i<=#pendingSpellEnrich do
        if now-pendingSpellEnrich[i].at>15 then table.remove(pendingSpellEnrich,i) else i=i+1 end
    end
end

local function ValidIcon(v)
    if PCS.ValidSpellTexture then return PCS.ValidSpellTexture(v) end
    return Positive(v)
end

local function ReadTrainerServiceEntry(index)
    local info=PCS.CatalogCall(GetTrainerServiceInfo,index)
    if not info then return nil end
    local serviceType=Text(info[3])
    if serviceType=="header" then return nil end
    local baseName,embeddedSub=SplitRankName(info[1])
    if not baseName then return nil end
    local subtext=Text(info[2]) or embeddedSub
    local cost=Positive(PCS.Read(GetTrainerServiceCost,index)) or 0
    local icon=ValidIcon(PCS.Read(GetTrainerServiceIcon,index))
    local link=type(GetTrainerServiceItemLink)=="function" and Text(PCS.Read(GetTrainerServiceItemLink,index)) or nil
    local linkSpellID=link and tonumber(link:match("Hspell:(%d+)")) or nil
    local skillLine=type(GetTrainerServiceSkillLine)=="function" and Text(PCS.Read(GetTrainerServiceSkillLine,index)) or nil
    local ts=trainerTradeskill or (PCS.Read(IsTradeskillTrainer)==true)
    if not ts and skillLine and IsTradeSkillKind(SkillKind(skillLine)) then ts=true end
    return {
        name=baseName,subtext=subtext,cost=cost,icon=icon,spellID=Positive(linkSpellID),
        skillLine=skillLine,tradeskill=ts,
    }
end

local function ScanTrainerCatalog()
    trainerName=Text(PCS.Read(UnitName,"npc")) or trainerName
    trainerTradeskill=(PCS.Read(IsTradeskillTrainer)==true)
    if type(GetNumTrainerServices)~="function" then return end
    local count=Positive(PCS.Read(GetNumTrainerServices))
    if not count then return end
    for i=1,math.min(count,256) do
        local entry=ReadTrainerServiceEntry(i)
        if entry and entry.name then
            local nk=entry.name:lower()
            if entry.subtext then
                trainerCatalog[nk.."\0"..entry.subtext:lower()]=entry
            end
            if not trainerCatalog[nk] or (entry.icon and not trainerCatalog[nk].icon) then
                trainerCatalog[nk]=entry
            end
        end
    end
end

function PCS.InitializeClassTrainerHook()
    if trainerHooked then return end
    trainerHooked=true
    if type(hooksecurefunc)~="function" or type(BuyTrainerService)~="function" then return end
    hooksecurefunc("BuyTrainerService",function(index)
        local idx=Positive(index) or (type(GetTrainerSelectionIndex)=="function" and Positive(PCS.Read(GetTrainerSelectionIndex)) or nil)
        if not idx then return end
        local now=At()
        if now<trainerSuppressUntil then return end
        trainerName=Text(PCS.Read(UnitName,"npc")) or trainerName
        local entry=ReadTrainerServiceEntry(idx)
        if not entry then return end
        entry.at=now
        PruneTrainerQueues(now)
        pendingTrainerBuys[#pendingTrainerBuys+1]=entry
    end)
end

local function ResolveTrainedSpellMeta(spellID,rawName,buy,catEntry)
    local rawBase,rawSub=SplitRankName(rawName)
    local sid=Positive(spellID) or (buy and Positive(buy.spellID)) or (catEntry and Positive(catEntry.spellID))
    local name,icon,subtext
    if sid then
        local info=C_Spell and type(C_Spell.GetSpellInfo)=="function" and Info(PCS.Read(C_Spell.GetSpellInfo,sid))
        if info then
            name=Text(info.name)
            icon=ValidIcon(info.iconID) or ValidIcon(info.originalIconID)
        elseif type(GetSpellInfo)=="function" then
            local legacy=PCS.CatalogCall(GetSpellInfo,sid)
            if legacy then
                name=Text(legacy[1])
                icon=ValidIcon(legacy[3])
            end
        end
        subtext=Text(PCS.Read(C_Spell and C_Spell.GetSpellSubtext or GetSpellSubtext,sid))
    end
    if not sid and rawBase and C_Spell and type(C_Spell.GetSpellInfo)=="function" then
        local info=Info(PCS.Read(C_Spell.GetSpellInfo,rawBase))
        if info then
            sid=Positive(info.spellID)
            name=name or Text(info.name)
            icon=icon or ValidIcon(info.iconID) or ValidIcon(info.originalIconID)
            if sid and not subtext then subtext=Text(PCS.Read(C_Spell.GetSpellSubtext or GetSpellSubtext,sid)) end
        end
    end
    local baseName=name or rawBase or (buy and Text(buy.name)) or (catEntry and Text(catEntry.name))
    local strippedBase,embeddedSub=SplitRankName(baseName)
    if strippedBase then baseName=strippedBase end
    subtext=subtext or embeddedSub or rawSub or (buy and Text(buy.subtext)) or (catEntry and Text(catEntry.subtext))
    local sb=PCS.LookupSpellBookSpell and PCS.LookupSpellBookSpell(baseName,subtext,sid) or nil
    if sb then
        if not sid and Positive(sb.id) then sid=sb.id end
        if not subtext and Text(sb.subtext) then subtext=sb.subtext end
        if not icon and ValidIcon(sb.icon) then icon=sb.icon end
    end
    if not icon and sid then
        icon=ValidIcon(PCS.Read(C_Spell and C_Spell.GetSpellTexture or GetSpellTexture,sid))
    end
    if not icon and buy and ValidIcon(buy.icon) then icon=buy.icon end
    if not icon and catEntry and ValidIcon(catEntry.icon) then icon=catEntry.icon end
    if not icon and baseName then
        icon=ValidIcon(PCS.Read(C_Spell and C_Spell.GetSpellTexture or GetSpellTexture,baseName))
        if not icon and C_Spell and type(C_Spell.GetSpellInfo)=="function" then
            local info=Info(PCS.Read(C_Spell.GetSpellInfo,baseName))
            if info then icon=ValidIcon(info.iconID) or ValidIcon(info.originalIconID) end
        elseif not icon and type(GetSpellInfo)=="function" then
            local legacy=PCS.CatalogCall(GetSpellInfo,baseName)
            if legacy then icon=ValidIcon(legacy[3]) end
        end
    end
    if sid and (not icon or not subtext) and C_Spell and type(C_Spell.RequestLoadSpellData)=="function" then
        pcall(C_Spell.RequestLoadSpellData,sid)
    end
    local displayName=baseName
    if baseName and Text(subtext) then displayName=baseName.." ("..subtext..")" end
    return sid or 0,icon,baseName,subtext,displayName
end

local function FindPendingBuyIndex(now,baseName)
    local target=Text(baseName) and baseName:lower() or nil
    if target then
        for i,b in ipairs(pendingTrainerBuys) do
            if b.name and b.name:lower()==target then return i end
        end
    end
    if trainerOpen or (trainerClosedAt and now-trainerClosedAt<=2.5) then
        for i,b in ipairs(pendingTrainerBuys) do
            if now-b.at<=3.0 then return i end
        end
    end
end

local function FindCatalogEntry(baseName,subtext)
    if not Text(baseName) then return nil end
    local nk=baseName:lower()
    if Text(subtext) then
        local exact=trainerCatalog[nk.."\0"..subtext:lower()]
        if exact then return exact end
    end
    return trainerCatalog[nk]
end

local function FormatTrainerPayload(sid,icon,cost,displayName)
    local clean=PCS.LevelMilestoneName(displayName) or ""
    local iconToken="0"
    if Positive(icon) then
        iconToken=tostring(icon)
    elseif ValidIcon(icon) and type(icon)=="string" then
        iconToken=icon:gsub("[:|%c]","")
        if iconToken=="" then iconToken="0" end
    end
    local prefix=string.format("spell:%d:%s:%d:",sid or 0,iconToken,cost or 0)
    local maxLen=160-#prefix
    if #clean>maxLen then clean=clean:sub(1,math.max(0,maxLen)) end
    return prefix..clean
end

local function RecordTrainedSpell(channel,spellID,rawName,capture)
    local now=At()
    if now<trainerSuppressUntil then return end
    PruneTrainerQueues(now)
    local atTrainer=trainerOpen or (trainerClosedAt and now-trainerClosedAt<=2.5) or (#pendingTrainerBuys>0)
    if not atTrainer then return end
    if PCS.InvalidateSpellBookCache then PCS.InvalidateSpellBookCache() end
    local preBase,preSub=SplitRankName(rawName)
    if not preBase and Positive(spellID) then
        local info=C_Spell and type(C_Spell.GetSpellInfo)=="function" and Info(PCS.Read(C_Spell.GetSpellInfo,spellID))
        preBase=info and Text(info.name) or Text(PCS.Read(GetSpellInfo,spellID))
        preBase=SplitRankName(preBase)
        preSub=Text(PCS.Read(C_Spell and C_Spell.GetSpellSubtext or GetSpellSubtext,spellID))
    end
    local buyIndex=FindPendingBuyIndex(now,preBase)
    local buy=buyIndex and pendingTrainerBuys[buyIndex] or nil
    local catEntry=FindCatalogEntry(preBase or (buy and buy.name),preSub or (buy and buy.subtext))
    if (buy and buy.tradeskill) or (not buy and catEntry and catEntry.tradeskill) or (not buy and not catEntry and trainerTradeskill) then
        if buyIndex and buy and buy.tradeskill then table.remove(pendingTrainerBuys,buyIndex) end
        return
    end
    local sid,icon,baseName,subtext,displayName=ResolveTrainedSpellMeta(spellID,rawName,buy,catEntry)
    if not Text(baseName) or not Text(displayName) then return end
    if not catEntry then catEntry=FindCatalogEntry(baseName,subtext) end
    local baseKey,fullKey=baseName:lower(),displayName:lower()
    local hasRank=(fullKey~=baseKey)
    for _,r in ipairs(recentTrained) do
        if now-r.at<=2.0 then
            local sameID=(sid>0 and r.spellID>0 and r.spellID==sid)
            local sameFull=(r.channel~=channel and r.fullKey==fullKey)
            local sameBase=(r.channel~=channel and r.baseKey==baseKey and now-r.at<=1.2 and (not hasRank or r.fullKey==r.baseKey))
            if sameID or sameFull or sameBase then
                local betterSid=(sid>0 and r.spellID==0) and sid or r.spellID
                local betterIcon=(icon and not r.icon) and icon or r.icon
                local betterDisplay=(hasRank and r.fullKey==r.baseKey) and displayName or r.displayName
                local betterCopper=r.copper
                if betterCopper==0 and buy and buy.cost>0 then
                    betterCopper=buy.cost
                    table.remove(pendingTrainerBuys,buyIndex)
                end
                if (betterSid~=r.spellID or betterIcon~=r.icon or betterDisplay~=r.displayName or betterCopper~=r.copper)
                    and r.record and r.record.levelEvents and r.record.levelEvents[kinds.classTrainer] then
                    local log=r.record.levelEvents[kinds.classTrainer]
                    if r.logIndex and log[r.logIndex+2] then
                        log[r.logIndex+2]=FormatTrainerPayload(betterSid,betterIcon,betterCopper,betterDisplay)
                        PCS.levelMilestoneRevision=PCS.levelMilestoneRevision+1
                        r.spellID,r.icon,r.displayName,r.fullKey,r.copper=betterSid,betterIcon,betterDisplay,betterDisplay:lower(),betterCopper
                    end
                end
                return
            end
        end
    end
    local cost=0
    if buyIndex then
        cost=buy.cost or 0
        table.remove(pendingTrainerBuys,buyIndex)
    elseif catEntry and Positive(catEntry.cost) then
        cost=catEntry.cost
    end
    local skillLine=(buy and buy.skillLine) or (catEntry and catEntry.skillLine) or ""
    local stamp=capture and capture()
    if not stamp then return end
    local payload=FormatTrainerPayload(sid,icon,cost,displayName)
    if PCS.RecordLevelMilestone(kinds.classTrainer,payload,stamp) then
        if stamp.event then
            PCS.ArchiveGameEvent("class_trainer",stamp.event,nil,sid,baseName,subtext or "",icon or 0,cost,skillLine,trainerName or "")
        end
        local log=stamp.record and stamp.record.levelEvents and stamp.record.levelEvents[kinds.classTrainer]
        local logIndex=log and (#log-2) or nil
        recentTrained[#recentTrained+1]={
            at=now,spellID=sid,icon=icon,baseKey=baseKey,fullKey=fullKey,displayName=displayName,
            channel=channel,record=stamp.record,logIndex=logIndex,copper=cost,
        }
        if logIndex and (not icon or sid==0 or not subtext) then
            if #pendingSpellEnrich>=32 then table.remove(pendingSpellEnrich,1) end
            pendingSpellEnrich[#pendingSpellEnrich+1]={
                at=now,record=stamp.record,logIndex=logIndex,spellID=sid,baseName=baseName,
                subtext=subtext,icon=icon,copper=cost,
            }
        end
    end
end

function PCS.PollClassTrainerEnrich(loadedSpellID)
    if PCS.InvalidateSpellBookCache then PCS.InvalidateSpellBookCache() end
    if #pendingSpellEnrich==0 then return end
    local now=At()
    PruneTrainerQueues(now)
    local i=1
    while i<=#pendingSpellEnrich do
        local e=pendingSpellEnrich[i]
        if not loadedSpellID or e.spellID==0 or e.spellID==loadedSpellID then
            local catEntry=FindCatalogEntry(e.baseName,e.subtext)
            local sid,icon,baseName,subtext,displayName=ResolveTrainedSpellMeta(e.spellID>0 and e.spellID or nil,e.baseName,nil,catEntry)
            local newSid=sid>0 and sid or e.spellID
            local newIcon=icon or e.icon
            local newSub=subtext or e.subtext
            local newBase=baseName or e.baseName
            local newDisplay=Text(newSub) and (newBase.." ("..newSub..")") or newBase
            if (newSid~=e.spellID or newIcon~=e.icon or newSub~=e.subtext)
                and e.record and e.record.levelEvents and e.record.levelEvents[kinds.classTrainer] then
                local log=e.record.levelEvents[kinds.classTrainer]
                if e.logIndex and log[e.logIndex+2] then
                    log[e.logIndex+2]=FormatTrainerPayload(newSid,newIcon,e.copper,newDisplay)
                    PCS.levelMilestoneRevision=PCS.levelMilestoneRevision+1
                    e.spellID,e.icon,e.subtext=newSid,newIcon,newSub
                end
            end
            if e.icon and e.spellID>0 and Text(e.subtext) then
                table.remove(pendingSpellEnrich,i)
            else
                i=i+1
            end
        else
            i=i+1
        end
    end
end

local learnTemplates={"ERR_LEARN_SPELL_S","ERR_LEARN_ABILITY_S","ERR_LEARN_PASSIVE_S"}
function PCS.ClassTrainerEvent(event,arg1,arg2,arg3,capture)
    if event=="TRAINER_SHOW" then
        trainerOpen=true;trainerClosedAt=nil
        trainerCatalog={}
        ScanTrainerCatalog()
    elseif event=="TRAINER_UPDATE" then
        if trainerOpen then ScanTrainerCatalog() end
    elseif event=="TRAINER_CLOSED" then
        trainerOpen=false;trainerClosedAt=At()
    elseif event=="SPELL_DATA_LOAD_RESULT" then
        if Positive(arg1) and (not PCS.Public(arg2) or arg2~=false) then
            PCS.PollClassTrainerEnrich(arg1)
        end
    elseif event=="SPELLS_CHANGED" then
        PCS.PollClassTrainerEnrich(nil)
    elseif event=="LEARNED_SPELL_IN_SKILL_LINE" or event=="LEARNED_SPELL_IN_TAB" then
        local guildPerk=PCS.Public(arg3) and (arg3==true or arg3==1)
        if Positive(arg1) and not guildPerk then
            RecordTrainedSpell("event",arg1,nil,capture)
        end
    elseif event=="CHAT_MSG_SYSTEM" and Text(arg1) then
        for _,key in ipairs(learnTemplates) do
            local _,values=MatchTemplate(arg1,key)
            if values and Text(values[1]) then
                local raw=values[1]
                local linkID=tonumber(raw:match("|Hspell:(%d+)"))
                local clean=raw:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
                    :gsub("|H[^|]+|h%[?([^%]|]+)%]?|h","%1"):gsub("^%s+",""):gsub("%s+$","")
                if clean~="" then
                    RecordTrainedSpell("chat",linkID,clean,capture)
                end
                return
            end
        end
    end
end
