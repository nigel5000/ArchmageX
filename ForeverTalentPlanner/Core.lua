local _, P = ...
_G.ForeverTalentPlanner=P
P.version="0.2.13"
P.POINT_CAP=51
P.SIDEBAR_WIDTH=224

function P.Secret(v) return issecretvalue and issecretvalue(v) or false end
function P.Number(v)
    return not P.Secret(v) and type(v)=="number" and v==v and v>-math.huge and v<math.huge
end
function P.Table(v) return not P.Secret(v) and type(v)=="table" end
function P.String(v) return not P.Secret(v) and type(v)=="string" end
function P.Bool(v) return not P.Secret(v) and v==true end
function P.Read(fn,...)
    if type(fn)~="function" then return end
    local ok,a,b,c,d,e=pcall(fn,...)
    if ok then return a,b,c,d,e end
end
function P.Call(object,key,...)
    if object and type(object[key])=="function" then return pcall(object[key],object,...) end
    return false
end
function P.Combat() return InCombatLockdown and InCombatLockdown() end
function P.Say(message)
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cffffcf72Talent Planner:|r "..message) end
end
function P.Flag(flags,flag)
    return P.Number(flags) and math.floor(flags/flag)%2==1
end
function P.LoadSettings()
    if not P.Table(ForeverTalentPlannerDB) then ForeverTalentPlannerDB={} end
    P.db=ForeverTalentPlannerDB
    if not P.Table(P.db.drafts) then P.db.drafts={} end
    if not P.Table(P.db.savedBuilds) then P.db.savedBuilds={} end
    local nextID=P.Number(P.db.nextBuildID) and math.max(1,math.floor(P.db.nextBuildID)) or 1
    for id in pairs(P.db.savedBuilds) do if P.Number(id) and id>=nextID then nextID=math.floor(id)+1 end end
    P.db.nextBuildID=nextID
    if type(P.db.maxLevel)~="boolean" or P.Secret(P.db.maxLevel) then P.db.maxLevel=false end
    if type(P.db.showButton)~="boolean" or P.Secret(P.db.showButton) then P.db.showButton=true end
    P.db.version=2
end
function P.PlayerClass()
    local _,token=P.Read(UnitClass,"player")
    return P.String(token) and token or "UNKNOWN"
end
function P.Literal(text)
    return P.String(text) and text:gsub("|","||") or ""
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
    sheen={1,1,1,0.04},thumbScroll={0.820,0.165,0.192,0.70},thumbScrollH={1,0.294,0.318,0.95},
}
local UI={C=C}
P.UI=UI
local themeHooks,syncedTheme={},false
function UI.OnTheme(fn) if type(fn)=="function" then themeHooks[#themeHooks+1]=fn end end
function P.RefreshTheme()
    local r,g,b=DEFAULT_ACCENT.r,DEFAULT_ACCENT.g,DEFAULT_ACCENT.b
    local hub=_G.ArchmageX
    if hub and type(hub.GetActiveTheme)=="function" then
        local ok,t=pcall(hub.GetActiveTheme,hub)
        if ok and type(t)=="table" and P.Number(t.r) and P.Number(t.g) and P.Number(t.b) then r,g,b=t.r,t.g,t.b end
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
    C.thumbScroll[1],C.thumbScroll[2],C.thumbScroll[3]=math.min(1,r*0.85+0.05),math.min(1,g*0.85+0.05),math.min(1,b*0.85+0.05)
    C.thumbScrollH[1],C.thumbScrollH[2],C.thumbScrollH[3]=br,bg,bb
    for _,fn in ipairs(themeHooks) do pcall(fn) end
end
function P.SyncTheme()
    local hub=_G.ArchmageX
    if not syncedTheme and hub and type(hub.OnThemeChange)=="function" then
        syncedTheme=true
        pcall(hub.OnThemeChange,hub,P.RefreshTheme)
    end
    P.RefreshTheme()
end
function UI.Fill(parent,layer,color,sub)
    local t=parent:CreateTexture(nil,layer or "BACKGROUND",nil,sub)
    if t.SetSnapToPixelGrid then t:SetSnapToPixelGrid(true) end
    if t.SetTexelSnappingBias then t:SetTexelSnappingBias(0) end
    t:SetColorTexture(unpack(color))
    return t
end
function UI.Border(target,color,layer,inset,sub)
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
function UI.CornerTicks(frame)
    local overlay=CreateFrame("Frame",nil,frame);overlay:SetAllPoints(frame)
    if overlay.EnableMouse then overlay:EnableMouse(false) end
    if overlay.SetFrameLevel and frame.GetFrameLevel then overlay:SetFrameLevel(frame:GetFrameLevel()+10) end
    local parts={}
    for _,pt in ipairs({{"TOPLEFT",2,-2},{"TOPRIGHT",-2,-2},{"BOTTOMLEFT",2,2},{"BOTTOMRIGHT",-2,2}}) do
        local h=UI.Fill(overlay,"OVERLAY",C.accentDim);h:SetPoint(pt[1],overlay,pt[1],pt[2],pt[3]);h:SetSize(7,1)
        local v=UI.Fill(overlay,"OVERLAY",C.accentDim);v:SetPoint(pt[1],overlay,pt[1],pt[2],pt[3]);v:SetSize(1,5)
        parts[#parts+1]=h;parts[#parts+1]=v
    end
    overlay.textures=parts
    function overlay:Paint() local r,g,b,a=unpack(C.accentDim);for _,t in ipairs(parts) do t:SetColorTexture(r,g,b,a) end end
    return overlay
end
function P.Font(parent,size,color)
    local f=parent:CreateFontString(nil,"OVERLAY")
    f:SetFont(fontPath,size,"")
    if f.SetShadowColor then f:SetShadowColor(0,0,0,.9) end
    if f.SetShadowOffset then f:SetShadowOffset(1,-1) end
    f:SetTextColor(unpack(color or C.text))
    f:SetWordWrap(false);f:SetJustifyH("LEFT");f:SetText("")
    return f
end
function P.Panel(frame,r,g,b,a,opts)
    opts=opts or {}
    local col={r or C.hull[1],g or C.hull[2],b or C.hull[3],a or C.hull[4]}
    local fill=UI.Fill(frame,"BACKGROUND",col,0);fill:SetAllPoints();frame.fill=fill
    if opts.headerH or opts.corners or opts.crown then
        UI.Border(frame,C.black,"BORDER",0,0)
        frame.borders=UI.Border(frame,C.border,"BORDER",1,1)
    else
        frame.borders=UI.Border(frame,C.border,"BORDER",0)
    end
    if opts.crown then
        frame.topStripe=UI.Fill(frame,"OVERLAY",C.accent)
        frame.topStripe:SetPoint("TOPLEFT",2,-2);frame.topStripe:SetPoint("TOPRIGHT",-2,-2);frame.topStripe:SetHeight(2)
    end
    if opts.corners then frame.cornerTicks=UI.CornerTicks(frame) end
    if opts.headerH then
        local hdr=UI.Fill(frame,"BACKGROUND",C.chrome,1)
        hdr:SetPoint("TOPLEFT",2,-4);hdr:SetPoint("TOPRIGHT",-2,-4);hdr:SetHeight(opts.headerH)
        local line=UI.Fill(frame,"BORDER",C.hairline,2)
        line:SetPoint("TOPLEFT",2,-(4+opts.headerH));line:SetPoint("TOPRIGHT",-2,-(4+opts.headerH));line:SetHeight(1)
        local emblem=CreateFrame("Frame",nil,frame)
        emblem:SetPoint("TOPLEFT",12,-11);emblem:SetSize(28,28)
        UI.Fill(emblem,"BACKGROUND",C.black):SetAllPoints(emblem)
        emblem.border=UI.Border(emblem,C.accentDim,"BORDER",0)
        local emblemTex=emblem:CreateTexture(nil,"ARTWORK")
        emblemTex:SetPoint("TOPLEFT",emblem,"TOPLEFT",1,-1);emblemTex:SetPoint("BOTTOMRIGHT",emblem,"BOTTOMRIGHT",-1,1)
        emblemTex:SetTexture("Interface\\AddOns\\ForeverTalentPlanner\\Icon")
        if emblemTex.SetTexCoord then emblemTex:SetTexCoord(0.03,0.97,0.03,0.97) end
        frame.headerIcon=emblem
    end
    if opts.footerH then
        local ftr=UI.Fill(frame,"BACKGROUND",C.chrome,1)
        ftr:SetPoint("BOTTOMLEFT",2,2);ftr:SetPoint("BOTTOMRIGHT",-2,2);ftr:SetHeight(opts.footerH)
        local fLine=UI.Fill(frame,"BORDER",C.hairline,2)
        fLine:SetPoint("BOTTOMLEFT",2,2+opts.footerH);fLine:SetPoint("BOTTOMRIGHT",-2,2+opts.footerH);fLine:SetHeight(1)
    end
    if opts.crown or opts.corners or opts.headerH then
        UI.OnTheme(function()
            if frame.topStripe then frame.topStripe:SetColorTexture(unpack(C.accent)) end
            if frame.cornerTicks then frame.cornerTicks:Paint() end
            if frame.headerIcon then frame.headerIcon.border:SetColor(C.accentDim) end
        end)
    end
end
function P.Button(parent,text,width,callback,style)
    local b=CreateFrame("Button",nil,parent);b:SetSize(width,24);b.uiStyle=style or "default"
    b.fill=UI.Fill(b,"BACKGROUND",C.btn,0);b.fill:SetAllPoints()
    b.borders=UI.Border(b,C.hairline,"BORDER",0)
    local sheen=UI.Fill(b,"BORDER",C.sheen,1);sheen:SetPoint("TOPLEFT",1,-1);sheen:SetPoint("TOPRIGHT",-1,-1);sheen:SetHeight(1)
    b.label=P.Font(b,10.5,C.btnText);b.label:SetPoint("CENTER");b.label:SetJustifyH("CENTER");b.label:SetText(text)
    function b:PaintState()
        local hov,dn=b.hovered==true,b.pressed==true
        local st=b.uiStyle or "default"
        if st=="close" then
            b.fill:SetColorTexture(unpack(dn and C.btnDn or (hov and C.closeHov or C.btn)))
            b.borders:SetColor(hov and C.closeBorder or C.hairline)
            b.label:SetTextColor(unpack(hov and {1,1,1,1} or C.btnText))
        elseif st=="accent" then
            b.fill:SetColorTexture(unpack(dn and C.accentBtnDn or (hov and C.accentBtnHov or C.accentBtn)))
            b.borders:SetColor(hov and C.accentBright or C.accentSoft)
            b.label:SetTextColor(1,1,1,1)
        else
            b.fill:SetColorTexture(unpack(dn and C.btnDn or (hov and C.btnHov or C.btn)))
            b.borders:SetColor(hov and C.accentDim or C.hairline)
            b.label:SetTextColor(unpack(hov and C.text or C.btnText))
        end
    end
    function b:SetUIStyle(st) b.uiStyle=st or "default";b:PaintState() end
    b:SetScript("OnEnter",function() b.hovered=true;b:PaintState() end)
    b:SetScript("OnLeave",function() b.hovered=false;b.pressed=false;b:PaintState() end)
    b:SetScript("OnMouseDown",function() b.pressed=true;b:PaintState() end)
    b:SetScript("OnMouseUp",function() b.pressed=false;b:PaintState() end)
    b:SetScript("OnClick",callback)
    UI.OnTheme(function() b:PaintState() end);b:PaintState()
    return b
end
function P.CheckBox(parent,onClick)
    local box=CreateFrame("CheckButton",nil,parent);box:SetSize(16,16)
    box.fill=UI.Fill(box,"BACKGROUND",C.well,0);box.fill:SetAllPoints()
    box.borders=UI.Border(box,C.border,"BORDER",0)
    local tick=UI.Fill(box,"OVERLAY",C.accentBright);tick:SetPoint("TOPLEFT",3,-3);tick:SetPoint("BOTTOMRIGHT",-3,3);tick:Hide()
    local origSetChecked=box.SetChecked
    box.SetChecked=function(self,v) if origSetChecked then origSetChecked(self,v) end;tick:SetShown(v==true) end
    local function Paint() tick:SetColorTexture(unpack(C.accentBright));box.borders:SetColor(box.hovered and C.accentBright or C.border) end
    box:SetScript("OnEnter",function() box.hovered=true;Paint() end)
    box:SetScript("OnLeave",function() box.hovered=false;Paint() end)
    box:SetScript("OnClick",function(self) local c=self:GetChecked()==true;tick:SetShown(c);if onClick then onClick(self,c) end end)
    UI.OnTheme(Paint);Paint()
    return box
end
