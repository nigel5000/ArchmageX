local _, _AMX = ...; local TCS = _AMX and _AMX.Module and _AMX.Module("TargetCombatStats") or _AMX
local History = {}
History.__index = History
TCS.History = History

local scalarFields = {
    "fights", "outTotal", "inTotal", "outHits", "inHits", "duration", "incomingDuration",
    "skipped", "partialFights", "disengagedFights", "winnerYOU", "winnerTARGET", "winnerNeither",
    "peakOutTotal", "peakOutSamples", "priorOutTotal", "priorOutSamples",
    "peakInTotal", "peakInSamples", "priorInTotal", "priorInSamples",
    "highestOut", "secondOut", "highestIn", "secondIn",
}

local function Nonnegative(value)
    return TCS.IsNumber(value) and value >= 0 and value or 0
end

local function KeepAmount(records, suffix, amount)
    if not amount or amount <= 0 then return end
    local highest, second = "highest" .. suffix, "second" .. suffix
    if amount > (records[highest] or 0) then
        records[second], records[highest] = records[highest] or 0, amount
    elseif amount > (records[second] or 0) then
        records[second] = amount
    end
end

local function MergeAmounts(destination, source)
    for _, suffix in ipairs({"Out", "In"}) do
        KeepAmount(destination, suffix, source["highest" .. suffix])
        KeepAmount(destination, suffix, source["second" .. suffix])
    end
end

local function CopyAmounts(source)
    local copy = {}
    MergeAmounts(copy, source)
    return copy
end

local function FightAmounts(fight)
    local records = {}
    for _, suffix in ipairs({"Out", "In"}) do
        local highest, second = fight["max" .. suffix], fight["previousMax" .. suffix]
        records["highest" .. suffix] = highest and highest.amount or 0
        records["second" .. suffix] = second and second.amount or 0
    end
    return records
end

local function Identity(record)
    if not record or record.isPlayer == true then return end
    local name, level = record.mobName, record.level
    if TCS.IsPublic(name) and type(name) == "string" and name ~= ""
        and TCS.IsNumber(level) and level >= 1 and level == math.floor(level) then
        return name, level
    end
end

local function Entry(name, level)
    local entry = TCS.NewStats()
    entry.name, entry.level = name, level
    for _, key in ipairs(scalarFields) do entry[key] = 0 end
    return entry
end

local function CleanMobs(mobs)
    local count = 0
    -- Validate once on load. Updates and lookups do not scan the database.
    for name, levels in pairs(mobs) do
        if type(name) ~= "string" or name == "" or type(levels) ~= "table" then
            mobs[name] = nil
        else
            for level, saved in pairs(levels) do
                if not TCS.IsNumber(level) or level < 1 or level ~= math.floor(level)
                    or type(saved) ~= "table" or Nonnegative(saved.fights) < 1 then
                    levels[level] = nil
                else
                    local clean = Entry(name, level)
                    for _, key in ipairs(scalarFields) do clean[key] = Nonnegative(saved[key]) end
                    -- Old peak averages cannot reconstruct individual hits.
                    -- New record amounts start at zero and keep no event IDs.
                    for _, suffix in ipairs({"Out", "In"}) do
                        local first, second = clean["highest" .. suffix], clean["second" .. suffix]
                        clean["highest" .. suffix], clean["second" .. suffix] = math.max(first, second), math.min(first, second)
                    end
                    for _, bucket in ipairs({"physical", "magic"}) do
                        local rates = type(saved[bucket]) == "table" and saved[bucket] or {}
                        for key in pairs(clean[bucket]) do clean[bucket][key] = Nonnegative(rates[key]) end
                        clean[bucket].landed = math.min(clean[bucket].landed, clean[bucket].attempts)
                        clean[bucket].critical = math.min(clean[bucket].critical, clean[bucket].critSamples)
                    end
                    for _, school in ipairs(TCS.Schools) do
                        local old = type(saved.schools) == "table" and saved.schools[school.id]
                        if type(old) == "table" then
                            clean.schools[school.id].samples = Nonnegative(old.samples)
                            clean.schools[school.id].resisted = math.min(Nonnegative(old.resisted), Nonnegative(old.samples))
                        end
                    end
                    levels[level], count = clean, count + 1
                end
            end
            if not next(levels) then mobs[name] = nil end
        end
    end
    return count
end

function History.New(db, isolated)
    if type(db) ~= "table" then db = {} end
    if type(db.mobs) ~= "table" then db.mobs = {} end
    if type(db.isolatedMobs) ~= "table" then db.isolatedMobs = {} end
    db.version = 3
    local observedCount, isolatedCount = CleanMobs(db.mobs), CleanMobs(db.isolatedMobs)
    return setmetatable({db = db, isolated = isolated and true or false,
        mobs = isolated and db.isolatedMobs or db.mobs,
        count = isolated and isolatedCount or observedCount, revision = 0,
        recordStates = setmetatable({}, {__mode = "k"})}, History)
end

local function RebuildRecords(state, entry)
    -- Only fights still reachable by late-event handling need an undo record.
    -- Once their weak reference disappears, fold their numeric peaks into the
    -- baseline. No per-fight ledger or native/event references are persisted.
    for i = #state.pending, 1, -1 do
        local contribution = state.pending[i]
        local completed = contribution.reference[1]
        if not completed then
            MergeAmounts(state.baseline, contribution.amounts)
            table.remove(state.pending, i)
        elseif completed.retracted then
            table.remove(state.pending, i)
        end
    end
    local records = CopyAmounts(state.baseline)
    for _, contribution in ipairs(state.pending) do MergeAmounts(records, contribution.amounts) end
    for _, suffix in ipairs({"Out", "In"}) do
        entry["highest" .. suffix], entry["second" .. suffix] = records["highest" .. suffix] or 0, records["second" .. suffix] or 0
    end
end

function History:SaveRecords(entry, completed)
    if not completed.stats.isolated then
        MergeAmounts(entry, FightAmounts(completed.stats))
        return
    end
    local state = self.recordStates[entry]
    if not state then
        state = {baseline = CopyAmounts(entry), pending = {}}
        self.recordStates[entry] = state
    end
    local contribution
    for _, pending in ipairs(state.pending) do
        if pending.reference[1] == completed then contribution = pending; break end
    end
    if not contribution then
        contribution = {reference = setmetatable({completed}, {__mode = "v"})}
        state.pending[#state.pending + 1] = contribution
    end
    -- Replace this fight's top two after late hits rather than inserting its
    -- previous peak again and mistakenly turning one event into two equal hits.
    contribution.amounts = FightAmounts(completed.stats)
    RebuildRecords(state, entry)
end

function History:SetIsolation(enabled)
    self.isolated = enabled and true or false
    self.mobs = self.isolated and self.db.isolatedMobs or self.db.mobs
    local count = 0
    for _, levels in pairs(self.mobs) do for _ in pairs(levels) do count = count + 1 end end
    self.count, self.revision = count, self.revision + 1
end

function History:GuardIsolation(record)
    local fight = record.cacheFight
    if self.isolated and fight then
        local safe, reason = TCS.CanSaveIsolatedFight()
        if not safe then fight.skip, fight.isolationReason = true, reason end
    end
end

function History:RejectIsolated(record, closing)
    if not self.isolated then return end
    local fight = record.cacheFight or closing and record.completedFight and record.completedFight.stats
    -- An incomplete filtered sample is not a fair hit-rate or DPS history.
    -- Completed samples are not amended by rejected late events.
    if fight then fight.skip, fight.isolationReason = true, "unmatched or ambiguous damage" end
    if closing then self:RetractIsolated(record) end
end

function History:RetractIsolated(record)
    local completed = record.completedFight
    if not completed or completed.retracted or not completed.stats.isolated then return end
    local fight, entry = completed.stats, completed.entry
    local levels = self.mobs[fight.mobName]
    if not levels or levels[fight.level] ~= entry then return end
    -- A rejected late event proves that this already-saved filtered sample
    -- was incomplete. Remove that fight's contribution, not other fights.
    for _, bucket in ipairs({"physical", "magic"}) do
        for key, value in pairs(fight[bucket]) do entry[bucket][key] = math.max(0, entry[bucket][key] - value) end
    end
    for id, values in pairs(fight.schools) do
        for key, value in pairs(values) do entry.schools[id][key] = math.max(0, entry.schools[id][key] - value) end
    end
    for _, key in ipairs({"outTotal", "inTotal", "outHits", "inHits", "skipped"}) do
        entry[key] = math.max(0, entry[key] - fight[key])
    end
    entry.duration = math.max(0, entry.duration - completed.outDuration)
    entry.incomingDuration = math.max(0, entry.incomingDuration - completed.inDuration)
    entry.fights, entry[completed.vote] = entry.fights - 1, math.max(0, entry[completed.vote] - 1)
    if completed.partial then entry.partialFights = math.max(0, entry.partialFights - 1) end
    if completed.reason == "lost-aggro" then entry.disengagedFights = math.max(0, entry.disengagedFights - 1) end
    for _, suffix in ipairs({"Out", "In"}) do
        for _, item in ipairs({{"peak", "max"}, {"prior", "previousMax"}}) do
            local peak = fight[item[2] .. suffix]
            if peak then
                local prefix = item[1] .. suffix
                entry[prefix .. "Total"] = math.max(0, entry[prefix .. "Total"] - peak.amount)
                entry[prefix .. "Samples"] = math.max(0, entry[prefix .. "Samples"] - 1)
            end
        end
    end
    completed.retracted = true
    local state = self.recordStates[entry]
    if state then RebuildRecords(state, entry) end
    if entry.fights == 0 then
        levels[fight.level] = nil
        if not next(levels) then self.mobs[fight.mobName] = nil end
        self.count = self.count - 1
        self.recordStates[entry] = nil
    end
    self.revision = self.revision + 1
end

function History:Get(record)
    local name, level = Identity(record)
    local levels = name and self.mobs[name]
    return levels and levels[level]
end

function History:Identify(record)
    self:GuardIsolation(record)
    local fight = record.cacheFight
    if not fight then return end
    if record.isPlayer == true then fight.skip = true end
    if not fight.mobName then fight.mobName, fight.level = Identity(record) end
end

function History:Begin(record)
    record.completedFight = nil
    local fight = TCS.NewStats()
    fight.outIntervals, fight.inIntervals = {}, {}
    fight.events, fight.selectedSeen = 0, false
    fight.isolated = self.isolated
    record.cacheFight = fight
    self:Identify(record)
end

local function Close(fight, prefix, now)
    local key = prefix .. "Start"
    local start = fight[key]
    if start then
        local intervals = fight[prefix .. "Intervals"]
        if now > start then intervals[#intervals + 1] = {start, now} end
        fight[key] = nil
    end
end

function History:Resume(record, now, selected)
    local fight = record.cacheFight
    if not fight then return end
    self:Identify(record)
    fight.outStart = fight.outStart or now
    if selected then
        fight.inStart = fight.inStart or now
        fight.selectedSeen = true
    end
end

function History:Select(record, now)
    local fight = record.cacheFight
    if not fight then return end
    fight.selectedSeen = true
    if fight.outStart then fight.inStart = fight.inStart or now end
end

function History:Deselect(record, now)
    if record.cacheFight then Close(record.cacheFight, "in", now) end
end

function History:Pause(record, now, gap)
    local fight = record.cacheFight
    if not fight then return end
    Close(fight, "out", now)
    Close(fight, "in", now)
    if gap ~= false then
        fight.partial = true
        if self.isolated then fight.skip, fight.isolationReason = true, "coverage gap" end
    end
end

local function SavedEntry(self, completed)
    if not completed then return end
    local fight = completed.stats
    if completed.retracted or fight.isolated and (fight.skip or not TCS.CanSaveIsolatedFight()) then return end
    local levels = self.mobs[fight.mobName]
    if levels and levels[fight.level] == completed.entry then return completed.entry end
end

function History:Observe(record, direction, sample, sequence, closing)
    local fight = record.cacheFight
    local completed = closing and record.completedFight
    local entry = completed and SavedEntry(self, completed)
    if not fight and entry then fight = completed.stats end
    if not fight then return end
    self:Identify(record)
    local suffix = direction == "out" and "Out" or "In"
    local oldPeak, oldPrior = fight["max" .. suffix], fight["previousMax" .. suffix]
    TCS.RecordSample(fight, direction, sample, sequence)
    fight.events = fight.events + 1
    if entry then
        -- The fight count and clocks are already committed. Amend its final
        -- events in place, including changes to its two peak contributions.
        TCS.RecordSample(entry, direction, sample, sequence)
        for _, item in ipairs({{"peak", "max", oldPeak}, {"prior", "previousMax", oldPrior}}) do
            local peak = fight[item[2] .. suffix]
            if peak then
                local prefix, old = item[1] .. suffix, item[3]
                entry[prefix .. "Total"] = entry[prefix .. "Total"] + peak.amount - (old and old.amount or 0)
                if not old then entry[prefix .. "Samples"] = entry[prefix .. "Samples"] + 1 end
            end
        end
        entry.maxOut, entry.previousMaxOut, entry.maxIn, entry.previousMaxIn = nil, nil, nil, nil
        if fight.isolated then self:SaveRecords(entry, completed)
        else KeepAmount(entry, suffix, sample.amount) end
        self.revision = self.revision + 1
    end
end

local function Vote(winner)
    return winner == "YOU" and "winnerYOU" or winner == "TARGET" and "winnerTARGET" or "winnerNeither"
end

function History:Prediction(record, winner, now, closing)
    local fight = record.cacheFight
    local completed = closing and record.completedFight
    local entry = completed and SavedEntry(self, completed)
    if not fight and entry then fight = completed.stats end
    if fight and (winner == "YOU" or winner == "TARGET" or winner == "EVEN") then
        fight.lastWinner, fight.lastPredictionAt = winner, now
        if entry then
            local resolved = completed.reason == "target-dead" or completed.reason == "player-dead" or completed.reason == "both-dead"
            local vote = Vote(resolved and winner or nil)
            if completed.vote ~= vote then
                entry[completed.vote], entry[vote] = entry[completed.vote] - 1, entry[vote] + 1
                completed.vote = vote
                self.revision = self.revision + 1
            end
        end
    end
end

local function Duration(intervals)
    table.sort(intervals, function(a, b) return a[1] < b[1] end)
    local start, finish, total
    total = 0
    for _, interval in ipairs(intervals) do
        if not start then start, finish = interval[1], interval[2]
        elseif interval[1] <= finish then finish = math.max(finish, interval[2])
        else total = total + finish - start; start, finish = interval[1], interval[2] end
    end
    return total + (start and finish - start or 0)
end

function History:Merge(record, previous, now, selected)
    local source, destination = record.cacheFight, previous.cacheFight
    if source and destination then
        self:Pause(previous, now, false)
        TCS.MergeStats(source, destination)
        for _, prefix in ipairs({"out", "in"}) do
            for _, interval in ipairs(source[prefix .. "Intervals"]) do
                local intervals = destination[prefix .. "Intervals"]
                intervals[#intervals + 1] = interval
            end
        end
        destination.events = destination.events + source.events
        destination.selectedSeen = destination.selectedSeen or source.selectedSeen
        destination.partial = destination.partial or source.partial
        destination.skip = destination.skip or source.skip
        destination.isolationReason = destination.isolationReason or source.isolationReason
        destination.mobName = destination.mobName or source.mobName
        destination.level = destination.level or source.level
        destination.endKind = destination.endKind or source.endKind
        if (source.lastPredictionAt or -math.huge) > (destination.lastPredictionAt or -math.huge) then
            destination.lastWinner, destination.lastPredictionAt = source.lastWinner, source.lastPredictionAt
        end
    elseif source then previous.cacheFight = source end
    record.cacheFight = nil
    if record.completedFight and (not previous.completedFight or record.completedFight.at > previous.completedFight.at) then
        previous.completedFight = record.completedFight
    end
    record.completedFight = nil
    if previous.clockStart then self:Resume(previous, now, selected) end
end

function History:Finish(record, reason, now)
    self:Identify(record)
    local fight = record.cacheFight
    record.cacheFight = nil -- Consumed once, even when several aliases stop it.
    if not fight or fight.events == 0 or not fight.selectedSeen or fight.skip or not fight.mobName
        or record.tapState and record.tapState ~= "allowed" then return end
    local levels = self.mobs[fight.mobName]
    if not levels then levels = {}; self.mobs[fight.mobName] = levels end
    local entry = levels[fight.level]
    if not entry then
        entry = Entry(fight.mobName, fight.level)
        levels[fight.level], self.count = entry, self.count + 1
    end
    TCS.MergeStats(fight, entry)
    -- Numeric records persist separately from session event metadata.
    -- Discard event/frame identities and timing intervals from the saved entry.
    entry.maxOut, entry.previousMaxOut, entry.maxIn, entry.previousMaxIn = nil, nil, nil, nil
    entry.fights = entry.fights + 1
    local outDuration, inDuration = Duration(fight.outIntervals), Duration(fight.inIntervals)
    entry.duration = entry.duration + outDuration
    entry.incomingDuration = entry.incomingDuration + inDuration
    if fight.partial or reason == "interrupted" then entry.partialFights = entry.partialFights + 1 end
    if reason == "lost-aggro" then entry.disengagedFights = entry.disengagedFights + 1 end
    local resolved = reason == "target-dead" or reason == "player-dead" or reason == "both-dead"
    local winner = resolved and fight.lastWinner or nil
    if winner == "YOU" then entry.winnerYOU = entry.winnerYOU + 1
    elseif winner == "TARGET" then entry.winnerTARGET = entry.winnerTARGET + 1
    else entry.winnerNeither = entry.winnerNeither + 1 end
    for _, direction in ipairs({"Out", "In"}) do
        local peak = fight["max" .. direction]
        local prior = fight["previousMax" .. direction]
        if peak then
            entry["peak" .. direction .. "Total"] = entry["peak" .. direction .. "Total"] + peak.amount
            entry["peak" .. direction .. "Samples"] = entry["peak" .. direction .. "Samples"] + 1
        end
        if prior then
            entry["prior" .. direction .. "Total"] = entry["prior" .. direction .. "Total"] + prior.amount
            entry["prior" .. direction .. "Samples"] = entry["prior" .. direction .. "Samples"] + 1
        end
    end
    record.completedFight = {stats = fight, entry = entry, at = now or record.endedAt or GetTime(),
        reason = reason, vote = Vote(winner), outDuration = outDuration, inDuration = inDuration,
        partial = fight.partial or reason == "interrupted"}
    self:SaveRecords(entry, record.completedFight)
    self.revision = self.revision + 1
end

function History:Winner(entry)
    if not entry or entry.winnerYOU == entry.winnerTARGET then return end
    return entry.winnerYOU > entry.winnerTARGET and "YOU" or "TARGET"
end

function History:ResetFight(record, now, selected)
    record.cacheFight, record.completedFight = nil, nil
    if record.active then
        self:Begin(record)
        record.cacheFight.partial = true
        if self.isolated then record.cacheFight.skip, record.cacheFight.isolationReason = true, "reset during combat" end
        if record.clockStart then self:Resume(record, now, selected) end
    end
end

function History:Forget(name, level)
    local levels = self.mobs[name]
    if not levels or not levels[level] then return end
    self.recordStates[levels[level]] = nil
    levels[level] = nil
    if not next(levels) then self.mobs[name] = nil end
    self.count, self.revision = self.count - 1, self.revision + 1
end

function History:Clear()
    self.db.mobs, self.db.isolatedMobs, self.count = {}, {}, 0
    self.mobs = self.isolated and self.db.isolatedMobs or self.db.mobs
    self.recordStates = setmetatable({}, {__mode = "k"})
    self.revision = self.revision + 1
end
