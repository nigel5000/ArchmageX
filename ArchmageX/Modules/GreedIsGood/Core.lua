local ADDON, _AMX = ...; local G = _AMX and _AMX.Module and _AMX.Module("GreedIsGood") or _AMX
G.title = "Greed is Good"
G.version = "0.1.33"

G.PLAYBACK_SPEEDS = { 1, 2, 5, 10, 30, 60, 120, 300, 600, 1200 }
G.DEFAULT_PLAYBACK_SPEED = 120
G.PLAYBACK_ICONS = {
    repair = "Interface\\Icons\\Trade_BlackSmithing",
    sale   = "Interface\\Icons\\INV_Misc_Coin_02",
    vendor = "Interface\\Icons\\INV_Misc_Bag_08",
    ah     = "Interface\\Icons\\INV_Misc_Coin_01",
    coin   = "Interface\\Icons\\INV_Misc_Coin_02",
    spend  = "Interface\\Icons\\INV_Misc_Coin_05",
    loot   = "Interface\\Icons\\INV_Misc_Bag_10_Green",
}

G.ITEM_QUALITY_RGB = {
    [0] = { 0.62, 0.62, 0.62 }, -- Poor
    [1] = { 0.95, 0.95, 0.95 }, -- Common
    [2] = { 0.12, 1.00, 0.00 }, -- Uncommon
    [3] = { 0.18, 0.58, 1.00 }, -- Rare
    [4] = { 0.72, 0.36, 0.98 }, -- Epic
    [5] = { 1.00, 0.55, 0.12 }, -- Legendary
    [6] = { 0.90, 0.80, 0.50 }, -- Artifact
    [7] = { 0.00, 0.80, 1.00 }, -- Heirloom
}
local LINK_HEX_TO_QUALITY = {
    ["9d9d9d"] = 0,
    ["ffffff"] = 1,
    ["1eff00"] = 2,
    ["0070dd"] = 3,
    ["a335ee"] = 4,
    ["ff8000"] = 5,
    ["e6cc80"] = 6,
    ["00ccff"] = 7,
}

G.POPOUT_BASE_W = 320
G.POPOUT_BASE_H = 180
G.FULL_BASE_W = 960
G.FULL_BASE_H = 540
G.TIMEFRAMES = { 60, 300, 900, 1800, 3600 }
G.TIMEFRAME_LABELS = { [60] = "1m", [300] = "5m", [900] = "15m", [1800] = "30m", [3600] = "1h" }
G.NW_RANGES = {
    { key = "1d",    label = "1D" },
    { key = "1w",    label = "1W" },
    { key = "1m",    label = "1M" },
    { key = "3m",    label = "3M" },
    { key = "ytd",   label = "YTD" },
    { key = "1y",    label = "1Y" },
    { key = "level", label = "This Lvl" },
    { key = "all",   label = "All" },
}
G.NW_RANGE_SET = {
    ["1d"] = true, ["1w"] = true, ["1m"] = true, ["3m"] = true,
    ["ytd"] = true, ["1y"] = true, ["level"] = true, ["all"] = true,
}

local BASE_TF = 60
local MAX_BASE_CANDLES = 720
local MAX_CANDLES = 240
local MAX_HISTORY = 40
local MAX_LOOT_HISTORY = 200
local MAX_SESSION_EVENTS = 600
local MAX_NW_EVENTS = 1500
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
        return (string.format("%s%.1fk", sign, absCopper / 10000000):gsub("%.0k$", "k"))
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

function G.FormatPlaybackGold(copper)
    if not G.Number(copper) then return "0g" end
    local absC = math.abs(copper)
    if absC < 0.5 then return "0g" end
    local sign = (copper < -0.5) and "-" or ""
    if absC < 100 then
        return sign .. "<0.01g"
    end
    local g = absC / 10000
    local s = string.format("%.2f", g):gsub("0+$", ""):gsub("%.$", "")
    return sign .. s .. "g"
end

local DEFAULTS = {
    popoutOpen = true,
    popoutScale = 1.0,
    popoutWidthPct = 100,
    popoutHeightPct = 100,
    locked = false,
    pos = nil,
    fullPos = nil,
    fullWidthPct = 100,
    fullHeightPct = 100,

    heroFontSize = 32,
    heroPadX = 10,
    heroPadY = 8,
    heroDecimals = false,
    heroSubline = true,
    heroShadow = true,
    heroShadowStrength = 55,

    chartMode = "candles",
    fancyCandles = true,
    metric = "gph",
    timeframe = 300,
    showForecast = true,
    popoutRollingHour = true,
    popoutWindowMinutes = 60,
    popoutForecastMinutes = 15,
    showCone = true,
    forecastOverflow = true,
    centerNetValue = true,
    markerStyle = "arrow",
    matchCandleColor = true,
    popoutYZoom = 1.0,
    fullYZoom = 1.0,
    nwYZoom = 1.0,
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

    nwRange = "all",
    nwChartMode = "candles",
    nwFancyCandles = true,
    nwShowEMA = true,
    nwShowVolume = true,
    nwShowGrid = true,
    nwShowCrosshair = true,
    nwShowATH = true,
    nwShowStartLine = true,
    nwShowLevelMarkers = true,
    nwShowPercentChange = true,
    nwShowBagValue = true,
    nwIncludeZero = false,

    playbackSpeed = 120,
    playbackPopups = true,
    playbackSounds = true,
    playbackSkipDead = false,
}

G.DEFAULT_COLORS = {
    bullCandle = "#22C55E",
    bearCandle = "#E82127",
    dojiCandle = "#737D8F",
    livePos    = "#22C55E",
    liveNeg    = "#FF6A00",
    forecast   = "#BDCFE8",
    emaLine    = "#E0B866",
    lineSeries = "#22C55E",
    zeroLine   = "#ADC0DB",
}

G.COLOR_OPTIONS = {
    { key = "bullCandle", label = "Gain Candle (Up)" },
    { key = "bearCandle", label = "Loss Candle (Down)" },
    { key = "dojiCandle", label = "Flat Candle (Doji)" },
    { key = "livePos",    label = "Live Arrow & Line (+)" },
    { key = "liveNeg",    label = "Live Arrow & Line (-)" },
    { key = "forecast",   label = "Forecast Line & Arrow" },
    { key = "emaLine",    label = "EMA Trend Line" },
    { key = "lineSeries", label = "Line Mode Curve" },
    { key = "zeroLine",   label = "Zero Baseline (0g)" },
}

G._colorRev = 1

function G.NormalizeHex(value)
    if not G.Text(value) then return nil end
    local hex = value:match("^%s*#?(%x%x%x%x%x%x)%s*$")
    if hex then return "#" .. hex:upper() end
    return nil
end

function G.HexToRGB(hex)
    local norm = G.NormalizeHex(hex) or "#FFFFFF"
    return tonumber(norm:sub(2, 3), 16) / 255,
           tonumber(norm:sub(4, 5), 16) / 255,
           tonumber(norm:sub(6, 7), 16) / 255
end

function G.GetChartColor(key)
    local def = G.DEFAULT_COLORS[key]
    if not def then return "#FFFFFF" end
    local db = G.db
    local saved = db and type(db.colors) == "table" and db.colors[key]
    return G.NormalizeHex(saved) or def
end

function G.GetChartColorRGB(key)
    return G.HexToRGB(G.GetChartColor(key))
end

function G.SetChartColor(key, hex)
    if not G.DEFAULT_COLORS[key] then return false end
    local norm = G.NormalizeHex(hex)
    if not norm then return false end
    local db = G.db or G.EnsureDB()
    if type(db.colors) ~= "table" then db.colors = {} end
    db.colors[key] = norm
    G._colorRev = (G._colorRev or 0) + 1
    if G.RefreshAll then G.RefreshAll() end
    return true
end

function G.ResetChartColors()
    local db = G.db or G.EnsureDB()
    db.colors = {}
    for k, def in pairs(G.DEFAULT_COLORS) do
        db.colors[k] = def
    end
    G._colorRev = (G._colorRev or 0) + 1
    if G.RefreshAll then G.RefreshAll() end
end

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
        events = {},
    }
end

local function SnapPlaybackSpeed(val)
    local best = G.DEFAULT_PLAYBACK_SPEED
    if not G.Number(val) then return best end
    local bestDiff = math.huge
    for _, sp in ipairs(G.PLAYBACK_SPEEDS) do
        local d = math.abs(sp - val)
        if d < bestDiff then
            bestDiff = d
            best = sp
        end
    end
    return best
end

function G.StepPlaybackSpeed(dir)
    local db = G.db or G.EnsureDB()
    local cur = SnapPlaybackSpeed(db.playbackSpeed)
    local idx = 1
    for i, sp in ipairs(G.PLAYBACK_SPEEDS) do
        if sp == cur then idx = i; break end
    end
    local nextIdx = G.Clamp(idx + (dir or 0), 1, #G.PLAYBACK_SPEEDS)
    local nextSpeed = G.PLAYBACK_SPEEDS[nextIdx]
    G.SetOption("playbackSpeed", nextSpeed)
    return nextSpeed
end

local pbSoundLastByKind = {}
local pbSoundWindowStart = 0
local pbSoundWindowCount = 0

function G.ResetPlaybackSoundThrottle()
    for k in pairs(pbSoundLastByKind) do pbSoundLastByKind[k] = nil end
    pbSoundWindowStart = 0
    pbSoundWindowCount = 0
end

function G.PlayPlaybackSound(kind)
    local db = G.db or G.EnsureDB()
    if db.playbackSounds == false then return false end
    local sk = _G.SOUNDKIT
    local id
    if kind == "repair" then
        id = (sk and sk.ITEM_REPAIR) or 7994
    elseif kind == "vendor" or kind == "spend" then
        id = (sk and sk.MONEY_FRAME_OPEN) or 891
    elseif kind == "loot" then
        id = (sk and sk.PUT_DOWN_GEMS) or (sk and sk.LOOT_WINDOW_COIN_SOUND) or 1204
    else
        id = (sk and sk.LOOT_WINDOW_COIN_SOUND) or 120
    end
    local now = NowClock()
    local k = kind or "coin"
    if (pbSoundLastByKind[k] or -10) + 0.08 > now then
        return false
    end
    if (now - pbSoundWindowStart) > 0.06 then
        pbSoundWindowStart = now
        pbSoundWindowCount = 0
    elseif pbSoundWindowCount >= 3 then
        return false
    end
    pbSoundLastByKind[k] = now
    pbSoundWindowCount = pbSoundWindowCount + 1
    if C_Sound and type(C_Sound.PlaySound) == "function" then
        pcall(C_Sound.PlaySound, id, "SFX")
        return true
    elseif type(PlaySound) == "function" then
        pcall(PlaySound, id, "SFX")
        return true
    end
    return false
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
    db.fullWidthPct = G.Snap(db.fullWidthPct, 5, 70, 200)
    db.fullHeightPct = G.Snap(db.fullHeightPct, 5, 70, 200)
    db.heroFontSize = G.Snap(db.heroFontSize, 1, 16, 64)
    db.heroPadX = G.Snap(db.heroPadX, 1, 0, 60)
    db.heroPadY = G.Snap(db.heroPadY, 1, 0, 60)
    db.heroShadowStrength = G.Snap(db.heroShadowStrength, 5, 10, 100)
    db.popoutWindowMinutes = G.Snap(db.popoutWindowMinutes, 5, 5, 360)
    db.popoutForecastMinutes = G.Snap(db.popoutForecastMinutes, 5, 5, 180)
    if db.chartMode ~= "line" and db.chartMode ~= "candles" then db.chartMode = "candles" end
    if db.metric ~= "gph" and db.metric ~= "net" then db.metric = "gph" end
    if not G.TIMEFRAME_LABELS[db.timeframe] then db.timeframe = 300 end
    if type(db.enabledTimeframes) ~= "table" then db.enabledTimeframes = {} end
    local enabledTFCount = 0
    for _, tf in ipairs(G.TIMEFRAMES) do
        if db.enabledTimeframes[tf] == nil then
            db.enabledTimeframes[tf] = true
        else
            db.enabledTimeframes[tf] = (db.enabledTimeframes[tf] == true)
        end
        if db.enabledTimeframes[tf] then enabledTFCount = enabledTFCount + 1 end
    end
    if enabledTFCount == 0 then
        for _, tf in ipairs(G.TIMEFRAMES) do db.enabledTimeframes[tf] = true end
    end
    if not db.enabledTimeframes[db.timeframe] then
        for _, tf in ipairs(G.TIMEFRAMES) do
            if db.enabledTimeframes[tf] then db.timeframe = tf; break end
        end
    end
    if db.valuationMode ~= "combined" and db.valuationMode ~= "liquid" then db.valuationMode = "combined" end
    if not G.NW_RANGE_SET[db.nwRange] then db.nwRange = "all" end
    if db.nwChartMode ~= "line" and db.nwChartMode ~= "candles" then db.nwChartMode = "candles" end
    db.outlierGold = G.Clamp(db.outlierGold or 25, 1, 10000)
    db.maxAuctionAgeDays = G.Clamp(db.maxAuctionAgeDays or 14, 1, 365)
    db.playbackSpeed = SnapPlaybackSpeed(db.playbackSpeed)
    if db.playbackPopups == nil then db.playbackPopups = true end
    if db.playbackSounds == nil then db.playbackSounds = true end
    if db.playbackSkipDead == nil then db.playbackSkipDead = false end
    if type(db.history) ~= "table" then db.history = {} end
    if type(db.itemRules) ~= "table" then db.itemRules = {} end
    if type(db.lootHistory) ~= "table" then db.lootHistory = {} end
    if type(db.netWorth) == "table" then
        if type(db.netWorth.candles15m) ~= "table" then db.netWorth.candles15m = {} end
        if type(db.netWorth.candles1h) ~= "table" then db.netWorth.candles1h = {} end
        if type(db.netWorth.candles1d) ~= "table" then db.netWorth.candles1d = {} end
        if type(db.netWorth.levels) ~= "table" then db.netWorth.levels = {} end
        if type(db.netWorth.milestones) ~= "table" then db.netWorth.milestones = {} end
        if type(db.netWorth.events) ~= "table" then db.netWorth.events = {} end
    end
    if type(db.colors) ~= "table" then db.colors = {} end
    for k, def in pairs(G.DEFAULT_COLORS) do
        db.colors[k] = G.NormalizeHex(db.colors[k]) or def
    end
    G._colorRev = (G._colorRev or 0) + 1
    if type(db.session) ~= "table" or type(db.session.candles) ~= "table" then
        db.session = NewSession()
    end
    if type(db.session.items) ~= "table" then db.session.items = {} end
    for _, rec in pairs(db.session.items) do
        if type(rec) == "table" then
            if rec.lootedCount == nil then rec.lootedCount = rec.count or 0 end
            if rec.heldCount == nil then rec.heldCount = rec.count or 0 end
            if rec.heldCopper == nil then rec.heldCopper = rec.totalCopper or 0 end
            if rec.firstLootedElapsed == nil then rec.firstLootedElapsed = false end
            if rec.lastLootedAt == nil then rec.lastLootedAt = db.session.startedAt or 0 end
        end
    end
    if type(db.session.costBasis) ~= "table" then db.session.costBasis = {} end
    if type(db.session.events) ~= "table" then db.session.events = {} end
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

function G.ResolveItemQuality(item)
    if G.Number(item) then
        local q = math.floor(item)
        if q >= 0 and q <= 7 then return q end
        return nil
    end
    if type(item) ~= "table" then return nil end
    if G.Number(item.quality) then
        local q = math.floor(item.quality)
        if q >= 0 and q <= 7 then return q end
    end
    if G.Text(item.link) then
        local hex = item.link:match("|cff(%x%x%x%x%x%x)")
        if hex then
            local q = LINK_HEX_TO_QUALITY[hex:lower()]
            if q ~= nil then
                item.quality = q
                return q
            end
        end
    end
    if G.Number(item.itemID) and C_Item and type(C_Item.GetItemQualityByID) == "function" then
        local q = G.Read(C_Item.GetItemQualityByID, item.itemID)
        if G.Number(q) then
            q = math.floor(q)
            if q >= 0 and q <= 7 then
                item.quality = q
                return q
            end
        end
    end
    local key = (G.Text(item.link) and item.link) or (G.Number(item.itemID) and item.itemID) or nil
    if key then
        local q
        if C_Item and type(C_Item.GetItemInfo) == "function" then
            local _, _, iq = G.Read(C_Item.GetItemInfo, key)
            q = iq
        elseif type(GetItemInfo) == "function" then
            local _, _, iq = G.Read(GetItemInfo, key)
            q = iq
        end
        if G.Number(q) then
            q = math.floor(q)
            if q >= 0 and q <= 7 then
                item.quality = q
                return q
            end
        end
    end
    return nil
end

function G.GetItemQualityColor(item)
    local q = G.ResolveItemQuality(item)
    if q ~= nil and G.ITEM_QUALITY_RGB[q] then
        local c = G.ITEM_QUALITY_RGB[q]
        return c[1], c[2], c[3], q
    end
    if type(item) == "table" and G.Text(item.link) then
        local hex = item.link:match("|cff(%x%x%x%x%x%x)")
        if hex then
            local r = tonumber(hex:sub(1, 2), 16)
            local g = tonumber(hex:sub(3, 4), 16)
            local b = tonumber(hex:sub(5, 6), 16)
            if r and g and b then
                return r / 255, g / 255, b / 255, nil
            end
        end
    end
    return 0.95, 0.95, 0.95, 1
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
        return cached.price, cached.source, cached.name, cached.icon, cached.quality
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

    priceCache[cacheKey] = { price = price, source = source, name = name, icon = icon, quality = quality, at = now }
    return price, source, name, icon, quality
end

-- Bag snapshot engine (zero-double-count two-ledger tracking)
local lastMoney = nil
local lastBagValue = nil
local lastCarriedBagValue = 0
local lastBagItems = nil
local transferDepth = 0
local transferDirty = false
local activeWindows = {}
local merchantClosedAt = 0
local MERCHANT_BUY_GRACE = 0.5
local lastRepairCost = 0
local repairHintUntil = 0
local repairHookInstalled = false
local tickClock = nil
local bagScanPending = false
local loginBagSettleUntil = 0

local function HookRepair()
    if repairHookInstalled or type(hooksecurefunc) ~= "function" then return end
    if type(_G.RepairAllItems) == "function" then
        repairHookInstalled = true
        pcall(hooksecurefunc, "RepairAllItems", function()
            repairHintUntil = NowClock() + 1.5
        end)
    end
end
G.HookRepair = HookRepair

local function CheckRepairCostDrop()
    if not activeWindows.merchant or type(GetRepairAllCost) ~= "function" then return false end
    local rc = G.Read(GetRepairAllCost)
    if G.Number(rc) then
        local dropped = (lastRepairCost > 0 and rc < lastRepairCost)
        if dropped then
            repairHintUntil = NowClock() + 1.5
        end
        lastRepairCost = rc
        return dropped
    end
    return false
end

local function IsMerchantBuying()
    if activeWindows.merchant then return true end
    if merchantClosedAt > 0 and (NowClock() - merchantClosedAt) < MERCHANT_BUY_GRACE then
        return true
    end
    return false
end

local function ClassifyMoneyDelta(delta)
    if not G.Number(delta) or delta == 0 then return "coin" end
    if delta < 0 and activeWindows.merchant then
        CheckRepairCostDrop()
    end
    if delta > 0 then
        if activeWindows.merchant then return "sale" end
        if activeWindows.mail or activeWindows.ah then return "ah" end
        return "coin"
    else
        if IsMerchantBuying() then
            if NowClock() <= repairHintUntil then
                return "repair"
            end
            return "vendor"
        end
        return "spend"
    end
end
G.ClassifyMoneyDelta = ClassifyMoneyDelta

-- Unsold (expired / cancelled) Auction House return mail exclusion:
-- Layer 1: read-only hooksecurefunc on TakeInboxItem / AutoLootMailItem (catches manual clicks,
--          Shift-clicks, Blizzard Open All, Postal, TSM before items hit bags).
-- Layer 2: MAIL_SHOW / MAIL_INBOX_UPDATE snapshot diffing (catches any mail looting that bypasses
--          Lua TakeInboxItem/AutoLootMailItem, without double-crediting Layer 1).
-- Real AH sale payouts (PLAYER_MONEY / invoiceType == "seller") continue counting normally.
local pendingAHReturns = {}
local prevUnsoldMailCounts = nil
local hookCreditedSinceSnap = {}
local mailHooksInstalled = { take = false, auto = false }
local AH_RETURN_TTL = 10
local AH_RETURN_CLOSE_GRACE = 1.5

local function EscapeLuaPattern(s)
    return (s:gsub("([%^%$%(%)%%%.%[%]%*%+%-%?])", "%%%1"))
end

local function SubjectMatchesGlobal(subject, globalStr)
    if not G.Text(subject) or not G.Text(globalStr) or globalStr == "" then return false end
    local pat = "^" .. EscapeLuaPattern(globalStr):gsub("%%%%s", ".+") .. "$"
    return subject:match(pat) ~= nil
end

local function IsUnsoldAuctionMail(mailIndex)
    if not G.Number(mailIndex) or mailIndex <= 0 or type(GetInboxHeaderInfo) ~= "function" then
        return false
    end
    local _, _, _, subject, money, _, _, hasItem = G.Read(GetInboxHeaderInfo, mailIndex)
    local hasAttachment = (G.Number(hasItem) and hasItem > 0) or hasItem == true
    if not hasAttachment then return false end
    if G.Number(money) and money > 0 then return false end
    if type(GetInboxInvoiceInfo) == "function" then
        local invoiceType = G.Read(GetInboxInvoiceInfo, mailIndex)
        if G.Text(invoiceType) and (invoiceType == "seller" or invoiceType == "seller_temp_invoice" or invoiceType == "buyer") then
            return false
        end
    end
    if not G.Text(subject) or subject == "" then return false end
    if SubjectMatchesGlobal(subject, _G.AUCTION_EXPIRED_MAIL_SUBJECT)
        or SubjectMatchesGlobal(subject, _G.AUCTION_REMOVED_MAIL_SUBJECT) then
        return true
    end
    local lower = subject:lower()
    if lower:find("^auction expired:") or lower:find("^auction cancelled:")
        or lower:find("^auction canceled:") or lower:find("^auction unsuccessful:") then
        return true
    end
    return false
end
G.IsUnsoldAuctionMail = IsUnsoldAuctionMail

local function ReadInboxAttachment(mailIndex, attachIndex)
    if type(GetInboxItem) ~= "function" then return nil, nil end
    local a1, a2, a3, a4 = G.Read(GetInboxItem, mailIndex, attachIndex)
    if a1 == nil then return nil, nil end
    local itemID, count
    if G.Number(a2) and a2 > 0 and G.Number(a4) and a4 > 0 then
        itemID, count = a2, a4
    elseif G.Number(a3) and a3 > 0 then
        count = a3
    elseif G.Number(a4) and a4 > 0 then
        count = a4
    end
    if (not G.Number(itemID) or itemID <= 0) and type(GetInboxItemLink) == "function" then
        local link = G.Read(GetInboxItemLink, mailIndex, attachIndex)
        if G.Text(link) then
            itemID = tonumber(link:match("item:(%d+)"))
        end
    end
    if G.Number(itemID) and itemID > 0 and G.Number(count) and count > 0 then
        return itemID, count
    end
    return nil, nil
end

local function CreditPendingAHReturn(itemID, count, fromHook)
    if not G.Number(itemID) or itemID <= 0 or not G.Number(count) or count <= 0 then return end
    local now = NowClock()
    local cur = pendingAHReturns[itemID]
    if cur and cur.expiresAt > now then
        cur.count = cur.count + count
        cur.expiresAt = now + AH_RETURN_TTL
    else
        pendingAHReturns[itemID] = { count = count, expiresAt = now + AH_RETURN_TTL }
    end
    if fromHook then
        hookCreditedSinceSnap[itemID] = (hookCreditedSinceSnap[itemID] or 0) + count
    end
end

local function ConsumePendingAHReturn(itemID, dc)
    local cur = pendingAHReturns[itemID]
    if not cur then return 0 end
    if NowClock() > cur.expiresAt then
        pendingAHReturns[itemID] = nil
        return 0
    end
    local used = math.min(dc, cur.count)
    cur.count = cur.count - used
    if cur.count <= 0 then
        pendingAHReturns[itemID] = nil
    end
    return used
end

local function ClearAHReturnState()
    for k in pairs(pendingAHReturns) do pendingAHReturns[k] = nil end
    for k in pairs(hookCreditedSinceSnap) do hookCreditedSinceSnap[k] = nil end
    prevUnsoldMailCounts = nil
end

local function ScanUnsoldMailSnapshot()
    local snap = {}
    if type(GetInboxNumItems) ~= "function" then return snap end
    local numItems = G.Read(GetInboxNumItems)
    if not G.Number(numItems) or numItems <= 0 then return snap end
    local maxAttach = G.Number(_G.ATTACHMENTS_MAX_RECEIVE) and _G.ATTACHMENTS_MAX_RECEIVE or 12
    for i = 1, numItems do
        if IsUnsoldAuctionMail(i) then
            for a = 1, maxAttach do
                local itemID, count = ReadInboxAttachment(i, a)
                if itemID and count then
                    snap[itemID] = (snap[itemID] or 0) + count
                end
            end
        end
    end
    return snap
end

local function OnInboxSnapshot(isInitialOpen)
    local cur = ScanUnsoldMailSnapshot()
    if not isInitialOpen and prevUnsoldMailCounts then
        for itemID, prevCount in pairs(prevUnsoldMailCounts) do
            local drop = prevCount - (cur[itemID] or 0)
            if drop > 0 then
                local already = hookCreditedSinceSnap[itemID] or 0
                local extra = drop - already
                hookCreditedSinceSnap[itemID] = math.max(0, already - drop)
                if extra > 0 then
                    CreditPendingAHReturn(itemID, extra, false)
                end
            end
        end
    elseif isInitialOpen then
        for k in pairs(hookCreditedSinceSnap) do hookCreditedSinceSnap[k] = nil end
    end
    prevUnsoldMailCounts = cur
end

local function OnMailClosed()
    prevUnsoldMailCounts = nil
    for k in pairs(hookCreditedSinceSnap) do hookCreditedSinceSnap[k] = nil end
    local cap = NowClock() + AH_RETURN_CLOSE_GRACE
    for itemID, entry in pairs(pendingAHReturns) do
        if entry.expiresAt > cap then
            entry.expiresAt = cap
        end
    end
end

local function CreditMailAttachments(mailIndex, attachIndex)
    if not IsUnsoldAuctionMail(mailIndex) then return end
    if G.Number(attachIndex) and attachIndex > 0 then
        local itemID, count = ReadInboxAttachment(mailIndex, attachIndex)
        if itemID and count then CreditPendingAHReturn(itemID, count, true) end
    else
        local maxAttach = G.Number(_G.ATTACHMENTS_MAX_RECEIVE) and _G.ATTACHMENTS_MAX_RECEIVE or 12
        for a = 1, maxAttach do
            local itemID, count = ReadInboxAttachment(mailIndex, a)
            if itemID and count then CreditPendingAHReturn(itemID, count, true) end
        end
    end
end

local function HookMailLoot()
    if type(hooksecurefunc) ~= "function" then return end
    if not mailHooksInstalled.take and type(_G.TakeInboxItem) == "function" then
        mailHooksInstalled.take = true
        pcall(hooksecurefunc, "TakeInboxItem", function(mailIndex, attachIndex)
            CreditMailAttachments(mailIndex, attachIndex)
        end)
    end
    if not mailHooksInstalled.auto and type(_G.AutoLootMailItem) == "function" then
        mailHooksInstalled.auto = true
        pcall(hooksecurefunc, "AutoLootMailItem", function(mailIndex)
            CreditMailAttachments(mailIndex, nil)
        end)
    end
end
G.HookMailLoot = HookMailLoot

local function ScanBags()
    local total = 0
    local items = {}
    local numSlotsFn = C_Container and C_Container.GetContainerNumSlots
    local infoFn = C_Container and C_Container.GetContainerItemInfo
    if type(numSlotsFn) == "function" and type(infoFn) == "function" then
        for bag = 0, 4 do
            local slots = G.Read(numSlotsFn, bag)
            if G.Number(slots) and slots > 0 then
                for slot = 1, slots do
                    local info = G.Read(infoFn, bag, slot)
                    if G.Table(info) and G.Number(info.itemID) and G.Number(info.stackCount) and info.stackCount > 0 then
                        local link = G.Text(info.hyperlink) and info.hyperlink or nil
                        local bound = info.isBound == true
                        local unitPrice, source, name, icon, quality = G.PriceItem(link, info.itemID, bound)
                        if not G.Number(quality) and G.Number(info.quality) then
                            quality = info.quality
                        end
                        local key = tostring(info.itemID) .. ":" .. (bound and "b" or "t")
                        local entry = items[key]
                        if not entry then
                            entry = {
                                itemID = info.itemID,
                                bound = bound,
                                link = link,
                                name = name or (link and link:match("%[(.-)%]")) or ("Item " .. info.itemID),
                                icon = icon or info.iconFileID,
                                quality = G.Number(quality) and quality or nil,
                                count = 0,
                                unitPrice = unitPrice,
                                source = source,
                                value = 0,
                            }
                            items[key] = entry
                        elseif not G.Number(entry.quality) and G.Number(quality) then
                            entry.quality = quality
                        end
                        entry.count = entry.count + info.stackCount
                        entry.value = entry.value + unitPrice * info.stackCount
                        total = total + unitPrice * info.stackCount
                    end
                end
            end
        end
    end
    local carriedTotal = total
    -- Include equipped inventory slots (1..19) so swapping weapons, shields, trinkets,
    -- or Dual Spec / Equipment Sets keeps item count 1 -> 1 (0c delta, zero phantom loot/loss).
    if type(GetInventoryItemID) == "function" then
        for slot = 1, 19 do
            local itemID = G.Read(GetInventoryItemID, "player", slot)
            if G.Number(itemID) and itemID > 0 then
                local link = (type(GetInventoryItemLink) == "function") and G.Read(GetInventoryItemLink, "player", slot) or nil
                if not G.Text(link) then link = nil end
                local cnt = (type(GetInventoryItemCount) == "function") and G.Read(GetInventoryItemCount, "player", slot) or 1
                cnt = (G.Number(cnt) and cnt > 0) and cnt or 1
                local slotIcon = (type(GetInventoryItemTexture) == "function") and G.Read(GetInventoryItemTexture, "player", slot) or nil
                local unitPrice, source, name, icon, quality = G.PriceItem(link, itemID, true)
                local key = tostring(itemID) .. ":b"
                local entry = items[key]
                if not entry then
                    entry = {
                        itemID = itemID,
                        bound = true,
                        link = link,
                        name = name or (link and link:match("%[(.-)%]")) or ("Item " .. itemID),
                        icon = icon or slotIcon,
                        quality = G.Number(quality) and quality or nil,
                        count = 0,
                        unitPrice = unitPrice,
                        source = source,
                        value = 0,
                    }
                    items[key] = entry
                elseif not G.Number(entry.quality) and G.Number(quality) then
                    entry.quality = quality
                end
                entry.count = entry.count + cnt
                entry.value = entry.value + unitPrice * cnt
                total = total + unitPrice * cnt
            end
        end
    end
    lastCarriedBagValue = carriedTotal
    return total, items
end

function G.GetCarriedBagValue()
    return G.Number(lastCarriedBagValue) and lastCarriedBagValue or 0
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

function G.GetItemDisposition(itemID)
    if not G.Number(itemID) then return "sell" end
    local db = G.db
    if db and type(db.itemRules) == "table" and db.itemRules[itemID] == "keep" then
        return "keep"
    end
    return "sell"
end

local function RecordLootHistory(itemID, link, name, icon, source, unitPrice, addCount, quality)
    if not G.Number(itemID) then return end
    local db = G.db or EnsureDB()
    local hist = db.lootHistory
    local now = NowStamp()
    local zone = CurrentZoneLabel()
    local foundIdx, existing
    for i = 1, #hist do
        if hist[i] and hist[i].itemID == itemID then
            foundIdx = i
            existing = hist[i]
            break
        end
    end
    if existing then
        table.remove(hist, foundIdx)
        existing.link = link or existing.link
        existing.name = name or existing.name
        existing.icon = icon or existing.icon
        existing.quality = G.Number(quality) and quality or existing.quality
        existing.source = source or existing.source
        existing.unitPrice = G.Number(unitPrice) and unitPrice or existing.unitPrice or 0
        existing.totalCount = (existing.totalCount or 0) + (addCount or 1)
        existing.lastLootedAt = now
        existing.lastZone = zone
        table.insert(hist, 1, existing)
    else
        table.insert(hist, 1, {
            itemID = itemID,
            link = link,
            name = name or ("Item " .. itemID),
            icon = icon,
            quality = G.Number(quality) and quality or nil,
            source = source or "Vendor",
            unitPrice = G.Number(unitPrice) and unitPrice or 0,
            totalCount = addCount or 1,
            lastLootedAt = now,
            lastZone = zone,
        })
        while #hist > MAX_LOOT_HISTORY do
            table.remove(hist)
        end
    end
end

local function ShiftSessionSeries(sess, fromElapsed, delta)
    if not sess or not G.Number(delta) or delta == 0 then return end
    local startEl = math.max(0, fromElapsed or 0)
    local bucketStart = math.floor(startEl / BASE_TF) * BASE_TF
    local bc = sess.baseCandles
    if type(bc) == "table" then
        for i = 1, #bc do
            local b = bc[i]
            if b then
                local bt = b.t or 0
                if bt == bucketStart then
                    b.c = (b.c or 0) + delta
                    b.h = math.max((b.h or 0) + delta, b.o or 0, b.c)
                    b.l = math.min((b.l or 0) + delta, b.o or 0, b.c)
                elseif bt > bucketStart then
                    b.o = (b.o or 0) + delta
                    b.h = (b.h or 0) + delta
                    b.l = (b.l or 0) + delta
                    b.c = (b.c or 0) + delta
                end
            end
        end
    end
    local pts = sess.points
    if type(pts) == "table" then
        for i = 1, #pts do
            local pt = pts[i]
            if pt then
                local t = pt.t or 0
                if (startEl == 0 and i > 1) or (startEl > 0 and t >= startEl) then
                    pt.v = (pt.v or 0) + delta
                elseif startEl == 0 and #pts == 1 then
                    pt.v = (pt.v or 0) + delta
                end
            end
        end
    end
end

function G.SetItemDisposition(itemID, mode)
    if not G.Number(itemID) then return end
    local db = G.db or EnsureDB()
    mode = (mode == "keep") and "keep" or "sell"
    local prev = G.GetItemDisposition(itemID)
    if prev == mode then return end
    db.itemRules[itemID] = (mode == "keep") and "keep" or nil

    local sess = G.GetActiveSession()
    if sess and type(sess.items) == "table" then
        local heldSum = 0
        local earliest = nil
        local hasLegacy = false
        for _, rec in pairs(sess.items) do
            if type(rec) == "table" and rec.itemID == itemID then
                local hc = rec.heldCopper or 0
                if hc > 0 then
                    heldSum = heldSum + hc
                    if G.Number(rec.firstLootedElapsed) then
                        if earliest == nil or rec.firstLootedElapsed < earliest then
                            earliest = rec.firstLootedElapsed
                        end
                    else
                        hasLegacy = true
                    end
                end
            end
        end
        if heldSum > 0 then
            local delta = (mode == "keep") and -heldSum or heldSum
            sess.lootNet = (sess.lootNet or 0) + delta
            if db.valuationMode ~= "liquid" then
                if earliest ~= nil and not hasLegacy then
                    ShiftSessionSeries(sess, earliest, delta)
                else
                    local netVal = G.SessionNet(sess)
                    EnsureActiveCandle(sess, netVal)
                    RecordPoint(sess, sess.activeElapsed or 0, netVal)
                end
            end
        end
    end
    if G.RefreshAll then G.RefreshAll() end
end

function G.ToggleItemDisposition(itemID)
    local cur = G.GetItemDisposition(itemID)
    G.SetItemDisposition(itemID, cur == "keep" and "sell" or "keep")
end

function G.GetSessionLootItems(sess)
    sess = sess or G.GetActiveSession()
    local list = {}
    if sess and type(sess.items) == "table" then
        for _, rec in pairs(sess.items) do
            if type(rec) == "table" and G.Number(rec.itemID) then
                list[#list + 1] = rec
            end
        end
    end
    table.sort(list, function(a, b)
        local ta, tb = a.lastLootedAt or 0, b.lastLootedAt or 0
        if ta ~= tb then return ta > tb end
        local va, vb = a.totalCopper or 0, b.totalCopper or 0
        if va ~= vb then return va > vb end
        return (a.name or "") < (b.name or "")
    end)
    return list
end

function G.GetAllLootHistory()
    local db = G.db or EnsureDB()
    local out = {}
    local seen = {}
    for _, h in ipairs(db.lootHistory or {}) do
        if type(h) == "table" and G.Number(h.itemID) then
            out[#out + 1] = h
            seen[h.itemID] = true
        end
    end
    local sess = G.GetActiveSession()
    if sess and type(sess.items) == "table" then
        for _, rec in pairs(sess.items) do
            if type(rec) == "table" and G.Number(rec.itemID) and not seen[rec.itemID] then
                seen[rec.itemID] = true
                out[#out + 1] = {
                    itemID = rec.itemID,
                    link = rec.link,
                    name = rec.name,
                    icon = rec.icon,
                    quality = rec.quality,
                    source = rec.source or "Vendor",
                    unitPrice = rec.unitPrice or (rec.lootedCount and rec.lootedCount > 0 and math.floor((rec.totalCopper or 0) / rec.lootedCount + 0.5) or 0),
                    totalCount = rec.lootedCount or rec.count or 1,
                    lastLootedAt = rec.lastLootedAt or 0,
                }
            end
        end
    end
    return out
end

local function AppendSessionEvent(sess, ev)
    if not sess or type(ev) ~= "table" then return end
    if type(sess.events) ~= "table" then sess.events = {} end
    local list = sess.events
    list[#list + 1] = ev
    while #list > MAX_SESSION_EVENTS do
        table.remove(list, 1)
    end
end

local function AppendNWEvent(nw, ev)
    if not nw or type(ev) ~= "table" then return end
    if type(nw.events) ~= "table" then nw.events = {} end
    local list = nw.events
    list[#list + 1] = ev
    while #list > MAX_NW_EVENTS do
        table.remove(list, 1)
    end
end

function G.RecordNetWorthLootEvent(deltaVal, icon, name, itemID, count)
    if not G.Number(deltaVal) or deltaVal <= 0 then return end
    local db = G.db
    local nw = db and db.netWorth
    if not G.Table(nw) or not G.Number(nw.initializedAt) or nw.initializedAt <= 0 then return end
    AppendNWEvent(nw, {
        t = NowStamp(),
        kind = "loot",
        delta = deltaVal,
        icon = icon or G.PLAYBACK_ICONS.loot,
        label = name or "Loot",
        itemID = itemID,
        count = count or 1,
    })
end

local function RecordLedgerDelta(coinDelta, bagDelta, gainedItems, coinKind)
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

    local now = NowStamp()
    local elapsed = sess.activeElapsed or 0
    if coinDelta ~= 0 then
        local k = coinKind or (coinDelta > 0 and "coin" or "spend")
        AppendSessionEvent(sess, {
            t = elapsed,
            ts = now,
            kind = k,
            delta = coinDelta,
            icon = G.PLAYBACK_ICONS[k] or G.PLAYBACK_ICONS.coin,
            label = sess.zone or CurrentZoneLabel(),
        })
    end
    local topName, topVal = nil, 0
    if gainedItems then
        for key, g in pairs(gainedItems) do
            local rec = sess.items[key]
            if not rec then
                rec = {
                    itemID = g.itemID,
                    link = g.link,
                    name = g.name,
                    icon = g.icon,
                    quality = g.quality,
                    count = 0,
                    lootedCount = 0,
                    heldCount = 0,
                    heldCopper = 0,
                    totalCopper = 0,
                    unitPrice = g.unitPrice or 0,
                    source = g.source,
                    firstLootedElapsed = elapsed,
                    lastLootedAt = now,
                }
                sess.items[key] = rec
            end
            rec.link = g.link or rec.link
            rec.icon = g.icon or rec.icon
            rec.quality = G.Number(g.quality) and g.quality or rec.quality
            rec.unitPrice = g.unitPrice or rec.unitPrice
            rec.lootedCount = (rec.lootedCount or rec.count or 0) + (g.deltaCount or 0)
            rec.count = rec.lootedCount
            rec.heldCount = (rec.heldCount or 0) + (g.deltaCount or 0)
            rec.heldCopper = (rec.heldCopper or 0) + (g.deltaVal or 0)
            rec.totalCopper = (rec.totalCopper or 0) + (g.deltaVal or 0)
            rec.source = g.source or rec.source
            rec.lastLootedAt = now
            if (not g.kept) and (g.deltaVal or 0) > 0 then
                AppendSessionEvent(sess, {
                    t = elapsed,
                    ts = now,
                    kind = "loot",
                    delta = g.deltaVal,
                    icon = g.icon or G.PLAYBACK_ICONS.loot,
                    label = g.name or "Loot",
                    itemID = g.itemID,
                    count = g.deltaCount or 1,
                })
                G.RecordNetWorthLootEvent(g.deltaVal, g.icon, g.name, g.itemID, g.deltaCount)
                if g.deltaVal > topVal then
                    topVal = g.deltaVal
                    topName = g.name
                end
            end
        end
    end

    local netVal = G.SessionNet(sess)
    local cur = EnsureActiveCandle(sess, netVal)
    RecordPoint(sess, elapsed, netVal)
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
        if G.RecordNetWorth then G.RecordNetWorth(m) end
        return
    end
    local delta = m - lastMoney
    lastMoney = m
    local kind = (delta ~= 0) and ClassifyMoneyDelta(delta) or nil
    if G.RecordNetWorth then G.RecordNetWorth(m, nil, kind) end
    if delta == 0 then return end
    if IsTransferSuppressed() then
        transferDirty = true
        return
    end
    RecordLedgerDelta(delta, 0, nil, kind)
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

    -- Strict session-held count-delta accounting:
    -- 1. Only items whose stack quantity actually changed affect lootNet (untouched items = 0c).
    -- 2. Items marked KEEP are logged to Looted Items History but contribute 0c on both gain and removal.
    -- 3. Removals (destroying junk, equipping, consuming) only unwind quantities actually looted
    --    during THIS session (heldCount); destroying/using pre-session items contributes 0c.
    local bagDelta = 0
    local gained
    local touchedItems = false

    local function UnwindRemoved(key, removed)
        if not sess or not sess.items or removed <= 0 then return end
        local rec = sess.items[key]
        if not rec then return end
        local held = rec.heldCount or 0
        local fromSession = math.min(removed, held)
        if fromSession <= 0 then return end
        local deductVal
        if fromSession >= held then
            deductVal = rec.heldCopper or 0
        else
            deductVal = math.floor(((rec.heldCopper or 0) / held) * fromSession + 0.5)
        end
        rec.heldCount = math.max(0, held - fromSession)
        rec.heldCopper = math.max(0, (rec.heldCopper or 0) - deductVal)
        touchedItems = true
        if G.GetItemDisposition(rec.itemID) ~= "keep" then
            bagDelta = bagDelta - deductVal
        end
    end

    -- Pass 1: Process all removals first (including vendor sales during MERCHANT_SHOW)
    -- and track tradeable (:t) removals by itemID to detect BoE bind-on-equip transitions.
    local tradeRemoved = {}
    for key, cur in pairs(items) do
        local prev = lastBagItems[key]
        local prevCount = prev and prev.count or 0
        local dc = (cur.count or 0) - prevCount
        if dc < 0 then
            local rem = -dc
            if prev and not prev.bound and G.Number(prev.itemID) then
                tradeRemoved[prev.itemID] = (tradeRemoved[prev.itemID] or 0) + rem
            end
            UnwindRemoved(key, rem)
        end
    end
    for key, prev in pairs(lastBagItems) do
        if not items[key] then
            local removed = prev.count or 0
            if removed > 0 then
                if not prev.bound and G.Number(prev.itemID) then
                    tradeRemoved[prev.itemID] = (tradeRemoved[prev.itemID] or 0) + removed
                end
                UnwindRemoved(key, removed)
            end
        end
    end

    -- Pass 2: Process additions (skip vendor purchases while MERCHANT_SHOW is open,
    -- and skip :t -> :b bind-on-equip transitions when equipping a newly-looted BoE).
    local merchantBuying = IsMerchantBuying()
    for key, cur in pairs(items) do
        local prev = lastBagItems[key]
        local prevCount = prev and prev.count or 0
        local dc = (cur.count or 0) - prevCount
        if dc > 0 and not merchantBuying then
            if cur.bound and G.Number(cur.itemID) and (tradeRemoved[cur.itemID] or 0) > 0 then
                local boundTrans = math.min(dc, tradeRemoved[cur.itemID])
                dc = dc - boundTrans
                tradeRemoved[cur.itemID] = tradeRemoved[cur.itemID] - boundTrans
            end
            if dc > 0 and G.Number(cur.itemID) then
                local returned = ConsumePendingAHReturn(cur.itemID, dc)
                if returned > 0 then
                    dc = dc - returned
                end
            end
            if dc > 0 then
                local unitPrice = cur.unitPrice or 0
                local dv = dc * unitPrice
                local kept = (G.GetItemDisposition(cur.itemID) == "keep")
                if not kept then
                    bagDelta = bagDelta + dv
                end
                if costBasis then costBasis[key] = unitPrice end
                RecordLootHistory(cur.itemID, cur.link, cur.name, cur.icon, cur.source, unitPrice, dc, cur.quality)
                gained = gained or {}
                gained[key] = {
                    itemID = cur.itemID,
                    link = cur.link,
                    name = cur.name,
                    icon = cur.icon,
                    quality = cur.quality,
                    source = cur.source,
                    unitPrice = unitPrice,
                    deltaCount = dc,
                    deltaVal = dv,
                    kept = kept,
                }
            end
        end
    end

    lastBagValue, lastBagItems = bagVal, items
    if bagDelta ~= 0 or gained then
        RecordLedgerDelta(0, bagDelta, gained)
    elseif touchedItems and G.RefreshAll then
        G.RefreshAll()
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

    local pace = db.dampenOutliers and coreGPH or rawGPH
    return {
        net = net,
        coinNet = sess and sess.coinNet or 0,
        lootNet = sess and sess.lootNet or 0,
        coinEarned = sess and sess.coinEarned or 0,
        coinSpent = sess and sess.coinSpent or 0,
        activeElapsed = elapsed,
        rawGPH = rawGPH,
        coreGPH = coreGPH,
        gph = pace,
        projected15m = net + pace * 0.25,
        projected30m = net + pace * 0.5,
        projected60m = net + pace,
        sigma15m = sigmaPerHour * 0.5,
        sigma60m = sigmaPerHour,
        warmingUp = warmingUp,
        paused = sess and sess.paused == true or false,
        afkPaused = (not G.demoMode) and (db.pauseOnAFK == true) and (G.isAFK == true),
    }
end

function G.ProjectHorizon(fc, minutes)
    local m = G.Number(minutes) and math.max(1, minutes) or 60
    local hours = m / 60
    local target = (fc and fc.net or 0) + (fc and fc.gph or 0) * hours
    local sigma = (fc and fc.sigma60m or 0) * math.sqrt(hours)
    return target, sigma
end

function G.FormatMinutesTag(minutes)
    local m = math.floor((G.Number(minutes) and minutes or 60) + 0.5)
    if m >= 60 and (m % 60) == 0 then
        return tostring(math.floor(m / 60)) .. "h"
    end
    return tostring(m) .. "m"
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
    local demoNow = NowStamp()
    local demoEvents = {}
    local demoItemIcons = {
        ["Runecloth"] = 132903,
        ["Dreamfoil"] = 134204,
        ["Plaguebloom"] = 134220,
        ["Righteous Orb"] = 135241,
        ["Large Brilliant Shard"] = 132874,
        ["Mountain Silversage"] = 134216,
        ["Arcane Crystal"] = 134112,
        ["Thorium Ore"] = 134578,
        ["Essence of Water"] = 132861,
        ["Black Lotus"] = 134214,
        ["Larval Acid"] = 134436,
    }
    for i, s in ipairs(steps) do
        local evT = (i - 1) * 300 + 140
        local kind, icon
        if s.item == "Repairs" then
            kind = "repair"
            icon = G.PLAYBACK_ICONS.repair
        elseif s.d < 0 then
            kind = "vendor"
            icon = G.PLAYBACK_ICONS.vendor
        elseif (i % 4) == 0 then
            kind = "sale"
            icon = G.PLAYBACK_ICONS.sale
        else
            kind = "loot"
            icon = demoItemIcons[s.item] or G.PLAYBACK_ICONS.loot
        end
        demoEvents[#demoEvents + 1] = {
            t = evT,
            ts = demoNow - totalElapsed + evT,
            kind = kind,
            delta = s.d,
            icon = icon,
            label = s.item,
        }
    end
    return {
        startedAt = demoNow - totalElapsed,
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
        events = demoEvents,
        items = {
            ["13468:t"] = { itemID = 13468, name = "Black Lotus", icon = 134214, quality = 2, count = 1, lootedCount = 1, heldCount = 1, heldCopper = 85000, totalCopper = 85000, unitPrice = 85000, source = "AH", firstLootedElapsed = 4500, lastLootedAt = demoNow - 600 },
            ["12811:t"] = { itemID = 12811, name = "Righteous Orb", icon = 135241, quality = 2, count = 2, lootedCount = 2, heldCount = 2, heldCopper = 62000, totalCopper = 62000, unitPrice = 31000, source = "AH", firstLootedElapsed = 1200, lastLootedAt = demoNow - 1200 },
            ["13466:t"] = { itemID = 13466, name = "Plaguebloom", icon = 134220, quality = 1, count = 18, lootedCount = 18, heldCount = 18, heldCopper = 41500, totalCopper = 41500, unitPrice = 2306, source = "AH", firstLootedElapsed = 900, lastLootedAt = demoNow - 300 },
            ["13463:t"] = { itemID = 13463, name = "Dreamfoil", icon = 134204, quality = 1, count = 14, lootedCount = 14, heldCount = 14, heldCopper = 33000, totalCopper = 33000, unitPrice = 2357, source = "AH", firstLootedElapsed = 300, lastLootedAt = demoNow - 180 },
            ["14047:t"] = { itemID = 14047, name = "Runecloth", icon = 132903, quality = 1, count = 64, lootedCount = 64, heldCount = 64, heldCopper = 19200, totalCopper = 19200, unitPrice = 300, source = "Vendor", firstLootedElapsed = 60, lastLootedAt = demoNow - 60 },
        },
    }
end

-- Permanent, non-resettable Net Worth Ledger (multi-tier sparse OHLCV)
local NW_TF_15M = 900
local NW_TF_1H = 3600
local NW_TF_1D = 86400
local MAX_NW_15M = 720
local MAX_NW_1H = 1440
local MAX_NW_MILESTONES = 60

function G.FormatTimestamp(ts, fmt)
    local fn = date or (os and os.date)
    if type(fn) == "function" and G.Number(ts) and ts > 0 then
        local ok, res = pcall(fn, fmt or "%b %d", ts)
        if ok and G.Text(res) then return res end
    end
    return ""
end

local function YearStartStamp(ts)
    local fn = date or (os and os.date)
    local tFn = time or (os and os.time)
    if type(fn) == "function" and type(tFn) == "function" and G.Number(ts) and ts > 0 then
        local ok, d = pcall(fn, "*t", ts)
        if ok and type(d) == "table" and d.year then
            local ok2, y0 = pcall(tFn, { year = d.year, month = 1, day = 1, hour = 0, min = 0, sec = 0 })
            if ok2 and G.Number(y0) then return y0 end
        end
    end
    return math.max(0, (ts or 0) - 365 * 86400)
end

function G.FormatShortDate(ts, spanSec)
    if not G.Number(ts) or ts <= 0 then return "" end
    local span = G.Number(spanSec) and spanSec or 86400
    if span <= 86400 * 1.5 then
        return G.FormatTimestamp(ts, "%H:%M")
    elseif span <= 86400 * 180 then
        return G.FormatTimestamp(ts, "%b %d")
    else
        return G.FormatTimestamp(ts, "%b '%y")
    end
end

function G.FormatHoverDate(ts)
    if not G.Number(ts) or ts <= 0 then return "" end
    return G.FormatTimestamp(ts, "%b %d %H:%M")
end

local function CurrentPlayerLevel()
    if type(UnitLevel) ~= "function" then return 1 end
    local lvl = G.Read(UnitLevel, "player")
    if G.Number(lvl) and lvl >= 1 then return math.floor(lvl) end
    return nil
end

local function UpsertNWCandle(arr, tf, maxLen, ts, money, absDelta, level)
    local bStart = math.floor(ts / tf) * tf
    local n = #arr
    if n == 0 then
        arr[1] = { t = bStart, o = money, h = money, l = money, c = money, vol = absDelta, lvl = level }
        return arr[1]
    end
    local last = arr[n]
    if bStart <= (last.t or 0) then
        if money > (last.h or money) then last.h = money end
        if money < (last.l or money) then last.l = money end
        last.c = money
        last.vol = (last.vol or 0) + absDelta
        last.lvl = level
        return last
    end
    local prevC = G.Number(last.c) and last.c or money
    local bar = {
        t = bStart,
        o = prevC,
        h = math.max(prevC, money),
        l = math.min(prevC, money),
        c = money,
        vol = absDelta,
        lvl = level,
    }
    arr[n + 1] = bar
    if maxLen and #arr > maxLen then
        table.remove(arr, 1)
    end
    return bar
end

local function AddNWMilestone(nw, kind, ts, gold, delta, level, zone, note)
    if not nw or type(nw.milestones) ~= "table" then return end
    local list = nw.milestones
    if kind == "gain" or kind == "spend" or kind == "ath" then
        local scanMax = math.min(3, #list)
        for i = 1, scanMax do
            local m = list[i]
            if m and m.kind == kind and math.abs(ts - (m.t or 0)) <= 15 and m.zone == zone then
                m.t = ts
                m.gold = gold
                if kind == "ath" then
                    m.delta = delta or m.delta or 0
                else
                    m.delta = (m.delta or 0) + (delta or 0)
                end
                m.level = level
                return
            end
        end
    end
    table.insert(list, 1, {
        t = ts,
        kind = kind,
        gold = gold,
        delta = delta or 0,
        level = level,
        zone = zone,
        note = note or zone or "",
    })
    while #list > MAX_NW_MILESTONES do
        table.remove(list)
    end
end

function G.RecordNetWorth(explicitMoney, explicitLevel, eventKind)
    local db = G.db or EnsureDB()
    local money = G.Number(explicitMoney) and explicitMoney or G.Read(GetMoney)
    if not G.Number(money) or money < 0 then return nil end
    local level = (G.Number(explicitLevel) and explicitLevel >= 1) and math.floor(explicitLevel) or CurrentPlayerLevel()
    if not level then return nil end
    local now = NowStamp()
    local zone = CurrentZoneLabel()

    local nw = db.netWorth
    if not G.Table(nw) or not G.Number(nw.initializedAt) or nw.initializedAt <= 0 then
        nw = {
            initializedAt = now,
            startGold = money,
            currentGold = money,
            currentLevel = level,
            ath = money,
            athAt = now,
            atl = money,
            atlAt = now,
            totalEarned = 0,
            totalSpent = 0,
            candles15m = {},
            candles1h = {},
            candles1d = {},
            levels = {},
            milestones = {},
            events = {},
        }
        db.netWorth = nw
        UpsertNWCandle(nw.candles15m, NW_TF_15M, MAX_NW_15M, now, money, 0, level)
        UpsertNWCandle(nw.candles1h, NW_TF_1H, MAX_NW_1H, now, money, 0, level)
        UpsertNWCandle(nw.candles1d, NW_TF_1D, nil, now, money, 0, level)
        nw.levels[1] = {
            level = level,
            startedAt = now,
            startGold = money,
            endAt = nil,
            endGold = money,
            highGold = money,
            lowGold = money,
            earned = 0,
            spent = 0,
        }
        AddNWMilestone(nw, "start", now, money, 0, level, zone, "Tracking started")
        return nw
    end

    if type(nw.candles15m) ~= "table" then nw.candles15m = {} end
    if type(nw.candles1h) ~= "table" then nw.candles1h = {} end
    if type(nw.candles1d) ~= "table" then nw.candles1d = {} end
    if type(nw.levels) ~= "table" then nw.levels = {} end
    if type(nw.milestones) ~= "table" then nw.milestones = {} end
    if type(nw.events) ~= "table" then nw.events = {} end

    local prevGold = G.Number(nw.currentGold) and nw.currentGold or money
    local delta = money - prevGold
    local absDelta = math.abs(delta)

    if level > (nw.currentLevel or 0) then
        local prevLvl = nw.levels[#nw.levels]
        if prevLvl and not prevLvl.endAt then
            prevLvl.endAt = now
            prevLvl.endGold = prevGold
        end
        nw.levels[#nw.levels + 1] = {
            level = level,
            startedAt = now,
            startGold = money,
            endAt = nil,
            endGold = money,
            highGold = money,
            lowGold = money,
            earned = 0,
            spent = 0,
        }
        nw.currentLevel = level
        AddNWMilestone(nw, "level", now, money, 0, level, zone, "Reached Lv " .. level)
    elseif #nw.levels == 0 then
        nw.levels[1] = {
            level = level,
            startedAt = nw.initializedAt or now,
            startGold = nw.startGold or money,
            endAt = nil,
            endGold = money,
            highGold = money,
            lowGold = money,
            earned = 0,
            spent = 0,
        }
        nw.currentLevel = level
    end

    nw.currentGold = money
    local curLvl = nw.levels[#nw.levels]
    if curLvl then
        curLvl.endGold = money
        if money > (curLvl.highGold or money) then curLvl.highGold = money end
        if money < (curLvl.lowGold or money) then curLvl.lowGold = money end
    end

    if delta > 0 then
        nw.totalEarned = (nw.totalEarned or 0) + delta
        if curLvl then curLvl.earned = (curLvl.earned or 0) + delta end
    elseif delta < 0 then
        nw.totalSpent = (nw.totalSpent or 0) + absDelta
        if curLvl then curLvl.spent = (curLvl.spent or 0) + absDelta end
    end

    if money > (nw.ath or 0) then
        local brokeATH = (nw.ath or 0) > 0 and (money - (nw.ath or 0)) >= 10000
        nw.ath = money
        nw.athAt = now
        if brokeATH and (now - (nw.initializedAt or now)) >= 60 then
            AddNWMilestone(nw, "ath", now, money, delta, level, zone, "New All-Time High")
        end
    end
    if nw.atl == nil or money < nw.atl then
        nw.atl = money
        nw.atlAt = now
    end

    local swingMin = (money < 500000) and 10000 or 50000
    if absDelta >= swingMin then
        AddNWMilestone(nw, delta > 0 and "gain" or "spend", now, money, delta, level, zone, zone)
    end

    if delta ~= 0 then
        local k = eventKind or (delta > 0 and "coin" or "spend")
        AppendNWEvent(nw, {
            t = now,
            kind = k,
            delta = delta,
            icon = G.PLAYBACK_ICONS[k] or G.PLAYBACK_ICONS.coin,
            label = zone,
        })
    end

    local last15 = nw.candles15m[#nw.candles15m]
    if delta ~= 0 or not last15 or (now - (last15.t or 0)) >= NW_TF_15M then
        UpsertNWCandle(nw.candles15m, NW_TF_15M, MAX_NW_15M, now, money, absDelta, level)
        UpsertNWCandle(nw.candles1h, NW_TF_1H, MAX_NW_1H, now, money, absDelta, level)
        UpsertNWCandle(nw.candles1d, NW_TF_1D, nil, now, money, absDelta, level)
    end
    return nw
end

local function FilterNWCandles(src, winStart, winEnd)
    local out = {}
    local priorClose = nil
    if type(src) ~= "table" then return out, nil end
    for i = 1, #src do
        local b = src[i]
        if b then
            local bt = b.t or 0
            if bt < winStart then
                priorClose = b.c
            elseif bt <= winEnd then
                out[#out + 1] = b
            end
        end
    end
    return out, priorClose
end

local function RebucketNWCandles(src, tf)
    local out = {}
    local cur, curBucket = nil, nil
    for i = 1, #src do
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
                lvl = b.lvl,
            }
            curBucket = bStart
            out[#out + 1] = cur
        else
            if (b.h or 0) > cur.h then cur.h = b.h end
            if (b.l or 0) < cur.l then cur.l = b.l end
            cur.c = b.c or 0
            cur.vol = cur.vol + (b.vol or 0)
            if b.lvl then cur.lvl = b.lvl end
        end
    end
    return out
end

local MAX_NW_LINE_BINS = 140
local NW_LINE_REBUCKET_STEPS = { 1800, 3600, 7200, 14400, 28800, 43200, 86400, 172800, 259200, 604800 }

local function BuildNetWorthLinePoints(c15, c1h, c1d, fallbackCandles, fallbackSpan, periodOpen, effEnd, nw, isLiveWindow)
    local t15Start = (type(c15) == "table" and #c15 > 0) and (c15[1].t or nil) or nil
    local t1hStart = (type(c1h) == "table" and #c1h > 0) and (c1h[1].t or nil) or nil
    local cut1d = t1hStart or t15Start

    local rawBars = {}
    local function PushBar(b, span)
        if not b then return end
        local bt = b.t or effEnd
        local endT = math.max(bt, math.min(bt + span, effEnd))
        local o = b.o or b.c or 0
        local c = b.c or o
        local h = math.max(b.h or o, o, c)
        local l = math.min(b.l or o, o, c)
        local isATH = nw and G.Number(nw.ath) and G.Number(nw.athAt)
            and nw.athAt >= bt and nw.athAt <= (bt + span) and h >= nw.ath
        local isATL = nw and G.Number(nw.atl) and G.Number(nw.atlAt)
            and nw.atlAt >= bt and nw.atlAt <= (bt + span) and l <= nw.atl
        local dt = endT - bt
        local hT = isATH and G.Clamp(nw.athAt, bt, endT) or (bt + dt * ((c >= o) and 0.67 or 0.33))
        local lT = isATL and G.Clamp(nw.atlAt, bt, endT) or (bt + dt * ((c >= o) and 0.33 or 0.67))
        rawBars[#rawBars + 1] = {
            t = bt,
            endT = endT,
            span = span,
            o = o,
            h = h,
            l = l,
            c = c,
            lvl = b.lvl,
            oLvl = b.lvl,
            hLvl = b.lvl,
            lLvl = b.lvl,
            hT = hT,
            lT = lT,
            isATH = isATH == true,
            isATL = isATL == true,
        }
    end

    if type(c1d) == "table" then
        for i = 1, #c1d do
            local b = c1d[i]
            if b and (not cut1d or ((b.t or 0) + NW_TF_1D) <= cut1d) then
                PushBar(b, NW_TF_1D)
            end
        end
    end
    if type(c1h) == "table" then
        for i = 1, #c1h do
            local b = c1h[i]
            if b and (not t15Start or ((b.t or 0) + NW_TF_1H) <= t15Start) then
                PushBar(b, NW_TF_1H)
            end
        end
    end
    if type(c15) == "table" then
        for i = 1, #c15 do
            PushBar(c15[i], NW_TF_15M)
        end
    end
    if #rawBars == 0 and type(fallbackCandles) == "table" then
        local span = math.max(60, fallbackSpan or NW_TF_15M)
        for i = 1, #fallbackCandles do
            PushBar(fallbackCandles[i], span)
        end
    end

    local bins = rawBars
    if #rawBars > MAX_NW_LINE_BINS then
        local function CompressBars(src, step)
            local out = {}
            local cur, curKey = nil, nil
            for i = 1, #src do
                local b = src[i]
                local bk = math.floor((b.t or 0) / step)
                if not cur or bk ~= curKey then
                    cur = {
                        t = b.t,
                        endT = b.endT,
                        o = b.o,
                        h = b.h,
                        l = b.l,
                        c = b.c,
                        lvl = b.lvl,
                        oLvl = b.oLvl,
                        hLvl = b.hLvl,
                        lLvl = b.lLvl,
                        hT = b.hT,
                        lT = b.lT,
                        isATH = b.isATH,
                        isATL = b.isATL,
                    }
                    curKey = bk
                    out[#out + 1] = cur
                else
                    if b.endT > cur.endT then cur.endT = b.endT end
                    cur.c = b.c
                    if b.lvl then cur.lvl = b.lvl end
                    if b.h > cur.h or (b.h == cur.h and b.isATH and not cur.isATH) then
                        cur.h = b.h
                        cur.hT = b.hT
                        cur.hLvl = b.hLvl or b.lvl
                        cur.isATH = cur.isATH or b.isATH
                    end
                    if b.l < cur.l or (b.l == cur.l and b.isATL and not cur.isATL) then
                        cur.l = b.l
                        cur.lT = b.lT
                        cur.lLvl = b.lLvl or b.lvl
                        cur.isATL = cur.isATL or b.isATL
                    end
                end
            end
            return out
        end

        local compressed = nil
        for _, step in ipairs(NW_LINE_REBUCKET_STEPS) do
            local cand = CompressBars(rawBars, step)
            compressed = cand
            if #cand <= MAX_NW_LINE_BINS then break end
        end
        if compressed and #compressed > MAX_NW_LINE_BINS then
            local totalSpan = math.max(1, (rawBars[#rawBars].endT or 0) - (rawBars[1].t or 0))
            local dynStep = math.max(604800, math.ceil(totalSpan / MAX_NW_LINE_BINS))
            compressed = CompressBars(rawBars, dynStep)
        end
        bins = compressed or rawBars
    end

    local points = {}
    local lastT = -math.huge
    local function Emit(t, v, lvl)
        local ts = G.Number(t) and t or effEnd
        if ts < lastT then ts = lastT end
        local last = points[#points]
        if last and last.t == ts and last.v == v then return end
        points[#points + 1] = { t = ts, v = v or 0, lvl = lvl }
        lastT = ts
    end

    local prevEndT, prevLvl = nil, nil
    for i = 1, #bins do
        local bin = bins[i]
        local t0 = bin.t or effEnd
        local t1 = math.max(t0, bin.endT or t0)
        if i == 1 then
            Emit(t0, bin.o, bin.oLvl or bin.lvl)
        elseif prevEndT and t0 > (prevEndT + 1) then
            Emit(t0, bin.o, prevLvl or bin.oLvl or bin.lvl)
        end

        local needH = (bin.h > math.max(bin.o, bin.c)) or (bin.isATH and bin.h > bin.c)
        local needL = (bin.l < math.min(bin.o, bin.c)) or (bin.isATL and bin.l < bin.c)
        local ht = G.Clamp(bin.hT or ((t0 + t1) * 0.5), t0, t1)
        local lt = G.Clamp(bin.lT or ((t0 + t1) * 0.5), t0, t1)

        if needH and needL then
            if math.abs(ht - lt) >= 0.5 then
                if ht < lt then
                    Emit(ht, bin.h, bin.hLvl or bin.lvl)
                    Emit(lt, bin.l, bin.lLvl or bin.lvl)
                else
                    Emit(lt, bin.l, bin.lLvl or bin.lvl)
                    Emit(ht, bin.h, bin.hLvl or bin.lvl)
                end
            elseif bin.c >= bin.o then
                Emit(t0 + (t1 - t0) * 0.33, bin.l, bin.lLvl or bin.lvl)
                Emit(t0 + (t1 - t0) * 0.67, bin.h, bin.hLvl or bin.lvl)
            else
                Emit(t0 + (t1 - t0) * 0.33, bin.h, bin.hLvl or bin.lvl)
                Emit(t0 + (t1 - t0) * 0.67, bin.l, bin.lLvl or bin.lvl)
            end
        elseif needH then
            Emit(ht, bin.h, bin.hLvl or bin.lvl)
        elseif needL then
            Emit(lt, bin.l, bin.lLvl or bin.lvl)
        end

        Emit(t1, bin.c, bin.lvl)
        prevEndT = t1
        prevLvl = bin.lvl
    end

    if isLiveWindow and #points > 0 and effEnd > points[#points].t then
        Emit(effEnd, (nw and nw.currentGold) or points[#points].v, (nw and nw.currentLevel) or points[#points].lvl)
    end
    if #points == 0 then
        points[1] = { t = effEnd, v = periodOpen or (nw and nw.currentGold) or 0, lvl = nw and nw.currentLevel or 1 }
    end
    return points
end

function G.GetNetWorthSeries(rangeKey, levelFilter)
    local db = G.db or EnsureDB()
    local nw = (G.demoMode and G.demoNetWorth) or db.netWorth
    if not G.Table(nw) or not G.Number(nw.initializedAt) or nw.initializedAt <= 0 then
        nw = G.RecordNetWorth()
    end
    local now = NowStamp()
    if not G.Table(nw) then
        local m = G.Read(GetMoney) or 0
        return {
            candles = {}, points = {}, bucketSec = NW_TF_15M,
            winStart = now, winEnd = now, spanSec = 900,
            rangeKey = rangeKey or "all", rangeLabel = "All Time", selectedLevel = nil,
            currentGold = m, periodOpen = m, periodClose = m, periodDelta = 0, periodPct = nil,
            periodHigh = m, periodLow = m, maxDrawdown = 0, maxDrawdownPct = 0,
            ath = m, athAt = now, pctFromATH = 0, atl = m, atlAt = now,
            totalEarned = 0, totalSpent = 0, initializedAt = now,
            bagValue = G.GetCarriedBagValue(), currentLevel = CurrentPlayerLevel() or 1,
            levelMarkers = {}, levels = {}, milestones = {},
        }
    end

    local key = G.NW_RANGE_SET[rangeKey] and rangeKey or (db.nwRange or "all")
    local winStart, winEnd, rangeLabel, selectedLevel = nw.initializedAt or 0, now, "All Time", nil
    local matchedLevelRec = nil
    if G.Number(levelFilter) and type(nw.levels) == "table" then
        for i = #nw.levels, 1, -1 do
            if nw.levels[i] and nw.levels[i].level == levelFilter then
                matchedLevelRec = nw.levels[i]
                break
            end
        end
    end
    if matchedLevelRec then
        winStart = matchedLevelRec.startedAt or nw.initializedAt or 0
        winEnd = matchedLevelRec.endAt or now
        rangeLabel = "Level " .. matchedLevelRec.level
        selectedLevel = matchedLevelRec.level
    elseif key == "1d" then
        winStart = now - 86400; rangeLabel = "1D"
    elseif key == "1w" then
        winStart = now - 7 * 86400; rangeLabel = "1W"
    elseif key == "1m" then
        winStart = now - 30 * 86400; rangeLabel = "1M"
    elseif key == "3m" then
        winStart = now - 90 * 86400; rangeLabel = "3M"
    elseif key == "ytd" then
        winStart = YearStartStamp(now); rangeLabel = "YTD"
    elseif key == "1y" then
        winStart = now - 365 * 86400; rangeLabel = "1Y"
    elseif key == "level" then
        local activeLvl = nw.levels and nw.levels[#nw.levels]
        winStart = (activeLvl and activeLvl.startedAt) or nw.initializedAt or 0
        rangeLabel = "Lv " .. tostring((activeLvl and activeLvl.level) or nw.currentLevel or 1)
    else
        key = "all"
        winStart = nw.initializedAt or 0
        rangeLabel = "All Time"
    end

    local c15, p15 = FilterNWCandles(nw.candles15m, winStart, winEnd)
    local c1h, p1h = FilterNWCandles(nw.candles1h, winStart, winEnd)
    local c1d, p1d = FilterNWCandles(nw.candles1d, winStart, winEnd)

    local spanWindow = math.max(900, winEnd - winStart)
    local chosen, priorClose, bucketSec
    if key == "1d" and not selectedLevel then
        chosen, priorClose, bucketSec = c15, p15, NW_TF_15M
    elseif key == "1w" and not selectedLevel then
        chosen, priorClose, bucketSec = c1h, p1h, NW_TF_1H
        if #chosen < 4 and #c15 > #chosen then chosen, priorClose, bucketSec = c15, p15, NW_TF_15M end
    elseif key == "level" or selectedLevel then
        if spanWindow <= 2 * 86400 then
            chosen, priorClose, bucketSec = c15, p15, NW_TF_15M
        elseif spanWindow <= 21 * 86400 then
            chosen, priorClose, bucketSec = c1h, p1h, NW_TF_1H
            if #chosen < 4 and #c15 > #chosen then chosen, priorClose, bucketSec = c15, p15, NW_TF_15M end
        else
            chosen, priorClose, bucketSec = c1d, p1d, NW_TF_1D
            if #chosen < 4 and #c1h > #chosen then chosen, priorClose, bucketSec = c1h, p1h, NW_TF_1H end
            if #chosen < 4 and #c15 > #chosen then chosen, priorClose, bucketSec = c15, p15, NW_TF_15M end
        end
    else
        chosen, priorClose, bucketSec = c1d, p1d, NW_TF_1D
        if #chosen < 4 and #c1h > #chosen then chosen, priorClose, bucketSec = c1h, p1h, NW_TF_1H end
        if #chosen < 4 and #c15 > #chosen then chosen, priorClose, bucketSec = c15, p15, NW_TF_15M end
    end

    if #chosen == 0 then
        local fallbackGold = (matchedLevelRec and matchedLevelRec.endGold) or priorClose or nw.currentGold or 0
        local fallbackLvl = (matchedLevelRec and matchedLevelRec.level) or nw.currentLevel or 1
        chosen = { { t = winEnd, o = fallbackGold, h = fallbackGold, l = fallbackGold, c = fallbackGold, vol = 0, lvl = fallbackLvl } }
    end

    local rebucketSteps = { 1800, 3600, 14400, 43200, 86400, 604800 }
    for _, step in ipairs(rebucketSteps) do
        if #chosen <= 110 then break end
        if step > bucketSec then
            chosen = RebucketNWCandles(chosen, step)
            bucketSec = step
        end
    end

    local periodOpen = priorClose or (matchedLevelRec and matchedLevelRec.startGold) or chosen[1].o or nw.startGold or 0
    local periodClose = chosen[#chosen].c or nw.currentGold or 0
    local periodDelta = periodClose - periodOpen
    local periodPct = (periodOpen > 0) and ((periodDelta / periodOpen) * 100) or nil

    local periodHigh, periodLow = -math.huge, math.huge
    local peakSoFar = periodOpen
    local maxDrawdown, maxDrawdownPct = 0, 0
    for i = 1, #chosen do
        local c = chosen[i]
        local hi = c.h or c.c or 0
        local lo = c.l or c.c or 0
        if hi > periodHigh then periodHigh = hi end
        if lo < periodLow then periodLow = lo end
        if hi > peakSoFar then peakSoFar = hi end
        local dd = peakSoFar - lo
        if dd > maxDrawdown then
            maxDrawdown = dd
            maxDrawdownPct = (peakSoFar > 0) and ((dd / peakSoFar) * 100) or 0
        end
    end
    if periodHigh == -math.huge then periodHigh = periodClose end
    if periodLow == math.huge then periodLow = periodClose end

    local effEnd = math.min(now, winEnd)
    local points = BuildNetWorthLinePoints(c15, c1h, c1d, chosen, bucketSec, periodOpen, effEnd, nw, (not selectedLevel))

    local firstT = chosen[1].t or winStart
    local lastT = chosen[#chosen].t or winEnd
    local ptFirstT = (points[1] and points[1].t) or firstT
    local ptLastT = (points[#points] and points[#points].t) or lastT
    local spanSec = math.max(bucketSec, math.max(lastT - firstT, ptLastT - ptFirstT))

    local levelMarkers = {}
    if type(nw.levels) == "table" and not selectedLevel then
        local lvlMinT = math.min(firstT, ptFirstT)
        local lvlMaxT = math.max(lastT + bucketSec, ptLastT)
        for i = 2, #nw.levels do
            local lv = nw.levels[i]
            if lv and G.Number(lv.startedAt) and lv.startedAt >= lvlMinT and lv.startedAt <= lvlMaxT then
                levelMarkers[#levelMarkers + 1] = { t = lv.startedAt, level = lv.level, gold = lv.startGold }
            end
        end
    end

    local ath = nw.ath or periodHigh
    local curGold = nw.currentGold or periodClose
    local pctFromATH = (ath > 0) and (((curGold - ath) / ath) * 100) or 0

    return {
        candles = chosen,
        points = points,
        bucketSec = bucketSec,
        winStart = firstT,
        winEnd = lastT,
        spanSec = spanSec,
        rangeKey = key,
        rangeLabel = rangeLabel,
        selectedLevel = selectedLevel,
        currentGold = curGold,
        periodOpen = periodOpen,
        periodClose = periodClose,
        periodDelta = periodDelta,
        periodPct = periodPct,
        periodHigh = periodHigh,
        periodLow = periodLow,
        maxDrawdown = maxDrawdown,
        maxDrawdownPct = maxDrawdownPct,
        ath = ath,
        athAt = nw.athAt or now,
        pctFromATH = pctFromATH,
        atl = nw.atl or periodLow,
        atlAt = nw.atlAt or now,
        totalEarned = nw.totalEarned or 0,
        totalSpent = nw.totalSpent or 0,
        initializedAt = nw.initializedAt or now,
        bagValue = G.demoMode and 425000 or G.GetCarriedBagValue(),
        currentLevel = nw.currentLevel or 1,
        levelMarkers = levelMarkers,
        levels = nw.levels or {},
        milestones = nw.milestones or {},
    }
end

function G.BuildDemoNetWorth()
    local now = NowStamp()
    local days = 180
    local startTs = now - days * 86400
    local c1d, c1h, c15 = {}, {}, {}
    local levels = {}
    local milestones = {}
    local nwEvents = {}
    local gold = 480000 -- 48g at Lv 40
    local startGold = gold
    local ath, athAt = gold, startTs
    local atl, atlAt = gold, startTs
    local totalEarned, totalSpent = 0, 0
    local curLvl = 40

    levels[1] = {
        level = 40, startedAt = startTs, startGold = gold,
        endAt = nil, endGold = gold, highGold = gold, lowGold = gold, earned = 0, spent = 0,
    }
    milestones[1] = { t = startTs, kind = "start", gold = gold, delta = 0, level = 40, zone = "Tanaris", note = "Tracking started" }

    for d = 0, days do
        local ts = startTs + d * 86400
        local targetLvl = math.min(60, 40 + math.floor(d / 8))
        if targetLvl > curLvl then
            local prev = levels[#levels]
            prev.endAt = ts
            prev.endGold = gold
            curLvl = targetLvl
            levels[#levels + 1] = {
                level = curLvl, startedAt = ts, startGold = gold,
                endAt = nil, endGold = gold, highGold = gold, lowGold = gold, earned = 0, spent = 0,
            }
            table.insert(milestones, 1, {
                t = ts, kind = "level", gold = gold, delta = 0, level = curLvl,
                zone = curLvl >= 55 and "Eastern Plaguelands" or "Un'Goro Crater",
                note = "Reached Lv " .. curLvl,
            })
        end

        local wave = math.sin(d * 0.37) * 45000 + math.cos(d * 0.19) * 30000
        local delta = math.floor(72000 + wave)
        if d == 5 then delta = -380000 end   -- Lv 40 mount purchase dip
        if d == 160 then delta = -650000 end -- Lv 60 epic mount / gear craft dip
        if d == 112 then delta = 420000 end  -- BoE epic AH sale
        if d == 172 then delta = 310000 end  -- Raid/AH surge

        local o = gold
        local c = math.max(80000, gold + delta)
        local realD = c - o
        local h = math.max(o, c) + math.floor(math.abs(realD) * 0.25 + 15000)
        local l = math.max(40000, math.min(o, c) - math.floor(math.abs(realD) * 0.20 + 10000))
        local vol = math.abs(realD) + 45000
        local bDay = math.floor(ts / NW_TF_1D) * NW_TF_1D
        c1d[#c1d + 1] = { t = bDay, o = o, h = h, l = l, c = c, vol = vol, lvl = curLvl }

        if realD > 0 then
            totalEarned = totalEarned + realD
            levels[#levels].earned = levels[#levels].earned + realD
        else
            totalSpent = totalSpent + math.abs(realD)
            levels[#levels].spent = levels[#levels].spent + math.abs(realD)
        end
        levels[#levels].endGold = c
        if h > levels[#levels].highGold then levels[#levels].highGold = h end
        if l < levels[#levels].lowGold then levels[#levels].lowGold = l end

        if h > ath then
            ath = h; athAt = ts
        end
        if l < atl then
            atl = l; atlAt = ts
        end
        if math.abs(realD) >= 250000 then
            table.insert(milestones, 1, {
                t = ts, kind = realD > 0 and "gain" or "spend",
                gold = c, delta = realD, level = curLvl,
                zone = realD > 0 and "Stormwind City" or "Ironforge",
                note = realD > 0 and "Auction House Payout" or "Mount & Training",
            })
        end

        if (d % 4) == 0 or math.abs(realD) >= 200000 then
            local k = realD < 0 and (((d % 2) == 0) and "repair" or "vendor") or (((d % 8) == 0) and "ah" or "sale")
            nwEvents[#nwEvents + 1] = {
                t = bDay + 43200,
                kind = k,
                delta = realD,
                icon = G.PLAYBACK_ICONS[k],
                label = k == "repair" and "Repairs" or (k == "ah" and "Auction House" or "Vendor"),
            }
        end

        -- Populate fine hourly bars for last 14 days
        if d >= days - 14 then
            local subCur = o
            for hr = 0, 23 do
                local hTs = bDay + hr * NW_TF_1H
                if hTs <= now then
                    local frac = (hr + 1) / 24
                    local target = o + realD * frac + math.sin(hr * 0.9 + d) * 18000
                    if hr == 23 then target = c end
                    local hc = math.max(40000, math.floor(target))
                    c1h[#c1h + 1] = {
                        t = hTs, o = subCur,
                        h = math.max(subCur, hc) + 8000,
                        l = math.max(40000, math.min(subCur, hc) - 6000),
                        c = hc, vol = math.floor(vol / 24), lvl = curLvl,
                    }
                    if d >= days - 2 and (hr % 4) == 0 then
                        local kinds = { "sale", "repair", "loot", "vendor" }
                        local k = kinds[((hr / 4) % 4) + 1]
                        local dVal = (k == "repair" or k == "vendor") and -math.max(4500, math.floor(math.abs(hc - subCur) * 0.4))
                            or math.max(8500, math.abs(hc - subCur))
                        nwEvents[#nwEvents + 1] = {
                            t = hTs + 1800,
                            kind = k,
                            delta = dVal,
                            icon = G.PLAYBACK_ICONS[k],
                            label = k == "repair" and "Repairs" or (k == "loot" and "Loot" or "Vendor"),
                        }
                    end
                    -- Populate 15m bars for last 2 days
                    if d >= days - 1 then
                        local qCur = subCur
                        for q = 0, 3 do
                            local qTs = hTs + q * NW_TF_15M
                            if qTs <= now then
                                local qc = (q == 3) and hc or math.floor(subCur + (hc - subCur) * ((q + 1) / 4))
                                c15[#c15 + 1] = {
                                    t = qTs, o = qCur,
                                    h = math.max(qCur, qc) + 3000,
                                    l = math.max(40000, math.min(qCur, qc) - 2500),
                                    c = qc, vol = math.floor(vol / 96), lvl = curLvl,
                                }
                                qCur = qc
                            end
                        end
                    end
                    subCur = hc
                end
            end
        end
        gold = c
    end

    while #milestones > MAX_NW_MILESTONES do table.remove(milestones) end

    return {
        initializedAt = startTs,
        startGold = startGold,
        currentGold = gold,
        currentLevel = curLvl,
        ath = ath,
        athAt = athAt,
        atl = atl,
        atlAt = atlAt,
        totalEarned = totalEarned,
        totalSpent = totalSpent,
        candles15m = c15,
        candles1h = c1h,
        candles1d = c1d,
        levels = levels,
        milestones = milestones,
        events = nwEvents,
    }
end

function G.GetSessionPlaybackTimeline(sess)
    sess = sess or G.GetActiveSession()
    local totalDur = math.max(1, (sess and G.Number(sess.activeElapsed)) and sess.activeElapsed or 0)
    local events = {}
    if sess and type(sess.events) == "table" and #sess.events > 0 then
        for i = 1, #sess.events do
            local e = sess.events[i]
            if type(e) == "table" and G.Number(e.delta) and e.delta ~= 0 then
                events[#events + 1] = {
                    t = G.Clamp(e.t or 0, 0, totalDur),
                    ts = e.ts,
                    kind = e.kind or (e.delta > 0 and "coin" or "spend"),
                    delta = e.delta,
                    icon = e.icon or G.PLAYBACK_ICONS[e.kind] or G.PLAYBACK_ICONS.coin,
                    label = e.label or "",
                }
            end
        end
    else
        -- Historical backfill for existing sessions recorded before event logging
        if sess and type(sess.items) == "table" then
            for _, rec in pairs(sess.items) do
                if type(rec) == "table" and G.Number(rec.totalCopper) and rec.totalCopper > 0
                    and G.GetItemDisposition(rec.itemID) ~= "keep" then
                    local et = G.Number(rec.firstLootedElapsed) and rec.firstLootedElapsed or (totalDur * 0.5)
                    events[#events + 1] = {
                        t = G.Clamp(et, 0, totalDur),
                        kind = "loot",
                        delta = rec.totalCopper,
                        icon = rec.icon or G.PLAYBACK_ICONS.loot,
                        label = rec.name or "Loot",
                    }
                end
            end
        end
        if #events == 0 and sess and type(sess.baseCandles) == "table" then
            for _, c in ipairs(sess.baseCandles) do
                local d = (c.c or 0) - (c.o or 0)
                if math.abs(d) >= 1 then
                    local k = d > 0 and "coin" or "spend"
                    events[#events + 1] = {
                        t = G.Clamp((c.t or 0) + BASE_TF * 0.5, 0, totalDur),
                        kind = k,
                        delta = d,
                        icon = G.PLAYBACK_ICONS[k],
                        label = c.topItem or (sess.zone or ""),
                    }
                end
            end
        end
    end
    table.sort(events, function(a, b) return (a.t or 0) < (b.t or 0) end)

    local pts = (sess and type(sess.points) == "table" and #sess.points > 0) and sess.points or nil
    local bcs = (sess and type(sess.baseCandles) == "table" and #sess.baseCandles > 0) and sess.baseCandles or nil
    local function ValueAt(t)
        if pts then
            if t <= (pts[1].t or 0) then return pts[1].v or 0 end
            local last = pts[#pts]
            if t >= (last.t or 0) then return last.v or 0 end
            for i = 2, #pts do
                local p0, p1 = pts[i - 1], pts[i]
                local t0, t1 = p0.t or 0, p1.t or 0
                if t <= t1 then
                    local frac = (t1 > t0) and ((t - t0) / (t1 - t0)) or 1
                    return (p0.v or 0) + ((p1.v or 0) - (p0.v or 0)) * frac
                end
            end
            return last.v or 0
        elseif bcs then
            for i = #bcs, 1, -1 do
                if (bcs[i].t or 0) <= t then return bcs[i].c or 0 end
            end
            return bcs[1].o or 0
        end
        return G.SessionNet(sess)
    end

    return {
        mode = "session",
        totalDur = totalDur,
        events = events,
        speedScale = 1,
        ValueAt = ValueAt,
    }
end

function G.GetNetWorthPlaybackTimeline(nwSeries)
    local db = G.db or EnsureDB()
    nwSeries = nwSeries or G.GetNetWorthSeries(db.nwRange, G.nwSelectedLevel)
    local nw = (G.demoMode and G.demoNetWorth) or db.netWorth
    local candles = (nwSeries and nwSeries.candles) or {}
    local bucketSec = math.max(60, (nwSeries and nwSeries.bucketSec) or NW_TF_15M)

    -- Contiguous active-bucket timeline so offline days/gaps skip smoothly during playback
    local segs = {}
    local acc = 0
    for i = 1, #candles do
        local c = candles[i]
        local rawStart = c.t or 0
        local rawEnd = rawStart + bucketSec
        segs[i] = {
            pbStart = acc,
            pbEnd = acc + bucketSec,
            rawStart = rawStart,
            rawEnd = rawEnd,
            o = c.o or c.c or 0,
            c = c.c or c.o or 0,
        }
        acc = acc + bucketSec
    end
    local totalDur = math.max(1, acc)

    local function MapRawToActive(rawT)
        if #segs == 0 then return 0 end
        if rawT <= segs[1].rawStart then return 0 end
        local last = segs[#segs]
        if rawT >= last.rawEnd then return last.pbEnd end
        for i = 1, #segs do
            local s = segs[i]
            if rawT >= s.rawStart and rawT <= s.rawEnd then
                local frac = (rawT - s.rawStart) / math.max(1, s.rawEnd - s.rawStart)
                return s.pbStart + frac * (s.pbEnd - s.pbStart)
            elseif rawT < s.rawStart then
                return s.pbStart
            end
        end
        return totalDur
    end

    local linePts = (nwSeries and type(nwSeries.points) == "table") and nwSeries.points or nil
    local function InterpLineValue(pts, rawT)
        local nPts = #pts
        if nPts == 0 then return 0 end
        if rawT <= (pts[1].t or 0) then return pts[1].v or 0 end
        if rawT >= (pts[nPts].t or 0) then return pts[nPts].v or 0 end
        local lo, hi = 1, nPts
        while (hi - lo) > 1 do
            local mid = math.floor((lo + hi) * 0.5)
            if (pts[mid].t or 0) <= rawT then lo = mid else hi = mid end
        end
        local p0, p1 = pts[lo], pts[hi]
        local dt = (p1.t or 0) - (p0.t or 0)
        if dt <= 0 then return p1.v or p0.v or 0 end
        local f = G.Clamp((rawT - (p0.t or 0)) / dt, 0, 1)
        return (p0.v or 0) + ((p1.v or 0) - (p0.v or 0)) * f
    end

    local function SegmentAt(pbT)
        if #segs == 0 then
            local fallbackT = (nwSeries and nwSeries.winEnd) or 0
            local fallbackV = (nwSeries and nwSeries.currentGold) or 0
            return 1, 1, fallbackT, fallbackV
        end
        local t = G.Clamp(pbT or 0, 0, totalDur)
        for i = 1, #segs do
            local s = segs[i]
            if t <= s.pbEnd or i == #segs then
                local frac = G.Clamp((t - s.pbStart) / math.max(1, s.pbEnd - s.pbStart), 0, 1)
                local rawT = s.rawStart + frac * (s.rawEnd - s.rawStart)
                local val
                if db.nwChartMode == "line" and linePts and #linePts >= 2 then
                    val = InterpLineValue(linePts, rawT)
                else
                    val = s.o + (s.c - s.o) * frac
                end
                return i, frac, rawT, val
            end
        end
        local last = segs[#segs]
        return #segs, 1, last.rawEnd, last.c
    end

    local function RawTimeAt(pbT)
        local _, _, rawT = SegmentAt(pbT)
        return rawT
    end

    local function ValueAt(pbT)
        local _, _, _, val = SegmentAt(pbT)
        return val
    end

    local winStart = (#segs > 0) and segs[1].rawStart or ((nwSeries and nwSeries.winStart) or 0)
    local winEnd = (#segs > 0) and segs[#segs].rawEnd or ((nwSeries and nwSeries.winEnd) or 0)
    local events = {}
    if nw and type(nw.events) == "table" and #nw.events > 0 then
        for i = 1, #nw.events do
            local e = nw.events[i]
            if type(e) == "table" and G.Number(e.t) and e.t >= winStart and e.t <= winEnd
                and G.Number(e.delta) and e.delta ~= 0 then
                events[#events + 1] = {
                    t = MapRawToActive(e.t),
                    rawT = e.t,
                    kind = e.kind or (e.delta > 0 and "coin" or "spend"),
                    delta = e.delta,
                    icon = e.icon or G.PLAYBACK_ICONS[e.kind] or G.PLAYBACK_ICONS.coin,
                    label = e.label or "",
                }
            end
        end
    end
    if #events == 0 then
        local coveredBuckets = {}
        if nw and type(nw.milestones) == "table" then
            for i = 1, #nw.milestones do
                local m = nw.milestones[i]
                if type(m) == "table" and G.Number(m.t) and m.t >= winStart and m.t <= winEnd
                    and G.Number(m.delta) and m.delta ~= 0 then
                    local k = m.delta > 0 and "sale" or "spend"
                    events[#events + 1] = {
                        t = MapRawToActive(m.t),
                        rawT = m.t,
                        kind = k,
                        delta = m.delta,
                        icon = G.PLAYBACK_ICONS[k],
                        label = m.note or m.zone or "",
                    }
                    coveredBuckets[math.floor(m.t / bucketSec)] = true
                end
            end
        end
        if #candles > 0 then
            for i = 1, #candles do
                local c = candles[i]
                local bKey = math.floor((c.t or 0) / bucketSec)
                local d = (c.c or 0) - (c.o or 0)
                if (not coveredBuckets[bKey]) and math.abs(d) >= 100 then
                    local k = d > 0 and "coin" or "spend"
                    local rawT = (c.t or 0) + bucketSec * 0.5
                    events[#events + 1] = {
                        t = MapRawToActive(rawT),
                        rawT = rawT,
                        kind = k,
                        delta = d,
                        icon = G.PLAYBACK_ICONS[k],
                        label = "",
                    }
                end
            end
        end
    end
    table.sort(events, function(a, b) return (a.t or 0) < (b.t or 0) end)

    local speedScale = (totalDur > 7200) and math.max(1, totalDur / 3600) or 1

    return {
        mode = "networth",
        totalDur = totalDur,
        events = events,
        speedScale = speedScale,
        bucketSec = bucketSec,
        spanSec = nwSeries and nwSeries.spanSec or totalDur,
        SegmentAt = SegmentAt,
        RawTimeAt = RawTimeAt,
        ValueAt = ValueAt,
    }
end

function G.SetDemoMode(on)
    if G.StopAllPlayback then G.StopAllPlayback() end
    G.demoMode = on == true
    G.demoSession = G.demoMode and G.BuildDemoSession() or nil
    G.demoNetWorth = G.demoMode and G.BuildDemoNetWorth() or nil
    if G.RefreshAll then G.RefreshAll() end
end

function G.ResetSession(archivePrevious)
    if G.StopSessionPlayback then G.StopSessionPlayback() end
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
    ClearAHReturnState()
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
    elseif key == "fullWidthPct" or key == "fullHeightPct" then
        value = G.Snap(value, 5, 70, 200)
    elseif key == "heroFontSize" then
        value = G.Snap(value, 1, 16, 64)
    elseif key == "heroPadX" or key == "heroPadY" then
        value = G.Snap(value, 1, 0, 60)
    elseif key == "heroShadowStrength" then
        value = G.Snap(value, 5, 10, 100)
    elseif key == "popoutWindowMinutes" then
        value = G.Snap(value, 5, 5, 360)
    elseif key == "popoutForecastMinutes" then
        value = G.Snap(value, 5, 5, 180)
    elseif key == "timeframe" then
        if not G.TIMEFRAME_LABELS[value] then return end
    elseif key == "nwRange" then
        if not G.NW_RANGE_SET[value] then return end
        G.nwSelectedLevel = nil
    elseif key == "nwChartMode" then
        if value ~= "line" and value ~= "candles" then return end
    elseif key == "markerStyle" then
        if value ~= "arrow" and value ~= "block" then return end
    elseif key == "outlierGold" then
        value = G.Clamp(value, 1, 10000)
    elseif key == "popoutYZoom" or key == "fullYZoom" or key == "nwYZoom" then
        value = G.Clamp(value, 0.10, 16.0)
    elseif key == "playbackSpeed" then
        value = SnapPlaybackSpeed(value)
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
    if G.ApplyFullGeometry then G.ApplyFullGeometry() end
    if G.RefreshAll then G.RefreshAll() end
end

function G.IsTimeframeEnabled(tf)
    if not G.TIMEFRAME_LABELS[tf] then return false end
    local db = G.db or EnsureDB()
    local map = db.enabledTimeframes
    if type(map) ~= "table" then return true end
    return map[tf] ~= false
end

function G.GetEnabledTimeframes()
    local list = {}
    for _, tf in ipairs(G.TIMEFRAMES) do
        if G.IsTimeframeEnabled(tf) then list[#list + 1] = tf end
    end
    if #list == 0 then list[1] = 300 end
    return list
end

function G.SetTimeframeEnabled(tf, enabled)
    if not G.TIMEFRAME_LABELS[tf] then return false end
    local db = G.db or EnsureDB()
    if type(db.enabledTimeframes) ~= "table" then
        db.enabledTimeframes = {}
        for _, t in ipairs(G.TIMEFRAMES) do db.enabledTimeframes[t] = true end
    end
    local want = (enabled == true)
    if not want and db.enabledTimeframes[tf] ~= false then
        local count = 0
        for _, t in ipairs(G.TIMEFRAMES) do
            if db.enabledTimeframes[t] ~= false then count = count + 1 end
        end
        if count <= 1 then return false end
    end
    db.enabledTimeframes[tf] = want
    if not want and db.timeframe == tf then
        local curIdx = 0
        for i, t in ipairs(G.TIMEFRAMES) do
            if t == tf then curIdx = i; break end
        end
        for step = 1, #G.TIMEFRAMES do
            local cand = G.TIMEFRAMES[((curIdx + step - 1) % #G.TIMEFRAMES) + 1]
            if db.enabledTimeframes[cand] ~= false then
                db.timeframe = cand
                break
            end
        end
    end
    if G.RefreshAll then G.RefreshAll() end
    return true
end

function G.CycleTimeframe()
    local db = G.db or EnsureDB()
    local cur = db.timeframe or 300
    local curIdx = 0
    for i, tf in ipairs(G.TIMEFRAMES) do
        if tf == cur then curIdx = i; break end
    end
    for step = 1, #G.TIMEFRAMES do
        local cand = G.TIMEFRAMES[((curIdx + step - 1) % #G.TIMEFRAMES) + 1]
        if G.IsTimeframeEnabled(cand) then
            G.SetOption("timeframe", cand)
            return cand
        end
    end
    local fallback = G.GetEnabledTimeframes()[1] or 300
    G.SetOption("timeframe", fallback)
    return fallback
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
    local cmd, rest = (msg or ""):lower():match("^%s*(%S*)%s*(.-)%s*$")
    cmd = cmd or ""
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
    elseif cmd == "full" or cmd == "ledger" or cmd == "items" or cmd == "loot" then
        if G.OpenFull then G.OpenFull() end
    elseif cmd == "nw" or cmd == "networth" or cmd == "wealth" then
        if G.OpenFull then G.OpenFull("networth") end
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
    elseif cmd == "shadow" then
        local arg = rest or ""
        if arg == "" or arg == "toggle" then
            G.SetOption("heroShadow", not (G.db.heroShadow ~= false))
            G.Say("Hero text shadow " .. (G.db.heroShadow and "enabled" or "disabled") .. " (" .. tostring(G.db.heroShadowStrength or 55) .. "%).")
        elseif arg == "on" or arg == "off" then
            G.SetOption("heroShadow", arg == "on")
            G.Say("Hero text shadow " .. (G.db.heroShadow and "enabled" or "disabled") .. " (" .. tostring(G.db.heroShadowStrength or 55) .. "%).")
        else
            local num = tonumber((arg:gsub("%%$", "")))
            if G.Number(num) then
                G.SetOption("heroShadowStrength", num)
                G.Say("Hero text shadow strength set to " .. tostring(G.db.heroShadowStrength) .. "%.")
            else
                G.Say("Use /gig shadow on, /gig shadow off, or /gig shadow <10-100>.")
            end
        end
    elseif cmd == "resetzoom" then
        G.db.popoutYZoom = 1.0
        G.db.fullYZoom = 1.0
        G.db.nwYZoom = 1.0
        if G.RefreshAll then G.RefreshAll() end
        G.Say("Vertical chart zoom reset to Auto (1.0x).")
    elseif cmd == "resetpos" or cmd == "resetsize" then
        G.db.pos = nil
        G.db.popoutScale = 1.0
        G.db.popoutWidthPct = 100
        G.db.popoutHeightPct = 100
        G.db.fullPos = nil
        G.db.fullWidthPct = 100
        G.db.fullHeightPct = 100
        if G.ApplyPopoutGeometry then G.ApplyPopoutGeometry() end
        if G.ApplyFullGeometry then G.ApplyFullGeometry() end
        if G.RefreshAll then G.RefreshAll() end
        G.Say("Popout (320x180) and Full Ledger (960x540) sizes and positions reset to 16:9 defaults.")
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
        description = "TradingView-style Gold-per-Hour popout, candlesticks, forecasts, and permanent multi-timeframe Net Worth charts.",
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
    "PLAYER_EQUIPMENT_CHANGED", "MERCHANT_SHOW", "MERCHANT_CLOSED", "MERCHANT_UPDATE",
    "UPDATE_INVENTORY_DURABILITY",
    "BANKFRAME_OPENED", "BANKFRAME_CLOSED", "MAIL_SHOW", "MAIL_INBOX_UPDATE", "MAIL_CLOSED",
    "TRADE_SHOW", "TRADE_CLOSED", "AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED",
    "ZONE_CHANGED_NEW_AREA", "PLAYER_FLAGS_CHANGED", "PLAYER_LEVEL_UP",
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

local function HasSessionActivity(sess)
    if type(sess) ~= "table" then return false end
    if (sess.activeElapsed or 0) > 0 then return true end
    if (sess.coinNet or 0) ~= 0 or (sess.lootNet or 0) ~= 0 then return true end
    if type(sess.events) == "table" and #sess.events > 0 then return true end
    return false
end

driver:SetScript("OnEvent", function(_, event, arg1, arg2)
    if event == "ADDON_LOADED" then
        if arg1 == ADDON then
            EnsureDB()
            HookMailLoot()
            HookRepair()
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
        G.RecordNetWorth()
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
        G.BaselineLedgers()
        G.RecordNetWorth()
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
        local didPromptLogin = false
        if isInitial and not isReload and G.db.resetOnLogin and HasSessionActivity(G.db.session) then
            if G.ShowLoginResetPrompt then
                G.ShowLoginResetPrompt()
                didPromptLogin = true
            end
        end
        G.CheckInstanceEntry(isInitial, isReload, didPromptLogin)
    elseif event == "PLAYER_LEVEL_UP" then
        local newLvl = G.Number(arg1) and arg1 or nil
        G.RecordNetWorth(nil, newLvl)
        if G.RefreshAll then G.RefreshAll() end
    elseif event == "PLAYER_FLAGS_CHANGED" then
        if G.Public(arg1) and arg1 == "player" then
            G.UpdateAFKState()
        end
    elseif event == "PLAYER_MONEY" then
        G.PollMoney()
    elseif event == "BAG_UPDATE_DELAYED" or event == "PLAYER_EQUIPMENT_CHANGED" then
        bagScanPending = true
    elseif event == "MERCHANT_SHOW" then
        activeWindows.merchant = true
        merchantClosedAt = 0
        HookRepair()
        local rc = G.Read(GetRepairAllCost)
        lastRepairCost = G.Number(rc) and rc or 0
    elseif event == "MERCHANT_UPDATE" or event == "UPDATE_INVENTORY_DURABILITY" then
        if activeWindows.merchant then
            CheckRepairCostDrop()
        end
    elseif event == "MERCHANT_CLOSED" then
        activeWindows.merchant = nil
        merchantClosedAt = NowClock()
        lastRepairCost = 0
    elseif event == "BANKFRAME_OPENED" then G.SetTransferWindow("bank", true)
    elseif event == "BANKFRAME_CLOSED" then G.SetTransferWindow("bank", false)
    elseif event == "MAIL_SHOW" then
        G.SetTransferWindow("mail", true)
        HookMailLoot()
        OnInboxSnapshot(true)
    elseif event == "MAIL_INBOX_UPDATE" then
        if activeWindows.mail then
            OnInboxSnapshot(false)
        end
    elseif event == "MAIL_CLOSED" then
        OnMailClosed()
        G.SetTransferWindow("mail", false)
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
