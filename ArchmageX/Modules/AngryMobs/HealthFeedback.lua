local _, _AMX = ...; local A = _AMX and _AMX.Module and _AMX.Module("AngryMobs") or _AMX
local Chunks = A.ProgressiveChunks
local Raw, Read, Public, Number = A.Raw, A.Read, A.Public, A.Number
local WHITE = "Interface\\Buttons\\WHITE8X8"
local min, max, floor = math.min, math.max, math.floor
local shieldFormatter
local function Present(v) return not Public(v) or v ~= nil end
local function Amount(v) return not Public(v) or (Number(v) and v >= 0) end
local function Method(object, key, ...)
    local fn = object and object[key]
    return type(fn) == "function" and pcall(fn, object, ...)
end
local function SetAmount(bar, maximum, amount, smooth)
    if not Amount(maximum) or (Number(maximum) and maximum == 0) or not Amount(amount)
        or not Method(bar, "SetMinMaxValues", 0, maximum)
        or not Method(bar, "SetValue", amount, smooth and 1 or 0) then
        bar:SetMinMaxValues(0, 1)
        bar:SetValue(0)
        return false
    end
    if not smooth then Method(bar, "SetToTargetValue") end
    return true
end
local function Layer(parent, level, r, g, b, a)
    local bar = CreateFrame("StatusBar", nil, parent)
    bar:SetFrameLevel(level)
    bar:SetStatusBarTexture(WHITE)
    bar:SetStatusBarColor(r, g, b, a or 1)
    bar:SetMinMaxValues(0, 1)
    bar:SetValue(0)
    return bar
end
local function Snap(tex)
    if tex.SetSnapToPixelGrid then tex:SetSnapToPixelGrid(true) end
    if tex.SetTexelSnappingBias then tex:SetTexelSnappingBias(0) end
    return tex
end
function A:MakeHealthFeedback(parent, bar, width, height, color, full)
    local trench = Snap(parent:CreateTexture(nil, "BACKGROUND", nil, 2))
    trench:SetPoint("TOPLEFT", bar, "TOPLEFT", -1, 1)
    trench:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 1, -1)
    trench:SetColorTexture(0, 0, 0, 0.95)
    local lip = Snap(parent:CreateTexture(nil, "BACKGROUND", nil, 3))
    lip:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", 0, -1)
    lip:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 0, -1)
    lip:SetHeight(1)
    lip:SetColorTexture(0.18, 0.20, 0.24, 0.72)

    local clip = CreateFrame("Frame", nil, parent)
    clip:SetFrameLevel(parent:GetFrameLevel() + 1)
    clip:SetAllPoints(bar)
    local canClip = Method(clip, "SetClipsChildren", true)
    local level = clip:GetFrameLevel()
    local bg = Snap(clip:CreateTexture(nil, "BACKGROUND"))
    bg:SetAllPoints()
    bg:SetColorTexture(0.025, 0.029, 0.037, 1)
    local r, g, b = unpack(color)
    local trail = Layer(clip, level + 1, r * .55 + .45, g * .55 + .45, b * .55 + .45)
    local preview = Layer(clip, level + 2, r * .45, g * .45, b * .45)
    bar:SetFrameLevel(level + 3)
    local shield = Layer(clip, level + 4, .56, .84, 1, .52)
    local textParent = CreateFrame("Frame", nil, parent)
    textParent:SetAllPoints(bar)
    textParent:SetFrameLevel(level + 5)

    -- Subtle SpaceX/Roadster specular bar gradient + super minor quarter-bar HUD ticks.
    local topLine = Snap(textParent:CreateTexture(nil, "ARTWORK", nil, 0))
    topLine:SetPoint("TOPLEFT", textParent, "TOPLEFT", 0, 0)
    topLine:SetPoint("TOPRIGHT", textParent, "TOPRIGHT", 0, 0)
    topLine:SetHeight(1)
    topLine:SetColorTexture(1, 1, 1, 0.14)
    local sheen = Snap(textParent:CreateTexture(nil, "ARTWORK", nil, 0))
    sheen:SetPoint("TOPLEFT", textParent, "TOPLEFT", 0, -1)
    sheen:SetPoint("TOPRIGHT", textParent, "TOPRIGHT", 0, -1)
    sheen:SetHeight(max(2, floor(height * 0.36)))
    sheen:SetColorTexture(1, 1, 1, 0.08)
    local shade = Snap(textParent:CreateTexture(nil, "ARTWORK", nil, 0))
    shade:SetPoint("BOTTOMLEFT", textParent, "BOTTOMLEFT", 0, 0)
    shade:SetPoint("BOTTOMRIGHT", textParent, "BOTTOMRIGHT", 0, 0)
    shade:SetHeight(max(2, floor(height * 0.28)))
    shade:SetColorTexture(0, 0, 0, 0.22)
    local ticks = {}
    for i = 1, 3 do
        local tick = Snap(textParent:CreateTexture(nil, "ARTWORK", nil, 1))
        tick:SetPoint("BOTTOM", textParent, "BOTTOMLEFT", floor(width * i / 4 + 0.5), 0)
        tick:SetSize(1, i == 2 and 4 or 3)
        tick:SetColorTexture(1, 1, 1, i == 2 and 0.24 or 0.15)
        ticks[i] = tick
    end

    trail:SetAllPoints(bar)
    local fill = Raw(bar.GetStatusBarTexture, bar)
    local anchored = canClip and Public(fill) and fill ~= nil
    if anchored then
        preview:SetSize(width, height)
        preview:SetPoint("TOPLEFT", fill, "TOPRIGHT")
        shield:SetSize(width, height)
        shield:SetPoint("TOPRIGHT", fill, "TOPRIGHT")
        shield:SetReverseFill(true)
    end
    bar.fx = {
        trail = trail, preview = preview, shield = shield,
        anchored = anchored, full = full, snap = true,
        sheen = sheen, shade = shade, ticks = ticks,
    }
    return textParent
end

local function PaintTrail(fx, maximum, amount, smooth)
    local ok = SetAmount(fx.trail, maximum, amount, smooth)
    if ok then fx.lastTrail = amount end
    return ok
end

local function ResetTrail(fx)
    Chunks.Reset(fx)
    fx.progressMode, fx.chunkFallback, fx.lastTrail = nil, nil, nil
    fx.snap, fx.lastPublic, fx.holdUntil, fx.changed = true, nil, nil, nil
    fx.trail:SetValue(0)
    Method(fx.trail, "SetToTargetValue")
end
local function StopTargetWatch(fx)
    if fx.watch and fx.watchedUnit then Method(fx.watch, "UnregisterEvent", "UNIT_HEALTH") end
    fx.watchedUnit, fx.watchActive = nil, nil
end

local function StartTargetWatch(self, bar)
    local fx = bar.fx
    if fx.full then return end
    if not self.db.barChanges then StopTargetWatch(fx); return end
    if fx.watchedUnit == fx.unit then return end
    StopTargetWatch(fx)
    if not fx.watch then
        local watch = CreateFrame("Frame")
        fx.watch = watch
        watch:SetScript("OnEvent", function(_, event)
            if event ~= "UNIT_HEALTH" or not fx.watchActive or fx.watchedUnit ~= fx.unit then return end
            if not self.frame or not self.frame:IsShown() then return end
            fx.changed = true
            self:PaintHealth(bar, fx.unit, fx.guid, nil, nil, true, fx.tokenKey)
        end)
    end
    fx.watchedUnit = fx.unit
    local registered = Raw(fx.watch.RegisterUnitEvent, fx.watch, "UNIT_HEALTH", fx.unit)
    fx.watchActive = Public(registered) and registered == true
end

function A:ResetHealthFeedback(bar)
    local fx = bar.fx
    StopTargetWatch(fx)
    ResetTrail(fx)
    fx.unit, fx.guid, fx.tokenKey, fx.maximum, fx.repaint, fx.reset = nil, nil, nil, nil, nil, nil
    fx.preview:SetValue(0)
    fx.shield:SetValue(0)
end
function A:ResetAllHealthFeedback()
    for _, row in ipairs(self.rows or {}) do
        self:ResetHealthFeedback(row.health)
        self:ResetHealthFeedback(row.targetBar)
    end
end
local function PublicPeak(fx, current)
    local held = Read(fx.trail.GetInterpolatedValue, fx.trail)
    if not Number(held) then held = fx.lastTrail end
    return max(held, current)
end
local function UpdateTrail(fx, current, maximum, now, db)
    if not db.barChanges or not (fx.guid or fx.tokenKey) then
        if not fx.snap then ResetTrail(fx) end
        return
    end
    local changed = fx.changed
    if Number(current) and Number(fx.lastPublic) then changed = current ~= fx.lastPublic end
    local progressive = db.progressiveChunks and db.changeHold > 0
    if progressive ~= fx.progressMode then
        ResetTrail(fx)
        fx.progressMode = progressive
    end
    if progressive and (not fx.chunkFallback or (Number(current) and Number(maximum) and Number(fx.lastPublic))) then
        fx.chunkFallback = nil
        if Chunks.Update(fx, current, maximum, now, db.changeHold * db.chunkMultiplier, changed, PaintTrail) then
            fx.snap, fx.holdUntil = false, nil
            fx.lastPublic = Number(current) and current or nil
            fx.changed = nil
            return
        end
        Chunks.Reset(fx)
        fx.chunkFallback = true
    end
    if fx.snap then
        PaintTrail(fx, maximum, current, false)
        fx.snap = false
    elseif changed then
        if db.changeHold > 0 then
            if Number(current) and Number(fx.lastTrail) then
                PaintTrail(fx, maximum, PublicPeak(fx, current), false)
            elseif not Amount(fx.lastTrail) then
                PaintTrail(fx, maximum, current, false)
            end
            fx.holdUntil = now + db.changeHold
        else
            PaintTrail(fx, maximum, current, true)
            fx.holdUntil = nil
        end
    end
    fx.lastPublic = Number(current) and current or nil
    fx.changed = nil
end
local function Predictions(fx, unit, db)
    if not db.healPreview and not db.shields then return end
    if fx.calculator == nil and type(UnitGetDetailedHealPrediction) == "function" then
        fx.calculator = Read(CreateUnitHealPredictionCalculator) or false
        if fx.calculator then
            Method(fx.calculator, "SetIncomingHealClampMode", 0)
            Method(fx.calculator, "SetIncomingHealOverflowPercent", 1)
            Method(fx.calculator, "SetDamageAbsorbClampMode", 2)
            Method(fx.calculator, "SetHealAbsorbMode", 0)
        end
    end
    local heal, absorb
    if fx.calculator and pcall(UnitGetDetailedHealPrediction, unit, "player", fx.calculator) then
        if db.healPreview then heal = Raw(fx.calculator.GetIncomingHeals, fx.calculator) end
        if db.shields then absorb = Raw(fx.calculator.GetTotalDamageAbsorbs, fx.calculator) end
    end
    if db.healPreview and not Amount(heal) then heal = Raw(UnitGetIncomingHeals, unit) end
    if db.shields and not Amount(absorb) then absorb = Raw(UnitGetTotalAbsorbs, unit) end
    return heal, absorb
end
local function Commas(n)
    return (tostring(floor(n)):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end
local function ShieldSuffix(shield)
    if Number(shield) and shield > 0 then return " +" .. Commas(shield) end
    if Public(shield) then return end
    if shieldFormatter == nil then
        local f = Read(C_StringUtil and C_StringUtil.CreateNumericRuleFormatter)
        shieldFormatter = f and Method(f, "SetBreakpoints", {
            {threshold = 0, format = ""}, {threshold = 1, format = " +%d"},
        }) and f or false
    end
    if shieldFormatter then return Raw(shieldFormatter.FormatNumber, shieldFormatter, shield) end
end
local function Label(fx, hp, cap, unit, shield)
    local text, base, format, args = fx.text, nil, nil, {}
    if Number(hp) and Number(cap) and cap > 0 then
        local pct = min(100, max(0, floor(100 * hp / cap + .5))) .. "%"
        base = fx.full and (Commas(hp) .. " / " .. Commas(cap) .. "  ·  " .. pct) or pct
    else
        local curve = CurveConstants and CurveConstants.ScaleTo100
        local pct
        if unit and curve then pct = Raw(UnitHealthPercent, unit, true, curve) end
        if fx.full and Amount(hp) and Amount(cap) and (not Public(cap) or cap > 0) then
            format, args = "%d / %d", {hp, cap}
            if Present(pct) then format = format .. "  ·  %.0f%%"; args[3] = pct end
        elseif Present(pct) then format, args = "%.0f%%", {pct}
        else base = "—" end
    end
    local suffix = ShieldSuffix(shield)
    if base and Public(suffix) then text:SetText(base .. (suffix or "")); return end
    if base then format, args = "%s", {base} end
    if Present(suffix) then
        args[#args + 1] = suffix
        if Method(text, "SetFormattedText", format .. "%s", unpack(args)) then return end
        args[#args] = nil
    end
    -- Retry without a restricted shield suffix if the display sink rejects it.
    if base then text:SetText(base)
    elseif not Method(text, "SetFormattedText", format, unpack(args)) then
        if not fx.full or not Method(text, "SetFormattedText", "%d / %d", hp, cap) then text:SetText("—") end
    end
end
function A:PaintHealth(bar, unit, expectedGUID, cachedHP, cachedMax, trailOnly, expectedToken)
    local fx = bar.fx
    local rawGUID = unit and Raw(UnitGUID, unit)
    local token
    if fx.full then token = self:HealthTokenKey(unit)
    else token = self:TargetHealthTokenKey(unit) end
    local guid = Public(rawGUID) and type(rawGUID) == "string" and rawGUID ~= "" and rawGUID or nil
    if expectedToken and token ~= expectedToken
        or (expectedGUID and guid ~= expectedGUID and (Public(rawGUID) or not expectedToken)) then
        unit, guid, token = nil, nil, nil
    elseif not Public(rawGUID) and token and fx.tokenKey == token then
        guid = fx.guid
    end
    local hp, cap = cachedHP, cachedMax
    if unit then hp, cap = Raw(UnitHealth, unit), Raw(UnitHealthMax, unit) end
    if not unit then
        self:ResetHealthFeedback(bar)
        SetAmount(bar, cap, hp)
        Label(fx, hp, cap)
        return
    end
    local same = (guid and fx.guid and guid == fx.guid)
        or ((not guid or not fx.guid) and token and token == fx.tokenKey)
    if not same or fx.reset or (Number(cap) and fx.maximum and fx.maximum ~= cap) then
        self:ResetHealthFeedback(bar)
    end
    fx.unit, fx.guid, fx.tokenKey = unit, guid, token
    if Number(cap) then fx.maximum = cap end
    if not SetAmount(bar, cap, hp) then
        self:ResetHealthFeedback(bar)
        Label(fx, hp, cap, unit)
        return
    end
    StartTargetWatch(self, bar)
    UpdateTrail(fx, hp, cap, GetTime(), self.db)
    if trailOnly then fx.repaint = true; return end
    local heal, shield = Predictions(fx, unit, self.db)
    if fx.anchored and self.db.healPreview then SetAmount(fx.preview, cap, heal)
    else fx.preview:SetValue(0) end
    if fx.anchored and self.db.shields then SetAmount(fx.shield, cap, shield)
    else fx.shield:SetValue(0) end
    Label(fx, hp, cap, unit, shield)
    fx.repaint = nil
end
local function EachBar(self, callback, ...)
    if not self.rows then return end
    for _, row in ipairs(self.rows) do
        if row.frame:IsShown() then
            callback(self, row.health, ...)
            callback(self, row.targetBar, ...)
        end
    end
end
local function Mark(self, bar, event, unit, guid)
    local fx = bar.fx
    if event == "UNIT_HEALTH" and fx.watchActive then return end
    if fx.unit and (fx.unit == unit or (guid and fx.guid == guid)
        or (not guid and Read(UnitIsUnit, fx.unit, unit) == true)) then
        fx.repaint = true
        if event == "UNIT_HEALTH" then
            fx.changed = true
            -- Preserve consecutive health updates between display refreshes.
            if self.db.progressiveChunks and self.db.barChanges then
                self:PaintHealth(bar, fx.unit, fx.guid, nil, nil, true, fx.tokenKey)
            end
        end
        if event == "UNIT_MAXHEALTH" then fx.reset = true end
    end
end
function A:HealthFeedbackEvent(event, unit)
    if not self.frame or not self.frame:IsShown() or not Public(unit) or type(unit) ~= "string" then return end
    local guid = Read(UnitGUID, unit)
    EachBar(self, Mark, event, unit, type(guid) == "string" and guid or nil)
end
local function Refresh(self, bar, now)
    local fx = bar.fx
    if fx.repaint and fx.unit then self:PaintHealth(bar, fx.unit, fx.guid, nil, nil, false, fx.tokenKey) end
    if not Chunks.Tick(fx, now, PaintTrail) then
        Chunks.Reset(fx)
        fx.chunkFallback = true
        local _, cap = Raw(bar.GetMinMaxValues, bar)
        PaintTrail(fx, cap, Raw(bar.GetValue, bar), true)
    end
    if fx.holdUntil and now >= fx.holdUntil then
        fx.holdUntil = nil
        local _, cap = Raw(bar.GetMinMaxValues, bar)
        local hp = Raw(bar.GetValue, bar)
        PaintTrail(fx, cap, hp, true)
    end
end
function A:TickHealthFeedback(now)
    if self.nextHealthFeedback and now < self.nextHealthFeedback then return end
    self.nextHealthFeedback = now + .07
    EachBar(self, Refresh, now)
end
