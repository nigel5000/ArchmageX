local addon, _AMX = ...; local M = _AMX and _AMX.Module and _AMX.Module("PowerCastBar") or _AMX
local unpack = unpack or table.unpack
local FONT_PATH = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
local BACK = "Interface\\Buttons\\WHITE8X8"
local BLIZZARD_BAR_ATLAS = "ui-castingbar-filling-standard"
local BLIZZARD_BAR_FALLBACK = "Interface\\TargetingFrame\\UI-StatusBar"
local BLIZZARD_SPARK_TEX = "Interface\\CastingBar\\UI-CastingBar-Spark"
local frame, driver, cast, finishing
local sentProc, sentBarrage
local procUp, procInstance
local spellCapacity, lastCapacity, lastSpell = {}, nil, nil
local preview, retry, settle, nextPoll, moving
local stocks, writingAlpha = {}, false
local budgetInterval = .10
local pendingCraft, craftBatch
local craftHooked = {}

local function Snap(tex)
    if tex.SetSnapToPixelGrid then tex:SetSnapToPixelGrid(true) end
    if tex.SetTexelSnappingBias then tex:SetTexelSnappingBias(0) end
    return tex
end

local function Texture(parent, layer, r, g, b, a, sublevel)
    local texture = Snap(parent:CreateTexture(nil, layer, nil, sublevel))
    if r then texture:SetColorTexture(r, g, b, a or 1) end
    return texture
end

local function Text(parent, size, align)
    local text = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    text:SetFont(FONT_PATH, size, "OUTLINE")
    text:SetJustifyH(align)
    text:SetWordWrap(false)
    return text
end

local function Bar(parent)
    local bar = CreateFrame("StatusBar", nil, parent)
    bar:SetStatusBarTexture(BACK)
    return bar
end

-- Shared Fighter-Jet HUD + Tesla Roadster Flight Deck theme and procedural UI kit.
local UI = {}
M.UI = UI
local DEFAULT_ACCENT = { r = 0.910, g = 0.129, b = 0.153 }
local C = {
    black        = { 0.000, 0.000, 0.000, 1.00 },
    hull         = { 0.028, 0.032, 0.041, 1.00 },
    hudHull      = { 0.026, 0.030, 0.039, 0.94 },
    chrome       = { 0.048, 0.054, 0.068, 1.00 },
    well         = { 0.018, 0.021, 0.028, 0.96 },
    border       = { 0.188, 0.206, 0.244, 0.96 },
    hairline     = { 0.118, 0.130, 0.158, 0.85 },
    chamber      = { 0.105, 0.118, 0.145, 0.72 },
    accent       = { 0.910, 0.129, 0.153, 1.00 },
    accentBright = { 1.000, 0.294, 0.318, 1.00 },
    accentSoft   = { 0.786, 0.146, 0.165, 0.92 },
    accentDim    = { 0.546, 0.095, 0.115, 0.80 },
    accentGlow   = { 0.910, 0.129, 0.153, 0.25 },
    accentPill   = { 0.165, 0.051, 0.063, 1.00 },
    accentBtn    = { 0.235, 0.063, 0.078, 1.00 },
    accentBtnHov = { 0.365, 0.090, 0.110, 1.00 },
    accentBtnDn  = { 0.157, 0.043, 0.055, 1.00 },
    btn          = { 0.098, 0.106, 0.128, 1.00 },
    btnHover     = { 0.160, 0.142, 0.162, 1.00 },
    btnDown      = { 0.064, 0.069, 0.084, 1.00 },
    closeHover   = { 0.720, 0.110, 0.140, 1.00 },
    closeBorder  = { 1.000, 0.320, 0.350, 1.00 },
    onTrack      = { 0.275, 0.047, 0.063, 1.00 },
    onEdge       = { 0.960, 0.220, 0.247, 0.92 },
    offTrack     = { 0.045, 0.050, 0.062, 1.00 },
    offEdge      = { 0.205, 0.220, 0.258, 1.00 },
    thumbOn      = { 0.980, 0.945, 0.945, 1.00 },
    thumbOff     = { 0.560, 0.592, 0.655, 1.00 },
    text         = { 0.945, 0.957, 0.973, 1.00 },
    muted        = { 0.600, 0.635, 0.695, 1.00 },
    dim          = { 0.435, 0.468, 0.525, 1.00 },
    sheen        = { 1.000, 1.000, 1.000, 0.05 },
}
UI.C = C

local uiThemeHooks = {}
function UI.OnTheme(fn)
    if type(fn) == "function" then uiThemeHooks[#uiThemeHooks + 1] = fn end
end

local function SetRGBA(dst, r, g, b, a)
    dst[1], dst[2], dst[3], dst[4] = M.Clamp(r, 0, 1), M.Clamp(g, 0, 1), M.Clamp(b, 0, 1), a or 1
end

local function ReadThemeRGB()
    local hub = _G.ArchmageX
    if hub and type(hub.GetActiveTheme) == "function" then
        local ok, theme = pcall(hub.GetActiveTheme, hub)
        if ok and type(theme) == "table" and M.Number(theme.r) and M.Number(theme.g) and M.Number(theme.b) then
            return theme.r, theme.g, theme.b
        end
    end
    return DEFAULT_ACCENT.r, DEFAULT_ACCENT.g, DEFAULT_ACCENT.b
end
M.GlobalColor = ReadThemeRGB

function UI.RefreshPalette()
    local r, g, b = ReadThemeRGB()
    local br, bg, bb = M.Clamp(r * 1.12 + 0.16, 0, 1), M.Clamp(g * 1.12 + 0.16, 0, 1), M.Clamp(b * 1.12 + 0.16, 0, 1)
    SetRGBA(C.accent,       r, g, b, 1.00)
    SetRGBA(C.accentBright, br, bg, bb, 1.00)
    SetRGBA(C.accentSoft,   r * 0.84 + 0.04, g * 0.84 + 0.04, b * 0.84 + 0.04, 0.92)
    SetRGBA(C.accentDim,    r * 0.60, g * 0.60, b * 0.60, 0.82)
    SetRGBA(C.accentGlow,   r, g, b, 0.26)
    SetRGBA(C.accentPill,   0.030 + r * 0.155, 0.030 + g * 0.155, 0.040 + b * 0.155, 1.00)
    SetRGBA(C.accentBtn,    0.030 + r * 0.225, 0.030 + g * 0.225, 0.040 + b * 0.225, 1.00)
    SetRGBA(C.accentBtnHov, 0.040 + r * 0.355, 0.040 + g * 0.355, 0.050 + b * 0.355, 1.00)
    SetRGBA(C.accentBtnDn,  0.020 + r * 0.150, 0.020 + g * 0.150, 0.030 + b * 0.150, 1.00)
    SetRGBA(C.btnHover,     0.110 + r * 0.055, 0.116 + g * 0.048, 0.134 + b * 0.050, 1.00)
    SetRGBA(C.onTrack,      0.018 + r * 0.285, 0.018 + g * 0.285, 0.024 + b * 0.285, 1.00)
    SetRGBA(C.onEdge,       r * 1.06 + 0.04, g * 1.06 + 0.04, b * 1.06 + 0.04, 0.92)
    SetRGBA(C.thumbOn,      0.920 + r * 0.07, 0.920 + g * 0.07, 0.920 + b * 0.07, 1.00)
end

function M.RefreshHUDTheme()
    UI.RefreshPalette()
    for _, fn in ipairs(uiThemeHooks) do pcall(fn) end
end

function UI.SyncHubTheme()
    local hub = _G.ArchmageX
    if hub and type(hub.OnThemeChange) == "function" then
        pcall(hub.OnThemeChange, hub, M.RefreshHUDTheme)
    end
end

function UI.Fill(parent, layer, color, sublevel)
    local tex = Snap(parent:CreateTexture(nil, layer or "BACKGROUND", nil, sublevel))
    tex:SetColorTexture(unpack(color))
    return tex
end

function UI.Border(target, color, thickness, layer, inset, sublevel)
    local t, i = thickness or 1, inset or 0
    local top = UI.Fill(target, layer or "BORDER", color, sublevel)
    top:SetPoint("TOPLEFT", target, "TOPLEFT", i, -i)
    top:SetPoint("TOPRIGHT", target, "TOPRIGHT", -i, -i)
    top:SetHeight(t)
    local bottom = UI.Fill(target, layer or "BORDER", color, sublevel)
    bottom:SetPoint("BOTTOMLEFT", target, "BOTTOMLEFT", i, i)
    bottom:SetPoint("BOTTOMRIGHT", target, "BOTTOMRIGHT", -i, i)
    bottom:SetHeight(t)
    local left = UI.Fill(target, layer or "BORDER", color, sublevel)
    left:SetPoint("TOPLEFT", target, "TOPLEFT", i, -i - t)
    left:SetPoint("BOTTOMLEFT", target, "BOTTOMLEFT", i, i + t)
    left:SetWidth(t)
    local right = UI.Fill(target, layer or "BORDER", color, sublevel)
    right:SetPoint("TOPRIGHT", target, "TOPRIGHT", -i, -i - t)
    right:SetPoint("BOTTOMRIGHT", target, "BOTTOMRIGHT", -i, i + t)
    right:SetWidth(t)
    local edges = { top = top, bottom = bottom, left = left, right = right }
    function edges:SetColor(c)
        local r, g, b, a = unpack(c)
        top:SetColorTexture(r, g, b, a)
        bottom:SetColorTexture(r, g, b, a)
        left:SetColorTexture(r, g, b, a)
        right:SetColorTexture(r, g, b, a)
    end
    function edges:SetShown(shown)
        top:SetShown(shown); bottom:SetShown(shown); left:SetShown(shown); right:SetShown(shown)
    end
    function edges:SetInset(newInset)
        local n = newInset or 0
        top:ClearAllPoints(); top:SetPoint("TOPLEFT", target, "TOPLEFT", n, -n); top:SetPoint("TOPRIGHT", target, "TOPRIGHT", -n, -n)
        bottom:ClearAllPoints(); bottom:SetPoint("BOTTOMLEFT", target, "BOTTOMLEFT", n, n); bottom:SetPoint("BOTTOMRIGHT", target, "BOTTOMRIGHT", -n, n)
        left:ClearAllPoints(); left:SetPoint("TOPLEFT", target, "TOPLEFT", n, -n - t); left:SetPoint("BOTTOMLEFT", target, "BOTTOMLEFT", n, n + t)
        right:ClearAllPoints(); right:SetPoint("TOPRIGHT", target, "TOPRIGHT", -n, -n - t); right:SetPoint("BOTTOMRIGHT", target, "BOTTOMRIGHT", -n, n + t)
    end
    return edges
end

function UI.CornerTicks(target, color, lenH, lenV, thickness, inset, levelOffset)
    local overlay = CreateFrame("Frame", nil, target)
    overlay:SetAllPoints(target)
    overlay:EnableMouse(false)
    local baseLevel = M.Safe(target.GetFrameLevel, target) or 1
    M.Method(overlay, "SetFrameLevel", baseLevel + (levelOffset or 6))
    local lh, lv, t, i = lenH or 10, lenV or 8, thickness or 1, inset or 2
    local corners = {
        { "TOPLEFT",     i, -i },
        { "TOPRIGHT",   -i, -i },
        { "BOTTOMLEFT",  i,  i },
        { "BOTTOMRIGHT", -i, i },
    }
    local hParts, vParts = {}, {}
    for idx, spec in ipairs(corners) do
        local pt, ox, oy = spec[1], spec[2], spec[3]
        local h = UI.Fill(overlay, "OVERLAY", color)
        h:SetPoint(pt, overlay, pt, ox, oy)
        h:SetSize(lh, t)
        local v = UI.Fill(overlay, "OVERLAY", color)
        v:SetPoint(pt, overlay, pt, ox, oy)
        v:SetSize(t, lv)
        hParts[idx], vParts[idx] = h, v
    end
    function overlay:SetColor(c)
        local r, g, b, a = unpack(c)
        for idx = 1, 4 do
            hParts[idx]:SetColorTexture(r, g, b, a)
            vParts[idx]:SetColorTexture(r, g, b, a)
        end
    end
    function overlay:SetLengths(newH, newV)
        for idx = 1, 4 do
            hParts[idx]:SetSize(newH, t)
            vParts[idx]:SetSize(t, newV)
        end
    end
    return overlay
end

function UI.Font(parent, size, color, align, flags)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetFont(FONT_PATH, size or 11, flags or "")
    local r, g, b, a = unpack(color or C.text)
    fs:SetTextColor(r, g, b, a or 1)
    fs:SetJustifyH(align or "LEFT")
    fs:SetWordWrap(false)
    if fs.SetShadowOffset then fs:SetShadowOffset(1, -1) end
    if fs.SetShadowColor then fs:SetShadowColor(0, 0, 0, 0.85) end
    return fs
end

function UI.Section(parent, text, x, y, width)
    local pip = UI.Fill(parent, "ARTWORK", C.accent)
    pip:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y - 3)
    pip:SetSize(3, 10)
    local label = UI.Font(parent, 10, C.accentBright, "LEFT")
    label:SetPoint("TOPLEFT", parent, "TOPLEFT", x + 8, y - 1)
    label:SetText(text)
    local rule = UI.Fill(parent, "ARTWORK", C.hairline)
    rule:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y - 16)
    rule:SetSize(width or 300, 1)
    UI.OnTheme(function()
        pip:SetColorTexture(unpack(C.accent))
        label:SetTextColor(unpack(C.accentBright))
    end)
    return label
end

function UI.CloseButton(parent, onClick)
    local btn = CreateFrame("Button", nil, parent)
    btn:SetSize(22, 22)
    btn:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -10, -9)
    local bg = UI.Fill(btn, "BACKGROUND", C.btn)
    bg:SetAllPoints()
    local border = UI.Border(btn, C.border, 1, "BORDER", 0)
    local glyph = UI.Font(btn, 13, C.text, "CENTER")
    glyph:SetPoint("CENTER", btn, "CENTER", 0, 1)
    glyph:SetText("x")
    btn:SetScript("OnEnter", function()
        bg:SetColorTexture(unpack(C.closeHover))
        border:SetColor(C.closeBorder)
        glyph:SetTextColor(1, 1, 1, 1)
    end)
    btn:SetScript("OnLeave", function()
        bg:SetColorTexture(unpack(C.btn))
        border:SetColor(C.border)
        glyph:SetTextColor(unpack(C.text))
    end)
    btn:SetScript("OnClick", onClick)
    return btn
end

function UI.StyleWindow(panel, title, badgeText, width, height, closeFn)
    panel:SetSize(width, height)
    panel:SetFrameStrata("DIALOG")
    if ArchmageX and ArchmageX.MakeToplevel then ArchmageX.MakeToplevel(panel) elseif panel.SetToplevel then panel:SetToplevel(true) end
    panel:SetClampedToScreen(true)
    panel:SetMovable(true)
    panel:EnableMouse(true)
    local bg = UI.Fill(panel, "BACKGROUND", C.hull, -8)
    bg:SetAllPoints()
    UI.Border(panel, C.black, 1, "BORDER", 0)
    UI.Border(panel, C.border, 1, "BORDER", 1)
    local header = UI.Fill(panel, "BACKGROUND", C.chrome, -4)
    header:SetPoint("TOPLEFT", panel, "TOPLEFT", 2, -2)
    header:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -2, -2)
    header:SetHeight(38)
    local crown = UI.Fill(panel, "ARTWORK", C.accent)
    crown:SetPoint("TOPLEFT", panel, "TOPLEFT", 2, -2)
    crown:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -2, -2)
    crown:SetHeight(2)
    local sep = UI.Fill(panel, "ARTWORK", C.hairline)
    sep:SetPoint("TOPLEFT", panel, "TOPLEFT", 2, -40)
    sep:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -2, -40)
    sep:SetHeight(1)
    local ticks = UI.CornerTicks(panel, C.accentBright, 10, 8, 1, 3, 6)
    local drag = CreateFrame("Frame", nil, panel)
    drag:SetPoint("TOPLEFT", 0, 0)
    drag:SetPoint("TOPRIGHT", -38, 0)
    drag:SetHeight(40)
    drag:EnableMouse(true)
    drag:RegisterForDrag("LeftButton")
    drag:SetScript("OnDragStart", function() panel:StartMoving() end)
    drag:SetScript("OnDragStop", function() panel:StopMovingOrSizing() end)
    UI.CloseButton(panel, closeFn or function() panel:Hide() end)
    local iconSock = CreateFrame("Frame", nil, panel)
    iconSock:SetPoint("TOPLEFT", panel, "TOPLEFT", 12, -8)
    iconSock:SetSize(26, 26)
    UI.Fill(iconSock, "BACKGROUND", C.black):SetAllPoints(iconSock)
    iconSock.border = UI.Border(iconSock, C.accentDim, 1, "BORDER", 0)
    local iconTex = iconSock:CreateTexture(nil, "ARTWORK")
    iconTex:SetPoint("TOPLEFT", iconSock, "TOPLEFT", 1, -1)
    iconTex:SetPoint("BOTTOMRIGHT", iconSock, "BOTTOMRIGHT", -1, 1)
    iconTex:SetTexture(M.icon)
    if iconTex.SetTexCoord then iconTex:SetTexCoord(0.03, 0.97, 0.03, 0.97) end
    panel.headerIcon = iconSock
    local titleFS = UI.Font(panel, 13, C.text, "LEFT")
    titleFS:SetPoint("TOPLEFT", panel, "TOPLEFT", 46, -13)
    titleFS:SetText(title)
    if badgeText then
        local badge = UI.Font(panel, 10, C.muted, "LEFT")
        badge:SetPoint("LEFT", titleFS, "RIGHT", 10, -1)
        badge:SetText(badgeText)
    end
    UI.OnTheme(function()
        crown:SetColorTexture(unpack(C.accent))
        iconSock.border:SetColor(C.accentDim)
        ticks:SetColor(C.accentBright)
    end)
    return header
end

function UI.Button(parent, title, x, y, width, height, onClick, style)
    local btn = CreateFrame("Button", nil, parent)
    btn:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    btn:SetSize(width, height or 24)
    local isAccent = style == "accent"
    local isMode = style == "mode"
    local bg = UI.Fill(btn, "BACKGROUND", isAccent and C.accentBtn or C.btn)
    bg:SetAllPoints()
    local sheen = UI.Fill(btn, "BORDER", C.sheen)
    sheen:SetPoint("TOPLEFT", btn, "TOPLEFT", 1, -1)
    sheen:SetPoint("TOPRIGHT", btn, "TOPRIGHT", -1, -1)
    sheen:SetHeight(1)
    local border = UI.Border(btn, isAccent and C.accentSoft or C.border, 1, "BORDER", 0)
    local label = UI.Font(btn, 11, C.text, "CENTER")
    label:SetPoint("LEFT", btn, "LEFT", 4, 0)
    label:SetPoint("RIGHT", btn, "RIGHT", -4, 0)
    label:SetText(title)
    local hovered, enabled = false, true
    local function Paint()
        if not enabled then
            if isMode then
                bg:SetColorTexture(unpack(C.accentPill))
                border:SetColor(C.accentBright)
                label:SetTextColor(unpack(C.text))
            else
                bg:SetColorTexture(unpack(C.offTrack))
                border:SetColor(C.hairline)
                label:SetTextColor(unpack(C.dim))
            end
        elseif isAccent then
            bg:SetColorTexture(unpack(hovered and C.accentBtnHov or C.accentBtn))
            border:SetColor(hovered and C.accentBright or C.accentSoft)
            label:SetTextColor(1, 1, 1, 1)
        else
            bg:SetColorTexture(unpack(hovered and C.btnHover or C.btn))
            border:SetColor(hovered and C.accentSoft or C.border)
            label:SetTextColor(unpack(hovered and C.text or C.text))
        end
    end
    function btn:SetText(value) label:SetText(value) end
    function btn:SetEnabled(value)
        enabled = value ~= false
        if btn.Enable and btn.Disable then
            if enabled then btn:Enable() else btn:Disable() end
        end
        Paint()
    end
    btn:SetScript("OnEnter", function() hovered = true; Paint() end)
    btn:SetScript("OnLeave", function() hovered = false; Paint() end)
    btn:SetScript("OnMouseDown", function()
        if enabled then bg:SetColorTexture(unpack(isAccent and C.accentBtnDn or C.btnDown)) end
    end)
    btn:SetScript("OnMouseUp", Paint)
    btn:SetScript("OnClick", function(self) if enabled and onClick then onClick(self) end end)
    UI.OnTheme(Paint)
    Paint()
    return btn
end

function UI.Toggle(parent, title, x, y, onClick)
    local btn = CreateFrame("Button", nil, parent)
    btn:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    btn:SetSize(244, 22)
    local track = CreateFrame("Frame", nil, btn)
    track:SetPoint("LEFT", btn, "LEFT", 0, 0)
    track:SetSize(32, 16)
    local trackBg = UI.Fill(track, "BACKGROUND", C.offTrack)
    trackBg:SetAllPoints()
    local trackBorder = UI.Border(track, C.offEdge, 1, "BORDER", 0)
    local thumb = UI.Fill(track, "OVERLAY", C.thumbOff)
    thumb:SetSize(12, 10)
    local label = UI.Font(btn, 11, C.text, "LEFT")
    label:SetPoint("LEFT", track, "RIGHT", 8, 0)
    label:SetText(title)
    local checked, enabled, hovered = false, true, false
    local function Paint()
        thumb:ClearAllPoints()
        if checked then
            trackBg:SetColorTexture(unpack(C.onTrack))
            trackBorder:SetColor(hovered and C.accentBright or C.onEdge)
            thumb:SetColorTexture(unpack(C.thumbOn))
            thumb:SetPoint("RIGHT", track, "RIGHT", -3, 0)
            label:SetTextColor(unpack(enabled and C.text or C.dim))
        else
            trackBg:SetColorTexture(unpack(C.offTrack))
            trackBorder:SetColor(hovered and C.accentSoft or C.offEdge)
            thumb:SetColorTexture(unpack(C.thumbOff))
            thumb:SetPoint("LEFT", track, "LEFT", 3, 0)
            label:SetTextColor(unpack(enabled and C.muted or C.dim))
        end
    end
    function btn:SetChecked(value) checked = not not value; Paint() end
    function btn:GetChecked() return checked end
    function btn:SetEnabled(value)
        enabled = value ~= false
        if btn.Enable and btn.Disable then
            if enabled then btn:Enable() else btn:Disable() end
        end
        Paint()
    end
    btn._supportsTip = true
    btn:SetScript("OnEnter", function(self)
        hovered = true; Paint()
        if self._enterTip then self._enterTip(self) end
    end)
    btn:SetScript("OnLeave", function(self)
        hovered = false; Paint()
        if self._leaveTip then self._leaveTip(self) end
    end)
    btn:SetScript("OnClick", function(self)
        if not enabled then return end
        checked = not checked
        Paint()
        if onClick then onClick(self) end
    end)
    UI.OnTheme(Paint)
    Paint()
    return btn
end

function UI.EditBox(parent, x, y, width, height, maxLetters, numeric)
    local edit = CreateFrame("EditBox", nil, parent)
    edit:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    edit:SetSize(width, height or 22)
    edit:SetAutoFocus(false)
    if maxLetters then edit:SetMaxLetters(maxLetters) end
    if numeric then edit:SetNumeric(true) end
    M.Method(edit, "SetFont", FONT_PATH, 11, "")
    M.Method(edit, "SetTextColor", unpack(C.text))
    M.Method(edit, "SetTextInsets", 6, 6, 0, 0)
    local bg = UI.Fill(edit, "BACKGROUND", C.well)
    bg:SetAllPoints()
    local border = UI.Border(edit, C.border, 1, "BORDER", 0)
    local focused = false
    local function Paint()
        border:SetColor(focused and C.accentBright or C.border)
    end
    edit._setFocusVisual = function(state) focused = not not state; Paint() end
    edit:SetScript("OnEditFocusGained", function() focused = true; Paint() end)
    UI.OnTheme(Paint)
    return edit
end

UI.RefreshPalette()

local function SetupTimerBinding()
    if not C_DurationUtil or not C_StringUtil then return end
    local binding = M.Safe(C_DurationUtil.CreateDurationTextBinding)
    local formatter = M.Safe(C_StringUtil.CreateNumericRuleFormatter)
    if M.Secret(binding) or M.Secret(formatter) then return end
    if M.Method(formatter, "SetBreakpoints", {{threshold = 0, min = 0, format = "%.1f"}})
        and M.Method(binding, "SetFontString", frame.time)
        and M.Method(binding, "SetFormatter", formatter) then
        frame.binding = binding
        M.Method(binding, "SetUpdateInterval", .05)
        M.Method(binding, "SetExpiredText", "0.0")
        M.Method(binding, "SetZeroDurationText", "—")
    end
end

local function Put(region, anchor, parent, relative, x, y)
    region:ClearAllPoints()
    region:SetPoint(anchor, parent, relative, x or 0, y or 0)
end

function M.SetPosition(x, y)
    local db = M.db
    if not frame or not db then return end
    db.x = M.NormalizeNumber("x", x) or db.x
    db.y = M.NormalizeNumber("y", y) or db.y
    Put(frame, "CENTER", UIParent, "CENTER", db.x, db.y)
    if M.RefreshOptions then M.RefreshOptions() end
end

local function StopDrag()
    frame:StopMovingOrSizing()
    if not moving then return end
    moving = false
    local x, y = frame:GetCenter()
    local ox, oy = UIParent:GetCenter()
    if M.Number(x) and M.Number(y) and M.Number(ox) and M.Number(oy) then
        M.SetPosition(x - ox, y - oy)
    end
end

local function EndPreview()
    if not preview then return end
    preview = false
    M.DrawCastBuffs()
    StopDrag()
    frame:EnableMouse(false)
    if not cast then frame:Hide() end
    if M.RefreshOptions then M.RefreshOptions() end
end

-- Track buffs between casts. The column inherits the cast frame's fade and visibility.
local buffInstances, buffSlots = {}, {}
local buffsNeedSync = true
local fingersID = 400669
local overlays, probe = {}, {}
-- Unmodified channel lengths in seconds, from the Forever spell store.
local missilesRanks = {[5143]=3,[5144]=4,[5145]=5,[8416]=5,[8417]=5,[10211]=5,[10212]=5,[25345]=5}
local paidMissiles = {}
local missilesRank, barrageByCost
local spentBarrage
local barrageEffect = {id=400589, count=0}
local blastRanks = {[400574]=true, [1239696]=true, [1239697]=true, [1239699]=true, [1239700]=true}
local blastWindow, lastBlastCast, powerWindow, sentMageEffect

local function RecordBlast(castID)
    if M.Secret(castID) then castID = nil end
    if castID and castID == lastBlastCast then return end
    lastBlastCast = castID
    local now = GetTime()
    if not blastWindow or now >= blastWindow.expires then
        blastWindow = {id=400573, count=0, expires=now+18}
    end
    blastWindow.count = math.min(4, blastWindow.count + 1)
    M.DrawCastBuffs()
end

local function ClearcastingSignal()
    return not not (procUp or overlays[12536] or overlays[16246] or overlays[16870] or overlays[457342] or overlays[467735])
end

local function SampleBarrage(rank)
    local _, class = M.Read(UnitClass, "player")
    if M.Secret(class) or class ~= "MAGE" then return false end
    rank = rank or missilesRank
    if not rank then return false end
    local price = M.ManaPrice(rank)
    if price and price > 0 then
        paidMissiles[rank] = true
        if spentBarrage and spentBarrage.rank == rank then spentBarrage.paid = true end
    end
    -- Frostbolt remains paid under Missile Barrage. A general free-cast
    -- effect or inaccessible price cannot establish this distinction.
    local frostPrice
    if price == 0 and (paidMissiles[rank] or spellCapacity[rank]) then frostPrice = M.ManaPrice(116) end
    probe.missilesRank, probe.missilesPrice, probe.frostPrice = rank, price, frostPrice
    if frostPrice and frostPrice > 0 then
        if spentBarrage and spentBarrage.rank == rank and spentBarrage.paid then spentBarrage = nil end
        probe.barrageCostTime = GetTime()
        return not spentBarrage
    end
    return false
end
local function ValidArt(value)
    return not M.Secret(value) and ((type(value) == "number" and value > 0)
        or (type(value) == "string" and value ~= ""))
end
local function PublicTable(v) return not M.Secret(v) and type(v) == "table" end

local PROC_GAP = 4
local PROC_GAP_Y = 3
local NATIVE_BASE = 28

local function BuffIconSize()
    return M.Clamp(M.db and M.db.buffSize or M.defaults.buffSize, 16, 64)
end

local INACTIVE_RIM = {0.20, 0.22, 0.26, 0.72}
local INACTIVE_TOP = {0.30, 0.33, 0.38, 0.72}
local INACTIVE_FOOT = {0.22, 0.24, 0.28, 0.35}

local function StyleProcSocket(slot)
    local well = UI.Fill(slot, "BACKGROUND", C.well, 0)
    well:SetPoint("TOPLEFT", slot, "TOPLEFT", 1, -1)
    well:SetPoint("BOTTOMRIGHT", slot, "BOTTOMRIGHT", -1, 1)
    UI.Border(slot, C.black, 1, "BORDER", 0, 0)
    local rim = UI.Border(slot, C.accentSoft, 1, "BORDER", 1, 1)
    rim.top:SetColorTexture(unpack(C.accentBright))
    local sheen = Texture(slot, "OVERLAY", 1, 1, 1, 0.11, 0)
    sheen:SetPoint("TOPLEFT", slot, "TOPLEFT", 2, -2)
    sheen:SetPoint("TOPRIGHT", slot, "TOPRIGHT", -2, -2)
    sheen:SetHeight(7)
    local foot = UI.Fill(slot, "BACKGROUND", C.accentDim, 1)
    foot:SetPoint("TOP", slot, "BOTTOM", 0, 0)
    foot:SetSize(12, 3)
    slot.rim = rim
    slot.sheen = sheen
    slot.foot = foot
    slot.active = true
    UI.OnTheme(function()
        if slot.active ~= false then
            rim:SetColor(C.accentSoft)
            rim.top:SetColorTexture(unpack(C.accentBright))
            foot:SetColorTexture(unpack(C.accentDim))
        end
    end)
end

local function SetSlotVisualState(slot, active)
    active = not not active
    slot.active = active
    if active then
        if slot.icon then
            M.Method(slot.icon, "SetDesaturated", false)
            M.Method(slot.icon, "SetVertexColor", 1, 1, 1, 1)
        end
        if slot.rim then
            slot.rim:SetColor(C.accentSoft)
            slot.rim.top:SetColorTexture(unpack(C.accentBright))
        end
        if slot.sheen then slot.sheen:SetAlpha(0.11) end
        if slot.foot then
            slot.foot:SetColorTexture(unpack(C.accentDim))
            slot.foot:SetAlpha(1)
        end
    else
        if slot.icon then
            M.Method(slot.icon, "SetDesaturated", true)
            M.Method(slot.icon, "SetVertexColor", 0.55, 0.55, 0.60, 0.78)
        end
        if slot.rim then
            slot.rim:SetColor(INACTIVE_RIM)
            slot.rim.top:SetColorTexture(unpack(INACTIVE_TOP))
        end
        if slot.sheen then slot.sheen:SetAlpha(0.03) end
        if slot.foot then
            slot.foot:SetColorTexture(unpack(INACTIVE_FOOT))
            slot.foot:SetAlpha(0.45)
        end
        if slot.stacks then slot.stacks:SetText("") end
        if slot.stackBg then slot.stackBg:Hide() end
    end
end

local function ApplyProcSocketMetrics(slot, size)
    if slot.appliedSize == size then return end
    slot.appliedSize = size
    slot:SetSize(size, size)
    if slot.sheen then slot.sheen:SetHeight(math.max(4, math.floor(size * 0.25 + 0.5))) end
    if slot.foot then slot.foot:SetSize(math.max(8, math.floor(size * 0.42 + 0.5)), 3) end
    local fontSize = math.max(9, math.floor(size * 0.43 + 0.5))
    if slot.stacks then M.Method(slot.stacks, "SetFont", FONT_PATH, fontSize, "OUTLINE") end
    if slot.stackBg then
        slot.stackBg:SetSize(math.max(12, math.floor(fontSize * 1.25 + 0.5)), math.max(11, fontSize + 2))
    end
end

local function ShouldShowProcIcons()
    if not M.db or not M.db.enabled or not M.db.showProcIcons then return false end
    if M.db.hideProcsOnCentered then
        local current = cast or (finishing and finishing.cast)
        if current then
            local layout = current.layout or (current.utility and "centered" or "normal")
            if layout == "centered" or layout == "crafting" then return false end
        end
    end
    return true
end

local function PositionProcRow(used, size)
    local column = frame and frame.castBuffColumn
    if not column then return end
    used = used ~= nil and used or (frame.procUsed or 0)
    size = size or BuffIconSize()
    frame.procUsed, frame.procSize = used, size
    local allow = ShouldShowProcIcons()
    local rowW = used > 0 and (used * (size + PROC_GAP) - PROC_GAP) or 0
    column:SetSize(math.max(1, rowW), size)
    Put(column, "BOTTOM", frame, "TOP", 0, PROC_GAP_Y)
    column:SetShown(allow and used > 0)
    local host = frame.nativeBuffHost
    if host then
        if host.size ~= size then
            host.size = size
            local scale = size / NATIVE_BASE
            for _, entry in pairs(host.byID) do
                M.Method(entry.container, "SetScale", scale)
            end
        end
        host.used = used
        host:SetShown(allow and not preview and used > 0)
    end
end

local function BuildSingleNativeSlot(parent, id)
    local container = CreateFrame("AuraContainer", nil, parent, "CustomAuraContainerTemplate")
    M.Method(container, "SetSize", 1, 1)
    container:SetPoint("BOTTOM", parent, "BOTTOM", 0, 0)
    container:SetEditModePreviewEnabled(false)
    if AnchorUtil and AnchorUtil.FlowLayoutAxis and AnchorUtil.FlowLayoutAxis.Horizontal ~= nil then
        M.Method(container, "SetFlowLayoutAxis", AnchorUtil.FlowLayoutAxis.Horizontal)
    end
    M.Method(container, "SetFlowLayoutAnchorPoint", "BOTTOMLEFT")
    if AnchorUtil and AnchorUtil.FlowDirection and AnchorUtil.FlowDirection.Right ~= nil and AnchorUtil.FlowDirection.Up ~= nil then
        M.Method(container, "SetFlowLayoutGrowthDirection", AnchorUtil.FlowDirection.Right, AnchorUtil.FlowDirection.Up)
    end
    M.Method(container, "SetFlowLayoutSpacing", PROC_GAP, 2)
    M.Method(container, "SetFlowLayoutMaximumLineSize", 128)
    M.Method(container, "SetConstrainedFlowLayoutLineSize", 128)
    local key, ids = "Proc" .. id, {[id]=true}
    for alias, canonical in pairs(M.castBuffAliases) do
        if canonical == id then ids[alias] = true end
    end
    local texture = M.Safe(C_Spell and C_Spell.GetSpellTexture, id)
    if id == fingersID then texture = "Interface\\Icons\\Ability_Mage_WintersGrasp" end
    if not ValidArt(texture) then texture = 134400 end
    container:AddAuraGroup(key, "HELPFUL", {
        candidateFilters = {includeSpellIDs=ids}, maxFrameCount=1,
        layout = {layoutIndex=1, forceNewLine=false, elementWidth=NATIVE_BASE, elementHeight=NATIVE_BASE, groupLineSpacing=2},
        initializeFrame = function(slot)
            StyleProcSocket(slot)
            ApplyProcSocketMetrics(slot, NATIVE_BASE)
            local art = Texture(slot, "ARTWORK")
            art:SetPoint("TOPLEFT", slot, "TOPLEFT", 2, -2)
            art:SetPoint("BOTTOMRIGHT", slot, "BOTTOMRIGHT", -2, 2)
            art:SetTexture(texture)
            art:SetTexCoord(.08, .92, .08, .92)
            local count = Text(slot, math.max(9, math.floor(NATIVE_BASE * 0.43 + 0.5)), "RIGHT")
            count:SetPoint("BOTTOMRIGHT", slot, "BOTTOMRIGHT", -2, 2)
            slot:SetApplicationCount(count)
        end,
    })
    if not container:HasAuraGroup(key) then return nil end
    container:SetUnit("player")
    return container, key
end

-- Create one isolated 1-slot AuraContainer wrapper per tracked HELPFUL buff
-- outside combat so each fixed alphabetical greyed-out slot lights up in place
-- when Blizzard matches a restricted combat aura—zero overlap, zero shifting.
local function SetupNativeBuffs()
    local _, class = M.Read(UnitClass, "player")
    if M.Secret(class) or not M.castBuffs[class] or frame.nativeBuffHost or (InCombatLockdown and InCombatLockdown()) then return end
    if C_AddOns and C_AddOns.IsAddOnLoaded and not C_AddOns.IsAddOnLoaded("Blizzard_AuraContainer") then
        M.Safe(C_AddOns.LoadAddOn, "Blizzard_AuraContainer")
    end
    local host = CreateFrame("Frame", nil, frame)
    host:Hide()
    host:SetAllPoints(frame)
    host.byID = {}
    host.groups = {}
    for _, id in ipairs(M.castBuffs[class]) do
        -- Barrage has channel-spend rules. Arcane Blast is a player debuff.
        if id ~= 400589 and id ~= 400573 then
            local wrap = CreateFrame("Frame", nil, host)
            wrap:Hide()
            wrap:SetSize(NATIVE_BASE, NATIVE_BASE)
            local ok, container, key = pcall(BuildSingleNativeSlot, wrap, id)
            if ok and container and key then
                local entry = {wrap=wrap, container=container, key=key, enabled=true}
                host.byID[id] = entry
                host.groups[id] = entry
            end
        end
    end
    if next(host.byID) then frame.nativeBuffHost = host end
    probe.nativeBuffs = frame.nativeBuffHost and "configured" or "unavailable"
end

local cachedRoster, rosterClass, rosterDirty, rosterIncomplete, rosterRetryAt, rosterDiag = {}, nil, true, false, 0, nil

local function InvalidateSpecRoster()
    rosterDirty = true
    rosterRetryAt = 0
end

local function GetSpecRoster()
    local _, class = M.Read(UnitClass, "player")
    if M.Secret(class) or type(class) ~= "string" then return {} end
    local now = GetTime()
    if rosterDirty or rosterClass ~= class or (rosterIncomplete and now >= rosterRetryAt) then
        rosterClass = class
        rosterDirty = false
        if M.SpecCastBuffs then
            local list, incomplete, diag = M.SpecCastBuffs(class)
            cachedRoster = list or {}
            rosterIncomplete = not not incomplete
            rosterRetryAt = rosterIncomplete and (now + 0.5) or 0
            rosterDiag = diag
        else
            cachedRoster, rosterIncomplete, rosterRetryAt, rosterDiag = {}, false, 0, nil
        end
    end
    return cachedRoster
end

function M.DrawCastBuffs()
    local column = frame.castBuffColumn
    local host = frame.nativeBuffHost
    if not ShouldShowProcIcons() then
        frame.procUsed = 0
        column:Hide()
        if host then host:Hide() end
        return
    end
    local size = BuffIconSize()
    local effects = {}
    for _, buff in pairs(buffInstances) do
        local old = effects[buff.id]
        if not old or buff.count > old.count then effects[buff.id] = buff end
    end
    for _, buff in pairs(overlays) do
        if not effects[buff.id] and not (host and host.byID[buff.id] and not M.selfDebuffs[buff.id]) then
            effects[buff.id] = buff
        end
    end
    local now = GetTime()
    if blastWindow and now < blastWindow.expires and not effects[400573] then effects[400573] = blastWindow end
    if powerWindow and now < powerWindow.expires and not effects[12042] then effects[12042] = powerWindow end
    if cast then
        local barrage = effects[400589] or (barrageByCost and barrageEffect)
        -- The client can remove the proc between the stop event and its settling frame.
        if settle and settle.cast == cast then barrage = barrage or cast.displayedBarrage end
        if spentBarrage then barrage = nil end
        cast.displayedBarrage = barrage or nil
        effects[400589] = barrage or nil
    elseif finishing then
        effects[400589] = effects[400589] or finishing.cast.displayedBarrage
    end
    if spentBarrage then effects[400589] = nil end

    -- Build the centered alphabetical list: all spec-relevant effects plus any active procs.
    local roster = GetSpecRoster()
    local displayed, seen = {}, {}
    for _, id in ipairs(roster) do
        if not seen[id] then seen[id] = true; displayed[#displayed + 1] = id end
    end
    for id, buff in pairs(effects) do
        if buff and not seen[id] then seen[id] = true; displayed[#displayed + 1] = id end
    end
    if #displayed == 0 and preview then
        local _, class = M.Read(UnitClass, "player")
        local examples = not M.Secret(class) and M.castBuffs[class] or M.castBuffs.MAGE
        for i = 1, math.min(3, #examples) do
            local id = examples[i]
            if not seen[id] then seen[id] = true; displayed[#displayed + 1] = id end
        end
    end
    M.SortCastBuffs(displayed)

    local hasAnyEffect = next(effects) ~= nil
    local used = 0
    local slotByID = {}
    local function DrawSlot(id, buff, previewLit)
        used = used + 1
        local slot = buffSlots[used]
        if not slot then
            slot = CreateFrame("Frame", nil, column)
            if used == 1 then slot:SetPoint("BOTTOMLEFT", column, "BOTTOMLEFT", 0, 0)
            else slot:SetPoint("LEFT", buffSlots[used - 1], "RIGHT", PROC_GAP, 0) end
            StyleProcSocket(slot)
            slot.icon = Texture(slot, "ARTWORK")
            slot.icon:SetPoint("TOPLEFT", slot, "TOPLEFT", 2, -2)
            slot.icon:SetPoint("BOTTOMRIGHT", slot, "BOTTOMRIGHT", -2, 2)
            slot.icon:SetTexCoord(.08, .92, .08, .92)
            slot.stackBg = Texture(slot, "OVERLAY", 0.015, 0.018, 0.025, 0.88, 1)
            slot.stackBg:SetPoint("BOTTOMRIGHT", slot, "BOTTOMRIGHT", -2, 2)
            slot.stackBg:SetSize(15, 14)
            slot.stackBg:Hide()
            slot.stacks = Text(slot, 12, "RIGHT")
            slot.stacks:SetPoint("BOTTOMRIGHT", slot, "BOTTOMRIGHT", -2, 2)
            slot.stacks:SetTextColor(0.98, 0.99, 1.00)
            buffSlots[used] = slot
        end
        ApplyProcSocketMetrics(slot, size)
        local texture = buff and buff.icon or nil
        if not ValidArt(texture) or (id == fingersID and texture == 134400) then
            texture = M.Safe(C_Spell and C_Spell.GetSpellTexture, id)
        end
        if not ValidArt(texture) or (id == fingersID and texture == 134400) then
            texture = id == fingersID and "Interface\\Icons\\Ability_Mage_WintersGrasp" or 134400
        end
        slot.buffID = id
        slot.icon:SetTexture(texture)
        local active = (buff ~= nil) or (previewLit == true)
        SetSlotVisualState(slot, active)
        if buff then
            local count = buff.count
            if id == 400573 and count == 0 and blastWindow and now < blastWindow.expires then count = blastWindow.count end
            local showCount = count and (count > 1 or (id == 400573 and count == 1))
            slot.stacks:SetText(showCount and count or "")
            slot.stackBg:SetShown(not not showCount)
            if buff.countInstance then
                local label = M.Safe(C_UnitAuras and C_UnitAuras.GetAuraApplicationDisplayCount, "player", buff.countInstance, id == 400573 and 1 or 2)
                if M.Present(label) then
                    M.Method(slot.stacks, "SetText", label)
                    if M.Secret(label) then slot.stackBg:Hide() end
                end
            end
        end
        slot:Show()
        slotByID[id] = slot
    end

    for i, id in ipairs(displayed) do
        local previewLit = preview and not hasAnyEffect and i == 1
        DrawSlot(id, effects[id], previewLit)
    end
    for i = used + 1, #buffSlots do
        buffSlots[i].active = false
        buffSlots[i]:Hide()
    end
    PositionProcRow(used, size)
    if host then
        for id, entry in pairs(host.byID) do
            local slot = slotByID[id]
            local showNative = (not preview) and slot ~= nil
            local enabled = showNative and not effects[id]
            if showNative then
                if entry.attachedSlot ~= slot then
                    entry.wrap:ClearAllPoints()
                    entry.wrap:SetAllPoints(slot)
                    entry.attachedSlot = slot
                end
                local lvl = slot:GetFrameLevel()
                if M.Number(lvl) then M.Method(entry.wrap, "SetFrameLevel", lvl + 2) end
                entry.wrap:Show()
            else
                entry.wrap:Hide()
            end
            if entry.enabled ~= enabled and M.Method(entry.container, "SetAuraGroupEnabled", entry.key, enabled) then
                entry.enabled = enabled
            end
        end
    end
end

-- The overlay event identifies an activation effect. Action-button glow
-- events instead identify the spell to press.
local function ActivationOverlay(event, spell)
    if M.Secret(spell) then return end
    if event == "SPELL_ACTIVATION_OVERLAY_HIDE" then
        if spentBarrage and (spell == nil or spell == 400589) then spentBarrage.overlayEnded = true end
        if spell == nil then
            if not next(overlays) then return end
            overlays = {}
        elseif M.Number(spell) and overlays[spell] then overlays[spell] = nil
        else return end
    else
        if not M.Number(spell) then return end
        probe.overlaySpell, probe.overlayTime = spell, GetTime()
        local id = spell == 400647 and fingersID or M.CastBuffSpellID(spell)
        if id == fingersID then probe.fingersOverlay = probe.overlayTime end
        if id == 400589 then probe.barrageOverlay = probe.overlayTime end
        if not id or overlays[spell] then return end
        if id == 400589 and spentBarrage and spentBarrage.overlayEnded then spentBarrage = nil end
        overlays[spell] = {id=id, count=0}
    end
    M.DrawCastBuffs()
end

function M.ReportProcs()
    local function Age(at)
        return at and ("%ds ago"):format(math.max(0, GetTime() - at)) or "none this session"
    end
    print(("Power Cast Bar %s | last cast scan %s, aura list %s; last activation %s (%s). Last combat scan %s: %s helpful instances, %s with unreadable identity."):format(
        M.version, Age(probe.scanTime), probe.list or "unknown", probe.overlaySpell or "none", Age(probe.overlayTime),
        Age(probe.combatTime), probe.instances or "unknown", probe.unidentified or "unknown"))
    local roster = GetSpecRoster()
    local names = {}
    for _, id in ipairs(roster) do names[#names + 1] = M.CastBuffLabel(id) end
    local nativeInfo = (probe.nativeBuffs or "pending")
    if rosterDiag then nativeInfo = nativeInfo .. " (" .. rosterDiag .. ")" end
    if #names > 0 then
        nativeInfo = nativeInfo .. (" | spec roster (%d): %s"):format(#names, table.concat(names, ", "))
    end
    print(("Fingers of Frost | last charge lookup %s; aura %s; activation %s; icon visible on a real cast %s (alpha %s)."):format(
        probe.charge or "not sampled", Age(probe.fingersTime), Age(probe.fingersOverlay), Age(probe.visibleTime),
        probe.alpha and ("%.2f"):format(probe.alpha) or "unknown") .. " Native class aura groups: " .. nativeInfo .. ".")
    print(("Missile Barrage | aura %s; activation %s; Missiles-only discount %s; half-length channel %s; icon %s; Clearcasting scanner on Missiles %s; last rank %s, mana %s, Frostbolt comparison %s."):format(
        Age(probe.barrageAura), Age(probe.barrageOverlay), Age(probe.barrageCostTime), Age(probe.barrageChannel), Age(probe.barrageVisible),
        Age(probe.missilesScanner), probe.missilesRank or "unknown", probe.missilesPrice or "unknown", probe.frostPrice or "unavailable/not needed"))
end

local classNames, namesForClass
local function ClassBuffByName(name)
    if M.Secret(name) or type(name) ~= "string" or name == "" then return end
    local _, class = M.Read(UnitClass, "player")
    if M.Secret(class) or not M.castBuffs[class] then return end
    if namesForClass ~= class then
        classNames, namesForClass = {}, class
        for _, id in ipairs(M.castBuffs[class]) do
            local label = M.Safe(C_Spell and C_Spell.GetSpellName, id)
            if not M.Secret(label) and type(label) == "string" then classNames[label] = id end
        end
    end
    return classNames[name]
end

local function StoreBuff(aura, knownID, previous, helpful, added)
    if not PublicTable(aura) then return end
    local harmful = helpful == false or (not M.Secret(aura.isHarmful) and aura.isHarmful)
    local instance = M.Number(aura.auraInstanceID) and aura.auraInstanceID
    local old = buffInstances[instance] or (previous and previous[instance])
    local id = knownID or M.CastBuffID(aura)
    if not id and not M.Number(aura.spellId) then
        id = old and old.id
        if not id and (harmful or helpful or (not M.Secret(aura.isHelpful) and aura.isHelpful)) then
            id = ClassBuffByName(aura.name)
        end
    end
    if not id or (harmful and not M.selfDebuffs[id]) then return end
    if id == fingersID then probe.fingersTime = GetTime() end
    if id == 400589 then
        probe.barrageAura = GetTime()
        if spentBarrage and instance then
            if spentBarrage.auraAbsent or (spentBarrage.instance and spentBarrage.instance ~= instance) or
                (added and not spentBarrage.instance) then
                spentBarrage = nil
            else spentBarrage.instance = instance end
        end
    end
    instance = instance or -id
    local count = M.Number(aura.applications) and aura.applications or 0
    local countInstance = M.Secret(aura.applications) and instance > 0 and instance or nil
    local icon = not M.Secret(aura.icon) and aura.icon or nil
    local expires = M.Number(aura.expirationTime) and aura.expirationTime or nil
    old = old or buffInstances[instance] or (previous and previous[instance])
    if old and old.id == id then
        if M.Secret(aura.icon) then icon = old.icon end
        if not expires then expires = old.expires end
    end
    if old and old.id == id and old.count == count and old.countInstance == countInstance and old.icon == icon and old.expires == expires then
        buffInstances[instance] = old
        return
    end
    buffInstances[instance] = {id=id, count=count, countInstance=countInstance, icon=icon, expires=expires}
    return true
end

local spareInstances, foundIDs, buffNames = {}, {}, {}
local indexedInstances, liveInstances = {}, {}
local liveDebuffs = {}
local function BySpellID(api, id)
    local aura = M.Safe(api.GetPlayerAuraBySpellID, id)
    if PublicTable(aura) then return aura, "player match" end
    local restricted = M.Secret(aura)
    aura = M.Safe(api.GetUnitAuraBySpellID, "player", id)
    if PublicTable(aura) then return aura, "unit match" end
    return nil, (restricted or M.Secret(aura)) and "restricted" or "no readable match"
end

local function ReadClassBuff(api, id)
    -- The displayed spell supplies the art; the live charges use a separate ID.
    local aura
    if id == fingersID then aura, probe.charge = BySpellID(api, 400670) end
    aura = aura or BySpellID(api, id)
    if aura then return aura end
    if not api.GetAuraDataBySpellName then return end
    local name = buffNames[id]
    if not name then
        name = M.Safe(C_Spell and C_Spell.GetSpellName, id)
        if M.Secret(name) or type(name) ~= "string" or name == "" then return end
        buffNames[id] = name
    end
    aura = M.Safe(api.GetAuraDataBySpellName, "player", name, "HELPFUL")
    if PublicTable(aura) and (not M.Number(aura.spellId) or M.CastBuffID(aura) == id) then return aura end
    if M.selfDebuffs[id] then
        aura = M.Safe(api.GetAuraDataBySpellName, "player", name, "HARMFUL")
        if PublicTable(aura) and (not M.Number(aura.spellId) or M.CastBuffID(aura) == id) then return aura end
    end
end

local function ScanBuffs(update, periodic)
    buffsNeedSync = false
    local previous = buffInstances
    buffInstances, spareInstances = spareInstances, previous
    for instance in pairs(buffInstances) do buffInstances[instance] = nil end
    local api = C_UnitAuras or {}
    local combat = InCombatLockdown and InCombatLockdown()
    for instance in pairs(indexedInstances) do indexedInstances[instance] = nil end
    for instance in pairs(liveInstances) do liveInstances[instance] = nil end
    local keyed = not api.GetAuraDataByIndex
    if not keyed then
        for index = 1, 255 do
            local ok, aura = pcall(api.GetAuraDataByIndex, "player", index, "HELPFUL")
            if not ok or M.Secret(aura) then keyed = true; break end
            if aura == nil then break end
            if not PublicTable(aura) or not M.Number(aura.spellId) then keyed = true end
            StoreBuff(aura, nil, previous, true)
            if PublicTable(aura) and M.Number(aura.auraInstanceID) and M.Number(aura.spellId) then
                indexedInstances[aura.auraInstanceID] = true
            end
        end
    end
    local _, class = M.Read(UnitClass, "player")
    local mage = not M.Secret(class) and class == "MAGE"
    for instance in pairs(liveDebuffs) do liveDebuffs[instance] = nil end
    local completeDebuffs = false
    if mage then
        if api.GetAuraDataByIndex then
            for index = 1, 255 do
                local aura = M.Safe(api.GetAuraDataByIndex, "player", index, "HARMFUL")
                if not PublicTable(aura) then break end
                StoreBuff(aura, nil, previous, false)
            end
        end
        if combat then
            local ids = M.Safe(api.GetUnitAuraInstanceIDs, "player", "HARMFUL")
            if PublicTable(ids) then
                completeDebuffs = true
                for _, instance in ipairs(ids) do
                    if M.Number(instance) then
                        liveDebuffs[instance] = true
                        if not buffInstances[instance] then
                            StoreBuff(M.Safe(api.GetAuraDataByAuraInstanceID, "player", instance), nil, previous, false)
                        end
                    else completeDebuffs = false end
                end
            end
        end
    end
    -- An instance can stay public through combat even when its spell fields disappear.
    local completeInstances = false
    if combat then
        local total, unknown = 0, 0
        local ids = M.Safe(api.GetUnitAuraInstanceIDs, "player", "HELPFUL")
        if PublicTable(ids) then
            completeInstances = true
            for _, instance in ipairs(ids) do
                if M.Number(instance) then
                    total = total + 1
                    liveInstances[instance] = true
                    if not indexedInstances[instance] and not buffInstances[instance] then
                        local aura = M.Safe(api.GetAuraDataByAuraInstanceID, "player", instance)
                        StoreBuff(aura, nil, previous, true)
                        if not buffInstances[instance] and not previous[instance] and
                            (not PublicTable(aura) or not M.Number(aura.spellId)) then unknown = unknown + 1 end
                    end
                else completeInstances = false end
            end
        end
        if cast then
            probe.combatTime = GetTime()
            probe.instances = completeInstances and total or nil
            probe.unidentified = completeInstances and unknown or nil
        end
    end
    if keyed and api.GetPlayerAuraBySpellID then
        -- Event snapshots can recover external buffs. Limit periodic lookups
        -- to effects already observed and the class-specific checks below.
        if periodic then
            for _, buff in pairs(previous) do
                StoreBuff(M.Safe(api.GetPlayerAuraBySpellID, buff.id), buff.id, previous)
            end
        else
            for _, id in ipairs(M.castBuffOrder) do
                StoreBuff(M.Safe(api.GetPlayerAuraBySpellID, id), id, previous)
            end
        end
        for alias, id in pairs(M.castBuffAliases) do
            StoreBuff(M.Safe(api.GetPlayerAuraBySpellID, alias), id, previous)
        end
    end
    if periodic then
        probe.scanTime = GetTime()
        probe.list = keyed and "incomplete" or "readable"
    end
    if keyed or cast or combat then
        local checkClass = keyed or combat
        for id in pairs(foundIDs) do foundIDs[id] = nil end
        for _, buff in pairs(buffInstances) do foundIDs[buff.id] = true end
        local tracked = not M.Secret(class) and M.castBuffs[class]
        if tracked then
            for _, id in ipairs(tracked) do
                if not foundIDs[id] and (id == fingersID or checkClass) then
                    local aura = ReadClassBuff(api, id)
                    if aura then StoreBuff(aura, id, previous); foundIDs[id] = true end
                end
            end
        end
    end
    if spentBarrage and cast and not keyed and not foundIDs[400589] and
        (not combat or (completeInstances and spentBarrage.instance and not liveInstances[spentBarrage.instance])) then
        spentBarrage.auraAbsent = true
    end
    -- An incomplete poll cannot disprove a readable addition from UNIT_AURA.
    -- Its removal event, a complete snapshot, or a known expiry can clear it.
    if combat or (periodic and keyed) then
        local now = GetTime()
        for instance, buff in pairs(previous) do
            local mayStillBeActive = buff.expires and buff.expires > now
            if periodic and keyed and (not buff.expires or buff.expires == 0) then mayStillBeActive = true end
            local complete = completeInstances and (not M.selfDebuffs[buff.id] or completeDebuffs)
            local keep = liveInstances[instance] or liveDebuffs[instance] or ((not complete or instance < 0) and mayStillBeActive)
            if keep and not buffInstances[instance] and not foundIDs[buff.id] then
                buffInstances[instance] = buff
            end
        end
    end
    -- Some clients deliver readable changes before the snapshot catches up.
    if PublicTable(update) then
        if PublicTable(update.updatedAuraInstanceIDs) then
            for _, instance in ipairs(update.updatedAuraInstanceIDs) do
                if M.Number(instance) then
                    local aura = M.Safe(api.GetAuraDataByAuraInstanceID, "player", instance)
                    local helpful = liveInstances[instance]
                    if liveDebuffs[instance] then helpful = false end
                    StoreBuff(aura, nil, previous, helpful)
                end
            end
        end
        if PublicTable(update.removedAuraInstanceIDs) then
            for _, id in ipairs(update.removedAuraInstanceIDs) do
                if M.Number(id) then
                    local old = previous[id] or buffInstances[id]
                    if old and old.id == 400573 then blastWindow = nil end
                    if old and old.id == 12042 then powerWindow = nil end
                    buffInstances[id] = nil
                end
            end
        end
        if PublicTable(update.addedAuras) then
            for _, aura in ipairs(update.addedAuras) do StoreBuff(aura, nil, nil, nil, true) end
        end
    end
    if periodic then
        local active = SampleBarrage(missilesRanks[cast.spell] and cast.spell or nil)
        local changed = active ~= barrageByCost
        barrageByCost = active
        for instance, buff in pairs(buffInstances) do
            if previous[instance] ~= buff then changed = true; break end
        end
        if not changed then
            for instance in pairs(previous) do
                if not buffInstances[instance] then changed = true; break end
            end
        end
        if not changed then return end
    end
    M.DrawCastBuffs()
end

local noChanges = {}
local function UpdateBuffs(update)
    if not PublicTable(update) or M.Secret(update.isFullUpdate) or update.isFullUpdate then ScanBuffs(); return end
    local added, updated, removed = update.addedAuras, update.updatedAuraInstanceIDs, update.removedAuraInstanceIDs
    if M.Secret(added) or M.Secret(updated) or M.Secret(removed) then ScanBuffs(update); return end
    if not added and not updated and not removed then ScanBuffs(); return end
    if updated or removed then
        for instance in pairs(buffInstances) do if instance < 0 then ScanBuffs(update); return end end
    end
    local dirty = false
    for _, instance in ipairs(removed or noChanges) do
        if not M.Number(instance) then ScanBuffs(update); return end
        if buffInstances[instance] then
            if buffInstances[instance].id == 400573 then blastWindow = nil end
            if buffInstances[instance].id == 12042 then powerWindow = nil end
            buffInstances[instance] = nil
            dirty = true
        end
    end
    for _, aura in ipairs(added or noChanges) do
        if not PublicTable(aura) or M.Secret(aura.spellId) then ScanBuffs(update); return end
        dirty = StoreBuff(aura, nil, nil, nil, true) or dirty
    end
    for _, instance in ipairs(updated or noChanges) do
        if not M.Number(instance) then ScanBuffs(update); return end
        local old = buffInstances[instance]
        local aura = M.Safe(C_UnitAuras and C_UnitAuras.GetAuraDataByAuraInstanceID, "player", instance)
        if not PublicTable(aura) or not M.Number(aura.auraInstanceID) or (not old and M.Secret(aura.spellId)) then
            ScanBuffs(update)
            return
        end
        dirty = StoreBuff(aura, old and old.id) or (old and old.countInstance) or dirty
    end
    if dirty then M.DrawCastBuffs() end
end

-- The live bar and color preview share the same block-by-block sweep.
function M.NewScanner(parent)
    local scanner = CreateFrame("Frame", nil, parent)
    scanner:Hide()
    local lamps, phase, elapsed = {}, 0, 0
    local seen, generation = {}, 0
    local trail, glow, lastCount, lastGrid, lastWidth, lastStep
    local lastTrailPercent, lastGlowPercent
    function scanner:RefreshColors()
        for distance = 0, trail or -1 do
            local lamp = lamps[distance + 1]
            local color = distance == 0 and "scannerHead" or (distance <= glow and "scannerGlow" or "scannerTail")
            lamp:SetColorTexture(M.HexRGB(M.db[color]))
            local alpha = 1
            if distance > glow then
                alpha = 1 - .55 * (distance - glow - 1) / math.max(1, trail - glow - 1)
            end
            lamp:SetAlpha(alpha)
        end
    end
    local function Draw()
        local width = scanner:GetWidth()
        local count = scanner.blockCount or 16
        local steps = math.max(1, count - 1)
        local period = 2 * steps
        local step = math.floor(phase * steps + .5) % period
        local length, balance = M.db.scannerTrailPercent, M.db.scannerGlowPercent
        if count ~= lastCount or length ~= lastTrailPercent or balance ~= lastGlowPercent then
            lastTrailPercent, lastGlowPercent = length, balance
            trail = length == 0 and 0 or math.min(count - 1, math.max(2, math.floor(count * length / 100 + .5)))
            glow = math.floor(trail * balance / 100 + .5)
            for i = #lamps + 1, trail + 1 do lamps[i] = scanner:CreateTexture(nil, "ARTWORK") end
            for i = trail + 2, #lamps do lamps[i]:Hide() end
            scanner:RefreshColors()
        elseif scanner.blockCount == lastGrid and width == lastWidth and step == lastStep then
            return
        end
        lastCount, lastGrid, lastWidth, lastStep = count, scanner.blockCount, width, step
        local cell = width / count
        generation = generation + 1
        for distance = 0, trail do
            local lamp = lamps[distance + 1]
            local index = count == 1 and 0 or steps - math.abs((step - distance) % period - steps)
            -- On a turnaround the newest visit owns the cell, including the head.
            if seen[index] == generation then
                lamp:Hide()
            else
                seen[index] = generation
                if lamp.cell ~= cell or lamp.index ~= index or lamp.blocks ~= scanner.blockCount then
                    lamp.cell, lamp.index, lamp.blocks = cell, index, scanner.blockCount
                    lamp:ClearAllPoints()
                    lamp:SetPoint("TOPLEFT", scanner, "TOPLEFT", index * cell, 0)
                    lamp:SetPoint("BOTTOMLEFT", scanner, "BOTTOMLEFT", index * cell, 0)
                    lamp:SetWidth(math.max(.1, scanner.blockCount and cell or cell * .88))
                end
                lamp:Show()
            end
        end
    end
    scanner:SetScript("OnShow", function()
        phase, elapsed = 0, 0
        scanner:RefreshColors()
        Draw()
    end)
    scanner:SetScript("OnUpdate", function(_, dt)
        elapsed = elapsed + dt
        if elapsed < 1/30 then return end
        phase = (phase + elapsed / M.db.scannerSeconds) % 2
        elapsed = 0
        Draw()
    end)
    return scanner
end

local function ApplyBarTexture(bar, useBlizzard)
    if not bar then return end
    if useBlizzard then
        local tex = M.Safe(bar.GetStatusBarTexture, bar)
        if not tex then
            bar:SetStatusBarTexture(BACK)
            tex = M.Safe(bar.GetStatusBarTexture, bar)
        end
        local atlasOK = false
        if tex and type(tex.SetAtlas) == "function" then
            local hasAtlas = not (C_Texture and type(C_Texture.GetAtlasInfo) == "function")
                or M.Safe(C_Texture.GetAtlasInfo, BLIZZARD_BAR_ATLAS) ~= nil
            if hasAtlas then
                atlasOK = pcall(tex.SetAtlas, tex, BLIZZARD_BAR_ATLAS, false)
            end
        end
        if not atlasOK then
            bar:SetStatusBarTexture(BLIZZARD_BAR_FALLBACK)
            tex = M.Safe(bar.GetStatusBarTexture, bar)
        end
        if tex then M.Method(tex, "SetDesaturated", true) end
    else
        bar:SetStatusBarTexture(BACK)
        local tex = M.Safe(bar.GetStatusBarTexture, bar)
        if tex then M.Method(tex, "SetDesaturated", false) end
    end
end

local function UpdateBarTexture()
    if not frame or not M.db then return end
    local want = M.db.blizzardTexture == true
    if frame.blizzardTexture == want then return end
    frame.blizzardTexture = want
    ApplyBarTexture(frame.bar, want)
    ApplyBarTexture(frame.nativeBar, want)
    ApplyBarTexture(frame.craftBar, want)
end

local function PaintGlowSet(bloom, core, sparkTex, r, g, b)
    if not bloom then return end
    local hr, hg, hb = 0.62 + 0.38 * r, 0.62 + 0.38 * g, 0.62 + 0.38 * b
    if type(CreateColor) == "function" and type(bloom.SetGradient) == "function" then
        bloom:SetColorTexture(1, 1, 1, 1)
        bloom:SetGradient("HORIZONTAL", CreateColor(r, g, b, 0), CreateColor(hr, hg, hb, 0.72))
        core:SetColorTexture(1, 1, 1, 1)
        core:SetGradient("HORIZONTAL", CreateColor(hr, hg, hb, 0), CreateColor(1, 1, 1, 0.85))
    else
        bloom:SetColorTexture(hr, hg, hb, 0.45)
        core:SetColorTexture(1, 1, 1, 0.65)
    end
    M.Method(sparkTex, "SetVertexColor", 0.75 + 0.25 * r, 0.75 + 0.25 * g, 0.75 + 0.25 * b, 0.95)
end

local function PaintEndGlow(r, g, b)
    if not frame then return end
    PaintGlowSet(frame.endGlowBloom, frame.endGlowCore, frame.endGlowSpark, r, g, b)
    PaintGlowSet(frame.craftEndGlowBloom, frame.craftEndGlowCore, frame.craftEndGlowSpark, r, g, b)
end

local function HideGlowSet(bloom, core, sparkTex)
    if not bloom then return end
    bloom:Hide()
    core:Hide()
    sparkTex:Hide()
end

local function UpdateBarSpark(spark, sparkGlow, bloom, core, endSpark, overlay, fillWidth, fraction, nativeTex)
    if not spark then return end
    if M.db and M.db.blizzardGlow then
        spark:Hide()
        sparkGlow:Hide()
        if nativeTex then
            bloom:ClearAllPoints()
            bloom:SetPoint("TOPRIGHT", nativeTex, "TOPRIGHT", 0, 0)
            bloom:SetPoint("BOTTOMRIGHT", nativeTex, "BOTTOMRIGHT", 0, 0)
            core:ClearAllPoints()
            core:SetPoint("TOPRIGHT", nativeTex, "TOPRIGHT", 0, 0)
            core:SetPoint("BOTTOMRIGHT", nativeTex, "BOTTOMRIGHT", 0, 0)
            Put(endSpark, "CENTER", nativeTex, "RIGHT", 0, 0)
            bloom:Show()
            core:Show()
            endSpark:Show()
            return
        end
        if not M.Number(fraction) or fraction <= 0.006 or fraction > 1 or (fillWidth or 0) <= 4 then
            HideGlowSet(bloom, core, endSpark)
            return
        end
        local x = M.Clamp(fillWidth * fraction, 1, fillWidth)
        bloom:ClearAllPoints()
        bloom:SetPoint("TOPRIGHT", overlay, "TOPLEFT", x, 0)
        bloom:SetPoint("BOTTOMRIGHT", overlay, "BOTTOMLEFT", x, 0)
        core:ClearAllPoints()
        core:SetPoint("TOPRIGHT", overlay, "TOPLEFT", x, 0)
        core:SetPoint("BOTTOMRIGHT", overlay, "BOTTOMLEFT", x, 0)
        Put(endSpark, "CENTER", overlay, "LEFT", x, 0)
        bloom:Show()
        core:Show()
        endSpark:Show()
        return
    end
    HideGlowSet(bloom, core, endSpark)
    if not M.Number(fraction) or fraction <= 0.006 or fraction >= 0.995 or (fillWidth or 0) <= 4 then
        spark:Hide()
        sparkGlow:Hide()
        return
    end
    local x = M.Clamp(fillWidth * fraction, 1, fillWidth - 1)
    Put(spark, "CENTER", overlay, "LEFT", x, 0)
    Put(sparkGlow, "CENTER", overlay, "LEFT", x, 0)
    spark:Show()
    sparkGlow:Show()
end

local function UpdateSpark(fraction)
    if not frame or not frame.spark then return end
    local ntex = frame.nativeBar and frame.nativeBar:IsShown() and M.Safe(frame.nativeBar.GetStatusBarTexture, frame.nativeBar)
    UpdateBarSpark(frame.spark, frame.sparkGlow, frame.endGlowBloom, frame.endGlowCore, frame.endGlowSpark,
        frame.barOverlay, frame.fillWidth, fraction, ntex)
end

local function UpdateCraftSpark(fraction)
    if not frame or not frame.craftSpark then return end
    UpdateBarSpark(frame.craftSpark, frame.craftSparkGlow, frame.craftEndGlowBloom, frame.craftEndGlowCore, frame.craftEndGlowSpark,
        frame.craftOverlay, frame.fillWidth, fraction, nil)
end

local function NewFrame()
    frame = CreateFrame("Frame", "PowerCastBarFrame", UIParent)
    frame:Hide()
    frame:SetFrameStrata("MEDIUM")
    frame:SetClampedToScreen(true)
    frame:SetMovable(not M.db.locked)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function(self)
        if preview and not M.db.locked then moving = true; self:StartMoving() end
    end)
    frame:SetScript("OnDragStop", StopDrag)

    -- Frameless centered upper proc sockets matching Blizzard's native AuraContainer row.
    frame.castBuffColumn = CreateFrame("Frame", nil, frame)
    frame.castBuffColumn:SetPoint("BOTTOM", frame, "TOP", 0, PROC_GAP_Y)
    frame.castBuffColumn:Hide()

    -- Forged obsidian-carbon chassis + machined aerospace HUD hull.
    frame.back = UI.Fill(frame, "BACKGROUND", C.hudHull, -8)
    frame.back:SetAllPoints()
    local hudBg = CreateFrame("Frame", nil, frame)
    hudBg:SetAllPoints(frame)
    hudBg:EnableMouse(false)
    hudBg:SetFrameLevel(frame:GetFrameLevel())
    frame.hudBg = hudBg
    hudBg.outerBorder = UI.Border(hudBg, C.black, 1, "BORDER", 0, 0)
    hudBg.innerBorder = UI.Border(hudBg, C.border, 1, "BORDER", 1, 1)
    hudBg.topLip = Texture(hudBg, "BORDER", 1, 1, 1, 0.06, 2)
    hudBg.topLip:SetPoint("TOPLEFT", hudBg, "TOPLEFT", 2, -2)
    hudBg.topLip:SetPoint("TOPRIGHT", hudBg, "TOPRIGHT", -2, -2)
    hudBg.topLip:SetHeight(1)
    hudBg.crown = UI.Fill(hudBg, "ARTWORK", C.accentBright, 2)
    hudBg.crown:SetPoint("TOP", hudBg, "TOP", 0, -1)
    hudBg.crown:SetSize(140, 2)
    hudBg.crownWingL = UI.Fill(hudBg, "ARTWORK", C.accentDim, 1)
    hudBg.crownWingL:SetPoint("RIGHT", hudBg.crown, "LEFT", -2, 0)
    hudBg.crownWingL:SetSize(44, 1)
    hudBg.crownWingR = UI.Fill(hudBg, "ARTWORK", C.accentDim, 1)
    hudBg.crownWingR:SetPoint("LEFT", hudBg.crown, "RIGHT", 2, 0)
    hudBg.crownWingR:SetSize(44, 1)
    hudBg.keel = UI.Fill(hudBg, "ARTWORK", C.accentDim, 1)
    hudBg.keel:SetPoint("BOTTOM", hudBg, "BOTTOM", 0, 1)
    hudBg.keel:SetSize(100, 1)
    hudBg.innerChamber = UI.Border(hudBg, C.chamber, 1, "BACKGROUND", 6, -2)
    hudBg.innerChamber:SetShown(false)

    -- Main wide centerpiece cast bar + icon socket + telemetry well.
    frame.main = CreateFrame("Frame", nil, frame)
    local mainLvl = frame.main:GetFrameLevel()
    frame.topRow = CreateFrame("Frame", nil, frame.main)
    frame.topRow:SetFrameLevel(mainLvl)
    frame.topRow:EnableMouse(false)
    frame.iconBg = UI.Fill(frame.main, "BACKGROUND", C.black, 0)
    frame.iconRim = UI.Fill(frame.main, "BACKGROUND", C.border, 1)
    frame.trackTrench = UI.Fill(frame.main, "BACKGROUND", C.black, 0)
    frame.trackLip = Texture(frame.main, "BACKGROUND", 0.22, 0.25, 0.30, 0.72, 1)
    frame.track = Texture(frame.main, "BORDER", .10, .10, .11)
    frame.timerWell = UI.Fill(frame.main, "BACKGROUND", C.well, 0)
    frame.timerWellLine = UI.Fill(frame.main, "BORDER", C.hairline, 1)
    frame.timerWellPip = UI.Fill(frame.main, "BORDER", C.accentDim, 2)
    frame.bar, frame.nativeBar = Bar(frame.main), Bar(frame.main)
    frame.bar:SetFrameLevel(mainLvl + 1)
    frame.nativeBar:SetFrameLevel(mainLvl + 1)
    frame.nativeBar:Hide()

    -- Backlit avionics gloss, calibration ticks, latency safe-zone & leading spark.
    local barOverlay = CreateFrame("Frame", nil, frame.main)
    barOverlay:SetAllPoints(frame.track)
    barOverlay:SetFrameLevel(mainLvl + 2)
    barOverlay:EnableMouse(false)
    frame.barOverlay = barOverlay
    frame.barTopLine = Texture(barOverlay, "ARTWORK", 1, 1, 1, 0.18, 0)
    frame.barTopLine:SetPoint("TOPLEFT", barOverlay, "TOPLEFT", 0, 0)
    frame.barTopLine:SetPoint("TOPRIGHT", barOverlay, "TOPRIGHT", 0, 0)
    frame.barTopLine:SetHeight(1)
    frame.barSheen = Texture(barOverlay, "ARTWORK", 1, 1, 1, 0.10, 0)
    frame.barSheen:SetPoint("TOPLEFT", barOverlay, "TOPLEFT", 0, -1)
    frame.barSheen:SetPoint("TOPRIGHT", barOverlay, "TOPRIGHT", 0, -1)
    frame.barShade = Texture(barOverlay, "ARTWORK", 0, 0, 0, 0.20, 0)
    frame.barShade:SetPoint("BOTTOMLEFT", barOverlay, "BOTTOMLEFT", 0, 0)
    frame.barShade:SetPoint("BOTTOMRIGHT", barOverlay, "BOTTOMRIGHT", 0, 0)
    frame.trackTicks = {}
    for i = 1, 3 do
        local tick = Texture(barOverlay, "ARTWORK", 1, 1, 1, i == 2 and 0.24 or 0.15, 1)
        tick:SetSize(1, i == 2 and 5 or 3)
        frame.trackTicks[i] = tick
    end
    frame.latencyZone = UI.Fill(barOverlay, "ARTWORK", C.accentGlow, 2)
    frame.latencyZone:Hide()
    frame.sparkGlow = Texture(barOverlay, "OVERLAY", 1, 1, 1, 0.26, 0)
    frame.sparkGlow:SetSize(8, 16)
    frame.sparkGlow:Hide()
    frame.spark = Texture(barOverlay, "OVERLAY", 1, 1, 1, 0.94, 1)
    frame.spark:SetSize(2, 16)
    frame.spark:Hide()
    frame.endGlowClip = CreateFrame("Frame", nil, barOverlay)
    frame.endGlowClip:SetAllPoints(barOverlay)
    frame.endGlowClip:EnableMouse(false)
    M.Method(frame.endGlowClip, "SetClipsChildren", true)
    frame.endGlowBloom = frame.endGlowClip:CreateTexture(nil, "OVERLAY", nil, 0)
    frame.endGlowBloom:SetColorTexture(1, 1, 1, 1)
    M.Method(frame.endGlowBloom, "SetBlendMode", "ADD")
    frame.endGlowBloom:Hide()
    frame.endGlowCore = frame.endGlowClip:CreateTexture(nil, "OVERLAY", nil, 1)
    frame.endGlowCore:SetColorTexture(1, 1, 1, 1)
    M.Method(frame.endGlowCore, "SetBlendMode", "ADD")
    frame.endGlowCore:Hide()
    frame.endGlowSpark = barOverlay:CreateTexture(nil, "OVERLAY", nil, 2)
    frame.endGlowSpark:SetTexture(BLIZZARD_SPARK_TEX)
    M.Method(frame.endGlowSpark, "SetBlendMode", "ADD")
    frame.endGlowSpark:Hide()

    frame.mainText = CreateFrame("Frame", nil, frame.main)
    frame.mainText:SetAllPoints()
    frame.mainText:SetFrameLevel(mainLvl + 3)
    frame.name = Text(frame.mainText, 12, "LEFT")
    frame.name:SetTextColor(0.96, 0.97, 0.99)
    frame.time = Text(frame.mainText, 14, "RIGHT")
    frame.time:SetTextColor(0.97, 0.98, 1.00)
    frame.timeSlash = Text(frame.mainText, 14, "CENTER")
    frame.timeSlash:SetText("/")
    frame.timeSlash:SetTextColor(0.55, 0.60, 0.68)
    frame.timeTotal = Text(frame.mainText, 14, "RIGHT")
    frame.timeTotal:SetText("3.0")
    local standardWidth = M.Safe(frame.timeTotal.GetStringWidth, frame.timeTotal)
    frame.standardTimeWidth = M.Number(standardWidth) and standardWidth > 0 and standardWidth or 20
    frame.timeTotal:SetText("")
    frame.icon = Texture(frame.mainText, "ARTWORK")
    frame.icon:SetTexCoord(.08, .92, .08, .92)
    frame.iconSheen = Texture(frame.mainText, "OVERLAY", 1, 1, 1, 0.11, 0)
    frame.iconAccent = UI.Fill(frame.mainText, "OVERLAY", C.accentSoft, 1)
    frame.mark = Texture(frame.mainText, "OVERLAY", 1, 0.94, 0.94, 0.96, 1)
    frame.markTop = UI.Fill(frame.mainText, "OVERLAY", C.accentBright, 2)
    frame.markTop:SetSize(6, 1)
    frame.markTop:Hide()
    frame.markBottom = UI.Fill(frame.mainText, "OVERLAY", C.accentBright, 2)
    frame.markBottom:SetSize(6, 1)
    frame.markBottom:Hide()
    frame.latency = Text(frame, 10, "RIGHT")
    frame.latency:SetTextColor(0.80, 0.86, 0.93)

    -- Crafting batch total bar (Bar 2) matching Bar 1 texture, spark, and telemetry well.
    frame.craftGroup = CreateFrame("Frame", nil, frame.main)
    frame.craftGroup:SetFrameLevel(mainLvl)
    frame.craftGroup:EnableMouse(false)
    frame.craftGroup:Hide()
    frame.craftTrench = UI.Fill(frame.craftGroup, "BACKGROUND", C.black, 0)
    frame.craftLip = Texture(frame.craftGroup, "BACKGROUND", 0.22, 0.25, 0.30, 0.72, 1)
    frame.craftTrack = Texture(frame.craftGroup, "BORDER", .10, .10, .11)
    frame.craftTimerWell = UI.Fill(frame.craftGroup, "BACKGROUND", C.well, 0)
    frame.craftTimerWellLine = UI.Fill(frame.craftGroup, "BORDER", C.hairline, 1)
    frame.craftTimerWellPip = UI.Fill(frame.craftGroup, "BORDER", C.accentDim, 2)
    frame.craftBar = Bar(frame.craftGroup)
    frame.craftBar:SetFrameLevel(mainLvl + 1)
    local craftOverlay = CreateFrame("Frame", nil, frame.craftGroup)
    craftOverlay:SetAllPoints(frame.craftTrack)
    craftOverlay:SetFrameLevel(mainLvl + 2)
    craftOverlay:EnableMouse(false)
    frame.craftOverlay = craftOverlay
    frame.craftTopLine = Texture(craftOverlay, "ARTWORK", 1, 1, 1, 0.18, 0)
    frame.craftTopLine:SetPoint("TOPLEFT", craftOverlay, "TOPLEFT", 0, 0)
    frame.craftTopLine:SetPoint("TOPRIGHT", craftOverlay, "TOPRIGHT", 0, 0)
    frame.craftTopLine:SetHeight(1)
    frame.craftSheen = Texture(craftOverlay, "ARTWORK", 1, 1, 1, 0.10, 0)
    frame.craftSheen:SetPoint("TOPLEFT", craftOverlay, "TOPLEFT", 0, -1)
    frame.craftSheen:SetPoint("TOPRIGHT", craftOverlay, "TOPRIGHT", 0, -1)
    frame.craftShade = Texture(craftOverlay, "ARTWORK", 0, 0, 0, 0.20, 0)
    frame.craftShade:SetPoint("BOTTOMLEFT", craftOverlay, "BOTTOMLEFT", 0, 0)
    frame.craftShade:SetPoint("BOTTOMRIGHT", craftOverlay, "BOTTOMRIGHT", 0, 0)
    frame.craftTicks = {}
    for i = 1, 3 do
        local tick = Texture(craftOverlay, "ARTWORK", 1, 1, 1, i == 2 and 0.24 or 0.15, 1)
        tick:SetSize(1, i == 2 and 5 or 3)
        frame.craftTicks[i] = tick
    end
    frame.craftSparkGlow = Texture(craftOverlay, "OVERLAY", 1, 1, 1, 0.26, 0)
    frame.craftSparkGlow:SetSize(8, 16)
    frame.craftSparkGlow:Hide()
    frame.craftSpark = Texture(craftOverlay, "OVERLAY", 1, 1, 1, 0.94, 1)
    frame.craftSpark:SetSize(2, 16)
    frame.craftSpark:Hide()
    frame.craftEndGlowClip = CreateFrame("Frame", nil, craftOverlay)
    frame.craftEndGlowClip:SetAllPoints(craftOverlay)
    frame.craftEndGlowClip:EnableMouse(false)
    M.Method(frame.craftEndGlowClip, "SetClipsChildren", true)
    frame.craftEndGlowBloom = frame.craftEndGlowClip:CreateTexture(nil, "OVERLAY", nil, 0)
    frame.craftEndGlowBloom:SetColorTexture(1, 1, 1, 1)
    M.Method(frame.craftEndGlowBloom, "SetBlendMode", "ADD")
    frame.craftEndGlowBloom:Hide()
    frame.craftEndGlowCore = frame.craftEndGlowClip:CreateTexture(nil, "OVERLAY", nil, 1)
    frame.craftEndGlowCore:SetColorTexture(1, 1, 1, 1)
    M.Method(frame.craftEndGlowCore, "SetBlendMode", "ADD")
    frame.craftEndGlowCore:Hide()
    frame.craftEndGlowSpark = craftOverlay:CreateTexture(nil, "OVERLAY", nil, 2)
    frame.craftEndGlowSpark:SetTexture(BLIZZARD_SPARK_TEX)
    M.Method(frame.craftEndGlowSpark, "SetBlendMode", "ADD")
    frame.craftEndGlowSpark:Hide()
    frame.craftTextLayer = CreateFrame("Frame", nil, frame.craftGroup)
    frame.craftTextLayer:SetAllPoints()
    frame.craftTextLayer:SetFrameLevel(mainLvl + 3)
    frame.craftText = Text(frame.craftTextLayer, 12, "LEFT")
    frame.craftText:SetTextColor(0.96, 0.97, 0.99)
    frame.craftTimeElapsed = Text(frame.craftTextLayer, 14, "RIGHT")
    frame.craftTimeElapsed:SetTextColor(0.97, 0.98, 1.00)
    frame.craftTimeSlash = Text(frame.craftTextLayer, 14, "CENTER")
    frame.craftTimeSlash:SetText("/")
    frame.craftTimeSlash:SetTextColor(0.55, 0.60, 0.68)
    frame.craftTimeTotal = Text(frame.craftTextLayer, 14, "RIGHT")
    frame.craftTimeTotal:SetTextColor(0.84, 0.88, 0.94)

    -- Wide centerpiece bottom mana / cast-capacity block array + Clearcasting scanner.
    frame.budget = CreateFrame("Frame", nil, frame)
    frame.budgetTrench = UI.Fill(frame.budget, "BACKGROUND", C.black, 0)
    frame.budgetRim = UI.Fill(frame.budget, "BACKGROUND", C.border, 1)
    frame.budgetCapL = UI.Fill(frame.budget, "BORDER", C.accentSoft, 1)
    frame.budgetCapL:SetSize(3, 2)
    frame.budgetCapR = UI.Fill(frame.budget, "BORDER", C.accentSoft, 1)
    frame.budgetCapR:SetSize(3, 2)
    frame.budgetTrack = Texture(frame.budget, "BORDER", .13, .13, .14)
    frame.budgetProgressBar = Bar(frame.budget)
    frame.budgetProgressBar:SetAllPoints(frame.budgetTrack)
    frame.budgetProgressBar:SetFrameLevel(frame.budget:GetFrameLevel() + 1)
    frame.budgetBar = Bar(frame.budget)
    frame.budgetBar:SetAllPoints(frame.budgetTrack)
    frame.budgetBar:SetFrameLevel(frame.budgetProgressBar:GetFrameLevel() + 1)
    frame.regenStrip = Bar(frame.budget)
    frame.regenStrip:SetMinMaxValues(0, 1)
    frame.regenTrench = UI.Fill(frame.regenStrip, "BACKGROUND", C.black, -2)
    frame.regenTrench:SetPoint("TOPLEFT", frame.regenStrip, "TOPLEFT", -1, 1)
    frame.regenTrench:SetPoint("BOTTOMRIGHT", frame.regenStrip, "BOTTOMRIGHT", 1, -1)
    frame.regenTrack = Texture(frame.regenStrip, "BACKGROUND", .13, .13, .14, 1, 0)
    frame.regenTrack:SetAllPoints()
    frame.regenStrip:Hide()
    frame.scanner = M.NewScanner(frame.budget)
    frame.scanner:SetAllPoints(frame.budgetTrack)
    frame.scanner:SetFrameLevel(frame.budgetBar:GetFrameLevel() + 1)
    frame.budgetGloss = CreateFrame("Frame", nil, frame.budget)
    frame.budgetGloss:SetAllPoints(frame.budgetTrack)
    frame.budgetGloss:SetFrameLevel(frame.scanner:GetFrameLevel() + 1)
    frame.budgetGloss:EnableMouse(false)
    frame.budgetSheen = Texture(frame.budgetGloss, "ARTWORK", 1, 1, 1, 0.12, 0)
    frame.budgetSheen:SetPoint("TOPLEFT", frame.budgetGloss, "TOPLEFT", 0, 0)
    frame.budgetSheen:SetPoint("TOPRIGHT", frame.budgetGloss, "TOPRIGHT", 0, 0)
    frame.blocks = CreateFrame("Frame", nil, frame.budget)
    frame.blocks:SetAllPoints(frame.budgetTrack)
    frame.blocks:SetFrameLevel(frame.budgetGloss:GetFrameLevel() + 1)
    frame.blocks:Hide()
    frame.dividers = {}
    frame.count, frame.partial = Text(frame, 13, "RIGHT"), Text(frame, 13, "RIGHT")
    frame.count:SetTextColor(0.94, 0.96, 1.00)
    frame.partial:SetTextColor(0.84, 0.89, 0.96)
    frame.countLine = UI.Fill(frame, "ARTWORK", C.accentDim, 1)
    frame.countLine:SetHeight(1)

    -- Elevated Fighter-Jet HUD corner brackets.
    local hudOverlay = UI.CornerTicks(frame, C.accentBright, 11, 8, 1, 2, 8)
    M.Method(hudOverlay, "SetFrameLevel", math.max(frame.mainText:GetFrameLevel(), frame.blocks:GetFrameLevel()) + 2)
    frame.hudOverlay = hudOverlay

    UI.OnTheme(function()
        hudBg.crown:SetColorTexture(unpack(C.accentBright))
        hudBg.crownWingL:SetColorTexture(unpack(C.accentDim))
        hudBg.crownWingR:SetColorTexture(unpack(C.accentDim))
        hudBg.keel:SetColorTexture(unpack(C.accentDim))
        frame.timerWellPip:SetColorTexture(unpack(C.accentDim))
        frame.craftTimerWellPip:SetColorTexture(unpack(C.accentDim))
        frame.iconAccent:SetColorTexture(unpack(C.accentSoft))
        frame.latencyZone:SetColorTexture(unpack(C.accentGlow))
        frame.markTop:SetColorTexture(unpack(C.accentBright))
        frame.markBottom:SetColorTexture(unpack(C.accentBright))
        frame.budgetCapL:SetColorTexture(unpack(C.accentSoft))
        frame.budgetCapR:SetColorTexture(unpack(C.accentSoft))
        frame.countLine:SetColorTexture(unpack(C.accentDim))
        hudOverlay:SetColor(C.accentBright)
    end)

    SetupTimerBinding()
end

local function PositionMarker()
    local current = cast
    if not current then
        if finishing then current = finishing.result == "complete" and finishing.cast
        elseif preview then current = M.previewCast end
    end
    if current and current.layout == "crafting" then
        frame.mark:Hide()
        frame.markTop:Hide()
        frame.markBottom:Hide()
        frame.latencyZone:Hide()
        frame.latency:Hide()
        return
    end
    local fraction = current and M.db.latency and M.LatencyPosition(current)
    if not fraction then
        frame.mark:Hide()
        frame.markTop:Hide()
        frame.markBottom:Hide()
        frame.latencyZone:Hide()
        frame.latency:Hide()
        return
    end
    local shift = frame.fillWidth * fraction
    Put(frame.mark, "LEFT", frame.track, "LEFT", shift - 1, 0)
    Put(frame.markTop, "BOTTOM", frame.mark, "TOP", 0, 0)
    Put(frame.markBottom, "TOP", frame.mark, "BOTTOM", 0, 0)
    frame.latencyZone:ClearAllPoints()
    frame.latencyZone:SetPoint("TOPLEFT", frame.track, "TOPLEFT", shift, 0)
    frame.latencyZone:SetPoint("BOTTOMRIGHT", frame.track, "BOTTOMRIGHT", 0, 0)
    -- Keep the label inside the track even on unusually short casts.
    local labelAt = M.Clamp(shift + 21, math.min(58, frame.fillWidth), frame.fillWidth)
    Put(frame.latency, "TOPRIGHT", frame.track, "BOTTOMLEFT", labelAt, -2)
    frame.latency:SetText(("(%dms)"):format(current.latency))
    frame.mark:Show()
    frame.markTop:Show()
    frame.markBottom:Show()
    frame.latencyZone:Show()
    frame.latency:Show()
end

local function UpdateBorder()
    if M.db.blizzardBorder and not frame.trim then
        local layout = NineSliceUtil and M.Safe(NineSliceUtil.GetLayout, "TooltipDefaultLayout")
        if type(layout) == "table" then
            local trim = CreateFrame("Frame", nil, frame)
            local borderOnly = {}
            for key, value in pairs(layout) do
                if key ~= "Center" then borderOnly[key] = value end
            end
            if pcall(NineSliceUtil.ApplyLayout, trim, borderOnly) then
                if trim.Center then trim.Center:Hide() end
                frame.trim = trim
            else
                trim:Hide()
            end
        end
        if not frame.trim then
            local trim = CreateFrame("Frame", nil, frame, "BackdropTemplate")
            trim:SetBackdrop({edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12})
            trim:SetBackdropBorderColor(1, 1, 1, 1)
            frame.trim = trim
        end
        frame.trim:SetAllPoints(frame)
        frame.trim:SetFrameLevel(frame.mainText:GetFrameLevel() + 1)
        frame.trim:EnableMouse(false)
    end
    if frame.trim then
        local silver = M.db.silverBorder
        if frame.trimSilver ~= silver then
            frame.trimSilver = silver
            for _, key in ipairs({"TopLeftCorner", "TopRightCorner", "BottomLeftCorner", "BottomRightCorner",
                "TopEdge", "BottomEdge", "LeftEdge", "RightEdge"}) do
                local piece = frame.trim[key]
                M.Method(piece, "SetDesaturated", silver)
                M.Method(piece, "SetVertexColor", silver and .92 or 1, silver and .95 or 1, 1, 1)
            end
            M.Method(frame.trim, "SetBackdropBorderColor", silver and .92 or 1, silver and .95 or 1, 1, 1)
        end
        frame.trim:SetShown(M.db.blizzardBorder)
    end
end

local function FitsBlocks(count, span, width)
    return M.db.budgetBlocks and M.Number(count) and count >= 1 and
        count <= math.min(256, math.floor(span / (width + 1)))
end

local function UpdateBudgetBlocks()
    local count, span, width = frame.budgetCapacity, (frame.budgetWidth or 2) - 2, M.db.dividerWidth
    -- One cell per cast. If they cannot fit legibly, keep the continuous
    -- bar instead of inventing a smaller full-resource cast capacity.
    if not FitsBlocks(count, span, width) or count < 2 then
        frame.blocks:Hide()
        return
    end
    count = math.floor(count)
    frame.blocks:Show()
    if frame.dividerCount == count and frame.dividerSpan == span and frame.dividerWidth == width then return end
    frame.dividerCount, frame.dividerSpan, frame.dividerWidth = count, span, width
    for i = 1, count - 1 do
        local divider = frame.dividers[i]
        if not divider then
            divider = Texture(frame.blocks, "ARTWORK", .012, .012, .014)
            frame.dividers[i] = divider
        end
        divider:ClearAllPoints()
        divider:SetWidth(width)
        divider:SetPoint("TOP", frame.blocks, "TOPLEFT", span * i / count, 0)
        divider:SetPoint("BOTTOM", frame.blocks, "BOTTOMLEFT", span * i / count, 0)
        divider:Show()
    end
    for i = count, #frame.dividers do frame.dividers[i]:Hide() end
end

function M.Layout()
    local db = M.db
    if not frame or not db then return end
    local inset = db.edgePadding
    local h, w = db.height - 4, db.width
    local lowerH = math.max(18, db.budgetHeight)
    local edge = db.budgetHeight == 2 and .5 or 1
    local stripHeight = db.budgetHeight / 4
    local stripGap = db.dividerWidth
    local extra = M.SeparateBudgetProgress() and (stripHeight + stripGap) or 0
    local gap = db.latency and 14 or 5
    local totalH = h + gap + lowerH + extra + 2 * inset
    local innerH = totalH - 2 * inset
    frame:SetSize(w, totalH)
    PositionProcRow()

    -- Fighter-jet HUD hull & aerospace bezel proportions.
    local hudBg = frame.hudBg
    local crownW = M.Clamp(math.floor(w * 0.42), 48, 220)
    local wingW = M.Clamp(math.floor(w * 0.14), 16, 64)
    hudBg.crown:SetWidth(crownW)
    hudBg.crownWingL:SetWidth(wingW)
    hudBg.crownWingR:SetWidth(wingW)
    hudBg.keel:SetWidth(M.Clamp(math.floor(w * 0.28), 36, 150))
    local showChamber = inset >= 8
    hudBg.innerChamber:SetShown(showChamber)
    if showChamber then hudBg.innerChamber:SetInset(math.max(4, math.floor(inset * 0.45))) end
    local brH = M.Clamp(math.floor(w * 0.03), 8, 13)
    local brV = M.Clamp(math.floor(totalH * 0.16), 6, 10)
    frame.hudOverlay:SetLengths(brH, brV)

    local current = cast or (finishing and finishing.cast)
    local layout = current and current.layout or (current and current.utility and "centered" or "normal")
    local isCentered = layout == "centered"
    local isCrafting = layout == "crafting"
    local hideBudget = isCentered or isCrafting
    local barH, iconWidth, barStart, timerWidth
    if isCrafting then
        local craftGap = innerH >= 52 and 6 or (innerH >= 42 and 5 or 4)
        barH = math.max(12, math.min(h, math.floor((innerH - craftGap - 4) / 2)))
        local stackH = barH * 2 + craftGap
        iconWidth = math.min(stackH, math.floor(w / 4))
        barStart = iconWidth + 6
        local availW = math.max(44, w - 2 * inset - barStart)
        timerWidth = math.min(111, math.max(32, math.floor(availW * 0.55)))
        frame.main:SetSize(w - 2 * inset, stackH)
        Put(frame.main, "CENTER", frame, "CENTER", 0, 0)
        frame.topRow:ClearAllPoints()
        frame.topRow:SetPoint("TOPLEFT", frame.main, "TOPLEFT", 0, 0)
        frame.topRow:SetPoint("TOPRIGHT", frame.main, "TOPRIGHT", 0, 0)
        frame.topRow:SetHeight(barH)
        frame.craftGroup:ClearAllPoints()
        frame.craftGroup:SetPoint("BOTTOMLEFT", frame.main, "BOTTOMLEFT", 0, 0)
        frame.craftGroup:SetPoint("BOTTOMRIGHT", frame.main, "BOTTOMRIGHT", 0, 0)
        frame.craftGroup:SetHeight(barH)
    else
        barH = h
        iconWidth = math.min(h, math.floor(w / 4))
        barStart = iconWidth + 4
        timerWidth = db.showCastTotal and math.min(111, math.max(32, w - 2 * inset - barStart - 12)) or 53
        frame.main:SetSize(w - 2 * inset, h)
        if isCentered then Put(frame.main, "CENTER", frame, "CENTER", 0, 0)
        else Put(frame.main, "TOPLEFT", frame, "TOPLEFT", inset, -inset) end
        frame.topRow:ClearAllPoints()
        frame.topRow:SetAllPoints(frame.main)
    end
    frame.budget:SetShown(not hideBudget)
    frame.count:SetShown(not hideBudget)
    frame.partial:SetShown(not hideBudget)
    frame.track:ClearAllPoints()
    frame.track:SetPoint("TOPLEFT", frame.topRow, "TOPLEFT", barStart, 0)
    frame.track:SetPoint("BOTTOMRIGHT", frame.topRow, "BOTTOMRIGHT", -timerWidth, 0)
    frame.fillWidth = math.max(12, w - 2 * inset - barStart - timerWidth)
    frame.trackTrench:ClearAllPoints()
    frame.trackTrench:SetPoint("TOPLEFT", frame.track, "TOPLEFT", -1, 1)
    frame.trackTrench:SetPoint("BOTTOMRIGHT", frame.track, "BOTTOMRIGHT", 1, -1)
    frame.trackLip:ClearAllPoints()
    frame.trackLip:SetPoint("BOTTOMLEFT", frame.track, "BOTTOMLEFT", 0, -1)
    frame.trackLip:SetPoint("BOTTOMRIGHT", frame.track, "BOTTOMRIGHT", 0, -1)
    frame.trackLip:SetHeight(1)
    frame.bar:SetAllPoints(frame.track)
    frame.nativeBar:SetAllPoints(frame.track)
    frame.barSheen:SetHeight(math.max(2, math.floor(barH * 0.36)))
    frame.barShade:SetHeight(math.max(2, math.floor(barH * 0.28)))
    frame.spark:SetSize(2, barH)
    frame.sparkGlow:SetSize(8, barH)
    local bloomW = math.min(math.max(12, math.floor((frame.fillWidth or 0) * 0.28)), math.max(22, math.floor(barH * 1.8)))
    local coreW = math.max(6, math.floor(barH * 0.35))
    local glowSparkW, glowSparkH = math.max(16, math.floor(barH * 0.85)), math.floor(barH * 1.95)
    frame.endGlowBloom:SetWidth(bloomW)
    frame.endGlowCore:SetWidth(coreW)
    frame.endGlowSpark:SetSize(glowSparkW, glowSparkH)
    for i = 1, 3 do
        Put(frame.trackTicks[i], "BOTTOM", frame.barOverlay, "BOTTOMLEFT", math.floor(frame.fillWidth * i / 4 + 0.5), 0)
    end
    frame.mark:SetSize(2, barH)

    -- Framed spell icon socket (shared big square in crafting mode).
    frame.iconBg:SetSize(iconWidth, iconWidth)
    Put(frame.iconBg, "LEFT", frame.main, "LEFT", 0, 0)
    local iconInset = iconWidth >= 14 and 1 or 0
    frame.iconRim:ClearAllPoints()
    frame.iconRim:SetPoint("TOPLEFT", frame.iconBg, "TOPLEFT", iconInset, -iconInset)
    frame.iconRim:SetPoint("BOTTOMRIGHT", frame.iconBg, "BOTTOMRIGHT", -iconInset, iconInset)
    local innerIcon = math.max(4, iconWidth - 2 * iconInset)
    frame.icon:SetSize(innerIcon, innerIcon)
    Put(frame.icon, "CENTER", frame.iconBg, "CENTER", 0, 0)
    frame.iconSheen:ClearAllPoints()
    frame.iconSheen:SetPoint("TOPLEFT", frame.icon, "TOPLEFT", 0, 0)
    frame.iconSheen:SetPoint("TOPRIGHT", frame.icon, "TOPRIGHT", 0, 0)
    frame.iconSheen:SetHeight(math.max(3, math.floor(innerIcon * 0.28)))
    frame.iconAccent:ClearAllPoints()
    frame.iconAccent:SetPoint("BOTTOMLEFT", frame.icon, "BOTTOMLEFT", 0, 0)
    frame.iconAccent:SetPoint("BOTTOMRIGHT", frame.icon, "BOTTOMRIGHT", 0, 0)
    frame.iconAccent:SetHeight(1)

    local nameFontSize = isCrafting and M.Clamp(math.floor(barH * 0.54 + 0.5), 9, 12) or 12
    local timeFontSize = isCrafting and M.Clamp(math.floor(barH * 0.58 + 0.5), 10, 14) or 14
    M.Method(frame.name, "SetFont", FONT_PATH, nameFontSize, "OUTLINE")
    M.Method(frame.craftText, "SetFont", FONT_PATH, nameFontSize, "OUTLINE")
    for _, fs in ipairs({frame.time, frame.timeSlash, frame.timeTotal, frame.craftTimeElapsed, frame.craftTimeSlash, frame.craftTimeTotal}) do
        M.Method(fs, "SetFont", FONT_PATH, timeFontSize, "OUTLINE")
    end

    frame.name:ClearAllPoints()
    frame.name:SetPoint("LEFT", frame.track, "LEFT", 7, 0)
    frame.name:SetPoint("RIGHT", frame.track, "RIGHT", -6, 0)

    -- Digital right-side telemetry readout well (Bar 1).
    local showWell = timerWidth >= 38
    frame.timerWell:SetShown(showWell)
    frame.timerWellLine:SetShown(showWell)
    frame.timerWellPip:SetShown(showWell)
    if showWell then
        frame.timerWell:ClearAllPoints()
        frame.timerWell:SetPoint("TOPLEFT", frame.track, "TOPRIGHT", 4, 0)
        frame.timerWell:SetPoint("BOTTOMRIGHT", frame.topRow, "BOTTOMRIGHT", 0, 0)
        frame.timerWellLine:ClearAllPoints()
        frame.timerWellLine:SetPoint("TOPLEFT", frame.timerWell, "TOPLEFT", -1, 0)
        frame.timerWellLine:SetPoint("BOTTOMLEFT", frame.timerWell, "BOTTOMLEFT", -1, 0)
        frame.timerWellLine:SetWidth(1)
        frame.timerWellPip:ClearAllPoints()
        frame.timerWellPip:SetPoint("LEFT", frame.timerWell, "LEFT", -1, 0)
        frame.timerWellPip:SetSize(2, math.max(6, math.floor(barH * 0.52)))
    end

    local showTotal = db.showCastTotal or isCrafting
    frame.timeSlash:SetShown(showTotal)
    frame.timeTotal:SetShown(showTotal)
    local numberWidth = showTotal and (timerWidth - 18) / 2 or 44
    local totalInset = showTotal and math.max(0, (numberWidth - frame.standardTimeWidth) / 2) or 0
    local countdownInset = showTotal and numberWidth + 18 or 0
    frame.timerGap = countdownInset - totalInset
    frame.timerNumberWidth = numberWidth
    frame.time:SetWidth(numberWidth)
    frame.timeTotal:SetWidth(numberWidth)
    frame.timeSlash:SetWidth(14)
    Put(frame.time, "RIGHT", frame.topRow, "RIGHT", -countdownInset, 0)
    Put(frame.timeTotal, "RIGHT", frame.topRow, "RIGHT", -totalInset, 0)

    -- Crafting Bar 2 layout matching Bar 1 geometry, texture, spark, and telemetry well.
    frame.craftTrack:ClearAllPoints()
    frame.craftTrack:SetPoint("TOPLEFT", frame.craftGroup, "TOPLEFT", barStart, 0)
    frame.craftTrack:SetPoint("BOTTOMRIGHT", frame.craftGroup, "BOTTOMRIGHT", -timerWidth, 0)
    frame.craftTrench:ClearAllPoints()
    frame.craftTrench:SetPoint("TOPLEFT", frame.craftTrack, "TOPLEFT", -1, 1)
    frame.craftTrench:SetPoint("BOTTOMRIGHT", frame.craftTrack, "BOTTOMRIGHT", 1, -1)
    frame.craftLip:ClearAllPoints()
    frame.craftLip:SetPoint("BOTTOMLEFT", frame.craftTrack, "BOTTOMLEFT", 0, -1)
    frame.craftLip:SetPoint("BOTTOMRIGHT", frame.craftTrack, "BOTTOMRIGHT", 0, -1)
    frame.craftLip:SetHeight(1)
    frame.craftBar:SetAllPoints(frame.craftTrack)
    frame.craftSheen:SetHeight(math.max(2, math.floor(barH * 0.36)))
    frame.craftShade:SetHeight(math.max(2, math.floor(barH * 0.28)))
    frame.craftSpark:SetSize(2, barH)
    frame.craftSparkGlow:SetSize(8, barH)
    frame.craftEndGlowBloom:SetWidth(bloomW)
    frame.craftEndGlowCore:SetWidth(coreW)
    frame.craftEndGlowSpark:SetSize(glowSparkW, glowSparkH)
    for i = 1, 3 do
        Put(frame.craftTicks[i], "BOTTOM", frame.craftOverlay, "BOTTOMLEFT", math.floor(frame.fillWidth * i / 4 + 0.5), 0)
    end
    frame.craftText:ClearAllPoints()
    frame.craftText:SetPoint("LEFT", frame.craftTrack, "LEFT", 7, 0)
    frame.craftText:SetPoint("RIGHT", frame.craftTrack, "RIGHT", -6, 0)
    frame.craftTimerWell:SetShown(showWell)
    frame.craftTimerWellLine:SetShown(showWell)
    frame.craftTimerWellPip:SetShown(showWell)
    if showWell then
        frame.craftTimerWell:ClearAllPoints()
        frame.craftTimerWell:SetPoint("TOPLEFT", frame.craftTrack, "TOPRIGHT", 4, 0)
        frame.craftTimerWell:SetPoint("BOTTOMRIGHT", frame.craftGroup, "BOTTOMRIGHT", 0, 0)
        frame.craftTimerWellLine:ClearAllPoints()
        frame.craftTimerWellLine:SetPoint("TOPLEFT", frame.craftTimerWell, "TOPLEFT", -1, 0)
        frame.craftTimerWellLine:SetPoint("BOTTOMLEFT", frame.craftTimerWell, "BOTTOMLEFT", -1, 0)
        frame.craftTimerWellLine:SetWidth(1)
        frame.craftTimerWellPip:ClearAllPoints()
        frame.craftTimerWellPip:SetPoint("LEFT", frame.craftTimerWell, "LEFT", -1, 0)
        frame.craftTimerWellPip:SetSize(2, math.max(6, math.floor(barH * 0.52)))
    end
    frame.craftTimeElapsed:SetWidth(numberWidth)
    frame.craftTimeTotal:SetWidth(numberWidth)
    frame.craftTimeSlash:SetWidth(14)
    Put(frame.craftTimeElapsed, "RIGHT", frame.craftGroup, "RIGHT", -countdownInset, 0)
    Put(frame.craftTimeTotal, "RIGHT", frame.craftGroup, "RIGHT", -totalInset, 0)

    -- Share the main track's left edge and keep the budget inside its span.
    frame.budgetWidth = db.budgetMatchWidth and frame.fillWidth or math.min(db.budgetWidth, frame.fillWidth)
    frame.budget:SetSize(frame.budgetWidth, db.budgetHeight)
    Put(frame.budget, "LEFT", frame, "BOTTOMLEFT", inset + barStart, inset + lowerH / 2 + extra)
    frame.budgetTrack:ClearAllPoints()
    frame.budgetTrack:SetPoint("TOPLEFT", 1, -edge)
    frame.budgetTrack:SetPoint("BOTTOMRIGHT", -1, edge)
    frame.budgetTrench:ClearAllPoints()
    frame.budgetTrench:SetPoint("TOPLEFT", frame.budgetTrack, "TOPLEFT", -1, 1)
    frame.budgetTrench:SetPoint("BOTTOMRIGHT", frame.budgetTrack, "BOTTOMRIGHT", 1, -1)
    frame.budgetRim:ClearAllPoints()
    frame.budgetRim:SetPoint("TOPLEFT", frame.budgetTrack, "TOPLEFT", -1, 1)
    frame.budgetRim:SetPoint("TOPRIGHT", frame.budgetTrack, "TOPRIGHT", 1, 1)
    frame.budgetRim:SetHeight(1)
    Put(frame.budgetCapL, "RIGHT", frame.budgetTrack, "LEFT", -2, 0)
    Put(frame.budgetCapR, "LEFT", frame.budgetTrack, "RIGHT", 2, 0)
    frame.budgetSheen:SetHeight(math.max(1, math.floor(db.budgetHeight * 0.38)))
    frame.regenStrip:ClearAllPoints()
    frame.regenStrip:SetPoint("TOPLEFT", frame.budgetTrack, "BOTTOMLEFT", 0, -stripGap)
    frame.regenStrip:SetPoint("TOPRIGHT", frame.budgetTrack, "BOTTOMRIGHT", 0, -stripGap)
    frame.regenStrip:SetHeight(stripHeight)
    if extra == 0 then frame.regenStrip:Hide(); frame.budgetProgressBar:Show() end
    frame.count:SetWidth(timerWidth - 8)
    frame.partial:SetWidth(timerWidth - 8)
    Put(frame.count, "RIGHT", frame, "BOTTOMRIGHT", -inset - totalInset, inset + lowerH / 2 + extra)
    Put(frame.partial, "RIGHT", frame.count, "RIGHT")
    frame.countLine:SetWidth(M.Clamp(timerWidth - 16, 18, 36))
    Put(frame.countLine, "TOPRIGHT", frame.count, "BOTTOMRIGHT", 0, -2)
    UpdateBudgetBlocks()
    PositionMarker()
    UpdateBorder()
    local showBody = current ~= nil or preview == true
    local showHud = showBody and not db.blizzardBorder
    frame.main:SetShown(showBody)
    frame.craftGroup:SetShown(showBody and isCrafting)
    frame.back:SetShown(showBody)
    frame.hudBg:SetShown(showHud)
    frame.hudOverlay:SetShown(showHud)
    frame.countLine:SetShown(showBody and not hideBudget)
    if frame.trim and not showBody then frame.trim:Hide() end
end

local function ShouldSuppress(stock)
    return M.db and M.db.enabled and not (cast and cast.unavailable) and
        type(UnitCastingInfo) == "function" and not stock.isInEditMode
end

local function PackStock(...)
    return {n = select("#", ...), ...}
end

local STOCK_GLOW_KEYS = {
    "InterruptGlow", "Flash", "StandardGlow", "BorderGlow", "ChargeFlash",
    "Spark", "Wipe", "ChannelShadow", "InterruptedOverlay",
}

local function IsStockObject(obj)
    local kind = type(obj)
    return (kind == "table" or kind == "userdata") and not M.Secret(obj)
end

local function StockPartSig(stock)
    local r = M.Safe(stock.GetNumRegions, stock)
    local c = M.Safe(stock.GetNumChildren, stock)
    return (M.Number(r) and r or 0) * 1024 + (M.Number(c) and c or 0)
end

local function CollectStockParts(stock)
    local parts, animGroups, seen, seenAnim = {}, {}, {}, {}
    local skip = {}
    if IsStockObject(stock.HoldFadeOutAnim) then skip[stock.HoldFadeOutAnim] = true end
    if IsStockObject(stock.FadeOutAnim) then skip[stock.FadeOutAnim] = true end
    local function RecordAnims(obj)
        if type(obj.GetAnimationGroups) ~= "function" then return end
        local res = PackStock(pcall(obj.GetAnimationGroups, obj))
        if not res[1] then return end
        for i = 2, res.n do
            local ag = res[i]
            if IsStockObject(ag) and not skip[ag] and not seenAnim[ag] and M.Safe(ag.IsForbidden, ag) ~= true then
                seenAnim[ag] = true
                animGroups[#animGroups + 1] = ag
            end
        end
    end
    local function Walk(obj, depth)
        if not IsStockObject(obj) or seen[obj] or depth > 8 then return end
        if M.Safe(obj.IsForbidden, obj) == true then return end
        seen[obj] = true
        RecordAnims(obj)
        if obj ~= stock and type(obj.SetAlpha) == "function" then
            parts[#parts + 1] = obj
        end
        if type(obj.GetStatusBarTexture) == "function" then
            Walk(M.Safe(obj.GetStatusBarTexture, obj), depth + 1)
        end
        if type(obj.GetRegions) == "function" then
            local res = PackStock(pcall(obj.GetRegions, obj))
            if res[1] then
                for i = 2, res.n do Walk(res[i], depth + 1) end
            end
        end
        if type(obj.GetChildren) == "function" then
            local res = PackStock(pcall(obj.GetChildren, obj))
            if res[1] then
                for i = 2, res.n do Walk(res[i], depth + 1) end
            end
        end
    end
    Walk(stock, 0)
    return parts, animGroups
end

local function HideStockGlowTextures(stock)
    for _, key in ipairs(STOCK_GLOW_KEYS) do
        local tex = stock[key]
        if IsStockObject(tex) and M.Safe(tex.IsForbidden, tex) ~= true
            and M.Safe(tex.IsObjectType, tex, "Texture") == true then
            M.Method(tex, "SetAlpha", 0)
            M.Method(tex, "SetIgnoreParentAlpha", false)
            M.Method(tex, "Hide")
        end
    end
end

local function StopStockVisualAnims(animGroups)
    if not animGroups then return end
    for i = 1, #animGroups do
        local ag = animGroups[i]
        if IsStockObject(ag) and M.Safe(ag.IsForbidden, ag) ~= true then
            if M.Safe(ag.GetScript, ag, "OnStop") == nil and M.Safe(ag.IsPlaying, ag) == true then
                M.Method(ag, "Stop")
            end
        end
    end
end

local function SetStockAlpha(stock, value)
    writingAlpha = true
    M.Method(stock, "SetAlpha", value)
    writingAlpha = false
end

-- Pure C-side zero-taint suppression for PlayerCastingBarFrame /
-- OverlayPlayerCastingBarFrame. Never call :Hide(), :Show(), :UpdateShownState(),
-- or :StopInterruptAnims(): PlayerCastingBarFrame is an Edit Mode /
-- UIParentBottomManagedFrameContainer child, so hiding it taints
-- EditModeManagerFrame:UpdateBottomActionBarPositions() and blocks action bars.
local function ApplyStock(stock, state)
    if state.applying then return end
    state.applying = true
    state.partIgnoreAlpha = state.partIgnoreAlpha or {}
    if ShouldSuppress(stock) then
        local alpha = M.Safe(stock.GetAlpha, stock)
        if not M.Number(alpha) or alpha ~= 0 then SetStockAlpha(stock, 0) end
        local sig = StockPartSig(stock)
        if not state.parts or state.partSig ~= sig then
            state.parts, state.animGroups = CollectStockParts(stock)
            state.partSig = sig
        end
        local parts = state.parts
        for i = 1, #parts do
            local part = parts[i]
            if state.partAlpha[part] == nil then
                local a = M.Safe(part.GetAlpha, part)
                state.partAlpha[part] = M.Number(a) and a or 1
            end
            if state.partIgnoreAlpha[part] == nil and type(part.IsIgnoringParentAlpha) == "function" then
                state.partIgnoreAlpha[part] = M.Safe(part.IsIgnoringParentAlpha, part) == true
            end
            if type(part.SetIgnoreParentAlpha) == "function" and M.Safe(part.IsIgnoringParentAlpha, part) == true then
                M.Method(part, "SetIgnoreParentAlpha", false)
            end
            local pa = M.Safe(part.GetAlpha, part)
            if not M.Number(pa) or pa ~= 0 then
                M.Method(part, "SetAlpha", 0)
            end
        end
        HideStockGlowTextures(stock)
        StopStockVisualAnims(state.animGroups)
        state.suppressed = true
    elseif state.suppressed then
        state.suppressed = nil
        state.parts, state.animGroups, state.partSig = nil, nil, nil
        SetStockAlpha(stock, state.alpha or 1)
        for part, origAlpha in pairs(state.partAlpha) do
            if not M.Secret(part) and M.Safe(part.IsForbidden, part) ~= true then
                M.Method(part, "SetAlpha", origAlpha or 1)
            end
        end
        for part, origIgnore in pairs(state.partIgnoreAlpha) do
            if not M.Secret(part) and M.Safe(part.IsForbidden, part) ~= true then
                M.Method(part, "SetIgnoreParentAlpha", origIgnore == true)
            end
        end
        state.partAlpha = {}
        state.partIgnoreAlpha = {}
    end
    state.applying = nil
end

local function HookStock(stock)
    if not stock or stocks[stock] or type(hooksecurefunc) ~= "function" then return end
    if M.Safe(stock.IsForbidden, stock) then return end
    local alpha = M.Safe(stock.GetAlpha, stock)
    local state = {alpha = M.Number(alpha) and alpha or 1, partAlpha = {}, partIgnoreAlpha = {}}
    stocks[stock] = state
    local function Refresh() ApplyStock(stock, state) end
    M.Method(stock, "HookScript", "OnShow", Refresh)
    for _, name in ipairs({"UpdateShownState", "PlayFadeAnim", "PlayFinishAnim", "PlayInterruptAnims"}) do
        if type(stock[name]) == "function" then pcall(hooksecurefunc, stock, name, Refresh) end
    end
    pcall(hooksecurefunc, stock, "SetAlpha", function(_, value)
        if writingAlpha then return end
        if M.Number(value) then state.alpha = value end
        ApplyStock(stock, state)
    end)
end

local function UpdateStock()
    HookStock(PlayerCastingBarFrame or CastingBarFrame)
    HookStock(OverlayPlayerCastingBarFrame)
    for stock, state in pairs(stocks) do ApplyStock(stock, state) end
end

local function EnsureStockSuppressed()
    for stock, state in pairs(stocks) do
        if ShouldSuppress(stock) then
            local alpha = M.Safe(stock.GetAlpha, stock)
            if not state.suppressed or not M.Number(alpha) or alpha ~= 0 then
                ApplyStock(stock, state)
            end
        elseif state.suppressed then
            ApplyStock(stock, state)
        end
    end
end

local baseTint
local function PaintCastColor(current)
    local r, g, b
    local nonCombat = current and (current.layout == "centered" or current.layout == "crafting" or current.utility)
    if nonCombat and M.db.globalColorCentered then
        r, g, b = ReadThemeRGB()
    elseif M.db.spellColor and current then
        r, g, b = M.SpellColor(current)
    end
    M.tint = r and {r, g, b} or baseTint
    if not finishing or finishing.result == "complete" then
        frame.bar:SetStatusBarColor(unpack(M.tint))
        if frame.craftBar then frame.craftBar:SetStatusBarColor(unpack(M.tint)) end
    end
    frame.nativeBar:SetStatusBarColor(unpack(M.tint))
    PaintEndGlow(unpack(M.tint))
end
UI.OnTheme(function()
    if frame and M.db and M.db.globalColorCentered and baseTint then
        PaintCastColor(cast or (finishing and finishing.cast) or (preview and M.previewCast))
    end
end)

function M.RefreshColors()
    if not frame then return end
    M.RefreshHUDTheme()
    UpdateBarTexture()
    if frame.scanner:IsShown() then frame.scanner:RefreshColors() end
    if frame.backgroundBar ~= M.db.backgroundBar then
        frame.backgroundBar=M.db.backgroundBar
        local r,g,b=M.HexRGB(M.db.backgroundBar)
        frame.track:SetColorTexture(r,g,b)
        if frame.craftTrack then frame.craftTrack:SetColorTexture(r,g,b) end
        frame.budgetTrack:SetColorTexture(r,g,b)
        frame.regenTrack:SetColorTexture(r,g,b)
    end
    baseTint = {M.CastColor()}
    PaintCastColor(cast or (finishing and finishing.cast) or (preview and M.previewCast))
end

local function PaintBudget(result, scanning)
    if scanning then
        frame.budgetCapacity = lastCapacity
        frame.scanner.blockCount = FitsBlocks(lastCapacity, frame.budgetWidth - 2, M.db.dividerWidth) and lastCapacity or nil
        UpdateBudgetBlocks()
    end
    frame.scanner:SetShown(not not scanning)
    frame.budgetBar:SetShown(not scanning)
    if scanning then
        frame.budgetProgressBar:Hide()
        frame.regenStrip:Hide()
        frame.count:SetText(M.db.hideFree and "" or "F")
        frame.count:SetAlpha(1)
        frame.partial:SetAlpha(0)
        return
    end
    if result and result.free and M.db.hideFree then result = nil; frame.count:SetText("")
    elseif not result then frame.count:SetText("—")
    elseif result.free then frame.count:SetText("F")
    elseif result.text then frame.count:SetText(result.text)
    elseif not M.Method(frame.count, "SetFormattedText", "%.0f", result.value) then
        frame.count:SetText("—")
    end
    frame.count:SetAlpha(1)
    frame.partial:SetAlpha(0)
    if result and M.Present(result.partial) and M.Present(result.partialAlpha) and M.Present(result.wholeAlpha) then
        local format = M.db.percent and "%.0f%%" or "%.1f"
        if M.Method(frame.partial, "SetFormattedText", format, result.partial)
            and M.Method(frame.partial, "SetAlpha", result.partialAlpha) then
            if not M.Method(frame.count, "SetAlpha", result.wholeAlpha) then frame.partial:SetAlpha(0) end
        end
    end
    frame.budgetBar:SetMinMaxValues(0, result and result.capacity or 1)
    frame.budgetProgressBar:SetMinMaxValues(0, result and result.capacity or 1)
    local fill = result and (M.Present(result.fill) and result.fill or result.value) or 0
    local whole = result and (M.Present(result.wholeFill) and result.wholeFill or result.value) or 0
    local separate = M.SeparateBudgetProgress() and result and M.Present(result.nextFill) and
        FitsBlocks(result.capacity, frame.budgetWidth - 2, M.db.dividerWidth)
    frame.budgetProgressBar:SetShown(not separate)
    frame.regenStrip:SetShown(not not separate)
    if separate then
        if not M.Method(frame.regenStrip, "SetValue", result.nextFill) then frame.regenStrip:SetValue(0) end
        frame.regenStrip:SetStatusBarColor(M.HexRGB(M.db.progressColor))
    end
    -- Draw progress underneath the completed casts. Native bars clip both
    -- values, so only the fractional next cast remains visible in grey.
    -- Hidden resource values go straight to the native setters, never math.
    if not M.Method(frame.budgetProgressBar, "SetValue", fill) then frame.budgetProgressBar:SetValue(0) end
    if not M.Method(frame.budgetBar, "SetValue", whole) then frame.budgetBar:SetValue(0) end
    frame.budgetProgressBar:SetStatusBarColor(M.HexRGB(M.db.progressColor))
    local color = M.tint
    if M.db.powerColor then
        local r, g, b = M.BudgetColor(result and result.powerType)
        if r then color = {r, g, b} end
    end
    frame.budgetBar:SetStatusBarColor(unpack(color))
    frame.budgetCapacity = result and result.capacity or nil
    UpdateBudgetBlocks()
end

local function RememberCapacity(spell, result, latest)
    if not spell then return end
    if result and result.paid and M.Number(result.capacity) then spellCapacity[spell] = result.capacity end
    if latest or lastSpell == spell then
        lastSpell, lastCapacity = spell, spellCapacity[spell] or lastCapacity
    end
end

-- Seed previously observed ranks once, while their regular costs are usually
-- readable. Generic "Channeling" history can contain several distinct ranks.
local function SeedCapacities()
    local _, class = M.Read(UnitClass, "player")
    if not M.Secret(class) and class == "MAGE" and M.PlayerKnows then
        for id in pairs(missilesRanks) do
            if (not missilesRank or id > missilesRank) and M.PlayerKnows(id) then missilesRank = id end
        end
        if missilesRank then SampleBarrage(missilesRank) end
    end
    local newest = -1
    for _, row in pairs(M.db.castHistory.entries) do
        if (row.mode or row.automatic) == "normal" then
            for id in pairs(row.spellIDs) do
                spellCapacity[id] = M.PaidCapacity(id)
                if missilesRanks[id] and (not missilesRank or id > missilesRank) then missilesRank = id end
            end
            if row.last > newest and spellCapacity[row.spell] then
                newest, lastSpell, lastCapacity = row.last, row.spell, spellCapacity[row.spell]
            end
        end
    end
end

local function RefreshBudget(state, current, now)
    if not current.utility and now >= (state.nextBudget or 0) then
        local result = M.Budget(current.spell)
        if not result and current.spell and not state.checkedCapacity then
            spellCapacity[current.spell] = M.PaidCapacity(current.spell) or spellCapacity[current.spell]
            state.checkedCapacity = true
        end
        RememberCapacity(current.spell, result, current == cast)
        -- A previously paid rank turning free is also observable when the
        -- client withholds the aura. Never infer this from an unknown cost.
        if current == cast and result and result.free and spellCapacity[current.spell] and not missilesRanks[current.spell] then
            current.procAtStart = true
        end
        local scanning = ClearcastingSignal() or (current == cast and (current.procAtStart or current.procActive))
        if scanning and current == cast and missilesRanks[current.spell] then probe.missilesScanner = now end
        PaintBudget(result, scanning)
        state.nextBudget = now + budgetInterval
    end
end

local function StopBinding()
    if frame.binding then M.Method(frame.binding, "Disable") end
end

local function ReadTotal(current, previous)
    local original = current.startTime
    if previous and M.Present(previous.originalStart) then original = previous.originalStart end
    if current.startTime and M.Number(original) then
        current.originalStart = original
        current.totalDuration = math.max(0, current.endTime - original)
    else
        -- Native duration objects can carry protected timestamps. Keep the
        -- first start and let the engine compute the updated total.
        pcall(function()
            local duration = M.Duration(current.kind)
            if not M.Present(duration) then return end
            if not M.Present(original) then original = duration:GetStartTime() end
            current.originalStart = original
            local span = C_DurationUtil.CreateDuration()
            span:SetTimeSpan(original, duration:GetEndTime())
            current.totalDuration = span:GetTotalDuration()
        end)
    end
    current.delayed = current.kind == "cast" and (current.delay > 0 or previous and previous.delayed) or false
end

local function ReadLiveCraftRepeat()
    local n = M.Safe(C_TradeSkillUI and C_TradeSkillUI.GetRecipeRepeatCount)
    if M.Number(n) and n >= 1 then return math.floor(n) end
    n = M.Safe(GetTradeSkillRepeatCount)
    if M.Number(n) and n >= 1 then return math.floor(n) end
end

local function CraftMatches(batch, current)
    if not batch or not current then return false end
    if batch.spell and current.spell then return batch.spell == current.spell end
    if batch.name and current.name and not M.Secret(current.name) and type(current.name) == "string" then
        return batch.name:lower() == current.name:lower()
    end
    return batch.spell == nil and batch.name == nil
end

local function RecordPendingCraft(recipeID, count, recipeName)
    if M.Secret(recipeID) then recipeID = nil end
    if M.Secret(count) then count = nil end
    local spell = M.Number(recipeID) and recipeID > 0 and math.floor(recipeID) or nil
    local qty = M.Number(count) and count >= 1 and math.floor(count) or 1
    local name = not M.Secret(recipeName) and type(recipeName) == "string" and recipeName ~= "" and recipeName or nil
    if not name and spell then
        local info = M.Safe(C_TradeSkillUI and C_TradeSkillUI.GetRecipeInfo, spell)
        if PublicTable(info) and not M.Secret(info.name) and type(info.name) == "string" and info.name ~= "" then
            name = info.name
        else
            local sn = M.Safe(C_Spell and C_Spell.GetSpellName, spell)
            if not M.Secret(sn) and type(sn) == "string" and sn ~= "" then name = sn end
        end
    end
    pendingCraft = { spell = spell, name = name, count = qty, at = GetTime() }
end

local function CompleteBatchCraft(c)
    if not c or c.batchCounted or not c.craftingBatch then return end
    local batch = c.craftingBatch
    c.batchCounted = true
    batch.completed = math.min(batch.total, (batch.completed or 0) + 1)
    local stepDur = (c.startTime and c.endTime and math.max(0, c.endTime - c.startTime)) or batch.castDuration or 0
    batch.elapsedCompleted = (batch.elapsedCompleted or 0) + stepDur
    batch.lastCompletedAt = GetTime()
end

local function EnsureCraftBatch(current)
    if not current or current.layout ~= "crafting" or current.craftingBatch then return end
    local dur = (current.startTime and current.endTime and current.endTime > current.startTime) and (current.endTime - current.startTime) or 0
    craftBatch = {
        spell = current.spell,
        name = not M.Secret(current.name) and type(current.name) == "string" and current.name or nil,
        total = 1,
        completed = 0,
        castDuration = dur,
        elapsedCompleted = 0,
        aborted = false,
    }
    current.craftingBatch = craftBatch
end

local function AttachCraftBatch(current, previousCast, sameObservation)
    if sameObservation and previousCast and previousCast.craftingBatch then
        current.craftingBatch = previousCast.craftingBatch
        current.batchCounted = previousCast.batchCounted
        if current.startTime and current.endTime and current.endTime > current.startTime then
            current.craftingBatch.castDuration = current.endTime - current.startTime
        end
        return
    end
    if previousCast and previousCast.craftingBatch and previousCast.craftingBatch == craftBatch
        and not craftBatch.aborted and CraftMatches(craftBatch, current) then
        CompleteBatchCraft(previousCast)
    end
    local dur = (current.startTime and current.endTime and current.endTime > current.startTime) and (current.endTime - current.startTime) or 0
    local now = GetTime()
    local liveRepeat = ReadLiveCraftRepeat()
    if pendingCraft and (now - pendingCraft.at) <= 3 and CraftMatches(pendingCraft, current) then
        craftBatch = {
            spell = current.spell or pendingCraft.spell,
            name = (not M.Secret(current.name) and type(current.name) == "string" and current.name) or pendingCraft.name,
            total = math.max(1, pendingCraft.count or 1, liveRepeat or 1),
            completed = 0,
            castDuration = dur,
            elapsedCompleted = 0,
            aborted = false,
        }
        pendingCraft = nil
    elseif craftBatch and not craftBatch.aborted and CraftMatches(craftBatch, current)
        and craftBatch.completed < craftBatch.total
        and (not craftBatch.lastCompletedAt or (now - craftBatch.lastCompletedAt) <= 2.0) then
        if dur > 0 then craftBatch.castDuration = dur end
        if liveRepeat and craftBatch.completed + liveRepeat > craftBatch.total then
            craftBatch.total = craftBatch.completed + liveRepeat
        end
    else
        craftBatch = {
            spell = current.spell,
            name = not M.Secret(current.name) and type(current.name) == "string" and current.name or nil,
            total = math.max(1, liveRepeat or 1),
            completed = 0,
            castDuration = dur,
            elapsedCompleted = 0,
            aborted = false,
        }
    end
    current.craftingBatch = craftBatch
end

local function FormatCraftTime(seconds, useMinutes)
    if not M.Number(seconds) then return "—" end
    seconds = math.max(0, seconds)
    if useMinutes then
        local whole = math.floor(seconds + 0.0001)
        if whole >= 3600 then
            local hr = math.floor(whole / 3600)
            local mn = math.floor((whole % 3600) / 60)
            local sc = whole % 60
            return ("%d:%02d:%02d"):format(hr, mn, sc)
        end
        local mn = math.floor(whole / 60)
        local sc = whole % 60
        return ("%d:%02d"):format(mn, sc)
    end
    return ("%.1f"):format(seconds)
end

local function PaintCraftBatch(current, now, finishResult)
    if not frame or not frame.craftBar then return end
    if not current or current.layout ~= "crafting" then
        UpdateCraftSpark(nil)
        return
    end
    EnsureCraftBatch(current)
    local batch = current.craftingBatch
    local totalCount = math.max(1, batch.total or 1)
    local doneCount = M.Clamp(batch.completed or 0, 0, totalCount)
    local batchFrac, batchElapsed, batchTotal, displayIndex
    if finishResult == "complete" then
        batchFrac = M.Clamp(doneCount / totalCount, 0, 1)
        batchElapsed = batch.elapsedCompleted or 0
        batchTotal = batchElapsed + (batch.castDuration or 0) * math.max(0, totalCount - doneCount)
        displayIndex = doneCount
    elseif finishResult then
        batchFrac = batch.lastFrac or M.Clamp(doneCount / totalCount, 0, 1)
        batchElapsed = batch.lastElapsed or (batch.elapsedCompleted or 0)
        batchTotal = batch.lastTotal or ((batch.elapsedCompleted or 0) + (batch.castDuration or 0) * math.max(1, totalCount - doneCount))
        displayIndex = batch.lastDisplayIndex or math.min(totalCount, doneCount + 1)
    else
        local stepTotal = (current.startTime and current.endTime and current.endTime > current.startTime)
            and (current.endTime - current.startTime) or (batch.castDuration or 0)
        local curElapsed = (current.startTime and stepTotal > 0) and M.Clamp(now - current.startTime, 0, stepTotal) or 0
        local curFrac = stepTotal > 0 and M.Clamp(curElapsed / stepTotal, 0, 1) or 0
        batchFrac = M.Clamp((doneCount + curFrac) / totalCount, 0, 1)
        batchElapsed = (batch.elapsedCompleted or 0) + curElapsed
        batchTotal = (batch.elapsedCompleted or 0) + stepTotal * math.max(1, totalCount - doneCount)
        displayIndex = math.min(totalCount, doneCount + 1)
        batch.lastFrac, batch.lastElapsed, batch.lastTotal, batch.lastDisplayIndex = batchFrac, batchElapsed, batchTotal, displayIndex
    end
    if not frame.craftBarRangeSet then
        frame.craftBar:SetMinMaxValues(0, 1)
        frame.craftBarRangeSet = true
    end
    frame.craftBar:SetValue(batchFrac)
    local countText = ("%d / %d"):format(displayIndex, totalCount)
    if frame.lastCraftText ~= countText then
        frame.craftText:SetText(countText)
        frame.lastCraftText = countText
    end
    local useMinutes = batchTotal >= 60
    local elapsedText = FormatCraftTime(batchElapsed, useMinutes)
    if frame.lastCraftElapsed ~= elapsedText then
        frame.craftTimeElapsed:SetText(elapsedText)
        frame.lastCraftElapsed = elapsedText
    end
    local totalText = FormatCraftTime(batchTotal, useMinutes)
    if frame.lastCraftTotal ~= totalText or frame.craftSlashTimerGap ~= frame.timerGap or frame.craftSlashNumWidth ~= frame.timerNumberWidth then
        if frame.lastCraftTotal ~= totalText then
            frame.craftTimeTotal:SetText(totalText)
            frame.lastCraftTotal = totalText
        end
        local width = M.Safe(frame.craftTimeTotal.GetStringWidth, frame.craftTimeTotal)
        if not M.Number(width) or width <= 0 then width = frame.standardTimeWidth end
        local gap = (frame.timerGap or 0) - math.min(width, frame.timerNumberWidth or width)
        Put(frame.craftTimeSlash, "CENTER", frame.craftTimeElapsed, "RIGHT", gap / 2, 0)
        frame.craftSlashTimerGap = frame.timerGap
        frame.craftSlashNumWidth = frame.timerNumberWidth
    end
    if not finishResult then
        UpdateCraftSpark(batchFrac)
    elseif finishResult == "complete" then
        UpdateCraftSpark(M.db.blizzardGlow and batchFrac > 0.006 and batchFrac or nil)
    else
        UpdateCraftSpark(nil)
    end
end

local function StopPendingCraftRepeat()
    if craftBatch and not craftBatch.aborted then
        local activeOne = (cast and cast.craftingBatch == craftBatch) and 1 or 0
        craftBatch.total = math.max(1, (craftBatch.completed or 0) + activeOne)
        if cast and cast.layout == "crafting" then
            PaintCraftBatch(cast, GetTime(), nil)
        end
    end
end

local function HookCrafting()
    if type(hooksecurefunc) ~= "function" then return end
    if C_TradeSkillUI then
        for _, method in ipairs({"CraftRecipe", "CraftSalvage", "CraftEnchant"}) do
            local fn = C_TradeSkillUI[method]
            if type(fn) == "function" and craftHooked["ts:" .. method] ~= fn then
                craftHooked["ts:" .. method] = fn
                pcall(hooksecurefunc, C_TradeSkillUI, method, function(recipeID, count)
                    RecordPendingCraft(recipeID, count)
                end)
                craftHooked["ts:" .. method] = C_TradeSkillUI[method]
            end
        end
        if type(C_TradeSkillUI.StopRecipeRepeat) == "function" and craftHooked["ts:StopRecipeRepeat"] ~= C_TradeSkillUI.StopRecipeRepeat then
            pcall(hooksecurefunc, C_TradeSkillUI, "StopRecipeRepeat", StopPendingCraftRepeat)
            craftHooked["ts:StopRecipeRepeat"] = C_TradeSkillUI.StopRecipeRepeat
        end
    end
    if type(DoTradeSkill) == "function" and craftHooked.DoTradeSkill ~= DoTradeSkill then
        pcall(hooksecurefunc, "DoTradeSkill", function(index, count)
            local link = M.Safe(GetTradeSkillRecipeLink, index)
            local recipeID = type(link) == "string" and tonumber(link:match("enchant:(%d+)")) or nil
            local name = M.Safe(GetTradeSkillInfo, index)
            RecordPendingCraft(recipeID, count, name)
        end)
        craftHooked.DoTradeSkill = DoTradeSkill
    end
    if type(StopTradeSkillRepeat) == "function" and craftHooked.StopTradeSkillRepeat ~= StopTradeSkillRepeat then
        pcall(hooksecurefunc, "StopTradeSkillRepeat", StopPendingCraftRepeat)
        craftHooked.StopTradeSkillRepeat = StopTradeSkillRepeat
    end
end

local function PaintTotal(current)
    if not (M.db.showCastTotal or (current and current.layout == "crafting")) then return end
    local total = current.totalDuration
    if not M.Present(total) or not M.Method(frame.timeTotal, "SetFormattedText", "%.1f", total) then
        frame.timeTotal:SetText("—")
    end
    local width = M.Safe(frame.timeTotal.GetStringWidth, frame.timeTotal)
    if not M.Number(width) or width <= 0 then width = frame.standardTimeWidth end
    local gap = frame.timerGap - math.min(width, frame.timerNumberWidth)
    Put(frame.timeSlash, "CENTER", frame.time, "RIGHT", gap / 2, 0)
    if current.delayed then frame.timeTotal:SetTextColor(1, .28, .28)
    else frame.timeTotal:SetTextColor(0.84, 0.88, 0.94) end
end

local function ApplyCast(current)
    StopBinding()
    frame:SetAlpha(1)
    PaintCastColor(current)
    M.Layout()
    UpdateSpark(nil)
    UpdateCraftSpark(nil)
    local resolved = M.ResolveCastIcon and M.ResolveCastIcon(current) or current.icon
    local icon = M.Present(resolved) and resolved or M.icon
    if not M.Method(frame.icon, "SetTexture", icon) then frame.icon:SetTexture(M.icon) end
    if not M.Method(frame.name, "SetText", current.name) then frame.name:SetText("Casting") end
    frame.time:SetText("—")
    PaintTotal(current)
    frame.bar:Hide()
    frame.nativeBar:Hide()
    if current.startTime then
        frame.bar:SetMinMaxValues(0, current.endTime - current.startTime)
        frame.bar:Show()
    else
        local duration = M.Duration(current.kind)
        local directions = Enum and Enum.StatusBarTimerDirection or {}
        local direction = current.kind == "channel" and (directions.RemainingTime or 1) or (directions.ElapsedTime or 0)
        if M.Present(duration) and M.Method(frame.nativeBar, "SetTimerDuration", duration, 0, direction) then
            frame.nativeBar:Show()
            UpdateSpark(nil)
            if M.Method(frame.binding, "SetDuration", duration) and M.Method(frame.binding, "Enable") then
                M.Method(frame.binding, "UpdateFontString")
            end
        else
            current.unavailable = true
        end
    end
    if current.layout == "crafting" then
        PaintCraftBatch(current, GetTime(), nil)
    end
    current.nextBudget = 0
    PositionMarker()
    UpdateStock()
    frame:SetShown(not current.unavailable)
end

-- Apply a user's override immediately if that action is currently on screen,
-- without resynchronizing the cast or adding another history occurrence.
function M.RefreshActiveCastLayout(key)
    local current = cast or (finishing and finishing.cast)
    if not current or current.historyKey ~= key then return end
    current.layout = M.CastLayout(key, current.automaticLayout or current.automaticUtility)
    current.utility = current.layout ~= "normal"
    if current.layout == "crafting" then EnsureCraftBatch(current) end
    PaintCastColor(current)
    M.Layout()
    M.DrawCastBuffs()
    PaintTotal(current)
    if current.layout == "crafting" then
        PaintCraftBatch(current, GetTime(), finishing and finishing.result or nil)
    else
        UpdateCraftSpark(nil)
    end
    if not current.utility and not current.unavailable then
        local state = finishing or current
        state.nextBudget = 0
        RefreshBudget(state, current, GetTime())
    end
end

local function TickCast(current, now)
    if current.startTime then
        local total = current.endTime - current.startTime
        local left = M.Clamp(current.endTime - now, 0, total)
        local value = current.kind == "channel" and left or total - left
        frame.bar:SetValue(value)
        UpdateSpark(total > 0 and value / total or nil)
        local display = ("%.1f"):format(left)
        if current.display ~= display then
            frame.time:SetText(display)
            current.display = display
        end
    else
        UpdateSpark(nil)
    end
    if current.layout == "crafting" then
        PaintCraftBatch(current, now, nil)
    end
    RefreshBudget(current, current, now)
end

local function Preview()
    StopBinding()
    frame:SetAlpha(1)
    M.Layout()
    PaintCastColor(M.previewCast)
    local api = C_Spell or {}
    local icon = M.db.spellColor and M.Safe(api.GetSpellTexture, M.previewCast.spell)
    local name = M.db.spellColor and M.Safe(api.GetSpellName, M.previewCast.spell)
    frame.icon:SetTexture(not M.Secret(icon) and icon or M.icon)
    frame.name:SetText(not M.Secret(name) and type(name) == "string" and name .. " (Preview)" or "Cast Bar Preview")
    frame.time:SetText("1.3")
    PaintTotal({totalDuration = 3})
    frame.nativeBar:Hide()
    frame.bar:SetMinMaxValues(0, 3)
    frame.bar:SetValue(1.7)
    frame.bar:Show()
    UpdateSpark(1.7 / 3)
    UpdateCraftSpark(nil)
    PositionMarker()
    PaintBudget({value = 4, capacity = 5, fill = M.db.budgetProgress and 4.5 or nil, nextFill = .5})
    frame:Show()
end

local function Idle()
    StopBinding()
    cast, finishing = nil, nil
    UpdateSpark(nil)
    UpdateCraftSpark(nil)
    if craftBatch and (craftBatch.aborted or craftBatch.completed >= craftBatch.total
        or not craftBatch.lastCompletedAt or (GetTime() - craftBatch.lastCompletedAt) > 1.5) then
        craftBatch = nil
    end
    M.Layout()
    nextPoll = nil
    frame:SetAlpha(1)
    UpdateStock()
    if preview then Preview()
    else frame:Hide() end
end

local finishPriority = {complete = 1, failed = 2, interrupted = 3}

local function Finish(current, result, now)
    if current.unavailable then Idle(); return end
    StopBinding()
    cast, nextPoll = nil, nil
    finishing = {cast = current, result = result, since = now}
    barrageByCost = false
    UpdateSpark(nil)
    PaintTotal(current)
    local complete = result == "complete"
    frame:SetAlpha(1)
    frame.nativeBar:Hide()
    frame.bar:SetMinMaxValues(0, 1)
    frame.bar:SetValue(complete and current.kind == "channel" and 0 or 1)
    frame.bar:Show()
    if complete then
        frame.bar:SetStatusBarColor(unpack(M.tint))
        frame.time:SetText("0.0")
        UpdateSpark(current.kind ~= "channel" and M.db.blizzardGlow and 1 or nil)
        if current.layout == "crafting" then
            CompleteBatchCraft(current)
            if frame.craftBar then frame.craftBar:SetStatusBarColor(unpack(M.tint)) end
            if current.craftingBatch and current.craftingBatch.completed < current.craftingBatch.total then
                finishing.awaitingNextCraft = true
            end
            PaintCraftBatch(current, now, "complete")
        end
    else
        frame.bar:SetStatusBarColor(.90, .22, .24)
        frame.name:SetText(result == "failed" and (FAILED or "Failed") or (INTERRUPTED or "Interrupted"))
        frame.time:SetText("—")
        UpdateSpark(nil)
        if current.layout == "crafting" then
            if current.craftingBatch then current.craftingBatch.aborted = true end
            if frame.craftBar then frame.craftBar:SetStatusBarColor(.90, .22, .24) end
            PaintCraftBatch(current, now, result)
        end
    end
    RefreshBudget(finishing, current, now)
    PositionMarker()
    UpdateStock()
    frame:Show()
end

local function TickFinish(now)
    local elapsed = math.max(0, now - finishing.since)
    local linger = finishing.awaitingNextCraft and math.max(M.db.linger, 0.45) or M.db.linger
    local fade = M.db.fade
    if elapsed >= linger + fade then
        Idle()
        return
    end
    -- Power and reagents can update after the cast-stop event. Recheck on
    -- the next frame, then keep the budget live at 10 Hz until the bar disappears.
    if elapsed > 0 then
        if not finishing.rechecked then
            finishing.rechecked = true
            finishing.nextBudget = 0
        end
        RefreshBudget(finishing, finishing.cast, now)
    end
    EnsureStockSuppressed()
    frame:SetAlpha(elapsed <= linger and 1 or 1 - (elapsed - linger) / fade)
    if finishing.result ~= "complete" then
        local flash = math.max(0, 1 - elapsed / .16)
        local r, g, b = .57 + .33 * flash, .10 + .12 * flash, .13 + .11 * flash
        frame.bar:SetStatusBarColor(r, g, b)
        if finishing.cast and finishing.cast.layout == "crafting" and frame.craftBar then
            frame.craftBar:SetStatusBarColor(r, g, b)
        end
    end
end

local function PublicID(id)
    return not M.Secret(id) and type(id) == "string" and id ~= ""
end

local function Matches(current, id, spell, barID)
    local guidKnown = current.id and PublicID(id)
    local barKnown = current.barID and M.Number(barID)
    if guidKnown or barKnown then
        return not (guidKnown and current.id ~= id) and not (barKnown and current.barID ~= barID)
    end
    return not (current.spell and M.Number(spell) and spell > 0 and current.spell ~= spell)
end

local function SameCast(current, other)
    return current.kind == other.kind and Matches(current, other.id, other.spell, other.barID)
end

-- Missile Barrage can be consumed before CHANNEL_START. Associate the observed
-- proc only with the Arcane Missiles cast that spent it.
local function BarrageChannel(current)
    if not current.startTime or not current.endTime then return end
    local haste = M.Safe(UnitSpellHaste, "player")
    if not M.Number(haste) or haste <= -100 then return end
    local normal = missilesRanks[current.spell] / (1 + haste / 100)
    -- Check the originally announced channel, before pushback or interrupts.
    if math.abs((current.endTime - current.startTime) - normal * .5) <= .05 then
        probe.barrageChannel = GetTime()
        return barrageEffect
    end
end

local function ActiveBarrage()
    if spentBarrage then return end
    for instance, buff in pairs(buffInstances) do
        if buff.id == 400589 then return buff, instance > 0 and instance or nil end
    end
    if overlays[400589] then return overlays[400589] end
    local aura = ReadClassBuff(C_UnitAuras or {}, 400589)
    if PublicTable(aura) then return barrageEffect, M.Number(aura.auraInstanceID) and aura.auraInstanceID or nil end
end

local function Sync(event, id, spell, barID, latency)
    if not M.db.enabled then return false end
    local current = M.ReadCast()
    if not current then return false end
    local start = event == "start"
    local eventMatches = Matches(current, id, spell, barID)
    local oldMatches = cast and SameCast(cast, current)
    if start and not eventMatches then return false end
    EndPreview()
    if start or not oldMatches then
        current.latency = current.kind == "cast" and (latency or M.Latency()) or nil
    else
        current.latency = cast.latency
        current.spell = current.spell or cast.spell
        current.id = current.id or cast.id
        current.barID = current.barID or cast.barID
    end
    if eventMatches then
        if PublicID(id) then current.id = current.id or id end
        if M.Number(barID) then current.barID = current.barID or barID end
        if M.Number(spell) and spell > 0 then current.spell = current.spell or spell end
    end
    ReadTotal(current, oldMatches and not start and cast or nil)
    current.pendingCraft = (pendingCraft ~= nil and (GetTime() - pendingCraft.at) <= 3 and CraftMatches(pendingCraft, current))
    current.automaticLayout = M.AutomaticLayout and M.AutomaticLayout(current)
        or ((M.CraftingAction and M.CraftingAction(current)) and "crafting"
        or ((M.UtilityAction and M.UtilityAction(current)) and "centered" or "normal"))
    current.automaticUtility = current.automaticLayout ~= "normal"
    -- A start normally marks a new occurrence. A repeated start for the
    -- same public GUID (or same bar ID and start time) is not another cast.
    local sameObservation = oldMatches and (not start or
        (current.id and cast.id and current.id == cast.id) or
        (current.barID and cast.barID and current.barID == cast.barID and
            current.startTime and current.startTime == cast.startTime))
    current.layout = M.ObserveCast(current, sameObservation and cast or nil)
    current.utility = current.layout ~= "normal"
    if current.layout == "crafting" then
        AttachCraftBatch(current, cast, sameObservation)
    elseif not sameObservation then
        craftBatch = nil
    end
    if not sameObservation then
        if missilesRanks[current.spell] then missilesRank = current.spell end
        barrageByCost = SampleBarrage()
    end
    if sameObservation then
        current.procAtStart, current.procActive = cast.procAtStart, cast.procActive
        current.displayedBarrage = cast.displayedBarrage
    else
        current.procActive = ClearcastingSignal() or M.HasClearcasting()
        -- A channel can consume the aura before CHANNEL_START. Carry the
        -- observation forward only when the sent cast can be identified.
        if sentProc and GetTime() <= sentProc.expires then
            if current.id and sentProc.id then current.procAtStart = current.id == sentProc.id
            else current.procAtStart = current.spell ~= nil and current.spell == sentProc.spell end
        end
        current.procAtStart = current.procAtStart or current.procActive
        if current.kind == "channel" and missilesRanks[current.spell] then
            local active, instance = ActiveBarrage()
            local sent = sentBarrage and sentBarrage.spell == current.spell and GetTime() <= sentBarrage.expires
                and (not sentBarrage.id or not current.id or sentBarrage.id == current.id)
            if sent or active or barrageByCost or (start and eventMatches and BarrageChannel(current)) then
                spentBarrage = {rank=current.spell, instance=sent and sentBarrage.instance or instance,
                    overlayEnded=not overlays[400589]}
                barrageByCost = false
            end
        end
        sentProc, sentBarrage = nil, nil
    end
    cast, finishing = current, nil
    if not sameObservation then ScanBuffs() end
    nextPoll = GetTime() + .25
    ApplyCast(cast)
    if not cast.unavailable then TickCast(cast, GetTime()) end
    return true
end

M.previewCast = {kind = "cast", startTime = 0, endTime = 3, latency = 120, spell = 116}
function M.TogglePreview()
    if not frame or cast then return end
    preview = not preview
    if not preview then StopDrag() end
    frame:EnableMouse(preview and not M.db.locked)
    if not cast then Idle() end
    M.DrawCastBuffs()
    if M.RefreshOptions then M.RefreshOptions() end
end

function M.IsPreview() return not not preview end

function M.ApplyOptions()
    if M.db.locked and moving then StopDrag() end
    frame:SetMovable(not M.db.locked)
    frame:EnableMouse(preview and not M.db.locked)
    M.Layout()
    if M.db.enabled and buffsNeedSync then ScanBuffs()
    else M.DrawCastBuffs() end
    M.RefreshColors()
    if not M.db.enabled then
        overlays, barrageByCost = {}, false
        spentBarrage = nil
        for instance in pairs(buffInstances) do buffInstances[instance] = nil end
        buffsNeedSync = true
        sentProc, sentBarrage = nil, nil
        procUp, procInstance = false, nil
        retry, settle = nil, nil
        Idle()
    elseif cast then
        PaintTotal(cast)
        cast.nextBudget = 0
        if not cast.unavailable then TickCast(cast, GetTime()) end
    elseif finishing then
        PaintTotal(finishing.cast)
        TickFinish(GetTime())
        if finishing then
            UpdateSpark(finishing.result == "complete" and finishing.cast.kind ~= "channel" and M.db.blizzardGlow and 1 or nil)
            if finishing.cast.layout == "crafting" then
                PaintCraftBatch(finishing.cast, GetTime(), finishing.result)
            end
        end
    elseif not Sync() then
        Idle()
    end
    UpdateStock()
    if M.RefreshOptions then M.RefreshOptions() end
end

function M.SetEnabled(enabled)
    if not M.db then return end
    M.db.enabled = not not enabled
    if enabled then procUp, procInstance = M.HasClearcasting() end
    M.ApplyOptions()
end

function M.ResetPosition()
    M.SetPosition(M.defaults.x, M.defaults.y)
end

local starts = {
    UNIT_SPELLCAST_START = true, UNIT_SPELLCAST_CHANNEL_START = true, UNIT_SPELLCAST_EMPOWER_START = true,
}
local updates = {
    UNIT_SPELLCAST_DELAYED = true, UNIT_SPELLCAST_CHANNEL_UPDATE = true, UNIT_SPELLCAST_EMPOWER_UPDATE = true,
}
local ends = {
    UNIT_SPELLCAST_STOP = "complete", UNIT_SPELLCAST_FAILED = "failed", UNIT_SPELLCAST_INTERRUPTED = "interrupted",
    UNIT_SPELLCAST_CHANNEL_STOP = "complete", UNIT_SPELLCAST_EMPOWER_STOP = "complete",
}
local colorEvents = {
    PLAYER_TALENT_UPDATE = true, PLAYER_SPECIALIZATION_CHANGED = true,
    ACTIVE_TALENT_GROUP_CHANGED = true, TRAIT_CONFIG_UPDATED = true,
    TRAIT_CONFIG_LIST_UPDATED = true, TRAIT_TREE_CHANGED = true,
    TRAIT_NODE_CHANGED = true, TRAIT_TREE_CURRENCY_INFO_UPDATED = true,
}

local function Tick()
    if not M.db.enabled then return end
    if not cast and not retry and not settle and not finishing then return end
    local now = GetTime()
    if (blastWindow and now >= blastWindow.expires) or (powerWindow and now >= powerWindow.expires) then
        if blastWindow and now >= blastWindow.expires then blastWindow = nil end
        if powerWindow and now >= powerWindow.expires then powerWindow = nil end
        M.DrawCastBuffs()
    end
    if retry then
        if now > retry.untilTime or Sync(retry.kind, retry.id, retry.spell, retry.barID, retry.latency) then retry = nil end
    end
    if settle then
        local ending = settle
        settle = nil
        if cast == ending.cast then
            local visible = M.ReadCast()
            if visible and not SameCast(cast, visible) then Sync()
            else Finish(cast, ending.result, now) end
        end
    elseif cast and nextPoll and now >= nextPoll and not retry then
        nextPoll = now + .25
        local visible = M.ReadCast()
        if not visible then Finish(cast, "complete", now)
        else
            if not SameCast(cast, visible) or cast.endTime ~= visible.endTime or (visible.spell and not cast.spell) then
                Sync()
            end
            if cast and not cast.unavailable and frame:IsShown() then
                ScanBuffs(nil, true)
                for _, slot in ipairs(buffSlots) do
                    if slot.active and slot:IsVisible() then
                        if slot.buffID == fingersID then
                            probe.visibleTime = now
                            local alpha = slot:GetEffectiveAlpha()
                            probe.alpha = M.Number(alpha) and alpha or nil
                        elseif slot.buffID == 400589 then
                            probe.barrageVisible = now
                        end
                    end
                end
            end
        end
    end
    if cast and not cast.unavailable then TickCast(cast, now) end
    if finishing then TickFinish(now) end
end

local function QueueEnd(event, id, spell, fourth, fifth, sixth)
    local result, barID = ends[event], fourth
    if event == "UNIT_SPELLCAST_INTERRUPTED" then
        barID = fifth
    elseif event == "UNIT_SPELLCAST_CHANNEL_STOP" then
        barID = fifth
        if PublicID(fourth) then result = "interrupted" end
    elseif event == "UNIT_SPELLCAST_EMPOWER_STOP" then
        barID = sixth
        if (not M.Secret(fourth) and fourth == false) or PublicID(fifth) then result = "interrupted" end
    end
    if cast and Matches(cast, id, spell, barID) then
        if retry and retry.kind ~= "start" then retry = nil end
        if not settle or settle.cast ~= cast or finishPriority[result] > finishPriority[settle.result] then
            settle = {cast = cast, result = result}
        end
    elseif not cast and finishing and Matches(finishing.cast, id, spell, barID)
        and finishPriority[result] > finishPriority[finishing.result] and GetTime() - finishing.since <= .25 then
        Finish(finishing.cast, result, GetTime())
    end
end

local function RegisterGroup(group, units)
    for event in pairs(group) do
        if units then
            if not pcall(driver.RegisterUnitEvent, driver, event, "player") then
                pcall(driver.RegisterEvent, driver, event)
            end
        else
            pcall(driver.RegisterEvent, driver, event)
        end
    end
end

driver = CreateFrame("Frame")
driver:RegisterEvent("ADDON_LOADED")
driver:RegisterEvent("PLAYER_LOGIN")
driver:RegisterEvent("PLAYER_ENTERING_WORLD")
driver:SetScript("OnEvent", function(self, event, a, b, c, d, e, f)
    if M.db and (starts[event] or event == "UNIT_SPELLCAST_SUCCEEDED") then
        if not M.Secret(a) and a ~= "player" then return end
        EndPreview()
    end
    if event == "ADDON_LOADED" then
        if a == addon then
            M.InitDB()
            NewFrame()
            Put(frame, "CENTER", UIParent, "CENTER", M.db.x, M.db.y)
            M.Layout()
            M.RefreshColors()
            RegisterGroup(starts, true)
            RegisterGroup(updates, true)
            RegisterGroup(ends, true)
            RegisterGroup({
                UNIT_SPELLCAST_SUCCEEDED = true, UNIT_SPELLCAST_SENT = true, UNIT_AURA = true,
                UNIT_POWER_FREQUENT = true, UNIT_POWER_UPDATE = true, UNIT_MAXPOWER = true, UNIT_DISPLAYPOWER = true,
            }, true)
            RegisterGroup(colorEvents)
            pcall(driver.RegisterEvent, driver, "PLAYER_REGEN_DISABLED")
            pcall(driver.RegisterEvent, driver, "PLAYER_REGEN_ENABLED")
            pcall(driver.RegisterEvent, driver, "PLAYER_DEAD")
            RegisterGroup({SPELL_ACTIVATION_OVERLAY_SHOW=true, SPELL_ACTIVATION_OVERLAY_HIDE=true})
            pcall(driver.RegisterEvent, driver, "SPELL_TEXT_UPDATE")
            pcall(driver.RegisterEvent, driver, "SPELL_UPDATE_USABLE")
            pcall(driver.RegisterEvent, driver, "SPELLS_CHANGED")
            pcall(driver.RegisterEvent, driver, "PLAYER_LEVEL_UP")
            pcall(driver.RegisterEvent, driver, "SPELL_DATA_LOAD_RESULT")
            pcall(driver.RegisterEvent, driver, "TRADE_SKILL_SHOW")
            HookCrafting()
            driver:SetScript("OnUpdate", Tick)
            UI.SyncHubTheme()
            if M.RegisterHub then M.RegisterHub() end
        elseif M.db then
            if a == "ArchmageX" then
                UI.SyncHubTheme()
                M.RefreshHUDTheme()
                if M.RegisterHub then M.RegisterHub() end
            end
            HookCrafting()
            UpdateStock()
        end
    elseif not M.db then
        return
    elseif event == "TRADE_SKILL_SHOW" then
        HookCrafting()
        if M.ReclassifyCastHistory then M.ReclassifyCastHistory() end
    elseif event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD" then
        HookCrafting()
        if M.ReclassifyCastHistory then M.ReclassifyCastHistory() end
        InvalidateSpecRoster()
        sentProc, sentBarrage = nil, nil
        spentBarrage, blastWindow, lastBlastCast, powerWindow, sentMageEffect = nil, nil, nil, nil, nil
        if not probe.nativeBuffs then SetupNativeBuffs() end
        overlays, barrageByCost = {}, false
        for instance in pairs(buffInstances) do buffInstances[instance] = nil end
        if M.db.enabled then ScanBuffs() end
        if event == "PLAYER_LOGIN" and M.db.enabled then SeedCapacities() end
        procUp, procInstance = M.HasClearcasting()
        retry, settle, finishing = nil, nil, nil
        UI.SyncHubTheme()
        M.RefreshColors()
        if not Sync() then Idle() end
        if M.RegisterHub then M.RegisterHub() end
    elseif event == "PLAYER_DEAD" then
        blastWindow, lastBlastCast, powerWindow, sentMageEffect = nil, nil, nil, nil
        if M.db.enabled then ScanBuffs() end
    elseif event == "PLAYER_REGEN_DISABLED" then
        if M.db.enabled then M.DrawCastBuffs() end
    elseif event == "PLAYER_REGEN_ENABLED" then
        InvalidateSpecRoster()
        if not probe.nativeBuffs then SetupNativeBuffs() end
        if M.db.enabled then ScanBuffs() end
    elseif event == "SPELL_ACTIVATION_OVERLAY_SHOW" or event == "SPELL_ACTIVATION_OVERLAY_HIDE" then
        if M.db.enabled then ActivationOverlay(event, a) end
    elseif event == "SPELL_DATA_LOAD_RESULT" then
        if rosterIncomplete then
            InvalidateSpecRoster()
            if M.db.enabled then M.DrawCastBuffs() end
        end
    elseif colorEvents[event] or event == "SPELLS_CHANGED" or event == "PLAYER_LEVEL_UP" then
        InvalidateSpecRoster()
        if colorEvents[event] then M.RefreshColors() end
        if M.db.enabled then M.DrawCastBuffs() end
        if not cast and not finishing and preview then Preview() end
    elseif event == "SPELL_TEXT_UPDATE" then
        if M.db.spellColor and cast and not cast.unavailable and M.Number(a) and a == cast.spell then
            PaintCastColor(cast)
            cast.nextBudget = 0
        end
    elseif event == "SPELL_UPDATE_USABLE" then
        if M.db.enabled then
            if cast and not cast.utility and not cast.unavailable then cast.nextBudget = 0
            elseif finishing and finishing.cast and not finishing.cast.utility then finishing.nextBudget = 0 end
        end
    elseif M.db.enabled then
        if not M.Secret(a) and a ~= "player" then return end
        if event == "UNIT_POWER_FREQUENT" or event == "UNIT_POWER_UPDATE"
            or event == "UNIT_MAXPOWER" or event == "UNIT_DISPLAYPOWER" then
            if cast and not cast.utility and not cast.unavailable then cast.nextBudget = 0
            elseif finishing and finishing.cast and not finishing.cast.utility then finishing.nextBudget = 0 end
        elseif event == "UNIT_SPELLCAST_SENT" then
            sentProc, sentBarrage, sentMageEffect = nil, nil, nil
            if PublicID(c) and M.Number(d) and (blastRanks[d] or d == 12042) then sentMageEffect = {id=c, spell=d} end
            if M.Number(d) and missilesRanks[d] and not M.Secret(a) and a == "player" then
                missilesRank = d
                local buff, instance = ActiveBarrage()
                if buff or SampleBarrage(d) then
                    sentBarrage = {spell=d, id=PublicID(c) and c or nil, instance=instance, expires=GetTime()+2}
                end
            end
            if not M.Secret(a) and a == "player" and (ClearcastingSignal() or M.HasClearcasting()) then
                sentProc = {id = PublicID(c) and c or nil, spell = M.Number(d) and d or nil, expires = GetTime() + 2}
            end
        elseif event == "UNIT_AURA" then
            if M.Secret(a) then ScanBuffs() else UpdateBuffs(b) end
            procUp, procInstance = M.ClearcastingUpdate(b, procUp, procInstance)
            if cast and not cast.utility and not cast.unavailable and cast.procActive ~= procUp then
                cast.procActive = procUp
                cast.nextBudget = 0
            elseif finishing then finishing.nextBudget = 0 end
        elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
            local spell = M.Number(c) and c > 0 and c or nil
            if not spell and PublicID(b) then
                if sentMageEffect and sentMageEffect.id == b then spell = sentMageEffect.spell
                elseif cast and cast.id == b then spell = cast.spell end
            end
            if cast and cast.layout == "crafting" and Matches(cast, b, spell, nil) then
                CompleteBatchCraft(cast)
            end
            if not spell then return end
            if not M.Secret(a) and a == "player" then
                if blastRanks[spell] then RecordBlast(b)
                elseif spell == 12042 then
                    powerWindow = {id=spell, count=0, expires=GetTime()+15}
                    M.DrawCastBuffs()
                end
            end
            if cast and not cast.utility and not cast.unavailable then cast.nextBudget = 0
            elseif finishing and finishing.cast and not finishing.cast.utility then finishing.nextBudget = 0 end
            if not cast then RememberCapacity(spell, M.Budget(spell), true) end
        elseif starts[event] or updates[event] then
            if updates[event] and (settle or finishing) then return end
            local kind = starts[event] and "start" or "update"
            local latency = event == "UNIT_SPELLCAST_START" and M.Latency() or nil
            if starts[event] then settle = nil end
            if Sync(kind, b, c, d, latency) then retry = nil
            else retry = {kind = kind, id = b, spell = c, barID = d, latency = latency, untilTime = GetTime() + .20} end
        elseif ends[event] then
            -- Let STOP and FAILED/INTERRUPTED settle together before drawing.
            QueueEnd(event, b, c, d, e, f)
        end
    end
end)
