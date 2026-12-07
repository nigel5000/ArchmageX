local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("PersonalCombatStats") or _AMX
local unknown={"Unidentified Dungeon","Unidentified Raid","Unidentified PvP Area"}
local recoveryKeys={"recoveredDungeons","recoveredRaids","recoveredPvP"}
local aliases={
    ["Deadmines"]="The Deadmines",["Stormwind Stockade"]="The Stockade",["Stormwind Stockades"]="The Stockade",
    ["Stockades"]="The Stockade",["Temple of Atal'Hakkar"]="Sunken Temple",["The Temple of Atal'Hakkar"]="Sunken Temple",
    ["Ahn'Qiraj Temple"]="Temple of Ahn'Qiraj",
}
-- Distinctive encounter names supplement the local Encounter Journal. Use
-- exact names only: generic mob names are deliberately omitted.
local fallback={
    ["Ragefire Chasm"]={"Oggleflint","Taragaman the Hungerer","Jergosh the Invoker","Bazzalan"},
    ["The Hall of Thanes"]={"Faldrim Anvilmar","Infurnus","Durgen Dirgehammer"},
    ["Ruins of Lordaeron"]={"Witherfang","Viktor the Vile","Rath'mael"},
    ["The Deadmines"]={"Rhahk'Zor","Sneed","Sneed's Shredder","Miner Johnson","Gilnid","Captain Greenskin","Mr. Smite","Cookie","Edwin VanCleef"},
    ["Wailing Caverns"]={"Lady Anacondra","Lord Cobrahn","Kresh","Lord Pythas","Skum","Lord Serpentis","Verdan the Everliving","Mutanus the Devourer"},
    ["Shadowfang Keep"]={"Rethilgore","Razorclaw the Butcher","Baron Silverlaine","Commander Springvale","Odo the Blindwatcher","Fenrus the Devourer","Wolf Master Nandos","Archmage Arugal"},
    ["Blackfathom Deeps"]={"Ghamoo-ra","Lady Sarevess","Gelihast","Lorgus Jett","Old Serra'kis","Twilight Lord Kelris","Aku'mai"},
    ["The Stockade"]={"Targorr the Dread","Kam Deepfury","Hamhock","Dextren Ward","Bazil Thredd","Bruegal Ironknuckle"},
    ["Excavation Site: Wetlands"]={"Saltspine","Shadetooth","Highland Horror","Relic Guardian"},
    ["Razorfen Kraul"]={"Roogug","Aggem Thorncurse","Death Speaker Jargba","Overlord Ramtusk","Agathelos the Raging","Charlga Razorflank"},
    ["Gnomeregan"]={"Grubbis","Viscous Fallout","Electrocutioner 6000","Crowd Pummeler 9-60","Mekgineer Thermaplugg"},
    ["City of Dalaran"]={"Arcane Anomaly","Lyn the Ignored","Atrexis the Grave Knight","Shade of the Archmage"},
    ["Scarlet Monastery"]={"Interrogator Vishas","Bloodmage Thalnos","Houndmaster Loksey","Arcanist Doan","Herod","High Inquisitor Fairbanks","High Inquisitor Whitemane","Scarlet Commander Mograine"},
    ["Razorfen Downs"]={"Tuten'kash","Plaguemaw the Rotting","Mordresh Fire Eye","Ragglesnout","Glutton","Amnennar the Coldbringer"},
    ["Uldaman"]={"Archaedas","Ironaya","Revelosh","Galgann Firehammer"},
    ["Zul'Farrak"]={"Gahz'rilla","Chief Ukorz Sandscalp","Antu'sul","Theka the Martyr"},
    ["Maraudon"]={"Princess Theradras","Celebras the Cursed","Noxxion","Razorlash"},
    ["Sunken Temple"]={"Shade of Eranikus","Jammal'an the Prophet","Atal'alarion"},
    ["Blackrock Depths"]={"Emperor Dagran Thaurissan","High Interrogator Gerstahn","General Angerforge","Lord Incendius"},
    ["Blackrock Spire"]={"General Drakkisath","Warchief Rend Blackhand","Overlord Wyrmthalak","The Beast"},
    ["Dire Maul"]={"King Gordok","Alzzin the Wildshaper","Prince Tortheldrin","Immol'thar"},
    ["Stratholme"]={"Baron Rivendare","Balnazzar","Baroness Anastari","Ramstein the Gorger"},
    ["Scholomance"]={"Darkmaster Gandling","Rattlegore","Kirtonos the Herald","Ras Frostwhisper"},
    ["The Drowned City"]={},["Krol'dok Stronghold"]={},["Alcaz Prison"]={},["Blackmaw Hold"]={},["Shaper's Terrace"]={},
}
local raidFallback={
    ["Onyxia's Lair"]={"Onyxia"},
    ["Molten Core"]={"Lucifron","Garr","Golemagg the Incinerator","Majordomo Executus","Ragnaros"},
    ["Blackwing Lair"]={"Razorgore the Untamed","Vaelastrasz the Corrupt","Chromaggus","Nefarian"},
    ["Zul'Gurub"]={"High Priestess Jeklik","High Priest Thekal","Jin'do the Hexxer","Hakkar"},
    ["Ruins of Ahn'Qiraj"]={"Kurinnaxx","General Rajaxx","Ossirian the Unscarred"},
    ["Temple of Ahn'Qiraj"]={"The Prophet Skeram","Princess Huhuran","C'Thun"},
    ["Naxxramas"]={"Anub'Rekhan","Patchwerk","Loatheb","Sapphiron","Kel'Thuzad"},
    ["Nightmare Grove"]={},["Scarlet Enclave"]={},["Storm Cliffs"]={},
    ["The Crystal Vale"]={},["The Tainted Scar"]={},["The Searing Basin"]={},
}
local pvpNames={
    ["Warsong Gulch"]=true,["Arathi Basin"]=true,["Alterac Valley"]=true,["Darkspear Islands"]=true,
    ["The Battle for Gilneas"]=true,["Battle for Gilneas"]=true,["Battle for Blackrock"]=true,
    ["Mak'gora Arena"]=true,["Nagrand Arena"]=true,["Blade's Edge Arena"]=true,["Ruins of Lordaeron Arena"]=true,
}
local function Table(v) return PCS.Public(v) and type(v)=="table" end
local function Seconds(v) return PCS.Number(v) and v>=0 end
local function Name(v) return PCS.Public(v) and type(v)=="string" and v~="" end
function PCS.CanonicalDungeonZone(name) return aliases[name] or name end
function PCS.IsKnownDungeonZone(name) return fallback[PCS.CanonicalDungeonZone(name)]~=nil end
function PCS.KnownLocationKind(name)
    if pvpNames[name] then return "pvp" end
    if raidFallback[name] or name=="Ahn'Qiraj Temple" then return "raid" end
    if PCS.IsKnownDungeonZone(name) then return "dungeon" end
end

local function BossMap(isRaid)
    local map={}
    local function Add(name,zone)
        if not Name(name) or not Name(zone) then return end
        zone=PCS.CanonicalDungeonZone(zone)
        local key=name:lower()
        if map[key]==nil then map[key]=zone elseif map[key]~=zone then map[key]=false end
    end
    for zone,bosses in pairs(isRaid and raidFallback or fallback) do for _,boss in ipairs(bosses) do Add(boss,zone) end end
    if type(EJ_GetInstanceByIndex)=="function" and type(EJ_GetEncounterInfoByIndex)=="function" then
        for i=1,128 do
            local ok,id,zone=pcall(EJ_GetInstanceByIndex,i,isRaid)
            if not ok or not Seconds(id) or id==0 then break end
            if Name(zone) then
                for j=1,64 do
                    local boss=PCS.Read(EJ_GetEncounterInfoByIndex,j,id)
                    if not Name(boss) then break end
                    Add(boss,zone)
                end
            end
        end
    end
    return map
end

local function Lower(log,at)
    local lo,hi=1,log and math.floor(#log/3)+1 or 1
    while lo<hi do
        local mid=math.floor((lo+hi)/2)
        if log[mid*3-2]<at then lo=mid+1 else hi=mid end
    end
    return lo*3-2
end

local function MatchBoss(log,first,last,bosses)
    if not log then return end
    local zone
    for i=Lower(log,first),#log-2,3 do
        if log[i]>last then break end
        local name=log[i+2]
        local guess=Name(name) and bosses[name:lower()]
        if guess==false or (guess and zone and guess~=zone) then return end
        if guess then zone=guess end
    end
    return zone
end

local edgeSlack=.25
local function MatchMarkers(enter,leave,first,last)
    local ei=Lower(enter,first+edgeSlack)-3
    local xi=Lower(leave,last-edgeSlack)
    local entry=enter and ei>=1 and enter[ei+2]
    local exit=leave and leave[xi+2]
    local startsHere=entry and math.abs(enter[ei]-first)<=edgeSlack
    local endsHere=exit and math.abs(leave[xi]-last)<=edgeSlack
    if startsHere and endsHere and entry~=exit and
        PCS.CanonicalDungeonZone(entry)~=PCS.CanonicalDungeonZone(exit) then return false end
    if startsHere then return PCS.CanonicalDungeonZone(entry) end
    if endsHere then return PCS.CanonicalDungeonZone(exit) end
    -- An earlier entry is useful only if the same visit is still bracketed
    -- by its exit, with no intervening exit before this span.
    if entry and exit and PCS.CanonicalDungeonZone(entry)==PCS.CanonicalDungeonZone(exit) and
        Lower(leave,enter[ei]+edgeSlack)==xi then return PCS.CanonicalDungeonZone(entry) end
end

local function VisitSlices(record,a,b,limit,activity,bosses,visit)
    local events=record.levelEvents or {}
    local kinds=PCS.levelMilestoneKind
    local log=activity==1 and events[kinds.dungeon] or activity==2 and events[kinds.raid] or nil
    local enter,leave=events[kinds.enteredInstance],events[kinds.exitedInstance]
    local cuts={a,b}
    for _,kind in ipairs({kinds.enteredInstance,kinds.exitedInstance}) do
        local marks=events[kind]
        if marks then
            for i=Lower(marks,a+edgeSlack),#marks-2,3 do
                if marks[i]>=b-edgeSlack then break end
                cuts[#cuts+1]=marks[i]
            end
        end
    end
    table.sort(cuts)
    for i=2,#cuts do
        local first,last=cuts[i-1],cuts[i]
        local amount=math.min(last,limit)-first
        if amount>0 then
            local zone=MatchMarkers(enter,leave,first,last)
            local inferred=false
            if zone==nil and bosses then zone=MatchBoss(log,first,last,bosses);inferred=zone~=nil end
            zone=zone or unknown[activity]
            visit(first,first+amount,zone,inferred)
        end
    end
end

local function AddSpan(out,record,a,b,limit,activity,bosses)
    VisitSlices(record,a,b,limit,activity,bosses,function(first,last,zone,inferred)
        local row=out[zone]
        if not row then row={seconds=0,inferred=0};out[zone]=row end
        row.seconds=row.seconds+last-first
        if inferred then row.inferred=row.inferred+last-first end
    end)
end

function PCS.VisitJourneyInstanceHistory(record,limit,maps,visit)
    for _,span in ipairs(record.levelEndgameActivity or record.levelActivity or {}) do
        local kind=span[3]
        if kind>=1 and kind<=3 and span[1]<limit then
            if kind<3 and not maps[kind] then maps[kind]=BossMap(kind==2) end
            VisitSlices(record,span[1],span[2],limit,kind,maps[kind],function(first,last,zone)
                visit(first,last,zone,kind)
            end)
        end
    end
end

local function SortedLevels(history)
    local levels={}
    for level,record in pairs(history.levels) do
        if Seconds(level) and Table(record) and Seconds(record.elapsed) then levels[#levels+1]=level end
    end
    table.sort(levels)
    return levels
end

function PCS.PrepareDungeonZoneHistory(history,saved,existed)
    if Table(saved.recoveredDungeons) and Table(saved.recoveredRaids) and Table(saved.recoveredPvP) or
        Table(saved.dungeonRecoveryBounds) then return end
    local levels=SortedLevels(history)
    local bounds={}
    local mode=existed and Seconds(saved.earlier) and "played" or "elapsed"
    local after=existed and mode=="elapsed" and saved.sinceStart or 0
    for i=#levels,1,-1 do
        local level=levels[i]
        local elapsed=history.levels[level].elapsed
        if mode=="elapsed" then
            bounds[level]=math.max(0,elapsed-after)
            after=math.max(0,after-elapsed)
        else bounds[level]=elapsed end
    end
    saved.dungeonRecoveryBounds,saved.dungeonRecoveryMode=bounds,mode
    if mode=="elapsed" or saved.earlier==0 then PCS.RecoverDungeonZoneHistory(history,saved) end
end

function PCS.RecoverDungeonZoneHistory(history,saved,total)
    local bounds=saved.dungeonRecoveryBounds
    if not Table(bounds) then return end
    local played=saved.dungeonRecoveryMode=="played"
    if played and saved.earlier~=0 and not Seconds(total) then return end
    local out,unanchored,bossMaps={},saved.dungeonUnanchored==true,{}
    for i,key in ipairs(recoveryKeys) do if not Table(saved[key]) then out[i]={} end end
    local levels=SortedLevels(history)
    local nextStart,nextLevel
    for i=#levels,1,-1 do
        local level=levels[i]
        local record=history.levels[level]
        local start=Seconds(record.nativeStartTotal) and record.nativeStartTotal or nil
        local spans=record.levelEndgameActivity or record.levelActivity
        local limit=Seconds(bounds[level]) and bounds[level] or 0
        if played and limit>0 then
            local endTotal=level==history.activeLevel and total or
                (nextLevel==level+1 and nextStart) or (start and Seconds(record.played) and start+record.played)
            if saved.earlier==0 or start and start>=saved.earlier then limit=0
            elseif endTotal then
                limit=math.min(limit,math.max(0,saved.earlier-endTotal+record.elapsed))
            elseif not (nextStart and nextStart<=saved.earlier) then
                limit=nil
            end
        end
        if Table(spans) and (not limit or limit>0) then
            for _,span in ipairs(spans) do
                local kind=span[3]
                if out[kind] and (not limit or span[1]<limit) then
                    if not limit then unanchored=true
                    else
                        if kind<3 and not bossMaps[kind] then bossMaps[kind]=BossMap(kind==2) end
                        AddSpan(out[kind],record,span[1],span[2],limit,kind,bossMaps[kind])
                    end
                end
            end
        end
        if start then nextStart,nextLevel=start,level end
    end
    for i,key in ipairs(recoveryKeys) do if out[i] then saved[key]=out[i] end end
    saved.dungeonUnanchored=unanchored or nil
    saved.dungeonRecoveryBounds,saved.dungeonRecoveryMode=nil,nil
end
