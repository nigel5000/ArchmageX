local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("LevelTracker") or _AMX
local key,mountedKey="journeyDotStateV1","journeyMountedV1"
local ghost,airborne=1,2
local flightActivity,afkActivity=5,6
local worldActivity,mountedColorKind=4,7
local mountedColor={199/255,164/255,123/255}
PCS.journeyMountedColorKind=mountedColorKind
local locationActivity={dungeon=1,raid=2,pvp=3,world=4,other=4}
local state,nextCheck,mounted

function PCS.UpdateJourneyDotState(now,force,record)
    if not PCS.Number(now) then state,nextCheck,mounted=nil,nil,nil;return end
    if not force and nextCheck and now<nextCheck then return end
    nextCheck=now+.25
    local oldState,oldMounted=state,mounted
    local activity=PCS.ActiveLevelActivity()
    local onTaxi=PCS.Read(UnitOnTaxi,"player")
    local taxi=onTaxi==true or onTaxi==nil and activity==flightActivity
    local isMounted=PCS.Read(IsMounted)
    if taxi then
        mounted=false
    elseif type(isMounted)=="boolean" then
        mounted=isMounted
    elseif oldMounted==nil then
        mounted=false
    end
    if PCS.Read(UnitIsGhost,"player")==true then
        state=ghost
    elseif not taxi and activity~=flightActivity and PCS.Read(IsFlying)==true then
        -- Taxi history already has its own measured spans in Level Activity.
        state=airborne
    else state=nil end
    if oldState~=state or oldMounted~=mounted then
        PCS.ArchiveGameEvent("travel_state",nil,nil,mounted,state==ghost,state==airborne)
        if record and oldMounted~=nil and oldMounted~=mounted then
            local kinds=PCS.levelMilestoneKind
            local kind=mounted and kinds and kinds.mounted or kinds and kinds.dismounted
            if kind then
                if PCS.PollJourneyRoute then PCS.PollJourneyRoute(record,now,true) end
                local stamp=PCS.LevelMilestoneStamp(record)
                if stamp then PCS.RecordLevelMilestone(kind,"",stamp) end
            end
        end
    end
end

local function AppendSpan(spans,first,last,value)
    local tail=spans[#spans]
    if tail and tail[2]==first and tail[3]==value then tail[2]=last
    else spans[#spans+1]={first,last,value} end
end

local function RecordSpan(record,field,first,last,value)
    local spans=record[field]
    if not spans then spans={};record[field]=spans end
    AppendSpan(spans,first,last,value)
end

function PCS.RecordJourneyDotState(record,first,last)
    if not PCS.db.journeyReplayRecording or last<=first then return end
    if state then RecordSpan(record,key,first,last,state) end
    -- Independent of the displayed color and Level Activity. This preserves
    -- mounted intervals even while AFK or using a personal flying mount.
    if mounted then RecordSpan(record,mountedKey,first,last) end
end

local function CleanSpans(record,field,withKind)
    local saved=record[field]
    if not PCS.Public(saved) or type(saved)~="table" then record[field]=nil;return end
    local out,stop={},0
    for _,span in ipairs(saved) do
        if PCS.Public(span) and type(span)=="table" then
            local a,b,kind=span[1],span[2],span[3]
            if PCS.Number(a) and PCS.Number(b) and a>=stop and b>a and b<=record.elapsed+.001 and
                (not withKind or PCS.Number(kind) and (kind==ghost or kind==airborne)) then
                b=math.min(b,record.elapsed)
                if b>a then
                    AppendSpan(out,a,b,withKind and kind or nil)
                    stop=b
                end
            end
        end
    end
    record[field]=#out>0 and out or nil
end

function PCS.CleanJourneyDotState(record)
    CleanSpans(record,key,true)
    CleanSpans(record,mountedKey,false)
end

function PCS.AppendJourneyDotStates(result,record,base)
    local function Add(list,span,kind)
        list[#list+1]={base+span[1],base+math.min(span[2],record.elapsed),kind}
    end
    for _,span in ipairs(record[key] or {}) do
        Add(span[3]==ghost and result.ghost or result.airborne,span,true)
    end
    for _,span in ipairs(record[mountedKey] or {}) do
        if not result.mounted then result.mounted={} end
        Add(result.mounted,span,true)
    end
    for _,span in ipairs(record.levelEndgameActivity or record.levelActivity or {}) do
        Add(result.activity,span,span[3])
    end
    for _,span in ipairs(record.journeyReplayV1 or {}) do
        local kind=locationActivity[span[5]]
        if kind then Add(result.location,span,kind) end
    end
end

local function Index(rows,at)
    local low,high=0,#rows
    while low<high do
        local mid=math.floor((low+high+1)/2)
        if rows[mid][1]<=at then low=mid else high=mid-1 end
    end
    return low
end

local function StateAt(spans,at)
    if not spans then return end
    local span=spans[Index(spans,at)]
    return span and at<span[2] and span[3]
end

function PCS.BuildJourneyColorTimeline(sources,finish)
    local cuts={0}
    for _,list in pairs(sources) do
        for _,span in ipairs(list) do
            if span[1]<finish then cuts[#cuts+1]=span[1] end
            if span[2]<finish then cuts[#cuts+1]=span[2] end
        end
    end
    table.sort(cuts)
    local out,prev,color={},nil,nil
    for _,at in ipairs(cuts) do
        if at~=prev then
            local activity=StateAt(sources.activity,at)
            local location=StateAt(sources.location,at)
            local value
            if StateAt(sources.ghost,at) then value=afkActivity
            elseif activity==flightActivity or StateAt(sources.airborne,at) then value=flightActivity
            elseif activity==afkActivity then value=afkActivity
            elseif StateAt(sources.mounted,at) then value=mountedColorKind
            -- Older location and activity recordings were independent.
            -- Do not override a known non-raid instance with a raid label.
            elseif location==2 and (activity==1 or activity==3) then value=activity
            else value=location or activity or worldActivity end
            if color~=value then out[#out+1]={at,value};color=value end
            prev=at
        end
    end
    return out
end

function PCS.JourneyColorIndex(data,at)
    local timeline=data.colors
    local index=Index(timeline,at)
    local row=timeline[index]
    return index,row and row[2] or worldActivity
end

function PCS.JourneyColor(kind)
    if kind==mountedColorKind then return mountedColor end
    return PCS.levelActivityTypes[kind].color
end

function PCS.JourneyDotColor(data,at)
    local _,kind=PCS.JourneyColorIndex(data,at)
    return PCS.JourneyColor(kind)
end
