local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("LevelTracker") or _AMX
local function Step(value,fallback,minimum,maximum,step)
    if not PCS.Number(value) then value=fallback end
    return math.max(minimum,math.min(maximum,math.floor(value/step+.5)*step))
end

function PCS.SetJourneyTerrainThreshold(db,percent)
    db.journeyTerrainThreshold=Step(percent,50,5,100,5)
end

function PCS.SetJourneyZoneThreshold(db,percent)
    db.journeyZoneThreshold=PCS.Number(percent) and Step(percent,25,5,100,5) or nil
end

function PCS.SetJourneyMapLayerCount(db,count)
    db.journeyMapLayerCount=Step(count,4,1,4,1)
end

function PCS.SetJourneyMapBlendWidth(db,percent)
    db.journeyMapBlendWidth=Step(percent,15,0,30,5)
end

function PCS.NormalizeLevelSettings(db)
    -- Discard the retired third-party atlas preference; preserve all journey data.
    db.journeyUseOpenMapAtlas=nil
    local defaults={
        levelTrackerCurrent=false, levelTrackerEndgame=false, levelPopoutEndgame=false, levelTrackerZoom=false,
        levelActivityColors=true, levelRestedGlow=true, levelMilestoneOnLine=false,
        levelTrackerRefresh=1, levelForecastRefresh=10, levelEndgameRefresh=1, levelPopoutOpen=false, levelPopoutScale=1,
        levelXPMarkers=true, levelXPMarkersTop=false, levelXPLabelsAlways=false, levelMilestones=true,
        journeyReplayRecording=true, journeyReplayZoneView=false, journeyReplayFollow=false, journeyTerrainAlways=true, journeyTerrainThreshold=50, journeyLimitTrail=true, journeyFadeTrail=true, journeyTrailYards=2000, journeyReplaySpeed=120, journeyRouteInterval=3, journeyReplayScale=1,
        journeyLevelTicks=true, journeySkipAFK=false, journeySkipInstances=false, journeyKeepThinTrail=false,
        journeyVendorSales=true, journeyRepairs=true, journeySpecSwitches=true, journeySkillEvents=true,
        journeyHeatmap=false,journeyHideMap=false,journeySoundChannel="Master"}
    for key, value in pairs(defaults) do
        if not PCS.Public(db[key]) or type(db[key]) ~= type(value) then db[key] = value end
    end
    local pins=PCS.Public(db.journeyLeavePins) and type(db.journeyLeavePins)=="table" and db.journeyLeavePins or {}
    db.journeyLeavePins={}
    for _,def in ipairs(PCS.levelMilestoneTypes) do
        local value=pins[def.key]
        if PCS.Public(value) and value==true then db.journeyLeavePins[def.key]=true end
    end
    if db.journeySoundChannel~="Master" and db.journeySoundChannel~="SFX" and db.journeySoundChannel~="Dialog" then
        db.journeySoundChannel="Master"
    end
    local rawSounds=PCS.Public(db.journeyEventSounds) and type(db.journeyEventSounds)=="table" and db.journeyEventSounds or {}
    db.journeyEventSounds={}
    for _,def in ipairs(PCS.levelMilestoneTypes) do
        local entry=rawSounds[def.key]
        if PCS.Public(entry) and type(entry)=="table" and PCS.Number(entry.id) and entry.id>0 and entry.id==math.floor(entry.id) then
            local vol=PCS.Number(entry.volume) and Step(entry.volume,1,0,1,.05) or 1
            local name=PCS.Public(entry.name) and type(entry.name)=="string" and entry.name~="" and entry.name:sub(1,80) or ("SoundKit #"..entry.id)
            db.journeyEventSounds[def.key]={id=entry.id,name=name,volume=vol}
        end
    end
    PCS.SetJourneyTerrainThreshold(db,db.journeyTerrainThreshold)
    PCS.SetJourneyZoneThreshold(db,db.journeyZoneThreshold)
    PCS.SetJourneyMapLayerCount(db,db.journeyMapLayerCount)
    PCS.SetJourneyMapBlendWidth(db,db.journeyMapBlendWidth)
    local trail=PCS.Number(db.journeyTrailYards) and db.journeyTrailYards or defaults.journeyTrailYards
    db.journeyTrailYards=math.max(250,math.min(20000,math.floor(trail/250+.5)*250))
    local interval=PCS.Number(db.journeyRouteInterval) and db.journeyRouteInterval or defaults.journeyRouteInterval
    db.journeyRouteInterval=math.max(PCS.journeyRouteIntervalMin,math.min(PCS.journeyRouteIntervalMax,math.floor(interval+.5)))
    for key,range in pairs({levelTrackerRefresh=PCS.levelTrackerRefreshRange,levelForecastRefresh=PCS.levelForecastRefreshRange,
        levelEndgameRefresh=PCS.levelEndgameRefreshRange,levelPopoutScale=PCS.levelPopoutScaleRange}) do
        local v=PCS.Number(db[key]) and db[key] or defaults[key]
        db[key]=math.max(range[1],math.min(range[2],math.floor(v/range[3]+.5)*range[3]))
    end
    if not PCS.Public(db.levelPopoutCurrent) or type(db.levelPopoutCurrent)~="boolean" then db.levelPopoutCurrent=nil end
end
