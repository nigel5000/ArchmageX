local _, PCS = ...
local history, activeLevel, clockAt, online, timeline, sessions, observedLevel
local totalKeys={"damageDone","damageTaken","healthRestored","manaSpent","manaRestored","experience","distance"}
local requestedLevel, requestedAt, requestPending

local function Tracker()
    local tracker=LevelTracker
    if type(tracker)=="table" and type(tracker.ArchiveGameEvent)=="function" then return tracker end
end

function PCS.CaptureEventHistoryContext(context)
    local tracker=Tracker()
    if context and tracker and type(tracker.CaptureEventHistoryPoint)=="function" then
        context.eventStamp=tracker.CaptureEventHistoryPoint()
    end
    return context
end

function PCS.ArchiveEvent(kind,context,...)
    local tracker=Tracker()
    if tracker then tracker.ArchiveGameEvent(kind,context and context.eventStamp,
        context and context.session or history and history.liveID,...) end
end

function PCS.Copy(value)
    if type(value)~="table" then return value end
    local copy={}
    for key,item in pairs(value) do copy[key]=PCS.Copy(item) end
    return copy
end

local function Table(value) return PCS.Public(value) and type(value)=="table" end
local function Nonnegative(value) return PCS.Number(value) and value>=0 end
local function Level(value) return Nonnegative(value) and value>=1 and value<=1000 and value==math.floor(value) end
local function ID(value) return Nonnegative(value) and value>=1 and value==math.floor(value) end
local function NewRecord(stamp)
    local result={started=stamp,stats=PCS.NewStats(),totals={},life={kills=0,deaths=0},spellsCast=0,elapsed=0,
        xpRate={baseXP=0,elapsed=0,sampleXP=0,sampleElapsed=0},money={version=1,earned=0,lost=0,elapsed=0,baseNet=0},
        rowSync={rows={}},regeneration={healthPer5={},manaPer5={}}}
    for _,key in ipairs(totalKeys) do result.totals[key]=0 end
    return result
end

local function Clean(record,stamp)
    if not Table(record) then record=NewRecord(stamp) end
    if not PCS.ValidStats(record.stats) then record.stats=PCS.NewStats();record.incomplete=true end
    for _,key in ipairs({"totals","life","xpRate","money","rowSync","regeneration"}) do
        if not Table(record[key]) then record[key]={};record.incomplete=true end
    end
    for _,key in ipairs(totalKeys) do if not Nonnegative(record.totals[key]) then record.totals[key]=0;record.incomplete=true end end
    for _,key in ipairs({"kills","deaths"}) do if not Nonnegative(record.life[key]) then record.life[key]=0;record.incomplete=true end end
    if not Nonnegative(record.spellsCast) then record.spellsCast=0;record.incomplete=true end
    if not Nonnegative(record.elapsed) then record.elapsed=0 end
    for _,key in ipairs({"baseXP","elapsed","sampleXP","sampleElapsed"}) do
        if not Nonnegative(record.xpRate[key]) then record.xpRate[key]=0;record.incomplete=true end
    end
    for _,key in ipairs({"earned","lost","elapsed"}) do
        if not Nonnegative(record.money[key]) then record.money[key]=0;record.incomplete=true end
    end
    if not PCS.Number(record.money.baseNet) then record.money.baseNet=0 end
    if not Table(record.rowSync.rows) then record.rowSync.rows={};record.incomplete=true end
    local rows={}
    for _,id in ipairs(PCS.defaultOrder) do
        local item=record.rowSync.rows[id]
        if item~=nil then
            local clean={spans={}}
            if Table(item) then
                if PCS.Public(item.hard) and type(item.hard)=="string" then clean.hard=item.hard end
                if Table(item.spans) then
                    for i=1,math.min(64,#item.spans) do
                        local span=item.spans[i]
                        if Table(span) and PCS.Number(span.run) and PCS.Number(span.scope) and PCS.Number(span.generation) and
                            PCS.Number(span.first) and PCS.Number(span.last) and span.last>=span.first and
                            PCS.Public(span.reason) and type(span.reason)=="string" then clean.spans[#clean.spans+1]=PCS.Copy(span)
                        else clean.hard=clean.hard or "Saved coverage information is incomplete." end
                    end
                    if #item.spans>64 then clean.hard=clean.hard or "Earlier unresolved data gaps remain." end
                else clean.hard=clean.hard or "Saved coverage information is incomplete." end
            else clean.hard="Saved coverage information is incomplete." end
            rows[id]=clean
        end
    end
    record.rowSync.rows=rows
    for _,key in ipairs({"healthPer5","manaPer5"}) do
        if not Table(record.regeneration[key]) then record.regeneration[key]={} end
    end
    if not PCS.Number(record.started) then record.started=stamp end
    record.autoReset=PCS.Public(record.autoReset) and record.autoReset==true or nil
    record.autoResetStat=PCS.CatalogText(record.autoResetStat)
    record.autoResetReason=PCS.CatalogText(record.autoResetReason)
    return record
end

local function LevelRecord(level,entered)
    if not Level(level) then return end
    local record=history.levels[level]
    if not record then
        record=NewRecord(PCS.CurrentTimestamp());record.level=level;record.played=0
        record.partialTime=not entered;record.partialStats=not entered
        history.levels[level]=record
        if PCS.CatalogEnsureLevel then PCS.CatalogEnsureLevel(record) end
    end
    return record
end

local function Clock()
    if not history then return end
    local now=PCS.Read(GetTime)
    if not PCS.Number(now) then clockAt=nil;return end
    if online and clockAt and now>=clockAt then
        local delta=now-clockAt
        PCS.AccumulateZoneTime(delta)
        local record=LevelRecord(activeLevel)
        for _,scope in ipairs({history.cumulative,record}) do
            scope.elapsed=scope.elapsed+delta
            scope.xpRate.elapsed=scope.xpRate.elapsed+delta
            scope.money.elapsed=scope.money.elapsed+delta
        end
        history.liveElapsed=history.liveElapsed+delta
        if record then record.played=(record.played or 0)+delta end
    end
    clockAt=online and now or nil
end

function PCS.HistoryLevelChanged(level,confirmed)
    if not history or not Level(level) or level==activeLevel then return end
    if PCS.PollAltitude then PCS.PollAltitude() end
    if PCS.PollCatalog then PCS.PollCatalog() end
    Clock()
    local previous=LevelRecord(activeLevel)
    local stamp=PCS.CurrentTimestamp()
    local entered=Level(activeLevel) and level==activeLevel+1
    if previous then
        previous.ended=stamp;previous.timeToLevel=0;previous.completed=true
    end
    activeLevel=level;history.activeLevel=level
    local record=LevelRecord(level,entered)
    record.ended=nil;record.completed=nil
    timeline[#timeline+1]={at=GetTime(),level=level,session=history.liveID}
    requestPending=true
end

local function CheckLevel()
    if not history then return end
    local level=PCS.Read(UnitLevel,"player")
    -- PLAYER_LEVEL_UP can arrive before UnitLevel changes. Never move back to
    -- the old level while that callback is still propagating.
    if Level(level) and (not activeLevel or level>activeLevel) then PCS.HistoryLevelChanged(level,observedLevel==activeLevel) end
    if online and Level(level) and level==activeLevel then observedLevel=level end
end

function PCS.HistoryContext(at,level)
    if not history then return end
    CheckLevel();Clock()
    local context={session=history.liveID,level=activeLevel,party=PCS.PartyTracking()}
    if PCS.Number(at) then
        for i=#timeline,1,-1 do
            if at>=timeline[i].at then context.session,context.level=timeline[i].session,timeline[i].level;break end
        end
    end
    if Level(level) then context.level=level end
    return context
end

local function Scopes(context,includeArchive)
    context=context or PCS.HistoryContext()
    local scopes={history.cumulative}
    local level=context and LevelRecord(context.level)
    if level then scopes[#scopes+1]=level end
    local archive=context and sessions[context.session]
    if includeArchive and archive then scopes[#scopes+1]=archive end
    return scopes
end

function PCS.HistoryObserve(sample,context)
    if not history then return end
    for _,scope in ipairs(Scopes(context,true)) do PCS.Observe(scope.stats,sample) end
end

function PCS.HistoryCounter(key,amount,context)
    if not history or not PCS.Number(amount) then return end
    PCS.FeedMark("core."..key)
    PCS.PartyCore(key,amount,context)
    if PCS.CatalogCore then PCS.CatalogCore(key,amount,context) end
    if key=="skipped" and amount>0 then PCS.ArchiveEvent("combat_gap",context,amount) end
    for _,scope in ipairs(Scopes(context,true)) do
        if key=="kills" or key=="deaths" then scope.life[key]=scope.life[key]+amount
        elseif key=="skipped" then scope.stats.skipped=scope.stats.skipped+amount
        elseif key=="spellsCast" then scope.spellsCast=scope.spellsCast+amount end
    end
end

function PCS.HistoryTotal(key,amount,context)
    if not history or not PCS.Number(amount) or amount==0 then return end
    PCS.FeedMark("core."..key)
    PCS.PartyCore(key,amount,context)
    if PCS.CatalogCore then PCS.CatalogCore(key,amount,context) end
    if key=="experience" and PCS.CatalogXP then PCS.CatalogXP(amount,context) end
    if key=="manaSpent" or key=="manaRestored" or key=="healthRestored" then
        PCS.ArchiveEvent("resource",context,key,amount)
    end
    for _,scope in ipairs(Scopes(context,true)) do
        if scope.totals[key]~=nil then scope.totals[key]=math.max(0,scope.totals[key]+amount) end
    end
end

function PCS.HistoryMoney(key,amount)
    if not history then return end
    PCS.FeedMark("money."..key)
    if PCS.CatalogMoney then PCS.CatalogMoney(key,amount) end
    for _,scope in ipairs(Scopes()) do scope.money[key]=scope.money[key]+amount end
end

function PCS.HistorySampleExperienceRate()
    if not history then return end
    CheckLevel();Clock()
    local function Sample(scope)
        scope.xpRate.sampleXP=math.max(0,scope.totals.experience-scope.xpRate.baseXP)
        scope.xpRate.sampleElapsed=scope.xpRate.elapsed
    end
    Sample(history.cumulative)
    -- A rollover award can contribute to both sides of a level boundary.
    for _,record in pairs(history.levels) do Sample(record) end
end

local function SpanMatches(span,fight)
    if PCS.VerificationSpanMatches then return PCS.VerificationSpanMatches(span,fight) end
    return Table(span) and span.run==fight.syncRun and span.generation==fight.syncGeneration and
        (span.scope==fight.syncScope or span.scope==fight.syncScope-1) and
        PCS.Number(span.first) and PCS.Number(span.last) and span.first>=fight.started-0.5 and span.last<=fight.ended and
        (not fight.syncAfter or span.first>fight.syncAfter)
end

function PCS.HistoryGap(id,item,context)
    if not history then return end
    for _,scope in ipairs(Scopes(context,true)) do
        local prior=scope.rowSync.rows[id] or {spans={}};scope.rowSync.rows[id]=prior
        if item.hard then prior.hard=PCS.GapHardReason(id,prior.hard,item.hard) end
        for _,span in ipairs(item.spans or {}) do
            local last=prior.spans[#prior.spans]
            if last and last.run==span.run and last.scope==span.scope and last.generation==span.generation then
                last.first,last.last=math.min(last.first,span.first),math.max(last.last,span.last)
            else
                if #prior.spans>=64 then table.remove(prior.spans,1);prior.hard=prior.hard or "Earlier unresolved data gaps remain." end
                prior.spans[#prior.spans+1]=PCS.Copy(span)
            end
        end
    end
end

local function VerifyScope(scope,key,fight)
    local item=scope.rowSync.rows[key]
    if item and Table(item.spans) then
        for i=#item.spans,1,-1 do if SpanMatches(item.spans[i],fight) then table.remove(item.spans,i) end end
    end
end

function PCS.HistoryNativeCorrection(key,correction,fight)
    if not history or not fight.historyStart then return true end
    CheckLevel();Clock()
    local first,last=fight.historyStart,fight.historyEnd or PCS.HistoryContext()
    if PCS.CatalogNativeCorrection then PCS.CatalogNativeCorrection(key,correction,fight) end
    PCS.ArchiveEvent("combat_correction",last,key,correction,first.level,last.level)
    history.cumulative.totals[key]=math.max(0,history.cumulative.totals[key]+correction)
    VerifyScope(history.cumulative,key,fight)
    local reason="This native fight crossed a reset or level boundary; its exact per-period split is unavailable."
    local function Correct(scope,same)
        if not scope then return end
        if same then scope.totals[key]=math.max(0,scope.totals[key]+correction);VerifyScope(scope,key,fight)
        else
            local item=scope.rowSync.rows[key] or {spans={}};scope.rowSync.rows[key]=item
            item.hard=item.hard or reason
        end
    end
    -- Native totals can prove a whole fight, never invent its allocation across
    -- level/session boundaries. Cumulative can still use the authoritative sum.
    local sameSession=first.session==last.session
    local sameLevel=first.level==last.level
    if sameLevel and Level(first.level) then Correct(LevelRecord(first.level),true)
    else
        for level,scope in pairs(history.levels) do
            if (not Level(first.level) or level>=first.level) and (not Level(last.level) or level<=last.level) then Correct(scope,false) end
        end
    end
    if sameSession then Correct(sessions[first.session],true)
    else
        for id,scope in pairs(sessions) do if id>=first.session and id<=last.session then Correct(scope,false) end end
    end
    local live=sameSession and first.session==history.liveID
    if not sameSession and last.session==history.liveID then PCS.MarkRowGap(key,reason,nil,true,true) end
    return live
end

function PCS.HistoryDesyncReason(scope,id)
    if not scope then return end
    if PCS.IsLiveValueRow(id) then return end
    if PCS.rowDefinitions[id] and PCS.rowDefinitions[id].catalog then return PCS.CatalogReason(id,scope) end
    if scope.incomplete then return "Some saved fields were incomplete and could not be reconstructed." end
    local item=scope.rowSync.rows[id]
    if Table(item) then
        if type(item.hard)=="string" then return PCS.SavedGapText(id,item.hard).." Earlier coverage cannot be revalidated by later observations." end
        if Table(item.spans) and #item.spans>0 then return "Some observations need a complete matching native fight." end
    end
    if scope==history.cumulative or scope==history.levels[activeLevel] then return PCS.RowPauseReason(id) end
end

local function SnapshotLive()
    return {started=PCS.db.trackingStarted,stats=PCS.Copy(PCS.stats),totals=PCS.Copy(PCS.db.totals),
        life={kills=PCS.life.kills,deaths=PCS.life.deaths},spellsCast=PCS.db.spellsCast,
        xpRate=PCS.Copy(PCS.db.xpRate),money=PCS.Copy(PCS.db.money),rowSync=PCS.Copy(PCS.db.rowSync),
        elapsed=history and history.liveElapsed or 0,regeneration=PCS.Copy(PCS.regeneration or {healthPer5={},manaPer5={}}),
        timeToLevel=PCS.TimeToNextLevel(),naturalRegen=PCS.db.includeNaturalRegen,catalog=PCS.db.catalog and PCS.Copy(PCS.db.catalog)}
end

function PCS.PersonalStatsLiveSnapshot() return SnapshotLive() end

local emptyReading={healthPer5={},manaPer5={}}
local lastReading,lastCumulative,lastLevel

-- RefreshRegeneration publishes a new reading made of public scalar fields.
-- Check both directions so a field disappearing (e.g. remaining) is a change.
local function SameRates(a,b)
    for key,value in pairs(a) do if b[key]~=value then return false end end
    for key in pairs(b) do if a[key]==nil then return false end end
    return true
end

function PCS.PollHistory()
    if not history then return end
    CheckLevel();Clock()
    local level=LevelRecord(activeLevel)
    if online then PCS.PollZoneTime(clockAt) end
    PCS.PollLevelXPAwards()
    local reading=PCS.regeneration or emptyReading
    local changed=reading~=lastReading and (not lastReading or reading.basis~=lastReading.basis
        or not SameRates(reading.healthPer5,lastReading.healthPer5)
        or not SameRates(reading.manaPer5,lastReading.manaPer5))
    if changed or history.cumulative~=lastCumulative then history.cumulative.regeneration=PCS.Copy(reading) end
    if level and (changed or level~=lastLevel) then level.regeneration=PCS.Copy(reading) end
    lastReading,lastCumulative,lastLevel=reading,history.cumulative,level
    for _,scope in ipairs({history.cumulative,level}) do
        scope.timeToLevel=PCS.TimeToNextLevel(PCS.ExperiencePerHour(scope.xpRate))
    end
    if requestPending and online and type(RequestTimePlayed)=="function" and
        (activeLevel~=PCS.levelTripCap or observedLevel==activeLevel) then
        local now=GetTime()
        if not requestedAt or now-requestedAt>=2 then
            requestedLevel,requestedAt,requestPending=activeLevel,now,false
            pcall(RequestTimePlayed)
        end
    end
end

function PCS.ArchiveLive()
    if not history then return end
    PCS.PollHistory()
    local record=SnapshotLive()
    record.id,record.ended,record.endLevel=history.liveID,PCS.CurrentTimestamp(),activeLevel
    record.startLevel=history.liveStartLevel
    history.sessions[#history.sessions+1]=record;sessions[record.id]=record
    history.serial=history.serial+1;history.liveID=history.serial
    history.liveStartLevel=activeLevel;history.liveElapsed=0
    timeline[#timeline+1]={at=GetTime(),level=activeLevel,session=history.liveID}
    return record
end

function PCS.HistoryTimePlayed(total,atLevel)
    if not history or not Nonnegative(total) or not Nonnegative(atLevel) or atLevel>total then return end
    if PCS.Number(history.lastNativeTotal) and total<history.lastNativeTotal then return end
    CheckLevel();Clock()
    PCS.ObserveZoneTimePlayed(total)
    if requestedLevel and requestedLevel~=activeLevel then requestPending=true;return end
    local scope=LevelRecord(activeLevel)
    if not scope then return end
    local capLevel=activeLevel==PCS.levelTripCap
    if capLevel and observedLevel~=activeLevel then requestPending=true;return end
    local start=total-atLevel
    -- Consecutive authoritative level-start totals also recover the completed
    -- level's duration, including time spent there before this addon upgrade.
    local previous=history.levels[activeLevel-1]
    if previous and PCS.Number(previous.nativeStartTotal) and start<=previous.nativeStartTotal and (previous.played or 0)>1 then
        -- A reply requested just before level-up can arrive afterward. It
        -- describes the old level; do not replace the new level's timer.
        requestPending=true;return
    end
    if previous and PCS.Number(previous.nativeStartTotal) and start>=previous.nativeStartTotal then
        previous.played=start-previous.nativeStartTotal;previous.partialTime=false;previous.nativeTime=true
    end
    scope.played=atLevel;scope.nativeStartTotal=start;scope.partialTime=false;scope.nativeTime=true
    history.lastNativeTotal=total
    requestedLevel=nil
end

local function RecoverSavedKills()
    if PCS.Public(history.killXPRecovery) and history.killXPRecovery==true then return end
    history.killXPRecovery=true
    local sum,recovered=0,false
    for _,scope in pairs(history.levels) do
        local log=scope.levelXPAwards
        local credited=0
        if Table(log) then
            for i=3,#log,PCS.levelXPStride do if PCS.Public(log[i]) and log[i]==1 then credited=credited+1 end end
        end
        -- Previous versions didn't save which markers overlapped with
        -- final-blow events. Raise the minimum, never sum the two totals.
        if credited>scope.life.kills then
            scope.life.kills=credited
            scope.killXPRecovered=true
            recovered=true
        end
        sum=sum+scope.life.kills
    end
    if recovered and sum>history.cumulative.life.kills then
        history.cumulative.life.kills=sum
        history.cumulative.killXPRecovered=true
    end
end

function PCS.InitializeHistory()
    local saved=PCS.db.history
    if not Table(saved) or not PCS.Public(saved.version) or saved.version~=1 then
        if saved~=nil then PCS.db.historyBackup=saved end
        saved={version=1,serial=1,liveID=1,liveElapsed=0,sessions={},levels={}}
        saved.cumulative=SnapshotLive();saved.cumulative.imported=true
    end
    history=saved;PCS.db.history=history;PCS.history=history
    history.cumulative=Clean(history.cumulative,PCS.db.trackingStarted)
    if not Table(history.sessions) then history.sessions={} end
    if not Table(history.levels) then history.levels={} end
    if not ID(history.serial) then history.serial=1 end
    if not ID(history.liveID) then history.liveID=history.serial end
    if not Nonnegative(history.liveElapsed) then history.liveElapsed=0 end
    sessions={}
    for i,record in ipairs(history.sessions) do
        record=Clean(record,PCS.db.trackingStarted);history.sessions[i]=record
        if not ID(record.id) or sessions[record.id] then
            local id=math.max(history.serial,i)
            while sessions[id] do id=id+1 end
            record.id=id
        end
        sessions[record.id]=record;history.serial=math.max(history.serial,record.id+1)
    end
    history.serial=math.max(history.serial,history.liveID);history.liveID=history.serial
    local invalid={}
    for level,record in pairs(history.levels) do
        if Level(level) then
            record=Clean(record,PCS.CurrentTimestamp());history.levels[level]=record;record.level=level
            if not Nonnegative(record.played) then record.played=0;record.partialTime=true end
        else invalid[#invalid+1]=level end
    end
    if #invalid>0 then
        if not Table(history.unrecognizedLevels) then history.unrecognizedLevels={} end
        for _,level in ipairs(invalid) do history.unrecognizedLevels[level]=history.levels[level];history.levels[level]=nil end
    end
    RecoverSavedKills()
    activeLevel=PCS.Read(UnitLevel,"player")
    if not Level(activeLevel) then activeLevel=Level(history.activeLevel) and history.activeLevel or nil end
    if Level(history.activeLevel) and activeLevel and history.activeLevel~=activeLevel then
        local previous=history.levels[history.activeLevel]
        if previous then
            previous.completed=true;previous.timeToLevel=0
        end
    end
    history.activeLevel=activeLevel
    if not Level(history.liveStartLevel) then history.liveStartLevel=activeLevel end
    LevelRecord(activeLevel)
    observedLevel=nil
    timeline={{at=GetTime(),level=activeLevel,session=history.liveID}}
    online=PCS.Read(IsLoggedIn)==true;clockAt=online and PCS.Read(GetTime) or nil
    PCS.InitializeZoneTime(history,online)
    -- Initial upgrade must preserve existing coverage without pretending that
    -- its old samples can be assigned to the player's current level.
    if history.cumulative.imported then history.cumulative.rowSync=PCS.Copy(PCS.db.rowSync);history.cumulative.imported=nil end
    requestPending=true;requestedAt=nil;requestedLevel=nil
    local frame=CreateFrame("Frame");PCS.historyFrame=frame
    frame:SetScript("OnEvent",function(_,event,first,second)
        if event=="PLAYER_LOGIN" or event=="PLAYER_ENTERING_WORLD" or event=="LOADING_SCREEN_DISABLED" then
            Clock()
            if event=="LOADING_SCREEN_DISABLED" and not online then return end
            if not online then online=true;clockAt=GetTime();requestPending=true end
            CheckLevel()
            PCS.UpdateZoneTime(true)
        elseif event=="PLAYER_LEAVING_WORLD" or event=="LOADING_SCREEN_ENABLED" then
            Clock();PCS.UpdateZoneTime(false)
        elseif event=="ZONE_CHANGED" or event=="ZONE_CHANGED_NEW_AREA" or event=="ZONE_CHANGED_INDOORS" then
            if online then Clock();PCS.UpdateZoneTime() end
        elseif event=="PLAYER_LEVEL_UP" then PCS.HistoryLevelChanged(first)
        elseif event=="TIME_PLAYED_MSG" then PCS.HistoryTimePlayed(first,second)
        elseif event=="PLAYER_LOGOUT" then PCS.PollHistory();Clock();online=false;clockAt=nil end
    end)
    for _,event in ipairs({"PLAYER_LOGIN","PLAYER_ENTERING_WORLD","PLAYER_LEAVING_WORLD","LOADING_SCREEN_ENABLED","LOADING_SCREEN_DISABLED",
        "PLAYER_LEVEL_UP","TIME_PLAYED_MSG","PLAYER_LOGOUT","ZONE_CHANGED","ZONE_CHANGED_NEW_AREA","ZONE_CHANGED_INDOORS"}) do
        pcall(frame.RegisterEvent,frame,event)
    end
    PCS.PollHistory()
end
