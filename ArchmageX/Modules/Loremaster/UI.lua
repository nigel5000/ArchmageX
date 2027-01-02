local _, _AMX = ...; local L = _AMX and _AMX.Module and _AMX.Module("Loremaster") or _AMX
local unpack = unpack or table.unpack
local ceil, floor, max, min = math.ceil, math.floor, math.max, math.min
local FONT_PATH = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"

local DEFAULT_ACCENT = { r = 0.910, g = 0.129, b = 0.153 }
local C = {
    black        = { 0.000, 0.000, 0.000, 1.00 },
    hull         = { 0.028, 0.032, 0.041, 1.00 },
    chrome       = { 0.048, 0.054, 0.068, 1.00 },
    well         = { 0.018, 0.021, 0.028, 0.98 },
    card         = { 0.046, 0.052, 0.064, 0.98 },
    cardHover    = { 0.088, 0.082, 0.100, 0.99 },
    drawer       = { 0.026, 0.030, 0.038, 0.98 },
    subDrawer    = { 0.019, 0.022, 0.029, 0.98 },
    border       = { 0.188, 0.206, 0.244, 0.96 },
    hairline     = { 0.118, 0.130, 0.158, 0.90 },
    stepRule     = { 0.086, 0.096, 0.118, 0.65 },
    rail         = { 0.220, 0.245, 0.295, 0.72 },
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
    sheen        = { 1.000, 1.000, 1.000, 0.05 },
    thumbScroll  = { 0.820, 0.165, 0.192, 0.70 },
    thumbScrollH = { 1.000, 0.294, 0.318, 0.95 },
    green        = { 0.173, 0.847, 0.471, 1.00 },
    greenBg      = { 0.048, 0.148, 0.092, 0.96 },
    greenBorder  = { 0.173, 0.690, 0.388, 0.85 },
    amber        = { 0.961, 0.722, 0.180, 1.00 },
    amberBg      = { 0.165, 0.122, 0.036, 0.96 },
    amberBorder  = { 0.780, 0.560, 0.140, 0.85 },
    amberBtnHov  = { 0.255, 0.188, 0.055, 0.98 },
    amberBtnDn   = { 0.115, 0.084, 0.025, 0.98 },
    amberBright  = { 1.000, 0.840, 0.360, 1.00 },
    blue         = { 0.298, 0.659, 1.000, 1.00 },
    blueBg       = { 0.048, 0.112, 0.195, 0.96 },
    blueBorder   = { 0.235, 0.520, 0.820, 0.85 },
    slate        = { 0.630, 0.670, 0.735, 1.00 },
    slateBg      = { 0.082, 0.090, 0.110, 0.96 },
    slateBorder  = { 0.240, 0.265, 0.315, 0.85 },
    skipped      = { 0.500, 0.530, 0.590, 1.00 },
    skippedBg    = { 0.048, 0.052, 0.064, 0.90 },
    skippedBorder = { 0.165, 0.180, 0.215, 0.75 },
    red          = { 0.910, 0.231, 0.271, 1.00 },
    diffRed      = { 1.000, 0.200, 0.200, 1.00 },
    diffYellow   = { 1.000, 0.820, 0.000, 1.00 },
    diffGreen    = { 0.250, 0.780, 0.250, 1.00 },
    diffGrey     = { 0.540, 0.570, 0.620, 1.00 },
    alliance     = { 0.310, 0.620, 1.000, 1.00 },
    horde        = { 0.920, 0.260, 0.260, 1.00 },
}

local UI = { C = C }
L.UI = UI
local themeHooks = {}

local function Dash(s)
    return type(s) == "string" and (s:gsub(" \194\183 ", " - ")) or ""
end

local function Clamp01(v) return max(0, min(1, v or 0)) end
local function SetRGBA(dst, r, g, b, a)
    dst[1], dst[2], dst[3], dst[4] = Clamp01(r), Clamp01(g), Clamp01(b), a or 1
end

local function OnTheme(fn)
    for _, existing in ipairs(themeHooks) do
        if existing == fn then return end
    end
    themeHooks[#themeHooks + 1] = fn
end

local function ReadThemeRGB()
    local hub = _G.ArchmageX
    if hub and type(hub.GetActiveTheme) == "function" then
        local ok, theme = pcall(hub.GetActiveTheme, hub)
        if ok and type(theme) == "table" and L.Number(theme.r) and L.Number(theme.g) and L.Number(theme.b) then
            return theme.r, theme.g, theme.b
        end
    end
    return DEFAULT_ACCENT.r, DEFAULT_ACCENT.g, DEFAULT_ACCENT.b
end

function L.RefreshTheme()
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
    SetRGBA(C.cardHover,    0.056 + r * 0.048, 0.062 + g * 0.040, 0.076 + b * 0.044, 0.99)
    SetRGBA(C.btnHover,     0.110 + r * 0.055, 0.116 + g * 0.048, 0.134 + b * 0.050, 1.00)
    SetRGBA(C.thumbScroll,  r * 0.85 + 0.05, g * 0.85 + 0.05, b * 0.85 + 0.05, 0.70)
    SetRGBA(C.thumbScrollH, br, bg, bb, 0.95)
    for _, fn in ipairs(themeHooks) do pcall(fn) end
end

function L.SyncTheme()
    local hub = _G.ArchmageX
    if not L._themeCb then
        L._themeCb = function() L.RefreshTheme() end
    end
    if hub and type(hub.OnThemeChange) == "function" then
        pcall(hub.OnThemeChange, hub, L._themeCb)
    end
    L.RefreshTheme()
end

local function Snap(tex)
    if tex.SetSnapToPixelGrid then tex:SetSnapToPixelGrid(true) end
    if tex.SetTexelSnappingBias then tex:SetTexelSnappingBias(0) end
    return tex
end

local function Fill(parent, layer, color, sublevel)
    local tex = Snap(parent:CreateTexture(nil, layer or "BACKGROUND", nil, sublevel))
    tex:SetColorTexture(unpack(color))
    return tex
end

local function Border(target, color, thickness, layer, inset, sublevel)
    local t, i = thickness or 1, inset or 0
    local top = Fill(target, layer or "BORDER", color, sublevel); top:SetPoint("TOPLEFT", i, -i); top:SetPoint("TOPRIGHT", -i, -i); top:SetHeight(t)
    local bottom = Fill(target, layer or "BORDER", color, sublevel); bottom:SetPoint("BOTTOMLEFT", i, i); bottom:SetPoint("BOTTOMRIGHT", -i, i); bottom:SetHeight(t)
    local left = Fill(target, layer or "BORDER", color, sublevel); left:SetPoint("TOPLEFT", i, -i - t); left:SetPoint("BOTTOMLEFT", i, i + t); left:SetWidth(t)
    local right = Fill(target, layer or "BORDER", color, sublevel); right:SetPoint("TOPRIGHT", -i, -i - t); right:SetPoint("BOTTOMRIGHT", -i, i + t); right:SetWidth(t)
    local edges = { top = top, bottom = bottom, left = left, right = right }
    function edges:SetColor(c)
        local r, g, b, a = unpack(c)
        top:SetColorTexture(r, g, b, a); bottom:SetColorTexture(r, g, b, a)
        left:SetColorTexture(r, g, b, a); right:SetColorTexture(r, g, b, a)
    end
    return edges
end

local function Level(target, base, offset)
    if target and target.SetFrameLevel then
        local root = type(base) == "number" and base or (L.Read(base and base.GetFrameLevel, base) or 1)
        pcall(target.SetFrameLevel, target, root + (offset or 0))
    end
    return target
end

local function Font(parent, size, color, justify, wrap)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetFont(FONT_PATH, size or 11, "")
    fs:SetJustifyH(justify or "LEFT")
    fs:SetWordWrap(wrap == true)
    fs:SetTextColor(unpack(color or C.text))
    if fs.SetShadowOffset then fs:SetShadowOffset(1, -1) end
    if fs.SetShadowColor then fs:SetShadowColor(0, 0, 0, 0.85) end
    return fs
end

local function CornerTicks(target, color, lenH, lenV, thickness, inset, levelOffset)
    local overlay = CreateFrame("Frame", nil, target)
    overlay:SetAllPoints(target)
    overlay:EnableMouse(false)
    Level(overlay, target, levelOffset or 8)
    local lh, lv, t, i = lenH or 9, lenV or 7, thickness or 1, inset or 2
    local parts = {}
    for _, spec in ipairs({ { "TOPLEFT", i, -i }, { "TOPRIGHT", -i, -i }, { "BOTTOMLEFT", i, i }, { "BOTTOMRIGHT", -i, i } }) do
        local pt, ox, oy = spec[1], spec[2], spec[3]
        local h = Fill(overlay, "OVERLAY", color); h:SetPoint(pt, ox, oy); h:SetSize(lh, t)
        local v = Fill(overlay, "OVERLAY", color); v:SetPoint(pt, ox, oy); v:SetSize(t, lv)
        parts[#parts + 1] = h; parts[#parts + 1] = v
    end
    function overlay:SetColor(c)
        local r, g, b, a = unpack(c)
        for _, tex in ipairs(parts) do tex:SetColorTexture(r, g, b, a) end
    end
    return overlay
end

local function AlloyButton(parent, labelText, width, height, click, style, fontSize, onEnterCb, onLeaveCb)
    local btn = CreateFrame("Button", nil, parent)
    btn:SetSize(width, height or 22)
    btn:EnableMouse(true)
    local isAccent = style == "accent"
    local bg = Fill(btn, "BACKGROUND", isAccent and C.accentBtn or C.btn)
    bg:SetAllPoints()
    local sheen = Fill(btn, "BORDER", C.sheen)
    sheen:SetPoint("TOPLEFT", 1, -1); sheen:SetPoint("TOPRIGHT", -1, -1); sheen:SetHeight(1)
    local border = Border(btn, isAccent and C.accentSoft or C.border, 1, "BORDER", 0)
    local text = Font(btn, fontSize or 10, C.text, "CENTER")
    text:SetPoint("LEFT", 4, 0); text:SetPoint("RIGHT", -4, 0)
    text:SetText(labelText or "")
    btn.bg, btn.border, btn.text = bg, border, text
    local hovered, active = false, false
    local function Paint()
        local accentMode = isAccent or active
        if accentMode then
            bg:SetColorTexture(unpack(hovered and C.accentBtnHov or C.accentBtn))
            border:SetColor(hovered and C.accentBright or C.accentSoft)
            text:SetTextColor(1, 1, 1, 1)
        else
            bg:SetColorTexture(unpack(hovered and C.btnHover or C.btn))
            border:SetColor(hovered and C.accentSoft or C.border)
            text:SetTextColor(unpack(C.text))
        end
    end
    function btn:SetText(value) text:SetText(value) end
    function btn:SetActive(flag) active = flag == true; Paint() end
    function btn:IsActive() return active end
    btn:SetScript("OnEnter", function(self) hovered = true; Paint(); if onEnterCb then onEnterCb(self) end end)
    btn:SetScript("OnLeave", function(self) hovered = false; Paint(); if onLeaveCb then onLeaveCb(self) end end)
    btn:SetScript("OnMouseDown", function() bg:SetColorTexture(unpack((isAccent or active) and C.accentBtnDn or C.btnDown)) end)
    btn:SetScript("OnMouseUp", Paint)
    btn:SetScript("OnClick", click)
    OnTheme(Paint)
    Paint()
    return btn
end

local function CloseButton(parent, size, click)
    local s = size or 22
    local btn = CreateFrame("Button", nil, parent)
    btn:SetSize(s, s)
    btn:EnableMouse(true)
    local bg = Fill(btn, "BACKGROUND", C.btn); bg:SetAllPoints()
    local border = Border(btn, C.border, 1, "BORDER", 0)
    local glyph = Font(btn, 12, C.text, "CENTER")
    glyph:SetPoint("CENTER", 0, 1); glyph:SetText("x")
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
    OnTheme(function() Paint(false) end)
    Paint(false)
    return btn
end

local function ScrollBar(parent, width, height, changed)
    local bar = CreateFrame("Frame", nil, parent)
    bar:SetSize(width, height)
    bar:EnableMouse(true)
    bar.orientation = "VERTICAL"
    bar.bg = Fill(bar, "BACKGROUND", C.well); bar.bg:SetAllPoints()
    bar.border = Border(bar, C.hairline, 1, "BORDER", 0)

    local thumb = CreateFrame("Button", nil, bar)
    thumb:EnableMouse(true)
    if thumb.SetFrameLevel then
        local lvl = L.Read(bar.GetFrameLevel, bar)
        thumb:SetFrameLevel((L.Number(lvl) and lvl or 1) + 1)
    end
    thumb.fill = Fill(thumb, "OVERLAY", C.thumbScroll)
    thumb.fill:SetAllPoints()
    bar.thumb = thumb

    local minVal, maxVal, curVal, stepVal = 0, 0, 0, 1
    local thumbLen = 36
    local thumbOffset = 0
    local onValueChanged = changed
    local dragging = false
    local dragStartY, dragStartOffset = 0, 0
    bar.hovered = false
    thumb.hovered = false
    bar.thumbOffset = 0

    local function BarSpan()
        local span = L.Read(bar.GetHeight, bar) or height
        return max(30, span or 30)
    end
    local function BarCross()
        local cross = L.Read(bar.GetWidth, bar) or width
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
        local clampedLen = max(24, min(inner, thumbLen))
        thumbLen = clampedLen
        local travel = max(0, inner - clampedLen)
        local range = maxVal - minVal
        local frac = (range > 0) and ((curVal - minVal) / range) or 0
        thumbOffset = floor(max(0, min(1, frac)) * travel + 0.5)
        bar.thumbOffset = thumbOffset
        thumb:ClearAllPoints()
        thumb:SetSize(cross, clampedLen)
        thumb:SetPoint("TOP", bar, "TOP", 0, -(1 + thumbOffset))
    end

    local function CursorY()
        if type(GetCursorPosition) ~= "function" then return 0 end
        local _, cy = GetCursorPosition()
        local scale = L.Read(bar.GetEffectiveScale, bar)
        if not L.Number(scale) or scale <= 0 then scale = 1 end
        return (cy or 0) / scale
    end

    local function StopDrag()
        if not dragging then return end
        dragging = false
        bar:SetScript("OnUpdate", nil)
        Paint()
    end

    local function BeginDrag(startY, startOffset)
        if maxVal <= minVal or Travel() <= 0 then return end
        dragging = true
        dragStartY = startY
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
            local cy = CursorY()
            local delta = dragStartY - cy
            local nextOffset = max(0, min(travel, dragStartOffset + delta))
            bar:SetValue(minVal + (nextOffset / travel) * range)
        end)
    end

    function bar:SetOrientation(o) bar.orientation = o end
    function bar:GetThumbTexture() return thumb.fill end
    function bar:SetValueStep(s) if L.Number(s) and s >= 0 then stepVal = s end end
    function bar:SetObeyStepOnDrag() end
    function bar:GetMinMaxValues() return minVal, maxVal end
    function bar:GetValue() return curVal end

    function bar:SetMinMaxValues(lo, hi)
        minVal = L.Number(lo) and lo or 0
        maxVal = L.Number(hi) and max(minVal, hi) or minVal
        local prev = curVal
        if curVal < minVal then curVal = minVal
        elseif curVal > maxVal then curVal = maxVal end
        PositionThumb()
        if prev ~= curVal and type(onValueChanged) == "function" then
            onValueChanged(bar, curVal)
        end
    end

    function bar:SetValue(v)
        local nextVal = L.Number(v) and v or minVal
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
        local ratio = max(0.12, min(0.85, (viewSpan or 1) / max(1, contentSpan or 1)))
        local inner = InnerSpan()
        local maxThumb = max(24, inner - 16)
        thumbLen = max(24, min(maxThumb, floor(inner * ratio)))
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

    local function OnWheel(_, delta)
        bar:SetValue(curVal - (delta or 0) * 44)
    end
    bar:EnableMouseWheel(true)
    thumb:EnableMouseWheel(true)
    origSetScript(bar, "OnMouseWheel", OnWheel)
    thumb:SetScript("OnMouseWheel", OnWheel)

    thumb:SetScript("OnMouseDown", function(_, button)
        if button ~= "LeftButton" then return end
        BeginDrag(CursorY(), thumbOffset)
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
        local top = L.Read(bar.GetTop, bar)
        if not L.Number(top) then return end
        local cy = CursorY()
        local targetOffset = max(0, min(travel, (top - cy - 1) - thumbLen * 0.5))
        bar:SetValue(minVal + (targetOffset / travel) * range)
        BeginDrag(cy, thumbOffset)
    end)
    origSetScript(bar, "OnMouseUp", function(_, button)
        if button == "LeftButton" then StopDrag() end
    end)
    origSetScript(bar, "OnHide", StopDrag)
    origSetScript(bar, "OnEnter", function() bar.hovered = true; Paint() end)
    origSetScript(bar, "OnLeave", function() bar.hovered = false; Paint() end)

    OnTheme(Paint)
    PositionThumb()
    Paint()
    return bar
end

local function QuestStatusPalette(status)
    if status == "completed" then return C.green, C.greenBg, C.greenBorder, "COMPLETED" end
    if status == "done" then return C.green, C.greenBg, C.greenBorder, "DONE" end
    if status == "in_progress" then return C.amber, C.amberBg, C.amberBorder, "IN PROGRESS" end
    if status == "on_quest" then return C.blue, C.blueBg, C.blueBorder, "ON QUEST" end
    if status == "skipped" then return C.skipped, C.skippedBg, C.skippedBorder, "SKIPPED" end
    return C.slate, C.slateBg, C.slateBorder, "NOT ACQUIRED"
end

local function DungeonStatusPalette(status)
    if status == "completed" then return C.green, C.greenBg, C.greenBorder end
    if status == "in_progress" then return C.amber, C.amberBg, C.amberBorder end
    if status == "on_quest" then return C.blue, C.blueBg, C.blueBorder end
    if status == "pending" then return C.slate, C.slateBg, C.slateBorder end
    return C.accentSoft, C.accentPill, C.accentDim
end

local function DungeonLevelColor(diff)
    if diff == "red" then return C.diffRed end
    if diff == "green" then return C.diffGreen end
    if diff == "grey" then return C.diffGrey end
    return C.diffYellow
end

local function SavePosition(frame)
    if not L.db then return end
    local cx, cy = L.Read(frame.GetCenter, frame)
    local ux, uy = L.Read(UIParent.GetCenter, UIParent)
    if L.Number(cx) and L.Number(cy) and L.Number(ux) and L.Number(uy) then
        L.db.x, L.db.y = floor(cx - ux + 0.5), floor(cy - uy + 0.5)
    end
end

function L.ResetPosition()
    if not L.window then return end
    L.window:ClearAllPoints()
    L.window:SetPoint("CENTER", UIParent, "CENTER", L.db and L.db.x or 0, L.db and L.db.y or 0)
end

function L.ResetScroll()
    local w = L.window
    if not w or not w.scroll then return end
    w.scroll:SetValue(0)
    if w.content and w.clip then
        w.content:ClearAllPoints()
        w.content:SetPoint("TOPLEFT", w.clip, "TOPLEFT", 0, 0)
    end
end

local function CreateSectionHeader(parent)
    local row = CreateFrame("Frame", nil, parent)
    row:SetHeight(24)
    local line = Fill(row, "BORDER", C.hairline)
    line:SetPoint("LEFT", 4, 0); line:SetPoint("RIGHT", -4, 0); line:SetHeight(1)
    local labelBg = Fill(row, "ARTWORK", C.well)
    labelBg:SetPoint("TOPLEFT", 0, 0); labelBg:SetSize(260, 24)
    local accent = Fill(row, "OVERLAY", C.accentDim)
    accent:SetPoint("LEFT", 2, 0); accent:SetSize(2, 12)
    local text = Font(row, 10, C.muted, "LEFT")
    text:SetPoint("LEFT", accent, "RIGHT", 7, 0)
    row.text, row.accent, row.line = text, accent, line
    OnTheme(function() accent:SetColorTexture(unpack(C.accentDim)) end)
    return row
end

local function ShowLocationTooltip(owner, loc)
    if not loc or not GameTooltip then return end
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:SetText(loc.npc or loc.zone, 1, 1, 1)
    local sub = string.format("%s (%.1f, %.1f)", loc.zone, loc.x, loc.y)
    if loc.isEntrance then sub = sub .. " (Dungeon Entrance)" end
    GameTooltip:AddLine(sub, 0.72, 0.78, 0.88, true)
    GameTooltip:AddLine("Left-Click: Open World Map & set TomTom waypoint", 0.173, 0.847, 0.471, true)
    GameTooltip:AddLine("Right-Click / Shift-Click: Copy /way command", 0.961, 0.722, 0.180, true)
    GameTooltip:Show()
end

local function HideLocationTooltip()
    if GameTooltip then GameTooltip:Hide() end
end

local function BindLocationClick(btn, textFS, onEnterCb, onLeaveCb)
    btn:EnableMouse(true)
    btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    btn:SetScript("OnEnter", function(self)
        if onEnterCb then onEnterCb(self) end
        if not self.loc then return end
        textFS:SetTextColor(unpack(C.accentBright))
        ShowLocationTooltip(self, self.loc)
    end)
    btn:SetScript("OnLeave", function(self)
        textFS:SetTextColor(unpack(C.muted))
        HideLocationTooltip()
        if onLeaveCb then onLeaveCb(self) end
    end)
    btn:SetScript("OnClick", function(self, button)
        if not self.loc then return end
        local forcePopup = (button == "RightButton") or (type(IsShiftKeyDown) == "function" and IsShiftKeyDown() == true)
        L.NavigateLocation(self.loc, forcePopup)
    end)
end

local function CreatePrereqRow(parent)
    local row = CreateFrame("Frame", nil, parent)
    row.bg = Fill(row, "BACKGROUND", C.subDrawer); row.bg:SetAllPoints()
    row.rule = Fill(row, "BORDER", C.stepRule)
    row.rule:SetPoint("TOPLEFT", 28, 0); row.rule:SetPoint("TOPRIGHT", -10, 0); row.rule:SetHeight(1)
    row.rail = Fill(row, "ARTWORK", C.rail)
    row.rail:SetPoint("TOPLEFT", 20, 0); row.rail:SetPoint("BOTTOMLEFT", 20, 0); row.rail:SetWidth(2)
    row.tick = Fill(row, "ARTWORK", C.rail)
    row.tick:SetPoint("TOPLEFT", 22, -13); row.tick:SetSize(6, 1)

    row.pill = CreateFrame("Frame", nil, row)
    row.pill:SetPoint("TOPLEFT", 30, -6); row.pill:SetSize(84, 14)
    row.pillBg = Fill(row.pill, "BACKGROUND", C.slateBg); row.pillBg:SetAllPoints()
    row.pillBorder = Border(row.pill, C.slateBorder, 1, "BORDER", 0)
    row.pillText = Font(row.pill, 8, C.slate, "CENTER"); row.pillText:SetAllPoints()

    row.title = Font(row, 10, C.text, "LEFT")
    row.title:SetPoint("TOPLEFT", row.pill, "TOPRIGHT", 8, 0)
    row.title:SetPoint("RIGHT", -16, 0)

    row.giverBtn = CreateFrame("Button", nil, row)
    row.giverBtn:SetPoint("TOPLEFT", row.title, "BOTTOMLEFT", 0, -2)
    row.giverBtn:SetPoint("RIGHT", -16, 0)
    row.giverBtn:SetHeight(13)

    row.giver = Font(row.giverBtn, 9, C.muted, "LEFT", true)
    row.giver:SetPoint("TOPLEFT", 0, 0)
    row.giver:SetPoint("RIGHT", 0, 0)
    BindLocationClick(row.giverBtn, row.giver)

    row.note = Font(row, 9, C.dim, "LEFT", true)
    row.note:SetPoint("TOPLEFT", row.giverBtn, "BOTTOMLEFT", 0, -1)
    row.note:SetPoint("RIGHT", -16, 0)
    return row
end

local function CreateQuestRow(parent)
    local row = CreateFrame("Frame", nil, parent)
    row:EnableMouse(true)
    row.bg = Fill(row, "BACKGROUND", C.drawer); row.bg:SetAllPoints()
    row.rule = Fill(row, "BORDER", C.stepRule)
    row.rule:SetPoint("TOPLEFT", 8, 0); row.rule:SetPoint("TOPRIGHT", -8, 0); row.rule:SetHeight(1)
    row.stripe = Fill(row, "ARTWORK", C.slate)
    row.stripe:SetPoint("TOPLEFT", 4, -4); row.stripe:SetPoint("BOTTOMLEFT", 4, 4); row.stripe:SetWidth(2)

    row.pill = CreateFrame("Frame", nil, row)
    row.pill:SetPoint("TOPLEFT", 12, -9); row.pill:SetSize(92, 16)
    row.pillBg = Fill(row.pill, "BACKGROUND", C.slateBg); row.pillBg:SetAllPoints()
    row.pillBorder = Border(row.pill, C.slateBorder, 1, "BORDER", 0)
    row.pillText = Font(row.pill, 8.5, C.slate, "CENTER"); row.pillText:SetAllPoints()

    -- Hover-only dark-yellow Share button directly below the status pill (acquired quests only)
    local shareBtn = CreateFrame("Button", nil, row)
    shareBtn:SetPoint("TOPLEFT", row.pill, "BOTTOMLEFT", 0, -5)
    shareBtn:SetSize(92, 16)
    shareBtn:EnableMouse(true)
    shareBtn.bg = Fill(shareBtn, "BACKGROUND", C.amberBg); shareBtn.bg:SetAllPoints()
    shareBtn.border = Border(shareBtn, C.amberBorder, 1, "BORDER", 0)
    shareBtn.text = Font(shareBtn, 8.5, C.amber, "CENTER"); shareBtn.text:SetAllPoints()
    shareBtn.text:SetText("SHARE")
    shareBtn:Hide()
    row.shareBtn = shareBtn

    row._hoverSelf = false
    row._hoverShare = false
    row._hoverGiver = false
    row._hoverPrereq = false
    row.canShowShare = false
    row.shareEnabled = false
    row.shareReason = nil

    function row.PaintShareBtn(pressed)
        if row.shareEnabled then
            if pressed then
                shareBtn.bg:SetColorTexture(unpack(C.amberBtnDn))
            else
                shareBtn.bg:SetColorTexture(unpack(row._hoverShare and C.amberBtnHov or C.amberBg))
            end
            shareBtn.border:SetColor(row._hoverShare and C.amber or C.amberBorder)
            shareBtn.text:SetTextColor(unpack(row._hoverShare and C.amberBright or C.amber))
        else
            shareBtn.bg:SetColorTexture(unpack(C.skippedBg))
            shareBtn.border:SetColor(C.skippedBorder)
            shareBtn.text:SetTextColor(unpack(C.dim))
        end
    end

    function row.SyncShareState()
        if row.canShowShare and row.shareQuestId and type(L.GetQuestShareState) == "function" then
            local canShare, reason = L.GetQuestShareState(row.shareQuestId, row.shareLogIndex)
            row.shareEnabled = canShare == true
            row.shareReason = reason
        else
            row.shareEnabled = false
            row.shareReason = nil
        end
        row.PaintShareBtn(false)
    end

    function row.UpdateHover()
        local hovered = row._hoverSelf or row._hoverShare or row._hoverGiver or row._hoverPrereq
            or (type(row.IsMouseOver) == "function" and L.Read(row.IsMouseOver, row) == true)
        if hovered and row.canShowShare then
            row.SyncShareState()
            shareBtn:Show()
        else
            shareBtn:Hide()
        end
    end

    row:SetScript("OnEnter", function()
        row._hoverSelf = true
        row.UpdateHover()
    end)
    row:SetScript("OnLeave", function()
        row._hoverSelf = false
        row.UpdateHover()
    end)
    row:SetScript("OnHide", function()
        row._hoverSelf = false
        row._hoverShare = false
        row._hoverGiver = false
        row._hoverPrereq = false
        shareBtn:Hide()
    end)

    shareBtn:SetScript("OnEnter", function(self)
        row._hoverShare = true
        row.UpdateHover()
        row.PaintShareBtn(false)
        if GameTooltip then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText("Share Quest", 1, 1, 1)
            if row.shareEnabled then
                local qName = row.shareQuestName or "this quest"
                GameTooltip:AddLine("Click to share " .. qName .. " with your party.", C.amber[1], C.amber[2], C.amber[3], true)
            else
                GameTooltip:AddLine(row.shareReason or "This quest cannot be shared.", C.muted[1], C.muted[2], C.muted[3], true)
            end
            GameTooltip:Show()
        end
    end)
    shareBtn:SetScript("OnLeave", function()
        row._hoverShare = false
        row.PaintShareBtn(false)
        row.UpdateHover()
        HideLocationTooltip()
    end)
    shareBtn:SetScript("OnMouseDown", function()
        if row.shareEnabled then row.PaintShareBtn(true) end
    end)
    shareBtn:SetScript("OnMouseUp", function()
        row.PaintShareBtn(false)
    end)
    shareBtn:SetScript("OnClick", function()
        row.SyncShareState()
        if row.shareEnabled and row.shareQuestId and type(L.ShareQuest) == "function" then
            L.ShareQuest(row.shareQuestId, row.shareQuestName, row.shareLogIndex)
        end
    end)

    row.prereqBtn = AlloyButton(row, "", 138, 17, function()
        if row.questId then L.TogglePrereqs(row.questId, row.prereqsExpanded) end
    end, nil, 8.5,
    function() row._hoverPrereq = true; row.UpdateHover() end,
    function() row._hoverPrereq = false; row.UpdateHover() end)
    row.prereqBtn:SetPoint("TOPRIGHT", -10, -8)
    row.prereqBtn:Hide()

    row.progText = Font(row, 9, C.amber, "RIGHT")
    row.progText:SetPoint("RIGHT", row.prereqBtn, "LEFT", -8, 0)

    row.title = Font(row, 11, C.text, "LEFT")
    row.title:SetPoint("TOPLEFT", row.pill, "TOPRIGHT", 8, -1)
    row.title:SetPoint("RIGHT", -160, 0)

    row.giverBtn = CreateFrame("Button", nil, row)
    row.giverBtn:SetPoint("TOPLEFT", row.title, "BOTTOMLEFT", 0, -4)
    row.giverBtn:SetPoint("RIGHT", -14, 0)
    row.giverBtn:SetHeight(14)

    row.giver = Font(row.giverBtn, 9.5, C.muted, "LEFT", true)
    row.giver:SetPoint("TOPLEFT", 0, 0)
    row.giver:SetPoint("RIGHT", 0, 0)
    BindLocationClick(row.giverBtn, row.giver,
        function() row._hoverGiver = true; row.UpdateHover() end,
        function() row._hoverGiver = false; row.UpdateHover() end)

    row.note = Font(row, 9.5, C.dim, "LEFT", true)
    row.note:SetPoint("TOPLEFT", row.giverBtn, "BOTTOMLEFT", 0, -3)
    row.note:SetPoint("RIGHT", -14, 0)
    return row
end

local function CreateDungeonCard(parent)
    local card = CreateFrame("Frame", nil, parent)
    card.bg = Fill(card, "BACKGROUND", C.card); card.bg:SetAllPoints()
    card.border = Border(card, C.border, 1, "BORDER", 0)
    card.stripe = Fill(card, "OVERLAY", C.accentSoft)
    card.stripe:SetPoint("TOPLEFT", 1, -1); card.stripe:SetPoint("BOTTOMLEFT", 1, 1); card.stripe:SetWidth(3)

    local head = CreateFrame("Button", nil, card)
    head:SetPoint("TOPLEFT", 0, 0); head:SetPoint("TOPRIGHT", 0, 0); head:SetHeight(56)
    head:EnableMouse(true)
    card.head = head

    local iconFrame = CreateFrame("Frame", nil, head)
    iconFrame:SetPoint("LEFT", 12, 0); iconFrame:SetSize(30, 30)
    iconFrame.border = Border(iconFrame, C.border, 1, "BORDER", 0)
    local icon = head:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", iconFrame, "TOPLEFT", 2, -2)
    icon:SetPoint("BOTTOMRIGHT", iconFrame, "BOTTOMRIGHT", -2, 2)
    if icon.SetTexCoord then icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
    card.icon = icon

    card.name = Font(head, 12.5, C.text, "LEFT")
    card.name:SetPoint("TOPLEFT", iconFrame, "TOPRIGHT", 10, -1)

    card.levelTag = Font(head, 10, C.accentBright, "LEFT")
    card.levelTag:SetPoint("LEFT", card.name, "RIGHT", 8, 0)

    card.meta = Font(head, 9.5, C.dim, "LEFT", false)
    card.meta:SetPoint("LEFT", card.levelTag, "RIGHT", 8, 0)
    card.meta:SetPoint("RIGHT", head, "RIGHT", -166, 0)

    card.subtitle = Font(head, 10, C.muted, "LEFT", false)
    card.subtitle:SetPoint("TOPLEFT", card.name, "BOTTOMLEFT", 0, -4)
    card.subtitle:SetPoint("RIGHT", head, "RIGHT", -166, 0)

    local chev = CreateFrame("Frame", nil, head)
    chev:SetPoint("RIGHT", -10, 0); chev:SetSize(22, 22)
    chev.bg = Fill(chev, "BACKGROUND", C.btn); chev.bg:SetAllPoints()
    chev.border = Border(chev, C.hairline, 1, "BORDER", 0)
    chev.text = Font(chev, 11, C.text, "CENTER"); chev.text:SetAllPoints()
    card.chev = chev

    local pill = CreateFrame("Frame", nil, head)
    pill:SetPoint("RIGHT", chev, "LEFT", -8, 0); pill:SetSize(112, 22)
    pill.bg = Fill(pill, "BACKGROUND", C.accentPill); pill.bg:SetAllPoints()
    pill.border = Border(pill, C.accentDim, 1, "BORDER", 0)
    pill.text = Font(pill, 9.5, C.accentBright, "CENTER"); pill.text:SetAllPoints()
    card.pill = pill

    card.pendingBanner = Font(card, 10, C.muted, "LEFT", true)
    card.pendingBanner:Hide()

    card.hovered = false
    local function PaintHover()
        card.bg:SetColorTexture(unpack(card.hovered and C.cardHover or C.card))
        chev.border:SetColor(card.hovered and C.accentSoft or C.hairline)
    end
    head:SetScript("OnEnter", function() card.hovered = true; PaintHover() end)
    head:SetScript("OnLeave", function() card.hovered = false; PaintHover() end)
    head:SetScript("OnClick", function() if card.dungeonId then L.ToggleDungeon(card.dungeonId) end end)
    OnTheme(PaintHover)

    return card
end

local function CreateSearchBox(parent, width, height)
    local box = CreateFrame("Frame", nil, parent)
    box:SetSize(width, height)
    box.bg = Fill(box, "BACKGROUND", C.chrome); box.bg:SetAllPoints()
    box.border = Border(box, C.border, 1, "BORDER", 0)

    local eb = CreateFrame("EditBox", nil, box)
    eb:SetPoint("TOPLEFT", 8, -2)
    eb:SetPoint("BOTTOMRIGHT", -24, 2)
    eb:SetAutoFocus(false)
    if eb.SetFont then eb:SetFont(FONT_PATH, 10, "") end
    if eb.SetTextColor then eb:SetTextColor(unpack(C.text)) end
    eb:SetMaxLetters(64)

    local ph = Font(box, 10, C.dim, "LEFT")
    ph:SetPoint("LEFT", 8, 0)
    ph:SetText("Search dungeon, quest, NPC, or prerequisite...")

    local clr = CreateFrame("Button", nil, box)
    clr:SetSize(16, 16)
    clr:SetPoint("RIGHT", -4, 0)
    clr:EnableMouse(true)
    local clrTxt = Font(clr, 10, C.muted, "CENTER"); clrTxt:SetAllPoints(); clrTxt:SetText("x")
    clr:Hide()

    local function SyncPlaceholder()
        local txt = eb.GetText and eb:GetText() or ""
        ph:SetShown(txt == "")
        clr:SetShown(txt ~= "")
    end

    eb:SetScript("OnTextChanged", function(self)
        SyncPlaceholder()
        if not box._suppress then
            L.SetSearch(self:GetText() or "")
        end
    end)
    eb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    eb:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    eb:SetScript("OnEditFocusGained", function() box.border:SetColor(C.accentSoft) end)
    eb:SetScript("OnEditFocusLost", function() box.border:SetColor(C.border) end)
    clr:SetScript("OnClick", function()
        eb:SetText("")
        eb:ClearFocus()
        L.SetSearch("")
    end)

    box.editBox = eb
    box.clearBtn = clr
    box.placeholder = ph
    function box:SetValue(v)
        self._suppress = true
        eb:SetText(v or "")
        self._suppress = false
        SyncPlaceholder()
    end
    return box
end

local function EnsureWindow()
    if L.window then return L.window end
    local w = CreateFrame("Frame", "LoremasterWindow", UIParent)
    L.window = w
    w:Hide()
    w:SetSize(1200, 675)
    w:SetFrameStrata("MEDIUM")
    if ArchmageX and ArchmageX.MakeToplevel then ArchmageX.MakeToplevel(w) elseif w.SetToplevel then w:SetToplevel(true) end
    w:SetClampedToScreen(true)
    w:SetMovable(true)
    w:EnableMouse(true)
    w:RegisterForDrag("LeftButton")
    w:SetScript("OnDragStart", function(self) self:StartMoving() end)
    w:SetScript("OnDragStop", function(self) self:StopMovingOrSizing(); SavePosition(self) end)
    w:SetScript("OnShow", function() L.RefreshUI() end)
    if UISpecialFrames then UISpecialFrames[#UISpecialFrames + 1] = "LoremasterWindow" end

    w.bg = Fill(w, "BACKGROUND", C.hull); w.bg:SetAllPoints()
    w.outerBorder = Border(w, C.black, 1, "BORDER", 0)
    w.innerBorder = Border(w, C.border, 1, "BORDER", 1)
    w.topStripe = Fill(w, "OVERLAY", C.accent)
    w.topStripe:SetPoint("TOPLEFT", 2, -2); w.topStripe:SetPoint("TOPRIGHT", -2, -2); w.topStripe:SetHeight(2)
    w.cornerTicks = CornerTicks(w, C.accentDim, 9, 7, 1, 2, 10)

    -- Header
    local header = CreateFrame("Frame", nil, w)
    Level(header, w, 1)
    header:SetPoint("TOPLEFT", 2, -4); header:SetPoint("TOPRIGHT", -2, -4); header:SetHeight(44)
    header.bg = Fill(header, "BACKGROUND", C.chrome); header.bg:SetAllPoints()
    local hDiv = Fill(header, "BORDER", C.hairline)
    hDiv:SetPoint("BOTTOMLEFT", 0, 0); hDiv:SetPoint("BOTTOMRIGHT", 0, 0); hDiv:SetHeight(1)

    local emblem = CreateFrame("Frame", nil, header)
    emblem:SetPoint("LEFT", 12, 0); emblem:SetSize(28, 28)
    Fill(emblem, "BACKGROUND", C.black):SetAllPoints(emblem)
    emblem.border = Border(emblem, C.accentDim, 1, "BORDER", 0)
    local emblemTex = emblem:CreateTexture(nil, "ARTWORK")
    emblemTex:SetPoint("TOPLEFT", emblem, "TOPLEFT", 1, -1)
    emblemTex:SetPoint("BOTTOMRIGHT", emblem, "BOTTOMRIGHT", -1, 1)
    emblemTex:SetTexture("Interface\\AddOns\\ArchmageX\\Modules\\Loremaster\\Icon")
    if emblemTex.SetTexCoord then emblemTex:SetTexCoord(0.03, 0.97, 0.03, 0.97) end
    w.headerIcon = emblem

    local title = Font(header, 14, C.text, "LEFT")
    title:SetPoint("LEFT", emblem, "RIGHT", 9, 0); title:SetText("LOREMASTER")

    local verPill = CreateFrame("Frame", nil, header)
    verPill:SetPoint("LEFT", title, "RIGHT", 10, 0); verPill:SetSize(52, 18)
    verPill.bg = Fill(verPill, "BACKGROUND", C.accentPill); verPill.bg:SetAllPoints()
    verPill.border = Border(verPill, C.accentDim, 1, "BORDER", 0)
    local verTxt = Font(verPill, 9.5, C.text, "CENTER"); verTxt:SetAllPoints(); verTxt:SetText("v" .. (L.version or "0.1.0"))

    w.charTag = Font(header, 10, C.muted, "LEFT")
    w.charTag:SetPoint("LEFT", verPill, "RIGHT", 12, 0)

    w.closeBtn = CloseButton(header, 22, function() w:Hide() end)
    w.closeBtn:SetPoint("RIGHT", -10, 0)
    w.expandBtn = AlloyButton(header, "Expand All", 84, 22, function()
        L.SetAllExpanded(w.anyCollapsed == true)
    end)
    w.expandBtn:SetPoint("RIGHT", w.closeBtn, "LEFT", -8, 0)
    w.refreshBtn = AlloyButton(header, "Refresh", 66, 22, function()
        L.EvaluateAll(); L.RefreshUI()
    end)
    w.refreshBtn:SetPoint("RIGHT", w.expandBtn, "LEFT", -6, 0)
    w.gatekeeperBtn = AlloyButton(header, "Gatekeeper", 86, 22, function()
        w:Hide()
        local gk = _G.ArchmageX and _G.ArchmageX.Module and _G.ArchmageX.Module("Gatekeeper")
        if gk and type(gk.ShowWindow) == "function" then
            gk.ShowWindow()
        elseif _G.ArchmageX and type(_G.ArchmageX.Open) == "function" then
            _G.ArchmageX:Open("Gatekeeper", "open")
        end
    end)
    w.gatekeeperBtn:SetPoint("RIGHT", w.refreshBtn, "LEFT", -6, 0)

    -- Telemetry + Search + Filter Deck
    local deck = CreateFrame("Frame", nil, w)
    deck:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 12, -10)
    deck:SetPoint("TOPRIGHT", header, "BOTTOMRIGHT", -12, -10)
    deck:SetHeight(92)
    deck.bg = Fill(deck, "BACKGROUND", C.well); deck.bg:SetAllPoints()
    deck.border = Border(deck, C.hairline, 1, "BORDER", 0)

    w.summaryText = Font(deck, 11, C.text, "LEFT")
    w.summaryText:SetPoint("TOPLEFT", 12, -8)
    w.summaryPct = Font(deck, 11, C.accentBright, "RIGHT")
    w.summaryPct:SetPoint("TOPRIGHT", -12, -8)

    local track = CreateFrame("Frame", nil, deck)
    track:SetPoint("TOPLEFT", 12, -25); track:SetPoint("TOPRIGHT", -12, -25); track:SetHeight(6)
    track.bg = Fill(track, "BACKGROUND", C.chrome); track.bg:SetAllPoints()
    track.border = Border(track, C.hairline, 1, "BORDER", 0)
    w.progressFill = Fill(track, "ARTWORK", C.accent)
    w.progressFill:SetPoint("TOPLEFT", 1, -1); w.progressFill:SetPoint("BOTTOMLEFT", 1, 1); w.progressFill:SetWidth(1)
    w.progressTrack = track

    -- Row 2: Search + Optional Category Toggles
    w.searchBox = CreateSearchBox(deck, 520, 22)
    w.searchBox:SetPoint("TOPLEFT", 12, -38)

    w.optBtns = {}
    w.optBtns.showForever = AlloyButton(deck, "Forever", 76, 22, function()
        L.SetOption("showForever", not (L.db and L.db.showForever))
    end, nil, 9.5)
    w.optBtns.showForever:SetPoint("TOPRIGHT", -12, -38)

    w.optBtns.showEpic = AlloyButton(deck, "T0.5 / Epic", 86, 22, function()
        L.SetOption("showEpic", not (L.db and L.db.showEpic))
    end, nil, 9.5)
    w.optBtns.showEpic:SetPoint("RIGHT", w.optBtns.showForever, "LEFT", -6, 0)

    w.optBtns.showProfession = AlloyButton(deck, "Professions", 86, 22, function()
        L.SetOption("showProfession", not (L.db and L.db.showProfession))
    end, nil, 9.5)
    w.optBtns.showProfession:SetPoint("RIGHT", w.optBtns.showEpic, "LEFT", -6, 0)

    w.optBtns.showT0Upgrade = AlloyButton(deck, "T0 Upgrade", 88, 22, function()
        L.SetOption("showT0Upgrade", not (L.db and L.db.showT0Upgrade ~= false))
    end, nil, 9.5)
    w.optBtns.showT0Upgrade:SetPoint("RIGHT", w.optBtns.showProfession, "LEFT", -6, 0)

    w.optBtns.allLevelRanges = AlloyButton(deck, "All Level Ranges", 116, 22, function()
        L.SetOption("allLevelRanges", not (L.db and L.db.allLevelRanges ~= false))
    end, nil, 9.5)
    w.optBtns.allLevelRanges:SetPoint("RIGHT", w.optBtns.showT0Upgrade, "LEFT", -6, 0)

    -- Row 3: Status Filter Pills
    local filterSpecs = {
        { key = "all",          label = "ALL",          width = 82 },
        { key = "not_acquired", label = "NOT ACQUIRED", width = 122 },
        { key = "active",       label = "ACTIVE",       width = 92 },
        { key = "completed",    label = "COMPLETED",    width = 112 },
    }
    w.filterBtns = {}
    local prevBtn
    for _, spec in ipairs(filterSpecs) do
        local fb = AlloyButton(deck, spec.label, spec.width, 20, function() L.SetFilter(spec.key) end, nil, 9.5)
        if prevBtn then fb:SetPoint("LEFT", prevBtn, "RIGHT", 6, 0)
        else fb:SetPoint("BOTTOMLEFT", deck, "BOTTOMLEFT", 12, 6) end
        w.filterBtns[spec.key] = fb
        prevBtn = fb
    end
    w.noteTag = Font(deck, 9.5, C.dim, "RIGHT")
    w.noteTag:SetPoint("BOTTOMRIGHT", deck, "BOTTOMRIGHT", -12, 10)
    w.noteTag:SetText("Auto-filtered to your faction & class")

    -- Scroll well
    local well = CreateFrame("Frame", nil, w)
    well:SetPoint("TOPLEFT", deck, "BOTTOMLEFT", 0, -10)
    well:SetPoint("BOTTOMRIGHT", w, "BOTTOMRIGHT", -14, 34)
    well.bg = Fill(well, "BACKGROUND", C.well); well.bg:SetAllPoints()
    well.border = Border(well, C.hairline, 1, "BORDER", 0)
    w.well = well

    local clip = CreateFrame("Frame", nil, well)
    clip:SetPoint("TOPLEFT", 6, -6); clip:SetPoint("BOTTOMRIGHT", -20, 6)
    if clip.SetClipsChildren then clip:SetClipsChildren(true) end
    w.clip = clip

    local content = CreateFrame("Frame", nil, clip)
    content:SetPoint("TOPLEFT", 0, 0)
    content:SetWidth(1146)
    content:SetHeight(100)
    w.content = content

    local scroll = ScrollBar(well, 10, 469, function(_, val)
        local off = floor((val or 0) + 0.5)
        content:ClearAllPoints()
        content:SetPoint("TOPLEFT", clip, "TOPLEFT", 0, off)
    end)
    scroll:SetPoint("TOPRIGHT", -5, -6); scroll:SetPoint("BOTTOMRIGHT", -5, 6)
    w.scroll = scroll

    well:EnableMouseWheel(true)
    well:SetScript("OnMouseWheel", function(_, delta)
        local _, hi = scroll:GetMinMaxValues()
        local cur = scroll:GetValue() or 0
        scroll:SetValue(max(0, min(hi or 0, cur - delta * 48)))
    end)

    w.emptyText = Font(clip, 11, C.muted, "CENTER")
    w.emptyText:SetPoint("CENTER", 0, 0)
    w.emptyText:Hide()

    local footer = CreateFrame("Frame", nil, w)
    footer:SetPoint("BOTTOMLEFT", 14, 8); footer:SetPoint("BOTTOMRIGHT", -14, 8); footer:SetHeight(18)
    local leftFoot = Font(footer, 9.5, C.dim, "LEFT")
    leftFoot:SetPoint("LEFT", 0, 0)
    leftFoot:SetText("Status: Not Acquired - On Quest (0 progress) - In Progress (>0) - Done (Turn-in) - Completed")
    local rightFoot = Font(footer, 9.5, C.muted, "RIGHT")
    rightFoot:SetPoint("RIGHT", 0, 0)
    rightFoot:SetText("/loremaster - /lm")

    -- Widget pools
    w.headers = { CreateSectionHeader(content), CreateSectionHeader(content), CreateSectionHeader(content), CreateSectionHeader(content) }
    w.cards = {}
    w.questPool = {}
    w.prereqPool = {}

    OnTheme(function()
        w.topStripe:SetColorTexture(unpack(C.accent))
        w.cornerTicks:SetColor(C.accentDim)
        emblem.border:SetColor(C.accentDim)
        verPill.bg:SetColorTexture(unpack(C.accentPill))
        verPill.border:SetColor(C.accentDim)
        w.summaryPct:SetTextColor(unpack(C.accentBright))
        w.progressFill:SetColorTexture(unpack(C.accent))
        if w:IsShown() then L.RefreshUI() end
    end)

    L.ResetPosition()
    return w
end

local FALLBACK_CLASS_HEX = {
    WARRIOR = "ffc69b6d",
    PALADIN = "fff48cba",
    HUNTER  = "ffaad372",
    ROGUE   = "fffff468",
    PRIEST  = "ffffffff",
    SHAMAN  = "ff0070dd",
    MAGE    = "ff3fc7eb",
    WARLOCK = "ff8788ee",
    DRUID   = "ffff7c0a",
}

local function ClassColorHex(token)
    local key = type(token) == "string" and token:upper() or ""
    local rc = _G.RAID_CLASS_COLORS
    if L.Table(rc) and L.Table(rc[key]) then
        local c = rc[key]
        if L.Text(c.colorStr) and c.colorStr:match("^%x%x%x%x%x%x%x%x$") then
            return c.colorStr:lower()
        end
        if L.Number(c.r) and L.Number(c.g) and L.Number(c.b) then
            return string.format("ff%02x%02x%02x",
                floor(max(0, min(1, c.r)) * 255 + 0.5),
                floor(max(0, min(1, c.g)) * 255 + 0.5),
                floor(max(0, min(1, c.b)) * 255 + 0.5))
        end
    end
    return FALLBACK_CLASS_HEX[key]
end

local function FormatClassTag(token)
    local label = tostring(token or "")
    local hex = ClassColorHex(label)
    if hex then
        return "|c" .. hex .. "[" .. label .. "]|r"
    end
    return "[" .. label .. "]"
end

local function FormatQuestTitle(qEv)
    local baseName = qEv.name or "Unknown Quest"
    if qEv.stepNum then
        baseName = tostring(qEv.stepNum) .. ". " .. baseName
    end
    local parts = { baseName }
    if qEv.wing then parts[#parts + 1] = "[" .. Dash(qEv.wing) .. "]" end
    if qEv.rngPending then
        parts[#parts + 1] = "|cfff5b82e[RNG - Locks on Pickup]|r"
    elseif qEv.rngLocked and qEv.rngLockedLabel then
        parts[#parts + 1] = "|cff4ca8ff[Locked: " .. Dash(qEv.rngLockedLabel) .. "]|r"
    end
    if qEv.minLevel and qEv.minLevel > 0 and not qEv.levelReady and qEv.status ~= "completed" then
        parts[#parts + 1] = "|cffff5252[Req Lv " .. qEv.minLevel .. "]|r"
    end
    if qEv.halfInside then parts[#parts + 1] = "[In/Out]" end
    if qEv.itemDrop then parts[#parts + 1] = "[Drop]" end
    if qEv.forever then parts[#parts + 1] = "[Forever]" end
    if qEv.category == "profession" and qEv.profession then
        parts[#parts + 1] = "[" .. qEv.profession .. "]"
    elseif qEv.category == "epic" then
        parts[#parts + 1] = "[T0.5/Epic]"
    end
    if qEv.class then
        if type(qEv.class) == "table" then
            for _, tok in ipairs(qEv.class) do
                parts[#parts + 1] = FormatClassTag(tok)
            end
        else
            parts[#parts + 1] = FormatClassTag(qEv.class)
        end
    end
    return table.concat(parts, " ")
end

local function BuildDungeonSubtitle(d)
    if d.pendingData then
        return "WoW Forever custom dungeon - Verified quest IDs coming soon"
    end
    if d.done == d.total then
        if d.group == "t0_upgrade" then
            return string.format("All %d T0 Upgrade Quests Completed", d.total)
        elseif d.group == "class_mounts" then
            return (d.total == 1) and "Class Mount Quest Completed" or string.format("All %d Class Mount Quests Completed", d.total)
        end
        return string.format("All %d Dungeon Quests Completed", d.total)
    end
    local remaining = max(0, (d.total or 0) - (d.done or 0))
    local ready = d.ready or 0
    local inProg = d.inProgress or 0
    local acquired = d.acquired or ((d.onQuest or 0) + inProg + ready)
    local bits = { string.format("%d/%d Completed", d.done, d.total) }
    local activeText = string.format("%d/%d Acquired", acquired, remaining)
    if acquired > 0 then
        if inProg > 0 then
            activeText = activeText .. string.format(" - %d/%d In Progress", inProg, acquired)
        end
        if ready > 0 then
            activeText = activeText .. string.format(" - |cff2cd878%d/%d Done|r", ready, acquired)
        end
    end
    bits[#bits + 1] = activeText
    if d.hasActivePrereq and acquired == 0 then
        bits[#bits + 1] = "Prerequisite Active"
    end
    return table.concat(bits, " - ")
end

function L.RefreshUI()
    local w = L.window
    if not w or not w:IsShown() then return end
    local report = L.EvaluateAll()
    local sum = report.summary
    local fc = report.filterCounts

    local pName = (type(UnitName) == "function" and L.Read(UnitName, "player")) or "Hero"
    local cls = report.classToken ~= "" and (" " .. report.classToken:sub(1, 1) .. report.classToken:sub(2):lower()) or ""
    w.charTag:SetText(tostring(pName) .. " - " .. report.faction .. cls .. " Lv" .. tostring(report.level))
    w.charTag:SetTextColor(unpack(report.faction == "Horde" and C.horde or C.alliance))

    local sumRem = max(0, sum.totalQuests - sum.totalDone)
    local sumScope = (L.db and L.db.showForever) and "DUNGEON QUESTS" or "CLASSIC DUNGEON QUESTS"
    local sumAcq = string.format("%d/%d ACQUIRED", sum.totalActive, sumRem)
    if sum.totalActive > 0 then
        if sum.totalInProgress > 0 then
            sumAcq = sumAcq .. string.format(" - %d/%d IN PROGRESS", sum.totalInProgress, sum.totalActive)
        end
        if sum.totalReady > 0 then
            sumAcq = sumAcq .. string.format(" - |cff2cd878%d/%d DONE|r", sum.totalReady, sum.totalActive)
        end
    end
    w.summaryText:SetText(string.format("%d / %d %s - %s",
        sum.totalDone, sum.totalQuests, sumScope, sumAcq))
    local pct = sum.totalQuests > 0 and floor(sum.totalDone * 100 / sum.totalQuests + 0.5) or 0
    w.summaryPct:SetText(pct .. "%")
    local trackW = max(10, (L.Read(w.progressTrack.GetWidth, w.progressTrack) or 1148) - 2)
    w.progressFill:SetWidth(max(1, floor(trackW * sum.totalDone / max(1, sum.totalQuests))))

    -- Sync search box if reset externally
    if w.searchBox and L.db and (w.searchBox.editBox:GetText() or "") ~= (L.db.search or "") then
        w.searchBox:SetValue(L.db.search or "")
    end

    -- Sync toggle pills
    w.optBtns.allLevelRanges:SetActive(not L.db or L.db.allLevelRanges ~= false)
    w.optBtns.showT0Upgrade:SetActive(not L.db or L.db.showT0Upgrade ~= false)
    w.optBtns.showProfession:SetActive(L.db and L.db.showProfession == true)
    w.optBtns.showEpic:SetActive(L.db and L.db.showEpic == true)
    w.optBtns.showForever:SetActive(L.db and L.db.showForever == true)

    -- Sync status filter pills with live counts
    local filter = (L.db and L.db.filter) or "all"
    w.filterBtns.all:SetText("ALL (" .. fc.all .. ")")
    w.filterBtns.not_acquired:SetText("NOT ACQUIRED (" .. fc.not_acquired .. ")")
    w.filterBtns.active:SetText("ACTIVE (" .. fc.active .. ")")
    w.filterBtns.completed:SetText("COMPLETED (" .. fc.completed .. ")")
    for key, btn in pairs(w.filterBtns) do
        btn:SetActive(key == filter)
    end

    -- Hide all pooled widgets
    for _, hdr in ipairs(w.headers) do hdr:Hide() end
    for _, card in ipairs(w.cards) do card:Hide(); card.pendingBanner:Hide() end
    for _, qr in ipairs(w.questPool) do
        qr.canShowShare = false
        qr._hoverSelf, qr._hoverShare, qr._hoverGiver, qr._hoverPrereq = false, false, false, false
        if qr.shareBtn then qr.shareBtn:Hide() end
        qr:Hide()
    end
    for _, pr in ipairs(w.prereqPool) do pr:Hide() end

    local shown = report.dungeons
    local anyCollapsed = false
    for _, d in ipairs(shown) do
        if not (L.db and L.db.expanded[d.id]) then anyCollapsed = true; break end
    end
    w.anyCollapsed = anyCollapsed
    w.expandBtn:SetText(anyCollapsed and "Expand All" or "Collapse All")

    w.emptyText:SetShown(#shown == 0)
    if #shown == 0 then
        w.emptyText:SetText("No dungeon quests match the current filter or search.")
    end

    local y = 0
    local hdrIdx, lastGroup = 0, nil
    local qCursor, pCursor = 0, 0
    local contentW = max(360, L.Read(w.clip.GetWidth, w.clip) or 1146)
    w.content:SetWidth(contentW)

    for idx, d in ipairs(shown) do
        if d.group ~= lastGroup then
            lastGroup = d.group
            hdrIdx = hdrIdx + 1
            local hdr = w.headers[hdrIdx]
            if hdr then
                hdr:ClearAllPoints()
                hdr:SetPoint("TOPLEFT", w.content, "TOPLEFT", 0, -y)
                hdr:SetWidth(contentW)
                local hdrTitle = d.group == "forever" and "WOW FOREVER DUNGEONS"
                    or (d.group == "t0_upgrade" and "T0 UPGRADE CHAIN (TIER 0.5)"
                    or (d.group == "class_mounts" and "CLASS MOUNT QUESTS (LV 40 & 60)" or "CLASSIC DUNGEONS (1-60)"))
                hdr.text:SetText(hdrTitle)
                hdr:Show()
                y = y + 28
            end
        end

        local card = w.cards[idx]
        if not card then
            card = CreateDungeonCard(w.content)
            w.cards[idx] = card
        end
        card.dungeonId = d.id
        card:ClearAllPoints()
        card:SetPoint("TOPLEFT", w.content, "TOPLEFT", 0, -y)
        card:SetWidth(contentW)

        local sCol, sBg, sBdr = DungeonStatusPalette(d.status)
        card.stripe:SetColorTexture(unpack(sCol))
        card.border:SetColor(d.status == "completed" and sBdr or C.border)
        local iconTex = d.icon
        if d.iconItemID then
            local liveIcon = (C_Item and type(C_Item.GetItemIconByID) == "function" and L.Read(C_Item.GetItemIconByID, d.iconItemID))
                or (type(GetItemIcon) == "function" and L.Read(GetItemIcon, d.iconItemID))
            if liveIcon then iconTex = liveIcon end
        elseif d.iconSpellID then
            local liveIcon = (C_Spell and type(C_Spell.GetSpellTexture) == "function" and L.Read(C_Spell.GetSpellTexture, d.iconSpellID))
                or (type(GetSpellTexture) == "function" and L.Read(GetSpellTexture, d.iconSpellID))
            if liveIcon then iconTex = liveIcon end
        end
        card.icon:SetTexture(iconTex or "Interface\\Icons\\INV_Misc_Book_09")
        card.name:SetText(d.name)
        card.levelTag:SetText("Lv " .. (d.levelRange or "?"))
        card.levelTag:SetTextColor(unpack(DungeonLevelColor(d.levelDifficulty)))
        card.meta:SetText("- " .. Dash(d.entrance or d.zone or ""))
        card.subtitle:SetText(BuildDungeonSubtitle(d))
        card.subtitle:SetTextColor(unpack(d.status == "completed" and C.green or (d.status == "in_progress" and C.amber or C.muted)))
        card.pill.bg:SetColorTexture(unpack(sBg))
        card.pill.border:SetColor(sBdr)
        card.pill.text:SetTextColor(unpack(sCol))
        if d.pendingData then
            card.pill.text:SetText("SOON")
        elseif d.done == d.total then
            card.pill.text:SetText("DONE " .. d.done .. "/" .. d.total)
        else
            card.pill.text:SetText(d.done .. " / " .. d.total)
        end

        local expanded = L.db and L.db.expanded[d.id] == true
        card.chev.text:SetText(expanded and "-" or "+")

        local h = 56
        if expanded then
            if d.pendingData then
                card.pendingBanner:ClearAllPoints()
                card.pendingBanner:SetPoint("TOPLEFT", card, "TOPLEFT", 16, -(h + 8))
                card.pendingBanner:SetPoint("TOPRIGHT", card, "TOPRIGHT", -16, -(h + 8))
                card.pendingBanner:SetText(d.pendingNote or "Verified WoW Forever quest IDs will be added in a future update.")
                card.pendingBanner:Show()
                h = h + 38
            else
                for _, qEv in ipairs(d.quests) do
                    qCursor = qCursor + 1
                    local qr = w.questPool[qCursor]
                    if not qr then
                        qr = CreateQuestRow(w.content)
                        w.questPool[qCursor] = qr
                    end
                    if qr:GetParent() ~= card then qr:SetParent(card) end
                    qr.questId = qEv.id
                    local isAcquired = (qEv.status == "on_quest" or qEv.status == "in_progress" or qEv.status == "done")
                    qr.canShowShare = isAcquired
                    qr.shareQuestId = isAcquired and (qEv.activeQuestId or qEv.id) or nil
                    qr.shareLogIndex = isAcquired and qEv.logIndex or nil
                    qr.shareQuestName = qEv.name

                    local qCol, qBg, qBdr, qTxt = QuestStatusPalette(qEv.status)
                    qr.stripe:SetColorTexture(unpack(qCol))
                    qr.pillBg:SetColorTexture(unpack(qBg))
                    qr.pillBorder:SetColor(qBdr)
                    qr.pillText:SetTextColor(unpack(qCol))
                    qr.pillText:SetText(qTxt)

                    local hasPrereqs = qEv.prereqs and #qEv.prereqs > 0
                    local prExpanded = hasPrereqs and L.IsPrereqsExpanded(qEv) or false
                    qr.prereqsExpanded = prExpanded

                    if hasPrereqs then
                        local countStr = qEv.prereqTotal > 0 and (qEv.prereqDone .. "/" .. qEv.prereqTotal) or tostring(#qEv.prereqs)
                        qr.prereqBtn:SetText("Prerequisites " .. countStr .. (prExpanded and " [-]" or " [+]"))
                        qr.prereqBtn:SetActive(prExpanded and not qEv.prereqsMet)
                        qr.prereqBtn:Show()
                    else
                        qr.prereqBtn:Hide()
                    end

                    local progStr = (qEv.progress and qEv.progress.summaryText) or ""
                    qr.progText:SetText(progStr)
                    qr.progText:SetTextColor(unpack(qEv.status == "done" and C.green or (qEv.status == "in_progress" and C.amber or C.blue)))
                    qr.progText:ClearAllPoints()
                    if hasPrereqs then
                        qr.progText:SetPoint("RIGHT", qr.prereqBtn, "LEFT", -8, 0)
                    else
                        qr.progText:SetPoint("TOPRIGHT", qr, "TOPRIGHT", -12, -10)
                    end

                    local rightPad = hasPrereqs and 160 or (progStr ~= "" and 112 or 14)
                    qr.title:ClearAllPoints()
                    qr.title:SetPoint("TOPLEFT", qr.pill, "TOPRIGHT", 8, -1)
                    qr.title:SetPoint("RIGHT", -rightPad, 0)
                    qr.title:SetText(FormatQuestTitle(qEv))
                    qr.title:SetTextColor(unpack(qEv.status == "completed" and C.muted or C.text))

                    local qLoc = L.ParseLocation(qEv.giver, d, qEv.name)
                    qr.giverBtn.loc = qLoc
                    local mapPrefix = qLoc and "|cff4ca8ff[Map]|r " or ""
                    local giverLine = mapPrefix .. "Giver: " .. Dash(qEv.giver or "Unknown")
                    if qEv.status == "not_acquired" then
                        local needsPrereq = (not qEv.prereqsMet and qEv.nextPrereq ~= nil)
                        local needsLevel = (not qEv.levelReady and qEv.minLevel and qEv.minLevel > 0)
                        if needsPrereq then
                            giverLine = giverLine .. "  |cfff5b82e- Needs prerequisite: " .. qEv.nextPrereq.name .. "|r"
                        end
                        if needsLevel then
                            giverLine = giverLine .. "  |cffff5252- Req Lv " .. qEv.minLevel .. "|r"
                        end
                        if not needsPrereq and not needsLevel then
                            giverLine = giverLine .. "  |cff2cd878- Available|r"
                        end
                    end
                    qr.giver:SetText(giverLine)

                    local noteLine = Dash(qEv.note or "")
                    if (qEv.status == "on_quest" or qEv.status == "in_progress" or qEv.status == "done") and qEv.progress and #qEv.progress.lines > 0 then
                        noteLine = table.concat(qEv.progress.lines, " - ")
                    end
                    qr.note:SetText(noteLine)

                    local visGiver = giverLine:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
                    local giverLines = max(1, ceil(#visGiver / 145))
                    qr.giverBtn:SetHeight(max(14, giverLines * 13))
                    local noteLines = max(1, ceil(#noteLine / 145))
                    local qrH = max(56, 30 + giverLines * 13 + noteLines * 13)
                    qr:ClearAllPoints()
                    qr:SetPoint("TOPLEFT", card, "TOPLEFT", 4, -h)
                    qr:SetPoint("TOPRIGHT", card, "TOPRIGHT", -2, -h)
                    qr:SetHeight(qrH)
                    qr._hoverSelf, qr._hoverShare, qr._hoverGiver, qr._hoverPrereq = false, false, false, false
                    qr:Show()
                    qr.UpdateHover()
                    h = h + qrH

                    -- Level 3: Indented prerequisite lead-up sub-sub-list
                    if prExpanded then
                        for _, pr in ipairs(qEv.prereqs) do
                            pCursor = pCursor + 1
                            local prow = w.prereqPool[pCursor]
                            if not prow then
                                prow = CreatePrereqRow(w.content)
                                w.prereqPool[pCursor] = prow
                            end
                            if prow:GetParent() ~= card then prow:SetParent(card) end

                            local pCol, pBg, pBdr, pTxt = QuestStatusPalette(pr.status)
                            prow.pillBg:SetColorTexture(unpack(pBg))
                            prow.pillBorder:SetColor(pBdr)
                            prow.pillText:SetTextColor(unpack(pCol))
                            prow.pillText:SetText(pTxt)

                            local pTitle = pr.index .. ". " .. (pr.name or "Prerequisite")
                            if pr.minLevel and pr.minLevel > 0 and not pr.levelReady and pr.status ~= "completed" and pr.status ~= "skipped" then
                                pTitle = pTitle .. " |cffff5252[Req Lv " .. pr.minLevel .. "]|r"
                            end
                            if pr.optional then pTitle = pTitle .. " [Optional]" end
                            if pr.progress and pr.progress.summaryText then
                                pTitle = pTitle .. " (" .. pr.progress.summaryText .. ")"
                            end
                            prow.title:SetText(pTitle)
                            prow.title:SetTextColor(unpack((pr.status == "completed" or pr.status == "skipped") and C.muted or C.text))

                            local pLoc = L.ParseLocation(pr.giver, d, pr.name)
                            prow.giverBtn.loc = pLoc
                            local pPrefix = pLoc and "|cff4ca8ff[Map]|r " or ""
                            local pGiver = (pr.giver and pr.giver ~= "") and (pPrefix .. Dash(pr.giver)) or ""
                            prow.giver:SetText(pGiver)
                            prow.giverBtn:SetHeight(pGiver ~= "" and 12 or 1)
                            local pNote = pr.note or ""
                            prow.note:SetText(pNote)

                            local pLines = (pNote ~= "" and max(1, ceil(#pNote / 138)) or 0)
                            local prH = 24 + (pGiver ~= "" and 12 or 0) + pLines * 11
                            prow:ClearAllPoints()
                            prow:SetPoint("TOPLEFT", card, "TOPLEFT", 4, -h)
                            prow:SetPoint("TOPRIGHT", card, "TOPRIGHT", -2, -h)
                            prow:SetHeight(prH)
                            prow:Show()
                            h = h + prH
                        end
                    end
                end
                h = h + 6
            end
        end

        card:SetHeight(h)
        card:Show()
        y = y + h + 8
    end

    local totalH = max(10, y)
    w.content:SetHeight(totalH)
    local viewH = max(100, L.Read(w.clip.GetHeight, w.clip) or 469)
    local maxScroll = max(0, totalH - viewH)
    w.scroll:SetMinMaxValues(0, maxScroll)
    w.scroll:UpdateThumb(viewH, totalH)
    local cur = max(0, min(maxScroll, w.scroll:GetValue() or 0))
    if cur ~= (w.scroll:GetValue() or 0) then w.scroll:SetValue(cur) end
    w.content:ClearAllPoints()
    w.content:SetPoint("TOPLEFT", w.clip, "TOPLEFT", 0, floor(cur + 0.5))
    w.scroll:SetShown(maxScroll > 0)
end

local function EnsureWaypointPopup()
    if L.waypointPopup then return L.waypointPopup end
    local p = CreateFrame("Frame", "LoremasterWaypointPopup", UIParent)
    L.waypointPopup = p
    p:Hide()
    p:SetSize(480, 176)
    p:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
    p:SetFrameStrata("DIALOG")
    if ArchmageX and ArchmageX.MakeToplevel then ArchmageX.MakeToplevel(p) elseif p.SetToplevel then p:SetToplevel(true) end
    p:SetClampedToScreen(true)
    p:SetMovable(true)
    p:EnableMouse(true)
    p:RegisterForDrag("LeftButton")
    p:SetScript("OnDragStart", function(self) self:StartMoving() end)
    p:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    if UISpecialFrames then UISpecialFrames[#UISpecialFrames + 1] = "LoremasterWaypointPopup" end

    p.bg = Fill(p, "BACKGROUND", C.hull); p.bg:SetAllPoints()
    p.outerBorder = Border(p, C.black, 1, "BORDER", 0)
    p.innerBorder = Border(p, C.border, 1, "BORDER", 1)
    p.topStripe = Fill(p, "OVERLAY", C.accent)
    p.topStripe:SetPoint("TOPLEFT", 2, -2); p.topStripe:SetPoint("TOPRIGHT", -2, -2); p.topStripe:SetHeight(2)
    p.cornerTicks = CornerTicks(p, C.accentDim, 9, 7, 1, 2, 10)

    local hdr = CreateFrame("Frame", nil, p)
    Level(hdr, p, 1)
    hdr:SetPoint("TOPLEFT", 2, -4); hdr:SetPoint("TOPRIGHT", -2, -4); hdr:SetHeight(34)
    hdr.bg = Fill(hdr, "BACKGROUND", C.chrome); hdr.bg:SetAllPoints()
    local hDiv = Fill(hdr, "BORDER", C.hairline)
    hDiv:SetPoint("BOTTOMLEFT", 0, 0); hDiv:SetPoint("BOTTOMRIGHT", 0, 0); hDiv:SetHeight(1)
    local hTitle = Font(hdr, 12, C.text, "LEFT")
    hTitle:SetPoint("LEFT", 12, 0); hTitle:SetText("WAYPOINT / TOMTOM COMMAND")
    p.closeBtn = CloseButton(hdr, 20, function() p:Hide() end)
    p.closeBtn:SetPoint("RIGHT", -8, 0)

    p.locLabel = Font(p, 10.5, C.text, "LEFT", false)
    p.locLabel:SetPoint("TOPLEFT", hdr, "BOTTOMLEFT", 12, -10)
    p.locLabel:SetPoint("TOPRIGHT", hdr, "BOTTOMRIGHT", -12, -10)

    p.subLabel = Font(p, 9.5, C.muted, "LEFT", false)
    p.subLabel:SetPoint("TOPLEFT", p.locLabel, "BOTTOMLEFT", 0, -4)
    p.subLabel:SetPoint("TOPRIGHT", p.locLabel, "BOTTOMRIGHT", 0, -4)

    local ebWrap = CreateFrame("Frame", nil, p)
    ebWrap:SetPoint("TOPLEFT", p.subLabel, "BOTTOMLEFT", 0, -10)
    ebWrap:SetPoint("TOPRIGHT", p.subLabel, "BOTTOMRIGHT", 0, -10)
    ebWrap:SetHeight(26)
    ebWrap.bg = Fill(ebWrap, "BACKGROUND", C.well); ebWrap.bg:SetAllPoints()
    ebWrap.border = Border(ebWrap, C.accentDim, 1, "BORDER", 0)

    local eb = CreateFrame("EditBox", nil, ebWrap)
    eb:SetPoint("TOPLEFT", 8, -2); eb:SetPoint("BOTTOMRIGHT", -8, 2)
    eb:SetAutoFocus(false)
    if eb.SetFont then eb:SetFont(FONT_PATH, 10, "") end
    if eb.SetTextColor then eb:SetTextColor(unpack(C.text)) end
    eb:SetScript("OnEscapePressed", function() p:Hide() end)
    eb:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    p.editBox = eb

    local hint = Font(p, 9, C.dim, "LEFT")
    hint:SetPoint("TOPLEFT", ebWrap, "BOTTOMLEFT", 0, -6)
    hint:SetText("Press Ctrl+C to copy the /way command.")

    p.closeAction = AlloyButton(p, "Close", 70, 22, function() p:Hide() end)
    p.closeAction:SetPoint("BOTTOMRIGHT", -12, 10)

    p.openMapBtn = AlloyButton(p, "Open Map & Waypoint", 142, 22, function()
        local loc = p.loc
        p:Hide()
        if loc then L.NavigateLocation(loc, false) end
    end, "accent")
    p.openMapBtn:SetPoint("RIGHT", p.closeAction, "LEFT", -8, 0)

    OnTheme(function()
        p.topStripe:SetColorTexture(unpack(C.accent))
        p.cornerTicks:SetColor(C.accentDim)
        ebWrap.border:SetColor(C.accentDim)
    end)
    return p
end

function L.ShowWaypointPopup(loc)
    if not L.Table(loc) then return end
    local p = EnsureWaypointPopup()
    p.loc = loc
    p.locLabel:SetText(loc.title or loc.zone or "Waypoint")
    local detail = string.format("%s (%.1f, %.1f)", loc.zone or "?", loc.x or 0, loc.y or 0)
    if loc.isEntrance then detail = detail .. " - Dungeon Entrance" end
    p.subLabel:SetText(detail)
    p.editBox:SetText(loc.wayCommand or "")
    p:Show()
    p:Raise()
    if p.editBox.SetFocus then p.editBox:SetFocus() end
    if p.editBox.HighlightText then p.editBox:HighlightText() end
end

function L.ShowWindow()
    local w = EnsureWindow()
    w:Show()
    w:Raise()
    L.RefreshTheme()
    L.RefreshUI()
end

function L.ToggleWindow()
    local w = EnsureWindow()
    if w:IsShown() then w:Hide() else L.ShowWindow() end
end
