local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("PersonalCombatStats") or _AMX
local mana, maximum, spent, restored, lastGain, idleRegen,roomKnown
local sent, seen, seenOrder = {}, {}, {}
local window = 0.5
local pendingCosts,channel = {},nil
PCS.resourceCoverage = {poolReads=0,poolGaps=0,costs=0,energizes=0,costGaps=0}

local function SpentGap(reason,context,at)
    if not context or not PCS.history or context.session==PCS.history.liveID then
        PCS.MarkRowGap("manaSpent",reason,at,true,true)
    end
    PCS.HistoryGap("manaSpent",{hard=reason,spans={}},context)
end

local function FlushCosts(reason)
    for _,entry in ipairs(pendingCosts) do SpentGap(reason,entry.history,entry.at) end
    pendingCosts={}
end

function PCS.PrepareManaArchive()
    FlushCosts("A reset or logout occurred before an unknown mana cost could be checked against the pool.")
end

function PCS.PlayerAlive()
    if PCS.life.dead then return false end
    if type(UnitIsDeadOrGhost)=="function" then
        local ok, dead = pcall(UnitIsDeadOrGhost,"player")
        if ok and PCS.Public(dead) and (dead==nil or dead==false or dead==0) then return true end
        if ok and PCS.Public(dead) and dead then return false end
    end
    local health = PCS.Read(UnitHealth,"player")
    return PCS.Number(health) and health>0
end

local function Bucket(current)
    local context=PCS.HistoryContext()
    if not current or GetTime()-current.at>window or context and current.history and
        (context.level~=current.history.level or context.session~=current.history.session) then
        current={at=GetTime(),pool=0,cost=0,unit=0,text=0,drink=0,effects={},credited=0,history=context}
    else current.at=GetTime() end
    return current
end

local function Credit(key,bucket,value)
    if not PCS.Number(value) then return end
    if value>bucket.credited then
        PCS.db.totals[key]=PCS.db.totals[key]+value-bucket.credited
        PCS.HistoryTotal(key,value-bucket.credited,bucket.history)
        PCS.Trace("RESOURCE",key,value-bucket.credited)
        bucket.credited=value
    end
end

local function Spend(amount,source)
    if not PCS.Number(amount) or amount<=0 then return end
    PCS.NoteManaRegenSpend(amount,source)
    spent=Bucket(spent); spent[source]=spent[source]+amount
    Credit("manaSpent",spent,math.max(spent.pool,spent.cost))
end

local function UpdateRestored()
    if not restored then return end
    local events=math.max(restored.unit,restored.text)
    -- Public pool room limits reported effects when overheal/overfill data
    -- is not separately supplied. Hidden pools never undergo addon math.
    if roomKnown and mana~=nil and maximum~=nil then events=math.min(events,maximum-mana+restored.pool) end
    local effect=0
    for observation,amount in pairs(restored.effects) do
        if observation.succeeded and not observation.cancelled then effect=effect+amount end
    end
    local value=math.max(events,restored.drink,effect,PCS.db.includeNaturalRegen and restored.pool or 0)
    Credit("manaRestored",restored,value)
    if PCS.CatalogSourceRestoration then
        local potion=0
        for observation,amount in pairs(restored.effects) do
            if observation.kind=="potion" and observation.succeeded and not observation.cancelled then potion=potion+amount end
        end
        local sourceAmount=math.min(value,potion)
        local previous=restored.catalogPotion or 0
        if sourceAmount>previous then
            PCS.CatalogSourceRestoration("mana",{kind="potion"},sourceAmount-previous,restored.at)
            restored.catalogPotion=sourceAmount
        end
    end
end

local function Restore(amount,source)
    amount=PCS.ReadAmount(amount)
    if not amount or amount<=0 then return end
    restored=Bucket(restored);restored[source]=restored[source]+amount
    UpdateRestored()
end

function PCS.SampleManaTotals()
    local value,maxValue=PCS.Read(UnitPower,"player",0),PCS.Read(UnitPowerMax,"player",0)
    if not PCS.PlayerAlive() or not PCS.Number(value) or not PCS.Number(maxValue) or
        value<0 or maxValue<0 or value>maxValue then
        mana,maximum,lastGain,roomKnown=nil,nil,nil,false
        PCS.resourceCoverage.poolGaps=PCS.resourceCoverage.poolGaps+1
        if PCS.PlayerAlive() and PCS.Read(UnitPowerType,"player")==0 then
            PCS.MarkRowGap("manaRestored","Mana pool observations were unavailable.")
        end
        FlushCosts("A spell's mana cost and matching mana-pool interval were unreadable.")
        if channel and PCS.PlayerAlive() then
            SpentGap("An ongoing mana-draining channel had no readable pool observations.",PCS.HistoryContext(),GetTime())
        end
        return
    end
    PCS.resourceCoverage.poolReads=PCS.resourceCoverage.poolReads+1
    local drinking,started
    if PCS.ConsumableBuff then drinking,started=PCS.ConsumableBuff("mana") end
    local context,contextStarted
    if PCS.ManaRestoreContext then context,contextStarted=PCS.ManaRestoreContext() end
    if not drinking and not context then
        local rate=PCS.Read(GetManaRegen)
        if not PCS.Number(rate) then rate=PCS.Read(GetManaRegenFromSpirit) end
        if PCS.Number(rate) and rate>=0 then idleRegen=rate end
    end
    roomKnown=mana~=nil and maximum==maxValue
    if roomKnown then
        local delta=value-mana
        mana=value -- Update room before crediting a gain.
        if delta<0 then Spend(-delta,"pool")
        elseif delta>0 then
            if context then
                restored=Bucket(restored)
                local elapsed=math.max(0,GetTime()-math.max(lastGain or GetTime(),contextStarted or 0))
                local passive=not PCS.db.includeNaturalRegen and (idleRegen or 0)*elapsed or 0
                restored.effects[context]=(restored.effects[context] or 0)+math.max(0,delta-passive)
            end
            if not context and not drinking and PCS.CatalogSourceRestoration then
                local entry=PCS.regeneration and PCS.regeneration.manaPer5
                local rate=entry and entry.value
                if PCS.Number(rate) and rate>=0 then
                    local passive=math.min(delta,rate/5*math.max(0,GetTime()-(lastGain or GetTime())))
                    PCS.CatalogSourceRestoration("naturalMana",nil,passive,GetTime())
                    if PCS.db.includeNaturalRegen then PCS.CatalogAdd("naturalIncludedMana",passive) end
                    PCS.CatalogFlag("naturalMana","Natural restoration is inferred from public pool gains and the active regen rate; unreported simultaneous effects cannot be separated.")
                end
            end
            Restore(delta,"pool")
            if drinking then
                local elapsed=math.max(0,GetTime()-math.max(lastGain or GetTime(),started or 0))
                local passive=not PCS.db.includeNaturalRegen and (idleRegen or 0)*elapsed or 0
                Restore(math.max(0,delta-passive),"drink")
            end
            lastGain=GetTime()
        end
    else lastGain=GetTime() end
    mana,maximum=value,maxValue
    for i=#pendingCosts,1,-1 do
        local entry=pendingCosts[i]
        if maxValue~=entry.maximum then
            SpentGap("The mana pool changed size before an unknown cost could be checked.",entry.history,entry.at)
            table.remove(pendingCosts,i)
        elseif GetTime()-entry.at>=0.05 then
            -- A comparable public pool sample after the activation is the
            -- existing fallback. It can precede or follow the cost callback.
            table.remove(pendingCosts,i)
        end
    end
end

local function Cost(spell)
    if not PCS.Number(spell) then return end
    local api=C_Spell and C_Spell.GetSpellPowerCost
    if type(api)~="function" then return end
    local ok,costs=pcall(api,spell)
    if not ok or not PCS.Public(costs) then return end
    -- A successful public nil result means no costs only if the spell is
    -- known and cached. Errors, secrets and unloaded spell data stay unknown.
    if costs==nil and PCS.Read(C_Spell.DoesSpellExist,spell)==true and PCS.Read(C_Spell.IsSpellDataCached,spell)==true then
        return 0,true,false
    end
    if type(costs)~="table" or #costs>16 then return end
    local selected,draining=0,false
    for index=1,#costs do
        local info=costs[index]
        if not PCS.Public(info) or type(info)~="table" or not PCS.Number(info.type) then return end
        if info.type==0 then
            if not PCS.Public(info.requiredAuraID) then return end
            local applies=info.requiredAuraID==nil or info.requiredAuraID==0
            if not applies then
                if not PCS.Number(info.requiredAuraID) or info.requiredAuraID<0 or
                    not PCS.Public(info.hasRequiredAura) or type(info.hasRequiredAura)~="boolean" then return end
                applies=info.hasRequiredAura
            end
            if applies then
                if not PCS.Number(info.cost) or info.cost<0 then return end
                selected=info.cost
                if PCS.Number(info.costPerSec) and info.costPerSec>0 or not PCS.Public(info.costPerSec) then draining=true end
            end
        end
    end
    return selected,true,draining
end

function PCS.ResourceEvent(event,unit,...)
    if event=="PLAYER_ENTERING_WORLD" then channel=nil end
    if event=="COMBAT_TEXT_UPDATE" then
        if not PCS.Public(unit) or (unit~="ENERGIZE" and unit~="PERIODIC_ENERGIZE") or not PCS.PlayerAlive() then return end
        local active=PCS.Read(C_CombatText and C_CombatText.GetActiveUnit)
        if active~="player" then return end
        local ok,amount,power
        if C_CombatText and type(C_CombatText.GetCurrentEventInfo)=="function" then
            ok,amount,power=pcall(C_CombatText.GetCurrentEventInfo)
        end
        amount=PCS.ReadAmount(amount)
        if ok and PCS.Public(power) and power=="MANA" and amount then
            PCS.SampleManaTotals();Restore(amount,"text")
        elseif ok and PCS.Public(power) and power=="MANA" then
            PCS.MarkRowGap("manaRestored","A mana-restoration event had an unreadable amount.")
        end
        return
    end
    if not PCS.Public(unit) or unit~="player" or not PCS.PlayerAlive() then return end
    if event=="UNIT_COMBAT" then
        local kind,_,amount=...
        amount=PCS.ReadAmount(amount)
        if PCS.Public(kind) and kind=="ENERGIZE" and PCS.Read(UnitPowerType,"player")==0 and amount and amount>0 then
            PCS.SampleManaTotals();Restore(amount,"unit")
            PCS.resourceCoverage.energizes=PCS.resourceCoverage.energizes+1
        elseif PCS.Public(kind) and kind=="ENERGIZE" and PCS.Read(UnitPowerType,"player")==0 and not amount then
            PCS.MarkRowGap("manaRestored","A mana-restoration event had an unreadable amount.")
        end
    elseif event=="UNIT_SPELLCAST_SENT" then
        local _,cast,spell=...
        if PCS.Public(cast) and type(cast)=="string" then
            local cost,known,draining=Cost(spell)
            sent[cast]={at=GetTime(),cost=cost,regenKnown=known,draining=draining}
        end
    elseif event=="UNIT_SPELLCAST_SUCCEEDED" then
        local cast,spell=...
        local readable=PCS.Public(cast) and type(cast)=="string" and cast~=""
        if readable and seen[cast] then return end
        local entry=readable and sent[cast]
        local amount=entry and entry.cost
        local regenKnown=entry and entry.regenKnown
        local draining=entry and entry.draining
        if amount==nil then amount,regenKnown,draining=Cost(spell) end
        if readable then
            if #seenOrder>=512 then seen[table.remove(seenOrder,1)]=nil end
            seen[cast]={draining=draining};seenOrder[#seenOrder+1]=cast;sent[cast]=nil
        end
        if PCS.Number(amount) then
            Spend(amount,"cost");PCS.resourceCoverage.costs=PCS.resourceCoverage.costs+1
        else
            if not regenKnown then PCS.NoteUnknownManaRegenCost() end
            PCS.resourceCoverage.costGaps=PCS.resourceCoverage.costGaps+1
            local maxMana=PCS.Read(UnitPowerMax,"player",0)
            if not (PCS.Number(maxMana) and maxMana==0) then
                local context,at=PCS.HistoryContext(),GetTime()
                if mana==nil then SpentGap("Neither a cast cost nor the mana pool was readable.",context,at)
                else
                    if #pendingCosts>=128 then FlushCosts("Too many unreadable mana costs arrived before a pool sample.") end
                    pendingCosts[#pendingCosts+1]={at=at,maximum=maximum,history=context}
                end
            end
        end
    elseif event=="UNIT_SPELLCAST_CHANNEL_START" then
        local cast,spell=...
        local entry=PCS.Public(cast) and type(cast)=="string" and (sent[cast] or seen[cast])
        local _,_,draining=Cost(spell)
        if entry and entry.draining then draining=true end
        channel=draining and {cast=PCS.Public(cast) and cast or nil} or nil
        if channel and mana==nil then
            SpentGap("An ongoing mana-draining channel had no readable pool observations.",PCS.HistoryContext(),GetTime())
        end
    elseif event=="UNIT_SPELLCAST_CHANNEL_STOP" then channel=nil
    elseif event=="UNIT_SPELLCAST_FAILED" or event=="UNIT_SPELLCAST_INTERRUPTED" then
        local cast=...
        if PCS.Public(cast) and type(cast)=="string" then sent[cast]=nil end
        if channel and (not PCS.Public(cast) or channel.cast==nil or channel.cast==cast) then channel=nil end
    end
end

function PCS.RebaseManaTotals()
    FlushCosts("A mana baseline changed before an unknown cost could be checked.")
    if not PCS.PlayerAlive() then channel=nil end
    mana,maximum,spent,restored,lastGain,roomKnown=nil,nil,nil,nil,nil,false
    PCS.SampleManaTotals()
end

function PCS.PollManaTotals()
    PCS.SampleManaTotals()
    if restored and GetTime()-restored.at<=window then UpdateRestored() end
    for cast,entry in pairs(sent) do if GetTime()-entry.at>60 then sent[cast]=nil end end
end

function PCS.ResetResourceContexts()
    sent={};PCS.RebaseManaTotals()
end
