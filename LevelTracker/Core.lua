local _,PCS=...
PCS.version="1.0.47"
function PCS.Public(value)
    return not (issecretvalue and issecretvalue(value))
end

function PCS.Number(value)
    return PCS.Public(value) and type(value) == "number" and value == value and
        value > -math.huge and value < math.huge
end

function PCS.FormatNumber(value, decimals)
    if not PCS.Number(value) then return "--" end
    local text = string.format("%."..(decimals or 0).."f",value)
    local sign,whole,fraction = text:match("^([%-]?)(%d+)(.*)$")
    if not whole then return text end
    whole = whole:reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,","")
    return sign..whole..fraction
end

function PCS.Read(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, value = pcall(fn, ...)
    if ok and PCS.Public(value) then return value end
end

function PCS.CurrentTimestamp()
    local stamp = PCS.Read(time)
    if not PCS.Number(stamp) or stamp <= 0 then stamp = PCS.Read(GetServerTime) end
    if PCS.Number(stamp) and stamp > 0 then return math.floor(stamp) end
end

function PCS.Copy(v)
    if not PCS.Public(v) then return end
    if type(v)~="table" then return v end
    local out={}
    for key,item in pairs(v) do if PCS.Public(key) then out[key]=PCS.Copy(item) end end
    return out
end

function PCS.CatalogText(value)
    return PCS.Public(value) and type(value)=="string" and value~="" and #value<=1024 and value or nil
end
function PCS.CatalogCall(fn,...)
    if type(fn)~="function" then return end
    local function Pack(...) return {n=select("#",...),...} end
    local result=Pack(pcall(fn,...))
    if not result[1] then return end
    for i=2,result.n do result[i-1]=result[i] end
    result[result.n]=nil;result.n=result.n-1
    return result
end
function PCS.Trace() end
function PCS.GroupState()
    local group,raid=PCS.Read(IsInGroup),PCS.Read(IsInRaid)
    if group==true or raid==true then return true end
    if type(group)=="boolean" then return group end
    local count=PCS.Read(GetNumGroupMembers)
    if PCS.Number(count) and count>=0 then return count>0 end
end
PCS.PartyTracking=PCS.GroupState
local unpack = unpack or table.unpack
local math_max, math_min, math_floor = math.max, math.min, math.floor
local fontPath = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"

-- Minimal SpaceX Mission Control x Tesla Roadster palette + ArchmageX Spec Theme sync.
local DEFAULT_ACCENT = { r = 0.910, g = 0.129, b = 0.153 }
local C = {
    black        = { 0.000, 0.000, 0.000, 1.00 },
    hull         = { 0.025, 0.029, 0.037, 0.97 },
    chrome       = { 0.043, 0.048, 0.060, 1.00 },
    surface      = { 0.036, 0.041, 0.052, 0.98 },
    card         = { 0.050, 0.056, 0.070, 0.96 },
    cardAlt      = { 0.041, 0.046, 0.058, 0.96 },
    cardHover    = { 0.074, 0.082, 0.100, 0.98 },
    well         = { 0.017, 0.020, 0.026, 0.99 },
    plotBg       = { 0.020, 0.024, 0.032, 0.99 },
    border       = { 0.165, 0.182, 0.218, 0.95 },
    hairline     = { 0.105, 0.116, 0.142, 0.88 },
    gridMajor    = { 0.175, 0.200, 0.238, 0.52 },
    gridMinor    = { 0.135, 0.155, 0.188, 0.28 },
    btn          = { 0.068, 0.075, 0.092, 1.00 },
    btnHover     = { 0.128, 0.116, 0.136, 1.00 },
    btnDown      = { 0.048, 0.053, 0.066, 1.00 },
    closeHover   = { 0.720, 0.110, 0.140, 1.00 },
    closeBorder  = { 1.000, 0.320, 0.350, 1.00 },
    accent       = { 0.910, 0.129, 0.153, 1.00 },
    accentBright = { 1.000, 0.294, 0.318, 1.00 },
    accentSoft   = { 0.786, 0.146, 0.165, 0.92 },
    accentDim    = { 0.546, 0.095, 0.115, 0.82 },
    accentPill   = { 0.165, 0.051, 0.063, 1.00 },
    accentBtn    = { 0.235, 0.063, 0.078, 1.00 },
    accentBtnHov = { 0.365, 0.090, 0.110, 1.00 },
    accentBtnDn  = { 0.157, 0.043, 0.055, 1.00 },
    text         = { 0.945, 0.957, 0.973, 1.00 },
    btnText      = { 0.860, 0.890, 0.930, 1.00 },
    muted        = { 0.565, 0.605, 0.665, 1.00 },
    dim          = { 0.395, 0.430, 0.488, 1.00 },
    forecast     = { 0.820, 0.865, 0.915, 1.00 },
    sheen        = { 1.000, 1.000, 1.000, 0.04 },
    thumbScroll  = { 0.820, 0.165, 0.192, 0.70 },
    thumbScrollH = { 1.000, 0.294, 0.318, 0.95 },
}

local UI = { C = C }
PCS.UI = UI
local themeHooks = {}

function UI.OnTheme(fn)
    if type(fn) ~= "function" then return end
    for _, existing in ipairs(themeHooks) do
        if existing == fn then return end
    end
    themeHooks[#themeHooks + 1] = fn
end

local function Clamp01(v) return math_max(0, math_min(1, v or 0)) end
local function SetRGBA(dst, r, g, b, a)
    dst[1], dst[2], dst[3], dst[4] = Clamp01(r), Clamp01(g), Clamp01(b), a or 1
end

local function ReadThemeRGB()
    local hub = _G.ArchmageX
    if hub and type(hub.GetActiveTheme) == "function" then
        local ok, theme = pcall(hub.GetActiveTheme, hub)
        if ok and type(theme) == "table" and PCS.Number(theme.r) and PCS.Number(theme.g) and PCS.Number(theme.b) then
            return theme.r, theme.g, theme.b
        end
    end
    return DEFAULT_ACCENT.r, DEFAULT_ACCENT.g, DEFAULT_ACCENT.b
end

function PCS.RefreshTheme()
    local r, g, b = ReadThemeRGB()
    local br, bg, bb = math_min(1, r * 1.12 + 0.16), math_min(1, g * 1.12 + 0.16), math_min(1, b * 1.12 + 0.16)
    SetRGBA(C.accent,       r, g, b, 1.00)
    SetRGBA(C.accentBright, br, bg, bb, 1.00)
    SetRGBA(C.accentSoft,   r * 0.84 + 0.04, g * 0.84 + 0.04, b * 0.84 + 0.04, 0.92)
    SetRGBA(C.accentDim,    r * 0.60, g * 0.60, b * 0.60, 0.82)
    SetRGBA(C.accentPill,   0.030 + r * 0.155, 0.030 + g * 0.155, 0.040 + b * 0.155, 1.00)
    SetRGBA(C.accentBtn,    0.030 + r * 0.225, 0.030 + g * 0.225, 0.040 + b * 0.225, 1.00)
    SetRGBA(C.accentBtnHov, 0.040 + r * 0.355, 0.040 + g * 0.355, 0.050 + b * 0.355, 1.00)
    SetRGBA(C.accentBtnDn,  0.020 + r * 0.150, 0.020 + g * 0.150, 0.030 + b * 0.150, 1.00)
    SetRGBA(C.btnHover,     0.075 + r * 0.055, 0.082 + g * 0.048, 0.098 + b * 0.050, 1.00)
    SetRGBA(C.thumbScroll,  r * 0.85 + 0.05, g * 0.85 + 0.05, b * 0.85 + 0.05, 0.70)
    SetRGBA(C.thumbScrollH, br, bg, bb, 0.95)
    for _, fn in ipairs(themeHooks) do pcall(fn) end
end

function PCS.SyncTheme()
    local hub = _G.ArchmageX
    if not PCS._themeCb then
        PCS._themeCb = function() PCS.RefreshTheme() end
    end
    if hub and type(hub.OnThemeChange) == "function" then
        pcall(hub.OnThemeChange, hub, PCS._themeCb)
    end
    PCS.RefreshTheme()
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

function UI.Level(target, base, offset)
    if target and target.SetFrameLevel then
        local root = type(base) == "number" and base or (PCS.Read(base and base.GetFrameLevel, base) or 1)
        pcall(target.SetFrameLevel, target, root + (offset or 0))
    end
    return target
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

function UI.CornerTicks(target, color, lenH, lenV, thickness, inset, levelOffset)
    local overlay = CreateFrame("Frame", nil, target)
    overlay:SetAllPoints(target)
    if overlay.EnableMouse then overlay:EnableMouse(false) end
    UI.Level(overlay, target, levelOffset or 10)
    local lh, lv, t, i = lenH or 7, lenV or 5, thickness or 1, inset or 2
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

function UI.CardChrome(card, accentColor, edgeSide)
    card.bg = UI.Fill(card, "BACKGROUND", C.card, 0)
    card.bg:SetAllPoints(card)
    card.border = UI.Border(card, C.hairline, 1, "BORDER", 0)
    local sheen = UI.Fill(card, "BORDER", C.sheen, 1)
    sheen:SetPoint("TOPLEFT", card, "TOPLEFT", 1, -1)
    sheen:SetPoint("TOPRIGHT", card, "TOPRIGHT", -1, -1)
    sheen:SetHeight(1)
    if accentColor then
        local bar = UI.Fill(card, "ARTWORK", { accentColor[1], accentColor[2], accentColor[3], 0.88 })
        if edgeSide == "left" then
            bar:SetPoint("TOPLEFT", card, "TOPLEFT", 1, -1)
            bar:SetPoint("BOTTOMLEFT", card, "BOTTOMLEFT", 1, 1)
            bar:SetWidth(2)
        else
            bar:SetPoint("TOPLEFT", card, "TOPLEFT", 1, -1)
            bar:SetPoint("TOPRIGHT", card, "TOPRIGHT", -1, -1)
            bar:SetHeight(2)
        end
        card.accentStripe = bar
    end
    return card
end

function UI.ResizeGrip(parent, size, offset)
    local s, d = size or 14, offset or 2
    local grip = CreateFrame("Button", nil, parent)
    grip:SetSize(s, s)
    grip:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -d, d)
    UI.Level(grip, parent, 5)
    local bars = {}
    local lengths = { 3, 6, 9 }
    for idx, len in ipairs(lengths) do
        local off = (idx - 1) * 3 + 2
        local seg = UI.Fill(grip, "OVERLAY", C.muted)
        seg:SetSize(len, 1)
        seg:SetPoint("BOTTOMRIGHT", grip, "BOTTOMRIGHT", -off, off)
        bars[#bars + 1] = seg
        local cap = UI.Fill(grip, "OVERLAY", C.muted)
        cap:SetSize(1, len)
        cap:SetPoint("BOTTOMRIGHT", grip, "BOTTOMRIGHT", -off, off)
        bars[#bars + 1] = cap
    end
    grip.hovered = false
    local function Paint()
        local col = grip.hovered and C.accentBright or C.muted
        for _, tex in ipairs(bars) do tex:SetColorTexture(unpack(col)) end
    end
    grip:SetScript("OnEnter", function(self) self.hovered = true; Paint() end)
    grip:SetScript("OnLeave", function(self) self.hovered = false; Paint() end)
    UI.OnTheme(Paint)
    Paint()
    return grip
end

function UI.ScrollBar(parent, orientation, width, height, changed)
    local isHoriz = orientation == "HORIZONTAL"
    local slider = CreateFrame("Slider", nil, parent)
    slider:SetSize(width, height)
    slider:SetOrientation(orientation)
    slider.bg = UI.Fill(slider, "BACKGROUND", C.well)
    slider.bg:SetAllPoints(slider)
    slider.border = UI.Border(slider, C.hairline, 1, "BORDER", 0)
    local thumb = UI.Fill(slider, "OVERLAY", C.thumbScroll)
    if isHoriz then thumb:SetSize(28, math_max(4, height - 2)) else thumb:SetSize(math_max(4, width - 2), 36) end
    slider:SetThumbTexture(thumb)
    slider.thumb = thumb
    slider:SetMinMaxValues(0, 0)
    slider:SetValueStep(1)
    if slider.SetObeyStepOnDrag then slider:SetObeyStepOnDrag(true) end
    slider:SetValue(0)
    slider:EnableMouse(true)
    slider:SetScript("OnValueChanged", changed)
    slider.hovered = false
    local function Paint()
        thumb:SetColorTexture(unpack(slider.hovered and C.thumbScrollH or C.thumbScroll))
        slider.border:SetColor(slider.hovered and C.border or C.hairline)
    end
    function slider:UpdateThumb(viewSpan, contentSpan)
        local ratio = math_max(0.10, math_min(0.85, (viewSpan or 1) / math_max(1, contentSpan or 1)))
        if isHoriz then
            local barLen = PCS.Read(slider.GetWidth, slider) or width or viewSpan
            thumb:SetWidth(math_max(26, math_floor(barLen * ratio)))
            thumb:SetHeight(math_max(4, (PCS.Read(slider.GetHeight, slider) or height) - 2))
        else
            local barLen = PCS.Read(slider.GetHeight, slider) or height or viewSpan
            thumb:SetHeight(math_max(26, math_floor(barLen * ratio)))
            thumb:SetWidth(math_max(4, (PCS.Read(slider.GetWidth, slider) or width) - 2))
        end
    end
    slider:SetScript("OnEnter", function() slider.hovered = true; Paint() end)
    slider:SetScript("OnLeave", function() slider.hovered = false; Paint() end)
    UI.OnTheme(Paint)
    Paint()
    return slider
end

local function Font(parent, text, size)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    local path = PCS.Read(GameFontNormal and GameFontNormal.GetFont, GameFontNormal)
    if type(path) ~= "string" or path == "" then path = fontPath end
    if not fs:SetFont(path, size or 11, "") then fs:SetFont(fontPath, size or 11, "") end
    fs:SetTextColor(unpack(C.text))
    if fs.SetShadowOffset then fs:SetShadowOffset(1, -1) end
    if fs.SetShadowColor then fs:SetShadowColor(0, 0, 0, 0.85) end
    fs:SetText(text or "")
    return fs
end

local function Panel(frame, alpha, opts)
    opts = opts or {}
    local hullAlpha = alpha or C.hull[4]
    frame.bg = UI.Fill(frame, "BACKGROUND", { C.hull[1], C.hull[2], C.hull[3], hullAlpha }, 0)
    frame.bg:SetAllPoints(frame)
    frame.outerBorder = UI.Border(frame, C.black, 1, "BORDER", 0)
    frame.innerBorder = UI.Border(frame, C.border, 1, "BORDER", 1)
    if opts.crown ~= false then
        frame.topStripe = UI.Fill(frame, "OVERLAY", C.accent)
        frame.topStripe:SetPoint("TOPLEFT", frame, "TOPLEFT", 2, -2)
        frame.topStripe:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -2, -2)
        frame.topStripe:SetHeight(2)
    end
    if opts.corners then
        frame.cornerTicks = UI.CornerTicks(frame, C.accentDim, 7, 5, 1, 2, 10)
    end
    if opts.headerH then
        local hdr = UI.Fill(frame, "BACKGROUND", C.chrome, 1)
        hdr:SetPoint("TOPLEFT", frame, "TOPLEFT", 2, -4)
        hdr:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -2, -4)
        hdr:SetHeight(opts.headerH)
        local line = UI.Fill(frame, "BORDER", C.hairline, 2)
        line:SetPoint("TOPLEFT", frame, "TOPLEFT", 2, -(4 + opts.headerH))
        line:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -2, -(4 + opts.headerH))
        line:SetHeight(1)
        frame.headerBg = hdr
        if opts.emblem ~= false then
            if opts.headerH >= 34 then
                local size = math_min(26, opts.headerH - 8)
                local sock = CreateFrame("Frame", nil, frame)
                sock:SetPoint("TOPLEFT", frame, "TOPLEFT", 12, -(4 + math_floor((opts.headerH - size) / 2)))
                sock:SetSize(size, size)
                UI.Level(sock, frame, 4)
                UI.Fill(sock, "BACKGROUND", C.black):SetAllPoints(sock)
                sock.border = UI.Border(sock, C.accentDim, 1, "BORDER", 0)
                local tex = sock:CreateTexture(nil, "ARTWORK")
                tex:SetPoint("TOPLEFT", sock, "TOPLEFT", 1, -1)
                tex:SetPoint("BOTTOMRIGHT", sock, "BOTTOMRIGHT", -1, 1)
                tex:SetTexture("Interface\\AddOns\\LevelTracker\\Icon")
                if tex.SetTexCoord then tex:SetTexCoord(0.03, 0.97, 0.03, 0.97) end
                frame.headerIcon = sock
            else
                local emblemH = math_min(16, math_max(10, opts.headerH - 16))
                local emblem = UI.Fill(frame, "BORDER", C.accent, 3)
                emblem:SetPoint("TOPLEFT", frame, "TOPLEFT", 14, -(4 + math_floor((opts.headerH - emblemH) / 2)))
                emblem:SetSize(3, emblemH)
                frame.emblem = emblem
            end
        end
    end
    if opts.bandY and opts.bandH then
        local band = UI.Fill(frame, "BACKGROUND", C.surface, 1)
        band:SetPoint("TOPLEFT", frame, "TOPLEFT", 2, opts.bandY)
        band:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -2, opts.bandY)
        band:SetHeight(opts.bandH)
        local bot = UI.Fill(frame, "BORDER", C.hairline, 2)
        bot:SetPoint("TOPLEFT", frame, "TOPLEFT", 2, opts.bandY - opts.bandH)
        bot:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -2, opts.bandY - opts.bandH)
        bot:SetHeight(1)
        frame.bandBg = band
    end
    if opts.footerH then
        local ftr = UI.Fill(frame, "BACKGROUND", C.chrome, 1)
        ftr:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 2, 2)
        ftr:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -2, 2)
        ftr:SetHeight(opts.footerH)
        local fLine = UI.Fill(frame, "BORDER", C.hairline, 2)
        fLine:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 2, 2 + opts.footerH)
        fLine:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -2, 2 + opts.footerH)
        fLine:SetHeight(1)
        frame.footerBg = ftr
    end
    UI.OnTheme(function()
        if frame.topStripe then frame.topStripe:SetColorTexture(unpack(C.accent)) end
        if frame.cornerTicks then frame.cornerTicks:SetColor(C.accentDim) end
        if frame.emblem then frame.emblem:SetColorTexture(unpack(C.accent)) end
        if frame.headerIcon then frame.headerIcon.border:SetColor(C.accentDim) end
    end)
end

local function Button(parent, label, width, click)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(width, 20)
    button.enabled = true
    local bg = UI.Fill(button, "BACKGROUND", C.btn)
    bg:SetAllPoints(button)
    button.bg = bg
    local border = UI.Border(button, C.hairline, 1, "BORDER", 0)
    local sheen = UI.Fill(button, "BORDER", C.sheen, 1)
    sheen:SetPoint("TOPLEFT", button, "TOPLEFT", 1, -1)
    sheen:SetPoint("TOPRIGHT", button, "TOPRIGHT", -1, -1)
    sheen:SetHeight(1)
    local accentBar = UI.Fill(button, "OVERLAY", C.accentBright)
    accentBar:SetPoint("TOPLEFT", button, "TOPLEFT", 1, -1)
    accentBar:SetPoint("BOTTOMLEFT", button, "BOTTOMLEFT", 1, 1)
    accentBar:SetWidth(2)
    accentBar:Hide()
    local text = Font(button, label, 10)
    text:SetPoint("CENTER", button, "CENTER", 0, 0)
    button.label = text
    button.border, button.sheen, button.accentBar = border, sheen, accentBar

    local function PlaceAccentBar(style)
        accentBar:ClearAllPoints()
        if style == "tab" then
            accentBar:SetPoint("BOTTOMLEFT", button, "BOTTOMLEFT", 1, 1)
            accentBar:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -1, 1)
            accentBar:SetHeight(2)
        else
            accentBar:SetPoint("TOPLEFT", button, "TOPLEFT", 1, -1)
            accentBar:SetPoint("BOTTOMLEFT", button, "BOTTOMLEFT", 1, 1)
            accentBar:SetWidth(2)
        end
    end

    function button:PaintState()
        local hov, down, on = self.hovered == true, self.pressed == true, self.active == true
        local style = self.uiStyle or "default"
        if self.semanticRGB then
            local r, g, b = self.semanticRGB[1], self.semanticRGB[2], self.semanticRGB[3]
            if on then
                bg:SetColorTexture(0.03 + r * (hov and 0.20 or 0.14), 0.035 + g * (hov and 0.20 or 0.14), 0.045 + b * (hov and 0.20 or 0.14), 1)
                border:SetColor({ r * 0.68 + 0.08, g * 0.68 + 0.08, b * 0.68 + 0.08, 0.95 })
                accentBar:SetColorTexture(r, g, b, 1)
                accentBar:Show()
                text:SetTextColor(unpack(C.text))
            else
                bg:SetColorTexture(unpack(down and C.btnDown or (hov and C.cardHover or C.btn)))
                border:SetColor(hov and C.border or C.hairline)
                accentBar:SetColorTexture(r * 0.45, g * 0.45, b * 0.45, 0.85)
                accentBar:Show()
                text:SetTextColor(unpack(hov and C.text or C.muted))
            end
        elseif style == "close" then
            bg:SetColorTexture(unpack(down and C.btnDown or (hov and C.closeHover or C.btn)))
            border:SetColor(hov and C.closeBorder or C.hairline)
            accentBar:Hide()
            text:SetTextColor(unpack(hov and { 1, 1, 1, 1 } or C.btnText))
        elseif style == "accent" then
            bg:SetColorTexture(unpack(down and C.accentBtnDn or (hov and C.accentBtnHov or C.accentBtn)))
            border:SetColor(hov and C.accentBright or C.accentSoft)
            accentBar:Hide()
            text:SetTextColor(1, 1, 1, 1)
        elseif style == "tab" then
            if on then
                bg:SetColorTexture(unpack(hov and C.cardHover or C.surface))
                border:SetColor(C.border)
                accentBar:SetColorTexture(unpack(C.accentBright))
                accentBar:Show()
                text:SetTextColor(unpack(C.text))
            else
                bg:SetColorTexture(unpack(hov and C.btnHover or { C.hull[1], C.hull[2], C.hull[3], 0.65 }))
                border:SetColor(hov and C.border or C.hairline)
                accentBar:Hide()
                text:SetTextColor(unpack(hov and C.text or C.muted))
            end
        else
            if on then
                bg:SetColorTexture(unpack(down and C.accentBtnDn or (hov and C.accentBtnHov or C.accentPill)))
                border:SetColor(hov and C.accentBright or C.accentSoft)
                accentBar:SetColorTexture(unpack(C.accentBright))
                accentBar:Show()
                text:SetTextColor(unpack(C.text))
            else
                bg:SetColorTexture(unpack(down and C.btnDown or (hov and C.btnHover or C.btn)))
                border:SetColor(hov and C.accentDim or C.hairline)
                accentBar:Hide()
                text:SetTextColor(unpack(hov and C.text or C.btnText))
            end
        end
    end

    function button:SetUIStyle(style)
        self.uiStyle = style or "default"
        PlaceAccentBar(self.uiStyle)
        self:PaintState()
    end

    function button:SetSemanticColor(rgb, selected)
        self.semanticRGB = rgb
        self.active = selected == true
        PlaceAccentBar("default")
        self:PaintState()
    end

    local origSetEnabled = button.SetEnabled
    function button:SetEnabled(enabled)
        if origSetEnabled then origSetEnabled(self, enabled) end
        self.enabled = enabled == true
        if text.SetAlpha then text:SetAlpha(self.enabled and 1 or 0.42) end
    end

    button:SetScript("OnEnter", function(self) self.hovered = true; self:PaintState() end)
    button:SetScript("OnLeave", function(self) self.hovered = false; self.pressed = false; self:PaintState() end)
    button:SetScript("OnMouseDown", function(self) self.pressed = true; self:PaintState() end)
    button:SetScript("OnMouseUp", function(self) self.pressed = false; self:PaintState() end)
    button:SetScript("OnClick", click)
    UI.OnTheme(function() button:PaintState() end)
    button:PaintState()
    return button
end

local function Put(fs, text)
    if fs.cached ~= text then fs:SetText(text); fs.cached = text end
end

PCS.UIFont, PCS.UIPanel, PCS.UIButton, PCS.PutUI = Font, Panel, Button, Put

function PCS.ToolbarButton(parent, label, width, click)
    return Button(parent, label, width, click)
end

function PCS.HighlightTrackerButton(button, active)
    if not button then return end
    button.active = active == true
    if button.PaintState then
        button:PaintState()
    elseif active then
        button.bg:SetColorTexture(unpack(C.accentPill)); button.label:SetTextColor(unpack(C.text))
    else
        button.bg:SetColorTexture(unpack(C.btn)); button.label:SetTextColor(unpack(C.btnText))
    end
end

function PCS.FormatPlayedTime(seconds)
    if not PCS.Number(seconds) then return "--" end
    seconds=math.floor(math.max(0,seconds))
    local days=math.floor(seconds/86400)
    return (days>0 and PCS.FormatNumber(days).."d " or "")..string.format("%dh %02dm %02ds",
        math.floor(seconds/3600)%24,math.floor(seconds/60)%60,seconds%60)
end

