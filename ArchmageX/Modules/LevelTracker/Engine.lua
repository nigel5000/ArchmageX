local ADDON, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("LevelTracker") or _AMX
local history,activeLevel,clockAt,online,observedLevel,loading
local requestPending,requestedAt,requestedLevel
local xpLevel,xpValue,xpMax,xpHint,pendingXP
local dead,revive
local pendingLogin,loginRecorded
local function Nonnegative(v) return PCS.Number(v) and v>=0 end
local function Level(v) return Nonnegative(v) and v>=1 and v<=1000 and v==math.floor(v) end

local function Record(level,entered)
    if not Level(level) then return end
    local rec=history.levels[level]
    if not rec then
        rec={level=level,started=PCS.CurrentTimestamp(),elapsed=0,played=0,partialTime=not entered,life={deaths=0}}
        history.levels[level]=rec
    end
    return rec
end

local function Clock()
    local now=PCS.Read(GetTime)
    if not PCS.Number(now) then clockAt=nil;return end
    if online and clockAt and now>=clockAt then
        local dt=now-clockAt
        local rec=Record(activeLevel)
        PCS.AccumulateZoneTime(dt)
        if rec then
            PCS.RecordLevelActivity(rec,rec.elapsed,rec.elapsed+dt)
            PCS.RecordJourneyReplaySpan(rec,rec.elapsed,rec.elapsed+dt)
            PCS.RecordJourneyDotState(rec,rec.elapsed,rec.elapsed+dt)
            rec.elapsed,rec.played=rec.elapsed+dt,rec.played+dt
        end
    end
    clockAt=online and now or nil
end

local function ChangeLevel(level,confirmed)
    if not Level(level) or level==activeLevel or activeLevel and level<activeLevel then return end
    Clock()
    local previous=Record(activeLevel)
    local entered=Level(activeLevel) and level==activeLevel+1
    local finished=online and confirmed~=false and entered
    if previous then
        previous.ended,previous.completed=PCS.CurrentTimestamp(),true
        PCS.ArchiveLevelProgress(history,previous,finished)
        if finished then PCS.RecordLevelUp(previous) end
    end
    activeLevel,history.activeLevel,history.levelProgress=level,level,nil
    local rec=Record(level,entered)
    rec.ended,rec.completed=nil,nil
    if level==PCS.levelTripCap and finished and previous and Nonnegative(previous.nativeStartTotal) and Nonnegative(previous.played) then
        PCS.CacheLevelJourney(history,previous.nativeStartTotal+previous.played,false)
    end
    requestPending=true
end

local function CheckLevel()
    local level=PCS.Read(UnitLevel,"player")
    if Level(level) and (not activeLevel or level>activeLevel) then ChangeLevel(level,observedLevel==activeLevel) end
    if online and level==activeLevel then observedLevel=level end
end

function PCS.CaptureEventHistoryPoint()
    local rec=history and activeLevel and history.levels[activeLevel]
    if not rec then return end
    local now=PCS.Read(GetTime)
    if not PCS.Number(now) then return end
    local delta=online and clockAt and math.max(0,now-clockAt) or 0
    return PCS.NewEventHistoryPoint(now,activeLevel,rec.elapsed+delta,online and not loading)
end

function PCS.HistoryContext()
    if not history then return end
    CheckLevel();Clock()
    return {level=activeLevel}
end

local function ReadXP()
    local level,xp,maximum=PCS.Read(UnitLevel,"player"),PCS.Read(UnitXP,"player"),PCS.Read(UnitXPMax,"player")
    if Level(level) and Nonnegative(xp) and Nonnegative(maximum) and xp<=maximum then return level,xp,maximum end
end

function PCS.LevelProgressXP(expected)
    if xpLevel==expected and not pendingXP and (not xpHint or xpLevel>=xpHint and PCS.Read(UnitLevel,"player")==xpLevel) then
        return xpValue,xpMax
    end
end

local function ReadXPUpdate()
    if not pendingXP then return end
    local observed,value,maximum=ReadXP()
    if not observed then xpLevel,xpValue,xpMax,pendingXP=nil,nil,nil,nil;return end
    local level=math.max(observed,xpHint or observed)
    if xpLevel then
        if level==xpLevel and (value<xpValue or maximum~=xpMax) and GetTime()-pendingXP<.5 then return end
        local amount
        if level==xpLevel and value>=xpValue and maximum==xpMax then amount=value-xpValue
        elseif level==xpLevel+1 and xpMax>0 then amount=xpMax-xpValue+value end
        if amount and amount>0 then
            PCS.ObserveLevelXPAward(xpLevel,xpValue,xpMax,level,maximum,amount)
            local function Rate(rec,gain)
                if not rec or gain<=0 then return end
                local rate=rec.xpRate or {};rec.xpRate=rate
                rate.sampleXP=(rate.sampleXP or 0)+gain
                rate.sampleElapsed=math.max(1,rec.elapsed)
            end
            if level==xpLevel+1 then Rate(Record(xpLevel),xpMax-xpValue);Rate(Record(level),value)
            else Rate(Record(level),amount) end
        end
    end
    xpLevel,xpValue,xpMax,pendingXP=level,value,maximum,nil
    if xpHint and observed>=xpHint then xpHint=nil end
end

local function RecordDeath()
    if dead then return end
    dead,revive=true,false
    local context=PCS.HistoryContext()
    local rec=context and Record(context.level)
    if rec then rec.life.deaths=rec.life.deaths+1;PCS.RecordLevelDeath(context) end
end

local function UpdateDeath()
    local fn=UnitIsDeadOrGhost
    if type(fn)~="function" then return end
    local ok,value=pcall(fn,"player")
    if not ok or not PCS.Public(value) then return end
    if value==true then RecordDeath()
    elseif revive then dead,revive=false,false end
end

local function RecordLogin(rec)
    if not pendingLogin or not rec or observedLevel~=rec.level then return end
    local stamp=PCS.LevelMilestoneStamp(rec)
    if stamp and PCS.RecordLevelMilestone(PCS.levelMilestoneKind.login,pendingLogin,stamp) then
        pendingLogin,loginRecorded=nil,true
    end
end

function PCS.PollHistory()
    if not history then return end
    CheckLevel();Clock()
    local rec=Record(activeLevel)
    if online and not loading then
        UpdateDeath();ReadXPUpdate()
        RecordLogin(rec)
        PCS.UpdateLevelActivity(clockAt,nil,rec);PCS.PollZoneTime(clockAt)
        PCS.UpdateJourneyDotState(clockAt,nil,rec);PCS.PollJourneyRoute(rec,clockAt)
        PCS.PollLevelXPAwards()
        PCS.PollLevelMilestoneKills();PCS.PollLevelSetMilestones()
        local xp,maximum=PCS.LevelProgressXP(activeLevel)
        if rec and xp~=nil then PCS.ObserveLevelProgress(history,activeLevel,rec.elapsed,xp,maximum) end
        PCS.PollLevelForecasts()
    else
        PCS.PollLevelXPAwards()
    end
    if requestPending and online and not loading and type(RequestTimePlayed)=="function" and
        (activeLevel~=PCS.levelTripCap or observedLevel==activeLevel) then
        local now=GetTime()
        if not requestedAt or now-requestedAt>=2 then
            requestedLevel,requestedAt,requestPending=activeLevel,now,false
            pcall(RequestTimePlayed)
        end
    end
end

function PCS.HistoryTimePlayed(total,atLevel)
    if not history or not Nonnegative(total) or not Nonnegative(atLevel) or atLevel>total then return end
    if PCS.Number(history.lastNativeTotal) and total<history.lastNativeTotal then return end
    CheckLevel();Clock()
    PCS.ObserveZoneTimePlayed(total)
    if requestedLevel and requestedLevel~=activeLevel then requestPending=true;return end
    local scope=Record(activeLevel)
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
    local frozen,confirmed
    if capLevel then frozen,confirmed=PCS.SavedJourneyArrival(scope) end
    if confirmed then start=frozen end
    if not confirmed and previous and PCS.Number(previous.nativeStartTotal) and start>=previous.nativeStartTotal then
        previous.played=start-previous.nativeStartTotal;previous.partialTime=false;previous.nativeTime=true
    end
    if not PCS.Number(scope.nativeStartTotal) or scope.nativeStartTotal~=start or scope.played~=atLevel then
        PCS.levelMilestoneRevision=PCS.levelMilestoneRevision+1
    end
    scope.played=atLevel;scope.nativeStartTotal=start;scope.partialTime=false;scope.nativeTime=true
    if capLevel and not confirmed then PCS.CacheLevelJourney(history,start,true) end
    history.lastNativeTotal=total
    requestedLevel=nil
end

local function Initialize()
    PCS.LoadTrackerDatabase()
    history=PCS.history
    if PCS.CompactEventHistory then PCS.CompactEventHistory() end
    PCS.InitializeLevelMilestoneFilters()
    for level,rec in pairs(history.levels) do
        if Level(level) and type(rec)=="table" then
            rec.level=level
            if not Nonnegative(rec.elapsed) then rec.elapsed=0 end
            if not Nonnegative(rec.played) then rec.played=rec.elapsed;rec.partialTime=true end
            if type(rec.life)~="table" then rec.life={} end
            if not Nonnegative(rec.life.deaths) then rec.life.deaths=0 end
            PCS.CleanArchivedLevelProgress(rec,level)
            PCS.CleanLevelXPLog(rec,level)
            PCS.CleanJourneyReplaySpans(rec)
            PCS.CleanJourneyRoute(rec)
            PCS.CleanJourneyDotState(rec)
            PCS.CleanLevelMilestones(rec)
            PCS.CleanLevelActivity(rec)
        end
    end
    activeLevel=PCS.Read(UnitLevel,"player")
    if not Level(activeLevel) then activeLevel=Level(history.activeLevel) and history.activeLevel or nil end
    if activeLevel and Level(history.activeLevel) and activeLevel>history.activeLevel then
        local previous=Record(history.activeLevel)
        if previous then
            previous.completed=true
            PCS.InitializeLevelProgress(history,previous.level,previous.elapsed)
            PCS.ArchiveLevelProgress(history,previous,false)
        end
    end
    history.activeLevel=activeLevel
    local rec=Record(activeLevel)
    PCS.InitializeLevelProgress(history,activeLevel,rec and rec.elapsed)
    PCS.InitializeLevelJourney(history)
    online=PCS.Read(IsLoggedIn)==true;clockAt=online and PCS.Read(GetTime) or nil
    PCS.InitializeZoneTime(history,online)
    PCS.ResetJourneyRoute()
    PCS.UpdateLevelActivity(clockAt,online,rec)
    PCS.UpdateJourneyDotState(clockAt,true)
    PCS.RecoverLevelWorldTime()
    PCS.InitializeLevelMilestoneEvents()
    PCS.InitializeLevelSetMilestones()
    xpLevel,xpValue,xpMax=ReadXP()
    dead=PCS.Read(UnitIsDeadOrGhost,"player")==true
    requestPending=true
    PCS.PollHistory()
    PCS.RefreshLevelTrackerPopout()
end

local function CaptureLocatedMilestone()
    if not online then return end
    local context=PCS.HistoryContext()
    local rec=context and Record(context.level)
    if not loading then PCS.PollJourneyRoute(rec,clockAt,true) end
    return PCS.LevelMilestoneStamp(rec)
end

local function CaptureSkillMilestone()
    if online and not loading then Clock();return CaptureLocatedMilestone() end
end

local travelEvents={"UNIT_SPELLCAST_START","UNIT_SPELLCAST_SUCCEEDED","UNIT_SPELLCAST_FAILED",
    "UNIT_SPELLCAST_FAILED_QUIET","UNIT_SPELLCAST_INTERRUPTED","UNIT_SPELLCAST_STOP",
    "UNIT_SPELLCAST_CHANNEL_START","UNIT_SPELLCAST_CHANNEL_STOP"}
local travelLookup={}
for _,event in ipairs(travelEvents) do travelLookup[event]=true end
local f=CreateFrame("Frame")
PCS.events=f
f:RegisterEvent("ADDON_LOADED")
f:SetScript("OnEvent",function(self,event,first,...)
    if event=="ADDON_LOADED" then
        if first~=ADDON then
            if first=="PersonalCombatStats" and PCS.db then PCS.MigrateLegacyTracker(PCS.db,PersonalCombatStatsDB) end
            return
        end
        Initialize()
        if PCS.InitializeClassTrainerHook then PCS.InitializeClassTrainerHook() end
        for _,name in ipairs(travelEvents) do
            local ok,registered=pcall(self.RegisterUnitEvent,self,name,"player")
            if not ok or (PCS.Public(registered) and registered==false) then pcall(self.RegisterEvent,self,name) end
        end
        for _,name in ipairs({"PLAYER_LOGIN","PLAYER_ENTERING_WORLD","PLAYER_LEAVING_WORLD","LOADING_SCREEN_ENABLED","LOADING_SCREEN_DISABLED",
            "PLAYER_LEVEL_UP","PLAYER_XP_UPDATE","TIME_PLAYED_MSG","PLAYER_LOGOUT","PLAYER_CONTROL_GAINED","PLAYER_CONTROL_LOST","PLAYER_FLAGS_CHANGED",
            "PLAYER_DEAD","PLAYER_ALIVE","PLAYER_UNGHOST","PLAYER_MOUNT_DISPLAY_CHANGED","UPDATE_EXHAUSTION",
            "ZONE_CHANGED","ZONE_CHANGED_NEW_AREA","ZONE_CHANGED_INDOORS","PARTY_KILL","PLAYER_TARGET_CHANGED","NAME_PLATE_UNIT_ADDED","LOOT_OPENED",
            "QUEST_TURNED_IN","CHAT_MSG_COMBAT_XP_GAIN","CHAT_MSG_SYSTEM","UI_INFO_MESSAGE","PLAYER_REGEN_DISABLED",
            "PLAYER_REGEN_ENABLED","MERCHANT_SHOW","MERCHANT_CLOSED","ACTIVE_TALENT_GROUP_CHANGED","PLAYER_TALENT_UPDATE",
            "TRAINER_SHOW","TRAINER_UPDATE","TRAINER_CLOSED","LEARNED_SPELL_IN_SKILL_LINE","LEARNED_SPELL_IN_TAB","SPELLS_CHANGED","SPELL_DATA_LOAD_RESULT",
            "CHAT_MSG_SKILL","SKILL_LINES_CHANGED","CHAT_MSG_LOOT","TRADE_SKILL_ITEM_CRAFTED_RESULT","LOOT_READY","LOOT_CLOSED"}) do
            pcall(self.RegisterEvent,self,name)
        end
        return
    end
    if not history then return end
    if travelLookup[event] then
        local cast,spell=...
        if PCS.Public(first) and first=="player" then
            if online and not loading then PCS.TradeCast(event,cast,spell,CaptureSkillMilestone) end
            PCS.ArchiveGameEvent("cast",nil,nil,event,spell,cast)
            if event=="UNIT_SPELLCAST_START" and PCS.Number(spell) and (spell==63645 or spell==63644) and online and not loading then
                PCS.SuppressClassTrainer(6)
            elseif event=="UNIT_SPELLCAST_SUCCEEDED" and PCS.Number(spell) and (spell==63645 or spell==63644) and online and not loading then
                PCS.SuppressClassTrainer(3)
                PCS.CheckLevelSpecGroupSoon()
            end
        end
        if event~="UNIT_SPELLCAST_STOP" and event~="UNIT_SPELLCAST_CHANNEL_START" and event~="UNIT_SPELLCAST_CHANNEL_STOP" then
            PCS.LevelTravelCastEvent(event,first,cast,spell,CaptureLocatedMilestone)
        end
    elseif event=="ACTIVE_TALENT_GROUP_CHANGED" then
        if online and not loading then PCS.SuppressClassTrainer(3);PCS.LevelSpecGroupChanged(first,(...),CaptureLocatedMilestone) end
    elseif event=="PLAYER_TALENT_UPDATE" then
        if online and not loading then PCS.CheckLevelSpecGroupSoon() end
    elseif event=="PLAYER_LOGIN" or event=="PLAYER_ENTERING_WORLD" or event=="LOADING_SCREEN_DISABLED" then
        Clock()
        if event=="LOADING_SCREEN_DISABLED" and not online then return end
        if not online then online=true;clockAt=GetTime();requestPending=true end
        if PCS.SyncTheme then PCS.SyncTheme() end
        loading=false
        if event=="PLAYER_ENTERING_WORLD" then PCS.ResetTradeContext(true) end
        PCS.SeedLevelSpecGroup()
        CheckLevel()
        local rec=Record(activeLevel)
        PCS.UpdateZoneTime(true);PCS.PollJourneyRoute(rec,clockAt)
        PCS.InvalidateEventLocation()
        if event=="PLAYER_ENTERING_WORLD" then PCS.ArchiveGameEvent("world",nil,nil,event,first,...)
        else PCS.ArchiveGameEvent("world",nil,nil,event) end
        PCS.UpdateLevelActivity(clockAt,true,rec);PCS.UpdateJourneyDotState(clockAt,true)
        if not pendingXP and not xpHint then xpLevel,xpValue,xpMax=ReadXP() end
        if event=="PLAYER_ENTERING_WORLD" and not loginRecorded and not pendingLogin and
            PCS.Public(first) and first==true then
            local reloading=...
            if PCS.Public(reloading) and reloading==false then
                local timestamp=PCS.CurrentTimestamp()
                pendingLogin=timestamp and PCS.Read(date,"%Y-%m-%d %H:%M:%S",timestamp) or "Session started"
            end
        end
        RecordLogin(rec)
    elseif event=="PLAYER_LEAVING_WORLD" or event=="LOADING_SCREEN_ENABLED" then
        PCS.ResetTradeContext(false)
        Clock()
        PCS.ArchiveGameEvent("world",nil,nil,event)
        loading=true;PCS.UpdateZoneTime(false);PCS.ResetJourneyRoute();PCS.InvalidateEventLocation()
        PCS.UpdateLevelActivity(nil,false,Record(activeLevel));PCS.UpdateJourneyDotState(nil)
    elseif event=="PLAYER_LEVEL_UP" then
        if Level(first) then xpHint=first;ChangeLevel(first) end
        ReadXPUpdate()
    elseif event=="PLAYER_XP_UPDATE" and PCS.Public(first) and first=="player" then
        CheckLevel();Clock();pendingXP=pendingXP or GetTime();ReadXPUpdate()
    elseif event=="TIME_PLAYED_MSG" then PCS.HistoryTimePlayed(first,...)
    elseif event=="PLAYER_LOGOUT" then
        PCS.PollHistory();PCS.PollLevelXPAwards(true);PCS.PollLevelMilestoneKills(true);Clock()
        if online then PCS.PollLevelSpecSwitch(CaptureLocatedMilestone,true) end
        PCS.ArchiveGameEvent("world",nil,nil,event);PCS.FlushEventHistory()
        online=false;clockAt=nil
    elseif event=="ZONE_CHANGED" or event=="ZONE_CHANGED_NEW_AREA" or event=="ZONE_CHANGED_INDOORS" then
        if online and not loading then
            Clock();PCS.UpdateZoneTime();PCS.PollJourneyRoute(Record(activeLevel),clockAt)
            PCS.InvalidateEventLocation()
            PCS.ArchiveGameEvent("zone",nil,nil,event)
        end
    elseif event=="PLAYER_CONTROL_GAINED" or event=="PLAYER_CONTROL_LOST" or event=="UPDATE_EXHAUSTION" or
        event=="PLAYER_FLAGS_CHANGED" and PCS.Public(first) and first=="player" then
        if online and not loading then Clock();local rec=Record(activeLevel);PCS.UpdateLevelActivity(clockAt,nil,rec,true);PCS.UpdateJourneyDotState(clockAt,true,rec) end
    elseif event=="PLAYER_DEAD" or event=="PLAYER_ALIVE" or event=="PLAYER_UNGHOST" or event=="PLAYER_MOUNT_DISPLAY_CHANGED" then
        if event=="PLAYER_DEAD" then RecordDeath()
        elseif event=="PLAYER_ALIVE" or event=="PLAYER_UNGHOST" then revive=true;UpdateDeath() end
        if online then Clock();PCS.UpdateJourneyDotState(clockAt,true,not loading and Record(activeLevel) or nil) end
    elseif event=="PLAYER_REGEN_DISABLED" or event=="PLAYER_REGEN_ENABLED" then
        PCS.ArchiveGameEvent("combat",nil,nil,event=="PLAYER_REGEN_DISABLED")
    elseif event=="MERCHANT_SHOW" or event=="MERCHANT_CLOSED" then
        PCS.ArchiveGameEvent("merchant",nil,nil,event=="MERCHANT_SHOW")
    elseif event=="QUEST_TURNED_IN" then
        local xp,copper=...
        local name=PCS.Number(first) and PCS.Read(C_QuestLog and C_QuestLog.GetTitleForQuestID,first)
        PCS.ArchiveGameEvent("quest_turn_in",nil,nil,first,xp,copper,name)
        PCS.LevelXPSource(event,first,...)
    elseif event=="PARTY_KILL" then PCS.RecordMilestoneKill(first,...,PCS.Read(UnitGUID,"player"))
    elseif event=="PLAYER_TARGET_CHANGED" or event=="NAME_PLATE_UNIT_ADDED" then
        local unit=event=="PLAYER_TARGET_CHANGED" and "target" or first
        if PCS.Public(unit) and type(unit)=="string" then
            PCS.ObserveMilestoneUnit(PCS.Read(UnitGUID,unit),PCS.Read(UnitName,unit),PCS.Read(UnitClassification,unit),unit)
        end
    elseif event=="LOOT_OPENED" then
        if online and not loading then PCS.TradeEvent(event,first,CaptureSkillMilestone) end
        if PCS.Read(IsFishingLoot)~=true then PCS.RecordMilestoneLoot(PCS.Read(GetNumLootItems)) end
    elseif event=="LOOT_READY" or event=="LOOT_CLOSED" or event=="CHAT_MSG_LOOT" or event=="CHAT_MSG_SKILL"
        or event=="SKILL_LINES_CHANGED" or event=="TRADE_SKILL_ITEM_CRAFTED_RESULT" then
        if online and not loading then PCS.TradeEvent(event,first,CaptureSkillMilestone) end
    elseif event=="TRAINER_SHOW" or event=="TRAINER_UPDATE" or event=="TRAINER_CLOSED"
        or event=="LEARNED_SPELL_IN_SKILL_LINE" or event=="LEARNED_SPELL_IN_TAB"
        or event=="SPELLS_CHANGED" or event=="SPELL_DATA_LOAD_RESULT" then
        if online and not loading then
            local a2,a3=...
            PCS.ClassTrainerEvent(event,first,a2,a3,CaptureSkillMilestone)
        end
    elseif event=="CHAT_MSG_SYSTEM" then
        PCS.LevelXPSource(event,first,...)
        if online and not loading then PCS.ClassTrainerEvent(event,first,nil,nil,CaptureSkillMilestone) end
    else PCS.LevelXPSource(event,first,...) end
end)
local time=0
f:SetScript("OnUpdate",function(_,dt)
    if not history then return end
    time=time+dt
    if time<.10 then return end
    time=0
    PCS.PollHistory()
    if online and not loading then PCS.PollLevelSpecSwitch(CaptureLocatedMilestone);PCS.PollSkillScan(CaptureSkillMilestone) end
    PCS.RefreshHistory();PCS.RefreshLevelTrackerPopout()
end)
