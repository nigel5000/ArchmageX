local ADDON, _AMX = ...; local M = _AMX and _AMX.Module and _AMX.Module("MacroIconSearch") or _AMX
local states = {}
local events = CreateFrame("Frame")
local hookedButtons = setmetatable({}, { __mode = "k" })
local tooltipOwner

local function Say(text) print("|cff8fd7ffMacro Icon Search:|r " .. text) end

local function HideResultTooltip(s)
    if hookedButtons[tooltipOwner] ~= s then return end
    if tooltipOwner and GameTooltip and GameTooltip:IsOwned(tooltipOwner) then GameTooltip:Hide() end
    tooltipOwner = nil
end

local function HookIconButton(button, s)
    local alreadyHooked = hookedButtons[button]
    hookedButtons[button] = s
    if alreadyHooked then return end
    button:HookScript("OnEnter", function(self)
        local s = hookedButtons[self]
        local row = s and s.filtered and s.results[self:GetSelectionIndex()]
        if not row or not GameTooltip then return end
        tooltipOwner = self
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine("Matched names", 1, 0.82, 0)
        for _, label in ipairs(row.labels) do
            GameTooltip:AddDoubleLine(label.name, label.kind == "spell" and "Spell" or "Item", 1, 1, 1, 0.64, 0.64, 0.64)
        end
        GameTooltip:Show()
    end)
    button:HookScript("OnLeave", function(self)
        if tooltipOwner == self then HideResultTooltip(hookedButtons[self]) end
    end)
end

local function RefreshVisibility(s)
    local visible = s.open and M.db.enabled and s.grid:IsShown()
    if not visible and s.box:HasFocus() then s.box:ClearFocus() end
    s.box:SetShown(visible)
    if not visible then s.message:Hide() end
end

local function Reselect(s)
    local icon = s.popup.BorderBox.SelectedIconArea.SelectedIconButton:GetIconTexture()
    local index = s.indices[M.IconKey(icon)]
    if s.grid:GetSelectedIndex() ~= index then s.grid:SetSelectedIndex(index) end
end

local function Restore(s)
    s.message:Hide()
    HideResultTooltip(s)
    if not s.filtered then return end
    s.filtered, s.results, s.indices = false, nil, nil
    local popup = s.popup
    s.grid:SetSelectionsDataProvider(function(i) return popup:GetIconByIndex(i) end,
        function() return popup:GetNumIcons() end)
    popup:ReevaluateSelectedIcon()
    s.grid:ScrollToSelectedIndex()
end

local function Apply(s)
    if not s.open then return end
    local query = M.db.enabled and M.Query(s.box:GetText() or "")
    if not query then Restore(s); return end
    if not s.grid:IsShown() then return end
    local filter = s.popup:GetIconFilter()
    local kinds = IconSelectorPopupFrameIconFilterTypes
    local kind = filter == kinds.Spell and "spell" or filter == kinds.Item and "item" or nil
    local allowed = s.native[filter]
    if not allowed then
        allowed = M.NativeIcons(s.popup)
        s.native[filter] = allowed
    end
    if not s.live then s.live, s.pendingItems = M.LiveNames() end
    local results = M.Search(query, allowed, kind, s.live)
    local indices = {}
    for i, row in ipairs(results) do indices[row.key] = i end
    HideResultTooltip(s)
    s.results, s.indices, s.filtered = results, indices, true
    -- Each dialog owns its provider, selection callback and save action.
    -- Only swap the visible grid's lookups while a search is active.
    s.grid:SetSelectedIndex(nil)
    s.grid:SetSelectionsDataProvider(function(i) return results[i] and results[i].icon end,
        function() return #results end)
    Reselect(s)
    if #results > 0 then
        s.message:Hide()
        s.grid:ScrollToElementDataIndex(1, ScrollBoxConstants and ScrollBoxConstants.AlignBegin)
    else
        s.message:SetText("No matching icons in this filter")
        s.message:Show()
    end
end

local function Queue(s, delay)
    s.serial = s.serial + 1
    local ticket = s.serial
    if delay > 0 and C_Timer and C_Timer.After then
        C_Timer.After(delay, function()
            if s.serial == ticket and s.open then Apply(s) end
        end)
    else
        Apply(s)
    end
end

local function ClearText(s)
    s.resetting = true
    s.box:SetText("")
    s.resetting = false
end

local function Attach(popup)
    if not popup or states[popup] or not M.db then return end
    if InCombatLockdown and InCombatLockdown() then return end
    local border, grid = popup.BorderBox, popup.IconSelector
    if not border or not border.IconTypeDropdown or not border.SelectedIconArea or not grid or
       type(grid.SetSelectionsDataProvider) ~= "function" or type(grid.RunSetup) ~= "function" or
       type(popup.GetIconFilter) ~= "function" or not IconSelectorPopupFrameIconFilterTypes then return end

    local box = CreateFrame("EditBox", nil, border, "SearchBoxTemplate")
    box:SetSize(176, 22)
    box:SetPoint("RIGHT", border.IconTypeDropdown, "LEFT", -12, 0)
    box:SetFrameLevel(border:GetFrameLevel() + 2)
    box:SetAutoFocus(false)
    box:SetMaxLetters(80)
    box:SetAltArrowKeyMode(false)
    if box.Instructions then box.Instructions:SetText("Search icon names") end

    local message = grid:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    message:SetPoint("TOP", grid, "TOP", 0, -18)
    message:Hide()
    local s = { popup = popup, grid = grid, box = box, message = message, serial = 0, native = {} }
    states[popup] = s

    box:HookScript("OnTextChanged", function(self)
        if s.resetting or not s.open then return end
        HideResultTooltip(s)
        Queue(s, M.Query(self:GetText() or "") and 0.12 or 0)
    end)
    box:SetScript("OnEscapePressed", function(self) self:SetText(""); self:ClearFocus() end)
    box:SetScript("OnEnterPressed", function(self) Queue(s, 0); self:ClearFocus() end)

    local function Opened()
        s.open, s.filtered, s.native = true, false, {}
        s.live, s.pendingItems, s.results, s.indices = nil, nil, nil, nil
        s.serial = s.serial + 1
        ClearText(s)
        RefreshVisibility(s)
    end
    popup:HookScript("OnShow", Opened)
    popup:HookScript("OnHide", function()
        s.open, s.filtered, s.native = false, false, {}
        s.serial = s.serial + 1
        s.live, s.pendingItems, s.results, s.indices = nil, nil, nil, nil
        HideResultTooltip(s)
        RefreshVisibility(s)
    end)
    hooksecurefunc(popup, "SetIconFilterInternal", function()
        if s.open and M.db.enabled and M.Query(box:GetText() or "") then Queue(s, 0) end
    end)
    hooksecurefunc(popup, "Update", function()
        if s.open and s.filtered then
            s.native = {}
            Queue(s, 0)
        end
    end)
    if type(popup.SetIconFromMouse) == "function" then
        hooksecurefunc(popup, "SetIconFromMouse", function()
            if s.open and s.filtered then Reselect(s) end
        end)
    end
    if type(popup.UpdateStateFromCursorType) == "function" then
        hooksecurefunc(popup, "UpdateStateFromCursorType", function()
            local wasShown = box:IsShown()
            RefreshVisibility(s)
            if not wasShown and box:IsShown() and M.Query(box:GetText() or "") then Queue(s, 0) end
        end)
    end
    hooksecurefunc(grid, "RunSetup", function(_, button) HookIconButton(button, s) end)
    if grid.initialized and grid.EnumerateButtons then
        for button in grid:EnumerateButtons() do HookIconButton(button, s) end
    end
    if popup:IsShown() then Opened() else RefreshVisibility(s) end
end

function M.SetEnabled(enabled)
    if not M.db then return end
    M.db.enabled = not not enabled
    for _, s in pairs(states) do
        if not M.db.enabled then
            ClearText(s)
            Queue(s, 0)
        end
        RefreshVisibility(s)
    end
end

function M.Open()
    if InCombatLockdown and InCombatLockdown() then Say("Open /macro out of combat."); return end
    if type(ShowMacroFrame) == "function" then ShowMacroFrame(); Attach(MacroPopupFrame) end
end

events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:RegisterEvent("SPELLS_CHANGED")
events:RegisterEvent("BAG_UPDATE_DELAYED")
events:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
events:RegisterEvent("GET_ITEM_INFO_RECEIVED")
local function RefreshNames(s, event, arg, success)
    if not s.open then return end
    if event == "GET_ITEM_INFO_RECEIVED" then
        if not s.pendingItems or (issecretvalue and issecretvalue(arg)) or not s.pendingItems[arg] then return end
        s.pendingItems[arg] = nil
        if not success then return end
    elseif event == "SPELLS_CHANGED" then
        s.native = {}
    end
    s.live = nil
    if s.filtered or (M.db.enabled and M.Query(s.box:GetText() or "")) then Queue(s, 0.12) end
end

events:SetScript("OnEvent", function(_, event, arg, success)
    if event == "ADDON_LOADED" then
        if arg == ADDON then
            if type(MacroIconSearchDB) ~= "table" then MacroIconSearchDB = {} end
            M.db = MacroIconSearchDB
            if type(M.db.enabled) ~= "boolean" then M.db.enabled = true end
        elseif arg ~= "Blizzard_MacroUI" and arg ~= "Blizzard_UIPanels_Game" then
            return
        end
    end
    if event == "ADDON_LOADED" or event == "PLAYER_REGEN_ENABLED" then
        Attach(GearManagerPopupFrame)
        Attach(MacroPopupFrame)
        return
    end
    for _, s in pairs(states) do RefreshNames(s, event, arg, success) end
end)

SLASH_MACROICONSEARCH1 = "/mis"
SlashCmdList.MACROICONSEARCH = function(text)
    local command = text:lower():match("^%s*(.-)%s*$")
    if command == "on" or command == "off" then
        M.SetEnabled(command == "on")
        Say(command == "on" and "Enabled." or "Disabled.")
    else
        M.Open()
    end
end
