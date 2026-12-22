local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("PersonalCombatStats") or _AMX
local lastAt,status,started,loading
local fight,lastFightEnd,recovery,cast,channel
local creatures,creatureOrder={},{}
local rolling=setmetatable({},{__mode="k"})
local partyRolling=setmetatable({},{__mode="k"})
local lastScan,lastPower,lastForm,lastPetDead,lastPetExists,lastStealth
local activityProviders={combat="activity",moving="movement",ghost="ghost",afk="afk",grouped="groupState",
    instance="instance",taxi="taxi",stealth="stealth"}
local sampledPools={[1]="rage",[3]="energy",[4]="combo"}
local failedCasts,failedOrder={},{}
local powerBuckets={}
local lastFinisher
local combatStartHealth,combatStartMana
local combatHint
local function Bool(fn,...)
    if type(fn)~="function" then return end
    local ok,value=pcall(fn,...)
    if not ok or not PCS.Public(value) then return end
    if value==true or value==1 then return true end
    if value==false or value==nil or value==0 then return false end
end
local function N(value) return PCS.Number(value) and value>=0 end
local function Now() return PCS.Read(GetTime) end
local function SetSnapshot(key,value)
    PCS.CatalogEach(function(data) data.snap[key]=value end)
end
local stateA,stateB={},{}
local useStateA=true
local playerClass,playerClassChecked=nil,false
local function PlayerClass()
    if not playerClassChecked then
        playerClassChecked=true
        if type(UnitClass)=="function" then
            local ok,_,cls=pcall(UnitClass,"player")
            if ok and PCS.CatalogText(cls) then playerClass=cls end
        end
    end
    return playerClass
end
local function PoolApplicable(kind)
    local cls=PlayerClass()
    if not cls then return true end
    if kind==1 then return cls=="WARRIOR" or cls=="DRUID" end
    if kind==3 or kind==4 then return cls=="ROGUE" or cls=="DRUID" end
    return true
end
local function State()
    local move=Bool(IsPlayerMoving)
    local speed=PCS.Read(GetUnitSpeed,"player")
    if move==nil and N(speed) then move=speed>0 end
    local mounted=Bool(IsMounted)
    local swimming=Bool(IsSwimming)
    local combat=Bool(UnitAffectingCombat,"player");if combat==nil then combat=combatHint end
    local dst=useStateA and stateA or stateB
    useStateA=not useStateA
    dst.combat=combat;dst.moving=move;dst.mounted=mounted;dst.swimming=swimming
    dst.dead=Bool(UnitIsDeadOrGhost,"player");dst.ghost=Bool(UnitIsGhost,"player");dst.afk=Bool(UnitIsAFK,"player")
    dst.grouped=PCS.GroupState();dst.manualPaused=PCS.db.paused;dst.instance=Bool(IsInInstance);dst.taxi=Bool(UnitOnTaxi,"player")
    dst.stealth=Bool(IsStealthed);dst.form=PCS.Read(GetShapeshiftForm);dst.zone=PCS.CatalogZone()
    return dst
end
local function Identity(unit)
    local guid,name,level=PCS.Read(UnitGUID,unit),PCS.Read(UnitName,unit),PCS.Read(UnitLevel,unit)
    if not PCS.CatalogText(guid) or not PCS.CatalogText(name) then return end
    local rank=PCS.CatalogText(PCS.Read(UnitClassification,unit)) or "unknown"
    if not PCS.Number(level) then return end
    if not creatures[guid] then
        creatureOrder[#creatureOrder+1]=guid
        if #creatureOrder>1024 then creatures[table.remove(creatureOrder,1)]=nil end
    end
    local family=PCS.Read(UnitCreatureFamily,unit) or PCS.Read(UnitCreatureType,unit)
    family=PCS.CatalogText(family) or "Unknown"
    local info=creatures[guid]
    if not info or info.name~=name or info.level~=level or info.family~=family or info.rank~=rank then
        info={key=name.." - Level "..(level>0 and PCS.FormatNumber(level) or "??"),name=name,level=level,
            family=family,rank=rank,npc=guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-")}
        creatures[guid]=info
        if info.npc then PCS.ArchiveEvent("npc_seen",nil,tonumber(info.npc),name,level,rank,family) end
    end
    PCS.CatalogEnable("enemyIdentity")
    if (rank=="rare" or rank=="rareelite") and info.npc then
        PCS.CatalogEach(function(data) PCS.CatalogMap(data,"rares",name.." ["..info.npc.."]","seen",1,"set") end)
    end
end
function PCS.CatalogKill(victim)
    if fight then fight.killed[victim]=true end
    PCS.CatalogEnable("kills")
    local info=creatures[victim]
    if info and info.npc then
        PCS.ArchiveEvent("npc_kill",nil,tonumber(info.npc),info.name,info.level,info.rank,info.family)
    end
    PCS.CatalogEach(function(data)
        local streak=(data.v.killStreak or 0)+1
        PCS.CatalogChange(data,"killStreak",streak,"set");PCS.CatalogChange(data,"bestKillStreak",streak,"max")
        if info then
            PCS.CatalogMap(data,"mobs",info.key,"kills",1)
            PCS.CatalogMap(data,"families",info.family,"kills",1)
            if info.rank=="elite" or info.rank=="rareelite" or info.rank=="worldboss" then PCS.CatalogChange(data,"eliteKills",1) end
            if info.rank=="rare" or info.rank=="rareelite" then PCS.CatalogChange(data,"rareKills",1) end
        else data.flags.enemyIdentity="Some confirmed killing blows lacked a readable enemy name/level. Those kills remain in the main total." end
    end)
end

function PCS.CatalogKillVictimName(victim)
    local info=creatures[victim]
    if info then return info.name end
    local unit=PCS.Read(UnitTokenFromGUID,victim)
    if type(unit)=="string" and unit~="" and PCS.Read(UnitGUID,unit)==victim then return PCS.Read(UnitName,unit) end
    if PCS.Read(UnitGUID,"target")==victim then return PCS.Read(UnitName,"target") end
end
local function SingleEnemy(party)
    if not fight or (party and fight.partyDisqualified or not party and fight.disqualified) then return end
    local found,guid
    for id,info in pairs(fight.enemies) do if found then return end;found,guid=info,id end
    return found,guid
end
function PCS.CatalogPartyKill(attacker,victim)
    if not fight or not PCS.PartyTracking() or not PCS.CatalogText(attacker) or not PCS.CatalogText(victim) then return end
    local own=PCS.Read(UnitGUID,"player")
    local member=PCS.CatalogText(own) and attacker==own
    for _,prefix in ipairs({"party","raid"}) do
        for i=1,(prefix=="party" and 4 or 40) do
            if member then break end
            local guid=PCS.Read(UnitGUID,prefix..i)
            if PCS.CatalogText(guid) and attacker==guid then member=true;break end
        end
    end
    if member then fight.partyKilled[victim]=true end
end
function PCS.CatalogDeath()
    local enemy=SingleEnemy()
    local partyEnemy=SingleEnemy(true)
    PCS.CatalogEach(function(data)
        if partyEnemy then PCS.CatalogMap(data,"partyMobs",partyEnemy.key,"deaths",1) end
        if enemy then
            data.enabled.enemyFight=true
            data.flags.enemyFight="Enemy-specific fight metrics are estimates from solo fights with one observed eligible enemy; unseen participants cannot be excluded."
            PCS.CatalogMap(data,"mobs",enemy.key,"deaths",1)
        end
        local online=data.v.online or 0
        if data.v.lastDeathOnline then
            PCS.CatalogChange(data,"deathGaps",online-data.v.lastDeathOnline)
            PCS.CatalogChange(data,"deathGapCount",1)
        end
        PCS.CatalogChange(data,"longestSurvival",online-(data.v.survivalStart or 0),"max")
        data.v.lastDeathOnline=online;data.v.survivalStart=online;data.v.killStreak=0
        if data.snap.readyHealthPotion==true then PCS.CatalogChange(data,"potionDeaths",1) end
    end)
end
function PCS.CatalogOutgoing(sample,context,party,observedAt)
    if not sample then return end
    local at=observedAt or Now();if not PCS.Number(at) then return end
    PCS.ArchiveEvent("outgoing",context,sample.landed,not sample.amountRestricted and sample.amount or nil,
        sample.known,sample.crit,sample.school,sample.bucket,sample.miss,not not party,
        context and context.creatureID,context and context.creatureName,sample.amountRestricted)
    if fight and context and PCS.CatalogText(context.targetGUID) and creatures[context.targetGUID] then fight.enemies[context.targetGUID]=creatures[context.targetGUID] end
    PCS.CatalogEach(function(data)
        local prefix=party and "party." or ""
        local function Get(key) return data.v[prefix..key] end
        local function Set(key,value) data.v[prefix..key]=value end
        local function Add(key,amount,mode) PCS.CatalogChange(data,prefix..key,amount,mode) end
        if sample.landed then
            Set("hitStreak",(Get("hitStreak") or 0)+1);Set("missStreak",0)
            Add("bestHitStreak",Get("hitStreak"),"max")
        else
            Set("missStreak",(Get("missStreak") or 0)+1);Set("hitStreak",0)
            Add("bestMissStreak",Get("missStreak"),"max")
        end
        if sample.known then
            if sample.crit then
                Set("critStreak",(Get("critStreak") or 0)+1);Set("critDrought",0)
                Add("bestCritStreak",Get("critStreak"),"max")
            else Set("critStreak",0);Set("critDrought",(Get("critDrought") or 0)+1) end
            Add("criticalDrought",Get("critDrought") or 0,"max")
        elseif sample.amount>0 or sample.amountRestricted then Set("critStreak",0);Set("critDrought",0) end
        if sample.amountRestricted then
            data.flags[party and "partyOutgoingAmount" or "outgoingAmount"]="Individual damage amounts were hidden. Damage breakdowns, averages and peaks cannot be reconstructed from native totals."
        end
        if not sample.landed or sample.amount<=0 then return end
        Add("largest",sample.amount,"max");Add("smallest",sample.amount,"min")
        if sample.bucket then
            Add(sample.bucket.."Damage",sample.amount)
            Add(sample.bucket.."Hits",1)
        end
        if sample.known then
            local key=sample.crit and "critical" or "normal"
            Add(key.."Damage",sample.amount);Add(key.."Hits",1)
        end
        local school=sample.school
        if PCS.Number(school) and school>=1 and school<=127 then
            local single=school==1 or school==2 or school==4 or school==8 or school==16 or school==32 or school==64
            Add(single and "school"..school or "schoolMixed",sample.amount)
        else data.flags[party and "partyOutgoing" or "outgoing"]="Some delivered damage events had no readable school. School breakdowns are incomplete." end
        local windows=party and partyRolling or rolling
        local events=windows[data] or {};windows[data]=events
        events[#events+1]={at=at,amount=sample.amount}
        while events[1] and at-events[1].at>30 do table.remove(events,1) end
        local sum5,sum30=0,0
        for _,event in ipairs(events) do
            sum30=sum30+event.amount
            if at-event.at<=5 then sum5=sum5+event.amount end
        end
        Add("bestDamage5",sum5,"max");Add("bestDamage30",sum30,"max")
    end,context)
end
function PCS.CatalogIncoming(event,flags,amount,school)
    if not PCS.Public(event) or type(event)~="string" then PCS.CatalogFlag("incoming","Some incoming events were restricted.");return end
    local sample,why=PCS.Normalize(event,flags,amount,school)
    if not sample then if why then PCS.CatalogFlag("incoming","Some incoming amounts or outcomes were unreadable.") end;return end
    PCS.ArchiveEvent("incoming",nil,event,flags,amount,school,sample.landed,sample.amountRestricted)
    if sample.amountRestricted then PCS.CatalogFlag("incoming","Some incoming damage amounts were hidden; amount-based detail is incomplete.") end
    PCS.CatalogAdd("incomingAttempts",1)
    if event=="DODGE" or event=="PARRY" or event=="BLOCK" then
        PCS.CatalogAdd(event=="DODGE" and "incomingDodges" or event=="PARRY" and "incomingParries" or "incomingBlocks",1)
    elseif event=="WOUND" and PCS.Public(flags) and (flags=="BLOCK" or flags=="BLOCK_REDUCED") then PCS.CatalogAdd("incomingBlocks",1) end
    if sample.landed and sample.amount>0 then
        PCS.CatalogAdd("incomingDamage",sample.amount);PCS.CatalogAdd("incomingHits",1)
        PCS.CatalogAdd("largestIncoming",sample.amount,"max")
        if sample.known then PCS.CatalogAdd("incomingKnown",1);if sample.crit then PCS.CatalogAdd("incomingCrits",1) end end
    end
end
local function ResourceSpend(kind,amount,source)
    if not PCS.Number(amount) or amount<=0 then return end
    local at=Now();if not at then return end
    local context=PCS.HistoryContext()
    local bucket=powerBuckets[kind]
    if not bucket or at-bucket.at>1 or bucket.context.session~=context.session or bucket.context.level~=context.level then
        bucket={at=at,cost=0,pool=0,credited=0,context=context};powerBuckets[kind]=bucket
    end
    bucket[source]=bucket[source]+amount
    local desired=math.max(bucket.cost,bucket.pool)
    local field=kind==1 and "rageSpent" or "energySpent"
    if desired>bucket.credited then PCS.CatalogAdd(field,desired-bucket.credited,nil,bucket.context);bucket.credited=desired end
end
local function ResourceCosts(spell)
    local costs=PCS.Read(C_Spell and C_Spell.GetSpellPowerCost,spell)
    if not PCS.CatalogPublicTable(costs) then return end
    for _,info in ipairs(costs) do
        if PCS.CatalogPublicTable(info) and PCS.Number(info.type) and (info.type==1 or info.type==3) and PCS.Number(info.cost) and info.cost>=0 then
            local applies=PCS.Public(info.requiredAuraID) and (info.requiredAuraID==nil or info.requiredAuraID==0)
            if not applies and PCS.Number(info.requiredAuraID) and PCS.Public(info.hasRequiredAura) then applies=info.hasRequiredAura==true end
            if applies then PCS.CatalogEnable(info.type==1 and "rage" or "energy");ResourceSpend(info.type,info.cost,"cost") end
        end
    end
end
function PCS.CatalogFinisher() lastFinisher=Now() end
function PCS.CatalogCast(spell,castID)
    PCS.CatalogEnable("casts")
    if not PCS.Number(spell) or spell<=0 then PCS.CatalogFlag("casts","Some successful casts had unreadable spell identities. The main Spells Cast total still includes them.");return end
    local name=PCS.Read(C_Spell and C_Spell.GetSpellName,spell) or PCS.Read(GetSpellInfo,spell)
    name=PCS.CatalogText(name) or "Spell "..PCS.FormatNumber(spell)
    PCS.CatalogEach(function(data) PCS.CatalogMap(data,"spells",name.." ["..spell.."]","casts",1) end)
    if spell==8690 then PCS.CatalogAdd("hearthstones",1) end
    if spell==7620 then PCS.CatalogAdd("fishingAttempts",1) end
    local info=PCS.Read(C_Spell and C_Spell.GetSpellInfo,spell)
    if PCS.CatalogPublicTable(info) and PCS.Number(info.castTime) then
        -- A readable base cooldown identifies a long-cooldown activation,
        -- but configured cooldown IDs can also be selected in Settings.
    end
    local cooldown=PCS.Read(GetSpellBaseCooldown,spell)
    if PCS.db.majorCooldownSpells and PCS.db.majorCooldownSpells[tostring(spell)] or PCS.Number(cooldown) and cooldown>=60000 then
        PCS.CatalogEach(function(data) PCS.CatalogMap(data,"cooldowns",name.." ["..spell.."]","casts",1) end)
    end
    ResourceCosts(spell)
    if PCS.CatalogCraftSucceeded then PCS.CatalogCraftSucceeded(spell,castID) end
    if PCS.CatalogClassCast then PCS.CatalogClassCast(spell,name) end
    if PCS.CatalogConsumableCast then PCS.CatalogConsumableCast(spell,name) end
    if PCS.CatalogGatherCast then PCS.CatalogGatherCast(spell,name) end
end
function PCS.CatalogMovement(distance,dz,elapsed,last,current)
    if not N(distance) or not N(elapsed) or elapsed<=0 then return end
    local mounted,swimming,ghost=Bool(IsMounted),Bool(IsSwimming),Bool(UnitIsGhost,"player")
    local mode=swimming==true and "distanceSwimming" or mounted==true and "distanceMounted" or
        mounted==false and swimming==false and "distanceFoot" or "distanceUnknown"
    local zone=PCS.CatalogZone()
    PCS.CatalogEach(function(data)
        PCS.CatalogChange(data,mode,distance)
        PCS.CatalogChange(data,"acceptedDistance",distance)
        PCS.CatalogChange(data,"acceptedMoveTime",elapsed)
        if current and current.kind=="speed" then PCS.CatalogChange(data,"estimatedDistance",distance) end
        if ghost==true then PCS.CatalogChange(data,"distanceGhost",distance) end
        if PCS.Number(dz) and dz>0 then PCS.CatalogChange(data,"elevationUp",dz);data.snap.dropDistance=0
        elseif PCS.Number(dz) and dz<0 then
            PCS.CatalogChange(data,"elevationDown",-dz);data.snap.dropDistance=(data.snap.dropDistance or 0)-dz
            PCS.CatalogChange(data,"largestDrop",data.snap.dropDistance,"max")
        else data.snap.dropDistance=0 end
        if mode=="distanceUnknown" then
            data.flags.mounted="Some movement modes were unreadable; those samples are retained under Unknown Movement Mode."
            data.flags.swimming=data.flags.mounted
        end
        local speed=distance/elapsed
        -- Require two accepted intervals for a sustained-speed record.
        if data.snap.priorSpeed then PCS.CatalogChange(data,"highestSpeed",math.min(speed,data.snap.priorSpeed),"max") end
        data.snap.priorSpeed=speed
    end)
end
local function Pool(kind)
    local current,maximum=PCS.Read(UnitPower,"player",kind),PCS.Read(UnitPowerMax,"player",kind)
    if kind==4 and (not N(current) or not N(maximum) or maximum<=0) and type(GetComboPoints)=="function" then
        current=PCS.Read(GetComboPoints,"player","target")
        local configured=PCS.Read(UnitPowerMax,"player",4)
        maximum=N(configured) and configured>0 and configured or PCS.Number(MAX_COMBO_POINTS) and MAX_COMBO_POINTS or 5
    end
    if N(current) and N(maximum) and maximum>0 and current<=maximum then return current,maximum end
end
local tickHpVal,tickHpPct,tickHpDt,tickManaVal,tickManaMax,tickManaDt=0,0,0,0,0,0
local function ApplyHealthTick(data)
    if tickHpVal>0 then PCS.CatalogChange(data,"lowestSurvived",tickHpPct,"min") end
    if tickHpPct<25 and tickHpVal>0 then PCS.CatalogChange(data,"lowHealthTime",tickHpDt) end
    if tickHpPct<10 and tickHpVal>0 and not data.snap.lowHealth then PCS.CatalogChange(data,"closeCalls",1) end
    data.snap.lowHealth=tickHpVal>0 and tickHpPct<10
    data.snap.healthPercent=tickHpPct
end
local function ApplyManaTick(data)
    if tickManaVal/tickManaMax<0.2 then PCS.CatalogChange(data,"lowManaTime",tickManaDt) end
    if tickManaVal==0 and data.snap.manaNonzero then PCS.CatalogChange(data,"outOfMana",1) end
    data.snap.manaNonzero=tickManaVal>0;data.snap.manaPercent=tickManaVal/tickManaMax*100
end
local function PowerTick(dt)
    local value,max=PCS.Read(UnitHealth,"player"),PCS.Read(UnitHealthMax,"player")
    if N(value) and N(max) and max>0 and value<=max then
        PCS.CatalogEnable("health")
        tickHpVal,tickHpPct,tickHpDt=value,value/max*100,dt
        PCS.CatalogEach(ApplyHealthTick)
    end
    local mana,manaMax=Pool(0)
    if mana then
        PCS.CatalogEnable("mana")
        tickManaVal,tickManaMax,tickManaDt=mana,manaMax,dt
        PCS.CatalogEach(ApplyManaTick)
    end
    local powerType=PCS.Read(UnitPowerType,"player")
    if PCS.Number(powerType) then
        local power,maximum
        if powerType==0 then power,maximum=mana,manaMax
        else power,maximum=Pool(powerType) end
        if power then PCS.CatalogEnable("power");if power==maximum and dt>0 then PCS.CatalogAdd("resourceCappedTime",dt) end end
    end
    for kind,key in pairs(sampledPools) do
        if PoolApplicable(kind) then
            local current,maximum=Pool(kind)
            if current then
                PCS.CatalogEnable(key)
                local previous=lastPower and lastPower[kind]
                local target=kind==4 and PCS.Read(UnitGUID,"target") or nil
                if kind==4 and previous and previous.target and target and previous.target~=target then
                    PCS.CatalogFlag("combo","A target transition rebased combo-point accounting. Lost or restored target points were not treated as generated points or finishers.")
                elseif previous and (previous.max==maximum or kind==4) then
                    local delta=current-previous.value
                    if delta~=0 then
                        if delta<0 and kind~=4 then ResourceSpend(kind,-delta,"pool")
                        elseif kind==4 and delta<0 then
                            local at=Now()
                            if lastFinisher and at and at-lastFinisher<=1 then PCS.CatalogAdd("comboSpent",-delta)
                            else PCS.CatalogAdd("comboLost",-delta) end
                        else PCS.CatalogAdd(key=="combo" and "comboGenerated" or key=="rage" and "rageGenerated" or "energyRestored",delta) end
                        if kind~=4 then PCS.CatalogFlag(key,"Uses readable cast costs merged with sampled pool losses. Restored/generated values are observed net gains; changes between samples can be missed.") end
                    end
                end
                lastPower=lastPower or {}
                local slot=lastPower[kind]
                if not slot then slot={};lastPower[kind]=slot end
                slot.value,slot.max,slot.target=current,maximum,target
            elseif lastPower then lastPower[kind]=nil end
        end
    end
end
local function FightChanged(previous,current,at)
    if previous==false and current==true then
        fight={at=at,scopeStarts=setmetatable({},{__mode="k"}),enemies={},killed={},partyKilled={},
            disqualified=PCS.GroupState()~=false or PCS.Read(UnitExists,"pet")~=false,
            partyDisqualified=PCS.GroupState()~=true or PCS.db.paused}
        PCS.CatalogEach(function(data,owner)
            fight.scopeStarts[data]={online=data.v.online or 0,damageTaken=owner.totals.damageTaken,mana=owner.totals.manaSpent,casts=owner.spellsCast,partyComplete=true}
            if data.v.lastFightEnd then
                PCS.CatalogChange(data,"fightGaps",(data.v.online or 0)-data.v.lastFightEnd)
                PCS.CatalogChange(data,"fightGapCount",1)
            end
        end)
    elseif previous==true and current==false then
        if fight then
            local enemy,guid=SingleEnemy()
            if not guid or not fight.killed[guid] then enemy=nil end
            local partyEnemy,partyGUID=SingleEnemy(true)
            if not partyGUID or not fight.partyKilled[partyGUID] then partyEnemy=nil end
            PCS.CatalogEach(function(data,owner)
                local first=fight.scopeStarts[data]
                if first then
                    local duration=math.max(0,(data.v.online or 0)-first.online)
                    PCS.CatalogChange(data,"fightsCompleted",1);PCS.CatalogChange(data,"fightDuration",duration)
                    PCS.CatalogChange(data,"shortestFight",duration,"min");PCS.CatalogChange(data,"longestFight",duration,"max")
                    PCS.CatalogChange(data,"fightDamageTaken",math.max(0,owner.totals.damageTaken-first.damageTaken))
                    PCS.CatalogChange(data,"fightMana",math.max(0,owner.totals.manaSpent-first.mana))
                    PCS.CatalogChange(data,"fightCasts",math.max(0,owner.spellsCast-first.casts))
                    if enemy then
                        data.enabled.enemyFight=true
                        data.flags.enemyFight="Enemy-specific fight metrics are estimates from solo fights with one observed eligible enemy; unseen participants cannot be excluded."
                        PCS.CatalogMap(data,"mobs",enemy.key,"fights",1)
                        PCS.CatalogMap(data,"mobs",enemy.key,"fightTime",duration)
                        PCS.CatalogMap(data,"mobs",enemy.key,"damageTaken",math.max(0,owner.totals.damageTaken-first.damageTaken))
                        PCS.CatalogMap(data,"mobs",enemy.key,"manaSpent",math.max(0,owner.totals.manaSpent-first.mana))
                    end
                    if partyEnemy and first.partyComplete then
                        PCS.CatalogMap(data,"partyMobs",partyEnemy.key,"fights",1)
                        PCS.CatalogMap(data,"partyMobs",partyEnemy.key,"fightTime",duration)
                        PCS.CatalogMap(data,"partyMobs",partyEnemy.key,"damageTaken",math.max(0,owner.totals.damageTaken-first.damageTaken))
                        PCS.CatalogMap(data,"partyMobs",partyEnemy.key,"manaSpent",math.max(0,owner.totals.manaSpent-first.mana))
                    end
                    if PCS.Number(data.snap.healthPercent) then PCS.CatalogChange(data,"endHealth",data.snap.healthPercent);PCS.CatalogChange(data,"endHealthSamples",1) end
                    if PCS.Number(data.snap.manaPercent) then PCS.CatalogChange(data,"endMana",data.snap.manaPercent);PCS.CatalogChange(data,"endManaSamples",1) end
                else data.flags.activity="A fight began before this period's start; its full duration is not assigned to this period." end
                data.v.lastFightEnd=data.v.online or 0
            end)
        end
        fight=nil;lastFightEnd=at
    end
end
function PCS.CatalogResetRuntime()
    if fight then
        fight.scopeStarts[PCS.db.catalog]={online=0,damageTaken=0,mana=0,casts=0}
        if not fight.partyDisqualified then PCS.db.catalog.flags.partyEnemy="A group fight crossed this live reset; its complete per-enemy time and costs are not assigned to the new period." end
    end
    if recovery then recovery.starts[PCS.db.catalog]=0;PCS.db.catalog.flags.recovery="Recovery began before this live period. Durations include only the observed segment in this period." end
    lastPower=nil;powerBuckets={}
end
function PCS.CatalogLevelRuntime(scope)
    if recovery then recovery.starts[scope.catalog]=0 end
    if fight then
        fight.scopeStarts[scope.catalog]={online=0,damageTaken=scope.totals.damageTaken,mana=scope.totals.manaSpent,casts=scope.spellsCast}
        if not fight.partyDisqualified then scope.catalog.flags.partyEnemy="A group fight crossed this level boundary; its complete per-enemy time and costs are not assigned to the new level." end
    end
end
local pollDt,pollPrev,pollLevel,pollXpRem=0,nil,nil,nil
local function ApplyPollActivity(data)
    local dt,previous=pollDt,pollPrev
    PCS.CatalogChange(data,"online",dt)
    PCS.CatalogChange(data,"longestSession",(data.v.online or 0)-(data.v.loginStart or 0),"max")
    if dt>10 then data.flags.activity="A long sampling interval required activity to be inferred from its last observed state." end
    if not loading then
        if previous.combat==true then PCS.CatalogChange(data,"combatTime",dt)
        elseif previous.combat==false then PCS.CatalogChange(data,"outOfCombatTime",dt) end
        if previous.moving==true then PCS.CatalogChange(data,"movingTime",dt)
        elseif previous.moving==false then PCS.CatalogChange(data,"stationaryTime",dt) end
        if previous.afk==true then PCS.CatalogChange(data,"afkTime",dt) end
        if previous.dead==true then PCS.CatalogChange(data,"deadTime",dt) end
        if previous.ghost==true then PCS.CatalogChange(data,"ghostTime",dt) end
        if previous.grouped==true then
            PCS.CatalogChange(data,"groupTime",dt)
            if not previous.manualPaused and previous.combat==true then PCS.CatalogChange(data,"party.combatTime",dt) end
        elseif previous.grouped==false then PCS.CatalogChange(data,"soloTime",dt) end
        if previous.instance==true then PCS.CatalogChange(data,"instanceTime",dt) end
        if previous.taxi==true then PCS.CatalogChange(data,"flightTime",dt) end
        if previous.stealth==true then PCS.CatalogChange(data,"stealthTime",dt) end
        if previous.zone then PCS.CatalogMap(data,"zones",previous.zone,"online",dt) end
        if PCS.Number(previous.form) then PCS.CatalogMap(data,"forms",previous.form==0 and "Humanoid" or "Form "..previous.form,"online",dt) end
    end
    if previous.dead==false then PCS.CatalogChange(data,"longestSurvival",(data.v.online or 0)-(data.v.survivalStart or 0),"max") end
end
local function ApplyPollLevelXP(data)
    data.snap.level=pollLevel
    data.snap.xpRemaining=pollXpRem
end
function PCS.PollCatalog(force)
    if not started or not PCS.db.catalog then return end
    local at=Now();if not PCS.Number(at) then return end
    if not force and lastAt and at==lastAt and status then return end
    local online=PCS.Read(IsLoggedIn)
    if online==false then lastAt=at;return end
    local current=State()
    for field,provider in pairs(activityProviders) do
        if current[field]==nil then PCS.CatalogFlag(provider,"Some activity intervals had an unreadable state and could not be assigned reliably.") end
    end
    if fight and (current.grouped~=false or PCS.Read(UnitExists,"pet")~=false) then fight.disqualified=true end
    if fight and (current.grouped~=true or current.manualPaused) then fight.partyDisqualified=true end
    local dt=lastAt and math.max(0,at-lastAt) or 0
    if lastAt and at<lastAt then PCS.CatalogFlag("activity","The monotonic clock moved backwards; that interval was rebased.") end
    lastAt=at
    local previous=status or current
    pollDt,pollPrev=dt,previous
    PCS.CatalogEach(ApplyPollActivity)
    if not loading then
        PowerTick(dt)
        local level,xp,maximum=PCS.Read(UnitLevel,"player"),PCS.Read(UnitXP,"player"),PCS.Read(UnitXPMax,"player")
        pollLevel=PCS.Number(level) and level or nil
        pollXpRem=PCS.Number(xp) and PCS.Number(maximum) and maximum>=xp and maximum-xp or nil
        PCS.CatalogEach(ApplyPollLevelXP)
        if previous.combat~=current.combat then FightChanged(previous.combat,current.combat,at) end
        if previous.taxi==false and current.taxi==true then PCS.CatalogAdd("flightsTaken",1) end
        if PCS.Number(current.form) and PCS.Number(previous.form) and current.form~=previous.form then
            PCS.CatalogAdd("formChanges",1);PCS.CatalogAdd("stanceChanges",1)
        end
        if cast and dt>0 then PCS.CatalogAdd("castingTime",dt);if cast.trade then PCS.CatalogAdd("craftingTime",dt) end end
        if channel and dt>0 then PCS.CatalogAdd("channelingTime",dt) end
        local eating=PCS.ConsumableBuff and PCS.ConsumableBuff("health")
        local drinking=PCS.ConsumableBuff and PCS.ConsumableBuff("mana")
        if recovery and dt>0 then
            if recovery.eating then PCS.CatalogAdd("eatingTime",dt) end
            if recovery.drinking then PCS.CatalogAdd("drinkingTime",dt) end
        end
        if eating or drinking then
            PCS.CatalogEnable("recovery")
            if not recovery then
                recovery={at=at,starts=setmetatable({},{__mode="k"})}
                PCS.CatalogEach(function(data) recovery.starts[data]=data.v.online or 0 end)
            end
            recovery.eating,recovery.drinking=eating,drinking
        elseif recovery then
            PCS.CatalogEach(function(data)
                local first=recovery.starts[data]
                if first then
                    local duration=math.max(0,(data.v.online or 0)-first)
                    PCS.CatalogChange(data,"recoveryDuration",duration);PCS.CatalogChange(data,"recoveryUses",1)
                    if lastFightEnd and recovery.at>=lastFightEnd then PCS.CatalogChange(data,"recoveryTime",duration);PCS.CatalogChange(data,"recoveryCount",1) end
                end
            end)
            recovery=nil
        end
        if PCS.CatalogPollWorld then PCS.CatalogPollWorld(at,dt) end
        if PCS.CatalogViewTick then PCS.CatalogViewTick() end
        if PCS.CatalogExtraTick then PCS.CatalogExtraTick(dt) end
        if not lastScan or at-lastScan>=0.5 then
            lastScan=at;Identity("target")
            for unit,binding in pairs(PCS.bindings) do if binding.active then Identity(unit) end end
        end
    end
    status=current
end
local boundaryEvents={
    PLAYER_LOGIN=true,PLAYER_LOGOUT=true,PLAYER_ENTERING_WORLD=true,PLAYER_LEAVING_WORLD=true,
    LOADING_SCREEN_ENABLED=true,LOADING_SCREEN_DISABLED=true,PLAYER_REGEN_DISABLED=true,PLAYER_REGEN_ENABLED=true,
    UNIT_SPELLCAST_START=true,UNIT_SPELLCAST_STOP=true,UNIT_SPELLCAST_CHANNEL_START=true,UNIT_SPELLCAST_CHANNEL_STOP=true,
    UNIT_SPELLCAST_FAILED=true,UNIT_SPELLCAST_INTERRUPTED=true,UPDATE_SHAPESHIFT_FORM=true,GROUP_ROSTER_UPDATE=true,
    PLAYER_DEAD=true,PLAYER_ALIVE=true,PLAYER_UNGHOST=true,
}
function PCS.CatalogCollectorEvent(event,unit,...)
    -- City nameplate churn and global item-cache traffic do not describe
    -- player activity boundaries. Still process the specific data immediately;
    -- normal polls and player events keep their existing sampling cadence.
    if event=="NAME_PLATE_UNIT_ADDED" then
        Identity(unit)
        return
    end
    if event=="UNIT_AURA" then
        if PCS.Public(unit) and (unit=="player" or unit=="target") and PCS.MarkCatalogAurasDirty then
            PCS.MarkCatalogAurasDirty(unit)
        end
        return
    end
    if event=="UNIT_POWER_UPDATE" or event=="UNIT_POWER_FREQUENT" then
        if started and PCS.db.catalog and not loading then PowerTick(0) end
        return
    end
    if boundaryEvents[event] then PCS.PollCatalog(true) end
    if event=="PLAYER_REGEN_DISABLED" or event=="PLAYER_REGEN_ENABLED" then
        combatHint=event=="PLAYER_REGEN_DISABLED";PCS.PollCatalog(true)
    end
    if event=="UNIT_SPELLCAST_INTERRUPTED" and PCS.Public(unit) then
        local castID,spell,actor=...
        local own=PCS.Read(UnitGUID,"player")
        if PCS.CatalogText(actor) and PCS.CatalogText(own) then
            local token=PCS.CatalogText(castID) and "interrupt:"..castID
            if not token or not failedCasts[token] then
                if token then failedCasts[token]=true;failedOrder[#failedOrder+1]=token end
                if unit=="player" then
                    if actor==own then PCS.CatalogEnable("cancelReason");PCS.CatalogAdd("castsCanceled",1)
                    elseif actor:lower():gsub("^0x",""):gsub("[0%-]","")~="" then PCS.CatalogEnable("interruptReason");PCS.CatalogAdd("castsInterrupted",1) end
                elseif actor==own then PCS.CatalogEnable("confirmedInterrupts");PCS.CatalogAdd("confirmedInterrupts",1) end
            end
        elseif unit=="player" then
            PCS.CatalogFlag("cancelReason","Some interrupted casts had no readable interrupter identity; cancellation attribution is incomplete.")
            PCS.CatalogFlag("interruptReason","Some interrupted casts had no readable interrupter identity; enemy interruption attribution is incomplete.")
        end
    end
    if event=="PLAYER_LEAVING_WORLD" or event=="LOADING_SCREEN_ENABLED" then loading=true;lastPower=nil;cast=nil;channel=nil
    elseif event=="PLAYER_ENTERING_WORLD" or event=="LOADING_SCREEN_DISABLED" then
        loading=false;lastPower=nil;status=State()
        if PCS.MarkCatalogAurasDirty then PCS.MarkCatalogAurasDirty() end
    elseif event=="PLAYER_LOGOUT" then started=false
    elseif event=="PLAYER_LOGIN" then started=true;lastAt=Now()
    elseif event=="PLAYER_TARGET_CHANGED" then
        Identity("target")
        if PCS.MarkCatalogAurasDirty then PCS.MarkCatalogAurasDirty("target") end
    elseif event=="UNIT_SPELLCAST_START" and PCS.Public(unit) and unit=="player" then
        local info=PCS.CatalogCall(UnitCastingInfo,"player")
        cast={trade=info and PCS.Public(info[6]) and info[6]==true}
    elseif event=="UNIT_SPELLCAST_STOP" and PCS.Public(unit) and unit=="player" then cast=nil
    elseif event=="UNIT_SPELLCAST_CHANNEL_START" and PCS.Public(unit) and unit=="player" then channel=true
    elseif event=="UNIT_SPELLCAST_CHANNEL_STOP" and PCS.Public(unit) and unit=="player" then channel=nil
    elseif (event=="UNIT_SPELLCAST_FAILED" or event=="UNIT_SPELLCAST_INTERRUPTED") and PCS.Public(unit) and unit=="player" then
        if event=="UNIT_SPELLCAST_FAILED" then
            local id=...
            if PCS.CatalogText(id) then
                if not failedCasts[id] then failedCasts[id]=true;failedOrder[#failedOrder+1]=id;PCS.CatalogAdd("castsFailed",1) end
            else PCS.CatalogAdd("castsFailed",1) end
        end
        while #failedOrder>1024 do failedCasts[table.remove(failedOrder,1)]=nil end
        cast=nil;channel=nil
    end
    if PCS.CatalogWorldEvent then PCS.CatalogWorldEvent(event,unit,...) end
end
function PCS.InitializeCatalogCollectors()
    PCS.CatalogInitialize();started=PCS.Read(IsLoggedIn)~=false;lastAt=Now();status=State()
    PCS.InitializeParty()
    PCS.CatalogEach(function(data) data.v.loginStart=data.v.online or 0 end)
    local frame=CreateFrame("Frame");PCS.catalogFrame=frame
    frame:SetScript("OnEvent",function(_,event,...) PCS.CatalogCollectorEvent(event,...);PCS.FeedCommit() end)
    for _,event in ipairs({"PLAYER_LOGIN","PLAYER_LOGOUT","PLAYER_ENTERING_WORLD","PLAYER_LEAVING_WORLD","LOADING_SCREEN_ENABLED","LOADING_SCREEN_DISABLED",
        "PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED","PLAYER_TARGET_CHANGED","NAME_PLATE_UNIT_ADDED","UNIT_SPELLCAST_START","UNIT_SPELLCAST_STOP",
        "UNIT_SPELLCAST_CHANNEL_START","UNIT_SPELLCAST_CHANNEL_STOP","UNIT_SPELLCAST_FAILED","UNIT_SPELLCAST_INTERRUPTED","UPDATE_SHAPESHIFT_FORM",
        "GROUP_ROSTER_UPDATE","PLAYER_DEAD","PLAYER_ALIVE","PLAYER_UNGHOST","UNIT_POWER_UPDATE","UNIT_POWER_FREQUENT","UNIT_AURA"}) do
        if event:match("^UNIT_") and event~="UNIT_SPELLCAST_INTERRUPTED" and event~="UNIT_AURA" then pcall(frame.RegisterUnitEvent,frame,event,"player")
        else pcall(frame.RegisterEvent,frame,event) end
    end
    for source,api in pairs({movement=IsPlayerMoving,mounted=IsMounted,swimming=IsSwimming,ghost=UnitIsGhost,afk=UnitIsAFK,
        groupState=IsInGroup,instance=IsInInstance,zone=GetRealZoneText,taxi=UnitOnTaxi,stealth=IsStealthed,forms=GetShapeshiftForm,casting=UnitCastingInfo}) do
        if type(api)=="function" then PCS.CatalogEnable(source) end
    end
    if PCS.InitializeCatalogWorld then PCS.InitializeCatalogWorld(frame) end
    PCS.PollCatalog()
end
