local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("LevelTracker") or _AMX
local function Clamp(v,a,b) return math.max(a,math.min(b,v)) end
local function Cursor(frame)
    local scale=PCS.Read(frame.GetEffectiveScale,frame)
    if not PCS.Number(scale) or scale<=0 or type(GetCursorPosition)~="function" then return end
    local ok,x,y=pcall(GetCursorPosition)
    if ok and PCS.Number(x) and PCS.Number(y) then return x/scale,y/scale end
end

function PCS.JourneyTimelineCursor(rail)
    local x=Cursor(rail)
    local left=PCS.Read(rail.GetLeft,rail)
    if x and PCS.Number(left) then return Clamp((x-left)/rail:GetWidth(),0,1) end
end

local function MapCursor(viewport)
    local x,y=Cursor(viewport)
    local left,top=PCS.Read(viewport.GetLeft,viewport),PCS.Read(viewport.GetTop,viewport)
    if x and PCS.Number(left) and PCS.Number(top) then return x-left,top-y end
end

local function PanAxis(offset,start,length,viewSize,zoom)
    if length*zoom<=viewSize then return (viewSize-length*zoom)/2-start*zoom end
    return Clamp(offset,viewSize-(start+length)*zoom,-start*zoom)
end

function PCS.ApplyJourneyReplayMapView(frame,deferOverlays)
    local canvas,viewport=frame.map,frame.mapViewport
    local view=frame.hasArt and frame.mapViews[frame.mapID]
    if frame.wheelZoom and frame.wheelZoom.view~=view then frame.wheelZoom=nil end
    local zoom,x,y=1,0,0
    if view then
        zoom=view.zoom
        local followX,followY=frame.routeX or frame.estimateX,frame.routeY or frame.estimateY
        if PCS.db.journeyReplayFollow and followX and not frame.mapPan then
            view.x=viewport:GetWidth()/2-followX*zoom
            view.y=viewport:GetHeight()/2+followY*zoom
        end
        view.x=PanAxis(view.x,frame.artX,frame.artW,viewport:GetWidth(),zoom)
        view.y=PanAxis(view.y,frame.artY,frame.artH,viewport:GetHeight(),zoom)
        x,y=view.x,view.y
    end
    if frame.mapZoom~=zoom then
        frame.mapZoom=zoom
        canvas:SetScale(zoom)
        frame.pin:SetSize(13/zoom,13/zoom)
        frame.routeDot:SetSize(9/zoom,9/zoom)
        if frame.encounterPin then frame.encounterPin:SetSize(19/zoom,19/zoom) end
        if frame.roomDot then frame.roomDot:SetSize(15/zoom,15/zoom) end
        PCS.PutUI(frame.zoomHint,string.format("%.0f%%  |  Wheel / Drag",zoom*100))
    end
    local moved=frame.mapOffsetX~=x or frame.mapOffsetY~=y or frame.mapAnchorZoom~=zoom
    if moved then
        frame.mapOffsetX,frame.mapOffsetY,frame.mapAnchorZoom=x,y,zoom
        canvas:ClearAllPoints()
        -- Anchor offsets use the scaled canvas's own coordinate space.
        canvas:SetPoint("TOPLEFT",viewport,"TOPLEFT",x/zoom,-y/zoom)
    end
    if moved or frame.detailDirty then
        frame.detailDirty=nil
        PCS.UpdateJourneyMapDetail(frame)
        frame.pinDirty=true
        frame.trailDirty=true
    end
    if not deferOverlays then
        PCS.UpdateJourneyPins(frame)
        PCS.UpdateJourneyTrail(frame)
    end
end

function PCS.SetJourneyReplayFollow(frame,enabled)
    PCS.db.journeyReplayFollow=enabled
    PCS.PutUI(frame.follow.label,enabled and "Follow Player: On" or "Follow Player: Off")
    PCS.HighlightTrackerButton(frame.follow,enabled==true)
    if enabled then
        frame.mapPan=nil
        frame.mapViewport:SetScript("OnUpdate",nil)
    end
    PCS.ApplyJourneyReplayMapView(frame)
end

function PCS.RefreshJourneyViewButtons(frame)
    local db=PCS.db
    PCS.PutUI(frame.heatButton.label,db.journeyHeatmap and "Heatmap: On" or "Heatmap: Off")
    PCS.PutUI(frame.hideMap.label,db.journeyHideMap and "Show Map" or "Hide Map")
    PCS.HighlightTrackerButton(frame.heatButton,db.journeyHeatmap==true)
    PCS.HighlightTrackerButton(frame.hideMap,db.journeyHideMap==true)
    frame.heatLegend:SetShown(db.journeyHeatmap)
end

function PCS.SetJourneyMapHidden(frame,hidden)
    PCS.db.journeyHideMap=hidden
    if hidden then frame.mapBackground:SetColorTexture(0,0,0,1)
    else frame.mapBackground:SetColorTexture(.022,.026,.034,1) end
    for _,tile in ipairs(frame.tiles) do tile:SetShown(not hidden and tile.mapLoaded==true) end
    if frame.routeBackdrop then frame.routeBackdrop:SetShown(not hidden and frame.instanceRoute~=nil) end
    frame.roomTint:SetShown(not hidden and frame.roomTint.mapRoomVisible==true)
    PCS.RefreshJourneyViewButtons(frame)
    frame.detailDirty=true
    PCS.ApplyJourneyReplayMapView(frame)
end

function PCS.SetJourneyHeatmap(frame,enabled)
    PCS.db.journeyHeatmap=enabled
    PCS.RefreshJourneyViewButtons(frame)
    frame.trailDirty=true
    PCS.UpdateJourneyTrail(frame)
end

function PCS.FitJourneyReplayMap(frame)
    if frame.mapID then frame.mapViews[frame.mapID]=nil end
    frame.mapPan,frame.wheelZoom=nil,nil
    frame.mapViewport:SetScript("OnUpdate",nil)
    PCS.ApplyJourneyReplayMapView(frame)
end

local function View(frame)
    local id=frame.mapID
    if not frame.hasArt or not id then return end
    local view=frame.mapViews[id]
    if not view then view={zoom=1,x=0,y=0};frame.mapViews[id]=view end
    return view
end

function PCS.AdvanceJourneyMapZoom(frame,dt)
    local wheel=frame.wheelZoom
    if not wheel then return end
    local view=frame.hasArt and frame.mapViews[frame.mapID]
    if view~=wheel.view then frame.wheelZoom=nil;return end
    wheel.elapsed=wheel.elapsed+dt
    wheel.overlayClock=wheel.overlayClock+dt
    local progress=math.min(1,wheel.elapsed/.16)
    local zoom=wheel.target
    if progress<1 then
        zoom=wheel.start*(wheel.target/wheel.start)^(1-(1-progress)^3)
    else
        frame.wheelZoom=nil
        if zoom==1 then PCS.FitJourneyReplayMap(frame);return true end
    end
    view.zoom=zoom
    view.x,view.y=wheel.x-wheel.mapX*zoom,wheel.y-wheel.mapY*zoom
    local defer=progress<1 and wheel.overlayClock<1/30
    if not defer then wheel.overlayClock=0 end
    PCS.ApplyJourneyReplayMapView(frame,defer)
    return true
end

local function SetupMap(frame)
    local viewport=frame.mapViewport
    frame.mapViews={}
    viewport:SetClipsChildren(true)
    viewport:EnableMouse(true);viewport:EnableMouseWheel(true)
    viewport:RegisterForDrag("LeftButton")
    viewport:SetScript("OnMouseWheel",function(_,delta)
        if not PCS.Number(delta) or delta==0 then return end
        local view=View(frame)
        if not view then return end
        local wheel=frame.wheelZoom
        local previous=wheel and wheel.view==view and wheel.target or view.zoom
        local target=Clamp(previous*1.25^Clamp(delta,-8,8),1,PCS.JourneyMapMaxZoom(frame.mapID))
        if target==previous then return end
        local x,y=MapCursor(viewport)
        x,y=x or viewport:GetWidth()/2,y or viewport:GetHeight()/2
        frame.wheelZoom={view=view,start=view.zoom,target=target,elapsed=0,overlayClock=0,x=x,y=y,
            mapX=(x-view.x)/view.zoom,mapY=(y-view.y)/view.zoom}
        frame.mapPan=nil
        viewport:SetScript("OnUpdate",nil)
    end)
    local function Pan()
        local drag=frame.mapPan
        if not drag or drag.id~=frame.mapID then frame.mapPan=nil;viewport:SetScript("OnUpdate",nil);return end
        local x,y=MapCursor(viewport)
        if not x then return end
        drag.view.x,drag.view.y=drag.x+x-drag.cursorX,drag.y+y-drag.cursorY
        PCS.ApplyJourneyReplayMapView(frame)
    end
    viewport:SetScript("OnDragStart",function()
        local view=View(frame)
        frame.wheelZoom=nil
        if not view or view.zoom<=1 then return end
        local x,y=MapCursor(viewport)
        if x then
            if PCS.db.journeyReplayFollow then PCS.SetJourneyReplayFollow(frame,false) end
            frame.mapPan={id=frame.mapID,view=view,x=view.x,y=view.y,cursorX=x,cursorY=y}
            viewport:SetScript("OnUpdate",Pan)
        end
    end)
    viewport:SetScript("OnDragStop",function() Pan();frame.mapPan=nil;viewport:SetScript("OnUpdate",nil) end)
end

local function TopLeft(frame)
    local rootScale,scale=PCS.Read(UIParent.GetEffectiveScale,UIParent),PCS.Read(frame.GetEffectiveScale,frame)
    local left,top=PCS.Read(frame.GetLeft,frame),PCS.Read(frame.GetTop,frame)
    if not (PCS.Number(rootScale) and rootScale>0 and PCS.Number(scale) and scale>0 and
        PCS.Number(left) and PCS.Number(top)) then return end
    local rootLeft,rootTop=PCS.Read(UIParent.GetLeft,UIParent),PCS.Read(UIParent.GetTop,UIParent)
    return left*scale/rootScale-(PCS.Number(rootLeft) and rootLeft or 0),
        (PCS.Number(rootTop) and rootTop or UIParent:GetHeight())-top*scale/rootScale
end

local function WindowScale(frame,wanted,x,y)
    local w,h=frame:GetWidth(),frame:GetHeight()
    local rw,rh=UIParent:GetWidth(),UIParent:GetHeight()
    local max=math.min(2,math.max(.05,(rw-12)/w),math.max(.05,(rh-12)/h))
    local scale=Clamp(wanted,math.min(.5,max),max)
    frame:SetScale(scale)
    frame:ClearAllPoints()
    if PCS.Number(x) and PCS.Number(y) then
        x,y=Clamp(x,0,math.max(0,rw-scale*w)),Clamp(y,0,math.max(0,rh-scale*h))
        frame:SetPoint("TOPLEFT",UIParent,"TOPLEFT",x/scale,-y/scale)
        PCS.db.journeyReplayPosition={x=x,y=y}
    else frame:SetPoint("CENTER",UIParent,"CENTER",0,0) end
    frame.replayScale=scale
    PCS.db.journeyReplayScale=scale
end

function PCS.SaveJourneyReplayPosition(frame)
    if frame.isFullscreen then return end
    local x,y=TopLeft(frame)
    if x then WindowScale(frame,frame.replayScale,x,y) end
end

function PCS.SetJourneyReplayFullscreen(frame,enabled)
    if not frame then return end
    local fs=enabled==true
    frame.isFullscreen=fs
    if PCS.db then PCS.db.journeyReplayFullscreen=fs end
    if not frame.fullscreenBackdrop then
        local bd=CreateFrame("Frame",nil,UIParent)
        bd:SetFrameStrata("FULLSCREEN_DIALOG")
        if bd.SetFrameLevel then
            local lvl=(frame.GetFrameLevel and frame:GetFrameLevel()) or 10
            bd:SetFrameLevel(math.max(1,lvl-2))
        end
        bd:SetAllPoints(UIParent)
        local bg=bd:CreateTexture(nil,"BACKGROUND")
        bg:SetColorTexture(.024,.027,.039,.96)
        bg:SetAllPoints(bd)
        bd:Hide()
        frame.fullscreenBackdrop=bd
    end
    if fs then
        local w,h=frame:GetWidth(),frame:GetHeight()
        local rw,rh=UIParent:GetWidth(),UIParent:GetHeight()
        local fsScale=(PCS.Number(w) and w>0 and PCS.Number(h) and h>0 and PCS.Number(rw) and rw>0 and PCS.Number(rh) and rh>0)
            and Clamp(math.min(rw/w,rh/h),.25,4) or 1
        frame:SetScale(fsScale)
        frame:ClearAllPoints()
        frame:SetPoint("CENTER",UIParent,"CENTER",0,0)
        frame.replayScale=fsScale
        if frame.resizeGrip then frame.resizeGrip:Hide() end
        if frame.fullscreenBackdrop.SetFrameLevel then
            local lvl=(frame.GetFrameLevel and frame:GetFrameLevel()) or 10
            frame.fullscreenBackdrop:SetFrameLevel(math.max(1,lvl-2))
        end
        frame.fullscreenBackdrop:SetShown(frame:IsShown()==true)
    else
        frame.fullscreenBackdrop:Hide()
        if frame.resizeGrip then frame.resizeGrip:Show() end
        local pos=PCS.db and PCS.Public(PCS.db.journeyReplayPosition) and type(PCS.db.journeyReplayPosition)=="table" and PCS.db.journeyReplayPosition or {}
        local scale=PCS.db and PCS.Number(PCS.db.journeyReplayScale) and PCS.db.journeyReplayScale or 1
        WindowScale(frame,scale,pos.x,pos.y)
    end
    if frame.syncFullscreenButton then frame.syncFullscreenButton() end
end

local function SetupResize(frame)
    local grip=PCS.UI.ResizeGrip(frame,15,2)
    frame.resizeGrip=grip
    grip:RegisterForDrag("LeftButton")
    local function Resize()
        local drag=frame.replayResize
        if not drag then return end
        local x,y=Cursor(UIParent)
        if not x then return end
        local w,h=frame:GetWidth(),frame:GetHeight()
        local delta=((x-drag.cursorX)*w+(drag.cursorY-y)*h)/(w*w+h*h)
        local scale=Clamp(drag.scale+delta,math.min(.5,drag.limit),drag.limit)
        if math.abs(scale-frame.replayScale)>.001 then WindowScale(frame,scale,drag.x,drag.y) end
    end
    grip:SetScript("OnDragStart",function()
        if frame.isFullscreen then return end
        local cursorX,cursorY=Cursor(UIParent)
        local x,y=TopLeft(frame)
        if not cursorX or not x then return end
        local scale=frame.replayScale
        local w,h=frame:GetWidth(),frame:GetHeight()
        local limit=math.max(scale,math.min(2,(UIParent:GetWidth()-x)/w,(UIParent:GetHeight()-y)/h))
        frame.replayResize={cursorX=cursorX,cursorY=cursorY,x=x,y=y,scale=scale,limit=limit}
        grip:SetScript("OnUpdate",Resize)
    end)
    grip:SetScript("OnDragStop",function()
        Resize();frame.replayResize=nil;grip:SetScript("OnUpdate",nil)
    end)
end

function PCS.InitJourneyReplayControls(frame)
    local pos=PCS.db.journeyReplayPosition
    if not PCS.Public(pos) or type(pos)~="table" then pos={} end
    local scale=PCS.db.journeyReplayScale
    WindowScale(frame,PCS.Number(scale) and scale or 1,pos.x,pos.y)
    SetupResize(frame)
    SetupMap(frame)
    if PCS.db.journeyReplayFullscreen then
        PCS.SetJourneyReplayFullscreen(frame,true)
    elseif frame.syncFullscreenButton then
        frame.syncFullscreenButton()
    end
end
