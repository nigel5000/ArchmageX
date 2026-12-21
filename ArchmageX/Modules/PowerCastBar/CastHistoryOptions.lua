local _, _AMX = ...; local M = _AMX and _AMX.Module and _AMX.Module("PowerCastBar") or _AMX
local panel, rows, search, summary, pageText, prev, nextButton, empty, unidentified
local page, pageSize = 1, 12

local function Label(parent, text, x, y, size, color, width)
    local UI = M.UI
    local font = UI.Font(parent, size or 11, color or UI.C.text, "LEFT")
    font:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    if width then font:SetWidth(width); font:SetJustifyH("LEFT"); font:SetWordWrap(false) end
    font:SetText(text)
    return font
end

local function Button(parent, title, x, y, width, callback, style)
    return M.UI.Button(parent, title, x, y, width, 24, callback, style)
end

local function EscapeText(value)
    -- gsub returns the escaped string AND a replacement count.
    -- Parentheses force a single value for GameTooltip:SetText.
    return (value:gsub("|", "||"))
end

function M.RefreshCastHistory()
    if not panel or not panel:IsShown() then return end
    local history = M.db.castHistory
    local query = search:GetText():lower():match("^%s*(.-)%s*$")
    local results, total, custom = {}, 0, 0
    for key, entry in pairs(history.entries) do
        total = total + 1
        if entry.mode then custom = custom + 1 end
        local matches = query == "" or entry.name:lower():find(query, 1, true)
        if not matches then
            for id in pairs(entry.spellIDs or {}) do
                if tostring(id):find(query, 1, true) then matches = true; break end
            end
        end
        if matches then results[#results + 1] = {key = key, entry = entry} end
    end
    table.sort(results, function(a, b)
        if a.entry.last ~= b.entry.last then return a.entry.last > b.entry.last end
        return a.key < b.key
    end)
    local pages = math.max(1, math.ceil(#results / pageSize))
    page = math.max(1, math.min(pages, page))
    summary:SetText(("%d actions  |  %d overrides  |  %d matches"):format(total, custom, #results))
    pageText:SetText(("%d / %d"):format(page, pages))
    prev:SetEnabled(page > 1); nextButton:SetEnabled(page < pages)
    empty:SetShown(#results == 0)
    empty:SetText(total == 0 and "Cast a spell or interact with an object to populate this list." or "No matching actions.")
    unidentified:SetText(history.unidentified > 0 and
        ("%d cast(s) had no readable identity and cannot be configured."):format(history.unidentified) or "")
    for i, row in ipairs(rows) do
        local item = results[(page - 1) * pageSize + i]
        row.key = item and item.key or nil
        row:SetShown(item ~= nil)
        if item then
            local entry = item.entry
            local effMode = entry.mode or entry.automatic
            local resolved = M.ResolveCastIcon and M.ResolveCastIcon({
                icon = entry.icon, spell = entry.spell, name = entry.name,
                layout = effMode,
                tradeSkill = effMode == "crafting",
                utility = effMode ~= "normal",
            }) or entry.icon
            row.icon:SetTexture(resolved or M.icon)
            row.name:SetText(EscapeText(entry.name))
            row.count:SetText(tostring(entry.count))
            local autoLabel = entry.automatic == "crafting" and "Crafting"
                or (entry.automatic == "centered" and "Centered" or "Normal")
            row.auto:SetText("Auto (" .. autoLabel .. ")")
            row.auto:SetEnabled(entry.mode ~= nil)
            row.normal:SetEnabled(entry.mode ~= "normal")
            row.centered:SetEnabled(entry.mode ~= "centered")
            row.crafting:SetEnabled(entry.mode ~= "crafting")
            -- Highlighted button is the active mode; tint explicit overrides gold.
            if entry.mode then row.name:SetTextColor(1, .84, .46)
            else row.name:SetTextColor(.94, .95, .97) end
        end
    end
end

local function NewPanel()
    local UI = M.UI
    local parent = M.optionsPanel or UIParent
    panel = CreateFrame("Frame", "PowerCastBarCastHistory", parent)
    M.castHistoryWindow = panel
    panel:Hide()
    panel:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    UI.StyleWindow(panel, "CAST LAYOUT HISTORY", "OVERRIDES", 764, 588, function() panel:Hide() end)
    panel:SetFrameLevel(parent:GetFrameLevel() + 10)
    if UISpecialFrames then UISpecialFrames[#UISpecialFrames + 1] = panel:GetName() end
    parent:HookScript("OnHide", function() panel:Hide() end)

    Label(panel, "Recent actions first. Choose Normal, Centered, or Crafting to override the automatic layout.", 18, -50, 11, UI.C.muted)
    local searchLabel = Label(panel, "SEARCH", 18, -81, 10, UI.C.accentBright)
    UI.OnTheme(function() searchLabel:SetTextColor(unpack(UI.C.accentBright)) end)
    search = UI.EditBox(panel, 76, -74, 244, 24, 120)
    search:SetText("")
    search:SetScript("OnTextChanged", function() page = 1; M.RefreshCastHistory() end)
    search:SetScript("OnEditFocusLost", function(self) if self._setFocusVisual then self._setFocusVisual(false) end end)
    search:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    Button(panel, "Clear", 328, -74, 62, function() search:SetText(""); page = 1; M.RefreshCastHistory() end)
    summary = Label(panel, "", 404, -81, 10, UI.C.muted)

    local colRule = UI.Fill(panel, "ARTWORK", UI.C.hairline)
    colRule:SetPoint("TOPLEFT", panel, "TOPLEFT", 18, -126)
    colRule:SetSize(728, 1)
    Label(panel, "ACTION", 22, -110, 10, UI.C.muted)
    Label(panel, "CASTS", 290, -110, 10, UI.C.muted)
    Label(panel, "LAYOUT (ACTIVE HIGHLIGHTED)", 352, -110, 10, UI.C.muted)

    rows = {}
    local function ChangePage(delta)
        page = page + delta
        M.RefreshCastHistory()
    end
    local list = CreateFrame("Frame", nil, panel)
    list:SetPoint("TOPLEFT", 18, -132); list:SetSize(728, pageSize * 28)
    list:EnableMouseWheel(true)
    list:SetScript("OnMouseWheel", function(_, delta) ChangePage(delta > 0 and -1 or 1) end)
    local listWell = UI.Fill(list, "BACKGROUND", UI.C.well, -2)
    listWell:SetAllPoints()
    UI.Border(list, UI.C.hairline, 1, "BORDER", 0)
    for i = 1, pageSize do
        local row = CreateFrame("Frame", nil, list)
        rows[i] = row; row:SetPoint("TOPLEFT", 0, -(i - 1) * 28); row:SetSize(728, 28)
        local back = UI.Fill(row, "BACKGROUND", i % 2 == 0 and { 0.055, 0.062, 0.076, 0.78 } or { 0.032, 0.036, 0.046, 0.55 })
        back:SetAllPoints()
        local iconRim = UI.Fill(row, "BORDER", UI.C.border)
        iconRim:SetSize(22, 22); iconRim:SetPoint("TOPLEFT", 4, -3)
        row.icon = row:CreateTexture(nil, "ARTWORK")
        row.icon:SetSize(20, 20); row.icon:SetPoint("CENTER", iconRim, "CENTER")
        row.icon:SetTexCoord(.08, .92, .08, .92)
        row.name = Label(row, "", 34, -8, 11, UI.C.text, 236)
        row.count = Label(row, "", 276, -8, 11, UI.C.muted, 50)
        row.count:SetJustifyH("RIGHT")
        row.auto = Button(row, "Auto", 334, -2, 134, function() if row.key then M.SetCastLayout(row.key, "auto") end end, "mode")
        row.normal = Button(row, "Normal", 472, -2, 76, function() if row.key then M.SetCastLayout(row.key, "normal") end end, "mode")
        row.centered = Button(row, "Centered", 552, -2, 84, function() if row.key then M.SetCastLayout(row.key, "centered") end end, "mode")
        row.crafting = Button(row, "Crafting", 640, -2, 82, function() if row.key then M.SetCastLayout(row.key, "crafting") end end, "mode")
        row:EnableMouse(true); row:EnableMouseWheel(true)
        row:SetScript("OnMouseWheel", function(_, delta) ChangePage(delta > 0 and -1 or 1) end)
        row:SetScript("OnEnter", function(self)
            back:SetColorTexture(0.095, 0.088, 0.110, 0.90)
            local entry = self.key and M.db.castHistory.entries[self.key]
            if not entry or not GameTooltip then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(EscapeText(entry.name))
            if entry.spell then GameTooltip:AddLine("Last seen spell ID: " .. entry.spell, .8, .8, .8) end
            GameTooltip:AddLine("Observed casts: " .. entry.count, .8, .8, .8)
            if entry.lastTime and type(date) == "function" then
                GameTooltip:AddLine("Last seen: " .. date("%Y-%m-%d %H:%M:%S", entry.lastTime), .8, .8, .8)
            end
            GameTooltip:AddLine("Automatic layout: " .. entry.automatic, .8, .8, .8)
            GameTooltip:Show()
        end)
        row:SetScript("OnLeave", function(self)
            if i % 2 == 0 then back:SetColorTexture(0.055, 0.062, 0.076, 0.78)
            else back:SetColorTexture(0.032, 0.036, 0.046, 0.55) end
            if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
        end)
        row:Hide()
    end
    empty = Label(panel, "", 28, -162, 11, UI.C.muted)
    unidentified = Label(panel, "", 18, -482, 10, UI.C.muted)
    prev = Button(panel, "Previous", 18, -508, 92, function() ChangePage(-1) end)
    pageText = Label(panel, "", 124, -514, 11, UI.C.text, 65)
    pageText:SetJustifyH("CENTER")
    nextButton = Button(panel, "Next", 198, -508, 92, function() ChangePage(1) end)
    Button(panel, "Back to Settings", 590, -508, 156, function() panel:Hide() end, "accent")
    Label(panel, "Gold names = manual overrides. Highlighted mode = active. Changes are saved automatically.", 18, -554, 10, UI.C.dim)
end

function M.OpenCastHistory()
    if not M.db then return end
    if not M.optionsPanel or not M.optionsPanel:IsShown() then M.OpenSettings() end
    if not panel then NewPanel() end
    page = 1
    if M.ReclassifyCastHistory then M.ReclassifyCastHistory() end
    panel:Show(); panel:Raise()
    M.RefreshCastHistory()
end
