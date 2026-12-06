local _,PCS=...
local muted=PCS.UI.C.muted
local paintedStages={"Stitched zones","Continents, zones","Overview, continents, zones","Overview, continents, zones"}
local terrainStages={"Stitched zones","Stitched zones, terrain","Continents, zones, terrain","Overview, continents, zones, terrain"}

local function Label(parent,text,size,x,y,width)
    local label=PCS.UIFont(parent,text,size)
    label:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y)
    label:SetWidth(width)
    label:SetJustifyH("LEFT")
    label:SetTextColor(unpack(muted))
    PCS.PutUI(label,text)
    return label
end

local function Button(parent,text,x,y,width,action)
    local button=PCS.UIButton(parent,text,width,action)
    button:SetHeight(23)
    button:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y)
    return button
end

local function Panel(frame,w,h)
    local p=CreateFrame("Frame",nil,frame)
    p:SetSize(w,h)
    p:SetPoint("CENTER",frame,"CENTER",0,6)
    p:SetFrameLevel(frame.mapOverlay:GetFrameLevel()+20)
    p:EnableMouse(true)
    p:EnableMouseWheel(true)
    PCS.UIPanel(p,.99,{crown=true,corners=true,headerH=38})
    p:Hide()
    return p
end

local function ArtworkRow(panel,text,y,change,valueWidth)
    Label(panel,text,12,16,y-6,185)
    return {
        down=Button(panel,"-",208,y,26,function() change(-1) end),
        value=Label(panel,"",12,249,y-6,valueWidth or 190),
        up=Button(panel,"+",460,y,26,function() change(1) end),
    }
end

local function SetArtworkRow(row,text,down,up)
    PCS.PutUI(row.value,text)
    row.down:SetEnabled(down)
    row.up:SetEnabled(up)
end

function PCS.InitJourneySettings(frame,rebuild)
    local main=Panel(frame,542,302)
    local pins=Panel(frame,542,110+math.ceil(#PCS.levelMilestoneTypes/3)*31)
    local trail=Panel(frame,430,246)
    local artwork=Panel(frame,502,339)
    frame.artworkPanel=artwork
    frame.settingsPanel,frame.pinsPanel,frame.trailPanel=main,pins,trail
    local mainTitle=PCS.UIFont(main,"JOURNEY SETTINGS",15);mainTitle:SetPoint("TOPLEFT",main,"TOPLEFT",26,-15);mainTitle:SetWidth(340)
    Button(main,"Close",462,-12,64,function() main:Hide() end):SetUIStyle("close")
    local function RefreshMapArt()
        PCS.UpdateJourneySettings(frame)
        frame.detailDirty=true
        PCS.ApplyJourneyReplayMapView(frame)
    end
    Button(main,"Map Artwork…",16,-51,151,function() main:Hide();artwork:Show() end)
    Button(main,"Map Pin Events…",184,-51,151,function() main:Hide();pins:Show() end)
    Button(main,"Trail Settings…",352,-51,174,function() main:Hide();trail:Show() end)
    local artTitle=PCS.UIFont(artwork,"MAP ARTWORK",15);artTitle:SetPoint("TOPLEFT",artwork,"TOPLEFT",26,-15);artTitle:SetWidth(340)
    Button(artwork,"Back",422,-12,64,function() artwork:Hide();main:Show() end)
    frame.artworkLayerCount=ArtworkRow(artwork,"Maximum zoom layers",-51,function(delta)
        PCS.SetJourneyMapLayerCount(PCS.db,PCS.db.journeyMapLayerCount+delta)
        RefreshMapArt()
    end)
    frame.artworkStages=Label(artwork,"",11,16,-82,470)
    Label(artwork,"Zone view uses the layers available for the area.",11,16,-99,470)
    frame.artworkBlendWidth=ArtworkRow(artwork,"Blend width",-129,function(delta)
        PCS.SetJourneyMapBlendWidth(PCS.db,PCS.db.journeyMapBlendWidth+delta*5)
        RefreshMapArt()
    end)
    Label(artwork,"Wider blends fade between maps over more of the zoom range.",11,16,-160,470)
    frame.artworkZoneThreshold=ArtworkRow(artwork,"World zone threshold",-194,function(delta)
        local _,_,threshold=PCS.JourneyWorldPaintedStages(PCS.db)
        local grid=threshold*20
        local step=delta>0 and math.floor(grid+1e-6)+1 or math.ceil(grid-1e-6)-1
        PCS.SetJourneyZoneThreshold(PCS.db,step*5)
        RefreshMapArt()
    end,132)
    frame.artworkZoneDefault=Button(artwork,"Reset",386,-194,65,function()
        PCS.SetJourneyZoneThreshold(PCS.db,nil)
        RefreshMapArt()
    end)
    frame.terrainToggle=Button(artwork,"Close-up Terrain: On",16,-233,180,function()
        PCS.db.journeyTerrainAlways=not PCS.db.journeyTerrainAlways
        RefreshMapArt()
    end)
    frame.terrainHint=Label(artwork,"",11,208,-239,278)
    frame.artworkTerrainThreshold=ArtworkRow(artwork,"Terrain threshold",-272,function(delta)
        PCS.SetJourneyTerrainThreshold(PCS.db,PCS.db.journeyTerrainThreshold+delta*5)
        RefreshMapArt()
    end)
    Label(artwork,"Higher thresholds move transitions closer to maximum zoom.",11,16,-303,470)

    frame.recordStatus=Label(main,"",11,16,-93,328)
    local function Interval(delta)
        PCS.SetJourneyRouteInterval(PCS.db.journeyRouteInterval+delta)
        PCS.UpdateJourneySettings(frame)
    end
    Button(main,"-",350,-87,24,function() Interval(-1) end)
    frame.interval=Label(main,"",11,382,-93,94)
    frame.intervalUp=Button(main,"+",499,-87,26,function() Interval(1) end)

    Button(main,"Recover Older History",16,-123,176,function()
        PCS.PollHistory()
        local count,seconds=PCS.RecoverJourneyHistory(PCS.history)
        rebuild()
        PCS.PutUI(main.recoveryStatus,count>0 and
            (count.." time ranges recovered (~"..PCS.LevelTrackerDuration(seconds).."). Timed deaths are also checked.") or
            "No timed ranges found. Any older deaths with a saved location can still show their zone.")
    end)
    Button(main,"Export All Data",368,-123,158,PCS.OpenPersonalStatsExport)
    Button(main,"Clear Estimates",201,-123,158,function()
        PCS.ClearJourneyRecovery(PCS.history)
        rebuild()
        PCS.PutUI(main.recoveryStatus,"Recovered estimates cleared. Measured recording is unchanged.")
    end)
    Label(main,"Recovery uses timed visits, bosses and death locations. It never adds a route.",11,16,-158,508)
    Label(main,"Untimed zone totals cannot reconstruct the order of visits.",11,16,-177,508)
    main.recoveryStatus=Label(main,"",11,16,-200,508)
    frame.levelTicksToggle=Button(main,"Level Ticks: On",16,-233,151,function()
        PCS.db.journeyLevelTicks=not PCS.db.journeyLevelTicks
        PCS.UpdateJourneySettings(frame)
        frame.refreshLevelTicks()
    end)
    frame.popupToggles={}
    for i,option in ipairs(PCS.journeyPopupOptions) do
        local kind,setting=unpack(option)
        local x,y=176+((i-1)%2)*176,-233-math.floor((i-1)/2)*32
        frame.popupToggles[kind]=Button(main,"",x,y,166,function()
            PCS.db[setting]=not PCS.db[setting]
            PCS.UpdateJourneySettings(frame)
            rebuild(true)
        end)
    end

    frame.skillPopups=Button(main,"",352,-265,166,function()
        PCS.db.journeySkillEvents=not PCS.db.journeySkillEvents
        PCS.UpdateJourneySettings(frame);rebuild(true)
    end)

    local trailTitle=PCS.UIFont(trail,"JOURNEY TRAIL",15);trailTitle:SetPoint("TOPLEFT",trail,"TOPLEFT",26,-15);trailTitle:SetWidth(315)
    Button(trail,"Back",350,-12,64,function() trail:Hide();main:Show() end)
    local function UpdateTrail()
        PCS.UpdateJourneySettings(frame)
        frame.trailDirty=true
        PCS.UpdateJourneyTrail(frame)
    end
    frame.trailLimit=Button(trail,"Limit Trail: On",16,-50,174,function()
        PCS.db.journeyLimitTrail=not PCS.db.journeyLimitTrail;UpdateTrail()
    end)
    frame.trailFade=Button(trail,"Fade Older Trail: On",205,-50,209,function()
        PCS.db.journeyFadeTrail=not PCS.db.journeyFadeTrail;UpdateTrail()
    end)
    Label(trail,"Full-strength distance",11,16,-93,180)
    local function ChangeYards(delta)
        PCS.db.journeyTrailYards=math.max(250,math.min(20000,PCS.db.journeyTrailYards+delta))
        UpdateTrail()
    end
    Button(trail,"-",205,-88,36,function() ChangeYards(-250) end)
    frame.trailYards=Label(trail,"",13,254,-93,113)
    Button(trail,"+",378,-88,36,function() ChangeYards(250) end)
    frame.trailKeep=Button(trail,"Keep Thin Trail: Off",16,-122,205,function()
        PCS.db.journeyKeepThinTrail=not PCS.db.journeyKeepThinTrail;UpdateTrail()
    end)
    Label(trail,"Keep Thin Trail retains the older route when Limit Trail is on.",11,16,-157,397)
    Label(trail,"With the limit off, the route uses the full stroke.",11,16,-178,397)
    Label(trail,"With both fading and Keep Thin Trail off, older sections are hidden.",11,16,-199,397)

    local pinsTitle=PCS.UIFont(pins,"JOURNEY MAP PINS",15);pinsTitle:SetPoint("TOPLEFT",pins,"TOPLEFT",26,-15);pinsTitle:SetWidth(350)
    Button(pins,"Back",462,-12,64,function() pins:Hide();main:Show() end)
    Label(pins,"Leave selected event icons on the map after they play.",11,16,-47,508)
    Label(pins,"Visible events still animate. Pins require a recorded route position.",11,16,-65,508)
    frame.pinChoices={}
    local function AddPin(kind,i)
        local def=PCS.levelMilestoneTypes[kind]
        local col,row=(i-1)%3,math.floor((i-1)/3)
        local x,y=16+col*171,-93-row*31
        local choice
        choice=Button(pins,def.label,x,y,166,function()
            local map=PCS.db.journeyLeavePins
            map[def.key]=not map[def.key] or nil
            PCS.UpdateJourneySettings(frame)
            PCS.InvalidateJourneyPins(frame)
            PCS.UpdateJourneyPins(frame)
        end)
        frame.pinChoices[def.key]=choice
    end
    for kind in ipairs(PCS.levelMilestoneTypes) do AddPin(kind,kind) end
    PCS.UpdateJourneySettings(frame)
end

function PCS.UpdateJourneySettings(frame)
    local db=PCS.db
    PCS.PutUI(frame.mapMode.label,db.journeyReplayZoneView and "Map: Zone" or "Map: World")
    PCS.PutUI(frame.recordStatus,"Location recording: "..(db.journeyReplayRecording and "On" or "Off").."   |   /amxlt record on/off")
    PCS.PutUI(frame.interval,"Sample: "..db.journeyRouteInterval.."s")
    local count,width,threshold=db.journeyMapLayerCount,db.journeyMapBlendWidth,db.journeyTerrainThreshold
    local terrain=count>1 and db.journeyTerrainAlways
    SetArtworkRow(frame.artworkLayerCount,count==1 and "1 (painted only)" or tostring(count),count>1,count<4)
    PCS.PutUI(frame.artworkStages,"World view: "..(terrain and terrainStages or paintedStages)[count])
    SetArtworkRow(frame.artworkBlendWidth,width==0 and "Off (instant)" or width.."% of the zoom range",
        count>1 and width>0,count>1 and width<30)
    local paintedCount,_,zoneThreshold=PCS.JourneyWorldPaintedStages(db)
    local hasZoneTransition=paintedCount>=2
    local zonePercent=math.floor(zoneThreshold*1000+.5)/10
    local zoneText=db.journeyZoneThreshold and "%g%% of zoom" or "%g%% of zoom (default)"
    SetArtworkRow(frame.artworkZoneThreshold,
        hasZoneTransition and zoneText:format(zonePercent) or "Layer unavailable",
        hasZoneTransition and zoneThreshold>.05,hasZoneTransition and zoneThreshold<1)
    frame.artworkZoneDefault:SetEnabled(hasZoneTransition and db.journeyZoneThreshold~=nil)
    PCS.PutUI(frame.terrainToggle.label,terrain and "Close-up Terrain: On" or "Close-up Terrain: Off")
    frame.terrainToggle:SetEnabled(count>1)
    PCS.HighlightTrackerButton(frame.terrainToggle,terrain and count>1)
    PCS.PutUI(frame.terrainHint,count==1 and "Requires at least two zoom layers." or
        (terrain and "Uses terrain where tiles are available." or "Painted artwork at every zoom."))
    SetArtworkRow(frame.artworkTerrainThreshold,threshold.."% of the zoom range",
        terrain and threshold>5,terrain and threshold<100)
    PCS.PutUI(frame.trailLimit.label,db.journeyLimitTrail and "Limit Trail: On" or "Limit Trail: Off")
    PCS.PutUI(frame.trailFade.label,db.journeyFadeTrail and "Fade Older Trail: On" or "Fade Older Trail: Off")
    PCS.PutUI(frame.trailKeep.label,db.journeyKeepThinTrail and "Keep Thin Trail: On" or "Keep Thin Trail: Off")
    PCS.HighlightTrackerButton(frame.trailLimit,db.journeyLimitTrail==true)
    PCS.HighlightTrackerButton(frame.trailFade,db.journeyFadeTrail==true)
    PCS.HighlightTrackerButton(frame.trailKeep,db.journeyKeepThinTrail==true)
    PCS.PutUI(frame.trailYards,PCS.FormatNumber(db.journeyTrailYards).." yd")
    PCS.PutUI(frame.levelTicksToggle.label,db.journeyLevelTicks and "Level Ticks: On" or "Level Ticks: Off")
    PCS.PutUI(frame.skillPopups.label,db.journeySkillEvents and "Trades & Skills: On" or "Trades & Skills: Off")
    PCS.HighlightTrackerButton(frame.levelTicksToggle,db.journeyLevelTicks==true)
    PCS.HighlightTrackerButton(frame.skillPopups,db.journeySkillEvents==true)
    for _,option in ipairs(PCS.journeyPopupOptions) do
        local kind,key=unpack(option)
        local def=PCS.levelMilestoneTypes[kind]
        PCS.PutUI(frame.popupToggles[kind].label,def.label..(db[key] and ": On" or ": Off"))
        PCS.HighlightTrackerButton(frame.popupToggles[kind],db[key]==true)
    end
    for _,def in ipairs(PCS.levelMilestoneTypes) do
        PCS.PutUI(frame.pinChoices[def.key].label,(db.journeyLeavePins[def.key] and "On  |  " or "Off  |  ")..def.label)
        PCS.HighlightTrackerButton(frame.pinChoices[def.key],db.journeyLeavePins[def.key]==true)
    end
end

function PCS.ToggleJourneySettings(frame)
    if frame.settingsPanel:IsShown() or frame.pinsPanel:IsShown() or frame.trailPanel:IsShown() or frame.artworkPanel:IsShown() then
        frame.settingsPanel:Hide();frame.pinsPanel:Hide();frame.trailPanel:Hide();frame.artworkPanel:Hide()
    else
        PCS.UpdateJourneySettings(frame)
        frame.settingsPanel:Show()
    end
end
