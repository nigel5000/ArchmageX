local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("LevelTracker") or _AMX
local world,flight,afk=4,5,6
local kinds={party=1,raid=2,pvp=3,arena=3,none=world}
PCS.levelActivityTypes={
    {label="Dungeon",color={.32,.66,1}},
    {label="Raid",color={.76,.50,1}},
    {label="PvP",color={1,.38,.43}},
    {label="World",color={.34,.91,.57}},
    {label="Flight",color={1,.90,.56}},
    {label="AFK",color={.75,.75,.75}},
}
PCS.levelActivityOrder={world,1,2,3,flight,afk}
local active,baseActive,nextCheck,loading
local nextTravel,afkActive,restedActive
local travelInitialized,taxiInitialized,resumeTaxi,landingCheck
local lastKind,lastName,lastID,exitStamp,enterStamp
local milestones=PCS.levelMilestoneKind
local MigrateLegacyFlights

local function Table(v) return PCS.Public(v) and type(v)=="table" end

local function InstanceActivity()
    local mode,name,id=PCS.ReadTrackedInstance()
    return mode and kinds[mode],name,id
end

local function PauseInstance(record)
    if baseActive and baseActive~=world and not exitStamp then exitStamp=PCS.LevelMilestoneStamp(record) end
    baseActive=nil
end

local function UpdateInstance(record)
    local kind,name,id=InstanceActivity()
    if not kind then PauseInstance(record);return end
    baseActive=kind
    local changed=lastKind and (kind~=lastKind or
        (id and lastID and id~=lastID) or
        (not (id and lastID) and name and lastName and name~=lastName))
    if changed then
        local stamp=PCS.LevelMilestoneStamp(record)
        -- A load gap has no activity color. Keep the exact end of the
        -- previous colored segment until a different destination is known.
        local exit=exitStamp or stamp
        if lastKind~=world and lastName and exit then PCS.RecordLevelMilestone(milestones.exitedInstance,lastName,exit) end
        enterStamp=kind~=world and stamp or nil
        lastName,lastID=name,id
    else
        lastName,lastID=name or lastName,id or lastID
    end
    if enterStamp and lastName then
        PCS.RecordLevelMilestone(milestones.enteredInstance,lastName,enterStamp)
        enterStamp=nil
    end
    lastKind,exitStamp=kind,nil
end

local function UpdateTravel(now,record)
    local history=PCS.history
    local onTaxi=PCS.Read(UnitOnTaxi,"player")
    if not travelInitialized then
        -- No new departure can be appended until the old log is migrated.
        MigrateLegacyFlights(history,record,onTaxi==true)
        if not PCS.Public(history.levelTaxiActive) or type(history.levelTaxiActive)~="boolean" then history.levelTaxiActive=nil end
        resumeTaxi=history.levelTaxiActive==true
        travelInitialized=true
    end
    local previous=history.levelTaxiActive
    if type(onTaxi)=="boolean" then
        if resumeTaxi and not onTaxi then
            -- The first read after a load can be false while the taxi
            -- resumes. Require a stable false before closing a saved trip.
            landingCheck=landingCheck or now
            if now-landingCheck<.5 then onTaxi=nil end
        end
        if onTaxi~=nil then
            resumeTaxi,landingCheck=nil,nil
            if previous~=nil and previous~=onTaxi and (taxiInitialized or not onTaxi) then
                local stamp=PCS.LevelMilestoneStamp(record)
                if stamp then PCS.RecordLevelMilestone(onTaxi and milestones.flight or milestones.flightEnded,nil,stamp) end
            end
            history.levelTaxiActive=onTaxi
            taxiInitialized=true
        end
    end
    afkActive=PCS.Read(UnitIsAFK,"player")==true
    local rested=record and record.level<PCS.levelTripCap and PCS.Read(GetXPExhaustion)
    restedActive=PCS.Number(rested) and rested>0
end

function PCS.UpdateLevelActivity(now,entered,record,force)
    if entered==false then
        PauseInstance(record)
        loading,nextCheck,nextTravel=true,nil,nil
        active,restedActive=nil,nil
        resumeTaxi,landingCheck=PCS.history and PCS.history.levelTaxiActive==true,nil
        return
    elseif entered==true then loading=false;force=true end
    if loading or not PCS.Number(now) then return end
    if force or not nextCheck or now>=nextCheck then nextCheck=now+1;UpdateInstance(record) end
    if force or not nextTravel or now>=nextTravel then
        nextTravel=now+.25
        if PCS.history then UpdateTravel(now,record) end
    end
    local activity=(PCS.history and PCS.history.levelTaxiActive==true and flight) or (afkActive and afk) or baseActive
    if activity~=active then
        active=activity
        PCS.ArchiveGameEvent("activity",nil,nil,activity)
    end
end

function PCS.ActiveLevelActivity() return active end

local function NewTotals() return {0,0,0,0,0,0} end

local function AppendSpan(spans,first,last,kind)
    if last<=first then return end
    local tail=spans[#spans]
    if tail and tail[3]==kind and tail[2]==first then tail[2]=last
    else spans[#spans+1]={first,last,kind} end
end

function PCS.RecordLevelActivity(record,first,last)
    if not record or last<=first then return end
    if restedActive and record.level<PCS.levelTripCap then
        local rested=record.levelRestedSpans
        if not rested then rested={};record.levelRestedSpans=rested end
        AppendSpan(rested,first,last,1)
    end
    if not active then return end
    local totals=record.levelActivityTime
    if not totals then totals=NewTotals();record.levelActivityTime=totals end
    totals[active]=(totals[active] or 0)+(last-first)
    local atCap=record.level==PCS.levelTripCap
    if not atCap and (active==world or record.level>PCS.levelTripCap) then return end
    -- At cap record world explicitly so unobserved time on an older
    -- character is distinguishable from time actually spent in the world.
    local key=atCap and "levelEndgameActivity" or "levelActivity"
    local spans=record[key]
    if not spans then spans={};record[key]=spans end
    AppendSpan(spans,first,last,active)
end

local function CleanSpans(saved,elapsed,atCap)
    if not Table(saved) then return end
    local length,used,last=#saved,0,0
    for i=1,length do
        local span=saved[i]
        if Table(span) then
            local a,b,kind=span[1],span[2],span[3]
            if PCS.Number(a) and PCS.Number(b) and a>=last and b>a and b<=elapsed and
                PCS.Number(kind) and PCS.levelActivityTypes[kind] and (kind~=world or atCap) then
                used=used+1
                if used~=i then saved[used]=span end
                last=b
            end
        end
    end
    for i=length,used+1,-1 do saved[i]=nil end
    if used>0 then return saved end
end

function PCS.CleanLevelActivity(record)
    local spans=CleanSpans(record.levelActivity,record.elapsed)
    record.levelActivity=spans
    if record.level==PCS.levelTripCap then record.levelEndgameActivity=CleanSpans(record.levelEndgameActivity,record.elapsed,true) end
    record.levelRestedSpans=record.level<PCS.levelTripCap and CleanSpans(record.levelRestedSpans,record.elapsed,false) or nil
    local saved=record.levelActivityTime
    local totals
    if Table(saved) then
        totals=NewTotals()
        for i=1,#totals do
            local value=saved[i]
            if PCS.Number(value) and value>=0 then totals[i]=math.min(value,record.elapsed) end
        end
    elseif spans or record.levelEndgameActivity then
        -- Older graphs recorded only instance ranges. Never guess world time
        -- from the gaps, which also include loading and unobserved time.
        totals=NewTotals()
        for _,span in ipairs(record.levelEndgameActivity or spans) do totals[span[3]]=totals[span[3]]+(span[2]-span[1]) end
    end
    record.levelActivityTime=totals
    local estimate=record.levelWorldTimeEstimate
    if not PCS.Number(estimate) or estimate<1 or estimate>record.elapsed then record.levelWorldTimeEstimate=nil end
    estimate=record.levelFlightTimeEstimate
    if not PCS.Number(estimate) or estimate<=0 or estimate>record.elapsed then record.levelFlightTimeEstimate=nil end
end

local function MergeLegacyFlights(record,flights)
    local key=record.level==PCS.levelTripCap and "levelEndgameActivity" or "levelActivity"
    local old,merged=record[key] or {},{}
    local totals=record.levelActivityTime or NewTotals()
    record.levelActivityTime=totals
    local index,estimate=1,0
    local span=old[index]
    local cursor=span and span[1]
    local function Next()
        index=index+1;span=old[index];cursor=span and span[1]
    end
    for _,trip in ipairs(flights) do
        local start,stop=trip[1],trip[2]
        while span and span[2]<=start do AppendSpan(merged,cursor,span[2],span[3]);Next() end
        if span and cursor<start then AppendSpan(merged,cursor,start,span[3]);cursor=start end
        local uncovered=stop-start
        while span and cursor<stop do
            local overlap=math.min(stop,span[2])-cursor
            totals[span[3]]=math.max(0,totals[span[3]]-overlap)
            uncovered=uncovered-overlap
            if span[2]<=stop then Next() else cursor=stop end
        end
        -- Below cap, world time was counted without storing each span.
        -- Reassign it to Flight rather than counting both.
        local fromWorld=math.min(totals[world],math.max(0,uncovered))
        totals[world]=totals[world]-fromWorld
        if record.levelWorldTimeEstimate then
            local extra=math.max(0,record.levelWorldTimeEstimate-math.max(0,uncovered-fromWorld))
            record.levelWorldTimeEstimate=extra>0 and extra or nil
        end
        AppendSpan(merged,start,stop,flight)
        estimate=estimate+stop-start
    end
    while span do AppendSpan(merged,cursor,span[2],span[3]);Next() end
    record[key]=merged
    totals[flight]=totals[flight]+estimate
    record.levelFlightTimeEstimate=estimate
end

MigrateLegacyFlights=function(history,current,onTaxi)
    if PCS.Number(history.levelFlightEstimateVersion) and history.levelFlightEstimateVersion>=1 then return end
    history.levelFlightEstimateVersion=1
    for _,record in pairs(history.levels) do
        local events=record.levelEvents
        local taken=events and events[milestones.flight]
        if record.level<=PCS.levelTripCap and taken and not events[milestones.flightEnded] then
            local flights={}
            for i=1,#taken,3 do
                -- The character upgrade flag and the per-departure tag
                -- independently prevent new flights from being estimated.
                if taken[i+2]=="" then
                    local start=taken[i]
                    local stop=math.min(start+90,taken[i+3] or record.elapsed,record.elapsed)
                    if stop>start then flights[#flights+1]={start,stop} end
                    local ongoing=record==current and onTaxi and i+3>#taken and record.elapsed-start<=900
                    taken[i+2]="Legacy"
                    if ongoing then
                        -- Continue the flight without inventing an extra landing.
                        history.levelTaxiActive=true
                    else PCS.RecordLevelMilestone(milestones.flightEnded,"Estimated",{record=record,at=stop,progress=taken[i+1]}) end
                end
            end
            if #flights>0 then MergeLegacyFlights(record,flights) end
        end
    end
end

local function DurationOrZero(value)
    if PCS.Number(value) and value>=0 then return value end
    if PCS.Public(value) and value==nil then return 0 end
end

local function EarlierWorldTime(record)
    local data=record.catalog
    if not Table(data) or not Table(data.v) or not Table(data.enabled) or not Table(data.flags) or
        data.enabled.instance~=true or data.flags.instance or data.flags.integrity then return end
    local combat=DurationOrZero(data.v.combatTime)
    local outOfCombat=DurationOrZero(data.v.outOfCombatTime)
    local instances=DurationOrZero(data.v.instanceTime)
    if not combat or not outOfCombat or not instances then return end
    -- Both older counters were collected on the same non-loading clock.
    -- Subtract anything already accounted for, including measured world
    -- time from 0.6.17, so reloads and upgrades cannot double-count it.
    local total=math.min(record.elapsed,combat+outOfCombat)
    local measured=record.levelActivityTime
    if measured then instances=math.max(instances,measured[1]+measured[2]+measured[3]) end
    local extra=total-instances-(measured and (measured[world]+(measured[flight] or 0)+(measured[afk] or 0)) or 0)
    if extra>=1 then return extra end
end

function PCS.RecoverLevelWorldTime()
    if PCS.Number(PCS.db.levelWorldEstimateVersion) and PCS.db.levelWorldEstimateVersion>=1 then return end
    for _,record in pairs(PCS.history.levels) do
        record.levelWorldTimeEstimate=EarlierWorldTime(record)
    end
    PCS.db.levelWorldEstimateVersion=1
end

function PCS.LevelActivityTotals(level,journey,out)
    for i=1,#PCS.levelActivityTypes do out[i]=0 end
    if not PCS.Number(level) then return end
    local first,last=level,level
    if journey then first,last=1,math.min(level,PCS.levelTripCap-1) end
    local levels=PCS.history.levels
    local estimated,flightEstimated=false,false
    for i=first,last do
        local record=levels[i]
        local totals=record and record.levelActivityTime
        if totals then for j=1,#out do out[j]=out[j]+(totals[j] or 0) end end
        local extra=record and record.levelWorldTimeEstimate
        if extra then out[world]=out[world]+extra;estimated=true end
        if record and record.levelFlightTimeEstimate then flightEstimated=true end
    end
    return estimated,flightEstimated
end

function PCS.VisibleLevelActivityRange(spans,low,high)
    local first,last=1,spans and #spans+1 or 1
    while first<last do
        local mid=math.floor((first+last)/2)
        if spans[mid][2]<=low then first=mid+1 else last=mid end
    end
    local start=first
    last=spans and #spans+1 or 1
    while first<last do
        local mid=math.floor((first+last)/2)
        if spans[mid][1]<high then first=mid+1 else last=mid end
    end
    return start,first-1
end

function PCS.LevelActivityAt(spans,at)
    if not spans then return end
    local low,high=1,#spans
    while low<=high do
        local middle=math.floor((low+high)/2)
        if spans[middle][1]<=at then low=middle+1 else high=middle-1 end
    end
    local span=spans[high]
    if span and at<=span[2] then return span[3] end
end
