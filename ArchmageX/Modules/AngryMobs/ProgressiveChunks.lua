local _, _AMX = ...; local addon = _AMX and _AMX.Module and _AMX.Module("AngryMobs") or _AMX
local Chunks = {}
addon.ProgressiveChunks = Chunks

local min, max = math.min, math.max

local function Secret(value)
    return issecretvalue and issecretvalue(value) or false
end

local function Amount(value)
    return Secret(value) or (type(value) == "number" and value >= 0 and value < math.huge)
end

local function Zero(value) return value == 0 end

local function Subtract(_, a, b) return max(0, a - b) end
local function Add(_, a, b) return a + b end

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
-- a visible chunk or postponing a hit.
local function PublicUpdate(fx, current, maximum, now, duration, changed, paint)
    local state = fx.chunks
    if not state then
        fx.chunks = { current = current, maximum = maximum, entries = {}, balance = 0 }
        return paint(fx, maximum, current, false) ~= false
    end
    local ok, expired = Expire(state, now)
    if not ok then return false end
    local previous = state.current
    if not changed and not expired then
        state.current = current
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

local function PublicTick(fx, now, paint)
    local state = fx.chunks
    if not state or not state.nextAt or now < state.nextAt then return true end
    if not Expire(state, now) then return false end
    local endpoint = Add(state, state.current, state.balance)
    if not Amount(endpoint) then return false end
    return paint(fx, state.maximum, endpoint, true) ~= false
end


-- A restricted health sample can be painted by a native status bar. It
-- cannot reliably be used as a synthetic input to a heal calculator from
-- addon code. Keep the original endpoints and let the live bar cover gains.
local function SnapshotExpire(state, now)
    if not state.nextAt or now < state.nextAt then return false end
    local queue, count, nextAt = state.entries, 0, nil
    for i = 1, #queue do
        local sample = queue[i]
        if sample.at > now then
            count = count + 1
            queue[count] = sample
            nextAt = nextAt and min(nextAt, sample.at) or sample.at
        end
    end
    for i = #queue, count + 1, -1 do queue[i] = nil end
    state.nextAt = nextAt
    return true
end

local function PaintSnapshot(fx, state, paint, smooth)
    local first = state.entries[1]
    if first then return paint(fx, state.maximum, first.before, smooth) end
    return paint(fx, state.maximum, state.current, smooth)
end

function Chunks.Update(fx, current, maximum, now, duration, changed, paint)
    local state = fx.chunks
    local restricted = Secret(current) or Secret(maximum) or (state and Secret(state.current))
    if state and state.snapshots and not restricted and not state.nextAt then
        fx.chunks = nil
        state = nil
    end
    if not restricted and not (state and state.snapshots) then
        return PublicUpdate(fx, current, maximum, now, duration, changed, paint)
    end
    if not state then
        fx.chunks = {current = current, maximum = maximum, entries = {}, snapshots = true}
        return paint(fx, maximum, current, false)
    end
    if not state.snapshots then
        -- Preserve the last displayed endpoint when a fight starts exposing
        -- restricted health, and seed the snapshot timeline from it.
        local previous = state.current
        local firstDeadline = state.nextAt
        state = {current = previous, maximum = maximum, entries = {}, snapshots = true}
        fx.chunks = state
        if firstDeadline and firstDeadline > now and Amount(fx.lastTrail) then
            state.entries[1] = {before = fx.lastTrail, at = firstDeadline}
            state.nextAt = firstDeadline
        end
    end
    local expired = SnapshotExpire(state, now)
    state.maximum = maximum
    if changed then
        local previous = state.current
        state.current = current
        if Secret(previous) or Secret(current) or previous > current then
            local at = now + duration
            state.entries[#state.entries + 1] = {before = previous, at = at}
            state.nextAt = state.nextAt and min(state.nextAt, at) or at
        end
    end
    if changed or expired then return PaintSnapshot(fx, state, paint, expired) end
    return true
end

function Chunks.Tick(fx, now, paint)
    local state = fx.chunks
    if not state or not state.snapshots then return PublicTick(fx, now, paint) end
    if not SnapshotExpire(state, now) then return true end
    return PaintSnapshot(fx, state, paint, true)
end
