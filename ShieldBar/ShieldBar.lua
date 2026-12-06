local ADDON, S = ...
S.version = "0.1.10"
local ICON = "Interface\\AddOns\\ShieldBar\\Icon"
local WHITE = "Interface\\Buttons\\WHITE8X8"
local DEFAULT_X, DEFAULT_Y = 0, -113
local unpack = unpack or table.unpack
local DEFAULT_ACCENT = { r = 0.910, g = 0.129, b = 0.153 }
local C = {
    black = { 0, 0, 0, 1 },
    hull = { 0.025, 0.029, 0.037, 0.96 },
    well = { 0.017, 0.020, 0.026, 0.99 },
    border = { 0.165, 0.182, 0.218, 0.95 },
    hairline = { 0.105, 0.116, 0.142, 0.88 },
    accent = { 0.910, 0.129, 0.153, 1 },
    accentDim = { 0.546, 0.095, 0.115, 0.85 },
    shield = { 0.32, 0.74, 0.96, 1 },
    sheen = { 1, 1, 1, 0.06 },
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
    C.accent[1], C.accent[2], C.accent[3] = r, g, b
    C.accentDim[1], C.accentDim[2], C.accentDim[3] = r * 0.60, g * 0.60, b * 0.60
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
    local top = Fill(target, layer or "BORDER", color, sub)
    local bottom = Fill(target, layer or "BORDER", color, sub)
    local left = Fill(target, layer or "BORDER", color, sub)
    local right = Fill(target, layer or "BORDER", color, sub)
    top:SetPoint("TOPLEFT", i, -i); top:SetPoint("TOPRIGHT", -i, -i); top:SetHeight(1)
    bottom:SetPoint("BOTTOMLEFT", i, i); bottom:SetPoint("BOTTOMRIGHT", -i, i); bottom:SetHeight(1)
    left:SetPoint("TOPLEFT", i, -i - 1); left:SetPoint("BOTTOMLEFT", i, i + 1); left:SetWidth(1)
    right:SetPoint("TOPRIGHT", -i, -i - 1); right:SetPoint("BOTTOMRIGHT", -i, i + 1); right:SetWidth(1)
end
local frame, driver, db
local moving, preview = false, false
local peak, wasRestricted = 0, false
local prediction, alphaCurve, peakCalc, difference, nativeSession
local sumCalc, manaSource, manaID, manaAmount, nativeAmount
local fallbackSource, manaInstance, liveLayer
local meterCalc, pollPending
local Schedule

local function Secret(v) return issecretvalue and issecretvalue(v) end
local function Number(v)
    return not Secret(v) and type(v) == "number" and v == v and math.abs(v) < math.huge
end
local function SameNumber(v, expected) return Number(v) and v == expected end
local function Amount(v) return Secret(v) or (Number(v) and v >= 0) end
local function Raw(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, a = pcall(fn, ...)
    if ok then return a end
end
local function Call(obj, key, ...)
    return obj and type(obj[key]) == "function" and pcall(obj[key], obj, ...)
end
local function Offset(v, default)
    if not Number(v) then return default end
    return math.min(10000, math.max(-10000, v))
end
local function Commas(value)
    return (string.format("%.0f", value):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end
local function Chat(text)
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("Shield Bar: " .. text) end
end
local function Position()
    if not frame then return end
    frame:ClearAllPoints()
    frame:SetPoint("CENTER", UIParent, "CENTER", db.x, db.y)
end
local function FinishMove()
    if not moving then return end
    moving = false
    frame:StopMovingOrSizing()
    local x, y = frame:GetCenter()
    local rootX, rootY = UIParent:GetCenter()
    if Number(x) and Number(y) and Number(rootX) and Number(rootY) then
        db.x, db.y = Offset(x - rootX, DEFAULT_X), Offset(y - rootY, DEFAULT_Y)
    end
    Position()
end
local function CreateDisplay(f)
    local bg = Fill(f, "BACKGROUND", C.hull, 0)
    bg:SetAllPoints()
    f.back = bg
    Border(f, C.black, "BORDER", 0, 0)
    Border(f, C.border, "BORDER", 1, 1)
    local topStripe = Fill(f, "OVERLAY", C.accent, 2)
    topStripe:SetPoint("TOPLEFT", 2, -2)
    topStripe:SetPoint("TOPRIGHT", -2, -2)
    topStripe:SetHeight(2)
    f.topStripe = topStripe

    local corners = CreateFrame("Frame", nil, f)
    corners:SetAllPoints()
    if corners.EnableMouse then corners:EnableMouse(false) end
    corners:SetFrameLevel(f:GetFrameLevel() + 10)
    local tickParts = {}
    for _, pt in ipairs({ { "TOPLEFT", 2, -2 }, { "TOPRIGHT", -2, -2 }, { "BOTTOMLEFT", 2, 2 }, { "BOTTOMRIGHT", -2, 2 } }) do
        local h = Fill(corners, "OVERLAY", C.accentDim); h:SetPoint(pt[1], corners, pt[1], pt[2], pt[3]); h:SetSize(6, 1)
        local v = Fill(corners, "OVERLAY", C.accentDim); v:SetPoint(pt[1], corners, pt[1], pt[2], pt[3]); v:SetSize(1, 4)
        tickParts[#tickParts + 1] = h; tickParts[#tickParts + 1] = v
    end
    corners.textures = tickParts
    f.cornerTicks = corners

    local well = CreateFrame("Frame", nil, f)
    well:SetPoint("TOPLEFT", 8, -8)
    well:SetPoint("BOTTOMRIGHT", -84, 6)
    well:SetFrameLevel(f:GetFrameLevel() + 1)
    Fill(well, "BACKGROUND", C.well, 0):SetAllPoints()
    Border(well, C.hairline, "BORDER", 0, 1)

    local bar = CreateFrame("StatusBar", nil, well)
    bar:SetPoint("TOPLEFT", 1, -1)
    bar:SetPoint("BOTTOMRIGHT", -1, 1)
    bar:SetFrameLevel(well:GetFrameLevel() + 1)
    bar:SetStatusBarTexture(WHITE)
    bar:SetStatusBarColor(unpack(C.shield))
    local sheen = Fill(bar, "BORDER", C.sheen, 1)
    sheen:SetPoint("TOPLEFT", 0, 0); sheen:SetPoint("TOPRIGHT", 0, 0); sheen:SetHeight(1)

    local barOverlay = CreateFrame("Frame", nil, bar)
    barOverlay:SetAllPoints()
    if barOverlay.EnableMouse then barOverlay:EnableMouse(false) end
    barOverlay:SetFrameLevel(bar:GetFrameLevel() + 2)
    local barW = 234
    for q = 1, 3 do
        local tick = Fill(barOverlay, "OVERLAY", { 0, 0, 0, 0.55 }, 2)
        tick:SetPoint("BOTTOM", barOverlay, "BOTTOMLEFT", barW * (q / 4), 0)
        tick:SetSize(1, 4)
    end
    f.bar = bar

    local valueWell = CreateFrame("Frame", nil, f)
    valueWell:SetPoint("TOPRIGHT", -7, -8)
    valueWell:SetPoint("BOTTOMRIGHT", -7, 6)
    valueWell:SetWidth(71)
    valueWell:SetFrameLevel(f:GetFrameLevel() + 1)
    Fill(valueWell, "BACKGROUND", C.well, 0):SetAllPoints()
    Border(valueWell, C.hairline, "BORDER", 0, 1)

    local value = valueWell:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    value:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 11, "")
    if value.SetShadowOffset then value:SetShadowOffset(1, -1) end
    if value.SetShadowColor then value:SetShadowColor(0, 0, 0, 0.85) end
    value:SetPoint("RIGHT", -7, 0)
    value:SetWidth(58)
    value:SetJustifyH("RIGHT")
    value:SetWordWrap(false)
    f.value = value

    OnTheme(function()
        topStripe:SetColorTexture(unpack(C.accent))
        local r, g, b, a = unpack(C.accentDim)
        for _, t in ipairs(tickParts) do t:SetColorTexture(r, g, b, a) end
    end)
end
local function EnsureFrame()
    if frame then return frame end
    SyncTheme()
    frame = CreateFrame("Frame", "ShieldBarFrame", UIParent)
    frame:SetSize(328, 38)
    frame:SetFrameStrata("MEDIUM")
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(false)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function(self)
        if preview then moving = true; self:StartMoving() end
    end)
    frame:SetScript("OnDragStop", FinishMove)
    frame:SetScript("OnMouseUp", function(_, button)
        if preview and button == "RightButton" then S.TogglePreview() end
    end)
    CreateDisplay(frame)
    frame:Hide()
    Position()
    return frame
end
local function Calculator()
    local calc = Raw(CreateUnitHealPredictionCalculator)
    if not Secret(calc) and calc then return calc end
end
function S.NativeManaRemainder(absorbed, threshold)
    if meterCalc == nil then
        local calc = Calculator()
        meterCalc = calc and Call(calc, "SetPredictedValues", {health = 4, healthMax = 10})
            and SameNumber(Raw(calc.GetMissingHealth, calc), 6) and calc or false
    end
    if meterCalc and Call(meterCalc, "SetPredictedValues", {health = absorbed, healthMax = threshold}) then
        return Raw(meterCalc.GetMissingHealth, meterCalc)
    end
end
local function ReadAbsorbs()
    local value = Raw(UnitGetTotalAbsorbs, "player")
    if Amount(value) then return value end
    if type(UnitGetDetailedHealPrediction) ~= "function" then return end
    if prediction == nil then prediction = Calculator() or false end
    if prediction and pcall(UnitGetDetailedHealPrediction, "player", "player", prediction) then
        return Raw(prediction.GetTotalDamageAbsorbs, prediction)
    end
end
local function NativeSum(a, b)
    if sumCalc == nil then
        local calc = Calculator()
        local mode = Enum and Enum.UnitMaximumHealthMode and Enum.UnitMaximumHealthMode.WithAbsorbs or 1
        sumCalc = calc and Call(calc, "SetMaximumHealthMode", mode)
            and Call(calc, "SetPredictedValues", {healthMax = 5, totalDamageAbsorbs = 7})
            and SameNumber(Raw(calc.GetMaximumHealth, calc), 12) and calc or false
    end
    if sumCalc and Call(sumCalc, "SetPredictedValues", {healthMax = a, totalDamageAbsorbs = b}) then
        return Raw(sumCalc.GetMaximumHealth, sumCalc)
    end
end
local function ReadCombined()
    local ordinary = ReadAbsorbs()
    local mana, source, id, fallback, method, instance = S.ReadManaShield()
    nativeAmount, manaAmount, manaSource, manaID = ordinary, mana, source, id
    fallbackSource, manaInstance = method, instance
    if not source then return ordinary end

    local alternate = (fallback or 0) + (Number(ordinary) and ordinary or 0)
    local label = alternate == 0 and "Active" or nil
    local fromMeter = source == "damage meter estimate"
    if Number(mana) and Number(ordinary) then return ordinary + mana, fromMeter end

    local value, estimated, guard = nil, fromMeter, nil
    if Amount(mana) then
        value = mana
        if Amount(ordinary) and not SameNumber(ordinary, 0) then
            local combined = NativeSum(mana, ordinary)
            if Amount(combined) and not SameNumber(combined, 0) then
                value = combined
            else estimated = true end
        end
        if Secret(mana) then guard = mana
        elseif Secret(value) then guard = value end
    elseif Secret(ordinary) then
        if fallback then value = NativeSum(fallback, ordinary)
        else value = ordinary end
        if Secret(value) then guard = value end
        estimated = true
    end
    if Amount(value) and not SameNumber(value, 0) then
        return value, estimated, guard, alternate, label
    end
    return alternate, true, nil, nil, label
end
local function NativePeak(value)
    -- Use native calculator and StatusBar sinks for restricted amounts.
    -- Their numbers are never compared, added, or saved by addon Lua.
    if peakCalc == nil then
        difference, peakCalc = Calculator(), Calculator()
        local mode = Enum and Enum.UnitMaximumHealthMode and Enum.UnitMaximumHealthMode.WithAbsorbs or 1
        if not (difference and peakCalc and Call(peakCalc, "SetMaximumHealthMode", mode)
            and Call(difference, "SetPredictedValues", {health = 5, healthMax = 10})
            and SameNumber(Raw(difference.GetMissingHealth, difference), 5)
            and Call(peakCalc, "SetPredictedValues", {healthMax = 5, totalDamageAbsorbs = 5})
            and SameNumber(Raw(peakCalc.GetMaximumHealth, peakCalc), 10)) then peakCalc = false end
    end
    if not peakCalc then return end
    if nativeSession == nil then
        nativeSession = Call(peakCalc, "SetPredictedValues", {healthMax = math.max(1, peak), totalDamageAbsorbs = 0})
    end
    if not nativeSession then return end
    local held = Raw(peakCalc.GetMaximumHealth, peakCalc)
    if Amount(held) and Call(difference, "SetPredictedValues", {health = value, healthMax = held}) then
        local missing = Raw(difference.GetMissingHealth, difference)
        if Amount(missing) and Call(peakCalc, "SetPredictedValues", {healthMax = value, totalDamageAbsorbs = missing}) then
            return Raw(peakCalc.GetMaximumHealth, peakCalc)
        end
    end
    nativeSession = false
end
local function RestrictedAlpha(value)
    if alphaCurve == nil then
        local curve = Raw(C_CurveUtil and C_CurveUtil.CreateCurve)
        alphaCurve = not Secret(curve) and curve and Call(curve, "AddPoint", 0, 0)
            and Call(curve, "AddPoint", 1, 1) and curve or false
    end
    if alphaCurve then return Raw(alphaCurve.Evaluate, alphaCurve, value) end
end
local function ResetPeak()
    peak, wasRestricted, nativeSession = 0, false, nil
end
local function SetFill(f, value, capacity)
    if not Call(f.bar, "SetMinMaxValues", 0, capacity) then
        local health = Raw(UnitHealthMax, "player")
        if not Amount(health) or (Number(health) and health <= 0) or not Call(f.bar, "SetMinMaxValues", 0, health) then
            f.bar:SetMinMaxValues(0, 1)
        end
    end
    if Call(f.bar, "SetValue", value) then return true end
    f.bar:SetValue(0)
end
local function Paint(value, capacity, restricted, prefix, label)
    local f = EnsureFrame()
    if liveLayer then liveLayer:Hide() end
    prefix = prefix or ""
    SetFill(f, value, capacity)
    if restricted then
        if not Call(f.value, "SetFormattedText", prefix .. "%d", value) then f.value:SetText("—") end
        local alpha = RestrictedAlpha(value)
        if not Amount(alpha) or not Call(f, "SetAlpha", alpha) then f:SetAlpha(1) end
    else
        f.value:SetText(label or (prefix .. Commas(value)))
        f:SetAlpha(1)
    end
    f:Show()
end
local function PaintGuarded(value, capacity, estimated, guard, alternate, label)
    -- Keep an estimate underneath the live readout. A native curve selects
    -- visibility without asking Lua to test a restricted number for zero.
    Paint(alternate, math.max(1, peak, alternate), false, "~", label)
    local alpha = RestrictedAlpha(guard)
    if not Amount(alpha) then return end
    if not liveLayer then
        liveLayer = CreateFrame("Frame", nil, frame)
        liveLayer:SetAllPoints(frame)
        liveLayer:SetFrameLevel(frame:GetFrameLevel() + 3)
        CreateDisplay(liveLayer)
    end
    if SetFill(liveLayer, value, capacity)
        and Call(liveLayer.value, "SetFormattedText", estimated and "~%d" or "%d", value)
        and Call(liveLayer, "SetAlpha", alpha) then liveLayer:Show() end
end
local function Refresh()
    if not db or not db.enabled then if frame then frame:Hide() end; return end
    local value, estimated, guard, alternate, label = ReadCombined()
    if manaSource and not pollPending and C_Timer and C_Timer.After then
        pollPending = true
        C_Timer.After(.25, function()
            pollPending = false
            if manaSource and db and db.enabled then Schedule() end
        end)
    end
    local restricted = Secret(value)
    local guarded = Secret(guard)
    local capacity
    if guarded then peak = math.max(peak, alternate) end
    if restricted then
        if not wasRestricted then nativeSession = nil end
        wasRestricted = true
        capacity = NativePeak(value)
        if not Amount(capacity) then
            if peak > 0 then capacity = peak else capacity = Raw(UnitHealthMax, "player") end
        end
        if not Amount(capacity) or (Number(capacity) and capacity <= 0) then capacity = 1 end
    elseif Number(value) and value > 0 then
        wasRestricted = false
        peak = math.max(peak, value)
        capacity = peak
    elseif Number(value) and value == 0 then ResetPeak() end
    if preview then Paint(1250, 1800, false)
    elseif guarded then PaintGuarded(value, capacity, estimated, guard, alternate, label)
    elseif restricted then Paint(value, capacity, true, estimated and "~")
    elseif Number(value) and value > 0 then Paint(value, capacity, false, estimated and "~")
    elseif label then Paint(0, 1, false, nil, label)
    elseif frame then frame:Hide() end
end
local function Enable(value)
    if not db then return end
    db.enabled = value == true
    if not db.enabled then
        FinishMove(); preview = false; ResetPeak()
        S.ResetManaShield()
        manaSource = nil
        if frame then frame:EnableMouse(false); frame:Hide() end
    else Refresh() end
end
function S.TogglePreview()
    if not db then return end
    if preview then
        FinishMove()
        preview = false
        frame:EnableMouse(false)
    else
        db.enabled = true
        preview = true
        EnsureFrame():EnableMouse(true)
        Chat("Drag to position. Right-click or type /shieldbar when done.")
    end
    Refresh()
end
local function ResetPosition()
    db.x, db.y = DEFAULT_X, DEFAULT_Y
    Position()
end
local function Register()
    SyncTheme()
    if not (ArchmageX and type(ArchmageX.Register) == "function") then return end
    ArchmageX:Register(ADDON, {
        title = "Shield Bar", version = S.version, alias = "shieldbar", experimental = true, icon = ICON,
        description = "One bar for your total remaining damage absorbs.",
        open = S.TogglePreview, isEnabled = function() return db.enabled end, setEnabled = Enable,
        options = {
            {kind = "check", label = "Enable Shield Bar", get = function() return db.enabled end, set = Enable},
            {kind = "action", label = "Preview / Move", run = S.TogglePreview},
            {kind = "action", label = "Reset Position", run = ResetPosition},
            {kind = "note", label = "Shows your combined remaining shields. Right-click the preview when you finish moving it."},
        },
    })
end
local function DescribeAmount(value)
    if Secret(value) then return "restricted" end
    if Number(value) then return Commas(value) end
    return "unavailable"
end
local function Debug()
    ReadCombined()
    local rank = manaID and (" [spell " .. manaID .. "]") or ""
    local instance = manaInstance and (" [aura " .. manaInstance .. "]") or ""
    Chat("v" .. S.version .. " | Native absorbs: " .. DescribeAmount(nativeAmount) .. "; Mana Shield: "
        .. (manaSource or "not detected") .. rank .. instance .. " (" .. DescribeAmount(manaAmount) .. ")"
        .. (fallbackSource and ("; fallback: " .. fallbackSource) or "")
        .. "; damage meter: " .. S.ManaMeterStatus() .. ".")
end
SLASH_ARCHMAGEXSHIELDBAR1 = "/shieldbar"
SlashCmdList.ARCHMAGEXSHIELDBAR = function(message)
    if not db then return end
    local cmd = (message or ""):match("^%s*(%S*)"):lower()
    if cmd == "on" then Enable(true)
    elseif cmd == "off" then Enable(false)
    elseif cmd == "reset" then ResetPosition()
    elseif cmd == "debug" then Debug()
    elseif cmd == "" or cmd == "move" or cmd == "preview" then S.TogglePreview()
    else Chat("/shieldbar [move|on|off|reset|debug]") end
end
Schedule = function()
    if not db or not db.enabled then return end
    driver:SetScript("OnUpdate", function(self)
        self:SetScript("OnUpdate", nil)
        Refresh()
    end)
end
driver = CreateFrame("Frame")
for _, event in ipairs({"ADDON_LOADED", "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD",
    "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_DEAD", "PLAYER_ALIVE"}) do
    driver:RegisterEvent(event)
end
for _, event in ipairs({"UNIT_ABSORB_AMOUNT_CHANGED", "UNIT_AURA", "UNIT_MAXHEALTH",
    "UNIT_SPELLCAST_SUCCEEDED", "UNIT_POWER_UPDATE"}) do
    if not Call(driver, "RegisterUnitEvent", event, "player") then Call(driver, "RegisterEvent", event) end
end
for _, event in ipairs({"DAMAGE_METER_COMBAT_SESSION_UPDATED", "DAMAGE_METER_RESET",
    "ADDON_RESTRICTION_STATE_CHANGED"}) do
    Call(driver, "RegisterEvent", event)
end
driver:SetScript("OnEvent", function(self, event, unit, arg2, spellID)
    if event == "ADDON_LOADED" then
        if unit == ADDON then
            if type(ShieldBarDB) ~= "table" then ShieldBarDB = {} end
            db = ShieldBarDB
            if type(db.enabled) ~= "boolean" then db.enabled = false end
            db.x, db.y = Offset(db.x, DEFAULT_X), Offset(db.y, DEFAULT_Y)
            Register()
            local loggedIn = Raw(IsLoggedIn)
            if not Secret(loggedIn) and loggedIn == true then Schedule() end
        elseif unit == "ArchmageX" and db then Register() end
    elseif event == "PLAYER_DEAD" then
        self:SetScript("OnUpdate", nil)
        ResetPeak()
        S.ResetManaShield()
        manaSource = nil
        if frame and not preview then frame:Hide() end
    elseif event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD" then
        S.CacheManaMeterPlayer()
        S.ResetManaShield()
        ResetPeak(); Schedule()
    elseif event == "DAMAGE_METER_COMBAT_SESSION_UPDATED" then
        S.ObserveMeterSession(unit, arg2)
        if manaSource then Schedule() end
    elseif event == "DAMAGE_METER_RESET" then
        S.ResetManaMeterSession()
        if manaSource then Schedule() end
    elseif event:sub(1, 5) ~= "UNIT_" or (not Secret(unit) and unit == "player") then
        if event == "UNIT_SPELLCAST_SUCCEEDED" then
            if not (db and db.enabled and S.NoteManaCast(spellID)) and not manaSource then return end
        elseif event == "UNIT_AURA" and db and db.enabled then
            S.ObserveManaAura(arg2)
        elseif event == "UNIT_POWER_UPDATE" and
            (not manaSource or Secret(arg2) or arg2 ~= "MANA") then return end
        Schedule()
    end
end)
