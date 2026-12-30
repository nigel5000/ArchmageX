local ADDON, _AMX = ...; local M = _AMX and _AMX.Module and _AMX.Module("MacroIconSearch") or _AMX
local states = {}
local events = CreateFrame("Frame")
local hookedButtons = setmetatable({}, { __mode = "k" })
local hookedMixins = setmetatable({}, { __mode = "k" })
local tooltipOwner

local function Say(text) print("|cff8fd7ffMacro Icon Search:|r " .. text) end

local function IsForbiddenObj(obj)
    if type(obj) ~= "table" then return true end
    if type(obj.IsForbidden) == "function" then
        local ok, f = pcall(obj.IsForbidden, obj)
        if not ok or f then return true end
    end
    return false
end

local function GetSelectedIconTexture(popup)
    local area = popup and popup.BorderBox and popup.BorderBox.SelectedIconArea
    local btn = area and area.SelectedIconButton
    if not btn then return nil end
    if type(btn.GetIconTexture) == "function" then
        local ok, tex = pcall(btn.GetIconTexture, btn)
        if ok and tex ~= nil then return tex end
    end
    if btn.Icon and type(btn.Icon.GetTexture) == "function" then
        local ok, tex = pcall(btn.Icon.GetTexture, btn.Icon)
        if ok and tex ~= nil then return tex end
    end
    return nil
end

local function AnchorSearchBox(s)
    local border = s.popup.BorderBox
    local dropdown = border and (border.IconTypeDropdown or border.IconTypeDropDown)
    if type(s.box.ClearAllPoints) == "function" then s.box:ClearAllPoints() end
    if dropdown and not IsForbiddenObj(dropdown) and (type(dropdown.IsShown) ~= "function" or dropdown:IsShown()) then
        s.box:SetPoint("RIGHT", dropdown, "LEFT", -12, 0)
    else
        s.box:SetPoint("BOTTOMRIGHT", s.grid, "TOPRIGHT", -20, 6)
    end
end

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
    if visible then AnchorSearchBox(s) end
    if not visible and s.box:HasFocus() then s.box:ClearFocus() end
    s.box:SetShown(visible)
    if not visible then s.message:Hide() end
end

local function Reselect(s)
    local icon = GetSelectedIconTexture(s.popup)
    local index = s.indices[M.IconKey(icon)]
    if type(s.grid.GetSelectedIndex) == "function" and type(s.grid.SetSelectedIndex) == "function" then
        if s.grid:GetSelectedIndex() ~= index then s.grid:SetSelectedIndex(index) end
    end
end

local function Restore(s, skipReselect)
    s.message:Hide()
    HideResultTooltip(s)
    if not s.filtered then return end
    s.filtered, s.results, s.indices = false, nil, nil
    local popup = s.popup
    s.grid:SetSelectionsDataProvider(function(i) return M.GetPopupIconByIndex(popup, i) end,
        function() return M.GetNumPopupIcons(popup) end)
    if not skipReselect then
        if type(popup.ReevaluateSelectedIcon) == "function" then popup:ReevaluateSelectedIcon() end
        if type(s.grid.ScrollToSelectedIndex) == "function" then s.grid:ScrollToSelectedIndex() end
    end
end

local function Apply(s)
    if not s.open then return end
    local query = M.db.enabled and M.Query(s.box:GetText() or "")
    if not query then Restore(s); return end
    if not s.grid:IsShown() then return end
    local filter = type(s.popup.GetIconFilter) == "function" and s.popup:GetIconFilter() or 0
    local kinds = IconSelectorPopupFrameIconFilterTypes
    local kind = kinds and (filter == kinds.Spell and "spell" or filter == kinds.Item and "item") or nil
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
    if type(s.grid.SetSelectedIndex) == "function" then s.grid:SetSelectedIndex(nil) end
    s.grid:SetSelectionsDataProvider(function(i) return results[i] and results[i].icon end,
        function() return #results end)
    Reselect(s)
    if #results > 0 then
        s.message:Hide()
        if type(s.grid.ScrollToElementDataIndex) == "function" then
            s.grid:ScrollToElementDataIndex(1, ScrollBoxConstants and ScrollBoxConstants.AlignBegin)
        end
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

local function IsIconSelectorPopup(popup)
    if not popup or IsForbiddenObj(popup) then return false end
    local border, grid = popup.BorderBox, popup.IconSelector
    if not border or IsForbiddenObj(border) or not border.SelectedIconArea or not grid or IsForbiddenObj(grid) then
        return false
    end
    if type(grid.SetSelectionsDataProvider) ~= "function" or type(grid.RunSetup) ~= "function" then
        return false
    end
    return type(popup.GetNumIcons) == "function" or popup.iconDataProvider ~= nil
end

local function Attach(popup)
    if not popup or states[popup] or not M.db then return end
    if InCombatLockdown and InCombatLockdown() then return end
    if not IsIconSelectorPopup(popup) then return end
    local border, grid = popup.BorderBox, popup.IconSelector

    local box = CreateFrame("EditBox", nil, border, "SearchBoxTemplate")
    box:SetSize(176, 22)
    box:SetFrameLevel((border:GetFrameLevel() or 1) + 2)
    box:SetAutoFocus(false)
    box:SetMaxLetters(80)
    box:SetAltArrowKeyMode(false)
    if box.Instructions then box.Instructions:SetText("Search icon names") end

    local message = grid:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    message:SetPoint("TOP", grid, "TOP", 0, -18)
    message:Hide()
    local s = { popup = popup, grid = grid, box = box, message = message, serial = 0, native = {} }
    states[popup] = s
    AnchorSearchBox(s)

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
        if s.filtered then Restore(s, true) end
        s.open, s.filtered, s.native = false, false, {}
        s.serial = s.serial + 1
        s.live, s.pendingItems, s.results, s.indices = nil, nil, nil, nil
        HideResultTooltip(s)
        RefreshVisibility(s)
    end)
    local function OnFilterChanged()
        RefreshVisibility(s)
        if s.open and M.db.enabled and M.Query(box:GetText() or "") then Queue(s, 0) end
    end
    if type(popup.SetIconFilterInternal) == "function" then
        hooksecurefunc(popup, "SetIconFilterInternal", OnFilterChanged)
    elseif type(popup.SetIconFilter) == "function" then
        hooksecurefunc(popup, "SetIconFilter", OnFilterChanged)
    end
    if type(popup.Update) == "function" then
        hooksecurefunc(popup, "Update", function()
            RefreshVisibility(s)
            if s.open and s.filtered then
                s.native = {}
                Queue(s, 0)
            end
        end)
    end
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

local function HookMixin(mixin)
    if type(mixin) ~= "table" or hookedMixins[mixin] then return end
    hookedMixins[mixin] = true
    for _, method in ipairs({ "OnShow", "Update", "SetIconFilterInternal", "SetIconFilter" }) do
        if type(mixin[method]) == "function" then
            hooksecurefunc(mixin, method, function(self) Attach(self) end)
        end
    end
end

local function HookAllMixins()
    HookMixin(_G.IconSelectorPopupFrameTemplateMixin)
    HookMixin(_G.IconSelectorPopupFrameMixin)
    HookMixin(_G.GearManagerPopupFrameMixin)
    HookMixin(_G.MacroPopupFrameMixin)
    HookMixin(_G.TransmogOutfitPopupMixin)
    HookMixin(_G.TransmogCustomSetPopupMixin)
    HookMixin(_G.WardrobeOutfitEditFrameMixin)
    HookMixin(_G.GuildBankPopupFrameMixin)
end

local function ScanChildren(frame, depth, visited)
    if not frame or depth > 4 or IsForbiddenObj(frame) or visited[frame] then return end
    visited[frame] = true
    if IsIconSelectorPopup(frame) then Attach(frame) end
    if type(frame.GetChildren) == "function" then
        local ok, children = pcall(function() return { frame:GetChildren() } end)
        if ok and type(children) == "table" then
            for i = 1, #children do ScanChildren(children[i], depth + 1, visited) end
        end
    end
    for _, v in pairs(frame) do
        if type(v) == "table" and not visited[v] and not IsForbiddenObj(v)
            and (type(v.GetObjectType) == "function" or type(v.IsShown) == "function" or v.BorderBox ~= nil or v.IconSelector ~= nil) then
            ScanChildren(v, depth + 1, visited)
        end
    end
end

local function AttachAllKnown()
    HookAllMixins()
    Attach(_G.GearManagerPopupFrame)
    Attach(_G.GearManagerDialogPopup)
    Attach(_G.MacroPopupFrame)
    Attach(_G.GuildBankPopupFrame)
    Attach(_G.WardrobeOutfitEditFrame)
    Attach(_G.TransmogOutfitPopupFrame)
    Attach(_G.BankPanelTabSettingsMenu)
    Attach(_G.AccountBankPanelTabSettingsMenu)
    local visited = {}
    for _, root in ipairs({
        _G.TransmogFrame, _G.CharacterFrame, _G.PaperDollFrame,
        _G.CollectionsJournal, _G.WardrobeFrame, _G.GuildBankFrame,
        _G.BankFrame, _G.AccountBankPanel, _G.MacroFrame,
    }) do
        if root then ScanChildren(root, 0, visited) end
    end
end
M.AttachAllKnown = AttachAllKnown
HookAllMixins()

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
events:RegisterEvent("PLAYER_ENTERING_WORLD")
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
        elseif type(arg) ~= "string" or arg:sub(1, 9) ~= "Blizzard_" then
            return
        end
    end
    if event == "ADDON_LOADED" or event == "PLAYER_ENTERING_WORLD" or event == "PLAYER_REGEN_ENABLED" then
        AttachAllKnown()
        return
    end
    for _, s in pairs(states) do RefreshNames(s, event, arg, success) end
end)

SLASH_MACROICONSEARCH1 = "/mis"
SlashCmdList.MACROICONSEARCH = function(text)
    local command = (text or ""):lower():match("^%s*(.-)%s*$")
    if command == "on" or command == "off" then
        M.SetEnabled(command == "on")
        Say(command == "on" and "Enabled." or "Disabled.")
    elseif command == "status" then
        AttachAllKnown()
        local names = {}
        for popup in pairs(states) do
            local label = type(popup.GetName) == "function" and popup:GetName()
            names[#names + 1] = (type(label) == "string" and label ~= "") and label or "<anonymous picker>"
        end
        table.sort(names)
        Say((M.db and M.db.enabled and "Enabled" or "Disabled") .. " | Attached pickers (" .. #names .. "): "
            .. (#names > 0 and table.concat(names, ", ") or "none yet"))
    else
        M.Open()
    end
end
