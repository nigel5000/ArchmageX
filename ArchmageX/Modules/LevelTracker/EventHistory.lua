local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("LevelTracker") or _AMX
local blockSize=256
local block,rows,strings,places
local locationAt,location,wallAt,wall
local lastPlace,lastPlaceIndex

local function PublicText(value)
    if not PCS.Public(value) or type(value)~="string" then return end
    if #value<=256 then return value end
    local stop=256
    while value:byte(stop+1)>=128 and value:byte(stop+1)<192 do stop=stop-1 end
    return value:sub(1,stop)
end

local function Integer(value)
    if PCS.Number(value) then return math.floor(value+.5) end
end

local function Quantize(value,scale)
    if PCS.Number(value) and math.abs(value)<1e8 then return Integer(value*scale) end
end

function PCS.InvalidateEventLocation()
    locationAt,location=nil,nil
end

local function PlaceAt(now)
    if not PCS.db.journeyReplayRecording then return end
    if locationAt==now then return location end
    local zone,kind,map,instance=PCS.JourneyReplayLocation()
    local best=PCS.Read(C_Map and C_Map.GetBestMapForUnit,"player")
    if not PCS.Number(best) or best<=0 then best=map end
    zone=PublicText(zone) or PublicText(PCS.Read(GetRealZoneText)) or ""
    local subzone=PublicText(PCS.Read(GetSubZoneText)) or ""
    local space,x,y,z,world
    local point=PCS.Number(best) and PCS.Read(C_Map and C_Map.GetPlayerMapPosition,best,"player")
    if point then
        local ok,a,b=pcall(function() return point:GetXY() end)
        if ok and PCS.Number(a) and PCS.Number(b) and a>=0 and a<=1 and b>=0 and b<=1 and (a~=0 or b~=0) then
            space,x,y="map",Quantize(a,100000),Quantize(b,100000)
        end
    end
    if not space and type(UnitPosition)=="function" then
        local ok,a,b,c,id=pcall(UnitPosition,"player")
        if ok and PCS.Number(id) and id>=0 then
            x,y,z=Quantize(a,100),Quantize(b,100),Quantize(c,100)
            if x and y and (x~=0 or y~=0) then space,world="unit",id else x,y,z=nil,nil,nil end
        end
    end
    locationAt=now
    location={zone,PublicText(kind) or "",Integer(best) or 0,Integer(instance) or 0,
        subzone,space or "",x or false,y or false,z or false,world or false}
    return location
end

function PCS.NewEventHistoryPoint(now,level,at,includeLocation)
    if not PCS.Number(now) or not PCS.Number(level) or not PCS.Number(at) then return end
    if wallAt~=now then wallAt,wall=now,PCS.CurrentTimestamp() end
    if not wall then return end
    return {utc=wall,uptimeMs=Integer(now*1000),level=level,playedMs=Integer(math.max(0,at)*1000),
        location=includeLocation~=false and PlaceAt(now) or nil}
end

local function Archive()
    local db=PCS.db
    if not db or not PCS.history then return end
    local log=db.eventHistory
    if log==nil then
        log={schema=1,blocks={}}
        db.eventHistory=log
    end
    if type(log)=="table" and log.schema==1 and type(log.blocks)=="table" then return log end
end

local function BeginBlock(log,stamp)
    local _,build
    if type(GetBuildInfo)=="function" then _,build=GetBuildInfo() end
    block={utc=stamp.utc,uptimeMs=stamp.uptimeMs,text={},locations={},build=PublicText(build),trackerVersion=PCS.version}
    rows,strings,places={},{},{}
    lastPlace,lastPlaceIndex=nil,nil
    -- Keep the active block readable if the game saves outside PLAYER_LOGOUT.
    block.pending=rows
    log.blocks[#log.blocks+1]=block
    if not log.startedAt then log.startedAt=stamp.utc end
end

function PCS.FlushEventHistory()
    if not block then return end
    block.data=table.concat(rows,"\n")
    block.count=#rows
    block.pending=nil
    block,rows,strings,places=nil,nil,nil,nil
    lastPlace,lastPlaceIndex=nil,nil
end

local function Intern(value)
    local index=strings[value]
    if index then return index end
    index=#block.text+1
    block.text[index],strings[value]=value,index
    return index
end

local function LocationIndex(position)
    if not position then return 0 end
    if position==lastPlace then return lastPlaceIndex end
    -- Length-prefix free text so names containing delimiters cannot alias.
    local key=("%d:%s%d:%s:%s:%s:%s:%s:%s:%s:%s"):format(#position[1],position[1],#position[5],position[5],
        position[2],position[3],position[4],position[6],tostring(position[7]),tostring(position[8]),
        tostring(position[9]),tostring(position[10]))
    local index=places[key]
    if not index then
        index=#block.locations+1
        block.locations[index],places[key]=position,index
    end
    lastPlace,lastPlaceIndex=position,index
    return index
end

local function Token(value)
    if not PCS.Public(value) then return "" end
    local kind=type(value)
    if kind=="number" and PCS.Number(value) then return "n"..tostring(value) end
    if kind=="string" then return "s"..Intern(PublicText(value)) end
    if kind=="boolean" then return value and "t" or "f" end
    return ""
end

function PCS.ArchiveGameEvent(kind,stamp,session,...)
    local log=Archive()
    if not log then return end
    if not stamp then stamp=PCS.CaptureEventHistoryPoint() end
    if not stamp then return end
    if not block then BeginBlock(log,stamp) end
    local row={stamp.utc-block.utc,stamp.uptimeMs-block.uptimeMs,stamp.level,stamp.playedMs,
        LocationIndex(stamp.location),Intern(kind),Integer(session) or 0}
    for i=1,select("#",...) do row[7+i]=Token(select(i,...)) end
    rows[#rows+1]=table.concat(row,",")
    if #rows==blockSize then PCS.FlushEventHistory() end
end
