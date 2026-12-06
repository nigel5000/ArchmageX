local _, C = ...
local panel, selected
local unpack = unpack or table.unpack
local fontPath = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
local DEFAULT_ACCENT = { r = 0.910, g = 0.129, b = 0.153 }
local COLORS = {
    black = { 0, 0, 0, 1 },
    hull = { 0.025, 0.029, 0.037, 0.98 },
    chrome = { 0.043, 0.048, 0.060, 1 },
    card = { 0.050, 0.056, 0.070, 0.96 },
    cardAlt = { 0.041, 0.046, 0.058, 0.96 },
    well = { 0.017, 0.020, 0.026, 0.99 },
    border = { 0.165, 0.182, 0.218, 0.95 },
    hairline = { 0.105, 0.116, 0.142, 0.88 },
    btn = { 0.068, 0.075, 0.092, 1 },
    btnHov = { 0.128, 0.116, 0.136, 1 },
    btnDn = { 0.048, 0.053, 0.066, 1 },
    closeHov = { 0.720, 0.110, 0.140, 1 },
    closeBorder = { 1.000, 0.320, 0.350, 1 },
    accent = { 0.910, 0.129, 0.153, 1 },
    accentBright = { 1.000, 0.294, 0.318, 1 },
    accentSoft = { 0.786, 0.146, 0.165, 0.92 },
    accentDim = { 0.546, 0.095, 0.115, 0.82 },
    accentPill = { 0.165, 0.051, 0.063, 1 },
    accentBtn = { 0.235, 0.063, 0.078, 1 },
    accentBtnHov = { 0.365, 0.090, 0.110, 1 },
    accentBtnDn = { 0.157, 0.043, 0.055, 1 },
    text = { 0.945, 0.957, 0.973, 1 },
    btnText = { 0.860, 0.890, 0.930, 1 },
    muted = { 0.565, 0.605, 0.665, 1 },
    sheen = { 1, 1, 1, 0.04 },
}
local themeHooks, syncedTheme = {}, false
local function OnTheme(fn) themeHooks[#themeHooks + 1] = fn end
local function RefreshTheme()
    local r, g, b = DEFAULT_ACCENT.r, DEFAULT_ACCENT.g, DEFAULT_ACCENT.b
    local hub = _G.ArchmageX
    if hub and type(hub.GetActiveTheme) == "function" then
        local ok, t = pcall(hub.GetActiveTheme, hub)
        if ok and type(t) == "table" and C.Number and C.Number(t.r) and C.Number(t.g) and C.Number(t.b) then
            r, g, b = t.r, t.g, t.b
        elseif ok and type(t) == "table" and type(t.r) == "number" and type(t.g) == "number" and type(t.b) == "number" then
            r, g, b = t.r, t.g, t.b
        end
    end
    local br, bg, bb = math.min(1, r * 1.12 + 0.16), math.min(1, g * 1.12 + 0.16), math.min(1, b * 1.12 + 0.16)
    COLORS.accent[1], COLORS.accent[2], COLORS.accent[3] = r, g, b
    COLORS.accentBright[1], COLORS.accentBright[2], COLORS.accentBright[3] = br, bg, bb
    COLORS.accentSoft[1], COLORS.accentSoft[2], COLORS.accentSoft[3] = r * 0.84 + 0.04, g * 0.84 + 0.04, b * 0.84 + 0.04
    COLORS.accentDim[1], COLORS.accentDim[2], COLORS.accentDim[3] = r * 0.60, g * 0.60, b * 0.60
    COLORS.accentPill[1], COLORS.accentPill[2], COLORS.accentPill[3] = 0.030 + r * 0.155, 0.030 + g * 0.155, 0.040 + b * 0.155
    COLORS.accentBtn[1], COLORS.accentBtn[2], COLORS.accentBtn[3] = 0.030 + r * 0.225, 0.030 + g * 0.225, 0.040 + b * 0.225
    COLORS.accentBtnHov[1], COLORS.accentBtnHov[2], COLORS.accentBtnHov[3] = 0.040 + r * 0.355, 0.040 + g * 0.355, 0.050 + b * 0.355
    COLORS.accentBtnDn[1], COLORS.accentBtnDn[2], COLORS.accentBtnDn[3] = 0.020 + r * 0.150, 0.020 + g * 0.150, 0.030 + b * 0.150
    COLORS.btnHov[1], COLORS.btnHov[2], COLORS.btnHov[3] = 0.075 + r * 0.055, 0.082 + g * 0.048, 0.098 + b * 0.050
    for _, fn in ipairs(themeHooks) do pcall(fn) end
end
local function SyncTheme()
    local hub = _G.ArchmageX
    if not syncedTheme and hub and type(hub.OnThemeChange) == "function" then
        syncedTheme = true
        pcall(hub.OnThemeChange, hub, RefreshTheme)
    end
    RefreshTheme()
end
local function Fill(parent, layer, color, sub)
    local t = parent:CreateTexture(nil, layer or "BACKGROUND", nil, sub)
    if t.SetSnapToPixelGrid then t:SetSnapToPixelGrid(true) end
    if t.SetTexelSnappingBias then t:SetTexelSnappingBias(0) end
    if t.SetColorTexture then t:SetColorTexture(unpack(color)) end
    return t
end
local function Border(target, color, layer, inset, sub)
    local i = inset or 0
    local top = Fill(target, layer or "BORDER", color, sub)
    if not top.SetHeight then
        return { SetColor = function() end }
    end
    local bottom = Fill(target, layer or "BORDER", color, sub)
    local left = Fill(target, layer or "BORDER", color, sub)
    local right = Fill(target, layer or "BORDER", color, sub)
    top:SetPoint("TOPLEFT", i, -i); top:SetPoint("TOPRIGHT", -i, -i); top:SetHeight(1)
    bottom:SetPoint("BOTTOMLEFT", i, i); bottom:SetPoint("BOTTOMRIGHT", -i, i); bottom:SetHeight(1)
    left:SetPoint("TOPLEFT", i, -i - 1); left:SetPoint("BOTTOMLEFT", i, i + 1); left:SetWidth(1)
    right:SetPoint("TOPRIGHT", -i, -i - 1); right:SetPoint("BOTTOMRIGHT", -i, i + 1); right:SetWidth(1)
    local edges = { top = top, bottom = bottom, left = left, right = right }
    function edges:SetColor(col)
        local r, g, b, a = unpack(col)
        top:SetColorTexture(r, g, b, a); bottom:SetColorTexture(r, g, b, a)
        left:SetColorTexture(r, g, b, a); right:SetColorTexture(r, g, b, a)
    end
    return edges
end
local function CornerTicks(frame)
    local overlay = CreateFrame("Frame", nil, frame); overlay:SetAllPoints(frame)
    if overlay.EnableMouse then overlay:EnableMouse(false) end
    if overlay.SetFrameLevel and frame.GetFrameLevel then
        local lvl = frame:GetFrameLevel()
        if type(lvl) == "number" then overlay:SetFrameLevel(lvl + 10) end
    end
    local parts = {}
    for _, pt in ipairs({ { "TOPLEFT", 2, -2 }, { "TOPRIGHT", -2, -2 }, { "BOTTOMLEFT", 2, 2 }, { "BOTTOMRIGHT", -2, 2 } }) do
        local h = Fill(overlay, "OVERLAY", COLORS.accentDim); h:SetPoint(pt[1], overlay, pt[1], pt[2], pt[3]); h:SetSize(7, 1)
        local v = Fill(overlay, "OVERLAY", COLORS.accentDim); v:SetPoint(pt[1], overlay, pt[1], pt[2], pt[3]); v:SetSize(1, 5)
        parts[#parts + 1] = h; parts[#parts + 1] = v
    end
    overlay.textures = parts
    function overlay:Paint()
        local r, g, b, a = unpack(COLORS.accentDim)
        for _, t in ipairs(parts) do t:SetColorTexture(r, g, b, a) end
    end
    return overlay
end
C.UI = { C = COLORS, Fill = Fill, Border = Border, CornerTicks = CornerTicks, OnTheme = OnTheme, SyncTheme = SyncTheme }

local function Label(parent, text, x, y, size, color)
    local label = parent:CreateFontString(nil, "OVERLAY")
    label:SetFont(fontPath, size or 11, "")
    if label.SetShadowOffset then label:SetShadowOffset(1, -1) end
    if label.SetShadowColor then label:SetShadowColor(0, 0, 0, 0.85) end
    label:SetPoint("TOPLEFT", x, y)
    label:SetTextColor(unpack(color or COLORS.text))
    label:SetText(text)
    return label
end
local function Button(parent, text, x, y, width, action, style)
    local b = CreateFrame("Button", nil, parent)
    b:SetPoint("TOPLEFT", x, y)
    b:SetSize(width, 22)
    b.uiStyle = style or "default"
    b.text = text
    b.bg = Fill(b, "BACKGROUND", COLORS.btn); b.bg:SetAllPoints(b)
    b.border = Border(b, COLORS.hairline, "BORDER", 0)
    local sheen = Fill(b, "BORDER", COLORS.sheen, 1)
    if sheen.SetHeight then sheen:SetPoint("TOPLEFT", 1, -1); sheen:SetPoint("TOPRIGHT", -1, -1); sheen:SetHeight(1) end
    b.label = b:CreateFontString(nil, "OVERLAY")
    b.label:SetFont(fontPath, 10, "")
    if b.label.SetShadowOffset then b.label:SetShadowOffset(1, -1) end
    b.label:SetPoint("CENTER"); b.label:SetJustifyH("CENTER"); b.label:SetText(text)
    local function Paint()
        local hov, dn = b.hovered == true, b.pressed == true
        if b.uiStyle == "close" then
            b.bg:SetColorTexture(unpack(dn and COLORS.btnDn or (hov and COLORS.closeHov or COLORS.btn)))
            b.border:SetColor(hov and COLORS.closeBorder or COLORS.hairline)
            b.label:SetTextColor(unpack(hov and { 1, 1, 1, 1 } or COLORS.btnText))
        elseif b.uiStyle == "accent" then
            b.bg:SetColorTexture(unpack(dn and COLORS.accentBtnDn or (hov and COLORS.accentBtnHov or COLORS.accentBtn)))
            b.border:SetColor(hov and COLORS.accentBright or COLORS.accentSoft)
            b.label:SetTextColor(1, 1, 1, 1)
        else
            b.bg:SetColorTexture(unpack(dn and COLORS.btnDn or (hov and COLORS.btnHov or COLORS.btn)))
            b.border:SetColor(hov and COLORS.accentDim or COLORS.hairline)
            b.label:SetTextColor(unpack(hov and COLORS.text or COLORS.btnText))
        end
    end
    b:SetScript("OnEnter", function() b.hovered = true; Paint() end)
    b:SetScript("OnLeave", function() b.hovered = false; b.pressed = false; Paint() end)
    b:SetScript("OnMouseDown", function() b.pressed = true; Paint() end)
    b:SetScript("OnMouseUp", function() b.pressed = false; Paint() end)
    b:SetScript("OnClick", action)
    OnTheme(Paint); Paint()
    return b
end
local function CheckBox(parent, labelText, x, y, onClick)
    local box = CreateFrame("CheckButton", nil, parent)
    box:SetSize(16, 16)
    box:SetPoint("TOPLEFT", x, y)
    box.bg = Fill(box, "BACKGROUND", COLORS.well); box.bg:SetAllPoints(box)
    box.border = Border(box, COLORS.border, "BORDER", 0)
    local fill = Fill(box, "OVERLAY", COLORS.accentBright)
    if fill.SetPoint then fill:SetPoint("TOPLEFT", 3, -3); fill:SetPoint("BOTTOMRIGHT", -3, 3) end
    fill:Hide()
    box.fill = fill
    local lbl = Label(parent, labelText, x + 24, y - 2, 11, COLORS.text)
    box.label = lbl
    local origSetChecked = box.SetChecked
    box.SetChecked = function(self, checked)
        if origSetChecked then origSetChecked(self, checked) end
        fill:SetShown(checked == true)
    end
    local function Paint()
        fill:SetColorTexture(unpack(COLORS.accentBright))
        box.border:SetColor(box.hovered and COLORS.accentBright or COLORS.border)
    end
    box:SetScript("OnEnter", function() box.hovered = true; Paint() end)
    box:SetScript("OnLeave", function() box.hovered = false; Paint() end)
    box:SetScript("OnClick", function(self)
        local checked = self:GetChecked() == true
        fill:SetShown(checked)
        onClick(self, checked)
    end)
    OnTheme(Paint); Paint()
    return box
end
local function ClassName(class)
    return (LOCALIZED_CLASS_NAMES_MALE or {})[class] or (class:sub(1, 1) .. class:sub(2):lower())
end
local function Draw()
    local class = C.classes[selected]
    panel.class:SetText(ClassName(class))
    panel.prompt:SetChecked(C.db.prompt)
    local items = C.items[class]
    panel.empty:SetShown(#items == 0)
    for i, row in ipairs(panel.rows) do
        local item = items[i]
        row:SetShown(item ~= nil)
        if item then
            row.item, row.class = item, class
            row.name:SetText(C.Read(C_Item and C_Item.GetItemNameByID, item[1]) or item[2])
            row.icon:SetTexture(C.Read(C_Item and C_Item.GetItemIconByID or GetItemIcon, item[1]) or 134400)
            row.edit:SetText(tostring(C.Target(class, item)))
        end
    end
    panel:SetHeight(168 + math.max(1, #items) * 30)
end
local function CommitFocus()
    for _, row in ipairs(panel.rows) do
        if row.edit:HasFocus() then row.edit:ClearFocus() end
    end
end
local function Cycle(delta)
    CommitFocus()
    selected = (selected - 1 + delta) % #C.classes + 1
    Draw()
end
local function CreatePanel()
    SyncTheme()
    panel = CreateFrame("Frame", "ReagentCaddySettings", UIParent)
    panel:Hide()
    panel:SetWidth(352)
    panel:SetPoint("CENTER")
    panel:SetFrameStrata("DIALOG")
    panel:SetClampedToScreen(true)
    panel:SetMovable(true)
    panel:EnableMouse(true)
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart", function(self) self:StartMoving() end)
    panel:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    panel.bg = Fill(panel, "BACKGROUND", COLORS.hull, 0); panel.bg:SetAllPoints(panel)
    panel.outerBorder = Border(panel, COLORS.black, "BORDER", 0, 0)
    panel.innerBorder = Border(panel, COLORS.border, "BORDER", 1, 1)
    panel.topStripe = Fill(panel, "OVERLAY", COLORS.accent)
    if panel.topStripe.SetHeight then
        panel.topStripe:SetPoint("TOPLEFT", 2, -2); panel.topStripe:SetPoint("TOPRIGHT", -2, -2); panel.topStripe:SetHeight(2)
    end
    panel.cornerTicks = CornerTicks(panel)
    local hdr = Fill(panel, "BACKGROUND", COLORS.chrome, 1)
    if hdr.SetHeight then hdr:SetPoint("TOPLEFT", 2, -4); hdr:SetPoint("TOPRIGHT", -2, -4); hdr:SetHeight(36) end
    local hdrLine = Fill(panel, "BORDER", COLORS.hairline, 2)
    if hdrLine.SetHeight then hdrLine:SetPoint("TOPLEFT", 2, -40); hdrLine:SetPoint("TOPRIGHT", -2, -40); hdrLine:SetHeight(1) end
    local emblem = CreateFrame("Frame", nil, panel)
    emblem:SetPoint("TOPLEFT", 12, -9); emblem:SetSize(26, 26)
    Fill(emblem, "BACKGROUND", COLORS.black):SetAllPoints(emblem)
    emblem.border = Border(emblem, COLORS.accentDim, "BORDER", 0)
    local emblemTex = emblem:CreateTexture(nil, "ARTWORK")
    emblemTex:SetPoint("TOPLEFT", emblem, "TOPLEFT", 1, -1); emblemTex:SetPoint("BOTTOMRIGHT", emblem, "BOTTOMRIGHT", -1, 1)
    emblemTex:SetTexture("Interface\\AddOns\\ReagentCaddy\\Icon")
    if emblemTex.SetTexCoord then emblemTex:SetTexCoord(0.03, 0.97, 0.03, 0.97) end
    panel.headerIcon = emblem
    Label(panel, "REAGENT CADDY", 46, -14, 13.5, COLORS.text)
    local close = Button(panel, "X", 316, -11, 24, function() panel:Hide() end, "close")
    close:SetPoint("TOPRIGHT", -12, -11)
    OnTheme(function()
        panel.topStripe:SetColorTexture(unpack(COLORS.accent))
        panel.cornerTicks:Paint()
        emblem.border:SetColor(COLORS.accentDim)
    end)
    panel.prompt = CheckBox(panel, "Offer to restock at vendors", 16, -54, function(self)
        C.db.prompt = not not self:GetChecked()
        C.SettingsChanged()
    end)
    Button(panel, "<", 16, -86, 26, function() Cycle(-1) end)
    panel.class = Label(panel, "", 48, -91, 12, COLORS.text)
    panel.class:SetWidth(104)
    Button(panel, ">", 156, -86, 26, function() Cycle(1) end)
    Label(panel, "Bag target (0 = skip)", 210, -91, 10, COLORS.muted)
    panel.empty = Label(panel, "This class has no vendor spell reagents.", 16, -134, 11, COLORS.muted)
    panel.rows = {}
    local maxRows = 0
    for _, items in pairs(C.items) do maxRows = math.max(maxRows, #items) end
    for i = 1, maxRows do
        local row = CreateFrame("Frame", nil, panel)
        row:SetPoint("TOPLEFT", 16, -124 - (i - 1) * 30)
        row:SetSize(320, 27)
        Fill(row, "BACKGROUND", i % 2 == 0 and COLORS.cardAlt or COLORS.card):SetAllPoints(row)
        Border(row, COLORS.hairline, "BORDER", 0)
        row.icon = row:CreateTexture(nil, "ARTWORK")
        row.icon:SetSize(20, 20)
        row.icon:SetPoint("LEFT", 5, 0)
        row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        row.name = Label(row, "", 32, -7, 11, COLORS.text)
        local well = CreateFrame("Frame", nil, row)
        well:SetSize(52, 22); well:SetPoint("RIGHT", -4, 0)
        Fill(well, "BACKGROUND", COLORS.well):SetAllPoints(well)
        local wellBorder = Border(well, COLORS.hairline, "BORDER", 0)
        row.edit = CreateFrame("EditBox", nil, well)
        row.edit:SetPoint("TOPLEFT", 4, -1); row.edit:SetPoint("BOTTOMRIGHT", -4, 1)
        row.edit:SetFont(fontPath, 11, ""); row.edit:SetTextColor(unpack(COLORS.text)); row.edit:SetJustifyH("CENTER")
        row.edit:SetAutoFocus(false); row.edit:SetNumeric(true); row.edit:SetMaxLetters(3)
        local function PaintWell() wellBorder:SetColor(row.edit.hasFocus and COLORS.accentBright or COLORS.hairline) end
        row.edit:SetScript("OnEditFocusGained", function() row.edit.hasFocus = true; PaintWell() end)
        row.edit:SetScript("OnEditFocusLost", function(self)
            row.edit.hasFocus = false; PaintWell()
            if not row.item then return end
            local value = tonumber(self:GetText())
            if value ~= C.Target(row.class, row.item) and C.SetTarget(row.class, row.item[1], value) then C.SettingsChanged() end
            self:SetText(tostring(C.Target(row.class, row.item)))
        end)
        row.edit:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
        row.edit:SetScript("OnEscapePressed", function(self)
            self:SetText(tostring(C.Target(row.class, row.item)))
            self:ClearFocus()
        end)
        OnTheme(PaintWell)
        panel.rows[i] = row
    end
    panel:SetScript("OnHide", CommitFocus)
    if UISpecialFrames then table.insert(UISpecialFrames, "ReagentCaddySettings") end
end
function C.OpenSettings()
    if not C.db then return end
    if not panel then CreatePanel() else CommitFocus() end
    selected = 1
    for i, class in ipairs(C.classes) do if class == C.class then selected = i end end
    Draw()
    panel:Show()
    panel:Raise()
end
