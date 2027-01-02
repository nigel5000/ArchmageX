-- Paladin HUD vertical display frame: top active Seal bay + bottom stacking cooldown well.
local _, _AMX = ...
local P = _AMX and _AMX.Module and _AMX.Module("PaladinHUD") or _AMX
local unpack = unpack or table.unpack
local FONT_PATH = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"

local ICON_SIZE = 38
local HERO_ICON_SIZE = 68
local HERO_POD_SPAN = 76
local HERO_TUCK = 2
local OUTER_PAD = 4
local SUB_GAP = 2
local SLOT_GAP = 4
local MAX_POOL = 10

local FOCUS_PLACEHOLDER_ICON = "Interface\\Icons\\Spell_Holy_RighteousFury"
local POD_BORDER_THICKNESS = 2
local POD_OUTER_BLACK = 1
local SEAL_ICON_INSET = 1.25
local SEAL_CORNER_CAP = 4.3
local MITER_K = math.sqrt(2) - 1

local POD_COLORS = {
    gold      = { 0.94, 0.78, 0.30, 1.00 },
    grey      = { 0.56, 0.60, 0.67, 1.00 },
    inactive  = { 0.36, 0.39, 0.45, 0.92 },
    innerSeam = { 0.00, 0.00, 0.00, 1.00 },
}

local function GetSubPad()
    local pad = P.db and P.Number(P.db.buttonPadding) and P.db.buttonPadding or 1
    return 1 + math.max(0, math.min(10, math.floor(pad + 0.5)))
end

local function GetSlotGap()
    if P.db and P.db.alwaysShowSpells == true and P.Number(P.db.iconSpacing) then
        return math.max(0, math.min(20, math.floor(P.db.iconSpacing + 0.5)))
    end
    return SLOT_GAP
end

local function IsForbiddenObj(obj)
    return (not obj) or P.Secret(obj) or (P.Read(obj.IsForbidden, obj) == true)
end

local function IsProtectedInCombat(frame)
    return P.IsInCombat() and frame ~= nil and (not IsForbiddenObj(frame))
        and (P.Read(frame.IsProtected, frame) == true)
end

local DEFAULT_ACCENT = { r = 0.910, g = 0.129, b = 0.153 }
local C = {
    black        = { 0.000, 0.000, 0.000, 1.00 },
    hull         = { 0.028, 0.032, 0.041, 0.88 },
    well         = { 0.016, 0.020, 0.027, 0.94 },
    cdWell       = { 0.016, 0.020, 0.027, 0.90 },
    border       = { 0.188, 0.204, 0.239, 0.95 },
    hairline     = { 0.118, 0.130, 0.158, 0.92 },
    accent       = { 0.910, 0.129, 0.153, 1.00 },
    accentBright = { 1.000, 0.294, 0.318, 1.00 },
    accentDim    = { 0.620, 0.133, 0.157, 0.88 },
    accentPill   = { 0.165, 0.051, 0.063, 1.00 },
    accentEdge   = { 0.720, 0.165, 0.192, 0.95 },
    accentBtn    = { 0.235, 0.063, 0.078, 1.00 },
    accentBtnHov = { 0.365, 0.090, 0.110, 1.00 },
    accentBtnDn  = { 0.157, 0.043, 0.055, 1.00 },
    chrome       = { 0.048, 0.054, 0.068, 1.00 },
    card         = { 0.046, 0.052, 0.064, 0.98 },
    cardHover    = { 0.088, 0.082, 0.100, 1.00 },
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
    text         = { 0.945, 0.957, 0.973, 1.00 },
    muted        = { 0.588, 0.620, 0.678, 1.00 },
    dim          = { 0.420, 0.451, 0.510, 1.00 },
    sheen        = { 1.000, 1.000, 1.000, 0.05 },
}
P.C = C

local function CreateOctagonRing(parent, layer, sublevel)
    local segs = {}
    for i = 1, 8 do
        local tex = parent:CreateTexture(nil, layer or "OVERLAY", nil, sublevel)
        P.Method(tex, "SetSnapToPixelGrid", false)
        P.Method(tex, "SetTexelSnappingBias", 0)
        tex:SetColorTexture(1, 1, 1, 1)
        segs[i] = tex
    end
    return segs
end

local function LayoutOctagonRing(segs, anchorTo, outset, S, chamfer, inset0, inset1)
    if not segs or IsForbiddenObj(anchorTo) then return end
    local ulIdx = UPPER_LEFT_VERTEX or 1
    local llIdx = LOWER_LEFT_VERTEX or 2
    local urIdx = UPPER_RIGHT_VERTEX or 3
    local lrIdx = LOWER_RIGHT_VERTEX or 4
    local function Verts(d)
        local k = d * MITER_K
        return {
            { chamfer + k, d },
            { S - chamfer - k, d },
            { S - d, chamfer + k },
            { S - d, S - chamfer - k },
            { S - chamfer - k, S - d },
            { chamfer + k, S - d },
            { d, S - chamfer - k },
            { d, chamfer + k },
        }
    end
    local pv = Verts(inset0)
    local qv = Verts(inset1)
    local quads = {
        { pv[1], pv[2], qv[2], qv[1] },
        { pv[2], pv[3], qv[3], qv[2] },
        { qv[3], pv[3], pv[4], qv[4] },
        { qv[4], pv[4], pv[5], qv[5] },
        { qv[6], qv[5], pv[5], pv[6] },
        { pv[7], qv[7], qv[6], pv[6] },
        { pv[8], qv[8], qv[7], pv[7] },
        { pv[8], pv[1], qv[1], qv[8] },
    }
    for i = 1, 8 do
        local tex = segs[i]
        if tex and not IsForbiddenObj(tex) then
            local q = quads[i]
            local ul, ur, lr, ll = q[1], q[2], q[3], q[4]
            local x0 = math.min(ul[1], ur[1], lr[1], ll[1])
            local x1 = math.max(ul[1], ur[1], lr[1], ll[1])
            local y0 = math.min(ul[2], ur[2], lr[2], ll[2])
            local y1 = math.max(ul[2], ur[2], lr[2], ll[2])
            tex:ClearAllPoints()
            tex:SetPoint("TOPLEFT", anchorTo, "TOPLEFT", -outset + x0, outset - y0)
            tex:SetSize(x1 - x0, y1 - y0)
            P.Method(tex, "SetVertexOffset", ulIdx, ul[1] - x0, -(ul[2] - y0))
            P.Method(tex, "SetVertexOffset", llIdx, ll[1] - x0, -(ll[2] - y1))
            P.Method(tex, "SetVertexOffset", urIdx, ur[1] - x1, -(ur[2] - y0))
            P.Method(tex, "SetVertexOffset", lrIdx, lr[1] - x1, -(lr[2] - y1))
        end
    end
end

local function SetOctagonRingColor(segs, r, g, b, a)
    if not segs then return end
    for i = 1, 8 do
        if segs[i] and not IsForbiddenObj(segs[i]) then
            segs[i]:SetColorTexture(r, g, b, a or 1)
        end
    end
end

local function SetOctagonRingShown(segs, show)
    if not segs then return end
    for i = 1, 8 do
        if segs[i] and not IsForbiddenObj(segs[i]) then
            segs[i]:SetShown(show == true)
        end
    end
end

local function CreateOctagonBorder(parent, layer, subBase)
    local base = subBase or 2
    local border = {
        outer = CreateOctagonRing(parent, layer or "OVERLAY", base),
        main  = CreateOctagonRing(parent, layer or "OVERLAY", base + 1),
        inner = CreateOctagonRing(parent, layer or "OVERLAY", base + 2),
        isOctagonBorder = true,
        thickness = POD_BORDER_THICKNESS,
    }
    SetOctagonRingColor(border.outer, C.black[1], C.black[2], C.black[3], 1)
    SetOctagonRingColor(border.inner, POD_COLORS.innerSeam[1], POD_COLORS.innerSeam[2], POD_COLORS.innerSeam[3], POD_COLORS.innerSeam[4])
    return border
end

local function LayoutOctagonBorder(border, anchorTo, size, isHero)
    if not border or not border.isOctagonBorder then return end
    local outset = isHero and 3.5 or 2.0
    local S = (size or ICON_SIZE) + outset * 2
    local chamfer = isHero and 7.0 or 4.0
    local innerThick = isHero and 1.75 or 0.5
    LayoutOctagonRing(border.outer, anchorTo, outset, S, chamfer, 0, POD_OUTER_BLACK)
    LayoutOctagonRing(border.main, anchorTo, outset, S, chamfer, POD_OUTER_BLACK, POD_OUTER_BLACK + POD_BORDER_THICKNESS)
    LayoutOctagonRing(border.inner, anchorTo, outset, S, chamfer, POD_OUTER_BLACK + POD_BORDER_THICKNESS, POD_OUTER_BLACK + POD_BORDER_THICKNESS + innerThick)
    SetOctagonRingShown(border.inner, true)
    border.outerSpan = S
    border.outset = outset
    border.chamfer = chamfer
    border.thickness = POD_BORDER_THICKNESS
end

local function ApplyTalentBorder(border, isActive)
    if not border or not border.isOctagonBorder then return end
    local mode = (P.db and P.db.podBorderColor) or "gold"
    SetOctagonRingColor(border.outer, C.black[1], C.black[2], C.black[3], 1)
    SetOctagonRingColor(border.inner, POD_COLORS.innerSeam[1], POD_COLORS.innerSeam[2], POD_COLORS.innerSeam[3], POD_COLORS.innerSeam[4])
    local r, g, b, a
    if not isActive then
        border.borderMode = "inactive"
        r, g, b, a = unpack(POD_COLORS.inactive)
    elseif mode == "grey" then
        border.borderMode = "grey"
        r, g, b, a = unpack(POD_COLORS.grey)
    elseif mode == "theme" then
        border.borderMode = "theme"
        r, g, b, a = C.accent[1], C.accent[2], C.accent[3], 1
    else
        border.borderMode = "gold"
        r, g, b, a = unpack(POD_COLORS.gold)
    end
    border.color = { r, g, b, a }
    SetOctagonRingColor(border.main, r, g, b, a)
end

local function IsHeroViewMode()
    local m = P.db and P.db.viewMode or 1
    return m == 2 or m == 3
end

local function GetSealPodSize()
    return IsHeroViewMode() and HERO_ICON_SIZE or ICON_SIZE
end

local function ScaleHeroFont(base, factor)
    return math.floor((base or 10) * factor + 0.5)
end

local themeHooks = {}
local themeSubscribed = false

local function Clamp01(v)
    return math.max(0, math.min(1, v or 0))
end

local function SetRGBA(dst, r, g, b, a)
    dst[1], dst[2], dst[3], dst[4] = Clamp01(r), Clamp01(g), Clamp01(b), a or 1
end

local function ReadThemeRGB()
    local hub = _G.ArchmageX
    if hub and type(hub.GetActiveTheme) == "function" then
        local ok, theme = pcall(hub.GetActiveTheme, hub)
        if ok and type(theme) == "table" and P.Number(theme.r) and P.Number(theme.g) and P.Number(theme.b) then
            return theme.r, theme.g, theme.b
        end
    end
    return DEFAULT_ACCENT.r, DEFAULT_ACCENT.g, DEFAULT_ACCENT.b
end

function P.OnTheme(fn)
    if type(fn) ~= "function" then return end
    for _, existing in ipairs(themeHooks) do
        if existing == fn then return end
    end
    themeHooks[#themeHooks + 1] = fn
end

function P.RefreshTheme()
    local r, g, b = ReadThemeRGB()
    local br, bg, bb = Clamp01(r * 1.12 + 0.15), Clamp01(g * 1.12 + 0.15), Clamp01(b * 1.12 + 0.15)
    SetRGBA(C.accent,       r, g, b, 1.00)
    SetRGBA(C.accentBright, br, bg, bb, 1.00)
    SetRGBA(C.accentDim,    r * 0.68, g * 0.68, b * 0.68, 0.88)
    SetRGBA(C.accentPill,   0.030 + r * 0.150, 0.030 + g * 0.150, 0.040 + b * 0.150, 1.00)
    SetRGBA(C.accentEdge,   r * 0.79, g * 0.79, b * 0.79, 0.95)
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

function P.SyncTheme()
    local hub = _G.ArchmageX
    if not themeSubscribed and hub and type(hub.OnThemeChange) == "function" then
        themeSubscribed = true
        pcall(hub.OnThemeChange, hub, P.RefreshTheme)
    end
    P.RefreshTheme()
end

local function Snap(tex)
    P.Method(tex, "SetSnapToPixelGrid", true)
    P.Method(tex, "SetTexelSnappingBias", 0)
    return tex
end

local function Fill(parent, layer, color, sublevel)
    local tex = Snap(parent:CreateTexture(nil, layer or "BACKGROUND", nil, sublevel))
    tex:SetColorTexture(unpack(color))
    return tex
end
P.Fill = Fill

local function Border(target, color, thickness, layer, inset, sublevel)
    local t, i = thickness or 1, inset or 0
    local top = Fill(target, layer or "BORDER", color, sublevel)
    top:SetPoint("TOPLEFT", target, "TOPLEFT", i, -i)
    top:SetPoint("TOPRIGHT", target, "TOPRIGHT", -i, -i)
    top:SetHeight(t)
    local bottom = Fill(target, layer or "BORDER", color, sublevel)
    bottom:SetPoint("BOTTOMLEFT", target, "BOTTOMLEFT", i, i)
    bottom:SetPoint("BOTTOMRIGHT", target, "BOTTOMRIGHT", -i, i)
    bottom:SetHeight(t)
    local left = Fill(target, layer or "BORDER", color, sublevel)
    left:SetPoint("TOPLEFT", target, "TOPLEFT", i, -i - t)
    left:SetPoint("BOTTOMLEFT", target, "BOTTOMLEFT", i, i + t)
    left:SetWidth(t)
    local right = Fill(target, layer or "BORDER", color, sublevel)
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
    return edges
end
P.Border = Border

local function SetBorderEdgesShown(edges, show)
    if not edges then return end
    for _, edge in pairs(edges) do
        if type(edge) == "table" and type(edge.SetShown) == "function" then
            edge:SetShown(show)
        end
    end
end

local function ShowFallbackTimerText()
    if type(GetCVarBool) == "function" then
        local on = P.Read(GetCVarBool, "countdownForCooldowns")
        if P.Public(on) and on == false then return true end
    end
    return false
end

local function ApplyCooldownFontSize(cd, size)
    if IsForbiddenObj(cd) or not P.Number(size) then return end
    local applied = false
    if type(cd.GetCountdownFontString) == "function" then
        local fs = P.Read(cd.GetCountdownFontString, cd)
        if fs and not IsForbiddenObj(fs) and type(fs.SetFont) == "function" then
            pcall(fs.SetFont, fs, FONT_PATH, size, "OUTLINE")
            applied = true
        end
    end
    if not applied and type(cd.GetRegions) == "function" then
        local ok, r1, r2, r3, r4, r5, r6 = pcall(cd.GetRegions, cd)
        if ok then
            local regs = { r1, r2, r3, r4, r5, r6 }
            for i = 1, #regs do
                local r = regs[i]
                if r and not IsForbiddenObj(r) and type(r.GetObjectType) == "function" and P.Read(r.GetObjectType, r) == "FontString"
                    and type(r.SetFont) == "function" then
                    pcall(r.SetFont, r, FONT_PATH, size, "OUTLINE")
                    applied = true
                end
            end
        end
    end
    cd._appliedFontSize = applied and size or nil
end

local function ConfigureCooldown(cd, reverse)
    cd:SetAllPoints()
    P.Method(cd, "EnableMouse", false)
    P.Method(cd, "SetDrawSwipe", true)
    P.Method(cd, "SetReverse", reverse == true)
    P.Method(cd, "SetDrawEdge", false)
    P.Method(cd, "SetHideCountdownNumbers", false)
    P.Method(cd, "SetMinimumCountdownDuration", 0)
    ApplyCooldownFontSize(cd, P.db and P.db.cooldownFontSize or 13)
    return cd
end

local hud
local worldMapHooked = false
local visibilityReady = false
local fadeActive = false
local fadeTarget = nil
local fadeFrom = 1
local fadeDuration = 0
local fadeElapsed = 0

local function StopFade()
    fadeActive = false
    fadeDuration = 0
    fadeElapsed = 0
    if hud then hud:SetScript("OnUpdate", nil) end
end

local function StepFade(_, dt)
    if not hud or not fadeActive or fadeTarget == nil or fadeDuration <= 0 then
        StopFade()
        return
    end
    fadeElapsed = fadeElapsed + math.max(0, dt or 0)
    local progress = math.min(1, fadeElapsed / fadeDuration)
    if progress >= 1 then
        hud:SetAlpha(fadeTarget)
        StopFade()
    else
        hud:SetAlpha(fadeFrom + (fadeTarget - fadeFrom) * progress)
    end
end

local function ApplyAlphaTarget(target, instant)
    if not hud then return end
    local current = P.Read(hud.GetAlpha, hud)
    if not P.Number(current) then current = fadeTarget or target end
    local prevTarget = fadeTarget
    fadeTarget = target

    if math.abs(current - target) <= 0.001 then
        StopFade()
        hud:SetAlpha(target)
        return
    end

    local dur = (target > current)
        and (P.db and P.Number(P.db.fadeIn) and P.db.fadeIn or 0)
        or (P.db and P.Number(P.db.fadeOut) and P.db.fadeOut or 0)
    if instant == true or not visibilityReady or dur <= 0 then
        StopFade()
        hud:SetAlpha(target)
        return
    end

    -- Do not restart an in-flight fade toward the same target (SyncVisibility runs on 0.1s OnUpdate).
    if fadeActive and prevTarget == target then
        return
    end

    -- Start or smoothly reverse from current alpha using proportional remaining duration.
    fadeFrom = current
    fadeElapsed = 0
    fadeDuration = math.max(0.001, dur * math.abs(target - current))
    fadeActive = true
    hud:SetScript("OnUpdate", StepFade)
end

function P.GetTargetAlpha()
    return fadeTarget
end

local function IsFullscreenMapOpen()
    local mf = _G.WorldMapFrame
    if not mf or P.Read(mf.IsShown, mf) ~= true then return false end
    if type(mf.IsMaximized) == "function" then
        local maxed = P.Read(mf.IsMaximized, mf)
        if P.Public(maxed) and type(maxed) == "boolean" then
            return maxed
        end
    end
    local mw = P.Read(mf.GetWidth, mf)
    local uw = UIParent and P.Read(UIParent.GetWidth, UIParent)
    if P.Number(mw) and P.Number(uw) and uw > 0 then
        return mw >= uw * 0.85
    end
    return true
end
P.IsFullscreenMapOpen = IsFullscreenMapOpen

function P.HookWorldMap()
    if worldMapHooked then return end
    local mf = _G.WorldMapFrame
    if not mf then return end
    worldMapHooked = true
    if type(mf.HookScript) == "function" then
        pcall(mf.HookScript, mf, "OnShow", function() P.SyncVisibility() end)
        pcall(mf.HookScript, mf, "OnHide", function() P.SyncVisibility() end)
    end
    if type(hooksecurefunc) == "function" then
        for _, methodName in ipairs({ "SynchronizeDisplayState", "Maximize", "Minimize" }) do
            if type(mf[methodName]) == "function" then
                pcall(hooksecurefunc, mf, methodName, function() P.SyncVisibility() end)
            end
        end
    end
end

local function CopySealIDs()
    local copy = {}
    for id in pairs(P.sealIDs) do copy[id] = true end
    return copy
end

local function AddCornerCaps(parent, anchorTo, layer, sublevel)
    local ul = UPPER_LEFT_VERTEX or 1
    local ll = LOWER_LEFT_VERTEX or 2
    local ur = UPPER_RIGHT_VERTEX or 3
    local lr = LOWER_RIGHT_VERTEX or 4
    local hullColor = { C.hull[1], C.hull[2], C.hull[3], 1.00 }
    local specs = {
        { "TOPLEFT",      SEAL_ICON_INSET, -SEAL_ICON_INSET, lr, 0,  SEAL_CORNER_CAP },
        { "TOPRIGHT",    -SEAL_ICON_INSET, -SEAL_ICON_INSET, ll, 0,  SEAL_CORNER_CAP },
        { "BOTTOMLEFT",   SEAL_ICON_INSET,  SEAL_ICON_INSET, ur, 0, -SEAL_CORNER_CAP },
        { "BOTTOMRIGHT", -SEAL_ICON_INSET,  SEAL_ICON_INSET, ul, 0, -SEAL_CORNER_CAP },
    }
    local caps = {}
    for i, s in ipairs(specs) do
        local cap = Fill(parent, layer or "OVERLAY", hullColor, sublevel or 1)
        cap:SetPoint(s[1], anchorTo, s[1], s[2], s[3])
        cap:SetSize(SEAL_CORNER_CAP, SEAL_CORNER_CAP)
        P.Method(cap, "SetVertexOffset", s[4], s[5], s[6])
        caps[i] = cap
    end
    return caps
end

local function UpdateCornerCaps(caps, anchorTo, inset, capSize, show)
    if not caps or IsForbiddenObj(anchorTo) then return end
    local ul = UPPER_LEFT_VERTEX or 1
    local ll = LOWER_LEFT_VERTEX or 2
    local ur = UPPER_RIGHT_VERTEX or 3
    local lr = LOWER_RIGHT_VERTEX or 4
    local specs = {
        { "TOPLEFT",      inset, -inset, lr, 0,  capSize },
        { "TOPRIGHT",    -inset, -inset, ll, 0,  capSize },
        { "BOTTOMLEFT",   inset,  inset, ur, 0, -capSize },
        { "BOTTOMRIGHT", -inset,  inset, ul, 0, -capSize },
    }
    for i, s in ipairs(specs) do
        local cap = caps[i]
        if cap and not IsForbiddenObj(cap) then
            cap:ClearAllPoints()
            cap:SetPoint(s[1], anchorTo, s[1], s[2], s[3])
            cap:SetSize(capSize, capSize)
            P.Method(cap, "SetVertexOffset", s[4], s[5], s[6])
            cap:SetShown(show == true)
        end
    end
end

local function SetInsetRect(region, parent, inset)
    if IsForbiddenObj(region) or IsForbiddenObj(parent) then return end
    region:ClearAllPoints()
    region:SetPoint("TOPLEFT", parent, "TOPLEFT", inset, -inset)
    region:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -inset, inset)
end

local function ApplyPodGeometry(pod, size, isHero)
    if not pod or IsForbiddenObj(pod) then return end
    if hud and pod == hud.nativeSealButton and P.IsInCombat() then
        P.pendingCombatSync = true
        return
    end
    local podSize = size or ICON_SIZE
    local iconInset = isHero and 1.0 or SEAL_ICON_INSET
    local cdInset = 1.5

    SetInsetRect(pod.bg, pod, iconInset)
    SetInsetRect(pod.emptyBg, pod, iconInset)
    SetInsetRect(pod.icon, pod, iconInset)
    SetInsetRect(pod.emptyIcon, pod, iconInset)
    SetInsetRect(pod.oomIcon, pod, iconInset)
    SetInsetRect(pod.unusableIcon, pod, iconInset)
    SetInsetRect(pod.cooldown, pod, cdInset)

    local frameHost = pod.frameOverlay or pod
    if pod.inactiveFrame then
        LayoutOctagonBorder(pod.inactiveFrame, frameHost, podSize, isHero)
    end
    if pod.talentFrame then
        LayoutOctagonBorder(pod.talentFrame, frameHost, podSize, isHero)
    end
    if pod.emptyFrame then
        LayoutOctagonBorder(pod.emptyFrame, pod, podSize, isHero)
    end

    UpdateCornerCaps(pod.cornerCaps, frameHost, iconInset, SEAL_CORNER_CAP, false)
end

local function ApplySlotBorderStyle(slot)
    if not slot or IsForbiddenObj(slot) then return end
    local mode = (P.db and P.db.iconBorderStyle) or "theme"
    slot.borderStyle = mode
    if slot.accentEdge then slot.accentEdge:Hide() end

    local glow = slot.readyGlow
    if mode == "hidden" then
        SetBorderEdgesShown(slot.border, false)
        SetInsetRect(slot.icon, slot, 0)
        SetInsetRect(slot.oomIcon, slot, 0)
        SetInsetRect(slot.unusableIcon, slot, 0)
        SetInsetRect(slot.cooldown, slot, 0)
        if glow then
            SetBorderEdgesShown(glow.outer, false)
            SetBorderEdgesShown(glow.inner, false)
            if glow.sheen then glow.sheen:SetColorTexture(C.accentBright[1], C.accentBright[2], C.accentBright[3], 0.14) end
            if glow.wash then glow.wash:SetColorTexture(C.accent[1], C.accent[2], C.accent[3], 0.08) end
        end
    elseif mode == "white" then
        SetBorderEdgesShown(slot.border, true)
        if slot.border and slot.border.SetColor then
            slot.border:SetColor({ 0.94, 0.96, 0.99, 0.92 })
        end
        SetInsetRect(slot.icon, slot, 1)
        SetInsetRect(slot.oomIcon, slot, 1)
        SetInsetRect(slot.unusableIcon, slot, 1)
        SetInsetRect(slot.cooldown, slot, 1)
        if glow then
            SetBorderEdgesShown(glow.outer, true)
            SetBorderEdgesShown(glow.inner, true)
            if glow.outer then glow.outer:SetColor({ 0.92, 0.95, 1.00, 0.42 }) end
            if glow.inner then glow.inner:SetColor({ 1.00, 1.00, 1.00, 0.72 }) end
            if glow.sheen then glow.sheen:SetColorTexture(1.00, 1.00, 1.00, 0.14) end
            if glow.wash then glow.wash:SetColorTexture(0.92, 0.95, 1.00, 0.08) end
        end
    elseif mode == "gunmetal" then
        SetBorderEdgesShown(slot.border, true)
        if slot.border and slot.border.SetColor then
            slot.border:SetColor({ 0.051, 0.057, 0.071, 0.95 })
        end
        SetInsetRect(slot.icon, slot, 1)
        SetInsetRect(slot.oomIcon, slot, 1)
        SetInsetRect(slot.unusableIcon, slot, 1)
        SetInsetRect(slot.cooldown, slot, 1)
        if glow then
            SetBorderEdgesShown(glow.outer, true)
            SetBorderEdgesShown(glow.inner, true)
            if glow.outer then glow.outer:SetColor({ 0.051, 0.057, 0.071, 0.42 }) end
            if glow.inner then glow.inner:SetColor({ 0.078, 0.086, 0.105, 0.72 }) end
            if glow.sheen then glow.sheen:SetColorTexture(0.118, 0.130, 0.158, 0.12) end
            if glow.wash then glow.wash:SetColorTexture(0.051, 0.057, 0.071, 0.06) end
        end
    else
        SetBorderEdgesShown(slot.border, true)
        if slot.border and slot.border.SetColor then
            slot.border:SetColor({ C.accent[1], C.accent[2], C.accent[3], 0.85 })
        end
        SetInsetRect(slot.icon, slot, 1)
        SetInsetRect(slot.oomIcon, slot, 1)
        SetInsetRect(slot.unusableIcon, slot, 1)
        SetInsetRect(slot.cooldown, slot, 1)
        if glow then
            SetBorderEdgesShown(glow.outer, true)
            SetBorderEdgesShown(glow.inner, true)
            if glow.outer then glow.outer:SetColor({ C.accent[1], C.accent[2], C.accent[3], 0.42 }) end
            if glow.inner then glow.inner:SetColor({ C.accentBright[1], C.accentBright[2], C.accentBright[3], 0.72 }) end
            if glow.sheen then glow.sheen:SetColorTexture(C.accentBright[1], C.accentBright[2], C.accentBright[3], 0.14) end
            if glow.wash then glow.wash:SetColorTexture(C.accent[1], C.accent[2], C.accent[3], 0.08) end
        end
    end
end

function P.RefreshSlotBorders()
    if not hud or not hud.cdSlots then return end
    for i = 1, #hud.cdSlots do
        ApplySlotBorderStyle(hud.cdSlots[i])
    end
end

function P.RefreshPodBorders()
    if not hud then return end
    if hud.sealSocket and hud.sealSocket.emptyFrame then
        ApplyTalentBorder(hud.sealSocket.emptyFrame, false)
    end
    if hud.fallbackSeal and hud.fallbackSeal.talentFrame then
        ApplyTalentBorder(hud.fallbackSeal.talentFrame, true)
    end
    if hud.nativeSealButton and hud.nativeSealButton.talentFrame then
        if P.IsInCombat() or IsForbiddenObj(hud.nativeSealButton) then
            P.pendingCombatSync = true
        else
            ApplyTalentBorder(hud.nativeSealButton.talentFrame, true)
        end
    end
    if hud.focusSlot and hud.focusSlot.inactiveFrame then
        ApplyTalentBorder(hud.focusSlot.inactiveFrame, false)
    end
    if hud.focusSlot and hud.focusSlot.talentFrame then
        ApplyTalentBorder(hud.focusSlot.talentFrame, hud.focusSlot.hasFocused == true)
    end
    P.RefreshSlotBorders()
end

local function BuildNativeSealContainer(parent)
    if P.IsInCombat() then return nil end
    if C_AddOns and type(C_AddOns.IsAddOnLoaded) == "function"
        and not P.Read(C_AddOns.IsAddOnLoaded, "Blizzard_AuraContainer")
        and type(C_AddOns.LoadAddOn) == "function" then
        pcall(C_AddOns.LoadAddOn, "Blizzard_AuraContainer")
    end
    local ok, container = pcall(CreateFrame, "AuraContainer", nil, parent, "CustomAuraContainerTemplate")
    if not ok or not container or type(container.AddAuraSlot) ~= "function" then
        return nil
    end
    container:SetAllPoints(parent)
    P.Method(container, "SetEditModePreviewEnabled", false)
    P.sealIDsDirty = false
    local slotOK = pcall(container.AddAuraSlot, container, "ActiveSeal", "HELPFUL", {
        candidateFilters = { includeSpellIDs = CopySealIDs() },
        initializeFrame = function(button)
            local curSize = GetSealPodSize()
            local isHero = IsHeroViewMode()
            button:ClearAllPoints()
            button:SetAllPoints(container)
            button:SetSize(curSize, curSize)
            P.Method(button, "EnableMouse", false)

            local bg = Fill(button, "BACKGROUND", C.black, 0)
            button.bg = bg

            local icon = button:CreateTexture(nil, "ARTWORK")
            P.Method(icon, "SetTexCoord", 0.08, 0.92, 0.08, 0.92)
            P.Method(button, "SetIcon", icon)
            button.icon = icon

            local cd = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
            ConfigureCooldown(cd, true)
            local baseCdInit = P.db and P.db.cooldownFontSize or 13
            ApplyCooldownFontSize(cd, isHero and ScaleHeroFont(baseCdInit, 1.45) or baseCdInit)
            P.Method(cd, "SetSwipeColor", 0, 0, 0, 0.55)
            P.Method(button, "SetDurationCooldown", cd)
            button.cooldown = cd

            local frameOverlay = CreateFrame("Frame", nil, button)
            frameOverlay:SetAllPoints(button)
            frameOverlay:EnableMouse(false)
            if frameOverlay.SetFrameLevel and button.GetFrameLevel then
                pcall(frameOverlay.SetFrameLevel, frameOverlay, (button:GetFrameLevel() or 1) + 3)
            end
            button.cornerCaps = AddCornerCaps(frameOverlay, frameOverlay, "OVERLAY", 1)
            local talentFrame = CreateOctagonBorder(frameOverlay, "OVERLAY", 2)
            button.frameOverlay = frameOverlay
            button.talentFrame = talentFrame
            ApplyPodGeometry(button, curSize, isHero)
            ApplyTalentBorder(talentFrame, true)

            if hud then hud.nativeSealButton = button end
            if type(button.HookScript) == "function" then
                pcall(button.HookScript, button, "OnShow", function()
                    local baseCd = P.db and P.db.cooldownFontSize or 13
                    local cdSize = IsHeroViewMode() and ScaleHeroFont(baseCd, 1.45) or baseCd
                    if P.IsInCombat() or IsForbiddenObj(button) or IsForbiddenObj(button.cooldown) then
                        P.pendingCombatSync = true
                    elseif button.cooldown and button.cooldown._appliedFontSize ~= cdSize then
                        ApplyCooldownFontSize(button.cooldown, cdSize)
                    end
                    if P.SyncVisibility then P.SyncVisibility() end
                end)
                pcall(button.HookScript, button, "OnHide", function() if P.SyncVisibility then P.SyncVisibility() end end)
            end
        end,
    })
    if not slotOK then
        P.sealIDsDirty = true
        container:Hide()
        return nil
    end
    P.Method(container, "SetUnit", "player")
    return container
end

function P.EnsureNativeSeal()
    if not hud or hud.nativeSeal or P.IsInCombat() then return end
    hud.nativeSeal = BuildNativeSealContainer(hud.sealSocket)
    if hud.nativeSeal then
        hud.nativeSeal:SetShown(not P.preview)
    end
end

function P.RebuildNativeSeal()
    if not hud or P.IsInCombat() then return end
    hud.nativeSealButton = nil
    if hud.nativeSeal then
        hud.nativeSeal:Hide()
        P.Method(hud.nativeSeal, "SetParent", nil)
        hud.nativeSeal = nil
    end
    hud.nativeSeal = BuildNativeSealContainer(hud.sealSocket)
    if hud.nativeSeal then
        hud.nativeSeal:SetShown(not P.preview)
    end
end

-- Fallback Lua Seal scan (returns seal, allPublic).
local function ScanLuaSealAura()
    if not C_UnitAuras then return nil, false end
    local sawSecret = false
    if type(C_UnitAuras.GetAuraDataByIndex) == "function" then
        for i = 1, 40 do
            local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, "player", i, "HELPFUL")
            if not ok then
                sawSecret = true
                break
            end
            if aura == nil then break end
            if P.Secret(aura) or not P.Table(aura) then
                sawSecret = true
            else
                local id = aura.spellId
                local name = aura.name
                if P.Secret(id) or P.Secret(name) or (not P.Integer(id) and not P.Text(name)) then
                    sawSecret = true
                elseif (P.Integer(id) and P.sealIDs[id]) or P.IsSealName(name) then
                    if P.Integer(id) and P.MergeSealID(id) and not P.IsInCombat() and P.RebuildNativeSeal then
                        P.RebuildNativeSeal()
                    end
                    local durObj
                    if P.Integer(aura.auraInstanceID) and type(C_UnitAuras.GetAuraDuration) == "function" then
                        durObj = P.SafeCall(C_UnitAuras.GetAuraDuration, "player", aura.auraInstanceID)
                    end
                    local dur = P.Number(aura.duration) and aura.duration or 0
                    local exp = P.Number(aura.expirationTime) and aura.expirationTime or 0
                    local found = {
                        name = P.Text(name) and name or "Seal",
                        icon = (P.Integer(aura.icon) or P.Text(aura.icon)) and aura.icon or 134400,
                        start = (dur > 0 and exp > 0) and (exp - dur) or 0,
                        duration = dur,
                        expiresAt = exp,
                        durationObj = durObj,
                        instanceID = P.Integer(aura.auraInstanceID) and aura.auraInstanceID or nil,
                    }
                    if P.NoteSealAuraState then P.NoteSealAuraState(found, (not sawSecret) and (not P.IsInCombat())) end
                    return found, (not sawSecret) and (not P.IsInCombat())
                end
            end
        end
    end
    if type(C_UnitAuras.GetPlayerAuraBySpellID) == "function" then
        for id in pairs(P.sealIDs) do
            local ok, aura = pcall(C_UnitAuras.GetPlayerAuraBySpellID, id)
            if not ok or P.Secret(aura) then
                sawSecret = true
            elseif P.Table(aura) then
                local durObj
                if P.Integer(aura.auraInstanceID) and type(C_UnitAuras.GetAuraDuration) == "function" then
                    durObj = P.SafeCall(C_UnitAuras.GetAuraDuration, "player", aura.auraInstanceID)
                end
                local dur = P.Number(aura.duration) and aura.duration or 0
                local exp = P.Number(aura.expirationTime) and aura.expirationTime or 0
                local found = {
                    name = P.Text(aura.name) and aura.name or "Seal",
                    icon = (P.Integer(aura.icon) or P.Text(aura.icon)) and aura.icon or 134400,
                    start = (dur > 0 and exp > 0) and (exp - dur) or 0,
                    duration = dur,
                    expiresAt = exp,
                    durationObj = durObj,
                    instanceID = P.Integer(aura.auraInstanceID) and aura.auraInstanceID or nil,
                }
                if P.NoteSealAuraState then P.NoteSealAuraState(found, (not sawSecret) and (not P.IsInCombat())) end
                return found, (not sawSecret) and (not P.IsInCombat())
            end
        end
    end
    local allPublic = (not P.IsInCombat()) and (not sawSecret) and (type(C_UnitAuras.GetAuraDataByIndex) == "function")
    if P.NoteSealAuraState then P.NoteSealAuraState(nil, allPublic) end
    return nil, allPublic
end

function P.HasActiveSeal()
    if P.preview then return true end
    local seal, allPublic = ScanLuaSealAura()
    if seal ~= nil then return true end
    local now = P.Read(GetTime) or 0
    local castFresh = P.IsSealCastFresh and P.IsSealCastFresh(now) or false
    if allPublic == true and not castFresh then return false end
    if P.CheckSealInstancePresence and P.CheckSealInstancePresence() == true then
        return true
    end
    if hud and hud.nativeSealButton then
        local shown = P.Read(hud.nativeSealButton.IsShown, hud.nativeSealButton)
        if P.Public(shown) and shown == true then
            local alpha = P.Read(hud.nativeSealButton.GetAlpha, hud.nativeSealButton)
            if not P.Number(alpha) or alpha > 0.01 then
                return true
            end
        end
    end
    local exp = P.GetSealCastExpiresAt and P.GetSealCastExpiresAt() or 0
    return exp > (now + 0.02)
end

function P.UpdateInactiveSealIcon()
    if not hud or not hud.sealSocket or not hud.sealSocket.emptyIcon then return end
    local tex = P.GetInactiveSealIcon and P.GetInactiveSealIcon() or "Interface\\Icons\\Ability_ThunderBolt"
    hud.sealSocket.emptyIcon:SetTexture(tex)
end

function P.RefreshSeal()
    if not hud then return end
    P.UpdateInactiveSealIcon()
    local fb = hud.fallbackSeal
    if P.preview then
        if hud.nativeSeal then
            if P.IsInCombat() or IsForbiddenObj(hud.nativeSeal) then
                P.pendingCombatSync = true
            else
                hud.nativeSeal:Hide()
            end
        end
        local ps = P.GetPreviewSeal()
        if ps then
            fb.icon:SetTexture(ps.icon)
            P.Method(fb.cooldown, "SetCooldown", ps.start, ps.duration)
            fb.cooldown:Show()
            local cdSize = P.db and P.db.cooldownFontSize or 13
            if fb.cooldown._appliedFontSize ~= cdSize then ApplyCooldownFontSize(fb.cooldown, cdSize) end
            local showTxt = ShowFallbackTimerText()
            if showTxt then
                local rem = ps.expiresAt - (P.Read(GetTime) or 0)
                fb.timerText:SetText(P.FormatDurationShort(rem))
            end
            fb.timerText:SetShown(showTxt)
            fb:Show()
        else
            fb:Hide()
        end
        return
    end

    if hud.nativeSeal then
        if P.IsInCombat() or IsForbiddenObj(hud.nativeSeal) then
            if not IsForbiddenObj(hud.nativeSeal) and P.Read(hud.nativeSeal.IsShown, hud.nativeSeal) ~= true then
                P.pendingCombatSync = true
            end
        elseif not hud.nativeSeal:IsShown() then
            hud.nativeSeal:Show()
        end
        fb:Hide()
        if P.db and P.db.showOnlyWhenActive == true then
            P.SyncVisibility()
        elseif not P.IsInCombat() then
            ScanLuaSealAura()
        end
        return
    end

    local seal = ScanLuaSealAura()
    if seal then
        fb.icon:SetTexture(seal.icon)
        local cdSize = P.db and P.db.cooldownFontSize or 13
        local usedObj = seal.durationObj and P.Method(fb.cooldown, "SetCooldownFromDurationObject", seal.durationObj)
        if usedObj then
            fb.cooldown:Show()
            if fb.cooldown._appliedFontSize ~= cdSize then ApplyCooldownFontSize(fb.cooldown, cdSize) end
        elseif seal.duration > 0 and seal.start > 0 then
            P.Method(fb.cooldown, "SetCooldown", seal.start, seal.duration)
            fb.cooldown:Show()
            if fb.cooldown._appliedFontSize ~= cdSize then ApplyCooldownFontSize(fb.cooldown, cdSize) end
        else
            fb.cooldown:Hide()
        end
        local showTxt = ShowFallbackTimerText() and seal.expiresAt > 0
        if showTxt then
            fb.timerText:SetText(P.FormatDurationShort(seal.expiresAt - (P.Read(GetTime) or 0)))
        end
        fb.timerText:SetShown(showTxt)
        fb:Show()
    else
        fb:Hide()
    end
    if P.db and P.db.showOnlyWhenActive == true then P.SyncVisibility() end
end

local function SetReadyGlowVisible(btn, visible)
    local glow = btn and btn.readyGlow
    if not glow then return end
    if visible then
        glow:Show()
        if glow.pulse then
            local playing = glow.pulse.IsPlaying and P.Read(glow.pulse.IsPlaying, glow.pulse) == true
            if not playing then P.Method(glow.pulse, "Play") end
        end
    else
        if glow.pulse then P.Method(glow.pulse, "Stop") end
        glow:Hide()
    end
end

-- Shared PowerCastCount bridge + secret-safe OOM / usability / target-threshold step curves.
local pccHooked = false
local oomCurves = {}
local thresholdCurves = {}

local DEFAULT_THRESHOLDS = {
    ["Hammer of Wrath"] = { percent = 20, below = true },
}

local function GetPCC()
    return _AMX and _AMX.Module and _AMX.Module("PowerCastCount") or nil
end

local function GetKillConfirmed()
    return _AMX and _AMX.Module and _AMX.Module("KillConfirmed") or nil
end

local function GetSpellThreshold(key, spellID)
    local kc = GetKillConfirmed()
    if kc and type(kc.GetThreshold) == "function" then
        if P.Text(key) then
            local t = P.SafeCall(kc.GetThreshold, key)
            if P.Table(t) and P.Number(t.percent) then return t end
        end
        if P.Integer(spellID) then
            local t = P.SafeCall(kc.GetThreshold, spellID)
            if P.Table(t) and P.Number(t.percent) then return t end
        end
    end
    if P.Text(key) and DEFAULT_THRESHOLDS[key] then
        return DEFAULT_THRESHOLDS[key]
    end
    return nil
end

local function GetThresholdCurves(pct, below)
    local key = tostring(pct) .. ":" .. tostring(below ~= false)
    local cached = thresholdCurves[key]
    if cached then return cached end
    if not C_CurveUtil or type(C_CurveUtil.CreateCurve) ~= "function"
        or not Enum or not Enum.LuaCurveType or not Enum.LuaCurveType.Step then
        return nil
    end
    local frac = math.max(0, math.min(1, pct / 100))
    local edge = math.min(1, frac + 0.0005)
    local unusableAlpha = C_CurveUtil.CreateCurve()
    unusableAlpha:SetType(Enum.LuaCurveType.Step)
    local usableAlpha = C_CurveUtil.CreateCurve()
    usableAlpha:SetType(Enum.LuaCurveType.Step)
    if below == false then
        unusableAlpha:AddPoint(0, 1)
        if frac > 0 then unusableAlpha:AddPoint(frac, 0) end
        usableAlpha:AddPoint(0, 0)
        if frac > 0 then usableAlpha:AddPoint(frac, 1) end
    else
        unusableAlpha:AddPoint(0, 0)
        unusableAlpha:AddPoint(edge, 1)
        usableAlpha:AddPoint(0, 1)
        usableAlpha:AddPoint(edge, 0)
    end
    cached = { unusableAlpha = unusableAlpha, usableAlpha = usableAlpha }
    thresholdCurves[key] = cached
    return cached
end

local function GetSlotUsabilityState(spellID, key)
    local checkUsable = (C_Spell and C_Spell.IsSpellUsable) or IsUsableSpell
    if P.Integer(spellID) and spellID > 0 and type(checkUsable) == "function" then
        local ok, usable, oom = pcall(checkUsable, spellID)
        if ok and P.Public(usable) and usable == false then
            if not (P.Public(oom) and oom == true) then
                return "unusable"
            end
        end
    end
    local actionSlot = P.GetSpellActionSlot and P.GetSpellActionSlot(spellID, key) or nil
    if P.Integer(actionSlot) and actionSlot > 0 then
        local checkAction = (C_ActionBar and C_ActionBar.IsUsableAction) or IsUsableAction
        if type(checkAction) == "function" then
            local ok, usable, oom = pcall(checkAction, actionSlot)
            if ok and P.Public(usable) and usable == false then
                if not (P.Public(oom) and oom == true) then
                    return "unusable"
                end
            end
        end
    end
    local thresh = GetSpellThreshold(key, spellID)
    if thresh and P.Number(thresh.percent) then
        if type(UnitExists) == "function" then
            local exists = P.Read(UnitExists, "target")
            if P.Public(exists) and not exists then return "unusable" end
        end
        if type(UnitIsDeadOrGhost) == "function" then
            local dead = P.Read(UnitIsDeadOrGhost, "target")
            if P.Public(dead) and dead == true then return "unusable" end
        end
        if type(UnitCanAttack) == "function" then
            local canAtk = P.Read(UnitCanAttack, "player", "target")
            if P.Public(canAtk) and canAtk == false then return "unusable" end
        end
        if type(UnitHealth) == "function" and type(UnitHealthMax) == "function" then
            local hp = P.Read(UnitHealth, "target")
            local maxHP = P.Read(UnitHealthMax, "target")
            if P.Number(hp) and P.Number(maxHP) and maxHP > 0 then
                local pct = (hp / maxHP) * 100
                if thresh.below == false then
                    if pct < thresh.percent then return "unusable" end
                else
                    if pct > thresh.percent + 0.05 then return "unusable" end
                end
                return "ok"
            elseif P.Secret(hp) or P.Secret(maxHP) then
                return "secret_threshold", thresh
            end
        end
    end
    return "ok"
end

local function EnsurePCCHook()
    if pccHooked then return end
    local pcc = GetPCC()
    if pcc and type(pcc.OnSettingsChanged) == "function" then
        pccHooked = true
        pcc.OnSettingsChanged(function()
            if P.RefreshSlotPowerOverlays then P.RefreshSlotPowerOverlays() end
        end)
    end
end

local function GetOOMCurves(requiredCost, maxPower)
    local key = tostring(requiredCost) .. ":" .. tostring(maxPower)
    local cached = oomCurves[key]
    if cached then return cached end
    if not C_CurveUtil or type(C_CurveUtil.CreateCurve) ~= "function"
        or not Enum or not Enum.LuaCurveType or not Enum.LuaCurveType.Step then
        return nil
    end
    local oomAlpha = C_CurveUtil.CreateCurve()
    oomAlpha:SetType(Enum.LuaCurveType.Step)
    oomAlpha:AddPoint(0, 1)
    if requiredCost <= maxPower then
        oomAlpha:AddPoint(requiredCost / maxPower, 0)
    end
    local fundedAlpha = C_CurveUtil.CreateCurve()
    fundedAlpha:SetType(Enum.LuaCurveType.Step)
    fundedAlpha:AddPoint(0, 0)
    if requiredCost <= maxPower then
        fundedAlpha:AddPoint(requiredCost / maxPower, 1)
    end
    cached = { oomAlpha = oomAlpha, fundedAlpha = fundedAlpha }
    oomCurves[key] = cached
    return cached
end

local function FallbackOOMState(spellID)
    if not P.Integer(spellID) or spellID <= 0 then return "ok" end
    local checkUsable = (C_Spell and C_Spell.IsSpellUsable) or IsUsableSpell
    if type(checkUsable) == "function" then
        local ok, _, oom = pcall(checkUsable, spellID)
        if ok and P.Public(oom) and oom == true then return "oom" end
    end
    if not C_Spell or type(C_Spell.GetSpellPowerCost) ~= "function" or type(UnitPower) ~= "function" then
        return "ok"
    end
    local costs = P.SafeCall(C_Spell.GetSpellPowerCost, spellID)
    if not P.Table(costs) then return "ok" end
    local active = type(UnitPowerType) == "function" and P.Read(UnitPowerType, "player") or 0
    local selected
    for _, info in ipairs(costs) do
        if P.Table(info) and P.Number(info.type) and info.type >= 0 and info.type ~= 4 and info.type ~= 5 then
            local reqAura = info.requiredAuraID
            if P.Public(reqAura) and P.Public(info.hasRequiredAura) and (not P.Number(reqAura) or reqAura == 0 or info.hasRequiredAura) then
                if P.Public(active) and info.type == active then
                    if P.Number(reqAura) and reqAura > 0 and info.hasRequiredAura then
                        selected = info
                        break
                    end
                    selected = selected or info
                elseif not selected then
                    selected = info
                end
            end
        end
    end
    if not selected or P.Secret(selected.cost) or P.Secret(selected.minCost) then return "ok" end
    local cost = P.Number(selected.cost) and selected.cost >= 0 and selected.cost or 0
    local minCost = (P.Number(selected.minCost) and selected.minCost > 0) and selected.minCost or 0
    local requiredCost = (minCost > cost) and minCost or cost
    if requiredCost <= 0 then return "ok" end
    local power = P.Read(UnitPower, "player", selected.type)
    if P.Public(power) then
        if P.Number(power) and power < requiredCost then return "oom" end
        return "ok"
    end
    local maxPower = type(UnitPowerMax) == "function" and P.Read(UnitPowerMax, "player", selected.type) or nil
    if P.Number(maxPower) and maxPower > 0 then
        return "secret", selected.type, requiredCost, maxPower
    end
    return "ok"
end

local function GetSlotOOMState(spellID)
    local pcc = GetPCC()
    if pcc and type(pcc.GetOOMState) == "function" then
        return pcc.GetOOMState(spellID)
    end
    return FallbackOOMState(spellID)
end

local function ApplySlotPowerAndOverlays(btn, spellID, key, iconTex, isReady, alwaysShow, wantGlow, slotIdx, isHero)
    if not btn then return end
    EnsurePCCHook()

    -- 1. Hotkey in top-right corner
    if btn.hotkey then
        local hk = P.GetSpellHotkey and P.GetSpellHotkey(spellID, key) or nil
        if (not hk or hk == "") and P.preview and slotIdx then
            hk = tostring(slotIdx)
        end
        btn.hotkey:SetText(hk or "")
        btn.hotkey:SetShown(hk ~= nil and hk ~= "")
    end

    -- 2. Power Cast Count in bottom-left corner (via shared PowerCastCount engine)
    local pcc = GetPCC()
    local baseCount = P.db and P.db.castCountFontSize or 10
    local countSize = isHero and ScaleHeroFont(baseCount, 1.2) or baseCount
    local countPad = isHero and 6 or 2
    if pcc and type(pcc.CreateExternalOverlay) == "function" and type(pcc.UpdateExternalOverlay) == "function" then
        if not btn.castCountOverlay and btn.textOverlay then
            btn.castCountOverlay = pcc.CreateExternalOverlay(btn.textOverlay, { fontSize = countSize, x = countPad, y = countPad })
        elseif btn.castCountOverlay and btn.castCountOverlay.fontSize ~= countSize and type(pcc.SetExternalOverlayFontSize) == "function" then
            pcc.SetExternalOverlayFontSize(btn.castCountOverlay, countSize)
        end
        if btn.castCountOverlay then
            if P.Integer(spellID) and spellID > 0 then
                pcc.UpdateExternalOverlay(btn.castCountOverlay, spellID)
            else
                btn.castCountOverlay.hasPublicCount = false
                btn.castCountOverlay:Hide()
            end
        end
    elseif btn.castCountOverlay then
        btn.castCountOverlay:Hide()
    end

    -- 3. Out-of-mana & usability / target-threshold desaturated grey-out (public + combat secret-safe step curves)
    local mode, pType, reqCost, maxP = "ok"
    local useState, thresh = "ok"
    if not P.preview and P.Integer(spellID) and spellID > 0 then
        mode, pType, reqCost, maxP = GetSlotOOMState(spellID)
        useState, thresh = GetSlotUsabilityState(spellID, key)
    end
    if mode == "oom" or useState == "unusable" then
        btn.isOOM = (mode == "oom")
        btn.isUnusable = (useState == "unusable")
        if btn.oomIcon then
            btn.oomIcon:SetAlpha(0)
            btn.oomIcon:Hide()
        end
        if btn.unusableIcon then
            btn.unusableIcon:SetAlpha(0)
            btn.unusableIcon:Hide()
        end
        P.Method(btn.icon, "SetDesaturated", true)
        if isReady then
            P.Method(btn.icon, "SetVertexColor", 0.48, 0.50, 0.56, 1)
        else
            P.Method(btn.icon, "SetVertexColor", 0.36, 0.38, 0.44, 1)
        end
        if btn.readyGlowHost then btn.readyGlowHost:SetAlpha(1) end
        if btn.readyGlowUsableHost then btn.readyGlowUsableHost:SetAlpha(1) end
        if btn.activeBorderPowerHost then btn.activeBorderPowerHost:SetAlpha(mode == "oom" and 0 or 1) end
        if btn.activeBorderHost then btn.activeBorderHost:SetAlpha(useState == "unusable" and 0 or 1) end
        SetReadyGlowVisible(btn, false)
    else
        P.Method(btn.icon, "SetDesaturated", false)
        if isReady then
            P.Method(btn.icon, "SetVertexColor", 1, 1, 1, 1)
        elseif alwaysShow then
            P.Method(btn.icon, "SetVertexColor", 0.55, 0.55, 0.58, 1)
        else
            P.Method(btn.icon, "SetVertexColor", 1, 1, 1, 1)
        end

        if mode == "secret" and type(UnitPowerPercent) == "function" then
            local curves = GetOOMCurves(reqCost, maxP)
            if curves then
                btn.isOOM = "secret"
                if btn.oomIcon then
                    btn.oomIcon:SetTexture(iconTex or 134400)
                    btn.oomIcon:Show()
                    local alpha = P.SafeCall(UnitPowerPercent, "player", pType, false, curves.oomAlpha)
                    if alpha ~= nil then P.Method(btn.oomIcon, "SetAlpha", alpha) end
                end
                local fundedAlpha = P.SafeCall(UnitPowerPercent, "player", pType, false, curves.fundedAlpha)
                if btn.activeBorderPowerHost and fundedAlpha ~= nil then
                    P.Method(btn.activeBorderPowerHost, "SetAlpha", fundedAlpha)
                end
                if btn.readyGlowHost then
                    if isReady and wantGlow and fundedAlpha ~= nil then
                        P.Method(btn.readyGlowHost, "SetAlpha", fundedAlpha)
                    else
                        btn.readyGlowHost:SetAlpha(1)
                    end
                end
            else
                btn.isOOM = false
                if btn.oomIcon then btn.oomIcon:SetAlpha(0); btn.oomIcon:Hide() end
                if btn.activeBorderPowerHost then btn.activeBorderPowerHost:SetAlpha(1) end
                if btn.readyGlowHost then btn.readyGlowHost:SetAlpha(1) end
            end
        else
            btn.isOOM = false
            if btn.oomIcon then btn.oomIcon:SetAlpha(0); btn.oomIcon:Hide() end
            if btn.activeBorderPowerHost then btn.activeBorderPowerHost:SetAlpha(1) end
            if btn.readyGlowHost then btn.readyGlowHost:SetAlpha(1) end
        end

        if useState == "secret_threshold" and thresh and type(UnitHealthPercent) == "function" then
            local tCurves = GetThresholdCurves(thresh.percent, thresh.below)
            if tCurves then
                btn.isUnusable = "secret"
                if btn.unusableIcon then
                    btn.unusableIcon:SetTexture(iconTex or 134400)
                    btn.unusableIcon:Show()
                    local uAlpha = P.SafeCall(UnitHealthPercent, "target", true, tCurves.unusableAlpha)
                    if uAlpha ~= nil then P.Method(btn.unusableIcon, "SetAlpha", uAlpha) end
                end
                local okAlpha = P.SafeCall(UnitHealthPercent, "target", true, tCurves.usableAlpha)
                if btn.activeBorderHost and okAlpha ~= nil then
                    P.Method(btn.activeBorderHost, "SetAlpha", okAlpha)
                end
                if btn.readyGlowUsableHost then
                    if isReady and wantGlow and okAlpha ~= nil then
                        P.Method(btn.readyGlowUsableHost, "SetAlpha", okAlpha)
                    else
                        btn.readyGlowUsableHost:SetAlpha(1)
                    end
                end
            else
                btn.isUnusable = false
                if btn.unusableIcon then btn.unusableIcon:SetAlpha(0); btn.unusableIcon:Hide() end
                if btn.activeBorderHost then btn.activeBorderHost:SetAlpha(1) end
                if btn.readyGlowUsableHost then btn.readyGlowUsableHost:SetAlpha(1) end
            end
        else
            btn.isUnusable = false
            if btn.unusableIcon then btn.unusableIcon:SetAlpha(0); btn.unusableIcon:Hide() end
            if btn.activeBorderHost then btn.activeBorderHost:SetAlpha(1) end
            if btn.readyGlowUsableHost then btn.readyGlowUsableHost:SetAlpha(1) end
        end

        SetReadyGlowVisible(btn, isReady and wantGlow)
    end
end

function P.RefreshFocusedSlot()
    if not hud or not hud.focusBox or not hud.focusSlot or not P.db then return end
    if P.db.viewMode ~= 3 then
        hud.focusBox:Hide()
        return
    end
    hud.focusBox:Show()
    local slot = hud.focusSlot
    local entry = P.GetFocusedSpellEntry and P.GetFocusedSpellEntry() or nil
    local now = P.Read(GetTime) or 0
    local showFallbackText = ShowFallbackTimerText()
    local heroCdSize = ScaleHeroFont(P.db.cooldownFontSize or 13, 1.45)

    if entry then
        local spellID = entry.spellID or (P.byKey[entry.key] and P.byKey[entry.key].id) or nil
        slot.hasFocused = true
        slot.entryKey = entry.key
        slot.entrySpellID = spellID
        slot.entryIcon = entry.icon or 134400
        slot.isReady = entry.isReady == true
        slot.icon:SetTexture(slot.entryIcon)
        if entry.isReady == true then
            P.Method(slot.cooldown, "Clear")
            slot.cooldown:Hide()
            slot.timerText:Hide()
        else
            local usedObj = entry.durationObj and P.Method(slot.cooldown, "SetCooldownFromDurationObject", entry.durationObj)
            if usedObj then
                slot.cooldown:Show()
                if slot.cooldown._appliedFontSize ~= heroCdSize then ApplyCooldownFontSize(slot.cooldown, heroCdSize) end
            elseif entry.start and entry.duration and entry.duration > 0 then
                P.Method(slot.cooldown, "SetCooldown", entry.start, entry.duration)
                slot.cooldown:Show()
                if slot.cooldown._appliedFontSize ~= heroCdSize then ApplyCooldownFontSize(slot.cooldown, heroCdSize) end
            else
                slot.cooldown:Hide()
            end
            if showFallbackText and entry.expiresAt and not entry.durationObj then
                slot.timerText:SetText(P.FormatDurationShort(entry.expiresAt - now))
                slot.timerText:Show()
            else
                slot.timerText:Hide()
            end
        end
        ApplySlotPowerAndOverlays(slot, spellID, entry.key, slot.entryIcon, entry.isReady == true, true, false, "F", true)
        ApplyTalentBorder(slot.talentFrame, true)
    else
        slot.hasFocused = false
        slot.entryKey = nil
        slot.entrySpellID = nil
        slot.entryIcon = nil
        slot.isReady = nil
        slot.isOOM = nil
        slot.isUnusable = nil
        slot.icon:SetTexture(FOCUS_PLACEHOLDER_ICON)
        P.Method(slot.icon, "SetDesaturated", true)
        P.Method(slot.icon, "SetVertexColor", 0.60, 0.62, 0.68, 0.55)
        if slot.oomIcon then slot.oomIcon:SetAlpha(0); slot.oomIcon:Hide() end
        if slot.unusableIcon then slot.unusableIcon:SetAlpha(0); slot.unusableIcon:Hide() end
        if slot.activeBorderPowerHost then slot.activeBorderPowerHost:SetAlpha(1) end
        if slot.activeBorderHost then slot.activeBorderHost:SetAlpha(1) end
        P.Method(slot.cooldown, "Clear")
        slot.cooldown:Hide()
        slot.timerText:Hide()
        if slot.hotkey then slot.hotkey:Hide() end
        if slot.castCountOverlay then slot.castCountOverlay:Hide() end
        ApplyTalentBorder(slot.talentFrame, false)
    end
    slot:Show()
end

function P.RefreshSlotPowerOverlays()
    if not hud or not P.db then return end
    local alwaysShow = P.db.alwaysShowSpells == true
    local wantGlow = alwaysShow and (P.db.readyGlow == true)
    for i = 1, MAX_POOL do
        local btn = hud.cdSlots[i]
        if btn and btn:IsShown() and btn.entryKey then
            ApplySlotPowerAndOverlays(btn, btn.entrySpellID, btn.entryKey, btn.entryIcon, btn.isReady == true, alwaysShow, wantGlow, i, false)
        end
    end
    if P.db.viewMode == 3 and hud.focusSlot and hud.focusSlot.hasFocused and hud.focusSlot.entryKey then
        local f = hud.focusSlot
        ApplySlotPowerAndOverlays(f, f.entrySpellID, f.entryKey, f.entryIcon, f.isReady == true, true, false, "F", true)
    end
end

function P.RefreshHUD()
    if not hud or not P.db then return end
    P.RefreshSeal()
    P.RefreshFocusedSlot()
    local slots = P.GetOrderedCooldownSlots()
    local maxSlots = P.db.maxSlots
    local alwaysShow = P.db.alwaysShowSpells == true
    local wantGlow = alwaysShow and (P.db.readyGlow == true)
    local now = P.Read(GetTime) or 0
    local showFallbackText = ShowFallbackTimerText()

    for i = 1, MAX_POOL do
        local btn = hud.cdSlots[i]
        local entry = (i <= maxSlots) and slots[i] or nil
        if entry then
            local spellID = entry.spellID or (P.byKey[entry.key] and P.byKey[entry.key].id) or nil
            btn.entryKey = entry.key
            btn.entrySpellID = spellID
            btn.entryIcon = entry.icon or 134400
            btn.isReady = entry.isReady == true
            btn.icon:SetTexture(btn.entryIcon)
            if entry.isReady == true then
                P.Method(btn.cooldown, "Clear")
                btn.cooldown:Hide()
                btn.timerText:Hide()
            else
                local cdSize = P.db and P.db.cooldownFontSize or 13
                local usedObj = entry.durationObj and P.Method(btn.cooldown, "SetCooldownFromDurationObject", entry.durationObj)
                if usedObj then
                    btn.cooldown:Show()
                    if btn.cooldown._appliedFontSize ~= cdSize then ApplyCooldownFontSize(btn.cooldown, cdSize) end
                elseif entry.start and entry.duration and entry.duration > 0 then
                    P.Method(btn.cooldown, "SetCooldown", entry.start, entry.duration)
                    btn.cooldown:Show()
                    if btn.cooldown._appliedFontSize ~= cdSize then ApplyCooldownFontSize(btn.cooldown, cdSize) end
                else
                    btn.cooldown:Hide()
                end
                if showFallbackText and entry.expiresAt and not entry.durationObj then
                    btn.timerText:SetText(P.FormatDurationShort(entry.expiresAt - now))
                    btn.timerText:Show()
                else
                    btn.timerText:Hide()
                end
            end
            ApplySlotPowerAndOverlays(btn, spellID, entry.key, btn.entryIcon, entry.isReady == true, alwaysShow, wantGlow, i)
            btn:Show()
        else
            btn.entryKey = nil
            btn.entrySpellID = nil
            btn.entryIcon = nil
            btn.isReady = nil
            btn.isOOM = nil
            btn.isUnusable = nil
            if btn.oomIcon then btn.oomIcon:SetAlpha(0); btn.oomIcon:Hide() end
            if btn.unusableIcon then btn.unusableIcon:SetAlpha(0); btn.unusableIcon:Hide() end
            if btn.hotkey then btn.hotkey:Hide() end
            if btn.castCountOverlay then btn.castCountOverlay:Hide() end
            if btn.readyGlowHost then btn.readyGlowHost:SetAlpha(1) end
            if btn.readyGlowUsableHost then btn.readyGlowUsableHost:SetAlpha(1) end
            SetReadyGlowVisible(btn, false)
            btn:Hide()
        end
    end
end

function P.CaptureVerticalCenterOffset()
    if not hud or not P.db then return end
    local _, cy = P.Read(hud.GetCenter, hud)
    local uy
    if UIParent then
        local _, y = P.Read(UIParent.GetCenter, UIParent)
        uy = y
    end
    local scale = P.Read(hud.GetScale, hud) or P.db.scale or 1
    if P.Number(cy) and P.Number(uy) and P.Number(scale) and scale > 0 then
        P.db.y = math.floor((cy - (uy / scale)) + 0.5)
        return
    end
    local pt, _, relPt, _, y = hud:GetPoint(1)
    if P.Text(pt) and P.Text(relPt) and pt == "CENTER" and relPt == "CENTER" and P.Number(y) then
        P.db.y = math.floor(y + 0.5)
    end
end

function P.ApplyPosition()
    if not hud or not P.db then return end
    if IsProtectedInCombat(hud) then
        P.pendingCombatSync = true
        return
    end
    hud:ClearAllPoints()
    if P.db.forceCentered == true then
        hud:SetPoint("CENTER", UIParent, "CENTER", P.db.centerOffset or 0, P.db.y or 0)
    else
        hud:SetPoint(P.db.point, UIParent, P.db.relativePoint, P.db.x, P.db.y)
    end
end

function P.ApplyLayout()
    if not hud or not P.db then return end
    local hudProtected = IsProtectedInCombat(hud) or IsProtectedInCombat(hud.sealBox) or IsProtectedInCombat(hud.sealSocket)
    if hudProtected then
        P.pendingCombatSync = true
        P.RefreshPodBorders()
        if P.ApplyTextSizes then P.ApplyTextSizes() end
        return
    end
    local maxSlots = P.db.maxSlots
    local horiz = P.db.horizontalMode == true
    local viewMode = P.db.viewMode or 1
    local isHero = (viewMode == 2 or viewMode == 3)
    local subPad = GetSubPad()
    local slotGap = GetSlotGap()
    local subSpan = ICON_SIZE + subPad * 2
    local cdSpan = maxSlots * ICON_SIZE + (maxSlots - 1) * slotGap + subPad * 2

    -- Toggle compact full-hull vs Mode 2/3 split barHull + protruding hero pods
    hud.bg:SetShown(not isHero)
    SetBorderEdgesShown(hud.outerBorder, not isHero)
    SetBorderEdgesShown(hud.innerBorder, not isHero)
    hud.topStripe:SetShown(not isHero)
    for _, t in ipairs(hud.cornerTicks or {}) do t:SetShown(not isHero) end
    if hud.barHull then hud.barHull:SetShown(isHero) end

    local sealSize = isHero and HERO_ICON_SIZE or ICON_SIZE
    hud.sealSocket:SetSize(sealSize, sealSize)
    if hud.nativeSealButton then
        if P.IsInCombat() or IsForbiddenObj(hud.nativeSealButton) then
            P.pendingCombatSync = true
        else
            hud.nativeSealButton:SetSize(sealSize, sealSize)
        end
    end

    hud.sealBox:ClearAllPoints()
    hud.cdBox:ClearAllPoints()
    if hud.barHull then hud.barHull:ClearAllPoints() end
    if hud.focusBox then hud.focusBox:ClearAllPoints() end

    if not isHero then
        if hud.focusBox then hud.focusBox:Hide() end
        hud.sealBox:SetPoint("TOPLEFT", hud, "TOPLEFT", OUTER_PAD, -OUTER_PAD)
        if horiz then
            local totalW = OUTER_PAD + subSpan + SUB_GAP + cdSpan + OUTER_PAD
            local totalH = subSpan + OUTER_PAD * 2
            hud:SetSize(totalW, totalH)
            hud.sealBox:SetSize(subSpan, subSpan)
            hud.cdBox:SetSize(cdSpan, subSpan)
            hud.cdBox:SetPoint("TOPLEFT", hud.sealBox, "TOPRIGHT", SUB_GAP, 0)
        else
            local totalW = subSpan + OUTER_PAD * 2
            local totalH = OUTER_PAD + subSpan + SUB_GAP + cdSpan + OUTER_PAD
            hud:SetSize(totalW, totalH)
            hud.sealBox:SetSize(subSpan, subSpan)
            hud.cdBox:SetSize(subSpan, cdSpan)
            hud.cdBox:SetPoint("TOPLEFT", hud.sealBox, "BOTTOMLEFT", 0, -SUB_GAP)
        end
    else
        hud.sealBox:SetSize(HERO_POD_SPAN, HERO_POD_SPAN)
        if hud.focusBox then
            hud.focusBox:SetSize(HERO_POD_SPAN, HERO_POD_SPAN)
            hud.focusSlot:SetSize(HERO_ICON_SIZE, HERO_ICON_SIZE)
        end
        if horiz then
            local barW = cdSpan + OUTER_PAD * 2
            local barH = subSpan + OUTER_PAD * 2
            local totalH = math.max(HERO_POD_SPAN, barH)
            local totalW = (viewMode == 3)
                and (HERO_POD_SPAN + barW + HERO_POD_SPAN - HERO_TUCK * 2)
                or (HERO_POD_SPAN + barW - HERO_TUCK)
            hud:SetSize(totalW, totalH)
            hud.sealBox:SetPoint("LEFT", hud, "LEFT", 0, 0)
            hud.barHull:SetSize(barW, barH)
            hud.barHull:SetPoint("LEFT", hud.sealBox, "RIGHT", -HERO_TUCK, 0)
            hud.cdBox:SetSize(cdSpan, subSpan)
            hud.cdBox:SetPoint("CENTER", hud.barHull, "CENTER", 0, 0)
            if hud.focusBox then
                hud.focusBox:SetPoint("LEFT", hud.barHull, "RIGHT", -HERO_TUCK, 0)
                hud.focusBox:SetShown(viewMode == 3)
            end
        else
            local barW = subSpan + OUTER_PAD * 2
            local barH = cdSpan + OUTER_PAD * 2
            local totalW = math.max(HERO_POD_SPAN, barW)
            local totalH = (viewMode == 3)
                and (HERO_POD_SPAN + barH + HERO_POD_SPAN - HERO_TUCK * 2)
                or (HERO_POD_SPAN + barH - HERO_TUCK)
            hud:SetSize(totalW, totalH)
            hud.sealBox:SetPoint("TOP", hud, "TOP", 0, 0)
            hud.barHull:SetSize(barW, barH)
            hud.barHull:SetPoint("TOP", hud.sealBox, "BOTTOM", 0, HERO_TUCK)
            hud.cdBox:SetSize(subSpan, cdSpan)
            hud.cdBox:SetPoint("CENTER", hud.barHull, "CENTER", 0, 0)
            if hud.focusBox then
                hud.focusBox:SetPoint("TOP", hud.barHull, "BOTTOM", 0, HERO_TUCK)
                hud.focusBox:SetShown(viewMode == 3)
            end
        end
    end

    for i = 1, MAX_POOL do
        local slot = hud.cdSlots[i]
        slot:ClearAllPoints()
        if horiz then
            slot:SetPoint("LEFT", hud.cdBox, "LEFT", subPad + (i - 1) * (ICON_SIZE + slotGap), 0)
        else
            slot:SetPoint("TOP", hud.cdBox, "TOP", 0, -(subPad + (i - 1) * (ICON_SIZE + slotGap)))
        end
    end

    ApplyPodGeometry(hud.sealSocket, sealSize, isHero)
    ApplyPodGeometry(hud.fallbackSeal, sealSize, isHero)
    if hud.nativeSealButton then
        if P.IsInCombat() or IsForbiddenObj(hud.nativeSealButton) then
            P.pendingCombatSync = true
        else
            ApplyPodGeometry(hud.nativeSealButton, sealSize, isHero)
        end
    end
    if hud.focusSlot then
        ApplyPodGeometry(hud.focusSlot, HERO_ICON_SIZE, true)
    end
    P.RefreshPodBorders()

    hud:SetScale(P.db.scale)
    P.ApplyPosition()
    if P.ApplyTextSizes then P.ApplyTextSizes() end
end

function P.ApplyTextSizes()
    if not hud or not P.db then return end
    local cdSize = P.db.cooldownFontSize or 13
    local countSize = P.db.castCountFontSize or 10
    local hkSize = P.db.hotkeyFontSize or 10
    local isHero = IsHeroViewMode()
    local sealCdSize = isHero and ScaleHeroFont(cdSize, 1.45) or cdSize
    local heroCdSize = ScaleHeroFont(cdSize, 1.45)
    local heroCountSize = ScaleHeroFont(countSize, 1.2)
    local heroHkSize = ScaleHeroFont(hkSize, 1.2)

    if hud.fallbackSeal then
        if hud.fallbackSeal.timerText then
            hud.fallbackSeal.timerText:SetFont(FONT_PATH, sealCdSize, "OUTLINE")
        end
        if hud.fallbackSeal.cooldown then
            ApplyCooldownFontSize(hud.fallbackSeal.cooldown, sealCdSize)
        end
    end
    if hud.nativeSealButton then
        if P.IsInCombat() or IsForbiddenObj(hud.nativeSealButton) or IsForbiddenObj(hud.nativeSealButton.cooldown) then
            P.pendingCombatSync = true
        elseif hud.nativeSealButton.cooldown then
            ApplyCooldownFontSize(hud.nativeSealButton.cooldown, sealCdSize)
        end
    end
    local pcc = GetPCC()
    for _, slot in ipairs(hud.cdSlots or {}) do
        if slot.timerText then
            slot.timerText:SetFont(FONT_PATH, cdSize, "OUTLINE")
        end
        if slot.cooldown then
            ApplyCooldownFontSize(slot.cooldown, cdSize)
        end
        if slot.hotkey then
            slot.hotkey:SetFont(FONT_PATH, hkSize, "OUTLINE")
        end
        if slot.castCountOverlay and pcc and type(pcc.SetExternalOverlayFontSize) == "function" then
            pcc.SetExternalOverlayFontSize(slot.castCountOverlay, countSize)
        end
    end
    if hud.focusSlot then
        local f = hud.focusSlot
        if f.timerText then f.timerText:SetFont(FONT_PATH, heroCdSize, "OUTLINE") end
        if f.cooldown then ApplyCooldownFontSize(f.cooldown, heroCdSize) end
        if f.hotkey then f.hotkey:SetFont(FONT_PATH, heroHkSize, "OUTLINE") end
        if f.castCountOverlay and pcc and type(pcc.SetExternalOverlayFontSize) == "function" then
            pcc.SetExternalOverlayFontSize(f.castCountOverlay, heroCountSize)
        end
    end
end

function P.SyncVisibility(instant)
    if not hud or not P.db then return end
    local shouldExist = P.db.enabled == true and (P.IsPaladin() or P.preview == true)
    local mapBlocked = IsFullscreenMapOpen()
    local inCombat = P.IsInCombat()
    local stateHidden = false
    if P.preview ~= true then
        if P.db.showOnlyWhenActive == true then
            stateHidden = not (P.HasActiveSeal() or P.HasActiveCooldown())
        elseif P.db.autoHideOOC == true then
            stateHidden = not inCombat
        end
    end

    if not shouldExist then
        StopFade()
        fadeTarget = 0
        visibilityReady = true
        if not inCombat then hud:Hide() end
        hud:SetAlpha(0)
        hud:EnableMouse(false)
        return
    end

    if not inCombat and not hud:IsShown() then
        hud:Show()
    end

    if mapBlocked or stateHidden then
        hud:EnableMouse(false)
        ApplyAlphaTarget(0, instant)
    else
        hud:EnableMouse(not P.db.locked)
        ApplyAlphaTarget(1, instant)
    end
    visibilityReady = true
end

local function CreateCooldownSlot(parent)
    local slot = CreateFrame("Frame", nil, parent)
    slot:SetSize(ICON_SIZE, ICON_SIZE)
    slot:EnableMouse(false)

    slot.bg = Fill(slot, "BACKGROUND", C.black, 0)
    slot.bg:SetAllPoints()
    slot.border = Border(slot, C.border, 1, "BORDER", 0)
    slot.accentEdge = Fill(slot, "OVERLAY", C.accentDim, 2)
    slot.accentEdge:SetPoint("BOTTOMLEFT", slot, "BOTTOMLEFT", 1, 1)
    slot.accentEdge:SetPoint("BOTTOMRIGHT", slot, "BOTTOMRIGHT", -1, 1)
    slot.accentEdge:SetHeight(1)

    slot.icon = slot:CreateTexture(nil, "ARTWORK", nil, 0)
    slot.icon:SetPoint("TOPLEFT", slot, "TOPLEFT", 1, -1)
    slot.icon:SetPoint("BOTTOMRIGHT", slot, "BOTTOMRIGHT", -1, 1)
    P.Method(slot.icon, "SetTexCoord", 0.08, 0.92, 0.08, 0.92)

    -- Combat secret-power desaturated OOM overlay driven by UnitPowerPercent step curve.
    slot.oomIcon = slot:CreateTexture(nil, "ARTWORK", nil, 1)
    slot.oomIcon:SetPoint("TOPLEFT", slot, "TOPLEFT", 1, -1)
    slot.oomIcon:SetPoint("BOTTOMRIGHT", slot, "BOTTOMRIGHT", -1, 1)
    P.Method(slot.oomIcon, "SetTexCoord", 0.08, 0.92, 0.08, 0.92)
    P.Method(slot.oomIcon, "SetDesaturated", true)
    P.Method(slot.oomIcon, "SetVertexColor", 0.45, 0.48, 0.55, 1)
    slot.oomIcon:SetAlpha(0)
    slot.oomIcon:Hide()

    -- Combat secret-target-HP desaturated unusable overlay driven by UnitHealthPercent step curve.
    slot.unusableIcon = slot:CreateTexture(nil, "ARTWORK", nil, 2)
    slot.unusableIcon:SetPoint("TOPLEFT", slot, "TOPLEFT", 1, -1)
    slot.unusableIcon:SetPoint("BOTTOMRIGHT", slot, "BOTTOMRIGHT", -1, 1)
    P.Method(slot.unusableIcon, "SetTexCoord", 0.08, 0.92, 0.08, 0.92)
    P.Method(slot.unusableIcon, "SetDesaturated", true)
    P.Method(slot.unusableIcon, "SetVertexColor", 0.45, 0.48, 0.55, 1)
    slot.unusableIcon:SetAlpha(0)
    slot.unusableIcon:Hide()

    slot.cooldown = CreateFrame("Cooldown", nil, slot, "CooldownFrameTemplate")
    ConfigureCooldown(slot.cooldown, false)

    -- Subtle Flight Deck ready-to-cast glow (nested power + usability hosts so secret curves compose cleanly).
    local glowHost = CreateFrame("Frame", nil, slot)
    glowHost:SetAllPoints(slot)
    glowHost:EnableMouse(false)
    if glowHost.SetFrameLevel and slot.GetFrameLevel then
        pcall(glowHost.SetFrameLevel, glowHost, (slot:GetFrameLevel() or 1) + 2)
    end
    slot.readyGlowHost = glowHost

    local glowUsableHost = CreateFrame("Frame", nil, glowHost)
    glowUsableHost:SetAllPoints(slot)
    glowUsableHost:EnableMouse(false)
    if glowUsableHost.SetFrameLevel and glowHost.GetFrameLevel then
        pcall(glowUsableHost.SetFrameLevel, glowUsableHost, (glowHost:GetFrameLevel() or 1) + 1)
    end
    slot.readyGlowUsableHost = glowUsableHost

    local glow = CreateFrame("Frame", nil, glowUsableHost)
    glow:SetPoint("TOPLEFT", slot, "TOPLEFT", -1, 1)
    glow:SetPoint("BOTTOMRIGHT", slot, "BOTTOMRIGHT", 1, -1)
    glow:EnableMouse(false)
    if glow.SetFrameLevel and glowUsableHost.GetFrameLevel then
        pcall(glow.SetFrameLevel, glow, (glowUsableHost:GetFrameLevel() or 1) + 1)
    end
    glow.outer = Border(glow, { C.accent[1], C.accent[2], C.accent[3], 0.42 }, 1, "OVERLAY", 0, 1)
    glow.inner = Border(glow, { C.accentBright[1], C.accentBright[2], C.accentBright[3], 0.72 }, 1, "OVERLAY", 1, 2)
    glow.sheen = Fill(glow, "OVERLAY", { C.accentBright[1], C.accentBright[2], C.accentBright[3], 0.14 }, 1)
    glow.sheen:SetPoint("TOPLEFT", glow, "TOPLEFT", 2, -2)
    glow.sheen:SetPoint("TOPRIGHT", glow, "TOPRIGHT", -2, -2)
    glow.sheen:SetHeight(6)
    glow.wash = Fill(glow, "OVERLAY", { C.accent[1], C.accent[2], C.accent[3], 0.08 }, 0)
    glow.wash:SetPoint("TOPLEFT", glow, "TOPLEFT", 2, -2)
    glow.wash:SetPoint("BOTTOMRIGHT", glow, "BOTTOMRIGHT", -2, 2)
    for _, tex in ipairs({
        glow.outer.top, glow.outer.bottom, glow.outer.left, glow.outer.right,
        glow.inner.top, glow.inner.bottom, glow.inner.left, glow.inner.right,
        glow.sheen, glow.wash,
    }) do
        P.Method(tex, "SetBlendMode", "ADD")
    end
    if type(glow.CreateAnimationGroup) == "function" then
        local okAnim, ag = pcall(glow.CreateAnimationGroup, glow)
        if okAnim and ag then
            P.Method(ag, "SetLooping", "BOUNCE")
            local okA, alphaAnim = pcall(ag.CreateAnimation, ag, "Alpha")
            if okA and alphaAnim then
                P.Method(alphaAnim, "SetFromAlpha", 0.55)
                P.Method(alphaAnim, "SetToAlpha", 1.0)
                P.Method(alphaAnim, "SetDuration", 1.35)
                P.Method(alphaAnim, "SetSmoothing", "IN_OUT")
            end
            glow.pulse = ag
        end
    end
    glow:Hide()
    slot.readyGlow = glow

    -- Dedicated text overlay strictly above cooldown swipe & ready glow (hotkey, cast count, fallback timer).
    local textOverlay = CreateFrame("Frame", nil, slot)
    textOverlay:SetAllPoints(slot)
    textOverlay:EnableMouse(false)
    if textOverlay.SetFrameLevel and slot.GetFrameLevel then
        pcall(textOverlay.SetFrameLevel, textOverlay, (slot:GetFrameLevel() or 1) + 5)
    end
    slot.textOverlay = textOverlay

    local timer = textOverlay:CreateFontString(nil, "OVERLAY")
    timer:SetFont(FONT_PATH, 13, "OUTLINE")
    timer:SetPoint("CENTER", textOverlay, "CENTER", 0, 0)
    timer:SetTextColor(1, 1, 1, 1)
    timer:Hide()
    slot.timerText = timer

    local hotkey = textOverlay:CreateFontString(nil, "OVERLAY")
    hotkey:SetFont(FONT_PATH, 10, "OUTLINE")
    hotkey:SetPoint("TOPRIGHT", textOverlay, "TOPRIGHT", -2, -2)
    hotkey:SetJustifyH("RIGHT")
    hotkey:SetWordWrap(false)
    hotkey:SetTextColor(0.86, 0.88, 0.92, 1)
    P.Method(hotkey, "SetShadowColor", 0, 0, 0, 1)
    P.Method(hotkey, "SetShadowOffset", 1, -1)
    hotkey:Hide()
    slot.hotkey = hotkey

    P.OnTheme(function()
        ApplySlotBorderStyle(slot)
    end)
    ApplySlotBorderStyle(slot)

    slot:Hide()
    return slot
end

function P.InitHUD()
    if hud then return hud end
    hud = CreateFrame("Frame", "PaladinHUDFrame", UIParent)
    hud:SetFrameStrata("MEDIUM")
    hud:SetFrameLevel(10)
    hud:SetClampedToScreen(true)
    hud:SetMovable(true)
    hud:RegisterForDrag("LeftButton")

    -- Outer forged obsidian vertical hull.
    hud.bg = Fill(hud, "BACKGROUND", C.hull, 0)
    hud.bg:SetAllPoints()
    hud.outerBorder = Border(hud, C.black, 1, "BORDER", 0, 0)
    hud.innerBorder = Border(hud, C.border, 1, "BORDER", 1, 1)

    hud.topStripe = Fill(hud, "OVERLAY", C.accent, 2)
    hud.topStripe:SetPoint("TOPLEFT", hud, "TOPLEFT", 1, -1)
    hud.topStripe:SetPoint("TOPRIGHT", hud, "TOPRIGHT", -1, -1)
    hud.topStripe:SetHeight(2)

    -- Subtle internal corner calibration ticks.
    local ticks = {}
    for _, spec in ipairs({
        { "TOPLEFT", 2, -3 }, { "TOPRIGHT", -2, -3 },
        { "BOTTOMLEFT", 2, 2 }, { "BOTTOMRIGHT", -2, 2 },
    }) do
        local h = Fill(hud, "OVERLAY", C.accentDim, 3)
        h:SetPoint(spec[1], hud, spec[1], spec[2], spec[3]); h:SetSize(4, 1)
        local v = Fill(hud, "OVERLAY", C.accentDim, 3)
        v:SetPoint(spec[1], hud, spec[1], spec[2], spec[3]); v:SetSize(1, 4)
        ticks[#ticks + 1] = h; ticks[#ticks + 1] = v
    end
    hud.cornerTicks = ticks

    -- Mode 2/3 middle spells bar hull (tightly wraps cdBox behind protruding Hero Pods).
    local barHull = CreateFrame("Frame", nil, hud)
    barHull:EnableMouse(false)
    if barHull.SetFrameLevel and hud.GetFrameLevel then
        pcall(barHull.SetFrameLevel, barHull, (hud:GetFrameLevel() or 10) + 1)
    end
    barHull.bg = Fill(barHull, "BACKGROUND", C.hull, 0)
    barHull.bg:SetAllPoints()
    barHull.outerBorder = Border(barHull, C.black, 1, "BORDER", 0, 0)
    barHull.innerBorder = Border(barHull, C.border, 1, "BORDER", 1, 1)
    barHull.topStripe = Fill(barHull, "OVERLAY", C.accent, 2)
    barHull.topStripe:SetPoint("TOPLEFT", barHull, "TOPLEFT", 1, -1)
    barHull.topStripe:SetPoint("TOPRIGHT", barHull, "TOPRIGHT", -1, -1)
    barHull.topStripe:SetHeight(2)
    local barTicks = {}
    for _, spec in ipairs({
        { "TOPLEFT", 2, -3 }, { "TOPRIGHT", -2, -3 },
        { "BOTTOMLEFT", 2, 2 }, { "BOTTOMRIGHT", -2, 2 },
    }) do
        local h = Fill(barHull, "OVERLAY", C.accentDim, 3)
        h:SetPoint(spec[1], barHull, spec[1], spec[2], spec[3]); h:SetSize(4, 1)
        local v = Fill(barHull, "OVERLAY", C.accentDim, 3)
        v:SetPoint(spec[1], barHull, spec[1], spec[2], spec[3]); v:SetSize(1, 4)
        barTicks[#barTicks + 1] = h; barTicks[#barTicks + 1] = v
    end
    barHull.cornerTicks = barTicks
    barHull:Hide()
    hud.barHull = barHull

    -- Top/Left Subframe: Active Seal Bay (sits above barHull so Hero Pod bevel cleanly overlaps the bar edge).
    local sealBox = CreateFrame("Frame", nil, hud)
    sealBox:SetPoint("TOPLEFT", hud, "TOPLEFT", OUTER_PAD, -OUTER_PAD)
    sealBox:EnableMouse(false)
    if sealBox.SetFrameLevel and hud.GetFrameLevel then
        pcall(sealBox.SetFrameLevel, sealBox, (hud:GetFrameLevel() or 10) + 3)
    end
    hud.sealBox = sealBox

    local sealSocket = CreateFrame("Frame", nil, sealBox)
    sealSocket:SetSize(ICON_SIZE, ICON_SIZE)
    sealSocket:SetPoint("CENTER", sealBox, "CENTER", 0, 0)
    sealSocket:EnableMouse(false)

    -- Inactive Seal state: desaturated last-used Seal icon (defaults to Seal of Righteousness) in muted grey octagon.
    sealSocket.emptyBg = Fill(sealSocket, "BACKGROUND", C.black, 0)
    sealSocket.emptyBg:SetPoint("TOPLEFT", sealSocket, "TOPLEFT", SEAL_ICON_INSET, -SEAL_ICON_INSET)
    sealSocket.emptyBg:SetPoint("BOTTOMRIGHT", sealSocket, "BOTTOMRIGHT", -SEAL_ICON_INSET, SEAL_ICON_INSET)
    sealSocket.emptyIcon = sealSocket:CreateTexture(nil, "ARTWORK", nil, 0)
    sealSocket.emptyIcon:SetPoint("TOPLEFT", sealSocket, "TOPLEFT", SEAL_ICON_INSET, -SEAL_ICON_INSET)
    sealSocket.emptyIcon:SetPoint("BOTTOMRIGHT", sealSocket, "BOTTOMRIGHT", -SEAL_ICON_INSET, SEAL_ICON_INSET)
    sealSocket.emptyIcon:SetTexture(P.GetInactiveSealIcon and P.GetInactiveSealIcon() or "Interface\\Icons\\Ability_ThunderBolt")
    P.Method(sealSocket.emptyIcon, "SetTexCoord", 0.08, 0.92, 0.08, 0.92)
    P.Method(sealSocket.emptyIcon, "SetDesaturated", true)
    P.Method(sealSocket.emptyIcon, "SetVertexColor", 0.72, 0.72, 0.75, 0.92)
    sealSocket.cornerCaps = AddCornerCaps(sealSocket, sealSocket, "OVERLAY", 1)
    sealSocket.emptyFrame = CreateOctagonBorder(sealSocket, "OVERLAY", 2)
    LayoutOctagonBorder(sealSocket.emptyFrame, sealSocket, ICON_SIZE, false)
    ApplyTalentBorder(sealSocket.emptyFrame, false)
    hud.sealSocket = sealSocket

    -- Fallback / Preview Seal display inside sealSocket (gold talent square above translucent cooldown swipe).
    local fb = CreateFrame("Frame", nil, sealSocket)
    fb:SetAllPoints(sealSocket)
    fb:EnableMouse(false)
    if fb.SetFrameLevel and sealSocket.GetFrameLevel then
        pcall(fb.SetFrameLevel, fb, (sealSocket:GetFrameLevel() or 1) + 2)
    end
    fb.bg = Fill(fb, "BACKGROUND", C.black, 0)
    fb.bg:SetPoint("TOPLEFT", fb, "TOPLEFT", SEAL_ICON_INSET, -SEAL_ICON_INSET)
    fb.bg:SetPoint("BOTTOMRIGHT", fb, "BOTTOMRIGHT", -SEAL_ICON_INSET, SEAL_ICON_INSET)
    fb.icon = fb:CreateTexture(nil, "ARTWORK")
    fb.icon:SetPoint("TOPLEFT", fb, "TOPLEFT", SEAL_ICON_INSET, -SEAL_ICON_INSET)
    fb.icon:SetPoint("BOTTOMRIGHT", fb, "BOTTOMRIGHT", -SEAL_ICON_INSET, SEAL_ICON_INSET)
    P.Method(fb.icon, "SetTexCoord", 0.08, 0.92, 0.08, 0.92)
    fb.cooldown = CreateFrame("Cooldown", nil, fb, "CooldownFrameTemplate")
    ConfigureCooldown(fb.cooldown, true)
    P.Method(fb.cooldown, "SetSwipeColor", 0, 0, 0, 0.55)
    fb.cooldown:ClearAllPoints()
    fb.cooldown:SetPoint("TOPLEFT", fb, "TOPLEFT", SEAL_ICON_INSET, -SEAL_ICON_INSET)
    fb.cooldown:SetPoint("BOTTOMRIGHT", fb, "BOTTOMRIGHT", -SEAL_ICON_INSET, SEAL_ICON_INSET)
    fb.frameOverlay = CreateFrame("Frame", nil, fb)
    fb.frameOverlay:SetAllPoints(fb)
    fb.frameOverlay:EnableMouse(false)
    if fb.frameOverlay.SetFrameLevel and fb.GetFrameLevel then
        pcall(fb.frameOverlay.SetFrameLevel, fb.frameOverlay, (fb:GetFrameLevel() or 1) + 3)
    end
    fb.cornerCaps = AddCornerCaps(fb.frameOverlay, fb.frameOverlay, "OVERLAY", 1)
    fb.talentFrame = CreateOctagonBorder(fb.frameOverlay, "OVERLAY", 2)
    LayoutOctagonBorder(fb.talentFrame, fb.frameOverlay, ICON_SIZE, false)
    ApplyTalentBorder(fb.talentFrame, true)
    local fbText = CreateFrame("Frame", nil, fb)
    fbText:SetAllPoints(fb)
    fbText:EnableMouse(false)
    if fbText.SetFrameLevel and fb.GetFrameLevel then
        pcall(fbText.SetFrameLevel, fbText, (fb:GetFrameLevel() or 1) + 5)
    end
    fb.textOverlay = fbText
    fb.timerText = fbText:CreateFontString(nil, "OVERLAY")
    fb.timerText:SetFont(FONT_PATH, 13, "OUTLINE")
    fb.timerText:SetPoint("CENTER", fbText, "CENTER", 0, 0)
    fb.timerText:SetTextColor(1, 1, 1, 1)
    fb.timerText:Hide()
    fb:Hide()
    hud.fallbackSeal = fb

    -- Bottom/Right Subframe: Cooldown Well (up to maxSlots, default 5).
    local cdBox = CreateFrame("Frame", nil, hud)
    cdBox:SetPoint("TOPLEFT", sealBox, "BOTTOMLEFT", 0, -SUB_GAP)
    cdBox:EnableMouse(false)
    if cdBox.SetFrameLevel and hud.GetFrameLevel then
        pcall(cdBox.SetFrameLevel, cdBox, (hud:GetFrameLevel() or 10) + 2)
    end
    cdBox.bg = Fill(cdBox, "BACKGROUND", C.cdWell, 0)
    cdBox.bg:SetAllPoints()
    cdBox.border = Border(cdBox, C.hairline, 1, "BORDER", 0)
    hud.cdBox = cdBox

    hud.cdSlots = {}
    for i = 1, MAX_POOL do
        hud.cdSlots[i] = CreateCooldownSlot(cdBox)
    end

    -- Mode 3 Opposite Hero Pod: Focused Spell Bay (equal size to Large Seal pod).
    local focusBox = CreateFrame("Frame", nil, hud)
    focusBox:SetSize(HERO_POD_SPAN, HERO_POD_SPAN)
    focusBox:EnableMouse(false)
    if focusBox.SetFrameLevel and hud.GetFrameLevel then
        pcall(focusBox.SetFrameLevel, focusBox, (hud:GetFrameLevel() or 10) + 3)
    end
    focusBox:Hide()
    hud.focusBox = focusBox

    local focusSlot = CreateFrame("Frame", nil, focusBox)
    focusSlot:SetSize(HERO_ICON_SIZE, HERO_ICON_SIZE)
    focusSlot:SetPoint("CENTER", focusBox, "CENTER", 0, 0)
    focusSlot:EnableMouse(false)
    focusSlot.bg = Fill(focusSlot, "BACKGROUND", C.black, 0)
    focusSlot.icon = focusSlot:CreateTexture(nil, "ARTWORK", nil, 0)
    P.Method(focusSlot.icon, "SetTexCoord", 0.08, 0.92, 0.08, 0.92)
    focusSlot.oomIcon = focusSlot:CreateTexture(nil, "ARTWORK", nil, 1)
    P.Method(focusSlot.oomIcon, "SetTexCoord", 0.08, 0.92, 0.08, 0.92)
    P.Method(focusSlot.oomIcon, "SetDesaturated", true)
    P.Method(focusSlot.oomIcon, "SetVertexColor", 0.45, 0.48, 0.55, 1)
    focusSlot.oomIcon:SetAlpha(0)
    focusSlot.oomIcon:Hide()
    focusSlot.unusableIcon = focusSlot:CreateTexture(nil, "ARTWORK", nil, 2)
    P.Method(focusSlot.unusableIcon, "SetTexCoord", 0.08, 0.92, 0.08, 0.92)
    P.Method(focusSlot.unusableIcon, "SetDesaturated", true)
    P.Method(focusSlot.unusableIcon, "SetVertexColor", 0.45, 0.48, 0.55, 1)
    focusSlot.unusableIcon:SetAlpha(0)
    focusSlot.unusableIcon:Hide()
    focusSlot.cooldown = CreateFrame("Cooldown", nil, focusSlot, "CooldownFrameTemplate")
    ConfigureCooldown(focusSlot.cooldown, false)
    P.Method(focusSlot.cooldown, "SetSwipeColor", 0, 0, 0, 0.55)

    local fOverlay = CreateFrame("Frame", nil, focusSlot)
    fOverlay:SetAllPoints(focusSlot)
    fOverlay:EnableMouse(false)
    if fOverlay.SetFrameLevel and focusSlot.GetFrameLevel then
        pcall(fOverlay.SetFrameLevel, fOverlay, (focusSlot:GetFrameLevel() or 1) + 3)
    end
    focusSlot.frameOverlay = fOverlay
    focusSlot.cornerCaps = AddCornerCaps(fOverlay, fOverlay, "OVERLAY", 1)
    focusSlot.inactiveFrame = CreateOctagonBorder(fOverlay, "OVERLAY", 1)
    local fPowerHost = CreateFrame("Frame", nil, fOverlay)
    fPowerHost:SetAllPoints(fOverlay)
    fPowerHost:EnableMouse(false)
    focusSlot.activeBorderPowerHost = fPowerHost
    local fUsableHost = CreateFrame("Frame", nil, fPowerHost)
    fUsableHost:SetAllPoints(fOverlay)
    fUsableHost:EnableMouse(false)
    focusSlot.activeBorderHost = fUsableHost
    focusSlot.talentFrame = CreateOctagonBorder(fUsableHost, "OVERLAY", 2)
    ApplyPodGeometry(focusSlot, HERO_ICON_SIZE, true)
    ApplyTalentBorder(focusSlot.inactiveFrame, false)
    ApplyTalentBorder(focusSlot.talentFrame, false)

    local fText = CreateFrame("Frame", nil, focusSlot)
    fText:SetAllPoints(focusSlot)
    fText:EnableMouse(false)
    if fText.SetFrameLevel and focusSlot.GetFrameLevel then
        pcall(fText.SetFrameLevel, fText, (focusSlot:GetFrameLevel() or 1) + 6)
    end
    focusSlot.textOverlay = fText
    focusSlot.timerText = fText:CreateFontString(nil, "OVERLAY")
    focusSlot.timerText:SetFont(FONT_PATH, 19, "OUTLINE")
    focusSlot.timerText:SetPoint("CENTER", fText, "CENTER", 0, 0)
    focusSlot.timerText:SetTextColor(1, 1, 1, 1)
    focusSlot.timerText:Hide()
    focusSlot.hotkey = fText:CreateFontString(nil, "OVERLAY")
    focusSlot.hotkey:SetFont(FONT_PATH, 12, "OUTLINE")
    focusSlot.hotkey:SetPoint("TOPRIGHT", fText, "TOPRIGHT", -6, -6)
    focusSlot.hotkey:SetJustifyH("RIGHT")
    focusSlot.hotkey:SetWordWrap(false)
    focusSlot.hotkey:SetTextColor(0.86, 0.88, 0.92, 1)
    P.Method(focusSlot.hotkey, "SetShadowColor", 0, 0, 0, 1)
    P.Method(focusSlot.hotkey, "SetShadowOffset", 1, -1)
    focusSlot.hotkey:Hide()
    hud.focusSlot = focusSlot

    P.OnTheme(function()
        hud.topStripe:SetColorTexture(unpack(C.accent))
        barHull.topStripe:SetColorTexture(unpack(C.accent))
        local r, g, b, a = unpack(C.accentDim)
        for _, t in ipairs(ticks) do t:SetColorTexture(r, g, b, a) end
        for _, t in ipairs(barTicks) do t:SetColorTexture(r, g, b, a) end
        P.RefreshPodBorders()
    end)

    hud:SetScript("OnDragStart", function(self)
        if P.db and not P.db.locked and not IsProtectedInCombat(self) then
            self._dragging = true
            self:StartMoving()
        end
    end)
    hud:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        if not self._dragging then return end
        self._dragging = nil
        if P.db and P.db.forceCentered == true then
            P.CaptureVerticalCenterOffset()
            P.db.point = "CENTER"
            P.db.relativePoint = "CENTER"
            P.db.x = P.db.centerOffset or 0
            P.ApplyPosition()
            return
        end
        local pt, _, relPt, x, y = self:GetPoint(1)
        if P.db and P.Text(pt) and P.Text(relPt) and P.Number(x) and P.Number(y) then
            P.db.point = pt
            P.db.relativePoint = relPt
            P.db.x = math.floor(x + 0.5)
            P.db.y = math.floor(y + 0.5)
        end
    end)
    hud:SetScript("OnMouseUp", function(_, button)
        if button == "RightButton" and P.OpenSettings then
            P.OpenSettings()
        end
    end)
    hud:SetScript("OnEnter", function(self)
        if P.db and not P.db.locked and GameTooltip and not (GameTooltip.IsForbidden and GameTooltip:IsForbidden()) then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText("Paladin HUD", 1, 1, 1)
            local dragHint = (P.db.forceCentered == true)
                and "Drag vertically to move  |  Right-click for Settings"
                or "Drag to move  |  Right-click for Settings"
            GameTooltip:AddLine(dragHint, 0.72, 0.76, 0.82, true)
            GameTooltip:Show()
        end
    end)
    hud:SetScript("OnLeave", function(self)
        if GameTooltip and not (GameTooltip.IsForbidden and GameTooltip:IsForbidden()) and GameTooltip:GetOwner() == self then
            GameTooltip:Hide()
        end
    end)

    P.hud = hud
    P.HookWorldMap()
    P.EnsureNativeSeal()
    P.ApplyLayout()
    P.SyncVisibility(true)
    P.RefreshHUD()
    return hud
end
