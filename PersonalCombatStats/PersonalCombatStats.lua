local addonName, PCS = ...
local bindings, records, pending, casts = {}, {}, {}, {}
local ready, playerCombat, targetSerial, epoch = false, false, 0, 0
local lastReason, elapsed, nextRecordCleanup = nil, 0, 0
local counts = {events=0, filtered=0, registrations=0}
local spellBuckets = {}
local recordSerial = 0
local killedGUIDs, killedOrder, revivePending = {}, {}, true
local killReceipts={}
local killMatchWindow=1.5
local seenCastIDs, castIDOrder = {}, {}
PCS.lifeEvents = {}
PCS.bindings, PCS.counts = bindings, counts

local function Now() return GetTime() end
local function Say(text)
    DEFAULT_CHAT_FRAME:AddMessage("|cff80c8ffPersonal Combat Stats:|r " .. text)
end
PCS.Say = Say

local function RecordSpellCast(castID, spellID)
    -- This is the player's successful activation event, not an inferred hit.
    -- Readable cast IDs suppress duplicate notifications. Restricted metadata
    -- need not be inspected to count an event with a readable player token.
    if PCS.Public(castID) and type(castID) == "string" and castID ~= "" then
        if seenCastIDs[castID] then PCS.Trace("CAST_SKIP", "duplicate success"); return end
        if #castIDOrder >= 512 then seenCastIDs[table.remove(castIDOrder,1)] = nil end
        seenCastIDs[castID] = true
        castIDOrder[#castIDOrder+1] = castID
    end
    PCS.db.spellsCast = PCS.db.spellsCast+1
    PCS.HistoryCounter("spellsCast",1)
    if PCS.CatalogCast then PCS.CatalogCast(spellID,castID) end
    PCS.Trace("SPELLS_CAST", PCS.db.spellsCast, spellID)
end

local function Token(unit)
    return PCS.Public(unit) and type(unit) == "string" and
        (unit == "target" or unit:match("^nameplate%d+$"))
end

local function GUID(unit)
    local guid = PCS.Read(UnitGUID, unit)
    if type(guid) == "string" and guid ~= "" then return guid end
end

local function RecordDeath()
    local life = PCS.life
    if life.dead then return end
    life.deaths, life.dead = life.deaths+1, true
    local context=PCS.HistoryContext()
    PCS.HistoryCounter("deaths",1,context)
    if PCS.CatalogDeath then PCS.CatalogDeath() end
    revivePending = false
    PCS.Trace("PLAYER_DEATH", life.deaths, "kills retained", life.kills)
end

local function SyncLife(revive)
    if revive then revivePending = true end
    local dead = PCS.Read(UnitIsDeadOrGhost, "player")
    local alive = dead==false
    if not alive and dead==nil and type(UnitIsDeadOrGhost)=="function" then
        local ok,value=pcall(UnitIsDeadOrGhost,"player")
        alive=ok and PCS.Public(value) and value==nil
    end
    if dead == true then RecordDeath()
    elseif alive and revivePending then
        PCS.life.dead, revivePending = false, false
    end
end

local function KillName(name)
    if not PCS.CatalogText(name) then return end
    name=name:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
    name=name:gsub("|H[^|]+|h%[(.-)%]|h","%1"):gsub("|H[^|]+|h(.-)|h","%1")
    return PCS.LevelMilestoneName(name)
end

local function MatchKillReceipt(name,at,session,fromXP)
    local received=Now()
    local exact,closest,unknown,nearest
    -- Only pair one-to-one. A single readable blow cannot absorb several
    -- kill awards from a pull. Prefer a name match over timing alone.
    for i=#killReceipts,1,-1 do
        if received-killReceipts[i].received>5 then table.remove(killReceipts,i) end
    end
    for i,receipt in ipairs(killReceipts) do
        local delta=math.abs(receipt.at-at)
        if receipt.xp~=fromXP and delta<=killMatchWindow and
            (receipt.session==session or name and name==receipt.name and delta<=.25) then
            if name and receipt.name then
                if receipt.name==name and (not closest or delta<closest) then exact,closest=i,delta end
            elseif not nearest or delta<nearest then unknown,nearest=i,delta end
        end
    end
    local matched=exact or unknown
    if matched then table.remove(killReceipts,matched);return true end
    if #killReceipts>=128 then table.remove(killReceipts,1) end
    killReceipts[#killReceipts+1]={name=name,at=at,session=session,xp=fromXP,received=received}
end

local function CreditKill(context,source,name)
    local live=context.session==PCS.history.liveID
    if live then PCS.life.kills=PCS.life.kills+1 end
    PCS.HistoryCounter("kills",1,context)
    PCS.ArchiveEvent("kill_credit",context,source,name)
    PCS.Trace("KILL_CREDIT",source,name,context.level,live and PCS.life.kills or "archived session")
end

function PCS.RecordConfirmedXPKill(name,noticeAt,awardAt,session,level,party)
    if not PCS.history then return end
    name=KillName(name)
    if not MatchKillReceipt(name,noticeAt,session,true) then
        CreditKill({session=session,level=level,party=party},"kill XP",name)
    else PCS.Trace("KILL_MATCHED","kill XP and killing blow",name,awardAt) end
end

local function OwnKill(attacker, victim)
    SyncLife()
    if PCS.CatalogPartyKill then PCS.CatalogPartyKill(attacker,victim) end
    local player = GUID("player")
    if not player or not PCS.Public(attacker) or type(attacker) ~= "string" or
        not PCS.Public(victim) or type(victim) ~= "string" or victim == "" then
        PCS.Trace("KILL_SKIP", "identity unavailable"); return
    end
    if attacker ~= player or victim == player then
        PCS.Trace("KILL_SKIP", "not your killing blow"); return
    end
    local at=Now()
    if killedGUIDs[victim] and at-killedGUIDs[victim]<2 then PCS.Trace("KILL_SKIP", "duplicate victim"); return end
    if #killedOrder>=512 then
        local first=table.remove(killedOrder,1)
        if killedGUIDs[first[1]]==first[2] then killedGUIDs[first[1]]=nil end
    end
    killedGUIDs[victim]=at
    killedOrder[#killedOrder+1]={victim,at}
    local context=PCS.HistoryContext()
    local name=KillName(PCS.CatalogKillVictimName(victim))
    local npc=victim:sub(1,9)=="Creature-" or victim:sub(1,8)=="Vehicle-"
    if not npc or not MatchKillReceipt(name,at,context.session,false) then CreditKill(context,"killing blow",name)
    else PCS.Trace("KILL_MATCHED","killing blow and kill XP",name,at) end
    if PCS.CatalogKill then PCS.CatalogKill(victim) end
    PCS.SampleExperienceRate()
    PCS.Trace("PLAYER_KILL", PCS.life.kills, "since Reset")
end

local function Plate(unit)
    local frame = PCS.Read(C_NamePlate and C_NamePlate.GetNamePlateForUnit, unit)
    if frame and PCS.Read(frame.IsForbidden, frame) == false then return frame end
end

local function Grouped()
    return PCS.GroupState()
end

function PCS.UpdateSafety()
    if not ready then return "Starting" end
    local reason
    local grouped, pet = Grouped(), PCS.Read(UnitExists, "pet")
    if PCS.db.paused then reason = "Paused"
    elseif grouped == true then reason = "Paused: in a group"
    elseif grouped == nil then reason = "Paused: group state unavailable"
    elseif pet == true then reason = "Paused: pet active"
    elseif pet ~= false then reason = "Paused: pet state unavailable" end
    if reason ~= lastReason then
        PCS.Trace("SAFETY", lastReason, reason)
        -- No queued outcome may leak across a safety-mode change.
        for _, entry in ipairs(pending) do
            if entry.allowed and entry.hostile then PCS.MarkOutgoingGap("Queued outcomes were dropped during a tracking-mode change.",entry.at) end
        end
        pending, casts, epoch = {}, {}, epoch + 1
        for _, record in pairs(records) do record.actionAt, record.signals = nil, nil end
        lastReason = reason
    end
    PCS.status = reason=="Paused: in a group" and "Tracking party/raid contributions; solo sampling paused" or reason or "Tracking"
    PCS.SyncSafety(reason,playerCombat or PCS.Read(UnitAffectingCombat,"player")==true)
    return reason
end

local function Refresh(unit, changed)
    local binding = bindings[unit]
    if not binding then return end
    if changed and unit == "target" then targetSerial = targetSerial + 1 end
    if PCS.Read(UnitExists, unit) ~= true then binding.record = nil; return end
    local guid, frame = GUID(unit), Plate(unit)
    if unit ~= "target" and not frame then binding.record = nil; return end
    local key = guid or frame or (unit == "target" and "target:" .. targetSerial)
    if not key then binding.record = nil; return end
    local record = records[key]
    if not record or binding.record ~= record then
        -- A public UnitIsUnit result can still resolve aliases when just one
        -- unit token hides its GUID or nameplate frame. Resolve on binding changes.
        for otherUnit, other in pairs(bindings) do
            if otherUnit ~= unit and other.active and other.record and
                PCS.Read(UnitIsUnit, unit, otherUnit) == true then
                record = other.record; break
            end
        end
    end
    if not record then
        recordSerial = recordSerial+1
        record = {key=key, guid=guid, frame=frame, lastAt=Now(), traceID=recordSerial}
    end
    records[key] = record
    binding.record = record
end

local function Canonical(binding)
    local record = binding.record
    if not record then return false end
    local current = record.canonical and bindings[record.canonical]
    if current and current~=binding and current.active and current.record==record then
        -- The other alias may have changed while idle. Check it before
        -- suppressing a first hit on this listener.
        Refresh(current.unit)
    end
    if current and current.active and current.record == record then
        return current == binding
    end
    record.canonical = binding.unit
    return true
end

local function Eligibility(record, entry, party)
    if party and entry.allowed and entry.hostile and entry.partyEngaged then return true end
    local seen, allowed, hostile, engaged, selected = false, false, false, false, false
    local inCombat = playerCombat or PCS.Read(UnitAffectingCombat, "player") == true
    for unit, binding in pairs(bindings) do
        if binding.active and binding.record == record and PCS.Read(UnitExists, unit) == true then
            seen = true
            local denied = PCS.Read(UnitIsTapDenied, unit)
            if denied == true then return false, "foreign tap" end
            if denied == false then allowed = true end
            if PCS.Read(UnitCanAttack, "player", unit) == true then hostile = true end
            local threat = PCS.Read(UnitThreatSituation, "player", unit)
            if PCS.Number(threat) and threat >= 0 and inCombat then engaged = true end
            if party and PCS.Read(UnitAffectingCombat,unit)==true then engaged=true end
            if unit == "target" then selected = true end
        end
    end
    local action = record.actionAt and entry.at >= record.actionAt - 0.25 and
        entry.at - record.actionAt <= 1.5
    for _, signal in ipairs(record.signals or {}) do
        if signal.spell and entry.at >= signal.at - 0.15 and entry.at <= signal.at + 3 then
            action = true; break
        end
    end
    if not seen then
        -- An opening killing blow can remove the plate before delayed flags
        -- settle. Only retain a captured allowed enemy with an own-action signal.
        if entry.allowed and entry.hostile and action then return true end
        return false, "no visible binding or retained own opening action"
    end
    if not allowed then return false, "tap state unavailable" end
    if not hostile then return false, "not hostile" end
    if engaged or selected and inCombat or action then return true end
    return false, "not engaged and no recent own action"
end

local function OnCombat(binding, unit, event, flags, amount, school)
    if not ready then return end
    PCS.Trace("UNIT_COMBAT", unit, event, flags, amount, school)
    if not binding.active or not Token(unit) or unit ~= binding.unit then
        PCS.Trace("DROP", "inactive or mismatched listener"); return
    end
    local safety=PCS.UpdateSafety()
    local party=PCS.PartyTracking()
    if safety then
        if PCS.Read(UnitIsTapDenied,unit)==false and PCS.Read(UnitCanAttack,"player",unit)==true then
            PCS.MarkOutgoingGap(PCS.status.."; an outcome was skipped.")
        end
        PCS.Trace("DROP", PCS.status)
        counts.filtered = counts.filtered + 1
        if not party then
            if PCS.Read(UnitIsTapDenied,unit)==false and PCS.Read(UnitCanAttack,"player",unit)==true then PCS.PartySkipped() end
            return
        end
    end
    if party and (PCS.Read(UnitIsTapDenied,unit)==true or PCS.Read(UnitCanAttack,"player",unit)==false) then return end
    Refresh(unit)
    if not Canonical(binding) then
        local r = binding.record
        PCS.Trace("DROP", "alias or unavailable record", unit, r and r.traceID, r and r.canonical)
        return
    end
    -- Without a public GUID/plate identity, use only the target listener.
    -- Do not guess whether an unidentified nameplate is a duplicate target.
    if unit ~= "target" and not binding.record.guid and PCS.Read(UnitExists, "target") == true then
        local target = bindings.target and bindings.target.record
        if target ~= binding.record and PCS.Read(UnitIsUnit, unit, "target") ~= false then
            PCS.Trace("DROP", "ambiguous target/nameplate identity", unit, binding.record.traceID); return
        end
    end
    local sample, reason = PCS.Normalize(event, flags, amount, school)
    if not sample then
        if party then
            if reason and PCS.Read(UnitIsTapDenied,unit)==false and PCS.Read(UnitCanAttack,"player",unit)==true then
                PCS.PartyGap("A group combat outcome was restricted and could not be read.",PCS.HistoryContext())
            end
            return
        end
        PCS.Trace("DROP", "normalization", reason or "unsupported outcome")
        if reason then
            PCS.stats.skipped = PCS.stats.skipped + 1
            PCS.HistoryCounter("skipped",1)
            if PCS.Read(UnitIsTapDenied,unit)==false and PCS.Read(UnitCanAttack,"player",unit)==true then
                PCS.MarkOutgoingGap("A restricted combat outcome could not be read.")
            end
        end
        return
    end
    counts.events = counts.events + 1
    -- Capture the origin before the eligibility queue commits the outcome.
    local now,record=Now(),binding.record
    local context=PCS.CaptureEventHistoryContext(PCS.HistoryContext(now))
    if context.eventStamp and record.guid then
        local creature=record.guid:match("^Creature%-[^-]+%-[^-]+%-[^-]+%-[^-]+%-(%d+)%-")
            or record.guid:match("^Vehicle%-[^-]+%-[^-]+%-[^-]+%-[^-]+%-(%d+)%-")
        context.creatureID=tonumber(creature)
        if creature then context.creatureName=PCS.Read(UnitName,unit) end
    end
    if party then
        record.lastAt=now
        context.targetGUID=record.guid
        PCS.QueuePartySample({record=record,sample=sample,at=now,history=context,
            allowed=PCS.Read(UnitIsTapDenied,unit)==false,hostile=PCS.Read(UnitCanAttack,"player",unit)==true,
            partyEngaged=playerCombat or PCS.Read(UnitAffectingCombat,"player")==true or PCS.Read(UnitAffectingCombat,unit)==true})
        return
    end
    if #pending >= 512 then
        PCS.Trace("DROP", "pending queue full")
        PCS.MarkOutgoingGap("Combat outcome queue overflowed.")
        PCS.stats.skipped = PCS.stats.skipped + 1; PCS.HistoryCounter("skipped",1); return
    end
    record.lastAt = now
    pending[#pending + 1] = {record=record, sample=sample, at=now, epoch=epoch,history=context,
        school=PCS.Number(school) and school or nil,
        allowed=PCS.Read(UnitIsTapDenied, unit) == false,
        hostile=PCS.Read(UnitCanAttack, "player", unit) == true}
    PCS.Trace("QUEUED", record.traceID, unit, sample.bucket, sample.miss,
        pending[#pending].allowed, pending[#pending].hostile)
end

local function Listen(unit)
    if not Token(unit) then return end
    if unit ~= "target" and not Plate(unit) then return end
    local binding = bindings[unit]
    if not binding then
        binding = {unit=unit, frame=CreateFrame("Frame")}
        bindings[unit] = binding
        binding.frame:SetScript("OnEvent", function(_, _, ...) OnCombat(binding, ...) end)
    end
    binding.active = true
    if not pcall(binding.frame.RegisterUnitEvent, binding.frame, "UNIT_COMBAT", unit) then
        binding.active = false
        counts.registrations = counts.registrations + 1
        PCS.Trace("LISTENER_ERROR", unit)
    end
    Refresh(unit)
end

local function MarkAction(record, spell)
    if not record then return end
    local now = Now()
    record.actionAt = now
    record.signals = record.signals or {}
    for i = #record.signals, 1, -1 do
        if now - record.signals[i].at > 3.5 then table.remove(record.signals, i) end
    end
    if #record.signals >= 64 then table.remove(record.signals, 1) end
    record.signals[#record.signals + 1] = {at=now, spell=spell}
    PCS.Trace("OWN_ACTION", record.traceID, spell or "swing")
end

local function RecentSpell(entry)
    local spell, earliest
    for _, signal in ipairs(entry.record.signals or {}) do
        if signal.spell and entry.at >= signal.at - 0.15 and entry.at <= signal.at + 3 then
            if spell and spell ~= signal.spell then return end
            spell, earliest = signal.spell, math.min(earliest or signal.at, signal.at)
        end
    end
    if not spell then return end
    for _, signal in ipairs(entry.record.signals or {}) do
        if not signal.spell and signal.at >= earliest - 0.15 and signal.at <= entry.at + 0.25 then
            return -- An overlapping own swing makes the classification ambiguous.
        end
    end
    return spell
end

local function RecentBucket(entry)
    local bucket, earliest
    for _, signal in ipairs(entry.record.signals or {}) do
        if signal.spell and entry.at >= signal.at - 0.15 and entry.at <= signal.at + 3 then
            local candidate = spellBuckets[signal.spell]
            if candidate == "ambiguous" then return end
            candidate = candidate or PCS.SpellBucket(signal.spell)
            if not candidate or bucket and bucket ~= candidate then return end
            bucket, earliest = candidate, math.min(earliest or signal.at, signal.at)
        end
    end
    if not bucket then return end
    for _, signal in ipairs(entry.record.signals or {}) do
        if not signal.spell and signal.at >= earliest - 0.15 and signal.at <= entry.at + 0.25 then return end
    end
    return bucket
end

local function Classify(entry)
    local sample = entry.sample
    local spell = RecentSpell(entry)
    PCS.Trace("CLASSIFY", entry.record.traceID, sample.miss, entry.school, sample.bucket,
        "recentSpell", spell, "learnedBucket", spell and spellBuckets[spell])
    if sample.landed and (sample.amount > 0 or sample.amountRestricted) and sample.bucket and spell then
        local previous = spellBuckets[spell]
        if not previous then spellBuckets[spell] = sample.bucket
        elseif previous ~= sample.bucket then spellBuckets[spell] = "ambiguous" end
    elseif sample.miss and (not sample.bucket or
        sample.miss == "MISS" and sample.bucket == "physical") then
        -- Several recent spells can agree on a school group even when the
        -- exact spell cannot be identified. An overlapping swing vetoes it.
        local learned = RecentBucket(entry)
        if learned == "physical" or learned == "magic" then
            if sample.bucket ~= learned then counts.recovered = (counts.recovered or 0) + 1 end
            sample.bucket = learned
        end
    end
    if sample.miss then
        counts.lastMiss = sample.miss .. ", school " .. (entry.school and tostring(entry.school) or "unavailable") ..
            " -> " .. (sample.bucket or "unclassified")
    end
end

function PCS.Reset(automatic)
    -- Settle queued first/last hits and currently readable totals before the
    -- immutable session snapshot is made. Manual resets use confirmation;
    -- optional automatic resets arrive only after the idle combat checks.
    PCS.Poll(true)
    local resetID,resetReason
    if automatic then
        if not PCS.db.autoResetOnDesync or PCS.AutoResetCombatState(playerCombat)~=false then return end
        resetID,resetReason=PCS.AutoResetReason()
        if not resetID then return end
    end
    if PCS.CatalogFlushSnapshots then PCS.CatalogFlushSnapshots() end
    PCS.PrepareExperienceArchive()
    PCS.PrepareManaArchive()
    local record=PCS.ArchiveLive()
    if record then PCS.ArchiveEvent("stats_reset",nil,record.id,not not automatic,resetID) end
    if automatic and record then
        record.autoReset=true;record.autoResetStat=resetID;record.autoResetReason=resetReason
    end
    PCS.SuspendFeedReset()
    PCS.Trace("RESET_STATS")
    PCS.db.trackingStarted = PCS.CurrentTimestamp()
    PCS.db.stats = PCS.NewStats()
    PCS.stats = PCS.db.stats
    PCS.life.kills, PCS.life.deaths = 0, 0
    PCS.db.spellsCast = 0
    PCS.ResetTotals()
    PCS.ResetMoney()
    PCS.ResetVerification(true)
    PCS.RebaseDistance("Stats reset")
    PCS.PollDistance()
    pending, casts, epoch = {}, {}, epoch + 1
    PCS.CatalogReset()
    PCS.RebaseAltitude();PCS.PollAltitude()
    PCS.ResetRowSync()
    PCS.UpdateSafety()
    counts.lastMiss, counts.recovered = nil, 0
    for _, record in pairs(records) do record.actionAt, record.signals = nil, nil end
    PCS.AutoResetAfterReset(automatic)
    PCS.ResetFeed()
    PCS.RefreshUI()
    local resetDef=resetID and PCS.rowDefinitions[resetID]
    Say(automatic and "Live stats auto-reset after data desync in "..(resetDef and PCS.RowName(resetDef) or "a tracked stat").."; session saved in History." or
        "Live stats reset; session saved in History.")
end

function PCS.SetPaused(paused)
    PCS.PollAltitude()
    PCS.db.paused = paused
    PCS.RebaseAltitude();PCS.PollAltitude()
    PCS.UpdateSafety()
    PCS.RefreshUI()
end

local function Poll(force)
    PCS.TraceTick()
    SyncLife()
    PCS.PollTotals()
    PCS.PollMoney()
    PCS.PollDistance()
    local reason = PCS.UpdateSafety()
    PCS.PollAltitude()
    Refresh("target")
    local now = Now()
    if force or playerCombat or PCS.capture.active or #pending>0 or PCS.HasPendingPartySamples()
        or PCS.Read(UnitAffectingCombat,"player")==true then
        for unit, binding in pairs(bindings) do
            if binding.active and unit ~= "target" then Refresh(unit) end
        end
    end
    local waiting = #pending>0 and {} or pending
    PCS.PollPartySamples(force,Eligibility)
    -- Preserve observation order: an earlier landed cast may teach the school
    -- needed by a later school-less miss in this same update.
    for _, entry in ipairs(pending) do
        if force or now - entry.at >= 0.20 then
            local eligible, why
            if not reason and entry.epoch == epoch then eligible, why = Eligibility(entry.record, entry) end
            if eligible then
                Classify(entry)
                if not entry.sample.bucket then
                    for _, id in ipairs({"hit","spellhit"}) do
                        PCS.MarkRowGap(id,"An accepted outcome had no reliable damage-school classification.")
                    end
                end
                if (entry.sample.amount>0 or entry.sample.amountRestricted) and (not entry.sample.bucket or not entry.sample.known) then
                    if not entry.sample.bucket or entry.sample.bucket=="physical" then PCS.MarkRowGap("crit","A physical critical outcome could not be fully classified.") end
                    if not entry.sample.bucket or entry.sample.bucket=="magic" then PCS.MarkRowGap("spellcrit","A magic critical outcome could not be fully classified.") end
                end
                if entry.sample.amountRestricted then
                    PCS.MarkDamageGap("Damage amounts were hidden; public hit and critical outcomes were retained.",entry.at)
                end
                if entry.history then entry.history.targetGUID=entry.record.guid end
                PCS.Observe(PCS.stats, entry.sample,entry.history)
                if entry.sample.amount>0 then
                    PCS.db.totals.damageDone=PCS.db.totals.damageDone+entry.sample.amount
                    PCS.HistoryTotal("damageDone",entry.sample.amount,entry.history)
                    PCS.RecordVerifiable("damageDone",entry.sample.amount,entry.at)
                end
                PCS.Trace("COUNT", entry.record.traceID, entry.sample.bucket, entry.sample.miss,
                    entry.sample.landed, entry.sample.amountRestricted and "amount unavailable" or entry.sample.amount,
                    "criticalKnown",entry.sample.known,"critical",entry.sample.crit)
                PCS.FeedCommit(entry.at)
            else
                PCS.Trace("DROP", "queued outcome", entry.record.traceID, reason or why or "changed safety epoch")
                counts.filtered = counts.filtered + 1
            end
        else waiting[#waiting + 1] = entry end
    end
    pending = waiting
    for id, cast in pairs(casts) do if now - cast.at > 30 then casts[id] = nil end end
    if force or now>=nextRecordCleanup then
        nextRecordCleanup=now+1
        local bound
        for key, record in pairs(records) do
            if now-record.lastAt>60 then
                if not bound then
                    bound={}
                    for _,binding in pairs(bindings) do
                        if binding.active and binding.record then bound[binding.record]=true end
                    end
                end
                if not bound[record] then records[key]=nil end
            end
        end
    end
    PCS.PollVerification()
    PCS.RefreshUI()
    if not force then PCS.PollAutoReset(playerCombat) end
end
PCS.Poll = Poll

local function Bootstrap()
    Listen("target")
    local plates = PCS.Read(C_NamePlate and C_NamePlate.GetNamePlates)
    if type(plates) == "table" then
        for _, frame in ipairs(plates) do
            if PCS.Public(frame) and PCS.Read(frame.IsForbidden, frame) == false then
                local unit = frame.namePlateUnitToken
                if Token(unit) then Listen(unit) end
            end
        end
    end
end

PCS.Command = function(message)
    if not ready then return end
    local cmd, arg = (message or ""):match("^%s*(%S*)%s*(.-)%s*$")
    cmd = cmd:lower()
    if cmd=="minimap" and ArchmageX and ArchmageX:IsManaging("PersonalCombatStats") then ArchmageX:Command("minimap "..arg);return end
    if cmd == "" or cmd == "history" then PCS.ToggleHistory()
    elseif cmd == "live" then PCS.SetLiveVisible(true)
    elseif cmd == "favorites" then PCS.OpenHistory("favorites")
    elseif cmd == "money" then PCS.ShowMoneyAudit()
    elseif cmd == "zones" then PCS.OpenHistory("zones")
    elseif cmd == "estimate" or cmd == "earlier" then
        local data=PCS.ZoneTimeList()
        local option=arg:lower()
        if option=="status" then
            Say("Earlier zone time estimate is "..(data.applied and "on" or "off")..
                (data.earlier and data.earlier>0 and (" ("..PCS.FormatPlayedTime(data.earlier).." available).") or "."))
            return
        end
        local target
        if option=="on" then target=true
        elseif option=="off" then target=false
        elseif option=="" or option=="toggle" then target=not data.applied
        else
            Say("Use /pcs estimate [on|off|status].")
            return
        end
        PCS.SetZoneTimeEstimate(target)
        if PCS.historyWindow and PCS.historyWindow.zoneView then PCS.historyWindow.zoneView.paintedAt=nil end
        if PCS.historyWindow and PCS.historyWindow:IsShown() then PCS.RefreshHistory() end
        local updated=PCS.ZoneTimeList()
        Say("Earlier zone time estimate "..(updated.applied and "applied." or "removed."))
    elseif cmd == "deadmines" then
        local undo=arg:lower()=="undo"
        if arg~="" and not undo then Say("Use /pcs deadmines or /pcs deadmines undo.");return end
        local seconds,reason=PCS.AssignDeadminesTime(undo)
        if reason=="pending" then Say("Waiting for dungeon recovery. Type /played and try /pcs deadmines again.")
        elseif not seconds then Say(undo and "No Deadmines assignment to undo." or "No unidentified dungeon time to assign.")
        else
            Say((undo and "Restored to Unidentified Dungeon: " or "Assigned to The Deadmines: ")..PCS.FormatPlayedTime(seconds)..".")
            PCS.OpenHistory("zones")
            local view=PCS.historyWindow and PCS.historyWindow.zoneView
            if view then view.filterKey,view.page,view.paintedAt="dungeon",0,nil;PCS.RefreshHistory() end
        end
    elseif cmd == "export" then PCS.OpenPersonalStatsExport()
    elseif cmd == "options" then PCS.ToggleOptions()
    elseif cmd == "levels" then PCS.OpenHistory("levels")
    elseif cmd == "trace" then
        if arg:lower() == "off" then PCS.StopTrace("command"); Say("Trace stopped. Type /pcs report to copy it.")
        else PCS.StartTrace() end
    elseif cmd == "report" then PCS.ShowReport(PCS.TraceReport())
    elseif cmd == "reset" then PCS.RequestReset()
    elseif cmd == "altitude" then
        if PCS.AltitudeProbeCommand and PCS.AltitudeProbeCommand(arg) then return end
        local option=arg:lower()
        if option=="zero" then local _,text=PCS.CalibrateAltitude();Say(text)
        elseif option=="" or option=="status" then PCS.PollAltitude();Say(PCS.AltitudeStatusText())
        else Say("Altitude: probe <label> [5-30 seconds], stop, report, status. Sea-level calibration is unavailable until a real-height source is verified.") end
    elseif cmd == "show" then PCS.OpenHistory()
    elseif cmd == "hide" then
        if PCS.historyWindow then PCS.historyWindow:Hide() end
        PCS.SetLiveVisible(false)
    elseif cmd == "minimap" then
        local option=arg:lower()
        if option=="" or option=="toggle" then PCS.SetMinimapVisible(not PCS.db.showMinimapButton)
        elseif option=="show" or option=="on" then PCS.SetMinimapVisible(true)
        elseif option=="hide" or option=="off" then PCS.SetMinimapVisible(false)
        else Say("/pcs minimap [show|hide] toggles or sets minimap-button visibility.");return end
        Say("Minimap button "..(PCS.db.showMinimapButton and "shown." or "hidden. Use /pcs minimap to show it again."))
    elseif cmd == "lock" or cmd == "unlock" then
        PCS.db.locked = cmd == "lock"; PCS.RefreshUI()
    elseif cmd == "pause" or cmd == "resume" then
        PCS.SetPaused(cmd == "pause")
        Say(cmd == "pause" and "Outgoing hit/damage sampling manually paused." or "Automatic outgoing hit/damage sampling resumed.")
    elseif cmd == "regen" or cmd == "verify" then
        local option=arg:lower()
        if option=="on" or option=="off" then
            local set=cmd=="regen" and PCS.SetNaturalRegen or PCS.SetVerifyAfterCombat
            set(option=="on")
        elseif option~="" and option~="status" then
            Say("Use /pcs "..cmd.." on, off, or status.");return
        end
        local enabled=cmd=="regen" and PCS.db.includeNaturalRegen or cmd=="verify" and PCS.db.verifyAfterCombat
        Say((cmd=="regen" and "Include natural regeneration" or "Post-combat verification")..
            ": "..(enabled and "On." or "Off."))
    elseif cmd == "alpha" or cmd == "scale" then
        local value = tonumber(arg)
        local low, high = cmd == "alpha" and 0 or PCS.liveScaleRange[1], cmd == "alpha" and 1 or PCS.liveScaleRange[2]
        if not PCS.Number(value) or value < low or value > high then
            Say(cmd .. " range: " .. low .. " to " .. high .. "."); return
        end
        if cmd == "scale" then PCS.SetLiveScale(value)
        else PCS.db.alpha = value; PCS.RefreshUI() end
    elseif cmd == "position" then
        PCS.db.point, PCS.db.relativePoint, PCS.db.x, PCS.db.y = "CENTER", "CENTER", -300, -110
        PCS.ApplyPosition(); PCS.RefreshUI()
    elseif cmd == "status" then
        Say("v" .. PCS.version .. "; " .. PCS.status .. "; " .. PCS.stats.attempts .. " attempts; " ..
            PCS.stats.landed .. " landed; " .. PCS.stats.crits .. "/" .. PCS.stats.known ..
            " known crit outcomes; physical " .. PCS.stats.physical.landed .. "/" .. PCS.stats.physical.attempts ..
            " landed, " .. PCS.stats.physical.crits .. "/" .. PCS.stats.physical.known .. " crits; magic " ..
            PCS.stats.magic.landed .. "/" .. PCS.stats.magic.attempts .. " landed, " .. PCS.stats.magic.crits ..
            "/" .. PCS.stats.magic.known .. " crits; " .. PCS.stats.unclassified .. " unknown-school; " ..
            PCS.stats.legacyAttempts .. " legacy attempts; " .. #pending .. " pending; " .. PCS.stats.skipped ..
            " restricted/skipped; " .. counts.filtered .. " filtered; " .. counts.registrations .. " listener errors.")
        Say(PCS.db.spellsCast .. " Spells Cast; " .. PCS.life.kills .. " kills; " .. PCS.life.deaths .. " deaths; kill listener " ..
            (PCS.lifeEvents.PARTY_KILL and "active" or "unavailable") .. "; incoming " .. PCS.db.totals.damageTaken ..
            "; self-health " .. PCS.db.totals.healthRestored .. "; mana spent/restored " .. PCS.db.totals.manaSpent ..
            "/" .. PCS.db.totals.manaRestored .. "; experience gained " .. PCS.db.totals.experience ..
            "; distance " .. PCS.FormatDistance(PCS.db.totals.distance) .. ".")
        local resource=PCS.resourceCoverage
        Say("Resource feeds: "..resource.poolReads.." public pool reads, "..resource.poolGaps.." hidden/unavailable; "..
            resource.costs.." cast costs, "..resource.energizes.." mana events; natural regeneration "..
            (PCS.db.includeNaturalRegen and "included" or "excluded").."; "..PCS.totalCoverage.healthEvents..
            " healing events, "..PCS.totalCoverage.selfEvents.." matched to solo self-cast context.")
        Say("Post-combat verification: "..(PCS.verificationStatus or "Starting"))
        if counts.lastMiss then Say("Last avoided outcome: " .. counts.lastMiss ..
            "; " .. (counts.recovered or 0) .. " classified from recent cast context.") end
    else
        Say("/pcs opens the dashboard. Commands: live, levels, export, zones, deadmines [undo], options, history, reset, show, hide, minimap [show|hide], altitude [zero|status], lock, unlock, pause, resume, alpha 0.95, scale 1, position, status, trace, report.")
        Say("Tracking settings: /pcs regen on/off/status and /pcs verify on/off/status.")
    end
end

local events = CreateFrame("Frame")
PCS.events = events
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(self, event, unit, ...)
    if event == "ADDON_LOADED" then
        if unit ~= addonName or ready then return end
        PCS.LoadSettings()
        PCS.InitializeSync()
        ready = true
        PCS.UpdateSafety()
        PCS.InitializeRegeneration()
        PCS.InitializeTotals()
        PCS.InitializeMoney()
        PCS.InitializeDistance()
        PCS.InitializeVerification()
        PCS.InitializeHistory()
        ArchmageXPersonalStatsExportSnapshot=function() PCS.PollHistory();return PCS.db,PCS.PersonalStatsLiveSnapshot() end
        PCS.InitializeCatalogCollectors()
        PCS.InitializeAltitude()
        PCS.InitializeFeed()
        PCS.CreateUI()
        Listen("target")
        SLASH_PERSONALCOMBATSTATS1, SLASH_PERSONALCOMBATSTATS2 = "/pcs", "/personalstats"
        SlashCmdList.PERSONALCOMBATSTATS = PCS.Command
        self:UnregisterEvent("ADDON_LOADED")
        for _, name in ipairs({"PLAYER_ENTERING_WORLD", "PLAYER_TARGET_CHANGED", "PLAYER_REGEN_DISABLED",
            "PLAYER_REGEN_ENABLED", "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED", "GROUP_ROSTER_UPDATE",
            "UNIT_PET", "UNIT_FACTION", "PLAYER_LOGOUT", "PLAYER_SWING"}) do pcall(self.RegisterEvent, self, name) end
        for _,name in ipairs({"UNIT_SPELLCAST_SENT","UNIT_SPELLCAST_SUCCEEDED"}) do
            local ok, registered=pcall(self.RegisterUnitEvent,self,name,"player")
            if not ok or (PCS.Public(registered) and registered==false) then pcall(self.RegisterEvent,self,name) end
        end
        for _, name in ipairs({"PARTY_KILL", "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST"}) do
            PCS.lifeEvents[name] = pcall(self.RegisterEvent, self, name)
            if not PCS.lifeEvents[name] then counts.registrations=counts.registrations+1 end
        end
        self:SetScript("OnUpdate", function(_, delta)
            elapsed = elapsed + delta
            if elapsed >= 0.10 then elapsed = 0; Poll() end
        end)
        return
    end
    if not ready then return end
    if PCS.capture.active and (event == "UNIT_SPELLCAST_SENT" or event == "UNIT_SPELLCAST_SUCCEEDED") then
        if PCS.Public(unit) and unit == "player" then
            if event == "UNIT_SPELLCAST_SENT" then
                local name, castID, spellID = ...
                PCS.Trace(event, unit, castID, spellID, "targetNameMatches",
                    PCS.Public(name) and type(name)=="string" and name==PCS.Read(UnitName,"target"),
                    "harmful", PCS.Number(spellID) and PCS.Read(C_Spell and C_Spell.IsSpellHarmful,spellID))
            else PCS.Trace(event, unit, ...) end
        end
    elseif PCS.capture.active and event ~= "PLAYER_LOGOUT" then PCS.Trace("STATE_EVENT", event, unit) end
    if event == "PLAYER_ENTERING_WORLD" then
        SyncLife(true)
        playerCombat = PCS.Read(UnitAffectingCombat, "player") == true
        Bootstrap(); Poll()
    elseif event == "PARTY_KILL" then OwnKill(unit, ...); PCS.RefreshUI()
    elseif event == "PLAYER_DEAD" then RecordDeath(); PCS.RefreshUI()
    elseif event == "PLAYER_ALIVE" or event == "PLAYER_UNGHOST" then SyncLife(true); PCS.RefreshUI()
    elseif event == "PLAYER_TARGET_CHANGED" then Refresh("target", true); Poll()
    elseif event == "NAME_PLATE_UNIT_ADDED" then Listen(unit)
    elseif event == "NAME_PLATE_UNIT_REMOVED" and Token(unit) then
        local binding = bindings[unit]
        if binding then
            binding.active, binding.record = false, nil
            binding.frame:UnregisterEvent("UNIT_COMBAT")
        end
    elseif event == "PLAYER_REGEN_DISABLED" then playerCombat = true; Poll()
    elseif event == "PLAYER_REGEN_ENABLED" then playerCombat = false; Poll()
    elseif event == "GROUP_ROSTER_UPDATE" then Poll()
    elseif event == "UNIT_PET" or event == "UNIT_FACTION" then
        -- Only our own or observed unit changes can affect attribution.
        if not PCS.Public(unit) or type(unit)~="string" or unit=="player" or unit=="pet" or unit=="target" or
            (event=="UNIT_FACTION" and bindings[unit] and bindings[unit].active) then
            Poll()
        end
    elseif event == "PLAYER_SWING" then
        if not PCS.UpdateSafety() and PCS.Number(unit) and unit > 0 then
            Refresh("target"); MarkAction(bindings.target.record)
        end
    elseif event == "UNIT_SPELLCAST_SENT" and PCS.Public(unit) and unit == "player" then
        if PCS.UpdateSafety() then return end
        local name, castID, spellID = ...
        if not PCS.Public(castID) or type(castID) ~= "string" or not PCS.Number(spellID) or
            PCS.Read(C_Spell and C_Spell.IsSpellHarmful, spellID) ~= true then return end
        Refresh("target")
        local target = PCS.Read(UnitName, "target")
        if PCS.Public(name) and type(name) == "string" and name == target and bindings.target.record then
            casts[castID] = {record=bindings.target.record, spell=spellID, at=Now()}
        end
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" and PCS.Public(unit) and unit == "player" then
        local castID, spellID = ...
        RecordSpellCast(castID, spellID)
        local reason = PCS.UpdateSafety()
        PCS.RefreshUI()
        if reason then return end
        if PCS.Public(castID) and type(castID) == "string" then
            local cast = casts[castID]; casts[castID] = nil
            if cast and PCS.Number(spellID) and cast.spell == spellID then MarkAction(cast.record, spellID) end
        end
    elseif event == "PLAYER_LOGOUT" then Poll(true);PCS.PollLevelXPAwards(true);PCS.PrepareManaArchive() end
end)
