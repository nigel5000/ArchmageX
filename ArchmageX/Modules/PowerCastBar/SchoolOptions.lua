local _, _AMX = ...; local M = _AMX and _AMX.Module and _AMX.Module("PowerCastBar") or _AMX
local panel,rows,status,scanner,tailShare
local scannerFields={}
local colorLabels={progressColor="Progress Color",backgroundBar="Background Bar",
    scannerHead="Scanner Head",scannerGlow="Scanner Glow",scannerTail="Scanner Tail"}
local function Label(parent,text,x,y,size,color)
    local UI=M.UI
    local font=UI.Font(parent,size or 11,color or UI.C.text,"LEFT")
    font:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y);font:SetText(text)
    return font
end
local function Feedback(text)
    if status then status:SetText(text or "") end
end
local function CurrentColor(key)
    return colorLabels[key] and M.db[key] or M.db.schoolColors[key]
end
local function SetColor(key,value)
    if not colorLabels[key] then return M.SetSchoolColor(key,value) end
    local hex=M.NormalizeHex(value)
    if not hex then return false end
    M.db[key]=hex
    M.ApplyOptions()
    return true
end

function M.RefreshSchoolOptions()
    if not panel then return end
    for school,row in pairs(rows) do
        local hex=CurrentColor(school)
        if not row.edit:HasFocus() then row.edit:SetText("#"..hex) end
        row.swatch:SetColorTexture(M.HexRGB(hex))
    end
    for key,edit in pairs(scannerFields) do
        if not edit:HasFocus() then edit:SetText(tostring(M.db[key])) end
    end
    tailShare:SetText(tostring(100-M.db.scannerGlowPercent).."% tail")
    scanner:RefreshColors()
end

local function Picker(school)
    if not ColorPickerFrame then
        M.Safe(C_AddOns and C_AddOns.LoadAddOn or LoadAddOn,"Blizzard_ColorPickerFrame")
    end
    local picker=ColorPickerFrame
    if not picker then Feedback("Color picker unavailable. Enter a hex value instead.");return end
    local original=CurrentColor(school)
    local r,g,b=M.HexRGB(original)
    local function Change()
        if type(picker.GetColorRGB)~="function" then return end
        local ok,red,green,blue=pcall(picker.GetColorRGB,picker)
        local hex=ok and M.RGBHex(red,green,blue)
        if hex then SetColor(school,hex);Feedback() end
    end
    local function Cancel() SetColor(school,original);Feedback() end
    local info={r=r,g=g,b=b,hasOpacity=false,swatchFunc=Change,cancelFunc=Cancel,
        previousValues={r=r,g=g,b=b}}
    if type(picker.SetupColorPickerAndShow)=="function" then
        if not M.Method(picker,"SetupColorPickerAndShow",info) then Feedback("Color picker unavailable. Enter a hex value instead.") end
    elseif type(picker.SetColorRGB)=="function" then
        picker:Hide()
        picker.func,picker.opacityFunc,picker.cancelFunc=Change,nil,Cancel
        picker.hasOpacity=false
        picker.previousValues={r,g,b}
        picker:SetColorRGB(r,g,b)
        picker:Show()
    else Feedback("Color picker unavailable. Enter a hex value instead.") end
end

local function ScannerField(key,title,y,hint)
    Label(panel,title,18,y-5)
    local edit=M.UI.EditBox(panel,154,y,68,24,6)
    scannerFields[key]=edit
    edit:SetScript("OnEditFocusLost",function(self)
        if self._setFocusVisual then self._setFocusVisual(false) end
        local number=M.NormalizeNumber(key,tonumber(self:GetText()))
        if number then M.db[key]=number;Feedback()
        else Feedback(key=="scannerSeconds" and "Enter the seconds for one pass across the bar." or "Enter a percentage from 0 to 100.") end
        self:SetText(tostring(M.db[key]))
        if key=="scannerGlowPercent" then tailShare:SetText(tostring(100-M.db[key]).."% tail") end
    end)
    edit:SetScript("OnEnterPressed",function(self) self:ClearFocus() end)
    edit:SetScript("OnEscapePressed",function(self)
        self:SetText(tostring(M.db[key]));self:ClearFocus()
    end)
    return Label(panel,hint,236,y-5,10,M.UI.C.muted)
end

local function NewPanel()
    local UI=M.UI
    local parent=M.optionsPanel or UIParent
    panel=CreateFrame("Frame","PowerCastBarSchoolColors",parent)
    M.schoolColorWindow=panel
    panel:Hide()
    panel:SetPoint("CENTER",UIParent,"CENTER",0,0)
    UI.StyleWindow(panel,"CAST BAR COLORS","SCHOOLS & SCANNER",396,650,function() panel:Hide() end)
    panel:SetFrameLevel(parent:GetFrameLevel()+10)
    if UISpecialFrames then UISpecialFrames[#UISpecialFrames+1]=panel:GetName() end
    parent:HookScript("OnHide",function() panel:Hide() end)
    rows={}
    local order={}
    for _,school in ipairs(M.schoolOrder) do order[#order+1]=school end
    order[#order+1]="progressColor"
    order[#order+1]="backgroundBar"
    order[#order+1]="scannerHead"
    order[#order+1]="scannerGlow"
    order[#order+1]="scannerTail"
    for i,school in ipairs(order) do
        local y=-52-(i-1)*30
        if school=="scannerHead" then UI.Section(panel,"CLEARCASTING SCANNER",18,y-2,360) end
        if i>#M.schoolOrder+2 then y=y-26 end
        Label(panel,M.schoolLabels[school] or colorLabels[school],18,y-5)
        local edit=UI.EditBox(panel,154,y,106,24,7)
        local button=CreateFrame("Button",nil,panel)
        button:SetPoint("TOPLEFT",280,y);button:SetSize(44,24)
        local swBg=UI.Fill(button,"BACKGROUND",UI.C.well);swBg:SetAllPoints()
        local swBorder=UI.Border(button,UI.C.border,1,"BORDER",0)
        local swatch=button:CreateTexture(nil,"ARTWORK")
        swatch:SetPoint("TOPLEFT",2,-2);swatch:SetPoint("BOTTOMRIGHT",-2,2)
        button:SetScript("OnEnter",function() swBorder:SetColor(UI.C.accentBright) end)
        button:SetScript("OnLeave",function() swBorder:SetColor(UI.C.border) end)
        rows[school]={edit=edit,swatch=swatch,button=button}
        button:SetScript("OnClick",function() edit:ClearFocus();Picker(school) end)
        edit:SetScript("OnEditFocusLost",function(self)
            if self._setFocusVisual then self._setFocusVisual(false) end
            if SetColor(school,self:GetText()) then Feedback()
            else Feedback("Use six hex digits, for example #82CFF2.") end
            self:SetText("#"..CurrentColor(school))
        end)
        edit:SetScript("OnEnterPressed",function(self) self:ClearFocus() end)
        edit:SetScript("OnEscapePressed",function(self)
            self:SetText("#"..CurrentColor(school));self:ClearFocus()
        end)
    end
    ScannerField("scannerSeconds","Seconds per sweep",-468,"0.2 to 4 seconds")
    ScannerField("scannerTrailPercent","Trail length (%)",-498,"of the bar")
    tailShare=ScannerField("scannerGlowPercent","Glow share (%)",-528,"")
    scanner=M.NewScanner(panel)
    scanner:SetPoint("TOPLEFT",18,-563);scanner:SetSize(360,8)
    local trackTrench=UI.Fill(panel,"BACKGROUND",UI.C.black,0)
    trackTrench:SetPoint("TOPLEFT",scanner,"TOPLEFT",-1,1)
    trackTrench:SetPoint("BOTTOMRIGHT",scanner,"BOTTOMRIGHT",1,-1)
    local track=panel:CreateTexture(nil,"BACKGROUND",nil,1)
    track:SetAllPoints(scanner)
    track:SetColorTexture(.10,.10,.11)
    scanner:Show()
    UI.Button(panel,"Reset Colors",18,-584,168,24,function()
        for _,row in pairs(rows) do row.edit:ClearFocus() end
        M.ResetSchoolColors();Feedback()
    end)
    UI.Button(panel,"Back to Settings",226,-584,152,24,function() panel:Hide();M.OpenSettings() end,"accent")
    status=Label(panel,"",18,-620,10,UI.C.muted)
end

function M.OpenSchoolColors()
    if not M.db then return end
    M.OpenSettings()
    if not panel then NewPanel() end
    M.RefreshSchoolOptions();Feedback();panel:Show();panel:Raise()
end
