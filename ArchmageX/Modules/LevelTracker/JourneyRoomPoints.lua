local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("LevelTracker") or _AMX
-- Reference points for labels on the matching 1002x668 Blizzard floors.
-- Source: https://endgametools.com/en/wow-forever/dungeons
-- Duplicate labels on different pages stay unresolved unless a primary room page is known.
PCS.journeyNamedRoomPins={
    [36]={ -- deadmines
        goblinfoundry=false, -- Goblin Foundry
        ironcladcove={2,0.487,0.662}, -- Ironclad Cove
        mastroom={1,0.369,0.844}, -- Mast Room
    },
    [48]={ -- blackfathom-deeps
        akumaislair={2,0.824,0.747}, -- Aku'mai's Lair
        drownedsacellum={1,0.626,0.304}, -- The Drowned Sacellum
        moonshrineruins={2,0.310,0.771}, -- Moonshrine Ruins
        moonshrinesanctum={2,0.519,0.937}, -- Moonshrine Sanctum
        poolofaskar={1,0.319,0.501}, -- The Pool of Ask'Ar
    },
    [70]={ -- uldaman
        digthree={1,0.257,0.428}, -- Dig Three
        digtwo={1,0.494,0.918}, -- Dig Two
        echomokcavern={1,0.252,0.540}, -- Echomok Cavern
        hallofthecrafters={1,0.518,0.256}, -- Hall of the Crafters
        hallofthekeepers={1,0.592,0.615}, -- Hall of the Keepers
        khazgorothsseat={2,0.628,0.328}, -- Khaz'Goroth's Seat
        mapchamber={1,0.425,0.816}, -- Map Chamber
        stonevault={1,0.252,0.154}, -- The Stone Vault
        templehall={1,0.484,0.382}, -- Temple Hall
    },
    [90]={ -- gnomeregan
        cleanzone={1,0.318,0.672}, -- The Clean Zone
        dormitory={2,0.763,0.732}, -- The Dormitory
        engineeringlabs=false, -- Engineering Labs
        hallofgears=false, -- The Hall of Gears
        launchbay={3,0.274,0.277}, -- Launch Bay
        tinkerscourt={4,0.309,0.177}, -- Tinkers' Court
    },
    [129]={ -- razorfen-downs
        bonepile={1,0.876,0.566}, -- The Bone Pile
        callerschamber={1,0.611,0.249}, -- The Caller’s Chamber
        murderpens={1,0.730,0.157}, -- The Murder Pens
        spiralofthorns={1,0.414,0.813}, -- Spiral of Thorns
    },
    [189]={ -- scarlet-monastery
        athenaeum={2,0.915,0.298}, -- Athenaeum
        chamberofatonement={1,0.706,0.531}, -- Chamber of Atonement
        chapelgardens={4,0.630,0.624}, -- Chapel Gardens
        crusadersarmory={3,0.823,0.310}, -- Crusader's Armory
        crusaderschapel={4,0.349,0.180}, -- Crusader's Chapel
        footmansarmory={3,0.629,0.540}, -- Footman's Armory
        forlorncloister={1,0.343,0.448}, -- Forlorn Cloister
        galleryoftreasures={2,0.529,0.322}, -- Gallery of Treasures
        hallofchampions={3,0.874,0.177}, -- Hall of Champions
        honorstomb={1,0.128,0.555}, -- Honor's Tomb
        huntsmanscloister={2,0.312,0.442}, -- Huntsman's Cloister
        traininggrounds={3,0.751,0.807}, -- Training Grounds
    },
}
