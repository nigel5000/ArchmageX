local _, PCS = ...
PCS.version = "0.6.83"
PCS.widthMin, PCS.widthMax, PCS.widthStep, PCS.widthDefault = 320, 800, 10, 360
PCS.liveScaleRange = {0.5, 2, 0.05}
PCS.defaultOrder = {"hit", "spellhit", "crit", "spellcrit", "spellsCast", "largest", "smallest", "kills", "deaths",
    "damageDone", "damageTaken", "healthRestored", "manaSpent", "manaRestored", "experience", "xpPerHour", "timeToLevel", "distance", "healthPer5", "manaPer5",
    "goldEarned", "goldLost", "goldNet", "goldPerHour"}

function PCS.IsLiveValueRow(id)
    local def=PCS.rowDefinitions and PCS.rowDefinitions[id]
    return def and def.liveValue==true or false
end

function PCS.Public(value)
    return not (issecretvalue and issecretvalue(value))
end

function PCS.Number(value)
    return PCS.Public(value) and type(value) == "number" and value == value and
        value > -math.huge and value < math.huge
end

function PCS.FormatNumber(value, decimals)
    if not PCS.Number(value) then return "--" end
    local text = string.format("%."..(decimals or 0).."f",value)
    local sign,whole,fraction = text:match("^([%-]?)(%d+)(.*)$")
    if not whole then return text end
    whole = whole:reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,","")
    return sign..whole..fraction
end

function PCS.Read(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, value = pcall(fn, ...)
    if ok and PCS.Public(value) then return value end
end

function PCS.CurrentTimestamp()
    local stamp = PCS.Read(time)
    if not PCS.Number(stamp) or stamp <= 0 then stamp = PCS.Read(GetServerTime) end
    if PCS.Number(stamp) and stamp > 0 then return math.floor(stamp) end
end

function PCS.FormatTimestamp(stamp)
    local text
    if PCS.Number(stamp) and stamp > 0 then
        local format = PCS.db.tracking24Hour and "%m/%d/%Y %H:%M:%S" or "%m/%d/%Y %I:%M:%S %p"
        text = PCS.Read(date, format, stamp)
        if type(text)=="string" and not PCS.db.tracking24Hour then
            text = text:gsub(" 0(%d):"," %1:",1)
        end
    end
    return type(text)=="string" and text or "--"
end

function PCS.TrackingStartText()
    return "Tracking Started "..PCS.FormatTimestamp(PCS.db.trackingStarted)
end

function PCS.ReadAmount(value)
    if not PCS.Public(value) then return end
    if type(value)=="string" then value=tonumber(value) end
    if PCS.Number(value) and value>=0 then return value end
end

local failures = {MISS=true, RESIST=true, DODGE=true, PARRY=true,
    EVADE=true, IMMUNE=true, DEFLECT=true, REFLECT=true}

function PCS.Normalize(event, flags, amount, school)
    if not PCS.Public(event) or type(event) ~= "string" then return nil, "restricted" end
    local known = PCS.Public(flags) and type(flags) == "string"
    local bucket
    if PCS.Number(school) and school >= 1 and school <= 127 and school == math.floor(school) then
        bucket = school == 1 and "physical" or "magic"
    end
    if failures[event] then
        local miss = event == "MISS" and known and flags == "RESIST" and "RESIST" or event
        -- A full resist is a spell failure even when native feedback has no
        -- useful school, or reports its default physical mask.
        if miss == "RESIST" then bucket = "magic" end
        return {landed=false, amount=0, known=false, bucket=bucket, miss=miss}
    end
    if event ~= "WOUND" and event ~= "BLOCK" and event ~= "ABSORB" then return nil end
    if event ~= "WOUND" then return {landed=true, amount=0, known=false, bucket=bucket} end
    if not PCS.Public(amount) then
        -- Forever can hide only the amount. Public outcome metadata remains
        -- useful, but must never be turned into an invented damage value.
        if not known or flags == "RESIST" then return nil, "restricted" end
        if failures[flags] then
            return {landed=false, amount=0, known=false, bucket=bucket, miss=flags}
        end
        local criticalKnown = flags == "" or flags == "CRITICAL" or flags == "GLANCING" or
            flags == "CRUSHING" or flags == "BLOCK_REDUCED"
        if not criticalKnown and flags ~= "ABSORB" and flags ~= "BLOCK" then return nil, "restricted" end
        return {landed=true, amount=0, amountRestricted=true, known=criticalKnown,
            crit=criticalKnown and flags == "CRITICAL", bucket=bucket,
            school=bucket and school or nil}
    end
    if not PCS.Number(amount) or amount < 0 then return nil, "restricted" end
    if amount == 0 then
        if not known then return nil, "restricted" end
        local miss = failures[flags] and flags or nil
        if miss == "RESIST" then bucket = "magic" end
        return {landed=not miss, amount=0, known=false, bucket=bucket, miss=miss}
    end
    return {landed=true, amount=amount, known=known, crit=known and flags == "CRITICAL", bucket=bucket,school=school}
end

local function NewRates()
    return {attempts=0, landed=0, known=0, crits=0}
end

function PCS.NewStats()
    return {attempts=0, landed=0, known=0, crits=0, damageHits=0, damage=0, skipped=0,
        schema=2, physical=NewRates(), magic=NewRates(), unclassified=0, legacyAttempts=0}
end

local function ValidTotals(stats)
    if not PCS.Public(stats) or type(stats) ~= "table" then return false end
    for _, key in ipairs({"attempts", "landed", "known", "crits", "damageHits", "skipped"}) do
        local value = stats[key]
        if not PCS.Number(value) or value < 0 or value ~= math.floor(value) then return false end
    end
    if not PCS.Number(stats.damage) or stats.damage < 0 then return false end
    if stats.landed > stats.attempts or stats.known > stats.landed or stats.crits > stats.known or
        stats.damageHits > stats.landed then return false end
    if stats.damageHits == 0 then return stats.largest == nil and stats.smallest == nil and stats.damage == 0 end
    return PCS.Number(stats.largest) and PCS.Number(stats.smallest) and stats.smallest > 0 and
        stats.smallest <= stats.largest and stats.largest <= stats.damage
end

local function ValidRates(rates)
    if not PCS.Public(rates) or type(rates) ~= "table" then return false end
    for _, key in ipairs({"attempts", "landed", "known", "crits"}) do
        if not PCS.Number(rates[key]) or rates[key] < 0 or rates[key] ~= math.floor(rates[key]) then return false end
    end
    return rates.landed <= rates.attempts and rates.known <= rates.landed and rates.crits <= rates.known
end

function PCS.ValidStats(stats)
    if not ValidTotals(stats) or not PCS.Public(stats.schema) or stats.schema ~= 2 or
        not ValidRates(stats.physical) or not ValidRates(stats.magic) then return false end
    for _, key in ipairs({"unclassified", "legacyAttempts"}) do
        if not PCS.Number(stats[key]) or stats[key] < 0 or stats[key] ~= math.floor(stats[key]) then return false end
    end
    return stats.physical.attempts + stats.magic.attempts + stats.unclassified + stats.legacyAttempts == stats.attempts
end

local function ObserveRates(rates, sample)
    rates.attempts = rates.attempts + 1
    if not sample.landed then return end
    rates.landed = rates.landed + 1
    if sample.known and (sample.amount > 0 or sample.amountRestricted) then
        rates.known = rates.known + 1
        if sample.crit then rates.crits = rates.crits + 1 end
    end
end

function PCS.Observe(stats, sample, context)
    if stats==PCS.stats then
        if PCS.CatalogOutgoing then PCS.CatalogOutgoing(sample,context) end
        if PCS.HistoryObserve then PCS.HistoryObserve(sample,context) end
    end
    ObserveRates(stats, sample)
    if sample.bucket then ObserveRates(stats[sample.bucket], sample)
    else stats.unclassified = stats.unclassified + 1 end
    if stats==PCS.stats then PCS.FeedMark("core.stats") end
    if not sample.landed then return end
    if sample.amount <= 0 then return end
    stats.damageHits, stats.damage = stats.damageHits + 1, stats.damage + sample.amount
    stats.largest = math.max(stats.largest or sample.amount, sample.amount)
    stats.smallest = math.min(stats.smallest or sample.amount, sample.amount)
end

function PCS.HitRate(stats)
    if stats.attempts > 0 then return 100 * (stats.landed / stats.attempts) end
end

function PCS.CritRate(stats)
    if stats.known > 0 then return 100 * (stats.crits / stats.known) end
end

function PCS.LoadSettings()
    if not PCS.Public(PersonalCombatStatsDB) or type(PersonalCombatStatsDB) ~= "table" then PersonalCombatStatsDB = {} end
    local db = PersonalCombatStatsDB
    local defaults = {visible=false, locked=false, paused=false, liveFavoritesOnly=false, liveCumulative=false, liveCurrentLevel=false, scrollingMode=false, feedStandardOrder=false, feedConsolidate=true, feedAlwaysConsolidate=true, feedMergeWindow=1, includeNaturalRegen=false, verifyAfterCombat=true, showSchoolLabels=true, showDesyncColor=true, autoResetOnDesync=false,
        expandedTimeToLevel=true, expandedDistance=true, distanceDecimals=false, tracking24Hour=true, showMinimapButton=true, minimapAngle=220,
        excludeUncategorizedIncome=false,
        distanceUnits="imperial", alpha=0.95, scale=1, width=PCS.widthDefault, liveMaxHeight=680,
        point="CENTER", relativePoint="CENTER", x=-300, y=-110}
    for key,value in pairs(defaults) do
        if not PCS.Public(db[key]) or type(db[key])~=type(value) then db[key]=value end
    end
    if db.livePanelThemeVersion~=1 then
        if db.alpha==0.65 then db.alpha=defaults.alpha end
        db.livePanelThemeVersion=1
    end
    if db.liveCurrentLevel then db.liveCumulative=false end
    if not PCS.Number(db.autoResetHoldSession) or db.autoResetHoldSession<1 or db.autoResetHoldSession~=math.floor(db.autoResetHoldSession) then
        db.autoResetHoldSession=nil
    end
    if not PCS.Number(db.trackingStarted) or db.trackingStarted <= 0 or db.trackingStarted ~= math.floor(db.trackingStarted) then
        -- Older versions did not record a start date; preserve their stats.
        db.trackingStarted = PCS.CurrentTimestamp()
    end
    local limits = {alpha={0,1}, scale=PCS.liveScaleRange, width={PCS.widthMin,PCS.widthMax}, liveMaxHeight={200,1200}, feedMergeWindow={0.1,60}, x={-10000,10000}, y={-10000,10000}}
    for key, range in pairs(limits) do
        if not PCS.Number(db[key]) or db[key] < range[1] or db[key] > range[2] then db[key] = defaults[key] end
    end
    db.width = math.floor(db.width/PCS.widthStep+0.5)*PCS.widthStep
    db.feedMergeWindow=math.floor(db.feedMergeWindow*10+0.5)/10
    if not PCS.Number(db.minimapAngle) then db.minimapAngle=defaults.minimapAngle end
    db.minimapAngle=db.minimapAngle%360
    local points = {TOPLEFT=true, TOP=true, TOPRIGHT=true, LEFT=true, CENTER=true,
        RIGHT=true, BOTTOMLEFT=true, BOTTOM=true, BOTTOMRIGHT=true}
    if not points[db.point] then db.point = defaults.point end
    if not points[db.relativePoint] then db.relativePoint = defaults.relativePoint end
    if not PCS.Public(db.rows) or type(db.rows) ~= "table" then db.rows = {} end
    local hidden=PCS.Public(db.feedHidden) and type(db.feedHidden)=="table" and db.feedHidden or {}
    local favorites=PCS.Public(db.favorites) and type(db.favorites)=="table" and db.favorites or {}
    db.feedHidden={}
    db.favorites={}
    for _,id in ipairs(PCS.defaultOrder) do
        db.feedHidden[id]=PCS.Public(hidden[id]) and hidden[id]==true or false
        if PCS.Public(favorites[id]) and favorites[id]==true then db.favorites[id]=true end
    end
    -- A hidden old combined row becomes two hidden split rows on upgrade.
    if (not PCS.Public(db.rows.spellhit) or type(db.rows.spellhit) ~= "boolean") and
        PCS.Public(db.rows.hit) and type(db.rows.hit) == "boolean" then db.rows.spellhit = db.rows.hit end
    if (not PCS.Public(db.rows.spellcrit) or type(db.rows.spellcrit) ~= "boolean") and
        PCS.Public(db.rows.crit) and type(db.rows.crit) == "boolean" then db.rows.spellcrit = db.rows.crit end
    for _, key in ipairs(PCS.defaultOrder) do
        if not PCS.Public(db.rows[key]) or type(db.rows[key]) ~= "boolean" then
            local def=PCS.rowDefinitions and PCS.rowDefinitions[key]
            db.rows[key]=not def or not def.catalog or ((key=="distanceFoot" or key=="distanceMounted" or key=="distanceSwimming" or key=="distanceUnknown" and PCS.CatalogPublicTable(db.totals) and PCS.Number(db.totals.distance) and db.totals.distance>0) and db.rows.distance==true)
        end
    end
    local order, seen, known = {}, {}, {}
    for _, id in ipairs(PCS.defaultOrder) do known[id] = true end
    if PCS.Public(db.order) and type(db.order) == "table" then
        for i=1,math.max(64,#PCS.defaultOrder+16) do
            local id = db.order[i]
            if PCS.Public(id) and type(id) == "string" and known[id] and not seen[id] then
                order[#order+1], seen[id] = id, true
            end
        end
    end
    for _, id in ipairs(PCS.defaultOrder) do
        if not seen[id] then
            local inserted=false
            if id=="xpPerHour" or id=="timeToLevel" then
                local previous = id=="xpPerHour" and "experience" or "xpPerHour"
                for i, row in ipairs(order) do
                    if row==previous then table.insert(order,i+1,id);inserted=true;break end
                end
            end
            local def=PCS.rowDefinitions and PCS.rowDefinitions[id]
            if not inserted and def and def.parent then
                local after
                for i,row in ipairs(order) do
                    local prior=PCS.rowDefinitions[row]
                    if row==def.parent or prior and prior.parent==def.parent then after=i end
                end
                if after then table.insert(order,after+1,id);inserted=true end
            end
            if not inserted then order[#order+1]=id end
            seen[id]=true
        end
    end
    db.order = order
    local categoryOrder,categorySeen={},{}
    if PCS.CatalogPublicTable(db.categoryOrder) then
        for i=1,#PCS.categories do
            local id=db.categoryOrder[i]
            if PCS.CatalogText(id) and not categorySeen[id] then
                for _,category in ipairs(PCS.categories) do
                    if category.id==id then categoryOrder[#categoryOrder+1]=id;categorySeen[id]=true;break end
                end
            end
        end
    end
    for _,category in ipairs(PCS.categories) do if not categorySeen[category.id] then categoryOrder[#categoryOrder+1]=category.id end end
    db.categoryOrder=categoryOrder
    if not PCS.Public(db.expandedGold) or type(db.expandedGold)~="table" then db.expandedGold={} end
    for _,id in ipairs({"goldEarned","goldLost","goldNet","goldPerHour"}) do
        if not PCS.Public(db.expandedGold[id]) or type(db.expandedGold[id])~="boolean" then db.expandedGold[id]=false end
    end
    for _,def in ipairs(PCS.catalogDefinitions or {}) do
        if def.format=="money" and (not PCS.Public(db.expandedGold[def.id]) or type(db.expandedGold[def.id])~="boolean") then db.expandedGold[def.id]=false end
    end
    local cooldowns={}
    if PCS.CatalogPublicTable(db.majorCooldownSpells) then
        for id,value in pairs(db.majorCooldownSpells) do
            if PCS.CatalogText(id) and id:match("^%d+$") and PCS.Public(value) and value==true then cooldowns[id]=true end
        end
    end
    db.majorCooldownSpells=cooldowns
    if db.distanceUnits~="imperial" and db.distanceUnits~="metric" then db.distanceUnits="imperial" end
    if PCS.CleanAltitudeSettings then PCS.CleanAltitudeSettings(db) end
    if not PCS.Number(db.spellsCast) or db.spellsCast < 0 or db.spellsCast ~= math.floor(db.spellsCast) then
        db.spellsCast = 0
    end
    if not PCS.Public(db.totals) or type(db.totals) ~= "table" then db.totals = {} end
    for _, key in ipairs({"damageTaken", "healthRestored", "manaSpent", "manaRestored", "experience", "distance"}) do
        if not PCS.Number(db.totals[key]) or db.totals[key] < 0 then db.totals[key] = 0 end
    end
    if not ValidTotals(db.stats) then db.stats = PCS.NewStats()
    elseif not PCS.ValidStats(db.stats) then
        -- 0.1.0 saved combined totals but no school data. Preserve its records
        -- and totals; never invent a retroactive melee/spell classification.
        db.stats.schema, db.stats.physical, db.stats.magic = 2, NewRates(), NewRates()
        db.stats.unclassified, db.stats.legacyAttempts = 0, db.stats.attempts
    end
    if not PCS.Number(db.totals.damageDone) or db.totals.damageDone<0 then db.totals.damageDone=db.stats.damage end
    -- Keep life counters separate from damage samples so sample validation,
    -- grouping and pets cannot erase or pause them.
    if not PCS.Public(db.life) or type(db.life) ~= "table" then db.life = {} end
    local life = db.life
    for _, key in ipairs({"kills", "deaths"}) do
        if not PCS.Number(life[key]) or life[key] < 0 or life[key] ~= math.floor(life[key]) then life[key] = 0 end
    end
    if not PCS.Public(life.dead) or type(life.dead) ~= "boolean" then
        -- Installing for the first time while already a ghost is not a new death.
        life.dead = PCS.Read(UnitIsDeadOrGhost, "player") == true
    end
    PCS.life = life
    PCS.db, PCS.stats = db, db.stats
end
