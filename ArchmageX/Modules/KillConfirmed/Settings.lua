local ADDON, _AMX = ...; local K = _AMX and _AMX.Module and _AMX.Module("KillConfirmed") or _AMX
local unpack = unpack or table.unpack
local FONT_PATH = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
local panel
local page, query = 1, ""
local PAGE_SIZE = 7
local estimates = { "minimum", "midpoint", "maximum" }
local estimateNames = { minimum = "Minimum", midpoint = "Midpoint", maximum = "Maximum" }

local function Clamp01(v)
    return math.max(0, math.min(1, v))
end

local function Method(obj, name, ...)
    if obj and type(obj[name]) == "function" then
        return obj[name](obj, ...)
    end
end

local function Snap(tex)
    Method(tex, "SetSnapToPixelGrid", true)
    Method(tex, "SetTexelSnappingBias", 0)
    return tex
end

-- Forged obsidian carbon surfaces + live ArchmageX Spec Theme accent slots.
local DEFAULT_ACCENT = { r = 0.910, g = 0.129, b = 0.153 }
local C = {
    black        = { 0.000, 0.000, 0.000, 1.00 },
    hull         = { 0.031, 0.035, 0.043, 1.00 },
    chrome       = { 0.051, 0.057, 0.071, 1.00 },
    card         = { 0.071, 0.078, 0.094, 0.96 },
    cardHover    = { 0.114, 0.086, 0.102, 1.00 },
    well         = { 0.024, 0.028, 0.036, 1.00 },
    border       = { 0.188, 0.204, 0.239, 1.00 },
    hairline     = { 0.125, 0.137, 0.165, 1.00 },
    borderHover  = { 0.800, 0.212, 0.243, 0.92 },
    accent       = { 0.910, 0.129, 0.153, 1.00 },
    accentBright = { 1.000, 0.294, 0.318, 1.00 },
    accentDim    = { 0.620, 0.133, 0.157, 0.85 },
    accentPill   = { 0.165, 0.051, 0.063, 1.00 },
    accentEdge   = { 0.720, 0.165, 0.192, 0.95 },
    accentBtn    = { 0.235, 0.063, 0.078, 1.00 },
    accentBtnHov = { 0.365, 0.090, 0.110, 1.00 },
    accentBtnDn  = { 0.157, 0.043, 0.055, 1.00 },
    btn          = { 0.102, 0.110, 0.133, 1.00 },
    btnHover     = { 0.165, 0.145, 0.165, 1.00 },
    btnDown      = { 0.067, 0.071, 0.086, 1.00 },
    closeHover   = { 0.720, 0.110, 0.140, 1.00 },
    closeBorder  = { 1.000, 0.320, 0.350, 1.00 },
    onTrack      = { 0.275, 0.047, 0.063, 1.00 },
    onEdge       = { 0.960, 0.220, 0.247, 0.92 },
    offTrack     = { 0.047, 0.051, 0.063, 1.00 },
    offEdge      = { 0.200, 0.216, 0.251, 1.00 },
    thumbOn      = { 0.980, 0.945, 0.945, 1.00 },
    thumbOff     = { 0.560, 0.592, 0.655, 1.00 },
    text         = { 0.945, 0.957, 0.973, 1.00 },
    muted        = { 0.588, 0.620, 0.678, 1.00 },
    dim          = { 0.420, 0.451, 0.510, 1.00 },
    expText      = { 1.000, 0.780, 0.280, 1.00 },
    sheen        = { 1.000, 1.000, 1.000, 0.05 },
}

local themeHooks = {}
local themeSubscribed = false

local function OnTheme(fn)
    if type(fn) == "function" then
        themeHooks[#themeHooks + 1] = fn
    end
end

local function SetRGBA(dst, r, g, b, a)
    dst[1], dst[2], dst[3], dst[4] = Clamp01(r), Clamp01(g), Clamp01(b), a or 1
end

local function ReadThemeRGB()
    local hub = _G.ArchmageX
    if hub and type(hub.GetActiveTheme) == "function" then
        local ok, theme = pcall(hub.GetActiveTheme, hub)
        if ok and type(theme) == "table" and type(theme.r) == "number" and type(theme.g) == "number" and type(theme.b) == "number" then
            return theme.r, theme.g, theme.b
        end
    end
    return DEFAULT_ACCENT.r, DEFAULT_ACCENT.g, DEFAULT_ACCENT.b
end

local function RefreshPalette()
    local r, g, b = ReadThemeRGB()
    local br, bg, bb = Clamp01(r * 1.12 + 0.15), Clamp01(g * 1.12 + 0.15), Clamp01(b * 1.12 + 0.15)
    SetRGBA(C.accent,       r, g, b, 1.00)
    SetRGBA(C.accentBright, br, bg, bb, 1.00)
    SetRGBA(C.accentDim,    r * 0.68, g * 0.68, b * 0.68, 0.85)
    SetRGBA(C.accentPill,   0.030 + r * 0.150, 0.030 + g * 0.150, 0.040 + b * 0.150, 1.00)
    SetRGBA(C.accentEdge,   r * 0.79, g * 0.79, b * 0.79, 0.95)
    SetRGBA(C.accentBtn,    0.030 + r * 0.225, 0.030 + g * 0.225, 0.040 + b * 0.225, 1.00)
    SetRGBA(C.accentBtnHov, 0.040 + r * 0.355, 0.040 + g * 0.355, 0.050 + b * 0.355, 1.00)
    SetRGBA(C.accentBtnDn,  0.020 + r * 0.150, 0.020 + g * 0.150, 0.030 + b * 0.150, 1.00)
    SetRGBA(C.borderHover,  r * 0.88, g * 0.88, b * 0.88, 0.92)
    SetRGBA(C.cardHover,    0.071 + r * 0.046, 0.078 + g * 0.038, 0.094 + b * 0.042, 1.00)
    SetRGBA(C.btnHover,     0.112 + r * 0.056, 0.118 + g * 0.048, 0.136 + b * 0.050, 1.00)
    SetRGBA(C.onTrack,      0.018 + r * 0.285, 0.018 + g * 0.285, 0.024 + b * 0.285, 1.00)
    SetRGBA(C.onEdge,       r * 1.06 + 0.04, g * 1.06 + 0.04, b * 1.06 + 0.04, 0.92)
    SetRGBA(C.thumbOn,      0.920 + r * 0.07, 0.920 + g * 0.07, 0.920 + b * 0.07, 1.00)
end

local function RefreshTheme()
    RefreshPalette()
    for _, fn in ipairs(themeHooks) do
        pcall(fn)
    end
end
K.RefreshTheme = RefreshTheme

local function SyncHubTheme()
    if themeSubscribed then return end
    local hub = _G.ArchmageX
    if hub and type(hub.OnThemeChange) == "function" then
        themeSubscribed = true
        pcall(hub.OnThemeChange, hub, RefreshTheme)
    end
end

local function Fill(parent, layer, color, sublevel)
    local tex = Snap(parent:CreateTexture(nil, layer or "BACKGROUND", nil, sublevel))
    tex:SetColorTexture(unpack(color))
    return tex
end

local function Border(target, color, thickness, layer, inset, sublevel)
    local t, i = thickness or 1, inset or 0
    local top = Fill(target, layer or "BORDER", color, sublevel)
    top:SetPoint("TOPLEFT", target, "TOPLEFT", i, -i)
    top:SetPoint("TOPRIGHT", target, "TOPRIGHT", -i, -i)
    Method(top, "SetHeight", t)
    local bottom = Fill(target, layer or "BORDER", color, sublevel)
    bottom:SetPoint("BOTTOMLEFT", target, "BOTTOMLEFT", i, i)
    bottom:SetPoint("BOTTOMRIGHT", target, "BOTTOMRIGHT", -i, i)
    Method(bottom, "SetHeight", t)
    local left = Fill(target, layer or "BORDER", color, sublevel)
    left:SetPoint("TOPLEFT", target, "TOPLEFT", i, -i - t)
    left:SetPoint("BOTTOMLEFT", target, "BOTTOMLEFT", i, i + t)
    Method(left, "SetWidth", t)
    local right = Fill(target, layer or "BORDER", color, sublevel)
    right:SetPoint("TOPRIGHT", target, "TOPRIGHT", -i, -i - t)
    right:SetPoint("BOTTOMRIGHT", target, "BOTTOMRIGHT", -i, i + t)
    Method(right, "SetWidth", t)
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

local function CornerTicks(target, color, lenH, lenV, thickness, inset)
    local overlay = CreateFrame("Frame", nil, target)
    Method(overlay, "SetAllPoints", target)
    overlay:EnableMouse(false)
    local baseLevel = Method(target, "GetFrameLevel") or 1
    Method(overlay, "SetFrameLevel", baseLevel + 6)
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
        local h = Fill(overlay, "OVERLAY", color)
        h:SetPoint(pt, overlay, pt, ox, oy)
        h:SetSize(lh, t)
        local v = Fill(overlay, "OVERLAY", color)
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
    return overlay
end

local function Label(parent, text, x, y, size, color, align)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    Method(fs, "SetFont", FONT_PATH, size or 11, "")
    local c = color or C.text
    Method(fs, "SetTextColor", c[1], c[2], c[3], c[4] or 1)
    fs:SetPoint("TOPLEFT", x, y)
    fs:SetJustifyH(align or "LEFT")
    Method(fs, "SetWordWrap", false)
    Method(fs, "SetShadowOffset", 1, -1)
    Method(fs, "SetShadowColor", 0, 0, 0, 0.85)
    fs:SetText(text)
    return fs
end

local function SectionHeader(parent, text, x, y, width)
    local pip = Fill(parent, "ARTWORK", C.accent)
    pip:SetPoint("TOPLEFT", x, y - 2)
    pip:SetSize(3, 10)
    local fs = Label(parent, text, x + 8, y, 10.5, C.accentBright, "LEFT")
    local rule = Fill(parent, "ARTWORK", C.hairline)
    rule:SetPoint("TOPLEFT", x, y - 16)
    rule:SetSize(width or 300, 1)
    OnTheme(function()
        pip:SetColorTexture(unpack(C.accent))
        Method(fs, "SetTextColor", C.accentBright[1], C.accentBright[2], C.accentBright[3], 1)
    end)
    return fs, pip, rule
end

local function Button(parent, text, x, y, width, action, height, isTab)
    local b = CreateFrame("Button", nil, parent)
    b:SetPoint("TOPLEFT", x, y)
    b:SetSize(width, height or 22)
    b._enabled = true
    b._hovered = false
    b._down = false
    b._isTab = isTab == true

    local bg = Fill(b, "BACKGROUND", C.btn)
    Method(bg, "SetAllPoints", b)
    local sheen = Fill(b, "ARTWORK", C.sheen)
    sheen:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
    sheen:SetPoint("TOPRIGHT", b, "TOPRIGHT", -1, -1)
    Method(sheen, "SetHeight", 1)
    local border = Border(b, C.border, 1, "BORDER", 0)
    local tabBar
    if b._isTab then
        tabBar = Fill(b, "OVERLAY", C.accent)
        tabBar:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 1, 1)
        tabBar:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
        Method(tabBar, "SetHeight", 2)
        tabBar:Hide()
    end

    local fs = b:CreateFontString(nil, "OVERLAY")
    Method(fs, "SetFont", FONT_PATH, 11, "")
    Method(fs, "SetTextColor", C.text[1], C.text[2], C.text[3], 1)
    fs:SetPoint("CENTER", b, "CENTER", 0, 0)
    fs:SetJustifyH("CENTER")
    Method(fs, "SetWordWrap", false)
    b._label = fs

    local function Sync()
        if b._isTab and not b._enabled then
            bg:SetColorTexture(unpack(C.accentBtn))
            border:SetColor(C.accentEdge)
            Method(fs, "SetTextColor", C.text[1], C.text[2], C.text[3], 1)
            if tabBar then
                tabBar:SetColorTexture(unpack(C.accentBright))
                tabBar:Show()
            end
        elseif not b._enabled then
            bg:SetColorTexture(unpack(C.well))
            border:SetColor(C.hairline)
            Method(fs, "SetTextColor", C.dim[1], C.dim[2], C.dim[3], 0.65)
            if tabBar then tabBar:Hide() end
        elseif b._down then
            bg:SetColorTexture(unpack(C.btnDown))
            border:SetColor(C.accentEdge)
            Method(fs, "SetTextColor", C.text[1], C.text[2], C.text[3], 1)
            if tabBar then tabBar:Hide() end
        elseif b._hovered then
            bg:SetColorTexture(unpack(C.btnHover))
            border:SetColor(C.borderHover)
            Method(fs, "SetTextColor", C.text[1], C.text[2], C.text[3], 1)
            if tabBar then tabBar:Hide() end
        else
            bg:SetColorTexture(unpack(C.btn))
            border:SetColor(C.border)
            Method(fs, "SetTextColor", C.text[1], C.text[2], C.text[3], 1)
            if tabBar then tabBar:Hide() end
        end
    end
    b.SyncVisual = Sync
    OnTheme(Sync)

    local origSetText = b.SetText
    function b:SetText(val)
        if origSetText then origSetText(self, val) end
        fs:SetText(val or "")
    end

    local origSetEnabled = b.SetEnabled
    function b:SetEnabled(val)
        b._enabled = not not val
        if origSetEnabled then origSetEnabled(self, val) end
        Sync()
    end

    b:SetScript("OnEnter", function() b._hovered = true; Sync() end)
    b:SetScript("OnLeave", function() b._hovered = false; b._down = false; Sync() end)
    b:SetScript("OnMouseDown", function() if b._enabled then b._down = true; Sync() end end)
    b:SetScript("OnMouseUp", function() b._down = false; Sync() end)
    b:SetScript("OnClick", action)
    b:SetText(text)
    Sync()
    return b
end

local function Edit(parent, x, y, width, height, align)
    local box = CreateFrame("EditBox", nil, parent)
    box:SetPoint("TOPLEFT", x, y)
    box:SetSize(width, height or 22)
    box:SetAutoFocus(false)
    Method(box, "SetFont", FONT_PATH, 11, "")
    Method(box, "SetTextColor", C.text[1], C.text[2], C.text[3], 1)
    Method(box, "SetTextInsets", 6, 6, 0, 0)
    box:SetJustifyH(align or "LEFT")
    local bg = Fill(box, "BACKGROUND", C.well)
    Method(bg, "SetAllPoints", box)
    local border = Border(box, C.border, 1, "BORDER", 0)
    box._border = border
    box._focused = false
    local function Sync()
        border:SetColor(box._focused and C.accent or C.border)
    end
    OnTheme(Sync)
    box:SetScript("OnEditFocusGained", function(self) self._focused = true; Sync() end)
    box:SetScript("OnEditFocusLost", function(self) self._focused = false; Sync() end)
    box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    return box
end

local function Switch(parent, x, y, onClick)
    local b = CreateFrame("CheckButton", nil, parent)
    b:SetPoint("TOPLEFT", x, y)
    b:SetSize(36, 16)
    local track = Fill(b, "BACKGROUND", C.offTrack)
    Method(track, "SetAllPoints", b)
    local border = Border(b, C.offEdge, 1, "BORDER", 0)
    local thumb = Fill(b, "ARTWORK", C.thumbOff)
    thumb:SetSize(14, 12)
    thumb:SetPoint("LEFT", b, "LEFT", 2, 0)

    local function Sync()
        local on = not not b:GetChecked()
        track:SetColorTexture(unpack(on and C.onTrack or C.offTrack))
        border:SetColor(on and C.onEdge or C.offEdge)
        thumb:SetColorTexture(unpack(on and C.thumbOn or C.thumbOff))
        Method(thumb, "ClearAllPoints")
        if on then
            thumb:SetPoint("RIGHT", b, "RIGHT", -2, 0)
        else
            thumb:SetPoint("LEFT", b, "LEFT", 2, 0)
        end
    end
    b.SyncVisual = Sync
    OnTheme(Sync)

    local origSetChecked = b.SetChecked
    function b:SetChecked(val)
        if origSetChecked then origSetChecked(self, val) end
        Sync()
    end

    b:SetScript("OnClick", function(self)
        Sync()
        if onClick then onClick(self) end
    end)
    Sync()
    return b
end

local function Apply(key, value)
    K.db[key] = value
    if key == "enabled" and value then K.ClearDamageCache() end
    K.RefreshPlates()
    K.RefreshSettings()
end

local function Toggle(key)
    local ok, reason = K.ToggleSpell(key)
    if not ok and reason then panel.note:SetText(reason) end
end

local function ReadColor(spell, key, mode)
    local m = mode or (K.db and K.db.mode)
    local ready, waiting
    if m == "thresholds" and K.GetV3SpellColors then
        ready, waiting = K.GetV3SpellColors(spell)
    else
        ready, waiting = K.GetSpellColors(spell)
    end
    return key == "readycolor" and ready or waiting
end

local function WriteColor(class, spell, key, hex, mode)
    local m = mode or (K.db and K.db.mode)
    if m == "thresholds" and K.SetV3SpellColor then
        K.SetV3SpellColor(class, spell, key, hex)
    else
        K.SetSpellColor(class, spell, key, hex)
    end
end

local function ReadV2Color(spell, key)
    local rc, _, wc = K.GetV2SpellStyle(spell)
    return key == "readyColor" and rc or wc
end

local function ReadV2Alpha(spell, key)
    local _, ra, _, wa = K.GetV2SpellStyle(spell)
    return key == "readyAlpha" and ra or wa
end

local function PaintChip(tex, hex, alpha)
    tex:SetColorTexture(tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255, alpha or 1)
end

local function OpenColorPicker(initialHex, onPick, box)
    if not ColorPickerFrame and C_AddOns and C_AddOns.LoadAddOn then
        C_AddOns.LoadAddOn("Blizzard_ColorPickerFrame")
    end
    local picker = ColorPickerFrame
    if not picker or not picker.SetupColorPickerAndShow then
        if box then box:SetFocus(); box:HighlightText() end
        return
    end
    picker:SetupColorPickerAndShow({
        r = tonumber(initialHex:sub(1, 2), 16) / 255,
        g = tonumber(initialHex:sub(3, 4), 16) / 255,
        b = tonumber(initialHex:sub(5, 6), 16) / 255,
        hasOpacity = false,
        swatchFunc = function()
            local r, g, b = picker:GetColorRGB()
            onPick(string.format("%02X%02X%02X", math.floor(r * 255 + .5), math.floor(g * 255 + .5), math.floor(b * 255 + .5)))
        end,
        cancelFunc = function() onPick(initialHex) end,
    })
end

local function SwatchButton(parent, x, y, w, h, action)
    local b = CreateFrame("Button", nil, parent)
    b:SetPoint("TOPLEFT", x, y)
    b:SetSize(w, h)
    local bg = Fill(b, "BACKGROUND", C.well)
    Method(bg, "SetAllPoints", b)
    local border = Border(b, C.border, 1, "BORDER", 0)
    local chip = b:CreateTexture(nil, "ARTWORK")
    chip:SetPoint("TOPLEFT", 3, -3)
    chip:SetPoint("BOTTOMRIGHT", -3, 3)
    b:SetScript("OnEnter", function() border:SetColor(C.accentBright) end)
    b:SetScript("OnLeave", function() border:SetColor(C.border) end)
    b:SetScript("OnClick", action)
    return b, chip
end

local function ChooseColor(slot, key, box)
    local spell, class, mode = slot.key, K.class, K.db and K.db.mode
    if not spell then return end
    OpenColorPicker(ReadColor(spell, key, mode), function(hex) WriteColor(class, spell, key, hex, mode) end, box)
end

local function ColorControl(parent, slot, key, title, y)
    local label = Label(parent, title, 12, y - 4, 11, C.muted)
    local box = Edit(parent, 252, y, 68, 20, "CENTER")
    local b, chip = SwatchButton(parent, 220, y, 26, 20, function() ChooseColor(slot, key, box) end)
    box:SetMaxLetters(6)
    box:SetScript("OnEditFocusGained", function(self)
        self._focused = true
        self._border:SetColor(C.accent)
        self.spell, self.class, self.mode = slot.key, K.class, K.db and K.db.mode
    end)
    box:SetScript("OnEditFocusLost", function(self)
        self._focused = false
        self._border:SetColor(C.border)
        local hex = self:GetText()
        local spell, class, mode = self.spell, self.class, self.mode
        self.spell, self.class, self.mode = nil, nil, nil
        if spell then WriteColor(class, spell, key, hex, mode) end
        self:SetText(ReadColor(slot.key, key))
    end)
    box:SetScript("OnEscapePressed", function(self)
        self.spell, self.class, self.mode = nil, nil, nil
        self:ClearFocus()
    end)
    slot[key] = { label = label, button = b, chip = chip, edit = box }
end

local function V2SlotControl(parent, slot, colorKey, alphaKey, title, y)
    local label = Label(parent, title, 12, y - 4, 11, C.muted)
    local box = Edit(parent, 112, y, 64, 20, "CENTER")
    local b, chip = SwatchButton(parent, 80, y, 26, 20, function()
        local spell, class = slot.key, K.class
        if not spell then return end
        OpenColorPicker(ReadV2Color(spell, colorKey), function(hex) K.SetV2SpellColor(class, spell, colorKey, hex) end, box)
    end)
    box:SetMaxLetters(6)
    box:SetScript("OnEditFocusGained", function(self)
        self._focused = true
        self._border:SetColor(C.accent)
        self.spell, self.class = slot.key, K.class
    end)
    box:SetScript("OnEditFocusLost", function(self)
        self._focused = false
        self._border:SetColor(C.border)
        local hex, spell, class = self:GetText(), self.spell, self.class
        self.spell, self.class = nil, nil
        if spell then K.SetV2SpellColor(class, spell, colorKey, hex) end
        self:SetText(ReadV2Color(slot.key, colorKey))
    end)
    box:SetScript("OnEscapePressed", function(self) self.spell, self.class = nil, nil; self:ClearFocus() end)
    local function StepAlpha(delta)
        if not slot.key then return end
        local cur = ReadV2Alpha(slot.key, alphaKey)
        K.SetV2SpellAlpha(K.class, slot.key, alphaKey, math.floor((cur + delta) * 100 + .5) / 100)
    end
    local less = Button(parent, "-", 188, y, 22, function() StepAlpha(-.05) end, 20)
    local value = Label(parent, "", 212, y - 4, 11, C.text, "CENTER")
    value:SetWidth(42)
    local more = Button(parent, "+", 256, y, 22, function() StepAlpha(.05) end, 20)
    slot[colorKey] = {
        label = label, button = b, chip = chip, edit = box,
        less = less, value = value, more = more,
        SetShown = function(_, shown)
            label:SetShown(shown); b:SetShown(shown); box:SetShown(shown)
            less:SetShown(shown); value:SetShown(shown); more:SetShown(shown)
        end,
    }
end

local function Stepper(key, title, y, low, high, step)
    local label = Label(panel, title, 334, y - 4, 11, C.text)
    local function Change(delta)
        local value = math.floor((K.db[key] + delta) * 100 + .5) / 100
        Apply(key, math.max(low, math.min(high, value)))
    end
    local less = Button(panel, "-", 584, y, 24, function() Change(-step) end, 20)
    local value = Label(panel, "", 610, y - 4, 11, C.text, "CENTER")
    value:SetWidth(70)
    local more = Button(panel, "+", 682, y, 24, function() Change(step) end, 20)
    panel[key] = {
        label = label, less = less, more = more, value = value, low = low, high = high,
        SetShown = function(_, shown)
            label:SetShown(shown); less:SetShown(shown); value:SetShown(shown); more:SetShown(shown)
        end,
    }
end

local function V2Stepper(key, title, y, low, high, step, fmt)
    local label = Label(panel, title, 334, y - 4, 11, C.text)
    local function Change(delta)
        local value = math.floor((K.db.v2[key] + delta) * 100 + .5) / 100
        K.SetV2Option(key, math.max(low, math.min(high, value)))
    end
    local less = Button(panel, "-", 584, y, 24, function() Change(-step) end, 20)
    local value = Label(panel, "", 610, y - 4, 11, C.text, "CENTER")
    value:SetWidth(70)
    local more = Button(panel, "+", 682, y, 24, function() Change(step) end, 20)
    local ctl = {
        key = key, label = label, less = less, more = more, value = value, low = low, high = high, fmt = fmt,
        SetShown = function(_, shown)
            label:SetShown(shown); less:SetShown(shown); value:SetShown(shown); more:SetShown(shown)
        end,
    }
    panel[key == "scale" and "v2Scale" or key] = ctl
    return ctl
end

local function V2BandRow(toggleKey, colorKey, alphaKey, title, y)
    local check, label
    if toggleKey then
        check = Switch(panel, 334, y - 2, function(self) K.SetV2Option(toggleKey, not not self:GetChecked()) end)
        label = Label(panel, title, 378, y - 4, 11, C.text)
    else
        label = Label(panel, title, 334, y - 4, 11, C.text)
    end
    local box = Edit(panel, 514, y, 60, 20, "CENTER")
    local b, chip = SwatchButton(panel, 484, y, 24, 20, function()
        OpenColorPicker(K.db.v2[colorKey], function(hex) K.SetV2Option(colorKey, hex) end, box)
    end)
    box:SetMaxLetters(6)
    box:SetScript("OnEditFocusGained", function(self) self._focused = true; self._border:SetColor(C.accent) end)
    box:SetScript("OnEditFocusLost", function(self)
        self._focused = false
        self._border:SetColor(C.border)
        K.SetV2Option(colorKey, self:GetText())
        self:SetText(K.db.v2[colorKey])
    end)
    box:SetScript("OnEscapePressed", function(self) self:ClearFocus(); self:SetText(K.db.v2[colorKey]) end)
    local function StepAlpha(delta)
        local cur = K.db.v2[alphaKey]
        K.SetV2Option(alphaKey, math.floor((cur + delta) * 100 + .5) / 100)
    end
    local less = Button(panel, "-", 584, y, 22, function() StepAlpha(-.05) end, 20)
    local value = Label(panel, "", 608, y - 4, 11, C.text, "CENTER")
    value:SetWidth(42)
    local more = Button(panel, "+", 652, y, 22, function() StepAlpha(.05) end, 20)
    return {
        toggleKey = toggleKey, colorKey = colorKey, alphaKey = alphaKey,
        check = check, label = label, button = b, chip = chip, edit = box,
        less = less, value = value, more = more,
        SetShown = function(_, shown)
            if check then check:SetShown(shown) end
            label:SetShown(shown); b:SetShown(shown); box:SetShown(shown)
            less:SetShown(shown); value:SetShown(shown); more:SetShown(shown)
        end,
    }
end

local function Check(key, title, x, y)
    local b = Switch(panel, x, y, function(self) Apply(key, not not self:GetChecked()) end)
    b.label = Label(panel, title, x + 44, y - 2, 11, C.text)
    panel[key] = b
    return b
end

local function V2Check(field, key, title, x, y, sharedKey)
    local b = Switch(panel, x, y, function(self)
        local val = not not self:GetChecked()
        if sharedKey then Apply(sharedKey, val) else K.SetV2Option(key, val) end
    end)
    b.label = Label(panel, title, x + 44, y - 2, 11, C.text)
    panel[field] = b
    return b
end

local function V3Stepper(field, key, title, y, low, high, step)
    local label = Label(panel, title, 334, y - 4, 11, C.text)
    local function Change(delta)
        local value = math.floor((K.db.v3[key] + delta) * 100 + .5) / 100
        K.SetV3Option(key, math.max(low, math.min(high, value)))
    end
    local less = Button(panel, "-", 584, y, 24, function() Change(-step) end, 20)
    local value = Label(panel, "", 610, y - 4, 11, C.text, "CENTER")
    value:SetWidth(70)
    local more = Button(panel, "+", 682, y, 24, function() Change(step) end, 20)
    local ctl = {
        key = key, label = label, less = less, more = more, value = value, low = low, high = high,
        SetShown = function(_, shown)
            label:SetShown(shown); less:SetShown(shown); value:SetShown(shown); more:SetShown(shown)
        end,
    }
    panel[field] = ctl
    return ctl
end

local function V3Check(field, key, title, x, y, sharedKey)
    local b = Switch(panel, x, y, function(self)
        local val = not not self:GetChecked()
        if sharedKey then Apply(sharedKey, val) else K.SetV3Option(key, val) end
    end)
    b.label = Label(panel, title, x + 44, y - 2, 11, C.text)
    panel[field] = b
    return b
end

local function DrawSpells(selected)
    local isThresholds = K.db and K.db.mode == "thresholds"
    local source = isThresholds and (K.thresholdSpells or {}) or (K.spells or {})
    local filtered = {}
    for _, spell in ipairs(source) do
        if query == "" or spell.name:lower():find(query, 1, true) or (spell.group or ""):lower():find(query, 1, true) then
            filtered[#filtered + 1] = spell
        end
    end
    local pages = math.max(1, math.ceil(#filtered / PAGE_SIZE))
    page = math.min(page, pages)
    local classLabel = K.className or K.class or "Class"
    panel.class:SetText(isThresholds and (classLabel .. " threshold spells") or (classLabel .. " spells"))
    panel.counter:SetText(page .. " / " .. pages)
    panel.prev:SetEnabled(page > 1)
    panel.next:SetEnabled(page < pages)
    panel.empty:SetShown(#filtered == 0)
    if isThresholds then
        panel.empty:SetText(query == "" and "No health-threshold spells available." or "No matching threshold spells.")
    else
        panel.empty:SetText(query == "" and "No damaging spells available." or "No matching spells.")
    end
    for i, row in ipairs(panel.rows) do
        local spell = filtered[(page - 1) * PAGE_SIZE + i]
        row.key = spell and spell.key
        row:SetShown(spell ~= nil)
        if spell then
            row.icon:SetTexture(spell.icon or 134400)
            row.name:SetText(spell.name)
            local sub = spell.group or ""
            if isThresholds and K.GetThreshold then
                local thresh = K.GetThreshold(spell.key)
                if thresh then
                    local pctTxt = (thresh.below == false and ">= " or "<= ")
                        .. (K.FormatThresholdPercent and K.FormatThresholdPercent(thresh.percent) or (tostring(thresh.percent) .. "%")) .. " HP"
                    sub = sub ~= "" and (sub .. " - " .. pctTxt) or pctTxt
                end
            end
            row.group:SetText(sub)
            local isSelected = spell.key == selected[1] or spell.key == selected[2]
            row.check:SetChecked(isSelected)
            row._selected = isSelected
            if row.SyncVisual then row:SyncVisual() end
        end
    end
end

local function FormatEstimateHint(rows)
    if not rows then return nil end
    local mode = K.db and K.db.estimate or "midpoint"
    local r0 = rows[0]
    if r0 then
        local lo, hi, mid = r0.minimum, r0.maximum, r0.midpoint
        if lo and hi then
            if lo == hi then
                return string.format("Est: %d", lo)
            end
            return string.format("Est: %d-%d (%s: %d)", lo, hi, estimateNames[mode] or "Midpoint", r0[mode] or mid or lo)
        elseif mid then
            return string.format("Est: %d", mid)
        end
    elseif rows[1] and rows[5] then
        local a = rows[1][mode] or rows[1].midpoint or rows[1].minimum
        local b = rows[5][mode] or rows[5].midpoint or rows[5].maximum
        if a and b then
            return string.format("1-5 CP: %d-%d", a, b)
        end
    end
end

function K.RefreshSlotEstimates()
    if not panel or not panel:IsShown() then return end
    local isThresholds = K.db and K.db.mode == "thresholds"
    for _, slot in ipairs(panel.slots) do
        local key = slot.key
        local hint = ""
        local warn = false
        if isThresholds then
            if key and K.thresholdByKey and K.thresholdByKey[key] then
                local thresh = K.GetThreshold and K.GetThreshold(key)
                if not thresh then
                    hint = "Threshold unavailable"
                    warn = true
                else
                    hint = (K.FormatThresholdHint and K.FormatThresholdHint(thresh)) or ""
                end
            elseif key then
                hint = "Spell unavailable"
                warn = true
            end
        else
            if key and K.byKey[key] then
                local rows = K.GetDamageRows(key)
                if not rows then
                    hint = "Estimate unavailable"
                    warn = true
                else
                    hint = FormatEstimateHint(rows) or ""
                end
            elseif key then
                hint = "Spell unavailable"
                warn = true
            end
        end
        slot.hint:SetText(hint)
        local c = warn and C.expText or C.muted
        Method(slot.hint, "SetTextColor", c[1], c[2], c[3], 1)
    end
end

function K.RefreshSettings()
    if not panel or not panel:IsShown() or not K.db then return end
    local mode = K.db.mode
    local isBar = mode == "bar"
    local isBlocks = mode == "blocks"
    local isThresholds = mode == "thresholds"
    local v2 = K.db.v2
    local v3 = K.db.v3
    panel.modeBar:SetEnabled(not isBar)
    panel.modeBlocks:SetEnabled(not isBlocks)
    panel.modeThresholds:SetEnabled(not isThresholds)
    panel.modeHeading:SetText(
        isBlocks and "Mode: Overlay Blocks appearance"
        or (isThresholds and "Mode: Thresholds appearance" or "Mode: Vertical Bar appearance")
    )
    local selected = K.GetSelectedSpells()
    DrawSpells(selected)
    local catalog = isThresholds and K.thresholdByKey or K.byKey
    for i, slot in ipairs(panel.slots) do
        local key = selected[i]
        local spell = key and catalog and catalog[key]
        slot.key = key
        slot.name:SetText(spell and spell.name or key or "Empty")
        local nameColor = key and C.text or C.dim
        Method(slot.name, "SetTextColor", nameColor[1], nameColor[2], nameColor[3], 1)
        slot.clear:SetEnabled(key ~= nil)
        if slot.accentBar then slot.accentBar:SetShown(key ~= nil) end
        for _, color in ipairs({ "waitingcolor", "readycolor" }) do
            local control = slot[color]
            local hex = ReadColor(key, color)
            local showBarColors = key ~= nil and not isBlocks
            control.label:SetShown(showBarColors)
            control.button:SetShown(showBarColors)
            control.edit:SetShown(showBarColors)
            PaintChip(control.chip, hex, 1)
            if not control.edit:HasFocus() then control.edit:SetText(hex) end
        end
        if slot.v2Pairs then
            local rc, ra, wc, wa = K.GetV2SpellStyle(key)
            for _, pair in ipairs(slot.v2Pairs) do
                local ctl = slot[pair[1]]
                local hex = pair[1] == "readyColor" and rc or wc
                local alpha = pair[1] == "readyColor" and ra or wa
                ctl:SetShown(key ~= nil and isBlocks)
                PaintChip(ctl.chip, hex, alpha)
                if not ctl.edit:HasFocus() then ctl.edit:SetText(hex) end
                ctl.value:SetText(math.floor(alpha * 100 + .5) .. "%")
                ctl.less:SetEnabled(alpha > 0.05)
                ctl.more:SetEnabled(alpha < 1)
            end
        end
    end
    K.RefreshSlotEstimates()

    -- Mode: Vertical Bar controls
    panel.estLabel:SetShown(isBar)
    panel.estimate:SetShown(isBar)
    panel.estimate:SetText(estimateNames[K.db.estimate])
    for _, key in ipairs({ "lineborder", "thickness", "scale" }) do
        local control = panel[key]
        local value = K.db[key]
        control:SetShown(isBar)
        control.value:SetText(key == "scale" and (math.floor(value * 100 + .5) .. "%") or tostring(value))
        control.less:SetEnabled(value > control.low)
        control.more:SetEnabled(value < control.high)
    end
    panel.amounts:SetShown(isBar); panel.amounts.label:SetShown(isBar)
    panel.amounts:SetChecked(K.db.amounts)
    panel.targetFrame:SetShown(isBar); panel.targetFrame.label:SetShown(isBar)
    panel.targetFrame:SetChecked(K.db.targetFrame)
    panel.enabled:SetShown(isBar); panel.enabled.label:SetShown(isBar)
    panel.enabled:SetChecked(K.db.enabled)

    -- Mode: Thresholds controls
    for _, pair in ipairs({ { "v3Lineborder", "lineborder" }, { "v3Thickness", "thickness" }, { "v3Scale", "scale" } }) do
        local control = panel[pair[1]]
        local key = pair[2]
        local value = v3[key]
        control:SetShown(isThresholds)
        control.value:SetText(key == "scale" and (math.floor(value * 100 + .5) .. "%") or tostring(value))
        control.less:SetEnabled(value > control.low)
        control.more:SetEnabled(value < control.high)
    end
    panel.v3Amounts:SetShown(isThresholds); panel.v3Amounts.label:SetShown(isThresholds)
    panel.v3Amounts:SetChecked(v3.amounts)
    panel.v3TargetFrame:SetShown(isThresholds); panel.v3TargetFrame.label:SetShown(isThresholds)
    panel.v3TargetFrame:SetChecked(K.db.targetFrame)
    panel.v3Enabled:SetShown(isThresholds); panel.v3Enabled.label:SetShown(isThresholds)
    panel.v3Enabled:SetChecked(K.db.enabled)

    -- Mode: Overlay Blocks + Incoming Cast & Melee Preview controls
    panel.v2EstLabel:SetShown(isBlocks)
    panel.v2Estimate:SetShown(isBlocks)
    panel.v2Estimate:SetText(estimateNames[K.db.estimate])
    panel.v2Scale:SetShown(isBlocks)
    panel.v2Scale.value:SetText(math.floor(v2.scale * 100 + .5) .. "%")
    panel.v2Scale.less:SetEnabled(v2.scale > panel.v2Scale.low)
    panel.v2Scale.more:SetEnabled(v2.scale < panel.v2Scale.high)
    panel.v2Amounts:SetShown(isBlocks); panel.v2Amounts.label:SetShown(isBlocks); panel.v2Amounts:SetChecked(v2.amounts)
    panel.v2EdgeLine:SetShown(isBlocks); panel.v2EdgeLine.label:SetShown(isBlocks); panel.v2EdgeLine:SetChecked(v2.edgeLine)
    panel.v2Gradient:SetShown(isBlocks); panel.v2Gradient.label:SetShown(isBlocks); panel.v2Gradient:SetChecked(v2.gradient)
    panel.v2NoOverlap:SetShown(isBlocks); panel.v2NoOverlap.label:SetShown(isBlocks); panel.v2NoOverlap:SetChecked(v2.noOverlap)
    panel.edgeThickness:SetShown(isBlocks)
    panel.edgeThickness.value:SetText(string.format("%.2f", v2.edgeThickness):gsub("0+$", ""):gsub("%.$", ""))
    panel.edgeThickness.less:SetEnabled(v2.edgeThickness > panel.edgeThickness.low)
    panel.edgeThickness.more:SetEnabled(v2.edgeThickness < panel.edgeThickness.high)
    panel.v2CastHeader:SetShown(isBlocks)
    if panel.v2CastPip then panel.v2CastPip:SetShown(isBlocks) end
    if panel.v2CastRule then panel.v2CastRule:SetShown(isBlocks) end
    panel.v2CastPreview:SetShown(isBlocks); panel.v2CastPreview.label:SetShown(isBlocks); panel.v2CastPreview:SetChecked(v2.castPreview)
    local previewOn = isBlocks and v2.castPreview
    for _, band in ipairs(panel.v2Bands) do
        band:SetShown(previewOn)
        if band.check then band.check:SetChecked(v2[band.toggleKey]) end
        local hex, alpha = v2[band.colorKey], v2[band.alphaKey]
        PaintChip(band.chip, hex, alpha)
        if not band.edit:HasFocus() then band.edit:SetText(hex) end
        band.value:SetText(math.floor(alpha * 100 + .5) .. "%")
        band.less:SetEnabled(alpha > 0.05); band.more:SetEnabled(alpha < 1)
    end
    panel.minOffset:SetShown(previewOn)
    panel.minOffset.value:SetText(v2.minOffset > 0 and ("+" .. v2.minOffset .. "%") or (v2.minOffset .. "%"))
    panel.minOffset.less:SetEnabled(v2.minOffset > -100); panel.minOffset.more:SetEnabled(v2.minOffset < 100)
    local projOn = previewOn and v2.showProjectiles
    panel.v2ProjEdgeLine:SetShown(projOn); panel.v2ProjEdgeLine.label:SetShown(projOn); panel.v2ProjEdgeLine:SetChecked(v2.projEdgeLine)
    local meleeOn = previewOn and v2.showMelee
    panel.v2MeleeEdgeLine:SetShown(meleeOn); panel.v2MeleeEdgeLine.label:SetShown(meleeOn); panel.v2MeleeEdgeLine:SetChecked(v2.meleeEdgeLine)
    panel.v2TargetFrame:SetShown(isBlocks); panel.v2TargetFrame.label:SetShown(isBlocks); panel.v2TargetFrame:SetChecked(K.db.targetFrame)
    panel.v2Enabled:SetShown(isBlocks); panel.v2Enabled.label:SetShown(isBlocks); panel.v2Enabled:SetChecked(K.db.enabled)

    panel.note:SetText(
        isBlocks and "Kill blocks span 0 to threshold; cast, projectile & melee preview trails inward from current HP."
        or (isThresholds and "Choose up to two cast-threshold spells (e.g. Execute, Hammer of Wrath). Markers light up when castable."
        or "Choose up to two spells. Clear both slots to hide their markers.")
    )
end

local function CreatePanel()
    RefreshPalette()
    SyncHubTheme()

    panel = CreateFrame("Frame", "KillConfirmedSettings", UIParent)
    panel:Hide()
    panel:SetSize(720, 708)
    panel:SetPoint("CENTER")
    panel:SetFrameStrata("DIALOG")
    if ArchmageX and ArchmageX.MakeToplevel then ArchmageX.MakeToplevel(panel) elseif panel.SetToplevel then panel:SetToplevel(true) end
    panel:SetClampedToScreen(true)
    panel:SetMovable(true); panel:EnableMouse(true)
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart", function(self) self:StartMoving() end)
    panel:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)

    -- Hull + dual border + top accent crown + internal corner ticks
    local hull = Fill(panel, "BACKGROUND", C.hull)
    Method(hull, "SetAllPoints", panel)
    Border(panel, C.black, 1, "BORDER", 0)
    Border(panel, C.border, 1, "BORDER", 1)
    local crown = Fill(panel, "OVERLAY", C.accent)
    crown:SetPoint("TOPLEFT", panel, "TOPLEFT", 1, -1)
    crown:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -1, -1)
    Method(crown, "SetHeight", 2)
    panel.crown = crown
    local ticks = CornerTicks(panel, C.accentBright, 10, 8, 1, 2)
    panel.cornerTicks = ticks
    OnTheme(function()
        crown:SetColorTexture(unpack(C.accent))
        ticks:SetColor(C.accentBright)
    end)

    -- 46px Header Bar
    local header = CreateFrame("Frame", nil, panel)
    header:SetPoint("TOPLEFT", panel, "TOPLEFT", 2, -3)
    header:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -2, -3)
    Method(header, "SetHeight", 44)
    local hBg = Fill(header, "BACKGROUND", C.chrome)
    Method(hBg, "SetAllPoints", header)
    local hRule = Fill(header, "ARTWORK", C.hairline)
    hRule:SetPoint("BOTTOMLEFT", header, "BOTTOMLEFT", 0, 0)
    hRule:SetPoint("BOTTOMRIGHT", header, "BOTTOMRIGHT", 0, 0)
    Method(hRule, "SetHeight", 1)

    local iconFrame = CreateFrame("Frame", nil, header)
    iconFrame:SetPoint("TOPLEFT", header, "TOPLEFT", 10, -7)
    iconFrame:SetSize(30, 30)
    local iconBg = Fill(iconFrame, "BACKGROUND", C.well)
    Method(iconBg, "SetAllPoints", iconFrame)
    Border(iconFrame, C.border, 1, "BORDER", 0)
    local kcIcon = iconFrame:CreateTexture(nil, "ARTWORK")
    kcIcon:SetPoint("TOPLEFT", 1, -1)
    kcIcon:SetPoint("BOTTOMRIGHT", -1, 1)
    kcIcon:SetTexture("Interface\\AddOns\\ArchmageX\\Modules\\KillConfirmed\\Icon")
    Method(kcIcon, "SetTexCoord", 0.03, 0.97, 0.03, 0.97)
    panel.headerIcon = kcIcon

    Label(header, "KILLCONFIRMED", 48, -14, 14, C.text, "LEFT")

    local verPill = CreateFrame("Frame", nil, header)
    verPill:SetPoint("TOPLEFT", header, "TOPLEFT", 180, -12)
    verPill:SetSize(56, 20)
    local verBg = Fill(verPill, "BACKGROUND", C.accentPill)
    Method(verBg, "SetAllPoints", verPill)
    local verEdge = Border(verPill, C.accentEdge, 1, "BORDER", 0)
    local verTxt = verPill:CreateFontString(nil, "OVERLAY")
    Method(verTxt, "SetFont", FONT_PATH, 10, "")
    Method(verTxt, "SetTextColor", C.accentBright[1], C.accentBright[2], C.accentBright[3], 1)
    verTxt:SetPoint("CENTER", verPill, "CENTER", 0, 0)
    verTxt:SetJustifyH("CENTER")
    verTxt:SetText("v" .. tostring(K.version or ""))
    OnTheme(function()
        verBg:SetColorTexture(unpack(C.accentPill))
        verEdge:SetColor(C.accentEdge)
        Method(verTxt, "SetTextColor", C.accentBright[1], C.accentBright[2], C.accentBright[3], 1)
    end)

    -- Procedural Close Button
    local close = CreateFrame("Button", nil, header)
    close:SetPoint("TOPRIGHT", header, "TOPRIGHT", -10, -10)
    close:SetSize(24, 24)
    local closeBg = Fill(close, "BACKGROUND", C.btn)
    Method(closeBg, "SetAllPoints", close)
    local closeBorder = Border(close, C.border, 1, "BORDER", 0)
    local closeTxt = close:CreateFontString(nil, "OVERLAY")
    Method(closeTxt, "SetFont", FONT_PATH, 12, "")
    Method(closeTxt, "SetTextColor", C.text[1], C.text[2], C.text[3], 1)
    closeTxt:SetPoint("CENTER", close, "CENTER", 0, 0)
    closeTxt:SetText("X")
    close:SetScript("OnEnter", function()
        closeBg:SetColorTexture(unpack(C.closeHover))
        closeBorder:SetColor(C.closeBorder)
    end)
    close:SetScript("OnLeave", function()
        closeBg:SetColorTexture(unpack(C.btn))
        closeBorder:SetColor(C.border)
    end)
    close:SetScript("OnClick", function() panel:Hide() end)

    -- Left Column Card: Class Spell Selector
    local leftCard = CreateFrame("Frame", nil, panel)
    leftCard:SetPoint("TOPLEFT", panel, "TOPLEFT", 14, -58)
    leftCard:SetSize(306, 610)
    local leftBg = Fill(leftCard, "BACKGROUND", C.chrome)
    Method(leftBg, "SetAllPoints", leftCard)
    Border(leftCard, C.hairline, 1, "BORDER", 0)

    panel.class = SectionHeader(leftCard, "", 12, -12, 282)
    Label(leftCard, "Filter", 12, -41, 11, C.muted)
    panel.search = Edit(leftCard, 54, -36, 240, 22, "LEFT")
    panel.search:SetScript("OnTextChanged", function(self)
        query = self:GetText():lower(); page = 1; K.RefreshSettings()
    end)

    panel.rows = {}
    for i = 1, PAGE_SIZE do
        local row = CreateFrame("Button", nil, leftCard)
        row:SetPoint("TOPLEFT", 10, -68 - (i - 1) * 44)
        row:SetSize(286, 40)
        local rBg = Fill(row, "BACKGROUND", C.card)
        Method(rBg, "SetAllPoints", row)
        local rBorder = Border(row, C.hairline, 1, "BORDER", 0)
        local rAccent = Fill(row, "ARTWORK", C.accent)
        rAccent:SetPoint("TOPLEFT", row, "TOPLEFT", 1, -1)
        rAccent:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 1, 1)
        Method(rAccent, "SetWidth", 2)
        rAccent:Hide()

        row.check = CreateFrame("CheckButton", nil, row)
        row.check:SetSize(16, 16)
        row.check:SetPoint("LEFT", 10, 0)
        row.check:EnableMouse(false)
        local chkBg = Fill(row.check, "BACKGROUND", C.well)
        Method(chkBg, "SetAllPoints", row.check)
        local chkBorder = Border(row.check, C.border, 1, "BORDER", 0)
        local chkFill = Fill(row.check, "ARTWORK", C.accent)
        chkFill:SetPoint("TOPLEFT", row.check, "TOPLEFT", 3, -3)
        chkFill:SetPoint("BOTTOMRIGHT", row.check, "BOTTOMRIGHT", -3, 3)
        chkFill:Hide()
        local origRowChk = row.check.SetChecked
        function row.check:SetChecked(val)
            if origRowChk then origRowChk(self, val) end
            local on = not not val
            chkFill:SetShown(on)
            chkFill:SetColorTexture(unpack(C.accentBright))
            chkBorder:SetColor(on and C.accentEdge or C.border)
        end

        local iFrame = CreateFrame("Frame", nil, row)
        iFrame:SetSize(26, 26)
        iFrame:SetPoint("LEFT", 34, 0)
        local iBg = Fill(iFrame, "BACKGROUND", C.well)
        Method(iBg, "SetAllPoints", iFrame)
        Border(iFrame, C.border, 1, "BORDER", 0)
        row.icon = iFrame:CreateTexture(nil, "ARTWORK")
        row.icon:SetPoint("TOPLEFT", 1, -1)
        row.icon:SetPoint("BOTTOMRIGHT", -1, 1)
        Method(row.icon, "SetTexCoord", 0.07, 0.93, 0.07, 0.93)

        row.name = Label(row, "", 68, -6, 11.5, C.text)
        row.name:SetWidth(208)
        row.group = Label(row, "", 68, -22, 9.5, C.muted)
        row.group:SetWidth(208)

        row._hovered = false
        row._selected = false
        function row:SyncVisual()
            local sel = row._selected
            rAccent:SetShown(sel)
            rAccent:SetColorTexture(unpack(C.accent))
            if row._hovered then
                rBg:SetColorTexture(unpack(C.cardHover))
                rBorder:SetColor(C.borderHover)
            elseif sel then
                rBg:SetColorTexture(unpack(C.accentPill))
                rBorder:SetColor(C.accentEdge)
            else
                rBg:SetColorTexture(unpack(C.card))
                rBorder:SetColor(C.hairline)
            end
            chkFill:SetColorTexture(unpack(C.accentBright))
            chkBorder:SetColor(sel and C.accentEdge or C.border)
        end
        OnTheme(function() row:SyncVisual() end)

        row:SetScript("OnEnter", function() row._hovered = true; row:SyncVisual() end)
        row:SetScript("OnLeave", function() row._hovered = false; row:SyncVisual() end)
        row:SetScript("OnClick", function(self) if self.key then Toggle(self.key) end end)
        panel.rows[i] = row
    end

    panel.empty = Label(leftCard, "", 14, -86, 11, C.muted)
    panel.prev = Button(leftCard, "<", 10, -384, 36, function() page = page - 1; K.RefreshSettings() end, 24)
    panel.counter = Label(leftCard, "", 50, -390, 11, C.muted, "CENTER")
    panel.counter:SetWidth(206)
    panel.next = Button(leftCard, ">", 260, -384, 36, function() page = page + 1; K.RefreshSettings() end, 24)

    -- Left column bottom telemetry note card
    local tipCard = CreateFrame("Frame", nil, leftCard)
    tipCard:SetPoint("TOPLEFT", leftCard, "TOPLEFT", 10, -424)
    tipCard:SetSize(286, 174)
    local tipBg = Fill(tipCard, "BACKGROUND", C.well)
    Method(tipBg, "SetAllPoints", tipCard)
    Border(tipCard, C.hairline, 1, "BORDER", 0)
    SectionHeader(tipCard, "QUICK GUIDE", 12, -12, 262)
    local t1 = tipCard:CreateFontString(nil, "OVERLAY")
    Method(t1, "SetFont", FONT_PATH, 10.5, "")
    Method(t1, "SetTextColor", C.muted[1], C.muted[2], C.muted[3], 1)
    t1:SetPoint("TOPLEFT", 12, -36)
    t1:SetWidth(262)
    t1:SetJustifyH("LEFT")
    Method(t1, "SetWordWrap", true)
    t1:SetText("Select up to 2 learned spells for the active mode (damaging spells for Vertical Bar / Overlay Blocks, or HP-threshold spells for Thresholds). Click any swatch to open the picker or type a 6-digit hex code.")
    local t2 = tipCard:CreateFontString(nil, "OVERLAY")
    Method(t2, "SetFont", FONT_PATH, 10, "")
    Method(t2, "SetTextColor", C.dim[1], C.dim[2], C.dim[3], 1)
    t2:SetPoint("TOPLEFT", 12, -112)
    t2:SetWidth(262)
    t2:SetJustifyH("LEFT")
    Method(t2, "SetWordWrap", true)
    t2:SetText("Commands:\n/kc  -  Open settings\n/kc debug [spell]  -  Inspect live estimates")

    -- Right Column: Mode Segmented Tabs
    panel.modeLabel = Label(panel, "Mode:", 334, -64, 11, C.text)
    panel.modeBar = Button(panel, "Vertical Bar", 380, -58, 104, function() page = 1; Apply("mode", "bar") end, 26, true)
    panel.modeBlocks = Button(panel, "Overlay Blocks", 490, -58, 112, function() page = 1; Apply("mode", "blocks") end, 26, true)
    panel.modeThresholds = Button(panel, "Thresholds", 608, -58, 98, function() page = 1; Apply("mode", "thresholds") end, 26, true)

    -- Selected Spells Section
    SectionHeader(panel, "SELECTED SPELLS", 334, -94, 372)
    panel.slots = {}
    for i = 1, 2 do
        local y = -118 - (i - 1) * 98
        local card = CreateFrame("Frame", nil, panel)
        card:SetPoint("TOPLEFT", panel, "TOPLEFT", 334, y)
        card:SetSize(372, 92)
        local cBg = Fill(card, "BACKGROUND", C.chrome)
        Method(cBg, "SetAllPoints", card)
        Border(card, C.hairline, 1, "BORDER", 0)
        local cAccent = Fill(card, "ARTWORK", C.accent)
        cAccent:SetPoint("TOPLEFT", card, "TOPLEFT", 1, -1)
        cAccent:SetPoint("BOTTOMLEFT", card, "BOTTOMLEFT", 1, 1)
        Method(cAccent, "SetWidth", 2)
        cAccent:Hide()

        local badge = CreateFrame("Frame", nil, card)
        badge:SetPoint("TOPLEFT", card, "TOPLEFT", 10, -8)
        badge:SetSize(18, 18)
        local bBg = Fill(badge, "BACKGROUND", C.accentPill)
        Method(bBg, "SetAllPoints", badge)
        local bEdge = Border(badge, C.accentEdge, 1, "BORDER", 0)
        local bTxt = badge:CreateFontString(nil, "OVERLAY")
        Method(bTxt, "SetFont", FONT_PATH, 10, "")
        Method(bTxt, "SetTextColor", C.accentBright[1], C.accentBright[2], C.accentBright[3], 1)
        bTxt:SetPoint("CENTER", badge, "CENTER", 0, 0)
        bTxt:SetText(tostring(i))
        OnTheme(function()
            cAccent:SetColorTexture(unpack(C.accent))
            bBg:SetColorTexture(unpack(C.accentPill))
            bEdge:SetColor(C.accentEdge)
            Method(bTxt, "SetTextColor", C.accentBright[1], C.accentBright[2], C.accentBright[3], 1)
        end)

        local slot = {
            accentBar = cAccent,
            name = Label(card, "", 34, -6, 12, C.text),
            hint = Label(card, "", 34, -21, 9.5, C.muted),
        }
        slot.name:SetWidth(272)
        slot.hint:SetWidth(272)
        slot.clear = Button(card, "Clear", 314, -7, 50, function() if slot.key then Toggle(slot.key) end end, 20)
        ColorControl(card, slot, "waitingcolor", "Not ready color", -40)
        ColorControl(card, slot, "readycolor", "Ready color", -65)
        V2SlotControl(card, slot, "waitingColor", "waitingAlpha", "Wait", -40)
        V2SlotControl(card, slot, "readyColor", "readyAlpha", "Ready", -65)
        slot.v2Pairs = { { "waitingColor", "waitingAlpha" }, { "readyColor", "readyAlpha" } }
        panel.slots[i] = slot
    end

    -- Mode Appearance Header
    panel.modeHeading = SectionHeader(panel, "", 334, -318, 372)
    local function CycleEstimate()
        for i, value in ipairs(estimates) do
            if value == K.db.estimate then Apply("estimate", estimates[i % #estimates + 1]); return end
        end
    end

    -- Mode: Vertical Bar controls
    panel.estLabel = Label(panel, "Damage estimate", 334, -346, 11, C.text)
    panel.estimate = Button(panel, "", 584, -342, 122, CycleEstimate, 22)
    Stepper("lineborder", "Outline thickness", -370, 0, 8, .5)
    Stepper("thickness", "Bar thickness", -398, 1, 20, .5)
    Stepper("scale", "Marker scale", -426, .5, 2, .1)
    Check("amounts", "Show damage numbers", 334, -456)
    Check("targetFrame", "Show on target frame", 334, -482)
    Check("enabled", "Enable markers", 334, -508)

    -- Mode: Thresholds controls (cleanly isolated in db.v3)
    V3Stepper("v3Lineborder", "lineborder", "Outline thickness", -344, 0, 8, .5)
    V3Stepper("v3Thickness", "thickness", "Bar thickness", -372, 1, 20, .5)
    V3Stepper("v3Scale", "scale", "Marker scale", -400, .5, 2, .1)
    V3Check("v3Amounts", "amounts", "Show threshold %", 334, -430)
    V3Check("v3TargetFrame", "targetFrame", "Show on target frame", 334, -456, "targetFrame")
    V3Check("v3Enabled", "enabled", "Enable markers", 334, -482, "enabled")

    -- Mode: Overlay Blocks controls (cleanly isolated in db.v2)
    panel.v2EstLabel = Label(panel, "Kill block estimate", 334, -346, 11, C.text)
    panel.v2Estimate = Button(panel, "", 584, -342, 122, CycleEstimate, 22)
    V2Stepper("scale", "Number scale", -368, .5, 2, .1)
    V2Stepper("edgeThickness", "Edge thickness", -394, .25, 10, .25)
    V2Check("v2Amounts", "amounts", "Show numbers", 334, -422)
    V2Check("v2EdgeLine", "edgeLine", "Edge line", 524, -422)
    V2Check("v2Gradient", "gradient", "Bar gradient", 334, -446)
    V2Check("v2NoOverlap", "noOverlap", "No overlap", 524, -446)

    -- Incoming Cast, Projectile & Melee Preview
    panel.v2CastHeader, panel.v2CastPip, panel.v2CastRule = SectionHeader(panel, "Incoming cast & melee preview", 334, -474, 372)
    V2Check("v2CastPreview", "castPreview", "Enable", 614, -473)
    panel.v2Bands = {
        V2BandRow(nil, "coreColor", "coreAlpha", "Core (0-Min)", -496),
        V2BandRow("showMax", "maxColor", "maxAlpha", "Max range", -522),
        V2BandRow("showProjectiles", "projColor", "projAlpha", "Projectiles", -548),
        V2BandRow("showMelee", "meleeColor", "meleeAlpha", "Melee", -574),
    }
    V2Stepper("minOffset", "Min offset", -600, -100, 100, 5)
    V2Check("v2ProjEdgeLine", "projEdgeLine", "Projectile edge", 334, -626)
    V2Check("v2MeleeEdgeLine", "meleeEdgeLine", "Melee edge", 524, -626)
    V2Check("v2TargetFrame", "targetFrame", "Show on target frame", 334, -650, "targetFrame")
    V2Check("v2Enabled", "enabled", "Enable overlays", 524, -650, "enabled")

    -- 30px Footer Bar
    local footer = CreateFrame("Frame", nil, panel)
    footer:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", 2, 2)
    footer:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -2, 2)
    Method(footer, "SetHeight", 28)
    local fBg = Fill(footer, "BACKGROUND", C.chrome)
    Method(fBg, "SetAllPoints", footer)
    local fRule = Fill(footer, "ARTWORK", C.hairline)
    fRule:SetPoint("TOPLEFT", footer, "TOPLEFT", 0, 0)
    fRule:SetPoint("TOPRIGHT", footer, "TOPRIGHT", 0, 0)
    Method(fRule, "SetHeight", 1)

    panel.note = Label(footer, "", 12, -8, 10, C.muted)
    panel.note:SetWidth(630)

    local cmdPill = CreateFrame("Frame", nil, footer)
    cmdPill:SetPoint("RIGHT", footer, "RIGHT", -10, 0)
    cmdPill:SetSize(38, 18)
    local cmdBg = Fill(cmdPill, "BACKGROUND", C.well)
    Method(cmdBg, "SetAllPoints", cmdPill)
    Border(cmdPill, C.border, 1, "BORDER", 0)
    local cmdTxt = cmdPill:CreateFontString(nil, "OVERLAY")
    Method(cmdTxt, "SetFont", FONT_PATH, 9.5, "")
    Method(cmdTxt, "SetTextColor", C.muted[1], C.muted[2], C.muted[3], 1)
    cmdTxt:SetPoint("CENTER", cmdPill, "CENTER", 0, 0)
    cmdTxt:SetText("/kc")

    if UISpecialFrames then UISpecialFrames[#UISpecialFrames + 1] = "KillConfirmedSettings" end
end

function K.OpenSettings()
    if not K.db then return end
    if not panel then CreatePanel() end
    RefreshTheme()
    panel:Show(); panel:Raise(); K.RefreshSettings()
end

SLASH_KILLCONFIRMED1 = "/kc"
SLASH_KILLCONFIRMED2 = "/killconfirmed"
SlashCmdList.KILLCONFIRMED = function(msg)
    local cmd, arg = type(msg) == "string" and msg:match("^%s*(%S*)%s*(.-)%s*$") or "", ""
    cmd = (cmd or ""):lower()
    if cmd == "mirror" and K.DebugMirror then K.DebugMirror(); return end
    if (cmd == "debug" or cmd == "inspect") and K.DebugSpells then K.DebugSpells(arg); return end
    K.OpenSettings()
end

local function Register()
    SyncHubTheme()
    if not ArchmageX or type(ArchmageX.Register) ~= "function" then return end
    ArchmageX:Register("KillConfirmed", {
        title = K.title, version = K.version, alias = "kc", icon = "Interface\\AddOns\\ArchmageX\\Modules\\KillConfirmed\\Icon",
        description = "Mark estimated spell damage on your target's health bar.",
        settings = K.OpenSettings, open = K.OpenSettings,
        isEnabled = function() return K.db and K.db.enabled end,
        setEnabled = function(v) if K.db then Apply("enabled", not not v) end end,
    })
end
Register()
local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(_, _, name)
    if name == ADDON or name == "ArchmageX" then Register() end
end)
