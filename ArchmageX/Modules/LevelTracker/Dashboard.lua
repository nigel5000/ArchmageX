local ADDON, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("LevelTracker") or _AMX
local width,height=1175,680
local size=10
local win
local points={TOPLEFT=true,TOP=true,TOPRIGHT=true,LEFT=true,CENTER=true,RIGHT=true,BOTTOMLEFT=true,BOTTOM=true,BOTTOMRIGHT=true}

local function Text(parent,text,font,x,y,w)
    local f=PCS.UIFont(parent,text,font)
    f:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y);f:SetWidth(w);f:SetJustifyH("LEFT")
    return f
end
local function Button(parent,text,x,y,w,click)
    local f=PCS.ToolbarButton(parent,text,w,click)
    f:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y);f:SetHeight(21)
    return f
end
local function Records()
    local levels={}
    for _,r in pairs(PCS.history.levels) do
        if type(r)=="table" and PCS.Number(r.level) and r.level<=PCS.levelTripCap then levels[#levels+1]=r end
    end
    table.sort(levels,function(a,b) return a.level>b.level end)
    return levels
end

local rowInset=10
local function CreateRowSummary(row)
    local C=PCS.UI.C
    row.time=PCS.UIFont(row,"",10)
    row.time:SetPoint("TOPRIGHT",row,"TOPRIGHT",-rowInset,-5)
    row.time:SetJustifyH("RIGHT")
    local bar=CreateFrame("Frame",nil,row)
    bar:SetPoint("BOTTOMLEFT",row,"BOTTOMLEFT",rowInset,9)
    bar:SetSize(row:GetWidth()-2*rowInset,12)
    local track=bar:CreateTexture(nil,"BACKGROUND")
    track:SetAllPoints(bar);track:SetColorTexture(C.well[1],C.well[2],C.well[3],1)
    PCS.UI.Border(bar,C.hairline,1,"BORDER",0)
    bar.totals,bar.segments={},{}
    for _,kind in ipairs(PCS.levelActivityOrder) do
        local segment=bar:CreateTexture(nil,"ARTWORK")
        local color=PCS.levelActivityTypes[kind].color
        segment:SetColorTexture(color[1],color[2],color[3],1)
        segment:SetHeight(bar:GetHeight())
        bar.segments[kind]=segment
    end
    row.activityBar=bar
end

local function UpdateRowSummary(row,record)
    local current=record.level==PCS.history.activeLevel
    local journey=record.level==PCS.levelTripCap
    local archived=not current and not journey
    local bar=row.activityBar
    row.time:SetShown(archived);bar:SetShown(archived);row.sub:SetShown(not archived)
    if not archived then
        PCS.PutUI(row.sub,journey and "Saved 1–60 journey" or "Current level")
        return
    end
    PCS.PutUI(row.time,PCS.LevelTrackerDuration(record.played))
    PCS.LevelActivityTotals(record.level,false,bar.totals)
    local recorded=0
    for _,seconds in ipairs(bar.totals) do recorded=recorded+seconds end
    -- Unclassified played time remains visible as the unfilled part of the track.
    local total=math.max(recorded,PCS.Number(record.played) and record.played or 0)
    local offset=0
    for _,kind in ipairs(PCS.levelActivityOrder) do
        local segment,seconds=bar.segments[kind],bar.totals[kind]
        segment:SetShown(seconds>0)
        if seconds>0 then
            local width=bar:GetWidth()*seconds/total
            if segment.offset~=offset then
                segment:SetPoint("LEFT",bar,"LEFT",offset,0)
                segment.offset=offset
            end
            if segment.span~=width then segment:SetWidth(width);segment.span=width end
            offset=offset+width
        end
    end
end

function PCS.RefreshHistory()
    local f=win
    if not f or not f:IsShown() then return end
    local browse,zones=f.tab=="history",f.tab=="zones"
    for _,button in ipairs({f.tripTab,f.historyTab,f.zonesTab}) do
        PCS.HighlightTrackerButton(button,button.tab==f.tab)
    end
    for _,object in ipairs(f.historyObjects) do object:SetShown(browse) end
    if f.zoneView and not zones then f.zoneView:Hide() end
    if not browse then
        if f.levelGraph then f.levelGraph:Hide() end
        for _,button in ipairs(f.rows) do button:Hide() end
        if zones then
            if f.levelTracker then f.levelTracker:Hide() end
            PCS.RenderZoneTime(f)
            PCS.PutUI(f.footer,f.zoneView.showImported and
                "Imported snapshot. Its time is kept separate to avoid counting the same visits twice." or
                f.zoneView.hasEstimates and
                "Time by location is recorded per character. Recovered and estimated time are listed separately." or
                "Time by location is recorded per character. Recovered time is listed separately.")
        else
            PCS.PutUI(f.footer,"Level progress and played time are recorded per character.")
            PCS.RefreshLevelTracker(f)
        end
        return
    end
    if f.levelTracker then f.levelTracker:Hide() end
    local entries=Records()
    f.entries=entries
    local selected
    for _,r in ipairs(entries) do if r.level==f.selected then selected=r;break end end
    selected=selected or entries[1]
    f.selected=selected and selected.level
    for i,button in ipairs(f.rows) do
        local r=entries[f.offset+i]
        button.record=r
        button:SetShown(r~=nil)
        if r then
            PCS.PutUI(button.label,"Level "..PCS.FormatNumber(r.level))
            UpdateRowSummary(button,r)
            PCS.HighlightTrackerButton(button,r==selected)
        end
    end
    PCS.PutUI(f.page,#entries>0 and ("%d–%d / %d"):format(f.offset+1,math.min(f.offset+size,#entries),#entries) or "0 / 0")
    f.prev:SetEnabled(f.offset>0);f.next:SetEnabled(f.offset+size<#entries)
    PCS.PutUI(f.header,selected and ("Level "..PCS.FormatNumber(selected.level)) or "No level history yet")
    if selected then PCS.RefreshLevelHistoryGraph(f,selected) elseif f.levelGraph then f.levelGraph:Hide() end
    PCS.PutUI(f.footer,"Archived progress stays on the level where it was recorded.")
end

local function SidebarPlate(frame)
    local C=PCS.UI.C
    local bg=PCS.UI.Fill(frame,"BACKGROUND",C.surface,1)
    bg:SetPoint("TOPLEFT",frame,"TOPLEFT",12,-88)
    bg:SetSize(262,554)
    local parts={bg}
    local top=PCS.UI.Fill(frame,"BORDER",C.hairline,2)
    top:SetPoint("TOPLEFT",bg,"TOPLEFT",0,0);top:SetPoint("TOPRIGHT",bg,"TOPRIGHT",0,0);top:SetHeight(1)
    local bot=PCS.UI.Fill(frame,"BORDER",C.hairline,2)
    bot:SetPoint("BOTTOMLEFT",bg,"BOTTOMLEFT",0,0);bot:SetPoint("BOTTOMRIGHT",bg,"BOTTOMRIGHT",0,0);bot:SetHeight(1)
    local left=PCS.UI.Fill(frame,"BORDER",C.hairline,2)
    left:SetPoint("TOPLEFT",bg,"TOPLEFT",0,0);left:SetPoint("BOTTOMLEFT",bg,"BOTTOMLEFT",0,0);left:SetWidth(1)
    local right=PCS.UI.Fill(frame,"BORDER",C.hairline,2)
    right:SetPoint("TOPRIGHT",bg,"TOPRIGHT",0,0);right:SetPoint("BOTTOMRIGHT",bg,"BOTTOMRIGHT",0,0);right:SetWidth(1)
    parts[2],parts[3],parts[4],parts[5]=top,bot,left,right
    return {SetShown=function(_,shown) for _,tex in ipairs(parts) do tex:SetShown(shown) end end}
end

local function Create()
    local C=PCS.UI.C
    local f=CreateFrame("Frame","LevelTrackerDashboard",UIParent)
    f:SetSize(width,height);f:SetFrameStrata("DIALOG");f:SetClampedToScreen(true)
    if ArchmageX and ArchmageX.MakeToplevel then ArchmageX.MakeToplevel(f) elseif f.SetToplevel then f:SetToplevel(true) end
    f:SetScale(math.max(.5,math.min(1,(UIParent:GetWidth()-30)/width,(UIParent:GetHeight()-30)/height)))
    f:SetMovable(true);f:EnableMouse(true);f:RegisterForDrag("LeftButton")
    PCS.UIPanel(f,.98,{crown=true,corners=true,headerH=38,footerH=32,bandY=-42,bandH=34})
    local saved=PCS.history.window
    if type(saved)=="table" and points[saved.point] and points[saved.relativePoint] and PCS.Number(saved.x) and PCS.Number(saved.y) then
        f:SetPoint(saved.point,UIParent,saved.relativePoint,saved.x,saved.y)
    else f:SetPoint("CENTER",UIParent,"CENTER",0,0) end
    f:SetScript("OnDragStart",function(self) self:StartMoving() end)
    f:SetScript("OnDragStop",function(self)
        self:StopMovingOrSizing()
        local point,root,relativePoint,x,y=self:GetPoint(1)
        if (root==UIParent or root==nil) and points[point] and points[relativePoint] and PCS.Number(x) and PCS.Number(y) then
            PCS.history.window={point=point,relativePoint=relativePoint,x=x,y=y}
        end
    end)
    f.bodyWidth,f.detailLeft,f.detailWidth=width-32,290,width-306
    f.tab,f.offset,f.rows="trip",0,{}
    Text(f,"LEVEL TRACKER",14.5,46,-15,190)
    local pillBg=PCS.UI.Fill(f,"BORDER",C.accentPill,2)
    pillBg:SetPoint("TOPLEFT",f,"TOPLEFT",184,-14);pillBg:SetSize(56,18)
    local pillTop=PCS.UI.Fill(f,"BORDER",C.accentDim,3);pillTop:SetPoint("TOPLEFT",pillBg,"TOPLEFT",0,0);pillTop:SetPoint("TOPRIGHT",pillBg,"TOPRIGHT",0,0);pillTop:SetHeight(1)
    local pillBot=PCS.UI.Fill(f,"BORDER",C.accentDim,3);pillBot:SetPoint("BOTTOMLEFT",pillBg,"BOTTOMLEFT",0,0);pillBot:SetPoint("BOTTOMRIGHT",pillBg,"BOTTOMRIGHT",0,0);pillBot:SetHeight(1)
    local pillText=PCS.UIFont(f,"v"..PCS.version,9.5)
    pillText:SetPoint("CENTER",pillBg,"CENTER",0,0)
    f.versionText=pillText
    PCS.UI.OnTheme(function()
        pillBg:SetColorTexture(C.accentPill[1],C.accentPill[2],C.accentPill[3],C.accentPill[4])
        pillTop:SetColorTexture(C.accentDim[1],C.accentDim[2],C.accentDim[3],C.accentDim[4])
        pillBot:SetColorTexture(C.accentDim[1],C.accentDim[2],C.accentDim[3],C.accentDim[4])
    end)
    Button(f,"Export Data",width-150,-13,79,PCS.OpenPersonalStatsExport)
    local closeBtn=Button(f,"Close",width-65,-13,49,function() f:Hide() end)
    closeBtn:SetUIStyle("close")
    f.tripTab=Button(f,"Level Tracker",16,-49,98,function() f.tab="trip";PCS.RefreshHistory() end)
    f.historyTab=Button(f,"Level History",116,-49,98,function() f.tab="history";PCS.RefreshHistory() end)
    f.zonesTab=Button(f,"Zones",216,-49,60,function() f.tab="zones";PCS.RefreshHistory() end)
    f.tripTab:SetUIStyle("tab");f.historyTab:SetUIStyle("tab");f.zonesTab:SetUIStyle("tab")
    f.journeyButton=Button(f,"Journey View",288,-49,96,PCS.OpenJourneyReplay)
    f.journeyButton:SetUIStyle("accent")
    f.tripTab.tab,f.historyTab.tab,f.zonesTab.tab="trip","history","zones"
    local sidebarPlate=SidebarPlate(f)
    f.header=Text(f,"",16,f.detailLeft,-115,f.detailWidth)
    local listTitle=Text(f,"RECORDED LEVELS",10,18,-96,240);listTitle:SetTextColor(C.muted[1],C.muted[2],C.muted[3])
    f.footer=Text(f,"",10,16,-655,width-32);f.footer:SetTextColor(C.muted[1],C.muted[2],C.muted[3])
    local function Page(delta)
        f.offset=math.max(0,math.min(math.floor(math.max(0,#f.entries-1)/size)*size,f.offset+delta*size))
        PCS.RefreshHistory()
    end
    for i=1,size do
        local index=i
        local b=Button(f,"",16,-120-(i-1)*49,254,function()
            local record=f.rows[index].record
            if record then f.selected=record.level;PCS.RefreshHistory() end
        end)
        b:SetHeight(45)
        b.label:ClearAllPoints();b.label:SetPoint("TOPLEFT",b,"TOPLEFT",10,-5)
        b.sub=Text(b,"",10,10,-24,232);b.sub:SetTextColor(C.muted[1],C.muted[2],C.muted[3])
        CreateRowSummary(b)
        b:EnableMouseWheel(true);b:SetScript("OnMouseWheel",function(_,delta) Page(-delta) end)
        f.rows[i]=b
    end
    f.prev=Button(f,"<",16,-617,31,function() Page(-1) end)
    f.next=Button(f,">",239,-617,31,function() Page(1) end)
    f.page=Text(f,"",11,59,-622,170);f.page:SetJustifyH("CENTER")
    f.historyObjects={sidebarPlate,f.header,listTitle,f.prev,f.next,f.page}
    f:SetScript("OnHide",function(self)
        if self.levelTracker then self.levelTracker:Hide() end
        if self.levelGraph then self.levelGraph:Hide() end
        if self.zoneView then self.zoneView:Hide() end
    end)
    if UISpecialFrames then UISpecialFrames[#UISpecialFrames+1]="LevelTrackerDashboard" end
    PCS.historyWindow=f
    if PCS.SyncTheme then PCS.SyncTheme() end
    return f
end

function PCS.OpenHistory(tab)
    if not PCS.history then return end
    if not win then win=Create() end
    if tab then win.tab=tab=="levels" and "history" or tab end
    win:Show()
    if win.Raise then win:Raise() end
    PCS.PollHistory();PCS.RefreshHistory()
end

function PCS.OpenLatestLevelGraph()
    if not PCS.history then return end
    if not win then win=Create() end
    local entries=Records()
    local index=1
    for i,rec in ipairs(entries) do
        if rec.level~=PCS.history.activeLevel and rec.levelProgress then index=i;break end
    end
    win.selected=entries[index] and entries[index].level
    win.offset=math.floor((index-1)/size)*size
    PCS.OpenHistory("history")
end

local function Say(message)
    print("|cff8cdbffLevel Tracker:|r "..message)
end

local function Command(text)
    if not PCS.history then return end
    local cmd,arg=(text or ""):lower():match("^%s*(%S*)%s*(.-)%s*$")
    if cmd=="journey" or cmd=="replay" then PCS.OpenJourneyReplay()
    elseif cmd=="history" then PCS.OpenHistory("history")
    elseif cmd=="zones" then PCS.OpenHistory("zones")
    elseif cmd=="export" then PCS.OpenPersonalStatsExport()
    elseif cmd=="killcheck" then PCS.OpenJourneyKillReport()
    elseif cmd=="record" then
        if arg=="on" or arg=="off" then PCS.SetJourneyRecording(arg=="on")
        elseif arg~="" and arg~="status" then
            Say("Use /amxlt record on, /amxlt record off, or /amxlt record status.")
            return
        end
        Say("Journey location recording is "..(PCS.db.journeyReplayRecording and "on." or "off."))
    elseif cmd=="popout" then
        PCS.db.levelPopoutOpen=not PCS.db.levelPopoutOpen
        if PCS.db.levelPopoutOpen then PCS.RefreshLevelTrackerPopout()
        elseif PCS.levelTrackerPopout then PCS.levelTrackerPopout:Hide() end
    elseif cmd=="preview" or cmd=="previewendgame" then
        local target
        if arg=="on" then target=true
        elseif arg=="off" then target=false
        elseif arg=="status" then
            Say("Endgame preview is "..(PCS.levelEndgamePreview and "on." or "off."))
            return
        elseif arg~="" then
            Say("Use /amxlt preview [on|off|status].")
            return
        end
        local ok,result=PCS.SetEndgamePreview(target)
        if not ok then
            Say("Endgame preview is unavailable ("..tostring(result)..").")
            return
        end
        Say("Endgame preview is "..(result and "on." or "off."))
    elseif cmd=="estimate" or cmd=="earlier" then
        local data=PCS.ZoneTimeList()
        if arg=="status" then
            Say("Earlier zone time estimate is "..(data.applied and "on" or "off")..
                (data.earlier and data.earlier>0 and (" ("..PCS.FormatPlayedTime(data.earlier).." available).") or "."))
            return
        end
        local target
        if arg=="on" then target=true
        elseif arg=="off" then target=false
        elseif arg=="" or arg=="toggle" then target=not data.applied
        else
            Say("Use /amxlt estimate [on|off|status].")
            return
        end
        PCS.SetZoneTimeEstimate(target)
        if win and win.zoneView then win.zoneView.paintedAt=nil end
        if win and win:IsShown() then PCS.RefreshHistory() end
        local updated=PCS.ZoneTimeList()
        Say("Earlier zone time estimate "..(updated.applied and "applied." or "removed."))
    elseif cmd=="recover" or cmd=="recoverhistory" or cmd=="recover-history" then
        if cmd=="recover" and arg=="clear" then
            PCS.ClearJourneyRecovery(PCS.history)
            if PCS.RefreshJourneyReplay then PCS.RefreshJourneyReplay() end
            Say("Recovered Journey estimates cleared. Measured recording is unchanged.")
            return
        end
        PCS.PollHistory()
        local count,seconds=PCS.RecoverJourneyHistory(PCS.history)
        if PCS.RefreshJourneyReplay then PCS.RefreshJourneyReplay() end
        Say(count>0 and
            (count.." older history time range(s) recovered (~"..PCS.LevelTrackerDuration(seconds).."). Timed deaths are also checked.") or
            "No older timed history ranges found. Any older deaths with a saved location can still show their zone.")
    elseif cmd=="clearestimates" or cmd=="clear-estimates" or (cmd=="clear" and (arg=="" or arg=="estimates")) then
        PCS.ClearJourneyRecovery(PCS.history)
        if PCS.RefreshJourneyReplay then PCS.RefreshJourneyReplay() end
        Say("Recovered Journey estimates cleared. Measured recording is unchanged.")
    elseif cmd=="help" or cmd=="?" then
        Say("Commands: /amxlt [journey|history|zones|popout|export|killcheck|record on/off/status|recover|clearestimates|clear-estimates|estimate on/off/status|preview on/off/status]")
    else
        if win and win:IsShown() then win:Hide() else PCS.OpenHistory("trip") end
    end
end
SLASH_LEVELTRACKER1,SLASH_LEVELTRACKER2="/amxlt","/leveltracker"
SlashCmdList.LEVELTRACKER=Command
LevelTracker={
    Open=function(tab) PCS.OpenHistory(tab or "trip") end,
    Journey=function() PCS.OpenJourneyReplay() end,
    RecordMerchantMilestone=PCS.RecordMerchantMilestone,
    CaptureEventHistoryPoint=function() return PCS.CaptureEventHistoryPoint() end,
    ArchiveGameEvent=function(...) PCS.ArchiveGameEvent(...) end,
    ExportSnapshot=function()
        if PCS.db then PCS.PollHistory();PCS.FlushEventHistory();return PCS.db end
    end,
}
local function Register()
    if ArchmageX and type(ArchmageX.Register)=="function" then
        ArchmageX:Register("LevelTracker",{title="Level Tracker",alias="lt",core=true,version=PCS.version,icon="Interface\\AddOns\\ArchmageX\\Modules\\LevelTracker\\Icon",
            description="Leveling progress, Endgame, time by zone, popout, and Journey View.",
            open=function() PCS.OpenHistory("trip") end,settings=function() PCS.OpenHistory("trip") end,
            toggleLabel="Live popout",
            isEnabled=function() return PCS.db and PCS.db.levelPopoutOpen==true or false end,
            setEnabled=function(value)
                if not PCS.db then return end
                PCS.db.levelPopoutOpen=value==true
                if PCS.db.levelPopoutOpen then PCS.RefreshLevelTrackerPopout()
                elseif PCS.levelTrackerPopout then PCS.levelTrackerPopout:Hide() end
            end})
    end
    if PCS.SyncTheme then PCS.SyncTheme() end
end
Register()
local events=CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent",function(_,_,name) if name==ADDON or name=="ArchmageX" then Register() end end)
