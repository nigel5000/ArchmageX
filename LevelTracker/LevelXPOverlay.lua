local _,PCS=...
local cap,stride=PCS.levelTripCap,PCS.levelXPStride
local types,firstMinor=PCS.levelMilestoneTypes,PCS.levelFirstMinor
local art="Interface\\AddOns\\LevelTracker\\XPMarkerIcons.tga"
local milestoneArt="Interface\\AddOns\\LevelTracker\\LevelMilestoneIcons.tga"
local endgameArt="Interface\\AddOns\\LevelTracker\\LevelEndgameIcons.tga"
local categories={"Kill","Area Discovery","Quest","Other XP","XP Gains"}
local colors={{.90,.64,.52},{.46,.80,.86},{.91,.78,.47},{.73,.77,.81},{.56,.83,.67}}
local pageSize=8

local function CloseTip(button)
    local owner=button.tipOwner or button
    if GameTooltip and PCS.Read(GameTooltip.IsForbidden,GameTooltip)==false and
        PCS.Read(GameTooltip.GetOwner,GameTooltip)==owner then GameTooltip:Hide() end
end

local function MarkerCount(button)
    return (button.group and button.group.count or 0)+(button.milestones and button.milestones.count or 0)
end

local function MilestoneAt(events,index)
    for _,event in ipairs(events.items) do
        local count=event.count or 1
        if index<=count then
            if index==1 then return event end
            local log=event.log
            local at=event.first+(index-1)*event.stride
            local name=event.stride==3 and log[at+2] or event.locations and event.locations[at]
            return {event[1],event[2],math.max(0,log[at]+event.offset),nil,name}
        end
        index=index-count
    end
end

local function MilestoneText(event,timeline)
    local kind,level,at=event[1],event[2],event[3]
    local duration=at and PCS.LevelTrackerDuration(at)
    if kind==2 then return "Reached Level "..level,timeline and "Start of endgame" or duration and duration.." played" or "Level reached" end
    if event[7] then
        local xp="+"..PCS.FormatNumber(event[7]).." XP"
        if event[8]>0 then xp=xp.."  ("..PCS.FormatNumber(event[8]).." carried)" end
        return "L"..level.."  "..types[kind].label,xp..(duration and "  |  "..duration.." at level" or "")
    end
    local label,name=types[kind].label,event[5]
    local title=PCS.LevelMilestoneTitle(kind,name)
    if title then label=title
    elseif kind~=1 and kind~=PCS.levelMilestoneKind.flight and name and name~="" then label=label..": "..name end
    return label,"L"..level..(duration and ("  |  "..duration.." at level") or "")
end

local function ShowTip(button)
    local group,events=button.group,button.milestones
    local count=MarkerCount(button)
    if count==0 or not GameTooltip or PCS.Read(GameTooltip.IsForbidden,GameTooltip)~=false then return end
    local pages=math.ceil(count/pageSize)
    local page=math.max(1,math.min(pages,button.page or 1));button.page=page
    local first,last=(page-1)*pageSize+1,math.min(count,page*pageSize)
    GameTooltip:SetOwner(button.tipOwner or button,button.tipOwner and "ANCHOR_CURSOR" or "ANCHOR_TOP")
    if events then
        if count==1 then GameTooltip:SetText(MilestoneText(events.items[1],button.timeline),unpack(types[events.items[1][1]].color))
        else
            GameTooltip:SetText(PCS.FormatNumber(count).." chart markers",unpack(colors[5]))
            if group then GameTooltip:AddLine("+"..PCS.FormatNumber(group.total).." XP total",.80,.85,.86) end
        end
    elseif group.count==1 then GameTooltip:SetText(categories[group.kind],unpack(colors[group.kind]))
    else
        GameTooltip:SetText(PCS.FormatNumber(group.count).." XP gains",unpack(colors[5]))
        GameTooltip:AddLine("+"..PCS.FormatNumber(group.total).." XP total",.80,.85,.86)
    end
    local eventCount=events and events.count or 0
    for i=first,math.min(last,eventCount) do
        local event=MilestoneAt(events,i)
        local label,detail=MilestoneText(event,button.timeline)
        if types[event[1]].skillEvent then
            local icon="|T"..PCS.SkillMilestoneIcon(event[1],event[5])..":12:12|t "
            if count==1 then detail=icon..detail else label=icon..label end
        end
        local location=event[1]==1 and event[5]
        if count==1 then
            GameTooltip:AddLine(detail,.94,.96,.96)
            if location then GameTooltip:AddLine("Location: "..location,.77,.85,.88,true) end
        else
            local c=types[event[1]].color
            if location then detail=detail.."  |  "..location end
            GameTooltip:AddDoubleLine(label,detail,c[1],c[2],c[3],.94,.96,.96)
        end
    end
    local index=eventCount+1
    local ranges=group and group.ranges
    for i=1,ranges and #ranges or 0,3 do
        local level,start,finish=group.ranges[i],group.ranges[i+1],group.ranges[i+2]
        local rangeCount=(finish-start)/stride+1
        if index>last then break end
        if index+rangeCount>first then
            local log=PCS.history.levels[level].levelXPAwards
            local from=math.max(0,first-index)
            local to=math.min(rangeCount-1,last-index)
            for j=from,to do
                local p=start+j*stride
                local kind,amount,carry=log[p+2],log[p+3],log[p+4]
                local label=button.journey and ("L"..level.."  "..categories[kind]) or categories[kind]
                local xp="+"..PCS.FormatNumber(amount).." XP"
                if carry>0 then xp=xp.."  ("..PCS.FormatNumber(carry).." carried)" end
                if button.trackMark then
                    xp=xp.."  |  "..PCS.LevelTrackerDuration(math.max(0,log[p]+button.tipOwner.model.activityOffset))
                end
                if count==1 and not events then GameTooltip:AddLine(xp,.94,.96,.96)
                else
                    local c=colors[kind]
                    GameTooltip:AddDoubleLine(label,xp,c[1],c[2],c[3],.94,.96,.96)
                end
            end
        end
        index=index+rangeCount
    end
    if pages>1 then
        local plot=button.markerPlot or button.tipOwner
        local control=plot and not plot.compact and "Shift + scroll" or "Scroll"
        GameTooltip:AddLine(control.."  |  "..page.." / "..pages,.61,.68,.70)
    end
    GameTooltip:Show()
end

local function UpdateBadge(button)
    button.badge:SetShown(button:IsShown() and button.hasBadge==true and (PCS.db.levelXPLabelsAlways or button.hovered==true))
end

local function Marker(plot)
    local button=CreateFrame("Button",nil,plot)
    button.markerPlot=plot
    button:SetFrameLevel(plot:GetFrameLevel()+#types+2)
    button:EnableMouse(true);button:EnableMouseWheel(true)
    -- Keep the mouse target at the pips when the badge itself is hidden.
    local badge=CreateFrame("Frame",nil,button)
    badge:EnableMouse(false);badge:Hide();button.badge=badge
    local C=PCS.UI.C
    button.bg=badge:CreateTexture(nil,"BACKGROUND")
    button.bg:SetAllPoints(badge)
    button.bg:SetColorTexture(C.chrome[1],C.chrome[2],C.chrome[3],.98)
    PCS.UI.Border(badge,C.border,1,"BORDER",0)
    button.edge=badge:CreateTexture(nil,"ARTWORK")
    button.edge:SetPoint("TOPLEFT",badge,"TOPLEFT",1,-1);button.edge:SetPoint("BOTTOMLEFT",badge,"BOTTOMLEFT",1,1)
    button.edge:SetWidth(2)
    button.icon=badge:CreateTexture(nil,"ARTWORK")
    button.icon:SetSize(12,12);button.icon:SetPoint("LEFT",badge,"LEFT",4,0);button.icon:SetTexture(art)
    button.label=PCS.UIFont(badge,"",plot.compact and 9 or 10)
    button.label:SetPoint("LEFT",badge,"LEFT",20,0);button.label:SetJustifyH("LEFT");button.label:SetWordWrap(false)
    button.pin=plot:CreateTexture(nil,"OVERLAY",nil,2);button.pin:SetSize(2,4)
    button:SetScript("OnEnter",function(self)
        if plot.pan then return end
        self.hovered=true;self.page=1;UpdateBadge(self);ShowTip(self)
    end)
    button:SetScript("OnLeave",function(self) self.hovered=false;UpdateBadge(self);CloseTip(self) end)
    button:SetScript("OnHide",function(self) self.hovered=false;self.badge:Hide();CloseTip(self) end)
    button:SetScript("OnMouseWheel",function(self,delta)
        if PCS.LevelTrackerWheel(plot,delta) then return end
        if MarkerCount(self)>pageSize then
            self.page=(self.page or 1)+(delta>0 and -1 or 1);ShowTip(self)
        end
    end)
    if not plot.compact then
        button:SetScript("OnMouseDown",function(self,mouse)
            if PCS.StartLevelTrackerPan(plot,mouse) then self.hovered=false;UpdateBadge(self);CloseTip(self) end
        end)
        button:SetScript("OnMouseUp",function(_,mouse) PCS.StopLevelTrackerPan(plot,mouse) end)
    end
    button:Hide();button.pin:Hide()
    return button
end

function PCS.ClearLevelMilestoneHover(plot,keepPosition)
    local context=plot.milestoneHover
    if not context then return end
    if not keepPosition then context.x=nil end
    if context.trackMark then
        if context.trackMark.label then context.trackMark.label:SetShown(PCS.db.levelXPLabelsAlways) end
        context.trackMark=nil
    end
    if not context.milestones and not context.group then return end
    CloseTip(context)
    context.milestones,context.group=nil,nil
    if plot.compact then plot:EnableMouseWheel(false) end
end

function PCS.HideLevelXPOverlay(plot)
    local state=plot and plot.xpOverlay
    if not state or not state.showing then return end
    PCS.ClearLevelMilestoneHover(plot)
    state.showing=false
    for _,button in pairs(state.buttons) do button:Hide();button.pin:Hide() end
    for _,regions in pairs(state.tickRegions) do for _,tick in pairs(regions) do tick:Hide() end end
    for i=1,state.glyphCount do state.glyphs[i]:Hide() end
    for _,layer in pairs(state.layers) do layer.iconCount=0 end
    if state.trackPanel then state.trackPanel:Hide() end
    state.glyphs,state.glyphCount={},0
end

local function Slot(state,x) return math.min(state.count,math.max(1,math.floor(x/state.width)+1)) end

local function AddTick(state,ticks,kind,x)
    local byType=ticks[kind]
    if not byType then byType={};ticks[kind]=byType end
    local cell=math.min(state.tickCount,math.floor(x/state.tickWidth)+1)
    local tick=byType[cell]
    if not tick then tick={count=0,x=0};byType[cell]=tick end
    tick.count,tick.x=tick.count+1,tick.x+x
end

local function TrackCells(bank,kind)
    local cells=bank[kind]
    if not cells then cells={};bank[kind]=cells end
    return cells
end

local function AddAward(state,level,index,x,kind,amount)
    local slot=Slot(state,x)
    local groups=state.trackMode and TrackCells(state.awardTracks,firstMinor+kind-1) or state.groups
    local group=groups[slot]
    if not group then group={count=0,total=0,x=0,firstX=x,lastX=x,kind=kind,ranges={}};groups[slot]=group end
    group.count,group.total,group.x=group.count+1,group.total+amount,group.x+x
    group.firstX,group.lastX=math.min(group.firstX,x),math.max(group.lastX,x)
    if group.kind~=kind then group.kind=5 end
    local ranges=group.ranges
    local n=#ranges
    if n>=3 and ranges[n-2]==level and ranges[n]+stride==index then ranges[n]=index
    else ranges[n+1],ranges[n+2],ranges[n+3]=level,index,index end
    if not state.trackMode then AddTick(state,state.ticks,firstMinor+kind-1,x) end
end

local function AddItem(events,event)
    local x=event[4]
    if not events then events={items={},count=0,firstX=x,lastX=x} end
    events.items[#events.items+1]=event
    events.count=events.count+(event.count or 1)
    events.firstX,events.lastX=math.min(events.firstX,x),math.max(events.lastX,event.lastX or x)
    return events
end

local function AddMilestone(state,groups,event)
    local slot=Slot(state,event[4])
    groups[slot]=AddItem(groups[slot],event)
end

local function AddRecorded(state,event,slot)
    local kind,x=event[1],event[4]
    slot=slot or Slot(state,x)
    if state.trackMode then
        local cells=TrackCells(state.recordedTracks,kind)
        cells[slot]=AddItem(cells[slot],event)
        if types[kind].skillEvent and event[5] and (event[5]:match("^loot:") or event[5]:match("^craft:")) then
            cells[slot].itemDetail=event[5]
        end
        return
    end
    local groups=state.major[kind] and state.events or state.minors
    groups[slot]=AddItem(groups[slot],event)
    if not state.major[kind] then AddTick(state,state.eventTicks,kind,x) end
end

local axisEpsilon=1e-7

local function ReadCapWindow(plot,state,model,scope,offset)
    local sample=state.capScratch or {};state.capScratch=sample
    local n,count=0,0
    PCS.VisitCapMilestoneRanges(scope,state.visible,offset,plot.xLow-axisEpsilon,plot.xHigh+axisEpsilon,true,
        function(kind,log,step,first,last,locations)
            n=n+1
            local range=sample[n] or {};sample[n]=range
            range.kind,range.log,range.step,range.first,range.last=kind,log,step,first,last
            range.locations=locations
            count=count+1+(last-first)/step
        end)
    sample.n,sample.count=n,count
    sample.arrival=not not (model.mode=="endgame" and model.finish and state.visible[2] and not plot.hideLevelUps and PCS.LevelTrackerVisibleX(plot,0))
    return sample
end

local function SameCapWindow(a,b)
    if not a or a.n~=b.n or a.arrival~=b.arrival then return false end
    for i=1,b.n do
        local old,new=a[i],b[i]
        if old.kind~=new.kind or old.log~=new.log or old.first~=new.first or old.last~=new.last or old.locations~=new.locations then return false end
    end
    return true
end

local function DrawCapArchive(plot,state,model,offset,sample)
    local function Event(range,first,last,slot)
        local kind,log,step,locations=range.kind,range.log,range.step,range.locations
        local at=math.max(0,log[first]+offset)
        local x=PCS.LevelTrackerVisibleX(plot,at)
        if not x then return end
        local height=PCS.LevelMilestoneHeight(model,cap,at,log[first+1])
        local event={kind,cap,at,x,step==3 and log[first+2] or locations and locations[first],height}
        if last>first then
            event.count,event.log,event.first,event.stride,event.offset=1+(last-first)/step,log,first,step,offset
            event.locations=locations
            event.lastX=PCS.LevelTrackerVisibleX(plot,math.max(0,log[last]+offset))
        end
        AddRecorded(state,event,slot)
    end
    -- At wide zoom levels a display marker can refer to a slice of the
    -- saved log. Keep every timestamp and name in the log and read only the
    -- requested page on hover, rather than allocating one glyph per event.
    if sample.count>state.tickCount*3 then
        local width=plot.xSpan/state.count
        for i=1,sample.n do
            local range=sample[i]
            PCS.SplitCapMilestoneRange(range.log,range.step,offset,range.first,range.last,plot.xLow,width,state.count,
                function(slot,first,last) Event(range,first,last,slot) end)
        end
    else
        for i=1,sample.n do
            local range=sample[i]
            for index=range.first,range.last,range.step do Event(range,index,index) end
        end
    end
    if sample.arrival then
        local x=PCS.LevelTrackerVisibleX(plot,0)
        if x then AddRecorded(state,{2,cap,0,x,nil,model.trackHeight}) end
    end
end

local function Scan(plot,state,model,first,last)
    local levels=PCS.history.levels
    for level=first,last do
        local scope=levels[level]
        local log=scope and scope.levelXPAwards
        if log then
            local start=(state.scanned[level] or 0)+1
            if model.mode=="endgame" and start==1 then
                local low,high=0,math.floor(#log/stride)
                local at=plot.xLow-state.offset-.011
                while low<high do
                    local mid=math.floor((low+high)/2)
                    if log[1+mid*stride]<at then low=mid+1 else high=mid end
                end
                if plot.xLow>0 then start=1+low*stride end
            end
            for index=start,#log-stride+1,stride do
                if model.mode=="endgame" and log[index]+state.offset>plot.xHigh+.011 then break end
                local category,progress=log[index+2],log[index+1]
                local kind=firstMinor+category-1
                if state.visible[kind] then
                    local played,value,height
                    if state.limit then
                        played=math.max(0,log[index]+state.offset)
                        value=played<=state.limit+.011 and math.min(played,state.limit) or played
                    else
                        value,height=PCS.LevelJourneyMarkerPosition(model,scope,level,log[index],progress)
                    end
                    local x=value and PCS.LevelTrackerVisibleX(plot,value)
                    if x then
                        if state.major[kind] and not state.trackMode then
                            played=played or PCS.LevelMilestoneTimeAtLevel(scope,log[index])
                            if state.limit then height=PCS.LevelMilestoneHeight(model,level,played,progress) end
                            AddMilestone(state,state.xpEvents,{kind,level,played,x,nil,height,log[index+3],log[index+4]})
                        else AddAward(state,level,index,x,category,log[index+3]) end
                    end
                end
            end
            state.scanned[level]=#log
        end
    end
end

local function Layer(plot,state,kind)
    local layer=state.layers[kind]
    if not layer then
        layer=CreateFrame("Frame",nil,plot)
        layer:SetAllPoints(plot);layer:EnableMouse(false)
        layer.icons,layer.iconCount={},0;state.layers[kind]=layer
    end
    if layer.depth~=state.priority[kind] then
        layer.depth=state.priority[kind]
        layer:SetFrameLevel(plot:GetFrameLevel()+layer.depth)
    end
    return layer
end

local function SetIcon(icon,kind,name)
    if PCS.SetLevelMilestoneTexture(icon,kind,name) then return end
    local def=types[kind]
    local cell=def.newIcon or (def.xp and kind-firstMinor or kind-1)
    local cells=8
    icon:SetTexture(def.newIcon and endgameArt or def.xp and art or milestoneArt)
    icon:SetTexCoord(cell/cells,(cell+1)/cells,0,1)
    icon:SetVertexColor(unpack(def.color))
end

local function Place(region,plot,x,y)
    if region.markerX~=x or region.markerY~=y then
        region:ClearAllPoints();region:SetPoint("CENTER",plot,"BOTTOMLEFT",x,y)
        region.markerX,region.markerY=x,y
    end
    if not region:IsShown() then region:Show() end
end

local function EachMajor(state,slot,visit)
    local recorded,xp=state.events[slot],state.xpEvents[slot]
    if recorded then for _,event in ipairs(recorded.items) do visit(event) end end
    if xp then for _,event in ipairs(xp.items) do visit(event) end end
end

local function DrawGlyphs(plot,state,onLine,size)
    local railY=plot.timelineY and plot.timelineY-size/2-5 or size/2+1
    local used,pixels={},{}
    local glyphs,n=state.glyphs,0
    local function Draw(event)
        local kind,x=event[1],event[4]
        local y=onLine and event[6] and event[6]*plot.h or railY
        event[9]=y
        if event[7] or plot.timelineY then
            -- Promoted XP and long timelines can be dense. One icon per
            -- occupied pixel of each type keeps the texture pool bounded.
            -- Every underlying award remains available in the hover list.
            local seen=pixels[kind]
            if not seen then seen={};pixels[kind]=seen end
            local pixel=math.floor(x+.5)*(math.ceil(plot.h)+2)+math.floor(y+.5)
            if seen[pixel] then return end
            seen[pixel]=true
        end
        local layer=Layer(plot,state,kind)
        local index=(used[kind] or 0)+1;used[kind]=index
        local glyph=layer.icons[index]
        if not glyph then
            glyph=layer:CreateTexture(nil,"OVERLAY")
            glyph:SetSize(size,size);glyph.kind=kind;SetIcon(glyph,kind,event[5])
            glyph.eventName=event[5]
            layer.icons[index]=glyph
        elseif (kind==PCS.levelMilestoneKind.specSwitch or types[kind].skillEvent) and glyph.eventName~=event[5] then
            SetIcon(glyph,kind,event[5]);glyph.eventName=event[5]
        end
        Place(glyph,plot,x,y)
        n=n+1;glyphs[n]=glyph
    end
    for slot=1,state.count do EachMajor(state,slot,Draw) end
    for kind,layer in pairs(state.layers) do
        local count=used[kind] or 0
        for i=count+1,layer.iconCount do layer.icons[i]:Hide() end
        layer.iconCount=count
    end
    for i=n+1,state.glyphCount do glyphs[i]=nil end
    state.glyphCount=n
end

local function DrawTicks(plot,state,rail)
    for kind=1,#types do
        local samples=state.ticks[kind] or state.eventTicks[kind]
        local regions=state.tickRegions[kind]
        if samples then
            local layer=Layer(plot,state,kind)
            if not regions then regions={};state.tickRegions[kind]=regions end
            local c=types[kind].color
            for i,sample in pairs(samples) do
                local tick=regions[i]
                if not tick then
                    tick=layer:CreateTexture(nil,"OVERLAY")
                    tick:SetSize(1.5,3);tick:SetColorTexture(c[1],c[2],c[3],.85)
                    regions[i]=tick
                end
                Place(tick,plot,sample.x/sample.count,rail)
            end
        end
        if regions then
            for i,tick in pairs(regions) do if not samples or not samples[i] then tick:Hide() end end
        end
    end
end

local function DrawRails(plot,state,top,size)
    local height=plot.compact and 15 or 17
    local rail=plot.timelineY and plot.timelineY+(top and 3 or -3) or top and plot.h or 0
    local above=plot.timelineY and top or not plot.timelineY and not top
    DrawTicks(plot,state,rail)
    for i=1,state.count do
        local group,minor,button=state.groups[i],state.minors[i],state.buttons[i]
        local events
        if minor then for _,event in ipairs(minor.items) do events=AddItem(events,event) end end
        local range=group or minor
        EachMajor(state,i,function(event)
            if math.abs(event[9]-rail)<=(range and height+size or size+2) then events=AddItem(events,event) end
        end)
        if not range and events and events.count>#events.items then range=events end
        if group or events then
            if not button then button=Marker(plot);state.buttons[i]=button end
            button.group,button.milestones,button.journey=group,events,not state.limit
            button.timeline=plot.timelineY~=nil
            button.hasBadge=range~=nil
            local left,right=(i-1)*state.width,i*state.width
            local radius=size/2+1
            local hitLeft=events and math.max(left,events.firstX-radius)
            local hitRight=events and math.min(right,events.lastX+radius)
            if range then
                local minorCount=minor and minor.count or 0
                local count=range==events and events.count or (group and group.count or 0)+minorCount
                local single=not group and count==1 and range.items[1][1]
                local text=single and types[single].short or count==1 and ("+"..PCS.FormatNumber(group.total)) or ("×"..PCS.FormatNumber(count))
                local width=math.min(state.width-4,math.max(39,23+#text*5.4))
                local x=group and group.x/group.count or (range.firstX+range.lastX)/2
                local center=math.min(right-width/2-2,math.max(left+width/2+2,x))
                local category=group and not minor and group.kind or 5
                local c=single and types[single].color or colors[category]
                hitLeft=math.max(left,math.min(hitLeft or right,center-width/2,range.firstX-5))
                hitRight=math.min(right,math.max(hitRight or left,center+width/2,range.lastX+5))
                local inset=events and events.count>minorCount and size+4 or 2
                local badge=button.badge
                badge:ClearAllPoints()
                badge:SetPoint(above and "BOTTOM" or "TOP",plot,"BOTTOMLEFT",center,rail+(above and inset or -inset))
                badge:SetSize(width,height);button.label:SetWidth(width-21)
                if single then SetIcon(button.icon,single,range.items[1][5])
                else
                    button.icon:SetTexture(art)
                    button.icon:SetTexCoord((category-1)/8,category/8,0,1)
                    button.icon:SetVertexColor(c[1],c[2],c[3])
                end
                button.edge:SetColorTexture(c[1],c[2],c[3],.78)
                button.pin:ClearAllPoints();button.pin:SetPoint("CENTER",plot,"BOTTOMLEFT",x,rail)
                button.pin:SetColorTexture(c[1],c[2],c[3],.9);button.pin:Show()
                PCS.PutUI(button.label,text)
            else button.pin:Hide() end
            button:ClearAllPoints()
            button:SetPoint(above and "BOTTOMLEFT" or "TOPLEFT",plot,"BOTTOMLEFT",hitLeft,rail+(above and -4 or 4))
            button:SetSize(hitRight-hitLeft,(range and height or 0)+(events and size+2 or 0)+7)
            button:Show();UpdateBadge(button)
            if not plot.pan and button.hovered and GameTooltip and PCS.Read(GameTooltip.GetOwner,GameTooltip)==button then ShowTip(button) end
        elseif button then button:Hide();button.pin:Hide() end
    end
end

-- Both the full and popout Endgame graphs share the normal archive and time projection.
-- Pool by type and screen cell, so a long recording cannot grow the UI.
local function TrackRow(plot,state,kind)
    local row=state.trackRows[kind]
    if row then return row end
    local def=types[kind]
    local compact=plot.compact==true
    row=CreateFrame("Frame",nil,state.trackPanel)
    row:EnableMouse(false);row.marks={}
    row.band=row:CreateTexture(nil,"BACKGROUND",nil,-1)
    row.band:SetPoint("TOPLEFT",row,"TOPLEFT",compact and -114 or -152,0)
    row.band:SetPoint("BOTTOMRIGHT",row,"BOTTOMRIGHT",0,0)
    row.band:SetColorTexture(.48,.56,.68,.045)
    row.guide=row:CreateTexture(nil,"BACKGROUND")
    row.guide:SetPoint("LEFT",row,"LEFT",0,0);row.guide:SetPoint("RIGHT",row,"RIGHT",0,0)
    row.guide:SetHeight(1);row.guide:SetColorTexture(.20,.24,.30,.42)
    row.header=row:CreateTexture(nil,"ARTWORK")
    row.header:SetPoint("LEFT",row,"LEFT",compact and -110 or -148,0);SetIcon(row.header,kind)
    row.title=PCS.UIFont(row,def.label,compact and 9 or 10)
    row.title:SetPoint("LEFT",row,"LEFT",compact and -94 or -129,0);row.title:SetWidth(compact and 88 or 121)
    row.title:SetJustifyH("LEFT");row.title:SetWordWrap(false)
    row.title:SetTextColor(unpack(def.color))
    state.trackRows[kind]=row
    return row
end

local function TrackCaption(mark,plot)
    if not mark.label then mark.label=PCS.UIFont(mark.row,"",9) end
    PCS.PutUI(mark.label,mark.caption)
    local right=mark.pip.markerX>plot.w-46
    if mark.labelRight~=right then
        mark.label:ClearAllPoints()
        mark.label:SetPoint(right and "RIGHT" or "LEFT",mark.pip,right and "LEFT" or "RIGHT",right and -3 or 3,0)
        mark.labelRight=right
    end
end

local function PositionTrackMark(row,plot,state,kind,slot,cell,size,height)
    local mark=row.marks[slot]
    if not mark then
        mark={row=row,pip=row:CreateTexture(nil,"ARTWORK")}
        row.marks[slot]=mark
    end
    local def=types[kind]
    local event=cell.items and cell.items[1]
    local major=state.major[kind]
    local name=cell.itemDetail or event and event[5]
    local pip=mark.pip
    if mark.major~=major or mark.name~=name then
        if major then SetIcon(pip,kind,name)
        else
            pip:SetTexCoord(0,1,0,1);pip:SetVertexColor(1,1,1,1)
            pip:SetColorTexture(def.color[1],def.color[2],def.color[3],1)
        end
        mark.major,mark.name=major,name
    end
    local w,h=major and size or 3,major and size or math.min(size,plot.compact and 7 or 8)
    if mark.w~=w or mark.h~=h then pip:SetSize(w,h);mark.w,mark.h=w,h end
    local x=cell.firstX
    -- Apply the user's placement preference within the type's own row.
    local offset=math.min(3,(height-size)/2)
    local dy=major and (state.onLine and 0 or -offset) or (state.top and offset or -offset)
    Place(pip,plot,x,row.y+dy)
    if cell.lastX-x>=2 then
        if not mark.span then
            mark.span=row:CreateTexture(nil,"BORDER")
            mark.span:SetColorTexture(def.color[1],def.color[2],def.color[3],.65)
            mark.span:SetPoint("LEFT",pip,"CENTER")
        end
        mark.span:SetSize(cell.lastX-x,2);mark.span:Show()
    elseif mark.span then mark.span:Hide() end
    mark.cell=cell
    local text=cell.count>1 and ("×"..PCS.FormatNumber(cell.count)) or
        cell.total and ("+"..PCS.FormatNumber(cell.total)) or def.short or def.label
    mark.caption=text
    if PCS.db.levelXPLabelsAlways or mark.label then
        TrackCaption(mark,plot)
        mark.label:SetShown(PCS.db.levelXPLabelsAlways)
    end
end

local tracksPerPage,compactTracksPerPage=14,6
local function DrawTracks(plot,state)
    local compact=plot.compact==true
    if not state.trackPanel then
        state.trackPanel=CreateFrame("Frame",nil,plot)
        state.trackPanel:SetAllPoints(plot);state.trackPanel:EnableMouse(false)
        state.trackRows={}
        local empty=PCS.UIFont(state.trackPanel,"No visible milestones in this time range",compact and 10 or 12)
        empty:SetPoint("CENTER",plot,"CENTER");empty:SetTextColor(.63,.69,.72)
        state.trackEmpty=empty
        local pager=CreateFrame("Frame",nil,state.trackPanel)
        if compact then pager:SetSize(68,16);pager:SetPoint("TOPLEFT",plot.chart,"TOPLEFT",344,-2)
        else pager:SetSize(134,18);pager:SetPoint("TOPLEFT",plot.chart,"TOPLEFT",340,-5) end
        local function Step(delta)
            state.trackPage=state.trackPage+delta
            PCS.ClearLevelMilestoneHover(plot)
            state.render=state.render+1;DrawTracks(plot,state)
        end
        local btnWidth=compact and 18 or 23
        pager.prev=PCS.ToolbarButton(pager,"<",btnWidth,function() Step(-1) end)
        pager.prev:SetPoint("LEFT",pager,"LEFT")
        pager.next=PCS.ToolbarButton(pager,">",btnWidth,function() Step(1) end)
        pager.next:SetPoint("RIGHT",pager,"RIGHT")
        if compact then pager.prev:SetHeight(16);pager.next:SetHeight(16) end
        pager.label=PCS.UIFont(pager,"",compact and 9 or 10);pager.label:SetPoint("CENTER",pager)
        state.trackPager,state.trackPage=pager,1
    end
    local perPage=compact and compactTracksPerPage or tracksPerPage
    local order=PCS.db.levelMilestoneOrder
    local n=0
    for _,kind in ipairs(order) do
        if state.recordedTracks[kind] or state.awardTracks[kind] then n=n+1 end
    end
    local pages=math.max(1,math.ceil(n/perPage))
    state.trackPage=math.max(1,math.min(pages,state.trackPage))
    local pager=state.trackPager
    pager:SetShown(pages>1)
    if pages>1 then
        PCS.PutUI(pager.label,(compact and "" or "Tracks ")..state.trackPage..(compact and "/" or " / ")..pages)
        pager.prev:SetEnabled(state.trackPage>1);pager.next:SetEnabled(state.trackPage<pages)
    end
    local first=(state.trackPage-1)*perPage
    local reserve=compact and 16 or 24
    local maxRow=compact and 24 or 31
    local height=math.min(maxRow,(plot.h-reserve)/math.max(1,math.min(n,perPage)))
    local size=math.min(compact and 13 or 16,math.max(9,math.floor(height-(compact and 3 or 2))))
    local index=0
    for _,kind in ipairs(order) do
        local cells=state.recordedTracks[kind] or state.awardTracks[kind]
        if cells then index=index+1 end
        if cells and index>first and index<=first+perPage then
            local row=TrackRow(plot,state,kind)
            local y=plot.h-(index-first-.5)*height
            if row.y~=y or row.height~=height then
                row:ClearAllPoints();row:SetPoint("LEFT",plot,"BOTTOMLEFT",0,y)
                row:SetSize(plot.w,height);row.header:SetSize(size,size)
                row.y,row.height=y,height
            end
            row.band:SetShown(index%2==1)
            row:Show()
            for slot,cell in pairs(cells) do PositionTrackMark(row,plot,state,kind,slot,cell,size,height) end
            for slot,mark in pairs(row.marks) do
                if not cells[slot] then
                    mark.cell=nil;mark.pip:Hide()
                    if mark.span then mark.span:Hide() end
                    if mark.label then mark.label:Hide() end
                end
            end
        elseif state.trackRows[kind] then state.trackRows[kind]:Hide() end
    end
    state.trackEmpty:SetShown(n==0);state.trackPanel:Show()
end

local function HoverTrack(plot,state,x,y)
    local context=plot.milestoneHover
    if not context then context={tipOwner=plot,buffer={}};plot.milestoneHover=context end
    local slot=Slot(state,x)
    local nearest,distance
    for _,row in pairs(state.trackRows) do
        if row:IsShown() and math.abs(row.y-y)<=row.height/2 then
            for i=math.max(1,slot-1),math.min(state.count,slot+1) do
                local mark=row.marks[i]
                if mark and mark.cell then
                    local cell=mark.cell
                    local dx=math.max(0,cell.firstX-x,x-cell.lastX)
                    if dx<=8 and (not distance or dx<distance) then nearest,distance=mark,dx end
                end
            end
            break
        end
    end
    if not nearest then PCS.ClearLevelMilestoneHover(plot);return end
    if context.trackMark==nearest and context.render==state.render then return end
    local page=context.trackMark==nearest and context.page or 1
    PCS.ClearLevelMilestoneHover(plot)
    context.trackMark,context.timeline,context.page,context.render=nearest,true,page,state.render
    local cell=nearest.cell
    context.group=cell.ranges and cell or nil
    context.milestones=cell.items and cell or nil
    TrackCaption(nearest,plot)
    nearest.label:Show()
    if plot.compact then plot:EnableMouseWheel(MarkerCount(context)>pageSize) end
    ShowTip(context)
end

function PCS.ScrollLevelMilestoneHover(plot,delta)
    local context=plot.milestoneHover
    if context and MarkerCount(context)>pageSize then
        context.page=(context.page or 1)+(delta>0 and -1 or 1);ShowTip(context)
    end
end

function PCS.HoverLevelMilestones(plot,x,y)
    local state=plot.xpOverlay
    if state and state.showing and state.trackMode and PCS.Number(y) then HoverTrack(plot,state,x,y);return end
    if not state or not state.showing or state.glyphCount==0 or not PCS.Number(y) then
        PCS.ClearLevelMilestoneHover(plot);return
    end
    local context=plot.milestoneHover
    if not context then
        context={tipOwner=plot,buffer={}};plot.milestoneHover=context
    end
    local samePosition=context.x==x and context.y==y
    if samePosition and context.render==state.render then return end
    context.x,context.y,context.render=x,y,state.render
    context.timeline=plot.timelineY~=nil
    local hits,n,count=context.buffer,0,0
    local slot=Slot(state,x)
    local radius=plot.compact and 7 or 8
    local function Test(event)
        if x>=event[4]-radius and x<=(event.lastX or event[4])+radius and math.abs(y-event[9])<=radius then
            n=n+1;hits[n]=event;count=count+(event.count or 1)
        end
    end
    for i=math.max(1,slot-1),math.min(state.count,slot+1) do EachMajor(state,i,Test) end
    for i=n+1,#hits do hits[i]=nil end
    if n==0 then PCS.ClearLevelMilestoneHover(plot,true);return end
    if n>1 then table.sort(hits,function(a,b)
        if a[1]~=b[1] then return state.priority[a[1]]>state.priority[b[1]] end
        if a[4]~=b[4] then return a[4]<b[4] end
        return (a[3] or 0)<(b[3] or 0)
    end) end
    local prior=context.milestones and context.milestones.items
    local same=prior and #prior==n
    if same then for i=1,n do if prior[i]~=hits[i] then same=false;break end end end
    if not same then
        context.buffer=prior or {}
        context.milestones={items=hits,count=count}
        context.page=samePosition and context.page or 1
        if plot.compact then plot:EnableMouseWheel(count>pageSize) end
        ShowTip(context)
    end
end

local function JourneyLevels(plot,model)
    return math.max(1,math.ceil(plot.xLow-axisEpsilon)-1),math.min(model.level,cap-1,math.floor(plot.xHigh+axisEpsilon))
end

local function JourneyMoved(plot,model,previous)
    if not previous or previous.level~=model.level or previous.archived~=model.archived then return true end
    local dx,dy=.25*plot.xSpan/plot.w,.25*model.limit/plot.h
    local first,last=JourneyLevels(plot,model)
    for level=first,last do
        local a,b=previous.journeySegments[level],model.journeySegments[level]
        if previous.milestones[level]~=model.milestones[level] or
            previous.milestones[level+1]~=model.milestones[level+1] or
            (a and a[6]~=nil or false)~=(b and b[6]~=nil or false) then return true end
        if a and b and a[6] and b[6] and (a[2]~=b[2] or a[3]~=b[3] or a[4]~=b[4] or a[6]~=b[6]) then
            if level~=model.level then return true end
            local scope=PCS.history.levels[level]
            if scope and (scope.levelDeaths or scope.levelEvents or scope.levelXPAwards) then
                -- The clamped interpolation is linear between these times.
                -- Re-bin only if live movement can shift a marker visibly.
                local function Shifted(at)
                    local x1,y1=PCS.ProjectLevelJourneySegment(a,at)
                    local x2,y2=PCS.ProjectLevelJourneySegment(b,at)
                    return math.abs(x1-x2)>=dx or math.abs(y1-y2)>=dy
                end
                if Shifted(0) or Shifted(a[2]-a[6]) or Shifted(b[2]-b[6]) or
                    Shifted(a[4]-a[6]) or Shifted(b[4]-b[6]) then return true end
            end
        end
    end
end

function PCS.RefreshLevelXPOverlay(plot)
    local model=plot and plot.model
    if not model or not PCS.db.levelMilestones or not PCS.history or not PCS.Number(model.level) then
        PCS.HideLevelXPOverlay(plot);return
    end
    local timeline=model.mode=="endgame"
    local current=model.mode=="current" or timeline
    local state=plot.xpOverlay
    local trackMode=plot.eventTracks==true
    local binWidth=trackMode and (PCS.db.levelXPLabelsAlways and 74 or 16) or (plot.compact and 62 or 68)
    local count=math.max(1,math.floor(plot.w/binWidth))
    if not state then
        local tickCount=math.max(1,math.min(128,math.floor(plot.w/3)))
        state={count=count,width=plot.w/count,buttons={},glyphs={},glyphCount=0,layers={},
            tickCount=tickCount,tickWidth=plot.w/tickCount,tickRegions={},visible={},major={},priority={}}
        plot.xpOverlay=state
    end
    local level=current and model.level or 0
    local scope=current and PCS.history.levels[level]
    local limit=timeline and plot.xHigh or current and model.xLimit or nil
    local offset=timeline and model.activityOffset or scope and PCS.Number(scope.played) and PCS.Number(scope.elapsed) and
        math.floor((scope.played-scope.elapsed)*100+.5)/100 or 0
    local filter=PCS.levelMilestoneFilterRevision
    if state.filter~=filter then
        state.showXP,state.showRecorded=false,false
        for kind=1,#types do
            local visible=PCS.LevelMilestoneVisible(kind,plot.compact)
            state.visible[kind],state.major[kind]=visible,PCS.LevelMilestoneMajor(kind)
            if visible then
                if types[kind].xp then state.showXP=true else state.showRecorded=true end
            end
        end
        for index,kind in ipairs(PCS.db.levelMilestoneOrder) do state.priority[kind]=#types-index+1 end
    end
    local showXP=state.showXP and (not current or model.level<cap)
    if not (showXP or state.showRecorded) then PCS.HideLevelXPOverlay(plot);return end
    local structural=state.mode~=model.mode or state.trackMode~=trackMode or state.level~=level or state.filter~=filter or state.axisLimit~=model.limit or state.count~=count
    local changed=structural or state.limit~=limit or state.offset~=offset or state.xLow~=plot.xLow or state.xHigh~=plot.xHigh
    if not current and not changed then changed=JourneyMoved(plot,model,state.journeyModel) end
    local atCap=current and model.level==cap
    local sample
    if atCap and state.showRecorded and (changed or state.eventRevision~=PCS.levelMilestoneRevision or state.eventLevel~=model.level) then
        sample=ReadCapWindow(plot,state,model,scope,offset)
        -- Older parts of this append-only log don't change when a new
        -- event lands offscreen. At wide zoom, don't repaint for a shift
        -- smaller than half a pixel unless a visible event enters/leaves.
        local tolerance=plot.xSpan>3600 and plot.xSpan/plot.w*.5 or axisEpsilon
        if not structural and state.xSpan==plot.xSpan and SameCapWindow(state.capWindow,sample) and
            math.abs((plot.xLow-state.xLow)-(offset-state.offset))<=tolerance and
            (not sample.arrival or math.abs(plot.xLow-state.xLow)<=tolerance) then
            changed=false
            state.eventRevision,state.eventLevel=PCS.levelMilestoneRevision,model.level
        end
    end
    if changed then
        state.trackMode=trackMode
        state.count,state.width=count,plot.w/count
        state.tickWidth=plot.w/state.tickCount
        state.mode=model.mode
        state.journeyModel=not current and model or nil
        state.level,state.limit,state.offset,state.filter,state.axisLimit=level,limit,offset,filter,model.limit
        state.xLow,state.xHigh,state.xSpan=plot.xLow,plot.xHigh,plot.xSpan
        state.groups,state.scanned,state.ticks,state.xpEvents={},{},{},{}
        state.awardTracks=trackMode and {} or nil
        state.recordedTracks=trackMode and {} or nil
        state.events,state.minors,state.eventTicks={},{},{}
        state.revision,state.eventRevision=nil,nil
    end
    -- Use one projection for every marker, including newly appended events,
    -- until the line has moved far enough to warrant rebuilding the bins.
    local markerModel=state.journeyModel or model
    local top,onLine=PCS.db.levelXPMarkersTop,PCS.db.levelMilestoneOnLine
    local added=showXP and state.revision~=PCS.levelXPRevision
    if added then
        local first,last=level,level
        if not current then first,last=JourneyLevels(plot,model) end
        Scan(plot,state,markerModel,first,last)
        state.revision=PCS.levelXPRevision
    end
    local eventsChanged=state.showRecorded and (state.eventRevision~=PCS.levelMilestoneRevision or state.eventLevel~=model.level)
    if eventsChanged then
        state.events,state.minors,state.eventTicks={},{},{}
        state.recordedTracks=trackMode and {} or nil
        if atCap then
            sample=sample or ReadCapWindow(plot,state,model,scope,offset)
            DrawCapArchive(plot,state,model,offset,sample)
            state.capWindow,state.capScratch=sample,state.capWindow
        else
            PCS.VisitLevelMilestones(markerModel,offset,state.visible,function(ratio,kind,eventLevel,at,name,height)
                if kind==2 and plot.hideLevelUps then return end
                local value=timeline and math.min(at,model.atLevel) or current and ratio*model.xLimit or 1+ratio*(cap-1)
                local x=PCS.LevelTrackerVisibleX(plot,value)
                if x then AddRecorded(state,{kind,eventLevel,at,x,name,height}) end
            end,timeline and plot.xLow or nil,timeline and plot.xHigh or nil)
        end
        state.eventRevision,state.eventLevel=PCS.levelMilestoneRevision,model.level
    end
    if changed or added or eventsChanged or state.top~=top or state.onLine~=onLine or not state.showing then
        state.top,state.onLine,state.showing=top,onLine,true
        state.render=(state.render or 0)+1
        local size=plot.compact and 11 or 13
        if trackMode then
            DrawTracks(plot,state)
        else
            DrawGlyphs(plot,state,onLine,size)
            DrawRails(plot,state,top,size)
            if state.glyphCount==0 then PCS.ClearLevelMilestoneHover(plot) end
        end
    elseif state.labelsAlways~=PCS.db.levelXPLabelsAlways then
        for _,button in pairs(state.buttons) do UpdateBadge(button) end
    end
    state.labelsAlways=PCS.db.levelXPLabelsAlways
end
