local _,PCS=...
local C=PCS.UI.C
local muted,green,forecast=C.muted,C.accent,C.forecast
local Label,Duration=PCS.LevelTrackerLabel,PCS.LevelTrackerDuration
local cap=PCS.levelTripCap
local modeTitle={journey="1-60",current="Current Level",endgame="Endgame"}
local points={TOPLEFT=true,TOP=true,TOPRIGHT=true,LEFT=true,CENTER=true,RIGHT=true,BOTTOMLEFT=true,BOTTOM=true,BOTTOMRIGHT=true}

local function Visible(frame)
    return frame and frame:IsShown() and (not frame.IsVisible or frame:IsVisible())
end

local function Button(parent,title,x,y,width,height,action)
    local button=PCS.ToolbarButton(parent,title,width,action)
    button:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y);button:SetHeight(height)
    return button
end

local function AtCap() return PCS.history and PCS.history.activeLevel==cap end

local function CanPreview()
    local level=PCS.history and PCS.history.activeLevel
    return PCS.Number(level) and level<cap
end

local function PreviewEnabled() return CanPreview() and PCS.levelEndgamePreview==true end

local function Mode(frame)
    local current=PCS.db[frame and frame.viewKey or "levelTrackerCurrent"]
    if AtCap() then
        if PCS.db[frame and frame.endgameKey or "levelTrackerEndgame"] then return "endgame" end
        -- A full tracker left on Current Level switches to Endgame at cap.
        if not frame or not frame.compact then return current and "endgame" or "journey" end
    elseif PreviewEnabled() and frame and frame.previewTimeline then return "endgame" end
    return current and "current" or "journey"
end
PCS.LevelTrackerMode=Mode

local function Repaint(frame)
    frame.nextUpdate=nil
    if frame.compact then PCS.RefreshLevelTrackerPopout() else PCS.RefreshHistory() end
end

local function ViewToggle(frame,x,y,width)
    frame.viewToggle=Button(frame,"View: 1-60",x,y,width,21,function()
        local mode=Mode(frame)
        local nextMode
        if AtCap() and not frame.compact then
            nextMode=mode=="journey" and "endgame" or "journey"
        else
            nextMode=mode=="journey" and "current" or
                mode=="current" and (AtCap() or PreviewEnabled()) and "endgame" or "journey"
        end
        frame.previewTimeline=nextMode=="endgame" and not AtCap() or nil
        if not frame.previewTimeline then
            PCS.db[frame.endgameKey]=nextMode=="endgame"
            PCS.db[frame.viewKey]=nextMode=="current"
        end
        Repaint(frame)
    end)
end

local Highlight=PCS.HighlightTrackerButton

local function ShowSlider(slider,shown)
    slider:SetShown(shown);slider.heading:SetShown(shown);slider.readout:SetShown(shown)
end

local function HighlightMode(frame,mode)
    local atCap=AtCap()
    if frame.lastMode~=mode or frame.lastAtCap~=atCap then
        frame.lastMode,frame.lastAtCap=mode,atCap
        PCS.PutUI(frame.viewToggle.label,"View: "..modeTitle[mode]);Highlight(frame.viewToggle,true)
        if frame.compact then frame.detail:SetWidth(mode=="current" and 271 or 333) end
        frame.zoomButton:SetShown(mode=="current")
        if frame.liveTimeline then
            local timeline=mode=="endgame"
            frame.liveTimeline:SetShown(timeline)
            ShowSlider(frame.refreshSlider,not timeline)
            ShowSlider(frame.forecastSlider,not timeline and not atCap)
            ShowSlider(frame.endgameSlider,timeline)
        end
    end
    if frame.previewButton then
        frame.previewButton:SetShown(CanPreview())
        local preview=PreviewEnabled()
        if frame.previewActive~=preview then
            frame.previewActive=preview
            PCS.PutUI(frame.previewButton.label,preview and "Exit Preview" or "Preview Endgame")
            Highlight(frame.previewButton,preview)
        end
    end
    local zoom=PCS.db.levelTrackerZoom
    if frame.zoomActive~=zoom then
        frame.zoomActive=zoom;Highlight(frame.zoomButton,zoom)
    end
    local colors=PCS.db.levelActivityColors
    if frame.activityButton and frame.activityActive~=colors then
        frame.activityActive=colors;Highlight(frame.activityButton,colors)
    end
    if frame.restedGlowButton and frame.restedGlowActive~=PCS.db.levelRestedGlow then
        frame.restedGlowActive=PCS.db.levelRestedGlow;Highlight(frame.restedGlowButton,frame.restedGlowActive)
    end
end

local function SliderValue(v,range)
    return math.max(range[1],math.min(range[2],math.floor(v/range[3]+.5)*range[3]))
end

local function FormatScale(value) return math.floor(value*100+.5).."%" end

local function OptionSlider(frame,title,key,range,x,width,labelWidth,valueWidth,format,apply)
    local heading=Label(frame,title,10,x,-3,labelWidth,muted)
    local slider=CreateFrame("Slider",nil,frame)
    slider:SetPoint("TOPLEFT",frame,"TOPLEFT",x+labelWidth+2,-2)
    slider:SetSize(width,20);slider:SetOrientation("HORIZONTAL")
    slider:SetMinMaxValues(range[1],range[2]);slider:SetValueStep(range[3])
    if slider.SetObeyStepOnDrag then slider:SetObeyStepOnDrag(true) end
    local track=PCS.UI.Fill(slider,"BACKGROUND",C.well)
    track:SetPoint("LEFT",slider,"LEFT",0,0);track:SetPoint("RIGHT",slider,"RIGHT",0,0)
    track:SetHeight(4)
    local trackTop=PCS.UI.Fill(slider,"BORDER",C.hairline)
    trackTop:SetPoint("LEFT",slider,"LEFT",0,2);trackTop:SetPoint("RIGHT",slider,"RIGHT",0,2);trackTop:SetHeight(1)
    local trackBot=PCS.UI.Fill(slider,"BORDER",C.hairline)
    trackBot:SetPoint("LEFT",slider,"LEFT",0,-2);trackBot:SetPoint("RIGHT",slider,"RIGHT",0,-2);trackBot:SetHeight(1)
    local fill=PCS.UI.Fill(slider,"ARTWORK",C.accent)
    fill:SetPoint("LEFT",slider,"LEFT",0,0);fill:SetHeight(3)
    local thumb=PCS.UI.Fill(slider,"OVERLAY",C.accentBright)
    thumb:SetSize(8,14);slider:SetThumbTexture(thumb)
    local value=Label(frame,format(PCS.db[key]),10,x+labelWidth+width+8,-3,valueWidth)
    slider.heading,slider.readout,slider.fill=heading,value,fill
    local function SyncFill(val)
        local span=range[2]-range[1]
        local frac=span>0 and math.max(0,math.min(1,(val-range[1])/span)) or 0
        fill:SetWidth(math.max(1,width*frac))
    end
    PCS.UI.OnTheme(function()
        fill:SetColorTexture(C.accent[1],C.accent[2],C.accent[3],C.accent[4])
        thumb:SetColorTexture(C.accentBright[1],C.accentBright[2],C.accentBright[3],C.accentBright[4])
    end)
    slider:SetValue(PCS.db[key]);SyncFill(PCS.db[key]);slider:EnableMouseWheel(true)
    slider:SetScript("OnValueChanged",function(_,v)
        if not PCS.Number(v) then return end
        v=SliderValue(v,range);SyncFill(v)
        if v==PCS.db[key] then return end
        PCS.db[key]=v;PCS.PutUI(value,format(v));apply()
    end)
    slider:SetScript("OnMouseWheel",function(self,delta) self:SetValue(self:GetValue()+delta*range[3]) end)
    return slider
end

local function RefreshBoth(frame)
    if frame then frame.nextUpdate=nil end
    if PCS.levelTrackerPopout then PCS.levelTrackerPopout.nextUpdate=nil end
    PCS.RefreshHistory();PCS.RefreshLevelTrackerPopout()
end

local function ToggleEndgamePreview(frame)
    if not CanPreview() then return end
    local enabled=not PreviewEnabled()
    PCS.levelEndgamePreview=enabled or nil
    frame.previewTimeline=enabled or nil
    if not enabled and PCS.levelTrackerPopout then PCS.levelTrackerPopout.previewTimeline=nil end
    RefreshBoth(frame)
end

local function ToggleZoom()
    PCS.db.levelTrackerZoom=not PCS.db.levelTrackerZoom
    local dashboard=PCS.historyWindow
    if dashboard and dashboard.levelGraph then dashboard.levelGraph.nextUpdate=nil end
    RefreshBoth(dashboard and dashboard.levelTracker)
end

local function UpdatePopoutLabel()
    local dashboard=PCS.historyWindow
    local tracker=dashboard and dashboard.levelTracker
    if tracker then PCS.PutUI(tracker.popoutButton.label,PCS.db.levelPopoutOpen and "Close Popout" or "Open Popout") end
end

local function SetPopout(open)
    PCS.db.levelPopoutOpen=open
    if open then
        PCS.RefreshLevelTrackerPopout()
    elseif PCS.levelTrackerPopout then PCS.levelTrackerPopout:Hide() end
    UpdatePopoutLabel()
end

local function InstallVisibilityHooks(frame)
    frame:SetScript("OnShow",function(self) self.nextUpdate=nil end)
    frame:SetScript("OnHide",function(self)
        self.nextUpdate=nil;PCS.ClearLevelTrackerHover(self.plot);PCS.HideLevelXPOverlay(self.plot)
        if self.chartOptions then self.chartOptions:Hide() end
        if self.resizeGrip then
            self.popoutResize=nil
            self.resizeGrip:SetScript("OnUpdate",nil)
        end
    end)
end

local function UpdateMarkerControls(frame)
    if frame.markerPlacement then
        PCS.PutUI(frame.markerPlacement.label,PCS.db.levelXPMarkersTop and "XP Markers: Top" or "XP Markers: Bottom")
    end
    if frame.markerLabels then
        PCS.PutUI(frame.markerLabels.label,PCS.db.levelXPLabelsAlways and "Labels: On" or "Labels: Hover")
    end
    if frame.milestoneToggle then Highlight(frame.milestoneToggle,PCS.db.levelMilestones) end
end

local rowsPerPage=16
local function MarkerOptions()
    local parent=PCS.historyWindow
    local function Apply(candidate)
        if not candidate then return end
        UpdateMarkerControls(candidate)
        if Visible(candidate) then PCS.RefreshLevelXPOverlay(candidate.plot) end
    end
    Apply(parent and parent.levelTracker);Apply(PCS.levelTrackerPopout);Apply(parent and parent.levelGraph)
    local settings=PCS.levelMilestoneSettings
    if settings then
        local onLine=PCS.db.levelMilestoneOnLine
        PCS.PutUI(settings.placement.label,onLine and "Major: Line" or "Major: Bottom")
        Highlight(settings.placement,onLine)
        local order=PCS.db.levelMilestoneOrder
        local pages=math.ceil(#order/rowsPerPage)
        PCS.PutUI(settings.pageLabel,settings.page.." / "..pages)
        settings.prevPage:SetEnabled(settings.page>1);settings.nextPage:SetEnabled(settings.page<pages)
        for index,kind in ipairs(order) do
            local row=settings.rows[kind]
            row:SetShown(math.ceil(index/rowsPerPage)==settings.page)
            if row.index~=index then
                row:ClearAllPoints();row:SetPoint("TOPLEFT",settings,"TOPLEFT",12,-93-(index-1)%rowsPerPage*24)
                row.index=index
            end
            local major=PCS.LevelMilestoneMajor(kind)
            PCS.PutUI(row.style.label,major and "Major" or "Minor");Highlight(row.style,major)
            for _,view in ipairs({"full","popout"}) do
                local visible=PCS.LevelMilestoneVisible(kind,view=="popout")
                local button=row[view]
                PCS.PutUI(button.label,visible and "On" or "Off");Highlight(button,visible)
            end
            row.up:SetEnabled(index>1);row.down:SetEnabled(index<#order)
            row.up:SetAlpha(index>1 and 1 or .4);row.down:SetAlpha(index<#order and 1 or .4)
        end
    end
end

local function ToggleMarkerLabels()
    PCS.db.levelXPLabelsAlways=not PCS.db.levelXPLabelsAlways;MarkerOptions()
end

local function ToggleMilestones()
    PCS.db.levelMilestones=not PCS.db.levelMilestones;MarkerOptions()
end

local function CreateMilestoneSettings()
    local frame=CreateFrame("Frame","LevelTrackerMilestoneSettings",UIParent)
    PCS.levelMilestoneSettings=frame
    frame.page=1
    local footerY=-104-rowsPerPage*24
    frame:SetSize(527,-footerY+31);frame:SetPoint("CENTER",UIParent,"CENTER",0,0)
    frame:SetFrameStrata("DIALOG");frame:SetClampedToScreen(true)
    frame:SetMovable(true);frame:EnableMouse(true);frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart",function(self) self:StartMoving() end)
    frame:SetScript("OnDragStop",function(self) self:StopMovingOrSizing() end)
    PCS.UIPanel(frame,.98,{crown=true,corners=true,headerH=34})
    Label(frame,"MILESTONE SETTINGS",14,24,-14,420)
    local close=Button(frame,"X",489,-10,25,20,function() frame:Hide() end)
    close:SetUIStyle("close")
    Label(frame,"Top draws in front. Full and Popout are independent.",10,14,-44,347,muted)
    frame.placement=Button(frame,"Major: Bottom",381,-40,133,20,function()
        PCS.db.levelMilestoneOnLine=not PCS.db.levelMilestoneOnLine
        MarkerOptions()
    end)
    local colRule=PCS.UI.Fill(frame,"BORDER",C.hairline)
    colRule:SetPoint("TOPLEFT",frame,"TOPLEFT",12,-65);colRule:SetPoint("TOPRIGHT",frame,"TOPRIGHT",-12,-65);colRule:SetHeight(1)
    Label(frame,"EVENT",10,18,-70,181,muted)
    Label(frame,"STYLE",10,212,-70,68,muted,"CENTER")
    Label(frame,"FULL",10,289,-70,58,muted,"CENTER")
    Label(frame,"POPOUT",10,356,-70,58,muted,"CENTER")
    Label(frame,"LAYER",10,432,-70,83,muted,"CENTER")
    frame.rows={}
    for i,def in ipairs(PCS.levelMilestoneTypes) do
        local kind=i
        local row=CreateFrame("Frame",nil,frame)
        row:SetSize(503,22)
        local bg=row:CreateTexture(nil,"BACKGROUND")
        local shade=i%2==0 and C.card or C.surface
        bg:SetAllPoints(row);bg:SetColorTexture(shade[1],shade[2],shade[3],0.96)
        local rowRule=row:CreateTexture(nil,"BORDER")
        rowRule:SetPoint("BOTTOMLEFT",row,"BOTTOMLEFT",0,0);rowRule:SetPoint("BOTTOMRIGHT",row,"BOTTOMRIGHT",0,0)
        rowRule:SetHeight(1);rowRule:SetColorTexture(C.hairline[1],C.hairline[2],C.hairline[3],0.55)
        Label(row,def.label,11,6,-3,181,def.color)
        row.style=Button(row,"Minor",200,-1,68,20,function()
            PCS.SetLevelMilestoneMajor(kind,not PCS.LevelMilestoneMajor(kind));MarkerOptions()
        end)
        row.full=Button(row,"Off",277,-1,58,20,function()
            PCS.SetLevelMilestoneVisible(kind,not PCS.LevelMilestoneVisible(kind))
            MarkerOptions()
        end)
        row.popout=Button(row,"Off",344,-1,58,20,function()
            PCS.SetLevelMilestoneVisible(kind,not PCS.LevelMilestoneVisible(kind,true),true)
            MarkerOptions()
        end)
        local function Move(delta)
            local target=row.index+delta
            if not PCS.db.levelMilestoneOrder[target] then return end
            PCS.MoveLevelMilestone(kind,delta);frame.page=math.ceil(target/rowsPerPage);MarkerOptions()
        end
        row.up=Button(row,"Up",416,-1,35,20,function() Move(-1) end)
        row.down=Button(row,"Down",455,-1,48,20,function() Move(1) end)
        frame.rows[i]=row
    end
    Label(frame,"Major icons use Line or Bottom. Minor pips use the selected edge.",10,14,footerY,370,muted)
    frame.prevPage=Button(frame,"<",389,footerY+5,30,20,function() frame.page=math.max(1,frame.page-1);MarkerOptions() end)
    frame.pageLabel=Label(frame,"",10,421,footerY,52,muted,"CENTER")
    frame.nextPage=Button(frame,">",475,footerY+5,38,20,function()
        frame.page=math.min(math.ceil(#PCS.db.levelMilestoneOrder/rowsPerPage),frame.page+1);MarkerOptions()
    end)
    frame:Hide()
    return frame
end

local function ToggleMilestoneSettings()
    local frame=PCS.levelMilestoneSettings or CreateMilestoneSettings()
    if frame:IsShown() then frame:Hide()
    else frame:Show();MarkerOptions() end
end

local function MilestonesButton(frame,x,y,width)
    local button=Button(frame,"Milestones",x,y,width,frame.compact and 18 or 20,function(_,mouse)
        if mouse=="RightButton" then ToggleMilestoneSettings() else ToggleMilestones() end
    end)
    button:RegisterForClicks("LeftButtonUp","RightButtonUp")
    return button
end

local function CreateActivityCards(frame,width,top)
    frame.activityCards,frame.activityTotals={},{}
    frame.activityHeading=Label(frame,"RECORDED ACTIVITY TIME",9,5,-top,width-10,muted)
    local gap=8
    local count=#PCS.levelActivityOrder
    local cardWidth=(width-(count-1)*gap)/count
    for i,kind in ipairs(PCS.levelActivityOrder) do
        local activity=PCS.levelActivityTypes[kind]
        local card=CreateFrame("Frame",nil,frame)
        card:SetSize(cardWidth,44);card:SetPoint("TOPLEFT",frame,"TOPLEFT",(i-1)*(cardWidth+gap),-top-17)
        PCS.UI.CardChrome(card,activity.color,"top")
        card.heading=Label(card,activity.label:upper().." TIME",9,10,-6,cardWidth-20,muted)
        card.value=Label(card,"0s",16,10,-19,cardWidth-20,activity.color)
        frame.activityCards[kind]=card
    end
end

local function UpdateActivityCards(frame,level,journey)
    if not frame.activityCards then return end
    local estimated,flightEstimate=PCS.LevelActivityTotals(level,journey,frame.activityTotals)
    PCS.PutUI(frame.activityHeading,(estimated or flightEstimate) and "ACTIVITY TIME  |  ~ INCLUDES EARLIER ESTIMATE" or "RECORDED ACTIVITY TIME")
    local world,flight=PCS.levelActivityOrder[1],PCS.levelActivityOrder[5]
    for kind,card in pairs(frame.activityCards) do
        local duration=Duration(frame.activityTotals[kind])
        PCS.PutUI(card.value,(estimated and kind==world or flightEstimate and kind==flight) and "~"..duration or duration)
    end
end

local function CreateChartOptions(frame)
    local menu=CreateFrame("Frame",nil,frame)
    frame.chartOptions=menu
    menu:SetSize(238,82);menu:SetFrameLevel(frame:GetFrameLevel()+12)
    menu:EnableMouse(true);PCS.UIPanel(menu,.99,{crown=true})
    frame.chartOptionsButton=Button(frame,"Chart Options",246,-43,96,20,function()
        menu:SetShown(not menu:IsShown())
    end)
    menu:SetPoint("TOPLEFT",frame.chartOptionsButton,"BOTTOMLEFT",0,-2)
    menu:SetScript("OnShow",function() Highlight(frame.chartOptionsButton,true) end)
    menu:SetScript("OnHide",function() Highlight(frame.chartOptionsButton,false) end)
    menu:Hide()
    frame.activityButton=Button(menu,"Activity Colors",7,-7,111,20,function()
        PCS.db.levelActivityColors=not PCS.db.levelActivityColors
        RefreshBoth(frame)
    end)
    frame.restedGlowButton=Button(menu,"Rested Glow",120,-7,111,20,function()
        PCS.db.levelRestedGlow=not PCS.db.levelRestedGlow
        RefreshBoth(frame)
    end)
    frame.markerPlacement=Button(menu,"XP Markers: Bottom",7,-31,111,20,function()
        PCS.db.levelXPMarkersTop=not PCS.db.levelXPMarkersTop;MarkerOptions()
    end)
    frame.markerLabels=Button(menu,"Labels: Hover",120,-31,111,20,ToggleMarkerLabels)
    frame.milestoneSettings=Button(menu,"Milestone Settings",7,-55,224,20,function()
        menu:Hide();ToggleMilestoneSettings()
    end)
end

local function CreateDashboardTracker(parent)
    local frame=CreateFrame("Frame",nil,parent)
    local width=parent.bodyWidth
    frame:Hide();frame.viewKey,frame.endgameKey="levelTrackerCurrent","levelTrackerEndgame"
    frame:SetSize(width,565);frame:SetPoint("TOPLEFT",parent,"TOPLEFT",16,-86)
    ViewToggle(frame,0,0,129)
    local sliderX,popoutWidth=180,122
    local sliderSpacing=(width-sliderX-popoutWidth-16)/3
    local sliderWidth=math.floor(sliderSpacing-160)
    frame.scaleSlider=OptionSlider(frame,"Popout Scale","levelPopoutScale",PCS.levelPopoutScaleRange,sliderX,sliderWidth,78,40,
        FormatScale,PCS.RefreshLevelTrackerPopout)
    frame.refreshSlider=OptionSlider(frame,"Chart Refresh","levelTrackerRefresh",PCS.levelTrackerRefreshRange,sliderX+sliderSpacing,sliderWidth,72,46,
        function(value) return string.format("%.2f s",value) end,function() RefreshBoth(frame) end)
    frame.forecastSlider=OptionSlider(frame,"Forecast Refresh","levelForecastRefresh",PCS.levelForecastRefreshRange,sliderX+2*sliderSpacing,sliderWidth,92,46,
        function(value) return string.format("%d s",value) end,function() PCS.PollLevelForecasts(true);RefreshBoth(frame) end)
    frame.endgameSlider=OptionSlider(frame,"Endgame Refresh","levelEndgameRefresh",PCS.levelEndgameRefreshRange,sliderX+sliderSpacing,sliderWidth,98,46,
        function(value) return string.format("%.2f s",value) end,function() RefreshBoth(frame) end)
    frame.popoutButton=Button(frame,PCS.db.levelPopoutOpen and "Close Popout" or "Open Popout",width-popoutWidth,0,popoutWidth,21,
        function() SetPopout(not PCS.db.levelPopoutOpen) end)

    local goalX=width-265
    local markerX=goalX-139
    frame.kicker=Label(frame,"LEVELING TRIP",10,5,-29,250,muted)
    frame.headline=Label(frame,"Level --",22,5,-42,120)
    frame.subtitle=Label(frame,"",11,6,-70,markerX-122,muted)
    frame.milestoneToggle=MilestonesButton(frame,164,-43,80)
    CreateChartOptions(frame)
    frame.latestGraph=Button(frame,"Latest XP Graph",354,-43,98,20,function() PCS.OpenLatestLevelGraph() end)
    frame.previewButton=Button(frame,"Preview Endgame",454,-43,109,20,function() ToggleEndgamePreview(frame) end)
    frame.zoomButton=Button(frame,"Zoom",575,-43,52,20,ToggleZoom)
    frame.liveTimeline=Button(frame,"Go Live",575,-43,52,20,function() PCS.FollowEndgameTimeline(frame.plot) end)
    frame.goalTitle=Label(frame,"LEVEL 60",10,goalX,-29,258,muted,"RIGHT")
    frame.goal=Label(frame,"--",18,goalX,-43,258,forecast,"RIGHT")
    frame.goalNote=Label(frame,"",10,goalX+31,-69,227,muted,"RIGHT")
    frame.detail=Label(frame,"",10,5,-544,width-12,muted)
    frame.plot=PCS.CreateLevelTrackerPlot(frame,frame.detail,width,322,91,false)

    frame.cards={}
    local gap=10
    local cardWidth=(width-5*gap)/6
    for i=1,6 do
        local card=CreateFrame("Frame",nil,frame)
        card:SetSize(cardWidth,56);card:SetPoint("TOPLEFT",frame,"TOPLEFT",(i-1)*(cardWidth+gap),-420)
        PCS.UI.CardChrome(card)
        card.heading=Label(card,"",9,10,-8,cardWidth-18,muted)
        card.value=Label(card,"--",16,10,-23,cardWidth-18)
        card.note=Label(card,"",9,10,-39,cardWidth-18,muted)
        frame.cards[i]=card
    end
    CreateActivityCards(frame,width,479)
    InstallVisibilityHooks(frame)
    UpdateMarkerControls(frame)
    parent.levelTracker=frame
    return frame
end

local function PopoutScaleRelativeToRoot(frame)
    local own,root=PCS.Read(frame.GetEffectiveScale,frame),PCS.Read(UIParent.GetEffectiveScale,UIParent)
    if PCS.Number(own) and PCS.Number(root) and own>0 and root>0 then return own/root end
    return PCS.db.levelPopoutScale
end

local function PositionPopout(frame)
    local position=PCS.db.levelPopoutPosition
    frame:ClearAllPoints()
    if PCS.Public(position) and type(position)=="table" and PCS.Public(position.point) and PCS.Public(position.relativePoint) and
        points[position.point] and points[position.relativePoint] and PCS.Number(position.x) and PCS.Number(position.y) then
        local divisor=PCS.Public(position.uiUnits) and position.uiUnits==true and PopoutScaleRelativeToRoot(frame) or 1
        frame:SetPoint(position.point,UIParent,position.relativePoint,position.x/divisor,position.y/divisor)
    else frame:SetPoint("TOPRIGHT",UIParent,"TOPRIGHT",-25,-205) end
end

local function ApplyPopoutScale(frame)
    local scale=PCS.db.levelPopoutScale
    if frame.appliedScale~=scale then
        frame.appliedScale=scale
        frame:SetScale(scale)
        PositionPopout(frame)
    end
end

local function PopoutCursor()
    local ok,x,y=pcall(GetCursorPosition)
    local scale=PCS.Read(UIParent.GetEffectiveScale,UIParent)
    if ok and PCS.Number(x) and PCS.Number(y) and PCS.Number(scale) and scale>0 then return x/scale,y/scale end
end

local function ResizePopout(frame)
    local drag=frame.popoutResize
    if not drag then return end
    local x,y=PopoutCursor()
    if not x then return end
    local width,height=drag.width,drag.height
    local change=((x-drag.cursorX)*width+(drag.cursorY-y)*height)/(width*width+height*height)
    local scale=math.min(drag.limit,SliderValue(drag.scale+change,PCS.levelPopoutScaleRange))
    if scale==PCS.db.levelPopoutScale then return end
    PCS.db.levelPopoutScale=scale
    PCS.db.levelPopoutPosition=drag.position
    ApplyPopoutScale(frame)
    local tracker=PCS.historyWindow and PCS.historyWindow.levelTracker
    local slider=tracker and tracker.scaleSlider
    if slider then
        slider:SetValue(scale)
        PCS.PutUI(slider.readout,FormatScale(scale))
    end
end

local function CreatePopoutResizeGrip(frame)
    local grip=PCS.UI.ResizeGrip(frame,14,1)
    frame.resizeGrip=grip
    grip:RegisterForDrag("LeftButton")
    grip:SetScript("OnDragStart",function()
        if frame.popoutResize then return end
        local cursorX,cursorY=PopoutCursor()
        local left,top=PCS.Read(frame.GetLeft,frame),PCS.Read(frame.GetTop,frame)
        local rootWidth,rootHeight=UIParent:GetWidth(),UIParent:GetHeight()
        if not cursorX or not PCS.Number(left) or not PCS.Number(top) or
            not PCS.Number(rootWidth) or not PCS.Number(rootHeight) then return end
        local relativeScale=PopoutScaleRelativeToRoot(frame)
        local rootLeft,rootTop=PCS.Read(UIParent.GetLeft,UIParent),PCS.Read(UIParent.GetTop,UIParent)
        local x=left*relativeScale-(PCS.Number(rootLeft) and rootLeft or 0)
        local y=top*relativeScale-(PCS.Number(rootTop) and rootTop or rootHeight)
        local width,height=frame:GetWidth(),frame:GetHeight()
        local scale,range=PCS.db.levelPopoutScale,PCS.levelPopoutScaleRange
        local fit=math.min(range[2],(rootWidth-x)/width,(rootHeight+y)/height)
        local limit=math.max(scale,math.floor(fit/range[3]+1e-6)*range[3])
        frame.popoutResize={cursorX=cursorX,cursorY=cursorY,width=width,height=height,scale=scale,limit=limit,
            position={point="TOPLEFT",relativePoint="TOPLEFT",x=x,y=y,uiUnits=true}}
        grip:SetScript("OnUpdate",function() ResizePopout(frame) end)
    end)
    grip:SetScript("OnDragStop",function()
        ResizePopout(frame)
        frame.popoutResize=nil;grip:SetScript("OnUpdate",nil)
    end)
end

local function CreatePopout()
    local frame=CreateFrame("Frame","LevelTrackerLevelPopout",UIParent)
    PCS.levelTrackerPopout=frame;frame.viewKey,frame.endgameKey="levelPopoutCurrent","levelPopoutEndgame";frame.compact=true
    frame:SetSize(440,250);frame:SetFrameStrata("MEDIUM");frame:SetClampedToScreen(true)
    frame:SetMovable(true);frame:EnableMouse(true);frame:RegisterForDrag("LeftButton")
    PCS.UIPanel(frame,.95,{crown=true,corners=true,headerH=27})
    frame:Hide();PositionPopout(frame)
    frame:SetScript("OnDragStart",function(self) self:StartMoving() end)
    frame:SetScript("OnDragStop",function(self)
        self:StopMovingOrSizing()
        local point,relative,relativePoint,x,y=self:GetPoint(1)
        if (relative==UIParent or relative==nil) and points[point] and points[relativePoint] and PCS.Number(x) and PCS.Number(y) then
            PCS.db.levelPopoutPosition={point=point,relativePoint=relativePoint,x=x,y=y}
        end
    end)
    Label(frame,"LEVEL TRACKER",12.5,24,-9,120)
    ViewToggle(frame,200,-5,124)
    frame.openFull=Button(frame,"Open Full",328,-5,65,21,function() PCS.OpenHistory("trip") end)
    frame.close=Button(frame,"X",405,-5,25,21,function() SetPopout(false) end)
    frame.close:SetUIStyle("close")
    frame.headline=Label(frame,"Level --",13,12,-35,141)
    frame.zoomButton=Button(frame,"Zoom",301,-227,48,18,ToggleZoom)
    frame.goal=Label(frame,"--",12,247,-35,181,forecast,"RIGHT")
    frame.summary=Label(frame,"",10,12,-212,416,C.text)
    frame.detail=Label(frame,"",9,12,-230,333,muted)
    frame.milestoneToggle=MilestonesButton(frame,351,-227,73)
    CreatePopoutResizeGrip(frame)
    frame.plot=PCS.CreateLevelTrackerPlot(frame,frame.detail,420,147,55,true)
    MarkerOptions()
    InstallVisibilityHooks(frame)
    return frame
end

local function Percent(fraction)
    return PCS.Number(fraction) and string.format("%.1f%%",fraction*100) or "--"
end

local function Amount(number)
    return PCS.Number(number) and PCS.FormatNumber(number) or "--"
end

local function Card(card,heading,value,note)
    PCS.PutUI(card.heading,heading);PCS.PutUI(card.value,value);PCS.PutUI(card.note,note)
end

local function FormatCurrent(frame,model)
    local level="Level "..(model.level or "--")
    local percent=Percent(model.fraction)
    local atLevel=Duration(model.atLevel)
    local pace=Amount(model.xpHour)
    local finish=Duration(model.nextLevel)
    local left=Amount(model.xpRemaining)
    local window=model.paceTime and math.floor(model.paceTime) or 0
    local paceNote=window>=30 and ("Last "..Duration(window)) or "Needs 30s of playtime"
    local coverage
    if model.atCap then coverage="Milestones by time at level cap  |  Hover to inspect"
    elseif not model.liveKnown then coverage="Waiting for current XP."
    elseif model.compacted then coverage="Older XP awards grouped  |  Hover to inspect"
    else coverage="XP progress by played time  |  Hover to inspect" end
    if frame.compact then
        PCS.PutUI(frame.headline,level..(model.atCap and "  |  At cap" or ("  |  "..percent)))
        PCS.PutUI(frame.goal,model.atCap and "Level cap reached" or ("Next Level: "..finish))
        PCS.PutUI(frame.summary,model.atCap and ("Time at Cap: "..atLevel) or
            ("Time: "..atLevel.."   |   XP/hr: "..pace.."   |   XP Left: "..left))
        return coverage
    end
    PCS.PutUI(frame.kicker,"CURRENT LEVEL TRIP")
    PCS.PutUI(frame.headline,level)
    PCS.PutUI(frame.subtitle,model.atCap and "Level cap reached" or model.liveKnown and
        (percent.."  |  "..Amount(model.xp).." / "..Amount(model.maximum).." XP") or "Waiting for current XP")
    PCS.PutUI(frame.goalTitle,"NEXT LEVEL ETA")
    PCS.PutUI(frame.goal,model.atCap and "At cap" or finish)
    PCS.PutUI(frame.goalNote,model.nextLevel and "At recent XP pace" or model.atCap and "Level 60 reached" or "Gain XP to establish a pace")
    local cards=frame.cards
    Card(cards[1],"TIME AT LEVEL",atLevel,model.partial and "Observed only" or "Played time")
    Card(cards[2],"RECENT XP / HOUR",pace,paceNote)
    Card(cards[3],"AVERAGE XP / HOUR",Amount(model.average),"Since first sample")
    Card(cards[4],"XP TO NEXT",left,model.atCap and "Level cap reached" or "XP remaining")
    Card(cards[5],"XP GAINED",Amount(model.gained),"Since first sample")
    Card(cards[6],"TIME TRACKED",Duration(model.observed),"Since first sample")
    return coverage
end

local function FormatJourney(frame,model)
    local level="Level "..(model.level or "--")
    local atCap=model.level and model.level>=cap
    local played=model.total and Duration(model.total) or "--"
    local goal=Duration(model.finish or model.projection)
    local coverage=model.firstLevel and ("First saved level: "..model.firstLevel.."   |   "..model.timed.." completed levels timed") or
        "Waiting for saved playtime."
    if frame.compact then
        PCS.PutUI(frame.headline,level..(atCap and "  |  At cap" or model.fraction and ("  |  "..Percent(model.fraction)) or ""))
        PCS.PutUI(frame.goal,atCap and ("Reached 60: "..goal) or ("Level 60 ETA: "..Duration(model.remaining)))
        PCS.PutUI(frame.summary,"Played: "..played.."   |   Recent Level Pace: "..Duration(model.pace))
        return coverage
    end
    PCS.PutUI(frame.kicker,"LEVELING TRIP")
    PCS.PutUI(frame.headline,level)
    local subtitle=model.total and played.." played" or "Waiting for game playtime"
    if atCap then subtitle=subtitle.."  |  Level cap reached"
    elseif model.fraction then subtitle=subtitle.."  |  "..math.floor(model.fraction*100).."% through this level  |  "..Amount(model.xpRemaining).." XP remaining" end
    PCS.PutUI(frame.subtitle,subtitle)
    PCS.PutUI(frame.goalTitle,atCap and "LEVEL 60 ARRIVAL" or "LEVEL 60 PROJECTION")
    PCS.PutUI(frame.goal,goal)
    PCS.PutUI(frame.goalNote,atCap and (model.finishPending and "Waiting for game playtime" or
        model.finish and "Actual played time" or "No saved level 60 milestone") or
        model.projection and "Total played at recent pace" or (model.samples<3 and "Needs 3 timed levels" or "Waiting for current playtime / XP"))
    local cards=frame.cards
    Card(cards[1],"TIME AT LEVEL",Duration(model.atLevel),model.atLevel and (model.partial and "Observed only" or "Game playtime") or "Waiting for playtime")
    Card(cards[2],"XP / HOUR",Amount(model.xpHour),"This level")
    Card(cards[3],"NEXT LEVEL",atCap and "At cap" or Duration(model.nextLevel),atCap and "Level 60 reached" or "At this level's XP rate")
    Card(cards[4],"RECENT PACE",Duration(model.pace),model.samples>0 and "Last "..model.samples.." timed levels" or "No timed levels yet")
    Card(cards[5],"FASTEST LEVEL",Duration(model.fastest),model.fastestLevel and "Level "..model.fastestLevel or "No timed levels yet")
    if atCap then Card(cards[6],"TIME PLAYED TO 60",Duration(model.finish),model.finishPending and "Awaiting /played" or
        model.finish and "Locked at arrival" or "Waiting for /played")
    else Card(cards[6],"TIME LEFT TO 60",Duration(model.remaining),"At recent pace") end
    return coverage.."   |   Hover to inspect"
end

local function FormatEndgame(frame,model)
    local preview=model.preview
    local time=Duration(model.atLevel)
    local record=PCS.history.levels[model.level]
    local events=record and record.levelEvents
    local kinds=PCS.levelMilestoneKind
    local function Count(kind)
        local log=events and events[kind]
        return Amount(log and #log/3 or 0)
    end
    if frame.compact then
        PCS.PutUI(frame.headline,preview and "Endgame Preview" or "Level 60  |  Endgame")
        PCS.PutUI(frame.goal,(preview and "Time at Level: " or "Time at 60: ")..time)
        PCS.PutUI(frame.summary,preview and "Preview of this level's recorded events" or "Time Played to 60: "..Duration(model.finish))
        return "Latest 30m  |  Hover to inspect"
    end
    PCS.PutUI(frame.kicker,preview and "ENDGAME PREVIEW" or "ENDGAME TIMELINE")
    PCS.PutUI(frame.headline,"Level "..model.level)
    PCS.PutUI(frame.subtitle,preview and "Preview using this level's recorded events" or "Milestones and activity after reaching 60")
    PCS.PutUI(frame.goalTitle,preview and "TIME AT THIS LEVEL" or "TIME AT LEVEL 60")
    PCS.PutUI(frame.goal,time)
    PCS.PutUI(frame.goalNote,"Played time")
    local cards=frame.cards
    Card(cards[1],preview and "TIME AT LEVEL" or "TIME AT LEVEL 60",time,"Played time")
    Card(cards[2],"TIME PLAYED TO 60",Duration(model.finish),preview and "Available at 60" or
        model.finishConfirmed and "Locked at arrival" or "Waiting for /played")
    Card(cards[3],"PERSONAL DEATHS",Amount(record and record.life.deaths or 0),"At this level")
    Card(cards[4],"WORLD BOSS KILLS",Count(kinds.worldBoss),"Recorded markers")
    Card(cards[5],"RAID BOSS KILLS",Count(kinds.raid),"Recorded markers")
    Card(cards[6],"SETS FULLY UNLOCKED",Count(kinds.setFullyUnlocked),"First completions")
    return "Hover to inspect milestones  |  Go Live returns to the latest time"
end

local function Refresh(frame)
    if not Visible(frame) then return end
    local now=PCS.Read(GetTime)
    local mode=Mode(frame)
    local revision=mode~="endgame" and PCS.LevelForecastRevision(mode) or 0
    local due=mode~=frame.lastMode or not frame.model or frame.model.level~=PCS.history.activeLevel or
        not PCS.Number(now) or not frame.nextUpdate or now>=frame.nextUpdate
    if not due and frame.forecastRevision==revision and frame.plot.activityColors==PCS.db.levelActivityColors and
        frame.plot.restedGlowEnabled==PCS.db.levelRestedGlow then return end
    HighlightMode(frame,mode)
    local model,coverage
    if mode=="endgame" then model=PCS.EndgameTimelineSnapshot(not AtCap());coverage=FormatEndgame(frame,model)
    elseif mode=="current" then model=PCS.CurrentLevelTripSnapshot();coverage=FormatCurrent(frame,model)
    else model=PCS.LevelTripSnapshot();coverage=FormatJourney(frame,model) end
    UpdateActivityCards(frame,model.level,mode=="journey")
    PCS.PaintLevelTrackerPlot(frame.plot,model,coverage)
    frame.model,frame.forecastRevision=model,revision
    local interval=mode=="endgame" and PCS.db.levelEndgameRefresh or PCS.db.levelTrackerRefresh
    if due then frame.nextUpdate=PCS.Number(now) and now+interval or nil end
end

function PCS.RefreshLevelTracker(parent)
    local frame=parent.levelTracker or CreateDashboardTracker(parent)
    if not frame:IsShown() then frame:Show() end
    Refresh(frame)
end

function PCS.RefreshLevelTrackerPopout()
    if not PCS.history or not PCS.db.levelPopoutOpen then return end
    if PCS.db.levelPopoutCurrent==nil then
        local mode=Mode()
        PCS.db.levelPopoutCurrent=mode=="current"
        PCS.db.levelPopoutEndgame=mode=="endgame"
    end
    local frame=PCS.levelTrackerPopout or CreatePopout()
    ApplyPopoutScale(frame)
    if not frame:IsShown() then frame:Show() end
    Refresh(frame)
end

local function CreateHistoryGraph(parent)
    local frame=CreateFrame("Frame",nil,parent)
    local width=parent.detailWidth
    frame:Hide()
    frame:SetSize(width,467);frame:SetPoint("TOPLEFT",parent,"TOPLEFT",parent.detailLeft,-170)
    frame.detail=Label(frame,"",10,5,-445,width-10,muted)
    frame.plot=PCS.CreateLevelTrackerPlot(frame,frame.detail,width,304,0,false)
    frame.plot.hideLevelUps=true
    frame.cards={}
    local gap=11
    local cardWidth=(width-2*gap)/3
    for i=1,3 do
        local card=CreateFrame("Frame",nil,frame)
        card:SetSize(cardWidth,58);card:SetPoint("TOPLEFT",frame,"TOPLEFT",(i-1)*(cardWidth+gap),-315)
        PCS.UI.CardChrome(card)
        card.heading=Label(card,"",9,10,-7,cardWidth-20,muted)
        card.value=Label(card,"--",16,10,-21,cardWidth-20)
        card.note=Label(card,"",9,10,-42,cardWidth-20,muted)
        frame.cards[i]=card
    end
    CreateActivityCards(frame,width,379)
    InstallVisibilityHooks(frame)
    parent.levelGraph=frame
    return frame
end

local function RefreshCachedGraph(frame)
    if frame.plot.activityColors~=PCS.db.levelActivityColors or frame.plot.restedGlowEnabled~=PCS.db.levelRestedGlow then
        PCS.PaintLevelTrackerPlot(frame.plot,frame.model,frame.plot.coverage)
    else
        PCS.RefreshLevelXPOverlay(frame.plot)
    end
end

local function RefreshCapHistoryGraph(frame,scope)
    local archive=scope.levelJourney
    local redraw=not frame.model or frame.scope~=scope or frame.archive~=archive or not frame.journey
    if redraw then
        frame.scope,frame.archive,frame.journey=scope,archive,true
        local model=PCS.BuildLevelTrip(PCS.history,PCS.levelTripCap)
        model.archived=true
        frame.model=model
        local note=model.finishPending and "Level 60 reached  |  Waiting for the game to confirm played time" or
            model.finish and "Journey saved at level 60  |  Hover to inspect the recorded milestones" or
            "Waiting for a level 60 played-time report"
        PCS.PaintLevelTrackerPlot(frame.plot,model,note)
        Card(frame.cards[1],"TIME PLAYED TO 60",Duration(model.finish),model.finishPending and "Awaiting confirmation" or "Total time played at arrival")
        Card(frame.cards[2],"LEVELS TIMED",Amount(model.timed),"From saved milestones")
        UpdateActivityCards(frame,PCS.levelTripCap,true)
    else RefreshCachedGraph(frame) end
    local now=PCS.Read(GetTime)
    if redraw or not frame.nextUpdate or not PCS.Number(now) or now>=frame.nextUpdate then
        frame.nextUpdate=PCS.Number(now) and now+PCS.db.levelTrackerRefresh or nil
        local model=frame.model
        model.atLevel=scope.played
        if model.finish then model.total=model.finish+scope.played end
        Card(frame.cards[3],"TIME AT LEVEL 60",Duration(scope.played),scope.partialTime and "Observed time" or "Continues at cap")
    end
end

function PCS.RefreshLevelHistoryGraph(parent,scope)
    local frame=parent.levelGraph or CreateHistoryGraph(parent)
    if not frame:IsShown() then frame:Show() end
    if not Visible(frame) then return end
    if scope and scope.level==PCS.levelTripCap then RefreshCapHistoryGraph(frame,scope);return end
    local current=scope and scope.level==PCS.history.activeLevel
    local archive,played=scope and scope.levelProgress,scope and scope.played
    local awardCount=archive and archive.compacted and scope.levelXPAwards and #scope.levelXPAwards or 0
    local now=current and PCS.Read(GetTime)
    local revision=current and PCS.LevelForecastRevision("current") or nil
    local due=true
    if frame.model and not frame.journey and frame.scope==scope and frame.current==current then
        if current then
            due=not PCS.Number(now) or not frame.nextUpdate or now>=frame.nextUpdate
            if not due and frame.forecastRevision==revision and frame.plot.activityColors==PCS.db.levelActivityColors and
                frame.plot.restedGlowEnabled==PCS.db.levelRestedGlow then return end
        elseif frame.archive==archive and frame.played==played and frame.awardCount==awardCount then
            RefreshCachedGraph(frame);return
        end
    end
    frame.scope,frame.current,frame.archive,frame.played,frame.journey=scope,current,archive,played,false
    frame.awardCount=awardCount
    if due then frame.nextUpdate=PCS.Number(now) and now+PCS.db.levelTrackerRefresh or nil end
    frame.forecastRevision=revision
    local model=current and PCS.CurrentLevelTripSnapshot() or PCS.BuildArchivedLevelTrip(scope)
    frame.model=model
    local note
    if model.atCap then note="No next level at the cap."
    elseif not model.live then note="No XP samples were recorded for this level."
    elseif current then note="Current level  |  Hover to inspect XP progress and pace"
    elseif model.finished then note="Saved at level-up  |  Hover to inspect the recorded XP trace"
    else note="Recorded portion only  |  Level-up was not observed" end
    if model.recoveredSteps then note=note.."  |  XP steps restored from award log"
    elseif model.compacted then note=note.."  |  Older XP awards grouped" end
    local cards=frame.cards
    Card(cards[1],"TIME AT LEVEL",Duration(model.atLevel),model.partial and "Observed time" or "Played time")
    Card(cards[2],"AVG XP / HOUR",Amount(model.average),"From recorded XP")
    Card(cards[3],"XP RECORDED",Amount(model.gained),"Since first sample")
    UpdateActivityCards(frame,model.level,false)
    PCS.PaintLevelTrackerPlot(frame.plot,model,note)
end
