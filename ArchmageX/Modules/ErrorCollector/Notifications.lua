local _, _AMX = ...; local M = _AMX and _AMX.Module and _AMX.Module("ErrorCollector") or _AMX

local NOTICE_INTERVAL = 5
local lastNotice, queued
local pending = {0, 0, 0}
local notices = {
    {"Lua error", "Lua errors"},
    {"Lua warning", "Lua warnings"},
    {"blocked addon action", "blocked addon actions"},
}
local severity = {
    ["Lua error"] = 1,
    LUA_WARNING = 2,
    ADDON_ACTION_BLOCKED = 3,
    ADDON_ACTION_FORBIDDEN = 3,
}
local critical = false

local function FlushNotice()
    queued = false
    if not M.IsEnabled() or (M.ShowsNotices and not M.ShowsNotices()) then return end
    local chat = DEFAULT_CHAT_FRAME
    if not chat then return end

    local parts = {}
    for i, labels in ipairs(notices) do
        local count = pending[i]
        if count > 0 then
            parts[#parts + 1] = ("%d %s"):format(count, labels[count == 1 and 1 or 2])
            pending[i] = 0
        end
    end
    if #parts == 0 then return end

    local message = "Error Collector: Captured " .. table.concat(parts, ", ") .. ". /amxerrors for the report."
    local green, blue = .82, .15
    if critical then green, blue = .32, .32 end
    critical = false
    lastNotice = GetTime()
    pcall(chat.AddMessage, chat, message, 1, green, blue)
end

function M.QueueNotice(kind)
    if kind then
        local index = severity[kind]
        pending[index] = pending[index] + 1
        if index == 1 or kind == "ADDON_ACTION_FORBIDDEN" then critical = true end
    elseif pending[1] + pending[2] + pending[3] == 0 then return end

    if queued then return end
    local delay = lastNotice and math.max(0, lastNotice + NOTICE_INTERVAL - GetTime()) or 0
    queued = true
    C_Timer.After(delay, FlushNotice)
end

local popupHooked, warningFrame
local function SuppressPopup(which)
    if not M.IsEnabled() or (issecretvalue and issecretvalue(which)) then return end
    if which == "TOO_MANY_LUA_ERRORS" or which == "ADDON_ACTION_FORBIDDEN" then
        pcall(StaticPopup_Hide, which)
    end
end

function M.UpdatePresentation()
    if M.IsEnabled() then
        if not popupHooked and type(hooksecurefunc) == "function" and type(StaticPopup_Show) == "function" then
            popupHooked = pcall(hooksecurefunc, "StaticPopup_Show", SuppressPopup)
        end
        -- Warnings have their own route into Blizzard's Lua error window and error flood counter.
        local frame = ScriptErrorsFrame
        if not warningFrame and frame and not frame:IsForbidden() and frame:IsEventRegistered("LUA_WARNING") then
            if pcall(frame.UnregisterEvent, frame, "LUA_WARNING") then warningFrame = frame end
        end
    else
        if warningFrame then
            if pcall(warningFrame.RegisterEvent, warningFrame, "LUA_WARNING") then warningFrame = nil end
        end
        pending[1], pending[2], pending[3] = 0, 0, 0
        critical = false
    end
end
