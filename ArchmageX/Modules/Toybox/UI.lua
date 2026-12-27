local _, _AMX = ...; local T = _AMX and _AMX.Module and _AMX.Module("Toybox") or _AMX
local unpack = unpack or table.unpack
local floor, max, min = math.floor, math.max, math.min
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
    dim          = { 0.420, 0.452, 0.512, 1.00 },
    green        = { 0.173, 0.847, 0.471, 1.00 },
    greenBg      = { 0.048, 0.148, 0.092, 0.96 },
    greenBorder  = { 0.173, 0.690, 0.388, 0.85 },
    amber        = { 0.961, 0.722, 0.180, 1.00 },
}

local UI = { C = C }
T.UI = UI
local themeHooks = {}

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
    text:SetPoint("LEFT", 6, 0); text:SetPoint("RIGHT", -6, 0)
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
    sw:SetSize(44, 20)
    sw:EnableMouse(true)
    local track = Fill(sw, "BACKGROUND", C.offTrack); track:SetAllPoints()
    local border = Border(sw, C.offEdge, 1, "BORDER", 0)
    local thumb = Fill(sw, "OVERLAY", C.thumbOff)
    thumb:SetSize(16, 14)
    local state = false
    local hovered = false
    local dimmed = false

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
        if sw.SetAlpha then sw:SetAlpha(dimmed and 0.55 or 1.0) end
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

local function HideSoundMenu()
    if T.soundMenu and T.soundMenu:IsShown() then
        T.soundMenu:Hide()
    end
end

local function EnsureSoundMenu()
    if T.soundMenu then return T.soundMenu end
    local m = CreateFrame("Frame", "ToyboxSoundMenu", UIParent)
    T.soundMenu = m
    m:Hide()
    m:SetFrameStrata("DIALOG")
    if ArchmageX and ArchmageX.MakeToplevel then ArchmageX.MakeToplevel(m) elseif m.SetToplevel then m:SetToplevel(true) end
    m:SetClampedToScreen(true)
    m:EnableMouse(true)
    m.bg = Fill(m, "BACKGROUND", C.hull); m.bg:SetAllPoints()
    m.outerBorder = Border(m, C.black, 1, "BORDER", 0)
    m.innerBorder = Border(m, C.accentSoft, 1, "BORDER", 1)
    m.items = {}
    OnTheme(function() m.innerBorder:SetColor(C.accentSoft) end)
    return m
end

local function ToggleSoundMenu(anchorBtn, sounds, getCurrentId, onSelect)
    local m = EnsureSoundMenu()
    if m:IsShown() and m.ownerBtn == anchorBtn then
        m:Hide()
        return
    end
    sounds = sounds or T.JUMP_SOUNDS or {}
    local curId = (type(getCurrentId) == "function" and getCurrentId()) or ""
    local itemH = 26
    local pad = 4
    local w = max(220, T.Read(anchorBtn.GetWidth, anchorBtn) or 260)
    local h = pad * 2 + max(1, #sounds) * itemH

    m.ownerBtn = anchorBtn
    m:SetSize(w, h)
    m:ClearAllPoints()
    m:SetPoint("TOPLEFT", anchorBtn, "BOTTOMLEFT", 0, -3)

    for _, btn in ipairs(m.items) do btn:Hide() end
    for i, s in ipairs(sounds) do
        local item = m.items[i]
        if not item then
            item = CreateFrame("Button", nil, m)
            item:EnableMouse(true)
            item.bg = Fill(item, "BACKGROUND", C.card); item.bg:SetAllPoints()
            item.stripe = Fill(item, "OVERLAY", C.accent)
            item.stripe:SetPoint("TOPLEFT", 1, -2); item.stripe:SetPoint("BOTTOMLEFT", 1, 2); item.stripe:SetWidth(2)
            item.label = Font(item, 10.5, C.text, "LEFT")
            item.label:SetPoint("LEFT", 10, 0); item.label:SetPoint("RIGHT", -10, 0)
            m.items[i] = item
        end
        local selected = (s.id == curId)
        item.soundId = s.id
        item:ClearAllPoints()
        item:SetPoint("TOPLEFT", m, "TOPLEFT", pad, -(pad + (i - 1) * itemH))
        item:SetSize(w - pad * 2, itemH - 2)
        item.label:SetText(s.label)
        item.label:SetTextColor(unpack(s.placeholder and C.muted or (selected and C.accentBright or C.text)))
        item.bg:SetColorTexture(unpack(selected and C.accentPill or C.card))
        item.stripe:SetShown(selected)
        item:SetScript("OnEnter", function(self)
            self.bg:SetColorTexture(unpack(C.cardHover))
        end)
        item:SetScript("OnLeave", function(self)
            local sel = (type(getCurrentId) == "function" and getCurrentId()) == self.soundId
            self.bg:SetColorTexture(unpack(sel and C.accentPill or C.card))
        end)
        item:SetScript("OnClick", function(self)
            if type(onSelect) == "function" then onSelect(self.soundId) end
            m:Hide()
        end)
        item:Show()
    end
    m:Show()
    m:Raise()
end

local function CreateToyTile(parent, toy)
    local tile = CreateFrame("Button", nil, parent)
    tile:SetHeight(56)
    tile:EnableMouse(true)
    tile.toyId = toy.id
    tile.bg = Fill(tile, "BACKGROUND", C.card); tile.bg:SetAllPoints()
    tile.border = Border(tile, C.hairline, 1, "BORDER", 0)
    tile.stripe = Fill(tile, "OVERLAY", C.accent)
    tile.stripe:SetPoint("TOPLEFT", 1, -1); tile.stripe:SetPoint("BOTTOMLEFT", 1, 1); tile.stripe:SetWidth(3)

    local iconFrame = CreateFrame("Frame", nil, tile)
    iconFrame:SetPoint("LEFT", 10, 0); iconFrame:SetSize(30, 30)
    iconFrame.border = Border(iconFrame, C.border, 1, "BORDER", 0)
    local icon = tile:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", iconFrame, "TOPLEFT", 2, -2)
    icon:SetPoint("BOTTOMRIGHT", iconFrame, "BOTTOMRIGHT", -2, 2)
    icon:SetTexture(toy.icon or "Interface\\Icons\\INV_Misc_Gear_01")
    if icon.SetTexCoord then icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
    tile.icon = icon

    tile.name = Font(tile, 11, C.text, "LEFT")
    tile.name:SetPoint("TOPLEFT", iconFrame, "TOPRIGHT", 9, -1)
    tile.name:SetPoint("RIGHT", -44, 0)
    tile.name:SetText(toy.name)

    tile.sub = Font(tile, 9, C.muted, "LEFT")
    tile.sub:SetPoint("TOPLEFT", tile.name, "BOTTOMLEFT", 0, -3)
    tile.sub:SetPoint("RIGHT", -44, 0)
    tile.sub:SetText(toy.shortDesc or "")

    tile.pill = CreateFrame("Frame", nil, tile)
    tile.pill:SetPoint("RIGHT", -8, 0); tile.pill:SetSize(32, 16)
    tile.pillBg = Fill(tile.pill, "BACKGROUND", C.offTrack); tile.pillBg:SetAllPoints()
    tile.pillBorder = Border(tile.pill, C.offEdge, 1, "BORDER", 0)
    tile.pillText = Font(tile.pill, 8.5, C.muted, "CENTER"); tile.pillText:SetAllPoints()

    tile.hovered = false
    tile.selected = false
    function tile.Paint()
        tile.bg:SetColorTexture(unpack(tile.hovered and C.cardHover or (tile.selected and C.accentPill or C.card)))
        tile.border:SetColor(tile.selected and C.accentSoft or (tile.hovered and C.border or C.hairline))
        tile.stripe:SetColorTexture(unpack(C.accent))
        tile.stripe:SetShown(tile.selected)
    end
    tile:SetScript("OnEnter", function() tile.hovered = true; tile.Paint() end)
    tile:SetScript("OnLeave", function() tile.hovered = false; tile.Paint() end)
    tile:SetScript("OnClick", function() T.SelectToy(tile.toyId) end)
    OnTheme(tile.Paint)
    return tile
end

local function EnsureWindow()
    if T.window then return T.window end
    local w = CreateFrame("Frame", "ToyboxWindow", UIParent)
    T.window = w
    w:Hide()
    w:SetSize(760, 574)
    w:SetFrameStrata("MEDIUM")
    if ArchmageX and ArchmageX.MakeToplevel then ArchmageX.MakeToplevel(w) elseif w.SetToplevel then w:SetToplevel(true) end
    w:SetClampedToScreen(true)
    w:SetMovable(true)
    w:EnableMouse(true)
    w:RegisterForDrag("LeftButton")
    w:SetScript("OnDragStart", function(self) HideSoundMenu(); self:StartMoving() end)
    w:SetScript("OnDragStop", function(self) self:StopMovingOrSizing(); SavePosition(self) end)
    w:SetScript("OnShow", function() T.RefreshUI() end)
    w:SetScript("OnHide", function() HideSoundMenu() end)
    if UISpecialFrames then UISpecialFrames[#UISpecialFrames + 1] = "ToyboxWindow" end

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
    emblemTex:SetTexture("Interface\\AddOns\\ArchmageX\\Modules\\Toybox\\Icon")
    if emblemTex.SetTexCoord then emblemTex:SetTexCoord(0.03, 0.97, 0.03, 0.97) end

    local title = Font(header, 14, C.text, "LEFT")
    title:SetPoint("LEFT", emblem, "RIGHT", 9, 0); title:SetText("TOYBOX")

    local verPill = CreateFrame("Frame", nil, header)
    verPill:SetPoint("LEFT", title, "RIGHT", 10, 0); verPill:SetSize(52, 18)
    verPill.bg = Fill(verPill, "BACKGROUND", C.accentPill); verPill.bg:SetAllPoints()
    verPill.border = Border(verPill, C.accentDim, 1, "BORDER", 0)
    local verTxt = Font(verPill, 9.5, C.text, "CENTER"); verTxt:SetAllPoints(); verTxt:SetText("v" .. (T.version or "0.1.0"))

    local tagline = Font(header, 10, C.muted, "LEFT")
    tagline:SetPoint("LEFT", verPill, "RIGHT", 12, 0)
    tagline:SetText("Playful utilities & novelty modules")

    w.closeBtn = CloseButton(header, 22, function() w:Hide() end)
    w.closeBtn:SetPoint("RIGHT", -10, 0)

    -- Left Sidebar: Tesla Toybox Tile Deck
    local sidebar = CreateFrame("Frame", nil, w)
    sidebar:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 12, -12)
    sidebar:SetPoint("BOTTOMLEFT", w, "BOTTOMLEFT", 14, 34)
    sidebar:SetWidth(210)
    sidebar.bg = Fill(sidebar, "BACKGROUND", C.well); sidebar.bg:SetAllPoints()
    sidebar.border = Border(sidebar, C.hairline, 1, "BORDER", 0)

    local sbAccent = Fill(sidebar, "OVERLAY", C.accentDim)
    sbAccent:SetPoint("TOPLEFT", 10, -10); sbAccent:SetSize(2, 12)
    local sbTitle = Font(sidebar, 10, C.muted, "LEFT")
    sbTitle:SetPoint("LEFT", sbAccent, "RIGHT", 7, 0)
    sbTitle:SetText("TOYS (" .. #(T.TOYS or {}) .. ")")

    w.toyTiles = {}
    for idx, toy in ipairs(T.TOYS or {}) do
        local tile = CreateToyTile(sidebar, toy)
        tile:SetPoint("TOPLEFT", sidebar, "TOPLEFT", 8, -(32 + (idx - 1) * 62))
        tile:SetPoint("TOPRIGHT", sidebar, "TOPRIGHT", -8, -(32 + (idx - 1) * 62))
        w.toyTiles[toy.id] = tile
    end

    local comingSoon = Font(sidebar, 9.5, C.dim, "CENTER")
    comingSoon:SetPoint("BOTTOMLEFT", 10, 12); comingSoon:SetPoint("BOTTOMRIGHT", -10, 12)
    comingSoon:SetText("More toys coming soon")

    -- Right Detail Console: Nostalgic Jumps
    local detail = CreateFrame("Frame", nil, w)
    detail:SetPoint("TOPLEFT", sidebar, "TOPRIGHT", 10, 0)
    detail:SetPoint("BOTTOMRIGHT", w, "BOTTOMRIGHT", -14, 34)
    detail.bg = Fill(detail, "BACKGROUND", C.well); detail.bg:SetAllPoints()
    detail.border = Border(detail, C.hairline, 1, "BORDER", 0)
    w.detail = detail

    -- Card 0: Hero Banner + Master Submodule Enable Toggle
    local hero = CreateFrame("Frame", nil, detail)
    hero:SetPoint("TOPLEFT", 10, -10); hero:SetPoint("TOPRIGHT", -10, -10); hero:SetHeight(72)
    hero.bg = Fill(hero, "BACKGROUND", C.card); hero.bg:SetAllPoints()
    hero.border = Border(hero, C.border, 1, "BORDER", 0)
    hero.stripe = Fill(hero, "OVERLAY", C.accent)
    hero.stripe:SetPoint("TOPLEFT", 1, -1); hero.stripe:SetPoint("BOTTOMLEFT", 1, 1); hero.stripe:SetWidth(3)

    w.heroTitle = Font(hero, 13, C.text, "LEFT")
    w.heroTitle:SetPoint("TOPLEFT", 14, -12)
    w.heroTitle:SetText("NOSTALGIC JUMPS")

    w.heroDesc = Font(hero, 9.5, C.muted, "LEFT", true)
    w.heroDesc:SetPoint("TOPLEFT", w.heroTitle, "BOTTOMLEFT", 0, -5)
    w.heroDesc:SetPoint("RIGHT", -96, 0)
    w.heroDesc:SetText("Play a nostalgic sound effect every time you jump - with optional spatialized audio for nearby ArchmageX players.")

    w.jumpsToggle = ToggleSwitch(hero, function(val) T.SetJumpsEnabled(val) end)
    w.jumpsToggle:SetPoint("TOPRIGHT", -14, -14)
    w.jumpsToggleLabel = Font(hero, 9, C.muted, "RIGHT")
    w.jumpsToggleLabel:SetPoint("TOP", w.jumpsToggle, "BOTTOM", 0, -4)
    w.jumpsToggleLabel:SetText("OFF")

    -- Card 1: Sound Selection Dropdown + Test Button
    local soundCard = CreateFrame("Frame", nil, detail)
    soundCard:SetPoint("TOPLEFT", hero, "BOTTOMLEFT", 0, -10)
    soundCard:SetPoint("TOPRIGHT", hero, "BOTTOMRIGHT", 0, -10)
    soundCard:SetHeight(74)
    soundCard.bg = Fill(soundCard, "BACKGROUND", C.card); soundCard.bg:SetAllPoints()
    soundCard.border = Border(soundCard, C.hairline, 1, "BORDER", 0)

    local sLabel = Font(soundCard, 11, C.text, "LEFT")
    sLabel:SetPoint("TOPLEFT", 14, -11); sLabel:SetText("Jump Sound")
    local sHint = Font(soundCard, 9, C.dim, "RIGHT")
    sHint:SetPoint("TOPRIGHT", -14, -13); sHint:SetText("On-foot jump audio")

    local dd = CreateFrame("Button", nil, soundCard)
    dd:SetPoint("BOTTOMLEFT", 14, 12); dd:SetPoint("BOTTOMRIGHT", -92, 12); dd:SetHeight(26)
    dd:EnableMouse(true)
    dd.bg = Fill(dd, "BACKGROUND", C.chrome); dd.bg:SetAllPoints()
    dd.border = Border(dd, C.border, 1, "BORDER", 0)
    dd.text = Font(dd, 10.5, C.text, "LEFT")
    dd.text:SetPoint("LEFT", 10, 0); dd.text:SetPoint("RIGHT", -24, 0)
    dd.arrow = Font(dd, 10, C.muted, "CENTER")
    dd.arrow:SetPoint("RIGHT", -8, 0); dd.arrow:SetText("v")
    dd:SetScript("OnEnter", function() dd.border:SetColor(C.accentSoft) end)
    dd:SetScript("OnLeave", function() dd.border:SetColor(C.border) end)
    dd:SetScript("OnClick", function(self)
        ToggleSoundMenu(self, T.JUMP_SOUNDS, function()
            return T.GetSelectedSound() and T.GetSelectedSound().id
        end, function(id)
            T.SetJumpSound(id)
        end)
    end)
    w.soundDropdown = dd

    w.previewBtn = AlloyButton(soundCard, "Test", 68, 26, function()
        T.PreviewJumpSound()
    end, "accent", 10.5)
    w.previewBtn:SetPoint("BOTTOMRIGHT", -14, 12)

    -- Card 2: Mounted Jump Sound (Independent Toggle + Dropdown)
    local mountedCard = CreateFrame("Frame", nil, detail)
    mountedCard:SetPoint("TOPLEFT", soundCard, "BOTTOMLEFT", 0, -10)
    mountedCard:SetPoint("TOPRIGHT", soundCard, "BOTTOMRIGHT", 0, -10)
    mountedCard:SetHeight(78)
    mountedCard.bg = Fill(mountedCard, "BACKGROUND", C.card); mountedCard.bg:SetAllPoints()
    mountedCard.border = Border(mountedCard, C.hairline, 1, "BORDER", 0)
    w.mountedCard = mountedCard

    w.mountedTitle = Font(mountedCard, 11, C.text, "LEFT")
    w.mountedTitle:SetPoint("TOPLEFT", 14, -11)
    w.mountedTitle:SetText("Mounted Jump Sound")

    w.mountedToggle = ToggleSwitch(mountedCard, function(val) T.SetMountedJumpsEnabled(val) end)
    w.mountedToggle:SetPoint("TOPRIGHT", -14, -10)

    w.mountedStatus = Font(mountedCard, 9, C.dim, "RIGHT")
    w.mountedStatus:SetPoint("RIGHT", w.mountedToggle, "LEFT", -8, 0)
    w.mountedStatus:SetText("OFF")

    local mdd = CreateFrame("Button", nil, mountedCard)
    mdd:SetPoint("BOTTOMLEFT", 14, 12); mdd:SetPoint("BOTTOMRIGHT", -92, 12); mdd:SetHeight(26)
    mdd:EnableMouse(true)
    mdd.bg = Fill(mdd, "BACKGROUND", C.chrome); mdd.bg:SetAllPoints()
    mdd.border = Border(mdd, C.border, 1, "BORDER", 0)
    mdd.text = Font(mdd, 10.5, C.muted, "LEFT")
    mdd.text:SetPoint("LEFT", 10, 0); mdd.text:SetPoint("RIGHT", -24, 0)
    mdd.arrow = Font(mdd, 10, C.muted, "CENTER")
    mdd.arrow:SetPoint("RIGHT", -8, 0); mdd.arrow:SetText("v")
    mdd:SetScript("OnEnter", function() mdd.border:SetColor(C.accentSoft) end)
    mdd:SetScript("OnLeave", function() mdd.border:SetColor(C.border) end)
    mdd:SetScript("OnClick", function(self)
        ToggleSoundMenu(self, T.MOUNTED_JUMP_SOUNDS, function()
            return T.GetSelectedMountedSound() and T.GetSelectedMountedSound().id
        end, function(id)
            T.SetMountedJumpSound(id)
        end)
    end)
    w.mountedDropdown = mdd

    w.mountedPreviewBtn = AlloyButton(mountedCard, "Test", 68, 26, function()
        T.PreviewMountedJumpSound()
    end, "accent", 10.5)
    w.mountedPreviewBtn:SetPoint("BOTTOMRIGHT", -14, 12)

    -- Card 3: Broadcast My Jumps (Default ON)
    local broadcastCard = CreateFrame("Frame", nil, detail)
    broadcastCard:SetPoint("TOPLEFT", mountedCard, "BOTTOMLEFT", 0, -10)
    broadcastCard:SetPoint("TOPRIGHT", mountedCard, "BOTTOMRIGHT", 0, -10)
    broadcastCard:SetHeight(66)
    broadcastCard.bg = Fill(broadcastCard, "BACKGROUND", C.card); broadcastCard.bg:SetAllPoints()
    broadcastCard.border = Border(broadcastCard, C.hairline, 1, "BORDER", 0)
    w.broadcastCard = broadcastCard

    w.broadcastTitle = Font(broadcastCard, 11, C.text, "LEFT")
    w.broadcastTitle:SetPoint("TOPLEFT", 14, -11)
    w.broadcastTitle:SetText("Broadcast My Jumps")

    w.broadcastToggle = ToggleSwitch(broadcastCard, function(val) T.SetBroadcastJumps(val) end)
    w.broadcastToggle:SetPoint("TOPRIGHT", -14, -10)

    w.broadcastStatus = Font(broadcastCard, 9, C.dim, "RIGHT")
    w.broadcastStatus:SetPoint("RIGHT", w.broadcastToggle, "LEFT", -8, 0)
    w.broadcastStatus:SetText("OFF")

    w.broadcastDesc = Font(broadcastCard, 9, C.muted, "LEFT", true)
    w.broadcastDesc:SetPoint("TOPLEFT", w.broadcastTitle, "BOTTOMLEFT", 0, -6)
    w.broadcastDesc:SetPoint("RIGHT", -14, 0)
    w.broadcastDesc:SetText("Share your jumps with nearby ArchmageX players who have Play Others' Jumps enabled.")

    -- Card 4: Play Others' Jumps (Default OFF)
    local otherCard = CreateFrame("Frame", nil, detail)
    otherCard:SetPoint("TOPLEFT", broadcastCard, "BOTTOMLEFT", 0, -10)
    otherCard:SetPoint("TOPRIGHT", broadcastCard, "BOTTOMRIGHT", 0, -10)
    otherCard:SetHeight(66)
    otherCard.bg = Fill(otherCard, "BACKGROUND", C.card); otherCard.bg:SetAllPoints()
    otherCard.border = Border(otherCard, C.hairline, 1, "BORDER", 0)
    w.otherCard = otherCard

    w.otherTitle = Font(otherCard, 11, C.text, "LEFT")
    w.otherTitle:SetPoint("TOPLEFT", 14, -11)
    w.otherTitle:SetText("Play Others' Jumps")

    w.otherToggle = ToggleSwitch(otherCard, function(val) T.SetOtherPlayersJumps(val) end)
    w.otherToggle:SetPoint("TOPRIGHT", -14, -10)

    w.otherStatus = Font(otherCard, 9, C.dim, "RIGHT")
    w.otherStatus:SetPoint("RIGHT", w.otherToggle, "LEFT", -8, 0)
    w.otherStatus:SetText("OFF")

    w.otherDesc = Font(otherCard, 9, C.muted, "LEFT", true)
    w.otherDesc:SetPoint("TOPLEFT", w.otherTitle, "BOTTOMLEFT", 0, -6)
    w.otherDesc:SetPoint("RIGHT", -14, 0)
    w.otherDesc:SetText("Hear spatialized jumps (using your selected sound) from nearby ArchmageX players who are broadcasting.")

    -- Card 3: Audio Channel Selector
    local chCard = CreateFrame("Frame", nil, detail)
    chCard:SetPoint("TOPLEFT", otherCard, "BOTTOMLEFT", 0, -10)
    chCard:SetPoint("TOPRIGHT", otherCard, "BOTTOMRIGHT", 0, -10)
    chCard:SetHeight(48)
    chCard.bg = Fill(chCard, "BACKGROUND", C.card); chCard.bg:SetAllPoints()
    chCard.border = Border(chCard, C.hairline, 1, "BORDER", 0)

    local chLabel = Font(chCard, 10.5, C.text, "LEFT")
    chLabel:SetPoint("LEFT", 14, 0); chLabel:SetText("Audio Channel")

    w.channelBtns = {}
    local prevCh
    for i = #(T.AUDIO_CHANNELS or {}), 1, -1 do
        local ch = T.AUDIO_CHANNELS[i]
        local b = AlloyButton(chCard, ch.label, 68, 22, function()
            T.SetAudioChannel(ch.id)
        end, nil, 9.5)
        if prevCh then b:SetPoint("RIGHT", prevCh, "LEFT", -6, 0)
        else b:SetPoint("RIGHT", chCard, "RIGHT", -14, 0) end
        w.channelBtns[ch.id] = b
        prevCh = b
    end

    -- Footer
    local footer = CreateFrame("Frame", nil, w)
    footer:SetPoint("BOTTOMLEFT", 14, 8); footer:SetPoint("BOTTOMRIGHT", -14, 8); footer:SetHeight(18)
    local leftFoot = Font(footer, 9.5, C.dim, "LEFT")
    leftFoot:SetPoint("LEFT", 0, 0); leftFoot:SetText("/toybox - /tb")
    local rightFoot = Font(footer, 9.5, C.muted, "RIGHT")
    rightFoot:SetPoint("RIGHT", 0, 0); rightFoot:SetText("Saved account-wide (ToyboxDB)")

    OnTheme(function()
        w.topStripe:SetColorTexture(unpack(C.accent))
        w.cornerTicks:SetColor(C.accentDim)
        emblem.border:SetColor(C.accentDim)
        verPill.bg:SetColorTexture(unpack(C.accentPill))
        verPill.border:SetColor(C.accentDim)
        sbAccent:SetColorTexture(unpack(C.accentDim))
        hero.stripe:SetColorTexture(unpack(C.accent))
        if w:IsShown() then T.RefreshUI() end
    end)

    T.ResetPosition()
    return w
end

function T.RefreshUI()
    local w = T.window
    if not w or not w:IsShown() then return end
    local jumpsOn = T.db and T.db.jumps and T.db.jumps.enabled == true
    local mountedOn = T.db and T.db.jumps and T.db.jumps.mountedEnabled == true
    local broadcastOn = T.db and T.db.jumps and T.db.jumps.broadcast ~= false
    local otherOn = T.db and T.db.jumps and T.db.jumps.otherPlayers == true
    local active = T.IsJumpsActive()
    local mountedActive = T.IsMountedJumpsActive()
    local broadcastActive = T.IsBroadcastJumpsActive()
    local otherActive = T.IsOtherJumpsActive()
    local selToy = (T.db and T.db.selectedToy) or "nostalgic_jumps"

    for id, tile in pairs(w.toyTiles) do
        tile.selected = (id == selToy)
        local isOn = (id == "nostalgic_jumps") and active or false
        tile.pillText:SetText(isOn and "ON" or "OFF")
        tile.pillText:SetTextColor(unpack(isOn and C.green or C.muted))
        tile.pillBg:SetColorTexture(unpack(isOn and C.greenBg or C.offTrack))
        tile.pillBorder:SetColor(isOn and C.greenBorder or C.offEdge)
        tile.Paint()
    end

    w.jumpsToggle:SetChecked(jumpsOn)
    w.jumpsToggleLabel:SetText(jumpsOn and "ENABLED" or "OFF")
    w.jumpsToggleLabel:SetTextColor(unpack(jumpsOn and C.green or C.dim))

    local s = T.GetSelectedSound()
    w.soundDropdown.text:SetText(s and s.label or "None")

    w.mountedToggle:SetChecked(mountedOn)
    w.mountedToggle:SetDimmed(not jumpsOn)
    w.mountedCard.bg:SetColorTexture(unpack((jumpsOn and mountedOn) and C.card or C.cardDim))
    w.mountedTitle:SetTextColor(unpack(jumpsOn and C.text or C.muted))
    if mountedActive then
        w.mountedStatus:SetText("ENABLED")
        w.mountedStatus:SetTextColor(unpack(C.green))
    elseif mountedOn and not jumpsOn then
        w.mountedStatus:SetText("PAUSED")
        w.mountedStatus:SetTextColor(unpack(C.amber))
    else
        w.mountedStatus:SetText("OFF")
        w.mountedStatus:SetTextColor(unpack(C.dim))
    end
    local ms = T.GetSelectedMountedSound()
    w.mountedDropdown.text:SetText(ms and ms.label or "Coming Soon!")
    w.mountedDropdown.text:SetTextColor(unpack((ms and not ms.placeholder and jumpsOn and mountedOn) and C.text or C.muted))
    if w.mountedDropdown.SetAlpha then
        w.mountedDropdown:SetAlpha((jumpsOn and mountedOn) and 1.0 or 0.65)
    end
    w.mountedPreviewBtn:SetDimmed((not ms) or ms.placeholder == true or not ms.selfFile)

    w.broadcastToggle:SetChecked(broadcastOn)
    w.broadcastToggle:SetDimmed(not jumpsOn)
    w.broadcastCard.bg:SetColorTexture(unpack((jumpsOn and broadcastOn) and C.card or C.cardDim))
    w.broadcastTitle:SetTextColor(unpack(jumpsOn and C.text or C.muted))
    if broadcastActive then
        w.broadcastStatus:SetText("ACTIVE")
        w.broadcastStatus:SetTextColor(unpack(C.green))
    elseif broadcastOn and not jumpsOn then
        w.broadcastStatus:SetText("PAUSED")
        w.broadcastStatus:SetTextColor(unpack(C.amber))
    else
        w.broadcastStatus:SetText("OFF")
        w.broadcastStatus:SetTextColor(unpack(C.dim))
    end

    w.otherToggle:SetChecked(otherOn)
    w.otherToggle:SetDimmed(not jumpsOn)
    w.otherCard.bg:SetColorTexture(unpack((jumpsOn and otherOn) and C.card or C.cardDim))
    w.otherTitle:SetTextColor(unpack(jumpsOn and C.text or C.muted))
    if otherActive then
        w.otherStatus:SetText("ACTIVE")
        w.otherStatus:SetTextColor(unpack(C.green))
    elseif otherOn and not jumpsOn then
        w.otherStatus:SetText("PAUSED")
        w.otherStatus:SetTextColor(unpack(C.amber))
    else
        w.otherStatus:SetText("OFF")
        w.otherStatus:SetTextColor(unpack(C.dim))
    end

    local curCh = T.GetAudioChannel()
    for chId, btn in pairs(w.channelBtns) do
        btn:SetActive(chId == curCh)
    end
end

function T.ShowWindow()
    local w = EnsureWindow()
    w:Show()
    w:Raise()
    T.RefreshTheme()
    T.RefreshUI()
end

function T.ToggleWindow()
    local w = EnsureWindow()
    if w:IsShown() then w:Hide() else T.ShowWindow() end
end
