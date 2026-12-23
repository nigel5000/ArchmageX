local _, _AMX = ...; local G = _AMX and _AMX.Module and _AMX.Module("GreedIsGood") or _AMX
local FONT = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
local unpack = unpack or table.unpack

local C = {
    hull        = { 0.031, 0.035, 0.043, 1.00 },
    chrome      = { 0.051, 0.057, 0.071, 1.00 },
    card        = { 0.071, 0.078, 0.094, 0.96 },
    border      = { 0.188, 0.204, 0.239, 1.00 },
    hairline    = { 0.125, 0.137, 0.165, 1.00 },
    accent      = { 0.910, 0.129, 0.153, 1.00 },
    accentBright= { 1.000, 0.294, 0.318, 1.00 },
    accentPill  = { 0.165, 0.051, 0.063, 1.00 },
    btn         = { 0.095, 0.104, 0.126, 1.00 },
    btnHover    = { 0.165, 0.145, 0.175, 1.00 },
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
            if tipDesc then GameTooltip:AddLine(tipDesc, 0.72, 0.76, 0.82, true) end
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
        frame.title:SetText(w < 245 and "GIG" or "GREED IS GOOD")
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

    f.fullBtn = MicroBtn(header, "+", 16, 16, function() if G.OpenFull then G.OpenFull() end end, "Full Ledger & Loot Items", "Open full 16:9 chart, looted items (Sell/Keep) & session history.")
    f.fullBtn:SetPoint("RIGHT", f.cfgBtn, "LEFT", -3, 0)

    f.tfBtn = MicroBtn(header, "5m", 24, 16, function() G.CycleTimeframe() end, "Candle Interval", "1m / 5m / 15m / 30m / 1h per candlestick. GPH & +1h forecast stay identical across timeframes.")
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
    local chart = G.CreateChart(f, { isPopout = true, markerWidth = 16, scaleWidth = 36, dragFrame = f, onDragStop = SavePopoutPos })
    chart:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 3, -3)
    chart:SetPoint("BOTTOMRIGHT", footer, "TOPRIGHT", -3, 3)
    f.chart = chart

    AttachDualResizeGrip(f)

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

local function ToggleRow(parent, label, y, getVal, onToggle, x, colW)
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
    end)
    btn:SetPoint("RIGHT", row, "RIGHT", 0, 0)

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
    hexBox.bg = Fill(hexBox, "BACKGROUND", { 0.024, 0.027, 0.035, 1 })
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
    swatch.bg = Fill(swatch, "BACKGROUND", { 0.024, 0.027, 0.035, 1 })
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

function G.OpenSettings()
    if G.settingsWin then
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

    local controls = {}
    local COL_W = 364
    local LEFT_X = 14
    local RIGHT_X = 402
    local yL, yR = -40, -40

    local function SecL(text)
        local fs = Font(f, 8.5, C.muted, "LEFT")
        fs:SetPoint("TOPLEFT", f, "TOPLEFT", LEFT_X, yL)
        fs:SetText(text)
        yL = yL - 16
    end
    local function AddL(ctrl)
        controls[#controls + 1] = ctrl
        yL = yL - 24
    end
    local function SecR(text)
        local fs = Font(f, 8.5, C.muted, "LEFT")
        fs:SetPoint("TOPLEFT", f, "TOPLEFT", RIGHT_X, yR)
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
    AddL(ToggleRow(f, "Candlestick Mode (OFF = Line)", yL,
        function() return G.db.chartMode == "candles" end,
        function(v) G.SetOption("chartMode", v and "candles" or "line") end, LEFT_X, COL_W))
    AddL(ToggleRow(f, "Fancy Candles", yL,
        function() return G.db.fancyCandles ~= false end,
        function(v) G.SetOption("fancyCandles", v) end, LEFT_X, COL_W))
    AddL(ToggleRow(f, "Hero Shows GPH (OFF = Cumulative Net)", yL,
        function() return G.db.metric == "gph" end,
        function(v) G.SetOption("metric", v and "gph" or "net") end, LEFT_X, COL_W))
    AddL(ToggleRow(f, "Forecast Projection & Confidence Cone", yL,
        function() return G.db.showForecast end,
        function(v) G.SetOption("showForecast", v); G.SetOption("showCone", v) end, LEFT_X, COL_W))
    AddL(ToggleRow(f, "Rolling Popout Window", yL,
        function() return G.db.popoutRollingHour ~= false end,
        function(v) G.SetOption("popoutRollingHour", v) end, LEFT_X, COL_W))
    AddL(SliderRow(f, "Rolling Window (min)", yL, 5, 360, 5,
        function() return G.db.popoutWindowMinutes or 60 end,
        function(v) return v .. "m" end,
        function(v) G.SetOption("popoutWindowMinutes", v) end, LEFT_X, COL_W))
    AddL(SliderRow(f, "Popout Forecast (min)", yL, 5, 180, 5,
        function() return G.db.popoutForecastMinutes or 15 end,
        function(v) return v .. "m" end,
        function(v) G.SetOption("popoutForecastMinutes", v) end, LEFT_X, COL_W))
    AddL(ToggleRow(f, "EMA Trend Line & Volume Bars", yL,
        function() return G.db.showEMA end,
        function(v) G.SetOption("showEMA", v); G.SetOption("showVolume", v) end, LEFT_X, COL_W))

    yL = yL - 6
    SecL("HERO VALUE OVERLAY (TOP-LEFT)")
    AddL(SliderRow(f, "Hero Text Size", yL, 16, 64, 2,
        function() return G.db.heroFontSize end,
        function(v) return v .. "px" end,
        function(v) G.SetOption("heroFontSize", v) end, LEFT_X, COL_W))
    AddL(SliderRow(f, "Hero Padding X", yL, 0, 60, 2,
        function() return G.db.heroPadX end,
        function(v) return v .. "px" end,
        function(v) G.SetOption("heroPadX", v) end, LEFT_X, COL_W))
    AddL(SliderRow(f, "Hero Padding Y", yL, 0, 60, 2,
        function() return G.db.heroPadY end,
        function(v) return v .. "px" end,
        function(v) G.SetOption("heroPadY", v) end, LEFT_X, COL_W))
    AddL(ToggleRow(f, "Show Decimals (e.g. 20.4g vs 20g)", yL,
        function() return G.db.heroDecimals end,
        function(v) G.SetOption("heroDecimals", v) end, LEFT_X, COL_W))

    yL = yL - 6
    SecL("POPOUT SCALE & POSITION (SHIFT + DRAG = 5% STRETCH)")
    AddL(ToggleRow(f, "Lock Popout Position", yL,
        function() return G.db.locked end,
        function(v) G.SetOption("locked", v) end, LEFT_X, COL_W))
    AddL(SliderRow(f, "Uniform Scale", yL, 0.50, 2.50, 0.05,
        function() return G.db.popoutScale end,
        function(v) return math.floor(v * 100 + 0.5) .. "%" end,
        function(v) G.SetOption("popoutScale", v) end, LEFT_X, COL_W))
    AddL(SliderRow(f, "Width Stretch (5% ticks)", yL, 60, 300, 5,
        function() return G.db.popoutWidthPct end,
        function(v) return v .. "%" end,
        function(v) G.SetOption("popoutWidthPct", v) end, LEFT_X, COL_W))
    AddL(SliderRow(f, "Height Stretch (5% ticks)", yL, 60, 300, 5,
        function() return G.db.popoutHeightPct end,
        function(v) return v .. "%" end,
        function(v) G.SetOption("popoutHeightPct", v) end, LEFT_X, COL_W))

    -- Right Column: Accounting & Forecasting + Chart Colors
    SecR("ACCOUNTING & FORECASTING")
    AddR(ToggleRow(f, "Include Loot Bag Value (OFF = Liquid Only)", yR,
        function() return G.db.valuationMode == "combined" end,
        function(v) G.SetOption("valuationMode", v and "combined" or "liquid") end, RIGHT_X, COL_W))
    AddR(ToggleRow(f, "Use Auctionator Prices (-5% AH Cut)", yR,
        function() return G.db.useAuctionator end,
        function(v) G.SetOption("useAuctionator", v) end, RIGHT_X, COL_W))
    AddR(ToggleRow(f, "Auto-Pause on AFK (Auto-Resume)", yR,
        function() return G.db.pauseOnAFK end,
        function(v) G.SetOption("pauseOnAFK", v) end, RIGHT_X, COL_W))
    AddR(ToggleRow(f, "Reset Session on Login", yR,
        function() return G.db.resetOnLogin end,
        function(v) G.SetOption("resetOnLogin", v) end, RIGHT_X, COL_W))
    AddR(ToggleRow(f, "Prompt Reset on Instance Entry", yR,
        function() return G.db.promptInstanceReset end,
        function(v) G.SetOption("promptInstanceReset", v) end, RIGHT_X, COL_W))
    AddR(ToggleRow(f, "Ignore Bank Transfers", yR,
        function() return G.db.ignoreBankTransfers end,
        function(v) G.SetOption("ignoreBankTransfers", v) end, RIGHT_X, COL_W))
    AddR(ToggleRow(f, "Ignore Mail / AH / Trade Transfers", yR,
        function() return G.db.ignoreMailTradeTransfers end,
        function(v) G.SetOption("ignoreMailTradeTransfers", v) end, RIGHT_X, COL_W))
    AddR(ToggleRow(f, "Dampen Jackpot Outliers in Forecast", yR,
        function() return G.db.dampenOutliers end,
        function(v) G.SetOption("dampenOutliers", v) end, RIGHT_X, COL_W))

    yR = yR - 6
    local colorSecY = yR
    SecR("CHART COLORS")
    local resetColorsBtn = MicroBtn(f, "Reset Defaults", 86, 15, function()
        G.ResetChartColors()
    end, "Reset Chart Colors", "Restore all candle and line colors to their factory defaults.")
    resetColorsBtn:SetPoint("TOPRIGHT", f, "TOPLEFT", RIGHT_X + COL_W, colorSecY + 2)
    f.resetColorsBtn = resetColorsBtn

    f.colorRows = {}
    for _, opt in ipairs(G.COLOR_OPTIONS or {}) do
        local crow = ColorRow(f, opt.label, yR, opt.key, RIGHT_X, COL_W)
        f.colorRows[opt.key] = crow
        AddR(crow)
    end

    local lowestY = math.min(yL, yR)
    f._lastRowBottomY = lowestY
    f._footerHeight = 46
    local totalH = math.abs(lowestY) + 56
    f:SetSize(780, totalH)

    local colDiv = Fill(f, "BORDER", C.hairline)
    colDiv:SetPoint("TOPLEFT", f, "TOPLEFT", 390, -38)
    colDiv:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 390, 48)
    colDiv:SetWidth(1)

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
        if G.OpenFull then G.OpenFull() end
    end)
    fullBtn:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -14, 12)

    f.Sync = function()
        for _, c in ipairs(controls) do c.Sync() end
        demoBtn:SetActive(G.demoMode == true)
    end
    f.Sync()
    return f
end

-- Full 16:9 Ledger & History Window
function G.OpenFull()
    if G.fullWin then
        G.fullWin:Show()
        if G.RefreshAll then G.RefreshAll() end
        return G.fullWin
    end
    local f = CreateFrame("Frame", "GreedIsGoodFull", UIParent)
    G.fullWin = f
    f:SetSize(960, 540)
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    f:SetFrameStrata("HIGH")
    if ArchmageX and ArchmageX.MakeToplevel then ArchmageX.MakeToplevel(f) elseif f.SetToplevel then f:SetToplevel(true) end
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(self) self:StartMoving() end)
    f:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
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
    title:SetText("GREED IS GOOD  |  GOLD TELEMETRY")

    local close = MicroBtn(f, "X", 22, 20, function() f:Hide() end)
    close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -12, -10)
    local cfg = MicroBtn(f, "Settings", 64, 20, function() G.OpenSettings() end)
    cfg:SetPoint("RIGHT", close, "LEFT", -6, 0)
    local pop = MicroBtn(f, "Popout", 56, 20, function() G.SetOption("popoutOpen", true) end)
    pop:SetPoint("RIGHT", cfg, "LEFT", -6, 0)
    local demo = MicroBtn(f, "Demo", 48, 20, function() G.SetDemoMode(not G.demoMode) end)
    demo:SetPoint("RIGHT", pop, "LEFT", -6, 0)
    local reset = MicroBtn(f, "New Session", 78, 20, function() G.ResetSession(true) end)
    reset:SetPoint("RIGHT", demo, "LEFT", -6, 0)
    f.demoBtn = demo

    -- Large chart canvas on top
    local chart = G.CreateChart(f, { markerWidth = 18, scaleWidth = 44 })
    chart:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -40)
    chart:SetPoint("TOPRIGHT", f, "TOPRIGHT", -14, -40)
    chart:SetHeight(310)
    f.chart = chart

    -- Bottom split: Left = Interactive Looted Items (Sell/Keep), Right = Session History
    local leftBox = CreateFrame("Frame", nil, f)
    leftBox:SetPoint("TOPLEFT", chart, "BOTTOMLEFT", 0, -10)
    leftBox:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 14, 14)
    leftBox:SetWidth(548)
    leftBox:EnableMouse(true)
    if leftBox.EnableMouseWheel then leftBox:EnableMouseWheel(true) end
    leftBox.bg = Fill(leftBox, "BACKGROUND", C.card); leftBox.bg:SetAllPoints()
    leftBox.border = Border(leftBox, C.hairline)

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

        row.nameText = Font(row, 9, C.text, "LEFT")
        row.nameText:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
        row.nameText:SetWidth(256)

        row.toggleBtn = MicroBtn(row, "SELL", 46, 16, function()
            if row._itemID then G.ToggleItemDisposition(row._itemID) end
        end, "Sell / Keep", "SELL counts this item toward GPH & net gold. Click to switch to KEEP (ignored from gold).")
        row.toggleBtn:SetPoint("RIGHT", row, "RIGHT", -2, 0)

        row.valText = Font(row, 8.5, C.muted, "RIGHT")
        row.valText:SetPoint("RIGHT", row.toggleBtn, "LEFT", -8, 0)
        row.valText:SetWidth(174)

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

    local rightBox = CreateFrame("Frame", nil, f)
    rightBox:SetPoint("TOPRIGHT", chart, "BOTTOMRIGHT", 0, -10)
    rightBox:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -14, 14)
    rightBox:SetWidth(372)
    rightBox.bg = Fill(rightBox, "BACKGROUND", C.card); rightBox.bg:SetAllPoints()
    rightBox.border = Border(rightBox, C.hairline)
    local rt = Font(rightBox, 9.5, C.muted, "LEFT")
    rt:SetPoint("TOPLEFT", rightBox, "TOPLEFT", 10, -8)
    rt:SetText("RECENT SESSIONS")
    f.histLines = {}
    for i = 1, 7 do
        local row = Font(rightBox, 9, C.text, "LEFT")
        row:SetPoint("TOPLEFT", rightBox, "TOPLEFT", 10, -26 - (i - 1) * 19)
        row:SetWidth(352)
        f.histLines[i] = row
    end

    f.Refresh = function()
        chart:Refresh()
        demo:SetActive(G.demoMode == true)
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
                if isKeep then
                    row.nameText:SetTextColor(C.muted[1], C.muted[2], C.muted[3], 1)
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
                            row.nameText:SetTextColor(C.text[1], C.text[2], C.text[3], 1)
                            row.valText:SetTextColor(0.32, 0.86, 0.52, 1)
                            row.valText:SetText(string.format("[%s] %s", d.source or "Vendor", G.FormatGold(d.heldCopper or d.totalCopper or 0, true)))
                        else
                            row.nameText:SetTextColor(C.muted[1], C.muted[2], C.muted[3], 1)
                            row.valText:SetTextColor(C.dim[1], C.dim[2], C.dim[3], 1)
                            row.valText:SetText(string.format("[Sold/Gone] %s", G.FormatGold(d.totalCopper or 0, true)))
                        end
                    else
                        row.nameText:SetTextColor(C.text[1], C.text[2], C.text[3], 1)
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

    f.Refresh()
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

function G.ShowInstanceResetPrompt(instName)
    local f = G.instancePrompt
    if not f then
        f = CreateFrame("Frame", "GreedIsGoodInstancePrompt", UIParent)
        G.instancePrompt = f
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
        f.sub:SetText("Start a fresh gold session for this instance run?")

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
    f._instName = instName or "Instance"
    f.heading:SetText("Entered " .. f._instName)
    local fc = G.ComputeForecast(G.db and G.db.session)
    f.summary:SetText(string.format("Current session: %s  |  %s net",
        G.FormatDuration(fc.activeElapsed or 0), G.FormatGold(fc.net or 0, true)))
    f:Show()
    return f
end

if ArchmageX and type(ArchmageX.OnThemeChange) == "function" then
    ArchmageX:OnThemeChange(G.SyncTheme)
end
