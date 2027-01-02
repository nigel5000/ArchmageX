local _, _AMX = ...; local G = _AMX and _AMX.Module and _AMX.Module("GreedIsGood") or _AMX
local FONT = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
local unpack = unpack or table.unpack
local YZOOM_MIN, YZOOM_MAX, YZOOM_STEP = 0.10, 16.0, 1.18

local C = {
    well      = { 0.018, 0.021, 0.028, 1.00 },
    border    = { 0.145, 0.160, 0.195, 1.00 },
    grid      = { 1.000, 1.000, 1.000, 0.055 },
    zeroLine  = { 0.680, 0.750, 0.860, 0.280 },
    zeroPillBg     = { 0.105, 0.125, 0.165, 0.920 },
    zeroPillBorder = { 0.520, 0.580, 0.680, 0.580 },
    zeroText       = { 0.900, 0.930, 0.980, 1.000 },
    markerBg       = { 0.032, 0.037, 0.048, 0.720 },
    negArea        = { 0.910, 0.129, 0.153, 0.200 },
    nowLine   = { 0.550, 0.600, 0.680, 0.250 },
    axisText  = { 0.540, 0.580, 0.650, 1.00 },
    bull      = { 0.133, 0.773, 0.369, 1.00 },
    bullTop   = { 0.195, 0.885, 0.465, 0.98 },
    bullBot   = { 0.060, 0.490, 0.245, 0.96 },
    bullRim   = { 0.340, 0.970, 0.590, 0.92 },
    bullGlow  = { 0.133, 0.820, 0.410, 0.13 },
    bullWick  = { 0.240, 0.870, 0.480, 0.95 },
    bullVol   = { 0.133, 0.773, 0.369, 0.22 },
    bullVolTop= { 0.160, 0.840, 0.430, 0.26 },
    bullVolBot= { 0.080, 0.480, 0.240, 0.04 },
    bear      = { 0.910, 0.129, 0.153, 1.00 },
    bearTop   = { 0.955, 0.200, 0.235, 0.98 },
    bearBot   = { 0.550, 0.070, 0.100, 0.96 },
    bearRim   = { 1.000, 0.390, 0.420, 0.92 },
    bearGlow  = { 0.940, 0.160, 0.200, 0.14 },
    bearWick  = { 1.000, 0.310, 0.340, 0.95 },
    bearVol   = { 0.910, 0.129, 0.153, 0.22 },
    bearVolTop= { 0.930, 0.170, 0.210, 0.26 },
    bearVolBot= { 0.520, 0.070, 0.100, 0.04 },
    doji      = { 0.450, 0.490, 0.560, 0.90 },
    dojiTop   = { 0.620, 0.675, 0.760, 0.95 },
    dojiBot   = { 0.390, 0.435, 0.510, 0.92 },
    dojiRim   = { 0.720, 0.775, 0.860, 0.90 },
    dojiGlow  = { 0.550, 0.600, 0.700, 0.10 },
    capBull   = { 1.000, 1.000, 1.000, 0.34 },
    capBear   = { 1.000, 1.000, 1.000, 0.28 },
    capDoji   = { 1.000, 1.000, 1.000, 0.22 },
    accent    = { 0.910, 0.129, 0.153, 1.00 },
    accentDim = { 0.910, 0.129, 0.153, 0.16 },
    livePos   = { 0.133, 0.773, 0.369, 1.00 },
    liveNeg   = { 1.000, 0.416, 0.000, 1.00 },
    emaLine   = { 0.878, 0.722, 0.400, 0.85 },
    lineSeries= { 0.133, 0.773, 0.369, 1.00 },
    cone      = { 0.550, 0.640, 0.850, 0.12 },
    forecast  = { 0.740, 0.810, 0.920, 0.85 },
    crosshair = { 0.850, 0.880, 0.940, 0.35 },
    pillBg    = { 0.120, 0.135, 0.165, 0.96 },
    text      = { 0.955, 0.965, 0.980, 1.00 },
    muted     = { 0.590, 0.630, 0.700, 1.00 },
}

local function ApplyThemeAccent()
    local theme = ArchmageX and ArchmageX.GetActiveTheme and ArchmageX:GetActiveTheme()
    if theme and theme.r and theme.g and theme.b then
        C.accent[1], C.accent[2], C.accent[3] = theme.r, theme.g, theme.b
        C.accentDim[1], C.accentDim[2], C.accentDim[3] = theme.r, theme.g, theme.b
    end
end

local function SetRGB(dst, r, g, b, a)
    dst[1], dst[2], dst[3] = r, g, b
    if a ~= nil then dst[4] = a end
end

local function DeriveCandle(r, g, b, flat, top, bot, rim, glow, wick, vol, volTop, volBot, isDoji)
    local topBoost = isDoji and 0.12 or 0.05
    local botScale = isDoji and 0.85 or 0.58
    SetRGB(flat, r, g, b, isDoji and 0.90 or 1.00)
    SetRGB(top, math.min(1, r * 1.12 + topBoost), math.min(1, g * 1.12 + topBoost), math.min(1, b * 1.12 + topBoost), isDoji and 0.95 or 0.98)
    SetRGB(bot, r * botScale, g * botScale, b * botScale, isDoji and 0.92 or 0.96)
    SetRGB(rim, math.min(1, r + (1 - r) * 0.28), math.min(1, g + (1 - g) * 0.28), math.min(1, b + (1 - b) * 0.28), isDoji and 0.90 or 0.92)
    SetRGB(glow, r, g, b, isDoji and 0.10 or 0.13)
    if wick then
        SetRGB(wick, math.min(1, r + (1 - r) * 0.16), math.min(1, g + (1 - g) * 0.16), math.min(1, b + (1 - b) * 0.16), 0.95)
    end
    if vol then
        SetRGB(vol, r, g, b, 0.22)
        SetRGB(volTop, math.min(1, r * 1.06 + 0.02), math.min(1, g * 1.06 + 0.02), math.min(1, b * 1.06 + 0.02), 0.26)
        SetRGB(volBot, r * 0.58, g * 0.58, b * 0.58, 0.04)
    end
end

local function ApplyChartColors()
    if type(G.GetChartColorRGB) ~= "function" then return end
    local r, g, b
    r, g, b = G.GetChartColorRGB("bullCandle")
    DeriveCandle(r, g, b, C.bull, C.bullTop, C.bullBot, C.bullRim, C.bullGlow, C.bullWick, C.bullVol, C.bullVolTop, C.bullVolBot, false)
    r, g, b = G.GetChartColorRGB("bearCandle")
    DeriveCandle(r, g, b, C.bear, C.bearTop, C.bearBot, C.bearRim, C.bearGlow, C.bearWick, C.bearVol, C.bearVolTop, C.bearVolBot, false)
    r, g, b = G.GetChartColorRGB("dojiCandle")
    DeriveCandle(r, g, b, C.doji, C.dojiTop, C.dojiBot, C.dojiRim, C.dojiGlow, nil, nil, nil, nil, true)
    r, g, b = G.GetChartColorRGB("livePos")
    SetRGB(C.livePos, r, g, b, 1.00)
    r, g, b = G.GetChartColorRGB("liveNeg")
    SetRGB(C.liveNeg, r, g, b, 1.00)
    SetRGB(C.negArea, r, g, b, 0.20)
    r, g, b = G.GetChartColorRGB("forecast")
    SetRGB(C.forecast, r, g, b, 0.85)
    SetRGB(C.cone, math.min(1, r * 0.75 + 0.12), math.min(1, g * 0.75 + 0.12), math.min(1, b * 0.75 + 0.12), 0.12)
    r, g, b = G.GetChartColorRGB("emaLine")
    SetRGB(C.emaLine, r, g, b, 0.85)
    r, g, b = G.GetChartColorRGB("lineSeries")
    SetRGB(C.lineSeries, r, g, b, 1.00)
    r, g, b = G.GetChartColorRGB("zeroLine")
    SetRGB(C.zeroLine, r, g, b, 0.28)
    SetRGB(C.zeroPillBorder, r * 0.78, g * 0.78, b * 0.78, 0.58)
end

local function Solid(parent, layer, color, sub)
    local t = parent:CreateTexture(nil, layer or "ARTWORK", nil, sub or 0)
    t:SetColorTexture(color[1], color[2], color[3], color[4] or 1)
    return t
end

local function SetFlatColor(tex, color, alphaOverride)
    if type(CreateColor) == "function" and tex.SetGradient then
        local white = CreateColor(1, 1, 1, 1)
        tex:SetGradient("VERTICAL", white, white)
    elseif tex.SetVertexColor then
        tex:SetVertexColor(1, 1, 1, 1)
    end
    tex:SetColorTexture(color[1], color[2], color[3], alphaOverride or color[4] or 1)
end

local function SetVertGradient(tex, botColor, topColor)
    if type(CreateColor) == "function" and tex.SetGradient then
        tex:SetColorTexture(1, 1, 1, 1)
        tex:SetGradient("VERTICAL",
            CreateColor(botColor[1], botColor[2], botColor[3], botColor[4] or 1),
            CreateColor(topColor[1], topColor[2], topColor[3], topColor[4] or 1))
    else
        tex:SetColorTexture(topColor[1], topColor[2], topColor[3], topColor[4] or 1)
    end
end

local function SetHorizGradient(tex, leftColor, rightColor)
    if type(CreateColor) == "function" and tex.SetGradient then
        tex:SetColorTexture(1, 1, 1, 1)
        tex:SetGradient("HORIZONTAL",
            CreateColor(leftColor[1], leftColor[2], leftColor[3], leftColor[4] or 1),
            CreateColor(rightColor[1], rightColor[2], rightColor[3], rightColor[4] or 1))
    else
        tex:SetColorTexture(leftColor[1], leftColor[2], leftColor[3], math.max(leftColor[4] or 0, rightColor[4] or 0))
    end
end

local HERO_SHADOW_RGB = { 0.012, 0.015, 0.022 }
local HALO_CORNER_SLICES = 4

local function CreateSoftHalo(parent)
    local halo = {
        core = parent:CreateTexture(nil, "ARTWORK", nil, 0),
        left = parent:CreateTexture(nil, "ARTWORK", nil, 0),
        right = parent:CreateTexture(nil, "ARTWORK", nil, 0),
        top = parent:CreateTexture(nil, "ARTWORK", nil, 0),
        bottom = parent:CreateTexture(nil, "ARTWORK", nil, 0),
        corners = { tl = {}, tr = {}, bl = {}, br = {} },
        shown = false,
    }
    for _, key in ipairs({ "tl", "tr", "bl", "br" }) do
        for i = 1, HALO_CORNER_SLICES do
            halo.corners[key][i] = parent:CreateTexture(nil, "ARTWORK", nil, 0)
        end
    end

    function halo:Hide()
        self.shown = false
        self.core:Hide()
        self.left:Hide()
        self.right:Hide()
        self.top:Hide()
        self.bottom:Hide()
        for _, list in pairs(self.corners) do
            for i = 1, #list do list[i]:Hide() end
        end
    end

    function halo:SetRect(relParent, leftX, topY, coreW, coreH, fL, fR, fT, fB, alpha)
        local r, g, b = HERO_SHADOW_RGB[1], HERO_SHADOW_RGB[2], HERO_SHADOW_RGB[3]
        local a = G.Clamp(alpha or 0, 0, 1)
        if a <= 0.001 or coreW < 2 or coreH < 2 then
            self:Hide()
            return
        end
        self.shown = true
        self.leftX, self.topY, self.coreW, self.coreH, self.alpha = leftX, topY, coreW, coreH, a
        local solid = { r, g, b, a }
        local clear = { r, g, b, 0 }

        self.core:ClearAllPoints()
        self.core:SetPoint("TOPLEFT", relParent, "TOPLEFT", leftX, -topY)
        self.core:SetSize(coreW, coreH)
        SetFlatColor(self.core, solid, a)
        self.core:Show()

        if fL > 0 then
            self.left:ClearAllPoints()
            self.left:SetPoint("TOPRIGHT", self.core, "TOPLEFT", 0, 0)
            self.left:SetSize(fL, coreH)
            SetHorizGradient(self.left, clear, solid)
            self.left:Show()
        else
            self.left:Hide()
        end

        if fR > 0 then
            self.right:ClearAllPoints()
            self.right:SetPoint("TOPLEFT", self.core, "TOPRIGHT", 0, 0)
            self.right:SetSize(fR, coreH)
            SetHorizGradient(self.right, solid, clear)
            self.right:Show()
        else
            self.right:Hide()
        end

        if fT > 0 then
            self.top:ClearAllPoints()
            self.top:SetPoint("BOTTOMLEFT", self.core, "TOPLEFT", 0, 0)
            self.top:SetSize(coreW, fT)
            SetVertGradient(self.top, solid, clear)
            self.top:Show()
        else
            self.top:Hide()
        end

        if fB > 0 then
            self.bottom:ClearAllPoints()
            self.bottom:SetPoint("TOPLEFT", self.core, "BOTTOMLEFT", 0, 0)
            self.bottom:SetSize(coreW, fB)
            SetVertGradient(self.bottom, clear, solid)
            self.bottom:Show()
        else
            self.bottom:Hide()
        end

        local function PaintCorner(list, fw, fh, isRight, isTop)
            if fw <= 0 or fh <= 0 then
                for i = 1, #list do list[i]:Hide() end
                return
            end
            local sliceH = fh / HALO_CORNER_SLICES
            for i = 1, HALO_CORNER_SLICES do
                local t = (i - 0.5) / HALO_CORNER_SLICES
                local fade = math.cos(t * math.pi * 0.5)
                local sw = math.max(1, fw * math.sqrt(math.max(0, 1 - t * t)))
                local tex = list[i]
                tex:ClearAllPoints()
                local dy = (i - 1) * sliceH
                if isTop then
                    if isRight then
                        tex:SetPoint("BOTTOMLEFT", self.core, "TOPRIGHT", 0, dy)
                    else
                        tex:SetPoint("BOTTOMRIGHT", self.core, "TOPLEFT", 0, dy)
                    end
                else
                    if isRight then
                        tex:SetPoint("TOPLEFT", self.core, "BOTTOMRIGHT", 0, -dy)
                    else
                        tex:SetPoint("TOPRIGHT", self.core, "BOTTOMLEFT", 0, -dy)
                    end
                end
                tex:SetSize(sw, sliceH + 0.5)
                local inner = { r, g, b, a * fade }
                if isRight then
                    SetHorizGradient(tex, inner, clear)
                else
                    SetHorizGradient(tex, clear, inner)
                end
                tex:Show()
            end
        end

        PaintCorner(self.corners.tl, fL, fT, false, true)
        PaintCorner(self.corners.tr, fR, fT, true, true)
        PaintCorner(self.corners.bl, fL, fB, false, false)
        PaintCorner(self.corners.br, fR, fB, true, false)
    end

    halo:Hide()
    return halo
end

local function MeasureFS(fs, fallbackSize)
    local txt = (fs and fs.GetText and fs:GetText()) or ""
    local w = fs and G.Read(fs.GetStringWidth, fs) or nil
    local h = fs and G.Read(fs.GetStringHeight, fs) or nil
    local sz = fallbackSize or 10
    if not G.Number(w) or w <= 0 then
        w = (#txt > 0) and math.max(8, #txt * sz * 0.56) or 0
    end
    if not G.Number(h) or h <= 0 then
        h = (#txt > 0) and sz or 0
    end
    return w, h
end

local function Label(parent, size, r, g, b, justify)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetFont(FONT, size or 10, "")
    fs:SetJustifyH(justify or "LEFT")
    fs:SetWordWrap(false)
    if fs.SetShadowColor then fs:SetShadowColor(0, 0, 0, 0.95) end
    if fs.SetShadowOffset then fs:SetShadowOffset(1, -1) end
    fs:SetTextColor(r or C.text[1], g or C.text[2], b or C.text[3], 1)
    return fs
end

local function Rect(tex, parent, x, y, w, h)
    tex:ClearAllPoints()
    tex:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", x, y)
    tex:SetSize(math.max(1, w), math.max(1, h))
    if not tex:IsShown() then tex:Show() end
end

local function HidePool(pool, used)
    for i = used + 1, #pool do
        if pool[i] and pool[i]:IsShown() then pool[i]:Hide() end
    end
end

local function GetTex(pool, idx, parent, layer, sub)
    local t = pool[idx]
    if not t then
        t = parent:CreateTexture(nil, layer or "ARTWORK", nil, sub or 0)
        pool[idx] = t
    end
    return t
end

local function GetLine(pool, idx, parent, layer, sub)
    local ln = pool[idx]
    if not ln then
        if type(parent.CreateLine) == "function" then
            ln = parent:CreateLine(nil, layer or "ARTWORK", nil, sub or 1)
        else
            -- Fallback for minimal test mocks without CreateLine
            ln = parent:CreateTexture(nil, layer or "ARTWORK", nil, sub or 1)
            ln._isTexFallback = true
        end
        pool[idx] = ln
    end
    return ln
end

local function DrawSegment(ln, parent, x1, y1, x2, y2, thickness, r, g, b, a)
    if x1 == x2 and y1 == y2 then
        if ln:IsShown() then ln:Hide() end
        return
    end
    if ln._isTexFallback then
        local minX, minY = math.min(x1, x2), math.min(y1, y2)
        local w, h = math.max(thickness or 1.5, math.abs(x2 - x1)), math.max(thickness or 1.5, math.abs(y2 - y1))
        ln:SetColorTexture(r, g, b, a or 1)
        Rect(ln, parent, minX, minY, w, h)
        return
    end
    ln:SetColorTexture(r, g, b, a or 1)
    ln:SetThickness(thickness or 1.6)
    ln:SetStartPoint("BOTTOMLEFT", parent, x1, y1)
    ln:SetEndPoint("BOTTOMLEFT", parent, x2, y2)
    if not ln:IsShown() then ln:Show() end
end

local NICE_STEPS = {
    100,       -- 1s
    200,       -- 2s
    500,       -- 5s
    1000,      -- 10s
    2000,      -- 20s
    5000,      -- 50s
    10000,     -- 1g
    20000,     -- 2g
    50000,     -- 5g
    100000,    -- 10g
    200000,    -- 20g
    250000,    -- 25g
    500000,    -- 50g
    1000000,   -- 100g
    2000000,   -- 200g
    2500000,   -- 250g
    5000000,   -- 500g
    10000000,  -- 1k
    20000000,  -- 2k
    50000000,  -- 5k
    100000000, -- 10k
}

function G.PickNiceTickStep(span, plotH)
    local h = math.max(1, plotH or 100)
    local minPx = math.max(20, math.min(44, h / 5.5))
    local minStep = (math.max(1, span or 1) / h) * minPx
    for i = 1, #NICE_STEPS do
        if NICE_STEPS[i] >= minStep then
            return NICE_STEPS[i]
        end
    end
    local mag = 10 ^ math.floor(math.log10(minStep))
    local norm = minStep / mag
    if norm <= 1 then return mag
    elseif norm <= 2 then return 2 * mag
    elseif norm <= 2.5 then return 2.5 * mag
    elseif norm <= 5 then return 5 * mag
    else return 10 * mag end
end

function G.GetMinorSubdivisions(step, span, plotH)
    if not step or step <= 0 then return 1 end
    local v = step
    while v >= 10 do v = v / 10 end
    local m = math.floor(v * 10 + 0.5) / 10
    local pref = (m == 2) and 4 or 5
    local h = math.max(1, plotH or 100)
    local s = math.max(1, span or 1)
    if ((step / pref) / s) * h >= 4 then
        return pref
    end
    if ((step / 2) / s) * h >= 4 then
        return 2
    end
    return 1
end

local function ComputeEMA(values, period)
    local out = {}
    local n = #values
    if n == 0 then return out end
    local k = 2 / (period + 1)
    local prev = values[1]
    out[1] = prev
    for i = 2, n do
        prev = values[i] * k + prev * (1 - k)
        out[i] = prev
    end
    return out
end

local function CalcCandleBodyW(slotW, maxW)
    local gap = (slotW >= 8) and 1.5 or 1
    local w = math.floor(slotW - gap + 0.001)
    if maxW then w = math.min(w, math.floor(maxW)) end
    if w >= 3 and (w % 2) == 0 then w = w - 1 end
    return math.max(2, w)
end

local function ClipSegment(x1, y1, x2, y2, minX, minY, maxX, maxY)
    local dx, dy = x2 - x1, y2 - y1
    local t0, t1 = 0, 1
    local function ClipEdge(p, q)
        if math.abs(p) < 1e-6 then
            return q >= 0
        end
        local r = q / p
        if p < 0 then
            if r > t1 then return false end
            if r > t0 then t0 = r end
        else
            if r < t0 then return false end
            if r < t1 then t1 = r end
        end
        return true
    end
    if not ClipEdge(-dx, x1 - minX) then return nil end
    if not ClipEdge(dx, maxX - x1) then return nil end
    if not ClipEdge(-dy, y1 - minY) then return nil end
    if not ClipEdge(dy, maxY - y1) then return nil end
    return x1 + t0 * dx, y1 + t0 * dy, x1 + t1 * dx, y1 + t1 * dy
end

function G.CreateChart(parent, opts)
    opts = opts or {}
    ApplyThemeAccent()
    ApplyChartColors()

    local chart = CreateFrame("Frame", nil, parent)
    chart.opts = opts
    chart._yZoom = 1.0
    chart:EnableMouse(true)
    if chart.EnableMouseWheel then chart:EnableMouseWheel(true) end
    chart.bg = Solid(chart, "BACKGROUND", C.well)
    chart.bg:SetAllPoints()

    -- Crisp 1px inner border around plot
    chart.borderTop = Solid(chart, "BORDER", C.border)
    chart.borderTop:SetPoint("TOPLEFT", chart, "TOPLEFT", 0, 0)
    chart.borderTop:SetPoint("TOPRIGHT", chart, "TOPRIGHT", 0, 0)
    chart.borderTop:SetHeight(1)
    chart.borderBot = Solid(chart, "BORDER", C.border)
    chart.borderBot:SetPoint("BOTTOMLEFT", chart, "BOTTOMLEFT", 0, 0)
    chart.borderBot:SetPoint("BOTTOMRIGHT", chart, "BOTTOMRIGHT", 0, 0)
    chart.borderBot:SetHeight(1)
    chart.borderL = Solid(chart, "BORDER", C.border)
    chart.borderL:SetPoint("TOPLEFT", chart, "TOPLEFT", 0, 0)
    chart.borderL:SetPoint("BOTTOMLEFT", chart, "BOTTOMLEFT", 0, 0)
    chart.borderL:SetWidth(1)
    chart.borderR = Solid(chart, "BORDER", C.border)
    chart.borderR:SetPoint("TOPRIGHT", chart, "TOPRIGHT", 0, 0)
    chart.borderR:SetPoint("BOTTOMRIGHT", chart, "BOTTOMRIGHT", 0, 0)
    chart.borderR:SetWidth(1)

    -- Double vertical right axis:
    --   Inner Marker Rail (markerW): Ultra-slim textless chevron or block pointers (Live & Forecast)
    --   Outer Graduated Scale Rail (scaleW): Unobstructed fixed-interval labels + minor ticks
    local markerW = opts.markerWidth or 9
    local scaleW = opts.scaleWidth or 36
    local axisW = markerW + scaleW
    local plot = CreateFrame("Frame", nil, chart)
    plot:SetPoint("TOPLEFT", chart, "TOPLEFT", 2, -2)
    plot:SetPoint("BOTTOMRIGHT", chart, "BOTTOMRIGHT", -axisW, 2)
    plot:EnableMouse(true)
    if plot.EnableMouseWheel then plot:EnableMouseWheel(true) end
    if plot.SetClipsChildren then plot:SetClipsChildren(true) end
    if opts.dragFrame then
        plot:RegisterForDrag("LeftButton")
        plot:SetScript("OnDragStart", function()
            if G.db and G.db.locked then return end
            opts.dragFrame:StartMoving()
        end)
        plot:SetScript("OnDragStop", function()
            opts.dragFrame:StopMovingOrSizing()
            if opts.onDragStop then opts.onDragStop(opts.dragFrame) end
        end)
    end
    chart.plot = plot
    chart.markerWidth = markerW
    chart.scaleWidth = scaleW
    chart.axisWidth = axisW

    -- Dual axis separator hairlines & subtle tinted Marker Rail backing
    chart.axisSep1 = Solid(chart, "BORDER", { 1, 1, 1, 0.10 })
    chart.axisSep1:SetPoint("TOPLEFT", plot, "TOPRIGHT", 0, 0)
    chart.axisSep1:SetPoint("BOTTOMLEFT", plot, "BOTTOMRIGHT", 0, 0)
    chart.axisSep1:SetWidth(1)
    chart.axisSep = chart.axisSep1

    chart.axisSep2 = Solid(chart, "BORDER", { 1, 1, 1, 0.10 })
    chart.axisSep2:SetPoint("TOPRIGHT", chart, "TOPRIGHT", -scaleW, -2)
    chart.axisSep2:SetPoint("BOTTOMRIGHT", chart, "BOTTOMRIGHT", -scaleW, 2)
    chart.axisSep2:SetWidth(1)

    chart.markerBg = Solid(chart, "BACKGROUND", C.markerBg, 1)
    chart.markerBg:SetPoint("TOPLEFT", plot, "TOPRIGHT", 1, 0)
    chart.markerBg:SetPoint("BOTTOMRIGHT", chart.axisSep2, "BOTTOMLEFT", 0, 0)

    -- Pooled draw layers
    chart.gridLines = {}
    chart.axisTicks = {}
    chart.minorTicks = {}
    chart.axisLabels = {}
    chart.volBars = {}
    chart.areaStrips = {}
    chart.candleGlows = {}
    chart.wicks = {}
    chart.candleRims = {}
    chart.bodies = {}
    chart.candleCaps = {}
    chart.glowLines = {}
    chart.mainLines = {}
    chart.emaLines = {}
    chart.coneStrips = {}
    chart.forecastLines = {}
    chart.athDashes = {}
    chart.levelLines = {}
    chart.levelLabels = {}
    chart.xLabels = {}

    chart.startLine = Solid(plot, "ARTWORK", { 0.680, 0.750, 0.860, 0.240 }, 0)
    chart.startLine:Hide()

    chart.zeroLine = Solid(plot, "ARTWORK", C.zeroLine, 1)
    chart.zeroLine:Hide()
    chart.zeroNotch = Solid(chart, "OVERLAY", C.zeroPillBorder, 2)
    chart.zeroNotch:SetSize(6, 1)
    chart.zeroNotch:Hide()
    chart.nowLine = Solid(plot, "ARTWORK", C.nowLine, 0)
    chart.nowLine:Hide()
    chart.liveGuide = Solid(plot, "ARTWORK", { C.accent[1], C.accent[2], C.accent[3], 0.48 }, 1)
    chart.liveGuide:Hide()
    chart.liveDot = Solid(plot, "OVERLAY", { 1, 1, 1, 1 }, 3)
    chart.liveDot:SetSize(4, 4)
    chart.liveDot:Hide()

    -- Dedicated subtle 0g reference badge in Outer Graduated Scale Rail (clear of 6px ruler ticks)
    local zeroPill = CreateFrame("Frame", nil, chart)
    zeroPill:SetSize(math.max(20, scaleW - 8), 13)
    if zeroPill.SetFrameLevel and chart.GetFrameLevel then
        zeroPill:SetFrameLevel((chart:GetFrameLevel() or 1) + 2)
    end
    zeroPill.bg = Solid(zeroPill, "BACKGROUND", C.zeroPillBg)
    zeroPill.bg:SetAllPoints()
    local zpT = Solid(zeroPill, "BORDER", C.zeroPillBorder); zpT:SetPoint("TOPLEFT"); zpT:SetPoint("TOPRIGHT"); zpT:SetHeight(1)
    local zpB = Solid(zeroPill, "BORDER", C.zeroPillBorder); zpB:SetPoint("BOTTOMLEFT"); zpB:SetPoint("BOTTOMRIGHT"); zpB:SetHeight(1)
    local zpL = Solid(zeroPill, "BORDER", C.zeroPillBorder); zpL:SetPoint("TOPLEFT"); zpL:SetPoint("BOTTOMLEFT"); zpL:SetWidth(1)
    local zpR = Solid(zeroPill, "BORDER", C.zeroPillBorder); zpR:SetPoint("TOPRIGHT"); zpR:SetPoint("BOTTOMRIGHT"); zpR:SetWidth(1)
    zeroPill.borders = { zpT, zpB, zpL, zpR }
    zeroPill.text = Label(zeroPill, 8.5, C.zeroText[1], C.zeroText[2], C.zeroText[3], "RIGHT")
    zeroPill.text:SetPoint("LEFT", zeroPill, "LEFT", 2, 0)
    zeroPill.text:SetPoint("RIGHT", zeroPill, "RIGHT", -3, 0)
    zeroPill.text:SetText("0g")
    zeroPill:Hide()
    chart.zeroPill = zeroPill

    -- Pure right-pointing chevron (ARROW) or solid cube (BLOCK) markers in ultra-slim Inner Marker Rail
    local function CreateAxisMarker(w, h, blockSize, levelOff, color)
        local m = CreateFrame("Frame", nil, chart)
        m:SetSize(w, h)
        if m.SetFrameLevel and chart.GetFrameLevel then
            m:SetFrameLevel((chart:GetFrameLevel() or 1) + levelOff)
        end
        local slices = {}
        for i = 1, w do
            local sh = math.max(1, h - (i - 1) * 2)
            local sl = Solid(m, "OVERLAY", color, 2)
            sl:SetSize(1, sh)
            sl:SetPoint("RIGHT", m, "RIGHT", -(w - i), 0)
            slices[i] = sl
        end
        m.slices = slices
        m.tip1 = slices[1]
        m.block = Solid(m, "OVERLAY", color, 2)
        m.block:SetSize(blockSize, blockSize)
        m.block:SetPoint("CENTER", m, "CENTER", 0, 0)
        m.block:Hide()
        m._style = "arrow"
        function m:SetStyle(style)
            local isBlock = (style == "block")
            self._style = isBlock and "block" or "arrow"
            for i = 1, #self.slices do
                self.slices[i]:SetShown(not isBlock)
            end
            self.block:SetShown(isBlock)
        end
        function m:SetColor(r, g, b, a)
            a = a or 1
            for i = 1, #self.slices do
                self.slices[i]:SetColorTexture(r, g, b, a)
            end
            self.block:SetColorTexture(r, g, b, a)
        end
        m:Hide()
        return m
    end

    chart.liveMarker = CreateAxisMarker(5, 9, 5, 5, C.accent)
    chart.fcMarker = CreateAxisMarker(4, 7, 4, 3, C.forecast)

    -- Subtle feathered dark shadow scrim behind top-left Hero Value overlay (above candles, below hero text)
    local heroShadow = CreateFrame("Frame", nil, plot)
    heroShadow:SetAllPoints()
    if heroShadow.EnableMouse then heroShadow:EnableMouse(false) end
    if heroShadow.SetFrameLevel and plot.GetFrameLevel then
        heroShadow:SetFrameLevel((plot:GetFrameLevel() or 1) + 3)
    end
    heroShadow.mainHalo = CreateSoftHalo(heroShadow)
    heroShadow.subHalo = CreateSoftHalo(heroShadow)
    heroShadow._coreAlpha = 0
    chart.heroShadow = heroShadow

    -- Huge top-left Hero Value overlay (customizable text size & padding)
    local heroLayer = CreateFrame("Frame", nil, plot)
    heroLayer:SetAllPoints()
    if heroLayer.SetFrameLevel and plot.GetFrameLevel then
        heroLayer:SetFrameLevel((plot:GetFrameLevel() or 1) + 4)
    end
    chart.heroLayer = heroLayer
    chart.heroText = Label(heroLayer, 32, C.text[1], C.text[2], C.text[3], "LEFT")
    chart.heroUnit = Label(heroLayer, 10, C.muted[1], C.muted[2], C.muted[3], "LEFT")
    chart.heroSub = Label(heroLayer, 9, C.muted[1], C.muted[2], C.muted[3], "LEFT")
    chart.heroText:SetText("0g")
    chart.heroUnit:SetText("/hr")
    chart.heroSub:SetText("")

    -- Hover crosshair & OHLC readout strip
    chart.crossV = Solid(heroLayer, "OVERLAY", C.crosshair, 5)
    chart.crossV:Hide()
    chart.crossH = Solid(heroLayer, "OVERLAY", C.crosshair, 5)
    chart.crossH:Hide()
    chart.ohlcStrip = Label(heroLayer, 8.5, C.text[1], C.text[2], C.text[3], "RIGHT")
    chart.ohlcStrip:SetPoint("TOPRIGHT", plot, "TOPRIGHT", -4, -3)
    chart.ohlcStrip:Hide()

    chart.athTag = Label(heroLayer, 8, 0.96, 0.84, 0.44, "RIGHT")
    chart.athTag:Hide()

    -- Playback cursor, future-dimming veil, and pooled floating event popups
    chart.pbVeil = Solid(heroLayer, "BACKGROUND", { 0.016, 0.019, 0.026, 0.56 }, 0)
    chart.pbVeil:Hide()
    chart.pbCursor = Solid(heroLayer, "OVERLAY", { C.accent[1], C.accent[2], C.accent[3], 0.95 }, 6)
    chart.pbCursor:Hide()
    chart.pbCapTop = Solid(heroLayer, "OVERLAY", { C.accent[1], C.accent[2], C.accent[3], 1.0 }, 6)
    chart.pbCapTop:SetSize(6, 2)
    chart.pbCapTop:Hide()
    chart.pbCapBot = Solid(heroLayer, "OVERLAY", { C.accent[1], C.accent[2], C.accent[3], 1.0 }, 6)
    chart.pbCapBot:SetSize(6, 2)
    chart.pbCapBot:Hide()

    local MAX_POPUPS = 18
    local POPUP_LIFE = 1.65
    local POPUP_GOLD = { 1.00, 0.84, 0.25, 1.0 }
    chart.pbPopups = {}
    chart._pbPopupCursor = 0
    for i = 1, MAX_POPUPS do
        local p = CreateFrame("Frame", nil, heroLayer)
        p:SetSize(56, 40)
        if p.SetFrameLevel and heroLayer.GetFrameLevel then
            p:SetFrameLevel((heroLayer:GetFrameLevel() or 1) + 4)
        end
        local iconRim = Solid(p, "BACKGROUND", { 0.96, 0.80, 0.28, 0.85 }, 0)
        iconRim:SetSize(26, 26)
        iconRim:SetPoint("TOP", p, "TOP", 0, 1)
        local iconBg = Solid(p, "BACKGROUND", { 0.04, 0.05, 0.07, 0.92 }, 1)
        iconBg:SetSize(24, 24)
        iconBg:SetPoint("CENTER", iconRim, "CENTER", 0, 0)
        local icon = p:CreateTexture(nil, "ARTWORK")
        icon:SetSize(22, 22)
        icon:SetPoint("CENTER", iconBg, "CENTER", 0, 0)
        if icon.SetTexCoord then icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
        local valText = p:CreateFontString(nil, "OVERLAY")
        valText:SetFont(FONT, 9.5, "OUTLINE")
        valText:SetJustifyH("CENTER")
        valText:SetWordWrap(false)
        valText:SetPoint("TOP", iconBg, "BOTTOM", 0, -2)
        valText:SetTextColor(POPUP_GOLD[1], POPUP_GOLD[2], POPUP_GOLD[3], POPUP_GOLD[4])
        p.iconBg = iconBg
        p.iconRim = iconRim
        p.icon = icon
        p.valText = valText
        p._active = false
        p:Hide()
        chart.pbPopups[i] = p
    end

    function chart:MapTimeToX(t, isRawNW, candleIdx, candleFrac)
        local geom = self.lastGeom
        if not geom then return 4 end
        local dataW = math.max(4, geom.dataW or 100)
        local minX, maxX = 2, math.max(2, dataW - 2)
        if geom.mode == "line" then
            if geom.isNetWorth or isRawNW then
                local spanT = math.max(1, geom.nwSpanT or 1)
                return G.Clamp(((t - (geom.nwMinT or 0)) / spanT) * dataW, minX, maxX)
            end
            return G.Clamp((t / math.max(1, geom.maxT or 1)) * dataW, minX, maxX)
        end
        local candles = self.lastCandles or {}
        local startIdx = geom.startIdx or 1
        local visCount = geom.visCount or 0
        local slotW = geom.slotW or 12
        local tf = math.max(1, geom.tf or 60)
        if visCount <= 0 then return minX end
        if isRawNW and G.Number(candleIdx) then
            local visIdx = candleIdx - startIdx + 1
            if visIdx < 1 then return minX end
            if visIdx > visCount then return G.Clamp(visCount * slotW, minX, maxX) end
            local f = G.Clamp(candleFrac or 0, 0, 1)
            return G.Clamp(((visIdx - 1) + f) * slotW, minX, maxX)
        end
        local firstC = candles[startIdx]
        local lastC = candles[startIdx + visCount - 1]
        if not firstC or not lastC then return minX end
        if t <= (firstC.t or 0) then return minX end
        if t >= ((lastC.t or 0) + tf) then
            return G.Clamp(visCount * slotW, minX, maxX)
        end
        for idx = 1, visCount do
            local c = candles[startIdx + idx - 1]
            local ct = c and c.t or 0
            if t >= ct and t <= (ct + tf) then
                local frac = (t - ct) / tf
                return G.Clamp(((idx - 1) + frac) * slotW, minX, maxX)
            elseif t < ct then
                return G.Clamp((idx - 1) * slotW, minX, maxX)
            end
        end
        return G.Clamp(visCount * slotW, minX, maxX)
    end

    function chart:ClearPlaybackPopups()
        for i = 1, #self.pbPopups do
            local p = self.pbPopups[i]
            p._active = false
            p._age = 0
            p:Hide()
        end
    end

    function chart:SpawnPlaybackPopup(ev, cursorX)
        local db = G.db or G.EnsureDB()
        if db.playbackPopups == false or not ev then return nil end
        local geom = self.lastGeom
        local pw = (geom and geom.pw) or G.Read(plot.GetWidth, plot) or 300
        local ph = (geom and geom.ph) or G.Read(plot.GetHeight, plot) or 180
        local padBot = (geom and geom.padBot) or 8

        local slot = nil
        for i = 1, #self.pbPopups do
            if not self.pbPopups[i]._active then
                slot = self.pbPopups[i]
                break
            end
        end
        if not slot then
            self._pbPopupCursor = (self._pbPopupCursor % #self.pbPopups) + 1
            slot = self.pbPopups[self._pbPopupCursor]
        end

        local seq = (self._pbPopupSeq or 0) + 1
        self._pbPopupSeq = seq
        local jitterX = ((seq % 3) - 1) * 7
        local startX = G.Clamp((cursorX or (pw * 0.5)) + jitterX, 28, math.max(28, pw - 28))
        local startY = G.Clamp(padBot + 22 + (seq % 2) * 6, 22, math.max(22, ph - 26))
        local driftX = -(32 + (seq % 4) * 6)
        local riseY = 56 + (seq % 3) * 10

        local iconTex = ev.icon or (G.PLAYBACK_ICONS and G.PLAYBACK_ICONS[ev.kind]) or 134400
        slot.icon:SetTexture(iconTex)
        slot.valText:SetText(G.FormatPlaybackGold(ev.delta))
        slot.valText:SetTextColor(POPUP_GOLD[1], POPUP_GOLD[2], POPUP_GOLD[3], POPUP_GOLD[4])
        slot._active = true
        slot._age = 0
        slot._life = POPUP_LIFE
        slot._startX = startX
        slot._startY = startY
        slot._driftX = driftX
        slot._riseY = riseY
        slot._x = startX
        slot._y = startY
        slot._kind = ev.kind
        slot._delta = ev.delta
        slot:ClearAllPoints()
        slot:SetPoint("CENTER", plot, "BOTTOMLEFT", startX, startY)
        if slot.SetAlpha then slot:SetAlpha(1.0) end
        slot:Show()
        return slot
    end

    function chart:UpdatePlaybackPopups(dt)
        local step = G.Number(dt) and dt or 0
        local geom = self.lastGeom
        local pw = (geom and geom.pw) or G.Read(plot.GetWidth, plot) or 300
        local ph = (geom and geom.ph) or G.Read(plot.GetHeight, plot) or 180
        local active = 0
        for i = 1, #self.pbPopups do
            local p = self.pbPopups[i]
            if p._active then
                p._age = (p._age or 0) + step
                local life = p._life or POPUP_LIFE
                if p._age >= life then
                    p._active = false
                    p:Hide()
                else
                    active = active + 1
                    local u = G.Clamp(p._age / life, 0, 1)
                    local easeOut = 1 - (1 - u) * (1 - u)
                    local x = G.Clamp(p._startX + p._driftX * u, 28, math.max(28, pw - 28))
                    local y = G.Clamp(p._startY + p._riseY * easeOut, 22, math.max(22, ph - 22))
                    p._x = x
                    p._y = y
                    p:ClearAllPoints()
                    p:SetPoint("CENTER", plot, "BOTTOMLEFT", x, y)
                    if p.SetAlpha then
                        local alpha = 1.0
                        if u < 0.08 then
                            alpha = u / 0.08
                        elseif u > 0.68 then
                            alpha = (1 - u) / 0.32
                        end
                        p:SetAlpha(G.Clamp(alpha, 0, 1))
                    end
                end
            end
        end
        return active
    end

    local function ApplyPlaybackOverlay(self)
        local st = self._pbState
        if not st or not st.active then
            self.pbVeil:Hide()
            self.pbCursor:Hide()
            self.pbCapTop:Hide()
            self.pbCapBot:Hide()
            return
        end
        local geom = self.lastGeom
        if not geom then return end
        local cx = math.floor(self:MapTimeToX(st.chartT or 0, st.isRawNW, st.candleIdx, st.candleFrac) + 0.5)
        st.cursorX = cx
        self.pbVeil:Hide()
        self.pbCursor:SetColorTexture(C.accent[1], C.accent[2], C.accent[3], 0.95)
        self.pbCapTop:SetColorTexture(C.accent[1], C.accent[2], C.accent[3], 1.0)
        self.pbCapBot:SetColorTexture(C.accent[1], C.accent[2], C.accent[3], 1.0)
        Rect(self.pbCursor, plot, cx, 0, 2, geom.ph)
        Rect(self.pbCapTop, plot, cx - 2, geom.ph - 2, 6, 2)
        Rect(self.pbCapBot, plot, cx - 2, 0, 6, 2)
        local db = G.db or G.EnsureDB()
        if G.Number(st.value) then
            self.heroText:SetText(G.FormatHeroValue(st.value, db.heroDecimals == true))
            if st.isRawNW then
                self.heroUnit:SetText("replay")
                self.heroUnit:SetTextColor(C.accent[1], C.accent[2], C.accent[3], 1)
            else
                self.heroUnit:SetText("net (replay)")
                self.heroUnit:SetTextColor(C.accent[1], C.accent[2], C.accent[3], 1)
            end
            if self.UpdateHeroShadow then self:UpdateHeroShadow() end
        end
    end

    function chart:SetPlaybackState(state)
        local wasActive = self._pbState and self._pbState.active
        self._pbState = state
        if not state or not state.active then
            self._pbCachedNW = nil
            self._pbDrawnCount = nil
            self._pbMaxT = nil
            self.pbVeil:Hide()
            self.pbCursor:Hide()
            self.pbCapTop:Hide()
            self.pbCapBot:Hide()
            if wasActive and self.Refresh then
                self:Refresh()
            end
            return
        end
        if not wasActive and self.opts and self.opts.mode == "networth" and self.lastNetWorth then
            self._pbCachedNW = self.lastNetWorth
        end
        if self.Refresh then
            self:Refresh()
        else
            ApplyPlaybackOverlay(self)
        end
    end

    -- Auto-hiding clickable Y-axis zoom badge (visible only when yZoom ~= 1.0)
    local zbParent = opts.zoomBadgeParent or heroLayer
    local zoomBadge = CreateFrame("Button", nil, zbParent)
    if opts.zoomBadgeParent then
        zoomBadge:SetSize(36, 13)
        if opts.zoomBadgeAnchor then
            zoomBadge:SetPoint("RIGHT", opts.zoomBadgeAnchor, "LEFT", -6, 0)
        else
            zoomBadge:SetPoint("RIGHT", zbParent, "RIGHT", -18, 0)
        end
    else
        zoomBadge:SetSize(36, 14)
        zoomBadge:SetPoint("BOTTOMRIGHT", plot, "BOTTOMRIGHT", -4, (opts.mode == "networth") and 20 or 4)
    end
    if zoomBadge.SetFrameLevel and zbParent.GetFrameLevel then
        zoomBadge:SetFrameLevel((zbParent:GetFrameLevel() or 1) + 2)
    end
    zoomBadge:EnableMouse(true)
    if zoomBadge.EnableMouseWheel then zoomBadge:EnableMouseWheel(true) end
    zoomBadge.bg = Solid(zoomBadge, "BACKGROUND", C.pillBg)
    zoomBadge.bg:SetAllPoints()
    local zbT = Solid(zoomBadge, "BORDER", C.border); zbT:SetPoint("TOPLEFT"); zbT:SetPoint("TOPRIGHT"); zbT:SetHeight(1)
    local zbB = Solid(zoomBadge, "BORDER", C.border); zbB:SetPoint("BOTTOMLEFT"); zbB:SetPoint("BOTTOMRIGHT"); zbB:SetHeight(1)
    local zbL = Solid(zoomBadge, "BORDER", C.border); zbL:SetPoint("TOPLEFT"); zbL:SetPoint("BOTTOMLEFT"); zbL:SetWidth(1)
    local zbR = Solid(zoomBadge, "BORDER", C.border); zbR:SetPoint("TOPRIGHT"); zbR:SetPoint("BOTTOMRIGHT"); zbR:SetWidth(1)
    zoomBadge.borders = { zbT, zbB, zbL, zbR }
    zoomBadge.text = Label(zoomBadge, 8, C.text[1], C.text[2], C.text[3], "CENTER")
    zoomBadge.text:SetAllPoints()
    zoomBadge:Hide()
    chart.zoomBadge = zoomBadge

    function chart:GetZoomY()
        local key = self.opts and self.opts.zoomKey
        local val = (key and G.db and G.Number(G.db[key])) and G.db[key] or self._yZoom or 1.0
        return G.Clamp(val, YZOOM_MIN, YZOOM_MAX)
    end

    function chart:SetZoomY(val)
        local z = G.Clamp(G.Number(val) and val or 1.0, YZOOM_MIN, YZOOM_MAX)
        if math.abs(z - 1.0) < 0.01 then z = 1.0 end
        self._yZoom = z
        local key = self.opts and self.opts.zoomKey
        if key and G.db then G.db[key] = z end
        if self.Refresh then self:Refresh() end
        return z
    end

    function chart:ZoomY(delta)
        if not G.Number(delta) or delta == 0 then return self:GetZoomY() end
        local cur = self:GetZoomY()
        local nextZ = (delta > 0) and (cur * (YZOOM_STEP ^ delta)) or (cur / (YZOOM_STEP ^ (-delta)))
        if (cur < 1.0 and nextZ >= 0.94 and nextZ <= 1.06)
            or (cur > 1.0 and nextZ >= 0.94 and nextZ <= 1.06)
            or math.abs(nextZ - 1.0) < 0.04 then
            nextZ = 1.0
        end
        return self:SetZoomY(nextZ)
    end

    function chart:ResetZoomY()
        return self:SetZoomY(1.0)
    end

    chart:SetScript("OnMouseWheel", function(_, delta) chart:ZoomY(delta) end)
    plot:SetScript("OnMouseWheel", function(_, delta) chart:ZoomY(delta) end)
    plot:SetScript("OnMouseUp", function(_, btn)
        if btn == "MiddleButton" then chart:ResetZoomY() end
    end)
    zoomBadge:SetScript("OnMouseWheel", function(_, delta) chart:ZoomY(delta) end)
    zoomBadge:SetScript("OnClick", function() chart:ResetZoomY() end)
    zoomBadge:SetScript("OnEnter", function(self)
        for _, bTex in ipairs(self.borders) do bTex:SetColorTexture(C.accent[1], C.accent[2], C.accent[3], 1) end
        if GameTooltip then
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText("Vertical Zoom: " .. (self.text:GetText() or "1.0x"), 1, 1, 1)
            GameTooltip:AddLine("Scroll to zoom Y-axis. Click or middle-click chart to reset to Auto (1.0x).", 0.72, 0.76, 0.82, true)
            GameTooltip:Show()
        end
    end)
    zoomBadge:SetScript("OnLeave", function(self)
        for _, bTex in ipairs(self.borders) do bTex:SetColorTexture(C.border[1], C.border[2], C.border[3], C.border[4]) end
        if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)

    chart.lastCandles = {}
    chart.lastGeom = nil

    function chart:UpdateHeroShadow()
        local db = G.db or G.EnsureDB()
        local hs = self.heroShadow
        if not hs then return end
        local enabled = (db.heroShadow ~= false)
        if not enabled then
            hs:Hide()
            hs.mainHalo:Hide()
            hs.subHalo:Hide()
            hs._coreAlpha = 0
            for _, fs in ipairs({ self.heroText, self.heroUnit, self.heroSub }) do
                if fs then
                    if fs.SetShadowColor then fs:SetShadowColor(0, 0, 0, 0.95) end
                    if fs.SetShadowOffset then fs:SetShadowOffset(1, -1) end
                end
            end
            return
        end

        local strength = G.Clamp((db.heroShadowStrength or 55) / 100, 0.10, 1.0)
        local coreA = strength * 0.85
        hs._coreAlpha = coreA
        hs:Show()

        local textShadowA = math.min(1, 0.55 + strength * 0.45)
        local heroOff = (strength >= 0.50) and 2 or 1
        if self.heroText then
            if self.heroText.SetShadowColor then self.heroText:SetShadowColor(0, 0, 0, textShadowA) end
            if self.heroText.SetShadowOffset then self.heroText:SetShadowOffset(heroOff, -heroOff) end
        end
        for _, fs in ipairs({ self.heroUnit, self.heroSub }) do
            if fs then
                if fs.SetShadowColor then fs:SetShadowColor(0, 0, 0, textShadowA) end
                if fs.SetShadowOffset then fs:SetShadowOffset(1, -1) end
            end
        end

        local size = db.heroFontSize or 32
        local padX = db.heroPadX or 10
        local padY = db.heroPadY or 8
        local unitSize = math.max(9, math.floor(size * 0.34 + 0.5))
        local subGap = math.max(6, math.floor(size * 0.22 + 0.5))

        local valW, valH = MeasureFS(self.heroText, size)
        local unitW = MeasureFS(self.heroUnit, unitSize)
        local mainW = valW + ((unitW > 0) and (3 + unitW) or 0)
        local mainH = math.max(size * 0.82, valH)

        local subShown = (db.heroSubline ~= false) and ((self.heroSub:GetText() or "") ~= "")
        local subW, subH = 0, 0
        if subShown then
            subW, subH = MeasureFS(self.heroSub, 9)
        end

        hs.mainHalo:SetRect(plot, padX - 4, padY - 2, mainW + 8, mainH + 3,
            14, 22, 10, subShown and 4 or 14, coreA)
        if subShown and subW > 0 then
            hs.subHalo:SetRect(plot, padX - 4, padY + mainH + subGap - 1, subW + 8, math.max(10, subH) + 3,
                14, 22, 4, 14, coreA)
        else
            hs.subHalo:Hide()
        end
    end

    function chart:ApplyHeroLayout()
        local db = G.db or G.EnsureDB()
        local size = db.heroFontSize or 32
        local padX = db.heroPadX or 10
        local padY = db.heroPadY or 8
        self.heroText:SetFont(FONT, size, "")
        self.heroText:ClearAllPoints()
        self.heroText:SetPoint("TOPLEFT", plot, "TOPLEFT", padX, -padY)
        self.heroUnit:SetFont(FONT, math.max(9, math.floor(size * 0.34 + 0.5)), "")
        self.heroUnit:ClearAllPoints()
        self.heroUnit:SetPoint("BOTTOMLEFT", self.heroText, "BOTTOMRIGHT", 3, math.max(1, math.floor(size * 0.08)))
        self.heroSub:ClearAllPoints()
        local subGap = math.max(6, math.floor(size * 0.22 + 0.5))
        self.heroSub:SetPoint("TOPLEFT", self.heroText, "BOTTOMLEFT", 1, -subGap)
        self.heroSub:SetShown(db.heroSubline ~= false)
        self:UpdateHeroShadow()
    end

    function chart:ApplyColors()
        ApplyChartColors()
        self._colorRev = G._colorRev or 0
        self.zeroLine:SetColorTexture(C.zeroLine[1], C.zeroLine[2], C.zeroLine[3], C.zeroLine[4])
        self.zeroNotch:SetColorTexture(C.zeroPillBorder[1], C.zeroPillBorder[2], C.zeroPillBorder[3], C.zeroPillBorder[4])
        if self.zeroPill and self.zeroPill.borders then
            for _, bTex in ipairs(self.zeroPill.borders) do
                bTex:SetColorTexture(C.zeroPillBorder[1], C.zeroPillBorder[2], C.zeroPillBorder[3], C.zeroPillBorder[4])
            end
        end
    end
    chart:ApplyColors()

    function chart:SyncTheme()
        ApplyThemeAccent()
        self:ApplyColors()
        if self.Refresh then self:Refresh() end
    end

    function chart:Refresh()
        local db = G.db or G.EnsureDB()
        if self._colorRev ~= (G._colorRev or 0) then
            self:ApplyColors()
        end
        local isNetWorth = (self.opts.mode == "networth")
        local pbState = self._pbState
        local pbActive = (pbState and pbState.active == true)
        local sess, fc, nw
        self:ApplyHeroLayout()

        if isNetWorth then
            nw = (pbActive and self._pbCachedNW) or G.GetNetWorthSeries(db.nwRange, G.nwSelectedLevel)
            if pbActive and not self._pbCachedNW then self._pbCachedNW = nw end
            self.lastNetWorth = nw
            self.heroText:SetText(G.FormatHeroValue(nw.currentGold or 0, db.heroDecimals == true))
            self.heroText:SetTextColor(0.95, 0.98, 0.96, 1)
            local pd = nw.periodDelta or 0
            if math.abs(pd) >= 0.5 then
                local sign = pd > 0 and "+" or ""
                local unitStr = sign .. G.FormatGold(pd, true)
                if db.nwShowPercentChange ~= false and G.Number(nw.periodPct) then
                    unitStr = unitStr .. string.format(" (%+.1f%%)", nw.periodPct)
                end
                self.heroUnit:SetText(unitStr)
                local uc = (pd < -0.5) and C.liveNeg or C.livePos
                self.heroUnit:SetTextColor(uc[1], uc[2], uc[3], 1)
            else
                self.heroUnit:SetText("gold")
                self.heroUnit:SetTextColor(C.muted[1], C.muted[2], C.muted[3], 1)
            end
            if db.heroSubline ~= false then
                local sub = string.format("%s  |  ATH %s  |  ATL %s",
                    nw.rangeLabel or "All Time", G.FormatAxisGold(nw.ath or 0), G.FormatAxisGold(nw.atl or 0))
                if db.nwShowBagValue ~= false and G.Number(nw.bagValue) and nw.bagValue > 0 then
                    sub = sub .. "  |  Bags ~" .. G.FormatAxisGold(nw.bagValue)
                end
                self.heroSub:SetText(sub)
            end
        else
            sess = G.GetActiveSession()
            fc = G.ComputeForecast(sess)
            -- Update hero value readout
            local heroCopper = (db.metric == "net") and fc.net or fc.gph
            self.heroText:SetText(G.FormatHeroValue(heroCopper, db.heroDecimals == true))
            self.heroUnit:SetText((db.metric == "net") and "net" or "/hr")
            self.heroUnit:SetTextColor(C.muted[1], C.muted[2], C.muted[3], 1)
            if heroCopper > 0.5 then
                self.heroText:SetTextColor(0.95, 0.98, 0.96, 1)
            elseif heroCopper < -0.5 then
                self.heroText:SetTextColor(1.0, 0.36, 0.38, 1)
            else
                self.heroText:SetTextColor(0.72, 0.76, 0.82, 1)
            end
            if db.heroSubline ~= false then
                local sub
                if fc.warmingUp and fc.activeElapsed > 0 and not G.demoMode then
                    sub = string.format("%s net  |  warming up (%s)", G.FormatGold(fc.net, true), G.FormatDuration(fc.activeElapsed))
                elseif db.valuationMode == "combined" then
                    sub = string.format("%s net  |  %s coin  |  %s loot",
                        G.FormatGold(fc.net, true), G.FormatGold(fc.coinNet, true), G.FormatGold(fc.lootNet, true))
                else
                    sub = string.format("%s net  |  liquid only", G.FormatGold(fc.net, true))
                end
                self.heroSub:SetText(sub)
            end
        end
        self:UpdateHeroShadow()

        local pw = G.Read(plot.GetWidth, plot) or 0
        local ph = G.Read(plot.GetHeight, plot) or 0
        if pw < 24 or ph < 24 then return end

        local isLineMode, fancy, showEMA, showVol, showGrid
        if isNetWorth then
            isLineMode = (db.nwChartMode == "line")
            fancy = (db.nwFancyCandles ~= false)
            showEMA = (db.nwShowEMA ~= false)
            showVol = (db.nwShowVolume ~= false)
            showGrid = (db.nwShowGrid ~= false)
        else
            isLineMode = (db.chartMode == "line")
            fancy = (db.fancyCandles ~= false)
            showEMA = (db.showEMA ~= false)
            showVol = (db.showVolume ~= false)
            showGrid = (db.showGrid ~= false)
        end
        local showATH = isNetWorth and (db.nwShowATH ~= false)
        local showStartLine = isNetWorth and (db.nwShowStartLine ~= false)
        local showLevelMarkers = isNetWorth and (db.nwShowLevelMarkers ~= false)
        local includeZero = isNetWorth and (db.nwIncludeZero == true)

        local candles, n
        if isNetWorth then
            candles = (nw and nw.candles) or {}
            n = #candles
        else
            candles = G.GetCandles and G.GetCandles(sess, db.timeframe) or (sess and sess.candles or {})
            n = #candles
        end

        local rollingPopout = (not isNetWorth) and (self.opts.isPopout == true) and (db.popoutRollingHour ~= false)
        local rollingMins = db.popoutWindowMinutes or 60
        local fcMins = db.popoutForecastMinutes or 15
        local ROLLING_SPAN = rollingMins * 60
        local tf = isNetWorth and (nw and nw.bucketSec or 900) or (db.timeframe or 300)

        -- Build line points for smooth Level-Tracker-style Line Mode
        local linePts = {}
        if isLineMode then
            if isNetWorth then
                local srcPts = nw and nw.points or {}
                for i = 1, #srcPts do linePts[i] = srcPts[i] end
                if #linePts == 0 then
                    linePts[1] = { t = nw and nw.winEnd or 0, v = nw and nw.currentGold or 0, lvl = nw and nw.currentLevel }
                end
            else
                if sess and type(sess.points) == "table" and #sess.points >= 2 then
                    for i = 1, #sess.points do linePts[i] = sess.points[i] end
                elseif n > 0 then
                    linePts[1] = { t = 0, v = candles[1].o or 0 }
                    for i = 1, n do
                        linePts[#linePts + 1] = { t = (candles[i].t or 0) + tf, v = candles[i].c or 0 }
                    end
                else
                    linePts[1] = { t = 0, v = 0 }
                end
                local curElapsed = fc.activeElapsed or 0
                local lastPt = linePts[#linePts]
                if lastPt and curElapsed > (lastPt.t or 0) + 0.5 then
                    linePts[#linePts + 1] = { t = curElapsed, v = fc.net or 0 }
                end
            end
        end

        local curBucketEnd = (n > 0 and ((candles[n].t or 0) + tf)) or tf
        local axisEnd = math.max((fc and fc.activeElapsed or 0), curBucketEnd)
        local axisStart = axisEnd - ROLLING_SPAN
        local lineWinEnd = math.max((fc and fc.activeElapsed or 0), (#linePts > 0 and (linePts[#linePts].t or 0) or 0))
        local lineWinStart = lineWinEnd - ROLLING_SPAN

        local visCandles = candles
        local visCandleSrcIdx = nil
        if rollingPopout then
            visCandles = {}
            visCandleSrcIdx = {}
            for i = 1, n do
                local c = candles[i]
                if ((c.t or 0) + tf) > axisStart then
                    visCandles[#visCandles + 1] = c
                    visCandleSrcIdx[#visCandleSrcIdx + 1] = i
                end
            end
            if isLineMode and #linePts >= 2 and lineWinStart > 0 then
                local clipped = {}
                local prevPt = nil
                for i = 1, #linePts do
                    local pt = linePts[i]
                    local t = pt.t or 0
                    if t < lineWinStart then
                        prevPt = pt
                    else
                        if #clipped == 0 and prevPt and t > lineWinStart then
                            local spanT = math.max(0.001, t - (prevPt.t or 0))
                            local frac = (lineWinStart - (prevPt.t or 0)) / spanT
                            local vInterp = (prevPt.v or 0) + ((pt.v or 0) - (prevPt.v or 0)) * frac
                            clipped[1] = { t = lineWinStart, v = vInterp }
                        end
                        clipped[#clipped + 1] = pt
                    end
                end
                if #clipped == 0 and prevPt then
                    clipped[1] = { t = lineWinStart, v = prevPt.v or 0 }
                    clipped[2] = { t = lineWinEnd, v = fc.net or prevPt.v or 0 }
                end
                linePts = clipped
            end
        end
        self.lastCandles = visCandles
        self.lastLinePoints = linePts

        local hasFcSpace = (not isNetWorth) and db.showForecast ~= false and (n >= 1 or #linePts >= 2) and (fc.activeElapsed or 0) >= 15
        local showFc = (not pbActive) and hasFcSpace
        local dataW
        if hasFcSpace then
            if rollingPopout then
                local fcFrac = G.Clamp((fcMins / math.max(1, rollingMins + fcMins)) * 1.25, 0.15, 0.50)
                dataW = math.floor(pw * (1 - fcFrac))
            else
                dataW = math.floor(pw * 0.80)
            end
        else
            dataW = pw - 4
        end
        local fcW = showFc and (pw - dataW - 2) or 0
        local padTop = 10
        local padBot = isNetWorth and 20 or 8
        local plotH = math.max(16, ph - padTop - padBot)

        -- Compute Y range across visible series + optional forecast projection
        local closes = {}
        for i = 1, n do closes[i] = candles[i].c or 0 end
        local scrolledPastZero = rollingPopout and ((isLineMode and lineWinStart or axisStart) > 0)
        local minV, maxV
        if isNetWorth then
            if includeZero then minV, maxV = 0, 0 else minV, maxV = math.huge, -math.huge end
        elseif scrolledPastZero then
            minV, maxV = math.huge, -math.huge
        else
            minV, maxV = 0, 0
        end
        local maxVol = 0
        if not isLineMode then
            for i = 1, #visCandles do
                local c = visCandles[i]
                if (c.l or 0) < minV then minV = c.l end
                if (c.h or 0) > maxV then maxV = c.h end
                if (c.vol or 0) > maxVol then maxVol = c.vol end
            end
        else
            for i = 1, #linePts do
                local v = linePts[i].v or 0
                if v < minV then minV = v end
                if v > maxV then maxV = v end
            end
        end
        if isNetWorth and nw then
            if showStartLine and G.Number(nw.periodOpen) then
                if nw.periodOpen < minV then minV = nw.periodOpen end
                if nw.periodOpen > maxV then maxV = nw.periodOpen end
            end
            if showATH and G.Number(nw.ath) and maxV > -math.huge and nw.ath > maxV and nw.ath <= maxV * 1.35 then
                maxV = nw.ath
            end
        end
        local projTarget, projSigma = 0, 0
        if not isNetWorth then
            if rollingPopout then
                projTarget, projSigma = G.ProjectHorizon(fc, fcMins)
            else
                projTarget, projSigma = fc.projected60m or 0, fc.sigma60m or 0
            end
        end
        local projHi = projTarget + (db.showCone and projSigma or 0)
        local projLo = projTarget - (db.showCone and projSigma or 0)
        if showFc and db.forecastOverflow == false then
            if projTarget > maxV then maxV = projTarget end
            if projTarget < minV then minV = projTarget end
            if db.showCone then
                if projHi > maxV then maxV = projHi end
                if projLo < minV then minV = projLo end
            end
        end
        if minV == math.huge or maxV == -math.huge then
            minV, maxV = 0, 0
        end
        if maxV == 0 and minV == 0 then
            minV = isNetWorth and 0 or -5000
            maxV = 25000
        elseif isNetWorth and (maxV - minV) < 10000 then
            local pad = math.max(10000, math.abs(maxV) * 0.05)
            minV = math.max(0, minV - pad)
            maxV = maxV + pad
        elseif maxV - minV < 10000 then
            local pad = math.max(500, (maxV - minV) * 0.16)
            minV = minV - pad
            maxV = maxV + pad
            if maxV - minV < 2000 then
                local mid = (maxV + minV) * 0.5
                minV = mid - 500
                maxV = mid + 1500
            end
        else
            local pad = (maxV - minV) * 0.12
            minV = isNetWorth and math.max(0, minV - pad) or (minV - pad)
            maxV = maxV + pad
        end
        local isCentered = (not isNetWorth) and db.forecastOverflow ~= false and db.centerNetValue ~= false
        if isCentered then
            local anchorV
            if isLineMode then
                anchorV = (#linePts > 0 and (linePts[#linePts].v or 0)) or (fc and fc.net or 0)
            elseif #visCandles > 0 then
                anchorV = visCandles[#visCandles].c or (fc and fc.net or 0)
            else
                anchorV = (fc and fc.net or 0)
            end
            local halfSpan = math.max(1000, (maxV - minV) * 0.5)
            minV = anchorV - halfSpan
            maxV = anchorV + halfSpan
        end
        local yZoom = self:GetZoomY()
        if math.abs(yZoom - 1.0) >= 0.005 then
            local mid = (minV + maxV) * 0.5
            local newSpan = math.max(isNetWorth and 2000 or 1000, (maxV - minV) / yZoom)
            minV = mid - newSpan * 0.5
            maxV = mid + newSpan * 0.5
            if isNetWorth and minV < 0 then
                minV = 0
                maxV = newSpan
            end
        end
        if self.zoomBadge then
            local showBadge = math.abs(yZoom - 1.0) >= 0.01
            if showBadge then
                self.zoomBadge.text:SetText((yZoom < 0.2) and string.format("%.2fx", yZoom) or string.format("%.1fx", yZoom))
                self.zoomBadge:Show()
            else
                self.zoomBadge:Hide()
            end
            if self.opts and self.opts.onZoomBadgeUpdate then
                self.opts.onZoomBadgeUpdate(showBadge)
            end
        end
        local span = math.max(1, maxV - minV)
        local function MapY(v)
            return padBot + ((v - minV) / span) * plotH
        end
        local function ChartY(plotY)
            return math.max(8, math.min(ph - 7, math.floor(plotY + 0.5) + 2))
        end

        local hasZero = (minV <= 0 and maxV >= 0)
        local zeroY = hasZero and MapY(0) or nil

        -- Fixed-interval "nice" gridlines anchored strictly at 0 (e.g. 0g, 5g, 10g, 15g, 20g)
        local tickStep = G.PickNiceTickStep(span, plotH)
        local ticks = {}
        local firstK = math.ceil(minV / tickStep)
        local lastK = math.floor(maxV / tickStep)
        for k = firstK, lastK do
            local val = k * tickStep
            local y = MapY(val)
            if y >= padBot - 1 and y <= ph - padTop + 1 then
                ticks[#ticks + 1] = val
            end
        end
        self.lastTicks = ticks
        self.lastTickStep = tickStep

        local usedGrid, usedTicks, usedMinor = 0, 0, 0
        local subDivs = G.GetMinorSubdivisions(tickStep, span, plotH)
        local minorStep = tickStep / subDivs
        self.lastMinorStep = minorStep
        if showGrid then
            for i = 1, #ticks do
                local val = ticks[i]
                if val ~= 0 then
                    local y = math.floor(MapY(val) + 0.5)
                    usedGrid = usedGrid + 1
                    local gl = GetTex(self.gridLines, usedGrid, plot, "BACKGROUND", 1)
                    gl:SetColorTexture(unpack(C.grid))
                    Rect(gl, plot, 0, y, pw, 1)

                    usedTicks = usedTicks + 1
                    local tk = GetTex(self.axisTicks, usedTicks, chart, "BORDER", 2)
                    tk:SetColorTexture(1, 1, 1, 0.42)
                    tk:ClearAllPoints()
                    tk:SetPoint("LEFT", self.axisSep2, "BOTTOMLEFT", 0, y)
                    tk:SetSize(6, 1)
                    if not tk:IsShown() then tk:Show() end
                end
            end
            if subDivs > 1 then
                local firstM = math.ceil(minV / minorStep)
                local lastM = math.floor(maxV / minorStep)
                for m = firstM, lastM do
                    if (m % subDivs) ~= 0 then
                        local my = math.floor(MapY(m * minorStep) + 0.5)
                        if my >= 2 and my <= ph - 2 then
                            local isMid = (subDivs == 4 and (m % 2) == 0) or (subDivs == 2)
                            usedMinor = usedMinor + 1
                            local mt = GetTex(self.minorTicks, usedMinor, chart, "BORDER", 2)
                            mt:SetColorTexture(1, 1, 1, isMid and 0.30 or 0.18)
                            mt:ClearAllPoints()
                            mt:SetPoint("LEFT", self.axisSep2, "BOTTOMLEFT", 0, my)
                            mt:SetSize(isMid and 5 or 3, 1)
                            if not mt:IsShown() then mt:Show() end
                        end
                    end
                end
            end
        end
        self.lastMinorCount = usedMinor
        HidePool(self.gridLines, usedGrid)
        HidePool(self.axisTicks, usedTicks)
        HidePool(self.minorTicks, usedMinor)

        -- Subtle 1px Zero baseline + outer axis notch (never overpowers candles near 0g)
        if hasZero then
            local zy = math.floor(zeroY + 0.5)
            Rect(self.zeroLine, plot, 0, zy, pw, 1)
            self.zeroNotch:ClearAllPoints()
            self.zeroNotch:SetPoint("LEFT", self.axisSep2, "BOTTOMLEFT", 0, zy)
            self.zeroNotch:Show()
        else
            self.zeroLine:Hide()
            self.zeroNotch:Hide()
        end

        -- Slot spacing for visible candles (tight minimal padding across all timeframes; prefer odd bodyW >= 3)
        local startIdx, visCount, slotW, bodyW
        local visSlots = nil
        local maxBodyW = math.max(2, dataW - 4)
        if rollingPopout then
            startIdx = 1
            visCount = #visCandles
            slotW = (tf / ROLLING_SPAN) * dataW
            bodyW = CalcCandleBodyW(slotW, maxBodyW)
            visSlots = {}
            for idx = 1, visCount do
                local c = visCandles[idx]
                local rawX = (((c.t or 0) + tf * 0.5 - axisStart) / ROLLING_SPAN) * dataW
                local cx = (tf > ROLLING_SPAN) and (dataW * 0.5) or rawX
                visSlots[idx] = { cx = cx, candle = c, srcIdx = visCandleSrcIdx[idx] }
            end
        else
            local maxVisible = math.max(6, math.min(n, math.floor(dataW / 5)))
            startIdx = math.max(1, n - maxVisible + 1)
            visCount = n - startIdx + 1
            slotW = visCount > 0 and (dataW / math.max(visCount, 6)) or 12
            bodyW = CalcCandleBodyW(slotW, maxBodyW)
        end
        self.lastGeom = {
            isNetWorth = isNetWorth,
            mode = isLineMode and "line" or "candles",
            rolling = rollingPopout,
            centered = isCentered,
            yZoom = yZoom,
            markerStyle = (db.markerStyle == "block") and "block" or "arrow",
            winStart = isLineMode and lineWinStart or axisStart,
            winSpan = ROLLING_SPAN,
            winMins = rollingMins,
            fcMins = fcMins,
            visSlots = visSlots,
            startIdx = startIdx, visCount = isLineMode and #linePts or visCount, slotW = slotW, bodyW = bodyW, dataW = dataW,
            tf = tf,
            pw = pw, ph = ph, padBot = padBot, plotH = plotH, minV = minV, maxV = maxV, span = span,
            maxT = (#linePts > 0 and math.max(1, linePts[#linePts].t or 1)) or 1,
            nwMinT = (isNetWorth and #linePts > 0 and (linePts[1].t or 0)) or 0,
            nwSpanT = (isNetWorth and #linePts >= 2 and math.max(1, (linePts[#linePts].t or 0) - (linePts[1].t or 0))) or 1,
            nwPeriodOpen = nw and nw.periodOpen or 0,
        }

        local clipBot, clipTop = 1, ph - 1
        local maxDrawX = math.max(1, math.floor(dataW - 1))

        -- Real-time playback candle slicer: returns nil for future candles, full candle for past,
        -- and live forming OHLCV for the active candle at the play line.
        local function SlicePlaybackCandle(srcIdx, c)
            if not pbActive then return c, false end
            if isNetWorth then
                local pbIdx = pbState.candleIdx
                if G.Number(pbIdx) then
                    if srcIdx > pbIdx then return nil, false end
                    if srcIdx < pbIdx then return c, false end
                    local frac = G.Clamp(pbState.candleFrac or 0, 0, 1)
                    local o = c.o or 0
                    local curC = G.Number(pbState.value) and pbState.value or (o + ((c.c or o) - o) * frac)
                    local wickUp = math.max(0, (c.h or curC) - math.max(o, c.c or o))
                    local wickDn = math.max(0, math.min(o, c.c or o) - (c.l or curC))
                    return {
                        t = c.t, o = o,
                        h = math.max(o, curC) + wickUp * frac,
                        l = math.min(o, curC) - wickDn * frac,
                        c = curC,
                        vol = (c.vol or 0) * frac,
                        lvl = c.lvl,
                    }, true
                end
            end
            local pbT = pbState.chartT or 0
            local ct = c.t or 0
            if ct > pbT then return nil, false end
            if (ct + tf) <= pbT then return c, false end
            local frac = G.Clamp((pbT - ct) / math.max(1, tf), 0, 1)
            local o = c.o or 0
            local curC = G.Number(pbState.value) and pbState.value or (o + ((c.c or o) - o) * frac)
            local curH = math.max(o, curC)
            local curL = math.min(o, curC)
            local curVol = 0
            local bcs = (not isNetWorth) and sess and type(sess.baseCandles) == "table" and sess.baseCandles or nil
            if bcs and tf > 60 then
                for i = 1, #bcs do
                    local b = bcs[i]
                    local bt = b and b.t or 0
                    if bt >= ct and bt < (ct + tf) then
                        if (bt + 60) <= pbT then
                            if (b.h or curH) > curH then curH = b.h end
                            if (b.l or curL) < curL then curL = b.l end
                            curVol = curVol + (b.vol or 0)
                        elseif bt <= pbT then
                            local sf = G.Clamp((pbT - bt) / 60, 0, 1)
                            local bo = b.o or o
                            local bc = b.c or curC
                            local sH = math.max(bo, curC) + math.max(0, (b.h or curC) - math.max(bo, bc)) * sf
                            local sL = math.min(bo, curC) - math.max(0, math.min(bo, bc) - (b.l or curC)) * sf
                            if sH > curH then curH = sH end
                            if sL < curL then curL = sL end
                            curVol = curVol + (b.vol or 0) * sf
                        end
                    end
                end
                local pts = sess and type(sess.points) == "table" and sess.points or nil
                if pts then
                    for i = 1, #pts do
                        local pt = pts[i]
                        local ptT = pt and pt.t or 0
                        if ptT >= ct and ptT <= pbT then
                            local v = pt.v or curC
                            if v > curH then curH = v end
                            if v < curL then curL = v end
                        end
                    end
                end
            else
                local wickUp = math.max(0, (c.h or curC) - math.max(o, c.c or o))
                local wickDn = math.max(0, math.min(o, c.c or o) - (c.l or curC))
                curH = curH + wickUp * frac
                curL = curL - wickDn * frac
                curVol = (c.vol or 0) * frac
            end
            return {
                t = c.t, o = o, h = curH, l = curL, c = curC, vol = curVol,
                topItem = c.topItem, lvl = c.lvl,
            }, true
        end

        local pbCandles = nil
        local pbDrawnCount = visCount
        local pbLastCandle = nil
        local pbCloses = closes
        if (not isLineMode) and pbActive and visCount > 0 then
            pbCandles = {}
            pbDrawnCount = 0
            pbCloses = {}
            for i = 1, startIdx - 1 do pbCloses[i] = closes[i] end
            for idx = 1, visCount do
                local srcIdx = rollingPopout and visSlots[idx].srcIdx or (startIdx + idx - 1)
                local rawC = rollingPopout and visSlots[idx].candle or candles[srcIdx]
                local sc = SlicePlaybackCandle(srcIdx, rawC)
                if not sc then break end
                pbDrawnCount = idx
                pbCandles[idx] = sc
                pbLastCandle = sc
                pbCloses[srcIdx] = sc.c or 0
            end
            self._pbDrawnCount = pbDrawnCount
        else
            self._pbDrawnCount = nil
        end

        -- Volume histogram along bottom 18% (Candlestick Mode only; keeps Line Mode razor-clean like Level Tracker)
        local usedVol = 0
        if (not isLineMode) and showVol and maxVol > 0 and pbDrawnCount > 0 then
            local maxVolH = math.max(8, plotH * 0.18)
            for idx = 1, pbDrawnCount do
                local c = (pbCandles and pbCandles[idx]) or (rollingPopout and visSlots[idx].candle) or candles[startIdx + idx - 1]
                local vol = c.vol or 0
                if vol > 0 then
                    local cx = rollingPopout and visSlots[idx].cx or ((idx - 0.5) * slotW)
                    local bxRaw = math.floor(cx - bodyW * 0.5 + 0.5)
                    local bxL = math.max(1, bxRaw)
                    local bxR = math.min(maxDrawX, bxRaw + bodyW)
                    local drawW = bxR - bxL
                    if drawW >= 1 then
                        usedVol = usedVol + 1
                        local vt = GetTex(self.volBars, usedVol, plot, "BACKGROUND", 2)
                        local bull = (c.c or 0) >= (c.o or 0)
                        if fancy then
                            SetVertGradient(vt, bull and C.bullVolBot or C.bearVolBot, bull and C.bullVolTop or C.bearVolTop)
                        else
                            SetFlatColor(vt, bull and C.bullVol or C.bearVol)
                        end
                        local vh = math.max(2, (vol / maxVol) * maxVolH)
                        Rect(vt, plot, bxL, isNetWorth and (padBot - 4) or 2, drawW, vh)
                    end
                end
            end
        end
        HidePool(self.volBars, usedVol)

        -- Candlesticks OR Level-Tracker-style Smooth Gradient Line
        local usedWicks, usedBodies, usedGlows, usedRims, usedCaps = 0, 0, 0, 0, 0
        local usedGlow, usedMain, usedArea, usedEMA = 0, 0, 0, 0
        local lastX, lastRightX, lastY = 4, 4, MapY(isNetWorth and (nw and nw.currentGold or 0) or (fc and fc.net or 0))

        local function ApplyAreaGradient(tex, negative)
            local r, g, b = C.lineSeries[1], C.lineSeries[2], C.lineSeries[3]
            if negative then r, g, b = C.negArea[1], C.negArea[2], C.negArea[3] end
            if type(CreateColor) == "function" and tex.SetGradient then
                tex:SetColorTexture(1, 1, 1, 1)
                if negative then
                    tex:SetGradient("VERTICAL",
                        CreateColor(r, g, b, 0.22),
                        CreateColor(r, g, b, 0.03))
                else
                    tex:SetGradient("VERTICAL",
                        CreateColor(r, g, b, 0.02),
                        CreateColor(r, g, b, 0.24))
                end
            else
                tex:SetColorTexture(r, g, b, 0.16)
            end
        end

        local function ShadeSegment(x1, y1, x2, y2)
            local w = x2 - x1
            local baseY
            if hasZero then
                baseY = G.Clamp(zeroY, clipBot, clipTop)
            elseif maxV < 0 then
                baseY = clipTop
            else
                baseY = clipBot
            end
            if w <= 0.1 then return end
            local sy1 = G.Clamp(y1, clipBot, clipTop)
            local sy2 = G.Clamp(y2, clipBot, clipTop)
            local above = (sy1 + sy2) * 0.5 >= baseY
            if above then
                local h1, h2 = math.max(0, sy1 - baseY), math.max(0, sy2 - baseY)
                local peak = math.max(h1, h2)
                if peak <= 0.5 then return end
                usedArea = usedArea + 1
                local st = GetTex(self.areaStrips, usedArea, plot, "ARTWORK", 0)
                ApplyAreaGradient(st, false)
                Rect(st, plot, x1, baseY, w, peak)
                if st.SetVertexOffset and G.Number(UPPER_LEFT_VERTEX) and G.Number(UPPER_RIGHT_VERTEX) then
                    st:SetVertexOffset(UPPER_LEFT_VERTEX, 0, h1 - peak)
                    st:SetVertexOffset(UPPER_RIGHT_VERTEX, 0, h2 - peak)
                elseif math.abs(h2 - h1) > 1 then
                    local slices = 4
                    local sw = w / slices
                    Rect(st, plot, x1, baseY, sw, math.max(1, h1 + (h2 - h1) * 0.125))
                    for s = 2, slices do
                        usedArea = usedArea + 1
                        local st2 = GetTex(self.areaStrips, usedArea, plot, "ARTWORK", 0)
                        ApplyAreaGradient(st2, false)
                        local frac = (s - 0.5) / slices
                        Rect(st2, plot, x1 + sw * (s - 1), baseY, sw, math.max(1, h1 + (h2 - h1) * frac))
                    end
                end
            else
                local d1, d2 = math.max(0, baseY - sy1), math.max(0, baseY - sy2)
                local depth = math.max(d1, d2)
                if depth <= 0.5 then return end
                usedArea = usedArea + 1
                local st = GetTex(self.areaStrips, usedArea, plot, "ARTWORK", 0)
                ApplyAreaGradient(st, true)
                local lowY = math.max(clipBot, baseY - depth)
                local topY = math.min(clipTop, baseY)
                Rect(st, plot, x1, lowY, w, math.max(1, topY - lowY))
            end
        end

        if isLineMode then
            local pCount = #linePts
            if pCount >= 2 then
                local minT = isNetWorth and (linePts[1].t or 0) or 0
                local maxT = math.max(1, linePts[pCount].t or 1)
                local spanT = math.max(1, maxT - minT)
                local function MapLineX(t, i)
                    if isNetWorth then
                        if maxT > minT then
                            return G.Clamp(((t - minT) / spanT) * dataW, 0, dataW)
                        end
                        return ((i - 1) / math.max(1, pCount - 1)) * dataW
                    end
                    if rollingPopout then
                        return G.Clamp(((t - lineWinStart) / ROLLING_SPAN) * dataW, 0, dataW)
                    end
                    return (t / maxT) * dataW
                end
                local px, py = MapLineX(linePts[1].t or 0, 1), MapY(linePts[1].v or 0)
                lastX, lastRightX, lastY = px, px, py
                local pbT = pbActive and (pbState.chartT or 0) or nil
                if pbActive then self._pbMaxT = pbT else self._pbMaxT = nil end
                for i = 2, pCount do
                    local prevPt = linePts[i - 1]
                    local pt = linePts[i]
                    local ptT0 = prevPt.t or 0
                    local ptT1 = pt.t or 0
                    if pbT and ptT0 >= pbT then break end
                    local cx = MapLineX(ptT1, i)
                    local cy = MapY(pt.v or 0)
                    local hitTip = false
                    if pbT and ptT1 > pbT then
                        local segF = G.Clamp((pbT - ptT0) / math.max(0.001, ptT1 - ptT0), 0, 1)
                        cx = px + (cx - px) * segF
                        cy = py + (cy - py) * segF
                        hitTip = true
                    end
                    ShadeSegment(px, py, cx, cy)
                    local lx1, ly1, lx2, ly2 = ClipSegment(px, py, cx, cy, 0, clipBot, dataW, clipTop)
                    if lx1 then
                        usedGlow = usedGlow + 1
                        local gln = GetLine(self.glowLines, usedGlow, plot, "ARTWORK", 2)
                        DrawSegment(gln, plot, lx1, ly1, lx2, ly2, 4.8, C.lineSeries[1], C.lineSeries[2], C.lineSeries[3], 0.18)
                        usedMain = usedMain + 1
                        local ln = GetLine(self.mainLines, usedMain, plot, "ARTWORK", 3)
                        DrawSegment(ln, plot, lx1, ly1, lx2, ly2, 2.2, C.lineSeries[1], C.lineSeries[2], C.lineSeries[3], 1.0)
                    end
                    px, py = cx, cy
                    lastX, lastRightX, lastY = cx, cx, cy
                    if hitTip then break end
                end
            elseif pCount == 1 then
                local cy = MapY(linePts[1].v or 0)
                if (not pbActive) and cy >= clipBot and cy <= clipTop then
                    usedMain = usedMain + 1
                    local ln = GetLine(self.mainLines, usedMain, plot, "ARTWORK", 3)
                    DrawSegment(ln, plot, 0, cy, dataW, cy, 2.0, C.lineSeries[1], C.lineSeries[2], C.lineSeries[3], 0.9)
                end
                lastX, lastRightX, lastY = pbActive and 2 or dataW, pbActive and 2 or dataW, cy
            end
        elseif pbDrawnCount > 0 then
            for idx = 1, pbDrawnCount do
                local c = (pbCandles and pbCandles[idx]) or (rollingPopout and visSlots[idx].candle) or candles[startIdx + idx - 1]
                local cx = rollingPopout and visSlots[idx].cx or ((idx - 0.5) * slotW)
                local isLatest = (idx == pbDrawnCount)
                local yO, yC = MapY(c.o or 0), MapY(c.c or 0)
                local yH, yL = MapY(c.h or 0), MapY(c.l or 0)
                local bull = (c.c or 0) > (c.o or 0)
                local bear = (c.c or 0) < (c.o or 0)
                local bxRaw = math.floor(cx - bodyW * 0.5 + 0.5)
                local bxL = math.max(1, bxRaw)
                local bxR = math.min(maxDrawX, bxRaw + bodyW)
                local drawW = bxR - bxL
                local wx = bxRaw + math.floor((bodyW - 1) * 0.5)
                local bLow, bHigh = math.min(yO, yC), math.max(yO, yC)
                if bHigh - bLow < 1.5 then
                    local mid = (bLow + bHigh) * 0.5
                    bLow = mid - 0.75
                    bHigh = mid + 0.75
                end

                if drawW >= 1 then
                    if wx >= 1 and wx <= maxDrawX and yH >= clipBot and yL <= clipTop then
                        local wyL = G.Clamp(yL, clipBot, clipTop)
                        local wyH = G.Clamp(yH, clipBot, clipTop)
                        usedWicks = usedWicks + 1
                        local wk = GetTex(self.wicks, usedWicks, plot, "ARTWORK", 1)
                        SetFlatColor(wk, bull and C.bullWick or (bear and C.bearWick or C.doji))
                        Rect(wk, plot, wx, wyL, 1, math.max(1, wyH - wyL))
                    end

                    if bHigh >= clipBot and bLow <= clipTop then
                        local cLow = math.max(clipBot, bLow)
                        local cHigh = math.min(clipTop, bHigh)
                        local cH = math.max(1, cHigh - cLow)

                        if fancy then
                            local glowC = bull and C.bullGlow or (bear and C.bearGlow or C.dojiGlow)
                            local gL = math.max(1, bxL - 1)
                            local gR = math.min(maxDrawX, bxR + 1)
                            local gBot = math.max(clipBot, cLow - 1)
                            local gTop = math.min(clipTop, cHigh + 1)
                            usedGlows = usedGlows + 1
                            local gl = GetTex(self.candleGlows, usedGlows, plot, "ARTWORK", 0)
                            SetFlatColor(gl, glowC, isLatest and 0.22 or glowC[4])
                            Rect(gl, plot, gL, gBot, math.max(1, gR - gL), math.max(1, gTop - gBot))

                            local botC = bull and C.bullBot or (bear and C.bearBot or C.dojiBot)
                            local topC = bull and C.bullTop or (bear and C.bearTop or C.dojiTop)
                            if drawW >= 3 and cH >= 2.5 then
                                usedRims = usedRims + 1
                                local rm = GetTex(self.candleRims, usedRims, plot, "ARTWORK", 2)
                                SetFlatColor(rm, bull and C.bullRim or (bear and C.bearRim or C.dojiRim))
                                Rect(rm, plot, bxL, cLow, drawW, cH)

                                usedBodies = usedBodies + 1
                                local bd = GetTex(self.bodies, usedBodies, plot, "ARTWORK", 3)
                                SetVertGradient(bd, botC, topC)
                                Rect(bd, plot, bxL + 1, cLow + 1, math.max(1, drawW - 2), math.max(1, cH - 2))

                                if bHigh <= clipTop and cH >= 3 then
                                    usedCaps = usedCaps + 1
                                    local cap = GetTex(self.candleCaps, usedCaps, plot, "ARTWORK", 4)
                                    SetFlatColor(cap, bull and C.capBull or (bear and C.capBear or C.capDoji))
                                    local capY = (cH >= 4) and (cLow + cH - 2) or (cLow + cH - 1)
                                    Rect(cap, plot, bxL + 1, capY, math.max(1, drawW - 2), 1)
                                end
                            else
                                usedBodies = usedBodies + 1
                                local bd = GetTex(self.bodies, usedBodies, plot, "ARTWORK", 3)
                                SetVertGradient(bd, botC, topC)
                                Rect(bd, plot, bxL, cLow, drawW, cH)
                            end
                        else
                            usedBodies = usedBodies + 1
                            local bd = GetTex(self.bodies, usedBodies, plot, "ARTWORK", 2)
                            SetFlatColor(bd, bull and C.bull or (bear and C.bear or C.doji))
                            Rect(bd, plot, bxL, cLow, drawW, cH)
                        end
                    end
                end

                lastX = G.Clamp(cx, 1, maxDrawX)
                lastRightX = G.Clamp(bxR, 1, maxDrawX)
                lastY = yC
            end

            -- Optional thin EMA overlay (computed over full closes so left edge stays continuous)
            if showEMA and pbDrawnCount >= 2 then
                local ema = ComputeEMA(pbCloses, 5)
                for idx = 2, pbDrawnCount do
                    local pSrc = rollingPopout and visSlots[idx - 1].srcIdx or (startIdx + idx - 2)
                    local cSrc = rollingPopout and visSlots[idx].srcIdx or (startIdx + idx - 1)
                    local px = rollingPopout and visSlots[idx - 1].cx or ((idx - 1.5) * slotW)
                    local cx = rollingPopout and visSlots[idx].cx or ((idx - 0.5) * slotW)
                    if ema[pSrc] and ema[cSrc] then
                        local ex1, ey1, ex2, ey2 = ClipSegment(px, MapY(ema[pSrc]), cx, MapY(ema[cSrc]), 1, clipBot, maxDrawX, clipTop)
                        if ex1 then
                            usedEMA = usedEMA + 1
                            local ln = GetLine(self.emaLines, usedEMA, plot, "OVERLAY", 1)
                            DrawSegment(ln, plot, ex1, ey1, ex2, ey2,
                                1.4, C.emaLine[1], C.emaLine[2], C.emaLine[3], C.emaLine[4] or 0.85)
                        end
                    end
                end
            end
        end
        HidePool(self.candleGlows, usedGlows)
        HidePool(self.wicks, usedWicks)
        HidePool(self.candleRims, usedRims)
        HidePool(self.bodies, usedBodies)
        HidePool(self.candleCaps, usedCaps)
        HidePool(self.glowLines, usedGlow)
        HidePool(self.mainLines, usedMain)
        for i = usedArea + 1, #self.areaStrips do
            local st = self.areaStrips[i]
            if st then
                if st.SetVertexOffset and G.Number(UPPER_LEFT_VERTEX) and G.Number(UPPER_RIGHT_VERTEX) then
                    st:SetVertexOffset(UPPER_LEFT_VERTEX, 0, 0)
                    st:SetVertexOffset(UPPER_RIGHT_VERTEX, 0, 0)
                end
                if st:IsShown() then st:Hide() end
            end
        end
        HidePool(self.emaLines, usedEMA)

        -- Net Worth overlays: Period Open baseline, All-Time High dashed line, Level-Up vertical markers & X-axis dates
        local usedAth, usedLvlLine, usedLvlLbl, usedXLbl = 0, 0, 0, 0
        if isNetWorth and nw then
            if showStartLine and G.Number(nw.periodOpen) and nw.periodOpen >= minV and nw.periodOpen <= maxV then
                local sy = math.floor(MapY(nw.periodOpen) + 0.5)
                Rect(self.startLine, plot, 0, sy, pw, 1)
            else
                self.startLine:Hide()
            end

            if showATH and G.Number(nw.ath) and nw.ath >= minV and nw.ath <= maxV then
                local ay = math.floor(MapY(nw.ath) + 0.5)
                local dashW, gapW = 7, 5
                local dx = 2
                while dx < pw - 4 do
                    usedAth = usedAth + 1
                    local dt = GetTex(self.athDashes, usedAth, plot, "ARTWORK", 1)
                    dt:SetColorTexture(0.96, 0.84, 0.44, 0.52)
                    Rect(dt, plot, dx, ay, math.min(dashW, pw - 2 - dx), 1)
                    dx = dx + dashW + gapW
                end
                self.athTag:SetText("ATH " .. G.FormatAxisGold(nw.ath))
                self.athTag:ClearAllPoints()
                local tagY = G.Clamp(ay + 2, padBot + 2, ph - 14)
                self.athTag:SetPoint("BOTTOMRIGHT", plot, "BOTTOMRIGHT", -4, tagY)
                self.athTag:Show()
            else
                self.athTag:Hide()
            end

            local function MapNWTimeX(ts)
                if isLineMode then
                    local pCount = #linePts
                    if pCount <= 1 then return dataW * 0.5 end
                    local t0 = linePts[1].t or 0
                    local t1 = linePts[pCount].t or t0
                    if t1 <= t0 then return dataW * 0.5 end
                    if ts < t0 or ts > (t1 + tf) then return nil end
                    return G.Clamp(((ts - t0) / (t1 - t0)) * dataW, 2, dataW - 2)
                else
                    if visCount <= 0 then return nil end
                    local firstC = candles[startIdx]
                    local lastC = candles[startIdx + visCount - 1]
                    local firstVisT = (firstC and firstC.t) or 0
                    local lastVisEnd = ((lastC and lastC.t) or 0) + tf
                    if ts < firstVisT or ts >= lastVisEnd then return nil end
                    -- 1. Exact containing candle bucket [c.t, c.t + tf)
                    for idx = 1, visCount do
                        local c = candles[startIdx + idx - 1]
                        local ct = c and c.t or 0
                        if ts >= ct and ts < (ct + tf) then
                            return (idx - 0.5) * slotW
                        end
                    end
                    -- 2. Fallback for unrecorded gaps: nearest candle bucket midpoint (c.t + tf/2)
                    local bestIdx = 1
                    local bestDist = math.huge
                    local halfTf = tf * 0.5
                    for idx = 1, visCount do
                        local c = candles[startIdx + idx - 1]
                        local d = math.abs(((c and c.t or 0) + halfTf) - ts)
                        if d < bestDist then bestDist = d; bestIdx = idx end
                    end
                    return (bestIdx - 0.5) * slotW
                end
            end

            if showLevelMarkers and type(nw.levelMarkers) == "table" and #nw.levelMarkers > 0 then
                local lastTagX = -999
                for i = 1, #nw.levelMarkers do
                    local lm = nw.levelMarkers[i]
                    local hideFuture = pbActive and (lm.t or 0) > (pbState.chartT or 0)
                    local rawX = (not hideFuture) and MapNWTimeX(lm.t) or nil
                    local lx = rawX and math.floor(rawX + 0.5) or nil
                    if lx and lx >= 6 and lx <= dataW - 6 then
                        usedLvlLine = usedLvlLine + 1
                        local ll = GetTex(self.levelLines, usedLvlLine, plot, "BACKGROUND", 2)
                        ll:SetColorTexture(C.accent[1], C.accent[2], C.accent[3], 0.34)
                        Rect(ll, plot, lx, padBot, 1, plotH)
                        if (lx - lastTagX) >= 38 then
                            usedLvlLbl = usedLvlLbl + 1
                            local lfs = self.levelLabels[usedLvlLbl]
                            if not lfs then
                                lfs = Label(heroLayer, 7.5, C.accent[1], C.accent[2], C.accent[3], "CENTER")
                                self.levelLabels[usedLvlLbl] = lfs
                            end
                            lfs:SetTextColor(math.min(1, C.accent[1] + 0.25), math.min(1, C.accent[2] + 0.25), math.min(1, C.accent[3] + 0.25), 0.92)
                            lfs:SetText("Lv" .. tostring(lm.level))
                            lfs:ClearAllPoints()
                            lfs:SetPoint("BOTTOM", plot, "BOTTOMLEFT", lx, padBot + 2)
                            lfs:Show()
                            lastTagX = lx
                        end
                    end
                end
            end

            if isLineMode and #linePts >= 2 and (linePts[#linePts].t or 0) > (linePts[1].t or 0) then
                local maxTicks = math.max(2, math.min(6, math.floor(dataW / 110)))
                local t0 = linePts[1].t or 0
                local t1 = linePts[#linePts].t or t0
                local spanLineT = t1 - t0
                local lastXPos = -999
                for k = 1, maxTicks do
                    local ts = t0 + spanLineT * ((k - 0.5) / maxTicks)
                    local tx = MapNWTimeX(ts)
                    local labelTxt = G.FormatShortDate(ts, nw.spanSec)
                    if tx and labelTxt ~= "" and (tx - lastXPos) >= 64 and tx >= 18 and tx <= dataW - 18 then
                        usedXLbl = usedXLbl + 1
                        local xl = self.xLabels[usedXLbl]
                        if not xl then
                            xl = Label(heroLayer, 8, C.axisText[1], C.axisText[2], C.axisText[3], "CENTER")
                            self.xLabels[usedXLbl] = xl
                        end
                        xl:SetText(labelTxt)
                        xl:ClearAllPoints()
                        xl:SetPoint("BOTTOM", plot, "BOTTOMLEFT", math.floor(tx + 0.5), 3)
                        xl:Show()
                        lastXPos = tx
                    end
                end
            else
                local xCount = isLineMode and #linePts or visCount
                if xCount >= 1 then
                    local maxTicks = math.max(2, math.min(6, math.floor(dataW / 110)))
                    local stepIdx = (xCount <= maxTicks) and 1 or math.max(1, math.floor((xCount - 1) / (maxTicks - 1)))
                    local lastXPos = -999
                    for idx = 1, xCount, stepIdx do
                        local ts, tx
                        if isLineMode then
                            ts = linePts[idx] and linePts[idx].t or 0
                            tx = MapNWTimeX(ts)
                        else
                            local c = candles[startIdx + idx - 1]
                            ts = c and c.t or 0
                            tx = (idx - 0.5) * slotW
                        end
                        local labelTxt = G.FormatShortDate(ts, nw.spanSec)
                        if tx and labelTxt ~= "" and (tx - lastXPos) >= 64 and tx >= 18 and tx <= dataW - 18 then
                            usedXLbl = usedXLbl + 1
                            local xl = self.xLabels[usedXLbl]
                            if not xl then
                                xl = Label(heroLayer, 8, C.axisText[1], C.axisText[2], C.axisText[3], "CENTER")
                                self.xLabels[usedXLbl] = xl
                            end
                            xl:SetText(labelTxt)
                            xl:ClearAllPoints()
                            xl:SetPoint("BOTTOM", plot, "BOTTOMLEFT", math.floor(tx + 0.5), 3)
                            xl:Show()
                            lastXPos = tx
                        end
                    end
                end
            end
        else
            self.startLine:Hide()
            self.athTag:Hide()
        end
        HidePool(self.athDashes, usedAth)
        HidePool(self.levelLines, usedLvlLine)
        HidePool(self.levelLabels, usedLvlLbl)
        HidePool(self.xLabels, usedXLbl)

        -- Right-side Forecast Zone (dotted projection + translucent +/- 1 sigma cone)
        local usedCone, usedFcLine = 0, 0
        local fcShown = (showFc and fcW >= 14)
        local yTarget = MapY(projTarget)
        if fcShown then
            local x0 = rollingPopout and dataW or math.min(dataW, lastRightX + 2)
            Rect(self.nowLine, plot, x0, padBot, 1, plotH)
            local x1 = pw - 2
            local y0 = lastY
            if db.showCone ~= false and (x1 - x0) >= 2 then
                local yTopRaw = MapY(projHi)
                local yBotRaw = MapY(projLo)
                if yBotRaw > yTopRaw then yBotRaw, yTopRaw = yTopRaw, yBotRaw end
                local probe = GetTex(self.coneStrips, 1, plot, "BACKGROUND", 3)
                if probe.SetVertexOffset and G.Number(UPPER_LEFT_VERTEX) and G.Number(LOWER_LEFT_VERTEX)
                    and G.Number(UPPER_RIGHT_VERTEX) and G.Number(LOWER_RIGHT_VERTEX) then
                    local cuts = { 0, 1 }
                    local function AddCut(yEnd, bound)
                        local dy = yEnd - y0
                        if math.abs(dy) > 1e-4 then
                            local t = (bound - y0) / dy
                            if t > 0.001 and t < 0.999 then cuts[#cuts + 1] = t end
                        end
                    end
                    AddCut(yTopRaw, clipTop)
                    AddCut(yTopRaw, clipBot)
                    AddCut(yBotRaw, clipTop)
                    AddCut(yBotRaw, clipBot)
                    table.sort(cuts)
                    for ci = 1, #cuts - 1 do
                        local tA, tB = cuts[ci], cuts[ci + 1]
                        if (tB - tA) > 1e-4 then
                            local xA = x0 + (x1 - x0) * tA
                            local xB = x0 + (x1 - x0) * tB
                            local segW = xB - xA
                            local topA = G.Clamp(y0 + (yTopRaw - y0) * tA, clipBot, clipTop)
                            local botA = G.Clamp(y0 + (yBotRaw - y0) * tA, clipBot, clipTop)
                            local topB = G.Clamp(y0 + (yTopRaw - y0) * tB, clipBot, clipTop)
                            local botB = G.Clamp(y0 + (yBotRaw - y0) * tB, clipBot, clipTop)
                            local boxBot = math.min(botA, botB)
                            local boxTop = math.max(topA, topB)
                            local boxH = boxTop - boxBot
                            if segW >= 0.5 and boxH >= 0.5 and ((topA - botA) > 0.1 or (topB - botB) > 0.1) then
                                usedCone = usedCone + 1
                                local cs = GetTex(self.coneStrips, usedCone, plot, "BACKGROUND", 3)
                                if type(CreateColor) == "function" and cs.SetGradient then
                                    local aA = 0.16 + (0.05 - 0.16) * tA
                                    local aB = 0.16 + (0.05 - 0.16) * tB
                                    cs:SetColorTexture(1, 1, 1, 1)
                                    cs:SetGradient("HORIZONTAL",
                                        CreateColor(C.cone[1], C.cone[2], C.cone[3], aA),
                                        CreateColor(C.cone[1], C.cone[2], C.cone[3], aB))
                                else
                                    cs:SetColorTexture(C.cone[1], C.cone[2], C.cone[3], 0.12)
                                end
                                Rect(cs, plot, xA, boxBot, segW, boxH)
                                cs:SetVertexOffset(UPPER_LEFT_VERTEX, 0, topA - boxTop)
                                cs:SetVertexOffset(LOWER_LEFT_VERTEX, 0, botA - boxBot)
                                cs:SetVertexOffset(UPPER_RIGHT_VERTEX, 0, topB - boxTop)
                                cs:SetVertexOffset(LOWER_RIGHT_VERTEX, 0, botB - boxBot)
                            end
                        end
                    end
                else
                    local steps = 24
                    local segW = (x1 - x0) / steps
                    for s = 1, steps do
                        local frac = (s - 0.5) / steps
                        local yTop = G.Clamp(y0 + (yTopRaw - y0) * frac, clipBot, clipTop)
                        local yBot = G.Clamp(y0 + (yBotRaw - y0) * frac, clipBot, clipTop)
                        local lo, hi = math.min(yTop, yBot), math.max(yTop, yBot)
                        if hi - lo >= 0.5 then
                            usedCone = usedCone + 1
                            local cs = GetTex(self.coneStrips, usedCone, plot, "BACKGROUND", 3)
                            cs:SetColorTexture(C.cone[1], C.cone[2], C.cone[3], 0.12)
                            Rect(cs, plot, x0 + (s - 1) * segW, lo, math.ceil(segW), hi - lo)
                        end
                    end
                end
            end
            -- Dashed forecast trajectory (clipped cleanly at plot top/bottom along its true slope)
            local tMax = 1
            if yTarget > clipTop and yTarget > y0 then
                tMax = G.Clamp((clipTop - y0) / (yTarget - y0), 0, 1)
            elseif yTarget < clipBot and yTarget < y0 then
                tMax = G.Clamp((clipBot - y0) / (yTarget - y0), 0, 1)
            end
            local dashes = 8
            for d = 0, dashes - 1 do
                local f1 = d / dashes
                local f2 = math.min(tMax, math.min(1, (d + 0.56) / dashes))
                if f1 < tMax and (f2 - f1) > 0.005 then
                    usedFcLine = usedFcLine + 1
                    local fl = GetLine(self.forecastLines, usedFcLine, plot, "OVERLAY", 2)
                    DrawSegment(fl, plot,
                        x0 + (x1 - x0) * f1, y0 + (yTarget - y0) * f1,
                        x0 + (x1 - x0) * f2, y0 + (yTarget - y0) * f2,
                        1.6, C.forecast[1], C.forecast[2], C.forecast[3], 0.88)
                end
            end
        else
            self.nowLine:Hide()
        end
        for i = usedCone + 1, #self.coneStrips do
            local cs = self.coneStrips[i]
            if cs then
                if cs.SetVertexOffset and G.Number(UPPER_LEFT_VERTEX) and G.Number(LOWER_LEFT_VERTEX)
                    and G.Number(UPPER_RIGHT_VERTEX) and G.Number(LOWER_RIGHT_VERTEX) then
                    cs:SetVertexOffset(UPPER_LEFT_VERTEX, 0, 0)
                    cs:SetVertexOffset(LOWER_LEFT_VERTEX, 0, 0)
                    cs:SetVertexOffset(UPPER_RIGHT_VERTEX, 0, 0)
                    cs:SetVertexOffset(LOWER_RIGHT_VERTEX, 0, 0)
                end
                if cs:IsShown() then cs:Hide() end
            end
        end
        HidePool(self.forecastLines, usedFcLine)

        -- Double Vertical Right Axis:
        --   Inner Marker Rail (slim 16px/18px): Textless cockpit pointers at EXACT true Y
        --   Outer Graduated Scale Rail: 0g badge + ALL fixed-interval labels + high-res minor ticks
        local liveShown = (isLineMode and #linePts > 0) or (pbDrawnCount > 0)
        local liveInView = liveShown and (lastY >= 2 and lastY <= ph - 2)
        local fcInView = fcShown and (yTarget >= 2 and yTarget <= ph - 2)
        local zeroPillShown = hasZero
        local zeroPillY = hasZero and ChartY(zeroY) or nil
        local ly = liveInView and math.floor(G.Clamp(lastY, 4, ph - 4) + 0.5) or nil
        local ty = fcInView and math.floor(G.Clamp(yTarget, 4, ph - 4) + 0.5) or nil
        self._markerYs = {
            live = ly,
            fc = ty,
            zero = zeroPillShown and zeroPillY or nil,
        }

        local mStyle = (db.markerStyle == "block") and "block" or "arrow"
        if liveInView then
            local liveC
            if (not isLineMode) and db.matchCandleColor ~= false and pbDrawnCount > 0 then
                local lastC = (pbActive and pbLastCandle) or (rollingPopout and visSlots[visCount].candle) or candles[startIdx + visCount - 1]
                local cOpen = lastC and lastC.o or 0
                local cClose = lastC and lastC.c or 0
                if cClose > cOpen then
                    liveC = C.bull
                elseif cClose < cOpen then
                    liveC = C.bear
                else
                    liveC = C.doji
                end
            else
                local liveIsNeg
                if isNetWorth then
                    liveIsNeg = ((nw and nw.periodDelta or 0) < -0.5)
                else
                    liveIsNeg = ((fc and fc.net or 0) < -0.5)
                end
                liveC = liveIsNeg and C.liveNeg or C.livePos
            end
            local guideX = isLineMode and lastX or lastRightX
            self.liveGuide:SetColorTexture(liveC[1], liveC[2], liveC[3], 0.48)
            Rect(self.liveGuide, plot, guideX, ly, math.max(1, pw - guideX), 1)
            self.liveDot:SetColorTexture(liveC[1], liveC[2], liveC[3], 1)
            Rect(self.liveDot, plot, guideX - 2, ly - 2, 4, 4)

            self.liveMarker:SetStyle(mStyle)
            self.liveMarker:SetColor(liveC[1], liveC[2], liveC[3], 1)
            self.liveMarker:ClearAllPoints()
            self.liveMarker:SetPoint("RIGHT", self.axisSep2, "BOTTOMLEFT", -1, ly)
            self.liveMarker:Show()
        else
            self.liveGuide:Hide()
            self.liveDot:Hide()
            self.liveMarker:Hide()
        end

        if fcInView then
            self.fcMarker:SetStyle(mStyle)
            self.fcMarker:SetColor(C.forecast[1], C.forecast[2], C.forecast[3], 0.95)
            self.fcMarker:ClearAllPoints()
            self.fcMarker:SetPoint("RIGHT", self.axisSep2, "BOTTOMLEFT", -1, ty)
            self.fcMarker:Show()
        else
            self.fcMarker:Hide()
        end

        if zeroPillShown then
            self.zeroPill:ClearAllPoints()
            self.zeroPill:SetPoint("RIGHT", chart, "BOTTOMRIGHT", -1, zeroPillY)
            self.zeroPill:Show()
        else
            self.zeroPill:Hide()
        end

        -- Outer Graduated Scale Rail labels: every non-zero fixed interval stays 100% visible
        local usedLbl = 0
        if showGrid then
            for i = 1, #ticks do
                local val = ticks[i]
                if val ~= 0 then
                    local lblY = ChartY(MapY(val))
                    if not (zeroPillShown and math.abs(lblY - zeroPillY) < 13) then
                        usedLbl = usedLbl + 1
                        local lbl = self.axisLabels[usedLbl]
                        if not lbl then
                            lbl = Label(chart, 8.5, C.axisText[1], C.axisText[2], C.axisText[3], "RIGHT")
                            self.axisLabels[usedLbl] = lbl
                        end
                        lbl:SetText(G.FormatAxisGold(val))
                        lbl:ClearAllPoints()
                        lbl:SetPoint("RIGHT", chart, "BOTTOMRIGHT", -3, lblY)
                        lbl._y = lblY
                        lbl:Show()
                    end
                end
            end
        end
        HidePool(self.axisLabels, usedLbl)
        if self._pbState and self._pbState.active then
            ApplyPlaybackOverlay(self)
        end
    end

    -- Hover crosshair (zero idle CPU: OnUpdate only while hovered)
    local function UpdateHover()
        local db = G.db or G.EnsureDB()
        local geom = chart.lastGeom
        local allowCross
        if geom and geom.isNetWorth then
            allowCross = (db.nwShowCrosshair ~= false)
        else
            allowCross = (db.showCrosshair ~= false)
        end
        if not allowCross or not geom or geom.visCount <= 0 then
            chart.crossV:Hide(); chart.crossH:Hide(); chart.ohlcStrip:Hide()
            return
        end
        local cx, cy = G.Read(GetCursorPosition)
        local scale = G.Read(plot.GetEffectiveScale, plot)
        local left, bottom = G.Read(plot.GetLeft, plot), G.Read(plot.GetBottom, plot)
        if not G.Number(cx) or not G.Number(cy) or not G.Number(scale) or scale <= 0
            or not G.Number(left) or not G.Number(bottom) then return end
        local lx = cx / scale - left
        local ly = cy / scale - bottom
        if lx < 0 or lx > geom.pw or ly < 0 or ly > geom.ph then
            chart.crossV:Hide(); chart.crossH:Hide(); chart.ohlcStrip:Hide()
            return
        end
        if geom.mode == "line" then
            local pts = chart.lastLinePoints or {}
            if #pts == 0 then return end
            local targetT
            if geom.isNetWorth then
                targetT = geom.nwMinT + G.Clamp(lx / math.max(1, geom.dataW), 0, 1) * geom.nwSpanT
            elseif geom.rolling then
                targetT = geom.winStart + G.Clamp(lx / math.max(1, geom.dataW), 0, 1) * geom.winSpan
            else
                targetT = G.Clamp(lx / math.max(1, geom.dataW), 0, 1) * geom.maxT
            end
            if chart._pbState and chart._pbState.active and G.Number(chart._pbMaxT) and targetT > chart._pbMaxT then
                chart.crossV:Hide(); chart.crossH:Hide(); chart.ohlcStrip:Hide()
                return
            end
            local best, bestDist = pts[1], math.huge
            for i = 1, #pts do
                local d = math.abs((pts[i].t or 0) - targetT)
                if d < bestDist then best, bestDist = pts[i], d end
            end
            local snapX
            if geom.isNetWorth then
                snapX = G.Clamp(((best.t or 0) - geom.nwMinT) / geom.nwSpanT * geom.dataW, 0, geom.dataW)
            elseif geom.rolling then
                snapX = G.Clamp(((best.t or 0) - geom.winStart) / geom.winSpan * geom.dataW, 0, geom.dataW)
            else
                snapX = ((best.t or 0) / geom.maxT) * geom.dataW
            end
            local snapY = geom.padBot + (((best.v or 0) - geom.minV) / geom.span) * geom.plotH
            Rect(chart.crossV, plot, math.floor(G.Clamp(snapX, 1, math.max(1, geom.dataW - 1)) + 0.5), 0, 1, geom.ph)
            if snapY >= 1 and snapY <= geom.ph - 1 then
                Rect(chart.crossH, plot, 0, math.floor(snapY + 0.5), geom.pw, 1)
            else
                chart.crossH:Hide()
            end
            local strip
            if geom.isNetWorth then
                local delta = (best.v or 0) - (geom.nwPeriodOpen or 0)
                local sign = delta >= 0 and "+" or ""
                local dtStr = G.FormatHoverDate(best.t or 0)
                strip = string.format("%s  |  %s (%s%s)",
                    dtStr ~= "" and dtStr or "Snapshot",
                    G.FormatGold(best.v or 0, true), sign, G.FormatAxisGold(delta))
                if best.lvl then strip = strip .. "  [Lv " .. tostring(best.lvl) .. "]" end
            else
                local pace = (best.t or 0) >= 60 and ((best.v or 0) / best.t * 3600) or nil
                strip = string.format("%s  |  %s net%s",
                    G.FormatDuration(best.t or 0), G.FormatGold(best.v or 0, true),
                    pace and ("  (" .. G.FormatHeroValue(pace, false) .. "/hr)") or "")
            end
            chart.ohlcStrip:SetText(strip)
            chart.ohlcStrip:Show()
            return
        end
        local candle, snapX
        if geom.rolling and geom.visSlots and #geom.visSlots > 0 then
            local bestSlot, bestDist = geom.visSlots[1], math.huge
            for i = 1, #geom.visSlots do
                local d = math.abs(geom.visSlots[i].cx - lx)
                if d < bestDist then bestSlot, bestDist = geom.visSlots[i], d end
            end
            candle = bestSlot.candle
            snapX = bestSlot.cx
        else
            local idx = G.Clamp(math.floor(lx / geom.slotW) + 1, 1, geom.visCount)
            if chart._pbState and chart._pbState.active and G.Number(chart._pbDrawnCount) and idx > chart._pbDrawnCount then
                chart.crossV:Hide(); chart.crossH:Hide(); chart.ohlcStrip:Hide()
                return
            end
            candle = chart.lastCandles[geom.startIdx + idx - 1]
            snapX = (idx - 0.5) * geom.slotW
        end
        if not candle then return end
        local snapY = geom.padBot + (((candle.c or 0) - geom.minV) / geom.span) * geom.plotH
        Rect(chart.crossV, plot, math.floor(G.Clamp(snapX, 1, math.max(1, geom.dataW - 1)) + 0.5), 0, 1, geom.ph)
        if snapY >= 1 and snapY <= geom.ph - 1 then
            Rect(chart.crossH, plot, 0, math.floor(snapY + 0.5), geom.pw, 1)
        else
            chart.crossH:Hide()
        end

        local delta = (candle.c or 0) - (candle.o or 0)
        local sign = delta >= 0 and "+" or ""
        local strip
        if geom.isNetWorth then
            local dtStr = G.FormatHoverDate(candle.t or 0)
            strip = string.format("%s  |  O %s  H %s  L %s  C %s  (%s%s)",
                dtStr ~= "" and dtStr or "Bar",
                G.FormatAxisGold(candle.o), G.FormatAxisGold(candle.h),
                G.FormatAxisGold(candle.l), G.FormatAxisGold(candle.c),
                sign, G.FormatAxisGold(delta))
            if candle.lvl then strip = strip .. "  [Lv " .. tostring(candle.lvl) .. "]" end
        else
            strip = string.format("O %s  H %s  L %s  C %s  (%s%s)",
                G.FormatAxisGold(candle.o), G.FormatAxisGold(candle.h),
                G.FormatAxisGold(candle.l), G.FormatAxisGold(candle.c),
                sign, G.FormatAxisGold(delta))
            if candle.topItem then strip = strip .. "  [" .. candle.topItem .. "]" end
        end
        chart.ohlcStrip:SetText(strip)
        chart.ohlcStrip:Show()
    end

    plot:SetScript("OnEnter", function()
        plot:SetScript("OnUpdate", UpdateHover)
        UpdateHover()
    end)
    plot:SetScript("OnLeave", function()
        plot:SetScript("OnUpdate", nil)
        chart.crossV:Hide()
        chart.crossH:Hide()
        chart.ohlcStrip:Hide()
    end)

    chart:SetScript("OnSizeChanged", function()
        if chart.Refresh then chart:Refresh() end
    end)

    return chart
end
