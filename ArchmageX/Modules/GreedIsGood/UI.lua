local _, _AMX = ...; local G = _AMX and _AMX.Module and _AMX.Module("GreedIsGood") or _AMX
local FONT = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
local unpack = unpack or table.unpack

local C = {
    hull        = { 0.028, 0.032, 0.041, 1.00 },
    chrome      = { 0.048, 0.054, 0.068, 1.00 },
    card        = { 0.046, 0.052, 0.064, 0.98 },
    border      = { 0.188, 0.204, 0.239, 1.00 },
    hairline    = { 0.125, 0.137, 0.165, 1.00 },
    accent      = { 0.910, 0.129, 0.153, 1.00 },
    accentBright= { 1.000, 0.294, 0.318, 1.00 },
    accentPill  = { 0.165, 0.051, 0.063, 1.00 },
    btn         = { 0.098, 0.106, 0.128, 1.00 },
    btnHover    = { 0.160, 0.142, 0.162, 1.00 },
    text        = { 0.945, 0.957, 0.973, 1.00 },
    muted       = { 0.588, 0.620, 0.678, 1.00 },
    dim         = { 0.420, 0.451, 0.510, 1.00 },
    live        = { 0.133, 0.773, 0.369, 1.00 },
    paused      = { 0.960, 0.720, 0.180, 1.00 },
    demo        = { 0.659, 0.220, 1.000, 1.00 },
}

local themeCallbacks = {}
local function OnTheme(fn) themeCallbacks[#themeCallbacks + 1] = fn end

local function RefreshPalette()
    local theme = ArchmageX and ArchmageX.GetActiveTheme and ArchmageX:GetActiveTheme()
    if theme and theme.r and theme.g and theme.b then
        C.accent[1], C.accent[2], C.accent[3] = theme.r, theme.g, theme.b
        C.accentBright[1] = math.min(1, theme.r * 1.12 + 0.15)
        C.accentBright[2] = math.min(1, theme.g * 1.12 + 0.15)
        C.accentBright[3] = math.min(1, theme.b * 1.12 + 0.15)
        C.accentPill[1] = 0.030 + theme.r * 0.150
        C.accentPill[2] = 0.030 + theme.g * 0.150
        C.accentPill[3] = 0.040 + theme.b * 0.150
    end
end

function G.SyncTheme()
    RefreshPalette()
    for _, fn in ipairs(themeCallbacks) do pcall(fn) end
    if G.popout and G.popout.chart then G.popout.chart:SyncTheme() end
    if G.fullWin and G.fullWin.chart then G.fullWin.chart:SyncTheme() end
    if G.fullWin and G.fullWin.nwChart then G.fullWin.nwChart:SyncTheme() end
end

local function Fill(parent, layer, color, sub)
    local t = parent:CreateTexture(nil, layer or "BACKGROUND", nil, sub or 0)
    t:SetColorTexture(color[1], color[2], color[3], color[4] or 1)
    return t
end

local function Border(frame, color)
    local t = Fill(frame, "BORDER", color); t:SetPoint("TOPLEFT"); t:SetPoint("TOPRIGHT"); t:SetHeight(1)
    local b = Fill(frame, "BORDER", color); b:SetPoint("BOTTOMLEFT"); b:SetPoint("BOTTOMRIGHT"); b:SetHeight(1)
    local l = Fill(frame, "BORDER", color); l:SetPoint("TOPLEFT"); l:SetPoint("BOTTOMLEFT"); l:SetWidth(1)
    local r = Fill(frame, "BORDER", color); r:SetPoint("TOPRIGHT"); r:SetPoint("BOTTOMRIGHT"); r:SetWidth(1)
    return {
        SetColor = function(_, c)
            t:SetColorTexture(c[1], c[2], c[3], c[4] or 1)
            b:SetColorTexture(c[1], c[2], c[3], c[4] or 1)
            l:SetColorTexture(c[1], c[2], c[3], c[4] or 1)
            r:SetColorTexture(c[1], c[2], c[3], c[4] or 1)
        end,
    }
end

local function CornerTicks(frame, len)
    len = len or 7
    local parts = {}
    local function Pair(p, x, y, sx, sy)
        local h = Fill(frame, "OVERLAY", C.accent, 2)
        h:SetSize(len, 1); h:SetPoint(p, frame, p, x, y)
        local v = Fill(frame, "OVERLAY", C.accent, 2)
        v:SetSize(1, len); v:SetPoint(p, frame, p, x, y)
        parts[#parts + 1] = h; parts[#parts + 1] = v
        local _ = sx, sy
    end
    Pair("TOPLEFT", 1, -1, 1, -1)
    Pair("TOPRIGHT", -1, -1, -1, -1)
    Pair("BOTTOMLEFT", 1, 1, 1, 1)
    Pair("BOTTOMRIGHT", -1, 1, -1, 1)
    OnTheme(function()
        for _, p in ipairs(parts) do p:SetColorTexture(C.accent[1], C.accent[2], C.accent[3], 0.85) end
    end)
end

local function Font(parent, size, color, justify)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetFont(FONT, size or 10, "")
    fs:SetJustifyH(justify or "LEFT")
    fs:SetWordWrap(false)
    if fs.SetShadowColor then fs:SetShadowColor(0, 0, 0, 0.9) end
    if fs.SetShadowOffset then fs:SetShadowOffset(1, -1) end
    local c = color or C.text
    fs:SetTextColor(c[1], c[2], c[3], c[4] or 1)
    return fs
end

local function MicroBtn(parent, label, w, h, onClick, tipTitle, tipDesc)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(w, h)
    b.bg = Fill(b, "BACKGROUND", C.btn)
    b.bg:SetAllPoints()
    b.border = Border(b, C.hairline)
    b.label = Font(b, 8.5, C.text, "CENTER")
    b.label:SetAllPoints()
    b.label:SetText(label)
    b._active = false
    local function Paint()
        local bg = b._active and C.accentPill or (b._hov and C.btnHover or C.btn)
        local bd = b._active and C.accent or (b._hov and C.accentBright or C.hairline)
        b.bg:SetColorTexture(bg[1], bg[2], bg[3], bg[4] or 1)
        b.border:SetColor(bd)
    end
    b.SetActive = function(self, on) self._active = on == true; Paint() end
    b.Paint = Paint
    OnTheme(Paint)
    b:SetScript("OnEnter", function(self)
        self._hov = true; Paint()
        if tipTitle and GameTooltip then
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(tipTitle, 1, 1, 1)
            local desc = type(tipDesc) == "function" and tipDesc() or tipDesc
            if desc then GameTooltip:AddLine(desc, 0.72, 0.76, 0.82, true) end
            GameTooltip:Show()
        end
    end)
    b:SetScript("OnLeave", function(self)
        self._hov = false; Paint()
        if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    b:SetScript("OnClick", function() if onClick then onClick() end end)
    return b
end

local function CursorUI()
    local x, y = G.Read(GetCursorPosition)
    local s = G.Read(UIParent.GetEffectiveScale, UIParent)
    if G.Number(x) and G.Number(y) and G.Number(s) and s > 0 then return x / s, y / s end
end

local function PopoutScaleRel(frame)
    local own = G.Read(frame.GetEffectiveScale, frame)
    local root = G.Read(UIParent.GetEffectiveScale, UIParent)
    if G.Number(own) and G.Number(root) and root > 0 then return own / root end
    return (G.db and G.db.popoutScale) or 1
end

local function PositionPopout(frame)
    local db = G.db or G.EnsureDB()
    frame:ClearAllPoints()
    local pos = db.pos
    if G.Table(pos) and G.Text(pos.point) and G.Number(pos.x) and G.Number(pos.y) then
        local div = (pos.uiUnits == true) and PopoutScaleRel(frame) or 1
        frame:SetPoint(pos.point, UIParent, pos.relativePoint or pos.point, pos.x / div, pos.y / div)
    else
        frame:SetPoint("CENTER", UIParent, "CENTER", 260, -110)
    end
end

function G.ApplyPopoutGeometry()
    local frame = G.popout
    if not frame then return end
    local db = G.db or G.EnsureDB()
    local w = math.floor(G.POPOUT_BASE_W * (db.popoutWidthPct or 100) / 100 + 0.5)
    local h = math.floor(G.POPOUT_BASE_H * (db.popoutHeightPct or 100) / 100 + 0.5)
    frame:SetSize(w, h)
    frame:SetScale(db.popoutScale or 1.0)
    PositionPopout(frame)
    if frame.title then
        frame.title:SetText(w < 270 and "GIG" or "GREED IS GOOD")
    end
    if frame.chart then frame.chart:Refresh() end
end

-- Dual-mode corner resize grip:
--   Drag WITHOUT Shift -> uniform SetScale (5% ticks)
--   Drag WITH Shift    -> non-uniform width% & height% snapping in 5% ticks
--                         (header/footer stay fixed height; chart viewport stretches)
local function AttachDualResizeGrip(frame)
    local grip = CreateFrame("Button", nil, frame)
    grip:SetSize(14, 14)
    grip:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -1, 1)
    if grip.SetFrameLevel and frame.GetFrameLevel then
        grip:SetFrameLevel((frame:GetFrameLevel() or 1) + 8)
    end
    -- Subtle 3-bar diagonal grip texture
    for i = 1, 3 do
        local d = Fill(grip, "OVERLAY", C.muted, 3)
        d:SetSize(i * 3, 1)
        d:SetPoint("BOTTOMRIGHT", grip, "BOTTOMRIGHT", -2, 2 + (3 - i) * 3)
    end

    local badge = CreateFrame("Frame", nil, frame)
    badge:SetSize(118, 18)
    badge:SetPoint("CENTER", frame, "CENTER", 0, 0)
    if badge.SetFrameLevel and frame.GetFrameLevel then
        badge:SetFrameLevel((frame:GetFrameLevel() or 1) + 12)
    end
    badge.bg = Fill(badge, "BACKGROUND", { 0.04, 0.05, 0.07, 0.94 })
    badge.bg:SetAllPoints()
    badge.border = Border(badge, C.accent)
    badge.text = Font(badge, 9.5, C.text, "CENTER")
    badge.text:SetAllPoints()
    badge:Hide()
    frame.resizeBadge = badge

    local function UpdateResize()
        local drag = frame._resize
        if not drag then return end
        local cx, cy = CursorUI()
        if not cx then return end
        local db = G.db or G.EnsureDB()
        if drag.mode == "stretch" then
            local dx = (cx - drag.cx) / drag.scale
            local dy = (drag.cy - cy) / drag.scale
            local rawW = ((drag.w + dx) / G.POPOUT_BASE_W) * 100
            local rawH = ((drag.h + dy) / G.POPOUT_BASE_H) * 100
            local newW = G.Snap(rawW, 5, 60, 300)
            local newH = G.Snap(rawH, 5, 60, 300)
            if newW ~= db.popoutWidthPct or newH ~= db.popoutHeightPct then
                db.popoutWidthPct = newW
                db.popoutHeightPct = newH
                db.pos = drag.pos
                G.ApplyPopoutGeometry()
            end
            badge.text:SetText(string.format("%d%% x %d%%  [5%%]", newW, newH))
            badge:Show()
        else
            local w, h = drag.w, drag.h
            local change = ((cx - drag.cx) * w + (drag.cy - cy) * h) / (w * w + h * h)
            local newScale = G.Snap(drag.scale + change, 0.05, 0.50, 2.50)
            if newScale ~= db.popoutScale then
                db.popoutScale = newScale
                db.pos = drag.pos
                G.ApplyPopoutGeometry()
            end
            badge.text:SetText(string.format("Scale %d%%", math.floor(newScale * 100 + 0.5)))
            badge:Show()
        end
    end

    grip:RegisterForDrag("LeftButton")
    grip:SetScript("OnEnter", function(self)
        if GameTooltip then
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText("Resize Popout", 1, 1, 1)
            GameTooltip:AddLine("Drag: Uniform scale (5% ticks)", 0.78, 0.82, 0.88)
            GameTooltip:AddLine("Shift + Drag: Non-uniform Width & Height (5% ticks)", 0.78, 0.82, 0.88)
            GameTooltip:Show()
        end
    end)
    grip:SetScript("OnLeave", function(self)
        if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    grip:SetScript("OnDragStart", function()
        local cx, cy = CursorUI()
        local left, top = G.Read(frame.GetLeft, frame), G.Read(frame.GetTop, frame)
        local rootH = G.Read(UIParent.GetHeight, UIParent) or 1080
        local rootL = G.Read(UIParent.GetLeft, UIParent) or 0
        local rootT = G.Read(UIParent.GetTop, UIParent) or rootH
        if not cx or not G.Number(left) or not G.Number(top) then return end
        local rel = PopoutScaleRel(frame)
        local x = left * rel - rootL
        local y = top * rel - rootT
        local shiftHeld = G.Read(IsShiftKeyDown) == true
        frame._resize = {
            mode = shiftHeld and "stretch" or "scale",
            cx = cx, cy = cy,
            w = G.Read(frame.GetWidth, frame) or G.POPOUT_BASE_W,
            h = G.Read(frame.GetHeight, frame) or G.POPOUT_BASE_H,
            scale = (G.db and G.db.popoutScale) or 1.0,
            pos = { point = "TOPLEFT", relativePoint = "TOPLEFT", x = x, y = y, uiUnits = true },
        }
        grip:SetScript("OnUpdate", UpdateResize)
    end)
    grip:SetScript("OnDragStop", function()
        UpdateResize()
        frame._resize = nil
        grip:SetScript("OnUpdate", nil)
        badge:Hide()
    end)
    frame.resizeGrip = grip
    frame.UpdateResize = UpdateResize
end

local function CreatePopout()
    if G.popout then return G.popout end
    local db = G.db or G.EnsureDB()
    local f = CreateFrame("Frame", "GreedIsGoodPopout", UIParent)
    G.popout = f
    f:SetSize(G.POPOUT_BASE_W, G.POPOUT_BASE_H)
    f:SetFrameStrata("MEDIUM")
    if ArchmageX and ArchmageX.MakeToplevel then ArchmageX.MakeToplevel(f) elseif f.SetToplevel then f:SetToplevel(true) end
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")

    f.bg = Fill(f, "BACKGROUND", C.hull)
    f.bg:SetAllPoints()
    f.border = Border(f, C.border)
    CornerTicks(f, 6)

    -- Top accent crown hairline
    f.crown = Fill(f, "OVERLAY", C.accent, 1)
    f.crown:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
    f.crown:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -1)
    f.crown:SetHeight(1)
    OnTheme(function() f.crown:SetColorTexture(C.accent[1], C.accent[2], C.accent[3], 0.90) end)

    -- Fixed-height minimalist Header (22px)
    local header = CreateFrame("Frame", nil, f)
    header:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -2)
    header:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -2)
    header:SetHeight(22)
    header.bg = Fill(header, "BACKGROUND", C.chrome)
    header.bg:SetAllPoints()
    header.sep = Fill(header, "BORDER", C.hairline)
    header.sep:SetPoint("BOTTOMLEFT"); header.sep:SetPoint("BOTTOMRIGHT"); header.sep:SetHeight(1)
    f.header = header

    f.statusDot = Fill(header, "OVERLAY", C.live, 2)
    f.statusDot:SetSize(5, 5)
    f.statusDot:SetPoint("LEFT", header, "LEFT", 7, 0)

    f.title = Font(header, 9.5, C.text, "LEFT")
    f.title:SetPoint("LEFT", f.statusDot, "RIGHT", 5, 0)
    f.title:SetText("GREED IS GOOD")

    f.closeBtn = MicroBtn(header, "X", 16, 16, function() G.SetOption("popoutOpen", false) end, "Close Popout", "Hide popout (session keeps recording).")
    f.closeBtn:SetPoint("RIGHT", header, "RIGHT", -4, 0)

    f.cfgBtn = MicroBtn(header, "*", 16, 16, function() if G.OpenSettings then G.OpenSettings() end end, "Settings", "Chart mode, hero size/padding, valuation & forecasting.")
    f.cfgBtn:SetPoint("RIGHT", f.closeBtn, "LEFT", -3, 0)

    f.nwBtn = MicroBtn(header, "NW", 24, 16, function() if G.OpenFull then G.OpenFull("networth") end end, "Net Worth", "Open permanent Net Worth chart, wealth telemetry & level history.")
    f.nwBtn:SetPoint("RIGHT", f.cfgBtn, "LEFT", -3, 0)

    f.fullBtn = MicroBtn(header, "+", 16, 16, function() if G.OpenFull then G.OpenFull("session") end end, "Full Ledger & Loot Items", "Open full 16:9 chart, looted items (Sell/Keep) & session history.")
    f.fullBtn:SetPoint("RIGHT", f.nwBtn, "LEFT", -3, 0)

    f.tfBtn = MicroBtn(header, "5m", 24, 16, function() G.CycleTimeframe() end, "Candle Interval", function()
        local parts = {}
        for _, tf in ipairs(G.GetEnabledTimeframes()) do
            parts[#parts + 1] = G.TIMEFRAME_LABELS[tf] or tostring(tf)
        end
        return "Cycling: " .. table.concat(parts, " / ") .. " (configure in Settings). GPH & +1h forecast stay identical across timeframes."
    end)
    f.tfBtn:SetPoint("RIGHT", f.fullBtn, "LEFT", -3, 0)

    f.modeBtn = MicroBtn(header, db.chartMode == "candles" and "C" or "L", 18, 16, function()
        G.SetOption("chartMode", (G.db.chartMode == "candles") and "line" or "candles")
    end, "Chart Mode", "Toggle between Candlesticks (C) and Smooth Line (L).")
    f.modeBtn:SetPoint("RIGHT", f.tfBtn, "LEFT", -3, 0)

    -- Fixed-height minimalist Footer (18px)
    local footer = CreateFrame("Frame", nil, f)
    footer:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 1, 1)
    footer:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -1, 1)
    footer:SetHeight(18)
    footer.bg = Fill(footer, "BACKGROUND", C.chrome)
    footer.bg:SetAllPoints()
    footer.sep = Fill(footer, "BORDER", C.hairline)
    footer.sep:SetPoint("TOPLEFT"); footer.sep:SetPoint("TOPRIGHT"); footer.sep:SetHeight(1)
    f.footer = footer

    f.footerLeft = Font(footer, 8.5, C.muted, "LEFT")
    f.footerLeft:SetPoint("LEFT", footer, "LEFT", 7, 0)
    f.footerRight = Font(footer, 8.5, C.text, "RIGHT")
    f.footerRight:SetPoint("RIGHT", footer, "RIGHT", -18, 0)

    local function SavePopoutPos(self)
        local point, rel, relPoint, x, y = self:GetPoint(1)
        if (rel == UIParent or rel == nil) and G.Text(point) and G.Number(x) and G.Number(y) then
            G.db.pos = { point = point, relativePoint = relPoint or point, x = x, y = y }
        end
    end

    local function WireDrag(region)
        region:EnableMouse(true)
        if region.EnableMouseWheel then region:EnableMouseWheel(true) end
        region:SetScript("OnMouseWheel", function(_, delta)
            if f.chart and f.chart.ZoomY then f.chart:ZoomY(delta) end
        end)
        region:RegisterForDrag("LeftButton")
        region:SetScript("OnDragStart", function()
            if G.db and G.db.locked then return end
            f:StartMoving()
        end)
        region:SetScript("OnDragStop", function()
            f:StopMovingOrSizing()
            SavePopoutPos(f)
        end)
    end
    WireDrag(header)
    WireDrag(footer)

    -- Stretched Chart Viewport between fixed header & fixed footer
    local chart = G.CreateChart(f, {
        isPopout = true,
        zoomKey = "popoutYZoom",
        zoomBadgeParent = footer,
        zoomBadgeAnchor = f.footerRight,
        onZoomBadgeUpdate = function(shown)
            f.footerLeft:ClearAllPoints()
            f.footerLeft:SetPoint("LEFT", footer, "LEFT", 7, 0)
            f.footerLeft:SetPoint("RIGHT", (shown and f.chart and f.chart.zoomBadge) or f.footerRight, "LEFT", -6, 0)
        end,
        markerWidth = 9,
        scaleWidth = 36,
        dragFrame = f,
        onDragStop = SavePopoutPos,
    })
    chart:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 3, -3)
    chart:SetPoint("BOTTOMRIGHT", footer, "TOPRIGHT", -3, 3)
    f.chart = chart

    AttachDualResizeGrip(f)

    if f.EnableMouseWheel then f:EnableMouseWheel(true) end
    f:SetScript("OnMouseWheel", function(_, delta)
        if f.chart and f.chart.ZoomY then f.chart:ZoomY(delta) end
    end)

    f:SetScript("OnDragStart", function(self)
        if G.db and G.db.locked then return end
        self:StartMoving()
    end)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        SavePopoutPos(self)
    end)

    G.ApplyPopoutGeometry()
    if not db.popoutOpen then f:Hide() end
    return f
end

function G.ShowPopout()
    local f = CreatePopout()
    f:Show()
    G.ApplyPopoutGeometry()
    if G.RefreshAll then G.RefreshAll() end
    return f
end

-- Settings Window
local function SliderRow(parent, label, y, minV, maxV, step, getVal, fmt, onChange, x, colW)
    local row = CreateFrame("Frame", nil, parent)
    if x and colW then
        row:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
        row:SetSize(colW, 24)
    else
        row:SetPoint("TOPLEFT", parent, "TOPLEFT", 14, y)
        row:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -14, y)
        row:SetHeight(24)
    end
    local lbl = Font(row, 9.5, C.text, "LEFT")
    lbl:SetPoint("LEFT", row, "LEFT", 0, 0)
    lbl:SetText(label)

    local valTxt = Font(row, 9.5, C.accentBright, "RIGHT")
    valTxt:SetPoint("RIGHT", row, "RIGHT", 0, 0)
    valTxt:SetWidth(52)

    local plus = MicroBtn(row, "+", 18, 16, function()
        local v = G.Snap(getVal() + step, step, minV, maxV)
        onChange(v)
    end)
    plus:SetPoint("RIGHT", valTxt, "LEFT", -6, 0)

    local minus = MicroBtn(row, "-", 18, 16, function()
        local v = G.Snap(getVal() - step, step, minV, maxV)
        onChange(v)
    end)
    minus:SetPoint("RIGHT", plus, "LEFT", -3, 0)

    row.Sync = function()
        local v = getVal()
        valTxt:SetText(fmt and fmt(v) or tostring(v))
    end
    return row
end

local function ToggleRow(parent, label, y, getVal, onToggle, x, colW, tipTitle, tipDesc)
    local row = CreateFrame("Frame", nil, parent)
    if x and colW then
        row:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
        row:SetSize(colW, 22)
    else
        row:SetPoint("TOPLEFT", parent, "TOPLEFT", 14, y)
        row:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -14, y)
        row:SetHeight(22)
    end
    local lbl = Font(row, 9.5, C.text, "LEFT")
    lbl:SetPoint("LEFT", row, "LEFT", 0, 0)
    lbl:SetText(label)

    local btn = MicroBtn(row, "ON", 42, 16, function()
        onToggle(not getVal())
    end, tipTitle, tipDesc)
    btn:SetPoint("RIGHT", row, "RIGHT", 0, 0)

    row.label = lbl
    row.btn = btn
    row.Sync = function()
        local on = getVal() == true
        btn.label:SetText(on and "ON" or "OFF")
        btn:SetActive(on)
    end
    return row
end

local function OpenColorPicker(colorKey)
    if not G.DEFAULT_COLORS or not G.DEFAULT_COLORS[colorKey] then return end
    if not ColorPickerFrame then
        local loader = (C_AddOns and C_AddOns.LoadAddOn) or LoadAddOn
        if type(loader) == "function" then pcall(loader, "Blizzard_ColorPickerFrame") end
    end
    local picker = ColorPickerFrame
    if not picker or type(picker.GetColorRGB) ~= "function" then
        G.Say("Color picker unavailable. You can still type a 6-digit hex code.")
        return
    end
    local original = G.GetChartColor(colorKey)
    local r0, g0, b0 = G.HexToRGB(original)
    local function OnPick()
        local ok, r, g, b = pcall(picker.GetColorRGB, picker)
        if not ok or not G.Number(r) or not G.Number(g) or not G.Number(b) then return end
        local function Byte(v) return math.floor(G.Clamp(v, 0, 1) * 255 + 0.5) end
        G.SetChartColor(colorKey, string.format("#%02X%02X%02X", Byte(r), Byte(g), Byte(b)))
    end
    local function OnCancel()
        G.SetChartColor(colorKey, original)
    end
    local info = {
        r = r0, g = g0, b = b0,
        hasOpacity = false,
        swatchFunc = OnPick,
        cancelFunc = OnCancel,
        previousValues = { r = r0, g = g0, b = b0 },
    }
    if type(picker.SetupColorPickerAndShow) == "function" then
        local ok = pcall(picker.SetupColorPickerAndShow, picker, info)
        if not ok then G.Say("Color picker unavailable. You can still type a 6-digit hex code.") end
    elseif type(picker.SetColorRGB) == "function" then
        picker:Hide()
        picker.func, picker.swatchFunc, picker.opacityFunc, picker.cancelFunc = OnPick, OnPick, nil, OnCancel
        picker.hasOpacity = false
        picker.previousValues = { r0, g0, b0 }
        picker:SetColorRGB(r0, g0, b0)
        picker:Show()
    else
        G.Say("Color picker unavailable. You can still type a 6-digit hex code.")
    end
end

local function ColorRow(parent, label, y, colorKey, x, colW)
    local row = CreateFrame("Frame", nil, parent)
    row:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    row:SetSize(colW, 22)
    row.colorKey = colorKey

    local lbl = Font(row, 9.5, C.text, "LEFT")
    lbl:SetPoint("LEFT", row, "LEFT", 0, 0)
    lbl:SetText(label)

    local hexBox = CreateFrame("EditBox", nil, row)
    hexBox:SetSize(58, 16)
    hexBox:SetPoint("RIGHT", row, "RIGHT", 0, 0)
    hexBox:SetAutoFocus(false)
    hexBox:SetMaxLetters(7)
    hexBox:SetFont(FONT, 8.5, "")
    hexBox:SetTextColor(C.text[1], C.text[2], C.text[3], 1)
    hexBox:SetJustifyH("CENTER")
    if hexBox.SetTextInsets then hexBox:SetTextInsets(2, 2, 0, 0) end
    hexBox.bg = Fill(hexBox, "BACKGROUND", { 0.018, 0.021, 0.028, 1 })
    hexBox.bg:SetAllPoints()
    hexBox.border = Border(hexBox, C.hairline)

    local function CommitHex(self)
        local text = self:GetText() or ""
        if not G.SetChartColor(colorKey, text) then
            local cur = G.GetChartColor(colorKey)
            self:SetText(cur:gsub("^#", ""))
        end
    end
    hexBox:SetScript("OnEditFocusGained", function(self)
        self._focused = true
        self.border:SetColor(C.accent)
        if self.HighlightText then self:HighlightText() end
    end)
    hexBox:SetScript("OnEditFocusLost", function(self)
        self._focused = false
        self.border:SetColor(C.hairline)
        CommitHex(self)
    end)
    hexBox:SetScript("OnEnterPressed", function(self)
        CommitHex(self)
        if self.ClearFocus then self:ClearFocus() end
    end)
    hexBox:SetScript("OnEscapePressed", function(self)
        local cur = G.GetChartColor(colorKey)
        self:SetText(cur:gsub("^#", ""))
        if self.ClearFocus then self:ClearFocus() end
    end)

    local swatch = CreateFrame("Button", nil, row)
    swatch:SetSize(26, 16)
    swatch:SetPoint("RIGHT", hexBox, "LEFT", -4, 0)
    swatch.bg = Fill(swatch, "BACKGROUND", { 0.018, 0.021, 0.028, 1 })
    swatch.bg:SetAllPoints()
    swatch.border = Border(swatch, C.border)
    local chip = swatch:CreateTexture(nil, "ARTWORK")
    chip:SetPoint("TOPLEFT", swatch, "TOPLEFT", 2, -2)
    chip:SetPoint("BOTTOMRIGHT", swatch, "BOTTOMRIGHT", -2, 2)
    swatch.chip = chip

    swatch:SetScript("OnEnter", function(self)
        self.border:SetColor(C.accentBright)
        if GameTooltip then
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(label, 1, 1, 1)
            GameTooltip:AddLine("Click to open color picker, or type a 6-digit hex code.", 0.72, 0.76, 0.82, true)
            GameTooltip:Show()
        end
    end)
    swatch:SetScript("OnLeave", function(self)
        self.border:SetColor(C.border)
        if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    swatch:SetScript("OnClick", function() OpenColorPicker(colorKey) end)

    row.swatch = swatch
    row.chip = chip
    row.hexBox = hexBox
    row.Sync = function()
        local hex = G.GetChartColor(colorKey)
        local r, g, b = G.HexToRGB(hex)
        chip:SetColorTexture(r, g, b, 1)
        if not hexBox._focused then
            hexBox:SetText(hex:gsub("^#", ""))
        end
    end
    return row
end

function G.OpenSettings(initialTab)
    if G.settingsWin then
        if initialTab and G.settingsWin.SetSettingsTab then
            G.settingsWin.SetSettingsTab(initialTab)
        end
        G.settingsWin:Show()
        if G.RefreshAll then G.RefreshAll() end
        return G.settingsWin
    end
    local f = CreateFrame("Frame", "GreedIsGoodSettings", UIParent)
    G.settingsWin = f
    f:SetSize(780, 540)
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    f:SetFrameStrata("DIALOG")
    if ArchmageX and ArchmageX.MakeToplevel then ArchmageX.MakeToplevel(f) elseif f.SetToplevel then f:SetToplevel(true) end
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(self) self:StartMoving() end)
    f:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    if type(UISpecialFrames) == "table" then
        UISpecialFrames[#UISpecialFrames + 1] = "GreedIsGoodSettings"
    end

    f.bg = Fill(f, "BACKGROUND", C.hull); f.bg:SetAllPoints()
    f.border = Border(f, C.border)
    CornerTicks(f, 8)
    local crown = Fill(f, "OVERLAY", C.accent, 1)
    crown:SetPoint("TOPLEFT", 1, -1); crown:SetPoint("TOPRIGHT", -1, -1); crown:SetHeight(2)
    OnTheme(function() crown:SetColorTexture(C.accent[1], C.accent[2], C.accent[3], 1) end)

    local title = Font(f, 12, C.text, "LEFT")
    title:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -12)
    title:SetText("GREED IS GOOD  |  SETTINGS")

    local close = MicroBtn(f, "X", 20, 20, function() f:Hide() end)
    close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -10, -10)

    local sessionPane = CreateFrame("Frame", nil, f)
    sessionPane:SetAllPoints()
    f.sessionTabPane = sessionPane

    local nwPane = CreateFrame("Frame", nil, f)
    nwPane:SetAllPoints()
    nwPane:Hide()
    f.nwTabPane = nwPane

    f.settingsTab = "session"
    f.settingsTabSession = MicroBtn(f, "Session & Colors", 112, 18, function()
        f.SetSettingsTab("session")
    end, "Session & Colors", "Popout display, accounting, forecasting, and shared chart colors.")
    f.settingsTabSession:SetPoint("LEFT", title, "RIGHT", 16, 0)

    f.settingsTabNW = MicroBtn(f, "Net Worth", 78, 18, function()
        f.SetSettingsTab("networth")
    end, "Net Worth Display", "Independent chart & overlay visibility settings for the Net Worth tab.")
    f.settingsTabNW:SetPoint("LEFT", f.settingsTabSession, "RIGHT", 6, 0)

    local controls = {}
    local COL_W = 364
    local LEFT_X = 14
    local RIGHT_X = 402
    local yL, yR = -40, -40

    local function SecL(text)
        local fs = Font(sessionPane, 8.5, C.muted, "LEFT")
        fs:SetPoint("TOPLEFT", sessionPane, "TOPLEFT", LEFT_X, yL)
        fs:SetText(text)
        yL = yL - 16
    end
    local function AddL(ctrl)
        controls[#controls + 1] = ctrl
        yL = yL - 24
    end
    local function SecR(text)
        local fs = Font(sessionPane, 8.5, C.muted, "LEFT")
        fs:SetPoint("TOPLEFT", sessionPane, "TOPLEFT", RIGHT_X, yR)
        fs:SetText(text)
        yR = yR - 16
        return fs
    end
    local function AddR(ctrl)
        controls[#controls + 1] = ctrl
        yR = yR - 24
    end

    -- Left Column: Display, Hero Overlay, Popout Scale & Position
    SecL("CHART & TRADINGVIEW DISPLAY")
    AddL(ToggleRow(sessionPane, "Candlestick Mode (OFF = Line)", yL,
        function() return G.db.chartMode == "candles" end,
        function(v) G.SetOption("chartMode", v and "candles" or "line") end, LEFT_X, COL_W))
    AddL(ToggleRow(sessionPane, "Fancy Candles", yL,
        function() return G.db.fancyCandles ~= false end,
        function(v) G.SetOption("fancyCandles", v) end, LEFT_X, COL_W))
    local tfRow = CreateFrame("Frame", nil, sessionPane)
    tfRow:SetPoint("TOPLEFT", sessionPane, "TOPLEFT", LEFT_X, yL)
    tfRow:SetSize(COL_W, 22)
    local tfLbl = Font(tfRow, 9.5, C.text, "LEFT")
    tfLbl:SetPoint("LEFT", tfRow, "LEFT", 0, 0)
    tfLbl:SetText("Cycle Timeframes")
    f.timeframeRow = tfRow
    f.timeframeBtns = {}
    local tfList = G.TIMEFRAMES or { 60, 300, 900, 1800, 3600 }
    local pillW, pillGap = 34, 3
    for idx = #tfList, 1, -1 do
        local tf = tfList[idx]
        local lbl = (G.TIMEFRAME_LABELS and G.TIMEFRAME_LABELS[tf]) or tostring(tf)
        local btn = MicroBtn(tfRow, lbl, pillW, 16, function()
            G.SetTimeframeEnabled(tf, not G.IsTimeframeEnabled(tf))
        end, "Cycle Timeframe: " .. lbl, function()
            local enabled = G.IsTimeframeEnabled(tf)
            local list = G.GetEnabledTimeframes()
            if enabled and #list <= 1 then
                return "Last active timeframe — at least 1 timescale must remain enabled."
            end
            return enabled and ("Click to skip " .. lbl .. " when cycling timeframes.")
                or ("Click to include " .. lbl .. " when cycling timeframes.")
        end)
        local offsetFromRight = (#tfList - idx) * (pillW + pillGap)
        btn:SetPoint("RIGHT", tfRow, "RIGHT", -offsetFromRight, 0)
        f.timeframeBtns[tf] = btn
    end
    tfRow.Sync = function()
        for _, tf in ipairs(tfList) do
            local btn = f.timeframeBtns[tf]
            if btn then
                local on = G.IsTimeframeEnabled(tf)
                btn:SetActive(on)
                if btn.SetAlpha then btn:SetAlpha(on and 1.0 or 0.55) end
            end
        end
    end
    AddL(tfRow)
    AddL(ToggleRow(sessionPane, "Hero Shows GPH (OFF = Cumulative Net)", yL,
        function() return G.db.metric == "gph" end,
        function(v) G.SetOption("metric", v and "gph" or "net") end, LEFT_X, COL_W))
    AddL(ToggleRow(sessionPane, "Forecast Projection & Confidence Cone", yL,
        function() return G.db.showForecast end,
        function(v) G.SetOption("showForecast", v); G.SetOption("showCone", v) end, LEFT_X, COL_W))
    AddL(ToggleRow(sessionPane, "Scale to Candles (Forecast Overflow)", yL,
        function() return G.db.forecastOverflow ~= false end,
        function(v) G.SetOption("forecastOverflow", v) end, LEFT_X, COL_W))
    local centerRow = ToggleRow(sessionPane, "Center Net Value", yL,
        function() return G.db.centerNetValue ~= false end,
        function(v) G.SetOption("centerNetValue", v) end, LEFT_X + 16, COL_W - 16,
        "Center Net Value",
        "Locks the live net line to the vertical center so upside and downside forecast cones get equal room. The Y-axis and 0g line scroll up/down and far-away candles clip cleanly at the chart border (requires Scale to Candles).")
    local lVert = Fill(centerRow, "BORDER", C.muted, 1)
    lVert:SetSize(1, 13)
    lVert:SetPoint("TOPLEFT", centerRow, "TOPLEFT", -10, 2)
    local lHoriz = Fill(centerRow, "BORDER", C.muted, 1)
    lHoriz:SetSize(7, 1)
    lHoriz:SetPoint("LEFT", lVert, "BOTTOMLEFT", 0, 0)
    local baseCenterSync = centerRow.Sync
    centerRow.Sync = function()
        baseCenterSync()
        local parentOn = (G.db.forecastOverflow ~= false)
        if centerRow.SetAlpha then centerRow:SetAlpha(parentOn and 1.0 or 0.42) end
    end
    f.centerNetRow = centerRow
    AddL(centerRow)
    AddL(ToggleRow(sessionPane, "Rolling Popout Window", yL,
        function() return G.db.popoutRollingHour ~= false end,
        function(v) G.SetOption("popoutRollingHour", v) end, LEFT_X, COL_W))
    AddL(SliderRow(sessionPane, "Rolling Window (min)", yL, 5, 360, 5,
        function() return G.db.popoutWindowMinutes or 60 end,
        function(v) return v .. "m" end,
        function(v) G.SetOption("popoutWindowMinutes", v) end, LEFT_X, COL_W))
    AddL(SliderRow(sessionPane, "Popout Forecast (min)", yL, 5, 180, 5,
        function() return G.db.popoutForecastMinutes or 15 end,
        function(v) return v .. "m" end,
        function(v) G.SetOption("popoutForecastMinutes", v) end, LEFT_X, COL_W))
    AddL(ToggleRow(sessionPane, "EMA Trend Line & Volume Bars", yL,
        function() return G.db.showEMA end,
        function(v) G.SetOption("showEMA", v); G.SetOption("showVolume", v) end, LEFT_X, COL_W))
    local markerRow = CreateFrame("Frame", nil, sessionPane)
    markerRow:SetPoint("TOPLEFT", sessionPane, "TOPLEFT", LEFT_X, yL)
    markerRow:SetSize(COL_W, 22)
    local mLbl = Font(markerRow, 9.5, C.text, "LEFT")
    mLbl:SetPoint("LEFT", markerRow, "LEFT", 0, 0)
    mLbl:SetText("Axis Marker Style")
    local mBtn = MicroBtn(markerRow, "ARROW", 48, 16, function()
        G.SetOption("markerStyle", (G.db.markerStyle == "block") and "arrow" or "block")
    end, "Axis Marker Style", "Switch inner vertical axis live & forecast markers between right-pointing Chevrons (ARROW) and solid Cubes (BLOCK).")
    mBtn:SetPoint("RIGHT", markerRow, "RIGHT", 0, 0)
    markerRow.label = mLbl
    markerRow.btn = mBtn
    markerRow.Sync = function()
        local isBlock = (G.db.markerStyle == "block")
        mBtn.label:SetText(isBlock and "BLOCK" or "ARROW")
        mBtn:SetActive(not isBlock)
    end
    f.markerStyleRow = markerRow
    AddL(markerRow)

    yL = yL - 6
    SecL("HERO VALUE OVERLAY (TOP-LEFT)")
    AddL(SliderRow(sessionPane, "Hero Text Size", yL, 16, 64, 2,
        function() return G.db.heroFontSize end,
        function(v) return v .. "px" end,
        function(v) G.SetOption("heroFontSize", v) end, LEFT_X, COL_W))
    AddL(SliderRow(sessionPane, "Hero Padding X", yL, 0, 60, 2,
        function() return G.db.heroPadX end,
        function(v) return v .. "px" end,
        function(v) G.SetOption("heroPadX", v) end, LEFT_X, COL_W))
    AddL(SliderRow(sessionPane, "Hero Padding Y", yL, 0, 60, 2,
        function() return G.db.heroPadY end,
        function(v) return v .. "px" end,
        function(v) G.SetOption("heroPadY", v) end, LEFT_X, COL_W))
    AddL(ToggleRow(sessionPane, "Show Decimals (e.g. 20.4g vs 20g)", yL,
        function() return G.db.heroDecimals end,
        function(v) G.SetOption("heroDecimals", v) end, LEFT_X, COL_W))
    f.heroShadowRow = ToggleRow(sessionPane, "Hero Text Shadow", yL,
        function() return G.db.heroShadow ~= false end,
        function(v) G.SetOption("heroShadow", v) end, LEFT_X, COL_W,
        "Hero Text Shadow",
        "Display a subtle feathered dark shadow behind the top-left hero telemetry text so candlesticks and lines never obscure readability.")
    AddL(f.heroShadowRow)
    local shadowStrRow = SliderRow(sessionPane, "Shadow Strength", yL, 10, 100, 5,
        function() return G.db.heroShadowStrength or 55 end,
        function(v) return v .. "%" end,
        function(v) G.SetOption("heroShadowStrength", v) end, LEFT_X + 16, COL_W - 16)
    local sVert = Fill(shadowStrRow, "BORDER", C.muted, 1)
    sVert:SetSize(1, 13)
    sVert:SetPoint("TOPLEFT", shadowStrRow, "TOPLEFT", -10, 2)
    local sHoriz = Fill(shadowStrRow, "BORDER", C.muted, 1)
    sHoriz:SetSize(7, 1)
    sHoriz:SetPoint("LEFT", sVert, "BOTTOMLEFT", 0, 0)
    local baseShadowSync = shadowStrRow.Sync
    shadowStrRow.Sync = function()
        baseShadowSync()
        local parentOn = (G.db.heroShadow ~= false)
        if shadowStrRow.SetAlpha then shadowStrRow:SetAlpha(parentOn and 1.0 or 0.42) end
    end
    f.heroShadowStrengthRow = shadowStrRow
    AddL(shadowStrRow)

    yL = yL - 6
    SecL("POPOUT SCALE & POSITION (SHIFT + DRAG = 5% STRETCH)")
    AddL(ToggleRow(sessionPane, "Lock Popout Position", yL,
        function() return G.db.locked end,
        function(v) G.SetOption("locked", v) end, LEFT_X, COL_W))
    AddL(SliderRow(sessionPane, "Uniform Scale", yL, 0.50, 2.50, 0.05,
        function() return G.db.popoutScale end,
        function(v) return math.floor(v * 100 + 0.5) .. "%" end,
        function(v) G.SetOption("popoutScale", v) end, LEFT_X, COL_W))
    AddL(SliderRow(sessionPane, "Width Stretch (5% ticks)", yL, 60, 300, 5,
        function() return G.db.popoutWidthPct end,
        function(v) return v .. "%" end,
        function(v) G.SetOption("popoutWidthPct", v) end, LEFT_X, COL_W))
    AddL(SliderRow(sessionPane, "Height Stretch (5% ticks)", yL, 60, 300, 5,
        function() return G.db.popoutHeightPct end,
        function(v) return v .. "%" end,
        function(v) G.SetOption("popoutHeightPct", v) end, LEFT_X, COL_W))

    -- Right Column: Accounting & Forecasting + Chart Colors
    SecR("ACCOUNTING & FORECASTING")
    AddR(ToggleRow(sessionPane, "Include Loot Bag Value (OFF = Liquid Only)", yR,
        function() return G.db.valuationMode == "combined" end,
        function(v) G.SetOption("valuationMode", v and "combined" or "liquid") end, RIGHT_X, COL_W))
    AddR(ToggleRow(sessionPane, "Use Auctionator Prices (-5% AH Cut)", yR,
        function() return G.db.useAuctionator end,
        function(v) G.SetOption("useAuctionator", v) end, RIGHT_X, COL_W))
    AddR(ToggleRow(sessionPane, "Auto-Pause on AFK (Auto-Resume)", yR,
        function() return G.db.pauseOnAFK end,
        function(v) G.SetOption("pauseOnAFK", v) end, RIGHT_X, COL_W))
    AddR(ToggleRow(sessionPane, "Prompt Reset on Login", yR,
        function() return G.db.resetOnLogin end,
        function(v) G.SetOption("resetOnLogin", v) end, RIGHT_X, COL_W))
    AddR(ToggleRow(sessionPane, "Prompt Reset on Instance Entry", yR,
        function() return G.db.promptInstanceReset end,
        function(v) G.SetOption("promptInstanceReset", v) end, RIGHT_X, COL_W))
    AddR(ToggleRow(sessionPane, "Ignore Bank Transfers", yR,
        function() return G.db.ignoreBankTransfers end,
        function(v) G.SetOption("ignoreBankTransfers", v) end, RIGHT_X, COL_W))
    AddR(ToggleRow(sessionPane, "Ignore Mail / AH / Trade Transfers", yR,
        function() return G.db.ignoreMailTradeTransfers end,
        function(v) G.SetOption("ignoreMailTradeTransfers", v) end, RIGHT_X, COL_W))
    AddR(ToggleRow(sessionPane, "Dampen Jackpot Outliers in Forecast", yR,
        function() return G.db.dampenOutliers end,
        function(v) G.SetOption("dampenOutliers", v) end, RIGHT_X, COL_W))

    yR = yR - 6
    local colorSecY = yR
    SecR("CHART COLORS")
    local resetColorsBtn = MicroBtn(sessionPane, "Reset Defaults", 86, 15, function()
        G.ResetChartColors()
    end, "Reset Chart Colors", "Restore all candle and line colors to their factory defaults.")
    resetColorsBtn:SetPoint("TOPRIGHT", sessionPane, "TOPLEFT", RIGHT_X + COL_W, colorSecY + 2)
    f.resetColorsBtn = resetColorsBtn

    f.matchCandleColorRow = ToggleRow(sessionPane, "Match Current Candle Color", yR,
        function() return G.db.matchCandleColor ~= false end,
        function(v) G.SetOption("matchCandleColor", v) end, RIGHT_X, COL_W,
        "Match Current Candle Color",
        "In Candlestick Mode, colors the live dot, horizontal guide line, and right-axis arrow/block to match the active candle (Gain, Loss, or Flat). Turn OFF to color by overall session net (+/-) instead.")
    AddR(f.matchCandleColorRow)

    f.colorRows = {}
    for _, opt in ipairs(G.COLOR_OPTIONS or {}) do
        local crow = ColorRow(sessionPane, opt.label, yR, opt.key, RIGHT_X, COL_W)
        f.colorRows[opt.key] = crow
        AddR(crow)
    end

    yR = yR - 6
    SecR("LEDGER PLAYBACK")
    f.playbackPopupsRow = ToggleRow(sessionPane, "Playback Event Popups", yR,
        function() return G.db.playbackPopups ~= false end,
        function(v)
            G.SetOption("playbackPopups", v)
            if not v and G.fullWin then
                if G.fullWin.chart then G.fullWin.chart:ClearPlaybackPopups() end
                if G.fullWin.nwChart then G.fullWin.nwChart:ClearPlaybackPopups() end
            end
        end, RIGHT_X, COL_W,
        "Playback Event Popups",
        "Show floating event icons and gold-colored decimal values rising from the playback cursor during Full Ledger and Net Worth playback.")
    AddR(f.playbackPopupsRow)
    f.playbackSoundsRow = ToggleRow(sessionPane, "Playback Sound Effects", yR,
        function() return G.db.playbackSounds ~= false end,
        function(v) G.SetOption("playbackSounds", v) end, RIGHT_X, COL_W,
        "Playback Sound Effects",
        "Play built-in WoW repair, vendor, coin, and loot sound effects as events pass the playback cursor.")
    AddR(f.playbackSoundsRow)
    f.playbackSkipDeadRow = ToggleRow(sessionPane, "Skip Dead Space During Playback", yR,
        function() return G.db.playbackSkipDead == true end,
        function(v) G.SetOption("playbackSkipDead", v) end, RIGHT_X, COL_W,
        "Skip Dead Space",
        "Jump cleanly past idle/flat stretches between events during playback so event ticks fire with no dead delay.")
    AddR(f.playbackSkipDeadRow)

    -- Net Worth Settings Tab (independent visibility settings)
    local nwYL, nwYR = -40, -40
    local function NwSecL(text)
        local fs = Font(nwPane, 8.5, C.muted, "LEFT")
        fs:SetPoint("TOPLEFT", nwPane, "TOPLEFT", LEFT_X, nwYL)
        fs:SetText(text)
        nwYL = nwYL - 18
    end
    local function NwAddL(ctrl)
        controls[#controls + 1] = ctrl
        nwYL = nwYL - 26
    end
    local function NwSecR(text)
        local fs = Font(nwPane, 8.5, C.muted, "LEFT")
        fs:SetPoint("TOPLEFT", nwPane, "TOPLEFT", RIGHT_X, nwYR)
        fs:SetText(text)
        nwYR = nwYR - 18
    end
    local function NwAddR(ctrl)
        controls[#controls + 1] = ctrl
        nwYR = nwYR - 26
    end

    f.nwControls = {}
    NwSecL("NET WORTH CHART DISPLAY")
    f.nwControls.nwChartMode = ToggleRow(nwPane, "Candlestick Mode (OFF = Line)", nwYL,
        function() return G.db.nwChartMode == "candles" end,
        function(v) G.SetOption("nwChartMode", v and "candles" or "line") end, LEFT_X, COL_W)
    NwAddL(f.nwControls.nwChartMode)
    f.nwControls.nwFancyCandles = ToggleRow(nwPane, "Fancy Candles", nwYL,
        function() return G.db.nwFancyCandles ~= false end,
        function(v) G.SetOption("nwFancyCandles", v) end, LEFT_X, COL_W)
    NwAddL(f.nwControls.nwFancyCandles)
    f.nwControls.nwShowEMA = ToggleRow(nwPane, "EMA Trend Line", nwYL,
        function() return G.db.nwShowEMA ~= false end,
        function(v) G.SetOption("nwShowEMA", v) end, LEFT_X, COL_W)
    NwAddL(f.nwControls.nwShowEMA)
    f.nwControls.nwShowVolume = ToggleRow(nwPane, "Volume / Gold Flow Bars", nwYL,
        function() return G.db.nwShowVolume ~= false end,
        function(v) G.SetOption("nwShowVolume", v) end, LEFT_X, COL_W)
    NwAddL(f.nwControls.nwShowVolume)
    f.nwControls.nwShowGrid = ToggleRow(nwPane, "Gridlines & Graduated Scale", nwYL,
        function() return G.db.nwShowGrid ~= false end,
        function(v) G.SetOption("nwShowGrid", v) end, LEFT_X, COL_W)
    NwAddL(f.nwControls.nwShowGrid)
    f.nwControls.nwShowCrosshair = ToggleRow(nwPane, "Hover Crosshair & OHLC Readout", nwYL,
        function() return G.db.nwShowCrosshair ~= false end,
        function(v) G.SetOption("nwShowCrosshair", v) end, LEFT_X, COL_W)
    NwAddL(f.nwControls.nwShowCrosshair)

    NwSecR("NET WORTH OVERLAYS & DETAILS")
    f.nwControls.nwShowATH = ToggleRow(nwPane, "All-Time High (ATH) Reference Line", nwYR,
        function() return G.db.nwShowATH ~= false end,
        function(v) G.SetOption("nwShowATH", v) end, RIGHT_X, COL_W)
    NwAddR(f.nwControls.nwShowATH)
    f.nwControls.nwShowStartLine = ToggleRow(nwPane, "Period Start Baseline", nwYR,
        function() return G.db.nwShowStartLine ~= false end,
        function(v) G.SetOption("nwShowStartLine", v) end, RIGHT_X, COL_W)
    NwAddR(f.nwControls.nwShowStartLine)
    f.nwControls.nwShowLevelMarkers = ToggleRow(nwPane, "Level-Up Milestone Markers", nwYR,
        function() return G.db.nwShowLevelMarkers ~= false end,
        function(v) G.SetOption("nwShowLevelMarkers", v) end, RIGHT_X, COL_W)
    NwAddR(f.nwControls.nwShowLevelMarkers)
    f.nwControls.nwShowPercentChange = ToggleRow(nwPane, "Show % Change in Header", nwYR,
        function() return G.db.nwShowPercentChange ~= false end,
        function(v) G.SetOption("nwShowPercentChange", v) end, RIGHT_X, COL_W)
    NwAddR(f.nwControls.nwShowPercentChange)
    f.nwControls.nwShowBagValue = ToggleRow(nwPane, "Show Bag Value Estimate in Subline", nwYR,
        function() return G.db.nwShowBagValue ~= false end,
        function(v) G.SetOption("nwShowBagValue", v) end, RIGHT_X, COL_W)
    NwAddR(f.nwControls.nwShowBagValue)
    f.nwControls.nwIncludeZero = ToggleRow(nwPane, "Anchor Y-Axis at 0g (OFF = Auto-Zoom)", nwYR,
        function() return G.db.nwIncludeZero == true end,
        function(v) G.SetOption("nwIncludeZero", v) end, RIGHT_X, COL_W)
    NwAddR(f.nwControls.nwIncludeZero)

    local nwNoteBox = CreateFrame("Frame", nil, nwPane)
    nwNoteBox:SetPoint("TOPLEFT", nwPane, "TOPLEFT", LEFT_X, math.min(nwYL, nwYR) - 14)
    nwNoteBox:SetPoint("TOPRIGHT", nwPane, "TOPRIGHT", -LEFT_X, math.min(nwYL, nwYR) - 14)
    nwNoteBox:SetHeight(64)
    nwNoteBox.bg = Fill(nwNoteBox, "BACKGROUND", C.card); nwNoteBox.bg:SetAllPoints()
    nwNoteBox.border = Border(nwNoteBox, C.hairline)
    local nwNote1 = Font(nwNoteBox, 9.5, C.text, "LEFT")
    nwNote1:SetPoint("TOPLEFT", nwNoteBox, "TOPLEFT", 12, -10)
    nwNote1:SetText("PERMANENT CHARACTER NET WORTH LEDGER")
    local nwNote2 = Font(nwNoteBox, 9, C.muted, "LEFT")
    nwNote2:SetPoint("TOPLEFT", nwNote1, "BOTTOMLEFT", 0, -6)
    nwNote2:SetText("Net Worth tracks your real liquid gold continuously across sessions, logins, bank/mail, and level-ups.")
    local nwNote3 = Font(nwNoteBox, 9, C.muted, "LEFT")
    nwNote3:SetPoint("TOPLEFT", nwNote2, "BOTTOMLEFT", 0, -4)
    nwNote3:SetText("It cannot be reset by New Session or login resets. Candle & line colors are shared with Session & Colors.")

    local lowestY = math.min(yL, yR)
    f._lastRowBottomY = lowestY
    f._footerHeight = 46
    local totalH = math.abs(lowestY) + 56
    f:SetSize(780, totalH)

    local colDiv = Fill(sessionPane, "BORDER", C.hairline)
    colDiv:SetPoint("TOPLEFT", sessionPane, "TOPLEFT", 390, -38)
    colDiv:SetPoint("BOTTOMLEFT", sessionPane, "BOTTOMLEFT", 390, 48)
    colDiv:SetWidth(1)

    local nwColDiv = Fill(nwPane, "BORDER", C.hairline)
    nwColDiv:SetPoint("TOPLEFT", nwPane, "TOPLEFT", 390, -38)
    nwColDiv:SetPoint("BOTTOMLEFT", nwPane, "BOTTOMLEFT", 390, 224)
    nwColDiv:SetWidth(1)

    local footerSep = Fill(f, "BORDER", C.hairline)
    footerSep:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 14, 42)
    footerSep:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -14, 42)
    footerSep:SetHeight(1)

    -- Evenly spaced bottom action strip across 780px (4 x 178px + 3 x 13px + 28px margins = 779px)
    local demoBtn = MicroBtn(f, "Demo Preview", 178, 22, function()
        G.SetDemoMode(not G.demoMode)
        if G.ShowPopout then G.ShowPopout() end
    end)
    demoBtn:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 14, 12)
    f.demoBtn = demoBtn

    local resetSize = MicroBtn(f, "Reset Size", 178, 22, function()
        G.Command("resetsize")
    end)
    resetSize:SetPoint("LEFT", demoBtn, "RIGHT", 13, 0)

    local resetSess = MicroBtn(f, "New Session", 178, 22, function()
        G.ResetSession(true)
    end)
    resetSess:SetPoint("LEFT", resetSize, "RIGHT", 13, 0)

    local fullBtn = MicroBtn(f, "Full Ledger", 178, 22, function()
        if G.OpenFull then G.OpenFull(f.settingsTab == "networth" and "networth" or "session") end
    end)
    fullBtn:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -14, 12)

    f.SetSettingsTab = function(tab)
        f.settingsTab = (tab == "networth") and "networth" or "session"
        sessionPane:SetShown(f.settingsTab == "session")
        nwPane:SetShown(f.settingsTab == "networth")
        f.settingsTabSession:SetActive(f.settingsTab == "session")
        f.settingsTabNW:SetActive(f.settingsTab == "networth")
    end

    f.Sync = function()
        for _, c in ipairs(controls) do c.Sync() end
        demoBtn:SetActive(G.demoMode == true)
        f.settingsTabSession:SetActive(f.settingsTab == "session")
        f.settingsTabNW:SetActive(f.settingsTab == "networth")
    end
    f.SetSettingsTab(initialTab or "session")
    f.Sync()
    return f
end

local function PositionFull(frame)
    local db = G.db or G.EnsureDB()
    frame:ClearAllPoints()
    local pos = db.fullPos
    if G.Table(pos) and G.Text(pos.point) and G.Number(pos.x) and G.Number(pos.y) then
        frame:SetPoint(pos.point, UIParent, pos.relativePoint or pos.point, pos.x, pos.y)
    else
        frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    end
end

local function SaveFullPos(frame)
    local point, rel, relPoint, x, y = frame:GetPoint(1)
    if (rel == UIParent or rel == nil) and G.Text(point) and G.Number(x) and G.Number(y) then
        G.db.fullPos = { point = point, relativePoint = relPoint or point, x = x, y = y }
    end
end

function G.ApplyFullGeometry()
    local frame = G.fullWin
    if not frame then return end
    local db = G.db or G.EnsureDB()
    local wPct = G.Snap(db.fullWidthPct or 100, 5, 70, 200)
    local hPct = G.Snap(db.fullHeightPct or 100, 5, 70, 200)
    local w = math.floor(G.FULL_BASE_W * wPct / 100 + 0.5)
    local h = math.floor(G.FULL_BASE_H * hPct / 100 + 0.5)
    frame:SetSize(w, h)
    frame:SetScale(1.0)
    PositionFull(frame)

    local innerW = math.max(300, w - 28)
    local leftW = math.floor((innerW - 12) * 0.5957 + 0.5)
    local rightW = math.max(120, innerW - 12 - leftW)
    local sessChartH = math.max(110, h - 258)
    local nwChartH = math.max(100, h - 286)

    if frame.chart then frame.chart:SetSize(innerW, sessChartH) end
    if frame.nwChart then frame.nwChart:SetSize(innerW, nwChartH) end
    if frame.leftBox then frame.leftBox:SetSize(leftW, 166) end
    if frame.rightBox then frame.rightBox:SetSize(rightW, 166) end
    if frame.nwLeft then frame.nwLeft:SetSize(leftW, 168) end
    if frame.nwRight then frame.nwRight:SetSize(rightW, 168) end

    if frame.nwTiles and frame.nwTileOrder and frame.nwOverviewPane then
        local paneW = math.max(240, leftW - 16)
        local tileW = math.max(74, math.floor((paneW - 16) / 3))
        local tileH = 58
        for idx, td in ipairs(frame.nwTileOrder) do
            local tile = frame.nwTiles[td.key]
            if tile then
                local col = (idx - 1) % 3
                local row = math.floor((idx - 1) / 3)
                tile:ClearAllPoints()
                tile:SetSize(tileW, tileH)
                tile:SetPoint("TOPLEFT", frame.nwOverviewPane, "TOPLEFT", col * (tileW + 8), -row * (tileH + 8))
                if tile.val then tile.val:SetWidth(math.max(40, tileW - 16)) end
                if tile.sub then tile.sub:SetWidth(math.max(40, tileW - 16)) end
            end
        end
    end

    if frame.mainTab == "networth" and frame.nwChart then
        frame.nwChart:Refresh()
    elseif frame.chart then
        frame.chart:Refresh()
    end
end

-- Dual-mode corner resize grip for Full Ledger main window (ALWAYS crisp 1.0 scale — grows the graph):
--   Drag WITHOUT Shift -> Uniform aspect-locked resize in 5% ticks (16:9)
--   Drag WITH Shift    -> Non-uniform Width% & Height% stretch in 5% ticks
local function AttachFullResizeGrip(frame)
    local grip = CreateFrame("Button", nil, frame)
    grip:SetSize(14, 14)
    grip:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -1, 1)
    if grip.SetFrameLevel and frame.GetFrameLevel then
        grip:SetFrameLevel((frame:GetFrameLevel() or 1) + 12)
    end
    for i = 1, 3 do
        local d = Fill(grip, "OVERLAY", C.muted, 3)
        d:SetSize(i * 3, 1)
        d:SetPoint("BOTTOMRIGHT", grip, "BOTTOMRIGHT", -2, 2 + (3 - i) * 3)
    end

    local badge = CreateFrame("Frame", nil, frame)
    badge:SetSize(152, 18)
    badge:SetPoint("CENTER", frame, "CENTER", 0, 0)
    if badge.SetFrameLevel and frame.GetFrameLevel then
        badge:SetFrameLevel((frame:GetFrameLevel() or 1) + 14)
    end
    badge.bg = Fill(badge, "BACKGROUND", { 0.04, 0.05, 0.07, 0.94 })
    badge.bg:SetAllPoints()
    badge.border = Border(badge, C.accent)
    badge.text = Font(badge, 9.5, C.text, "CENTER")
    badge.text:SetAllPoints()
    badge:Hide()
    frame.resizeBadge = badge

    local function UpdateResize()
        local drag = frame._resize
        if not drag then return end
        local cx, cy = CursorUI()
        if not cx then return end
        local db = G.db or G.EnsureDB()
        local newW, newH, label
        if drag.mode == "stretch" then
            local dx = cx - drag.cx
            local dy = drag.cy - cy
            newW = G.Snap(((drag.w + dx) / G.FULL_BASE_W) * 100, 5, 70, 200)
            newH = G.Snap(((drag.h + dy) / G.FULL_BASE_H) * 100, 5, 70, 200)
            label = string.format("%d%% x %d%%  [5%%]", newW, newH)
        else
            local w, h = drag.w, drag.h
            local change = ((cx - drag.cx) * w + (drag.cy - cy) * h) / (w * w + h * h)
            if drag.wPct == drag.hPct then
                local p = G.Snap(drag.wPct * (1 + change), 5, 70, 200)
                newW, newH = p, p
                label = string.format("%d%%  [16:9 | 5%%]", p)
            else
                newW = G.Snap(drag.wPct * (1 + change), 5, 70, 200)
                newH = G.Snap(drag.hPct * (1 + change), 5, 70, 200)
                label = string.format("%d%% x %d%%  [Uniform]", newW, newH)
            end
        end
        if newW ~= db.fullWidthPct or newH ~= db.fullHeightPct then
            db.fullWidthPct = newW
            db.fullHeightPct = newH
            db.fullPos = drag.pos
            G.ApplyFullGeometry()
        end
        badge.text:SetText(label)
        badge:Show()
    end

    grip:RegisterForDrag("LeftButton")
    grip:SetScript("OnEnter", function(self)
        if GameTooltip then
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText("Resize Window (Grows Graph)", 1, 1, 1)
            GameTooltip:AddLine("Drag: Uniform 16:9 resize (5% ticks)", 0.78, 0.82, 0.88)
            GameTooltip:AddLine("Shift + Drag: Non-uniform Width & Height (5% ticks)", 0.78, 0.82, 0.88)
            GameTooltip:Show()
        end
    end)
    grip:SetScript("OnLeave", function(self)
        if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    grip:SetScript("OnDragStart", function()
        local cx, cy = CursorUI()
        local left, top = G.Read(frame.GetLeft, frame), G.Read(frame.GetTop, frame)
        local rootH = G.Read(UIParent.GetHeight, UIParent) or 1080
        local rootL = G.Read(UIParent.GetLeft, UIParent) or 0
        local rootT = G.Read(UIParent.GetTop, UIParent) or rootH
        if not cx or not G.Number(left) or not G.Number(top) then return end
        local db = G.db or G.EnsureDB()
        local shiftHeld = G.Read(IsShiftKeyDown) == true
        frame._resize = {
            mode = shiftHeld and "stretch" or "uniform",
            cx = cx, cy = cy,
            w = G.Read(frame.GetWidth, frame) or G.FULL_BASE_W,
            h = G.Read(frame.GetHeight, frame) or G.FULL_BASE_H,
            wPct = db.fullWidthPct or 100,
            hPct = db.fullHeightPct or 100,
            pos = { point = "TOPLEFT", relativePoint = "TOPLEFT", x = left - rootL, y = top - rootT },
        }
        grip:SetScript("OnUpdate", UpdateResize)
    end)
    grip:SetScript("OnDragStop", function()
        UpdateResize()
        frame._resize = nil
        grip:SetScript("OnUpdate", nil)
        badge:Hide()
    end)
    frame.resizeGrip = grip
    frame.UpdateResize = UpdateResize
end

-- Full 16:9 Ledger, Loot Items & Permanent Net Worth Window
local function CreatePlaybackBar(parent, chart, mode)
    local bar = CreateFrame("Frame", nil, parent)
    bar:SetHeight(24)
    bar.bg = Fill(bar, "BACKGROUND", C.chrome); bar.bg:SetAllPoints()
    bar.border = Border(bar, C.hairline)

    bar.mode = mode
    bar.chart = chart
    bar.active = false
    bar.playing = false
    bar.t = 0
    bar.nextIdx = 1
    bar.timeline = nil
    bar._scrubbing = false

    local function BuildTimeline()
        if mode == "networth" then
            return G.GetNetWorthPlaybackTimeline(chart.lastNetWorth)
        end
        return G.GetSessionPlaybackTimeline(G.GetActiveSession())
    end

    local function FormatReadout(tl, curT, isActive)
        if not isActive or not tl then
            return (mode == "networth") and "Live" or "Live"
        end
        if mode == "networth" then
            local rawT = tl.RawTimeAt and tl.RawTimeAt(curT) or 0
            local dt = G.FormatHoverDate(rawT)
            return (dt ~= "") and dt or G.FormatDuration(curT)
        end
        return string.format("%s / %s", G.FormatDuration(curT), G.FormatDuration(tl.totalDur or 1))
    end

    local function PushChartOverlay()
        if not bar.active or not bar.timeline then
            chart:SetPlaybackState(nil)
            return nil
        end
        local tl = bar.timeline
        local isNW = (mode == "networth")
        local chartT, val, candleIdx, candleFrac
        if isNW and tl.SegmentAt then
            candleIdx, candleFrac, chartT, val = tl.SegmentAt(bar.t)
        else
            chartT = (isNW and tl.RawTimeAt) and tl.RawTimeAt(bar.t) or bar.t
            val = tl.ValueAt and tl.ValueAt(bar.t) or 0
        end
        local st = {
            active = true,
            t = bar.t,
            chartT = chartT,
            rawT = isNW and chartT or nil,
            isRawNW = isNW,
            value = val,
            candleIdx = candleIdx,
            candleFrac = candleFrac,
        }
        chart:SetPlaybackState(st)
        return st
    end

    local function PaintScrubber()
        local w = G.Read(bar.scrubber.GetWidth, bar.scrubber) or 200
        local frac = 0
        if bar.active and bar.timeline and (bar.timeline.totalDur or 0) > 0 then
            frac = G.Clamp(bar.t / bar.timeline.totalDur, 0, 1)
        else
            frac = 1
        end
        local fillW = math.max(1, math.floor(w * frac + 0.5))
        bar.scrubFill:SetWidth(fillW)
        bar.scrubFill:SetColorTexture(C.accent[1], C.accent[2], C.accent[3], bar.active and 0.92 or 0.35)
        bar.scrubKnob:ClearAllPoints()
        bar.scrubKnob:SetPoint("CENTER", bar.scrubber, "LEFT", G.Clamp(fillW, 3, math.max(3, w - 3)), 0)
        bar.scrubKnob:SetColorTexture(C.accentBright[1], C.accentBright[2], C.accentBright[3], bar.active and 1.0 or 0.50)
    end

    function bar:Sync()
        local db = G.db or G.EnsureDB()
        local sp = db.playbackSpeed or G.DEFAULT_PLAYBACK_SPEED
        self.speedText:SetText(tostring(sp) .. "x")
        self.playBtn.label:SetText(self.playing and "Pause" or "Play")
        self.playBtn:SetActive(self.playing)
        self.liveBtn:SetActive(not self.active)
        self.skipBtn:SetActive(db.playbackSkipDead == true)
        self.popupsBtn:SetActive(db.playbackPopups ~= false)
        self.sfxBtn:SetActive(db.playbackSounds ~= false)
        self.timeText:SetText(FormatReadout(self.timeline, self.t, self.active))
        PaintScrubber()
    end

    function bar:Step(dt)
        local step = G.Number(dt) and dt or 0
        local activePopups = chart.UpdatePlaybackPopups and chart:UpdatePlaybackPopups(step) or 0
        if self.playing and self.timeline then
            local tl = self.timeline
            local db = G.db or G.EnsureDB()
            local speed = db.playbackSpeed or G.DEFAULT_PLAYBACK_SPEED
            local rate = speed * (tl.speedScale or 1)
            local adv = step * rate
            local evs = tl.events or {}
            if db.playbackSkipDead == true and #evs > 0 then
                local targetRealGap = G.Clamp(18 / math.max(1, speed), 0.04, 0.75)
                local maxDeadSpan = targetRealGap * rate
                if self.nextIdx <= #evs then
                    local nextT = evs[self.nextIdx].t or 0
                    if (nextT - self.t) > maxDeadSpan then
                        self.t = nextT - maxDeadSpan
                    end
                else
                    local totalD = tl.totalDur or 1
                    if (totalD - self.t) > maxDeadSpan then
                        self.t = totalD - maxDeadSpan
                    end
                end
            end
            self.t = math.min(tl.totalDur or 1, self.t + adv)
            local st = PushChartOverlay()
            local cursorX = st and st.cursorX or nil
            while self.nextIdx <= #evs and (evs[self.nextIdx].t or 0) <= self.t do
                local ev = evs[self.nextIdx]
                self.nextIdx = self.nextIdx + 1
                if chart.SpawnPlaybackPopup and chart:SpawnPlaybackPopup(ev, cursorX) then
                    activePopups = activePopups + 1
                end
                if G.PlayPlaybackSound then
                    G.PlayPlaybackSound(ev.kind)
                end
            end
            if self.t >= (tl.totalDur or 1) then
                self.playing = false
            end
            self:Sync()
        end
        if (not self.playing) and (not self._scrubbing) and activePopups <= 0 then
            self:SetScript("OnUpdate", nil)
        end
    end

    local function OnFrameUpdate(_, dt)
        if bar._scrubbing then
            local cx = G.Read(GetCursorPosition)
            local scale = G.Read(bar.scrubber.GetEffectiveScale, bar.scrubber)
            local left = G.Read(bar.scrubber.GetLeft, bar.scrubber)
            local width = G.Read(bar.scrubber.GetWidth, bar.scrubber)
            if G.Number(cx) and G.Number(scale) and scale > 0 and G.Number(left) and G.Number(width) and width > 1 then
                local frac = G.Clamp(((cx / scale) - left) / width, 0, 1)
                bar:SeekFraction(frac)
            end
        end
        bar:Step(G.Number(dt) and math.min(dt, 0.1) or 0)
    end

    function bar:Play()
        local tl = BuildTimeline()
        self.timeline = tl
        if (not self.active) or (self.t >= (tl.totalDur or 1) - 0.01) then
            self.t = 0
            self.nextIdx = 1
            if chart.ClearPlaybackPopups then chart:ClearPlaybackPopups() end
            if G.ResetPlaybackSoundThrottle then G.ResetPlaybackSoundThrottle() end
        end
        self.active = true
        self.playing = true
        PushChartOverlay()
        self:SetScript("OnUpdate", OnFrameUpdate)
        self:Sync()
    end

    function bar:Pause()
        self.playing = false
        self:Sync()
    end

    function bar:Stop()
        local wasActive = self.active
        self.active = false
        self.playing = false
        self._scrubbing = false
        self.t = 0
        self.nextIdx = 1
        self.timeline = nil
        self:SetScript("OnUpdate", nil)
        if chart.ClearPlaybackPopups then chart:ClearPlaybackPopups() end
        if wasActive then
            chart:SetPlaybackState(nil)
        end
        self:Sync()
    end

    function bar:SeekFraction(frac)
        local tl = self.timeline or BuildTimeline()
        self.timeline = tl
        self.active = true
        self.t = G.Clamp(frac or 0, 0, 1) * (tl.totalDur or 1)
        local evs = tl.events or {}
        local idx = 1
        while idx <= #evs and (evs[idx].t or 0) <= self.t do
            idx = idx + 1
        end
        self.nextIdx = idx
        PushChartOverlay()
        self:Sync()
    end

    -- Left controls: Play/Pause, Live, Speed (- / 120x / +)
    bar.playBtn = MicroBtn(bar, "Play", 44, 17, function()
        if bar.playing then bar:Pause() else bar:Play() end
    end, "Play / Pause", "Play back recorded sales, repairs, vendor purchases, and loot events across the chart.")
    bar.playBtn:SetPoint("LEFT", bar, "LEFT", 5, 0)

    bar.liveBtn = MicroBtn(bar, "Live", 36, 17, function()
        bar:Stop()
    end, "Return to Live", "Stop playback, clear popups, and return to live ledger view.")
    bar.liveBtn:SetPoint("LEFT", bar.playBtn, "RIGHT", 4, 0)

    bar.speedDown = MicroBtn(bar, "-", 16, 17, function()
        G.StepPlaybackSpeed(-1)
        bar:Sync()
    end, "Slower Playback", "Step down playback speed (1x to 1200x, same presets as Journey View).")
    bar.speedDown:SetPoint("LEFT", bar.liveBtn, "RIGHT", 6, 0)

    bar.speedText = Font(bar, 8.5, C.text, "CENTER")
    bar.speedText:SetPoint("LEFT", bar.speedDown, "RIGHT", 2, 0)
    bar.speedText:SetWidth(36)
    bar.speedText:SetText("120x")

    bar.speedUp = MicroBtn(bar, "+", 16, 17, function()
        G.StepPlaybackSpeed(1)
        bar:Sync()
    end, "Faster Playback", "Step up playback speed (1x to 1200x, same presets as Journey View).")
    bar.speedUp:SetPoint("LEFT", bar.speedText, "RIGHT", 2, 0)

    -- Right controls: SFX, Popups, Time Readout
    bar.sfxBtn = MicroBtn(bar, "SFX", 34, 17, function()
        local db = G.db or G.EnsureDB()
        G.SetOption("playbackSounds", not (db.playbackSounds ~= false))
    end, "Playback Sound Effects", "Toggle built-in WoW repair, coin, vendor, and loot sounds during playback.")
    bar.sfxBtn:SetPoint("RIGHT", bar, "RIGHT", -5, 0)

    bar.popupsBtn = MicroBtn(bar, "Popups", 46, 17, function()
        local db = G.db or G.EnsureDB()
        local nextVal = not (db.playbackPopups ~= false)
        G.SetOption("playbackPopups", nextVal)
        if not nextVal and chart.ClearPlaybackPopups then chart:ClearPlaybackPopups() end
    end, "Playback Event Popups", "Toggle floating event icons and gold-colored decimal values rising from the playback cursor.")
    bar.popupsBtn:SetPoint("RIGHT", bar.sfxBtn, "LEFT", -4, 0)

    bar.skipBtn = MicroBtn(bar, "Skip Dead", 62, 17, function()
        local db = G.db or G.EnsureDB()
        G.SetOption("playbackSkipDead", not (db.playbackSkipDead == true))
    end, "Skip Dead Space", "Jump cleanly past idle/flat stretches between events so playback delivers event ticks with no dead delay.")
    bar.skipBtn:SetPoint("RIGHT", bar.popupsBtn, "LEFT", -4, 0)

    bar.timeText = Font(bar, 8.5, C.muted, "RIGHT")
    bar.timeText:SetPoint("RIGHT", bar.skipBtn, "LEFT", -8, 0)
    bar.timeText:SetWidth(94)
    bar.timeText:SetText("Live")

    -- Center clickable/draggable scrubber rail
    local scrubber = CreateFrame("Button", nil, bar)
    scrubber:SetPoint("LEFT", bar.speedUp, "RIGHT", 10, 0)
    scrubber:SetPoint("RIGHT", bar.timeText, "LEFT", -10, 0)
    scrubber:SetHeight(18)
    scrubber:EnableMouse(true)
    local rail = Fill(scrubber, "BACKGROUND", { 1, 1, 1, 0.08 }, 1)
    rail:SetPoint("LEFT", scrubber, "LEFT", 0, 0)
    rail:SetPoint("RIGHT", scrubber, "RIGHT", 0, 0)
    rail:SetHeight(4)
    local fill = Fill(scrubber, "ARTWORK", C.accent, 2)
    fill:SetPoint("LEFT", rail, "LEFT", 0, 0)
    fill:SetHeight(4)
    fill:SetWidth(1)
    local knob = Fill(scrubber, "OVERLAY", C.accentBright, 3)
    knob:SetSize(6, 12)
    knob:SetPoint("CENTER", scrubber, "LEFT", 3, 0)
    bar.scrubber = scrubber
    bar.scrubRail = rail
    bar.scrubFill = fill
    bar.scrubKnob = knob

    scrubber:SetScript("OnMouseDown", function(_, btn)
        if btn ~= "LeftButton" then return end
        bar._scrubbing = true
        local cx = G.Read(GetCursorPosition)
        local scale = G.Read(scrubber.GetEffectiveScale, scrubber)
        local left = G.Read(scrubber.GetLeft, scrubber)
        local width = G.Read(scrubber.GetWidth, scrubber)
        if G.Number(cx) and G.Number(scale) and scale > 0 and G.Number(left) and G.Number(width) and width > 1 then
            bar:SeekFraction(G.Clamp(((cx / scale) - left) / width, 0, 1))
        end
        bar:SetScript("OnUpdate", OnFrameUpdate)
    end)
    scrubber:SetScript("OnMouseUp", function(_, btn)
        if btn ~= "LeftButton" then return end
        bar._scrubbing = false
        if not bar.playing then
            bar:Step(0)
        end
    end)
    scrubber:SetScript("OnSizeChanged", PaintScrubber)

    OnTheme(PaintScrubber)
    bar:Sync()
    return bar
end

function G.StopSessionPlayback()
    if G.fullWin and G.fullWin.sessionPlaybackBar then
        G.fullWin.sessionPlaybackBar:Stop()
    end
end

function G.StopAllPlayback()
    if G.fullWin then
        if G.fullWin.sessionPlaybackBar then G.fullWin.sessionPlaybackBar:Stop() end
        if G.fullWin.nwPlaybackBar then G.fullWin.nwPlaybackBar:Stop() end
    end
end

function G.OpenFull(initialTab)
    if G.fullWin then
        if initialTab and G.fullWin.SetMainTab then
            G.fullWin.SetMainTab(initialTab)
        end
        G.ApplyFullGeometry()
        G.fullWin:Show()
        if G.RefreshAll then G.RefreshAll() end
        return G.fullWin
    end
    local f = CreateFrame("Frame", "GreedIsGoodFull", UIParent)
    G.fullWin = f
    f:SetSize(G.FULL_BASE_W, G.FULL_BASE_H)
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    f:SetFrameStrata("HIGH")
    if ArchmageX and ArchmageX.MakeToplevel then ArchmageX.MakeToplevel(f) elseif f.SetToplevel then f:SetToplevel(true) end
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    if f.EnableMouseWheel then f:EnableMouseWheel(true) end
    f:SetScript("OnMouseWheel", function(_, delta)
        local target = (f.mainTab == "networth") and f.nwChart or f.chart
        if target and target.ZoomY then target:ZoomY(delta) end
    end)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(self) self:StartMoving() end)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        SaveFullPos(self)
    end)
    if type(UISpecialFrames) == "table" then
        UISpecialFrames[#UISpecialFrames + 1] = "GreedIsGoodFull"
    end

    f.bg = Fill(f, "BACKGROUND", C.hull); f.bg:SetAllPoints()
    f.border = Border(f, C.border)
    CornerTicks(f, 9)
    local crown = Fill(f, "OVERLAY", C.accent, 1)
    crown:SetPoint("TOPLEFT", 1, -1); crown:SetPoint("TOPRIGHT", -1, -1); crown:SetHeight(2)
    OnTheme(function() crown:SetColorTexture(C.accent[1], C.accent[2], C.accent[3], 1) end)

    local title = Font(f, 13, C.text, "LEFT")
    title:SetPoint("TOPLEFT", f, "TOPLEFT", 16, -12)
    title:SetText("GREED IS GOOD")

    f.mainTab = "session"
    f.tabSessionBtn = MicroBtn(f, "Session", 70, 20, function()
        f.SetMainTab("session")
    end, "Session Telemetry", "Active GPH session chart, looted items (Sell/Keep), and recent sessions.")
    f.tabSessionBtn:SetPoint("LEFT", title, "RIGHT", 14, 0)

    f.tabNetWorthBtn = MicroBtn(f, "Net Worth", 82, 20, function()
        f.SetMainTab("networth")
    end, "Permanent Net Worth", "Non-resettable lifetime character gold history with zoom ranges & level milestones.")
    f.tabNetWorthBtn:SetPoint("LEFT", f.tabSessionBtn, "RIGHT", 6, 0)

    local close = MicroBtn(f, "X", 22, 20, function() f:Hide() end)
    close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -12, -10)
    local cfg = MicroBtn(f, "Settings", 64, 20, function()
        G.OpenSettings(f.mainTab == "networth" and "networth" or "session")
    end)
    cfg:SetPoint("RIGHT", close, "LEFT", -6, 0)
    local pop = MicroBtn(f, "Popout", 56, 20, function() G.SetOption("popoutOpen", true) end)
    pop:SetPoint("RIGHT", cfg, "LEFT", -6, 0)
    local demo = MicroBtn(f, "Demo", 48, 20, function() G.SetDemoMode(not G.demoMode) end)
    demo:SetPoint("RIGHT", pop, "LEFT", -6, 0)
    local reset = MicroBtn(f, "New Session", 78, 20, function() G.ResetSession(true) end)
    reset:SetPoint("RIGHT", demo, "LEFT", -6, 0)
    f.demoBtn = demo
    f.resetBtn = reset

    -- =========================================================================
    -- TAB 1: SESSION PANE (100% preserved layout & fields)
    -- =========================================================================
    local sessionPane = CreateFrame("Frame", nil, f)
    sessionPane:SetAllPoints()
    f.sessionPane = sessionPane

    local chart = G.CreateChart(sessionPane, { zoomKey = "fullYZoom", markerWidth = 10, scaleWidth = 44 })
    chart:SetPoint("TOPLEFT", sessionPane, "TOPLEFT", 14, -40)
    chart:SetPoint("TOPRIGHT", sessionPane, "TOPRIGHT", -14, -40)
    chart:SetHeight(282)
    f.chart = chart

    local sessionPlaybackBar = CreatePlaybackBar(sessionPane, chart, "session")
    sessionPlaybackBar:SetPoint("TOPLEFT", chart, "BOTTOMLEFT", 0, -4)
    sessionPlaybackBar:SetPoint("TOPRIGHT", chart, "BOTTOMRIGHT", 0, -4)
    f.sessionPlaybackBar = sessionPlaybackBar

    local leftBox = CreateFrame("Frame", nil, sessionPane)
    leftBox:SetPoint("BOTTOMLEFT", sessionPane, "BOTTOMLEFT", 14, 14)
    leftBox:SetSize(548, 166)
    leftBox:EnableMouse(true)
    if leftBox.EnableMouseWheel then leftBox:EnableMouseWheel(true) end
    leftBox.bg = Fill(leftBox, "BACKGROUND", C.card); leftBox.bg:SetAllPoints()
    leftBox.border = Border(leftBox, C.hairline)
    f.leftBox = leftBox

    local lt = Font(leftBox, 9.5, C.muted, "LEFT")
    lt:SetPoint("TOPLEFT", leftBox, "TOPLEFT", 10, -7)
    lt:SetText("LOOTED ITEMS")

    f.lootTab = "session"
    f.lootScroll = 0
    f.sessTab = MicroBtn(leftBox, "Session", 52, 15, function()
        f.lootTab = "session"; f.lootScroll = 0; f.Refresh()
    end, "Session Loot", "Items looted during the current session (newest first).")
    f.sessTab:SetPoint("LEFT", lt, "RIGHT", 10, 0)

    f.histTab = MicroBtn(leftBox, "All History", 68, 15, function()
        f.lootTab = "history"; f.lootScroll = 0; f.Refresh()
    end, "All Loot History", "Persistent history of looted items & saved Keep rules across sessions.")
    f.histTab:SetPoint("LEFT", f.sessTab, "RIGHT", 4, 0)

    f.lootStats = Font(leftBox, 8.5, C.muted, "RIGHT")
    f.lootStats:SetPoint("TOPRIGHT", leftBox, "TOPRIGHT", -10, -8)

    local lootSep = Fill(leftBox, "BORDER", C.hairline)
    lootSep:SetPoint("TOPLEFT", leftBox, "TOPLEFT", 6, -26)
    lootSep:SetPoint("TOPRIGHT", leftBox, "TOPRIGHT", -6, -26)
    lootSep:SetHeight(1)

    local scrollTrack = Fill(leftBox, "BACKGROUND", { 1, 1, 1, 0.05 }, 1)
    scrollTrack:SetPoint("TOPRIGHT", leftBox, "TOPRIGHT", -4, -30)
    scrollTrack:SetPoint("BOTTOMRIGHT", leftBox, "BOTTOMRIGHT", -4, 6)
    scrollTrack:SetWidth(4)
    scrollTrack:Hide()
    f.lootScrollTrack = scrollTrack

    local scrollThumb = Fill(leftBox, "ARTWORK", C.border, 2)
    scrollThumb:SetWidth(4)
    scrollThumb:Hide()
    f.lootThumb = scrollThumb

    f.lootEmpty = Font(leftBox, 9.5, C.muted, "CENTER")
    f.lootEmpty:SetPoint("CENTER", leftBox, "CENTER", 0, -10)
    f.lootEmpty:Hide()

    local VISIBLE_LOOT_ROWS = 6
    f.lootRows = {}
    for i = 1, VISIBLE_LOOT_ROWS do
        local row = CreateFrame("Frame", nil, leftBox)
        row:SetPoint("TOPLEFT", leftBox, "TOPLEFT", 6, -30 - (i - 1) * 22)
        row:SetPoint("TOPRIGHT", leftBox, "TOPRIGHT", -12, -30 - (i - 1) * 22)
        row:SetHeight(21)
        row:EnableMouse(true)

        row.hov = Fill(row, "BACKGROUND", { 1, 1, 1, 0.04 }, 1)
        row.hov:SetAllPoints()
        row.hov:Hide()

        row.icon = row:CreateTexture(nil, "ARTWORK")
        row.icon:SetSize(16, 16)
        row.icon:SetPoint("LEFT", row, "LEFT", 4, 0)
        if row.icon.SetTexCoord then row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) end

        row.toggleBtn = MicroBtn(row, "SELL", 46, 16, function()
            if row._itemID then G.ToggleItemDisposition(row._itemID) end
        end, "Sell / Keep", "SELL counts this item toward GPH & net gold. Click to switch to KEEP (ignored from gold).")
        row.toggleBtn:SetPoint("RIGHT", row, "RIGHT", -2, 0)

        row.valText = Font(row, 8.5, C.muted, "RIGHT")
        row.valText:SetPoint("RIGHT", row.toggleBtn, "LEFT", -8, 0)
        row.valText:SetWidth(140)

        row.nameText = Font(row, 9, C.text, "LEFT")
        row.nameText:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
        row.nameText:SetPoint("RIGHT", row.valText, "LEFT", -8, 0)

        row:SetScript("OnEnter", function(self)
            self.hov:Show()
            if self._link and GameTooltip and GameTooltip.SetHyperlink then
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                pcall(GameTooltip.SetHyperlink, GameTooltip, self._link)
                GameTooltip:Show()
            end
        end)
        row:SetScript("OnLeave", function(self)
            self.hov:Hide()
            if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
        end)

        row:Hide()
        f.lootRows[i] = row
    end

    leftBox:SetScript("OnMouseWheel", function(_, delta)
        local list = (f.lootTab == "history") and G.GetAllLootHistory() or G.GetSessionLootItems()
        local maxScroll = math.max(0, #list - VISIBLE_LOOT_ROWS)
        f.lootScroll = G.Clamp((f.lootScroll or 0) - delta, 0, maxScroll)
        f.Refresh()
    end)

    local rightBox = CreateFrame("Frame", nil, sessionPane)
    rightBox:SetPoint("BOTTOMRIGHT", sessionPane, "BOTTOMRIGHT", -14, 14)
    rightBox:SetSize(372, 166)
    rightBox.bg = Fill(rightBox, "BACKGROUND", C.card); rightBox.bg:SetAllPoints()
    rightBox.border = Border(rightBox, C.hairline)
    f.rightBox = rightBox
    local rt = Font(rightBox, 9.5, C.muted, "LEFT")
    rt:SetPoint("TOPLEFT", rightBox, "TOPLEFT", 10, -8)
    rt:SetText("RECENT SESSIONS")
    f.histLines = {}
    for i = 1, 7 do
        local row = Font(rightBox, 9, C.text, "LEFT")
        row:SetPoint("TOPLEFT", rightBox, "TOPLEFT", 10, -26 - (i - 1) * 19)
        row:SetPoint("TOPRIGHT", rightBox, "TOPRIGHT", -10, -26 - (i - 1) * 19)
        f.histLines[i] = row
    end

    -- =========================================================================
    -- TAB 2: PERMANENT NET WORTH PANE
    -- =========================================================================
    local nwPane = CreateFrame("Frame", nil, f)
    nwPane:SetAllPoints()
    nwPane:Hide()
    f.netWorthPane = nwPane

    -- Zoom & Quick Visibility Toolbar
    local nwBar = CreateFrame("Frame", nil, nwPane)
    nwBar:SetPoint("TOPLEFT", nwPane, "TOPLEFT", 14, -38)
    nwBar:SetPoint("TOPRIGHT", nwPane, "TOPRIGHT", -14, -38)
    nwBar:SetHeight(24)
    nwBar.bg = Fill(nwBar, "BACKGROUND", C.chrome); nwBar.bg:SetAllPoints()
    nwBar.border = Border(nwBar, C.hairline)

    f.nwRangeBtns = {}
    local prevRangeBtn = nil
    for _, r in ipairs(G.NW_RANGES or {}) do
        local w = (r.key == "level") and 56 or 38
        local rb = MicroBtn(nwBar, r.label, w, 17, function()
            if f.nwPlaybackBar then f.nwPlaybackBar:Stop() end
            G.nwSelectedLevel = nil
            G.SetOption("nwRange", r.key)
        end, "Zoom: " .. r.label, "View Net Worth history over " .. r.label .. ".")
        if prevRangeBtn then
            rb:SetPoint("LEFT", prevRangeBtn, "RIGHT", 4, 0)
        else
            rb:SetPoint("LEFT", nwBar, "LEFT", 5, 0)
        end
        f.nwRangeBtns[r.key] = rb
        prevRangeBtn = rb
    end

    f.nwSelectedBadge = Font(nwBar, 8.5, C.accentBright, "LEFT")
    f.nwSelectedBadge:SetPoint("LEFT", prevRangeBtn, "RIGHT", 10, 0)
    f.nwSelectedBadge:SetText("")

    f.nwCfgBtn = MicroBtn(nwBar, "View", 44, 17, function()
        G.OpenSettings("networth")
    end, "Net Worth Visibility Settings", "Configure all independent Net Worth chart & overlay visibility options.")
    f.nwCfgBtn:SetPoint("RIGHT", nwBar, "RIGHT", -5, 0)

    f.nwZeroBtn = MicroBtn(nwBar, "0g", 26, 17, function()
        G.SetOption("nwIncludeZero", not (G.db.nwIncludeZero == true))
    end, "Anchor Y-Axis at 0g", "Toggle between Auto-Zoom (OFF) and 0g baseline scale (ON).")
    f.nwZeroBtn:SetPoint("RIGHT", f.nwCfgBtn, "LEFT", -4, 0)

    f.nwLvlBtn = MicroBtn(nwBar, "Lvls", 34, 17, function()
        G.SetOption("nwShowLevelMarkers", not (G.db.nwShowLevelMarkers ~= false))
    end, "Level-Up Markers", "Show or hide vertical level-up markers on the Net Worth chart.")
    f.nwLvlBtn:SetPoint("RIGHT", f.nwZeroBtn, "LEFT", -4, 0)

    f.nwAthBtn = MicroBtn(nwBar, "ATH", 34, 17, function()
        G.SetOption("nwShowATH", not (G.db.nwShowATH ~= false))
    end, "All-Time High Line", "Show or hide the horizontal All-Time High reference line.")
    f.nwAthBtn:SetPoint("RIGHT", f.nwLvlBtn, "LEFT", -4, 0)

    f.nwModeBtn = MicroBtn(nwBar, "C", 22, 17, function()
        G.SetOption("nwChartMode", (G.db.nwChartMode == "candles") and "line" or "candles")
    end, "Net Worth Chart Mode", "Toggle Net Worth independently between Candlesticks (C) and Smooth Line (L).")
    f.nwModeBtn:SetPoint("RIGHT", f.nwAthBtn, "LEFT", -4, 0)

    -- Shared Chart Engine in Net Worth Mode
    local nwChart = G.CreateChart(nwPane, { mode = "networth", zoomKey = "nwYZoom", markerWidth = 10, scaleWidth = 48 })
    nwChart:SetPoint("TOPLEFT", nwBar, "BOTTOMLEFT", 0, -4)
    nwChart:SetPoint("TOPRIGHT", nwBar, "BOTTOMRIGHT", 0, -4)
    nwChart:SetHeight(254)
    f.nwChart = nwChart

    local nwPlaybackBar = CreatePlaybackBar(nwPane, nwChart, "networth")
    nwPlaybackBar:SetPoint("TOPLEFT", nwChart, "BOTTOMLEFT", 0, -4)
    nwPlaybackBar:SetPoint("TOPRIGHT", nwChart, "BOTTOMRIGHT", 0, -4)
    f.nwPlaybackBar = nwPlaybackBar

    -- Bottom Left: Wealth Telemetry (Overview 6 KPI Tiles / By Level scrollable breakdown)
    local nwLeft = CreateFrame("Frame", nil, nwPane)
    nwLeft:SetPoint("BOTTOMLEFT", nwPane, "BOTTOMLEFT", 14, 14)
    nwLeft:SetSize(548, 168)
    nwLeft:EnableMouse(true)
    if nwLeft.EnableMouseWheel then nwLeft:EnableMouseWheel(true) end
    nwLeft.bg = Fill(nwLeft, "BACKGROUND", C.card); nwLeft.bg:SetAllPoints()
    nwLeft.border = Border(nwLeft, C.hairline)
    f.nwLeft = nwLeft

    local nwLt = Font(nwLeft, 9.5, C.muted, "LEFT")
    nwLt:SetPoint("TOPLEFT", nwLeft, "TOPLEFT", 10, -7)
    nwLt:SetText("WEALTH TELEMETRY")

    f.nwSubTab = "overview"
    f.nwLevelScroll = 0
    f.nwOverviewTab = MicroBtn(nwLeft, "Overview", 60, 15, function()
        f.nwSubTab = "overview"; f.Refresh()
    end, "Wealth Overview", "Key lifetime & zoomed-period gold statistics.")
    f.nwOverviewTab:SetPoint("LEFT", nwLt, "RIGHT", 10, 0)

    f.nwLevelsTab = MicroBtn(nwLeft, "By Level", 58, 15, function()
        f.nwSubTab = "levels"; f.nwLevelScroll = 0; f.Refresh()
    end, "Gold by Level", "Per-level starting gold, ending gold, net change, and peak. Click any level to zoom.")
    f.nwLevelsTab:SetPoint("LEFT", f.nwOverviewTab, "RIGHT", 4, 0)

    f.nwSinceTxt = Font(nwLeft, 8.5, C.dim, "RIGHT")
    f.nwSinceTxt:SetPoint("TOPRIGHT", nwLeft, "TOPRIGHT", -10, -8)

    local nwLeftSep = Fill(nwLeft, "BORDER", C.hairline)
    nwLeftSep:SetPoint("TOPLEFT", nwLeft, "TOPLEFT", 6, -26)
    nwLeftSep:SetPoint("TOPRIGHT", nwLeft, "TOPRIGHT", -6, -26)
    nwLeftSep:SetHeight(1)

    -- Overview 3x2 KPI tiles
    local nwOverviewPane = CreateFrame("Frame", nil, nwLeft)
    nwOverviewPane:SetPoint("TOPLEFT", nwLeft, "TOPLEFT", 8, -32)
    nwOverviewPane:SetPoint("BOTTOMRIGHT", nwLeft, "BOTTOMRIGHT", -8, 8)
    f.nwOverviewPane = nwOverviewPane

    local tileDefs = {
        { key = "liquid",   label = "LIQUID GOLD" },
        { key = "period",   label = "PERIOD CHANGE" },
        { key = "ath",      label = "ALL-TIME HIGH" },
        { key = "atl",      label = "ALL-TIME LOW" },
        { key = "range",    label = "RANGE HIGH / LOW" },
        { key = "flow",     label = "LIFETIME FLOW" },
    }
    f.nwTiles = {}
    f.nwTileOrder = tileDefs
    local tileW, tileH = 172, 58
    for idx, td in ipairs(tileDefs) do
        local col = (idx - 1) % 3
        local row = math.floor((idx - 1) / 3)
        local tile = CreateFrame("Frame", nil, nwOverviewPane)
        tile:SetSize(tileW, tileH)
        tile:SetPoint("TOPLEFT", nwOverviewPane, "TOPLEFT", col * (tileW + 8), -row * (tileH + 8))
        tile.bg = Fill(tile, "BACKGROUND", C.hull); tile.bg:SetAllPoints()
        tile.border = Border(tile, C.hairline)
        tile.lbl = Font(tile, 8, C.muted, "LEFT")
        tile.lbl:SetPoint("TOPLEFT", tile, "TOPLEFT", 8, -7)
        tile.lbl:SetText(td.label)
        tile.val = Font(tile, 12.5, C.text, "LEFT")
        tile.val:SetPoint("TOPLEFT", tile.lbl, "BOTTOMLEFT", 0, -4)
        tile.val:SetWidth(tileW - 16)
        tile.sub = Font(tile, 8.5, C.dim, "LEFT")
        tile.sub:SetPoint("TOPLEFT", tile.val, "BOTTOMLEFT", 0, -3)
        tile.sub:SetWidth(tileW - 16)
        f.nwTiles[td.key] = tile
    end

    -- By Level scrollable breakdown (6 rows, click to zoom to level)
    local nwLevelsPane = CreateFrame("Frame", nil, nwLeft)
    nwLevelsPane:SetPoint("TOPLEFT", nwLeft, "TOPLEFT", 6, -30)
    nwLevelsPane:SetPoint("BOTTOMRIGHT", nwLeft, "BOTTOMRIGHT", -6, 6)
    nwLevelsPane:Hide()
    f.nwLevelsPane = nwLevelsPane

    local VISIBLE_LVL_ROWS = 6
    f.nwLevelRows = {}
    for i = 1, VISIBLE_LVL_ROWS do
        local row = CreateFrame("Button", nil, nwLevelsPane)
        row:SetPoint("TOPLEFT", nwLevelsPane, "TOPLEFT", 0, -(i - 1) * 21)
        row:SetPoint("TOPRIGHT", nwLevelsPane, "TOPRIGHT", 0, -(i - 1) * 21)
        row:SetHeight(20)
        row.bg = Fill(row, "BACKGROUND", { 1, 1, 1, 0.03 }, 1)
        row.bg:SetAllPoints()
        row.bg:Hide()
        row.lvlTxt = Font(row, 9, C.accentBright, "LEFT")
        row.lvlTxt:SetPoint("LEFT", row, "LEFT", 6, 0); row.lvlTxt:SetWidth(44)
        row.peakTxt = Font(row, 8.5, C.muted, "RIGHT")
        row.peakTxt:SetPoint("RIGHT", row, "RIGHT", -8, 0); row.peakTxt:SetWidth(96)
        row.deltaTxt = Font(row, 8.5, C.live, "RIGHT")
        row.deltaTxt:SetPoint("RIGHT", row.peakTxt, "LEFT", -6, 0); row.deltaTxt:SetWidth(96)
        row.spanTxt = Font(row, 8.5, C.text, "LEFT")
        row.spanTxt:SetPoint("LEFT", row.lvlTxt, "RIGHT", 6, 0)
        row.spanTxt:SetPoint("RIGHT", row.deltaTxt, "LEFT", -6, 0)
        row:SetScript("OnEnter", function(self) self.bg:Show() end)
        row:SetScript("OnLeave", function(self)
            if self._level ~= G.nwSelectedLevel then self.bg:Hide() end
        end)
        row:SetScript("OnClick", function(self)
            if not self._level then return end
            if f.nwPlaybackBar then f.nwPlaybackBar:Stop() end
            if G.nwSelectedLevel == self._level then
                G.nwSelectedLevel = nil
            else
                G.nwSelectedLevel = self._level
            end
            if G.RefreshAll then G.RefreshAll() end
        end)
        row:Hide()
        f.nwLevelRows[i] = row
    end

    nwLeft:SetScript("OnMouseWheel", function(_, delta)
        if f.nwSubTab ~= "levels" then
            if nwChart and nwChart.ZoomY then nwChart:ZoomY(delta) end
            return
        end
        local nw = G.GetNetWorthSeries(G.db.nwRange, G.nwSelectedLevel)
        local maxScroll = math.max(0, #(nw.levels or {}) - VISIBLE_LVL_ROWS)
        f.nwLevelScroll = G.Clamp((f.nwLevelScroll or 0) - delta, 0, maxScroll)
        f.Refresh()
    end)

    -- Bottom Right: Swings & Milestones Feed (7 scrollable rows)
    local nwRight = CreateFrame("Frame", nil, nwPane)
    nwRight:SetPoint("BOTTOMRIGHT", nwPane, "BOTTOMRIGHT", -14, 14)
    nwRight:SetSize(372, 168)
    nwRight:EnableMouse(true)
    if nwRight.EnableMouseWheel then nwRight:EnableMouseWheel(true) end
    nwRight.bg = Fill(nwRight, "BACKGROUND", C.card); nwRight.bg:SetAllPoints()
    nwRight.border = Border(nwRight, C.hairline)
    f.nwRight = nwRight

    local nwRt = Font(nwRight, 9.5, C.muted, "LEFT")
    nwRt:SetPoint("TOPLEFT", nwRight, "TOPLEFT", 10, -8)
    nwRt:SetText("SWINGS & MILESTONES")

    f.nwMileScroll = 0
    local VISIBLE_MILE_ROWS = 7
    f.nwMileLines = {}
    for i = 1, VISIBLE_MILE_ROWS do
        local row = Font(nwRight, 8.8, C.text, "LEFT")
        row:SetPoint("TOPLEFT", nwRight, "TOPLEFT", 10, -26 - (i - 1) * 19)
        row:SetPoint("TOPRIGHT", nwRight, "TOPRIGHT", -10, -26 - (i - 1) * 19)
        f.nwMileLines[i] = row
    end

    nwRight:SetScript("OnMouseWheel", function(_, delta)
        local nw = G.GetNetWorthSeries(G.db.nwRange, G.nwSelectedLevel)
        local maxScroll = math.max(0, #(nw.milestones or {}) - VISIBLE_MILE_ROWS)
        f.nwMileScroll = G.Clamp((f.nwMileScroll or 0) - delta, 0, maxScroll)
        f.Refresh()
    end)

    f.SetMainTab = function(tab)
        local nextTab = (tab == "networth") and "networth" or "session"
        if nextTab ~= f.mainTab then
            if f.sessionPlaybackBar then f.sessionPlaybackBar:Stop() end
            if f.nwPlaybackBar then f.nwPlaybackBar:Stop() end
        end
        f.mainTab = nextTab
        sessionPane:SetShown(f.mainTab == "session")
        nwPane:SetShown(f.mainTab == "networth")
        reset:SetShown(f.mainTab == "session")
        f.tabSessionBtn:SetActive(f.mainTab == "session")
        f.tabNetWorthBtn:SetActive(f.mainTab == "networth")
        if f.Refresh then f.Refresh() end
    end

    f:SetScript("OnHide", function()
        if f.sessionPlaybackBar then f.sessionPlaybackBar:Stop() end
        if f.nwPlaybackBar then f.nwPlaybackBar:Stop() end
    end)

    f.Refresh = function()
        demo:SetActive(G.demoMode == true)
        f.tabSessionBtn:SetActive(f.mainTab == "session")
        f.tabNetWorthBtn:SetActive(f.mainTab == "networth")
        reset:SetShown(f.mainTab == "session")

        if f.mainTab == "networth" then
            local db = G.db or G.EnsureDB()
            for _, r in ipairs(G.NW_RANGES or {}) do
                local rb = f.nwRangeBtns[r.key]
                if rb then rb:SetActive((not G.nwSelectedLevel) and db.nwRange == r.key) end
            end
            f.nwSelectedBadge:SetText(G.nwSelectedLevel and ("Zoomed: Level " .. tostring(G.nwSelectedLevel)) or "")
            f.nwModeBtn.label:SetText(db.nwChartMode == "candles" and "C" or "L")
            f.nwAthBtn:SetActive(db.nwShowATH ~= false)
            f.nwLvlBtn:SetActive(db.nwShowLevelMarkers ~= false)
            f.nwZeroBtn:SetActive(db.nwIncludeZero == true)
            f.nwOverviewTab:SetActive(f.nwSubTab == "overview")
            f.nwLevelsTab:SetActive(f.nwSubTab == "levels")
            nwOverviewPane:SetShown(f.nwSubTab == "overview")
            nwLevelsPane:SetShown(f.nwSubTab == "levels")

            nwChart:Refresh()
            if f.nwPlaybackBar then f.nwPlaybackBar:Sync() end
            local nw = nwChart.lastNetWorth or G.GetNetWorthSeries(db.nwRange, G.nwSelectedLevel)
            local sinceStr = G.FormatTimestamp(nw.initializedAt, "%b %d, %Y")
            f.nwSinceTxt:SetText(sinceStr ~= "" and ("Since " .. sinceStr) or "Permanent Ledger")

            -- Populate Overview 6 KPI tiles
            local tLiq = f.nwTiles.liquid
            tLiq.val:SetText(G.FormatGold(nw.currentGold, false))
            tLiq.val:SetTextColor(C.text[1], C.text[2], C.text[3], 1)
            tLiq.sub:SetText(string.format("Bags ~%s  |  Lv %d", G.FormatGold(nw.bagValue or 0, true), nw.currentLevel or 1))

            local tPer = f.nwTiles.period
            local pd = nw.periodDelta or 0
            local pSign = pd > 0 and "+" or ""
            tPer.val:SetText(pSign .. G.FormatGold(pd, true))
            if pd > 0.5 then tPer.val:SetTextColor(0.133, 0.773, 0.369, 1)
            elseif pd < -0.5 then tPer.val:SetTextColor(1.0, 0.416, 0.0, 1)
            else tPer.val:SetTextColor(C.muted[1], C.muted[2], C.muted[3], 1) end
            if G.Number(nw.periodPct) then
                tPer.sub:SetText(string.format("%s: %+.1f%%", nw.rangeLabel or "Range", nw.periodPct))
            else
                tPer.sub:SetText((nw.rangeLabel or "Range") .. " open: " .. G.FormatGold(nw.periodOpen or 0, true))
            end

            local tAth = f.nwTiles.ath
            tAth.val:SetText(G.FormatGold(nw.ath or 0, true))
            tAth.val:SetTextColor(0.96, 0.84, 0.44, 1)
            local athDt = G.FormatTimestamp(nw.athAt, "%b %d")
            local pctOff = nw.pctFromATH or 0
            tAth.sub:SetText((math.abs(pctOff) < 0.05) and ("AT PEAK  |  " .. athDt) or string.format("%.1f%% off  |  %s", pctOff, athDt))

            local tAtl = f.nwTiles.atl
            tAtl.val:SetText(G.FormatGold(nw.atl or 0, true))
            tAtl.val:SetTextColor(C.text[1], C.text[2], C.text[3], 1)
            local atlDt = G.FormatTimestamp(nw.atlAt, "%b %d")
            tAtl.sub:SetText(atlDt ~= "" and ("Low on " .. atlDt) or "Recorded low")

            local tRng = f.nwTiles.range
            tRng.val:SetText(G.FormatAxisGold(nw.periodHigh or 0) .. " / " .. G.FormatAxisGold(nw.periodLow or 0))
            tRng.val:SetTextColor(C.text[1], C.text[2], C.text[3], 1)
            if (nw.maxDrawdown or 0) > 0 then
                tRng.sub:SetText(string.format("Max DD: -%s (-%.1f%%)", G.FormatAxisGold(nw.maxDrawdown), nw.maxDrawdownPct or 0))
            else
                tRng.sub:SetText("Max DD: 0g (no drawdown)")
            end

            local tFlw = f.nwTiles.flow
            tFlw.val:SetText("+" .. G.FormatAxisGold(nw.totalEarned or 0))
            tFlw.val:SetTextColor(0.133, 0.773, 0.369, 1)
            tFlw.sub:SetText("Spent: -" .. G.FormatAxisGold(nw.totalSpent or 0))

            -- Populate By Level table (newest first)
            local lvls = nw.levels or {}
            local nLvls = #lvls
            local maxLvlScroll = math.max(0, nLvls - VISIBLE_LVL_ROWS)
            f.nwLevelScroll = G.Clamp(f.nwLevelScroll or 0, 0, maxLvlScroll)
            for i = 1, VISIBLE_LVL_ROWS do
                local row = f.nwLevelRows[i]
                local idx = nLvls - (f.nwLevelScroll + i - 1)
                local lv = (idx >= 1) and lvls[idx] or nil
                if lv then
                    row._level = lv.level
                    row.lvlTxt:SetText("Lv " .. tostring(lv.level))
                    row.spanTxt:SetText(G.FormatGold(lv.startGold or 0, true) .. " -> " .. G.FormatGold(lv.endGold or 0, true))
                    local d = (lv.endGold or 0) - (lv.startGold or 0)
                    row.deltaTxt:SetText((d > 0 and "+" or "") .. G.FormatGold(d, true))
                    if d > 0.5 then row.deltaTxt:SetTextColor(0.133, 0.773, 0.369, 1)
                    elseif d < -0.5 then row.deltaTxt:SetTextColor(1.0, 0.416, 0.0, 1)
                    else row.deltaTxt:SetTextColor(C.muted[1], C.muted[2], C.muted[3], 1) end
                    row.peakTxt:SetText("Peak " .. G.FormatAxisGold(lv.highGold or 0))
                    row.bg:SetShown(G.nwSelectedLevel == lv.level)
                    row:Show()
                else
                    row._level = nil
                    row:Hide()
                end
            end

            -- Populate Swings & Milestones feed
            local miles = nw.milestones or {}
            local maxMScroll = math.max(0, #miles - VISIBLE_MILE_ROWS)
            f.nwMileScroll = G.Clamp(f.nwMileScroll or 0, 0, maxMScroll)
            for i = 1, VISIBLE_MILE_ROWS do
                local fs = f.nwMileLines[i]
                local m = miles[f.nwMileScroll + i]
                if m then
                    local dt = G.FormatTimestamp(m.t, "%b %d %H:%M")
                    if m.kind == "level" then
                        fs:SetTextColor(C.accentBright[1], C.accentBright[2], C.accentBright[3], 1)
                        fs:SetText(string.format("%s  |  Reached Lv %d  |  %s", dt, m.level or 1, G.FormatGold(m.gold or 0, true)))
                    elseif m.kind == "ath" then
                        fs:SetTextColor(0.96, 0.84, 0.44, 1)
                        fs:SetText(string.format("%s  |  New ATH: %s", dt, G.FormatGold(m.gold or 0, true)))
                    elseif m.kind == "gain" then
                        fs:SetTextColor(0.133, 0.773, 0.369, 1)
                        fs:SetText(string.format("%s  |  +%s  |  %s", dt, G.FormatGold(m.delta or 0, true), m.note or m.zone or ""))
                    elseif m.kind == "spend" then
                        fs:SetTextColor(1.0, 0.416, 0.0, 1)
                        fs:SetText(string.format("%s  |  %s  |  %s", dt, G.FormatGold(m.delta or 0, true), m.note or m.zone or ""))
                    else
                        fs:SetTextColor(C.muted[1], C.muted[2], C.muted[3], 1)
                        fs:SetText(string.format("%s  |  Started at %s (Lv %d)", dt, G.FormatGold(m.gold or 0, true), m.level or 1))
                    end
                else
                    fs:SetTextColor(C.muted[1], C.muted[2], C.muted[3], 1)
                    fs:SetText(i == 1 and "Milestones & major gold swings appear here." or "")
                end
            end
            return
        end

        chart:Refresh()
        if f.sessionPlaybackBar then f.sessionPlaybackBar:Sync() end
        f.sessTab:SetActive(f.lootTab == "session")
        f.histTab:SetActive(f.lootTab == "history")

        local list = (f.lootTab == "history") and G.GetAllLootHistory() or G.GetSessionLootItems()
        local total = #list
        local keptCount = 0
        for _, item in ipairs(list) do
            if G.GetItemDisposition(item.itemID) == "keep" then keptCount = keptCount + 1 end
        end
        f.lootStats:SetText(string.format("%d %s  |  %d kept", total, total == 1 and "item" or "items", keptCount))

        local maxScroll = math.max(0, total - VISIBLE_LOOT_ROWS)
        f.lootScroll = G.Clamp(f.lootScroll or 0, 0, maxScroll)

        if total == 0 then
            f.lootEmpty:SetText(f.lootTab == "history" and "No loot history recorded yet." or "No looted items recorded yet this session.")
            f.lootEmpty:Show()
        else
            f.lootEmpty:Hide()
        end

        for i = 1, VISIBLE_LOOT_ROWS do
            local row = f.lootRows[i]
            local d = list[f.lootScroll + i]
            if d then
                local isKeep = (G.GetItemDisposition(d.itemID) == "keep")
                row._itemID = d.itemID
                row._link = d.link
                row.icon:SetTexture(d.icon or 134400)
                local qty = (f.lootTab == "history") and (d.totalCount or 1) or (d.lootedCount or d.count or 1)
                row.nameText:SetText(string.format("%dx %s", qty, d.name or ("Item " .. tostring(d.itemID))))
                local qr, qg, qb = G.GetItemQualityColor(d)
                if isKeep then
                    row.nameText:SetTextColor(qr, qg, qb, 0.62)
                    row.valText:SetTextColor(0.72, 0.62, 0.90, 1)
                    row.valText:SetText("Ignored (Keep)")
                    row.toggleBtn.label:SetText("KEEP")
                    row.toggleBtn:SetActive(false)
                    row.toggleBtn.bg:SetColorTexture(0.14, 0.11, 0.22, 1)
                    row.toggleBtn.border:SetColor({ 0.56, 0.42, 0.85, 0.95 })
                else
                    if f.lootTab == "session" then
                        local held = d.heldCount or 0
                        if held > 0 then
                            row.nameText:SetTextColor(qr, qg, qb, 1)
                            row.valText:SetTextColor(0.32, 0.86, 0.52, 1)
                            row.valText:SetText(string.format("[%s] %s", d.source or "Vendor", G.FormatGold(d.heldCopper or d.totalCopper or 0, true)))
                        else
                            row.nameText:SetTextColor(qr, qg, qb, 0.62)
                            row.valText:SetTextColor(C.dim[1], C.dim[2], C.dim[3], 1)
                            row.valText:SetText(string.format("[Sold/Gone] %s", G.FormatGold(d.totalCopper or 0, true)))
                        end
                    else
                        row.nameText:SetTextColor(qr, qg, qb, 1)
                        row.valText:SetTextColor(0.32, 0.86, 0.52, 1)
                        row.valText:SetText(string.format("[%s] %s ea", d.source or "Vendor", G.FormatGold(d.unitPrice or 0, true)))
                    end
                    row.toggleBtn.label:SetText("SELL")
                    row.toggleBtn:SetActive(true)
                end
                row:Show()
            else
                row._itemID = nil
                row._link = nil
                row:Hide()
            end
        end

        if maxScroll > 0 then
            local trackH = 128
            local thumbH = math.max(18, math.floor(trackH * (VISIBLE_LOOT_ROWS / total) + 0.5))
            local frac = f.lootScroll / maxScroll
            local yOff = math.floor((trackH - thumbH) * frac + 0.5)
            f.lootScrollTrack:Show()
            f.lootThumb:ClearAllPoints()
            f.lootThumb:SetPoint("TOPRIGHT", leftBox, "TOPRIGHT", -4, -30 - yOff)
            f.lootThumb:SetHeight(thumbH)
            f.lootThumb:Show()
        else
            f.lootScrollTrack:Hide()
            f.lootThumb:Hide()
        end

        local hist = (G.db and G.db.history) or {}
        for i = 1, 7 do
            local h = hist[i]
            if h then
                f.histLines[i]:SetText(string.format("%s  |  %s  |  %s  |  %s/hr",
                    h.zone or "Session", G.FormatDuration(h.activeElapsed),
                    G.FormatGold(h.net, true), G.FormatHeroValue(h.gph, false)))
            else
                f.histLines[i]:SetText(i == 1 and "Past runs appear here after clicking New Session." or "")
            end
        end
    end

    AttachFullResizeGrip(f)
    G.ApplyFullGeometry()
    f.SetMainTab(initialTab or "session")
    return f
end

function G.RefreshAll()
    local db = G.db or G.EnsureDB()
    local sess = G.GetActiveSession()
    local fc = G.ComputeForecast(sess)

    if G.popout and G.popout:IsShown() then
        local f = G.popout
        local dotCol = G.demoMode and C.demo or ((fc.afkPaused or fc.paused) and C.paused or C.live)
        f.statusDot:SetColorTexture(dotCol[1], dotCol[2], dotCol[3], 1)
        f.modeBtn.label:SetText(db.chartMode == "candles" and "C" or "L")
        f.tfBtn.label:SetText(G.TIMEFRAME_LABELS[db.timeframe] or "5m")
        local modeTag = G.demoMode and "DEMO" or (db.valuationMode == "combined" and "Coin+Loot" or "Liquid")
        if fc.afkPaused then
            f.footerLeft:SetText(string.format("%s  |  AFK (paused)", G.FormatDuration(fc.activeElapsed)))
        elseif fc.paused then
            f.footerLeft:SetText(string.format("%s  |  Paused", G.FormatDuration(fc.activeElapsed)))
        else
            f.footerLeft:SetText(string.format("%s  |  %s", G.FormatDuration(fc.activeElapsed), modeTag))
        end
        if db.showForecast ~= false then
            if db.popoutRollingHour ~= false then
                local fcMins = db.popoutForecastMinutes or 15
                local proj = G.ProjectHorizon(fc, fcMins)
                f.footerRight:SetText(string.format("+%s ~%s", G.FormatMinutesTag(fcMins), G.FormatHeroValue(proj, false)))
            else
                f.footerRight:SetText(string.format("+1h ~%s", G.FormatHeroValue(fc.projected60m, false)))
            end
        else
            f.footerRight:SetText(db.popoutRollingHour ~= false and (G.FormatMinutesTag(db.popoutWindowMinutes or 60) .. " window") or "")
        end
        f.chart:Refresh()
    end
    if G.settingsWin and G.settingsWin:IsShown() then
        G.settingsWin.Sync()
    end
    if G.fullWin and G.fullWin:IsShown() then
        G.fullWin.Refresh()
    end
end

local function EnsureResetPrompt()
    local f = G.instancePrompt
    if not f then
        f = CreateFrame("Frame", "GreedIsGoodInstancePrompt", UIParent)
        G.instancePrompt = f
        G.resetPrompt = f
        f:SetSize(336, 126)
        f:SetPoint("CENTER", UIParent, "CENTER", 0, 120)
        f:SetFrameStrata("DIALOG")
        if ArchmageX and ArchmageX.MakeToplevel then ArchmageX.MakeToplevel(f) elseif f.SetToplevel then f:SetToplevel(true) end
        f:SetClampedToScreen(true)
        f:SetMovable(true)
        f:EnableMouse(true)
        f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart", function(self) self:StartMoving() end)
        f:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
        if type(UISpecialFrames) == "table" then
            UISpecialFrames[#UISpecialFrames + 1] = "GreedIsGoodInstancePrompt"
        end

        f.bg = Fill(f, "BACKGROUND", C.hull); f.bg:SetAllPoints()
        f.border = Border(f, C.border)
        CornerTicks(f, 7)
        local crown = Fill(f, "OVERLAY", C.accent, 1)
        crown:SetPoint("TOPLEFT", 1, -1); crown:SetPoint("TOPRIGHT", -1, -1); crown:SetHeight(2)
        OnTheme(function() crown:SetColorTexture(C.accent[1], C.accent[2], C.accent[3], 1) end)

        local hdr = Font(f, 9.5, C.muted, "LEFT")
        hdr:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -10)
        hdr:SetText("GREED IS GOOD")

        local close = MicroBtn(f, "X", 18, 18, function() f:Hide() end)
        close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -8, -8)

        f.heading = Font(f, 12, C.text, "LEFT")
        f.heading:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -30)
        f.heading:SetWidth(308)

        f.sub = Font(f, 9.5, C.muted, "LEFT")
        f.sub:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -49)
        f.sub:SetWidth(308)

        f.summary = Font(f, 9, C.dim, "LEFT")
        f.summary:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -67)
        f.summary:SetWidth(308)

        f.yesBtn = MicroBtn(f, "Yes - Reset", 148, 24, function()
            local zone = f._instName
            f:Hide()
            G.ResetSession(true)
            if zone and G.db and G.db.session then
                G.db.session.zone = zone
            end
            if G.RefreshAll then G.RefreshAll() end
        end)
        f.yesBtn:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 14, 12)
        f.yesBtn:SetActive(true)

        f.noBtn = MicroBtn(f, "No - Keep", 148, 24, function()
            f:Hide()
        end)
        f.noBtn:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -14, 12)
    end
    return f
end

function G.ShowInstanceResetPrompt(instName)
    local f = EnsureResetPrompt()
    f._mode = "instance"
    f._instName = instName or "Instance"
    f.heading:SetText("Entered " .. f._instName)
    f.sub:SetText("Start a fresh gold session for this instance run?")
    local fc = G.ComputeForecast(G.db and G.db.session)
    f.summary:SetText(string.format("Current session: %s  |  %s net",
        G.FormatDuration(fc.activeElapsed or 0), G.FormatGold(fc.net or 0, true)))
    f:Show()
    return f
end

function G.ShowLoginResetPrompt()
    local f = EnsureResetPrompt()
    f._mode = "login"
    f._instName = nil
    f.heading:SetText("Welcome Back")
    f.sub:SetText("Start a fresh gold session for this login?")
    local fc = G.ComputeForecast(G.db and G.db.session)
    f.summary:SetText(string.format("Current session: %s  |  %s net",
        G.FormatDuration(fc.activeElapsed or 0), G.FormatGold(fc.net or 0, true)))
    f:Show()
    return f
end

if ArchmageX and type(ArchmageX.OnThemeChange) == "function" then
    ArchmageX:OnThemeChange(G.SyncTheme)
end
