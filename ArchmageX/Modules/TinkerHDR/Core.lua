local ADDON, _AMX = ...; local T = _AMX and _AMX.Module and _AMX.Module("TinkerHDR") or _AMX
local abs, floor, max, min, format = math.abs, math.floor, math.max, math.min, string.format

function T.Public(v) return not (issecretvalue and issecretvalue(v)) end
function T.Table(v) return T.Public(v) and type(v) == "table" end
function T.Text(v) return T.Public(v) and type(v) == "string" end
function T.Number(v) return T.Public(v) and type(v) == "number" and v == v and v > -math.huge and v < math.huge end

function T.Read(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c, d = pcall(fn, ...)
    if ok and T.Public(a) then return a, b, c, d end
end

function T.Say(msg)
    if DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage("|cffe82127TinkerHDR:|r " .. tostring(msg or ""))
    end
end

local function InCombat()
    return type(InCombatLockdown) == "function" and T.Read(InCombatLockdown) == true
end
T.InCombat = InCombat

---------------------------------------------------------------------------
-- CVar accessors (C_CVar with legacy fallback, secret-safe)
---------------------------------------------------------------------------
local function ApiGetCVar(name)
    local fn = (C_CVar and C_CVar.GetCVar) or GetCVar
    if type(fn) ~= "function" then return nil end
    local ok, v = pcall(fn, name)
    if ok and v ~= nil and T.Public(v) then return tostring(v) end
    return nil
end

local function ApiSetCVar(name, value)
    local fn = (C_CVar and C_CVar.SetCVar) or SetCVar
    if type(fn) ~= "function" then return false end
    local ok, res = pcall(fn, name, tostring(value))
    return ok and res ~= false
end

local function ApiGetCVarDefault(name)
    local fn = (C_CVar and C_CVar.GetCVarDefault) or GetCVarDefault
    if type(fn) ~= "function" then return nil end
    local ok, v = pcall(fn, name)
    if ok and v ~= nil and T.Public(v) then return tostring(v) end
    return nil
end

local existsCache = {}

function T.ClearCVarCache()
    for k in pairs(existsCache) do existsCache[k] = nil end
end

function T.CVarExists(name)
    if not T.Text(name) or name == "" then return false end
    local cached = existsCache[name]
    if cached ~= nil then return cached end
    local infoFn = C_CVar and C_CVar.GetCVarInfo
    local exists = false
    if type(infoFn) == "function" then
        local ok, v = pcall(infoFn, name)
        exists = ok and v ~= nil and T.Public(v)
    else
        exists = ApiGetCVar(name) ~= nil
    end
    existsCache[name] = exists
    return exists
end

function T.ReadCVarString(name)
    if not T.CVarExists(name) then return nil end
    return ApiGetCVar(name)
end

function T.ReadCVarNumber(name)
    local raw = T.ReadCVarString(name)
    if raw == nil then return nil end
    local num = tonumber(raw)
    if T.Number(num) then return num end
    return nil
end

function T.GetCVarDefaultNumber(name)
    local raw = ApiGetCVarDefault(name)
    if raw == nil then return nil end
    local num = tonumber(raw)
    if T.Number(num) then return num end
    return nil
end

local function SameNum(a, b)
    return T.Number(a) and T.Number(b) and abs(a - b) < 0.0005
end

function T.FormatNumber(v)
    v = tonumber(v)
    if not T.Number(v) then return "?" end
    if abs(v - floor(v + 0.5)) < 0.001 then
        return tostring(floor(v + 0.5))
    end
    return (format("%.2f", v):gsub("0+$", ""):gsub("%.$", ""))
end

function T.FormatDisplayValue(def, v)
    v = tonumber(v)
    if not T.Number(v) then return "?" end
    if not def then return T.FormatNumber(v) end
    if def.kind == "toggle" then
        return v >= 1 and "ON" or "OFF"
    elseif def.kind == "choice" and def.choices then
        for _, entry in ipairs(def.choices) do
            if SameNum(entry[1], v) then return entry[2] end
        end
        return T.FormatNumber(v)
    elseif def.format == "pct" then
        return T.FormatNumber(floor(v * 100 + 0.5)) .. "%"
    end
    local s = T.FormatNumber(v)
    if def.unit then s = s .. def.unit end
    return s
end

-- Snap and clamp ONLY user-initiated edits (never used to snap untouched live reads).
function T.ClampUserValue(def, v, useFineStep)
    v = tonumber(v)
    if not T.Number(v) or not def then return nil end
    if def.kind == "toggle" then
        return v >= 0.5 and 1 or 0
    elseif def.kind == "choice" and def.choices then
        local bestDist, bestVal = math.huge, def.choices[1][1]
        for _, entry in ipairs(def.choices) do
            local d = abs(entry[1] - v)
            if d < bestDist then
                bestDist, bestVal = d, entry[1]
            end
        end
        return bestVal
    end
    v = min(def.hi, max(def.lo, v))
    local step = (useFineStep and def.fineStep) or def.step or 1
    if step > 0 then
        v = def.lo + floor((v - def.lo) / step + 0.5) * step
    end
    v = min(def.hi, max(def.lo, v))
    if step >= 1 then v = floor(v + 0.5) end
    return tonumber(format("%.4f", v))
end

---------------------------------------------------------------------------
-- SavedVariables, Profiles (World / City / Raid) & City Detection
---------------------------------------------------------------------------
local VALID_PROFILES = { world = true, city = true, raid = true }
local pendingQueue = {} -- key = prof .. ":" .. cvar -> { prof, cvar, value }
local flushTimer = nil
local undoStack = {}
local conflictCache = nil
local pendingZoneSync = false
local giFlushState = nil
local giFlushToken = 0
local pendingGiFlush = false
local pendingGiFlushRestore = false
local SyncGiWatcher
local CancelPendingGiFlush
local RefreshGiWatcherThresholds
local ResetGiWatcherCounters
local RecoverStrandedGiFlush
local CompleteGiFlush

T.lastStatus = "Synced"
T.lastClamped = nil

local function LoadSettings()
    if not T.Table(TinkerHDRDB) then TinkerHDRDB = {} end
    local db = TinkerHDRDB
    if type(db.enabled) ~= "boolean" then db.enabled = true end
    if type(db.keep) ~= "boolean" then db.keep = true end
    if type(db.mirrorRaid) ~= "boolean" then db.mirrorRaid = true end
    if type(db.cityMode) ~= "boolean" then db.cityMode = false end
    if type(db.paused) ~= "boolean" then db.paused = false end
    if type(db.cityApplied) ~= "boolean" then db.cityApplied = false end
    if type(db.autoFlushGI) ~= "boolean" then db.autoFlushGI = false end
    if not T.Text(db.selectedCategory) or not T.CATEGORY_BY_KEY[db.selectedCategory] then
        db.selectedCategory = "hdr"
    end
    if not T.Text(db.editingProfile) or not VALID_PROFILES[db.editingProfile] then
        db.editingProfile = "world"
    end
    if not T.Number(db.x) then db.x = 0 end
    if not T.Number(db.y) then db.y = 0 end
    if not T.Table(db.values) then db.values = {} end
    if not T.Table(db.cityValues) then db.cityValues = {} end
    if not T.Table(db.raidValues) then db.raidValues = {} end
    if not T.Table(db.worldSnapshot) then db.worldSnapshot = {} end
    if not T.Table(db.pauseRestore) then db.pauseRestore = {} end
    if type(db.pauseHadCityApplied) ~= "boolean" then db.pauseHadCityApplied = false end
    if not T.Table(db.orig) then db.orig = {} end
    db.schemaVersion = 2
    T.db = db
    return db
end
T.LoadSettings = LoadSettings

function T.DetectCapitalCity()
    if type(IsInInstance) == "function" then
        local inInst = T.Read(IsInInstance)
        if inInst == true then return false, nil end
    end
    if C_Map and type(C_Map.GetBestMapForUnit) == "function" then
        local mapID = T.Read(C_Map.GetBestMapForUnit, "player")
        if T.Number(mapID) and T.CAPITAL_MAP_IDS[mapID] then
            return true, T.CAPITAL_MAP_IDS[mapID]
        end
    end
    for _, fn in ipairs({ GetRealZoneText, GetZoneText }) do
        if type(fn) == "function" then
            local z = T.Read(fn)
            if T.Text(z) and z ~= "" then
                local hit = T.CAPITAL_ZONE_NAMES[z:lower()]
                if hit then return true, hit end
            end
        end
    end
    return false, nil
end

function T.IsEnabled()
    if not T.db then LoadSettings() end
    return T.db.enabled ~= false
end

function T.IsCityModeActive()
    if not T.db then LoadSettings() end
    if not T.IsEnabled() or not T.db.cityMode or T.db.paused then return false end
    local inCity = T.DetectCapitalCity()
    return inCity == true
end

function T.GetEditingProfile()
    if not T.db then LoadSettings() end
    return VALID_PROFILES[T.db.editingProfile] and T.db.editingProfile or "world"
end

function T.SetEditingProfile(prof)
    if not T.db then LoadSettings() end
    if VALID_PROFILES[prof] then
        T.db.editingProfile = prof
        if T.RefreshUI then T.RefreshUI() end
    end
end

function T.GetProfileValueTable(prof)
    if not T.db then LoadSettings() end
    prof = prof or T.GetEditingProfile()
    if prof == "city" then return T.db.cityValues
    elseif prof == "raid" then return T.db.raidValues
    else return T.db.values end
end

function T.SetEnabled(flag)
    if not T.db then LoadSettings() end
    T.db.enabled = flag == true
    if not T.db.enabled and T.db.cityApplied then
        T.ReconcileCityState("toggle")
    elseif T.db.enabled and T.db.cityMode then
        T.ReconcileCityState("toggle")
    end
    if SyncGiWatcher then SyncGiWatcher() end
    if T.RefreshUI then T.RefreshUI() end
    if ArchmageX and ArchmageX.RefreshList then ArchmageX:RefreshList() end
end

function T.SetKeepValues(flag)
    if not T.db then LoadSettings() end
    T.db.keep = flag == true
    if T.RefreshUI then T.RefreshUI() end
end

function T.SetMirrorRaid(flag)
    if not T.db then LoadSettings() end
    T.db.mirrorRaid = flag == true
    if T.RefreshUI then T.RefreshUI() end
end

function T.SetCityMode(flag)
    if not T.db then LoadSettings() end
    T.db.cityMode = flag == true
    T.ReconcileCityState("toggle")
    if T.RefreshUI then T.RefreshUI() end
end

function T.SelectCategory(key)
    if not T.db then LoadSettings() end
    if T.CATEGORY_BY_KEY[key] then
        T.db.selectedCategory = key
        if T.RefreshUI then T.RefreshUI() end
    end
end

function T.GetUndoCount()
    return #undoStack
end

function T.GetTotalProfileCount(prof)
    local tbl = T.GetProfileValueTable(prof)
    local count = 0
    for cvar in pairs(tbl) do
        if T.DEFS[cvar] then count = count + 1 end
    end
    return count
end

function T.GetModifiedCount(catKey, prof)
    local tbl = T.GetProfileValueTable(prof or T.GetEditingProfile())
    local count = 0
    for cvar in pairs(tbl) do
        local def = T.DEFS[cvar]
        if def and (catKey == nil or def.category == catKey) then
            count = count + 1
        end
    end
    return count
end

local function QueueKey(prof, cvar)
    return (prof or "world") .. ":" .. tostring(cvar or "")
end

function T.GetProfileDisplayValue(cvar, prof)
    if not T.db then LoadSettings() end
    prof = prof or T.GetEditingProfile()
    local q = pendingQueue[QueueKey(prof, cvar)]
    if q ~= nil then return q.value, false end

    local def = T.DEFS[cvar]
    if prof == "city" then
        if T.db.cityValues[cvar] ~= nil then
            return T.db.cityValues[cvar], false
        end
        local inherited = T.GetProfileDisplayValue(cvar, "world")
        return inherited, true
    elseif prof == "raid" then
        local rname = def and T.GetRaidCVar(def)
        if T.db.raidValues[cvar] ~= nil then
            return T.db.raidValues[cvar], false
        end
        if rname and T.CVarExists(rname) then
            local rv = T.ReadCVarNumber(rname)
            if T.Number(rv) then return rv, T.db.mirrorRaid == true end
        end
        return T.GetProfileDisplayValue(cvar, "world"), true
    else
        -- World profile: if City Mode is currently overriding this live CVar, show World's saved/snapshotted value.
        if T.db.cityApplied and T.db.cityValues[cvar] ~= nil then
            if T.db.values[cvar] ~= nil then return T.db.values[cvar], false end
            local snap = tonumber(T.db.worldSnapshot[cvar] or "")
            if T.Number(snap) then return snap, false end
        end
        return T.ReadCVarNumber(cvar), false
    end
end

function T.GetLiveValue(cvar)
    local val = T.GetProfileDisplayValue(cvar, T.GetEditingProfile())
    return val
end

---------------------------------------------------------------------------
-- Conflict detection (other graphics addons)
---------------------------------------------------------------------------
function T.DetectConflicts(refresh)
    if conflictCache ~= nil and not refresh then return conflictCache end
    local isLoaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
    local getNum = (C_AddOns and C_AddOns.GetNumAddOns) or GetNumAddOns
    local getInfo = (C_AddOns and C_AddOns.GetAddOnInfo) or GetAddOnInfo
    local found, seen = {}, {}

    local function Add(name)
        if T.Text(name) and name ~= "" and name ~= "ArchmageX" and not seen[name] then
            seen[name] = true
            found[#found + 1] = name
        end
    end

    if type(isLoaded) == "function" then
        for _, known in ipairs(T.CONFLICT_ADDONS) do
            if T.Read(isLoaded, known) == true then Add(known) end
        end
        if type(getNum) == "function" and type(getInfo) == "function" then
            local total = T.Read(getNum) or 0
            if T.Number(total) then
                for i = 1, floor(total) do
                    local name = T.Read(getInfo, i)
                    if T.Text(name) and name ~= "ArchmageX" then
                        local low = name:lower()
                        if (low:find("graphic", 1, true) or low:find("gfx", 1, true))
                            and T.Read(isLoaded, name) == true then
                            Add(name)
                        end
                    end
                end
            end
        end
    end

    conflictCache = (#found > 0) and found or false
    return conflictCache
end

---------------------------------------------------------------------------
-- Undo snapshots & low-level write pipeline
---------------------------------------------------------------------------
local function CopyTableShallow(src)
    local out = {}
    for k, v in pairs(src or {}) do out[k] = v end
    return out
end

local function CaptureUndoState()
    if not T.db then LoadSettings() end
    return {
        prevCVars = {},
        prevValues = CopyTableShallow(T.db.values),
        prevCityValues = CopyTableShallow(T.db.cityValues),
        prevRaidValues = CopyTableShallow(T.db.raidValues),
        prevOrig = CopyTableShallow(T.db.orig),
        prevWorldSnapshot = CopyTableShallow(T.db.worldSnapshot),
        prevMirrorRaid = T.db.mirrorRaid == true,
        prevCityApplied = T.db.cityApplied == true,
    }
end

local function PushUndoStep(step)
    undoStack[#undoStack + 1] = step
    if #undoStack > 30 then
        table.remove(undoStack, 1)
    end
end

local function CancelQueueTimer()
    if flushTimer and type(flushTimer.Cancel) == "function" then
        pcall(flushTimer.Cancel, flushTimer)
    end
    flushTimer = nil
end

local function ClearPendingQueue()
    CancelQueueTimer()
    for k in pairs(pendingQueue) do pendingQueue[k] = nil end
end

local function WriteRaw(name, val)
    if T.IsBlockedCVar(name) or not T.CVarExists(name) or InCombat() then return false end
    if type(name) == "string" and name:lower():gsub("^raid", "") == "bloomusermult" then
        local n = tonumber(val)
        if not T.Number(n) then return false end
        val = min(1, max(0, n))
    end
    return ApiSetCVar(name, val)
end

---------------------------------------------------------------------------
-- Global Illumination Flush & Zero-Idle-CPU Alt-Tab Return Watcher
---------------------------------------------------------------------------
local giWatcher = CreateFrame("Frame")
T.giWatcher = giWatcher

local giSlowDt, giFastDt = 0.080, 0.045
local giSlowAccum, giSlowFrames, giFastFrames = 0, 0, 0
local giArmed = false
local giLastAutoFlush = -999
local giLoadGraceUntil = 0

local function Now()
    return (type(GetTime) == "function" and T.Read(GetTime)) or 0
end

local function GetActiveGICVar()
    local inInst, instType = T.Read(IsInInstance)
    if inInst == true and T.Text(instType) and (instType == "raid" or instType == "pvp")
        and T.ReadCVarNumber("RAIDsettingsEnabled") == 1
        and T.CVarExists("RAIDgiQuality") then
        return "RAIDgiQuality"
    end
    return "giQuality"
end

function T.IsFlushingGI()
    return giFlushState ~= nil or pendingGiFlushRestore == true
end

function T.CanFlushGI()
    if T.IsFlushingGI() then return true end
    local cvar = GetActiveGICVar()
    if not T.CVarExists(cvar) then return false end
    local cur = T.ReadCVarNumber(cvar)
    return T.Number(cur) and cur > 0
end

CancelPendingGiFlush = function(restoreNow)
    giFlushToken = giFlushToken + 1
    if giFlushState then
        if giFlushState.timer and type(giFlushState.timer.Cancel) == "function" then
            pcall(giFlushState.timer.Cancel, giFlushState.timer)
        end
        local cvar, target = giFlushState.cvar, giFlushState.target
        giFlushState = nil
        pendingGiFlushRestore = false
        if restoreNow and not InCombat() and cvar and T.Number(target) then
            WriteRaw(cvar, target)
        end
        if T.db then T.db.giFlushRestore = nil end
    end
    if restoreNow then
        pendingGiFlush = false
    end
end

RecoverStrandedGiFlush = function()
    if not T.db or not T.Table(T.db.giFlushRestore) then return false end
    local rec = T.db.giFlushRestore
    local cvar, val = rec.cvar, tonumber(rec.value)
    if InCombat() then
        pendingGiFlushRestore = true
        return false
    end
    T.db.giFlushRestore = nil
    pendingGiFlushRestore = false
    if T.Text(cvar) and not T.IsBlockedCVar(cvar) and T.CVarExists(cvar) and T.Number(val) and val > 0 then
        WriteRaw(cvar, val)
        T.lastStatus = "GI Restored"
        if T.RefreshUI then T.RefreshUI() end
        return true
    end
    return false
end

CompleteGiFlush = function(token)
    if not giFlushState or (token and giFlushState.token ~= token) then return false end
    if InCombat() then
        pendingGiFlushRestore = true
        T.lastStatus = "GI restore queued (combat)"
        if T.RefreshUI then T.RefreshUI() end
        return false
    end
    local cvar, target, reason = giFlushState.cvar, giFlushState.target, giFlushState.reason
    giFlushState = nil
    pendingGiFlushRestore = false
    if T.db then T.db.giFlushRestore = nil end
    WriteRaw(cvar, target)
    local def = T.DEFS["giQuality"]
    local label = def and T.FormatDisplayValue(def, target) or tostring(target)
    T.lastStatus = "GI Flushed (" .. label .. ")"
    if reason == "auto" then
        T.Say("Auto-flushed Global Illumination (" .. cvar .. ": Off -> " .. label .. ") after Alt-Tab.")
    else
        T.Say("Flushed Global Illumination (" .. cvar .. ": Off -> " .. label .. ").")
    end
    if T.RefreshUI then T.RefreshUI() end
    return true
end

function T.FlushGI(reason)
    if not T.db then LoadSettings() end
    reason = reason or "manual"
    if giFlushState ~= nil then
        if reason == "manual" then
            T.Say("Global Illumination flush already in progress...")
        end
        return false
    end
    local cvar = GetActiveGICVar()
    if not T.CVarExists(cvar) then
        if reason == "manual" then
            T.Say("Global Illumination (" .. cvar .. ") is not available on this client.")
        end
        return false
    end
    local cur = T.ReadCVarNumber(cvar)
    if not T.Number(cur) or cur <= 0 then
        if reason == "manual" then
            T.Say("Global Illumination is currently Off (nothing to flush).")
        end
        return false
    end
    if InCombat() then
        if pendingGiFlush ~= "manual" then pendingGiFlush = reason end
        T.lastStatus = "GI Flush queued (combat)"
        if reason == "manual" then
            T.Say("In combat: Global Illumination flush queued for when combat ends.")
        end
        if T.RefreshUI then T.RefreshUI() end
        return true
    end

    giFlushToken = giFlushToken + 1
    local tok = giFlushToken
    T.db.giFlushRestore = { cvar = cvar, value = cur }
    giFlushState = { cvar = cvar, target = cur, token = tok, reason = reason }
    if not WriteRaw(cvar, 0) then
        giFlushState = nil
        T.db.giFlushRestore = nil
        return false
    end
    T.lastStatus = "Flushing GI..."
    if T.RefreshUI then T.RefreshUI() end

    local function Finish() CompleteGiFlush(tok) end
    if C_Timer and type(C_Timer.NewTimer) == "function" then
        giFlushState.timer = C_Timer.NewTimer(0.15, Finish)
    elseif C_Timer and type(C_Timer.After) == "function" then
        C_Timer.After(0.15, Finish)
    else
        Finish()
    end
    return true
end

RefreshGiWatcherThresholds = function()
    local bgCap = T.ReadCVarNumber("maxFPSBk")
    local useBg = T.ReadCVarNumber("useMaxFPSBk")
    if (useBg == nil or useBg ~= 0) and T.Number(bgCap) and bgCap >= 1 and bgCap <= 25 then
        giSlowDt = 1 / (bgCap + 2.5)
        giFastDt = 1 / max(bgCap + 8, 22)
    else
        giSlowDt, giFastDt = 0.080, 0.045
    end
end

ResetGiWatcherCounters = function(graceSec)
    giSlowAccum, giSlowFrames, giFastFrames, giArmed = 0, 0, 0, false
    if T.Number(graceSec) and graceSec > 0 then
        giLoadGraceUntil = Now() + graceSec
    end
end

local function OnGiWatchUpdate(_, elapsed)
    if not T.Number(elapsed) or elapsed <= 0 then return end
    local now = Now()
    if now < giLoadGraceUntil then
        giSlowAccum, giSlowFrames, giFastFrames, giArmed = 0, 0, 0, false
        return
    end
    if elapsed >= giSlowDt then
        giSlowAccum = giSlowAccum + min(elapsed, 0.5)
        giSlowFrames = giSlowFrames + 1
        giFastFrames = 0
        if giSlowAccum >= 1.5 and giSlowFrames >= 6 then
            giArmed = true
        end
    elseif giArmed then
        if elapsed <= giFastDt then
            giFastFrames = giFastFrames + 1
            if giFastFrames >= 3 then
                giSlowAccum, giSlowFrames, giFastFrames, giArmed = 0, 0, 0, false
                if (now - giLastAutoFlush) >= 5.0 and T.db and T.db.autoFlushGI and T.IsEnabled() then
                    giLastAutoFlush = now
                    T.FlushGI("auto")
                end
            end
        else
            giFastFrames = 0
        end
    else
        giSlowAccum, giSlowFrames, giFastFrames = 0, 0, 0
    end
end

SyncGiWatcher = function()
    if T.db and T.db.autoFlushGI == true and T.IsEnabled() then
        RefreshGiWatcherThresholds()
        giWatcher:SetScript("OnUpdate", OnGiWatchUpdate)
    else
        ResetGiWatcherCounters(0)
        giWatcher:SetScript("OnUpdate", nil)
    end
end

function T.SetAutoFlushGI(flag)
    if not T.db then LoadSettings() end
    T.db.autoFlushGI = flag == true
    ResetGiWatcherCounters(0)
    SyncGiWatcher()
    if T.RefreshUI then T.RefreshUI() end
end

local function ApplyRelationalGuards(writes, includeRaid)
    local notes = {}

    local function CheckPair(pair, useRaid)
        local lowDef = T.DEFS[pair.low]
        local highDef = T.DEFS[pair.high]
        if not lowDef or not highDef then return end
        local lowName = useRaid and T.GetRaidCVar(lowDef) or lowDef.cvar
        local highName = useRaid and T.GetRaidCVar(highDef) or highDef.cvar
        if not lowName or not highName then return end
        if writes[lowName] == nil and writes[highName] == nil then return end
        if not T.CVarExists(lowName) or not T.CVarExists(highName) then return end
        local lowVal = writes[lowName] ~= nil and writes[lowName] or T.ReadCVarNumber(lowName)
        local highVal = writes[highName] ~= nil and writes[highName] or T.ReadCVarNumber(highName)
        if not T.Number(lowVal) or not T.Number(highVal) then return end
        local limit = T.ClampUserValue(lowDef, pair.cap(highVal), false)
        if T.Number(limit) and lowVal > limit then
            writes[lowName] = limit
            if pair.note and not notes[pair.note] then
                notes[pair.note] = true
            end
        end
    end

    for _, pair in ipairs(T.RELATIONAL_PAIRS) do
        CheckPair(pair, false)
        if includeRaid then CheckPair(pair, true) end
    end
    return notes
end

local function ExpandCompanions(writes, valTable)
    if not T.db then return end
    valTable = valTable or T.db.values
    local additions = {}
    for name in pairs(writes) do
        local def = T.DEFS[name]
        if def and def.companion then
            local compCVar, compVal = def.companion[1], def.companion[2]
            if valTable[compCVar] == nil
                and writes[compCVar] == nil
                and not T.IsBlockedCVar(compCVar)
                and T.CVarExists(compCVar)
                and not SameNum(T.ReadCVarNumber(compCVar), compVal) then
                additions[compCVar] = compVal
            end
        end
    end
    for k, v in pairs(additions) do writes[k] = v end
end

local function CommitBatch(writes, reason, meta)
    if not T.db then LoadSettings() end
    meta = meta or {}
    if InCombat() then return {} end

    local pairNotes = {}
    if next(writes) and reason ~= "undo" and reason ~= "reset" and reason ~= "pause"
        and reason ~= "defaults" and reason ~= "city_exit" then
        local checkRaid = reason ~= "city_enter" and reason ~= "city_user"
        pairNotes = ApplyRelationalGuards(writes, checkRaid)
        if reason ~= "raid_user" then
            ExpandCompanions(writes, meta.valTable)
        end
    end

    local undoStep = meta.undoStep
    local wrote = {}
    local touchedBases = {}

    for name, val in pairs(writes) do
        if not T.IsBlockedCVar(name) and T.CVarExists(name) and T.Number(val) then
            local base = T.BaseCVar(name)
            if base then touchedBases[base] = true end
            local beforeNum = T.ReadCVarNumber(name)
            if not SameNum(beforeNum, val) then
                if T.db.orig[name] == nil and reason ~= "reset" and reason ~= "pause" and reason ~= "undo" then
                    local rawBefore = T.ReadCVarString(name)
                    T.db.orig[name] = rawBefore ~= nil and rawBefore or false
                end
                if undoStep and undoStep.prevCVars[name] == nil then
                    undoStep.prevCVars[name] = beforeNum
                end
                if WriteRaw(name, val) then
                    wrote[name] = val
                end
            end
        end
    end

    if undoStep and (next(undoStep.prevCVars) or meta.recordEvenIfNoCVarWrite)
        and reason ~= "undo" and reason ~= "pause" and reason ~= "city_enter" and reason ~= "city_exit" then
        PushUndoStep(undoStep)
    end

    local function VerifyReadback()
        local clamped = {}
        for name, wanted in pairs(wrote) do
            local actual = T.ReadCVarNumber(name)
            if T.Number(actual) and not SameNum(actual, wanted) then
                local base = T.BaseCVar(name)
                local def = base and T.DEFS[base]
                if def then
                    clamped[#clamped + 1] = format("%s stays at %s", def.label, T.FormatDisplayValue(def, actual))
                end
                if meta.valTable and base and meta.valTable[base] ~= nil then
                    meta.valTable[base] = actual
                end
            end
        end

        if #clamped > 0 then
            T.lastClamped = table.concat(clamped, ", ")
            T.lastStatus = "Clamped: " .. T.lastClamped
            T.Say("Client clamped: " .. T.lastClamped .. ".")
        else
            T.lastClamped = nil
            if meta.statusText then
                T.lastStatus = meta.statusText
            elseif T.db.paused then
                T.lastStatus = "Paused (A/B Compare)"
            elseif T.db.cityApplied then
                T.lastStatus = "Synced (City Mode)"
            else
                T.lastStatus = "Synced"
            end
        end

        if reason == "user" or reason == "city_user" or reason == "raid_user" then
            for note in pairs(pairNotes) do T.Say(note) end
        end

        if T.RefreshUI then T.RefreshUI() end
    end

    if next(wrote) then
        if C_Timer and type(C_Timer.After) == "function" then
            C_Timer.After(0.15, VerifyReadback)
        else
            VerifyReadback()
        end
    else
        VerifyReadback()
    end

    return touchedBases
end

---------------------------------------------------------------------------
-- Debounced User Edits (Profile-Aware: World / City / Raid)
---------------------------------------------------------------------------
local function FlushQueue()
    flushTimer = nil
    if not T.db then LoadSettings() end
    if InCombat() then
        T.lastStatus = "Queued (combat)"
        if T.RefreshUI then T.RefreshUI() end
        return
    end
    if not next(pendingQueue) then return end

    local batch = {}
    for k, entry in pairs(pendingQueue) do
        batch[#batch + 1] = entry
        pendingQueue[k] = nil
    end

    local undoStep = CaptureUndoState()
    local writes = {}
    local statusText = nil
    local lastReason = "user"
    local lastValTable = T.db.values
    local raidUnlocked = false
    local cityActive = T.IsCityModeActive()

    for _, item in ipairs(batch) do
        local prof, base, val = item.prof, item.cvar, item.value
        local def = T.DEFS[base]
        if def and not T.IsBlockedCVar(base) then
            if prof == "city" then
                lastReason = "city_user"
                lastValTable = T.db.cityValues
                T.db.cityValues[base] = val
                if cityActive then
                    if not T.db.cityApplied and T.db.worldSnapshot[base] == nil then
                        T.db.worldSnapshot[base] = (T.db.values[base] ~= nil and tostring(T.db.values[base])) or T.ReadCVarString(base)
                    elseif T.db.worldSnapshot[base] == nil then
                        T.db.worldSnapshot[base] = (T.db.values[base] ~= nil and tostring(T.db.values[base])) or T.ReadCVarString(base)
                    end
                    T.db.cityApplied = true
                    writes[base] = val
                else
                    statusText = "Saved for City Mode"
                end
            elseif prof == "raid" then
                local rname = T.GetRaidCVar(def)
                if rname and T.CVarExists(rname) then
                    lastReason = "raid_user"
                    lastValTable = T.db.raidValues
                    if T.db.mirrorRaid then
                        T.db.mirrorRaid = false
                        raidUnlocked = true
                    end
                    T.db.raidValues[base] = val
                    writes[rname] = val
                end
            else
                -- World profile
                lastReason = "user"
                lastValTable = T.db.values
                T.db.values[base] = val
                if T.db.cityApplied and T.db.cityValues[base] ~= nil then
                    -- City override is active right now: update worldSnapshot for when we leave the city.
                    T.db.worldSnapshot[base] = tostring(val)
                    statusText = "Saved to World (City active)"
                else
                    writes[base] = val
                end
                if T.db.mirrorRaid then
                    local rname = T.GetRaidCVar(def)
                    if rname and T.CVarExists(rname) then
                        writes[rname] = val
                    end
                end
            end
        end
    end

    if raidUnlocked then
        T.Say("Mirror Raid disabled so your Raid profile stays independent from World.")
    end

    if giFlushState then
        CancelPendingGiFlush(writes[giFlushState.cvar] == nil)
    end

    CommitBatch(writes, lastReason, {
        undoStep = undoStep,
        valTable = lastValTable,
        statusText = statusText,
        recordEvenIfNoCVarWrite = true,
    })
end
T.FlushQueue = FlushQueue

local function ScheduleFlush()
    CancelQueueTimer()
    if C_Timer and type(C_Timer.NewTimer) == "function" then
        flushTimer = C_Timer.NewTimer(0.35, FlushQueue)
    else
        FlushQueue()
    end
end

function T.RequestChange(cvar, value, opts)
    if not T.db then LoadSettings() end
    local def = T.DEFS[cvar]
    if not def or T.IsBlockedCVar(cvar) or not T.CVarExists(cvar) then return false end
    local prof = (opts and opts.profile) or T.GetEditingProfile()
    if prof == "raid" and not T.GetRaidCVar(def) then return false end

    local snapped = T.ClampUserValue(def, value, opts and opts.fine)
    if not T.Number(snapped) then return false end
    local current, isInherited = T.GetProfileDisplayValue(cvar, prof)
    if not isInherited and SameNum(snapped, current) then return false end

    if InCombat() then
        pendingQueue[QueueKey(prof, cvar)] = { prof = prof, cvar = cvar, value = snapped }
        T.lastStatus = "Queued (combat)"
        T.Say("In combat: queued " .. def.label .. " to apply when combat ends.")
        if T.RefreshUI then T.RefreshUI() end
        return true
    end

    if T.db.paused and (prof ~= "city" or T.IsCityModeActive()) then
        T.SetPaused(false, cvar)
    end

    pendingQueue[QueueKey(prof, cvar)] = { prof = prof, cvar = cvar, value = snapped }
    T.lastStatus = "Pending write..."
    ScheduleFlush()
    if opts and opts.fromSlider then
        if T.window and T.window.readbackText then
            T.window.readbackText:SetText(T.lastStatus)
        end
    elseif T.RefreshUI then
        T.RefreshUI()
    end
    return true
end

---------------------------------------------------------------------------
-- City Mode Zone Reconciliation (Automatic Enter / Exit + Cross-Char Recovery)
---------------------------------------------------------------------------
function T.ReconcileCityState(reason)
    if not T.db then LoadSettings() end
    if InCombat() then
        pendingZoneSync = true
        T.lastStatus = "City swap queued (combat)"
        if T.RefreshUI then T.RefreshUI() end
        return false
    end
    if giFlushState then CancelPendingGiFlush(true) end
    pendingZoneSync = false

    local inCity, cityName = T.DetectCapitalCity()
    local hasCityOverrides = next(T.db.cityValues) ~= nil
    local wantCity = T.IsEnabled() and T.db.cityMode == true and not T.db.paused and inCity and hasCityOverrides

    if wantCity then
        local writes = {}
        local count = 0
        for base, val in pairs(T.db.cityValues) do
            if not T.IsBlockedCVar(base) and T.CVarExists(base) and T.Number(val) then
                if T.db.worldSnapshot[base] == nil then
                    T.db.worldSnapshot[base] = (T.db.values[base] ~= nil and tostring(T.db.values[base])) or T.ReadCVarString(base)
                end
                if not SameNum(T.ReadCVarNumber(base), val) then
                    writes[base] = val
                    count = count + 1
                end
            end
        end
        T.db.cityApplied = true
        if next(writes) then
            CommitBatch(writes, "city_enter", { statusText = "Synced (City Mode)" })
            if reason ~= "silent" then
                T.Say(format("City Mode active (%s): applied %d override(s).", cityName or "City", count))
            end
        elseif T.RefreshUI then
            T.RefreshUI()
        end
        return true
    elseif T.db.cityApplied then
        local writes = {}
        local count = 0
        local keys = {}
        for base in pairs(T.db.cityValues) do keys[base] = true end
        for base in pairs(T.db.worldSnapshot) do keys[base] = true end
        for base in pairs(keys) do
            if not T.IsBlockedCVar(base) and T.CVarExists(base) then
                local target = T.db.values[base]
                if not T.Number(target) then target = tonumber(T.db.worldSnapshot[base] or "") end
                if not T.Number(target) then target = tonumber(T.db.orig[base] or "") end
                if T.Number(target) and not SameNum(T.ReadCVarNumber(base), target) then
                    writes[base] = target
                    count = count + 1
                end
            end
        end
        T.db.cityApplied = false
        for k in pairs(T.db.worldSnapshot) do T.db.worldSnapshot[k] = nil end
        if next(writes) then
            CommitBatch(writes, "city_exit", { statusText = "Synced" })
            if reason ~= "silent" then
                T.Say(format("City Mode inactive: restored %d World setting(s).", count))
            end
        elseif T.RefreshUI then
            T.RefreshUI()
        end
        return true
    end

    if T.RefreshUI then T.RefreshUI() end
    return false
end

---------------------------------------------------------------------------
-- Undo, Reset, Game Defaults, Lock Current, Pause & ApplySaved
---------------------------------------------------------------------------
function T.Undo()
    if not T.db then LoadSettings() end
    if InCombat() then
        T.Say("Cannot undo graphics changes during combat.")
        return false
    end
    if T.db.paused then
        T.Say("Disable Pause & Compare before undoing.")
        return false
    end
    ClearPendingQueue()
    if giFlushState then CancelPendingGiFlush(true) end
    local step = table.remove(undoStack)
    if not step then
        T.Say("Nothing to undo.")
        return false
    end

    T.db.values = CopyTableShallow(step.prevValues)
    T.db.cityValues = CopyTableShallow(step.prevCityValues)
    T.db.raidValues = CopyTableShallow(step.prevRaidValues)
    T.db.orig = CopyTableShallow(step.prevOrig)
    T.db.worldSnapshot = CopyTableShallow(step.prevWorldSnapshot)
    T.db.mirrorRaid = step.prevMirrorRaid == true
    T.db.cityApplied = step.prevCityApplied == true

    local writes = {}
    for name, beforeVal in pairs(step.prevCVars or {}) do
        if T.Number(beforeVal) then writes[name] = beforeVal end
    end
    CommitBatch(writes, "undo")
    T.Say("Undid last graphics change.")
    if T.RefreshUI then T.RefreshUI() end
    return true
end

local function CollectCategoryBases(catKey)
    local out = {}
    for cvar, def in pairs(T.DEFS) do
        if catKey == nil or def.category == catKey then
            out[cvar] = true
            if def.companion then out[def.companion[1]] = true end
        end
    end
    return out
end

function T.ResetCategory(catKey, prof)
    if not T.db then LoadSettings() end
    if InCombat() then
        T.Say("Cannot reset graphics settings during combat.")
        return false
    end
    ClearPendingQueue()
    if giFlushState then CancelPendingGiFlush(true) end
    prof = prof or T.GetEditingProfile()
    local bases = CollectCategoryBases(catKey)
    local undoStep = CaptureUndoState()
    local writes = {}
    local changedAny = false

    if prof == "city" then
        for base in pairs(bases) do
            if T.db.cityValues[base] ~= nil then
                T.db.cityValues[base] = nil
                changedAny = true
                if T.db.cityApplied and T.CVarExists(base) then
                    local target = T.db.values[base]
                    if not T.Number(target) then target = tonumber(T.db.worldSnapshot[base] or "") end
                    if not T.Number(target) then target = tonumber(T.db.orig[base] or "") end
                    if T.Number(target) then writes[base] = target end
                end
                T.db.worldSnapshot[base] = nil
            end
        end
        if next(T.db.cityValues) == nil then
            T.db.cityApplied = false
        end
    elseif prof == "raid" then
        for base in pairs(bases) do
            local def = T.DEFS[base]
            local rname = def and T.GetRaidCVar(def)
            if rname then
                if T.db.raidValues[base] ~= nil then
                    T.db.raidValues[base] = nil
                    changedAny = true
                end
                local origVal = T.db.orig[rname]
                if origVal ~= nil and origVal ~= false then
                    local num = tonumber(origVal)
                    if T.Number(num) then writes[rname] = num; changedAny = true end
                    T.db.orig[rname] = nil
                end
            end
        end
    else
        for base in pairs(bases) do
            local def = T.DEFS[base]
            local candidates = { base }
            local rname = def and T.GetRaidCVar(def)
            if rname then candidates[2] = rname end
            for _, name in ipairs(candidates) do
                local origVal = T.db.orig[name]
                if origVal ~= nil and origVal ~= false then
                    local num = tonumber(origVal)
                    if T.Number(num) then
                        if name == base and T.db.cityApplied and T.db.cityValues[base] ~= nil then
                            T.db.worldSnapshot[base] = tostring(num)
                        else
                            writes[name] = num
                        end
                        changedAny = true
                    end
                    T.db.orig[name] = nil
                end
            end
            if T.db.values[base] ~= nil then
                T.db.values[base] = nil
                changedAny = true
            end
        end
        if catKey == nil then
            T.db.paused = false
            T.db.pauseHadCityApplied = false
            for k in pairs(T.db.pauseRestore) do T.db.pauseRestore[k] = nil end
        end
    end

    if next(writes) or changedAny then
        CommitBatch(writes, "reset", { undoStep = undoStep, recordEvenIfNoCVarWrite = changedAny })
    elseif T.RefreshUI then
        T.RefreshUI()
    end

    local catTitle = catKey and (T.CATEGORY_BY_KEY[catKey] and T.CATEGORY_BY_KEY[catKey].title or catKey) or "All settings"
    if prof == "city" then
        T.Say(catTitle .. " cleared from City Mode (inheriting World).")
    elseif prof == "raid" then
        T.Say(catTitle .. " restored to pre-TinkerHDR Raid values.")
    else
        T.Say(catTitle .. " restored to pre-TinkerHDR values.")
    end
    return true
end

function T.ResetAll(prof)
    return T.ResetCategory(nil, prof)
end

function T.ResetCategoryToGameDefaults(catKey, prof)
    if not T.db then LoadSettings() end
    if InCombat() then
        T.Say("Cannot reset to game defaults during combat.")
        return false
    end
    ClearPendingQueue()
    if giFlushState then CancelPendingGiFlush(true) end
    prof = prof or T.GetEditingProfile()
    local bases = CollectCategoryBases(catKey)
    local undoStep = CaptureUndoState()
    local writes = {}
    local changedAny = false
    local cityActive = T.IsCityModeActive()

    for base in pairs(bases) do
        local def = T.DEFS[base]
        if def and not T.IsBlockedCVar(base) and T.CVarExists(base) then
            local baseDef = T.GetCVarDefaultNumber(base)
            if prof == "city" then
                if T.Number(baseDef) then
                    T.db.cityValues[base] = baseDef
                    changedAny = true
                    if cityActive then
                        if T.db.worldSnapshot[base] == nil then
                            T.db.worldSnapshot[base] = (T.db.values[base] ~= nil and tostring(T.db.values[base])) or T.ReadCVarString(base)
                        end
                        T.db.cityApplied = true
                        writes[base] = baseDef
                    end
                end
            elseif prof == "raid" then
                local rname = T.GetRaidCVar(def)
                if rname and T.CVarExists(rname) then
                    local rDef = T.GetCVarDefaultNumber(rname) or baseDef
                    if T.Number(rDef) then
                        if T.db.mirrorRaid then T.db.mirrorRaid = false end
                        T.db.raidValues[base] = nil
                        writes[rname] = rDef
                        changedAny = true
                    end
                end
            else
                if T.Number(baseDef) then
                    T.db.values[base] = nil
                    changedAny = true
                    if T.db.cityApplied and T.db.cityValues[base] ~= nil then
                        T.db.worldSnapshot[base] = tostring(baseDef)
                    else
                        writes[base] = baseDef
                    end
                end
                if T.db.mirrorRaid then
                    local rname = T.GetRaidCVar(def)
                    if rname and T.CVarExists(rname) then
                        local rDef = T.GetCVarDefaultNumber(rname) or baseDef
                        if T.Number(rDef) then
                            writes[rname] = rDef
                            changedAny = true
                        end
                    end
                end
            end
        end
    end

    if next(writes) or changedAny then
        CommitBatch(writes, "defaults", {
            undoStep = undoStep,
            recordEvenIfNoCVarWrite = changedAny,
            statusText = (prof == "city" and not cityActive) and "City set to Game Defaults" or "Reset to Game Defaults",
        })
    elseif T.RefreshUI then
        T.RefreshUI()
    end

    local catTitle = catKey and (T.CATEGORY_BY_KEY[catKey] and T.CATEGORY_BY_KEY[catKey].title or catKey) or "All settings"
    T.Say(format("%s (%s profile) set to WoW Game Defaults. Click Undo to revert.", catTitle, prof:gsub("^%l", string.upper)))
    return true
end

function T.ResetAllToGameDefaults(prof)
    return T.ResetCategoryToGameDefaults(nil, prof)
end

function T.LockCurrentSettings(prof)
    if not T.db then LoadSettings() end
    if giFlushState and not InCombat() then CancelPendingGiFlush(true) end
    prof = prof or T.GetEditingProfile()
    local undoStep = CaptureUndoState()
    local tbl = T.GetProfileValueTable(prof)
    local locked = 0

    for base, def in pairs(T.DEFS) do
        if not T.IsBlockedCVar(base) then
            if prof == "raid" then
                local rname = T.GetRaidCVar(def)
                if rname and T.CVarExists(rname) then
                    local live = T.ReadCVarNumber(rname)
                    local gdef = T.GetCVarDefaultNumber(rname) or T.GetCVarDefaultNumber(base)
                    if T.Number(live) and (not T.Number(gdef) or not SameNum(live, gdef)) then
                        if tbl[base] == nil or not SameNum(tbl[base], live) then
                            tbl[base] = live
                            locked = locked + 1
                        end
                    end
                end
            else
                if T.CVarExists(base) then
                    local live = T.ReadCVarNumber(base)
                    local gdef = T.GetCVarDefaultNumber(base)
                    if T.Number(live) and (not T.Number(gdef) or not SameNum(live, gdef)) then
                        if tbl[base] == nil or not SameNum(tbl[base], live) then
                            tbl[base] = live
                            locked = locked + 1
                        end
                    end
                end
            end
        end
    end

    if locked > 0 then
        PushUndoStep(undoStep)
        T.lastStatus = format("Locked %d live setting(s)", locked)
        T.Say(format("Locked %d non-default live setting(s) into %s profile for Keep Values.", locked, prof:gsub("^%l", string.upper)))
    else
        T.Say("All non-default live settings are already locked in this profile.")
    end
    if T.RefreshUI then T.RefreshUI() end
    return locked
end

function T.SetPaused(on, skipBase)
    if not T.db then LoadSettings() end
    on = on == true
    if InCombat() then
        T.Say("Cannot toggle Pause & Compare during combat.")
        if T.RefreshUI then T.RefreshUI() end
        return false
    end
    ClearPendingQueue()
    if giFlushState then CancelPendingGiFlush(true) end
    if on then
        if T.db.paused then
            if T.RefreshUI then T.RefreshUI() end
            return true
        end
        local activeNames = {}
        local function AddActive(name)
            if name and not T.IsBlockedCVar(name) and T.CVarExists(name) then
                activeNames[name] = true
            end
        end

        -- 1. Active World overrides (+ companion + RAID twins if mirrored)
        for base in pairs(T.db.values) do
            local def = T.DEFS[base]
            if def then
                AddActive(base)
                if def.companion then AddActive(def.companion[1]) end
                if T.db.mirrorRaid then AddActive(T.GetRaidCVar(def)) end
            end
        end
        -- 2. Independent Raid overrides (when Mirror Raid is OFF)
        if not T.db.mirrorRaid then
            for base in pairs(T.db.raidValues) do
                local def = T.DEFS[base]
                if def then AddActive(T.GetRaidCVar(def)) end
            end
        end
        -- 3. Active City overrides ONLY when City Mode is currently applied
        if T.db.cityApplied then
            for base in pairs(T.db.cityValues) do
                local def = T.DEFS[base]
                if def then
                    AddActive(base)
                    if def.companion then AddActive(def.companion[1]) end
                end
            end
        end

        for k in pairs(T.db.pauseRestore) do T.db.pauseRestore[k] = nil end
        local writes = {}
        local count = 0
        for name in pairs(activeNames) do
            local target = nil
            local origVal = T.db.orig[name]
            if origVal ~= nil and origVal ~= false then
                target = tonumber(origVal)
            end
            if not T.Number(target) then
                target = T.GetCVarDefaultNumber(name)
            end
            local liveStr = T.ReadCVarString(name)
            local liveNum = tonumber(liveStr or "")
            if T.Number(target) and not SameNum(liveNum, target) then
                T.db.pauseRestore[name] = liveStr
                writes[name] = target
                count = count + 1
            end
        end

        T.db.pauseHadCityApplied = T.db.cityApplied == true
        T.db.paused = true
        T.db.cityApplied = false
        T.lastStatus = "Paused (A/B Compare)"
        if next(writes) then
            CommitBatch(writes, "pause", { statusText = "Paused (A/B Compare)" })
            T.Say(format("Paused: temporarily reverted %d setting(s) for A/B comparison.", count))
        else
            T.Say("Paused (no active TinkerHDR overrides to revert).")
        end
    else
        if not T.db.paused then
            if T.RefreshUI then T.RefreshUI() end
            return true
        end
        T.db.paused = false
        local writes = {}
        local count = 0
        for name, savedStr in pairs(T.db.pauseRestore) do
            local base = T.BaseCVar(name)
            if not (skipBase and base == skipBase) then
                local num = tonumber(savedStr or "")
                if T.Number(num) and not T.IsBlockedCVar(name) and T.CVarExists(name)
                    and not SameNum(T.ReadCVarNumber(name), num) then
                    writes[name] = num
                    count = count + 1
                end
            end
        end
        T.db.cityApplied = T.db.pauseHadCityApplied == true
        T.db.pauseHadCityApplied = false
        for k in pairs(T.db.pauseRestore) do T.db.pauseRestore[k] = nil end

        if next(writes) then
            CommitBatch(writes, "restore", {
                statusText = T.db.cityApplied and "Synced (City Mode)" or "Synced",
            })
            if not skipBase then
                T.Say(format("Resumed: restored %d TinkerHDR setting(s).", count))
            end
            T.ReconcileCityState("silent")
        elseif not skipBase then
            local applied = T.ApplySaved("manual")
            if applied == 0 then
                T.lastStatus = T.db.cityApplied and "Synced (City Mode)" or "Synced"
                T.Say("Resumed TinkerHDR.")
            end
        else
            T.ReconcileCityState("silent")
        end
    end
    if T.RefreshUI then T.RefreshUI() end
    return true
end

function T.ApplySaved(reason, skipBase)
    if not T.db then LoadSettings() end
    reason = reason or "manual"
    if InCombat() or T.db.paused then return 0 end
    if giFlushState then CancelPendingGiFlush(true) end
    if reason ~= "manual" then
        if not T.IsEnabled() or not T.db.keep then return 0 end
        if T.DetectConflicts() then return 0 end
    end

    local cityActive = T.IsCityModeActive() and next(T.db.cityValues) ~= nil
    local writes = {}
    local baseCount = 0

    -- 1. World profile (skipping base CVars currently owned by active City Mode)
    for base, val in pairs(T.db.values) do
        if base ~= skipBase then
            local def = T.DEFS[base]
            if def and not T.IsBlockedCVar(base) and T.Number(val) then
                if not (cityActive and T.db.cityValues[base] ~= nil) then
                    if T.CVarExists(base) and not SameNum(T.ReadCVarNumber(base), val) then
                        writes[base] = val
                        baseCount = baseCount + 1
                    end
                end
                if T.db.mirrorRaid then
                    local rname = T.GetRaidCVar(def)
                    if rname and T.CVarExists(rname) and not SameNum(T.ReadCVarNumber(rname), val) then
                        writes[rname] = val
                    end
                end
            end
        end
    end

    -- 2. Independent Raid profile (when Mirror Raid is OFF)
    if not T.db.mirrorRaid then
        for base, val in pairs(T.db.raidValues) do
            if base ~= skipBase then
                local def = T.DEFS[base]
                local rname = def and T.GetRaidCVar(def)
                if rname and not T.IsBlockedCVar(rname) and T.CVarExists(rname) and T.Number(val)
                    and not SameNum(T.ReadCVarNumber(rname), val) then
                    writes[rname] = val
                    baseCount = baseCount + 1
                end
            end
        end
    end

    if next(writes) then
        CommitBatch(writes, "restore")
        if reason == "settings" then
            T.Say(format("Re-applied %d TinkerHDR value(s) after Graphics settings closed.", baseCount))
        elseif reason == "manual" then
            T.Say(format("Applied %d TinkerHDR value(s).", baseCount))
        else
            T.Say(format("Restored %d TinkerHDR value(s).", baseCount))
        end
    elseif reason == "manual" and not skipBase and not cityActive then
        T.Say("All TinkerHDR values are already active.")
    end

    -- 3. Reconcile City Mode (applies cityValues if in a city, or restores World if logged out in a city!)
    T.ReconcileCityState(reason == "manual" and "manual" or "silent")
    return baseCount
end

function T.ResetRuntimeState()
    ClearPendingQueue()
    if giFlushState and giFlushState.timer and type(giFlushState.timer.Cancel) == "function" then
        pcall(giFlushState.timer.Cancel, giFlushState.timer)
    end
    giFlushToken = giFlushToken + 1
    giFlushState = nil
    pendingGiFlush = false
    pendingGiFlushRestore = false
    giLastAutoFlush = -999
    giLoadGraceUntil = 0
    ResetGiWatcherCounters(0)
    for i = #undoStack, 1, -1 do undoStack[i] = nil end
    conflictCache = nil
    pendingZoneSync = false
    T.lastStatus = "Synced"
    T.lastClamped = nil
    T.ClearCVarCache()
    SyncGiWatcher()
end

---------------------------------------------------------------------------
-- Passive SettingsPanel OnHide hook (ZERO Settings proxy registration!)
---------------------------------------------------------------------------
local settingsHooked = false
local function HookSettingsPanel()
    local sp = _G.SettingsPanel
    if settingsHooked or not sp or type(sp.HookScript) ~= "function" then return end
    settingsHooked = true
    sp:HookScript("OnHide", function()
        if not InCombat() and next(pendingQueue) then
            CancelQueueTimer()
            FlushQueue()
        end
        if T.db and T.IsEnabled() and T.db.keep and not T.db.paused then
            if C_Timer and type(C_Timer.After) == "function" then
                C_Timer.After(1.0, function() T.ApplySaved("settings") end)
            end
        end
    end)
end

---------------------------------------------------------------------------
-- Slash commands & Hub registration
---------------------------------------------------------------------------
function T.Command(msg)
    if not T.db then LoadSettings() end
    local cmd, arg = (msg or ""):lower():match("^%s*(%S*)%s*(%S*)")
    cmd, arg = cmd or "", arg or ""
    if cmd == "show" then
        if T.ShowWindow then T.ShowWindow() end
    elseif cmd == "hide" then
        if T.window then T.window:Hide() end
    elseif cmd == "resetpos" then
        T.db.x, T.db.y = 0, 0
        if T.ResetPosition then T.ResetPosition() end
        T.Say("Window position reset.")
    elseif cmd == "undo" then
        T.Undo()
    elseif cmd == "apply" then
        T.ApplySaved("manual")
    elseif cmd == "pause" then
        T.SetPaused(not T.db.paused)
    elseif cmd == "reset" then
        T.ResetAll()
    elseif cmd == "defaults" then
        T.ResetAllToGameDefaults()
    elseif cmd == "lock" then
        T.LockCurrentSettings()
    elseif cmd == "flushgi" or cmd == "flush" then
        T.FlushGI("manual")
    elseif cmd == "autoflush" then
        if arg == "on" then T.SetAutoFlushGI(true)
        elseif arg == "off" then T.SetAutoFlushGI(false)
        else T.SetAutoFlushGI(not T.db.autoFlushGI) end
        T.Say("Auto-Flush GI on Alt-Tab return " .. (T.db.autoFlushGI and "enabled." or "disabled."))
    elseif cmd == "city" then
        if arg == "on" then T.SetCityMode(true)
        elseif arg == "off" then T.SetCityMode(false)
        else T.SetCityMode(not T.db.cityMode) end
        T.Say("City Mode " .. (T.db.cityMode and "enabled." or "disabled."))
    elseif cmd == "profile" then
        if VALID_PROFILES[arg] then
            T.SetEditingProfile(arg)
            T.Say("Editing profile switched to " .. arg:gsub("^%l", string.upper) .. ".")
        else
            T.Say("Usage: /thdr profile world | city | raid")
        end
    elseif cmd == "status" then
        local conflicts = T.DetectConflicts(true)
        local hdr = T.ReadCVarNumber("HDROutput")
        local inCity, cityName = T.DetectCapitalCity()
        T.Say(format("TinkerHDR %s | Profiles W:%d C:%d R:%d | HDR: %s | City Mode: %s (%s) | Keep: %s | Mirror Raid: %s | Auto-Flush GI: %s | Paused: %s | Conflicts: %s",
            T.IsEnabled() and "ON" or "OFF",
            T.GetTotalProfileCount("world"),
            T.GetTotalProfileCount("city"),
            T.GetTotalProfileCount("raid"),
            (hdr and hdr >= 1) and "ON" or "OFF",
            T.db.cityMode and "ON" or "OFF",
            inCity and (cityName or "In City") or "Outside",
            T.db.keep and "ON" or "OFF",
            T.db.mirrorRaid and "ON" or "OFF",
            T.db.autoFlushGI and "ON" or "OFF",
            T.db.paused and "YES" or "NO",
            conflicts and table.concat(conflicts, ", ") or "None"))
    elseif cmd == "help" then
        T.Say("/thdr - toggle | flushgi | autoflush [on|off] | city [on|off] | profile [world|city|raid] | defaults | lock | undo | apply | pause | reset | status | resetpos")
    else
        if T.ToggleWindow then T.ToggleWindow() end
    end
end

SLASH_TINKERHDR1 = "/tinkerhdr"
SLASH_TINKERHDR2 = "/thdr"
SlashCmdList.TINKERHDR = function(msg) T.Command(msg) end

local function RegisterHub()
    if not ArchmageX or type(ArchmageX.Register) ~= "function" then return end
    ArchmageX:Register("TinkerHDR", {
        title = T.title,
        version = T.version,
        alias = "thdr",
        category = "tools",
        cardAction = "open",
        icon = "Interface\\AddOns\\ArchmageX\\Modules\\TinkerHDR\\Icon",
        description = "Advanced HDR calibration and graphics CVar console with World/City/Raid profiles, Game Defaults, GI Flush, undo, and A/B pause.",
        open = function() if T.ShowWindow then T.ShowWindow() end end,
        settings = function() if T.ShowWindow then T.ShowWindow() end end,
        isEnabled = function() return T.IsEnabled() end,
        setEnabled = function(v) T.SetEnabled(v) end,
    })
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
for _, ev in ipairs({
    "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED",
    "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED", "CVAR_UPDATE",
}) do
    pcall(events.RegisterEvent, events, ev)
end

local conflictNotified = false
events:SetScript("OnEvent", function(_, event, a1, a2)
    if event == "ADDON_LOADED" then
        if a1 == ADDON or a1 == "ArchmageX" then
            LoadSettings()
            RegisterHub()
            SyncGiWatcher()
            if T.SyncTheme then T.SyncTheme() end
        end
        return
    end
    if not T.db then LoadSettings() end
    if event == "PLAYER_LOGIN" then
        HookSettingsPanel()
        RegisterHub()
        SyncGiWatcher()
        if T.SyncTheme then T.SyncTheme() end
    elseif event == "PLAYER_ENTERING_WORLD" then
        HookSettingsPanel()
        RecoverStrandedGiFlush()
        ResetGiWatcherCounters(3.0)
        SyncGiWatcher()
        local isLogin, isReload = a1, a2
        if isLogin or isReload or isLogin == nil then
            local conflicts = T.DetectConflicts(true)
            if conflicts and not conflictNotified then
                conflictNotified = true
                T.Say("|cfff5b82e" .. table.concat(conflicts, ", ") .. "|r is also loaded. Auto-restore is paused to prevent a graphics tug-of-war; manual edits and City Mode remain available.")
            end
            if T.IsEnabled() and not T.db.paused and C_Timer and type(C_Timer.After) == "function" then
                C_Timer.After(2.0, function()
                    if T.db.keep then
                        T.ApplySaved("login")
                    else
                        T.ReconcileCityState("login")
                    end
                end)
            end
        else
            T.ReconcileCityState("zone")
        end
        if T.RefreshUI then T.RefreshUI() end
    elseif event == "ZONE_CHANGED_NEW_AREA" or event == "ZONE_CHANGED" then
        T.ReconcileCityState("zone")
    elseif event == "CVAR_UPDATE" then
        if a1 == "maxFPSBk" or a1 == "useMaxFPSBk" then
            RefreshGiWatcherThresholds()
        end
    elseif event == "PLAYER_REGEN_ENABLED" then
        if pendingGiFlushRestore then
            if giFlushState then
                CompleteGiFlush(giFlushState.token)
            else
                RecoverStrandedGiFlush()
            end
        elseif pendingGiFlush then
            local r = pendingGiFlush
            pendingGiFlush = false
            T.FlushGI(r)
        end
        if next(pendingQueue) then ScheduleFlush() end
        if pendingZoneSync then T.ReconcileCityState("combat_end") end
        if T.RefreshUI then T.RefreshUI() end
    elseif event == "PLAYER_REGEN_DISABLED" then
        if T.RefreshUI then T.RefreshUI() end
    end
end)
