local _, _AMX = ...; local addon = _AMX and _AMX.Module and _AMX.Module("DoubleTargetFrame") or _AMX
local Chunks = {}
addon.ProgressiveChunks = Chunks

local min, max = math.min, math.max

local function Secret(value)
    return issecretvalue and issecretvalue(value) or false
end

local function Amount(value)
    return Secret(value) or (type(value) == "number" and value >= 0 and value < math.huge)
end

local function Zero(value)
    return not Secret(value) and value == 0
end

local function Call(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, result = pcall(fn, ...)
    if ok then return result end
end

local function Native(calc, getter, fields)
    if not pcall(calc.SetPredictedValues, calc, fields) then return end
    local amount = Call(calc[getter], calc)
    if Amount(amount) then return amount end
end

local function Calculators(state)
    if state.diff == nil then
        local diff = Call(CreateUnitHealPredictionCalculator)
        local sum = Call(CreateUnitHealPredictionCalculator)
        local one = diff and Native(diff, "GetMissingHealth", {health = 5, healthMax = 6})
        local zero = diff and Native(diff, "GetMissingHealth", {health = 6, healthMax = 5})
        local ready = not Secret(one) and one == 1 and Zero(zero)
            and sum and pcall(sum.SetMaximumHealthMode, sum, 1)
        local three = ready and Native(sum, "GetMaximumHealth", {healthMax = 1, totalDamageAbsorbs = 2})
        if not Secret(three) and three == 3 then state.diff, state.sum = diff, sum
        else state.diff = false end
    end
    return state.diff, state.sum
end

local function Subtract(state, a, b)
    if Zero(b) then return a end
    if Zero(a) then return 0 end
    if not Secret(a) and not Secret(b) then return max(0, a - b) end
    local diff = Calculators(state)
    if diff then return Native(diff, "GetMissingHealth", {health = b, healthMax = a}) end
end

local function Add(state, a, b)
    if Zero(b) then return a end
    if Zero(a) then return b end
    if not Secret(a) and not Secret(b) then return a + b end
    local _, sum = Calculators(state)
    if sum then return Native(sum, "GetMaximumHealth", {healthMax = a, totalDamageAbsorbs = b}) end
end

local function Apply(state, balance, loss, gain)
    local nextBalance = Add(state, balance, loss)
    if Amount(nextBalance) then return Subtract(state, nextBalance, gain) end
end

function Chunks.Reset(fx)
    if not fx.chunks then return end
    fx.chunks = nil
end

local function Expire(state, now)
    if not state.nextAt or now < state.nextAt then return true, false end
    local entries, nextAt, balance, count, latestLoss = state.entries, nil, 0, 0, nil
    for i = 1, #entries do
        local e = entries[i]
        if e.lossAt and now >= e.lossAt then e.lossAt, e.loss = nil, 0 end
        if e.gainAt and now >= e.gainAt then e.gainAt, e.gain = nil, 0 end
        if e.lossAt or e.gainAt then
            count = count + 1
            entries[count] = e
            local at = e.lossAt or e.gainAt
            if e.gainAt then at = min(at, e.gainAt) end
            nextAt = nextAt and min(nextAt, at) or at
            if e.lossAt then latestLoss = latestLoss and max(latestLoss, e.lossAt) or e.lossAt end
            balance = Apply(state, balance, e.loss, e.gain)
            if not Amount(balance) then return false end
        end
    end
    for i = #entries, count + 1, -1 do entries[i] = nil end
    state.nextAt, state.balance, state.latestLoss = nextAt, balance, latestLoss
    return true, true
end

-- The base bar paints the live pool. Its trail endpoint is the current pool
-- plus the unexpired losses. Gains subtract from older losses without creating
-- a visible chunk or postponing a hit. Restricted arithmetic stays native.
function Chunks.Update(fx, current, maximum, now, duration, changed, paint)
    local state = fx.chunks
    if not state then
        fx.chunks = { current = current, maximum = maximum, entries = {}, balance = 0 }
        return paint(fx, maximum, current, false) ~= false
    end
    local ok, expired = Expire(state, now)
    if not ok then return false end
    local previous = state.current
    if not changed and not expired then
        -- Polls can read a hidden value before its event arrives. Keep the
        -- previous event's endpoint so the next event still has a baseline.
        if not Secret(current) and not Secret(previous) then state.current = current end
        return true
    end
    state.current, state.maximum = current, maximum
    local loss, gain = 0, 0
    if changed then
        loss = Subtract(state, previous, current)
        if state.latestLoss then gain = Subtract(state, current, previous) end
        if not Amount(loss) or not Amount(gain) then return false end
        local lossAt, gainAt
        if not Zero(loss) then lossAt = now + duration end
        -- A gain must not expire while a loss it could have offset is still live.
        if not Zero(gain) then gainAt = state.latestLoss end
        if lossAt or gainAt then
            local balance = Apply(state, state.balance, loss, gain)
            if not Amount(balance) then return false end
            state.balance = balance
            state.entries[#state.entries + 1] = {loss = loss, gain = gain, lossAt = lossAt, gainAt = gainAt}
            local at = lossAt or gainAt
            if gainAt then at = min(at, gainAt) end
            state.nextAt = state.nextAt and min(state.nextAt, at) or at
            if lossAt then state.latestLoss = state.latestLoss and max(state.latestLoss, lossAt) or lossAt end
        end
    end
    local endpoint = Add(state, current, state.balance)
    if not Amount(endpoint) then return false end
    return paint(fx, maximum, endpoint, Zero(loss)) ~= false
end

function Chunks.Tick(fx, now, paint)
    local state = fx.chunks
    if not state or not state.nextAt or now < state.nextAt then return true end
    if not Expire(state, now) then return false end
    local endpoint = Add(state, state.current, state.balance)
    if not Amount(endpoint) then return false end
    return paint(fx, state.maximum, endpoint, true) ~= false
end
