local _, _AMX = ...; local O = _AMX and _AMX.Module and _AMX.Module("OwnedItems") or _AMX
O.inventoryDirty, O.bankDirty, O.moneyDirty = true, true, true
local scanning = false

local function Add(map, id, count)
    if not O.Integer(id, 1) or not O.Integer(count, 0) then return false end
    if count > 0 then map[id] = (map[id] or 0) + count end
    return true
end

local cachedBagEnum, cachedBagIndices
local function BagIndices()
    local bag = Enum and Enum.BagIndex
    if cachedBagIndices and cachedBagEnum == bag then return cachedBagIndices end
    local list, seen = {}, {}
    local function push(id)
        if O.Integer(id, -100, 100) and not seen[id] then list[#list+1] = id; seen[id] = true end
    end
    local bagMap = bag or {}
    push(bagMap.Backpack or 0)
    for i=1,4 do push(bagMap["Bag_" .. i] or i) end
    if O.Integer(bagMap.ReagentBag, 0, 100) then push(bagMap.ReagentBag) end
    if O.Integer(bagMap.Keyring, -100, 100) then push(bagMap.Keyring) end
    cachedBagEnum, cachedBagIndices = bag, list
    return list
end

local function ReadSlot(map, bag, slot, bound)
    -- Forever can return a zero-filled item record for an empty slot.
    -- Prefer the explicit occupancy API and never treat an occupied but
    -- still-loading slot as empty.
    local occupied = O.Call(C_Container.HasContainerItem, bag, slot)
    if occupied == false then return true end
    local ok, info = pcall(C_Container.GetContainerItemInfo, bag, slot)
    if not ok or O.Secret(info) then return nil, "item info unavailable" end
    if info ~= nil and not O.Table(info) then return nil, "invalid item info" end
    if info then
        local id, count = info.itemID, info.stackCount
        if O.Secret(id) or O.Secret(count) then return nil, "item data restricted" end
        if id ~= nil and id ~= 0 then
            if not O.Integer(id, 1) or not O.Integer(count, 1) then return nil, "item ID or stack count pending" end
            if not O.Secret(info.isBound) and info.isBound==true then bound[id]=true end
            return Add(map, id, count)
        end
        if count ~= nil and count ~= 0 then return nil, "item ID pending" end
    end
    if occupied == true then return nil, "occupied slot still loading" end
    if type(C_Container.GetContainerItemID) == "function" then
        local idOK, id = pcall(C_Container.GetContainerItemID, bag, slot)
        if not idOK or O.Secret(id) then return nil, "item ID unavailable" end
        if id ~= nil and id ~= 0 then return nil, "occupied slot still loading" end
    elseif info and (info.itemID ~= 0 or info.stackCount ~= 0) then
        return nil, "empty slot not confirmed"
    end
    return true
end

local function Containers(indices, requireSlots)
    local map,bound = {},{}
    for _, bag in ipairs(indices) do
        local slots = C_Container and O.Call(C_Container.GetContainerNumSlots, bag)
        if not O.Integer(slots, 0, 1000) or (requireSlots and slots == 0) or (bag == 0 and slots == 0) then
            return nil, "bag " .. bag .. ": slot count unavailable"
        end
        for slot=1,slots do
            local read, reason = ReadSlot(map, bag, slot,bound)
            if not read then return nil, "bag " .. bag .. ", slot " .. slot .. ": " .. reason end
        end
    end
    return map,nil,bound
end

function O.ReadInventory()
    if not C_Container or type(C_Container.GetContainerNumSlots) ~= "function" or
        type(C_Container.GetContainerItemInfo) ~= "function" then return nil, "container API unavailable" end
    local map, reason,bound = Containers(BagIndices(), false)
    if not map then return nil, reason end
    local equipped={}
    if type(GetInventoryItemID) == "function" and type(GetInventoryItemCount) == "function" then
        local bags = O.Integer(NUM_TOTAL_EQUIPPED_BAG_SLOTS, 0, 10) and NUM_TOTAL_EQUIPPED_BAG_SLOTS or 4
        -- Slot zero is the legacy ammo selector, not an additional owned
        -- stack. Its ammo is already counted in bags, and some clients reject it.
        for slot=1,19+bags do
            local ok, id = pcall(GetInventoryItemID, "player", slot)
            if not ok or O.Secret(id) then return nil, "equipment slot " .. slot .. ": item ID unavailable" end
            if id ~= nil and id ~= 0 then
                local count = O.Call(GetInventoryItemCount, "player", slot)
                if not O.Integer(count, 1) or not Add(map, id, count) then
                    return nil, "equipment slot " .. slot .. ": item ID or stack count pending"
                end
                equipped[id]=true
            end
        end
    end
    return map,nil,{equipped=equipped,bound=bound}
end

function O.CanReadBank()
    local kind = Enum and Enum.BankType and Enum.BankType.Character
    if C_Bank and type(C_Bank.CanViewBank) == "function" and O.Integer(kind, 0, 20) then
        return O.Call(C_Bank.CanViewBank, kind) == true
    end
    return O.bankOpen == true
end

function O.ReadBank()
    if not O.CanReadBank() then return nil, nil, "bank is not accessible" end
    local bags = Enum and Enum.BagIndex or {}
    local kind = Enum and Enum.BankType and Enum.BankType.Character
    if O.Integer(bags.CharacterBankTab_1, 0, 100) then
        if not C_Bank or not O.Integer(kind, 0, 20) then return nil, nil, "bank API unavailable" end
        local ids = O.Call(C_Bank.FetchPurchasedBankTabIDs, kind)
        local count = O.Call(C_Bank.FetchNumPurchasedBankTabs, kind)
        if not O.Table(ids) or not O.Integer(count, 0, 50) or #ids ~= count then
            return nil, nil, "purchased bank-tab list still loading"
        end
        if O.current and O.Integer(O.current.bankTabs) and count < O.current.bankTabs then
            return nil, nil, "purchased bank-tab list is incomplete"
        end
        local allowed, indices, seen = {}, {}, {}
        for name, id in pairs(bags) do
            if O.Text(name) and name:match("^CharacterBankTab_%d+$") and O.Integer(id, 0, 100) then allowed[id] = true end
        end
        for _, id in ipairs(ids) do
            if not O.Integer(id, 0, 100) or not allowed[id] or seen[id] then
                return nil, nil, "invalid or duplicate personal bank tab"
            end
            seen[id], indices[#indices+1] = true, id
        end
        local map, reason,bound = Containers(indices, true)
        return map, count, reason,bound
    end
    -- Older enum layouts, if a client exposes one. Never guess -1: Forever
    -- uses that value for its keyring, not a personal-bank container.
    local bankID = bags.Bank or BANK_CONTAINER
    if not O.Integer(bankID, -100, 100) or bankID == bags.Keyring then return nil, nil, "personal-bank layout unavailable" end
    local count = O.Integer(NUM_BANKBAGSLOTS, 0, 20) and NUM_BANKBAGSLOTS or 7
    local carried = O.Integer(NUM_BAG_SLOTS, 0, 10) and NUM_BAG_SLOTS or 4
    local indices = { bankID }
    for i=1,count do
        local id = bags["BankBag_" .. i] or (carried+i)
        local slots = O.Call(C_Container.GetContainerNumSlots, id)
        if O.Integer(slots, 1, 1000) then indices[#indices+1] = id end
    end
    local map, reason,bound = Containers(indices, true)
    return map, #indices, reason,bound
end

local function Store(record, key, value)
    record[key] = value
    record[key .. "Known"] = true
    record[key .. "At"] = O.Now()
    record[key .. "Revision"] = (O.Integer(record[key .. "Revision"]) and record[key .. "Revision"] or 0) + 1
end

local function ReadMoney(record)
    local amount,reason
    if O.Call(IsPlayerInWorld)==false then reason="gold balance pending until player enters world"
    else amount=O.Call(GetMoney) end
    if not O.Integer(amount,0,O.MAX_MONEY) then
        if record.moneyNeedsRefresh~=true then
            record.moneyRevision=(O.Integer(record.moneyRevision) and record.moneyRevision or 0)+1
        end
        record.moneyNeedsRefresh=true
        O.moneyDirty,O.moneyError=true,reason or "gold balance unavailable"
        return false
    end
    Store(record,"money",amount)
    record.moneyNeedsRefresh=false
    O.moneyDirty,O.moneyError=false,nil
    return true
end

function O.InitializeMoney()
    if O.db.moneyCaptureVersion==1 then return end
    -- Older releases could save a teardown-time zero over a real balance.
    -- Keep the record, but ask for one live refresh of those ambiguous zeros.
    for _,record in pairs(O.db.characters) do
        if O.Table(record) and O.MoneyKnown(record) and record.money==0 then
            record.moneyNeedsRefresh=true
            record.moneyRevision=(O.Integer(record.moneyRevision) and record.moneyRevision or 0)+1
        end
    end
    O.db.moneyCaptureVersion=1
end

function O.ScanMoney()
    if not O.db or O.loggingOut then return false end
    local record=O.EnsureCharacter()
    if not record then O.moneyDirty,O.moneyError=true,O.identityError or "character identity unavailable";return false end
    local ready=ReadMoney(record)
    O.Changed()
    return ready
end

function O.Scan()
    if scanning or not O.db or O.loggingOut then return false end
    if O.Call(IsPlayerInWorld)==false then
        O.inventoryError="waiting for player to enter world"
        return false
    end
    scanning = true
    local record = O.EnsureCharacter()
    if not record then O.inventoryError = O.identityError or "character identity unavailable"; scanning = false; return false end
    O.RefreshProfile(record)
    ReadMoney(record)
    local inventory, inventoryError,ownership = O.ReadInventory()
    local bank, tabs,bankBound
    O.bankError = nil
    if O.CanReadBank() then
        bank, tabs, O.bankError,bankBound = O.ReadBank()
        -- A transfer must never combine a new bag snapshot with an old bank
        -- snapshot while one half of the operation is still loading. An
        -- unscanned/excluded bank cannot duplicate bag items, so it must not
        -- prevent a readable bag snapshot from being recorded on its own.
        if not inventory then
            if bank then O.bankError = "waiting for a matching inventory snapshot" end
            bank = nil
        elseif not bank and record.bankKnown and not record.bankNeedsRefresh then
            inventory = nil
            inventoryError = "waiting for a matching bank snapshot"
        end
        if not bank then O.bankDirty = true end
    end
    O.inventoryError = inventoryError
    if inventory then
        Store(record, "inventory", inventory)
        record.equipped,record.inventoryBound=ownership.equipped,ownership.bound
        O.inventoryDirty = false
    else
        O.inventoryDirty = true
    end
    if bank then
        Store(record, "bank", bank)
        record.bankBound=bankBound
        record.bankTabs = tabs
        record.bankNeedsRefresh = false
        O.bankDirty = false
    end
    O.Changed()
    scanning = false
    if O.RefreshTooltip and ((GameTooltip and O.Call(GameTooltip.IsShown, GameTooltip) == true)
        or (ItemRefTooltip and O.Call(ItemRefTooltip.IsShown, ItemRefTooltip) == true)) then
        O.RefreshTooltip()
    end
    return inventory ~= nil
end

function O.IsOwnedBag(id)
    if not O.Integer(id, -100, 100) then return false end
    for _, bag in ipairs(BagIndices()) do if bag == id then return true end end
    local bags = Enum and Enum.BagIndex or {}
    for name, bank in pairs(bags) do
        if O.Text(name) and (name:match("^CharacterBankTab_%d+$") or name:match("^BankBag_%d+$") or name == "Bank") and bank == id then return true end
    end
    return id == BANK_CONTAINER
end
