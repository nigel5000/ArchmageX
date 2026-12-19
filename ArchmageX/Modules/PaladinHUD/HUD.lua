-- Paladin HUD vertical display frame: top active Seal bay + bottom stacking cooldown well.
local _, _AMX = ...
local P = _AMX and _AMX.Module and _AMX.Module("PaladinHUD") or _AMX
local unpack = unpack or table.unpack
local FONT_PATH = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"

local ICON_SIZE = 38
local SUB_PAD = 4
local OUTER_PAD = 4
local SUB_GAP = 5
local SLOT_GAP = 4
local MAX_POOL = 10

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

local function ConfigureCooldown(cd, reverse)
    cd:SetAllPoints()
    P.Method(cd, "EnableMouse", false)
    P.Method(cd, "SetDrawSwipe", true)
    P.Method(cd, "SetReverse", reverse == true)
    P.Method(cd, "SetDrawEdge", false)
    P.Method(cd, "SetHideCountdownNumbers", false)
    P.Method(cd, "SetMinimumCountdownDuration", 0)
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

            local border = Border(button, C.accentDim, 1, "OVERLAY", 0, 2)
            P.OnTheme(function() border:SetColor(C.accentDim) end)

            local icon = button:CreateTexture(nil, "ARTWORK")
            icon:SetPoint("TOPLEFT", button, "TOPLEFT", 1, -1)
            icon:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -1, 1)
            P.Method(icon, "SetTexCoord", 0.08, 0.92, 0.08, 0.92)
            P.Method(button, "SetIcon", icon)

            local cd = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
            ConfigureCooldown(cd, true)
            P.Method(button, "SetDurationCooldown", cd)

            if hud then hud.nativeSealButton = button end
            if type(button.HookScript) == "function" then
                pcall(button.HookScript, button, "OnShow", function() if P.SyncVisibility then P.SyncVisibility() end end)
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
        local usedObj = seal.durationObj and P.Method(fb.cooldown, "SetCooldownFromDurationObject", seal.durationObj)
        if usedObj then
            fb.cooldown:Show()
        elseif seal.duration > 0 and seal.start > 0 then
            P.Method(fb.cooldown, "SetCooldown", seal.start, seal.duration)
            fb.cooldown:Show()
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
            btn.entryKey = entry.key
            btn.isReady = entry.isReady == true
            btn.icon:SetTexture(entry.icon or 134400)
            if entry.isReady == true then
                P.Method(btn.icon, "SetVertexColor", 1, 1, 1, 1)
                P.Method(btn.cooldown, "Clear")
                btn.cooldown:Hide()
                btn.timerText:Hide()
                SetReadyGlowVisible(btn, wantGlow)
            else
                if alwaysShow then
                    P.Method(btn.icon, "SetVertexColor", 0.55, 0.55, 0.58, 1)
                else
                    P.Method(btn.icon, "SetVertexColor", 1, 1, 1, 1)
                end
                SetReadyGlowVisible(btn, false)
                local usedObj = entry.durationObj and P.Method(btn.cooldown, "SetCooldownFromDurationObject", entry.durationObj)
                if usedObj then
                    btn.cooldown:Show()
                elseif entry.start and entry.duration and entry.duration > 0 then
                    P.Method(btn.cooldown, "SetCooldown", entry.start, entry.duration)
                    btn.cooldown:Show()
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
            btn:Show()
        else
            btn.entryKey = nil
            btn.isReady = nil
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
    local subSpan = ICON_SIZE + SUB_PAD * 2
    local cdSpan = maxSlots * ICON_SIZE + (maxSlots - 1) * SLOT_GAP + SUB_PAD * 2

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
            slot:SetPoint("LEFT", hud.cdBox, "LEFT", SUB_PAD + (i - 1) * (ICON_SIZE + SLOT_GAP), 0)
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
            slot:SetPoint("TOP", hud.cdBox, "TOP", 0, -(SUB_PAD + (i - 1) * (ICON_SIZE + SLOT_GAP)))
        end
    end
    hud:SetScale(P.db.scale)
    P.ApplyPosition()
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

    slot.icon = slot:CreateTexture(nil, "ARTWORK")
    slot.icon:SetPoint("TOPLEFT", slot, "TOPLEFT", 1, -1)
    slot.icon:SetPoint("BOTTOMRIGHT", slot, "BOTTOMRIGHT", -1, 1)
    P.Method(slot.icon, "SetTexCoord", 0.08, 0.92, 0.08, 0.92)

    slot.cooldown = CreateFrame("Cooldown", nil, slot, "CooldownFrameTemplate")
    ConfigureCooldown(slot.cooldown, false)

    local timer = slot:CreateFontString(nil, "OVERLAY")
    timer:SetFont(FONT_PATH, 13, "OUTLINE")
    timer:SetPoint("CENTER", slot, "CENTER", 0, 0)
    timer:SetTextColor(1, 1, 1, 1)
    timer:Hide()
    slot.timerText = timer

    -- Subtle Flight Deck ready-to-cast glow (used in Always Show mode when readyGlow is enabled).
    local glow = CreateFrame("Frame", nil, slot)
    glow:SetPoint("TOPLEFT", slot, "TOPLEFT", -1, 1)
    glow:SetPoint("BOTTOMRIGHT", slot, "BOTTOMRIGHT", 1, -1)
    glow:EnableMouse(false)
    if glow.SetFrameLevel and slot.GetFrameLevel then
        pcall(glow.SetFrameLevel, glow, (slot:GetFrameLevel() or 1) + 3)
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

    -- Top Subframe: Active Seal Bay (blank when no seal active).
    local sealBox = CreateFrame("Frame", nil, hud)
    sealBox:SetPoint("TOPLEFT", hud, "TOPLEFT", OUTER_PAD, -OUTER_PAD)
    sealBox:EnableMouse(false)
    sealBox.bg = Fill(sealBox, "BACKGROUND", C.well, 0)
    sealBox.bg:SetAllPoints()
    sealBox.border = Border(sealBox, C.hairline, 1, "BORDER", 0)
    sealBox.topAccent = Fill(sealBox, "BORDER", C.accentDim, 2)
    sealBox.topAccent:SetPoint("TOPLEFT", sealBox, "TOPLEFT", 1, -1)
    sealBox.topAccent:SetPoint("TOPRIGHT", sealBox, "TOPRIGHT", -1, -1)
    sealBox.topAccent:SetHeight(1)
    hud.sealBox = sealBox

    local sealSocket = CreateFrame("Frame", nil, sealBox)
    sealSocket:SetSize(ICON_SIZE, ICON_SIZE)
    sealSocket:SetPoint("CENTER", sealBox, "CENTER", 0, 0)
    sealSocket:EnableMouse(false)
    hud.sealSocket = sealSocket

    -- Fallback / Preview Seal display inside sealSocket.
    local fb = CreateFrame("Frame", nil, sealSocket)
    fb:SetAllPoints(sealSocket)
    fb:EnableMouse(false)
    fb.border = Border(fb, C.accentDim, 1, "OVERLAY", 0, 2)
    fb.icon = fb:CreateTexture(nil, "ARTWORK")
    fb.icon:SetPoint("TOPLEFT", fb, "TOPLEFT", 1, -1)
    fb.icon:SetPoint("BOTTOMRIGHT", fb, "BOTTOMRIGHT", -1, 1)
    P.Method(fb.icon, "SetTexCoord", 0.08, 0.92, 0.08, 0.92)
    fb.cooldown = CreateFrame("Cooldown", nil, fb, "CooldownFrameTemplate")
    ConfigureCooldown(fb.cooldown, true)
    fb.timerText = fb:CreateFontString(nil, "OVERLAY")
    fb.timerText:SetFont(FONT_PATH, 13, "OUTLINE")
    fb.timerText:SetPoint("CENTER", fb, "CENTER", 0, 0)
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
        sealBox.topAccent:SetColorTexture(unpack(C.accentDim))
        fb.border:SetColor(C.accentDim)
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
