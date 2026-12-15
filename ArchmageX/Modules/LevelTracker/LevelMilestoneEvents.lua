local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("LevelTracker") or _AMX
local kind=PCS.levelMilestoneKind
local identities,identityRing,byName={},{},{}
local recent,recentRing={},{}
local pending,pendingRing,watched={},{},{}
local pendingRegular,recentXPCommits={},{}
local regularKillDelay=2.2
local identityNext,recentNext=1,1
local encounter
local pendingNext,nextCheck=1,0
local BossKind,RecordKnownNPC,CheckWatched
local nearby={"target","mouseover","focus"}
local identityAge=120
local creditAge=5

local function GUID(v)
    return PCS.Public(v) and type(v)=="string" and v~="" and v
end

local function IsPlayer(guid) return guid:sub(1,7)=="Player-" end
local function IsCreature(guid) return guid:sub(1,9)=="Creature-" or guid:sub(1,8)=="Vehicle-" end
local function Rare(rank) return rank=="rare" or rank=="rareelite" end
local function InstanceBoss(value) return value==kind.dungeon or value==kind.raid end
local function Dead(unit)
    local dead=PCS.Read(UnitIsDead,unit)
    if type(dead)=="boolean" then return dead end
    return PCS.Read(UnitIsDeadOrGhost,unit)
end

local function GroupTarget(unit)
    return unit:match("^(party%d+)target$") or unit:match("^(raid%d+)target$") or
        unit:match("^(partypet%d+)target$") or unit:match("^(raidpet%d+)target$")
end

local function MilestoneKind(rank,unit)
    if Rare(rank) then return kind.rare end
    if rank=="worldboss" or unit and (unit:match("^boss[1-8]$") or PCS.Read(UnitIsBossMob,unit)==true) then return BossKind() end
end

local function Unindex(guid,entry)
    local bucket=entry and entry.kind and byName[entry.name]
    if bucket then
        bucket[guid]=nil
        if not next(bucket) then byName[entry.name]=nil end
    end
end

function PCS.ObserveMilestoneUnit(guid,name,rank,unit)
    if not GUID(guid) then return end
    if unit and watched[unit] and watched[unit].guid~=guid then watched[unit]=nil end
    local entry=identities[guid]
    local mobKind
    if IsCreature(guid) then
        mobKind=MilestoneKind(PCS.Public(rank) and rank or nil,unit) or entry and entry.kind
    end
    if IsCreature(guid) then PCS.ObserveKillPortrait(guid,name,unit,mobKind~=nil) end
    if not mobKind and not IsPlayer(guid) then return end
    name=PCS.LevelMilestoneName(name) or entry and entry.name
    if not name then return end
    if not entry then
        local old=identityRing[identityNext]
        if old then Unindex(old,identities[old]);identities[old]=nil end
        identityRing[identityNext]=guid
        identityNext=identityNext%512+1
        entry={guid=guid};identities[guid]=entry
    elseif entry.name~=name or entry.kind~=mobKind then Unindex(guid,entry) end
    entry.name,entry.kind,entry.at=name,mobKind,PCS.Read(GetTime)
    if unit then entry.unit=unit end
    if mobKind then
        local denied=unit and PCS.Read(UnitIsTapDenied,unit)
        if type(denied)=="boolean" then entry.denied=denied end
        local bucket=byName[name]
        if not bucket then bucket={};byName[name]=bucket end
        bucket[guid]=entry
        if InstanceBoss(mobKind) and encounter and encounter.kind==mobKind then entry.encounter=encounter end
        if unit and not entry.recorded and (InstanceBoss(mobKind) or mobKind==kind.rare and InstanceBoss(BossKind())) then
            watched[unit]=CheckWatched(unit,entry,guid,entry.at) and entry or nil
        end
        local credit=pending[guid]
        if credit then
            pending[guid]=nil
            if PCS.Number(entry.at) and entry.at-credit<=creditAge then RecordKnownNPC(guid,entry,"late unit identity") end
        end
    end
    return entry
end

local function VisitGroup(visit)
    if PCS.GroupState()~=true then return end
    local raid=PCS.Read(IsInRaid)
    if raid~=true then
        for i=1,4 do if visit("party"..i,"partypet"..i) then return true end end
    end
    if raid~=false then
        local size=PCS.Read(GetNumGroupMembers)
        local limit=raid==true and PCS.Number(size) and size>0 and math.min(40,math.floor(size)) or 40
        for i=1,limit do if visit("raid"..i,"raidpet"..i) then return true end end
    end
end

local function ObserveToken(unit,expected,guid)
    guid=guid or GUID(PCS.Read(UnitGUID,unit))
    if not guid or expected and guid~=expected then return end
    return PCS.ObserveMilestoneUnit(guid,PCS.Read(UnitName,unit),PCS.Read(UnitClassification,unit),unit)
end

local function Identity(victim)
    local entry=identities[victim]
    if entry then return entry end
    local unit=PCS.Read(UnitTokenFromGUID,victim)
    if type(unit)=="string" and unit~="" and GUID(PCS.Read(UnitGUID,unit))==victim then
        return ObserveToken(unit,victim,victim)
    end
    for _,unit in ipairs(nearby) do
        entry=ObserveToken(unit,victim)
        if entry then return entry end
    end
    VisitGroup(function(member,pet)
        entry=ObserveToken(member.."target",victim) or ObserveToken(pet.."target",victim)
        return entry~=nil
    end)
    return entry
end

local function RecentIdentity(name,mobKind,forXP)
    local bucket=byName[name]
    local now=PCS.Read(GetTime)
    if not bucket or not PCS.Number(now) then return end
    local found,entry
    for guid,seen in pairs(bucket) do
        if PCS.Number(seen.at) and now-math.max(seen.at,seen.recorded or 0)<=identityAge and
            (not mobKind or seen.kind==mobKind) and (not forXP or not seen.denied and (not seen.recorded or now-seen.recorded<=creditAge)) then
            if found then return end -- an XP name alone can't separate two spawns
            found,entry=guid,seen
        end
    end
    return found,entry
end

local function First(key,seconds)
    local at=PCS.Read(GetTime)
    if not PCS.Number(at) then return false end
    local last=recent[key]
    if last and at-last<seconds then return false end
    local old=recentRing[recentNext]
    if old and recent[old[1]]==old[2] then recent[old[1]]=nil end
    recent[key]=at;recentRing[recentNext]={key,at}
    recentNext=recentNext%192+1
    return true
end

local function GroupAttacker(attacker)
    return VisitGroup(function(member,pet)
        return PCS.Read(UnitGUID,member)==attacker or PCS.Read(UnitGUID,pet)==attacker
    end)
end

local function WorldKey(name) return "worldboss:"..name:lower() end
local function EncounterNameKey(bossKind,name) return "encounter-name:"..bossKind..":"..name:lower() end

local function Write(kindID,name,source,entry)
    local display
    if entry then display=PCS.KillPortraitForGUID(entry.guid)
    elseif kindID~=kind.pvp then display=PCS.KillPortraitForName(name) end
    if PCS.RecordLevelMilestone(kindID,name,nil,display) then
        PCS.Trace("MILESTONE_KILL",PCS.levelMilestoneTypes[kindID].key,name,source)
        return true
    end
end

local function RecordWorldBoss(name,entry,source)
    -- An outdoor encounter can report both a boss kill and a unit kill.
    if not entry then local _,seen=RecentIdentity(name,kind.worldBoss);entry=seen end
    if First(WorldKey(name),20) then Write(kind.worldBoss,name,source,entry) end
    if entry then entry.recorded=PCS.Read(GetTime) end
end

local function CancelPendingRegular(victim,name,at)
    if #pendingRegular==0 then return end
    if victim then
        for i=#pendingRegular,1,-1 do
            if pendingRegular[i].guid==victim then table.remove(pendingRegular,i) end
        end
        return
    end
    name=name and PCS.KillPortraitName(name) or nil
    if not name or not PCS.Number(at) then return end
    local bestIdx,bestDist
    for i=1,#pendingRegular do
        local item=pendingRegular[i]
        local d=math.abs(item.at-at)
        if item.name==name and d<=2.5 and (not bestDist or d<bestDist) then bestIdx,bestDist=i,d end
    end
    if bestIdx then table.remove(pendingRegular,bestIdx) end
end

function PCS.ConsumePendingRegularKill(name,at)
    name=name and PCS.KillPortraitName(name) or nil
    at=PCS.Number(at) and at or PCS.Read(GetTime)
    if not PCS.Number(at) then return end
    local bestIdx,bestDist
    for i=1,#pendingRegular do
        local item=pendingRegular[i]
        local d=math.abs(item.at-at)
        local match=name and (item.name==name and d<=2.5) or (not name and d<=2.0)
        if match and (not bestDist or d<bestDist) then bestIdx,bestDist=i,d end
    end
    if bestIdx then table.remove(pendingRegular,bestIdx);return end
    for i=#recentXPCommits,1,-1 do
        if at-recentXPCommits[i].at>3.0 then table.remove(recentXPCommits,i) end
    end
    if #recentXPCommits>=32 then table.remove(recentXPCommits,1) end
    recentXPCommits[#recentXPCommits+1]={name=name,at=at}
end

local function RegularCreatureInfo(victim)
    PCS.KillPortraitForGUID(victim,true)
    local info=PCS.KillPortraitRecord and PCS.KillPortraitRecord(victim)
    if info then return info end
    local function Check(unit)
        if PCS.Read(UnitGUID,unit)==victim then
            PCS.ObserveKillPortrait(victim,PCS.Read(UnitName,unit),unit,false)
            return PCS.KillPortraitRecord and PCS.KillPortraitRecord(victim)
        end
    end
    for _,unit in ipairs(nearby) do
        info=Check(unit)
        if info then return info end
    end
    VisitGroup(function(member,pet)
        info=Check(member.."target") or Check(pet.."target")
        return info~=nil
    end)
    return info
end

local function QueueRegularKill(victim)
    if not IsCreature(victim) or not First("reg:"..victim,5) then return end
    local info=RegularCreatureInfo(victim)
    if not info or not info.name or info.critter==true then return end
    local now=PCS.Read(GetTime)
    if not PCS.Number(now) then return end
    local matchedIdx,bestDist
    for i=#recentXPCommits,1,-1 do
        local c=recentXPCommits[i]
        if now-c.at>3.0 then
            table.remove(recentXPCommits,i)
        else
            local d=math.abs(c.at-now)
            local match=(c.name==info.name and d<=2.5) or (c.name==nil and d<=2.0)
            if match and (not bestDist or d<bestDist) then matchedIdx,bestDist=i,d end
        end
    end
    if matchedIdx then table.remove(recentXPCommits,matchedIdx);return end
    local context=PCS.HistoryContext()
    local rec=context and PCS.history and PCS.history.levels[context.level]
    local stamp=rec and PCS.LevelMilestoneStamp(rec)
    if not stamp then return end
    if #pendingRegular>=128 then table.remove(pendingRegular,1) end
    pendingRegular[#pendingRegular+1]={guid=victim,name=info.name,portrait=info.display,at=now,stamp=stamp}
end

RecordKnownNPC=function(victim,entry,source)
    if not entry or entry.recorded then return end
    CancelPendingRegular(victim,entry.name,PCS.Read(GetTime) or 0)
    if entry.kind==kind.worldBoss then RecordWorldBoss(entry.name,entry,source)
    elseif entry.kind==kind.rare then
        if First("rare:"..victim,30) then Write(kind.rare,entry.name,source,entry) end
        entry.recorded=PCS.Read(GetTime)
    elseif InstanceBoss(entry.kind) then
        -- A boss unit can die in a multi-unit fight that the party wipes.
        -- When the client announces the encounter, wait for its result.
        if entry.encounter or encounter and encounter.kind==entry.kind then return end
        local at=PCS.Read(GetTime)
        local key=EncounterNameKey(entry.kind,entry.name)
        if recent[key] and PCS.Number(at) and at-recent[key]<=20 then
            recent[key]=nil -- tie the earlier native result to this spawn
        else Write(entry.kind,entry.name,source,entry) end
        entry.recorded=at
    end
end

CheckWatched=function(unit,entry,guid,now)
    if not entry or identities[entry.guid]~=entry or entry.recorded then return false end
    guid=guid or GUID(PCS.Read(UnitGUID,unit))
    now=now or PCS.Read(GetTime)
    if not guid then
        return PCS.Read(UnitExists,unit)==true and PCS.Number(now) and PCS.Number(entry.at) and now-entry.at<=identityAge
    end
    if guid~=entry.guid then return false end
    entry.at=now or entry.at
    local dead=Dead(unit)
    if dead==false and not entry.engaged and PCS.Read(UnitIsTapDenied,unit)==false and
        PCS.Read(UnitCanAttack,"player",unit)==true and PCS.Read(UnitAffectingCombat,unit)==true then
        local threat=PCS.Read(UnitThreatSituation,"player",unit)
        local member=unit=="target" and "player" or GroupTarget(unit)
        entry.engaged=PCS.Number(threat) and threat>=0 or
            member and PCS.Read(UnitAffectingCombat,member)==true or nil
    elseif dead==true and entry.engaged and PCS.Read(UnitIsTapDenied,unit)==false then
        RecordKnownNPC(guid,entry,"group-engaged corpse")
    end
    return not entry.recorded and (dead~=true or entry.engaged and not entry.encounter)
end

function PCS.PollLevelMilestoneKills(force)
    if not next(watched) and #pendingRegular==0 then return end
    local now=PCS.Read(GetTime)
    if not force and (not PCS.Number(now) or now<nextCheck) then return end
    if PCS.Number(now) then nextCheck=now+.25 end
    for unit,entry in pairs(watched) do
        if not CheckWatched(unit,entry,nil,now) then watched[unit]=nil end
    end
    if #pendingRegular>0 then
        local write=1
        for i=1,#pendingRegular do
            local item=pendingRegular[i]
            if force or (PCS.Number(now) and now-item.at>=regularKillDelay) then
                local display=item.portrait or PCS.KillPortraitForGUID(item.guid)
                if PCS.RecordLevelMilestone(kind.killNoXP,item.name,item.stamp,display) then
                    PCS.Trace("MILESTONE_KILL",PCS.levelMilestoneTypes[kind.killNoXP].key,item.name,"no-xp kill")
                end
            else
                pendingRegular[write]=item;write=write+1
            end
        end
        for i=#pendingRegular,write,-1 do pendingRegular[i]=nil end
    end
end

function PCS.RecordMilestoneKill(attacker,victim,player)
    if not GUID(attacker) or not GUID(victim) then
        PCS.Trace("MILESTONE_CREDIT_UNAVAILABLE","PARTY_KILL",attacker,victim)
        return
    end
    if victim==player then return end
    if attacker~=player and PCS.Read(UnitGUID,"pet")~=attacker and not GroupAttacker(attacker) then return end
    local entry=Identity(victim)
    if IsCreature(victim) then PCS.KillPortraitForGUID(victim,true) end
    if IsPlayer(victim) then
        local name=entry and entry.name
        if not name and type(GetPlayerInfoByGUID)=="function" then
            local ok,_,_,_,_,_,value=pcall(GetPlayerInfoByGUID,victim)
            if ok then name=PCS.LevelMilestoneName(value) end
        end
        if name and First("pvp:"..victim,2) then Write(kind.pvp,name,"killing blow") end
    elseif entry then RecordKnownNPC(victim,entry,"killing blow")
    elseif IsCreature(victim) then
        QueueRegularKill(victim)
        -- The credit can beat the name or classification update. Only the
        -- exact GUID may consume it, for a short, bounded interval.
        local at=PCS.Read(GetTime)
        if not PCS.Number(at) or pending[victim] then return end
        local old=pendingRing[pendingNext]
        if old and pending[old[1]]==old[2] then pending[old[1]]=nil end
        pending[victim]=at
        pendingRing[pendingNext]={victim,at};pendingNext=pendingNext%64+1
        PCS.Trace("MILESTONE_IDENTITY_PENDING",victim)
    end
end

function PCS.RecordMilestoneXP(name)
    if not PCS.CatalogText(name) or PCS.GroupState()~=true then return end
    name=PCS.LevelMilestoneName((name:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")))
    if not name then return end
    -- A named XP award is personal kill credit even when another group
    -- member lands the blow. Require a matching classified mob sighting.
    local guid,entry=RecentIdentity(name,nil,true)
    RecordKnownNPC(guid,entry,"named XP award")
end

local function LootableCorpse(victim,entry)
    local function Check(unit)
        return unit and PCS.Read(UnitGUID,unit)==victim and PCS.Read(UnitIsTapDenied,unit)~=true and
            (PCS.Read(UnitIsDead,unit)==true or PCS.Read(UnitIsDeadOrGhost,unit)==true)
    end
    if Check(entry.unit) then return true end
    for _,unit in ipairs(nearby) do if Check(unit) then return true end end
    return VisitGroup(function(member,pet) return Check(member.."target") or Check(pet.."target") end)
end

function PCS.RecordMilestoneLoot(slots)
    if type(GetLootSourceInfo)~="function" or not PCS.Number(slots) or slots<1 or slots>100 or PCS.GroupState()~=true then return end
    for _,unit in ipairs(nearby) do ObserveToken(unit) end
    local checked={}
    for slot=1,slots do
        local sources=PCS.CatalogCall(GetLootSourceInfo,slot)
        if sources then for i=1,math.min(sources.n-1,127),2 do
            local victim=GUID(sources[i])
            local quantity=sources[i+1]
            local entry=victim and identities[victim]
            if PCS.Number(quantity) and quantity>0 and entry and entry.kind and not entry.recorded and not checked[victim] then
                checked[victim]=true
                if LootableCorpse(victim,entry) then
                    -- Opening a live mob's pickpocket window is not kill
                    -- credit. For a corpse, the loot source ties it to a GUID.
                    local at=PCS.Read(GetTime)
                    local prior=entry.kind==kind.worldBoss and recent[WorldKey(entry.name)]
                    if prior and PCS.Number(at) and at-prior<300 then entry.recorded=at
                    else RecordKnownNPC(victim,entry,"corpse loot") end
                end
            end
        end end
    end
end

BossKind=function()
    local mode=PCS.ReadTrackedInstance()
    if mode=="party" then return kind.dungeon end
    if mode=="raid" then return kind.raid end
    if mode=="none" then return kind.worldBoss end
end

local function EncounterEvent(_,event,id,name,difficulty,groupSize,success)
    PCS.Trace("MILESTONE_ENCOUNTER",event,id,name,success)
    if not PCS.Number(id) then
        PCS.Trace("MILESTONE_CREDIT_UNAVAILABLE",event,id,name,success)
        return
    end
    local key="boss:"..id
    PCS.ArchiveGameEvent("encounter",nil,nil,event,id,name,difficulty,groupSize,success)
    if event=="ENCOUNTER_START" then
        encounter={id=id,kind=BossKind(),name=PCS.LevelMilestoneName(name)}
        recent[key]=nil
        return
    end
    local start=encounter and encounter.id==id and encounter
    if event=="ENCOUNTER_END" then
        if start then encounter=nil end
        if not PCS.Public(success) or (success~=1 and success~=true) then return end
    end
    local bossKind=start and start.kind or BossKind()
    name=PCS.LevelMilestoneName(name) or start and start.name
    if bossKind and name and First(key,20) then
        CancelPendingRegular(nil,name,PCS.Read(GetTime) or 0)
        if bossKind==kind.worldBoss then RecordWorldBoss(name,nil,event)
        else
            local _,entry=RecentIdentity(name,bossKind)
            local at=PCS.Read(GetTime)
            -- A kill can arrive before the encounter notification. Only
            -- merge an exact classified name in this instance, not two
            -- different bosses that happened to die close together.
            if not entry or not entry.recorded or not PCS.Number(at) or at-entry.recorded>20 then Write(bossKind,name,event,entry) end
            if entry then entry.recorded=at
            else First(EncounterNameKey(bossKind,name),20) end
        end
    end
end

function PCS.InitializeLevelMilestoneEvents()
    local frame=CreateFrame("Frame")
    local function ClearWatch(unit)
        if watched[unit] then
            CheckWatched(unit,watched[unit])
            watched[unit]=nil
        end
    end
    frame:SetScript("OnEvent",function(self,event,unit,...)
        if event=="UNIT_TARGET" then
            if PCS.Public(unit) and type(unit)=="string" and
                (unit:match("^party%d+$") or unit:match("^raid%d+$") or unit:match("^partypet%d+$") or unit:match("^raidpet%d+$")) then
                ObserveToken(unit.."target")
            end
        elseif event=="UNIT_FLAGS" then
            if PCS.Public(unit) and type(unit)=="string" and watched[unit] and not CheckWatched(unit,watched[unit]) then watched[unit]=nil end
        elseif event=="UNIT_NAME_UPDATE" then
            if PCS.Public(unit) and type(unit)=="string" and
                (unit=="target" or unit=="mouseover" or unit=="focus" or unit:match("^nameplate%d+$") or
                    unit:match("^boss%d+$") or GroupTarget(unit)) then ObserveToken(unit) end
        elseif event=="NAME_PLATE_UNIT_REMOVED" then
            if PCS.Public(unit) and type(unit)=="string" then ClearWatch(unit) end
        elseif event=="UPDATE_MOUSEOVER_UNIT" then ObserveToken("mouseover")
        elseif event=="PLAYER_FOCUS_CHANGED" then ObserveToken("focus")
        elseif event=="INSTANCE_ENCOUNTER_ENGAGE_UNIT" then
            for i=1,8 do ObserveToken("boss"..i) end
        elseif event=="GROUP_ROSTER_UPDATE" or event=="PLAYER_ENTERING_WORLD" then
            if event=="PLAYER_ENTERING_WORLD" then
                PCS.ResetKillPortraits()
                encounter,pending,pendingRing,watched=nil,{},{},{}
                pendingRegular,recentXPCommits={},{}
                identities,identityRing,byName={},{},{}
                recent,recentRing={},{}
                identityNext,pendingNext,recentNext,nextCheck=1,1,1,0
                for _,token in ipairs(nearby) do ObserveToken(token) end
                local plates=PCS.Read(C_NamePlate and C_NamePlate.GetNamePlates)
                if type(plates)=="table" then for _,plate in ipairs(plates) do
                    if PCS.Public(plate) and PCS.Read(plate.IsForbidden,plate)==false then
                        local token=plate.namePlateUnitToken
                        if PCS.Public(token) and type(token)=="string" and token:match("^nameplate%d+$") then ObserveToken(token) end
                    end
                end end
            end
            VisitGroup(function(member,pet) ObserveToken(member.."target");ObserveToken(pet.."target") end)
        else EncounterEvent(self,event,unit,...) end
    end)
    for _,event in ipairs({"ENCOUNTER_START","ENCOUNTER_END","BOSS_KILL","UNIT_TARGET","GROUP_ROSTER_UPDATE","PLAYER_ENTERING_WORLD",
        "UNIT_FLAGS","UNIT_NAME_UPDATE","NAME_PLATE_UNIT_REMOVED","UPDATE_MOUSEOVER_UNIT","PLAYER_FOCUS_CHANGED","INSTANCE_ENCOUNTER_ENGAGE_UNIT"}) do
        pcall(frame.RegisterEvent,frame,event)
    end
end
