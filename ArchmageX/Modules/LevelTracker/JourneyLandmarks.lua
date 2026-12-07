local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("LevelTracker") or _AMX
local roomKey="journeyRoomsV1"
local function Name(v) return PCS.Public(v) and type(v)=="string" and #v>0 and #v<=100 end
local function Key(name)
    return name:lower():gsub("’","'"):gsub("^the ",""):gsub("[%s%p]","")
end

-- Forever Gnomeregan floor pins (MoP Classic journal); see map-data license. Positions
-- are encounter references on the 1002x668 art, never player positions.
local encounters={
    ["grubbis"]={1,.7787,.6701},
    ["viscousfallout"]={2,.7596,.4652},
    ["electrocutioner6000"]={2,.2432,.6844},
    ["crowdpummeler960"]={3,.4317,.8832},
    ["mekgineerthermaplugg"]={4,.3115,.3033},
}
function PCS.JourneyRoomScope(id,name,kind)
    if (kind=="dungeon" or kind=="raid") and Name(name) then
        return kind..":"..(PCS.Number(id) and id>1 and tostring(id) or Key(name))
    end
end

function PCS.RecordJourneyRoom(record,first,last,id,name,kind)
    local scope=PCS.JourneyRoomScope(id,name,kind)
    if not scope then return end
    local room=PCS.Read(GetSubZoneText)
    if not Name(room) or not room:find("%S") or Key(room)==Key(name) then return end
    local list=record[roomKey]
    if not list then list={};record[roomKey]=list end
    local prior=list[#list]
    if prior and prior[2]==first and prior[3]==room and prior[4]==scope then prior[2]=last
    else list[#list+1]={first,last,room,scope} end
end

function PCS.CleanJourneyRooms(record)
    local list=record[roomKey]
    if not PCS.Public(list) or type(list)~="table" then record[roomKey]=nil;return end
    local clean,last={},0
    for _,s in ipairs(list) do
        if PCS.Public(s) and type(s)=="table" and PCS.Number(s[1]) and PCS.Number(s[2]) and s[1]>=last and
            s[2]>s[1] and s[2]<=record.elapsed+.01 and Name(s[3]) then
            clean[#clean+1]={s[1],s[2],s[3],Name(s[4]) and s[4] or nil}
            last=s[2]
        end
    end
    record[roomKey]=#clean>0 and clean or nil
end

function PCS.AppendJourneyRooms(rooms,record,base)
    for _,s in ipairs(record[roomKey] or {}) do
        rooms[#rooms+1]={base+s[1],base+math.min(s[2],record.elapsed),s[3],s[4]}
    end
end

function PCS.AddJourneyLandmark(event)
    local visit=event[7] and event[7].landmarkVisit
    if not visit or event[2]~=PCS.levelMilestoneKind.dungeon or not Name(event[4]) then return end
    if event[7][8]~=90 and Key(event[7][4])~="gnomeregan" then return end
    local pin=encounters[Key(event[4])]
    if pin then visit.bosses[#visit.bosses+1]={event[1],event[4],pin,event[2]} end
end

function PCS.JourneyLandmarksAt(data,span,at)
    local visit=span and span.landmarkVisit
    if not visit then return end
    local bosses=visit.bosses
    local lo,hi=0,#bosses
    while lo<hi do
        local mid=math.floor((lo+hi+1)/2)
        if bosses[mid][1]<=at then lo=mid else hi=mid-1 end
    end
    local room=PCS.JourneyReplaySpanAt(data.rooms,at)
    if room and (room[1]<visit.start or (at>=room[2] and at~=data.last) or
        room[4] and room[4]~=visit.scope) then room=nil end
    return bosses[lo],room
end

function PCS.JourneyRoomReference(id,pages,name)
    if not pages or not Name(name) then return end
    local key=Key(name)
    local pins=PCS.journeyNamedRoomPins[id]
    local pin=pins and pins[key]
    if pin~=nil then return pin or nil end
    -- An exact, unique name also supports a coarser named-area estimate.
    -- Generic, ambiguous, or unmatched floor names give no location.
    local floor
    for i,page in ipairs(pages) do
        if page.name and Key(page.name)==key then
            if floor then return end
            floor=i
        end
    end
    return floor and {floor,.5,.5,true} or nil
end
