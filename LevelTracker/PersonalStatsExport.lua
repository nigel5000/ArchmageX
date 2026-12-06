local _,PCS=...
local pageSize=12000
local formatName="archmagex-personal-stats"
local specialKey="$luaTable"
local serial=0
local escapes={['"']='\\"',['\\']='\\\\',['\b']='\\b',['\f']='\\f',['\n']='\\n',['\r']='\\r',['\t']='\\t'}

local function Quote(value)
    return '"'..value:gsub('[%z\1-\31\\"]',function(c)
        return escapes[c] or string.format('\\u%04x',c:byte())
    end)..'"'
end

local function Value(v)
    if not PCS.Public(v) then return "null" end
    local kind=type(v)
    if kind=="string" then return Quote(v) end
    if kind=="boolean" then return tostring(v) end
    if PCS.Number(v) then return (string.format("%.17g",v):gsub(",",".")) end
    return "null"
end

local function Export(snapshot,pageBytes)
    local pages,buffer,bytes={},{},0
    local function Flush()
        if bytes==0 then return end
        pages[#pages+1]=table.concat(buffer)
        buffer,bytes={},0
    end
    local function Emit(str)
        while #str>pageBytes-bytes do
            local cut=pageBytes-bytes
            -- Never cut into the middle of a UTF-8 character.
            local nextByte=str:byte(cut+1)
            while cut>0 and nextByte and nextByte>=128 and nextByte<192 do
                cut=cut-1;nextByte=str:byte(cut+1)
            end
            if cut>0 then buffer[#buffer+1]=str:sub(1,cut);bytes=bytes+cut;str=str:sub(cut+1) end
            Flush()
        end
        buffer[#buffer+1]=str;bytes=bytes+#str
    end
    local active,ops={},0
    local function Work()
        ops=ops+1
        if ops>=1800 then ops=0;coroutine.yield() end
    end
    local function Encode(v)
        Work()
        if not PCS.Public(v) or type(v)~="table" or active[v] then Emit(Value(v));return end
        active[v]=true
        local keys,maximum,allNumbers,allStrings={},0,true,true
        for key in pairs(v) do
            Work()
            if PCS.Public(key) then
                local k=type(key)
                if k=="string" or k=="boolean" or PCS.Number(key) then
                    keys[#keys+1]=key
                    if k~="number" or key<1 or math.floor(key)~=key then allNumbers=false
                    else maximum=math.max(maximum,key) end
                    if k~="string" or key==specialKey then allStrings=false end
                end
            end
        end
        local dense=allNumbers and #keys>0 and maximum==#keys
        if dense then
            Emit("[")
            for i=1,maximum do if i>1 then Emit(",") end;Encode(v[i]) end
            Emit("]")
        else
            table.sort(keys,function(a,b)
                local x,y=type(a),type(b)
                if x~=y then return x<y end
                if x=="boolean" then return a==false and b==true end
                return a<b
            end)
            Emit(allStrings and "{" or '{"$luaTable":[')
            for i,key in ipairs(keys) do
                if i>1 then Emit(",") end
                if allStrings then Emit(Quote(key));Emit(":");Encode(v[key])
                else
                    Emit("[");Emit(Value(key));Emit(",");Encode(v[key]);Emit("]")
                end
            end
            Emit(allStrings and "}" or "]}")
        end
        active[v]=nil
    end
    Encode(snapshot)
    Flush()
    return pages
end

function PCS.NewPersonalStatsExport(snapshot)
    return coroutine.create(function() return Export(snapshot,pageSize) end)
end

function PCS.PersonalStatsExportPage(pages,index,exportID)
    if #pages==1 then return pages[1] end
    return '{"format":"'..formatName..'-page","schemaVersion":1,"exportId":'..Quote(exportID)..
        ',"part":'..index..',"parts":'..#pages..',"payload":'..Quote(pages[index])..'}'
end

local function Copy(value,active)
    if not PCS.Public(value) then return end
    if type(value)~="table" then
        if type(value)=="string" or type(value)=="boolean" or PCS.Number(value) then return value end
        return
    end
    if active[value] then return end
    active[value]=true
    local out={}
    for k,v in pairs(value) do
        if PCS.Public(k) and (type(k)=="string" or type(k)=="boolean" or PCS.Number(k)) then out[k]=Copy(v,active) end
    end
    active[value]=nil
    return out
end

local function Snapshot()
    local combat,live,tracker
    if type(ArchmageXPersonalStatsExportSnapshot)=="function" then combat,live=ArchmageXPersonalStatsExportSnapshot() end
    if LevelTracker and type(LevelTracker.ExportSnapshot)=="function" then tracker=LevelTracker.ExportSnapshot() end
    serial=serial+1
    local stamp=PCS.CurrentTimestamp() or 0
    local exportID=tostring(stamp).."-"..serial
    return {format=formatName,schemaVersion=1,exportId=exportID,capturedAt=stamp,addonVersion=PCS.version,
        clientVersion=PCS.Read(GetBuildInfo),
        character={name=PCS.Read(UnitName,"player"),realm=PCS.Read(GetRealmName),level=PCS.Read(UnitLevel,"player"),
            class=PCS.Read(UnitClass,"player")},
        data=Copy(combat,{}),live=Copy(live,{}),levelTracker=Copy(tracker,{})},exportID
end

local function Select(frame)
    if not frame.pages then return end
    frame.edit:SetFocus();frame.edit:HighlightText()
end

local function ShowPage(frame)
    local total=#frame.pages
    local text=PCS.PersonalStatsExportPage(frame.pages,frame.page,frame.exportID)
    frame.pageText=text
    frame.edit:SetHeight(math.max(296,math.ceil(#text/92)*15+20))
    frame.edit:SetText(text)
    if frame.scroll.SetVerticalScroll then frame.scroll:SetVerticalScroll(0) end
    if frame.scrollbar then frame.scrollbar:SetValue(0) end
    if frame.SyncScroll then frame.SyncScroll() end
    PCS.PutUI(frame.status,"Page "..frame.page.." / "..total.."  |  "..PCS.FormatNumber(frame.bytes).." bytes")
    Select(frame)
end

local function Start(frame)
    local snapshot,id=Snapshot()
    frame.exportID,frame.job=id,PCS.NewPersonalStatsExport(snapshot)
    frame.pages,frame.page,frame.pageText=nil,1,""
    frame.edit:ClearFocus();frame.edit:SetText("")
    if frame.SyncScroll then frame.SyncScroll() end
    PCS.PutUI(frame.status,"Preparing export…")
end

local function Create()
    local UI=PCS.UI
    local C=UI.C
    local f=CreateFrame("Frame","LevelTrackerExport",UIParent)
    f:SetSize(700,448);f:SetPoint("CENTER",UIParent,"CENTER",0,0)
    f:SetFrameStrata("FULLSCREEN_DIALOG");UI.Level(f,200,0);f:SetClampedToScreen(true);f:EnableMouse(true)
    PCS.UIPanel(f,.99,{crown=true,corners=true,headerH=38,footerH=44})
    local function Label(text,size,x,y,color)
        local label=PCS.UIFont(f,text,size);label:SetPoint("TOPLEFT",f,"TOPLEFT",x,y)
        if color then label:SetTextColor(color[1],color[2],color[3],color[4] or 1) end
        return label
    end
    local function Button(text,w,x,y,action,style)
        local b=PCS.UIButton(f,text,w,action);b:SetHeight(22);b:SetPoint("TOPLEFT",f,"TOPLEFT",x,y)
        if style then b:SetUIStyle(style) end
        return b
    end
    Label("PERSONAL STATS EXPORT",14.5,46,-13)
    Button("Close",66,617,-12,function() f:Hide() end,"close")
    Label("Character snapshot includes data from the installed tracker and combat addons.",10.5,16,-48,C.muted)
    Label("Press Ctrl+C to copy. For a large export, save each numbered JSON page.",10.5,16,-65,C.muted)
    f.status=Label("",10.5,16,-414,C.muted)

    local codeWell=CreateFrame("Frame",nil,f)
    codeWell:SetPoint("TOPLEFT",f,"TOPLEFT",16,-86)
    codeWell:SetPoint("BOTTOMRIGHT",f,"BOTTOMRIGHT",-16,52)
    UI.Level(codeWell,f,1)
    codeWell.bg=UI.Fill(codeWell,"BACKGROUND",C.well);codeWell.bg:SetAllPoints()
    codeWell.outer=UI.Border(codeWell,C.black,1,"BORDER",0)
    codeWell.border=UI.Border(codeWell,C.border,1,"ARTWORK",1)
    codeWell:EnableMouse(true)

    local scroll=CreateFrame("ScrollFrame",nil,codeWell)
    scroll:SetPoint("TOPLEFT",codeWell,"TOPLEFT",6,-6)
    scroll:SetPoint("BOTTOMRIGHT",codeWell,"BOTTOMRIGHT",-18,6)
    UI.Level(scroll,codeWell,2)
    if scroll.SetClipsChildren then scroll:SetClipsChildren(true) end
    scroll:EnableMouse(true)
    f.scroll=scroll

    local scrollRange=0
    local scrollbar=UI.ScrollBar(codeWell,"VERTICAL",8,298,function(_,value)
        if scroll.SetVerticalScroll then scroll:SetVerticalScroll(value) end
    end)
    scrollbar:SetPoint("TOPRIGHT",codeWell,"TOPRIGHT",-5,-6)
    scrollbar:SetPoint("BOTTOMRIGHT",codeWell,"BOTTOMRIGHT",-5,6)
    UI.Level(scrollbar,codeWell,4)

    local edit=CreateFrame("EditBox",nil,scroll);f.edit=edit
    UI.Level(edit,scroll,1)
    local path=PCS.Read(GameFontNormal and GameFontNormal.GetFont,GameFontNormal)
    if type(path)~="string" or path=="" then path="Fonts\\FRIZQT__.TTF" end
    if not edit:SetFont(path,11,"") then edit:SetFont("Fonts\\FRIZQT__.TTF",11,"") end
    edit:SetTextColor(C.text[1],C.text[2],C.text[3],1)
    edit:SetWidth(642);edit:SetHeight(296);edit:SetMultiLine(true);edit:SetAutoFocus(false);edit:SetMaxLetters(0)

    local function PaintWell()
        codeWell.border:SetColor(edit.hasFocus and C.accentBright or C.border)
    end
    UI.OnTheme(PaintWell)

    local function SyncScroll()
        local viewH=PCS.Read(scroll.GetHeight,scroll) or 298
        local editH=PCS.Read(edit.GetHeight,edit) or 296
        scrollRange=math.max(0,editH-viewH)
        scrollbar:SetMinMaxValues(0,scrollRange)
        scrollbar:SetValue(math.min(scrollbar:GetValue(),scrollRange))
        scrollbar:UpdateThumb(viewH,editH)
        scrollbar:SetShown(scrollRange>1)
    end
    f.codeWell,f.scrollbar,f.SyncScroll=codeWell,scrollbar,SyncScroll

    local function Wheel(_,delta)
        scrollbar:SetValue(math.max(0,math.min(scrollRange,scrollbar:GetValue()-delta*45)))
    end
    for _,target in ipairs({codeWell,scroll,scrollbar}) do
        target:EnableMouseWheel(true);target:SetScript("OnMouseWheel",Wheel)
    end
    codeWell:SetScript("OnMouseDown",function() edit:SetFocus() end)
    scroll:SetScript("OnMouseDown",function() edit:SetFocus() end)

    edit:SetScript("OnEditFocusGained",function(self) self.hasFocus=true;PaintWell() end)
    edit:SetScript("OnEditFocusLost",function(self) self.hasFocus=false;PaintWell() end)
    edit:SetScript("OnEscapePressed",function() f:Hide() end)
    edit:SetScript("OnTextChanged",function(self,edited)
        if edited and f.pageText then self:SetText(f.pageText);self:HighlightText() end
        SyncScroll()
    end)
    scroll:SetScrollChild(edit)
    Button("Previous",80,290,-410,function() if f.pages and f.page>1 then f.page=f.page-1;ShowPage(f) end end)
    Button("Next",70,374,-410,function() if f.pages and f.page<#f.pages then f.page=f.page+1;ShowPage(f) end end)
    Button("Select Text",104,448,-410,function() Select(f) end)
    Button("New Export",114,568,-410,function() Start(f) end,"accent")
    f:SetScript("OnUpdate",function(self)
        local job=self.job
        if not job then return end
        local ok,value=coroutine.resume(job)
        if not ok then
            self.job=nil;PCS.PutUI(self.status,"Could not prepare the export. Try New Export.")
        elseif coroutine.status(job)=="dead" then
            self.job,self.pages,self.bytes=nil,value,0
            for _,page in ipairs(value) do self.bytes=self.bytes+#page end
            ShowPage(self)
        end
    end)
    f:SetScript("OnHide",function(self)
        self.job,self.pages,self.pageText=nil,nil,nil
        self.edit:ClearFocus();self.edit:SetText("")
    end)
    if UISpecialFrames then UISpecialFrames[#UISpecialFrames+1]="LevelTrackerExport" end
    return f
end

function PCS.OpenPersonalStatsExport()
    if not PCS.db then return end
    local f=PCS.exportWindow
    if not f then f=Create();PCS.exportWindow=f end
    f:Show()
    if f.Raise then f:Raise() end
    if not f.job and not f.pages then Start(f) end
end
