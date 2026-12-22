local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("LevelTracker") or _AMX
local blockSize=256
local block,rows,strings,places
local locationAt,location,wallAt,wall
local lastPlace,lastPlaceIndex

local ESC_MAP={["\\"]="\\\\",["\n"]="\\n",["\r"]="\\r",["\t"]="\\t"}
local UNESC_MAP={["\\"]="\\",n="\n",r="\r",t="\t"}

local function EscapeField(s)
    if not s:find("[\\\n\r\t]") then return s end
    return (s:gsub("[\\\n\r\t]",ESC_MAP))
end

local function UnescapeField(s)
    if not s:find("\\",1,true) then return s end
    return (s:gsub("\\(.)",UNESC_MAP))
end

local function PackTextTable(list)
    if type(list)~="table" then return nil end
    local n=#list
    local count=0
    for k,v in pairs(list) do
        count=count+1
        if type(k)~="number" or k<1 or k>n or math.floor(k)~=k or type(v)~="string" then return nil end
    end
    if count~=n then return nil end
    if n==0 then return "" end
    local out={}
    for i=1,n do out[i]=EscapeField(list[i]) end
    return table.concat(out,"\n").."\n"
end

local function UnpackTextString(packed)
    local out={}
    if packed=="" then return out end
    local n=0
    for line in packed:gmatch("([^\n]*)\n") do
        n=n+1
        out[n]=UnescapeField(line)
    end
    return out
end

local function PackLocationsTable(list)
    if type(list)~="table" then return nil end
    local n=#list
    local count=0
    for k,loc in pairs(list) do
        count=count+1
        if type(k)~="number" or k<1 or k>n or math.floor(k)~=k or type(loc)~="table" then return nil end
        local lk=0
        for _ in pairs(loc) do lk=lk+1 end
        if lk~=10 or #loc~=10 then return nil end
        if type(loc[1])~="string" or type(loc[2])~="string" or type(loc[3])~="number" or type(loc[4])~="number"
            or type(loc[5])~="string" or type(loc[6])~="string" then return nil end
        for f=7,10 do
            local v=loc[f]
            if v~=false and type(v)~="number" then return nil end
        end
    end
    if count~=n then return nil end
    if n==0 then return "" end
    local out,row={},{}
    for i=1,n do
        local loc=list[i]
        row[1]=EscapeField(loc[1])
        row[2]=EscapeField(loc[2])
        row[3]=tostring(loc[3])
        row[4]=tostring(loc[4])
        row[5]=EscapeField(loc[5])
        row[6]=EscapeField(loc[6])
        row[7]=loc[7]==false and "" or tostring(loc[7])
        row[8]=loc[8]==false and "" or tostring(loc[8])
        row[9]=loc[9]==false and "" or tostring(loc[9])
        row[10]=loc[10]==false and "" or tostring(loc[10])
        out[i]=table.concat(row,"\t")
    end
    return table.concat(out,"\n").."\n"
end

local function UnpackLocationsString(packed)
    local out={}
    if packed=="" then return out end
    local n=0
    for line in packed:gmatch("([^\n]*)\n") do
        local a,b,c,d,e,f,g,h,i,j=line:match("^([^\t]*)\t([^\t]*)\t([^\t]*)\t([^\t]*)\t([^\t]*)\t([^\t]*)\t([^\t]*)\t([^\t]*)\t([^\t]*)\t([^\t]*)$")
        if a then
            n=n+1
            out[n]={
                UnescapeField(a),UnescapeField(b),tonumber(c) or 0,tonumber(d) or 0,
                UnescapeField(e),UnescapeField(f),
                g~="" and tonumber(g) or false,
                h~="" and tonumber(h) or false,
                i~="" and tonumber(i) or false,
                j~="" and tonumber(j) or false,
            }
        end
    end
    return out
end

function PCS.EventBlockText(b)
    if type(b)~="table" then return nil end
    if type(b.text)=="table" then return b.text end
    if PCS.Public(b.text) and type(b.text)=="string" then return UnpackTextString(b.text) end
end

function PCS.EventBlockLocations(b)
    if type(b)~="table" then return nil end
    if type(b.locations)=="table" then return b.locations end
    if PCS.Public(b.locations) and type(b.locations)=="string" then return UnpackLocationsString(b.locations) end
end

function PCS.EventBlockFindText(b,target)
    if type(b)~="table" or type(target)~="string" then return nil end
    if type(b.text)=="table" then
        for idx,v in ipairs(b.text) do
            if v==target then return idx end
        end
        return nil
    end
    if PCS.Public(b.text) and type(b.text)=="string" then
        local packed=b.text
        if packed=="" then return nil end
        local needle=EscapeField(target)
        local nlen=#needle
        if packed:sub(1,nlen+1)==needle.."\n" then return 1 end
        local pos=packed:find("\n"..needle.."\n",1,true)
        if not pos then return nil end
        local idx,p=2,1
        while true do
            local nl=packed:find("\n",p,true)
            if not nl or nl>=pos then break end
            idx=idx+1
            p=nl+1
        end
        return idx
    end
end

function PCS.PackEventBlock(b)
    if type(b)~="table" or b==block or b.pending~=nil or not (PCS.Public(b.data) and type(b.data)=="string") then
        return false
    end
    local changed=false
    if type(b.text)=="table" then
        local packed=PackTextTable(b.text)
        if packed then b.text=packed;changed=true end
    end
    if type(b.locations)=="table" then
        local packed=PackLocationsTable(b.locations)
        if packed then b.locations=packed;changed=true end
    end
    return changed
end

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

function PCS.CompactEventHistory()
    local log=Archive()
    if not log then return 0 end
    local compacted=0
    for i=1,#log.blocks do
        if PCS.PackEventBlock(log.blocks[i]) then compacted=compacted+1 end
    end
    return compacted
end

function PCS.FlushEventHistory()
    if not block then return end
    local closing=block
    closing.data=table.concat(rows,"\n")
    closing.count=#rows
    closing.pending=nil
    block,rows,strings,places=nil,nil,nil,nil
    lastPlace,lastPlaceIndex=nil,nil
    PCS.PackEventBlock(closing)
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
