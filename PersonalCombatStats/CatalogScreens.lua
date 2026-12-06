local _, PCS = ...
local Font,Button,Put
local function Text(parent,text,size,x,y,width,height)
    local value=Font(parent,text,size);value:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y)
    value:SetWidth(width);value:SetHeight(height or 18);value:SetJustifyH("LEFT");value:SetWordWrap(false)
    return value
end
local function Check(parent,label,x,y,get,set)
    return PCS.UI.CheckBox(parent,label,x,y,get,set,550)
end
local function Scroll(parent,x,y,width,height,onScroll)
    local scroll, _, well = PCS.UI.ScrollWell(parent, width - 20, height - 8, onScroll, 4, 4)
    well:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y)
    local content=CreateFrame("Frame",nil,scroll);content:SetSize(width-24,1);scroll:SetScrollChild(content)
    scroll.content=content;scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel",function(self,delta)
        local maximum=math.max(0,content:GetHeight()-self:GetHeight())
        self:SetVerticalScroll(math.max(0,math.min(maximum,self:GetVerticalScroll()-delta*56)))
        if self.refresh then self.refresh() end
    end)
    return scroll,content
end
function PCS.MoveCatalogRow(id,direction,category)
    if category=="all" then return PCS.MoveRow(id,direction) end
    local order=PCS.db.order
    for index,value in ipairs(order) do
        if value==id then
            local nextIndex=index+direction
            while nextIndex>=1 and nextIndex<=#order do
                if PCS.rowDefinitions[order[nextIndex]].category==category then
                    order[index],order[nextIndex]=order[nextIndex],order[index];PCS.RefreshUI();return true
                end
                nextIndex=nextIndex+direction
            end
            return false
        end
    end
end
function PCS.SetCategoryVisible(category,visible)
    for _,def in ipairs(PCS.rows) do if category=="all" or def.category==category then PCS.db.rows[def.id]=visible end end
    PCS.RefreshUI()
end
function PCS.MoveCategory(category,direction)
    local order=PCS.db.categoryOrder
    for i,id in ipairs(order) do
        if id==category then
            local target=i+direction;if target<1 or target>#order then return end
            order[i],order[target]=order[target],order[i]
            local nextOrder={}
            for _,cat in ipairs(order) do
                for _,row in ipairs(PCS.db.order) do if PCS.rowDefinitions[row].category==cat then nextOrder[#nextOrder+1]=row end end
            end
            PCS.db.order=nextOrder;PCS.RefreshUI();return
        end
    end
end
local function RowTooltip(self)
    if not self.def or not GameTooltip or PCS.Read(GameTooltip.IsForbidden,GameTooltip)~=false then return end
    GameTooltip:SetOwner(self,"ANCHOR_RIGHT");GameTooltip:SetText(PCS.RowName(self.def),1,0.82,0)
    GameTooltip:AddLine(self.def.help,1,1,1,true)
    local availability=PCS.RegenerationAvailabilityReason(self.def.id)
    if availability then GameTooltip:AddLine("Temporarily unavailable: "..availability,0.72,0.72,0.72,true) end
    local reason=PCS.RowDesyncReason(self.def.id)
    if reason then
        local r,g,b=PCS.DesyncTextColor(reason)
        GameTooltip:AddLine(reason,r,g,b,true)
    end
    GameTooltip:Show()
end
function PCS.RefreshLayout()
    local frame=PCS.historyWindow;local panel=frame and frame.layout
    if not panel or not panel:IsShown() or panel.updating then return end
    panel.updating=true
    local query=panel.search.GetText and panel.search:GetText() or ""
    query=PCS.CatalogText(query) and query:lower() or ""
    local entries={};local enabled,excluded=0,0
    for _,id in ipairs(PCS.db.order) do
        local def=PCS.rowDefinitions[id]
        if (panel.category=="all" or def.category==panel.category) and (query=="" or def.name:lower():find(query,1,true)) then
            entries[#entries+1]=def;if PCS.db.rows[id] then enabled=enabled+1 end
            if PCS.db.feedHidden[id] then excluded=excluded+1 end
        end
    end
    panel.entries=entries;panel.controls={}
    Put(panel.count,PCS.FormatNumber(enabled).." / "..PCS.FormatNumber(#entries).." in Normal Live View | "..PCS.FormatNumber(excluded).." Hidden from Scrolling")
    panel.modeBox:SetChecked(PCS.db.scrollingMode)
    panel.content:SetHeight(math.max(1,#entries*46))
    local maximum=math.max(0,panel.content:GetHeight()-panel.scroll:GetHeight())
    if panel.scroll:GetVerticalScroll()>maximum then panel.scroll:SetVerticalScroll(maximum) end
    local first=math.floor(panel.scroll:GetVerticalScroll()/46)+1
    for i,row in ipairs(panel.pool) do
        local index=first+i-1;local def=entries[index]
        row.def=def
        if def then
            row:ClearAllPoints();row:SetPoint("TOPLEFT",panel.content,"TOPLEFT",0,-(index-1)*46);row:Show()
            row.box:SetChecked(PCS.db.rows[def.id]);Put(row.label,(def.parent and "  " or "")..PCS.RowName(def))
            row.feedBox:SetChecked(PCS.db.feedHidden[def.id]==true)
            local reason=PCS.RowDesyncReason(def.id)
            local availability=PCS.RegenerationAvailabilityReason(def.id)
            Put(row.state,availability and "Unavailable" or reason and "Check Source" or "Tracking")
            if availability then row.state:SetTextColor(0.72,0.72,0.72)
            elseif reason then row.state:SetTextColor(PCS.DesyncTextColor(reason))
            else row.state:SetTextColor(0.55,0.8,0.55) end
            row.up:SetEnabled(index>1);row.down:SetEnabled(index<#entries)
            panel.controls[def.id]=row
        else row:Hide() end
    end
    for index,button in ipairs(panel.categoryButtons) do
        local id=index==1 and "all" or PCS.db.categoryOrder[index-1]
        button.category=id
        local name=id=="all" and "All Stats" or PCS.categoryNames[id]
        Put(button.label,name);button.active=(panel.category==id);button:PaintState()
    end
    panel.updating=false
end
local function BuildLayout(frame)
    local UI=PCS.UI
    local C=UI.C
    local panel=CreateFrame("Frame",nil,frame);frame.layout=panel
    local listX=264
    local listWidth=frame.bodyWidth-listX-frame.scrollGutter
    panel:SetPoint("TOPLEFT",frame,"TOPLEFT",16,-88);panel:SetSize(frame.bodyWidth,566);panel.category="all"
    panel.categoryButtons={};panel.pool={}
    for i=1,#PCS.categories+1 do
        local button=Button(panel,"",235,function(self)
            panel.category=self.category;panel.scroll:SetVerticalScroll(0);PCS.RefreshLayout()
        end)
        button:SetHeight(27);button:SetPoint("TOPLEFT",panel,"TOPLEFT",0,-(i-1)*29)
        button.label:ClearAllPoints();button.label:SetPoint("LEFT",button,"LEFT",10,0);button.label:SetWidth(218);button.label:SetJustifyH("LEFT");button.label:SetWordWrap(false)
        panel.categoryButtons[i]=button
    end
    local searchX,clearX=listX+8,listX+listWidth-50
    local search, searchWell=UI.StyleEditBox(panel, clearX-searchX-14, 24, 12)
    searchWell:SetPoint("TOPLEFT",panel,"TOPLEFT",searchX,-1)
    panel.search=search
    search:SetText("")
    search:SetScript("OnTextChanged",function() panel.scroll:SetVerticalScroll(0);PCS.RefreshLayout() end)
    search:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    Text(panel,"Search Stats",10,searchX,-29,150):SetTextColor(unpack(C.muted))
    panel.modeBox=Check(panel,"Live Scrolling Mode",listX+listWidth-228,-25,function() return PCS.db.scrollingMode end,PCS.SetScrollingMode)
    panel.modeBox.label:SetWidth(202)
    local clear=Button(panel,"Clear",50,function() search:SetText("");PCS.RefreshLayout() end);clear:SetPoint("TOPLEFT",panel,"TOPLEFT",clearX,-2)
    panel.count=Text(panel,"",10,searchX,-51,listWidth-8);panel.count:SetTextColor(unpack(C.muted))
    panel.scroll,panel.content=Scroll(panel,listX,-77,listWidth,420,function() PCS.RefreshLayout() end)
    panel.scroll.refresh=PCS.RefreshLayout
    local rowWidth=listWidth-26
    local downX=rowWidth-47
    local upX=downX-41
    local stateX=upX-104
    for i=1,17 do
        local row=CreateFrame("Frame",nil,panel.content);row:SetSize(rowWidth,44);row:EnableMouse(true)
        row.bg=UI.Fill(row,"BACKGROUND",i%2==0 and C.cardAlt or C.card,0);row.bg:SetAllPoints(row)
        UI.Border(row,C.hairline,1,"BORDER",0)
        row.box=UI.CheckBox(row,"",4,-3,function() return row.def and PCS.db.rows[row.def.id] end,function(checked)
            if row.def then PCS.db.rows[row.def.id]=checked;PCS.RefreshUI() end
        end)
        row.box.label:Hide()
        row.label=Text(row,"",11,26,-5,stateX-33)
        row.state=Text(row,"",9,stateX,-6,94)
        row.up=Button(row,"Up",36,function() if row.def then PCS.MoveCatalogRow(row.def.id,-1,panel.category) end end)
        row.up:SetPoint("TOPLEFT",row,"TOPLEFT",upX,-3)
        row.down=Button(row,"Down",47,function() if row.def then PCS.MoveCatalogRow(row.def.id,1,panel.category) end end)
        row.down:SetPoint("TOPLEFT",row,"TOPLEFT",downX,-3)
        row.feedBox=UI.CheckBox(row,"",26,-23,function() return row.def and PCS.db.feedHidden[row.def.id]==true end,function(checked)
            if row.def then PCS.SetFeedHidden(row.def.id,checked) end
        end)
        row.feedBox.label:Hide()
        row.feedLabel=Text(row,"Hide from Live Scrolling Mode",9,48,-26,320,15);row.feedLabel:SetTextColor(unpack(C.muted))
        row.feedBox:HookScript("OnEnter",function(self)
            if not row.def or not GameTooltip or PCS.Read(GameTooltip.IsForbidden,GameTooltip)~=false then return end
            GameTooltip:SetOwner(self,"ANCHOR_RIGHT");GameTooltip:SetText("Hide from Live Scrolling Mode",1,0.82,0)
            GameTooltip:AddLine("Exclude "..PCS.RowName(row.def).." from the feed. Removes its existing feed entries and suppresses future ones. Normal live-view visibility, tracking and saved totals are independent.",1,1,1,true);GameTooltip:Show()
        end)
        row.feedBox:HookScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
        row:SetScript("OnEnter",function(self)
            self.bg:SetColorTexture(unpack(C.cardHover));RowTooltip(self)
        end)
        row:SetScript("OnLeave",function(self)
            self.bg:SetColorTexture(unpack(i%2==0 and C.cardAlt or C.card))
            if GameTooltip then GameTooltip:Hide() end
        end)
        row:SetScript("OnMouseUp",function(self,button)
            if button=="LeftButton" and self.def then PCS.OpenStatBreakdown(self.def.id) end
        end)
        row:EnableMouseWheel(true);row:SetScript("OnMouseWheel",function(_,delta)
            local max=math.max(0,panel.content:GetHeight()-panel.scroll:GetHeight())
            panel.scroll:SetVerticalScroll(math.max(0,math.min(max,panel.scroll:GetVerticalScroll()-delta*56)));PCS.RefreshLayout()
        end)
        panel.pool[i]=row
    end
    local function CategoryActions(y,actions)
        local gap=8
        local width=(listWidth-(#actions-1)*gap)/#actions
        for i,action in ipairs(actions) do
            local button=Button(panel,action[1],width,action[2])
            button:SetPoint("TOPLEFT",panel,"TOPLEFT",listX+(i-1)*(width+gap),y)
            if action[3] then panel[action[3]]=button end
        end
    end
    CategoryActions(-510,{
        {"Show Live Category",function() PCS.SetCategoryVisible(panel.category,true) end},
        {"Hide Live Category",function() PCS.SetCategoryVisible(panel.category,false) end},
        {"Category Up",function() PCS.MoveCategory(panel.category,-1) end},
        {"Category Down",function() PCS.MoveCategory(panel.category,1) end},
        {"Default Order",PCS.ResetRowOrder},
    })
    CategoryActions(-541,{
        {"Include Category in Scrolling",function() PCS.SetFeedCategoryHidden(panel.category,false) end},
        {"Hide Category from Scrolling",function() PCS.SetFeedCategoryHidden(panel.category,true) end},
        {"Match Scrolling to Live",PCS.MatchScrollingToLive,"matchScrolling"},
    })
    panel.showAllLive=Button(panel,"Show All Live",112,function() PCS.SetCategoryVisible("all",true) end)
    panel.showAllLive:SetPoint("TOPLEFT",panel,"TOPLEFT",0,-510)
    panel.hideAllLive=Button(panel,"Hide All Live",114,function() PCS.SetCategoryVisible("all",false) end)
    panel.hideAllLive:SetPoint("TOPLEFT",panel,"TOPLEFT",120,-510)
    panel.showAllScrolling=Button(panel,"Show All Scrolling",112,function() PCS.SetFeedCategoryHidden("all",false) end)
    panel.showAllScrolling:SetPoint("TOPLEFT",panel,"TOPLEFT",0,-541)
    panel.hideAllScrolling=Button(panel,"Hide All Scrolling",114,function() PCS.SetFeedCategoryHidden("all",true) end)
    panel.hideAllScrolling:SetPoint("TOPLEFT",panel,"TOPLEFT",120,-541)
    panel.matchScrolling:SetScript("OnEnter",function(self)
        if not GameTooltip or PCS.Read(GameTooltip.IsForbidden,GameTooltip)~=false then return end
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT");GameTooltip:SetText("Match Scrolling to Live",1,0.82,0)
        GameTooltip:AddLine("Copy normal live visibility to scrolling for every stat, regardless of search or category. Removes feed entries for excluded stats. This is a one-time copy; both selections stay independently editable. Tracking and saved totals continue.",1,1,1,true);GameTooltip:Show()
    end)
    panel.matchScrolling:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
    panel:Hide()
end
local function Slider(panel,label,key,low,high,step,y,apply,indent)
    local UI=PCS.UI
    local C=UI.C
    Text(panel,label,11,indent or 18,y,240)
    local trackX,valueGap,valueWidth=300,30,150
    local trackWidth=panel:GetWidth()-trackX-valueGap-valueWidth-18
    local slider=CreateFrame("Slider",nil,panel);slider:SetPoint("TOPLEFT",panel,"TOPLEFT",trackX,y+2);slider:SetSize(trackWidth,16)
    slider:SetOrientation("HORIZONTAL");slider:SetMinMaxValues(low,high);slider:SetValueStep(step)
    if slider.SetObeyStepOnDrag then slider:SetObeyStepOnDrag(true) end
    local track=UI.Fill(slider,"BACKGROUND",C.well);track:SetPoint("LEFT",0,0);track:SetPoint("RIGHT",0,0);track:SetHeight(4)
    local topB=UI.Fill(slider,"BORDER",C.hairline);topB:SetPoint("LEFT",0,2);topB:SetPoint("RIGHT",0,2);topB:SetHeight(1)
    local botB=UI.Fill(slider,"BORDER",C.hairline);botB:SetPoint("LEFT",0,-2);botB:SetPoint("RIGHT",0,-2);botB:SetHeight(1)
    local fill=UI.Fill(slider,"ARTWORK",C.accent);fill:SetPoint("LEFT",track,"LEFT",0,0);fill:SetSize(1,4);slider.fill=fill
    local thumb=UI.Fill(slider,"OVERLAY",C.accentBright);thumb:SetSize(8,14);slider:SetThumbTexture(thumb)
    local value=Text(panel,"",11,trackX+trackWidth+valueGap,y,valueWidth);value:SetTextColor(unpack(C.accentBright))
    local function UpdateFill(v)
        local frac=(v-low)/math.max(0.0001,high-low)
        fill:SetWidth(math.max(1,trackWidth*math.max(0,math.min(1,frac))))
    end
    slider.UpdateFill=UpdateFill
    UI.OnTheme(function()
        fill:SetColorTexture(unpack(C.accent));thumb:SetColorTexture(unpack(C.accentBright))
        value:SetTextColor(unpack(C.accentBright))
    end)
    slider:SetValue(PCS.db[key]);UpdateFill(PCS.db[key]);slider:EnableMouseWheel(true)
    slider:SetScript("OnValueChanged",function(self,v)
        if self.syncing or not PCS.Number(v) then return end
        v=math.max(low,math.min(high,math.floor(v/step+0.5)*step))
        UpdateFill(v)
        if apply then apply(v) else PCS.db[key]=v;PCS.RefreshUI() end
    end)
    slider:SetScript("OnMouseWheel",function(self,delta) self:SetValue(self:GetValue()+delta*step) end)
    panel.sliders=panel.sliders or {};panel.sliders[key]={slider=slider,label=value,updateFill=UpdateFill}
    return slider
end
local function BuildSettings(frame)
    local UI=PCS.UI
    local C=UI.C
    local panel=CreateFrame("Frame",nil,frame);frame.settings=panel;PCS.options=panel
    local width=frame.bodyWidth-frame.scrollGutter
    local textWidth=width-44
    panel:SetPoint("TOPLEFT",frame,"TOPLEFT",16,-88);panel:SetSize(frame.bodyWidth,552)
    local scroll,content=Scroll(panel,0,0,width,548);panel.scroll=scroll;panel.content=content
    content.checks={};content.sliders={};panel.checks=content.checks
    local y=-10
    local function Heading(label)
        local hdr=Text(content,label:upper(),11.5,18,y,textWidth);hdr:SetTextColor(unpack(C.accentBright))
        local rule=UI.Fill(content,"BORDER",C.hairline)
        rule:SetPoint("TOPLEFT",content,"TOPLEFT",18,y-17);rule:SetSize(textWidth,1)
        UI.OnTheme(function() hdr:SetTextColor(unpack(C.accentBright)) end)
        y=y-28
    end
    local function Option(key,label,apply)
        local box=Check(content,label,18,y,function() return PCS.db[key] end,function(v) if apply then apply(v) else PCS.db[key]=v end end)
        panel[key]=box;y=y-28;return box
    end
    Heading("Live Window")
    Option("locked","Lock Live Window Position")
    if ArchmageX and ArchmageX:IsManaging("PersonalCombatStats") then
        local box=Check(content,"Show ArchmageX Minimap Button",18,y,
            function() return ArchmageX.db and ArchmageX.db.showMinimapButton end,
            function(value) ArchmageX:SetMinimapVisible(value) end)
        panel.showMinimapButton=box;y=y-28
    else Option("showMinimapButton","Show Minimap Button",PCS.SetMinimapVisible) end
    Option("liveCumulative","Show Cumulative Totals in Live Tracker (Row View)",function(enabled)
        PCS.SetLiveScope(enabled and "cumulative" or "session")
    end)
    Option("scrollingMode","Live Scrolling Mode (Newest Updates First)",PCS.SetScrollingMode)
    Button(content,"Clear Scrolling Feed",160,function() PCS.ResetFeed();PCS.RefreshUI() end):SetPoint("TOPRIGHT",content,"TOPRIGHT",-18,y+28)
    panel.feedStandardOrder=Check(content,"Use Standard Live Row Order",44,y,function() return PCS.db.feedStandardOrder end,PCS.SetFeedStandardOrder);y=y-28
    panel.feedConsolidate=Check(content,"Consolidate Same-Stat Updates",44,y,function() return PCS.db.feedConsolidate end,PCS.SetFeedConsolidation);y=y-28
    panel.feedAlwaysConsolidate=Check(content,"Always Consolidate",70,y,function() return PCS.db.feedAlwaysConsolidate end,PCS.SetFeedAlwaysConsolidation);y=y-28
    Slider(content,"Consolidation Window (Seconds)","feedMergeWindow",0.1,60,0.1,y,PCS.SetFeedMergeWindow,70);y=y-31
    panel.feedHelp=Text(content,"",10,96,y,width-114,30)
    panel.feedHelp:SetWordWrap(true);panel.feedHelp:SetTextColor(0.65,0.65,0.65);y=y-40
    Slider(content,"Window Width","width",PCS.widthMin,PCS.widthMax,PCS.widthStep,y,PCS.SetWindowWidth);y=y-35
    Slider(content,"Maximum Live Window Height","liveMaxHeight",200,1200,20,y);y=y-35
    Slider(content,"Background Opacity","alpha",0,1,0.05,y);y=y-35
    local low,high,step=unpack(PCS.liveScaleRange)
    Slider(content,"Window Scale","scale",low,high,step,y,PCS.SetLiveScale);y=y-40
    Button(content,"Reset Live Position",150,function() PCS.Command("position") end):SetPoint("TOPLEFT",content,"TOPLEFT",18,y)
    Button(content,"Save & Reset Live Stats",180,PCS.RequestReset):SetPoint("TOPLEFT",content,"TOPLEFT",185,y);y=y-42
    Heading("Display & Units")
    Option("showSchoolLabels","Show Physical / Magic Labels")
    Option("showDesyncColor","Show Yellow Desync Color (All Windows)")
    Option("tracking24Hour","Use 24-Hour Time")
    Option("expandedTimeToLevel","Expanded Time To Next Level (Min / Hrs)")
    Option("expandedDistance","Expanded Distance (Ft / Mi or M / KM)")
    Option("distanceDecimals","Show Decimals for Ft / M (Mi / KM Always Keep Decimals)")
    Text(content,"Distance / Altitude Units",11,18,y,240)
    panel.imperial=Button(content,"Ft / Mi",90,function() PCS.SetDistanceUnits("imperial") end);panel.imperial:SetPoint("TOPLEFT",content,"TOPLEFT",300,y)
    panel.metric=Button(content,"M / KM",90,function() PCS.SetDistanceUnits("metric") end);panel.metric:SetPoint("TOPLEFT",content,"TOPLEFT",402,y);y=y-39
    Heading("Altitude")
    local altitudeHelp=Text(content,"Current Altitude and Average Altitude are unavailable until a supported real-height source is verified. UnitPosition normally supplies a placeholder Z=0, not altitude. Calibration cannot fix missing height data. Earlier records and calibration values are preserved. Use /pcs altitude status for raw-source diagnostics.",10,18,y,textWidth,58)
    altitudeHelp:SetWordWrap(true);y=y-66
    panel.altitudeZero=Button(content,"Set Sea Level Here",160,function() PCS.Command("altitude zero") end)
    panel.altitudeZero:SetPoint("TOPLEFT",content,"TOPLEFT",18,y);panel.altitudeZero:SetEnabled(false);y=y-34
    panel.altitudeStatus=Text(content,"",10,18,y,textWidth,58);panel.altitudeStatus:SetWordWrap(true);y=y-68
    Heading("Experimental Vertical Motion Probe")
    local probeHelp=Text(content,"Use /pcs altitude probe <label> [seconds] to record speed, X/Y motion and movement states. Use /pcs altitude stop to finish early. The probe is diagnostic only. The last 8 reports survive reloads.",10,18,y,textWidth,58)
    probeHelp:SetWordWrap(true);y=y-66
    Button(content,"Copy Probe Reports",155,PCS.ShowAltitudeProbeReport):SetPoint("TOPLEFT",content,"TOPLEFT",18,y);y=y-34
    panel.probeStatus=Text(content,"",10,18,y,textWidth,30);panel.probeStatus:SetWordWrap(true);y=y-40
    Heading("Gold Display")
    Option("excludeUncategorizedIncome","Exclude Uncategorized Income from Gold Earned",PCS.SetExcludeUncategorizedIncome)
    Heading("Expanded Gold Units (g s c)")
    for _,def in ipairs(PCS.rows) do
        if PCS.moneyRows[def.id] or def.format=="money" then
            local id=def.id
            Check(content,def.name,18,y,function() return PCS.db.expandedGold[id] end,function(v) PCS.db.expandedGold[id]=v end)
            y=y-27
        end
    end
    y=y-12;Heading("Tracking")
    panel.recordingStatus=Text(content,"",10,18,y,textWidth,46)
    panel.recordingStatus:SetWordWrap(true);y=y-52
    Option("autoResetOnDesync","Auto-Reset on Desync in Enabled Live Rows (Out of Combat)",PCS.SetAutoResetOnDesync)
    local autoHelp=Text(content,"Only stats enabled for the active live mode can trigger auto-reset, including underlying gaps affecting a calculation. Normal mode uses the live-row checkboxes; scrolling mode uses stats not hidden from scrolling. Waits 3 seconds out of combat for verification, then saves and resets the live session if needed. Hidden stats keep tracking; permanent records remain.",10,44,y,width-62,48)
    autoHelp:SetWordWrap(true);y=y-53
    panel.autoResetStatus=Text(content,"",10,44,y,width-62,18);y=y-31
    Text(content,"Major Cooldown Spell IDs (comma-separated, in addition to readable cooldowns of 60+ seconds)",11,18,y,textWidth);y=y-29
    local saveWidth=65
    local saveX=width-saveWidth-36
    local edit, editWell=UI.StyleEditBox(content, saveX-49, 24, 11)
    editWell:SetPoint("TOPLEFT",content,"TOPLEFT",25,y)
    panel.cooldowns=edit
    local ids={};for id in pairs(PCS.db.majorCooldownSpells) do ids[#ids+1]=id end;table.sort(ids);edit:SetText(table.concat(ids,", "))
    Button(content,"Save",saveWidth,function()
        local text=edit:GetText();if not PCS.CatalogText(text) and text~="" then return end
        local selected={};for token in text:gmatch("%d+") do local id=tonumber(token);if id and id>0 then selected[tostring(id)]=true end end
        PCS.db.majorCooldownSpells=selected;edit:ClearFocus()
    end):SetPoint("TOPLEFT",content,"TOPLEFT",saveX,y);y=y-45
    Heading("Coverage & Diagnostics")
    local help=Text(content,"New stats start when expanded tracking starts. Older records retain every original number. -- means unavailable, not zero. Yellow means observations are incomplete or uncertain. Native post-combat verification can repair supported aggregate totals; it cannot invent spell, attacker or resource-source details. Distance breakdowns obey the original movement exclusions. Ghost distance overlaps movement modes. A selected target is not proof of exclusive combat ownership. Click a stat to see it by level. Right-click a catalog stat for its complete report.",11,18,y,textWidth,115)
    help:SetWordWrap(true);y=y-127
    Text(content,"Use /pcs trace for a 60-second diagnostic trace. Use /pcs trace off to stop early.",10,18,y,textWidth);y=y-25
    Button(content,"Copy Diagnostic Report",190,function() PCS.ShowReport(PCS.TraceReport()) end):SetPoint("TOPLEFT",content,"TOPLEFT",18,y)
    content:SetHeight(-y+40);panel:Hide()
end
function PCS.BuildCatalogTabs(frame,tab)
    Font,Button,Put=PCS.UIFont,PCS.UIButton,PCS.PutUI
    if not PCS.categoryNames then
        PCS.categoryNames={}
        for _,category in ipairs(PCS.categories) do PCS.categoryNames[category.id]=category.name end
    end
    if tab=="layout" and not frame.layout then BuildLayout(frame) end
    if tab=="settings" and not frame.settings then BuildSettings(frame) end
end
function PCS.RefreshCatalogTabs()
    local frame=PCS.historyWindow;if not frame then return end
    if frame.layout and frame.layout:IsShown() then PCS.RefreshLayout() end
    local panel=frame.settings
    if panel and panel:IsShown() then
        Put(panel.autoResetStatus,"Auto-Reset: "..(PCS.autoResetStatus or (PCS.db.autoResetOnDesync and "Armed." or "Disabled.")))
        Put(panel.altitudeStatus,PCS.AltitudeStatusText())
        Put(panel.probeStatus,PCS.AltitudeProbeStatus())
        Put(panel.recordingStatus,"Outgoing sampling: "..(PCS.db.paused and "Manually paused" or "Automatic")..
            "  |  /pcs pause or /pcs resume\nNatural regeneration: "..(PCS.db.includeNaturalRegen and "On" or "Off")..
            "  |  /pcs regen on/off\nPost-combat verification: "..(PCS.db.verifyAfterCombat and "On" or "Off")..
            "  |  /pcs verify on/off")
        for _,box in ipairs(panel.checks) do box:SetChecked(box.get()) end
        for key,entry in pairs(panel.content.sliders) do
            Put(entry.label,PCS.FormatNumber(PCS.db[key],(key=="scale" or key=="alpha") and 2 or key=="feedMergeWindow" and 1 or 0))
            if entry.slider:GetValue()~=PCS.db[key] then entry.slider.syncing=true;entry.slider:SetValue(PCS.db[key]);entry.slider.syncing=false end
            if entry.updateFill then entry.updateFill(PCS.db[key]) end
        end
        panel.feedAlwaysConsolidate:SetEnabled(PCS.db.feedConsolidate)
        panel.feedAlwaysConsolidate.label:SetAlpha(PCS.db.feedConsolidate and 1 or 0.45)
        local timed=PCS.db.feedConsolidate and not PCS.db.feedAlwaysConsolidate
        local window=panel.content.sliders.feedMergeWindow
        window.slider:SetEnabled(timed);window.slider:SetAlpha(timed and 1 or 0.45);window.label:SetAlpha(timed and 1 or 0.45)
        Put(panel.feedHelp,(PCS.db.liveCumulative or PCS.db.liveCurrentLevel) and
            "The tracker shows rows in Cumulative and Current Level. Right-click the scope button in the live tracker to return to the session and Feed." or
            not PCS.db.feedConsolidate and "Consolidation is off. Updates create separate entries." or
            PCS.db.feedAlwaysConsolidate and "Keeps one entry per stat regardless of elapsed time. Existing duplicates collapse immediately. The time window is ignored; its saved value is kept." or
            "Underlying stat changes keep an entry active, even while rounded or cached text stays the same. A gap longer than this window creates a new line.")
        panel.imperial.active=(PCS.db.distanceUnits=="imperial");panel.imperial:PaintState()
        panel.metric.active=(PCS.db.distanceUnits=="metric");panel.metric:PaintState()
    end
end
