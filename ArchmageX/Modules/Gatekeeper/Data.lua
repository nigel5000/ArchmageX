local _, _AMX = ...; local G = _AMX and _AMX.Module and _AMX.Module("Gatekeeper") or _AMX

G.ENTRIES = {
    {
        id = "ubrs",
        group = "active",
        place = "Upper Blackrock Spire",
        title = "Seal of Ascension",
        kind = "DUNGEON KEY",
        meta = "5-10 Players · One holder opens door",
        icon = "Interface\\Icons\\INV_Jewelry_Ring_01",
        itemID = 12344,
        mustCarry = false,
        finalQuests = { both = { 4743 } },
        steps = {
            both = {
                {
                    name = "Unadorned Seal of Ascension",
                    itemID = 12219,
                    giver = "Lower Blackrock Spire enemies",
                    note = "Drops inside LBRS; take it to Vaelan near the Lower Spire entrance.",
                },
                {
                    name = "Seal of Ascension (Part 1)",
                    quests = { 4742 },
                    giver = "Vaelan · Lower Blackrock Spire",
                    note = "Gather Gemstones of Spirestone (Omokk), Smolderthorn (Voone), and Bloodaxe (Wyrmthalak).",
                },
                {
                    name = "Seal of Ascension (Part 2)",
                    quests = { 4743 },
                    giver = "Vaelan · Lower Blackrock Spire",
                    note = "In Wyrmbog, Dustwallow Marsh, weaken Emberstrife and use Orb of Draconic Energy to forge the Seal.",
                },
            },
        },
    },
    {
        id = "scholo",
        group = "active",
        place = "Scholomance",
        title = "Skeleton Key",
        kind = "DUNGEON KEY",
        meta = "5 Players · 15g + 2 Thorium Bars",
        icon = "Interface\\Icons\\INV_Misc_Key_11",
        itemID = 13704,
        mustCarry = false,
        finalQuests = { Alliance = { 5505 }, Horde = { 5511 } },
        steps = {
            Alliance = {
                {
                    name = "A Call to Arms: The Plaguelands!",
                    quests = { 5066, 5090, 5091 },
                    optional = true,
                    giver = "Stormwind (56.4, 74.1) / Ironforge (55.9, 81.4) / Darnassus (47.8, 82.0)",
                    note = "Report to Commander Ashlam Valorfist at Chillwind Camp, Western Plaguelands.",
                },
                {
                    name = "Clear the Way",
                    quests = { 5092 },
                    giver = "Commander Ashlam Valorfist · Western Plaguelands (42.7, 84.0)",
                    note = "Kill 10 Skeletal Flayers and 10 Slavering Ghouls in Sorrow Hill.",
                },
                {
                    name = "All Along the Watchtowers",
                    quests = { 5097 },
                    giver = "Commander Ashlam Valorfist · Western Plaguelands (42.7, 84.0)",
                    note = "Use the Beacon Torch in each of the 4 Andorhal watchtower doorways.",
                },
                {
                    name = "Scholomance",
                    quests = { 5533 },
                    giver = "Commander Ashlam Valorfist · Western Plaguelands (42.7, 84.0)",
                    note = "Speak with Alchemist Arbington at Chillwind Point.",
                },
                {
                    name = "Skeletal Fragments",
                    quests = { 5537 },
                    giver = "Alchemist Arbington · Western Plaguelands (42.7, 83.8)",
                    note = "Collect 15 Skeletal Fragments from undead in Andorhal.",
                },
                {
                    name = "Mold Rhymes With...",
                    quests = { 5538 },
                    giver = "Alchemist Arbington · Western Plaguelands (42.7, 83.8)",
                    note = "Bring Imbued Skeletal Fragments and 15 gold to Krinkle Goodsteel in Gadgetzan.",
                },
                {
                    name = "Fire Plume Forged",
                    quests = { 5801 },
                    giver = "Krinkle Goodsteel · Tanaris (51.5, 28.8)",
                    note = "Take Skeleton Key Mold + 2 Thorium Bars atop Fire Plume Ridge, Un'Goro Crater to forge the key.",
                },
                {
                    name = "Araj's Scarab",
                    quests = { 5803 },
                    giver = "Alchemist Arbington · Western Plaguelands (42.7, 83.8)",
                    note = "Destroy Araj the Summoner in Andorhal and return Araj's Scarab.",
                },
                {
                    name = "The Key to Scholomance",
                    quests = { 5505 },
                    giver = "Alchemist Arbington · Western Plaguelands (42.7, 83.8)",
                    note = "Turn in the scarab and unfinished key to receive the Skeleton Key.",
                },
            },
            Horde = {
                {
                    name = "A Call to Arms: The Plaguelands!",
                    quests = { 5093, 5094, 5095 },
                    optional = true,
                    giver = "Orgrimmar (37.6, 75.4) / Undercity (63.9, 44.1) / Thunder Bluff (44.3, 58.8)",
                    note = "Report to High Executor Derrington at the Bulwark, Tirisfal Glades.",
                },
                {
                    name = "Scarlet Diversions",
                    quests = { 5096 },
                    giver = "High Executor Derrington · Tirisfal Glades (83.1, 68.9)",
                    note = "Destroy the Scarlet Crusade command tent between Felstone Field and Dalson's Tears.",
                },
                {
                    name = "All Along the Watchtowers",
                    quests = { 5098 },
                    giver = "High Executor Derrington · Tirisfal Glades (83.1, 68.9)",
                    note = "Use the Beacon Torch in each of the 4 Andorhal watchtower doorways.",
                },
                {
                    name = "Scholomance",
                    quests = { 838 },
                    giver = "High Executor Derrington · Tirisfal Glades (83.1, 68.9)",
                    note = "Speak with Apothecary Dithers at the Bulwark.",
                },
                {
                    name = "Skeletal Fragments",
                    quests = { 964 },
                    giver = "Apothecary Dithers · Tirisfal Glades (83.3, 69.2)",
                    note = "Collect 15 Skeletal Fragments from undead in Andorhal.",
                },
                {
                    name = "Mold Rhymes With...",
                    quests = { 5514 },
                    giver = "Apothecary Dithers · Tirisfal Glades (83.3, 69.2)",
                    note = "Bring Imbued Skeletal Fragments and 15 gold to Krinkle Goodsteel in Gadgetzan.",
                },
                {
                    name = "Fire Plume Forged",
                    quests = { 5802 },
                    giver = "Krinkle Goodsteel · Tanaris (51.5, 28.8)",
                    note = "Take Skeleton Key Mold + 2 Thorium Bars atop Fire Plume Ridge, Un'Goro Crater to forge the key.",
                },
                {
                    name = "Araj's Scarab",
                    quests = { 5804 },
                    giver = "Apothecary Dithers · Tirisfal Glades (83.3, 69.2)",
                    note = "Destroy Araj the Summoner in Andorhal and return Araj's Scarab.",
                },
                {
                    name = "The Key to Scholomance",
                    quests = { 5511 },
                    giver = "High Executor Derrington · Tirisfal Glades (83.1, 68.9)",
                    note = "Turn in to receive the Skeleton Key.",
                },
            },
        },
    },
    {
        id = "brd",
        group = "active",
        place = "Blackrock Depths",
        title = "Shadowforge Key",
        kind = "DUNGEON KEY",
        meta = "5 Players · Dark Iron City & Emperor",
        icon = "Interface\\Icons\\INV_Misc_Key_08",
        itemID = 11000,
        mustCarry = false,
        finalQuests = { both = { 3802 } },
        steps = {
            both = {
                {
                    name = "Dark Iron Legacy (Part 1)",
                    quests = { 3801 },
                    giver = "Franclorn Forgewright · Blackrock Mountain (ghost form)",
                    note = "Die near the chain center in Blackrock Mountain if needed to speak with Franclorn's spirit.",
                },
                {
                    name = "Dark Iron Legacy (Part 2)",
                    quests = { 3802 },
                    giver = "Franclorn Forgewright · Blackrock Mountain (ghost form)",
                    note = "Slay Fineous Darkvire in BRD Hall of Relics for Ironfel and place it on Franclorn's statue.",
                },
            },
        },
    },
    {
        id = "strat",
        group = "active",
        place = "Stratholme (Service Entrance)",
        title = "Key to the City",
        kind = "LOOTED KEY",
        meta = "5 Players · Undead Side Shortcut",
        icon = "Interface\\Icons\\INV_Misc_Key_13",
        itemID = 12382,
        mustCarry = false,
        steps = {
            both = {
                {
                    name = "Loot Key to the City",
                    itemID = 12382,
                    giver = "Magistrate Barthilas · Stratholme",
                    note = "No quest required. Enter through Stratholme's main gate and loot Key to the City from Barthilas.",
                },
            },
        },
    },
    {
        id = "dm",
        group = "active",
        place = "Dire Maul (West & North)",
        title = "Crescent Key",
        kind = "LOOTED KEY",
        meta = "5 Players · West & North Wings",
        icon = "Interface\\Icons\\INV_Misc_Key_10",
        itemID = 18249,
        mustCarry = false,
        steps = {
            both = {
                {
                    name = "Loot Crescent Key",
                    itemID = 18249,
                    giver = "Pusillin · Dire Maul East (Feralas)",
                    note = "No quest required. Enter Dire Maul East, chase Pusillin to his platform, and loot the key.",
                },
            },
        },
    },
    {
        id = "onyxia",
        group = "active",
        place = "Onyxia's Lair",
        title = "Drakefire Amulet",
        kind = "RAID ATTUNEMENT",
        meta = "40 Players · Opens Dec 9 · Must carry in bags",
        icon = "Interface\\Icons\\INV_Jewelry_Talisman_11",
        itemID = 16309,
        mustCarry = true,
        finalQuests = { Alliance = { 6502 }, Horde = { 6602 } },
        steps = {
            Alliance = {
                {
                    name = "Dragonkin Menace",
                    quests = { 4182 },
                    giver = "Helendis Riverhorn · Burning Steppes (85.8, 69.0)",
                    note = "Kill black whelps, dragonspawn, wyrmkin, and drakes in Burning Steppes (level 48+).",
                },
                {
                    name = "The True Masters",
                    quests = { 4183, 4184, 4185, 4186, 4223, 4224 },
                    requireAll = true,
                    ordered = true,
                    giver = "Helendis -> Magistrate Solomon -> Bolvar Fordragon -> Marshal Maxwell",
                    note = "6-part courier chain across Redridge (24.9, 44.5), Stormwind (80.2, 38.4), and Burning Steppes (84.7, 69.0).",
                },
                {
                    name = "Marshal Windsor",
                    quests = { 4241 },
                    giver = "Marshal Maxwell · Burning Steppes (84.7, 69.0)",
                    note = "Locate Marshal Windsor imprisoned inside Blackrock Depths.",
                },
                {
                    name = "Abandoned Hope",
                    quests = { 4242 },
                    giver = "Marshal Windsor · Blackrock Depths",
                    note = "Return to Marshal Maxwell in Burning Steppes.",
                },
                {
                    name = "A Crumpled Up Note",
                    quests = { 4264 },
                    giver = "Dropped item inside Blackrock Depths",
                    note = "Loot A Crumpled Up Note from BRD enemies and deliver it to Marshal Windsor.",
                },
                {
                    name = "A Shred of Hope",
                    quests = { 4282 },
                    giver = "Marshal Windsor · Blackrock Depths",
                    note = "Recover Windsor's notes from Golem Lord Argelmach and General Angerforge.",
                },
                {
                    name = "Jail Break!",
                    quests = { 4322 },
                    giver = "Marshal Windsor · Blackrock Depths",
                    note = "Escort Marshal Windsor to safety out of BRD and report back to Marshal Maxwell.",
                },
                {
                    name = "Stormwind Rendezvous",
                    quests = { 6402 },
                    giver = "Marshal Maxwell · Burning Steppes (84.7, 69.0)",
                    note = "Speak with Squire Rowe at the gates of Stormwind City.",
                },
                {
                    name = "The Great Masquerade",
                    quests = { 99435, 6403 },
                    giver = "Reginald Windsor · Stormwind City",
                    note = "Follow and protect Reginald Windsor to Stormwind Keep.",
                },
                {
                    name = "The Dragon's Eye",
                    quests = { 6501 },
                    giver = "Highlord Bolvar Fordragon · Stormwind City (80.2, 38.4)",
                    note = "Seek Haleh atop Mazthoril in Winterspring (54.5, 51.2).",
                },
                {
                    name = "Drakefire Amulet",
                    quests = { 6502 },
                    giver = "Haleh · Winterspring (54.5, 51.2)",
                    note = "Slay General Drakkisath in Upper Blackrock Spire and return his blood to Haleh.",
                },
            },
            Horde = {
                {
                    name = "Blood and Thunder",
                    quests = { 98325 },
                    optional = true,
                    giver = "Warlord Goretooth · Badlands (5.8, 47.5)",
                    note = "Opening Horde step in WoW Forever at Kargath (level 55+).",
                },
                {
                    name = "Warlord's Command",
                    quests = { 4903 },
                    giver = "Warlord Goretooth · Badlands (5.8, 47.5)",
                    note = "Slay Omokk, Voone, and Wyrmthalak in LBRS and recover Important Blackrock Documents.",
                },
                {
                    name = "Eitrigg's Wisdom",
                    quests = { 4941 },
                    giver = "Warlord Goretooth · Badlands (5.8, 47.5)",
                    note = "Speak with Eitrigg and Warchief Thrall in Orgrimmar (31.7, 37.8).",
                },
                {
                    name = "For The Horde!",
                    quests = { 4974 },
                    giver = "Thrall · Orgrimmar (31.7, 37.8)",
                    note = "Defeat Rend Blackhand in Upper Blackrock Spire and bring back his head.",
                },
                {
                    name = "What the Wind Carries",
                    quests = { 6566 },
                    giver = "Thrall · Orgrimmar (31.7, 37.8)",
                    note = "Listen to Thrall in Grommash Hold.",
                },
                {
                    name = "The Champion of the Horde",
                    quests = { 6567 },
                    giver = "Thrall · Orgrimmar (31.7, 37.8)",
                    note = "Find Rexxar patrolling between Stonetalon Mountains and Feralas (seen Feralas 46.4, 18.2).",
                },
                {
                    name = "The Testament of Rexxar",
                    quests = { 6568 },
                    giver = "Rexxar · Desolace / Feralas",
                    note = "Deliver Rexxar's Testament to Myranda the Hag in Western Plaguelands (50.8, 77.8).",
                },
                {
                    name = "Oculus Illusions",
                    quests = { 6569 },
                    giver = "Myranda the Hag · Western Plaguelands (50.8, 77.8)",
                    note = "Collect 20 Black Dragonspawn Eyes from Upper Blackrock Spire.",
                },
                {
                    name = "Emberstrife",
                    quests = { 6570 },
                    giver = "Myranda the Hag · Western Plaguelands (50.8, 77.8)",
                    note = "Wear the Amulet of Draconic Subversion and speak with Emberstrife in Dustwallow Marsh (56.7, 87.7).",
                },
                {
                    name = "The Test of Skulls",
                    quests = { 6582, 6583, 6584, 6585 },
                    requireAll = true,
                    giver = "Emberstrife · Dustwallow Marsh (56.7, 87.7)",
                    note = "Slay Scryer (Winterspring), Somnus (Swamp of Sorrows), Chronalis (Tanaris), then Axtroz (Grim Batol).",
                },
                {
                    name = "Ascension...",
                    quests = { 6601 },
                    giver = "Emberstrife · Dustwallow Marsh (56.7, 87.7)",
                    note = "Return the Dull Drakefire Amulet to Rexxar.",
                },
                {
                    name = "Blood of the Black Dragon Champion",
                    quests = { 6602 },
                    giver = "Rexxar · Desolace / Feralas",
                    note = "Slay General Drakkisath in Upper Blackrock Spire and return to Rexxar for the Drakefire Amulet.",
                },
            },
        },
    },
    {
        id = "mc",
        group = "upcoming",
        place = "Molten Core",
        title = "Attunement to the Core",
        kind = "UPCOMING RAID",
        meta = "40 Players · Date TBD · Quest live in-game",
        icon = "Interface\\Icons\\Spell_Fire_LavaSpawn",
        finalQuests = { both = { 7848 } },
        steps = {
            both = {
                {
                    name = "Attunement to the Core",
                    quests = { 7848 },
                    giver = "Lothos Riftwaker · Blackrock Mountain (BRD entrance)",
                    note = "Recover a Core Fragment beside the Molten Core portal inside BRD and return to Lothos.",
                },
            },
        },
    },
    {
        id = "bwl",
        group = "upcoming",
        place = "Blackwing Lair",
        title = "Blackhand's Command",
        kind = "UPCOMING RAID",
        meta = "40 Players · Date TBD · Quest live in-game",
        icon = "Interface\\Icons\\INV_Misc_Head_Dragon_Black",
        finalQuests = { both = { 7761 } },
        steps = {
            both = {
                {
                    name = "Blackhand's Command",
                    quests = { 7761 },
                    giver = "Scarshield Quartermaster · LBRS hallway",
                    note = "Loot Blackhand's Command outside LBRS and touch the Orb of Command behind General Drakkisath in UBRS.",
                },
            },
        },
    },
}

local tracked = {}
for _, entry in ipairs(G.ENTRIES) do
    if entry.itemID then tracked[entry.itemID] = true end
    for _, list in pairs(entry.steps or {}) do
        for _, step in ipairs(list) do
            if step.itemID then tracked[step.itemID] = true end
        end
    end
end
G.TRACKED_ITEMS = tracked
