local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("LevelTracker") or _AMX
local cap = 60
PCS.levelTripCap = cap
PCS.levelTrackerRefreshRange = {.25,10,.25}
PCS.levelForecastRefreshRange = {1,60,1}
PCS.levelEndgameRefreshRange = {.25,10,.25}
PCS.levelPopoutScaleRange = {.5,1.5,.05}
local sampleLimit,paceWindow,minimumPaceTime=96,600,30
local zoomInterval=30*60
local forecast={}
local currentRevision,journeyRevision=0,0

local function Table(value) return PCS.Public(value) and type(value)=="table" end
local function Seconds(value) return PCS.Number(value) and value>=0 end
local function Level(value) return PCS.Number(value) and value>=1 and value==math.floor(value) end

local function SavedJourney(record)
    local trip=Table(record) and record.levelJourney
    if Table(trip) and PCS.Number(trip.version) and trip.version==1 and
        Table(trip.milestones) and Seconds(trip.milestones[cap]) then return trip end
end

local function FreezeMilestones(read,arrival)
    local milestones,last={},0
    for level=1,cap-1 do
        local time=read(level)
        if Seconds(time) and time>=last and time<=arrival then
            milestones[level]=time;last=time
        end
    end
    milestones[cap]=arrival
    return milestones
end

local function NativeJourney(trip)
    return trip and PCS.Public(trip.native) and trip.native==true
end

function PCS.SavedJourneyArrival(record)
    local trip=SavedJourney(record)
    if trip then return trip.milestones[cap],NativeJourney(trip) end
end

function PCS.CacheLevelJourney(history,arrival,native)
    local levels=history.levels
    local record=levels[cap]
    if not Table(record) or not Seconds(arrival) then return end
    local existing=SavedJourney(record)
    if existing and (NativeJourney(existing) or not native) then return end
    -- The leveling timeline is a bounded snapshot, separate from the time
    -- spent at cap. Only the first native confirmation can replace it.
    record.levelJourney={version=1,native=native==true,milestones=FreezeMilestones(function(level)
        local scope=levels[level]
        return Table(scope) and scope.nativeStartTotal
    end,arrival)}
end

function PCS.InitializeLevelJourney(history)
    local record=history.levels[cap]
    if not Table(record) then return end
    local saved=SavedJourney(record)
    if saved then
        local native=NativeJourney(saved)
        record.levelJourney={version=1,native=native,milestones=FreezeMilestones(function(level)
            return saved.milestones[level]
        end,saved.milestones[cap])}
        if native then record.nativeStartTotal=saved.milestones[cap] end
    else record.levelJourney=nil end
    -- Characters who reached 60 before this update can use their existing
    -- level-start report. Missing earlier milestones stay as gaps.
    if Seconds(record.nativeStartTotal) then PCS.CacheLevelJourney(history,record.nativeStartTotal,true) end
end

local function AxisStep(peak)
    -- Four easy-to-read intervals, with a one-hour minimum and headroom.
    local hours=math.max(1,peak/3600*1.06)/4
    local magnitude=10^math.floor(math.log(hours)/math.log(10))
    local scaled=hours/magnitude
    local step=scaled<=1 and 1 or scaled<=2 and 2 or scaled<=2.5 and 2.5 or scaled<=5 and 5 or 10
    return step*magnitude*3600
end

local function ActivityTrack(record,ending)
    if Table(record) and Seconds(record.elapsed) then
        return Table(record.levelActivity) and record.levelActivity or nil,ending-record.elapsed,
            Table(record.levelRestedSpans) and record.levelRestedSpans or nil
    end
end

local function AddJourneySegment(model,record,x1,y1,x2,y2)
    local spans,offset,rested=ActivityTrack(record,y2)
    local segment={x1,y1,x2,y2,spans,offset,rested}
    model.segments[#model.segments+1]=segment
    model.journeySegments[x1]=segment
end

function PCS.BuildLevelTrip(history, level, xp, maximum, useForecastCache)
    local model={milestones={},durations={},segments={},journeySegments={},timed=0,samples=0,peak=0}
    if not Level(level) and Table(history) then level=history.activeLevel end
    local levels=Table(history) and history.levels
    if not Table(levels) then levels={} end
    if Level(level) then model.level=level end
    local frozen=model.level and model.level>=cap and SavedJourney(levels[cap])
    if frozen then model.archived=true;model.finishPending=not NativeJourney(frozen) end
    local lastLevel,lastTime
    for i=1,math.min(model.level or cap,cap) do
        local record=levels[i]
        local start
        if frozen then start=frozen.milestones[i]
        elseif Table(record) then start=record.nativeStartTotal end
        -- A level-start /played timestamp is authoritative. A saved
        -- observation counter alone cannot reconstruct a missing timestamp.
        if Seconds(start) and (not lastTime or start>=lastTime) then
            model.firstLevel=model.firstLevel or i
            model.lastLevel=i;model.milestones[i]=start;model.peak=math.max(model.peak,start)
            if lastLevel==i-1 then
                AddJourneySegment(model,levels[lastLevel],lastLevel,lastTime,i,start)
                local duration=start-lastTime
                if duration>0 then
                    model.durations[lastLevel]=duration;model.timed=model.timed+1
                    if not model.fastest or duration<model.fastest then
                        model.fastest,model.fastestLevel=duration,lastLevel
                    end
                end
            end
            lastLevel,lastTime=i,start
        end
    end
    local sum=0
    for i=cap-1,1,-1 do
        if model.durations[i] then
            sum=sum+model.durations[i];model.samples=model.samples+1
            if model.samples==5 then break end
        end
    end
    if model.samples>0 then model.pace=sum/model.samples end

    if model.level then
        local record=levels[model.level]
        local start=model.milestones[model.level]
        -- At cap, the plotted finish stays at the time level 60 was reached.
        -- The separate total/at-level readouts can keep counting afterward.
        if model.level>cap and Table(record) and Seconds(record.nativeStartTotal) then start=record.nativeStartTotal end
        if Table(record) and Seconds(record.played) then
            model.atLevel=record.played;model.partial=(PCS.Public(record.partialTime) and record.partialTime==true) or start==nil
            if start~=nil then model.total=start+record.played end
        end
        if model.level>=cap then
            model.finish=model.milestones[cap]
            if model.finish~=nil then
                model.live={x=cap,time=model.finish}
                if model.milestones[cap-1] then
                    local spans,offset=ActivityTrack(levels[cap-1],model.finish)
                    if spans then model.live.activity=PCS.LevelActivityAt(spans,model.finish-offset) end
                end
            end
        else
            if Seconds(xp) and Seconds(maximum) and maximum>0 and xp<=maximum then
                model.fraction=math.min(.999999,xp/maximum)
                model.xpRemaining=maximum-xp
            end
            if model.total and start~=nil then
                local x=model.level+(model.fraction or 0)
                local activity
                if history==PCS.history and level==history.activeLevel then activity=PCS.ActiveLevelActivity()
                else
                    local spans,offset=ActivityTrack(record,model.total)
                    if spans then activity=PCS.LevelActivityAt(spans,model.total-offset) end
                end
                model.live={x=x,time=model.total,activity=activity}
                model.peak=math.max(model.peak,model.total)
                if x>model.level or model.total>start then
                    AddJourneySegment(model,record,model.level,start,x,model.total)
                end
                if model.fraction and model.samples>=3 then
                    local ending
                    if useForecastCache then
                        if forecast.history==history and forecast.level==level then ending=forecast.journeyEnd end
                    else ending=model.total+(cap-x)*model.pace end
                    if Seconds(ending) and ending>model.total then
                        model.remaining=ending-model.total;model.projection=ending
                        model.peak=math.max(model.peak,ending)
                    end
                end
            end
            local rate=Table(record) and record.xpRate
            if Table(rate) and Seconds(rate.sampleXP) and Seconds(rate.sampleElapsed) and rate.sampleXP>0 and rate.sampleElapsed>0 then
                local perHour=rate.sampleXP/math.max(1,rate.sampleElapsed)*3600
                if PCS.Number(perHour) then
                    model.xpHour=perHour
                    if model.xpRemaining then model.nextLevel=model.xpRemaining/perHour*3600 end
                end
            end
        end
    end
    model.step=AxisStep(model.peak);model.limit=model.step*4
    return model
end

function PCS.LevelTripSnapshot()
    local history=PCS.history
    local current=PCS.Read(UnitLevel,"player")
    local level=Table(history) and history.activeLevel
    if Level(current) and (not Level(level) or current>level) then level=current end
    local xp,maximum
    if Level(level) and current==level and level<cap then
        xp,maximum=PCS.Read(UnitXP,"player"),PCS.Read(UnitXPMax,"player")
    end
    return PCS.BuildLevelTrip(history,level,xp,maximum,true)
end

function PCS.EndgameTimelineSnapshot(preview)
    local history=PCS.history
    local level=history.activeLevel
    local record=history.levels[level]
    local at=record and Seconds(record.played) and record.played or 0
    local elapsed=record and Seconds(record.elapsed) and record.elapsed or 0
    local finish,confirmed
    if not preview then finish,confirmed=PCS.SavedJourneyArrival(record) end
    local trackHeight=.54
    return {mode="endgame",level=level,preview=preview,limit=1,trackHeight=trackHeight,
        atLevel=at,xLimit=at,defaultSpan=1800,observed=math.min(elapsed,at),
        activityOffset=at-elapsed,activitySpans=record and (preview and record.levelActivity or not preview and record.levelEndgameActivity),
        restedSpans=preview and record and record.levelRestedSpans,
        finish=finish,finishConfirmed=confirmed,live={x=at,time=trackHeight,activity=PCS.ActiveLevelActivity()}}
end

local function XP(xp,maximum)
    return Seconds(xp) and Seconds(maximum) and maximum>0 and xp<=maximum
end

local function CleanLevelProgress(saved,level,elapsed)
    if not Table(saved) or not Level(level) or level>=cap or not PCS.Number(saved.level) or saved.level~=level or
        not Seconds(elapsed) or not XP(0,saved.maximum) or not Table(saved.points) then
        return
    end
    local clean,lastTime,lastXP={},-1,-1
    for i=1,math.min(sampleLimit,#saved.points) do
        local point=saved.points[i]
        if Table(point) and Seconds(point[1]) and XP(point[2],saved.maximum) and
            point[1]<=elapsed and point[1]>lastTime and point[2]>=lastXP then
            lastTime,lastXP=point[1],point[2]
            clean[#clean+1]={lastTime,lastXP}
        end
    end
    if #clean>0 then
        return {level=level,maximum=saved.maximum,points=clean,
            compacted=PCS.Public(saved.compacted) and saved.compacted==true}
    end
end

function PCS.InitializeLevelProgress(history,level,elapsed)
    history.levelProgress=CleanLevelProgress(history.levelProgress,level,elapsed)
end

function PCS.CleanArchivedLevelProgress(record,level)
    local saved=record.levelProgress
    if saved==nil then return end
    local trip=CleanLevelProgress(saved,level,record.elapsed)
    if trip then trip.finished=PCS.Public(saved.finished) and saved.finished==true end
    record.levelProgress=trip
end

function PCS.ArchiveLevelProgress(history,record,finished)
    local trip=history.levelProgress
    if trip and record and trip.level==record.level and (not record.levelProgress or finished) then
        -- Move the bounded samples to the completed record. Keep completion
        -- separate so a subsequent native /played correction can place the
        -- final XP award at the authoritative time without changing samples.
        trip.finished=finished==true
        record.levelProgress=trip
    end
end

local function CompactProgress(points)
    local middle=math.floor(sampleLimit/2)
    local keep=math.floor(middle/2)+2
    if #points<middle or keep>=middle then return end
    -- Keep the initial sample (1), the first gain (2), the boundary sample
    -- (middle), and the recent tail (middle+1..#points). Prune interior
    -- older samples by smallest step-chart L1 area error so repeated
    -- compactions never bulldoze a trailing bucket into a multi-minute gap.
    local count=middle
    while count>keep do
        local best,bestError=3,nil
        for i=3,count-1 do
            local err=(points[i+1][1]-points[i][1])*(points[i][2]-points[i-1][2])
            if not bestError or err<bestError then best,bestError=i,err end
        end
        for i=best,count-1 do points[i]=points[i+1] end
        count=count-1
    end
    local write=count+1
    for read=middle+1,#points do points[write]=points[read];write=write+1 end
    for i=#points,write,-1 do points[i]=nil end
end

function PCS.ObserveLevelProgress(history,level,elapsed,xp,maximum)
    if not Level(level) or level>=cap or not Seconds(elapsed) or not XP(xp,maximum) then return end
    local trip=history.levelProgress
    local points=trip and trip.points
    local last=points and points[#points]
    if not last or trip.level~=level or trip.maximum~=maximum or elapsed<last[1] or xp<last[2] then
        -- Start from what was actually observed, including on a mid-level install.
        history.levelProgress={level=level,maximum=maximum,points={{elapsed,xp}}};return
    end
    if xp==last[2] then return end
    if elapsed==last[1] then last[2]=xp;return end
    if #points>=sampleLimit then
        CompactProgress(points)
        trip.compacted=true
    end
    points[#points+1]={elapsed,xp}
end

local timeSteps={1,2,5,10,15,30,60,120,180,300,450,600,900,1200,1800,2700,3600,5400,7200,10800,14400,21600,43200,86400}
function PCS.LevelTrackerTimeStep(required)
    for _,value in ipairs(timeSteps) do if value>=required then return value end end
    return math.ceil(required/86400)*86400
end

local function TimeTicks(limit)
    local step=PCS.LevelTrackerTimeStep(limit/4)
    local ticks={0}
    -- Use readable interior ticks without rounding the right edge up. Skip
    -- a tick too close to the finish label, especially in the popout.
    for at=step,limit*.83,step do ticks[#ticks+1]=at end
    ticks[#ticks+1]=limit
    return ticks
end

local function PointIndexAt(points,at)
    local low,high=1,#points
    while low<=high do
        local mid=math.floor((low+high)/2)
        if points[mid][1]<=at then low=mid+1 else high=mid-1 end
    end
    return high
end

local function PointAt(points,at)
    return points[PointIndexAt(points,at)]
end

local restoredStepCache=setmetatable({},{__mode="k"})

local function RestoreProgressSteps(record,trip)
    local points=trip and trip.points
    local log=record and record.levelXPAwards
    local stride=PCS.levelXPStride
    if not trip or not trip.compacted or not points or #points<2 or not Table(log) or not stride then return points end
    local last=points[#points]
    local cached=restoredStepCache[record]
    if cached and cached.points==points and cached.pointCount==#points
        and cached.lastAt==last[1] and cached.lastXP==last[2]
        and cached.maximum==trip.maximum and cached.log==log and cached.logLen==#log
        and cached.rev==PCS.levelXPRevision then
        return cached.result,cached.recovered
    end
    local firstAt,lastAt=points[1][1],last[1]
    local span=lastAt-firstAt
    if span<=0 then return points end
    local buckets={}
    -- The award log stores measured progress after each award. Only add
    -- observations that fit between saved checkpoints. The log's centisecond
    -- timestamps can differ slightly from the original sample timestamps.
    for i=1,#log-stride+1,stride do
        local at,fraction=log[i],log[i+1]
        if Seconds(at) and at>firstAt and at<lastAt and Seconds(fraction) and fraction<=1 then
            local index=PointIndexAt(points,at)
            local before,after=points[index],points[index+1]
            local xp=math.floor(fraction*trip.maximum+.5)
            if before and after and at>before[1]+.006 and at<after[1]-.006
                and xp>before[2] and xp<=after[2] then
                local bucket=math.min(sampleLimit,math.floor((at-firstAt)/span*sampleLimit)+1)
                local current=buckets[bucket]
                if not current or at<current[1] or (at==current[1] and xp>current[2]) then
                    buckets[bucket]={at,xp}
                end
            end
        end
    end
    local merged,index,recovered={},1,0
    for i=1,sampleLimit do
        local point=buckets[i]
        if point then
            while index<=#points and points[index][1]<point[1] do
                merged[#merged+1]=points[index];index=index+1
            end
            if point[2]>merged[#merged][2] then
                merged[#merged+1]=point;recovered=recovered+1
            end
        end
    end
    local result,recCount=points,nil
    if recovered>0 then
        for i=index,#points do merged[#merged+1]=points[i] end
        result,recCount=merged,recovered
    end
    restoredStepCache[record]={
        points=points,pointCount=#points,lastAt=last[1],lastXP=last[2],
        maximum=trip.maximum,log=log,logLen=#log,rev=PCS.levelXPRevision,
        result=result,recovered=recCount,
    }
    return result,recCount
end

local function ProgressAt(points,at)
    if #points==0 then return end
    local start=points[1][1]
    local point=PointAt(points,at)
    if not point then return end
    local from=math.max(start,at-paceWindow)
    local window=at-from
    local rate
    if window>=minimumPaceTime then rate=(point[2]-PointAt(points,from)[2])*3600/window end
    return point[2],rate,window
end

function PCS.LevelProgressAt(model,at) return ProgressAt(model.points,at) end

local function XPEnd(at,xp,maximum,pace)
    if not Seconds(pace) or pace<=0 or xp>=maximum then return end
    local ending=at+(maximum-xp)*3600/pace
    if Seconds(ending) and ending>at then return ending end
end

function PCS.LevelForecastRevision(mode)
    return mode=="current" and currentRevision or journeyRevision
end

function PCS.PollLevelForecasts(force)
    local history=PCS.history
    if not history then return end
    local level=history.activeLevel
    if forecast.history~=history or forecast.level~=level then
        forecast={history=history,level=level}
        currentRevision,journeyRevision=currentRevision+1,journeyRevision+1
    end
    if not Level(level) or level>=cap then return end
    local record=history.levels[level]
    local now=PCS.Read(GetTime)
    if not record or not Seconds(now) then return end
    local interval=PCS.db.levelForecastRefresh
    local trip=history.levelProgress
    local points=trip and trip.points
    local last=points and points[#points]
    local changedTrip=forecast.trip~=trip
    local seed=not forecast.currentEnd and last and last[2]~=forecast.currentSample and last[2]>points[1][2] and
        record.elapsed-points[1][1]>=minimumPaceTime
    if force or changedTrip or seed or not forecast.currentAt or now>=forecast.currentAt then
        local xp,maximum=PCS.LevelProgressXP(level)
        local ending
        if last and XP(xp,maximum) and maximum==trip.maximum and xp==last[2] then
            local samples=RestoreProgressSteps(record,trip)
            local _,pace=ProgressAt(samples,record.elapsed)
            ending=XPEnd(record.elapsed,xp,maximum,pace)
        end
        if forecast.currentEnd~=ending or changedTrip then currentRevision=currentRevision+1 end
        -- Store the deadline in observed seconds. A /played correction can
        -- shift the time axis without changing the underlying prediction.
        forecast.trip,forecast.currentEnd,forecast.currentSample,forecast.currentAt=trip,ending,last and last[2],now+interval
    end
    local start=Seconds(record.nativeStartTotal) and record.nativeStartTotal or nil
    if force or not forecast.journeyAt or now>=forecast.journeyAt or (not forecast.journeyEnd and start~=forecast.journeyStart) then
        local xp,maximum=PCS.LevelProgressXP(level)
        local ending=PCS.BuildLevelTrip(history,level,xp,maximum).projection
        if forecast.journeyEnd~=ending then journeyRevision=journeyRevision+1 end
        forecast.journeyEnd,forecast.journeyStart,forecast.journeyAt=ending,start,now+interval
    end
end

local function AppendStep(points,segments,at,xp,maximum)
    local previous=points[#points]
    if previous then
        local before,after=previous[2]/maximum,xp/maximum
        if at>previous[1] then segments[#segments+1]={previous[1],before,at,before} end
        if before~=after then segments[#segments+1]={at,before,at,after} end
    end
    points[#points+1]={at,xp}
end

local function BuildXPTrip(record,level,trip,xp,maximum,archived,useForecastCache,zoom)
    local model={mode="current",level=level,points={},segments={},limit=1,archived=archived}
    local played=Table(record) and record.played
    local elapsed=Table(record) and record.elapsed
    if Seconds(played) then model.atLevel=played;model.partial=PCS.Public(record.partialTime) and record.partialTime==true end
    model.atCap=Level(level) and level>=cap
    if not model.atCap and Table(trip) and trip.level==level and model.atLevel and Seconds(elapsed) and #trip.points>0 then
        local offset=played-elapsed
        model.activitySpans,model.activityOffset,model.restedSpans=ActivityTrack(record,played)
        local last=trip.points[#trip.points]
        model.maximum=trip.maximum;model.compacted=trip.compacted
        model.liveKnown=not archived and XP(xp,maximum) and maximum==trip.maximum and xp==last[2]
        model.finished=archived and trip.finished==true
        local points,segments=model.points,model.segments
        local samples,recovered=RestoreProgressSteps(record,trip)
        model.recoveredSteps=recovered
        for _,point in ipairs(samples) do
            AppendStep(points,segments,math.max(0,point[1]+offset),point[2],trip.maximum)
        end
        local lastAt=points[#points][1]
        local at=model.liveKnown and math.max(played,lastAt) or lastAt
        local fraction=last[2]/trip.maximum
        if model.finished then
            at=math.max(played,lastAt)
            if at>lastAt or last[2]<trip.maximum then AppendStep(points,segments,at,trip.maximum,trip.maximum) end
            fraction=1
        end
        local activity
        if model.liveKnown and useForecastCache then activity=PCS.ActiveLevelActivity()
        else activity=PCS.LevelActivityAt(model.activitySpans,at-offset) end
        model.live={x=at,time=fraction,activity=activity}
        if archived then
            model.fraction=fraction
            model.gained=points[#points][2]-points[1][2]
            model.observed=math.max(0,at-points[1][1])
            if model.observed>0 then model.average=model.gained*3600/model.observed end
        end
        if model.liveKnown then
            if at>lastAt then segments[#segments+1]={lastAt,fraction,at,fraction} end
            model.fraction=fraction
            model.xp,model.xpRemaining=xp,maximum-xp
            model.gained=xp-points[1][2]
            model.observed=math.max(0,at-points[1][1])
            local _,pace,window=PCS.LevelProgressAt(model,at)
            model.xpHour,model.paceTime=pace,window
            if model.observed>=minimumPaceTime then model.average=model.gained*3600/model.observed end
            local ending
            if useForecastCache then
                if forecast.level==level and forecast.trip==trip and forecast.currentEnd and model.xpRemaining>0 then
                    ending=forecast.currentEnd+offset
                end
            else ending=XPEnd(at,xp,maximum,pace) end
            if Seconds(ending) and ending>at then
                model.finishAt=ending;model.nextLevel=ending-at
            end
        end
    end
    -- Zoom caps the forecast's range without hiding any recorded playtime.
    -- Without a forecast, the graph still fits its observed endpoint.
    local ending=model.finishAt or (model.live and model.live.x) or model.atLevel
    local latest=PCS.LastLevelMilestoneAt(record)
    if latest and (not ending or latest>ending) then ending=latest end
    if zoom and model.finishAt then
        local nextSection=(math.floor(model.live.x/zoomInterval)+1)*zoomInterval
        ending=math.min(ending,nextSection)
    end
    model.xLimit=ending and ending>0 and ending or 1
    model.xTicks=TimeTicks(model.xLimit)
    return model
end

function PCS.BuildCurrentLevelTrip(history,level,xp,maximum,useForecastCache,zoom)
    return BuildXPTrip(history.levels[level],level,history.levelProgress,xp,maximum,false,useForecastCache,zoom)
end

function PCS.BuildArchivedLevelTrip(record)
    return BuildXPTrip(record,record and record.level,record and record.levelProgress,nil,nil,true)
end

function PCS.CurrentLevelTripSnapshot()
    local history=PCS.history
    local level=history.activeLevel
    local xp,maximum=PCS.LevelProgressXP(level)
    return PCS.BuildCurrentLevelTrip(history,level,xp,maximum,true,PCS.db.levelTrackerZoom)
end
