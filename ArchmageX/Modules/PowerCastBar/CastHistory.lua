local _, _AMX = ...; local M = _AMX and _AMX.Module and _AMX.Module("PowerCastBar") or _AMX

-- Store a compact catalog of distinct, visible action labels rather than
-- an unbounded list of timestamps for every individual spellcast.
local function Plain(value)
    if M.Secret(value) or type(value) ~= "string" then return end
    value = value:match("^%s*(.-)%s*$")
    if value ~= "" then return value end
end

local function PublicSpell(value)
    return M.Number(value) and value > 0 and math.floor(value) == value and value or nil
end

local function PublicIcon(value)
    if M.Secret(value) then return end
    if M.Number(value) and value > 0 then return value end
    return Plain(value)
end

local function Count(value)
    return M.Number(value) and math.max(0, math.floor(value)) or 0
end

local function Table(value)
    return not M.Secret(value) and type(value) == "table"
end

local VALID_MODES = { normal = true, centered = true, crafting = true }

function M.ReclassifyCastHistory()
    local history = M.db and M.db.castHistory
    if not Table(history) or not Table(history.entries) or not M.AutomaticLayout then return false end
    local changed = false
    for _, row in pairs(history.entries) do
        if Table(row) and Plain(row.name) then
            local probe = { spell = row.spell, name = row.name }
            local desired = row.automatic
            local verified = row.craftVerified
            if M.CraftingAction and M.CraftingAction(probe) then
                desired = "crafting"
                verified = true
            elseif row.automatic == "crafting" and row.craftVerified then
                desired = "crafting"
                verified = true
            elseif M.IsExplicitUtility and M.IsExplicitUtility(probe) then
                desired = "centered"
                verified = nil
            elseif row.spell and ((M.PlayerKnows and M.PlayerKnows(row.spell)) or (M.HasSpellPowerCost and M.HasSpellPowerCost(row.spell))) then
                desired = "normal"
                verified = nil
            elseif row.automatic == "crafting" then
                desired = "centered"
                verified = nil
            end
            if row.automatic ~= desired then row.automatic = desired; changed = true end
            if row.craftVerified ~= verified then row.craftVerified = verified; changed = true end
        end
    end
    if changed and M.RefreshCastHistory then M.RefreshCastHistory() end
    return changed
end

function M.InitCastHistory()
    local history = M.db.castHistory
    if not Table(history) then history = {}; M.db.castHistory = history end
    if not Table(history.entries) then history.entries = {} end
    history.sequence = Count(history.sequence)
    history.unidentified = Count(history.unidentified)
    for key, row in pairs(history.entries) do
        if not Plain(key) or not Table(row) or not Plain(row.name) then
            history.entries[key] = nil
        else
            row.count = Count(row.count)
            row.last = Count(row.last)
            row.lastTime = PublicSpell(row.lastTime)
            row.spell = PublicSpell(row.spell)
            if not Table(row.spellIDs) then row.spellIDs = {} end
            for id in pairs(row.spellIDs) do
                if not PublicSpell(id) then row.spellIDs[id] = nil else row.spellIDs[id] = true end
            end
            if row.spell then row.spellIDs[row.spell] = true end
            row.icon = PublicIcon(row.icon)
            if not VALID_MODES[row.automatic] then row.automatic = "normal" end
            if not VALID_MODES[row.mode] then row.mode = nil end
            row.craftVerified = row.craftVerified == true or nil
            history.sequence = math.max(history.sequence, row.last)
        end
    end
    -- Defer reclassification during ADDON_LOADED until client spellbook/mount/recipe
    -- databases are loaded at PLAYER_LOGIN (unit tests without IsLoggedIn run immediately).
    if type(IsLoggedIn) ~= "function" or IsLoggedIn() then
        M.ReclassifyCastHistory()
    end
end

local function Identity(current, entries)
    local spell = PublicSpell(current.spell)
    local name = Plain(current.name) or Plain(current.spellName)
    -- When a readable label is provided, group ranks and shared generic
    -- interaction names together. No comparison or persistence of secrets.
    if name then return "name:" .. name:lower(), name, spell end
    if not spell then return end
    -- If only the ID is public, re-use an unambiguous previously seen label.
    local match, ambiguous
    for key, row in pairs(entries) do
        if row.spellIDs and row.spellIDs[spell] then
            if match then match = nil; ambiguous = true; break end
            match = key
        end
    end
    if match then return match, entries[match].name, spell end
    local publicName = not ambiguous and Plain(M.Safe(C_Spell and C_Spell.GetSpellName, spell))
    if publicName then return "name:" .. publicName:lower(), publicName, spell end
    return "id:" .. spell, "Spell " .. spell, spell
end

function M.CastLayout(key, automatic)
    local row = key and M.db.castHistory.entries[key]
    if row and VALID_MODES[row.mode] then return row.mode end
    if VALID_MODES[automatic] then return automatic end
    return automatic == true and "centered" or "normal"
end

-- Called only on accepted cast synchronization, not on every OnUpdate.
-- Carry the prior observation through pushback, channels, and polling.
function M.ObserveCast(current, previous)
    local history = M.db.castHistory
    local entries = history.entries
    local oldKey = previous and previous.historyKey
    local seen = previous and previous.historySeen
    local key, name, spell
    if oldKey and entries[oldKey] then
        -- Keep the identity stable during the same cast (a label can become
        -- restricted during combat, or an ID become available later).
        key, name, spell = oldKey, entries[oldKey].name, PublicSpell(current.spell)
    else
        key, name, spell = Identity(current, entries)
    end
    local changed = false
    if not seen then
        history.sequence = history.sequence + 1
        current.historySequence = history.sequence
        current.historyTime = PublicSpell(M.Safe(GetServerTime)) or PublicSpell(M.Safe(time))
        if not key then history.unidentified = history.unidentified + 1; changed = true end
    else
        current.historySequence = previous.historySequence
        current.historyTime = previous.historyTime
    end
    current.historySeen, current.historyKey = true, key
    if key then
        local row = entries[key]
        if not row then
            row = {name = name, count = 0, last = 0, spellIDs = {}}
            entries[key] = row
        end
        if not seen or not oldKey then
            if seen and not oldKey then history.unidentified = math.max(0, history.unidentified - 1) end
            row.count = row.count + 1
            local sequence = current.historySequence or history.sequence
            if sequence >= row.last then
                row.last = sequence
                if current.historyTime then row.lastTime = current.historyTime end
            end
            changed = true
        end
        local automatic = current.automaticLayout or (current.automaticUtility and "centered" or "normal")
        local icon = PublicIcon(M.ResolveCastIcon and M.ResolveCastIcon(current) or current.icon)
        if row.automatic ~= automatic then row.automatic = automatic; changed = true end
        local verified = automatic == "crafting" or nil
        if row.craftVerified ~= verified then row.craftVerified = verified; changed = true end
        if spell then
            if not row.spellIDs[spell] then row.spellIDs[spell] = true; changed = true end
            if row.spell ~= spell then row.spell = spell; changed = true end
        end
        if icon and row.icon ~= icon then row.icon = icon; changed = true end
    end
    if changed and M.RefreshCastHistory then M.RefreshCastHistory() end
    return M.CastLayout(key, current.automaticLayout or current.automaticUtility)
end

function M.SetCastLayout(key, mode)
    if not VALID_MODES[mode] and mode ~= "auto" then return false end
    local row = M.db.castHistory.entries[key]
    if not row then return false end
    row.mode = mode ~= "auto" and mode or nil
    if M.RefreshActiveCastLayout then M.RefreshActiveCastLayout(key) end
    if M.RefreshCastHistory then M.RefreshCastHistory() end
    return true
end
