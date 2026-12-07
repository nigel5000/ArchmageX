local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("LevelTracker") or _AMX
-- A block stores map ID, start time in tenths, printable samples,
-- whether it continues the previous block, end time, sample interval,
-- optional instance ID, and a flag for raw UnitPosition yards.
-- Raw coordinates keep the native axis order, signed at 1/100 yard.
local key="journeyRouteV1"
local alphabet="0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz_-"
local digit,steps={},4095
local blockSize,stride,rawStride,rawZero=128,7,11,64^4/2
local maxDelta=64^3-1
local nextAt,last,sampleInstance,sampleKind,sampleMap
PCS.journeyRouteIntervalMin,PCS.journeyRouteIntervalMax=1,30
for i=1,#alphabet do digit[alphabet:byte(i)]=i-1 end

local function Table(v) return PCS.Public(v) and type(v)=="table" end
local function Int(v) return PCS.Number(v) and v>=0 and v==math.floor(v) end
local function Coord(v) return PCS.Number(v) and v>=0 and v<=1 end
local function Chr(n) return alphabet:sub(n+1,n+1) end
local function Two(n) return Chr(math.floor(n/64))..Chr(n%64) end
local function Pack(dt,x,y)
    return Chr(math.floor(dt/4096))..Two(dt%4096)..Two(math.floor(x*steps+.5))..Two(math.floor(y*steps+.5))
end
local function Unpack(raw,i)
    local a,b,c,d,e,f,g=raw:byte(i,i+6)
    return digit[a]*4096+digit[b]*64+digit[c],(digit[d]*64+digit[e])/steps,(digit[f]*64+digit[g])/steps
end

local function RawCoord(v)
    return PCS.Number(v) and math.abs(v)<(rawZero-1)/100
end
local function Four(n) return Two(math.floor(n/4096))..Two(n%4096) end
local function PackRaw(dt,x,y)
    return Chr(math.floor(dt/4096))..Two(dt%4096)..Four(math.floor(x*100+.5)+rawZero)..Four(math.floor(y*100+.5)+rawZero)
end
local function UnpackSample(block,i)
    if not block[8] then return Unpack(block[3],i) end
    local a,b,c,d,e,f,g,h,j,k,l=block[3]:byte(i,i+10)
    return digit[a]*4096+digit[b]*64+digit[c],
        (digit[d]*262144+digit[e]*4096+digit[f]*64+digit[g]-rawZero)/100,
        (digit[h]*262144+digit[j]*4096+digit[k]*64+digit[l]-rawZero)/100
end
local function Stride(block) return block[8] and rawStride or stride end

function PCS.CleanJourneyRoute(record)
    local input=record[key]
    if not Table(input) then record[key]=nil;return end
    local out,tail,continuous,previous={},-1,true
    for _,block in ipairs(input) do
        local instance=Table(block) and Int(block[7]) and block[7]>1 and block[7] or nil
        local raw=Table(block) and PCS.Public(block[8]) and block[8]==true
        local width=raw and rawStride or stride
        if Table(block) and (not raw or instance) and Int(block[1]) and (block[1]>0 or raw) and
            Int(block[2]) and block[2]>=tail and PCS.Public(block[3]) and type(block[3])=="string" and #block[3]>0 and
            #block[3]<=blockSize*width and #block[3]%width==0 and block[3]:match("^000[0-9A-Za-z_%-]*$") and
            Int(block[5]) and block[5]>=block[2] and block[5]<=record.elapsed*10+.51 and
            Int(block[6]) and block[6]>=PCS.journeyRouteIntervalMin and block[6]<=PCS.journeyRouteIntervalMax then
            local sum=block[2]
            for i=width+1,#block[3],width do
                local a,b,c=block[3]:byte(i,i+2)
                sum=sum+digit[a]*4096+digit[b]*64+digit[c]
            end
            if sum==block[5] then
                local join=continuous and PCS.Public(block[4]) and block[4]==true and previous and
                    previous[7]==instance and previous[8]==raw or false
                local item={block[1],block[2],block[3],join,block[5],block[6],instance,raw}
                out[#out+1]=item
                tail,continuous,previous=block[5],true,item
            else continuous=false end
        else continuous=false end
    end
    record[key]=#out>0 and out or nil
end

function PCS.ResetJourneyRoute()
    nextAt,last,sampleInstance,sampleKind,sampleMap=nil,nil,nil,nil,nil
end

function PCS.SetJourneyRouteInterval(value)
    local interval=math.max(PCS.journeyRouteIntervalMin,math.min(PCS.journeyRouteIntervalMax,value))
    if interval~=PCS.db.journeyRouteInterval then
        PCS.db.journeyRouteInterval=interval
        nextAt=last and last.now+interval
    end
end

local function XY(pos)
    if not PCS.Public(pos) or not pos then return end
    local function Read() return pos:GetXY() end
    local ok,x,y=pcall(Read)
    if ok and PCS.Number(x) and PCS.Number(y) then return x,y end
end

local function World(map,pos)
    local fn=C_Map and C_Map.GetWorldPosFromMapPos
    if type(fn)~="function" then return end
    local ok,continent,point=pcall(fn,map,pos)
    if ok and Int(continent) then
        local x,y=XY(point)
        if x then return continent,x,y end
    end
end

-- A stale outdoor best-map ID during loading is not an instance floor.
function PCS.JourneyInstanceMap(id,instance,name)
    if not Int(id) or id==0 or not C_Map then return end
    if type(CreateVector2D)=="function" then
        local ok,center=pcall(CreateVector2D,.5,.5)
        local physical=ok and World(id,center)
        if physical~=nil then return physical==instance and id or nil end
    end
    local info=PCS.Read(C_Map.GetMapInfo,id)
    if not Table(info) then return end
    local kind=info.mapType
    if not PCS.Public(kind) then return end
    local types=Enum and Enum.UIMapType
    if kind==(types and types.Dungeon or 4) or kind==(types and types.Micro or 5) or
        kind==(types and types.Zone or 3) and PCS.Public(info.name) and info.name==name then return id end
end

local function Connected(point,interval)
    if not last or point.instance~=last.instance or point.raw~=last.raw then return false end
    local dt=point.now-last.now
    if dt<=0 or dt>math.max(interval,last.interval)*1.75+.25 then return false end
    local maxDistance=math.max(110,dt*110)
    if point.raw then return (point.x-last.x)^2+(point.y-last.y)^2<=maxDistance^2 end
    if point.instance and point.map~=last.map then return false end -- a separate floor is a separate canvas
    if point.continent and last.continent then
        if point.continent~=last.continent then return false end
        return (point.wx-last.wx)^2+(point.wy-last.wy)^2<=maxDistance^2
    end
    if point.map~=last.map then return false end
    local dx,dy=point.x-last.x,point.y-last.y
    local fn=C_Map and C_Map.GetMapWorldSize
    if type(fn)=="function" then
        local ok,w,h=pcall(fn,point.map)
        if ok and PCS.Number(w) and PCS.Number(h) and w>0 and h>0 then
            return (dx*w)^2+(dy*h)^2<=maxDistance^2
        end
    end
    return math.abs(dx)<=.15 and math.abs(dy)<=.15
end

function PCS.PollJourneyRoute(record,now,force)
    if not record or not PCS.Number(now) or not PCS.db.journeyReplayRecording then
        PCS.ResetJourneyRoute();return
    end
    local name,kind,map,instance=PCS.JourneyReplayLocation()
    if not kind or kind~="world" and not instance then PCS.ResetJourneyRoute();return end
    if kind~=sampleKind or instance~=sampleInstance then
        nextAt,last,sampleKind,sampleInstance=nil,nil,kind,instance
    end
    local changed=map~=sampleMap
    if not force and not changed and nextAt and now<nextAt then return end
    sampleMap=map
    local interval=PCS.db.journeyRouteInterval
    if changed or not nextAt or now>=nextAt then nextAt=now+interval end
    local function Sample(id)
        if not Int(id) or id==0 then return end
        local pos=PCS.Read(C_Map and C_Map.GetPlayerMapPosition,id,"player")
        local x,y=XY(pos)
        if Coord(x) and Coord(y) and (not instance or x~=0 or y~=0) then return pos,x,y end
    end
    local pos,x,y=Sample(map)
    if not pos then
        local best=PCS.Read(C_Map and C_Map.GetBestMapForUnit,"player")
        if best~=map then
            local candidate=best
            if instance then candidate=PCS.JourneyInstanceMap(best,instance,name) end
            if candidate then map=candidate;pos,x,y=Sample(map) end
        end
    end
    local raw=false
    if not pos and instance and type(UnitPosition)=="function" then
        local ok,a,b,_,world=pcall(UnitPosition,"player")
        if ok and Int(world) and world==instance and RawCoord(a) and RawCoord(b) then
            x,y,raw,map=a,b,true,map or 0
        end
    end
    if not pos and not raw then last=nil;return end
    local at=math.floor(record.elapsed*10+.5)
    local continent,wx,wy
    if pos then continent,wx,wy=World(map,pos) end
    local point={now=now,interval=interval,map=map,x=x,y=y,continent=continent,wx=wx,wy=wy,instance=instance,raw=raw}
    local pack,width=Pack,stride
    if raw then pack,width=PackRaw,rawStride end
    local join=Connected(point,interval)
    local list=record[key]
    if not list then list={};record[key]=list end
    local block=list[#list]
    local delta=block and at-block[5]
    if delta and delta<=0 then
        if changed then nextAt=now+.1 end
        return
    end
    if join and last.record==record and block and block[1]==map and block[6]==interval and
        #block[3]<blockSize*width and delta<=maxDelta and block[7]==instance and (block[8]==true)==raw then
        block[3],block[5]=block[3]..pack(delta,x,y),at
    else
        list[#list+1]={map,at,pack(0,x,y),join,at,interval,instance,raw}
    end
    point.record=record
    last=point
end

function PCS.AppendJourneyRouteBlocks(target,record,base)
    local count=0
    for _,block in ipairs(record[key] or {}) do
        target[#target+1]={base+block[2]/10,base+block[5]/10,base,{unpack(block,1,8)}}
        count=count+#block[3]/Stride(block)
    end
    return count
end

function PCS.VisitJourneyRouteBlock(entry,visit)
    local block,base=entry[4],entry[3]
    local stamp=block[2]
    for i=1,#block[3],Stride(block) do
        local dt,x,y=UnpackSample(block,i)
        stamp=stamp+dt
        visit({base+stamp/10,block[1],x,y,i>1 or block[4],block[6],block[7],block[8]})
    end
end

-- Route blocks contain at most 128 samples. Keep the previous point and
-- open run across batches so a stationary stretch can span block boundaries.
function PCS.ScanJourneyStationaryRuns(blocks,scan,blockLimit)
    local runs,previous,run=scan.runs,scan.previous,scan.run
    local function Visit(point)
        if previous and point[5] and point[1]>previous[1] and
            point[1]-previous[1]<=math.max(previous[6],point[6])*1.75+.25 and
            point[2]==previous[2] and point[3]==previous[3] and point[4]==previous[4] and
            point[7]==previous[7] and (point[8]==true)==(previous[8]==true) then
            if run then run[2]=point[1]
            else
                run={previous[1],point[1]}
                runs[#runs+1]=run
            end
        else
            run=nil
        end
        previous=point
    end
    local last=math.min(#blocks,scan.nextBlock+blockLimit-1)
    for i=scan.nextBlock,last do PCS.VisitJourneyRouteBlock(blocks[i],Visit) end
    scan.nextBlock,scan.previous,scan.run=last+1,previous,run
    return last==#blocks
end

local function Metric(cache,id)
    local value=cache[id]
    if value~=nil then return value or nil end
    local w,h
    if C_Map and type(C_Map.GetMapWorldSize)=="function" then
        local ok,a,b=pcall(C_Map.GetMapWorldSize,id)
        if ok and PCS.Number(a) and PCS.Number(b) and a>0 and b>0 then w,h=a,b end
    end
    if type(CreateVector2D)=="function" then
        local ok,realm,a,b,xa,xb,ya,yb=pcall(function()
            local origin,ox,oy=World(id,CreateVector2D(0,0))
            local across,ax,ay=World(id,CreateVector2D(1,0))
            local down,dx,dy=World(id,CreateVector2D(0,1))
            if origin and origin==across and origin==down and (ax~=ox or ay~=oy) and (dx~=ox or dy~=oy) then
                return origin,ox,oy,ax-ox,ay-oy,dx-ox,dy-oy
            end
        end)
        if ok and realm then value={realm,a,b,xa,xb,ya,yb} end
    end
    if not value and w then value={false,0,0,w,0,0,h} end
    cache[id]=value or false
    return value or nil
end

function PCS.JourneyRouteLegYards(cache,a,b)
    if not b[5] or a[7]~=b[7] or (a[8]==true)~=(b[8]==true) then return end
    if a[8] then return math.sqrt((b[3]-a[3])^2+(b[4]-a[4])^2) end
    if a[2]==b[2] and a[3]==b[3] and a[4]==b[4] then return 0 end
    local m,n=Metric(cache,a[2]),Metric(cache,b[2])
    if not m or not n or a[2]~=b[2] and (not m[1] or m[1]~=n[1]) then return end
    local function XY(k,p)
        return k[2]+p[3]*k[4]+p[4]*k[6],k[3]+p[3]*k[5]+p[4]*k[7]
    end
    local x,y=XY(m,a)
    local u,v=XY(n,b)
    return math.sqrt((u-x)^2+(v-y)^2)
end

-- Lightweight pair lookup for persistent milestone pins.
function PCS.JourneyRouteAround(blocks,at)
    local lo,hi=0,#blocks
    while lo<hi do
        local mid=math.floor((lo+hi+1)/2)
        if blocks[mid][1]<=at then lo=mid else hi=mid-1 end
    end
    local entry=blocks[lo]
    if not entry then return end
    local block,base=entry[4],entry[3]
    local stamp=block[2]
    local tail,x,y,join
    for i=1,#block[3],Stride(block) do
        local dt,a,b=UnpackSample(block,i)
        stamp=stamp+dt
        local t=base+stamp/10
        if t>at then
            if tail then
                return {tail,block[1],x,y,join,block[6],block[7],block[8]},
                    {t,block[1],a,b,i>1 or block[4],block[6],block[7],block[8]}
            end
            return
        end
        tail,x,y,join=t,a,b,i>1 or block[4]
    end
    local nextEntry=blocks[lo+1]
    local after
    if nextEntry then
        local nextBlock=nextEntry[4]
        local _,a,b=UnpackSample(nextBlock,1)
        after={nextEntry[1],nextBlock[1],a,b,nextBlock[4],nextBlock[6],nextBlock[7],nextBlock[8]}
    end
    if tail then return {tail,block[1],x,y,join,block[6],block[7],block[8]},after end
end

-- Decode only the recent trail and one point ahead of the playhead.
function PCS.JourneyRouteWindow(blocks,at,limit)
    local lo,hi=0,#blocks
    while lo<hi do
        local mid=math.floor((lo+hi+1)/2)
        if blocks[mid][1]<=at then lo=mid else hi=mid-1 end
    end
    if lo==0 then return {} end
    local batches,points,after={},0,nil
    for j=lo,1,-1 do
        local entry=blocks[j]
        local base,block=entry[3],entry[4]
        local stamp=block[2]
        local batch={}
        for i=1,#block[3],Stride(block) do
            local dt,x,y=UnpackSample(block,i)
            stamp=stamp+dt
            local t=base+stamp/10
            local point={t,block[1],x,y,i>1 or block[4],block[6],block[7],block[8]}
            if t>at then after=after or point;break end
            batch[#batch+1]=point
        end
        batches[#batches+1]=batch
        points=points+#batch
        if points>=limit then break end
    end
    if not after and blocks[lo+1] then
        local entry=blocks[lo+1]
        local block=entry[4]
        local _,x,y=UnpackSample(block,1)
        after={entry[1],block[1],x,y,block[4],block[6],block[7],block[8]}
    end
    local route,skip={},math.max(0,points-limit)
    for j=#batches,1,-1 do
        local batch=batches[j]
        for i=1,#batch do
            if skip>0 then skip=skip-1 else route[#route+1]=batch[i] end
        end
    end
    return route,after
end
