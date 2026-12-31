local ADDON, _AMX = ...; local G = _AMX and _AMX.Module and _AMX.Module("Gatekeeper") or _AMX
G.title = "Gatekeeper"
G.version = "0.1.11"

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

-- Classic outdoor & capital city uiMapIDs (verified for WoW Forever 1.60.1).
G.ZONE_MAP_IDS = {
    ["durotar"] = 1411,
    ["mulgore"] = 1412,
    ["the barrens"] = 1413,
    ["barrens"] = 1413,
    ["alterac mountains"] = 1416,
    ["arathi highlands"] = 1417,
    ["badlands"] = 1418,
    ["blasted lands"] = 1419,
    ["tirisfal glades"] = 1420,
    ["silverpine forest"] = 1421,
    ["western plaguelands"] = 1422,
    ["eastern plaguelands"] = 1423,
    ["hillsbrad foothills"] = 1424,
    ["the hinterlands"] = 1425,
    ["hinterlands"] = 1425,
    ["dun morogh"] = 1426,
    ["searing gorge"] = 1427,
    ["burning steppes"] = 1428,
    ["elwynn forest"] = 1429,
    ["deadwind pass"] = 1430,
    ["duskwood"] = 1431,
    ["loch modan"] = 1432,
    ["redridge mountains"] = 1433,
    ["stranglethorn vale"] = 1434,
    ["swamp of sorrows"] = 1435,
    ["westfall"] = 1436,
    ["wetlands"] = 1437,
    ["teldrassil"] = 1438,
    ["darkshore"] = 1439,
    ["ashenvale"] = 1440,
    ["thousand needles"] = 1441,
    ["stonetalon mountains"] = 1442,
    ["desolace"] = 1443,
    ["feralas"] = 1444,
    ["dustwallow marsh"] = 1445,
    ["tanaris"] = 1446,
    ["azshara"] = 1447,
    ["felwood"] = 1448,
    ["un'goro crater"] = 1449,
    ["moonglade"] = 1450,
    ["silithus"] = 1451,
    ["winterspring"] = 1452,
    ["stormwind city"] = 1453,
    ["stormwind"] = 1453,
    ["orgrimmar"] = 1454,
    ["ironforge"] = 1455,
    ["thunder bluff"] = 1456,
    ["darnassus"] = 1457,
    ["undercity"] = 1458,
    ["shen'dralas"] = 2652,
    ["riverglades"] = 2548,
    ["mount hyjal"] = 2482,
    ["zephras isle"] = 2521,
}

local function Trim(s)
    return type(s) == "string" and (s:match("^%s*(.-)%s*$") or "") or ""
end

local function LookupZoneMapID(zoneName)
    local key = Trim(zoneName):lower()
    if key == "" then return nil end
    return G.ZONE_MAP_IDS[key]
end

local function ExtractZoneCoords(text)
    if type(text) ~= "string" or text == "" then return nil end
    -- Try "NPC · Zone (xx.x, yy.y)" or "NPC - Zone (xx.x, yy.y)"
    local left, right = text:match("^(.-)\194\183(.+)$")
    if not left or not right then
        left, right = text:match("^(.-)%s+%-%s+(.+)$")
    end
    local npc, tail
    if left and right then
        npc = Trim(left)
        tail = Trim(right)
    else
        tail = Trim(text)
    end
    local zoneRaw, xs, ys = tail:match("^([^(]+)%((%d+%.?%d*)%s*,%s*(%d+%.?%d*)%)")
    if not zoneRaw or not xs or not ys then return nil end
    local zone = Trim(zoneRaw)
    local x, y = tonumber(xs), tonumber(ys)
    if not x or not y or x < 0 or x > 100 or y < 0 or y > 100 then return nil end
    local mapID = LookupZoneMapID(zone)
    if not mapID and npc then
        mapID = LookupZoneMapID(npc)
        if mapID then
            zone = npc
            npc = nil
        end
    end
    if not mapID then return nil end
    return npc, zone, x, y, mapID
end

function G.ParseLocation(giverText, entry, stepName)
    local npc, zone, x, y, mapID = ExtractZoneCoords(giverText)
    local isEntrance = false
    if not mapID then
        local gl = type(giverText) == "string" and giverText:lower() or ""
        if gl:find("blackrock", 1, true) or gl:find("lbrs", 1, true) or gl:find("ubrs", 1, true) or gl:find("brd", 1, true) then
            isEntrance = true
            zone, x, y, mapID = "Burning Steppes", 29.4, 38.3, 1428
            npc = "Blackrock Mountain Entrance"
        elseif entry and type(entry.entrance) == "string" and entry.entrance ~= "" then
            isEntrance = true
            local _, ez, ex, ey, em = ExtractZoneCoords(entry.entrance)
            if em then
                zone, x, y, mapID = ez, ex, ey, em
                npc = (entry.place or "Dungeon") .. " Entrance"
            end
        end
    end
    if not mapID then return nil end
    local label = npc and npc ~= "" and npc or zone
    if stepName and stepName ~= "" then
        label = label .. " (" .. stepName .. ")"
    end
    return {
        npc = npc,
        zone = zone,
        x = x,
        y = y,
        mapID = mapID,
        title = label,
        stepName = stepName,
        isEntrance = isEntrance,
        wayCommand = string.format("/way %s %.1f %.1f %s", zone, x, y, label),
    }
end

function G.NavigateLocation(loc, forcePopup)
    if not G.Table(loc) or not G.Number(loc.x) or not G.Number(loc.y) or not G.Text(loc.zone) then
        return false
    end
    if forcePopup == true then
        if G.ShowWaypointPopup then G.ShowWaypointPopup(loc) end
        return true
    end

    local tomtomSet, nativeSet, mapOpened = false, false, false
    local nx, ny = loc.x / 100, loc.y / 100

    -- 1. TomTom waypoint (if TomTom is installed)
    if _G.TomTom and type(_G.TomTom.AddWaypoint) == "function" and G.Integer(loc.mapID, 1) then
        local ok = pcall(_G.TomTom.AddWaypoint, _G.TomTom, loc.mapID, nx, ny, {
            title = loc.title,
            persistent = false,
            minimap = true,
            world = true,
            crazy = true,
            from = "Gatekeeper",
        })
        if ok then tomtomSet = true end
    end

    -- 2. Native Blizzard user waypoint pin (when supported on map)
    if C_Map and type(C_Map.SetUserWaypoint) == "function"
        and UiMapPoint and type(UiMapPoint.CreateFromCoordinates) == "function"
        and G.Integer(loc.mapID, 1) then
        local canPin = true
        if type(C_Map.CanSetUserWaypointOnMap) == "function" then
            canPin = G.Read(C_Map.CanSetUserWaypointOnMap, loc.mapID) == true
        end
        if canPin then
            local okPt, pt = pcall(UiMapPoint.CreateFromCoordinates, loc.mapID, nx, ny)
            if okPt and pt then
                local okSet = pcall(C_Map.SetUserWaypoint, pt)
                if okSet then
                    nativeSet = true
                    if C_SuperTrack and type(C_SuperTrack.SetSuperTrackedUserWaypoint) == "function" then
                        pcall(C_SuperTrack.SetSuperTrackedUserWaypoint, true)
                    end
                end
            end
        end
    end

    -- 3. Open World Map directly to zone (strictly out of combat)
    local inCombat = type(InCombatLockdown) == "function" and (G.Read(InCombatLockdown) == true)
    if not inCombat and G.Integer(loc.mapID, 1) then
        local apiCalled = false
        if C_Map and type(C_Map.OpenWorldMap) == "function" then
            if pcall(C_Map.OpenWorldMap, loc.mapID) then apiCalled = true end
        elseif type(OpenWorldMap) == "function" then
            if pcall(OpenWorldMap, loc.mapID) then apiCalled = true end
        end
        if WorldMapFrame then
            local shown = WorldMapFrame.IsShown and G.Read(WorldMapFrame.IsShown, WorldMapFrame) == true
            if not shown then
                if type(ShowUIPanel) == "function" then
                    pcall(ShowUIPanel, WorldMapFrame)
                elseif type(ToggleWorldMap) == "function" then
                    pcall(ToggleWorldMap)
                end
                shown = WorldMapFrame.IsShown and G.Read(WorldMapFrame.IsShown, WorldMapFrame) == true
            end
            if type(WorldMapFrame.SetMapID) == "function" then
                local curId = type(WorldMapFrame.GetMapID) == "function" and G.Read(WorldMapFrame.GetMapID, WorldMapFrame) or nil
                if curId ~= loc.mapID then
                    pcall(WorldMapFrame.SetMapID, WorldMapFrame, loc.mapID)
                end
            end
            if shown then
                mapOpened = true
                if WorldMapFrame.Raise then pcall(WorldMapFrame.Raise, WorldMapFrame) end
            end
        elseif apiCalled then
            mapOpened = true
        end
    end

    if tomtomSet and mapOpened then
        G.Say(string.format("Opened map & set TomTom waypoint: %s (%.1f, %.1f) - %s", loc.zone, loc.x, loc.y, loc.title))
    elseif tomtomSet then
        G.Say(string.format("TomTom waypoint set: %s (%.1f, %.1f) - %s", loc.zone, loc.x, loc.y, loc.title))
    elseif mapOpened then
        G.Say(string.format("Opened map: %s (%.1f, %.1f) - %s", loc.zone, loc.x, loc.y, loc.title))
    end

    -- In combat (map blocked) or if neither map nor TomTom could act, show copyable /way popup
    if inCombat or (not mapOpened and not tomtomSet and not nativeSet) then
        if G.ShowWaypointPopup then G.ShowWaypointPopup(loc) end
    end
    return true
end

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

local function ReadQuestProgress(qid, logIndex)
    local isComplete = false
    if C_QuestLog and type(C_QuestLog.IsComplete) == "function" then
        isComplete = G.Read(C_QuestLog.IsComplete, qid) == true
    end
    if not isComplete and logIndex and type(GetQuestLogTitle) == "function" then
        local ok, _, _, _, _, _, comp = pcall(GetQuestLogTitle, logIndex)
        if ok and G.Public(comp) and (comp == 1 or comp == true) then
            isComplete = true
        end
    end

    local fulfilled, required = 0, 0
    local hasProgress = isComplete
    local allFinished = true
    local objCount = 0
    local lines = {}

    if C_QuestLog and type(C_QuestLog.GetQuestObjectives) == "function" then
        local objs = G.Read(C_QuestLog.GetQuestObjectives, qid)
        if G.Table(objs) and #objs > 0 then
            for _, obj in ipairs(objs) do
                if G.Table(obj) then
                    objCount = objCount + 1
                    local f = G.Number(obj.numFulfilled) and obj.numFulfilled or 0
                    local r = G.Number(obj.numRequired) and obj.numRequired or 0
                    local fin = obj.finished == true or (r > 0 and f >= r)
                    if f > 0 or fin then hasProgress = true end
                    if not fin then allFinished = false end
                    if r > 0 then
                        fulfilled = fulfilled + math.min(f, r)
                        required = required + r
                    end
                    if G.Text(obj.text) and obj.text ~= "" then
                        lines[#lines + 1] = obj.text
                    end
                end
            end
        else
            allFinished = isComplete
        end
    elseif logIndex and type(GetNumQuestLeaderBoards) == "function" and type(GetQuestLogLeaderBoard) == "function" then
        local num = G.Read(GetNumQuestLeaderBoards, logIndex)
        if G.Integer(num, 1, 50) then
            for j = 1, num do
                local ok, text, _, fin = pcall(GetQuestLogLeaderBoard, j, logIndex)
                if ok and G.Text(text) then
                    objCount = objCount + 1
                    lines[#lines + 1] = text
                    local a, b = text:match("(%d+)%s*/%s*(%d+)")
                    local f, r = tonumber(a) or 0, tonumber(b) or 0
                    local done = (G.Public(fin) and fin == true) or (r > 0 and f >= r)
                    if f > 0 or done then hasProgress = true end
                    if not done then allFinished = false end
                    if r > 0 then
                        fulfilled = fulfilled + math.min(f, r)
                        required = required + r
                    end
                end
            end
        else
            allFinished = isComplete
        end
    else
        allFinished = isComplete
    end

    if objCount > 0 and allFinished then
        isComplete = true
        hasProgress = true
    end
    if isComplete then
        hasProgress = true
    end

    local summaryText
    if isComplete then
        summaryText = "Ready to Turn In"
    elseif required > 0 and fulfilled > 0 then
        summaryText = string.format("%d/%d", fulfilled, required)
    elseif required > 0 then
        summaryText = string.format("0/%d", required)
    end

    return {
        isComplete = isComplete,
        hasProgress = hasProgress,
        fulfilled = fulfilled,
        required = required,
        summaryText = summaryText,
        lines = lines,
    }
end

local function ScanQuests()
    local doneSet, activeSet, logIndexMap, progressMap = {}, {}, {}, {}
    local isCompleted = (C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted) or IsQuestFlaggedCompleted
    local isOnQuest = C_QuestLog and C_QuestLog.IsOnQuest

    if C_QuestLog and type(C_QuestLog.GetNumQuestLogEntries) == "function" and type(C_QuestLog.GetInfo) == "function" then
        local total = G.Read(C_QuestLog.GetNumQuestLogEntries)
        if G.Integer(total, 1, 500) then
            for i = 1, total do
                local info = G.Read(C_QuestLog.GetInfo, i)
                if G.Table(info) and G.Integer(info.questID, 1) and not info.isHeader then
                    activeSet[info.questID] = true
                    logIndexMap[info.questID] = i
                end
            end
        end
    end

    local tracked = {}
    for _, entry in ipairs(G.ENTRIES) do
        for _, list in pairs(entry.finalQuests or {}) do
            for _, qid in ipairs(list) do if G.Integer(qid, 1) then tracked[qid] = true end end
        end
        for _, list in pairs(entry.steps or {}) do
            for _, step in ipairs(list) do
                for _, qid in ipairs(step.quests or {}) do if G.Integer(qid, 1) then tracked[qid] = true end end
            end
        end
    end

    for qid in pairs(tracked) do
        if type(isCompleted) == "function" and G.Read(isCompleted, qid) == true then
            doneSet[qid] = true
        end
        if not doneSet[qid] and not activeSet[qid] and type(isOnQuest) == "function" and G.Read(isOnQuest, qid) == true then
            activeSet[qid] = true
        end
        if activeSet[qid] and not doneSet[qid] then
            progressMap[qid] = ReadQuestProgress(qid, logIndexMap[qid])
        end
    end

    return { done = doneSet, active = activeSet, progress = progressMap, logIndex = logIndexMap }
end

local function PlayerFaction()
    if type(UnitFactionGroup) == "function" then
        local faction = G.Read(UnitFactionGroup, "player")
        if faction == "Alliance" or faction == "Horde" then return faction end
    end
    return "Alliance"
end

local function PlayerClass()
    if type(UnitClass) == "function" then
        local ok, _, token = pcall(UnitClass, "player")
        if ok and G.Text(token) and token ~= "" then return token:upper() end
    end
    return ""
end

local function PlayerLevel()
    if type(UnitLevel) == "function" then
        local lv = G.Read(UnitLevel, "player")
        if G.Integer(lv, 1, 100) then return lv end
    end
    return 60
end

local function OwnedAny(inv, id)
    if not G.Integer(id, 1) then return false end
    return inv.equipped[id] == true
        or (inv.keyring[id] or 0) > 0
        or (inv.bags[id] or 0) > 0
        or (inv.bank[id] or 0) > 0
end

local function EvaluateStepRaw(step, inv, scan)
    if step.quests and #step.quests > 0 then
        local total = #step.quests
        if not step.requireAll then
            for _, qid in ipairs(step.quests) do
                if scan.done[qid] then
                    return { rawState = "completed", subDone = 1, subTotal = 1 }
                end
            end
            for _, qid in ipairs(step.quests) do
                if scan.active[qid] then
                    local prog = scan.progress[qid]
                    local logIdx = scan.logIndex and scan.logIndex[qid] or nil
                    local st = "on_quest"
                    if prog and prog.isComplete then st = "done"
                    elseif prog and prog.hasProgress then st = "in_progress" end
                    return { rawState = st, subDone = 0, subTotal = 1, activeQuestId = qid, logIndex = logIdx, progress = prog }
                end
            end
            return { rawState = "not_acquired", subDone = 0, subTotal = 1 }
        elseif step.ordered then
            local highestDone, activeIdx, activeQid = 0, nil, nil
            for idx, qid in ipairs(step.quests) do
                if scan.done[qid] then highestDone = idx
                elseif scan.active[qid] and not activeIdx then activeIdx, activeQid = idx, qid end
            end
            local matchedDone = highestDone
            if activeIdx and activeIdx - 1 > matchedDone then matchedDone = activeIdx - 1 end
            if matchedDone >= total then
                return { rawState = "completed", subDone = total, subTotal = total }
            elseif activeQid then
                local prog = scan.progress[activeQid]
                local logIdx = scan.logIndex and scan.logIndex[activeQid] or nil
                local st
                if matchedDone == total - 1 and prog and prog.isComplete then
                    st = "done"
                elseif matchedDone > 0 or (prog and (prog.hasProgress or prog.isComplete)) then
                    st = "in_progress"
                else
                    st = "on_quest"
                end
                return { rawState = st, subDone = matchedDone, subTotal = total, activeQuestId = activeQid, logIndex = logIdx, progress = prog }
            elseif matchedDone > 0 then
                return { rawState = "in_progress", subDone = matchedDone, subTotal = total }
            end
            return { rawState = "not_acquired", subDone = 0, subTotal = total }
        else
            local matchedDone, readyCount, inProgCount = 0, 0, 0
            local activeIds, combinedLines = {}, {}
            for _, qid in ipairs(step.quests) do
                if scan.done[qid] then
                    matchedDone = matchedDone + 1
                elseif scan.active[qid] then
                    activeIds[#activeIds + 1] = qid
                    local p = scan.progress[qid]
                    if p then
                        if p.isComplete then readyCount = readyCount + 1
                        elseif p.hasProgress then inProgCount = inProgCount + 1 end
                        for _, ln in ipairs(p.lines or {}) do combinedLines[#combinedLines + 1] = ln end
                    end
                end
            end
            if matchedDone >= total then
                return { rawState = "completed", subDone = total, subTotal = total }
            elseif #activeIds > 0 then
                local primaryId = activeIds[1]
                local primaryLogIdx = scan.logIndex and scan.logIndex[primaryId] or nil
                local primaryProg = scan.progress[primaryId]
                local st, progOut
                if matchedDone + readyCount >= total then
                    st = "done"
                    progOut = {
                        isComplete = true,
                        hasProgress = true,
                        summaryText = "Ready to Turn In",
                        lines = combinedLines,
                    }
                elseif matchedDone > 0 or readyCount > 0 or inProgCount > 0 then
                    st = "in_progress"
                    progOut = {
                        isComplete = false,
                        hasProgress = true,
                        summaryText = string.format("%d/%d", matchedDone + readyCount, total),
                        lines = combinedLines,
                    }
                else
                    st = "on_quest"
                    progOut = primaryProg or { isComplete = false, hasProgress = false, summaryText = string.format("0/%d", total), lines = combinedLines }
                end
                return { rawState = st, subDone = matchedDone, subTotal = total, activeQuestId = primaryId, logIndex = primaryLogIdx, progress = progOut }
            elseif matchedDone > 0 then
                return { rawState = "in_progress", subDone = matchedDone, subTotal = total }
            end
            return { rawState = "not_acquired", subDone = 0, subTotal = total }
        end
    elseif step.itemID then
        local has = OwnedAny(inv, step.itemID)
        return { rawState = has and "completed" or "not_acquired", subDone = has and 1 or 0, subTotal = 1 }
    end
    return { rawState = "not_acquired", subDone = 0, subTotal = 1 }
end

local function ItemLocation(inv, id)
    if not G.Integer(id, 1) then return "missing" end
    if inv.equipped[id] then return "equipped" end
    if (inv.keyring[id] or 0) > 0 then return "keyring" end
    if (inv.bags[id] or 0) > 0 then return "bags" end
    if (inv.bank[id] or 0) > 0 then return "bank" end
    return "missing"
end

local function EvaluateEntry(entry, faction, level, inv, scan)
    local rawSteps = (entry.steps and (entry.steps[faction] or entry.steps.both)) or {}
    local finals = (entry.finalQuests and (entry.finalQuests[faction] or entry.finalQuests.both)) or {}
    local questDone = false
    for _, qid in ipairs(finals) do
        if scan.done[qid] then questDone = true; break end
    end
    local itemState = ItemLocation(inv, entry.itemID)
    local hasItem = itemState ~= "missing"
    local attuned = hasItem or questDone

    local evaluated = {}
    local highestReached = 0
    local hasQuestSteps = false
    for i, step in ipairs(rawSteps) do
        local raw = EvaluateStepRaw(step, inv, scan)
        local stepHasQuests = (step.quests and #step.quests > 0) == true
        if stepHasQuests then hasQuestSteps = true end
        evaluated[i] = {
            index = i,
            name = step.name,
            giver = step.giver,
            location = step.location,
            note = step.note,
            minLevel = step.minLevel,
            levelReady = level >= (step.minLevel or 0),
            optional = step.optional == true,
            requireAll = step.requireAll == true,
            hasQuests = stepHasQuests,
            subDone = raw.subDone,
            subTotal = raw.subTotal,
            rawState = raw.rawState,
            activeQuestId = raw.activeQuestId,
            logIndex = raw.logIndex,
            progress = raw.progress,
            inferred = false,
        }
        if raw.rawState == "completed" then
            highestReached = i
        elseif (raw.rawState == "on_quest" or raw.rawState == "in_progress" or raw.rawState == "done")
            and (i - 1) > highestReached then
            highestReached = i - 1
        end
    end

    local nextSet, stepsDone, anyActive = false, 0, false
    local eAcquired, eReady, eInProg, eOnQuest = 0, 0, 0, 0
    for i, ev in ipairs(evaluated) do
        if ev.rawState == "completed" then
            ev.state = "completed"
            ev.subDone = ev.subTotal
            stepsDone = stepsDone + 1
        elseif attuned or i <= highestReached then
            if ev.optional then
                ev.state = "skipped"
                stepsDone = stepsDone + 1
            else
                ev.state = "completed"
                ev.inferred = true
                ev.subDone = ev.subTotal
                stepsDone = stepsDone + 1
            end
        elseif ev.rawState == "done" or ev.rawState == "in_progress" or ev.rawState == "on_quest" then
            ev.state = ev.rawState
            anyActive = true
            if ev.activeQuestId then
                eAcquired = eAcquired + 1
                if ev.state == "done" then eReady = eReady + 1
                elseif ev.state == "in_progress" then eInProg = eInProg + 1
                else eOnQuest = eOnQuest + 1 end
            end
        elseif not nextSet then
            ev.state = "next"
            nextSet = true
        else
            ev.state = "pending"
        end
    end

    local status
    if attuned then
        status = "attuned"
    elseif stepsDone > 0 or eInProg > 0 or eReady > 0 or (anyActive and eOnQuest == 0) then
        status = "progress"
    elseif eOnQuest > 0 then
        status = "on_quest"
    else
        status = "not_attuned"
    end

    local warning
    if attuned and itemState == "bank" then
        warning = entry.mustCarry and "In Bank - carry in bags to enter!" or "Stored in Bank (not carried)"
    elseif attuned and entry.itemID and not hasItem and questDone then
        warning = entry.mustCarry and "Quest complete - item not in bags" or "Quest completed"
    end

    local subtitle
    if warning then
        subtitle = warning
    elseif attuned then
        if itemState == "equipped" then subtitle = "Equipped on character"
        elseif itemState == "keyring" then subtitle = "Key stored in Keyring"
        elseif itemState == "bags" then subtitle = entry.mustCarry and "Carried in bags - Ready for raid" or "Carried in bags"
        else subtitle = "Attunement quest completed" end
    else
        local focus
        for _, ev in ipairs(evaluated) do
            if ev.state == "done" or ev.state == "in_progress" or ev.state == "on_quest" then
                focus = ev; break
            end
        end
        if not focus then
            for _, ev in ipairs(evaluated) do
                if ev.state == "next" then focus = ev; break end
            end
        end

        local bits = { string.format("%d/%d Completed", stepsDone, #evaluated) }
        if hasQuestSteps then
            local remaining = math.max(0, #evaluated - stepsDone)
            local acqText = string.format("%d/%d Acquired", eAcquired, remaining)
            if eAcquired > 0 then
                if eInProg > 0 then
                    acqText = acqText .. string.format(" - %d/%d In Progress", eInProg, eAcquired)
                end
                if eReady > 0 then
                    acqText = acqText .. string.format(" - |cff2cd878%d/%d Done|r", eReady, eAcquired)
                end
            end
            bits[#bits + 1] = acqText
        end
        if focus then
            local subSuffix = ""
            if focus.requireAll and focus.subTotal > 1 then
                subSuffix = " (" .. focus.subDone .. "/" .. focus.subTotal .. ")"
            elseif focus.state == "in_progress" and focus.progress and focus.progress.summaryText then
                subSuffix = " (" .. focus.progress.summaryText .. ")"
            end
            if focus.state == "next" then
                bits[#bits + 1] = "Next: " .. focus.name .. subSuffix
                if focus.minLevel and focus.minLevel > 0 and not focus.levelReady then
                    bits[#bits + 1] = "|cffff5252Req Lv " .. focus.minLevel .. "|r"
                end
            else
                bits[#bits + 1] = focus.name .. subSuffix
            end
        end
        subtitle = table.concat(bits, " - ")
    end

    return {
        id = entry.id,
        group = entry.group,
        place = entry.place,
        title = entry.title,
        kind = entry.kind,
        meta = entry.meta,
        entrance = entry.entrance,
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
        acquired = eAcquired,
        ready = eReady,
        inProgress = eInProg,
        onQuest = eOnQuest,
        hasQuestSteps = hasQuestSteps,
        steps = evaluated,
    }
end

function G.EvaluateAll()
    if not G.db then LoadSettings() end
    local faction = PlayerFaction()
    local classToken = PlayerClass()
    local level = PlayerLevel()
    local inv = ScanInventory()
    local scan = ScanQuests()
    local results = {}
    local coreDone, coreTotal, upDone, upTotal = 0, 0, 0, 0
    local sumAcquired, sumReady, sumInProg, sumOnQuest = 0, 0, 0, 0
    local neededCount, attunedCount = 0, 0

    for _, entry in ipairs(G.ENTRIES) do
        local ev = EvaluateEntry(entry, faction, level, inv, scan)
        results[#results + 1] = ev
        if ev.group == "upcoming" then
            upTotal = upTotal + 1
            if ev.attuned then upDone = upDone + 1 end
        else
            coreTotal = coreTotal + 1
            if ev.attuned then coreDone = coreDone + 1 end
        end
        if ev.attuned then attunedCount = attunedCount + 1
        else neededCount = neededCount + 1 end
        sumAcquired = sumAcquired + (ev.acquired or 0)
        sumReady = sumReady + (ev.ready or 0)
        sumInProg = sumInProg + (ev.inProgress or 0)
        sumOnQuest = sumOnQuest + (ev.onQuest or 0)
    end

    local report = {
        faction = faction,
        classToken = classToken,
        level = level,
        entries = results,
        filterCounts = {
            all = #results,
            core = coreTotal,
            upcoming = upTotal,
            needed = neededCount,
            attuned = attunedCount,
        },
        summary = {
            coreDone = coreDone,
            coreTotal = coreTotal,
            upDone = upDone,
            upTotal = upTotal,
            totalDone = coreDone + upDone,
            totalAll = coreTotal + upTotal,
            totalAcquired = sumAcquired,
            totalReady = sumReady,
            totalInProgress = sumInProg,
            totalOnQuest = sumOnQuest,
        },
    }
    G.lastReport = report
    return report
end

local function ResolveQuestLogIndex(questId, cachedLogIndex)
    if not G.Integer(questId, 1) then return nil end
    if C_QuestLog and type(C_QuestLog.GetLogIndexForQuestID) == "function" then
        local idx = G.Read(C_QuestLog.GetLogIndexForQuestID, questId)
        if G.Integer(idx, 1) then return idx end
    end
    if C_QuestLog and type(C_QuestLog.GetNumQuestLogEntries) == "function" and type(C_QuestLog.GetInfo) == "function" then
        local total = G.Read(C_QuestLog.GetNumQuestLogEntries)
        if G.Integer(total, 1, 500) then
            for i = 1, total do
                local info = G.Read(C_QuestLog.GetInfo, i)
                if G.Table(info) and info.questID == questId and not info.isHeader then
                    return i
                end
            end
        end
    end
    if G.Integer(cachedLogIndex, 1) then return cachedLogIndex end
    return nil
end

function G.GetQuestShareState(questId, cachedLogIndex)
    if not G.Integer(questId, 1) then
        return false, "This quest cannot be shared.", nil
    end
    local logIndex = ResolveQuestLogIndex(questId, cachedLogIndex)

    local pushable = false
    if C_QuestLog and type(C_QuestLog.IsPushableQuest) == "function" then
        pushable = G.Read(C_QuestLog.IsPushableQuest, questId) == true
    elseif logIndex and type(GetQuestLogPushable) == "function" then
        local prevIdx = type(GetQuestLogSelection) == "function" and G.Read(GetQuestLogSelection) or nil
        if type(SelectQuestLogEntry) == "function" then
            pcall(SelectQuestLogEntry, logIndex)
        end
        local res = G.Read(GetQuestLogPushable)
        pushable = (res == true or res == 1)
        if prevIdx and prevIdx ~= 0 and prevIdx ~= logIndex and type(SelectQuestLogEntry) == "function" then
            pcall(SelectQuestLogEntry, prevIdx)
        end
    end

    if not pushable then
        return false, "This quest cannot be shared.", logIndex
    end

    local inGroup = (type(IsInGroup) == "function" and G.Read(IsInGroup) == true)
        or (type(IsInRaid) == "function" and G.Read(IsInRaid) == true)
    if not inGroup then
        return false, "Join a party or raid to share this quest.", logIndex
    end

    local inCombat = type(InCombatLockdown) == "function" and G.Read(InCombatLockdown) == true
    if inCombat then
        return false, "Cannot share quests while in combat.", logIndex
    end

    return true, nil, logIndex
end

function G.ShareQuest(questId, questName, cachedLogIndex)
    if not G.Integer(questId, 1) then return false, "Invalid quest." end
    local canShare, reason, logIndex = G.GetQuestShareState(questId, cachedLogIndex)
    if not canShare then
        return false, reason
    end
    if type(QuestLogPushQuest) ~= "function" then
        return false, "Quest sharing API is unavailable."
    end

    local prevSelectedId, prevSelectedIdx
    if C_QuestLog and type(C_QuestLog.GetSelectedQuest) == "function" then
        prevSelectedId = G.Read(C_QuestLog.GetSelectedQuest)
    elseif type(GetQuestLogSelection) == "function" then
        prevSelectedIdx = G.Read(GetQuestLogSelection)
    end

    if C_QuestLog and type(C_QuestLog.SetSelectedQuest) == "function" then
        pcall(C_QuestLog.SetSelectedQuest, questId)
    elseif logIndex and type(SelectQuestLogEntry) == "function" then
        pcall(SelectQuestLogEntry, logIndex)
    end

    local ok
    if G.Integer(logIndex, 1) then
        ok = pcall(QuestLogPushQuest, logIndex)
    else
        ok = pcall(QuestLogPushQuest)
    end

    if prevSelectedId and prevSelectedId ~= 0 and prevSelectedId ~= questId
        and C_QuestLog and type(C_QuestLog.SetSelectedQuest) == "function" then
        pcall(C_QuestLog.SetSelectedQuest, prevSelectedId)
    elseif prevSelectedIdx and prevSelectedIdx ~= 0 and prevSelectedIdx ~= logIndex
        and type(SelectQuestLogEntry) == "function" then
        pcall(SelectQuestLogEntry, prevSelectedIdx)
    end

    if ok then
        if type(PlaySound) == "function" and SOUNDKIT and SOUNDKIT.IG_QUEST_LOG_OPEN then
            pcall(PlaySound, SOUNDKIT.IG_QUEST_LOG_OPEN)
        end
        if G.Text(questName) and questName ~= "" then
            G.Say("Shared quest: " .. questName)
        end
        return true
    end
    return false, "Unable to share quest right now."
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
    if G.ResetScroll then G.ResetScroll() end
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
    local line = string.format("%s (Lv%d): %d/%d core keys & attunements - %d/%d upcoming raid quests",
        report.faction, report.level, s.coreDone, s.coreTotal, s.upDone, s.upTotal)
    if s.totalAcquired > 0 then
        line = line .. string.format(" - %d acquired", s.totalAcquired)
        if s.totalInProgress > 0 then
            line = line .. string.format(" - %d/%d in progress", s.totalInProgress, s.totalAcquired)
        end
        if s.totalReady > 0 then
            line = line .. string.format(" - |cff2cd878%d/%d done|r", s.totalReady, s.totalAcquired)
        end
    end
    G.Say(line .. ".")
    for _, ev in ipairs(report.entries) do
        local tag = ev.attuned and "|cff2cd878ATTUNED|r"
            or (ev.status == "progress" and string.format("|cfff5b82e%d/%d|r", ev.stepsDone, ev.stepsTotal)
            or (ev.status == "on_quest" and string.format("|cff4ca8ff%d/%d|r", ev.stepsDone, ev.stepsTotal)
            or "|cffe83b45NOT ATTUNED|r"))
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
        if G.ResetScroll then G.ResetScroll() end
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
    ArchmageX:Register("Gatekeeper", {
        title = G.title,
        version = G.version,
        alias = "gk",
        core = true,
        cardAction = "open",
        icon = "Interface\\AddOns\\ArchmageX\\Modules\\Gatekeeper\\Icon",
        description = "Track WoW Forever dungeon keys and raid attunements per character.",
        open = function() if G.ShowWindow then G.ShowWindow() end end,
        settings = function() if G.ToggleWindow then G.ToggleWindow() end end,
    })
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
for _, name in ipairs({
    "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "QUEST_LOG_UPDATE", "QUEST_TURNED_IN",
    "QUEST_ACCEPTED", "QUEST_REMOVED", "UNIT_QUEST_LOG_CHANGED", "PLAYER_LEVEL_UP",
    "GROUP_ROSTER_UPDATE", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
    "BAG_UPDATE_DELAYED", "PLAYER_EQUIPMENT_CHANGED",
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
