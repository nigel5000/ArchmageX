-- Paladin HUD 0.1.23, intended for WoW Forever 1.60.1 (Interface 16001).
-- Vertical or horizontal active Seal duration + customizable spell cooldown tracker.
local ADDON, _AMX = ...
local P = _AMX and _AMX.Module and _AMX.Module("PaladinHUD") or _AMX
local unpack = unpack or table.unpack

P.version = "0.1.24"
P.SEAL_DEFAULT_ICON = "Interface\\Icons\\Ability_ThunderBolt"
P.spells = {}
P.byKey = {}
P.byID = {}
P.sealIcons = {}
P.activeCooldowns = {}
P.preview = false
P.pendingCombatSync = false

local GCD_THRESHOLD = 1.55
local castSeq = 0
local requests = {}
local previewIdx = 0
local previewSealStart = 0
local previewCooldowns = {}
local combatActive = false
local activeSealInstanceID = nil
local activeSealCastExpiresAt = 0
local activeSealCastAt = 0
local SEAL_CAST_GRACE = 0.5
local knownSealDurations = {}

local function Public(v)
    return not (issecretvalue and issecretvalue(v))
end

local function Secret(v)
    return issecretvalue ~= nil and issecretvalue(v) == true
end

local function Number(v)
    return Public(v) and type(v) == "number" and v == v and v > -math.huge and v < math.huge
end

local function Integer(v)
    return Number(v) and v >= 0 and v < 1000000000 and v == math.floor(v)
end

local function Text(v)
    return Public(v) and type(v) == "string" and v ~= ""
end

local function Table(v)
    return Public(v) and type(v) == "table"
end

local function ClearFlag(v)
    return Public(v) and (v == nil or v == false or v == 0)
end

local function SetFlag(v)
    return Public(v) and (v == true or v == 1)
end

local function Read(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c, d = pcall(fn, ...)
    if not ok then return nil end
    return a, b, c, d
end

local function SafeCall(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, value = pcall(fn, ...)
    if ok then return value end
end

local function Method(obj, name, ...)
    if obj and type(obj[name]) == "function" then
        local ok, a, b, c = pcall(obj[name], obj, ...)
        if ok then return a, b, c end
    end
end

local function IsInCombat()
    if combatActive then return true end
    if type(InCombatLockdown) == "function" then
        local locked = Read(InCombatLockdown)
        if Public(locked) and locked == true then return true end
    end
    if type(UnitAffectingCombat) == "function" then
        local active = Read(UnitAffectingCombat, "player")
        if Public(active) and active == true then return true end
    end
    return false
end

local function IsPaladin()
    if type(UnitClass) ~= "function" then return false end
    local _, token = Read(UnitClass, "player")
    return Text(token) and token == "PALADIN"
end

local function Say(msg)
    if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
        DEFAULT_CHAT_FRAME:AddMessage("|cfff2d46bPaladin HUD:|r " .. tostring(msg))
    end
end

P.Public = Public
P.Secret = Secret
P.Number = Number
P.Integer = Integer
P.Text = Text
P.Table = Table
P.Read = Read
P.SafeCall = SafeCall
P.Method = Method
P.IsInCombat = IsInCombat
P.IsPaladin = IsPaladin
P.Say = Say

local DEFAULTS = {
    enabled = true,
    locked = false,
    autoHideOOC = false,
    showOnlyWhenActive = false,
    horizontalMode = false,
    viewMode = 1,
    focusedSpell = "",
    forceCentered = false,
    centerOffset = 0,
    podBorderColor = "gold",
    iconBorderStyle = "theme",
    alwaysShowSpells = false,
    readyGlow = false,
    startAtBottom = false,
    stackOutward = false,
    maxSlots = 5,
    scale = 1.0,
    buttonPadding = 1,
    iconSpacing = 4,
    lastSealIcon = "",
    cooldownFontSize = 13,
    castCountFontSize = 10,
    hotkeyFontSize = 10,
    fadeIn = 0.2,
    fadeOut = 0.2,
    cooldownsOnly = true,
    point = "CENTER",
    relativePoint = "CENTER",
    x = -220,
    y = 0,
}

local VALID_POINTS = {
    TOPLEFT = true, TOP = true, TOPRIGHT = true,
    LEFT = true, CENTER = true, RIGHT = true,
    BOTTOMLEFT = true, BOTTOM = true, BOTTOMRIGHT = true,
}

local VALID_BORDER_COLORS = {
    gold = true,
    grey = true,
    theme = true,
}

local VALID_ICON_BORDER_STYLES = {
    theme = true,
    white = true,
    gunmetal = true,
    hidden = true,
}

-- All Classic + WoW Forever Paladin Seal spell IDs (non-Paladin ring/quest seals excluded).
local KNOWN_SEAL_IDS = {
    -- Seal of Fury (Classic + Forever ranks/IDs)
    [1037] = true, [20163] = true, [20231] = true,
    [20415] = true, [20416] = true, [20417] = true, [20418] = true, [20419] = true,
    [20421] = true, [20422] = true, [20423] = true,
    [20451] = true, [20452] = true, [20453] = true, [20454] = true,
    [1311647] = true, [1311649] = true, [1311654] = true, [1311656] = true,
    -- Seal of Righteousness
    [20154] = true, [20287] = true, [20288] = true, [20289] = true, [20290] = true,
    [20291] = true, [20292] = true, [20293] = true, [21084] = true,
    [25713] = true, [25735] = true, [25736] = true, [25737] = true,
    [25738] = true, [25739] = true, [25740] = true, [25742] = true,
    -- Seal of the Crusader
    [20162] = true, [20305] = true, [20306] = true, [20307] = true, [20308] = true, [21082] = true,
    -- Seal of Command
    [20375] = true, [20424] = true, [20915] = true, [20918] = true, [20919] = true, [20920] = true,
    -- Seal of Justice
    [20164] = true,
    -- Seal of Light
    [20165] = true, [20167] = true, [20333] = true, [20334] = true,
    [20340] = true, [20347] = true, [20348] = true, [20349] = true,
    -- Seal of Wisdom
    [20166] = true, [20168] = true, [20350] = true, [20351] = true, [20356] = true, [20357] = true,
    -- Seal of Martyrdom
    [407798] = true, [407799] = true, [407800] = true, [407802] = true,
}

P.KNOWN_SEAL_IDS = KNOWN_SEAL_IDS
P.sealIDs = {}
for id in pairs(KNOWN_SEAL_IDS) do P.sealIDs[id] = true end
P.sealIDsDirty = false

local function MergeSealID(id)
    if Integer(id) and id > 0 and not P.sealIDs[id] then
        P.sealIDs[id] = true
        P.sealIDsDirty = true
        return true
    end
    return false
end
P.MergeSealID = MergeSealID

local function IsSealName(name)
    return Text(name) and name:match("^Seal of ") ~= nil
end
P.IsSealName = IsSealName

local function NormalizeDB()
    if type(PaladinHUDDB) ~= "table" then
        PaladinHUDDB = {}
    end
    local db = PaladinHUDDB
    local savedSealIcon = db.lastSealIcon
    for k, v in pairs(DEFAULTS) do
        if k ~= "lastSealIcon" and (not Public(db[k]) or type(db[k]) ~= type(v)) then
            db[k] = v
        end
    end
    if (Integer(savedSealIcon) and savedSealIcon > 0 and savedSealIcon ~= 134400) or Text(savedSealIcon) then
        db.lastSealIcon = savedSealIcon
    else
        db.lastSealIcon = ""
    end
    if not VALID_POINTS[db.point] then db.point = DEFAULTS.point end
    if not VALID_POINTS[db.relativePoint] then db.relativePoint = DEFAULTS.relativePoint end
    db.viewMode = math.max(1, math.min(3, math.floor((db.viewMode or 1) + 0.5)))
    db.focusedSpell = Text(db.focusedSpell) and db.focusedSpell or ""
    db.forceCentered = db.forceCentered == true
    db.centerOffset = math.max(-600, math.min(600, math.floor(((db.centerOffset or 0) / 5) + 0.5) * 5))
    if not VALID_BORDER_COLORS[db.podBorderColor] then db.podBorderColor = DEFAULTS.podBorderColor end
    if not VALID_ICON_BORDER_STYLES[db.iconBorderStyle] then db.iconBorderStyle = DEFAULTS.iconBorderStyle end
    db.maxSlots = math.max(3, math.min(10, math.floor((db.maxSlots or 5) + 0.5)))
    db.scale = math.max(0.5, math.min(2.0, math.floor((db.scale or 1.0) * 100 + 0.5) / 100))
    db.buttonPadding = math.max(0, math.min(10, math.floor((db.buttonPadding or 1) + 0.5)))
    db.iconSpacing = math.max(0, math.min(20, math.floor((db.iconSpacing or 4) + 0.5)))
    db.cooldownFontSize = math.max(8, math.min(24, math.floor((db.cooldownFontSize or 13) + 0.5)))
    db.castCountFontSize = math.max(6, math.min(20, math.floor((db.castCountFontSize or 10) + 0.5)))
    db.hotkeyFontSize = math.max(6, math.min(20, math.floor((db.hotkeyFontSize or 10) + 0.5)))
    db.fadeIn = math.max(0, math.min(2.0, math.floor(db.fadeIn * 100 + 0.5) / 100))
    db.fadeOut = math.max(0, math.min(2.0, math.floor(db.fadeOut * 100 + 0.5) / 100))
    if not Number(db.x) then db.x = DEFAULTS.x end
    if not Number(db.y) then db.y = DEFAULTS.y end
    if type(db.selectedSpells) ~= "table" then db.selectedSpells = {} end
    if type(db.knownCooldowns) ~= "table" then db.knownCooldowns = {} end
    P.db = db
    return db
end

local function RequestSpell(id)
    if Integer(id) and not requests[id] and C_Spell and type(C_Spell.RequestLoadSpellData) == "function" then
        requests[id] = "pending"
        pcall(C_Spell.RequestLoadSpellData, id)
    end
end

local function ReadSpellInfo(id)
    if C_Spell and type(C_Spell.GetSpellInfo) == "function" then
        local info = Read(C_Spell.GetSpellInfo, id)
        if Table(info) then
            local name = Text(info.name) and info.name or nil
            local icon = (Integer(info.iconID) or Text(info.iconID)) and info.iconID or nil
            return name, icon
        end
    end
    if type(GetSpellInfo) == "function" then
        local name, _, icon = Read(GetSpellInfo, id)
        return Text(name) and name or nil, (Integer(icon) or Text(icon)) and icon or nil
    end
end

local function ParseCooldownText(text)
    if not Text(text) then return nil end
    local lower = text:lower()
    local sec = lower:match("(%d+%.?%d*)%s*sec%s+cooldown")
    if sec then return tonumber(sec) end
    local mins = lower:match("(%d+%.?%d*)%s*min%s+cooldown")
    if mins then return tonumber(mins) * 60 end
    local hrs = lower:match("(%d+%.?%d*)%s*hour%s+cooldown")
    if hrs then return tonumber(hrs) * 3600 end
end

local function ParseCooldownSeconds(id)
    if C_TooltipInfo and type(C_TooltipInfo.GetSpellByID) == "function" then
        local tip = Read(C_TooltipInfo.GetSpellByID, id)
        if Table(tip) and Table(tip.lines) then
            for _, line in ipairs(tip.lines) do
                if Table(line) then
                    local s = ParseCooldownText(line.rightText) or ParseCooldownText(line.leftText)
                    if s and s > GCD_THRESHOLD then return s end
                end
            end
        end
    end
    if type(GetSpellBaseCooldown) == "function" then
        local ms = Read(GetSpellBaseCooldown, id)
        if Number(ms) and ms > GCD_THRESHOLD * 1000 then
            return ms / 1000
        end
    end
    return 0
end

local function IsClassTab(name)
    return Text(name) and name ~= GENERAL and name ~= "General"
end

local function AddBookSpell(families, allByID, id, name, subtext, icon, group, order)
    if not Integer(id) or id < 1 then return end
    if not Text(name) then RequestSpell(id); return end
    allByID[id] = name
    if IsSealName(name) then
        MergeSealID(id)
        if (Integer(icon) and icon > 0 and icon ~= 134400) or Text(icon) then
            P.sealIcons[id] = icon
            P.sealIcons[name] = icon
        end
        return
    end
    local rank = Text(subtext) and tonumber(subtext:match("^%D*(%d+)%D*$")) or 0
    local prior = families[name]
    if not prior or rank > prior.rank then
        families[name] = {
            key = name,
            name = name,
            id = id,
            rank = rank,
            group = group or "",
            order = order or 99,
            icon = (Integer(icon) or Text(icon)) and icon or nil,
        }
    end
end

local function ModernBook(book, families, allByID)
    local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or 0
    local spellKind = Enum and Enum.SpellBookItemType and Enum.SpellBookItemType.Spell or 1
    local lines = Read(book.GetNumSpellBookSkillLines)
    if not Integer(lines) or lines > 1000 then return false end
    for tab = 1, lines do
        local info = Read(book.GetSpellBookSkillLineInfo, tab)
        if Table(info) and IsClassTab(info.name) and ClearFlag(info.offSpecID) and ClearFlag(info.isGuild)
            and Integer(info.itemIndexOffset) and Integer(info.numSpellBookItems) and info.numSpellBookItems <= 10000 then
            for slot = info.itemIndexOffset + 1, info.itemIndexOffset + info.numSpellBookItems do
                local item = Read(book.GetSpellBookItemInfo, slot, bank)
                if Table(item) and Public(item.itemType) and item.itemType == spellKind
                    and ClearFlag(item.isPassive) and ClearFlag(item.isOffSpec) then
                    local id = item.spellID
                    if not Integer(id) or id < 1 then id = item.actionID end
                    if Integer(id) and id > 0 then
                        local sub = item.subName
                        if not Text(sub) and C_Spell and C_Spell.GetSpellSubtext then
                            sub = Read(C_Spell.GetSpellSubtext, id)
                        end
                        local name, icon = item.name, item.iconID
                        if not Text(name) then
                            local rn, ri = ReadSpellInfo(id)
                            name, icon = rn or name, ri or icon
                        end
                        AddBookSpell(families, allByID, id, name, sub, icon, info.name, tab)
                    end
                end
            end
        end
    end
    return true
end

local function LegacyBook(families, allByID)
    local lines = Read(GetNumSpellTabs)
    if not Integer(lines) or lines > 1000 then return false end
    local bank = BOOKTYPE_SPELL or "spell"
    for tab = 1, lines do
        local group, _, offset, count = Read(GetSpellTabInfo, tab)
        if IsClassTab(group) and Integer(offset) and Integer(count) and count <= 10000 then
            for slot = offset + 1, offset + count do
                local kind, id = Read(GetSpellBookItemInfo, slot, bank)
                if Public(kind) and kind == "SPELL" and Integer(id) and not Read(IsPassiveSpell, slot, bank) then
                    local name, sub = Read(GetSpellBookItemName, slot, bank)
                    local icon = Read(GetSpellBookItemTexture, slot, bank)
                    AddBookSpell(families, allByID, id, name, sub, icon, group, tab)
                end
            end
        end
    end
    return true
end

function P.RebuildSpellbook()
    local families, allByID = {}, {}
    local scanned = false
    if C_SpellBook and ModernBook(C_SpellBook, families, allByID) then
        scanned = true
    elseif LegacyBook(families, allByID) then
        scanned = true
    end
    if not scanned then return false end
    local list = {}
    for key, row in pairs(families) do
        row.baseCooldown = ParseCooldownSeconds(row.id)
        if P.db and row.baseCooldown > GCD_THRESHOLD then
            P.db.knownCooldowns[key] = row.baseCooldown
        end
        list[#list + 1] = row
    end
    table.sort(list, function(a, b)
        if a.order ~= b.order then return a.order < b.order end
        return a.name < b.name
    end)
    P.spells = list
    P.byKey = families
    P.byID = allByID
    if P.sealIDsDirty and not IsInCombat() and P.RebuildNativeSeal then
        P.RebuildNativeSeal()
    end
    if P.RefreshHUD then P.RefreshHUD() end
    if P.RefreshSettings then P.RefreshSettings() end
    return true
end

function P.FormatDurationShort(sec)
    if not Number(sec) or sec <= 0 then return "" end
    if sec >= 3600 then
        return string.format("%dh", math.floor(sec / 3600 + 0.5))
    elseif sec >= 60 then
        return string.format("%dm", math.ceil(sec / 60))
    elseif sec < 3 then
        return string.format("%.1f", sec)
    end
    return tostring(math.ceil(sec))
end

local function ReadSpellCooldown(spellID)
    if C_Spell and type(C_Spell.GetSpellCooldown) == "function" then
        local ok, info = pcall(C_Spell.GetSpellCooldown, spellID)
        if not ok then
            local durObj = C_Spell.GetSpellCooldownDuration and SafeCall(C_Spell.GetSpellCooldownDuration, spellID) or nil
            return "secret", nil, nil, durObj
        end
        if Table(info) then
            local start, dur, onGCD = info.startTime, info.duration, info.isOnGCD
            if Secret(start) or Secret(dur) or Secret(onGCD) or Secret(info.isEnabled) then
                local durObj = C_Spell.GetSpellCooldownDuration and SafeCall(C_Spell.GetSpellCooldownDuration, spellID) or nil
                return "secret", nil, nil, durObj
            end
            if onGCD == true or not Number(start) or not Number(dur) or start <= 0 or dur <= GCD_THRESHOLD then
                return "ready"
            end
            return "public", start, dur, nil
        elseif Secret(info) then
            local durObj = C_Spell.GetSpellCooldownDuration and SafeCall(C_Spell.GetSpellCooldownDuration, spellID) or nil
            return "secret", nil, nil, durObj
        end
    end
    if type(GetSpellCooldown) == "function" then
        local ok, start, dur = pcall(GetSpellCooldown, spellID)
        if not ok or Secret(start) or Secret(dur) then
            local durObj = C_Spell and C_Spell.GetSpellCooldownDuration and SafeCall(C_Spell.GetSpellCooldownDuration, spellID) or nil
            return "secret", nil, nil, durObj
        end
        if not Number(start) or not Number(dur) or start <= 0 or dur <= GCD_THRESHOLD then
            return "ready"
        end
        return "public", start, dur, nil
    end
    return "ready"
end

local function FindActiveEntry(key)
    for i, entry in ipairs(P.activeCooldowns) do
        if entry.key == key then return entry, i end
    end
end

local function UpsertCooldown(key, spellID, icon, start, dur, durObj, seq, estimated, pendingUntil)
    local entry = FindActiveEntry(key)
    if entry then
        entry.spellID = spellID or entry.spellID
        entry.icon = icon or entry.icon
        entry.start = start
        entry.duration = dur
        entry.expiresAt = start + dur
        entry.durationObj = durObj
        if seq then entry.seq = seq end
        entry.estimated = estimated
        entry.pendingConfirmUntil = pendingUntil
    else
        P.activeCooldowns[#P.activeCooldowns + 1] = {
            key = key,
            spellID = spellID,
            icon = icon or 134400,
            start = start,
            duration = dur,
            expiresAt = start + dur,
            durationObj = durObj,
            seq = seq or castSeq,
            estimated = estimated,
            pendingConfirmUntil = pendingUntil,
        }
    end
end

function P.IsSealCastFresh(now)
    if activeSealCastAt <= 0 then return false end
    local t = now or Read(GetTime) or 0
    return (t - activeSealCastAt) <= SEAL_CAST_GRACE
end

function P.GetInactiveSealIcon()
    local saved = P.db and P.db.lastSealIcon
    if (Integer(saved) and saved > 0 and saved ~= 134400) or Text(saved) then
        return saved
    end
    return P.SEAL_DEFAULT_ICON
end

function P.RecordLastSealIcon(icon)
    if not P.db then return end
    if not ((Integer(icon) and icon > 0 and icon ~= 134400) or Text(icon)) then return end
    if P.db.lastSealIcon ~= icon then
        P.db.lastSealIcon = icon
        if P.UpdateInactiveSealIcon then P.UpdateInactiveSealIcon() end
    end
end

function P.NoteSealAuraState(seal, allPublic)
    local now = Read(GetTime) or 0
    if seal then
        if seal.icon then
            P.RecordLastSealIcon(seal.icon)
        end
        if Number(seal.duration) and seal.duration > 0 and Text(seal.name) then
            knownSealDurations[seal.name] = seal.duration
        end
        if Integer(seal.instanceID) then
            activeSealInstanceID = seal.instanceID
        end
        if Number(seal.expiresAt) and seal.expiresAt > 0 then
            activeSealCastExpiresAt = seal.expiresAt
        elseif activeSealCastExpiresAt <= (now + 0.02) then
            activeSealCastExpiresAt = now + ((Text(seal.name) and knownSealDurations[seal.name]) or 30)
        end
    elseif allPublic == true then
        if not P.IsSealCastFresh(now) then
            activeSealInstanceID = nil
            activeSealCastExpiresAt = 0
        end
    end
end

function P.ObserveSealAuraUpdate(updateInfo)
    if not Table(updateInfo) then return end
    local removed = updateInfo.removedAuraInstanceIDs
    if activeSealInstanceID and Table(removed) then
        for _, id in ipairs(removed) do
            if Integer(id) and id == activeSealInstanceID then
                activeSealInstanceID = nil
                activeSealCastExpiresAt = 0
                break
            end
        end
    end
    local added = updateInfo.addedAuras
    if Table(added) then
        for _, aura in ipairs(added) do
            if Table(aura) then
                local id, name = aura.spellId, aura.name
                if (Integer(id) and P.sealIDs[id]) or IsSealName(name) then
                    if Integer(id) then MergeSealID(id) end
                    if Integer(aura.auraInstanceID) then
                        activeSealInstanceID = aura.auraInstanceID
                    end
                    if Number(aura.duration) and aura.duration > 0 and Text(name) then
                        knownSealDurations[name] = aura.duration
                    end
                    if Number(aura.expirationTime) and aura.expirationTime > 0 then
                        activeSealCastExpiresAt = aura.expirationTime
                    end
                end
            end
        end
    end
end

function P.CheckSealInstancePresence()
    if not activeSealInstanceID or not C_UnitAuras then return nil end
    local now = Read(GetTime) or 0
    if type(C_UnitAuras.GetUnitAuraInstanceIDs) == "function" then
        local ok, ids = pcall(C_UnitAuras.GetUnitAuraInstanceIDs, "player", "HELPFUL")
        if ok and Table(ids) then
            local opaque = false
            for _, id in ipairs(ids) do
                if Integer(id) and id == activeSealInstanceID then
                    return true
                end
                if Secret(id) then opaque = true end
            end
            if not opaque then
                if not P.IsSealCastFresh(now) then
                    activeSealInstanceID = nil
                    activeSealCastExpiresAt = 0
                    return false
                end
                return nil
            end
        end
    end
    if type(C_UnitAuras.GetAuraDuration) == "function" then
        local ok, durObj = pcall(C_UnitAuras.GetAuraDuration, "player", activeSealInstanceID)
        if ok and not Secret(durObj) and (type(durObj) == "userdata" or type(durObj) == "table") then
            return true
        end
    end
    return nil
end

function P.GetSealCastExpiresAt()
    return activeSealCastExpiresAt
end

local function GetActiveFocusedKey()
    if P.db and P.db.viewMode == 3 and Text(P.db.focusedSpell) then
        return P.db.focusedSpell
    end
    return nil
end

local function IsSpellTracked(key)
    if not P.db or not Text(key) then return false end
    return P.db.selectedSpells[key] == true or GetActiveFocusedKey() == key
end

function P.HasActiveCooldown()
    local now = Read(GetTime) or 0
    for _, entry in ipairs(P.activeCooldowns) do
        if not entry.expiresAt or entry.expiresAt > now + 0.02 then
            return true
        end
    end
    return false
end

function P.OnSpellCastSucceeded(spellID)
    if not P.db or not P.db.enabled or not Integer(spellID) then return end
    local key = P.byID[spellID]
    local icon = key and P.byKey[key] and P.byKey[key].icon
    if not key then
        local name, tex = ReadSpellInfo(spellID)
        key, icon = name, icon or tex
    end
    if not Text(key) then return end

    if IsSealName(key) then
        local now = Read(GetTime) or 0
        activeSealInstanceID = nil
        activeSealCastAt = now
        activeSealCastExpiresAt = now + (knownSealDurations[key] or 30)
        local sealIcon = P.sealIcons[spellID] or P.sealIcons[key] or icon
        if not sealIcon then
            local _, tex = ReadSpellInfo(spellID)
            sealIcon = tex
        end
        if sealIcon then P.RecordLastSealIcon(sealIcon) end
        if MergeSealID(spellID) and not IsInCombat() and P.RebuildNativeSeal then
            P.RebuildNativeSeal()
        end
        if P.RefreshSeal then P.RefreshSeal() end
        if P.SyncVisibility then P.SyncVisibility() end
        return
    end

    -- Judgement consumes the active Seal in Classic / WoW Forever.
    if key == "Judgement" or spellID == 20271 then
        activeSealInstanceID = nil
        activeSealCastExpiresAt = 0
        activeSealCastAt = 0
    end

    if not IsSpellTracked(key) then
        if P.SyncVisibility then P.SyncVisibility() end
        return
    end
    local now = Read(GetTime) or 0
    castSeq = castSeq + 1
    local status, start, dur, durObj = ReadSpellCooldown(spellID)
    local known = (P.db.knownCooldowns and P.db.knownCooldowns[key]) or (P.byKey[key] and P.byKey[key].baseCooldown) or 0
    if not icon then
        local _, tex = ReadSpellInfo(spellID)
        icon = tex or (P.byKey[key] and P.byKey[key].icon) or 134400
    end

    if status == "public" and start + dur > now + 0.05 then
        P.db.knownCooldowns[key] = dur
        UpsertCooldown(key, spellID, icon, start, dur, nil, castSeq, false, nil)
    elseif status == "secret" and known > GCD_THRESHOLD then
        UpsertCooldown(key, spellID, icon, now, known, durObj, castSeq, true, nil)
    elseif status == "ready" and known > GCD_THRESHOLD then
        -- Cooldown update can arrive on the next frame after UNIT_SPELLCAST_SUCCEEDED.
        UpsertCooldown(key, spellID, icon, now, known, nil, castSeq, true, now + 0.35)
    end
    if P.RefreshHUD then P.RefreshHUD() end
    if P.SyncVisibility then P.SyncVisibility() end
end

function P.SyncCooldowns()
    if not P.db then return end
    local now = Read(GetTime) or 0
    local changed = false

    -- 1. Reconcile existing tracked entries and prune finished cooldowns.
    for i = #P.activeCooldowns, 1, -1 do
        local entry = P.activeCooldowns[i]
        local stillSelected = IsSpellTracked(entry.key)
        local remove = not stillSelected
        if not remove then
            local spellID = (P.byKey[entry.key] and P.byKey[entry.key].id) or entry.spellID
            local status, start, dur, durObj = ReadSpellCooldown(spellID)
            if status == "public" then
                if start + dur <= now + 0.05 then
                    remove = true
                else
                    P.db.knownCooldowns[entry.key] = dur
                    if not entry.estimated and math.abs(start - entry.start) > 0.5 and start > entry.start then
                        castSeq = castSeq + 1
                        entry.seq = castSeq
                    end
                    entry.start = start
                    entry.duration = dur
                    entry.expiresAt = start + dur
                    entry.durationObj = nil
                    entry.estimated = false
                    entry.pendingConfirmUntil = nil
                    changed = true
                end
            elseif status == "secret" then
                if durObj ~= nil then entry.durationObj = durObj end
                if entry.expiresAt <= now + 0.05 then
                    remove = true
                end
            else
                -- "ready"
                if not entry.pendingConfirmUntil or now > entry.pendingConfirmUntil then
                    remove = true
                end
            end
        end
        if remove then
            table.remove(P.activeCooldowns, i)
            changed = true
        end
    end

    -- 2. Discover any selected or Mode-3 focused spells on public cooldown (e.g. after /reload or shared CD).
    local discovered = {}
    local checkKeys = {}
    for key, on in pairs(P.db.selectedSpells) do
        if on == true then checkKeys[key] = true end
    end
    local fKey = GetActiveFocusedKey()
    if fKey then checkKeys[fKey] = true end
    for key in pairs(checkKeys) do
        if not FindActiveEntry(key) then
            local row = P.byKey[key]
            local spellID = row and row.id
            if spellID then
                local status, start, dur = ReadSpellCooldown(spellID)
                if status == "public" and start + dur > now + 0.05 then
                    P.db.knownCooldowns[key] = dur
                    discovered[#discovered + 1] = {
                        key = key, spellID = spellID, icon = row.icon or 134400,
                        start = start, duration = dur,
                    }
                end
            end
        end
    end
    if #discovered > 0 then
        table.sort(discovered, function(a, b)
            if a.start ~= b.start then return a.start < b.start end
            return a.key < b.key
        end)
        for _, d in ipairs(discovered) do
            castSeq = castSeq + 1
            UpsertCooldown(d.key, d.spellID, d.icon, d.start, d.duration, nil, castSeq, false, nil)
        end
        changed = true
    end

    if changed then
        if P.RefreshHUD then P.RefreshHUD() end
        if P.SyncVisibility then P.SyncVisibility() end
    end
end

local PREVIEW_POOL = {
    { key = "Consecration",      icon = "Interface\\Icons\\Spell_Holy_InnerFire",            duration = 8 },
    { key = "Holy Shield",       icon = "Interface\\Icons\\Spell_Holy_BlessingOfProtection", duration = 10 },
    { key = "Judgement",         icon = "Interface\\Icons\\Spell_Holy_RighteousFury",        duration = 8 },
    { key = "Holy Strike",       icon = "Interface\\Icons\\Ability_ThunderBolt",             duration = 6 },
    { key = "Hammer of Justice", icon = "Interface\\Icons\\Spell_Holy_SealOfMight",          duration = 45 },
    { key = "Exorcism",          icon = "Interface\\Icons\\Spell_Holy_Excorcism_02",         duration = 15 },
}

function P.GetPreviewSeal()
    if not P.preview then return nil end
    local now = Read(GetTime) or 0
    local dur = 30
    if previewSealStart <= 0 or now - previewSealStart >= dur then
        previewSealStart = now - 6
    end
    return {
        name = "Seal of Fury",
        icon = "Interface\\Icons\\Spell_Holy_RetributionAura",
        start = previewSealStart,
        duration = dur,
        expiresAt = previewSealStart + dur,
    }
end

function P.SimulatePreviewCast()
    if not P.preview then P.SetPreview(true); return end
    local now = Read(GetTime) or 0
    local tpl
    if P.db and P.db.alwaysShowSpells == true then
        local selected = P.GetSelectedSpellList()
        if #selected > 0 then
            local limit = math.min(#selected, P.db.maxSlots or 5)
            previewIdx = (previewIdx % limit) + 1
            local key = selected[previewIdx]
            local row = P.byKey[key]
            local icon = row and row.icon or nil
            local dur = (P.db.knownCooldowns and P.db.knownCooldowns[key]) or (row and row.baseCooldown) or 0
            for _, p in ipairs(PREVIEW_POOL) do
                if p.key == key then
                    icon = icon or p.icon
                    if dur <= GCD_THRESHOLD then dur = p.duration end
                    break
                end
            end
            if dur <= GCD_THRESHOLD then dur = 10 end
            tpl = { key = key, icon = icon or 134400, duration = dur }
        end
    end
    if not tpl then
        previewIdx = (previewIdx % #PREVIEW_POOL) + 1
        tpl = PREVIEW_POOL[previewIdx]
    end
    castSeq = castSeq + 1
    for i = #previewCooldowns, 1, -1 do
        if previewCooldowns[i].key == tpl.key then
            table.remove(previewCooldowns, i)
        end
    end
    previewCooldowns[#previewCooldowns + 1] = {
        key = tpl.key,
        icon = tpl.icon,
        start = now,
        duration = tpl.duration,
        expiresAt = now + tpl.duration,
        seq = castSeq,
    }
    if P.RefreshHUD then P.RefreshHUD() end
end

function P.SetPreview(enabled)
    local on = enabled == true
    P.preview = on
    previewCooldowns = {}
    previewIdx = 0
    if on then
        local now = Read(GetTime) or 0
        previewSealStart = now - 6
        castSeq = castSeq + 1
        previewCooldowns[1] = {
            key = PREVIEW_POOL[1].key, icon = PREVIEW_POOL[1].icon,
            start = now - 1, duration = PREVIEW_POOL[1].duration,
            expiresAt = now - 1 + PREVIEW_POOL[1].duration, seq = castSeq,
        }
        castSeq = castSeq + 1
        previewCooldowns[2] = {
            key = PREVIEW_POOL[2].key, icon = PREVIEW_POOL[2].icon,
            start = now, duration = PREVIEW_POOL[2].duration,
            expiresAt = now + PREVIEW_POOL[2].duration, seq = castSeq,
        }
        previewIdx = 2
    end
    if P.SyncDriverTick then P.SyncDriverTick() end
    if P.SyncVisibility then P.SyncVisibility() end
    if P.RefreshHUD then P.RefreshHUD() end
    if P.RefreshSettings then P.RefreshSettings() end
end

-- Returns focused spell display entry for Mode 3 (or nil when not in Mode 3 or unassigned).
function P.GetFocusedSpellEntry()
    local db = P.db
    if not db or db.viewMode ~= 3 then return nil end
    local key = Text(db.focusedSpell) and db.focusedSpell or (P.preview and "Judgement" or nil)
    if not key then return nil end
    local source = P.preview and previewCooldowns or P.activeCooldowns
    local now = Read(GetTime) or 0
    local active
    for _, entry in ipairs(source) do
        if entry.key == key and (not entry.expiresAt or entry.expiresAt > now + 0.02) then
            active = entry
            break
        end
    end
    local row = P.byKey[key]
    local previewIcon
    if P.preview then
        for _, tpl in ipairs(PREVIEW_POOL) do
            if tpl.key == key then previewIcon = tpl.icon; break end
        end
    end
    if active then
        return {
            key = key,
            spellID = active.spellID or (row and row.id) or nil,
            icon = active.icon or (row and row.icon) or previewIcon or 134400,
            start = active.start,
            duration = active.duration,
            expiresAt = active.expiresAt,
            durationObj = active.durationObj,
            isReady = false,
        }
    end
    return {
        key = key,
        spellID = row and row.id or nil,
        icon = (row and row.icon) or previewIcon or 134400,
        isReady = true,
    }
end

-- Maps spells into visual slots [1..maxSlots] (1 = top/left, maxSlots = bottom/right).
function P.GetOrderedCooldownSlots()
    local db = P.db
    local maxSlots = db and db.maxSlots or 5
    local source = P.preview and previewCooldowns or P.activeCooldowns
    local now = Read(GetTime) or 0
    local startAtBottom = db and db.startAtBottom == true
    local focusedKey = GetActiveFocusedKey()
    if not focusedKey and P.preview and db and db.viewMode == 3 then
        focusedKey = "Judgement"
    end

    if db and db.alwaysShowSpells == true then
        local activeByKey = {}
        for _, entry in ipairs(source) do
            if not entry.expiresAt or entry.expiresAt > now + 0.02 then
                activeByKey[entry.key] = entry
            end
        end

        local rawKeys = P.GetSelectedSpellList()
        local keys = {}
        local previewIconByKey = {}
        if P.preview then
            for _, tpl in ipairs(PREVIEW_POOL) do
                previewIconByKey[tpl.key] = tpl.icon
            end
            if #rawKeys == 0 then
                for _, tpl in ipairs(PREVIEW_POOL) do
                    rawKeys[#rawKeys + 1] = tpl.key
                end
                table.sort(rawKeys)
            end
        end
        for _, k in ipairs(rawKeys) do
            if k ~= focusedKey then
                keys[#keys + 1] = k
            end
        end

        local slots = {}
        local count = math.min(#keys, maxSlots)
        for i = 1, count do
            local key = keys[i]
            local active = activeByKey[key]
            local row = P.byKey[key]
            local slotIndex = startAtBottom and (maxSlots - i + 1) or i
            if active then
                slots[slotIndex] = {
                    key = key,
                    spellID = active.spellID,
                    icon = active.icon or (row and row.icon) or previewIconByKey[key] or 134400,
                    start = active.start,
                    duration = active.duration,
                    expiresAt = active.expiresAt,
                    durationObj = active.durationObj,
                    isReady = false,
                }
            else
                slots[slotIndex] = {
                    key = key,
                    spellID = row and row.id or nil,
                    icon = (row and row.icon) or previewIconByKey[key] or 134400,
                    isReady = true,
                }
            end
        end
        return slots, count
    end

    local list = {}
    for _, entry in ipairs(source) do
        if entry.key ~= focusedKey and (not entry.expiresAt or entry.expiresAt > now + 0.02) then
            list[#list + 1] = entry
        end
    end
    local stackOutward = db and db.stackOutward == true
    table.sort(list, function(a, b)
        if stackOutward then
            return (a.seq or 0) < (b.seq or 0)
        end
        return (a.seq or 0) > (b.seq or 0)
    end)
    local slots = {}
    local count = math.min(#list, maxSlots)
    for i = 1, count do
        local slotIndex = startAtBottom and (maxSlots - i + 1) or i
        local entry = list[i]
        if not entry.spellID and entry.key and P.byKey[entry.key] then
            entry.spellID = P.byKey[entry.key].id
        end
        slots[slotIndex] = entry
    end
    return slots, count
end

-- Action-bar hotkey discovery for cooldown slots (exact spell ID preferred, family name fallback).
local ACTION_BAR_GROUPS = {
    { prefix = "ActionButton",             count = 12, binding = "ACTIONBUTTON" },
    { prefix = "MultiBarBottomLeftButton", count = 12, binding = "MULTIACTIONBAR1BUTTON" },
    { prefix = "MultiBarBottomRightButton",count = 12, binding = "MULTIACTIONBAR2BUTTON" },
    { prefix = "MultiBarRightButton",      count = 12, binding = "MULTIACTIONBAR3BUTTON" },
    { prefix = "MultiBarLeftButton",       count = 12, binding = "MULTIACTIONBAR4BUTTON" },
    { prefix = "MultiBar5Button",          count = 12, binding = "MULTIACTIONBAR5BUTTON" },
    { prefix = "MultiBar6Button",          count = 12, binding = "MULTIACTIONBAR6BUTTON" },
    { prefix = "MultiBar7Button",          count = 12, binding = "MULTIACTIONBAR7BUTTON" },
    { prefix = "BonusActionButton",        count = 12, binding = "ACTIONBUTTON" },
    { prefix = "OverrideActionBarButton",  count = 6,  binding = "OVERRIDEACTIONBARBUTTON" },
}

local hotkeyByID = {}
local hotkeyByKey = {}
local actionSlotByID = {}
local actionSlotByKey = {}
P.hotkeysDirty = true

local function ShortenHotkey(raw)
    if not Text(raw) then return nil end
    local s = raw:upper()
    if s == "●" or (Text(_G.RANGE_INDICATOR) and raw == _G.RANGE_INDICATOR) then return nil end
    s = s:gsub("SHIFT%-", "S-")
    s = s:gsub("CTRL%-", "C-")
    s = s:gsub("ALT%-", "A-")
    s = s:gsub("MOUSEWHEELUP", "MWU")
    s = s:gsub("MOUSEWHEELDOWN", "MWD")
    s = s:gsub("NUMPADMULTIPLY", "N*")
    s = s:gsub("NUMPADDIVIDE", "N/")
    s = s:gsub("NUMPADPLUS", "N+")
    s = s:gsub("NUMPADMINUS", "N-")
    s = s:gsub("NUMPADDECIMAL", "N.")
    s = s:gsub("NUMPAD", "N")
    s = s:gsub("BUTTON(%d+)", "M%1")
    s = s:gsub("MIDDLEMOUSE", "M3")
    s = s:gsub("PAGEUP", "PU")
    s = s:gsub("PAGEDOWN", "PD")
    s = s:gsub("BACKSPACE", "BS")
    s = s:gsub("DELETE", "Del")
    s = s:gsub("INSERT", "Ins")
    s = s:gsub("SPACE", "Spc")
    s = s:gsub("CAPSLOCK", "CL")
    s = s:gsub("HOME", "Hm")
    s = s:gsub("END", "End")
    s = s:gsub("TAB", "Tab")
    s = s:gsub("ESCAPE", "Esc")
    return s
end
P.ShortenHotkey = ShortenHotkey

local function ResolveButtonSpell(button)
    local slot = button.action
    if not Integer(slot) and type(button.GetAttribute) == "function" then
        slot = Read(button.GetAttribute, button, "action")
    end
    if not Integer(slot) or slot <= 0 or type(GetActionInfo) ~= "function" then return nil end
    local kind, id = Read(GetActionInfo, slot)
    if not Text(kind) or not Integer(id) then return nil end
    local spell
    if kind == "spell" then
        spell = id
    elseif kind == "macro" then
        if C_ActionBar and type(C_ActionBar.GetSpell) == "function" then
            spell = Read(C_ActionBar.GetSpell, slot)
        end
        if not Integer(spell) or spell <= 0 then
            if C_Macro and type(C_Macro.GetMacroSpell) == "function" then
                spell = Read(C_Macro.GetMacroSpell, id)
            elseif type(GetMacroSpell) == "function" then
                spell = Read(GetMacroSpell, id)
            end
        end
    end
    if not Integer(spell) or spell <= 0 then return nil end
    if C_Spell and type(C_Spell.GetOverrideSpell) == "function" then
        local ov = Read(C_Spell.GetOverrideSpell, spell)
        if Integer(ov) and ov > 0 then spell = ov end
    end
    return spell, slot
end

local function ResolveButtonHotkey(button, defaultBinding)
    local bindCmd = (Text(button.bindingAction) and button.bindingAction) or defaultBinding
    if Text(bindCmd) and type(GetBindingKey) == "function" then
        local k1 = Read(GetBindingKey, bindCmd)
        if Text(k1) then
            local short = ShortenHotkey(k1)
            if short then return short end
        end
    end
    local hk = button.HotKey
    if hk and type(hk.GetText) == "function" then
        local txt = Read(hk.GetText, hk)
        if Text(txt) then
            local short = ShortenHotkey(txt)
            if short then return short end
        end
    end
    return nil
end

function P.RebuildHotkeyMap()
    for k in pairs(hotkeyByID) do hotkeyByID[k] = nil end
    for k in pairs(hotkeyByKey) do hotkeyByKey[k] = nil end
    for k in pairs(actionSlotByID) do actionSlotByID[k] = nil end
    for k in pairs(actionSlotByKey) do actionSlotByKey[k] = nil end
    P.hotkeysDirty = false
    for _, grp in ipairs(ACTION_BAR_GROUPS) do
        for idx = 1, grp.count do
            local btn = _G[grp.prefix .. idx]
            if btn and not (btn.IsForbidden and Read(btn.IsForbidden, btn) == true) then
                local spell, slot = ResolveButtonSpell(btn)
                if spell then
                    local key = P.byID[spell]
                    if not Text(key) then
                        local name = ReadSpellInfo(spell)
                        key = name
                    end
                    if Integer(slot) and slot > 0 then
                        if not actionSlotByID[spell] then actionSlotByID[spell] = slot end
                        if Text(key) and not actionSlotByKey[key] then
                            actionSlotByKey[key] = slot
                        end
                    end
                    local hk = ResolveButtonHotkey(btn, grp.binding .. idx)
                    if hk then
                        if not hotkeyByID[spell] then hotkeyByID[spell] = hk end
                        if Text(key) and not hotkeyByKey[key] then
                            hotkeyByKey[key] = hk
                        end
                    end
                end
            end
        end
    end
end

function P.GetSpellActionSlot(spellID, key)
    if P.hotkeysDirty then P.RebuildHotkeyMap() end
    if Integer(spellID) and actionSlotByID[spellID] then return actionSlotByID[spellID] end
    if Text(key) and actionSlotByKey[key] then return actionSlotByKey[key] end
    return nil
end

function P.GetSpellHotkey(spellID, key)
    if P.hotkeysDirty then P.RebuildHotkeyMap() end
    if Integer(spellID) and hotkeyByID[spellID] then return hotkeyByID[spellID] end
    if Text(key) and hotkeyByKey[key] then return hotkeyByKey[key] end
    if Text(key) and type(GetBindingKey) == "function" then
        local direct = Read(GetBindingKey, "SPELL " .. key)
        if Text(direct) then return ShortenHotkey(direct) end
    end
    return nil
end

function P.SetFocusedSpell(key)
    if not P.db then return end
    P.db.focusedSpell = Text(key) and key or ""
    P.SyncCooldowns()
    if P.RefreshHUD then P.RefreshHUD() end
    if P.SyncVisibility then P.SyncVisibility() end
    if P.RefreshSettings then P.RefreshSettings() end
end

function P.ToggleFocusedSpell(key)
    if not P.db or not Text(key) then return end
    if P.db.focusedSpell == key then
        P.SetFocusedSpell("")
    else
        P.SetFocusedSpell(key)
    end
end

function P.SetSpellSelected(key, selected)
    if not P.db or not Text(key) then return end
    if selected then
        P.db.selectedSpells[key] = true
    else
        P.db.selectedSpells[key] = nil
    end
    P.SyncCooldowns()
    if P.RefreshHUD then P.RefreshHUD() end
    if P.RefreshSettings then P.RefreshSettings() end
end

function P.ToggleSpellSelected(key)
    if not P.db or not Text(key) then return end
    P.SetSpellSelected(key, not (P.db.selectedSpells[key] == true))
end

function P.SelectAllCooldownSpells()
    if not P.db then return end
    for _, spell in ipairs(P.spells) do
        if (spell.baseCooldown or 0) > GCD_THRESHOLD then
            P.db.selectedSpells[spell.key] = true
        end
    end
    P.SyncCooldowns()
    if P.RefreshHUD then P.RefreshHUD() end
    if P.RefreshSettings then P.RefreshSettings() end
end

function P.ClearSelectedSpells()
    if not P.db then return end
    P.db.selectedSpells = {}
    P.activeCooldowns = {}
    if P.RefreshHUD then P.RefreshHUD() end
    if P.SyncVisibility then P.SyncVisibility() end
    if P.RefreshSettings then P.RefreshSettings() end
end

function P.GetSelectedSpellList()
    local out = {}
    if not P.db then return out end
    for key, on in pairs(P.db.selectedSpells) do
        if on == true then out[#out + 1] = key end
    end
    table.sort(out)
    return out
end

function P.SetOption(key, value)
    if not P.db then return end
    if key == "enabled" or key == "locked" or key == "autoHideOOC" or key == "showOnlyWhenActive"
        or key == "horizontalMode" or key == "alwaysShowSpells" or key == "readyGlow"
        or key == "startAtBottom" or key == "stackOutward" or key == "cooldownsOnly" then
        P.db[key] = value == true
    elseif key == "forceCentered" then
        local on = value == true
        if on and P.db.forceCentered ~= true then
            if P.CaptureVerticalCenterOffset then P.CaptureVerticalCenterOffset() end
            P.db.point = "CENTER"
            P.db.relativePoint = "CENTER"
            P.db.x = P.db.centerOffset or 0
        end
        P.db.forceCentered = on
    elseif key == "viewMode" then
        if not Number(value) then return end
        P.db.viewMode = math.max(1, math.min(3, math.floor(value + 0.5)))
        P.SyncCooldowns()
    elseif key == "centerOffset" then
        if not Number(value) then return end
        P.db.centerOffset = math.max(-600, math.min(600, math.floor((value / 5) + 0.5) * 5))
        if P.db.forceCentered == true then
            P.db.x = P.db.centerOffset
        end
    elseif key == "podBorderColor" then
        if not Text(value) then return end
        local lower = value:lower()
        if lower == "gray" then lower = "grey" end
        if not VALID_BORDER_COLORS[lower] then return end
        P.db.podBorderColor = lower
    elseif key == "iconBorderStyle" then
        if not Text(value) then return end
        local lower = value:lower()
        if lower == "none" or lower == "off" then lower = "hidden"
        elseif lower == "grey" or lower == "gray" then lower = "gunmetal" end
        if not VALID_ICON_BORDER_STYLES[lower] then return end
        P.db.iconBorderStyle = lower
    elseif key == "focusedSpell" then
        P.SetFocusedSpell(value)
        return
    elseif key == "maxSlots" then
        if not Number(value) then return end
        P.db.maxSlots = math.max(3, math.min(10, math.floor(value + 0.5)))
    elseif key == "scale" then
        if not Number(value) then return end
        P.db.scale = math.max(0.5, math.min(2.0, math.floor(value * 100 + 0.5) / 100))
    elseif key == "buttonPadding" then
        if not Number(value) then return end
        P.db.buttonPadding = math.max(0, math.min(10, math.floor(value + 0.5)))
    elseif key == "iconSpacing" then
        if not Number(value) then return end
        P.db.iconSpacing = math.max(0, math.min(20, math.floor(value + 0.5)))
    elseif key == "cooldownFontSize" then
        if not Number(value) then return end
        P.db.cooldownFontSize = math.max(8, math.min(24, math.floor(value + 0.5)))
    elseif key == "castCountFontSize" or key == "hotkeyFontSize" then
        if not Number(value) then return end
        P.db[key] = math.max(6, math.min(20, math.floor(value + 0.5)))
    elseif key == "fadeIn" or key == "fadeOut" then
        if not Number(value) then return end
        P.db[key] = math.max(0, math.min(2.0, math.floor(value * 100 + 0.5) / 100))
    end
    if P.SyncDriverTick then P.SyncDriverTick() end
    if P.ApplyLayout then P.ApplyLayout() end
    if P.RefreshPodBorders then P.RefreshPodBorders() end
    if P.ApplyTextSizes then P.ApplyTextSizes() end
    if P.SyncVisibility then P.SyncVisibility() end
    if P.RefreshHUD then P.RefreshHUD() end
    if P.RefreshSettings then P.RefreshSettings() end
end

function P.ResetPosition()
    if not P.db then return end
    P.db.point = DEFAULTS.point
    P.db.relativePoint = DEFAULTS.relativePoint
    P.db.x = DEFAULTS.x
    P.db.y = DEFAULTS.y
    P.db.centerOffset = 0
    if P.ApplyPosition then P.ApplyPosition() end
    if P.RefreshSettings then P.RefreshSettings() end
end

local function RegisterWithHub()
    local hub = _G.ArchmageX
    if hub and type(hub.Register) == "function" then
        hub:Register("PaladinHUD", {
            title = "Paladin HUD",
            version = P.version,
            alias = "phud",
            category = "casting",
            icon = "Interface\\AddOns\\ArchmageX\\Modules\\PaladinHUD\\Icon",
            description = "Vertical or horizontal Paladin HUD showing active Seal duration and spell cooldowns.",
            isEnabled = function() return P.db and P.db.enabled == true or false end,
            setEnabled = function(v) P.SetOption("enabled", v == true) end,
            open = function() if P.OpenSettings then P.OpenSettings() end end,
            settings = function() if P.OpenSettings then P.OpenSettings() end end,
        })
    end
end

local function HandleSlash(msg)
    local cmd, rest = (msg or ""):lower():match("^%s*(%S*)%s*(.-)%s*$")
    cmd = cmd or ""
    if cmd == "lock" then
        P.SetOption("locked", true); Say("Position locked.")
    elseif cmd == "unlock" then
        P.SetOption("locked", false); Say("Position unlocked. Drag the vertical bar to move it.")
    elseif cmd == "preview" or cmd == "test" then
        P.SetPreview(not P.preview)
        Say("Preview mode " .. (P.preview and "enabled." or "disabled."))
    elseif cmd == "reset" then
        P.ResetPosition(); Say("Position reset.")
    elseif cmd == "mode" then
        local num = tonumber(rest)
        if not Number(num) or num < 1 or num > 3 then
            Say("Usage: /phud mode <1|2|3>")
            return
        end
        P.SetOption("viewMode", num)
        Say("View mode set to Mode " .. tostring(P.db and P.db.viewMode or 1) .. ".")
    elseif cmd == "center" then
        if rest == "on" then P.SetOption("forceCentered", true)
        elseif rest == "off" then P.SetOption("forceCentered", false)
        else P.SetOption("forceCentered", not (P.db and P.db.forceCentered)) end
        Say("Force Centered " .. ((P.db and P.db.forceCentered) and "enabled." or "disabled."))
    elseif cmd == "offset" then
        local num = tonumber(rest)
        if not Number(num) then
            Say("Usage: /phud offset <-600..600> (ticks of 5)")
            return
        end
        P.SetOption("centerOffset", num)
        Say("Center X offset set to " .. tostring(P.db and P.db.centerOffset or 0) .. "px.")
    elseif cmd == "border" then
        local b = (rest or ""):lower()
        if b == "gray" then b = "grey" end
        if not VALID_BORDER_COLORS[b] then
            Say("Usage: /phud border <gold|grey|theme>")
            return
        end
        P.SetOption("podBorderColor", b)
        Say("Pod border color set to " .. b .. ".")
    elseif cmd == "iconborder" then
        local b = (rest or ""):lower()
        if b == "none" or b == "off" then b = "hidden"
        elseif b == "grey" or b == "gray" then b = "gunmetal" end
        if not VALID_ICON_BORDER_STYLES[b] then
            Say("Usage: /phud iconborder <theme|white|gunmetal|hidden>")
            return
        end
        P.SetOption("iconBorderStyle", b)
        Say("Center icon border set to " .. b .. ".")
    elseif cmd == "focus" then
        if rest == "" or rest == "clear" or rest == "none" then
            P.SetFocusedSpell("")
            Say("Focused spell cleared.")
            return
        end
        local matched
        for _, sp in ipairs(P.spells or {}) do
            if sp.key:lower() == rest then matched = sp.key; break end
        end
        if not matched then
            for _, sp in ipairs(P.spells or {}) do
                if sp.key:lower():find(rest, 1, true) then matched = sp.key; break end
            end
        end
        if not matched then
            Say("No Paladin spell matched '" .. rest .. "'.")
            return
        end
        P.SetFocusedSpell(matched)
        Say("Focused spell set to " .. matched .. ".")
    elseif cmd == "padding" then
        local num = tonumber(rest)
        if not Number(num) then
            Say("Usage: /phud padding <0-10> (pixels)")
            return
        end
        P.SetOption("buttonPadding", num)
        Say("Button padding set to " .. tostring(P.db and P.db.buttonPadding or 1) .. "px.")
    elseif cmd == "spacing" or cmd == "gap" then
        local num = tonumber(rest)
        if not Number(num) then
            Say("Usage: /phud spacing <0-20> (active while Always Show Selected Spells is on)")
            return
        end
        P.SetOption("iconSpacing", num)
        Say("Always-Show icon spacing set to " .. tostring(P.db and P.db.iconSpacing or 4) .. "px.")
    elseif cmd == "cdsize" or cmd == "countsize" or cmd == "hotkeysize" then
        local num = tonumber(rest)
        local optKey = (cmd == "cdsize") and "cooldownFontSize" or ((cmd == "countsize") and "castCountFontSize" or "hotkeyFontSize")
        local label = (cmd == "cdsize") and "Cooldown text" or ((cmd == "countsize") and "Cast count text" or "Hotkey text")
        local rangeTxt = (cmd == "cdsize") and "<8-24>" or "<6-20>"
        if not Number(num) then
            Say("Usage: /phud " .. cmd .. " " .. rangeTxt)
            return
        end
        P.SetOption(optKey, num)
        Say(label .. " size set to " .. tostring(P.db and P.db[optKey]) .. "px.")
    elseif cmd == "fadein" or cmd == "fadeout" then
        local num = tonumber(rest)
        if not Number(num) then
            Say("Usage: /phud " .. cmd .. " <0-2> (0 = instant)")
            return
        end
        local optKey = (cmd == "fadein") and "fadeIn" or "fadeOut"
        local label = (cmd == "fadein") and "Fade-in" or "Fade-out"
        P.SetOption(optKey, num)
        local v = P.db and P.db[optKey] or 0
        Say(v <= 0 and (label .. " time set to Instant.") or string.format("%s time set to %.2fs.", label, v))
    elseif cmd == "on" then
        P.SetOption("enabled", true); Say("Enabled.")
    elseif cmd == "off" then
        P.SetOption("enabled", false); Say("Disabled.")
    else
        if P.OpenSettings then P.OpenSettings() end
    end
end

SLASH_PALADINHUD1 = "/phud"
SLASH_PALADINHUD2 = "/paladinhud"
SlashCmdList.PALADINHUD = HandleSlash

local events = CreateFrame("Frame")
P.eventFrame = events
local targetEvents = CreateFrame("Frame")
P.targetEventFrame = targetEvents
targetEvents:SetScript("OnEvent", function(_, _, unit)
    if not P.db then return end
    if (unit == nil or (Public(unit) and unit == "target")) and P.db.enabled and (P.IsPaladin() or P.preview) and P.RefreshSlotPowerOverlays then
        P.RefreshSlotPowerOverlays()
    end
end)
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(self, event, arg1, arg2, arg3)
    if event == "ADDON_LOADED" then
        if arg1 == ADDON or arg1 == "ArchmageX" or arg1 == "PaladinHUD" then
            if not P.db then
                NormalizeDB()
                if P.InitHUD then P.InitHUD() end
                for _, ev in ipairs({
                    "PLAYER_ENTERING_WORLD", "SPELLS_CHANGED", "LEARNED_SPELL_IN_TAB",
                    "SPELL_DATA_LOAD_RESULT", "SPELL_UPDATE_COOLDOWN",
                    "SPELL_UPDATE_USABLE", "ACTIONBAR_UPDATE_USABLE",
                    "PLAYER_TARGET_CHANGED",
                    "UPDATE_BINDINGS", "ACTIONBAR_SLOT_CHANGED", "ACTIONBAR_PAGE_CHANGED",
                    "UPDATE_BONUS_ACTIONBAR", "UPDATE_OVERRIDE_ACTIONBAR", "UPDATE_MACROS",
                    "BAG_UPDATE_DELAYED", "SPELL_UPDATE_USES",
                    "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "WORLD_MAP_CLOSE",
                }) do
                    pcall(self.RegisterEvent, self, ev)
                end
                for _, uev in ipairs({
                    "UNIT_SPELLCAST_SUCCEEDED", "UNIT_AURA",
                    "UNIT_POWER_FREQUENT", "UNIT_POWER_UPDATE", "UNIT_MAXPOWER", "UNIT_DISPLAYPOWER",
                }) do
                    local ok = pcall(self.RegisterUnitEvent, self, uev, "player")
                    if not ok then pcall(self.RegisterEvent, self, uev) end
                end
                for _, tev in ipairs({ "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_FLAGS" }) do
                    local ok = pcall(targetEvents.RegisterUnitEvent, targetEvents, tev, "target")
                    if not ok then pcall(targetEvents.RegisterEvent, targetEvents, tev) end
                end
            end
            RegisterWithHub()
            if P.SyncDriverTick then P.SyncDriverTick() end
            if P.SyncTheme then P.SyncTheme() end
        end
        return
    end
    if not P.db then return end
    if event == "PLAYER_ENTERING_WORLD" then
        combatActive = (Read(InCombatLockdown) == true) or (Read(UnitAffectingCombat, "player") == true)
        P.hotkeysDirty = true
        P.RebuildSpellbook()
        if P.HookWorldMap then P.HookWorldMap() end
        if P.EnsureNativeSeal then P.EnsureNativeSeal() end
        P.SyncCooldowns()
        if P.ApplyLayout then P.ApplyLayout() end
        if P.SyncDriverTick then P.SyncDriverTick() end
        if P.SyncVisibility then P.SyncVisibility(true) end
        if P.RefreshHUD then P.RefreshHUD() end
    elseif event == "SPELLS_CHANGED" or event == "LEARNED_SPELL_IN_TAB" then
        P.hotkeysDirty = true
        P.RebuildSpellbook()
        P.SyncCooldowns()
    elseif event == "UPDATE_BINDINGS" or event == "ACTIONBAR_SLOT_CHANGED" or event == "ACTIONBAR_PAGE_CHANGED"
        or event == "UPDATE_BONUS_ACTIONBAR" or event == "UPDATE_OVERRIDE_ACTIONBAR" or event == "UPDATE_MACROS" then
        P.hotkeysDirty = true
        if P.db.enabled and (P.IsPaladin() or P.preview) and P.RefreshSlotPowerOverlays then
            P.RefreshSlotPowerOverlays()
        end
    elseif event == "UNIT_POWER_FREQUENT" or event == "UNIT_POWER_UPDATE"
        or event == "UNIT_MAXPOWER" or event == "UNIT_DISPLAYPOWER" then
        if Public(arg1) and arg1 == "player" and P.db.enabled and (P.IsPaladin() or P.preview) and P.RefreshSlotPowerOverlays then
            P.RefreshSlotPowerOverlays()
        end
    elseif event == "SPELL_UPDATE_USABLE" or event == "ACTIONBAR_UPDATE_USABLE"
        or event == "PLAYER_TARGET_CHANGED"
        or event == "BAG_UPDATE_DELAYED" or event == "SPELL_UPDATE_USES" then
        if P.db.enabled and (P.IsPaladin() or P.preview) and P.RefreshSlotPowerOverlays then
            P.RefreshSlotPowerOverlays()
        end
    elseif event == "SPELL_DATA_LOAD_RESULT" then
        if Integer(arg1) and requests[arg1] == "pending" then
            requests[arg1] = "done"
            if Public(arg2) and arg2 ~= false then P.RebuildSpellbook() end
        end
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        if Public(arg1) and arg1 == "player" then
            P.OnSpellCastSucceeded(arg3)
        end
    elseif event == "SPELL_UPDATE_COOLDOWN" then
        P.SyncCooldowns()
    elseif event == "UNIT_AURA" then
        if Public(arg1) and arg1 == "player" then
            P.ObserveSealAuraUpdate(arg2)
            if P.RefreshSeal then P.RefreshSeal() end
            if P.SyncVisibility then P.SyncVisibility() end
        end
    elseif event == "PLAYER_REGEN_DISABLED" then
        combatActive = true
        if P.SyncVisibility then P.SyncVisibility() end
    elseif event == "PLAYER_REGEN_ENABLED" then
        combatActive = false
        if P.sealIDsDirty and P.RebuildNativeSeal then P.RebuildNativeSeal() end
        if P.pendingCombatSync then
            P.pendingCombatSync = false
            if P.ApplyLayout then P.ApplyLayout() end
            if P.RefreshPodBorders then P.RefreshPodBorders() end
            if P.ApplyTextSizes then P.ApplyTextSizes() end
            if P.RefreshHUD then P.RefreshHUD() end
        end
        P.SyncCooldowns()
        if P.SyncVisibility then P.SyncVisibility() end
    elseif event == "WORLD_MAP_CLOSE" then
        if P.SyncVisibility then P.SyncVisibility() end
    end
end)

local elapsedAccum = 0
local function OnDriverUpdate(_, dt)
    if not P.db or not P.db.enabled then return end
    elapsedAccum = elapsedAccum + (dt or 0)
    if elapsedAccum < 0.10 then return end
    elapsedAccum = 0
    if P.preview then
        local now = Read(GetTime) or 0
        for i = #previewCooldowns, 1, -1 do
            if previewCooldowns[i].expiresAt <= now then
                table.remove(previewCooldowns, i)
            end
        end
        if P.RefreshHUD then P.RefreshHUD() end
        return
    end
    if not P.IsPaladin() then return end
    if #P.activeCooldowns > 0 then
        P.SyncCooldowns()
        if P.RefreshHUD then P.RefreshHUD() end
    else
        if P.RefreshSeal then P.RefreshSeal() end
        if (P.db.alwaysShowSpells == true or P.db.viewMode == 3) and P.RefreshSlotPowerOverlays then
            P.RefreshSlotPowerOverlays()
        end
    end
    if P.db.showOnlyWhenActive == true and P.SyncVisibility then
        P.SyncVisibility()
    end
end

function P.SyncDriverTick()
    if P.db and P.db.enabled and (P.IsPaladin() or P.preview) then
        if events:GetScript("OnUpdate") ~= OnDriverUpdate then
            elapsedAccum = 0
            events:SetScript("OnUpdate", OnDriverUpdate)
        end
    else
        elapsedAccum = 0
        if events:GetScript("OnUpdate") ~= nil then
            events:SetScript("OnUpdate", nil)
        end
    end
end
