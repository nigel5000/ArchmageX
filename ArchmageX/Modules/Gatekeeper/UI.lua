local _, _AMX = ...; local G = _AMX and _AMX.Module and _AMX.Module("Gatekeeper") or _AMX
local unpack = unpack or table.unpack
local ceil, floor, max, min = math.ceil, math.floor, math.max, math.min
local FONT_PATH = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
local WHITE = "Interface\\Buttons\\WHITE8X8"

local DEFAULT_ACCENT = { r = 0.910, g = 0.129, b = 0.153 }
local C = {
    black         = { 0.000, 0.000, 0.000, 1.00 },
    hull          = { 0.028, 0.032, 0.041, 1.00 },
    chrome        = { 0.048, 0.054, 0.068, 1.00 },
    well          = { 0.018, 0.021, 0.028, 0.98 },
    card          = { 0.046, 0.052, 0.064, 0.98 },
    cardHover     = { 0.088, 0.082, 0.100, 0.99 },
    drawer        = { 0.026, 0.030, 0.038, 0.98 },
    border        = { 0.188, 0.206, 0.244, 0.96 },
    hairline      = { 0.118, 0.130, 0.158, 0.90 },
    stepRule      = { 0.086, 0.096, 0.118, 0.65 },
    accent        = { 0.910, 0.129, 0.153, 1.00 },
    accentBright  = { 1.000, 0.294, 0.318, 1.00 },
    accentSoft    = { 0.786, 0.146, 0.165, 0.92 },
    accentDim     = { 0.546, 0.095, 0.115, 0.82 },
    accentPill    = { 0.165, 0.051, 0.063, 1.00 },
    accentBtn     = { 0.235, 0.063, 0.078, 1.00 },
    accentBtnHov  = { 0.365, 0.090, 0.110, 1.00 },
    accentBtnDn   = { 0.157, 0.043, 0.055, 1.00 },
    btn           = { 0.098, 0.106, 0.128, 1.00 },
    btnHover      = { 0.160, 0.142, 0.162, 1.00 },
    btnDown       = { 0.064, 0.069, 0.084, 1.00 },
    closeHover    = { 0.720, 0.110, 0.140, 1.00 },
    closeBorder   = { 1.000, 0.320, 0.350, 1.00 },
    text          = { 0.945, 0.957, 0.973, 1.00 },
    muted         = { 0.600, 0.635, 0.695, 1.00 },
    dim           = { 0.420, 0.452, 0.512, 1.00 },
    sheen         = { 1.000, 1.000, 1.000, 0.05 },
    thumbScroll   = { 0.820, 0.165, 0.192, 0.70 },
    thumbScrollH  = { 1.000, 0.294, 0.318, 0.95 },
    green         = { 0.173, 0.847, 0.471, 1.00 },
    greenBg       = { 0.048, 0.148, 0.092, 0.96 },
    greenBorder   = { 0.173, 0.690, 0.388, 0.85 },
    amber         = { 0.961, 0.722, 0.180, 1.00 },
    amberBg       = { 0.165, 0.122, 0.036, 0.96 },
    amberBorder   = { 0.780, 0.560, 0.140, 0.85 },
    amberBtnHov   = { 0.255, 0.188, 0.055, 0.98 },
    amberBtnDn    = { 0.115, 0.084, 0.025, 0.98 },
    amberBright   = { 1.000, 0.840, 0.360, 1.00 },
    blue          = { 0.298, 0.659, 1.000, 1.00 },
    blueBg        = { 0.048, 0.112, 0.195, 0.96 },
    blueBorder    = { 0.235, 0.520, 0.820, 0.85 },
    slate         = { 0.630, 0.670, 0.735, 1.00 },
    slateBg       = { 0.082, 0.090, 0.110, 0.96 },
    slateBorder   = { 0.240, 0.265, 0.315, 0.85 },
    skipped       = { 0.500, 0.530, 0.590, 1.00 },
    skippedBg     = { 0.048, 0.052, 0.064, 0.90 },
    skippedBorder = { 0.165, 0.180, 0.215, 0.75 },
    red           = { 0.910, 0.231, 0.271, 1.00 },
    redBg         = { 0.168, 0.048, 0.058, 0.96 },
    redBorder     = { 0.720, 0.180, 0.210, 0.85 },
    reqRed        = { 1.000, 0.322, 0.322, 1.00 },
    alliance      = { 0.310, 0.620, 1.000, 1.00 },
    horde         = { 0.920, 0.260, 0.260, 1.00 },
}

local UI = { C = C }
G.UI = UI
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
        if ok and type(theme) == "table" and G.Number(theme.r) and G.Number(theme.g) and G.Number(theme.b) then
            return theme.r, theme.g, theme.b
        end
    end
    return DEFAULT_ACCENT.r, DEFAULT_ACCENT.g, DEFAULT_ACCENT.b
end

function G.RefreshTheme()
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

function G.SyncTheme()
    local hub = _G.ArchmageX
    if not G._themeCb then
        G._themeCb = function() G.RefreshTheme() end
    end
    if hub and type(hub.OnThemeChange) == "function" then
        pcall(hub.OnThemeChange, hub, G._themeCb)
    end
    G.RefreshTheme()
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
    local right = Fill(target, layer or "BORDER", color, sublevel); right:SetPoint("TOPRIGHT", i, -i - t); right:SetPoint("BOTTOMRIGHT", -i, i + t); right:SetWidth(t)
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
        local root = type(base) == "number" and base or (G.Read(base and base.GetFrameLevel, base) or 1)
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

local function AlloyButton(parent, labelText, width, height, click, style)
    local btn = CreateFrame("Button", nil, parent)
    btn:SetSize(width, height or 22)
    btn:EnableMouse(true)
    local isAccent = style == "accent"
    local bg = Fill(btn, "BACKGROUND", isAccent and C.accentBtn or C.btn)
    bg:SetAllPoints()
    local sheen = Fill(btn, "BORDER", C.sheen)
    sheen:SetPoint("TOPLEFT", 1, -1); sheen:SetPoint("TOPRIGHT", -1, -1); sheen:SetHeight(1)
    local border = Border(btn, isAccent and C.accentSoft or C.border, 1, "BORDER", 0)
    local text = Font(btn, 10.5, C.text, "CENTER")
    text:SetPoint("LEFT", 6, 0); text:SetPoint("RIGHT", -6, 0)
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
    btn:SetScript("OnEnter", function() hovered = true; Paint() end)
    btn:SetScript("OnLeave", function() hovered = false; Paint() end)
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
        local lvl = G.Read(bar.GetFrameLevel, bar)
        thumb:SetFrameLevel((G.Number(lvl) and lvl or 1) + 1)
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
        local span = G.Read(bar.GetHeight, bar) or height
        return max(30, span or 30)
    end
    local function BarCross()
        local cross = G.Read(bar.GetWidth, bar) or width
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
        local scale = G.Read(bar.GetEffectiveScale, bar)
        if not G.Number(scale) or scale <= 0 then scale = 1 end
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
    function bar:SetValueStep(s) if G.Number(s) and s >= 0 then stepVal = s end end
    function bar:SetObeyStepOnDrag() end
    function bar:GetMinMaxValues() return minVal, maxVal end
    function bar:GetValue() return curVal end

    function bar:SetMinMaxValues(lo, hi)
        minVal = G.Number(lo) and lo or 0
        maxVal = G.Number(hi) and max(minVal, hi) or minVal
        local prev = curVal
        if curVal < minVal then curVal = minVal
        elseif curVal > maxVal then curVal = maxVal end
        PositionThumb()
        if prev ~= curVal and type(onValueChanged) == "function" then
            onValueChanged(bar, curVal)
        end
    end

    function bar:SetValue(v)
        local nextVal = G.Number(v) and v or minVal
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
        local top = G.Read(bar.GetTop, bar)
        if not G.Number(top) then return end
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

local function StatusPalette(status, warning)
    if status == "attuned" and warning then
        return C.amber, C.amberBg, C.amberBorder, "IN BANK"
    elseif status == "attuned" then
        return C.green, C.greenBg, C.greenBorder, "ATTUNED"
    elseif status == "progress" then
        return C.amber, C.amberBg, C.amberBorder
    elseif status == "on_quest" then
        return C.blue, C.blueBg, C.blueBorder
    end
    return C.red, C.redBg, C.redBorder, "NOT ATTUNED"
end

local function StepPalette(state)
    if state == "completed" then return C.green, C.greenBg, C.greenBorder, "COMPLETED" end
    if state == "done" then return C.green, C.greenBg, C.greenBorder, "DONE" end
    if state == "in_progress" then return C.amber, C.amberBg, C.amberBorder, "IN PROGRESS" end
    if state == "on_quest" then return C.blue, C.blueBg, C.blueBorder, "ON QUEST" end
    if state == "skipped" then return C.skipped, C.skippedBg, C.skippedBorder, "SKIPPED" end
    if state == "next" then return C.accentBright, C.accentPill, C.accentDim, "NEXT" end
    return C.slate, C.slateBg, C.slateBorder, "NOT ACQUIRED"
end

local function SavePosition(frame)
    if not G.db then return end
    local cx, cy = G.Read(frame.GetCenter, frame)
    local ux, uy = G.Read(UIParent.GetCenter, UIParent)
    if G.Number(cx) and G.Number(cy) and G.Number(ux) and G.Number(uy) then
        G.db.x, G.db.y = floor(cx - ux + 0.5), floor(cy - uy + 0.5)
    end
end

function G.ResetPosition()
    if not G.window then return end
    G.window:ClearAllPoints()
    G.window:SetPoint("CENTER", UIParent, "CENTER", G.db and G.db.x or 0, G.db and G.db.y or 0)
end

function G.ResetScroll()
    local w = G.window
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
    labelBg:SetPoint("TOPLEFT", 0, 0); labelBg:SetSize(220, 24)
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
        G.NavigateLocation(self.loc, forcePopup)
    end)
end

local function CreateStepRow(parent)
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

    -- Hover-only dark-yellow Share button directly below the status pill (acquired quest steps only)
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
        if row.canShowShare and row.shareQuestId and type(G.GetQuestShareState) == "function" then
            local canShare, reason = G.GetQuestShareState(row.shareQuestId, row.shareLogIndex)
            row.shareEnabled = canShare == true
            row.shareReason = reason
        else
            row.shareEnabled = false
            row.shareReason = nil
        end
        row.PaintShareBtn(false)
    end

    function row.UpdateHover()
        local hovered = row._hoverSelf or row._hoverShare or row._hoverGiver
            or (type(row.IsMouseOver) == "function" and G.Read(row.IsMouseOver, row) == true)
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
        if row.shareEnabled and row.shareQuestId and type(G.ShareQuest) == "function" then
            G.ShareQuest(row.shareQuestId, row.shareQuestName, row.shareLogIndex)
        end
    end)

    row.progText = Font(row, 9, C.amber, "RIGHT")
    row.progText:SetPoint("TOPRIGHT", row, "TOPRIGHT", -12, -10)

    row.title = Font(row, 11, C.text, "LEFT")
    row.title:SetPoint("TOPLEFT", row.pill, "TOPRIGHT", 8, -1)
    row.title:SetPoint("RIGHT", -112, 0)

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

local function CreateCard(parent)
    local card = CreateFrame("Frame", nil, parent)
    card.bg = Fill(card, "BACKGROUND", C.card); card.bg:SetAllPoints()
    card.border = Border(card, C.border, 1, "BORDER", 0)
    card.stripe = Fill(card, "OVERLAY", C.red)
    card.stripe:SetPoint("TOPLEFT", 1, -1); card.stripe:SetPoint("BOTTOMLEFT", 1, 1); card.stripe:SetWidth(3)

    local head = CreateFrame("Button", nil, card)
    head:SetPoint("TOPLEFT", 0, 0); head:SetPoint("TOPRIGHT", 0, 0); head:SetHeight(58)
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

    card.place = Font(head, 12.5, C.text, "LEFT")
    card.place:SetPoint("TOPLEFT", iconFrame, "TOPRIGHT", 10, -1)

    card.unlock = Font(head, 10.5, C.accentBright, "LEFT")
    card.unlock:SetPoint("LEFT", card.place, "RIGHT", 8, 0)

    card.meta = Font(head, 9.5, C.dim, "LEFT", false)
    card.meta:SetPoint("LEFT", card.unlock, "RIGHT", 8, 0)
    card.meta:SetPoint("RIGHT", head, "RIGHT", -166, 0)

    card.subtitle = Font(head, 10, C.muted, "LEFT", false)
    card.subtitle:SetPoint("TOPLEFT", card.place, "BOTTOMLEFT", 0, -4)
    card.subtitle:SetPoint("RIGHT", head, "RIGHT", -166, 0)

    local chev = CreateFrame("Frame", nil, head)
    chev:SetPoint("RIGHT", -10, 0); chev:SetSize(22, 22)
    chev.bg = Fill(chev, "BACKGROUND", C.btn); chev.bg:SetAllPoints()
    chev.border = Border(chev, C.hairline, 1, "BORDER", 0)
    chev.text = Font(chev, 11, C.text, "CENTER"); chev.text:SetAllPoints()
    card.chev = chev

    local pill = CreateFrame("Frame", nil, head)
    pill:SetPoint("RIGHT", chev, "LEFT", -8, 0); pill:SetSize(112, 22)
    pill.bg = Fill(pill, "BACKGROUND", C.redBg); pill.bg:SetAllPoints()
    pill.border = Border(pill, C.redBorder, 1, "BORDER", 0)
    pill.text = Font(pill, 9.5, C.red, "CENTER"); pill.text:SetAllPoints()
    card.pill = pill

    card.hovered = false
    local function PaintHover()
        card.bg:SetColorTexture(unpack(card.hovered and C.cardHover or C.card))
        chev.border:SetColor(card.hovered and C.accentSoft or C.hairline)
        card.unlock:SetTextColor(unpack(C.accentBright))
    end
    head:SetScript("OnEnter", function() card.hovered = true; PaintHover() end)
    head:SetScript("OnLeave", function() card.hovered = false; PaintHover() end)
    head:SetScript("OnClick", function() if card.entryId then G.ToggleExpanded(card.entryId) end end)
    OnTheme(PaintHover)

    card.stepRows = {}
    return card
end

local function EnsureWindow()
    if G.window then return G.window end
    local w = CreateFrame("Frame", "GatekeeperWindow", UIParent)
    G.window = w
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
    w:SetScript("OnShow", function() G.RefreshUI() end)
    if UISpecialFrames then UISpecialFrames[#UISpecialFrames + 1] = "GatekeeperWindow" end

    w.bg = Fill(w, "BACKGROUND", C.hull); w.bg:SetAllPoints()
    w.outerBorder = Border(w, C.black, 1, "BORDER", 0)
    w.innerBorder = Border(w, C.border, 1, "BORDER", 1)
    w.topStripe = Fill(w, "OVERLAY", C.accent)
    w.topStripe:SetPoint("TOPLEFT", 2, -2); w.topStripe:SetPoint("TOPRIGHT", -2, -2); w.topStripe:SetHeight(2)
    w.cornerTicks = CornerTicks(w, C.accentDim, 9, 7, 1, 2, 10)

    local header = CreateFrame("Frame", nil, w)
    Level(header, w, 1)
    header:SetPoint("TOPLEFT", 2, -4); header:SetPoint("TOPRIGHT", -2, -4); header:SetHeight(42)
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
    emblemTex:SetTexture("Interface\\AddOns\\ArchmageX\\Modules\\Gatekeeper\\Icon")
    if emblemTex.SetTexCoord then emblemTex:SetTexCoord(0.03, 0.97, 0.03, 0.97) end
    w.headerIcon = emblem
    local title = Font(header, 14, C.text, "LEFT")
    title:SetPoint("LEFT", emblem, "RIGHT", 9, 0); title:SetText("GATEKEEPER")
    local verPill = CreateFrame("Frame", nil, header)
    verPill:SetPoint("LEFT", title, "RIGHT", 10, 0); verPill:SetSize(52, 18)
    verPill.bg = Fill(verPill, "BACKGROUND", C.accentPill); verPill.bg:SetAllPoints()
    verPill.border = Border(verPill, C.accentDim, 1, "BORDER", 0)
    local verTxt = Font(verPill, 9.5, C.text, "CENTER"); verTxt:SetAllPoints(); verTxt:SetText("v" .. (G.version or "0.1.0"))

    w.charTag = Font(header, 10, C.muted, "LEFT")
    w.charTag:SetPoint("LEFT", verPill, "RIGHT", 12, 0)

    w.closeBtn = CloseButton(header, 22, function() w:Hide() end)
    w.closeBtn:SetPoint("RIGHT", -10, 0)
    w.expandBtn = AlloyButton(header, "Expand All", 82, 22, function()
        G.SetAllExpanded(w.anyCollapsed == true)
    end)
    w.expandBtn:SetPoint("RIGHT", w.closeBtn, "LEFT", -8, 0)
    w.refreshBtn = AlloyButton(header, "Refresh", 64, 22, function()
        G.EvaluateAll(); G.RefreshUI()
    end)
    w.refreshBtn:SetPoint("RIGHT", w.expandBtn, "LEFT", -6, 0)
    w.loremasterBtn = AlloyButton(header, "Loremaster", 86, 22, function()
        w:Hide()
        local lm = _G.ArchmageX and _G.ArchmageX.Module and _G.ArchmageX.Module("Loremaster")
        if lm and type(lm.ShowWindow) == "function" then
            lm.ShowWindow()
        elseif _G.ArchmageX and type(_G.ArchmageX.Open) == "function" then
            _G.ArchmageX:Open("Loremaster", "open")
        end
    end)
    w.loremasterBtn:SetPoint("RIGHT", w.refreshBtn, "LEFT", -6, 0)

    -- Telemetry + Filter deck
    local deck = CreateFrame("Frame", nil, w)
    deck:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 12, -10)
    deck:SetPoint("TOPRIGHT", header, "BOTTOMRIGHT", -12, -10)
    deck:SetHeight(58)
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

    local filterSpecs = {
        { key = "all",      label = "ALL (8)",       width = 72 },
        { key = "core",     label = "CORE (6)",      width = 80 },
        { key = "upcoming", label = "UPCOMING (2)",  width = 104 },
        { key = "needed",   label = "NEEDED (8)",    width = 90 },
        { key = "attuned",  label = "ATTUNED (0)",   width = 94 },
    }
    w.filterBtns = {}
    local prevBtn
    for _, spec in ipairs(filterSpecs) do
        local fb = AlloyButton(deck, spec.label, spec.width, 19, function() G.SetFilter(spec.key) end)
        if prevBtn then fb:SetPoint("LEFT", prevBtn, "RIGHT", 6, 0)
        else fb:SetPoint("BOTTOMLEFT", deck, "BOTTOMLEFT", 12, 6) end
        w.filterBtns[spec.key] = fb
        prevBtn = fb
    end
    w.noteTag = Font(deck, 9.5, C.dim, "RIGHT")
    w.noteTag:SetPoint("BOTTOMRIGHT", deck, "BOTTOMRIGHT", -12, 10)
    w.noteTag:SetText("Character-independent live scan")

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

    local scroll = ScrollBar(well, 10, 505, function(_, val)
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
        scroll:SetValue(max(0, min(hi or 0, cur - delta * 44)))
    end)

    w.emptyText = Font(clip, 11, C.muted, "CENTER")
    w.emptyText:SetPoint("CENTER", 0, 0)
    w.emptyText:Hide()

    local footer = CreateFrame("Frame", nil, w)
    footer:SetPoint("BOTTOMLEFT", 14, 8); footer:SetPoint("BOTTOMRIGHT", -14, 8); footer:SetHeight(18)
    local leftFoot = Font(footer, 9.5, C.dim, "LEFT")
    leftFoot:SetPoint("LEFT", 0, 0)
    leftFoot:SetText("Barrow Deeps & Hyjal Summit require no attunement - Guide: wow4ever.quest")
    local rightFoot = Font(footer, 9.5, C.muted, "RIGHT")
    rightFoot:SetPoint("RIGHT", 0, 0)
    rightFoot:SetText("/gatekeeper - /gk - /attune")

    w.headers = { CreateSectionHeader(content), CreateSectionHeader(content) }
    w.cards = {}
    for i = 1, #G.ENTRIES do w.cards[i] = CreateCard(content) end

    OnTheme(function()
        w.topStripe:SetColorTexture(unpack(C.accent))
        w.cornerTicks:SetColor(C.accentDim)
        emblem.border:SetColor(C.accentDim)
        verPill.bg:SetColorTexture(unpack(C.accentPill))
        verPill.border:SetColor(C.accentDim)
        w.summaryPct:SetTextColor(unpack(C.accentBright))
        w.progressFill:SetColorTexture(unpack(C.accent))
        if w:IsShown() then G.RefreshUI() end
    end)

    G.ResetPosition()
    return w
end

function G.RefreshUI()
    local w = G.window
    if not w or not w:IsShown() then return end
    local report = G.EvaluateAll()
    local sum = report.summary
    local fc = report.filterCounts
    local pName = (type(UnitName) == "function" and G.Read(UnitName, "player")) or "Hero"
    local cls = (report.classToken and report.classToken ~= "")
        and (" " .. report.classToken:sub(1, 1) .. report.classToken:sub(2):lower()) or ""
    w.charTag:SetText(tostring(pName) .. " - " .. report.faction .. cls .. " Lv" .. tostring(report.level))
    w.charTag:SetTextColor(unpack(report.faction == "Horde" and C.horde or C.alliance))

    local sumText = string.format("%d / %d CORE UNLOCKS - %d / %d UPCOMING RAIDS",
        sum.coreDone, sum.coreTotal, sum.upDone, sum.upTotal)
    if sum.totalAcquired > 0 then
        sumText = sumText .. string.format(" - %d ACQUIRED", sum.totalAcquired)
        if sum.totalInProgress > 0 then
            sumText = sumText .. string.format(" - %d/%d IN PROGRESS", sum.totalInProgress, sum.totalAcquired)
        end
        if sum.totalReady > 0 then
            sumText = sumText .. string.format(" - |cff2cd878%d/%d DONE|r", sum.totalReady, sum.totalAcquired)
        end
    end
    w.summaryText:SetText(sumText)
    local pct = sum.coreTotal > 0 and floor(sum.coreDone * 100 / sum.coreTotal + 0.5) or 0
    w.summaryPct:SetText(pct .. "% CORE")
    local trackW = max(10, (G.Read(w.progressTrack.GetWidth, w.progressTrack) or 1148) - 2)
    w.progressFill:SetWidth(max(1, floor(trackW * sum.coreDone / max(1, sum.coreTotal))))

    w.filterBtns.all:SetText("ALL (" .. fc.all .. ")")
    w.filterBtns.core:SetText("CORE (" .. fc.core .. ")")
    w.filterBtns.upcoming:SetText("UPCOMING (" .. fc.upcoming .. ")")
    w.filterBtns.needed:SetText("NEEDED (" .. fc.needed .. ")")
    w.filterBtns.attuned:SetText("ATTUNED (" .. fc.attuned .. ")")
    local filter = (G.db and G.db.filter) or "all"
    for key, btn in pairs(w.filterBtns) do
        btn:SetActive(key == filter)
    end

    local shown = {}
    local anyCollapsed = false
    for _, ev in ipairs(report.entries) do
        local keep = filter == "all"
            or (filter == "core" and ev.group == "active")
            or (filter == "upcoming" and ev.group == "upcoming")
            or (filter == "needed" and not ev.attuned)
            or (filter == "attuned" and ev.attuned)
        if keep then
            shown[#shown + 1] = ev
            if not (G.db and G.db.expanded[ev.id]) then anyCollapsed = true end
        end
    end
    w.anyCollapsed = anyCollapsed
    w.expandBtn:SetText(anyCollapsed and "Expand All" or "Collapse All")

    for _, hdr in ipairs(w.headers) do hdr:Hide() end
    for _, card in ipairs(w.cards) do
        for _, r in ipairs(card.stepRows) do
            r.canShowShare = false
            r._hoverSelf, r._hoverShare, r._hoverGiver = false, false, false
            if r.shareBtn then r.shareBtn:Hide() end
            r:Hide()
        end
        card:Hide()
    end

    local y = 0
    local hdrIdx, lastGroup = 0, nil
    local contentW = max(300, (G.Read(w.clip.GetWidth, w.clip) or 1146))
    w.content:SetWidth(contentW)
    w.emptyText:SetShown(#shown == 0)
    if #shown == 0 then
        w.emptyText:SetText("No attunements match the selected filter.")
    end

    for idx, ev in ipairs(shown) do
        if ev.group ~= lastGroup then
            lastGroup = ev.group
            hdrIdx = hdrIdx + 1
            local hdr = w.headers[hdrIdx]
            if hdr then
                hdr:ClearAllPoints()
                hdr:SetPoint("TOPLEFT", w.content, "TOPLEFT", 0, -y)
                hdr:SetWidth(contentW)
                hdr.text:SetText(ev.group == "upcoming" and "UPCOMING RAIDS (NO DATE YET)" or "LEVEL 60 KEYS & ATTUNEMENTS")
                hdr:Show()
                y = y + 28
            end
        end

        local card = w.cards[idx]
        card.entryId = ev.id
        card:ClearAllPoints()
        card:SetPoint("TOPLEFT", w.content, "TOPLEFT", 0, -y)
        card:SetWidth(contentW)

        local sCol, sBg, sBorder, defaultBadge = StatusPalette(ev.status, ev.warning)
        local badgeText = defaultBadge or (ev.stepsDone .. " / " .. ev.stepsTotal)
        card.stripe:SetColorTexture(unpack(sCol))
        card.border:SetColor(ev.status == "attuned" and sBorder or C.border)
        card.icon:SetTexture(ev.icon or "Interface\\Icons\\INV_Misc_Key_14")
        card.place:SetText(ev.place)
        card.unlock:SetText(ev.title)
        card.meta:SetText("- " .. Dash(ev.meta))
        card.subtitle:SetText(ev.subtitle)
        card.subtitle:SetTextColor(unpack(ev.warning and C.amber or (ev.attuned and C.green or (ev.status == "progress" and C.amber or C.muted))))
        card.pillBg = card.pill.bg
        card.pill.bg:SetColorTexture(unpack(sBg))
        card.pill.border:SetColor(sBorder)
        card.pill.text:SetText(badgeText)
        card.pill.text:SetTextColor(unpack(sCol))

        local expanded = G.db and G.db.expanded[ev.id] == true
        card.chev.text:SetText(expanded and "-" or "+")

        local h = 58
        if expanded then
            for sIdx, step in ipairs(ev.steps) do
                local row = card.stepRows[sIdx]
                if not row then
                    row = CreateStepRow(card)
                    card.stepRows[sIdx] = row
                end
                local isAcquired = (step.state == "on_quest" or step.state == "in_progress" or step.state == "done")
                    and step.activeQuestId ~= nil
                row.canShowShare = isAcquired
                row.shareQuestId = isAcquired and step.activeQuestId or nil
                row.shareLogIndex = isAcquired and step.logIndex or nil
                row.shareQuestName = step.name

                local pCol, pBg, pBdr, pTxt = StepPalette(step.state)
                row.stripe:SetColorTexture(unpack(pCol))
                row.pillBg:SetColorTexture(unpack(pBg))
                row.pillBorder:SetColor(pBdr)
                row.pillText:SetTextColor(unpack(pCol))
                row.pillText:SetText(pTxt)

                local progStr = (step.progress and step.progress.summaryText) or ""
                row.progText:SetText(progStr)
                row.progText:SetTextColor(unpack(step.state == "done" and C.green or (step.state == "in_progress" and C.amber or C.blue)))

                local rightPad = progStr ~= "" and 112 or 14
                row.title:ClearAllPoints()
                row.title:SetPoint("TOPLEFT", row.pill, "TOPRIGHT", 8, -1)
                row.title:SetPoint("RIGHT", -rightPad, 0)

                local sub = (step.requireAll and step.subTotal > 1) and (" (" .. step.subDone .. "/" .. step.subTotal .. ")") or ""
                local opt = step.optional and " [Optional]" or ""
                local reqTag = ""
                if step.minLevel and step.minLevel > 0 and not step.levelReady
                    and step.state ~= "completed" and step.state ~= "skipped" and not isAcquired then
                    reqTag = " |cffff5252[Req Lv " .. step.minLevel .. "]|r"
                end
                row.title:SetText(sIdx .. ". " .. step.name .. sub .. opt .. reqTag)
                row.title:SetTextColor(unpack((step.state == "completed" or step.state == "skipped") and C.muted or C.text))

                local sLoc = G.ParseLocation(step.location or step.giver, ev, step.name)
                row.giverBtn.loc = sLoc
                local mapPrefix = sLoc and "|cff4ca8ff[Map]|r " or ""
                local giverLine = mapPrefix .. "Giver: " .. Dash(step.giver or "Unknown")
                if step.state == "next" or step.state == "pending" then
                    if step.minLevel and step.minLevel > 0 and not step.levelReady then
                        giverLine = giverLine .. "  |cffff5252- Req Lv " .. step.minLevel .. "|r"
                    elseif step.state == "next" then
                        giverLine = giverLine .. "  |cff2cd878- Available|r"
                    end
                end
                row.giver:SetText(giverLine)

                local noteLine = Dash(step.note or "")
                if isAcquired and step.progress and #step.progress.lines > 0 then
                    noteLine = table.concat(step.progress.lines, " - ")
                end
                row.note:SetText(noteLine)

                local visGiver = giverLine:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
                local giverLines = max(1, ceil(#visGiver / 145))
                row.giverBtn:SetHeight(max(14, giverLines * 13))
                local noteLines = max(1, ceil(#noteLine / 145))
                local rowH = max(56, 30 + giverLines * 13 + noteLines * 13)

                row:ClearAllPoints()
                row:SetPoint("TOPLEFT", card, "TOPLEFT", 4, -h)
                row:SetPoint("TOPRIGHT", card, "TOPRIGHT", -2, -h)
                row:SetHeight(rowH)
                row._hoverSelf, row._hoverShare, row._hoverGiver = false, false, false
                row:Show()
                row.UpdateHover()
                h = h + rowH
            end
            h = h + 6
        end
        card:SetHeight(h)
        card:Show()
        y = y + h + 8
    end

    local totalH = max(10, y)
    w.content:SetHeight(totalH)
    local viewH = max(100, G.Read(w.clip.GetHeight, w.clip) or 505)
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
    if G.waypointPopup then return G.waypointPopup end
    local p = CreateFrame("Frame", "GatekeeperWaypointPopup", UIParent)
    G.waypointPopup = p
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
    if UISpecialFrames then UISpecialFrames[#UISpecialFrames + 1] = "GatekeeperWaypointPopup" end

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
        if loc then G.NavigateLocation(loc, false) end
    end, "accent")
    p.openMapBtn:SetPoint("RIGHT", p.closeAction, "LEFT", -8, 0)

    OnTheme(function()
        p.topStripe:SetColorTexture(unpack(C.accent))
        p.cornerTicks:SetColor(C.accentDim)
        ebWrap.border:SetColor(C.accentDim)
    end)
    return p
end

function G.ShowWaypointPopup(loc)
    if not G.Table(loc) then return end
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

function G.ShowWindow()
    local w = EnsureWindow()
    w:Show()
    w:Raise()
    G.RefreshTheme()
    G.RefreshUI()
end

function G.ToggleWindow()
    local w = EnsureWindow()
    if w:IsShown() then w:Hide() else G.ShowWindow() end
end
