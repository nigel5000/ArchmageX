local ADDON, _AMX = ...; local R = _AMX and _AMX.Module and _AMX.Module("RollManager") or _AMX
local floor, max, min = math.floor, math.max, math.min

R.version = "0.1.14"
R.title = "Roll Manager"
R.icon = "Interface\\AddOns\\ArchmageX\\Modules\\RollManager\\Icon"

local function Public(v)
    return not (issecretvalue and issecretvalue(v))
end
local function Text(v)
    return Public(v) and type(v) == "string" and v ~= ""
end
local function Number(v)
    return Public(v) and type(v) == "number" and v == v and v > -math.huge and v < math.huge
end
local function Table(v)
    return Public(v) and type(v) == "table"
end
local function Read(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c, d, e, f, g, h, i, j, k, l, m, n, o, p = pcall(fn, ...)
    if not ok then return nil end
    return a, b, c, d, e, f, g, h, i, j, k, l, m, n, o, p
end
R.Public, R.Text, R.Number, R.Table, R.Read = Public, Text, Number, Table, Read

local function Now()
    return type(GetTime) == "function" and GetTime() or 0
end
local function WallTime()
    return type(time) == "function" and time() or 0
end
R.Now = Now

local DEFAULTS = {
    enabled = true,
    popupInGroup = true,
    popupSolo = false,
    outOfCombatBigOnly = true,
    alwaysShowMini = true,
    autoCloseFinished = false,
    autoCloseDelay = 5,
    hideBlizzardFrames = true,
    showTimerBar = true,
    showBoPBadge = true,
    showDisenchant = false,
    autoConfirmBoP = false,
    fadeCompleted = true,
    hideCompleted = true,
    autoSelectNewest = true,
    compactRows = false,
    compactMini = false,
    classColorNames = true,
    showTallyBar = true,
    showPassedMembers = true,
    sortByRoll = true,
    showOffline = true,
    locked = false,
    miniLocked = true,
    closeMiniOnFull = false,
    escapeCloses = true,
    fullScale = 1.0,
    miniScale = 1.0,
    settingsScale = 1.0,
    point = "CENTER",
    x = 0,
    y = 0,
    miniPoint = "BOTTOM",
    miniX = 0,
    miniY = 230,
    -- Autopass rules (ALL default OFF)
    autopassPoor = false,
    autopassCommon = false,
    autopassUncommon = false,
    autopassRare = false,
    autopassEpic = false,
    autopassLegendary = false,
    autopassCrafting = false,
    autopassJunk = false,
    autopassFood = false,
    autopassWater = false,
    autopassLockboxes = false,
    autopassWrits = false,
    autopassCrates = false,
    autopassLowLevel = false,
    autopassLevelGap = 12,
    -- AutoGreed rules (ALL default OFF; overrides Autopass on conflict)
    autogreedPoor = false,
    autogreedCommon = false,
    autogreedUncommon = false,
    autogreedRare = false,
    autogreedEpic = false,
    autogreedLegendary = false,
    autogreedCrafting = false,
    autogreedJunk = false,
    autogreedFood = false,
    autogreedWater = false,
    autogreedLockboxes = false,
    autogreedWrits = false,
    autogreedCrates = false,
    autogreedLowLevel = false,
    autogreedLevelGap = 12,
}
R.DEFAULTS = DEFAULTS

R.ROLL_PASS = 0
R.ROLL_NEED = 1
R.ROLL_GREED = 2
R.ROLL_DE = 3

R.currentRolls = {}
R.selectedKey = nil
local nextSeq = 0
local testRollCounter = 900000
local autoCloseToken = 0
local lastGroupKind = "SOLO"
local lastGroupSignature = ""
local hadGroup = false

local function StripRealm(name)
    if not Text(name) then return nil end
    local s = name:gsub("^%s+", ""):gsub("%s+$", "")
    -- Unwrap player hyperlink or color escapes if present
    local linkInner = s:match("|Hplayer:[^|]+|h%[?([^%]|]+)%]?|h")
    if linkInner and linkInner ~= "" then s = linkInner end
    s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn[^:]+:", ""):gsub("|r", "")
    s = s:gsub("%s*%(%*%)%s*$", "")
    local base = s:match("^([^%-]+)")
    s = (base and base ~= "") and base or s
    s = s:gsub("^%s+", ""):gsub("%s+$", ""):gsub("%.$", "")
    return s ~= "" and s or nil
end
R.StripRealm = StripRealm

local function PlayerName()
    local n = Read(UnitName, "player")
    return Text(n) and StripRealm(n) or "Player"
end
local function PlayerClass()
    local _, token = Read(UnitClass, "player")
    return Text(token) and token or "MAGE"
end
local function CurrentZone()
    local z = Read(GetRealZoneText) or Read(GetZoneText)
    return Text(z) and z or "Unknown"
end

local function CharKey()
    local guid = Read(UnitGUID, "player")
    if Text(guid) then return guid end
    return PlayerName()
end

function R.HasEnchanting()
    -- 1. Classic skill lines (WoW Forever 16001)
    if type(GetNumSkillLines) == "function" and type(GetSkillLineInfo) == "function" then
        local n = Read(GetNumSkillLines)
        if Number(n) and n > 0 then
            for i = 1, n do
                local name, isHeader, _, rank = Read(GetSkillLineInfo, i)
                if not (Public(isHeader) and isHeader == true) and Text(name)
                    and name:lower():find("enchanting", 1, true)
                    and (not Number(rank) or rank >= 1) then
                    return true
                end
            end
        end
    end
    -- 2. Modern professions API fallback
    if type(GetProfessions) == "function" and type(GetProfessionInfo) == "function" then
        local p1, p2 = Read(GetProfessions)
        for _, idx in ipairs({ p1, p2 }) do
            if Number(idx) then
                local name, _, rank, _, _, _, skillLine = Read(GetProfessionInfo, idx)
                if (Number(skillLine) and skillLine == 333)
                    or (Text(name) and name:lower():find("enchanting", 1, true) and (not Number(rank) or rank >= 1)) then
                    return true
                end
            end
        end
    end
    -- 3. Disenchant spellbook fallback (spell ID 13262)
    if type(IsPlayerSpell) == "function" and Read(IsPlayerSpell, 13262) == true then return true end
    if type(IsSpellKnown) == "function" and Read(IsSpellKnown, 13262) == true then return true end
    return false
end

function R.IsDisenchantShown()
    if R.db and Table(R.db.showDisenchantByChar) then
        local ov = R.db.showDisenchantByChar[CharKey()]
        if Public(ov) and type(ov) == "boolean" then
            return ov
        end
    end
    return R.HasEnchanting()
end

R.AUTOPASS_BINDS = {
    { key = "bop", label = "BoP" },
    { key = "boe", label = "BoE" },
}
R.AUTOPASS_RARITIES = {
    { q = 1, label = "Common" },
    { q = 2, label = "Uncommon" },
    { q = 3, label = "Rare" },
    { q = 4, label = "Epic" },
    { q = 5, label = "Legendary" },
}
R.AUTOPASS_ARMOR_TYPES = {
    { key = "cloth",   label = "Cloth",   tag = "Cloth",   subClassID = 1, sub = "cloth" },
    { key = "leather", label = "Leather", tag = "Leather", subClassID = 2, sub = "leather" },
    { key = "mail",    label = "Mail",    tag = "Mail",    subClassID = 3, sub = "mail" },
    { key = "plate",   label = "Plate",   tag = "Plate",   subClassID = 4, sub = "plate" },
    { key = "shield",  label = "Shields", tag = "Shield",  subClassID = 6, sub = "shields" },
}
R.AUTOPASS_WEAPON_TYPES = {
    { key = "axe1h",    label = "1H Axes",      tag = "1H Axe",    subClassID = 0,  sub = "one-handed axes" },
    { key = "axe2h",    label = "2H Axes",      tag = "2H Axe",    subClassID = 1,  sub = "two-handed axes" },
    { key = "mace1h",   label = "1H Maces",     tag = "1H Mace",   subClassID = 4,  sub = "one-handed maces" },
    { key = "mace2h",   label = "2H Maces",     tag = "2H Mace",   subClassID = 5,  sub = "two-handed maces" },
    { key = "sword1h",  label = "1H Swords",    tag = "1H Sword",  subClassID = 7,  sub = "one-handed swords" },
    { key = "sword2h",  label = "2H Swords",    tag = "2H Sword",  subClassID = 8,  sub = "two-handed swords" },
    { key = "dagger",   label = "Daggers",      tag = "Dagger",    subClassID = 15, sub = "daggers" },
    { key = "fist",     label = "Fist Weapons", tag = "Fist",      subClassID = 13, sub = "fist weapons" },
    { key = "polearm",  label = "Polearms",     tag = "Polearm",   subClassID = 6,  sub = "polearms" },
    { key = "staff",    label = "Staves",       tag = "Staff",     subClassID = 10, sub = "staves" },
    { key = "bow",      label = "Bows",         tag = "Bow",       subClassID = 2,  sub = "bows" },
    { key = "crossbow", label = "Crossbows",    tag = "Crossbow",  subClassID = 18, sub = "crossbows" },
    { key = "gun",      label = "Guns",         tag = "Gun",       subClassID = 3,  sub = "guns" },
    { key = "wand",     label = "Wands",        tag = "Wand",      subClassID = 19, sub = "wands" },
    { key = "thrown",   label = "Thrown",       tag = "Thrown",    subClassID = 16, sub = "thrown" },
}
R.AUTOPASS_RECIPE_TYPES = {
    { key = "alchemy",        label = "Alchemy Recipes",        tag = "Alchemy",        subClassID = 6, sub = "alchemy" },
    { key = "blacksmithing",  label = "Blacksmithing Recipes",  tag = "Blacksmithing",  subClassID = 4, sub = "blacksmithing" },
    { key = "cooking",        label = "Cooking Recipes",        tag = "Cooking",        subClassID = 5, sub = "cooking" },
    { key = "enchanting",     label = "Enchanting Recipes",     tag = "Enchanting",     subClassID = 8, sub = "enchanting" },
    { key = "engineering",    label = "Engineering Recipes",    tag = "Engineering",    subClassID = 3, sub = "engineering" },
    { key = "firstaid",       label = "First Aid Recipes",      tag = "First Aid",      subClassID = 7, sub = "first aid" },
    { key = "leatherworking", label = "Leatherworking Recipes", tag = "Leatherworking", subClassID = 1, sub = "leatherworking" },
    { key = "tailoring",      label = "Tailoring Recipes",      tag = "Tailoring",      subClassID = 2, sub = "tailoring" },
}

local ARMOR_BY_SUBID, ARMOR_BY_SUB = {}, {}
for _, spec in ipairs(R.AUTOPASS_ARMOR_TYPES) do
    ARMOR_BY_SUBID[spec.subClassID] = spec
    ARMOR_BY_SUB[spec.sub] = spec
end
ARMOR_BY_SUB["shield"] = ARMOR_BY_SUB["shields"]

local WEAPON_BY_SUBID, WEAPON_BY_SUB = {}, {}
for _, spec in ipairs(R.AUTOPASS_WEAPON_TYPES) do
    WEAPON_BY_SUBID[spec.subClassID] = spec
    WEAPON_BY_SUB[spec.sub] = spec
end

local RECIPE_BY_SUBID, RECIPE_BY_SUB = {}, {}
for _, spec in ipairs(R.AUTOPASS_RECIPE_TYPES) do
    RECIPE_BY_SUBID[spec.subClassID] = spec
    RECIPE_BY_SUB[spec.sub] = spec
end

local LEGACY_ARMOR_MAP = {
    autopassCloth = "cloth",
    autopassLeather = "leather",
    autopassMail = "mail",
    autopassPlate = "plate",
}

local function GearMatrixRoot(mode, kind, create)
    if not R.db then return nil end
    local field
    if mode == "autogreed" then
        field = (kind == "weapon") and "autogreedWeaponMatrixByChar" or "autogreedArmorMatrixByChar"
    else
        field = (kind == "weapon") and "autopassWeaponMatrixByChar" or "autopassArmorMatrixByChar"
    end
    if not Table(R.db[field]) then
        if not create then return nil end
        R.db[field] = {}
    end
    local ck = CharKey()
    if not Table(R.db[field][ck]) then
        if not create then return nil end
        R.db[field][ck] = {}
    end
    return R.db[field][ck]
end

local function MigrateGearMatrixForChar(kind)
    local root = GearMatrixRoot("autopass", kind, false)
    if not Table(root) then return end
    for _, row in pairs(root) do
        if Table(row) and not Table(row.bop) and not Table(row.boe) then
            local hasFlat = false
            for _, rSpec in ipairs(R.AUTOPASS_RARITIES) do
                if row[rSpec.q] ~= nil then hasFlat = true; break end
            end
            if hasFlat then
                local bopT, boeT = {}, {}
                for _, rSpec in ipairs(R.AUTOPASS_RARITIES) do
                    local flag = row[rSpec.q] == true
                    bopT[rSpec.q] = flag
                    boeT[rSpec.q] = flag
                    row[rSpec.q] = nil
                end
                row.bop = bopT
                row.boe = boeT
            end
        end
    end
end

local function MigrateLegacyArmorAutopass()
    if R.db and Table(R.db.autopassArmorByChar) then
        local ck = CharKey()
        local legacy = R.db.autopassArmorByChar[ck]
        if Table(legacy) then
            local root = nil
            for oldKey, newKey in pairs(LEGACY_ARMOR_MAP) do
                if legacy[oldKey] == true then
                    root = root or GearMatrixRoot("autopass", "armor", true)
                    if root and not Table(root[newKey]) then
                        root[newKey] = {
                            bop = { [1] = true, [2] = true, [3] = true, [4] = true, [5] = true },
                            boe = { [1] = true, [2] = true, [3] = true, [4] = true, [5] = true },
                        }
                    end
                    legacy[oldKey] = nil
                end
            end
        end
    end
    MigrateGearMatrixForChar("armor")
    MigrateGearMatrixForChar("weapon")
end

local function GetGearRule(mode, kind, typeKey, bindKey, quality)
    if not Text(typeKey) or not Text(bindKey) or not Number(quality) then return false end
    local root = GearMatrixRoot(mode, kind, false)
    local row = root and root[typeKey]
    local bRow = Table(row) and row[bindKey]
    return Table(bRow) and bRow[quality] == true or false
end

local function HasAnyGearRule(mode, kind, typeKey, bindKey)
    if not Text(typeKey) then return false end
    local root = GearMatrixRoot(mode, kind, false)
    local row = root and root[typeKey]
    if not Table(row) then return false end
    if Text(bindKey) then
        local bRow = row[bindKey]
        if not Table(bRow) then return false end
        for _, rSpec in ipairs(R.AUTOPASS_RARITIES) do
            if bRow[rSpec.q] == true then return true end
        end
        return false
    end
    for _, bSpec in ipairs(R.AUTOPASS_BINDS) do
        local bRow = row[bSpec.key]
        if Table(bRow) then
            for _, rSpec in ipairs(R.AUTOPASS_RARITIES) do
                if bRow[rSpec.q] == true then return true end
            end
        end
    end
    return false
end

local function RefreshRuleMode(mode)
    if mode == "autogreed" then
        if R.RefreshAutogreed then R.RefreshAutogreed() end
    else
        if R.RefreshAutopass then R.RefreshAutopass() end
    end
    if R.RefreshSettings then R.RefreshSettings() end
end

local function SetGearRule(mode, kind, typeKey, bindKey, quality, value)
    if not R.db or not Text(typeKey) or not Text(bindKey) or not Number(quality) then return end
    local root = GearMatrixRoot(mode, kind, true)
    if not root then return end
    if not Table(root[typeKey]) then root[typeKey] = {} end
    if not Table(root[typeKey][bindKey]) then root[typeKey][bindKey] = {} end
    root[typeKey][bindKey][quality] = (value == true)
    RefreshRuleMode(mode)
end

local function ToggleGearRuleRow(mode, kind, typeKey, bindKey)
    if not R.db or not Text(typeKey) then return end
    local binds = Text(bindKey) and { { key = bindKey } } or R.AUTOPASS_BINDS
    local allOn = true
    for _, bSpec in ipairs(binds) do
        for _, rSpec in ipairs(R.AUTOPASS_RARITIES) do
            if not GetGearRule(mode, kind, typeKey, bSpec.key, rSpec.q) then
                allOn = false
                break
            end
        end
        if not allOn then break end
    end
    local root = GearMatrixRoot(mode, kind, true)
    if not root then return end
    if not Table(root[typeKey]) then root[typeKey] = {} end
    local target = not allOn
    for _, bSpec in ipairs(binds) do
        if not Table(root[typeKey][bSpec.key]) then root[typeKey][bSpec.key] = {} end
        for _, rSpec in ipairs(R.AUTOPASS_RARITIES) do
            root[typeKey][bSpec.key][rSpec.q] = target
        end
    end
    RefreshRuleMode(mode)
end

function R.GetGearAutopass(kind, typeKey, bindKey, quality)
    return GetGearRule("autopass", kind, typeKey, bindKey, quality)
end
function R.HasAnyGearAutopass(kind, typeKey, bindKey)
    return HasAnyGearRule("autopass", kind, typeKey, bindKey)
end
function R.SetGearAutopass(kind, typeKey, bindKey, quality, value)
    SetGearRule("autopass", kind, typeKey, bindKey, quality, value)
end
function R.ToggleGearAutopassRow(kind, typeKey, bindKey)
    ToggleGearRuleRow("autopass", kind, typeKey, bindKey)
end

function R.GetGearAutogreed(kind, typeKey, bindKey, quality)
    return GetGearRule("autogreed", kind, typeKey, bindKey, quality)
end
function R.HasAnyGearAutogreed(kind, typeKey, bindKey)
    return HasAnyGearRule("autogreed", kind, typeKey, bindKey)
end
function R.SetGearAutogreed(kind, typeKey, bindKey, quality, value)
    SetGearRule("autogreed", kind, typeKey, bindKey, quality, value)
end
function R.ToggleGearAutogreedRow(kind, typeKey, bindKey)
    ToggleGearRuleRow("autogreed", kind, typeKey, bindKey)
end

local function RecipeMatrixRoot(mode, create)
    if not R.db then return nil end
    local field = (mode == "autogreed") and "autogreedRecipeMatrixByChar" or "autopassRecipeMatrixByChar"
    if not Table(R.db[field]) then
        if not create then return nil end
        R.db[field] = {}
    end
    local ck = CharKey()
    if not Table(R.db[field][ck]) then
        if not create then return nil end
        R.db[field][ck] = {}
    end
    return R.db[field][ck]
end

local function GetRecipeRule(mode, profKey, bindKey)
    if not Text(profKey) or not Text(bindKey) then return false end
    local root = RecipeMatrixRoot(mode, false)
    local row = root and root[profKey]
    return Table(row) and row[bindKey] == true or false
end

local function HasAnyRecipeRule(mode, profKey)
    if not Text(profKey) then return false end
    local root = RecipeMatrixRoot(mode, false)
    local row = root and root[profKey]
    if not Table(row) then return false end
    for _, bSpec in ipairs(R.AUTOPASS_BINDS) do
        if row[bSpec.key] == true then return true end
    end
    return false
end

local function SetRecipeRule(mode, profKey, bindKey, value)
    if not R.db or not Text(profKey) or not Text(bindKey) then return end
    local root = RecipeMatrixRoot(mode, true)
    if not root then return end
    if not Table(root[profKey]) then root[profKey] = {} end
    root[profKey][bindKey] = (value == true)
    RefreshRuleMode(mode)
end

local function ToggleRecipeRuleRow(mode, profKey)
    if not R.db or not Text(profKey) then return end
    local allOn = true
    for _, bSpec in ipairs(R.AUTOPASS_BINDS) do
        if not GetRecipeRule(mode, profKey, bSpec.key) then
            allOn = false
            break
        end
    end
    local root = RecipeMatrixRoot(mode, true)
    if not root then return end
    if not Table(root[profKey]) then root[profKey] = {} end
    local target = not allOn
    for _, bSpec in ipairs(R.AUTOPASS_BINDS) do
        root[profKey][bSpec.key] = target
    end
    RefreshRuleMode(mode)
end

function R.GetRecipeAutopass(profKey, bindKey)
    return GetRecipeRule("autopass", profKey, bindKey)
end
function R.HasAnyRecipeAutopass(profKey)
    return HasAnyRecipeRule("autopass", profKey)
end
function R.SetRecipeAutopass(profKey, bindKey, value)
    SetRecipeRule("autopass", profKey, bindKey, value)
end
function R.ToggleRecipeAutopassRow(profKey)
    ToggleRecipeRuleRow("autopass", profKey)
end

function R.GetRecipeAutogreed(profKey, bindKey)
    return GetRecipeRule("autogreed", profKey, bindKey)
end
function R.HasAnyRecipeAutogreed(profKey)
    return HasAnyRecipeRule("autogreed", profKey)
end
function R.SetRecipeAutogreed(profKey, bindKey, value)
    SetRecipeRule("autogreed", profKey, bindKey, value)
end
function R.ToggleRecipeAutogreedRow(profKey)
    ToggleRecipeRuleRow("autogreed", profKey)
end

local function ClampScale(v)
    return max(0.50, min(1.50, floor((Number(v) and v or 1) * 100 + 0.5) / 100))
end

function R.LoadSettings()
    if not Public(RollManagerDB) or type(RollManagerDB) ~= "table" then
        RollManagerDB = {}
    end
    local db = RollManagerDB
    -- Migrate single legacy scale -> fullScale once if present
    if db.fullScale == nil and Number(db.scale) then
        db.fullScale = ClampScale(db.scale)
    end
    for k, v in pairs(DEFAULTS) do
        if not Public(db[k]) or type(db[k]) ~= type(v) then
            db[k] = v
        end
    end
    db.fullScale = ClampScale(db.fullScale)
    db.miniScale = ClampScale(db.miniScale)
    db.settingsScale = ClampScale(db.settingsScale)
    db.autoCloseDelay = max(1, min(30, floor((db.autoCloseDelay or 5) + 0.5)))
    db.autopassLevelGap = max(1, min(60, floor((db.autopassLevelGap or 12) + 0.5)))
    db.autogreedLevelGap = max(1, min(60, floor((db.autogreedLevelGap or 12) + 0.5)))
    if not Table(db.showDisenchantByChar) then db.showDisenchantByChar = {} end
    if not Table(db.autopassArmorMatrixByChar) then db.autopassArmorMatrixByChar = {} end
    if not Table(db.autopassWeaponMatrixByChar) then db.autopassWeaponMatrixByChar = {} end
    if not Table(db.autopassRecipeMatrixByChar) then db.autopassRecipeMatrixByChar = {} end
    if not Table(db.autogreedArmorMatrixByChar) then db.autogreedArmorMatrixByChar = {} end
    if not Table(db.autogreedWeaponMatrixByChar) then db.autogreedWeaponMatrixByChar = {} end
    if not Table(db.autogreedRecipeMatrixByChar) then db.autogreedRecipeMatrixByChar = {} end
    if not Table(db.history) then db.history = {} end
    R.db = db
    db.showDisenchant = R.IsDisenchantShown()
    MigrateLegacyArmorAutopass()
    return db
end

function R.GetGroupState()
    local inRaid = Read(IsInRaid) == true
    local inGroup = inRaid or (Read(IsInGroup) == true)
    local count = Read(GetNumGroupMembers)
    if not Number(count) or count < 1 then
        count = inGroup and 2 or 1
    end
    local kind = inRaid and "RAID" or (inGroup and "PARTY" or "SOLO")
    local roster = {}
    local seen = {}
    local function addUnit(unit, isSelf)
        local full = Read(UnitName, unit)
        if not Text(full) or full == UNKNOWNOBJECT then return end
        local short = StripRealm(full)
        if not short then return end
        if type(GetUnitName) == "function" then
            local disp = Read(GetUnitName, unit, false)
            local dispClean = Text(disp) and StripRealm(disp) or nil
            if dispClean and #dispClean > #short
                and dispClean:sub(1, #short + 1):lower() == (short:lower() .. " ") then
                short = dispClean
            end
        end
        if seen[short] then return end
        seen[short] = true
        local _, cls = Read(UnitClass, unit)
        local online = true
        if not isSelf and type(UnitIsConnected) == "function" then
            local conn = Read(UnitIsConnected, unit)
            if Public(conn) and conn == false then online = false end
        end
        roster[#roster + 1] = {
            name = short,
            fullName = full,
            class = Text(cls) and cls or "PRIEST",
            isPlayer = isSelf == true,
            online = online,
        }
    end
    if inRaid then
        for i = 1, count do
            local u = "raid" .. i
            local isSelf = Read(UnitIsUnit, u, "player") == true
            addUnit(u, isSelf)
        end
        if not seen[PlayerName()] then addUnit("player", true) end
    elseif inGroup then
        addUnit("player", true)
        for i = 1, 4 do addUnit("party" .. i, false) end
    else
        addUnit("player", true)
    end
    local keys = {}
    for _, m in ipairs(roster) do keys[#keys + 1] = m.name end
    table.sort(keys)
    return kind, #roster, roster, kind .. ":" .. table.concat(keys, ",")
end

function R.InCombat()
    if Read(InCombatLockdown) == true then return true end
    if Read(UnitAffectingCombat, "player") == true then return true end
    return false
end

function R.GetPendingPlayerRolls()
    local list = {}
    for _, entry in ipairs(R.currentRolls) do
        if not entry.resolved and entry.myVote == nil then
            list[#list + 1] = entry
        end
    end
    return list
end

function R.ShouldPopupFull()
    if not R.db or not R.db.enabled then return false end
    local kind = R.GetGroupState()
    local allowed = (kind == "SOLO" and R.db.popupSolo == true)
        or (kind ~= "SOLO" and R.db.popupInGroup == true)
    if not allowed then return false end
    if R.db.outOfCombatBigOnly and R.InCombat() then return false end
    return true
end

function R.ShouldPopupMini()
    if not R.db or not R.db.enabled then return false end
    local kind = R.GetGroupState()
    if kind == "SOLO" then
        if R.db.popupSolo ~= true then return false end
        return R.db.alwaysShowMini == true or (R.db.outOfCombatBigOnly and R.InCombat())
    end
    return R.db.alwaysShowMini == true or (R.db.popupInGroup == true and R.db.outOfCombatBigOnly and R.InCombat())
end

function R.ShouldPopup()
    return R.ShouldPopupFull() or R.ShouldPopupMini()
end

local function RollTypeToStatus(rollType)
    if rollType == R.ROLL_NEED or rollType == 1 then return "NEED" end
    if rollType == R.ROLL_GREED or rollType == 2 then return "GREED" end
    if rollType == R.ROLL_DE or rollType == 3 then return "DE" end
    if rollType == R.ROLL_PASS or rollType == 0 then return "PASS" end
    return "PENDING"
end
R.RollTypeToStatus = RollTypeToStatus

local function ArchiveEntry(entry)
    if not entry or entry.archived or entry.isTest or not R.db then return end
    entry.archived = true
    local membersSnap = {}
    for _, key in ipairs(entry.memberOrder or {}) do
        local m = entry.members[key]
        if m then
            membersSnap[#membersSnap + 1] = {
                name = m.name,
                class = m.class,
                status = m.status,
                roll = m.roll,
                isWinner = m.isWinner == true,
                isPlayer = m.isPlayer == true,
            }
        end
    end
    local rec = {
        timestamp = entry.timestamp or WallTime(),
        zone = entry.zone or CurrentZone(),
        name = entry.name or "Unknown Item",
        link = entry.link,
        texture = entry.texture,
        quality = entry.quality or 1,
        count = entry.count or 1,
        bop = entry.bop == true,
        winner = entry.winner,
        winnerClass = entry.winnerClass,
        winType = entry.winType,
        winRoll = entry.winRoll,
        allPassed = entry.allPassed == true,
        myStatus = entry.myStatus or "PENDING",
        myRoll = entry.myRoll,
        autoPassed = entry.autoPassed == true,
        autopassReason = entry.autopassReason,
        autoGreeded = entry.autoGreeded == true,
        autogreedReason = entry.autogreedReason,
        members = membersSnap,
    }
    table.insert(R.db.history, 1, rec)
    if R.RefreshHistory then R.RefreshHistory() end
end

local function HasUnresolvedRolls()
    for _, entry in ipairs(R.currentRolls) do
        if not entry.resolved then return true end
    end
    return false
end
R.HasUnresolvedRolls = HasUnresolvedRolls

local function ScheduleAutoClose()
    if not R.db or not R.db.autoCloseFinished then return end
    if HasUnresolvedRolls() then return end
    autoCloseToken = autoCloseToken + 1
    local token = autoCloseToken
    local delay = R.db.autoCloseDelay or 5
    if C_Timer and C_Timer.After then
        C_Timer.After(delay, function()
            if token ~= autoCloseToken then return end
            if not HasUnresolvedRolls() and R.HideMain then R.HideMain() end
        end)
    end
end

local SyncExpireTicker
local function RefreshAll()
    if SyncExpireTicker then SyncExpireTicker() end
    if R.RefreshMain then R.RefreshMain() end
    if R.RefreshMini then R.RefreshMini() end
    if R.RefreshHistory then R.RefreshHistory() end
end

function R.ClearCurrentSession()
    for _, entry in ipairs(R.currentRolls) do
        if entry.resolved and not entry.archived and not entry.isTest then
            ArchiveEntry(entry)
        end
    end
    R.currentRolls = {}
    R.selectedKey = nil
    RefreshAll()
end

function R.ClearCompletedRolls()
    local kept = {}
    local selStillExists = false
    for _, entry in ipairs(R.currentRolls) do
        if entry.resolved then
            if not entry.archived and not entry.isTest then
                ArchiveEntry(entry)
            end
        else
            kept[#kept + 1] = entry
            if R.selectedKey and entry.key == R.selectedKey then
                selStillExists = true
            end
        end
    end
    R.currentRolls = kept
    if not selStillExists then
        R.selectedKey = kept[#kept] and kept[#kept].key or nil
    end
    RefreshAll()
end

function R.ClearHistory()
    if not R.db then return end
    R.db.history = {}
    if R.RefreshHistory then R.RefreshHistory() end
end

local function CheckGroupSessionChange(event)
    local kind, _, _, sig = R.GetGroupState()
    local inGroup = kind ~= "SOLO"
    local reset = false
    if event == "GROUP_LEFT" then
        hadGroup = false
        lastGroupKind = "SOLO"
        lastGroupSignature = sig
        return
    end
    if event == "GROUP_JOINED" then
        reset = true
    elseif inGroup and not hadGroup then
        reset = true
    elseif inGroup and lastGroupKind ~= "SOLO" and kind ~= lastGroupKind then
        reset = true
    end
    hadGroup = inGroup
    lastGroupKind = kind
    lastGroupSignature = sig
    if reset then
        R.ClearCurrentSession()
    else
        RefreshAll()
    end
end

local function ResolveMemberKey(entry, rawName)
    local short = StripRealm(rawName)
    if not short then return nil, nil end
    if entry and entry.members then
        if entry.members[short] then return short, short end
        local shortLow = short:lower()
        for k, m in pairs(entry.members) do
            if k:lower() == shortLow or (Text(m.name) and m.name:lower() == shortLow) then
                return k, short
            end
        end
        local firstIn = short:match("^(%S+)")
        local firstInLow = firstIn and firstIn:lower()
        if firstInLow then
            local matchedKey, matchCount = nil, 0
            for k, m in pairs(entry.members) do
                local kFirst = (k:match("^(%S+)") or k):lower()
                local mFirst = (Text(m.name) and (m.name:match("^(%S+)") or m.name) or k):lower()
                if k:lower() == firstInLow or kFirst == shortLow or mFirst == firstInLow then
                    matchedKey = k
                    matchCount = matchCount + 1
                end
            end
            if matchCount == 1 and matchedKey then
                return matchedKey, short
            end
        end
    end
    return short, short
end
R.ResolveMemberKey = ResolveMemberKey

local function EnsureMember(entry, rawName, classHint)
    local key, display = ResolveMemberKey(entry, rawName)
    if not key then return nil end
    local m = entry.members[key]
    if not m then
        m = {
            name = display or key,
            fullName = rawName,
            class = Text(classHint) and classHint or "PRIEST",
            status = "PENDING",
            roll = nil,
            isWinner = false,
            isPlayer = (key == PlayerName() or (display and display == PlayerName())),
            online = true,
        }
        entry.members[key] = m
        entry.memberOrder[#entry.memberOrder + 1] = key
    else
        if display and Text(m.name) and #display > #m.name then
            m.name = display
            m.fullName = rawName
        end
        if Text(classHint) and m.class == "PRIEST" then
            m.class = classHint
        end
    end
    return m
end

local function FindEntryByRollID(rollID)
    for _, entry in ipairs(R.currentRolls) do
        if entry.rollID == rollID then return entry end
    end
end

local function ExtractItemID(link)
    if not Text(link) then return nil end
    return tonumber(link:match("item:(%d+)"))
end

local function FindEntryForChat(itemLink, playerName, needUnresolved, preferWithoutRoll)
    local targetID = ExtractItemID(itemLink)
    -- Pass 1: exact link / itemID, unresolved, player has not yet finalized this step
    for _, entry in ipairs(R.currentRolls) do
        local sameItem = (entry.link and entry.link == itemLink)
            or (targetID and entry.itemID and entry.itemID == targetID)
            or (Text(entry.name) and Text(itemLink) and itemLink:find(entry.name, 1, true))
        if sameItem and (not needUnresolved or not entry.resolved) then
            local key = playerName and ResolveMemberKey(entry, playerName) or nil
            local m = key and entry.members[key]
            if not key or not m then return entry end
            if preferWithoutRoll and m.roll == nil then return entry end
            if not preferWithoutRoll and m.status == "PENDING" then return entry end
        end
    end
    -- Pass 2: any matching unresolved entry
    for _, entry in ipairs(R.currentRolls) do
        local sameItem = (entry.link and entry.link == itemLink)
            or (targetID and entry.itemID and entry.itemID == targetID)
            or (Text(entry.name) and Text(itemLink) and itemLink:find(entry.name, 1, true))
        if sameItem and (not needUnresolved or not entry.resolved) then
            return entry
        end
    end
    -- Pass 3: most recent matching entry even if recently resolved
    for i = #R.currentRolls, 1, -1 do
        local entry = R.currentRolls[i]
        local sameItem = (entry.link and entry.link == itemLink)
            or (targetID and entry.itemID and entry.itemID == targetID)
            or (Text(entry.name) and Text(itemLink) and itemLink:find(entry.name, 1, true))
        if sameItem then return entry end
    end
end

local function RecordMemberRoll(entry, rawName, status, rollValue, isWinner, classHint)
    if not entry then return end
    local m = EnsureMember(entry, rawName, classHint)
    if not m then return end
    if status then m.status = status end
    if Number(rollValue) then m.roll = floor(rollValue + 0.5) end
    if m.isPlayer then
        entry.myStatus = m.status
        if m.roll then entry.myRoll = m.roll end
    end
    if isWinner then
        for _, other in pairs(entry.members) do
            other.isWinner = false
            if other ~= m and other.status == "PENDING" then
                other.status = "PASS"
            end
        end
        m.isWinner = true
        entry.winner = m.name
        entry.winnerClass = m.class
        entry.winType = m.status
        entry.winRoll = m.roll
        entry.resolved = true
        entry.allPassed = false
        ArchiveEntry(entry)
        ScheduleAutoClose()
    end
end

local function MarkAllPassed(entry)
    if not entry then return end
    for _, m in pairs(entry.members) do
        if m.status == "PENDING" then m.status = "PASS" end
    end
    entry.allPassed = true
    entry.resolved = true
    ArchiveEntry(entry)
    ScheduleAutoClose()
end

-- Autopass & AutoGreed Engine (all rules default OFF; AutoGreed overrides Autopass on conflict)
local AUTOPASS_BOOL_KEYS = {
    "autopassPoor", "autopassCommon", "autopassUncommon",
    "autopassRare", "autopassEpic", "autopassLegendary",
    "autopassCrafting", "autopassJunk", "autopassFood",
    "autopassWater", "autopassLockboxes", "autopassWrits",
    "autopassCrates", "autopassLowLevel",
}
local AUTOGREED_BOOL_KEYS = {
    "autogreedPoor", "autogreedCommon", "autogreedUncommon",
    "autogreedRare", "autogreedEpic", "autogreedLegendary",
    "autogreedCrafting", "autogreedJunk", "autogreedFood",
    "autogreedWater", "autogreedLockboxes", "autogreedWrits",
    "autogreedCrates", "autogreedLowLevel",
}
local RARITY_RULE = {
    [0] = { key = "autopassPoor", label = "Poor" },
    [1] = { key = "autopassCommon", label = "Common" },
    [2] = { key = "autopassUncommon", label = "Uncommon" },
    [3] = { key = "autopassRare", label = "Rare" },
    [4] = { key = "autopassEpic", label = "Epic" },
    [5] = { key = "autopassLegendary", label = "Legendary" },
}
local GREED_RARITY_RULE = {
    [0] = { key = "autogreedPoor", label = "Poor" },
    [1] = { key = "autogreedCommon", label = "Common" },
    [2] = { key = "autogreedUncommon", label = "Uncommon" },
    [3] = { key = "autogreedRare", label = "Rare" },
    [4] = { key = "autogreedEpic", label = "Epic" },
    [5] = { key = "autogreedLegendary", label = "Legendary" },
}
local RULE_MODE_CFG = {
    autopass = {
        boolKeys = AUTOPASS_BOOL_KEYS,
        rarityRule = RARITY_RULE,
        lowLevelKey = "autopassLowLevel",
        levelGapKey = "autopassLevelGap",
        junkKey = "autopassJunk",
        craftingKey = "autopassCrafting",
        foodKey = "autopassFood",
        waterKey = "autopassWater",
        lockboxesKey = "autopassLockboxes",
        writsKey = "autopassWrits",
        cratesKey = "autopassCrates",
        armorField = "autopassArmorMatrixByChar",
        weaponField = "autopassWeaponMatrixByChar",
        recipeField = "autopassRecipeMatrixByChar",
    },
    autogreed = {
        boolKeys = AUTOGREED_BOOL_KEYS,
        rarityRule = GREED_RARITY_RULE,
        lowLevelKey = "autogreedLowLevel",
        levelGapKey = "autogreedLevelGap",
        junkKey = "autogreedJunk",
        craftingKey = "autogreedCrafting",
        foodKey = "autogreedFood",
        waterKey = "autogreedWater",
        lockboxesKey = "autogreedLockboxes",
        writsKey = "autogreedWrits",
        cratesKey = "autogreedCrates",
        armorField = "autogreedArmorMatrixByChar",
        weaponField = "autogreedWeaponMatrixByChar",
        recipeField = "autogreedRecipeMatrixByChar",
    },
}
local WATER_WORDS = { "water", "juice", "milk", "nectar", "tea", "spring", "dew", "ale", "wine", "drink", "mana" }
local FOOD_WORDS = {
    "bread", "meat", "cheese", "fish", "jerky", "pie", "stew", "cake", "chop", "rib", "haunch",
    "shank", "apple", "melon", "berry", "fungus", "mushroom", "sausage", "roast", "steak", "fillet",
    "food", "snack", "cookie", "biscuit", "muffin", "cornbread", "quail", "turkey", "boar", "mutton",
    "pork", "snapper", "trout", "catfish", "cod", "lobster", "salmon", "banana", "ham", "bacon",
}

local function CountActiveRules(mode)
    if not R.db then return 0 end
    local cfg = RULE_MODE_CFG[mode]
    local n = 0
    for _, k in ipairs(cfg.boolKeys) do
        if R.db[k] == true then n = n + 1 end
    end
    for _, spec in ipairs(R.AUTOPASS_ARMOR_TYPES) do
        for _, bSpec in ipairs(R.AUTOPASS_BINDS) do
            if HasAnyGearRule(mode, "armor", spec.key, bSpec.key) then n = n + 1 end
        end
    end
    for _, spec in ipairs(R.AUTOPASS_WEAPON_TYPES) do
        for _, bSpec in ipairs(R.AUTOPASS_BINDS) do
            if HasAnyGearRule(mode, "weapon", spec.key, bSpec.key) then n = n + 1 end
        end
    end
    for _, spec in ipairs(R.AUTOPASS_RECIPE_TYPES) do
        for _, bSpec in ipairs(R.AUTOPASS_BINDS) do
            if GetRecipeRule(mode, spec.key, bSpec.key) then n = n + 1 end
        end
    end
    return n
end

local function ResetRules(mode)
    if not R.db then return end
    local cfg = RULE_MODE_CFG[mode]
    for _, k in ipairs(cfg.boolKeys) do R.db[k] = false end
    local ck = CharKey()
    if Table(R.db[cfg.armorField]) then R.db[cfg.armorField][ck] = {} end
    if Table(R.db[cfg.weaponField]) then R.db[cfg.weaponField][ck] = {} end
    if Table(R.db[cfg.recipeField]) then R.db[cfg.recipeField][ck] = {} end
    R.db[cfg.levelGapKey] = 12
    RefreshRuleMode(mode)
end

function R.CountActiveAutopassRules()
    return CountActiveRules("autopass")
end

function R.ResetAutopassRules()
    ResetRules("autopass")
end

function R.CountActiveAutogreedRules()
    return CountActiveRules("autogreed")
end

function R.ResetAutogreedRules()
    ResetRules("autogreed")
end

local LOCKBOX_ITEM_IDS = {
    [4632] = true, [4633] = true, [4634] = true, [4636] = true, [4637] = true, [4638] = true,
    [5758] = true, [5759] = true, [5760] = true,
    [6354] = true, [6355] = true, [13875] = true, [13918] = true,
    [16882] = true, [16883] = true, [16884] = true, [16885] = true,
}
local WRIT_ITEM_IDS = {
    [262888] = true, [262889] = true, [262890] = true,
}
local CRATE_ITEM_IDS = {
    [248702] = true, [248703] = true, [248704] = true, [248705] = true,
    [248706] = true, [248707] = true, [248708] = true, [248709] = true,
    [248710] = true, [248711] = true, [248712] = true, [248713] = true,
}
local WRIT_TIER_WORDS = {
    "craftsman", "apprentice", "journeyman", "expert", "artisan", "master", "crafting",
}

local function InspectTooltipLockbox(entry)
    if not Table(C_TooltipInfo) then return false end
    local tip = nil
    if not entry.isTest and Number(entry.rollID) and type(C_TooltipInfo.GetLootRollItem) == "function" then
        tip = Read(C_TooltipInfo.GetLootRollItem, entry.rollID)
    end
    if not Table(tip) and Text(entry.link) and type(C_TooltipInfo.GetHyperlink) == "function" then
        tip = Read(C_TooltipInfo.GetHyperlink, entry.link)
    end
    if not Table(tip) or not Table(tip.lines) then return false end
    for _, line in ipairs(tip.lines) do
        local txt = Table(line) and Text(line.leftText) and line.leftText:lower():gsub("^%s+", ""):gsub("%s+$", "") or nil
        if txt and (txt == "locked" or txt:find("requires lockpicking", 1, true)) then
            return true
        end
    end
    return false
end

local function InspectTooltipFoodWater(entry)
    if not Table(C_TooltipInfo) then return nil, nil end
    local tip = nil
    if not entry.isTest and Number(entry.rollID) and type(C_TooltipInfo.GetLootRollItem) == "function" then
        tip = Read(C_TooltipInfo.GetLootRollItem, entry.rollID)
    end
    if not Table(tip) and Text(entry.link) and type(C_TooltipInfo.GetHyperlink) == "function" then
        tip = Read(C_TooltipInfo.GetHyperlink, entry.link)
    end
    if not Table(tip) or not Table(tip.lines) then return nil, nil end
    local isFood, isWater = false, false
    for _, line in ipairs(tip.lines) do
        local txt = Table(line) and Text(line.leftText) and line.leftText:lower() or nil
        if txt then
            if txt:find("eating", 1, true) or (txt:find("restores", 1, true) and txt:find("health", 1, true)) then
                isFood = true
            end
            if txt:find("drinking", 1, true) or (txt:find("restores", 1, true) and txt:find("mana", 1, true)) then
                isWater = true
            end
        end
    end
    if isFood or isWater then return isFood, isWater end
    return nil, nil
end

local function InspectItemMeta(entry)
    local itemFn = (Table(C_Item) and C_Item.GetItemInfo) or _G.GetItemInfo
    local instFn = (Table(C_Item) and C_Item.GetItemInfoInstant) or _G.GetItemInfoInstant
    local query = entry.link or entry.itemID
    local itemLevel, minLevel, itemType, itemSubType, equipLoc, classID, subClassID, bindType
    if query and type(itemFn) == "function" then
        local _, _, _, iLvl, reqLvl, iType, iSub, _, eLoc, _, _, cID, scID, bType = Read(itemFn, query)
        if Number(iLvl) then itemLevel = iLvl end
        if Number(reqLvl) then minLevel = reqLvl end
        if Text(iType) then itemType = iType end
        if Text(iSub) then itemSubType = iSub end
        if Text(eLoc) then equipLoc = eLoc end
        if Number(cID) then classID = cID end
        if Number(scID) then subClassID = scID end
        if Number(bType) then bindType = bType end
    end
    if query and type(instFn) == "function" and (not classID or not subClassID or not equipLoc) then
        local _, iType, iSub, eLoc, _, cID, scID = Read(instFn, query)
        if not itemType and Text(iType) then itemType = iType end
        if not itemSubType and Text(iSub) then itemSubType = iSub end
        if not equipLoc and Text(eLoc) then equipLoc = eLoc end
        if not classID and Number(cID) then classID = cID end
        if not subClassID and Number(scID) then subClassID = scID end
    end
    return itemLevel, minLevel, itemType, itemSubType, equipLoc, classID, subClassID, bindType
end

function R.ClassifyGear(entry)
    if not entry then return nil, nil, nil end
    local _, _, itemType, itemSubType, equipLoc, classID, subClassID = InspectItemMeta(entry)
    local typeLower = Text(itemType) and itemType:lower() or ""
    local subLower = Text(itemSubType) and itemSubType:lower() or ""
    if (classID == 4) or (classID == nil and typeLower == "armor") then
        if equipLoc == "INVTYPE_CLOAK" then
            return "cloak", nil, "Cloak"
        end
        local spec = Number(subClassID) and ARMOR_BY_SUBID[subClassID] or nil
        if not spec and subClassID == nil and subLower ~= "" then
            spec = ARMOR_BY_SUB[subLower]
        end
        if spec then
            return "armor", spec, spec.tag
        end
        return nil, nil, nil
    elseif (classID == 2) or (classID == nil and typeLower == "weapon") then
        local spec = Number(subClassID) and WEAPON_BY_SUBID[subClassID] or nil
        if not spec and subClassID == nil and subLower ~= "" then
            spec = WEAPON_BY_SUB[subLower]
        end
        if spec then
            return "weapon", spec, spec.tag
        end
        return nil, nil, nil
    elseif (classID == 9) or (classID == nil and typeLower == "recipe") then
        local spec = Number(subClassID) and RECIPE_BY_SUBID[subClassID] or nil
        if not spec and subClassID == nil and subLower ~= "" then
            spec = RECIPE_BY_SUB[subLower]
        end
        if spec then
            return "recipe", spec, spec.tag
        end
        return nil, nil, nil
    end
    if entry.isTest and Text(entry.testTypeTag) then
        return nil, nil, entry.testTypeTag
    end
    return nil, nil, nil
end

function R.GetItemTypeTag(entry)
    local _, _, tag = R.ClassifyGear(entry)
    return tag
end

function R.ClassifySpecialCategory(entry, classID, subClassID, equipLoc, nameLower)
    if not entry then return nil end
    if classID == nil and subClassID == nil and equipLoc == nil then
        local _, _, _, _, eLoc, cID, scID = InspectItemMeta(entry)
        classID, subClassID, equipLoc = cID, scID, eLoc
    end
    if not Text(nameLower) then
        nameLower = Text(entry.name) and entry.name:lower() or ""
    end
    -- Never classify equippable gear (Armor/Weapon) or Crafting Recipes as Lockboxes/Writs/Crates
    if classID == 2 or classID == 4 or classID == 9 then return nil end
    if Text(equipLoc) and equipLoc ~= "" and equipLoc ~= "INVTYPE_NON_EQUIP" and equipLoc ~= "INVTYPE_NON_EQUIP_IGNORE" then
        return nil
    end

    local id = Number(entry.itemID) and entry.itemID or ExtractItemID(entry.link)
    if (id and LOCKBOX_ITEM_IDS[id])
        or nameLower:find("lockbox", 1, true)
        or nameLower:find("junkbox", 1, true)
        or nameLower:find("locked chest", 1, true)
        or nameLower:find("strongbox", 1, true)
        or InspectTooltipLockbox(entry) then
        return "lockbox"
    end
    if (id and WRIT_ITEM_IDS[id])
        or nameLower:find("craftsman's writ", 1, true)
        or nameLower:find("craftsmans writ", 1, true) then
        return "writ"
    end
    if nameLower:find("writ", 1, true) then
        if nameLower:find("sealed", 1, true) then return "writ" end
        for _, w in ipairs(WRIT_TIER_WORDS) do
            if nameLower:find(w, 1, true) then return "writ" end
        end
    end
    if (id and CRATE_ITEM_IDS[id])
        or nameLower:find("waylaid crate", 1, true)
        or nameLower:find("waylaid supplies", 1, true)
        or nameLower:find("crafting crate", 1, true)
        or nameLower:find("supply crate", 1, true) then
        return "crate"
    end
    return nil
end

local function EvaluateAutoRule(entry, mode)
    if not entry or not R.db then return nil end
    local db = R.db
    local cfg = RULE_MODE_CFG[mode]
    if CountActiveRules(mode) == 0 then return nil end

    local itemLevel, minLevel, itemType, itemSubType, equipLoc, classID, subClassID, bindType = InspectItemMeta(entry)
    local typeLower = Text(itemType) and itemType:lower() or ""
    local subLower = Text(itemSubType) and itemSubType:lower() or ""
    local nameLower = Text(entry.name) and entry.name:lower() or ""

    -- 1. Low Level Equippable Items (OVERRIDES rarity settings)
    if db[cfg.lowLevelKey] then
        local isEquippable = (Text(equipLoc) and equipLoc ~= "" and equipLoc ~= "INVTYPE_BAG"
            and equipLoc ~= "INVTYPE_NON_EQUIP" and equipLoc ~= "INVTYPE_NON_EQUIP_IGNORE")
            or classID == 2 or classID == 4
        if isEquippable then
            local myLevel = Read(UnitLevel, "player")
            local effLevel = (Number(minLevel) and minLevel > 0) and minLevel
                or (Number(itemLevel) and itemLevel > 0 and itemLevel or nil)
            local gap = db[cfg.levelGapKey] or 12
            if Number(myLevel) and effLevel and (myLevel - effLevel) >= gap then
                return "Low Level (Lv " .. floor(effLevel) .. ")"
            end
        end
    end

    -- 2. Armor/Weapon Type x Bind x Rarity & Crafting Recipes x Bind (per-character; overrides rarity OFF; excludes Cloaks & Class Books)
    local gearKind, gearSpec = R.ClassifyGear(entry)
    if (gearKind == "armor" or gearKind == "weapon") and gearSpec and Number(entry.quality) then
        local isBoP = (entry.bop == true) or (Number(bindType) and bindType == 1)
        local bindKey = isBoP and "bop" or "boe"
        local bindLabel = isBoP and "BoP" or "BoE"
        if GetGearRule(mode, gearKind, gearSpec.key, bindKey, entry.quality) then
            local qLabel = cfg.rarityRule[entry.quality] and cfg.rarityRule[entry.quality].label or tostring(entry.quality)
            return gearSpec.label .. " " .. bindLabel .. " (" .. qLabel .. ")"
        end
    elseif gearKind == "recipe" and gearSpec then
        local isBoP = (entry.bop == true) or (Number(bindType) and bindType == 1)
        local bindKey = isBoP and "bop" or "boe"
        local bindLabel = isBoP and "BoP" or "BoE"
        if GetRecipeRule(mode, gearSpec.key, bindKey) then
            return gearSpec.label .. " " .. bindLabel
        end
    end

    -- 3. Category rules: Lockboxes, Craftsman's Writs, Crafting Crates, Junk, Crafting, Food, Water
    local specialCat = R.ClassifySpecialCategory(entry, classID, subClassID, equipLoc, nameLower)
    if db[cfg.lockboxesKey] and specialCat == "lockbox" then
        return "Lockboxes"
    end
    if db[cfg.writsKey] and specialCat == "writ" then
        return "Craftsman's Writs"
    end
    if db[cfg.cratesKey] and specialCat == "crate" then
        return "Crafting Crates"
    end
    if db[cfg.junkKey] and not specialCat then
        if entry.quality == 0 or (classID == 15 and subClassID == 0) or subLower == "junk" then
            return "Junk"
        end
    end
    if db[cfg.craftingKey] and not specialCat then
        if classID == 7 or classID == 9 or classID == 5 or (classID == 15 and subClassID == 1)
            or typeLower == "trade goods" or typeLower == "tradeskill"
            or typeLower == "recipe" or typeLower == "reagent" then
            return "Crafting"
        end
    end
    if db[cfg.foodKey] or db[cfg.waterKey] then
        local isConsumable = classID == 0 or typeLower == "consumable"
            or subLower:find("food", 1, true) ~= nil or subLower:find("drink", 1, true) ~= nil
        if isConsumable then
            local isFood, isWater = InspectTooltipFoodWater(entry)
            if isFood == nil and isWater == nil then
                isFood, isWater = false, false
                for _, w in ipairs(WATER_WORDS) do
                    if nameLower:find(w, 1, true) then isWater = true; break end
                end
                for _, w in ipairs(FOOD_WORDS) do
                    if nameLower:find(w, 1, true) then isFood = true; break end
                end
            end
            if db[cfg.foodKey] and isFood then return "Food" end
            if db[cfg.waterKey] and isWater then return "Water" end
        end
    end

    -- 4. Rarity rules
    local rSpec = cfg.rarityRule[entry.quality]
    if rSpec and db[rSpec.key] == true then
        return rSpec.label
    end
    return nil
end

function R.GetAutopassReason(entry)
    return EvaluateAutoRule(entry, "autopass")
end

function R.GetAutogreedReason(entry)
    return EvaluateAutoRule(entry, "autogreed")
end

local QUALITY_HEX = { [0] = "9d9d9d", [1] = "ffffff", [2] = "1eff00", [3] = "0070dd", [4] = "a335ee", [5] = "ff8000" }
R.QUALITY_HEX = QUALITY_HEX

local function AnnounceAutoAction(entry, reason, banner, verb)
    if not entry or not DEFAULT_CHAT_FRAME or type(DEFAULT_CHAT_FRAME.AddMessage) ~= "function" then return end
    local itemText = Text(entry.link) and entry.link
        or string.format("|cff%s[%s]|r", QUALITY_HEX[entry.quality] or "ffffff", Text(entry.name) and entry.name or "Unknown Item")
    if Number(entry.count) and entry.count > 1 then
        itemText = itemText .. " x" .. floor(entry.count)
    end
    local tag = R.GetItemTypeTag and R.GetItemTypeTag(entry) or nil
    local tagText = Text(tag) and (" |cff9aa3b2[" .. tag .. "]|r") or ""
    local testPrefix = entry.isTest and "|cff9aa3b2[TEST]|r " or ""
    local ruleText = Text(reason) and (" |cffffd166(Rule: " .. reason .. ")|r") or ""
    pcall(
        DEFAULT_CHAT_FRAME.AddMessage,
        DEFAULT_CHAT_FRAME,
        banner .. " " .. testPrefix .. verb .. " " .. itemText .. tagText .. ruleText
    )
end

local function AnnounceAutopass(entry, reason)
    AnnounceAutoAction(entry, reason, "|cffff4444[Roll Manager AUTO-PASS]|r", "Passed on")
end
R.AnnounceAutopass = AnnounceAutopass

local function AnnounceAutogreed(entry, reason)
    AnnounceAutoAction(entry, reason, "|cff4cc3ff[Roll Manager AUTO-GREED]|r", "Rolled Greed on")
end
R.AnnounceAutogreed = AnnounceAutogreed

local function OnStartLootRoll(rollID, rollTime, lootHandle)
    if not R.db or not R.db.enabled then return end
    if not Number(rollID) then return end
    if FindEntryByRollID(rollID) then return end
    local texture, name, count, quality, bop, canNeed, canGreed, canDisenchant, reasonNeed, reasonGreed, reasonDE =
        Read(GetLootRollItemInfo, rollID)
    local link = Read(GetLootRollItemLink, rollID)
    local durationMs = Number(rollTime) and rollTime or (Read(GetLootRollTimeLeft, rollID) or 60000)
    if not Number(durationMs) or durationMs <= 0 then durationMs = 60000 end
    local duration = durationMs / 1000
    nextSeq = nextSeq + 1
    local _, _, roster = R.GetGroupState()
    local members, order = {}, {}
    for _, r in ipairs(roster) do
        members[r.name] = {
            name = r.name,
            fullName = r.fullName,
            class = r.class,
            status = "PENDING",
            roll = nil,
            isWinner = false,
            isPlayer = r.isPlayer,
            online = r.online,
        }
        order[#order + 1] = r.name
    end
    local entry = {
        key = "roll_" .. nextSeq .. "_" .. tostring(rollID),
        rollID = rollID,
        lootHandle = Public(lootHandle) and lootHandle or nil,
        name = Text(name) and name or (Text(link) and link:match("%[(.-)%]")) or ("Loot Item #" .. tostring(rollID)),
        link = Text(link) and link or nil,
        itemID = ExtractItemID(link),
        texture = (Number(texture) or Text(texture)) and texture or 134400,
        count = Number(count) and max(1, floor(count)) or 1,
        quality = Number(quality) and quality or 2,
        bop = Public(bop) and bop == true or false,
        canNeed = not Public(canNeed) or canNeed ~= false,
        canGreed = not Public(canGreed) or canGreed ~= false,
        canDisenchant = Public(canDisenchant) and canDisenchant == true or false,
        reasonNeed = Public(reasonNeed) and reasonNeed or nil,
        reasonGreed = Public(reasonGreed) and reasonGreed or nil,
        reasonDE = Public(reasonDE) and reasonDE or nil,
        startedAt = Now(),
        duration = duration,
        expiresAt = Now() + duration,
        timestamp = WallTime(),
        zone = CurrentZone(),
        members = members,
        memberOrder = order,
        myVote = nil,
        myStatus = "PENDING",
        myRoll = nil,
        resolved = false,
        allPassed = false,
        archived = false,
        isTest = false,
    }
    R.currentRolls[#R.currentRolls + 1] = entry
    if not R.selectedKey or R.db.autoSelectNewest then
        R.selectedKey = entry.key
    end
    autoCloseToken = autoCloseToken + 1

    R.ApplyBlizzardFrameVisibility()
    if C_Timer and type(C_Timer.After) == "function" then
        C_Timer.After(0, R.ApplyBlizzardFrameVisibility)
    end

    local greedReason = (entry.canGreed ~= false) and R.GetAutogreedReason(entry) or nil
    if greedReason then
        entry.autoGreeded = true
        entry.autogreedReason = greedReason
        R.CastRoll(entry, R.ROLL_GREED)
        AnnounceAutogreed(entry, greedReason)
        -- Never appear on Mini Roller; stays visible as GREED in Full window & History
        RefreshAll()
        return
    end

    local autoReason = R.GetAutopassReason(entry)
    if autoReason then
        entry.autoPassed = true
        entry.autopassReason = autoReason
        R.CastRoll(entry, R.ROLL_PASS)
        AnnounceAutopass(entry, autoReason)
        -- Never appear on Mini Roller; stays visible as PASS in Full window & History
        RefreshAll()
        return
    end

    local showFull = R.ShouldPopupFull()
    local showMini = R.ShouldPopupMini()
    if showFull and R.ShowMain then R.ShowMain() end
    if showMini and not (showFull and R.db and R.db.closeMiniOnFull) and R.ShowMini then R.ShowMini() end
    if not showFull and not showMini then RefreshAll() end
end

function R.CastRoll(entry, rollType)
    if not entry or entry.resolved or entry.myVote ~= nil then return false end
    if rollType == R.ROLL_NEED and not entry.canNeed then return false end
    if rollType == R.ROLL_GREED and not entry.canGreed then return false end
    if rollType == R.ROLL_DE and not entry.canDisenchant then return false end
    entry.myVote = rollType
    local status = RollTypeToStatus(rollType)
    if entry.isTest then
        local myRoll = (rollType ~= R.ROLL_PASS) and math.random(1, 100) or nil
        RecordMemberRoll(entry, PlayerName(), status, myRoll, false, PlayerClass())
        R.CheckTestResolution(entry)
        RefreshAll()
        return true
    end
    if type(RollOnLoot) == "function" then
        pcall(RollOnLoot, entry.rollID, rollType)
    end
    RecordMemberRoll(entry, PlayerName(), status, nil, false, PlayerClass())
    RefreshAll()
    return true
end

-- Dynamic global-string pattern builder for CHAT_MSG_LOOT
local function StripLootPrefix(s)
    if not Text(s) then return nil end
    local out = s:gsub("^%s+", ""):gsub("%s+$", "")
    -- Strip leading Blizzard loot-history link / color / bracket prefixes:
    -- "|HlootHistory:1|h[Loot]|h: ...", "|cff...|HlootHistory:1|h[Loot]|h|r: ...", "[Loot]: ..."
    for _ = 1, 3 do
        local prev = out
        out = out:gsub("^|c%x%x%x%x%x%x%x%x", "")
        out = out:gsub("^|cn[^:]+:", "")
        out = out:gsub("^|H[^|]+|h%[[^%]]+%]|h|?r?:?%s*", "")
        out = out:gsub("^%[[^%]]+%]:?%s*", "")
        out = out:gsub("^|r%s*", "")
        if out == prev then break end
    end
    return out
end
R.StripLootPrefix = StripLootPrefix

local function BuildPattern(fmt, fallback)
    local src = Text(fmt) and fmt or fallback
    if not Text(src) then return nil end
    src = StripLootPrefix(src)
    if not Text(src) then return nil end
    src = src:gsub("%.$", "")
    -- Escape Lua pattern metacharacters while keeping %s / %d / %1$s placeholders
    local escaped = src:gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1")
    escaped = escaped:gsub("%%%%(%d+)%%%$s", "(.+)")
    escaped = escaped:gsub("%%%%(%d+)%%%$d", "(%%d+)")
    escaped = escaped:gsub("%%%%s", "(.+)")
    escaped = escaped:gsub("%%%%d", "(%%d+)")
    return "^" .. escaped .. "%.?$"
end

local chatPatterns = nil
local function EnsureChatPatterns()
    if chatPatterns then return chatPatterns end
    local list, seen = {}, {}
    local function add(kind, status, fmt, fallback)
        local p1 = Text(fmt) and BuildPattern(fmt, nil) or nil
        if p1 and not seen[kind .. ":" .. (status or "") .. ":" .. p1] then
            seen[kind .. ":" .. (status or "") .. ":" .. p1] = true
            list[#list + 1] = { kind = kind, status = status, pat = p1 }
        end
        local p2 = Text(fallback) and BuildPattern(fallback, nil) or nil
        if p2 and not seen[kind .. ":" .. (status or "") .. ":" .. p2] then
            seen[kind .. ":" .. (status or "") .. ":" .. p2] = true
            list[#list + 1] = { kind = kind, status = status, pat = p2 }
        end
    end
    -- Winner with roll value (no-spam formats first so they match before generic won)
    add("WIN_SELF", "NEED", _G.LOOT_ROLL_YOU_WON_NO_SPAM_NEED, "You won: %s (Need - %d)")
    add("WIN_SELF", "GREED", _G.LOOT_ROLL_YOU_WON_NO_SPAM_GREED, "You won: %s (Greed - %d)")
    add("WIN_SELF", "DE", _G.LOOT_ROLL_YOU_WON_NO_SPAM_DE, "You won: %s (Disenchant - %d)")
    add("WIN_OTHER_VAL", "NEED", _G.LOOT_ROLL_WON_NO_SPAM_NEED, "%s won: %s (Need - %d)")
    add("WIN_OTHER_VAL", "GREED", _G.LOOT_ROLL_WON_NO_SPAM_GREED, "%s won: %s (Greed - %d)")
    add("WIN_OTHER_VAL", "DE", _G.LOOT_ROLL_WON_NO_SPAM_DE, "%s won: %s (Disenchant - %d)")
    add("WIN_SELF_SIMPLE", nil, _G.LOOT_ROLL_YOU_WON, "You won: %s")
    add("WIN_OTHER_SIMPLE", nil, _G.LOOT_ROLL_WON, "%s won: %s")
    add("ALL_PASSED", nil, _G.LOOT_ROLL_ALL_PASSED, "Everyone Passed on: %s")
    -- Roll values ("Need Roll - 87 for [Item] by Alice")
    add("ROLLED", "NEED", _G.LOOT_ROLL_ROLLED_NEED, "Need Roll - %d for %s by %s")
    add("ROLLED", "GREED", _G.LOOT_ROLL_ROLLED_GREED, "Greed Roll - %d for %s by %s")
    add("ROLLED", "DE", _G.LOOT_ROLL_ROLLED_DE, "Disenchant Roll - %d for %s by %s")
    -- Selection notifications
    add("PICK_SELF", "NEED", _G.LOOT_ROLL_NEED_SELF, "You have selected Need for: %s")
    add("PICK_SELF", "GREED", _G.LOOT_ROLL_GREED_SELF, "You have selected Greed for: %s")
    add("PICK_SELF", "DE", _G.LOOT_ROLL_DISENCHANT_SELF, "You have selected Disenchant for: %s")
    add("PICK_SELF", "PASS", _G.LOOT_ROLL_PASSED_SELF, "You passed on: %s")
    add("PICK_SELF", "PASS", _G.LOOT_ROLL_PASSED_SELF_AUTO, "You automatically passed on: %s because you cannot loot that item.")
    add("PICK_OTHER", "NEED", _G.LOOT_ROLL_NEED, "%s has selected Need for: %s")
    add("PICK_OTHER", "GREED", _G.LOOT_ROLL_GREED, "%s has selected Greed for: %s")
    add("PICK_OTHER", "DE", _G.LOOT_ROLL_DISENCHANT, "%s has selected Disenchant for: %s")
    add("PICK_OTHER", "PASS", _G.LOOT_ROLL_PASSED_AUTO, "%s automatically passed on: %s because he cannot loot that item.")
    add("PICK_OTHER", "PASS", _G.LOOT_ROLL_PASSED_AUTO_FEMALE, "%s automatically passed on: %s because she cannot loot that item.")
    add("PICK_OTHER", "PASS", _G.LOOT_ROLL_PASSED, "%s passed on: %s")
    -- Last-resort loot receipt fallback (ONLY resolves an already-tracked unresolved roll)
    add("LOOT_WIN_SELF", nil, _G.LOOT_ITEM_SELF, "You receive loot: %s.")
    add("LOOT_WIN_OTHER", nil, _G.LOOT_ITEM, "%s receives loot: %s.")
    chatPatterns = list
    return chatPatterns
end

function R.ResetChatPatterns()
    chatPatterns = nil
end

local debugLootLog = {}
local function LogDebugLoot(isPublic, text, matchedKind)
    debugLootLog[#debugLootLog + 1] = {
        pub = isPublic,
        text = text,
        matched = matchedKind or "none",
    }
    if #debugLootLog > 10 then
        table.remove(debugLootLog, 1)
    end
end

local function NormalizeWho(who, me)
    local clean = StripRealm(who)
    if not clean then return nil end
    if clean:lower() == "you" then return me end
    return clean
end

local function HandleChatLoot(msg)
    if not Public(msg) then
        LogDebugLoot(false, "<secret>", "secret")
        return false
    end
    if not Text(msg) then return false end
    local cleanMsg = StripLootPrefix(msg)
    if not Text(cleanMsg) then return false end
    if #R.currentRolls == 0 then
        LogDebugLoot(true, cleanMsg, "no_rolls")
        return false
    end
    local me = PlayerName()
    for _, rule in ipairs(EnsureChatPatterns()) do
        if rule.pat then
            if rule.kind == "WIN_SELF" then
                local item, val = cleanMsg:match(rule.pat)
                if item and val then
                    local entry = FindEntryForChat(item, me, false, false)
                    RecordMemberRoll(entry, me, rule.status, tonumber(val), true, PlayerClass())
                    LogDebugLoot(true, cleanMsg, rule.kind)
                    RefreshAll(); return true
                end
            elseif rule.kind == "WIN_OTHER_VAL" then
                local who, item, val = cleanMsg:match(rule.pat)
                if who and item and val then
                    who = NormalizeWho(who, me)
                    local entry = FindEntryForChat(item, who, false, false)
                    RecordMemberRoll(entry, who, rule.status, tonumber(val), true)
                    LogDebugLoot(true, cleanMsg, rule.kind)
                    RefreshAll(); return true
                end
            elseif rule.kind == "WIN_SELF_SIMPLE" then
                local item = cleanMsg:match(rule.pat)
                if item then
                    local entry = FindEntryForChat(item, me, false, false)
                    RecordMemberRoll(entry, me, nil, nil, true, PlayerClass())
                    LogDebugLoot(true, cleanMsg, rule.kind)
                    RefreshAll(); return true
                end
            elseif rule.kind == "WIN_OTHER_SIMPLE" then
                local who, item = cleanMsg:match(rule.pat)
                if who and item then
                    who = NormalizeWho(who, me)
                    local entry = FindEntryForChat(item, who, false, false)
                    RecordMemberRoll(entry, who, nil, nil, true)
                    LogDebugLoot(true, cleanMsg, rule.kind)
                    RefreshAll(); return true
                end
            elseif rule.kind == "ALL_PASSED" then
                local item = cleanMsg:match(rule.pat)
                if item then
                    local entry = FindEntryForChat(item, nil, true, false)
                    MarkAllPassed(entry)
                    LogDebugLoot(true, cleanMsg, rule.kind)
                    RefreshAll(); return true
                end
            elseif rule.kind == "ROLLED" then
                local val, item, who = cleanMsg:match(rule.pat)
                if val and item and who then
                    who = NormalizeWho(who, me)
                    local entry = FindEntryForChat(item, who, false, true)
                    RecordMemberRoll(entry, who, rule.status, tonumber(val), false)
                    LogDebugLoot(true, cleanMsg, rule.kind)
                    RefreshAll(); return true
                end
            elseif rule.kind == "PICK_SELF" then
                local item = cleanMsg:match(rule.pat)
                if item then
                    local entry = FindEntryForChat(item, me, true, false)
                    RecordMemberRoll(entry, me, rule.status, nil, false, PlayerClass())
                    LogDebugLoot(true, cleanMsg, rule.kind)
                    RefreshAll(); return true
                end
            elseif rule.kind == "PICK_OTHER" then
                local who, item = cleanMsg:match(rule.pat)
                if who and item then
                    who = NormalizeWho(who, me)
                    local entry = FindEntryForChat(item, who, true, false)
                    RecordMemberRoll(entry, who, rule.status, nil, false)
                    LogDebugLoot(true, cleanMsg, rule.kind)
                    RefreshAll(); return true
                end
            elseif rule.kind == "LOOT_WIN_SELF" then
                local item = cleanMsg:match(rule.pat)
                if item then
                    local entry = FindEntryForChat(item, me, true, false)
                    if entry and not entry.resolved then
                        RecordMemberRoll(entry, me, nil, nil, true, PlayerClass())
                        LogDebugLoot(true, cleanMsg, rule.kind)
                        RefreshAll(); return true
                    end
                end
            elseif rule.kind == "LOOT_WIN_OTHER" then
                local who, item = cleanMsg:match(rule.pat)
                if who and item then
                    who = NormalizeWho(who, me)
                    local entry = FindEntryForChat(item, who, true, false)
                    if entry and not entry.resolved then
                        RecordMemberRoll(entry, who, nil, nil, true)
                        LogDebugLoot(true, cleanMsg, rule.kind)
                        RefreshAll(); return true
                    end
                end
            end
        end
    end
    LogDebugLoot(true, cleanMsg, "unmatched")
    return false
end
R.HandleChatLoot = HandleChatLoot

-- Source A: Native C_LootHistory (supports Classic GetItem/GetPlayerInfo and Modern 11.x Encounter/Drop APIs)
local function MapModernRollState(state)
    if not Number(state) then return nil end
    local en = Table(Enum) and Table(Enum.EncounterLootDropRollState) and Enum.EncounterLootDropRollState or nil
    if en then
        if state == en.NeedMainSpec or state == en.NeedOffSpec then return "NEED" end
        if state == en.Greed or state == en.Transmog then return "GREED" end
        if en.Disenchant and state == en.Disenchant then return "DE" end
        if state == en.Pass or state == en.NoRoll then return "PASS" end
    end
    if state == 0 or state == 1 then return "NEED"
    elseif state == 2 or state == 3 then return "GREED"
    elseif state == 4 or state == 5 then return "PASS" end
    return nil
end

local function ApplyModernDrop(drop)
    if not Table(drop) then return end
    local link = Text(drop.itemHyperlink) and drop.itemHyperlink or nil
    if not link then return end
    local entry = FindEntryForChat(link, nil, false, false)
    if not entry then return end
    if Table(drop.allRolls) then
        for _, info in ipairs(drop.allRolls) do
            if Table(info) and Text(info.playerName) then
                local st = MapModernRollState(info.state)
                local won = Public(info.isWinner) and info.isWinner == true
                RecordMemberRoll(entry, info.playerName, st, Number(info.roll) and info.roll or nil, won, Text(info.playerClass) and info.playerClass or nil)
            end
        end
    end
    if Table(drop.winner) and Text(drop.winner.playerName) then
        local w = drop.winner
        local st = MapModernRollState(w.state)
        RecordMemberRoll(entry, w.playerName, st, Number(w.roll) and w.roll or nil, true, Text(w.playerClass) and w.playerClass or nil)
    elseif Public(drop.allPassed) and drop.allPassed == true and not entry.resolved then
        MarkAllPassed(entry)
    end
end

local function SyncFromLootHistory(encounterID, lootListID)
    if not Table(C_LootHistory) then return end
    -- Classic C_LootHistory API
    if type(C_LootHistory.GetNumItems) == "function" and type(C_LootHistory.GetItem) == "function"
        and type(C_LootHistory.GetPlayerInfo) == "function" then
        local num = Read(C_LootHistory.GetNumItems)
        if Number(num) and num > 0 then
            for idx = 1, num do
                local rollID, itemLink, numPlayers, isDone, winnerIdx = Read(C_LootHistory.GetItem, idx)
                local entry = (Number(rollID) and FindEntryByRollID(rollID))
                    or (Text(itemLink) and FindEntryForChat(itemLink, nil, false, false))
                if entry and Number(numPlayers) and numPlayers > 0 then
                    for pIdx = 1, numPlayers do
                        local pName, pClass, rType, rVal, isWinner = Read(C_LootHistory.GetPlayerInfo, idx, pIdx)
                        if Text(pName) then
                            local status = Number(rType) and RollTypeToStatus(rType) or nil
                            local won = (Public(isWinner) and isWinner == true)
                                or (Number(winnerIdx) and winnerIdx == pIdx)
                            RecordMemberRoll(entry, pName, status, Number(rVal) and rVal or nil, won, Text(pClass) and pClass or nil)
                        end
                    end
                    if Public(isDone) and isDone == true and not entry.resolved then
                        entry.resolved = true
                        ArchiveEntry(entry)
                        ScheduleAutoClose()
                    end
                end
            end
        end
    end
    -- Modern 11.x C_LootHistory API
    if Number(encounterID) and Number(lootListID) and type(C_LootHistory.GetSortedInfoForDrop) == "function" then
        ApplyModernDrop(Read(C_LootHistory.GetSortedInfoForDrop, encounterID, lootListID))
    elseif Number(encounterID) and type(C_LootHistory.GetSortedDropsForEncounter) == "function" then
        local drops = Read(C_LootHistory.GetSortedDropsForEncounter, encounterID)
        if Table(drops) then
            for _, drop in ipairs(drops) do ApplyModernDrop(drop) end
        end
    elseif type(C_LootHistory.GetAllEncounterInfos) == "function" and type(C_LootHistory.GetSortedDropsForEncounter) == "function" then
        local infos = Read(C_LootHistory.GetAllEncounterInfos)
        if Table(infos) then
            local startIdx = max(1, #infos - 2)
            for i = startIdx, #infos do
                local info = infos[i]
                if Table(info) and Number(info.lootListID or info.encounterID) then
                    local encID = info.lootListID or info.encounterID
                    local drops = Read(C_LootHistory.GetSortedDropsForEncounter, encID)
                    if Table(drops) then
                        for _, drop in ipairs(drops) do ApplyModernDrop(drop) end
                    end
                end
            end
        end
    end
    RefreshAll()
end
R.SyncFromLootHistory = SyncFromLootHistory

function R.PrintDebug()
    local function out(s)
        if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cffc8b3efRoll Manager:|r " .. s) end
    end
    local kind, count, roster = R.GetGroupState()
    local names = {}
    for _, m in ipairs(roster) do names[#names + 1] = m.name end
    out(string.format("v%s | %s (%d): %s | activeRolls=%d", R.version, kind, count, table.concat(names, ", "), #R.currentRolls))
    local lh = Table(C_LootHistory) and ((type(C_LootHistory.GetItem) == "function" and "classic") or (type(C_LootHistory.GetSortedDropsForEncounter) == "function" and "modern") or "present") or "nil"
    out("C_LootHistory=" .. lh .. " | hideBlizz=" .. tostring(R.db and R.db.hideBlizzardFrames) .. " | skipBoP=" .. tostring(R.db and R.db.autoConfirmBoP))
    local start = max(1, #debugLootLog - 4)
    for i = start, #debugLootLog do
        local d = debugLootLog[i]
        out(string.format("  chat[%d] (%s/%s): %s", i, d.pub and "pub" or "secret", d.matched, tostring(d.text):sub(1, 90)))
    end
end

-- Simulated Test Roll Engine (tagged isTest = true, never pollutes real RollManagerDB.history)
local TEST_ITEMS = {
    { name = "Blade of Eternal Darkness", quality = 4, bop = true, canDE = true, icon = 135349, id = 17780, typeTag = "Dagger" },
    { name = "Hand of Justice", quality = 3, bop = true, canDE = true, icon = 134914, id = 11815 },
    { name = "Righteous Orb", quality = 2, bop = false, canDE = false, icon = 135224, id = 12811 },
    { name = "Savage Gladiator Chain", quality = 4, bop = true, canDE = true, icon = 132631, id = 11726, typeTag = "Mail" },
    { name = "Small Radiant Shard", quality = 3, bop = false, canDE = false, icon = 132875, id = 11177 },
}
local TEST_MATES = {
    { name = "Valkor", class = "WARRIOR" },
    { name = "Seraphina", class = "PRIEST" },
    { name = "Shadeblade", class = "ROGUE" },
    { name = "Thornweave", class = "DRUID" },
}

function R.CheckTestResolution(entry)
    if not entry or not entry.isTest or entry.resolved then return end
    for _, key in ipairs(entry.memberOrder) do
        if entry.members[key].status == "PENDING" then return end
    end
    local best, bestPrio, bestVal = nil, 0, -1
    local prioMap = { NEED = 3, GREED = 2, DE = 2, PASS = 0 }
    for _, key in ipairs(entry.memberOrder) do
        local m = entry.members[key]
        local p = prioMap[m.status] or 0
        local v = m.roll or 0
        if p > 0 and (p > bestPrio or (p == bestPrio and v > bestVal)) then
            best, bestPrio, bestVal = m, p, v
        end
    end
    if best then
        RecordMemberRoll(entry, best.name, best.status, best.roll, true, best.class)
    else
        MarkAllPassed(entry)
    end
end

function R.ExpireRoll(entry, force)
    if not entry or entry.resolved then return false end
    if not entry.isTest and not force and type(GetLootRollTimeLeft) == "function" then
        local left = Read(GetLootRollTimeLeft, entry.rollID)
        if Number(left) and left > 0 then
            return false
        end
    end
    local changed = false
    if entry.myVote == nil then
        entry.myVote = R.ROLL_PASS
        entry.myStatus = "PASS"
        RecordMemberRoll(entry, PlayerName(), "PASS", nil, false, PlayerClass())
        if not entry.isTest and type(RollOnLoot) == "function" then
            pcall(RollOnLoot, entry.rollID, R.ROLL_PASS)
        end
        changed = true
    end
    if entry.isTest then
        for _, m in pairs(entry.members) do
            if m.status == "PENDING" then m.status = "PASS" end
        end
        R.CheckTestResolution(entry)
        changed = true
    elseif force or Now() >= (entry.expiresAt or 0) + 3 then
        for _, m in pairs(entry.members) do
            if m.status == "PENDING" then m.status = "PASS" end
        end
        if not entry.resolved then
            entry.resolved = true
            entry.allPassed = (entry.winner == nil)
            ArchiveEntry(entry)
            ScheduleAutoClose()
        end
        changed = true
    end
    if changed then RefreshAll() end
    return changed
end

function R.CheckExpiredRolls()
    local now = Now()
    local anyChanged = false
    for _, entry in ipairs(R.currentRolls) do
        if not entry.resolved and entry.expiresAt and now >= entry.expiresAt then
            if R.ExpireRoll(entry, false) then
                anyChanged = true
            end
        end
    end
    return anyChanged
end

function R.SimulateRoll(count, instant, forceMini, durationOverride)
    count = max(1, min(10, floor(tonumber(count) or 1)))
    local dur = Number(durationOverride) and max(2, durationOverride) or 15

    local function spawnOne(i, expireOffset)
        testRollCounter = testRollCounter + 1
        nextSeq = nextSeq + 1
        local spec = TEST_ITEMS[((nextSeq - 1) % #TEST_ITEMS) + 1]
        local hex = QUALITY_HEX[spec.quality] or "ffffff"
        local link = string.format("|cff%s|Hitem:%d::::::::60:::::::|h[%s]|h|r", hex, spec.id, spec.name)
        local members, order = {}, {}
        local me = PlayerName()
        members[me] = { name = me, fullName = me, class = PlayerClass(), status = "PENDING", roll = nil, isWinner = false, isPlayer = true, online = true }
        order[#order + 1] = me
        for _, mate in ipairs(TEST_MATES) do
            members[mate.name] = { name = mate.name, fullName = mate.name, class = mate.class, status = "PENDING", roll = nil, isWinner = false, isPlayer = false, online = true }
            order[#order + 1] = mate.name
        end
        local started = Now()
        local entry = {
            key = "test_" .. nextSeq .. "_" .. testRollCounter,
            rollID = testRollCounter,
            name = spec.name,
            link = link,
            itemID = spec.id,
            texture = spec.icon,
            count = 1,
            quality = spec.quality,
            bop = spec.bop,
            canNeed = true,
            canGreed = true,
            canDisenchant = spec.canDE,
            startedAt = started,
            duration = dur,
            expiresAt = started + dur + (expireOffset or 0),
            timestamp = WallTime(),
            zone = CurrentZone(),
            members = members,
            memberOrder = order,
            myVote = nil,
            myStatus = "PENDING",
            myRoll = nil,
            resolved = false,
            allPassed = false,
            archived = false,
            isTest = true,
            testTypeTag = spec.typeTag,
        }
        R.currentRolls[#R.currentRolls + 1] = entry
        if i == 1 or (R.db and R.db.autoSelectNewest) then
            R.selectedKey = entry.key
        end
        if not instant and C_Timer and C_Timer.After then
            local choices = { "NEED", "GREED", "PASS", "GREED" }
            for idx, mate in ipairs(TEST_MATES) do
                local choice = choices[((idx + i - 2) % #choices) + 1]
                local delay = 0.8 * idx
                C_Timer.After(delay, function()
                    if entry.resolved then return end
                    local val = (choice ~= "PASS") and math.random(12, 99) or nil
                    RecordMemberRoll(entry, mate.name, choice, val, false, mate.class)
                    R.CheckTestResolution(entry)
                    RefreshAll()
                end)
            end
        end
        R.ApplyBlizzardFrameVisibility()
    if C_Timer and type(C_Timer.After) == "function" then
        C_Timer.After(0, R.ApplyBlizzardFrameVisibility)
    end

        local greedReason = (entry.canGreed ~= false) and R.GetAutogreedReason(entry) or nil
        if greedReason then
            entry.autoGreeded = true
            entry.autogreedReason = greedReason
            R.CastRoll(entry, R.ROLL_GREED)
            AnnounceAutogreed(entry, greedReason)
            if not forceMini and R.ShowMain then R.ShowMain() else RefreshAll() end
            return
        end

        local autoReason = R.GetAutopassReason(entry)
        if autoReason then
            entry.autoPassed = true
            entry.autopassReason = autoReason
            R.CastRoll(entry, R.ROLL_PASS)
            AnnounceAutopass(entry, autoReason)
            if not forceMini and R.ShowMain then R.ShowMain() else RefreshAll() end
            return
        end
        if forceMini then
            if R.ShowMini then R.ShowMini() else RefreshAll() end
        else
            local showFull = not (R.db and R.db.outOfCombatBigOnly and R.InCombat())
            local showMini = (R.db and R.db.alwaysShowMini == true) or (not showFull)
            if showFull and R.ShowMain then R.ShowMain() end
            if showMini and not (showFull and R.db and R.db.closeMiniOnFull) and R.ShowMini then R.ShowMini() end
            if not showFull and not showMini then RefreshAll() end
        end
    end

    if not instant and count > 1 and C_Timer and C_Timer.After then
        spawnOne(1, 0)
        for i = 2, count do
            C_Timer.After((i - 1) * 0.5, function() spawnOne(i, 0) end)
        end
    else
        for i = 1, count do
            spawnOne(i, (i - 1) * 0.5)
        end
    end
end

-- Optional Blizzard GroupLoot frame suppression (zero-taint, combat-safe).
-- Never call :Hide(), :Show(), :SetScale(), :SetSize(), :SetPoint(),
-- :ClearAllPoints(), or :SetParent() on GroupLootContainer or GroupLootFrame1..N:
-- GroupLootContainer is a UIParentBottomManagedFrameContainer / Edit Mode child,
-- so calling :Hide() taints UIParentManagedFrameMixin:OnHide ->
-- EditModeManagerFrame:UpdateBottomActionBarPositions() and blocks action bars.
local blizzFrames = {}
local blizzGlobalsHooked = {}
local writingBlizzAlpha = false

local BLIZZ_BUTTON_KEYS = {
    "NeedButton", "GreedButton", "PassButton", "DisenchantButton",
    "IconFrame", "RollButton", "CancelButton",
}

local function Pack(...)
    return { n = select("#", ...), ... }
end

local function WantHideBlizzard()
    return R.db ~= nil and R.db.enabled == true and R.db.hideBlizzardFrames == true
end

local function IsFrameObj(f)
    return Public(f) and (type(f) == "table" or type(f) == "userdata")
end

local function SafeIsForbidden(f)
    return Read(f.IsForbidden, f) == true
end

local function CollectSubParts(frame)
    local parts, seen = {}, {}
    local function Add(obj)
        if not IsFrameObj(obj) or seen[obj] or SafeIsForbidden(obj) then return end
        if type(obj.SetAlpha) ~= "function" then return end
        seen[obj] = true
        parts[#parts + 1] = obj
    end
    for _, key in ipairs(BLIZZ_BUTTON_KEYS) do
        local ok, child = pcall(function() return frame[key] end)
        if ok then Add(child) end
    end
    if type(frame.GetRegions) == "function" then
        local res = Pack(pcall(frame.GetRegions, frame))
        if res[1] then
            for i = 2, res.n do Add(res[i]) end
        end
    end
    if type(frame.GetChildren) == "function" then
        local res = Pack(pcall(frame.GetChildren, frame))
        if res[1] then
            for i = 2, res.n do Add(res[i]) end
        end
    end
    return parts
end

local function CollectInteractiveParts(frame)
    local parts, seen = {}, {}
    local function Add(part)
        if not IsFrameObj(part) or seen[part] or SafeIsForbidden(part) then return end
        if type(part.EnableMouse) ~= "function" and type(part.SetMouseMotionEnabled) ~= "function" then return end
        seen[part] = true
        parts[#parts + 1] = part
    end
    Add(frame)
    for _, key in ipairs(BLIZZ_BUTTON_KEYS) do
        local ok, child = pcall(function() return frame[key] end)
        if ok then Add(child) end
    end
    if type(frame.GetChildren) == "function" then
        local res = Pack(pcall(frame.GetChildren, frame))
        if res[1] then
            for i = 2, res.n do Add(res[i]) end
        end
    end
    return parts
end

local function SetBlizzAlpha(frame, value)
    if type(frame.SetAlpha) ~= "function" then return end
    writingBlizzAlpha = true
    pcall(frame.SetAlpha, frame, value)
    writingBlizzAlpha = false
end

local function ApplyBlizzFrame(frame)
    local state = blizzFrames[frame]
    if not state or state.applying or not IsFrameObj(frame) or SafeIsForbidden(frame) then return end
    state.applying = true
    if WantHideBlizzard() then
        if not state.suppressed then
            local curAlpha = Read(frame.GetAlpha, frame)
            if Number(curAlpha) and curAlpha > 0 then state.alpha = curAlpha end
        end
        local curAlpha = Read(frame.GetAlpha, frame)
        if not Number(curAlpha) or curAlpha ~= 0 then
            SetBlizzAlpha(frame, 0)
        end
        if not state.isContainer then
            for _, part in ipairs(CollectSubParts(frame)) do
                if state.partAlpha[part] == nil then
                    local a = Read(part.GetAlpha, part)
                    state.partAlpha[part] = Number(a) and a or 1
                end
                local pa = Read(part.GetAlpha, part)
                if not Number(pa) or pa ~= 0 then
                    pcall(part.SetAlpha, part, 0)
                end
            end
            for _, part in ipairs(CollectInteractiveParts(frame)) do
                if type(part.EnableMouse) == "function" then
                    if state.mouse[part] == nil then
                        local enabled = Read(part.IsMouseEnabled, part)
                        state.mouse[part] = Public(enabled) and (enabled == true) or (part ~= frame)
                    end
                    pcall(part.EnableMouse, part, false)
                end
                if type(part.SetMouseMotionEnabled) == "function" then
                    if state.mouseMotion[part] == nil then
                        local motion = Read(part.IsMouseMotionEnabled, part)
                        state.mouseMotion[part] = Public(motion) and (motion == true) or (part ~= frame)
                    end
                    pcall(part.SetMouseMotionEnabled, part, false)
                end
            end
        end
        state.suppressed = true
    elseif state.suppressed then
        state.suppressed = nil
        SetBlizzAlpha(frame, state.alpha or 1)
        for part, origAlpha in pairs(state.partAlpha) do
            if IsFrameObj(part) and not SafeIsForbidden(part) and type(part.SetAlpha) == "function" then
                pcall(part.SetAlpha, part, origAlpha or 1)
            end
        end
        state.partAlpha = {}
        for part, wasEnabled in pairs(state.mouse) do
            if IsFrameObj(part) and not SafeIsForbidden(part) and type(part.EnableMouse) == "function" then
                pcall(part.EnableMouse, part, wasEnabled == true)
            end
        end
        state.mouse = {}
        for part, wasMotion in pairs(state.mouseMotion) do
            if IsFrameObj(part) and not SafeIsForbidden(part) and type(part.SetMouseMotionEnabled) == "function" then
                pcall(part.SetMouseMotionEnabled, part, wasMotion == true)
            end
        end
        state.mouseMotion = {}
    end
    state.applying = nil
end

local function HookBlizzFrame(frame, isContainer)
    if not IsFrameObj(frame) or SafeIsForbidden(frame) then return end
    if blizzFrames[frame] then
        if isContainer then blizzFrames[frame].isContainer = true end
        return
    end
    local alpha = Read(frame.GetAlpha, frame)
    blizzFrames[frame] = {
        alpha = (Number(alpha) and alpha > 0) and alpha or 1,
        isContainer = isContainer == true,
        partAlpha = {},
        mouse = {},
        mouseMotion = {},
    }
    if type(frame.HookScript) == "function" then
        pcall(frame.HookScript, frame, "OnShow", function(self) ApplyBlizzFrame(self) end)
    end
    if type(hooksecurefunc) == "function" then
        if type(frame.Show) == "function" then
            pcall(hooksecurefunc, frame, "Show", function(self) ApplyBlizzFrame(self) end)
        end
        if type(frame.SetAlpha) == "function" then
            pcall(hooksecurefunc, frame, "SetAlpha", function(self, value)
                if writingBlizzAlpha then return end
                local st = blizzFrames[self]
                if st and Number(value) and value > 0 then st.alpha = value end
                ApplyBlizzFrame(self)
            end)
        end
    end
end

local function HookBlizzGlobals()
    if type(hooksecurefunc) ~= "function" then return end
    if not blizzGlobalsHooked.GroupLootFrame_OpenNewFrame and type(_G.GroupLootFrame_OpenNewFrame) == "function" then
        blizzGlobalsHooked.GroupLootFrame_OpenNewFrame = true
        pcall(hooksecurefunc, "GroupLootFrame_OpenNewFrame", function()
            R.ApplyBlizzardFrameVisibility()
        end)
    end
    if not blizzGlobalsHooked.GroupLootContainer_AddFrame and type(_G.GroupLootContainer_AddFrame) == "function" then
        blizzGlobalsHooked.GroupLootContainer_AddFrame = true
        pcall(hooksecurefunc, "GroupLootContainer_AddFrame", function(_, frame)
            if frame then HookBlizzFrame(frame, false) end
            R.ApplyBlizzardFrameVisibility()
        end)
    end
    if not blizzGlobalsHooked.GroupLootContainer_Update and type(_G.GroupLootContainer_Update) == "function" then
        blizzGlobalsHooked.GroupLootContainer_Update = true
        pcall(hooksecurefunc, "GroupLootContainer_Update", function()
            R.ApplyBlizzardFrameVisibility()
        end)
    end
end

function R.ApplyBlizzardFrameVisibility()
    if not R.db then return end
    HookBlizzGlobals()
    local container = _G.GroupLootContainer
    if IsFrameObj(container) then
        HookBlizzFrame(container, true)
        local okRF, rf = pcall(function() return container.rollFrames end)
        if okRF and Table(rf) then
            for _, f in pairs(rf) do HookBlizzFrame(f, false) end
        end
        if type(container.GetChildren) == "function" then
            local res = Pack(pcall(container.GetChildren, container))
            if res[1] then
                for i = 2, res.n do
                    HookBlizzFrame(res[i], false)
                end
            end
        end
    end
    local limit = max(Number(_G.NUM_GROUP_LOOT_FRAMES) and _G.NUM_GROUP_LOOT_FRAMES or 4, 8)
    for i = 1, limit do
        HookBlizzFrame(_G["GroupLootFrame" .. i], false)
    end
    for frame in pairs(blizzFrames) do
        ApplyBlizzFrame(frame)
    end
end

function R.SetOption(key, value)
    if key == "scale" then key = "fullScale" end
    if not R.db or DEFAULTS[key] == nil then return end
    if key == "showDisenchant" then
        if not Table(R.db.showDisenchantByChar) then R.db.showDisenchantByChar = {} end
        local flag = value == true
        R.db.showDisenchantByChar[CharKey()] = flag
        R.db.showDisenchant = flag
    elseif type(DEFAULTS[key]) == "boolean" then
        R.db[key] = value == true
    elseif (key == "fullScale" or key == "miniScale" or key == "settingsScale") and Number(value) then
        R.db[key] = ClampScale(value)
    elseif key == "autoCloseDelay" and Number(value) then
        R.db.autoCloseDelay = max(1, min(30, floor(value + 0.5)))
    elseif (key == "autopassLevelGap" or key == "autogreedLevelGap") and Number(value) then
        R.db[key] = max(1, min(60, floor(value + 0.5)))
    end
    if key == "hideBlizzardFrames" or key == "enabled" then
        R.ApplyBlizzardFrameVisibility()
    end
    if R.ApplyWindowScale then R.ApplyWindowScale() end
    if R.RefreshSettings then R.RefreshSettings() end
    if R.RefreshAutopass then R.RefreshAutopass() end
    if R.RefreshAutogreed then R.RefreshAutogreed() end
    RefreshAll()
end

-- Slash Commands
SLASH_ARCHMAGEXROLLMANAGER1 = "/rm"
SLASH_ARCHMAGEXROLLMANAGER2 = "/rollmanager"
SlashCmdList.ARCHMAGEXROLLMANAGER = function(msg)
    local cmd, arg = type(msg) == "string" and msg:match("^%s*(%S*)%s*(.-)%s*$") or "", ""
    cmd = (cmd or ""):lower()
    if cmd == "history" or cmd == "hist" then
        if R.OpenHistory then R.OpenHistory() end
    elseif cmd == "autopass" or cmd == "ap" then
        if R.OpenAutopass then R.OpenAutopass() end
    elseif cmd == "autogreed" or cmd == "ag" then
        if R.OpenAutogreed then R.OpenAutogreed() end
    elseif cmd == "settings" or cmd == "config" or cmd == "options" then
        if R.OpenSettings then R.OpenSettings() end
    elseif cmd == "clear" or cmd == "reset" then
        R.ClearCurrentSession()
    elseif cmd == "mini" then
        if R.ToggleMini then R.ToggleMini() end
    elseif cmd == "debug" then
        R.PrintDebug()
    elseif cmd == "testmini" then
        R.SimulateRoll(tonumber(arg) or 5, false, true)
    elseif cmd == "test5" then
        R.SimulateRoll(5, false)
    elseif cmd == "test" then
        R.SimulateRoll(tonumber(arg) or 1, false)
    else
        if R.ToggleMain then R.ToggleMain() end
    end
end

-- ArchmageX Hub Registration
local function RegisterHub()
    local hub = _G.ArchmageX
    if not hub or type(hub.Register) ~= "function" then return end
    hub:Register("RollManager", {
        title = R.title,
        version = R.version,
        alias = "rm",
        category = "bags",
        icon = R.icon,
        description = "Dual-pane party & raid loot roll manager with clear Need/Greed/Pass controls, ready-check member roll status, and full roll history.",
        open = function() if R.ToggleMain then R.ToggleMain() end end,
        settings = function() if R.OpenSettings then R.OpenSettings() end end,
        isEnabled = function() return R.db and R.db.enabled == true end,
        setEnabled = function(v) R.SetOption("enabled", v == true) end,
    })
end

local BOP_ROLL_POPUPS = { "CONFIRM_LOOT_ROLL", "CONFIRM_DISENCHANT_ROLL" }
local BOP_LOOT_POPUPS = { "LOOT_BIND", "LOOT_BIND_CONFIRM" }

local function DismissBoPPopups(whichList)
    if not R.db or not R.db.enabled or not R.db.autoConfirmBoP then return end
    local want = {}
    for _, which in ipairs(whichList) do
        want[which] = true
        if type(_G.StaticPopup_Hide) == "function" then
            pcall(_G.StaticPopup_Hide, which)
        end
    end
    local count = Number(_G.STATICPOPUP_NUMDIALOGS) and _G.STATICPOPUP_NUMDIALOGS or 4
    for i = 1, count do
        local dlg = _G["StaticPopup" .. i]
        if IsFrameObj(dlg) and not SafeIsForbidden(dlg) then
            local okW, which = pcall(function() return dlg.which end)
            if okW and Text(which) and want[which] and Read(dlg.IsShown, dlg) == true and type(dlg.Hide) == "function" then
                pcall(dlg.Hide, dlg)
            end
        end
    end
end

local function HideBoPPopups(whichList)
    DismissBoPPopups(whichList)
    if C_Timer and type(C_Timer.After) == "function" then
        C_Timer.After(0, function()
            DismissBoPPopups(whichList)
        end)
    end
end

local events = CreateFrame("Frame")
R.events = events
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(self, event, arg1, arg2, arg3)
    if event == "ADDON_LOADED" then
        if arg1 == ADDON and not R.db then
            R.LoadSettings()
            R.ApplyBlizzardFrameVisibility()
            local kind, _, _, sig = R.GetGroupState()
            lastGroupKind, lastGroupSignature, hadGroup = kind, sig, kind ~= "SOLO"
            for _, ev in ipairs({
                "START_LOOT_ROLL", "CANCEL_LOOT_ROLL", "CANCEL_ALL_LOOT_ROLLS",
                "CONFIRM_LOOT_ROLL", "CONFIRM_DISENCHANT_ROLL", "LOOT_BIND_CONFIRM", "LOOT_ROLLS_COMPLETE",
                "CHAT_MSG_LOOT",
                "LOOT_HISTORY_ROLL_CHANGED", "LOOT_HISTORY_UPDATE_DROP", "LOOT_HISTORY_UPDATE_ENCOUNTER", "LOOT_HISTORY_FULL_UPDATE",
                "GROUP_ROSTER_UPDATE", "GROUP_JOINED", "GROUP_LEFT",
                "SKILL_LINES_CHANGED", "SPELLS_CHANGED",
                "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED",
            }) do
                pcall(self.RegisterEvent, self, ev)
            end
        end
        if arg1 == ADDON or arg1 == "ArchmageX" then
            RegisterHub()
            if R.SyncTheme then R.SyncTheme() elseif R.RefreshTheme then R.RefreshTheme() end
        end
    elseif event == "START_LOOT_ROLL" then
        OnStartLootRoll(arg1, arg2, arg3)
    elseif event == "CANCEL_LOOT_ROLL" then
        local entry = Number(arg1) and FindEntryByRollID(arg1)
        if entry and not entry.resolved then
            entry.rollClosed = true
            if entry.myVote == nil then
                entry.myVote = R.ROLL_PASS
                entry.myStatus = "PASS"
                RecordMemberRoll(entry, PlayerName(), "PASS", nil, false, PlayerClass())
            end
            local anyPending = false
            for _, m in pairs(entry.members) do
                if m.status == "PENDING" then anyPending = true; break end
            end
            if not anyPending then
                entry.resolved = true
                entry.allPassed = (entry.winner == nil)
                ArchiveEntry(entry)
                ScheduleAutoClose()
            end
            RefreshAll()
        end
    elseif event == "CANCEL_ALL_LOOT_ROLLS" then
        for _, entry in ipairs(R.currentRolls) do
            if not entry.resolved and not entry.isTest then
                entry.resolved = true
                ArchiveEntry(entry)
            end
        end
        ScheduleAutoClose()
        RefreshAll()
    elseif event == "CONFIRM_LOOT_ROLL" or event == "CONFIRM_DISENCHANT_ROLL" then
        if R.db and R.db.enabled and R.db.autoConfirmBoP and Number(arg1) and Number(arg2) then
            if type(ConfirmLootRoll) == "function" then
                pcall(ConfirmLootRoll, arg1, arg2)
            end
            HideBoPPopups(BOP_ROLL_POPUPS)
        end
    elseif event == "LOOT_BIND_CONFIRM" then
        if R.db and R.db.enabled and R.db.autoConfirmBoP and Number(arg1) then
            if type(ConfirmLootSlot) == "function" then
                pcall(ConfirmLootSlot, arg1)
            end
            HideBoPPopups(BOP_LOOT_POPUPS)
        end
    elseif event == "LOOT_ROLLS_COMPLETE" then
        SyncFromLootHistory()
    elseif event == "CHAT_MSG_LOOT" then
        HandleChatLoot(arg1)
    elseif event == "LOOT_HISTORY_UPDATE_DROP" then
        SyncFromLootHistory(arg1, arg2)
    elseif event == "LOOT_HISTORY_UPDATE_ENCOUNTER" then
        SyncFromLootHistory(arg1)
    elseif event == "LOOT_HISTORY_ROLL_CHANGED" or event == "LOOT_HISTORY_FULL_UPDATE" then
        SyncFromLootHistory()
    elseif event == "GROUP_ROSTER_UPDATE" or event == "GROUP_JOINED" or event == "GROUP_LEFT" then
        CheckGroupSessionChange(event)
    elseif event == "PLAYER_REGEN_ENABLED" then
        R.ApplyBlizzardFrameVisibility()
    elseif event == "SKILL_LINES_CHANGED" or event == "SPELLS_CHANGED" then
        if R.db then R.db.showDisenchant = R.IsDisenchantShown() end
        if R.RefreshSettings then R.RefreshSettings() end
        RefreshAll()
    elseif event == "PLAYER_ENTERING_WORLD" then
        if R.db then
            R.db.showDisenchant = R.IsDisenchantShown()
            MigrateLegacyArmorAutopass()
        end
        R.ApplyBlizzardFrameVisibility()
        if R.SyncTheme then R.SyncTheme() elseif R.RefreshTheme then R.RefreshTheme() end
        if R.RefreshSettings then R.RefreshSettings() end
        if R.RefreshAutopass then R.RefreshAutopass() end
        if R.RefreshAutogreed then R.RefreshAutogreed() end
        RefreshAll()
    end
end)

local expireAcc = 0
local function OnExpireUpdate(_, elapsed)
    if #R.currentRolls == 0 then
        expireAcc = 0
        events:SetScript("OnUpdate", nil)
        return
    end
    expireAcc = expireAcc + (elapsed or 0)
    if expireAcc < 0.25 then return end
    expireAcc = 0
    R.CheckExpiredRolls()
end
SyncExpireTicker = function()
    if #R.currentRolls > 0 then
        if events:GetScript("OnUpdate") ~= OnExpireUpdate then
            expireAcc = 0
            events:SetScript("OnUpdate", OnExpireUpdate)
        end
    else
        expireAcc = 0
        if events:GetScript("OnUpdate") ~= nil then
            events:SetScript("OnUpdate", nil)
        end
    end
end
SyncExpireTicker()

RegisterHub()
