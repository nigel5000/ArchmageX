local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("PersonalCombatStats") or _AMX
local xpWindows=setmetatable({},{__mode="k"})
local function Ratio(first,last,scale)
    if PCS.Number(first) and PCS.Number(last) and last>0 then return first/last*(scale or 1) end
end
local function Count(entries) local count=0;for _ in pairs(entries or {}) do count=count+1 end;return count end
local function Online(scope) return PCS.CatalogCoreValue(scope,"elapsed") or 0 end
local function Summary(scope)
    if not scope then return "No Earlier Record" end
    return PCS.FormatNumber(scope.totals.experience).." XP / "..PCS.FormatGold(scope.money.earned-scope.money.lost).." / "..PCS.FormatNumber(scope.life.kills).." Kills"
end
local function PreviousSession(scope)
    local sessions=PCS.history.sessions
    if scope and scope.id then
        for i,entry in ipairs(sessions) do if entry.id==scope.id then return sessions[i-1] end end
    else return sessions[#sessions] end
end
local function Comparison(scope,previous)
    if not previous then return "No Earlier Record" end
    scope=scope or PCS.db
    local function Delta(value) return (value>0 and "+" or "")..PCS.FormatNumber(value) end
    return "XP "..Delta(scope.totals.experience-previous.totals.experience).." / Kills "..Delta(scope.life.kills-previous.life.kills)..
        " / Gold "..PCS.FormatGold((scope.money.earned-scope.money.lost)-(previous.money.earned-previous.money.lost))
end
function PCS.CatalogPrepareWindow(data)
    if not xpWindows[data] then xpWindows[data]={start=data.v.online or 0,events={}} end
end
function PCS.CatalogXPWindow(amount,context)
    PCS.CatalogEach(function(data)
        local window=xpWindows[data]
        if not window then window={start=data.v.online or 0,events={}};xpWindows[data]=window end
        window.events[#window.events+1]={at=data.v.online or 0,amount=amount}
    end,context)
end
function PCS.CatalogViewTick()
    for _,entry in ipairs(PCS.CatalogScopes()) do
        local data=entry.data;local window=xpWindows[data]
        if window then
            local now=data.v.online or 0
            while window.events[1] and now-window.events[1].at>300 do table.remove(window.events,1) end
            if now-window.start>=300-0.000001 then
                data.snap.xpWindowReady=true
                local total=0;for _,event in ipairs(window.events) do total=total+event.amount end
                PCS.CatalogChange(data,"bestXPWindow",total*12,"max")
            end
        end
    end
end
local function DaySummary(data,period)
    if not data then return end
    local stamp=PCS.CurrentTimestamp();if not stamp then return end
    local today=PCS.Read(date,"%Y-%m-%d",stamp);if not PCS.CatalogText(today) then return end
    local allowed={}
    if period=="week" then
        local distinct=0
        for i=0,8 do
            local key=PCS.Read(date,"%Y-%m-%d",stamp-i*86400)
            if PCS.CatalogText(key) and not allowed[key] then allowed[key]=true;distinct=distinct+1;if distinct==7 then break end end
        end
    end
    local xp,gold,kills=0,0,0
    for key,row in pairs(data.maps.days or {}) do
        if period=="today" and key==today or period=="week" and allowed[key] or period=="month" and key:sub(1,7)==today:sub(1,7) then
            xp=xp+(row.xp or 0);gold=gold+(row.goldNet or 0);kills=kills+(row.kills or 0)
        end
    end
    return PCS.FormatNumber(xp).." XP / "..PCS.FormatGold(gold).." / "..PCS.FormatNumber(kills).." Kills"
end
function PCS.CatalogSpecial(key,scope,data)
    scope=scope or PCS.db
    local v=data and data.v or {}
    if key=="currentAltitude" or key=="averageAltitude" then return PCS.AltitudeRaw(key,scope)
    elseif key=="distanceUnknown" then return math.max(0,scope.totals.distance-(v.distanceFoot or 0)-(v.distanceMounted or 0)-(v.distanceSwimming or 0))
    elseif key=="xpOther" then return math.max(0,scope.totals.experience-(v.xpQuests or 0)-(v.xpKills or 0)-(v.xpExploration or 0))
    elseif key=="moneyOtherIn" then return math.max(0,scope.money.earned-(v.moneyLoot or 0)-(v.moneyQuests or 0)-(v.moneyVendorSales or 0)-(v.moneyAuctionProceeds or 0)-(v.moneyTradeIn or 0))
    elseif key=="moneyOtherOut" then return math.max(0,scope.money.lost-(v.moneyVendorPurchases or 0)-(v.moneyRepairs or 0)-(v.moneyTraining or 0)-(v.moneyFlights or 0)-(v.moneyAuctionFees or 0)-(v.moneyPostage or 0)-(v.moneyTradeOut or 0))
    elseif key=="unclassifiedDamage" then
        local total=v.schoolMixed or 0
        for _,mask in ipairs({1,2,4,8,16,32,64}) do total=total+(v["school"..mask] or 0) end
        return math.max(0,scope.totals.damageDone-total)
    elseif key=="killsToLevel" then
        local remaining=data and data.snap.xpRemaining
        local xpPerKill=Ratio(v.xpKills,v.killXPAwards)
        if PCS.Number(remaining) and xpPerKill and xpPerKill>0 then return math.ceil(remaining/xpPerKill) end
    elseif key=="level60" then
        local current=data and data.snap.level;if not PCS.Number(current) then return end
        if current>=60 then return 0 end
        local total,count=0,0
        for _,level in pairs(PCS.history.levels) do
            if level.completed and not level.partialTime and PCS.Number(level.played) then total=total+level.played;count=count+1 end
        end
        local remaining=scope==PCS.db and PCS.TimeToNextLevel() or scope.timeToLevel
        if count>0 and PCS.Number(remaining) then return remaining+math.max(0,59-current)*total/count end
    elseif key=="sinceDeath" then
        if v.lastDeathOnline then return math.max(0,(v.online or 0)-v.lastDeathOnline) end
    elseif key=="avoidance" then return Ratio((v.incomingDodges or 0)+(v.incomingParries or 0)+(v.incomingBlocks or 0),v.incomingAttempts,100)
    elseif key=="otherHealing" then return math.max(0,scope.totals.healthRestored-(v.bandageHealing or 0)-(v.potionHealing or 0)-(v.naturalIncludedHealth or 0))
    elseif key=="otherMana" then return math.max(0,scope.totals.manaRestored-(v.potionMana or 0)-(v.naturalIncludedMana or 0))
    elseif key=="itemTypes" then return Count(data and data.maps.items)
    elseif key=="zones" then return Count(data and data.maps.zones)
    elseif key=="rares" then return Count(data and data.maps.rares)
    elseif key=="reputationETA" then
        local faction=data and data.snap.watchedFaction
        local row=faction and data.maps.reputation and data.maps.reputation[faction]
        local rate=row and Ratio(row.points,v.online)
        if rate and rate>0 and PCS.Number(data.snap.reputationRemaining) then return data.snap.reputationRemaining/rate end
    elseif key=="bestXPZone" or key=="bestGoldZone" then
        local best,bestRate
        for name,row in pairs(data and data.maps.zones or {}) do
            if (row.online or 0)>=60 then
                local rate=(key=="bestXPZone" and (row.xp or 0) or (row.goldNet or 0))/row.online*3600
                if not bestRate or rate>bestRate then best,bestRate=name,rate end
            end
        end
        if best then return best.." / "..(key=="bestXPZone" and PCS.FormatNumber(bestRate).." XP/h" or PCS.FormatGold(bestRate).."/h"),bestRate end
    elseif key=="compareSession" then return Comparison(scope,PreviousSession(scope))
    elseif key=="compareLevel" then
        local level=scope.level or PCS.history.activeLevel
        return Comparison(scope,level and PCS.history.levels[level-1])
    elseif key=="today" or key=="week" or key=="month" then return DaySummary(data,key)
    elseif key=="sessionGold" then
        local total,count=0,0
        for _,record in ipairs(PCS.history.sessions) do total=total+record.money.earned-record.money.lost;count=count+1 end
        return Ratio(total,count)
    elseif key=="recentTrend" then
        local sessions=PCS.history.sessions;local xp,gold,kills,count=0,0,0,0
        for index=math.max(1,#sessions-4),#sessions do
            local record=sessions[index];xp=xp+record.totals.experience;gold=gold+record.money.earned-record.money.lost;kills=kills+record.life.kills;count=count+1
        end
        if count>0 then return PCS.FormatNumber(xp/count).." XP / "..PCS.FormatGold(gold/count).." / "..PCS.FormatNumber(kills/count).." Kills Avg." end
        return "No Saved Sessions"
    elseif key=="personalBests" then
        local best
        for _,id in ipairs({"largest","smallest","bestDamage5","bestDamage30","largestXPAward","bestXPWindow","bestKillStreak","longestFight"}) do
            local record=data and data.maps.records and data.maps.records[id]
            local def=PCS.rowDefinitions[id]
            if record and def and (not best or record.when>best.when) then best={def=def,when=record.when,value=record.value} end
        end
        if best then return best.def.name..": "..PCS.FormatNumber(best.value).." / "..PCS.FormatTimestamp(best.when) end
        return "No New Records"
    end
end
function PCS.ShowCatalogReport(id,scope)
    local def=PCS.rowDefinitions[id];if not def then return end
    scope=scope or PCS.db
    local data=scope.catalog
    local lines={def.name,PCS.CatalogDetail(id,scope,true),""}
    local reason=PCS.CatalogReason(id,scope)
    if reason then lines[#lines+1]="Coverage: "..reason;lines[#lines+1]="" end
    if data and def.format=="map" then
        local map,field=def.formula:match("^map:([^:]+):([^:]+)$")
        local entries=PCS.CatalogMapList(data,map,field,id)
        local total=0;for _,entry in ipairs(entries) do total=total+entry.value end
        for _,entry in ipairs(entries) do
            lines[#lines+1]=entry.name..": "..PCS.CatalogMapAmount(field,entry.value)..
                (id=="spellUsage" and total>0 and " ("..PCS.FormatNumber(entry.value/total*100,1).."%)" or "")
            if map=="gear" then
                for _,link in ipairs(entry.row.items or {}) do lines[#lines+1]="  "..link end
                for _,talent in ipairs(entry.row.talents or {}) do lines[#lines+1]="  "..talent end
            end
            if map=="gear" or map=="zones" or map=="contexts" then
                lines[#lines+1]="  XP: "..PCS.FormatNumber(entry.row.xp or 0).."; Kills: "..PCS.FormatNumber(entry.row.kills or 0)..
                    "; Net Gold: "..PCS.FormatGold(entry.row.goldNet or 0,true).."; Time: "..PCS.FormatPlayedTime(entry.row.online or 0)
                local seconds=entry.row.online or 0
                if seconds>0 then
                    lines[#lines+1]="  XP/hour: "..PCS.FormatNumber((entry.row.xp or 0)/seconds*3600)..
                        "; Net Gold/hour: "..PCS.FormatGold((entry.row.goldNet or 0)/seconds*3600,true)..
                        "; Damage: "..PCS.FormatNumber(entry.row.damageDone or 0).."; Damage Taken: "..PCS.FormatNumber(entry.row.damageTaken or 0)
                end
            end
        end
    elseif id=="personalBests" and data then
        for key,record in pairs(data.maps.records or {}) do
            lines[#lines+1]=(PCS.rowDefinitions[key] and PCS.rowDefinitions[key].name or key)..": "..PCS.FormatNumber(record.value).." / "..PCS.FormatTimestamp(record.when)
        end
    else lines[#lines+1]=PCS.StatValue(id,scope) end
    PCS.ShowReport(table.concat(lines,"\n"),def.name)
end

function PCS.ShowMoneyAudit()
    PCS.PollMoney()
    local history=PCS.history
    local lines={"Wallet: "..PCS.FormatGold(PCS.Read(GetMoney),true),
        "Each line lists gross wallet gains and losses and the portion without a matched source."}
    local function Add(label,scope,always)
        local earned,lost=scope.money.earned,scope.money.lost
        if not always and earned==0 and lost==0 then return end
        local income=PCS.CatalogRaw("moneyOtherIn",scope)
        local spending=PCS.CatalogRaw("moneyOtherOut",scope)
        lines[#lines+1]=("%s | Earned: %s | Lost: %s | Uncategorized in: %s | Uncategorized out: %s")
            :format(label,PCS.FormatGold(earned,true),PCS.FormatGold(lost,true),
                PCS.FormatGold(income,true),PCS.FormatGold(spending,true))
    end
    lines[#lines+1]="\nTotals"
    Add("Cumulative",history.cumulative,true)
    Add("Live since "..PCS.FormatTimestamp(PCS.db.trackingStarted),PCS.db,true)
    lines[#lines+1]="\nSaved sessions"
    for _,scope in ipairs(history.sessions) do
        Add("Session "..scope.id.." ("..PCS.FormatTimestamp(scope.started)..")",scope)
    end
    local levels={}
    for level in pairs(history.levels) do levels[#levels+1]=level end
    table.sort(levels)
    lines[#lines+1]="\nBy level"
    for _,level in ipairs(levels) do Add("Level "..level,history.levels[level]) end
    PCS.ShowReport(table.concat(lines,"\n"),"Gold Tracking Audit")
end
