local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("LevelTracker") or _AMX
local PAGE=7
local filters={{"all","All"},{"world","Zones"},{"dungeon","Dungeons"},{"raid","Raids"},{"pvp","PvP"}}
local colors={world={.34,.91,.57},dungeon={.32,.66,1},raid={.76,.50,1},pvp={1,.38,.43},other={.65,.72,.76}}
local kindLabels={world="Zone",dungeon="Dungeon",raid="Raid",pvp="PvP",other="Instance"}
local estimateColor={.92,.78,.48}
local muted={.66,.72,.75}
local columns={{"name","Location"},{"recorded","Recorded"},{"recovered","Recovered"},{"estimated","Estimated"},{"total","Total"}}

local function Label(parent,text,size,x,y,width,align)
    local fs=PCS.UIFont(parent,text,size)
    fs:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y)
    fs:SetWidth(width);fs:SetHeight(20);fs:SetJustifyH(align or "LEFT");fs:SetWordWrap(false)
    return fs
end

local function Rect(texture,parent,x,y,w,h)
    texture:ClearAllPoints()
    texture:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y)
    texture:SetSize(w,h)
end

local function Texture(parent,layer,r,g,b,a)
    local texture=parent:CreateTexture(nil,layer)
    texture:SetColorTexture(r,g,b,a)
    return texture
end

local function ChangePage(view,delta)
    view.page=math.max(0,view.page+delta)
    view.paintedAt=nil
    PCS.RefreshHistory()
end

local function RefreshOrder(view)
    view.page,view.paintedAt=0,nil
    PCS.RefreshHistory()
end

local function ShortTime(seconds)
    if seconds>=86400 then return string.format("%gd",seconds/86400)
    elseif seconds>=3600 then return string.format("%gh",seconds/3600)
    elseif seconds>=60 then return string.format("%gm",seconds/60) end
    return seconds.."s"
end

local function ChartStep(seconds)
    local wanted=seconds/4
    for _,step in ipairs({1,5,10,15,30,60,120,180,300,600,900,1800,3600,7200,10800,21600,43200,86400}) do
        if wanted<=step then return step end
    end
    return math.ceil(wanted/86400)*86400
end

local function BuildChart(view,width)
    local C=PCS.UI.C
    local chart=CreateFrame("Frame",nil,view)
    chart:SetPoint("TOPLEFT",view,"TOPLEFT",0,-98);chart:SetSize(width,227)
    local bg=Texture(chart,"BACKGROUND",C.plotBg[1],C.plotBg[2],C.plotBg[3],C.plotBg[4]);bg:SetAllPoints(chart)
    PCS.UI.Border(chart,C.hairline,1,"BORDER",0)
    chart.x=math.floor(width*.26)
    chart.plotWidth=width-chart.x-112
    chart.rows,chart.ticks,chart.gradients={},{},{}
    chart.title=Label(chart,"PLAYED TIME",10.5,12,-8,250)
    chart.title:SetTextColor(unpack(muted))
    chart.legend=Label(chart,"Bright: Recorded     Muted: Recovered",10,width-470,-8,455,"RIGHT")
    chart.legend:SetTextColor(unpack(muted))
    for i=0,4 do
        local x=chart.x+i*chart.plotWidth/4
        local col=i==0 and C.border or C.gridMajor
        local line=Texture(chart,"BORDER",col[1],col[2],col[3],i==0 and .85 or .42)
        Rect(line,chart,x,-35,1,164)
        chart.ticks[i+1]=Label(chart,"",10,x-50,-201,100,"CENTER")
        chart.ticks[i+1]:SetTextColor(unpack(muted))
    end
    local bottom=Texture(chart,"BORDER",C.border[1],C.border[2],C.border[3],.85)
    Rect(bottom,chart,chart.x,-199,chart.plotWidth,1)
    chart.empty=Label(chart,"No time recorded for this view yet.",12,12,-76,width-24,"CENTER")
    chart.empty:SetTextColor(unpack(muted))
    for i=1,PAGE do
        local y=-36-(i-1)*23
        local guide=Texture(chart,"BACKGROUND",C.gridMinor[1],C.gridMinor[2],C.gridMinor[3],.22)
        Rect(guide,chart,chart.x,y-17,chart.plotWidth,1)
        local row={y=y,segments={}}
        row.name=Label(chart,"",11,12,y,chart.x-22,"RIGHT")
        row.total=Label(chart,"",10,width-104,y,92,"RIGHT")
        row.total:SetTextColor(unpack(muted))
        for j=1,3 do
            row.segments[j]={fill=Texture(chart,"ARTWORK",1,1,1,1),edge=Texture(chart,"OVERLAY",1,1,1,1)}
        end
        chart.rows[i]=row
    end
    view.chart=chart
end

local function ColorSegment(chart,segment,color,kind,index)
    local key=kind..index
    if segment.color==key then return end
    local a=index==1 and .74 or index==2 and .37 or .54
    if segment.fill.SetGradient and type(CreateColor)=="function" then
        local pair=chart.gradients[key]
        if not pair then
            pair={CreateColor(color[1],color[2],color[3],a*.38),CreateColor(color[1],color[2],color[3],a)}
            chart.gradients[key]=pair
        end
        segment.fill:SetColorTexture(1,1,1,1)
        segment.fill:SetGradient("VERTICAL",pair[1],pair[2])
    else segment.fill:SetColorTexture(color[1],color[2],color[3],a) end
    segment.edge:SetColorTexture(color[1],color[2],color[3],index==1 and .95 or a)
    segment.color=key
end

local function PaintChart(chart,rows,offset,names,largest)
    local put=PCS.PutUI
    chart.empty:SetShown(#rows==0)
    local step=ChartStep(largest)
    local units=chart.plotWidth/(step*4)
    for i,tick in ipairs(chart.ticks) do put(tick,ShortTime((i-1)*step)) end
    for i,row in ipairs(chart.rows) do
        local item=rows[offset+i]
        row.name:SetShown(item~=nil);row.total:SetShown(item~=nil)
        if item then
            put(row.name,names[item])
            put(row.total,PCS.FormatPlayedTime(item.total))
            row.name:SetTextColor(unpack(colors[item.kind] or colors.other))
        end
        local x=chart.x
        for j,segment in ipairs(row.segments) do
            local value=item and item[columns[j+1][1]] or 0
            local width=value*units
            segment.fill:SetShown(width>0);segment.edge:SetShown(width>0)
            if width>0 then
                local color=j==3 and estimateColor or colors[item.kind] or colors.other
                ColorSegment(chart,segment,color,item.kind,j)
                Rect(segment.fill,chart,x,row.y-4,width,13)
                Rect(segment.edge,chart,x,row.y-4,width,1)
                x=x+width
            end
        end
    end
end

local function ApplyColumnLayout(view,showEstimated)
    showEstimated=showEstimated==true
    if view.colLayout==showEstimated then return end
    view.colLayout=showEstimated
    local w=view.bodyWidth
    local widths,xs
    if showEstimated then
        widths={math.floor(w*.35),math.floor(w*.15),math.floor(w*.17),math.floor(w*.16)}
        widths[5]=w-20-widths[1]-widths[2]-widths[3]-widths[4]
        xs={8}
        for i=2,5 do xs[i]=xs[i-1]+widths[i-1] end
    else
        local w1,w2,w3=math.floor(w*.44),math.floor(w*.18),math.floor(w*.19)
        local w5=w-20-w1-w2-w3
        widths={w1,w2,w3,0,w5}
        xs={8,8+w1,8+w1+w2,0,8+w1+w2+w3}
    end
    for i,def in ipairs(columns) do
        local header=view.headers[def[1]]
        local visible=i~=4 or showEstimated
        header:SetShown(visible)
        if visible then
            header:ClearAllPoints()
            header:SetPoint("TOPLEFT",view,"TOPLEFT",xs[i],-335)
            header:SetWidth(widths[i]-6)
        end
    end
    for _,row in ipairs(view.rows) do
        for j=1,5 do
            local cell=row.cells[j]
            local visible=j~=4 or showEstimated
            cell:SetShown(visible)
            if visible then
                cell:ClearAllPoints()
                cell:SetPoint("TOPLEFT",row,"TOPLEFT",xs[j],-1)
                cell:SetWidth(widths[j]-8)
            end
        end
    end
    PCS.PutUI(view.chart.legend,showEstimated and
        "Bright: Recorded     Muted: Recovered     Gold: Estimated" or
        "Bright: Recorded     Muted: Recovered")
end

local function Build(frame)
    local C=PCS.UI.C
    local view=CreateFrame("Frame",nil,frame)
    view:SetPoint("TOPLEFT",frame,"TOPLEFT",16,-88)
    view:SetSize(frame.bodyWidth,552)
    view.bodyWidth=frame.bodyWidth
    view.page,view.rows,view.filterKey,view.filters,view.headers=0,{},"all",{},{}
    Label(view,"TIME BY LOCATION",16,0,0,frame.bodyWidth-340)
    for i,def in ipairs(filters) do
        local key,text=def[1],def[2]
        local button=PCS.UIButton(view,text,87,function()
            view.filterKey=key
            RefreshOrder(view)
        end)
        button:SetPoint("TOPLEFT",view,"TOPLEFT",(i-1)*94,-27)
        button:SetHeight(23)
        view.filters[key]=button
    end
    view.summary=Label(view,"",11,0,-56,frame.bodyWidth)
    view.current=Label(view,"",10,0,-75,frame.bodyWidth)
    view.current:SetTextColor(unpack(muted))
    BuildChart(view,frame.bodyWidth)

    local widths={math.floor(frame.bodyWidth*.35),math.floor(frame.bodyWidth*.15),math.floor(frame.bodyWidth*.17),math.floor(frame.bodyWidth*.16)}
    widths[5]=frame.bodyWidth-20-widths[1]-widths[2]-widths[3]-widths[4]
    local xs={8}
    for i=2,5 do xs[i]=xs[i-1]+widths[i-1] end
    for i,def in ipairs(columns) do
        local key,text=def[1],def[2]
        local button=PCS.UIButton(view,text,widths[i]-6,function()
            PCS.SetLocationSort(view.filterKey,key)
            RefreshOrder(view)
        end)
        button:SetPoint("TOPLEFT",view,"TOPLEFT",xs[i],-335);button:SetHeight(23)
        button.label:ClearAllPoints()
        local align=i==1 and "LEFT" or "RIGHT"
        button.label:SetPoint(align,button,align,i==1 and 4 or -4,0)
        view.headers[key]=button
    end
    for i=1,PAGE do
        local row=CreateFrame("Frame",nil,view)
        row:SetPoint("TOPLEFT",view,"TOPLEFT",0,-361-(i-1)*23)
        row:SetSize(frame.bodyWidth,21)
        local shade=i%2==0 and C.card or C.cardAlt
        local bg=Texture(row,"BACKGROUND",shade[1],shade[2],shade[3],0.96)
        bg:SetAllPoints(row)
        local sep=Texture(row,"BORDER",C.hairline[1],C.hairline[2],C.hairline[3],0.45)
        sep:SetPoint("BOTTOMLEFT",row,"BOTTOMLEFT",0,0);sep:SetPoint("BOTTOMRIGHT",row,"BOTTOMRIGHT",0,0);sep:SetHeight(1)
        row.cells={}
        for j=1,5 do row.cells[j]=Label(row,"",11,xs[j],-1,widths[j]-8,j>1 and "RIGHT" or "LEFT") end
        row.cells[3]:SetTextColor(.53,.77,1)
        row.cells[4]:SetTextColor(unpack(estimateColor))
        view.rows[i]=row
    end
    view.previous=PCS.UIButton(view,"<",27,function() ChangePage(view,-1) end)
    view.previous:SetPoint("BOTTOMLEFT",view,"BOTTOMLEFT",0,2)
    view.next=PCS.UIButton(view,">",27,function() ChangePage(view,1) end)
    view.next:SetPoint("BOTTOMLEFT",view,"BOTTOMLEFT",126,2)
    view.pageLabel=Label(view,"",10,33,-531,87,"CENTER")
    view.sortHelp=Label(view,"Click a column to sort the chart and table",10,168,-531,frame.bodyWidth-168)
    view.sortHelp:SetTextColor(unpack(muted))
    view.estimate=PCS.UIButton(view,"Apply Earlier Estimate",169,function()
        local data=PCS.ZoneTimeList()
        PCS.SetZoneTimeEstimate(not data.applied)
        RefreshOrder(view)
    end)
    view.estimate:SetPoint("TOPRIGHT",view,"TOPRIGHT",0,0)
    view.estimate:SetHeight(23)
    view.estimate:Hide()
    view.imported=PCS.UIButton(view,"Imported Zones",132,function()
        view.showImported=not view.showImported
        RefreshOrder(view)
    end)
    view.imported:SetPoint("TOPRIGHT",view,"TOPRIGHT",0,0)
    view.imported:SetHeight(23)
    ApplyColumnLayout(view,false)
    view:EnableMouseWheel(true)
    view:SetScript("OnMouseWheel",function(_,delta) ChangePage(view,delta<0 and 1 or -1) end)
    frame.zoneView=view
    return view
end

local function Duration(value)
    return value>=1 and PCS.FormatPlayedTime(value) or "--"
end

function PCS.RenderZoneTime(frame)
    local view=frame.zoneView or Build(frame)
    if not view:IsShown() then view:Show();view.paintedAt=nil end
    local now=PCS.Read(GetTime)
    local second=PCS.Number(now) and math.floor(now) or nil
    if second and second==view.paintedAt then return end
    view.paintedAt=second
    local hasImport=PCS.ImportedZoneTime()~=nil
    if not hasImport then view.showImported=nil end
    view.imported:SetShown(hasImport)
    local data=PCS.ZoneTimeList(view.showImported)
    local put=PCS.PutUI
    put(view.imported.label,view.showImported and "Current Zones" or "Imported Zones")
    local filter=view.filterKey
    local rows,names,counts={}, {}, {}
    local largest,recorded,recovered=0,0,0
    local hasEstimates=data.applied==true and (data.estimated or 0)>0
    for _,row in ipairs(data.rows) do
        if filter=="all" or row.kind==filter then
            rows[#rows+1]=row
            counts[row.name]=(counts[row.name] or 0)+1
            largest=math.max(largest,row.total)
            recorded=recorded+row.recorded;recovered=recovered+row.recovered
            if (row.estimated or 0)>0 then hasEstimates=true end
        end
    end
    view.hasEstimates=hasEstimates
    ApplyColumnLayout(view,hasEstimates)
    for _,row in ipairs(rows) do
        names[row]=row.name..(counts[row.name]>1 and (" ("..kindLabels[row.kind]..")") or "")..
            (row.inferred>0 and " ~" or "")
    end
    local sortKey,descending=PCS.GetLocationSort(filter)
    if sortKey=="estimated" and not hasEstimates then sortKey,descending="total",true end
    table.sort(rows,function(a,b)
        local av,bv=a[sortKey],b[sortKey]
        if sortKey=="name" then av,bv=av:lower(),bv:lower() end
        if av~=bv then
            if descending then return av>bv else return av<bv end
        end
        if a.name~=b.name then return a.name<b.name end
        return a.kind<b.kind
    end)
    for key,button in pairs(view.filters) do
        button:SetSemanticColor(colors[key] or PCS.UI.C.accent,key==filter)
    end
    for _,def in ipairs(columns) do
        local key,text=def[1],def[2]
        local selected=key==sortKey
        put(view.headers[key].label,text..(selected and (descending and " v" or " ^") or ""))
        PCS.HighlightTrackerButton(view.headers[key],selected)
    end
    local summary="Recorded: "..PCS.FormatPlayedTime(recorded)
    if recovered>0 then summary=summary.."   |   Recovered: "..PCS.FormatPlayedTime(recovered) end
    if data.pending then summary=summary.."   |   Waiting for /played to recover earlier instance time" end
    local worldView=filter=="all" or filter=="world"
    if worldView and hasEstimates and (data.estimated or 0)>0 then
        summary=summary.."   |   Estimated: "..PCS.FormatPlayedTime(data.estimated)
    end
    put(view.summary,summary)
    put(view.current,view.showImported and "Imported snapshot" or (data.current and ("Current location: "..data.current) or "Current location unavailable")..
        (data.unresolved and data.unresolved>=1 and ("   |   Unidentified time since tracking: "..PCS.FormatPlayedTime(data.unresolved)) or "")..
        (data.unanchored and "   |   Some older instance spans could not be dated" or ""))
    view.estimate:Hide()
    local count=#rows
    local lastPage=math.max(0,math.floor((count-1)/PAGE))
    view.page=math.min(view.page,lastPage)
    local offset=view.page*PAGE
    PaintChart(view.chart,rows,offset,names,largest)
    for i,row in ipairs(view.rows) do
        local item=rows[offset+i]
        row:SetShown(item~=nil)
        if item then
            put(row.cells[1],names[item])
            for j=2,5 do put(row.cells[j],Duration(item[columns[j][1]])) end
            if item.name==data.current and item.kind==data.currentKind then
                row.cells[1]:SetTextColor(unpack(colors[item.kind] or colors.other))
            else row.cells[1]:SetTextColor(.93,.93,.93) end
        end
    end
    view.previous:SetShown(view.page>0)
    view.next:SetShown(view.page<lastPage)
    put(view.pageLabel,count>0 and ((offset+1).."-"..math.min(count,offset+PAGE).." / "..count) or "")
end
