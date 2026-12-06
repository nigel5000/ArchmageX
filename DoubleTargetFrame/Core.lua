local _, D = ...
_G.DoubleTargetFrame = D
D.version = "0.3.13"
D.defaults = {
    enabled = false, locked = false, topCenter = false, hideOriginal = false,
    width = 640, scale = 1, barHeight = 20, opacity = 0.65, auraSize = 20,
    power = true, targettarget = true, cast = true, swing = true, buffs = true, debuffs = true,
    playerBuffs = true, playerDebuffs = true, auraRows = 1,
    barChanges = true, changeHold = 1.5, progressiveChunks = false, chunkMultiplier = 3, healPreview = true, costPreview = true, shields = true, regenText = true,
    point = "CENTER", relativePoint = "CENTER", x = 0, y = -100,
    layoutVersion = 2,
}
D.limits = {
    width = {420, 4000}, scale = {0.65, 1.5}, barHeight = {18, 44},
    opacity = {0, 1}, auraSize = {18, 32}, x = {-10000, 10000}, y = {-10000, 10000},
    auraRows = {1,4}, changeHold = {0,5}, chunkMultiplier = {0.1,10},
}
local points = {TOP=true, BOTTOM=true, LEFT=true, RIGHT=true, CENTER=true,
    TOPLEFT=true, TOPRIGHT=true, BOTTOMLEFT=true, BOTTOMRIGHT=true}

function D.Secret(value)
    return issecretvalue and issecretvalue(value) or false
end
function D.Number(value)
    return not D.Secret(value) and type(value)=="number" and value==value and
        value>-math.huge and value<math.huge
end
function D.String(value)
    return not D.Secret(value) and type(value)=="string"
end
function D.Present(value)
    return D.Secret(value) or value~=nil
end
function D.Read(fn, ...)
    if type(fn)~="function" then return end
    local ok,a,b,c,d,e,f,g,h,i,j,k = pcall(fn,...)
    if ok then return a,b,c,d,e,f,g,h,i,j,k end
end
function D.Method(object, name, ...)
    if not object or type(object[name])~="function" then return false end
    return pcall(object[name],object,...)
end
function D.Exists(unit)
    local value = D.Read(UnitExists,unit)
    -- Visibility is controlled by the secure unit watch, never by a hidden boolean.
    return D.Secret(value) or value==true
end
function D.Bool(value, fallback)
    if D.Secret(value) or type(value)~="boolean" then return fallback end
    return value
end
function D.InCombat()
    return InCombatLockdown and InCombatLockdown()
end
function D.IsLocked()
    return D.db and (D.db.locked or D.db.topCenter)
end
function D.SetLocked(locked)
    D.db.locked=locked==true
    if not D.db.locked then D.db.topCenter=false end
    D.RequestApply();D.RefreshOptions()
end
function D.Say(message)
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cff8fc9ffDoubleTargetFrame:|r "..message) end
end
function D.LoadSettings()
    if D.Secret(DoubleTargetFrameDB) or type(DoubleTargetFrameDB)~="table" then DoubleTargetFrameDB={} end
    local db = DoubleTargetFrameDB
    local compactUpgrade=not D.Number(db.layoutVersion) or db.layoutVersion<2
    for key, value in pairs(D.defaults) do
        if D.Secret(db[key]) or type(db[key])~=type(value) then db[key]=value end
    end
    -- Adopt the compact appearance once if these were still the V1 defaults.
    -- Keep custom sizes, position, visibility and original-frame preferences.
    if compactUpgrade then
        for key,value in pairs({barHeight=26,opacity=0.88,auraSize=24}) do
            if db[key]==value then db[key]=D.defaults[key] end
        end
        db.layoutVersion=2
    end
    for key, range in pairs(D.limits) do
        if not D.Number(db[key]) or db[key]<range[1] or db[key]>range[2] then db[key]=D.defaults[key] end
    end
    if not points[db.point] then db.point="CENTER" end
    if not points[db.relativePoint] then db.relativePoint="CENTER" end
    db.width=math.floor(db.width+0.5);db.barHeight=math.floor(db.barHeight+0.5);db.auraSize=math.floor(db.auraSize+0.5)
    db.auraRows=math.floor(db.auraRows+0.5)
    D.db=db
end
function D.Commas(value)
    if not D.Number(value) then return "--" end
    local text=string.format("%.0f",value)
    repeat
        local count
        text,count=text:gsub("^(-?%d+)(%d%d%d)","%1,%2")
        if count==0 then return text end
    until false
end
local unpack = unpack or table.unpack
local fontPath = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
local DEFAULT_ACCENT = { r = 0.910, g = 0.129, b = 0.153 }
local C = {
    black={0,0,0,1}, hull={0.024,0.028,0.036,0.97}, chrome={0.043,0.048,0.060,1},
    card={0.050,0.056,0.070,0.96}, well={0.017,0.020,0.026,0.99}, plotBg={0.020,0.024,0.032,0.75},
    border={0.165,0.182,0.218,0.95}, hairline={0.105,0.116,0.142,0.88},
    btn={0.068,0.075,0.092,1}, btnHov={0.128,0.116,0.136,1}, btnDn={0.048,0.053,0.066,1},
    closeHov={0.720,0.110,0.140,1}, closeBorder={1,0.320,0.350,1},
    accent={0.910,0.129,0.153,1}, accentBright={1,0.294,0.318,1},
    accentSoft={0.786,0.146,0.165,0.92}, accentDim={0.546,0.095,0.115,0.82},
    accentPill={0.165,0.051,0.063,1}, accentBtn={0.235,0.063,0.078,1},
    accentBtnHov={0.365,0.090,0.110,1}, accentBtnDn={0.157,0.043,0.055,1},
    text={0.945,0.957,0.973,1}, btnText={0.860,0.890,0.930,1}, muted={0.565,0.605,0.665,1},
    sheen={1,1,1,0.04},
}
local UI = { C = C }
D.UI = UI
local themeHooks, syncedTheme = {}, false
function UI.OnTheme(fn) if type(fn)=="function" then themeHooks[#themeHooks+1]=fn end end
function D.RefreshTheme()
    local r,g,b = DEFAULT_ACCENT.r, DEFAULT_ACCENT.g, DEFAULT_ACCENT.b
    local hub = _G.ArchmageX
    if hub and type(hub.GetActiveTheme)=="function" then
        local ok,t = pcall(hub.GetActiveTheme, hub)
        if ok and type(t)=="table" and D.Number(t.r) and D.Number(t.g) and D.Number(t.b) then r,g,b=t.r,t.g,t.b end
    end
    local br,bg,bb = math.min(1,r*1.12+0.16), math.min(1,g*1.12+0.16), math.min(1,b*1.12+0.16)
    C.accent[1],C.accent[2],C.accent[3] = r,g,b
    C.accentBright[1],C.accentBright[2],C.accentBright[3] = br,bg,bb
    C.accentSoft[1],C.accentSoft[2],C.accentSoft[3] = r*0.84+0.04, g*0.84+0.04, b*0.84+0.04
    C.accentDim[1],C.accentDim[2],C.accentDim[3] = r*0.60, g*0.60, b*0.60
    C.accentPill[1],C.accentPill[2],C.accentPill[3] = 0.030+r*0.155, 0.030+g*0.155, 0.040+b*0.155
    C.accentBtn[1],C.accentBtn[2],C.accentBtn[3] = 0.030+r*0.225, 0.030+g*0.225, 0.040+b*0.225
    C.accentBtnHov[1],C.accentBtnHov[2],C.accentBtnHov[3] = 0.040+r*0.355, 0.040+g*0.355, 0.050+b*0.355
    C.accentBtnDn[1],C.accentBtnDn[2],C.accentBtnDn[3] = 0.020+r*0.150, 0.020+g*0.150, 0.030+b*0.150
    C.btnHov[1],C.btnHov[2],C.btnHov[3] = 0.075+r*0.055, 0.082+g*0.048, 0.098+b*0.050
    for _,fn in ipairs(themeHooks) do pcall(fn) end
end
function D.SyncTheme()
    local hub = _G.ArchmageX
    if not syncedTheme and hub and type(hub.OnThemeChange)=="function" then
        syncedTheme = true
        pcall(hub.OnThemeChange, hub, D.RefreshTheme)
    end
    D.RefreshTheme()
end
function UI.Fill(parent, layer, color, sub)
    local t=parent:CreateTexture(nil,layer or "BACKGROUND",nil,sub)
    if t.SetSnapToPixelGrid then t:SetSnapToPixelGrid(true) end
    if t.SetTexelSnappingBias then t:SetTexelSnappingBias(0) end
    t:SetColorTexture(unpack(color))
    return t
end
function UI.Border(target, color, layer, inset, sub)
    local i=inset or 0
    local top=UI.Fill(target,layer or "BORDER",color,sub)
    local bottom=UI.Fill(target,layer or "BORDER",color,sub)
    local left=UI.Fill(target,layer or "BORDER",color,sub)
    local right=UI.Fill(target,layer or "BORDER",color,sub)
    top:SetPoint("TOPLEFT",i,-i);top:SetPoint("TOPRIGHT",-i,-i);top:SetHeight(1)
    bottom:SetPoint("BOTTOMLEFT",i,i);bottom:SetPoint("BOTTOMRIGHT",-i,i);bottom:SetHeight(1)
    left:SetPoint("TOPLEFT",i,-i-1);left:SetPoint("BOTTOMLEFT",i,i+1);left:SetWidth(1)
    right:SetPoint("TOPRIGHT",-i,-i-1);right:SetPoint("BOTTOMRIGHT",-i,i+1);right:SetWidth(1)
    local list={top,bottom,left,right}
    function list:SetColor(col) local r,g,b,a=unpack(col);for _,t in ipairs(list) do t:SetColorTexture(r,g,b,a) end end
    return list
end
function UI.CornerTicks(frame, lenH, lenV)
    local overlay=CreateFrame("Frame",nil,frame);overlay:SetAllPoints(frame)
    if overlay.EnableMouse then overlay:EnableMouse(false) end
    if overlay.SetFrameLevel and frame.GetFrameLevel then overlay:SetFrameLevel(frame:GetFrameLevel()+10) end
    local lh,lv=lenH or 7,lenV or 5
    local parts={}
    for _,pt in ipairs({{"TOPLEFT",2,-2},{"TOPRIGHT",-2,-2},{"BOTTOMLEFT",2,2},{"BOTTOMRIGHT",-2,2}}) do
        local h=UI.Fill(overlay,"OVERLAY",C.accentDim);h:SetPoint(pt[1],overlay,pt[1],pt[2],pt[3]);h:SetSize(lh,1)
        local v=UI.Fill(overlay,"OVERLAY",C.accentDim);v:SetPoint(pt[1],overlay,pt[1],pt[2],pt[3]);v:SetSize(1,lv)
        parts[#parts+1]=h;parts[#parts+1]=v
    end
    overlay.textures=parts
    function overlay:Paint() local r,g,b,a=unpack(C.accentDim);for _,t in ipairs(parts) do t:SetColorTexture(r,g,b,a) end end
    return overlay
end
function D.Font(parent, size, color)
    local text=parent:CreateFontString(nil,"OVERLAY")
    -- Always set a real font before the first SetText, including on fresh installs.
    text:SetFont(fontPath,size,"")
    if text.SetShadowColor then text:SetShadowColor(0,0,0,0.9) end
    if text.SetShadowOffset then text:SetShadowOffset(1,-1) end
    text:SetTextColor(unpack(color or C.text))
    text:SetWordWrap(false);text:SetJustifyH("LEFT");text:SetText("")
    return text
end
function D.SetWindowFill(frame, opacity)
    local o=opacity or 1
    frame.fill:SetColorTexture(C.hull[1], C.hull[2], C.hull[3], o)
    if frame.headerBg then frame.headerBg:SetAlpha(math.min(1, o + 0.12)) end
    if frame.footerBg then frame.footerBg:SetAlpha(math.min(1, o + 0.12)) end
end
function D.Panel(frame, opacity, isWindow, opts)
    opts=opts or {}
    local pad=(opts.crown or opts.corners or opts.headerH or opts.footerH or isWindow) and 2 or 1
    frame.fill=UI.Fill(frame,"BACKGROUND",{C.hull[1],C.hull[2],C.hull[3],opacity or 1},0)
    frame.fill:SetPoint("TOPLEFT",pad,-pad);frame.fill:SetPoint("BOTTOMRIGHT",-pad,pad)
    if isWindow or opts.crown or opts.corners or opts.headerH or opts.footerH then
        UI.Border(frame,C.black,"BORDER",0,0)
        frame.edges=UI.Border(frame,C.border,"BORDER",1,1)
    else
        frame.edges=UI.Border(frame,C.hairline,"BORDER",0,0)
    end
    if not isWindow and not opts.hull then
        frame.fill:SetColorTexture(C.well[1],C.well[2],C.well[3],opacity or 1)
    end
    if opts.crown then
        frame.topStripe=UI.Fill(frame,"OVERLAY",C.accent)
        frame.topStripe:SetPoint("TOPLEFT",2,-2);frame.topStripe:SetPoint("TOPRIGHT",-2,-2);frame.topStripe:SetHeight(2)
    end
    if opts.corners then frame.cornerTicks=UI.CornerTicks(frame,opts.tickW or 7,opts.tickH or 5) end
    if opts.headerH then
        local hdr=UI.Fill(frame,"BACKGROUND",C.chrome,1)
        hdr:SetPoint("TOPLEFT",2,-4);hdr:SetPoint("TOPRIGHT",-2,-4);hdr:SetHeight(opts.headerH)
        local line=UI.Fill(frame,"BORDER",C.hairline,2)
        line:SetPoint("TOPLEFT",2,-(4+opts.headerH));line:SetPoint("TOPRIGHT",-2,-(4+opts.headerH));line:SetHeight(1)
        local emblem=CreateFrame("Frame",nil,frame)
        emblem:SetPoint("TOPLEFT",12,-10);emblem:SetSize(26,26)
        UI.Fill(emblem,"BACKGROUND",C.black):SetAllPoints(emblem)
        emblem.border=UI.Border(emblem,C.accentDim,"BORDER",0)
        local emblemTex=emblem:CreateTexture(nil,"ARTWORK")
        emblemTex:SetPoint("TOPLEFT",emblem,"TOPLEFT",1,-1);emblemTex:SetPoint("BOTTOMRIGHT",emblem,"BOTTOMRIGHT",-1,1)
        emblemTex:SetTexture("Interface\\AddOns\\DoubleTargetFrame\\Icon")
        if emblemTex.SetTexCoord then emblemTex:SetTexCoord(0.03,0.97,0.03,0.97) end
        frame.headerBg=hdr;frame.headerIcon=emblem
    end
    if opts.footerH then
        local ftr=UI.Fill(frame,"BACKGROUND",C.chrome,1)
        ftr:SetPoint("BOTTOMLEFT",2,2);ftr:SetPoint("BOTTOMRIGHT",-2,2);ftr:SetHeight(opts.footerH)
        local fLine=UI.Fill(frame,"BORDER",C.hairline,2)
        fLine:SetPoint("BOTTOMLEFT",2,2+opts.footerH);fLine:SetPoint("BOTTOMRIGHT",-2,2+opts.footerH);fLine:SetHeight(1)
        frame.footerBg=ftr
    end
    if opts.crown or opts.corners or opts.headerH then
        UI.OnTheme(function()
            if frame.topStripe then frame.topStripe:SetColorTexture(unpack(C.accent)) end
            if frame.cornerTicks then frame.cornerTicks:Paint() end
            if frame.headerIcon then frame.headerIcon.border:SetColor(C.accentDim) end
        end)
    end
end
function D.Bar(parent, name)
    local bar=CreateFrame("StatusBar",name,parent)
    bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    bar:SetMinMaxValues(0,1);bar:SetValue(0)
    bar.background=UI.Fill(bar,"BACKGROUND",C.well,0);bar.background:SetAllPoints()
    bar.border=UI.Border(bar,C.hairline,"BORDER",0,0)
    local sheen=UI.Fill(bar,"BORDER",C.sheen,1);sheen:SetPoint("TOPLEFT",1,-1);sheen:SetPoint("TOPRIGHT",-1,-1);sheen:SetHeight(1)
    local ticks={}
    for q=1,3 do
        local t=UI.Fill(bar,"OVERLAY",{0,0,0,0.45},4);t:SetSize(1,4);ticks[q]=t
    end
    if bar.HookScript then
        bar:HookScript("OnSizeChanged",function(self,w)
            local bw=D.Number(w) and w or (D.Read(self.GetWidth,self) or 0)
            if bw>24 then
                for q=1,3 do ticks[q]:ClearAllPoints();ticks[q]:SetPoint("BOTTOM",self,"BOTTOMLEFT",bw*(q/4),1);ticks[q]:Show() end
            else
                for q=1,3 do ticks[q]:Hide() end
            end
        end)
    end
    return bar
end
function D.Button(parent, label, width, onClick, style)
    local button=CreateFrame("Button",nil,parent)
    button:SetSize(width,22);button.uiStyle=style or "default"
    button.fill=UI.Fill(button,"BACKGROUND",C.btn,0);button.fill:SetAllPoints()
    button.edges=UI.Border(button,C.hairline,"BORDER",0,0)
    local sheen=UI.Fill(button,"BORDER",C.sheen,1);sheen:SetPoint("TOPLEFT",1,-1);sheen:SetPoint("TOPRIGHT",-1,-1);sheen:SetHeight(1)
    button.text=D.Font(button,10,C.btnText);button.text:SetPoint("CENTER");button.text:SetJustifyH("CENTER");button.text:SetText(label)
    function button:PaintState()
        local hov,dn=button.hovered==true,button.pressed==true
        local st=button.uiStyle or "default"
        if st=="close" then
            button.fill:SetColorTexture(unpack(dn and C.btnDn or (hov and C.closeHov or C.btn)))
            button.edges:SetColor(hov and C.closeBorder or C.hairline)
            button.text:SetTextColor(unpack(hov and {1,1,1,1} or C.btnText))
        elseif st=="accent" then
            button.fill:SetColorTexture(unpack(dn and C.accentBtnDn or (hov and C.accentBtnHov or C.accentBtn)))
            button.edges:SetColor(hov and C.accentBright or C.accentSoft)
            button.text:SetTextColor(1,1,1,1)
        else
            button.fill:SetColorTexture(unpack(dn and C.btnDn or (hov and C.btnHov or C.btn)))
            button.edges:SetColor(hov and C.accentDim or C.hairline)
            button.text:SetTextColor(unpack(hov and C.text or C.btnText))
        end
    end
    button:SetScript("OnEnter",function() button.hovered=true;button:PaintState() end)
    button:SetScript("OnLeave",function() button.hovered=false;button.pressed=false;button:PaintState() end)
    button:SetScript("OnMouseDown",function() button.pressed=true;button:PaintState() end)
    button:SetScript("OnMouseUp",function() button.pressed=false;button:PaintState() end)
    button:SetScript("OnClick",onClick)
    UI.OnTheme(function() button:PaintState() end);button:PaintState()
    return button
end
function D.CheckBox(parent, onClick)
    local box=CreateFrame("CheckButton",nil,parent);box:SetSize(16,16)
    box.fill=UI.Fill(box,"BACKGROUND",C.well,0);box.fill:SetAllPoints()
    box.edges=UI.Border(box,C.border,"BORDER",0,0)
    local tick=UI.Fill(box,"OVERLAY",C.accentBright);tick:SetPoint("TOPLEFT",3,-3);tick:SetPoint("BOTTOMRIGHT",-3,3);tick:Hide()
    local origSetChecked=box.SetChecked
    box.SetChecked=function(self,v) if origSetChecked then origSetChecked(self,v) end;tick:SetShown(v==true) end
    local function Paint() tick:SetColorTexture(unpack(C.accentBright));box.edges:SetColor(box.hovered and C.accentBright or C.border) end
    box:SetScript("OnEnter",function() box.hovered=true;Paint() end)
    box:SetScript("OnLeave",function() box.hovered=false;Paint() end)
    box:SetScript("OnClick",function(self) local c=self:GetChecked()==true;tick:SetShown(c);if onClick then onClick(self,c) end end)
    UI.OnTheme(Paint);Paint()
    return box
end
function D.RequestApply()
    if not D.root then return end
    if D.InCombat() then
        if not D.pending then D.Say("Layout changes will apply when combat ends.") end
        D.pending=true
        return
    end
    D.pending=false;D.ApplyLayout()
end
function D.ResetPosition()
    D.db.topCenter=false
    for _,key in ipairs({"point","relativePoint","x","y"}) do D.db[key]=D.defaults[key] end
    D.RequestApply()
end
