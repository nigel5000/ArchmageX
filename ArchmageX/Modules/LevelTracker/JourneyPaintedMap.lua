local addon, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("LevelTracker") or _AMX
local worldMap=947
local edgeMask="Interface\\AddOns\\ArchmageX\\Modules\\LevelTracker\\JourneyPaintedEdge"
local unitRect={0,1,0,1}
local continents={1414,1415}
local maxPerFrame=32

local function Intersects(rect,l,r,t,b)
    return rect[1]<r and rect[2]>l and rect[3]<b and rect[4]>t
end

local function NextPowerOfTwo(v)
    local n=16
    while n<v do n=n*2 end
    return n
end

-- Reveal data comes from the client map-art tables. It includes every patch,
-- so the replay's artwork never depends on the viewer's exploration state.
local function MapTiles(frame,id,rect,baseSub,revealSub,isWorld,art,band)
    if not art then
        local layers=PCS.JourneyMapLayers(frame,id)
        art=layers and layers[1]
    end
    if not art then return {} end
    local tiles={}
    local artID=revealSub and PCS.Read(C_Map.GetMapArtID,id)
    local pieces=revealSub and PCS.Number(artID) and PCS.journeyPaintedReveal[artID]
    local sx,sy=(rect[2]-rect[1])/art.w,(rect[4]-rect[3])/art.h
    local function Add(file,x,y,w,h,fw,fh,sub)
        if not PCS.Number(file) or file<=0 then return end
        local l,r,t,b=math.max(0,x),math.min(art.w,x+w),math.max(0,y),math.min(art.h,y+h)
        if l>=r or t>=b then return end
        tiles[#tiles+1]={rect[1]+l*sx,rect[1]+r*sx,rect[3]+t*sy,rect[3]+b*sy,
            file,(l-x)/fw,(r-x)/fw,(t-y)/fh,(b-y)/fh,sub,isWorld and id,sub==revealSub and band or nil}
    end
    -- On the stitched world, the mostly blank parchment base of a revealed
    -- zone would cover nearby zones and the coast. Use the continent under it.
    if baseSub and (not pieces or not isWorld) then
        for j=0,art.rows-1 do for i=0,art.cols-1 do
            Add(art.files[j*art.cols+i+1],i*art.tw,j*art.th,art.tw,art.th,art.tw,art.th,baseSub)
        end end
    end
    if pieces then
        local keys={}
        for key in pairs(pieces) do keys[#keys+1]=key end
        table.sort(keys)
        for _,key in ipairs(keys) do
            local w,h,x,y=key:match("^(%d+):(%d+):(%-?%d+):(%-?%d+)$")
            if w then
                w,h,x,y=tonumber(w),tonumber(h),tonumber(x),tonumber(y)
                local cols=math.ceil(w/art.tw)
                local i=0
                for value in pieces[key]:gmatch("%d+") do
                    local a,c=(i%cols)*art.tw,math.floor(i/cols)*art.th
                    local tw,th=math.min(w-a,art.tw),math.min(h-c,art.th)
                    if tw>0 and th>0 then
                        Add(tonumber(value),x+a,y+c,tw,th,NextPowerOfTwo(tw),NextPowerOfTwo(th),revealSub)
                    end
                    i=i+1
                end
            end
        end
    end
    return tiles
end

local function WorldZones(frame)
    if frame.paintedZones and frame.paintedZoneRects==frame.worldRects then return frame.paintedZones end
    local zones,seen={},{}
    local function Add(id,sub,overlay)
        if not PCS.Number(id) or seen[id] then return end
        seen[id]=true
        local rect=PCS.JourneyWorldRect(id,frame.worldRects,0)
        if rect then zones[#zones+1]={id=id,rect=rect,sub=sub,overlay=overlay} end
    end
    for _,id in ipairs(continents) do
        Add(id,1)
        local maps=PCS.Read(C_Map.GetMapChildrenInfo,id,Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3,false)
        if PCS.Public(maps) and type(maps)=="table" then
            for _,map in ipairs(maps) do
                if PCS.Public(map) and type(map)=="table" then Add(map.mapID,2,3) end
            end
        end
    end
    -- Also use the known Forever outdoor zones if enumeration is incomplete.
    for id in pairs(PCS.WorldZoneAreas) do
        local info=PCS.Read(C_Map.GetMapInfo,id)
        if id<1453 or info and info.mapType==(Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3) then
            Add(id,2,3)
        end
    end
    table.sort(zones,function(a,b) return a.sub==b.sub and a.id<b.id or a.sub<b.sub end)
    -- Put revealed zone art above all parchment bases. Assign heavily
    -- overlapping neighbors different priorities within the three remaining
    -- sublevels, so recycling a texture does not reverse their border.
    for i,zone in ipairs(zones) do
        if zone.sub==2 then
            local area={0,0,0}
            local r=zone.rect
            for j=1,i-1 do
                local previous=zones[j]
                if previous.band and Intersects(previous.rect,unpack(r)) then
                    local p=previous.rect
                    local overlap=(math.min(p[2],r[2])-math.max(p[1],r[1]))*
                        (math.min(p[4],r[4])-math.max(p[3],r[3]))
                    local slot=previous.band-2
                    area[slot]=area[slot]+overlap
                end
            end
            local best=1
            for slot=2,3 do if area[slot]<area[best] then best=slot end end
            zone.band=best+2
        end
    end
    frame.paintedZones,frame.paintedZoneRects=zones,frame.worldRects
    return zones
end

local function Recycle(state,data,tile)
    PCS.RecycleJourneyTileFade(state,tile)
    tile:Hide()
    tile:SetTexture(nil)
    if tile.paintedMask then
        tile:RemoveMaskTexture(tile.paintedMask)
        tile.paintedMask=nil
    end
    state.pool[#state.pool+1]=tile
    state.live[data]=nil
end

function PCS.ReleaseJourneyPaintedMap(frame)
    local state=frame.paintedMap
    if not state then return end
    for data,tile in pairs(state.live) do Recycle(state,data,tile) end
    state.map,state.box,state.todo,state.next=nil,nil,nil,nil
end

function PCS.QueueJourneyPaintedMap(frame,l,r,t,b,opacity,choices)
    local state=frame.paintedMap
    if not state then state={pool={},live={},masks={},localTiles={},revision=0};frame.paintedMap=state end
    local map=frame.mapID
    if state.map~=map or state.x~=frame.artX or state.y~=frame.artY or state.w~=frame.artW or
        state.h~=frame.artH or state.rects~=frame.worldRects then
        PCS.ReleaseJourneyPaintedMap(frame)
        state.map,state.x,state.y,state.w,state.h=map,frame.artX,frame.artY,frame.artW,frame.artH
        state.rects,state.revision=frame.worldRects,state.revision+1
    end
    local changed,activeChanged=false,false
    for i=1,4 do
        local previous=state.opacity and state.opacity[i] or 0
        if previous~=opacity[i] then
            changed=true
            if previous==0 or opacity[i]==0 then activeChanged=true end
        end
    end
    if changed then
        for data,tile in pairs(state.live) do
            local group=data[10]
            if opacity[group]~=state.opacity[group] then PCS.UpdateJourneyTileFade(state,tile,opacity[group]) end
        end
    end
    if activeChanged or choices~=state.choices then state.box=nil end
    state.opacity,state.choices=opacity,choices
    local box=state.box
    local w,h=r-l,b-t
    if box and l>=box[1] and r<=box[2] and t>=box[3] and b<=box[4] and
        w>=box[5]*.7 and h>=box[6]*.7 then return end
    l,r,t,b=math.max(0,l-w*.12),math.min(1,r+w*.12),math.max(0,t-h*.12),math.min(1,b+h*.12)
    state.box={l,r,t,b,w,h}
    local wanted,todo={},{}
    local function Collect(tiles)
        for _,tile in ipairs(tiles) do
            if Intersects(tile,l,r,t,b) then
                wanted[tile]=true
                if not state.live[tile] then todo[#todo+1]=tile end
            end
        end
    end
    if map==worldMap and (opacity[1]>0 or opacity[2]>0) then
        for _,zone in ipairs(WorldZones(frame)) do
            if opacity[zone.sub]>0 and Intersects(zone.rect,l,r,t,b) then
                if not zone.tiles then
                    zone.tiles=MapTiles(frame,zone.id,zone.rect,zone.sub,zone.overlay,true,nil,zone.band)
                end
                Collect(zone.tiles)
            end
        end
    elseif map~=worldMap then
        local sheets=state.localTiles[map]
        if not sheets then
            sheets={reveal=MapTiles(frame,map,unitRect,nil,4,false)}
            state.localTiles[map]=sheets
        end
        if choices then
            for slot,layer in ipairs(choices) do
                if opacity[slot]>0 then
                    sheets[slot]=sheets[slot] or {}
                    local tiles=sheets[slot][layer]
                    if not tiles then
                        tiles=MapTiles(frame,map,unitRect,slot,nil,false,layer)
                        sheets[slot][layer]=tiles
                    end
                    Collect(tiles)
                end
            end
        end
        Collect(sheets.reveal)
    end
    for data,tile in pairs(state.live) do if not wanted[data] then Recycle(state,data,tile) end end
    state.todo,state.next=todo,1
end

local function Mask(frame,state,id)
    if not id or type(frame.map.CreateMaskTexture)~="function" then return end
    local mask=state.masks[id]
    if not mask then
        mask=frame.map:CreateMaskTexture()
        mask:SetTexture(edgeMask,"CLAMPTOBLACKADDITIVE","CLAMPTOBLACKADDITIVE")
        state.masks[id]=mask
    end
    if mask.mapRevision~=state.revision then
        local rect=PCS.JourneyWorldRect(id,frame.worldRects,0)
        if not rect then return end
        PCS.PlaceJourneyMapTile(mask,frame,unpack(rect))
        mask.mapRevision=state.revision
    end
    return mask
end

function PCS.PumpJourneyPaintedMap(frame,dt)
    local state=frame.paintedMap
    if not state then return end
    if not state.todo then PCS.PumpJourneyTileFades(state,dt);return end
    local stop=math.min(#state.todo,state.next+maxPerFrame-1)
    for i=state.next,stop do
        local data=state.todo[i]
        local l,r,t,b,file,u0,u1,v0,v1,sub,id,band=unpack(data)
        local tile=table.remove(state.pool) or frame.map:CreateTexture(nil,"ARTWORK")
        tile:SetDrawLayer("ARTWORK",band or sub)
        PCS.PlaceJourneyMapTile(tile,frame,l,r,t,b)
        tile:SetTexCoord(u0,u1,v0,v1)
        if tile:SetTexture(file,nil,nil,"LINEAR")==false then
            tile:Hide()
            state.pool[#state.pool+1]=tile
        else
            local mask=Mask(frame,state,id)
            if mask and type(tile.AddMaskTexture)=="function" then
                tile:AddMaskTexture(mask)
                tile.paintedMask=mask
            end
            tile:Show()
            state.live[data]=tile
            PCS.StartJourneyTileFade(state,tile,state.opacity[sub])
        end
    end
    PCS.PumpJourneyTileFades(state,dt)
    if stop>=#state.todo then state.todo,state.next=nil,nil else state.next=stop+1 end
end
