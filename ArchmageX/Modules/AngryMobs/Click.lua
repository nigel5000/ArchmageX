local _, _AMX = ...; local A = _AMX and _AMX.Module and _AMX.Module("AngryMobs") or _AMX
local Read, Raw, Number = A.Read, A.Raw, A.Number
local WHITE = "Interface\\Buttons\\WHITE8X8"

local function Notice(message)
    if UIErrorsFrame then
        pcall(UIErrorsFrame.AddMessage, UIErrorsFrame, message, 1, 0.75, 0.43)
    end
end

local function CanTarget(unit)
    return unit == "focus" or unit == "target" or unit == "pettarget" or unit == "targettarget"
        or unit == "focustarget" or unit == "mouseover"
        or unit:match("^party%d+target$") or unit:match("^raid%d+target$")
        or unit:match("^boss%d+$") or unit:match("^arena%d+$")
end

local function PlateGeometry(plate)
    if plate:IsForbidden() or not plate:IsVisible() then return end
    local x, y = plate:GetCenter()
    return x, y, plate:GetWidth(), plate:GetHeight(), plate:GetEffectiveScale()
end

function A:ClearLocator()
    if self.locator then self.locator:Hide(); self.locator.item = nil end
end

function A:UpdateLocator()
    local f = self.locator
    local now = GetTime()
    if not f.item or now >= f.expires or self:MatchesLiveUnit(f.item, "target")
        or not self:MatchesLiveUnit(f.item, f.unit) then
        self:ClearLocator()
        return false
    end
    local plate = Read(C_NamePlate and C_NamePlate.GetNamePlateForUnit, f.unit)
    local x, y, w, h, plateScale = Raw(PlateGeometry, plate)
    local rootScale = UIParent:GetEffectiveScale()
    if not (Number(x) and Number(y) and Number(w) and Number(h) and w > 0 and h > 0
        and Number(plateScale) and plateScale > 0 and Number(rootScale) and rootScale > 0) then
        self:ClearLocator()
        return false
    end
    -- Copy the plate's screen geometry. Never parent or anchor to the
    -- nameplate itself; the locator must not alter Blizzard's click surface.
    local scale = plateScale / rootScale
    f:ClearAllPoints()
    f:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x * scale, y * scale)
    f:SetSize(w * scale + 8, h * scale + 8)
    f:SetAlpha(0.72 + 0.27 * math.cos((f.expires - now) * 13))
    return true
end

function A:FlashPlate(item)
    if not C_NamePlate or not C_NamePlate.GetNamePlateForUnit then return false end
    for _, unit in ipairs(item.aliases) do
        if self:MatchesLiveUnit(item, unit) then
            if not self.locator then
                local f = CreateFrame("Frame", nil, UIParent)
                f:Hide()
                f:SetFrameStrata("HIGH")
                f:EnableMouse(false)
                for _, edge in ipairs({"TOP", "BOTTOM", "LEFT", "RIGHT"}) do
                    local line = f:CreateTexture(nil, "OVERLAY")
                    line:SetTexture(WHITE)
                    line:SetVertexColor(1, 0.69, 0.25)
                    if edge == "TOP" or edge == "BOTTOM" then
                        line:SetHeight(2)
                        line:SetPoint(edge .. "LEFT")
                        line:SetPoint(edge .. "RIGHT")
                    else
                        line:SetWidth(2)
                        line:SetPoint("TOP" .. edge)
                        line:SetPoint("BOTTOM" .. edge)
                    end
                end
                f:SetScript("OnUpdate", function() self:UpdateLocator() end)
                self.locator = f
            end
            local f = self.locator
            f.item, f.unit, f.expires = item, unit, GetTime() + 2.4
            if self:UpdateLocator() then f:Show(); return true end
        end
    end
    return false
end

function A:CreateClickableRow(parent)
    -- This template is intentionally unprotected: the row can move, scroll
    -- or resize during combat. Blizzard only dispatches its action out of combat.
    local ok, button = pcall(CreateFrame, "Button", nil, parent, "InsecureActionButtonTemplate")
    local hasAction = ok and button ~= nil
    if not hasAction then button = CreateFrame("Button", nil, parent) end
    button:RegisterForClicks("LeftButtonUp")
    if hasAction then button:SetAttribute("useOnKeyDown", false) end
    button:SetHighlightTexture(WHITE)
    button:GetHighlightTexture():SetVertexColor(1, 1, 1, 0.08)
    button:EnableMouseWheel(true)
    button:SetScript("OnMouseWheel", function(_, delta) self:ScrollRows(delta) end)
    button:SetScript("PreClick", function(b)
        if not hasAction or Read(InCombatLockdown) == true then return end
        b:SetAttribute("*type1", nil)
        b:SetAttribute("unit", nil)
        -- A target action could otherwise deliver a held spell or item.
        if Read(SpellIsTargeting) == true or Read(CursorHasItem) == true then return end
        local item = b.angryItem
        if not item or item.stale then return end
        for _, unit in ipairs(item.aliases) do
            if CanTarget(unit) and self:MatchesLiveUnit(item, unit) then
                b:SetAttribute("unit", unit)
                b:SetAttribute("*type1", "target")
                return
            end
        end
    end)
    button:SetScript("PostClick", function(b)
        local item = b.angryItem
        if not item then return end
        self:ClearLocator()
        if item.stale then Notice("AngryMobs: No live target for this row."); return end
        if not self:MatchesLiveUnit(item, "target") and not self:FlashPlate(item) then
            Notice("AngryMobs: Select this enemy in the world.")
        end
    end)
    return button
end
