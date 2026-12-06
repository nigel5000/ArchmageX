local addon = ...
local VERSION = "0.1.8"
local ICON_SIZE = 56
local HEIGHT_ABOVE_NAMEPLATE = 8
local unpack = unpack or table.unpack
local DEFAULT_ACCENT = { r = 0.910, g = 0.129, b = 0.153 }
local COLORS = {
    black = { 0, 0, 0, 1 },
    border = { 0.165, 0.182, 0.218, 0.95 },
    accent = { 0.910, 0.129, 0.153, 1 },
    accentDim = { 0.546, 0.095, 0.115, 0.88 },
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
    COLORS.accent[1], COLORS.accent[2], COLORS.accent[3] = r, g, b
    COLORS.accentDim[1], COLORS.accentDim[2], COLORS.accentDim[3] = r * 0.60, g * 0.60, b * 0.60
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

local POLYMORPH_SPELL_IDS = {
    [118] = true,     -- Sheep ranks 1–4
    [12824] = true,
    [12825] = true,
    [12826] = true,
    [28271] = true,   -- Turtle
    [28272] = true,   -- Pig
    [434754] = true,  -- Odd Melon
    [1320379] = true, -- Additional Forever sheep aura IDs
    [1324187] = true,
    [1324188] = true,
    [1324189] = true,
}

local displaysByPlate = {}
local activeByUnit = {}
local db

local function InitializeAuraButton(button, container)
    button:SetPoint("BOTTOM", container, "BOTTOM")
    button:SetSize(ICON_SIZE, ICON_SIZE)
    button:EnableMouse(false)

    local outer = Fill(button, "BACKGROUND", COLORS.black, 0)
    outer:SetPoint("TOPLEFT", -2, 2)
    outer:SetPoint("BOTTOMRIGHT", 2, -2)

    local inner = Fill(button, "BORDER", COLORS.border, 0)
    inner:SetPoint("TOPLEFT", -1, 1)
    inner:SetPoint("BOTTOMRIGHT", 1, -1)

    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetAllPoints()
    if icon.SetTexCoord then icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
    button:SetIcon(icon)

    local crown = Fill(button, "OVERLAY", COLORS.accent, 2)
    crown:SetPoint("TOPLEFT", -1, 1)
    crown:SetPoint("TOPRIGHT", 1, 1)
    crown:SetHeight(2)

    local tickParts = {}
    for _, pt in ipairs({ { "TOPLEFT", -1, 1 }, { "TOPRIGHT", 1, 1 }, { "BOTTOMLEFT", -1, -1 }, { "BOTTOMRIGHT", 1, -1 } }) do
        local h = Fill(button, "OVERLAY", COLORS.accentDim, 3); h:SetPoint(pt[1], button, pt[1], pt[2], pt[3]); h:SetSize(5, 1)
        local v = Fill(button, "OVERLAY", COLORS.accentDim, 3); v:SetPoint(pt[1], button, pt[1], pt[2], pt[3]); v:SetSize(1, 5)
        tickParts[#tickParts + 1] = h; tickParts[#tickParts + 1] = v
    end
    OnTheme(function()
        crown:SetColorTexture(unpack(COLORS.accent))
        local r, g, b, a = unpack(COLORS.accentDim)
        for _, t in ipairs(tickParts) do t:SetColorTexture(r, g, b, a) end
    end)

    local cooldown = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
    cooldown:SetAllPoints()
    cooldown:EnableMouse(false)
    cooldown:SetDrawSwipe(true)
    cooldown:SetReverse(true)
    cooldown:SetHideCountdownNumbers(false)
    if cooldown.SetMinimumCountdownDuration then
        cooldown:SetMinimumCountdownDuration(0)
    end
    button:SetDurationCooldown(cooldown)
end

local function CreateDisplay(plate)
    local container = CreateFrame("AuraContainer", nil, plate, "CustomAuraContainerTemplate")
    container:Hide()
    container:SetPoint("BOTTOM", plate, "TOP", 0, HEIGHT_ABOVE_NAMEPLATE)

    -- The engine filters and draws this aura, including when its data is secret to Lua.
    container:AddAuraSlot("Polymorph", "HARMFUL|INCLUDE_NAME_PLATE_ONLY", {
        candidateFilters = { includeSpellIDs = POLYMORPH_SPELL_IDS },
        initializeFrame = function(button)
            InitializeAuraButton(button, container)
        end,
    })

    return { container = container, plate = plate }
end

local function RestoreBlizzardNameplate(display)
    local frame = display.hiddenFrame
    if frame and not frame:IsForbidden() then
        local alpha = frame:GetAlpha()
        if (not issecretvalue or not issecretvalue(alpha)) and alpha == 0 then
            frame:SetAlpha(display.previousAlpha)
        end
    end
    display.hiddenFrame = nil
    display.previousAlpha = nil
end

local function UpdateBlizzardNameplate(display)
    local frame = display.plate.UnitFrame
    if not db.hideBlizzardNameplates or frame ~= display.hiddenFrame then
        RestoreBlizzardNameplate(display)
    end
    if not db.hideBlizzardNameplates or not frame or frame:IsForbidden() then
        return
    end

    -- Hide only Blizzard's visual child. The timer and click targeting stay active.
    local alpha = frame:GetAlpha()
    if (not issecretvalue or not issecretvalue(alpha)) and type(alpha) == "number" and alpha ~= 0 then
        display.hiddenFrame = frame
        display.previousAlpha = alpha
        frame:SetAlpha(0)
    end
end

local function Detach(unit)
    local display = activeByUnit[unit]
    if not display then
        return
    end

    activeByUnit[unit] = nil
    display.unit = nil
    RestoreBlizzardNameplate(display)
    -- Hiding unregisters aura updates. SetUnit requires a string, and Show refreshes even for a reused token.
    display.container:Hide()
end

local function IsNameplateUnit(unit)
    return (not issecretvalue or not issecretvalue(unit))
        and type(unit) == "string" and unit:match("^nameplate%d+$")
end

local function Attach(unit)
    if not IsNameplateUnit(unit) then
        return
    end

    local plate = C_NamePlate.GetNamePlateForUnit(unit)
    local attackable = UnitCanAttack("player", unit)
    if not plate or plate:IsForbidden() or (issecretvalue and issecretvalue(attackable)) or not attackable then
        Detach(unit)
        return
    end

    local display = displaysByPlate[plate]
    if display and activeByUnit[unit] == display then
        UpdateBlizzardNameplate(display)
        return
    end

    Detach(unit)
    if not display then
        display = CreateDisplay(plate)
        displaysByPlate[plate] = display
    elseif display.unit then
        Detach(display.unit)
    end

    display.unit = unit
    activeByUnit[unit] = display
    UpdateBlizzardNameplate(display)
    display.container:SetUnit(unit)
    display.container:Show()
end

local function ClearDisplays()
    for unit in pairs(activeByUnit) do
        Detach(unit)
    end
end

local function AttachVisiblePlates()
    for _, plate in ipairs(C_NamePlate.GetNamePlates()) do
        if not plate:IsForbidden() then
            local unit = plate.namePlateUnitToken
            if not IsNameplateUnit(unit) and plate.GetUnit then
                unit = plate:GetUnit()
            end
            Attach(unit)
        end
    end
end

local events = CreateFrame("Frame")
local trackingEvents = {
    "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED", "PLAYER_ENTERING_WORLD", "UNIT_FACTION",
}

local function UpdateTracking()
    for _, event in ipairs(trackingEvents) do
        if db.enabled then
            events:RegisterEvent(event)
        else
            events:UnregisterEvent(event)
        end
    end
    if db.enabled then
        AttachVisiblePlates()
    else
        ClearDisplays()
    end
end

local function IsEnabled()
    return db.enabled
end

local function SetEnabled(enabled)
    enabled = enabled == true
    if db.enabled ~= enabled then
        db.enabled = enabled
        UpdateTracking()
    end
end

local function SetHideBlizzardNameplates(hidden)
    db.hideBlizzardNameplates = hidden == true
    for _, display in pairs(activeByUnit) do
        UpdateBlizzardNameplate(display)
    end
end

local function RegisterWithArchmageX()
    SyncTheme()
    local hub = ArchmageX
    if not hub or type(hub.Register) ~= "function" or hub:IsManaging(addon) then
        return
    end

    local label = "Show Polymorph timer"
    hub:Register(addon, {
        title = "Sheep Timer",
        version = VERSION,
        alias = "sheep",
        icon = "Interface\\AddOns\\SheepTimer\\Icon",
        description = "Show the Polymorph icon and countdown above enemy nameplates.",
        isEnabled = IsEnabled,
        setEnabled = SetEnabled,
        toggleLabel = label,
        options = {
            { kind = "check", label = label, get = IsEnabled, set = SetEnabled },
            { kind = "check", label = "Hide Blizzard enemy nameplates",
              get = function() return db.hideBlizzardNameplates end, set = SetHideBlizzardNameplates },
            { kind = "note", label = "Keep enemy nameplates enabled in WoW (V by default) so the timer can follow the mob.", height = 42 },
        },
    })
end

events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(_, event, unit)
    if event == "ADDON_LOADED" then
        if unit == addon then
            if type(SheepTimerDB) ~= "table" then
                SheepTimerDB = {}
            end
            db = SheepTimerDB
            if type(db.enabled) ~= "boolean" then
                db.enabled = true
            end
            if type(db.hideBlizzardNameplates) ~= "boolean" then
                db.hideBlizzardNameplates = false
            end
            UpdateTracking()
        end
        if db and (unit == addon or unit == "ArchmageX") then
            RegisterWithArchmageX()
        end
    elseif event == "NAME_PLATE_UNIT_ADDED" then
        Attach(unit)
    elseif event == "NAME_PLATE_UNIT_REMOVED" then
        Detach(unit)
    elseif event == "PLAYER_ENTERING_WORLD" then
        ClearDisplays()
        AttachVisiblePlates()
    elseif event == "UNIT_FACTION" then
        Attach(unit)
    end
end)
