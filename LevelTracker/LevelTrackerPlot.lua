local _,PCS=...
local C=PCS.UI.C
local muted,projected=C.muted,{.63,.72,.75}
local activities,restedColors={},{}
for i,activity in ipairs(PCS.levelActivityTypes) do activities[i]=activity.color end
local green=activities[PCS.levelActivityOrder[1]]
local unknownActivity={.31,.38,.42}
for _,color in ipairs(activities) do restedColors[color]={color[1],color[2],color[3],.22} end
restedColors[unknownActivity]={unknownActivity[1],unknownActivity[2],unknownActivity[3],.22}
local cap=PCS.levelTripCap
local dotPath="Interface\\AddOns\\LevelTracker\\LevelTrackerDot.tga"
local levelTicks={1,10,20,30,40,50,60}

local function TintLabel(text,color)
    local function Byte(v) return math.floor(v*255+.5) end
    return string.format("|cff%02x%02x%02x%s|r",Byte(color[1]),Byte(color[2]),Byte(color[3]),text)
end

local activityLabels={}
for _,i in ipairs(PCS.levelActivityOrder) do
    activityLabels[#activityLabels+1]=TintLabel(PCS.levelActivityTypes[i].label,activities[i])
end
local activityKey=table.concat(activityLabels,"  ")

local function Label(parent,text,size,x,y,width,color,justify)
    local fs=PCS.UIFont(parent,text,size)
    fs:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y);fs:SetSize(width,size+7)
    fs:SetWordWrap(false);fs:SetJustifyH(justify or "LEFT")
    if fs.SetNonSpaceWrap then fs:SetNonSpaceWrap(false) end
    if color then fs:SetTextColor(unpack(color)) end
    return fs
end
PCS.LevelTrackerLabel=Label

local function Solid(parent,layer,r,g,b,a,sublevel)
    local t=parent:CreateTexture(nil,layer,nil,sublevel)
    t:SetColorTexture(r,g,b,a)
    return t
end

local function Rect(region,parent,x,y,w,h)
    if region.tripX~=x or region.tripY~=y then
        region:ClearAllPoints();region:SetPoint("BOTTOMLEFT",parent,"BOTTOMLEFT",x,y)
        region.tripX,region.tripY=x,y
    end
    if region.tripW~=w or region.tripH~=h then
        region:SetSize(w,h);region.tripW,region.tripH=w,h
    end
    if not region:IsShown() then region:Show() end
end

local function HideTail(pool,used)
    for i=used+1,#pool do if pool[i]:IsShown() then pool[i]:Hide() end end
end

local function Hours(seconds)
    return string.format("%.2f",seconds/3600):gsub("0+$",""):gsub("%.$","")
end

local function TimeTick(seconds,limit,edge)
    seconds=math.floor(seconds+.5)
    if seconds==0 then return limit<60 and "0s" or "0m" end
    local hours,minutes=math.floor(seconds/3600),math.floor(seconds/60)%60
    if hours>0 then
        local label=hours.."h"..(minutes>0 and " "..minutes.."m" or "")
        if edge and seconds%60>0 then label=label.." "..(seconds%60).."s" end
        return label
    end
    if seconds%60==0 then return minutes.."m" end
    return minutes>0 and minutes..":"..string.format("%02d",seconds%60) or seconds.."s"
end

local function Duration(seconds)
    if not PCS.Number(seconds) or seconds<0 then return "--" end
    seconds=math.floor(seconds)
    if seconds>=3600 then return string.format("%dh %02dm",math.floor(seconds/3600),math.floor(seconds/60)%60) end
    if seconds>=60 then return string.format("%dm %02ds",math.floor(seconds/60),seconds%60) end
    return seconds.."s"
end
PCS.LevelTrackerDuration=Duration

local function CloseActivityTip(legend)
    legend.hovered=false
    local tip=GameTooltip
    if tip and PCS.Read(tip.IsForbidden,tip)==false and PCS.Read(tip.GetOwner,tip)==legend then tip:Hide() end
end

local function ShowActivityTip(legend,entered)
    local tip,model=GameTooltip,legend.plot.model
    if not model or not PCS.history or not PCS.Number(model.level) or not tip or PCS.Read(tip.IsForbidden,tip)~=false then return end
    if not entered and (not tip:IsShown() or PCS.Read(tip.GetOwner,tip)~=legend) then return end
    local timeline=model.mode=="endgame"
    local journey=model.mode~="current" and not timeline
    local title=journey and "Activity Time: 1-60" or timeline and not model.preview and "Activity Time: Endgame" or "Activity Time: Level "..model.level
    local estimated,flightEstimate=PCS.LevelActivityTotals(model.level,journey,legend.totals)
    local changed=entered or legend.tipTitle~=title or legend.estimated~=estimated or legend.flightEstimate~=flightEstimate
    local world,flight=PCS.levelActivityOrder[1],PCS.levelActivityOrder[5]
    for _,kind in ipairs(PCS.levelActivityOrder) do
        local value=((estimated and kind==world or flightEstimate and kind==flight) and "~" or "")..Duration(legend.totals[kind])
        if legend.values[kind]~=value then legend.values[kind]=value;changed=true end
    end
    if not changed then return end
    legend.tipTitle,legend.estimated,legend.flightEstimate=title,estimated,flightEstimate
    if entered then tip:SetOwner(legend,"ANCHOR_TOP") else tip:ClearLines() end
    tip:SetText(title,1,1,1)
    for _,kind in ipairs(PCS.levelActivityOrder) do
        local activity=PCS.levelActivityTypes[kind]
        local c=activity.color
        tip:AddDoubleLine(activity.label,legend.values[kind],c[1],c[2],c[3],.94,.96,.96)
    end
    if estimated then tip:AddLine("~ World time includes an earlier estimate.",unpack(muted)) end
    if flightEstimate then tip:AddLine("~ Older flights use up to 90 seconds of recorded time.",unpack(muted)) end
    tip:Show()
end

local function CreateActivityHover(plot,axisSize)
    local chart=plot.chart
    local legend=CreateFrame("Frame",nil,chart)
    legend.plot,legend.totals,legend.values=plot,{},{}
    local width=PCS.Read(chart.activityKey.GetStringWidth,chart.activityKey)
    if not PCS.Number(width) or width<=0 then width=210 end
    legend:SetPoint("RIGHT",chart.activityKey,"RIGHT",2,0)
    legend:SetSize(math.min(width,238)+4,axisSize+7)
    if legend.EnableMouseMotion then legend:EnableMouseMotion(true) else legend:EnableMouse(true) end
    legend:SetScript("OnEnter",function(self) self.hovered=true;ShowActivityTip(self,true) end)
    legend:SetScript("OnLeave",CloseActivityTip)
    legend:SetScript("OnHide",CloseActivityTip)
    legend:Hide()
    return legend
end

local function Clamp(value,low,high) return math.max(low,math.min(high,value)) end

local function MinSpan(plot)
    local span=plot.xMax-plot.xMin
    if plot.model.mode=="endgame" then return math.min(span,15) end
    return math.min(span,math.max(plot.model.mode=="current" and 5 or 1,span/64))
end

local function SyncViewport(plot,model)
    local current=model.mode=="current"
    local timeline=model.mode=="endgame"
    local key=timeline and ((model.preview and "preview:" or "endgame:")..tostring(model.level)) or
        current and ("level:"..tostring(model.level)) or "journey"
    if model.archived then key=key..":saved" end
    if key~=plot.viewKey then
        plot.viewKey,plot.viewport,plot.pan=key,nil,nil
    end
    if timeline then
        plot.xMin,plot.xMax=math.min(0,model.atLevel-model.defaultSpan),model.atLevel
        local full=plot.xMax-plot.xMin
        local view=plot.viewport
        if view then
            view.width=Clamp(view.width,MinSpan(plot),full)
            view.start=Clamp(view.follow and plot.xMax-view.width or view.start,plot.xMin,plot.xMax-view.width)
        end
        plot.xSpan=view and view.width or math.min(full,model.defaultSpan)
        plot.xLow=view and view.start or plot.xMax-plot.xSpan
        plot.xHigh=(not view or view.follow) and plot.xMax or plot.xLow+plot.xSpan
        return
    end
    plot.xMin,plot.xMax=current and 0 or 1,current and model.xLimit or cap
    local span=plot.xMax-plot.xMin
    local view=plot.viewport
    if view then
        view.width=Clamp(view.width,MinSpan(plot),span)
        if view.width>=span*(1-1e-9) then plot.viewport,view=nil,nil
        else view.start=Clamp(view.start,plot.xMin,plot.xMax-view.width) end
    end
    plot.xLow,plot.xSpan=view and view.start or plot.xMin,view and view.width or span
    plot.xHigh=plot.xLow+plot.xSpan
end

local function X(plot,value)
    return (value-plot.xLow)/plot.xSpan*plot.w
end

function PCS.LevelTrackerVisibleX(plot,value)
    if value<plot.xLow-1e-7 or value>plot.xHigh+1e-7 then return end
    return Clamp(X(plot,value),0,plot.w)
end

local function ViewTicks(plot,model)
    local timeline=model.mode=="endgame"
    local current=model.mode=="current" or timeline
    if not plot.viewport and not timeline then return current and model.xTicks or levelTicks end
    local low,high,span=plot.xLow,plot.xHigh,plot.xSpan
    local ticks={}
    if current then
        local step=PCS.LevelTrackerTimeStep(span/5)
        if not timeline or low>=0 then ticks[1]=low end
        local start=math.ceil((low+span*.13)/step)*step
        for at=timeline and math.max(0,start) or start,high-span*.16,step do ticks[#ticks+1]=at end
        ticks[#ticks+1]=high
    else
        local rough=span/5
        local step=rough<=1 and 1 or rough<=2 and 2 or rough<=5 and 5 or 10
        for level=math.ceil((low-1e-7)/step)*step,high+1e-7,step do ticks[#ticks+1]=level end
    end
    return ticks
end
local function Y(plot,model,value) return value/model.limit*plot.h end

local function ProjectedXP(model,at)
    local live=model.live
    return math.min(1,live.time+(1-live.time)*(at-live.x)/(model.finishAt-live.x))
end

local function DrawLine(plot,pool,index,thickness,color,layer,x1,y1,x2,y2)
    if not plot.CreateLine or (x1==x2 and y1==y2) then return end
    local line=pool[index]
    if not line then
        line=plot:CreateLine(nil,"ARTWORK",nil,layer);pool[index]=line
    end
    if line.tripThickness~=thickness then line:SetThickness(thickness);line.tripThickness=thickness end
    if line.tripColor~=color then line:SetColorTexture(unpack(color));line.tripColor=color end
    if line.tripX~=x1 or line.tripY~=y1 or line.tripX2~=x2 or line.tripY2~=y2 then
        line:SetStartPoint("BOTTOMLEFT",plot,x1,y1);line:SetEndPoint("BOTTOMLEFT",plot,x2,y2)
        line.tripX,line.tripY,line.tripX2,line.tripY2=x1,y1,x2,y2
    end
    if not line:IsShown() then line:Show() end
    return true
end

local function Area(plot,index,x,width,height,color)
    local t=plot.area[index]
    if not t then
        t=plot:CreateTexture(nil,"ARTWORK",nil,0);plot.area[index]=t
    end
    if t.tripColor~=color then
        if type(CreateColor)=="function" and t.SetGradient then
            local pair=plot.gradients[color]
            if not pair then
                pair={CreateColor(color[1],color[2],color[3],.025),CreateColor(color[1],color[2],color[3],.24)}
                plot.gradients[color]=pair
            end
            t:SetColorTexture(1,1,1,1);t:SetGradient("VERTICAL",pair[1],pair[2])
        else
            t:SetColorTexture(color[1],color[2],color[3],.16)
        end
        t.tripColor=color
    end
    Rect(t,plot,x,0,width,math.max(.01,height))
    return t
end

local function Shade(plot,used,x1,y1,x2,y2,color)
    local width,peak=x2-x1,math.max(y1,y2)
    if width<=0 or peak<=0 then return used end
    local t=Area(plot,used+1,x1,width,peak,color)
    if t.SetVertexOffset and PCS.Number(UPPER_LEFT_VERTEX) and PCS.Number(UPPER_RIGHT_VERTEX) then
        if t.tripLeft~=y1-peak then t:SetVertexOffset(UPPER_LEFT_VERTEX,0,y1-peak);t.tripLeft=y1-peak end
        if t.tripRight~=y2-peak then t:SetVertexOffset(UPPER_RIGHT_VERTEX,0,y2-peak);t.tripRight=y2-peak end
        return used+1
    end
    local slices=y1==y2 and 1 or math.min(4,math.max(1,math.ceil(width/3)))
    for i=1,slices do
        local fraction=(i-.5)/slices
        Area(plot,used+i,x1+width*(i-1)/slices,width/slices,y1+(y2-y1)*fraction,color)
    end
    return used+slices
end

local function ClipX(plot,x1,y1,x2,y2)
    if x1>plot.w or x2<0 then return end
    if x1>=0 and x2<=plot.w then return x1,y1,x2,y2 end
    local dx=x2-x1
    if dx==0 then return end
    local dy=y2-y1
    local a,b=math.max(0,-x1/dx),math.min(1,(plot.w-x1)/dx)
    return Clamp(x1+dx*a,0,plot.w),y1+dy*a,Clamp(x1+dx*b,0,plot.w),y1+dy*b
end

local function Trace(plot,actual,area,x1,y1,x2,y2,color)
    x1,y1,x2,y2=ClipX(plot,x1,y1,x2,y2)
    if not x1 then return actual,area end
    area=Shade(plot,area,x1,y1,x2,y2,color)
    if DrawLine(plot,plot.actual,actual+1,plot.compact and 1.7 or 2.4,color,3,x1,y1,x2,y2) then actual=actual+1 end
    return actual,area
end

local function RestedTrace(plot,spans,offset,t1,t2,x1,y1,x2,y2,color)
    if not spans then return end
    local glow=restedColors[color]
    local dx,dy=x2-x1,y2-y1
    local function Glow(a,b)
        local ax,ay,bx,by=ClipX(plot,x1+a*dx,y1+a*dy,x1+b*dx,y1+b*dy)
        if ax and DrawLine(plot,plot.restedLines,plot.restedUsed+1,plot.compact and 4.6 or 6.5,glow,1,ax,ay,bx,by) then
            plot.restedUsed=plot.restedUsed+1
        end
    end
    if t1==t2 then
        if PCS.LevelActivityAt(spans,t1-offset) then Glow(0,1) end
        return
    end
    local duration=t2-t1
    local first,last=PCS.VisibleLevelActivityRange(spans,t1-offset,t2-offset)
    if last-first>=256 then
        local cells=math.min(256,math.max(1,math.ceil(math.max(dx,dy))))
        local start
        for i=0,cells-1 do
            local resting=PCS.LevelActivityAt(spans,t1+duration*(i+.5)/cells-offset)
            if resting then start=start or i
            elseif start then Glow(start/cells,i/cells);start=nil end
        end
        if start then Glow(start/cells,1) end
    else
        for i=first,last do
            local span=spans[i]
            Glow(math.max(0,(span[1]+offset-t1)/duration),math.min(1,(span[2]+offset-t1)/duration))
        end
    end
end

local function TraceSegment(plot,model,segment,showActivity,actual,area)
    local x1,x2=X(plot,segment[1]),X(plot,segment[3])
    if x1>plot.w or x2<0 then return actual,area end
    local y1,y2=Y(plot,model,segment[2]),Y(plot,model,segment[4])
    local spans,offset,t1,t2,rested
    if model.mode=="current" then
        spans,offset,t1,t2=model.activitySpans,model.activityOffset,segment[1],segment[3]
        rested=plot.restedGlowEnabled and model.restedSpans
    else
        spans,offset,t1,t2=segment[5],segment[6],segment[2],segment[4]
        rested=plot.restedGlowEnabled and segment[7]
    end
    if not showActivity or not spans then
        RestedTrace(plot,rested,offset,t1,t2,x1,y1,x2,y2,green)
        return Trace(plot,actual,area,x1,y1,x2,y2,green)
    end
    if t1==t2 then
        local kind
        if model.mode=="current" and model.live and t1==model.live.x then kind=model.live.activity
        else kind=PCS.LevelActivityAt(spans,t1-offset) end
        local color=activities[kind] or green
        RestedTrace(plot,rested,offset,t1,t2,x1,y1,x2,y2,color)
        return Trace(plot,actual,area,x1,y1,x2,y2,color)
    end
    local dx,dy,spanTime=x2-x1,y2-y1,t2-t1
    local size=math.max(dx,dy)
    local function Draw(a,b,color)
        local ax,ay,bx,by=x1+a*dx,y1+a*dy,x1+b*dx,y1+b*dy
        actual,area=Trace(plot,actual,area,ax,ay,bx,by,color)
        RestedTrace(plot,rested,offset,t1+a*spanTime,t1+b*spanTime,ax,ay,bx,by,color)
    end
    local first,last=PCS.VisibleLevelActivityRange(spans,t1-offset,t2-offset)
    if last-first>=512 then
        local cells=math.min(256,math.max(1,math.ceil(size)))
        local start,prior=0,nil
        for i=0,cells-1 do
            local color=activities[PCS.LevelActivityAt(spans,t1+spanTime*(i+.5)/cells-offset)] or green
            if color~=prior then
                if prior then Draw(start/cells,i/cells,prior) end
                start,prior=i,color
            end
        end
        if prior then Draw(start/cells,1,prior) end
        return actual,area
    end
    local cursor=0
    for i=first,last do
        local span=spans[i]
        local first=span[1]+offset
        if first>=t2 then break end
        local a,b=math.max(0,(first-t1)/spanTime),math.min(1,(span[2]+offset-t1)/spanTime)
        -- Avoid allocating separate line/texture regions for invisible slices
        -- on the full journey. A single-color segment is always recolored.
        if b>a and (a==0 and b==1 or (b-a)*size>=.8) then
            if a>cursor then Draw(cursor,a,green) end
            Draw(a,b,activities[span[3]])
            cursor=b
        end
    end
    if cursor<1 then Draw(cursor,1,green) end
    return actual,area
end

local function Dot(plot,size,r,g,b,a,sublevel)
    local t=plot:CreateTexture(nil,"OVERLAY",nil,sublevel)
    t:SetTexture(dotPath);t:SetSize(size,size);t:SetVertexColor(r,g,b,a)
    t:Hide();return t
end

local function DrawDot(dot,plot,x,y)
    if dot.tripX~=x or dot.tripY~=y then
        dot:ClearAllPoints();dot:SetPoint("CENTER",plot,"BOTTOMLEFT",x,y)
        dot.tripX,dot.tripY=x,y
    end
    if not dot:IsShown() then dot:Show() end
end

local function Cursor(plot)
    local ok,x,y=pcall(GetCursorPosition)
    local left,scale=PCS.Read(plot.GetLeft,plot),PCS.Read(plot.GetEffectiveScale,plot)
    if not ok or not PCS.Number(x) or not PCS.Number(left) or not PCS.Number(scale) or scale<=0 then return end
    local bottom=PCS.Read(plot.GetBottom,plot)
    return x/scale-left,PCS.Number(y) and PCS.Number(bottom) and y/scale-bottom or nil
end

local function ClearHover(plot)
    if not plot.pan then plot:SetScript("OnUpdate",nil) end
    plot.hovering=false;plot.cursor:Hide()
    PCS.ClearLevelMilestoneHover(plot)
    PCS.PutUI(plot.detail,plot.coverage or "")
end
function PCS.ClearLevelTrackerHover(plot)
    plot.pan=nil
    ClearHover(plot)
    if plot.activityHover then CloseActivityTip(plot.activityHover) end
end

local function Hover(plot,elapsed)
    plot.hoverElapsed=(plot.hoverElapsed or 0)+(elapsed or .06)
    if plot.hoverElapsed<.05 then return end
    plot.hoverElapsed=0
    local model=plot.model
    if not model or plot.pan then return end
    local x,y=Cursor(plot)
    if not x then PCS.ClearLevelMilestoneHover(plot);return end
    x=Clamp(x,0,plot.w)
    PCS.HoverLevelMilestones(plot,x,y)
    local value=plot.xLow+x/plot.w*plot.xSpan
    local liveX=model.live and PCS.LevelTrackerVisibleX(plot,model.live.x)
    local message
    if model.mode=="endgame" then
        if value<0 then message=model.preview and "Before this level" or "Before reaching 60"
        else
            local activity=PCS.LevelActivityAt(model.activitySpans,value-model.activityOffset)
            if not activity and model.preview and value>=model.atLevel-model.observed then activity=PCS.levelActivityOrder[1] end
            local label=activity and PCS.levelActivityTypes[activity].label or "Activity not recorded"
            message=Duration(value)..(model.preview and " at this level" or " at level 60").."  |  "..label
        end
    elseif model.mode=="current" then
        local at=value
        if model.finishAt and plot.w-x<4 and (not liveX or plot.w-x<math.abs(x-liveX)) then
            at=plot.xHigh;x=plot.w
        elseif liveX and math.abs(x-liveX)<4 then
            at=model.live.x;x=liveX
        end
        if model.live and at<=model.live.x then
            local xp,pace=PCS.LevelProgressAt(model,at)
            if xp then
                message=Duration(at).."  |  "..string.format("%.1f%%",xp/model.maximum*100)
                if pace then message=message.."  |  "..PCS.FormatNumber(pace).." XP/hr" end
                if model.finished and at==model.live.x then message=message.."  |  Level up" end
            end
        elseif model.finishAt and at<=model.finishAt then
            local percent=ProjectedXP(model,at)
            message=Duration(at).."  |  Projected "..string.format("%.1f%%",percent*100)
        end
        message=message or (Duration(at).."  |  No XP sample")
    else
        local level=Clamp(math.floor(value+.5),1,cap)
        local time=model.milestones[level]
        local levelX=PCS.LevelTrackerVisibleX(plot,level)
        if liveX and model.level and model.level<cap and math.abs(x-liveX)<=5 then
            x=liveX
            message="Current level "..model.level.."  |  "..Duration(model.live.time).." played"
        elseif time~=nil then
            x=levelX or x
            message="Level "..level.."  |  Reached at "..Duration(time)
            if model.durations[level-1] and not plot.compact then
                message=message.."  |  Previous level: "..Duration(model.durations[level-1])
            end
        elseif model.projection and level>=model.live.x then
            x=levelX or x
            message="Level "..level.."  |  Estimated at "..Duration(model.live.time+(level-model.live.x)*model.pace).." played"
        else
            x=levelX or x;message="Level "..level.."  |  No saved playtime"
        end
    end
    Rect(plot.cursor,plot,x,0,1,plot.h)
    PCS.PutUI(plot.detail,message)
end

local function PanToCursor(plot)
    local x=Cursor(plot)
    if not x or not plot.viewport then return end
    local span=plot.xSpan
    local start=Clamp(plot.pan.start+(plot.pan.cursor-x)/plot.w*span,plot.xMin,plot.xMax-span)
    if math.abs(start-plot.xLow)/span*plot.w<.25 then return end
    plot.viewport.start=start
    PCS.PaintLevelTrackerPlot(plot,plot.model,plot.coverage)
end

function PCS.StopLevelTrackerPan(plot,button)
    if button~="LeftButton" or not plot.pan then return end
    PanToCursor(plot)
    plot.pan=nil
    if plot.model and plot.model.mode=="endgame" then
        if plot.viewport and plot.xMax-plot.xHigh<.001 then plot.viewport.follow=true end
        -- Restore full line detail once after dragging a dense archive.
        PCS.PaintLevelTrackerPlot(plot,plot.model,plot.coverage)
    elseif plot.hovering then Hover(plot,.06)
    end
    if not plot.hovering then plot:SetScript("OnUpdate",nil) end
end

local function Interact(plot,elapsed)
    if plot.pan then
        if PCS.Read(IsMouseButtonDown,"LeftButton")==false then PCS.StopLevelTrackerPan(plot,"LeftButton");return end
        plot.pan.elapsed=plot.pan.elapsed+elapsed
        if plot.pan.elapsed>=1/30 then plot.pan.elapsed=0;PanToCursor(plot) end
    elseif plot.hovering then Hover(plot,elapsed)
    else plot:SetScript("OnUpdate",nil) end
end

function PCS.StartLevelTrackerPan(plot,button)
    if plot.compact or button~="LeftButton" or plot.pan then return end
    local timeline=plot.model and plot.model.mode=="endgame"
    if timeline then
        if plot.xMax-plot.xMin-plot.xSpan<.001 then return end
    elseif not plot.viewport then return end
    local x=Cursor(plot)
    if not x then return end
    if timeline then plot.viewport={start=plot.xLow,width=plot.xSpan,follow=false} end
    plot.pan={cursor=x,start=plot.xLow,elapsed=0}
    plot.cursor:Hide();PCS.ClearLevelMilestoneHover(plot)
    plot:SetScript("OnUpdate",Interact)
    return true
end

function PCS.LevelTrackerWheel(plot,delta)
    if plot.compact or PCS.Read(IsShiftKeyDown)==true then return false end
    if not plot.model or not PCS.Number(delta) or delta==0 then return true end
    local x=Cursor(plot)
    if not x then return true end
    local full=plot.xMax-plot.xMin
    local span=Clamp(plot.xSpan/(1.30^Clamp(delta,-8,8)),MinSpan(plot),full)
    if span>=full*(1-1e-9) then span=full end
    if span==plot.xSpan then return true end
    local fraction=Clamp(x/plot.w,0,1)
    local anchored=plot.xLow+fraction*plot.xSpan
    if plot.model.mode=="endgame" then
        local start=Clamp(anchored-fraction*span,plot.xMin,plot.xMax-span)
        plot.viewport={start=start,width=span,follow=plot.xMax-start-span<.001}
    else plot.viewport=span<full and {start=anchored-fraction*span,width=span} or nil end
    plot.pan=nil
    PCS.PaintLevelTrackerPlot(plot,plot.model,plot.coverage)
    return true
end

function PCS.FollowEndgameTimeline(plot)
    if not plot.model or plot.model.mode~="endgame" then return end
    plot.pan=nil
    if plot.viewport then plot.viewport.follow=true end
    PCS.PaintLevelTrackerPlot(plot,plot.model,plot.coverage)
end

function PCS.CreateLevelTrackerPlot(parent,detail,width,height,top,compact)
    local chart=CreateFrame("Frame",nil,parent)
    chart:SetSize(width,height);chart:SetPoint("TOPLEFT",parent,"TOPLEFT",compact and 10 or 0,-top)
    PCS.UI.Fill(chart,"BACKGROUND",C.plotBg,0):SetAllPoints(chart)
    PCS.UI.Border(chart,C.hairline,1,"BORDER",0)
    local sheen=PCS.UI.Fill(chart,"BORDER",C.sheen,1)
    sheen:SetPoint("TOPLEFT",chart,"TOPLEFT",1,-1);sheen:SetPoint("TOPRIGHT",chart,"TOPRIGHT",-1,-1);sheen:SetHeight(1)
    local axisSize=compact and 9 or 10
    local headY=compact and -4 or -8
    chart.yTitle=Label(chart,"PLAYED HOURS",axisSize,10,headY,145,muted)
    if not compact then chart.zoomHint=Label(chart,"Wheel to Zoom",9,155,headY,167,muted) end
    local key=Solid(chart,"ARTWORK",green[1],green[2],green[3],1)
    key:SetSize(compact and 12 or 17,2);key:SetPoint("TOPLEFT",chart,"TOPLEFT",width-(compact and 161 or 264),headY-6)
    chart.recordedKey={key,Label(chart,"Recorded",axisSize,width-(compact and 144 or 240),headY,77,muted)}
    chart.activityKey=Label(chart,activityKey,axisSize,width-(compact and 321 or 409),headY,compact and 238 or 269,muted,"RIGHT")
    chart.activityKey:Hide()
    chart.projectionKey={}
    for i=0,2 do
        local dash=Solid(chart,"ARTWORK",projected[1],projected[2],projected[3],1)
        dash:SetSize(compact and 3 or 4,2)
        dash:SetPoint("TOPLEFT",chart,"TOPLEFT",width-(compact and 76 or 134)+i*(compact and 4 or 6),headY-6)
        chart.projectionKey[#chart.projectionKey+1]=dash
    end
    chart.projectionKey[#chart.projectionKey+1]=Label(chart,"Projection",axisSize,width-(compact and 61 or 110),headY,77,muted)
    local plot=CreateFrame("Frame",nil,chart);plot.detail=detail;plot.compact=compact;plot.chart=chart
    local left,upper=compact and 39 or 58,compact and 23 or 32
    plot.w,plot.h=width-left-(compact and 16 or 26),height-upper-(compact and 24 or 27)
    plot.normalWidth,plot.baseLeft,plot.baseUpper,plot.eventTracks=plot.w,left,upper,false
    plot:SetPoint("TOPLEFT",chart,"TOPLEFT",left,-upper);plot:SetSize(plot.w,plot.h)
    plot.actual,plot.projected,plot.area,plot.milestones,plot.axis,plot.xLabels,plot.xGrid={},{},{},{},{},{},{}
    plot.restedLines,plot.restedUsed,plot.restedPrevious={},0,0
    plot.gradients={};plot.yGrid={}
    for i=0,4 do
        local y=i*plot.h/4
        local col=i==0 and C.border or C.gridMajor
        local grid=Solid(plot,"BACKGROUND",col[1],col[2],col[3],i==0 and .90 or .42)
        Rect(grid,plot,0,y,plot.w,1);plot.yGrid[i+1]=grid
        local label=PCS.UIFont(plot,"0",axisSize)
        label:SetSize(left-12,15);label:SetJustifyH("RIGHT");label:SetTextColor(unpack(muted))
        label:SetPoint("RIGHT",plot,"BOTTOMLEFT",-7,y);plot.axis[i+1]=label
    end
    for i=1,#levelTicks do
        plot.xGrid[i]=Solid(plot,"BACKGROUND",C.gridMinor[1],C.gridMinor[2],C.gridMinor[3],.26)
        local label=PCS.UIFont(plot,"",axisSize)
        label:SetSize(compact and 58 or 84,15);label:SetJustifyH("CENTER");label:SetTextColor(unpack(muted))
        label:SetWordWrap(false);plot.xLabels[i]=label
    end
    chart.xTitle=Label(chart,"LEVEL",8,9,-(upper+plot.h+5),48,muted)
    plot.empty=PCS.UIFont(plot,"Waiting for recorded playtime",compact and 11 or 14)
    plot.empty:SetPoint("CENTER",plot,"CENTER",0,0);plot.empty:SetTextColor(unpack(muted))
    plot.cursor=Solid(plot,"OVERLAY",.86,.90,.95,.55,0);plot.cursor:Hide()
    plot.glow=Dot(plot,compact and 14 or 19,green[1],green[2],green[3],.18,2)
    plot.live=Dot(plot,compact and 7 or 10,green[1],green[2],green[3],1,3)
    plot.destination=Dot(plot,compact and 5 or 7,projected[1],projected[2],projected[3],.9,2)
    plot.timelineTrack=Solid(plot,"ARTWORK",unknownActivity[1],unknownActivity[2],unknownActivity[3],1,0);plot.timelineTrack:Hide()
    plot:EnableMouse(true)
    if not compact then
        plot:EnableMouseWheel(true)
        plot:SetScript("OnMouseDown",PCS.StartLevelTrackerPan)
        plot:SetScript("OnMouseUp",PCS.StopLevelTrackerPan)
    end
    plot:SetScript("OnMouseWheel",function(self,delta)
        if not PCS.LevelTrackerWheel(self,delta) then PCS.ScrollLevelMilestoneHover(self,delta) end
    end)
    plot:SetScript("OnEnter",function(self)
        self.hovering=true;Hover(self,.06);self:SetScript("OnUpdate",Interact)
    end)
    plot:SetScript("OnLeave",ClearHover)
    if compact then plot.activityHover=CreateActivityHover(plot,axisSize) end
    return plot
end

local function VisibleActivityRange(spans,offset,low,high)
    if not spans or high<=low then return 1,0 end
    local first,last=1,#spans+1
    while first<last do
        local mid=math.floor((first+last)/2)
        if spans[mid][2]+offset<=low then first=mid+1 else last=mid end
    end
    local start=first
    last=#spans+1
    while first<last do
        local mid=math.floor((first+last)/2)
        if spans[mid][1]+offset<high then first=mid+1 else last=mid end
    end
    return start,first-1
end

local function PaintTimelineActivity(plot,model,showActivity,low,high,y)
    local spans=showActivity and model.activitySpans or nil
    local offset=model.activityOffset
    local first,last=VisibleActivityRange(spans,offset,low,high)
    local previewStart=showActivity and model.preview and high>low and math.max(low,model.atLevel-model.observed) or nil
    local cache=plot.timelineStroke
    if not cache then cache={};plot.timelineStroke=cache end
    if last<first and not previewStart then
        if cache.used~=0 then HideTail(plot.actual,0);cache.used=0 end
        cache.valid=false
        return
    end

    local budget=plot.pan and 128 or 512
    local dense=last-first+1>budget
    local tolerance=dense and plot.xSpan/plot.w*.5 or 1e-7
    local origin=plot.xLow-offset
    local left,right=low-plot.xLow,high-plot.xLow
    local tail=last>=first and math.min(high,spans[last][2]+offset)-plot.xLow or 0
    local preview=previewStart and previewStart-plot.xLow or nil
    -- Endgame spans append or extend only at the end of the log. A fixed
    -- past range doesn't change as activity is recorded outside the view.
    if cache.valid and cache.source==spans and cache.first==first and cache.last==last and cache.span==plot.xSpan and
        cache.budget==budget and cache.preview==preview and math.abs(cache.origin-origin)<=tolerance and
        math.abs(cache.left-left)<=tolerance and math.abs(cache.right-right)<=tolerance and math.abs(cache.tail-tail)<=tolerance then return end

    local used=0
    local function Line(a,b,color)
        a,b=math.max(low,a),math.min(high,b)
        if b>a and DrawLine(plot,plot.actual,used+1,plot.compact and 2 or 3,color,3,X(plot,a),y,X(plot,b),y) then used=used+1 end
    end
    if dense then
        -- Keep drawing work proportional to screen width. During a drag
        -- use a lighter sample, then repaint at full detail on release.
        local cells=math.min(budget,math.max(1,math.ceil(plot.w/2)))
        local step=(high-low)/cells
        local start,active=low,nil
        for i=1,cells do
            local at=low+(i-1)*step
            local kind=PCS.LevelActivityAt(spans,at+step/2-offset)
            if kind~=active then
                if active then Line(start,at,activities[active]) end
                start,active=at,kind
            end
        end
        if active then Line(start,high,activities[active]) end
    else
        local cursor=previewStart
        for i=first,last do
            local span=spans[i]
            local start,stop=span[1]+offset,span[2]+offset
            if cursor then Line(cursor,start,green);cursor=math.max(cursor,stop) end
            Line(start,stop,activities[span[3]])
        end
        if cursor then Line(cursor,high,green) end
    end
    HideTail(plot.actual,used)
    cache.valid,cache.used,cache.source,cache.first,cache.last=true,used,spans,first,last
    cache.span,cache.budget,cache.preview,cache.origin=plot.xSpan,budget,preview,origin
    cache.left,cache.right,cache.tail=left,right,tail
end

local function PaintTimeline(plot,model,showActivity)
    local y=plot.eventTracks and (plot.compact and 7 or 9) or model.trackHeight*plot.h
    plot.timelineY=y
    local low,high=math.max(0,plot.xLow),math.min(model.atLevel,plot.xHigh)
    if high>low then
        local color=showActivity and unknownActivity or green
        local track=plot.timelineTrack
        if track.tripColor~=color then track:SetColorTexture(color[1],color[2],color[3],1);track.tripColor=color end
        Rect(track,plot,X(plot,low),y-1,X(plot,high)-X(plot,low),2)
    else plot.timelineTrack:Hide() end
    PaintTimelineActivity(plot,model,showActivity,low,high,y)
    if plot.restedGlowEnabled and model.restedSpans and high>low then
        local base=showActivity and unknownActivity or green
        local cursor=low
        local function Glow(a,b,color)
            if b>a then RestedTrace(plot,model.restedSpans,model.activityOffset,a,b,X(plot,a),y,X(plot,b),y,color) end
        end
        for i=1,plot.timelineStroke and plot.timelineStroke.used or 0 do
            local line=plot.actual[i]
            local a=plot.xLow+line.tripX/plot.w*plot.xSpan
            local b=plot.xLow+line.tripX2/plot.w*plot.xSpan
            Glow(cursor,a,base);Glow(a,b,line.tripColor)
            cursor=b
        end
        Glow(cursor,high,base)
    end
    local x=PCS.LevelTrackerVisibleX(plot,model.atLevel)
    if plot.nowLine then
        if x then Rect(plot.nowLine,plot,x-1,y,1,plot.h-y)
        else plot.nowLine:Hide() end
    end
    if x then
        local color=showActivity and (activities[model.live.activity] or unknownActivity) or green
        if plot.live.tripColor~=color then
            plot.live.tripColor=color
            plot.live:SetVertexColor(color[1],color[2],color[3],1)
            plot.glow:SetVertexColor(color[1],color[2],color[3],.18)
        end
        DrawDot(plot.live,plot,x,y);DrawDot(plot.glow,plot,x,y)
    else plot.live:Hide();plot.glow:Hide() end
end

local function FinishPlot(plot,coverage)
    for i=plot.restedUsed+1,plot.restedPrevious do plot.restedLines[i]:Hide() end
    plot.restedPrevious=plot.restedUsed
    PCS.RefreshLevelXPOverlay(plot)
    if plot.hovering then Hover(plot,.06) else PCS.PutUI(plot.detail,coverage or "") end
    if plot.activityHover and plot.activityHover.hovered then ShowActivityTip(plot.activityHover) end
end

function PCS.PaintLevelTrackerPlot(plot,model,coverage)
    plot.model,plot.coverage=model,coverage
    plot.restedGlowEnabled=PCS.db.levelRestedGlow==true
    plot.restedUsed=0
    SyncViewport(plot,model)
    local timeline=model.mode=="endgame"
    local tracks=timeline
    if tracks~=plot.eventTracks then
        PCS.HideLevelXPOverlay(plot)
        plot.eventTracks=tracks
        -- Reserve a separate gutter for type names. All time coordinates,
        -- including mouse gestures and ticks, use the remaining plot width.
        local gutter=tracks and (plot.compact and 81 or 100) or 0
        plot.w=plot.normalWidth-gutter
        plot:SetWidth(plot.w);plot:ClearAllPoints()
        plot:SetPoint("TOPLEFT",plot.chart,"TOPLEFT",plot.baseLeft+gutter,-plot.baseUpper)
        if not plot.activityLabel then
            plot.activityLabel=PCS.UIFont(plot,"Activity",plot.compact and 9 or 10)
            plot.activityLabel:SetPoint("RIGHT",plot,"BOTTOMLEFT",plot.compact and -8 or -10,plot.compact and 7 or 9)
            plot.activityLabel:SetTextColor(unpack(muted))
            plot.nowLine=Solid(plot,"ARTWORK",green[1],green[2],green[3],.55)
        end
        plot.activityLabel:SetShown(tracks)
        if not tracks then plot.nowLine:Hide() end
    end
    local following=timeline and model.atLevel-plot.xHigh<.001
    if plot.chart.zoomHint then
        PCS.PutUI(plot.chart.zoomHint,timeline and ((following and "LIVE" or "PAST").."  |  Wheel Zoom / Drag") or
            plot.viewport and string.format("%.1f×  |  Drag to Pan",(plot.xMax-plot.xMin)/plot.xSpan) or "Wheel to Zoom")
    end
    local current=model.mode=="current"
    local showActivity=PCS.db.levelActivityColors==true
    if plot.activityColors~=showActivity then
        plot.activityColors=showActivity
        plot.chart.activityKey:SetShown(showActivity)
        if plot.activityHover then plot.activityHover:SetShown(showActivity) end
        for _,region in ipairs(plot.chart.recordedKey) do region:SetShown(not showActivity) end
    end
    PCS.PutUI(plot.chart.yTitle,tracks and "EVENT TRACKS" or timeline and "PLAYED TIME" or model.atCap and "MILESTONES AT CAP" or current and "LEVEL PROGRESS" or "PLAYED HOURS")
    PCS.PutUI(plot.chart.xTitle,tracks and "PLAYED TIME" or (current or timeline) and "TIME" or "LEVEL")
    if plot.chart.xTitle.trackMode~=tracks then
        plot.chart.xTitle:SetWidth(tracks and (plot.compact and 96 or 110) or 48);plot.chart.xTitle.trackMode=tracks
    end
    local showProjectionKey=not model.archived and not timeline
    if plot.showProjectionKey~=showProjectionKey then
        plot.showProjectionKey=showProjectionKey
        for _,region in ipairs(plot.chart.projectionKey) do
            if plot.showProjectionKey then region:Show() else region:Hide() end
        end
    end
    if plot.timelineActive~=timeline then
        plot.timelineActive,plot.timelineStroke=timeline,nil
        for _,grid in ipairs(plot.yGrid) do grid:SetShown(not timeline) end
        if timeline then
            HideTail(plot.area,0);HideTail(plot.milestones,0);HideTail(plot.projected,0)
            plot.destination:Hide();plot.empty:Hide()
        else plot.timelineTrack:Hide();plot.timelineY=nil end
    end
    for i,label in ipairs(plot.axis) do
        if not timeline then PCS.PutUI(label,current and ((i-1)*25).. "%" or Hours((i-1)*model.step)) end
        label:SetShown(not timeline and not model.atCap)
    end
    local ticks=ViewTicks(plot,model)
    for i,label in ipairs(plot.xLabels) do
        local value=ticks[i]
        if value~=nil then
            local x=Clamp(X(plot,value),0,plot.w)
            Rect(plot.xGrid[i],plot,x,0,1,plot.h)
            local edge=(current or timeline) and i==#ticks or plot.viewport and x>=plot.w-1
            local align=edge and "RIGHT" or ((plot.viewport or timeline) and x<=1 and "LEFT" or "CENTER")
            if label.tripX~=x or label.tripAlign~=align then
                label:ClearAllPoints();label:SetPoint(align,plot,"BOTTOMLEFT",x,-12)
                label:SetJustifyH(align)
                label.tripX,label.tripAlign=x,align
            end
            local text=timeline and edge and following and "Now" or
                (current or timeline) and TimeTick(value,plot.xSpan,edge or plot.viewport and plot.xSpan<360) or tostring(value)
            PCS.PutUI(label,text);label:Show()
        else label:Hide();plot.xGrid[i]:Hide() end
    end
    if timeline then PaintTimeline(plot,model,showActivity);FinishPlot(plot,coverage);return end
    local actual,area=0,0
    for _,segment in ipairs(model.segments) do
        actual,area=TraceSegment(plot,model,segment,showActivity,actual,area)
    end
    HideTail(plot.actual,actual);HideTail(plot.area,area)
    local dots=0
    if not current then
        for level=1,cap do
            local time=model.milestones[level]
            local x=time~=nil and PCS.LevelTrackerVisibleX(plot,level)
            if x then
                dots=dots+1
                if not plot.milestones[dots] then plot.milestones[dots]=Dot(plot,plot.compact and 3 or 4,green[1],green[2],green[3],.78,1) end
                DrawDot(plot.milestones[dots],plot,x,Y(plot,model,time))
            end
        end
    end
    HideTail(plot.milestones,dots)
    local dashes=0
    plot.destination:Hide()
    if model.live then
        local x,y=X(plot,model.live.x),Y(plot,model,model.live.time)
        local color=showActivity and activities[model.live.activity] or green
        if plot.live.tripColor~=color then
            plot.live.tripColor=color
            plot.live:SetVertexColor(color[1],color[2],color[3],1)
            plot.glow:SetVertexColor(color[1],color[2],color[3],.18)
        end
        local liveX=PCS.LevelTrackerVisibleX(plot,model.live.x)
        if liveX then
            DrawDot(plot.live,plot,liveX,y)
            if not current or model.liveKnown or model.finished then DrawDot(plot.glow,plot,liveX,y) else plot.glow:Hide() end
        else plot.live:Hide();plot.glow:Hide() end
        local finishX,finishY,showDestination
        if current and model.finishAt then
            showDestination=model.finishAt<=model.xLimit
            finishX=math.min(model.finishAt,model.xLimit)
            finishY=showDestination and 1 or ProjectedXP(model,finishX)
        elseif not current and model.projection then
            finishX,finishY,showDestination=cap,model.projection,true
        end
        if finishX then
            local gx,gy=X(plot,finishX),Y(plot,model,finishY)
            local ax,ay,bx,by=ClipX(plot,x,y,gx,gy)
            if ax then
                local dx,dy=bx-ax,by-ay
                local length=math.sqrt(dx*dx+dy*dy)
                local stride,dash=plot.compact and 9 or 12,plot.compact and 5 or 7
                for offset=0,length-.001,stride do
                    local a,b=offset/length,math.min(1,(offset+dash)/length)
                    if DrawLine(plot,plot.projected,dashes+1,plot.compact and 1.2 or 1.65,projected,2,ax+dx*a,ay+dy*a,ax+dx*b,ay+dy*b) then dashes=dashes+1 end
                end
            end
            local destination=showDestination and PCS.LevelTrackerVisibleX(plot,finishX)
            if destination then DrawDot(plot.destination,plot,destination,gy) end
        end
    else plot.live:Hide();plot.glow:Hide() end
    HideTail(plot.projected,dashes)
    local emptyRange=plot.viewport and actual==0 and dots==0 and dashes==0 and not plot.live:IsShown()
    PCS.PutUI(plot.empty,emptyRange and not model.atCap and "No recorded data in this range" or
        current and (model.atCap and "Level cap reached" or model.archived and "No saved XP graph for this level" or
        "Waiting for recorded XP") or "Waiting for recorded playtime")
    plot.empty:SetShown(emptyRange or not model.live and dots==0)
    FinishPlot(plot,coverage)
end
