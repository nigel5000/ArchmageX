local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("LevelTracker") or _AMX
local grid=20
local maxIcons=200
local art="Interface\\AddOns\\ArchmageX\\Modules\\LevelTracker\\"

-- A portrait replaces the large kill marker but should still communicate
-- that this was a kill. Use the original sword cell as a small, bottom-
-- centered badge in the next draw sublayer. Reuse one badge per pooled icon.
local function SetKillBadge(icon,active,sublevel)
    icon.killBadgeActive=not not active
    if not active then
        if icon.killBadge then icon.killBadge:Hide() end
        return
    end
    if not icon.killBadge then
        local parent=PCS.Read(icon.GetParent,icon)
        if not parent then return end
        local badge=parent:CreateTexture(nil,"OVERLAY",nil,(sublevel or 4)+1)
        badge:SetTexture(art.."XPMarkerIcons.tga")
        badge:SetTexCoord(0,1/8,0,1)
        badge:SetVertexColor(unpack(PCS.levelMilestoneTypes[PCS.levelFirstMinor].color))
        badge:Hide()
        icon.killBadge=badge
    end
end

function PCS.SyncJourneyEventBadge(icon,size,alpha)
    local badge=icon.killBadge
    if not badge or not icon.killBadgeActive then return end
    if icon.killBadgeSize~=size then
        icon.killBadgeSize=size
        badge:SetSize(size*.40,size*.40)
        badge:ClearAllPoints()
        badge:SetPoint("BOTTOM",icon,"BOTTOM",0,size*.025)
    end
    alpha=alpha or 1
    if icon.killBadgeAlpha~=alpha then badge:SetAlpha(alpha);icon.killBadgeAlpha=alpha end
    if not badge:IsShown() then badge:Show() end
end

function PCS.HideJourneyEventIcon(icon)
    icon:Hide()
    if icon.killBadge then icon.killBadge:Hide() end
end

function PCS.SetJourneyEventIcon(icon,kind,name,portrait,sublevel)
    local def=PCS.levelMilestoneTypes[kind]
    if def.key=="killXP" or def.key=="killNoXP" or def.key=="rare" or def.key=="dungeon" or def.key=="raid" or def.key=="worldBoss" then
        if PCS.SetKillPortraitTexture(icon,portrait) then
            SetKillBadge(icon,true,sublevel)
            return
        end
    end
    SetKillBadge(icon,false)
    if PCS.SetLevelMilestoneTexture(icon,kind,name) then return end
    local cell=def.newIcon or def.xpIcon or (def.xp and kind-PCS.levelFirstMinor or kind-1)
    local texture=def.newIcon and "LevelEndgameIcons.tga" or (def.xp or def.xpIcon) and "XPMarkerIcons.tga" or "LevelMilestoneIcons.tga"
    icon:SetTexture(art..texture)
    icon:SetTexCoord(cell/8,(cell+1)/8,0,1)
    icon:SetVertexColor(unpack(def.color))
end

function PCS.InvalidateJourneyPins(frame)
    frame.pinEvents,frame.pinCache=nil,nil
    frame.pinDirty=true
end

local function Index(frame)
    if frame.pinEvents then return frame.pinEvents end
    local enabled=PCS.db.journeyLeavePins
    local list={}
    for _,event in ipairs(frame.data.events) do
        local span=event[7]
        if span and not span.estimated and enabled[PCS.levelMilestoneTypes[event[2]].key] then
            list[#list+1]=event
        end
    end
    frame.pinEvents=list
    return list
end

local function Cell(value) return math.max(0,math.min(grid-1,math.floor(value*grid))) end

local function Resolve(frame,event)
    local pair=event.pinPair
    if not pair then
        local point,after=PCS.JourneyRouteAround(frame.data.route,event[1])
        pair={point,after}
        event.pinPair=pair
    end
    return PCS.JourneyPositionOnMap(frame,event[7],event[1],pair[1],pair[2])
end

local function Paint(frame,cache)
    local pool=frame.mapPinPool
    local n=0
    if cache and frame.hasArt then
        local zoom,ox,oy=frame.mapZoom,frame.mapOffsetX,frame.mapOffsetY
        local vw,vh=frame.mapViewport:GetWidth(),frame.mapViewport:GetHeight()
        local ax,ay,aw,ah=frame.artX,frame.artY,frame.artW,frame.artH
        local i0,i1=Cell(((-ox-8)/zoom-ax)/aw),Cell(((vw-ox+8)/zoom-ax)/aw)
        local j0,j1=Cell(((-oy-8)/zoom-ay)/ah),Cell(((vh-oy+8)/zoom-ay)/ah)
        local occupied={}
        for j=j0,j1 do for i=i0,i1 do
            local bin=cache.bins[j*grid+i]
            if bin then
                local lo,hi=0,#bin
                while lo<hi do
                    local mid=math.floor((lo+hi+1)/2)
                    if bin[mid][1]<=frame.at then lo=mid else hi=mid-1 end
                end
                -- Pins within a few pixels share space. Zooming separates them.
                for k=lo,math.max(1,lo-99),-1 do
                    if n>=maxIcons then break end
                    local item=bin[k]
                    local x,y=item[2],item[3]
                    local sx,sy=x*zoom+ox,-y*zoom+oy
                    if sx>=-8 and sx<=vw+8 and sy>=-8 and sy<=vh+8 then
                        local key=(math.floor(sx/9)*4096+math.floor(sy/9))*(#PCS.levelMilestoneTypes+1)+item[4]
                        if not occupied[key] then
                            occupied[key]=true
                            n=n+1
                            local icon=pool[n]
                            if not icon then icon=frame.map:CreateTexture(nil,"OVERLAY",nil,2);pool[n]=icon end
                            if icon.kind~=item[4] or icon.eventName~=item[5] or icon.portrait~=item[6] then
                                PCS.SetJourneyEventIcon(icon,item[4],item[5],item[6],2);icon.kind,icon.eventName,icon.portrait=item[4],item[5],item[6]
                            end
                            if icon.pinZoom~=zoom then icon:SetSize(13/zoom,13/zoom);icon.pinZoom=zoom end
                            if icon.pinX~=x or icon.pinY~=y then
                                icon.pinX,icon.pinY=x,y
                                icon:ClearAllPoints()
                                icon:SetPoint("CENTER",frame.map,"TOPLEFT",x,y)
                            end
                            if not icon:IsShown() then icon:Show() end
                            PCS.SyncJourneyEventBadge(icon,13/zoom,1)
                        end
                    end
                end
            end
        end end
    end
    for i=n+1,frame.mapPinUsed or 0 do PCS.HideJourneyEventIcon(pool[i]) end
    frame.mapPinUsed=n
end

function PCS.UpdateJourneyPins(frame)
    if not frame.data then return end
    local cache
    local list=Index(frame)
    if frame.hasArt and not frame.instanceAtlas and #list>0 then
        local visit=frame.instanceMap and frame.span or nil
        cache=frame.pinCache
        if not cache or cache.map~=frame.mapID or cache.visit~=visit or cache.instanceRoute~=frame.instanceRoute then
            cache={map=frame.mapID,visit=visit,instanceRoute=frame.instanceRoute,bins={},next=1}
            frame.pinCache=cache
            frame.pinDirty=true
        end
        for i=cache.next,math.min(#list,cache.next+255) do
            local event=list[i]
            if event[1]>frame.at then break end
            cache.next=i+1
            if not visit or event[7]==visit then
                local x,y=Resolve(frame,event)
                if x then
                    local k=Cell((x-frame.artX)/frame.artW)+grid*Cell((-y-frame.artY)/frame.artH)
                    local bin=cache.bins[k]
                    if not bin then bin={};cache.bins[k]=bin end
                    local detailIcon=event[2]==PCS.levelMilestoneKind.specSwitch or PCS.levelMilestoneTypes[event[2]].skillEvent or PCS.levelMilestoneTypes[event[2]].trainerEvent
                    bin[#bin+1]={event[1],x,y,event[2],detailIcon and event[4] or nil,event.portrait}
                    frame.pinDirty=true
                end
            end
        end
    end
    if frame.pinDirty or frame.pinAt~=frame.at or frame.pinPaintCache~=cache then
        frame.pinDirty=false
        frame.pinAt,frame.pinPaintCache=frame.at,cache
        Paint(frame,cache)
    end
end
