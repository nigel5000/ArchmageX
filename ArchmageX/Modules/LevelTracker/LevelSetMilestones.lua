local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("LevelTracker") or _AMX
local pending,seen,header,fields,activeBonus,inactiveBonus
local ScanDelay=.25

local function Table(value) return PCS.Public(value) and type(value)=="table" end
local function ItemID(value) return PCS.Number(value) and value>0 and value==math.floor(value) end
local function Escape(value) return (value:gsub("([^%w%s])","%%%1")) end

-- Blizzard localizes these templates. Keep the original argument order even
-- when a locale uses positional tokens such as %2$d.
local function Pattern(format)
    if not PCS.Public(format) or type(format)~="string" or format=="" then return end
    local parts,positions={"^"},{}
    local from,count=1,0
    while true do
        local first,last,index,kind=format:find("%%(%d*%$?)([sd])",from)
        if not first then break end
        parts[#parts+1]=Escape(format:sub(from,first-1))
        parts[#parts+1]=kind=="d" and "(%d+)" or "(.+)"
        count=count+1;positions[tonumber(index:match("^%d+")) or count]=count
        from=last+1
    end
    if count==0 then return end
    parts[#parts+1]=Escape(format:sub(from));parts[#parts+1]="$"
    return table.concat(parts),positions
end

local function Text(line)
    if not Table(line) then return end
    local value=line.leftText
    if PCS.Public(value) and value==nil and Table(line.args) and TooltipUtil then
        PCS.Read(TooltipUtil.SurfaceArgs,line);value=line.leftText
    end
    if not PCS.Public(value) then return end
    if type(value)~="string" then return "" end
    return (value:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):match("^%s*(.-)%s*$"))
end

local function Green(line)
    local c=line.leftColor
    return PCS.Public(c) and type(c)=="table" and PCS.Number(c.r) and PCS.Number(c.g) and PCS.Number(c.b) and
        c.g>c.r+.15 and c.g>c.b+.15
end

local function Complete(set,name)
    local tip=PCS.Read(C_TooltipInfo.GetInventoryItem,"player",set.slot,false)
    if not Table(tip) or not Table(tip.lines) then return end
    local matched,bonuses=false,0
    for _,line in ipairs(tip.lines) do
        local text=Text(line)
        if not text then return end
        if not matched then
            local a,b,c=text:match(header)
            if a then
                local value={a,b,c}
                local count,total=tonumber(value[fields[2]]),tonumber(value[fields[3]])
                if value[fields[1]]==name then
                    if not ItemID(count) or not ItemID(total) or count>total or count~=set.count then return end
                    matched=true
                end
            end
        else
            local active=text:match(activeBonus)~=nil
            if text:match(inactiveBonus) and not (active and Green(line)) then return false end
            if active then bonuses=bonuses+1 end
        end
    end
    if matched then return bonuses>0 end
end

local function Scan(changes)
    local getInfo=C_Item and C_Item.GetItemInfo or GetItemInfo
    local sets,unavailable={},false
    for slot=1,19 do
        local link=PCS.Read(GetInventoryItemLink,"player",slot)
        if PCS.Public(link) and type(link)=="string" then
            local info=PCS.CatalogCall(getInfo,link)
            if not info or not PCS.CatalogText(info[1]) then unavailable=true
            else
                local id=info[16]
                if ItemID(id) and not seen[id] then
                    local set=sets[id]
                    if not set then set={slot=slot,count=0};sets[id]=set end
                    set.count=set.count+1
                    if changes[slot] then set.changed=true;set.slot=slot end
                end
            end
        end
    end
    local equipped=next(changes)~=nil
    for id,set in pairs(sets) do
        if set.changed or not equipped then
            local name=PCS.LevelMilestoneName(PCS.Read(C_Item.GetItemSetInfo or GetItemSetInfo,id))
            local complete
            if name then complete=Complete(set,name) end
            if complete then
                -- On login, seed already-complete sets without putting a
                -- made-up completion date on the graph.
                if not set.changed or PCS.RecordLevelMilestone(PCS.levelMilestoneKind.setFullyUnlocked,name) then seen[id]=true end
            elseif complete==nil then unavailable=true end
        end
    end
    return not unavailable
end

local function Queue(slot)
    local now=PCS.Read(GetTime)
    if not PCS.Number(now) then return end
    pending=pending or {changed={}}
    if ItemID(slot) and slot<=19 then pending.changed[slot]=true end
    pending.at,pending.retries=now+ScanDelay,0
end

function PCS.PollLevelSetMilestones()
    if not pending then return end
    local now=PCS.Read(GetTime)
    if not PCS.Number(now) or now<pending.at or PCS.Read(InCombatLockdown)==true or PCS.Read(UnitAffectingCombat,"player")==true then return end
    if Scan(pending.changed) or pending.retries>=5 then pending=nil
    else pending.retries=pending.retries+1;pending.at=now+1 end
end

function PCS.InitializeLevelSetMilestones()
    if not C_Item or type(C_Item.GetItemInfo or GetItemInfo)~="function" or type(C_Item.GetItemSetInfo or GetItemSetInfo)~="function" or
        not C_TooltipInfo or type(C_TooltipInfo.GetInventoryItem)~="function" or type(GetInventoryItemLink)~="function" then return end
    local locale=PCS.Read(GetLocale)
    local english=locale=="enUS" or locale=="enGB"
    header,fields=Pattern(ITEM_SET_NAME or (english and "%s (%d/%d)"))
    activeBonus=Pattern(ITEM_SET_BONUS or (english and "Set: %s"))
    inactiveBonus=Pattern(ITEM_SET_BONUS_GRAY or (english and "(%d) Set: %s"))
    if not header or not fields[1] or not fields[2] or not fields[3] or not activeBonus or not inactiveBonus then return end
    seen={}
    local saved=PCS.history.completedItemSets
    if Table(saved) then for id,value in pairs(saved) do
        if ItemID(id) and PCS.Public(value) and value==true then seen[id]=true end
    end end
    PCS.history.completedItemSets=seen
    local frame=CreateFrame("Frame")
    frame:SetScript("OnEvent",function(_,event,slot,reload)
        if event=="PLAYER_EQUIPMENT_CHANGED" then
            if ItemID(slot) and slot<=19 then Queue(slot) end
        elseif PCS.Public(slot) and slot==true or PCS.Public(reload) and reload==true then Queue() end
    end)
    pcall(frame.RegisterEvent,frame,"PLAYER_ENTERING_WORLD")
    pcall(frame.RegisterEvent,frame,"PLAYER_EQUIPMENT_CHANGED")
    Queue()
end
