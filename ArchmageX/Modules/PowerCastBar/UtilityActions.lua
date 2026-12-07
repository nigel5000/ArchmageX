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
        lockpicking=true,["first aid"]=true,bandaging=true,comprehension=true,["comprehend scroll"]=true,
        ["activate primary spec"]=true,["activate secondary spec"]=true}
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

function M.UtilityAction(current)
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
    -- Items and world interactions can send unknown IDs or hide all
    -- identity. Only a confirmed player spell gets the two-row layout.
    return not M.PlayerKnows(spell)
end
