-- Max Rank Bars 0.1.2 for WoW: Forever 1.60.1.
-- Rank upgrades and optional learned-spell placement share cursor safety.
local ADDON_NAME = ...
local VERSION = "0.1.7"
local SLOT_LIMIT = 180 -- Player pages 1-15, including stance and extra bars.
local placementBars = { "MainActionBar", "MultiBarBottomLeft", "MultiBarBottomRight",
    "MultiBarRight", "MultiBarLeft", "MultiBar5", "MultiBar6", "MultiBar7" }
local db, ready
local pending, scheduled, running, bookDirty = false, false, false, true
local bookRevision = 0
local changingSlot, ownedCursorID, reportRequested
local families, spells, requested = {}, {}, {}
local learnQueue, seenLearned = {}, {}
local stats, warned = {}, {}
local Request, Process

local function Secret(value)
    return issecretvalue and issecretvalue(value) or false
end

local function Number(value)
    return not Secret(value) and type(value) == "number" and value == value and
        value > -math.huge and value < math.huge
end

local function Text(value)
    return not Secret(value) and type(value) == "string" and value ~= ""
end

local function True(value)
    return not Secret(value) and (value == true or value == 1)
end

local function Say(message)
    DEFAULT_CHAT_FRAME:AddMessage("|cffb7e3ffMax Rank Bars:|r " .. message)
end

local function Literal(value)
    return Text(value) and value:gsub("|", "||") or "unknown"
end

local function Warn(key, message)
    if not warned[key] then warned[key] = true; Say(message) end
end

local function Locked()
    if type(InCombatLockdown) ~= "function" then return true end
    local ok, value = pcall(InCombatLockdown)
    return not ok or Secret(value) or (value ~= false and value ~= nil)
end

local function PlayerBank()
    return Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or 0
end

local function Rank(subtext)
    if not Text(subtext) then return nil end
    -- "Rank 3", "Rang 3", etc. Exactly one number, with no locale-specific
    -- English word or spell-ID ordering assumption.
    local digits = subtext:match("^%D*(%d+)%D*$")
    local rank = digits and tonumber(digits)
    if Number(rank) and rank > 0 then return rank end
end

local function RequestData(id)
    if Number(id) and not requested[id] and C_Spell and type(C_Spell.RequestLoadSpellData) == "function" then
        requested[id] = true
        pcall(C_Spell.RequestLoadSpellData, id)
    end
end

local function Spell(id, fallback)
    if not Number(id) or id <= 0 then return nil end
    local ok, info = pcall(C_Spell.GetSpellInfo, id)
    local name = ok and not Secret(info) and type(info) == "table" and info.name or nil
    local rankOK, subtext = pcall(C_Spell.GetSpellSubtext, id)
    if not rankOK or Secret(subtext) then subtext = nil end
    if fallback then
        if not Text(name) then name = fallback.name end
        if not Text(subtext) and not Secret(fallback.subName) and type(fallback.subName) == "string" then
            subtext = fallback.subName
        end
    end
    if not Text(name) then RequestData(id) end
    local cached = true
    if type(C_Spell.IsSpellDataCached) == "function" then
        local cachedOK, value = pcall(C_Spell.IsSpellDataCached, id)
        cached = cachedOK and True(value)
        if cachedOK and not Secret(value) and value == false then RequestData(id) end
    end
    local rank = Rank(subtext)
    if Text(name) then
        return { id = id, name = name, rank = rank,
            placementReady = rank ~= nil or (cached and type(subtext) == "string") }
    end
end

local function Known(id)
    local fn = C_SpellBook and C_SpellBook.IsSpellKnown
    if type(fn) == "function" then
        local ok, known = pcall(fn, id, PlayerBank())
        return ok and True(known)
    end
    if type(IsPlayerSpell) == "function" then
        local ok, known = pcall(IsPlayerSpell, id)
        return ok and True(known)
    end
    return false
end

local function BuildBook()
    local revision = bookRevision
    local countOK, lineCount = pcall(C_SpellBook.GetNumSpellBookSkillLines)
    if not countOK or not Number(lineCount) or lineCount < 0 or lineCount > 1000 then return false end
    local nextFamilies, nextSpells = {}, {}
    local spellKind = Enum and Enum.SpellBookItemType and Enum.SpellBookItemType.Spell or 1
    local ranked, ambiguous = 0, 0
    for line = 1, lineCount do
        local lineOK, info = pcall(C_SpellBook.GetSpellBookSkillLineInfo, line)
        if not lineOK or Secret(info) or type(info) ~= "table" then return false end
        if lineOK and not Secret(info) and type(info) == "table" and
            not Secret(info.offSpecID) and not True(info.isGuild) and not info.offSpecID then
            local offset, count = info.itemIndexOffset, info.numSpellBookItems
            if not Number(offset) or not Number(count) or offset < 0 or count < 0 or offset + count > 10000 then
                return false
            end
            if Number(offset) and Number(count) and offset >= 0 and count >= 0 and offset + count <= 10000 then
                -- Hidden UI categories/ranks are still real book entries.
                for index = offset + 1, offset + count do
                    local itemOK, item = pcall(C_SpellBook.GetSpellBookItemInfo, index, PlayerBank())
                    if not itemOK or Secret(item) or type(item) ~= "table" then return false end
                    if itemOK and not Secret(item) and type(item) == "table" and
                        not Secret(item.itemType) and item.itemType == spellKind and
                        not Secret(item.isPassive) and not item.isPassive and
                        not Secret(item.isOffSpec) and not item.isOffSpec then
                        local id = item.spellID
                        if not Number(id) or id <= 0 then id = item.actionID end
                        if Number(id) and id > 0 and Known(id) then
                            local entry = Spell(id, item)
                            if entry then nextSpells[id] = entry end
                            if entry and entry.rank then
                                local family = nextFamilies[entry.name]
                                if not family then
                                    family = { highest = entry, ranks = {} }
                                    nextFamilies[entry.name] = family
                                    ranked = ranked + 1
                                end
                                local sameRank = family.ranks[entry.rank]
                                if sameRank and sameRank ~= id and not family.ambiguous then
                                    family.ambiguous = true
                                    ambiguous = ambiguous + 1
                                end
                                family.ranks[entry.rank] = id
                                if entry.rank > family.highest.rank then family.highest = entry end
                            end
                        end
                    end
                end
            end
        end
    end
    families, spells = nextFamilies, nextSpells
    stats.families, stats.ambiguous = ranked, ambiguous
    bookDirty = bookRevision ~= revision
    return true
end

local function Action(slot)
    local ok, kind, id = pcall(GetActionInfo, slot)
    if ok and not Secret(kind) and not Secret(id) then return kind, id, true end
end

local function SlotMatches(slot, old)
    local kind, id, readable = Action(slot)
    if old then return kind == "spell" and id == old.id end
    if not readable or kind ~= nil or id ~= nil then return false end
    local hasAction = C_ActionBar and C_ActionBar.HasAction or HasAction
    if type(hasAction) ~= "function" then return true end
    local ok, occupied = pcall(hasAction, slot)
    return ok and not Secret(occupied) and occupied == false
end

local function TemporaryBar()
    if not C_ActionBar then return false end
    for _, name in ipairs({ "HasVehicleActionBar", "HasOverrideActionBar", "HasTempShapeshiftActionBar", "IsPossessBarVisible" }) do
        local fn = C_ActionBar[name]
        if type(fn) == "function" then
            local ok, active = pcall(fn)
            if not ok or Secret(active) or active then return true end
        end
    end
    return false
end

local function VisibleSlot(bar, index)
    if Secret(bar) or not bar or type(bar.IsShown) ~= "function" then return end
    local ok, shown = pcall(bar.IsShown, bar)
    if not ok or not True(shown) then return end
    local count, buttons = bar.numButtonsShowable, bar.actionButtons
    if not Number(count) or index > count or Secret(buttons) or type(buttons) ~= "table" then return end
    local button = buttons[index]
    if Secret(button) or not button or type(button.GetAttribute) ~= "function" then return end
    local attributeOK, hidden = pcall(button.GetAttribute, button, "statehidden")
    if not attributeOK or Secret(hidden) or hidden then return end
    local slot = button.action
    if Number(slot) and slot >= 1 and slot <= SLOT_LIMIT and slot % 1 == 0 then return slot end
end

local function FirstEmptySlot()
    for _, barName in ipairs(placementBars) do
        local bar = _G[barName]
        -- Empty buttons can be visually hidden by the grid setting. Use the
        -- bar's configured button count and each button's real paged slot.
        for index = 1, 12 do
            local slot = VisibleSlot(bar, index)
            if slot and SlotMatches(slot) then return slot, bar, index end
        end
    end
end

local function AlreadyOnBar(entry)
    for slot = 1, SLOT_LIMIT do
        local kind, id = Action(slot)
        if kind == "spell" and Number(id) then
            if id == entry.id then return true end
            local other = spells[id] or Spell(id)
            if other and other.name == entry.name then return true end
        end
    end
    return false
end

local function Cursor()
    local ok, kind, a, bank, id = pcall(GetCursorInfo)
    if not ok or Secret(kind) then return "unknown" end
    if kind == nil then return nil end
    if kind ~= "spell" then return kind end
    if Number(id) and id > 0 then return kind, id end
    if Number(a) and not Secret(bank) then
        if bank == nil then return kind, a end
        local spellBank = bank == "spell" and PlayerBank() or bank
        if spellBank == PlayerBank() then
            local itemOK, item = pcall(C_SpellBook.GetSpellBookItemInfo, a, spellBank)
            if itemOK and not Secret(item) and type(item) == "table" then
                local spellID = item.spellID
                if not Number(spellID) then spellID = item.actionID end
                if Number(spellID) then return kind, spellID end
            end
        end
    end
    return kind
end

local function ReleaseOwnedCursor()
    if ownedCursorID and not Locked() then
        local kind, id = Cursor()
        if kind == "spell" and id == ownedCursorID then pcall(ClearCursor) end
        ownedCursorID = nil
    end
end

local function SetSpell(slot, old, highest, bar, index)
    if Locked() then return false, true, "waiting for combat to end" end
    if Cursor() ~= nil then return false, true, "waiting for an empty cursor" end
    if not SlotMatches(slot, old) then return false, true, "action changed during scan" end
    local pickup = C_Spell.PickupSpell or PickupSpell
    local pickupOK = pcall(pickup, highest.id)
    local cursorKind, cursorID = Cursor()
    if not pickupOK or cursorKind ~= "spell" or cursorID ~= highest.id then
        if cursorKind == "spell" and cursorID == highest.id then
            ownedCursorID = cursorID
            ReleaseOwnedCursor()
            cursorKind = Cursor()
        end
        -- An unfamiliar cursor payload might belong to the player/another
        -- addon. Preserve it, and never place an unverified spell.
        Warn("pickup:" .. slot .. ":" .. highest.id,
            "Could not verify picking up " .. Literal(highest.name) .. "; slot " .. slot .. " kept. /mrb debug for status.")
        return false, cursorKind ~= nil, "spell pickup unavailable"
    end
    ownedCursorID = highest.id
    if Locked() then return false, true, "waiting for combat to end" end
    if (not old and (not db.autoPlace or TemporaryBar() or VisibleSlot(bar, index) ~= slot or AlreadyOnBar(highest)))
        or not SlotMatches(slot, old) then
        ReleaseOwnedCursor()
        return false, true, "action changed during pickup"
    end
    cursorKind, cursorID = Cursor()
    if cursorKind ~= "spell" or cursorID ~= highest.id then
        ownedCursorID = nil
        return false, true, "cursor changed during pickup"
    end
    if Locked() then return false, true, "waiting for combat to end" end
    changingSlot = slot
    pcall(PlaceAction, slot)
    changingSlot = nil
    local newKind, newID = Action(slot)
    cursorKind, cursorID = Cursor()
    if cursorKind == "spell" and (cursorID == highest.id or (old and cursorID == old.id)) then
        ownedCursorID = cursorID
    else
        ownedCursorID = nil
    end
    ReleaseOwnedCursor()
    local blocked = Locked() or Cursor() ~= nil
    if newKind == "spell" and newID == highest.id then
        if old then
            Say(Literal(highest.name) .. ": Rank " .. old.rank .. " -> Rank " .. highest.rank ..
                " (slot " .. slot .. ").")
        else
            Say("Placed " .. Literal(highest.name) .. " in empty slot " .. slot .. ".")
        end
        return true, blocked, blocked and "waiting for combat/cursor" or nil
    end
    Warn("place:" .. slot .. ":" .. highest.id,
        "Could not confirm " .. (old and "upgrading " or "placing ") .. Literal(highest.name) ..
        " in slot " .. slot .. ". /mrb debug for status.")
    return false, blocked, "placement not confirmed"
end

local function ProcessLearned()
    local retry, index = false, 1
    while db.autoPlace and index <= #learnQueue do
        if Locked() or Cursor() ~= nil or TemporaryBar() then break end
        local queued = learnQueue[index]
        local entry = spells[queued.id]
        if not entry and type(C_Spell.IsSpellPassive) == "function" and Known(queued.id) then
            -- Training multiple ranks in one burst can leave only the
            -- highest rank in the current book view. Recognize the rank-1
            -- learn, but place the verified active higher rank below.
            local ok, passive = pcall(C_Spell.IsSpellPassive, queued.id)
            local base = ok and not Secret(passive) and passive == false and Spell(queued.id)
            local family = base and families[base.name]
            if base and base.rank == 1 and family and not family.ambiguous then entry = base end
        end
        local defer = false
        if not entry or not entry.placementReady then
            -- The learn event can arrive ahead of the updated book and text.
            -- Give it a few passes; passive/unavailable IDs never get placed.
            queued.checks = queued.checks + 1
            if queued.checks < 5 then
                RequestData(queued.id)
                defer, retry = true, true
            end
        elseif (not entry.rank or entry.rank == 1) and not AlreadyOnBar(entry) then
            local family = families[entry.name]
            if not family or not family.ambiguous then
                local best = family and family.highest or entry
                local slot, bar, button = FirstEmptySlot()
                if slot then
                    local changed, _, reason = SetSpell(slot, nil, best, bar, button)
                    if changed then stats.placed = stats.placed + 1 end
                    if reason then stats.status = reason end
                    if not changed and Locked() then break end
                else
                    Say("No empty slot on the visible action bars for " .. Literal(entry.name) .. ".")
                end
            end
        end
        if defer then index = index + 1 else table.remove(learnQueue, index) end
    end
    return retry
end

local function HasWork()
    return db.enabled or (db.autoPlace and #learnQueue > 0) or ownedCursorID ~= nil
end

local function APIsAvailable()
    return C_SpellBook and type(C_SpellBook.GetNumSpellBookSkillLines) == "function" and
        type(C_SpellBook.GetSpellBookSkillLineInfo) == "function" and
        type(C_SpellBook.GetSpellBookItemInfo) == "function" and
        (type(C_SpellBook.IsSpellKnown) == "function" or type(IsPlayerSpell) == "function") and
        C_Spell and type(C_Spell.GetSpellInfo) == "function" and type(C_Spell.GetSpellSubtext) == "function" and
        (type(C_Spell.PickupSpell) == "function" or type(PickupSpell) == "function") and
        type(GetActionInfo) == "function" and type(GetCursorInfo) == "function" and
        type(PlaceAction) == "function" and type(ClearCursor) == "function" and
        type(InCombatLockdown) == "function" and C_Timer and type(C_Timer.After) == "function"
end

Process = function()
    scheduled = false
    if not ready or not HasWork() then pending, reportRequested = false, false; return end
    if Locked() then stats.status = "waiting for combat to end"; return end
    if not APIsAvailable() then
        stats.status = "required API unavailable"
        Warn("apis", "Required spellbook/action APIs are unavailable. This build targets Forever 1.60.1.")
        return
    end
    running = true
    ReleaseOwnedCursor()
    if Cursor() ~= nil then
        running = false; stats.status = "waiting for an empty cursor"; return
    end
    if bookDirty and not BuildBook() then
        running = false; stats.status = "waiting for spellbook data"; return
    end
    pending = bookDirty
    stats.changed, stats.spellButtons, stats.macros, stats.unresolved, stats.placed = 0, 0, 0, 0, 0
    stats.status = "up to date"
    for slot = 1, db.enabled and SLOT_LIMIT or 0 do
        if Locked() then pending = true; stats.status = "waiting for combat to end"; break end
        local kind, id = Action(slot)
        if kind == "macro" then
            stats.macros = stats.macros + 1
        elseif kind == "spell" and Number(id) and id > 0 then
            stats.spellButtons = stats.spellButtons + 1
            local old = spells[id] or Spell(id)
            local family = old and families[old.name]
            if old and old.rank and family and not family.ambiguous and old.rank < family.highest.rank then
                local changed, blocked, reason = SetSpell(slot, old, family.highest)
                if changed then stats.changed = stats.changed + 1 end
                if reason then stats.status = reason end
                if blocked then pending = true; break end
            elseif not old or not old.rank then
                stats.unresolved = stats.unresolved + 1
            end
        end
    end
    local retryLearned = db.autoPlace and #learnQueue > 0 and ProcessLearned()
    running = false
    if reportRequested and not pending then
        Say("Scan complete: " .. stats.changed .. " spell button(s) upgraded; " .. stats.spellButtons ..
            " spell button(s) checked. Status: " .. stats.status .. ".")
        reportRequested = false
    end
    if (pending or retryLearned) and not Locked() and Cursor() == nil then Request(retryLearned) end
end

Request = function(rebuild, report)
    if rebuild then bookDirty = true; bookRevision = bookRevision + 1 end
    if report then reportRequested = true end
    pending = true
    if not ready or not HasWork() or scheduled or running or Locked() then return end
    if not C_Timer or type(C_Timer.After) ~= "function" then
        Warn("timer", "The timer API is unavailable; automatic scans cannot run.")
        return
    end
    scheduled = true
    C_Timer.After(0.20, Process)
end

local function Debug()
    local version, build, _, interface = GetBuildInfo()
    Say("v" .. VERSION .. "; client=" .. Literal(version) .. "; build=" .. Literal(build) ..
        "; interface=" .. (Number(interface) and interface or "unknown") .. ".")
    Say("enabled=" .. tostring(db.enabled) .. "; cast checks=" .. tostring(db.castCheck) ..
        "; new-spell placement=" .. tostring(db.autoPlace) .. "; learned queue=" .. #learnQueue ..
        "; pending=" .. tostring(pending) .. "; status=" .. (stats.status or "waiting") ..
        "; ranked families=" .. (stats.families or 0) .. "; ambiguous=" .. (stats.ambiguous or 0) ..
        "; spell buttons=" .. (stats.spellButtons or 0) .. "; macros=" .. (stats.macros or 0) ..
        "; unresolved/unranked=" .. (stats.unresolved or 0) .. "; slots=1-" .. SLOT_LIMIT .. ".")
end

SLASH_MAXRANKBARS1 = "/mrb"
SLASH_MAXRANKBARS2 = "/maxrankbars"
SlashCmdList.MAXRANKBARS = function(message)
    if not ready then return end
    local command, argument = (message or ""):match("^%s*(%S*)%s*(.-)%s*$")
    command, argument = command:lower(), argument:lower()
    if command == "on" or command == "off" then
        db.enabled = command == "on"
        if db.enabled then Request(true) else pending, reportRequested = false, false end
        Say(db.enabled and "Rank upgrades enabled." or "Rank upgrades disabled.")
    elseif command == "scan" then
        if db.enabled then
            Request(true, true)
            if Locked() then Say("Scan queued until combat ends.")
            elseif Cursor() ~= nil then Say("Scan queued until the cursor is empty.") end
        else Say("Enable with /mrb on before scanning.") end
    elseif command == "casts" then
        if argument == "" or argument == "toggle" then db.castCheck = not db.castCheck
        elseif argument == "on" or argument == "off" then db.castCheck = argument == "on"
        else Say("Use /mrb casts on, /mrb casts off, or /mrb casts to toggle."); return end
        Say("Successful-cast safety checks = " .. (db.castCheck and "on" or "off") .. ".")
    elseif command == "place" then
        if argument == "" or argument == "toggle" then db.autoPlace = not db.autoPlace
        elseif argument == "on" or argument == "off" then db.autoPlace = argument == "on"
        else Say("Use /mrb place on or /mrb place off."); return end
        if not db.autoPlace then learnQueue, seenLearned = {}, {} end
        Say("Place newly learned spells on your bars = " .. (db.autoPlace and "on" or "off") .. ".")
    elseif command == "debug" then Debug()
    else
        Say("/mrb scan | /mrb on | /mrb off | /mrb casts [on|off] | /mrb place [on|off] | /mrb debug")
        Say("Rank upgrades are on by default. New-spell placement is off by default. Combat/cursor work waits. " ..
            "Macros retain their own cast commands. Every confirmed rank replacement prints here.")
    end
end

local bookEvents = {
    PLAYER_LOGIN = true, PLAYER_ENTERING_WORLD = true, SPELLS_CHANGED = true,
    LEARNED_SPELL_IN_SKILL_LINE = true, PLAYER_LEVEL_UP = true,
    SPELL_DATA_LOAD_RESULT = true, SPELL_TEXT_UPDATE = true,
}
local barEvents = {
    "ACTIONBAR_SLOT_CHANGED", "ACTIONBAR_PAGE_CHANGED", "UPDATE_BONUS_ACTIONBAR",
    "UPDATE_SHAPESHIFT_FORM", "UPDATE_OVERRIDE_ACTIONBAR", "UPDATE_VEHICLE_ACTIONBAR",
    "UPDATE_POSSESS_BAR", "PLAYER_REGEN_ENABLED", "CURSOR_CHANGED",
}
local driver = CreateFrame("Frame")
driver:RegisterEvent("ADDON_LOADED")
driver:SetScript("OnEvent", function(self, event, arg1, _, guildPerk)
    if event == "ADDON_LOADED" then
        if arg1 ~= ADDON_NAME or ready then return end
        if Secret(MaxRankBarsDB) or type(MaxRankBarsDB) ~= "table" then MaxRankBarsDB = {} end
        db = MaxRankBarsDB
        if Secret(db.enabled) or type(db.enabled) ~= "boolean" then db.enabled = true end
        if Secret(db.castCheck) or type(db.castCheck) ~= "boolean" then db.castCheck = true end
        if Secret(db.autoPlace) or type(db.autoPlace) ~= "boolean" then db.autoPlace = false end
        ready = true
        for name in pairs(bookEvents) do self:RegisterEvent(name) end
        for _, name in ipairs(barEvents) do self:RegisterEvent(name) end
        self:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
        Request(true)
    elseif bookEvents[event] then
        if event == "LEARNED_SPELL_IN_SKILL_LINE" and db.autoPlace and
            Number(arg1) and arg1 > 0 and arg1 % 1 == 0 and not seenLearned[arg1] and
            not Secret(guildPerk) and not True(guildPerk) and (not IsLoggedIn or IsLoggedIn()) then
            seenLearned[arg1] = true
            learnQueue[#learnQueue + 1] = { id = arg1, checks = 0 }
        end
        -- Each missing ID is requested once per login. Failed/empty data
        -- must not create a request/result/rebuild loop for unranked spells.
        Request(true)
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        if db.enabled and not Secret(arg1) and arg1 == "player" and db.castCheck then Request(false) end
    elseif event == "CURSOR_CHANGED" then
        if not running then
            ownedCursorID = nil -- A later cursor change belongs to the user.
            if pending or #learnQueue > 0 then Request(false) end
        end
    elseif event == "ACTIONBAR_SLOT_CHANGED" then
        if not running or (not Secret(arg1) and arg1 ~= changingSlot) then Request(false) end
    else
        Request(event == "UPDATE_SHAPESHIFT_FORM")
    end
end)
