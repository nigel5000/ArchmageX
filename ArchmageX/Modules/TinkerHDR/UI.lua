local _, _AMX = ...; local T = _AMX and _AMX.Module and _AMX.Module("TinkerHDR") or _AMX
local unpack = unpack or table.unpack
local abs, floor, max, min = math.abs, math.floor, math.max, math.min
local FONT_PATH = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"

local DEFAULT_ACCENT = { r = 0.910, g = 0.129, b = 0.153 }
local C = {
    black        = { 0.000, 0.000, 0.000, 1.00 },
    hull         = { 0.028, 0.032, 0.041, 1.00 },
    chrome       = { 0.048, 0.054, 0.068, 1.00 },
    well         = { 0.018, 0.021, 0.028, 1.00 },
    card         = { 0.046, 0.052, 0.064, 1.00 },
    cardHover    = { 0.088, 0.082, 0.100, 1.00 },
    cardDim      = { 0.034, 0.038, 0.048, 1.00 },
    border       = { 0.188, 0.206, 0.244, 0.96 },
    hairline     = { 0.118, 0.130, 0.158, 0.90 },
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
    onTrack      = { 0.275, 0.047, 0.063, 1.00 },
    onEdge       = { 0.960, 0.220, 0.247, 0.92 },
    offTrack     = { 0.047, 0.051, 0.063, 1.00 },
    offEdge      = { 0.200, 0.216, 0.251, 1.00 },
    thumbOn      = { 0.980, 0.945, 0.945, 1.00 },
    thumbOff     = { 0.560, 0.592, 0.655, 1.00 },
    sheen        = { 1.000, 1.000, 1.000, 0.05 },
    text         = { 0.945, 0.957, 0.973, 1.00 },
    muted        = { 0.600, 0.635, 0.695, 1.00 },
    dim          = { 0.440, 0.472, 0.532, 1.00 },
    green        = { 0.173, 0.847, 0.471, 1.00 },
    greenBg      = { 0.048, 0.148, 0.092, 1.00 },
    greenBorder  = { 0.173, 0.690, 0.388, 0.88 },
    amber        = { 0.961, 0.722, 0.180, 1.00 },
    amberBg      = { 0.165, 0.118, 0.032, 1.00 },
    amberBorder  = { 0.820, 0.580, 0.140, 0.90 },
    trackBg      = { 0.036, 0.040, 0.052, 1.00 },
}

local UI = { C = C }
T.UI = UI
local themeHooks = {}
local suppressSliderEvent = false
local syncingScroll = false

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
        if ok and type(theme) == "table" and T.Number(theme.r) and T.Number(theme.g) and T.Number(theme.b) then
            return theme.r, theme.g, theme.b
        end
    end
    return DEFAULT_ACCENT.r, DEFAULT_ACCENT.g, DEFAULT_ACCENT.b
end

function T.RefreshTheme()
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
    SetRGBA(C.cardHover,    0.056 + r * 0.048, 0.062 + g * 0.040, 0.076 + b * 0.044, 1.00)
    SetRGBA(C.btnHover,     0.110 + r * 0.055, 0.116 + g * 0.048, 0.134 + b * 0.050, 1.00)
    SetRGBA(C.onTrack,      0.018 + r * 0.285, 0.018 + g * 0.285, 0.024 + b * 0.285, 1.00)
    SetRGBA(C.onEdge,       r * 1.06 + 0.04, g * 1.06 + 0.04, b * 1.06 + 0.04, 0.92)
    SetRGBA(C.thumbOn,      0.920 + r * 0.07, 0.920 + g * 0.07, 0.920 + b * 0.07, 1.00)
    for _, fn in ipairs(themeHooks) do pcall(fn) end
end

function T.SyncTheme()
    local hub = _G.ArchmageX
    if not T._themeCb then
        T._themeCb = function() T.RefreshTheme() end
    end
    if hub and type(hub.OnThemeChange) == "function" then
        pcall(hub.OnThemeChange, hub, T._themeCb)
    end
    T.RefreshTheme()
end

---------------------------------------------------------------------------
-- Procedural SpaceX / Roadster UI primitives
---------------------------------------------------------------------------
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
        local root = type(base) == "number" and base or (T.Read(base and base.GetFrameLevel, base) or 1)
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

local function AlloyButton(parent, labelText, width, height, click, style, fontSize)
    local btn = CreateFrame("Button", nil, parent)
    btn:SetSize(width, height or 22)
    btn:EnableMouse(true)
    local isAccent = style == "accent"
    local bg = Fill(btn, "BACKGROUND", isAccent and C.accentBtn or C.btn)
    bg:SetAllPoints()
    local sheen = Fill(btn, "BORDER", C.sheen)
    sheen:SetPoint("TOPLEFT", 1, -1); sheen:SetPoint("TOPRIGHT", -1, -1); sheen:SetHeight(1)
    local border = Border(btn, isAccent and C.accentSoft or C.border, 1, "BORDER", 0)
    local text = Font(btn, fontSize or 10.5, C.text, "CENTER")
    text:SetPoint("LEFT", 4, 0); text:SetPoint("RIGHT", -4, 0)
    text:SetText(labelText or "")
    btn.bg, btn.border, btn.text = bg, border, text
    local hovered, active, dimmed = false, false, false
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
        if btn.SetAlpha then btn:SetAlpha(dimmed and 0.45 or 1.0) end
    end
    function btn:SetText(value) text:SetText(value) end
    function btn:SetActive(flag) active = flag == true; Paint() end
    function btn:IsActive() return active end
    function btn:SetDimmed(flag) dimmed = flag == true; Paint() end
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

local function ToggleSwitch(parent, onToggle)
    local sw = CreateFrame("Button", nil, parent)
    sw:SetSize(40, 18)
    sw:EnableMouse(true)
    local track = Fill(sw, "BACKGROUND", C.offTrack); track:SetAllPoints()
    local border = Border(sw, C.offEdge, 1, "BORDER", 0)
    local thumb = Fill(sw, "OVERLAY", C.thumbOff)
    thumb:SetSize(14, 12)
    sw.track, sw.border, sw.thumb = track, border, thumb
    local state, hovered, dimmed = false, false, false

    local function Paint()
        if state then
            track:SetColorTexture(unpack(C.onTrack))
            border:SetColor(hovered and C.accentBright or C.onEdge)
            thumb:SetColorTexture(unpack(C.thumbOn))
            thumb:ClearAllPoints()
            thumb:SetPoint("RIGHT", sw, "RIGHT", -3, 0)
        else
            track:SetColorTexture(unpack(C.offTrack))
            border:SetColor(hovered and C.accentSoft or C.offEdge)
            thumb:SetColorTexture(unpack(C.thumbOff))
            thumb:ClearAllPoints()
            thumb:SetPoint("LEFT", sw, "LEFT", 3, 0)
        end
        if sw.SetAlpha then sw:SetAlpha(dimmed and 0.50 or 1.0) end
    end

    function sw:SetChecked(flag) state = flag == true; Paint() end
    function sw:GetChecked() return state end
    function sw:SetDimmed(flag) dimmed = flag == true; Paint() end
    sw:SetScript("OnEnter", function() hovered = true; Paint() end)
    sw:SetScript("OnLeave", function() hovered = false; Paint() end)
    sw:SetScript("OnClick", function()
        state = not state
        Paint()
        if type(onToggle) == "function" then onToggle(state) end
    end)
    OnTheme(Paint)
    Paint()
    return sw
end

local function ShowCVarTooltip(owner, def)
    if not GameTooltip or (GameTooltip.IsForbidden and GameTooltip:IsForbidden()) then return end
    local prof = T.GetEditingProfile()
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:SetText(def.label, 1, 1, 1)
    if def.tip then
        GameTooltip:AddLine(def.tip, 0.82, 0.86, 0.92, true)
    end
    local imp = T.GetImpactMeta(def)
    GameTooltip:AddLine("FPS Impact: " .. imp.label, imp.color[1], imp.color[2], imp.color[3])
    if def.lowerIsBetter then
        GameTooltip:AddLine("Lower value = higher detail.", 0.65, 0.85, 0.98, true)
    elseif def.kind ~= "toggle" then
        GameTooltip:AddLine("Higher value = richer detail / stronger effect.", 0.65, 0.85, 0.98, true)
    end
    local val, inherited = T.GetProfileDisplayValue(def.cvar, prof)
    if T.Number(val) then
        local tag = inherited and " (inherits World)" or ""
        GameTooltip:AddLine("Profile value: " .. T.FormatDisplayValue(def, val) .. tag, 0.94, 0.95, 0.98)
    end
    local targetCvar = (prof == "raid" and T.GetRaidCVar(def)) or def.cvar
    local gameDef = T.GetCVarDefaultNumber(targetCvar) or T.GetCVarDefaultNumber(def.cvar)
    if T.Number(gameDef) then
        GameTooltip:AddLine("Game default: " .. T.FormatDisplayValue(def, gameDef), 0.62, 0.68, 0.76)
    end
    local origRaw = T.db and T.db.orig and T.db.orig[targetCvar]
    if origRaw and origRaw ~= false then
        GameTooltip:AddLine("Pre-TinkerHDR original: " .. T.FormatDisplayValue(def, tonumber(origRaw)), 0.96, 0.76, 0.28)
    end
    local rname = T.GetRaidCVar(def)
    local cvarLine = rname and ("CVar: " .. def.cvar .. "  (Raid: " .. rname .. ")") or ("CVar: " .. def.cvar .. "  (Global)")
    GameTooltip:AddLine(cvarLine, 0.50, 0.54, 0.62)
    GameTooltip:Show()
end

local function HideTooltip()
    if GameTooltip and not (GameTooltip.IsForbidden and GameTooltip:IsForbidden()) then
        GameTooltip:Hide()
    end
end

local function ShowSimpleTooltip(owner, title, lines)
    if not GameTooltip or (GameTooltip.IsForbidden and GameTooltip:IsForbidden()) then return end
    GameTooltip:SetOwner(owner, "ANCHOR_TOP")
    GameTooltip:SetText(title, 1, 1, 1)
    for _, line in ipairs(lines or {}) do
        GameTooltip:AddLine(line[1], line[2] or 0.82, line[3] or 0.86, line[4] or 0.92, line[5] ~= false)
    end
    GameTooltip:Show()
end

local function SavePosition(frame)
    if not T.db then return end
    local cx, cy = T.Read(frame.GetCenter, frame)
    local ux, uy = T.Read(UIParent.GetCenter, UIParent)
    if T.Number(cx) and T.Number(cy) and T.Number(ux) and T.Number(uy) then
        T.db.x, T.db.y = floor(cx - ux + 0.5), floor(cy - uy + 0.5)
    end
end

function T.ResetPosition()
    if not T.window then return end
    T.window:ClearAllPoints()
    T.window:SetPoint("CENTER", UIParent, "CENTER", T.db and T.db.x or 0, T.db and T.db.y or 0)
end

---------------------------------------------------------------------------
-- Control Row Factory (reusable pool inside scrollable right deck)
---------------------------------------------------------------------------
local ROW_HEIGHT = 50
local ROW_GAP = 6

local function AcquireRow(w, idx)
    local row = w.rows[idx]
    if row then return row end

    row = CreateFrame("Frame", nil, w.content)
    row:SetHeight(ROW_HEIGHT)
    row:EnableMouse(true)
    row.bg = Fill(row, "BACKGROUND", C.card); row.bg:SetAllPoints()
    row.border = Border(row, C.hairline, 1, "BORDER", 0)
    row.impactBar = Fill(row, "OVERLAY", T.IMPACT_META.low.color)
    row.impactBar:SetPoint("TOPLEFT", 1, -1); row.impactBar:SetPoint("BOTTOMLEFT", 1, 1); row.impactBar:SetWidth(3)
    row.modPip = Fill(row, "OVERLAY", C.accent)
    row.modPip:SetPoint("TOPRIGHT", -1, -2); row.modPip:SetPoint("BOTTOMRIGHT", -1, 2); row.modPip:SetWidth(2)
    row.modPip:Hide()

    row.label = Font(row, 11.5, C.text, "LEFT")
    row.label:SetPoint("TOPLEFT", 12, -9)
    row.label:SetWidth(264)

    row.sub = Font(row, 9.5, C.dim, "LEFT")
    row.sub:SetPoint("BOTTOMLEFT", 12, 9)
    row.sub:SetWidth(268)

    row.toggle = ToggleSwitch(row, function(checked)
        if row.def then T.RequestChange(row.def.cvar, checked and 1 or 0) end
    end)
    row.toggle:SetPoint("RIGHT", -14, 0)
    row.toggle:Hide()

    row.choiceHost = CreateFrame("Frame", nil, row)
    row.choiceHost:SetPoint("RIGHT", -12, 0)
    row.choiceHost:SetSize(308, 24)
    row.choiceHost:Hide()
    row.choiceBtns = {}

    row.sliderHost = CreateFrame("Frame", nil, row)
    row.sliderHost:SetPoint("RIGHT", -12, 0)
    row.sliderHost:SetSize(312, 28)
    row.sliderHost:Hide()

    row.minusBtn = AlloyButton(row.sliderHost, "-", 20, 20, function()
        local d = row.def
        if not d then return end
        local fine = type(IsShiftKeyDown) == "function" and T.Read(IsShiftKeyDown) == true
        local step = (fine and d.fineStep) or d.step or 1
        local cur = T.GetLiveValue(d.cvar) or d.lo
        T.RequestChange(d.cvar, cur - step, { fine = fine })
    end, nil, 11)
    row.minusBtn:SetPoint("LEFT", 0, 0)

    row.plusBtn = AlloyButton(row.sliderHost, "+", 20, 20, function()
        local d = row.def
        if not d then return end
        local fine = type(IsShiftKeyDown) == "function" and T.Read(IsShiftKeyDown) == true
        local step = (fine and d.fineStep) or d.step or 1
        local cur = T.GetLiveValue(d.cvar) or d.lo
        T.RequestChange(d.cvar, cur + step, { fine = fine })
    end, nil, 11)
    row.plusBtn:SetPoint("LEFT", 204, 0)

    local sl = CreateFrame("Slider", nil, row.sliderHost)
    sl:SetOrientation("HORIZONTAL")
    sl:SetPoint("LEFT", row.minusBtn, "RIGHT", 6, 0)
    sl:SetPoint("RIGHT", row.plusBtn, "LEFT", -6, 0)
    sl:SetHeight(18)
    sl:EnableMouse(true)
    if sl.SetObeyStepOnDrag then sl:SetObeyStepOnDrag(true) end
    if sl.SetHitRectInsets then sl:SetHitRectInsets(0, 0, -4, -4) end
    sl.trackBg = Fill(sl, "BACKGROUND", C.trackBg)
    sl.trackBg:SetPoint("LEFT", 0, 0); sl.trackBg:SetPoint("RIGHT", 0, 0); sl.trackBg:SetHeight(4)
    sl.trackBorder = Border(sl, C.hairline, 1, "BORDER", 0)
    sl.fill = Fill(sl, "ARTWORK", C.accent)
    sl.fill:SetPoint("LEFT", sl.trackBg, "LEFT", 0, 0)
    sl.fill:SetHeight(4)
    sl.fill:SetWidth(1)
    local thumb = Fill(sl, "OVERLAY", C.thumbOn)
    thumb:SetSize(10, 14)
    sl:SetThumbTexture(thumb)
    sl.thumb = thumb
    row.slider = sl

    row.valueText = Font(row.sliderHost, 10.5, C.text, "RIGHT")
    row.valueText:SetPoint("LEFT", row.plusBtn, "RIGHT", 6, 0)
    row.valueText:SetPoint("RIGHT", 0, 0)

    local function UpdateSliderFill(d, val)
        if not d then return end
        local span = max(0.0001, (d.hi or 1) - (d.lo or 0))
        local pct = Clamp01(((val or d.lo) - d.lo) / span)
        local trackW = max(1, (T.Read(sl.GetWidth, sl) or 172))
        sl.fill:SetWidth(max(1, floor(trackW * pct + 0.5)))
    end
    row.UpdateSliderFill = UpdateSliderFill

    sl:SetScript("OnMouseDown", function(self) self._dragging = true end)
    sl:SetScript("OnMouseUp", function(self) self._dragging = false end)
    sl:SetScript("OnHide", function(self) self._dragging = false end)
    sl:SetScript("OnValueChanged", function(_, v, userInput)
        if suppressSliderEvent or userInput == false or not row.def then return end
        local snapped = T.ClampUserValue(row.def, v, false)
        if T.Number(snapped) then
            row.valueText:SetText(T.FormatDisplayValue(row.def, snapped))
            UpdateSliderFill(row.def, snapped)
            T.RequestChange(row.def.cvar, snapped, { fromSlider = true })
        end
    end)

    row:SetScript("OnEnter", function()
        row.hovered = true
        row.bg:SetColorTexture(unpack(C.cardHover))
        row.border:SetColor(C.accentDim)
        if row.def then ShowCVarTooltip(row, row.def) end
    end)
    row:SetScript("OnLeave", function()
        row.hovered = false
        row.bg:SetColorTexture(unpack(C.card))
        row.border:SetColor(row.isMod and C.accentDim or C.hairline)
        HideTooltip()
    end)

    OnTheme(function()
        row.modPip:SetColorTexture(unpack(C.accent))
        sl.fill:SetColorTexture(unpack(C.accent))
        sl.thumb:SetColorTexture(unpack(C.thumbOn))
        if row.hovered then
            row.bg:SetColorTexture(unpack(C.cardHover))
            row.border:SetColor(C.accentDim)
        else
            row.border:SetColor(row.isMod and C.accentDim or C.hairline)
        end
    end)

    w.rows[idx] = row
    return row
end

---------------------------------------------------------------------------
-- Main Flight-Deck Window (860 x 588)
---------------------------------------------------------------------------
local function UpdateScrollVisual(w)
    if not w or not w.scroll or not w.scrollbar then return end
    if w.scroll.UpdateScrollChildRect then pcall(w.scroll.UpdateScrollChildRect, w.scroll) end
    local viewH = max(40, T.Read(w.scroll.GetHeight, w.scroll) or 300)
    local contentH = max(viewH, T.Read(w.content.GetHeight, w.content) or viewH)
    local nativeRange = T.Read(w.scroll.GetVerticalScrollRange, w.scroll) or 0
    local range = max(T.Number(nativeRange) and nativeRange or 0, max(0, contentH - viewH))
    if range <= 1 then
        syncingScroll = true
        w.scrollbar:SetMinMaxValues(0, 0)
        w.scrollbar:SetValue(0)
        syncingScroll = false
        w.scrollbar:Hide()
        w.scroll:SetVerticalScroll(0)
        return
    end
    w.scrollbar:Show()
    local cur = max(0, min(range, T.Read(w.scroll.GetVerticalScroll, w.scroll) or 0))
    local trackH = max(24, (T.Read(w.scrollbar.GetHeight, w.scrollbar) or 300) - 4)
    local thumbH = max(24, min(trackH, floor(trackH * (viewH / contentH) + 0.5)))
    w.scrollThumb:SetHeight(thumbH)
    syncingScroll = true
    w.scrollbar:SetMinMaxValues(0, range)
    w.scrollbar:SetValue(cur)
    syncingScroll = false
    w.scroll:SetVerticalScroll(cur)
end

local function BuildWindow()
    if T.window then return T.window end
    if not T.db then T.LoadSettings() end

    local w = CreateFrame("Frame", "TinkerHDRFrame", UIParent)
    T.window = w
    w:SetSize(860, 588)
    w:SetPoint("CENTER", UIParent, "CENTER", T.db.x or 0, T.db.y or 0)
    w:SetFrameStrata("MEDIUM")
    if ArchmageX and ArchmageX.MakeToplevel then
        ArchmageX.MakeToplevel(w)
    elseif w.SetToplevel then
        w:SetToplevel(true)
    end
    w:SetClampedToScreen(true)
    w:SetMovable(true)
    w:EnableMouse(true)
    w:Hide()

    if type(UISpecialFrames) == "table" then
        local exists = false
        for _, name in ipairs(UISpecialFrames) do
            if name == "TinkerHDRFrame" then exists = true; break end
        end
        if not exists then table.insert(UISpecialFrames, "TinkerHDRFrame") end
    end

    w.bg = Fill(w, "BACKGROUND", C.hull); w.bg:SetAllPoints()
    w.outerBorder = Border(w, C.black, 1, "BORDER", 0)
    w.innerBorder = Border(w, C.border, 1, "BORDER", 1)
    w.topStripe = Fill(w, "OVERLAY", C.accent)
    w.topStripe:SetPoint("TOPLEFT", 1, -1); w.topStripe:SetPoint("TOPRIGHT", -1, -1); w.topStripe:SetHeight(2)
    w.cornerTicks = CornerTicks(w, C.accentSoft, 10, 8, 1, 2, 10)

    -- Header bar (50px)
    local header = CreateFrame("Frame", nil, w)
    header:SetPoint("TOPLEFT", 2, -3); header:SetPoint("TOPRIGHT", -2, -3); header:SetHeight(50)
    header:EnableMouse(true)
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart", function() w:StartMoving() end)
    header:SetScript("OnDragStop", function() w:StopMovingOrSizing(); SavePosition(w) end)
    header.bg = Fill(header, "BACKGROUND", C.chrome); header.bg:SetAllPoints()
    header.sep = Fill(header, "BORDER", C.hairline)
    header.sep:SetPoint("BOTTOMLEFT", 0, 0); header.sep:SetPoint("BOTTOMRIGHT", 0, 0); header.sep:SetHeight(1)
    w.header = header

    local iconSocket = CreateFrame("Frame", nil, header)
    iconSocket:SetSize(32, 32); iconSocket:SetPoint("LEFT", 12, 0)
    iconSocket.bg = Fill(iconSocket, "BACKGROUND", C.black); iconSocket.bg:SetAllPoints()
    iconSocket.border = Border(iconSocket, C.accentDim, 1, "BORDER", 0)
    local iconTex = iconSocket:CreateTexture(nil, "ARTWORK")
    iconTex:SetPoint("TOPLEFT", 1, -1); iconTex:SetPoint("BOTTOMRIGHT", -1, 1)
    iconTex:SetTexture("Interface\\AddOns\\ArchmageX\\Modules\\TinkerHDR\\Icon")
    iconTex:SetTexCoord(0.03, 0.97, 0.03, 0.97)
    w.iconSocket = iconSocket

    w.titleText = Font(header, 14, C.text, "LEFT")
    w.titleText:SetPoint("TOPLEFT", iconSocket, "TOPRIGHT", 10, -1)
    w.titleText:SetText("TINKERHDR")

    local verPill = CreateFrame("Frame", nil, header)
    verPill:SetSize(48, 16); verPill:SetPoint("LEFT", w.titleText, "RIGHT", 8, 0)
    verPill.bg = Fill(verPill, "BACKGROUND", C.accentPill); verPill.bg:SetAllPoints()
    verPill.border = Border(verPill, C.accentDim, 1, "BORDER", 0)
    verPill.text = Font(verPill, 9.5, C.text, "CENTER"); verPill.text:SetPoint("CENTER", 0, 0)
    verPill.text:SetText("v" .. T.version)
    w.verPill = verPill

    w.subtitle = Font(header, 10, C.muted, "LEFT")
    w.subtitle:SetPoint("BOTTOMLEFT", iconSocket, "BOTTOMRIGHT", 10, 1)
    w.subtitle:SetText("Advanced HDR & Render Telemetry")

    w.closeBtn = CloseButton(header, 22, function() w:Hide() end)
    w.closeBtn:SetPoint("RIGHT", -12, 0)

    local statusPill = CreateFrame("Frame", nil, header)
    statusPill:SetSize(134, 20); statusPill:SetPoint("RIGHT", w.closeBtn, "LEFT", -10, 0)
    statusPill.bg = Fill(statusPill, "BACKGROUND", C.greenBg); statusPill.bg:SetAllPoints()
    statusPill.border = Border(statusPill, C.greenBorder, 1, "BORDER", 0)
    statusPill.text = Font(statusPill, 9.5, C.green, "CENTER"); statusPill.text:SetPoint("CENTER", 0, 0)
    statusPill.text:SetText("LIVE · WORLD")
    w.statusPill = statusPill

    -- Top Utility & Profile Strip (68px = two 34px rows)
    local util = CreateFrame("Frame", nil, w)
    util:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, 0)
    util:SetPoint("TOPRIGHT", header, "BOTTOMRIGHT", 0, 0)
    util:SetHeight(68)
    util.bg = Fill(util, "BACKGROUND", C.hull); util.bg:SetAllPoints()
    util.midSep = Fill(util, "BORDER", C.hairline)
    util.midSep:SetPoint("TOPLEFT", 0, -34); util.midSep:SetPoint("TOPRIGHT", 0, -34); util.midSep:SetHeight(1)
    util.sep = Fill(util, "BORDER", C.hairline)
    util.sep:SetPoint("BOTTOMLEFT", 0, 0); util.sep:SetPoint("BOTTOMRIGHT", 0, 0); util.sep:SetHeight(1)
    w.utilStrip = util

    local function MakeUtilToggle(xOff, labelTxt, cb)
        local sw = ToggleSwitch(util, cb)
        sw:SetPoint("TOPLEFT", xOff, -8)
        local lbl = Font(util, 10.5, C.text, "LEFT")
        lbl:SetPoint("LEFT", sw, "RIGHT", 7, 0)
        lbl:SetText(labelTxt)
        return sw, lbl
    end

    w.keepToggle = MakeUtilToggle(14, "Keep Values", function(v) T.SetKeepValues(v) end)
    w.raidToggle = MakeUtilToggle(148, "Mirror Raid", function(v) T.SetMirrorRaid(v) end)
    w.cityToggle = MakeUtilToggle(278, "City Mode", function(v) T.SetCityMode(v) end)
    w.pauseToggle = MakeUtilToggle(400, "Pause & Compare", function(v) T.SetPaused(v) end)
    w.autoFlushGiToggle = MakeUtilToggle(564, "Auto-Flush GI", function(v) T.SetAutoFlushGI(v) end)
    w.autoFlushGiToggle:HookScript("OnEnter", function(self)
        ShowSimpleTooltip(self, "Auto-Flush Global Illumination", {
            { "Automatically cycles giQuality (Off -> current tier) when returning from Alt-Tab / background FPS cap to clear DX12 temporal GI light blowouts." },
            { "Detects sustained low-FPS background frames (using maxFPSBk) and flushes out of combat without altering saved settings.", 0.65, 0.85, 0.98 },
            { "Slash: /thdr autoflush [on|off]", 0.50, 0.54, 0.62, false },
        })
    end)
    w.autoFlushGiToggle:HookScript("OnLeave", HideTooltip)

    w.overrideSummary = Font(util, 10, C.muted, "RIGHT")
    w.overrideSummary:SetPoint("TOPRIGHT", -14, -11)
    w.overrideSummary:SetText("W:0  C:0  R:0")

    -- Row 2: 3-Profile Editor Switcher (World | City | Raid) + Live Zone Badge
    local profLabel = Font(util, 9.5, C.dim, "LEFT")
    profLabel:SetPoint("BOTTOMLEFT", 14, 11)
    profLabel:SetText("PROFILE:")

    w.profileBtns = {}
    local profSpecs = {
        { key = "world", label = "World", width = 104 },
        { key = "city",  label = "City",  width = 104 },
        { key = "raid",  label = "Raid",  width = 112 },
    }
    local px = 76
    for _, ps in ipairs(profSpecs) do
        local pb = AlloyButton(util, ps.label, ps.width, 22, function()
            T.SetEditingProfile(ps.key)
            if w.scroll then w.scroll:SetVerticalScroll(0) end
        end, nil, 10)
        pb:SetPoint("BOTTOMLEFT", px, 6)
        w.profileBtns[ps.key] = pb
        px = px + ps.width + 6
    end

    w.zoneBadge = Font(util, 10, C.muted, "RIGHT")
    w.zoneBadge:SetPoint("BOTTOMRIGHT", -14, 11)
    w.zoneBadge:SetText("Outside City")

    -- Footer Bar (42px)
    local footer = CreateFrame("Frame", nil, w)
    footer:SetPoint("BOTTOMLEFT", 2, 2); footer:SetPoint("BOTTOMRIGHT", -2, 2); footer:SetHeight(40)
    footer.bg = Fill(footer, "BACKGROUND", C.chrome); footer.bg:SetAllPoints()
    footer.sep = Fill(footer, "BORDER", C.hairline)
    footer.sep:SetPoint("TOPLEFT", 0, 0); footer.sep:SetPoint("TOPRIGHT", 0, 0); footer.sep:SetHeight(1)
    w.footer = footer

    w.undoBtn = AlloyButton(footer, "Undo", 88, 24, function() T.Undo() end, nil, 10)
    w.undoBtn:SetPoint("LEFT", 12, 0)

    w.applyBtn = AlloyButton(footer, "Apply Now", 90, 24, function() T.ApplySaved("manual") end, "accent", 10)
    w.applyBtn:SetPoint("LEFT", w.undoBtn, "RIGHT", 6, 0)

    w.lockBtn = AlloyButton(footer, "Lock Current", 98, 24, function() T.LockCurrentSettings() end, nil, 10)
    w.lockBtn:SetPoint("LEFT", w.applyBtn, "RIGHT", 6, 0)

    w.resetAllBtn = AlloyButton(footer, "Reset All", 84, 24, function() T.ResetAll() end, nil, 10)
    w.resetAllBtn:SetPoint("LEFT", w.lockBtn, "RIGHT", 6, 0)

    w.defaultsAllBtn = AlloyButton(footer, "Game Defaults", 104, 24, function() T.ResetAllToGameDefaults() end, nil, 10)
    w.defaultsAllBtn:SetPoint("LEFT", w.resetAllBtn, "RIGHT", 6, 0)

    w.flushGiBtn = AlloyButton(footer, "Flush GI", 82, 24, function() T.FlushGI("manual") end, nil, 10)
    w.flushGiBtn:SetPoint("LEFT", w.defaultsAllBtn, "RIGHT", 6, 0)
    w.flushGiBtn:HookScript("OnEnter", function(self)
        ShowSimpleTooltip(self, "Flush Global Illumination", {
            { "Temporarily toggles Global Illumination (Off -> current tier) to clear DX12 temporal GI glow blowouts without modifying your saved settings." },
            { "Slash / macro: /thdr flushgi", 0.50, 0.54, 0.62, false },
        })
    end)
    w.flushGiBtn:HookScript("OnLeave", HideTooltip)

    w.helpHint = Font(footer, 10, C.dim, "RIGHT")
    w.helpHint:SetPoint("RIGHT", -14, 0)
    w.helpHint:SetText("/thdr  |  /tinkerhdr")

    -- Left Category Rail (210px)
    local rail = CreateFrame("Frame", nil, w)
    rail:SetPoint("TOPLEFT", util, "BOTTOMLEFT", 0, 0)
    rail:SetPoint("BOTTOMLEFT", footer, "TOPLEFT", 0, 0)
    rail:SetWidth(210)
    rail.bg = Fill(rail, "BACKGROUND", C.well); rail.bg:SetAllPoints()
    rail.sep = Fill(rail, "BORDER", C.hairline)
    rail.sep:SetPoint("TOPRIGHT", 0, 0); rail.sep:SetPoint("BOTTOMRIGHT", 0, 0); rail.sep:SetWidth(1)
    w.rail = rail

    local railTitle = Font(rail, 9.5, C.dim, "LEFT")
    railTitle:SetPoint("TOPLEFT", 14, -12)
    railTitle:SetText("CATEGORIES")

    w.navButtons = {}
    for i, cat in ipairs(T.CATEGORIES) do
        local nb = CreateFrame("Button", nil, rail)
        nb:SetSize(190, 32)
        nb:SetPoint("TOPLEFT", 10, -28 - (i - 1) * 36)
        nb:EnableMouse(true)
        nb.catKey = cat.key
        nb.bg = Fill(nb, "BACKGROUND", C.cardDim); nb.bg:SetAllPoints()
        nb.border = Border(nb, C.hairline, 1, "BORDER", 0)
        nb.bar = Fill(nb, "OVERLAY", C.accent)
        nb.bar:SetPoint("TOPLEFT", 0, 0); nb.bar:SetPoint("BOTTOMLEFT", 0, 0); nb.bar:SetWidth(3)
        nb.bar:Hide()
        nb.label = Font(nb, 10.5, C.text, "LEFT")
        nb.label:SetPoint("LEFT", 11, 0); nb.label:SetPoint("RIGHT", -34, 0)
        nb.label:SetText(cat.short or cat.title)
        nb.badge = Font(nb, 9.5, C.accentBright, "RIGHT")
        nb.badge:SetPoint("RIGHT", -10, 0)
        nb.badge:SetText("")

        nb:SetScript("OnEnter", function()
            nb.hovered = true
            if not nb.active then
                nb.bg:SetColorTexture(unpack(C.cardHover))
                nb.border:SetColor(C.accentDim)
            end
        end)
        nb:SetScript("OnLeave", function()
            nb.hovered = false
            if not nb.active then
                nb.bg:SetColorTexture(unpack(C.cardDim))
                nb.border:SetColor(C.hairline)
            end
        end)
        nb:SetScript("OnClick", function()
            T.SelectCategory(cat.key)
            if w.scroll then w.scroll:SetVerticalScroll(0) end
        end)
        w.navButtons[i] = nb
    end

    local impactLegend = CreateFrame("Frame", nil, rail)
    impactLegend:SetPoint("BOTTOMLEFT", 10, 32); impactLegend:SetPoint("BOTTOMRIGHT", -10, 32)
    impactLegend:SetHeight(38)
    impactLegend.bg = Fill(impactLegend, "BACKGROUND", C.cardDim); impactLegend.bg:SetAllPoints()
    impactLegend.border = Border(impactLegend, C.hairline, 1, "BORDER", 0)
    local legHdr = Font(impactLegend, 8.5, C.dim, "LEFT")
    legHdr:SetPoint("TOPLEFT", 8, -5)
    legHdr:SetText("FPS IMPACT")
    local lx = 8
    for _, spec in ipairs({ { "low", "Low", 54 }, { "med", "Med", 56 }, { "high", "High", 56 } }) do
        local meta = T.IMPACT_META[spec[1]]
        local sw = Fill(impactLegend, "OVERLAY", meta.color)
        sw:SetSize(4, 11)
        sw:SetPoint("BOTTOMLEFT", lx, 6)
        local lbl = Font(impactLegend, 9, C.muted, "LEFT")
        lbl:SetPoint("LEFT", sw, "RIGHT", 5, 0)
        lbl:SetText(spec[2])
        lx = lx + spec[3]
    end
    impactLegend:Show()
    w.impactLegend = impactLegend

    local conflictBox = CreateFrame("Frame", nil, rail)
    conflictBox:SetPoint("BOTTOMLEFT", 10, 76); conflictBox:SetPoint("BOTTOMRIGHT", -10, 76)
    conflictBox:SetHeight(64)
    conflictBox.bg = Fill(conflictBox, "BACKGROUND", C.amberBg); conflictBox.bg:SetAllPoints()
    conflictBox.border = Border(conflictBox, C.amberBorder, 1, "BORDER", 0)
    conflictBox.title = Font(conflictBox, 9.5, C.amber, "LEFT")
    conflictBox.title:SetPoint("TOPLEFT", 8, -7); conflictBox.title:SetPoint("TOPRIGHT", -8, -7)
    conflictBox.title:SetText("CONFLICT GUARD")
    conflictBox.body = Font(conflictBox, 9, C.text, "LEFT", true)
    conflictBox.body:SetPoint("TOPLEFT", 8, -21); conflictBox.body:SetPoint("BOTTOMRIGHT", -8, 6)
    conflictBox:Hide()
    w.conflictBox = conflictBox

    w.readbackText = Font(rail, 9.5, C.muted, "LEFT")
    w.readbackText:SetPoint("BOTTOMLEFT", 12, 12); w.readbackText:SetPoint("BOTTOMRIGHT", -12, 12)
    w.readbackText:SetText("Synced")

    -- Right Workspace Panel
    local rightPane = CreateFrame("Frame", nil, w)
    rightPane:SetPoint("TOPLEFT", rail, "TOPRIGHT", 0, 0)
    rightPane:SetPoint("BOTTOMRIGHT", footer, "TOPRIGHT", 0, 0)
    rightPane.bg = Fill(rightPane, "BACKGROUND", C.hull); rightPane.bg:SetAllPoints()
    w.rightPane = rightPane

    local catBanner = CreateFrame("Frame", nil, rightPane)
    catBanner:SetPoint("TOPLEFT", 12, -10); catBanner:SetPoint("TOPRIGHT", -12, -10); catBanner:SetHeight(48)
    catBanner.bg = Fill(catBanner, "BACKGROUND", C.chrome); catBanner.bg:SetAllPoints()
    catBanner.border = Border(catBanner, C.hairline, 1, "BORDER", 0)
    w.catBanner = catBanner

    w.catTitle = Font(catBanner, 13, C.text, "LEFT")
    w.catTitle:SetPoint("TOPLEFT", 12, -8)

    w.catInfo = Font(catBanner, 9.5, C.muted, "LEFT")
    w.catInfo:SetPoint("BOTTOMLEFT", 12, 8); w.catInfo:SetPoint("RIGHT", -228, 0)

    w.resetCatBtn = AlloyButton(catBanner, "Reset Category", 104, 22, function()
        if T.db then T.ResetCategory(T.db.selectedCategory) end
    end, nil, 9.5)
    w.resetCatBtn:SetPoint("RIGHT", -10, 0)

    w.defaultsCatBtn = AlloyButton(catBanner, "Game Defaults", 100, 22, function()
        if T.db then T.ResetCategoryToGameDefaults(T.db.selectedCategory) end
    end, nil, 9.5)
    w.defaultsCatBtn:SetPoint("RIGHT", w.resetCatBtn, "LEFT", -6, 0)

    -- ScrollWell with strict Z-order: well < scroll < scrollbar
    local well = CreateFrame("Frame", nil, rightPane)
    well:SetPoint("TOPLEFT", catBanner, "BOTTOMLEFT", 0, -8)
    well:SetPoint("BOTTOMRIGHT", rightPane, "BOTTOMRIGHT", -12, 10)
    well.bg = Fill(well, "BACKGROUND", C.well); well.bg:SetAllPoints()
    well.border = Border(well, C.hairline, 1, "BORDER", 0)
    Level(well, rightPane, 2)
    w.well = well

    local scroll = CreateFrame("ScrollFrame", nil, well)
    scroll:SetPoint("TOPLEFT", 6, -6); scroll:SetPoint("BOTTOMRIGHT", -16, 6)
    scroll:EnableMouseWheel(true)
    Level(scroll, well, 2)
    w.scroll = scroll

    local content = CreateFrame("Frame", nil, scroll)
    content:SetWidth(600)
    content:SetHeight(100)
    scroll:SetScrollChild(content)
    w.content = content

    local emptyNote = Font(content, 11, C.muted, "CENTER", true)
    emptyNote:SetPoint("TOPLEFT", 24, -40); emptyNote:SetPoint("TOPRIGHT", -24, -40)
    emptyNote:Hide()
    w.emptyNote = emptyNote

    local scrollbar = CreateFrame("Slider", nil, well)
    scrollbar:SetOrientation("VERTICAL")
    scrollbar:SetPoint("TOPRIGHT", -4, -6); scrollbar:SetPoint("BOTTOMRIGHT", -4, 6)
    scrollbar:SetWidth(8)
    scrollbar:SetMinMaxValues(0, 0)
    scrollbar:SetValueStep(1)
    if scrollbar.SetObeyStepOnDrag then scrollbar:SetObeyStepOnDrag(true) end
    scrollbar:EnableMouse(true)
    scrollbar:EnableMouseWheel(true)
    if scrollbar.SetHitRectInsets then scrollbar:SetHitRectInsets(-4, -4, 0, 0) end
    scrollbar.bg = Fill(scrollbar, "BACKGROUND", C.trackBg); scrollbar.bg:SetAllPoints()
    scrollbar.border = Border(scrollbar, C.hairline, 1, "BORDER", 0)
    Level(scrollbar, scroll, 2)
    w.scrollbar = scrollbar

    local thumb = Fill(scrollbar, "OVERLAY", C.accentDim)
    thumb:SetSize(6, 40)
    scrollbar:SetThumbTexture(thumb)
    w.scrollThumb = thumb

    scrollbar:SetScript("OnValueChanged", function(_, value)
        if syncingScroll or not T.Number(value) then return end
        scroll:SetVerticalScroll(value)
    end)
    scrollbar:SetScript("OnEnter", function(self)
        self.hovered = true
        thumb:SetColorTexture(unpack(C.accentBright))
    end)
    scrollbar:SetScript("OnLeave", function(self)
        self.hovered = false
        thumb:SetColorTexture(unpack(C.accentDim))
    end)

    local function OnScrollWheel(_, delta)
        local viewH = max(40, T.Read(scroll.GetHeight, scroll) or 300)
        local contentH = max(viewH, T.Read(content.GetHeight, content) or viewH)
        local nativeRange = T.Read(scroll.GetVerticalScrollRange, scroll) or 0
        local range = max(T.Number(nativeRange) and nativeRange or 0, max(0, contentH - viewH))
        if range <= 0 then return end
        local cur = T.Read(scroll.GetVerticalScroll, scroll) or 0
        local nxt = max(0, min(range, cur - delta * 42))
        scroll:SetVerticalScroll(nxt)
        UpdateScrollVisual(w)
    end
    scroll:SetScript("OnMouseWheel", OnScrollWheel)
    scrollbar:SetScript("OnMouseWheel", OnScrollWheel)

    w.rows = {}

    OnTheme(function()
        w.topStripe:SetColorTexture(unpack(C.accent))
        w.cornerTicks:SetColor(C.accentSoft)
        w.iconSocket.border:SetColor(C.accentDim)
        w.verPill.bg:SetColorTexture(unpack(C.accentPill))
        w.verPill.border:SetColor(C.accentDim)
        w.scrollThumb:SetColorTexture(unpack(w.scrollbar.hovered and C.accentBright or C.accentDim))
        for _, nb in ipairs(w.navButtons) do
            nb.bar:SetColorTexture(unpack(C.accent))
            nb.badge:SetTextColor(unpack(C.accentBright))
            if nb.active then
                nb.bg:SetColorTexture(unpack(C.accentPill))
                nb.border:SetColor(C.accentSoft)
            end
        end
    end)

    T.RefreshTheme()
    return w
end

function T.RefreshUI()
    local w = T.window
    if not w or not T.db then return end

    local prof = T.GetEditingProfile()
    local inCity, cityName = T.DetectCapitalCity()
    local cityActive = T.IsCityModeActive()

    w.keepToggle:SetChecked(T.db.keep == true)
    w.raidToggle:SetChecked(T.db.mirrorRaid == true)
    w.cityToggle:SetChecked(T.db.cityMode == true)
    w.pauseToggle:SetChecked(T.db.paused == true)
    w.autoFlushGiToggle:SetChecked(T.db.autoFlushGI == true)
    if T.IsFlushingGI() then
        w.flushGiBtn:SetText("Flushing...")
        w.flushGiBtn:SetDimmed(false)
    else
        w.flushGiBtn:SetText("Flush GI")
        w.flushGiBtn:SetDimmed(not T.CanFlushGI())
    end

    local wCount = T.GetTotalProfileCount("world")
    local cCount = T.GetTotalProfileCount("city")
    local rCount = T.GetTotalProfileCount("raid")
    w.overrideSummary:SetText(string.format("W:%d  C:%d  R:%d", wCount, cCount, rCount))

    w.profileBtns.world:SetText(wCount > 0 and ("World (" .. wCount .. ")") or "World")
    w.profileBtns.world:SetActive(prof == "world")
    w.profileBtns.city:SetText(cCount > 0 and ("City (" .. cCount .. ")") or "City")
    w.profileBtns.city:SetActive(prof == "city")
    w.profileBtns.raid:SetText(T.db.mirrorRaid and "Raid (Mirror)" or (rCount > 0 and ("Raid (" .. rCount .. ")") or "Raid"))
    w.profileBtns.raid:SetActive(prof == "raid")

    if inCity then
        w.zoneBadge:SetTextColor(unpack(C.green))
        w.zoneBadge:SetText("In City: " .. tostring(cityName or "Capital"))
    else
        w.zoneBadge:SetTextColor(unpack(C.muted))
        w.zoneBadge:SetText("Outside City")
    end

    local conflicts = T.DetectConflicts()
    if T.InCombat() then
        w.statusPill.bg:SetColorTexture(unpack(C.amberBg))
        w.statusPill.border:SetColor(C.amberBorder)
        w.statusPill.text:SetTextColor(unpack(C.amber))
        w.statusPill.text:SetText("COMBAT LOCKED")
    elseif T.db.paused then
        w.statusPill.bg:SetColorTexture(unpack(C.amberBg))
        w.statusPill.border:SetColor(C.amberBorder)
        w.statusPill.text:SetTextColor(unpack(C.amber))
        w.statusPill.text:SetText("PAUSED (A/B)")
    elseif conflicts then
        w.statusPill.bg:SetColorTexture(unpack(C.amberBg))
        w.statusPill.border:SetColor(C.amberBorder)
        w.statusPill.text:SetTextColor(unpack(C.amber))
        w.statusPill.text:SetText("CONFLICT GUARD")
    elseif cityActive then
        w.statusPill.bg:SetColorTexture(unpack(C.greenBg))
        w.statusPill.border:SetColor(C.greenBorder)
        w.statusPill.text:SetTextColor(unpack(C.green))
        w.statusPill.text:SetText("LIVE · CITY")
    else
        w.statusPill.bg:SetColorTexture(unpack(C.greenBg))
        w.statusPill.border:SetColor(C.greenBorder)
        w.statusPill.text:SetTextColor(unpack(C.green))
        w.statusPill.text:SetText("LIVE · WORLD")
    end

    if conflicts then
        w.conflictBox.body:SetText(table.concat(conflicts, ", ") .. " loaded. Auto-restore paused.")
        w.conflictBox:Show()
    else
        w.conflictBox:Hide()
    end

    w.readbackText:SetText(T.lastStatus or "Synced")

    local undoN = T.GetUndoCount()
    w.undoBtn:SetText(undoN > 0 and ("Undo (" .. undoN .. ")") or "Undo")
    w.undoBtn:SetDimmed(undoN == 0)

    local selKey = T.db.selectedCategory or "hdr"
    for _, nb in ipairs(w.navButtons) do
        local isSel = (nb.catKey == selKey)
        nb.active = isSel
        if isSel then
            nb.bg:SetColorTexture(unpack(C.accentPill))
            nb.border:SetColor(C.accentSoft)
            nb.bar:Show()
        else
            nb.bg:SetColorTexture(unpack(C.cardDim))
            nb.border:SetColor(C.hairline)
            nb.bar:Hide()
        end
        local catMod = T.GetModifiedCount(nb.catKey, prof)
        nb.badge:SetText(catMod > 0 and tostring(catMod) or "")
    end

    local cat = T.CATEGORY_BY_KEY[selKey] or T.CATEGORIES[1]
    w.catTitle:SetText(cat.title)
    if prof == "city" then
        w.catInfo:SetText("Unedited rows inherit World · Game Defaults sets Blizzard defaults for cities.")
    elseif prof == "raid" and T.db.mirrorRaid then
        w.catInfo:SetText("Mirroring World. Edit any setting here to unlock independent Raid / Instance tuning.")
    else
        w.catInfo:SetText(cat.info or "")
    end

    w.emptyNote:Hide()

    local visibleIdx = 0
    local contentW = max(540, (T.Read(w.scroll.GetWidth, w.scroll) or 600) - 2)
    w.content:SetWidth(contentW)
    local profTbl = T.GetProfileValueTable(prof)

    for _, def in ipairs(cat.items) do
        local targetCvar = def.cvar
        if prof == "raid" then
            targetCvar = T.GetRaidCVar(def)
        end
        local showRow = targetCvar ~= nil
            and not T.IsBlockedCVar(def.cvar)
            and T.CVarExists(targetCvar)
        if showRow then
            visibleIdx = visibleIdx + 1
            local row = AcquireRow(w, visibleIdx)
            row.def = def
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", w.content, "TOPLEFT", 0, -((visibleIdx - 1) * (ROW_HEIGHT + ROW_GAP)))
            row:SetWidth(contentW)
            row:Show()

            local isMod = profTbl[def.cvar] ~= nil
            row.isMod = isMod
            if isMod then row.modPip:Show() else row.modPip:Hide() end
            if not row.hovered then
                row.border:SetColor(isMod and C.accentDim or C.hairline)
            end
            local imp = T.GetImpactMeta(def)
            row.impactBar:SetColorTexture(unpack(imp.color))
            row.label:SetText(def.label)

            local live, isInherited = T.GetProfileDisplayValue(def.cvar, prof)
            local subText = imp.hex .. imp.short .. "|r  ·  " .. targetCvar
            if prof == "city" then
                subText = subText .. (isInherited and "  ·  Inherits World" or "  ·  City override")
            elseif def.lowerIsBetter then
                subText = subText .. "  ·  Lower = sharper"
            end
            row.sub:SetText(subText)
            row.label:SetTextColor(unpack((prof == "city" and isInherited) and C.muted or C.text))

            if def.kind == "toggle" then
                row.choiceHost:Hide()
                row.sliderHost:Hide()
                row.toggle:SetChecked((live or 0) >= 1)
                row.toggle:Show()
            elseif def.kind == "choice" and def.choices then
                row.toggle:Hide()
                row.sliderHost:Hide()
                row.choiceHost:Show()
                local count = #def.choices
                local gap = 4
                local totalW = 308
                local btnW = floor((totalW - gap * (count - 1)) / count)
                for _, b in ipairs(row.choiceBtns) do b:Hide() end
                for ci, entry in ipairs(def.choices) do
                    local cb = row.choiceBtns[ci]
                    if not cb then
                        cb = AlloyButton(row.choiceHost, "", 48, 22, nil, nil, 10)
                        row.choiceBtns[ci] = cb
                    end
                    cb:SetSize(btnW, 22)
                    cb:ClearAllPoints()
                    cb:SetPoint("LEFT", row.choiceHost, "LEFT", (ci - 1) * (btnW + gap), 0)
                    cb:SetText(entry[2])
                    cb:SetActive(T.Number(live) and abs(live - entry[1]) < 0.0005)
                    cb:SetScript("OnClick", function()
                        T.RequestChange(def.cvar, entry[1])
                    end)
                    cb:Show()
                end
            else
                row.toggle:Hide()
                row.choiceHost:Hide()
                row.sliderHost:Show()
                local sl = row.slider
                local isDragging = sl._dragging == true or (sl.IsDraggingThumb and T.Read(sl.IsDraggingThumb, sl) == true)
                if not isDragging then
                    suppressSliderEvent = true
                    sl:SetMinMaxValues(def.lo, def.hi)
                    sl:SetValueStep(def.step or 1)
                    if sl.SetObeyStepOnDrag then sl:SetObeyStepOnDrag(true) end
                    local clampedDisplay = T.Number(live) and max(def.lo, min(def.hi, live)) or def.lo
                    sl:SetValue(clampedDisplay)
                    suppressSliderEvent = false
                    row.valueText:SetText(T.FormatDisplayValue(def, live ~= nil and live or def.lo))
                    row.UpdateSliderFill(def, clampedDisplay)
                end
            end
        end
    end

    for i = visibleIdx + 1, #w.rows do
        w.rows[i]:Hide()
    end

    if visibleIdx == 0 and prof == "raid" then
        w.emptyNote:SetText(cat.title .. " settings are display-global and apply equally across World, City, and Raid.")
        w.emptyNote:Show()
    end

    local totalH = max(40, visibleIdx * (ROW_HEIGHT + ROW_GAP) - ROW_GAP + 8)
    w.content:SetHeight(totalH)
    UpdateScrollVisual(w)
end

function T.ShowWindow()
    local w = BuildWindow()
    T.RefreshUI()
    w:Show()
end

function T.ToggleWindow()
    local w = BuildWindow()
    if w:IsShown() then
        w:Hide()
    else
        T.RefreshUI()
        w:Show()
    end
end
