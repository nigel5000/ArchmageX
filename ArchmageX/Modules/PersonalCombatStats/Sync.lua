local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("PersonalCombatStats") or _AMX
local state, run, episode, open, pauseReason, pauseVerified, generation
local live = {hit=true,spellhit=true,crit=true,spellcrit=true,largest=true,smallest=true}
local verifiable = {damageDone=true,damageTaken=true,healthRestored=true}

function PCS.GapHardReason(id,prior,reason)
    if id=="manaSpent" and prior=="Mana pool observations were unavailable." and reason~=prior then return reason end
    return prior or reason
end

function PCS.SavedGapText(id,reason)
    if id=="manaSpent" and reason=="Mana pool observations were unavailable." then
        return "An older version flagged hidden mana pools even when spell costs were readable. Per-cast coverage for that saved period was not recorded."
    end
    return reason
end

local function PublicTable(value)
    return PCS.Public(value) and type(value)=="table"
end

local function Reason(value)
    return PCS.Public(value) and type(value)=="string" and value~="" and value:sub(1,200) or nil
end

function PCS.InitializeSync()
    local saved = PCS.db.rowSync
    local fresh = not PublicTable(saved) or not PCS.Public(saved.version) or saved.version~=1
    if fresh then saved={version=1,serial=0,rows={}} end
    if not PublicTable(saved.rows) then saved.rows={} end
    if not PCS.Number(saved.serial) or saved.serial<0 or saved.serial~=math.floor(saved.serial) or saved.serial>=1000000000 then
        saved.serial=0
        for _, item in pairs(saved.rows) do
            if PublicTable(item) then item.hard="Saved coverage information is incomplete.";item.spans={} end
        end
    end
    saved.serial=saved.serial+1
    state,run,episode,open,pauseReason,pauseVerified,generation=saved,saved.serial,0,false,nil,false,0
    local rows={}
    for _, id in ipairs(PCS.defaultOrder) do
        local item=saved.rows[id]
        if item~=nil then
            local clean={spans={}}
            if PublicTable(item) then
                clean.hard=Reason(item.hard)
                if item.hard~=nil and not clean.hard then clean.hard="Saved coverage information is incomplete." end
            else clean.hard="Saved coverage information is incomplete." end
            if PublicTable(item) and PublicTable(item.spans) then
                for i=1,math.min(#item.spans,64) do
                    local span=item.spans[i]
                    if PublicTable(span) and PCS.Number(span.run) and PCS.Number(span.scope) and PCS.Number(span.generation) and
                        PCS.Number(span.first) and PCS.Number(span.last) and span.last>=span.first and Reason(span.reason) then
                        clean.spans[#clean.spans+1]={run=span.run,scope=span.scope,generation=span.generation,first=span.first,last=span.last,reason=Reason(span.reason)}
                    else clean.hard="Saved coverage information is incomplete." end
                end
                if #item.spans>64 then clean.hard="Earlier unresolved data gaps remain." end
            elseif PublicTable(item) and item.spans~=nil then clean.hard="Saved coverage information is incomplete." end
            rows[id]=clean
        end
    end
    saved.rows=rows;PCS.db.rowSync=saved
    if fresh and PCS.stats.skipped>0 then PCS.MarkOutgoingGap("Earlier restricted outcomes were skipped.",nil,true) end
    if fresh and (PCS.stats.unclassified>0 or PCS.stats.legacyAttempts>0) then
        for _, id in ipairs({"hit","spellhit","crit","spellcrit"}) do PCS.MarkRowGap(id,"Earlier outcomes have no reliable damage-school classification.") end
    end
end

local function MarkRowGap(id, reason, at, permanent)
    if not state then return end
    local item=state.rows[id] or {spans={}};state.rows[id]=item
    reason=Reason(reason) or "Some observations could not be recorded."
    if not verifiable[id] or permanent then item.hard=PCS.GapHardReason(id,item.hard,reason);return end
    at=at or GetTime()
    if not PCS.Number(at) then item.hard=item.hard or reason;return end
    local span=item.spans[#item.spans]
    if span and span.run==run and span.scope==episode and span.generation==generation and
        at>=span.first and (open or at-span.last<=1) then
        span.last=math.max(span.last,at)
    else
        if #item.spans>=64 then table.remove(item.spans,1);item.hard=item.hard or "Earlier unresolved data gaps remain." end
        item.spans[#item.spans+1]={run=run,scope=episode,generation=generation,first=at,last=at,reason=reason}
    end
    if id=="damageDone" then pauseVerified=false end
end

function PCS.MarkRowGap(id,reason,at,permanent,skipHistory)
    if PCS.NoteVerificationObservation then PCS.NoteVerificationObservation(id,at) end
    MarkRowGap(id,reason,at,permanent)
    PCS.FeedMarkRow(id)
    if not state or not PCS.HistoryGap or skipHistory then return end
    local item=state.rows[id]
    if not item then return end
    local copy={spans={}}
    if not verifiable[id] or permanent or not PCS.Number(at or GetTime()) then copy.hard=Reason(reason) or item.hard
    elseif #item.spans>0 then copy.spans[1]=item.spans[#item.spans] end
    PCS.HistoryGap(id,copy,PCS.HistoryContext(at))
end

function PCS.MarkOutgoingGap(reason, at, permanent)
    for id in pairs(live) do PCS.MarkRowGap(id,reason,at,true) end
    PCS.MarkRowGap("damageDone",reason,at,permanent)
    if PCS.CatalogFlag then PCS.CatalogFlag("outgoing",reason,PCS.HistoryContext(at)) end
end

function PCS.MarkDamageGap(reason, at)
    PCS.MarkRowGap("largest",reason,at,true)
    PCS.MarkRowGap("smallest",reason,at,true)
    PCS.MarkRowGap("damageDone",reason,at)
end

function PCS.SyncCombat(event)
    if event=="PLAYER_REGEN_DISABLED" then
        if not open then episode=episode+1;open=true;pauseVerified=false end
    elseif event=="PLAYER_REGEN_ENABLED" then
        if open then episode=episode+1 end
        open=false
    end
end

function PCS.SyncSafety(reason, inCombat)
    if reason~=pauseReason then
        pauseReason=reason;pauseVerified=false
        PCS.FeedMark("core.stats");PCS.FeedMark("core.damageDone")
    end
    if reason and inCombat then
        if not open then PCS.SyncCombat("PLAYER_REGEN_DISABLED") end
        PCS.MarkOutgoingGap(reason.."; combat outcomes were not sampled.")
    end
end

function PCS.SyncRun() return run end
function PCS.SyncScope() return episode end
function PCS.SyncGeneration() return generation end
function PCS.SyncVerificationReset() generation=(generation or 0)+1;pauseVerified=false end

function PCS.VerifyRowSync(id, fight)
    if not state or not verifiable[id] or fight.syncRun~=run then return end
    PCS.FeedMarkRow(id)
    local item=state.rows[id]
    if item then
        for i=#item.spans,1,-1 do
            local span=item.spans[i]
            if PCS.VerificationSpanMatches and PCS.VerificationSpanMatches(span,fight) or not PCS.VerificationSpanMatches and span.run==run and span.generation==fight.syncGeneration and
                (span.scope==fight.syncScope or span.scope==fight.syncScope-1) and
                span.first>=fight.started-0.5 and span.last<=fight.ended and
                (not fight.syncAfter or span.first>fight.syncAfter) then table.remove(item.spans,i) end
        end
    end
    if id=="damageDone" then pauseVerified=true end
end

function PCS.RowPauseReason(id)
    if PCS.moneyRows[id] and PCS.moneyUnavailable then return PCS.moneyUnavailable end
    if pauseReason and live[id] then return pauseReason..". This row cannot be rebuilt from native post-combat totals." end
    if pauseReason and id=="damageDone" and not pauseVerified then return pauseReason..". This total needs a matching post-combat check." end
end

function PCS.DesyncTextColor(reason)
    if reason and PCS.db.showDesyncColor then return 1,1,0 end
    return 0.93,0.93,0.93
end

local function RecordedGapReason(id)
    if not state or PCS.IsLiveValueRow(id) then return end
    local item=state.rows[id]
    if item then
        if item.hard then return PCS.SavedGapText(id,item.hard) end
        if #item.spans>0 then return item.spans[1].reason end
    end
end

function PCS.RecordedDesyncReason(onlyID)
    if onlyID then
        local reason=RecordedGapReason(onlyID)
        if reason then return onlyID,reason end
        return
    end
    for _,id in ipairs(PCS.defaultOrder) do
        local reason=RecordedGapReason(id)
        if reason then return id,reason end
    end
end

function PCS.RowDesyncReason(id)
    if PCS.IsLiveValueRow(id) then return end
    if PCS.rowDefinitions[id] and PCS.rowDefinitions[id].catalog then return PCS.CatalogReason(id) end
    if not state then return end
    local item=state.rows[id]
    if item then
        if item.hard then return PCS.SavedGapText(id,item.hard).." Reset archives this live session and starts a new one; saved history is retained." end
        if #item.spans>0 then
            if PCS.VerificationPending and PCS.VerificationPending(id) then return "Waiting for native verification. "..(PCS.verificationStatus or "Results pending.") end
            return item.spans[1].reason.." Waiting for a complete matching native fight; resuming alone cannot repair it."
        end
    end
    return PCS.RowPauseReason(id)
end

function PCS.ResetRowSync()
    if not state then return end
    state.rows={};pauseVerified=false
end
