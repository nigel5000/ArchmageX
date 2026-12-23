local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("PersonalCombatStats") or _AMX
local width,height=900,434
local plotX,plotY,plotWidth,plotHeight=125,87,751,263
local barPage,textPage=32,11
local muted={.66,.72,.75}
local green={.34,.91,.57}
local amber={.92,.78,.48}
local sessionOnly={compareSession=true,averageSessionGold=true,recentTrend=true}

local function Label(parent,text,size,x,y,w,align)
    local label=PCS.UIFont(parent,text,size)
    label:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y)
    label:SetWidth(w);label:SetHeight(18)
    label:SetJustifyH(align or "LEFT");label:SetWordWrap(false)
    return label
end

local function Texture(parent,layer,r,g,b,a)
    local texture=parent:CreateTexture(nil,layer)
    texture:SetColorTexture(r,g,b,a)
    return texture
end

local function Rect(texture,parent,x,y,w,h)
    texture:ClearAllPoints()
    texture:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y)
    texture:SetSize(w,h)
end

local function AxisValue(def,value)
    local id=def.id
    local field=def.format=="map" and def.formula:match("^map:[^:]+:(.+)$")
    if id=="spellUsage" or id=="hit" or id=="spellhit" or id=="crit" or id=="spellcrit" then
        return PCS.FormatNumber(value,1).."%"
    elseif PCS.moneyRows[id] or id=="bestGoldZone" or def.format=="money" or field=="goldNet" then
        return PCS.FormatGold(value,true)
    elseif id=="distance" then return PCS.FormatDistance(value)
    elseif id=="timeToLevel" then return PCS.FormatPlayedTime(value)
    elseif field then return PCS.CatalogMapAmount(field,value)
    elseif def.catalog then return PCS.CatalogFormatValue(id,value)
    end
    return PCS.FormatNumber(value,(id=="healthPer5" or id=="manaPer5") and 1 or 0)
end

local function AxisRange(low,high)
    local range=high-low
    local wanted=range>0 and range/4 or 1
    local base=10^math.floor(math.log10(wanted))
    local fraction=wanted/base
    local step=base*(fraction<=1 and 1 or fraction<=2 and 2 or fraction<=5 and 5 or 10)
    return math.floor(low/step)*step,range==0 and step or math.ceil(high/step)*step,step
end

local function ReadLevels(id)
    local entries,low,high,hasNumbers={},0,0,false
    for level,scope in pairs(PCS.history.levels) do
        local value,number,reason
        if sessionOnly[id] then
            value,reason="--","This stat summarizes saved sessions."
        else
            value,number=PCS.StatValue(id,scope)
            reason=PCS.HistoryDesyncReason(scope,id)
            if not reason and scope.partialStats then reason="Tracking began partway through this level." end
        end
        if PCS.Number(number) then
            low,high,hasNumbers=math.min(low,number),math.max(high,number),true
        else number=nil end
        entries[#entries+1]={level=level,value=value,number=number,reason=reason}
    end
    table.sort(entries,function(a,b) return a.level<b.level end)
    return entries,hasNumbers,AxisRange(low,high)
end

local function EntryTooltip(widget)
    local entry=widget.entry
    if not entry or not GameTooltip or PCS.Read(GameTooltip.IsForbidden,GameTooltip)~=false then return end
    GameTooltip:SetOwner(widget,"ANCHOR_TOP")
    GameTooltip:SetText("Level "..entry.level,1,.82,0)
    GameTooltip:AddLine(entry.value=="--" and "No value recorded" or entry.value,1,1,1,true)
    if entry.reason then GameTooltip:AddLine(entry.reason,amber[1],amber[2],amber[3],true) end
    GameTooltip:Show()
end

local function HoverEntry(widget)
    widget:EnableMouse(true)
    widget:SetScript("OnEnter",EntryTooltip)
    widget:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
end

local function Paint(frame)
    local data=frame.entries
    local count=frame.numeric and barPage or textPage
    local pageMax=math.max(0,math.floor((#data-1)/count))
    frame.page=math.max(0,math.min(pageMax,frame.page))
    local first,last=frame.page*count+1,math.min(#data,(frame.page+1)*count)
    PCS.PutUI(frame.pageLabel,#data>0 and ("Levels %d–%d"):format(data[first].level,data[last].level) or "")
    frame.prev:SetEnabled(frame.page>0)
    frame.next:SetEnabled(frame.page<pageMax)
    frame.plot:SetShown(frame.numeric and #data>0)
    frame.list:SetShown(not frame.numeric and #data>0)
    frame.empty:SetShown(#data==0)
    PCS.PutUI(frame.legend,frame.numeric and "Gold: partial coverage    Gray dash: unavailable    Hover for saved values" or
        "Hover a level for the saved value and coverage")
    PCS.PutUI(frame.favorite.label,PCS.db.favorites[frame.def.id] and "Remove Favorite" or "Add Favorite")
    local caption="Recorded levels"
    if frame.def.id=="spellUsage" then caption="Share of casts for the most-used spell at each level"
    elseif frame.def.format=="map" or frame.def.id=="bestXPZone" or frame.def.id=="bestGoldZone" then
        caption="Value of the top entry at each level"
    elseif not frame.numeric and #data>0 then caption="Saved values by level" end
    PCS.PutUI(frame.caption,caption)
    if not frame.numeric then
        for i,row in ipairs(frame.textRows) do
            local entry=data[first+i-1]
            row.entry=entry
            row:SetShown(entry~=nil)
            if entry then
                PCS.PutUI(row.level,"Level "..entry.level)
                PCS.PutUI(row.value,entry.value=="--" and "Unavailable" or entry.value)
                row.value:SetTextColor(unpack(entry.reason and amber or muted))
            end
        end
        return
    end
    local low,high,step=frame.low,frame.high,frame.step
    local function Y(value) return plotHeight-(value-low)/(high-low)*plotHeight end
    for i,tick in ipairs(frame.ticks) do
        local value=low+(i-1)*step
        local visible=value<=high+step*.01
        tick.line:SetShown(visible);tick.label:SetShown(visible)
        if visible then
            local y=Y(value)
            Rect(tick.line,frame.plot,0,y,plotWidth,1)
            tick.label:ClearAllPoints()
            tick.label:SetPoint("RIGHT",tick.line,"LEFT",-8,0)
            PCS.PutUI(tick.label,AxisValue(frame.def,math.abs(value)<step*.001 and 0 or value))
        end
    end
    local slot=plotWidth/math.max(1,math.max(8,last-first+1))
    local baseline=Y(0)
    for i,row in ipairs(frame.bars) do
        local entry=data[first+i-1]
        row.entry=entry
        row:SetShown(entry~=nil and i<=count)
        if entry and i<=count then
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT",frame.plot,"TOPLEFT",(i-1)*slot,0)
            row:SetSize(slot,plotHeight+23)
            PCS.PutUI(row.label,tostring(entry.level))
            local value=entry.number
            local color=entry.reason and amber or green
            local barWidth=math.min(36,slot*.72)
            local barX=(slot-barWidth)*.5
            local top=value and math.min(Y(value),baseline) or baseline
            local barHeight=value and math.max(1,math.abs(Y(value)-baseline)) or 1
            row.fill:SetShown(value~=nil);row.edge:SetShown(value~=nil)
            row.missing:SetShown(value==nil)
            if value then
                if row.fill.SetGradient and type(CreateColor)=="function" then
                    row.fill:SetGradient("VERTICAL",CreateColor(color[1],color[2],color[3],.28),
                        CreateColor(color[1],color[2],color[3],.77))
                else row.fill:SetColorTexture(color[1],color[2],color[3],.72) end
                row.edge:SetColorTexture(color[1],color[2],color[3],.95)
                Rect(row.fill,row,barX,top,barWidth,barHeight)
                Rect(row.edge,row,barX,value<0 and top+barHeight-1 or top,barWidth,1)
            else Rect(row.missing,row,(slot-7)*.5,baseline,7,1) end
        end
    end
end

local function LoadLevels(frame)
    frame.entries,frame.numeric,frame.low,frame.high,frame.step=ReadLevels(frame.def.id)
    Paint(frame)
end

local function Create()
    local UI=PCS.UI
    local C=UI.C
    local frame=CreateFrame("Frame","PersonalCombatStatsBreakdown",UIParent)
    frame:SetSize(width,height);frame:SetPoint("CENTER",UIParent,"CENTER",0,0)
    frame:SetScale(math.min(1,(UIParent:GetWidth()-30)/width,(UIParent:GetHeight()-30)/height))
    frame:SetFrameStrata("FULLSCREEN_DIALOG");frame:SetClampedToScreen(true)
    if ArchmageX and ArchmageX.MakeToplevel then ArchmageX.MakeToplevel(frame) elseif frame.SetToplevel then frame:SetToplevel(true) end
    frame:EnableMouse(true);frame:SetMovable(true);frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart",function(self) self:StartMoving() end)
    frame:SetScript("OnDragStop",function(self) self:StopMovingOrSizing() end)
    PCS.UIPanel(frame,.98,{crown=true,corners=true,headerH=38,footerH=38})
    local function Button(text,w,x,y,action,style)
        local button=PCS.UIButton(frame,text,w,action,style)
        button:SetPoint("TOPLEFT",frame,"TOPLEFT",x,-y)
        return button
    end
    frame.title=Label(frame,"",14.5,46,-13,470)
    frame.caption=Label(frame,"",10.5,18,-48,width-36)
    frame.caption:SetTextColor(unpack(C.muted))
    frame.favorite=Button("Add Favorite",124,542,12,function() PCS.ToggleStatFavorite(frame.def.id) end)
    frame.details=Button("Details",62,674,12,function()
        frame:Hide();PCS.ShowCatalogReport(frame.def.id,frame.scope)
    end)
    Button("Refresh",72,744,12,function() PCS.PollHistory();LoadLevels(frame) end,"accent")
    Button("Close",62,824,12,function() frame:Hide() end,"close")
    frame.plot=CreateFrame("Frame",nil,frame)
    frame.plot:SetPoint("TOPLEFT",frame,"TOPLEFT",plotX,-plotY);frame.plot:SetSize(plotWidth,plotHeight)
    UI.Fill(frame.plot,"BACKGROUND",C.plotBg,0):SetAllPoints()
    UI.Border(frame.plot,C.hairline,1,"BORDER",0)
    local sheen=UI.Fill(frame.plot,"BORDER",C.sheen,1);sheen:SetPoint("TOPLEFT",1,-1);sheen:SetPoint("TOPRIGHT",-1,-1);sheen:SetHeight(1)
    frame.ticks,frame.bars={},{}
    for i=1,7 do
        local line=Texture(frame.plot,"BORDER",C.gridMajor[1],C.gridMajor[2],C.gridMajor[3],C.gridMajor[4])
        local label=Label(frame.plot,"",10,0,0,107,"RIGHT")
        label:SetTextColor(unpack(C.muted));frame.ticks[i]={line=line,label=label}
    end
    for i=1,barPage do
        local bar=CreateFrame("Frame",nil,frame.plot)
        bar.label=PCS.UIFont(bar,"",10);bar.label:SetPoint("TOP",bar,"TOP",0,-plotHeight-7)
        bar.fill=Texture(bar,"ARTWORK",1,1,1,1)
        bar.edge=Texture(bar,"OVERLAY",1,1,1,1)
        bar.missing=Texture(bar,"ARTWORK",.50,.54,.57,.8)
        HoverEntry(bar);frame.bars[i]=bar
    end
    frame.list=CreateFrame("Frame",nil,frame)
    frame.list:SetPoint("TOPLEFT",frame,"TOPLEFT",20,-plotY);frame.list:SetSize(width-40,plotHeight)
    UI.Fill(frame.list,"BACKGROUND",C.well,0):SetAllPoints()
    UI.Border(frame.list,C.hairline,1,"BORDER",0)
    frame.textRows={}
    for i=1,textPage do
        local row=CreateFrame("Frame",nil,frame.list)
        row:SetPoint("TOPLEFT",frame.list,"TOPLEFT",1,-1-(i-1)*24);row:SetSize(width-42,23)
        UI.Fill(row,"BACKGROUND",i%2==0 and C.cardAlt or C.card,0):SetAllPoints()
        row.level=Label(row,"",11,8,-2,95)
        row.value=Label(row,"",11,108,-2,width-170)
        HoverEntry(row);frame.textRows[i]=row
    end
    frame.empty=Label(frame,"No level history has been recorded yet.",12,20,-155,width-40,"CENTER")
    frame.prev=Button("<",30,20,398,function() frame.page=frame.page-1;Paint(frame) end)
    frame.next=Button(">",30,168,398,function() frame.page=frame.page+1;Paint(frame) end)
    frame.pageLabel=Label(frame,"",11,54,-401,110,"CENTER")
    frame.legend=Label(frame,"",10,223,-401,653,"RIGHT")
    frame.legend:SetTextColor(unpack(C.muted))
    frame:Hide()
    if type(UISpecialFrames)=="table" then table.insert(UISpecialFrames,"PersonalCombatStatsBreakdown") end
    PCS.statBreakdown=frame
    return frame
end

function PCS.ToggleStatFavorite(id)
    if not PCS.rowDefinitions[id] then return end
    local favorites=PCS.db.favorites
    favorites[id]=not favorites[id] or nil
    if PCS.liveVisible and PCS.db.liveFavoritesOnly then PCS.RefreshUI()
    else PCS.RefreshHistory() end
    local frame=PCS.statBreakdown
    if frame and frame:IsShown() and frame.def.id==id then
        PCS.PutUI(frame.favorite.label,favorites[id] and "Remove Favorite" or "Add Favorite")
    end
end

function PCS.OpenStatBreakdown(id,scope)
    local def=PCS.rowDefinitions[id]
    if not def or not PCS.history then return end
    local frame=PCS.statBreakdown or Create()
    frame.def,frame.page,frame.scope=def,0,scope
    PCS.PutUI(frame.title,PCS.RowName(def).." by Level")
    frame.details:SetShown(def.catalog==true)
    LoadLevels(frame)
    frame:Show()
    if frame.Raise then frame:Raise() end
end
