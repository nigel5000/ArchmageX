local addon, M = ...
local window, registered
local unpack = unpack or table.unpack
local fontPath = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
local DEFAULT_ACCENT = { r = 0.910, g = 0.129, b = 0.153 }
local C = {
    black = { 0, 0, 0, 1 },
    hull = { 0.025, 0.029, 0.037, 0.98 },
    chrome = { 0.043, 0.048, 0.060, 1 },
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
    thumbScroll = { 0.820, 0.165, 0.192, 0.70 },
    thumbScrollH = { 1.000, 0.294, 0.318, 0.95 },
}
local themeHooks, syncedTheme = {}, false
local function OnTheme(fn) themeHooks[#themeHooks + 1] = fn end
local function RefreshTheme()
    local r, g, b = DEFAULT_ACCENT.r, DEFAULT_ACCENT.g, DEFAULT_ACCENT.b
    local hub = _G.ArchmageX
    if hub and type(hub.GetActiveTheme) == "function" then
        local ok, t = pcall(hub.GetActiveTheme, hub)
        if ok and type(t) == "table" and type(t.r) == "number" and type(t.g) == "number" and type(t.b) == "number" then
            r, g, b = t.r, t.g, t.b
        end
    end
    local br, bg, bb = math.min(1, r * 1.12 + 0.16), math.min(1, g * 1.12 + 0.16), math.min(1, b * 1.12 + 0.16)
    C.accent[1], C.accent[2], C.accent[3] = r, g, b
    C.accentBright[1], C.accentBright[2], C.accentBright[3] = br, bg, bb
    C.accentSoft[1], C.accentSoft[2], C.accentSoft[3] = r * 0.84 + 0.04, g * 0.84 + 0.04, b * 0.84 + 0.04
    C.accentDim[1], C.accentDim[2], C.accentDim[3] = r * 0.60, g * 0.60, b * 0.60
    C.accentPill[1], C.accentPill[2], C.accentPill[3] = 0.030 + r * 0.155, 0.030 + g * 0.155, 0.040 + b * 0.155
    C.accentBtn[1], C.accentBtn[2], C.accentBtn[3] = 0.030 + r * 0.225, 0.030 + g * 0.225, 0.040 + b * 0.225
    C.accentBtnHov[1], C.accentBtnHov[2], C.accentBtnHov[3] = 0.040 + r * 0.355, 0.040 + g * 0.355, 0.050 + b * 0.355
    C.accentBtnDn[1], C.accentBtnDn[2], C.accentBtnDn[3] = 0.020 + r * 0.150, 0.020 + g * 0.150, 0.030 + b * 0.150
    C.btnHov[1], C.btnHov[2], C.btnHov[3] = 0.075 + r * 0.055, 0.082 + g * 0.048, 0.098 + b * 0.050
    C.thumbScroll[1], C.thumbScroll[2], C.thumbScroll[3] = math.min(1, r * 0.85 + 0.05), math.min(1, g * 0.85 + 0.05), math.min(1, b * 0.85 + 0.05)
    C.thumbScrollH[1], C.thumbScrollH[2], C.thumbScrollH[3] = br, bg, bb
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
    t:SetColorTexture(unpack(color))
    return t
end
local function Border(target, color, layer, inset, sub)
    local i = inset or 0
    local edges = {
        top = Fill(target, layer or "BORDER", color, sub),
        bottom = Fill(target, layer or "BORDER", color, sub),
        left = Fill(target, layer or "BORDER", color, sub),
        right = Fill(target, layer or "BORDER", color, sub),
    }
    edges.top:SetPoint("TOPLEFT", i, -i); edges.top:SetPoint("TOPRIGHT", -i, -i); edges.top:SetHeight(1)
    edges.bottom:SetPoint("BOTTOMLEFT", i, i); edges.bottom:SetPoint("BOTTOMRIGHT", -i, i); edges.bottom:SetHeight(1)
    edges.left:SetPoint("TOPLEFT", i, -i - 1); edges.left:SetPoint("BOTTOMLEFT", i, i + 1); edges.left:SetWidth(1)
    edges.right:SetPoint("TOPRIGHT", -i, -i - 1); edges.right:SetPoint("BOTTOMRIGHT", -i, i + 1); edges.right:SetWidth(1)
    function edges:SetColor(col)
        local r, g, b, a = unpack(col)
        edges.top:SetColorTexture(r, g, b, a); edges.bottom:SetColorTexture(r, g, b, a)
        edges.left:SetColorTexture(r, g, b, a); edges.right:SetColorTexture(r, g, b, a)
    end
    return edges
end
local function Level(target, base, offset)
    if target and target.SetFrameLevel then
        local root = type(base) == "number" and base or (base and base.GetFrameLevel and base:GetFrameLevel()) or 1
        target:SetFrameLevel(root + (offset or 0))
    end
end
local function CornerTicks(frame)
    local overlay = CreateFrame("Frame", nil, frame); overlay:SetAllPoints(frame)
    if overlay.EnableMouse then overlay:EnableMouse(false) end
    Level(overlay, frame, 10)
    local parts = {}
    for _, pt in ipairs({ { "TOPLEFT", 2, -2 }, { "TOPRIGHT", -2, -2 }, { "BOTTOMLEFT", 2, 2 }, { "BOTTOMRIGHT", -2, 2 } }) do
        local h = Fill(overlay, "OVERLAY", C.accentDim); h:SetPoint(pt[1], overlay, pt[1], pt[2], pt[3]); h:SetSize(7, 1)
        local v = Fill(overlay, "OVERLAY", C.accentDim); v:SetPoint(pt[1], overlay, pt[1], pt[2], pt[3]); v:SetSize(1, 5)
        parts[#parts + 1] = h; parts[#parts + 1] = v
    end
    overlay.textures = parts
    function overlay:Paint()
        local r, g, b, a = unpack(C.accentDim)
        for _, t in ipairs(parts) do t:SetColorTexture(r, g, b, a) end
    end
    return overlay
end
local function Font(parent, size, text, color)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetFont(fontPath, size, "")
    if fs.SetShadowOffset then fs:SetShadowOffset(1, -1) end
    if fs.SetShadowColor then fs:SetShadowColor(0, 0, 0, 0.85) end
    fs:SetTextColor(unpack(color or C.text))
    fs:SetText(text or "")
    return fs
end

local function AddonList()
    local lines = {}
    if C_AddOns then
        for i = 1, C_AddOns.GetNumAddOns() do
            if C_AddOns.IsAddOnLoaded(i) then
                local name = C_AddOns.GetAddOnInfo(i)
                if name and not name:match("^Blizzard_") then
                    local version = C_AddOns.GetAddOnMetadata(i, "Version")
                    lines[#lines + 1] = name .. "  " .. (version or "(version unavailable)")
                end
            end
        end
    end
    table.sort(lines)
    return #lines > 0 and table.concat(lines, "\n") or "(none listed)"
end

local function Timestamp(seconds)
    return seconds > 0 and date("!%Y-%m-%d %H:%M:%S UTC", seconds) or "Unknown"
end

local function BuildReport()
    local entries, evicted, build = M.GetLog()
    local report = {
        "ArchmageX Error Collector " .. M.version,
        "Generated " .. Timestamp(time()),
        "Client " .. build .. " | ArchmageX " .. (ArchmageX and ArchmageX.version or "not loaded"),
        "Capture " .. (M.IsEnabled() and "on" or "paused") .. " | Lua handler " .. M.GetHandlerStatus(),
        ("%d distinct entries retained | %d older entries evicted"):format(#entries, evicted),
        "",
    }
    if #entries == 0 then report[#report + 1] = "No errors captured yet.\n" end
    for i, entry in ipairs(entries) do
        report[#report + 1] = ("%d. [%s] %d occurrence(s), %d in combat | Client %s"):format(
            i, entry.kind, entry.count, entry.combat, entry.build)
        report[#report + 1] = "First " .. Timestamp(entry.first) .. " | Last " .. Timestamp(entry.last)
        report[#report + 1] = entry.message
        if entry.stack then
            report[#report + 1] = "Stack from first occurrence:\n" .. entry.stack
        elseif entry.kind == "Lua error" then
            report[#report + 1] = "Stack unavailable"
        end
        report[#report + 1] = ""
    end
    report[#report + 1] = "Addons loaded at export (folder and version)"
    report[#report + 1] = AddonList()
    return table.concat(report, "\n"), #entries
end

local function Refresh(frame)
    frame.edit:ClearFocus()
    local report, count = BuildReport()
    frame.report = report
    local lines = 1
    for _ in report:gmatch("\n") do lines = lines + 1 end
    frame.edit:SetHeight(math.max(frame.scroll:GetHeight() or 320, lines * 14 + 24))
    frame.edit:SetText(report)
    frame.edit:SetCursorPosition(0)
    if frame.scroll.SetVerticalScroll then frame.scroll:SetVerticalScroll(0) end
    if frame.scrollbar then frame.scrollbar:SetValue(0) end
    if frame.SyncScroll then frame.SyncScroll() end
    frame.status:SetText(("%d captured | Use Select Text, then Ctrl+C"):format(count))
end

local function Button(parent, label, width, handler, style)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(width, 22); b.uiStyle = style or "default"
    b.bg = Fill(b, "BACKGROUND", C.btn); b.bg:SetAllPoints(b)
    b.border = Border(b, C.hairline, "BORDER", 0)
    local sheen = Fill(b, "BORDER", C.sheen, 1)
    sheen:SetPoint("TOPLEFT", 1, -1); sheen:SetPoint("TOPRIGHT", -1, -1); sheen:SetHeight(1)
    b.label = Font(b, 10, label, C.btnText)
    b.label:SetPoint("CENTER"); b.label:SetJustifyH("CENTER")
    local function Paint()
        local hov, dn = b.hovered == true, b.pressed == true
        if b.uiStyle == "close" then
            b.bg:SetColorTexture(unpack(dn and C.btnDn or (hov and C.closeHov or C.btn)))
            b.border:SetColor(hov and C.closeBorder or C.hairline)
            b.label:SetTextColor(unpack(hov and { 1, 1, 1, 1 } or C.btnText))
        elseif b.uiStyle == "accent" then
            b.bg:SetColorTexture(unpack(dn and C.accentBtnDn or (hov and C.accentBtnHov or C.accentBtn)))
            b.border:SetColor(hov and C.accentBright or C.accentSoft)
            b.label:SetTextColor(1, 1, 1, 1)
        else
            b.bg:SetColorTexture(unpack(dn and C.btnDn or (hov and C.btnHov or C.btn)))
            b.border:SetColor(hov and C.accentDim or C.hairline)
            b.label:SetTextColor(unpack(hov and C.text or C.btnText))
        end
    end
    b:SetScript("OnEnter", function() b.hovered = true; Paint() end)
    b:SetScript("OnLeave", function() b.hovered = false; b.pressed = false; Paint() end)
    b:SetScript("OnMouseDown", function() b.pressed = true; Paint() end)
    b:SetScript("OnMouseUp", function() b.pressed = false; Paint() end)
    b:SetScript("OnClick", handler)
    OnTheme(Paint); Paint()
    return b
end

local function CreateWindow()
    SyncTheme()
    local frame = CreateFrame("Frame", "ErrorCollectorWindow", UIParent)
    frame:Hide()
    local width = math.min(760, UIParent:GetWidth() - 48)
    local height = math.min(480, UIParent:GetHeight() - 48)
    frame:SetSize(width, height)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("DIALOG")
    Level(frame, 100, 0)
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame.bg = Fill(frame, "BACKGROUND", C.hull, 0); frame.bg:SetAllPoints(frame)
    frame.outerBorder = Border(frame, C.black, "BORDER", 0, 0)
    frame.innerBorder = Border(frame, C.border, "BORDER", 1, 1)
    frame.topStripe = Fill(frame, "OVERLAY", C.accent)
    frame.topStripe:SetPoint("TOPLEFT", 2, -2); frame.topStripe:SetPoint("TOPRIGHT", -2, -2); frame.topStripe:SetHeight(2)
    frame.cornerTicks = CornerTicks(frame)
    local hdr = Fill(frame, "BACKGROUND", C.chrome, 1)
    hdr:SetPoint("TOPLEFT", 2, -4); hdr:SetPoint("TOPRIGHT", -2, -4); hdr:SetHeight(38)
    local hdrLine = Fill(frame, "BORDER", C.hairline, 2)
    hdrLine:SetPoint("TOPLEFT", 2, -42); hdrLine:SetPoint("TOPRIGHT", -2, -42); hdrLine:SetHeight(1)
    local emblem = CreateFrame("Frame", nil, frame)
    emblem:SetPoint("TOPLEFT", 12, -10); emblem:SetSize(26, 26)
    Fill(emblem, "BACKGROUND", C.black):SetAllPoints(emblem)
    emblem.border = Border(emblem, C.accentDim, "BORDER", 0)
    local emblemTex = emblem:CreateTexture(nil, "ARTWORK")
    emblemTex:SetPoint("TOPLEFT", emblem, "TOPLEFT", 1, -1); emblemTex:SetPoint("BOTTOMRIGHT", emblem, "BOTTOMRIGHT", -1, 1)
    emblemTex:SetTexture("Interface\\AddOns\\ErrorCollector\\Icon")
    if emblemTex.SetTexCoord then emblemTex:SetTexCoord(0.03, 0.97, 0.03, 0.97) end
    frame.headerIcon = emblem
    local ftr = Fill(frame, "BACKGROUND", C.chrome, 1)
    ftr:SetPoint("BOTTOMLEFT", 2, 2); ftr:SetPoint("BOTTOMRIGHT", -2, 2); ftr:SetHeight(44)
    local ftrLine = Fill(frame, "BORDER", C.hairline, 2)
    ftrLine:SetPoint("BOTTOMLEFT", 2, 46); ftrLine:SetPoint("BOTTOMRIGHT", -2, 46); ftrLine:SetHeight(1)

    local header = CreateFrame("Frame", nil, frame)
    header:SetPoint("TOPLEFT"); header:SetPoint("TOPRIGHT", -48, 0); header:SetHeight(40)
    header:EnableMouse(true); header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart", function() frame:StartMoving() end)
    header:SetScript("OnDragStop", function() frame:StopMovingOrSizing() end)
    local title = Font(header, 14, "ERROR COLLECTOR", C.text)
    title:SetPoint("TOPLEFT", 46, -15)
    local pill = CreateFrame("Frame", nil, frame)
    pill:SetSize(48, 18); pill:SetPoint("LEFT", title, "RIGHT", 10, 0)
    pill.bg = Fill(pill, "BACKGROUND", C.accentPill); pill.bg:SetAllPoints(pill)
    pill.border = Border(pill, C.accentDim, "BORDER", 0)
    local vtext = Font(pill, 10, "v" .. M.version, C.accentBright)
    vtext:SetPoint("CENTER"); vtext:SetJustifyH("CENTER")
    OnTheme(function()
        frame.topStripe:SetColorTexture(unpack(C.accent))
        frame.cornerTicks:Paint()
        emblem.border:SetColor(C.accentDim)
        pill.bg:SetColorTexture(unpack(C.accentPill))
        pill.border:SetColor(C.accentDim)
        vtext:SetTextColor(unpack(C.accentBright))
    end)

    Button(frame, "X", 24, function() frame:Hide() end, "close"):SetPoint("TOPRIGHT", -12, -11)

    local codeWell = CreateFrame("Frame", nil, frame)
    codeWell:SetPoint("TOPLEFT", 16, -54)
    codeWell:SetPoint("BOTTOMRIGHT", -16, 54)
    Level(codeWell, frame, 1)
    codeWell.bg = Fill(codeWell, "BACKGROUND", C.well); codeWell.bg:SetAllPoints(codeWell)
    codeWell.outer = Border(codeWell, C.black, "BORDER", 0)
    codeWell.border = Border(codeWell, C.border, "ARTWORK", 1)
    codeWell:EnableMouse(true)

    local scroll = CreateFrame("ScrollFrame", nil, codeWell)
    scroll:SetPoint("TOPLEFT", codeWell, "TOPLEFT", 6, -6)
    scroll:SetPoint("BOTTOMRIGHT", codeWell, "BOTTOMRIGHT", -18, 6)
    Level(scroll, codeWell, 2)
    if scroll.SetClipsChildren then scroll:SetClipsChildren(true) end
    scroll:EnableMouse(true)
    frame.codeWell, frame.scroll = codeWell, scroll

    local scrollRange = 0
    local sb = CreateFrame("Slider", nil, codeWell)
    sb:SetSize(8, height - 120); sb:SetOrientation("VERTICAL")
    sb:SetPoint("TOPRIGHT", codeWell, "TOPRIGHT", -5, -6)
    sb:SetPoint("BOTTOMRIGHT", codeWell, "BOTTOMRIGHT", -5, 6)
    Level(sb, codeWell, 4)
    sb.bg = Fill(sb, "BACKGROUND", C.well); sb.bg:SetAllPoints(sb)
    sb.border = Border(sb, C.hairline, "BORDER", 0)
    local thumb = Fill(sb, "OVERLAY", C.thumbScroll); thumb:SetSize(6, 36)
    sb:SetThumbTexture(thumb); sb.thumb = thumb
    sb:SetMinMaxValues(0, 0); sb:SetValueStep(1)
    if sb.SetObeyStepOnDrag then sb:SetObeyStepOnDrag(true) end
    sb:SetValue(0); sb:EnableMouse(true)
    sb:SetScript("OnValueChanged", function(_, val)
        if scroll.SetVerticalScroll then scroll:SetVerticalScroll(val) end
    end)
    local function PaintBar()
        thumb:SetColorTexture(unpack(sb.hovered and C.thumbScrollH or C.thumbScroll))
        sb.border:SetColor(sb.hovered and C.border or C.hairline)
    end
    sb:SetScript("OnEnter", function() sb.hovered = true; PaintBar() end)
    sb:SetScript("OnLeave", function() sb.hovered = false; PaintBar() end)
    OnTheme(PaintBar); PaintBar()
    frame.scrollbar = sb

    local edit = CreateFrame("EditBox", nil, scroll)
    frame.edit = edit
    Level(edit, scroll, 1)
    edit:SetFont(fontPath, 11, "")
    edit:SetTextColor(unpack(C.text))
    edit:SetWidth(width - 66)
    edit:SetHeight(math.max(240, height - 120))
    edit:SetMultiLine(true)
    edit:SetAutoFocus(false)
    edit:SetMaxLetters(0)

    local function PaintWell()
        codeWell.border:SetColor(edit.hasFocus and C.accentBright or C.border)
    end
    OnTheme(PaintWell)

    local function SyncScroll()
        local viewH = (scroll.GetHeight and scroll:GetHeight()) or 320
        local editH = (edit.GetHeight and edit:GetHeight()) or 320
        scrollRange = math.max(0, editH - viewH)
        sb:SetMinMaxValues(0, scrollRange)
        sb:SetValue(math.min(sb:GetValue(), scrollRange))
        local ratio = math.max(0.10, math.min(0.85, viewH / math.max(1, editH)))
        local barLen = (sb.GetHeight and sb:GetHeight()) or viewH
        thumb:SetHeight(math.max(26, math.floor(barLen * ratio)))
        sb:SetShown(scrollRange > 1)
    end
    frame.SyncScroll = SyncScroll

    local function Wheel(_, delta)
        sb:SetValue(math.max(0, math.min(scrollRange, sb:GetValue() - delta * 44)))
    end
    for _, target in ipairs({ codeWell, scroll, sb }) do
        target:EnableMouseWheel(true); target:SetScript("OnMouseWheel", Wheel)
    end
    codeWell:SetScript("OnMouseDown", function() edit:SetFocus() end)
    scroll:SetScript("OnMouseDown", function() edit:SetFocus() end)

    edit:SetScript("OnEditFocusGained", function(self) self.hasFocus = true; PaintWell() end)
    edit:SetScript("OnEditFocusLost", function(self) self.hasFocus = false; PaintWell() end)
    edit:SetScript("OnEscapePressed", function() frame:Hide() end)
    edit:SetScript("OnTextChanged", function(self, userInput)
        if userInput and frame.report then self:SetText(frame.report) end
        SyncScroll()
    end)
    scroll:SetScrollChild(edit)

    frame.status = Font(frame, 10, "", C.muted)
    frame.status:SetPoint("BOTTOMLEFT", 16, 17)
    local selectText = Button(frame, "Select Text", 96, function()
        edit:SetFocus()
        edit:HighlightText()
    end, "accent")
    selectText:SetPoint("BOTTOMRIGHT", -16, 12)
    local refresh = Button(frame, "Refresh", 72, function() Refresh(frame) end)
    refresh:SetPoint("RIGHT", selectText, "LEFT", -6, 0)
    local clearBtn = Button(frame, "Clear Log", 80, function()
        M.Clear()
        Refresh(frame)
    end)
    clearBtn:SetPoint("RIGHT", refresh, "LEFT", -6, 0)
    local noticesBtn
    local function SyncNoticesLabel()
        if noticesBtn and noticesBtn.label then
            noticesBtn.label:SetText("Notices: " .. (M.ShowsNotices() and "On" or "Off"))
        end
    end
    noticesBtn = Button(frame, "Notices: On", 94, function()
        M.SetShowNotices(not M.ShowsNotices())
        SyncNoticesLabel()
    end)
    noticesBtn:SetPoint("RIGHT", clearBtn, "LEFT", -6, 0)
    frame.noticesBtn = noticesBtn
    frame.SyncNoticesLabel = SyncNoticesLabel
    SyncNoticesLabel()
    frame:SetScript("OnHide", function() edit:ClearFocus() end)
    if UISpecialFrames then table.insert(UISpecialFrames, "ErrorCollectorWindow") end
    return frame
end

local function Open()
    window = window or CreateWindow()
    if window.SyncNoticesLabel then window.SyncNoticesLabel() end
    window:Show()
    Refresh(window)
end

SLASH_ERRORCOLLECTOR1 = "/amxerrors"
SlashCmdList.ERRORCOLLECTOR = function(text)
    local command = (text or ""):lower():match("^%s*(.-)%s*$")
    if command == "" then Open(); return end
    if command == "on" or command == "off" then
        M.SetEnabled(command == "on")
        if ArchmageX and ArchmageX.RefreshList then ArchmageX:RefreshList() end
    elseif command ~= "status" then
        print("|cffffc240Error Collector:|r Use /amxerrors on, /amxerrors off, or /amxerrors status.")
        return
    end
    print("|cffffc240Error Collector:|r Capture is " .. (M.IsEnabled() and "on." or "off."))
end

local function Register()
    SyncTheme()
    if registered or not ArchmageX or type(ArchmageX.Register) ~= "function" then return end
    registered = ArchmageX:Register(addon, {
        title = "Error Collector",
        version = M.version,
        alias = "errors",
        core = true,
        icon = "Interface\\AddOns\\ErrorCollector\\Icon",
        description = "Capture Lua errors and blocked addon actions with quiet chat notices. Open to copy a report or toggle chat notices. Use /amxerrors on or off to change capture.",
        open = Open,
        settings = Open,
    })
end

local registry = CreateFrame("Frame")
registry:RegisterEvent("ADDON_LOADED")
registry:SetScript("OnEvent", function(self, _, name)
    if name == addon or name == "ArchmageX" then
        Register()
        if registered then self:UnregisterEvent("ADDON_LOADED") end
    end
end)
