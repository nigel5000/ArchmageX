local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("LevelTracker") or _AMX
local continents={[0]=1415,[1]=1414}
local yardsPerTile=1600/3
local function Table(v) return PCS.Public(v) and type(v)=="table" end
local function Layer(map,index,layers)
    local layer=layers[index]
    if not Table(layer) then return end
    local w,h,tw,th=layer.layerWidth,layer.layerHeight,layer.tileWidth,layer.tileHeight
    if not (PCS.Number(w) and PCS.Number(h) and PCS.Number(tw) and PCS.Number(th) and math.min(w,h,tw,th)>0) then return end
    local cols,rows=math.ceil(w/tw),math.ceil(h/th)
    if cols*rows>256 then return end
    local files=PCS.Read(C_Map.GetMapArtLayerTextures,map,index)
    if not Table(files) or #files<cols*rows then return end
    for i=1,cols*rows do
        local f=files[i]
        if PCS.Number(f) and f>0 then return {w=w,h=h,tw=tw,th=th,cols=cols,rows=rows,files=files,index=index} end
    end
end

function PCS.JourneyMapLayers(frame,map)
    frame.artLayers=frame.artLayers or {}
    local result=frame.artLayers[map]
    if result~=nil then return result or nil end
    local layers=PCS.Read(C_Map and C_Map.GetMapArtLayers,map)
    if Table(layers) then
        result={}
        for i=1,math.min(#layers,8) do
            local layer=Layer(map,i,layers)
            if layer then result[#result+1]=layer end
        end
        table.sort(result,function(a,b)
            if a.w*a.h==b.w*b.h then return a.index<b.index end
            return a.w*a.h<b.w*b.h
        end)
        if #result==0 then result=false end
    else result=false end
    frame.artLayers[map]=result
    return result or nil
end

local function WorldCorner(map,x,y)
    if type(CreateVector2D)~="function" or type(C_Map.GetWorldPosFromMapPos)~="function" then return end
    local ok,id,a,b=pcall(function()
        local world,pos=C_Map.GetWorldPosFromMapPos(map,CreateVector2D(x,y))
        if not PCS.Public(pos) or not pos then return end
        local wx,wy=pos:GetXY()
        return world,wx,wy
    end)
    if ok and PCS.Number(id) and PCS.Number(a) and PCS.Number(b) then return id,a,b end
end

local function TileGrid(frame,map,world,rect)
    frame.detailGrids=frame.detailGrids or {}
    local cache=frame.detailGrids
    local key=world and -map or map
    if cache[key]~=nil then return cache[key] or nil end
    local id,a,b=WorldCorner(map,0,0)
    local id2,c,d=WorldCorner(map,1,0)
    local id3,e,f=WorldCorner(map,0,1)
    local result
    if id and id==id2 and id==id3 and (not world or world==id) and PCS.journeyMinimapTiles[id] then
        -- Inspect which vector axis changed when map X moved east. This avoids
        -- guessing whether this client returns (north,east) or (east,north).
        local east,south,dx,dy
        if math.abs(d-b)>1 and math.abs(e-a)>1 and math.abs(c-a)<1 and math.abs(f-b)<1 then
            east,south,dx,dy=b,a,d-b,e-a
        elseif math.abs(c-a)>1 and math.abs(f-b)>1 and math.abs(d-b)<1 and math.abs(e-a)<1 then
            east,south,dx,dy=a,b,c-a,f-b
        end
        if dx and dx<0 and dy<0 then
            local stepX=(rect[2]-rect[1])*yardsPerTile/-dx
            local stepY=(rect[4]-rect[3])*yardsPerTile/-dy
            result={id,rect[1]-(32-east/yardsPerTile)*stepX,rect[3]-(32-south/yardsPerTile)*stepY,stepX,stepY,rect}
        end
    end
    cache[key]=result or false
    return result
end

function PCS.JourneyMapMaxZoom(map)
    return map==947 and 96 or 64
end

local function SameArtFiles(art,other)
    if #art.files~=#other.files then return false end
    for i=1,#art.files do
        local file,previous=art.files[i],other.files[i]
        if PCS.Number(file) and file>0 and (not PCS.Number(previous) or file~=previous) then return false end
    end
    return true
end

-- Only offer actual resolution increases on the same map projection. Some
-- maps publish duplicate layers or layers with a different aspect ratio.
local function DetailChoices(layers,slots)
    if not layers or slots<1 then return end
    if not layers.higher then
        local base=layers[1]
        local higher,last={},base
        for i=2,#layers do
            local art=layers[i]
            if art.w>last.w and art.h>last.h and math.abs(art.w*base.h/(art.h*base.w)-1)<.01 then
                local same=SameArtFiles(art,base)
                for _,other in ipairs(higher) do
                    if same or SameArtFiles(art,other) then same=true;break end
                end
                if not same then higher[#higher+1]=art;last=art end
            end
        end
        layers.higher,layers.choices=higher,{}
    end
    if not layers.choices[slots] then
        local choices={}
        local count=math.min(slots,#layers.higher)
        for i=1,count do
            choices[i]=layers.higher[math.ceil(#layers.higher*i/count)]
        end
        layers.choices[slots]=choices
    end
    return layers.choices[slots]
end

-- Fade only the incoming artwork. The complete previous layer, including
-- revealed zone art, still covers the gaps between available finer tiles.
local function Blend(progress,middle,width)
    if width==0 then return progress>=middle and 1 or 0 end
    local low,high=math.max(0,middle-width/2),math.min(1,middle+width/2)
    local x=math.max(0,math.min(1,(progress-low)/(high-low)))
    return x*x*(3-2*x)
end

function PCS.JourneyWorldPaintedStages(db)
    local count=db.journeyMapLayerCount
    local terrain=db.journeyTerrainAlways and count>1
    local paintedCount=count-(terrain and 1 or 0)
    local span=math.min(terrain and db.journeyTerrainThreshold/100 or 1,.60)
    local spacing=span/(paintedCount>=3 and 3 or 2)
    local zone=paintedCount>=3 and span*2/3 or spacing
    return paintedCount,spacing,db.journeyZoneThreshold and db.journeyZoneThreshold/100 or zone
end

function PCS.UpdateJourneyMapDetail(frame)
    local zoom=frame.mapZoom or 1
    local nativeSources={}
    local terrainAlpha=0
    if frame.hasArt and C_Map and not frame.instanceMap and not PCS.db.journeyHideMap then
        local count=PCS.db.journeyMapLayerCount
        local width=PCS.db.journeyMapBlendWidth/100
        local progress=math.log(zoom)/math.log(PCS.JourneyMapMaxZoom(frame.mapID))
        local threshold=PCS.db.journeyTerrainThreshold/100
        local terrain=PCS.db.journeyTerrainAlways and count>1
        local localGrid
        if terrain and frame.mapID~=947 then
            localGrid=TileGrid(frame,frame.mapID,nil,{0,1,0,1})
            terrain=localGrid~=nil
        end
        local aw,ah=frame.artW,frame.artH
        local ax,ay=frame.artX,frame.artY
        local viewW,viewH=frame.mapViewport:GetWidth(),frame.mapViewport:GetHeight()
        local vx,vy=-frame.mapOffsetX/zoom-ax,-frame.mapOffsetY/zoom-ay
        local l,r=math.max(0,vx/aw),math.min(1,(vx+viewW/zoom)/aw)
        local t,b=math.max(0,vy/ah),math.min(1,(vy+viewH/zoom)/ah)
        local function Minimap(grid)
            if not grid then return end
            local id,x,y,dx,dy,rect=unpack(grid)
            local ll,rr,tt,bb=math.max(l,rect[1]),math.min(r,rect[2]),math.max(t,rect[3]),math.min(b,rect[4])
            if ll>=rr or tt>=bb then return end
            nativeSources[#nativeSources+1]={grid,
                math.max(0,math.floor((ll-x)/dx)),math.min(63,math.ceil((rr-x)/dx)-1),
                math.max(0,math.floor((tt-y)/dy)),math.min(63,math.ceil((bb-y)/dy)-1)}
        end
        if terrain then terrainAlpha=Blend(progress,threshold,width) end
        if terrainAlpha>0 then
            if frame.mapID==947 then
                for id,map in pairs(continents) do
                    local rect=PCS.JourneyWorldRect(map,frame.worldRects,0)
                    if rect and rect[1]<r and rect[2]>l and rect[3]<b and rect[4]>t then Minimap(TileGrid(frame,map,id,rect)) end
                end
            else
                Minimap(localGrid)
            end
        end
        local opacity,choices
        if frame.mapID==947 then
            local continent,zone=1,1
            local paintedCount,spacing,zoneThreshold=PCS.JourneyWorldPaintedStages(PCS.db)
            local fadeWidth=math.min(width,spacing)
            if paintedCount>=3 then
                continent=Blend(progress,spacing,fadeWidth)
            end
            if paintedCount>=2 then
                zone=Blend(progress,zoneThreshold,fadeWidth)
            end
            opacity={continent,zone,zone,0}
        else
            -- Local reveal patches always sit above the painted base sheets,
            -- including on higher-resolution sheets with unexplored parchment.
            opacity={0,0,0,1}
            local paintedCount=count-(terrain and 1 or 0)
            choices=DetailChoices(PCS.JourneyMapLayers(frame,frame.mapID),paintedCount-1)
            if choices then
                local span=math.min(terrain and threshold or 1,.60)
                local spacing=span/(#choices+1)
                for i=1,#choices do
                    opacity[i]=Blend(progress,spacing*i,math.min(width,spacing))
                end
            end
        end
        PCS.QueueJourneyPaintedMap(frame,l,r,t,b,opacity,choices)
    else
        PCS.ReleaseJourneyPaintedMap(frame)
    end
    PCS.QueueJourneyNativeTerrain(frame,nativeSources,terrainAlpha)
end
