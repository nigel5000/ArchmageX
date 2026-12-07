local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("LevelTracker") or _AMX
local margin=.051

function PCS.JourneyFirstRouteBlock(route,at)
    local lo,hi=1,#route+1
    while lo<hi do
        local mid=math.floor((lo+hi)/2)
        if route[mid][2]<at-margin then lo=mid+1 else hi=mid end
    end
    return lo
end

function PCS.JourneyPointInInstanceSpan(point,span)
    return point and span and not span.estimated and point[7]==span[8] and
        point[1]>=span[1]-margin and point[1]<=span[2]+margin
end

-- Raw UnitPosition returns north then east; align north up without
-- pretending these yards correspond to any dungeon floor artwork.
local function Coordinates(p)
    if p[8] then return -p[4],-p[3] end
    return p[3],p[4]
end

local function GroupKey(p)
    return p[8] and 0 or p[2]
end

local function Index(frame,span)
    if frame.instanceRouteSpan==span then return frame.instanceRouteGroups,frame.firstInstanceRoute end
    local groups,first={},nil
    local route=frame.data.route
    for i=PCS.JourneyFirstRouteBlock(route,span[1]),#route do
        local entry=route[i]
        if entry[1]>span[2]+margin then break end
        if entry[4][7]==span[8] then
            PCS.VisitJourneyRouteBlock(entry,function(p)
                if not PCS.JourneyPointInInstanceSpan(p,span) then return end
                local key=GroupKey(p)
                local x,y=Coordinates(p)
                local g=groups[key]
                if not g then
                    g={map=p[2],raw=not not p[8],l=x,r=x,t=y,b=y}
                    groups[key]=g
                    first=first or g
                else
                    g.l,g.r,g.t,g.b=math.min(g.l,x),math.max(g.r,x),math.min(g.t,y),math.max(g.b,y)
                end
            end)
        end
    end
    frame.instanceRouteSpan,frame.instanceRouteGroups,frame.firstInstanceRoute=span,groups,first
    return groups,first
end

function PCS.JourneyInstanceSource(frame,span,tail,after,at)
    local groups,first=Index(frame,span)
    if PCS.JourneyPointInInstanceSpan(tail,span) and at-tail[1]<=tail[6]*1.75+.25 then
        return groups[GroupKey(tail)]
    end
    if PCS.JourneyPointInInstanceSpan(after,span) and after[1]-at<=math.min(after[6]+.25,10) then
        return groups[GroupKey(after)]
    end
    return groups[span[3]] or groups[0] or first
end

function PCS.LayoutJourneyInstanceRoute(source,viewW,viewH)
    local unit=source.raw and 1 or .001
    local sx,sy=1,1
    if not source.raw and type(C_Map and C_Map.GetMapWorldSize)=="function" then
        local ok,w,h=pcall(C_Map.GetMapWorldSize,source.map)
        if ok and PCS.Number(w) and PCS.Number(h) and w>0 and h>0 then sx,sy=w,h end
    end
    local w,h=math.max(20*unit,(source.r-source.l)*1.18),math.max(20*unit,(source.b-source.t)*1.18)
    source.left,source.top=(source.l+source.r-w)/2,(source.t+source.b-h)/2
    source.width,source.height=w,h
    local scale=math.min((viewW-24)/(w*sx),(viewH-24)/(h*sy))
    return w*sx*scale,h*sy*scale
end

function PCS.ProjectJourneyInstanceRoute(frame,p)
    local source=frame.instanceRoute
    if not PCS.JourneyPointInInstanceSpan(p,frame.span) or (p[8]==true)~=source.raw or
        not source.raw and p[2]~=source.map then return end
    local x,y=Coordinates(p)
    return frame.artX+(x-source.left)/source.width*frame.artW,
        -frame.artY-(y-source.top)/source.height*frame.artH
end
