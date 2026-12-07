local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("PersonalCombatStats") or _AMX
local capture = {active=false, lines={}, sequence=0, dropped=0}
local limit, duration = 400, 60
PCS.capture = capture

local function Safe(value)
    if not PCS.Public(value) then return "<restricted>" end
    local kind = type(value)
    if kind == "nil" then return "nil" end
    if kind == "boolean" then return value and "true" or "false" end
    if kind == "number" then return PCS.Number(value) and tostring(value) or "<invalid-number>" end
    if kind == "string" then
        return '"' .. value:gsub("[%c]", " "):gsub("|", "/"):sub(1,160) .. '"'
    end
    return "<" .. kind .. ">"
end

local function Totals()
    local s = PCS.stats
    return string.format("total=%d/%d physical=%d/%d magic=%d/%d unclassified=%d skipped=%d filtered=%d listenerErrors=%d kills=%d deaths=%d spellsCast=%d",
        s.landed, s.attempts, s.physical.landed, s.physical.attempts, s.magic.landed, s.magic.attempts,
        s.unclassified, s.skipped, PCS.counts.filtered, PCS.counts.registrations, PCS.life.kills, PCS.life.deaths, PCS.db.spellsCast)
end

function PCS.Trace(kind, ...)
    if not capture.active then return end
    local row = {string.format("%04d +%.3f", capture.sequence+1, GetTime()-capture.started), kind}
    for i=1,select("#", ...) do row[#row+1] = Safe(select(i, ...)) end
    capture.sequence = capture.sequence+1
    if #capture.lines >= limit then table.remove(capture.lines,1); capture.dropped=capture.dropped+1 end
    capture.lines[#capture.lines+1] = table.concat(row," | ")
end

function PCS.StopTrace(reason)
    if not capture.active then return end
    PCS.Trace("STOP", reason or "manual", Totals())
    capture.active, capture.stopped = false, GetTime()
    if capture.frame then
        capture.frame:UnregisterEvent("COMBAT_TEXT_UPDATE")
        capture.frame:UnregisterEvent("UNIT_COMBAT")
    end
end

function PCS.TraceTick()
    if capture.active and GetTime()-capture.started >= duration then
        PCS.StopTrace("60-second limit")
        PCS.Say("Trace complete. Type /pcs report to copy the event report.")
    end
end

function PCS.StartTrace()
    PCS.StopTrace("restart")
    capture.lines, capture.sequence, capture.dropped = {}, 0, 0
    capture.started, capture.stopped, capture.active = GetTime(), nil, true
    if not capture.frame then
        local frame = CreateFrame("Frame")
        capture.frame = frame
        frame:SetScript("OnEvent", function(_, event, ...)
            if not capture.active then return end
            if event == "UNIT_COMBAT" then
                -- Player feedback is incoming only and is never added to stats.
                PCS.Trace("PLAYER_UNIT_COMBAT", ...)
            elseif event == "COMBAT_TEXT_UPDATE" then
                -- Incoming scrolling text is diagnostic context, not proof of
                -- an outgoing miss. Do not change its active unit or CVars.
                PCS.Trace("COMBAT_TEXT_UPDATE", ...)
                local reader = C_CombatText and C_CombatText.GetCurrentEventInfo
                if type(reader) == "function" then
                    local ok, a, b, c = pcall(reader)
                    if ok then PCS.Trace("COMBAT_TEXT_INFO", a, b, c)
                    else PCS.Trace("COMBAT_TEXT_INFO", "unavailable") end
                end
            end
        end)
    end
    local frame = capture.frame
    local ct = pcall(frame.RegisterEvent, frame, "COMBAT_TEXT_UPDATE")
    local incoming = pcall(frame.RegisterUnitEvent, frame, "UNIT_COMBAT", "player")
    capture.initial = Totals()
    PCS.Trace("BEGIN", "v"..PCS.version, PCS.status, capture.initial)
    local ok, version, build, _, interface
    if type(GetBuildInfo) == "function" then ok, version, build, _, interface = pcall(GetBuildInfo) end
    local restricted = PCS.Read(C_CombatLog and C_CombatLog.IsCombatLogRestricted)
    capture.client = "Client: "..Safe(version).." build="..Safe(build).." interface="..Safe(interface)..
        " combatLogRestricted="..Safe(restricted).." legacyLogReader="..type(CombatLogGetCurrentEventInfo)..
        " incomingTextListener="..Safe(ct).." playerFeedbackListener="..Safe(incoming)
    PCS.Trace("CLIENT", capture.client)
    PCS.Trace("STATE", "grouped", PCS.Read(IsInGroup), "pet", PCS.Read(UnitExists,"pet"),
        "playerCombat", PCS.Read(UnitAffectingCombat,"player"))
    for unit, binding in pairs(PCS.bindings) do
        if binding.active then
            local r = binding.record
            PCS.Trace("LISTENER", unit, r and r.traceID, r and r.canonical,
                "exists", PCS.Read(UnitExists,unit), "tapDenied", PCS.Read(UnitIsTapDenied,unit),
                "hostile", PCS.Read(UnitCanAttack,"player",unit))
        end
    end
    PCS.Say("Recording native events for up to 60 seconds. Reproduce the issue, then type /pcs report.")
end

function PCS.TraceReport()
    PCS.StopTrace("report")
    local lines = {"Personal Combat Stats "..PCS.version.." event report",
        "Diagnostic capture only; incoming text is not counted as outgoing damage.",
        "Current status: "..(PCS.status or "unknown"), "Current counters: "..Totals()}
    if not capture.started then
        lines[#lines+1] = "No capture yet. Run /pcs trace, reproduce the issue, then /pcs report."
    else
        lines[#lines+1] = string.format("Player totals: outgoing=%.0f incoming=%.0f selfHealth=%.0f manaSpent=%.0f manaRestored=%.0f experience=%.0f distance=%s; %s",
            PCS.db.totals.damageDone,
            PCS.db.totals.damageTaken,PCS.db.totals.healthRestored,PCS.db.totals.manaSpent,PCS.db.totals.manaRestored,
            PCS.db.totals.experience,
            PCS.FormatDistance(PCS.db.totals.distance,true),
            PCS.healProvider or "unknown healing source")
        lines[#lines+1]="Post-combat verification: "..(PCS.verificationStatus or "Starting")
        if PCS.VerificationSummary then lines[#lines+1]="Native session ledger: "..PCS.VerificationSummary() end
        lines[#lines+1] = capture.client
        local resource=PCS.resourceCoverage
        lines[#lines+1]=string.format("Resource feeds: poolReads=%d poolGaps=%d costs=%d costGaps=%d energizes=%d naturalRegen=%s",
            resource.poolReads,resource.poolGaps,resource.costs,resource.costGaps,resource.energizes,tostring(PCS.db.includeNaturalRegen))
        lines[#lines+1] = "Starting counters: "..capture.initial
        lines[#lines+1] = string.format("Duration: %.2fs; trace lines: %d; oldest lines discarded: %d",
            (capture.stopped or GetTime())-capture.started, capture.sequence, capture.dropped)
        lines[#lines+1] = "UNIT_COMBAT fields: unit, event, flags, amount, school. Records use anonymous IDs."
        lines[#lines+1] = "COUNT fields: record, bucket, miss type, landed, amount, criticalKnown, critical. Hidden amounts never contribute damage; public outcomes still count. DROP gives the reason."
        for _, line in ipairs(capture.lines) do lines[#lines+1] = line end
    end
    return table.concat(lines,"\n")
end
