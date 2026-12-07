local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("LevelTracker") or _AMX
-- Blizzard minimap file IDs and coordinates (yards). Data reference:
-- github.com/perweum/dungeon-crawler-forever, Data/ArtForever.lua, Forever 1.60.1.
-- Layout is descriptive client map metadata; no third-party textures are bundled.
local native = {
    [3065] = {
        {name="The Hall of Thanes", w=640.0, h=855.5, positioned={{8113201,235.6,0.0},{8113207,209.0,135.0},{8113213,214.1,122.5},{8113219,326.6,124.8},{8113223,209.0,190.3},{8113229,68.5,120.4},{8113235,322.5,95.5},{8113241,355.8,120.6},{8113247,308.0,135.0},{8113251,308.0,190.3},{8113257,188.1,95.5},{8113263,179.8,124.8},{8113269,223.7,211.3},{8113275,224.4,426.4},{8113282,0.0,727.5},{8113309,0.0,599.5},{8113340,0.0,471.5},{8113370,0.0,343.5},{8113397,0.0,215.5},{8113286,128.0,727.5},{8113314,128.0,599.5},{8113346,128.0,471.5},{8113376,128.0,343.5},{8113403,128.0,215.5},{8113292,256.0,727.5},{8113321,256.0,599.5},{8113353,256.0,471.5},{8113380,256.0,343.5},{8113409,256.0,215.5},{8113297,384.0,727.5},{8113327,384.0,599.5},{8113359,384.0,471.5},{8113384,384.0,343.5},{8113414,384.0,215.5},{8113303,512.0,727.5},{8113333,512.0,599.5},{8113364,512.0,471.5},{8113390,512.0,343.5},{8113419,512.0,215.5},{8113424,253.8,365.3},{8113430,147.1,239.6},{8113436,213.0,95.5},{8113442,286.3,95.5},{8113448,31.2,194.0},{8113455,159.2,194.0}}},
    },
    [2959] = {
        {name="City of Dalaran", w=1066.7, h=1066.7, positioned={{6982326,0.0,0.0,533.3},{6982322,533.3,0.0,533.3},{6982332,0.0,533.3,533.3},{6982328,533.3,533.3,533.3}}},
    },
    [2970] = {
        {name="The Drowned City", w=3200.0, h=2133.3, positioned={{7653146,0.0,0.0,533.3},{7557511,533.3,0.0,533.3},{7557513,1066.7,0.0,533.3},{7557515,1600.0,0.0,533.3},{7557583,2133.3,0.0,533.3},{7557585,2666.7,0.0,533.3},{7646692,0.0,533.3,533.3},{7557517,533.3,533.3,533.3},{7557519,1066.7,533.3,533.3},{7557521,1600.0,533.3,533.3},{7557587,2133.3,533.3,533.3},{7557589,2666.7,533.3,533.3},{7646694,0.0,1066.7,533.3},{7557523,533.3,1066.7,533.3},{7557525,1066.7,1066.7,533.3},{7557527,1600.0,1066.7,533.3},{7557591,2133.3,1066.7,533.3},{7557593,2666.7,1066.7,533.3},{7646696,0.0,1600.0,533.3},{7557529,533.3,1600.0,533.3},{7557531,1066.7,1600.0,533.3},{7557533,1600.0,1600.0,533.3},{7557595,2133.3,1600.0,533.3},{7557597,2666.7,1600.0,533.3}}},
        {name="Underwater", w=136.0, h=267.6, positioned={{8112751,4.1,199.6,64.0,64.0},{8112755,24.4,-37.9,32.0,128.0},{8112758,15.6,85.8,128.0,64.0},{8112763,4.0,107.7,128.0,128.0},{8112768,50.7,22.5,32.0,64.0},{8112772,81.7,70.1,64.0,64.0}}},
    },
    [2974] = {
        {name="Blackmaw Hold", w=2133.3, h=1600.0, positioned={{7011727,0.0,0.0,533.3},{7011733,533.3,0.0,533.3},{7011739,1066.7,0.0,533.3},{7011745,1600.0,0.0,533.3},{7011757,0.0,533.3,533.3},{7011763,533.3,533.3,533.3},{7011769,1066.7,533.3,533.3},{7011775,1600.0,533.3,533.3},{7011787,0.0,1066.7,533.3},{7011793,533.3,1066.7,533.3},{7011799,1066.7,1066.7,533.3},{7011805,1600.0,1066.7,533.3}}},
    },
    [2994] = {
        {name="Alcaz Prison", w=533.3, h=533.3, positioned={{7250238,0.0,0.0,533.3}}},
    },
    [3001] = {
        {name="The Shaper's Terrace", w=2133.3, h=2133.3, positioned={{7636501,0.0,0.0,533.3},{7525267,0.0,533.3,533.3},{7352814,533.3,533.3,533.3},{7352816,1066.7,533.3,533.3},{7352818,1600.0,533.3,533.3},{7525269,0.0,1066.7,533.3},{7352820,533.3,1066.7,533.3},{7352822,1066.7,1066.7,533.3},{7352824,1600.0,1066.7,533.3},{7352826,533.3,1600.0,533.3},{7352828,1066.7,1600.0,533.3},{7352830,1600.0,1600.0,533.3}}},
    },
    [3039] = {
        {name="Krol'dok Stronghold", w=2133.3, h=1600.0, positioned={{7540085,0.0,0.0,533.3},{7540087,533.3,0.0,533.3},{7540089,1066.7,0.0,533.3},{7540091,1600.0,0.0,533.3},{7540093,0.0,533.3,533.3},{7540095,533.3,533.3,533.3},{7540097,1066.7,533.3,533.3},{7540099,1600.0,533.3,533.3},{7540101,0.0,1066.7,533.3},{7540103,533.3,1066.7,533.3},{7540105,1066.7,1066.7,533.3},{7540107,1600.0,1066.7,533.3}}},
    },
}

local floors=PCS.journeyDungeonFloors
for id,pages in pairs(native) do floors[id]=pages end
local regionByInstance={
    [2959]=1416, [2970]=1434, [2974]=1447, [2981]=2482, [2994]=1445,
    [2998]=1437, [2999]=1420, [3001]=1449, [3039]=2548, [3065]=1455, [533]=1423,
}

local function Key(name)
    return (name or ""):lower():gsub("’","'"):gsub("‘","'"):gsub("^the ",""):gsub("[^%w]","")
end

local byName={}
for name,id in pairs(PCS.journeyDungeonFloorIDs) do byName[Key(name)]=id end
local function Aliases(id,...)
    for _,name in ipairs({...}) do byName[Key(name)]=id end
end
Aliases(34,"Stockade","Stockades","Stormwind Stockades")
Aliases(109,"Temple of Atal'Hakkar","Temple of Atal'Hakkar (Sunken Temple)")
Aliases(229,"Upper Blackrock Spire","Lower Blackrock Spire")
Aliases(509,"AQ20")
Aliases(531,"AQ40")
Aliases(533,"Naxxramas")
Aliases(2959,"City of Dalaran")
Aliases(2970,"Drowned City")
Aliases(2974,"Blackmaw Hold")
Aliases(2981,"Hyjal Summit")
Aliases(2994,"Alcaz Prison","Alcaz Island Prison")
Aliases(2998,"Excavation Site","Excavation Site: Wetlands","Wetlands Excavation Site")
Aliases(2999,"Ruins of Lordaeron")
Aliases(3001,"Shaper's Terrace")
Aliases(3039,"Krol'dok Stronghold")
Aliases(3065,"Hall of Thanes")

local defaultWing={}
local function Wing(id,wing,names)
    for _,name in ipairs(names) do
        byName[Key(name)]=id
        defaultWing[Key(name)]=Key(wing)
    end
end
for _,wing in ipairs({"Graveyard","Library","Armory","Cathedral"}) do
    Wing(189,wing,{"Scarlet Monastery: "..wing})
end
for _,wing in ipairs({"East","West","North"}) do
    Wing(429,"Dire Maul - "..wing,{"Dire Maul: "..wing})
end
Wing(349,"Caverns of Maraudon",{"Maraudon: Wicked Grotto","Maraudon: Foulspore Cavern"})
Wing(349,"Zaetar's Grave",{"Maraudon: Earth Song Falls"})
Wing(229,"Lower Blackrock Spire",{"Lower Blackrock Spire"})
Wing(229,"Upper Blackrock Spire",{"Upper Blackrock Spire"})
Wing(329,"Crusader's Square",{"Stratholme: Live","Stratholme: Main Gate"})
Wing(329,"The Gauntlet",{"Stratholme: Undead","Stratholme: Service Entrance"})

function PCS.JourneyResolveDungeonAtlas(instance,name)
    local key=Key(name)
    local id=(floors[instance] or regionByInstance[instance]) and instance or byName[key]
    local pages=floors[id]
    local region=regionByInstance[id] or (key=="barrowdeeps" and 2482 or nil)
    local first=1
    local wing=defaultWing[key]
    if pages and wing then
        for i,page in ipairs(pages) do
            if Key(page.name)==wing or Key(page.wing)==wing then first=i;break end
        end
    end
    return id,pages,region,first
end
