local ADDON, G = ...
G.title = "Gatekeeper"
G.version = "0.1.5"

function G.Public(v) return not (issecretvalue and issecretvalue(v)) end
function G.Table(v) return G.Public(v) and type(v) == "table" end
function G.Text(v) return G.Public(v) and type(v) == "string" end
function G.Number(v) return G.Public(v) and type(v) == "number" and v == v and v > -math.huge and v < math.huge end
function G.Integer(v, lo, hi)
    return G.Number(v) and math.floor(v) == v and (not lo or v >= lo) and (not hi or v <= hi)
end

function G.Read(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, a, b, c = pcall(fn, ...)
    if ok and G.Public(a) then return a, b, c end
end

function G.Say(msg)
    if DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage("|cffe82127Gatekeeper:|r " .. tostring(msg or ""))
    end
end

local FILTERS = { all = true, core = true, upcoming = true, needed = true, attuned = true }

local function LoadSettings()
    if not G.Table(GatekeeperDB) then GatekeeperDB = {} end
    local db = GatekeeperDB
    if not G.Number(db.x) then db.x = 0 end
    if not G.Number(db.y) then db.y = 0 end
    if not G.Text(db.filter) or not FILTERS[db.filter] then db.filter = "all" end
    if not G.Table(db.expanded) then db.expanded = {} end
    if not G.Table(db.bankItems) then db.bankItems = {} end
    G.db = db
end

local function ItemCount(id, includeBank)
    if not G.Integer(id, 1) then return 0 end
    local fn = (C_Item and C_Item.GetItemCount) or GetItemCount
    local count = G.Read(fn, id, includeBank == true)
    return G.Number(count) and count or 0
end

local function CanViewBank()
    local kind = Enum and Enum.BankType and Enum.BankType.Character
    if C_Bank and type(C_Bank.CanViewBank) == "function" and G.Integer(kind, 0, 20) then
        return G.Read(C_Bank.CanViewBank, kind) == true
    end
    return G.bankOpen == true
end

local function ScanContainerList(indices, outMap, keyringBag)
    if not C_Container or type(C_Container.GetContainerNumSlots) ~= "function" then return true end
    local bagMap, keyringMap = outMap.bags, outMap.keyring
    for _, bag in ipairs(indices) do
        local slots = G.Read(C_Container.GetContainerNumSlots, bag)
        if not G.Integer(slots, 0, 1000) then return false end
        local dst = (keyringBag ~= nil and bag == keyringBag) and keyringMap or bagMap
        for slot = 1, slots do
            local id
            if type(C_Container.GetContainerItemID) == "function" then
                id = G.Read(C_Container.GetContainerItemID, bag, slot)
            end
            if not G.Integer(id, 1) and type(C_Container.GetContainerItemInfo) == "function" then
                local info = G.Read(C_Container.GetContainerItemInfo, bag, slot)
                if G.Table(info) and G.Integer(info.itemID, 1) then id = info.itemID end
            end
            if G.Integer(id, 1) and G.TRACKED_ITEMS[id] then
                local cnt = 1
                if type(C_Container.GetContainerItemInfo) == "function" then
                    local info = G.Read(C_Container.GetContainerItemInfo, bag, slot)
                    if G.Table(info) and G.Integer(info.stackCount, 1) then cnt = info.stackCount end
                end
                dst[id] = (dst[id] or 0) + cnt
            end
        end
    end
    return true
end

local function BankBagIndices()
    local bags = Enum and Enum.BagIndex or {}
    local kind = Enum and Enum.BankType and Enum.BankType.Character
    if G.Integer(bags.CharacterBankTab_1, 0, 100) and C_Bank and G.Integer(kind, 0, 20)
        and type(C_Bank.FetchPurchasedBankTabIDs) == "function" then
        local ids = G.Read(C_Bank.FetchPurchasedBankTabIDs, kind)
        local allowed, indices, seen = {}, {}, {}
        for name, id in pairs(bags) do
            if G.Text(name) and name:match("^CharacterBankTab_%d+$") and G.Integer(id, 0, 100) then allowed[id] = true end
        end
        if G.Table(ids) then
            for _, id in ipairs(ids) do
                if G.Integer(id, 0, 100) and allowed[id] and not seen[id] then
                    seen[id], indices[#indices + 1] = true, id
                end
            end
            return indices
        end
    end
    local bankID = bags.Bank or BANK_CONTAINER
    if not G.Integer(bankID, -100, 100) or bankID == bags.Keyring then return {} end
    local count = G.Integer(NUM_BANKBAGSLOTS, 0, 20) and NUM_BANKBAGSLOTS or 7
    local carried = G.Integer(NUM_BAG_SLOTS, 0, 10) and NUM_BAG_SLOTS or 4
    local indices = { bankID }
    for i = 1, count do
        local id = bags["BankBag_" .. i] or (carried + i)
        local slots = C_Container and G.Read(C_Container.GetContainerNumSlots, id)
        if G.Integer(slots, 1, 1000) then indices[#indices + 1] = id end
    end
    return indices
end

local function ScanInventory()
    local inv = { equipped = {}, bags = {}, keyring = {}, bank = {} }
    if type(GetInventoryItemID) == "function" then
        for slot = 1, 19 do
            local id = G.Read(GetInventoryItemID, "player", slot)
            if G.Integer(id, 1) and G.TRACKED_ITEMS[id] then
                inv.equipped[id] = true
            end
        end
    end
    local bagEnum = Enum and Enum.BagIndex or {}
    local carryIndices, seen = {}, {}
    local function pushCarry(id)
        if G.Integer(id, -100, 100) and not seen[id] then carryIndices[#carryIndices + 1] = id; seen[id] = true end
    end
    pushCarry(bagEnum.Backpack or 0)
    for i = 1, 4 do pushCarry(bagEnum["Bag_" .. i] or i) end
    if G.Integer(bagEnum.ReagentBag, 0, 100) then pushCarry(bagEnum.ReagentBag) end
    local keyringBag = G.Integer(bagEnum.Keyring, -100, 100) and bagEnum.Keyring or nil
    if keyringBag then pushCarry(keyringBag) end
    ScanContainerList(carryIndices, inv, keyringBag)

    for id in pairs(G.TRACKED_ITEMS) do
        local carried = ItemCount(id, false)
        local withBank = ItemCount(id, true)
        if carried > 0 and not inv.equipped[id] and not inv.keyring[id] and not inv.bags[id] then
            inv.bags[id] = carried
        end
        if withBank > carried then
            inv.bank[id] = withBank - carried
        end
    end

    if CanViewBank() then
        local bankTemp = { bags = {}, keyring = {} }
        local indices = BankBagIndices()
        if ScanContainerList(indices, bankTemp, nil) then
            if G.db and G.Table(G.db.bankItems) then
                for k in pairs(G.db.bankItems) do G.db.bankItems[k] = nil end
                for id, cnt in pairs(bankTemp.bags) do G.db.bankItems[id] = cnt end
            end
            for id, cnt in pairs(bankTemp.bags) do inv.bank[id] = cnt end
        end
    elseif G.db and G.Table(G.db.bankItems) then
        for id, cnt in pairs(G.db.bankItems) do
            if G.Integer(id, 1) and G.TRACKED_ITEMS[id] and G.Integer(cnt, 1) and not inv.bank[id] then
                inv.bank[id] = cnt
            end
        end
    end
    return inv
end

local function ScanQuests()
    local doneSet, activeSet = {}, {}
    local isCompleted = (C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted) or IsQuestFlaggedCompleted
    local isOnQuest = C_QuestLog and C_QuestLog.IsOnQuest
    local function CheckQuest(id)
        if not G.Integer(id, 1) then return end
        if type(isCompleted) == "function" and G.Read(isCompleted, id) == true then
            doneSet[id] = true
        end
        if not doneSet[id] and type(isOnQuest) == "function" and G.Read(isOnQuest, id) == true then
            activeSet[id] = true
        end
    end
    if C_QuestLog and type(C_QuestLog.GetNumQuestLogEntries) == "function" and type(C_QuestLog.GetInfo) == "function" then
        local total = G.Read(C_QuestLog.GetNumQuestLogEntries)
        if G.Integer(total, 1, 500) then
            for i = 1, total do
                local info = G.Read(C_QuestLog.GetInfo, i)
                if G.Table(info) and G.Integer(info.questID, 1) and not info.isHeader then
                    activeSet[info.questID] = true
                end
            end
        end
    end
    for _, entry in ipairs(G.ENTRIES) do
        for _, list in pairs(entry.finalQuests or {}) do
            for _, qid in ipairs(list) do CheckQuest(qid) end
        end
        for _, list in pairs(entry.steps or {}) do
            for _, step in ipairs(list) do
                for _, qid in ipairs(step.quests or {}) do CheckQuest(qid) end
            end
        end
    end
    return doneSet, activeSet
end

local function PlayerFaction()
    if type(UnitFactionGroup) == "function" then
        local faction = G.Read(UnitFactionGroup, "player")
        if faction == "Alliance" or faction == "Horde" then return faction end
    end
    return "Alliance"
end

local function OwnedAny(inv, id)
    if not G.Integer(id, 1) then return false end
    return inv.equipped[id] == true
        or (inv.keyring[id] or 0) > 0
        or (inv.bags[id] or 0) > 0
        or (inv.bank[id] or 0) > 0
end

local function EvaluateStepRaw(step, inv, doneSet, activeSet)
    if step.quests and #step.quests > 0 then
        local total = #step.quests
        local matchedDone, activeIndex = 0, nil
        if step.ordered then
            local highestDone = 0
            for idx, qid in ipairs(step.quests) do
                if doneSet[qid] then highestDone = idx
                elseif activeSet[qid] and not activeIndex then activeIndex = idx end
            end
            matchedDone = highestDone
            if activeIndex and activeIndex - 1 > matchedDone then matchedDone = activeIndex - 1 end
        else
            for idx, qid in ipairs(step.quests) do
                if doneSet[qid] then matchedDone = matchedDone + 1
                elseif activeSet[qid] then activeIndex = idx end
            end
        end
        local isDone = step.requireAll and (matchedDone >= total) or (not step.requireAll and matchedDone > 0)
        local isActive = (not isDone) and (activeIndex ~= nil or (step.requireAll and matchedDone > 0))
        return isDone, isActive, matchedDone, step.requireAll and total or 1
    elseif step.itemID then
        local has = OwnedAny(inv, step.itemID)
        return has, false, has and 1 or 0, 1
    end
    return false, false, 0, 1
end

local function ItemLocation(inv, id)
    if not G.Integer(id, 1) then return "missing" end
    if inv.equipped[id] then return "equipped" end
    if (inv.keyring[id] or 0) > 0 then return "keyring" end
    if (inv.bags[id] or 0) > 0 then return "bags" end
    if (inv.bank[id] or 0) > 0 then return "bank" end
    return "missing"
end

local function EvaluateEntry(entry, faction, inv, doneSet, activeSet)
    local rawSteps = (entry.steps and (entry.steps[faction] or entry.steps.both)) or {}
    local finals = (entry.finalQuests and (entry.finalQuests[faction] or entry.finalQuests.both)) or {}
    local questDone = false
    for _, qid in ipairs(finals) do
        if doneSet[qid] then questDone = true; break end
    end
    local itemState = ItemLocation(inv, entry.itemID)
    local hasItem = itemState ~= "missing"
    local attuned = hasItem or questDone

    local evaluated = {}
    local highestDone = 0
    for i, step in ipairs(rawSteps) do
        local isDone, isActive, subDone, subTotal = EvaluateStepRaw(step, inv, doneSet, activeSet)
        evaluated[i] = {
            index = i,
            name = step.name,
            giver = step.giver,
            note = step.note,
            optional = step.optional == true,
            requireAll = step.requireAll == true,
            subDone = subDone,
            subTotal = subTotal,
            rawDone = isDone,
            rawActive = isActive,
        }
        if isDone then highestDone = i
        elseif isActive and i - 1 > highestDone then highestDone = i - 1 end
    end

    local nextSet, stepsDone, anyActive = false, 0, false
    for i, ev in ipairs(evaluated) do
        if attuned or i <= highestDone or ev.rawDone then
            ev.state = "done"
            ev.subDone = ev.subTotal
            stepsDone = stepsDone + 1
        elseif ev.rawActive then
            ev.state = "active"
            anyActive = true
        elseif not nextSet then
            ev.state = "next"
            nextSet = true
        else
            ev.state = "pending"
        end
    end

    local status = attuned and "attuned" or ((stepsDone > 0 or anyActive) and "progress" or "not_attuned")
    local warning
    if attuned and itemState == "bank" then
        warning = entry.mustCarry and "In Bank — carry in bags to enter!" or "Stored in Bank (not carried)"
    elseif attuned and entry.itemID and not hasItem and questDone then
        warning = entry.mustCarry and "Quest complete — item not in bags" or "Quest completed"
    end

    local subtitle
    if warning then
        subtitle = warning
    elseif attuned then
        if itemState == "equipped" then subtitle = "Equipped on character"
        elseif itemState == "keyring" then subtitle = "Key stored in Keyring"
        elseif itemState == "bags" then subtitle = entry.mustCarry and "Carried in bags · Ready for raid" or "Carried in bags"
        else subtitle = "Attunement quest completed" end
    else
        local focus
        for _, ev in ipairs(evaluated) do
            if ev.state == "active" then focus = ev; break end
        end
        if not focus then
            for _, ev in ipairs(evaluated) do
                if ev.state == "next" then focus = ev; break end
            end
        end
        if focus then
            local prefix = focus.state == "active" and "Active: " or (#evaluated > 1 and ("Step " .. focus.index .. "/" .. #evaluated .. ": ") or "")
            local subSuffix = (focus.requireAll and focus.subTotal > 1) and (" (" .. focus.subDone .. "/" .. focus.subTotal .. ")") or ""
            subtitle = prefix .. focus.name .. subSuffix
        else
            subtitle = "Not started"
        end
    end

    return {
        id = entry.id,
        group = entry.group,
        place = entry.place,
        title = entry.title,
        kind = entry.kind,
        meta = entry.meta,
        icon = entry.icon,
        itemID = entry.itemID,
        mustCarry = entry.mustCarry == true,
        status = status,
        attuned = attuned,
        itemState = itemState,
        warning = warning,
        subtitle = subtitle,
        stepsDone = stepsDone,
        stepsTotal = #evaluated,
        steps = evaluated,
    }
end

function G.EvaluateAll()
    if not G.db then LoadSettings() end
    local faction = PlayerFaction()
    local inv = ScanInventory()
    local doneSet, activeSet = ScanQuests()
    local results = {}
    local coreDone, coreTotal, upDone, upTotal = 0, 0, 0, 0
    for _, entry in ipairs(G.ENTRIES) do
        local ev = EvaluateEntry(entry, faction, inv, doneSet, activeSet)
        results[#results + 1] = ev
        if ev.group == "upcoming" then
            upTotal = upTotal + 1
            if ev.attuned then upDone = upDone + 1 end
        else
            coreTotal = coreTotal + 1
            if ev.attuned then coreDone = coreDone + 1 end
        end
    end
    local report = {
        faction = faction,
        entries = results,
        summary = {
            coreDone = coreDone,
            coreTotal = coreTotal,
            upDone = upDone,
            upTotal = upTotal,
            totalDone = coreDone + upDone,
            totalAll = coreTotal + upTotal,
        },
    }
    G.lastReport = report
    return report
end

local refreshPending = false
local function QueueRefresh()
    if refreshPending or not G.db then return end
    if G.window and not G.window:IsShown() then return end
    refreshPending = true
    local function Run()
        refreshPending = false
        if G.RefreshUI then G.RefreshUI() end
    end
    if C_Timer and type(C_Timer.After) == "function" then C_Timer.After(0.15, Run) else Run() end
end

function G.SetFilter(filter)
    if not G.db or not FILTERS[filter] then return end
    G.db.filter = filter
    if G.RefreshUI then G.RefreshUI() end
end

function G.ToggleExpanded(id)
    if not G.db or type(id) ~= "string" then return end
    G.db.expanded[id] = not G.db.expanded[id]
    if G.RefreshUI then G.RefreshUI() end
end

function G.SetAllExpanded(flag)
    if not G.db then return end
    for _, entry in ipairs(G.ENTRIES) do
        G.db.expanded[entry.id] = flag == true
    end
    if G.RefreshUI then G.RefreshUI() end
end

local function PrintStatus()
    local report = G.EvaluateAll()
    local s = report.summary
    G.Say(string.format("%s: %d/%d core keys & attunements, %d/%d upcoming raid quests.",
        report.faction, s.coreDone, s.coreTotal, s.upDone, s.upTotal))
    for _, ev in ipairs(report.entries) do
        local tag = ev.attuned and "|cff2cd878ATTUNED|r"
            or (ev.status == "progress" and string.format("|cfff5b82e%d/%d|r", ev.stepsDone, ev.stepsTotal)
            or "|cffe83b45NOT ATTUNED|r")
        G.Say("  " .. ev.place .. " (" .. ev.title .. "): " .. tag .. " - " .. ev.subtitle)
    end
end

function G.Command(msg)
    if not G.db then LoadSettings() end
    local cmd = (msg or ""):lower():match("^%s*(%S*)") or ""
    if cmd == "show" then
        if G.ShowWindow then G.ShowWindow() end
    elseif cmd == "hide" then
        if G.window then G.window:Hide() end
    elseif cmd == "reset" then
        G.db.x, G.db.y, G.db.filter = 0, 0, "all"
        G.SetAllExpanded(false)
        if G.ResetPosition then G.ResetPosition() end
        if G.RefreshUI then G.RefreshUI() end
        G.Say("Window position and filters reset.")
    elseif cmd == "status" then
        PrintStatus()
    elseif cmd == "refresh" then
        G.EvaluateAll()
        if G.RefreshUI then G.RefreshUI() end
        G.Say("Attunement status refreshed.")
    else
        if G.ToggleWindow then G.ToggleWindow() end
    end
end

SLASH_GATEKEEPER1 = "/gatekeeper"
SLASH_GATEKEEPER2 = "/gk"
SLASH_GATEKEEPER3 = "/attune"
SlashCmdList.GATEKEEPER = function(msg) G.Command(msg) end

local function RegisterHub()
    if not ArchmageX or type(ArchmageX.Register) ~= "function" then return end
    ArchmageX:Register(ADDON, {
        title = G.title,
        version = G.version,
        alias = "gk",
        core = true,
        icon = "Interface\\AddOns\\Gatekeeper\\Icon",
        description = "Track WoW Forever dungeon keys and raid attunements per character.",
        open = function() if G.ShowWindow then G.ShowWindow() end end,
        settings = function() if G.ToggleWindow then G.ToggleWindow() end end,
    })
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
for _, name in ipairs({
    "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "QUEST_LOG_UPDATE", "QUEST_TURNED_IN",
    "QUEST_ACCEPTED", "QUEST_REMOVED", "BAG_UPDATE_DELAYED", "PLAYER_EQUIPMENT_CHANGED",
    "BANKFRAME_OPENED", "BANKFRAME_CLOSED", "PLAYERBANKSLOTS_CHANGED",
}) do
    pcall(events.RegisterEvent, events, name)
end
events:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" then
        if arg1 == ADDON then
            LoadSettings()
            RegisterHub()
            if G.SyncTheme then G.SyncTheme() end
        elseif arg1 == "ArchmageX" then
            RegisterHub()
            if G.SyncTheme then G.SyncTheme() end
        end
        return
    end
    if not G.db then LoadSettings() end
    if event == "BANKFRAME_OPENED" then
        G.bankOpen = true
        G.EvaluateAll()
    elseif event == "BANKFRAME_CLOSED" then
        G.bankOpen = false
    elseif event == "PLAYERBANKSLOTS_CHANGED" then
        if CanViewBank() then G.EvaluateAll() end
    elseif event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD" then
        RegisterHub()
        if G.SyncTheme then G.SyncTheme() end
        G.EvaluateAll()
    end
    QueueRefresh()
end)
