local _, _AMX = ...; local S = _AMX and _AMX.Module and _AMX.Module("ShieldBar") or _AMX
local currentID, tracking, playerGUID
local lastRead = "idle"
local ABSORBS, HEALING, OVERALL, CURRENT = 4, 2, 0, 1
local ranks = {[1463]=true,[8494]=true,[8495]=true,[10191]=true,[10192]=true,[10193]=true}
local names = {"absorb current", "absorb overall", "healing current", "healing overall"}

local function Secret(v) return issecretvalue and issecretvalue(v) end
local function Number(v)
    return not Secret(v) and type(v) == "number" and v >= 0 and v < math.huge
end
local function Table(v) return not Secret(v) and type(v) == "table" end
local function Try(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, v = pcall(fn, ...)
    if ok then return v end
end
local function Types()
    local types = Enum and Enum.DamageMeterType
    return types and types.Absorbs or ABSORBS, types and types.HealingDone or HEALING
end
function S.ObserveMeterSession(kind, id)
    local absorbs, healing = Types()
    if Number(kind) and (kind == absorbs or kind == healing) and Number(id) and id > 0 then
        currentID = id
    end
end
function S.CacheManaMeterPlayer()
    local guid = Try(UnitGUID, "player")
    if not Secret(guid) and type(guid) == "string" and guid ~= "" then playerGUID = guid end
end
local function ReadSpells(source)
    if Secret(source) then return nil, "source protected" end
    if not Table(source) then return nil, "no source" end
    local spells = source.combatSpells
    if Secret(spells) then return nil, "spell list protected" end
    if not Table(spells) then return nil, "no spell list" end
    local sum, protected, count, opaque, rowID = 0, nil, 0, false, nil
    for _, spell in ipairs(spells) do
        if not Table(spell) or Secret(spell.spellID) then
            opaque = true
        elseif Number(spell.spellID) and ranks[spell.spellID] then
            count = count + 1
            rowID = spell.spellID
            local amount = spell.totalAmount
            if Secret(amount) then protected = amount
            elseif Number(amount) then sum = sum + amount
            else return nil, "amount missing" end
        end
    end
    if count == 0 then return nil, opaque and "spell IDs protected" or "Mana Shield row absent" end
    if Secret(protected) then
        if count == 1 then return protected, "amount protected", rowID end
        return nil, "multiple rank rows protected"
    end
    return sum, "readable " .. sum, count == 1 and rowID or nil
end
local function Current(api, kind)
    local amount, status, id = ReadSpells(Try(api.GetCurrentCombatSessionSource, kind, "player"))
    if (Number(amount) and amount > 0) or Secret(amount) or not playerGUID then return amount, status, id end
    local v, state, row = ReadSpells(Try(api.GetCombatSessionSourceFromType, CURRENT, kind, playerGUID))
    if (Number(v) and (v > 0 or not Number(amount))) or Secret(v) then return v, state, row end
    if currentID then
        local byID, byIDState, byIDRow = ReadSpells(Try(api.GetCombatSessionSourceFromID, currentID, kind, playerGUID))
        if (Number(byID) and (byID > 0 or not Number(amount))) or Secret(byID) then
            return byID, byIDState, byIDRow
        end
        if status == "no source" then status = byIDState end
    end
    if status == "no source" then status = state end
    return amount, status, id
end
local function Sample()
    local api = C_DamageMeter
    if not api then return end
    if not playerGUID then S.CacheManaMeterPlayer() end
    local absorbs, healing = Types()
    local ac, acState, acID = Current(api, absorbs)
    local hc, hcState, hcID = Current(api, healing)
    local ao, aoState, aoID, ho, hoState, hoID
    if playerGUID then
        ao, aoState, aoID = ReadSpells(Try(api.GetCombatSessionSourceFromType, OVERALL, absorbs, playerGUID))
        ho, hoState, hoID = ReadSpells(Try(api.GetCombatSessionSourceFromType, OVERALL, healing, playerGUID))
    else
        aoState, hoState = "player source unavailable", "player source unavailable"
    end
    return {ac, ao, hc, ho}, {acState, aoState, hcState, hoState}, {acID, aoID, hcID, hoID}
end
local function Stream(amount, status, row, absentBaseline)
    local base = nil
    if Number(amount) then base = amount
    elseif status == "Mana Shield row absent" or (absentBaseline and status == "no source") then base = 0 end
    return {base = base, row = row, carry = 0, delta = 0}
end
function S.StartManaMeter(id, cap, knownFresh)
    local values, states, rows = Sample()
    local combat = Try(InCombatLockdown)
    local freshOutOfCombat = knownFresh and not Secret(combat) and combat ~= true
    local streams = {}
    for i = 1, 4 do
        streams[i] = Stream(values and values[i], states and states[i], rows and rows[i],
            freshOutOfCombat and i % 2 == 1)
    end
    tracking = {id=id, cap=cap, streams=streams, currentID=currentID}
    lastRead = "waiting for absorb updates"
end
function S.SetManaMeterCapacity(id, amount)
    if tracking and tracking.id == id and Number(amount) and amount > tracking.cap then
        tracking.cap = amount
        tracking.updated = nil
    end
end
function S.StopManaMeter()
    tracking = nil
    lastRead = "idle"
end
function S.ResetManaMeterSession()
    currentID = nil
    if not tracking then return end
    for _, stream in ipairs(tracking.streams) do
        stream.carry, stream.base, stream.row = stream.delta, 0, nil
    end
    tracking.currentID, tracking.updated = nil, nil
end
local function Update(stream, amount, row, newSegment)
    if newSegment then
        stream.carry, stream.base, stream.row = stream.delta, 0, nil
    end
    if Number(amount) then
        if stream.base == nil then stream.base, stream.row = amount, row end
        if amount >= stream.base then
            stream.delta = math.max(stream.delta, stream.carry + amount - stream.base)
        end
    end
end
local function NativeRemaining(stream, amount, row, cap)
    if Secret(amount) and stream.base and (stream.base == 0 or stream.row == row)
        and cap > stream.carry then
        return S.NativeManaRemainder(amount, stream.base + cap - stream.carry)
    end
end
function S.ReadManaMeter(id)
    local s = tracking
    if not s or s.id ~= id then return end
    local now = Try(GetTime)
    if Number(now) and s.updated and now - s.updated < .12 then
        return s.remaining, s.protected, lastRead
    end
    s.updated = Number(now) and now or nil
    local values, states, rows = Sample()
    local newSegment = currentID and s.currentID ~= currentID
    for i, stream in ipairs(s.streams) do
        Update(stream, values and values[i], rows and rows[i], newSegment and i % 2 == 1)
    end
    s.currentID = currentID
    local absorb = math.max(s.streams[1].delta, s.streams[2].delta)
    local healing = math.max(s.streams[3].delta, s.streams[4].delta)
    -- Both categories may reflect the same events. Only use healing as
    -- a fallback; never add it to the confirmed Absorbs stream.
    local priorDelta = s.delta or 0
    local delta = math.max(priorDelta, absorb > 0 and absorb or healing)
    s.delta = delta
    s.remaining = delta > 0 and math.max(0, s.cap - delta) or nil
    s.protected = nil
    -- A stale public zero or an older public delta cannot mask a live
    -- protected amount. Use native subtraction on an identifiable row only.
    if values and delta == priorDelta then
        for i, stream in ipairs(s.streams) do
            if delta == 0 or stream.delta >= delta then
                local value = NativeRemaining(stream, values[i], rows[i], s.cap)
                if Secret(value) then s.protected = value; break end
            end
        end
    end
    if states then
        local details = {}
        for i, name in ipairs(names) do details[i] = name .. ": " .. states[i] end
        lastRead = "absorbed " .. delta .. " | " .. table.concat(details, "; ")
    else
        lastRead = "damage meter API unavailable"
    end
    return s.remaining, s.protected, lastRead
end
function S.ManaMeterStatus()
    local cvars = C_CVar
    local enabled = Try(cvars and cvars.GetCVarBool, "damageMeterEnabled")
    local status = not Secret(enabled) and (enabled == true and "on" or enabled == false and "off") or nil
    return lastRead .. (status and (" | Blizzard meter setting: " .. status) or "")
end
