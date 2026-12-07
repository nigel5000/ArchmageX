local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("LevelTracker") or _AMX
local maxLines=900
local width=9

function PCS.ResetJourneyTrail(frame)
    frame.trailCaches={}
    frame.trailCache=nil
    frame.trailDirty=true
    frame.heatCache=nil
end

local function TrailCache(frame)
    local visit=frame.instanceMap and frame.span or nil
    local key=visit or frame.mapID
    local cache=frame.trailCaches[key]
    if not cache or cache.map~=frame.mapID or cache.instanceRoute~=frame.instanceRoute then
        -- Retain the world cache and the current zone/floor only.
        for id in pairs(frame.trailCaches) do if id~=947 then frame.trailCaches[id]=nil end end
        cache={next=visit and PCS.JourneyFirstRouteBlock(frame.data.route,visit[1]) or 1,
            map=frame.mapID,instanceRoute=frame.instanceRoute,distance=0,chunks={},metric={}}
        frame.trailCaches[key]=cache
    end
    return cache
end

local function IndexBlock(frame,cache,entry)
    local c={dist=cache.distance,points={},last=entry[2]}
    local row=c.points
    PCS.VisitJourneyRouteBlock(entry,function(p)
        local a=cache.previous
        local x,y=frame.projectPin(frame,p)
        local ax,ay=cache.x,cache.y
        if not a or not p[5] or not ax or not x then cache.trailBreak=true end
        if a and p[5] and p[1]>a[1] then
            local start=cache.distance
            local leg=PCS.JourneyRouteLegYards(cache.metric,a,p) or 0
            cache.distance=start+leg
            local drawable=ax and x and (x~=ax or y~=ay)
            if drawable or leg>0 then
                if drawable then
                    c.l=math.min(c.l or ax,ax,x);c.r=math.max(c.r or ax,ax,x)
                    c.t=math.max(c.t or ay,ay,y);c.b=math.min(c.b or ay,ay,y)
                end
                local i=#row
                row[i+1],row[i+2],row[i+3],row[i+4]=a[1],p[1],ax or false,ay or false
                row[i+5],row[i+6],row[i+7],row[i+8]=drawable and x or false,drawable and y or false,start,cache.distance
                row[i+9]=cache.trailBreak or false
                if drawable then cache.trailBreak=false end
            end
        end
        cache.previous,cache.x,cache.y=p,x,y
    end)
    c.finish=cache.distance
    local first=row[1]
    c.first=first or entry[1]
    cache.chunks[#cache.chunks+1]=c
end

local function Head(chunks,at)
    local lo,hi=0,#chunks
    while lo<hi do
        local mid=math.floor((lo+hi+1)/2)
        if chunks[mid].first<=at then lo=mid else hi=mid-1 end
    end
    if lo==0 then return lo,0 end
    local c=chunks[lo]
    if at>=c.last then return lo,c.finish end
    local d=c.dist
    local row=c.points
    for i=1,#row,width do
        local a,b=row[i],row[i+1]
        if at<a then break end
        local f=math.min(1,(at-a)/(b-a))
        d=row[i+6]+(row[i+7]-row[i+6])*f
        if f<1 then break end
    end
    return lo,d
end

local blocksPerGroup,vertexWidth=8,3

local function Intersects(span,l,r,t,b)
    return span.l and span.r>=l and span.l<=r and span.t>=b and span.b<=t
end

-- An edge may represent many connected samples. Its error is the largest
-- deviation from the chord, including turns that double back past an endpoint.
local function Measure(path,first,last)
    local x0,y0,x1,y1=path[first+1],path[first+2],path[last+1],path[last+2]
    local dx,dy=x1-x0,y1-y0
    local length=dx*dx+dy*dy
    local l,r,t,b=math.min(x0,x1),math.max(x0,x1),math.max(y0,y1),math.min(y0,y1)
    local error,split=0,nil
    local middle=first+math.floor((last-first)/(2*vertexWidth))*vertexWidth
    for i=first+vertexWidth,last-vertexWidth,vertexWidth do
        local x,y=path[i+1],path[i+2]
        l,r,t,b=math.min(l,x),math.max(r,x),math.max(t,y),math.min(b,y)
        local u,v=x-x0,y-y0
        local f=length>0 and math.max(0,math.min(1,(u*dx+v*dy)/length)) or 0
        local a,c=u-f*dx,v-f*dy
        local distance=a*a+c*c
        if distance>error or distance==error and split and math.abs(i-middle)<math.abs(split-middle) then
            error,split=distance,i
        end
    end
    -- Keep refinement balanced when repeated tight turns put the worst
    -- sample right next to an endpoint.
    if split and math.min(split-first,last-split)<(last-first)/8 then split=middle end
    return {path=path,first=first,last=last,l=l,r=r,t=t,b=b,error=error,split=split}
end

local function HistoryGroup(chunks,first,last,at,cutoff)
    local spans,path={},{}
    local function Finish()
        if #path>vertexWidth then spans[#spans+1]=Measure(path,1,#path-vertexWidth+1) end
        path={}
    end
    for k=first,last do
        local row=chunks[k].points
        for i=1,#row,width do
            local start,stop,x0,y0,x1,y1,d0,d1,detached=unpack(row,i,i+width-1)
            if start>=at or d0>=cutoff then break end
            if x1 then
                local n=#path
                if n>0 and (detached or path[n-1]~=x0 or path[n]~=y0) then Finish() end
                if #path==0 then path[1],path[2],path[3]=start,x0,y0 end
                local f=math.min(1,(at-start)/(stop-start))
                if d1>cutoff then f=math.min(f,(cutoff-d0)/(d1-d0)) end
                if f<1 then stop,x1,y1=start+(stop-start)*f,x0+(x1-x0)*f,y0+(y1-y0)*f end
                n=#path
                path[n+1],path[n+2],path[n+3]=stop,x1,y1
            else
                Finish()
            end
        end
    end
    Finish()
    return spans
end

local function Push(heap,span)
    local i=#heap+1
    while i>1 do
        local parent=math.floor(i/2)
        if heap[parent].error>=span.error then break end
        heap[i],i=heap[parent],parent
    end
    heap[i]=span
end

local function Pop(heap)
    local first,n=heap[1],#heap
    local tail=heap[n]
    heap[n]=nil
    local i=1
    while 2*i<n do
        local child=2*i
        if child+1<n and heap[child+1].error>heap[child].error then child=child+1 end
        if tail.error>=heap[child].error then break end
        heap[i],i=heap[child],child
    end
    if n>1 then heap[i]=tail end
    return first
end

local function PaintHistory(data,chunks,head,at,cutoff,zoom,l,r,t,b,stroke)
    if cutoff<=0 then return end
    local roots={}
    for first=1,head,blocksPerGroup do
        local c=chunks[first]
        if c.dist>=cutoff then break end
        local last=math.min(first+blocksPerGroup-1,head)
        local tail=chunks[last]
        local complete=last-first+1==blocksPerGroup and tail.last<=at and tail.finish<cutoff
        for i=first,last do
            if Intersects(chunks[i],l,r,t,b) then
                local spans=complete and c.historySpans or HistoryGroup(chunks,first,last,at,cutoff)
                if complete then c.historySpans=spans end
                for _,span in ipairs(spans) do
                    if Intersects(span,l,r,t,b) then roots[#roots+1]=span end
                end
                break
            end
        end
    end
    -- If the viewport already exceeds the line budget before refinement,
    -- retain the largest whole pieces; never thin out individual edges.
    if #roots>maxLines then
        table.sort(roots,function(a,c)
            local sizeA,sizeC=math.max(a.r-a.l,a.t-a.b),math.max(c.r-c.l,c.t-c.b)
            if sizeA==sizeC then return a.path[a.first]<c.path[c.first] end
            return sizeA>sizeC
        end)
    end
    local tolerance=(.7/zoom)^2
    local selected,heap={},{}
    local count=math.min(#roots,maxLines)
    local function Select(span)
        selected[span]=true
        if span.error>tolerance then Push(heap,span) end
    end
    for i=1,count do Select(roots[i]) end
    while heap[1] and count<maxLines do
        local span=Pop(heap)
        if not span.left then
            span.left=Measure(span.path,span.first,span.split)
            span.right=Measure(span.path,span.split,span.last)
        end
        selected[span]=nil
        count=count-1
        if Intersects(span.left,l,r,t,b) then Select(span.left);count=count+1 end
        if Intersects(span.right,l,r,t,b) then Select(span.right);count=count+1 end
    end
    local edges={}
    local colored=count
    for span in pairs(selected) do
        local path=span.path
        edges[#edges+1]=span
        if colored<=maxLines then
            local firstColor=PCS.JourneyColorIndex(data,path[span.first])
            local lastColor=PCS.JourneyColorIndex(data,path[span.last])
            colored=colored+lastColor-firstColor
        end
    end
    table.sort(edges,function(a,c) return a.path[a.first]<c.path[c.first] end)
    for _,span in ipairs(edges) do
        local path,i,j=span.path,span.first,span.last
        stroke(path[i],path[j],path[i+1],path[i+2],path[j+1],path[j+2],true,colored>maxLines)
    end
end

local function Paint(frame,cache)
    local used,historyUsed=0,0
    if cache then
        local zoom=frame.mapZoom or 1
        local view=frame.mapViewport
        local l,r=-frame.mapOffsetX/zoom,(view:GetWidth()-frame.mapOffsetX)/zoom
        local t,b=frame.mapOffsetY/zoom,(frame.mapOffsetY-view:GetHeight())/zoom
        local margin=2/zoom
        l,r,t,b=l-margin,r+margin,t+margin,b-margin
        local at=frame.at
        local head,d=Head(cache.chunks,at)
        local db=PCS.db
        local cutoff=db.journeyLimitTrail and math.max(0,d-db.journeyTrailYards) or 0
        local keepThin=db.journeyLimitTrail and db.journeyKeepThinTrail
        local showOld=not keepThin and (not db.journeyLimitTrail or db.journeyFadeTrail)
        local seen={}
        local function Line(x0,y0,x1,y1,faint,kind)
            local history=keepThin and faint
            local index=(history and historyUsed or used)+1
            if index>maxLines or x0==x1 and y0==y1 or math.max(x0,x1)<l or math.min(x0,x1)>r or
                math.max(y0,y1)<b or math.min(y0,y1)>t then return end
            if not history then
                local a,c=math.floor(x0*zoom),math.floor(y0*zoom)
                if a==math.floor(x1*zoom) and c==math.floor(y1*zoom) then
                    local key=(a*1048576+c)*16+kind*2+(faint and 1 or 0)
                    if seen[key] then return end
                    seen[key]=true
                end
            end
            local lines=frame.routeLines
            if history then
                frame.historyRouteLines=frame.historyRouteLines or {}
                lines,historyUsed=frame.historyRouteLines,index
            else
                used=index
            end
            local line=lines[index]
            if not line then
                line=frame.map:CreateLine(nil,"OVERLAY",nil,history and 0 or 1)
                lines[index]=line
            end
            if line.faint~=faint or line.colorKind~=kind then
                line.faint,line.colorKind=faint,kind
                local color=PCS.JourneyColor(kind)
                line:SetColorTexture(color[1],color[2],color[3],faint and .26 or .82)
            end
            if line.strokeZoom~=zoom or line.strokeFaint~=faint then
                line:SetThickness((faint and .8 or 2)/zoom)
                line.strokeZoom,line.strokeFaint=zoom,faint
            end
            if line.x1~=x0 or line.y1~=y0 or line.x2~=x1 or line.y2~=y1 then
                line:SetStartPoint("TOPLEFT",frame.map,x0,y0)
                line:SetEndPoint("TOPLEFT",frame.map,x1,y1)
                line.x1,line.y1,line.x2,line.y2=x0,y0,x1,y1
            end
            if not line:IsShown() then line:Show() end
        end
        local function Stroke(start,stop,x0,y0,x1,y1,faint,simplified)
            if stop<=start or math.max(x0,x1)<l or math.min(x0,x1)>r or math.max(y0,y1)<b or math.min(y0,y1)>t then return end
            if simplified then
                local _,kind=PCS.JourneyColorIndex(frame.data,(start+stop)*.5)
                Line(x0,y0,x1,y1,faint,kind)
                return
            end
            local colors=frame.data.colors
            local index,kind=PCS.JourneyColorIndex(frame.data,start)
            local x,y=x0,y0
            local nextColor=colors[index+1]
            while nextColor and nextColor[1]<stop and (keepThin and faint and historyUsed or used)<maxLines do
                local p=(nextColor[1]-start)/(stop-start)
                local xx,yy=x0+(x1-x0)*p,y0+(y1-y0)*p
                Line(x,y,xx,yy,faint,kind)
                x,y,kind,index=xx,yy,nextColor[2],index+1
                nextColor=colors[index+1]
            end
            Line(x,y,x1,y1,faint,kind)
        end
        for k=head,1,-1 do
            if used>=maxLines then break end
            local c=cache.chunks[k]
            if not showOld and c.finish<cutoff then break end
            if c.l and c.r>=l and c.l<=r and c.t>=b and c.b<=t then
                local row=c.points
                for i=#row-width+1,1,-width do
                    local startTime,endTime,x0,y0,x1,y1,d0,d1=unpack(row,i,i+width-1)
                    if x1 and startTime<at then
                        if at<endTime then
                            local f=(at-startTime)/(endTime-startTime)
                            x1,y1,d1,endTime=x0+(x1-x0)*f,y0+(y1-y0)*f,d0+(d1-d0)*f,at
                        end
                        if d0>=cutoff then Stroke(startTime,endTime,x0,y0,x1,y1,false)
                        elseif d1<=cutoff then
                            if showOld then Stroke(startTime,endTime,x0,y0,x1,y1,true) end
                        else
                            local f=(cutoff-d0)/(d1-d0)
                            local x,y=x0+(x1-x0)*f,y0+(y1-y0)*f
                            local cutTime=startTime+(endTime-startTime)*f
                            Stroke(cutTime,endTime,x,y,x1,y1,false)
                            if showOld then Stroke(startTime,cutTime,x0,y0,x,y,true) end
                        end
                    end
                    if used>=maxLines then break end
                end
            end
        end
        if keepThin then
            PaintHistory(frame.data,cache.chunks,head,at,cutoff,zoom,l,r,t,b,Stroke)
        end
    end
    for i=used+1,frame.routeUsed do frame.routeLines[i]:Hide() end
    for i=historyUsed+1,frame.historyRouteUsed or 0 do frame.historyRouteLines[i]:Hide() end
    frame.routeUsed=used
    frame.historyRouteUsed=historyUsed
end

function PCS.UpdateJourneyTrail(frame)
    if not frame.data or not frame.at then return end
    if PCS.db.journeyHeatmap then
        if frame.routeUsed>0 or (frame.historyRouteUsed or 0)>0 then Paint(frame,nil) end
        PCS.UpdateJourneyHeatmap(frame)
        return
    end
    if (frame.heatUsed or 0)>0 then PCS.HideJourneyHeatmap(frame) end
    local cache,advanced
    if frame.hasArt and not frame.instanceAtlas and frame.map.CreateLine and #frame.data.route>0 then
        cache=TrailCache(frame)
        local route=frame.data.route
        for _=1,8 do
            local entry=route[cache.next]
            local prev=route[cache.next-1]
            if not entry or entry[1]>frame.at and (not prev or prev[2]>=frame.at) then break end
            if entry[1]>frame.at and entry[4][4]~=true then break end
            IndexBlock(frame,cache,entry)
            cache.next=cache.next+1
            advanced=true
            if entry[1]>frame.at then break end
        end
    end
    if frame.trailDirty or frame.trailCache~=cache or frame.trailAt~=frame.at or advanced then
        frame.trailDirty=false
        frame.trailCache,frame.trailAt=cache,frame.at
        Paint(frame,cache)
    end
end
