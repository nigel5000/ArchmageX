local _, _AMX = ...; local A = _AMX and _AMX.Module and _AMX.Module("AngryMobs") or _AMX
local function Public(v) return not (issecretvalue and issecretvalue(v)) end
local function Raw(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, a, b, c, d, e, f, g, h, i = pcall(fn, ...)
    if ok then return a, b, c, d, e, f, g, h, i end
end
local function Read(fn, ...)
    local v = Raw(fn, ...)
    if Public(v) then return v end
end
local function Number(v) return Public(v) and type(v) == "number" and v == v and math.abs(v) < math.huge end
A.Public, A.Raw, A.Read, A.Number = Public, Raw, Read, Number
A.plates, A.roster, A.ranges = {}, {}, {}
A.remembered, A.killed = {}, {}
A.spellsDirty = true
local MEMORY_LIMIT = 128

function A:ClearTrackingMemory()
    self.remembered, self.killed = {}, {}
end

function A:RecordKill(guid)
    if Public(guid) and type(guid) == "string" and self.remembered[guid] then
        self.remembered[guid] = nil
        self.killed[guid] = GetTime() + 3
        self.nextScan = 0
    end
end

function A:RebuildSpellRanges()
    local byYards, seen = {}, {}
    local spell, book = C_Spell, C_SpellBook
    local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player
    local spellType = Enum and Enum.SpellBookItemType and Enum.SpellBookItemType.Spell
    local function Add(id, lo, hi, slot)
        if not Number(id) or seen[id] or not Number(hi) or hi <= 0 or hi > 200 then return end
        seen[id] = true
        local band = byYards[hi]
        if not band then band = { yards = hi, spells = {} }; byYards[hi] = band end
        band.spells[#band.spells + 1] = { id = id, slot = slot, zeroMin = Number(lo) and lo == 0 }
    end
    if book and bank ~= nil and spell and spell.GetSpellInfo and book.GetSpellBookItemInfo then
        local n = Read(book.GetNumSpellBookSkillLines) or 0
        for tab = 1, n do
            local info = Read(book.GetSpellBookSkillLineInfo, tab)
            if type(info) == "table" and Number(info.itemIndexOffset) and Number(info.numSpellBookItems) then
                for slot = info.itemIndexOffset + 1, info.itemIndexOffset + info.numSpellBookItems do
                    local entry = Read(book.GetSpellBookItemInfo, slot, bank)
                    if type(entry) == "table" and Public(entry.isPassive) and not entry.isPassive
                        and Public(entry.isOffSpec) and not entry.isOffSpec
                        and (not spellType or (Public(entry.itemType) and entry.itemType == spellType)) then
                        local id = entry.spellID
                        if Public(id) and id == nil then id = entry.actionID end
                        if Number(id) and not seen[id] and (Read(spell.IsSpellHarmful, id) == true
                            or Read(book.IsSpellBookItemHarmful, slot, bank) == true) then
                            local data = Read(spell.GetSpellInfo, id)
                            if type(data) == "table" then Add(id, data.minRange, data.maxRange, slot) end
                        end
                    end
                end
            end
        end
    elseif GetNumSpellTabs and GetSpellTabInfo and GetSpellBookItemInfo then
        for tab = 1, Read(GetNumSpellTabs) or 0 do
            local _, _, offset, count = Raw(GetSpellTabInfo, tab)
            if Number(offset) and Number(count) then
                for slot = offset + 1, offset + count do
                    local kind, id = Raw(GetSpellBookItemInfo, slot, BOOKTYPE_SPELL or "spell")
                    if Public(kind) and kind == "SPELL" and Number(id) and not seen[id]
                        and Read(IsHarmfulSpell, slot, BOOKTYPE_SPELL or "spell") == true then
                        local name, _, _, _, _, lo, hi = Raw(GetSpellInfo, id)
                        if Public(name) and type(name) == "string" then Add(id, lo, hi) end
                    end
                end
            end
        end
    end
    local ranges = {}
    for _, band in pairs(byYards) do
        table.sort(band.spells, function(a, b)
            if a.zeroMin ~= b.zeroMin then return a.zeroMin end
            return a.id > b.id
        end)
        ranges[#ranges + 1] = band
    end
    table.sort(ranges, function(a, b) return a.yards < b.yards end)
    self.ranges, self.spellsDirty = ranges, false
end

local function SpellInRange(id, unit, slot)
    local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player
    local bookCheck = C_SpellBook and C_SpellBook.IsSpellBookItemInRange
    if slot and bank ~= nil then
        local v = Read(bookCheck, slot, bank, unit)
        if v == true or v == false then return v end
    end
    local v = Read(C_Spell and C_Spell.IsSpellInRange, id, unit)
    if v == true or v == false then return v end
    if C_Spell and C_Spell.IsSpellInRange then return end
    local name = Read(GetSpellInfo, id)
    if type(name) ~= "string" then return end
    v = Read(IsSpellInRange, name, unit)
    if v == 1 then return true elseif v == 0 then return false end
end

local function Yards(n)
    if n == math.floor(n) then return tostring(n) end
    return (("%.2f"):format(n):gsub("0+$", ""):gsub("%.$", ""))
end
function A:RangeFor(aliases, probe)
    local lower, upper
    probe = probe or SpellInRange
    -- Descending order allows closer positive answers to discard incompatible
    -- negatives. A negative on a minimum-range spell cannot prove "farther".
    for i = #self.ranges, 1, -1 do
        local band, pass, fail = self.ranges[i], false, false
        for j = 1, math.min(#band.spells, 3) do
            local spell = band.spells[j]
            for k = 1, math.min(#aliases, 4) do
                local result = probe(spell.id, aliases[k], spell.slot)
                if result == true then pass = true; break end
                if result == false then
                    if spell.zeroMin then fail = true end
                    break
                end
            end
            if pass then break end
        end
        if pass then
            upper = band.yards
            if lower and lower >= upper then lower = nil end
        elseif fail and (not upper or band.yards < upper) and (not lower or band.yards > lower) then
            lower = band.yards
        end
    end
    if lower and upper then
        if lower == math.floor(lower) and upper == math.floor(upper) then
            return Yards(lower + 1) .. "–" .. Yards(upper) .. " yd"
        end
        return ">" .. Yards(lower) .. "–" .. Yards(upper) .. " yd"
    end
    if upper then return "≤" .. Yards(upper) .. " yd" end
    if lower then return ">" .. Yards(lower) .. " yd" end
    return "—"
end

function A:SeedNameplates()
    local plates = Read(C_NamePlate and C_NamePlate.GetNamePlates)
    if type(plates) ~= "table" then return end
    local function Token(frame)
        if not frame or (frame.IsForbidden and frame:IsForbidden()) then return end
        local token = frame.namePlateUnitToken
        if Public(token) and token == nil and type(frame.GetUnit) == "function" then return frame:GetUnit() end
        return token
    end
    for _, frame in ipairs(plates) do
        local unit = Read(Token, frame)
        if type(unit) == "string" and unit:match("^nameplate%d+$") then self.plates[unit] = true end
    end
end

function A:RebuildRoster()
    local roster = { "player" }
    if Read(IsInRaid) == true then
        local n = Read(GetNumGroupMembers) or 0
        for i = 1, math.min(n, 40) do
            local u = "raid" .. i
            if Read(UnitIsUnit, "player", u) ~= true then roster[#roster + 1] = u end
        end
    else
        local n = Read(GetNumSubgroupMembers) or 0
        for i = 1, math.min(n, 4) do roster[#roster + 1] = "party" .. i end
    end
    self.roster = roster
end

local function Guid(unit)
    local id = Read(UnitGUID, unit)
    if type(id) == "string" and id ~= "" then return id end
end
function A:HealthTokenKey(unit)
    if not unit or not (self.plates[unit] or unit == "target" or unit == "focus" or unit == "player"
        or unit:match("^party%d+$") or unit:match("^raid%d+$")) then return end
    local generation = self.healthTokens[unit] or 0
    self.healthTokens[unit] = generation
    return "unit:" .. unit .. ":" .. generation
end
A.healthTokens = {}
function A:InvalidateHealthToken(unit)
    self.healthTokens[unit] = (self.healthTokens[unit] or 0) + 1
end

-- A target-of-unit is stable only until its owner (or the owner's target)
-- changes. The readable owner token and our event generation provide a
-- lifespan even when the victim GUID is unavailable.
function A:TargetHealthTokenKey(unit)
    if not unit then return end
    local direct = self:HealthTokenKey(unit)
    if direct then return direct end
    local owner = unit:match("^(.+)target$")
    if not owner then return end
    local ownerKey = self:TargetHealthTokenKey(owner)
    if not ownerKey then return end
    local generation = self.healthTokens[unit] or 0
    self.healthTokens[unit] = generation
    return ownerKey .. ":target:" .. generation
end

function A:HealthTargetChanged(unit)
    local function Invalidate(owner)
        local target = owner .. "target"
        if self.healthTokens[target] ~= nil then self:InvalidateHealthToken(target) end
    end
    Invalidate(unit)
    -- The target change may be delivered on a different alias than the
    -- one the row uses for its victim health.
    for _, item in ipairs(self.list or {}) do
        for _, alias in ipairs(item.aliases or {}) do
            if alias == unit then
                for _, other in ipairs(item.aliases) do
                    if other ~= unit then Invalidate(other) end
                end
                break
            end
        end
    end
end

local function IsEnemy(unit)
    if Read(UnitExists, unit) ~= true or Read(UnitIsDeadOrGhost, unit) == true then return false end
    local canAttack = Read(UnitCanAttack, "player", unit)
    if canAttack ~= true then return false end
    local reaction = Read(UnitReaction, "player", unit)
    -- Neutral mobs can be attackable and do become angry; reject friendly units.
    return not Number(reaction) or reaction <= 4
end
function A:MatchesLiveUnit(item, unit)
    return item and not item.stale and type(item.guid) == "string"
        and Guid(unit) == item.guid and IsEnemy(unit)
end
local function Threat(member, unit)
    local value = Read(UnitThreatSituation, member, unit)
    return Number(value) and value >= 0
end
local function CandidateTarget(aliases, group)
    local first, confirmed
    for _, unit in ipairs(aliases) do
        local target = unit .. "target"
        if Read(UnitExists, target) == true then
            first = first or target
            local id = Guid(target)
            local member = id and group.byGuid[id]
            if not member then
                for _, entry in ipairs(group.members) do
                    if (not id or not entry.guid) and Read(UnitIsUnit, target, entry.unit) == true then
                        member = entry
                        break
                    end
                end
            end
            if member then confirmed = member; first = target; break end
        end
    end
    return first, confirmed
end

local function Remember(previous, item, now)
    local unit = item.unit
    local name = Read(UnitName, unit)
    if type(name) ~= "string" or name == "" then return previous end
    local hp, cap = Read(UnitHealth, unit), Read(UnitHealthMax, unit)
    if not Number(hp) or not Number(cap) or cap <= 0 then hp, cap = nil, nil end
    return {
        key = item.guid, guid = item.guid, stale = true, name = name,
        classification = Read(UnitClassification, unit), level = Read(UnitLevel, unit),
        health = hp, maxHealth = cap, seenAt = now,
    }
end

-- Only use an explicit hostile target of a fighting roster member, and
-- require the mob's own combat flag. An ally merely targeting an idle mob
-- is not evidence of engagement.
function A:GroupHasCombat()
    for _, unit in ipairs(self.roster) do
        if unit ~= "player" and Read(UnitAffectingCombat, unit) == true then return true end
    end
    return false
end

local function ReadablePlate(unit)
    local plate = Read(C_NamePlate and C_NamePlate.GetNamePlateForUnit, unit)
    if type(plate) == "table" and (not plate.IsForbidden or Read(plate.IsForbidden, plate) == false) then
        return plate
    end
end

-- Fallback rows represent a possible enemy. Use readable identity to
-- establish that an inferred row is separate before counting it alongside
-- another row. Public name/level differences can rule out overlap; matching
-- names or health never identify an enemy.
local function PossibleOverlap(a, b)
    if a.guid and b.guid then return a.guid == b.guid end
    if a.plate and b.plate and a.unit ~= b.unit then return false end
    local same = Read(UnitIsUnit, a.unit, b.unit)
    if same ~= nil then return same == true end
    if not a.identityHint then
        a.identityHint = {name = Read(UnitName, a.unit), level = Read(UnitLevel, a.unit)}
    end
    if not b.identityHint then
        b.identityHint = {name = Read(UnitName, b.unit), level = Read(UnitLevel, b.unit)}
    end
    local x, y = a.identityHint, b.identityHint
    if type(x.name) == "string" and x.name ~= "" and type(y.name) == "string" and y.name ~= ""
        and x.name ~= y.name then return false end
    if Number(x.level) and x.level > 0 and Number(y.level) and y.level > 0
        and x.level ~= y.level then return false end
    return true
end

function A:Snapshot(now)
    now = now or GetTime()
    local memory, killed = self.remembered, self.killed
    for id, untilTime in pairs(killed) do if now >= untilTime then killed[id] = nil end end
    local group = {
        members = {}, byGuid = {}, fighting = self.inCombat == true,
        grouped = #self.roster > 1 or Read(IsInGroup) == true,
    }
    for _, u in ipairs(self.roster) do
        if Read(UnitExists, u) == true then
            local member = { unit = u, guid = Guid(u), combat = Read(UnitAffectingCombat, u) }
            group.members[#group.members + 1] = member
            if member.guid then group.byGuid[member.guid] = member end
            if member.combat == true then
                group.fighting = true
                if u ~= "player" then group.allyFighting = true end
            end
        end
    end

    local tokens, seenTokens, fightingTargets = {}, {}, {}
    local function AddToken(u, plate)
        if not seenTokens[u] then
            seenTokens[u] = true
            tokens[#tokens + 1] = { unit = u, plate = plate }
        end
    end
    local orderedPlates = {}
    for unit in pairs(self.plates) do orderedPlates[#orderedPlates + 1] = unit end
    table.sort(orderedPlates)
    for _, unit in ipairs(orderedPlates) do AddToken(unit, true) end
    AddToken("target"); AddToken("focus"); AddToken("pettarget")
    AddToken("targettarget"); AddToken("focustarget")
    AddToken("mouseover"); AddToken("softenemy")
    for i = 1, 8 do AddToken("boss" .. i) end
    for _, member in ipairs(group.members) do
        if member.unit ~= "player" then
            local target = member.unit .. "target"
            AddToken(target)
            if member.combat == true and Read(UnitAffectingCombat, target) == true then
                fightingTargets[target] = true
            end
        end
    end

    local hasFightingTargets = next(fightingTargets) ~= nil
    local inInstance, instanceType
    if group.allyFighting then inInstance, instanceType = Raw(IsInInstance) end
    local inferPack = Public(inInstance) and inInstance == true and Public(instanceType)
        and (instanceType == "party" or instanceType == "raid")
    local candidates, byGUID, withoutGUID, byPlate = {}, {}, {}, {}
    local plateLookup = {}
    local function Plate(unit)
        if plateLookup[unit] == nil then plateLookup[unit] = ReadablePlate(unit) or false end
        return plateLookup[unit]
    end
    local function AddCandidate(unit, plate)
        if IsEnemy(unit) then
            local id = Guid(unit)
            if id and killed[id] then return end
            local item, ambiguous = id and byGUID[id], false
            local groupTarget = fightingTargets[unit] == true
            local nameplate
            if not id or groupTarget or (plate and hasFightingTargets) then
                nameplate = Plate(unit)
                if not item and nameplate then item = byPlate[nameplate] end
                -- Public GUIDs take precedence over a plate identity.
                if item and id and item.guid and item.guid ~= id then item = nil end
            end
            if not item then
                -- Nameplates are unique slots. Alias tokens must be positively
                -- distinguished from a plate when the usual GUID key is hidden.
                local pool = id and withoutGUID or candidates
                for _, other in ipairs(pool) do
                    if not plate or not other.plate then
                        local same = Read(UnitIsUnit, unit, other.unit)
                        if same == true then item = other; break end
                        if same ~= false then ambiguous = true end
                    end
                end
            end
            if item then
                if nameplate then byPlate[nameplate] = item end
                item.groupTarget = item.groupTarget or groupTarget
                item.aliases[#item.aliases + 1] = unit
                if id then
                    byGUID[id] = item
                    item.guid, item.key = id, id
                end
            elseif not ambiguous or groupTarget then
                -- If the client hides equality, keep the explicit fighting
                -- ally's target rather than drop it because another unit
                -- might be the same one.
                item = { key = id or unit, guid = id, unit = unit, aliases = { unit },
                    plate = plate, groupTarget = groupTarget, ambiguousAlias = ambiguous }
                if nameplate then byPlate[nameplate] = item end
                candidates[#candidates + 1] = item
                if id then byGUID[id] = item else withoutGUID[#withoutGUID + 1] = item end
            end
        elseif Read(UnitExists, unit) == true and Read(UnitIsDeadOrGhost, unit) == true then
            local id = Guid(unit)
            if id then memory[id] = nil end
        end
    end
    for _, token in ipairs(tokens) do AddCandidate(token.unit, token.plate) end
    -- A GUID is an identity, not a usable unit token. Ask the client whether
    -- it still has another reference and verify that it hasn't been recycled.
    if group.fighting then
        for id in pairs(memory) do
            if not byGUID[id] then
                local token = Read(UnitTokenFromGUID, id)
                if type(token) == "string" and not seenTokens[token] and Guid(token) == id then
                    seenTokens[token] = true
                    AddCandidate(token, self.plates[token])
                end
            end
        end
    end

    local results, aliases, inferred, pack, live = {}, {}, {}, {}, {}
    local function Keep(item)
        results[#results + 1] = item
        if item.guid then
            live[item.guid] = true
            if not item.groupTargetOnly and not item.pullCandidate and group.fighting then
                memory[item.guid] = Remember(memory[item.guid], item, now)
            end
        end
    end
    for _, item in ipairs(candidates) do
        local unit = item.unit
        local combat = Read(UnitAffectingCombat, unit)
        local target, targetMember = CandidateTarget(item.aliases, group)
        local engaged = targetMember and combat ~= false and (combat == true or targetMember.combat == true)
        if not engaged then
            for _, alias in ipairs(item.aliases) do
                if Threat("player", alias) then engaged = true; break end
            end
        end
        if not engaged and combat ~= false then
            for _, member in ipairs(group.members) do
                if member.unit ~= "player" and member.combat ~= false then
                    for _, alias in ipairs(item.aliases) do
                        if Threat(member.unit, alias) then engaged = true; break end
                    end
                    if engaged then break end
                end
            end
        end
        local groupTargetOnly = not engaged and item.groupTarget and combat ~= false
        -- Inside a PvE instance, visible fighting nameplates are plausible
        -- pack members. Only use them when another row anchors the pull.
        local pullCandidate = inferPack and not engaged and not groupTargetOnly and item.plate
            and combat == true and Read(UnitIsTapDenied, unit) ~= true
        if engaged or groupTargetOnly or pullCandidate then
            item.groupTargetOnly, item.pullCandidate = groupTargetOnly, pullCandidate
            item.healthToken = self:HealthTokenKey(unit)
            item.target = target
            if target then
                item.targetGUID = Guid(target)
                item.healthTarget = targetMember and targetMember.unit or target
                item.targetHealthToken = self:TargetHealthTokenKey(item.healthTarget)
            end
            if group.grouped and targetMember then
                -- Query the verified group token, not a possibly restricted
                -- target-of-target token. Cache the assignment for this scan.
                if not targetMember.role then
                    targetMember.role = Read(UnitGroupRolesAssigned, targetMember.unit) or "NONE"
                end
                item.targetRole = targetMember.role
            end
            if pullCandidate then pack[#pack + 1] = item
            elseif not engaged then inferred[#inferred + 1] = item
            elseif item.ambiguousAlias then aliases[#aliases + 1] = item
            else Keep(item) end
        elseif item.guid and item.plate and combat == false then
            -- A visible, idle mob is observable evidence that it reset. Don't
            -- infer this solely from a missing or distant target reference.
            memory[item.guid] = nil
        end
    end
    -- Confirmed units are collected first. A party target can be retained
    -- before the pull is confirmed, but it must not remain as another row
    -- once a possibly identical confirmed unit is already on screen.
    local function KeepSeparate(items)
        for _, item in ipairs(items) do
            local overlaps = false
            for _, other in ipairs(results) do
                if PossibleOverlap(item, other) then overlaps = true; break end
            end
            if not overlaps then Keep(item) end
        end
    end
    -- Prefer concrete nameplate rows to unresolved aliases. Even before
    -- the player attacks, each separate nameplate can represent one mob.
    if #results > 0 or #aliases > 0 or #inferred > 0 then KeepSeparate(pack) end
    KeepSeparate(aliases)
    KeepSeparate(inferred)
    if group.fighting then
        local remembered = {}
        for _, item in pairs(memory) do remembered[#remembered + 1] = item end
        if #remembered > MEMORY_LIMIT then
            table.sort(remembered, function(a, b)
                if live[a.guid] ~= live[b.guid] then return live[a.guid] == true end
                if a.seenAt ~= b.seenAt then return a.seenAt > b.seenAt end
                return a.guid < b.guid
            end)
        end
        for i, item in ipairs(remembered) do
            if i > MEMORY_LIMIT then memory[item.guid] = nil
            elseif not live[item.guid] then results[#results + 1] = item end
        end
    else
        self.remembered = {}
    end
    return results
end
