local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("LevelTracker") or _AMX
local kindName={[1]="dungeon",[2]="raid",[3]="pvp"}
local key="journeyRecoveredV1"
local realKey="journeyReplayV1"
local function Table(v) return PCS.Public(v) and type(v)=="table" end
local function Number(v) return PCS.Number(v) and v>=0 end
local function Name(v) return PCS.Public(v) and type(v)=="string" and #v>0 and #v<=256 end

local function MeasuredStart(record)
    local spans,route=record[realKey],record.journeyRouteV1
    local start=math.huge
    if Table(spans) and spans[1] then start=spans[1][1] end
    if Table(route) and route[1] then start=math.min(start,route[1][2]/10) end
    return start
end

function PCS.JourneyRecoveredSpans(record)
    local saved=record[key]
    if not Table(saved) then return {} end
    local limit=math.min(record.elapsed,MeasuredStart(record))
    local out,last={},0
    for _,s in ipairs(saved) do
        if Table(s) and Number(s[1]) and Number(s[2]) and s[1]>=last and s[2]>s[1] and s[1]<limit and
            Number(s[3]) and math.floor(s[3])==s[3] and Name(s[4]) and
            Name(s[5]) and (s[5]=="world" or s[5]=="dungeon" or s[5]=="raid" or s[5]=="pvp") then
            local span={s[1],math.min(s[2],limit),s[3],s[4],s[5],estimated=true}
            out[#out+1]=span
            last=span[2]
        end
    end
    return out
end

local function Lower(spans,at)
    local lo,hi=1,#spans+1
    while lo<hi do
        local mid=math.floor((lo+hi)/2)
        if spans[mid][2]<=at then lo=mid+1 else hi=mid end
    end
    return lo
end

local function FillGaps(spans,extra)
    local added={}
    for _,s in ipairs(extra) do
        local a,b=s[1],s[2]
        local function Add(x,y)
            if y-x>.001 then added[#added+1]={x,y,s[3],s[4],s[5],estimated=true} end
        end
        for i=Lower(spans,a),#spans do
            local prev=spans[i]
            if prev[1]>=b then break end
            Add(a,math.min(prev[1],b))
            a=math.max(a,prev[2])
            if a>=b then break end
        end
        Add(a,b)
    end
    for _,span in ipairs(added) do spans[#spans+1]=span end
    table.sort(spans,function(a,b) return a[1]<b[1] end)
end

local function MarkerPairs(record,limit)
    local k=PCS.levelMilestoneKind
    local events=record.levelEvents or {}
    local enter,leave=events[k.enteredInstance] or {},events[k.exitedInstance] or {}
    local pairs,stop={},1
    for i=1,#enter-2,3 do
        local a=enter[i]
        if a>=limit then break end
        while leave[stop] and leave[stop]<=a do stop=stop+3 end
        local b=leave[stop]
        local label=PCS.CanonicalDungeonZone(enter[i+2])
        local kind=PCS.KnownLocationKind(label)
        if kind and b and (not enter[i+3] or b<=enter[i+3]) and
            PCS.CanonicalDungeonZone(leave[stop+2])==label then
            pairs[#pairs+1]={a,math.min(b,limit),0,label,kind,estimated=true}
        end
    end
    return pairs
end

local function DeathZones(record,limit,names,instances)
    local deaths,loc=record.levelDeaths or {},record.levelDeathLocations or {}
    local spans={}
    local lastAt,lastZone
    for i=1,#deaths-1,2 do
        local at=deaths[i]
        if at>=limit then break end
        local label=loc[i]
        local zone=Name(label) and names[label] or nil
        -- Two nearby, consecutive anchors in the same outdoor zone can
        -- support a coarse interval. Do not bridge a known instance visit.
        if zone and lastZone and zone[2]==lastZone[2] and at>lastAt and at-lastAt<=900 then
            local conflict=instances[Lower(instances,lastAt)]
            if not conflict or conflict[1]>=at then
                spans[#spans+1]={lastAt,at,zone[2],zone[1],"world",estimated=true}
            end
        end
        lastAt,lastZone=at,zone
    end
    return spans
end

function PCS.RecoverJourneyHistory(history)
    local names=PCS.JourneyHistoricalWorldMaps(true)
    local maps={}
    local count,seconds=0,0
    local reachedMeasured=false
    for level=1,PCS.levelTripCap do
        local record=history.levels[level]
        if record then
            local measured=MeasuredStart(record)
            local limit=not reachedMeasured and math.min(measured,record.elapsed) or 0
            if measured<math.huge then reachedMeasured=true end
            if limit>0 then
                local spans={}
                PCS.VisitJourneyInstanceHistory(record,limit,maps,function(first,last,name,kind)
                    spans[#spans+1]={first,last,0,name,kindName[kind],estimated=true}
                end)
                FillGaps(spans,MarkerPairs(record,limit))
                FillGaps(spans,DeathZones(record,limit,names,spans))
                record[key]=#spans>0 and spans or nil
                for _,s in ipairs(spans) do count=count+1;seconds=seconds+s[2]-s[1] end
            end
        end
    end
    history.journeyRecoveryEnabled=true
    return count,seconds
end

function PCS.JourneyRecoveredDeath(names,name,at,record)
    if not names or not Name(name) or at>=MeasuredStart(record) then return end
    local zone=names[name]
    if zone then return {at,at,zone[2],zone[1],"world",estimated=true} end
    local label=PCS.CanonicalDungeonZone(name)
    local kind=PCS.KnownLocationKind(label)
    if kind then return {at,at,0,label,kind,estimated=true} end
end


function PCS.ClearJourneyRecovery(history)
    for level=1,PCS.levelTripCap do
        local record=history.levels[level]
        if record then record[key]=nil end
    end
    history.journeyRecoveryEnabled=nil
end

-- Older logs have a few actual location anchors even when they lack X/Y.
-- Use them to place nearby events at zone scale, never to fill a route.
function PCS.JourneyRecoveryAnchors(names,record,recovered)
    local anchors={}
    if not names then return anchors end
    local limit=MeasuredStart(record)
    local function Add(at,id,name)
        if id>0 then anchors[#anchors+1]={at,id,name} end
    end
    local deaths,labels=record.levelDeaths or {},record.levelDeathLocations or {}
    for i=1,#deaths-1,2 do
        local at,label=deaths[i],labels[i]
        if at>=limit then break end
        local known=Name(label) and names[label]
        if known then Add(at,known[2],known[1]) end
    end
    for _,s in ipairs(recovered) do
        if s[5]=="world" then Add(s[1],s[3],s[4]);Add(s[2],s[3],s[4]) end
    end
    local first=record[realKey] and record[realKey][1]
    if first and first[5]=="world" then Add(first[1],first[3],first[4]) end
    table.sort(anchors,function(a,b) return a[1]<b[1] end)
    return anchors
end

function PCS.JourneyEstimateNearbyEvent(anchors,recovered,record,at)
    if #anchors==0 or at>=MeasuredStart(record) then return end
    local lo,hi=0,#anchors
    while lo<hi do
        local mid=math.floor((lo+hi+1)/2)
        if anchors[mid][1]<=at then lo=mid else hi=mid-1 end
    end
    local function Unblocked(anchor)
        if not anchor then return end
        local a,b=math.min(anchor[1],at),math.max(anchor[1],at)
        for i=Lower(recovered,a),#recovered do
            local span=recovered[i]
            if span[1]>=b then break end
            if span[5]~="world" then return end
        end
        return anchor
    end
    local left,right=Unblocked(anchors[lo]),Unblocked(anchors[lo+1])
    local chosen
    if left and right and left[2]==right[2] and right[1]-left[1]<=900 then
        chosen=left
    else
        if left and at-left[1]>180 then left=nil end
        if right and right[1]-at>180 then right=nil end
        if left and right and left[2]~=right[2] then return end
        chosen=left or right
    end
    if chosen then return {at,at,chosen[2],chosen[3],"world",estimated=true} end
end
