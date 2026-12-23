local _, _AMX = ...; local M = _AMX and _AMX.Module and _AMX.Module("PowerCastBar") or _AMX
M.version = "0.1.76"
M.icon = "Interface\\AddOns\\ArchmageX\\Modules\\PowerCastBar\\Icon"
M.defaults = {
    enabled = true, color = "438ACA", progressColor = "252525", backgroundBar = "1A1A1C", specColor = false, globalColorCentered = false, spellColor = false, latency = true,
    width = 360, height = 28, budgetWidth = 283, budgetHeight = 5, edgePadding = 4, buffSize = 28, showProcIcons = true, hideProcsOnCentered = true,
    budgetMatchWidth = true, budgetBlocks = false, budgetProgress = false, budgetSeparateProgress = false, dividerWidth = 2, locked = false,
    capReagents = true, fractional = true, percent = false, hideFree = false,
    powerColor = false, blizzardBorder = false, silverBorder = false, blizzardTexture = false, blizzardGlow = false, linger = .5, fade = .25, x = 0, y = -160,
    showCastTotal = false,
    scannerHead = "DBF7FF", scannerGlow = "298EE6", scannerTail = "403756", scannerSeconds = .8,
    scannerTrailPercent = 23.8, scannerGlowPercent = 65,
}
M.dimensions = { width = {180, 1100}, height = {18, 96}, budgetWidth = {40, 1024}, budgetHeight = {2, 96}, dividerWidth = {1, 12}, edgePadding = {0, 32}, buffSize = {16, 64} }
M.decimals = { linger = {0, 10}, fade = {0, 5}, x = {-10000, 10000}, y = {-10000, 10000}, scannerSeconds = {.2, 4},
    scannerTrailPercent = {0, 100}, scannerGlowPercent = {0, 100} }

function M.Secret(value)
    return issecretvalue and issecretvalue(value)
end

function M.Number(value)
    return not M.Secret(value) and type(value) == "number" and value == value and math.abs(value) < math.huge
end

function M.Present(value)
    return M.Secret(value) or value ~= nil
end

function M.Read(fn, ...)
    if type(fn) == "function" then return fn(...) end
end

function M.Safe(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, value = pcall(fn, ...)
    if ok then return value end
end

function M.Method(object, method, ...)
    local kind = type(object)
    if (kind == "table" or kind == "userdata") and type(object[method]) == "function" then
        return pcall(object[method], object, ...)
    end
    return false
end

function M.Clamp(value, low, high)
    return math.max(low, math.min(high, value))
end

function M.NormalizeNumber(key, value)
    local range = M.dimensions[key] or M.decimals[key]
    if not range or not M.Number(value) then return end
    local precision = M.decimals[key] and 100 or 1
    return math.floor(M.Clamp(value, range[1], range[2]) * precision + .5) / precision
end

function M.NormalizeHex(value)
    if M.Secret(value) or type(value) ~= "string" then return end
    local digits = value:match("^%s*#?(%x%x%x%x%x%x)%s*$")
    return digits and digits:upper()
end

function M.InitDB()
    if type(PowerCastBarDB) ~= "table" then PowerCastBarDB = {} end
    M.db = PowerCastBarDB
    if type(M.db.globalColorCentered) ~= "boolean" and type(M.db.specColorCentered) == "boolean" then
        M.db.globalColorCentered = M.db.specColorCentered
    end
    for key, value in pairs(M.defaults) do
        if type(M.db[key]) ~= type(value) then M.db[key] = value end
    end
    M.db.color = M.NormalizeHex(M.db.color) or M.defaults.color
    M.db.progressColor = M.NormalizeHex(M.db.progressColor) or M.defaults.progressColor
    -- Move the previous default once. Explicit custom colors, including a
    -- later choice to use the old grey, survive subsequent reloads.
    if (M.Secret(M.db.progressDefaultVersion) or M.db.progressDefaultVersion~=1) and M.db.progressColor=="4D4D4D" then
        M.db.progressColor=M.defaults.progressColor
    end
    M.db.progressDefaultVersion=1
    M.db.backgroundBar=M.NormalizeHex(M.db.backgroundBar) or M.defaults.backgroundBar
    for _, key in ipairs({"scannerHead", "scannerGlow", "scannerTail"}) do
        M.db[key] = M.NormalizeHex(M.db[key]) or M.defaults[key]
    end
    -- Older settings stored the default palette explicitly. Replace only
    -- the complete original trio, once, so custom palettes survive reloads.
    if M.db.scannerPaletteVersion == nil then
        if M.db.scannerHead == "FF6158" and M.db.scannerGlow == "FF2018" and M.db.scannerTail == "990C08" then
            M.db.scannerHead = M.defaults.scannerHead
            M.db.scannerGlow = M.defaults.scannerGlow
            M.db.scannerTail = M.defaults.scannerTail
        end
        M.db.scannerPaletteVersion = 1
    end
    if M.db.spellColor then M.db.specColor = false end
    for _, fields in ipairs({M.dimensions, M.decimals}) do
        for key in pairs(fields) do M.db[key] = M.NormalizeNumber(key, M.db[key]) or M.defaults[key] end
    end
    if M.InitSchoolColors then M.InitSchoolColors() end
    M.InitCastHistory()
end

local specs = {
    [62] = "A886E6", [63] = "ED693F", [64] = "81CEF2",
    [65] = "F2DC97", [66] = "B4ABEA", [70] = "F29BA9",
    [71] = "DA8F7D", [72] = "DF6560", [73] = "AA9786",
    [102] = "A8A6EA", [103] = "E5A06C", [104] = "BE9470", [105] = "A3CE8E",
    [250] = "CD6C7D", [251] = "92CCE5", [252] = "A7C976",
    [253] = "A3C98A", [254] = "DAAC74", [255] = "B9CE74",
    [256] = "ECD193", [257] = "EDE7D6", [258] = "A697D4",
    [259] = "A9CE83", [260] = "E4AE67", [261] = "B68CC6",
    [262] = "78ADEB", [263] = "A8CFE8", [264] = "81CBC3",
    [265] = "A894D2", [266] = "BC7FBA", [267] = "E5807E",
}
local classTrees = {
    MAGE = {62, 63, 64}, PALADIN = {65, 66, 70}, WARRIOR = {71, 72, 73},
    DRUID = {102, 103, 105}, HUNTER = {253, 254, 255}, PRIEST = {256, 257, 258},
    ROGUE = {259, 260, 261}, SHAMAN = {262, 263, 264}, WARLOCK = {265, 266, 267},
    DEATHKNIGHT = {250, 251, 252},
}

local function HexRGB(hex)
    return tonumber(hex:sub(1,2),16) / 255, tonumber(hex:sub(3,4),16) / 255, tonumber(hex:sub(5,6),16) / 255
end
M.HexRGB = HexRGB

function M.RGBHex(r, g, b)
    if not M.Number(r) or not M.Number(g) or not M.Number(b) then return end
    return ("%02X%02X%02X"):format(math.floor(M.Clamp(r,0,1)*255+.5),
        math.floor(M.Clamp(g,0,1)*255+.5),math.floor(M.Clamp(b,0,1)*255+.5))
end

local function PublicTable(value)
    return not M.Secret(value) and type(value) == "table"
end

-- Forever uses the traits API for Classic talent trees. Read purchased ranks,
-- talent names, and spell IDs from the active spec config, preferring the spec
-- group's combat config (matching ArchmageX and LevelTracker) with fallback.
local function ReadConfigTraits(config)
    if not M.Number(config) or config <= 0 then return end
    local info = M.Safe(C_Traits.GetConfigInfo, config)
    local tree = PublicTable(info) and PublicTable(info.treeIDs) and info.treeIDs[1]
    if not M.Number(tree) then return end
    local nodes = M.Safe(C_Traits.GetTreeNodes, tree)
    if not PublicTable(nodes) or #nodes == 0 then return end
    local display = M.Safe(C_Traits.GetGroupDisplayInfoByTreeID, tree)
    local groups, byID, totals = {}, {}, {0, 0, 0}
    if PublicTable(display) then
        for _, group in ipairs(display) do
            if PublicTable(group) and M.Number(group.groupID) then
                local order = M.Number(group.orderIndex) and group.orderIndex or (#groups + 1)
                groups[#groups + 1] = {id = group.groupID, order = order}
            end
        end
    end
    if #groups == 3 then
        table.sort(groups, function(a, b) return a.order == b.order and a.id < b.id or a.order < b.order end)
        for i, group in ipairs(groups) do byID[group.id] = i end
    end
    local purchasedNames, purchasedSpells = {}, {}
    local totalSpent, incomplete = 0, false
    local function RecordSpell(spell, hasName)
        if not M.Number(spell) or spell <= 0 then return hasName end
        purchasedSpells[spell] = true
        local sn = M.Safe(C_Spell and C_Spell.GetSpellName, spell)
        if not M.Secret(sn) and type(sn) == "string" and sn ~= "" then
            purchasedNames[sn:lower()] = true
            return true
        end
        if not hasName then
            M.Safe(C_Spell and C_Spell.RequestLoadSpellData, spell)
            incomplete = true
        end
        return hasName
    end
    for _, nodeID in ipairs(nodes) do
        local node = M.Number(nodeID) and M.Safe(C_Traits.GetNodeInfo, config, nodeID)
        local ranks = PublicTable(node) and (
            (M.Number(node.ranksPurchased) and node.ranksPurchased > 0 and node.ranksPurchased)
            or (M.Number(node.currentRank) and node.currentRank > 0 and node.currentRank)
            or (M.Number(node.activeRank) and node.activeRank > 0 and node.activeRank) or 0) or 0
        if ranks > 0 then
            totalSpent = totalSpent + ranks
            if #groups == 3 and PublicTable(node.groupIDs) then
                for _, id in ipairs(node.groupIDs) do
                    local index = M.Number(id) and byID[id]
                    if index then totals[index] = totals[index] + ranks; break end
                end
            end
            local entries
            if PublicTable(node.activeEntry) and M.Number(node.activeEntry.entryID) then
                entries = {node.activeEntry.entryID}
            elseif PublicTable(node.entryIDs) then
                entries = node.entryIDs
            end
            if entries then
                for _, entryID in ipairs(entries) do
                    local entry = M.Number(entryID) and M.Safe(C_Traits.GetEntryInfo, config, entryID)
                    local def = PublicTable(entry) and M.Number(entry.definitionID) and M.Safe(C_Traits.GetDefinitionInfo, entry.definitionID)
                    if PublicTable(def) then
                        local hasName = false
                        if not M.Secret(def.overrideName) and type(def.overrideName) == "string" and def.overrideName ~= "" then
                            purchasedNames[def.overrideName:lower()] = true
                            hasName = true
                        end
                        if M.Number(def.spellID) and def.spellID > 0 then
                            hasName = RecordSpell(def.spellID, hasName)
                        end
                        if M.Number(def.overriddenSpellID) and def.overriddenSpellID > 0 then
                            hasName = RecordSpell(def.overriddenSpellID, hasName)
                        end
                    end
                end
            end
        end
    end
    local best, highest = nil, 0
    if #groups == 3 then
        for i, total in ipairs(totals) do
            if total > highest then best, highest = i, total end
        end
    end
    return best, totalSpent, purchasedNames, purchasedSpells, true, incomplete
end

local function ClassicTreeInfo()
    if not C_Traits then return end
    local api = C_SpecializationInfo or {}
    local group = M.Safe(api.GetActiveSpecGroup)
    if not M.Number(group) or group <= 0 then group = M.Safe(GetActiveTalentGroup) end
    local specConfig = M.Safe(api.GetCombatConfigIDForSpecGroup, M.Number(group) and group > 0 and group or 1)
    local activeConfig = M.Safe(C_ClassTalents and C_ClassTalents.GetActiveConfigID)
    local best, totalSpent, purchasedNames, purchasedSpells, hasTraits, incomplete
    if M.Number(specConfig) and specConfig > 0 then
        best, totalSpent, purchasedNames, purchasedSpells, hasTraits, incomplete = ReadConfigTraits(specConfig)
    end
    if (not hasTraits or (totalSpent or 0) == 0) and M.Number(activeConfig) and activeConfig > 0 and activeConfig ~= specConfig then
        local b2, s2, n2, p2, h2, i2 = ReadConfigTraits(activeConfig)
        if h2 and (not hasTraits or (s2 or 0) > (totalSpent or 0)) then
            best, totalSpent, purchasedNames, purchasedSpells, hasTraits, incomplete = b2, s2, n2, p2, h2, i2
        end
    end
    if hasTraits then
        return best, totalSpent, purchasedNames, purchasedSpells, true, incomplete
    end
end

local function PrimaryTreeFallback()
    local tree = M.Safe(GetPrimaryTalentTree)
    if M.Number(tree) and tree >= 1 and tree <= 3 then return tree end
    local points = 0
    if type(GetTalentTabInfo) == "function" then
        for tab = 1, 3 do
            local ok, _, _, spent = pcall(GetTalentTabInfo, tab)
            if ok and M.Number(spent) and spent > points then tree, points = tab, spent end
        end
    end
    if M.Number(tree) and tree >= 1 and tree <= 3 then return tree end
end

function M.SpecColor()
    local api = C_SpecializationInfo or {}
    local index = M.Safe(api.GetSpecialization or GetSpecialization)
    local spec = M.Number(index) and index > 0 and M.Safe(api.GetSpecializationInfo or GetSpecializationInfo, index)
    if M.Number(spec) and specs[spec] then return HexRGB(specs[spec]) end
    local _, class = M.Read(UnitClass, "player")
    if not M.Secret(class) and type(class) == "string" then
        local tree = ClassicTreeInfo() or PrimaryTreeFallback()
        local palette = classTrees[class]
        if palette and M.Number(tree) and specs[palette[tree] or 0] then
            return HexRGB(specs[palette[tree]])
        end
        local color = RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
        if color then return color.r, color.g, color.b end
    end
end

function M.CastColor()
    if M.db.specColor then
        local r, g, b = M.SpecColor()
        if r then return r, g, b end
    end
    return HexRGB(M.db.color)
end

-- Forever's spell catalog includes multiple localized versions of the proc.
local procIDs = {12536, 16246, 16870, 457342, 467735}
-- Player aura IDs, not the talent that teaches them or the spell they empower.
-- Checked against the Forever spell-store snapshot used by MacroIconSearch.
-- Order is stable on screen. The first three per class also serve as preview art.
M.castBuffs = {
    MAGE = {
        400589, 400669, 400625, -- Missile Barrage, Fingers of Frost, Heating Up
        12536, 12043, 400573, 12042, -- Clearcasting, Presence of Mind, Arcane Blast, Arcane Power
        28682, -- Combustion (stacking aura)
        1326891, 22008, 400730, 24544, 425121, -- Frigid Power, Netherwind Focus, Fireball!, Arcane Potency, Icy Veins
    },
    DRUID = {
        408255, 16886, 16870, 17116, -- Eclipse, Nature's Grace, Clearcasting, Nature's Swiftness
        414800, 467088, 1226035, -- Fury of Stormrage, Astral Power, Swiftbloom
    },
    HUNTER = {
        415407, 1310785, 1310726, 6150, -- Rapid Killing, Sniper Shot, Expose Prey, Quick Shots
        3045, 1299448, 415414, 425714, -- Rapid Fire, Quick Strikes, Lock and Load, Cobra Strikes
    },
    PALADIN = {
        437063, 20216, 20050, 428912, 449982, -- Infusion of Light, Divine Favor, Vengeance, Light's Grace, Holy Alacrity
    },
    PRIEST = {
        1284536, 14751, 27828, 10060, -- Holy Purpose, Inner Focus, Focused Casting, Power Infusion
        27827, 431666, 413247, -- Spirit of Redemption, Surge of Light, Serendipity
    },
    ROGUE = {
        462707, 14177, 14143, -- Cutthroat, Cold Blood, Remorseless
        1329326, 1310703, 13877, -- Ghostly Strike, Venom, Blade Flurry
    },
    SHAMAN = {
        408505, 16246, 16188, 16166, -- Maelstrom Weapon, Clearcasting, Nature's Swiftness, Lightning Mastery
        1238931, 415105, 432041, -- Improved Stormstrike, Power Surge, Tidal Waves
    },
    WARLOCK = {
        17941, 440873, 18708, 18288, -- Shadow Trance, Decimation, Fel Domination, Amplify Curse
        1293816, 426311, 427714, 457643, -- Shadow, Flame, Backdraft, Soul Fire!
    },
    WARRIOR = {
        402975, 1282733, 1329555, 1323969, -- Victorious, Overpower, Reckless Swings, Gore Drinker
        12292, 1719, 413399, -- Sweeping Strikes, Recklessness, Blood Surge
        440114, 426979, 426969, -- Sudden Death, Sword and Board, Taste for Blood
    },
}
M.castBuffOrder = {}
for _, class in ipairs({"MAGE","DRUID","HUNTER","PALADIN","PRIEST","ROGUE","SHAMAN","WARLOCK","WARRIOR"}) do
    for _, id in ipairs(M.castBuffs[class]) do M.castBuffOrder[#M.castBuffOrder + 1] = id end
end
local castBuffID = {}
for _, id in ipairs(M.castBuffOrder) do castBuffID[id] = id end
-- Several historical spell IDs apply the same visible effect.
M.castBuffAliases = {[457342]=12536, [467735]=12536, [400670]=400669, [11129]=28682}
for alias, id in pairs(M.castBuffAliases) do castBuffID[alias] = id end

function M.CastBuffSpellID(id) return castBuffID[id] end

M.selfDebuffs = {[400573]=true, [12042]=true}

-- Spec trees, talent names, and spellbook IDs for spec-relevant alphabetical
-- proc rosters across all nine Forever classes.
M.castBuffMeta = {
    -- MAGE (1: Arcane, 2: Fire, 3: Frost)
    [400573] = {name="Arcane Blast", trees={[1]=true}, talents={"arcane blast"}, spells={400574,401729,1239696,1239697,1239699,1239700}, primaryTreeOnly=true},
    [24544]  = {name="Arcane Potency", trees={[1]=true}, talents={"arcane potency"}},
    [12042]  = {name="Arcane Power", trees={[1]=true}, talents={"arcane power"}, spells={12042}},
    [12536]  = {name="Clearcasting", trees={[1]=true,[2]=true,[3]=true}, talents={"arcane concentration"}, spells={11213,12574,12575,12576,12577}},
    [28682]  = {name="Combustion", trees={[2]=true}, talents={"combustion"}, spells={11129,28682}},
    [400669] = {name="Fingers of Frost", trees={[3]=true}, talents={"fingers of frost"}, spells={400647,400669,401741}},
    [400730] = {name="Fireball!", trees={[3]=true}, talents={"brain freeze"}, spells={400731,401725}},
    [1326891]= {name="Frigid Power", trees={[3]=true}, talents={"frigid power","ice barrier"}, spells={1326891,11426,13031,13032,13033}},
    [400625] = {name="Heating Up", trees={[2]=true}, talents={"hot streak","heating up"}, spells={401724,400624}},
    [425121] = {name="Icy Veins", trees={[3]=true}, talents={"icy veins"}, spells={425121,425169}},
    [400589] = {name="Missile Barrage", trees={[1]=true,[3]=true}, talents={"missile barrage"}, spells={400588,401736}},
    [22008]  = {name="Netherwind Focus", trees={}, itemOnly=true},
    [12043]  = {name="Presence of Mind", trees={[1]=true}, talents={"presence of mind"}, spells={12043}},
    -- DRUID (1: Balance, 2: Feral, 3: Restoration)
    [467088] = {name="Astral Power", trees={[1]=true}, talents={"astral power"}},
    [16870]  = {name="Clearcasting", trees={[1]=true,[2]=true,[3]=true}, talents={"omen of clarity"}, spells={16864}},
    [408255] = {name="Eclipse", trees={[1]=true}, talents={"eclipse"}, spells={408248}},
    [414800] = {name="Fury of Stormrage", trees={[1]=true,[3]=true}, talents={"fury of stormrage"}, spells={409832}},
    [16886]  = {name="Nature's Grace", trees={[1]=true,[3]=true}, talents={"nature's grace"}, spells={16880}},
    [17116]  = {name="Nature's Swiftness", trees={[3]=true}, talents={"nature's swiftness"}, spells={17116}},
    [1226035]= {name="Swiftbloom", trees={[3]=true}, talents={"swiftbloom"}, spells={1226035}},
    -- HUNTER (1: Beast Mastery, 2: Marksmanship, 3: Survival)
    [425714] = {name="Cobra Strikes", trees={[1]=true}, talents={"cobra strikes"}, spells={425713}},
    [1310726]= {name="Expose Prey", trees={[3]=true}, talents={"expose prey"}, spells={1310532}},
    [415414] = {name="Lock and Load", trees={[3]=true}, talents={"lock and load"}, spells={415413}},
    [6150]   = {name="Quick Shots", trees={[1]=true,[2]=true,[3]=true}, talents={"improved aspect of the hawk"}, spells={19552,19553,19554,19555,19556}},
    [1299448]= {name="Quick Strikes", trees={[1]=true,[2]=true,[3]=true}, talents={"quick strikes"}},
    [3045]   = {name="Rapid Fire", trees={[1]=true,[2]=true,[3]=true}, spells={3045}},
    [415407] = {name="Rapid Killing", trees={[2]=true}, talents={"rapid killing"}, spells={415405}},
    [1310785]= {name="Sniper Shot", trees={[2]=true}, talents={"sniper shot"}, spells={1310785}},
    -- PALADIN (1: Holy, 2: Protection, 3: Retribution)
    [20216]  = {name="Divine Favor", trees={[1]=true}, talents={"divine favor"}, spells={20216}},
    [437063] = {name="Infusion of Light", trees={[1]=true}, talents={"infusion of light"}},
    [449982] = {name="Libram of Holy Alacrity", trees={}, itemOnly=true},
    [428912] = {name="Light's Grace", trees={[1]=true}, talents={"light's grace"}, spells={428909}},
    [20050]  = {name="Vengeance", trees={[3]=true}, talents={"vengeance"}, spells={20049,20056,20057,20058,20059}},
    -- PRIEST (1: Discipline, 2: Holy, 3: Shadow)
    [27828]  = {name="Focused Casting", trees={[1]=true}, talents={"focused casting","martyrdom"}, spells={14531,14774}},
    [1284536]= {name="Holy Purpose", trees={[2]=true}, talents={"holy purpose"}},
    [14751]  = {name="Inner Focus", trees={[1]=true}, talents={"inner focus"}, spells={14751}},
    [10060]  = {name="Power Infusion", trees={[1]=true}, talents={"power infusion"}, spells={10060}},
    [413247] = {name="Serendipity", trees={[2]=true}, talents={"serendipity"}},
    [27827]  = {name="Spirit of Redemption", trees={[2]=true}, talents={"spirit of redemption"}, spells={20711}},
    [431666] = {name="Surge of Light", trees={[1]=true,[2]=true}, talents={"surge of light"}, spells={431664}},
    -- ROGUE (1: Assassination, 2: Combat, 3: Subtlety)
    [13877]  = {name="Blade Flurry", trees={[2]=true}, talents={"blade flurry"}, spells={13877}},
    [14177]  = {name="Cold Blood", trees={[1]=true}, talents={"cold blood"}, spells={14177}},
    [462707] = {name="Cutthroat", trees={[1]=true,[2]=true,[3]=true}, talents={"cutthroat"}, spells={424980}},
    [1329326]= {name="Ghostly Strike", trees={[3]=true}, talents={"ghostly strike"}, spells={14278}},
    [14143]  = {name="Remorseless", trees={[1]=true}, talents={"remorseless attacks"}, spells={14144,14148}},
    [1310703]= {name="Venom", trees={[1]=true}, talents={"venom"}},
    -- SHAMAN (1: Elemental, 2: Enhancement, 3: Restoration)
    [16246]  = {name="Clearcasting", trees={[1]=true}, talents={"elemental focus"}, spells={16164}},
    [1238931]= {name="Improved Stormstrike", trees={[2]=true}, talents={"improved stormstrike"}, spells={1223031}},
    [16166]  = {name="Lightning Mastery", trees={[1]=true}, talents={"elemental mastery","lightning mastery"}, spells={16166}},
    [408505] = {name="Maelstrom Weapon", trees={[2]=true}, talents={"maelstrom weapon"}, spells={408498}},
    [16188]  = {name="Nature's Swiftness", trees={[3]=true}, talents={"nature's swiftness"}, spells={16188}},
    [415105] = {name="Power Surge", trees={[1]=true}, talents={"power surge"}},
    [432041] = {name="Tidal Waves", trees={[3]=true}, talents={"tidal waves"}},
    -- WARLOCK (1: Affliction, 2: Demonology, 3: Destruction)
    [18288]  = {name="Amplify Curse", trees={[1]=true}, talents={"amplify curse"}, spells={18288}},
    [427714] = {name="Backdraft", trees={[3]=true}, talents={"backdraft"}, spells={427713}},
    [440873] = {name="Decimation", trees={[2]=true}, talents={"decimation"}, spells={440870}},
    [18708]  = {name="Fel Domination", trees={[2]=true}, talents={"fel domination"}, spells={18708}},
    [426311] = {name="Flame", trees={[3]=true}, talents={"shadow and flame","backdraft","emberstorm"}, primaryTreeOnly=true},
    [1293816]= {name="Shadow", trees={[1]=true}, talents={"shadow and flame","nightfall"}, primaryTreeOnly=true},
    [17941]  = {name="Shadow Trance", trees={[1]=true}, talents={"nightfall"}, spells={18094,18095}},
    [457643] = {name="Soul Fire!", trees={[2]=true}, talents={"decimation"}, spells={440870}},
    -- WARRIOR (1: Arms, 2: Fury, 3: Protection)
    [413399] = {name="Blood Surge", trees={[2]=true}, talents={"blood surge"}, spells={413380}},
    [1323969]= {name="Gore Drinker", trees={[2]=true}, talents={"gore drinker"}, spells={1323967}},
    [1282733]= {name="Overpower", trees={[1]=true}, spells={7384}, primaryTreeOnly=true},
    [1329555]= {name="Reckless Swings", trees={[2]=true}, talents={"reckless swings"}, spells={1329554}},
    [1719]   = {name="Recklessness", trees={[1]=true,[2]=true}, spells={1719}, primaryTreeOnly=true},
    [440114] = {name="Sudden Death", trees={[1]=true}, talents={"sudden death"}, spells={440113}},
    [12292]  = {name="Sweeping Strikes", trees={[1]=true}, talents={"sweeping strikes"}, spells={12292}},
    [426979] = {name="Sword and Board", trees={[3]=true}, talents={"sword and board"}, spells={426978}},
    [426969] = {name="Taste for Blood", trees={[1]=true}, talents={"taste for blood"}, spells={426953}},
    [402975] = {name="Victorious", trees={[1]=true,[2]=true,[3]=true}, spells={402927}},
}

local function KnowsSpell(id)
    local api = C_SpellBook
    local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or 0
    local v = api and M.Safe(api.IsSpellInSpellBook, id, bank, true)
    if not M.Secret(v) and v == true then return true end
    v = api and M.Safe(api.IsSpellKnown, id, bank)
    if not M.Secret(v) and v == true then return true end
    v = M.Safe(IsPlayerSpell, id)
    if not M.Secret(v) and v == true then return true end
    v = M.Safe(IsSpellKnown, id)
    return not M.Secret(v) and v == true
end

function M.CastBuffLabel(id)
    local name = M.Safe(C_Spell and C_Spell.GetSpellName, id)
    if not M.Secret(name) and type(name) == "string" and name ~= "" then return name end
    local meta = M.castBuffMeta[id]
    return meta and meta.name or tostring(id)
end

function M.SortCastBuffs(list)
    table.sort(list, function(a, b)
        local la, lb = M.CastBuffLabel(a):lower(), M.CastBuffLabel(b):lower()
        if la == lb then return a < b end
        return la < lb
    end)
    return list
end

local function KnownSpellBook()
    local names, ids = {}, {}
    local found = false
    local book = C_SpellBook
    if book and type(book.GetNumSpellBookSkillLines) == "function" then
        local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or 0
        local spellKind = Enum and Enum.SpellBookItemType and Enum.SpellBookItemType.Spell or 1
        local lines = M.Safe(book.GetNumSpellBookSkillLines)
        if M.Number(lines) and lines > 0 and lines <= 1000 then
            found = true
            for tab = 1, lines do
                local info = M.Safe(book.GetSpellBookSkillLineInfo, tab)
                if PublicTable(info) and (M.Secret(info.offSpecID) or info.offSpecID == nil or info.offSpecID == 0)
                    and (M.Secret(info.isGuild) or not info.isGuild)
                    and M.Number(info.itemIndexOffset) and M.Number(info.numSpellBookItems)
                    and info.numSpellBookItems >= 0 and info.numSpellBookItems <= 10000 then
                    for slot = info.itemIndexOffset + 1, info.itemIndexOffset + info.numSpellBookItems do
                        local item = M.Safe(book.GetSpellBookItemInfo, slot, bank)
                        if PublicTable(item) and not M.Secret(item.itemType) and item.itemType == spellKind
                            and (M.Secret(item.isOffSpec) or not item.isOffSpec) then
                            local sid = M.Number(item.spellID) and item.spellID or (M.Number(item.actionID) and item.actionID or nil)
                            if sid and sid > 0 then ids[sid] = true end
                            local name = not M.Secret(item.name) and type(item.name) == "string" and item.name ~= "" and item.name or nil
                            if not name and sid and sid > 0 then
                                local sn = M.Safe(C_Spell and C_Spell.GetSpellName, sid)
                                if not M.Secret(sn) and type(sn) == "string" and sn ~= "" then name = sn end
                            end
                            if name then names[name:lower()] = true end
                        end
                    end
                end
            end
        end
    elseif type(GetNumSpellTabs) == "function" then
        local lines = M.Safe(GetNumSpellTabs)
        local bank = BOOKTYPE_SPELL or "spell"
        if M.Number(lines) and lines > 0 and lines <= 1000 then
            found = true
            for tab = 1, lines do
                local ok, _, _, offset, count = pcall(GetSpellTabInfo, tab)
                if ok and M.Number(offset) and M.Number(count) and count >= 0 and count <= 10000 then
                    for slot = offset + 1, offset + count do
                        local iok, kind, sid = pcall(GetSpellBookItemInfo, slot, bank)
                        if iok and not M.Secret(kind) and kind == "SPELL" then
                            if M.Number(sid) and sid > 0 then ids[sid] = true end
                            local nok, name = pcall(GetSpellBookItemName, slot, bank)
                            if nok and not M.Secret(name) and type(name) == "string" and name ~= "" then
                                names[name:lower()] = true
                            end
                        end
                    end
                end
            end
        end
    end
    return names, ids, found
end

function M.SpecCastBuffs(class)
    if M.Secret(class) or type(class) ~= "string" then return {}, false, "class=unknown" end
    local catalog = M.castBuffs[class]
    if not catalog then return {}, false, "catalog=none" end
    local bestTree, totalSpent, purchasedNames, purchasedSpells, hasTraits, traitsIncomplete = ClassicTreeInfo()
    if not bestTree then bestTree = PrimaryTreeFallback() end
    local knownNames, knownIDs, hasBook = KnownSpellBook()
    local result = {}
    for _, id in ipairs(catalog) do
        local meta = M.castBuffMeta[id]
        if meta and not meta.itemOnly then
            local keep = false
            local function MatchedTalentOrSpell(useTraits)
                if meta.talents then
                    for _, tname in ipairs(meta.talents) do
                        if (useTraits and purchasedNames[tname]) or knownNames[tname] then return true end
                    end
                end
                if meta.spells then
                    for _, sid in ipairs(meta.spells) do
                        if (useTraits and purchasedSpells[sid]) or knownIDs[sid] or KnowsSpell(sid) then return true end
                    end
                end
                return false
            end
            if meta.primaryTreeOnly then
                local primaryOK = bestTree ~= nil and meta.trees and meta.trees[bestTree] == true
                if primaryOK then
                    if hasTraits and (totalSpent or 0) > 0 then
                        keep = MatchedTalentOrSpell(true)
                    elseif not hasTraits then
                        keep = true
                    else
                        keep = MatchedTalentOrSpell(false)
                    end
                end
            elseif hasTraits and (totalSpent or 0) > 0 then
                keep = MatchedTalentOrSpell(true)
            elseif bestTree and not hasTraits then
                keep = meta.trees and meta.trees[bestTree] == true
            else
                keep = MatchedTalentOrSpell(false)
            end
            if keep then result[#result + 1] = id end
        end
    end
    local level = M.Read(UnitLevel, "player")
    local expectsTalents = (not M.Number(level)) or level >= 10
    local incomplete = C_Traits ~= nil and (not hasTraits or traitsIncomplete or ((totalSpent or 0) == 0 and expectsTalents))
    local diag = ("traits=%s tree=%s pts=%d book=%s%s"):format(
        hasTraits and "ok" or (C_Traits and "pending" or "none"),
        bestTree and tostring(bestTree) or "none",
        totalSpent or 0,
        hasBook and "yes" or "no",
        incomplete and " incomplete" or "")
    return M.SortCastBuffs(result), incomplete, diag
end

function M.CastBuffID(aura)
    if not PublicTable(aura) or not M.Number(aura.spellId) then return end
    local id = castBuffID[aura.spellId]
    if not M.Secret(aura.isHarmful) and aura.isHarmful and not M.selfDebuffs[id] then return end
    return id
end
local procName
function M.HasClearcasting()
    local api = C_UnitAuras
    if not api then return false end
    if api.GetAuraDataBySpellName then
        if not procName then
            local name = M.Safe(C_Spell and C_Spell.GetSpellName, procIDs[1])
            if not M.Secret(name) and type(name) == "string" and name ~= "" then procName = name end
        end
        if procName then
            local ok, aura = pcall(api.GetAuraDataBySpellName, "player", procName, "HELPFUL")
            if ok and PublicTable(aura) then return true, M.Number(aura.auraInstanceID) and aura.auraInstanceID end
        end
    end
    if api.GetPlayerAuraBySpellID then
        for _, id in ipairs(procIDs) do
            local aura = M.Safe(api.GetPlayerAuraBySpellID, id)
            if PublicTable(aura) then return true, M.Number(aura.auraInstanceID) and aura.auraInstanceID end
        end
    end
    return false
end

-- Incremental UNIT_AURA can expose a newly applied proc before the lookup
-- APIs do. Track its public instance through unrelated updates and removal.
function M.ClearcastingUpdate(update, active, instance)
    if not PublicTable(update) or M.Secret(update.isFullUpdate) or update.isFullUpdate then
        return M.HasClearcasting()
    end
    if PublicTable(update.addedAuras) then
        for _, aura in ipairs(update.addedAuras) do
            if PublicTable(aura) then
                local matched = procName and not M.Secret(aura.name) and aura.name == procName
                if M.Number(aura.spellId) then
                    for _, id in ipairs(procIDs) do
                        if aura.spellId == id then matched = true; break end
                    end
                end
                if matched then return true, M.Number(aura.auraInstanceID) and aura.auraInstanceID end
            end
        end
    end
    if active and not instance then return M.HasClearcasting() end
    if instance and PublicTable(update.removedAuraInstanceIDs) then
        for _, id in ipairs(update.removedAuraInstanceIDs) do
            if M.Number(id) and id == instance then return M.HasClearcasting() end
        end
    end
    -- When additions have protected identities, try the direct, keyed lookup.
    if not active and (M.Secret(update.addedAuras) or PublicTable(update.addedAuras)) then return M.HasClearcasting() end
    return active, instance
end

function M.ReadCast()
    local name, label, icon, startMS, endMS, tradeSkill, id, _, spell, barID, delayMS = M.Read(UnitCastingInfo, "player")
    local kind = "cast"
    if not M.Present(name) then
        local empowered
        name, label, icon, startMS, endMS, tradeSkill, _, spell, empowered, _, barID = M.Read(UnitChannelInfo, "player")
        if not M.Present(name) then return end
        id = nil
        kind = not M.Secret(empowered) and empowered == true and "empower" or "channel"
    end
    local startTime, endTime
    if M.Number(startMS) and M.Number(endMS) and endMS > startMS then
        startTime, endTime = startMS / 1000, endMS / 1000
        if kind == "empower" then
            local hold = M.Safe(GetUnitEmpowerHoldAtMaxTime, "player")
            if M.Number(hold) and hold > 0 then endTime = endTime + hold / 1000 end
        end
    end
    return {
        kind = kind, name = M.Present(label) and label or name, spellName = name, icon = icon,
        startTime = startTime, endTime = endTime,
        spell = M.Number(spell) and spell > 0 and spell or nil,
        id = not M.Secret(id) and type(id) == "string" and id or nil,
        barID = M.Number(barID) and barID or nil,
        tradeSkill = not M.Secret(tradeSkill) and tradeSkill == true,
        delay = kind == "cast" and M.Number(delayMS) and math.max(0, delayMS / 1000) or 0,
    }
end

function M.Duration(kind)
    if kind == "empower" then
        return M.Safe(UnitEmpoweredChannelDuration or UnitChannelDuration, "player")
    end
    return M.Safe(kind == "channel" and UnitChannelDuration or UnitCastingDuration, "player")
end

function M.Latency()
    local _, _, _, world = M.Read(GetNetStats)
    if M.Number(world) and world > 0 then return math.floor(world + .5) end
end

function M.LatencyPosition(cast)
    if cast.kind == "cast" and cast.startTime and cast.latency then
        return M.Clamp(1 - cast.latency / (1000 * (cast.endTime - cast.startTime)), 0, 1)
    end
end

local function SelectCost(spell)
    local costs = M.Safe(C_Spell and C_Spell.GetSpellPowerCost, spell)
    if M.Secret(costs) or type(costs) ~= "table" then return end
    local active = M.Read(UnitPowerType, "player")
    local types = Enum and Enum.PowerType or {}
    local manaType, comboType, runeType = types.Mana or 0, types.ComboPoints or 4, types.Runes or 5
    local activeAura, activeBase
    local manaAura, manaBase
    local fallbackAura, fallbackBase
    for _, entry in ipairs(costs) do
        if M.Secret(entry) or type(entry) ~= "table" or M.Secret(entry.type) then return end
        local aura = entry.requiredAuraID
        if M.Secret(aura) or M.Secret(entry.hasRequiredAura) then return end
        local power = entry.type
        if M.Number(power) and power >= 0 and power ~= comboType and power ~= runeType then
            if not M.Number(aura) or aura == 0 or entry.hasRequiredAura then
                local isAura = M.Number(aura) and aura > 0 and entry.hasRequiredAura == true
                if not M.Secret(active) and power == active then
                    if isAura then activeAura = activeAura or entry else activeBase = activeBase or entry end
                end
                if power == manaType then
                    if isAura then manaAura = manaAura or entry else manaBase = manaBase or entry end
                end
                if isAura then fallbackAura = fallbackAura or entry else fallbackBase = fallbackBase or entry end
            end
        end
    end
    local selected = activeAura or activeBase or manaAura or manaBase or fallbackAura or fallbackBase
    local hasSecondaryCost = false
    if selected then
        for _, entry in ipairs(costs) do
            local power = entry.type
            local aura = entry.requiredAuraID
            if M.Number(power) and power ~= selected.type and
                (not M.Number(aura) or aura == 0 or entry.hasRequiredAura) then
                hasSecondaryCost = true
                break
            end
        end
    end
    return selected, next(costs) == nil, active, hasSecondaryCost
end

local function InsufficientPrimaryPower(spell, powerType, activePower, hasSecondaryCost)
    if hasSecondaryCost or M.Secret(activePower) or powerType ~= activePower then return false end
    local check = (C_Spell and C_Spell.IsSpellUsable) or IsUsableSpell
    if type(check) ~= "function" then return false end
    local ok, _, oom = pcall(check, spell)
    return ok and not M.Secret(oom) and oom == true
end

-- Proc attribution requires an explicit, readable mana price. An empty
-- cost list is usable by the budget display but cannot identify a proc.
function M.ManaPrice(spell)
    local entry = SelectCost(spell)
    if entry and entry.type == 0 and M.Number(entry.cost) and entry.cost >= 0
        and not M.Secret(entry.costPerSec) and (entry.costPerSec == nil or entry.costPerSec == 0) then
        return entry.cost
    end
end

local function ReagentLimit(spell)
    if not M.db.capReagents then return nil, true end
    local check = C_Spell and C_Spell.IsConsumableSpell or IsConsumableSpell
    if type(check) ~= "function" then return nil, true end
    local ok, isConsumable = pcall(check, spell)
    if not ok or M.Secret(isConsumable) then return nil, false end
    if isConsumable ~= true and isConsumable ~= 1 then return nil, true end
    local count = M.Safe(C_Spell and C_Spell.GetSpellCastCount or GetSpellCount, spell)
    if not M.Number(count) or count < 0 then return nil, false end
    return math.floor(count), true
end

function M.PaidCapacity(spell)
    local info = SelectCost(spell)
    if not info or not M.Number(info.cost) or info.cost < 0 or M.Secret(info.costPerSec)
        or M.Secret(info.minCost) or (M.Number(info.costPerSec) and info.costPerSec > 0) then return end
    local minCost = (M.Number(info.minCost) and info.minCost > 0) and info.minCost or 0
    local requiredCost = (minCost > info.cost) and minCost or info.cost
    local spendCost = info.cost > 0 and info.cost or requiredCost
    if spendCost <= 0 then return end
    local maximum = M.Read(UnitPowerMax, "player", info.type)
    if M.Number(maximum) and maximum > 0 then
        if maximum < requiredCost then return 1 end
        return math.max(1, 1 + math.floor((maximum - requiredCost) / spendCost))
    end
end

local lastCurves
local function CreateStep()
    local curve = C_CurveUtil.CreateCurve()
    curve:SetType(Enum.LuaCurveType.Step)
    return curve
end

local function CastThreshold(count, cost, requiredCost, maximum)
    if count <= 0 then return 0 end
    return ((count - 1) * cost + requiredCost) / maximum
end

local function ProgressCurve(cost, requiredCost, maximum, capacity, limit)
    local kind=Enum.LuaCurveType.Linear
    if not M.Number(kind) then return end
    local curve=C_CurveUtil.CreateCurve()
    curve:SetType(kind)
    curve:AddPoint(0,0)
    if requiredCost == cost then
        local full=math.min(capacity,maximum/cost,limit or math.huge)
        local at=math.min(1,full*cost/maximum)
        if at>0 then curve:AddPoint(at,full) end
        if at<1 then curve:AddPoint(1,full) end
    else
        local maxAfford = maximum < requiredCost and (maximum / requiredCost) or (1 + (maximum - requiredCost) / cost)
        local full = math.min(capacity, maxAfford, limit or math.huge)
        if full <= 1 then
            local at = math.min(1, full * requiredCost / maximum)
            if at > 0 then curve:AddPoint(at, full) end
            if at < 1 then curve:AddPoint(1, full) end
        else
            local firstAt = math.min(1, requiredCost / maximum)
            if firstAt > 0 then curve:AddPoint(firstAt, 1) end
            local at = math.min(1, ((full - 1) * cost + requiredCost) / maximum)
            if at > firstAt then curve:AddPoint(at, full) end
            if at < 1 then curve:AddPoint(1, full) end
        end
    end
    return curve
end

function M.SeparateBudgetProgress()
    return M.db.budgetBlocks and M.db.budgetProgress and M.db.budgetSeparateProgress
end

local function NextCastCurve(cost, requiredCost, maximum, maxCount)
    local kind = Enum.LuaCurveType.Linear
    if not M.Number(kind) then return end
    local curve = C_CurveUtil.CreateCurve()
    curve:SetType(kind)
    curve:AddPoint(0, 0)
    -- Rise over the cost of one cast, then reset at each affordable
    -- threshold. A narrow ramp at the end avoids duplicate curve keys.
    local edge = 1 / 512
    for count = 1, maxCount do
        local prevAt = count == 1 and 0 or CastThreshold(count - 1, cost, requiredCost, maximum)
        local nextAt = CastThreshold(count, cost, requiredCost, maximum)
        curve:AddPoint(prevAt + (1 - edge) * (nextAt - prevAt), 1 - edge)
        curve:AddPoint(nextAt, 0)
    end
    local lastAt = maxCount > 0 and CastThreshold(maxCount, cost, requiredCost, maximum) or 0
    if lastAt < 1 then curve:AddPoint(1, 0) end
    return curve
end

local function BuildCurves(cost, requiredCost, maximum, limit, fractional, percent, progress, separate)
    local affordMax = maximum < requiredCost and 0 or (1 + math.floor((maximum - requiredCost) / cost))
    local capacity = math.max(1, affordMax)
    local maxCount = math.min(affordMax, limit or math.huge)
    if maxCount > 999 then return end
    local result = { cost = cost, requiredCost = requiredCost, maximum = maximum, limit = limit, fractional = fractional, percent = percent, progress = progress,
        separate = separate, capacity = capacity, count = CreateStep() }
    result.count:AddPoint(0, 0)
    for count = 1, maxCount do result.count:AddPoint(CastThreshold(count, cost, requiredCost, maximum), count) end
    if fractional and limit ~= 0 then
        result.partial, result.partialAlpha, result.wholeAlpha, result.fill = CreateStep(), CreateStep(), CreateStep(), CreateStep()
        result.partial:AddPoint(0, 0)
        result.fill:AddPoint(0, 0)
        result.partialAlpha:AddPoint(0, 1)
        result.wholeAlpha:AddPoint(0, 0)
        local steps = percent and 100 or 10
        for n = 1, steps - 1 do
            local at = n * requiredCost / (maximum * steps)
            if at > 1 then break end
            result.partial:AddPoint(at, percent and n or n / steps)
            result.fill:AddPoint(at, n / steps)
        end
        for count = 1, maxCount do result.fill:AddPoint(CastThreshold(count, cost, requiredCost, maximum), count) end
        if requiredCost <= maximum then
            local at = requiredCost / maximum
            result.partialAlpha:AddPoint(at, 0)
            result.wholeAlpha:AddPoint(at, 1)
        end
    end
    if progress then
        -- The client evaluates its hidden resource percentage against this
        -- public linear curve. Only the native status bar receives the result.
        result.fill=M.Safe(ProgressCurve,cost,requiredCost,maximum,capacity,limit) or result.fill
    end
    if separate then result.nextFill=M.Safe(NextCastCurve,cost,requiredCost,maximum,maxCount) end
    return result
end

local function ProtectedBudget(result, cost, requiredCost, maximum, limit, oom)
    if not C_CurveUtil or type(C_CurveUtil.CreateCurve) ~= "function" or
        not Enum or not Enum.LuaCurveType or type(UnitPowerPercent) ~= "function" then return end
    local fractional, percent, progress = M.db.fractional, M.db.percent, M.db.budgetProgress
    local separate = M.SeparateBudgetProgress()
    local curves = lastCurves
    if not curves or curves.cost ~= cost or curves.requiredCost ~= requiredCost or curves.maximum ~= maximum or curves.limit ~= limit
        or curves.fractional ~= fractional or curves.percent ~= percent or curves.progress ~= progress
        or curves.separate ~= separate then
        curves = M.Safe(BuildCurves, cost, requiredCost, maximum, limit, fractional, percent, progress, separate)
        lastCurves = curves
    end
    if not curves then return end
    local function Evaluate(curve)
        return M.Safe(UnitPowerPercent, "player", result.powerType, false, curve)
    end
    if oom then
        result.value = 0
        result.wholeFill = 0
        result.capacity = curves.capacity
        if curves.partial then
            result.partial = Evaluate(curves.partial)
            result.partialAlpha = 1
            result.wholeAlpha = 0
        end
        if curves.nextFill then result.nextFill = Evaluate(curves.nextFill) end
        result.fill = curves.nextFill and result.nextFill or 0
        return result
    end
    result.value = Evaluate(curves.count)
    if not M.Present(result.value) then return end
    result.wholeFill = result.value
    result.capacity = curves.capacity
    if curves.partial then
        result.partial = Evaluate(curves.partial)
        result.partialAlpha = Evaluate(curves.partialAlpha)
        result.wholeAlpha = Evaluate(curves.wholeAlpha)
    end
    if curves.fill then result.fill = Evaluate(curves.fill) end
    if curves.nextFill then result.nextFill = Evaluate(curves.nextFill) end
    return result
end

function M.Budget(spell)
    if not M.Number(spell) or spell <= 0 then return end
    local info, noCost, activePower, hasSecondaryCost = SelectCost(spell)
    if not info and not noCost then return end
    local cost, minCost = 0, 0
    if info then
        cost = info.cost
        local drain = info.costPerSec
        if not M.Number(cost) or cost < 0 or M.Secret(drain) or M.Secret(info.minCost)
            or (M.Number(drain) and drain > 0) then return end
        minCost = (M.Number(info.minCost) and info.minCost > 0) and info.minCost or 0
    end
    local requiredCost = (minCost > cost) and minCost or cost
    local spendCost = cost > 0 and cost or requiredCost
    local limit, known = ReagentLimit(spell)
    if not known then return end
    local oom = info and InsufficientPrimaryPower(spell, info.type, activePower, hasSecondaryCost) or false
    local result = { powerType = info and info.type, paid = spendCost > 0 }
    if spendCost == 0 then
        if oom then
            result.paid, result.free, result.value, result.wholeFill, result.nextFill, result.capacity = true, false, 0, 0, 0, 1
            return result
        end
        result.free, result.value, result.capacity = limit == nil, limit or 1, math.max(1, limit or 1)
        result.wholeFill = result.value
        return result
    end
    local power = M.Read(UnitPower, "player", result.powerType)
    local maximum = M.Read(UnitPowerMax, "player", result.powerType)
    if not M.Number(maximum) or maximum <= 0 then return end
    local affordMax = maximum < requiredCost and 0 or (1 + math.floor((maximum - requiredCost) / spendCost))
    result.capacity = math.max(1, affordMax)
    if limit == 0 then result.value, result.wholeFill, result.nextFill = 0, 0, 0; return result end
    if M.Secret(power) then return ProtectedBudget(result, spendCost, requiredCost, maximum, limit, oom) end
    if not M.Number(power) then return end
    if power < requiredCost or oom then
        local raw = math.max(0, power / requiredCost)
        if oom and raw >= 1 then raw = 0.9999 end
        result.value = 0
        result.wholeFill = 0
        if M.db.budgetProgress then result.fill = math.min(raw, result.capacity, limit or math.huge) end
        if M.SeparateBudgetProgress() then
            local cap = math.min(affordMax, limit or math.huge)
            result.nextFill = cap > 0 and raw or 0
        end
        if M.db.fractional then
            local step = M.db.percent and 100 or 10
            local scaled = math.min(step - 1, math.floor(raw * step))
            result.value = raw
            result.text = M.db.percent and ("%d%%"):format(scaled) or ("%.1f"):format(scaled / 10)
        end
        return result
    end
    local casts = 1 + math.floor((power - requiredCost) / spendCost)
    local frac = ((power - requiredCost) - (casts - 1) * spendCost) / spendCost
    local raw = casts + frac
    result.value = math.min(casts, limit or math.huge)
    result.wholeFill = result.value
    if M.db.budgetProgress then result.fill = math.min(raw, result.capacity, limit or math.huge) end
    if M.SeparateBudgetProgress() then
        local cap = math.min(affordMax, limit or math.huge)
        result.nextFill = result.wholeFill < cap and frac or 0
    end
    return result
end

function M.BudgetColor(powerType)
    if M.db.powerColor and PowerBarColor then
        if not M.Number(powerType) then powerType = M.Read(UnitPowerType, "player") end
        if M.Number(powerType) then
            local color = PowerBarColor[powerType]
            if color then return color.r, color.g, color.b end
        end
    end
end
