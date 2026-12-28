local addon = ...
local db, hub
local events = CreateFrame("Frame")
local hooked = {}
local sorted, waiting, looting = false, false, false

local function Read(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, value = pcall(fn, ...)
    if ok and not (issecretvalue and issecretvalue(value)) then return value end
end

local function PlayerBag(id)
    return type(id) == "number" and id >= 0 and id <= (NUM_TOTAL_BAG_FRAMES or 5)
end

local function BagsOpen()
    -- IsBagOpen is the native query for both individual and combined bags.
    for id = 0, NUM_TOTAL_BAG_FRAMES or 5 do
        if Read(IsBagOpen, id) then return true end
    end
    for bag in pairs(hooked) do
        if Read(bag.IsShown, bag) then
            local id = Read(bag.GetBagID, bag) or Read(bag.GetID, bag)
            if bag == ContainerFrameCombinedBags or PlayerBag(id) then return true end
        end
    end
    return false
end

local function IsLooting()
    if looting then return true end
    if LootFrame and Read(LootFrame.IsShown, LootFrame) == true then return true end
    return false
end

local function CheckBags()
    events:SetScript("OnUpdate", nil)
    if not BagsOpen() then
        sorted, waiting = false, false
        return
    end
    if not db or not db.enabled or sorted then return end
    local sort = C_Container and C_Container.SortBags
    if type(sort) ~= "function" then return end
    if Read(InCombatLockdown) or Read(CursorHasItem) or IsLooting() then
        waiting = true
        return
    end
    -- Mark the opening first, since sorting can refresh bag frames.
    waiting, sorted = false, true
    pcall(sort)
end

local function QueueCheck()
    -- The opening can show several frames before the next frame is drawn.
    events:SetScript("OnUpdate", CheckBags)
end

local function HookBag(bag)
    if not bag or hooked[bag] or Read(bag.IsForbidden, bag) or type(bag.HookScript) ~= "function" then return end
    hooked[bag] = true
    bag:HookScript("OnShow", QueueCheck)
    bag:HookScript("OnHide", QueueCheck)
end

local function HookBags()
    HookBag(ContainerFrameCombinedBags)
    local bags = ContainerFrameContainer and ContainerFrameContainer.ContainerFrames
    if type(bags) == "table" then
        for _, bag in pairs(bags) do HookBag(bag) end
    end
    for i = 1, NUM_CONTAINER_FRAMES or 13 do HookBag(_G["ContainerFrame" .. i]) end
end

local function SetEnabled(value)
    local enabled = not not value
    if db.enabled ~= enabled then
        db.enabled = enabled
        waiting = false
        -- Changing a setting does not rearrange bags already open.
        sorted = BagsOpen()
    end
    if hub and hub.RefreshList then hub:RefreshList() end
    if hub and hub.RefreshOptions then hub:RefreshOptions() end
end

local function IsEnabled()
    return db and db.enabled
end

local function RegisterHub()
    if not db or not ArchmageX or type(ArchmageX.Register) ~= "function" or hub == ArchmageX then return end
    if ArchmageX:Register("BagAutoSort", {
        title = "Bag Auto Sort", version = "0.1.5", alias = "bas",
        icon = "Interface\\AddOns\\ArchmageX\\Modules\\BagAutoSort\\Icon",
        description = "Use Blizzard's bag sort when you open your bags.",
        options = {{kind = "check", label = "Sort Bags on Open", get = IsEnabled, set = SetEnabled}},
        toggleLabel = "Sort Bags on Open", isEnabled = IsEnabled, setEnabled = SetEnabled,
    }) then hub = ArchmageX end
end

SLASH_BAGAUTOSORT1 = "/bas"
SlashCmdList.BAGAUTOSORT = function(message)
    if not db then return end
    local command = (message or ""):match("^%s*(.-)%s*$"):lower()
    if command == "" and hub and hub.Open then
        hub:Open("BagAutoSort", "settings")
        return
    end
    if command == "on" or command == "off" then
        SetEnabled(command == "on")
    elseif command == "" or command == "toggle" then
        SetEnabled(not db.enabled)
    elseif command ~= "status" then
        if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("Bag Auto Sort: /bas on | off | toggle | status") end
        return
    end
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("Bag Auto Sort: " .. (db.enabled and "On" or "Off")) end
end

for _, event in ipairs({"ADDON_LOADED", "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "BAG_OPEN", "BAG_CLOSED", "PLAYER_REGEN_ENABLED", "CURSOR_CHANGED", "LOOT_OPENED", "LOOT_READY", "LOOT_CLOSED"}) do
    pcall(events.RegisterEvent, events, event)
end

events:SetScript("OnEvent", function(_, event, arg)
    if event == "ADDON_LOADED" then
        if arg == addon then
            if type(BagAutoSortDB) ~= "table" then BagAutoSortDB = {} end
            db = BagAutoSortDB
            if type(db.enabled) ~= "boolean" then db.enabled = true end
            HookBags()
            RegisterHub()
        elseif db and arg == "Blizzard_UIPanels_Game" then HookBags()
        elseif db and arg == "ArchmageX" then RegisterHub() end
    elseif not db then
        return
    elseif event == "PLAYER_LOGIN" then
        HookBags()
        RegisterHub()
    elseif event == "PLAYER_ENTERING_WORLD" then
        looting = false
    elseif event == "LOOT_OPENED" or event == "LOOT_READY" then
        looting = true
    elseif event == "LOOT_CLOSED" then
        looting = false
        if waiting and db.enabled then QueueCheck() end
    elseif event == "BAG_OPEN" or event == "BAG_CLOSED" then
        if PlayerBag(arg) then QueueCheck() end
    elseif waiting and db.enabled then
        QueueCheck()
    end
end)
