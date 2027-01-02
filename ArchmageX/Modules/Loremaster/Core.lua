local ADDON, _AMX = ...; local L = _AMX and _AMX.Module and _AMX.Module("Loremaster") or _AMX
L.title = "Loremaster"
L.version = "0.1.18"

function L.Public(v) return not (issecretvalue and issecretvalue(v)) end
function L.Table(v) return L.Public(v) and type(v) == "table" end
function L.Text(v) return L.Public(v) and type(v) == "string" end
function L.Number(v) return L.Public(v) and type(v) == "number" and v == v and v > -math.huge and v < math.huge end
function L.Integer(v, lo, hi)
    return L.Number(v) and math.floor(v) == v and (not lo or v >= lo) and (not hi or v <= hi)
end

function L.Read(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, a, b, c = pcall(fn, ...)
    if ok and L.Public(a) then return a, b, c end
end

function L.Say(msg)
    if DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage("|cffe82127Loremaster:|r " .. tostring(msg or ""))
    end
end

local FILTERS = { all = true, not_acquired = true, active = true, completed = true }
local OPTION_KEYS = { showProfession = true, showEpic = true, showForever = true, showT0Upgrade = true, allLevelRanges = true }

-- Classic outdoor & capital city uiMapIDs (verified for WoW Forever 1.60.1).
L.ZONE_MAP_IDS = {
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
    return L.ZONE_MAP_IDS[key]
end

local function ExtractZoneCoords(text)
    if type(text) ~= "string" or text == "" then return nil end
    -- Try "NPC · Zone (xx.x, yy.y)" or "NPC - Zone (xx.x, yy.y)" first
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
    -- Handle "Zone · Subzone (x, y)" in dungeon entrance strings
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

function L.ParseLocation(giverText, dungeon, questName)
    local npc, zone, x, y, mapID = ExtractZoneCoords(giverText)
    local isEntrance = false
    if not mapID and dungeon then
        isEntrance = true
        local ent = dungeon.entrance or ""
        local _, ez, ex, ey, em = ExtractZoneCoords(ent)
        if em then
            zone, x, y, mapID = ez, ex, ey, em
        elseif ent:lower():find("blackrock mountain", 1, true)
            or (type(giverText) == "string" and giverText:lower():find("blackrock", 1, true)) then
            zone, x, y, mapID = "Burning Steppes", 29.4, 38.3, 1428
        end
        if mapID then
            npc = (dungeon.name or "Dungeon") .. " Entrance"
        end
    end
    if not mapID then return nil end
    local label = npc and npc ~= "" and npc or zone
    if questName and questName ~= "" then
        label = label .. " (" .. questName .. ")"
    end
    return {
        npc = npc,
        zone = zone,
        x = x,
        y = y,
        mapID = mapID,
        title = label,
        questName = questName,
        isEntrance = isEntrance,
        wayCommand = string.format("/way %s %.1f %.1f %s", zone, x, y, label),
    }
end

function L.NavigateLocation(loc, forcePopup)
    if not L.Table(loc) or not L.Number(loc.x) or not L.Number(loc.y) or not L.Text(loc.zone) then
        return false
    end
    if forcePopup == true then
        if L.ShowWaypointPopup then L.ShowWaypointPopup(loc) end
        return true
    end

    local tomtomSet, nativeSet, mapOpened = false, false, false
    local nx, ny = loc.x / 100, loc.y / 100

    -- 1. TomTom waypoint (if TomTom is installed)
    if _G.TomTom and type(_G.TomTom.AddWaypoint) == "function" and L.Integer(loc.mapID, 1) then
        local ok = pcall(_G.TomTom.AddWaypoint, _G.TomTom, loc.mapID, nx, ny, {
            title = loc.title,
            persistent = false,
            minimap = true,
            world = true,
            crazy = true,
            from = "Loremaster",
        })
        if ok then tomtomSet = true end
    end

    -- 2. Native Blizzard user waypoint pin (when supported on map)
    if C_Map and type(C_Map.SetUserWaypoint) == "function"
        and UiMapPoint and type(UiMapPoint.CreateFromCoordinates) == "function"
        and L.Integer(loc.mapID, 1) then
        local canPin = true
        if type(C_Map.CanSetUserWaypointOnMap) == "function" then
            canPin = L.Read(C_Map.CanSetUserWaypointOnMap, loc.mapID) == true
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
    local inCombat = type(InCombatLockdown) == "function" and (L.Read(InCombatLockdown) == true)
    if not inCombat and L.Integer(loc.mapID, 1) then
        local apiCalled = false
        if C_Map and type(C_Map.OpenWorldMap) == "function" then
            if pcall(C_Map.OpenWorldMap, loc.mapID) then apiCalled = true end
        elseif type(OpenWorldMap) == "function" then
            if pcall(OpenWorldMap, loc.mapID) then apiCalled = true end
        end
        if WorldMapFrame then
            local shown = WorldMapFrame.IsShown and L.Read(WorldMapFrame.IsShown, WorldMapFrame) == true
            if not shown then
                if type(ShowUIPanel) == "function" then
                    pcall(ShowUIPanel, WorldMapFrame)
                elseif type(ToggleWorldMap) == "function" then
                    pcall(ToggleWorldMap)
                end
                shown = WorldMapFrame.IsShown and L.Read(WorldMapFrame.IsShown, WorldMapFrame) == true
            end
            if type(WorldMapFrame.SetMapID) == "function" then
                local curId = type(WorldMapFrame.GetMapID) == "function" and L.Read(WorldMapFrame.GetMapID, WorldMapFrame) or nil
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
        L.Say(string.format("Opened map & set TomTom waypoint: %s (%.1f, %.1f) - %s", loc.zone, loc.x, loc.y, loc.title))
    elseif tomtomSet then
        L.Say(string.format("TomTom waypoint set: %s (%.1f, %.1f) - %s", loc.zone, loc.x, loc.y, loc.title))
    elseif mapOpened then
        L.Say(string.format("Opened map: %s (%.1f, %.1f) - %s", loc.zone, loc.x, loc.y, loc.title))
    end

    -- In combat (map blocked) or if neither map nor TomTom could act, show copyable /way popup
    if inCombat or (not mapOpened and not tomtomSet and not nativeSet) then
        if L.ShowWaypointPopup then L.ShowWaypointPopup(loc) end
    end
    return true
end

local function LoadSettings()
    if not L.Table(LoremasterDB) then LoremasterDB = {} end
    local db = LoremasterDB
    if not L.Number(db.x) then db.x = 0 end
    if not L.Number(db.y) then db.y = 0 end
    if not L.Text(db.filter) or not FILTERS[db.filter] then db.filter = "all" end
    if not L.Text(db.search) then db.search = "" end
    if type(db.showProfession) ~= "boolean" then db.showProfession = false end
    if type(db.showEpic) ~= "boolean" then db.showEpic = false end
    if type(db.showForever) ~= "boolean" then db.showForever = true end
    if type(db.showT0Upgrade) ~= "boolean" then db.showT0Upgrade = true end
    if type(db.allLevelRanges) ~= "boolean" then db.allLevelRanges = true end
    if db.foreverDefaultV2 ~= true then
        db.showForever = true
        db.foreverDefaultV2 = true
    end
    if not L.Table(db.expanded) then db.expanded = {} end
    if not L.Table(db.prereqToggle) then db.prereqToggle = {} end
    if not L.Table(db.rngLocked) then db.rngLocked = {} end
    L.db = db
end

local function PlayerFaction()
    if type(UnitFactionGroup) == "function" then
        local faction = L.Read(UnitFactionGroup, "player")
        if faction == "Alliance" or faction == "Horde" then return faction end
    end
    return "Alliance"
end

local function PlayerClass()
    if type(UnitClass) == "function" then
        local ok, _, token = pcall(UnitClass, "player")
        if ok and L.Text(token) and token ~= "" then return token:upper() end
    end
    return ""
end

local function PlayerLevel()
    if type(UnitLevel) == "function" then
        local lv = L.Read(UnitLevel, "player")
        if L.Integer(lv, 1, 100) then return lv end
    end
    return 60
end

local function MatchesFaction(specFaction, playerFaction)
    if not specFaction or specFaction == "both" then return true end
    return specFaction == playerFaction
end

local function MatchesClass(specClass, playerClass)
    if not specClass then return true end
    if not playerClass or playerClass == "" then return true end
    if type(specClass) == "string" then
        return specClass:upper() == playerClass
    elseif type(specClass) == "table" then
        for _, tok in ipairs(specClass) do
            if type(tok) == "string" and tok:upper() == playerClass then return true end
        end
        return false
    end
    return true
end

local function CollectTrackedIDs()
    local ids = {}
    local function push(id)
        if L.Integer(id, 1) then ids[id] = true end
    end
    for _, dungeon in ipairs(L.DUNGEONS or {}) do
        for _, q in ipairs(dungeon.quests or {}) do
            push(q.id)
            if type(q.altIds) == "table" then
                for _, aid in ipairs(q.altIds) do push(aid) end
            end
            if type(q.rngVariants) == "table" then
                for _, rv in ipairs(q.rngVariants) do
                    push(rv.id)
                    if type(rv.altIds) == "table" then
                        for _, aid in ipairs(rv.altIds) do push(aid) end
                    end
                end
            end
            for _, pr in ipairs(q.prereqs or {}) do
                push(pr.id)
                if type(pr.altIds) == "table" then
                    for _, aid in ipairs(pr.altIds) do push(aid) end
                end
            end
        end
    end
    return ids
end

local function ReadQuestProgress(qid, logIndex)
    local isComplete = false
    if C_QuestLog and type(C_QuestLog.IsComplete) == "function" then
        isComplete = L.Read(C_QuestLog.IsComplete, qid) == true
    end
    if not isComplete and logIndex and type(GetQuestLogTitle) == "function" then
        local ok, _, _, _, _, _, comp = pcall(GetQuestLogTitle, logIndex)
        if ok and L.Public(comp) and (comp == 1 or comp == true) then
            isComplete = true
        end
    end

    local fulfilled, required = 0, 0
    local hasProgress = isComplete
    local allFinished = true
    local objCount = 0
    local lines = {}

    if C_QuestLog and type(C_QuestLog.GetQuestObjectives) == "function" then
        local objs = L.Read(C_QuestLog.GetQuestObjectives, qid)
        if L.Table(objs) and #objs > 0 then
            for _, obj in ipairs(objs) do
                if L.Table(obj) then
                    objCount = objCount + 1
                    local f = L.Number(obj.numFulfilled) and obj.numFulfilled or 0
                    local r = L.Number(obj.numRequired) and obj.numRequired or 0
                    local fin = obj.finished == true or (r > 0 and f >= r)
                    if f > 0 or fin then hasProgress = true end
                    if not fin then allFinished = false end
                    if r > 0 then
                        fulfilled = fulfilled + math.min(f, r)
                        required = required + r
                    end
                    if L.Text(obj.text) and obj.text ~= "" then
                        lines[#lines + 1] = obj.text
                    end
                end
            end
        else
            allFinished = isComplete
        end
    elseif logIndex and type(GetNumQuestLeaderBoards) == "function" and type(GetQuestLogLeaderBoard) == "function" then
        local num = L.Read(GetNumQuestLeaderBoards, logIndex)
        if L.Integer(num, 1, 50) then
            for j = 1, num do
                local ok, text, _, fin = pcall(GetQuestLogLeaderBoard, j, logIndex)
                if ok and L.Text(text) then
                    objCount = objCount + 1
                    lines[#lines + 1] = text
                    local a, b = text:match("(%d+)%s*/%s*(%d+)")
                    local f, r = tonumber(a) or 0, tonumber(b) or 0
                    local done = (L.Public(fin) and fin == true) or (r > 0 and f >= r)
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
        local total = L.Read(C_QuestLog.GetNumQuestLogEntries)
        if L.Integer(total, 1, 500) then
            for i = 1, total do
                local info = L.Read(C_QuestLog.GetInfo, i)
                if L.Table(info) and L.Integer(info.questID, 1) and not info.isHeader then
                    activeSet[info.questID] = true
                    logIndexMap[info.questID] = i
                end
            end
        end
    end

    local tracked = CollectTrackedIDs()
    for qid in pairs(tracked) do
        if type(isCompleted) == "function" and L.Read(isCompleted, qid) == true then
            doneSet[qid] = true
        end
        if not doneSet[qid] and not activeSet[qid] and type(isOnQuest) == "function" and L.Read(isOnQuest, qid) == true then
            activeSet[qid] = true
        end
        if activeSet[qid] and not doneSet[qid] then
            progressMap[qid] = ReadQuestProgress(qid, logIndexMap[qid])
        end
    end

    return { done = doneSet, active = activeSet, progress = progressMap, logIndex = logIndexMap }
end

local function ClassifyQuest(qid, altIds, scan)
    local function checkOne(id)
        if not L.Integer(id, 1) then return nil, nil, nil, nil end
        if scan.done[id] then return "completed", nil, nil, nil end
        if scan.active[id] then
            local prog = scan.progress[id]
            local logIdx = scan.logIndex and scan.logIndex[id] or nil
            if prog and prog.isComplete then
                return "done", prog, id, logIdx
            end
            if prog and prog.hasProgress then
                return "in_progress", prog, id, logIdx
            end
            return "on_quest", prog, id, logIdx
        end
        return nil, nil, nil, nil
    end

    local st, prog, matchedId, logIdx = checkOne(qid)
    if st then return st, prog, matchedId, logIdx end
    if type(altIds) == "table" then
        for _, aid in ipairs(altIds) do
            st, prog, matchedId, logIdx = checkOne(aid)
            if st then return st, prog, matchedId, logIdx end
        end
    end
    return "not_acquired", nil, nil, nil
end

local function QuestMatchesSearch(dungeon, qEv, needle)
    if not needle or needle == "" then return true end
    local function hit(s)
        return type(s) == "string" and s:lower():find(needle, 1, true) ~= nil
    end
    if hit(dungeon.name) or hit(dungeon.zone) or hit(qEv.name) or hit(qEv.wing)
        or hit(qEv.giver) or hit(qEv.note) or hit(qEv.profession) or hit(qEv.rngLockedLabel) then
        return true
    end
    if type(qEv.rngVariants) == "table" then
        for _, rv in ipairs(qEv.rngVariants) do
            if hit(rv.label) or hit(rv.name) or hit(rv.giver) or hit(rv.note) then return true end
        end
    end
    for _, pr in ipairs(qEv.prereqs or {}) do
        if hit(pr.name) or hit(pr.giver) or hit(pr.note) then return true end
    end
    return false
end

local function QuestMatchesStatus(qEv, filter)
    if filter == "all" then return true end
    if filter == "completed" then return qEv.status == "completed" end
    if filter == "active" then
        return qEv.status == "on_quest" or qEv.status == "in_progress" or qEv.status == "done" or qEv.hasActivePrereq == true
    end
    if filter == "not_acquired" then
        return qEv.status == "not_acquired"
    end
    return true
end

function L.GetDungeonLevelDifficulty(minLevel, maxLevel, playerLevel)
    if not L.Integer(minLevel, 1) or not L.Integer(maxLevel, 1) or not L.Integer(playerLevel, 1) then
        return "yellow"
    end
    if playerLevel <= minLevel then return "red" end
    if playerLevel > maxLevel then return "grey" end
    local mid = math.floor(minLevel + (maxLevel - minLevel) * 0.65 + 0.5)
    if playerLevel <= mid then return "yellow" end
    return "green"
end

function L.EvaluateAll()
    if not L.db then LoadSettings() end
    local faction = PlayerFaction()
    local classToken = PlayerClass()
    local level = PlayerLevel()
    local scan = ScanQuests()

    local showProf = L.db.showProfession == true
    local showEpic = L.db.showEpic == true
    local showForever = L.db.showForever == true
    local showT0 = L.db.showT0Upgrade ~= false
    local allLevels = (L.db.allLevelRanges ~= false)
    local filter = L.db.filter or "all"
    local needle = (L.db.search or ""):lower():match("^%s*(.-)%s*$") or ""

    local dungeonsOut = {}
    local sumDone, sumReady, sumInProg, sumOnQuest, sumNotAcq, sumTotal = 0, 0, 0, 0, 0, 0
    local filterCounts = { all = 0, not_acquired = 0, active = 0, completed = 0 }

    for _, d in ipairs(L.DUNGEONS or {}) do
        local isForever = d.group == "forever"
        local isT0 = d.group == "t0_upgrade"
        local levelAllowed = allLevels or not L.Integer(d.maxLevel, 1) or d.maxLevel >= level
        if (not isForever or showForever) and (not isT0 or showT0) and levelAllowed
            and MatchesFaction(d.faction, faction) and MatchesClass(d.class, classToken) then
            local allEligible = {}
            local visibleQuests = {}
            local dDone, dReady, dInProg, dOnQuest, dNotAcq = 0, 0, 0, 0, 0
            local dHasActivePrereq = false

            -- Pre-pass: detect & persist RNG quest variants once acquired or completed
            local groupLocks = {}
            if L.Table(L.db.rngLocked) then
                for gk, gv in pairs(L.db.rngLocked) do
                    if L.Text(gv) and gv ~= "" then groupLocks[gk] = gv end
                end
            end
            for _, q in ipairs(d.quests or {}) do
                if q.rngLockGroup and type(q.rngVariants) == "table"
                    and MatchesFaction(q.faction, faction) and MatchesClass(q.class, classToken) then
                    for _, rv in ipairs(q.rngVariants) do
                        local rvSt = ClassifyQuest(rv.id, rv.altIds, scan)
                        if rvSt ~= "not_acquired" then
                            groupLocks[q.rngLockGroup] = rv.key
                            if L.Table(L.db.rngLocked) then
                                L.db.rngLocked[q.rngLockGroup] = rv.key
                            end
                            break
                        end
                    end
                end
            end

            for _, q in ipairs(d.quests or {}) do
                local cat = q.category or "general"
                local catAllowed = (cat == "general")
                    or (cat == "profession" and showProf)
                    or (cat == "epic" and showEpic)
                if catAllowed and MatchesFaction(q.faction, faction) and MatchesClass(q.class, classToken) then
                    local qId, qAltIds = q.id, q.altIds
                    local qName, qGiver, qNote = q.name, q.giver, q.note
                    local rngPending, rngLocked, rngLockedKey, rngLockedLabel = false, false, nil, nil
                    if q.rngLockGroup and type(q.rngVariants) == "table" and #q.rngVariants > 0 then
                        local lockedKey = groupLocks[q.rngLockGroup]
                        local wantKey = lockedKey or q.rngDefaultKey
                        local chosen = q.rngVariants[1]
                        for _, rv in ipairs(q.rngVariants) do
                            if rv.key == wantKey then chosen = rv; break end
                        end
                        qId = chosen.id
                        qAltIds = chosen.altIds
                        qName = chosen.name or q.name
                        qGiver = chosen.giver or q.giver
                        if lockedKey then
                            rngLocked = true
                            rngLockedKey = lockedKey
                            rngLockedLabel = chosen.label
                            qNote = chosen.note or q.note
                        else
                            rngPending = true
                            qNote = q.rngPendingNote or chosen.note or q.note
                        end
                    end

                    local mainStatus, mainProg, mainActiveId, mainLogIndex = ClassifyQuest(qId, qAltIds, scan)
                    local prereqsEv = {}
                    local highestActiveOrDone = 0
                    for idx, pr in ipairs(q.prereqs or {}) do
                        if MatchesFaction(pr.faction, faction) and MatchesClass(pr.class, classToken) then
                            local prStatus, prProg = ClassifyQuest(pr.id, pr.altIds, scan)
                            prereqsEv[#prereqsEv + 1] = {
                                id = pr.id,
                                index = #prereqsEv + 1,
                                name = pr.name,
                                minLevel = pr.minLevel,
                                levelReady = level >= (pr.minLevel or 0),
                                giver = pr.giver,
                                note = pr.note,
                                optional = pr.optional == true,
                                status = prStatus,
                                progress = prProg,
                                inferred = false,
                            }
                            if prStatus ~= "not_acquired" then
                                highestActiveOrDone = #prereqsEv
                            end
                        end
                    end

                    -- Implicit completion / skipped-breadcrumb inference for earlier prerequisites
                    local prereqDone, prereqTotal = 0, 0
                    local nextPrereq = nil
                    local hasActivePrereq = false
                    for idx, pr in ipairs(prereqsEv) do
                        if pr.status == "not_acquired" and (mainStatus ~= "not_acquired" or idx < highestActiveOrDone) then
                            if pr.optional then
                                pr.status = "skipped"
                            else
                                pr.status = "completed"
                                pr.inferred = true
                            end
                        end
                        if pr.status == "on_quest" or pr.status == "in_progress" or pr.status == "done" then
                            hasActivePrereq = true
                        end
                        if not pr.optional then
                            prereqTotal = prereqTotal + 1
                            if pr.status == "completed" then
                                prereqDone = prereqDone + 1
                            elseif not nextPrereq then
                                nextPrereq = pr
                            end
                        end
                    end

                    local prereqsMet = (mainStatus ~= "not_acquired") or (prereqDone >= prereqTotal)
                    local levelReady = level >= (q.minLevel or 0)

                    local qEv = {
                        id = qId,
                        stepNum = q.stepNum,
                        name = qName,
                        level = q.level,
                        minLevel = q.minLevel,
                        faction = q.faction or "both",
                        class = q.class,
                        category = cat,
                        profession = q.profession,
                        wing = q.wing,
                        halfInside = q.halfInside == true,
                        itemDrop = q.itemDrop == true,
                        forever = q.forever == true,
                        giver = qGiver,
                        note = qNote,
                        rngPending = rngPending,
                        rngLocked = rngLocked,
                        rngLockedKey = rngLockedKey,
                        rngLockedLabel = rngLockedLabel,
                        rngVariants = q.rngVariants,
                        status = mainStatus,
                        progress = mainProg,
                        activeQuestId = mainActiveId,
                        logIndex = mainLogIndex,
                        prereqs = prereqsEv,
                        prereqDone = prereqDone,
                        prereqTotal = prereqTotal,
                        prereqsMet = prereqsMet,
                        nextPrereq = nextPrereq,
                        hasActivePrereq = hasActivePrereq,
                        levelReady = levelReady,
                    }

                    allEligible[#allEligible + 1] = qEv
                    if mainStatus == "completed" then dDone = dDone + 1
                    elseif mainStatus == "done" then dReady = dReady + 1
                    elseif mainStatus == "in_progress" then dInProg = dInProg + 1
                    elseif mainStatus == "on_quest" then dOnQuest = dOnQuest + 1
                    else dNotAcq = dNotAcq + 1 end
                    if hasActivePrereq then dHasActivePrereq = true end

                    if not (isForever and d.pendingData) then
                        filterCounts.all = filterCounts.all + 1
                        if mainStatus == "completed" then filterCounts.completed = filterCounts.completed + 1 end
                        if mainStatus == "not_acquired" then filterCounts.not_acquired = filterCounts.not_acquired + 1 end
                        if mainStatus == "on_quest" or mainStatus == "in_progress" or mainStatus == "done" or hasActivePrereq then
                            filterCounts.active = filterCounts.active + 1
                        end
                    end

                    if QuestMatchesStatus(qEv, filter) and QuestMatchesSearch(d, qEv, needle) then
                        visibleQuests[#visibleQuests + 1] = qEv
                    end
                end
            end

            if not (isForever and d.pendingData) then
                sumDone = sumDone + dDone
                sumReady = sumReady + dReady
                sumInProg = sumInProg + dInProg
                sumOnQuest = sumOnQuest + dOnQuest
                sumNotAcq = sumNotAcq + dNotAcq
                sumTotal = sumTotal + #allEligible
            end

            local keepDungeon = false
            if isForever and d.pendingData then
                if needle == "" or d.name:lower():find(needle, 1, true) or (d.zone and d.zone:lower():find(needle, 1, true)) then
                    keepDungeon = (filter == "all")
                end
            elseif #allEligible > 0 and #visibleQuests > 0 then
                keepDungeon = true
            end

            if keepDungeon then
                local status
                if isForever and d.pendingData then
                    status = "pending"
                elseif dDone == #allEligible then
                    status = "completed"
                elseif dInProg > 0 or dReady > 0 or dDone > 0 then
                    status = "in_progress"
                elseif dOnQuest > 0 or dHasActivePrereq then
                    status = "on_quest"
                else
                    status = "not_acquired"
                end

                dungeonsOut[#dungeonsOut + 1] = {
                    id = d.id,
                    group = d.group or "classic",
                    name = d.name,
                    zone = d.zone,
                    entrance = d.entrance,
                    levelRange = d.levelRange,
                    minLevel = d.minLevel,
                    maxLevel = d.maxLevel,
                    levelDifficulty = L.GetDungeonLevelDifficulty(d.minLevel, d.maxLevel, level),
                    icon = d.icon,
                    iconItemID = d.iconItemID,
                    iconSpellID = d.iconSpellID,
                    wings = d.wings,
                    pendingData = d.pendingData == true,
                    pendingNote = d.pendingNote,
                    status = status,
                    done = dDone,
                    ready = dReady,
                    inProgress = dInProg,
                    onQuest = dOnQuest,
                    acquired = dOnQuest + dInProg + dReady,
                    notAcquired = dNotAcq,
                    total = #allEligible,
                    hasActivePrereq = dHasActivePrereq,
                    quests = visibleQuests,
                }
            end
        end
    end

    local report = {
        faction = faction,
        classToken = classToken,
        level = level,
        dungeons = dungeonsOut,
        filterCounts = filterCounts,
        summary = {
            totalDone = sumDone,
            totalReady = sumReady,
            totalInProgress = sumInProg,
            totalOnQuest = sumOnQuest,
            totalAcquired = sumReady + sumInProg + sumOnQuest,
            totalActive = sumReady + sumInProg + sumOnQuest,
            totalNotAcquired = sumNotAcq,
            totalQuests = sumTotal,
        },
    }
    L.lastReport = report
    return report
end

function L.IsPrereqsExpanded(questEv)
    if not questEv or not questEv.prereqs or #questEv.prereqs == 0 then return false end
    local override = L.db and L.db.prereqToggle and L.db.prereqToggle[questEv.id]
    if type(override) == "boolean" then return override end
    return questEv.status ~= "completed"
end

function L.TogglePrereqs(questId, currentlyExpanded)
    if not L.db or not L.Integer(questId, 1) then return end
    L.db.prereqToggle[questId] = not (currentlyExpanded == true)
    if L.RefreshUI then L.RefreshUI() end
end

function L.SetFilter(filter)
    if not L.db or not FILTERS[filter] then return end
    L.db.filter = filter
    if L.ResetScroll then L.ResetScroll() end
    if L.RefreshUI then L.RefreshUI() end
end

function L.SetSearch(text)
    if not L.db then return end
    L.db.search = L.Text(text) and text or ""
    if L.ResetScroll then L.ResetScroll() end
    if L.RefreshUI then L.RefreshUI() end
end

function L.SetOption(key, value)
    if not L.db or not OPTION_KEYS[key] then return end
    L.db[key] = value == true
    if L.ResetScroll then L.ResetScroll() end
    if L.RefreshUI then L.RefreshUI() end
end

function L.ToggleDungeon(id)
    if not L.db or not L.Text(id) then return end
    L.db.expanded[id] = not L.db.expanded[id]
    if L.RefreshUI then L.RefreshUI() end
end

function L.SetAllExpanded(flag)
    if not L.db then return end
    for _, d in ipairs(L.DUNGEONS or {}) do
        L.db.expanded[d.id] = flag == true
    end
    if L.RefreshUI then L.RefreshUI() end
end

local function ResolveQuestLogIndex(questId, cachedLogIndex)
    if not L.Integer(questId, 1) then return nil end
    if C_QuestLog and type(C_QuestLog.GetLogIndexForQuestID) == "function" then
        local idx = L.Read(C_QuestLog.GetLogIndexForQuestID, questId)
        if L.Integer(idx, 1) then return idx end
    end
    if C_QuestLog and type(C_QuestLog.GetNumQuestLogEntries) == "function" and type(C_QuestLog.GetInfo) == "function" then
        local total = L.Read(C_QuestLog.GetNumQuestLogEntries)
        if L.Integer(total, 1, 500) then
            for i = 1, total do
                local info = L.Read(C_QuestLog.GetInfo, i)
                if L.Table(info) and info.questID == questId and not info.isHeader then
                    return i
                end
            end
        end
    end
    if L.Integer(cachedLogIndex, 1) then return cachedLogIndex end
    return nil
end

function L.GetQuestShareState(questId, cachedLogIndex)
    if not L.Integer(questId, 1) then
        return false, "This quest cannot be shared.", nil
    end
    local logIndex = ResolveQuestLogIndex(questId, cachedLogIndex)

    local pushable = false
    if C_QuestLog and type(C_QuestLog.IsPushableQuest) == "function" then
        pushable = L.Read(C_QuestLog.IsPushableQuest, questId) == true
    elseif logIndex and type(GetQuestLogPushable) == "function" then
        local prevIdx = type(GetQuestLogSelection) == "function" and L.Read(GetQuestLogSelection) or nil
        if type(SelectQuestLogEntry) == "function" then
            pcall(SelectQuestLogEntry, logIndex)
        end
        local res = L.Read(GetQuestLogPushable)
        pushable = (res == true or res == 1)
        if prevIdx and prevIdx ~= 0 and prevIdx ~= logIndex and type(SelectQuestLogEntry) == "function" then
            pcall(SelectQuestLogEntry, prevIdx)
        end
    end

    if not pushable then
        return false, "This quest cannot be shared.", logIndex
    end

    local inGroup = (type(IsInGroup) == "function" and L.Read(IsInGroup) == true)
        or (type(IsInRaid) == "function" and L.Read(IsInRaid) == true)
    if not inGroup then
        return false, "Join a party or raid to share this quest.", logIndex
    end

    local inCombat = type(InCombatLockdown) == "function" and L.Read(InCombatLockdown) == true
    if inCombat then
        return false, "Cannot share quests while in combat.", logIndex
    end

    return true, nil, logIndex
end

function L.ShareQuest(questId, questName, cachedLogIndex)
    if not L.Integer(questId, 1) then return false, "Invalid quest." end
    local canShare, reason, logIndex = L.GetQuestShareState(questId, cachedLogIndex)
    if not canShare then
        return false, reason
    end
    if type(QuestLogPushQuest) ~= "function" then
        return false, "Quest sharing API is unavailable."
    end

    local prevSelectedId, prevSelectedIdx
    if C_QuestLog and type(C_QuestLog.GetSelectedQuest) == "function" then
        prevSelectedId = L.Read(C_QuestLog.GetSelectedQuest)
    elseif type(GetQuestLogSelection) == "function" then
        prevSelectedIdx = L.Read(GetQuestLogSelection)
    end

    if C_QuestLog and type(C_QuestLog.SetSelectedQuest) == "function" then
        pcall(C_QuestLog.SetSelectedQuest, questId)
    elseif logIndex and type(SelectQuestLogEntry) == "function" then
        pcall(SelectQuestLogEntry, logIndex)
    end

    local ok
    if L.Integer(logIndex, 1) then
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
        if L.Text(questName) and questName ~= "" then
            L.Say("Shared quest: " .. questName)
        end
        return true
    end
    return false, "Unable to share quest right now."
end

local refreshPending = false
local function QueueRefresh()
    if refreshPending or not L.db then return end
    if L.window and not L.window:IsShown() then return end
    refreshPending = true
    local function Run()
        refreshPending = false
        if L.RefreshUI then L.RefreshUI() end
    end
    if C_Timer and type(C_Timer.After) == "function" then C_Timer.After(0.15, Run) else Run() end
end

local function PrintStatus()
    local report = L.EvaluateAll()
    local s = report.summary
    local rem = math.max(0, s.totalQuests - s.totalDone)
    local scope = (L.db and L.db.showForever) and "dungeon" or "Classic dungeon"
    local acqStr = string.format("%d/%d acquired", s.totalActive, rem)
    if s.totalActive > 0 then
        if s.totalInProgress > 0 then
            acqStr = acqStr .. string.format(" - %d/%d in progress", s.totalInProgress, s.totalActive)
        end
        if s.totalReady > 0 then
            acqStr = acqStr .. string.format(" - |cff2cd878%d/%d done|r", s.totalReady, s.totalActive)
        end
    end
    L.Say(string.format("%s %s (Lv%d): %d/%d %s quests completed (%s).",
        report.faction, report.classToken ~= "" and report.classToken or "Hero", report.level,
        s.totalDone, s.totalQuests, scope, acqStr))
    for _, d in ipairs(report.dungeons) do
        if not d.pendingData then
            local col = d.status == "completed" and "|cff2cd878"
                or (d.status == "in_progress" and "|cfff5b82e"
                or (d.status == "on_quest" and "|cff4ca8ff" or "|cff9aa4b5"))
            L.Say(string.format("  %s (%s): %s%d/%d|r", d.name, d.levelRange, col, d.done, d.total))
        end
    end
end

function L.Command(msg)
    if not L.db then LoadSettings() end
    local cmd = (msg or ""):lower():match("^%s*(%S*)") or ""
    if cmd == "show" then
        if L.ShowWindow then L.ShowWindow() end
    elseif cmd == "hide" then
        if L.window then L.window:Hide() end
    elseif cmd == "reset" then
        L.db.x, L.db.y, L.db.filter, L.db.search = 0, 0, "all", ""
        L.db.showProfession, L.db.showEpic, L.db.showForever = false, false, false
        L.db.showT0Upgrade = true
        L.db.allLevelRanges = true
        L.db.prereqToggle = {}
        L.db.rngLocked = {}
        L.SetAllExpanded(false)
        if L.ResetScroll then L.ResetScroll() end
        if L.ResetPosition then L.ResetPosition() end
        if L.RefreshUI then L.RefreshUI() end
        L.Say("Window position and filters reset.")
    elseif cmd == "status" then
        PrintStatus()
    elseif cmd == "refresh" then
        L.EvaluateAll()
        if L.RefreshUI then L.RefreshUI() end
        L.Say("Dungeon quest status refreshed.")
    else
        if L.ToggleWindow then L.ToggleWindow() end
    end
end

SLASH_LOREMASTER1 = "/loremaster"
SLASH_LOREMASTER2 = "/lm"
SlashCmdList.LOREMASTER = function(msg) L.Command(msg) end

local function RegisterHub()
    if not ArchmageX or type(ArchmageX.Register) ~= "function" then return end
    ArchmageX:Register("Loremaster", {
        title = L.title,
        version = L.version,
        alias = "lm",
        core = true,
        cardAction = "open",
        icon = "Interface\\AddOns\\ArchmageX\\Modules\\Loremaster\\Icon",
        description = "Track Classic 1-60 dungeon quests, prerequisite lead-up chains, and live progress per character.",
        open = function() if L.ShowWindow then L.ShowWindow() end end,
        settings = function() if L.ToggleWindow then L.ToggleWindow() end end,
    })
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
for _, name in ipairs({
    "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "QUEST_LOG_UPDATE", "QUEST_TURNED_IN",
    "QUEST_ACCEPTED", "QUEST_REMOVED", "UNIT_QUEST_LOG_CHANGED", "PLAYER_LEVEL_UP",
    "GROUP_ROSTER_UPDATE", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
}) do
    pcall(events.RegisterEvent, events, name)
end
events:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" then
        if arg1 == ADDON then
            LoadSettings()
            RegisterHub()
            if L.SyncTheme then L.SyncTheme() end
        elseif arg1 == "ArchmageX" then
            RegisterHub()
            if L.SyncTheme then L.SyncTheme() end
        end
        return
    end
    if not L.db then LoadSettings() end
    if event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD" then
        RegisterHub()
        if L.SyncTheme then L.SyncTheme() end
        L.EvaluateAll()
    end
    QueueRefresh()
end)
