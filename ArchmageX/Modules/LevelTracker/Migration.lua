local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("LevelTracker") or _AMX
local schema=1
local legacyFields={activeLevel=true,lastNativeTotal=true,completedItemSets=true,zoneTime=true,window=true}
local timing={elapsed=true,played=true,level=true,started=true,ended=true,completed=true,partialTime=true,
    nativeTime=true,nativeStartTotal=true,xpRate=true}
local function Table(v) return PCS.Public(v) and type(v)=="table" end
local function Owned(key)
    return type(key)=="string" and (key:match("^level") or key:match("^journey"))
end
local function Extract(old)
    local imported={history={levels={}}}
    local history=old.history
    for key,value in pairs(old) do if PCS.Public(key) and Owned(key) then imported[key]=PCS.Copy(value) end end
    for key,value in pairs(history) do
        if key~="levels" and (legacyFields[key] or PCS.Public(key) and Owned(key)) then
            imported.history[key]=PCS.Copy(value)
        end
    end
    for level,record in pairs(history.levels) do
        if PCS.Number(level) and Table(record) then
            local copy={}
            for key,value in pairs(record) do
                if timing[key] or PCS.Public(key) and Owned(key) then copy[key]=PCS.Copy(value) end
            end
            local deaths=Table(record.life) and record.life.deaths
            copy.life={deaths=PCS.Number(deaths) and deaths or 0}
            imported.history.levels[level]=copy
        end
    end
    return imported
end

local function HasLegacyTracker(old)
    for key in pairs(old) do if PCS.Public(key) and Owned(key) then return true end end
    for key in pairs(old.history) do if PCS.Public(key) and Owned(key) then return true end end
    for _,rec in pairs(old.history.levels) do
        if Table(rec) then
            for key in pairs(rec) do if PCS.Public(key) and key~="level" and Owned(key) then return true end end
        end
    end
end

local function MigrateZoneSnapshot(db,zones)
    if db.legacyZoneMigration or not Table(zones) or not Table(zones.locationTimes) then return end
    local hasData=PCS.Number(zones.sinceStart) and zones.sinceStart>0 or
        PCS.Number(zones.earlier) and zones.earlier>0
    if not hasData then
        for _,times in pairs(zones.locationTimes) do
            if Table(times) and next(times) then hasData=true;break end
        end
    end
    if not hasData then return end
    if not db.history then
        db.history={levels={},zoneTime=PCS.Copy(zones)}
        db.legacyZoneMigration="copied"
    else
        db.legacyZoneArchive=PCS.Copy(zones)
        db.legacyZoneMigration="archived"
    end
end

function PCS.MigrateLegacyTracker(db,old)
    if db.legacyMigration or not Table(old) or not Table(old.history) then return end
    if not Table(old.history.levels) or not next(old.history.levels) or not HasLegacyTracker(old) then
        MigrateZoneSnapshot(db,old.history.zoneTime)
        return
    end
    local copy=Extract(old)
    if not db.history then
        for key,value in pairs(copy) do db[key]=value end
        db.legacyMigration="copied"
    else
        -- Never overwrite a tracker that has already started its own history.
        -- Keep the late import as a separate, exportable historical archive.
        db.legacyArchive=copy
        db.legacyMigration="archived"
    end
    db.legacyMigrationAt=PCS.CurrentTimestamp()
end

function PCS.LoadTrackerDatabase()
    if not Table(LevelTrackerDB) then LevelTrackerDB={} end
    local db=LevelTrackerDB
    PCS.MigrateLegacyTracker(db,PersonalCombatStatsDB)
    db.schemaVersion=db.schemaVersion or schema
    PCS.NormalizeLevelSettings(db)
    PCS.db=db
    if not Table(db.history) then db.history={levels={}} end
    if not Table(db.history.levels) then db.history.levels={} end
    PCS.history=db.history
end
