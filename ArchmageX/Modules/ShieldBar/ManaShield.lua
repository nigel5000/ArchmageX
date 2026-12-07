local _, _AMX = ...; local S = _AMX and _AMX.Module and _AMX.Module("ShieldBar") or _AMX
local ranks = {1463, 8494, 8495, 10191, 10192, 10193}
local capacity = {[1463] = 120, [8494] = 210, [8495] = 300, [10191] = 390, [10192] = 480, [10193] = 570}
local instanceID, rankID, expires, lastAmount, castAt, auraName
S.ManaCastGrace = .7
local MANA_SHIELD_DURATION = 60

local function Secret(v) return issecretvalue and issecretvalue(v) end
local function Number(v)
    return not Secret(v) and type(v) == "number" and v == v and math.abs(v) < math.huge
end
local function String(v) return not Secret(v) and type(v) == "string" end
local function Table(v) return not Secret(v) and type(v) == "table" end
local function Raw(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, v = pcall(fn, ...)
    if ok then return v end
end
local function Name()
    if auraName then return auraName end
    local name = Raw(C_Spell and C_Spell.GetSpellName, 1463)
    if not String(name) then
        local info = Raw(C_Spell and C_Spell.GetSpellInfo, 1463)
        if Table(info) then name = info.name end
    end
    if String(name) and name ~= "" then auraName = name; return name end
    return "Mana Shield"
end
local function Match(aura)
    if not Table(aura) then return false end
    local id, name = aura.spellId, aura.name
    if (Number(id) and capacity[id]) or (String(name) and name == Name()) then
        return true, Number(id) and id or nil
    end
    return false
end
local function FindAura(api)
    if type(api.GetPlayerAuraBySpellID) == "function" then
        for _, id in ipairs(ranks) do
            local aura = Raw(api.GetPlayerAuraBySpellID, id)
            if Table(aura) then
                local actual = aura.spellId
                if not Number(actual) or capacity[actual] then
                    return aura, Number(actual) and actual or id
                end
            end
        end
    end
    local aura = Raw(api.GetAuraDataBySpellName, "player", Name(), "HELPFUL")
    if Table(aura) then
        local id = aura.spellId
        return aura, Number(id) and id or nil
    end
    if type(api.GetAuraDataByIndex) == "function" then
        for i = 1, 64 do
            aura = Raw(api.GetAuraDataByIndex, "player", i, "HELPFUL")
            if Secret(aura) or aura == nil then break end
            local matched, id = Match(aura)
            if matched then return aura, id end
        end
    end
end
local function ClearAura()
    instanceID, rankID, expires, lastAmount, castAt = nil, nil, nil, nil, nil
    S.StopManaMeter()
end
function S.ResetManaShield()
    ClearAura()
end
function S.NoteManaCast(id)
    if not Number(id) or not capacity[id] then return false end
    local now = Raw(GetTime)
    if not Number(now) then return false end
    ClearAura()
    rankID, expires, castAt = id, now + MANA_SHIELD_DURATION, now
    S.StartManaMeter(id, capacity[id], true)
    return true
end
local function Remember(aura, id)
    local instance, expiration = aura.auraInstanceID, aura.expirationTime
    if (Number(instance) and instanceID and instanceID ~= instance)
        or (id and rankID and rankID ~= id) then
        ClearAura()
    end
    if Number(instance) then instanceID = instance end
    if Number(expiration) and expiration > 0 then expires = expiration end
    rankID = id or rankID
    local now = Raw(GetTime)
    if not expires and Number(now) then expires = now + MANA_SHIELD_DURATION end
    local points = aura.points
    if Table(points) then
        local amount = points[1]
        if Number(amount) and amount > 0 then lastAmount = amount end
        return amount
    end
end
function S.ObserveManaAura(update)
    if not Table(update) then return end
    local removed = update.removedAuraInstanceIDs
    if instanceID and Table(removed) then
        for _, id in ipairs(removed) do
            if Number(id) and id == instanceID then ClearAura(); break end
        end
    end
    local added = update.addedAuras
    if Table(added) then
        for _, aura in ipairs(added) do
            local matched, id = Match(aura)
            if matched then Remember(aura, id); break end
        end
    end
end
local function HasInstance(api)
    local ids = Raw(api.GetUnitAuraInstanceIDs, "player", "HELPFUL")
    if Table(ids) then
        local opaque = false
        for _, id in ipairs(ids) do
            if Number(id) and id == instanceID then return true end
            if Secret(id) then opaque = true end
        end
        if not opaque then return false end
    end
    -- This API requires a valid instance. The returned duration object can
    -- confirm presence even when the amount and the aura list are protected.
    local duration = Raw(api.GetAuraDuration, "player", instanceID)
    if not Secret(duration) and (type(duration) == "userdata" or type(duration) == "table") then
        return true
    end
end
local function Fallback()
    if lastAmount then return lastAmount, "last readable amount" end
    if capacity[rankID] then return capacity[rankID], "rank estimate" end
    return nil, "amount unavailable"
end
local function TrackedAmount(amount, source, confirmed)
    local fallback, method = Fallback()
    if Number(amount) and amount > 0 then S.SetManaMeterCapacity(rankID, amount) end
    local remaining, protected = S.ReadManaMeter(rankID)
    if Number(remaining) and remaining == 0 then
        if Number(amount) and amount > 0 then
            return amount, "aura points", rankID, fallback, method, instanceID
        end
        if not confirmed then ClearAura(); return end
        -- A visible buff outranks an estimate that hit its assumed capacity.
        return nil, "active, meter estimate exhausted", rankID, nil, "amount unavailable", instanceID
    end
    if Secret(protected) then
        if Number(remaining) and remaining > 0 then fallback, method = remaining, "damage meter estimate" end
        return protected, "damage meter estimate", rankID, fallback, method, instanceID
    end
    if Number(remaining) and remaining > 0 then
        return remaining, "damage meter estimate", rankID, remaining, "damage meter estimate", instanceID
    end
    if Number(amount) and amount > 0 then
        return amount, "aura points", rankID, fallback, method, instanceID
    end
    if Secret(amount) then
        return amount, "restricted aura points", rankID, fallback, method, instanceID
    end
    return nil, source or method, rankID, fallback, method, instanceID
end
function S.ReadManaShield()
    local api = C_UnitAuras
    local now = Raw(GetTime)
    if expires and Number(now) and now >= expires then ClearAura() end
    if api then
        local aura, id
        if instanceID then
            local byInstance = Raw(api.GetAuraDataByAuraInstanceID, "player", instanceID)
            if Table(byInstance) then aura, id = byInstance, rankID end
        end
        if not aura then aura, id = FindAura(api) end
        local fresh = castAt and Number(now) and now - castAt < S.ManaCastGrace
        if aura and not (fresh and id and id ~= rankID) then
            return TrackedAmount(Remember(aura, id), nil, true)
        end
        if instanceID then
            local present = HasInstance(api)
            if present then return TrackedAmount(nil, "active aura instance", true) end
            local inCombat = Raw(InCombatLockdown)
            if present == false and not fresh and not Secret(inCombat) and inCombat ~= true then
                ClearAura()
                return
            end
        end
    end
    -- A failed/blocked lookup is not removal. Keep a successful self cast
    -- (or the last confirmed aura) until removal, measured depletion or expiry.
    if expires then return TrackedAmount(nil, "buff lookup unavailable", false) end
end
