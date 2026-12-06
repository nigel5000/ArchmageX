local _,PCS=...
local art="Interface\\AddOns\\LevelTracker\\JourneyHeatSpot.tga"
local cellPixels=12
local ramp={{.12,.24,1},{0,.78,1},{.05,.86,.38},{1,.90,.10},{1,.43,.03},{1,.08,.05}}
PCS.journeyHeatLegend="Heat: |cff4485ffless|r / |cffff5a18more|r time"

function PCS.HideJourneyHeatmap(frame)
    for i=1,frame.heatUsed or 0 do frame.heatTextures[i]:Hide() end
    frame.heatUsed=0
end

local function Cache(frame)
    local step=cellPixels/(frame.mapZoom or 1)
    local visit=frame.instanceMap and frame.span or nil
    local state=frame.heatCache
    if not state or state.map~=frame.mapID or state.visit~=visit or state.instanceRoute~=frame.instanceRoute
        or state.step~=step or state.x~=frame.artX or state.y~=frame.artY or state.w~=frame.artW or state.h~=frame.artH then
        local first=visit and PCS.JourneyFirstRouteBlock(frame.data.route,visit[1]) or 1
        state={map=frame.mapID,visit=visit,instanceRoute=frame.instanceRoute,step=step,
            x=frame.artX,y=frame.artY,w=frame.artW,h=frame.artH,
            stride=math.ceil((frame.artX+frame.artW)/step)+4,
            first=first,completed=first-1,blocks={},grid={},maximum=0}
        frame.heatCache=state
    end
    return state
end

local function Add(grid,key,value)
    if value>0 then grid[key]=(grid[key] or 0)+value end
end

local function Deposit(state,grid,x,y,seconds)
    local gx,gy=x/state.step-0.5,-y/state.step-0.5
    local ix,iy=math.floor(gx),math.floor(gy)
    local fx,fy=gx-ix,gy-iy
    local key=(iy+2)*state.stride+ix+2
    Add(grid,key,seconds*(1-fx)*(1-fy))
    Add(grid,key+1,seconds*fx*(1-fy))
    Add(grid,key+state.stride,seconds*(1-fx)*fy)
    Add(grid,key+state.stride+1,seconds*fx*fy)
end

-- Each leg contributes its recorded duration, spread along its recorded
-- position samples. An isolated fix contributes a single observation.
local function Raster(state,legs,at)
    local grid={}
    for i=1,#legs,6 do
        local start,stop,x0,y0,x1,y1=unpack(legs,i,i+5)
        if start>at then break end
        if stop==start then
            Deposit(state,grid,x0,y0,1)
        elseif at>start then
            local duration=math.min(at,stop)-start
            local fraction=duration/(stop-start)
            local dx,dy=(x1-x0)*fraction,(y1-y0)*fraction
            local count=math.min(128,math.max(1,math.ceil(math.max(math.abs(dx),math.abs(dy))/state.step*2)))
            for j=1,count do
                local f=(j-.5)/count
                Deposit(state,grid,x0+dx*f,y0+dy*f,duration/count)
            end
        end
    end
    return grid
end

local function Block(frame,state,index)
    local block=state.blocks[index]
    if block then return block end
    local entry=frame.data.route[index]
    if not entry then return end
    local legs={}
    PCS.VisitJourneyRouteBlock(entry,function(p)
        local x,y=frame.projectPin(frame,p)
        local previous=state.previous
        if x then
            local start,x0,y0=p[1],x,y
            if previous and previous.x and p[5] and p[1]>previous.at then
                start,x0,y0=previous.at,previous.x,previous.y
            end
            local n=#legs
            legs[n+1],legs[n+2],legs[n+3],legs[n+4],legs[n+5],legs[n+6]=start,p[1],x0,y0,x,y
        end
        state.previous={at=p[1],x=x,y=y}
    end)
    block={legs=legs,delta=Raster(state,legs,entry[2])}
    state.blocks[index]=block
    return block
end

local function Completed(route,first,at)
    local lo,hi=first-1,#route
    if lo>hi then return lo end
    while lo<hi do
        local mid=math.floor((lo+hi+1)/2)
        if route[mid][2]<=at then lo=mid else hi=mid-1 end
    end
    return lo
end

local function Apply(state,delta,direction)
    local grid=state.grid
    for key,value in pairs(delta) do
        local old=grid[key] or 0
        local new=old+direction*value
        grid[key]=new>1e-7 and new or nil
        if direction>0 then state.maximum=math.max(state.maximum,new)
        elseif old>=state.maximum then state.maximumDirty=true end
    end
end

local function Color(value)
    local position=math.max(0,math.min(1,value))*(#ramp-1)
    local i=math.min(#ramp-1,math.floor(position)+1)
    local a,b,f=ramp[i],ramp[i+1],position-i+1
    return a[1]+(b[1]-a[1])*f,a[2]+(b[2]-a[2])*f,a[3]+(b[3]-a[3])*f
end

local function Paint(frame,state,partial)
    local grid,step,stride=state.grid,state.step,state.stride
    local zoom=frame.mapZoom or 1
    local view=frame.mapViewport
    local left,top=-frame.mapOffsetX/zoom,-frame.mapOffsetY/zoom
    local x0=math.max(0,math.floor(left/step))
    local x1=math.min(stride-1,math.ceil((left+view:GetWidth()/zoom)/step)+4)
    local y0=math.max(0,math.floor(top/step))
    local y1=math.ceil((top+view:GetHeight()/zoom)/step)+4
    local peak=state.maximum
    for key,value in pairs(partial) do peak=math.max(peak,value+(grid[key] or 0)) end
    local scale=math.log(1+math.max(30,peak))
    local cells={}
    for y=y0,y1 do
        for x=x0,x1 do
            local key=y*stride+x
            local value=(grid[key] or 0)+(partial[key] or 0)
            if value>1e-7 then cells[#cells+1]={x,y,value,key} end
        end
    end
    -- Draw warmer spots last, so overlapping feathered edges stay legible.
    table.sort(cells,function(a,b) return a[3]==b[3] and a[4]<b[4] or a[3]<b[3] end)
    frame.heatTextures=frame.heatTextures or {}
    for i,cell in ipairs(cells) do
        local tile=frame.heatTextures[i]
        if not tile then
            tile=frame.map:CreateTexture(nil,"OVERLAY",nil,0)
            tile:SetTexture(art,nil,nil,"LINEAR")
            frame.heatTextures[i]=tile
        end
        local strength=math.max(.07,math.log(1+cell[3])/scale)
        if tile.heatKey~=cell[4] or tile.heatStep~=step then
            tile.heatKey,tile.heatStep=cell[4],step
            tile:ClearAllPoints()
            tile:SetPoint("CENTER",frame.map,"TOPLEFT",(cell[1]-1.5)*step,-(cell[2]-1.5)*step)
            tile:SetSize(step*2.6,step*2.6)
        end
        if tile.heatStrength~=strength then
            tile.heatStrength=strength
            local r,g,b=Color(strength)
            tile:SetVertexColor(r,g,b,.68+.27*strength)
        end
        if not tile:IsShown() then tile:Show() end
    end
    for i=#cells+1,frame.heatUsed or 0 do frame.heatTextures[i]:Hide() end
    frame.heatUsed=#cells
end

function PCS.UpdateJourneyHeatmap(frame)
    if not frame.hasArt or frame.instanceAtlas or #frame.data.route==0 then
        PCS.HideJourneyHeatmap(frame)
        if frame.heatLegend then PCS.PutUI(frame.heatLegend,PCS.journeyHeatLegend) end
        return
    end
    -- The canvas scales existing heat spots during a wheel gesture. Rebin at
    -- the settled scale instead of scanning a fine grid across a wider view.
    if frame.wheelZoom and frame.heatCache and frame.heatCache.map==frame.mapID then return end
    local route,at=frame.data.route,frame.at
    local state=Cache(frame)
    local target=Completed(route,state.first,at)
    local offsetX,offsetY=frame.mapOffsetX,frame.mapOffsetY
    if state.at==at and state.completed==target and state.offsetX==offsetX and state.offsetY==offsetY and not frame.trailDirty then return end
    -- A large backwards scrub discards the aggregate before rebuilding, so
    -- it never exposes heat from future positions. Short rewinds reverse
    -- only the completed blocks that crossed the playhead.
    if state.completed-target>8 then
        state.grid,state.completed,state.maximum,state.maximumDirty={},state.first-1,0,nil
    end
    while state.completed>target do
        Apply(state,state.blocks[state.completed].delta,-1)
        state.completed=state.completed-1
    end
    local batch=state.step<.4 and 2 or state.step<1.5 and 4 or 8
    for _=1,batch do
        if state.completed>=target then break end
        local index=state.completed+1
        local block=Block(frame,state,index)
        Apply(state,block.delta,1)
        state.completed=index
    end
    if state.maximumDirty then
        state.maximum=0
        for _,value in pairs(state.grid) do state.maximum=math.max(state.maximum,value) end
        state.maximumDirty=nil
    end
    local partial={}
    if state.completed==target then
        local entry=route[target+1]
        local prior=route[target]
        if entry and (entry[1]<=at or prior and entry[4][4] and prior[2]<at) then
            partial=Raster(state,Block(frame,state,target+1).legs,at)
        end
    end
    state.at,state.offsetX,state.offsetY=at,offsetX,offsetY
    Paint(frame,state,partial)
    if frame.heatLegend then
        PCS.PutUI(frame.heatLegend,state.completed<target and "Building heatmap…" or PCS.journeyHeatLegend)
    end
    frame.trailDirty=false
end
