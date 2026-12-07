local _, _AMX = ...; local TCS = _AMX and _AMX.Module and _AMX.Module("TargetCombatStats") or _AMX

-- Only ordinary, readable values enter the model. Opaque client values are
-- never compared, indexed, formatted, or used in arithmetic.
function TCS.IsPublic(value)
    return not (issecretvalue and issecretvalue(value))
end

function TCS.Read(fn, ...)
    if type(fn) ~= "function" then return nil, false end
    local ok, value = pcall(fn, ...)
    if not ok or not TCS.IsPublic(value) then return nil, false end
    return value, true
end

local function Number(value)
    return TCS.IsPublic(value) and type(value) == "number"
        and value == value and value > -math.huge and value < math.huge
end
TCS.IsNumber = Number

TCS.Schools = {
    {id = "holy", mask = 2, name = "Holy", icon = "Spell_Holy_HolyBolt"},
    {id = "fire", mask = 4, name = "Fire", icon = "Spell_Fire_FireBolt02"},
    {id = "nature", mask = 8, name = "Nature", icon = "Spell_Nature_Lightning"},
    {id = "frost", mask = 16, name = "Frost", icon = "Spell_Frost_FrostBolt02"},
    {id = "shadow", mask = 32, name = "Shadow", icon = "Spell_Shadow_ShadowBolt"},
    {id = "arcane", mask = 64, name = "Arcane", icon = "Spell_Arcane_Arcane01"},
}
local schoolByMask = {}
for _, school in ipairs(TCS.Schools) do schoolByMask[school.mask] = school end

function TCS.SchoolName(mask)
    if mask == 1 then return "Physical" end
    if schoolByMask[mask] then return schoolByMask[mask].name end
    if mask and mask > 0 then return "Mixed school" end
    return "School unknown"
end

local failures = {
    MISS = true, RESIST = true, DODGE = true, PARRY = true,
    EVADE = true, IMMUNE = true, DEFLECT = true, REFLECT = true,
}

-- UNIT_COMBAT describes the victim, not the attacker or the spell.
function TCS.Normalize(event, flags, amount, school)
    if not TCS.IsPublic(event) or type(event) ~= "string" then
        return nil, "restricted"
    end
    local flagReadable = TCS.IsPublic(flags) and type(flags) == "string"
    local failure = failures[event] or false
    local landed = event == "WOUND" or event == "BLOCK" or event == "ABSORB"
    if not landed and not failure then return nil, "irrelevant" end

    if event == "WOUND" then
        if not Number(amount) or amount < 0 then return nil, "restricted" end
        if amount == 0 and flagReadable and failures[flags] then
            failure, landed = true, false
        elseif amount == 0 and not flagReadable then
            -- A zero wound with unreadable flags could be a resist or absorb.
            failure, landed = false, false
        end
    else
        amount = 0
    end

    local validSchool = Number(school) and school >= 1 and school <= 127
        and school == math.floor(school)
    if not validSchool then school = 0 end
    local bucket
    if school == 1 then bucket = "physical"
    elseif school > 1 then bucket = "magic" end
    return {
        amount = landed and amount or 0,
        landed = landed, failed = failure,
        criticalKnown = flagReadable,
        critical = flagReadable and flags == "CRITICAL",
        resisted = event == "RESIST" or (event == "WOUND" and amount == 0 and flagReadable and flags == "RESIST"),
        bucket = bucket, school = school,
        schoolID = schoolByMask[school] and schoolByMask[school].id,
        limited = not flagReadable or not validSchool,
    }
end

local Model = {}
Model.__index = Model
TCS.Model = Model
TCS.FinalEventWindow = 0.75

-- Keep a separate estimate; never do arithmetic on restricted health. Some
-- clients hide current health even before a pull. In that case the first
-- readable maximum seeds an assumed-full pool, explained in settings.
local Health = {}
Health.__index = Health
TCS.Health = Health

function Health.New()
    return setmetatable({valid = false, estimated = false, seedAllowed = true}, Health)
end

function Health:Invalidate()
    self.value, self.valid, self.estimated = nil, false, false
    self.assumedFull, self.seedAllowed = false, false
end

function Health:Begin(unit)
    -- A new coverage segment may start an explicitly assumed-full estimate.
    -- Ordinary polling must not silently repair a missed/opaque damage event.
    if not self.valid then self.seedAllowed = true end
    self:Refresh(unit)
end

function Health:Refresh(unit)
    local exists, existsReadable = TCS.Read(UnitExists, unit)
    if existsReadable and exists == false then return false end
    local current = TCS.Read(UnitHealth, unit)
    local maximum = TCS.Read(UnitHealthMax, unit)
    local readableCurrent = Number(current) and current >= 0
    if Number(maximum) and maximum > 0 then
        if self.valid and self.maximum and self.maximum ~= maximum and not readableCurrent then self:Invalidate() end
        self.maximum = maximum
    end
    if readableCurrent then
        self.value = current
        if self.maximum and current > self.maximum then self.maximum = nil end
        self.valid, self.estimated, self.assumedFull, self.seedAllowed = true, false, false, true
        return true
    end
    if not self.valid and self.seedAllowed and self.maximum then
        self.value, self.valid, self.estimated, self.assumedFull = self.maximum, true, true, true
    end
    if self.valid then self.estimated = true end
    return false
end

function Health:Event(unit, event, amount)
    -- Predicted native health already includes the event when it is readable.
    -- Do not subtract that damage or add that healing a second time.
    if self:Refresh(unit) then return end
    if not TCS.IsPublic(event) or type(event) ~= "string" then self:Invalidate(); return end
    if event ~= "WOUND" and event ~= "HEAL" then return end
    if not Number(amount) or amount < 0 then self:Invalidate(); return end
    if not self.valid or amount == 0 then return end
    if event == "WOUND" then
        self.value = math.max(0, self.value - amount)
    elseif self.maximum then
        self.value = math.min(self.maximum, self.value + amount)
    else
        -- Without a maximum, an overheal cannot be clamped safely.
        self:Invalidate()
    end
end

function Health:Get()
    if self.valid then return self.value end
end

function TCS.Predict(playerHealth, targetHealth, outgoingDPS, incomingDPS)
    if not Number(playerHealth) or not Number(targetHealth) or playerHealth < 0 or targetHealth < 0 then return nil end
    if playerHealth == 0 and targetHealth == 0 then return "EVEN", 0, 0 end
    if targetHealth == 0 then return "YOU", 0, math.huge end
    if playerHealth == 0 then return "TARGET", math.huge, 0 end
    if not Number(outgoingDPS) or not Number(incomingDPS) or outgoingDPS < 0 or incomingDPS < 0 then return nil end
    if outgoingDPS == 0 and incomingDPS == 0 then return nil end
    local targetSeconds = outgoingDPS > 0 and targetHealth / outgoingDPS or math.huge
    local playerSeconds = incomingDPS > 0 and playerHealth / incomingDPS or math.huge
    if targetSeconds == playerSeconds or math.abs(targetSeconds - playerSeconds) < 0.01 then return "EVEN", targetSeconds, playerSeconds end
    return targetSeconds < playerSeconds and "YOU" or "TARGET", targetSeconds, playerSeconds
end

function TCS.PredictDPS(outgoingDPS, incomingDPS)
    if not Number(outgoingDPS) or not Number(incomingDPS) or outgoingDPS < 0 or incomingDPS < 0 then return nil end
    if outgoingDPS == 0 and incomingDPS == 0 then return nil end
    if outgoingDPS == incomingDPS then return "EVEN" end
    return outgoingDPS > incomingDPS and "YOU" or "TARGET"
end

local function Rates()
    return {attempts = 0, landed = 0, critSamples = 0, critical = 0}
end

local function KeepLargest(record, direction, peak)
    local key = direction == "out" and "maxOut" or "maxIn"
    local priorKey = direction == "out" and "previousMaxOut" or "previousMaxIn"
    local largest, prior = record[key], record[priorKey]
    if not largest or peak.amount > largest.amount then
        record[priorKey], record[key] = largest, peak
    elseif not prior or peak.amount > prior.amount then
        -- An opening Ambush can remain the record all fight. The other value
        -- must still capture the largest remaining event, including equal hits.
        record[priorKey] = peak
    end
end

function TCS.NewStats()
    local stats = {physical = Rates(), magic = Rates(), schools = {},
        outTotal = 0, inTotal = 0, outHits = 0, inHits = 0, skipped = 0}
    for _, school in ipairs(TCS.Schools) do
        stats.schools[school.id] = {samples = 0, resisted = 0}
    end
    return stats
end

function Model.New(history)
    return setmetatable({records = {}, serial = 0, sequence = 0, selected = nil,
        revision = 0, history = history}, Model)
end

function Model:Get(guid, name)
    if not TCS.IsPublic(guid) or type(guid) ~= "string" or guid == "" then guid = nil end
    if not TCS.IsPublic(name) or type(name) ~= "string" or name == "" then name = "Unknown target" end
    local record = guid and self.records[guid]
    self.serial = self.serial + 1
    if not record then
        local key = guid or ("anonymous:" .. self.serial)
        record = {
            key = key, guid = guid, name = name, limitedIdentity = not guid,
            physical = Rates(), magic = Rates(), schools = {},
            health = Health.New(),
            outTotal = 0, inTotal = 0, duration = 0, incomingDuration = 0,
            outHits = 0, inHits = 0,
            fightElapsed = 0, active = false, paused = false,
            approximateTime = false, gaps = false, skipped = 0,
        }
        for _, school in ipairs(TCS.Schools) do
            record.schools[school.id] = {samples = 0, resisted = 0}
        end
        self.records[key] = record
    else
        if name ~= "Unknown target" then record.name = name end
    end
    record.touched = self.serial
    self.revision = self.revision + 1
    self:Trim()
    return record
end

function Model:Trim()
    local count = 0
    for _ in pairs(self.records) do count = count + 1 end
    while count > 200 do
        local oldest
        for _, record in pairs(self.records) do
            if record ~= self.selected and not record.active and (not record.bound or record.bound == 0)
                and (not oldest or record.touched < oldest.touched) then oldest = record end
        end
        if not oldest then break end
        self.records[oldest.key] = nil
        count = count - 1
    end
end

local function CloseIncoming(record, now)
    if record.incomingStart then
        record.incomingDuration = record.incomingDuration + math.max(0, now - record.incomingStart)
        record.incomingStart = nil
    end
end

function Model:Select(record, now)
    if self.selected == record then return end
    if self.selected then
        CloseIncoming(self.selected, now)
        if self.history then self.history:Deselect(self.selected, now) end
    end
    self.selected = record
    if record and record.clockStart then record.incomingStart = now end
    if record and self.history then self.history:Select(record, now) end
    self.revision = self.revision + 1
end

function Model:Start(record, now, approximate)
    if not record.active then
        record.endedAt, record.endedReason = nil, nil
        record.active, record.fightElapsed, record.approximateTime = true, 0, approximate or false
        if self.history then self.history:Begin(record) end
    elseif approximate then
        record.approximateTime = true
    end
    if not record.clockStart then
        record.clockStart, record.paused = now, false
        if self.selected == record then record.incomingStart = now end
        if self.history then self.history:Resume(record, now, self.selected == record) end
        self.revision = self.revision + 1
    end
end

function Model:Pause(record, now, gap)
    if record.clockStart then
        local elapsed = math.max(0, now - record.clockStart)
        record.duration = record.duration + elapsed
        record.fightElapsed = record.fightElapsed + elapsed
        record.clockStart = nil
        CloseIncoming(record, now)
        record.paused = true
        if gap ~= false then record.gaps = true; record.health:Invalidate() end
        if self.history then self.history:Pause(record, now, gap) end
        self.revision = self.revision + 1
    end
end

function Model:Stop(record, now, reason)
    if record.active or record.cacheFight then record.endedAt, record.endedReason = now, reason or "lost-aggro" end
    self:Pause(record, now, false)
    if self.history then self.history:Finish(record, reason or "lost-aggro", now) end
    -- Stopping a tracked fight is not itself a coverage gap.
    record.paused = false
    record.active, record.fightElapsed = false, 0
    self.revision = self.revision + 1
end

-- A newly public GUID can reconnect a temporary observation to its history.
-- This is called only while the binding still refers to the same unit.
function Model:Identify(record, guid, now)
    if not TCS.IsPublic(guid) or type(guid) ~= "string" or guid == "" then return record end
    if record.guid == guid then return record end
    if record.guid then return self:Get(guid, record.name) end
    local previous = self.records[guid]
    if not previous then
        self.records[record.key] = nil
        record.key, record.guid, record.limitedIdentity = guid, guid, false
        self.records[guid] = record
        self.revision = self.revision + 1
        return record
    end
    return self:Merge(record, previous, now)
end

-- Also used when a newly attached plate proves that two still-live unit
-- aliases refer to the same target. No displayed-name matching is involved.
function TCS.MergeStats(record, previous)
    for _, bucket in ipairs({"physical", "magic"}) do
        for key, value in pairs(record[bucket]) do previous[bucket][key] = previous[bucket][key] + value end
    end
    for id, values in pairs(record.schools) do
        previous.schools[id].samples = previous.schools[id].samples + values.samples
        previous.schools[id].resisted = previous.schools[id].resisted + values.resisted
    end
    for _, key in ipairs({"outTotal", "inTotal", "outHits", "inHits", "skipped"}) do
        previous[key] = previous[key] + record[key]
    end
    for _, direction in ipairs({"out", "in"}) do
        local peakKey = direction == "out" and "maxOut" or "maxIn"
        local priorKey = direction == "out" and "previousMaxOut" or "previousMaxIn"
        local candidates = {}
        for _, owner in ipairs({previous, record}) do
            for _, key in ipairs({peakKey, priorKey}) do
                if owner[key] then candidates[#candidates + 1] = owner[key] end
            end
        end
        table.sort(candidates, function(a, b) return a.sequence < b.sequence end)
        previous[peakKey], previous[priorKey] = nil, nil
        for _, peak in ipairs(candidates) do KeepLargest(previous, direction, peak) end
    end
end

function Model:Merge(record, previous, now, preferPreviousHealth)
    if record == previous then return previous end
    local active, paused = record.active, record.paused
    self:Pause(record, now, false)
    TCS.MergeStats(record, previous)
    previous.duration = previous.duration + record.duration
    previous.incomingDuration = previous.incomingDuration + record.incomingDuration
    previous.gaps = previous.gaps or record.gaps
    if record.health.valid and not (preferPreviousHealth and previous.health.valid) then previous.health = record.health
    elseif not previous.bound or previous.bound == 0 then previous.health:Invalidate() end
    previous.hadPlate = previous.hadPlate or record.hadPlate
    previous.approximateTime = previous.approximateTime or record.approximateTime
    previous.lastCombatEvent = math.max(previous.lastCombatEvent or -math.huge, record.lastCombatEvent or -math.huge)
    previous.bound = (previous.bound or 0) + (record.bound or 0)
    previous.name = record.name
    previous.pendingStop = previous.pendingStop or record.pendingStop
    record.pendingStop = nil
    previous.mobName = record.mobName or previous.mobName
    previous.level = record.level or previous.level
    if record.isPlayer ~= nil then previous.isPlayer = record.isPlayer end
    if not previous.active and (record.endedAt or -math.huge) > (previous.endedAt or -math.huge) then
        previous.endedAt, previous.endedReason = record.endedAt, record.endedReason
    end
    previous.touched = math.max(previous.touched, record.touched)
    if active and not previous.active then
        previous.active, previous.fightElapsed, previous.paused = true, record.fightElapsed, paused
        if not paused then previous.clockStart = now end
    end
    if self.selected == record then
        self.selected = previous
        if previous.clockStart then previous.incomingStart = now end
    end
    if self.history then self.history:Merge(record, previous, now, self.selected == previous) end
    self.records[record.key] = nil
    self.revision = self.revision + 1
    return previous
end

function Model:Time(record, now)
    if not record.active then return 0 end
    return record.fightElapsed + (record.clockStart and math.max(0, now - record.clockStart) or 0)
end

function Model:DPS(record, direction, now)
    local duration, amount
    if direction == "out" then
        duration = record.duration + (record.clockStart and math.max(0, now - record.clockStart) or 0)
        amount = record.outTotal
    else
        duration = record.incomingDuration + (record.incomingStart and math.max(0, now - record.incomingStart) or 0)
        amount = record.inTotal
    end
    if duration < 0.05 then return nil end
    return amount / duration
end

function Model:Prediction(record, now, playerHealth, allowFallback)
    if not record then return nil, nil, nil, "waiting", "Select an enemy." end
    local outgoing, incoming = self:DPS(record, "out", now), self:DPS(record, "in", now)
    if outgoing == nil and record.outTotal == 0 then outgoing = 0 end
    if incoming == nil and record.inTotal == 0 then incoming = 0 end
    local ownHP = playerHealth and playerHealth:Get()
    local targetHP = record.health:Get()
    if Number(ownHP) and ownHP >= 0 and Number(targetHP) and targetHP >= 0 then
        local winner, targetSeconds, playerSeconds = TCS.Predict(ownHP, targetHP, outgoing, incoming)
        return winner, targetSeconds, playerSeconds, "health", not winner and "Waiting for usable observed DPS." or nil
    end
    if allowFallback then
        local winner = TCS.PredictDPS(outgoing, incoming)
        return winner, nil, nil, "dps", not winner and "Waiting for usable observed DPS." or nil
    end
    return nil, nil, nil, "waiting", "Health unavailable and DPS fallback is disabled. Enable it in settings to use an equal-health DPS comparison."
end

function TCS.RecordSample(record, direction, sample, sequence)
    if sample.limited then record.skipped = record.skipped + 1 end
    if direction == "out" then
        record.outTotal = record.outTotal + sample.amount
        if sample.landed then record.outHits = record.outHits + 1 end
        if sample.bucket then
            local rates = record[sample.bucket]
            if sample.landed or sample.failed then rates.attempts = rates.attempts + 1 end
            if sample.landed then
                rates.landed = rates.landed + 1
                if sample.criticalKnown then
                    rates.critSamples = rates.critSamples + 1
                    if sample.critical then rates.critical = rates.critical + 1 end
                end
            end
        end
        if sample.schoolID then
            local resistance = record.schools[sample.schoolID]
            if sample.landed or sample.resisted then
                resistance.samples = resistance.samples + 1
                if sample.resisted then resistance.resisted = resistance.resisted + 1 end
            end
        end
    else
        record.inTotal = record.inTotal + sample.amount
        if sample.landed then record.inHits = record.inHits + 1 end
    end
    if sample.amount > 0 then
        KeepLargest(record, direction, {amount = sample.amount, school = sample.school,
            critical = sample.critical, sequence = sequence})
    end
end

function Model:Observe(record, direction, sample, closing)
    self.sequence = self.sequence + 1
    TCS.RecordSample(record, direction, sample, self.sequence)
    if self.history then self.history:Observe(record, direction, sample, self.sequence, closing) end
    self.revision = self.revision + 1
end

function Model:Reset(record, now)
    if not record then return end
    record.endedAt, record.endedReason, record.completedFight = nil, nil, nil
    record.pendingStop = nil
    record.physical, record.magic = Rates(), Rates()
    record.outTotal, record.inTotal, record.duration, record.incomingDuration = 0, 0, 0, 0
    record.outHits, record.inHits = 0, 0
    record.maxOut, record.maxIn, record.fightElapsed = nil, nil, 0
    record.previousMaxOut, record.previousMaxIn = nil, nil
    record.skipped, record.gaps = 0, false
    for _, resistance in pairs(record.schools) do resistance.samples, resistance.resisted = 0, 0 end
    if record.clockStart then record.clockStart = now end
    if record.incomingStart then record.incomingStart = now end
    if self.history then self.history:ResetFight(record, now, self.selected == record) end
    self.revision = self.revision + 1
end

function Model:Rate(record, bucket, critical)
    local rates = record[bucket]
    local total = critical and rates.critSamples or rates.attempts
    local success = critical and rates.critical or rates.landed
    if total == 0 then return 100, 0 end
    return 100 * success / total, total
end
