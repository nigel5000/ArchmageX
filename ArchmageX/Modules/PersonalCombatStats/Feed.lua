local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("PersonalCombatStats") or _AMX
local state
local limit,rowHeight=200,36
local rateRows={hit="physical",crit="physical",spellhit="magic",spellcrit="magic"}
local coreRows={kills="kills",deaths="deaths",spellsCast="spellsCast",damageDone="damageDone",damageTaken="damageTaken",
    healthRestored="healthRestored",manaSpent="manaSpent",manaRestored="manaRestored",experience="experience",distance="distance"}

-- Feed selection is separate from the normal live layout; neither pauses collection.
function PCS.IsLiveRowEnabled(id)
    if PCS.db.scrollingMode then return PCS.db.feedHidden[id]~=true end
    return PCS.db.rows[id]==true
end

local function Watch(token,id)
    local list=state.watch[token] or {};state.watch[token]=list;list[#list+1]=id
end
local function MarkRow(id)
    if state.dirty[id] then return end
    state.dirty[id]=true
    if PCS.db.feedHidden[id]~=true then state.queue[#state.queue+1]=id end
    for _,dependent in ipairs(state.dependents[id] or {}) do MarkRow(dependent) end
end
function PCS.FeedMark(token)
    if not state or not PCS.db.scrollingMode or state.suspended then return end
    for _,id in ipairs(state.watch[token] or {}) do MarkRow(id) end
    if token:sub(1,2)=="v." or token:sub(1,4)=="map:" or token:sub(1,5)=="core." then
        for _,id in ipairs(state.watch["special"] or {}) do MarkRow(id) end
    end
end
function PCS.FeedMarkRow(id)
    if state and PCS.db.scrollingMode and not state.suspended then MarkRow(id) end
end

local function Capture(id)
    local def=PCS.rowDefinitions[id]
    local catalogRaw=def.catalog and PCS.CatalogRaw(id) or nil
    local value=def.catalog and PCS.CatalogFormatValue(id,catalogRaw) or PCS.StatValue(id)
    local raw,signature
    if rateRows[id] then
        local rates=PCS.stats[rateRows[id]]
        signature=(id=="crit" or id=="spellcrit") and rates.known..":"..rates.crits or rates.attempts..":"..rates.landed
    elseif id=="largest" or id=="smallest" then raw=PCS.stats[id]
    elseif coreRows[id] then raw=PCS.CatalogCoreValue(PCS.db,coreRows[id])
    elseif id=="goldEarned" then raw=PCS.DisplayGoldEarned()
    elseif PCS.moneyRows[id] then raw=PCS.MoneyValue(id)
    elseif def.catalog then
        if PCS.Number(catalogRaw) then raw=catalogRaw end
    elseif def.liveValue then raw=PCS.regeneration[id] and PCS.regeneration[id].value end
    if not PCS.Number(raw) then raw=nil end
    if def.partySource=="crit" or def.partySource=="spellcrit" then
        local kind=def.partySource=="crit" and "physical" or "magic"
        local values=PCS.db.catalog.v
        signature=(values["party."..kind.."Known"] or 0)..":"..(values["party."..kind.."Crits"] or 0)
    end
    return {value=value,raw=raw,signature=signature,reason=PCS.RowDesyncReason(id),
        continuous=id=="distance" or id=="goldPerHour" or def.liveValue or def.format=="time" or def.format=="distance" or def.format=="altitude" or def.format=="speed" or def.format=="percent" or
            def.formula and (def.formula:sub(1,6)=="ratio:" or def.formula:sub(1,5)=="snap.")}
end
function PCS.SetExcludeUncategorizedIncome(enabled)
    enabled=enabled==true
    if PCS.db.excludeUncategorizedIncome==enabled then return end
    PCS.db.excludeUncategorizedIncome=enabled
    if not state then return end
    -- The old snapshots used a different income basis. Rebase just this row.
    state.last.goldEarned=Capture("goldEarned")
    state.merge.goldEarned=nil
    for i=#state.entries,1,-1 do
        if state.entries[i].id=="goldEarned" then table.remove(state.entries,i) end
    end
    state.revision=state.revision+1
    state.reset=state.reset+1
end
local function AlwaysConsolidating()
    return PCS.db.feedConsolidate and PCS.db.feedAlwaysConsolidate
end
local function RebuildMergeTargets()
    state.merge={}
    if not AlwaysConsolidating() then return end
    local unique={}
    for _,entry in ipairs(state.entries) do
        if not state.merge[entry.id] then
            state.merge[entry.id]=entry;unique[#unique+1]=entry
        end
    end
    if #unique~=#state.entries then
        state.entries=unique;state.revision=state.revision+1;state.reset=state.reset+1
    end
end
local function Seed()
    state.last={};state.dirty={};state.queue={};state.merge={}
    for _,def in ipairs(PCS.rows) do state.last[def.id]=Capture(def.id) end
    -- Permanent consolidation must keep its retained targets through mode or
    -- selection changes, otherwise the next input could create a duplicate.
    RebuildMergeTargets()
end

function PCS.InitializeFeed()
    state={entries={},last={},dirty={},queue={},watch={},dependents={},serial=0,revision=0,reset=0}
    PCS.feed=state
    PCS.RefreshRegeneration()
    for _,def in ipairs(PCS.rows) do
        local id=def.id
        if rateRows[id] or id=="largest" or id=="smallest" then Watch("core.stats",id)
        elseif coreRows[id] then Watch("core."..coreRows[id],id)
        elseif id=="xpPerHour" or id=="timeToLevel" then Watch("core.experience",id);Watch("xp.rate",id)
        elseif PCS.moneyRows[id] then
            Watch("money.earned",id);Watch("money.lost",id)
            if id=="goldPerHour" then Watch("heartbeat",id) end
        elseif def.liveValue then Watch("heartbeat",id) end
        if def.provider then Watch("provider:"..def.provider,id) end
        if id=="killStreak" then Watch("core.deaths",id) end
        if def.formula then
            for area,key in def.formula:gmatch("([%w_]+)%.([%w_%.]+)") do
                Watch((area=="tracked" and "core" or area).."."..key,id)
            end
            local map=def.formula:match("^map:([^:]+):")
            if map then Watch("map:"..map,id) end
            if def.formula:sub(1,8)=="special:" then Watch("special",id) end
            if def.formula:sub(1,5)=="snap." then Watch("heartbeat",id) end
            if def.formula:sub(1,6)=="party:" then
                local source=def.partySource
                if source=="hit" or source=="crit" or source=="spellhit" or source=="spellcrit" then
                    local kind=(source=="hit" or source=="crit") and "physical" or "magic"
                    for _,field in ipairs({"Attempts","Landed","Known","Crits"}) do Watch("v.party."..kind..field,id) end
                else Watch("v.party."..source,id) end
                if source=="unclassifiedDamage" then Watch("special",id) end
            end
        end
        for dependency in (def.depends or ""):gmatch("[^,]+") do
            local list=state.dependents[dependency] or {};state.dependents[dependency]=list;list[#list+1]=id
        end
    end
    Seed()
end

function PCS.FeedCommit(at)
    if not state or not PCS.db.scrollingMode or state.suspended or state.flushing then return end
    state.flushing=true
    local queue=state.queue;state.queue={};state.dirty={}
    for _,id in ipairs(queue) do
        local before=state.last[id];local current=Capture(id);state.last[id]=current
        local changed=before and (current.reason~=before.reason or current.signature~=before.signature)
        if before and not changed then
            -- Keep distinct inputs even if rounded counters look the same, but
            -- avoid adding identical rounded movement/rate values every poll.
            if current.raw~=nil and before.raw~=nil then
                changed=current.raw~=before.raw and (not current.continuous or current.value~=before.value)
            else changed=current.value~=before.value end
        end
        if (changed or current.continuous and before and current.raw~=before.raw) and PCS.db.feedHidden[id]~=true then
            -- Receipt time governs the rolling window. Queued observations can
            -- carry older event times, and must not rewind a consolidated row.
            local received=PCS.Read(GetTime)
            local entry=PCS.db.feedConsolidate and state.merge[id]
            local merge=entry and entry.session==(PCS.history and PCS.history.liveID) and
                (AlwaysConsolidating() or PCS.Number(received) and PCS.Number(entry.received) and
                    received>=entry.received and received-entry.received<=PCS.db.feedMergeWindow+0.000001)
            local delta=current.raw and before.raw and current.raw-before.raw or nil
            if not changed then
                -- Whole-second text and cached rate displays can stay unchanged
                -- across many genuine inputs. Renew only an unexpired window;
                -- never add a line or revive an old one for rounded-away input.
                if merge then entry.received=received end
            elseif merge then
                -- Replace the snapshot at its existing position. In timed mode,
                -- older completed windows remain separate history entries.
                entry.value=current.value;entry.reason=current.reason
                entry.at=at or received;entry.received=received;entry.stamp=PCS.CurrentTimestamp()
                entry.updates=(entry.updates or 1)+1;entry.revision=(entry.revision or 0)+1
                if current.raw==nil or before.raw==nil then entry.baseRaw=nil end
                entry.raw=current.raw;entry.delta=current.raw and entry.baseRaw and current.raw-entry.baseRaw or nil
            else
                state.serial=state.serial+1
                entry={id=id,value=current.value,reason=current.reason,at=at or received,received=received,
                    stamp=PCS.CurrentTimestamp(),serial=state.serial,session=PCS.history and PCS.history.liveID,
                    delta=delta,baseRaw=before.raw,raw=current.raw,updates=1,revision=1}
                table.insert(state.entries,1,entry);state.merge[id]=entry
                if #state.entries>limit then
                    local removed=table.remove(state.entries)
                    if state.merge[removed.id]==removed then state.merge[removed.id]=nil end
                end
            end
            if changed then state.revision=state.revision+1 end
        end
    end
    state.flushing=false
end

function PCS.SetFeedConsolidation(enabled)
    enabled=enabled==true
    if PCS.db.feedConsolidate==enabled then return end
    PCS.FeedCommit()
    PCS.db.feedConsolidate=enabled
    if state then RebuildMergeTargets() end
    PCS.RefreshUI()
end
function PCS.SetFeedAlwaysConsolidation(enabled)
    enabled=enabled==true
    if PCS.db.feedAlwaysConsolidate==enabled then return end
    PCS.FeedCommit()
    PCS.db.feedAlwaysConsolidate=enabled
    if state then RebuildMergeTargets() end
    PCS.RefreshUI()
end
function PCS.SetFeedMergeWindow(seconds)
    if not PCS.Number(seconds) then return end
    seconds=math.max(0.1,math.min(60,math.floor(seconds*10+0.5)/10))
    if PCS.db.feedMergeWindow==seconds then return end
    PCS.FeedCommit()
    PCS.db.feedMergeWindow=seconds
    if state then RebuildMergeTargets() end
    PCS.RefreshUI()
end
function PCS.SetScrollingMode(enabled)
    enabled=enabled==true
    if PCS.db.scrollingMode==enabled then return end
    PCS.db.scrollingMode=enabled
    if state then Seed();state.reset=state.reset+1 end
    PCS.RefreshUI()
end
function PCS.SetFeedStandardOrder(enabled)
    enabled=enabled==true
    if PCS.db.feedStandardOrder==enabled then return end
    PCS.db.feedStandardOrder=enabled
    if state then state.reset=state.reset+1 end
    PCS.RefreshUI()
end
function PCS.SetFeedHidden(id,hidden)
    if not PCS.rowDefinitions[id] then return end
    PCS.db.feedHidden[id]=hidden==true
    if state then
        if hidden or not AlwaysConsolidating() then state.merge[id]=nil end
        state.last[id]=Capture(id)
        if hidden then
            for i=#state.entries,1,-1 do if state.entries[i].id==id then table.remove(state.entries,i) end end
            state.revision=state.revision+1;state.reset=state.reset+1
        end
    end
    PCS.RefreshUI()
end
function PCS.SetFeedCategoryHidden(category,hidden)
    local changed={}
    for _,def in ipairs(PCS.rows) do
        if category=="all" or def.category==category then
            PCS.db.feedHidden[def.id]=hidden==true;changed[def.id]=true
        end
    end
    if state then
        if hidden then
            for i=#state.entries,1,-1 do if changed[state.entries[i].id] then table.remove(state.entries,i) end end
        end
        Seed();state.revision=state.revision+1;state.reset=state.reset+1
    end
    PCS.RefreshUI()
end
function PCS.MatchScrollingToLive()
    for _,def in ipairs(PCS.rows) do
        PCS.db.feedHidden[def.id]=PCS.db.rows[def.id]~=true
    end
    if state then
        for i=#state.entries,1,-1 do
            if PCS.db.feedHidden[state.entries[i].id] then table.remove(state.entries,i) end
        end
        Seed();state.revision=state.revision+1;state.reset=state.reset+1
    end
    PCS.RefreshUI()
end
function PCS.SuspendFeedReset()
    if state then state.suspended=true end
end
function PCS.ResetFeed()
    if not state then return end
    state.entries={};state.reset=state.reset+1;state.revision=state.revision+1;state.suspended=false;Seed()
end

local function FillTooltip(row)
    if not row.entry or not GameTooltip or PCS.Read(GameTooltip.IsForbidden,GameTooltip)~=false then return end
    if GameTooltip.ClearLines then GameTooltip:ClearLines() end
    local entry=row.entry;local def=PCS.rowDefinitions[entry.id]
    GameTooltip:SetText(PCS.RowName(def),1,0.82,0)
    GameTooltip:AddLine(def.help,1,1,1,true)
    GameTooltip:AddLine("Recorded update: "..PCS.FormatTimestamp(entry.stamp).."\nValue at that update: "..entry.value,0.65,0.85,1,true)
    if (entry.updates or 1)>1 then
        GameTooltip:AddLine("Consolidated updates: "..PCS.FormatNumber(entry.updates),0.65,0.85,1,true)
    end
    if entry.delta and entry.delta~=0 then
        local change
        if PCS.moneyRows[entry.id] or def.format=="money" then change=PCS.FormatGold(entry.delta,true)
        elseif entry.id=="distance" or def.format=="distance" then change=PCS.FormatDistance(entry.delta,true)
        elseif def.format=="altitude" then change=PCS.FormatAltitude(entry.delta)
        elseif def.format=="time" then change=PCS.FormatNumber(entry.delta,1):gsub("%.0$","").." Sec"
        elseif def.format=="speed" then change=PCS.FormatNumber(entry.delta*(PCS.db.distanceUnits=="metric" and 0.9144 or 3),1)..(PCS.db.distanceUnits=="metric" and " M/s" or " Ft/s")
        elseif def.format=="percent" then change=PCS.FormatNumber(entry.delta,1).." percentage points"
        else change=PCS.FormatNumber(entry.delta,1):gsub("%.0$","") end
        GameTooltip:AddLine("Change: "..(entry.delta>0 and "+" or "")..change,0.65,0.85,1,true)
    end
    if entry.reason then
        local r,g,b=PCS.DesyncTextColor(entry.reason)
        GameTooltip:AddLine("Coverage at update: "..entry.reason,r,g,b,true)
    end
    GameTooltip:Show()
end
local function NewRow(frame)
    local C=PCS.UI.C
    local row=CreateFrame("Frame",nil,frame.content);row:SetHeight(rowHeight);row:EnableMouse(true)
    row.bg=PCS.UI.Fill(row,"BACKGROUND",C.card,0);row.bg:SetAllPoints(row);row.bg:SetAlpha(0.55)
    local rule=PCS.UI.Fill(row,"BORDER",C.hairline,0)
    rule:SetPoint("BOTTOMLEFT",row,"BOTTOMLEFT",0,0);rule:SetPoint("BOTTOMRIGHT",row,"BOTTOMRIGHT",0,0);rule:SetHeight(1)
    row.icon=row:CreateTexture(nil,"ARTWORK");row.icon:SetSize(16,16);row.icon:SetPoint("TOPLEFT",row,"TOPLEFT",4,-9)
    row.icon:SetTexCoord(0.08,0.92,0.08,0.92)
    row.label=PCS.UIFont(row,"",10);row.label:SetPoint("TOPLEFT",row,"TOPLEFT",25,-2);row.label:SetHeight(15);row.label:SetJustifyH("LEFT");row.label:SetWordWrap(false)
    row.value=PCS.UIFont(row,"",12);row.value:SetPoint("TOPLEFT",row,"TOPLEFT",25,-17);row.value:SetHeight(16);row.value:SetJustifyH("LEFT");row.value:SetWordWrap(false)
    row.time=PCS.UIFont(row,"",9);row.time:SetPoint("TOPRIGHT",row,"TOPRIGHT",-4,-3);row.time:SetWidth(57);row.time:SetHeight(13);row.time:SetJustifyH("RIGHT");row.time:SetTextColor(unpack(C.muted))
    row:SetScript("OnEnter",function(self)
        self.bg:SetColorTexture(unpack(C.cardHover));self.bg:SetAlpha(0.95)
        if not GameTooltip or PCS.Read(GameTooltip.IsForbidden,GameTooltip)~=false then return end
        self.hovered=true;GameTooltip:SetOwner(self,"ANCHOR_RIGHT");FillTooltip(self)
    end)
    row:SetScript("OnLeave",function(self)
        self.bg:SetColorTexture(unpack(C.card));self.bg:SetAlpha(0.55)
        self.hovered=false;if GameTooltip then GameTooltip:Hide() end
    end)
    row:SetScript("OnMouseUp",function(self,button)
        if button=="LeftButton" and self.entry then PCS.OpenStatBreakdown(self.entry.id) end
    end)
    row:EnableMouseWheel(true);row:SetScript("OnMouseWheel",function(_,delta)
        local maximum=math.max(0,frame.content:GetHeight()-frame.scroll:GetHeight())
        frame.scroll:SetVerticalScroll(math.max(0,math.min(maximum,frame.scroll:GetVerticalScroll()-delta*rowHeight*2)));PCS.RefreshUI()
    end)
    return row
end
local function DisplayEntries()
    if not state then return {} end
    if not PCS.db.feedStandardOrder then return state.entries end
    -- Keep the retained feed in arrival order. Sorting a separate view preserves
    -- newest-entry selection, duplicate collapse, and oldest-entry eviction.
    local orderKey=table.concat(PCS.db.order,",")
    if state.sortedRevision~=state.revision or state.sortedOrderKey~=orderKey then
        local rank,entries={},{}
        for i,id in ipairs(PCS.db.order) do rank[id]=i end
        for i,entry in ipairs(state.entries) do entries[i]=entry end
        table.sort(entries,function(a,b)
            local first,last=rank[a.id] or math.huge,rank[b.id] or math.huge
            if first~=last then return first<last end
            return a.serial>b.serial
        end)
        state.sortedEntries=entries;state.sortedRevision=state.revision;state.sortedOrderKey=orderKey
    end
    return state.sortedEntries,orderKey
end
function PCS.RenderFeed(frame,available,footer)
    local entries,orderKey=DisplayEntries()
    local viewport=math.max(rowHeight,available-frame.contentTop-footer)
    local oldTop=frame.scroll:GetVerticalScroll()
    local top=oldTop
    if not state or frame.feedReset~=state.reset or not frame.wasScrolling or
        frame.feedStandardOrder~=PCS.db.feedStandardOrder or frame.feedOrderKey~=orderKey then top=0
    elseif PCS.db.feedStandardOrder then
        -- New stats can sort above or below the visible rows. Anchor to the
        -- entry being read instead of assuming every insertion is at the top.
        if top>0 and top==frame.feedTop and frame.feedAnchor and frame.feedSerial~=state.serial then
            for i,entry in ipairs(entries) do
                if entry.serial==frame.feedAnchor then top=(i-1)*rowHeight+oldTop%rowHeight;break end
            end
        end
    -- New rows push older content down; preserve the reader's place below the top.
    elseif top>0 and frame.feedSerial and state.serial>frame.feedSerial then top=top+(state.serial-frame.feedSerial)*rowHeight end
    frame.content:SetHeight(math.max(viewport,#entries*rowHeight));frame.content:SetWidth(PCS.db.width-36)
    frame.scroll:SetSize(PCS.db.width-36,viewport)
    local maximum=math.max(0,frame.content:GetHeight()-viewport);top=math.min(top,maximum)
    if top~=oldTop then frame.scroll:SetVerticalScroll(top) end
    if frame.scroll.ScrollBar then if maximum>0 then frame.scroll.ScrollBar:Show() else frame.scroll.ScrollBar:Hide() end end
    if state and frame.wasScrolling and frame.feedRevision==state.revision and frame.feedReset==state.reset and frame.feedTop==top and
        frame.feedWidth==PCS.db.width and frame.feedViewport==viewport and frame.feed24Hour==PCS.db.tracking24Hour and
        frame.feedSchool==PCS.db.showSchoolLabels and frame.feedColor==PCS.db.showDesyncColor and
        frame.feedStandardOrder==PCS.db.feedStandardOrder and frame.feedOrderKey==orderKey then return frame.contentTop+viewport+footer end
    frame.feedRows=frame.feedRows or {}
    local first=math.floor(top/rowHeight)+1
    local needed=math.min(40,math.ceil(viewport/rowHeight)+2)
    for i=1,needed do
        local row=frame.feedRows[i]
        if not row then row=NewRow(frame);frame.feedRows[i]=row end
        local entry=entries[first+i-1]
        if entry then
            local changed=not row.entry or row.entry.serial~=entry.serial or row.entryRevision~=entry.revision
            row.entry=entry;row.entryRevision=entry.revision;row:SetWidth(PCS.db.width-36);row:ClearAllPoints();row:SetPoint("TOPLEFT",frame.content,"TOPLEFT",0,-(first+i-2)*rowHeight)
            local def=PCS.rowDefinitions[entry.id]
            PCS.PutUI(row.label,PCS.RowName(def));row.label:SetWidth(math.max(80,PCS.db.width-126));row.value:SetWidth(PCS.db.width-62)
            PCS.PutUI(row.value,entry.value);row.value:SetTextColor(PCS.DesyncTextColor(entry.reason))
            row.icon:SetTexture(def.iconPath or "Interface\\Icons\\"..def.icon)
            local stamp=PCS.Number(entry.stamp) and PCS.Read(date,PCS.db.tracking24Hour and "%H:%M:%S" or "%I:%M:%S %p",entry.stamp) or "--"
            if not PCS.db.tracking24Hour then stamp=stamp:gsub("^0","") end
            PCS.PutUI(row.time,stamp)
            row:Show()
            if changed and row.hovered and PCS.Read(GameTooltip and GameTooltip.GetOwner,GameTooltip)==row then FillTooltip(row) end
        else row.entry=nil;row:Hide() end
    end
    for i=needed+1,#frame.feedRows do frame.feedRows[i]:Hide() end
    if not frame.feedEmpty then
        frame.feedEmpty=PCS.UIFont(frame.content,"Waiting for stat updates...",11)
        frame.feedEmpty:SetPoint("TOPLEFT",frame.content,"TOPLEFT",8,-9);frame.feedEmpty:SetTextColor(0.6,0.6,0.6)
    end
    if #entries==0 then frame.feedEmpty:Show() else frame.feedEmpty:Hide() end
    frame.feedSerial=state and state.serial;frame.feedReset=state and state.reset
    frame.feedRevision=state and state.revision;frame.feedTop=top;frame.feedWidth=PCS.db.width;frame.feedViewport=viewport
    frame.feed24Hour=PCS.db.tracking24Hour;frame.feedSchool=PCS.db.showSchoolLabels;frame.feedColor=PCS.db.showDesyncColor
    frame.feedStandardOrder=PCS.db.feedStandardOrder;frame.feedOrderKey=orderKey
    frame.feedAnchor=entries[first] and entries[first].serial
    return frame.contentTop+viewport+footer
end
