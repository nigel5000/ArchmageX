-- Combo Point Plates 0.2.0 (formerly Rogue Plate Points), intended for WoW: Forever beta 1.60.1.
-- Supports Rogues and Feral Druids (Cat Form). Standalone Lua. No libraries, secure-frame edits, or combat-log parsing.
local ADDON_NAME, _AMX = ...; local M = _AMX and _AMX.Module and _AMX.Module("RoguePlatePoints") or _AMX
local POINTS = 5
local ENERGY = Enum and Enum.PowerType and Enum.PowerType.Energy or 3
local BLIZZARD_BAR_ATLAS = "ui-castingbar-filling-standard"
local BLIZZARD_BAR_FALLBACK = "Interface\\TargetingFrame\\UI-StatusBar"
local BLIZZARD_SPARK_TEX = "Interface\\CastingBar\\UI-CastingBar-Spark"
local defaults = {
    enabled = true, size = 16, gap = 4, x = 0, y = 24,
    shape = "circle", color = "red", border = 2, background = "gray",
    eviscerate = false, rupture = false, betweeneyes = false,
    ferociousbite = false, rip = false,
    amounts = true, lineborder = 1,
    waitingcolor = "FFFFFF", readycolor = "FFD044",
    estimate = "midpoint",
    energy = false, energyshape = "rounded", energycolor = "yellow",
    energymatchwidth = true, energywidth = 96, energyheight = 10,
    energygap = 4, energyy = 0,
    energytexture = false, energyglow = false,
}
local textures = {
    circle = "Interface\\AddOns\\ArchmageX\\Modules\\RoguePlatePoints\\Circle.tga",
    square = "Interface\\Buttons\\WHITE8X8",
}
local colors = {
    red = { fill = { 1, 0.15, 0.15 }, empty = { 0.16, 0.04, 0.04, 0.95 } },
    gold = { fill = { 1, 0.77, 0.18 }, empty = { 0.16, 0.14, 0.10, 0.95 } },
}
local energyColors = {
    yellow = { fill = { 1, 0.88, 0.12 }, empty = { 0.16, 0.14, 0.04, 0.95 } },
    red = { fill = { 1, 0.15, 0.15 }, empty = { 0.16, 0.04, 0.04, 0.95 } },
    gunmetal = { fill = { 0.56, 0.62, 0.70 }, empty = { 0.11, 0.12, 0.14, 0.95 } },
}
local grayFill = { 0.10, 0.10, 0.10, 1 }
local choices = {
    estimate = { "midpoint", "maximum", "minimum" },
    shape = { "circle", "square" },
    color = { "red", "gold" },
    background = { "gray", "tinted" },
    energyshape = { "rounded", "square" },
    energycolor = { "yellow", "red", "gunmetal" },
}
local limits = {
    lineborder = { 0, 8 },
    size = { 6, 40 }, gap = { 0, 20 }, x = { -300, 300 }, y = { -150, 300 }, border = { 0, 8 },
    energywidth = { 20, 400 }, energyheight = { 2, 30 }, energygap = { 0, 60 }, energyy = { -150, 300 },
}
local db
local ready = false
local isRogue = false
local isDruid = false
local isEligible = false
local preview = false
local activeRow
local rows = {}
local platesByUnit = {}

local function Say(message)
    DEFAULT_CHAT_FRAME:AddMessage("|cffffc43dCombo Point Plates:|r " .. message)
end

local function Public(value) return not (issecretvalue and issecretvalue(value)) end
local function Read(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, value = pcall(fn, ...)
    if ok and Public(value) then return value end
end

local function Accessible(frame)
    return Public(frame) and type(frame) == "table" and Read(frame.IsForbidden, frame) == false
end

local function ReadableContainer(frame)
    return Public(frame) and type(frame) == "table" and (not frame.IsForbidden or Accessible(frame))
end

local validStrata = {
    WORLD = true, BACKGROUND = true, LOW = true, MEDIUM = true, HIGH = true,
    DIALOG = true, FULLSCREEN = true, FULLSCREEN_DIALOG = true, TOOLTIP = true,
}

-- Plater owns a separate lowercase unitFrame and can return selected plate
-- types to Blizzard. Its external anchor follows that handoff and name-only mode.
local function HealthBarForPlate(plate)
    local plater = plate.unitFrame
    if Accessible(plater) then
        local onScreen = Public(plater.PlaterOnScreen) and plater.PlaterOnScreen
        if onScreen == true or (onScreen ~= false and Read(plater.IsShown, plater) == true
            and Accessible(plater.healthBar) and Read(plater.healthBar.IsShown, plater.healthBar) == true) then
            if Accessible(plater.healthBar) then return plater.healthBar, plater.healthBar, true end
        end
    end
    local external = plate.PlaterAnchorFrame
    if Accessible(external) then
        local bar = Read(external.GetParent, external)
        return external, Accessible(bar) and bar or nil, true
    end
    local unit = plate.UnitFrame
    if ReadableContainer(unit) then
        local bar = unit.healthBar
        if not Accessible(bar) and ReadableContainer(unit.HealthBarsContainer) then
            bar = unit.HealthBarsContainer.healthBar
        end
        if Accessible(bar) then return bar, bar, false end
    end
end

local function SyncRowLayer(row)
    local parent = row.customPlate and Accessible(row.health) and row.health or row.plate
    if row:GetParent() ~= parent then
        row:SetParent(parent)
        row.layerStrata, row.layerLevel = nil, nil
    end
    local strata = "HIGH"
    if row.customPlate then
        local parentStrata = Read(parent.GetFrameStrata, parent)
        if type(parentStrata) == "string" and validStrata[parentStrata] then
            strata = parentStrata
        end
    end
    if row.layerStrata ~= strata then
        row:SetFrameStrata(strata)
        row.layerStrata = strata
    end
    if row.customPlate then
        local level = Read(parent.GetFrameLevel, parent)
        if type(level) == "number" then
            local targetLevel = math.min(math.max(0, math.floor(level) + 25), 10000)
            if row.layerLevel ~= targetLevel then
                row:SetFrameLevel(targetLevel)
                row.layerLevel = targetLevel
            end
        end
    else
        row.layerLevel = nil
    end
end

local function BindHealthBar(row)
    local anchor, bar, custom = HealthBarForPlate(row.plate)
    local reverse = bar and Read(bar.GetReverseFill, bar) == true
    local vertical = bar and Read(bar.GetOrientation, bar) == "VERTICAL"
    local changed = row.health ~= anchor or row.reverse ~= reverse or row.vertical ~= vertical
        or row.customPlate ~= custom
    if changed then
        row.health, row.reverse, row.vertical, row.customPlate = anchor, reverse, vertical, custom
        row.layerStrata, row.layerLevel = nil, nil
    end
    SyncRowLayer(row)
    return changed
end

local function ChoiceIndex(options, value)
    for index, option in ipairs(options) do
        if value == option then return index end
    end
end

local function LoadSettings()
    if type(RoguePlatePointsDB) ~= "table" then
        RoguePlatePointsDB = {}
    end
    db = RoguePlatePointsDB
    for key, value in pairs(defaults) do
        if type(db[key]) ~= type(value) then
            db[key] = value
        end
    end
    for key, range in pairs(limits) do
        local value = db[key]
        if value ~= value or value < range[1] or value > range[2] then
            db[key] = defaults[key]
        end
    end
    for key, options in pairs(choices) do
        if not ChoiceIndex(options, db[key]) then
            db[key] = defaults[key]
        end
    end
    for _, key in ipairs({"waitingcolor", "readycolor"}) do
        if not db[key]:match("^%x%x%x%x%x%x$") then db[key] = defaults[key] end
    end
    if db.eviscerate and db.rupture and db.betweeneyes then db.betweeneyes = false end
end

local function StylePillParts(left, mid, right, r, g, b, a)
    left:SetTexture(textures.circle)
    left:SetTexCoord(0, 0.5, 0, 1)
    left:SetVertexColor(r, g, b, a)
    right:SetTexture(textures.circle)
    right:SetTexCoord(0.5, 1, 0, 1)
    right:SetVertexColor(r, g, b, a)
    mid:SetTexture(textures.square)
    mid:SetVertexColor(r, g, b, a)
end

local function LayoutPillParts(container, left, mid, right, width, height)
    local radius = math.min(height / 2, width / 2)
    left:ClearAllPoints()
    left:SetPoint("TOPLEFT", container, "TOPLEFT")
    left:SetPoint("BOTTOMLEFT", container, "BOTTOMLEFT")
    left:SetWidth(radius)
    left:Show()
    right:ClearAllPoints()
    right:SetPoint("TOPRIGHT", container, "TOPRIGHT")
    right:SetPoint("BOTTOMRIGHT", container, "BOTTOMRIGHT")
    right:SetWidth(radius)
    right:Show()
    if width > 2 * radius then
        mid:ClearAllPoints()
        mid:SetPoint("TOPLEFT", left, "TOPRIGHT")
        mid:SetPoint("BOTTOMRIGHT", right, "BOTTOMLEFT")
        mid:Show()
    else
        mid:Hide()
    end
end

local function ApplyBlizzardAtlas(tex)
    if not tex then return end
    local atlasOK = false
    if type(tex.SetAtlas) == "function" then
        local hasAtlas = not (C_Texture and type(C_Texture.GetAtlasInfo) == "function")
            or Read(C_Texture.GetAtlasInfo, BLIZZARD_BAR_ATLAS) ~= nil
        if hasAtlas then
            atlasOK = pcall(tex.SetAtlas, tex, BLIZZARD_BAR_ATLAS, false)
        end
    end
    if not atlasOK then
        tex:SetTexture(BLIZZARD_BAR_FALLBACK)
    end
end

local function ApplyGlowGradient(bloom, core, r, g, b)
    local hr, hg, hb = 0.62 + 0.38 * r, 0.62 + 0.38 * g, 0.62 + 0.38 * b
    if type(CreateColor) == "function" and type(bloom.SetGradient) == "function" then
        bloom:SetColorTexture(1, 1, 1, 1)
        bloom:SetGradient("HORIZONTAL", CreateColor(r, g, b, 0), CreateColor(hr, hg, hb, 0.72))
        core:SetColorTexture(1, 1, 1, 1)
        core:SetGradient("HORIZONTAL", CreateColor(hr, hg, hb, 0), CreateColor(1, 1, 1, 0.85))
    else
        bloom:SetColorTexture(hr, hg, hb, 0.45)
        core:SetColorTexture(1, 1, 1, 0.65)
    end
end

local function EnergyFillTint()
    local epal = energyColors[db.energycolor]
    if db.energytexture and db.energycolor == "yellow" then
        return false, 1, 1, 1, epal
    elseif db.energytexture then
        return true, epal.fill[1], epal.fill[2], epal.fill[3], epal
    end
    return false, epal.fill[1], epal.fill[2], epal.fill[3], epal
end

local function Style(row)
    if row.styleShape == db.shape and row.styleColor == db.color and row.styleBackground == db.background
        and row.styleEnergyShape == db.energyshape and row.styleEnergyColor == db.energycolor
        and row.styleEnergyTexture == db.energytexture and row.styleEnergyGlow == db.energyglow then
        return
    end
    local texture = textures[db.shape]
    local palette = colors[db.color]
    local empty = db.background == "gray" and grayFill or palette.empty
    for index = 1, POINTS do
        local cell, bar = row.cells[index], row.bars[index]
        -- Use the same silhouette for the border, empty slot and filled pip.
        -- Only public styling changes; point values still go to native bars.
        cell.border:SetTexture(texture)
        cell.border:SetVertexColor(0.02, 0.02, 0.025, 0.98)
        cell.empty:SetTexture(texture)
        cell.empty:SetVertexColor(empty[1], empty[2], empty[3], empty[4])
        bar:SetStatusBarTexture(texture)
        bar:SetStatusBarColor(palette.fill[1], palette.fill[2], palette.fill[3], 1)
    end
    local e = row.energy
    local desat, fr, fg, fb, epal = EnergyFillTint()
    local eEmpty = db.background == "gray" and grayFill or epal.empty
    StylePillParts(e.borderLeft, e.borderMid, e.borderRight, 0.02, 0.02, 0.025, 0.98)
    StylePillParts(e.emptyLeft, e.emptyMid, e.emptyRight, eEmpty[1], eEmpty[2], eEmpty[3], eEmpty[4])
    StylePillParts(e.fillLeft, e.fillMid, e.fillRight, epal.fill[1], epal.fill[2], epal.fill[3], 1)
    if db.energyshape == "square" then
        if db.energytexture then
            local barTex = e.bar:GetStatusBarTexture()
            if not barTex then e.bar:SetStatusBarTexture(textures.square); barTex = e.bar:GetStatusBarTexture() end
            ApplyBlizzardAtlas(barTex)
            if barTex and type(barTex.SetDesaturated) == "function" then barTex:SetDesaturated(desat) end
        else
            e.bar:SetStatusBarTexture(textures.square)
            local barTex = e.bar:GetStatusBarTexture()
            if barTex and type(barTex.SetDesaturated) == "function" then barTex:SetDesaturated(false) end
        end
        e.bar:SetStatusBarColor(fr, fg, fb, 1)
    else
        e.bar:SetStatusBarTexture(textures.square)
        local barTex = e.bar:GetStatusBarTexture()
        if barTex and type(barTex.SetDesaturated) == "function" then barTex:SetDesaturated(false) end
        e.bar:SetStatusBarColor(1, 1, 1, 0)
        for _, tex in ipairs({ e.texLeft, e.texMid, e.texRight }) do
            ApplyBlizzardAtlas(tex)
            if type(tex.SetDesaturated) == "function" then tex:SetDesaturated(desat) end
            tex:SetVertexColor(fr, fg, fb, 1)
        end
    end
    local gr, gg, gb = epal.fill[1], epal.fill[2], epal.fill[3]
    ApplyGlowGradient(e.bloomLeft, e.coreLeft, gr, gg, gb)
    ApplyGlowGradient(e.bloomMid, e.coreMid, gr, gg, gb)
    ApplyGlowGradient(e.bloomRight, e.coreRight, gr, gg, gb)
    ApplyGlowGradient(e.squareBloom, e.squareCore, gr, gg, gb)
    e.endSpark:SetVertexColor(0.75 + 0.25 * gr, 0.75 + 0.25 * gg, 0.75 + 0.25 * gb, 0.95)
    row.styleShape, row.styleColor, row.styleBackground = db.shape, db.color, db.background
    row.styleEnergyShape, row.styleEnergyColor = db.energyshape, db.energycolor
    row.styleEnergyTexture, row.styleEnergyGlow = db.energytexture, db.energyglow
end

local function AnchorBloomPair(bloom, core, statusTex, bloomW, coreW, shown)
    bloom:ClearAllPoints()
    bloom:SetPoint("TOPRIGHT", statusTex, "TOPRIGHT")
    bloom:SetPoint("BOTTOMRIGHT", statusTex, "BOTTOMRIGHT")
    bloom:SetWidth(bloomW)
    core:ClearAllPoints()
    core:SetPoint("TOPRIGHT", statusTex, "TOPRIGHT")
    core:SetPoint("BOTTOMRIGHT", statusTex, "BOTTOMRIGHT")
    core:SetWidth(coreW)
    if shown then
        bloom:Show()
        core:Show()
    else
        bloom:Hide()
        core:Hide()
    end
end

local function Layout(row)
    Style(row)
    local pipsW = POINTS * db.size + (POINTS - 1) * db.gap
    row:SetSize(pipsW, db.size)
    -- Anchor our own frame only. Do not move Blizzard's health bar or name.
    local anchor = row.health or row.plate
    row:ClearAllPoints()
    local e = row.energy
    if db.energy then
        local barW = db.energymatchwidth and pipsW or db.energywidth
        local barH = db.energyheight
        local barGap = db.energygap
        row:SetPoint("BOTTOM", anchor, "TOP", db.x, db.y + db.energyy + barH + barGap)
        e:SetSize(barW, barH)
        e:ClearAllPoints()
        e:SetPoint("TOP", row, "BOTTOM", 0, -barGap)
        local eInset = math.min(db.border, math.max(0, (math.min(barW, barH) - 2) / 2))
        local innerW = math.max(2, barW - 2 * eInset)
        local innerH = math.max(2, barH - 2 * eInset)
        e.inner:ClearAllPoints()
        e.inner:SetPoint("TOPLEFT", e, "TOPLEFT", eInset, -eInset)
        e.inner:SetPoint("BOTTOMRIGHT", e, "BOTTOMRIGHT", -eInset, eInset)
        local statusTex = e.bar:GetStatusBarTexture()
        e.clip:ClearAllPoints()
        e.clip:SetAllPoints(statusTex)
        e.squareGlowClip:ClearAllPoints()
        e.squareGlowClip:SetAllPoints(statusTex)
        local bloomW = math.min(innerW * 0.38, math.max(14, innerH * 2.2))
        local coreW = math.max(4, innerH * 0.45)
        e.sparkGate:ClearAllPoints()
        e.sparkGate:SetPoint("TOPLEFT", e.inner, "TOPLEFT", -32, barH)
        e.sparkGate:SetPoint("BOTTOMRIGHT", e.inner, "BOTTOMRIGHT", 32, -barH)
        e.endSpark:ClearAllPoints()
        e.endSpark:SetPoint("CENTER", statusTex, "RIGHT", 0, 0)
        e.endSpark:SetSize(math.max(10, barH * 1.15), barH * 1.9)
        if db.energyshape == "square" then
            e.borderLeft:Hide()
            e.borderRight:Hide()
            e.borderMid:ClearAllPoints()
            e.borderMid:SetAllPoints(e)
            e.borderMid:Show()
            e.emptyLeft:Hide()
            e.emptyRight:Hide()
            e.emptyMid:ClearAllPoints()
            e.emptyMid:SetAllPoints(e.inner)
            e.emptyMid:Show()
            e.clip:Hide()
            e.texLeftClip:Hide()
            e.texMidClip:Hide()
            e.texRightClip:Hide()
            AnchorBloomPair(e.squareBloom, e.squareCore, statusTex, bloomW, coreW, db.energyglow)
            if db.energyglow then e.squareGlowClip:Show() else e.squareGlowClip:Hide() end
        else
            e.squareGlowClip:Hide()
            LayoutPillParts(e, e.borderLeft, e.borderMid, e.borderRight, barW, barH)
            LayoutPillParts(e.inner, e.emptyLeft, e.emptyMid, e.emptyRight, innerW, innerH)
            if db.energytexture then
                e.fillLeft:Hide(); e.fillMid:Hide(); e.fillRight:Hide()
            else
                LayoutPillParts(e.fillWrap, e.fillLeft, e.fillMid, e.fillRight, innerW, innerH)
            end
            local innerR = math.min(innerH / 2, innerW / 2)
            local useZones = db.energytexture or db.energyglow
            if useZones then
                e.texLeftClip:ClearAllPoints()
                e.texLeftClip:SetPoint("TOPLEFT", e.fillWrap, "TOPLEFT")
                e.texLeftClip:SetPoint("BOTTOMLEFT", e.fillWrap, "BOTTOMLEFT")
                e.texLeftClip:SetWidth(innerR)
                e.texLeftClip:Show()
                e.texRightClip:ClearAllPoints()
                e.texRightClip:SetPoint("TOPRIGHT", e.fillWrap, "TOPRIGHT")
                e.texRightClip:SetPoint("BOTTOMRIGHT", e.fillWrap, "BOTTOMRIGHT")
                e.texRightClip:SetWidth(innerR)
                e.texRightClip:Show()
                if innerW > 2 * innerR then
                    e.texMidClip:ClearAllPoints()
                    e.texMidClip:SetPoint("TOPLEFT", e.texLeftClip, "TOPRIGHT")
                    e.texMidClip:SetPoint("BOTTOMRIGHT", e.texRightClip, "BOTTOMLEFT")
                    e.texMidClip:Show()
                else
                    e.texMidClip:Hide()
                end
                if e.maskLeft then
                    e.maskLeft:ClearAllPoints()
                    e.maskLeft:SetPoint("LEFT", e.inner, "LEFT")
                    e.maskLeft:SetSize(innerH, innerH)
                end
                if e.maskRight then
                    e.maskRight:ClearAllPoints()
                    e.maskRight:SetPoint("RIGHT", e.inner, "RIGHT")
                    e.maskRight:SetSize(innerH, innerH)
                end
                if db.energytexture then
                    e.texLeft:Show(); e.texMid:Show(); e.texRight:Show()
                else
                    e.texLeft:Hide(); e.texMid:Hide(); e.texRight:Hide()
                end
                AnchorBloomPair(e.bloomLeft, e.coreLeft, statusTex, bloomW, coreW, db.energyglow)
                AnchorBloomPair(e.bloomMid, e.coreMid, statusTex, bloomW, coreW, db.energyglow)
                AnchorBloomPair(e.bloomRight, e.coreRight, statusTex, bloomW, coreW, db.energyglow)
            else
                e.texLeftClip:Hide()
                e.texMidClip:Hide()
                e.texRightClip:Hide()
            end
        end
        if not db.energyglow then e.sparkClip:Hide() end
        e:Show()
    else
        row:SetPoint("BOTTOM", anchor, "TOP", db.x, db.y)
        e:Hide()
    end
    -- Keep at least a 2-unit interior on small pips. Preserve the saved
    -- thickness so enlarging the pips restores the requested border.
    local inset = math.min(db.border, (db.size - 2) / 2)
    for index = 1, POINTS do
        local cell, bar = row.cells[index], row.bars[index]
        cell:SetSize(db.size, db.size)
        cell:ClearAllPoints()
        cell:SetPoint("LEFT", row, "LEFT", (index - 1) * (db.size + db.gap), 0)
        cell.empty:ClearAllPoints()
        cell.empty:SetPoint("TOPLEFT", cell, "TOPLEFT", inset, -inset)
        cell.empty:SetPoint("BOTTOMRIGHT", cell, "BOTTOMRIGHT", -inset, inset)
        bar:ClearAllPoints()
        bar:SetPoint("TOPLEFT", cell, "TOPLEFT", inset, -inset)
        bar:SetPoint("BOTTOMRIGHT", cell, "BOTTOMRIGHT", -inset, inset)
    end
end

local function CreateRow(plate)
    local row = CreateFrame("Frame", nil, plate)
    row.plate = plate
    row.cells = {}
    row.bars = {}
    row:EnableMouse(false)
    row:SetFrameStrata("HIGH")
    row:Hide()

    for index = 1, POINTS do
        local cell = CreateFrame("Frame", nil, row)
        cell:EnableMouse(false)
        local border = cell:CreateTexture(nil, "BACKGROUND")
        border:SetAllPoints()
        cell.border = border

        local empty = cell:CreateTexture(nil, "BORDER")
        cell.empty = empty

        local bar = CreateFrame("StatusBar", nil, cell)
        bar:EnableMouse(false)
        bar:SetMinMaxValues(index - 1, index)
        bar:SetValue(0)
        row.cells[index] = cell
        row.bars[index] = bar
    end

    local e = CreateFrame("Frame", nil, row)
    e:EnableMouse(false)
    e:Hide()
    e.borderLeft = e:CreateTexture(nil, "BACKGROUND")
    e.borderMid = e:CreateTexture(nil, "BACKGROUND")
    e.borderRight = e:CreateTexture(nil, "BACKGROUND")
    e.inner = CreateFrame("Frame", nil, e)
    e.inner:EnableMouse(false)
    e.emptyLeft = e.inner:CreateTexture(nil, "BACKGROUND")
    e.emptyMid = e.inner:CreateTexture(nil, "BACKGROUND")
    e.emptyRight = e.inner:CreateTexture(nil, "BACKGROUND")
    e.bar = CreateFrame("StatusBar", nil, e.inner)
    e.bar:EnableMouse(false)
    e.bar:SetAllPoints(e.inner)
    e.bar:SetStatusBarTexture(textures.square)
    e.bar:SetMinMaxValues(0, 100)
    e.bar:SetValue(0)
    e.clip = CreateFrame("Frame", nil, e.bar)
    e.clip:EnableMouse(false)
    e.clip:SetAllPoints(e.bar:GetStatusBarTexture())
    if type(e.clip.SetClipsChildren) == "function" then e.clip:SetClipsChildren(true) end
    e.fillWrap = CreateFrame("Frame", nil, e.clip)
    e.fillWrap:EnableMouse(false)
    e.fillWrap:SetAllPoints(e.inner)
    e.fillLeft = e.fillWrap:CreateTexture(nil, "ARTWORK")
    e.fillMid = e.fillWrap:CreateTexture(nil, "ARTWORK")
    e.fillRight = e.fillWrap:CreateTexture(nil, "ARTWORK")
    local function NewFillZone(withMask)
        local zone = CreateFrame("Frame", nil, e.fillWrap)
        zone:EnableMouse(false)
        if type(zone.SetClipsChildren) == "function" then zone:SetClipsChildren(true) end
        zone:Hide()
        local tex = zone:CreateTexture(nil, "ARTWORK")
        tex:SetAllPoints(e.inner)
        local bloom = zone:CreateTexture(nil, "OVERLAY", nil, 0)
        if type(bloom.SetBlendMode) == "function" then bloom:SetBlendMode("ADD") end
        local core = zone:CreateTexture(nil, "OVERLAY", nil, 1)
        if type(core.SetBlendMode) == "function" then core:SetBlendMode("ADD") end
        local mask
        if withMask and type(zone.CreateMaskTexture) == "function" and type(tex.AddMaskTexture) == "function" then
            mask = zone:CreateMaskTexture()
            mask:SetTexture(textures.circle, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
            tex:AddMaskTexture(mask)
            bloom:AddMaskTexture(mask)
            core:AddMaskTexture(mask)
        end
        return zone, tex, bloom, core, mask
    end
    e.texLeftClip, e.texLeft, e.bloomLeft, e.coreLeft, e.maskLeft = NewFillZone(true)
    e.texMidClip, e.texMid, e.bloomMid, e.coreMid = NewFillZone(false)
    e.texRightClip, e.texRight, e.bloomRight, e.coreRight, e.maskRight = NewFillZone(true)
    e.squareGlowClip = CreateFrame("Frame", nil, e.bar)
    e.squareGlowClip:EnableMouse(false)
    e.squareGlowClip:SetAllPoints(e.bar:GetStatusBarTexture())
    if type(e.squareGlowClip.SetClipsChildren) == "function" then e.squareGlowClip:SetClipsChildren(true) end
    e.squareGlowClip:Hide()
    e.squareBloom = e.squareGlowClip:CreateTexture(nil, "OVERLAY", nil, 0)
    if type(e.squareBloom.SetBlendMode) == "function" then e.squareBloom:SetBlendMode("ADD") end
    e.squareCore = e.squareGlowClip:CreateTexture(nil, "OVERLAY", nil, 1)
    if type(e.squareCore.SetBlendMode) == "function" then e.squareCore:SetBlendMode("ADD") end
    e.sparkGate = CreateFrame("StatusBar", nil, e.inner)
    e.sparkGate:EnableMouse(false)
    e.sparkGate:SetStatusBarTexture(textures.square)
    e.sparkGate:SetStatusBarColor(1, 1, 1, 0)
    e.sparkGate:SetMinMaxValues(0, 1)
    e.sparkGate:SetValue(0)
    e.sparkClip = CreateFrame("Frame", nil, e.sparkGate)
    e.sparkClip:EnableMouse(false)
    e.sparkClip:SetAllPoints(e.sparkGate:GetStatusBarTexture())
    if type(e.sparkClip.SetClipsChildren) == "function" then e.sparkClip:SetClipsChildren(true) end
    e.sparkClip:Hide()
    e.endSpark = e.sparkClip:CreateTexture(nil, "OVERLAY", nil, 2)
    e.endSpark:SetTexture(BLIZZARD_SPARK_TEX)
    if type(e.endSpark.SetBlendMode) == "function" then e.endSpark:SetBlendMode("ADD") end
    row.energy = e

    rows[plate] = row
    return row
end

-- The client computes the damage rows for the learned rank and current stats.
-- Keep these descriptions outside the health and combo-point update paths.
local finishers = {
    { key = "eviscerate",    class = "ROGUE", name = "Eviscerate",       ranks = { 31016, 11300, 11299, 8624, 8623, 6762, 6761, 6760, 2098 } },
    { key = "rupture",       class = "ROGUE", name = "Rupture",          ranks = { 11275, 11274, 11273, 8640, 8639, 1943 } },
    { key = "betweeneyes",   class = "ROGUE", name = "Between the Eyes", ranks = { 400009, 400033 } },
    { key = "ferociousbite", class = "DRUID", name = "Ferocious Bite",   ranks = { 31018, 22829, 22828, 22827, 22568 } },
    { key = "rip",           class = "DRUID", name = "Rip",              ranks = { 9896, 9894, 9752, 9493, 9492, 1079 } },
}
local function FinisherGroup(key)
    if key == "ferociousbite" or key == "rip" then return "DRUID" end
    return "ROGUE"
end
local function FinisherGroupCount(group)
    local count = 0
    for _, spell in ipairs(finishers) do
        if spell.class == group and db and db[spell.key] then
            count = count + 1
        end
    end
    return count
end
local function FinisherActive(spell)
    if not db or not db[spell.key] then return false end
    return (isRogue and spell.class == "ROGUE") or (isDruid and spell.class == "DRUID")
end
local function SelectionCount()
    local count = 0
    for _, spell in ipairs(finishers) do
        if FinisherActive(spell) then count = count + 1 end
    end
    return count
end
local pendingSpells = {}
local overlay

local function ParseDamage(text)
    if not Public(text) or type(text) ~= "string" then return end
    text = text:lower():gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):gsub(" "," "):gsub("–","-")
    text = text:gsub("combo%s+points?", "points"):gsub("(%d)%s+to%s+(%d)", "%1-%2")
    text = text:gsub("([1-5]%s+points?%s*:)", "\n%1")
    local values = {}
    for point, body in text:gmatch("([1-5])%s+points?%s*:%s*([^:\r\n]+)") do
        local low, high = body:match("^([%d,]+)%s*%-%s*([%d,]+)%s+damage")
        low = low or body:match("^([%d,]+)%s+damage")
        if low then
            low = tonumber((low:gsub(",","")))
            high = high and tonumber((high:gsub(",",""))) or low
            if low and high and high >= low and low > 0 then
                values[tonumber(point)] = {
                    minimum = low, midpoint = math.floor((low + high) / 2 + .5), maximum = high,
                }
            end
        end
    end
    if values[1] and values[2] and values[3] and values[4] and values[5] then return values end
end

local function DamageRowsByID(id)
    local values = ParseDamage(Read(C_Spell and C_Spell.GetSpellDescription, id))
    if values then return values end
    local info = Read(C_TooltipInfo and C_TooltipInfo.GetSpellByID, id)
    if info and Public(info.lines) and type(info.lines) == "table" then
        local lines = {}
        for _, line in ipairs(info.lines) do
            if Public(line) and Public(line.leftText) and type(line.leftText) == "string" then
                lines[#lines+1] = line.leftText
            end
        end
        values = ParseDamage(table.concat(lines, "\n"))
        if values then return values end
    end
    if pendingSpells[id] == nil and C_Spell and C_Spell.RequestLoadSpellData then
        pendingSpells[id] = true
        C_Spell.RequestLoadSpellData(id)
    end
end

local function DamageRows(spell)
    local known = C_SpellBook and C_SpellBook.IsSpellKnown
    local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or 0
    for _, id in ipairs(spell.ranks) do
        if Read(known, id, bank) or Read(IsPlayerSpell, id) or Read(IsSpellKnown, id) then
            return DamageRowsByID(id)
        end
    end
    -- Spellbook name fallback for custom WoW Forever ranks.
    if spell.name then
        local info = Read(C_Spell and C_Spell.GetSpellInfo, spell.name)
        local fallbackID = (type(info) == "table" and Public(info.spellID) and type(info.spellID) == "number") and info.spellID or nil
        if not fallbackID and type(GetSpellInfo) == "function" then
            local ok, _, _, _, _, _, _, sid = pcall(GetSpellInfo, spell.name)
            if ok and Public(sid) and type(sid) == "number" then fallbackID = sid end
        end
        if fallbackID and (Read(known, fallbackID, bank) or Read(IsPlayerSpell, fallbackID) or Read(IsSpellKnown, fallbackID)) then
            return DamageRowsByID(fallbackID)
        end
    end
end

local function InvalidateDamage()
    for _, spell in ipairs(finishers) do spell.checked, spell.values = false, nil end
end

local function RGB(hex)
    return tonumber(hex:sub(1,2),16)/255, tonumber(hex:sub(3,4),16)/255, tonumber(hex:sub(5,6),16)/255, 1
end

local function NativeBar(parent)
    local bar = CreateFrame("StatusBar", nil, parent)
    bar:EnableMouse(false)
    bar:SetStatusBarTexture(textures.square)
    bar:SetStatusBarColor(1, 1, 1, 0)
    return bar
end

local function NewMarker(parent)
    local scale = NativeBar(parent)
    scale:SetAllPoints(parent)
    local stem = CreateFrame("Frame", nil, scale)
    local content = CreateFrame("Frame", nil, stem)
    content:SetAllPoints(stem)
    local edge = content:CreateTexture(nil,"BACKGROUND")
    edge:SetAllPoints()
    edge:SetColorTexture(.02,.02,.025,1)
    local base = content:CreateTexture(nil,"BORDER")
    local cover = NativeBar(content)
    cover:SetAllPoints(base)
    local label = content:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
    label:SetTextColor(1,1,1)
    return {scale=scale, stem=stem, content=content, base=base, cover=cover, label=label}
end

-- A restricted point count goes straight into native status bars. At an
-- integer count N, only the Nth marker lies inside both clipping rectangles.
-- Make the rectangles much wider than the marker and its damage label so
-- a minimum-width status texture at zero cannot reveal either by accident.
local function PointGate(marker, index, points)
    if not marker.atLeast then
        local stem = marker.stem
        local lower = NativeBar(stem)
        lower:SetPoint("TOPLEFT",stem,"TOPLEFT",-80,24)
        lower:SetPoint("BOTTOMRIGHT",stem,"BOTTOMRIGHT",80,-24)
        lower:SetMinMaxValues(index-1,index)
        local clip = CreateFrame("Frame",nil,lower)
        clip:SetAllPoints(lower:GetStatusBarTexture())
        clip:SetClipsChildren(true)
        local upper = NativeBar(clip)
        upper:SetAllPoints(lower)
        upper:SetReverseFill(true)
        upper:SetMinMaxValues(index,index+1)
        local remainder = CreateFrame("Frame",nil,upper)
        remainder:SetPoint("TOPLEFT",upper,"TOPLEFT")
        remainder:SetPoint("BOTTOMRIGHT",upper:GetStatusBarTexture(),"BOTTOMLEFT")
        remainder:SetClipsChildren(true)
        marker.content:SetParent(remainder)
        marker.atLeast, marker.above = lower, upper
    end
    marker.atLeast:SetValue(points)
    marker.above:SetValue(points)
end

local function StyleMarker(marker, amount, lane)
    local vertical, reverse = activeRow.vertical, activeRow.reverse
    local breadth
    if vertical then breadth = overlay:GetWidth() else breadth = overlay:GetHeight() end
    if not Public(breadth) or type(breadth) ~= "number" then breadth = 0 end
    if marker.lane == lane and marker.border == db.lineborder and marker.breadth == breadth
        and marker.vertical == vertical and marker.reverse == reverse
        and marker.waiting == db.waitingcolor and marker.ready == db.readycolor
        and marker.amount == amount and marker.numbers == db.amounts then return end
    local stem, endOfFill = marker.stem, marker.scale:GetStatusBarTexture()
    marker.scale:SetOrientation(vertical and "VERTICAL" or "HORIZONTAL")
    marker.scale:SetReverseFill(reverse == true)
    stem:ClearAllPoints()
    local second, first = lane == "second", lane == "first"
    local inset = math.min(db.lineborder, math.max(0,(breadth * (lane == "full" and 1 or .5))/2 - 1))
    if vertical then
        local edge = reverse and "BOTTOM" or "TOP"
        stem:SetPoint("LEFT",endOfFill,second and edge or edge.."LEFT",second and 1 or -3,0)
        stem:SetPoint("RIGHT",endOfFill,first and edge or edge.."RIGHT",first and -1 or 3,0)
        stem:SetHeight(3 + 2*inset)
    else
        local edge = reverse and "LEFT" or "RIGHT"
        stem:SetPoint("TOP",endOfFill,second and edge or "TOP"..edge,0,second and -1 or 3)
        stem:SetPoint("BOTTOM",endOfFill,first and edge or "BOTTOM"..edge,0,first and 1 or -3)
        stem:SetWidth(3 + 2*inset)
    end
    marker.base:ClearAllPoints()
    marker.base:SetPoint("TOPLEFT",stem,"TOPLEFT",inset,-inset)
    marker.base:SetPoint("BOTTOMRIGHT",stem,"BOTTOMRIGHT",-inset,inset)
    marker.base:SetColorTexture(RGB(db.readycolor))
    marker.cover:SetStatusBarColor(RGB(db.waitingcolor))
    marker.label:ClearAllPoints()
    if vertical then
        marker.label:SetPoint(second and "LEFT" or "RIGHT",stem,second and "RIGHT" or "LEFT",second and 1 or -1,0)
    elseif second then marker.label:SetPoint("TOP",stem,"BOTTOM",0,-1)
    else marker.label:SetPoint("BOTTOM",stem,"TOP",0,1) end
    marker.label:SetText(db.amounts and tostring(amount) or "")
    marker.lane, marker.border, marker.breadth = lane, db.lineborder, breadth
    marker.vertical, marker.reverse = vertical, reverse
    marker.waiting, marker.ready = db.waitingcolor, db.readycolor
    marker.amount, marker.numbers = amount, db.amounts
    marker.cover:SetMinMaxValues(amount,amount+1)
end

local function PaintMarker(marker, index, amount, lane, hp, cap, points)
    local scale = marker.scale
    scale:SetMinMaxValues(0,cap)
    scale:SetValue(amount)
    StyleMarker(marker,amount,lane)
    -- At or below the threshold, the cover is empty and gold shows through.
    -- Above it the white cover is full. HP stays inside the native widget.
    marker.cover:SetValue(hp)
    if not Public(points) or marker.atLeast then PointGate(marker,index,points) end
    scale:Show()
end

local function OnOverlayResized(self)
    if not activeRow or self:GetParent() ~= activeRow then return end
    for _, spell in ipairs(finishers) do
        if FinisherActive(spell) and spell.markers then
            for _, marker in pairs(spell.markers) do
                if marker.amount and marker.scale:IsShown() then
                    StyleMarker(marker, marker.amount, marker.lane)
                end
            end
        end
    end
end

local function UpdateFinishers(points)
    local selected = SelectionCount()
    if selected == 0 then
        if overlay then overlay:Hide() end
        return
    end
    local health = activeRow.health
    local hp, cap = UnitHealth("target"), UnitHealthMax("target")
    if not health or (Public(cap) and (type(cap) ~= "number" or cap <= 0))
        or (Public(hp) and (type(hp) ~= "number" or hp <= 0))
        or (Public(points) and (type(points) ~= "number" or points < 1 or points > POINTS)) then
        if overlay then overlay:Hide() end
        return
    end
    if not overlay then
        overlay = CreateFrame("Frame",nil,activeRow)
        overlay:EnableMouse(false)
        overlay:SetScript("OnSizeChanged", OnOverlayResized)
    end
    if overlay:GetParent() ~= activeRow or overlay.anchor ~= health then
        overlay:SetParent(activeRow)
        overlay:ClearAllPoints()
        overlay:SetAllPoints(health)
        overlay.anchor = health
    end
    local laneIndex = 0
    for _, spell in ipairs(finishers) do
        local active = FinisherActive(spell)
        if active then laneIndex = laneIndex + 1 end
        if active and not spell.checked then
            spell.values, spell.checked = DamageRows(spell), true
        end
        local lane = selected == 2 and (laneIndex == 1 and "first" or "second") or "full"
        spell.markers = spell.markers or {}
        for index = 1, POINTS do
            local marker = spell.markers[index]
            if active and spell.values and (not Public(points) or points == index) then
                if not marker then marker = NewMarker(overlay); spell.markers[index] = marker end
                PaintMarker(marker,index,spell.values[index][db.estimate],lane,hp,cap,points)
            elseif marker then marker.scale:Hide() end
        end
    end
    overlay:Show()
end

local function UpdatePoints(skipFinishers)
    if not activeRow then
        return
    end
    local points
    if preview then
        points = POINTS
    else
        -- Forever combo points belong to the selected target.
        points = GetComboPoints("player", "target")
    end
    -- IMPORTANT: points may be a secret value in instances/combat.
    -- Do not compare, format, do arithmetic on, or use it as an index.
    -- Each native StatusBar clamps the unchanged value to its own range.
    -- For an integer count of 3, bars 1-3 fill and bars 4-5 stay empty.
    for index = 1, POINTS do
        activeRow.bars[index]:SetValue(points)
    end
    if not skipFinishers then UpdateFinishers(points) end
end

local function UpdateEnergy()
    if not activeRow or not db.energy then
        return
    end
    local e = activeRow.energy
    local energy, maxEnergy
    if preview then
        energy, maxEnergy = 75, 100
    elseif type(UnitPower) == "function" and type(UnitPowerMax) == "function" then
        energy = UnitPower("player", ENERGY)
        maxEnergy = UnitPowerMax("player", ENERGY)
    end
    if (Public(maxEnergy) and (type(maxEnergy) ~= "number" or maxEnergy <= 0))
        or (Public(energy) and type(energy) ~= "number") then
        e.bar:SetMinMaxValues(0, 100)
        e.bar:SetValue(0)
        e.sparkGate:SetValue(0)
        if db.energyshape == "rounded" then e.clip:Hide() end
        e.sparkClip:Hide()
        e.squareGlowClip:Hide()
        return
    end
    -- IMPORTANT: energy and maxEnergy may be secret values in instances/combat.
    -- Pass them directly to the native StatusBar without comparisons or arithmetic.
    e.bar:SetMinMaxValues(0, maxEnergy)
    e.bar:SetValue(energy)
    e.sparkGate:SetValue(energy)
    local isZero = Public(energy) and energy <= 0
    if db.energyshape == "rounded" then
        if isZero then e.clip:Hide() else e.clip:Show() end
    else
        if db.energyglow and not isZero then e.squareGlowClip:Show() else e.squareGlowClip:Hide() end
    end
    if db.energyglow and not isZero then e.sparkClip:Show() else e.sparkClip:Hide() end
end

-- Most profile edits propagate through the anchors themselves. Plater can also
-- replace a bar, change its fill direction, elevate its strata/level, or finish
-- attaching after our event. Check only the selected plate while Plater is active.
local platerWatch, Refresh
local function UpdateBinding()
    if not activeRow then return end
    local current = Read(C_NamePlate.GetNamePlateForUnit, "target")
    if current ~= activeRow.plate then
        Refresh()
        return
    end
    if BindHealthBar(activeRow) then
        Layout(activeRow)
        UpdatePoints()
        UpdateEnergy()
    end
    if not Read(activeRow.IsShown, activeRow) then activeRow:Show() end
end

local function StopWatching()
    if platerWatch then platerWatch:Cancel(); platerWatch = nil end
end

local function HideActive()
    StopWatching()
    if activeRow then
        activeRow:Hide()
        activeRow = nil
    end
end

local function IsCatForm()
    if not isDruid then return false end
    if type(UnitPowerType) == "function" then
        local powerType = Read(UnitPowerType, "player")
        if powerType ~= nil then return powerType == ENERGY end
    end
    return false
end

Refresh = function()
    if not ready then
        return
    end
    if not isEligible or not db.enabled or (isDruid and not preview and not IsCatForm()) or not Read(UnitCanAttack, "player", "target") then
        HideActive()
        return
    end
    local plate = Read(C_NamePlate.GetNamePlateForUnit, "target")
    if not Accessible(plate) then
        HideActive()
        return
    end
    local row = rows[plate] or CreateRow(plate)
    if activeRow ~= row then
        HideActive()
        activeRow = row
    end
    -- The native unit-frame object can change when a nameplate is recycled.
    BindHealthBar(row)
    Layout(row)
    UpdatePoints()
    UpdateEnergy()
    row:Show()
    if row.customPlate or Plater then
        if not platerWatch and C_Timer and C_Timer.NewTicker then
            platerWatch = C_Timer.NewTicker(.25, UpdateBinding)
        end
    else
        StopWatching()
    end
end

local function Debug()
    local version, build, _, interface = GetBuildInfo()
    local plate = Read(C_NamePlate.GetNamePlateForUnit, "target")
    local plater = Accessible(plate) and plate.unitFrame or nil
    local onScreen = Accessible(plater) and Public(plater.PlaterOnScreen) and plater.PlaterOnScreen or nil
    local hbShown = Accessible(plater) and Accessible(plater.healthBar) and Read(plater.healthBar.IsShown, plater.healthBar) or nil
    Say("v0.2.0; client " .. version .. "; build " .. build .. "; interface " .. interface .. ".")
    Say("Rogue=" .. tostring(isRogue) .. "; Druid=" .. tostring(isDruid) .. "; catForm=" .. tostring(IsCatForm()) ..
        "; enabled=" .. tostring(db.enabled) ..
        "; enemy nameplates=" .. tostring(Read(C_CVar and C_CVar.GetCVar, "nameplateShowEnemies")) ..
        "; target plate=" .. tostring(plate ~= nil) .. "; Plater=" .. tostring(Plater ~= nil) .. ".")
    Say("activeRow=" .. tostring(activeRow ~= nil) ..
        "; shown=" .. tostring(activeRow and Read(activeRow.IsShown, activeRow) or false) ..
        "; visible=" .. tostring(activeRow and Read(activeRow.IsVisible, activeRow) or false) ..
        "; strata=" .. tostring(activeRow and Read(activeRow.GetFrameStrata, activeRow) or "none") ..
        "; level=" .. tostring(activeRow and Read(activeRow.GetFrameLevel, activeRow) or "none") ..
        "; customPlate=" .. tostring(activeRow and activeRow.customPlate or false) ..
        "; platerOnScreen=" .. tostring(onScreen) ..
        "; healthBarShown=" .. tostring(hbShown) ..
        "; watching=" .. tostring(platerWatch ~= nil) .. ".")
    Say("size=" .. db.size .. "; gap=" .. db.gap .. "; x=" .. db.x .. "; y=" .. db.y ..
        "; shape=" .. db.shape .. "; color=" .. db.color .. "; border=" .. db.border ..
        "; background=" .. db.background .. "; preview=" .. tostring(preview) .. ".")
    Say("energy=" .. tostring(db.energy) .. "; energyshape=" .. db.energyshape ..
        "; energycolor=" .. db.energycolor .. "; energymatchwidth=" .. tostring(db.energymatchwidth) ..
        "; energywidth=" .. db.energywidth .. "; energyheight=" .. db.energyheight ..
        "; energygap=" .. db.energygap .. "; energyy=" .. db.energyy ..
        "; energytexture=" .. tostring(db.energytexture) .. "; energyglow=" .. tostring(db.energyglow) .. ".")
    -- Deliberately do not print combo-point or energy values: they may be secret.
end

local function Help()
    Say("/cpp (or /rpp) estimate [midpoint|maximum|minimum] (currently " .. db.estimate .. ")")
    Say("/cpp finishers | eviscerate, rupture, betweeneyes, ferociousbite, rip or amounts on/off | lineborder 0-8 | waitingcolor RRGGBB | readycolor RRGGBB")
    Say("/cpp energybar | energy [on|off] | energyshape [rounded|square] | energycolor [yellow|red|gunmetal]")
    Say("/cpp energytexture [on|off] | energyglow [on|off]")
    Say("/cpp energymatchwidth [on|off] | energywidth 20-400 | energyheight 2-30 | energygap 0-60 | energyy -150..300")
    Say("/cpp shape [circle|square] | /cpp color [red|gold]")
    Say("/cpp border 2 (0-8 UI units) | /cpp background [gray|tinted]")
    Say("/cpp size 20 | /cpp gap 4 | /cpp x 0 | /cpp y 24")
    Say("/cpp on | off | test | reset | debug")
    Say("Shape = " .. db.shape .. "; color = " .. db.color .. "; border = " .. db.border ..
        "; background = " .. db.background .. ". shape, color, background, energyshape and energycolor toggle when used alone.")
    Say("Higher y moves the pips up. test toggles five fake points (and 75% energy when enabled) on an enemy nameplate.")
end

SLASH_ROGUEPLATEPOINTS1 = "/cpp"
SLASH_ROGUEPLATEPOINTS2 = "/rpp"
SlashCmdList.ROGUEPLATEPOINTS = function(message)
    if not ready then
        Say("Required APIs are unavailable on this client. This version targets Forever beta 1.60.1.")
        return
    end
    local command, argument = (message or ""):match("^%s*(%S*)%s*(.-)%s*$")
    command = command:lower()
    if command == "energyoffset" then command = "energyy" end
    if command == "finishers" then
        if M.OpenFinishers and ArchmageX then M.OpenFinishers() else Help() end
    elseif command == "energybar" then
        if M.OpenEnergyBar and ArchmageX then M.OpenEnergyBar() else Help() end
    elseif command == "energy" or command == "energymatchwidth" or command == "energytexture" or command == "energyglow" then
        local mode = argument:lower()
        if mode == "" or mode == "toggle" then
            db[command] = not db[command]
        elseif mode == "on" or mode == "off" then
            db[command] = mode == "on"
        else
            Help()
            return
        end
        for _, row in pairs(rows) do
            Layout(row)
        end
        Refresh()
        Say(command .. " = " .. (db[command] and "on" or "off") .. ".")
    elseif command == "eviscerate" or command == "rupture" or command == "betweeneyes" or command == "ferociousbite" or command == "rip" or command == "amounts" then
        if argument ~= "on" and argument ~= "off" then Help(); return end
        if command ~= "amounts" and argument == "on" and not db[command] and FinisherGroupCount(FinisherGroup(command)) >= 2 then
            Say("Two finishers are selected. Clear one before adding another.")
            return
        end
        db[command] = argument == "on"
        Refresh()
    elseif command == "waitingcolor" or command == "readycolor" then
        if not argument:match("^%x%x%x%x%x%x$") then Say("Enter a six-digit RGB color."); return end
        db[command] = argument:upper()
        Refresh()
    elseif limits[command] then
        local value = tonumber(argument)
        local range = limits[command]
        if not value or value ~= value or value < range[1] or value > range[2] then
            Say(command .. " must be a number from " .. range[1] .. " to " .. range[2] .. ".")
            return
        end
        db[command] = value
        for _, row in pairs(rows) do
            Layout(row)
        end
        Refresh()
        Say(command .. " = " .. value)
    elseif choices[command] then
        local choice = argument:lower()
        local options = choices[command]
        if choice == "" or choice == "toggle" then
            local index = ChoiceIndex(options, db[command]) or 0
            choice = options[index % #options + 1]
        end
        if not ChoiceIndex(options, choice) then
            Say("Use /cpp " .. command .. " [" .. table.concat(options, "|") .. "].")
            return
        end
        db[command] = choice
        for _, row in pairs(rows) do
            Layout(row)
        end
        Refresh()
        Say(command .. " = " .. choice .. ".")
    elseif command == "on" or command == "off" then
        db.enabled = command == "on"
        preview = false
        Refresh()
        Say(command == "on" and "Enabled." or "Disabled.")
    elseif command == "test" then
        preview = not preview
        Refresh()
        Say(preview and "Preview ON: five fake points (and 75% energy when enabled). Target an enemy with a visible nameplate. Use /cpp test again to return to live values." or "Preview OFF: live values.")
    elseif command == "reset" then
        for key, value in pairs(defaults) do
            db[key] = value
        end
        preview = false
        for _, row in pairs(rows) do
            Layout(row)
        end
        Refresh()
        Say("Defaults restored.")
    elseif command == "debug" then
        Debug()
    else
        Help()
    end
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(self, event, unit, detail)
    if event == "ADDON_LOADED" then
        if unit ~= ADDON_NAME then
            return
        end
        self:UnregisterEvent("ADDON_LOADED")
        LoadSettings()
        local _, class = UnitClass("player")
        isRogue = class == "ROGUE"
        isDruid = class == "DRUID"
        isEligible = isRogue or isDruid
        ready = type(GetComboPoints) == "function" and C_NamePlate ~= nil and
            type(C_NamePlate.GetNamePlateForUnit) == "function"
        if not ready then
            Say("Required APIs are unavailable. This version targets Forever beta 1.60.1.")
            return
        end
        if isEligible then
            self:RegisterEvent("PLAYER_ENTERING_WORLD")
            self:RegisterEvent("PLAYER_TARGET_CHANGED")
            self:RegisterEvent("NAME_PLATE_UNIT_ADDED")
            self:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
            self:RegisterEvent("PLAYER_REGEN_ENABLED")
            pcall(self.RegisterEvent, self, "UPDATE_SHAPESHIFT_FORM")
            self:RegisterUnitEvent("UNIT_POWER_UPDATE", "player")
            self:RegisterUnitEvent("UNIT_POWER_FREQUENT", "player")
            self:RegisterUnitEvent("UNIT_MAXPOWER", "player")
            self:RegisterUnitEvent("UNIT_DISPLAYPOWER", "player")
            self:RegisterUnitEvent("UNIT_FACTION", "target")
            self:RegisterUnitEvent("UNIT_HEALTH","target")
            self:RegisterUnitEvent("UNIT_MAXHEALTH","target")
            self:RegisterUnitEvent("UNIT_ATTACK_POWER","player")
            self:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
            self:RegisterEvent("SPELLS_CHANGED")
            self:RegisterEvent("SPELL_DATA_LOAD_RESULT")
            Refresh()
        end
    elseif event == "UNIT_POWER_UPDATE" or event == "UNIT_POWER_FREQUENT" then
        UpdatePoints(Public(detail) and detail ~= nil and detail ~= "COMBO_POINTS")
        if not Public(detail) or detail == nil or detail == "ENERGY" then
            UpdateEnergy()
        end
    elseif event == "UNIT_MAXPOWER" then
        UpdateEnergy()
    elseif event == "UNIT_DISPLAYPOWER" then
        if isDruid then
            Refresh()
        else
            UpdateEnergy()
        end
    elseif event == "UNIT_HEALTH" or event == "UNIT_MAXHEALTH" then
        if activeRow and SelectionCount() > 0 then
            UpdateFinishers(preview and POINTS or GetComboPoints("player","target"))
        end
    elseif event == "SPELL_DATA_LOAD_RESULT" then
        if Public(unit) and pendingSpells[unit] then
            pendingSpells[unit] = false
            InvalidateDamage()
            UpdatePoints()
        end
    elseif event == "SPELLS_CHANGED" or event == "PLAYER_EQUIPMENT_CHANGED" or event == "UNIT_ATTACK_POWER" then
        InvalidateDamage()
        if event == "SPELLS_CHANGED" then pendingSpells = {} end
        if activeRow and SelectionCount() > 0 then UpdatePoints() end
    elseif event == "NAME_PLATE_UNIT_ADDED" then
        local plate = Public(unit) and Read(C_NamePlate.GetNamePlateForUnit, unit) or nil
        if plate then
            for existingUnit, existingPlate in pairs(platesByUnit) do
                if existingUnit ~= unit and existingPlate == plate then
                    platesByUnit[existingUnit] = nil
                end
            end
            platesByUnit[unit] = plate
        end
        Refresh()
    elseif event == "NAME_PLATE_UNIT_REMOVED" then
        local plate = Public(unit) and platesByUnit[unit] or nil
        if Public(unit) then platesByUnit[unit] = nil end
        if plate then
            local targetPlate = Read(C_NamePlate.GetNamePlateForUnit, "target")
            if targetPlate == plate then
                Refresh()
            else
                local row = rows[plate]
                if row then
                    if activeRow == row then
                        if Accessible(targetPlate) then
                            Refresh()
                        else
                            HideActive()
                        end
                    else
                        row:Hide()
                    end
                end
            end
        end
    else
        Refresh()
    end
end)
