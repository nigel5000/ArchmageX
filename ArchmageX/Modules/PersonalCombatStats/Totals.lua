local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("PersonalCombatStats") or _AMX
local health, maxHealth, healthGainAt, idleHealthRegen
local gains, heals, foodSpells, nativeSeen = {}, {}, {}, {}
local consumableSpells, consumableWindows = {}, {}
local effects, effectStarted, selfCasts = {}, {}, {}
local bagItems, bagReadable = {}, false
local foodScannedAt, nextFoodScan, foodAuraEvents
local function InvalidateFoodBuffs() foodScannedAt,nextFoodScan=nil,nil end
local hiddenHeal,manaSpells=nil,{}
local PollNative
local nativeType, nativeBootPending, nextNative = nil, true, 0
local nativeOrder = {}
local window, queueLimit = 0.25, 256
PCS.totalCoverage = {healthSkipped=0, manaGaps=0, nativeReads=0,healthEvents=0,selfEvents=0}

local function Alive() return PCS.PlayerAlive() end

local function ActivePlayerText()
    local unit = PCS.Read(C_CombatText and C_CombatText.GetActiveUnit)
    return type(unit) == "string" and (unit == "player" or PCS.Read(UnitIsUnit,unit,"player") == true)
end

local function SelfName(name)
    if not PCS.Public(name) or type(name) ~= "string" or name == "" then return false end
    local own = PCS.Read(UnitName,"player")
    if type(own) ~= "string" or own == "" then return false end
    if name == own then return true end
    local realm = PCS.Read(GetRealmName)
    return type(realm) == "string" and realm ~= "" and name == own.."-"..realm:gsub("%s", "")
end

local function Add(key, amount,verify,at)
    if not PCS.Number(amount) or amount <= 0 then return end
    PCS.db.totals[key] = PCS.db.totals[key]+amount
    PCS.HistoryTotal(key,amount,PCS.HistoryContext(at))
    PCS.Trace("TOTAL", key, amount, PCS.db.totals[key])
    if verify and PCS.RecordVerifiable then PCS.RecordVerifiable(key,amount,at) end
end

local function ConsumableAmount(observation,kind,amount,at)
    local previous = math.max(observation.direct,observation.native)
    observation[kind] = observation[kind]+amount
    -- The direct observation and the meter can report the same use. Credit
    -- their larger cumulative amount instead of adding the two reports.
    local added=math.max(observation.direct,observation.native)-previous
    Add("healthRestored",added,kind=="direct",at)
    if PCS.CatalogSourceRestoration then PCS.CatalogSourceRestoration("health",observation,added,at) end
end

local function SpellName(spell,name)
    local known=PCS.Read(C_Spell and C_Spell.GetSpellName,spell)
    if type(known)=="string" then return known end
    local info=PCS.Read(C_Spell and C_Spell.GetSpellInfo,spell)
    if type(info)=="table" and PCS.Public(info.name) and type(info.name)=="string" then return info.name end
    return PCS.Public(name) and type(name)=="string" and name or ""
end

local function Contains(value,token)
    return PCS.Public(value) and type(value)=="string" and type(token)=="string" and token~="" and
        value:lower():find(token:lower(),1,true)~=nil
end

local function FoodEffect(spell,name,fromItem)
    if not PCS.Number(spell) then return end
    if effects[spell] and not effects[spell].uncertain then return effects[spell] end
    name=SpellName(spell,name)
    local food=name==(FOOD or "Food")
    local drink=name==(DRINK or "Drink") or spell==430
    local both=name==(FOOD_AND_DRINK or "Food & Drink") or name=="Refreshment"
    if not fromItem and not food and not drink and not both then return effects[spell] end
    local description=PCS.Read(C_Spell and C_Spell.GetSpellDescription,spell)
    local mana=drink or both or Contains(description,MANA or "Mana")
    local life=food or both or Contains(description,HEALTH or "Health") or not mana
    effects[spell]={health=not not life,mana=not not mana,
        uncertain=not (food or drink or both or Contains(description,MANA or "Mana") or Contains(description,HEALTH or "Health"))}
    foodSpells[spell]=true
    PCS.Trace("RECOVERY_FOOD",spell,name,life,mana)
    return effects[spell]
end

local function ManaSpell(spell,name,potion)
    if manaSpells[spell] then return true end
    local label=SpellName(spell,name)
    local description=PCS.Read(C_Spell and C_Spell.GetSpellDescription,spell)
    -- This identifies an effect only. Amounts always come from public events
    -- or actual pool changes, never from a tooltip's advertised amount.
    local action=Contains(description,"restor") or Contains(description,"regenerat") or
        Contains(description,"replenish") or Contains(description,"convert") or Contains(description,"gain")
    return spell==12051 or Contains(label,MANA or "Mana") and (potion or Contains(label,"restor") or Contains(label,"replenish")) or
        Contains(description,MANA or "Mana") and action
end

local nonConsumableItems, nonConsumableCount = {}, 0
local function LearnConsumable(item)
    if nonConsumableItems[item] then return end
    if not C_Item or type(C_Item.GetItemInfoInstant)~="function" or type(C_Item.GetItemSpell)~="function" then return end
    local ok, _, _, _, _, _, class, subclass = pcall(C_Item.GetItemInfoInstant,item)
    if not ok or not PCS.Number(class) or not PCS.Number(subclass) then return end
    if class~=0 or (subclass~=5 and subclass~=1 and subclass~=7) then
        if nonConsumableCount >= 2048 then nonConsumableItems, nonConsumableCount = {}, 0 end
        nonConsumableItems[item] = true; nonConsumableCount = nonConsumableCount + 1
        return
    end
    local success, name, spell = pcall(C_Item.GetItemSpell,item)
    if not success or not PCS.Number(spell) or spell<=0 then return end
    if subclass==5 then
        FoodEffect(spell,name,true)
        InvalidateFoodBuffs()
    else
        consumableSpells[spell]=subclass==7 and "bandage" or "potion"
        if ManaSpell(spell,name,subclass==1) then manaSpells[spell]=true end
    end
end

local function ScanConsumables()
    if not C_Container then return end
    local seen, readable = {}, true
    for bag=0,4 do
        local slots = PCS.Read(C_Container.GetContainerNumSlots,bag)
        if PCS.Number(slots) and slots>=0 and slots<=100 then
            for slot=1,slots do
                local ok,item=pcall(C_Container.GetContainerItemID,bag,slot)
                if not ok or not PCS.Public(item) then readable=false end
                if ok and PCS.Number(item) and item>0 and not seen[item] then
                    seen[item]=true
                    LearnConsumable(item)
                end
            end
        else readable=false end
    end
    bagItems,bagReadable=seen,readable
end

local function ConsumableCast(spell,succeeded,selfTarget,cast,channel)
    if not PCS.Number(spell) then return end
    local kind=consumableSpells[spell]
    if not kind and selfTarget and PCS.Read(C_Spell and C_Spell.IsSpellHelpful,spell)==true then kind="spell" end
    local isMana=ManaSpell(spell)
    if not kind and isMana then kind="mana" end
    if not kind then return end
    local now, observation = GetTime(), consumableWindows[spell]
    if not observation or now > observation.expires then
        -- SENT precedes the new heal: flush previous combat's readable
        -- totals before opening a separate observation for this item use.
        if not succeeded then PollNative(true) end
        observation={spell=spell,kind=kind,direct=0,native=0}
        consumableWindows[spell]=observation
    end
    if cast and observation.cast==cast and observation.succeeded and not channel then return end
    observation.at,observation.expires=now,now+30
    observation.cast,observation.selfTarget=cast,selfTarget
    observation.mana,observation.succeeded=isMana,not not succeeded
    observation.cancelled,observation.stopped=false,false
    observation.health=not isMana or Contains(PCS.Read(C_Spell and C_Spell.GetSpellDescription,spell),HEALTH or "Health")
    observation.ready=succeeded and now or nil
    observation.channel=not not channel
    PCS.Trace("RECOVERY_CAST",spell,kind,succeeded,selfTarget,isMana,channel)
end

local function CurrentConsumable()
    local now, found = GetTime()
    for spell, observation in pairs(consumableWindows) do
        local allowed=not observation.cancelled and not observation.stopped and observation.health~=false and
            now<=observation.expires and observation.kind~="mana" and
            (observation.kind=="potion" or observation.selfTarget==true)
        local active = allowed and (observation.channel or observation.kind~="bandage" and
            now-(observation.ready or observation.at) <= 0.75 or
            not observation.succeeded and now-observation.at<=10)
        if allowed and not active and observation.kind~="potion" then
            for index=1,64 do
                local aura = PCS.Read(C_UnitAuras and C_UnitAuras.GetAuraDataByIndex,"player",index,"HELPFUL")
                if type(aura)~="table" then break end
                if PCS.Number(aura.spellId) and aura.spellId==spell and
                    (observation.kind=="bandage" or PCS.Public(aura.sourceUnit) and aura.sourceUnit=="player") then active=true; break end
            end
        end
        if active then
            if found then return end -- Two overlapping item effects are not attributable.
            found=observation
        end
    end
    return found
end

function PCS.ManaRestoreContext()
    local now,found=GetTime()
    for _, observation in pairs(consumableWindows) do
        if observation.mana and not observation.cancelled and not observation.stopped and now<=observation.expires and
            (observation.channel or observation.succeeded and now-(observation.ready or observation.at)<=0.75 or
                not observation.succeeded and now-observation.at<=10) then
            if found then return end
            found=observation
        end
    end
    return found,found and (found.ready or found.at)
end

local function ScanFoodBuffs(now)
    local healthActive,manaActive,uncertain
    local nextAt=now+(foodAuraEvents and .5 or .1)
    for index=1,64 do
        local aura=PCS.Read(C_UnitAuras and C_UnitAuras.GetAuraDataByIndex,"player",index,"HELPFUL")
        if type(aura)~="table" then break end
        local id=aura.spellId
        local effect=PCS.Number(id) and FoodEffect(id,aura.name)
        if not PCS.Public(id) or (effect and effect.uncertain) then uncertain=true end
        if effect then
            if effect.health then healthActive=true end
            if effect.mana then manaActive=true end
            local expires=aura.expirationTime
            if PCS.Number(expires) and expires>now then nextAt=math.min(nextAt,expires) end
            if healthActive and manaActive then break end
        end
    end
    effectStarted.health=healthActive and (effectStarted.health or now) or nil
    effectStarted.mana=manaActive and (effectStarted.mana or now) or nil
    foodScannedAt,nextFoodScan=now,uncertain and math.min(nextAt,now+.1) or nextAt
end

function PCS.ConsumableBuff(resource)
    if PCS.Read(UnitAffectingCombat,"player")==true then
        effectStarted.health,effectStarted.mana=nil,nil
        InvalidateFoodBuffs()
        return false
    end
    local now=GetTime()
    if not nextFoodScan or now>=nextFoodScan or now<foodScannedAt then ScanFoodBuffs(now) end
    local started=effectStarted[resource]
    return started~=nil,started
end

local function SampleMana()
    PCS.SampleManaTotals()
end

local function SampleHealth()
    local value, maximum = PCS.Read(UnitHealth,"player"), PCS.Read(UnitHealthMax,"player")
    local food,started=PCS.ConsumableBuff("health")
    if not food then
        local rate=PCS.Read(GetHealthRegen)
        if PCS.Number(rate) and rate>=0 then idleHealthRegen=rate end
    end
    if not Alive() or not PCS.Number(value) or not PCS.Number(maximum) or value < 0 or maximum <= 0 or value > maximum then
        if Alive() and PCS.db.includeNaturalRegen then PCS.MarkRowGap("healthRestored","Natural health regeneration could not be observed.",nil,true) end
        health, maxHealth, healthGainAt = nil, nil, nil
        return
    end
    if health ~= nil and maxHealth == maximum and value > health then
        if #gains >= queueLimit then
            PCS.totalCoverage.healthSkipped = PCS.totalCoverage.healthSkipped+#gains+1
            PCS.MarkRowGap("healthRestored","Health observation queue overflowed.")
            gains, heals = {}, {}
        else
            local elapsed=GetTime()-math.max(healthGainAt or GetTime(),started or 0)
            gains[#gains+1] = {at=GetTime(), amount=value-health, elapsed=elapsed,food=food,
                passive=food and (idleHealthRegen or 0)*math.max(0,elapsed) or 0,consumable=CurrentConsumable()}
        end
        healthGainAt=GetTime()
    end
    healthGainAt=healthGainAt or GetTime()
    health, maxHealth = value, maximum
end

local healTypes = {HEAL=true,HEAL_CRIT=true,PERIODIC_HEAL=true,PERIODIC_HEAL_CRIT=true,
    HEAL_ABSORB=true,HEAL_CRIT_ABSORB=true,PERIODIC_HEAL_ABSORB=true}

local function OnText(kind)
    if not PCS.Public(kind) or type(kind) ~= "string" or not healTypes[kind] then return end
    if not ActivePlayerText() then return end
    local ok, source, amount
    if C_CombatText and type(C_CombatText.GetCurrentEventInfo) == "function" then
        ok, source, amount = pcall(C_CombatText.GetCurrentEventInfo)
    end
    amount=PCS.ReadAmount(amount)
    SampleHealth()
    local own = ok and SelfName(source) and amount and amount > 0
    if #heals >= queueLimit then
        gains, heals = {}, {}
        PCS.totalCoverage.healthSkipped = PCS.totalCoverage.healthSkipped+1
    end
    heals[#heals+1] = {at=GetTime(), own=not not own, remaining=own and amount or 0,
        poolUnavailable=health==nil,
        foreign=ok and PCS.Public(source) and type(source)=="string" and source~="" and not SelfName(source)}
    if ok and SelfName(source) and not amount then PCS.MarkRowGap("healthRestored","A self-healing event had an unreadable amount.") end
    PCS.Trace("HEAL_SOURCE", kind, own and "self" or "foreign or unavailable", amount)
end

local function OnUnitHeal(amount)
    amount=PCS.ReadAmount(amount)
    if not PCS.Number(amount) then
        if Alive() then PCS.MarkRowGap("healthRestored","A healing event had an unreadable amount.") end
        return
    end
    if amount<=0 or not Alive() then return end
    PCS.totalCoverage.healthEvents=PCS.totalCoverage.healthEvents+1
    SampleHealth()
    local observation=CurrentConsumable()
    -- UNIT_COMBAT has no healer identity. Cast/aura attribution is only a
    -- solo fallback; public named healing and the native meter remain stronger.
    local own=observation and PCS.Read(IsInGroup)==false and PCS.Read(UnitExists,"pet")==false
    if observation and not own then PCS.MarkRowGap("healthRestored","Self-healing attribution was paused by group/pet ambiguity.") end
    if own then PCS.totalCoverage.selfEvents=PCS.totalCoverage.selfEvents+1 end
    if #heals>=queueLimit then gains,heals={},{} end
    heals[#heals+1]={at=GetTime(),own=not not own,remaining=own and amount or 0,
        observation=observation,unit=true,poolUnavailable=health==nil}
end

local function FlushHealth()
    if #gains == 0 and #heals == 0 then return end
    local now, waiting = GetTime(), {}
    for _, gain in ipairs(gains) do
        if now-gain.at < window then waiting[#waiting+1] = gain
        else
            local blocked, any, budget = false, false, 0
            for _, heal in ipairs(heals) do
                if math.abs(heal.at-gain.at) <= window then
                    any = true
                    if heal.foreign then blocked = true end
                    if heal.own and (not heal.unit or heal.observation.succeeded) then budget = budget+heal.remaining end
                end
            end
            local consumable = gain.consumable and gain.consumable.succeeded and gain.consumable
            local ownContext=consumable and PCS.Read(IsInGroup)==false and PCS.Read(UnitExists,"pet")==false
            local foodContext=gain.food and (not any or budget==0 and PCS.Read(IsInGroup)==false and PCS.Read(UnitExists,"pet")==false)
            if not blocked and not any and not gain.food and not consumable and PCS.CatalogSourceRestoration then
                local entry=PCS.regeneration and PCS.regeneration.healthPer5
                local rate=entry and entry.value
                if PCS.Number(rate) and rate>=0 and PCS.Number(gain.elapsed) then
                    local passive=math.min(gain.amount,rate/5*gain.elapsed)
                    PCS.CatalogSourceRestoration("health",nil,passive,gain.at)
                    if PCS.db.includeNaturalRegen then PCS.CatalogAdd("naturalIncludedHealth",passive,nil,PCS.HistoryContext(gain.at)) end
                    PCS.CatalogFlag("naturalHealth","Natural restoration is inferred from public pool gains and the active regen rate; unreported simultaneous effects cannot be separated.",PCS.HistoryContext(gain.at))
                end
            end
            if not blocked and ((not nativeType or PCS.nativeHealingVerification or consumable) and budget > 0 or foodContext or
                ownContext or PCS.db.includeNaturalRegen and not any) then
                local accepted = foodContext and gain.amount or math.min(gain.amount,budget)
                if ownContext and budget==0 then accepted=gain.amount end
                if not any and not gain.food and PCS.db.includeNaturalRegen then accepted=gain.amount end
                if foodContext and not PCS.db.includeNaturalRegen then accepted=math.max(0,accepted-gain.passive) end
                if consumable and (budget > 0 or ownContext) then ConsumableAmount(consumable,"direct",accepted,gain.at)
                else
                    Add("healthRestored",accepted,budget>0,gain.at)
                end
                for _, heal in ipairs(heals) do
                    if math.abs(heal.at-gain.at) <= window and heal.own then
                        local used = math.min(accepted,heal.remaining)
                        heal.remaining, accepted = heal.remaining-used, accepted-used
                    end
                end
            elseif blocked or budget > 0 and not nativeType then
                PCS.totalCoverage.healthSkipped = PCS.totalCoverage.healthSkipped+1
                PCS.Trace("HEAL_SKIP","ambiguous or unconfirmed health gain",gain.amount)
            end
        end
    end
    gains = waiting
    for _, heal in ipairs(heals) do
        if not heal.handled and now-heal.at>=window then
            heal.handled=true
            local usable=heal.unit and heal.observation and heal.observation.succeeded or
                not heal.unit and (not nativeType or PCS.nativeHealingVerification)
            if heal.own and heal.poolUnavailable and usable and heal.remaining>0 then
                local foreign=false
                for _, other in ipairs(heals) do
                    if math.abs(other.at-heal.at)<=window and other.foreign then foreign=true end
                end
                if not foreign then
                    if not hiddenHeal or heal.at-hiddenHeal.at>window then hiddenHeal={at=heal.at,unit=0,text=0,credited=0} end
                    local source=heal.unit and "unit" or "text"
                    hiddenHeal[source]=hiddenHeal[source]+heal.remaining
                    local total=math.max(hiddenHeal.unit,hiddenHeal.text)
                    local extra=total-hiddenHeal.credited
                    if heal.observation then ConsumableAmount(heal.observation,"direct",extra,heal.at)
                    else Add("healthRestored",extra,true,heal.at) end
                    hiddenHeal.credited=total
                end
            end
        end
    end
    for i=#heals,1,-1 do if now-heals[i].at > window*3 then table.remove(heals,i) end end
end

local function NativeAmounts(id)
    local player = PCS.Read(UnitGUID,"player")
    if type(player) ~= "string" or player == "" or type(PCS.Read(UnitName,"player")) ~= "string" then return end
    local source = PCS.Read(C_DamageMeter.GetCombatSessionSourceFromID,id,nativeType,player)
    if type(source) ~= "table" or not PCS.Public(source.combatSpells) or type(source.combatSpells) ~= "table" then return end
    local amounts = {}
    for index=1,math.min(#source.combatSpells,512) do
        local spell = source.combatSpells[index]
        if PCS.Public(spell) and type(spell) == "table" then
            local spellID, details = spell.spellID, spell.combatSpellDetails
            if not PCS.Number(spellID) or not PCS.Public(details) or type(details) ~= "table" or
                not PCS.Public(details.unitName) or type(details.unitName) ~= "string" or
                not PCS.Number(details.amount) or details.amount < 0 then return end
            if not foodSpells[spellID] and SelfName(details.unitName) then
                amounts[spellID] = math.max(amounts[spellID] or 0,details.amount)
            end
        else return end
    end
    return amounts
end

PollNative = function(force)
    if PCS.nativeHealingVerification then return end
    if not nativeType or PCS.Read(UnitAffectingCombat,"player") ~= false then return end
    local now = GetTime()
    if not force and now < nextNative then return end
    nextNative = now+1
    local sessions = PCS.Read(C_DamageMeter.GetAvailableCombatSessions)
    if type(sessions) ~= "table" then return end
    local initial = nativeBootPending
    if initial then
        for index=1,math.min(#sessions,128) do
            local session = sessions[index]
            if not PCS.Public(session) or type(session) ~= "table" or not PCS.Number(session.sessionID) then return end
        end
    end
    nativeBootPending = false
    local complete = true
    for index=1,math.min(#sessions,128) do
        local session = sessions[index]
        if PCS.Public(session) and type(session) == "table" and PCS.Number(session.sessionID) and session.sessionID > 0 then
            local id = session.sessionID
            local state = nativeSeen[id]
            if not state then
                if #nativeOrder>=256 then nativeSeen[table.remove(nativeOrder,1)]=nil end
                nativeOrder[#nativeOrder+1]=id
                state={seed=initial, amounts={}}; nativeSeen[id]=state
            end
            local amounts = NativeAmounts(id)
            if amounts then
                PCS.totalCoverage.nativeReads = PCS.totalCoverage.nativeReads+1
                for spell, amount in pairs(amounts) do
                    local previous = state.amounts[spell] or 0
                    if amount >= previous then
                        if not state.seed then
                            local observation = consumableWindows[spell]
                            if observation then ConsumableAmount(observation,"native",amount-previous)
                            else Add("healthRestored",amount-previous) end
                        end
                        state.amounts[spell] = amount
                    end
                end
                state.seed = false
            else complete=false end
        else complete=false end
    end
    if complete then
        for spell, observation in pairs(consumableWindows) do
            if now>observation.expires then consumableWindows[spell]=nil end
        end
    end
end

function PCS.IsFoodSpell(spell) return foodSpells[spell]==true end

function PCS.RebaseNativeHealing()
    nativeSeen,nativeOrder,nativeBootPending,nextNative={},{},true,0
    consumableWindows={}
    PollNative(true)
end

function PCS.RebaseTotals()
    health, maxHealth, healthGainAt = nil, nil, nil
    gains, heals,hiddenHeal = {}, {},nil
    PCS.RebaseManaTotals(); SampleHealth()
end

function PCS.ResetTotals()
    for _, key in ipairs({"damageDone","damageTaken","healthRestored","manaSpent","manaRestored","experience","distance"}) do PCS.db.totals[key]=0 end
    PCS.ResetExperienceRate()
    nativeSeen, nativeOrder, nativeBootPending, nextNative = {}, {}, true, 0
    consumableWindows = {}
    selfCasts={};PCS.ResetResourceContexts()
    PCS.RebaseTotals(); PCS.RebaseExperience(); PollNative(true)
end

function PCS.PollTotals()
    PCS.PollManaTotals(); SampleHealth(); FlushHealth(); PollNative(); PCS.PollExperience()
    for cast,entry in pairs(selfCasts) do if GetTime()-entry.at>60 then selfCasts[cast]=nil end end
end

function PCS.SetNaturalRegen(value)
    PCS.db.includeNaturalRegen=not not value
    PCS.RebaseTotals()
    PCS.RefreshUI()
end

function PCS.InitializeTotals()
    local healing = Enum and Enum.DamageMeterType and Enum.DamageMeterType.HealingDone
    if PCS.Number(healing) and C_DamageMeter and PCS.Read(C_DamageMeter.IsDamageMeterAvailable)~=false and type(C_DamageMeter.GetAvailableCombatSessions)=="function" and
        type(C_DamageMeter.GetCombatSessionSourceFromID)=="function" then nativeType=healing end
    PCS.healProvider = "public heal events/cast context + food"..(nativeType and " + native self-target healing" or "")
    local frame = CreateFrame("Frame")
    PCS.totalsFrame = frame
    frame:SetScript("OnEvent",function(_,event,unit,...)
        if event=="GET_ITEM_INFO_RECEIVED" or event=="ITEM_DATA_LOAD_RESULT" then
            if PCS.Number(unit) and unit>0 then
                if bagItems[unit] then LearnConsumable(unit)
                elseif not bagReadable then ScanConsumables() end
            else ScanConsumables() end
            return
        end
        if event=="UNIT_COMBAT" and PCS.Public(unit) and unit=="player" and PCS.CatalogIncoming then PCS.CatalogIncoming(...) end
        PCS.ResourceEvent(event,unit,...)
        if event=="COMBAT_TEXT_UPDATE" then OnText(unit)
        elseif event=="DAMAGE_METER_COMBAT_SESSION_UPDATED" then PollNative(true)
        elseif event=="DAMAGE_METER_RESET" then
            nativeSeen, nativeOrder, nativeBootPending, nextNative = {}, {}, true, 0
            consumableWindows={}
            PollNative(true)
        elseif event=="BAG_UPDATE_DELAYED" then ScanConsumables()
        elseif event=="PLAYER_REGEN_ENABLED" or event=="PLAYER_REGEN_DISABLED" then
            InvalidateFoodBuffs()
            if event=="PLAYER_REGEN_DISABLED" then effectStarted.health,effectStarted.mana=nil,nil end
            return
        elseif event=="PLAYER_ENTERING_WORLD" then
            consumableWindows={};InvalidateFoodBuffs();effectStarted.health,effectStarted.mana=nil,nil
            PCS.RebaseTotals(); PCS.RebaseExperience(); ScanConsumables(); PollNative(true)
        elseif event=="PLAYER_LEVEL_UP" then PCS.ExperienceEvent(event,unit); PCS.RebaseTotals()
        elseif event=="PLAYER_XP_UPDATE" then PCS.ExperienceEvent(event,unit)
        elseif event=="PLAYER_DEAD" or event=="PLAYER_ALIVE" or event=="PLAYER_UNGHOST" then PCS.RebaseTotals()
        elseif PCS.Public(unit) and unit=="player" then
            if event=="UNIT_SPELLCAST_SENT" then
                local target, cast, spell = ...
                local selfTarget=SelfName(target)
                for _, observation in pairs(consumableWindows) do
                    if observation.channel and (not PCS.Public(cast) or observation.cast~=cast) then
                        observation.channel=false;observation.stopped=true
                    end
                end
                if PCS.Public(cast) and type(cast)=="string" then selfCasts[cast]={at=GetTime(),selfTarget=selfTarget} end
                ConsumableCast(spell,false,selfTarget,PCS.Public(cast) and cast)
            elseif event=="UNIT_SPELLCAST_SUCCEEDED" then
                local cast, spell = ...
                local entry=PCS.Public(cast) and type(cast)=="string" and selfCasts[cast]
                ConsumableCast(spell,true,entry and entry.selfTarget,PCS.Public(cast) and cast)
            elseif event=="UNIT_SPELLCAST_CHANNEL_START" then
                local cast, spell = ...
                local entry=PCS.Public(cast) and type(cast)=="string" and selfCasts[cast]
                if PCS.Number(spell) and (consumableSpells[spell]=="bandage" or ManaSpell(spell)) then
                    ConsumableCast(spell,true,entry and entry.selfTarget,PCS.Public(cast) and cast,true)
                end
            elseif event=="UNIT_SPELLCAST_CHANNEL_STOP" or event=="UNIT_SPELLCAST_FAILED" or event=="UNIT_SPELLCAST_INTERRUPTED" then
                local cast=...
                if PCS.Public(cast) and type(cast)=="string" then
                    for _, observation in pairs(consumableWindows) do
                        if observation.cast==cast then
                            observation.channel=false;observation.stopped=true
                            if event~="UNIT_SPELLCAST_CHANNEL_STOP" then observation.cancelled=true;observation.succeeded=false end
                        end
                    end
                end
            elseif event=="UNIT_COMBAT" then
                local kind, _, amount = ...
                if PCS.Public(kind) and kind=="WOUND" then
                    if not PCS.Number(amount) then PCS.MarkRowGap("damageTaken","An incoming damage event had an unreadable amount.") end
                    Add("damageTaken",amount,true)
                end
                if PCS.Public(kind) and kind=="HEAL" then OnUnitHeal(amount) end
            elseif event=="UNIT_AURA" then InvalidateFoodBuffs();PCS.ConsumableBuff("health")
            elseif event=="UNIT_MAXHEALTH" then SampleHealth()
            elseif event=="UNIT_MAXPOWER" then
                local power = ...
                if PCS.Public(power) and power=="MANA" then SampleMana() end
            elseif event=="UNIT_HEALTH" then SampleHealth()
            elseif event=="UNIT_POWER_UPDATE" or event=="UNIT_POWER_FREQUENT" then
                local power = ...
                if PCS.Public(power) and power=="MANA" then SampleMana() end
            end
        end
        if (event=="BAG_UPDATE_DELAYED" or event=="GET_ITEM_INFO_RECEIVED" or event=="ITEM_DATA_LOAD_RESULT" or event=="UNIT_AURA")
            and not PCS.liveVisible and not (PCS.db and PCS.db.scrollingMode)
            and not (PCS.historyWindow and PCS.historyWindow:IsShown()) then
            return
        end
        PCS.RefreshUI()
    end)
    for _, event in ipairs({"UNIT_COMBAT","UNIT_HEALTH","UNIT_POWER_UPDATE","UNIT_POWER_FREQUENT","UNIT_MAXHEALTH","UNIT_MAXPOWER",
        "UNIT_SPELLCAST_SENT","UNIT_SPELLCAST_SUCCEEDED","UNIT_SPELLCAST_CHANNEL_START","UNIT_SPELLCAST_CHANNEL_STOP",
        "UNIT_SPELLCAST_FAILED","UNIT_SPELLCAST_INTERRUPTED"}) do
        if not pcall(frame.RegisterUnitEvent,frame,event,"player") then PCS.counts.registrations=PCS.counts.registrations+1 end
    end
    local ok, registered=pcall(frame.RegisterUnitEvent,frame,"UNIT_AURA","player")
    if not ok or (PCS.Public(registered) and registered==false) then
        ok,registered=pcall(frame.RegisterEvent,frame,"UNIT_AURA")
    end
    foodAuraEvents=ok and PCS.Public(registered) and registered~=false
    for _, event in ipairs({"PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED","COMBAT_TEXT_UPDATE","BAG_UPDATE_DELAYED","GET_ITEM_INFO_RECEIVED","ITEM_DATA_LOAD_RESULT","PLAYER_ENTERING_WORLD",
        "PLAYER_DEAD","PLAYER_ALIVE","PLAYER_UNGHOST","PLAYER_LEVEL_UP","PLAYER_XP_UPDATE","DAMAGE_METER_COMBAT_SESSION_UPDATED","DAMAGE_METER_RESET"}) do
        pcall(frame.RegisterEvent,frame,event)
    end
    ScanConsumables(); PCS.RebaseTotals(); PCS.RebaseExperience(); PollNative(true)
end
