-- Paladin HUD vertical display frame: top active Seal bay + bottom stacking cooldown well.
local _, _AMX = ...
local P = _AMX and _AMX.Module and _AMX.Module("PaladinHUD") or _AMX
local unpack = unpack or table.unpack
local FONT_PATH = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"

local ICON_SIZE = 38
local OUTER_PAD = 4
local SUB_GAP = 2
local SLOT_GAP = 4
local MAX_POOL = 10

local SEAL_PLACEHOLDER_ICON = "Interface\\Icons\\Spell_Holy_RetributionAura"
local TALENT_GRAY_ATLASES = { "talents-node-square-gray", "talents-node-square-locked" }
local TALENT_GOLD_ATLASES = { "talents-node-square-yellow", "talents-node-square-gold", "talents-node-square-maxed" }
local TALENT_FRAME_OUTSET = 3.5
local SEAL_ICON_INSET = 1.5
local SEAL_CORNER_CAP = 4.3

local function GetSubPad()
    local pad = P.db and P.Number(P.db.buttonPadding) and P.db.buttonPadding or 1
    return 1 + math.max(0, math.min(10, math.floor(pad + 0.5)))
end

local function PickAtlas(candidates)
    if C_Texture and type(C_Texture.GetAtlasInfo) == "function" then
        for _, name in ipairs(candidates) do
            if P.Read(C_Texture.GetAtlasInfo, name) then
                return name
            end
        end
    end
    return candidates[1]
end

local function AnchorTalentFrame(tex, parent)
    tex:ClearAllPoints()
    tex:SetPoint("TOPLEFT", parent, "TOPLEFT", -TALENT_FRAME_OUTSET, TALENT_FRAME_OUTSET)
    tex:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", TALENT_FRAME_OUTSET, -TALENT_FRAME_OUTSET)
end

local function ApplyTalentBorder(tex, isGold)
    local atlas = PickAtlas(isGold and TALENT_GOLD_ATLASES or TALENT_GRAY_ATLASES)
    tex.talentAtlas = atlas
    local ok = tex.SetAtlas and pcall(tex.SetAtlas, tex, atlas, false)
    if not ok then
        if isGold then
            tex:SetColorTexture(0.95, 0.78, 0.20, 0.90)
        else
            tex:SetColorTexture(0.45, 0.48, 0.54, 0.85)
        end
    end
end

local DEFAULT_ACCENT = { r = 0.910, g = 0.129, b = 0.153 }
local C = {
    black        = { 0.000, 0.000, 0.000, 1.00 },
    hull         = { 0.031, 0.035, 0.043, 0.88 },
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
    chrome       = { 0.051, 0.057, 0.071, 1.00 },
    card         = { 0.071, 0.078, 0.094, 0.96 },
    cardHover    = { 0.114, 0.086, 0.102, 1.00 },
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
    sheen        = { 1.000, 1.000, 1.000, 0.05 },
}
P.C = C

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
    SetRGBA(C.cardHover,    0.071 + r * 0.046, 0.078 + g * 0.038, 0.094 + b * 0.042, 1.00)
    SetRGBA(C.btnHover,     0.112 + r * 0.056, 0.118 + g * 0.048, 0.136 + b * 0.050, 1.00)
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

local function ShowFallbackTimerText()
    if type(GetCVarBool) == "function" then
        local on = P.Read(GetCVarBool, "countdownForCooldowns")
        if P.Public(on) and on == false then return true end
    end
    return false
end

local function ApplyCooldownFontSize(cd, size)
    if not cd or not P.Number(size) then return end
    local applied = false
    if type(cd.GetCountdownFontString) == "function" then
        local fs = P.Read(cd.GetCountdownFontString, cd)
        if fs and type(fs.SetFont) == "function" then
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
                if r and type(r.GetObjectType) == "function" and P.Read(r.GetObjectType, r) == "FontString"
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
            button:ClearAllPoints()
            button:SetAllPoints(container)
            button:SetSize(ICON_SIZE, ICON_SIZE)
            P.Method(button, "EnableMouse", false)

            local bg = Fill(button, "BACKGROUND", C.black, 0)
            bg:SetPoint("TOPLEFT", button, "TOPLEFT", SEAL_ICON_INSET, -SEAL_ICON_INSET)
            bg:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -SEAL_ICON_INSET, SEAL_ICON_INSET)

            local icon = button:CreateTexture(nil, "ARTWORK")
            icon:SetPoint("TOPLEFT", button, "TOPLEFT", SEAL_ICON_INSET, -SEAL_ICON_INSET)
            icon:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -SEAL_ICON_INSET, SEAL_ICON_INSET)
            P.Method(icon, "SetTexCoord", 0.08, 0.92, 0.08, 0.92)
            P.Method(button, "SetIcon", icon)

            local cd = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
            ConfigureCooldown(cd, true)
            P.Method(cd, "SetSwipeColor", 0, 0, 0, 0.55)
            cd:ClearAllPoints()
            cd:SetPoint("TOPLEFT", button, "TOPLEFT", SEAL_ICON_INSET, -SEAL_ICON_INSET)
            cd:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -SEAL_ICON_INSET, SEAL_ICON_INSET)
            P.Method(button, "SetDurationCooldown", cd)
            button.cooldown = cd

            local frameOverlay = CreateFrame("Frame", nil, button)
            frameOverlay:SetAllPoints(button)
            frameOverlay:EnableMouse(false)
            if frameOverlay.SetFrameLevel and button.GetFrameLevel then
                pcall(frameOverlay.SetFrameLevel, frameOverlay, (button:GetFrameLevel() or 1) + 3)
            end
            button.cornerCaps = AddCornerCaps(frameOverlay, frameOverlay, "OVERLAY", 1)
            local talentFrame = frameOverlay:CreateTexture(nil, "OVERLAY", nil, 2)
            AnchorTalentFrame(talentFrame, frameOverlay)
            ApplyTalentBorder(talentFrame, true)
            button.frameOverlay = frameOverlay
            button.talentFrame = talentFrame

            if hud then hud.nativeSealButton = button end
            if type(button.HookScript) == "function" then
                pcall(button.HookScript, button, "OnShow", function()
                    local cdSize = P.db and P.db.cooldownFontSize or 13
                    if button.cooldown and button.cooldown._appliedFontSize ~= cdSize then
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

function P.RefreshSeal()
    if not hud then return end
    local fb = hud.fallbackSeal
    if P.preview then
        if hud.nativeSeal then hud.nativeSeal:Hide() end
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
        if not hud.nativeSeal:IsShown() then hud.nativeSeal:Show() end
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

-- Shared PowerCastCount bridge + secret-safe OOM state & combat step curves.
local pccHooked = false
local oomCurves = {}

local function GetPCC()
    return _AMX and _AMX.Module and _AMX.Module("PowerCastCount") or nil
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

local function ApplySlotPowerAndOverlays(btn, spellID, key, iconTex, isReady, alwaysShow, wantGlow, slotIdx)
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
    local countSize = P.db and P.db.castCountFontSize or 10
    if pcc and type(pcc.CreateExternalOverlay) == "function" and type(pcc.UpdateExternalOverlay) == "function" then
        if not btn.castCountOverlay and btn.textOverlay then
            btn.castCountOverlay = pcc.CreateExternalOverlay(btn.textOverlay, { fontSize = countSize, x = 2, y = 2 })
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

    -- 3. Out-of-mana desaturated grey-out (public + combat secret-safe step curves)
    local mode, pType, reqCost, maxP = "ok"
    if not P.preview and P.Integer(spellID) and spellID > 0 then
        mode, pType, reqCost, maxP = GetSlotOOMState(spellID)
    end
    if mode == "oom" then
        btn.isOOM = true
        if btn.oomIcon then
            btn.oomIcon:SetAlpha(0)
            btn.oomIcon:Hide()
        end
        P.Method(btn.icon, "SetDesaturated", true)
        if isReady then
            P.Method(btn.icon, "SetVertexColor", 0.48, 0.50, 0.56, 1)
        else
            P.Method(btn.icon, "SetVertexColor", 0.36, 0.38, 0.44, 1)
        end
        if btn.readyGlowHost then btn.readyGlowHost:SetAlpha(1) end
        SetReadyGlowVisible(btn, false)
    elseif mode == "secret" and type(UnitPowerPercent) == "function" then
        local curves = GetOOMCurves(reqCost, maxP)
        if curves then
            btn.isOOM = "secret"
            P.Method(btn.icon, "SetDesaturated", false)
            if isReady then
                P.Method(btn.icon, "SetVertexColor", 1, 1, 1, 1)
            elseif alwaysShow then
                P.Method(btn.icon, "SetVertexColor", 0.55, 0.55, 0.58, 1)
            else
                P.Method(btn.icon, "SetVertexColor", 1, 1, 1, 1)
            end
            if btn.oomIcon then
                btn.oomIcon:SetTexture(iconTex or 134400)
                btn.oomIcon:Show()
                local alpha = P.SafeCall(UnitPowerPercent, "player", pType, false, curves.oomAlpha)
                if alpha ~= nil then P.Method(btn.oomIcon, "SetAlpha", alpha) end
            end
            if isReady and wantGlow then
                SetReadyGlowVisible(btn, true)
                if btn.readyGlowHost then
                    local gAlpha = P.SafeCall(UnitPowerPercent, "player", pType, false, curves.fundedAlpha)
                    if gAlpha ~= nil then P.Method(btn.readyGlowHost, "SetAlpha", gAlpha) end
                end
            else
                if btn.readyGlowHost then btn.readyGlowHost:SetAlpha(1) end
                SetReadyGlowVisible(btn, false)
            end
        else
            btn.isOOM = false
            if btn.oomIcon then btn.oomIcon:SetAlpha(0); btn.oomIcon:Hide() end
            P.Method(btn.icon, "SetDesaturated", false)
            if btn.readyGlowHost then btn.readyGlowHost:SetAlpha(1) end
            SetReadyGlowVisible(btn, isReady and wantGlow)
        end
    else
        btn.isOOM = false
        if btn.oomIcon then
            btn.oomIcon:SetAlpha(0)
            btn.oomIcon:Hide()
        end
        P.Method(btn.icon, "SetDesaturated", false)
        if isReady then
            P.Method(btn.icon, "SetVertexColor", 1, 1, 1, 1)
        elseif alwaysShow then
            P.Method(btn.icon, "SetVertexColor", 0.55, 0.55, 0.58, 1)
        else
            P.Method(btn.icon, "SetVertexColor", 1, 1, 1, 1)
        end
        if btn.readyGlowHost then btn.readyGlowHost:SetAlpha(1) end
        SetReadyGlowVisible(btn, isReady and wantGlow)
    end
end

function P.RefreshSlotPowerOverlays()
    if not hud or not P.db then return end
    local alwaysShow = P.db.alwaysShowSpells == true
    local wantGlow = alwaysShow and (P.db.readyGlow == true)
    for i = 1, MAX_POOL do
        local btn = hud.cdSlots[i]
        if btn and btn:IsShown() and btn.entryKey then
            ApplySlotPowerAndOverlays(btn, btn.entrySpellID, btn.entryKey, btn.entryIcon, btn.isReady == true, alwaysShow, wantGlow, i)
        end
    end
end

function P.RefreshHUD()
    if not hud or not P.db then return end
    P.RefreshSeal()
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
            if btn.oomIcon then btn.oomIcon:SetAlpha(0); btn.oomIcon:Hide() end
            if btn.hotkey then btn.hotkey:Hide() end
            if btn.castCountOverlay then btn.castCountOverlay:Hide() end
            if btn.readyGlowHost then btn.readyGlowHost:SetAlpha(1) end
            SetReadyGlowVisible(btn, false)
            btn:Hide()
        end
    end
end

function P.ApplyPosition()
    if not hud or not P.db then return end
    hud:ClearAllPoints()
    hud:SetPoint(P.db.point, UIParent, P.db.relativePoint, P.db.x, P.db.y)
end

function P.ApplyLayout()
    if not hud or not P.db then return end
    local maxSlots = P.db.maxSlots
    local horiz = P.db.horizontalMode == true
    local subPad = GetSubPad()
    local subSpan = ICON_SIZE + subPad * 2
    local cdSpan = maxSlots * ICON_SIZE + (maxSlots - 1) * SLOT_GAP + subPad * 2

    hud.cdBox:ClearAllPoints()
    if horiz then
        local totalW = OUTER_PAD + subSpan + SUB_GAP + cdSpan + OUTER_PAD
        local totalH = subSpan + OUTER_PAD * 2
        hud:SetSize(totalW, totalH)
        hud.sealBox:SetSize(subSpan, subSpan)
        hud.cdBox:SetSize(cdSpan, subSpan)
        hud.cdBox:SetPoint("TOPLEFT", hud.sealBox, "TOPRIGHT", SUB_GAP, 0)
        for i = 1, MAX_POOL do
            local slot = hud.cdSlots[i]
            slot:ClearAllPoints()
            slot:SetPoint("LEFT", hud.cdBox, "LEFT", subPad + (i - 1) * (ICON_SIZE + SLOT_GAP), 0)
        end
    else
        local totalW = subSpan + OUTER_PAD * 2
        local totalH = OUTER_PAD + subSpan + SUB_GAP + cdSpan + OUTER_PAD
        hud:SetSize(totalW, totalH)
        hud.sealBox:SetSize(subSpan, subSpan)
        hud.cdBox:SetSize(subSpan, cdSpan)
        hud.cdBox:SetPoint("TOPLEFT", hud.sealBox, "BOTTOMLEFT", 0, -SUB_GAP)
        for i = 1, MAX_POOL do
            local slot = hud.cdSlots[i]
            slot:ClearAllPoints()
            slot:SetPoint("TOP", hud.cdBox, "TOP", 0, -(subPad + (i - 1) * (ICON_SIZE + SLOT_GAP)))
        end
    end
    hud:SetScale(P.db.scale)
    P.ApplyPosition()
    if P.ApplyTextSizes then P.ApplyTextSizes() end
end

function P.ApplyTextSizes()
    if not hud or not P.db then return end
    local cdSize = P.db.cooldownFontSize or 13
    local countSize = P.db.castCountFontSize or 10
    local hkSize = P.db.hotkeyFontSize or 10
    if hud.fallbackSeal then
        if hud.fallbackSeal.timerText then
            hud.fallbackSeal.timerText:SetFont(FONT_PATH, cdSize, "OUTLINE")
        end
        if hud.fallbackSeal.cooldown then
            ApplyCooldownFontSize(hud.fallbackSeal.cooldown, cdSize)
        end
    end
    if hud.nativeSealButton and hud.nativeSealButton.cooldown then
        ApplyCooldownFontSize(hud.nativeSealButton.cooldown, cdSize)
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

    slot.cooldown = CreateFrame("Cooldown", nil, slot, "CooldownFrameTemplate")
    ConfigureCooldown(slot.cooldown, false)

    -- Subtle Flight Deck ready-to-cast glow (hosted so secret funded-alpha curves never fight pulse anim).
    local glowHost = CreateFrame("Frame", nil, slot)
    glowHost:SetAllPoints(slot)
    glowHost:EnableMouse(false)
    if glowHost.SetFrameLevel and slot.GetFrameLevel then
        pcall(glowHost.SetFrameLevel, glowHost, (slot:GetFrameLevel() or 1) + 2)
    end
    slot.readyGlowHost = glowHost

    local glow = CreateFrame("Frame", nil, glowHost)
    glow:SetPoint("TOPLEFT", slot, "TOPLEFT", -1, 1)
    glow:SetPoint("BOTTOMRIGHT", slot, "BOTTOMRIGHT", 1, -1)
    glow:EnableMouse(false)
    if glow.SetFrameLevel and glowHost.GetFrameLevel then
        pcall(glow.SetFrameLevel, glow, (glowHost:GetFrameLevel() or 1) + 1)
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
        slot.accentEdge:SetColorTexture(unpack(C.accentDim))
        glow.outer:SetColor({ C.accent[1], C.accent[2], C.accent[3], 0.42 })
        glow.inner:SetColor({ C.accentBright[1], C.accentBright[2], C.accentBright[3], 0.72 })
        glow.sheen:SetColorTexture(C.accentBright[1], C.accentBright[2], C.accentBright[3], 0.14)
        glow.wash:SetColorTexture(C.accent[1], C.accent[2], C.accent[3], 0.08)
    end)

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

    -- Top Subframe: Active Seal Bay (borderless layout container so the beveled talent octagon sits cleanly on the HUD hull).
    local sealBox = CreateFrame("Frame", nil, hud)
    sealBox:SetPoint("TOPLEFT", hud, "TOPLEFT", OUTER_PAD, -OUTER_PAD)
    sealBox:EnableMouse(false)
    hud.sealBox = sealBox

    local sealSocket = CreateFrame("Frame", nil, sealBox)
    sealSocket:SetSize(ICON_SIZE, ICON_SIZE)
    sealSocket:SetPoint("CENTER", sealBox, "CENTER", 0, 0)
    sealSocket:EnableMouse(false)

    -- Inactive Seal state: full-bounds desaturated Seal of Fury icon framed by Blizzard's grey talent square.
    sealSocket.emptyBg = Fill(sealSocket, "BACKGROUND", C.black, 0)
    sealSocket.emptyBg:SetPoint("TOPLEFT", sealSocket, "TOPLEFT", SEAL_ICON_INSET, -SEAL_ICON_INSET)
    sealSocket.emptyBg:SetPoint("BOTTOMRIGHT", sealSocket, "BOTTOMRIGHT", -SEAL_ICON_INSET, SEAL_ICON_INSET)
    sealSocket.emptyIcon = sealSocket:CreateTexture(nil, "ARTWORK", nil, 0)
    sealSocket.emptyIcon:SetPoint("TOPLEFT", sealSocket, "TOPLEFT", SEAL_ICON_INSET, -SEAL_ICON_INSET)
    sealSocket.emptyIcon:SetPoint("BOTTOMRIGHT", sealSocket, "BOTTOMRIGHT", -SEAL_ICON_INSET, SEAL_ICON_INSET)
    sealSocket.emptyIcon:SetTexture(SEAL_PLACEHOLDER_ICON)
    P.Method(sealSocket.emptyIcon, "SetTexCoord", 0.08, 0.92, 0.08, 0.92)
    P.Method(sealSocket.emptyIcon, "SetDesaturated", true)
    P.Method(sealSocket.emptyIcon, "SetVertexColor", 0.72, 0.72, 0.75, 0.92)
    sealSocket.cornerCaps = AddCornerCaps(sealSocket, sealSocket, "OVERLAY", 1)
    sealSocket.emptyFrame = sealSocket:CreateTexture(nil, "OVERLAY", nil, 2)
    AnchorTalentFrame(sealSocket.emptyFrame, sealSocket)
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
    fb.talentFrame = fb.frameOverlay:CreateTexture(nil, "OVERLAY", nil, 2)
    AnchorTalentFrame(fb.talentFrame, fb.frameOverlay)
    ApplyTalentBorder(fb.talentFrame, true)
    fb.timerText = fb.frameOverlay:CreateFontString(nil, "OVERLAY")
    fb.timerText:SetFont(FONT_PATH, 13, "OUTLINE")
    fb.timerText:SetPoint("CENTER", fb.frameOverlay, "CENTER", 0, 0)
    fb.timerText:SetTextColor(1, 1, 1, 1)
    fb.timerText:Hide()
    fb:Hide()
    hud.fallbackSeal = fb

    -- Bottom Subframe: Taller vertical Cooldown Well (up to maxSlots, default 5).
    local cdBox = CreateFrame("Frame", nil, hud)
    cdBox:SetPoint("TOPLEFT", sealBox, "BOTTOMLEFT", 0, -SUB_GAP)
    cdBox:EnableMouse(false)
    cdBox.bg = Fill(cdBox, "BACKGROUND", C.cdWell, 0)
    cdBox.bg:SetAllPoints()
    cdBox.border = Border(cdBox, C.hairline, 1, "BORDER", 0)
    hud.cdBox = cdBox

    hud.cdSlots = {}
    for i = 1, MAX_POOL do
        hud.cdSlots[i] = CreateCooldownSlot(cdBox)
    end

    P.OnTheme(function()
        hud.topStripe:SetColorTexture(unpack(C.accent))
        local r, g, b, a = unpack(C.accentDim)
        for _, t in ipairs(ticks) do t:SetColorTexture(r, g, b, a) end
    end)

    hud:SetScript("OnDragStart", function(self)
        if P.db and not P.db.locked then
            self._dragging = true
            self:StartMoving()
        end
    end)
    hud:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        if not self._dragging then return end
        self._dragging = nil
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
            GameTooltip:AddLine("Drag to move  |  Right-click for Settings", 0.72, 0.76, 0.82, true)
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
