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

PCS.defaultJourneyEventSounds = {
    death           = { id = 316775, name = "Error", volume = 1 },
    levelUp         = { id = 316769, name = "Fanfare", volume = 1 },
    rare            = { id = 333048, name = "Housing Endeavors Task Complete Toast", volume = 1 },
    dungeon         = { id = 325758, name = "Housing Endeavors Reward Tier Complete", volume = 1 },
    raid            = { id = 325758, name = "Housing Endeavors Reward Tier Complete", volume = 1 },
    worldBoss       = { id = 325758, name = "Housing Endeavors Reward Tier Complete", volume = 1 },
    pvp             = { id = 165951, name = "Ui Adventures Death Enemy", volume = 1 },
    flight          = { id = 316461, name = "Housing Enter Exterior Edit Mode", volume = 1 },
    enteredInstance = { id = 316776, name = "GateOpen", volume = 1 },
    exitedInstance  = { id = 8458,   name = "Pvp Enter Queue", volume = 1 },
    login           = { id = 316773, name = "Bell", volume = 1 },
    vendorSales     = { id = 316770, name = "Gold", volume = 1 },
    repairs         = { id = 7994,   name = "Item Repair", volume = 1 },
    classTrainer    = { id = 316770, name = "Gold", volume = 1 },
    killXP          = { id = 12189,  name = "Guild Vault Close", volume = 1 },
    killNoXP        = { id = 12189,  name = "Guild Vault Close", volume = 1 },
    explorationXP   = { id = 3081,   name = "Tell Message", volume = 1 },
    questXP         = { id = 3081,   name = "Tell Message", volume = 1 },
    weaponSkill     = { id = 1221,   name = "Pick Up Gems", volume = 1 },
    classSkill      = { id = 272318, name = "Account Store Close", volume = 1 },
}

function PCS.CopyDefaultJourneyEventSounds()
    local copy = {}
    for key, entry in pairs(PCS.defaultJourneyEventSounds) do
        copy[key] = { id = entry.id, name = entry.name, volume = entry.volume }
    end
    return copy
end

function PCS.ResetJourneyEventSoundsToDefaults()
    if not PCS.db then return false end
    PCS.db.journeyEventSounds = PCS.CopyDefaultJourneyEventSounds()
    PCS.db.journeyEventSoundsSeeded = true
    PCS.db.journeyClassTrainerSoundSeeded = true
    return true
end

function PCS.NormalizeLevelSettings(db)
    -- Discard the retired third-party atlas preference; preserve all journey data.
    db.journeyUseOpenMapAtlas=nil
    local defaults={
        levelTrackerCurrent=false, levelTrackerEndgame=false, levelPopoutEndgame=false, levelTrackerZoom=false,
        levelActivityColors=true, levelRestedGlow=true, levelMilestoneOnLine=false,
        levelTrackerRefresh=1, levelForecastRefresh=10, levelEndgameRefresh=1, levelPopoutOpen=false, levelPopoutScale=1,
        levelXPMarkers=true, levelXPMarkersTop=false, levelXPLabelsAlways=false, levelMilestones=true,
        journeyReplayRecording=true, journeyReplayZoneView=false, journeyReplayFollow=false, journeyTerrainAlways=true, journeyTerrainThreshold=50, journeyLimitTrail=true, journeyFadeTrail=true, journeyTrailYards=2000, journeyReplaySpeed=120, journeyRouteInterval=3, journeyReplayScale=1, journeyReplayFullscreen=false,
        journeyLevelTicks=true, journeyRoomTicks=true, journeySkipAFK=false, journeySkipInstances=false, journeyKeepThinTrail=false,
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
    local alreadySeeded=PCS.Public(db.journeyEventSoundsSeeded) and db.journeyEventSoundsSeeded==true
    local ctSeeded=PCS.Public(db.journeyClassTrainerSoundSeeded) and db.journeyClassTrainerSoundSeeded==true
    local rawSounds=PCS.Public(db.journeyEventSounds) and type(db.journeyEventSounds)=="table" and db.journeyEventSounds or {}
    local cleaned={}
    for _,def in ipairs(PCS.levelMilestoneTypes) do
        local entry=rawSounds[def.key]
        if PCS.Public(entry) and type(entry)=="table" and PCS.Number(entry.id) and entry.id>0 and entry.id==math.floor(entry.id) then
            local vol=PCS.Number(entry.volume) and Step(entry.volume,1,0,1,.05) or 1
            local name=PCS.Public(entry.name) and type(entry.name)=="string" and entry.name~="" and entry.name:sub(1,80) or ("SoundKit #"..entry.id)
            cleaned[def.key]={id=entry.id,name=name,volume=vol}
        end
    end
    if alreadySeeded or next(cleaned)~=nil then
        db.journeyEventSounds=cleaned
        if alreadySeeded and not ctSeeded and next(cleaned)~=nil and cleaned.classTrainer==nil then
            local ct=PCS.defaultJourneyEventSounds.classTrainer
            if ct then cleaned.classTrainer={id=ct.id,name=ct.name,volume=ct.volume} end
        end
    else
        db.journeyEventSounds=PCS.CopyDefaultJourneyEventSounds()
    end
    db.journeyEventSoundsSeeded=true
    db.journeyClassTrainerSoundSeeded=true
    local function LegacyPopupDefault(def)
        if def.key=="vendorSales" then return db.journeyVendorSales~=false end
        if def.key=="repairs" then return db.journeyRepairs~=false end
        if def.key=="specSwitch" then return db.journeySpecSwitches~=false end
        if def.skillEvent then return db.journeySkillEvents~=false end
        return true
    end
    local rawPopups=PCS.Public(db.journeyEventPopups) and type(db.journeyEventPopups)=="table" and db.journeyEventPopups or nil
    local rawTicks=PCS.Public(db.journeyTimelineTicks) and type(db.journeyTimelineTicks)=="table" and db.journeyTimelineTicks or nil
    db.journeyEventPopups,db.journeyTimelineTicks={},{}
    for _,def in ipairs(PCS.levelMilestoneTypes) do
        local pv=rawPopups and rawPopups[def.key]
        if PCS.Public(pv) and type(pv)=="boolean" then
            db.journeyEventPopups[def.key]=pv
        else
            db.journeyEventPopups[def.key]=LegacyPopupDefault(def)
        end
        local tv=rawTicks and rawTicks[def.key]
        if PCS.Public(tv) and type(tv)=="boolean" then
            db.journeyTimelineTicks[def.key]=tv
        else
            db.journeyTimelineTicks[def.key]=db.journeyEventPopups[def.key]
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

function PCS.JourneyEventAnimated(kind)
    local def=PCS.levelMilestoneTypes[kind]
    if not def then return false end
    local map=PCS.db and PCS.db.journeyEventPopups
    if type(map)=="table" and map[def.key]~=nil then return map[def.key]==true end
    return true
end

function PCS.JourneyEventOnTimeline(kind)
    local def=PCS.levelMilestoneTypes[kind]
    if not def then return false end
    local map=PCS.db and PCS.db.journeyTimelineTicks
    if type(map)=="table" and map[def.key]~=nil then return map[def.key]==true end
    return true
end

function PCS.SetJourneyEventAnimated(key,enabled)
    if not (PCS.db and PCS.Public(key) and type(key)=="string" and key~="") then return false end
    local def
    for _,d in ipairs(PCS.levelMilestoneTypes) do
        if d.key==key then def=d;break end
    end
    if not def then return false end
    if type(PCS.db.journeyEventPopups)~="table" then PCS.db.journeyEventPopups={} end
    local flag=enabled==true
    PCS.db.journeyEventPopups[key]=flag
    if key=="vendorSales" then PCS.db.journeyVendorSales=flag
    elseif key=="repairs" then PCS.db.journeyRepairs=flag
    elseif key=="specSwitch" then PCS.db.journeySpecSwitches=flag
    elseif def.skillEvent then
        local anySkill=false
        for _,d in ipairs(PCS.levelMilestoneTypes) do
            if d.skillEvent and PCS.db.journeyEventPopups[d.key]~=false then anySkill=true;break end
        end
        PCS.db.journeySkillEvents=anySkill
    end
    return true
end

function PCS.SetJourneyEventOnTimeline(key,enabled)
    if not (PCS.db and PCS.Public(key) and type(key)=="string" and key~="") then return false end
    local valid=false
    for _,d in ipairs(PCS.levelMilestoneTypes) do
        if d.key==key then valid=true;break end
    end
    if not valid then return false end
    if type(PCS.db.journeyTimelineTicks)~="table" then PCS.db.journeyTimelineTicks={} end
    PCS.db.journeyTimelineTicks[key]=(enabled==true)
    return true
end
