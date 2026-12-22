local ADDON, _AMX = ...; local G = _AMX and _AMX.Module and _AMX.Module("GreedIsGood") or _AMX
G.title = "Greed is Good"
G.version = "0.1.6"

G.POPOUT_BASE_W = 320
G.POPOUT_BASE_H = 180
G.TIMEFRAMES = { 60, 300, 900, 1800, 3600 }
G.TIMEFRAME_LABELS = { [60] = "1m", [300] = "5m", [900] = "15m", [1800] = "30m", [3600] = "1h" }

local BASE_TF = 60
local MAX_BASE_CANDLES = 720
local MAX_CANDLES = 240
local MAX_HISTORY = 40
local PRICE_CACHE_TTL = 60

local unpack = unpack or table.unpack

function G.Public(v) return not (issecretvalue and issecretvalue(v)) end
function G.Table(v) return G.Public(v) and type(v) == "table" end
function G.Text(v) return G.Public(v) and type(v) == "string" end
function G.Number(v)
    return G.Public(v) and type(v) == "number" and v == v and v > -math.huge and v < math.huge
end
function G.Clamp(v, lo, hi)
    if not G.Number(v) then return lo end
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end
function G.Snap(v, step, lo, hi)
    if not G.Number(v) then return lo end
    local snapped = math.floor(v / step + 0.5) * step
    return G.Clamp(snapped, lo, hi)
end

function G.Read(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c, d, e, f, g, h, i, j, k = pcall(fn, ...)
    if ok and G.Public(a) then return a, b, c, d, e, f, g, h, i, j, k end
end

function G.Say(msg)
    if DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage("|cffe82127Greed is Good:|r " .. tostring(msg or ""))
    end
end

function G.FormatNumber(n)
    if not G.Number(n) then return "0" end
    local neg = n < 0
    local whole = tostring(math.floor(math.abs(n) + 0.5))
    whole = whole:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
    return (neg and "-" or "") .. whole
end

function G.FormatGold(copper, compact)
    if not G.Number(copper) then return "--" end
    local neg = copper < -0.5
    local amt = math.floor(math.abs(copper) + 0.5)
    local gold = math.floor(amt / 10000)
    local silver = math.floor((amt % 10000) / 100)
    local cop = amt % 100
    local sign = neg and "-" or ""
    if compact then
        if gold >= 1000 then
            return string.format("%s%.1fk", sign, amt / 10000000)
        elseif gold >= 10 then
            return string.format("%s%dg", sign, math.floor(amt / 10000 + 0.5))
        elseif gold >= 1 then
            return string.format("%s%dg %ds", sign, gold, silver)
        elseif silver >= 1 then
            return string.format("%s%ds", sign, silver)
        else
            return string.format("%s%dc", sign, cop)
        end
    end
    if gold > 0 then
        return string.format("%s%sg %02ds", sign, G.FormatNumber(gold), silver)
    elseif silver > 0 then
        return string.format("%s%ds %02dc", sign, silver, cop)
    else
        return string.format("%s%dc", sign, cop)
    end
end

function G.FormatHeroValue(copper, showDecimals)
    if not G.Number(copper) then return "0g" end
    local neg = copper < -0.5
    local absCopper = math.abs(copper)
    local sign = neg and "-" or ""
    if absCopper < 0.5 then return "0g" end
    if absCopper >= 10000 then
        local g = absCopper / 10000
        if g >= 10000 then
            return string.format("%s%.1fk", sign, g / 1000)
        elseif showDecimals then
            local s = string.format("%.1f", g):gsub("%.0$", "")
            return sign .. s .. "g"
        else
            return sign .. G.FormatNumber(math.floor(g + 0.5)) .. "g"
        end
    elseif absCopper >= 100 then
        return sign .. tostring(math.floor(absCopper / 100 + 0.5)) .. "s"
    else
        return sign .. tostring(math.floor(absCopper + 0.5)) .. "c"
    end
end

function G.FormatAxisGold(copper)
    if not G.Number(copper) then return "0g" end
    local neg = copper < -0.5
    local absCopper = math.abs(copper)
    local sign = neg and "-" or ""
    if absCopper < 50 then return "0g" end
    if absCopper >= 10000000 then
        return string.format("%s%.1fk", sign, absCopper / 10000000)
    elseif absCopper >= 100000 then
        return string.format("%s%dg", sign, math.floor(absCopper / 10000 + 0.5))
    elseif absCopper >= 10000 then
        local s = string.format("%.1f", absCopper / 10000):gsub("%.0$", "")
        return sign .. s .. "g"
    else
        return string.format("%s%ds", sign, math.floor(absCopper / 100 + 0.5))
    end
end

function G.FormatDuration(sec)
    if not G.Number(sec) or sec < 0 then return "0s" end
    sec = math.floor(sec)
    if sec >= 3600 then
        return string.format("%dh %02dm", math.floor(sec / 3600), math.floor((sec % 3600) / 60))
    elseif sec >= 60 then
        return string.format("%dm %02ds", math.floor(sec / 60), sec % 60)
    else
        return sec .. "s"
    end
end

local DEFAULTS = {
    popoutOpen = true,
    popoutScale = 1.0,
    popoutWidthPct = 100,
    popoutHeightPct = 100,
    locked = false,
    pos = nil,
    fullPos = nil,

    heroFontSize = 32,
    heroPadX = 10,
    heroPadY = 8,
    heroDecimals = false,
    heroSubline = true,

    chartMode = "candles",
    fancyCandles = true,
    metric = "gph",
    timeframe = 300,
    showForecast = true,
    showCone = true,
    showEMA = true,
    showVolume = true,
    showGrid = true,
    showCrosshair = true,

    valuationMode = "combined",
    useAuctionator = true,
    subtractAHCut = true,
    useDisenchant = false,
    maxAuctionAgeDays = 14,
    pauseOnAFK = true,
    resetOnLogin = true,
    promptInstanceReset = true,
    ignoreBankTransfers = true,
    ignoreMailTradeTransfers = false,
    dampenOutliers = true,
    outlierGold = 25,
}

local function NowStamp()
    return G.Read(time) or 0
end

local function NowClock()
    return G.Read(GetTime) or 0
end

local function CurrentZoneLabel()
    local z = G.Read(GetRealZoneText)
    if G.Text(z) and z ~= "" then return z end
    return "Azeroth"
end

local function NewSession()
    local now = NowStamp()
    return {
        startedAt = now,
        zone = CurrentZoneLabel(),
        activeElapsed = 0,
        paused = false,
        coinNet = 0,
        coinEarned = 0,
        coinSpent = 0,
        lootNet = 0,
        candles = {},
        baseCandles = {},
        points = { { t = 0, v = 0 } },
        items = {},
        costBasis = {},
    }
end

local function RecordPoint(sess, t, v)
    if not sess then return end
    if type(sess.points) ~= "table" then sess.points = { { t = 0, v = 0 } } end
    local pts = sess.points
    local last = pts[#pts]
    if last and math.abs((last.t or 0) - t) < 0.5 then
        last.v = v
    else
        pts[#pts + 1] = { t = t, v = v }
        if #pts > MAX_CANDLES then
            -- Thin older points by dropping every second point in the first half
            local compact = {}
            local half = math.floor(#pts * 0.5)
            for i = 1, half, 2 do compact[#compact + 1] = pts[i] end
            for i = half + 1, #pts do compact[#compact + 1] = pts[i] end
            sess.points = compact
        end
    end
end

local function EnsureDB()
    if type(GreedIsGoodDB) ~= "table" then GreedIsGoodDB = {} end
    local db = GreedIsGoodDB
    for k, v in pairs(DEFAULTS) do
        if db[k] == nil then db[k] = v end
    end
    db.popoutScale = G.Snap(db.popoutScale, 0.05, 0.50, 2.50)
    db.popoutWidthPct = G.Snap(db.popoutWidthPct, 5, 60, 300)
    db.popoutHeightPct = G.Snap(db.popoutHeightPct, 5, 60, 300)
    db.heroFontSize = G.Snap(db.heroFontSize, 1, 16, 64)
    db.heroPadX = G.Snap(db.heroPadX, 1, 0, 60)
    db.heroPadY = G.Snap(db.heroPadY, 1, 0, 60)
    if db.chartMode ~= "line" and db.chartMode ~= "candles" then db.chartMode = "candles" end
    if db.metric ~= "gph" and db.metric ~= "net" then db.metric = "gph" end
    if not G.TIMEFRAME_LABELS[db.timeframe] then db.timeframe = 300 end
    if db.valuationMode ~= "combined" and db.valuationMode ~= "liquid" then db.valuationMode = "combined" end
    db.outlierGold = G.Clamp(db.outlierGold or 25, 1, 10000)
    db.maxAuctionAgeDays = G.Clamp(db.maxAuctionAgeDays or 14, 1, 365)
    if type(db.history) ~= "table" then db.history = {} end
    if type(db.session) ~= "table" or type(db.session.candles) ~= "table" then
        db.session = NewSession()
    end
    if type(db.session.items) ~= "table" then db.session.items = {} end
    if type(db.session.costBasis) ~= "table" then db.session.costBasis = {} end
    if type(db.session.baseCandles) ~= "table" then
        local bc = {}
        for i, c in ipairs(db.session.candles) do
            bc[i] = {
                t = c.t or 0, o = c.o or 0, h = c.h or 0, l = c.l or 0, c = c.c or 0,
                vol = c.vol or 0, topItem = c.topItem, topVal = c.topVal,
            }
        end
        db.session.baseCandles = bc
    end
    if type(db.session.points) ~= "table" or #db.session.points == 0 then
        local pts = { { t = 0, v = 0 } }
        for _, c in ipairs(db.session.candles) do
            pts[#pts + 1] = { t = (c.t or 0) + (db.timeframe or 300), v = c.c or 0 }
        end
        db.session.points = pts
    end
    G.db = db
    return db
end
G.EnsureDB = EnsureDB

-- Pricing waterfall with 60s in-memory cache
local priceCache = {}

function G.ClearPriceCache()
    priceCache = {}
end

local function GetItemSellPrice(link, itemID)
    local key = link or itemID
    if not key then return 0, nil, nil, nil end
    if C_Item and type(C_Item.GetItemInfo) == "function" then
        local name, _, quality, _, _, _, _, _, _, icon, sellPrice, _, _, bindType = G.Read(C_Item.GetItemInfo, key)
        return (G.Number(sellPrice) and sellPrice or 0), name, icon, bindType, quality
    elseif type(GetItemInfo) == "function" then
        local name, _, quality, _, _, _, _, _, _, icon, sellPrice, _, _, bindType = G.Read(GetItemInfo, key)
        return (G.Number(sellPrice) and sellPrice or 0), name, icon, bindType, quality
    end
    return 0, nil, nil, nil, nil
end

function G.PriceItem(link, itemID, isSoulbound)
    local db = G.db or EnsureDB()
    local cacheKey = tostring(link or itemID or "") .. ":" .. (isSoulbound and "1" or "0")
    local now = NowClock()
    local cached = priceCache[cacheKey]
    if cached and (now - cached.at) < PRICE_CACHE_TTL then
        return cached.price, cached.source, cached.name, cached.icon
    end

    local vendorPrice, name, icon, bindType, quality = GetItemSellPrice(link, itemID)
    local soulbound = (isSoulbound == true) or (bindType == 1) or (bindType == 4)
    local price = vendorPrice
    local source = "Vendor"

    local auc = Auctionator and Auctionator.API and Auctionator.API.v1
    if auc then
        if soulbound then
            if db.useDisenchant and (not quality or quality >= 2) then
                local de
                if link and type(auc.GetDisenchantPriceByItemLink) == "function" then
                    de = G.Read(auc.GetDisenchantPriceByItemLink, "GreedIsGood", link)
                elseif itemID and type(auc.GetDisenchantPriceByItemID) == "function" then
                    de = G.Read(auc.GetDisenchantPriceByItemID, "GreedIsGood", itemID)
                end
                if G.Number(de) and de > price then
                    price = math.floor(de + 0.5)
                    source = "DE"
                end
            end
        elseif db.useAuctionator then
            local ahPrice
            if link and type(auc.GetAuctionPriceByItemLink) == "function" then
                ahPrice = G.Read(auc.GetAuctionPriceByItemLink, "GreedIsGood", link)
            end
            if (not G.Number(ahPrice) or ahPrice <= 0) and itemID and type(auc.GetAuctionPriceByItemID) == "function" then
                ahPrice = G.Read(auc.GetAuctionPriceByItemID, "GreedIsGood", itemID)
            end
            if G.Number(ahPrice) and ahPrice > 0 then
                local ageOK = true
                if itemID and type(auc.GetAuctionAgeByItemID) == "function" then
                    local age = G.Read(auc.GetAuctionAgeByItemID, "GreedIsGood", itemID)
                    if G.Number(age) and age > (db.maxAuctionAgeDays or 14) then
                        ageOK = false
                    end
                end
                if ageOK then
                    local netAH = db.subtractAHCut and math.floor(ahPrice * 0.95 + 0.5) or math.floor(ahPrice + 0.5)
                    if netAH > price then
                        price = netAH
                        source = "AH"
                    end
                end
            end
        end
    end

    priceCache[cacheKey] = { price = price, source = source, name = name, icon = icon, at = now }
    return price, source, name, icon
end

-- Bag snapshot engine (zero-double-count two-ledger tracking)
local lastMoney = nil
local lastBagValue = nil
local lastBagItems = nil
local transferDepth = 0
local transferDirty = false
local activeWindows = {}
local tickClock = nil
local bagScanPending = false
local loginBagSettleUntil = 0

local function ScanBags()
    local total = 0
    local items = {}
    local numSlotsFn = C_Container and C_Container.GetContainerNumSlots
    local infoFn = C_Container and C_Container.GetContainerItemInfo
    if type(numSlotsFn) ~= "function" or type(infoFn) ~= "function" then
        return 0, items
    end
    for bag = 0, 4 do
        local slots = G.Read(numSlotsFn, bag)
        if G.Number(slots) and slots > 0 then
            for slot = 1, slots do
                local info = G.Read(infoFn, bag, slot)
                if G.Table(info) and G.Number(info.itemID) and G.Number(info.stackCount) and info.stackCount > 0 then
                    local link = G.Text(info.hyperlink) and info.hyperlink or nil
                    local bound = info.isBound == true
                    local unitPrice, source, name, icon = G.PriceItem(link, info.itemID, bound)
                    local key = tostring(info.itemID) .. ":" .. (bound and "b" or "t")
                    local entry = items[key]
                    if not entry then
                        entry = {
                            itemID = info.itemID,
                            link = link,
                            name = name or (link and link:match("%[(.-)%]")) or ("Item " .. info.itemID),
                            icon = icon or info.iconFileID,
                            count = 0,
                            unitPrice = unitPrice,
                            source = source,
                            value = 0,
                        }
                        items[key] = entry
                    end
                    entry.count = entry.count + info.stackCount
                    entry.value = entry.value + unitPrice * info.stackCount
                    total = total + unitPrice * info.stackCount
                end
            end
        end
    end
    return total, items
end

function G.BaselineLedgers()
    local m = G.Read(GetMoney)
    if G.Number(m) then lastMoney = m end
    lastBagValue, lastBagItems = ScanBags()
    transferDirty = false
    loginBagSettleUntil = 0
end

function G.SessionNet(sess, valuationMode)
    if not sess then return 0 end
    local mode = valuationMode or (G.db and G.db.valuationMode) or "combined"
    if mode == "liquid" then
        return sess.coinNet or 0
    end
    return (sess.coinNet or 0) + (sess.lootNet or 0)
end

local function EnsureActiveCandle(sess, netVal)
    local tf = BASE_TF
    if type(sess.baseCandles) ~= "table" then sess.baseCandles = {} end
    local candles = sess.baseCandles
    local elapsed = sess.activeElapsed or 0
    local bucketStart = math.floor(elapsed / tf) * tf
    local cur = candles[#candles]
    if not cur then
        cur = { t = bucketStart, o = netVal, h = netVal, l = netVal, c = netVal, vol = 0, topItem = nil }
        candles[1] = cur
        return cur
    end
    if bucketStart > cur.t then
        -- Close gaps cleanly if elapsed jumped multiple 1m buckets
        local prevClose = cur.c
        local nextT = cur.t + tf
        while nextT < bucketStart do
            candles[#candles + 1] = { t = nextT, o = prevClose, h = prevClose, l = prevClose, c = prevClose, vol = 0 }
            nextT = nextT + tf
        end
        cur = { t = bucketStart, o = prevClose, h = math.max(prevClose, netVal), l = math.min(prevClose, netVal), c = netVal, vol = 0 }
        candles[#candles + 1] = cur
        while #candles > MAX_BASE_CANDLES do
            table.remove(candles, 1)
        end
    else
        if netVal > cur.h then cur.h = netVal end
        if netVal < cur.l then cur.l = netVal end
        cur.c = netVal
    end
    return cur
end

function G.GetCandles(sess, tf)
    sess = sess or G.GetActiveSession()
    tf = G.Number(tf) and tf >= BASE_TF and tf or ((G.db and G.db.timeframe) or 300)
    local src = (sess and type(sess.baseCandles) == "table" and #sess.baseCandles > 0) and sess.baseCandles
        or (sess and sess.candles) or {}
    local n = #src
    if n == 0 then return {} end
    if tf == BASE_TF then
        return src
    end
    local out = {}
    local cur, curBucket = nil, nil
    for i = 1, n do
        local b = src[i]
        local bStart = math.floor((b.t or 0) / tf) * tf
        if not cur or bStart ~= curBucket then
            cur = {
                t = bStart,
                o = b.o or 0,
                h = b.h or 0,
                l = b.l or 0,
                c = b.c or 0,
                vol = b.vol or 0,
                topItem = b.topItem,
                topVal = b.topVal or 0,
            }
            curBucket = bStart
            out[#out + 1] = cur
        else
            if (b.h or 0) > cur.h then cur.h = b.h end
            if (b.l or 0) < cur.l then cur.l = b.l end
            cur.c = b.c or 0
            cur.vol = cur.vol + (b.vol or 0)
            if b.topItem and (b.topVal or 0) > (cur.topVal or 0) then
                cur.topItem = b.topItem
                cur.topVal = b.topVal or 0
            end
        end
    end
    return out
end

local function RecordLedgerDelta(coinDelta, bagDelta, gainedItems)
    local db = G.db or EnsureDB()
    local sess = db.session
    if not sess or sess.paused then return end

    coinDelta = G.Number(coinDelta) and coinDelta or 0
    bagDelta = G.Number(bagDelta) and bagDelta or 0

    if coinDelta ~= 0 then
        sess.coinNet = (sess.coinNet or 0) + coinDelta
        if coinDelta > 0 then
            sess.coinEarned = (sess.coinEarned or 0) + coinDelta
        else
            sess.coinSpent = (sess.coinSpent or 0) + math.abs(coinDelta)
        end
    end
    if bagDelta ~= 0 then
        sess.lootNet = (sess.lootNet or 0) + bagDelta
    end

    local topName, topVal = nil, 0
    if gainedItems then
        for key, g in pairs(gainedItems) do
            if g.deltaVal > 0 then
                local rec = sess.items[key]
                if not rec then
                    rec = {
                        itemID = g.itemID,
                        link = g.link,
                        name = g.name,
                        icon = g.icon,
                        count = 0,
                        totalCopper = 0,
                        source = g.source,
                    }
                    sess.items[key] = rec
                end
                rec.count = rec.count + g.deltaCount
                rec.totalCopper = rec.totalCopper + g.deltaVal
                rec.source = g.source or rec.source
                if g.deltaVal > topVal then
                    topVal = g.deltaVal
                    topName = g.name
                end
            end
        end
    end

    local netVal = G.SessionNet(sess)
    local cur = EnsureActiveCandle(sess, netVal)
    RecordPoint(sess, sess.activeElapsed or 0, netVal)
    local volAdd = math.abs(coinDelta) + (db.valuationMode == "combined" and math.abs(bagDelta) or 0)
    cur.vol = (cur.vol or 0) + volAdd
    if topName and (not cur.topVal or topVal > cur.topVal) then
        cur.topItem = topName
        cur.topVal = topVal
    end

    if G.RefreshAll then G.RefreshAll() end
end

local function IsTransferSuppressed()
    local db = G.db or EnsureDB()
    if activeWindows.bank and db.ignoreBankTransfers then return true end
    if (activeWindows.mail or activeWindows.trade or activeWindows.ah) and db.ignoreMailTradeTransfers then
        return true
    end
    return false
end

function G.PollMoney()
    local m = G.Read(GetMoney)
    if not G.Number(m) then return end
    if lastMoney == nil then
        lastMoney = m
        return
    end
    local delta = m - lastMoney
    lastMoney = m
    if delta == 0 then return end
    if IsTransferSuppressed() then
        transferDirty = true
        return
    end
    RecordLedgerDelta(delta, 0, nil)
end

function G.PollBags()
    local bagVal, items = ScanBags()
    if lastBagItems == nil then
        lastBagValue, lastBagItems = bagVal, items
        return
    end
    if loginBagSettleUntil > 0 and NowClock() < loginBagSettleUntil then
        lastBagValue, lastBagItems = bagVal, items
        return
    end
    if IsTransferSuppressed() then
        lastBagValue, lastBagItems = bagVal, items
        transferDirty = true
        return
    end

    local db = G.db or EnsureDB()
    local sess = db.session
    local costBasis = sess and sess.costBasis
    if sess and type(costBasis) ~= "table" then
        costBasis = {}
        sess.costBasis = costBasis
    end

    -- Strict count-delta accounting: only items whose stack quantity actually changed
    -- affect lootNet. Untouched items finishing login cache or changing AH price contribute 0c.
    local bagDelta = 0
    local gained
    for key, cur in pairs(items) do
        local prev = lastBagItems[key]
        local prevCount = prev and prev.count or 0
        local dc = (cur.count or 0) - prevCount
        if dc > 0 then
            local unitPrice = cur.unitPrice or 0
            local dv = dc * unitPrice
            bagDelta = bagDelta + dv
            if costBasis then costBasis[key] = unitPrice end
            if dv > 0 then
                gained = gained or {}
                gained[key] = {
                    itemID = cur.itemID,
                    link = cur.link,
                    name = cur.name,
                    icon = cur.icon,
                    source = cur.source,
                    deltaCount = dc,
                    deltaVal = dv,
                }
            end
        elseif dc < 0 then
            local removed = -dc
            local basis = (costBasis and costBasis[key]) or cur.unitPrice or (prev and prev.unitPrice) or 0
            bagDelta = bagDelta - removed * basis
        end
    end
    for key, prev in pairs(lastBagItems) do
        if not items[key] then
            local removed = prev.count or 0
            if removed > 0 then
                local basis = (costBasis and costBasis[key]) or prev.unitPrice or 0
                bagDelta = bagDelta - removed * basis
            end
        end
    end

    lastBagValue, lastBagItems = bagVal, items
    if bagDelta ~= 0 or gained then
        RecordLedgerDelta(0, bagDelta, gained)
    end
end

function G.SetTransferWindow(tag, isOpen)
    if isOpen then
        if not activeWindows[tag] then
            activeWindows[tag] = true
            transferDepth = transferDepth + 1
        end
    else
        if activeWindows[tag] then
            activeWindows[tag] = nil
            transferDepth = math.max(0, transferDepth - 1)
            if transferDepth == 0 and transferDirty then
                G.BaselineLedgers()
            end
        end
    end
end

-- Outlier-dampened EWMA forecasting + confidence band
local function MedianAbs(arr)
    local n = #arr
    if n == 0 then return 0 end
    local copy = {}
    for i = 1, n do copy[i] = math.abs(arr[i]) end
    table.sort(copy)
    local mid = math.floor(n / 2)
    if n % 2 == 1 then return copy[mid + 1] end
    return (copy[mid] + copy[mid + 1]) * 0.5
end

function G.ComputeForecast(sess)
    local db = G.db or EnsureDB()
    sess = sess or (G.demoMode and G.demoSession) or db.session
    local net = G.SessionNet(sess)
    local elapsed = math.max(0, sess and sess.activeElapsed or 0)
    local rawGPH = elapsed > 0 and (net / elapsed * 3600) or 0
    -- Always evaluate forecast on a fixed canonical 5m (300s) statistical basis
    -- so switching display candle timeframe (1m/5m/15m/30m/1h) never alters GPH or +1h forecast.
    local tf = 300
    local candles = G.GetCandles(sess, tf)
    local n = #candles

    local deltas = {}
    for i = 1, n do
        local c = candles[i]
        deltas[i] = (c.c or 0) - (c.o or 0)
    end

    local threshold = (db.outlierGold or 25) * 10000
    local medAbs = MedianAbs(deltas)
    local clampCap = math.max(threshold, medAbs * 3)

    local ewmaRate = nil
    local alpha = 0.35
    local rates = {}
    for i = 1, n do
        local d = deltas[i]
        if db.dampenOutliers and math.abs(d) > clampCap then
            d = d > 0 and clampCap or -clampCap
        end
        local dur = tf
        if i == n then
            local partial = elapsed - (candles[i].t or 0)
            dur = math.max(60, math.min(tf, partial > 0 and partial or tf))
        end
        local r = d / dur * 3600
        rates[#rates + 1] = r
        if ewmaRate == nil then
            ewmaRate = r
        else
            local w = (i == n and dur < tf) and (alpha * (dur / tf)) or alpha
            ewmaRate = w * r + (1 - w) * ewmaRate
        end
    end

    local coreGPH = ewmaRate or rawGPH
    local warmingUp = elapsed < 120
    if warmingUp and elapsed > 0 then
        -- Dampen noisy early spikes smoothly over the first 2 minutes
        local ramp = elapsed / 120
        coreGPH = coreGPH * (0.35 + 0.65 * ramp)
    end

    -- Standard deviation of per-candle hourly rates for +/- 1 sigma forecast fan
    local sigmaPerHour = 0
    if #rates >= 2 then
        local mean = 0
        for i = 1, #rates do mean = mean + rates[i] end
        mean = mean / #rates
        local var = 0
        for i = 1, #rates do
            local diff = rates[i] - mean
            var = var + diff * diff
        end
        sigmaPerHour = math.sqrt(var / (#rates - 1))
    elseif math.abs(coreGPH) > 0 then
        sigmaPerHour = math.abs(coreGPH) * 0.25
    end
    if warmingUp then
        sigmaPerHour = math.max(sigmaPerHour, math.abs(coreGPH) * 0.45)
    end

    return {
        net = net,
        coinNet = sess and sess.coinNet or 0,
        lootNet = sess and sess.lootNet or 0,
        coinEarned = sess and sess.coinEarned or 0,
        coinSpent = sess and sess.coinSpent or 0,
        activeElapsed = elapsed,
        rawGPH = rawGPH,
        coreGPH = coreGPH,
        gph = db.dampenOutliers and coreGPH or rawGPH,
        projected30m = net + (db.dampenOutliers and coreGPH or rawGPH) * 0.5,
        projected60m = net + (db.dampenOutliers and coreGPH or rawGPH),
        sigma60m = sigmaPerHour,
        warmingUp = warmingUp,
        paused = sess and sess.paused == true or false,
        afkPaused = (not G.demoMode) and (db.pauseOnAFK == true) and (G.isAFK == true),
    }
end

function G.TopLootDrivers(sess, limit)
    sess = sess or G.GetActiveSession()
    local list = {}
    if sess and type(sess.items) == "table" then
        for _, rec in pairs(sess.items) do
            if G.Number(rec.totalCopper) and rec.totalCopper > 0 then
                list[#list + 1] = rec
            end
        end
    end
    table.sort(list, function(a, b)
        if a.totalCopper == b.totalCopper then return (a.name or "") < (b.name or "") end
        return a.totalCopper > b.totalCopper
    end)
    if limit and #list > limit then
        local trimmed = {}
        for i = 1, limit do trimmed[i] = list[i] end
        return trimmed
    end
    return list
end

function G.GetActiveSession()
    local db = G.db or EnsureDB()
    if G.demoMode and G.demoSession then return G.demoSession end
    return db.session
end

function G.BuildDemoSession()
    -- Fixed 100-minute (100 x 1m) base dataset so cycling 1m/5m/15m/30m/1h re-buckets cleanly
    -- into 100 -> 20 -> 7 -> 4 -> 2 candles while keeping GPH and +1h forecast 100% invariant.
    local steps = {
        { d = 14000, h = 16500, l = -2000, v = 18000, item = "Runecloth" },
        { d = 22000, h = 25000, l = 1000,  v = 26000, item = "Dreamfoil" },
        { d = -6500, h = 3000,  l = -9000, v = 14000, item = "Repairs" },
        { d = 19500, h = 23000, l = -1500, v = 24000, item = "Plaguebloom" },
        { d = 31000, h = 35000, l = 2000,  v = 38000, item = "Righteous Orb" },
        { d = 11000, h = 15000, l = -2500, v = 17500, item = "Large Brilliant Shard" },
        { d = -8000, h = 2500,  l = -11000,v = 15000, item = "Major Mana Potion" },
        { d = 26000, h = 30000, l = 3000,  v = 31000, item = "Mountain Silversage" },
        { d = 17000, h = 21000, l = -1000, v = 22000, item = "Runecloth" },
        { d = 24000, h = 28500, l = 1500,  v = 29000, item = "Arcane Crystal" },
        { d = 9000,  h = 14000, l = -4000, v = 16000, item = "Thorium Ore" },
        { d = -5000, h = 4000,  l = -8500, v = 12000, item = "Vendor Reagents" },
        { d = 28000, h = 33000, l = 2500,  v = 34000, item = "Dreamfoil" },
        { d = 19000, h = 24000, l = 0,     v = 23000, item = "Essence of Water" },
        { d = 15500, h = 19000, l = -2000, v = 20500, item = "Runecloth" },
        { d = 34000, h = 41000, l = 4000,  v = 44000, item = "Black Lotus" },
        { d = -9500, h = 2000,  l = -12500,v = 16500, item = "Repairs" },
        { d = 21000, h = 26000, l = 1000,  v = 27000, item = "Plaguebloom" },
        { d = 18500, h = 22500, l = -1000, v = 24000, item = "Larval Acid" },
        { d = 25000, h = 29500, l = 2000,  v = 31000, item = "Mountain Silversage" },
    }
    local subWeights = { 0.16, 0.24, 0.18, 0.25, 0.17 }
    local baseCandles = {}
    local points = { { t = 0, v = 0 } }
    local cur = 0
    local idx = 0
    for i, s in ipairs(steps) do
        local startVal = cur
        local rem = s.d
        for m = 1, 5 do
            idx = idx + 1
            local segD = (m < 5) and math.floor(s.d * subWeights[m] + 0.5) or rem
            rem = rem - segD
            local o = cur
            local c = cur + segD
            local extraH = (m == 3) and math.max(0, s.h - math.max(0, s.d)) or math.floor(math.abs(segD) * 0.15)
            local extraL = (m == 2) and math.min(0, s.l) or -math.floor(math.abs(segD) * 0.12)
            local h = math.max(o, c) + extraH
            local l = math.min(o, c) + extraL
            local t0 = (idx - 1) * BASE_TF
            baseCandles[idx] = {
                t = t0,
                o = o, h = h, l = l, c = c,
                vol = math.floor(s.v * subWeights[m] + 0.5),
                topItem = s.item,
                topVal = (m == 4) and s.v or math.floor(s.v * 0.2),
            }
            points[#points + 1] = { t = t0 + BASE_TF, v = c }
            cur = c
        end
        local _ = startVal
    end
    local totalElapsed = idx * BASE_TF
    local coinNet = math.floor(cur * 0.38)
    local lootNet = cur - coinNet
    return {
        startedAt = NowStamp() - totalElapsed,
        zone = "Eastern Plaguelands (Demo)",
        activeElapsed = totalElapsed,
        paused = false,
        coinNet = coinNet,
        coinEarned = coinNet + 29000,
        coinSpent = 29000,
        lootNet = lootNet,
        baseCandles = baseCandles,
        candles = baseCandles,
        points = points,
        items = {
            ["13468:t"] = { itemID = 13468, name = "Black Lotus", count = 1, totalCopper = 85000, source = "AH" },
            ["12811:t"] = { itemID = 12811, name = "Righteous Orb", count = 2, totalCopper = 62000, source = "AH" },
            ["13466:t"] = { itemID = 13466, name = "Plaguebloom", count = 18, totalCopper = 41500, source = "AH" },
            ["13463:t"] = { itemID = 13463, name = "Dreamfoil", count = 14, totalCopper = 33000, source = "AH" },
            ["14047:t"] = { itemID = 14047, name = "Runecloth", count = 64, totalCopper = 19200, source = "Vendor" },
        },
    }
end

function G.SetDemoMode(on)
    G.demoMode = on == true
    G.demoSession = G.demoMode and G.BuildDemoSession() or nil
    if G.RefreshAll then G.RefreshAll() end
end

function G.ResetSession(archivePrevious)
    local db = G.db or EnsureDB()
    local old = db.session
    if archivePrevious ~= false and old and (old.activeElapsed or 0) >= 60 then
        local fc = G.ComputeForecast(old)
        table.insert(db.history, 1, {
            startedAt = old.startedAt or NowStamp(),
            endedAt = NowStamp(),
            zone = old.zone or CurrentZoneLabel(),
            activeElapsed = math.floor(old.activeElapsed or 0),
            net = fc.net,
            coinNet = fc.coinNet,
            lootNet = fc.lootNet,
            gph = math.floor(fc.gph + 0.5),
            rawGPH = math.floor(fc.rawGPH + 0.5),
        })
        while #db.history > MAX_HISTORY do
            table.remove(db.history)
        end
    end
    db.session = NewSession()
    G.BaselineLedgers()
    EnsureActiveCandle(db.session, 0)
    if G.RefreshAll then G.RefreshAll() end
end

function G.TogglePause()
    local db = G.db or EnsureDB()
    if G.demoMode and G.demoSession then
        G.demoSession.paused = not G.demoSession.paused
    elseif db.session then
        db.session.paused = not db.session.paused
    end
    if G.RefreshAll then G.RefreshAll() end
end

function G.SetOption(key, value)
    local db = G.db or EnsureDB()
    if key == "popoutScale" then
        value = G.Snap(value, 0.05, 0.50, 2.50)
    elseif key == "popoutWidthPct" or key == "popoutHeightPct" then
        value = G.Snap(value, 5, 60, 300)
    elseif key == "heroFontSize" then
        value = G.Snap(value, 1, 16, 64)
    elseif key == "heroPadX" or key == "heroPadY" then
        value = G.Snap(value, 1, 0, 60)
    elseif key == "timeframe" then
        if not G.TIMEFRAME_LABELS[value] then return end
    elseif key == "outlierGold" then
        value = G.Clamp(value, 1, 10000)
    end
    db[key] = value
    if key == "useAuctionator" or key == "subtractAHCut" or key == "useDisenchant" or key == "maxAuctionAgeDays" then
        G.ClearPriceCache()
        G.BaselineLedgers()
    end
    if key == "popoutOpen" then
        if value then
            if G.ShowPopout then G.ShowPopout() end
        else
            if G.popout then G.popout:Hide() end
        end
    end
    if G.ApplyPopoutGeometry then G.ApplyPopoutGeometry() end
    if G.RefreshAll then G.RefreshAll() end
end

function G.CycleTimeframe()
    local db = G.db or EnsureDB()
    local cur = db.timeframe or 300
    for i, tf in ipairs(G.TIMEFRAMES) do
        if tf == cur then
            local nextTF = G.TIMEFRAMES[(i % #G.TIMEFRAMES) + 1]
            G.SetOption("timeframe", nextTF)
            return nextTF
        end
    end
    G.SetOption("timeframe", 300)
    return 300
end

function G.UpdateAFKState()
    local nowAFK = G.Read(UnitIsAFK, "player") == true
    if G.isAFK ~= nowAFK then
        G.isAFK = nowAFK
        if G.RefreshAll then G.RefreshAll() end
    end
    return nowAFK
end

function G.Tick(dt)
    local db = G.db or EnsureDB()
    if not G.Number(dt) or dt <= 0 then return end
    local sess = db.session
    if not sess or sess.paused then return end
    local afk = G.UpdateAFKState()
    if db.pauseOnAFK and afk then return end
    sess.activeElapsed = (sess.activeElapsed or 0) + dt
    local netVal = G.SessionNet(sess)
    EnsureActiveCandle(sess, netVal)
    local lastPt = sess.points and sess.points[#sess.points]
    if not lastPt or (sess.activeElapsed - (lastPt.t or 0)) >= 15 then
        RecordPoint(sess, sess.activeElapsed, netVal)
    end
    if G.RefreshAll then G.RefreshAll() end
end

-- Slash commands
function G.Command(msg)
    EnsureDB()
    local cmd = (msg or ""):lower():match("^%s*(%S*)") or ""
    if cmd == "reset" then
        G.ResetSession(true)
        G.Say("Started a fresh gold session.")
    elseif cmd == "pause" or cmd == "resume" then
        G.TogglePause()
        G.Say((G.db.session.paused and "Session paused." or "Session resumed."))
    elseif cmd == "line" then
        G.SetOption("chartMode", "line")
        G.Say("Chart mode: Line.")
    elseif cmd == "candles" then
        G.SetOption("chartMode", "candles")
        G.Say("Chart mode: Candlesticks.")
    elseif cmd == "settings" or cmd == "config" or cmd == "options" then
        if G.OpenSettings then G.OpenSettings() end
    elseif cmd == "full" or cmd == "ledger" then
        if G.OpenFull then G.OpenFull() end
    elseif cmd == "demo" or cmd == "preview" then
        G.SetDemoMode(not G.demoMode)
        if G.ShowPopout then G.ShowPopout() end
        G.Say("Demo preview " .. (G.demoMode and "enabled." or "disabled."))
    elseif cmd == "show" then
        G.SetOption("popoutOpen", true)
    elseif cmd == "hide" then
        G.SetOption("popoutOpen", false)
    elseif cmd == "lock" then
        G.SetOption("locked", true)
        G.Say("Popout position locked.")
    elseif cmd == "unlock" then
        G.SetOption("locked", false)
        G.Say("Popout position unlocked. Drag anywhere on the popout to move it.")
    elseif cmd == "resetpos" or cmd == "resetsize" then
        G.db.pos = nil
        G.db.popoutScale = 1.0
        G.db.popoutWidthPct = 100
        G.db.popoutHeightPct = 100
        if G.ApplyPopoutGeometry then G.ApplyPopoutGeometry() end
        if G.RefreshAll then G.RefreshAll() end
        G.Say("Popout size and position reset to 16:9 default (320x180).")
    else
        G.SetOption("popoutOpen", not G.db.popoutOpen)
    end
end

SLASH_GREEDISGOOD1 = "/gig"
SLASH_GREEDISGOOD2 = "/greedisgood"
SlashCmdList.GREEDISGOOD = function(msg) G.Command(msg) end

local function RegisterHub()
    if not ArchmageX or type(ArchmageX.Register) ~= "function" then return end
    ArchmageX:Register("GreedIsGood", {
        title = G.title,
        version = G.version,
        alias = "gig",
        category = "tools",
        cardAction = "open",
        toggleLabel = "Live popout",
        icon = "Interface\\AddOns\\ArchmageX\\Modules\\GreedIsGood\\Icon",
        description = "TradingView-style Gold-per-Hour & session profit popout with candlesticks, line charts, Auctionator valuation, and forecasting.",
        isEnabled = function() return G.db and G.db.popoutOpen == true or false end,
        setEnabled = function(v) G.SetOption("popoutOpen", v == true) end,
        open = function()
            G.SetOption("popoutOpen", true)
            if G.ShowPopout then G.ShowPopout() end
        end,
        settings = function()
            if G.OpenSettings then G.OpenSettings() end
        end,
    })
end

local driver = CreateFrame("Frame")
G.driver = driver
driver:RegisterEvent("ADDON_LOADED")
for _, ev in ipairs({
    "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "PLAYER_MONEY", "BAG_UPDATE_DELAYED",
    "BANKFRAME_OPENED", "BANKFRAME_CLOSED", "MAIL_SHOW", "MAIL_CLOSED",
    "TRADE_SHOW", "TRADE_CLOSED", "AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED",
    "ZONE_CHANGED_NEW_AREA", "PLAYER_FLAGS_CHANGED",
}) do
    pcall(driver.RegisterEvent, driver, ev)
end

local accum = 0
driver:SetScript("OnUpdate", function(_, dt)
    if not G.db then return end
    if bagScanPending then
        bagScanPending = false
        G.PollBags()
    end
    accum = accum + (G.Number(dt) and dt or 0)
    if accum < 1.0 then return end
    local step = accum
    accum = 0
    G.Tick(step)
end)

G.lastInstanceKey = nil

function G.CheckInstanceEntry(isInitial, isReload, justReset)
    local db = G.db or EnsureDB()
    local inInst, instType = G.Read(IsInInstance)
    if not inInst or (instType ~= "party" and instType ~= "raid") then
        G.lastInstanceKey = nil
        return false
    end
    local instName, _, _, _, _, _, _, instID = G.Read(GetInstanceInfo)
    local label = (G.Text(instName) and instName ~= "") and instName or CurrentZoneLabel()
    local key = tostring(instID or label)
    if isReload or justReset then
        G.lastInstanceKey = key
        return false
    end
    if db.promptInstanceReset and G.lastInstanceKey ~= key then
        G.lastInstanceKey = key
        if G.ShowInstanceResetPrompt then
            G.ShowInstanceResetPrompt(label)
        end
        return true
    end
    return false
end

driver:SetScript("OnEvent", function(_, event, arg1, arg2)
    if event == "ADDON_LOADED" then
        if arg1 == ADDON then
            EnsureDB()
            RegisterHub()
            if G.SyncTheme then G.SyncTheme() end
        elseif arg1 == "ArchmageX" then
            RegisterHub()
            if G.SyncTheme then G.SyncTheme() end
        end
        return
    end
    EnsureDB()
    if event == "PLAYER_LOGIN" then
        RegisterHub()
        G.BaselineLedgers()
        G.UpdateAFKState()
        if G.db.session and #(G.db.session.baseCandles or {}) == 0 then
            EnsureActiveCandle(G.db.session, G.SessionNet(G.db.session))
        end
        if G.SyncTheme then G.SyncTheme() end
        if G.db.popoutOpen and G.ShowPopout then G.ShowPopout() end
        if G.RefreshAll then G.RefreshAll() end
    elseif event == "PLAYER_ENTERING_WORLD" then
        RegisterHub()
        local isInitial = G.Public(arg1) and arg1 == true
        local isReload = G.Public(arg2) and arg2 == true
        local didReset = false
        if isInitial and not isReload and G.db.resetOnLogin then
            G.ResetSession(true)
            didReset = true
        else
            G.BaselineLedgers()
        end
        if isInitial or isReload then
            loginBagSettleUntil = NowClock() + 2.0
        end
        G.UpdateAFKState()
        if G.db.session and #(G.db.session.baseCandles or {}) == 0 then
            EnsureActiveCandle(G.db.session, G.SessionNet(G.db.session))
        end
        if G.SyncTheme then G.SyncTheme() end
        if G.db.popoutOpen and G.ShowPopout then G.ShowPopout() end
        if G.RefreshAll then G.RefreshAll() end
        G.CheckInstanceEntry(isInitial, isReload, didReset)
    elseif event == "PLAYER_FLAGS_CHANGED" then
        if G.Public(arg1) and arg1 == "player" then
            G.UpdateAFKState()
        end
    elseif event == "PLAYER_MONEY" then
        G.PollMoney()
    elseif event == "BAG_UPDATE_DELAYED" then
        bagScanPending = true
    elseif event == "BANKFRAME_OPENED" then G.SetTransferWindow("bank", true)
    elseif event == "BANKFRAME_CLOSED" then G.SetTransferWindow("bank", false)
    elseif event == "MAIL_SHOW" then G.SetTransferWindow("mail", true)
    elseif event == "MAIL_CLOSED" then G.SetTransferWindow("mail", false)
    elseif event == "TRADE_SHOW" then G.SetTransferWindow("trade", true)
    elseif event == "TRADE_CLOSED" then G.SetTransferWindow("trade", false)
    elseif event == "AUCTION_HOUSE_SHOW" then G.SetTransferWindow("ah", true)
    elseif event == "AUCTION_HOUSE_CLOSED" then G.SetTransferWindow("ah", false)
    elseif event == "ZONE_CHANGED_NEW_AREA" then
        if G.db.session and (G.db.session.activeElapsed or 0) < 15 then
            G.db.session.zone = CurrentZoneLabel()
        end
        G.CheckInstanceEntry(false, false, false)
    end
end)
