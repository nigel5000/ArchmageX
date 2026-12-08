local ADDON, _AMX = ...; local M = _AMX and _AMX.Module and _AMX.Module("ProfessionTooltipInfo") or _AMX

-- Minimum required skill levels (Classic Era + WoW Forever 1.60.1) for red
-- trade skill lines before a node/corpse/item turns orange/usable.

M.MINING_NODES = {
    ["copper vein"] = 1,
    ["copper lode"] = 1,
    ["tin vein"] = 65,
    ["tin lode"] = 65,
    ["incendicite mineral vein"] = 65,
    ["silver vein"] = 75,
    ["silver lode"] = 75,
    ["lesser bloodstone deposit"] = 75,
    ["iron deposit"] = 125,
    ["iron vein"] = 125,
    ["iron lode"] = 125,
    ["indurium mineral vein"] = 150,
    ["gold vein"] = 155,
    ["gold lode"] = 155,
    ["mithril deposit"] = 175,
    ["mithril vein"] = 175,
    ["mithril lode"] = 175,
    ["ooze covered mithril deposit"] = 175,
    ["truesilver deposit"] = 230,
    ["truesilver vein"] = 230,
    ["truesilver lode"] = 230,
    ["ooze covered truesilver deposit"] = 230,
    ["dark iron deposit"] = 230,
    ["dark iron vein"] = 230,
    ["dark iron lode"] = 230,
    ["small thorium vein"] = 245,
    ["thorium vein"] = 245,
    ["thorium lode"] = 245,
    ["ooze covered thorium vein"] = 245,
    ["rich thorium vein"] = 275,
    ["rich thorium lode"] = 275,
    ["ooze covered rich thorium vein"] = 275,
    ["hakkari thorium vein"] = 275,
    ["heavy thorium lode"] = 300,
    ["heavy thorium vein"] = 300,
    ["small obsidian chunk"] = 305,
    ["large obsidian chunk"] = 305,
}

M.HERBALISM_NODES = {
    ["peacebloom"] = 1,
    ["silverleaf"] = 1,
    ["bloodpetal sprout"] = 1,
    ["earthroot"] = 15,
    ["mageroyal"] = 50,
    ["briarthorn"] = 70,
    ["stranglekelp"] = 85,
    ["bruiseweed"] = 100,
    ["wild steelbloom"] = 115,
    ["grave moss"] = 120,
    ["kingsblood"] = 125,
    ["liferoot"] = 150,
    ["fadeleaf"] = 160,
    ["goldthorn"] = 170,
    ["khadgar's whisker"] = 185,
    ["wintersbite"] = 195,
    ["firebloom"] = 205,
    ["purple lotus"] = 210,
    ["arthas' tears"] = 220,
    ["sungrass"] = 230,
    ["blindweed"] = 235,
    ["ghost mushroom"] = 245,
    ["gromsblood"] = 250,
    ["golden sansam"] = 260,
    ["dreamfoil"] = 270,
    ["mountain silversage"] = 280,
    ["plaguebloom"] = 285,
    ["icecap"] = 290,
    ["black lotus"] = 300,
    ["demonsage"] = 300,
    ["marefoil"] = 300,
}

M.LOCKPICKING_OBJECTS = {
    ["practice lockbox"] = 1,
    ["buccaneer's strongbox"] = 1,
    ["waterlogged footlocker"] = 70,
    ["gallywix's lockbox"] = 70,
    ["mossy footlocker"] = 175,
    ["dented footlocker"] = 175,
    ["searing gorge gate"] = 225,
    ["gate to the hall of crafting"] = 225,
    ["scarlet footlocker"] = 250,
    ["shadowforge lock"] = 250,
}

M.LOCKPICKING_ITEMS_BY_ID = {
    [4632] = 1,    -- Ornate Bronze Lockbox
    [4633] = 25,   -- Heavy Bronze Lockbox
    [4634] = 70,   -- Iron Lockbox
    [4636] = 125,  -- Strong Iron Lockbox
    [4637] = 175,  -- Steel Lockbox
    [4638] = 225,  -- Reinforced Steel Lockbox
    [5758] = 225,  -- Mithril Lockbox
    [5759] = 225,  -- Thorium Lockbox
    [5760] = 225,  -- Eternium Lockbox
    [16882] = 1,   -- Battered Junkbox
    [16883] = 75,  -- Worn Junkbox
    [16884] = 175, -- Sturdy Junkbox
    [16885] = 250, -- Heavy Junkbox
    [6354] = 1,    -- Small Locked Chest
    [6355] = 70,   -- Sturdy Locked Chest
    [13875] = 175, -- Ironbound Locked Chest
    [13918] = 250, -- Reinforced Locked Chest
}

M.LOCKPICKING_ITEMS_BY_NAME = {
    ["ornate bronze lockbox"] = 1,
    ["heavy bronze lockbox"] = 25,
    ["iron lockbox"] = 70,
    ["strong iron lockbox"] = 125,
    ["steel lockbox"] = 175,
    ["reinforced steel lockbox"] = 225,
    ["mithril lockbox"] = 225,
    ["thorium lockbox"] = 225,
    ["eternium lockbox"] = 225,
    ["battered junkbox"] = 1,
    ["worn junkbox"] = 75,
    ["sturdy junkbox"] = 175,
    ["heavy junkbox"] = 250,
    ["small locked chest"] = 1,
    ["sturdy locked chest"] = 70,
    ["ironbound locked chest"] = 175,
    ["reinforced locked chest"] = 250,
}

M.SPECIALIZATION_SKILLS = {
    ["gnomish engineer"] = 200,
    ["gnomish engineering"] = 200,
    ["goblin engineer"] = 200,
    ["goblin engineering"] = 200,
    ["armorsmith"] = 200,
    ["weaponsmith"] = 200,
    ["master axesmith"] = 250,
    ["master hammersmith"] = 250,
    ["master swordsmith"] = 250,
    ["dragonscale leatherworking"] = 225,
    ["elemental leatherworking"] = 225,
    ["tribal leatherworking"] = 225,
}

M.SPECIALIZATION_PARENT = {
    ["gnomish engineer"] = "engineering",
    ["gnomish engineering"] = "engineering",
    ["goblin engineer"] = "engineering",
    ["goblin engineering"] = "engineering",
    ["armorsmith"] = "blacksmithing",
    ["weaponsmith"] = "blacksmithing",
    ["master axesmith"] = "blacksmithing",
    ["master hammersmith"] = "blacksmithing",
    ["master swordsmith"] = "blacksmithing",
    ["dragonscale leatherworking"] = "leatherworking",
    ["elemental leatherworking"] = "leatherworking",
    ["tribal leatherworking"] = "leatherworking",
}

-- Classic Era / WoW Forever skillLineID -> canonical lowercase skill key.
M.SKILL_LINE_IDS = {
    [186] = "mining",
    [182] = "herbalism",
    [393] = "skinning",
    [171] = "alchemy",
    [164] = "blacksmithing",
    [333] = "enchanting",
    [202] = "engineering",
    [165] = "leatherworking",
    [197] = "tailoring",
    [185] = "cooking",
    [129] = "first aid",
    [356] = "fishing",
    [633] = "lockpicking",
    [40]  = "poisons",
    [755] = "jewelcrafting",
    [773] = "inscription",
}

-- Base trade skills where a red "Requires <Skill>" line with no rank number
-- indicates minimum skill 1 (trained profession). Riding is intentionally
-- excluded because Classic Riding starts at 75 / 150.
M.TRADE_SKILLS = {
    ["mining"] = true,
    ["herbalism"] = true,
    ["skinning"] = true,
    ["alchemy"] = true,
    ["blacksmithing"] = true,
    ["enchanting"] = true,
    ["engineering"] = true,
    ["leatherworking"] = true,
    ["tailoring"] = true,
    ["cooking"] = true,
    ["first aid"] = true,
    ["fishing"] = true,
    ["poisons"] = true,
    ["lockpicking"] = true,
    ["jewelcrafting"] = true,
    ["inscription"] = true,
}

function M.NormalizeName(name)
    if type(name) ~= "string" then return nil end
    local s = name:gsub("^%s+", ""):gsub("%s+$", ""):gsub("%s+", " "):lower()
    if s == "" then return nil end
    s = s:gsub("^ooze%-covered%s+", "ooze covered ")
    return s
end

function M.LookupNodeSkill(skillType, name)
    local norm = M.NormalizeName(name)
    if not norm then return nil end
    if skillType == "MINING" then
        local direct = M.MINING_NODES[norm]
        if direct then return direct end
        local stripped = norm:gsub("^ooze covered%s+", "")
        return M.MINING_NODES[stripped]
    elseif skillType == "HERBALISM" then
        return M.HERBALISM_NODES[norm]
    elseif skillType == "LOCKPICKING" then
        return M.LOCKPICKING_OBJECTS[norm]
    end
    return nil
end

function M.LookupItemLockpicking(itemID, itemName)
    if type(itemID) == "number" and M.LOCKPICKING_ITEMS_BY_ID[itemID] then
        return M.LOCKPICKING_ITEMS_BY_ID[itemID]
    end
    local norm = M.NormalizeName(itemName)
    if norm and M.LOCKPICKING_ITEMS_BY_NAME[norm] then
        return M.LOCKPICKING_ITEMS_BY_NAME[norm]
    end
    return nil
end

function M.CorpseSkillForLevel(level)
    if type(level) ~= "number" or level ~= level or level < 1 or level > 70 then
        return nil
    end
    local lvl = math.floor(level)
    if lvl <= 10 then return 1 end
    if lvl <= 20 then return (lvl - 10) * 10 end
    return lvl * 5
end
