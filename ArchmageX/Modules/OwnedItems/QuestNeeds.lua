local _, _AMX = ...; local O = _AMX and _AMX.Module and _AMX.Module("OwnedItems") or _AMX
local dirty,queued,incomplete=true,false,false
local quests,removed,requested,byID,byName={},{},{},{},{}
local quantity="[%d%s,%.]+"

local function Quantity(text)
    local value=text and tonumber((text:gsub("[%s,%.]","")))
    if O.Integer(value,0,1000000000) then return value end
end

local function Name(text,objective)
    if not O.Text(text) then return end
    text=text:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
        :gsub("|H.-|h(.-)|h","%1"):gsub("\194\160"," "):gsub("\226\128\175"," ")
    local name,required=text,nil
    if objective then
        -- Quest objectives can put progress before or after the item name.
        -- Never strip numbers from the actual item metadata being matched.
        local prefix="^%s*("..quantity..")%s*/%s*("..quantity..")%s+(.+)$"
        local have,need,label=text:match(prefix)
        if label then
            name=label:gsub("^:%s*",""):gsub("^：%s*","")
            required=Quantity(need)
        else
            local suffix="%s*("..quantity..")%s*/%s*("..quantity..")%s*$"
            label,have,need=text:match("^(.*):"..suffix)
            if not label then label,have,need=text:match("^(.*)："..suffix) end
            if not label then label,have,need=text:match("^(.-)%s+%("..suffix:sub(1,-2).."%)%s*$") end
            if not label then label,have,need=text:match("^(.-)%s+("..quantity..")%s*/%s*("..quantity..")%s*$") end
            if label then name,required=label,Quantity(need) end
        end
    end
    name=name:match("^%s*(.-)%s*$")
    if objective and name:sub(1,1)=="[" and name:sub(-1)=="]" then name=name:sub(2,-2) end
    if name~="" then return name:lower(),required end
end

local function Add(map,key,count)
    if not key then return false end
    local total=(map[key] or 0)+count
    if not O.Integer(total,0,1000000000) then return false end
    map[key]=total
    return true
end

local function ReadQuest(id)
    local entry={ids={},names={}}
    if O.Call(C_QuestLog.IsFailed,id)==true then return entry,true end
    local objectives=O.Call(C_QuestLog.GetQuestObjectives,id)
    if not O.Table(objectives) then return entry,false end
    local expected=O.Call(C_QuestLog.GetNumQuestObjectives,id)
    if O.Integer(expected,1,1000) and #objectives<expected then return entry,false end
    local complete=true
    for _,objective in ipairs(objectives) do
        if not O.Table(objective) then complete=false
        else
            local kind=O.Text(objective.type) and objective.type or nil
            local itemKind=Enum and Enum.QuestObjectiveType and Enum.QuestObjectiveType.Item
            local isItem=kind=="item" or (O.Integer(itemKind,0,1000) and
                O.Integer(objective.objectiveType,0,1000) and objective.objectiveType==itemKind)
            if not kind and not isItem then complete=false
            elseif isItem then
                local count=objective.numRequired
                local text=O.Text(objective.text) and objective.text or nil
                local key,textRequired=Name(text,true)
                if not O.Secret(count) and (count==nil or count==0) and O.Integer(textRequired,1) then count=textRequired end
                if not O.Integer(count,0,1000000000) then complete=false
                elseif count>0 then
                    -- Prefer an item hyperlink. Otherwise match the complete
                    -- localized item name after removing the progress display.
                    local itemID=text and tonumber(text:match("|Hitem:(%d+)"))
                    if O.Integer(itemID,1) then complete=Add(entry.ids,itemID,count) and complete
                    else complete=Add(entry.names,key,count) and complete end
                end
            end
        end
    end
    return entry,complete
end

local function Refresh()
    dirty=false;incomplete=false
    local count,total
    if C_QuestLog and type(C_QuestLog.GetNumQuestLogEntries)=="function" then
        local ok,shown,all=pcall(C_QuestLog.GetNumQuestLogEntries)
        if ok then count=shown;if O.Integer(all,0,1000) then total=all end end
    end
    if not O.Integer(count,0,1000) or not C_QuestLog or type(C_QuestLog.GetInfo)~="function" or
        type(C_QuestLog.GetQuestObjectives)~="function" then
        incomplete=true
    else
        local seen,enumerated={},true
        local function Include(id)
            if not O.Integer(id,1) or seen[id] then return end
            seen[id]=true
            if removed[id] then return end
            local data,complete=ReadQuest(id)
            if complete or not quests[id] then quests[id]=data end
            if not complete then
                incomplete=true
                if not requested[id] then
                    requested[id]=true
                    O.Call(C_QuestLog.RequestLoadQuestByID,id)
                end
            end
        end
        for index=1,count do
            local info=O.Call(C_QuestLog.GetInfo,index)
            if not O.Table(info) or O.Secret(info.isHeader) then enumerated=false
            elseif not info.isHeader then
                local id=info.questID
                if not O.Integer(id,1) then enumerated=false
                else Include(id) end
            elseif total==nil and (O.Secret(info.isCollapsed) or info.isCollapsed==true) then enumerated=false
            end
        end
        -- A collapsed or filtered log can omit visible rows. Previously
        -- observed IDs are useful only while the client confirms them active.
        local candidates={}
        for id in pairs(quests) do candidates[id]=true end
        local saved=O.current and O.current.activeQuestIDs
        if O.Table(saved) then for id,value in pairs(saved) do if value==true and O.Integer(id,1) then candidates[id]=true end end end
        for id in pairs(candidates) do
            if not seen[id] and O.Call(C_QuestLog.IsOnQuest,id)==true then Include(id) end
        end
        local function SeenCount()
            local n=0;for id in pairs(seen) do if not removed[id] then n=n+1 end end;return n
        end
        if total and SeenCount()<total and type(C_QuestLog.GetQuestIDForLogIndex)=="function" then
            for index=1,math.min(1000,math.max(count,total*2+64)) do
                local id=O.Call(C_QuestLog.GetQuestIDForLogIndex,index)
                if O.Integer(id,1) and (type(C_QuestLog.IsOnQuest)~="function" or O.Call(C_QuestLog.IsOnQuest,id)==true) then Include(id) end
            end
        end
        if total and SeenCount()<total then enumerated=false end
        if enumerated then
            for id in pairs(quests) do if not seen[id] or removed[id] then quests[id]=nil end end
            for id in pairs(removed) do if not seen[id] then removed[id]=nil end end
        else incomplete=true end
        if O.current then
            local active={}
            for id in pairs(candidates) do if not removed[id] and O.Call(C_QuestLog.IsOnQuest,id)~=false then active[id]=true end end
            for id in pairs(seen) do if not removed[id] then active[id]=true end end
            O.current.activeQuestIDs=active
        end
    end
    byID,byName={},{}
    for id,entry in pairs(quests) do
        if not removed[id] then
            for item,count in pairs(entry.ids) do if not Add(byID,item,count) then incomplete=true end end
            for name,count in pairs(entry.names) do if not Add(byName,name,count) then incomplete=true end end
        end
    end
end

function O.NeededForQuests(id)
    if not O.Integer(id,1) then return 0,false end
    if dirty then Refresh() end
    local name=C_Item and O.Call(C_Item.GetItemNameByID,id)
    if not O.Text(name) then name=C_Item and O.Call(C_Item.GetItemInfo,id) end
    local key=Name(name)
    return (byID[id] or 0)+(key and byName[key] or 0),incomplete
end

function O.QuestChanged(event,id)
    if O.Integer(id,1) then
        if event=="QUEST_REMOVED" or event=="QUEST_TURNED_IN" then removed[id]=true;quests[id]=nil;requested[id]=nil
        elseif event=="QUEST_ACCEPTED" then removed[id]=nil;requested[id]=nil end
    end
    dirty=true
    if queued then return end
    local function Update()
        queued=false
        if dirty then Refresh() end
        if O.RefreshTooltip then O.RefreshTooltip() end
        if O.BrowserChanged then O.BrowserChanged() end
    end
    if C_Timer and type(C_Timer.After)=="function" then queued=true;C_Timer.After(0.15,Update)
    else Update() end
end
