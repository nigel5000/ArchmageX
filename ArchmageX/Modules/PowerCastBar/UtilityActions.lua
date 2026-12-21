local _, _AMX = ...; local M = _AMX and _AMX.Module and _AMX.Module("PowerCastBar") or _AMX
local utilityIDs={3365,22810,1804,2366,2575,8613,13262,
    63645,63644, -- Activate Primary Spec / Activate Secondary Spec
    435563,1296017,1309965,1309973,1310029,1310030, -- Comprehension / Comprehend Scroll
    746,1159,3267,3268,7926,7927,10838,10839,18608,18610,27030,27031,45543,51827}
local known={}
for _,id in ipairs(utilityIDs) do known[id]=true end
-- Mage travel and mana utility are learned spells with a centered layout.
-- IDs keep the classification independent of the client language.
for _,id in ipairs({
    3561,3562,3563,3565,3566,3567,1297659, -- Teleports, including Forever's Dalaran
    10059,11416,11417,11418,11419,11420, -- Portals
    12051, -- Evocation
    759,3552,10053,10054, -- Conjure Mana Agate, Jade, Citrine, Ruby
    5784,23161,13819,23214, -- Felsteed, Dreadsteed, Warhorse, Charger
    2575,2576,2577,2578,2579,2580,2656,3564,10248,29354,50310, -- Mining (all ranks + Smelting opener)
    2366,2368,3570,11993,1235236, -- Herbalism (all ranks)
    8613,8617,8618,10768, -- Skinning (all ranks)
    7620,7731,7732,18248, -- Fishing (all ranks)
    1804,6461,6463, -- Pick Lock (all ranks)
    13262, -- Disenchant
    818,1229736, -- Basic Campfire
    8690,1303762,1315212, -- Hearthstone
    1290242, -- Forever Apply Bandage
}) do known[id]=true end
local function CastName(value)
    if not M.Secret(value) and type(value)=="string" then
        local trimmed=value:match("^%s*(.-)%s*$")
        if trimmed~="" then return trimmed end
    end
end
-- Generic timed world-object actions may be exposed as "known" system
-- spells. Prefer an exact action label (including the underlying cast name)
-- over spellbook membership. Do not match substrings of real class spells.
local interactionLabels={
    ATTACKING="attacking", OPENING="opening", CLOSING="closing",
    ACTIVATING="activating", DEACTIVATING="deactivating", USING="using",
    INTERACTING="interacting", DESTROYING="destroying", BREAKING="breaking",
    SMASHING="smashing", COLLECTING="collecting", GATHERING="gathering",
    SEARCHING="searching", UNLOCKING="unlocking", DISARMING="disarming",
    LOOTING="looting", REPAIRING="repairing", EXAMINING="examining",
    INSPECTING="inspecting", READING="reading", DIGGING="digging",
    MINING="mining", SKINNING="skinning", HERB_GATHERING="herb gathering",
    PICKING_UP="picking up",
}
local function UtilityNames()
    local names={opening=true,["opening - no text"]=true,["pick lock"]=true,picklock=true,
        lockpicking=true,["first aid"]=true,bandaging=true,["apply bandage"]=true,
        comprehension=true,["comprehend scroll"]=true,
        ["activate primary spec"]=true,["activate secondary spec"]=true,
        fishing=true,herbalism=true,disenchant=true,disenchanting=true,
        hearthstone=true,["basic campfire"]=true,campfire=true}
    for key,english in pairs(interactionLabels) do
        names[english]=true
        local localized=CastName(_G[key])
        if localized then names[localized:lower()]=true end
    end
    for _,id in ipairs(utilityIDs) do
        local name=CastName(M.Safe(C_Spell and C_Spell.GetSpellName,id))
        if name then names[name:lower()]=true end
    end
    return names
end

local function True(value)
    return not M.Secret(value) and value==true
end

function M.PlayerKnows(spell)
    if not M.Number(spell) or spell<=0 then return false end
    local api=C_SpellBook or {}
    local bank=Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or 0
    local learned=M.Safe(api.IsSpellKnownOrInSpellBook,spell,bank,true)
    if not M.Secret(learned) and type(learned)=="boolean" then return learned end
    return True(M.Safe(api.IsSpellInSpellBook,spell,bank,true)) or
        True(M.Safe(api.IsSpellKnown,spell,bank)) or True(M.Safe(IsPlayerSpell,spell)) or True(M.Safe(IsSpellKnown,spell))
end

local nonCraftIDs={}
for id in pairs(known) do nonCraftIDs[id]=true end
nonCraftIDs[1302508]=true -- Forever Mage: Study (class spell, not a TradeSkill crafting queue)

local function Positive(value)
    return M.Number(value) and value > 0 and value or nil
end

local craftingProfessionIDs={
    [171]=true, -- Alchemy
    [164]=true, -- Blacksmithing
    [333]=true, -- Enchanting
    [202]=true, -- Engineering
    [165]=true, -- Leatherworking
    [197]=true, -- Tailoring
    [185]=true, -- Cooking
    [129]=true, -- First Aid
    [186]=true, -- Mining (Smelting recipes only; raw Mining gather spells are excluded)
    [40]=true,  -- Rogue: Poisons
    [755]=true, -- Jewelcrafting
    [773]=true, -- Inscription
}
local craftingProfessionNames={
    alchemy=true, blacksmithing=true, enchanting=true, engineering=true,
    leatherworking=true, tailoring=true, cooking=true, ["first aid"]=true,
    smelting=true, poisons=true, jewelcrafting=true, inscription=true,
}

local function PublicTableEarly(value)
    return not M.Secret(value) and type(value)=="table"
end

local function IsCraftingProfession(pinfo)
    if not PublicTableEarly(pinfo) then return false end
    local parentID=Positive(pinfo.parentProfessionID)
    local profID=Positive(pinfo.professionID)
    if (parentID and craftingProfessionIDs[parentID]) or (profID and craftingProfessionIDs[profID]) then
        return true
    end
    for _,raw in ipairs({CastName(pinfo.parentProfessionName),CastName(pinfo.professionName)}) do
        if raw then
            local low=raw:lower()
            if craftingProfessionNames[low] then return true end
            for profName in pairs(craftingProfessionNames) do
                if low:find(profName,1,true) then return true end
            end
        end
    end
    return false
end

local function HasRecipeReagents(schematic)
    local slots=PublicTableEarly(schematic) and schematic.reagentSlotSchematics
    if not PublicTableEarly(slots) then return false end
    for _,slot in ipairs(slots) do
        if PublicTableEarly(slot) and Positive(slot.quantityRequired) then
            local reagents=slot.reagents
            local first=PublicTableEarly(reagents) and reagents[1]
            if PublicTableEarly(first) and (Positive(first.itemID) or Positive(first.currencyID)) then
                return true
            end
        end
    end
    return false
end

local function MatchesClassicTradeSelection(name, spellName, getIndex, getInfo)
    if type(getIndex)~="function" or type(getInfo)~="function" then return false end
    local idx=M.Safe(getIndex)
    if not M.Number(idx) or idx<=0 then return false end
    local selName=CastName(M.Safe(getInfo,idx))
    if not selName then return false end
    local low=selName:lower()
    return (name and name:lower()==low) or (spellName and spellName:lower()==low) or false
end

function M.CraftingAction(current)
    if not current then return false end
    local spell=Positive(current.spell)
    if spell and nonCraftIDs[spell] then return false end
    local name,spellName=CastName(current.name),CastName(current.spellName)
    if name or spellName then
        local uNames=UtilityNames()
        for _,label in ipairs({name,spellName}) do
            if label and uNames[label:lower()] then return false end
        end
    end
    if current.kind=="empower" then return false end
    local mountSpell=spell or spellName or name
    if mountSpell then
        local mount=M.Safe(C_MountJournal and C_MountJournal.GetMountFromSpell,mountSpell)
        if Positive(mount) then return false end
    end
    -- Explicit live crafting signals from Blizzard's cast API or CraftRecipe/DoTradeSkill hooks.
    if True(current.tradeSkill) then return true end
    if current.pendingCraft==true then return true end
    -- NOTE: Do NOT skip spells via M.PlayerKnows(spell) here — WoW Forever's
    -- C_SpellBook.IsSpellKnownOrInSpellBook returns true for learned crafting recipes!
    if spell and C_TradeSkillUI then
        local ready=True(M.Safe(C_TradeSkillUI.IsTradeSkillReady))
        local info=M.Safe(C_TradeSkillUI.GetRecipeInfo,spell)
        if PublicTableEarly(info) and (
            True(info.isGatheringRecipe) or True(info.isSalvageRecipe) or True(info.isRecraft)
            or (ready and True(info.isDummyRecipe))
        ) then
            return false
        end
        -- WoW Forever 1.60.1 returns non-nil zero/empty structs from GetProfessionInfoByRecipeID
        -- and GetRecipeSchematic for non-recipe spells. Require positive crafting profession
        -- identity or positive recipe output/reagent data, never bare numeric/name presence.
        local pinfo=M.Safe(C_TradeSkillUI.GetProfessionInfoByRecipeID,spell)
        if IsCraftingProfession(pinfo) then return true end
        local schematic=M.Safe(C_TradeSkillUI.GetRecipeSchematic,spell,false)
        if PublicTableEarly(schematic) and not True(schematic.isRecraft) then
            if Positive(schematic.outputItemID) or HasRecipeReagents(schematic) then
                return true
            end
        end
        if ready and PublicTableEarly(info) and Positive(info.recipeID)==spell and CastName(info.name) then
            local baseInfo=M.Safe(C_TradeSkillUI.GetBaseProfessionInfo)
            if IsCraftingProfession(baseInfo) then return true end
        end
    end
    if (name or spellName) and (
        MatchesClassicTradeSelection(name,spellName,GetTradeSkillSelectionIndex,GetTradeSkillInfo)
        or MatchesClassicTradeSelection(name,spellName,GetCraftSelectionIndex,GetCraftInfo)) then
        return true
    end
    for _,label in ipairs({name,spellName}) do
        if label and (label:match("^[Ss]melt%s+") or label:match("^[Ee]nchant%s+")) then
            return true
        end
    end
    return false
end

function M.AutomaticLayout(current)
    if M.CraftingAction(current) then return "crafting" end
    if M.UtilityAction(current) then return "centered" end
    return "normal"
end

function M.IsExplicitUtility(current)
    if not current then return false end
    if True(current.tradeSkill) then return true end
    local spell=current.spell
    local hasSpell=M.Number(spell) and spell>0
    if hasSpell and known[spell] then return true end
    local name,spellName=CastName(current.name),CastName(current.spellName)
    local mountSpell=hasSpell and spell or spellName or name
    if mountSpell then
        local mount=M.Safe(C_MountJournal and C_MountJournal.GetMountFromSpell,mountSpell)
        if M.Number(mount) and mount>0 then return true end
    end
    if name or spellName then
        local names=UtilityNames()
        if (name and names[name:lower()]) or (spellName and names[spellName:lower()]) then return true end
    end
    if current.kind=="empower" then return false end
    if not hasSpell and spellName then
        -- Resolve the underlying name only for layout. A name alone
        -- cannot tell us which rank's resource cost to display.
        spell=M.Safe(C_Spell and C_Spell.GetSpellIDForSpellIdentifier,spellName)
        if M.Number(spell) and known[spell] then return true end
    end
    return false
end

function M.HasSpellPowerCost(spell)
    spell=Positive(spell)
    if not spell then return false end
    local costs=M.Safe(C_Spell and C_Spell.GetSpellPowerCost,spell)
    if not PublicTableEarly(costs) then return false end
    for _,entry in ipairs(costs) do
        if PublicTableEarly(entry) and (
            Positive(entry.cost) or Positive(entry.costPercent)
            or Positive(entry.minCost) or Positive(entry.costPerSec)
        ) then
            return true
        end
    end
    return false
end

function M.UtilityAction(current)
    if M.IsExplicitUtility(current) then return true end
    if current and current.kind=="empower" then return false end
    local spell=current and current.spell
    local hasSpell=M.Number(spell) and spell>0
    if not hasSpell and current then
        local spellName=CastName(current.spellName)
        if spellName then
            spell=M.Safe(C_Spell and C_Spell.GetSpellIDForSpellIdentifier,spellName)
        end
    end
    -- Items and world interactions can send unknown IDs or hide all
    -- identity. Only a confirmed player spell gets the two-row layout.
    return not M.PlayerKnows(spell)
end

local ICON_PREFIX = "Interface\\Icons\\"
local PLACEHOLDER_IDS = {
    [0] = true,
    [134400] = true, -- INV_Misc_QuestionMark
    [136235] = true, -- Temp
    [136243] = true, -- Trade_Engineering (generic recipe/interact spell placeholder)
}
local PLACEHOLDER_PATHS = {
    ["interface\\icons\\inv_misc_questionmark"] = true,
    ["interface\\icons\\temp"] = true,
    ["interface\\icons\\trade_engineering"] = true,
}

local function IsPlaceholderIcon(icon)
    if M.Secret(icon) then return false end
    if icon == nil or icon == "" then return true end
    if type(icon) == "number" then return icon <= 0 or PLACEHOLDER_IDS[icon] == true end
    if type(icon) == "string" then
        local norm = icon:gsub("/", "\\"):lower()
        return norm == "" or PLACEHOLDER_PATHS[norm] == true
    end
    return false
end

local function ValidIcon(icon)
    if M.Secret(icon) or IsPlaceholderIcon(icon) then return nil end
    if type(icon) == "number" and icon > 0 then return icon end
    if type(icon) == "string" and icon ~= "" then return icon end
end

local function PublicTable(value)
    return not M.Secret(value) and type(value) == "table"
end

local function ItemIcon(ref)
    if M.Secret(ref) or ref == nil or ref == "" then return nil end
    if type(ref) == "number" and ref <= 0 then return nil end
    local api = C_Item or {}
    local tex = ValidIcon(M.Safe(api.GetItemIconByID or GetItemIcon, ref))
    if tex then return tex end
    local fn = api.GetItemInfoInstant or GetItemInfoInstant
    if type(fn) == "function" then
        local ok, _, _, _, _, instantIcon = pcall(fn, ref)
        if ok then return ValidIcon(instantIcon) end
    end
end

local professionIconsByID = {
    [186] = ICON_PREFIX .. "Trade_Mining",
    [182] = ICON_PREFIX .. "Spell_Nature_NatureTouchGrow",
    [393] = ICON_PREFIX .. "INV_Misc_Pelt_Wolf_01",
    [356] = ICON_PREFIX .. "Trade_Fishing",
    [171] = ICON_PREFIX .. "Trade_Alchemy",
    [164] = ICON_PREFIX .. "Trade_BlackSmithing",
    [333] = ICON_PREFIX .. "Trade_Engraving",
    [202] = ICON_PREFIX .. "Trade_Engineering",
    [165] = ICON_PREFIX .. "Trade_LeatherWorking",
    [197] = ICON_PREFIX .. "Trade_Tailoring",
    [185] = ICON_PREFIX .. "INV_Misc_Food_15",
    [129] = ICON_PREFIX .. "Spell_Holy_SealOfSacrifice",
}
local professionIconsByName = {
    mining = professionIconsByID[186],
    smelting = professionIconsByID[186],
    herbalism = professionIconsByID[182],
    skinning = professionIconsByID[393],
    fishing = professionIconsByID[356],
    alchemy = professionIconsByID[171],
    blacksmithing = professionIconsByID[164],
    enchanting = professionIconsByID[333],
    engineering = professionIconsByID[202],
    leatherworking = professionIconsByID[165],
    tailoring = professionIconsByID[197],
    cooking = professionIconsByID[185],
    ["first aid"] = professionIconsByID[129],
}

local function ProfessionIcon(info)
    if not PublicTable(info) then return nil end
    if M.Number(info.parentProfessionID) and professionIconsByID[info.parentProfessionID] then
        return professionIconsByID[info.parentProfessionID]
    end
    if M.Number(info.professionID) and professionIconsByID[info.professionID] then
        return professionIconsByID[info.professionID]
    end
    local pname = CastName(info.parentProfessionName) or CastName(info.professionName)
    if pname then return professionIconsByName[pname:lower()] end
end

local function ClassicSelectedIcon(name, spellName, getIndex, getInfo, getIcon, getItemLink)
    local idx = M.Safe(getIndex)
    if not M.Number(idx) or idx <= 0 then return nil end
    local selName = CastName(M.Safe(getInfo, idx))
    if not selName then return nil end
    local low = selName:lower()
    if (name and name:lower() == low) or (spellName and spellName:lower() == low) then
        local fromLink = ItemIcon(M.Safe(getItemLink, idx))
        if fromLink then return fromLink end
        return ValidIcon(M.Safe(getIcon, idx))
    end
end

local function TradeSkillIcon(spell, name, spellName, isTradeSkill)
    local api = C_TradeSkillUI
    if api and M.Number(spell) and spell > 0 then
        local schematic = M.Safe(api.GetRecipeSchematic, spell, false)
        if PublicTable(schematic) then
            local out = ItemIcon(schematic.outputItemID)
            if out then return out end
            local sicon = ValidIcon(schematic.icon)
            if sicon then return sicon end
        end
        local info = M.Safe(api.GetRecipeInfo, spell)
        if PublicTable(info) then
            local ricon = ValidIcon(info.icon)
            if ricon then return ricon end
        end
        local outData = M.Safe(api.GetRecipeOutputItemData, spell)
        if PublicTable(outData) then
            local oicon = ItemIcon(outData.itemID)
            if oicon then return oicon end
        end
        local link = M.Safe(api.GetRecipeItemLink, spell)
        local licon = ItemIcon(link)
        if licon then return licon end
    end
    local classic = ClassicSelectedIcon(name, spellName, GetTradeSkillSelectionIndex, GetTradeSkillInfo, GetTradeSkillIcon, GetTradeSkillItemLink)
        or ClassicSelectedIcon(name, spellName, GetCraftSelectionIndex, GetCraftInfo, GetCraftIcon, GetCraftItemLink)
    if classic then return classic end
    for _, label in ipairs({ name, spellName }) do
        if label then
            if isTradeSkill then
                local byName = ItemIcon(label)
                if byName then return byName end
            end
            local ore = label:match("^[Ss]melt%s+(.+)$")
            if ore then
                local barIcon = ItemIcon(ore .. " Bar")
                if barIcon then return barIcon end
                return professionIconsByID[186]
            end
            if label:match("^[Ee]nchant%s+") then
                return professionIconsByID[333]
            end
        end
    end
    if api then
        local pinfo = M.Number(spell) and spell > 0 and M.Safe(api.GetProfessionInfoByRecipeID, spell) or nil
        if not PublicTable(pinfo) and isTradeSkill then
            pinfo = M.Safe(api.GetBaseProfessionInfo)
        end
        local picon = ProfessionIcon(pinfo)
        if picon then return picon end
    end
end

-- Class talent-tree icons matching LevelTracker/LevelSpecEvents.lua (verified on WoW Forever 1.60.1).
local specTreeIcons = {
    WARRIOR = { "Ability_Warrior_SavageBlow", "Spell_Nature_Bloodlust", "INV_Shield_05" },
    PALADIN = { "Spell_Holy_HolyBolt", "Spell_Holy_BlessingOfProtection", "Ability_Warrior_InnerRage" },
    HUNTER  = { "Ability_Druid_FerociousBite", "INV_Spear_07", "Ability_MeleeDamage" },
    ROGUE   = { "Ability_Rogue_Eviscerate", "Spell_Shadow_RitualOfSacrifice", "Spell_Shadow_LifeDrain" },
    PRIEST  = { "Spell_Holy_PowerWordShield", "Spell_Holy_FlashHeal", "Spell_Shadow_SiphonMana" },
    SHAMAN  = { "Spell_Nature_Lightning", "Ability_Shaman_Stormstrike", "Spell_Nature_HealingWaveGreater" },
    MAGE    = { "Spell_Nature_StarFall", "Spell_Fire_FlameBolt", "Spell_Frost_FrostBolt02" },
    WARLOCK = { "Spell_Shadow_AbominationExplosion", "Spell_Shadow_SummonVoidWalker", "Spell_Fire_Immolation" },
    DRUID   = { "Spell_Arcane_StarFire", "Spell_Shadow_VampiricAura", "Spell_Nature_HealingTouch" },
}

local function DominantTreeForGroup(targetGroup)
    if not C_Traits or not C_SpecializationInfo then return nil end
    local config = M.Safe(C_SpecializationInfo.GetCombatConfigIDForSpecGroup, targetGroup)
    if not M.Number(config) or config <= 0 then return nil end
    local info = M.Safe(C_Traits.GetConfigInfo, config)
    local treeID = PublicTable(info) and PublicTable(info.treeIDs) and info.treeIDs[1]
    if not M.Number(treeID) then return nil end
    local groups = M.Safe(C_Traits.GetGroupDisplayInfoByTreeID, treeID)
    if not PublicTable(groups) then return nil end
    local ordered = {}
    for _, entry in ipairs(groups) do
        if PublicTable(entry) and M.Number(entry.groupID) and M.Number(entry.orderIndex) then
            ordered[#ordered + 1] = entry
        end
    end
    if #ordered ~= 3 then return nil end
    table.sort(ordered, function(a, b) return a.orderIndex == b.orderIndex and a.groupID < b.groupID or a.orderIndex < b.orderIndex end)
    local rows = M.Safe(C_Traits.GetGroupCurrencyInfo, config, { ordered[1].groupID, ordered[2].groupID, ordered[3].groupID })
    if not PublicTable(rows) or #rows == 0 then return nil end
    local byID = {}
    for i, entry in ipairs(ordered) do byID[entry.groupID] = i end
    local best, bestSpent = nil, 0
    for _, row in ipairs(rows) do
        if PublicTable(row) and M.Number(row.traitNodeGroupID) then
            local idx = byID[row.traitNodeGroupID]
            local cur = idx and PublicTable(row.currencyInfos) and row.currencyInfos[1]
            if PublicTable(cur) and M.Number(cur.spent) and cur.spent > bestSpent then
                best, bestSpent = idx, cur.spent
            end
        end
    end
    return best
end

local function SpecSwitchIcon(spell, name, spellName)
    local isSpec = spell == 63645 or spell == 63644
    local lowName = name and name:lower() or ""
    local lowSpell = spellName and spellName:lower() or ""
    if not isSpec then
        for _, text in ipairs({ lowName, lowSpell }) do
            if text:find("activate primary", 1, true) or text:find("activate secondary", 1, true)
                or text:find("activating primary", 1, true) or text:find("activating secondary", 1, true)
                or text:find("activating specialization", 1, true) or text:find("switching specialization", 1, true) then
                isSpec = true
                break
            end
        end
    end
    if not isSpec then return nil end
    local targetGroup
    if spell == 63645 or lowName:find("primary", 1, true) or lowSpell:find("primary", 1, true) then
        targetGroup = 1
    elseif spell == 63644 or lowName:find("secondary", 1, true) or lowSpell:find("secondary", 1, true) then
        targetGroup = 2
    else
        local active = M.Safe(C_SpecializationInfo and C_SpecializationInfo.GetActiveSpecGroup) or M.Safe(GetActiveTalentGroup)
        targetGroup = active == 1 and 2 or 1
    end
    local _, class = M.Read(UnitClass, "player")
    if not M.Secret(class) and type(class) == "string" and specTreeIcons[class] then
        local tree = DominantTreeForGroup(targetGroup)
        if tree and specTreeIcons[class][tree] then
            return ICON_PREFIX .. specTreeIcons[class][tree]
        end
    end
    return ICON_PREFIX .. "Spell_Arcane_Arcane01"
end

local spellIcons = {}
for _, id in ipairs({ 2575, 2576, 2577, 2578, 2579, 2580, 2656, 3564, 10248, 29354, 50310 }) do
    spellIcons[id] = ICON_PREFIX .. "Trade_Mining"
end
for _, id in ipairs({ 2366, 2368, 3570, 11993, 1235236 }) do
    spellIcons[id] = ICON_PREFIX .. "Spell_Nature_NatureTouchGrow"
end
for _, id in ipairs({ 8613, 8617, 8618, 10768 }) do
    spellIcons[id] = ICON_PREFIX .. "INV_Misc_Pelt_Wolf_01"
end
for _, id in ipairs({ 7620, 7731, 7732, 18248 }) do
    spellIcons[id] = ICON_PREFIX .. "Trade_Fishing"
end
for _, id in ipairs({ 746, 1159, 3267, 3268, 7926, 7927, 10838, 10839, 18608, 18610, 27030, 27031, 45543, 51827 }) do
    spellIcons[id] = ICON_PREFIX .. "Spell_Holy_SealOfSacrifice"
end
for _, id in ipairs({ 818, 1229736 }) do
    spellIcons[id] = ICON_PREFIX .. "Spell_Fire_Fire"
end
for _, id in ipairs({ 8690, 1303762, 1315212 }) do
    spellIcons[id] = ICON_PREFIX .. "INV_Misc_Rune_01"
end
for _, id in ipairs({ 435563, 1296017, 1309965, 1309973, 1310029, 1310030 }) do
    spellIcons[id] = ICON_PREFIX .. "INV_Misc_Book_09"
end
for _, id in ipairs({ 3365, 22810 }) do
    spellIcons[id] = ICON_PREFIX .. "INV_Misc_Bag_08"
end

local function DynamicSpellIcon(id, fallback)
    local tex = ValidIcon(M.Safe(C_Spell and C_Spell.GetSpellTexture, id))
    return tex or fallback
end

local actionNameIcons = {
    mining = ICON_PREFIX .. "Trade_Mining",
    smelting = ICON_PREFIX .. "Trade_Mining",
    ["herb gathering"] = ICON_PREFIX .. "Spell_Nature_NatureTouchGrow",
    herbalism = ICON_PREFIX .. "Spell_Nature_NatureTouchGrow",
    skinning = ICON_PREFIX .. "INV_Misc_Pelt_Wolf_01",
    fishing = ICON_PREFIX .. "Trade_Fishing",
    ["first aid"] = ICON_PREFIX .. "Spell_Holy_SealOfSacrifice",
    bandaging = ICON_PREFIX .. "Spell_Holy_SealOfSacrifice",
    campfire = ICON_PREFIX .. "Spell_Fire_Fire",
    ["basic campfire"] = ICON_PREFIX .. "Spell_Fire_Fire",
    hearthstone = ICON_PREFIX .. "INV_Misc_Rune_01",
    opening = ICON_PREFIX .. "INV_Misc_Bag_08",
    ["opening - no text"] = ICON_PREFIX .. "INV_Misc_Bag_08",
    looting = ICON_PREFIX .. "INV_Misc_Bag_08",
    searching = ICON_PREFIX .. "INV_Misc_Bag_08",
    collecting = ICON_PREFIX .. "INV_Misc_Bag_08",
    ["picking up"] = ICON_PREFIX .. "INV_Misc_Bag_08",
    gathering = ICON_PREFIX .. "INV_Misc_Bag_08",
    reading = ICON_PREFIX .. "INV_Misc_Book_09",
    examining = ICON_PREFIX .. "INV_Misc_Book_09",
    inspecting = ICON_PREFIX .. "INV_Misc_Book_09",
    comprehension = ICON_PREFIX .. "INV_Misc_Book_09",
    ["comprehend scroll"] = ICON_PREFIX .. "INV_Misc_Book_09",
    digging = ICON_PREFIX .. "INV_Pick_02",
    breaking = ICON_PREFIX .. "INV_Hammer_05",
    smashing = ICON_PREFIX .. "INV_Hammer_05",
    destroying = ICON_PREFIX .. "INV_Hammer_05",
    repairing = ICON_PREFIX .. "Trade_BlackSmithing",
    closing = ICON_PREFIX .. "INV_Misc_Gear_01",
    activating = ICON_PREFIX .. "INV_Misc_Gear_01",
    deactivating = ICON_PREFIX .. "INV_Misc_Gear_01",
    using = ICON_PREFIX .. "INV_Misc_Gear_01",
    interacting = ICON_PREFIX .. "INV_Misc_Gear_01",
    disarming = ICON_PREFIX .. "INV_Misc_Gear_01",
    attacking = ICON_PREFIX .. "INV_Misc_Gear_01",
}

local function ActionNameIcon(label)
    if not label then return nil end
    local low = label:lower()
    if low == "pick lock" or low == "picklock" or low == "lockpicking" or low == "unlocking" then
        return DynamicSpellIcon(1804, ICON_PREFIX .. "INV_Misc_Key_11")
    end
    if low == "disenchant" or low == "disenchanting" then
        return DynamicSpellIcon(13262, ICON_PREFIX .. "Trade_Engraving")
    end
    if actionNameIcons[low] then return actionNameIcons[low] end
    for key, english in pairs(interactionLabels) do
        local localized = CastName(_G[key])
        if localized and localized:lower() == low then
            if english == "unlocking" then return DynamicSpellIcon(1804, ICON_PREFIX .. "INV_Misc_Key_11") end
            if actionNameIcons[english] then return actionNameIcons[english] end
        end
    end
end

function M.ResolveCastIcon(current)
    if not current then return nil end
    if M.Secret(current.icon) then return current.icon end
    local spell = M.Number(current.spell) and current.spell > 0 and current.spell or nil
    local name, spellName = CastName(current.name), CastName(current.spellName)
    local isTrade = True(current.tradeSkill) or current.layout == "crafting"
    local placeholder = IsPlaceholderIcon(current.icon)

    local specIcon = SpecSwitchIcon(spell, name, spellName)
    if specIcon then return specIcon end

    if isTrade then
        local craftIcon = TradeSkillIcon(spell, name, spellName, true)
        if craftIcon then return craftIcon end
    end

    if not placeholder then
        return current.icon
    end

    local craftIcon = TradeSkillIcon(spell, name, spellName, false)
    if craftIcon then return craftIcon end

    local mountKey = spell or spellName or name
    if mountKey and C_MountJournal and type(C_MountJournal.GetMountFromSpell) == "function" then
        local mountID = M.Safe(C_MountJournal.GetMountFromSpell, mountKey)
        if M.Number(mountID) and mountID > 0 and type(C_MountJournal.GetMountInfoByID) == "function" then
            local ok, _, _, mIcon = pcall(C_MountJournal.GetMountInfoByID, mountID)
            if ok then
                local valid = ValidIcon(mIcon)
                if valid then return valid end
            end
        end
    end

    if spell then
        local sTex = ValidIcon(M.Safe(C_Spell and C_Spell.GetSpellTexture, spell))
        if sTex then return sTex end
        if spell == 1804 or spell == 6461 or spell == 6463 then
            return DynamicSpellIcon(1804, ICON_PREFIX .. "INV_Misc_Key_11")
        elseif spell == 13262 then
            return DynamicSpellIcon(13262, ICON_PREFIX .. "Trade_Engraving")
        elseif spellIcons[spell] then
            return spellIcons[spell]
        end
    end

    local byAction = ActionNameIcon(name) or ActionNameIcon(spellName)
    if byAction then return byAction end

    local byItem = ItemIcon(name) or ItemIcon(spellName)
    if byItem then return byItem end

    if current.utility == true or current.automaticUtility == true then
        return ICON_PREFIX .. "INV_Misc_Gear_01"
    end
    return current.icon
end
