local _,A=...
A.defaultColors={any="#FF2E2E",all="#FFD11A"}
function A.NormalizeHex(value)
    if not A.Public(value) or type(value)~="string" then return end
    local hex=value:match("^%s*#?(%x%x%x%x%x%x)%s*$")
    if hex then return "#"..hex:upper() end
end
function A.HexRGB(value)
    local hex=A.NormalizeHex(value)
    if not hex then return end
    return {tonumber(hex:sub(2,3),16)/255,tonumber(hex:sub(4,5),16)/255,tonumber(hex:sub(6,7),16)/255}
end
function A.OpenColorPicker(tier)
    if not A.db or (tier~="any" and tier~="all") then return end
    if not ColorPickerFrame then A.Read(C_AddOns and C_AddOns.LoadAddOn or LoadAddOn,"Blizzard_ColorPickerFrame") end
    local picker=ColorPickerFrame
    if not picker or type(picker.GetColorRGB)~="function" then
        A.Say("Color picker unavailable. You can still enter a hex value.");return
    end
    local original=A.db[tier=="any" and "colorAny" or "colorAll"]
    local rgb=A.HexRGB(original)
    local function Change()
        local ok,r,g,b=pcall(picker.GetColorRGB,picker)
        if not ok or not A.Number(r) or not A.Number(g) or not A.Number(b) then return end
        local function Byte(value)return math.floor(math.max(0,math.min(1,value))*255+.5)end
        A.SetColor(tier,string.format("#%02X%02X%02X",Byte(r),Byte(g),Byte(b)))
    end
    local function Cancel()A.SetColor(tier,original)end
    local info={r=rgb[1],g=rgb[2],b=rgb[3],hasOpacity=false,swatchFunc=Change,cancelFunc=Cancel,
        previousValues={r=rgb[1],g=rgb[2],b=rgb[3]}}
    if type(picker.SetupColorPickerAndShow)=="function" then
        local ok=pcall(picker.SetupColorPickerAndShow,picker,info)
        if not ok then A.Say("Color picker unavailable. You can still enter a hex value.") end
    elseif type(picker.SetColorRGB)=="function" then
        picker:Hide();picker.func,picker.swatchFunc,picker.opacityFunc,picker.cancelFunc=Change,Change,nil,Cancel
        picker.hasOpacity=false;picker.previousValues={rgb[1],rgb[2],rgb[3]}
        picker:SetColorRGB(unpack(rgb));picker:Show()
    else A.Say("Color picker unavailable. You can still enter a hex value.") end
end
local unpack=unpack or table.unpack
local fontPath=STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
local DEFAULT_ACCENT={r=0.910,g=0.129,b=0.153}
local C={
    black={0,0,0,1},hull={0.025,0.029,0.037,0.98},chrome={0.043,0.048,0.060,1},
    card={0.050,0.056,0.070,0.96},well={0.017,0.020,0.026,0.99},
    border={0.165,0.182,0.218,0.95},hairline={0.105,0.116,0.142,0.88},
    btn={0.068,0.075,0.092,1},btnHov={0.128,0.116,0.136,1},btnDn={0.048,0.053,0.066,1},
    closeHov={0.720,0.110,0.140,1},closeBorder={1,0.320,0.350,1},
    accent={0.910,0.129,0.153,1},accentBright={1,0.294,0.318,1},
    accentSoft={0.786,0.146,0.165,0.92},accentDim={0.546,0.095,0.115,0.82},
    accentPill={0.165,0.051,0.063,1},accentBtn={0.235,0.063,0.078,1},
    accentBtnHov={0.365,0.090,0.110,1},accentBtnDn={0.157,0.043,0.055,1},
    text={0.945,0.957,0.973,1},btnText={0.860,0.890,0.930,1},muted={0.565,0.605,0.665,1},
    sheen={1,1,1,0.04},
}
local themeHooks={}
local function OnTheme(fn) themeHooks[#themeHooks+1]=fn end
local function RefreshTheme()
    local r,g,b=DEFAULT_ACCENT.r,DEFAULT_ACCENT.g,DEFAULT_ACCENT.b
    local hub=_G.ArchmageX
    if hub and type(hub.GetActiveTheme)=="function" then
        local ok,t=pcall(hub.GetActiveTheme,hub)
        if ok and type(t)=="table" and A.Number(t.r) and A.Number(t.g) and A.Number(t.b) then r,g,b=t.r,t.g,t.b end
    end
    local br,bg,bb=math.min(1,r*1.12+0.16),math.min(1,g*1.12+0.16),math.min(1,b*1.12+0.16)
    C.accent[1],C.accent[2],C.accent[3]=r,g,b
    C.accentBright[1],C.accentBright[2],C.accentBright[3]=br,bg,bb
    C.accentSoft[1],C.accentSoft[2],C.accentSoft[3]=r*0.84+0.04,g*0.84+0.04,b*0.84+0.04
    C.accentDim[1],C.accentDim[2],C.accentDim[3]=r*0.60,g*0.60,b*0.60
    C.accentPill[1],C.accentPill[2],C.accentPill[3]=0.030+r*0.155,0.030+g*0.155,0.040+b*0.155
    C.accentBtn[1],C.accentBtn[2],C.accentBtn[3]=0.030+r*0.225,0.030+g*0.225,0.040+b*0.225
    C.accentBtnHov[1],C.accentBtnHov[2],C.accentBtnHov[3]=0.040+r*0.355,0.040+g*0.355,0.050+b*0.355
    C.accentBtnDn[1],C.accentBtnDn[2],C.accentBtnDn[3]=0.020+r*0.150,0.020+g*0.150,0.030+b*0.150
    C.btnHov[1],C.btnHov[2],C.btnHov[3]=0.075+r*0.055,0.082+g*0.048,0.098+b*0.050
    for _,fn in ipairs(themeHooks) do pcall(fn) end
end
local syncedTheme
local function SyncTheme()
    local hub=_G.ArchmageX
    if not syncedTheme and hub and type(hub.OnThemeChange)=="function" then
        syncedTheme=true
        pcall(hub.OnThemeChange,hub,RefreshTheme)
    end
    RefreshTheme()
end
local function Fill(parent,layer,color,sub)
    local t=parent:CreateTexture(nil,layer or "BACKGROUND",nil,sub)
    if t.SetSnapToPixelGrid then t:SetSnapToPixelGrid(true) end
    if t.SetTexelSnappingBias then t:SetTexelSnappingBias(0) end
    t:SetColorTexture(unpack(color))
    return t
end
local function Border(target,color,layer,inset,sub)
    local i=inset or 0
    local edges={
        top=Fill(target,layer or "BORDER",color,sub),
        bottom=Fill(target,layer or "BORDER",color,sub),
        left=Fill(target,layer or "BORDER",color,sub),
        right=Fill(target,layer or "BORDER",color,sub),
    }
    edges.top:SetPoint("TOPLEFT",i,-i);edges.top:SetPoint("TOPRIGHT",-i,-i);edges.top:SetHeight(1)
    edges.bottom:SetPoint("BOTTOMLEFT",i,i);edges.bottom:SetPoint("BOTTOMRIGHT",-i,i);edges.bottom:SetHeight(1)
    edges.left:SetPoint("TOPLEFT",i,-i-1);edges.left:SetPoint("BOTTOMLEFT",i,i+1);edges.left:SetWidth(1)
    edges.right:SetPoint("TOPRIGHT",-i,-i-1);edges.right:SetPoint("BOTTOMRIGHT",-i,i+1);edges.right:SetWidth(1)
    function edges:SetColor(col)
        local r,g,b,a=unpack(col)
        edges.top:SetColorTexture(r,g,b,a);edges.bottom:SetColorTexture(r,g,b,a)
        edges.left:SetColorTexture(r,g,b,a);edges.right:SetColorTexture(r,g,b,a)
    end
    return edges
end
local function CornerTicks(frame)
    local overlay=CreateFrame("Frame",nil,frame);overlay:SetAllPoints(frame)
    if overlay.EnableMouse then overlay:EnableMouse(false) end
    if overlay.SetFrameLevel and frame.GetFrameLevel then overlay:SetFrameLevel(frame:GetFrameLevel()+10) end
    local parts={}
    for _,pt in ipairs({{"TOPLEFT",2,-2},{"TOPRIGHT",-2,-2},{"BOTTOMLEFT",2,2},{"BOTTOMRIGHT",-2,2}}) do
        local h=Fill(overlay,"OVERLAY",C.accentDim);h:SetPoint(pt[1],overlay,pt[1],pt[2],pt[3]);h:SetSize(7,1)
        local v=Fill(overlay,"OVERLAY",C.accentDim);v:SetPoint(pt[1],overlay,pt[1],pt[2],pt[3]);v:SetSize(1,5)
        parts[#parts+1]=h;parts[#parts+1]=v
    end
    overlay.textures=parts
    function overlay:Paint() local r,g,b,a=unpack(C.accentDim);for _,t in ipairs(parts) do t:SetColorTexture(r,g,b,a) end end
    return overlay
end
local function Font(parent,size,text,color)
    local label=parent:CreateFontString(nil,"OVERLAY")
    label:SetFont(fontPath,size,"")
    if label.SetShadowOffset then label:SetShadowOffset(1,-1) end
    if label.SetShadowColor then label:SetShadowColor(0,0,0,0.85) end
    label:SetJustifyH("LEFT");label:SetTextColor(unpack(color or C.text));label:SetText(text)
    return label
end
local function Button(parent,text,width,run,style)
    local b=CreateFrame("Button",nil,parent)
    b:SetSize(width,24);b.uiStyle=style or "default"
    b.bg=Fill(b,"BACKGROUND",C.btn);b.bg:SetAllPoints(b)
    b.border=Border(b,C.hairline,"BORDER",0)
    local sheen=Fill(b,"BORDER",C.sheen,1);sheen:SetPoint("TOPLEFT",1,-1);sheen:SetPoint("TOPRIGHT",-1,-1);sheen:SetHeight(1)
    b.label=Font(b,11,text,C.btnText);b.label:SetPoint("CENTER");b.label:SetJustifyH("CENTER")
    local function Paint()
        local hov,dn=b.hovered==true,b.pressed==true
        if b.uiStyle=="close" then
            b.bg:SetColorTexture(unpack(dn and C.btnDn or (hov and C.closeHov or C.btn)))
            b.border:SetColor(hov and C.closeBorder or C.hairline)
            b.label:SetTextColor(unpack(hov and {1,1,1,1} or C.btnText))
        elseif b.uiStyle=="accent" then
            b.bg:SetColorTexture(unpack(dn and C.accentBtnDn or (hov and C.accentBtnHov or C.accentBtn)))
            b.border:SetColor(hov and C.accentBright or C.accentSoft)
            b.label:SetTextColor(1,1,1,1)
        else
            b.bg:SetColorTexture(unpack(dn and C.btnDn or (hov and C.btnHov or C.btn)))
            b.border:SetColor(hov and C.accentDim or C.hairline)
            b.label:SetTextColor(unpack(hov and C.text or C.btnText))
        end
    end
    b:SetScript("OnEnter",function() b.hovered=true;Paint() end)
    b:SetScript("OnLeave",function() b.hovered=false;b.pressed=false;Paint() end)
    b:SetScript("OnMouseDown",function() b.pressed=true;Paint() end)
    b:SetScript("OnMouseUp",function() b.pressed=false;Paint() end)
    b:SetScript("OnClick",run)
    OnTheme(Paint);Paint()
    return b
end
function A.RefreshColors()
    if not A.colorWindow or not A.db then return end
    for key,row in pairs(A.colorWindow.rows) do
        local hex=A.db[key=="any" and "colorAny" or "colorAll"]
        row.edit:SetText(hex);row.swatch:SetColorTexture(unpack(A.HexRGB(hex)))
    end
end
function A.OpenColors()
    if not A.db then return end
    SyncTheme()
    if not A.colorWindow then
        local frame=CreateFrame("Frame","BagUpgradeHighlightColors",UIParent)
        A.colorWindow=frame;frame.rows={};frame:Hide();frame:SetSize(456,262);frame:SetPoint("CENTER")
        frame:SetFrameStrata("DIALOG");frame:SetClampedToScreen(true);frame:EnableMouse(true);frame:SetMovable(true)
        frame.bg=Fill(frame,"BACKGROUND",C.hull,0);frame.bg:SetAllPoints(frame)
        frame.outerBorder=Border(frame,C.black,"BORDER",0,0)
        frame.innerBorder=Border(frame,C.border,"BORDER",1,1)
        frame.topStripe=Fill(frame,"OVERLAY",C.accent);frame.topStripe:SetPoint("TOPLEFT",2,-2);frame.topStripe:SetPoint("TOPRIGHT",-2,-2);frame.topStripe:SetHeight(2)
        frame.cornerTicks=CornerTicks(frame)
        local hdr=Fill(frame,"BACKGROUND",C.chrome,1);hdr:SetPoint("TOPLEFT",2,-4);hdr:SetPoint("TOPRIGHT",-2,-4);hdr:SetHeight(38)
        local hdrLine=Fill(frame,"BORDER",C.hairline,2);hdrLine:SetPoint("TOPLEFT",2,-42);hdrLine:SetPoint("TOPRIGHT",-2,-42);hdrLine:SetHeight(1)
        local emblem=CreateFrame("Frame",nil,frame);emblem:SetPoint("TOPLEFT",12,-10);emblem:SetSize(26,26)
        Fill(emblem,"BACKGROUND",C.black):SetAllPoints(emblem)
        emblem.border=Border(emblem,C.accentDim,"BORDER",0)
        local emblemTex=emblem:CreateTexture(nil,"ARTWORK")
        emblemTex:SetPoint("TOPLEFT",emblem,"TOPLEFT",1,-1);emblemTex:SetPoint("BOTTOMRIGHT",emblem,"BOTTOMRIGHT",-1,1)
        emblemTex:SetTexture(A.icon)
        if emblemTex.SetTexCoord then emblemTex:SetTexCoord(0.03,0.97,0.03,0.97) end
        frame.headerIcon=emblem
        local title=Font(frame,14,"UPGRADE COLORS",C.text);title:SetPoint("TOPLEFT",46,-15)
        local pill=CreateFrame("Frame",nil,frame);pill:SetSize(48,18);pill:SetPoint("LEFT",title,"RIGHT",10,0)
        pill.bg=Fill(pill,"BACKGROUND",C.accentPill);pill.bg:SetAllPoints(pill)
        pill.border=Border(pill,C.accentDim,"BORDER",0)
        local vtext=Font(pill,10,"v"..A.version,C.accentBright);vtext:SetPoint("CENTER");vtext:SetJustifyH("CENTER")
        local ftr=Fill(frame,"BACKGROUND",C.chrome,1);ftr:SetPoint("BOTTOMLEFT",2,2);ftr:SetPoint("BOTTOMRIGHT",-2,2);ftr:SetHeight(44)
        local ftrLine=Fill(frame,"BORDER",C.hairline,2);ftrLine:SetPoint("BOTTOMLEFT",2,46);ftrLine:SetPoint("BOTTOMRIGHT",-2,46);ftrLine:SetHeight(1)
        OnTheme(function()
            frame.topStripe:SetColorTexture(unpack(C.accent))
            frame.cornerTicks:Paint()
            emblem.border:SetColor(C.accentDim)
            pill.bg:SetColorTexture(unpack(C.accentPill))
            pill.border:SetColor(C.accentDim)
            vtext:SetTextColor(unpack(C.accentBright))
        end)
        frame:RegisterForDrag("LeftButton")
        frame:SetScript("OnDragStart",function(self)self:StartMoving()end)
        frame:SetScript("OnDragStop",function(self)self:StopMovingOrSizing()end)
        local note=Font(frame,10,"Click a color square for the picker, or enter #RRGGBB. Applies to both highlight styles.",C.muted)
        note:SetPoint("TOPLEFT",16,-50);note:SetSize(424,28);note:SetWordWrap(true)
        Button(frame,"X",24,function()frame:Hide()end,"close"):SetPoint("TOPRIGHT",-12,-11)
        for index,definition in ipairs({{"any","Any Stat Increase"},{"all","No Stat Decreases"}}) do
            local key,label=definition[1],definition[2]
            local row={};frame.rows[key]=row
            local card=CreateFrame("Frame",nil,frame)
            card:SetSize(424,44);card:SetPoint("TOPLEFT",16,-88-(index-1)*54)
            Fill(card,"BACKGROUND",C.card):SetAllPoints(card)
            Border(card,C.hairline,"BORDER",0)
            local lbl=Font(card,12,label,C.text);lbl:SetPoint("LEFT",12,0)
            local well=CreateFrame("Frame",nil,card);well:SetSize(102,26);well:SetPoint("LEFT",194,0)
            Fill(well,"BACKGROUND",C.well):SetAllPoints(well)
            local wellBorder=Border(well,C.hairline,"BORDER",0)
            local edit=CreateFrame("EditBox",nil,well);row.edit=edit
            edit:SetPoint("TOPLEFT",6,-2);edit:SetPoint("BOTTOMRIGHT",-6,2);edit:SetAutoFocus(false);edit:SetMaxLetters(7)
            edit:SetFont(fontPath,12,"");edit:SetTextColor(unpack(C.text))
            local function PaintWell() wellBorder:SetColor(edit.hasFocus and C.accentBright or C.hairline) end
            edit:SetScript("OnEditFocusGained",function() edit.hasFocus=true;PaintWell() end)
            edit:SetScript("OnEditFocusLost",function() edit.hasFocus=false;PaintWell() end)
            OnTheme(PaintWell)
            local pick=CreateFrame("Button",nil,card);row.picker=pick
            pick:SetSize(26,26);pick:SetPoint("LEFT",well,"RIGHT",8,0);pick:EnableMouse(true)
            pick:RegisterForClicks("LeftButtonUp")
            Fill(pick,"BACKGROUND",C.black):SetAllPoints(pick)
            local pickBorder=Border(pick,C.border,"BORDER",1)
            local swatch=pick:CreateTexture(nil,"ARTWORK");row.swatch=swatch
            swatch:SetPoint("TOPLEFT",3,-3);swatch:SetPoint("BOTTOMRIGHT",-3,3)
            pick:SetScript("OnEnter",function() pickBorder:SetColor(C.accentBright) end)
            pick:SetScript("OnLeave",function() pickBorder:SetColor(C.border) end)
            pick:SetScript("OnClick",function()A.OpenColorPicker(key)end)
            local function Save()
                A.SetColor(key,edit:GetText());edit:ClearFocus();A.RefreshColors()
            end
            edit:SetScript("OnEnterPressed",Save)
            edit:SetScript("OnEscapePressed",function()edit:ClearFocus();A.RefreshColors()end)
            row.apply=Button(card,"Set",60,Save);row.apply:SetPoint("LEFT",pick,"RIGHT",8,0)
        end
        frame.reset=Button(frame,"Reset Colors",120,function()
            A.SetColor("any",A.defaultColors.any);A.SetColor("all",A.defaultColors.all)
        end)
        frame.reset:SetPoint("BOTTOMLEFT",16,12)
        Button(frame,"Done",80,function()frame:Hide()end,"accent"):SetPoint("BOTTOMRIGHT",-16,12)
        frame:SetScript("OnShow",A.RefreshColors)
        if type(UISpecialFrames)=="table" then UISpecialFrames[#UISpecialFrames+1]="BagUpgradeHighlightColors" end
    end
    A.RefreshColors();A.colorWindow:Show()
end
