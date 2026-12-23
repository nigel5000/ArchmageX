local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("PersonalCombatStats") or _AMX
local Font,Panel,Button,Put
local pageSize=10
local windowWidth,windowHeight,inset,scrollGutter=1175,680,16,26

function PCS.FormatPlayedTime(seconds)
    if not PCS.Number(seconds) then return "--" end
    seconds=math.floor(math.max(0,seconds))
    local days=math.floor(seconds/86400)
    return (days>0 and PCS.FormatNumber(days).."d " or "")..string.format("%dh %02dm %02ds",
        math.floor(seconds/3600)%24,math.floor(seconds/60)%60,seconds%60)
end

local function Text(parent,text,size,x,y,width,height)
    local fs=Font(parent,text,size)
    fs:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y);fs:SetWidth(width);fs:SetHeight(height or 16)
    fs:SetJustifyH("LEFT");fs:SetWordWrap(false)
    if fs.SetNonSpaceWrap then fs:SetNonSpaceWrap(false) end
    return fs
end

local function Entries(tab)
    local entries={}
    if tab=="sessions" then
        for i=#PCS.history.sessions,1,-1 do entries[#entries+1]=PCS.history.sessions[i] end
    elseif tab=="levels" then
        for level,scope in pairs(PCS.history.levels) do
            if PCS.Number(level) and type(scope)=="table" then entries[#entries+1]=scope end
        end
        table.sort(entries,function(a,b) return a.level>b.level end)
    end
    return entries
end

local function Page(delta)
    local frame=PCS.historyWindow
    local count=#frame.entries
    frame.offset=math.max(0,math.min(math.max(0,math.floor((count-1)/pageSize)*pageSize),frame.offset+delta*pageSize))
    PCS.RefreshHistory()
end

local function Scroll(delta)
    local frame=PCS.historyWindow
    local max=math.max(0,frame.content:GetHeight()-frame.scroll:GetHeight())
    frame.scroll:SetVerticalScroll(math.max(0,math.min(max,frame.scroll:GetVerticalScroll()-delta*50)))
    PCS.RefreshHistory()
end

local function ClearHistoryFailure(frame)
    frame.failedTab,frame.failureReport=nil,nil
    if frame.failurePanel then frame.failurePanel:Hide() end
end

local function SelectTab(tab,show)
    local frame=PCS.historyWindow
    frame.tab,frame.offset=tab,0
    ClearHistoryFailure(frame)
    if show then frame:Show() end
    frame.scroll:SetVerticalScroll(0)
    PCS.RefreshHistory()
end

local function CreateHistoryRow(frame,def)
    local C=PCS.UI.C
    local width=frame.detailWidth-24
    local valueStart=math.floor(width*.42)
    local row=CreateFrame("Frame",nil,frame.content);row.def=def;row:SetSize(width,24);row:EnableMouse(true)
    row.bg=PCS.UI.Fill(row,"BACKGROUND",C.card,0);row.bg:SetAllPoints(row);row.bg:SetAlpha(0.35)
    local rule=PCS.UI.Fill(row,"BORDER",C.hairline,0)
    rule:SetPoint("BOTTOMLEFT",row,"BOTTOMLEFT",0,0);rule:SetPoint("BOTTOMRIGHT",row,"BOTTOMRIGHT",0,0);rule:SetHeight(1)
    local icon=row:CreateTexture(nil,"ARTWORK");icon:SetSize(16,16);icon:SetPoint("LEFT",row,"LEFT",4,0)
    icon:SetTexture(def.iconPath or "Interface\\Icons\\"..def.icon)
    icon:SetTexCoord(0.08,0.92,0.08,0.92)
    row.label=Text(row,PCS.RowName(def),11,26,-4,valueStart-30,18)
    row.value=Text(row,"--",12,valueStart,-4,width-valueStart-36,18);row.value:SetJustifyH("RIGHT")
    row.favorite=Button(row,"+",24,function() PCS.ToggleStatFavorite(def.id) end)
    row.favorite:SetPoint("RIGHT",row,"RIGHT",-2,0);row.favorite:SetHeight(18)
    if row.value.SetMaxLines then row.value:SetMaxLines(1) end
    row:SetScript("OnEnter",function(self)
        self.bg:SetColorTexture(unpack(C.cardHover));self.bg:SetAlpha(0.95)
        if not frame.selected or not GameTooltip or PCS.Read(GameTooltip.IsForbidden,GameTooltip)~=false then return end
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT");GameTooltip:SetText(PCS.RowName(self.def),1,0.82,0)
        GameTooltip:AddLine("Values belong to the selected history view. Hit and critical rates use its combined counts. All live rows are recorded here, including hidden rows.",1,1,1,true)
        if self.def.id=="healthPer5" or self.def.id=="manaPer5" then
            GameTooltip:AddLine("Latest/end regeneration snapshot, not a sum or average over the period.",0.65,0.85,1,true)
            local availability=PCS.RegenerationAvailabilityReason(self.def.id,frame.selected)
            if availability then GameTooltip:AddLine("Reading unavailable: "..availability,0.72,0.72,0.72,true) end
            if frame.selected.regeneration.basis=="active" then
                GameTooltip:AddLine(PCS.RegenerationDetail(self.def.id,frame.selected.regeneration[self.def.id]),0.65,0.85,1,true)
            else GameTooltip:AddLine("This older snapshot saved the normal rate before active-state selection was added.",0.65,0.85,1,true) end
        elseif self.def.id=="timeToLevel" then
            GameTooltip:AddLine("Latest/end next-level estimate using this view's XP rate; completed levels show zero.",0.65,0.85,1,true)
        elseif self.def.id=="goldPerHour" or self.def.id=="xpPerHour" then
            GameTooltip:AddLine("Uses this view's monitored online time. Cumulative clocks continue through live resets; logged-out time is excluded.",0.65,0.85,1,true)
            if self.def.id=="goldPerHour" then
                GameTooltip:AddLine("Active views refresh every 10 seconds. Saved sessions and completed levels use their final totals/time.",0.65,0.85,1,true)
            end
        elseif self.def.id=="distance" then GameTooltip:AddLine(PCS.DistanceDetail(frame.selected),0.65,0.85,1,true)
        elseif self.def.id=="goldEarned" and PCS.db.excludeUncategorizedIncome then
            GameTooltip:AddLine(PCS.MoneyDetail(self.def.id,frame.selected),.65,.85,1,true)
        elseif self.def.catalog then GameTooltip:AddLine(PCS.CatalogDetail(self.def.id,frame.selected),0.65,0.85,1,true)
        else GameTooltip:AddLine(self.def.help:gsub("since Reset stats","in this view"):gsub("since Reset","in this view"),0.65,0.85,1,true) end
        if self.def.id=="kills" and frame.selected.killXPRecovered then
            GameTooltip:AddLine("Includes a minimum recovered from saved kill XP markers. Earlier kills with no saved credit could not be recovered.",0.65,0.85,1,true)
        end
        local reason=PCS.HistoryDesyncReason(frame.selected,self.def.id)
        if reason then
            local r,g,b=PCS.DesyncTextColor(reason)
            local pending=PCS.VerificationPending and PCS.VerificationPending(self.def.id,frame.selected)
            GameTooltip:AddLine((pending and "Pending Verification: " or "Desynced: ")..reason,r,g,b,true)
        end
        GameTooltip:AddLine("Click for the by-level breakdown."..(self.def.catalog and " Right-click for the detailed report." or ""),.65,.85,1,true)
        GameTooltip:Show()
    end)
    row:SetScript("OnMouseUp",function(self,button)
        if not frame.selected then return end
        if button=="LeftButton" then PCS.OpenStatBreakdown(self.def.id,frame.selected)
        elseif button=="RightButton" and self.def.catalog then PCS.ShowCatalogReport(self.def.id,frame.selected) end
    end)
    row:SetScript("OnLeave",function(self)
        self.bg:SetColorTexture(unpack(PCS.UI.C.card));self.bg:SetAlpha(0.35)
        if GameTooltip then GameTooltip:Hide() end
    end)
    row:EnableMouseWheel(true);row:SetScript("OnMouseWheel",function(_,delta) Scroll(delta) end)
    frame.rows[def.id]=row
    return row
end

local function PaintHistory(frame)
    local C=PCS.UI.C
    local history=PCS.history
    if frame.highlightedTab~=frame.tab then
        for tab,button in pairs(frame.tabs) do
            button.active=(tab==frame.tab)
            button:PaintState()
        end
        frame.highlightedTab=frame.tab
    end
    Put(frame.liveButton.label,PCS.liveVisible and "Hide Live Tracker" or "Show Live Tracker")
    local zones=frame.tab=="zones"
    local configuration=frame.tab=="layout" or frame.tab=="settings"
    local mode=zones and "zones" or configuration and "configuration" or "history"
    if frame.mode~=mode then
        frame.mode=mode
        for _,widget in ipairs(frame.historyWidgets) do
            if mode=="history" then widget:Show() else widget:Hide() end
        end
    end
    local byLevel=frame.tab=="levels"
    local favorites=frame.tab=="favorites"
    frame.scroll:SetShown(mode=="history")
    frame.filterButton:SetShown(mode=="history" and not favorites)
    frame.popoutFavorites:SetShown(favorites)
    if configuration then PCS.BuildCatalogTabs(frame,frame.tab) end
    if frame.layout then
        if frame.tab=="layout" then frame.layout:Show() else frame.layout:Hide() end
    end
    if frame.settings then
        if frame.tab=="settings" then frame.settings:Show() else frame.settings:Hide() end
    end
    if not zones and frame.zoneView then frame.zoneView:Hide() end
    if zones then
        for _,button in ipairs(frame.selectors) do button:Hide() end
        frame.selected=nil
        Put(frame.footer,"Recovered time comes from old dungeon, raid and PvP spans. ~ means the name was inferred from bosses. New time excludes loading and logout.")
        PCS.RenderZoneTime(frame)
        return
    end
    if configuration then
        for _,button in ipairs(frame.selectors) do button:Hide() end
        frame.selected=nil
        Put(frame.footer,frame.tab=="layout" and "Visibility changes only the live window. All available stats keep recording. Search or choose a category; Up/Down changes row order." or
            "Settings save per character. Reset saves the live session first; cumulative and level records are kept.")
        PCS.RefreshCatalogTabs();return
    end
    -- Rebuild the selector only when its contents change. A growing history
    -- never creates an unbounded set of UI frames.
    local key=frame.tab..":"..#history.sessions..":"..tostring(history.activeLevel)
    if frame.entryKey~=key then frame.entries=Entries(frame.tab);frame.entryKey=key end
    local entries=frame.entries
    local selected
    if frame.tab=="cumulative" or favorites then selected=history.cumulative
    else
        local wanted=frame.selection[frame.tab]
        for _,scope in ipairs(entries) do if (scope.id or scope.level)==wanted then selected=scope;break end end
        if not selected then selected=entries[1] end
        if selected then frame.selection[frame.tab]=selected.id or selected.level end
    end
    frame.selected=selected
    local browse=frame.tab=="levels" or frame.tab=="sessions"
    for i,button in ipairs(frame.selectors) do
        local scope=entries[frame.offset+i]
        button.entry=scope
        if browse and scope then
            local first,second
            if frame.tab=="sessions" then
                first=PCS.FormatTimestamp(scope.started)
                second="to "..PCS.FormatTimestamp(scope.ended)
            else
                first="Level "..PCS.FormatNumber(scope.level)
                second=scope.level==history.activeLevel and "Current Level" or "Completed Level"
            end
            Put(button.first,first);Put(button.second,second)
            local on=scope==selected
            button.selected=on
            button.bg:SetColorTexture(unpack(on and C.accentPill or C.card))
            if button.border then button.border:SetColor(on and C.accentSoft or C.hairline) end
            if button.accentBar then button.accentBar:SetColorTexture(unpack(C.accentBright));button.accentBar:SetShown(on) end
            button:Show()
        else button:Hide() end
    end
    if browse then
        frame.previous:Show();frame.next:Show();frame.page:Show();frame.overview:Hide()
        frame.previous:SetEnabled(frame.offset>0);frame.next:SetEnabled(frame.offset+pageSize<#entries)
        Put(frame.page,#entries>0 and PCS.FormatNumber(frame.offset+1).."-"..PCS.FormatNumber(math.min(#entries,frame.offset+pageSize)).." / "..PCS.FormatNumber(#entries) or "0 / 0")
    else
        frame.previous:Hide();frame.next:Hide();frame.page:Hide();frame.overview:Show()
        local levels=0;for _ in pairs(history.levels) do levels=levels+1 end
        Put(frame.overview,"Every Live Session\n\nResets keep these totals.\n\nSaved Sessions: "..PCS.FormatNumber(#history.sessions)..
            "\nRecorded Levels: "..PCS.FormatNumber(levels).."\n\nSelect Reset History to review\na session, or By Level to see\nyour progression.")
    end
    local empty=not selected
    if empty then
        Put(frame.scopeTitle,byLevel and "No Levels Recorded" or "No Saved Sessions")
        Put(frame.subtitle,byLevel and "" or "Confirm a live Reset to save your first session here.")
        Put(frame.note,"")
    elseif frame.tab=="cumulative" or favorites then
        Put(frame.scopeTitle,favorites and "Favorites" or "Cumulative")
        Put(frame.subtitle,PCS.FormatTimestamp(selected.started).."  to  Present")
        Put(frame.note,"All recorded stats, including the current live session.")
    elseif frame.tab=="sessions" then
        Put(frame.scopeTitle,"Session "..PCS.FormatNumber(selected.id))
        Put(frame.subtitle,PCS.FormatTimestamp(selected.started).."  to  "..PCS.FormatTimestamp(selected.ended))
        local resetDef=selected.autoResetStat and PCS.rowDefinitions[selected.autoResetStat]
        Put(frame.note,"Observed Time Online: "..PCS.FormatPlayedTime(selected.elapsed)..
            (selected.autoReset and " | Auto-Reset: "..(resetDef and PCS.RowName(resetDef) or "Data Desync") or ""))
    else
        Put(frame.scopeTitle,"Level "..PCS.FormatNumber(selected.level))
        Put(frame.subtitle,"Time at Level: "..PCS.FormatPlayedTime(selected.played))
        Put(frame.note,selected.partialTime and "Observed game time; an exact played-time report is not available yet." or
            selected.nativeTime and "Game played time. Logged-out time is excluded." or "Game time recorded from the start of this level.")
    end
    local top=frame.scroll:GetVerticalScroll()
    local viewH=frame.scroll:GetHeight() or 462
    local bottom=top+viewH
    local y=0
    for _,id in ipairs(PCS.db.order) do
        local row=frame.rows[id]
        local def=PCS.rowDefinitions[id]
        if selected and ((favorites and PCS.db.favorites[id]) or
            (not favorites and (not frame.categoryFilter or def.category==frame.categoryFilter))) then
            local visible=y+25>=top and y<=bottom
            if visible then
                row=row or CreateHistoryRow(frame,def)
                if row.layoutY~=y then row:SetPoint("TOPLEFT",frame.content,"TOPLEFT",0,-y);row.layoutY=y end
                row:Show()
                Put(row.label,PCS.RowName(def));Put(row.value,PCS.StatValue(id,selected))
                Put(row.favorite.label,PCS.db.favorites[id] and "-" or "+")
                row.favorite.label:SetTextColor(PCS.db.favorites[id] and 1 or .65,.79,.49)
                local reason=PCS.HistoryDesyncReason(selected,id)
                row.value:SetTextColor(PCS.DesyncTextColor(reason))
            elseif row then row:Hide() end
            y=y+25
        elseif row then row:Hide() end
    end
    if favorites and y==0 then Put(frame.note,"Use the + beside a stat in Cumulative, Reset History or By Level to add it here.") end
    frame.content:SetHeight(math.max(1,y))
    local max=math.max(0,y-(frame.scroll:GetHeight() or 462))
    if frame.scroll:GetVerticalScroll()>max then frame.scroll:SetVerticalScroll(max) end
    local footer
    if frame.tab=="sessions" then
        footer="Saved per character. Regen and next-level estimates are end snapshots; delayed native checks can still correct this session."
    elseif frame.tab=="levels" then
        footer=selected and selected.partialStats and "Stat tracking began partway through this level. Earlier stats cannot be reconstructed. Rates use monitored online time." or
            "Saved per character. Time at Level continues at the level cap. Rates use monitored online time; regen is the latest snapshot."
    else footer="Click a stat for its by-level chart. Use + or - to add or remove a favorite. Yellow values indicate incomplete tracking." end
    Put(frame.footer,footer)
end

local function PaintSelectedHistory() PaintHistory(PCS.historyWindow) end

local function CaptureHistoryError(message)
    if not PCS.Public(message) or type(message)~="string" then message="Unknown dashboard error" end
    local stack=PCS.Read(debugstack,2,12,0)
    if not stack and type(debug)=="table" then stack=PCS.Read(debug.traceback,"",2) end
    return stack and message.."\n"..stack or message
end

local function ShowHistoryFailure(frame,report)
    frame.failedTab,frame.failureReport=frame.tab,report
    frame.mode,frame.selected=nil,nil
    for _,widget in ipairs(frame.historyWidgets) do pcall(widget.Hide,widget) end
    for _,button in ipairs(frame.selectors) do button:Hide() end
    if frame.layout then pcall(frame.layout.Hide,frame.layout) end
    if frame.settings then pcall(frame.settings.Hide,frame.settings) end
    if frame.zoneView then pcall(frame.zoneView.Hide,frame.zoneView) end
    local panel=frame.failurePanel
    if not panel then
        panel=CreateFrame("Frame",nil,frame)
        panel:SetSize(frame.bodyWidth,106);panel:SetPoint("TOPLEFT",frame,"TOPLEFT",inset,-116);Panel(panel,.97)
        Text(panel,"This view couldn't load",14,14,-9,frame.bodyWidth-28,20)
        Text(panel,"Try again or switch tabs. Copy the error report if this keeps happening.",11,14,-35,frame.bodyWidth-28)
        panel.retry=Button(panel,"Try Again",94,function() ClearHistoryFailure(frame);PCS.RefreshHistory() end)
        panel.retry:SetPoint("TOPLEFT",panel,"TOPLEFT",14,-65)
        panel.copy=Button(panel,"Copy Error",104,function() PCS.ShowReport(frame.failureReport,"Dashboard Error Report") end)
        panel.copy:SetPoint("LEFT",panel.retry,"RIGHT",8,0)
        frame.failurePanel=panel
    end
    Put(frame.footer,"")
    panel:Show()
end

function PCS.RefreshHistory()
    local frame=PCS.historyWindow
    if not frame or not frame.built or frame.refreshing or not frame:IsShown() or not PCS.history or
        not frame.tab or frame.failedTab==frame.tab then return end
    -- A draw can trigger a scroll callback. Keep the re-entry guard, but
    -- always release it even when a widget fails to build or render.
    frame.refreshing=true
    local ok,first=xpcall(PaintSelectedHistory,CaptureHistoryError)
    frame.refreshing=false
    if not ok then ShowHistoryFailure(frame,"Personal Combat Stats "..PCS.version.." dashboard error\nTab: "..frame.tab.."\n\n"..first) end
end

local function CreateHistory()
    PCS.SyncTheme()
    local UI=PCS.UI
    local C=UI.C
    Font,Panel,Button,Put=PCS.UIFont,PCS.UIPanel,PCS.UIButton,PCS.PutUI
    local frame=CreateFrame("Frame","PersonalCombatStatsHistory",UIParent)
    frame:Hide()
    frame.bodyWidth,frame.scrollGutter=windowWidth-2*inset,scrollGutter
    local detailLeft=294
    local detailWidth=windowWidth-detailLeft-inset-scrollGutter
    frame.detailLeft,frame.detailWidth=detailLeft,detailWidth
    frame:SetSize(windowWidth,windowHeight);frame:SetFrameStrata("DIALOG");frame:SetClampedToScreen(true)
    if ArchmageX and ArchmageX.MakeToplevel then ArchmageX.MakeToplevel(frame) elseif frame.SetToplevel then frame:SetToplevel(true) end
    frame:SetScale(math.max(0.5,math.min(1,(UIParent:GetWidth()-30)/windowWidth,(UIParent:GetHeight()-30)/windowHeight)))
    frame:SetMovable(true);frame:EnableMouse(true);frame:RegisterForDrag("LeftButton")
    Panel(frame,0.98,{crown=true,corners=true,headerH=38,bandY=-42,bandH=34,footerH=30})
    local position=PCS.history.window
    local points={TOPLEFT=true,TOP=true,TOPRIGHT=true,LEFT=true,CENTER=true,RIGHT=true,BOTTOMLEFT=true,BOTTOM=true,BOTTOMRIGHT=true}
    if type(position)=="table" and points[position.point] and points[position.relativePoint] and PCS.Number(position.x) and PCS.Number(position.y) then
        frame:SetPoint(position.point,UIParent,position.relativePoint,position.x,position.y)
    else frame:SetPoint("CENTER",UIParent,"CENTER",0,0) end
    frame:SetScript("OnDragStart",function(self) self:StartMoving() end)
    frame:SetScript("OnDragStop",function(self)
        self:StopMovingOrSizing()
        local point,relative,relativePoint,x,y=self:GetPoint(1)
        if (relative==UIParent or relative==nil) and points[point] and points[relativePoint] and PCS.Number(x) and PCS.Number(y) then
            PCS.history.window={point=point,relativePoint=relativePoint,x=x,y=y}
        end
    end)
    frame.title=Text(frame,"PERSONAL STATS",14.5,inset+30,-13,180,20)
    local pill=CreateFrame("Frame",nil,frame);pill:SetSize(56,18);pill:SetPoint("LEFT",frame.title,"RIGHT",-20,0)
    pill.bg=UI.Fill(pill,"BACKGROUND",C.accentPill);pill.bg:SetAllPoints(pill)
    pill.border=UI.Border(pill,C.accentDim,1,"BORDER",0)
    frame.versionText=Font(pill,"v"..PCS.version,10);frame.versionText:SetPoint("CENTER");frame.versionText:SetTextColor(unpack(C.accentBright))
    UI.OnTheme(function()
        pill.bg:SetColorTexture(unpack(C.accentPill));pill.border:SetColor(C.accentDim)
        frame.versionText:SetTextColor(unpack(C.accentBright))
    end)
    local close=Button(frame,"X",26,function() frame:Hide() end,"close")
    close:SetPoint("TOPRIGHT",frame,"TOPRIGHT",-14,-12);close:SetHeight(22)
    frame.liveButton=Button(frame,"Show Live Tracker",145,function()
        local show=not PCS.liveVisible
        if show then frame:Hide() end
        PCS.SetLiveVisible(show)
    end,"accent")
    frame.liveButton:SetHeight(22);frame.liveButton:SetPoint("RIGHT",close,"LEFT",-8,0)
    frame:SetScript("OnHide",function(self)
        if self.zoneView then self.zoneView:Hide() end
        if PCS.statBreakdown then PCS.statBreakdown:Hide() end
    end)
    frame.tabs={};frame.selection={};frame.offset=0;frame.entries={}
    local tabs={{"cumulative","Cumulative"},{"favorites","Favorites"},{"sessions","Reset History"},{"levels","By Level"},{"zones","Zones"},{"layout","Live Layout"},{"settings","Settings"}}
    local tabGap=8
    local tabWidth=(frame.bodyWidth-(#tabs-1)*tabGap)/#tabs
    for i,def in ipairs(tabs) do
        local tab=def[1]
        local button=Button(frame,def[2],tabWidth,function() SelectTab(tab) end,"tab")
        button:SetHeight(24);button:SetPoint("TOPLEFT",frame,"TOPLEFT",inset+(i-1)*(tabWidth+tabGap),-47)
        frame.tabs[tab]=button
    end
    local sidebarPlate=CreateFrame("Frame",nil,frame)
    sidebarPlate:SetSize(268,554);sidebarPlate:SetPoint("TOPLEFT",frame,"TOPLEFT",12,-84)
    UI.Fill(sidebarPlate,"BACKGROUND",C.surface,0):SetAllPoints(sidebarPlate)
    UI.Border(sidebarPlate,C.hairline,1,"BORDER",0)
    frame.sidebarPlate=sidebarPlate
    frame.selectorsTitle=Text(frame,"SAVED RECORDS",10,20,-90,246)
    frame.selectorsTitle:SetTextColor(unpack(C.muted))
    frame.selectors={}
    for i=1,pageSize do
        local button=CreateFrame("Button",nil,frame)
        button:SetSize(252,47);button:SetPoint("TOPLEFT",frame,"TOPLEFT",20,-110-(i-1)*49)
        button.bg=UI.Fill(button,"BACKGROUND",C.card);button.bg:SetAllPoints(button)
        button.border=UI.Border(button,C.hairline,1,"BORDER",0)
        button.accentBar=UI.Fill(button,"OVERLAY",C.accentBright)
        button.accentBar:SetPoint("TOPLEFT",1,-1);button.accentBar:SetPoint("BOTTOMLEFT",1,1);button.accentBar:SetWidth(2);button.accentBar:Hide()
        button.first=Text(button,"",11,10,-6,232,16)
        button.second=Text(button,"",10,10,-25,232,16);button.second:SetTextColor(unpack(C.muted))
        button:SetScript("OnEnter",function(self)
            if not self.selected then self.bg:SetColorTexture(unpack(C.cardHover));self.border:SetColor(C.border) end
        end)
        button:SetScript("OnLeave",function(self)
            self.bg:SetColorTexture(unpack(self.selected and C.accentPill or C.card))
            self.border:SetColor(self.selected and C.accentSoft or C.hairline)
        end)
        button:SetScript("OnClick",function(self)
            if not self.entry then return end
            frame.selection[frame.tab]=self.entry.id or self.entry.level
            frame.scroll:SetVerticalScroll(0);PCS.RefreshHistory()
        end)
        button:EnableMouseWheel(true);button:SetScript("OnMouseWheel",function(_,delta) Page(-delta) end)
        UI.OnTheme(function()
            if button.selected then
                button.bg:SetColorTexture(unpack(C.accentPill))
                button.border:SetColor(C.accentSoft)
                button.accentBar:SetColorTexture(unpack(C.accentBright))
            end
        end)
        frame.selectors[i]=button
    end
    frame.previous=Button(frame,"<",28,function() Page(-1) end);frame.previous:SetPoint("TOPLEFT",frame,"TOPLEFT",20,-612)
    frame.next=Button(frame,">",28,function() Page(1) end);frame.next:SetPoint("TOPLEFT",frame,"TOPLEFT",244,-612)
    frame.page=Text(frame,"",11,56,-613,180);frame.page:SetJustifyH("CENTER")
    frame.overview=Text(frame,"",11,24,-121,230,330);frame.overview:SetTextColor(unpack(C.muted))
    local filterWidth=215
    local filterX=detailLeft+detailWidth-filterWidth
    frame.scopeTitle=Text(frame,"",14,detailLeft,-90,filterX-detailLeft-15,20)
    frame.filterButton=Button(frame,"",filterWidth,function()
        local nextIndex=1
        for i,category in ipairs(PCS.categories) do if category.id==frame.categoryFilter then nextIndex=i+1;break end end
        frame.categoryFilter=PCS.categories[nextIndex] and PCS.categories[nextIndex].id or nil
        PCS.PutUI(frame.filterButton.caption,frame.categoryFilter and PCS.categoryNames[frame.categoryFilter].." >" or "All Categories >")
        frame.scroll:SetVerticalScroll(0);PCS.RefreshHistory()
    end)
    frame.filterButton:SetPoint("TOPLEFT",frame,"TOPLEFT",filterX,-90)
    frame.popoutFavorites=Button(frame,"Pop Out Favorites",filterWidth,function()
        frame:Hide()
        PCS.SetLiveVisible(true,true)
    end,"accent")
    frame.popoutFavorites:SetPoint("TOPLEFT",frame,"TOPLEFT",filterX,-90)
    frame.filterButton.caption=Font(frame.filterButton,"All Categories >",10)
    frame.filterButton.caption:SetPoint("CENTER",frame.filterButton,"CENTER",0,0)
    frame.filterButton.caption:SetWidth(filterWidth-10);frame.filterButton.caption:SetWordWrap(false)
    frame.subtitle=Text(frame,"",11,detailLeft,-116,detailWidth,18);frame.subtitle:SetTextColor(unpack(C.text))
    frame.note=Text(frame,"",10,detailLeft,-139,detailWidth,18);frame.note:SetTextColor(unpack(C.muted))
    local scroll, _, well = UI.ScrollWell(frame, detailWidth - 16, 462, function() PCS.RefreshHistory() end, 4, 4)
    well:SetPoint("TOPLEFT",frame,"TOPLEFT",detailLeft,-164)
    frame.scroll=scroll
    frame.scroll:EnableMouseWheel(true);frame.scroll:SetScript("OnMouseWheel",function(_,delta) Scroll(delta) end)
    frame.content=CreateFrame("Frame",nil,frame.scroll);frame.content:SetSize(detailWidth-24,600);frame.scroll:SetScrollChild(frame.content)
    frame.rows={}
    frame.footer=Text(frame,"",10,inset,-652,frame.bodyWidth,18);frame.footer:SetTextColor(unpack(C.muted))
    frame.historyWidgets={frame.sidebarPlate,frame.selectorsTitle,frame.scopeTitle,frame.subtitle,frame.note,frame.scroll,frame.overview,frame.previous,frame.next,frame.page,frame.filterButton,frame.popoutFavorites}
    PCS.BuildCatalogTabs(frame)
    frame.built=true
    if type(UISpecialFrames)=="table" then table.insert(UISpecialFrames,"PersonalCombatStatsHistory") end
    PCS.historyWindow=frame
end

function PCS.ToggleHistory()
    local frame=PCS.historyWindow
    if frame and frame:IsShown() then frame:Hide() else PCS.OpenHistory() end
end

function PCS.OpenHistory(tab)
    if not PCS.history then return end
    if not PCS.historyWindow then CreateHistory() end
    SelectTab(tab or PCS.historyWindow.tab or "cumulative",true);PCS.RefreshUI()
end
