local _, N = ...
local unpack = unpack or table.unpack
local FONT_PATH = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"

-- Default Tesla Roadster Crimson base + 27 distinct, non-overlapping class/spec
-- palettes (9 Classic classes x 3 trees) and 9 class fallbacks for <10 / hybrid.
local DEFAULT_THEME = { key = "default", label = "Roadster Red", r = 0.910, g = 0.129, b = 0.153 }

local SPEC_THEMES = {
    MAGE = {
        { key = "MAGE_1", label = "Arcane Mage",         r = 0.608, g = 0.361, b = 1.000 }, -- Arcane purple
        { key = "MAGE_2", label = "Fire Mage",           r = 1.000, g = 0.259, b = 0.094 }, -- Hot orange-red
        { key = "MAGE_3", label = "Frost Mage",          r = 0.290, g = 0.498, b = 0.659 }, -- Deep icy steel-blue
    },
    WARRIOR = {
        { key = "WARRIOR_1", label = "Arms Warrior",        r = 0.557, g = 0.616, b = 0.690 }, -- Tempered battle steel
        { key = "WARRIOR_2", label = "Fury Warrior",        r = 0.839, g = 0.122, b = 0.235 }, -- Bloodlust ruby-crimson
        { key = "WARRIOR_3", label = "Protection Warrior",  r = 0.722, g = 0.478, b = 0.267 }, -- Forged shield bronze
    },
    PALADIN = {
        { key = "PALADIN_1", label = "Holy Paladin",        r = 0.949, g = 0.831, b = 0.420 }, -- Radiant sunbeam gold
        { key = "PALADIN_2", label = "Protection Paladin",  r = 0.788, g = 0.698, b = 0.541 }, -- Aegis ivory-brass
        { key = "PALADIN_3", label = "Retribution Paladin", r = 0.910, g = 0.435, b = 0.478 }, -- Avenging crusader rose
    },
    HUNTER = {
        { key = "HUNTER_1", label = "Beast Mastery",       r = 0.831, g = 0.541, b = 0.157 }, -- Savanna amber-ochre
        { key = "HUNTER_2", label = "Marksmanship",        r = 0.478, g = 0.620, b = 0.322 }, -- Ranger woodland olive
        { key = "HUNTER_3", label = "Survival Hunter",     r = 0.220, g = 0.490, b = 0.322 }, -- Deep pine-spruce green
    },
    ROGUE = {
        { key = "ROGUE_1", label = "Assassination",       r = 0.600, g = 0.800, b = 0.180 }, -- Venom acid-chartreuse
        { key = "ROGUE_2", label = "Combat Rogue",        r = 0.878, g = 0.706, b = 0.133 }, -- Swashbuckler saffron
        { key = "ROGUE_3", label = "Subtlety Rogue",      r = 0.322, g = 0.361, b = 0.612 }, -- Midnight stealth indigo
    },
    PRIEST = {
        { key = "PRIEST_1", label = "Discipline Priest",   r = 0.831, g = 0.863, b = 0.910 }, -- Luminous alabaster
        { key = "PRIEST_2", label = "Holy Priest",         r = 0.941, g = 0.725, b = 0.549 }, -- Sanctuary ivory-peach
        { key = "PRIEST_3", label = "Shadow Priest",       r = 0.451, g = 0.208, b = 0.561 }, -- Deep void plum-violet
    },
    SHAMAN = {
        { key = "SHAMAN_1", label = "Elemental Shaman",    r = 0.200, g = 0.420, b = 0.902 }, -- Storm-arc cobalt
        { key = "SHAMAN_2", label = "Enhancement Shaman",  r = 0.161, g = 0.722, b = 0.769 }, -- Windfury storm-cyan
        { key = "SHAMAN_3", label = "Restoration Shaman",  r = 0.157, g = 0.659, b = 0.549 }, -- Tidal seafoam-teal
    },
    WARLOCK = {
        { key = "WARLOCK_1", label = "Affliction Warlock",  r = 0.302, g = 0.769, b = 0.302 }, -- Soulrot fel-green
        { key = "WARLOCK_2", label = "Demonology Warlock",  r = 0.769, g = 0.259, b = 0.722 }, -- Nether magenta-orchid
        { key = "WARLOCK_3", label = "Destruction Warlock", r = 0.949, g = 0.455, b = 0.122 }, -- Brimstone chaos-orange
    },
    DRUID = {
        { key = "DRUID_1", label = "Balance Druid",       r = 0.478, g = 0.561, b = 1.000 }, -- Astral periwinkle
        { key = "DRUID_2", label = "Feral Druid",         r = 0.780, g = 0.345, b = 0.220 }, -- Predator rust-terracotta
        { key = "DRUID_3", label = "Restoration Druid",   r = 0.196, g = 0.761, b = 0.420 }, -- Emerald dream viridian
    },
}

local CLASS_FALLBACK = {
    MAGE    = { key = "MAGE_0",    label = "Mage",    r = 0.455, g = 0.494, b = 0.808 },
    WARRIOR = { key = "WARRIOR_0", label = "Warrior", r = 0.690, g = 0.541, b = 0.420 },
    PALADIN = { key = "PALADIN_0", label = "Paladin", r = 0.886, g = 0.620, b = 0.643 },
    HUNTER  = { key = "HUNTER_0",  label = "Hunter",  r = 0.525, g = 0.686, b = 0.365 },
    ROGUE   = { key = "ROGUE_0",   label = "Rogue",   r = 0.855, g = 0.780, b = 0.290 },
    PRIEST  = { key = "PRIEST_0",  label = "Priest",  r = 0.780, g = 0.808, b = 0.855 },
    SHAMAN  = { key = "SHAMAN_0",  label = "Shaman",  r = 0.180, g = 0.549, b = 0.780 },
    WARLOCK = { key = "WARLOCK_0", label = "Warlock", r = 0.580, g = 0.380, b = 0.780 },
    DRUID   = { key = "DRUID_0",   label = "Druid",   r = 0.820, g = 0.502, b = 0.243 },
}

N.SPEC_THEMES = SPEC_THEMES
N.DEFAULT_THEME = DEFAULT_THEME

-- Neutral forged obsidian carbon surfaces + live-updated theme accent slots.
local C = {
    black        = { 0.000, 0.000, 0.000, 1.00 },
    hull         = { 0.031, 0.035, 0.043, 1.00 },
    chrome       = { 0.051, 0.057, 0.071, 1.00 },
    card         = { 0.071, 0.078, 0.094, 0.96 },
    cardHover    = { 0.114, 0.086, 0.102, 1.00 },
    well         = { 0.027, 0.031, 0.039, 1.00 },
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
    sheen        = { 1.000, 1.000, 1.000, 0.05 },
    on           = { 0.960, 0.165, 0.192, 1.00 },
    onTrack      = { 0.275, 0.047, 0.063, 1.00 },
    onEdge       = { 0.960, 0.220, 0.247, 0.92 },
    off          = { 0.290, 0.314, 0.365, 1.00 },
    offTrack     = { 0.047, 0.051, 0.063, 1.00 },
    offEdge      = { 0.200, 0.216, 0.251, 1.00 },
    thumbOn      = { 0.980, 0.945, 0.945, 1.00 },
    thumbOff     = { 0.560, 0.592, 0.655, 1.00 },
    glyph        = { 0.780, 0.808, 0.855, 1.00 },
    glyphOpen    = { 0.960, 0.910, 0.920, 1.00 },
    text         = { 0.945, 0.957, 0.973, 1.00 },
    muted        = { 0.588, 0.620, 0.678, 1.00 },
    dim          = { 0.420, 0.451, 0.510, 1.00 },
    track        = { 0.047, 0.051, 0.063, 0.95 },
    thumbScroll  = { 0.820, 0.165, 0.192, 0.68 },
    thumbScrollH = { 1.000, 0.294, 0.318, 0.95 },
    pipOff       = { 0.255, 0.118, 0.133, 0.92 },
    expText      = { 1.000, 0.780, 0.280, 1.00 },
    expPill      = { 0.165, 0.118, 0.035, 1.00 },
    expEdge      = { 0.820, 0.580, 0.150, 0.92 },
    tooltipRGB   = { 1.000, 0.360, 0.390 },
    onHex        = "|cffff454cON|r",
}

local function Clamp01(v) return math.max(0, math.min(1, v)) end
local function SetRGBA(dst, r, g, b, a)
    dst[1], dst[2], dst[3], dst[4] = Clamp01(r), Clamp01(g), Clamp01(b), a or 1
end

local function ApplyPalette(theme)
    local r, g, b = theme.r, theme.g, theme.b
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
    SetRGBA(C.on,           r * 1.05 + 0.04, g * 1.05 + 0.04, b * 1.05 + 0.04, 1.00)
    SetRGBA(C.onTrack,      0.018 + r * 0.285, 0.018 + g * 0.285, 0.024 + b * 0.285, 1.00)
    SetRGBA(C.onEdge,       r * 1.06 + 0.04, g * 1.06 + 0.04, b * 1.06 + 0.04, 0.92)
    SetRGBA(C.thumbOn,      0.920 + r * 0.07, 0.920 + g * 0.07, 0.920 + b * 0.07, 1.00)
    SetRGBA(C.glyphOpen,    0.880 + r * 0.10, 0.880 + g * 0.10, 0.880 + b * 0.10, 1.00)
    SetRGBA(C.thumbScroll,  r * 0.88, g * 0.88, b * 0.88, 0.68)
    SetRGBA(C.thumbScrollH, br, bg, bb, 0.95)
    SetRGBA(C.pipOff,       0.105 + r * 0.165, 0.105 + g * 0.165, 0.120 + b * 0.165, 0.92)
    C.tooltipRGB[1], C.tooltipRGB[2], C.tooltipRGB[3] = br, bg, bb
    C.onHex = string.format("|cff%02x%02x%02xON|r",
        math.floor(br * 255 + 0.5), math.floor(bg * 255 + 0.5), math.floor(bb * 255 + 0.5))
end

local function TableOK(v) return N.Public(v) and type(v) == "table" end

local function ReadTraitPoints()
    local spec = C_SpecializationInfo
    local group = N.Read(spec and spec.GetActiveSpecGroup) or N.Read(GetActiveTalentGroup)
    local config = (N.Number(group) and (group == 1 or group == 2))
        and N.Read(spec and spec.GetCombatConfigIDForSpecGroup, group) or nil
    if not N.Number(config) or config <= 0 then
        config = N.Read(C_ClassTalents and C_ClassTalents.GetActiveConfigID)
    end
    if not N.Number(config) or config <= 0 then return end
    local api = C_Traits
    local info = N.Read(api and api.GetConfigInfo, config)
    local treeID = TableOK(info) and TableOK(info.treeIDs) and info.treeIDs[1]
    if not N.Number(treeID) then return end
    local groups = N.Read(api.GetGroupDisplayInfoByTreeID, treeID)
    if not TableOK(groups) then return end
    local ordered = {}
    for _, entry in ipairs(groups) do
        if TableOK(entry) and N.Number(entry.groupID) and N.Number(entry.orderIndex) then
            ordered[#ordered + 1] = entry
        end
    end
    if #ordered ~= 3 then return end
    table.sort(ordered, function(a, b)
        return a.orderIndex == b.orderIndex and a.groupID < b.groupID or a.orderIndex < b.orderIndex
    end)
    local rows = N.Read(api.GetGroupCurrencyInfo, config, { ordered[1].groupID, ordered[2].groupID, ordered[3].groupID })
    if not TableOK(rows) or #rows == 0 then return end
    local points, byID = { 0, 0, 0 }, {}
    for i, entry in ipairs(ordered) do byID[entry.groupID] = i end
    for _, row in ipairs(rows) do
        if TableOK(row) then
            local idx = N.Number(row.traitNodeGroupID) and byID[row.traitNodeGroupID]
            local cur = idx and TableOK(row.currencyInfos) and row.currencyInfos[1]
            if cur and N.Number(cur.spent) and cur.spent >= 0 then points[idx] = cur.spent end
        end
    end
    return points
end

local function ReadClassicPoints()
    if type(GetTalentTabInfo) ~= "function" then return end
    local points = { 0, 0, 0 }
    for i = 1, 3 do
        local ok, a, b, c, d, e = pcall(GetTalentTabInfo, i)
        if not ok then return end
        local spent = N.Number(c) and c or (N.Number(e) and e or nil)
        if not N.Number(spent) or spent < 0 then return end
        points[i] = spent
    end
    return points
end

function N:GetActiveTheme()
    if not (self.db and self.db.specTheme == true) then return DEFAULT_THEME end
    local ok, _, classToken = pcall(UnitClass, "player")
    if not ok or not N.Public(classToken) or type(classToken) ~= "string" then return DEFAULT_THEME end
    local classSpecs = SPEC_THEMES[classToken]
    if not classSpecs then return DEFAULT_THEME end

    local points = ReadTraitPoints() or ReadClassicPoints()
    local bestIdx, bestSpent, tied = nil, 0, false
    if points then
        for i = 1, 3 do
            local spent = points[i] or 0
            if spent > bestSpent then
                bestIdx, bestSpent, tied = i, spent, false
            elseif spent == bestSpent and spent > 0 then
                tied = true
            end
        end
    end
    if bestIdx and not tied and classSpecs[bestIdx] then return classSpecs[bestIdx] end
    return CLASS_FALLBACK[classToken] or DEFAULT_THEME
end

local themeHooks = {}
local function OnTheme(fn)
    themeHooks[#themeHooks + 1] = fn
end
function N:OnThemeChange(fn)
    if type(fn) ~= "function" then return end
    for _, existing in ipairs(themeHooks) do
        if existing == fn then return end
    end
    themeHooks[#themeHooks + 1] = fn
end

function N:RefreshTheme()
    local theme = self:GetActiveTheme()
    self.activeTheme = theme
    ApplyPalette(theme)
    for _, fn in ipairs(themeHooks) do pcall(fn) end
    if self.window and self.window:IsShown() then self:RefreshList() end
    if self.settingsWindow and self.settingsWindow:IsShown() then self:RefreshOptions() end
    if self.patchNotesWindow and self.patchNotesWindow:IsShown() and self.RefreshPatchNotes then self:RefreshPatchNotes() end
end

ApplyPalette(DEFAULT_THEME)
N.activeTheme = DEFAULT_THEME

-- True 16:9 widescreen cockpit proportions (1168 / 657 = 1.7778, +10% default).
local PREF_W, PREF_H = 1168, 657
N.HUB_BASE_W, N.HUB_BASE_H = PREF_W, PREF_H
local PAD_X = 14

local function SnapPct(v, step, lo, hi)
    step = step or 5
    lo = lo or 70
    hi = hi or 200
    if not N.Number(v) then return 100 end
    local snapped = math.floor(v / step + 0.5) * step
    if snapped < lo then return lo end
    if snapped > hi then return hi end
    return snapped
end

local function SnapStep(value, step, low, high)
    if not N.Number(value) then return low end
    step = (N.Number(step) and step > 0) and step or 1
    local steps = math.floor((value - low) / step + 0.5)
    local snapped = low + steps * step
    snapped = math.floor(snapped * 10000 + 0.5) / 10000
    if snapped < low then snapped = low elseif snapped > high then snapped = high end
    return snapped
end

local function FormatStepValue(value, unit)
    if not N.Number(value) then return "" end
    local text = string.format("%.2f", value):gsub("0+$", ""):gsub("%.$", "")
    return text .. (unit or "")
end

local function CursorUI()
    if type(GetCursorPosition) ~= "function" then return nil, nil end
    local ok, x, y = pcall(GetCursorPosition)
    if not ok or not N.Number(x) or not N.Number(y) then return nil, nil end
    local scale = N.Read(UIParent.GetEffectiveScale, UIParent)
    if not N.Number(scale) or scale <= 0 then scale = 1 end
    return x / scale, y / scale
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

local function Border(frame, color, thickness, layer, inset)
    local t, i = thickness or 1, inset or 0
    local edges = {}
    local top = Fill(frame, layer or "BORDER", color)
    top:SetPoint("TOPLEFT", frame, "TOPLEFT", i, -i)
    top:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -i, -i)
    top:SetHeight(t)
    local bottom = Fill(frame, layer or "BORDER", color)
    bottom:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", i, i)
    bottom:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -i, i)
    bottom:SetHeight(t)
    local left = Fill(frame, layer or "BORDER", color)
    left:SetPoint("TOPLEFT", frame, "TOPLEFT", i, -i - t)
    left:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", i, i + t)
    left:SetWidth(t)
    local right = Fill(frame, layer or "BORDER", color)
    right:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -i, -i - t)
    right:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -i, i + t)
    right:SetWidth(t)
    edges.top, edges.bottom, edges.left, edges.right = top, bottom, left, right
    function edges:SetColor(c)
        local r, g, b, a = unpack(c)
        top:SetColorTexture(r, g, b, a)
        bottom:SetColorTexture(r, g, b, a)
        left:SetColorTexture(r, g, b, a)
        right:SetColorTexture(r, g, b, a)
    end
    return edges
end

local function CornerTicks(frame, color, length, thickness, inset)
    local overlay = CreateFrame("Frame", nil, frame)
    overlay:SetAllPoints(frame)
    local baseLevel = N.Read(frame.GetFrameLevel, frame) or 0
    if overlay.SetFrameLevel then overlay:SetFrameLevel(baseLevel + 6) end
    local len, t, i = length or 9, thickness or 1, inset or 2
    local corners = {
        { "TOPLEFT",     i, -i },
        { "TOPRIGHT",   -i, -i },
        { "BOTTOMLEFT",  i,  i },
        { "BOTTOMRIGHT", -i, i },
    }
    local parts = {}
    for _, spec in ipairs(corners) do
        local point, ox, oy = spec[1], spec[2], spec[3]
        local h = Fill(overlay, "OVERLAY", color)
        h:SetPoint(point, overlay, point, ox, oy)
        h:SetSize(len, t)
        local v = Fill(overlay, "OVERLAY", color)
        v:SetPoint(point, overlay, point, ox, oy)
        v:SetSize(t, len)
        parts[#parts + 1] = h
        parts[#parts + 1] = v
    end
    function overlay:SetColor(c)
        local r, g, b, a = unpack(c)
        for _, tex in ipairs(parts) do tex:SetColorTexture(r, g, b, a) end
    end
    return overlay
end

local function Font(parent, size, color, justify)
    local text = parent:CreateFontString(nil, "OVERLAY")
    if not text:SetFont(FONT_PATH, size, "") then text:SetFont("Fonts\\FRIZQT__.TTF", size, "") end
    text:SetJustifyH(justify or "LEFT")
    if text.SetJustifyV then text:SetJustifyV("MIDDLE") end
    if text.SetShadowColor then text:SetShadowColor(0, 0, 0, 0.9) end
    if text.SetShadowOffset then text:SetShadowOffset(1, -1) end
    color = color or C.text
    text:SetTextColor(color[1], color[2], color[3])
    return text
end

local function Badge(parent, textKey, bgKey, borderKey, fontSize, padX, height)
    local pill = CreateFrame("Frame", nil, parent)
    pill:SetHeight(height or 18)
    pill.bg = Fill(pill, "BACKGROUND", C[bgKey or "accentPill"])
    pill.bg:SetAllPoints()
    pill.border = Border(pill, C[borderKey or "accentEdge"], 1, "BORDER", 0)
    pill.text = Font(pill, fontSize or 9.5, C[textKey or "accentBright"], "CENTER")
    pill.text:SetPoint("CENTER", pill, "CENTER", 0, 0)
    pill.text:SetWordWrap(false)
    local px = padX or 7
    function pill:SetLabel(value)
        value = tostring(value or "")
        self.text:SetText(value)
        local w = N.Read(self.text.GetStringWidth, self.text)
        if not N.Number(w) or w <= 0 then w = #value * ((fontSize or 9.5) * 0.56) end
        self:SetWidth(math.max(28, math.ceil(w) + px * 2))
    end
    OnTheme(function()
        local tc = C[textKey or "accentBright"]
        pill.bg:SetColorTexture(unpack(C[bgKey or "accentPill"]))
        pill.border:SetColor(C[borderKey or "accentEdge"])
        pill.text:SetTextColor(tc[1], tc[2], tc[3])
    end)
    return pill
end

local function Button(parent, label, width, height, callback, style, fontSize)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(width, height or 22)
    button:EnableMouse(true)
    button:RegisterForClicks("LeftButtonUp")

    button.bg = Fill(button, "BACKGROUND", style == "primary" and C.accentBtn or C.btn)
    button.bg:SetAllPoints()
    button.sheen = Fill(button, "ARTWORK", C.sheen)
    button.sheen:SetPoint("TOPLEFT", button, "TOPLEFT", 1, -1)
    button.sheen:SetPoint("TOPRIGHT", button, "TOPRIGHT", -1, -1)
    button.sheen:SetHeight(1)
    button.border = Border(button, style == "primary" and C.accentEdge or C.border, 1, "BORDER", 0)

    local textColor = style == "primary" and C.glyphOpen or (style == "close" and C.muted or C.text)
    local fSize = fontSize or (style == "close" and 11 or 10)
    local text = Font(button, fSize, textColor, style == "action" and "LEFT" or "CENTER")
    if style == "action" then
        button.bar = Fill(button, "ARTWORK", C.accent)
        button.bar:SetPoint("TOPLEFT", button, "TOPLEFT", 1, -1)
        button.bar:SetPoint("BOTTOMLEFT", button, "BOTTOMLEFT", 1, 1)
        button.bar:SetWidth(3)
        text:SetPoint("LEFT", button, "LEFT", 14, 0)
        text:SetPoint("RIGHT", button, "RIGHT", -26, 0)
        text:SetWordWrap(false)
        button.chevron = Font(button, 11, C.accentDim, "RIGHT")
        button.chevron:SetPoint("RIGHT", button, "RIGHT", -11, 0)
        button.chevron:SetText(">")
    else
        text:SetPoint("CENTER", button, "CENTER", 0, 0)
        text:SetWordWrap(false)
    end
    text:SetText(label or "")
    button.label = text
    function button:SetText(value) text:SetText(value or "") end
    function button:GetText() return text.GetText and text:GetText() or "" end

    local function Paint(hovered, pressed)
        local restBg = style == "primary" and C.accentBtn or C.btn
        local hovBg  = style == "close" and C.closeHover or (style == "primary" and C.accentBtnHov or C.btnHover)
        local downBg = style == "primary" and C.accentBtnDn or C.btnDown
        local restBd = style == "primary" and C.accentEdge or C.border
        local hovBd  = style == "close" and C.closeBorder or (style == "primary" and C.accentBright or C.borderHover)
        button.bg:SetColorTexture(unpack(pressed and downBg or (hovered and hovBg or restBg)))
        button.border:SetColor(hovered and hovBd or restBd)
        if style == "close" then
            local tc = hovered and C.text or C.muted
            text:SetTextColor(tc[1], tc[2], tc[3])
        elseif style == "primary" then
            local tc = hovered and C.text or C.glyphOpen
            text:SetTextColor(tc[1], tc[2], tc[3])
        elseif button.chevron then
            local cc = hovered and C.accentBright or C.accentDim
            button.chevron:SetTextColor(cc[1], cc[2], cc[3])
        end
        if button.bar then button.bar:SetColorTexture(unpack(C.accent)) end
    end
    button:SetScript("OnEnter", function(self) self.hovered = true; Paint(true, self.pressed) end)
    button:SetScript("OnLeave", function(self) self.hovered = false; self.pressed = false; Paint(false, false) end)
    button:SetScript("OnMouseDown", function(self) self.pressed = true; Paint(self.hovered, true) end)
    button:SetScript("OnMouseUp", function(self) self.pressed = false; Paint(self.hovered, false) end)
    button:SetScript("OnClick", callback)
    OnTheme(function() Paint(button.hovered, button.pressed) end)
    return button
end

local Tooltip, HideTooltip

local function IconButton(parent, kind, size, callback, style, tipTitle, tipBody, onHoverChange)
    local s = size or 14
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(s, s)
    button:EnableMouse(true)
    button:RegisterForClicks("LeftButtonUp")
    button.iconKind = kind

    button.bg = Fill(button, "BACKGROUND", style == "primary" and C.accentBtn or C.btn)
    button.bg:SetAllPoints()
    button.sheen = Fill(button, "ARTWORK", C.sheen)
    button.sheen:SetPoint("TOPLEFT", button, "TOPLEFT", 1, -1)
    button.sheen:SetPoint("TOPRIGHT", button, "TOPRIGHT", -1, -1)
    button.sheen:SetHeight(1)
    button.border = Border(button, style == "primary" and C.accentEdge or C.border, 1, "BORDER", 0)

    local primaryParts, accentParts = {}, {}
    local function Piece(w, h, ox, oy, accent)
        local tex = Fill(button, accent and "OVERLAY" or "ARTWORK", accent and C.text or (style == "primary" and C.glyphOpen or C.glyph))
        tex:SetSize(w, h)
        tex:SetPoint("CENTER", button, "CENTER", ox, oy)
        if accent then accentParts[#accentParts + 1] = tex else primaryParts[#primaryParts + 1] = tex end
        return tex
    end

    if kind == "settings" then
        -- Compact 3-bar Tesla/SpaceX sliders glyph tailored for 14x14.
        Piece(8, 1,  0,  3, false)
        Piece(8, 1,  0,  0, false)
        Piece(8, 1,  0, -3, false)
        Piece(2, 2, -2,  3, true)
        Piece(2, 2,  2,  0, true)
        Piece(2, 2, -1, -3, true)
    elseif kind == "notes" then
        -- Procedural changelog / document page with dog-ear fold and text lines (tailored for 24x24).
        Piece(1, 13, -5,    0,   false)
        Piece(11, 1,  0,   -6,   false)
        Piece(8,  1, -1.5,  6,   false)
        Piece(1, 10,  5,   -1.5, false)
        Piece(1,  3,  2,    5,   true)
        Piece(3,  1,  3.5,  3.5, true)
        Piece(1,  1,  3,    5,   true)
        Piece(1,  1,  4,    4,   true)
        Piece(4,  1, -1.5,  2.5, true)
        Piece(6,  1, -0.5, -0.5, false)
        Piece(5,  1, -1,   -3.5, false)
    elseif kind == "errors" then
        -- Procedural warning octagon with exclamation mark (tailored for 24x24).
        Piece(7, 1,  0,  6, false)
        Piece(7, 1,  0, -6, false)
        Piece(1, 7, -6,  0, false)
        Piece(1, 7,  6,  0, false)
        Piece(1, 1, -4,  5, false); Piece(1, 1, -5,  4, false)
        Piece(1, 1,  4,  5, false); Piece(1, 1,  5,  4, false)
        Piece(1, 1, -4, -5, false); Piece(1, 1, -5, -4, false)
        Piece(1, 1,  4, -5, false); Piece(1, 1,  5, -4, false)
        Piece(2, 5,  0,  1.5, true)
        Piece(2, 2,  0, -3.5, true)
    elseif kind == "sync" then
        -- Procedural opposing sync arrows (tailored for 24x24).
        Piece(9, 1, -0.5,  3, false)
        Piece(1, 3, -5,    2, false)
        Piece(1, 1,  5,    3, true)
        Piece(1, 1,  4,    4, true); Piece(1, 1,  4,  2, true)
        Piece(1, 1,  3,    5, true); Piece(1, 1,  3,  1, true)
        Piece(9, 1,  0.5, -3, false)
        Piece(1, 3,  5,   -2, false)
        Piece(1, 1, -5,   -3, true)
        Piece(1, 1, -4,   -2, true); Piece(1, 1, -4, -4, true)
        Piece(1, 1, -3,   -1, true); Piece(1, 1, -3, -5, true)
    else
        -- Compact pop-out / launch window glyph tailored for 14x14.
        Piece(1, 6, -3, -0.5, false)
        Piece(6, 1, -0.5, -3, false)
        Piece(3, 1, -2,  3, false)
        Piece(1, 3,  3, -2, false)
        Piece(3, 1,  2,  3, true)
        Piece(1, 3,  3,  2, true)
        Piece(1, 1,  0,  0, true)
        Piece(1, 1,  1,  1, true)
        Piece(1, 1,  2,  2, true)
    end
    button.glyphParts, button.accentParts = primaryParts, accentParts

    local function Paint(hovered, pressed)
        local restBg = style == "primary" and C.accentBtn or C.btn
        local hovBg  = style == "primary" and C.accentBtnHov or C.btnHover
        local downBg = style == "primary" and C.accentBtnDn or C.btnDown
        local restBd = style == "primary" and C.accentEdge or C.border
        local hovBd  = style == "primary" and C.accentBright or C.borderHover
        button.bg:SetColorTexture(unpack(pressed and downBg or (hovered and hovBg or restBg)))
        button.border:SetColor(hovered and hovBd or restBd)
        local pCol = hovered and C.text or (style == "primary" and C.glyphOpen or C.glyph)
        local aCol
        if kind == "notes" or kind == "errors" or kind == "sync" then
            aCol = hovered and C.accentBright or C.accent
        elseif kind == "settings" then
            aCol = hovered and C.accentBright or C.text
        else
            aCol = hovered and C.text or C.glyphOpen
        end
        for _, tex in ipairs(primaryParts) do tex:SetColorTexture(unpack(pCol)) end
        for _, tex in ipairs(accentParts) do tex:SetColorTexture(unpack(aCol)) end
    end
    Paint(false, false)

    button:SetScript("OnEnter", function(self)
        self.hovered = true
        Paint(true, self.pressed)
        if onHoverChange then onHoverChange(true) end
        if tipTitle then Tooltip(self, type(tipTitle) == "function" and tipTitle() or tipTitle, tipBody) end
    end)
    button:SetScript("OnLeave", function(self)
        self.hovered = false
        self.pressed = false
        Paint(false, false)
        if onHoverChange then onHoverChange(false) end
        HideTooltip(self)
    end)
    button:SetScript("OnMouseDown", function(self) self.pressed = true; Paint(self.hovered, true) end)
    button:SetScript("OnMouseUp", function(self) self.pressed = false; Paint(self.hovered, false) end)
    button:SetScript("OnClick", callback)
    OnTheme(function() Paint(button.hovered, button.pressed) end)
    return button
end

local function ToggleSwitch(parent, onToggle, width, height)
    local swW, swH = width or 44, height or 20
    local thumbW, thumbH = math.floor(swW * 0.40), swH - 6
    local sw = CreateFrame("Button", nil, parent)
    sw:SetSize(swW, swH)
    sw:EnableMouse(true)
    sw:RegisterForClicks("LeftButtonUp")
    sw.checked = false

    sw.track = Fill(sw, "BACKGROUND", C.offTrack)
    sw.track:SetAllPoints()
    sw.border = Border(sw, C.offEdge, 1, "BORDER", 0)

    -- Left bright theme slit (visible when ON) and right steel dot (visible when OFF).
    sw.ledOn = Fill(sw, "ARTWORK", C.accentBright)
    sw.ledOn:SetPoint("LEFT", sw, "LEFT", 6, 0)
    sw.ledOn:SetSize(7, 2)
    sw.ledOn:Hide()

    sw.ledOff = Fill(sw, "ARTWORK", C.off)
    sw.ledOff:SetPoint("RIGHT", sw, "RIGHT", -7, 0)
    sw.ledOff:SetSize(3, 3)

    sw.thumb = Fill(sw, "OVERLAY", C.thumbOff)
    sw.thumb:SetSize(thumbW, thumbH)
    sw.thumb:SetPoint("LEFT", sw, "LEFT", 3, 0)

    local function Render()
        local on = sw.checked == true
        sw.track:SetColorTexture(unpack(on and C.onTrack or C.offTrack))
        sw.border:SetColor(sw.hovered and (on and C.accentBright or C.borderHover) or (on and C.onEdge or C.offEdge))
        sw.ledOn:SetColorTexture(unpack(C.accentBright))
        sw.thumb:SetColorTexture(unpack(on and C.thumbOn or (sw.hovered and C.text or C.thumbOff)))
        sw.thumb:ClearAllPoints()
        if on then
            sw.thumb:SetPoint("RIGHT", sw, "RIGHT", -3, 0)
        else
            sw.thumb:SetPoint("LEFT", sw, "LEFT", 3, 0)
        end
        sw.ledOn:SetShown(on)
        sw.ledOff:SetShown(not on)
    end
    function sw:SetChecked(value)
        self.checked = value == true
        Render()
    end
    function sw:GetChecked()
        return self.checked == true
    end
    sw:SetScript("OnEnter", function(self) self.hovered = true; Render() end)
    sw:SetScript("OnLeave", function(self) self.hovered = false; Render() end)
    sw:SetScript("OnClick", function(self)
        self.checked = not self.checked
        Render()
        if onToggle then onToggle(self) end
    end)
    OnTheme(Render)
    Render()
    return sw
end

local function ViewportSize(prefW, prefH, minW, minH)
    local uiW = N.Read(UIParent.GetWidth, UIParent)
    local uiH = N.Read(UIParent.GetHeight, UIParent)
    if not N.Number(uiW) or uiW <= 0 then uiW = 1365 end
    if not N.Number(uiH) or uiH <= 0 then uiH = 768 end
    local w = math.min(prefW, math.max(minW or 480, math.floor(uiW - 40)))
    local h = math.min(prefH, math.max(minH or 340, math.floor(uiH - 40)))
    return w, h
end

local function Panel(name, title, width, height, headerHeight, footerHeight)
    local hdrH, ftrH = headerHeight or 48, footerHeight or 40
    local frame = CreateFrame("Frame", name, UIParent)
    frame:Hide()
    frame:SetSize(width, height)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("DIALOG")
    if N.MakeToplevel then N.MakeToplevel(frame) elseif frame.SetToplevel then frame:SetToplevel(true) end
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:SetMovable(true)

    -- Forged obsidian carbon hull + dual frame (1px black + 1px gunmetal).
    frame.bg = Fill(frame, "BACKGROUND", C.hull)
    frame.bg:SetAllPoints()
    frame.outerBorder = Border(frame, C.black, 1, "BORDER", 0)
    frame.innerBorder = Border(frame, C.border, 1, "BORDER", 1)

    -- Top telemetry bar & cockpit corner ticks (live re-themed).
    frame.topStripe = Fill(frame, "OVERLAY", C.accent)
    frame.topStripe:SetPoint("TOPLEFT", frame, "TOPLEFT", 2, -2)
    frame.topStripe:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -2, -2)
    frame.topStripe:SetHeight(2)
    frame.cornerTicks = CornerTicks(frame, C.accentDim, 9, 1, 2)
    OnTheme(function()
        frame.topStripe:SetColorTexture(unpack(C.accent))
        frame.cornerTicks:SetColor(C.accentDim)
    end)

    -- Header console bar.
    local header = CreateFrame("Frame", nil, frame)
    header:SetPoint("TOPLEFT", frame, "TOPLEFT", 2, -4)
    header:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -2, -4)
    header:SetHeight(hdrH)
    header.bg = Fill(header, "BACKGROUND", C.chrome)
    header.bg:SetAllPoints()
    header.divider = Fill(header, "BORDER", C.hairline)
    header.divider:SetPoint("BOTTOMLEFT", header, "BOTTOMLEFT", 0, 0)
    header.divider:SetPoint("BOTTOMRIGHT", header, "BOTTOMRIGHT", 0, 0)
    header.divider:SetHeight(1)
    frame.header = header

    frame.title = Font(header, 14.5, C.text)
    frame.title:SetPoint("TOPLEFT", header, "TOPLEFT", 14, -8)
    frame.title:SetWordWrap(false)
    frame.title:SetText(title)

    local close = Button(header, "X", 24, 24, function() frame:Hide() end, "close")
    close:SetPoint("TOPRIGHT", header, "TOPRIGHT", -10, -9)
    frame.close = close

    -- Drag surface spans header left of close button.
    local drag = CreateFrame("Frame", nil, header)
    drag:SetPoint("TOPLEFT", header, "TOPLEFT", 0, 0)
    drag:SetPoint("BOTTOMRIGHT", header, "BOTTOMRIGHT", -42, 0)
    drag:EnableMouse(true)
    drag:RegisterForDrag("LeftButton")
    drag:SetScript("OnDragStart", function() frame:StartMoving() end)
    drag:SetScript("OnDragStop", function()
        frame:StopMovingOrSizing()
        if frame == N.window then
            local ok, x, y = pcall(frame.GetCenter, frame)
            local parentOK, cx, cy = pcall(UIParent.GetCenter, UIParent)
            if ok and parentOK and N.Number(x) and N.Number(y) and N.Number(cx) and N.Number(cy) then
                N.db.x, N.db.y = x - cx, y - cy
                N.db.hubPos = nil
            end
        end
    end)
    frame.drag = drag

    -- Footer console bar.
    local footer = CreateFrame("Frame", nil, frame)
    footer:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 2, 2)
    footer:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -2, 2)
    footer:SetHeight(ftrH)
    footer.bg = Fill(footer, "BACKGROUND", C.chrome)
    footer.bg:SetAllPoints()
    footer.divider = Fill(footer, "BORDER", C.hairline)
    footer.divider:SetPoint("TOPLEFT", footer, "TOPLEFT", 0, 0)
    footer.divider:SetPoint("TOPRIGHT", footer, "TOPRIGHT", 0, 0)
    footer.divider:SetHeight(1)
    frame.footer = footer

    if type(UISpecialFrames) == "table" then UISpecialFrames[#UISpecialFrames + 1] = name end
    return frame
end

local function Scroll(parent, top, bottom, width)
    local scroll = CreateFrame("ScrollFrame", nil, parent)
    scroll:SetPoint("TOPLEFT", parent, "TOPLEFT", PAD_X, -top)
    scroll:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -PAD_X, bottom)
    if scroll.SetClipsChildren then scroll:SetClipsChildren(true) end
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(width, 1)
    scroll:SetScrollChild(content)

    local bar = CreateFrame("Slider", nil, parent)
    bar:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -5, -(top + 2))
    bar:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -5, bottom + 2)
    bar:SetWidth(5)
    bar:SetOrientation("VERTICAL")
    bar:SetMinMaxValues(0, 0)
    bar:SetValueStep(1)
    if bar.SetObeyStepOnDrag then bar:SetObeyStepOnDrag(true) end
    bar:EnableMouse(true)
    bar:EnableMouseWheel(true)

    bar.track = Fill(bar, "BACKGROUND", C.track)
    bar.track:SetAllPoints()
    bar.border = Border(bar, C.hairline, 1, "BORDER", 0)
    local thumb = Fill(bar, "OVERLAY", C.thumbScroll)
    thumb:SetSize(5, 36)
    bar:SetThumbTexture(thumb)
    bar.thumb = thumb

    local syncing = false
    local curTop, curBottom = top, bottom
    local function ComputeRange(contentHeight)
        local viewH = N.Read(scroll.GetHeight, scroll)
        if not N.Number(viewH) or viewH <= 0 then
            local parentH = N.Read(parent.GetHeight, parent) or PREF_H
            viewH = math.max(1, parentH - curTop - curBottom)
        end
        local ch = contentHeight
        if not N.Number(ch) then ch = N.Read(content.GetHeight, content) or 1 end
        return math.max(0, ch - viewH), viewH, ch
    end

    function scroll:SetBounds(left, newTop, right, newBottom, barRight)
        curTop, curBottom = newTop, newBottom
        scroll:ClearAllPoints()
        scroll:SetPoint("TOPLEFT", parent, "TOPLEFT", left, -newTop)
        scroll:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -right, newBottom)
        bar:ClearAllPoints()
        bar:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -(barRight or 5), -(newTop + 2))
        bar:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -(barRight or 5), newBottom + 2)
    end

    local function SyncBar(contentHeight)
        local range, viewH, ch = ComputeRange(contentHeight)
        syncing = true
        bar:SetMinMaxValues(0, range)
        local current = N.Read(scroll.GetVerticalScroll, scroll) or 0
        local clamped = math.max(0, math.min(range, current))
        if clamped ~= current then scroll:SetVerticalScroll(clamped) end
        bar:SetValue(clamped)
        if range > 0.5 then
            local ratio = math.max(0.12, math.min(0.85, viewH / math.max(1, ch)))
            thumb:SetHeight(math.max(24, math.floor(viewH * ratio)))
            bar:Show()
        else
            bar:Hide()
        end
        syncing = false
    end
    scroll.UpdateBar = function(_, contentHeight) SyncBar(contentHeight) end
    scroll.scrollbar = bar

    bar:SetScript("OnValueChanged", function(_, value)
        if syncing or not N.Number(value) then return end
        scroll:SetVerticalScroll(value)
    end)
    bar:SetScript("OnEnter", function(self) self.hovered = true; thumb:SetColorTexture(unpack(C.thumbScrollH)) end)
    bar:SetScript("OnLeave", function(self) self.hovered = false; thumb:SetColorTexture(unpack(C.thumbScroll)) end)
    OnTheme(function() thumb:SetColorTexture(unpack(bar.hovered and C.thumbScrollH or C.thumbScroll)) end)

    local function Wheel(_, delta)
        if not N.Number(delta) then return end
        local range = ComputeRange()
        if range <= 0.5 then return end
        local current = N.Read(scroll.GetVerticalScroll, scroll) or 0
        local nextVal = math.max(0, math.min(range, current - delta * 54))
        scroll:SetVerticalScroll(nextVal)
        syncing = true
        bar:SetValue(nextVal)
        syncing = false
    end
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", Wheel)
    bar:SetScript("OnMouseWheel", Wheel)
    scroll:SetScript("OnScrollRangeChanged", function() SyncBar() end)

    return scroll, content, bar
end

Tooltip = function(owner, title, text)
    if not GameTooltip or N.Read(GameTooltip.IsForbidden, GameTooltip) ~= false then return end
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:SetText(title, C.tooltipRGB[1], C.tooltipRGB[2], C.tooltipRGB[3])
    local body = type(text) == "function" and text() or text
    if body then GameTooltip:AddLine(body, 0.88, 0.90, 0.93, true) end
    GameTooltip:Show()
end

HideTooltip = function(owner)
    if GameTooltip and N.Read(GameTooltip.GetOwner, GameTooltip) == owner then GameTooltip:Hide() end
end

local function CreateLauncher()
    local width, height = ViewportSize(PREF_W, PREF_H, 480, 340)
    local frame = Panel("ArchmageXLauncher", "ARCHMAGEX", width, height, 62, 38)
    N.window = frame
    frame:ClearAllPoints()
    frame:SetPoint("CENTER", UIParent, "CENTER", N.db.x, N.db.y)

    local logoSocket = CreateFrame("Frame", nil, frame.header)
    logoSocket:SetSize(46, 46)
    logoSocket:SetPoint("TOPLEFT", frame.header, "TOPLEFT", 12, -8)
    logoSocket.bg = Fill(logoSocket, "BACKGROUND", C.black)
    logoSocket.bg:SetAllPoints()
    logoSocket.border = Border(logoSocket, C.accentDim, 1, "BORDER", 0)
    local logo = logoSocket:CreateTexture(nil, "ARTWORK")
    logo:SetPoint("TOPLEFT", logoSocket, "TOPLEFT", 1, -1)
    logo:SetPoint("BOTTOMRIGHT", logoSocket, "BOTTOMRIGHT", -1, 1)
    logo:SetTexture("Interface\\AddOns\\ArchmageX\\Logo")
    logo:SetTexCoord(0.03, 0.97, 0.03, 0.97)
    OnTheme(function() logoSocket.border:SetColor(C.accentDim) end)
    frame.logoSocket = logoSocket
    frame.logo = logo

    frame.title:ClearAllPoints()
    frame.title:SetPoint("TOPLEFT", frame.header, "TOPLEFT", 68, -12)

    frame.versionBadge = Badge(frame.header, "accentBright", "accentPill", "accentEdge", 9.5, 6, 17)
    frame.versionBadge:SetLabel("v" .. N.version)
    frame.versionBadge:SetPoint("LEFT", frame.title, "RIGHT", 8, 0)

    frame.countBadge = Badge(frame.header, "text", "card", "border", 9.5, 8, 20)
    frame.countBadge:SetPoint("RIGHT", frame.close, "LEFT", -8, 0)
    frame.countBadge:SetLabel("0 MODULES")

    frame.patchNotesButton = IconButton(frame.header, "notes", 24, function()
        N:ShowPatchNotes()
    end, nil, "Patch Notes", function()
        local count = N.PATCH_NOTES and #N.PATCH_NOTES or 0
        return "View ArchmageX release notes from v2.0.0 to v" .. N.version .. " (" .. count .. " releases)."
    end)
    frame.patchNotesButton:SetPoint("RIGHT", frame.countBadge, "LEFT", -8, 0)

    frame.settingsSyncButton = IconButton(frame.header, "sync", 24, function()
        N:Open("SettingsSync", "settings")
    end, nil, "Settings Sync", function()
        local m = N.modules.SettingsSync
        return (m and m.version and ("v" .. m.version .. " · ") or "") .. "Save one character's setup and sync preferences, game settings, or keybindings to your alts."
    end)
    frame.settingsSyncButton:SetPoint("RIGHT", frame.patchNotesButton, "LEFT", -6, 0)

    frame.errorCollectorButton = IconButton(frame.header, "errors", 24, function()
        N:Open("ErrorCollector", "open")
    end, nil, "Error Collector", function()
        local m = N.modules.ErrorCollector
        return (m and m.version and ("v" .. m.version .. " · ") or "") .. "Open captured Lua errors, blocked actions, and copyable diagnostic reports."
    end)
    frame.errorCollectorButton:SetPoint("RIGHT", frame.settingsSyncButton, "LEFT", -6, 0)

    local dragLevel = N.Read(frame.drag.GetFrameLevel, frame.drag) or 1
    if frame.patchNotesButton.SetFrameLevel then frame.patchNotesButton:SetFrameLevel(dragLevel + 3) end
    if frame.settingsSyncButton.SetFrameLevel then frame.settingsSyncButton:SetFrameLevel(dragLevel + 3) end
    if frame.errorCollectorButton.SetFrameLevel then frame.errorCollectorButton:SetFrameLevel(dragLevel + 3) end
    frame.drag:ClearAllPoints()
    frame.drag:SetPoint("TOPLEFT", frame.header, "TOPLEFT", 0, 0)
    frame.drag:SetPoint("BOTTOMRIGHT", frame.errorCollectorButton, "BOTTOMLEFT", -8, 0)

    frame.subtitle = Font(frame.header, 9.5, C.muted)
    frame.subtitle:SetPoint("TOPLEFT", frame.header, "TOPLEFT", 68, -36)
    frame.subtitle:SetPoint("TOPRIGHT", frame.header, "TOPRIGHT", -14, -36)
    frame.subtitle:SetHeight(14)
    frame.subtitle:SetWordWrap(false)

    -- Left Tesla Dash category rail (fixed below pinned Core bay).
    local sidebar = CreateFrame("Frame", nil, frame)
    sidebar.bg = Fill(sidebar, "BACKGROUND", C.chrome, 0)
    sidebar.bg:SetAllPoints()
    sidebar.border = Border(sidebar, C.hairline, 1, "BORDER", 0)
    sidebar.tick = Fill(sidebar, "ARTWORK", C.accent)
    sidebar.tick:SetSize(2, 11)
    sidebar.tick:SetPoint("TOPLEFT", sidebar, "TOPLEFT", 7, -10)
    sidebar.title = Font(sidebar, 9.5, C.muted)
    sidebar.title:SetPoint("TOPLEFT", sidebar, "TOPLEFT", 14, -10)
    sidebar.title:SetWordWrap(false)
    sidebar.title:SetText("CATEGORIES")
    sidebar.divider = Fill(sidebar, "BORDER", C.hairline)
    sidebar.divider:SetPoint("TOPLEFT", sidebar, "TOPLEFT", 6, -26)
    sidebar.divider:SetPoint("TOPRIGHT", sidebar, "TOPRIGHT", -6, -26)
    sidebar.divider:SetHeight(1)
    OnTheme(function() sidebar.tick:SetColorTexture(unpack(C.accent)) end)

    local sideScroll = CreateFrame("ScrollFrame", nil, sidebar)
    sideScroll:SetPoint("TOPLEFT", sidebar, "TOPLEFT", 4, -30)
    sideScroll:SetPoint("BOTTOMRIGHT", sidebar, "BOTTOMRIGHT", -4, 4)
    if sideScroll.SetClipsChildren then sideScroll:SetClipsChildren(true) end
    local sideContent = CreateFrame("Frame", nil, sideScroll)
    sideContent:SetSize(196, 1)
    sideScroll:SetScrollChild(sideContent)
    sideScroll:EnableMouseWheel(true)
    sideScroll:SetScript("OnMouseWheel", function(self, delta)
        if not N.Number(delta) then return end
        local viewH = N.Read(self.GetHeight, self)
        if not N.Number(viewH) or viewH <= 0 then
            local sh = N.Read(sidebar.GetHeight, sidebar) or 360
            viewH = math.max(1, sh - 34)
        end
        local ch = N.Read(sideContent.GetHeight, sideContent) or 1
        local range = math.max(0, ch - viewH)
        if range <= 0.5 then return end
        local cur = N.Read(self.GetVerticalScroll, self) or 0
        self:SetVerticalScroll(math.max(0, math.min(range, cur - delta * 36)))
    end)

    frame.sidebar = sidebar
    frame.sidebarScroll = sideScroll
    frame.sidebarContent = sideContent
    frame.navButtons = {}
    frame.navDivider = Fill(sideContent, "BORDER", C.hairline)
    frame.navDivider:SetHeight(1)
    frame.selectedCategory = "all"

    frame.scroll, frame.content, frame.scrollbar = Scroll(frame, 152, 46, width - PAD_X * 2)
    frame.rows = {}
    frame.bays = {}

    local check = ToggleSwitch(frame.footer, function(self)
        N:SetMinimapVisible(self:GetChecked() == true)
    end, 42, 18)
    check:SetPoint("LEFT", frame.footer, "LEFT", 14, 0)
    frame.minimap = check
    local label = Font(frame.footer, 10, C.text)
    label:SetPoint("LEFT", check, "RIGHT", 9, 0)
    label:SetText("Show Minimap Button")

    local sep = Fill(frame.footer, "BORDER", C.hairline)
    sep:SetSize(1, 16)
    sep:SetPoint("LEFT", label, "RIGHT", 16, 0)

    local specSw = ToggleSwitch(frame.footer, function(self)
        N:SetSpecTheme(self:GetChecked() == true)
    end, 42, 18)
    specSw:SetPoint("LEFT", sep, "RIGHT", 16, 0)
    specSw:SetScript("OnEnter", function(self)
        self.hovered = true
        self:SetChecked(self:GetChecked())
        Tooltip(self, "Spec Theme", "Switch the hub color palette from Roadster Red to match your active class specialization.")
    end)
    specSw:SetScript("OnLeave", function(self)
        self.hovered = false
        self:SetChecked(self:GetChecked())
        HideTooltip(self)
    end)
    frame.specTheme = specSw
    local specLabel = Font(frame.footer, 10, C.text)
    specLabel:SetPoint("LEFT", specSw, "RIGHT", 9, 0)
    specLabel:SetText("Spec Theme")

    local sep2 = Fill(frame.footer, "BORDER", C.hairline)
    sep2:SetSize(1, 16)
    sep2:SetPoint("LEFT", specLabel, "RIGHT", 16, 0)
    frame.expSep = sep2

    local expSw = ToggleSwitch(frame.footer, function(self)
        N:SetShowExperimental(self:GetChecked() == true)
    end, 42, 18)
    expSw:SetPoint("LEFT", sep2, "RIGHT", 16, 0)
    expSw:SetScript("OnEnter", function(self)
        self.hovered = true
        self:SetChecked(self:GetChecked())
        Tooltip(self, "Show Experimental Modules", "Display work-in-progress experimental modules in the hub. Off by default.")
    end)
    expSw:SetScript("OnLeave", function(self)
        self.hovered = false
        self:SetChecked(self:GetChecked())
        HideTooltip(self)
    end)
    frame.showExperimental = expSw
    local expLabel = Font(frame.footer, 10, C.text)
    expLabel:SetPoint("LEFT", expSw, "RIGHT", 9, 0)
    expLabel:SetText("Show Experimental Modules")

    local help = Badge(frame.footer, "accentBright", "well", "hairline", 9.5, 8, 19)
    help:SetPoint("RIGHT", frame.footer, "RIGHT", -24, 0)
    help:SetLabel("/amx")
    frame.helpBadge = help

    local specBadge = Badge(frame.footer, "accentBright", "accentPill", "accentEdge", 9, 7, 19)
    specBadge:SetPoint("RIGHT", help, "LEFT", -8, 0)
    specBadge:Hide()
    frame.specBadge = specBadge

    -- Greed-is-Good-style dual-mode bottom-right resize grip (uniform 16:9 & Shift+Drag stretch).
    local grip = CreateFrame("Frame", nil, frame.footer)
    grip:SetSize(16, 16)
    grip:SetPoint("BOTTOMRIGHT", frame.footer, "BOTTOMRIGHT", -2, 2)
    if grip.SetFrameLevel and frame.footer.GetFrameLevel then
        grip:SetFrameLevel((N.Read(frame.footer.GetFrameLevel, frame.footer) or 1) + 10)
    end
    grip:EnableMouse(true)
    grip:RegisterForDrag("LeftButton")
    local gripBars = {}
    for i = 1, 3 do
        local bar = Fill(grip, "OVERLAY", C.muted, 3)
        bar:SetSize(i * 3, 1)
        bar:SetPoint("BOTTOMRIGHT", grip, "BOTTOMRIGHT", -2, 2 + (3 - i) * 3)
        gripBars[i] = bar
    end
    local function PaintGrip()
        local col = grip.hovered and C.accentBright or C.muted
        for i = 1, 3 do gripBars[i]:SetColorTexture(unpack(col)) end
    end
    OnTheme(PaintGrip)

    local resizeBadge = CreateFrame("Frame", nil, frame)
    resizeBadge:SetSize(164, 20)
    resizeBadge:SetPoint("CENTER", frame, "CENTER", 0, 0)
    if resizeBadge.SetFrameLevel and frame.GetFrameLevel then
        resizeBadge:SetFrameLevel((N.Read(frame.GetFrameLevel, frame) or 1) + 14)
    end
    resizeBadge.bg = Fill(resizeBadge, "BACKGROUND", { 0.04, 0.05, 0.07, 0.94 })
    resizeBadge.bg:SetAllPoints()
    resizeBadge.border = Border(resizeBadge, C.accent, 1, "BORDER", 0)
    resizeBadge.text = Font(resizeBadge, 9.5, C.text, "CENTER")
    resizeBadge.text:SetAllPoints()
    resizeBadge:Hide()
    OnTheme(function() resizeBadge.border:SetColor(C.accent) end)
    frame.resizeBadge = resizeBadge

    function N:ApplyHubGeometry()
        local f = self.window
        if not f or not self.db then return end
        local wPct = SnapPct(self.db.hubWidthPct or 100, 5, 70, 200)
        local hPct = SnapPct(self.db.hubHeightPct or 100, 5, 70, 200)
        self.db.hubWidthPct, self.db.hubHeightPct = wPct, hPct
        local rawW = math.floor(PREF_W * (wPct / 100) + 0.5)
        local rawH = math.floor(PREF_H * (hPct / 100) + 0.5)
        local w, h = ViewportSize(rawW, rawH, 560, 380)
        f:SetSize(w, h)
        local pos = self.db.hubPos
        if type(pos) == "table" and N.Number(pos.x) and N.Number(pos.y) then
            f:ClearAllPoints()
            f:SetPoint(pos.point or "TOPLEFT", UIParent, pos.relativePoint or "TOPLEFT", pos.x, pos.y)
        else
            f:ClearAllPoints()
            f:SetPoint("CENTER", UIParent, "CENTER", self.db.x or 0, self.db.y or 0)
        end
        if f:IsShown() then self:RefreshList() end
    end

    local function UpdateResize()
        local drag = frame._resize
        if not drag or not N.db then return end
        local cx, cy = CursorUI()
        if not cx then return end
        local newW, newH, labelText
        if drag.mode == "stretch" then
            local dx = cx - drag.cx
            local dy = drag.cy - cy
            newW = SnapPct(((drag.w + dx) / PREF_W) * 100, 5, 70, 200)
            newH = SnapPct(((drag.h + dy) / PREF_H) * 100, 5, 70, 200)
            labelText = string.format("%d%% x %d%%  [5%%]", newW, newH)
        else
            local w, h = drag.w, drag.h
            local change = ((cx - drag.cx) * w + (drag.cy - cy) * h) / (w * w + h * h)
            if drag.wPct == drag.hPct then
                local p = SnapPct(drag.wPct * (1 + change), 5, 70, 200)
                newW, newH = p, p
                labelText = string.format("%d%%  [16:9 | 5%%]", p)
            else
                newW = SnapPct(drag.wPct * (1 + change), 5, 70, 200)
                newH = SnapPct(drag.hPct * (1 + change), 5, 70, 200)
                labelText = string.format("%d%% x %d%%  [Uniform]", newW, newH)
            end
        end
        if newW ~= N.db.hubWidthPct or newH ~= N.db.hubHeightPct then
            N.db.hubWidthPct = newW
            N.db.hubHeightPct = newH
            N.db.hubPos = drag.pos
            N:ApplyHubGeometry()
        end
        resizeBadge.text:SetText(labelText)
        resizeBadge:Show()
    end

    grip:SetScript("OnEnter", function(self)
        self.hovered = true
        PaintGrip()
        Tooltip(self, "Resize Hub", "Drag: Uniform 16:9 resize (5% ticks)\nShift + Drag: Non-uniform Width & Height (5% ticks)\nUse /amx resetsize to restore default.")
    end)
    grip:SetScript("OnLeave", function(self)
        self.hovered = false
        PaintGrip()
        HideTooltip(self)
    end)
    grip:SetScript("OnDragStart", function()
        local cx, cy = CursorUI()
        local left = N.Read(frame.GetLeft, frame)
        local top = N.Read(frame.GetTop, frame)
        local rootH = N.Read(UIParent.GetHeight, UIParent) or 1080
        local rootL = N.Read(UIParent.GetLeft, UIParent) or 0
        local rootT = N.Read(UIParent.GetTop, UIParent) or rootH
        if not cx or not N.Number(left) or not N.Number(top) then return end
        local shiftHeld = N.Read(IsShiftKeyDown) == true
        frame._resize = {
            mode = shiftHeld and "stretch" or "uniform",
            cx = cx, cy = cy,
            w = N.Read(frame.GetWidth, frame) or PREF_W,
            h = N.Read(frame.GetHeight, frame) or PREF_H,
            wPct = N.db and N.db.hubWidthPct or 100,
            hPct = N.db and N.db.hubHeightPct or 100,
            pos = { point = "TOPLEFT", relativePoint = "TOPLEFT", x = left - rootL, y = top - rootT },
        }
        grip:SetScript("OnUpdate", UpdateResize)
    end)
    grip:SetScript("OnDragStop", function()
        UpdateResize()
        frame._resize = nil
        grip:SetScript("OnUpdate", nil)
        resizeBadge:Hide()
    end)
    frame.resizeGrip = grip
    frame.UpdateResize = UpdateResize

    frame:SetScript("OnShow", function()
        N:ApplyHubGeometry()
        N:RefreshTheme()
        N:RefreshList()
    end)
    return frame
end

local function CreateBay(frame, catKey, parentFrame)
    local meta = N.CATEGORY_META[catKey] or { title = tostring(catKey):upper() }
    local isCore = meta.isCore == true
    local bay = CreateFrame("Frame", nil, parentFrame or frame.content)
    bay.category = catKey
    bay.isCore = isCore
    bay.bg = Fill(bay, "BACKGROUND", C.chrome, 0)
    bay.bg:SetAllPoints()
    bay.border = Border(bay, isCore and C.accentDim or C.hairline, 1, "BORDER", 0)

    if isCore then
        bay.topStripe = Fill(bay, "OVERLAY", C.accent)
        bay.topStripe:SetPoint("TOPLEFT", bay, "TOPLEFT", 1, -1)
        bay.topStripe:SetPoint("TOPRIGHT", bay, "TOPRIGHT", -1, -1)
        bay.topStripe:SetHeight(2)
    end

    bay.tick = Fill(bay, "ARTWORK", C.accent)
    bay.tick:SetSize(2, 11)
    bay.tick:SetPoint("TOPLEFT", bay, "TOPLEFT", 7, -10)

    bay.title = Font(bay, 9.5, isCore and C.accentBright or C.text)
    bay.title:SetPoint("TOPLEFT", bay, "TOPLEFT", 14, -10)
    bay.title:SetWordWrap(false)
    bay.title:SetText(meta.title)

    bay.count = Font(bay, 8.5, isCore and C.accentBright or C.muted, "RIGHT")
    bay.count:SetPoint("TOPRIGHT", bay, "TOPRIGHT", -8, -10)
    bay.count:SetWordWrap(false)

    bay.divider = Fill(bay, "BORDER", C.hairline)
    bay.divider:SetPoint("TOPLEFT", bay, "TOPLEFT", 6, -26)
    bay.divider:SetPoint("TOPRIGHT", bay, "TOPRIGHT", -6, -26)
    bay.divider:SetHeight(1)

    OnTheme(function()
        bay.tick:SetColorTexture(unpack(C.accent))
        if isCore then
            bay.border:SetColor(C.accentDim)
            if bay.topStripe then bay.topStripe:SetColorTexture(unpack(C.accent)) end
            bay.title:SetTextColor(C.accentBright[1], C.accentBright[2], C.accentBright[3])
            bay.count:SetTextColor(C.accentBright[1], C.accentBright[2], C.accentBright[3])
        end
    end)
    return bay
end

local function CreateNavButton(frame)
    local btn = CreateFrame("Button", nil, frame.sidebarContent)
    btn:SetHeight(34)
    btn:EnableMouse(true)
    btn:RegisterForClicks("LeftButtonUp")

    btn.bg = Fill(btn, "BACKGROUND", C.chrome)
    btn.bg:SetAllPoints()
    btn.border = Border(btn, C.chrome, 1, "BORDER", 0)

    btn.bar = Fill(btn, "ARTWORK", C.accent)
    btn.bar:SetPoint("TOPLEFT", btn, "TOPLEFT", 1, -1)
    btn.bar:SetPoint("BOTTOMLEFT", btn, "BOTTOMLEFT", 1, 1)
    btn.bar:SetWidth(3)
    btn.bar:Hide()

    btn.label = Font(btn, 10, C.muted)
    btn.label:SetPoint("LEFT", btn, "LEFT", 10, 0)
    btn.label:SetPoint("RIGHT", btn, "RIGHT", -32, 0)
    btn.label:SetWordWrap(false)

    btn.count = Font(btn, 9, C.dim, "RIGHT")
    btn.count:SetPoint("RIGHT", btn, "RIGHT", -8, 0)
    btn.count:SetWordWrap(false)

    local function Paint()
        local active = btn.active == true
        local hov = btn.hovered == true
        btn.bg:SetColorTexture(unpack(active and C.accentPill or (hov and C.cardHover or C.chrome)))
        btn.border:SetColor(active and C.accentDim or (hov and C.borderHover or C.chrome))
        btn.bar:SetColorTexture(unpack(C.accent))
        btn.bar:SetShown(active)
        local lc = (active or hov) and C.text or C.muted
        btn.label:SetTextColor(lc[1], lc[2], lc[3])
        local cc = active and C.accentBright or (hov and C.text or C.dim)
        btn.count:SetTextColor(cc[1], cc[2], cc[3])
    end
    btn.Paint = Paint

    btn:SetScript("OnEnter", function(self) self.hovered = true; Paint() end)
    btn:SetScript("OnLeave", function(self) self.hovered = false; Paint() end)
    btn:SetScript("OnClick", function(self)
        if not self.catKey then return end
        frame.selectedCategory = self.catKey
        if frame.scroll and frame.scroll.SetVerticalScroll then frame.scroll:SetVerticalScroll(0) end
        N:RefreshList()
    end)
    OnTheme(Paint)
    return btn
end

local function CreateRow(frame)
    local row = CreateFrame("Frame", nil, frame.content)
    row:SetSize(239, 49)
    row:EnableMouse(true)

    row.bg = Fill(row, "BACKGROUND", C.card)
    row.bg:SetAllPoints()
    row.border = Border(row, C.hairline, 1, "BORDER", 0)

    -- Left vertical telemetry status bar.
    row.statusBar = Fill(row, "ARTWORK", C.on)
    row.statusBar:SetPoint("TOPLEFT", row, "TOPLEFT", 1, -1)
    row.statusBar:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 1, 1)
    row.statusBar:SetWidth(3)

    -- Framed module icon socket (38x38 for bold, legible suite icons).
    local socket = CreateFrame("Frame", nil, row)
    socket:SetSize(38, 38)
    socket:SetPoint("LEFT", row, "LEFT", 7, 0)
    socket.bg = Fill(socket, "BACKGROUND", C.black)
    socket.bg:SetAllPoints()
    socket.border = Border(socket, C.border, 1, "BORDER", 0)
    row.iconSocket = socket

    row.icon = socket:CreateTexture(nil, "ARTWORK")
    row.icon:SetPoint("TOPLEFT", socket, "TOPLEFT", 1, -1)
    row.icon:SetPoint("BOTTOMRIGHT", socket, "BOTTOMRIGHT", -1, 1)
    row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    row._hover = { card = false, toggle = false, settings = false, open = false, badge = false }
    local function PaintCardHover()
        local h = row._hover
        local active = h.card or h.toggle or h.settings or h.open or h.badge
        row.hovered = active
        row.bg:SetColorTexture(unpack(active and C.cardHover or C.card))
        row.border:SetColor(active and C.borderHover or C.hairline)
    end
    OnTheme(PaintCardHover)

    -- Top-right Tesla toggle switch (40x16, shown for optional modules only).
    row.toggle = ToggleSwitch(row, function(self)
        N:Run(row.module.setEnabled, self:GetChecked() == true)
        N:RefreshList()
    end, 40, 16)
    row.toggle:SetPoint("TOPRIGHT", row, "TOPRIGHT", -7, -5)
    row.toggle:SetScript("OnEnter", function(self)
        self.hovered = true
        self:SetChecked(self:GetChecked())
        row._hover.toggle = true
        PaintCardHover()
        Tooltip(self, row.module.toggleLabel or "Enabled", "Toggle this addon feature. The addon remains loaded.")
    end)
    row.toggle:SetScript("OnLeave", function(self)
        self.hovered = false
        self:SetChecked(self:GetChecked())
        row._hover.toggle = false
        PaintCardHover()
        HideTooltip(self)
    end)

    -- Top-right locked CORE pill badge (shown for Core modules instead of a toggle).
    row.coreBadge = Badge(row, "accentBright", "accentPill", "accentEdge", 8.5, 5, 15)
    row.coreBadge:SetPoint("TOPRIGHT", row, "TOPRIGHT", -6, -5)
    row.coreBadge:EnableMouse(true)
    row.coreBadge:SetLabel("CORE")
    row.coreBadge:SetScript("OnEnter", function(self)
        row._hover.badge = true
        PaintCardHover()
        Tooltip(self, "Core Module", "ArchmageX Core module — always active.")
    end)
    row.coreBadge:SetScript("OnLeave", function(self)
        row._hover.badge = false
        PaintCardHover()
        HideTooltip(self)
    end)
    row.coreBadge:Hide()

    -- Bottom-right amber EXPERIMENTAL pill badge (shown for experimental optional modules).
    row.expBadge = Badge(row, "expText", "expPill", "expEdge", 7.5, 4, 14)
    row.expBadge:EnableMouse(true)
    row.expBadge:SetLabel("EXPERIMENTAL")
    row.expBadge:SetScript("OnEnter", function(self)
        row._hover.badge = true
        PaintCardHover()
        Tooltip(self, "Experimental Module", "Work-in-progress module — disabled by default for new installs. Enable anytime with the switch.")
    end)
    row.expBadge:SetScript("OnLeave", function(self)
        row._hover.badge = false
        PaintCardHover()
        HideTooltip(self)
    end)
    row.expBadge:Hide()

    -- Bottom-right compact 14x14 procedural square icon buttons aligned beneath the switch/badge.
    row.settings = IconButton(row, "settings", 14, function() N:Open(row.module.id, "settings") end, nil,
        function() return (row.module and row.module.title or "Addon") .. " Settings" end,
        "Open controls and options.",
        function(over) row._hover.settings = over; PaintCardHover() end)
    row.settings:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -7, 6)

    row.open = IconButton(row, "open", 14, function() N:Open(row.module.id, "open") end, "primary",
        function() return "Open " .. (row.module and row.module.title or "Addon") end,
        "Show this addon's main window.",
        function(over) row._hover.open = over; PaintCardHover() end)
    row.open:SetPoint("RIGHT", row.settings, "LEFT", -4, 0)

    -- Top tier: addon title; bottom tier: version + concise live status.
    row.name = Font(row, 10.5, C.text)
    row.name:SetPoint("TOPLEFT", row, "TOPLEFT", 52, -7)
    row.name:SetSize(140, 16)
    row.name:SetWordWrap(false)

    row.detail = Font(row, 9, C.muted)
    row.detail:SetPoint("TOPLEFT", row, "TOPLEFT", 52, -30)
    row.detail:SetSize(148, 14)
    row.detail:SetWordWrap(false)

    row:SetScript("OnEnter", function(self)
        self._hover.card = true
        PaintCardHover()
        local desc = self.module.description or ""
        if self.module.experimental == true then
            desc = (desc ~= "" and (desc .. "\n\n") or "") .. "Experimental module — disabled by default for new installs."
        end
        Tooltip(self, self.module.title .. "  v" .. (self.module.version or "?"), desc)
    end)
    row:SetScript("OnLeave", function(self)
        self._hover.card = false
        PaintCardHover()
        HideTooltip(self)
    end)
    row:SetScript("OnHide", function(self)
        self._hover.card, self._hover.toggle, self._hover.settings, self._hover.open, self._hover.badge = false, false, false, false, false
        PaintCardHover()
    end)
    row:SetScript("OnMouseUp", function(_, button)
        if button == "LeftButton" then
            local action = (row.module and row.module.cardAction == "open" and type(row.module.open) == "function") and "open" or "settings"
            N:Open(row.module.id, action)
        end
    end)
    return row
end

function N:RefreshList()
    local frame = self.window
    if not frame or not self.db or not frame:IsShown() then return end
    local frameW = N.Read(frame.GetWidth, frame) or PREF_W
    local frameH = N.Read(frame.GetHeight, frame) or PREF_H
    local contentW = math.max(300, frameW - PAD_X * 2)
    local count = #self.ordered

    local showExp = self.db and self.db.showExperimental == true
    local visibleCount = 0
    local buckets = {}
    for _, key in ipairs(N.CATEGORY_ORDER) do buckets[key] = {} end
    for _, id in ipairs(self.ordered) do
        local m = self.modules[id]
        if m and (showExp or m.core == true or m.experimental ~= true) then
            visibleCount = visibleCount + 1
            if m.header ~= true then
                local cat = (m.category and buckets[m.category]) and m.category or "tools"
                buckets[cat][#buckets[cat] + 1] = id
            end
        end
    end

    local optCats, optTotal = {}, 0
    for _, key in ipairs(N.CATEGORY_ORDER) do
        if key ~= "core" and #buckets[key] > 0 then
            optCats[#optCats + 1] = key
            optTotal = optTotal + #buckets[key]
        end
    end

    -- Reset category filter to "all" if the selected category is no longer populated.
    local sel = frame.selectedCategory or "all"
    if sel ~= "all" and (not buckets[sel] or #buckets[sel] == 0) then
        sel = "all"
        frame.selectedCategory = "all"
    end

    local coreCount = #buckets.core
    local coreCols
    if contentW < 540 then
        coreCols = 1
    elseif contentW < 920 then
        coreCols = math.max(1, math.min(coreCount, 2))
    elseif coreCount <= 4 then
        coreCols = math.max(1, coreCount)
    elseif coreCount == 5 then
        coreCols = 5
    elseif coreCount == 6 then
        coreCols = 3
    else
        coreCols = 4
    end
    local bayPadX, bayPadTop, bayPadBot = 6, 6, 6
    local bayHdrH, hdrGap = 20, 5
    local coreGapX, cardGapX, cardGapY, coreCardH, cardH = 6, 8, 5, 52, 52
    local bayGapY, splitGap = 8, 10
    local topY = 74

    frame.coreCols = coreCols
    frame.visibleBays = {}

    local rowCursor = 0
    local function PopulateCard(id, bay, catKey, x, y, cardW, rowH, colIdx, rowIdx)
        rowCursor = rowCursor + 1
        local module = self.modules[id]
        local row = frame.rows[rowCursor] or CreateRow(frame)
        frame.rows[rowCursor] = row
        row.module = module
        row.category = catKey
        row.bay = bay
        row.gridCol, row.gridRow = colIdx, rowIdx

        if row:GetParent() ~= bay then row:SetParent(bay) end
        row:SetSize(cardW, rowH)
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", bay, "TOPLEFT", x, y)

        row.name:SetText(module.title)
        local iconTex = module.icon or "Interface\\Icons\\INV_Misc_Gear_01"
        row.icon:SetTexture(iconTex)
        if type(iconTex) == "string" and iconTex:sub(1, 17) == "Interface\\AddOns\\" then
            row.icon:SetTexCoord(0.03, 0.97, 0.03, 0.97)
        else
            row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        end

        local isCore = module.core == true
        local hasOpen = type(module.open) == "function"
        local hasToggle = (not isCore) and type(module.isEnabled) == "function" and type(module.setEnabled) == "function"
        local detail = "v" .. (module.version or "?")
        local statusColor = C.on

        if isCore then
            row.toggle:Hide()
            row.coreBadge:SetLabel("CORE")
            row.coreBadge:Show()
            detail = detail .. " · Core"
        else
            row.coreBadge:Hide()
            if type(module.isEnabled) == "function" then
                local enabled = N.Read(module.isEnabled)
                if type(enabled) == "boolean" then
                    local stateTag = enabled and C.onHex or "|cff6b7382OFF|r"
                    detail = detail .. " · " .. stateTag
                    statusColor = enabled and C.on or C.off
                end
                row.toggle:SetChecked(enabled == true)
            end
            row.toggle:SetShown(hasToggle)
        end

        row.open:SetShown(hasOpen)
        local isExperimental = (not isCore) and module.experimental == true
        local expW = 0
        if isExperimental then
            row.expBadge:SetLabel(cardW >= 242 and "EXPERIMENTAL" or "EXP")
            row.expBadge:ClearAllPoints()
            row.expBadge:SetPoint("RIGHT", hasOpen and row.open or row.settings, "LEFT", -5, 0)
            row.expBadge:Show()
            expW = (N.Read(row.expBadge.GetWidth, row.expBadge) or 68) + 5
        else
            row.expBadge:Hide()
        end
        local badgeW = isCore and (N.Read(row.coreBadge.GetWidth, row.coreBadge) or 36) or 0
        local nameRight = isCore and (6 + badgeW + 4) or (hasToggle and (7 + 40 + 6) or 8)
        local detailRight = 7 + 14 + (hasOpen and (4 + 14) or 0) + expW + 6
        row.name:SetWidth(math.max(92, cardW - 52 - nameRight))
        row.detail:SetWidth(math.max(58, cardW - 52 - detailRight))
        row.detail:SetText(detail)
        row.statusBar:SetColorTexture(unpack(statusColor))
        row:Show()
    end

    local shownBays = {}
    local coreBayH = 0

    -- 1. Pinned full-width CORE bay directly on frame (stays fixed while bottom scrolls).
    local coreList = buckets.core
    if #coreList > 0 then
        table.sort(coreList, function(a, b)
            local oa = (N.CORE_ORDER and N.CORE_ORDER[a]) or 999
            local ob = (N.CORE_ORDER and N.CORE_ORDER[b]) or 999
            if oa ~= ob then return oa < ob end
            local ma, mb = self.modules[a], self.modules[b]
            local ta, tb = (ma and ma.title or a):lower(), (mb and mb.title or b):lower()
            return ta == tb and a < b or ta < tb
        end)
        local bay = frame.bays.core or CreateBay(frame, "core", frame)
        frame.bays.core = bay
        if bay:GetParent() ~= frame then bay:SetParent(frame) end
        shownBays.core = true
        frame.visibleBays[#frame.visibleBays + 1] = bay

        local coreRows = math.ceil(#coreList / coreCols)
        local coreCardW = math.floor((contentW - bayPadX * 2 - coreGapX * (coreCols - 1)) / coreCols)
        coreBayH = bayPadTop + bayHdrH + hdrGap + coreRows * coreCardH + math.max(0, coreRows - 1) * cardGapY + bayPadBot
        bay:SetSize(contentW, coreBayH)
        bay:ClearAllPoints()
        bay:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD_X, -topY)
        bay.count:SetText(#coreList .. " CORE")
        bay:Show()

        for i, id in ipairs(coreList) do
            local col = (i - 1) % coreCols
            local rIdx = math.floor((i - 1) / coreCols)
            local x = bayPadX + col * (coreCardW + coreGapX)
            local y = -(bayPadTop + bayHdrH + hdrGap + rIdx * (coreCardH + cardGapY))
            PopulateCard(id, bay, "core", x, y, coreCardW, coreCardH, col, rIdx)
        end
    end

    -- 2. Bottom Tesla Dash split view: fixed left category rail + scrollable right deck.
    local bottomTop = topY + (coreBayH > 0 and (coreBayH + bayGapY) or 0)
    local footerBottom = 46
    local sidebarW = contentW >= 780 and 204 or 158
    local scrollPadRight = 8
    local rightLeft = PAD_X + sidebarW + splitGap
    local rightPaneW = math.max(200, contentW - sidebarW - splitGap)
    local rightContentW = math.max(192, rightPaneW - scrollPadRight)
    local rightCols = rightContentW >= 1120 and 4 or (rightContentW >= 720 and 3 or (rightContentW >= 430 and 2 or 1))

    frame.sidebarW = sidebarW
    frame.bayCols, frame.gridCols = rightCols, rightCols

    -- Position left Tesla Dash sidebar.
    local sidebar = frame.sidebar
    sidebar:ClearAllPoints()
    sidebar:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD_X, -bottomTop)
    sidebar:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", PAD_X, footerBottom)
    sidebar:SetWidth(sidebarW)
    sidebar:SetShown(#optCats > 0)

    local navInnerW = sidebarW - 8
    frame.sidebarContent:SetWidth(navInnerW)

    local navItems = {}
    if #optCats > 0 then
        navItems[1] = { key = "all", label = "All Modules", count = optTotal }
        for _, catKey in ipairs(optCats) do
            local meta = N.CATEGORY_META[catKey] or {}
            navItems[#navItems + 1] = {
                key = catKey,
                label = meta.label or meta.title or catKey,
                count = #buckets[catKey],
            }
        end
    end

    local navY = 2
    local sideViewH = math.max(1, frameH - bottomTop - footerBottom - 34)
    local navH = (#navItems > 0 and sideViewH >= (#navItems * 37 + 8)) and 34 or 28
    local navGap = navH >= 34 and 3 or 2
    for idx, item in ipairs(navItems) do
        local btn = frame.navButtons[idx] or CreateNavButton(frame)
        frame.navButtons[idx] = btn
        btn.catKey = item.key
        btn.active = (sel == item.key)
        btn:SetSize(navInnerW, navH)
        btn:ClearAllPoints()
        btn:SetPoint("TOPLEFT", frame.sidebarContent, "TOPLEFT", 0, -navY)
        btn.label:SetText(item.label)
        btn.count:SetText(tostring(item.count))
        btn.Paint()
        btn:Show()
        navY = navY + navH + navGap
        if idx == 1 and #navItems > 1 then
            frame.navDivider:ClearAllPoints()
            frame.navDivider:SetPoint("TOPLEFT", frame.sidebarContent, "TOPLEFT", 4, -(navY + 1))
            frame.navDivider:SetPoint("TOPRIGHT", frame.sidebarContent, "TOPRIGHT", -4, -(navY + 1))
            frame.navDivider:Show()
            navY = navY + 6
        end
    end
    if #navItems <= 1 then frame.navDivider:Hide() end
    for idx = #navItems + 1, #frame.navButtons do frame.navButtons[idx]:Hide() end
    frame.sidebarContent:SetHeight(math.max(1, navY))
    if frame.sidebarScroll and frame.sidebarScroll.SetVerticalScroll then
        local viewH = math.max(1, frameH - bottomTop - footerBottom - 34)
        local curS = N.Read(frame.sidebarScroll.GetVerticalScroll, frame.sidebarScroll) or 0
        local maxS = math.max(0, navY - viewH)
        if curS > maxS then frame.sidebarScroll:SetVerticalScroll(maxS) end
    end

    -- Position right scrollable category deck.
    frame.scroll:SetBounds(rightLeft, bottomTop, PAD_X + scrollPadRight, footerBottom, 5)
    frame.content:SetWidth(rightContentW)

    local shownCats = {}
    if sel == "all" then
        shownCats = optCats
    elseif buckets[sel] and #buckets[sel] > 0 then
        shownCats = { sel }
    end

    local cursorY = 0
    if #shownCats > 0 then
        local cardW = math.floor((rightContentW - bayPadX * 2 - cardGapX * (rightCols - 1)) / rightCols)
        frame.cardWidth = cardW
        for _, catKey in ipairs(shownCats) do
            local list = buckets[catKey]
            local bay = frame.bays[catKey] or CreateBay(frame, catKey, frame.content)
            frame.bays[catKey] = bay
            if bay:GetParent() ~= frame.content then bay:SetParent(frame.content) end
            shownBays[catKey] = true
            frame.visibleBays[#frame.visibleBays + 1] = bay

            local rowsNeeded = math.ceil(#list / rightCols)
            local bayH = bayPadTop + bayHdrH + hdrGap + rowsNeeded * cardH + math.max(0, rowsNeeded - 1) * cardGapY + bayPadBot
            bay:SetSize(rightContentW, bayH)
            bay:ClearAllPoints()
            bay:SetPoint("TOPLEFT", frame.content, "TOPLEFT", 0, -cursorY)
            bay.count:SetText(tostring(#list))
            bay:Show()

            for i, id in ipairs(list) do
                local col = (i - 1) % rightCols
                local rIdx = math.floor((i - 1) / rightCols)
                local x = bayPadX + col * (cardW + cardGapX)
                local y = -(bayPadTop + bayHdrH + hdrGap + rIdx * (cardH + cardGapY))
                PopulateCard(id, bay, catKey, x, y, cardW, cardH, col, rIdx)
            end
            cursorY = cursorY + bayH + bayGapY
        end
    end

    for key, bay in pairs(frame.bays) do
        if not shownBays[key] then bay:Hide() end
    end
    for index = rowCursor + 1, #frame.rows do frame.rows[index]:Hide() end

    local contentHeight = math.max(1, cursorY > 0 and (cursorY - bayGapY) or 1)
    frame.content:SetHeight(contentHeight)
    frame.scroll:UpdateBar(contentHeight)
    frame.countBadge:SetLabel(visibleCount .. (visibleCount == 1 and " MODULE" or " MODULES"))
    frame.subtitle:SetText("Core modules are always active  ·  Select a category on the left or scroll all  ·  Click any card for settings")
    frame.minimap:SetChecked(self.db.showMinimapButton)
    if frame.specTheme then frame.specTheme:SetChecked(self.db.specTheme == true) end
    if frame.showExperimental then frame.showExperimental:SetChecked(showExp) end
    if frame.specBadge then
        if self.db.specTheme == true and self.activeTheme then
            frame.specBadge:SetLabel(self.activeTheme.label:upper())
            frame.specBadge:Show()
        else
            frame.specBadge:Hide()
        end
    end
end

function N:Show()
    if not self.db then return end
    if self.settingsWindow then self.settingsWindow:Hide() end
    if self.patchNotesWindow then self.patchNotesWindow:Hide() end
    local frame = self.window or CreateLauncher()
    self:RefreshTheme()
    frame:Show()
    self:RefreshList()
end

function N:Toggle()
    if self.window and self.window:IsShown() then self.window:Hide() else self:Show() end
end

local function UpdateControl(control)
    local spec = control.spec
    if spec.kind == "check" then
        local on = N.Read(spec.get) == true
        control.widget:SetChecked(on)
        if control.statusBar then control.statusBar:SetColorTexture(unpack(on and C.on or C.hairline)) end
    elseif spec.kind == "number" then
        local value = N.Read(spec.get)
        control.widget:SetText(N.Number(value) and tostring(value) or "")
    elseif spec.kind == "slider" then
        local step = (N.Number(spec.step) and spec.step > 0) and spec.step or 1
        local val = SnapStep(N.Read(spec.get) or spec.default or spec.min, step, spec.min, spec.max)
        local active = (type(spec.isActive) ~= "function") or (N.Read(spec.isActive) == true)
        control.syncing = true
        control.lastValue, control.lastActive = val, active
        control.widget:SetValue(val)
        control.valueText:SetText(FormatStepValue(val, spec.unit or ""))
        if control.PaintSlider then control.PaintSlider(val, active) end
        control.syncing = false
    elseif spec.kind == "choice" then
        local value = N.Read(spec.get)
        local label, activeIndex = "Choose", 0
        for i, choice in ipairs(spec.choices) do
            if choice[1] == value then label, activeIndex = choice[2], i; break end
        end
        control.widget:SetText(label)
        if control.pips then
            for i, pip in ipairs(control.pips) do
                pip:SetColorTexture(unpack(i == activeIndex and C.accentBright or C.pipOff))
            end
        end
    end
end

function N:RefreshOptions()
    local frame = self.settingsWindow
    if not frame or not frame:IsShown() then return end
    for _, control in ipairs(frame.controls) do UpdateControl(control) end
    self:RefreshList()
end

local function Apply(control, value)
    if N:Run(control.spec.set, value) then N:RefreshOptions() end
end

local function ControlHeight(spec, width, cols)
    if spec.kind == "check" then return math.max(spec.height or 0, 38)
    elseif spec.kind == "number" then return math.max(spec.height or 0, 44)
    elseif spec.kind == "slider" then return math.max(spec.height or 0, 44)
    elseif spec.kind == "choice" then return math.max(spec.height or 0, 40)
    elseif spec.kind == "action" then return math.max(spec.height or 0, 34)
    else
        local textW = math.max(240, (width or 1028) - 28)
        local charsPerLine = math.max(48, math.floor(textW / 7.1))
        local estLines = math.max(1, math.ceil(#(spec.label or "") / charsPerLine))
        if cols and cols >= 2 then
            return math.max(34, estLines * 14 + 14)
        end
        return math.max(spec.height or 48, estLines * 14 + 14) + 12
    end
end

local function CreateControl(frame, spec, x, y, width, height)
    local h = height or ControlHeight(spec, width, 2)
    local w = width or 510
    local row = CreateFrame("Frame", nil, frame.content)
    row:SetSize(w, h)
    row:SetPoint("TOPLEFT", frame.content, "TOPLEFT", x, y)
    local control = { row = row, spec = spec, height = h, width = w }

    if spec.kind == "check" then
        row.bg = Fill(row, "BACKGROUND", C.card)
        row.bg:SetAllPoints()
        row.border = Border(row, C.hairline, 1, "BORDER", 0)
        control.statusBar = Fill(row, "ARTWORK", C.hairline)
        control.statusBar:SetPoint("TOPLEFT", row, "TOPLEFT", 1, -1)
        control.statusBar:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 1, 1)
        control.statusBar:SetWidth(2)

        local label = Font(row, 10.5, C.text)
        label:SetPoint("LEFT", row, "LEFT", 14, 0)
        label:SetSize(math.max(160, w - 82), h - 6)
        label:SetWordWrap(true)
        label:SetText(spec.label)
        control.label = label

        local widget = ToggleSwitch(row, function(self) Apply(control, self:GetChecked() == true) end, 44, 19)
        widget:SetPoint("RIGHT", row, "RIGHT", -12, 0)
        control.widget = widget

        row:EnableMouse(true)
        row:SetScript("OnEnter", function() row.bg:SetColorTexture(unpack(C.cardHover)); row.border:SetColor(C.borderHover) end)
        row:SetScript("OnLeave", function() row.bg:SetColorTexture(unpack(C.card)); row.border:SetColor(C.hairline) end)
        row:SetScript("OnMouseUp", function(_, button)
            if button == "LeftButton" then
                local nextVal = not widget:GetChecked()
                widget:SetChecked(nextVal)
                Apply(control, nextVal)
            end
        end)

    elseif spec.kind == "number" then
        row.bg = Fill(row, "BACKGROUND", C.card)
        row.bg:SetAllPoints()
        row.border = Border(row, C.hairline, 1, "BORDER", 0)

        local labelW = math.max(140, w - 190)
        local label = Font(row, 10.5, C.text)
        label:SetPoint("TOPLEFT", row, "TOPLEFT", 14, -7)
        label:SetSize(labelW, 15)
        label:SetWordWrap(false)
        label:SetText(spec.label)
        control.label = label

        local hint = Font(row, 9, C.dim)
        hint:SetPoint("TOPLEFT", row, "TOPLEFT", 14, -24)
        hint:SetSize(labelW, 13)
        hint:SetWordWrap(false)
        hint:SetText(spec.min .. " to " .. spec.max .. (spec.unit and " " .. spec.unit or ""))
        control.hint = hint

        local setBtn
        local box = CreateFrame("Frame", nil, row)
        box:SetSize(94, 24)
        box.bg = Fill(box, "BACKGROUND", C.well)
        box.bg:SetAllPoints()
        box.border = Border(box, C.border, 1, "BORDER", 0)
        control.inputBox = box

        local edit = CreateFrame("EditBox", nil, box)
        control.widget = edit
        edit:SetPoint("TOPLEFT", box, "TOPLEFT", 1, -1)
        edit:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -1, 1)
        edit:SetAutoFocus(false)
        if not edit:SetFont(FONT_PATH, 10.5, "") then edit:SetFont("Fonts\\FRIZQT__.TTF", 10.5, "") end
        edit:SetTextColor(C.text[1], C.text[2], C.text[3])
        if edit.SetTextInsets then edit:SetTextInsets(8, 8, 0, 0) end
        if edit.SetJustifyH then edit:SetJustifyH("LEFT") end

        local function Save()
            local value = tonumber(edit:GetText())
            if not N.Number(value) or value < spec.min or value > spec.max then
                N.Say(spec.label .. ": enter a number from " .. spec.min .. " to " .. spec.max .. ".")
                UpdateControl(control)
                return
            end
            edit:ClearFocus()
            Apply(control, value)
        end
        edit:SetScript("OnEnterPressed", Save)
        edit:SetScript("OnEscapePressed", function() edit:ClearFocus(); UpdateControl(control) end)
        edit:SetScript("OnEditFocusGained", function() box.focused = true; box.border:SetColor(C.accentBright) end)
        edit:SetScript("OnEditFocusLost", function() box.focused = false; box.border:SetColor(C.border) end)
        OnTheme(function() if box.focused then box.border:SetColor(C.accentBright) end end)

        setBtn = Button(row, "Set", 52, 24, Save, "primary", 10)
        setBtn:SetPoint("RIGHT", row, "RIGHT", -12, 0)
        box:SetPoint("RIGHT", setBtn, "LEFT", -6, 0)
        control.setButton = setBtn

    elseif spec.kind == "slider" then
        row.bg = Fill(row, "BACKGROUND", C.card)
        row.bg:SetAllPoints()
        row.border = Border(row, C.hairline, 1, "BORDER", 0)
        row:EnableMouse(true)
        row:SetScript("OnEnter", function() row.bg:SetColorTexture(unpack(C.cardHover)); row.border:SetColor(C.borderHover) end)
        row:SetScript("OnLeave", function() row.bg:SetColorTexture(unpack(C.card)); row.border:SetColor(C.hairline) end)

        local step = (N.Number(spec.step) and spec.step > 0) and spec.step or 1
        local unit = spec.unit or ""
        local trackW = math.max(80, math.min(126, math.floor(w * 0.23)))

        local valueBox = CreateFrame("Frame", nil, row)
        valueBox:SetSize(54, 22)
        valueBox:SetPoint("RIGHT", row, "RIGHT", -12, 0)
        valueBox.bg = Fill(valueBox, "BACKGROUND", C.well)
        valueBox.bg:SetAllPoints()
        valueBox.border = Border(valueBox, C.border, 1, "BORDER", 0)
        local valueText = Font(valueBox, 10, C.text, "CENTER")
        valueText:SetAllPoints()
        valueText:SetWordWrap(false)
        control.valueBox = valueBox
        control.valueText = valueText

        local function StepBy(delta)
            local cur = SnapStep(N.Read(spec.get) or spec.default or spec.min, step, spec.min, spec.max)
            local nextVal = SnapStep(cur + delta, step, spec.min, spec.max)
            if nextVal ~= cur then Apply(control, nextVal) end
        end

        local plusBtn = Button(row, "+", 22, 22, function() StepBy(step) end, nil, 11)
        plusBtn:SetPoint("RIGHT", valueBox, "LEFT", -6, 0)
        control.plusButton = plusBtn

        local slider = CreateFrame("Slider", nil, row)
        slider:SetSize(trackW, 18)
        slider:SetPoint("RIGHT", plusBtn, "LEFT", -5, 0)
        slider:SetOrientation("HORIZONTAL")
        slider:SetMinMaxValues(spec.min, spec.max)
        slider:SetValueStep(step)
        if slider.SetObeyStepOnDrag then slider:SetObeyStepOnDrag(true) end
        slider:EnableMouse(true)
        control.widget = slider
        control.trackWidth = trackW

        local track = CreateFrame("Frame", nil, slider)
        track:SetHeight(6)
        track:SetPoint("LEFT", slider, "LEFT", 0, 0)
        track:SetPoint("RIGHT", slider, "RIGHT", 0, 0)
        track.bg = Fill(track, "BACKGROUND", C.well)
        track.bg:SetAllPoints()
        track.border = Border(track, C.border, 1, "BORDER", 0)

        local trackFill = Fill(track, "ARTWORK", C.accent)
        trackFill:SetPoint("TOPLEFT", track, "TOPLEFT", 1, -1)
        trackFill:SetPoint("BOTTOMLEFT", track, "BOTTOMLEFT", 1, 1)
        trackFill:SetWidth(1)
        control.trackFill = trackFill

        if N.Number(spec.default) and spec.default > spec.min and spec.default < spec.max then
            local defX = math.floor((spec.default - spec.min) / (spec.max - spec.min) * trackW)
            local defTick = Fill(slider, "BORDER", C.border)
            defTick:SetSize(1, 10)
            defTick:SetPoint("LEFT", slider, "LEFT", defX, 0)
            control.defaultTick = defTick
        end

        local thumb = Fill(slider, "OVERLAY", C.thumbOn)
        thumb:SetSize(8, 14)
        slider:SetThumbTexture(thumb)
        control.thumb = thumb

        local minusBtn = Button(row, "-", 22, 22, function() StepBy(-step) end, nil, 11)
        minusBtn:SetPoint("RIGHT", slider, "LEFT", -5, 0)
        control.minusButton = minusBtn

        local labelW = math.max(120, w - (54 + 6 + 22 + 5 + trackW + 5 + 22 + 26))
        local label = Font(row, 10.5, C.text)
        label:SetPoint("TOPLEFT", row, "TOPLEFT", 14, -7)
        label:SetSize(labelW, 15)
        label:SetWordWrap(false)
        label:SetText(spec.label)
        control.label = label

        local hint = Font(row, 9, C.dim)
        hint:SetPoint("TOPLEFT", row, "TOPLEFT", 14, -24)
        hint:SetSize(labelW, 13)
        hint:SetWordWrap(false)
        control.hint = hint

        local function PaintSlider(val, active)
            local ratio = (spec.max > spec.min) and math.max(0, math.min(1, (val - spec.min) / (spec.max - spec.min))) or 0
            local fillW = math.floor((trackW - 2) * ratio)
            if fillW > 0 then
                trackFill:SetWidth(fillW)
                trackFill:Show()
            else
                trackFill:Hide()
            end
            trackFill:SetColorTexture(unpack(active and C.accent or C.off))
            thumb:SetColorTexture(unpack(slider.hovered and C.accentBright or (active and C.thumbOn or C.thumbOff)))
            local vc = active and C.text or C.muted
            valueText:SetTextColor(vc[1], vc[2], vc[3])
            if active then
                hint:SetText(FormatStepValue(spec.min, unit) .. " to " .. FormatStepValue(spec.max, unit) .. " · " .. FormatStepValue(step, unit) .. " ticks")
            else
                hint:SetText("Override off · " .. FormatStepValue(step, unit) .. " ticks")
            end
        end
        control.PaintSlider = PaintSlider

        slider:SetScript("OnEnter", function(self)
            self.hovered = true
            if control.lastValue ~= nil then PaintSlider(control.lastValue, control.lastActive ~= false) end
        end)
        slider:SetScript("OnLeave", function(self)
            self.hovered = false
            if control.lastValue ~= nil then PaintSlider(control.lastValue, control.lastActive ~= false) end
        end)
        slider:SetScript("OnValueChanged", function(_, rawVal, userInput)
            if control.syncing or userInput == false or not N.Number(rawVal) then return end
            local snapped = SnapStep(rawVal, step, spec.min, spec.max)
            if snapped ~= control.lastValue then
                control.lastValue = snapped
                Apply(control, snapped)
            end
        end)
        OnTheme(function()
            if control.lastValue ~= nil then PaintSlider(control.lastValue, control.lastActive ~= false) end
        end)

    elseif spec.kind == "choice" then
        row.bg = Fill(row, "BACKGROUND", C.card)
        row.bg:SetAllPoints()
        row.border = Border(row, C.hairline, 1, "BORDER", 0)

        local selW = math.min(204, math.max(150, math.floor(w * 0.42)))
        local label = Font(row, 10.5, C.text)
        label:SetPoint("LEFT", row, "LEFT", 14, 0)
        label:SetSize(math.max(130, w - selW - 34), h - 6)
        label:SetWordWrap(false)
        label:SetText(spec.label)
        control.label = label

        local selector = Button(row, "", selW, 26, function()
            local value = N.Read(spec.get)
            local index = 0
            for i, choice in ipairs(spec.choices) do
                if choice[1] == value then index = i; break end
            end
            Apply(control, spec.choices[index % #spec.choices + 1][1])
        end, nil, 10)
        selector:SetPoint("RIGHT", row, "RIGHT", -12, 0)
        control.widget = selector

        local nChoices = #spec.choices
        if nChoices > 1 then
            selector.label:ClearAllPoints()
            selector.label:SetPoint("CENTER", selector, "CENTER", 0, 2)
            local pips, gap = {}, 3
            local totalW = selW - 16
            local pipW = math.max(4, math.floor((totalW - gap * (nChoices - 1)) / nChoices))
            local actualW = pipW * nChoices + gap * (nChoices - 1)
            local startX = math.floor((selW - actualW) / 2)
            for i = 1, nChoices do
                local pip = Fill(selector, "OVERLAY", C.pipOff)
                pip:SetSize(pipW, 2)
                pip:SetPoint("BOTTOMLEFT", selector, "BOTTOMLEFT", startX + (i - 1) * (pipW + gap), 3)
                pips[i] = pip
            end
            control.pips = pips
        end

    elseif spec.kind == "action" then
        control.widget = Button(row, spec.label, w, h - 2, function()
            N:Run(spec.run)
            N:RefreshOptions()
        end, "action", 10.5)
        control.widget:SetPoint("TOPLEFT", row, "TOPLEFT", 0, -1)

    else
        row.bg = Fill(row, "BACKGROUND", C.well)
        row.bg:SetAllPoints()
        row.border = Border(row, C.hairline, 1, "BORDER", 0)
        local stripe = Fill(row, "ARTWORK", C.accent)
        stripe:SetPoint("TOPLEFT", row, "TOPLEFT", 1, -1)
        stripe:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 1, 1)
        stripe:SetWidth(2)
        OnTheme(function() stripe:SetColorTexture(unpack(C.accent)) end)

        local label = Font(row, 10, C.muted)
        label:SetPoint("TOPLEFT", row, "TOPLEFT", 14, -7)
        label:SetSize(math.max(200, w - 28), h - 14)
        if label.SetJustifyV then label:SetJustifyV("TOP") end
        if label.SetSpacing then label:SetSpacing(2) end
        label:SetWordWrap(true)
        label:SetText(spec.label)
        control.label = label
    end
    return control
end

local function ReleaseFocus(frame)
    for _, control in ipairs(frame.controls or {}) do
        if control.spec.kind == "number" and control.widget and control.widget.ClearFocus then
            control.widget:ClearFocus()
        end
    end
end

local function BuildOptionsLayout(frame, module, contentW, cols)
    local controls = {}
    local gapX, gapY = 8, 4
    local colW = cols == 2 and math.floor((contentW - gapX) / 2) or contentW
    local options = module.options or {}
    local i, y = 1, 0

    while i <= #options do
        local spec = options[i]
        local isNote = spec.kind ~= "check" and spec.kind ~= "number" and spec.kind ~= "slider" and spec.kind ~= "choice" and spec.kind ~= "action"
        local isFull = isNote or spec.fullWidth == true
        if cols == 1 or isFull then
            local h = ControlHeight(spec, contentW, cols)
            controls[#controls + 1] = CreateControl(frame, spec, 0, y, contentW, h)
            y = y - (h + gapY)
            i = i + 1
        else
            local nextSpec = options[i + 1]
            local nextIsNote = nextSpec and nextSpec.kind ~= "check" and nextSpec.kind ~= "number"
                and nextSpec.kind ~= "slider" and nextSpec.kind ~= "choice" and nextSpec.kind ~= "action"
            local nextIsFull = nextSpec and (nextIsNote or nextSpec.fullWidth == true)
            if nextSpec and not nextIsFull then
                local h = math.max(ControlHeight(spec, colW, cols), ControlHeight(nextSpec, colW, cols))
                controls[#controls + 1] = CreateControl(frame, spec, 0, y, colW, h)
                controls[#controls + 1] = CreateControl(frame, nextSpec, colW + gapX, y, colW, h)
                y = y - (h + gapY)
                i = i + 2
            else
                local h = ControlHeight(spec, colW, cols)
                controls[#controls + 1] = CreateControl(frame, spec, 0, y, colW, h)
                y = y - (h + gapY)
                i = i + 1
            end
        end
    end
    local totalH = math.max(1, -y - (#controls > 0 and gapY or 0))
    return controls, totalH
end

function N:ShowModuleOptions(module)
    if not self.settingsWindow then
        local width, height = ViewportSize(PREF_W, PREF_H, 480, 340)
        local frame = Panel("ArchmageXModuleOptions", "ArchmageX", width, height, 42, 36)
        self.settingsWindow = frame

        local modSocket = CreateFrame("Frame", nil, frame.header)
        modSocket:SetSize(28, 28)
        modSocket:SetPoint("LEFT", frame.header, "LEFT", 12, 0)
        modSocket.bg = Fill(modSocket, "BACKGROUND", C.black)
        modSocket.bg:SetAllPoints()
        modSocket.border = Border(modSocket, C.accentDim, 1, "BORDER", 0)
        local modIcon = modSocket:CreateTexture(nil, "ARTWORK")
        modIcon:SetPoint("TOPLEFT", modSocket, "TOPLEFT", 1, -1)
        modIcon:SetPoint("BOTTOMRIGHT", modSocket, "BOTTOMRIGHT", -1, 1)
        modIcon:SetTexCoord(0.03, 0.97, 0.03, 0.97)
        OnTheme(function() modSocket.border:SetColor(C.accentDim) end)
        frame.moduleIconSocket = modSocket
        frame.moduleIcon = modIcon

        frame.title:ClearAllPoints()
        frame.title:SetPoint("LEFT", frame.header, "LEFT", 48, 0)
        frame.title:SetSize(math.max(220, width - 194), 24)

        frame.versionBadge = Badge(frame.header, "accentBright", "accentPill", "accentEdge", 9.5, 7, 19)
        frame.versionBadge:SetPoint("RIGHT", frame.close, "LEFT", -8, 0)
        frame.versionBadge:SetLabel("v" .. N.version)

        -- Recessed telemetry description banner directly below header.
        local banner = CreateFrame("Frame", nil, frame)
        banner:SetPoint("TOPLEFT", frame, "TOPLEFT", 2, -46)
        banner:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -2, -46)
        banner:SetHeight(32)
        banner.bg = Fill(banner, "BACKGROUND", C.well)
        banner.bg:SetAllPoints()
        banner.stripe = Fill(banner, "ARTWORK", C.accent)
        banner.stripe:SetPoint("TOPLEFT", banner, "TOPLEFT", 0, 0)
        banner.stripe:SetPoint("BOTTOMLEFT", banner, "BOTTOMLEFT", 0, 0)
        banner.stripe:SetWidth(2)
        OnTheme(function() banner.stripe:SetColorTexture(unpack(C.accent)) end)
        banner.divider = Fill(banner, "BORDER", C.hairline)
        banner.divider:SetPoint("BOTTOMLEFT", banner, "BOTTOMLEFT", 0, 0)
        banner.divider:SetPoint("BOTTOMRIGHT", banner, "BOTTOMRIGHT", 0, 0)
        banner.divider:SetHeight(1)
        frame.banner = banner

        frame.subtitle = Font(banner, 10, C.muted)
        frame.subtitle:SetPoint("TOPLEFT", banner, "TOPLEFT", 14, -5)
        frame.subtitle:SetPoint("BOTTOMRIGHT", banner, "BOTTOMRIGHT", -14, 5)
        if frame.subtitle.SetJustifyV then frame.subtitle:SetJustifyV("MIDDLE") end
        frame.subtitle:SetWordWrap(true)

        frame.scroll, frame.content, frame.scrollbar = Scroll(frame, 84, 44, width - PAD_X * 2)
        frame.controls, frame.cache = {}, {}

        frame.backButton = Button(frame.footer, "<  Back to Addons", 140, 24, function()
            frame:Hide()
            N:Show()
        end, nil, 10)
        frame.backButton:SetPoint("LEFT", frame.footer, "LEFT", 14, 0)

        frame.closeButton = Button(frame.footer, "Close", 78, 24, function() frame:Hide() end, nil, 10)
        frame.closeButton:SetPoint("RIGHT", frame.footer, "RIGHT", -14, 0)

        frame:SetScript("OnHide", function(self) ReleaseFocus(self) end)
    end
    local frame = self.settingsWindow
    local width, height = ViewportSize(PREF_W, PREF_H, 480, 340)
    if width ~= N.Read(frame.GetWidth, frame) or height ~= N.Read(frame.GetHeight, frame) then
        frame:SetSize(width, height)
        frame.title:SetWidth(math.max(220, width - 194))
    end
    local contentW = math.max(300, width - PAD_X * 2)
    local cols = contentW >= 720 and 2 or 1
    frame.gridCols = cols
    frame.content:SetWidth(contentW)

    self:RefreshTheme()
    -- Every previous row is hidden and released, including edit-box focus.
    ReleaseFocus(frame)
    for _, control in ipairs(frame.controls) do control.row:Hide() end
    frame.controls = {}
    frame.module = module
    local modIconTex = module.icon or "Interface\\Icons\\INV_Misc_Gear_01"
    frame.moduleIcon:SetTexture(modIconTex)
    if type(modIconTex) == "string" and modIconTex:sub(1, 17) == "Interface\\AddOns\\" then
        frame.moduleIcon:SetTexCoord(0.03, 0.97, 0.03, 0.97)
    else
        frame.moduleIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    end
    frame.title:SetText(module.title)
    frame.versionBadge:SetLabel("v" .. (module.version or "?"))
    frame.subtitle:SetText(module.description or "")

    local cacheKey = tostring(module.id) .. ":" .. cols .. ":" .. contentW
    local cached = frame.cache[cacheKey]
    if cached and cached.module == module then
        frame.controls = cached.controls
        for _, control in ipairs(frame.controls) do control.row:Show() end
    else
        local controls, totalH = BuildOptionsLayout(frame, module, contentW, cols)
        frame.controls = controls
        cached = { module = module, controls = controls, height = totalH }
        frame.cache[cacheKey] = cached
    end
    frame.content:SetHeight(cached.height)
    frame.scroll:SetVerticalScroll(0)
    frame:Show()
    frame.scroll:UpdateBar(cached.height)
    self:RefreshOptions()
end

-- ============================================================================
-- PATCH NOTES VIEWER (v2.0.0 ONWARD)
-- ============================================================================
local BODY_SILVER = { 0.831, 0.859, 0.902, 1.00 }

local function MeasureWrapped(fs, text, width, fontSize, spacing)
    fs:SetWidth(width)
    fs:SetText(text or "")
    local h = N.Read(fs.GetStringHeight, fs)
    if N.Number(h) and h > fontSize then
        return math.ceil(h) + 2
    end
    local plain = tostring(text or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    local charsPerLine = math.max(18, math.floor(width / (fontSize * 0.52)))
    local lines = math.max(1, math.ceil(#plain / charsPerLine))
    return lines * (fontSize + (spacing or 2) + 2)
end

local function CreateNotesNavButton(frame, parent)
    local btn = CreateFrame("Button", nil, parent)
    btn:SetHeight(28)
    btn:EnableMouse(true)
    btn:RegisterForClicks("LeftButtonUp")

    btn.bg = Fill(btn, "BACKGROUND", C.chrome)
    btn.bg:SetAllPoints()
    btn.border = Border(btn, C.chrome, 1, "BORDER", 0)

    btn.bar = Fill(btn, "ARTWORK", C.accent)
    btn.bar:SetPoint("TOPLEFT", btn, "TOPLEFT", 1, -1)
    btn.bar:SetPoint("BOTTOMLEFT", btn, "BOTTOMLEFT", 1, 1)
    btn.bar:SetWidth(3)
    btn.bar:Hide()

    btn.label = Font(btn, 10, C.muted)
    btn.label:SetPoint("LEFT", btn, "LEFT", 10, 0)
    btn.label:SetPoint("RIGHT", btn, "RIGHT", -46, 0)
    btn.label:SetWordWrap(false)

    btn.meta = Font(btn, 8.5, C.dim, "RIGHT")
    btn.meta:SetPoint("RIGHT", btn, "RIGHT", -8, 0)
    btn.meta:SetWordWrap(false)

    local function Paint()
        local active = btn.active == true
        local hov = btn.hovered == true
        btn.bg:SetColorTexture(unpack(active and C.accentPill or (hov and C.cardHover or C.chrome)))
        btn.border:SetColor(active and C.accentDim or (hov and C.borderHover or C.chrome))
        btn.bar:SetColorTexture(unpack(C.accent))
        btn.bar:SetShown(active)
        local lc = (active or hov) and C.text or C.muted
        btn.label:SetTextColor(lc[1], lc[2], lc[3])
        local mc = active and C.accentBright or (hov and C.text or C.dim)
        btn.meta:SetTextColor(mc[1], mc[2], mc[3])
    end
    btn.Paint = Paint

    btn:SetScript("OnEnter", function(self) self.hovered = true; Paint() end)
    btn:SetScript("OnLeave", function(self) self.hovered = false; Paint() end)
    btn:SetScript("OnClick", function(self)
        if not self.relKey then return end
        frame.selectedVersion = self.relKey
        if frame.scroll and frame.scroll.SetVerticalScroll then frame.scroll:SetVerticalScroll(0) end
        N:RefreshPatchNotes()
    end)
    OnTheme(Paint)
    return btn
end

local function BuildReleaseCard(parent, rel, cardW, isLatest)
    local card = CreateFrame("Frame", nil, parent)
    card.version = rel.version
    card.bg = Fill(card, "BACKGROUND", C.card)
    card.bg:SetAllPoints()
    card.border = Border(card, isLatest and C.accentDim or C.hairline, 1, "BORDER", 0)

    if isLatest then
        card.topStripe = Fill(card, "OVERLAY", C.accent)
        card.topStripe:SetPoint("TOPLEFT", card, "TOPLEFT", 1, -1)
        card.topStripe:SetPoint("TOPRIGHT", card, "TOPRIGHT", -1, -1)
        card.topStripe:SetHeight(2)
    end

    card.verBadge = Badge(card, "accentBright", "accentPill", "accentEdge", 9.5, 7, 18)
    card.verBadge:SetPoint("TOPLEFT", card, "TOPLEFT", 12, -7)
    card.verBadge:SetLabel("v" .. tostring(rel.version or "?"))

    card.dateLabel = Font(card, 9, C.muted, "RIGHT")
    card.dateLabel:SetPoint("TOPRIGHT", card, "TOPRIGHT", -12, -10)
    card.dateLabel:SetWordWrap(false)
    card.dateLabel:SetText(rel.date or "")

    card.divider = Fill(card, "BORDER", C.hairline)
    card.divider:SetPoint("TOPLEFT", card, "TOPLEFT", 10, -31)
    card.divider:SetPoint("TOPRIGHT", card, "TOPRIGHT", -10, -31)
    card.divider:SetHeight(1)

    local themedTicks, themedHeaders, themedBullets = {}, {}, {}
    local y = -40
    for sIdx, sec in ipairs(rel.sections or {}) do
        if sIdx > 1 then y = y - 6 end
        local tick = Fill(card, "ARTWORK", C.accent)
        tick:SetSize(2, 10)
        tick:SetPoint("TOPLEFT", card, "TOPLEFT", 12, y - 2)
        themedTicks[#themedTicks + 1] = tick

        local hdr = Font(card, 11, C.accentBright)
        hdr:SetPoint("TOPLEFT", card, "TOPLEFT", 20, y)
        hdr:SetWidth(math.max(120, cardW - 32))
        hdr:SetWordWrap(true)
        if hdr.SetJustifyV then hdr:SetJustifyV("TOP") end
        local hdrH = MeasureWrapped(hdr, sec.title or "", math.max(120, cardW - 32), 11, 2)
        hdr:SetHeight(hdrH)
        themedHeaders[#themedHeaders + 1] = hdr
        y = y - hdrH - 6

        for _, item in ipairs(sec.items or {}) do
            local isSub = item.indent == 1
            local leftX = isSub and 36 or 22
            local pip = Fill(card, "ARTWORK", isSub and C.muted or C.accent)
            if isSub then
                pip:SetSize(4, 1)
                pip:SetPoint("TOPLEFT", card, "TOPLEFT", leftX - 10, y - 6)
            else
                pip:SetSize(3, 3)
                pip:SetPoint("TOPLEFT", card, "TOPLEFT", leftX - 9, y - 5)
                themedBullets[#themedBullets + 1] = pip
            end

            local bodyText = item.text or ""
            if item.lead and item.lead ~= "" then
                bodyText = "|cffffffff" .. item.lead .. "|r " .. bodyText
            end
            local fs = Font(card, 10, BODY_SILVER)
            fs:SetPoint("TOPLEFT", card, "TOPLEFT", leftX, y)
            if fs.SetJustifyV then fs:SetJustifyV("TOP") end
            if fs.SetSpacing then fs:SetSpacing(2) end
            fs:SetWordWrap(true)
            local textW = math.max(120, cardW - leftX - 14)
            local textH = MeasureWrapped(fs, bodyText, textW, 10, 2)
            fs:SetHeight(textH)
            y = y - textH - 5
        end
    end

    local totalH = math.max(54, -y + 8)
    card:SetSize(cardW, totalH)

    OnTheme(function()
        if isLatest then
            card.border:SetColor(C.accentDim)
            if card.topStripe then card.topStripe:SetColorTexture(unpack(C.accent)) end
        end
        for _, t in ipairs(themedTicks) do t:SetColorTexture(unpack(C.accent)) end
        for _, h in ipairs(themedHeaders) do h:SetTextColor(C.accentBright[1], C.accentBright[2], C.accentBright[3]) end
        for _, b in ipairs(themedBullets) do b:SetColorTexture(unpack(C.accent)) end
    end)
    return card, totalH
end

local function CreatePatchNotesWindow()
    local width, height = ViewportSize(880, 580, 520, 360)
    local frame = Panel("ArchmageXPatchNotes", "ARCHMAGEX PATCH NOTES", width, height, 50, 38)
    N.patchNotesWindow = frame

    local logoSocket = CreateFrame("Frame", nil, frame.header)
    logoSocket:SetSize(32, 32)
    logoSocket:SetPoint("LEFT", frame.header, "LEFT", 12, 0)
    logoSocket.bg = Fill(logoSocket, "BACKGROUND", C.black)
    logoSocket.bg:SetAllPoints()
    logoSocket.border = Border(logoSocket, C.accentDim, 1, "BORDER", 0)
    local logo = logoSocket:CreateTexture(nil, "ARTWORK")
    logo:SetPoint("TOPLEFT", logoSocket, "TOPLEFT", 1, -1)
    logo:SetPoint("BOTTOMRIGHT", logoSocket, "BOTTOMRIGHT", -1, 1)
    logo:SetTexture("Interface\\AddOns\\ArchmageX\\Logo")
    logo:SetTexCoord(0.03, 0.97, 0.03, 0.97)
    OnTheme(function() logoSocket.border:SetColor(C.accentDim) end)
    frame.logoSocket, frame.logo = logoSocket, logo

    frame.title:ClearAllPoints()
    frame.title:SetPoint("TOPLEFT", frame.header, "TOPLEFT", 52, -9)
    frame.subtitle = Font(frame.header, 9.5, C.muted)
    frame.subtitle:SetPoint("TOPLEFT", frame.header, "TOPLEFT", 52, -29)
    frame.subtitle:SetWordWrap(false)

    frame.versionBadge = Badge(frame.header, "accentBright", "accentPill", "accentEdge", 9.5, 7, 19)
    frame.versionBadge:SetPoint("RIGHT", frame.close, "LEFT", -8, 0)
    frame.versionBadge:SetLabel("v" .. N.version)

    -- Left Releases navigation rail
    local railW = 172
    local rail = CreateFrame("Frame", nil, frame)
    rail:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD_X, -60)
    rail:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", PAD_X, 46)
    rail:SetWidth(railW)
    rail.bg = Fill(rail, "BACKGROUND", C.chrome, 0)
    rail.bg:SetAllPoints()
    rail.border = Border(rail, C.hairline, 1, "BORDER", 0)
    rail.tick = Fill(rail, "ARTWORK", C.accent)
    rail.tick:SetSize(2, 11)
    rail.tick:SetPoint("TOPLEFT", rail, "TOPLEFT", 7, -10)
    rail.title = Font(rail, 9.5, C.muted)
    rail.title:SetPoint("TOPLEFT", rail, "TOPLEFT", 14, -10)
    rail.title:SetWordWrap(false)
    rail.title:SetText("RELEASES")
    rail.divider = Fill(rail, "BORDER", C.hairline)
    rail.divider:SetPoint("TOPLEFT", rail, "TOPLEFT", 6, -26)
    rail.divider:SetPoint("TOPRIGHT", rail, "TOPRIGHT", -6, -26)
    rail.divider:SetHeight(1)
    OnTheme(function() rail.tick:SetColorTexture(unpack(C.accent)) end)

    local railScroll = CreateFrame("ScrollFrame", nil, rail)
    railScroll:SetPoint("TOPLEFT", rail, "TOPLEFT", 4, -30)
    railScroll:SetPoint("BOTTOMRIGHT", rail, "BOTTOMRIGHT", -4, 4)
    if railScroll.SetClipsChildren then railScroll:SetClipsChildren(true) end
    local railContent = CreateFrame("Frame", nil, railScroll)
    railContent:SetSize(railW - 8, 1)
    railScroll:SetScrollChild(railContent)
    railScroll:EnableMouseWheel(true)
    railScroll:SetScript("OnMouseWheel", function(self, delta)
        if not N.Number(delta) then return end
        local viewH = N.Read(self.GetHeight, self) or 420
        local ch = N.Read(railContent.GetHeight, railContent) or 1
        local range = math.max(0, ch - viewH)
        if range <= 0.5 then return end
        local cur = N.Read(self.GetVerticalScroll, self) or 0
        self:SetVerticalScroll(math.max(0, math.min(range, cur - delta * 34)))
    end)
    frame.rail, frame.railScroll, frame.railContent = rail, railScroll, railContent
    frame.navButtons = {}
    frame.navDivider = Fill(railContent, "BORDER", C.hairline)
    frame.navDivider:SetHeight(1)
    frame.selectedVersion = "all"

    local rightLeft = PAD_X + railW + 10
    local rightW = math.max(240, width - rightLeft - PAD_X - 8)
    frame.scroll, frame.content, frame.scrollbar = Scroll(frame, 60, 46, rightW)
    frame.scroll:SetBounds(rightLeft, 60, PAD_X + 8, 46, 5)
    frame.cards = {}
    frame.cardCache = {}

    frame.backButton = Button(frame.footer, "<  Back to Hub", 126, 24, function()
        frame:Hide()
        N:Show()
    end, nil, 10)
    frame.backButton:SetPoint("LEFT", frame.footer, "LEFT", 14, 0)

    frame.closeButton = Button(frame.footer, "Close", 78, 24, function() frame:Hide() end, nil, 10)
    frame.closeButton:SetPoint("RIGHT", frame.footer, "RIGHT", -14, 0)

    frame.statusLabel = Font(frame.footer, 9.5, C.muted, "RIGHT")
    frame.statusLabel:SetPoint("RIGHT", frame.closeButton, "LEFT", -12, 0)
    frame.statusLabel:SetPoint("LEFT", frame.backButton, "RIGHT", 12, 0)
    frame.statusLabel:SetWordWrap(false)

    return frame
end

function N:RefreshPatchNotes()
    local frame = self.patchNotesWindow
    if not frame then return end
    local notes = N.PATCH_NOTES or {}
    local width = N.Read(frame.GetWidth, frame) or 880
    local railW = 172
    local rightLeft = PAD_X + railW + 10
    local rightW = math.max(240, width - rightLeft - PAD_X - 8)
    frame.scroll:SetBounds(rightLeft, 60, PAD_X + 8, 46, 5)
    frame.content:SetWidth(rightW)

    local latestVer = notes[1] and notes[1].version or N.version
    local oldestVer = notes[#notes] and notes[#notes].version or "2.0.0"
    frame.versionBadge:SetLabel("v" .. N.version)
    frame.subtitle:SetText("All releases from v" .. oldestVer .. " to v" .. latestVer .. "  ·  " .. #notes .. " releases")

    -- Populate left release rail
    local sel = frame.selectedVersion or "all"
    local navW = railW - 8
    local navY = 0
    local function PlaceNav(idx, key, label, meta)
        local btn = frame.navButtons[idx] or CreateNotesNavButton(frame, frame.railContent)
        frame.navButtons[idx] = btn
        btn.relKey = key
        btn.active = (sel == key)
        btn:SetSize(navW, 28)
        btn:ClearAllPoints()
        btn:SetPoint("TOPLEFT", frame.railContent, "TOPLEFT", 0, -navY)
        btn.label:SetText(label)
        btn.meta:SetText(meta)
        btn.Paint()
        btn:Show()
        navY = navY + 30
    end
    PlaceNav(1, "all", "All Releases", tostring(#notes))
    frame.navDivider:ClearAllPoints()
    frame.navDivider:SetPoint("TOPLEFT", frame.railContent, "TOPLEFT", 6, -(navY + 2))
    frame.navDivider:SetPoint("TOPRIGHT", frame.railContent, "TOPRIGHT", -6, -(navY + 2))
    frame.navDivider:Show()
    navY = navY + 7

    for i, rel in ipairs(notes) do
        local shortDate = (type(rel.date) == "string" and #rel.date >= 10) and rel.date:sub(6, 10) or (rel.date or "")
        PlaceNav(i + 1, rel.version, "v" .. rel.version, shortDate)
    end
    for i = #notes + 2, #frame.navButtons do frame.navButtons[i]:Hide() end
    frame.railContent:SetHeight(math.max(1, navY))

    -- Hide previously displayed cards and render cached cards for current selection
    for _, card in ipairs(frame.cards) do card:Hide() end
    frame.cards = {}

    local list = {}
    if sel == "all" then
        list = notes
    else
        for _, rel in ipairs(notes) do
            if rel.version == sel then list = { rel }; break end
        end
        if #list == 0 then
            frame.selectedVersion = "all"
            list = notes
        end
    end

    local cacheKey = tostring(frame.selectedVersion) .. ":" .. tostring(rightW)
    local cached = frame.cardCache[cacheKey]
    if cached then
        frame.cards = cached.cards
        for _, card in ipairs(frame.cards) do card:Show() end
        frame.content:SetHeight(cached.height)
        frame.scroll:UpdateBar(cached.height)
    else
        local built, y = {}, 0
        for idx, rel in ipairs(list) do
            local isLatest = (rel.version == latestVer)
            local card, h = BuildReleaseCard(frame.content, rel, rightW, isLatest)
            card:ClearAllPoints()
            card:SetPoint("TOPLEFT", frame.content, "TOPLEFT", 0, -y)
            card:Show()
            built[#built + 1] = card
            y = y + h + 10
        end
        local totalH = math.max(1, y > 0 and (y - 10) or 1)
        frame.cardCache[cacheKey] = { cards = built, height = totalH }
        frame.cards = built
        frame.content:SetHeight(totalH)
        frame.scroll:UpdateBar(totalH)
    end

    if frame.selectedVersion == "all" then
        frame.statusLabel:SetText("Showing " .. #list .. " releases (v" .. oldestVer .. " - v" .. latestVer .. ")")
    elseif list[1] then
        frame.statusLabel:SetText("Showing v" .. list[1].version .. (list[1].date and list[1].date ~= "" and ("  (" .. list[1].date .. ")") or ""))
    else
        frame.statusLabel:SetText("No patch notes available.")
    end
end

function N:ShowPatchNotes(ver)
    if not self.db then return end
    if self.window then self.window:Hide() end
    if self.settingsWindow then self.settingsWindow:Hide() end
    local frame = self.patchNotesWindow or CreatePatchNotesWindow()
    local width, height = ViewportSize(880, 580, 520, 360)
    if width ~= N.Read(frame.GetWidth, frame) or height ~= N.Read(frame.GetHeight, frame) then
        frame:SetSize(width, height)
    end
    frame.selectedVersion = ver or "all"
    self:RefreshTheme()
    self:RefreshPatchNotes()
    if frame.scroll and frame.scroll.SetVerticalScroll then frame.scroll:SetVerticalScroll(0) end
    frame:Show()
    if frame.Raise then frame:Raise() end
end
