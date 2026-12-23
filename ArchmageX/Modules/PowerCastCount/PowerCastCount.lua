-- Power Cast Count 0.2.12 for WoW: Forever 1.60.1.
-- Counts the casts funded by the spell's current primary-resource cost.
-- Reagent availability optionally caps that count. Cooldowns, regeneration,
-- charges and secondary power requirements remain outside it.
local ADDON_NAME, _AMX = ...
local PCC = _AMX and _AMX.Module and _AMX.Module("PowerCastCount") or {}
local MAX_CURVE_POINTS = 256
local MAX_DISPLAY_COUNT = 999
local defaults = { enabled = true, size = 14, x = 3, y = 3, color = "white", fractional = true, format = "decimal", hideFree = false, reagents = true }
local fractionFormats = { decimal = "%.1f", percent = "%d%%" }
local limits = { size = { 8, 30 }, x = { -24, 40 }, y = { -24, 40 } }
local groups = {
    { "ActionButton", 12 },
    { "MultiBarBottomLeftButton", 12 }, { "MultiBarBottomRightButton", 12 },
    { "MultiBarRightButton", 12 }, { "MultiBarLeftButton", 12 },
    { "MultiBar5Button", 12 }, { "MultiBar6Button", 12 }, { "MultiBar7Button", 12 },
    { "OverrideActionBarButton", 6 }, { "BonusActionButton", 12 },
}
local db
local ready = false
local queued = false
local overlays = {}
local externalOverlays = {}
local settingsListeners = {}
local curvesBySpell = {}
local discovered = 0
local lastDiagnostic = {}
local UpdateAll, QueueUpdate

local function Secret(value)
    return issecretvalue and issecretvalue(value) or false
end

local function Number(value)
    return not Secret(value) and type(value) == "number" and value == value and
        value > -math.huge and value < math.huge
end

local function Say(message)
    DEFAULT_CHAT_FRAME:AddMessage("|cff80d5ffPower Cast Count:|r " .. message)
end

local function LoadSettings()
    if type(PowerCastCountDB) ~= "table" then
        PowerCastCountDB = {}
    end
    db = PowerCastCountDB
    for key, value in pairs(defaults) do
        if Secret(db[key]) or type(db[key]) ~= type(value) then
            db[key] = value
        end
    end
    for key, range in pairs(limits) do
        if not Number(db[key]) or db[key] < range[1] or db[key] > range[2] then
            db[key] = defaults[key]
        end
    end
    if db.color ~= "white" and db.color ~= "power" then
        db.color = defaults.color
    end
    if db.format ~= "decimal" and db.format ~= "percent" then
        db.format = defaults.format
    end
end

local function CountColor(powerType)
    if db.color == "power" and type(PowerBarColor) == "table" then
        local color = PowerBarColor[powerType]
        if not Secret(color) and type(color) == "table" and
            Number(color.r) and Number(color.g) and Number(color.b) and
            color.r >= 0 and color.r <= 1 and color.g >= 0 and color.g <= 1 and color.b >= 0 and color.b <= 1 then
            return color.r, color.g, color.b
        end
    end
    return 1, 1, 1
end

local function LayoutLabel(overlay, text)
    local font = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
    text:SetFont(font, db.size, "OUTLINE")
    text:ClearAllPoints()
    text:SetPoint("BOTTOMLEFT", overlay, "BOTTOMLEFT", db.x, db.y)
    text:SetJustifyH("LEFT")
    text:SetShadowColor(0, 0, 0, 1)
    text:SetShadowOffset(1, -1)
end

local function Layout(overlay)
    for _, text in ipairs(overlay.countLabels) do
        LayoutLabel(overlay, text)
    end
    LayoutLabel(overlay, overlay.overflow)
    LayoutLabel(overlay, overlay.fraction)
end

local function LayoutExternalLabel(overlay, text)
    local activeDB = db or defaults
    local font = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
    local size = overlay.fontSize
        or (overlay.maxFontSize and math.min(activeDB.size, overlay.maxFontSize))
        or activeDB.size
    local ox = overlay.offsetX ~= nil and overlay.offsetX or activeDB.x
    local oy = overlay.offsetY ~= nil and overlay.offsetY or activeDB.y
    text:SetFont(font, size, "OUTLINE")
    text:ClearAllPoints()
    text:SetPoint("BOTTOMLEFT", overlay, "BOTTOMLEFT", ox, oy)
    text:SetJustifyH("LEFT")
    text:SetShadowColor(0, 0, 0, 1)
    text:SetShadowOffset(1, -1)
end

local function LayoutExternal(overlay)
    for _, text in ipairs(overlay.countLabels) do
        LayoutExternalLabel(overlay, text)
    end
    LayoutExternalLabel(overlay, overlay.overflow)
    LayoutExternalLabel(overlay, overlay.fraction)
end

local function NotifySettingsChanged()
    for _, overlay in ipairs(externalOverlays) do
        overlay.hasPublicCount = false
        LayoutExternal(overlay)
    end
    for _, fn in ipairs(settingsListeners) do
        pcall(fn)
    end
end

local function RegisterButton(button)
    if not button or overlays[button] or button:IsForbidden() then
        return
    end
    -- Inherit the button's native text layer: above its cooldown shading,
    -- while remaining below UI panels that cover the action bar.
    local overlayParent = button.TextOverlayContainer or button
    local overlay = CreateFrame("Frame", nil, overlayParent)
    overlay:SetAllPoints(button)
    overlay:EnableMouse(false)
    overlay.text = overlay:CreateFontString(nil, "OVERLAY")
    overlay.countLabels = { overlay.text }
    overlay.overflow = overlay:CreateFontString(nil, "OVERLAY")
    overlay.fraction = overlay:CreateFontString(nil, "OVERLAY")
    -- A new FontString must have a font before any text is assigned.
    Layout(overlay)
    overlay.overflow:SetText("999+")
    overlay.overflow:SetTextColor(1, 1, 1, 1)
    overlay:Hide()
    overlays[button] = overlay
    discovered = discovered + 1
    -- A post-hook only schedules work. It does not edit secure attributes,
    -- replace Blizzard functions or run display edits inside a secure update.
    if type(button.Update) == "function" then
        hooksecurefunc(button, "Update", QueueUpdate)
    end
    button:HookScript("OnShow", QueueUpdate)
end

local function ScanButtons()
    for _, group in ipairs(groups) do
        for index = 1, group[2] do
            RegisterButton(_G[group[1] .. index])
        end
    end
end

local function SpellForButton(button)
    local slot = button.action
    if not Number(slot) and button.GetAttribute then
        slot = button:GetAttribute("action")
    end
    if not Number(slot) or slot <= 0 then
        return nil
    end
    local kind, id = GetActionInfo(slot)
    if Secret(kind) or Secret(id) then
        return nil
    end
    local spell
    if kind == "spell" then
        spell = id
    elseif kind == "macro" then
        -- Ask the client which spell the macro currently represents.
        -- Do not parse or execute the macro body.
        if C_ActionBar and type(C_ActionBar.GetSpell) == "function" then
            spell = C_ActionBar.GetSpell(slot)
        end
        if not Number(spell) or spell <= 0 then
            if C_Macro and type(C_Macro.GetMacroSpell) == "function" then
                spell = C_Macro.GetMacroSpell(id)
            elseif type(GetMacroSpell) == "function" then
                spell = GetMacroSpell(id)
            end
        end
    else
        return nil
    end
    if not Number(spell) or spell <= 0 then
        return nil
    end
    if type(C_Spell.GetOverrideSpell) == "function" then
        local override = C_Spell.GetOverrideSpell(spell)
        if Number(override) and override > 0 then
            spell = override
        end
    end
    return spell
end

local function SelectCost(spell)
    local costs = C_Spell.GetSpellPowerCost(spell)
    if Secret(costs) then
        return nil, "restricted-cost"
    end
    if type(costs) ~= "table" then
        return nil, "no-cost"
    end
    local activePower = UnitPowerType("player")
    local combo = Enum and Enum.PowerType and Enum.PowerType.ComboPoints or 4
    local runes = Enum and Enum.PowerType and Enum.PowerType.Runes or 5
    local manaType = Enum and Enum.PowerType and Enum.PowerType.Mana or 0
    local activeAura, activeBase
    local manaAura, manaBase
    local fallbackAura, fallbackBase
    for _, info in ipairs(costs) do
        if Secret(info) or Secret(info.type) then
            return nil, "restricted-cost"
        end
        local requiredAura = info.requiredAuraID
        if Secret(requiredAura) or Secret(info.hasRequiredAura) then
            return nil, "restricted-cost"
        end
        local powerType = info.type
        -- Combo points and rune slots are secondary mechanics, not the
        -- spendable primary pool counted by this label.
        if Number(powerType) and powerType >= 0 and powerType ~= combo and powerType ~= runes then
            if not Number(requiredAura) or requiredAura == 0 or info.hasRequiredAura then
                local isAura = Number(requiredAura) and requiredAura > 0 and info.hasRequiredAura == true
                if not Secret(activePower) and powerType == activePower then
                    if isAura then
                        activeAura = activeAura or info
                    else
                        activeBase = activeBase or info
                    end
                end
                if powerType == manaType then
                    if isAura then
                        manaAura = manaAura or info
                    else
                        manaBase = manaBase or info
                    end
                end
                if isAura then
                    fallbackAura = fallbackAura or info
                else
                    fallbackBase = fallbackBase or info
                end
            end
        end
    end
    local selected = activeAura or activeBase or manaAura or manaBase or fallbackAura or fallbackBase
    if not selected then
        return nil, "no-primary-cost"
    end
    local hasSecondaryCost = false
    for _, info in ipairs(costs) do
        local powerType = info.type
        local requiredAura = info.requiredAuraID
        if Number(powerType) and powerType ~= selected.type and
            (not Number(requiredAura) or requiredAura == 0 or info.hasRequiredAura) then
            hasSecondaryCost = true
            break
        end
    end
    return selected, nil, activePower, hasSecondaryCost
end

local function InsufficientPrimaryPower(spell, powerType, activePower, hasSecondaryCost)
    if hasSecondaryCost or Secret(activePower) or powerType ~= activePower then
        return false, nil
    end
    local checkUsable = (C_Spell and C_Spell.IsSpellUsable) or IsUsableSpell
    if type(checkUsable) ~= "function" then
        return false, nil
    end
    local ok, _, oom = pcall(checkUsable, spell)
    if not ok then
        return false, nil
    end
    if Secret(oom) then
        return false, "secret"
    end
    if oom == true then
        return true, "true"
    end
    return false, "false"
end

local function CreateStepCurve()
    local curve = C_CurveUtil.CreateCurve()
    curve:SetType(Enum.LuaCurveType.Step)
    return curve
end

local function ColorCurve(cost, maxPower, emptyColor, fundedColor)
    local curve = CreateStepCurve()
    curve:AddPoint(0, emptyColor)
    if cost <= maxPower then
        curve:AddPoint(cost / maxPower, fundedColor)
    end
    return curve
end

local function CastThreshold(value, cost, requiredCost, maxPower)
    if value <= 0 then
        return 0
    end
    return ((value - 1) * cost + requiredCost) / maxPower
end

local function CountCurves(cost, requiredCost, maxPower, maxCasts, showFraction)
    local bands = {}
    local countLimit = math.min(MAX_DISPLAY_COUNT, maxCasts)
    -- Give each curve up to 256 consecutive counts. Its alpha curve lets
    -- the client show precisely one label without Lua inspecting protected power.
    for first = 0, countLimit, MAX_CURVE_POINTS do
        local last = math.min(first + MAX_CURVE_POINTS - 1, countLimit)
        local count, alpha = CreateStepCurve(), CreateStepCurve()
        for value = first, last do
            count:AddPoint(CastThreshold(value, cost, requiredCost, maxPower), value)
        end
        local visibleFrom = showFraction and math.max(first, 1) or first
        alpha:AddPoint(0, visibleFrom == 0 and 1 or 0)
        if visibleFrom > 0 and visibleFrom <= maxCasts then
            alpha:AddPoint(CastThreshold(visibleFrom, cost, requiredCost, maxPower), 1)
        end
        if last < maxCasts then
            alpha:AddPoint(CastThreshold(last + 1, cost, requiredCost, maxPower), 0)
        end
        bands[#bands + 1] = { count = count, alpha = alpha }
    end
    return bands
end

local function CurveBundle(spell, cost, requiredCost, maxPower, r, g, b, reagentLimit)
    local fractionMode = db.fractional and db.format or nil
    local old = curvesBySpell[spell]
    if old and old.cost == cost and old.requiredCost == requiredCost and old.maxPower == maxPower and
        old.fundedR == r and old.fundedG == g and old.fundedB == b and
        old.fractionMode == fractionMode and old.reagentLimit == reagentLimit then
        return old
    end
    local bundle = { cost = cost, requiredCost = requiredCost, maxPower = maxPower,
        fundedR = r, fundedG = g, fundedB = b, fractionMode = fractionMode,
        reagentLimit = reagentLimit }
    local maxCasts = maxPower < requiredCost and 0 or (1 + math.floor((maxPower - requiredCost) / cost))
    if reagentLimit ~= nil then maxCasts = math.min(maxCasts, reagentLimit) end
    bundle.countBands = CountCurves(cost, requiredCost, maxPower, maxCasts, fractionMode ~= nil)
    if fractionMode then
        local scale = fractionMode == "percent" and 100 or 10
        local divisor = fractionMode == "percent" and 1 or 10
        bundle.fraction = CreateStepCurve()
        bundle.fraction:AddPoint(0, 0)
        for step = 1, scale - 1 do
            local threshold = (step * requiredCost) / (scale * maxPower)
            if threshold <= 1 then
                bundle.fraction:AddPoint(threshold, step / divisor)
            end
        end
        -- Select progress or whole-count text without inspecting protected power.
        bundle.fractionAlpha = ColorCurve(requiredCost, maxPower, 1, 0)
    end
    if r == 1 and g == 1 and b == 1 then
        -- White can share one curve for the green and blue channels.
        bundle.tone = ColorCurve(requiredCost, maxPower, 0.25, 1)
    else
        -- Native curves preserve the red zero warning without inspecting a
        -- protected count or doing arithmetic on protected color channels.
        bundle.red = ColorCurve(requiredCost, maxPower, 1, r)
        bundle.green = ColorCurve(requiredCost, maxPower, 0.25, g)
        bundle.blue = ColorCurve(requiredCost, maxPower, 0.25, b)
    end
    if maxCasts > MAX_DISPLAY_COUNT then
        bundle.overflowAlpha = ColorCurve(MAX_DISPLAY_COUNT * cost + requiredCost, maxPower, 0, 1)
    end
    -- Bounded to one current bundle per spell, including variable-cost spells.
    curvesBySpell[spell] = bundle
    return bundle
end

local function ReagentLimit(spell)
    if not db.reagents then return nil end
    -- A zero cast count also belongs to ordinary, non-reagent spells. Only
    -- apply it after the client identifies this spell as consumable.
    local isConsumable = C_Spell.IsConsumableSpell or IsConsumableSpell
    if type(isConsumable) ~= "function" then
        return nil, "reagent-api-unavailable"
    end
    local ok, consumable = pcall(isConsumable, spell)
    if not ok or Secret(consumable) then return nil, "restricted-reagents" end
    if consumable == false or consumable == nil then return nil end
    if consumable ~= true and consumable ~= 1 then return nil, "unavailable-reagents" end
    local getCount = C_Spell.GetSpellCastCount or GetSpellCount
    if type(getCount) ~= "function" then return nil, "reagent-api-unavailable" end
    local countOK, count = pcall(getCount, spell)
    -- Never compare or cache a secret count. In that case an exact combined
    -- resource/reagent count is unavailable, rather than a resource-only guess.
    if not countOK or Secret(count) then return nil, "restricted-reagents" end
    if not Number(count) or count < 0 then return nil, "unavailable-reagents" end
    return math.floor(count)
end

local resultPool = {}
local function PooledResult(spell, kind, reason, value, fractionFormat, r, g, b, powerType, cost, reagentLimit, requiredCost, oomState)
    local res = resultPool[spell]
    if not res then res = {}; resultPool[spell] = res end
    res.kind = kind
    res.reason = reason
    res.value = value
    res.fractionFormat = fractionFormat
    res.r, res.g, res.b = r, g, b
    res.powerType = powerType
    res.cost = cost
    res.reagentLimit = reagentLimit
    res.requiredCost = requiredCost
    res.oomState = oomState
    res.countBands = nil
    res.fraction = nil
    res.fractionAlpha = nil
    res.hasOverflow = nil
    res.overflowAlpha = nil
    return res
end

local function ResultForSpell(spell)
    local info, reason, activePower, hasSecondaryCost = SelectCost(spell)
    if not info then
        return PooledResult(spell, reason == "restricted-cost" and "unknown" or "hidden", reason)
    end
    if Secret(info.cost) or Secret(info.costPerSec) or Secret(info.minCost) then
        return PooledResult(spell, "unknown", "restricted-cost")
    end
    local cost = info.cost
    if not Number(cost) or cost < 0 then
        return PooledResult(spell, "unknown", "unavailable-cost")
    end
    if Number(info.costPerSec) and info.costPerSec > 0 then
        return PooledResult(spell, "unknown", "ongoing-drain")
    end
    local minCost = (Number(info.minCost) and info.minCost > 0) and info.minCost or 0
    local requiredCost = (minCost > cost) and minCost or cost
    local spendCost = cost > 0 and cost or requiredCost
    local r, g, b = CountColor(info.type)
    local reagentLimit, reagentReason = ReagentLimit(spell)
    if reagentReason then
        return PooledResult(spell, "unknown", reagentReason, nil, nil, nil, nil, nil, info.type, spendCost, nil, requiredCost)
    end
    local oom, oomState = InsufficientPrimaryPower(spell, info.type, activePower, hasSecondaryCost)
    if reagentLimit == 0 then
        return PooledResult(spell, "number", nil, 0, nil, 1, 0.25, 0.25, info.type, spendCost, 0, requiredCost, oomState)
    end
    if spendCost == 0 then
        if oom then
            return PooledResult(spell, "number", nil, 0, nil, 1, 0.25, 0.25, info.type, 0, reagentLimit, 0, oomState)
        end
        if reagentLimit ~= nil then
            return PooledResult(spell, "number", nil, reagentLimit, nil, r, g, b, info.type, 0, reagentLimit, 0, oomState)
        end
        return PooledResult(spell, "free", nil, nil, nil, r, g, b, info.type, 0, nil, 0, oomState)
    end
    local power = UnitPower("player", info.type)
    if not Secret(power) then
        if not Number(power) then
            return PooledResult(spell, "unknown", "unavailable-power")
        end
        if power < requiredCost or oom then
            r, g, b = 1, 0.25, 0.25
            local value = 0
            local fractionFormat
            if db.fractional then
                -- Round down and cap before readiness in either display format.
                local scale = db.format == "percent" and 100 or 10
                local divisor = db.format == "percent" and 1 or 10
                value = math.min(scale - 1, math.floor(math.max(0, power) * scale / requiredCost)) / divisor
                fractionFormat = fractionFormats[db.format]
            end
            return PooledResult(spell, "number", nil, value, fractionFormat, r, g, b, info.type, spendCost, reagentLimit, requiredCost, oomState)
        end
        local value = 1 + math.floor((power - requiredCost) / spendCost)
        if reagentLimit ~= nil then value = math.min(value, reagentLimit) end
        return PooledResult(spell, "number", nil, value, nil, r, g, b, info.type, spendCost, reagentLimit, requiredCost, oomState)
    end
    -- Never divide a secret resource amount in addon Lua. The supported
    -- percentage API evaluates our step curve inside the game engine and
    -- returns secret numbers that FontString:SetFormattedText can display.
    local maxPower = UnitPowerMax("player", info.type)
    if not Number(maxPower) or maxPower <= 0 then
        return PooledResult(spell, "unknown", "restricted-maximum")
    end
    if oom and not db.fractional then
        return PooledResult(spell, "number", nil, 0, nil, 1, 0.25, 0.25, info.type, spendCost, reagentLimit, requiredCost, oomState)
    end
    if not C_CurveUtil or type(C_CurveUtil.CreateCurve) ~= "function" or
        not Enum or not Enum.LuaCurveType or not Enum.LuaCurveType.Step or
        type(UnitPowerPercent) ~= "function" then
        return PooledResult(spell, "unknown", "curve-api-unavailable")
    end
    local bundle = CurveBundle(spell, spendCost, requiredCost, maxPower, r, g, b, reagentLimit)
    if oom and bundle.fraction then
        return {
            kind = "secret-number",
            countBands = { { value = 0, alpha = 0 } },
            r = 1, g = 0.25, b = 0.25,
            powerType = info.type,
            cost = spendCost,
            requiredCost = requiredCost,
            oomState = oomState,
            fraction = UnitPowerPercent("player", info.type, false, bundle.fraction),
            fractionFormat = fractionFormats[bundle.fractionMode],
            fractionAlpha = 1,
            reagentLimit = reagentLimit,
        }
    end
    if bundle.tone then
        local tone = UnitPowerPercent("player", info.type, false, bundle.tone)
        r, g, b = 1, tone, tone
    else
        r = UnitPowerPercent("player", info.type, false, bundle.red)
        g = UnitPowerPercent("player", info.type, false, bundle.green)
        b = UnitPowerPercent("player", info.type, false, bundle.blue)
    end
    local result = { kind = "secret-number", countBands = {},
        r = r, g = g, b = b, powerType = info.type, cost = spendCost,
        requiredCost = requiredCost, oomState = oomState,
        fractionAlpha = 0, reagentLimit = reagentLimit }
    for i, band in ipairs(bundle.countBands) do
        result.countBands[i] = {
            value = UnitPowerPercent("player", info.type, false, band.count),
            alpha = UnitPowerPercent("player", info.type, false, band.alpha),
        }
    end
    if bundle.fraction then
        result.fraction = UnitPowerPercent("player", info.type, false, bundle.fraction)
        result.fractionFormat = fractionFormats[bundle.fractionMode]
        result.fractionAlpha = UnitPowerPercent("player", info.type, false, bundle.fractionAlpha)
    end
    if bundle.overflowAlpha then
        result.hasOverflow = true
        result.overflowAlpha = UnitPowerPercent("player", info.type, false, bundle.overflowAlpha)
    end
    return result
end

local function DrawCountLabels(overlay, result)
    local bands = result.countBands
    local labels = overlay.countLabels
    if bands then
        for i = #labels + 1, #bands do
            local text = overlay:CreateFontString(nil, "OVERLAY")
            if overlay.isExternal then
                LayoutExternalLabel(overlay, text)
            else
                LayoutLabel(overlay, text)
            end
            labels[i] = text
        end
    end
    local useCountColor = result.kind == "number" or result.kind == "secret-number" or result.kind == "free"
    for i, text in ipairs(labels) do
        if useCountColor then text:SetTextColor(result.r, result.g, result.b, 1) end
        local band = bands and bands[i]
        if band then
            text:SetFormattedText("%d", band.value)
            text:SetAlpha(band.alpha)
        else
            text:SetAlpha(i == 1 and not bands and 1 or 0)
        end
    end
end

local function Draw(overlay, result)
    -- Only public counts have display fields that Lua can compare safely.
    -- Restricted counts must always pass directly to widgets on every update.
    if result.kind == "number" and overlay.hasPublicCount and overlay:IsShown() and
        overlay.lastVal == result.value and overlay.lastFmt == result.fractionFormat and
        overlay.lastR == result.r and overlay.lastG == result.g and overlay.lastB == result.b then
        return
    end
    overlay.hasPublicCount = false
    if result.kind == "hidden" or (result.kind == "free" and db.hideFree) then
        overlay:Hide()
        return
    elseif result.kind == "number" then
        if result.fractionFormat then
            overlay.text:SetFormattedText(result.fractionFormat, result.value)
        elseif result.value > MAX_DISPLAY_COUNT then
            overlay.text:SetText("999+")
        else
            overlay.text:SetFormattedText("%d", result.value)
        end
    elseif result.kind == "secret-number" then
        if result.fractionFormat then
            overlay.fraction:SetFormattedText(result.fractionFormat, result.fraction)
        end
    elseif result.kind == "free" then
        -- A temporary free-cast proc is not an unlimited supply of casts.
        overlay.text:SetText("F")
    else
        overlay.text:SetText("?")
        overlay.text:SetTextColor(1, 0.75, 0.25, 1)
    end
    if result.kind == "number" or result.kind == "secret-number" or result.kind == "free" then
        overlay.overflow:SetTextColor(result.r, result.g, result.b, 1)
        overlay.fraction:SetTextColor(result.r, result.g, result.b, 1)
    end
    DrawCountLabels(overlay, result)
    -- SetTextColor also sets opacity. Apply visibility after all color/text
    -- updates so recoloring cannot reveal the hidden overflow label.
    if result.kind == "secret-number" then
        -- These alpha values can be secret. Pass them directly to widgets.
        overlay.fraction:SetAlpha(result.fractionAlpha)
        if result.hasOverflow then
            overlay.overflow:SetAlpha(result.overflowAlpha)
        else
            overlay.overflow:SetAlpha(0)
        end
    else
        overlay.overflow:SetAlpha(0)
        overlay.fraction:SetAlpha(0)
    end
    overlay:Show()
    if result.kind == "number" then
        overlay.hasPublicCount = true
        overlay.lastVal, overlay.lastFmt = result.value, result.fractionFormat
        overlay.lastR, overlay.lastG, overlay.lastB = result.r, result.g, result.b
    end
end

local computedScratch = {}
UpdateAll = function()
    queued = false
    if not ready then
        return
    end
    for k in pairs(computedScratch) do computedScratch[k] = nil end
    for k in pairs(lastDiagnostic) do lastDiagnostic[k] = nil end
    for button, overlay in pairs(overlays) do
        if not db.enabled or not button:IsVisible() then
            overlay:Hide()
        else
            local spell = SpellForButton(button)
            if not spell then
                overlay:Hide()
            else
                local result = computedScratch[spell]
                if not result then
                    result = ResultForSpell(spell)
                    computedScratch[spell] = result
                    lastDiagnostic[spell] = result
                end
                Draw(overlay, result)
            end
        end
    end
end

QueueUpdate = function()
    if ready then
        queued = true
    end
end

local function Debug()
    local version, build, _, interface = GetBuildInfo()
    Say("v0.2.12; client " .. version .. "; build " .. build .. "; interface " .. interface .. ".")
    Say("Buttons=" .. discovered .. "; enabled=" .. tostring(db.enabled) ..
        "; size=" .. db.size .. "; x=" .. db.x .. "; y=" .. db.y .. "; color=" .. db.color ..
        "; fractional=" .. tostring(db.fractional) .. "; format=" .. db.format ..
        "; hideFree=" .. tostring(db.hideFree) .. "; reagents=" .. tostring(db.reagents) .. ".")
    for spell, result in pairs(lastDiagnostic) do
        local description = "spell " .. spell .. ": " .. result.kind
        if result.reason then
            description = description .. "; " .. result.reason
        end
        if Number(result.cost) then
            description = description .. "; cost=" .. result.cost .. "; powerType=" .. result.powerType
        end
        if Number(result.requiredCost) and Number(result.cost) and result.requiredCost > result.cost then
            description = description .. "; minCost=" .. result.requiredCost
        end
        if result.oomState then
            description = description .. "; oom=" .. result.oomState
        end
        if Number(result.reagentLimit) then
            description = description .. "; reagent-funded casts=" .. result.reagentLimit
        end
        Say(description)
    end
    -- Do not print current power, secret counts, alpha values or colors.
end

SLASH_POWERCASTCOUNT1 = "/pcc"
SlashCmdList.POWERCASTCOUNT = function(message)
    if not ready then
        Say("Required APIs are unavailable. This version targets Forever 1.60.1.")
        return
    end
    local command, argument = (message or ""):match("^%s*(%S*)%s*(.-)%s*$")
    command = command:lower()
    if limits[command] then
        local value = tonumber(argument)
        local range = limits[command]
        if not Number(value) or value < range[1] or value > range[2] then
            Say(command .. " must be a number from " .. range[1] .. " to " .. range[2] .. ".")
            return
        end
        db[command] = value
        for _, overlay in pairs(overlays) do
            Layout(overlay)
        end
        NotifySettingsChanged()
        QueueUpdate()
        Say(command .. " = " .. value)
    elseif command == "color" then
        local mode = argument:lower()
        if mode == "" or mode == "toggle" then
            mode = db.color == "white" and "power" or "white"
        end
        if mode ~= "white" and mode ~= "power" then
            Say("Use /pcc color white, /pcc color power, or /pcc color to toggle.")
            return
        end
        db.color = mode
        NotifySettingsChanged()
        QueueUpdate()
        Say("Count color = " .. mode .. ".")
    elseif command == "fraction" or command == "fractional" then
        local state = argument:lower()
        if state == "" or state == "toggle" then
            db.fractional = not db.fractional
        elseif state == "on" or state == "off" then
            db.fractional = state == "on"
        else
            Say("Use /pcc fraction on, /pcc fraction off, or /pcc fraction to toggle.")
            return
        end
        NotifySettingsChanged()
        QueueUpdate()
        Say("Fractional progress = " .. (db.fractional and "on" or "off") .. ".")
    elseif command == "reagents" or command == "reagent" then
        local state = argument:lower()
        if state == "" or state == "toggle" then
            db.reagents = not db.reagents
        elseif state == "on" or state == "off" then
            db.reagents = state == "on"
        else
            Say("Use /pcc reagents on, /pcc reagents off, or /pcc reagents to toggle.")
            return
        end
        NotifySettingsChanged()
        QueueUpdate()
        Say("Cap casts to available reagents = " .. (db.reagents and "on" or "off") .. ".")
    elseif command == "hidefree" then
        local state = argument:lower()
        if state == "" or state == "toggle" then
            db.hideFree = not db.hideFree
        elseif state == "on" or state == "off" then
            db.hideFree = state == "on"
        else
            Say("Use /pcc hidefree on, /pcc hidefree off, or /pcc hidefree to toggle.")
            return
        end
        NotifySettingsChanged()
        QueueUpdate()
        Say("Hide F on free casts = " .. (db.hideFree and "on" or "off") .. ".")
    elseif command == "format" then
        local mode = argument:lower()
        if mode == "" or mode == "toggle" then
            mode = db.format == "decimal" and "percent" or "decimal"
        elseif mode == "percentage" then
            mode = "percent"
        end
        if mode ~= "decimal" and mode ~= "percent" then
            Say("Use /pcc format decimal, /pcc format percent, or /pcc format to toggle.")
            return
        end
        db.format = mode
        NotifySettingsChanged()
        QueueUpdate()
        Say("Fractional format = " .. mode .. ".")
    elseif command == "on" or command == "off" then
        db.enabled = command == "on"
        NotifySettingsChanged()
        QueueUpdate()
        Say(command == "on" and "Enabled." or "Disabled.")
    elseif command == "reset" then
        for key, value in pairs(defaults) do
            db[key] = value
        end
        for _, overlay in pairs(overlays) do
            Layout(overlay)
        end
        NotifySettingsChanged()
        QueueUpdate()
        Say("Defaults restored.")
    elseif command == "debug" then
        UpdateAll()
        Debug()
    else
        Say("/pcc fraction [on|off] | /pcc format [decimal|percent] | /pcc color [white|power]")
        Say("/pcc hidefree [on|off] (default off; toggles without arguments)")
        Say("/pcc reagents [on|off] (default on; toggles without arguments)")
        Say("/pcc size 14 | /pcc x 3 | /pcc y 3 | /pcc on | off | reset | debug")
        Say("Fractional progress = " .. (db.fractional and "on" or "off") ..
            "; format = " .. db.format .. "; count color = " .. db.color ..
            "; hide F on free casts = " .. (db.hideFree and "on" or "off") ..
            "; cap to reagents = " .. (db.reagents and "on" or "off") .. ". These five commands toggle when used without arguments.")
        Say("Red 0.0-0.9 or 0%-99% = progress toward one cast (0 when disabled). F = free now, ? = count unavailable.")
    end
end

local eventNames = {
    "PLAYER_ENTERING_WORLD", "ACTIONBAR_SLOT_CHANGED", "ACTIONBAR_PAGE_CHANGED",
    "ACTIONBAR_UPDATE_USABLE",
    "UPDATE_BONUS_ACTIONBAR", "UPDATE_OVERRIDE_ACTIONBAR", "UPDATE_VEHICLE_ACTIONBAR",
    "UPDATE_SHAPESHIFT_FORM", "SPELLS_CHANGED", "UPDATE_MACROS", "MODIFIER_STATE_CHANGED",
    "PLAYER_TARGET_CHANGED", "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED",
    "PLAYER_EQUIPMENT_CHANGED", "SPELL_UPDATE_USABLE", "SPELL_UPDATE_COOLDOWN",
    "BAG_UPDATE_DELAYED", "SPELL_UPDATE_USES",
}
local driver = CreateFrame("Frame")
driver:RegisterEvent("ADDON_LOADED")
driver:SetScript("OnEvent", function(self, event, unit)
    if event == "ADDON_LOADED" then
        if unit == ADDON_NAME and not ready then
            LoadSettings()
            ready = type(GetActionInfo) == "function" and type(UnitPower) == "function" and
                C_Spell ~= nil and type(C_Spell.GetSpellPowerCost) == "function"
            if not ready then
                Say("Required APIs are unavailable. This version targets Forever 1.60.1.")
                return
            end
            local isEventValid = C_EventUtils and C_EventUtils.IsEventValid
            for _, name in ipairs(eventNames) do
                if not isEventValid or isEventValid(name) then self:RegisterEvent(name) end
            end
            self:RegisterUnitEvent("UNIT_POWER_FREQUENT", "player")
            self:RegisterUnitEvent("UNIT_POWER_UPDATE", "player")
            self:RegisterUnitEvent("UNIT_MAXPOWER", "player")
            self:RegisterUnitEvent("UNIT_DISPLAYPOWER", "player")
            self:RegisterUnitEvent("UNIT_AURA", "player")
            self:RegisterUnitEvent("UNIT_SPELLCAST_STOP", "player")
            self:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
            NotifySettingsChanged()
        end
        if ready then
            ScanButtons()
            QueueUpdate()
        end
    elseif event == "PLAYER_ENTERING_WORLD" or event == "PLAYER_REGEN_ENABLED" then
        ScanButtons()
        QueueUpdate()
    else
        QueueUpdate()
    end
end)

-- Coalesce rapid events on the next frame with zero timer allocations.
-- Periodic safety refresh runs at 5 Hz in combat and backs off to 2.5 Hz
-- while idle out of combat (all resource/aura/actionbar events remain instant).
local elapsed = 0
driver:SetScript("OnUpdate", function(_, seconds)
    if not ready or not db.enabled then
        queued = false
        return
    end
    if queued then
        elapsed = 0
        UpdateAll()
        return
    end
    elapsed = elapsed + (seconds or 0)
    local inCombat = type(InCombatLockdown) == "function" and InCombatLockdown() == true
    local interval = inCombat and 0.2 or 0.4
    if elapsed >= interval then
        elapsed = 0
        UpdateAll()
    end
end)

-- Shared module API for companion ArchmageX HUDs (e.g. PaladinHUD).
function PCC.CreateExternalOverlay(parent, opts)
    if not parent then return nil end
    local overlay = CreateFrame("Frame", nil, parent)
    overlay:SetAllPoints(parent)
    overlay:EnableMouse(false)
    overlay.isExternal = true
    overlay.fontSize = opts and opts.fontSize or nil
    overlay.maxFontSize = opts and opts.maxFontSize or nil
    overlay.offsetX = opts and opts.x or nil
    overlay.offsetY = opts and opts.y or nil
    overlay.text = overlay:CreateFontString(nil, "OVERLAY")
    overlay.countLabels = { overlay.text }
    overlay.overflow = overlay:CreateFontString(nil, "OVERLAY")
    overlay.fraction = overlay:CreateFontString(nil, "OVERLAY")
    LayoutExternal(overlay)
    overlay.overflow:SetText("999+")
    overlay.overflow:SetTextColor(1, 1, 1, 1)
    overlay:Hide()
    externalOverlays[#externalOverlays + 1] = overlay
    return overlay
end

function PCC.SetExternalOverlayFontSize(overlay, size)
    if not overlay then return end
    overlay.fontSize = (Number(size) and size > 0) and size or nil
    LayoutExternal(overlay)
end

function PCC.UpdateExternalOverlay(overlay, spellID)
    if not overlay then return end
    if not ready or not db or not db.enabled or not Number(spellID) or spellID <= 0 then
        overlay.hasPublicCount = false
        overlay:Hide()
        return
    end
    if type(C_Spell.GetOverrideSpell) == "function" then
        local override = C_Spell.GetOverrideSpell(spellID)
        if Number(override) and override > 0 then
            spellID = override
        end
    end
    local result = ResultForSpell(spellID)
    Draw(overlay, result)
end

function PCC.GetOOMState(spellID)
    if not ready or not Number(spellID) or spellID <= 0 then
        return "ok"
    end
    if type(C_Spell.GetOverrideSpell) == "function" then
        local override = C_Spell.GetOverrideSpell(spellID)
        if Number(override) and override > 0 then
            spellID = override
        end
    end
    local info, _, activePower, hasSecondaryCost = SelectCost(spellID)
    if not info or Secret(info.cost) or Secret(info.minCost) or Secret(info.costPerSec) then
        return "ok"
    end
    local cost = Number(info.cost) and info.cost >= 0 and info.cost or 0
    local minCost = (Number(info.minCost) and info.minCost > 0) and info.minCost or 0
    local requiredCost = (minCost > cost) and minCost or cost
    local oom = InsufficientPrimaryPower(spellID, info.type, activePower, hasSecondaryCost)
    if oom then
        return "oom"
    end
    if requiredCost <= 0 then
        return "ok"
    end
    local power = UnitPower("player", info.type)
    if not Secret(power) then
        if Number(power) and power < requiredCost then
            return "oom"
        end
        return "ok"
    end
    local maxPower = UnitPowerMax("player", info.type)
    if Number(maxPower) and maxPower > 0 then
        return "secret", info.type, requiredCost, maxPower
    end
    return "ok"
end

function PCC.OnSettingsChanged(fn)
    if type(fn) ~= "function" then return end
    for _, existing in ipairs(settingsListeners) do
        if existing == fn then return end
    end
    settingsListeners[#settingsListeners + 1] = fn
end
