local _, _AMX = ...; local TCS = _AMX and _AMX.Module and _AMX.Module("TargetCombatStats") or _AMX
local Isolation = {}
Isolation.__index = Isolation
TCS.Isolation = Isolation

-- These are timing correlations, never proof of an attacker. Extra action
-- signals need not produce damage. Extra outcomes must not be attributed
-- greedily: retain only events present in every maximum one-to-one matching.
local BEFORE, MELEE, PROJECTILE = 0.15, 0.15, 0.85
local MAX_EVENTS, MAX_ACTIONS = 128, 64

function TCS.CanSaveIsolatedFight()
    -- Group history is deliberately quarantined even if a timing match looks
    -- plausible. Pets also make an otherwise solo damage stream ambiguous.
    local grouped = TCS.Read(IsInGroup)
    if type(grouped) ~= "boolean" then
        local members = TCS.Read(GetNumGroupMembers)
        if not TCS.IsNumber(members) or members < 0 then return false, "group status unavailable" end
        grouped = members > 0
    end
    if grouped then return false, "group fight" end
    local pet = TCS.Read(UnitExists, "pet")
    if type(pet) ~= "boolean" then return false, "pet status unavailable" end
    if pet then return false, "pet present" end
    return true
end

function Isolation.New(accept, reject)
    return setmetatable({actions = {}, pending = {}, sent = {}, accept = accept, reject = reject,
        matched = 0, rejected = 0, ambiguous = 0, swings = 0, casts = 0}, Isolation)
end

function Isolation:Reset()
    self.actions, self.pending, self.sent = {}, {}, {}
end

function Isolation:Rebind(old, replacement)
    for _, list in ipairs({self.actions, self.pending}) do
        for _, item in ipairs(list) do if item.record == old then item.record = replacement end end
    end
    for _, item in pairs(self.sent) do if item.record == old then item.record = replacement end end
end

function Isolation:Discard(record)
    for _, list in ipairs({self.actions, self.pending}) do
        for i = #list, 1, -1 do if list[i].record == record then table.remove(list, i) end end
    end
    for id, item in pairs(self.sent) do if item.record == record then self.sent[id] = nil end end
end

function Isolation:Action(record, kind, now)
    if not record or #self.actions >= MAX_ACTIONS then return end
    self.actions[#self.actions + 1] = {record = record, at = now,
        last = now + (kind == "melee" and MELEE or PROJECTILE), physical = kind == "melee"}
    if kind == "cast" then self.casts = self.casts + 1 else self.swings = self.swings + 1 end
end

function Isolation:Sent(record, targetName, castID, spellID, now)
    if not record or not TCS.IsPublic(targetName) or type(targetName) ~= "string"
        or not TCS.IsPublic(castID) or type(castID) ~= "string" or castID == ""
        or not TCS.IsNumber(spellID) or targetName ~= record.name then return end
    if TCS.Read(C_Spell and C_Spell.IsSpellHarmful, spellID) ~= true then return end
    -- Auto-attacks already have PLAYER_SWING; a second token for the same
    -- shot would prevent a one-to-one match.
    if TCS.Read(C_Spell and C_Spell.IsAutoAttackSpell, spellID) == true
        or TCS.Read(C_Spell and C_Spell.IsRangedAutoAttackSpell, spellID) == true then return end
    local count = 0
    for id, item in pairs(self.sent) do
        if now - item.at > 30 then self.sent[id] = nil else count = count + 1 end
    end
    if count >= MAX_ACTIONS then return end
    self.sent[castID] = {record = record, spellID = spellID, at = now}
end

function Isolation:Succeeded(castID, spellID, now)
    if not TCS.IsPublic(castID) or type(castID) ~= "string" or not TCS.IsNumber(spellID) then return end
    local cast = self.sent[castID]
    self.sent[castID] = nil
    if cast and cast.spellID == spellID and now - cast.at <= 30 then self:Action(cast.record, "cast", now) end
end

function Isolation:Queue(record, sample, now, closing)
    if #self.pending >= MAX_EVENTS then
        self.rejected = self.rejected + 1
        self.reject(record, "queue full", closing)
        return
    end
    self.pending[#self.pending + 1] = {record = record, sample = sample, at = now, closing = closing}
end

function Isolation:HasPending(record)
    for _, item in ipairs(self.pending) do if item.record == record then return true end end
    return false
end

local function Matches(action, item)
    return action.record == item.record and item.at >= action.at - BEFORE and item.at <= action.last
        and item.sample.school > 0 and (not action.physical or item.sample.school == 1)
end

local function RetainedEvents(allActions, actions, pending, events)
    local edges, assigned = {}, {}
    for _, ei in ipairs(events) do
        edges[ei] = {}
        for _, ai in ipairs(actions) do
            if Matches(allActions[ai], pending[ei]) then edges[ei][#edges[ei] + 1] = ai end
        end
    end
    -- Find a maximum assignment, allowing unused swing/cast signals. A
    -- harmful control ability, or a missing native outcome, must not cancel
    -- otherwise matchable damage simply because actions outnumber events.
    local function Assign(ei, visited)
        for _, ai in ipairs(edges[ei]) do
            if not visited[ai] then
                visited[ai] = true
                if not assigned[ai] or Assign(assigned[ai], visited) then assigned[ai] = ei; return true end
            end
        end
        return false
    end
    for _, ei in ipairs(events) do Assign(ei, {}) end
    local matched, optional, queue, reachedActions = {}, {}, {}, {}
    for _, ei in pairs(assigned) do matched[ei] = true end
    for _, ei in ipairs(events) do
        if not matched[ei] then optional[ei], queue[#queue + 1] = true, ei end
    end
    -- An alternating path from an unmatched event can swap which outcome
    -- gets a player's signal without changing the number of matches. Every
    -- reached outcome is therefore ambiguous. Unreached matched outcomes
    -- survive, even if another part of the component has extra party hits.
    local cursor = 1
    while cursor <= #queue do
        local ei = queue[cursor]
        cursor = cursor + 1
        for _, ai in ipairs(edges[ei]) do
            if not reachedActions[ai] then
                reachedActions[ai] = true
                local other = assigned[ai]
                if other and not optional[other] then optional[other], queue[#queue + 1] = true, other end
            end
        end
    end
    for ei in pairs(optional) do matched[ei] = nil end
    return matched
end

function Isolation:Update(now, final)
    local doneEvents, doneActions, visitedEvents, heldActions, decisions = {}, {}, {}, {}, {}
    for first, start in ipairs(self.pending) do
        if not visitedEvents[first] then
            local events, actions, seenEvents, seenActions = {first}, {}, {[first] = true}, {}
            local deadline, cursor = start.at + BEFORE, 1
            -- Build the connected action/outcome component. Waiting until all
            -- its action windows close also covers reversed native dispatch.
            while cursor <= #events do
                local item = self.pending[events[cursor]]
                cursor = cursor + 1
                for ai, action in ipairs(self.actions) do
                    if not doneActions[ai] and Matches(action, item) and not seenActions[ai] then
                        seenActions[ai], actions[#actions + 1] = true, ai
                        deadline = math.max(deadline, action.last + BEFORE)
                        for ei, candidate in ipairs(self.pending) do
                            if not doneEvents[ei] and not seenEvents[ei] and Matches(action, candidate) then
                                seenEvents[ei], events[#events + 1] = true, ei
                                deadline = math.max(deadline, candidate.at + BEFORE)
                            end
                        end
                    end
                end
            end
            for _, ei in ipairs(events) do visitedEvents[ei] = true end
            if final or now > deadline then
                local matched = RetainedEvents(self.actions, actions, self.pending, events)
                -- Preserve observation order for the two-largest-hit display.
                table.sort(events)
                for _, ei in ipairs(events) do
                    local item = self.pending[ei]
                    doneEvents[ei] = true
                    decisions[#decisions + 1] = {item = item, index = ei, matched = matched[ei],
                        reason = #actions > 0 and "ambiguous" or "unmatched"}
                end
                for _, ai in ipairs(actions) do doneActions[ai] = true end
            else
                for _, ai in ipairs(actions) do heldActions[ai] = true end
            end
        end
    end
    for i = #self.pending, 1, -1 do if doneEvents[i] then table.remove(self.pending, i) end end
    for i = #self.actions, 1, -1 do
        if doneActions[i] or not heldActions[i] and now > self.actions[i].last + BEFORE then table.remove(self.actions, i) end
    end
    for id, cast in pairs(self.sent) do if now - cast.at > 30 then self.sent[id] = nil end end
    -- Callbacks can cancel taps, discard queues, or rebind identities. Do that
    -- only after removing the snapshot's resolved indices.
    table.sort(decisions, function(a, b) return a.index < b.index end)
    for _, decision in ipairs(decisions) do
        local item = decision.item
        if decision.matched then
            self.matched = self.matched + 1
            self.accept(item.record, item.sample, item.closing)
        else
            self.rejected = self.rejected + 1
            if decision.reason == "ambiguous" then self.ambiguous = self.ambiguous + 1 end
            self.reject(item.record, decision.reason, item.closing)
        end
    end
end
