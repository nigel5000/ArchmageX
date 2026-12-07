local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("LevelTracker") or _AMX
local saved,history,active,activeKind,activeMap,activeInstance,paused,lastSample
local split={
    {"Elwynn Forest",20},{"Westfall",30},{"Redridge Mountains",25},{"Duskwood",10},
    {"Stormwind City",5},{"Ironforge",1},{"Dun Morogh",1},{"Loch Modan",1},
    {"The Barrens",1},{"Stonetalon Mountains",1},{"Desolace",1},{"Dustwallow Marsh",1},
    {"Hillsbrad Foothills",1},{"Eastern Plaguelands",1},{"Tirisfal Glades",1},
}
local aliases={Stormwind="Stormwind City",Barrens="The Barrens"}
local legacyMap={
    ["Sentinel Tower"]=1436,["Sentinel Hill"]=1436,
    ["Goldshire"]=1429,["Northshire"]=1429,["Northshire Valley"]=1429,
    ["Scarlet Raven Tavern"]=1431,["The Scarlet Raven Tavern"]=1431,
    ["Scarlet Raven Inn"]=1431,["The Scarlet Raven"]=1431,
    ["Trade District"]=1453,["Cathedral Square"]=1453,["Dwarven District"]=1453,
    ["Mage Quarter"]=1453,["Stormwind Harbor"]=1453,["Stormwind Keep"]=1453,
    ["The Great Forge"]=1455,["Hall of Explorers"]=1455,["The Military Ward"]=1455,
    ["Valley of Strength"]=1454,["Valley of Honor"]=1454,["Valley of Wisdom"]=1454,
}
local legacyParent={
    [1429]="Elwynn Forest",[1431]="Duskwood",[1436]="Westfall",
    [1453]="Stormwind City",[1454]="Orgrimmar",[1455]="Ironforge",
}
local worldAreas=PCS.WorldZoneAreas
local mapLabels,mapRoots,knownWorldNames={},{},nil
local instanceTypes={party="dungeon",raid="raid",pvp="pvp",arena="pvp",scenario="other"}
local locationKinds={"world","dungeon","raid","pvp","other"}
local sortFields={name=true,recorded=true,recovered=true,estimated=true,total=true}
local unidentifiedDungeon,deadmines="Unidentified Dungeon","The Deadmines"

local function Table(v) return PCS.Public(v) and type(v)=="table" end
local function Seconds(v) return PCS.Number(v) and v>=0 end
local function Name(v) return PCS.Public(v) and type(v)=="string" and v~="" end

local function WorldLabel(name) return aliases[name] or name end

local function MapZone(mapID)
    if not PCS.Number(mapID) or mapID<=0 or not C_Map then return end
    local cached=mapLabels[mapID]
    if cached then return cached,mapRoots[mapID] end
    local zoneType=Enum and Enum.UIMapType and Enum.UIMapType.Zone
    local id,nearest,nearestID=mapID,nil,nil
    for _=1,12 do
        local info=PCS.Read(C_Map.GetMapInfo,id)
        if not Table(info) then return end -- a map may still be loading
        if Name(info.name) then
            if worldAreas[id] then
                local label=WorldLabel(info.name)
                mapLabels[mapID],mapRoots[mapID]=label,id
                return label,id
            end
            if not nearest and zoneType and PCS.Public(info.mapType) and info.mapType==zoneType then
                nearest,nearestID=WorldLabel(info.name),id
            end
        end
        local parent=info.parentMapID
        if not PCS.Number(parent) or parent<=0 or parent==id then break end
        id=parent
    end
    if nearest then mapLabels[mapID],mapRoots[mapID]=nearest,nearestID end
    return nearest,nearestID
end

local function WorldRoots()
    if knownWorldNames then return knownWorldNames end
    local roots={}
    for mapID,areaIDs in pairs(worldAreas) do
        local label=MapZone(mapID)
        if label then
            roots[label]=label
            local area=C_Map and PCS.Read(C_Map.GetAreaInfo,areaIDs[1])
            if Name(area) then roots[area]=label end
        end
    end
    if roots["Elwynn Forest"] or MapZone(1429) then knownWorldNames=roots end
    return roots
end

local function LegacyLabel(name)
    local id=legacyMap[name]
    if id then return MapZone(id) or legacyParent[id] end
    return aliases[name]
end

local historicalNames
function PCS.JourneyHistoricalWorldMaps(refresh)
    if historicalNames and not refresh then return historicalNames end
    local names={}
    local function Add(name,label,id)
        if not Name(name) or not Name(label) then return end
        local old=names[name]
        if old==nil then names[name]={label,id}
        elseif old and old[2]~=id then names[name]=false end
    end
    for id,areaIDs in pairs(worldAreas) do
        local label=MapZone(id)
        if label then
            Add(label,label,id)
            for _,areaID in ipairs(areaIDs) do Add(PCS.Read(C_Map and C_Map.GetAreaInfo,areaID),label,id) end
        end
    end
    for name,id in pairs(legacyMap) do Add(name,MapZone(id) or legacyParent[id],id) end
    for name,label in pairs(aliases) do names[name]=names[label] end
    if C_Map and names["Westfall"] and names["Elwynn Forest"] then historicalNames=names end
    return names
end

local function AddSavedTime(times,kind,name,seconds)
    -- Apply explicit names on every load, including on characters that
    -- already ran the broader client-data migration.
    if kind=="world" then name=LegacyLabel(name) or name end
    times[name]=(times[name] or 0)+seconds
end

local function FallbackWorldLabel(name)
    if not Name(name) then return end
    local label=LegacyLabel(name) or WorldRoots()[name]
    if label then return label end
    if not C_Map or not C_Map.GetBestMapForUnit then return WorldLabel(name) end
end

local function MigrateWorldTimes()
    if saved.worldZoneSchema==1 then return end
    local old=saved.locationTimes.world
    if not next(old) then saved.worldZoneSchema=1;return end
    -- If the map data is still loading, retry when we enter the world.
    if not C_Map or not MapZone(1429) or not Name(PCS.Read(C_Map.GetAreaInfo,12)) then return end
    local roots,matches=WorldRoots(),{}
    for mapID,areaIDs in pairs(worldAreas) do
        local label=MapZone(mapID)
        if label then
            for index=2,#areaIDs do
                local area=PCS.Read(C_Map.GetAreaInfo,areaIDs[index])
                if Name(area) and old[area] and not roots[area] then
                    if matches[area]==nil then matches[area]=label
                    elseif matches[area]~=label then matches[area]=false end
                end
            end
        end
    end
    local merged={}
    for name,value in pairs(old) do
        local label=roots[name] or (matches[name]~=false and (matches[name] or LegacyLabel(name))) or name
        merged[label]=(merged[label] or 0)+value
    end
    saved.locationTimes.world=merged
    saved.worldZoneSchema=1
end

local function ZoneName()
    local kind,name,id=PCS.ReadTrackedInstance()
    if instanceTypes[kind] then
        if not Name(name) then
            local fallback={dungeon="Unidentified Dungeon",raid="Unidentified Raid",pvp="Unidentified PvP Area",other="Unidentified Instance"}
            return fallback[instanceTypes[kind]],instanceTypes[kind]
        end
        local map
        if PCS.Number(id) and id>1 and id==math.floor(id) then
            local best=PCS.Read(C_Map and C_Map.GetBestMapForUnit,"player")
            map=PCS.JourneyInstanceMap(best,id,name)
        else id=nil end
        return PCS.CanonicalDungeonZone(name),instanceTypes[kind],map,id
    end
    local mapped,mapID
    if C_Map then mapped,mapID=MapZone(PCS.Read(C_Map.GetBestMapForUnit,"player")) end
    if mapped then return LegacyLabel(mapped) or mapped,"world",legacyMap[mapped] or mapID end
    local label=FallbackWorldLabel(PCS.Read(GetRealZoneText)) or FallbackWorldLabel(PCS.Read(GetZoneText))
    if label then return label,"world" end
end

function PCS.JourneyReplayLocation()
    if not paused then return active,activeKind,activeMap,activeInstance end
end

function PCS.InitializeZoneTime(characterHistory,online)
    history=characterHistory
    local existed=Table(history.zoneTime)
    if not existed then history.zoneTime={} end
    saved=history.zoneTime
    local old=Table(saved.locationTimes) and saved.locationTimes or {}
    local valid={}
    for _,kind in ipairs(locationKinds) do
        local data={}
        if Table(old[kind]) then
            for name,seconds in pairs(old[kind]) do
                if Name(name) and Seconds(seconds) and seconds>0 then AddSavedTime(data,kind,name,seconds) end
            end
        end
        valid[kind]=data
    end
    local savedKinds=Table(saved.dungeons) and saved.dungeons or {}
    if Table(saved.recorded) then
        for name,value in pairs(saved.recorded) do
            if Name(name) and Seconds(value) and value>0 then
                local kind=savedKinds[name]==true and "dungeon" or PCS.KnownLocationKind(name) or "world"
                local label=PCS.CanonicalDungeonZone(name)
                AddSavedTime(valid[kind],kind,label,value)
            end
        end
    end
    saved.locationTimes,saved.recorded,saved.dungeons=valid,nil,nil
    if not Table(saved.locationSort) then saved.locationSort={} end
    if not Seconds(saved.sinceStart) then saved.sinceStart=0 end
    if not Seconds(saved.earlier) then saved.earlier=nil end
    if not Seconds(saved.unresolved) then saved.unresolved=0 end
    saved.applySplit=PCS.Public(saved.applySplit) and saved.applySplit==true
    MigrateWorldTimes()
    PCS.PrepareDungeonZoneHistory(history,saved,existed)
    paused,active,activeKind,activeMap,activeInstance,lastSample=not online,nil,nil,nil,nil,nil
    if online then PCS.UpdateZoneTime(true) end
end

function PCS.UpdateZoneTime(inWorld)
    if not saved then return end
    if inWorld~=nil then paused=not inWorld end
    if paused then active,activeKind,activeMap,activeInstance,lastSample=nil,nil,nil,nil,nil;return end
    if inWorld then MigrateWorldTimes() end
    active,activeKind,activeMap,activeInstance=ZoneName()
    lastSample=PCS.Read(GetTime)
end

function PCS.PollZoneTime(now)
    if saved and not paused and Seconds(now) and
        (not Seconds(lastSample) or now-lastSample>=1) then PCS.UpdateZoneTime() end
end

function PCS.AccumulateZoneTime(delta)
    if not saved or not Seconds(delta) or delta==0 then return end
    -- Keep elapsed time even across loading screens for the /played baseline,
    -- but never attribute a loading screen to the previous or next zone.
    if saved.earlier==nil then saved.sinceStart=saved.sinceStart+delta end
    if paused then return end
    if active then
        local times=saved.locationTimes[activeKind]
        times[active]=(times[active] or 0)+delta
    else saved.unresolved=saved.unresolved+delta end
end

function PCS.ObserveZoneTimePlayed(total)
    if not saved or not Seconds(total) then return end
    if saved.earlier==nil then
        local missing=math.floor(math.max(0,total-saved.sinceStart)+.5)
        -- /played is reported in whole seconds. Ignore the startup/rounding
        -- difference on a brand-new character.
        saved.earlier=missing<=1 and 0 or missing
    end
    PCS.RecoverDungeonZoneHistory(history,saved,total)
end

function PCS.SetZoneTimeEstimate(value)
    if saved and saved.earlier and saved.earlier>0 then saved.applySplit=value==true end
end

function PCS.AssignDeadminesTime(undo)
    if not saved then return end
    local previous=Seconds(saved.deadminesAssignment) and saved.deadminesAssignment or 0
    if undo then
        saved.deadminesAssignment=nil
        return previous>0 and previous or nil
    end
    local dungeons=saved.recoveredDungeons
    if not Table(dungeons) and Table(saved.dungeonRecoveryBounds) then return nil,"pending" end
    local row=Table(dungeons) and dungeons[unidentifiedDungeon]
    if not Table(row) or not Seconds(row.seconds) or row.seconds<=previous then return end
    saved.deadminesAssignment=row.seconds
    return row.seconds-previous
end

function PCS.GetLocationSort(view)
    local sort=saved and saved.locationSort[view]
    if Table(sort) and PCS.Public(sort.key) and sortFields[sort.key] and PCS.Public(sort.descending) then
        return sort.key,sort.descending==true
    end
    return "total",true
end

function PCS.SetLocationSort(view,key)
    if not saved or not sortFields[key] then return end
    local previous,descending=PCS.GetLocationSort(view)
    local nextDirection
    if previous==key then nextDirection=not descending else nextDirection=key~="name" end
    saved.locationSort[view]={key=key,descending=nextDirection}
end

local function Estimate(total)
    local estimates,remainders,left={},{},total
    for i,entry in ipairs(split) do
        local share=total*entry[2]/100
        local amount=math.floor(share)
        estimates[entry[1]]=amount;left=left-amount
        remainders[i]={i=i,value=share-amount}
    end
    table.sort(remainders,function(a,b) return a.value==b.value and a.i<b.i or a.value>b.value end)
    for i=1,left do
        local name=split[remainders[i].i][1]
        estimates[name]=estimates[name]+1
    end
    return estimates
end

function PCS.ImportedZoneTime()
    local archive=PCS.db and PCS.db.legacyArchive
    local legacy=Table(archive) and archive.history
    local locations=Table(legacy) and legacy.zoneTime
    if Table(locations) and Table(locations.locationTimes) then return locations end
    local zoneOnly=PCS.db and PCS.db.legacyZoneArchive
    if Table(zoneOnly) and Table(zoneOnly.locationTimes) then return zoneOnly end
end

function PCS.ZoneTimeList(imported)
    local saved=imported and PCS.ImportedZoneTime() or saved
    local rows,byName={},{}
    local result={rows=rows,recorded=0,estimated=0,recovered=0}
    if not saved then return result end
    local function GetRow(name,kind)
        local key=kind.."\031"..name
        local row=byName[key]
        if not row then
            row={name=name,kind=kind,dungeon=kind=="dungeon",recorded=0,estimated=0,recovered=0,inferred=0,total=0}
            rows[#rows+1]=row;byName[key]=row
        end
        return row
    end
    for _,kind in ipairs(locationKinds) do
        local locations=saved.locationTimes[kind]
        if Table(locations) then
            for name,value in pairs(locations) do
                if Name(name) and Seconds(value) and value>0 then
                    local row=GetRow(name,kind);row.recorded=value;row.total=value
                    result.recorded=result.recorded+value
                end
            end
        end
    end
    for _,pair in ipairs({{"dungeon","recoveredDungeons"},{"raid","recoveredRaids"},{"pvp","recoveredPvP"}}) do
        local dataByName=saved[pair[2]]
        if Table(dataByName) then
            for name,data in pairs(dataByName) do
                if Name(name) and Table(data) and Seconds(data.seconds) and data.seconds>0 then
                    local seconds=data.seconds
                    if pair[1]=="dungeon" and name==unidentifiedDungeon and Seconds(saved.deadminesAssignment) then
                        local assigned=math.min(seconds,saved.deadminesAssignment)
                        if assigned>0 then
                            local row=GetRow(deadmines,"dungeon")
                            row.recovered=row.recovered+assigned;row.total=row.total+assigned
                            seconds=seconds-assigned
                        end
                    end
                    if seconds>0 then
                        local row=GetRow(PCS.CanonicalDungeonZone(name),pair[1])
                        row.recovered=row.recovered+seconds
                        row.inferred=row.inferred+(Seconds(data.inferred) and math.min(seconds,data.inferred) or 0)
                        row.total=row.total+seconds
                    end
                    result.recovered=result.recovered+data.seconds
                end
            end
        end
    end
    result.earlier=Seconds(saved.earlier) and math.max(0,saved.earlier-math.floor(result.recovered+.5)) or nil
    result.pending,result.unanchored=Table(saved.dungeonRecoveryBounds),saved.dungeonUnanchored==true
    result.applied,result.current,result.unresolved=saved.applySplit,active,Seconds(saved.unresolved) and saved.unresolved or nil
    result.currentKind=activeKind
    if imported then result.current,result.currentKind=nil,nil end
    if saved.applySplit and result.earlier and result.earlier>0 then
        for name,value in pairs(Estimate(result.earlier)) do
            if value>0 then
                local row=GetRow(name,"world");row.estimated=value;row.total=row.total+value
            end
        end
        result.estimated=result.earlier
    end
    table.sort(rows,function(a,b) return a.total==b.total and a.name<b.name or a.total>b.total end)
    return result
end
