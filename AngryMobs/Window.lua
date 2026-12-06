local _, A = ...
local Read, Raw, Public, Number = A.Read, A.Raw, A.Public, A.Number
local unpack = unpack or table.unpack
local FONT_PATH = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
local WIDTH, TOP, PAD = 560, 59, 10
local BAR_HEIGHT, LABEL_HEIGHT, ROW_GAP = 16, 14, 2
local CAST_ICON_X, CAST_NAME_X = 415, 432
local RANGE_INSET, RANGE_GAP, RANGE_MAX = 7, 6, 94
local COMPACT_INSET, NORMAL_INSET, LABEL_BAR_GAP = 3, 6, 3
local DEFAULT_ROW, MAX_ROW = 49, 96
local MIN_ROW = ROW_GAP + 2 * COMPACT_INSET + 1 + LABEL_HEIGHT + LABEL_BAR_GAP + BAR_HEIGHT
local WHITE = "Interface\\Buttons\\WHITE8X8"
local ceil, floor, min, max = math.ceil, math.floor, math.min, math.max
local MIN_SCALE, MAX_SCALE = 0.5, 2
local function Clamp(value, low, high, default)
    if not Number(value) then value = default end
    return max(low, min(high, value))
end
local function FitRows(scale, room, rowHeight)
    return max(1, floor((room / scale - TOP - PAD + 0.001) / rowHeight))
end

-- SpaceX / Tesla Roadster Flight Deck theme + live ArchmageX Spec Theme sync.
local DEFAULT_ACCENT = { r = 0.910, g = 0.129, b = 0.153 }
local C = {
    black        = { 0.000, 0.000, 0.000, 1.00 },
    hull         = { 0.028, 0.032, 0.041, 0.96 },
    chrome       = { 0.048, 0.054, 0.068, 1.00 },
    subChrome    = { 0.036, 0.041, 0.052, 0.96 },
    well         = { 0.018, 0.021, 0.028, 0.96 },
    rowEven      = { 0.062, 0.068, 0.082, 0.94 },
    rowOdd       = { 0.046, 0.051, 0.063, 0.94 },
    rowEmpty     = { 0.035, 0.039, 0.048, 0.55 },
    rowHover     = { 0.095, 0.084, 0.100, 0.98 },
    border       = { 0.188, 0.206, 0.244, 0.96 },
    hairline     = { 0.118, 0.130, 0.158, 0.88 },
    divider      = { 0.100, 0.112, 0.138, 0.55 },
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
    offTrack     = { 0.045, 0.050, 0.062, 1.00 },
    offEdge      = { 0.205, 0.220, 0.258, 1.00 },
    thumbOn      = { 0.980, 0.945, 0.945, 1.00 },
    thumbOff     = { 0.560, 0.592, 0.655, 1.00 },
    text         = { 0.945, 0.957, 0.973, 1.00 },
    muted        = { 0.600, 0.635, 0.695, 1.00 },
    dim          = { 0.435, 0.468, 0.525, 1.00 },
    sheen        = { 1.000, 1.000, 1.000, 0.05 },
}

local UI = { C = C }
A.UI = UI
local themeHooks = {}
local function OnTheme(fn)
    if type(fn) == "function" then themeHooks[#themeHooks + 1] = fn end
end
local function SetRGBA(dst, r, g, b, a)
    dst[1], dst[2], dst[3], dst[4] = Clamp(r, 0, 1, 1), Clamp(g, 0, 1, 1), Clamp(b, 0, 1, 1), a or 1
end
local function ReadThemeRGB()
    local hub = _G.ArchmageX
    if hub and type(hub.GetActiveTheme) == "function" then
        local ok, theme = pcall(hub.GetActiveTheme, hub)
        if ok and type(theme) == "table" and Number(theme.r) and Number(theme.g) and Number(theme.b) then
            return theme.r, theme.g, theme.b
        end
    end
    return DEFAULT_ACCENT.r, DEFAULT_ACCENT.g, DEFAULT_ACCENT.b
end
function A:RefreshTheme()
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
    SetRGBA(C.onTrack,      0.018 + r * 0.285, 0.018 + g * 0.285, 0.024 + b * 0.285, 1.00)
    SetRGBA(C.onEdge,       r * 1.06 + 0.04, g * 1.06 + 0.04, b * 1.06 + 0.04, 0.92)
    SetRGBA(C.thumbOn,      0.920 + r * 0.07, 0.920 + g * 0.07, 0.920 + b * 0.07, 1.00)
    SetRGBA(C.rowHover,     0.062 + r * 0.042, 0.068 + g * 0.036, 0.082 + b * 0.040, 0.98)
    SetRGBA(C.btnHover,     0.110 + r * 0.055, 0.116 + g * 0.048, 0.134 + b * 0.050, 1.00)
    for _, fn in ipairs(themeHooks) do pcall(fn) end
end
function A:SyncTheme()
    local hub = _G.ArchmageX
    if not self._themeCb then
        self._themeCb = function() self:RefreshTheme() end
    end
    if hub and type(hub.OnThemeChange) == "function" then
        pcall(hub.OnThemeChange, hub, self._themeCb)
    end
    self:RefreshTheme()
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
    overlay:EnableMouse(false)
    local baseLevel = Read(target.GetFrameLevel, target) or 1
    if overlay.SetFrameLevel then pcall(overlay.SetFrameLevel, overlay, baseLevel + (levelOffset or 6)) end
    local lh, lv, t, i = lenH or 9, lenV or 7, thickness or 1, inset or 2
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

local function Font(parent, size, color, align)
    local px = type(size) == "number" and size or (size == "large" and 12.5 or 10.5)
    local text = parent:CreateFontString(nil, "OVERLAY")
    text:SetFont(FONT_PATH, px, "")
    text:SetTextColor(unpack(color or C.text))
    text:SetJustifyH(align or "LEFT")
    text:SetWordWrap(false)
    if text.SetShadowOffset then text:SetShadowOffset(1, -1) end
    if text.SetShadowColor then text:SetShadowColor(0, 0, 0, 0.85) end
    return text
end
local function Tooltip(owner, title, body)
    if not GameTooltip or (GameTooltip.IsForbidden and GameTooltip:IsForbidden()) then return end
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:SetText(title)
    if body then GameTooltip:AddLine(body, .85, .88, .93, true) end
    GameTooltip:Show()
end
local function HideTooltip(owner)
    if GameTooltip and (not GameTooltip.IsForbidden or not GameTooltip:IsForbidden()) and GameTooltip:GetOwner() == owner then
        GameTooltip:Hide()
    end
end
local function AlloyButton(parent, text, width, height, handler, style)
    local btn = CreateFrame("Button", nil, parent)
    btn:SetSize(width, height or 23)
    local isAccent = style == "accent"
    local bg = UI.Fill(btn, "BACKGROUND", isAccent and C.accentBtn or C.btn)
    bg:SetAllPoints()
    local sheen = UI.Fill(btn, "BORDER", C.sheen)
    sheen:SetPoint("TOPLEFT", btn, "TOPLEFT", 1, -1)
    sheen:SetPoint("TOPRIGHT", btn, "TOPRIGHT", -1, -1)
    sheen:SetHeight(1)
    local border = UI.Border(btn, isAccent and C.accentSoft or C.border, 1, "BORDER", 0)
    local label = Font(btn, 10.5, C.text, "CENTER")
    label:SetPoint("LEFT", btn, "LEFT", 4, 0)
    label:SetPoint("RIGHT", btn, "RIGHT", -4, 0)
    label:SetText(text)
    local hovered = false
    local function Paint()
        if isAccent then
            bg:SetColorTexture(unpack(hovered and C.accentBtnHov or C.accentBtn))
            border:SetColor(hovered and C.accentBright or C.accentSoft)
            label:SetTextColor(1, 1, 1, 1)
        else
            bg:SetColorTexture(unpack(hovered and C.btnHover or C.btn))
            border:SetColor(hovered and C.accentSoft or C.border)
            label:SetTextColor(unpack(C.text))
        end
    end
    function btn:SetAccent(flag) isAccent = not not flag; Paint() end
    function btn:SetText(value) label:SetText(value) end
    btn:SetScript("OnEnter", function() hovered = true; Paint() end)
    btn:SetScript("OnLeave", function() hovered = false; Paint() end)
    btn:SetScript("OnMouseDown", function() bg:SetColorTexture(unpack(isAccent and C.accentBtnDn or C.btnDown)) end)
    btn:SetScript("OnMouseUp", Paint)
    btn:SetScript("OnClick", handler)
    OnTheme(Paint)
    Paint()
    return btn, label
end
local function HeaderIconButton(parent, kind, size, handler, tipTitle, tipBody)
    local s = size or 20
    local btn = CreateFrame("Button", nil, parent)
    btn:SetSize(s, s)
    local bg = UI.Fill(btn, "BACKGROUND", C.btn)
    bg:SetAllPoints()
    local border = UI.Border(btn, C.border, 1, "BORDER", 0)
    local hoverState = false
    local glyphParts, accentParts = {}, {}
    local glyphFS
    if kind == "settings" then
        local function Piece(w, h, ox, oy, accent)
            local tex = UI.Fill(btn, accent and "OVERLAY" or "ARTWORK", accent and C.text or C.muted)
            tex:SetSize(w, h)
            tex:SetPoint("CENTER", btn, "CENTER", ox, oy)
            if accent then accentParts[#accentParts + 1] = tex else glyphParts[#glyphParts + 1] = tex end
        end
        Piece(12, 1, 0,  4, false)
        Piece(12, 1, 0,  0, false)
        Piece(12, 1, 0, -4, false)
        Piece(3,  3, -3,  4, true)
        Piece(3,  3,  2,  0, true)
        Piece(3,  3, -1, -4, true)
    else
        glyphFS = Font(btn, 12, C.text, "CENTER")
        glyphFS:SetPoint("CENTER", btn, "CENTER", 0, 1)
        glyphFS:SetText("x")
    end
    local function Paint(pressed)
        if kind == "close" then
            bg:SetColorTexture(unpack(hoverState and C.closeHover or C.btn))
            border:SetColor(hoverState and C.closeBorder or C.border)
            glyphFS:SetTextColor(unpack(hoverState and { 1, 1, 1, 1 } or C.text))
        else
            bg:SetColorTexture(unpack(pressed and C.btnDown or (hoverState and C.btnHover or C.btn)))
            border:SetColor(hoverState and C.accentBright or C.border)
            for _, tex in ipairs(glyphParts) do tex:SetColorTexture(unpack(hoverState and C.text or C.muted)) end
            for _, tex in ipairs(accentParts) do tex:SetColorTexture(unpack(hoverState and C.accentBright or C.text)) end
        end
    end
    btn:SetScript("OnEnter", function(self)
        hoverState = true; Paint()
        if tipTitle then Tooltip(self, tipTitle, tipBody) end
    end)
    btn:SetScript("OnLeave", function(self)
        hoverState = false; Paint()
        HideTooltip(self)
    end)
    btn:SetScript("OnMouseDown", function() Paint(true) end)
    btn:SetScript("OnMouseUp", function() Paint(false) end)
    btn:SetScript("OnClick", handler)
    OnTheme(Paint)
    return btn
end
local function ToggleSwitch(parent, caption, x, y, width, onClick)
    local btn = CreateFrame("Button", nil, parent)
    btn:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    btn:SetSize(width or 188, 22)
    local track = CreateFrame("Frame", nil, btn)
    track:SetPoint("LEFT", btn, "LEFT", 0, 0)
    track:SetSize(32, 16)
    local trackBg = UI.Fill(track, "BACKGROUND", C.offTrack)
    trackBg:SetAllPoints()
    local trackBorder = UI.Border(track, C.offEdge, 1, "BORDER", 0)
    local thumb = UI.Fill(track, "OVERLAY", C.thumbOff)
    thumb:SetSize(12, 10)
    local label = Font(btn, 10.5, C.text, "LEFT")
    label:SetPoint("LEFT", track, "RIGHT", 8, 0)
    label:SetText(caption)
    local checked, hovered = false, false
    local function Paint()
        thumb:ClearAllPoints()
        if checked then
            trackBg:SetColorTexture(unpack(C.onTrack))
            trackBorder:SetColor(hovered and C.accentBright or C.onEdge)
            thumb:SetColorTexture(unpack(C.thumbOn))
            thumb:SetPoint("RIGHT", track, "RIGHT", -3, 0)
            label:SetTextColor(unpack(C.text))
        else
            trackBg:SetColorTexture(unpack(C.offTrack))
            trackBorder:SetColor(hovered and C.accentSoft or C.offEdge)
            thumb:SetColorTexture(unpack(C.thumbOff))
            thumb:SetPoint("LEFT", track, "LEFT", 3, 0)
            label:SetTextColor(unpack(C.muted))
        end
    end
    function btn:SetChecked(value) checked = not not value; Paint() end
    function btn:GetChecked() return checked end
    btn:SetScript("OnEnter", function() hovered = true; Paint() end)
    btn:SetScript("OnLeave", function() hovered = false; Paint() end)
    btn:SetScript("OnClick", function()
        checked = not checked
        Paint()
        if onClick then onClick(checked) end
    end)
    OnTheme(Paint)
    Paint()
    return btn
end
local function ObsidianEditBox(parent, y, width, maxLetters)
    local edit = CreateFrame("EditBox", nil, parent)
    edit:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -18, y)
    edit:SetSize(width or 72, 22)
    edit:SetAutoFocus(false)
    edit:SetMaxLetters(maxLetters or 8)
    pcall(edit.SetFont, edit, FONT_PATH, 11, "")
    pcall(edit.SetTextColor, edit, unpack(C.text))
    pcall(edit.SetTextInsets, edit, 6, 6, 0, 0)
    local bg = UI.Fill(edit, "BACKGROUND", C.well)
    bg:SetAllPoints()
    local border = UI.Border(edit, C.border, 1, "BORDER", 0)
    local focused = false
    local function Paint() border:SetColor(focused and C.accentBright or C.border) end
    edit._setFocusVisual = function(state) focused = not not state; Paint() end
    edit:SetScript("OnEditFocusGained", function() focused = true; Paint() end)
    OnTheme(Paint)
    return edit
end
local function Section(parent, text, x, y, width)
    local pip = UI.Fill(parent, "ARTWORK", C.accent)
    pip:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y - 3)
    pip:SetSize(3, 10)
    local label = Font(parent, 10, C.accentBright, "LEFT")
    label:SetPoint("TOPLEFT", parent, "TOPLEFT", x + 8, y - 1)
    label:SetText(text)
    local rule = UI.Fill(parent, "ARTWORK", C.hairline)
    rule:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y - 16)
    rule:SetSize(width or 400, 1)
    OnTheme(function()
        pip:SetColorTexture(unpack(C.accent))
        label:SetTextColor(unpack(C.accentBright))
    end)
    return label
end

local labels = {
    normal = "Regular", elite = "Elite", rare = "Rare", rareelite = "Rare Elite",
    worldboss = "Boss", trivial = "Regular", minus = "Regular",
}
local roles = {
    TANK = { atlas = "roleicon-tiny-tank", coords = {0, 18/64, 21/64, 40/64} },
    HEALER = { atlas = "roleicon-tiny-healer", coords = {20/64, 38/64, 0, 19/64} },
    DAMAGER = { atlas = "roleicon-tiny-dps", coords = {20/64, 38/64, 21/64, 40/64} },
}
local ROLE_TEXTURE = "Interface\\LFGFrame\\UI-LFG-ICON-PORTRAITROLES"
local function Bar(parent, width, color, full)
    local bar = CreateFrame("StatusBar", nil, parent)
    bar:SetSize(width, BAR_HEIGHT)
    bar:SetStatusBarTexture(WHITE)
    bar:SetStatusBarColor(unpack(color))
    local text = Font(A:MakeHealthFeedback(parent, bar, width, BAR_HEIGHT, color, full))
    bar.fx.text = text
    text:SetPoint("LEFT", 4, 0)
    text:SetPoint("RIGHT", -4, 0)
    text:SetJustifyH("CENTER")
    return bar, text
end
local function Present(v)
    return not Public(v) or v ~= nil
end
local function DrawName(text, value, fallback)
    if not Present(value) or not pcall(text.SetText, text, value) then text:SetText(fallback) end
end
local function DrawCast(row, item)
    for _, alias in ipairs(item.aliases) do
        local name, display, icon, _, finish = Raw(UnitCastingInfo, alias)
        local mode = "Casting"
        if not Present(name) and not Present(display) then
            name, display, icon, _, finish = Raw(UnitChannelInfo, alias)
            mode = "Channel"
        end
        if Present(name) or Present(display) then
            local value = name
            if Present(display) then value = display end
            local remaining = Number(finish) and max(0, finish / 1000 - GetTime())
            if Public(value) and type(value) == "string" then
                row.cast:SetText(value)
                row.castTime:SetText(remaining and ("%s %.1fs"):format(mode, remaining) or mode)
            else
                DrawName(row.cast, value, mode)
                row.castTime:SetText(remaining and ("%.1fs"):format(remaining) or "")
            end
            row.castIcon:Hide()
            row.castIconBg:Hide()
            if Present(icon) and pcall(row.castIcon.SetTexture, row.castIcon, icon) then
                row.castIcon:Show()
                row.castIconBg:Show()
            end
            return
        end
    end
    row.cast:SetText("—")
    row.castTime:SetText("")
    row.castIcon:Hide()
    row.castIconBg:Hide()
end

local function MakeRow(root, index)
    local f = A:CreateClickableRow(root)
    f:SetWidth(WIDTH - 2 * PAD)
    local bg = UI.Fill(f, "BACKGROUND", index % 2 == 0 and C.rowEven or C.rowOdd, -2)
    bg:SetAllPoints()
    local border = UI.Border(f, C.hairline, 1, "BORDER", 0)
    local row = { frame = f, bg = bg, border = border, index = index, empty = Font(f, 10, C.muted) }
    row.selected = UI.Fill(f, "ARTWORK", C.accentBright, 1)
    row.selected:SetPoint("TOPLEFT", 1, -1)
    row.selected:SetPoint("BOTTOMLEFT", 1, 1)
    row.selected:SetWidth(3)
    row.selected:Hide()
    row.empty:SetPoint("LEFT", 8, 0)
    local content = CreateFrame("Frame", nil, f)
    content:SetAllPoints()
    row.content = content
    row.div1 = UI.Fill(content, "BORDER", C.divider)
    row.div1:SetPoint("TOPLEFT", content, "TOPLEFT", 250, -4)
    row.div1:SetPoint("BOTTOMLEFT", content, "BOTTOMLEFT", 250, 4)
    row.div1:SetWidth(1)
    row.div2 = UI.Fill(content, "BORDER", C.divider)
    row.div2:SetPoint("TOPLEFT", content, "TOPLEFT", 407, -4)
    row.div2:SetPoint("BOTTOMLEFT", content, "BOTTOMLEFT", 407, 4)
    row.div2:SetWidth(1)
    row.name = Font(content, 10.5, C.text)
    row.name:SetWidth(148)
    row.info = Font(content, 9.5, C.accentBright, "RIGHT")
    row.health, row.healthText = Bar(content, 237, {0.68, 0.18, 0.16}, true)
    row.target = Font(content, 10.5, C.text)
    row.roleIcon = content:CreateTexture(nil, "ARTWORK")
    row.roleIcon:SetSize(LABEL_HEIGHT, LABEL_HEIGHT)
    row.roleIcon:Hide()
    row.targetBar, row.targetText = Bar(content, 143, {0.16, 0.52, 0.40})
    row.range = Font(content, 12.5, C.accentBright, "RIGHT")
    row.range:SetWidth(RANGE_MAX)
    row.range:SetJustifyV("MIDDLE")
    local castIconBg = CreateFrame("Frame", nil, content)
    castIconBg:SetSize(14, 14)
    UI.Fill(castIconBg, "BACKGROUND", C.black):SetAllPoints()
    UI.Border(castIconBg, C.border, 1, "BORDER", 0)
    castIconBg:Hide()
    row.castIconBg = castIconBg
    row.castIcon = UI.Snap(castIconBg:CreateTexture(nil, "ARTWORK"))
    row.castIcon:SetSize(12, 12)
    row.castIcon:SetPoint("CENTER", castIconBg, "CENTER", 0, 0)
    row.castIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    row.castIcon:Hide()
    row.cast = Font(content, 10, C.text)
    row.cast:SetWidth(101)
    row.castTime = Font(content, 9.5, C.muted)
    row.castTime:SetWidth(71)
    for _, line in ipairs({row.name, row.info, row.target, row.range, row.cast, row.castTime}) do
        line:SetHeight(LABEL_HEIGHT)
    end
    row.range:SetHeight(LABEL_HEIGHT + 2)
    local function PaintRow()
        if row.hovered then bg:SetColorTexture(unpack(C.rowHover))
        elseif not row.hasItem then bg:SetColorTexture(unpack(C.rowEmpty))
        else bg:SetColorTexture(unpack(index % 2 == 0 and C.rowEven or C.rowOdd)) end
        if row.isSelected then border:SetColor(C.accentSoft)
        elseif row.hovered then border:SetColor(C.accentDim)
        else border:SetColor(C.hairline) end
        row.selected:SetColorTexture(unpack(C.accentBright))
        row.info:SetTextColor(unpack(C.accentBright))
        row.range:SetTextColor(unpack(row.isStale and C.muted or C.accentBright))
    end
    row.PaintRow = PaintRow
    f:SetScript("OnEnter", function() row.hovered = true; PaintRow() end)
    f:SetScript("OnLeave", function() row.hovered = false; PaintRow() end)
    f:SetScript("OnHide", function() row.hovered = false; PaintRow() end)
    OnTheme(PaintRow)
    return row
end
local function Anchor(region, ...)
    region:ClearAllPoints()
    region:SetPoint(...)
end
local function PlaceTargetName(row)
    local indent = row.shownRole and LABEL_HEIGHT + 4 or 0
    Anchor(row.target, "TOPLEFT", 258 + indent, -row.inset)
    row.target:SetWidth(143 - indent)
end
local function LayoutRow(row, index, height)
    if row.height == height then return end
    row.height = height
    local top = min(NORMAL_INSET, COMPACT_INSET + floor((height - MIN_ROW) / 2))
    local bottom = top + 1
    row.inset = top
    row.frame:SetHeight(height - ROW_GAP)
    Anchor(row.frame, "TOPLEFT", PAD, -TOP - (index - 1) * height)
    Anchor(row.name, "TOPLEFT", 7, -top)
    Anchor(row.info, "TOPRIGHT", row.content, "TOPLEFT", 244, -top)
    Anchor(row.health, "BOTTOMLEFT", 7, bottom)
    Anchor(row.roleIcon, "TOPLEFT", 258, -top)
    PlaceTargetName(row)
    Anchor(row.targetBar, "BOTTOMLEFT", 258, bottom)
    Anchor(row.range, "RIGHT", -RANGE_INSET, 0)
    Anchor(row.castIconBg, "BOTTOMLEFT", CAST_ICON_X - 1, bottom + 1)
    Anchor(row.cast, "BOTTOMLEFT", CAST_NAME_X, bottom + 1)
    Anchor(row.castTime, "TOPLEFT", CAST_ICON_X, -top)
end
local function DrawRange(row, value)
    if row.rangeText == value then return end
    row.rangeText = value
    row.range:SetText(value)
    -- The centered label spans both cast lines on compact rows. Keep the
    -- displayed spell name and timer to its left, allowing longer names
    -- whenever the current range label is short.
    local width = Read(row.range.GetUnboundedStringWidth or row.range.GetStringWidth, row.range)
    width = Number(width) and min(RANGE_MAX, ceil(width)) or RANGE_MAX
    local right = WIDTH - 2 * PAD - RANGE_INSET - width - RANGE_GAP
    row.cast:SetWidth(max(1, min(101, right - CAST_NAME_X)))
    row.castTime:SetWidth(max(1, min(71, right - CAST_ICON_X)))
end
local function DrawRole(row, role)
    local icon = roles[role]
    local shown = icon and role or nil
    if row.shownRole == shown then return end
    row.shownRole = shown
    if icon then
        if icon.useAtlas == nil then
            icon.useAtlas = not not Read(C_Texture and C_Texture.GetAtlasInfo, icon.atlas)
        end
        if icon.useAtlas then
            row.roleIcon:SetAtlas(icon.atlas, false)
        else
            row.roleIcon:SetTexture(ROLE_TEXTURE)
            row.roleIcon:SetTexCoord(unpack(icon.coords))
        end
        row.roleIcon:Show()
    else
        row.roleIcon:Hide()
    end
    PlaceTargetName(row)
end

local function DrawRow(row, item, range, selectedGUID)
    row.frame:Show()
    row.frame.angryItem = item
    row.hasItem = item ~= nil
    row.isStale = item ~= nil and item.stale == true
    row.isSelected = item ~= nil and not item.stale and selectedGUID ~= nil and item.guid == selectedGUID
    row.selected:SetShown(row.isSelected)
    if row.PaintRow then row.PaintRow() end
    if not item then
        A:ResetHealthFeedback(row.health)
        A:ResetHealthFeedback(row.targetBar)
        row.content:Hide()
        row.empty:SetText("")
        return
    end
    row.empty:SetText("")
    row.content:Show()
    row.content:SetAlpha(item.stale and 0.72 or 1)
    DrawRole(row, not item.stale and item.targetRole or nil)
    local unit = item.unit
    local level, kind
    if item.stale then
        row.name:SetText(item.name)
        level, kind = item.level, item.classification
    else
        DrawName(row.name, Raw(UnitName, unit), "Unknown enemy")
        level, kind = Read(UnitLevel, unit), Read(UnitClassification, unit)
    end
    local class = labels[kind] or "—"
    local levelText = "—"
    if Number(level) then levelText = level > 0 and tostring(level) or "??" end
    row.info:SetText(class .. "  ·  " .. levelText)
    if item.stale then
        A:PaintHealth(row.health, nil, nil, item.health, item.maxHealth)
        row.target:SetText("—")
        A:PaintHealth(row.targetBar)
        DrawRange(row, "Last seen")
        row.cast:SetText("—")
        row.castTime:SetText("")
        row.castIcon:Hide()
        row.castIconBg:Hide()
        return
    end
    A:PaintHealth(row.health, unit, item.guid, nil, nil, false, item.healthToken)
    DrawName(row.target, item.target and Raw(UnitName, item.target), "—")
    A:PaintHealth(row.targetBar, item.healthTarget or item.target, item.targetGUID, nil, nil, false, item.targetHealthToken)
    DrawRange(row, range)
    DrawCast(row, item)
end

function A:Redraw()
    if not self.frame or not self.frame:IsShown() then return end
    local list, rows = self.list, self.rows
    local screenHeight = UIParent:GetHeight()
    local room = self.db.growUp and min(screenHeight, -self.db.y) or screenHeight
    local height = self.db.rowHeight
    local fit = FitRows(self.frame:GetScale(), room, height)
    local count, visible = #list, min(#list, self.db.maxRows, fit)
    local display = max(visible, min(self.db.minRows, fit))
    self.offset = max(0, min(self.offset, count - visible))
    self.frame:SetHeight(TOP + display * height + PAD)
    local lastSeen, groupTargets, likely = 0, 0, 0
    for _, item in ipairs(list) do
        if item.stale then lastSeen = lastSeen + 1
        elseif item.groupTargetOnly then groupTargets = groupTargets + 1
        elseif item.pullCandidate then likely = likely + 1 end
    end
    local confirmed = count - lastSeen - groupTargets - likely
    local countText = count == 0 and "No confirmed aggro" or confirmed .. " engaged"
    if likely > 0 then
        local text = (likely + groupTargets) .. " likely in pull"
        countText = confirmed > 0 and (countText .. "  ·  " .. text) or text
    elseif groupTargets > 0 then
        local groupText = groupTargets .. (groupTargets == 1 and " group target" or " group targets")
        countText = confirmed > 0 and (countText .. "  ·  " .. groupText) or groupText
    end
    if lastSeen > 0 then countText = countText .. "  ·  " .. lastSeen .. " last seen" end
    if count > visible then
        countText = countText .. ("  ·  %d–%d"):format(self.offset + 1, self.offset + visible)
    end
    self.hasActiveMobs = count > 0
    if self.statusPip then
        self.statusPip:SetColorTexture(unpack(self.hasActiveMobs and C.accentBright or C.dim))
    end
    self.count:SetText(countText)
    local selectedGUID = Read(UnitGUID, "target")
    for i = 1, display do
        local item = i <= visible and list[i + self.offset] or nil
        if not rows[i] then rows[i] = MakeRow(self.frame, i) end
        LayoutRow(rows[i], i, height)
        local range
        if item and not item.stale then
            range = self.rangeCache[item.key]
            if not range then range = self:RangeFor(item.aliases); self.rangeCache[item.key] = range end
        end
        DrawRow(rows[i], item, range, selectedGUID)
    end
    for i = display + 1, #rows do
        if rows[i].frame:IsShown() then
            A:ResetHealthFeedback(rows[i].health)
            A:ResetHealthFeedback(rows[i].targetBar)
            rows[i].frame:Hide()
        end
    end
end
function A:ScrollRows(delta)
    self.offset = self.offset - delta
    self:Redraw()
end

function A:Tick(force)
    local now = GetTime()
    local discovery = force or (now >= self.nextScan and now >= (self.earliestScan or 0))
    local ranging = force or self.spellsDirty or now >= self.nextRange
    if not discovery and not ranging then return end
    if self.spellsDirty then self:RebuildSpellRanges() end
    if ranging then
        self.rangeCache = {}
        self.nextRange = now + self.db.rangeSeconds
    end
    if discovery then
        local current = self:Snapshot(now)
        local order, serial = {}, self.serial
        for _, item in ipairs(current) do
            if not self.order[item.key] then serial = serial + 1 end
            order[item.key] = self.order[item.key] or serial
        end
        table.sort(current, function(a, b) return order[a.key] < order[b.key] end)
        for _, item in ipairs(current) do
            if item.stale then self.rangeCache[item.key] = nil end
        end
        -- Forget rows that left so a later pull starts at the bottom again.
        for key in pairs(self.rangeCache) do if not order[key] then self.rangeCache[key] = nil end end
        self.list, self.order, self.serial = current, order, serial
        self.nextScan, self.earliestScan = now + 0.4, now + 0.12
    end
    self:Redraw()
end

local function Position()
    local frame, db = A.frame, A.db
    local scale = frame:GetScale()
    frame:ClearAllPoints()
    -- Saved offsets are in UIParent units; SetPoint offsets are in frame units.
    local point = db.growUp and "BOTTOMLEFT" or "TOPLEFT"
    frame:SetPoint(point, UIParent, "TOPLEFT", db.x / scale, db.y / scale)
end
local function SavePosition(bottom)
    local frame = A.frame
    local left = frame:GetLeft()
    local edge
    if bottom then edge = frame:GetBottom() else edge = frame:GetTop() end
    if not Number(left) or not Number(edge) then return end
    local scale = frame:GetScale()
    A.db.x = left * scale - (UIParent:GetLeft() or 0)
    A.db.y = edge * scale - (UIParent:GetTop() or UIParent:GetHeight())
    return true
end
local function DisplayHeight()
    if A.frame and A.frame:IsShown() then return A.frame:GetHeight() * A.frame:GetScale() end
    local scale, height = A.db.scale, A.db.rowHeight
    local rows = min(A.db.minRows, FitRows(scale, UIParent:GetHeight(), height))
    return (TOP + rows * height + PAD) * scale
end
function A:SetGrowUpward(up)
    if self.db.growUp == up then return end
    self.resize = nil
    if not (self.frame and self.frame:IsShown() and SavePosition(up)) then
        -- The alternate anchor describes the opposite edge of the same window.
        self.db.y = self.db.y + (up and -1 or 1) * DisplayHeight()
    end
    self.db.growUp = up
    if self.frame then
        Position()
        self:Redraw()
    end
end
local function Cursor()
    local x, y = GetCursorPosition()
    local scale = UIParent:GetEffectiveScale()
    if Number(x) and Number(y) and Number(scale) and scale > 0 then return x / scale, y / scale end
end
function A:ApplyScale(scale)
    self.db.scale = scale
    if not self.frame then return end
    self.frame:SetScale(scale)
    Position()
    self:Redraw()
end
function A:StartResize()
    if self.db.locked or self.moving then return end
    local x, y = Cursor()
    if not x then return end
    SavePosition(self.db.growUp)
    local height = self.frame:GetHeight()
    local scale = self.frame:GetScale()
    -- Keep the anchor in place while dragging, including on smaller screens.
    local roomX = UIParent:GetWidth() - self.db.x
    local roomY = self.db.growUp and -self.db.y or (UIParent:GetHeight() + self.db.y)
    local limit = min(MAX_SCALE, roomX / WIDTH, roomY / height)
    self.resize = { x = x, y = y, height = height, scale = scale, limit = max(scale, limit) }
end
function A:UpdateResize()
    local drag = self.resize
    if not drag then return end
    local x, y = Cursor()
    if not x then return end
    -- Project mouse movement onto the starting diagonal and apply one scale to
    -- the entire frame. Dragging sideways or vertically cannot stretch an axis.
    -- With the bottom anchored, the grip moves horizontally as scale changes.
    local height = self.db.growUp and 0 or drag.height
    local change = ((x - drag.x) * WIDTH + (drag.y - y) * height) / (WIDTH * WIDTH + height * height)
    local scale = Clamp(drag.scale + change, MIN_SCALE, drag.limit, drag.scale)
    if math.abs(scale - self.frame:GetScale()) >= 0.001 then self:ApplyScale(scale) end
end
function A:CreateWindow()
    if self.frame then return end
    local f = CreateFrame("Frame", "AngryMobsFrame", UIParent)
    self.frame, self.rows, self.offset = f, {}, 0
    self.list, self.order, self.rangeCache, self.serial = {}, {}, {}, 0
    self.nextScan, self.nextRange = 0, 0
    f:Hide()
    f:SetSize(WIDTH, TOP + self.db.rowHeight + PAD)
    f:SetScale(self.db.scale)
    f:SetFrameStrata("MEDIUM")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:EnableMouseWheel(true)

    -- Seamless flat matte forged obsidian hull + dual 1px frame + SpaceX crown.
    f.bg = UI.Fill(f, "BACKGROUND", C.hull, -8)
    f.bg:SetAllPoints()
    f.outerBorder = UI.Border(f, C.black, 1, "BORDER", 0)
    f.innerBorder = UI.Border(f, C.border, 1, "BORDER", 1)
    f.topStripe = UI.Fill(f, "ARTWORK", C.accent, 2)
    f.topStripe:SetPoint("TOPLEFT", f, "TOPLEFT", 2, -2)
    f.topStripe:SetPoint("TOPRIGHT", f, "TOPRIGHT", -2, -2)
    f.topStripe:SetHeight(2)
    f.cornerTicks = UI.CornerTicks(f, C.accentDim, 9, 7, 1, 2, 6)
    Position()

    -- Draggable Flight Deck console header.
    local header = CreateFrame("Frame", nil, f)
    header:SetPoint("TOPLEFT", f, "TOPLEFT", 2, -4)
    header:SetPoint("TOPRIGHT", f, "TOPRIGHT", -2, -4)
    header:SetHeight(32)
    header.bg = UI.Fill(header, "BACKGROUND", C.chrome, -4)
    header.bg:SetAllPoints()
    header.divider = UI.Fill(header, "BORDER", C.hairline)
    header.divider:SetPoint("BOTTOMLEFT", header, "BOTTOMLEFT", 0, 0)
    header.divider:SetPoint("BOTTOMRIGHT", header, "BOTTOMRIGHT", 0, 0)
    header.divider:SetHeight(1)
    header:EnableMouse(true)
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart", function()
        if not self.db.locked and not self.resize then f:StartMoving(); self.moving = true end
    end)
    local function FinishDrag()
        if not self.moving then return end
        self.moving = false
        f:StopMovingOrSizing()
        SavePosition(self.db.growUp)
        Position()
    end
    header:SetScript("OnDragStop", FinishDrag)

    local emblem = UI.Fill(header, "ARTWORK", C.accent)
    emblem:SetPoint("LEFT", header, "LEFT", 10, 0)
    emblem:SetSize(3, 14)
    local title = Font(header, 12, C.text)
    title:SetPoint("LEFT", emblem, "RIGHT", 7, 0)
    title:SetText("ANGRYMOBS")
    local statusPip = UI.Fill(header, "ARTWORK", C.dim)
    statusPip:SetPoint("LEFT", title, "RIGHT", 12, 0)
    statusPip:SetSize(5, 5)
    self.statusPip = statusPip
    self.count = Font(header, 10, C.muted)
    self.count:SetPoint("LEFT", statusPip, "RIGHT", 7, 0)

    local close = HeaderIconButton(header, "close", 20, function() self:SetShown(false) end,
        "Hide AngryMobs", "Hide the engaged enemy window.")
    close:SetPoint("RIGHT", header, "RIGHT", -8, 0)
    local opts = HeaderIconButton(header, "settings", 20, function() self:ToggleOptions() end,
        "AngryMobs Settings", "Open layout and health bar options.")
    opts:SetPoint("RIGHT", close, "LEFT", -5, 0)
    self.closeButton, self.settingsButton = close, opts

    -- Sub-header telemetry strip for columns + subtle divider registration ticks.
    local colBand = CreateFrame("Frame", nil, f)
    colBand:SetPoint("TOPLEFT", f, "TOPLEFT", 2, -36)
    colBand:SetPoint("TOPRIGHT", f, "TOPRIGHT", -2, -36)
    colBand:SetHeight(21)
    colBand.bg = UI.Fill(colBand, "BACKGROUND", C.subChrome, -4)
    colBand.bg:SetAllPoints()
    colBand.divider = UI.Fill(colBand, "BORDER", C.hairline)
    colBand.divider:SetPoint("BOTTOMLEFT", colBand, "BOTTOMLEFT", 0, 0)
    colBand.divider:SetPoint("BOTTOMRIGHT", colBand, "BOTTOMRIGHT", 0, 0)
    colBand.divider:SetHeight(1)
    for _, tickX in ipairs({ 258, 415 }) do
        local tick = UI.Fill(colBand, "ARTWORK", C.hairline)
        tick:SetPoint("TOPLEFT", colBand, "TOPLEFT", tickX, -6)
        tick:SetSize(1, 9)
    end
    local columns = {
        { "ENEMY", 17 }, { "CURRENT TARGET", 268 }, { "CAST / RANGE", 425 },
    }
    for _, column in ipairs(columns) do
        local text = Font(f, 9, C.muted)
        text:SetPoint("TOPLEFT", f, "TOPLEFT", column[2], -42)
        text:SetText(column[1])
    end

    -- Pure procedural bottom-right diagonal scale grip.
    local grip = CreateFrame("Button", nil, f)
    self.grip = grip
    grip:SetSize(14, 14)
    grip:SetPoint("BOTTOMRIGHT", -2, 2)
    grip:SetFrameLevel(f:GetFrameLevel() + 7)
    local gripDots = {}
    for col = 0, 2 do
        for rowIdx = 0, col do
            local dot = UI.Fill(grip, "OVERLAY", C.muted)
            dot:SetSize(2, 2)
            dot:SetPoint("BOTTOMRIGHT", grip, "BOTTOMRIGHT", -2 - (2 - col) * 3, 2 + rowIdx * 3)
            gripDots[#gripDots + 1] = dot
        end
    end
    local gripHover = false
    local function PaintGrip()
        local col = gripHover and C.accentBright or C.muted
        for _, dot in ipairs(gripDots) do dot:SetColorTexture(unpack(col)) end
    end
    grip:SetScript("OnEnter", function() gripHover = true; PaintGrip() end)
    grip:SetScript("OnLeave", function() gripHover = false; PaintGrip() end)
    grip:RegisterForDrag("LeftButton")
    grip:SetScript("OnDragStart", function() self:StartResize() end)
    grip:SetScript("OnDragStop", function() self:UpdateResize(); self.resize = nil end)
    grip:SetScript("OnHide", function() self.resize = nil end)
    if self.db.locked then grip:Hide() end

    OnTheme(function()
        f.topStripe:SetColorTexture(unpack(C.accent))
        f.cornerTicks:SetColor(C.accentDim)
        emblem:SetColorTexture(unpack(C.accent))
        statusPip:SetColorTexture(unpack(self.hasActiveMobs and C.accentBright or C.dim))
        PaintGrip()
    end)

    f:SetScript("OnMouseWheel", function(_, delta)
        self:ScrollRows(delta)
    end)
    f:SetScript("OnUpdate", function()
        if self.resize then self:UpdateResize() end
        self:Tick()
        self:TickHealthFeedback(GetTime())
    end)
    f:SetScript("OnShow", function()
        self:RefreshTheme()
        self:SeedNameplates()
        self:RebuildRoster()
        self:Tick(true)
    end)
    f:SetScript("OnHide", function()
        self:ClearLocator()
        self:ResetAllHealthFeedback()
        self.resize = nil
        FinishDrag()
        self.list, self.order, self.rangeCache, self.serial, self.offset = {}, {}, {}, 0, 0
        self:ClearTrackingMemory()
    end)
end

function A:ApplyVisibility(shown)
    if shown then self:CreateWindow(); self.frame:Show()
    elseif self.frame then self.frame:Hide() end
end
function A:SetShown(shown)
    if not self.db.autoCombat then self.db.shown = shown end
    self:ApplyVisibility(shown)
end
function A:ToggleWindow()
    self:SetShown(not (self.frame and self.frame:IsShown()))
end
function A:RefreshVisibility(inCombat)
    if type(inCombat) == "boolean" then self.inCombat = inCombat end
    if not self.db then return end
    if self.db.autoCombat then self:ApplyVisibility(self.inCombat == true or self.groupAuto == true)
    else
        self.groupAuto = nil
        self:ApplyVisibility(self.db.shown)
    end
end
function A:UpdateGroupAuto(now)
    if not self.db or not self.db.autoCombat or self.inCombat or (#self.roster < 2 and not self.groupAuto) then return end
    if now < (self.nextGroupAuto or 0) then return end
    self.nextGroupAuto = now + .4
    local active = self:GroupHasCombat()
    if active and not self.groupAuto then
        active = false
        for _, item in ipairs(self:Snapshot(now)) do
            if not item.stale then active = true; break end
        end
    end
    if active ~= (self.groupAuto == true) then
        self.groupAuto = active or nil
        self:RefreshVisibility()
    end
end
function A:SetLocked(locked)
    self.db.locked = locked
    if self.grip then
        if locked then self.grip:Hide() else self.grip:Show() end
    end
end
function A:ResetPosition()
    self.db.x, self.db.y = 25, -215
    if self.db.growUp then self.db.y = self.db.y - DisplayHeight() end
    if self.frame then Position(); self:Redraw() end
end

function A:InitSettings()
    local db = AngryMobsDB
    if type(db) ~= "table" then db = {}; AngryMobsDB = db end
    db.minRows = floor(Clamp(db.minRows, 0, 16, 3))
    db.maxRows = floor(Clamp(db.maxRows, max(1, db.minRows), 16, 10))
    db.rangeSeconds = Clamp(db.rangeSeconds, 0.1, 10, 0.5)
    db.rowHeight = floor(Clamp(db.rowHeight, MIN_ROW, MAX_ROW, DEFAULT_ROW) + 0.5)
    db.scale = Clamp(db.scale, MIN_SCALE, MAX_SCALE, 1)
    db.x = Clamp(db.x, -10000, 10000, 25)
    db.y = Clamp(db.y, -10000, 10000, -215)
    db.shown = db.shown == true
    db.locked = db.locked == true
    db.autoCombat = db.autoCombat == true
    db.growUp = db.growUp == true
    db.barChanges = db.barChanges ~= false
    db.healPreview = db.healPreview ~= false
    db.shields = db.shields ~= false
    db.changeHold = Clamp(db.changeHold, 0, 5, 1.5)
    db.progressiveChunks = db.progressiveChunks == true
    db.chunkMultiplier = Clamp(db.chunkMultiplier, 0.1, 10, 3)
    self.db = db
end

function A:ToggleOptions(force)
    if self.options and self.options:IsShown() and not force then self.options:Hide(); return end
    if not self.options then
        local f = CreateFrame("Frame", "AngryMobsOptions", UIParent)
        self.options = f
        f:SetSize(436, 456)
        f:SetPoint("CENTER")
        f:SetFrameStrata("DIALOG")
        f:SetClampedToScreen(true)
        f:EnableMouse(true)
        f:SetMovable(true)
        if UISpecialFrames then UISpecialFrames[#UISpecialFrames + 1] = f:GetName() end

        f.bg = UI.Fill(f, "BACKGROUND", C.hull, -8)
        f.bg:SetAllPoints()
        f.outerBorder = UI.Border(f, C.black, 1, "BORDER", 0)
        f.innerBorder = UI.Border(f, C.border, 1, "BORDER", 1)
        f.topStripe = UI.Fill(f, "ARTWORK", C.accent, 2)
        f.topStripe:SetPoint("TOPLEFT", f, "TOPLEFT", 2, -2)
        f.topStripe:SetPoint("TOPRIGHT", f, "TOPRIGHT", -2, -2)
        f.topStripe:SetHeight(2)
        f.cornerTicks = UI.CornerTicks(f, C.accentDim, 10, 8, 1, 3, 6)

        local headerBg = UI.Fill(f, "BACKGROUND", C.chrome, -4)
        headerBg:SetPoint("TOPLEFT", f, "TOPLEFT", 2, -4)
        headerBg:SetPoint("TOPRIGHT", f, "TOPRIGHT", -2, -4)
        headerBg:SetHeight(36)
        local headerRule = UI.Fill(f, "BORDER", C.hairline)
        headerRule:SetPoint("TOPLEFT", f, "TOPLEFT", 2, -40)
        headerRule:SetPoint("TOPRIGHT", f, "TOPRIGHT", -2, -40)
        headerRule:SetHeight(1)
        local drag = CreateFrame("Frame", nil, f)
        drag:SetPoint("TOPLEFT", 0, 0)
        drag:SetPoint("TOPRIGHT", -36, 0)
        drag:SetHeight(40)
        drag:EnableMouse(true)
        drag:RegisterForDrag("LeftButton")
        drag:SetScript("OnDragStart", function() f:StartMoving() end)
        drag:SetScript("OnDragStop", function() f:StopMovingOrSizing() end)

        local emblem = CreateFrame("Frame", nil, f)
        emblem:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -9)
        emblem:SetSize(26, 26)
        UI.Fill(emblem, "BACKGROUND", C.black):SetAllPoints(emblem)
        emblem.border = UI.Border(emblem, C.accentDim, 1, "BORDER", 0)
        local emblemTex = emblem:CreateTexture(nil, "ARTWORK")
        emblemTex:SetPoint("TOPLEFT", emblem, "TOPLEFT", 1, -1)
        emblemTex:SetPoint("BOTTOMRIGHT", emblem, "BOTTOMRIGHT", -1, 1)
        emblemTex:SetTexture("Interface\\AddOns\\AngryMobs\\Icon")
        if emblemTex.SetTexCoord then emblemTex:SetTexCoord(0.03, 0.97, 0.03, 0.97) end
        f.headerIcon = emblem
        local title = Font(f, 12.5, C.text)
        title:SetPoint("TOPLEFT", f, "TOPLEFT", 46, -14)
        title:SetText("ANGRYMOBS SETTINGS")
        local ver = Font(f, 10, C.muted)
        ver:SetPoint("LEFT", title, "RIGHT", 10, -1)
        ver:SetText("v" .. self.version)
        local close = HeaderIconButton(f, "close", 22, function() f:Hide() end)
        close:SetPoint("TOPRIGHT", -10, -10)

        OnTheme(function()
            f.topStripe:SetColorTexture(unpack(C.accent))
            f.cornerTicks:SetColor(C.accentDim)
            emblem.border:SetColor(C.accentDim)
        end)

        local edits = {}
        local function Sync()
            for key, box in pairs(edits) do box:SetText(tostring(self.db[key])) end
            f.lockBtn:SetText(self.db.locked and "Layout Locked" or "Lock Position & Size")
            f.lockBtn:SetAccent(self.db.locked == true)
            f.autoCombat:SetChecked(self.db.autoCombat)
            f.growUp:SetChecked(self.db.growUp)
            f.barChanges:SetChecked(self.db.barChanges)
            f.progressiveChunks:SetChecked(self.db.progressiveChunks)
            f.healPreview:SetChecked(self.db.healPreview)
            f.shields:SetChecked(self.db.shields)
        end
        local function Edit(label, key, y, sanitize, labelX)
            local text = Font(f, 10.5, C.muted)
            text:SetPoint("TOPLEFT", labelX or 18, y - 5)
            text:SetText(label)
            local box = ObsidianEditBox(f, y, 72, 8)
            edits[key] = box
            box:SetScript("OnEnterPressed", function(b) b:ClearFocus() end)
            box:SetScript("OnEscapePressed", function(b) b:SetText(tostring(self.db[key])); b:ClearFocus() end)
            box:SetScript("OnEditFocusLost", function(b)
                if b._setFocusVisual then b._setFocusVisual(false) end
                local value = tonumber(b:GetText())
                if Number(value) then
                    self.db[key] = sanitize(value)
                    if self.frame and self.frame:IsShown() then self:Tick(true) end
                end
                Sync()
            end)
        end

        Section(f, "DISPLAY & LAYOUT", 18, -50, 400)
        Edit("Minimum Rows (0–16)", "minRows", -78, function(v)
            v = floor(Clamp(v, 0, 16, 3))
            self.db.maxRows = max(self.db.maxRows, v)
            return v
        end)
        Edit("Maximum Visible Rows (1–16)", "maxRows", -108, function(v)
            v = floor(Clamp(v, 1, 16, 10))
            self.db.minRows = min(self.db.minRows, v)
            return v
        end)
        Edit("Range Refresh (0.1–10 sec)", "rangeSeconds", -138, function(v) return Clamp(v, 0.1, 10, 0.5) end)
        Edit(("Row Height (%d–%d)"):format(MIN_ROW, MAX_ROW), "rowHeight", -168,
            function(v) return floor(Clamp(v, MIN_ROW, MAX_ROW, DEFAULT_ROW) + 0.5) end)

        f.autoCombat = ToggleSwitch(f, "Auto Show in Combat", 18, -198, 188, function(checked)
            self.db.autoCombat = checked
            self:RefreshVisibility()
        end)
        f.growUp = ToggleSwitch(f, "Grow Upward", 228, -198, 188, function(checked) self:SetGrowUpward(checked) end)

        Section(f, "HEALTH BAR EFFECTS", 18, -232, 400)
        local function Effect(key)
            return function(checked)
                self.db[key] = checked
                if key == "barChanges" or key == "progressiveChunks" then self:ResetAllHealthFeedback() end
                self:Redraw()
            end
        end
        f.barChanges = ToggleSwitch(f, "Animate Recent Changes", 18, -260, 188, Effect("barChanges"))
        f.healPreview = ToggleSwitch(f, "Incoming Heal Preview", 228, -260, 188, Effect("healPreview"))
        f.shields = ToggleSwitch(f, "Shield Overlay and Text", 18, -292, 188, Effect("shields"))
        Edit("Hold (0–5 sec)", "changeHold", -292, function(v) return floor(Clamp(v, 0, 5, 1.5) * 10 + .5) / 10 end, 228)
        f.progressiveChunks = ToggleSwitch(f, "Progressive Chunking", 18, -324, 188, Effect("progressiveChunks"))
        Edit("Multiplier (×0.1–10)", "chunkMultiplier", -324,
            function(v) return floor(Clamp(v, 0.1, 10, 3) * 10 + .5) / 10 end, 228)

        local lockBtn, lockText = AlloyButton(f, "Lock Position & Size", 146, 24, function() self:SetLocked(not self.db.locked); Sync() end)
        f.lockBtn, f.lockText = lockBtn, lockText
        lockBtn:SetPoint("TOPLEFT", 18, -376)
        local reset = AlloyButton(f, "Reset Position", 120, 24, function() self:ResetPosition() end)
        reset:SetPoint("LEFT", lockBtn, "RIGHT", 8, 0)
        local resetSize = AlloyButton(f, "Reset Size", 118, 24, function() self:ApplyScale(1) end)
        resetSize:SetPoint("LEFT", reset, "RIGHT", 8, 0)

        local note = Font(f, 9.5, C.dim)
        note:SetPoint("BOTTOMLEFT", 18, 16)
        note:SetText("Enemy nameplates improve coverage. Scroll for more rows.")
        f:SetScript("OnShow", function()
            self:RefreshTheme()
            Sync()
        end)
        f:Hide()
    end
    self.options:Show()
end
