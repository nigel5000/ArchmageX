local addonName, _AMX = ...; local TCS = _AMX and _AMX.Module and _AMX.Module("TargetCombatStats") or _AMX
local bindings, plates = {}, {}
local fallback, playerCombat, initialized = nil, false, false
local counts = {out = 0, incoming = 0, skipped = 0, registrationErrors = 0}
TCS.bindings, TCS.counts = bindings, counts

local function Say(text)
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cff80c8ffTarget Combat Stats:|r " .. text) end
end

local function Token(unit)
    return TCS.IsPublic(unit) and type(unit) == "string"
        and (unit == "target" or unit == "player" or unit:match("^nameplate%d+$"))
end

local function GUID(unit)
    local value = TCS.Read(UnitGUID, unit)
    if type(value) == "string" and value ~= "" then return value end
end

-- Use the client's loot-credit test, not name/health colors or level difficulty.
-- false includes an untapped enemy, preserving an opening hit before the tag
-- updates, as well as a mob credited to you/your party. Unknown is excluded.
local function ReadTap(unit)
    local denied = TCS.Read(UnitIsTapDenied, unit)
    if type(denied) == "boolean" then return denied and "denied" or "allowed" end
    return "unknown"
end

local function CancelIgnored(record, state)
    if record.tapState == state and not record.active and not record.cacheFight then return end
    record.tapState, record.cacheFight = state, nil
    record.pendingStop = nil
    if TCS.isolation then TCS.isolation:Discard(record) end
    -- Discard before Stop: a rejected encounter must never reach saved history.
    TCS.model:Stop(record, GetTime(), "ignored-tap")
    TCS.model:Reset(record, GetTime())
    record.lastCombatEvent = nil
    record.health:Invalidate()
    if TCS.current == record then
        TCS.current, TCS.ignoredTarget, TCS.ignoredReason = nil, record, state
        TCS.model:Select(nil, GetTime())
    end
    for _, binding in pairs(bindings) do
        if binding.record == record then binding.pending, binding.hadThreat = nil, nil end
    end
    if fallback and fallback.record == record then fallback.pending, fallback.hadThreat = nil, nil end
end

local function CheckTap(record)
    local allowed, unknown, unit = false, false, nil
    local function Check(binding)
        if not binding or not binding.active or binding.record ~= record then return end
        if TCS.Read(UnitExists, binding.unit) == false then return end
        local guid = GUID(binding.unit)
        if guid and record.guid and guid ~= record.guid then return end
        unit = unit or binding.unit
        local state = ReadTap(binding.unit)
        if state == "denied" then return true end
        if state == "allowed" then allowed = true else unknown = true end
    end
    local denied = Check(fallback)
    if not denied then
        for _, binding in pairs(bindings) do
            if Check(binding) then denied = true; break end
        end
    end
    -- Retain the last checked state after a unit disappears. Readable denial
    -- on either live alias always wins over a delayed update on the other.
    local state = denied and "denied" or allowed and "allowed"
        or unknown and "unknown" or record.tapState or "unknown"
    if state ~= "allowed" then CancelIgnored(record, state)
    else
        if record.tapState and record.tapState ~= "allowed" and unit then record.health:Begin(unit) end
        record.tapState = state
    end
    return state == "allowed", state
end

local function Name(unit)
    local value = TCS.Read(UnitName, unit)
    if type(value) == "string" and value ~= "" then return value end
end

local function MobInfo(record, unit)
    local name = Name(unit)
    if name then record.name, record.mobName = name, name end
    local level = TCS.Read(UnitLevel, unit)
    if TCS.IsNumber(level) and level >= 1 and level == math.floor(level) then record.level = level end
    local player = TCS.Read(UnitIsPlayer, unit)
    if type(player) == "boolean" then record.isPlayer = player end
    if TCS.history then TCS.history:Identify(record) end
end

local function Dead(unit)
    local exists = TCS.Read(UnitExists, unit)
    if exists == false then return end
    local value = TCS.Read(UnitIsDeadOrGhost, unit)
    if type(value) ~= "boolean" then value = TCS.Read(UnitIsDead, unit) end
    if type(value) == "boolean" then return value end
end

local function Ending(binding)
    local victim, player = Dead(binding.unit), Dead("player")
    local reason
    if victim == true and player == true then reason = "both-dead"
    elseif victim == true then reason = "target-dead"
    elseif player == true and binding.record == TCS.current then reason = "player-dead" end
    if not reason and not binding.record.active then
        -- A death already read at the close remains valid if the subsequent
        -- corpse payload becomes restricted. Require readable life to clear it.
        local previous = binding.record.endedReason
        if previous == "target-dead" and victim ~= false then reason = previous
        elseif previous == "player-dead" and player ~= false and binding.record == TCS.current then reason = previous
        elseif previous == "both-dead" and (victim ~= false or player ~= false) then reason = previous end
    end
    if reason and binding.record.cacheFight then binding.record.cacheFight.endKind = reason end
    return reason
end

local function CachePrediction(record, now, closing)
    if not record or not record.cacheFight and not (closing and record.completedFight) then return end
    local winner = TCS.model:Prediction(record, now, TCS.playerHealth, TCS.db.predictionFallback)
    TCS.history:Prediction(record, winner, now, closing)
end

local function StopFight(record, now, reason)
    if not CheckTap(record) then return end
    if TCS.db.isolateStats and TCS.isolation:HasPending(record) then
        -- Freeze the clocks at the actual combat ending, but finish the cache
        -- only after the delayed action/outcome comparison has settled.
        record.pendingStop = record.pendingStop or {at = now, reason = reason}
        TCS.model:Pause(record, now, false)
        return
    end
    if record.pendingStop then
        now, reason = record.pendingStop.at, record.pendingStop.reason or reason
        record.pendingStop = nil
    end
    CachePrediction(record, now)
    local fight = record.cacheFight
    TCS.model:Stop(record, now, fight and fight.endKind or reason or "lost-aggro")
end

local function Plate(unit)
    if not C_NamePlate then return nil end
    local frame = TCS.Read(C_NamePlate.GetNamePlateForUnit, unit)
    if not frame then return nil end
    local forbidden, readable = TCS.Read(frame.IsForbidden, frame)
    if not readable or forbidden then return nil end
    return frame
end

local function Hostile(unit)
    local result, readable = TCS.Read(UnitCanAttack, "player", unit)
    if readable and type(result) == "boolean" then return result end
    local friendly, friendlyReadable = TCS.Read(UnitCanAssist, "player", unit)
    if friendlyReadable and friendly == true then return false end
    return nil
end

local function PlayerInCombat()
    local value, readable = TCS.Read(UnitAffectingCombat, "player")
    if playerCombat then return true end
    if readable and type(value) == "boolean" then return value end
    return playerCombat
end

local function SameUnit(left, right)
    local same, readable = TCS.Read(UnitIsUnit, left, right)
    if readable and type(same) == "boolean" then return same, true end
    local leftGUID, rightGUID = GUID(left), GUID(right)
    if leftGUID and rightGUID then return leftGUID == rightGUID, true end
    local leftPlate, rightPlate = Plate(left), Plate(right)
    if leftPlate and rightPlate then return leftPlate == rightPlate, true end
    return false, false
end

-- Opening events can arrive before combat flags or threat membership update.
-- Capture them immediately, and give those flags a short time to catch up.
local function Engagement(binding)
    if not CheckTap(binding.record) then return false, false, "ignored-tap" end
    local ending = Ending(binding)
    if ending then return false, false, ending end
    local opening = binding.record.lastCombatEvent
        and GetTime() - binding.record.lastCombatEvent < 0.75
    if not PlayerInCombat() then return opening or false, opening or false, "lost-aggro" end
    local combat, combatReadable = TCS.Read(UnitAffectingCombat, binding.unit)
    if combatReadable and combat == false then return opening or false, opening or false, "lost-aggro" end
    local threat, threatReadable = TCS.Read(UnitThreatSituation, "player", binding.unit)
    if threatReadable then
        if TCS.IsNumber(threat) and threat >= 0 then
            binding.hadThreat = true
            return true, false
        end
        -- A unit that never exposes a threat table can still be fighting you
        -- (for example a player). A previously readable table ending is useful.
        if threat == nil and binding.hadThreat then return opening or false, opening or false, "lost-aggro" end
    end
    return true, true
end

local function EventMode(binding, observedAt, ending)
    local record = binding.record
    if record.active or not record.endedAt then return "normal" end
    local dead = ending and ending ~= "lost-aggro" and ending ~= "ignored-tap"
    local stopped = not PlayerInCombat() and TCS.Read(UnitAffectingCombat, binding.unit) == false
    local recent = GetTime() - record.endedAt <= TCS.FinalEventWindow
    -- A buffered event observed before the close still belongs to that fight.
    local buffered = observedAt < record.endedAt
    -- Isolated group/partial fights deliberately have no saved entry. Their
    -- late outcomes still belong in Current, without restarting the timer.
    if (record.completedFight or TCS.db.isolateStats) and (recent and (dead or stopped) or buffered) then return "closing" end
    if dead then return "ignore" end
    return "normal"
end

local function ReplaceReferences(old, replacement)
    if old == replacement then return end
    if TCS.isolation then TCS.isolation:Rebind(old, replacement) end
    for _, binding in pairs(bindings) do
        if binding.record == old then binding.record = replacement end
        for _, entry in ipairs(binding.pending or {}) do
            if entry.targetRecord == old then entry.targetRecord = replacement end
        end
    end
    if fallback and fallback.record == old then fallback.record = replacement end
    if TCS.current == old then TCS.current = replacement end
end

local function Identify(record, guid)
    if not guid or record.guid then return record end
    local replacement = TCS.model:Identify(record, guid, GetTime())
    ReplaceReferences(record, replacement)
    return replacement
end

local function Release(record)
    if not record then return end
    record.bound = math.max(0, (record.bound or 1) - 1)
    if record.bound == 0 then
        TCS.model:Pause(record, GetTime())
        record.health:Invalidate()
    end
end

local function Detach(binding)
    if not binding then return end
    binding.active = false
    binding.listener:UnregisterAllEvents()
    Release(binding.record)
end

local SyncTarget, AddPlate, Poll

local function TargetPlateBinding()
    local plate = Plate("target")
    local binding = plate and plates[plate]
    if binding and binding.active then return binding end
    for _, candidate in pairs(bindings) do
        if candidate.active and SameUnit(candidate.unit, "target") then return candidate end
    end
end

local function BindTarget(record, hostile)
    if fallback.record ~= record then
        if record and fallback.active then
            MobInfo(record, "target")
            if not record.bound or record.bound == 0 then record.health:Begin("target")
            else record.health:Refresh("target") end
            record.bound = (record.bound or 0) + 1
        end
        local old = fallback.record
        fallback.record, fallback.hadThreat = record, nil
        Release(old)
    end
    fallback.hostile = hostile
end

local function Buffer(binding, event, flags, amount, school, now)
    if not TCS.IsPublic(event) or type(event) ~= "string" then
        counts.skipped = counts.skipped + 1
        binding.record.skipped = binding.record.skipped + 1
        binding.record.health:Invalidate()
        return
    end
    binding.pending = binding.pending or {}
    if #binding.pending >= 64 then
        counts.skipped = counts.skipped + 1
        binding.record.skipped = binding.record.skipped + 1
        binding.record.health:Invalidate()
        return
    end
    local targetRecord = fallback.active and fallback.record or nil
    binding.pending[#binding.pending + 1] = {
        event = event, flags = flags, amount = amount, school = school, now = now,
        targetRecord = targetRecord,
        targetHealthKnown = targetRecord and targetRecord.health.valid or false,
    }
end

local function ObserveOutgoing(record, sample, closing)
    if TCS.model.records[record.key] ~= record or not CheckTap(record) then return end
    if TCS.db.isolateStats and sample.limited then TCS.history:RejectIsolated(record, closing) end
    TCS.model:Observe(record, "out", sample, closing)
    if closing then CachePrediction(record, GetTime(), true) end
    if sample.limited then counts.skipped = counts.skipped + 1 end
    counts.out = counts.out + 1
end

local function OnCombat(binding, unit, event, flags, amount, school, observedAt)
    if not binding.active then return end
    if not Token(unit) then
        counts.skipped = counts.skipped + 1
        if binding.record then binding.record.health:Invalidate() end
        return
    end
    if unit ~= binding.unit then return end
    if unit == "target" then
        -- This listener is registered even before a target/plate exists, so an
        -- opening hit never waits for the target-change notification or poll.
        local previousPlateBinding = TargetPlateBinding()
        SyncTarget(false)
        if not binding.record then return end
        local currentPlateBinding = TargetPlateBinding()
        if currentPlateBinding and currentPlateBinding == previousPlateBinding then
            return -- exactly one canonical alias already listening to this event
        end
    end
    local actualGUID = GUID(binding.unit)
    if actualGUID and binding.record.guid and actualGUID ~= binding.record.guid then
        if binding.unit == "target" then SyncTarget(true)
        else AddPlate(binding.unit); binding = bindings[binding.unit] end
        if not binding or not binding.active or not binding.record then return end
    end
    if actualGUID and not binding.record.guid then Identify(binding.record, actualGUID) end
    if binding.hostile == false then return end
    if not CheckTap(binding.record) then return end
    if binding.unresolvedTarget then
        -- Establish target coverage even if this alias is dispatched first.
        SyncTarget(false)
        Buffer(binding, event, flags, amount, school, observedAt or GetTime())
        return
    end
    if binding.hostile == nil and TCS.current ~= binding.record then
        if SameUnit(binding.unit, "target") then SyncTarget(false) end
        if TCS.current ~= binding.record then return end
    end
    binding.record.health:Event(binding.unit, event, amount)
    local sample, reason = TCS.Normalize(event, flags, amount, school)
    if not sample then
        if reason == "restricted" then
            counts.skipped = counts.skipped + 1
            binding.record.skipped = binding.record.skipped + 1
            if TCS.db.isolateStats then
                TCS.history:RejectIsolated(binding.record,
                    EventMode(binding, observedAt or GetTime(), Ending(binding)) == "closing")
            end
        end
        return
    end
    local now = observedAt or GetTime()
    binding.record.lastCombatEvent = math.max(binding.record.lastCombatEvent or now, now)
    MobInfo(binding.record, binding.unit)
    local _, approximate, ending = Engagement(binding)
    if ending == "ignored-tap" then return end
    local mode = EventMode(binding, now, ending)
    if mode ~= "normal" then binding.record.lastCombatEvent = nil end
    if mode == "ignore" then return end
    if mode == "normal" and not binding.record.pendingStop then TCS.model:Start(binding.record, now, approximate) end
    if ending and ending ~= "lost-aggro" and binding.record.cacheFight then binding.record.cacheFight.endKind = ending end
    if TCS.db.isolateStats then TCS.isolation:Queue(binding.record, sample, now, mode == "closing")
    else ObserveOutgoing(binding.record, sample, mode == "closing") end
end

local function Flush(binding)
    if not CheckTap(binding.record) then return end
    if not binding.pending or binding.unresolvedTarget then return end
    if binding.hostile == nil and binding.record ~= TCS.current then return end
    local pending = binding.pending
    binding.pending = nil
    for _, entry in ipairs(pending) do
        -- If target coverage was already active on this same live unit, its
        -- permanent listener captured the event. Replay only off-target events.
        if entry.targetRecord == binding.record then
            if not entry.targetHealthKnown then
                binding.record.health:Event(binding.unit, entry.event, entry.amount)
            end
        else
            OnCombat(binding, binding.unit, entry.event, entry.flags, entry.amount, entry.school, entry.now)
        end
    end
end

local function Listen(unit, plate, record, hostile)
    local listener = CreateFrame("Frame")
    local binding = {unit = unit, plate = plate, record = record, listener = listener, hostile = hostile}
    listener:SetScript("OnEvent", function(_, _, ...) OnCombat(binding, ...) end)
    local ok = pcall(listener.RegisterUnitEvent, listener, "UNIT_COMBAT", unit)
    binding.active = ok
    if ok and record then
        MobInfo(record, unit)
        if not record.bound or record.bound == 0 then record.health:Begin(unit)
        else record.health:Refresh(unit) end
        record.bound = (record.bound or 0) + 1
    elseif not ok then
        counts.registrationErrors = counts.registrationErrors + 1
        if record then record.skipped = record.skipped + 1 end
    end
    return binding
end

SyncTarget = function(changed)
    if not initialized then return end
    local exists, existsReadable = TCS.Read(UnitExists, "target")
    local hostile = Hostile("target")
    local plateBinding = TargetPlateBinding()
    local guid, name = GUID("target"), Name("target")
    TCS.friendlyTarget = hostile == false
    TCS.ignoredTarget, TCS.ignoredReason = nil, nil
    if (existsReadable and exists == false) or hostile == false then
        TCS.model:Select(nil, GetTime())
        TCS.current = nil
        BindTarget(nil, hostile)
        TCS.RefreshUI()
        return
    end

    local record
    if plateBinding and plateBinding.active and plateBinding.hostile ~= false then
        record = plateBinding.record
        if guid and record.guid and record.guid ~= guid then
            AddPlate(plateBinding.unit, true)
            plateBinding = TargetPlateBinding()
            record = plateBinding and plateBinding.record
        end
        if record and TCS.current and record ~= TCS.current and not changed
            and not TCS.current.hadPlate and fallback.record == TCS.current
            and (not guid or not TCS.current.guid or guid == TCS.current.guid)
            and (not record.guid or not TCS.current.guid or record.guid == TCS.current.guid) then
            -- The first plate can expose a previously hidden alias comparison.
            -- Keep the target-only opener and any incoming events in its history.
            if record.guid and not TCS.current.guid then
                record = Identify(TCS.current, record.guid)
            else
                local old = record
                record = TCS.model:Merge(old, TCS.current, GetTime(), true)
                ReplaceReferences(old, record)
            end
        end
        if record and guid then record = Identify(record, guid) end
    else
        -- Reuse an anonymous selection only when no target-change event has
        -- occurred. Matching a displayed name is never sufficient identity.
        local reusable = not changed and (TCS.current or fallback.record)
        if guid then
            if reusable and not reusable.guid then record = Identify(reusable, guid)
            elseif reusable and reusable.guid == guid then record = reusable
            else record = TCS.model:Get(guid, name) end
        elseif reusable then record = reusable
        else record = TCS.model:Get(nil, name) end
    end
    if not record then return end
    MobInfo(record, "target")
    BindTarget(record, hostile)
    local allowed, tapState = CheckTap(record)
    if not allowed then
        TCS.ignoredTarget, TCS.ignoredReason = record, tapState
        TCS.current = nil
        TCS.model:Select(nil, GetTime())
        TCS.RefreshUI()
        return
    end
    TCS.current = record
    TCS.model:Select(record, GetTime())
    TCS.RefreshUI()
end

AddPlate = function(unit, deferSync)
    if not Token(unit) or not unit:match("^nameplate%d+$") then return end
    local old = bindings[unit]
    if old then
        if old.plate and plates[old.plate] == old then plates[old.plate] = nil end
        bindings[unit] = nil
    end
    local plate = Plate(unit)
    local hostile, guid, name = Hostile(unit), GUID(unit), Name(unit)
    if hostile == false then if old then Detach(old) end; return end
    local record
    -- Only a public identity can carry history across a newly added/recycled
    -- plate. The same frame pointer or displayed name is not enough evidence.
    local selected, comparable = SameUnit(unit, "target")
    if selected then guid = guid or GUID("target") end
    -- Preserve a target-only opener as its first plate attaches. An anonymous
    -- history that has already had a plate cannot prove a recycled unit's ID.
    if selected and TCS.current and (guid and TCS.current.guid == guid
        or not TCS.current.hadPlate and (not guid or not TCS.current.guid)) then
        record = guid and Identify(TCS.current, guid) or TCS.current
    else record = TCS.model:Get(guid, name) end
    record.hadPlate = true
    MobInfo(record, unit)
    local binding = Listen(unit, plate, record, hostile)
    binding.unresolvedTarget = not plate and not guid and not comparable
    bindings[unit] = binding
    if plate then plates[plate] = binding end
    if old then Detach(old) end
    if not deferSync then SyncTarget(false) end
end

local function RemovePlate(unit)
    if not Token(unit) then return end
    local binding = bindings[unit]
    if not binding then return end
    if binding.plate and plates[binding.plate] == binding then plates[binding.plate] = nil end
    bindings[unit] = nil
    Detach(binding)
    SyncTarget(false)
end

local function RefreshBindingIdentity(binding)
    local guid = GUID(binding.unit)
    if guid and binding.record.guid and guid ~= binding.record.guid then return false end
    if guid and not binding.record.guid then Identify(binding.record, guid) end
    binding.record.health:Refresh(binding.unit)
    if binding.hostile == nil or not PlayerInCombat() then
        local hostility = Hostile(binding.unit)
        if hostility ~= nil then binding.hostile = hostility end
    end
    if not PlayerInCombat() then
        local name = Name(binding.unit)
        if name then binding.record.name = name end
    end
    MobInfo(binding.record, binding.unit)
    return true
end

local seenScratch = {}
local pollElapsed = 0

local function NeedsFastPoll()
    if playerCombat or (TCS.db and TCS.db.enabled) or TCS.current ~= nil then return true end
    if TCS.db and TCS.db.isolateStats and TCS.isolation and #TCS.isolation.pending > 0 then return true end
    for _, binding in pairs(bindings) do
        if binding.record and (binding.record.active or binding.record.pendingStop) then return true end
    end
    return false
end

Poll = function()
    local now = GetTime()
    for k in pairs(seenScratch) do seenScratch[k] = nil end
    local seen = seenScratch
    if TCS.db.isolateStats then
        TCS.isolation:Update(now)
        for _, record in pairs(TCS.model.records) do
            if record.pendingStop and not TCS.isolation:HasPending(record) then StopFight(record, now) end
        end
    end
    TCS.playerHealth:Refresh("player")
    for _, binding in pairs(bindings) do
        -- A plate frame can become available after NAME_PLATE_UNIT_ADDED. Its
        -- unit listener has already been capturing the opening events.
        local plate = Plate(binding.unit)
        if plate and binding.plate ~= plate then
            if binding.plate and plates[binding.plate] == binding then plates[binding.plate] = nil end
            binding.plate, plates[plate] = plate, binding
        end
        local _, comparable = SameUnit(binding.unit, "target")
        binding.unresolvedTarget = not binding.plate and not GUID(binding.unit) and not comparable
    end
    SyncTarget(false)
    for _, binding in pairs(bindings) do
        local sameUnit = RefreshBindingIdentity(binding)
        if not sameUnit then AddPlate(binding.unit, true)
        elseif binding.active and not seen[binding.record] then
            Flush(binding)
            seen[binding.record] = true
            local engaged, approximate, reason = Engagement(binding)
            if binding.record.pendingStop then StopFight(binding.record, now, reason)
            elseif engaged and (binding.hostile == true or binding.record == TCS.current) then
                TCS.model:Start(binding.record, now, approximate)
            elseif binding.record.active then StopFight(binding.record, now, reason) end
            CachePrediction(binding.record, now)
        end
    end
    if fallback and fallback.active and fallback.record then
        if not RefreshBindingIdentity(fallback) then SyncTarget(true) end
    end
    if fallback and fallback.active and fallback.record and not seen[fallback.record] then
        Flush(fallback)
        local engaged, approximate, reason = Engagement(fallback)
        if fallback.record.pendingStop then StopFight(fallback.record, now, reason)
        elseif engaged then TCS.model:Start(fallback.record, now, approximate)
        elseif fallback.record.active then StopFight(fallback.record, now, reason) end
        CachePrediction(fallback.record, now)
    end
    TCS.RefreshUI()
end

local function ClearBindings()
    if TCS.isolation then TCS.isolation:Reset() end
    for unit, binding in pairs(bindings) do
        Detach(binding)
        bindings[unit] = nil
    end
    for plate in pairs(plates) do plates[plate] = nil end
    if fallback then BindTarget(nil) end
end

local function Bootstrap()
    ClearBindings()
    -- Nameplate tokens are public strings, even if a unit's identity is not.
    -- Scan existing plates once on login/reload, then use lifecycle events.
    for i = 1, 40 do
        local unit = "nameplate" .. i
        if Plate(unit) then AddPlate(unit, true) end
    end
    SyncTarget(false)
    Poll()
end

function TCS.ResetTarget()
    if TCS.current then
        TCS.isolation:Discard(TCS.current)
        TCS.current.pendingStop = nil
    end
    TCS.model:Reset(TCS.current, GetTime())
    TCS.RefreshUI()
end

function TCS.ClearHistory()
    ClearBindings()
    TCS.current = nil
    TCS.model = TCS.Model.New(TCS.history)
    Bootstrap()
    Say("Combat history cleared.")
end

function TCS.SetIsolation(enabled)
    enabled = enabled and true or false
    if TCS.db.isolateStats == enabled then return end
    -- A mode change must not blend old unfiltered observations into the new
    -- sample. Saved histories have separate banks and are retained.
    ClearBindings()
    TCS.db.isolateStats, TCS.current = enabled, nil
    TCS.history:SetIsolation(enabled)
    TCS.model = TCS.Model.New(TCS.history)
    Bootstrap()
    Say("Individual-stat isolation " .. (enabled and "ON (experimental)" or "OFF")
        .. ". Session stats restarted; saved histories retained separately.")
end

function TCS.ResetPosition()
    TCS.db.position = {relativePoint = "CENTER", x = 260, y = 180}
    TCS.window:StopMovingOrSizing()
    TCS.window:ClearAllPoints()
    TCS.window:SetPoint("TOPLEFT", UIParent, "CENTER", 260, 180)
end

local function Settings()
    local db = type(TargetCombatStatsDB) == "table" and TargetCombatStatsDB or {}
    if type(db.enabled) ~= "boolean" then db.enabled = false end
    if type(db.locked) ~= "boolean" then db.locked = false end
    if type(db.predictionFallback) ~= "boolean" then db.predictionFallback = true end
    if type(db.showHistory) ~= "boolean" then db.showHistory = true end
    if type(db.showSubtext) ~= "boolean" then db.showSubtext = true end
    if type(db.isolateStats) ~= "boolean" then db.isolateStats = false end
    local order, seen = {}, {}
    if type(db.rowOrder) == "table" then
        for _, id in ipairs(db.rowOrder) do
            if type(id) == "string" and TCS.RowsByID[id] and not seen[id] then
                order[#order + 1], seen[id] = id, true
            end
        end
    end
    for _, def in ipairs(TCS.Rows) do
        if not seen[def.id] then order[#order + 1] = def.id end
    end
    db.rowOrder = order
    if not TCS.IsNumber(db.opacity) then db.opacity = 0.65 end
    db.opacity = math.max(0, math.min(1, db.opacity))
    if type(db.visible) ~= "table" then db.visible = {} end
    for _, def in ipairs(TCS.Rows) do
        if type(db.visible[def.id]) ~= "boolean" then db.visible[def.id] = true end
    end
    local validPoints = {TOPLEFT = true, TOP = true, TOPRIGHT = true, LEFT = true,
        CENTER = true, RIGHT = true, BOTTOMLEFT = true, BOTTOM = true, BOTTOMRIGHT = true}
    local p = db.position
    if type(p) ~= "table" or type(p.relativePoint) ~= "string" or not validPoints[p.relativePoint]
        or not TCS.IsNumber(p.x) or not TCS.IsNumber(p.y) then
        db.position = {relativePoint = "CENTER", x = 260, y = 180}
    else
        p.x, p.y = math.max(-8192, math.min(8192, p.x)), math.max(-8192, math.min(8192, p.y))
    end
    TargetCombatStatsDB, TCS.db = db, db
end

local function Command(text)
    local command, argument = text:match("^%s*(%S*)%s*(.-)%s*$")
    command = command:lower()
    if command == "" or command == "settings" then TCS.OpenOptions()
    elseif command == "on" or command == "off" then
        TCS.db.enabled = command == "on"
    elseif command == "lock" or command == "unlock" then
        TCS.db.locked = command == "lock"
    elseif command == "alpha" or command == "opacity" then
        local value = tonumber(argument)
        if not TCS.IsNumber(value) or value < 0 or value > 1 then Say("Use /tcs alpha 0.65 (range 0 to 1)."); return end
        TCS.db.opacity = value
    elseif command == "toggle" then
        local id = argument:lower()
        if not TCS.RowsByID[id] then Say("Row IDs: hit, spellhit, crit, spellcrit, dpsout, dpsin, maxout, maxin, holy, fire, nature, frost, shadow, arcane, time, winner."); return end
        TCS.db.visible[id] = not TCS.db.visible[id]
    elseif command == "fallback" then
        local choice = argument:lower()
        if choice == "on" then TCS.db.predictionFallback = true
        elseif choice == "off" then TCS.db.predictionFallback = false
        elseif choice == "" or choice == "toggle" then TCS.db.predictionFallback = not TCS.db.predictionFallback
        else Say("Use /tcs fallback on, off, or toggle."); return end
    elseif command == "history" then
        local choice = argument:lower()
        if choice == "on" then TCS.db.showHistory = true
        elseif choice == "off" then TCS.db.showHistory = false
        elseif choice == "" or choice == "toggle" then TCS.db.showHistory = not TCS.db.showHistory
        else Say("Use /tcs history on, off, or toggle."); return end
    elseif command == "subtext" then
        local choice = argument:lower()
        if choice == "on" then TCS.db.showSubtext = true
        elseif choice == "off" then TCS.db.showSubtext = false
        elseif choice == "" or choice == "toggle" then TCS.db.showSubtext = not TCS.db.showSubtext
        else Say("Use /tcs subtext on, off, or toggle."); return end
    elseif command == "isolate" then
        local choice = argument:lower()
        if choice == "on" then TCS.SetIsolation(true)
        elseif choice == "off" then TCS.SetIsolation(false)
        elseif choice == "" or choice == "toggle" then TCS.SetIsolation(not TCS.db.isolateStats)
        elseif choice ~= "status" then Say("Use /tcs isolate on, off, toggle, or status."); return end
        Say("Individual-stat isolation is " .. (TCS.db.isolateStats and "on." or "off."))
    elseif command == "order" then
        if argument:lower() == "reset" then TCS.ResetRowOrder() else TCS.OpenRowOrder() end
    elseif command == "move" then
        local id, direction = argument:lower():match("^(%S+)%s+(%S+)$")
        if not id or not TCS.RowsByID[id] or direction ~= "up" and direction ~= "down" then
            Say("Use /tcs move ROW up or down, or /tcs order for the row-order window."); return
        end
        TCS.MoveRow(id, direction == "up" and -1 or 1)
    elseif command == "forget" then TCS.ConfirmForgetMob()
    elseif command == "clearcache" then TCS.ConfirmClearMobHistory()
    elseif command == "reset" then TCS.ResetTarget()
    elseif command == "clear" then TCS.ClearHistory()
    elseif command == "position" then TCS.ResetPosition()
    elseif command == "status" then
        local records, activeBindings = 0, 0
        for _ in pairs(TCS.model.records) do records = records + 1 end
        for _, binding in pairs(bindings) do if binding.active then activeBindings = activeBindings + 1 end end
        local function HealthStatus(health)
            if not health or not health.valid then return "unavailable" end
            if health.assumedFull then return "assumed-full estimate" end
            return health.estimated and "observed estimate" or "live"
        end
        local winner, _, _, method, reason = TCS.model:Prediction(TCS.current, GetTime(), TCS.playerHealth, TCS.db.predictionFallback)
        local prediction = winner and (winner .. " (" .. (method == "dps" and "DPS fallback" or "health-based") .. ")") or (reason or "waiting")
        local cached = TCS.history:Get(TCS.current)
        Say(string.format("Target Combat Stats 0.4.15: %d histories; %d nameplate listeners; %d enemy events; %d player events; %d unreadable events; %d registration errors. Health: player %s; target %s. Prediction: %s. Mob history: %d name/level entries; %d saved fights for this mob.",
            records, activeBindings, counts.out, counts.incoming, counts.skipped, counts.registrationErrors,
            HealthStatus(TCS.playerHealth), HealthStatus(TCS.current and TCS.current.health), prediction,
            TCS.history.count, cached and cached.fights or 0))
        local isolate = TCS.isolation
        Say(string.format("Isolation %s: %d timing-matched outcomes; %d filtered (%d ambiguous); %d pending; %d own swings; %d own casts. Signals: swing %s; casts %s. History bank: %s. Group/pet/filtered fights are not saved in isolation mode.",
            TCS.db.isolateStats and "ON" or "OFF", isolate.matched, isolate.rejected, isolate.ambiguous,
            #isolate.pending, isolate.swings, isolate.casts, TCS.isolationSources.swing and "available" or "unavailable",
            TCS.isolationSources.sent and TCS.isolationSources.cast and "available" or "unavailable",
            TCS.db.isolateStats and "isolated" or "unfiltered"))
    else Say("/tcs settings | on/off | lock/unlock | alpha 0..1 | toggle row | fallback on/off | history on/off | subtext on/off | isolate on/off | order | move ROW up/down | reset | clear | forget | clearcache | position | status") end
    TCS.RefreshOptions()
    TCS.RefreshUI()
end

local events = CreateFrame("Frame")
TCS.events = events
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(self, event, unit, ...)
    if event == "ADDON_LOADED" then
        if unit ~= addonName or initialized then return end
        Settings()
        TCS.history = TCS.History.New(TargetCombatStatsHistoryDB, TCS.db.isolateStats)
        TargetCombatStatsHistoryDB = TCS.history.db
        TCS.model = TCS.Model.New(TCS.history)
        TCS.isolation = TCS.Isolation.New(ObserveOutgoing, function(record, _, closing)
            if TCS.model.records[record.key] == record then TCS.history:RejectIsolated(record, closing) end
        end)
        TCS.playerHealth = TCS.Health.New()
        TCS.playerHealth:Begin("player")
        initialized = true
        fallback = Listen("target", nil, nil, nil)
        TCS.targetBinding = fallback
        TCS.CreateUI()
        SlashCmdList["TARGETCOMBATSTATS"] = Command
        SLASH_TARGETCOMBATSTATS1 = "/tcs"
        SLASH_TARGETCOMBATSTATS2 = "/targetstats"
        self:UnregisterEvent("ADDON_LOADED")
        for _, name in ipairs({"PLAYER_ENTERING_WORLD", "PLAYER_TARGET_CHANGED", "PLAYER_REGEN_DISABLED",
            "PLAYER_REGEN_ENABLED", "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED", "UNIT_FACTION", "PLAYER_LOGOUT", "GROUP_ROSTER_UPDATE"}) do self:RegisterEvent(name) end
        TCS.isolationSources = {
            swing = pcall(self.RegisterEvent, self, "PLAYER_SWING"),
            sent = pcall(self.RegisterEvent, self, "UNIT_SPELLCAST_SENT"),
            cast = pcall(self.RegisterEvent, self, "UNIT_SPELLCAST_SUCCEEDED"),
        }
        local incoming = CreateFrame("Frame")
        TCS.incomingListener = incoming
        local ok = pcall(incoming.RegisterUnitEvent, incoming, "UNIT_COMBAT", "player")
        if not ok then counts.registrationErrors = counts.registrationErrors + 1 end
        incoming:SetScript("OnEvent", function(_, _, victim, outcome, flags, amount, school)
            pollElapsed = 1.0
            if not Token(victim) then TCS.playerHealth:Invalidate(); return end
            if victim ~= "player" then return end
            -- Health follows every player damage/heal event, including those
            -- received with no target selected. DPS attribution stays scoped.
            TCS.playerHealth:Event("player", outcome, amount)
            SyncTarget(false)
            if not TCS.current then return end
            local binding = fallback
            if not binding or not binding.record then return end
            if not CheckTap(binding.record) then return end
            local sample, reason = TCS.Normalize(outcome, flags, amount, school)
            if not sample then
                if reason == "restricted" then
                    counts.skipped = counts.skipped + 1; TCS.current.skipped = TCS.current.skipped + 1
                    if TCS.db.isolateStats then
                        TCS.history:RejectIsolated(TCS.current, EventMode(binding, GetTime(), Ending(binding)) == "closing")
                    end
                end
                return
            end
            local now = GetTime()
            TCS.current.lastCombatEvent = now
            local _, approximate, ending = Engagement(binding)
            if ending == "ignored-tap" then return end
            local mode = EventMode(binding, now, ending)
            if mode ~= "normal" then TCS.current.lastCombatEvent = nil end
            if mode == "ignore" then return end
            if mode == "normal" and not TCS.current.pendingStop then TCS.model:Start(TCS.current, now, approximate) end
            if ending and ending ~= "lost-aggro" and TCS.current.cacheFight then TCS.current.cacheFight.endKind = ending end
            TCS.model:Observe(TCS.current, "in", sample, mode == "closing")
            if TCS.db.isolateStats and sample.limited then TCS.history:RejectIsolated(TCS.current, mode == "closing") end
            if mode == "closing" then CachePrediction(TCS.current, now, true) end
            if sample.limited then counts.skipped = counts.skipped + 1 end
            counts.incoming = counts.incoming + 1
        end)
        pollElapsed = 0
        self:SetScript("OnUpdate", function(_, delta)
            pollElapsed = pollElapsed + delta
            local interval = NeedsFastPoll() and 0.1 or 1.0
            if pollElapsed < interval then return end
            pollElapsed = 0
            -- Poll syncs after resolving plates. Isolation also needs current
            -- target eligibility before Poll settles pending hits.
            if TCS.db.isolateStats then SyncTarget(false) end
            Poll()
        end)
        Bootstrap()
    elseif not initialized then return
    elseif event == "PLAYER_ENTERING_WORLD" then
        local combat, readable = TCS.Read(UnitAffectingCombat, "player")
        if readable and type(combat) == "boolean" then playerCombat = combat end
        TCS.playerHealth:Invalidate()
        TCS.playerHealth:Begin("player")
        Bootstrap()
    elseif event == "PLAYER_SWING" then
        if not TCS.db.isolateStats then return end
        local swingType = ...
        if not TCS.IsNumber(unit) or unit <= 0 or not TCS.IsNumber(swingType)
            or swingType < 0 or swingType > 2 or swingType ~= math.floor(swingType) then return end
        SyncTarget(false)
        if TCS.current then TCS.isolation:Action(TCS.current, swingType == 2 and "ranged" or "melee", GetTime()) end
    elseif event == "UNIT_SPELLCAST_SENT" then
        if not TCS.db.isolateStats or not TCS.IsPublic(unit) or unit ~= "player" then return end
        local targetName, castID, spellID = ...
        SyncTarget(false)
        TCS.isolation:Sent(TCS.current, targetName, castID, spellID, GetTime())
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        if not TCS.db.isolateStats or not TCS.IsPublic(unit) or unit ~= "player" then return end
        local castID, spellID = ...
        TCS.isolation:Succeeded(castID, spellID, GetTime())
    elseif event == "GROUP_ROSTER_UPDATE" then
        for _, record in pairs(TCS.model.records) do TCS.history:GuardIsolation(record) end
        TCS.RefreshUI()
    elseif event == "PLAYER_TARGET_CHANGED" then SyncTarget(true); Poll()
    elseif event == "UNIT_FACTION" then
        -- Tap credit changes can precede the next damage event. The payload
        -- is never inspected: polling only uses our known public unit tokens.
        Poll()
    elseif event == "NAME_PLATE_UNIT_ADDED" then pollElapsed = 1.0; AddPlate(unit)
    elseif event == "NAME_PLATE_UNIT_REMOVED" then RemovePlate(unit)
    elseif event == "PLAYER_REGEN_DISABLED" then playerCombat = true; Poll()
    elseif event == "PLAYER_REGEN_ENABLED" then
        playerCombat = false
        TCS.playerHealth:Refresh("player")
        for _, record in pairs(TCS.model.records) do
            for _, binding in pairs(bindings) do
                if binding.record == record then MobInfo(record, binding.unit); record.health:Refresh(binding.unit); Ending(binding) end
            end
            if fallback.record == record then MobInfo(record, "target"); record.health:Refresh("target"); Ending(fallback) end
            StopFight(record, GetTime())
            record.lastCombatEvent = nil
        end
        for _, binding in pairs(bindings) do binding.hadThreat = nil end
        if fallback then fallback.hadThreat = nil end
        TCS.model:Trim()
        TCS.RefreshUI()
    elseif event == "PLAYER_LOGOUT" then
        -- No more events can arrive after the UI is torn down. Settle the
        -- available signals now, then save completed deaths at their real time.
        if TCS.db.isolateStats then TCS.isolation:Update(GetTime(), true) end
        for _, record in pairs(TCS.model.records) do
            -- A reload is not a new fight. Save a death already observed,
            -- otherwise discard the unfinished sample rather than count it
            -- once now and again after the client resumes the same encounter.
            if record.cacheFight and record.cacheFight.endKind then StopFight(record, GetTime())
            else record.cacheFight = nil end
        end
    end
end)
