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
function PCS.ResetTradeContext(seed)
    gather,loot,craft,scanPending=nil,nil,nil,nil
    receipts,nativeResults={},{}
    if seed then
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
