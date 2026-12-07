local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("PersonalCombatStats") or _AMX
local level, value, maximum, levelHint, pendingAt
local rateAt

function PCS.LevelProgressXP(expected)
    -- Use the existing XP reader so the chart does not poll unit APIs or
    -- attach a rollover value to the wrong level.
    if level and level==expected and not pendingAt and
        (not levelHint or (level>=levelHint and PCS.Read(UnitLevel,"player")==level)) then
        return value,maximum
    end
end

local function RateClock()
    local state=PCS.db.xpRate
    local valid=PCS.Public(state) and type(state)=="table"
    if valid then
        for _, key in ipairs({"baseXP","elapsed","sampleXP","sampleElapsed"}) do
            if not PCS.Number(state[key]) or state[key]<0 then valid=false;break end
        end
    end
    if valid then valid=state.baseXP<=PCS.db.totals.experience and
        state.sampleXP<=PCS.db.totals.experience-state.baseXP and state.sampleElapsed<=state.elapsed end
    if not valid then
        state={baseXP=PCS.db.totals.experience,elapsed=0,sampleXP=0,sampleElapsed=0}
        PCS.db.xpRate=state;rateAt=nil
    end
    local now=GetTime()
    if rateAt and now>=rateAt then
        local elapsed=state.elapsed+now-rateAt
        if PCS.Number(elapsed) then state.elapsed=elapsed end
    end
    rateAt=now
    return state
end

function PCS.SampleExperienceRate()
    local state=RateClock()
    state.sampleXP=PCS.db.totals.experience-state.baseXP
    state.sampleElapsed=state.elapsed
    PCS.FeedMark("xp.rate")
    if PCS.HistorySampleExperienceRate then PCS.HistorySampleExperienceRate() end
    PCS.Trace("XP_PER_HOUR",state.sampleXP,state.sampleElapsed)
end

function PCS.ExperiencePerHour(state)
    state=state or PCS.db.xpRate
    local rate=state.sampleXP/math.max(1,state.sampleElapsed)*3600
    return PCS.Number(rate) and rate or 0
end

function PCS.ResetExperienceRate()
    PCS.db.xpRate=nil;rateAt=nil;RateClock()
end

local function Snapshot()
    local currentLevel = PCS.Read(UnitLevel,"player")
    local currentXP = PCS.Read(UnitXP,"player")
    local currentMax = PCS.Read(UnitXPMax,"player")
    if not PCS.Number(currentLevel) or currentLevel < 1 or currentLevel ~= math.floor(currentLevel) or
        not PCS.Number(currentXP) or currentXP < 0 or not PCS.Number(currentMax) or currentMax < 0 or
        currentXP > currentMax then return end
    return currentLevel, currentXP, currentMax
end

function PCS.TimeToNextLevel(scopeRate)
    local currentLevel, currentXP, currentMax = Snapshot()
    if not currentLevel then return nil,"Current level progress is unavailable." end
    if pendingAt or (levelHint and currentLevel < levelHint) then
        return nil,"Waiting for the level-up XP update."
    end
    if currentMax <= 0 then return nil,"No next-level XP requirement is available." end
    local rate = scopeRate or PCS.ExperiencePerHour()
    if rate <= 0 then return nil,"Gain XP to establish an experience rate." end
    local remaining = currentMax-currentXP
    local seconds = remaining/rate*3600
    if not PCS.Number(seconds) then return nil,"The current rate cannot produce a finite time estimate." end
    return seconds,remaining,rate
end

function PCS.RebaseExperience()
    if pendingAt then
        for _, id in ipairs({"experience","xpPerHour","timeToLevel"}) do PCS.MarkRowGap(id,"An unfinished XP update was rebased.") end
    end
    RateClock()
    level, value, maximum = Snapshot()
    levelHint, pendingAt = nil, nil
end

function PCS.PrepareExperienceArchive()
    if pendingAt then
        for _,id in ipairs({"experience","xpPerHour","timeToLevel"}) do
            PCS.MarkRowGap(id,"A reset occurred before an XP rollover could be fully read.")
        end
    end
end

function PCS.PollExperience()
    RateClock()
    if not pendingAt then return end
    local currentLevel, currentXP, currentMax = Snapshot()
    if not currentLevel then
        for _, id in ipairs({"experience","xpPerHour","timeToLevel"}) do PCS.MarkRowGap(id,"An XP award could not be read.") end
        level, value, maximum, pendingAt = nil, nil, nil, nil
        return
    end
    local observedLevel = currentLevel
    currentLevel = math.max(currentLevel,levelHint or currentLevel)
    if level then
        if currentLevel == level and (currentXP < value or currentMax ~= maximum) and GetTime()-pendingAt < 0.5 then
            -- XP can roll over before either UnitLevel or PLAYER_LEVEL_UP is updated.
            -- Keep the previous level's maximum until that event catches up.
            return
        end
        local gained
        if currentLevel == level and currentXP >= value and currentMax == maximum then
            gained = currentXP-value
        elseif currentLevel == level+1 and maximum > 0 then
            gained = maximum-value+currentXP
        end
        if gained and gained > 0 then
            PCS.db.totals.experience = PCS.db.totals.experience+gained
            if currentLevel==level+1 then
                PCS.HistoryTotal("experience",maximum-value,PCS.HistoryContext(nil,level))
                PCS.HistoryTotal("experience",currentXP,PCS.HistoryContext(nil,currentLevel))
            else PCS.HistoryTotal("experience",gained,PCS.HistoryContext(nil,level)) end
            if PCS.CatalogEach then
                PCS.CatalogEach(function(data,owner)
                    if owner==PCS.db or owner==PCS.history.cumulative then PCS.CatalogChange(data,"largestXPAward",gained,"max") end
                end)
            end
            PCS.ObserveLevelXPAward(level,value,maximum,currentLevel,currentMax,gained)
            PCS.SampleExperienceRate()
            PCS.Trace("EXPERIENCE",gained,PCS.db.totals.experience,currentLevel)
        elseif currentLevel > level+1 then
            for _, id in ipairs({"experience","xpPerHour","timeToLevel"}) do PCS.MarkRowGap(id,"Intermediate level requirements were unavailable.") end
            PCS.Trace("XP_REBASE","intermediate level requirements unavailable",level,currentLevel)
        end
    else
        for _, id in ipairs({"experience","xpPerHour","timeToLevel"}) do PCS.MarkRowGap(id,"XP progress was rebased after an unreadable gap.") end
    end
    level, value, maximum, pendingAt = currentLevel, currentXP, currentMax, nil
    if levelHint and observedLevel >= levelHint then levelHint = nil end
end

function PCS.ExperienceEvent(event,unit)
    if event == "PLAYER_LEVEL_UP" then
        if PCS.Number(unit) and unit >= 1 and unit == math.floor(unit) then levelHint = unit end
        if PCS.HistoryLevelChanged then PCS.HistoryLevelChanged(unit) end
        -- A level-up callback alone may still expose the old XP value.
        PCS.PollExperience()
    elseif event == "PLAYER_XP_UPDATE" and PCS.Public(unit) and unit == "player" then
        pendingAt = pendingAt or GetTime()
        PCS.PollExperience()
    end
end
