local addon, _AMX = ...; local M = _AMX and _AMX.Module and _AMX.Module("PowerCastBar") or _AMX
local panel, inputs, checks, previewButton, status, swatch = nil, {}, {}

local function Label(parent, text, x, y, size, color)
    local UI = M.UI
    local font = UI.Font(parent, size or 11, color or UI.C.text, "LEFT")
    font:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    font:SetText(text)
    return font
end

local function Tooltip(frame, title, description)
    local function Enter(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(title)
        GameTooltip:AddLine(description, .85, .88, .93, true)
        GameTooltip:Show()
    end
    local function Leave(self)
        if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end
    if frame._supportsTip then
        frame._enterTip, frame._leaveTip = Enter, Leave
    else
        frame:SetScript("OnEnter", Enter)
        frame:SetScript("OnLeave", Leave)
    end
end

local function Check(key, title, description, x, y, width)
    local check = M.UI.Toggle(panel, title, x, y, function(self)
        M.db[key] = not not self:GetChecked()
        if M.db[key] then
            if key == "spellColor" then M.db.specColor = false
            elseif key == "specColor" then M.db.spellColor = false end
        end
        M.ApplyOptions()
    end)
    if width then check:SetSize(width, 22) end
    Tooltip(check, title, description)
    checks[key] = check
    return check
end

local function Button(title, x, y, width, click, style)
    return M.UI.Button(panel, title, x, y, width, 24, click, style)
end

local function Feedback(message, failed)
    status:SetText(message or "")
    if failed then status:SetTextColor(1, .42, .42) else status:SetTextColor(.74, .84, .92) end
end

local function DisplayValue(key)
    if key == "color" then return "#" .. M.db.color end
    return tostring(M.db[key])
end

local function Input(key, label, x, y, width, description)
    local range = M.dimensions[key] or M.decimals[key]
    Label(panel, label, x, y, 10, M.UI.C.muted)
    local edit = M.UI.EditBox(panel, x, y - 16, width, 24, M.dimensions[key] and 4 or 12, M.dimensions[key] ~= nil)
    if description then
        Tooltip(edit, label, description)
    elseif key == "budgetWidth" then
        Tooltip(edit, label, "Manual lower track width in pixels. Turn off Match Main Width to use it.")
    elseif range then Tooltip(edit, label, ("Enter a size from %d to %d."):format(range[1], range[2]))
    else Tooltip(edit, label, "Enter six hexadecimal digits, for example #438ACA.") end
    local function Apply(self)
        if self._setFocusVisual then self._setFocusVisual(false) end
        local typed = self:GetText()
        local value
        if range then value = M.NormalizeNumber(key, tonumber(typed))
        else value = M.NormalizeHex(typed) end
        if value then
            Feedback()
            if key == "x" then M.SetPosition(value, M.db.y)
            elseif key == "y" then M.SetPosition(M.db.x, value)
            else
                M.db[key] = value
                M.ApplyOptions()
            end
        else
            Feedback(range and "Enter a number." or "Use a six digit hex color, such as #438ACA.", true)
        end
        self:SetText(DisplayValue(key))
    end
    edit:SetScript("OnEditFocusLost", Apply)
    edit:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    edit:SetScript("OnEscapePressed", function(self)
        self:SetText(DisplayValue(key))
        self:ClearFocus()
    end)
    inputs[key] = edit
end

local function NewPanel()
    local UI = M.UI
    panel = CreateFrame("Frame", "PowerCastBarOptions", UIParent)
    M.optionsPanel = panel
    panel:Hide()
    panel:SetPoint("CENTER", UIParent, "CENTER", 0, 80)
    UI.StyleWindow(panel, "POWER CAST BAR", "v" .. M.version, 556, 758, function() panel:Hide() end)
    if UISpecialFrames then UISpecialFrames[#UISpecialFrames + 1] = panel:GetName() end

    UI.Section(panel, "CAST BAR", 18, -50, 520)
    Check("enabled", "Replace Blizzard's player cast bar", "Disable to restore the stock bar.", 18, -74, 250)
    Check("specColor", "Match specialization color", "Use the color of your active specialization or main talent tree. Falls back to class color.", 18, -104, 250)
    Check("spellColor", "Match spell color", "Use your configured spell school colors. Uses Custom Color when the school is unknown. Turns off full specialization coloring; Match global color on centered spells can still be enabled.", 288, -104, 250)
    Check("globalColorCentered", "Match global color on centered spells", "Use the ArchmageX global theme color (your active Spec Theme color when enabled, or default Roadster Red when Spec Theme is off) on centered utility casts such as Hearthstone, mounting, gathering, and crafting. Can be enabled alongside Match spell color.", 18, -134, 280)
    Check("latency", "Show cast latency marker", "Show world latency sampled at cast start on both regular and centered casts. The marker estimates the end-of-cast window.", 18, -164, 250)
    Check("blizzardBorder", "Blizzard border", "Add Blizzard's standard tooltip border around the cast bar.", 288, -164, 146)
    Check("silverBorder", "Silver", "Use a silver version of the Blizzard border instead of its bronze/gold colors.", 444, -164, 96)
    Check("blizzardTexture", "Blizzard bar texture", "Use Blizzard's default cast bar fill texture, tinted by your active Power Cast Bar color rules.", 18, -194, 250)
    Check("blizzardGlow", "Blizzard end glow", "Show Blizzard's glowing leading-edge bloom and spark flare on the cast bar.", 288, -194, 250)
    Check("showProcIcons", "Show proc icons", "Master toggle for the centered spec proc icons above the cast bar. Turn off to hide proc icons on all casts and preview.", 18, -224, 250)
    Check("hideProcsOnCentered", "Hide procs on centered & crafting", "Hide the upper proc icons during centered utility and crafting casts. Overridden when Show proc icons is off.", 288, -224, 250)
    Input("color", "Custom Color", 18, -262, 80)
    local swatchFrame = CreateFrame("Frame", nil, panel)
    swatchFrame:SetPoint("LEFT", inputs.color, "RIGHT", 6, 0)
    swatchFrame:SetSize(24, 24)
    UI.Border(swatchFrame, UI.C.border, 1, "BORDER", 0)
    swatch = swatchFrame:CreateTexture(nil, "ARTWORK")
    swatch:SetPoint("TOPLEFT", 2, -2)
    swatch:SetPoint("BOTTOMRIGHT", -2, 2)
    Input("width", "Width", 146, -262, 76)
    Input("height", "Height", 238, -262, 76)
    Input("edgePadding", "Edge Padding", 330, -262, 96, "Space inside each edge of the frame, from 0 to 32 pixels. Default: 4. Applies with or without the Blizzard border.")
    Input("buffSize", "Proc Icon Size", 442, -262, 96, "Size of the centered proc buff icons above the cast bar, from 16 to 64 pixels. Default: 28.")
    Button("Customize Colors...", 18, -316, 184, function() M.OpenSchoolColors() end)
    Check("showCastTotal", "Show total cast time", "Add / total beside the countdown. Total includes cast pushback and turns red when delayed. Defaults off.", 288, -317, 250)

    UI.Section(panel, "CAST BUDGET", 18, -358, 520)
    Check("capReagents", "Cap by available reagents", "Limit the cast count to the number of reagents you have when the spell consumes them.", 18, -382, 250)
    Check("powerColor", "Match resource color", "Tint the lower bar to match the resource the spell spends, such as blue for mana and yellow for energy.", 288, -382, 250)
    Check("fractional", "Show progress to one cast", "Show a fraction when you have less than enough power for one cast.", 18, -412, 250)
    Check("percent", "Use percent below one", "Show the fraction as a percentage instead of a decimal.", 288, -412, 250)
    Check("hideFree", "Hide free-cast F", "Hide the free-cast label. Clearcasting still shows its scanner.", 18, -442, 250)
    Check("budgetBlocks", "Show Cast Blocks", "Divide the lower track into one block per cast affordable at full resources. Spent blocks use the same grey as the top track.", 288, -442, 250)
    Check("budgetMatchWidth", "Match Main Width", "Keep the lower track aligned to both ends of the main track as the window grows. Turn this off to set Budget Width manually.", 18, -472, 250)
    Check("budgetProgress", "Fill progress to next cast", "Show proportional resource progress toward the next full cast in continuous and block modes. For example, 6.5 casts fills six blocks and half the seventh while the count stays 6. Reagent caps still apply. Defaults off.", 288, -472, 250)
    Check("budgetSeparateProgress", "Separate progress strip", "In block mode, move progress to a full-width strip below the blocks. One full strip earns one block. Its height is one quarter of Bottom Height.", 288, -502, 250)
    Input("budgetWidth", "Budget Width", 18, -540, 124)
    Input("budgetHeight", "Bottom Height", 204, -540, 124, "Height of the lower track, from 2 to 96 pixels. Applies to both continuous and block modes.")
    Input("dividerWidth", "Divider Width", 390, -540, 124, "Block separator width and the gap above the separate progress strip, from 1 to 12 pixels. Continuous mode does not use dividers. Crowded cells fall back to a continuous track.")

    UI.Section(panel, "FINISH & POSITION", 18, -598, 520)
    Input("linger", "Linger (sec)", 18, -622, 102, "Seconds to hold a finished or failed cast before fading. Set to 0 to start fading immediately.")
    Input("fade", "Fade (sec)", 150, -622, 102, "Seconds to fade after lingering. Set to 0 to skip the fade.")
    Input("x", "Position X", 282, -622, 102, "Horizontal offset from the center of the screen, in UI units. Positive moves right.")
    Input("y", "Position Y", 412, -622, 102, "Vertical offset from the center of the screen, in UI units. Positive moves up.")
    previewButton = Button("Preview / Move", 18, -680, 130, M.TogglePreview, "accent")
    Button("Reset Position", 158, -680, 124, M.ResetPosition)
    Check("locked", "Lock Position", "Prevent mouse dragging, including in preview mode. The Position X/Y fields still allow deliberate placement changes.", 302, -681, 220)
    Button("Cast Layout History...", 18, -714, 190, function() M.OpenCastHistory() end)
    status = Label(panel, "", 222, -720, 10, UI.C.muted)
end

function M.RefreshOptions()
    if not panel then return end
    for key, box in pairs(checks) do box:SetChecked(M.db[key]) end
    checks.percent:SetEnabled(M.db.fractional)
    local canSeparate = M.db.budgetBlocks and M.db.budgetProgress
    checks.budgetSeparateProgress:SetEnabled(canSeparate)
    checks.budgetSeparateProgress:SetAlpha(canSeparate and 1 or .45)
    checks.silverBorder:SetEnabled(M.db.blizzardBorder)
    checks.silverBorder:SetAlpha(M.db.blizzardBorder and 1 or .45)
    checks.hideProcsOnCentered:SetEnabled(M.db.showProcIcons)
    checks.hideProcsOnCentered:SetAlpha(M.db.showProcIcons and 1 or .45)
    local manualWidth = not M.db.budgetMatchWidth
    if not M.Method(inputs.budgetWidth, "SetEnabled", manualWidth) then
        M.Method(inputs.budgetWidth, manualWidth and "Enable" or "Disable")
    end
    inputs.budgetWidth:SetAlpha(manualWidth and 1 or .45)
    for key, edit in pairs(inputs) do
        if not edit:HasFocus() then
            edit:SetText(DisplayValue(key))
        end
    end
    local hex = M.db.color
    swatch:SetColorTexture(tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255,
        tonumber(hex:sub(5, 6), 16) / 255)
    previewButton:SetText(M.IsPreview() and "Hide Preview" or (M.db.locked and "Preview" or "Preview / Move"))
    if M.RefreshSchoolOptions then M.RefreshSchoolOptions() end
end

function M.OpenSettings()
    if not M.db then return end
    if not panel then NewPanel() end
    M.RefreshOptions()
    panel:Show()
    panel:Raise()
end

function M.RegisterHub()
    if not ArchmageX or type(ArchmageX.Register) ~= "function" or M.hub == ArchmageX then return end
    if ArchmageX:Register("PowerCastBar", {
        title = "Power Cast Bar", version = M.version, alias = "pcb", icon = M.icon,
        description = "Replaces the player cast bar with a spell timer, latency estimate and affordable cast count.",
        settings = M.OpenSettings, open = M.TogglePreview,
        isEnabled = function() return M.db.enabled end, setEnabled = M.SetEnabled,
    }) then M.hub = ArchmageX end
end

SLASH_POWERCASTBAR1 = "/pcb"
SlashCmdList.POWERCASTBAR = function(message)
    if not M.db then return end
    local command, argument = (message or ""):match("^%s*(%S*)%s*(.-)%s*$")
    command = command:lower()
    if command == "on" or command == "off" then M.SetEnabled(command == "on")
    elseif command == "procs" then M.ReportProcs()
    elseif command == "preview" then M.TogglePreview()
    elseif command == "position" then M.ResetPosition()
    elseif command == "history" then M.OpenCastHistory()
    elseif command == "color" then
        local hex = M.NormalizeHex(argument)
        if hex then M.db.color = hex; M.ApplyOptions()
        elseif DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("Power Cast Bar: Use /pcb color #438ACA.") end
    else M.OpenSettings() end
end
