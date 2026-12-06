local addon = ...
local C = C_Container
local flags = Enum and Enum.BagSlotFlags
if not (C and flags and flags.DisableAutoSort and C.SortBags) then return end
local getItemInfo = C_Item and C_Item.GetItemInfo or GetItemInfo

-- Spell components, by item ID. Several are also crafting materials, but
-- ordinary materials (such as the enchanting item Arcane Dust) are excluded.
local reagents = {
    [17020] = true, [17031] = true, [17032] = true, -- Arcane Powder; teleport/portal runes
    [17056] = true, [17028] = true, [17029] = true, -- Light Feather; holy/sacred candles
    [17021] = true, [17026] = true, -- Wild Berries, Wild Thornroot
    [17034] = true, [17035] = true, [17036] = true, [17037] = true, [17038] = true, -- Rebirth seeds
    [17033] = true, [21177] = true, -- Symbols of Divinity and Kings
    [17030] = true, [17057] = true, [17058] = true, -- Ankh, Shiny Fish Scales, Fish Oil
    [5140] = true, [5530] = true, -- Flash Powder, Blinding Powder
    [6265] = true, [5565] = true, [16583] = true, -- Soul Shard, Infernal Stone, Demonic Figurine
}

local first, last = 1, 4 -- The four equipped bags offered by the native Assign menu.
local db, deadline, ready, pending
local menuInstalled, sortInstalled
local events = CreateFrame("Frame")

local function Public(value)
    return not (issecretvalue and issecretvalue(value))
end

local function Read(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, a, b = pcall(fn, ...)
    if ok and Public(a) and Public(b) then return a, b end
end

local function RegularBag(bag)
    if type(bag) ~= "number" or bag < first or bag > last then return false end
    local slots = Read(C.GetContainerNumSlots, bag)
    local _, family = Read(C.GetContainerNumFreeSlots, bag)
    return type(slots) == "number" and slots > 0 and family == 0
end

local function AddChoice(description, bag)
    if not db or db.enabled == false or not RegularBag(bag) then return end
    local position
    for index, element in description:EnumerateElementDescriptions() do
        local flag = element:GetData()
        if Public(flag) and type(flag) == "number" and BAG_FILTER_LABELS and BAG_FILTER_LABELS[flag] then
            position = index + 1
        end
    end
    -- A native assignment section must already be present.
    if not position then return end

    local checkbox = MenuTemplates.CreateCheckbox("Class Reagents", function()
        return db[bag] == true
    end, function()
        db[bag] = db[bag] ~= true or nil
    end)
    checkbox:SetResponse(MenuResponse.Close)
    description:Insert(checkbox, position)
end

local function InstallMenu()
    if menuInstalled or not db or not (Menu and Menu.ModifyMenu and MenuTemplates
        and MenuTemplates.CreateCheckbox and MenuResponse) then return end
    menuInstalled = true
    Menu.ModifyMenu("MENU_CONTAINER_FRAME", function(owner, root)
        local container = owner and owner:GetParent()
        local bag = container and Read(container.GetBagID, container)
        if bag then AddChoice(root, bag) end
    end)
    Menu.ModifyMenu("MENU_CONTAINER_FRAME_COMBINED", function(_, root)
        -- The native sorting title is followed by the backpack submenu,
        -- then one submenu per equipped bag in bag-index order.
        for index, description in root:EnumerateElementDescriptions() do
            local bag = index - 2
            if bag > last then break end
            if bag >= first and description:HasElements() then AddChoice(description, bag) end
        end
    end)
end

local function Allowed(bag)
    if bag == 0 then return Read(C.GetBackpackAutosortDisabled) == false end
    return Read(C.GetBagSlotFlag, bag, flags.DisableAutoSort) == false
end

local function SafeCursor()
    for _, check in ipairs({InCombatLockdown, CursorHasItem, SpellIsTargeting}) do
        local ok, active = pcall(check)
        if not ok or not Public(active) or active then return false end
    end
    local ok, kind = pcall(GetCursorInfo)
    return ok and Public(kind) and kind == nil
end

-- Read both calls' success explicitly: a failed item read is not a free slot.
local function Slot(bag, slot)
    local ok, info = pcall(C.GetContainerItemInfo, bag, slot)
    if not ok or not Public(info) then return nil, false end
    if info and (not Public(info.isLocked) or not Public(info.itemID)) then return nil, false end
    return info, true
end

local function FindMove()
    local sources, free, stacks = {}, {}, {}
    local locked = false
    for bag = 0, math.min(NUM_TOTAL_BAG_FRAMES or 5, 5) do
        if Allowed(bag) then
            local target = db[bag] == true and RegularBag(bag)
            local slots = Read(C.GetContainerNumSlots, bag)
            for slot = 1, slots or 0 do
                local info, readable = Slot(bag, slot)
                if readable then
                    if not info then
                        if target then free[#free + 1] = {bag, slot} end
                    elseif info.isLocked then
                        locked = true
                    elseif reagents[info.itemID] then
                        local row = {bag, slot, info}
                        if target then stacks[#stacks + 1] = row
                        else sources[#sources + 1] = row end
                    end
                end
            end
        end
    end
    if locked then return nil, nil, true end
    for _, source in ipairs(sources) do
        local info = source[3]
        local ok, _, _, _, _, _, _, _, maxStack
        if stacks[1] and getItemInfo then
            ok, _, _, _, _, _, _, _, maxStack = pcall(getItemInfo, info.itemID)
        end
        if ok and Public(maxStack) and type(maxStack) == "number" and maxStack > 1
            and Public(info.stackCount) and type(info.stackCount) == "number"
            and Public(info.hyperlink) and type(info.hyperlink) == "string" and Public(info.isBound) then
            for _, destination in ipairs(stacks) do
                local other = destination[3]
                if other.itemID == info.itemID and Public(other.hyperlink) and other.hyperlink == info.hyperlink
                    and Public(other.isBound) and other.isBound == info.isBound
                    and Public(other.stackCount) and type(other.stackCount) == "number"
                    and other.stackCount + info.stackCount <= maxStack then
                    return source, destination
                end
            end
        end
        if free[1] then return source, free[1] end
    end
end

local function Move(source, destination)
    if not SafeCursor() then return false end
    local fromBag, fromSlot, expected = source[1], source[2], source[3]
    local toBag, toSlot, expectedTarget = destination[1], destination[2], destination[3]
    local from = Slot(fromBag, fromSlot)
    local to, readable = Slot(toBag, toSlot)
    if not (from and not from.isLocked and from.itemID == expected.itemID and readable
        and Allowed(fromBag) and Allowed(toBag) and RegularBag(toBag) and db[toBag]) then return false end
    if expectedTarget then
        if not (to and not to.isLocked and to.itemID == expectedTarget.itemID
            and Public(to.stackCount) and to.stackCount == expectedTarget.stackCount
            and Public(from.stackCount) and from.stackCount == expected.stackCount
            and Public(to.hyperlink) and to.hyperlink == expectedTarget.hyperlink
            and Public(from.hyperlink) and from.hyperlink == expected.hyperlink
            and Public(to.isBound) and to.isBound == expectedTarget.isBound
            and Public(from.isBound) and from.isBound == expected.isBound) then return false end
    elseif to then return false end

    local picked = pcall(C.PickupContainerItem, fromBag, fromSlot)
    local kind, item = Read(GetCursorInfo)
    if picked and kind == "item" and item == expected.itemID then
        pcall(C.PickupContainerItem, toBag, toSlot)
        if SafeCursor() then return true end
    end
    -- The cursor was clear when we started. Return only an item acquired here.
    if Read(CursorHasItem) == true then pcall(ClearCursor) end
    return false
end

local function Stop()
    deadline, ready, pending = nil, nil, nil
    events:SetScript("OnUpdate", nil)
    events:UnregisterEvent("BAG_UPDATE_DELAYED")
end

local function Tick()
    local now = GetTime()
    if now >= deadline then Stop(); return end
    if now < ready then return end
    if not SafeCursor() then Stop(); return end

    if pending then
        local info, readable = Slot(pending[1], pending[2])
        -- Do not repeat a move until the previous source has visibly changed.
        if not readable or (info and info.itemID == pending[3].itemID) then
            if now >= pending.untilTime then Stop() else ready = now + 0.1 end
            return
        end
        pending = nil
    end
    local source, destination, locked = FindMove()
    if locked then ready = now + 0.2; return end
    if not source or not Move(source, destination) then Stop(); return end
    pending = source
    pending.untilTime = now + 2
    ready = now + 0.18
end

local function NativeSort()
    if not db or db.enabled == false or not next(db) or not SafeCursor() then return end
    local selected
    for bag = first, last do
        if db[bag] and RegularBag(bag) and Allowed(bag) then selected = true; break end
    end
    if not selected then return end
    local now = GetTime()
    deadline, ready, pending = now + 14, now + 0.45, nil
    events:RegisterEvent("BAG_UPDATE_DELAYED")
    events:SetScript("OnUpdate", Tick)
end

local function InstallSort()
    if sortInstalled or not (InCombatLockdown and GetCursorInfo and CursorHasItem and ClearCursor
        and C.GetContainerItemInfo and C.PickupContainerItem and hooksecurefunc) then return end
    sortInstalled = true
    hooksecurefunc(C, "SortBags", NativeSort)
end

events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(_, event, name)
    if event == "BAG_UPDATE_DELAYED" then
        if ready then ready = math.max(ready, GetTime() + 0.20) end
        return
    end
    if event == "ADDON_LOADED" and name == addon then
        ClassReagentBagsDB = type(ClassReagentBagsDB) == "table" and ClassReagentBagsDB or {}
        db = ClassReagentBagsDB
        if type(db.enabled) ~= "boolean" then db.enabled = false end
        local function IsEnabled() return db and db.enabled == true or false end
        local function SetEnabled(value)
            if not db then return end
            db.enabled = value == true
            if not db.enabled then Stop() end
        end
        local hub = ArchmageX
        if hub and hub.Register then
            hub:Register(addon, {
                title = "Class Reagents", version = "0.1.6", experimental = true,
                icon = "Interface\\AddOns\\ClassReagentBags\\Icon",
                description = "Adds Class Reagents to Blizzard’s Assign to Bag menu.",
                toggleLabel = "Reagent bag sorting",
                isEnabled = IsEnabled,
                setEnabled = SetEnabled,
                options = {
                    {kind = "check", label = "Enable Class Reagents bag menu & sorting", get = IsEnabled, set = SetEnabled},
                    {label = "Select Class Reagents on one or more equipped bag menus, then use Blizzard’s Clean Up Bags button."},
                },
            })
        end
    end
    if db then
        InstallMenu()
        InstallSort()
        if menuInstalled then events:UnregisterEvent("ADDON_LOADED") end
    end
    if event == "PLAYER_LOGIN" then events:UnregisterEvent("PLAYER_LOGIN") end
end)
