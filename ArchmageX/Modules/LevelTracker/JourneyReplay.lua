local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("LevelTracker") or _AMX
-- Versioned playback coverage on the same observed-time clock as the
-- milestone log. It can be exported independently of the combat stats.
local key="journeyReplayV1"
local kinds={world=true,dungeon=true,raid=true,pvp=true,other=true}
local function Table(v) return PCS.Public(v) and type(v)=="table" end
local function Seconds(v) return PCS.Number(v) and v>=0 end
local function MapID(v) return PCS.Number(v) and v>=0 and v==math.floor(v) end
local function Name(v) return PCS.Public(v) and type(v)=="string" and #v>0 and #v<=256 end
local function Kind(v) return Name(v) and kinds[v] end

function PCS.CleanJourneyReplaySpans(record)
    PCS.CleanJourneyRooms(record)
    local spans=record[key]
    if not Table(spans) then record[key]=nil;return end
    local out,last={},0
    for _,s in ipairs(spans) do
        if Table(s) and Seconds(s[1]) and Seconds(s[2]) and s[1]>=last and s[2]>s[1] and
            s[2]<=record.elapsed+.01 and MapID(s[3]) and Name(s[4]) and Kind(s[5]) then
            out[#out+1]={s[1],s[2],s[3],s[4],s[5],s[5]~="world" and MapID(s[6]) and s[6]>1 and s[6] or nil}
            last=s[2]
        end
    end
    record[key]=#out>0 and out or nil
end

function PCS.RecordJourneyReplaySpan(record,first,last)
    if not PCS.db.journeyReplayRecording or last<=first then return end
    local name,kind,map,instance=PCS.JourneyReplayLocation()
    if not Name(name) or not Kind(kind) then return end
    map=MapID(map) and map or 0
    first,last=math.floor(first*100+.5)/100,math.floor(last*100+.5)/100
    if last<=first then return end
    PCS.RecordJourneyRoom(record,first,last,instance,name,kind)
    local spans=record[key]
    if not spans then spans={};record[key]=spans end
    local prior=spans[#spans]
    if prior and prior[2]==first and prior[3]==map and prior[4]==name and prior[5]==kind and prior[6]==instance then
        prior[2]=last
    else spans[#spans+1]={first,last,map,name,kind,instance} end
end

-- Find the last interval starting at or before t. Right-open intervals
-- ensure an entry at the instant of a zone change belongs to the new zone.
local function Upper(items,t,strict)
    local lo,hi=0,#items
    while lo<hi do
        local mid=math.floor((lo+hi+1)/2)
        local at=items[mid][1]
        if at<t or not strict and at==t then lo=mid else hi=mid-1 end
    end
    return lo
end

local function SpanAt(spans,t)
    local i=Upper(spans,t)
    local span=spans[i]
    if span and (t<span[2] or i==#spans and t==span[2]) then return span end
end
PCS.JourneyReplaySpanAt=SpanAt

function PCS.BuildJourneyReplay(history,filterPopups)
    local spans,events,route,rooms,levels={},{},{},{},{}
    local progress={}
    local cap=PCS.levelTripCap
    local dotStates={ghost={},airborne={},mounted={},activity={},location={}}
    local base,missing=0,0
    local pointCount,recovered=0,0
    local historical=PCS.Public(history.journeyRecoveryEnabled) and history.journeyRecoveryEnabled==true and PCS.JourneyHistoricalWorldMaps() or nil
    local reachedMeasured=false
    local stride,minor=PCS.levelXPStride,PCS.levelFirstMinor
    local kinds=PCS.levelMilestoneKind
    local visible={}
    for kind=1,#PCS.levelMilestoneTypes do visible[kind]=true end
    if filterPopups then
        local pins=PCS.db and PCS.db.journeyLeavePins
        for kind,def in ipairs(PCS.levelMilestoneTypes) do
            visible[kind]=PCS.JourneyEventAnimated(kind)
                or PCS.JourneyEventOnTimeline(kind)
                or (type(pins)=="table" and pins[def.key]==true)
        end
    end
    local archivedKills=visible[kinds.killNoXP] and PCS.JourneyArchivedNPCKills and PCS.JourneyArchivedNPCKills() or nil
    for level=1,cap do
        local record=history.levels[level]
        if record and Seconds(record.elapsed) then
            levels[level]=base
            local function AddProgress(at,rank,fraction)
                progress[#progress+1]={base+math.min(at,record.elapsed),math.min(1,(rank-1+fraction)/(cap-1))}
            end
            AddProgress(0,level,0)
            local trip=level==history.activeLevel and history.levelProgress or record.levelProgress
            if level<cap and Table(trip) and trip.level==level and Seconds(trip.maximum) and trip.maximum>0 then
                for _,point in ipairs(trip.points or {}) do
                    AddProgress(point[1],level,point[2]/trip.maximum)
                end
            end
            pointCount=pointCount+PCS.AppendJourneyRouteBlocks(route,record,base)
            PCS.AppendJourneyRooms(rooms,record,base)
            PCS.AppendJourneyDotStates(dotStates,record,base)
            local old=PCS.JourneyRecoveredSpans(record)
            local anchors=not reachedMeasured and historical and PCS.JourneyRecoveryAnchors(historical,record,old)
            local localSpans,entries={},{}
            for _,span in ipairs(old) do localSpans[#localSpans+1]=span end
            for _,span in ipairs(record[key] or {}) do localSpans[#localSpans+1]=span end
            local function MakeSpan(s)
                return {base+s[1],base+math.min(record.elapsed,s[2]),s[3],s[4],s[5],level,nil,s[6],estimated=s.estimated}
            end
            for _,s in ipairs(localSpans) do
                local span=MakeSpan(s)
                if span.estimated then recovered=recovered+span[2]-span[1] end
                local prior=spans[#spans]
                local scope=not span.estimated and PCS.JourneyRoomScope(span[8],span[4],span[5])
                if scope then
                    span.landmarkVisit=prior and prior.landmarkVisit and prior.landmarkVisit.scope==scope and
                        math.abs(prior[2]-span[1])<.02 and prior.landmarkVisit or {start=span[1],scope=scope,bosses={}}
                end
                if s[5]~="world" and prior and math.abs(prior[2]-span[1])<.02 then
                    if prior[5]=="world" then span[7]=prior[3]
                    elseif prior[4]==span[4] and prior[5]==span[5] then span[7]=prior[7] end
                end
                spans[#spans+1]=span
                entries[s]=span
            end
            local function Add(at,kind,name,amount,portrait,killKey,recoveryNPC)
                local span=entries[SpanAt(localSpans,math.floor(at*100+.5)/100)]
                if not span and anchors then
                    local estimate=kind==1 and PCS.JourneyRecoveredDeath(historical,name,at,record)
                    if not estimate then estimate=PCS.JourneyEstimateNearbyEvent(anchors,old,record,at) end
                    if estimate then span=MakeSpan(estimate) end
                end
                if not span then missing=missing+1 end
                events[#events+1]={base+math.min(at,record.elapsed),kind,level,name,amount,#events+1,span,portrait=portrait,localAt=at,killKey=killKey,recoveryNPC=recoveryNPC}
            end
            PCS.VisitLevelRecordedMilestones(record,visible,function(at,_,kind,name,portrait) Add(at,kind,name,nil,portrait) end)
            if Seconds(record.levelUpAt) and level<cap then
                if visible[2] then Add(record.levelUpAt,2) end
                levels[level+1]=base+math.min(record.levelUpAt,record.elapsed)
                AddProgress(record.levelUpAt,level+1,0)
            end
            local awards=record.levelXPAwards
            if awards then
                for i=1,#awards-stride+1,stride do
                    local xpKind=minor+awards[i+2]-1
                    if visible[xpKind] then
                        local kill=awards[i+2]==1 and record.levelXPKills and record.levelXPKills[i]
                        local killKey=awards[i+2]==1 and PCS.JourneyKillAwardKey(level,awards[i],awards[i+1],awards[i+3],awards[i+4])
                        Add(awards[i],xpKind,kill and kill.name or nil,awards[i+3],kill and kill.display or nil,killKey)
                    end
                    AddProgress(awards[i],level,awards[i+1])
                end
            end
            local levelArchived=archivedKills and archivedKills[level]
            if levelArchived and #levelArchived>0 then
                local bossMs,recordedNoXP,xpKills,prevXPTail={},{},{},{}
                local lev=record.levelEvents
                if Table(lev) then
                    for _,bk in ipairs({kinds.rare,kinds.dungeon,kinds.raid,kinds.worldBoss}) do
                        local log=lev[bk]
                        if Table(log) then
                            for i=1,#log-2,3 do bossMs[#bossMs+1]={at=log[i],name=log[i+2]} end
                        end
                    end
                    local noXPLog=lev[kinds.killNoXP]
                    if Table(noXPLog) then
                        for i=1,#noXPLog-2,3 do recordedNoXP[#recordedNoXP+1]={at=noXPLog[i],name=noXPLog[i+2],used=false} end
                    end
                end
                if awards then
                    for i=1,#awards-stride+1,stride do
                        if awards[i+2]==1 then
                            local kill=record.levelXPKills and record.levelXPKills[i]
                            xpKills[#xpKills+1]={at=awards[i],name=kill and kill.name or nil,used=false}
                        end
                    end
                end
                local prevRec=level>1 and history.levels[level-1]
                if prevRec and Seconds(prevRec.elapsed) and Table(prevRec.levelXPAwards) then
                    local paw=prevRec.levelXPAwards
                    local pkl=prevRec.levelXPKills
                    for i=1,#paw-stride+1,stride do
                        if paw[i+2]==1 and prevRec.elapsed-paw[i]<=3.0 then
                            local pk=pkl and pkl[i]
                            prevXPTail[#prevXPTail+1]={at=paw[i]-prevRec.elapsed,name=pk and pk.name or nil,used=false}
                        end
                    end
                end
                for _,entry in ipairs(levelArchived) do
                    if entry.at<=record.elapsed+.5 then
                        local skip=false
                        local isSpecial=entry.rank=="rare" or entry.rank=="rareelite" or entry.rank=="worldboss"
                        for _,m in ipairs(bossMs) do
                            local d=math.abs(m.at-entry.at)
                            if (m.name==entry.name and d<=2.5) or (isSpecial and d<=5.0) then skip=true;break end
                        end
                        if not skip then
                            local best,bestD
                            for idx,m in ipairs(recordedNoXP) do
                                local d=math.abs(m.at-entry.at)
                                if not m.used and m.name==entry.name and d<=2.0 and (not bestD or d<bestD) then best,bestD=idx,d end
                            end
                            if best then recordedNoXP[best].used=true;skip=true end
                        end
                        if not skip then
                            local best,bestD
                            for idx,a in ipairs(xpKills) do
                                local d=math.abs(a.at-entry.at)
                                if not a.used and a.name==entry.name and d<=2.0 and (not bestD or d<bestD) then best,bestD=idx,d end
                            end
                            if not best then
                                for idx,a in ipairs(xpKills) do
                                    local d=math.abs(a.at-entry.at)
                                    if not a.used and a.name==nil and d<=1.5 and (not bestD or d<bestD) then best,bestD=idx,d end
                                end
                            end
                            if best then xpKills[best].used=true;skip=true end
                        end
                        if not skip and entry.at<=2.0 then
                            local best,bestD
                            for idx,p in ipairs(prevXPTail) do
                                local d=math.abs(p.at-entry.at)
                                if not p.used and (p.name==entry.name or p.name==nil) and d<=2.5 and (not bestD or d<bestD) then best,bestD=idx,d end
                            end
                            if best then prevXPTail[best].used=true;skip=true end
                        end
                        if not skip then
                            Add(math.min(entry.at,record.elapsed),kinds.killNoXP,entry.name,nil,nil,nil,entry.id)
                        end
                    end
                end
            end
            if (visible[kinds.mounted] or visible[kinds.dismounted]) and Table(record.journeyMountedV1) and #record.journeyMountedV1>0 then
                local mspans=record.journeyMountedV1
                local lev=Table(record.levelEvents) and record.levelEvents or nil
                local eMounted=lev and Table(lev[kinds.mounted]) and lev[kinds.mounted] or nil
                local eDismounted=lev and Table(lev[kinds.dismounted]) and lev[kinds.dismounted] or nil
                local eLogin=lev and Table(lev[kinds.login]) and lev[kinds.login] or nil
                local zspans=Table(record[key]) and record[key] or nil
                local function HasNearby(ev,at,tol)
                    if not ev then return false end
                    for j=1,#ev,3 do
                        if Seconds(ev[j]) and math.abs(ev[j]-at)<=tol then return true end
                    end
                    return false
                end
                local function HasRecordedTimeBetween(a,b)
                    if not zspans or #zspans==0 then return true end
                    if b<=a+.1 then return false end
                    for _,z in ipairs(zspans) do
                        if Table(z) and Seconds(z[1]) and Seconds(z[2]) then
                            if math.min(z[2],b)-math.max(z[1],a)>.25 then return true end
                        end
                    end
                    return false
                end
                local prevRec=level>1 and history.levels[level-1]
                local prevM=prevRec and Table(prevRec.journeyMountedV1) and prevRec.journeyMountedV1
                local prevEndedMounted=prevM and #prevM>0 and Seconds(prevRec.elapsed) and Seconds(prevM[#prevM][2]) and prevM[#prevM][2]>=prevRec.elapsed-.5
                local nextRec=level<cap and history.levels[level+1]
                local nextM=nextRec and Table(nextRec.journeyMountedV1) and nextRec.journeyMountedV1
                local nextStartsMounted=nextM and #nextM>0 and Seconds(nextM[1][1]) and nextM[1][1]<=.5
                for i,ms in ipairs(mspans) do
                    if Table(ms) and Seconds(ms[1]) and Seconds(ms[2]) and ms[2]>ms[1] then
                        local a,b=ms[1],math.min(ms[2],record.elapsed)
                        if visible[kinds.mounted] and not (a<=.5 and (prevEndedMounted or not prevRec))
                            and not (i>1 and Table(mspans[i-1]) and Seconds(mspans[i-1][2]) and not HasRecordedTimeBetween(mspans[i-1][2],a))
                            and not HasNearby(eLogin,a,2.0) and not HasNearby(eMounted,a,2.0) then
                            Add(a,kinds.mounted,"")
                        end
                        if visible[kinds.dismounted] and not (b>=record.elapsed-.5 and (nextStartsMounted or level==history.activeLevel))
                            and not (i<#mspans and Table(mspans[i+1]) and Seconds(mspans[i+1][1]) and not HasRecordedTimeBetween(b,mspans[i+1][1]))
                            and not HasNearby(eDismounted,b,2.0) then
                            Add(b,kinds.dismounted,"")
                        end
                    end
                end
            end
            if record[key] or record.journeyRouteV1 then reachedMeasured=true end
            base=base+record.elapsed
        end
    end
    table.sort(progress,function(a,b) return a[1]==b[1] and a[2]<b[2] or a[1]<b[1] end)
    local written,value=0,-1
    for _,point in ipairs(progress) do
        if point[2]>value then
            written=written+1
            progress[written],value=point,point[2]
        end
    end
    for i=#progress,written+1,-1 do progress[i]=nil end
    table.sort(events,function(a,b) return a[1]==b[1] and a[6]<b[6] or a[1]<b[1] end)
    for _,event in ipairs(events) do PCS.AddJourneyLandmark(event) end
    local first=math.min(spans[1] and spans[1][1] or math.huge,route[1] and route[1][1] or math.huge,
        events[1] and events[1][1] or math.huge)
    local last=math.max(spans[#spans] and spans[#spans][2] or 0,route[#route] and route[#route][2] or 0,
        events[#events] and events[#events][1] or 0)
    return {spans=spans,events=events,rooms=rooms,levels=levels,progress=progress,missing=missing,recovered=recovered,route=route,pointCount=pointCount,
        colors=PCS.BuildJourneyColorTimeline(dotStates,last),first=first<math.huge and first or 0,last=last}
end

local window
local worldMap=947 -- Azeroth, as displayed by the Forever client
local sizes={width=1120,height=630,mapW=1092,mapH=456,railW=1072}
local speeds={1,2,5,10,30,60,120,300,600,1200}
local defaultSpeed=120
local speedIndices={}
for i,speed in ipairs(speeds) do speedIndices[speed]=i end
local popTime=.85
local function Speed()
    local value=PCS.db.journeyReplaySpeed
    local index=PCS.Number(value) and speedIndices[value] or speedIndices[defaultSpeed]
    return speeds[index],index
end
local function RefreshSpeedControls(frame)
    local rate,index=Speed()
    PCS.PutUI(frame.speed.label,rate.."x")
    frame.speedDown:SetEnabled(index>1)
    frame.speedUp:SetEnabled(index<#speeds)
    if frame.speedChoices then
        for value,btn in pairs(frame.speedChoices) do
            PCS.HighlightTrackerButton(btn,value==rate)
        end
    end
end
local function AddSkipRun(runs,from,to)
    if to<=from then return end
    local previous=runs[#runs]
    if previous and from<=previous[2] then previous[2]=math.max(previous[2],to)
    else runs[#runs+1]={from,to} end
end

local function InstanceRuns(spans)
    local runs={}
    for _,span in ipairs(spans) do
        if span[5]~="world" then
            AddSkipRun(runs,span[1],span[2])
        end
    end
    return runs
end

local function MergeSkipRuns(a,b)
    if not a or #a==0 then return b end
    if not b or #b==0 then return a end
    local merged,i,j={},1,1
    while a[i] or b[j] do
        local run
        if a[i] and (not b[j] or a[i][1]<=b[j][1]) then run=a[i];i=i+1
        else run=b[j];j=j+1 end
        AddSkipRun(merged,run[1],run[2])
    end
    return merged
end

local function RefreshPlaybackSkips(frame)
    local data=frame.data
    if PCS.db.journeySkipAFK and not data.stationary then
        if #data.route==0 then data.stationary={}
        elseif not data.stationaryScan then data.stationaryScan={nextBlock=1,runs={}} end
    end
    PCS.PutUI(frame.skipAFK.label,PCS.db.journeySkipAFK and
        (data.stationaryScan and "Skip AFK: Scanning" or "Skip AFK: On") or "Skip AFK: Off")
    PCS.PutUI(frame.skipInstances.label,PCS.db.journeySkipInstances and "Skip Instances: On" or "Skip Instances: Off")
    PCS.HighlightTrackerButton(frame.skipAFK,PCS.db.journeySkipAFK)
    PCS.HighlightTrackerButton(frame.skipInstances,PCS.db.journeySkipInstances)
    if PCS.db.journeySkipInstances and not data.instances then
        data.instances=InstanceRuns(data.spans)
    end
    frame.instanceSkips=PCS.db.journeySkipInstances and data.instances or nil
    frame.skipRuns=MergeSkipRuns(PCS.db.journeySkipAFK and data.stationary,frame.instanceSkips)
end

local function PumpPlaybackSkips(frame)
    local data=frame.data
    local scan=PCS.db.journeySkipAFK and data and data.stationaryScan
    if not scan then return false end
    if not PCS.ScanJourneyStationaryRuns(data.route,scan,8) then return true end
    data.stationary,data.stationaryScan=scan.runs,nil
    RefreshPlaybackSkips(frame)
    return false
end
local muted=PCS.UI.C.muted
local art="Interface\\AddOns\\ArchmageX\\Modules\\LevelTracker\\"
local function Shade(parent,layer,r,g,b,a)
    local tx=parent:CreateTexture(nil,layer)
    tx:SetColorTexture(r,g,b,a)
    return tx
end

local SetIcon=PCS.SetJourneyEventIcon

local function DrawMap(frame,map,instance,floorArt)
    if not frame.instanceRoute and frame.mapID==map and frame.instanceMap==instance then return frame.hasArt end
    frame.instanceRoute,frame.instanceAtlas=nil,floorArt~=nil
    if frame.routeBackdrop then frame.routeBackdrop:Hide() end
    frame.mapID,frame.instanceMap,frame.hasArt,frame.localRects=map,instance,false,{}
    frame.baseArt,frame.detailDirty=nil,true
    for _,tile in ipairs(frame.tiles) do tile:Hide();tile.mapLoaded=nil end
    if not map or map==0 or not (C_Map or floorArt) then return false end
    local layers=not floorArt and PCS.JourneyMapLayers(frame,map)
    local layer=floorArt and (floorArt.positioned and floorArt or
        {w=1002,h=668,tw=256,th=256,cols=4,rows=3,files=floorArt.tiles}) or layers and layers[1]
    if not layer then return false end
    frame.baseArt=layer
    local w,h,tw,th=layer.w,layer.h,layer.tw,layer.th
    local cols,rows,files=layer.cols,layer.rows,layer.files
    local scale=math.min(sizes.mapW/w,sizes.mapH/h)
    local x,y=(sizes.mapW-w*scale)/2,(sizes.mapH-h*scale)/2
    frame.artX,frame.artY,frame.artW,frame.artH=x,y,w*scale,h*scale
    local function Tile(i,file,left,top,tileW,tileH)
        local l,r,y0,b=math.max(0,left),math.min(w,left+tileW),math.max(0,top),math.min(h,top+tileH)
        if l<r and y0<b and (MapID(file) and file>0 or floorArt and Name(file)) then
            local t=frame.tiles[i]
            if not t then t=frame.map:CreateTexture(nil,"ARTWORK");frame.tiles[i]=t end
            PCS.PlaceJourneyMapTile(t,frame,l/w,r/w,y0/h,b/h)
            t:SetTexCoord((l-left)/tileW,(r-left)/tileW,(y0-top)/tileH,(b-top)/tileH)
            if t:SetTexture(file,nil,nil,"LINEAR")~=false then
                t.mapLoaded=true;frame.hasArt=true
                t:SetShown(not PCS.db.journeyHideMap)
            end
        end
    end
    if layer.positioned then
        for i,part in ipairs(layer.positioned) do
            Tile(i,part[1],part[2],part[3],part[4] or 128,part[5] or part[4] or 128)
        end
    else
        for i=1,cols*rows do Tile(i,files[i],((i-1)%cols)*tw,math.floor((i-1)/cols)*th,tw,th) end
    end
    return frame.hasArt
end

local function DrawInstanceRoute(frame,source,instance)
    frame.mapID,frame.instanceMap,frame.instanceRoute=source.raw and -instance or source.map,instance,source
    frame.instanceAtlas=false
    frame.baseArt,frame.hasArt,frame.detailDirty=nil,true,true
    for _,tile in ipairs(frame.tiles) do tile:Hide();tile.mapLoaded=nil end
    local w,h=PCS.LayoutJourneyInstanceRoute(source,sizes.mapW,sizes.mapH)
    local x,y=(sizes.mapW-w)/2,(sizes.mapH-h)/2
    frame.artX,frame.artY,frame.artW,frame.artH=x,y,w,h
    local backdrop=frame.routeBackdrop
    if not backdrop then backdrop=Shade(frame.map,"BACKGROUND",.085,.115,.14,1);frame.routeBackdrop=backdrop end
    backdrop:ClearAllPoints()
    backdrop:SetPoint("TOPLEFT",frame.map,"TOPLEFT",x,-y)
    backdrop:SetSize(w,h);backdrop:SetShown(not PCS.db.journeyHideMap)
end

local function Entrance(map,name)
    if not C_Map or not map or map==0 then return end
    local links=PCS.Read(C_Map.GetMapLinksForMap,map)
    if not Table(links) then return end
    local px,py
    for _,link in ipairs(links) do
        if Table(link) and Name(link.name) and PCS.CanonicalDungeonZone(link.name)==name and Table(link.position) then
            local ok,x,y=pcall(link.position.GetXY,link.position)
            if ok and Seconds(x) and Seconds(y) and x<=1 and y<=1 then
                if px and (px~=x or py~=y) then return end -- ambiguous entrances
                px,py=x,y
            end
        end
    end
    return px,py
end

local function MapRect(map,parent)
    local fn=C_Map and C_Map.GetMapRectOnMap
    if type(fn)~="function" then return end
    local ok,l,r,t,b=pcall(fn,map,parent)
    if ok and PCS.Number(l) and PCS.Number(r) and PCS.Number(t) and PCS.Number(b) and
        l<r and t<b and (l~=0 or r~=1 or t~=0 or b~=1) then return {l,r,t,b} end
end

local function ProjectedRect(map,targetMap)
    if type(CreateVector2D)~="function" or type(C_Map.GetWorldPosFromMapPos)~="function" or
        type(C_Map.GetMapPosFromWorldPos)~="function" then return end
    local function Point(x,y)
        local continent,position=C_Map.GetWorldPosFromMapPos(map,CreateVector2D(x,y))
        if not MapID(continent) or not PCS.Public(position) or not position then return end
        local target,point=C_Map.GetMapPosFromWorldPos(continent,position,targetMap)
        if MapID(target) and target==targetMap and PCS.Public(point) and point then return point:GetXY() end
    end
    local ok,l,t=pcall(Point,0,0)
    local ok2,r,b=pcall(Point,1,1)
    if ok and ok2 and PCS.Number(l) and PCS.Number(r) and PCS.Number(t) and PCS.Number(b) and
        l<r and t<b and (l~=0 or r~=1 or t~=0 or b~=1) then return {l,r,t,b} end
end

local function WorldRect(map,cache,depth)
    if map==worldMap then return {0,1,0,1} end
    if not MapID(map) or map==0 or not C_Map or depth>=8 then return end
    if cache[map]~=nil then return cache[map] or nil end
    local info=PCS.Read(C_Map.GetMapInfo,map)
    local parent=Table(info) and info.parentMapID
    local rect
    if MapID(parent) and parent>0 and parent~=map then
        local localRect=MapRect(map,parent)
        local outer=localRect and WorldRect(parent,cache,depth+1)
        if outer then
            local w,h=outer[2]-outer[1],outer[4]-outer[3]
            rect={outer[1]+localRect[1]*w,outer[1]+localRect[2]*w,
                outer[3]+localRect[3]*h,outer[3]+localRect[4]*h}
        end
    end
    rect=rect or MapRect(map,worldMap) or ProjectedRect(map,worldMap)
    cache[map]=rect or false
    return rect
end

PCS.JourneyWorldRect=WorldRect

local function HistoricalEntrance(frame,location)
    if not C_Map or type(C_Map.GetMapLinksForMap)~="function" then return end
    if not frame.recoveryEntrances then
        local seen,index={},{}
        for _,world in pairs(PCS.JourneyHistoricalWorldMaps()) do
            local map=world and world[2]
            if map and not seen[map] then
                seen[map]=true
                local links=PCS.Read(C_Map.GetMapLinksForMap,map)
                if Table(links) then
                    for _,link in ipairs(links) do
                        if Table(link) and Name(link.name) and Table(link.position) then
                            local label=PCS.CanonicalDungeonZone(link.name)
                            local ok,x,y=pcall(link.position.GetXY,link.position)
                            if ok and Seconds(x) and Seconds(y) and x<=1 and y<=1 then
                                local old=index[label]
                                if old==nil then index[label]={map,x,y}
                                elseif old and (old[1]~=map or old[2]~=x or old[3]~=y) then index[label]=false end
                            end
                        end
                    end
                end
            end
        end
        frame.recoveryEntrances=index
    end
    local point=frame.recoveryEntrances[location]
    if point then return unpack(point) end
end

local function PlaceLocation(frame,span,location,source,landmarkFloor)
    local zoneView=PCS.db.journeyReplayZoneView
    frame.entranceX,frame.entranceY,frame.estimateX,frame.estimateY=nil,nil,nil,nil
    frame.pin:Hide()
    local atlasID,floors,region,first
    local zoneInstance=zoneView and span and span[5]~="world"
    if zoneInstance then
        atlasID,floors,region,first=PCS.JourneyResolveDungeonAtlas(span[8],location)
    end
    if frame.atlasID~=atlasID or frame.atlasLocation~=location then
        frame.atlasID,frame.atlasLocation,frame.floorNumber,frame.browseFloors=atlasID,location,first or 1,false
    end
    frame.atlasPages=floors
    if floors and not frame.manualLandmarkFloor then
        frame.floorNumber=landmarkFloor or first or 1
    end
    local x,y,entranceMap
    if span and span[7] then x,y=Entrance(span[7],location);entranceMap=span[7] end
    if not x and span and span.estimated and span[5]~="world" then
        entranceMap,x,y=HistoricalEntrance(frame,location)
    end
    local zone=span and (x and entranceMap or span[3]) or 0
    local instanceMap=zoneView and span and not span.estimated and span[8] or nil
    local hasArt
    if instanceMap and not frame.browseFloors then
        local floor=source and source.map or span[3]
        if not (source and source.raw) and floor>0 and (source or not floors) then
            hasArt=DrawMap(frame,floor,instanceMap)
        end
        if hasArt then return "" end
        if source then
            DrawInstanceRoute(frame,source,instanceMap)
            return floors and "Recorded route only  |  Floor reference available" or
                "Recorded route only  |  Floor map unavailable"
        end
    end
    if floors then
        local floor=frame.floorNumber
        local key=-100000-atlasID*32-floor
        local page=floors[floor]
        if DrawMap(frame,key,atlasID,page) then
            local art=page.positioned and "Minimap reference" or "Floor reference"
            return art..(source and "  |  Route not aligned to this map" or "  |  No position samples recorded here")..
                (page.credit and ("  |  "..page.credit) or "")
        end
        if source then
            DrawInstanceRoute(frame,source,instanceMap)
            return "Recorded route only  |  Floor artwork did not load"
        end
    end
    -- If no interior can be rendered, prefer a verified entrance or the
    -- surrounding region. No dot is placed on a region without coordinates.
    if zoneInstance and not x and region then
        x,y=Entrance(region,location)
        zone=region
    elseif zoneInstance and not x and span[7] then
        zone=span[7]
    end
    hasArt=DrawMap(frame,zoneView and zone or worldMap)
    local fallbackMap
    if not hasArt and zoneView and span and span[5]=="world" then
        local id=zone
        for _=1,6 do
            local info=PCS.Read(C_Map and C_Map.GetMapInfo,id)
            local parent=Table(info) and info.parentMapID
            if not MapID(parent) or parent==0 or parent==id then break end
            if DrawMap(frame,parent) then
                hasArt,fallbackMap=true,true
                break
            end
            id=parent
        end
    end
    -- The base map exposes rectangles, not zone outlines. Only mark a
    -- confirmed entrance, never fill the rectangular zone bounds.
    if hasArt and x then
        local rect=zoneView and {0,1,0,1} or WorldRect(zone,frame.worldRects,0)
        if rect then
            local px=rect[1]+x*(rect[2]-rect[1])
            local py=rect[3]+y*(rect[4]-rect[3])
            if px>=0 and px<=1 and py>=0 and py<=1 then
                frame.entranceX=frame.artX+px*frame.artW
                frame.entranceY=-frame.artY-py*frame.artH
                frame.pin:ClearAllPoints()
                frame.pin:SetPoint("CENTER",frame.map,"TOPLEFT",frame.entranceX,frame.entranceY)
                frame.pin:Show()
            end
        end
    end
    if zoneInstance and hasArt and (region or span[7] or x) then
        return (frame.entranceX and "Entrance map" or "Surrounding area").."  |  Interior map unavailable"
    end
    if span and span.estimated then
        if frame.entranceX then frame.estimateX,frame.estimateY=frame.entranceX,frame.entranceY
        elseif hasArt and span[5]=="world" and zone>0 then
            local rect=frame.mapID==zone and {0,1,0,1} or WorldRect(zone,frame.worldRects,0)
            if rect then
                local x0,x1,y0,y1=math.max(0,rect[1]),math.min(1,rect[2]),math.max(0,rect[3]),math.min(1,rect[4])
                if x0<x1 and y0<y1 then
                    local px,py=(x0+x1)/2,(y0+y1)/2
                    if frame.mapID==zone or frame.mapID==worldMap then
                        frame.estimateX,frame.estimateY=frame.artX+px*frame.artW,-frame.artY-py*frame.artH
                    end
                end
            end
        end
        return "Estimated zone  |  No route coordinates"
    end
    if not span then
        return #frame.data.spans==0 and "Journey View starts recording locations with this update." or ""
    elseif zoneView and (span[8] or floors) then
        return "Instance map unavailable  |  No position samples recorded here"
    elseif span[5]~="world" and not frame.entranceX then return "Instance  |  Entrance not available"
    elseif fallbackMap then return "Showing the surrounding map"
    elseif not hasArt then return zoneView and "Zone recorded  |  Map artwork unavailable" or "World map artwork unavailable"
    elseif not zoneView and not WorldRect(zone,frame.worldRects,0) then return "Zone recorded  |  World map position unavailable" end
    return ""
end

local function OnArt(frame,point)
    if frame.instanceAtlas then return end
    if frame.instanceRoute then return PCS.ProjectJourneyInstanceRoute(frame,point) end
    local map,x,y=point[2],point[3],point[4]
    if point[8] or point[7]~=frame.instanceMap then return end
    if frame.instanceMap and (map~=frame.mapID or not frame.span or point[1]<frame.span[1]-.051 or
        point[1]>frame.span[2]+.051) then return end
    if map~=frame.mapID then
        local rect
        if frame.mapID==worldMap then rect=WorldRect(map,frame.worldRects,0)
        else
            rect=frame.localRects[map]
            if rect==nil then
                local parent=map
                for _=1,8 do
                    local info=PCS.Read(C_Map and C_Map.GetMapInfo,parent)
                    parent=Table(info) and info.parentMapID
                    if not MapID(parent) or parent==0 then break end
                    if parent==frame.mapID then rect=MapRect(map,parent);break end
                end
                if not rect and C_Map then rect=ProjectedRect(map,frame.mapID) end
                if not rect then
                    local source=WorldRect(map,frame.worldRects,0)
                    local target=source and WorldRect(frame.mapID,frame.worldRects,0)
                    if target and source[1]<target[2] and source[2]>target[1] and source[3]<target[4] and source[4]>target[3] then
                        local w,h=target[2]-target[1],target[4]-target[3]
                        rect={(source[1]-target[1])/w,(source[2]-target[1])/w,
                            (source[3]-target[3])/h,(source[4]-target[3])/h}
                    end
                end
                frame.localRects[map]=rect or false
            end
        end
        if not rect then return end
        x,y=rect[1]+x*(rect[2]-rect[1]),rect[3]+y*(rect[4]-rect[3])
    end
    if x<0 or x>1 or y<0 or y>1 then return end
    return frame.artX+x*frame.artW,-frame.artY-y*frame.artH
end

function PCS.JourneyPositionOnMap(frame,span,at,tail,after)
    if not frame.hasArt or frame.instanceAtlas or not span or span.estimated then return end
    local function Belongs(p)
        return p and p[7]==span[8] and (frame.instanceRoute or not p[8]) and
            p[1]>=span[1]-.051 and p[1]<=span[2]+.051
    end
    local x,y
    local inside=Belongs(tail) and at-tail[1]<=tail[6]*1.75+.25
    if inside then x,y=OnArt(frame,tail) end
    local fresh=Belongs(after) and after[1]>=at and after[1]-at<=math.min(after[6]+.25,10)
    if x and after and after[5] and after[1]>tail[1] and
        after[1]-tail[1]<=math.max(tail[6],after[6])*1.75+.25 then
        local ax,ay=OnArt(frame,after)
        if ax then
            local f=(at-tail[1])/(after[1]-tail[1])
            return x+(ax-x)*f,y+(ay-y)*f
        end
    end
    if x then return x,y end
    -- A location can change between samples. At the new span's edge,
    -- use its first measured point rather than the stale prior location.
    if fresh and at-span[1]<=math.min(after[6]+.25,10) then
        local ax,ay=OnArt(frame,after)
        if ax then
            if tail and tail[7]==span[8] and after[5] and tail[1]<at and
                after[1]-tail[1]<=math.max(tail[6],after[6])*1.75+.25 then
                local tx,ty=OnArt(frame,tail)
                if tx then
                    local f=(at-tail[1])/(after[1]-tail[1])
                    return tx+(ax-tx)*f,ty+(ay-ty)*f
                end
            end
            return ax,ay
        end
    end
end

local function PaintRoute(frame,at,positionOnly)
    local tail,after=PCS.JourneyRouteAround(frame.data.route,at)
    local span=frame.span
    local current=tail and span and not span.estimated and tail[7]==span[8] and tail[1]>=span[1]-.051 and at-tail[1]<=tail[6]*1.75+.25
    local caption=frame.locationCaption or ""
    frame.routeX,frame.routeY=PCS.JourneyPositionOnMap(frame,span,at,tail,after)
    if positionOnly then return end
    local artCaption=frame.instanceRoute~=nil or frame.instanceAtlas==true
    if frame.routeCaptionAtTop~=artCaption then
        frame.routeCaptionAtTop=artCaption
        frame.mapCaption:ClearAllPoints()
        frame.mapCaption:SetPoint("TOPLEFT",frame.mapOverlay,"TOPLEFT",8,artCaption and -9 or -155)
        frame.mapCaption:SetJustifyH(artCaption and "LEFT" or "CENTER")
    end
    if span and span[8] and PCS.db.journeyReplayZoneView and not frame.instanceRoute and not frame.instanceAtlas then
        if current and tail[8] then
            caption=caption=="" and "Raw instance XY saved  |  Map alignment unavailable" or caption.."  |  Raw XY saved"
        elseif current and not frame.instanceMap then caption=caption.."  |  XY saved"
        elseif not frame.routeX and frame.instanceMap then caption="Instance XY unavailable at this point" end
    end
    if frame.lastMapCaption~=caption then
        frame.lastMapCaption=caption
        PCS.PutUI(frame.mapCaption,caption)
    end
    if frame.routeX then
        local color=PCS.JourneyDotColor(frame.data,at)
        if frame.dotColor~=color then frame.routeDot:SetVertexColor(unpack(color));frame.dotColor=color end
        if frame.dotX~=frame.routeX or frame.dotY~=frame.routeY then
            frame.dotX,frame.dotY=frame.routeX,frame.routeY
            frame.routeDot:ClearAllPoints()
            frame.routeDot:SetPoint("CENTER",frame.map,"TOPLEFT",frame.routeX,frame.routeY)
        end
        frame.routeDot:Show()
    else frame.routeDot:Hide() end
end

local function EventText(event)
    local def=PCS.levelMilestoneTypes[event[2]]
    if event[2]==2 then return "Reached level "..(event[3]+1) end
    local title=PCS.LevelMilestoneTitle(event[2],event[4])
    if title then return title end
    return def.label..(event[4] and (": "..event[4]) or "")..
        (event[5] and ("  +"..PCS.FormatNumber(event[5]).." XP") or "")
end

local function ReleasePopup(frame,popup)
    PCS.HideJourneyEventIcon(popup.icon)
    local pool=popup.x and frame.mapPopupPool or frame.fallbackPopupPool
    pool[#pool+1]=popup.icon
end

local function ClearPopups(frame)
    for _,popup in ipairs(frame.popups) do ReleasePopup(frame,popup) end
    frame.popups={}
end

local function PositionPopup(frame,popup)
    local icon=popup.icon
    icon:ClearAllPoints()
    local lift=17+(34+math.abs(popup.spread)*.24)*popup.age/popTime
    if popup.x then
        local zoom=frame.mapZoom or 1
        if popup.zoom~=zoom then icon:SetSize(30/zoom,30/zoom);popup.zoom=zoom end
        icon:SetPoint("CENTER",frame.map,"TOPLEFT",popup.x+popup.spread*popup.age/popTime/zoom,popup.y+lift/zoom)
    else
        if not popup.zoom then icon:SetSize(27,27);popup.zoom=1 end
        icon:SetPoint("CENTER",frame.mapOverlay,"BOTTOMRIGHT",-142+popup.spread,-46+lift)
    end
    local alpha=math.min(1,(popTime-popup.age)*4)
    icon:SetAlpha(alpha)
    PCS.SyncJourneyEventBadge(icon,popup.x and 30/(frame.mapZoom or 1) or 27,alpha)
end

local function SpawnPopup(frame,event)
    local x,y=frame.routeX or frame.estimateX,frame.routeY or frame.estimateY
    local count=#frame.popups
    local pool=x and frame.mapPopupPool or frame.fallbackPopupPool
    local parent=x and frame.map or frame.mapOverlay
    local icon=table.remove(pool) or parent:CreateTexture(nil,"OVERLAY",nil,4)
    SetIcon(icon,event[2],event[4],event.portrait,4)
    frame.popupSequence=frame.popupSequence+1
    local slot=(frame.popupSequence-1)%9
    local spread=slot==0 and 0 or math.ceil(slot/2)*(slot%2==1 and 1 or -1)
    local popup={icon=icon,age=0,x=x,y=y,mapID=frame.mapID,instance=frame.instanceMap,
        kind=event[2],name=event[4],portrait=event.portrait,event=event,estimatedSpan=frame.span and frame.span.estimated and frame.span or nil,slot=spread,spread=spread*(x and 6 or 30)}
    frame.popups[count+1]=popup
    PositionPopup(frame,popup)
    icon:Show()
end

local function UpdatePopups(frame,dt)
    local popups=frame.popups
    local write=1
    for i=1,#popups do
        local popup=popups[i]
        popup.age=popup.age+dt
        if popup.age>=popTime then
            ReleasePopup(frame,popup)
        else
            if popup.x and (popup.mapID~=frame.mapID or popup.instance~=frame.instanceMap) then
                -- Its original map is no longer visible. Finish in the
                -- non-positional lane rather than drawing on the wrong map.
                ReleasePopup(frame,popup)
                popup.icon=table.remove(frame.fallbackPopupPool) or frame.mapOverlay:CreateTexture(nil,"OVERLAY",nil,4)
                popup.x,popup.y,popup.zoom=nil,nil,nil
                popup.spread=popup.slot*30
                SetIcon(popup.icon,popup.kind,popup.name,popup.portrait,4);popup.icon:Show()
            end
            PositionPopup(frame,popup)
            popups[write]=popup;write=write+1
        end
    end
    for i=#popups,write,-1 do popups[i]=nil end
end

local function SetPlaying(frame,direction)
    frame.direction,frame.playing=direction,direction~=0
    frame.clock=0
    frame.wrapPending=nil
    frame.targetAt=frame.at
    if direction==0 and PCS.ResetJourneySoundThrottle then PCS.ResetJourneySoundThrottle() end
    PCS.PutUI(frame.play.label,direction==1 and "Pause" or "Play")
    PCS.PutUI(frame.reverse.label,direction==-1 and "Pause" or "Reverse")
    PCS.HighlightTrackerButton(frame.play,direction==1)
    PCS.HighlightTrackerButton(frame.reverse,direction==-1)
end

local function ResetPlaybackCursor(frame)
    frame.nextEvent,frame.cursorDirection,frame.lastFired=nil,nil,nil
end

-- Consume playback time only outside skipped stretches. Keep the resulting
-- target in recorded time so scrubbing and loop boundaries stay exact.
local function PlaybackTarget(frame,distance)
    local at=frame.targetAt or frame.at
    local direction=frame.direction
    local target=at+direction*distance
    local runs=frame.skipRuns
    if runs and #runs>0 then
        local forward=direction==1
        local index=Upper(runs,at,not forward)
        if forward and (index==0 or runs[index][2]<=at) then index=index+1 end
        local limit=forward and frame.rangeEnd or frame.rangeStart
        local run=runs[index]
        while run and (limit-target)*direction>0 do
            local enter,exit=run[1],run[2]
            if not forward then enter,exit=exit,enter end
            if (target-enter)*direction<0 then break end
            local skippedFrom=forward and math.max(enter,at) or math.min(enter,at)
            target=target+exit-skippedFrom
            index=index+direction
            run=runs[index]
        end
    end
    return math.min(frame.rangeEnd,math.max(frame.rangeStart,target))
end

local function PaintLandmarks(frame,boss,room,roomPin)
    local icon,tint,dot=frame.encounterPin,frame.roomTint,frame.roomDot
    local atlas=frame.instanceAtlas
    local showRoom=atlas and roomPin and roomPin[1]==frame.floorNumber
    tint.mapRoomVisible=not not showRoom
    tint:SetShown(tint.mapRoomVisible and not PCS.db.journeyHideMap)
    if showRoom and tint.layout~=frame.mapID then
        tint.layout=frame.mapID
        tint:ClearAllPoints()
        tint:SetPoint("TOPLEFT",frame.map,"TOPLEFT",frame.artX,-frame.artY)
        tint:SetSize(frame.artW,frame.artH)
    end
    dot:SetShown(not not showRoom)
    if showRoom then
        local _,kind=PCS.JourneyColorIndex(frame.data,frame.at)
        local mounted=kind==PCS.journeyMountedColorKind
        if dot.mounted~=mounted then
            dot.mounted=mounted
            if mounted then dot:SetVertexColor(unpack(PCS.JourneyColor(kind)))
            else dot:SetVertexColor(.34,1,.83) end
        end
    end
    if showRoom and (dot.landmark~=room or dot.layout~=frame.mapID) then
        dot.landmark,dot.layout=room,frame.mapID
        dot:ClearAllPoints()
        dot:SetPoint("CENTER",frame.map,"TOPLEFT",frame.artX+roomPin[2]*frame.artW,-frame.artY-roomPin[3]*frame.artH)
    end
    local showBoss=atlas and frame.atlasID==90 and boss and boss[3][1]==frame.floorNumber
    icon:SetShown(not not showBoss)
    if showBoss and (icon.landmark~=boss or icon.layout~=frame.mapID) then
        local p=boss[3]
        icon.landmark,icon.layout=boss,frame.mapID
        SetIcon(icon,boss[4])
        icon:ClearAllPoints()
        icon:SetPoint("CENTER",frame.map,"TOPLEFT",frame.artX+p[2]*frame.artW,-frame.artY-p[3]*frame.artH)
    end
    local label=showRoom and (roomPin[4] and "You are here (area estimate): " or "You are here (room estimate): ") or "Room: "
    local text=room and (label..room[3]) or ""
    if boss then text=text..(text~="" and "  |  " or "").."Last encounter: "..boss[2] end
    PCS.PutUI(frame.landmarkLabel,text)
end

local function UpdatePlayhead(frame)
    local span=frame.viewEnd-frame.viewStart
    local within=frame.at>=frame.viewStart and frame.at<=frame.viewEnd
    local frac=span>0 and math.max(0,math.min(1,(frame.at-frame.viewStart)/span)) or 0
    frame.settingValue=true
    frame.seek:SetValue(math.max(0,math.min(span,frame.at-frame.viewStart)))
    frame.settingValue=false
    if frame.seekThumb then frame.seekThumb:SetAlpha(within and 1 or 0) end
    if frame.seekFill then
        local fillW=span>0 and (frac*sizes.railW) or 0
        frame.seekFill:SetShown(fillW>.5)
        if fillW>.5 then frame.seekFill:SetWidth(fillW) end
    end
    if frame.playheadLine then
        local showLine=within and span>0
        frame.playheadLine:SetShown(showLine)
        if showLine then
            frame.playheadLine:ClearAllPoints()
            frame.playheadLine:SetPoint("BOTTOM",frame.rail,"BOTTOMLEFT",frac*sizes.railW,0)
        end
    end
end

local function LayoutTelemetryHeader(frame,hasEvent)
    if not frame.zone then return end
    frame.zone:SetWidth(520)
    local rawW=PCS.Read(frame.zone.GetStringWidth,frame.zone)
    if not PCS.Number(rawW) or rawW<=0 then
        local txt=frame.zone.cached or frame.zone.text or ""
        rawW=type(txt)=="string" and (#txt*6.5) or 110
    end
    local zw=math.min(240,math.max(40,math.ceil(rawW)))
    frame.zone:SetWidth(hasEvent and (zw+6) or 520)
    if frame.zoneEventSep then
        frame.zoneEventSep:SetShown(not not hasEvent)
        if hasEvent then
            frame.zoneEventSep:ClearAllPoints()
            frame.zoneEventSep:SetPoint("TOPLEFT",frame.timelineDeck,"TOPLEFT",12+zw+10,-7)
        end
    end
    if hasEvent then
        if frame.eventDot then
            frame.eventDot:ClearAllPoints()
            frame.eventDot:SetPoint("TOPLEFT",frame.timelineDeck,"TOPLEFT",12+zw+19,-9)
        end
        if frame.eventText then
            local ex=12+zw+29
            frame.eventText:ClearAllPoints()
            frame.eventText:SetPoint("TOPLEFT",frame.timelineDeck,"TOPLEFT",ex,-6)
            frame.eventText:SetWidth(math.max(100,544-ex))
        end
    end
end

local function Render(frame,at,index,animate,batch)
    local data=frame.data
    frame.at=at
    local event=index and data.events[index]
    local span
    if event and (animate or at==event[1]) then span=event[7] else span=SpanAt(data.spans,at) end
    if not span and animate~=false and PCS.db.journeyReplayZoneView then
        local popup=frame.popups[#frame.popups]
        if popup and popup.x and popup.estimatedSpan then span=popup.estimatedSpan end
    end
    local source
    if span and span[8] and not span.estimated and PCS.db.journeyReplayZoneView then
        local tail,after=PCS.JourneyRouteAround(data.route,at)
        source=PCS.JourneyInstanceSource(frame,span,tail,after,at)
    end
    local boss,room,visit,roomPin
    if PCS.db.journeyReplayZoneView and span then
        boss,room=PCS.JourneyLandmarksAt(data,span,at)
        visit=span.landmarkVisit
        if room then
            if not room.referenceChecked then
                local id,pages=PCS.JourneyResolveDungeonAtlas(span[8],span[4])
                room.referencePin=PCS.JourneyRoomReference(id,pages,room[3])
                room.referenceChecked=true
            end
            roomPin=room.referencePin
        end
    end
    local choice=roomPin and (not boss or at~=boss[1]) and room or boss
    local landmarkChanged=frame.landmarkVisit~=visit or frame.landmarkChoice~=choice
    if landmarkChanged then
        frame.landmarkVisit,frame.landmarkChoice,frame.manualLandmarkFloor=visit,choice,nil
    end
    local landmarkFloor=choice and (choice==room and roomPin[1] or boss[3][1])
    local switched=span~=frame.span
    if switched or landmarkChanged or not frame.painted or frame.instanceSource~=source then
        frame.span,frame.painted,frame.instanceSource=span,true,source
        local location=span and span[4] or (#data.spans>0 and "Location not recorded" or "No journey locations recorded yet")
        PCS.PutUI(frame.zone,span and span.estimated and (location.."  |  Recovered estimate") or location)
        frame.locationCaption=PlaceLocation(frame,span,location,source,landmarkFloor)
        local floors=frame.atlasPages
        local atlas=floors and frame.instanceAtlas
        local browsing=floors and (atlas or not source or frame.browseFloors)
        frame.floorBrowse:SetShown(not not (floors and source))
        PCS.PutUI(frame.floorBrowse.label,browsing and "Show Route" or "Browse Floors")
        frame.floorLabel:SetShown(not not browsing)
        frame.floorBack:SetShown(not not (browsing and #floors>1))
        frame.floorNext:SetShown(not not (browsing and #floors>1))
        if frame.timelineHint then frame.timelineHint:SetShown(not (floors and (browsing or source))) end
        if browsing then
            PCS.PutUI(frame.floorLabel,("%d/%d  %s"):format(frame.floorNumber,#floors,
                floors[frame.floorNumber].name or "Floor"))
        end
    end
    local eventHere=event and (span and event[7]==span or at==event[1])
    frame.displayedEvent=eventHere and event or nil
    PCS.PutUI(frame.eventText,eventHere and EventText(event) or "")
    LayoutTelemetryHeader(frame,eventHere)
    if frame.eventDot then
        if eventHere and event then
            local def=PCS.levelMilestoneTypes[event[2]]
            local col=def and def.color or PCS.UI.C.accentBright
            frame.eventDot:SetColorTexture(col[1],col[2],col[3],1)
            frame.eventDot:Show()
        else
            frame.eventDot:Hide()
        end
    end
    if animate==false then ClearPopups(frame) end
    PaintRoute(frame,at,batch)
    if not batch then
        PCS.ApplyJourneyReplayMapView(frame)
        PaintLandmarks(frame,boss,room,roomPin)
    end
    if animate and eventHere and PCS.JourneyEventAnimated(event[2]) then SpawnPopup(frame,event) end
    if batch then return end
    UpdatePopups(frame,0)
    local progress=data.progress[Upper(data.progress,at)]
    local fraction=progress and progress[2] or 0
    if frame.progressFraction~=fraction then
        frame.progressFraction=fraction
        frame.progressFill:SetShown(fraction>0)
        if fraction>0 then frame.progressFill:SetWidth(sizes.mapW*fraction) end
    end
    PCS.PutUI(frame.time,PCS.FormatPlayedTime(at-data.first).."  /  "..PCS.FormatPlayedTime(data.last-data.first)..
        (span and ("  |  Level "..span[6]) or ""))
    UpdatePlayhead(frame)
end

local function Seek(frame,at)
    local data=frame.data
    at=math.min(data.last,math.max(data.first,at))
    ResetPlaybackCursor(frame)
    frame.index=Upper(data.events,at)
    Render(frame,at,frame.index,false)
end

local function TogglePlayback(frame,direction)
    if frame.direction==direction then SetPlaying(frame,0);return end
    local data=frame.data
    local first,last=frame.rangeStart,frame.rangeEnd
    if last<=first then return end
    if direction==1 and (frame.at<first or frame.at>=last) then Seek(frame,first)
    elseif direction==-1 and (frame.at<=first or frame.at>last) then Seek(frame,last) end
    if frame.nextEvent==nil or frame.cursorDirection~=direction then
        local events=data.events
        local fired=frame.lastFired
        if fired and events[fired][1]==frame.at then
            frame.nextEvent=fired+direction
        elseif direction==1 then
            frame.nextEvent=Upper(events,frame.at,frame.at==first)+1
            if frame.at==first then frame.index=frame.nextEvent-1 end
        else frame.nextEvent=Upper(events,frame.at) end
    end
    frame.cursorDirection=direction
    SetPlaying(frame,direction)
end

local function RenderLevelTicks(frame)
    for _,mark in pairs(frame.levelTicks) do
        mark.tick:Hide();mark.label:Hide()
        if mark.notch then mark.notch:Hide() end
    end
    local first,last=frame.viewStart,frame.viewEnd
    if not PCS.db.journeyLevelTicks or last<=first then return end
    local lastLabel=-math.huge
    for level=1,PCS.levelTripCap do
        local at=frame.data.levels[level]
        if at and at>=first and at<=last then
            local mark=frame.levelTicks[level]
            if not mark then
                local tick=Shade(frame.rail,"BORDER",.69,.81,.88,.28)
                tick:SetSize(1,22)
                local notch=Shade(frame.rail,"OVERLAY",.74,.85,.92,.85)
                notch:SetSize(1,4)
                local label=PCS.UIFont(frame.rail,tostring(level),10)
                label:SetTextColor(.82,.90,.95)
                mark={tick=tick,notch=notch,label=label}
                frame.levelTicks[level]=mark
            end
            local x=(at-first)/(last-first)*sizes.railW
            mark.tick:ClearAllPoints()
            mark.tick:SetPoint("BOTTOM",frame.rail,"BOTTOMLEFT",x,0)
            mark.tick:Show()
            if mark.notch then
                mark.notch:ClearAllPoints()
                mark.notch:SetPoint("BOTTOM",frame.rail,"BOTTOMLEFT",x,22)
                mark.notch:Show()
            end
            local labelX=math.min(sizes.railW-8,math.max(8,x))
            if labelX-lastLabel>=22 and (labelX<=sizes.railW-28 or at==last) then
                mark.label:ClearAllPoints()
                mark.label:SetPoint("BOTTOM",frame.rail,"BOTTOMLEFT",labelX,24)
                mark.label:Show()
                lastLabel=labelX
            end
        end
    end
end

local function RenderTicks(frame)
    local data=frame.data
    local first,last=frame.viewStart,frame.viewEnd
    local duration=last-first
    local bins,roomBins,loginBins,n={},{},{},128
    local login=PCS.levelMilestoneKind.login
    local function Ratio(at) return duration>0 and (at-first)/duration or 0 end
    for i=Upper(data.events,first,true)+1,Upper(data.events,last) do
        local event=data.events[i]
        if PCS.JourneyEventOnTimeline(event[2]) then
            local slot=math.min(n,math.floor(Ratio(event[1])*n)+1)
            if event[2]==login then
                loginBins[slot]=event
            elseif duration>0 then
                local def=PCS.levelMilestoneTypes[event[2]]
                if not bins[slot] or not (def.xp or def.noXPKill or def.key=="mounted" or def.key=="dismounted") then bins[slot]=event end
            end
        end
    end
    if duration>0 and PCS.db.journeyRoomTicks~=false then
        for i=Upper(data.rooms,first,true)+1,Upper(data.rooms,last) do
            local room=data.rooms[i]
            local slot=math.min(n,math.floor((room[1]-first)/duration*n)+1)
            if not roomBins[slot] then roomBins[slot]=room[1] end
        end
    end
    for i=1,n do
        local event,tick=bins[i],frame.ticks[i]
        if event then
            if not tick then tick=Shade(frame.rail,"ARTWORK",1,1,1,1);frame.ticks[i]=tick end
            local color=PCS.levelMilestoneTypes[event[2]].color
            tick:SetColorTexture(color[1],color[2],color[3],.95)
            tick:ClearAllPoints()
            tick:SetPoint("BOTTOM",frame.rail,"BOTTOMLEFT",Ratio(event[1])*sizes.railW,1)
            tick:SetSize(2,11);tick:Show()
        elseif tick then tick:Hide() end
        local at,roomTick=roomBins[i],frame.roomTicks[i]
        if at then
            if not roomTick then roomTick=Shade(frame.rail,"ARTWORK",.45,.84,.83,.9);frame.roomTicks[i]=roomTick end
            roomTick:ClearAllPoints()
            roomTick:SetPoint("BOTTOM",frame.rail,"BOTTOMLEFT",(at-first)/duration*sizes.railW,13)
            roomTick:SetSize(2,4);roomTick:Show()
        elseif roomTick then roomTick:Hide() end
        local loginEvent,loginTick=loginBins[i],frame.loginTicks[i]
        if loginEvent then
            if not loginTick then
                local color=PCS.levelMilestoneTypes[login].color
                loginTick=Shade(frame.rail,"OVERLAY",color[1],color[2],color[3],1)
                loginTick:SetSize(4,3)
                frame.loginTicks[i]=loginTick
            end
            loginTick:ClearAllPoints()
            loginTick:SetPoint("BOTTOM",frame.rail,"BOTTOMLEFT",Ratio(loginEvent[1])*sizes.railW,18)
            loginTick:Show()
        elseif loginTick then loginTick:Hide() end
    end
    RenderLevelTicks(frame)
end

local function RefreshLoop(frame)
    local data=frame.data
    local first,last=frame.viewStart,frame.viewEnd
    local width=sizes.railW
    frame.looping=frame.inPoint~=nil and frame.outPoint~=nil and frame.inPoint<frame.outPoint
    frame.rangeStart=frame.looping and frame.inPoint or data.first
    frame.rangeEnd=frame.looping and frame.outPoint or data.last
    frame.rangeFirstEvent=Upper(data.events,frame.rangeStart,true)+1
    frame.rangeLastEvent=Upper(data.events,frame.rangeEnd)
    local function X(at) return (at-first)/(last-first)*width end
    local function Place(marker,at)
        local visible=at and at>=first and at<=last and last>first
        if visible then
            marker:ClearAllPoints()
            marker:SetPoint("BOTTOM",frame.rail,"BOTTOMLEFT",X(at),0)
        end
        marker:SetShown(not not visible)
    end
    Place(frame.inMark,frame.inPoint)
    Place(frame.outMark,frame.outPoint)
    local a,b=math.max(frame.rangeStart,first),math.min(frame.rangeEnd,last)
    local visible=frame.looping and b>a
    if visible then
        frame.loopShade:ClearAllPoints()
        frame.loopShade:SetPoint("BOTTOMLEFT",frame.rail,"BOTTOMLEFT",X(a),0)
        frame.loopShade:SetSize(math.max(1,X(b)-X(a)),22)
    end
    frame.loopShade:SetShown(visible)
    if frame.loopTop then
        if visible then
            frame.loopTop:ClearAllPoints()
            frame.loopTop:SetPoint("BOTTOMLEFT",frame.rail,"BOTTOMLEFT",X(a),20)
            frame.loopTop:SetSize(math.max(1,X(b)-X(a)),2)
        end
        frame.loopTop:SetShown(visible)
    end
    local function Time(at)
        if not at then return "--" end
        local seconds=math.floor(at-data.first)
        return ("%d:%02d:%02d"):format(math.floor(seconds/3600),math.floor(seconds/60)%60,seconds%60)
    end
    PCS.PutUI(frame.loopStatus,("In %s | Out %s%s"):format(Time(frame.inPoint),Time(frame.outPoint),
        frame.looping and " | Loop" or ""))
end

local function SetView(frame,first,last)
    local data=frame.data
    local full=data.last-data.first
    local width=math.min(full,last-first)
    first=math.max(data.first,math.min(data.last-width,first))
    frame.viewStart,frame.viewEnd=first,first+width
    frame.settingValue=true
    frame.seek:SetMinMaxValues(0,width>0 and width or 1)
    frame.settingValue=false
    RenderTicks(frame)
    RefreshLoop(frame)
    UpdatePlayhead(frame)
end

local function SetLoop(frame,inPoint,outPoint)
    frame.inPoint,frame.outPoint=inPoint,outPoint
    RefreshLoop(frame)
    if frame.playing then
        local direction=frame.direction
        SetPlaying(frame,0)
        ResetPlaybackCursor(frame)
        TogglePlayback(frame,direction)
    end
end

local function Rebuild(frame,keepPosition)
    SetPlaying(frame,0)
    local at=keepPosition and frame.at
    local previous=frame.data
    local zoomed=previous and frame.viewStart and frame.viewEnd and
        (frame.viewStart>previous.first or frame.viewEnd<previous.last)
    frame.data=PCS.BuildJourneyReplay(PCS.history,true)
    PCS.StartJourneyKillRecovery(frame)
    frame.recoveryEntrances=nil
    PCS.InvalidateJourneyPins(frame)
    PCS.ResetJourneyTrail(frame)
    local data=frame.data
    frame.painted,frame.worldRects,frame.localRects,frame.mapID=false,{},{},nil
    if frame.inPoint and (frame.inPoint<data.first or frame.inPoint>=data.last) then frame.inPoint=nil end
    if frame.outPoint and (frame.outPoint<=data.first or frame.outPoint>data.last) then frame.outPoint=nil end
    local first,last=data.first,data.last
    if zoomed then first,last=frame.viewStart,frame.viewEnd end
    frame.at=first
    SetView(frame,first,last)
    Seek(frame,at or frame.at)
    RefreshPlaybackSkips(frame)
    if frame.at==data.first then frame.index=0 end
    PCS.PutUI(frame.coverage,#data.events.." events  ·  "..PCS.FormatNumber(data.pointCount).." XY samples"..
        (data.recovered>0 and ("  ·  ~"..PCS.LevelTrackerDuration(data.recovered).." recovered") or
            data.missing>0 and ("  ·  "..data.missing.." unmapped") or ""))
end

local function SetupTimeline(frame,Button)
    local rail=frame.rail
    local C=PCS.UI.C
    frame.loopShade=Shade(rail,"BORDER",C.accent[1],C.accent[2],C.accent[3],.22)
    frame.loopTop=Shade(rail,"ARTWORK",C.accentBright[1],C.accentBright[2],C.accentBright[3],.92);frame.loopTop:Hide()
    frame.inMark=Shade(rail,"OVERLAY",C.accentBright[1],C.accentBright[2],C.accentBright[3],1);frame.inMark:SetSize(2,40)
    frame.outMark=Shade(rail,"OVERLAY",C.accentBright[1],C.accentBright[2],C.accentBright[3],1);frame.outMark:SetSize(2,40)
    PCS.UI.OnTheme(function()
        frame.loopShade:SetColorTexture(C.accent[1],C.accent[2],C.accent[3],.22)
        frame.loopTop:SetColorTexture(C.accentBright[1],C.accentBright[2],C.accentBright[3],.92)
        frame.inMark:SetColorTexture(C.accentBright[1],C.accentBright[2],C.accentBright[3],1)
        frame.outMark:SetColorTexture(C.accentBright[1],C.accentBright[2],C.accentBright[3],1)
    end)
    frame.loopStatus=PCS.LevelTrackerLabel(frame,"",9.5,951,-603,147,muted,"RIGHT")
    Button("Set In",342,-598,46,function()
        local at=frame.at
        if at<frame.data.last then SetLoop(frame,at,frame.outPoint and frame.outPoint>at and frame.outPoint or nil) end
    end)
    Button("Set Out",391,-598,54,function()
        local at=frame.at
        if at>frame.data.first then SetLoop(frame,frame.inPoint and frame.inPoint<at and frame.inPoint or nil,at) end
    end)
    Button("Loop View",448,-598,66,function()
        if frame.viewEnd>frame.viewStart then SetLoop(frame,frame.viewStart,frame.viewEnd) end
    end)
    Button("Clear Loop",517,-598,68,function() SetLoop(frame,nil,nil) end)
    frame.skipAFK=Button("Skip AFK: Off",591,-598,104,function()
        PCS.db.journeySkipAFK=not PCS.db.journeySkipAFK
        RefreshPlaybackSkips(frame)
    end)
    frame.skipInstances=Button("Skip Instances: Off",698,-598,112,function()
        PCS.db.journeySkipInstances=not PCS.db.journeySkipInstances
        RefreshPlaybackSkips(frame)
    end)
    Button("Fit Timeline",818,-598,72,function() SetView(frame,frame.data.first,frame.data.last) end)
    frame.timelineHint=PCS.LevelTrackerLabel(frame.timelineDeck,"Wheel: Zoom  ·  Shift+Wheel: Pan  ·  Drag: Loop",9.5,818,-6,264,muted,"RIGHT")
    local selection=Shade(rail,"OVERLAY",.31,.71,.88,.40)
    selection:Hide()
    local start
    local function UpdateSelection()
        local finish=PCS.JourneyTimelineCursor(rail)
        if not finish or not start then return end
        selection:ClearAllPoints()
        selection:SetPoint("BOTTOMLEFT",rail,"BOTTOMLEFT",math.min(start,finish)*sizes.railW,0)
        selection:SetSize(math.max(1,math.abs(finish-start)*sizes.railW),22)
        return finish
    end
    local function CancelSelection()
        start=nil
        selection:Hide()
        rail:SetScript("OnUpdate",nil)
    end
    frame.cancelTimelineSelection=CancelSelection
    rail:EnableMouse(true)
    rail:SetScript("OnMouseDown",function(_,button)
        if button~="LeftButton" then return end
        start=PCS.JourneyTimelineCursor(rail)
        if not start then return end
        UpdateSelection();selection:Show()
        rail:SetScript("OnUpdate",UpdateSelection)
    end)
    rail:SetScript("OnMouseUp",function(_,button)
        if button~="LeftButton" or not start then return end
        local begin,finish=start,UpdateSelection()
        CancelSelection()
        if not finish then return end
        local first=frame.viewStart
        local duration=frame.viewEnd-first
        if math.abs(finish-begin)*sizes.railW<5 then
            SetPlaying(frame,0)
            Seek(frame,first+duration*finish)
            return
        end
        if duration>0 then SetLoop(frame,first+duration*math.min(begin,finish),first+duration*math.max(begin,finish)) end
    end)
    local function Zoom(_,delta)
        if start or not PCS.Number(delta) or delta==0 then return end
        local first,last=frame.viewStart,frame.viewEnd
        local span,full=last-first,frame.data.last-frame.data.first
        if full<=0 then return end
        delta=math.max(-8,math.min(8,delta))
        if IsShiftKeyDown and IsShiftKeyDown() then
            local move=-delta*span*.2
            SetView(frame,first+move,last+move)
            return
        end
        local width=math.max(math.min(1,span),math.min(full,span*1.5^(-delta)))
        if width==span then return end
        local fraction=PCS.JourneyTimelineCursor(rail) or .5
        local startAt=first+(span-width)*fraction
        SetView(frame,startAt,startAt+width)
    end
    rail:EnableMouseWheel(true);rail:SetScript("OnMouseWheel",Zoom)
    frame.seek:EnableMouseWheel(true);frame.seek:SetScript("OnMouseWheel",Zoom)
end

local function Create()
    local Label=PCS.LevelTrackerLabel
    local C=PCS.UI.C
    local f=CreateFrame("Frame","LevelTrackerJourneyReplay",UIParent)
    f:Hide();f:SetSize(sizes.width,sizes.height);f:SetClampedToScreen(true)
    -- The main dashboard and its plot controls occupy DIALOG strata.
    -- A separate dialog above that layer keeps the replay clickable.
    f:SetFrameStrata("FULLSCREEN_DIALOG");f:SetMovable(true);f:EnableMouse(true)
    if ArchmageX and ArchmageX.MakeToplevel then ArchmageX.MakeToplevel(f) elseif f.SetToplevel then f:SetToplevel(true) end
    if f.SetFrameLevel then f:SetFrameLevel(10) end
    PCS.UIPanel(f,.98,{crown=true,corners=true,headerH=34,emblem=false,bandY=-503,bandH=123})
    local iconSock=CreateFrame("Frame",nil,f)
    iconSock:SetPoint("TOPLEFT",f,"TOPLEFT",12,-6);iconSock:SetSize(22,22)
    PCS.UI.Level(iconSock,f,4)
    PCS.UI.Fill(iconSock,"BACKGROUND",C.black):SetAllPoints(iconSock)
    iconSock.border=PCS.UI.Border(iconSock,C.accentDim,1,"BORDER",0)
    local iconTex=iconSock:CreateTexture(nil,"ARTWORK")
    iconTex:SetPoint("TOPLEFT",iconSock,"TOPLEFT",1,-1);iconTex:SetPoint("BOTTOMRIGHT",iconSock,"BOTTOMRIGHT",-1,1)
    iconTex:SetTexture("Interface\\AddOns\\ArchmageX\\Modules\\LevelTracker\\Icon")
    if iconTex.SetTexCoord then iconTex:SetTexCoord(0.03,0.97,0.03,0.97) end
    f.headerIcon=iconSock
    PCS.UI.OnTheme(function() iconSock.border:SetColor(C.accentDim) end)
    local drag=CreateFrame("Frame",nil,f);drag:SetSize(470,34);drag:SetPoint("TOPLEFT",f)
    drag:EnableMouse(true);drag:RegisterForDrag("LeftButton")
    drag:SetScript("OnDragStart",function() if not f.isFullscreen then f:StartMoving() end end)
    drag:SetScript("OnDragStop",function() if f.isFullscreen then return end;f:StopMovingOrSizing();PCS.SaveJourneyReplayPosition(f) end)
    local function Button(label,x,y,width,action)
        local b=PCS.ToolbarButton(f,label,width,action);b:SetHeight(22);b:SetPoint("TOPLEFT",f,"TOPLEFT",x,y);return b
    end
    f.titleLabel=Label(f,"JOURNEY VIEW",13,40,-10,114)
    f.coverage=Label(f,"",9.5,154,-11,314,muted)
    f.zoomHint=Label(f,"",9.5,472,-11,122,muted,"RIGHT")
    f.follow=Button("Follow Player: Off",602,-7,104,function()
        PCS.SetJourneyReplayFollow(f,not PCS.db.journeyReplayFollow)
    end)
    f.follow:SetHeight(20)
    Button("Fit Map",709,-7,52,function() PCS.FitJourneyReplayMap(f) end):SetHeight(20)
    f.heatButton=Button("Heatmap: Off",764,-7,80,function()
        PCS.SetJourneyHeatmap(f,not PCS.db.journeyHeatmap)
    end);f.heatButton:SetHeight(20)
    f.hideMap=Button("Hide Map",847,-7,64,function()
        PCS.SetJourneyMapHidden(f,not PCS.db.journeyHideMap)
    end);f.hideMap:SetHeight(20)
    f.mapMode=Button("Map: World",914,-7,78,function()
        PCS.db.journeyReplayZoneView=not PCS.db.journeyReplayZoneView
        PCS.UpdateJourneySettings(f)
        f.painted=false
        Render(f,f.at,f.index,false)
    end)
    f.mapMode:SetHeight(20)
    f.settings=Button("Settings",995,-7,60,function() PCS.ToggleJourneySettings(f) end)
    f.settings:SetHeight(20)
    local fsBtn=Button("",1058,-7,22,function()
        PCS.SetJourneyReplayFullscreen(f,not f.isFullscreen)
    end)
    fsBtn:SetHeight(20)
    local function GlyphBar(x,y,w,h)
        local t=fsBtn:CreateTexture(nil,"OVERLAY",nil,2)
        t:SetPoint("TOPLEFT",fsBtn,"TOPLEFT",x,y);t:SetSize(w,h)
        t:SetColorTexture(C.text[1],C.text[2],C.text[3],1)
        return t
    end
    fsBtn.maxGlyph={
        GlyphBar(6,-6,10,2),
        GlyphBar(6,-13,10,1),
        GlyphBar(6,-6,1,8),
        GlyphBar(15,-6,1,8),
    }
    fsBtn.minGlyph={
        GlyphBar(5,-8,8,2),
        GlyphBar(5,-13,8,1),
        GlyphBar(5,-8,1,6),
        GlyphBar(12,-8,1,6),
        GlyphBar(8,-6,8,1),
        GlyphBar(15,-6,1,6),
        GlyphBar(8,-6,1,2),
        GlyphBar(13,-11,3,1),
    }
    local function PaintFsGlyphs()
        local isFs=f.isFullscreen==true
        local col=(isFs or fsBtn._fsHover) and C.accentBright or C.text
        for _,t in ipairs(fsBtn.maxGlyph) do
            t:SetColorTexture(col[1],col[2],col[3],1)
            t:SetShown(not isFs)
        end
        for _,t in ipairs(fsBtn.minGlyph) do
            t:SetColorTexture(col[1],col[2],col[3],1)
            t:SetShown(isFs)
        end
    end
    f.syncFullscreenButton=function()
        PCS.HighlightTrackerButton(fsBtn,f.isFullscreen==true)
        PaintFsGlyphs()
    end
    if fsBtn.HookScript then
        fsBtn:HookScript("OnEnter",function()
            fsBtn._fsHover=true;PaintFsGlyphs()
            if GameTooltip and GameTooltip.SetOwner then
                GameTooltip:SetOwner(fsBtn,"ANCHOR_BOTTOMLEFT")
                GameTooltip:SetText(f.isFullscreen and "Restore Window" or "Maximize to Fullscreen")
                GameTooltip:Show()
            end
        end)
        fsBtn:HookScript("OnLeave",function()
            fsBtn._fsHover=false;PaintFsGlyphs()
            if GameTooltip and GameTooltip.Hide then GameTooltip:Hide() end
        end)
    end
    PCS.UI.OnTheme(PaintFsGlyphs)
    PaintFsGlyphs()
    f.fullscreenBtn=fsBtn
    local close=Button("X",1083,-7,23,function() f:Hide() end)
    close:SetHeight(20);close:SetUIStyle("close")
    f.close=close
    local mapFrameL=Shade(f,"BORDER",C.border[1],C.border[2],C.border[3],C.border[4],2);mapFrameL:SetPoint("TOPLEFT",f,"TOPLEFT",13,-37);mapFrameL:SetSize(1,sizes.mapH+2)
    local mapFrameR=Shade(f,"BORDER",C.border[1],C.border[2],C.border[3],C.border[4],2);mapFrameR:SetPoint("TOPLEFT",f,"TOPLEFT",14+sizes.mapW,-37);mapFrameR:SetSize(1,sizes.mapH+2)
    local mapFrameT=Shade(f,"BORDER",C.border[1],C.border[2],C.border[3],C.border[4],2);mapFrameT:SetPoint("TOPLEFT",f,"TOPLEFT",13,-37);mapFrameT:SetSize(sizes.mapW+2,1)
    local mapFrameB=Shade(f,"BORDER",C.border[1],C.border[2],C.border[3],C.border[4],2);mapFrameB:SetPoint("TOPLEFT",f,"TOPLEFT",13,-38-sizes.mapH);mapFrameB:SetSize(sizes.mapW+2,1)
    f.mapViewport=CreateFrame("Frame",nil,f);f.mapViewport:SetSize(sizes.mapW,sizes.mapH)
    f.mapViewport:SetPoint("TOPLEFT",f,"TOPLEFT",14,-38)
    f.map=CreateFrame("Frame",nil,f.mapViewport);f.map:SetSize(sizes.mapW,sizes.mapH)
    f.tiles,f.ticks,f.routeLines,f.routeUsed={},{},{},0
    f.roomTicks,f.levelTicks,f.loginTicks={},{},{}
    f.refreshLevelTicks=function() if f.data then RenderLevelTicks(f) end end
    f.refreshTimelineTicks=function() if f.data then RenderTicks(f) end end
    f.mapPinPool,f.projectPin={},OnArt
    local back=Shade(f.mapViewport,"BACKGROUND",.022,.026,.034,1);back:SetAllPoints()
    f.mapBackground=back
    f.pin=f.map:CreateTexture(nil,"OVERLAY",nil,2);f.pin:SetSize(13,13)
    f.pin:SetTexture(art.."LevelTrackerDot.tga");f.pin:SetVertexColor(1,.76,.36);f.pin:Hide()
    f.routeDot=f.map:CreateTexture(nil,"OVERLAY",nil,3);f.routeDot:SetSize(9,9)
    f.routeDot:SetTexture(art.."LevelTrackerDot.tga");f.routeDot:SetVertexColor(unpack(PCS.levelActivityTypes[4].color));f.routeDot:Hide()
    f.encounterPin=f.map:CreateTexture(nil,"OVERLAY",nil,5);f.encounterPin:SetSize(19,19);f.encounterPin:Hide()
    f.roomDot=f.map:CreateTexture(nil,"OVERLAY",nil,6);f.roomDot:SetSize(15,15)
    f.roomDot:SetTexture(art.."LevelTrackerDot.tga");f.roomDot:SetVertexColor(.34,1,.83);f.roomDot:Hide()
    f.roomTint=f.map:CreateTexture(nil,"OVERLAY",nil,0);f.roomTint:SetColorTexture(.20,.70,.77,.09);f.roomTint:Hide()
    local progressTrack=Shade(f,"BACKGROUND",C.well[1],C.well[2],C.well[3],1)
    progressTrack:SetPoint("TOPLEFT",f.mapViewport,"BOTTOMLEFT",0,-2)
    progressTrack:SetSize(sizes.mapW,3)
    f.progressFill=Shade(f,"ARTWORK",C.accent[1],C.accent[2],C.accent[3],.92)
    f.progressFill:SetPoint("LEFT",progressTrack,"LEFT")
    f.progressFill:SetSize(1,3)
    f.progressFill:Hide()
    PCS.UI.OnTheme(function()
        f.progressFill:SetColorTexture(C.accent[1],C.accent[2],C.accent[3],.92)
    end)
    local mapOverlay=CreateFrame("Frame",nil,f.mapViewport)
    mapOverlay:SetAllPoints(f.mapViewport);mapOverlay:SetFrameLevel(f.map:GetFrameLevel()+2)
    f.mapCaption=Label(mapOverlay,"",12,8,-215,sizes.mapW-16,muted,"CENTER")
    f.landmarkLabel=Label(mapOverlay,"",11,8,-26,sizes.mapW-16,{.52,.83,.88})
    f.heatLegend=Label(mapOverlay,PCS.journeyHeatLegend,10,sizes.mapW-220,-8,210,muted,"RIGHT")
    f.mapOverlay=mapOverlay
    PCS.InitJourneySettings(f,function(keepPosition) Rebuild(f,keepPosition) end)
    f.popups,f.mapPopupPool,f.fallbackPopupPool,f.popupSequence={},{},{},0
    -- SpaceX / Roadster Flight-Deck Telemetry & Timeline Console
    local deck=CreateFrame("Frame",nil,f)
    deck:SetSize(sizes.mapW,88)
    deck:SetPoint("TOPLEFT",f,"TOPLEFT",14,-504)
    PCS.UI.Level(deck,f,1)
    PCS.UI.Fill(deck,"BACKGROUND",C.card):SetAllPoints(deck)
    PCS.UI.Border(deck,C.border,1,"BORDER",0)
    local deckSheen=PCS.UI.Fill(deck,"BORDER",C.sheen,1)
    deckSheen:SetPoint("TOPLEFT",deck,"TOPLEFT",1,-1);deckSheen:SetPoint("TOPRIGHT",deck,"TOPRIGHT",-1,-1);deckSheen:SetHeight(1)
    local deckAccent=PCS.UI.Fill(deck,"ARTWORK",C.accent,2)
    deckAccent:SetPoint("TOPLEFT",deck,"TOPLEFT",1,-1);deckAccent:SetPoint("BOTTOMLEFT",deck,"BOTTOMLEFT",1,1);deckAccent:SetWidth(2)
    local deckHeaderBg=PCS.UI.Fill(deck,"BACKGROUND",C.chrome,1)
    deckHeaderBg:SetPoint("TOPLEFT",deck,"TOPLEFT",3,-1);deckHeaderBg:SetPoint("TOPRIGHT",deck,"TOPRIGHT",-1,-1);deckHeaderBg:SetHeight(24)
    local deckHeaderDiv=PCS.UI.Fill(deck,"BORDER",C.hairline,1)
    deckHeaderDiv:SetPoint("TOPLEFT",deck,"TOPLEFT",3,-25);deckHeaderDiv:SetPoint("TOPRIGHT",deck,"TOPRIGHT",-1,-25);deckHeaderDiv:SetHeight(1)
    f.timelineDeck=deck
    f.timelineDeckAccent=deckAccent
    local function DeckButton(label,x,y,width,action)
        local b=PCS.ToolbarButton(deck,label,width,action);b:SetHeight(18);b:SetPoint("TOPLEFT",deck,"TOPLEFT",x,y)
        PCS.UI.Level(b,deck,2)
        return b
    end
    f.zone=Label(deck,"",12.5,12,-5,260,C.text)
    f.zoneEventSep=PCS.UI.Fill(deck,"ARTWORK",C.hairline,1)
    f.zoneEventSep:SetSize(1,10)
    f.zoneEventSep:SetPoint("TOPLEFT",deck,"TOPLEFT",130,-7)
    f.zoneEventSep:Hide()
    f.eventDot=deck:CreateTexture(nil,"OVERLAY")
    f.eventDot:SetSize(6,6)
    f.eventDot:SetPoint("TOPLEFT",deck,"TOPLEFT",140,-9)
    f.eventDot:Hide()
    f.eventText=Label(deck,"",10.5,150,-6,390,{.80,.86,.92})
    f.time=Label(deck,"",10.5,548,-6,262,muted,"RIGHT")
    local function RedrawFloor()
        f.painted=false
        Render(f,f.at,f.index,false)
    end
    f.floorBrowse=DeckButton("Browse Floors",818,-3,86,function()
        f.browseFloors=not f.browseFloors and not f.instanceAtlas
        RedrawFloor()
    end)
    local function StepFloor(delta)
        local floors=f.atlasPages
        if not floors then return end
        f.floorNumber=(f.floorNumber-1+delta)%#floors+1
        f.manualLandmarkFloor=true
        RedrawFloor()
    end
    f.floorBack=DeckButton("<",907,-3,20,function() StepFloor(-1) end)
    f.floorLabel=Label(deck,"",9.5,930,-6,129,muted,"CENTER")
    f.floorNext=DeckButton(">",1062,-3,20,function() StepFloor(1) end)
    local well=CreateFrame("Frame",nil,deck)
    well:SetSize(sizes.railW,58)
    well:SetPoint("TOPLEFT",deck,"TOPLEFT",10,-28)
    PCS.UI.Level(well,deck,1)
    PCS.UI.Fill(well,"BACKGROUND",C.well):SetAllPoints(well)
    PCS.UI.Border(well,C.hairline,1,"BORDER",0)
    f.timelineWell=well
    f.rail=CreateFrame("Frame",nil,well);f.rail:SetSize(sizes.railW,40);f.rail:SetPoint("TOPLEFT",well,"TOPLEFT",0,0)
    PCS.UI.Level(f.rail,well,1)
    local railRulerBg=Shade(f.rail,"BACKGROUND",.055,.066,.085,.95)
    railRulerBg:SetPoint("TOPLEFT",f.rail,"TOPLEFT",0,0);railRulerBg:SetSize(sizes.railW,18)
    local railRulerLine=Shade(f.rail,"BORDER",C.hairline[1],C.hairline[2],C.hairline[3],.85)
    railRulerLine:SetPoint("TOPLEFT",f.rail,"TOPLEFT",0,-18);railRulerLine:SetSize(sizes.railW,1)
    f.playheadLine=f.rail:CreateTexture(nil,"OVERLAY",nil,7)
    f.playheadLine:SetColorTexture(C.accentBright[1],C.accentBright[2],C.accentBright[3],C.accentBright[4])
    f.playheadLine:SetSize(2,40)
    f.playheadLine:Hide()
    f.seek=CreateFrame("Slider",nil,well);f.seek:SetSize(sizes.railW,18)
    f.seek:SetPoint("TOPLEFT",well,"TOPLEFT",0,-40)
    PCS.UI.Level(f.seek,well,1)
    f.seek:SetOrientation("HORIZONTAL");f.seek:SetMinMaxValues(0,1);f.seek:SetValueStep(1)
    if f.seek.SetObeyStepOnDrag then f.seek:SetObeyStepOnDrag(true) end
    local seekShelfBg=Shade(f.seek,"BACKGROUND",.048,.056,.070,.95);seekShelfBg:SetAllPoints(f.seek)
    local seekSep=Shade(f.seek,"BORDER",C.hairline[1],C.hairline[2],C.hairline[3],.85)
    seekSep:SetPoint("TOPLEFT",f.seek,"TOPLEFT",0,0);seekSep:SetSize(sizes.railW,1)
    local seekTrack=PCS.UI.Fill(f.seek,"ARTWORK",C.chrome,0)
    seekTrack:SetPoint("LEFT",f.seek,"LEFT",0,0);seekTrack:SetPoint("RIGHT",f.seek,"RIGHT",0,0);seekTrack:SetHeight(4)
    local seekTop=PCS.UI.Fill(f.seek,"ARTWORK",C.hairline,1)
    seekTop:SetPoint("LEFT",f.seek,"LEFT",0,2);seekTop:SetPoint("RIGHT",f.seek,"RIGHT",0,2);seekTop:SetHeight(1)
    local seekBot=PCS.UI.Fill(f.seek,"ARTWORK",C.hairline,1)
    seekBot:SetPoint("LEFT",f.seek,"LEFT",0,-2);seekBot:SetPoint("RIGHT",f.seek,"RIGHT",0,-2);seekBot:SetHeight(1)
    f.seekFill=f.seek:CreateTexture(nil,"ARTWORK",nil,2)
    f.seekFill:SetColorTexture(C.accent[1],C.accent[2],C.accent[3],.95)
    f.seekFill:SetPoint("LEFT",f.seek,"LEFT",0,0)
    f.seekFill:SetSize(1,4)
    f.seekFill:Hide()
    local seekThumb=PCS.UI.Fill(f.seek,"OVERLAY",C.accentBright)
    seekThumb:SetSize(8,14)
    f.seek:SetThumbTexture(seekThumb)
    f.seekThumb=seekThumb
    PCS.UI.OnTheme(function()
        deckAccent:SetColorTexture(C.accent[1],C.accent[2],C.accent[3],C.accent[4])
        f.playheadLine:SetColorTexture(C.accentBright[1],C.accentBright[2],C.accentBright[3],C.accentBright[4])
        f.seekFill:SetColorTexture(C.accent[1],C.accent[2],C.accent[3],.95)
        seekThumb:SetColorTexture(C.accentBright[1],C.accentBright[2],C.accentBright[3],C.accentBright[4])
    end)
    f.seek:SetScript("OnValueChanged",function(_,value)
        if f.settingValue or not f.data or not Seconds(value) then return end
        SetPlaying(f,0);Seek(f,f.viewStart+value)
    end)
    f.reverse=Button("Reverse",14,-598,54,function() TogglePlayback(f,-1) end)
    f.play=Button("Play",71,-598,48,function() TogglePlayback(f,1) end)
    local function Step(direction)
        local events=f.data.events
        local first,last=1,#events
        if first>last then return end
        SetPlaying(f,0)
        ResetPlaybackCursor(f)
        f.index=math.max(first,math.min(last,(f.index or first-1)+direction))
        f.lastFired=f.index
        local at=events[f.index][1]
        if at<f.viewStart or at>f.viewEnd then
            local half=(f.viewEnd-f.viewStart)/2
            SetView(f,at-half,at+half)
        end
        Render(f,at,f.index,true)
    end
    Button("< Event",122,-598,54,function() Step(-1) end)
    Button("Event >",179,-598,54,function() Step(1) end)
    local menu=CreateFrame("Frame",nil,f)
    menu:SetSize(147,146)
    menu:SetFrameLevel(f.mapOverlay:GetFrameLevel()+10)
    PCS.UIPanel(menu,.99,{crown=true})
    menu:EnableMouse(true)
    Label(menu,"Playback Speed",11,9,-8,128,muted)
    menu:Hide()
    f.speedMenu=menu
    f.speed=Button(Speed().."x",264,-598,46,function()
        if menu:IsShown() then menu:Hide() else menu:Show() end
    end)
    menu:SetPoint("BOTTOMLEFT",f.speed,"TOPLEFT",0,3)
    local function SelectSpeed(rate)
        if rate then
            PCS.db.journeyReplaySpeed=rate
            RefreshSpeedControls(f)
            menu:Hide()
        end
    end
    local function StepSpeed(delta)
        local _,index=Speed()
        SelectSpeed(speeds[index+delta])
    end
    f.speedDown=Button("-",240,-598,22,function() StepSpeed(-1) end)
    f.speedUp=Button("+",312,-598,22,function() StepSpeed(1) end)
    f.speedChoices={}
    for i,speed in ipairs(speeds) do
        local rate=speed
        local b=PCS.ToolbarButton(menu,rate.."x",63,function() SelectSpeed(rate) end)
        b:SetHeight(20)
        b:SetPoint("TOPLEFT",menu,"TOPLEFT",8+(i-1)%2*67,-24-math.floor((i-1)/2)*23)
        f.speedChoices[rate]=b
    end
    Button("Refresh",893,-598,54,function() PCS.PollHistory();Rebuild(f) end)
    SetupTimeline(f,Button)
    f:SetScript("OnHide",function()
        SetPlaying(f,0)
        PCS.StopJourneyKillModels()
        PCS.HideJourneyHeatmap(f);f.heatCache=nil
        PCS.ReleaseJourneyNativeTerrain(f);PCS.ReleaseJourneyPaintedMap(f);f.detailDirty=true
        menu:Hide();f.settingsPanel:Hide();f.pinsPanel:Hide();f.trailPanel:Hide();f.artworkPanel:Hide()
        if f.eventsPanel then f.eventsPanel:Hide() end
        if f.soundsPanel then f.soundsPanel:Hide() end
        if f.fullscreenBackdrop then f.fullscreenBackdrop:Hide() end
        if PCS.StopJourneyPreviewSound then PCS.StopJourneyPreviewSound() end
        if PCS.ResetJourneySoundThrottle then PCS.ResetJourneySoundThrottle() end
        ClearPopups(f)
        f.cancelTimelineSelection()
        f.mapPan,f.replayResize,f.wheelZoom=nil,nil,nil
        f.mapViewport:SetScript("OnUpdate",nil);f.resizeGrip:SetScript("OnUpdate",nil)
    end)
    f:SetScript("OnUpdate",function(self,dt)
        local scanningSkips=PumpPlaybackSkips(self)
        local changed,recovered=PCS.PumpJourneyKillRecovery(self,dt)
        if changed then
            for _,popup in ipairs(self.popups) do
                local event=popup.event
                if event and (popup.portrait~=event.portrait or popup.name~=event[4]) then
                    popup.name,popup.portrait=event[4],event.portrait
                    SetIcon(popup.icon,popup.kind,popup.name,popup.portrait,4)
                end
            end
            if self.displayedEvent then PCS.PutUI(self.eventText,EventText(self.displayedEvent)) end
        end
        if recovered then PCS.InvalidateJourneyPins(self) end
        local advancedZoom=PCS.AdvanceJourneyMapZoom(self,dt)
        PCS.PumpJourneyPaintedMap(self,dt)
        PCS.PumpJourneyNativeTerrain(self,dt)
        UpdatePopups(self,dt)
        if (not self.playing or scanningSkips) and not advancedZoom then PCS.UpdateJourneyPins(self);PCS.UpdateJourneyTrail(self) end
        if self.playing and not scanningSkips then
            self.clock=self.clock+dt
            if self.clock>=.06 then
                local data=self.data
                local direction=self.direction
                local first,lastAt=self.rangeStart,self.rangeEnd
                if self.wrapPending then
                    Seek(self,direction==1 and first or lastAt)
                    self.nextEvent=direction==1 and self.rangeFirstEvent or self.rangeLastEvent
                    self.cursorDirection=direction
                    self.targetAt,self.clock,self.wrapPending=self.at,0,nil
                    return
                end
                local at=PlaybackTarget(self,math.min(self.clock,.5)*Speed())
                self.targetAt,self.clock=at,0
                local events=data.events
                local nextIndex=self.nextEvent
                local event=events[nextIndex]
                local function Reached(e)
                    return e and nextIndex>=self.rangeFirstEvent and nextIndex<=self.rangeLastEvent and
                        (direction==1 and e[1]<=at or direction==-1 and e[1]>=at)
                end
                local instanceSkips=self.instanceSkips
                local function SkipInstanceEvents()
                    -- Jump past groups of instance events without animating them or
                    -- spending the frame's event budget on a visit we just skipped.
                    while instanceSkips and Reached(event) do
                        local run=instanceSkips[Upper(instanceSkips,event[1])]
                        if run and event[1]<run[2] then
                            if direction==1 then
                                nextIndex=Upper(events,math.min(at,run[2]),run[2]<=at)+1
                            else
                                nextIndex=Upper(events,math.max(at,run[1]),true)
                            end
                        elseif event[7] and event[7][5]~="world" then
                            nextIndex=nextIndex+direction
                        else
                            break
                        end
                        event=events[nextIndex]
                    end
                end
                -- Leave excess events queued in traversal order, including
                -- ties at the same timestamp when running backward.
                SkipInstanceEvents()
                local last
                for _=1,8 do
                    if not Reached(event) then break end
                    last=nextIndex
                    Render(self,event[1],last,true,true)
                    if PCS.PlayJourneyEventSound then PCS.PlayJourneyEventSound(event[2]) end
                    nextIndex=nextIndex+direction
                    event=events[nextIndex]
                    SkipInstanceEvents()
                end
                self.nextEvent=nextIndex
                if last then self.lastFired=last end
                if Reached(event) then
                    self.index=last
                    Render(self,self.at,last)
                else
                    self.index=direction==1 and not instanceSkips and (last or self.index) or Upper(events,at)
                    Render(self,at,self.index)
                    if direction==1 and at>=lastAt or direction==-1 and at<=first then
                        if self.looping then self.wrapPending=true else SetPlaying(self,0) end
                    end
                end
            end
        end
    end)
    PCS.InitJourneyReplayControls(f)
    if UISpecialFrames then UISpecialFrames[#UISpecialFrames+1]="LevelTrackerJourneyReplay" end
    if PCS.SyncTheme then PCS.SyncTheme() end
    return f
end

function PCS.SetJourneyRecording(enabled)
    if PCS.db.journeyReplayRecording==enabled then return end
    PCS.PollHistory()
    PCS.db.journeyReplayRecording=enabled
    PCS.ResetJourneyRoute()
    PCS.InvalidateEventLocation()
    if window then PCS.UpdateJourneySettings(window) end
end

function PCS.OpenJourneyReplay()
    if not PCS.history then return end
    PCS.PollHistory()
    if not window then window=Create() end
    PCS.RefreshJourneyViewButtons(window)
    if PCS.db.journeyHideMap then window.mapBackground:SetColorTexture(0,0,0,1)
    else window.mapBackground:SetColorTexture(.022,.026,.034,1) end
    PCS.PutUI(window.follow.label,PCS.db.journeyReplayFollow and "Follow Player: On" or "Follow Player: Off")
    PCS.HighlightTrackerButton(window.follow,PCS.db.journeyReplayFollow==true)
    RefreshSpeedControls(window)
    PCS.UpdateJourneySettings(window)
    Rebuild(window)
    window:Show()
    if window.Raise then window:Raise() end
    if PCS.SetJourneyReplayFullscreen then
        PCS.SetJourneyReplayFullscreen(window,PCS.db.journeyReplayFullscreen==true)
    end
end

function PCS.RefreshJourneyReplay(keepPosition)
    if window and window:IsShown() then
        Rebuild(window,keepPosition)
    end
end
