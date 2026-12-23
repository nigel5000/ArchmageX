local _, _AMX = ...; local O = _AMX and _AMX.Module and _AMX.Module("OwnedItems") or _AMX
local ITEM_W, TOTAL_W, CHAR_W, ROW_H = 270, 120, 140, 30
local GOLD_H, HEADER_H = 34, 74
local FROZEN_W = ITEM_W + TOTAL_W
local SCROLL_W, PAD_X, FOOTER_H = 8, 16, 36
local FONT_PATH = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
local WHITE = "Interface\\Buttons\\WHITE8X8"
local unpack = unpack or table.unpack
local ceil, floor, min, max = math.ceil, math.floor, math.min, math.max
local window, refreshQueued

-- SpaceX / Tesla Roadster Flight Deck palette + live ArchmageX Spec Theme sync.
local DEFAULT_ACCENT = { r = 0.910, g = 0.129, b = 0.153 }
local C = {
    black        = { 0.000, 0.000, 0.000, 1.00 },
    hull         = { 0.028, 0.032, 0.041, 1.00 },
    chrome       = { 0.048, 0.054, 0.068, 1.00 },
    subChrome    = { 0.036, 0.041, 0.052, 0.98 },
    well         = { 0.018, 0.021, 0.028, 0.98 },
    rowOdd       = { 0.042, 0.047, 0.058, 0.96 },
    rowEven      = { 0.058, 0.064, 0.078, 0.96 },
    rowHover     = { 0.095, 0.084, 0.100, 0.99 },
    rowIsolated  = { 0.086, 0.064, 0.076, 0.98 },
    headerHover  = { 0.072, 0.080, 0.098, 1.00 },
    headerSorted = { 0.082, 0.066, 0.078, 1.00 },
    border       = { 0.188, 0.206, 0.244, 0.96 },
    hairline     = { 0.118, 0.130, 0.158, 0.90 },
    rowRule      = { 0.088, 0.098, 0.120, 0.65 },
    colRule      = { 0.108, 0.120, 0.146, 0.55 },
    accent       = { 0.910, 0.129, 0.153, 1.00 },
    accentBright = { 1.000, 0.294, 0.318, 1.00 },
    accentSoft   = { 0.786, 0.146, 0.165, 0.92 },
    accentDim    = { 0.546, 0.095, 0.115, 0.82 },
    accentPill   = { 0.165, 0.051, 0.063, 1.00 },
    accentBtn    = { 0.235, 0.063, 0.078, 1.00 },
    accentBtnHov = { 0.365, 0.090, 0.110, 1.00 },
    accentBtnDn  = { 0.157, 0.043, 0.055, 1.00 },
    btn          = { 0.098, 0.106, 0.128, 1.00 },
    btnHover     = { 0.160, 0.142, 0.162, 1.00 },
    btnDown      = { 0.064, 0.069, 0.084, 1.00 },
    closeHover   = { 0.720, 0.110, 0.140, 1.00 },
    closeBorder  = { 1.000, 0.320, 0.350, 1.00 },
    text         = { 0.945, 0.957, 0.973, 1.00 },
    muted        = { 0.600, 0.635, 0.695, 1.00 },
    dim          = { 0.420, 0.452, 0.512, 1.00 },
    zeroCount    = { 0.420, 0.455, 0.520, 1.00 },
    sheen        = { 1.000, 1.000, 1.000, 0.05 },
    thumbScroll  = { 0.820, 0.165, 0.192, 0.70 },
    thumbScrollH = { 1.000, 0.294, 0.318, 0.95 },
    goldBg       = { 0.072, 0.062, 0.034, 0.98 },
    goldRule     = { 0.420, 0.340, 0.140, 0.85 },
    goldAccent   = { 0.920, 0.760, 0.240, 1.00 },
    goldRim      = { 0.580, 0.460, 0.180, 0.95 },
    goldText     = { 0.960, 0.840, 0.420, 1.00 },
    amber        = { 1.000, 0.880, 0.250, 1.00 },
}

local UI = { C = C }
O.UI = UI
local themeHooks = {}

function UI.OnTheme(fn)
    if type(fn) ~= "function" then return end
    for _, existing in ipairs(themeHooks) do
        if existing == fn then return end
    end
    themeHooks[#themeHooks + 1] = fn
end

local function Clamp01(v) return max(0, min(1, v or 0)) end
local function SetRGBA(dst, r, g, b, a)
    dst[1], dst[2], dst[3], dst[4] = Clamp01(r), Clamp01(g), Clamp01(b), a or 1
end

local function ReadThemeRGB()
    local hub = _G.ArchmageX
    if hub and type(hub.GetActiveTheme) == "function" then
        local ok, theme = pcall(hub.GetActiveTheme, hub)
        if ok and type(theme) == "table" and O.Number(theme.r) and O.Number(theme.g) and O.Number(theme.b) then
            return theme.r, theme.g, theme.b
        end
    end
    return DEFAULT_ACCENT.r, DEFAULT_ACCENT.g, DEFAULT_ACCENT.b
end

function O.RefreshTheme()
    local r, g, b = ReadThemeRGB()
    local br, bg, bb = min(1, r * 1.12 + 0.16), min(1, g * 1.12 + 0.16), min(1, b * 1.12 + 0.16)
    SetRGBA(C.accent,       r, g, b, 1.00)
    SetRGBA(C.accentBright, br, bg, bb, 1.00)
    SetRGBA(C.accentSoft,   r * 0.84 + 0.04, g * 0.84 + 0.04, b * 0.84 + 0.04, 0.92)
    SetRGBA(C.accentDim,    r * 0.60, g * 0.60, b * 0.60, 0.82)
    SetRGBA(C.accentPill,   0.030 + r * 0.155, 0.030 + g * 0.155, 0.040 + b * 0.155, 1.00)
    SetRGBA(C.accentBtn,    0.030 + r * 0.225, 0.030 + g * 0.225, 0.040 + b * 0.225, 1.00)
    SetRGBA(C.accentBtnHov, 0.040 + r * 0.355, 0.040 + g * 0.355, 0.050 + b * 0.355, 1.00)
    SetRGBA(C.accentBtnDn,  0.020 + r * 0.150, 0.020 + g * 0.150, 0.030 + b * 0.150, 1.00)
    SetRGBA(C.rowHover,     0.062 + r * 0.048, 0.068 + g * 0.040, 0.082 + b * 0.044, 0.99)
    SetRGBA(C.rowIsolated,  0.048 + r * 0.058, 0.054 + g * 0.046, 0.068 + b * 0.050, 0.98)
    SetRGBA(C.headerSorted, 0.052 + r * 0.042, 0.058 + g * 0.036, 0.072 + b * 0.040, 1.00)
    SetRGBA(C.btnHover,     0.110 + r * 0.055, 0.116 + g * 0.048, 0.134 + b * 0.050, 1.00)
    SetRGBA(C.thumbScroll,  r * 0.85 + 0.05, g * 0.85 + 0.05, b * 0.85 + 0.05, 0.70)
    SetRGBA(C.thumbScrollH, br, bg, bb, 0.95)
    for _, fn in ipairs(themeHooks) do pcall(fn) end
end

function O.SyncTheme()
    local hub = _G.ArchmageX
    if not O._themeCb then
        O._themeCb = function() O.RefreshTheme() end
    end
    if hub and type(hub.OnThemeChange) == "function" then
        pcall(hub.OnThemeChange, hub, O._themeCb)
    end
    O.RefreshTheme()
end

function UI.Snap(tex)
    if tex.SetSnapToPixelGrid then tex:SetSnapToPixelGrid(true) end
    if tex.SetTexelSnappingBias then tex:SetTexelSnappingBias(0) end
    return tex
end

function UI.Fill(parent, layer, color, sublevel)
    local tex = UI.Snap(parent:CreateTexture(nil, layer or "BACKGROUND", nil, sublevel))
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
    return edges
end

function UI.Level(target, base, offset)
    if target and target.SetFrameLevel then
        local root = type(base) == "number" and base or (O.Call(base and base.GetFrameLevel, base) or 1)
        pcall(target.SetFrameLevel, target, root + (offset or 0))
    end
    return target
end

function UI.CornerTicks(target, color, lenH, lenV, thickness, inset, levelOffset)
    local overlay = CreateFrame("Frame", nil, target)
    overlay:SetAllPoints(target)
    overlay:EnableMouse(false)
    UI.Level(overlay, target, levelOffset or 6)
    local lh, lv, t, i = lenH or 9, lenV or 7, thickness or 1, inset or 2
    local corners = {
        { "TOPLEFT",     i, -i },
        { "TOPRIGHT",   -i, -i },
        { "BOTTOMLEFT",  i,  i },
        { "BOTTOMRIGHT", -i, i },
    }
    local parts = {}
    for _, spec in ipairs(corners) do
        local pt, ox, oy = spec[1], spec[2], spec[3]
        local h = UI.Fill(overlay, "OVERLAY", color)
        h:SetPoint(pt, overlay, pt, ox, oy)
        h:SetSize(lh, t)
        local v = UI.Fill(overlay, "OVERLAY", color)
        v:SetPoint(pt, overlay, pt, ox, oy)
        v:SetSize(t, lv)
        parts[#parts + 1] = h
        parts[#parts + 1] = v
    end
    function overlay:SetColor(c)
        local r, g, b, a = unpack(c)
        for _, tex in ipairs(parts) do tex:SetColorTexture(r, g, b, a) end
    end
    return overlay
end

function UI.Font(parent, size, color, justify, wrap)
    local text = parent:CreateFontString(nil, "OVERLAY")
    text:SetFont(FONT_PATH, size or 11, "")
    text:SetJustifyH(justify or "LEFT")
    text:SetWordWrap(wrap == true)
    text:SetTextColor(unpack(color or C.text))
    if text.SetShadowOffset then text:SetShadowOffset(1, -1) end
    if text.SetShadowColor then text:SetShadowColor(0, 0, 0, 0.85) end
    return text
end

function UI.AlloyButton(parent, labelText, width, height, click, style)
    local btn = CreateFrame("Button", nil, parent)
    btn:SetSize(width, height or 24)
    btn:EnableMouse(true)
    local isAccent = style == "accent"
    local bg = UI.Fill(btn, "BACKGROUND", isAccent and C.accentBtn or C.btn)
    bg:SetAllPoints()
    local sheen = UI.Fill(btn, "BORDER", C.sheen)
    sheen:SetPoint("TOPLEFT", btn, "TOPLEFT", 1, -1)
    sheen:SetPoint("TOPRIGHT", btn, "TOPRIGHT", -1, -1)
    sheen:SetHeight(1)
    local border = UI.Border(btn, isAccent and C.accentSoft or C.border, 1, "BORDER", 0)
    local text = UI.Font(btn, 10.5, C.text, "CENTER")
    text:SetPoint("LEFT", btn, "LEFT", 6, 0)
    text:SetPoint("RIGHT", btn, "RIGHT", -6, 0)
    text:SetText(labelText or "")
    btn.bg, btn.border, btn.text = bg, border, text
    local hovered, highlighted = false, false
    local function Paint()
        if isAccent then
            bg:SetColorTexture(unpack(hovered and C.accentBtnHov or C.accentBtn))
            border:SetColor(hovered and C.accentBright or C.accentSoft)
            text:SetTextColor(1, 1, 1, 1)
        else
            bg:SetColorTexture(unpack(hovered and C.btnHover or C.btn))
            border:SetColor(hovered and C.accentSoft or (highlighted and C.accentDim or C.border))
            text:SetTextColor(unpack(C.text))
        end
    end
    function btn:SetText(value) text:SetText(value) end
    function btn:SetAccent(flag) isAccent = flag == true; Paint() end
    function btn:SetHighlightBorder(flag) highlighted = flag == true; Paint() end
    btn:SetScript("OnEnter", function(self)
        hovered = true; Paint()
        if self._enterTip then self:_enterTip() end
    end)
    btn:SetScript("OnLeave", function(self)
        hovered = false; Paint()
        if self._leaveTip then self:_leaveTip() end
    end)
    btn:SetScript("OnMouseDown", function() bg:SetColorTexture(unpack(isAccent and C.accentBtnDn or C.btnDown)) end)
    btn:SetScript("OnMouseUp", Paint)
    btn:SetScript("OnClick", click)
    UI.OnTheme(Paint)
    Paint()
    return btn
end

function UI.CloseButton(parent, size, click)
    local s = size or 22
    local btn = CreateFrame("Button", nil, parent)
    btn:SetSize(s, s)
    btn:EnableMouse(true)
    local bg = UI.Fill(btn, "BACKGROUND", C.btn)
    bg:SetAllPoints()
    local border = UI.Border(btn, C.border, 1, "BORDER", 0)
    local glyph = UI.Font(btn, 12, C.text, "CENTER")
    glyph:SetPoint("CENTER", btn, "CENTER", 0, 1)
    glyph:SetText("x")
    local hovered = false
    local function Paint(pressed)
        bg:SetColorTexture(unpack(pressed and C.btnDown or (hovered and C.closeHover or C.btn)))
        border:SetColor(hovered and C.closeBorder or C.border)
        glyph:SetTextColor(unpack(hovered and { 1, 1, 1, 1 } or C.text))
    end
    btn:SetScript("OnEnter", function() hovered = true; Paint(false) end)
    btn:SetScript("OnLeave", function() hovered = false; Paint(false) end)
    btn:SetScript("OnMouseDown", function() Paint(true) end)
    btn:SetScript("OnMouseUp", function() Paint(false) end)
    btn:SetScript("OnClick", click)
    UI.OnTheme(function() Paint(false) end)
    Paint(false)
    return btn
end

function UI.ScrollBar(parent, orientation, width, height, changed)
    local isHoriz = orientation == "HORIZONTAL"
    local bar = CreateFrame("Frame", nil, parent)
    bar:SetSize(width, height)
    bar:EnableMouse(true)
    bar.orientation = orientation
    bar.bg = UI.Fill(bar, "BACKGROUND", C.well)
    bar.bg:SetAllPoints()
    bar.border = UI.Border(bar, C.hairline, 1, "BORDER", 0)

    local thumb = CreateFrame("Button", nil, bar)
    thumb:EnableMouse(true)
    UI.Level(thumb, bar, 1)
    thumb.fill = UI.Fill(thumb, "OVERLAY", C.thumbScroll)
    thumb.fill:SetAllPoints()
    bar.thumb = thumb

    local minVal, maxVal, curVal, stepVal = 0, 0, 0, 1
    local thumbLen = isHoriz and 28 or 36
    local thumbOffset = 0
    local onValueChanged = changed
    local dragging = false
    local dragStartAxis, dragStartOffset = 0, 0
    bar.hovered = false
    thumb.hovered = false
    bar.thumbOffset = 0

    local function BarSpan()
        local span = isHoriz and (O.Call(bar.GetWidth, bar) or width) or (O.Call(bar.GetHeight, bar) or height)
        return max(30, span or 30)
    end
    local function BarCross()
        local cross = isHoriz and (O.Call(bar.GetHeight, bar) or height) or (O.Call(bar.GetWidth, bar) or width)
        return max(4, (cross or 8) - 2)
    end
    local function InnerSpan()
        return max(28, BarSpan() - 2)
    end
    local function Travel()
        return max(0, InnerSpan() - thumbLen)
    end

    local function Paint()
        local lit = bar.hovered or thumb.hovered or dragging
        thumb.fill:SetColorTexture(unpack(lit and C.thumbScrollH or C.thumbScroll))
        bar.border:SetColor(lit and C.border or C.hairline)
    end

    local function PositionThumb()
        local inner = InnerSpan()
        local cross = BarCross()
        local clampedLen = max(26, min(inner, thumbLen))
        thumbLen = clampedLen
        local travel = max(0, inner - clampedLen)
        local range = maxVal - minVal
        local frac = (range > 0) and ((curVal - minVal) / range) or 0
        thumbOffset = floor(max(0, min(1, frac)) * travel + 0.5)
        bar.thumbOffset = thumbOffset
        thumb:ClearAllPoints()
        if isHoriz then
            thumb:SetSize(clampedLen, cross)
            thumb:SetPoint("LEFT", bar, "LEFT", 1 + thumbOffset, 0)
        else
            thumb:SetSize(cross, clampedLen)
            thumb:SetPoint("TOP", bar, "TOP", 0, -(1 + thumbOffset))
        end
    end

    local function CursorPos()
        if type(GetCursorPosition) ~= "function" then return 0, 0 end
        local cx, cy = GetCursorPosition()
        local scale = O.Call(bar.GetEffectiveScale, bar)
        if not O.Number(scale) or scale <= 0 then scale = 1 end
        return (cx or 0) / scale, (cy or 0) / scale
    end

    local function StopDrag()
        if not dragging then return end
        dragging = false
        bar:SetScript("OnUpdate", nil)
        Paint()
    end

    local function BeginDrag(startAxis, startOffset)
        if maxVal <= minVal or Travel() <= 0 then return end
        dragging = true
        dragStartAxis = startAxis
        dragStartOffset = startOffset
        Paint()
        bar:SetScript("OnUpdate", function()
            if type(IsMouseButtonDown) == "function" and not IsMouseButtonDown("LeftButton") then
                StopDrag()
                return
            end
            local travel = Travel()
            local range = maxVal - minVal
            if travel <= 0 or range <= 0 then
                StopDrag()
                return
            end
            local cx, cy = CursorPos()
            local delta = isHoriz and (cx - dragStartAxis) or (dragStartAxis - cy)
            local nextOffset = max(0, min(travel, dragStartOffset + delta))
            bar:SetValue(minVal + (nextOffset / travel) * range)
        end)
    end

    function bar:SetOrientation(o) bar.orientation = o end
    function bar:GetThumbTexture() return thumb.fill end
    function bar:SetValueStep(s) if O.Number(s) and s >= 0 then stepVal = s end end
    function bar:SetObeyStepOnDrag() end
    function bar:GetMinMaxValues() return minVal, maxVal end
    function bar:GetValue() return curVal end

    function bar:SetMinMaxValues(lo, hi)
        minVal = O.Number(lo) and lo or 0
        maxVal = O.Number(hi) and max(minVal, hi) or minVal
        if curVal < minVal then curVal = minVal
        elseif curVal > maxVal then curVal = maxVal end
        PositionThumb()
    end

    function bar:SetValue(v)
        local nextVal = O.Number(v) and v or minVal
        nextVal = max(minVal, min(maxVal, nextVal))
        if stepVal and stepVal > 0 then
            nextVal = minVal + floor((nextVal - minVal) / stepVal + 0.5) * stepVal
            nextVal = max(minVal, min(maxVal, nextVal))
        end
        local prev = curVal
        curVal = nextVal
        PositionThumb()
        if prev ~= curVal and type(onValueChanged) == "function" then
            onValueChanged(bar, curVal)
        end
    end

    function bar:UpdateThumb(viewSpan, contentSpan)
        local ratio = max(0.10, min(0.85, (viewSpan or 1) / max(1, contentSpan or 1)))
        local inner = InnerSpan()
        local maxThumb = max(26, inner - 16)
        thumbLen = max(26, min(maxThumb, floor(inner * ratio)))
        PositionThumb()
    end

    local origSetScript = bar.SetScript
    function bar:SetScript(event, fn)
        if event == "OnValueChanged" then
            onValueChanged = fn
            return
        end
        return origSetScript(self, event, fn)
    end

    thumb:SetScript("OnMouseDown", function(_, button)
        if button ~= "LeftButton" then return end
        local cx, cy = CursorPos()
        BeginDrag(isHoriz and cx or cy, thumbOffset)
    end)
    thumb:SetScript("OnMouseUp", function(_, button)
        if button == "LeftButton" then StopDrag() end
    end)
    thumb:SetScript("OnEnter", function() thumb.hovered = true; Paint() end)
    thumb:SetScript("OnLeave", function() thumb.hovered = false; Paint() end)

    origSetScript(bar, "OnMouseDown", function(_, button)
        if button ~= "LeftButton" then return end
        local travel = Travel()
        local range = maxVal - minVal
        if travel <= 0 or range <= 0 then return end
        local cx, cy = CursorPos()
        local targetOffset
        if isHoriz then
            local left = O.Call(bar.GetLeft, bar)
            if not O.Number(left) then return end
            targetOffset = max(0, min(travel, (cx - left - 1) - thumbLen * 0.5))
            bar:SetValue(minVal + (targetOffset / travel) * range)
            BeginDrag(cx, thumbOffset)
        else
            local top = O.Call(bar.GetTop, bar)
            if not O.Number(top) then return end
            targetOffset = max(0, min(travel, (top - cy - 1) - thumbLen * 0.5))
            bar:SetValue(minVal + (targetOffset / travel) * range)
            BeginDrag(cy, thumbOffset)
        end
    end)
    origSetScript(bar, "OnMouseUp", function(_, button)
        if button == "LeftButton" then StopDrag() end
    end)
    origSetScript(bar, "OnHide", StopDrag)
    origSetScript(bar, "OnEnter", function() bar.hovered = true; Paint() end)
    origSetScript(bar, "OnLeave", function() bar.hovered = false; Paint() end)

    UI.OnTheme(Paint)
    PositionThumb()
    Paint()
    return bar
end

function UI.BuildChrome(frame, titleText, width, height, closeHandler)
    frame:SetSize(width, height)
    frame:SetFrameStrata("DIALOG")
    if ArchmageX and ArchmageX.MakeToplevel then ArchmageX.MakeToplevel(frame) elseif frame.SetToplevel then frame:SetToplevel(true) end
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame.bg = UI.Fill(frame, "BACKGROUND", C.hull)
    frame.bg:SetAllPoints()
    frame.outerBorder = UI.Border(frame, C.black, 1, "BORDER", 0)
    frame.innerBorder = UI.Border(frame, C.border, 1, "BORDER", 1)
    frame.topStripe = UI.Fill(frame, "OVERLAY", C.accent)
    frame.topStripe:SetPoint("TOPLEFT", frame, "TOPLEFT", 2, -2)
    frame.topStripe:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -2, -2)
    frame.topStripe:SetHeight(2)
    frame.cornerTicks = UI.CornerTicks(frame, C.accentDim, 9, 7, 1, 2, 10)

    local header = CreateFrame("Frame", nil, frame)
    UI.Level(header, frame, 1)
    header:SetPoint("TOPLEFT", frame, "TOPLEFT", 2, -4)
    header:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -2, -4)
    header:SetHeight(42)
    header.bg = UI.Fill(header, "BACKGROUND", C.chrome)
    header.bg:SetAllPoints()
    header.divider = UI.Fill(header, "BORDER", C.hairline)
    header.divider:SetPoint("BOTTOMLEFT", header, "BOTTOMLEFT", 0, 0)
    header.divider:SetPoint("BOTTOMRIGHT", header, "BOTTOMRIGHT", 0, 0)
    header.divider:SetHeight(1)
    for _, pt in ipairs({ "BOTTOMLEFT", "BOTTOMRIGHT" }) do
        local tick = UI.Fill(header, "OVERLAY", C.border)
        tick:SetPoint(pt, header, pt, pt == "BOTTOMLEFT" and 2 or -2, 0)
        tick:SetSize(2, 4)
    end

    local emblem = CreateFrame("Frame", nil, header)
    emblem:SetPoint("LEFT", header, "LEFT", 12, 0)
    emblem:SetSize(28, 28)
    UI.Fill(emblem, "BACKGROUND", C.black):SetAllPoints(emblem)
    emblem.border = UI.Border(emblem, C.accentDim, 1, "BORDER", 0)
    local emblemTex = emblem:CreateTexture(nil, "ARTWORK")
    emblemTex:SetPoint("TOPLEFT", emblem, "TOPLEFT", 1, -1)
    emblemTex:SetPoint("BOTTOMRIGHT", emblem, "BOTTOMRIGHT", -1, 1)
    emblemTex:SetTexture("Interface\\AddOns\\ArchmageX\\Modules\\OwnedItems\\Icon")
    if emblemTex.SetTexCoord then emblemTex:SetTexCoord(0.03, 0.97, 0.03, 0.97) end
    frame.headerIcon = emblem
    local title = UI.Font(header, 14, C.text, "LEFT")
    title:SetPoint("LEFT", emblem, "RIGHT", 9, 0)
    title:SetText(titleText)

    local pill = CreateFrame("Frame", nil, header)
    pill:SetPoint("LEFT", title, "RIGHT", 10, 0)
    pill:SetSize(56, 18)
    pill.bg = UI.Fill(pill, "BACKGROUND", C.accentPill)
    pill.bg:SetAllPoints()
    pill.border = UI.Border(pill, C.accentDim, 1, "BORDER", 0)
    local pillText = UI.Font(pill, 9.5, C.text, "CENTER")
    pillText:SetAllPoints()
    pillText:SetText("v" .. O.version)

    local close = UI.CloseButton(header, 22, closeHandler or function() frame:Hide() end)
    close:SetPoint("TOPRIGHT", header, "TOPRIGHT", -10, -10)

    local drag = CreateFrame("Frame", nil, header)
    drag:SetPoint("TOPLEFT", header, "TOPLEFT", 0, 0)
    drag:SetPoint("BOTTOMRIGHT", header, "BOTTOMRIGHT", -42, 0)
    drag:EnableMouse(true)
    drag:RegisterForDrag("LeftButton")

    frame.header, frame.emblem, frame.title = header, emblem, title
    frame.versionPill, frame.versionText, frame.close, frame.drag = pill, pillText, close, drag

    UI.OnTheme(function()
        frame.topStripe:SetColorTexture(unpack(C.accent))
        frame.cornerTicks:SetColor(C.accentDim)
        emblem.border:SetColor(C.accentDim)
        pill.bg:SetColorTexture(unpack(C.accentPill))
        pill.border:SetColor(C.accentDim)
    end)
    return header
end

local function Label(parent, size, justify, wrap)
    return UI.Font(parent, size, C.text, justify, wrap)
end

local function HideTooltip(owner)
    local tip = GameTooltip
    if not tip or O.Call(tip.IsForbidden, tip) ~= false then return end
    local current = O.Call(tip.GetOwner, tip)
    if current == owner or (not owner and current and current.ownedItemsBrowser) then tip:Hide() end
end

local function Tooltip(owner, title, lines)
    local tip = GameTooltip
    if not tip or O.Call(tip.IsForbidden, tip) ~= false then return end
    tip:SetOwner(owner, "ANCHOR_TOP"); tip:SetText(O.Literal(title), 1, 1, 1)
    for _, line in ipairs(lines) do
        if type(line) == "table" then
            local blue = line.needsScan and 0 or 1
            if line.right then tip:AddDoubleLine(line.text, line.right, 1, 1, blue, 1, 1, blue)
            else tip:AddLine(line.text, 1, 1, blue, true) end
        else tip:AddLine(line, 0.8, 0.8, 0.8, true) end
    end
    tip:Show()
end

local function SetSearch(text, exact)
    window.exactName = exact and text or nil
    window.settingSearch = true; window.search:SetText(text); window.settingSearch = nil
    if window.UpdateSearchVisuals then window.UpdateSearchVisuals() end
    O.RefreshBrowser(true)
end

local function FilterChip(parent, entry, group, x, y)
    local chip = CreateFrame("Button", nil, parent)
    chip:SetSize(max(44, entry.width - 6), 21)
    chip:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
    chip:EnableMouse(true)
    chip.key = group == "types" and entry.key or entry.id
    chip.checked = true
    chip.hovered = false
    chip.bg = UI.Fill(chip, "BACKGROUND", C.well)
    chip.bg:SetAllPoints()
    chip.border = UI.Border(chip, C.hairline, 1, "BORDER", 0)
    chip.led = UI.Fill(chip, "ARTWORK", entry.color or C.accent)
    chip.led:SetPoint("TOPLEFT", chip, "TOPLEFT", 1, -1)
    chip.led:SetPoint("BOTTOMLEFT", chip, "BOTTOMLEFT", 1, 1)
    chip.led:SetWidth(3)
    chip.label = UI.Font(chip, 10.5, C.text, "LEFT")
    chip.label:SetPoint("LEFT", chip.led, "RIGHT", 6, 0)
    chip.label:SetPoint("RIGHT", chip, "RIGHT", -4, 0)
    chip.label:SetText(entry.label)

    local qCol = entry.color
    local function Paint()
        local on, hov = chip.checked == true, chip.hovered == true
        if qCol then
            local r, g, b = qCol[1], qCol[2], qCol[3]
            if on then
                chip.led:SetColorTexture(r, g, b, 1)
                chip.bg:SetColorTexture(0.032 + r * (hov and 0.14 or 0.09), 0.035 + g * (hov and 0.14 or 0.09), 0.045 + b * (hov and 0.14 or 0.09), 1)
                chip.border:SetColor({ r * (hov and 0.78 or 0.55) + 0.06, g * (hov and 0.78 or 0.55) + 0.06, b * (hov and 0.78 or 0.55) + 0.06, 0.95 })
                chip.label:SetTextColor(r, g, b, 1)
            else
                chip.led:SetColorTexture(r * 0.30, g * 0.30, b * 0.30, 0.70)
                chip.bg:SetColorTexture(unpack(hov and C.btn or C.well))
                chip.border:SetColor(hov and C.border or C.hairline)
                chip.label:SetTextColor(r * 0.42 + 0.24, g * 0.42 + 0.24, b * 0.42 + 0.24, 0.90)
            end
        else
            if on then
                chip.led:SetColorTexture(unpack(hov and C.accentBright or C.accent))
                chip.bg:SetColorTexture(unpack(hov and C.btnHover or C.accentPill))
                chip.border:SetColor(hov and C.accentBright or C.accentSoft)
                chip.label:SetTextColor(unpack(C.text))
            else
                chip.led:SetColorTexture(unpack(C.dim))
                chip.bg:SetColorTexture(unpack(hov and C.btn or C.well))
                chip.border:SetColor(hov and C.border or C.hairline)
                chip.label:SetTextColor(unpack(C.dim))
            end
        end
    end

    function chip:SetChecked(value) self.checked = value == true; Paint() end
    function chip:GetChecked() return self.checked == true end
    chip.Paint = Paint
    chip:SetScript("OnClick", function(self)
        self.checked = not self.checked
        Paint()
        local filters = O.EnsureBrowserFilters()
        filters[group][self.key] = self.checked == true
        O.RefreshBrowser(true)
    end)
    chip:SetScript("OnEnter", function(self)
        self.hovered = true; Paint()
        if entry.help then Tooltip(self, entry.label, { entry.help }) end
    end)
    chip:SetScript("OnLeave", function(self)
        self.hovered = false; Paint()
        if entry.help then HideTooltip(self) end
    end)
    if entry.help then chip.ownedItemsBrowser = true end
    UI.OnTheme(Paint)
    Paint()
    return chip
end

local function FilterLayout(entries, width, top)
    local layout, x, y = {}, 74, top
    for _, entry in ipairs(entries) do
        if x + entry.width > width - 22 then x = 74; y = y + 25 end
        layout[#layout + 1] = { entry = entry, x = x, y = y }; x = x + entry.width
    end
    return layout, y + 25
end

local function BalanceText(amount, known, needsScan)
    return (known and O.FormatMoney(amount) or "--") .. ((not known or needsScan) and "*" or "")
end

local function HeaderTooltip(self)
    local column = self.column
    local lines = {}
    if column then
        local record, value = column.record, column.vendor
        local profile = O.CharacterInfo(record)
        lines[#lines + 1] = { text = "Level: " .. (profile.level or "--") .. (profile.levelNeedsScan and "*" or ""), needsScan = profile.levelNeedsScan }
        lines[#lines + 1] = { text = "Total Playtime: " .. O.FormatPlayed(profile.played, true) .. (profile.playedNeedsScan and "*" or ""), needsScan = profile.playedNeedsScan }
        lines[#lines + 1] = " "
        lines[#lines + 1] = { text = "Inventory Value:", right = BalanceText(value.amount, value.known, value.needsScan), needsScan = value.needsScan or not value.known }
        lines[#lines + 1] = { text = "Gold:", right = BalanceText(record.money, O.MoneyKnown(record), column.moneyNeedsScan), needsScan = column.moneyNeedsScan }
        local totalKnown = value.known and O.MoneyKnown(record)
        local total = totalKnown and value.amount + record.money or 0
        totalKnown = totalKnown and O.Integer(total, 0, O.MAX_MONEY_TOTAL)
        local totalNeedsScan = not totalKnown or value.needsScan or column.moneyNeedsScan
        lines[#lines + 1] = { text = "Total Value:", right = BalanceText(total, totalKnown, totalNeedsScan), needsScan = totalNeedsScan }
        lines[#lines + 1] = " "
        lines[#lines + 1] = "Inventory value uses vendor sell prices for bags, equipment and the recorded personal bank."
        if not record.inventoryKnown then lines[#lines + 1] = "Inventory scan needed." end
        if not record.bankKnown then lines[#lines + 1] = "Bank scan needed." end
        if record.bankNeedsRefresh then lines[#lines + 1] = "Bank refresh needed." end
        if column.needsScan and record.inventoryKnown and record.bankKnown and not record.bankNeedsRefresh then lines[#lines + 1] = "Inventory update pending." end
        if value.missingPrices > 0 then lines[#lines + 1] = "Vendor prices unavailable for " .. O.Format(value.missingPrices) .. " item(s)." end
        if profile.levelNeedsScan or profile.playedNeedsScan then lines[#lines + 1] = "Log in to this character to update its level and playtime. Use Scan or /played if playtime is still pending." end
        if column.moneyNeedsScan then
            if record == O.current then lines[#lines + 1] = "Gold update pending. Use Scan to refresh."
            else lines[#lines + 1] = not O.MoneyKnown(record) and "Gold balance not recorded; log in to this character." or
                "Gold balance needs a refresh; log in to this character." end
        end
    end
    lines[#lines + 1] = "Click to sort; click again to reverse."
    Tooltip(self, column and O.FullName(column.record) or (self.key == "item" and "Item" or "Total"), lines)
end

local function SortChevron(parent)
    local box = CreateFrame("Frame", nil, parent)
    box:SetSize(9, 7)
    box:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -8, -10)
    local bars = {}
    for i = 1, 3 do
        local bar = UI.Fill(box, "OVERLAY", C.accentBright)
        bars[i] = bar
    end
    function box:SetDirection(descending)
        local widths = descending and { 9, 5, 1 } or { 1, 5, 9 }
        for i = 1, 3 do
            bars[i]:ClearAllPoints()
            bars[i]:SetPoint("TOP", box, "TOP", 0, -(i - 1) * 2)
            bars[i]:SetSize(widths[i], 1)
        end
    end
    function box:SetColor(c)
        local r, g, b, a = unpack(c)
        for i = 1, 3 do bars[i]:SetColorTexture(r, g, b, a) end
    end
    box:SetDirection(false)
    box:Hide()
    return box
end

local function Header(parent, width, key)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(width, HEADER_H); button:EnableMouse(true); button.ownedItemsBrowser = true; button.key = key
    button.background = UI.Fill(button, "BACKGROUND", C.chrome); button.background:SetAllPoints()
    local sheen = UI.Fill(button, "BORDER", C.sheen)
    sheen:SetPoint("TOPLEFT", button, "TOPLEFT", 0, 0); sheen:SetPoint("TOPRIGHT", button, "TOPRIGHT", 0, 0); sheen:SetHeight(1)
    local bottomLine = UI.Fill(button, "BORDER", C.border)
    bottomLine:SetPoint("BOTTOMLEFT", button, "BOTTOMLEFT", 0, 0); bottomLine:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 0, 0); bottomLine:SetHeight(1)
    button.rightRule = UI.Fill(button, "BORDER", C.colRule)
    button.rightRule:SetPoint("TOPRIGHT", button, "TOPRIGHT", 0, 0); button.rightRule:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 0, 1); button.rightRule:SetWidth(1)
    local tick = UI.Fill(button, "OVERLAY", C.border)
    tick:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 0, 0); tick:SetSize(1, 3)

    button.sortStripe = UI.Fill(button, "OVERLAY", C.accentBright)
    button.sortStripe:SetPoint("TOPLEFT", button, "TOPLEFT", 0, 0); button.sortStripe:SetPoint("TOPRIGHT", button, "TOPRIGHT", 0, 0); button.sortStripe:SetHeight(2)
    button.sortStripe:Hide()
    button.currentBar = UI.Fill(button, "OVERLAY", C.accent)
    button.currentBar:SetPoint("TOPLEFT", button, "TOPLEFT", 0, 0); button.currentBar:SetPoint("BOTTOMLEFT", button, "BOTTOMLEFT", 0, 1); button.currentBar:SetWidth(2)
    button.currentBar:Hide()
    button.sortGlyph = SortChevron(button)

    button.name = Label(button, 12); button.name:SetPoint("TOPLEFT", 10, -8); button.name:SetWidth(width - 30)
    button.detail = Label(button, 10); button.detail:SetPoint("TOPLEFT", 10, -24); button.detail:SetWidth(width - 20)
    button.detail:SetTextColor(unpack(C.muted))
    button.characterInfo = Label(button, 9.5); button.characterInfo:SetPoint("TOPLEFT", 10, -40); button.characterInfo:SetWidth(width - 20)
    button.vendorValue = Label(button, 10); button.vendorValue:SetPoint("TOPLEFT", 10, -56); button.vendorValue:SetWidth(width - 20)

    function button.PaintState()
        local sorted = window and window.sortKey == button.key
        local bg = button.hovered and C.headerHover or (sorted and C.headerSorted or C.chrome)
        button.background:SetColorTexture(unpack(bg))
        button.sortStripe:SetColorTexture(unpack(C.accentBright))
        button.sortStripe:SetShown(sorted)
        button.currentBar:SetColorTexture(unpack(C.accent))
        button.currentBar:SetShown(button.isCurrent == true)
        button.sortGlyph:SetColor(C.accentBright)
        button.sortGlyph:SetDirection(window and window.descending)
        button.sortGlyph:SetShown(sorted)
    end
    button:SetScript("OnClick", function(self)
        if window.sortKey == self.key then window.descending = not window.descending
        else window.sortKey = self.key; window.descending = self.key ~= "item" end
        O.RefreshBrowser(true)
    end)
    button:SetScript("OnEnter", function(self) self.hovered = true; self.PaintState(); HeaderTooltip(self) end)
    button:SetScript("OnLeave", function(self) self.hovered = false; self.PaintState(); HideTooltip(self) end)
    UI.OnTheme(button.PaintState)
    button.PaintState()
    return button
end

local function Row()
    local row = { cells = {}, colRules = {}, index = 1 }
    row.left = CreateFrame("Button", nil, window.leftContent); row.left:SetSize(FROZEN_W, ROW_H)
    row.right = CreateFrame("Button", nil, window.characterSlide); row.right:SetSize(window.contentWidth, ROW_H)
    for _, part in ipairs({ row.left, row.right }) do
        part:EnableMouse(true); part:RegisterForClicks("LeftButtonUp"); part.ownedItemsBrowser = true
        part.background = UI.Fill(part, "BACKGROUND", C.rowOdd); part.background:SetAllPoints()
        part.bottomRule = UI.Fill(part, "BORDER", C.rowRule)
        part.bottomRule:SetPoint("BOTTOMLEFT", part, "BOTTOMLEFT", 0, 0)
        part.bottomRule:SetPoint("BOTTOMRIGHT", part, "BOTTOMRIGHT", 0, 0)
        part.bottomRule:SetHeight(1)
        part:SetScript("OnClick", function()
            if not row.itemName then return end
            local name = row.itemName
            HideTooltip()
            SetSearch(window.exactName == name and "" or name, window.exactName ~= name)
            window.search:ClearFocus()
        end)
    end
    row.accentBar = UI.Fill(row.left, "OVERLAY", C.accentBright)
    row.accentBar:SetPoint("TOPLEFT", row.left, "TOPLEFT", 0, 0)
    row.accentBar:SetPoint("BOTTOMLEFT", row.left, "BOTTOMLEFT", 0, 1)
    row.accentBar:SetWidth(3); row.accentBar:Hide()

    row.totalDivider = UI.Fill(row.left, "BORDER", C.colRule)
    row.totalDivider:SetPoint("TOPLEFT", row.left, "TOPLEFT", ITEM_W - 1, 0)
    row.totalDivider:SetPoint("BOTTOMLEFT", row.left, "BOTTOMLEFT", ITEM_W - 1, 0)
    row.totalDivider:SetWidth(1)

    row.iconSocket = CreateFrame("Frame", nil, row.left)
    row.iconSocket:SetSize(22, 22); row.iconSocket:SetPoint("LEFT", 10, 0)
    row.iconSocket.bg = UI.Fill(row.iconSocket, "BACKGROUND", C.well); row.iconSocket.bg:SetAllPoints()
    row.iconSocket.black = UI.Border(row.iconSocket, C.black, 1, "BORDER", 0)
    row.iconRim = UI.Border(row.iconSocket, C.border, 1, "ARTWORK", 1)
    row.icon = UI.Snap(row.iconSocket:CreateTexture(nil, "OVERLAY"))
    row.icon:SetSize(18, 18); row.icon:SetPoint("CENTER"); row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    row.name = Label(row.left, 12); row.name:SetPoint("LEFT", 38, 0); row.name:SetWidth(ITEM_W - 48)
    row.ownership = Label(row.left, 9); row.ownership:SetPoint("TOPLEFT", 38, -17); row.ownership:SetWidth(ITEM_W - 48)
    row.ownership:SetTextColor(unpack(C.muted))
    row.total = Label(row.left, 12, "RIGHT"); row.total:SetPoint("LEFT", ITEM_W + 8, 0); row.total:SetWidth(TOTAL_W - 20)

    function row.PaintState()
        local hovered = row.left.isHovered == true or row.right.isHovered == true
        local isolated = row.itemName and window and window.exactName == row.itemName
        local bg = hovered and C.rowHover or (isolated and C.rowIsolated or (row.index % 2 == 0 and C.rowEven or C.rowOdd))
        row.left.background:SetColorTexture(unpack(bg))
        row.right.background:SetColorTexture(unpack(bg))
        if hovered then
            row.accentBar:SetColorTexture(unpack(C.accentBright)); row.accentBar:Show()
        elseif isolated then
            row.accentBar:SetColorTexture(unpack(C.accent)); row.accentBar:Show()
        else
            row.accentBar:Hide()
        end
    end

    local function Enter(self)
        self.isHovered = true
        row.PaintState()
        if not row.id then return end
        local tip = GameTooltip
        if not tip or O.Call(tip.IsForbidden, tip) ~= false then return end
        tip:SetOwner(self, "ANCHOR_RIGHT")
        if type(tip.SetItemByID) == "function" then tip:SetItemByID(row.id)
        elseif type(tip.SetHyperlink) == "function" then tip:SetHyperlink("item:" .. row.id) end
        O.AddQuestNeedLine(tip, row.id)
        O.AddOwnershipLines(tip, row.id, true)
        tip:Show()
    end
    local function Leave(self)
        self.isHovered = false
        row.PaintState()
        HideTooltip(self)
    end
    for _, part in ipairs({ row.left, row.right }) do
        part:SetScript("OnEnter", Enter); part:SetScript("OnLeave", Leave)
    end
    row.RefreshTooltip = function()
        local tip = GameTooltip
        if not tip or O.Call(tip.IsVisible, tip) ~= true then return end
        local owner = O.Call(tip.GetOwner, tip)
        if owner == row.left or owner == row.right then Enter(owner) end
    end
    return row
end

local function PaintRows()
    if not window or not window.model then return end
    local model = window.model
    local first = floor((window.vertical:GetValue() or 0) / ROW_H) + 1
    local visible = ceil(window.bodyHeight / ROW_H) + 1
    for i = 1, visible do
        local row = window.pool[i]
        if not row then row = Row(); window.pool[i] = row end
        local index = first + i - 1
        local data = model.rows[index]
        if data then
            if row.id ~= data.id then HideTooltip(row.left); HideTooltip(row.right) end
            row.id, row.itemName, row.index = data.id, data.name, index
            row.left:ClearAllPoints(); row.left:SetPoint("TOPLEFT", 0, -(index - 1) * ROW_H)
            row.right:ClearAllPoints(); row.right:SetPoint("TOPLEFT", 0, -(index - 1) * ROW_H)
            row.right:SetWidth(window.contentWidth)
            local qr, qg, qb = O.ItemQualityColor(data.quality)
            row.icon:SetTexture(data.icon)
            if O.Integer(data.quality, 0, 100) then
                row.iconRim:SetColor({ qr * 0.55 + 0.08, qg * 0.55 + 0.08, qb * 0.55 + 0.08, 0.92 })
            else
                row.iconRim:SetColor(C.border)
            end
            row.name:SetText(O.Literal(data.name))
            row.name:SetTextColor(qr, qg, qb)
            row.name:ClearAllPoints()
            if #data.ownerLabels > 0 then
                row.name:SetPoint("TOPLEFT", 38, -3)
                row.ownership:SetText(table.concat(data.ownerLabels, " ")); row.ownership:Show()
            else
                row.name:SetPoint("LEFT", 38, 0); row.ownership:SetText(""); row.ownership:Hide()
            end
            row.total:SetText(O.Format(data.total) .. (model.incomplete and "*" or ""))
            if model.incomplete then
                row.total:SetTextColor(1, 1, 0, 1)
            elseif data.total == 0 then
                row.total:SetTextColor(unpack(C.zeroCount))
            else
                row.total:SetTextColor(unpack(C.text))
            end
            for c, column in ipairs(model.characters) do
                local cell = row.cells[c]
                if not cell then
                    cell = Label(row.right, 12, "RIGHT")
                    row.cells[c] = cell
                end
                local rule = row.colRules[c]
                if not rule then
                    rule = UI.Fill(row.right, "BORDER", C.colRule)
                    rule:SetWidth(1)
                    row.colRules[c] = rule
                end
                rule:ClearAllPoints()
                rule:SetPoint("TOPLEFT", row.right, "TOPLEFT", column.offset + column.width - 1, 0)
                rule:SetPoint("BOTTOMLEFT", row.right, "BOTTOMLEFT", column.offset + column.width - 1, 0)
                rule:Show()

                local count = data.counts[column.guid] or 0
                cell:ClearAllPoints(); cell:SetPoint("LEFT", column.offset + 10, 0); cell:SetWidth(column.width - 22)
                cell:SetText(O.Format(count) .. (column.needsScan and "*" or ""))
                if column.needsScan then
                    cell:SetTextColor(1, 1, 0, 1)
                elseif count == 0 then
                    cell:SetTextColor(unpack(C.zeroCount))
                else
                    cell:SetTextColor(unpack(C.text))
                end
                cell:Show()
            end
            for c = #model.characters + 1, #row.cells do row.cells[c]:Hide() end
            for c = #model.characters + 1, #row.colRules do row.colRules[c]:Hide() end
            row.PaintState()
            row.left:Show(); row.right:Show()
            row.RefreshTooltip()
        else
            HideTooltip(row.left); HideTooltip(row.right)
            row.left.isHovered, row.right.isHovered = false, false
            row.id, row.itemName = nil, nil; row.left:Hide(); row.right:Hide()
        end
    end
end

local function Viewport(parent, x, y, width, height, levelOffset)
    local scroll = CreateFrame("ScrollFrame", nil, parent)
    scroll:SetPoint("TOPLEFT", x, y); scroll:SetSize(width, height)
    UI.Level(scroll, parent, levelOffset or 2)
    if scroll.SetClipsChildren then scroll:SetClipsChildren(true) end
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(width, height)
    UI.Level(content, scroll, 1)
    scroll:SetScrollChild(content)
    scroll:Show(); content:Show()
    return scroll, content
end

local function ApplyGoldChrome(frame)
    local topRule = UI.Fill(frame, "BORDER", C.goldRule)
    topRule:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0); topRule:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0); topRule:SetHeight(1)
    local botRule = UI.Fill(frame, "BORDER", C.goldRule)
    botRule:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0); botRule:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0); botRule:SetHeight(1)
end

local function CreateGoldRow(tableWell, goldOffsetY, characterWidth)
    local gold = { cells = {}, colRules = {} }
    gold.left = CreateFrame("Frame", nil, tableWell)
    gold.left:SetPoint("TOPLEFT", tableWell, "TOPLEFT", 2, -goldOffsetY)
    gold.left:SetSize(FROZEN_W, GOLD_H)
    UI.Level(gold.left, tableWell, 2)
    gold.left.background = UI.Fill(gold.left, "BACKGROUND", C.goldBg); gold.left.background:SetAllPoints()
    ApplyGoldChrome(gold.left)
    local stripe = UI.Fill(gold.left, "OVERLAY", C.goldAccent)
    stripe:SetPoint("TOPLEFT", gold.left, "TOPLEFT", 0, 0); stripe:SetPoint("BOTTOMLEFT", gold.left, "BOTTOMLEFT", 0, 0); stripe:SetWidth(3)
    local totalDivider = UI.Fill(gold.left, "BORDER", C.colRule)
    totalDivider:SetPoint("TOPLEFT", gold.left, "TOPLEFT", ITEM_W - 1, 0); totalDivider:SetPoint("BOTTOMLEFT", gold.left, "BOTTOMLEFT", ITEM_W - 1, 0); totalDivider:SetWidth(1)

    local coinSocket = CreateFrame("Frame", nil, gold.left)
    coinSocket:SetSize(20, 20); coinSocket:SetPoint("LEFT", 11, 0)
    coinSocket.bg = UI.Fill(coinSocket, "BACKGROUND", C.well); coinSocket.bg:SetAllPoints()
    coinSocket.rim = UI.Border(coinSocket, C.goldRim, 1, "ARTWORK", 0)
    local icon = UI.Snap(coinSocket:CreateTexture(nil, "OVERLAY")); icon:SetSize(16, 16); icon:SetPoint("CENTER")
    icon:SetTexture("Interface\\MoneyFrame\\UI-GoldIcon"); icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    gold.name = Label(gold.left, 12); gold.name:SetPoint("LEFT", 38, 0); gold.name:SetText("Gold")
    gold.name:SetTextColor(unpack(C.goldText))
    gold.total = Label(gold.left, 11, "RIGHT"); gold.total:SetPoint("LEFT", ITEM_W + 8, 0); gold.total:SetWidth(TOTAL_W - 20)

    gold.scroll, gold.content = Viewport(tableWell, FROZEN_W + 2, -goldOffsetY, characterWidth, GOLD_H, 2)
    gold.background = UI.Fill(gold.content, "BACKGROUND", C.goldBg); gold.background:SetAllPoints()
    ApplyGoldChrome(gold.content)
    gold.slide = CreateFrame("Frame", nil, gold.content)
    gold.slide:SetPoint("TOPLEFT", gold.content, "TOPLEFT", 0, 0)
    gold.slide:SetSize(characterWidth, GOLD_H)
    UI.Level(gold.slide, gold.content, 1)
    gold.left:Show()
    return gold
end

local function MoneyText(label, amount, known, needsScan, prefix, size)
    needsScan = not known or needsScan
    size = size or 11
    label:SetFont(FONT_PATH, size, "")
    label:SetText((prefix or "") .. BalanceText(amount, known, needsScan))
    if needsScan then label:SetTextColor(1, 1, 0, 1) else label:SetTextColor(unpack(C.text)) end
    local measured = O.Call(label.GetStringWidth, label)
    local width = O.Call(label.GetWidth, label)
    if O.Number(measured) and O.Number(width) and measured > width and width > 0 then
        label:SetFont(FONT_PATH, max(8, size * width / measured), "")
    end
end

local function RefreshCharacterInfo(frame)
    for i, column in ipairs(frame.model.characters) do
        local header = frame.headers[i]
        local profile, value = O.CharacterInfo(column.record), column.visibleVendor
        header.characterInfo:SetText("Lv " .. (profile.level or "--") .. (profile.levelNeedsScan and "*" or "") ..
            "  /  " .. O.FormatPlayed(profile.played) .. (profile.playedNeedsScan and "*" or ""))
        local incomplete = profile.levelNeedsScan or profile.playedNeedsScan
        if incomplete then
            header.characterInfo:SetTextColor(1, 1, 0, 1)
        else
            header.characterInfo:SetTextColor(unpack(C.muted))
        end
        MoneyText(header.vendorValue, value.amount, value.known, value.needsScan, "Items: ", 10)
        if header.hovered and GameTooltip and O.Call(GameTooltip.IsShown, GameTooltip) == true and
            O.Call(GameTooltip.GetOwner, GameTooltip) == header then HeaderTooltip(header) end
    end
end

local function RefreshGoldRow(frame)
    local row, gold = frame.goldRow, frame.model.gold
    row.content:SetWidth(frame.contentWidth)
    row.slide:SetSize(frame.contentWidth, GOLD_H)
    MoneyText(row.total, gold.total, gold.knownCharacters > 0, gold.incomplete)
    for i, column in ipairs(frame.model.characters) do
        local cell = row.cells[i]
        if not cell then
            cell = Label(row.slide, 11, "RIGHT")
            row.cells[i] = cell
        end
        local rule = row.colRules[i]
        if not rule then
            rule = UI.Fill(row.slide, "BORDER", C.colRule)
            rule:SetWidth(1)
            row.colRules[i] = rule
        end
        rule:ClearAllPoints()
        rule:SetPoint("TOPLEFT", row.slide, "TOPLEFT", column.offset + column.width - 1, 0)
        rule:SetPoint("BOTTOMLEFT", row.slide, "BOTTOMLEFT", column.offset + column.width - 1, 0)
        rule:Show()

        cell:ClearAllPoints(); cell:SetPoint("LEFT", column.offset + 10, 0); cell:SetWidth(column.width - 22)
        MoneyText(cell, gold.counts[column.guid], gold.known[column.guid], gold.needsScan[column.guid]); cell:Show()
    end
    for i = #frame.model.characters + 1, #row.cells do row.cells[i]:Hide() end
    for i = #frame.model.characters + 1, #row.colRules do row.colRules[i]:Hide() end
end

local function BuildSearchRow(frame, width)
    local searchTag = Label(frame, 10); searchTag:SetPoint("TOPLEFT", PAD_X, -61); searchTag:SetText("SEARCH")
    searchTag:SetTextColor(unpack(C.muted))

    local searchW = max(120, min(320, width - 460))
    local searchWell = CreateFrame("Frame", nil, frame)
    searchWell:SetPoint("TOPLEFT", 74, -54); searchWell:SetSize(searchW, 26)
    searchWell.bg = UI.Fill(searchWell, "BACKGROUND", C.well); searchWell.bg:SetAllPoints()
    searchWell.black = UI.Border(searchWell, C.black, 1, "BORDER", 0)
    searchWell.border = UI.Border(searchWell, C.border, 1, "ARTWORK", 1)

    local lensRing = UI.Border(searchWell, C.muted, 1, "OVERLAY", 0)
    lensRing.top:ClearAllPoints(); lensRing.top:SetPoint("TOPLEFT", searchWell, "TOPLEFT", 7, -8); lensRing.top:SetSize(7, 1)
    lensRing.bottom:ClearAllPoints(); lensRing.bottom:SetPoint("TOPLEFT", searchWell, "TOPLEFT", 7, -14); lensRing.bottom:SetSize(7, 1)
    lensRing.left:ClearAllPoints(); lensRing.left:SetPoint("TOPLEFT", searchWell, "TOPLEFT", 7, -9); lensRing.left:SetSize(1, 5)
    lensRing.right:ClearAllPoints(); lensRing.right:SetPoint("TOPLEFT", searchWell, "TOPLEFT", 13, -9); lensRing.right:SetSize(1, 5)
    local handle = UI.Fill(searchWell, "OVERLAY", C.muted)
    handle:SetPoint("TOPLEFT", searchWell, "TOPLEFT", 14, -15); handle:SetSize(3, 3)

    local search = CreateFrame("EditBox", nil, searchWell)
    search:SetPoint("TOPLEFT", searchWell, "TOPLEFT", 2, -2)
    search:SetPoint("BOTTOMRIGHT", searchWell, "BOTTOMRIGHT", -2, 2)
    search:SetFont(FONT_PATH, 11.5, ""); search:SetTextColor(unpack(C.text))
    search:SetAutoFocus(false); search:SetMaxLetters(160)
    if search.SetTextInsets then search:SetTextInsets(20, 6, 0, 0) end
    local placeholder = UI.Font(searchWell, 10.5, C.dim, "LEFT")
    placeholder:SetPoint("LEFT", searchWell, "LEFT", 22, 0)
    placeholder:SetPoint("RIGHT", searchWell, "RIGHT", -8, 0)
    placeholder:SetText("Filter by item name or ID...")
    frame.search, frame.searchWell = search, searchWell

    frame.clear = UI.AlloyButton(frame, "Clear", 58, 26, function() SetSearch(""); search:SetFocus() end)
    frame.clear:SetPoint("LEFT", searchWell, "RIGHT", 8, 0)
    frame.scan = UI.AlloyButton(frame, "Scan", 76, 26, function()
        O.QuestChanged(); O.RequestPlayed(true); O.Scan(); O.Queue(); O.RefreshBrowser()
    end, "accent")
    frame.scan:SetPoint("TOPRIGHT", -PAD_X, -54)
    frame.resetFilters = UI.AlloyButton(frame, "Reset Filters", 106, 26, function() O.ResetBrowserFilters() end)
    frame.resetFilters:SetPoint("RIGHT", frame.scan, "LEFT", -8, 0)
    frame.manageCharacters = UI.AlloyButton(frame, "Characters", 88, 26, function() O.OpenCharactersWindow() end)
    frame.manageCharacters:SetPoint("RIGHT", frame.resetFilters, "LEFT", -8, 0)
    frame.manageCharacters._enterTip = function(self)
        Tooltip(self, "Manage Recorded Characters", {
            "View all saved character snapshots and remove deleted or unwanted alts.",
        })
    end
    frame.manageCharacters._leaveTip = function(self) HideTooltip(self) end

    local function UpdateSearchVisuals()
        local focused = search.hasFocus == true
        local text = search:GetText() or ""
        local isolated = O.Text(frame.exactName)
        placeholder:SetShown(not focused and text == "")
        if focused then
            searchWell.border:SetColor(C.accentBright)
            lensRing:SetColor(C.accentBright); handle:SetColorTexture(unpack(C.accentBright))
        elseif isolated then
            searchWell.border:SetColor(C.accentSoft)
            lensRing:SetColor(C.accent); handle:SetColorTexture(unpack(C.accent))
        else
            searchWell.border:SetColor(C.border)
            lensRing:SetColor(C.muted); handle:SetColorTexture(unpack(C.muted))
        end
        frame.clear:SetHighlightBorder(isolated or text ~= "")
    end
    frame.UpdateSearchVisuals = UpdateSearchVisuals
    UI.OnTheme(UpdateSearchVisuals)

    search:SetScript("OnEditFocusGained", function(self) self.hasFocus = true; UpdateSearchVisuals() end)
    search:SetScript("OnEditFocusLost", function(self) self.hasFocus = false; UpdateSearchVisuals() end)
    search:SetScript("OnTextChanged", function()
        UpdateSearchVisuals()
        if not frame.settingSearch then frame.exactName = nil; UpdateSearchVisuals(); O.RefreshBrowser(true) end
    end)
    search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    search:SetScript("OnEscapePressed", function(self) self:ClearFocus(); frame:Hide() end)
    UpdateSearchVisuals()
end

local function BuildFilterDeck(frame, width)
    local deckTop = 88
    local typeTop = deckTop + 7
    local typeLayout, nextTop = FilterLayout(O.TypeFilters, width, typeTop)
    local rarityTop = nextTop + 4
    local qualityLayout, filterBottom = FilterLayout(O.QualityFilters, width, rarityTop)
    local deckHeight = (filterBottom + 4) - deckTop

    local deck = CreateFrame("Frame", nil, frame)
    deck:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD_X, -deckTop)
    deck:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -PAD_X, -deckTop)
    deck:SetHeight(deckHeight)
    UI.Level(deck, frame, 1)
    deck.bg = UI.Fill(deck, "BACKGROUND", C.subChrome); deck.bg:SetAllPoints()
    deck.border = UI.Border(deck, C.hairline, 1, "BORDER", 0)
    local sep = UI.Fill(deck, "BORDER", C.rowRule)
    sep:SetPoint("TOPLEFT", deck, "TOPLEFT", 8, -(rarityTop - deckTop - 3))
    sep:SetPoint("TOPRIGHT", deck, "TOPRIGHT", -8, -(rarityTop - deckTop - 3)); sep:SetHeight(1)

    local typeLabel = Label(deck, 10); typeLabel:SetPoint("TOPLEFT", deck, "TOPLEFT", 8, -(typeTop - deckTop + 5)); typeLabel:SetText("TYPE")
    typeLabel:SetTextColor(unpack(C.muted))
    local rarityLabel = Label(deck, 10); rarityLabel:SetPoint("TOPLEFT", deck, "TOPLEFT", 8, -(rarityTop - deckTop + 5)); rarityLabel:SetText("RARITY")
    rarityLabel:SetTextColor(unpack(C.muted))

    frame.filterDeck, frame.typeLabel, frame.rarityLabel = deck, typeLabel, rarityLabel
    frame.filterChecks = { types = {}, qualities = {} }
    for _, slot in ipairs(typeLayout) do
        local chip = FilterChip(deck, slot.entry, "types", slot.x - PAD_X, slot.y - deckTop)
        UI.Level(chip, deck, 1)
        frame.filterChecks.types[slot.entry.key] = chip
    end
    for _, slot in ipairs(qualityLayout) do
        local chip = FilterChip(deck, slot.entry, "qualities", slot.x - PAD_X, slot.y - deckTop)
        UI.Level(chip, deck, 1)
        frame.filterChecks.qualities[slot.entry.id] = chip
    end
    return deckTop + deckHeight
end

local function BuildFooter(frame, width)
    local footer = CreateFrame("Frame", nil, frame)
    footer:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 2, 2)
    footer:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -2, 2)
    footer:SetHeight(FOOTER_H)
    footer.bg = UI.Fill(footer, "BACKGROUND", C.chrome); footer.bg:SetAllPoints()
    footer.divider = UI.Fill(footer, "BORDER", C.hairline)
    footer.divider:SetPoint("TOPLEFT", footer, "TOPLEFT", 0, 0)
    footer.divider:SetPoint("TOPRIGHT", footer, "TOPRIGHT", 0, 0); footer.divider:SetHeight(1)

    local sortW = width < 740 and 186 or 216
    frame.characterSort = UI.AlloyButton(footer, "", sortW, 22, function()
        local _, index = O.CharacterSort()
        O.db.browser.characterSort = O.CharacterSorts[index % #O.CharacterSorts + 1].key
        O.RefreshBrowser()
    end)
    frame.characterSort:SetPoint("LEFT", footer, "LEFT", 14, 0)
    local sortPip = UI.Fill(frame.characterSort, "OVERLAY", C.accent)
    sortPip:SetPoint("LEFT", frame.characterSort, "LEFT", 5, 0); sortPip:SetSize(3, 10)
    frame.characterSort.text:ClearAllPoints()
    frame.characterSort.text:SetPoint("LEFT", sortPip, "RIGHT", 6, 0)
    frame.characterSort.text:SetPoint("RIGHT", frame.characterSort, "RIGHT", -6, 0)
    frame.characterSort.text:SetJustifyH("LEFT")
    frame.characterSort.ownedItemsBrowser = true
    frame.characterSort._enterTip = function(self)
        Tooltip(self, "Character Order", {
            "Your current character always appears first. Click to sort the remaining characters by Name, Total Value or Playtime.",
            "Total Value: gold plus the vendor value of the complete recorded inventory, highest first. Filters do not change this order.",
            "Playtime: total time played, longest first. Unknown values appear last.",
            "Login-screen order is not exposed to this in-game addon.",
        })
    end
    frame.characterSort._leaveTip = function(self) HideTooltip(self) end

    local statusPip = UI.Fill(footer, "OVERLAY", C.accent)
    statusPip:SetPoint("LEFT", frame.characterSort, "RIGHT", 14, 0); statusPip:SetSize(5, 5)
    frame.status = Label(footer, 10.5); frame.status:SetPoint("LEFT", statusPip, "RIGHT", 7, 0)
    frame.status:SetTextColor(unpack(C.muted))

    frame.note = Label(footer, 10, "RIGHT"); frame.note:SetPoint("RIGHT", footer, "RIGHT", -14, 0)
    frame.note:SetText("Yellow *: scan or refresh needed"); frame.note:SetTextColor(unpack(C.amber))
    local notePip = UI.Fill(footer, "OVERLAY", C.amber)
    notePip:SetPoint("RIGHT", frame.note, "LEFT", -6, 0); notePip:SetSize(5, 5)
    frame.status:SetPoint("RIGHT", notePip, "LEFT", -12, 0)

    frame.footer = footer
    UI.OnTheme(function()
        sortPip:SetColorTexture(unpack(C.accent))
        statusPip:SetColorTexture(unpack(C.accent))
    end)
end

local function Create()
    local width = min(1056, max(640, (O.Call(UIParent.GetWidth, UIParent) or 1096) - 40))
    local height = min(640, max(420, (O.Call(UIParent.GetHeight, UIParent) or 700) - 40))
    local frame = CreateFrame("Frame", "OwnedItemsBrowserFrame", UIParent)
    window = frame; O.browser = frame
    frame:Hide()
    frame:SetPoint("CENTER", UIParent, "CENTER", O.db.browser.x or 0, O.db.browser.y or 0)
    frame.pool, frame.headers, frame.sortKey, frame.descending = {}, {}, "item", false

    UI.BuildChrome(frame, "OWNED ITEMS", width, height, function() frame:Hide() end)
    local subtitle = UI.Font(frame.header, 9.5, C.dim, "LEFT")
    subtitle:SetPoint("LEFT", frame.versionPill, "RIGHT", 10, 0)
    subtitle:SetText("CROSS-CHARACTER INVENTORY")
    if width < 720 then subtitle:Hide() end
    frame.drag:SetScript("OnDragStart", function() frame:StartMoving() end)
    frame.drag:SetScript("OnDragStop", function()
        frame:StopMovingOrSizing()
        local ok, x, y = pcall(frame.GetCenter, frame)
        local parentOK, cx, cy = pcall(UIParent.GetCenter, UIParent)
        if ok and parentOK and O.Number(x) and O.Number(y) and O.Number(cx) and O.Number(cy) then
            O.db.browser.x, O.db.browser.y = x - cx, y - cy
        end
    end)

    BuildSearchRow(frame, width)
    local filterBottom = BuildFilterDeck(frame, width)
    local tableTop = filterBottom + 8
    local headerY = 2
    local goldY = headerY + HEADER_H + 1
    local bodyY = goldY + GOLD_H + 1
    local deckBottomFromBottom = FOOTER_H + 18
    frame.bodyHeight = height - tableTop - bodyY - deckBottomFromBottom - 2
    frame.characterWidth = width - 48 - FROZEN_W

    local tableWell = CreateFrame("Frame", nil, frame)
    tableWell:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD_X, -tableTop)
    tableWell:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -PAD_X, deckBottomFromBottom)
    UI.Level(tableWell, frame, 1)
    tableWell.bg = UI.Fill(tableWell, "BACKGROUND", C.well); tableWell.bg:SetAllPoints()
    tableWell.outer = UI.Border(tableWell, C.black, 1, "BORDER", 0)
    tableWell.inner = UI.Border(tableWell, C.border, 1, "ARTWORK", 1)
    frame.tableWell = tableWell

    frame.fixedHeader = CreateFrame("Frame", nil, tableWell)
    frame.fixedHeader:SetPoint("TOPLEFT", tableWell, "TOPLEFT", 2, -headerY); frame.fixedHeader:SetSize(FROZEN_W, HEADER_H)
    UI.Level(frame.fixedHeader, tableWell, 2)
    frame.itemHeader = Header(frame.fixedHeader, ITEM_W, "item"); frame.itemHeader:SetPoint("TOPLEFT")
    frame.itemHeader.name:SetText("Item"); frame.itemHeader.detail:SetText("Click row to isolate / restore")
    frame.totalHeader = Header(frame.fixedHeader, TOTAL_W, "total"); frame.totalHeader:SetPoint("TOPLEFT", ITEM_W, 0)
    frame.totalHeader.name:SetText("Total"); frame.totalHeader.detail:SetText("All compatible")
    frame.headerScroll, frame.headerContent = Viewport(tableWell, FROZEN_W + 2, -headerY, frame.characterWidth, HEADER_H, 2)
    frame.headerSlide = CreateFrame("Frame", nil, frame.headerContent)
    frame.headerSlide:SetPoint("TOPLEFT", frame.headerContent, "TOPLEFT", 0, 0)
    frame.headerSlide:SetSize(frame.characterWidth, HEADER_H)
    UI.Level(frame.headerSlide, frame.headerContent, 1)
    frame.goldRow = CreateGoldRow(tableWell, goldY, frame.characterWidth)
    frame.leftScroll, frame.leftContent = Viewport(tableWell, 2, -bodyY, FROZEN_W, frame.bodyHeight, 2)
    frame.characterScroll, frame.characterContent = Viewport(tableWell, FROZEN_W + 2, -bodyY, frame.characterWidth, frame.bodyHeight, 2)
    frame.characterSlide = CreateFrame("Frame", nil, frame.characterContent)
    frame.characterSlide:SetPoint("TOPLEFT", frame.characterContent, "TOPLEFT", 0, 0)
    frame.characterSlide:SetSize(frame.characterWidth, frame.bodyHeight)
    UI.Level(frame.characterSlide, frame.characterContent, 1)

    local function ApplyHorizontalScroll(value)
        local offset = max(0, O.Number(value) and value or 0)
        frame.hScroll = offset
        frame.headerScroll:SetHorizontalScroll(0)
        frame.characterScroll:SetHorizontalScroll(0)
        frame.goldRow.scroll:SetHorizontalScroll(0)
        frame.headerSlide:ClearAllPoints()
        frame.headerSlide:SetPoint("TOPLEFT", frame.headerContent, "TOPLEFT", -offset, 0)
        frame.characterSlide:ClearAllPoints()
        frame.characterSlide:SetPoint("TOPLEFT", frame.characterContent, "TOPLEFT", -offset, 0)
        frame.goldRow.slide:ClearAllPoints()
        frame.goldRow.slide:SetPoint("TOPLEFT", frame.goldRow.content, "TOPLEFT", -offset, 0)
    end
    frame.ApplyHorizontalScroll = ApplyHorizontalScroll

    frame.vertical = UI.ScrollBar(tableWell, "VERTICAL", SCROLL_W, frame.bodyHeight, function(_, value)
        frame.leftScroll:SetVerticalScroll(value); frame.characterScroll:SetVerticalScroll(value); PaintRows()
    end)
    frame.vertical:SetPoint("TOPRIGHT", tableWell, "TOPRIGHT", -4, -bodyY)
    UI.Level(frame.vertical, tableWell, 4)
    local function HorizontalWheel(_, delta)
        local cur = frame.horizontal:GetValue() or 0
        local maxH = frame.maxHorizontal or 0
        frame.horizontal:SetValue(max(0, min(maxH, cur - delta * 60)))
    end
    local function Wheel(self, delta)
        if type(IsShiftKeyDown) == "function" and IsShiftKeyDown() and (frame.maxHorizontal or 0) > 0 then
            HorizontalWheel(self, delta)
            return
        end
        frame.vertical:SetValue(max(0, min(frame.maxVertical or 0, frame.vertical:GetValue() - delta * ROW_H * 3)))
    end
    for _, scroll in ipairs({ frame.leftScroll, frame.characterScroll, frame.vertical }) do
        scroll:EnableMouseWheel(true); scroll:SetScript("OnMouseWheel", Wheel)
    end
    frame.horizontal = UI.ScrollBar(frame, "HORIZONTAL", frame.characterWidth, SCROLL_W, function(_, value)
        ApplyHorizontalScroll(value)
    end)
    frame.horizontal:SetPoint("TOPLEFT", frame.characterScroll, "BOTTOMLEFT", 0, -5)
    frame.horizontal:EnableMouseWheel(true)
    frame.horizontal:SetScript("OnMouseWheel", HorizontalWheel)
    UI.Level(frame.horizontal, frame, 2)

    BuildFooter(frame, width)

    local emptyHolder = CreateFrame("Frame", nil, tableWell)
    emptyHolder:SetPoint("TOPLEFT", frame.leftScroll, "TOPLEFT", 12, 0)
    emptyHolder:SetPoint("BOTTOMRIGHT", frame.characterScroll, "BOTTOMRIGHT", -12, 0)
    emptyHolder:EnableMouse(false)
    UI.Level(emptyHolder, tableWell, 8)
    frame.empty = Label(emptyHolder, 12.5, "CENTER", true)
    frame.empty:SetPoint("CENTER"); frame.empty:SetWidth(width - 80)
    frame.empty:SetTextColor(unpack(C.muted)); frame.empty:Hide()

    frame:SetScript("OnHide", function(self) if self.search then self.search:ClearFocus() end; HideTooltip() end)
    frame:SetScript("OnUpdate", function(self, elapsed)
        self.characterElapsed = (self.characterElapsed or 0) + elapsed
        if self.characterElapsed >= 1 then
            self.characterElapsed = 0
            if self.model then RefreshCharacterInfo(self) end
        end
    end)
    if UISpecialFrames then table.insert(UISpecialFrames, "OwnedItemsBrowserFrame") end
    UI.OnTheme(function()
        if frame:IsShown() then PaintRows() end
    end)
    O.SyncTheme()
    return frame
end

function O.RefreshBrowser(resetScroll)
    if not window or not window:IsShown() then return end
    local frame = window
    local filters = O.EnsureBrowserFilters()
    local allFiltersOn = true
    for group, checks in pairs(frame.filterChecks) do
        for key, check in pairs(checks) do
            local checked = filters[group][key] == true
            if not checked then allFiltersOn = false end
            check:SetChecked(checked)
        end
    end
    if frame.resetFilters then frame.resetFilters:SetHighlightBorder(not allFiltersOn) end
    if frame.UpdateSearchVisuals then frame.UpdateSearchVisuals() end

    frame.model = O.InventoryTable(frame.search:GetText(), frame.sortKey, frame.descending, filters, frame.exactName)
    local model = frame.model
    local offset = 0
    for i, column in ipairs(model.characters) do
        local header = frame.headers[i]
        if not header then header = Header(frame.headerSlide, CHAR_W, column.guid); frame.headers[i] = header end
        header.key, header.column = column.guid, column
        header.isCurrent = column.record == O.current
        header.name:SetText(O.Literal(column.name) .. (column.headerNeedsScan and "*" or ""))
        if column.headerNeedsScan then header.name:SetTextColor(1, 1, 0, 1) else header.name:SetTextColor(unpack(C.text)) end
        local measured = O.Call(header.name.GetUnboundedStringWidth, header.name) or O.Call(header.name.GetStringWidth, header.name)
        column.width = O.Number(measured) and measured >= 0 and max(CHAR_W, ceil(measured) + 34) or CHAR_W
        column.offset = offset; offset = offset + column.width
        header:SetWidth(column.width)
        header:ClearAllPoints(); header:SetPoint("TOPLEFT", column.offset, 0)
        header.name:SetWidth(column.width - 30)
        for _, label in ipairs({ header.detail, header.characterInfo, header.vendorValue }) do label:SetWidth(column.width - 20) end
        header.detail:SetText(O.Literal(column.realm)); header:Show()
        header.PaintState()
    end
    frame.itemHeader.PaintState()
    frame.totalHeader.PaintState()
    for i = #model.characters + 1, #frame.headers do frame.headers[i]:Hide() end

    frame.contentWidth = max(frame.characterWidth, offset)
    frame.headerContent:SetWidth(frame.contentWidth); frame.characterContent:SetWidth(frame.contentWidth)
    frame.headerSlide:SetSize(frame.contentWidth, HEADER_H)
    local contentHeight = max(frame.bodyHeight, #model.rows * ROW_H)
    frame.leftContent:SetHeight(contentHeight); frame.characterContent:SetHeight(contentHeight)
    frame.characterSlide:SetSize(frame.contentWidth, contentHeight)
    frame.characterSort:SetText("Characters: " .. O.CharacterSort().label)
    RefreshCharacterInfo(frame); RefreshGoldRow(frame)

    frame.maxVertical = max(0, contentHeight - frame.bodyHeight)
    frame.vertical:SetMinMaxValues(0, frame.maxVertical)
    frame.vertical:SetValue(resetScroll and 0 or min(frame.vertical:GetValue(), frame.maxVertical))
    frame.vertical:UpdateThumb(frame.bodyHeight, contentHeight)
    if frame.maxVertical > 0 then frame.vertical:Show() else frame.vertical:Hide() end

    local horizontal = max(0, frame.contentWidth - frame.characterWidth)
    frame.maxHorizontal = horizontal
    frame.horizontal:SetMinMaxValues(0, horizontal)
    local clampedH = min(frame.horizontal:GetValue(), horizontal)
    frame.horizontal:SetValue(clampedH)
    if frame.ApplyHorizontalScroll then frame.ApplyHorizontalScroll(clampedH) end
    frame.horizontal:UpdateThumb(frame.characterWidth, frame.contentWidth)
    if horizontal > 0 then frame.horizontal:Show() else frame.horizontal:Hide() end

    frame.status:SetText(#model.rows .. " / " .. model.totalRows .. " items  ·  " .. #model.characters .. " characters")
    if #model.rows == 0 then
        local message = "No items recorded yet. Log in to each character to include its inventory."
        if not O.current then message = "Waiting for your character's identity. Use /oi debug for scan status."
        elseif model.totalRows > 0 then message = "No items match your search and filters."
        elseif O.inventoryError then message = "Waiting for inventory data: " .. O.inventoryError .. "." end
        frame.empty:SetText(message)
        frame.empty:Show()
    else frame.empty:Hide() end
    PaintRows()
end

function O.ResetBrowserFilters()
    local filters = O.EnsureBrowserFilters()
    for _, entry in ipairs(O.TypeFilters) do filters.types[entry.key] = true end
    for _, entry in ipairs(O.QualityFilters) do filters.qualities[entry.id] = true end
    O.RefreshBrowser(true)
end

function O.BrowserChanged()
    if not window or not window:IsShown() or refreshQueued then return end
    if not C_Timer or type(C_Timer.After) ~= "function" then O.RefreshBrowser(); return end
    refreshQueued = true
    C_Timer.After(0.15, function() refreshQueued = false; O.RefreshBrowser() end)
end

function O.ToggleBrowser()
    if not O.db then return end
    local frame = window or Create()
    if frame:IsShown() then frame:Hide()
    else O.Scan(); O.RequestPlayed(); frame:Show(); O.RefreshBrowser() end
end

-- Manage Recorded Characters sub-window & Delete Confirmation Dialog
local charsWindow, confirmWindow

local function CountRecordedItems(record)
    local seen = {}
    if O.Table(record.inventory) then
        for id, qty in pairs(record.inventory) do
            if O.Integer(qty) and qty > 0 then seen[id] = true end
        end
    end
    if O.Table(record.bank) then
        for id, qty in pairs(record.bank) do
            if O.Integer(qty) and qty > 0 then seen[id] = true end
        end
    end
    local count = 0
    for _ in pairs(seen) do count = count + 1 end
    return count
end

local function EnsureConfirmDialog()
    if confirmWindow then return confirmWindow end
    local dlg = CreateFrame("Frame", "OwnedItemsConfirmDeleteFrame", UIParent)
    confirmWindow = dlg
    dlg:Hide()
    dlg:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
    UI.BuildChrome(dlg, "OWNED ITEMS", 396, 188, function() dlg:Hide() end)
    dlg:SetFrameStrata("FULLSCREEN_DIALOG")
    local sub = UI.Font(dlg.header, 9.5, C.dim, "LEFT")
    sub:SetPoint("LEFT", dlg.versionPill, "RIGHT", 10, 0)
    sub:SetText("CONFIRM REMOVAL")
    dlg.drag:SetScript("OnDragStart", function() dlg:StartMoving() end)
    dlg.drag:SetScript("OnDragStop", function() dlg:StopMovingOrSizing() end)

    local prompt = Label(dlg, 11, "CENTER", true)
    prompt:SetPoint("TOPLEFT", dlg, "TOPLEFT", 18, -58)
    prompt:SetPoint("TOPRIGHT", dlg, "TOPRIGHT", -18, -58)
    prompt:SetText("Remove saved inventory data for:")
    prompt:SetTextColor(unpack(C.muted))

    local targetName = Label(dlg, 13, "CENTER", true)
    targetName:SetPoint("TOPLEFT", prompt, "BOTTOMLEFT", 0, -6)
    targetName:SetPoint("TOPRIGHT", prompt, "BOTTOMRIGHT", 0, -6)
    targetName:SetTextColor(unpack(C.text))

    local detail = Label(dlg, 10, "CENTER", true)
    detail:SetPoint("TOPLEFT", targetName, "BOTTOMLEFT", 0, -8)
    detail:SetPoint("TOPRIGHT", targetName, "BOTTOMRIGHT", 0, -8)
    detail:SetText("This removes its cached bags, bank, and gold from Owned Items. Log in to that character again if you ever want to re-record it.")
    detail:SetTextColor(unpack(C.dim))

    local footer = CreateFrame("Frame", nil, dlg)
    footer:SetPoint("BOTTOMLEFT", dlg, "BOTTOMLEFT", 2, 2)
    footer:SetPoint("BOTTOMRIGHT", dlg, "BOTTOMRIGHT", -2, 2)
    footer:SetHeight(42)
    footer.bg = UI.Fill(footer, "BACKGROUND", C.chrome); footer.bg:SetAllPoints()
    footer.divider = UI.Fill(footer, "BORDER", C.hairline)
    footer.divider:SetPoint("TOPLEFT", footer, "TOPLEFT", 0, 0)
    footer.divider:SetPoint("TOPRIGHT", footer, "TOPRIGHT", 0, 0); footer.divider:SetHeight(1)

    local confirmBtn = UI.AlloyButton(footer, "Delete Character", 132, 24, function()
        local guid = dlg.pendingGuid
        dlg.pendingGuid = nil
        dlg:Hide()
        if guid then
            local ok, record = O.DeleteCharacter(guid)
            if ok and O.Table(record) then
                O.Say("Removed cached character " .. O.Literal(O.FullName(record)) .. ".")
            end
        end
    end, "accent")
    confirmBtn:SetPoint("RIGHT", footer, "RIGHT", -14, 0)

    local cancelBtn = UI.AlloyButton(footer, "Cancel", 86, 24, function()
        dlg.pendingGuid = nil
        dlg:Hide()
    end)
    cancelBtn:SetPoint("RIGHT", confirmBtn, "LEFT", -8, 0)

    dlg.prompt, dlg.targetName, dlg.detail = prompt, targetName, detail
    dlg.confirmBtn, dlg.cancelBtn = confirmBtn, cancelBtn
    if UISpecialFrames then table.insert(UISpecialFrames, "OwnedItemsConfirmDeleteFrame") end
    return dlg
end

function O.ConfirmDeleteCharacter(guid)
    if not O.db or not O.Table(O.db.characters) or not O.Text(guid) then return false end
    if O.current and O.current.guid == guid then return false end
    local record = O.db.characters[guid]
    if not O.Table(record) then return false end
    local dlg = EnsureConfirmDialog()
    dlg.pendingGuid = guid
    dlg.targetName:SetText(O.Literal(O.FullName(record)))
    dlg:Show()
    if dlg.Raise then dlg:Raise() end
    return true
end

local CHAR_ROW_H = 44

local function CreateCharacterRow(parent, width)
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(width, CHAR_ROW_H)
    row.bg = UI.Fill(row, "BACKGROUND", C.rowOdd); row.bg:SetAllPoints()
    row.rule = UI.Fill(row, "BORDER", C.rowRule)
    row.rule:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 0)
    row.rule:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", 0, 0); row.rule:SetHeight(1)
    row.stripe = UI.Fill(row, "OVERLAY", C.hairline)
    row.stripe:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0)
    row.stripe:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 1); row.stripe:SetWidth(3)

    row.name = Label(row, 11.5)
    row.name:SetPoint("TOPLEFT", row, "TOPLEFT", 12, -7)
    row.name:SetPoint("TOPRIGHT", row, "TOPRIGHT", -90, -7)

    row.meta = Label(row, 9.5)
    row.meta:SetPoint("TOPLEFT", row, "TOPLEFT", 12, -24)
    row.meta:SetPoint("TOPRIGHT", row, "TOPRIGHT", -90, -24)
    row.meta:SetTextColor(unpack(C.muted))

    row.activeTag = Label(row, 9.5, "RIGHT")
    row.activeTag:SetPoint("RIGHT", row, "RIGHT", -12, 0)
    row.activeTag:SetWidth(68)
    row.activeTag:SetText("Current")
    row.activeTag:SetTextColor(unpack(C.accentBright))
    row.activeTag:Hide()

    row.deleteBtn = UI.AlloyButton(row, "Delete", 64, 22, function()
        if row.guid then O.ConfirmDeleteCharacter(row.guid) end
    end)
    row.deleteBtn:SetPoint("RIGHT", row, "RIGHT", -10, 0)
    row.deleteBtn:Hide()

    function row.PaintState()
        local odd = (row.rowIndex or 1) % 2 == 1
        row.bg:SetColorTexture(unpack(odd and C.rowOdd or C.rowEven))
        row.stripe:SetColorTexture(unpack(row.isCurrent and C.accent or C.hairline))
        row.activeTag:SetTextColor(unpack(C.accentBright))
    end
    UI.OnTheme(row.PaintState)
    return row
end

local function EnsureCharactersWindow()
    if charsWindow then return charsWindow end
    local win = CreateFrame("Frame", "OwnedItemsCharactersFrame", UIParent)
    charsWindow = win
    win:Hide()
    win:SetPoint("CENTER", UIParent, "CENTER", 0, 10)
    UI.BuildChrome(win, "OWNED ITEMS", 520, 440, function() win:Hide() end)
    local sub = UI.Font(win.header, 9.5, C.dim, "LEFT")
    sub:SetPoint("LEFT", win.versionPill, "RIGHT", 10, 0)
    sub:SetText("MANAGE CHARACTERS")
    win.drag:SetScript("OnDragStart", function() win:StartMoving() end)
    win.drag:SetScript("OnDragStop", function() win:StopMovingOrSizing() end)

    local note = Label(win, 10, "LEFT", true)
    note:SetPoint("TOPLEFT", win, "TOPLEFT", PAD_X, -54)
    note:SetPoint("TOPRIGHT", win, "TOPRIGHT", -PAD_X, -54)
    note:SetText("WoW does not notify addons when characters are deleted. Remove any deleted or unwanted alt snapshot below.")
    note:SetTextColor(unpack(C.muted))

    local wellTop, wellBot = 86, 48
    local well = CreateFrame("Frame", nil, win)
    well:SetPoint("TOPLEFT", win, "TOPLEFT", PAD_X, -wellTop)
    well:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -PAD_X, wellBot)
    UI.Level(well, win, 1)
    well.bg = UI.Fill(well, "BACKGROUND", C.well); well.bg:SetAllPoints()
    well.outer = UI.Border(well, C.black, 1, "BORDER", 0)
    well.inner = UI.Border(well, C.border, 1, "ARTWORK", 1)

    local viewW = 520 - PAD_X * 2 - 18
    local viewH = 440 - wellTop - wellBot - 4
    local scroll, content = Viewport(well, 2, -2, viewW, viewH, 2)
    local vbar = UI.ScrollBar(well, "VERTICAL", SCROLL_W, viewH, function(_, value)
        scroll:SetVerticalScroll(value)
    end)
    vbar:SetPoint("TOPRIGHT", well, "TOPRIGHT", -4, -2)
    UI.Level(vbar, well, 4)

    local function Wheel(_, delta)
        vbar:SetValue(max(0, min(win.maxScroll or 0, (vbar:GetValue() or 0) - delta * CHAR_ROW_H * 2)))
    end
    for _, target in ipairs({ well, scroll, vbar }) do
        target:EnableMouseWheel(true); target:SetScript("OnMouseWheel", Wheel)
    end

    local footer = CreateFrame("Frame", nil, win)
    footer:SetPoint("BOTTOMLEFT", win, "BOTTOMLEFT", 2, 2)
    footer:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -2, 2)
    footer:SetHeight(40)
    footer.bg = UI.Fill(footer, "BACKGROUND", C.chrome); footer.bg:SetAllPoints()
    footer.divider = UI.Fill(footer, "BORDER", C.hairline)
    footer.divider:SetPoint("TOPLEFT", footer, "TOPLEFT", 0, 0)
    footer.divider:SetPoint("TOPRIGHT", footer, "TOPRIGHT", 0, 0); footer.divider:SetHeight(1)

    local countLabel = Label(footer, 10)
    countLabel:SetPoint("LEFT", footer, "LEFT", 14, 0)
    countLabel:SetTextColor(unpack(C.muted))

    local closeBtn = UI.AlloyButton(footer, "Close", 78, 24, function() win:Hide() end)
    closeBtn:SetPoint("RIGHT", footer, "RIGHT", -14, 0)

    win.well, win.scroll, win.content, win.vbar = well, scroll, content, vbar
    win.viewW, win.viewH, win.countLabel, win.closeBtn = viewW, viewH, countLabel, closeBtn
    win.rows = {}
    win:SetScript("OnHide", function()
        if confirmWindow and confirmWindow:IsShown() then
            confirmWindow.pendingGuid = nil
            confirmWindow:Hide()
        end
    end)
    if UISpecialFrames then table.insert(UISpecialFrames, "OwnedItemsCharactersFrame") end
    O.SyncTheme()
    return win
end

function O.RefreshCharactersWindow()
    if not charsWindow or not charsWindow:IsShown() then return end
    local win = charsWindow
    local list = O.ListSavedCharacters()
    for i, entry in ipairs(list) do
        local row = win.rows[i]
        if not row then
            row = CreateCharacterRow(win.content, win.viewW)
            win.rows[i] = row
        end
        local record = entry.record
        local profile = O.CharacterInfo(record)
        local itemCount = CountRecordedItems(record)
        row.guid = entry.guid
        row.isCurrent = entry.isCurrent
        row.rowIndex = i
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", win.content, "TOPLEFT", 0, -(i - 1) * CHAR_ROW_H)
        local title = O.Literal(O.FullName(record))
        if not entry.isCurrent and not entry.compatible then
            title = title .. "  |cff808a9d(Other Realm/Faction)|r"
        end
        row.name:SetText(title)
        local meta = "Lv " .. (profile.level or "--") .. "  ·  " ..
            BalanceText(record.money, O.MoneyKnown(record), false) .. "  ·  " ..
            O.Format(itemCount) .. (itemCount == 1 and " item" or " items")
        if record.imported then meta = meta .. "  ·  Imported" end
        row.meta:SetText(meta)
        if entry.isCurrent then
            row.activeTag:Show(); row.deleteBtn:Hide()
        else
            row.activeTag:Hide(); row.deleteBtn:Show()
        end
        row.PaintState()
        row:Show()
    end
    for i = #list + 1, #win.rows do
        win.rows[i].guid = nil
        win.rows[i]:Hide()
    end
    local contentH = max(win.viewH, #list * CHAR_ROW_H)
    win.content:SetSize(win.viewW, contentH)
    win.maxScroll = max(0, contentH - win.viewH)
    win.vbar:SetMinMaxValues(0, win.maxScroll)
    win.vbar:SetValue(min(win.vbar:GetValue() or 0, win.maxScroll))
    win.vbar:UpdateThumb(win.viewH, contentH)
    if win.maxScroll > 0 then win.vbar:Show() else win.vbar:Hide() end
    win.countLabel:SetText(#list .. (#list == 1 and " recorded character" or " recorded characters"))
end

function O.OpenCharactersWindow()
    if not O.db then return end
    local win = EnsureCharactersWindow()
    win:Show()
    if win.Raise then win:Raise() end
    O.RefreshCharactersWindow()
end

function O.InitializeBrowser()
    if not O.Table(O.db.browser) then O.db.browser = {} end
    if not O.Number(O.db.browser.x) then O.db.browser.x = 0 end
    if not O.Number(O.db.browser.y) then O.db.browser.y = 0 end
    O.db.browser.characterSort = O.CharacterSort().key
    O.EnsureBrowserFilters()
    if type(O.db.showMinimapButton) ~= "boolean" then O.db.showMinimapButton = true end
    if not O.Number(O.db.minimapAngle) then O.db.minimapAngle = 310 end
    O.db.minimapAngle = O.db.minimapAngle % 360
    O.RefreshMinimap()
    O.SyncTheme()
end
