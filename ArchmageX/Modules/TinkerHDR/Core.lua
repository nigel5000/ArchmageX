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
-- SavedVariables & runtime state
---------------------------------------------------------------------------
local pendingQueue = {}
local flushTimer = nil
local undoStack = {}
local conflictCache = nil

T.lastStatus = "Synced"
T.lastClamped = nil

local function LoadSettings()
    if not T.Table(TinkerHDRDB) then TinkerHDRDB = {} end
    local db = TinkerHDRDB
    if type(db.enabled) ~= "boolean" then db.enabled = true end
    if type(db.keep) ~= "boolean" then db.keep = true end
    if type(db.mirrorRaid) ~= "boolean" then db.mirrorRaid = true end
    if type(db.paused) ~= "boolean" then db.paused = false end
    if not T.Text(db.selectedCategory) or not T.CATEGORY_BY_KEY[db.selectedCategory] then
        db.selectedCategory = "hdr"
    end
    if not T.Number(db.x) then db.x = 0 end
    if not T.Number(db.y) then db.y = 0 end
    if not T.Table(db.values) then db.values = {} end
    if not T.Table(db.orig) then db.orig = {} end
    db.schemaVersion = 1
    T.db = db
    return db
end
T.LoadSettings = LoadSettings

function T.IsEnabled()
    if not T.db then LoadSettings() end
    return T.db.enabled ~= false
end

function T.SetEnabled(flag)
    if not T.db then LoadSettings() end
    T.db.enabled = flag == true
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

function T.GetModifiedCount(catKey)
    if not T.db then LoadSettings() end
    local count = 0
    for cvar in pairs(T.db.values) do
        local def = T.DEFS[cvar]
        if def and (catKey == nil or def.category == catKey) then
            count = count + 1
        end
    end
    return count
end

function T.GetLiveValue(cvar)
    if pendingQueue[cvar] ~= nil then return pendingQueue[cvar] end
    return T.ReadCVarNumber(cvar)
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
-- Write pipeline: relational guards, companions, readback, undo
---------------------------------------------------------------------------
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
    return ApiSetCVar(name, val)
end

local function ApplyRelationalGuards(writes)
    local notes = {}
    local includeRaid = T.db and T.db.mirrorRaid == true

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

local function ExpandCompanions(writes)
    if not T.db then return end
    local additions = {}
    for name in pairs(writes) do
        local def = T.DEFS[name]
        if def and def.companion then
            local compCVar, compVal = def.companion[1], def.companion[2]
            if T.db.values[compCVar] == nil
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
    if InCombat() or not next(writes) then return {} end

    local pairNotes = {}
    if reason ~= "undo" and reason ~= "reset" and reason ~= "pause" then
        pairNotes = ApplyRelationalGuards(writes)
        ExpandCompanions(writes)
    end

    local prevCVars = {}
    local prevValues = {}
    local prevOrig = {}
    local wrote = {}
    local touchedBases = {}

    for name, val in pairs(writes) do
        if not T.IsBlockedCVar(name) and T.CVarExists(name) and T.Number(val) then
            local base = T.BaseCVar(name)
            if base then
                touchedBases[base] = true
                if prevValues[base] == nil then
                    prevValues[base] = T.db.values[base] == nil and false or T.db.values[base]
                end
            end
            if prevOrig[name] == nil then
                prevOrig[name] = T.db.orig[name] == nil and false or T.db.orig[name]
            end
            local beforeNum = T.ReadCVarNumber(name)
            if not SameNum(beforeNum, val) then
                if T.db.orig[name] == nil and reason ~= "reset" and reason ~= "pause" then
                    local rawBefore = T.ReadCVarString(name)
                    T.db.orig[name] = rawBefore ~= nil and rawBefore or false
                end
                prevCVars[name] = beforeNum
                if WriteRaw(name, val) then
                    wrote[name] = val
                end
            end
        end
    end

    -- Apply explicit DB metadata updates for reset/undo before recording undo entry
    if reason == "reset" and meta and meta.clearBases then
        for base in pairs(meta.clearBases) do
            if prevValues[base] == nil then
                prevValues[base] = T.db.values[base] == nil and false or T.db.values[base]
            end
            if prevOrig[base] == nil then
                prevOrig[base] = T.db.orig[base] == nil and false or T.db.orig[base]
            end
            local def = T.DEFS[base]
            local rname = def and T.GetRaidCVar(def)
            if rname and prevOrig[rname] == nil then
                prevOrig[rname] = T.db.orig[rname] == nil and false or T.db.orig[rname]
            end
            T.db.values[base] = nil
            T.db.orig[base] = nil
            if rname then T.db.orig[rname] = nil end
        end
    elseif reason == "undo" and meta then
        if meta.prevValues then
            for base, val in pairs(meta.prevValues) do
                T.db.values[base] = (val == false) and nil or val
            end
        end
        if meta.prevOrig then
            for cvarName, origVal in pairs(meta.prevOrig) do
                T.db.orig[cvarName] = (origVal == false) and nil or origVal
            end
        end
    end

    if next(prevCVars) and reason ~= "undo" and reason ~= "pause" then
        undoStack[#undoStack + 1] = {
            prevCVars = prevCVars,
            prevValues = prevValues,
            prevOrig = prevOrig,
        }
        if #undoStack > 30 then
            table.remove(undoStack, 1)
        end
    end

    local function VerifyReadback()
        local clamped = {}
        for name, wanted in pairs(wrote) do
            local actual = T.ReadCVarNumber(name)
            if T.Number(actual) and not SameNum(actual, wanted) and T.DEFS[name] then
                clamped[#clamped + 1] = format("%s stays at %s", T.DEFS[name].label, T.FormatDisplayValue(T.DEFS[name], actual))
            end
        end

        if reason == "user" or reason == "restore" then
            for base in pairs(touchedBases) do
                if writes[base] ~= nil then
                    local kept = T.ReadCVarNumber(base)
                    T.db.values[base] = T.Number(kept) and kept or writes[base]
                end
            end
        end

        if #clamped > 0 then
            T.lastClamped = table.concat(clamped, ", ")
            T.lastStatus = "Clamped: " .. T.lastClamped
            T.Say("Client clamped: " .. T.lastClamped .. ".")
        else
            T.lastClamped = nil
            T.lastStatus = T.db.paused and "Paused (A/B Compare)" or "Synced"
        end

        if reason == "user" then
            for note in pairs(pairNotes) do T.Say(note) end
        end

        if T.RefreshUI then T.RefreshUI() end
    end

    if C_Timer and type(C_Timer.After) == "function" then
        C_Timer.After(0.15, VerifyReadback)
    else
        VerifyReadback()
    end

    return touchedBases
end

local function FlushQueue()
    flushTimer = nil
    if InCombat() then
        T.lastStatus = "Queued (combat)"
        if T.RefreshUI then T.RefreshUI() end
        return
    end
    if not next(pendingQueue) then return end
    local writes = {}
    local includeRaid = T.db and T.db.mirrorRaid == true
    for base, val in pairs(pendingQueue) do
        writes[base] = val
        if includeRaid then
            local def = T.DEFS[base]
            local rname = def and T.GetRaidCVar(def)
            if rname and T.CVarExists(rname) then
                writes[rname] = val
            end
        end
    end
    for k in pairs(pendingQueue) do pendingQueue[k] = nil end
    CommitBatch(writes, "user")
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
    local snapped = T.ClampUserValue(def, value, opts and opts.fine)
    if not T.Number(snapped) then return false end
    local current = T.GetLiveValue(cvar)
    if SameNum(snapped, current) then return false end

    if InCombat() then
        pendingQueue[cvar] = snapped
        T.lastStatus = "Queued (combat)"
        T.Say("In combat: queued " .. def.label .. " to apply when combat ends.")
        if T.RefreshUI then T.RefreshUI() end
        return true
    end

    if T.db.paused then
        T.db.paused = false
        -- Re-apply other saved values cleanly without overwriting this new edit.
        T.ApplySaved("manual", cvar)
    end

    pendingQueue[cvar] = snapped
    T.lastStatus = "Pending write..."
    ScheduleFlush()
    if T.RefreshUI then T.RefreshUI() end
    return true
end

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
    local step = table.remove(undoStack)
    if not step then
        T.Say("Nothing to undo.")
        return false
    end
    local writes = {}
    for name, beforeVal in pairs(step.prevCVars) do
        if T.Number(beforeVal) then writes[name] = beforeVal end
    end
    CommitBatch(writes, "undo", {
        prevValues = step.prevValues,
        prevOrig = step.prevOrig,
    })
    T.Say("Undid last graphics change.")
    if T.RefreshUI then T.RefreshUI() end
    return true
end

local function CollectResetTargets(catKey)
    local clearBases = {}
    for cvar, def in pairs(T.DEFS) do
        if catKey == nil or def.category == catKey then
            clearBases[cvar] = true
            if def.companion then clearBases[def.companion[1]] = true end
        end
    end
    return clearBases
end

function T.ResetCategory(catKey)
    if not T.db then LoadSettings() end
    if InCombat() then
        T.Say("Cannot reset graphics settings during combat.")
        return false
    end
    ClearPendingQueue()
    local clearBases = CollectResetTargets(catKey)
    local writes = {}
    for base in pairs(clearBases) do
        local def = T.DEFS[base]
        local candidates = { base }
        local rname = def and T.GetRaidCVar(def)
        if rname then candidates[2] = rname end
        for _, name in ipairs(candidates) do
            local origVal = T.db.orig[name]
            if origVal ~= nil and origVal ~= false then
                local num = tonumber(origVal)
                if T.Number(num) then writes[name] = num end
            end
        end
    end

    if next(writes) then
        CommitBatch(writes, "reset", { clearBases = clearBases })
    else
        -- Even if live values already match orig, clear tracked overrides cleanly.
        for base in pairs(clearBases) do
            T.db.values[base] = nil
            T.db.orig[base] = nil
            local def = T.DEFS[base]
            local rname = def and T.GetRaidCVar(def)
            if rname then T.db.orig[rname] = nil end
        end
        if T.RefreshUI then T.RefreshUI() end
    end

    if catKey == nil then
        T.db.paused = false
        T.Say("All TinkerHDR overrides restored to pre-TinkerHDR values.")
    else
        local cat = T.CATEGORY_BY_KEY[catKey]
        T.Say((cat and cat.title or catKey) .. " restored to pre-TinkerHDR values.")
    end
    return true
end

function T.ResetAll()
    return T.ResetCategory(nil)
end

function T.SetPaused(on)
    if not T.db then LoadSettings() end
    on = on == true
    if InCombat() then
        T.Say("Cannot toggle Pause & Compare during combat.")
        if T.RefreshUI then T.RefreshUI() end
        return false
    end
    ClearPendingQueue()
    if on then
        local writes = {}
        for base in pairs(T.db.values) do
            local def = T.DEFS[base]
            local candidates = { base }
            local rname = def and T.GetRaidCVar(def)
            if rname then candidates[#candidates + 1] = rname end
            if def and def.companion then candidates[#candidates + 1] = def.companion[1] end
            for _, name in ipairs(candidates) do
                local origVal = T.db.orig[name]
                if origVal ~= nil and origVal ~= false then
                    local num = tonumber(origVal)
                    if T.Number(num) then writes[name] = num end
                end
            end
        end
        T.db.paused = true
        T.lastStatus = "Paused (A/B Compare)"
        if next(writes) then
            CommitBatch(writes, "pause")
        end
        T.Say("Paused: showing pre-TinkerHDR values. Your saved TinkerHDR settings are preserved.")
    else
        T.db.paused = false
        T.ApplySaved("manual")
    end
    if T.RefreshUI then T.RefreshUI() end
    return true
end

function T.ApplySaved(reason, skipBase)
    if not T.db then LoadSettings() end
    reason = reason or "manual"
    if InCombat() or T.db.paused then return 0 end
    if reason ~= "manual" then
        if not T.IsEnabled() or not T.db.keep then return 0 end
        if T.DetectConflicts() then return 0 end
    end

    local writes = {}
    local includeRaid = T.db.mirrorRaid == true
    local baseCount = 0
    for base, val in pairs(T.db.values) do
        if base ~= skipBase then
            local def = T.DEFS[base]
            if def and not T.IsBlockedCVar(base) and T.Number(val) then
                if T.CVarExists(base) and not SameNum(T.ReadCVarNumber(base), val) then
                    writes[base] = val
                    baseCount = baseCount + 1
                end
                if includeRaid then
                    local rname = T.GetRaidCVar(def)
                    if rname and T.CVarExists(rname) and not SameNum(T.ReadCVarNumber(rname), val) then
                        writes[rname] = val
                    end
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
    elseif reason == "manual" and not skipBase then
        T.Say("All TinkerHDR values are already active.")
    end
    return baseCount
end

function T.ResetRuntimeState()
    ClearPendingQueue()
    for i = #undoStack, 1, -1 do undoStack[i] = nil end
    conflictCache = nil
    T.lastStatus = "Synced"
    T.lastClamped = nil
    T.ClearCVarCache()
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
    local cmd = (msg or ""):lower():match("^%s*(%S*)") or ""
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
    elseif cmd == "status" then
        local conflicts = T.DetectConflicts(true)
        local hdr = T.ReadCVarNumber("HDROutput")
        T.Say(format("TinkerHDR %s | Overrides: %d | HDR: %s | Keep: %s | Raid: %s | Paused: %s | Conflicts: %s",
            T.IsEnabled() and "ON" or "OFF",
            T.GetModifiedCount(),
            (hdr and hdr >= 1) and "ON" or "OFF",
            T.db.keep and "ON" or "OFF",
            T.db.mirrorRaid and "ON" or "OFF",
            T.db.paused and "YES" or "NO",
            conflicts and table.concat(conflicts, ", ") or "None"))
    elseif cmd == "help" then
        T.Say("/thdr or /tinkerhdr - toggle console | undo | apply | pause | reset | status | resetpos")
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
        description = "Advanced HDR calibration and graphics CVar console with debounced writes, readback checks, undo, and A/B pause.",
        open = function() if T.ShowWindow then T.ShowWindow() end end,
        settings = function() if T.ShowWindow then T.ShowWindow() end end,
        isEnabled = function() return T.IsEnabled() end,
        setEnabled = function(v) T.SetEnabled(v) end,
    })
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
for _, ev in ipairs({ "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED" }) do
    pcall(events.RegisterEvent, events, ev)
end

local conflictNotified = false
events:SetScript("OnEvent", function(_, event, a1, a2)
    if event == "ADDON_LOADED" then
        if a1 == ADDON or a1 == "ArchmageX" then
            LoadSettings()
            RegisterHub()
            if T.SyncTheme then T.SyncTheme() end
        end
        return
    end
    if not T.db then LoadSettings() end
    if event == "PLAYER_LOGIN" then
        HookSettingsPanel()
        RegisterHub()
        if T.SyncTheme then T.SyncTheme() end
    elseif event == "PLAYER_ENTERING_WORLD" then
        HookSettingsPanel()
        local isLogin, isReload = a1, a2
        if isLogin or isReload or isLogin == nil then
            local conflicts = T.DetectConflicts(true)
            if conflicts and not conflictNotified then
                conflictNotified = true
                T.Say("|cfff5b82e" .. table.concat(conflicts, ", ") .. "|r is also loaded. Auto-restore is paused to prevent a graphics tug-of-war; manual edits and Apply Now remain available.")
            end
            if T.IsEnabled() and T.db.keep and not T.db.paused and C_Timer and type(C_Timer.After) == "function" then
                C_Timer.After(2.0, function() T.ApplySaved("login") end)
            end
        end
        if T.RefreshUI then T.RefreshUI() end
    elseif event == "PLAYER_REGEN_ENABLED" then
        if next(pendingQueue) then ScheduleFlush() end
        if T.RefreshUI then T.RefreshUI() end
    elseif event == "PLAYER_REGEN_DISABLED" then
        if T.RefreshUI then T.RefreshUI() end
    end
end)
