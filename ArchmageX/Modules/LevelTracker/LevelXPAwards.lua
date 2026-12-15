local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("LevelTracker") or _AMX
-- The XP bar is the source of truth. Source messages label a nearby measured
-- gain, so repeated messages or quest bonus text cannot invent extra XP.
local gains,hints={},{}
local window,queueLimit=1.2,128
local sources={xpKills=1,xpExploration=2,xpQuests=3}
local stride=5 -- observed level time, fractional XP, category, XP, rollover XP
PCS.levelXPStride=stride
PCS.levelXPRevision=0

local function Nonnegative(v) return PCS.Number(v) and v>=0 end
local function Table(v) return PCS.Public(v) and type(v)=="table" end

function PCS.CleanLevelXPLog(record,level)
    local log=record.levelXPAwards
    if not Table(log) or level>=PCS.levelTripCap then record.levelXPAwards=nil;record.levelXPKills=nil;return end
    local write=1
    local metadata=Table(record.levelXPKills) and record.levelXPKills
    local clean={}
    for i=1,#log-stride+1,stride do
        local at,progress,kind,amount,carry=log[i],log[i+1],log[i+2],log[i+3],log[i+4]
        if Nonnegative(at) and Nonnegative(progress) and progress<=1 and Nonnegative(kind) and
            kind>=1 and kind<=4 and kind==math.floor(kind) and Nonnegative(amount) and amount>0 and
            Nonnegative(carry) and carry<=amount then
            log[write],log[write+1],log[write+2],log[write+3],log[write+4]=at,progress,kind,amount,carry
            local detail=kind==1 and metadata and metadata[i]
            if Table(detail) then
                local name=PCS.KillPortraitName(detail.name)
                local display=PCS.ValidKillPortrait(detail.display)
                if name or display then clean[write]={name=name,display=display} end
            end
            write=write+stride
        end
    end
    for i=#log,write,-1 do log[i]=nil end
    if write==1 then record.levelXPAwards=nil end
    record.levelXPKills=next(clean) and clean or nil
end

local function Save(record,at,progress,kind,amount,carry,hint)
    if not record or not Nonnegative(at) or not Nonnegative(progress) or amount<=0 then return end
    local log=record.levelXPAwards
    if not log then log={};record.levelXPAwards=log end
    local i=#log+1
    log[i],log[i+1],log[i+2],log[i+3],log[i+4]=math.floor(at*100+.5)/100,
        math.floor(math.min(1,progress)*1000000+.5)/1000000,kind,amount,carry
    if kind==1 and hint then
        local name=PCS.KillPortraitName(hint.name)
        local display=PCS.ValidKillPortrait(hint.display)
        if name or display then
            record.levelXPKills=record.levelXPKills or {}
            record.levelXPKills[i]={name=name,display=display}
        end
    end
    PCS.levelXPRevision=PCS.levelXPRevision+1
end

local function SaveAward(gain,offset,amount,kind,hint)
    local record,at,progress,carry
    if offset<gain.before then
        local portion=math.min(amount,gain.before-offset)
        record=gain.first
        at,progress,carry=gain.firstAt,(gain.startXP+offset+portion)/gain.firstMax,amount-portion
    elseif gain.second and gain.secondMax>0 then
        record=gain.second
        at,progress,carry=gain.secondAt,(offset-gain.before+amount)/gain.secondMax,0
    end
    if record then
        Save(record,at,progress,kind,amount,carry,hint)
        if gain.event then
            if hint and hint.display then
                PCS.ArchiveGameEvent("xp_award",gain.event,nil,kind,amount,carry,record.level,at,progress,hint.name,hint.display)
            else PCS.ArchiveGameEvent("xp_award",gain.event,nil,kind,amount,carry,record.level,at,progress,hint and hint.name) end
        end
    end
    if record and kind==sources.xpKills then
        if PCS.ConsumePendingRegularKill then PCS.ConsumePendingRegularKill(hint and hint.name,gain.at) end
        if hint and PCS.RecordConfirmedXPKill then
            PCS.RecordConfirmedXPKill(hint.name,hint.at,gain.at,gain.session,record.level,gain.party)
        end
    end
end

local function ExactMatches()
    local matches,reserved={},{}
    for _,hint in ipairs(hints) do
        local owner,distance
        for _,gain in ipairs(gains) do
            local delta=math.abs(gain.at-hint.at)
            if gain.amount==hint.amount and delta<=window and (not distance or delta<distance) then
                owner,distance=gain,delta
            end
        end
        local previous=owner and matches[owner]
        if owner and (not previous or distance<math.abs(owner.at-previous.at)) then
            matches[owner]=hint
        end
    end
    for _,hint in pairs(matches) do reserved[hint]=true end
    for _,gain in ipairs(gains) do
        if not matches[gain] then
            local best,distance
            for _,hint in ipairs(hints) do
                local delta=math.abs(gain.at-hint.at)
                if not reserved[hint] and gain.amount==hint.amount and delta<=window and (not distance or delta<distance) then
                    best,distance=hint,delta
                end
            end
            if best then matches[gain]=best;reserved[best]=true end
        end
    end
    return matches[gains[1]],reserved
end

local function CommitFirst()
    local gain=gains[1]
    local exact,reserved=ExactMatches()
    if exact then
        SaveAward(gain,0,gain.amount,exact.kind,exact)
        exact.used=true
    else
        local offset=0
        -- More than one source message can precede a single XP-bar update.
        -- Reserve one hint per exact gain. Two equal awards in a combined
        -- update cannot both be claimed by a later single-mob XP update.
        for _,hint in ipairs(hints) do
            if hint.amount<=gain.amount-offset and math.abs(hint.at-gain.at)<=window and not reserved[hint] then
                SaveAward(gain,offset,hint.amount,hint.kind,hint)
                offset=offset+hint.amount;hint.used=true
            end
        end
        if offset==0 and gain.cap then
            -- At the cap, a reward can be larger than the XP actually added.
            -- Credit only the observed portion of the nearest matching source.
            local source,d
            for _,hint in ipairs(hints) do
                local delta=math.abs(hint.at-gain.at)
                if hint.amount>gain.amount and delta<=window and not reserved[hint] and (not d or delta<d) then
                    source,d=hint,delta
                end
            end
            if source then SaveAward(gain,0,gain.amount,source.kind,source);offset=gain.amount;source.used=true end
        end
        if offset<gain.amount then SaveAward(gain,offset,gain.amount-offset,4) end
    end
    for i=#hints,1,-1 do if hints[i].used then table.remove(hints,i) end end
    table.remove(gains,1)
end

function PCS.PollLevelXPAwards(force)
    if #gains==0 and #hints==0 then return end
    local now=PCS.Read(GetTime)
    if not Nonnegative(now) and not force then return end
    while gains[1] and (force or now-gains[1].at>=window) do CommitFirst() end
    local before=(gains[1] and gains[1].at or now or 0)-window
    for i=#hints,1,-1 do if force or hints[i].at<before then table.remove(hints,i) end end
end

function PCS.LevelXPHint(source,amount,name)
    local kind=sources[source]
    local now=PCS.Read(GetTime)
    if not kind or not Nonnegative(amount) or amount<=0 or not Nonnegative(now) then return end
    if #hints>=queueLimit then table.remove(hints,1) end
    hints[#hints+1]={at=now,kind=kind,amount=amount,name=name,display=kind==1 and PCS.KillPortraitForName(name) or nil}
end

function PCS.ObserveLevelXPAward(level,xp,maximum,newLevel,newMaximum,amount)
    local history=PCS.history
    local cap=PCS.levelTripCap
    if not history or level>=cap or maximum<=0 or amount<=0 then return end
    local at=PCS.Read(GetTime)
    local first=history.levels[level]
    local rollover=newLevel==level+1
    local second=rollover and newLevel<cap and history.levels[newLevel] or nil
    if not Nonnegative(at) or not first then return end
    local event=PCS.CaptureEventHistoryPoint()
    if event then PCS.ArchiveGameEvent("xp_gain",event,nil,amount,level,xp,maximum,newLevel,newMaximum) end
    if #gains>=queueLimit then CommitFirst() end
    gains[#gains+1]={at=at,amount=amount,first=first,firstAt=first.elapsed,firstMax=maximum,startXP=xp,
        before=rollover and (maximum-xp) or amount,second=second,secondAt=second and second.elapsed,
        secondMax=newMaximum,cap=newLevel==cap,session=history.liveID,party=PCS.PartyTracking(),event=event}
end
