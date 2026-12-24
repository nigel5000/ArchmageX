local ADDON, _AMX = ...; local M = _AMX and _AMX.Module and _AMX.Module("QuestFlow") or _AMX
local unpack = unpack or table.unpack
local fontPath = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
local DEFAULT_ACCENT = { r = 0.910, g = 0.129, b = 0.153 }
local C = {
    black = { 0, 0, 0, 1 },
    hull = { 0.025, 0.029, 0.037, 1.00 },
    chrome = { 0.043, 0.048, 0.060, 1 },
    well = { 0.017, 0.020, 0.026, 0.99 },
    border = { 0.165, 0.182, 0.218, 0.95 },
    hairline = { 0.105, 0.116, 0.142, 0.88 },
    btn = { 0.068, 0.075, 0.092, 1 },
    btnHov = { 0.128, 0.116, 0.136, 1 },
    btnDn = { 0.048, 0.053, 0.066, 1 },
    closeHov = { 0.720, 0.110, 0.140, 1 },
    closeBorder = { 1.000, 0.320, 0.350, 1 },
    accent = { 0.910, 0.129, 0.153, 1 },
    accentBright = { 1.000, 0.294, 0.318, 1 },
    accentSoft = { 0.786, 0.146, 0.165, 0.92 },
    accentDim = { 0.546, 0.095, 0.115, 0.82 },
    accentPill = { 0.165, 0.051, 0.063, 1 },
    accentBtn = { 0.235, 0.063, 0.078, 1 },
    accentBtnHov = { 0.365, 0.090, 0.110, 1 },
    accentBtnDn = { 0.157, 0.043, 0.055, 1 },
    text = { 0.945, 0.957, 0.973, 1 },
    btnText = { 0.860, 0.890, 0.930, 1 },
    muted = { 0.565, 0.605, 0.665, 1 },
    sheen = { 1, 1, 1, 0.04 },
    thumbScroll = { 0.820, 0.165, 0.192, 0.70 },
    thumbScrollH = { 1.000, 0.294, 0.318, 0.95 },
}
local themeHooks, syncedTheme = {}, false
local function OnTheme(fn) themeHooks[#themeHooks + 1] = fn end
local function RefreshTheme()
    local r, g, b = DEFAULT_ACCENT.r, DEFAULT_ACCENT.g, DEFAULT_ACCENT.b
    local hub = _G.ArchmageX
    if hub and type(hub.GetActiveTheme) == "function" then
        local ok, t = pcall(hub.GetActiveTheme, hub)
        if ok and type(t) == "table" and type(t.r) == "number" and type(t.g) == "number" and type(t.b) == "number" then
            r, g, b = t.r, t.g, t.b
        end
    end
    local br, bg, bb = math.min(1, r * 1.12 + 0.16), math.min(1, g * 1.12 + 0.16), math.min(1, b * 1.12 + 0.16)
    C.accent[1], C.accent[2], C.accent[3] = r, g, b
    C.accentBright[1], C.accentBright[2], C.accentBright[3] = br, bg, bb
    C.accentSoft[1], C.accentSoft[2], C.accentSoft[3] = r * 0.84 + 0.04, g * 0.84 + 0.04, b * 0.84 + 0.04
    C.accentDim[1], C.accentDim[2], C.accentDim[3] = r * 0.60, g * 0.60, b * 0.60
    C.accentPill[1], C.accentPill[2], C.accentPill[3] = 0.030 + r * 0.155, 0.030 + g * 0.155, 0.040 + b * 0.155
    C.accentBtn[1], C.accentBtn[2], C.accentBtn[3] = 0.030 + r * 0.225, 0.030 + g * 0.225, 0.040 + b * 0.225
    C.accentBtnHov[1], C.accentBtnHov[2], C.accentBtnHov[3] = 0.040 + r * 0.355, 0.040 + g * 0.355, 0.050 + b * 0.355
    C.accentBtnDn[1], C.accentBtnDn[2], C.accentBtnDn[3] = 0.020 + r * 0.150, 0.020 + g * 0.150, 0.030 + b * 0.150
    C.btnHov[1], C.btnHov[2], C.btnHov[3] = 0.075 + r * 0.055, 0.082 + g * 0.048, 0.098 + b * 0.050
    C.thumbScroll[1], C.thumbScroll[2], C.thumbScroll[3] = math.min(1, r * 0.85 + 0.05), math.min(1, g * 0.85 + 0.05), math.min(1, b * 0.85 + 0.05)
    C.thumbScrollH[1], C.thumbScrollH[2], C.thumbScrollH[3] = br, bg, bb
    for _, fn in ipairs(themeHooks) do pcall(fn) end
end
local function SyncTheme()
    local hub = _G.ArchmageX
    if not syncedTheme and hub and type(hub.OnThemeChange) == "function" then
        syncedTheme = true
        pcall(hub.OnThemeChange, hub, RefreshTheme)
    end
    RefreshTheme()
end
local function Fill(parent, layer, color, sub)
    local t = parent:CreateTexture(nil, layer or "BACKGROUND", nil, sub)
    if t.SetSnapToPixelGrid then t:SetSnapToPixelGrid(true) end
    if t.SetTexelSnappingBias then t:SetTexelSnappingBias(0) end
    t:SetColorTexture(unpack(color))
    return t
end
local function Border(target, color, layer, inset, sub)
    local i = inset or 0
    local edges = {
        top = Fill(target, layer or "BORDER", color, sub),
        bottom = Fill(target, layer or "BORDER", color, sub),
        left = Fill(target, layer or "BORDER", color, sub),
        right = Fill(target, layer or "BORDER", color, sub),
    }
    edges.top:SetPoint("TOPLEFT", i, -i); edges.top:SetPoint("TOPRIGHT", -i, -i); edges.top:SetHeight(1)
    edges.bottom:SetPoint("BOTTOMLEFT", i, i); edges.bottom:SetPoint("BOTTOMRIGHT", -i, i); edges.bottom:SetHeight(1)
    edges.left:SetPoint("TOPLEFT", i, -i - 1); edges.left:SetPoint("BOTTOMLEFT", i, i + 1); edges.left:SetWidth(1)
    edges.right:SetPoint("TOPRIGHT", i, -i - 1); edges.right:SetPoint("BOTTOMRIGHT", i, i + 1); edges.right:SetWidth(1)
    function edges:SetColor(col)
        local r, g, b, a = unpack(col)
        edges.top:SetColorTexture(r, g, b, a); edges.bottom:SetColorTexture(r, g, b, a)
        edges.left:SetColorTexture(r, g, b, a); edges.right:SetColorTexture(r, g, b, a)
    end
    return edges
end
local function Level(target, base, offset)
    if target and target.SetFrameLevel then
        local root = type(base) == "number" and base or (base and base.GetFrameLevel and base:GetFrameLevel()) or 1
        target:SetFrameLevel(root + (offset or 0))
    end
end
local function CornerTicks(frame)
    local overlay = CreateFrame("Frame", nil, frame); overlay:SetAllPoints(frame)
    if overlay.EnableMouse then overlay:EnableMouse(false) end
    Level(overlay, frame, 10)
    local parts = {}
    for _, pt in ipairs({ { "TOPLEFT", 2, -2 }, { "TOPRIGHT", -2, -2 }, { "BOTTOMLEFT", 2, 2 }, { "BOTTOMRIGHT", -2, 2 } }) do
        local h = Fill(overlay, "OVERLAY", C.accentDim); h:SetPoint(pt[1], overlay, pt[1], pt[2], pt[3]); h:SetSize(7, 1)
        local v = Fill(overlay, "OVERLAY", C.accentDim); v:SetPoint(pt[1], overlay, pt[1], pt[2], pt[3]); v:SetSize(1, 5)
        parts[#parts + 1] = h; parts[#parts + 1] = v
    end
    overlay.textures = parts
    function overlay:Paint()
        local r, g, b, a = unpack(C.accentDim)
        for _, t in ipairs(parts) do t:SetColorTexture(r, g, b, a) end
    end
    return overlay
end
local function Font(parent, size, text, color)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetFont(fontPath, size, "")
    if fs.SetShadowOffset then fs:SetShadowOffset(1, -1) end
    if fs.SetShadowColor then fs:SetShadowColor(0, 0, 0, 0.85) end
    fs:SetTextColor(unpack(color or C.text))
    fs:SetText(text or "")
    return fs
end
local function WinButton(parent, label, width, handler, style)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(width, 22); b.uiStyle = style or "default"
    b.bg = Fill(b, "BACKGROUND", C.btn); b.bg:SetAllPoints(b)
    b.border = Border(b, C.hairline, "BORDER", 0)
    local sheen = Fill(b, "BORDER", C.sheen, 1)
    sheen:SetPoint("TOPLEFT", 1, -1); sheen:SetPoint("TOPRIGHT", -1, -1); sheen:SetHeight(1)
    b.label = Font(b, 10, label, C.btnText)
    b.label:SetPoint("CENTER"); b.label:SetJustifyH("CENTER")
    local function Paint()
        local hov, dn = b.hovered == true, b.pressed == true
        if b.uiStyle == "close" then
            b.bg:SetColorTexture(unpack(dn and C.btnDn or (hov and C.closeHov or C.btn)))
            b.border:SetColor(hov and C.closeBorder or C.hairline)
            b.label:SetTextColor(unpack(hov and { 1, 1, 1, 1 } or C.btnText))
        elseif b.uiStyle == "accent" then
            b.bg:SetColorTexture(unpack(dn and C.accentBtnDn or (hov and C.accentBtnHov or C.accentBtn)))
            b.border:SetColor(hov and C.accentBright or C.accentSoft)
            b.label:SetTextColor(1, 1, 1, 1)
        else
            b.bg:SetColorTexture(unpack(dn and C.btnDn or (hov and C.btnHov or C.btn)))
            b.border:SetColor(hov and C.accentDim or C.hairline)
            b.label:SetTextColor(unpack(hov and C.text or C.btnText))
        end
    end
    b:SetScript("OnEnter", function() b.hovered = true; Paint() end)
    b:SetScript("OnLeave", function() b.hovered = false; b.pressed = false; Paint() end)
    b:SetScript("OnMouseDown", function() b.pressed = true; Paint() end)
    b:SetScript("OnMouseUp", function() b.pressed = false; Paint() end)
    b:SetScript("OnClick", handler)
    OnTheme(Paint); Paint()
    return b
end

local debugWindow
local function RefreshDebugWindow(isLiveAppend)
    local frame = debugWindow
    if not frame or not frame:IsShown() then return end
    local loggingOn = M.db and M.db.debug == true
    if frame.SyncLoggingLabel then frame.SyncLoggingLabel() end
    local report, count = "", 0
    if M.BuildDebugReport then
        report, count = M.BuildDebugReport()
    end
    if isLiveAppend and frame.edit and frame.edit.hasFocus then
        frame.status:SetText(("%d entries | Logging: %s | Click Refresh to update"):format(count, loggingOn and "ON" or "OFF"))
        return
    end
    if frame.edit and frame.edit.ClearFocus and not isLiveAppend then frame.edit:ClearFocus() end
    frame.report = report
    local lines = 1
    for _ in report:gmatch("\n") do lines = lines + 1 end
    local viewH = (frame.scroll and frame.scroll.GetHeight and frame.scroll:GetHeight()) or 320
    frame.edit:SetHeight(math.max(viewH, lines * 14 + 24))
    frame.edit:SetText(report)
    if frame.SyncScroll then frame.SyncScroll() end
    if isLiveAppend and frame.scrollbar and frame.scrollRange and frame.scrollRange > 0 then
        frame.scrollbar:SetValue(frame.scrollRange)
        if frame.scroll.SetVerticalScroll then frame.scroll:SetVerticalScroll(frame.scrollRange) end
    elseif not isLiveAppend then
        if frame.edit.SetCursorPosition then frame.edit:SetCursorPosition(0) end
        if frame.scroll.SetVerticalScroll then frame.scroll:SetVerticalScroll(0) end
        if frame.scrollbar then frame.scrollbar:SetValue(0) end
    end
    frame.status:SetText(("%d entries | Logging: %s | Use Select Text, then Ctrl+C"):format(count, loggingOn and "ON" or "OFF"))
end

local function CreateDebugWindow()
    SyncTheme()
    local frame = CreateFrame("Frame", "QuestFlowDebugWindow", UIParent)
    frame:Hide()
    local uiW = (UIParent and UIParent.GetWidth and UIParent:GetWidth()) or 1365
    local uiH = (UIParent and UIParent.GetHeight and UIParent:GetHeight()) or 768
    local width = math.min(760, math.max(520, uiW - 48))
    local height = math.min(480, math.max(320, uiH - 48))
    frame:SetSize(width, height)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("DIALOG")
    if ArchmageX and ArchmageX.MakeToplevel then ArchmageX.MakeToplevel(frame) elseif frame.SetToplevel then frame:SetToplevel(true) end
    Level(frame, 100, 0)
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame.bg = Fill(frame, "BACKGROUND", C.hull, 0); frame.bg:SetAllPoints(frame)
    frame.outerBorder = Border(frame, C.black, "BORDER", 0, 0)
    frame.innerBorder = Border(frame, C.border, "BORDER", 1, 1)
    frame.topStripe = Fill(frame, "OVERLAY", C.accent)
    frame.topStripe:SetPoint("TOPLEFT", 2, -2); frame.topStripe:SetPoint("TOPRIGHT", -2, -2); frame.topStripe:SetHeight(2)
    frame.cornerTicks = CornerTicks(frame)
    local hdr = Fill(frame, "BACKGROUND", C.chrome, 1)
    hdr:SetPoint("TOPLEFT", 2, -4); hdr:SetPoint("TOPRIGHT", -2, -4); hdr:SetHeight(38)
    local hdrLine = Fill(frame, "BORDER", C.hairline, 2)
    hdrLine:SetPoint("TOPLEFT", 2, -42); hdrLine:SetPoint("TOPRIGHT", -2, -42); hdrLine:SetHeight(1)
    local emblem = CreateFrame("Frame", nil, frame)
    emblem:SetPoint("TOPLEFT", 12, -10); emblem:SetSize(26, 26)
    Fill(emblem, "BACKGROUND", C.black):SetAllPoints(emblem)
    emblem.border = Border(emblem, C.accentDim, "BORDER", 0)
    local emblemTex = emblem:CreateTexture(nil, "ARTWORK")
    emblemTex:SetPoint("TOPLEFT", emblem, "TOPLEFT", 1, -1); emblemTex:SetPoint("BOTTOMRIGHT", emblem, "BOTTOMRIGHT", -1, 1)
    emblemTex:SetTexture("Interface\\AddOns\\ArchmageX\\Modules\\QuestFlow\\Icon")
    if emblemTex.SetTexCoord then emblemTex:SetTexCoord(0.03, 0.97, 0.03, 0.97) end
    frame.headerIcon = emblem
    local ftr = Fill(frame, "BACKGROUND", C.chrome, 1)
    ftr:SetPoint("BOTTOMLEFT", 2, 2); ftr:SetPoint("BOTTOMRIGHT", -2, 2); ftr:SetHeight(44)
    local ftrLine = Fill(frame, "BORDER", C.hairline, 2)
    ftrLine:SetPoint("BOTTOMLEFT", 2, 46); ftrLine:SetPoint("BOTTOMRIGHT", -2, 46); ftrLine:SetHeight(1)

    local header = CreateFrame("Frame", nil, frame)
    header:SetPoint("TOPLEFT"); header:SetPoint("TOPRIGHT", -48, 0); header:SetHeight(40)
    header:EnableMouse(true); header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart", function() frame:StartMoving() end)
    header:SetScript("OnDragStop", function() frame:StopMovingOrSizing() end)
    local title = Font(header, 14, "INSTANTQUESTFLOW DEBUG", C.text)
    title:SetPoint("TOPLEFT", 46, -15)
    local pill = CreateFrame("Frame", nil, frame)
    pill:SetSize(52, 18); pill:SetPoint("LEFT", title, "RIGHT", 10, 0)
    pill.bg = Fill(pill, "BACKGROUND", C.accentPill); pill.bg:SetAllPoints(pill)
    pill.border = Border(pill, C.accentDim, "BORDER", 0)
    local vtext = Font(pill, 10, "v" .. (M.version or "0.1.14"), C.accentBright)
    vtext:SetPoint("CENTER"); vtext:SetJustifyH("CENTER")
    OnTheme(function()
        frame.topStripe:SetColorTexture(unpack(C.accent))
        frame.cornerTicks:Paint()
        emblem.border:SetColor(C.accentDim)
        pill.bg:SetColorTexture(unpack(C.accentPill))
        pill.border:SetColor(C.accentDim)
        vtext:SetTextColor(unpack(C.accentBright))
    end)

    WinButton(frame, "X", 24, function() frame:Hide() end, "close"):SetPoint("TOPRIGHT", -12, -11)

    local codeWell = CreateFrame("Frame", nil, frame)
    codeWell:SetPoint("TOPLEFT", 16, -54)
    codeWell:SetPoint("BOTTOMRIGHT", -16, 54)
    Level(codeWell, frame, 1)
    codeWell.bg = Fill(codeWell, "BACKGROUND", C.well); codeWell.bg:SetAllPoints(codeWell)
    codeWell.outer = Border(codeWell, C.black, "BORDER", 0)
    codeWell.border = Border(codeWell, C.border, "ARTWORK", 1)
    codeWell:EnableMouse(true)

    local scroll = CreateFrame("ScrollFrame", nil, codeWell)
    scroll:SetPoint("TOPLEFT", codeWell, "TOPLEFT", 6, -6)
    scroll:SetPoint("BOTTOMRIGHT", codeWell, "BOTTOMRIGHT", -18, 6)
    Level(scroll, codeWell, 2)
    if scroll.SetClipsChildren then scroll:SetClipsChildren(true) end
    scroll:EnableMouse(true)
    frame.codeWell, frame.scroll = codeWell, scroll

    frame.scrollRange = 0
    local sb = CreateFrame("Slider", nil, codeWell)
    sb:SetSize(8, height - 120); sb:SetOrientation("VERTICAL")
    sb:SetPoint("TOPRIGHT", codeWell, "TOPRIGHT", -5, -6)
    sb:SetPoint("BOTTOMRIGHT", codeWell, "BOTTOMRIGHT", -5, 6)
    Level(sb, codeWell, 4)
    sb.bg = Fill(sb, "BACKGROUND", C.well); sb.bg:SetAllPoints(sb)
    sb.border = Border(sb, C.hairline, "BORDER", 0)
    local thumb = Fill(sb, "OVERLAY", C.thumbScroll); thumb:SetSize(6, 36)
    sb:SetThumbTexture(thumb); sb.thumb = thumb
    sb:SetMinMaxValues(0, 0); sb:SetValueStep(1)
    if sb.SetObeyStepOnDrag then sb:SetObeyStepOnDrag(true) end
    sb:SetValue(0); sb:EnableMouse(true)
    sb:SetScript("OnValueChanged", function(_, val)
        if scroll.SetVerticalScroll then scroll:SetVerticalScroll(val) end
    end)
    local function PaintBar()
        thumb:SetColorTexture(unpack(sb.hovered and C.thumbScrollH or C.thumbScroll))
        sb.border:SetColor(sb.hovered and C.border or C.hairline)
    end
    sb:SetScript("OnEnter", function() sb.hovered = true; PaintBar() end)
    sb:SetScript("OnLeave", function() sb.hovered = false; PaintBar() end)
    OnTheme(PaintBar); PaintBar()
    frame.scrollbar = sb

    local edit = CreateFrame("EditBox", nil, scroll)
    frame.edit = edit
    Level(edit, scroll, 1)
    edit:SetFont(fontPath, 11, "")
    edit:SetTextColor(unpack(C.text))
    edit:SetWidth(width - 66)
    edit:SetHeight(math.max(240, height - 120))
    edit:SetMultiLine(true)
    edit:SetAutoFocus(false)
    edit:SetMaxLetters(0)

    local function PaintWell()
        codeWell.border:SetColor(edit.hasFocus and C.accentBright or C.border)
    end
    OnTheme(PaintWell)

    local function SyncScroll()
        local viewH = (scroll.GetHeight and scroll:GetHeight()) or 320
        local editH = (edit.GetHeight and edit:GetHeight()) or 320
        frame.scrollRange = math.max(0, editH - viewH)
        sb:SetMinMaxValues(0, frame.scrollRange)
        sb:SetValue(math.min(sb:GetValue(), frame.scrollRange))
        local ratio = math.max(0.10, math.min(0.85, viewH / math.max(1, editH)))
        local barLen = (sb.GetHeight and sb:GetHeight()) or viewH
        thumb:SetHeight(math.max(26, math.floor(barLen * ratio)))
        sb:SetShown(frame.scrollRange > 1)
    end
    frame.SyncScroll = SyncScroll

    local function Wheel(_, delta)
        sb:SetValue(math.max(0, math.min(frame.scrollRange, sb:GetValue() - delta * 44)))
    end
    for _, target in ipairs({ codeWell, scroll, sb }) do
        target:EnableMouseWheel(true); target:SetScript("OnMouseWheel", Wheel)
    end
    codeWell:SetScript("OnMouseDown", function() edit:SetFocus() end)
    scroll:SetScript("OnMouseDown", function() edit:SetFocus() end)

    edit:SetScript("OnEditFocusGained", function(self) self.hasFocus = true; PaintWell() end)
    edit:SetScript("OnEditFocusLost", function(self) self.hasFocus = false; PaintWell() end)
    edit:SetScript("OnEscapePressed", function() frame:Hide() end)
    edit:SetScript("OnTextChanged", function(self, userInput)
        if userInput and frame.report then self:SetText(frame.report) end
        SyncScroll()
    end)
    scroll:SetScrollChild(edit)

    frame.status = Font(frame, 10, "", C.muted)
    frame.status:SetPoint("BOTTOMLEFT", 16, 17)
    local selectText = WinButton(frame, "Select Text", 96, function()
        edit:SetFocus()
        if edit.HighlightText then edit:HighlightText() end
    end, "accent")
    selectText:SetPoint("BOTTOMRIGHT", -16, 12)
    frame.selectTextBtn = selectText

    local refreshBtn = WinButton(frame, "Refresh", 72, function() RefreshDebugWindow(false) end)
    refreshBtn:SetPoint("RIGHT", selectText, "LEFT", -6, 0)
    frame.refreshBtn = refreshBtn

    local clearBtn = WinButton(frame, "Clear Log", 80, function()
        if M.ClearDebugLog then M.ClearDebugLog() end
        RefreshDebugWindow(false)
    end)
    clearBtn:SetPoint("RIGHT", refreshBtn, "LEFT", -6, 0)
    frame.clearBtn = clearBtn

    local loggingBtn
    local function SyncLoggingLabel()
        if loggingBtn and loggingBtn.label then
            loggingBtn.label:SetText("Logging: " .. ((M.db and M.db.debug) and "On" or "Off"))
        end
    end
    loggingBtn = WinButton(frame, "Logging: Off", 96, function()
        if M.SetDebugEnabled then M.SetDebugEnabled(not (M.db and M.db.debug)) end
        SyncLoggingLabel()
        if ArchmageX and ArchmageX.RefreshOptions then ArchmageX:RefreshOptions() end
    end)
    loggingBtn:SetPoint("RIGHT", clearBtn, "LEFT", -6, 0)
    frame.loggingBtn = loggingBtn
    frame.SyncLoggingLabel = SyncLoggingLabel
    SyncLoggingLabel()

    frame:SetScript("OnHide", function() edit:ClearFocus() end)
    if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, "QuestFlowDebugWindow") end
    return frame
end

function M.RefreshDebugWindow(isLiveAppend)
    RefreshDebugWindow(isLiveAppend)
end

function M.OpenDebugWindow()
    debugWindow = debugWindow or CreateDebugWindow()
    if debugWindow.SyncLoggingLabel then debugWindow.SyncLoggingLabel() end
    debugWindow:Show()
    RefreshDebugWindow(false)
    return debugWindow
end

local function Command(text)
    local handler=SlashCmdList.QUESTFLOW
    if type(handler)=="function" then handler(text) end
end
local function Read(key)
    local db=_G.QuestFlowDB
    if type(db)=="table" then
        local value=db[key]
        if not (issecretvalue and issecretvalue(value)) then return value end
    end
end
local function Check(label,key,command)
    return {kind="check",label=label,get=function() return Read(key) end,
        set=function(value) Command((command and command.." " or "")..(value and "on" or "off")) end}
end
local function Number(label,key,command,low,high,unit)
    return {kind="number",label=label,min=low,max=high,unit=unit,get=function() return Read(key) end,
        set=function(value) Command((command or key).." "..value) end}
end
local function Choice(label,key,command,choices)
    return {kind="choice",label=label,choices=choices,get=function() return Read(key) end,
        set=function(value) Command((command or key).." "..value) end}
end
local function Action(label,command)
    return {kind="action",label=label,run=function() Command(command) end}
end
local function Note(label,height) return {kind="note",label=label,height=height or 48} end
local spec={
    title=M.title,version=M.version,alias="qf",icon="Interface\\AddOns\\ArchmageX\\Modules\\QuestFlow\\Icon",
    description="Automatically accept and turn in quests and advance single-option conversations. Multiple reward choices always stay manual.",
    isEnabled=function() return Read("enabled") end,setEnabled=function(v) M.SetEnabled(v) end,
    suppressMinimap=function() if M.minimapButton then M.minimapButton:Hide() end end,
    options={
        Check("Automatically Accept and Turn In Quests","enabled"),
        Check("Skip Low-Level Quests","skipLowLevel","skiplow"),
        Check("Advance Single-Option Conversations","autoGossip","gossip"),
        Check("Debug Logging (Log Window)","debug","debug"),
        Number("Interaction Delay","interactionDelay","delay",0,2,"seconds"),
        Note("0 is fastest. Adds a pause before each automatic action. Stalled requests also have bounded, latency-aware recovery; successful replies advance immediately.",64),
        Note("Open the quest giver yourself. With multiple reward choices, choose the item and complete the quest manually. A sole reward is claimed automatically.",64),
        Note("Hold Left Shift to pause and release to resume. Hold Right Shift when opening a quest giver to handle the whole conversation manually. Repeatables run once per conversation.",64),
        {kind="action",label="Open Debug Log",run=function() M.OpenDebugWindow() end},
        Action("Print Status","status"),
    },
}

local function Register()
    SyncTheme()
    if ArchmageX and type(ArchmageX.Register)=="function" then ArchmageX:Register("QuestFlow",spec) end
end
Register()
local events=CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent",function(_,_,name)
    if name==ADDON or name=="ArchmageX" then Register() end
end)
