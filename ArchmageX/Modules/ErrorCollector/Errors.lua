local addon, _AMX = ...; local M = _AMX and _AMX.Module and _AMX.Module("ErrorCollector") or _AMX
M.version = "0.1.11"

local MAX_ENTRIES, MAX_MESSAGE, MAX_STACK = 20, 768, 2200
local db, activeHandler
local byKind = {}
local handlerDepth = 0
local captureBuild = "Unknown"

local function Public(value)
    return not (issecretvalue and issecretvalue(value))
end

local function Text(value, limit)
    if not Public(value) or type(value) ~= "string" or value == "" then return end
    -- Strip any private K-string markup that might be embedded in an error.
    value = value:gsub("|K.-|k", "[redacted]")
    if #value > limit then return value:sub(1, limit) .. " [truncated]" end
    return value
end

local function Count(value)
    if type(value) == "number" and value >= 0 and value < math.huge then return math.floor(value) end
    return 0
end

local function LuaStack()
    if type(debugstack) ~= "function" then return end
    local first = 3
    if type(GetCallstackHeight) == "function" and type(GetErrorCallstackHeight) == "function" then
        local height, original = GetCallstackHeight(), GetErrorCallstackHeight()
        if Public(height) and Public(original) and type(height) == "number" and type(original) == "number" and original > 0 then
            first = math.max(1, height - original + 1)
        end
    end
    return Text(debugstack(first, 18, 6), MAX_STACK)
end

local function EventStack()
    if type(debugstack) ~= "function" then return end
    return Text(debugstack(3, 18, 6), MAX_STACK)
end

local function EntryKey(entry)
    return entry.build .. "\n" .. entry.message
end

local function Index(entry)
    local group = byKind[entry.kind]
    if not group then group = {}; byKind[entry.kind] = group end
    group[EntryKey(entry)] = entry
end

local function Restore()
    if type(ErrorCollectorDB) ~= "table" then ErrorCollectorDB = {} end
    db = ErrorCollectorDB
    if type(db.enabled) ~= "boolean" then db.enabled = true end
    if type(db.showNotices) ~= "boolean" then db.showNotices = true end
    local saved = type(db.entries) == "table" and db.entries or {}
    db.entries = {}
    db.evicted = Count(db.evicted)
    for i = math.max(1, #saved - MAX_ENTRIES + 1), #saved do
        local entry = saved[i]
        if type(entry) == "table" and type(entry.kind) == "string" and type(entry.message) == "string" then
            entry.kind = Text(entry.kind, 64) or "Lua error"
            entry.message = Text(entry.message, MAX_MESSAGE + 12) or "Message unavailable"
            entry.stack = Text(entry.stack, MAX_STACK + 12)
            entry.build = Text(entry.build, 64) or "Unknown"
            entry.count, entry.combat = Count(entry.count), Count(entry.combat)
            entry.first, entry.last = Count(entry.first), Count(entry.last)
            entry.sequence = Count(entry.sequence)
            db.entries[#db.entries + 1] = entry
            Index(entry)
        end
    end
    db.sequence = Count(db.sequence)
end

local function Record(kind, message, captureStack)
    if not db or not db.enabled then return end
    message = Text(message, MAX_MESSAGE) or "Message unavailable"
    local group = byKind[kind]
    local entry = group and group[captureBuild .. "\n" .. message]
    local now = time()
    if not entry then
        -- Get a stack once per distinct message and keep recurring messages in the report.
        local stack
        if captureStack == true then
            local ok, trace = pcall(LuaStack)
            if ok then stack = trace end
        elseif captureStack == "event" then
            local ok, trace = pcall(EventStack)
            if ok then stack = trace end
        end
        if #db.entries >= MAX_ENTRIES then
            local oldest = 1
            for i = 2, #db.entries do
                if db.entries[i].sequence < db.entries[oldest].sequence then oldest = i end
            end
            local expired = table.remove(db.entries, oldest)
            byKind[expired.kind][EntryKey(expired)] = nil
            db.evicted = db.evicted + 1
        end
        entry = {kind = kind, message = message, build = captureBuild, stack = stack, first = now, count = 0, combat = 0}
        db.entries[#db.entries + 1] = entry
        Index(entry)
    end
    db.sequence = db.sequence + 1
    entry.sequence, entry.last = db.sequence, now
    entry.count = entry.count + 1
    if InCombatLockdown() then entry.combat = entry.combat + 1 end
end

local function InstallHandler()
    if type(geterrorhandler) ~= "function" or type(seterrorhandler) ~= "function" then return end
    local previous = geterrorhandler()
    if previous == activeHandler and activeHandler then return end
    local forwarding = false
    local function Handler(message)
        -- Another handler can delegate to an earlier wrapper or call the current handler again.
        if forwarding then return end
        forwarding = true
        handlerDepth = handlerDepth + 1
        local captured
        if handlerDepth == 1 and db.enabled then
            captured = pcall(Record, "Lua error", message, true)
            if captured then pcall(M.QueueNotice, "Lua error") end
        end
        -- The prior handler can open Blizzard's Lua window or trigger the error flood dialog.
        if not captured and type(previous) == "function" then pcall(previous, message) end
        handlerDepth = handlerDepth - 1
        forwarding = false
        return message
    end
    local ok = pcall(seterrorhandler, Handler)
    if ok then activeHandler = Handler end
end

function M.IsEnabled()
    return db and db.enabled or false
end

function M.SetEnabled(value)
    if not db then return end
    db.enabled = value == true
    M.UpdatePresentation()
    if db.enabled then InstallHandler() end
end

function M.ShowsNotices()
    return db and db.showNotices ~= false or false
end

function M.SetShowNotices(value)
    if not db then return end
    db.showNotices = value == true
end

function M.GetLog()
    local entries = {}
    for i, entry in ipairs(db.entries) do entries[i] = entry end
    table.sort(entries, function(a, b) return a.sequence > b.sequence end)
    return entries, db.evicted, captureBuild
end

function M.GetHandlerStatus()
    if not activeHandler then return "unavailable" end
    if geterrorhandler() == activeHandler then return "active" end
    return "another handler is active; capture depends on its error chain"
end

function M.Clear()
    db.entries, db.sequence, db.evicted = {}, 0, 0
    byKind = {}
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("LUA_WARNING")
events:RegisterEvent("ADDON_ACTION_BLOCKED")
events:RegisterEvent("ADDON_ACTION_FORBIDDEN")
events:SetScript("OnEvent", function(_, event, first, second)
    if event == "ADDON_LOADED" then
        if first == addon then
            Restore()
            local version, build = GetBuildInfo()
            captureBuild = ("%s (%s)"):format(version, build)
            InstallHandler()
            M.UpdatePresentation()
        elseif db and (first == "Blizzard_ScriptErrorsFrame" or first == "Blizzard_StaticPopup") then
            M.UpdatePresentation()
        end
    elseif not db then return
    elseif event == "PLAYER_LOGIN" then
        InstallHandler()
        M.UpdatePresentation()
        M.QueueNotice()
    elseif db.enabled then
        if event == "LUA_WARNING" then
            Record(event, first)
        else
            local name = Text(first, 128) or "Unknown addon"
            local action = Text(second, MAX_MESSAGE - 132) or "Unknown action"
            Record(event, name .. " -> " .. action, "event")
        end
        M.QueueNotice(event)
    end
end)
