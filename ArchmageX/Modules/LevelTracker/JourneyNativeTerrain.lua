local addon, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("LevelTracker") or _AMX
local edgeArt="Interface\\AddOns\\ArchmageX\\Modules\\LevelTracker\\JourneyPaintedEdge"
local maxPerFrame,maxVisibleCells=40,256
local tileFadeSeconds=.16

-- Both sides of a shared edge use the same canvas coordinate. An independently
-- rounded origin and width can leave a one-pixel crack at fractional UI scales.
function PCS.PlaceJourneyMapTile(tile,frame,l,r,t,b)
    if not tile.journeyTileSampling then
        if tile.SetSnapToPixelGrid then tile:SetSnapToPixelGrid(false) end
        if tile.SetTexelSnappingBias then tile:SetTexelSnappingBias(0) end
        tile.journeyTileSampling=true
    end
    local x,y,w,h=frame.artX,frame.artY,frame.artW,frame.artH
    tile:ClearAllPoints()
    tile:SetPoint("BOTTOMRIGHT",frame.map,"TOPLEFT",x+r*w,-(y+b*h))
    tile:SetPoint("TOPLEFT",frame.map,"TOPLEFT",x+l*w,-(y+t*h))
end

-- Painted layers and native terrain share the same texture-readiness policy.
-- On clients without a readiness query, SetTexture's result is all we have.
function PCS.JourneyMapTileReady(tile)
    return not tile.IsObjectLoaded or tile:IsObjectLoaded()
end

function PCS.UpdateJourneyTileFade(state,tile,target)
    tile.journeyAlpha=target
    tile:SetAlpha(target*tile.journeyReveal)
end

local function StartReveal(state,tile)
    if PCS.db.journeyMapBlendWidth==0 then
        tile.journeyReveal=1
        tile:SetAlpha(tile.journeyAlpha)
    else
        state.fading[tile]=true
    end
end

function PCS.StartJourneyTileFade(state,tile,target)
    if not state.fading then
        state.fading,state.waiting={},{}
        state.loadClock,state.loadInterval=0,.075
    end
    tile.journeyReveal,tile.journeyAlpha=0,target
    tile:SetAlpha(0)
    if PCS.JourneyMapTileReady(tile) then
        StartReveal(state,tile)
    else
        state.waiting[tile]=0
        state.loadInterval=.075
    end
end

function PCS.RecycleJourneyTileFade(state,tile)
    if state.fading then state.fading[tile],state.waiting[tile]=nil,nil end
end

function PCS.PumpJourneyTileFades(state,dt)
    if not state.fading then return end
    dt=dt or 1/60
    if next(state.waiting) then
        state.loadClock=state.loadClock+dt
        if state.loadClock>=state.loadInterval then
            -- An invalid or slow file stays transparent over the parent map.
            -- Back off to one probe per second after the initial loading window.
            local interval=1
            for tile,age in pairs(state.waiting) do
                if PCS.JourneyMapTileReady(tile) then
                    state.waiting[tile]=nil
                    StartReveal(state,tile)
                else
                    age=age+state.loadClock
                    state.waiting[tile]=age
                    if age<4 then interval=.075 end
                end
            end
            state.loadClock,state.loadInterval=0,interval
        end
    end
    for tile in pairs(state.fading) do
        local amount=PCS.db.journeyMapBlendWidth==0 and 1 or math.min(1,tile.journeyReveal+dt/tileFadeSeconds)
        tile.journeyReveal=amount
        tile:SetAlpha(tile.journeyAlpha*amount)
        if amount==1 then state.fading[tile]=nil end
    end
end

local function HasTile(files,i,j)
    if i<0 or i>63 or j<0 or j>63 then return false end
    local file=files[i*64+j]
    return file and file>0
end

local function MaskRange(firstNeighbor,lastNeighbor)
    if firstNeighbor and lastNeighbor then return .25,.75 end
    if firstNeighbor then return .5,1 end
    if lastNeighbor then return 0,.5 end
    return 0,1
end

local function FeatherTerrain(frame,state,tile,key,l,r,t,b,u0,u1,v0,v1)
    if state.maskUnavailable or not frame.map.CreateMaskTexture or not tile.AddMaskTexture or not tile.RemoveMaskTexture then return end
    local files=PCS.journeyMinimapTiles[math.floor(key/4096)]
    local index=key%4096
    local i,j=math.floor(index/64),index%64
    -- Look beyond the viewport. Panning an intact grid must never introduce
    -- a feathered stripe just because a neighbor's texture has been recycled.
    local left,right=HasTile(files,i-1,j),HasTile(files,i+1,j)
    local top,bottom=HasTile(files,i,j-1),HasTile(files,i,j+1)
    if left and right and top and bottom then return end
    local mask=table.remove(state.maskPool)
    if not mask then
        mask=frame.map:CreateMaskTexture()
        if not mask or not mask.SetTexCoord or mask:SetTexture(edgeArt,"CLAMPTOBLACKADDITIVE","CLAMPTOBLACKADDITIVE")==false then
            if mask then mask:Hide() end
            state.maskUnavailable=true
            return
        end
    end
    local s0,s1=MaskRange(left,right)
    local t0,t1=MaskRange(top,bottom)
    -- A zone's projection can crop the edge tile. Crop the mask with the art.
    mask:SetTexCoord(s0+(s1-s0)*u0,s0+(s1-s0)*u1,t0+(t1-t0)*v0,t0+(t1-t0)*v1)
    PCS.PlaceJourneyMapTile(mask,frame,l,r,t,b)
    mask:Show()
    tile:AddMaskTexture(mask)
    tile.journeyTerrainMask=mask
end

local function Recycle(state,key,tile)
    state.live[key]=nil
    PCS.RecycleJourneyTileFade(state,tile)
    tile:Hide()
    local mask=tile.journeyTerrainMask
    if mask then
        tile:RemoveMaskTexture(mask)
        mask:Hide()
        state.maskPool[#state.maskPool+1]=mask
        tile.journeyTerrainMask=nil
    end
    tile:SetTexture(nil)
    state.pool[#state.pool+1]=tile
end

function PCS.ReleaseJourneyNativeTerrain(frame)
    local state=frame.nativeTerrain
    if not state then return end
    for key,tile in pairs(state.live) do Recycle(state,key,tile) end
    state.signature,state.todo,state.next=nil,nil,nil
end

function PCS.QueueJourneyNativeTerrain(frame,sources,alpha)
    local state=frame.nativeTerrain
    if not sources or #sources==0 then PCS.ReleaseJourneyNativeTerrain(frame);return end
    -- A very early custom terrain switch can cover an entire continent. Fade
    -- back to the painted map before that would require hundreds of textures.
    local cells=0
    for _,s in ipairs(sources) do
        cells=cells+math.max(0,s[3]-s[2]+1)*math.max(0,s[5]-s[4]+1)
    end
    if cells>=maxVisibleCells then PCS.ReleaseJourneyNativeTerrain(frame);return end
    local density=math.min(1,(maxVisibleCells-cells)/64)
    alpha=(alpha or 1)*density*density*(3-2*density)
    if not state then
        state={live={},pool={},maskPool={}}
        frame.nativeTerrain=state
    end
    local projection=table.concat({frame.mapID,frame.artX,frame.artY,frame.artW,frame.artH},":")
    if state.projection~=projection then PCS.ReleaseJourneyNativeTerrain(frame);state.projection=projection end
    if state.alpha~=alpha then
        state.alpha=alpha
        for _,tile in pairs(state.live) do PCS.UpdateJourneyTileFade(state,tile,alpha) end
    end
    local signature={projection}
    for _,s in ipairs(sources) do
        signature[#signature+1]=table.concat({s[1][1],s[2],s[3],s[4],s[5]},":")
    end
    signature=table.concat(signature,"/")
    if signature==state.signature then return end
    local wanted,todo={},{}
    for _,s in ipairs(sources) do
        local id,x,y,dx,dy,rect=unpack(s[1])
        local files=PCS.journeyMinimapTiles[id]
        for i=s[2],s[3] do for j=s[4],s[5] do
            local index=i*64+j
            local file=files[index]
            if PCS.Number(file) and file>0 then
                local a,c=x+i*dx,y+j*dy
                local l,r=math.max(rect[1],a),math.min(rect[2],x+(i+1)*dx)
                local t,b=math.max(rect[3],c),math.min(rect[4],y+(j+1)*dy)
                if l<r and t<b then
                    local key=id*4096+index
                    wanted[key]=true
                    if not state.live[key] then
                        todo[#todo+1]={key,file,l,r,t,b,math.max(0,(l-a)/dx),math.min(1,(r-a)/dx),
                            math.max(0,(t-c)/dy),math.min(1,(b-c)/dy)}
                    end
                end
            end
        end end
    end
    for key,tile in pairs(state.live) do
        if not wanted[key] then Recycle(state,key,tile) end
    end
    state.signature,state.todo,state.next=signature,todo,1
end

function PCS.PumpJourneyNativeTerrain(frame,dt)
    local state=frame.nativeTerrain
    if not state then return end
    PCS.PumpJourneyTileFades(state,dt)
    if not state.todo then return end
    local todo,start=state.todo,state.next
    local stop=math.min(#todo,start+maxPerFrame-1)
    for i=start,stop do
        local key,file,l,r,t,b,u0,u1,v0,v1=unpack(todo[i])
        local tile=table.remove(state.pool) or frame.map:CreateTexture(nil,"ARTWORK",nil,6)
        PCS.PlaceJourneyMapTile(tile,frame,l,r,t,b)
        tile:SetTexCoord(u0,u1,v0,v1)
        if tile:SetTexture(file,nil,nil,"LINEAR")==false then
            tile:Hide();state.pool[#state.pool+1]=tile
        else
            FeatherTerrain(frame,state,tile,key,l,r,t,b,u0,u1,v0,v1)
            tile:Show()
            state.live[key]=tile
            PCS.StartJourneyTileFade(state,tile,state.alpha)
        end
    end
    if stop>=#todo then state.todo,state.next=nil,nil else state.next=stop+1 end
end
