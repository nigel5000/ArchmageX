local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("PersonalCombatStats") or _AMX
local providers={}
local unavailable={
    confirmedInterrupts="No authoritative interrupt-success source is exposed by the current collector. A cast attempt is not a confirmed interrupt.",
    confirmedDispels="No authoritative dispel-success source is exposed by the current collector.",
    overhealing="Effective self-healing does not reveal the amount of overhealing.",
    absorbedDamage="A full-absorb outcome does not supply an authoritative absorbed amount.",
    petDamage="Unit damage feedback does not prove whether you or your pet caused it.",
    spellDamage="Unit damage feedback does not identify the spell. Cast timing is not authoritative spell damage.",
    cancelReason="The available cast-stop/interrupted events do not reliably distinguish your cancellation from an enemy interruption.",
    interruptReason="The available cast-stop/interrupted events do not reliably distinguish your cancellation from an enemy interruption.",
    deathAttribution="An incoming unit event does not identify the attacker responsible for a death.",
    enemyDamage="An incoming unit event does not identify which enemy caused that damage.",
    enemyFight="A selected target does not prove exclusive fight ownership. A verified per-enemy fight allocation is unavailable.",
    enemyXP="A nearby killing blow does not prove the source of an XP award. XP is not assigned to an enemy by timing alone.",
    craftingMaterials="Material loss is not automatically attributed to a craft without a confirmed recipe/output match.",
    auctionSources="Auction-specific source information is unavailable. Wallet changes remain in Uncategorized Income/Spending.",
    mailSources="A confirmed postage amount is required. Unclassified mail-related wallet changes remain in Uncategorized Spending.",
    healingSource="The existing self-heal total does not always reveal which consumable supplied each point. Only confirmed source amounts qualify.",
    manaSource="The existing mana-restored total does not always reveal which consumable supplied each point. Only confirmed source amounts qualify.",
}
function PCS.CatalogPublicTable(value) return PCS.Public(value) and type(value)=="table" end
function PCS.CatalogText(value)
    return PCS.Public(value) and type(value)=="string" and value~="" and #value<=1024 and value or nil
end
function PCS.CatalogCall(fn,...)
    if type(fn)~="function" then return end
    local function Pack(...) return {n=select("#",...),...} end
    local result=Pack(pcall(fn,...))
    if not result[1] then return end
    for i=2,result.n do result[i-1]=result[i] end
    result[result.n]=nil;result.n=result.n-1
    return result
end
function PCS.CatalogNew()
    return {version=1,started=PCS.CurrentTimestamp(),v={},maps={},snap={},enabled={},flags={},revision=0}
end
local function Sanitize(value,depth,seen)
    if not PCS.Public(value) then return end
    local kind=type(value)
    if kind=="number" then return PCS.Number(value) and value or nil end
    if kind=="string" then return #value<=2048 and value or nil end
    if kind=="boolean" then return value end
    if kind~="table" or depth>9 or seen[value] then return end
    seen[value]=true;local clean={}
    for key,item in pairs(value) do
        if PCS.Public(key) and (type(key)=="string" or PCS.Number(key)) then
            clean[key]=Sanitize(item,depth+1,seen)
        end
    end
    seen[value]=nil;return clean
end
function PCS.CatalogClean(saved)
    if not PCS.CatalogPublicTable(saved) or not PCS.Public(saved.version) or saved.version~=1 then return end
    local clean=Sanitize(saved,0,{})
    for _,key in ipairs({"v","maps","snap","enabled","flags"}) do
        if type(clean[key])~="table" then clean[key]={} end
    end
    local damaged=false
    for key,value in pairs(clean.v) do
        if type(key)~="string" or not PCS.Number(value) or value<0 then clean.v[key]=nil;damaged=true end
    end
    if clean.base~=nil and type(clean.base)~="table" then clean.base=nil;damaged=true end
    if clean.base then
        for key,value in pairs(clean.base) do if type(key)~="string" or not PCS.Number(value) or value<0 then clean.base[key]=nil;damaged=true end end
    end
    for key,value in pairs(clean.enabled) do if type(key)~="string" or type(value)~="boolean" then clean.enabled[key]=nil;damaged=true end end
    for key,value in pairs(clean.flags) do if type(key)~="string" or type(value)~="string" then clean.flags[key]=nil;damaged=true end end
    for map,entries in pairs(clean.maps) do
        if type(map)~="string" or type(entries)~="table" then clean.maps[map]=nil;damaged=true
        else
            for key,row in pairs(entries) do
                if type(key)~="string" or type(row)~="table" then entries[key]=nil;damaged=true
                else
                    for field,value in pairs(row) do
                        if map=="gear" and (field=="items" or field=="talents") then
                            if type(value)~="table" then row[field]={};damaged=true end
                        elseif not PCS.Number(value) then row[field]=nil;damaged=true end
                    end
                end
            end
        end
    end
    for _,key in ipairs({"priorSpeed","dropDistance","xpRemaining","level","reputationRemaining","bagFree","bagUsed","grayBagValue","healthPercent","manaPercent"}) do
        if clean.snap[key]~=nil and not PCS.Number(clean.snap[key]) then clean.snap[key]=nil;damaged=true end
    end
    if clean.snap.gearKey~=nil and type(clean.snap.gearKey)~="string" then clean.snap.gearKey=nil;damaged=true end
    if damaged then clean.flags.integrity="Some expanded saved fields were invalid. Original stats remain preserved; the damaged expanded record cannot be certified complete." end
    clean.revision=PCS.Number(clean.revision) and clean.revision>=0 and clean.revision or 0
    return clean
end
function PCS.CatalogScopes(context)
    if not PCS.db or not PCS.db.catalog then return {} end
    local list,seen={},{}
    local function Add(owner)
        if owner and owner.catalog and not seen[owner.catalog] then
            seen[owner.catalog]=true;list[#list+1]={owner=owner,data=owner.catalog}
        end
    end
    local history=PCS.history
    if not context or not history or context.session==history.liveID then Add(PCS.db)
    else
        for _,scope in ipairs(history.sessions) do if scope.id==context.session then Add(scope);break end end
    end
    if history then Add(history.cumulative);Add(history.levels[context and context.level or history.activeLevel]) end
    return list
end
function PCS.CatalogEach(callback,context)
    -- The three active owners are fixed. Avoid allocating a scope list, three
    -- wrapper tables and a de-duplication table for every counter update.
    if not PCS.db or not PCS.db.catalog then return end
    local history=PCS.history
    local first=PCS.db
    if context and history and context.session~=history.liveID then
        first=nil
        for _,scope in ipairs(history.sessions) do
            if scope.id==context.session then first=scope;break end
        end
    end
    local cumulative=history and history.cumulative
    local level=history and history.levels[context and context.level or history.activeLevel]
    local firstData=first and first.catalog
    local cumulativeData=cumulative and cumulative.catalog
    if firstData then callback(firstData,first) end
    if cumulativeData and cumulativeData~=firstData then callback(cumulativeData,cumulative) end
    if level and level.catalog and level.catalog~=firstData and level.catalog~=cumulativeData then
        callback(level.catalog,level)
    end
end
function PCS.CatalogEnable(provider)
    if providers[provider] then return end
    providers[provider]=true
    PCS.CatalogEach(function(data)
        data.enabled[provider]=true
        if data==PCS.db.catalog then PCS.FeedMark("provider:"..provider) end
    end)
end
function PCS.CatalogFlag(provider,reason,context)
    PCS.CatalogEach(function(data)
        local changed=data.flags[provider]~=reason;data.flags[provider]=reason
        if changed and data==PCS.db.catalog then PCS.FeedMark("provider:"..provider) end
    end,context)
end
function PCS.CatalogChange(data,key,amount,mode)
    if not PCS.Number(amount) then return end
    local previous=data.v[key]
    local value=mode=="max" and math.max(previous or amount,amount) or mode=="min" and math.min(previous or amount,amount) or
        mode=="set" and amount or (previous or 0)+amount
    if PCS.Number(value) and value~=previous then
        data.v[key]=value;data.revision=data.revision+1
        if data==PCS.db.catalog then PCS.FeedMark("v."..key) end
        if (mode=="max" and (not previous or value>previous)) or (mode=="min" and (not previous or value<previous)) then
            local rowID=key:gsub("^party%.","party_")
            if PCS.rowDefinitions[rowID] then
                local stamp=PCS.CurrentTimestamp()
                if stamp then data.maps.records=data.maps.records or {};data.maps.records[rowID]={value=value,when=stamp} end
            end
        end
    end
end
local integrated={resourceCappedTime=true,castingTime=true,craftingTime=true,channelingTime=true,
    eatingTime=true,drinkingTime=true,reducedManaTime=true}
function PCS.CatalogAdd(key,amount,mode,context)
    PCS.CatalogEach(function(data) PCS.CatalogChange(data,key,amount,mode) end,context)
    if not mode and PCS.Number(amount) and amount~=0 and not integrated[key] and key~="largestIncoming"
        and not key:match("^incoming") then PCS.ArchiveEvent("counter",context,key,amount) end
end
function PCS.CatalogMap(data,map,key,field,amount,mode)
    if not PCS.CatalogText(key) or not PCS.Number(amount) then return end
    local entries=data.maps[map] or {};data.maps[map]=entries
    local row=entries[key] or {};entries[key]=row
    local old=row[field]
    row[field]=mode=="set" and amount or mode=="max" and math.max(old or amount,amount) or (old or 0)+amount
    data.revision=data.revision+1
    if row[field]~=old and data==PCS.db.catalog then PCS.FeedMark("map:"..map) end
end
function PCS.CatalogZone() return PCS.CatalogText(PCS.Read(GetRealZoneText)) or PCS.CatalogText(PCS.Read(GetZoneText)) end
function PCS.CatalogCore(key,amount,context)
    if not PCS.Number(amount) or amount==0 then return end
    local zone=PCS.CatalogZone()
    local grouped=PCS.Read(IsInGroup)
    local mode=grouped==true and "Grouped" or grouped==false and "Solo" or "Unknown Group State"
    local day=PCS.Read(date,"%Y-%m-%d",PCS.CurrentTimestamp())
    local field=key=="experience" and "xp" or key
    PCS.CatalogEach(function(data)
        if zone then PCS.CatalogMap(data,"zones",zone,field,amount) end
        PCS.CatalogMap(data,"contexts",mode,field,amount)
        if PCS.CatalogText(day) then PCS.CatalogMap(data,"days",day,field,amount) end
        if data.snap.gearKey then PCS.CatalogMap(data,"gear",data.snap.gearKey,field,amount) end
    end,context)
end
function PCS.CatalogInitialize()
    PCS.db.catalog=PCS.CatalogClean(PCS.db.catalog) or PCS.CatalogNew()
    if PCS.history then
        for _,scope in ipairs({PCS.history.cumulative,PCS.history.levels[PCS.history.activeLevel]}) do
            if scope then scope.catalog=PCS.CatalogClean(scope.catalog) or PCS.CatalogNew() end
        end
        for _,scope in ipairs(PCS.history.sessions) do if scope.catalog then scope.catalog=PCS.CatalogClean(scope.catalog) end end
        for _,scope in pairs(PCS.history.levels) do if scope.catalog then scope.catalog=PCS.CatalogClean(scope.catalog) end end
    end
    PCS.CatalogEach(function(data,owner) PCS.CatalogSetBase(owner);if PCS.CatalogPrepareWindow then PCS.CatalogPrepareWindow(data) end end)
    for _,name in ipairs({"activity","casts","money","kills","deathState","outgoing","incoming","xpSources"}) do PCS.CatalogEnable(name) end
end
function PCS.CatalogSetBase(owner)
    local data=owner.catalog
    if data and not data.base then
        data.base={}
        data.v.largest=owner.stats.largest or 0;data.v.smallest=owner.stats.smallest
        for _,key in ipairs({"kills","deaths","spellsCast","experience","distance","damageDone","damageTaken","manaSpent","manaRestored","healthRestored"}) do
            data.base[key]=PCS.CatalogCoreValue(owner,key) or 0
        end
    end
end
function PCS.CatalogReset()
    local previous=PCS.db.catalog
    PCS.db.catalog=PCS.CatalogNew()
    if previous then
        local key=previous.snap.gearKey
        if key and previous.maps.gear and previous.maps.gear[key] then
            local old=previous.maps.gear[key]
            PCS.db.catalog.snap.gearKey=key
            PCS.db.catalog.maps.gear={[key]={items=PCS.Copy(old.items),talents=PCS.Copy(old.talents),when=old.when,changes=1,xp=0,kills=0,goldNet=0,online=0}}
        end
    end
    for provider in pairs(providers) do PCS.db.catalog.enabled[provider]=true end
    PCS.CatalogSetBase(PCS.db)
    if PCS.CatalogPrepareWindow then PCS.CatalogPrepareWindow(PCS.db.catalog) end
    if PCS.CatalogResetRuntime then PCS.CatalogResetRuntime() end
end
function PCS.CatalogEnsureLevel(scope)
    if not scope.catalog then scope.catalog=PCS.CatalogNew() end
    PCS.CatalogSetBase(scope)
    if PCS.CatalogPrepareWindow then PCS.CatalogPrepareWindow(scope.catalog) end
    for provider in pairs(providers) do scope.catalog.enabled[provider]=true end
    if PCS.CatalogLevelRuntime then PCS.CatalogLevelRuntime(scope) end
end
local function Core(scope,key)
    scope=scope or PCS.db
    if key=="elapsed" then return scope==PCS.db and PCS.history and PCS.history.liveElapsed or scope.elapsed or scope.money.elapsed end
    if key=="kills" or key=="deaths" then return scope.life[key] end
    if key=="spellsCast" then return scope.spellsCast end
    return scope.totals[key]
end
PCS.CatalogCoreValue=Core
local function Resolve(token,scope,data)
    local area,key=token:match("^(%w+)%.(.+)$")
    if area=="core" then return Core(scope,key) end
    if area=="tracked" then
        local value=Core(scope,key)
        return data and PCS.Number(value) and math.max(0,value-(data.base and data.base[key] or 0)) or nil
    end
    if area=="money" then return (scope or PCS.db).money[key] end
    if not data then return end
    if area=="v" then return data.v[key] or 0 end
    if area=="snap" then return data.snap[key] end
end
function PCS.CatalogMapAmount(field,value)
    if field=="distance" then return PCS.FormatDistance(value) end
    if field=="online" or field=="fightTime" then return PCS.FormatPlayedTime(value) end
    if field=="goldNet" then return PCS.FormatGold(value) end
    return PCS.FormatNumber(value)
end
function PCS.CatalogMapList(data,map,field,id)
    local result={}
    if data and data.maps[map] then
        for name,row in pairs(data.maps[map]) do
            if PCS.Number(row[field]) then
                local value=row[field]
                local source=PCS.rowDefinitions[id] and PCS.rowDefinitions[id].partySource or id
                if source=="killTimeEnemies" or source=="incomingEnemies" or source=="manaEnemies" then
                    value=(row.fights or 0)>0 and value/row.fights or nil
                end
                if PCS.Number(value) then result[#result+1]={name=name,value=value,row=row} end
            end
        end
    end
    table.sort(result,function(a,b) return a.value==b.value and a.name<b.name or a.value>b.value end)
    return result
end
local providerLabels={partyOutgoing="Observed party/raid damage contributions",partySchool="Party/raid attack school feedback",partyCritical="Party/raid critical-strike contributions",partyEnemy="Observed party/raid single-enemy fights",outgoing="Your eligible damage feedback",incoming="Damage and attack outcomes received by you",casts="Your successful spell activations",activity="Observed combat and activity time",
    quest="Confirmed quest turn-ins",xpSources="XP awards matched to source messages",enemyIdentity="Cached public enemy identity",enemyXP="XP awards with an enemy name",enemyFight="Observed single-enemy solo fights",
    moneyLoot="Loot money messages",moneyVendorSales="Vendor buyback changes",moneyVendorPurchases="Merchant purchases",moneyRepairs="Repair transactions",moneyTraining="Trainer purchases",moneyFlights="Flight purchases",
    moneyAuctionFees="Confirmed auction deposits",moneyAuctionProceeds="Auction sale invoices",mailSources="Mail postage",tradeSources="Completed trades",bags="Readable bag contents",itemInfo="Cached item values and types",
    healingSource="Restoration matched to self-consumable uses",manaSource="Mana restored by a matched potion",naturalHealth="Observed passive health gains",naturalMana="Observed passive mana gains",auras="Readable buff and owned target-debuff observations",
    classCasts="Recognized class spell activations",spellDamage="Native player spell totals after combat",petDamage="Native pet-source damage after combat",confirmedDispels="Native player dispels after combat",absorbedDamage="Native shield absorption credited to you",
    craftingMaterials="Confirmed recipe/output and ingredient observations",crafting="Confirmed crafting output",restedBonus="Explicit rested bonus in an XP message",potionReadiness="Health potion inventory and cooldown",cancelReason="Readable self-interruption identity",interruptReason="Readable enemy interruption identity"}
local function ProviderLabel(provider) return providerLabels[provider] or provider:gsub("(%l)(%u)","%1 %2"):gsub("^%l",string.upper) end
local outcomeRows={bestHitStreak=true,bestMissStreak=true,bestCritStreak=true,criticalDrought=true}
function PCS.CatalogReason(id,scope)
    local def=PCS.rowDefinitions[id]
    if not def or not def.catalog then return end
    if PCS.CatalogClassApplicable then local applies,reason=PCS.CatalogClassApplicable(id);if not applies then return reason end end
    local data=(scope or PCS.db).catalog
    if data and data.flags.integrity then return data.flags.integrity end
    if def.partySource and (not data or not data.enabled.partyOutgoing) then return "Party and raid observations were not recorded for this period. Earlier group data cannot be reconstructed." end
    if not data and (def.formula:find("tracked%.") or def.formula:find("v%.") or def.formula:find("snap%.") or def.formula:find("map:") or def.provider) then
        return "This record predates expanded tracking. Earlier observations were not saved."
    end
    if id=="bestXPWindow" and data and not data.snap.xpWindowReady then return "Waiting for one complete five-minute online observation window." end
    if data and def.provider=="itemInfo" and (data.v.pendingItemInfo or 0)>0 then return "Some looted items are waiting for cached item prices/type data. Their counts are retained." end
    if id=="grayBagValue" and data and data.snap.grayBagPending then return "Some bag items have unreadable vendor prices." end
    if def.provider and (not data or not data.enabled[def.provider]) then
        return unavailable[def.provider] or "Waiting for a readable source: "..ProviderLabel(def.provider)..". Unavailable values are not assumed to be zero."
    end
    if data and def.provider and data.flags[def.provider] then return data.flags[def.provider] end
    if data and not outcomeRows[def.partySource or id] then
        local amountFlag=def.provider=="outgoing" and "outgoingAmount" or def.provider=="partyOutgoing" and "partyOutgoingAmount"
        if amountFlag and data.flags[amountFlag] then return data.flags[amountFlag] end
    end
    for dependency in (def.depends or ""):gmatch("[^,]+") do
        local reason
        if scope then reason=PCS.HistoryDesyncReason(scope,dependency) else reason=PCS.RowDesyncReason(dependency) end
        if reason then return "Uses "..dependency..": "..reason end
    end
end
function PCS.CatalogRaw(id,scope)
    local def=PCS.rowDefinitions[id];if not def or not def.catalog then return end
    if PCS.CatalogClassApplicable and not PCS.CatalogClassApplicable(id) then return end
    local data=(scope or PCS.db).catalog
    if data and data.flags.integrity then return end
    if def.provider and (not data or not data.enabled[def.provider]) then return end
    local historicalResidual={distanceUnknown=true,xpOther=true,moneyOtherIn=true,moneyOtherOut=true,otherHealing=true,otherMana=true,unclassifiedDamage=true}
    if not data and def.formula:sub(1,8)=="special:" and not historicalResidual[def.formula:sub(9)] and def.formula~="special:compareSession" and def.formula~="special:compareLevel" and
        def.formula~="special:sessionGold" and def.formula~="special:recentTrend" then return end
    if id=="bestXPWindow" and data and not data.snap.xpWindowReady then return end
    local formula=def.formula
    if formula:sub(1,6)=="party:" then return PCS.PartyRaw(formula:sub(7),data) end
    if formula:sub(1,6)=="ratio:" then
        local numerator,denominator,scale=formula:match("^ratio:([^:]+):([^:]+):([^:]+)$")
        local first,last=Resolve(numerator,scope,data),Resolve(denominator,scope,data)
        if PCS.Number(first) and PCS.Number(last) and last>0 then return first/last*tonumber(scale) end
    elseif formula:sub(1,4)=="map:" then
        local map,field=formula:match("^map:([^:]+):([^:]+)$")
        if not data then return end
        -- A one-line summary needs only the best entry. Sorting and allocating
        -- every item/spell row belongs in the on-demand breakdown report.
        local best,bestValue,total=nil,nil,0
        local source=def.partySource or id
        local average=source=="killTimeEnemies" or source=="incomingEnemies" or source=="manaEnemies"
        for name,row in pairs(data.maps[map] or {}) do
            local value=row[field]
            if PCS.Number(value) then
                if average then value=(row.fights or 0)>0 and value/row.fights or nil end
                if PCS.Number(value) then
                    total=total+value
                    if not best or value>bestValue or value==bestValue and name<best then best,bestValue=name,value end
                end
            end
        end
        if not best then return "None Recorded" end
        if def.id=="spellUsage" then
            local share=total>0 and bestValue/total*100 or 0
            return best.." / "..PCS.FormatNumber(share,1).."%",share
        end
        return best.." / "..PCS.CatalogMapAmount(field,bestValue),bestValue
    elseif formula:sub(1,8)=="special:" then
        if PCS.CatalogSpecial then return PCS.CatalogSpecial(formula:sub(9),scope,data) end
    else return Resolve(formula,scope,data) end
end
function PCS.CatalogValue(id,scope)
    local value,magnitude=PCS.CatalogRaw(id,scope)
    return PCS.CatalogFormatValue(id,value),magnitude or value
end
function PCS.CatalogFormatValue(id,value)
    local def=PCS.rowDefinitions[id]
    if type(value)=="string" then return value end
    if not PCS.Number(value) then return "--" end
    if def.format=="money" then return PCS.FormatGold(value,PCS.db.expandedGold[id]) end
    if def.format=="distance" then return PCS.FormatDistance(value) end
    if def.format=="altitude" then return PCS.FormatAltitude(value) end
    if def.format=="speed" then
        return PCS.FormatNumber(value*(PCS.db.distanceUnits=="metric" and 0.9144 or 3),1)..(PCS.db.distanceUnits=="metric" and " M/s" or " Ft/s")
    end
    if def.format=="time" then return PCS.FormatPlayedTime(value) end
    if def.format=="percent" then return PCS.FormatNumber(value,1).."%" end
    return PCS.FormatNumber(value,def.format=="decimal" and 1 or 0)
end
function PCS.CatalogDetail(id,scope,skipPreview)
    local def=PCS.rowDefinitions[id];local data=(scope or PCS.db).catalog
    if not data then return "Expanded data was not recorded for this period." end
    local text="Expanded tracking began "..PCS.FormatTimestamp(data.started)..". Values use only observations recorded after that time."
    if def.partySource then text=text.."\n"..PCS.PartyDetail(id,scope) end
    if def.format=="altitude" then text=text.."\n"..PCS.AltitudeDetail(id,scope) end
    if def.provider then text=text.." Source: "..ProviderLabel(def.provider).."." end
    if def.format=="map" and not skipPreview then
        local map,field=def.formula:match("^map:([^:]+):([^:]+)$")
        local list=PCS.CatalogMapList(data,map,field,id)
        local total=0;for _,entry in ipairs(list) do total=total+entry.value end
        for i=1,math.min(18,#list) do
            local entry=list[i]
            text=text.."\n"..entry.name..": "..PCS.CatalogMapAmount(field,entry.value)..
                (id=="spellUsage" and total>0 and " ("..PCS.FormatNumber(entry.value/total*100,1).."%)" or "")
        end
        if #list>18 then text=text.."\n"..PCS.FormatNumber(#list-18).." more entries are retained. Use the history detail report for the full list." end
    end
    if id=="xpPerKill" or id=="killsToLevel" then text=text.." Uses actual kill-XP awards matched to XP messages, including shared/pet kill XP where delivered. Quest and exploration XP are excluded. This denominator is separate from the Kills row, which counts your killing blows." end
    if def.parent=="distance" then text=text.." Uses the same accepted coordinate samples or current-speed estimates as Distance Traveled. Elevation and vertical drops use readable coordinates only; speed estimates do not measure vertical travel. Flight paths, vehicles, loading and abrupt coordinate jumps are excluded. Ghost distance overlaps movement modes; unknown mode remains separate." end
    if def.parent=="distance" or id=="averageSpeed" or id=="highestSpeed" then
        local estimated=data and data.v.estimatedDistance
        if PCS.Number(estimated) and estimated>0 then text=text.." This period includes "..PCS.FormatDistance(estimated,true).." estimated from current movement speed." end
    end
    if id=="estimatedLevel60" then text=text.." Rough trend: averages completed, fully timed levels and projects the remaining levels. Future XP requirements, zones and playstyle can change the result substantially." end
    if id=="distanceUnknown" or id=="xpOther" or id=="moneyOtherIn" or id=="moneyOtherOut" or id=="otherHealing" or id=="otherMana" or id=="unclassifiedDamage" then
        text=text.." Residual includes preserved totals from before source breakdowns began and later amounts without a proven breakdown. Earlier data is not assigned to an invented source."
    end
    if def.category=="class" then text=text.." Activation counters count successful recognized spell uses, not the number of projectiles, conjured items or targets affected. Rank matching uses readable localized spell names." end
    if id=="shardsGained" or id=="shardsConsumed" or id=="ammoConsumed" then text=text.." Uses observed inventory-count changes. Transfers, disposal and unobserved intermediate changes can affect this estimate." end
    if id=="fishCaught" then text=text.." Counts items received from a confirmed fishing-loot window, including fishing junk; it does not guess which items are biological fish." end
    if id=="lootFailed" then text=text.." Counts full-inventory error messages from all actions; it does not infer how many items were lost." end
    if id=="castsCanceled" then text=text.." Only interrupted casts explicitly attributed to your own identity qualify. Generic cast-stop events are not counted as proven cancellations." end
    if id=="absorbedDamage" then text=text.." Native shield absorption credited to you can include shields you placed on other players. This is not a measurement of every shield on you." end
    if def.category=="money" then text=text.." Source rows contain positively matched wallet changes. Ambiguous or combined transactions remain Uncategorized. They describe observed wallet gains/losses, not all gross flows inside a netted trade." end
    if def.category=="damage" then text=text.." Live event breakdowns are not invented from native corrected aggregate totals. They can remain incomplete when totals are verified." end
    return text
end
