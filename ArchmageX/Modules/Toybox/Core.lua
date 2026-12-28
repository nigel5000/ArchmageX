local ADDON, _AMX = ...; local T = _AMX and _AMX.Module and _AMX.Module("Toybox") or _AMX
T.title = "Toybox"
T.version = "0.1.11"
T.ADDON_PREFIX = "AMXTOY"

local VALID_CHANNELS = { SFX = true, Master = true, Dialog = true }

function T.Public(v) return not (issecretvalue and issecretvalue(v)) end
function T.Table(v) return T.Public(v) and type(v) == "table" end
function T.Text(v) return T.Public(v) and type(v) == "string" end
function T.Number(v) return T.Public(v) and type(v) == "number" and v == v and v > -math.huge and v < math.huge end

function T.Read(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c, d = pcall(fn, ...)
    if ok and T.Public(a) then return a, b, c, d end
end

function T.Say(msg)
    if DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage("|cffe82127Toybox:|r " .. tostring(msg or ""))
    end
end

local function Now()
    return (type(GetTime) == "function" and T.Read(GetTime)) or 0
end

local function LoadSettings()
    if not T.Table(ToyboxDB) then ToyboxDB = {} end
    local db = ToyboxDB
    if type(db.enabled) ~= "boolean" then db.enabled = true end
    if not T.Number(db.x) then db.x = 0 end
    if not T.Number(db.y) then db.y = 0 end
    if not T.Text(db.selectedToy) or not T.GetToyById(db.selectedToy) then
        db.selectedToy = "nostalgic_jumps"
    end
    if not T.Table(db.jumps) then db.jumps = {} end
    local j = db.jumps
    if type(j.enabled) ~= "boolean" then j.enabled = false end
    if not T.Text(j.sound) or not T.GetSoundById(j.sound) then
        j.sound = (T.JUMP_SOUNDS and T.JUMP_SOUNDS[1] and T.JUMP_SOUNDS[1].id) or "nostalgic_jump_1"
    end
    if type(j.broadcast) ~= "boolean" then j.broadcast = true end
    if type(j.otherPlayers) ~= "boolean" then j.otherPlayers = false end
    if type(j.mountedEnabled) ~= "boolean" then j.mountedEnabled = false end
    local validMounted = false
    if T.Text(j.mountedSound) then
        for _, s in ipairs(T.MOUNTED_JUMP_SOUNDS or {}) do
            if s.id == j.mountedSound then validMounted = true; break end
        end
    end
    if not validMounted then
        j.mountedSound = (T.MOUNTED_JUMP_SOUNDS and T.MOUNTED_JUMP_SOUNDS[1] and T.MOUNTED_JUMP_SOUNDS[1].id) or "coming_soon"
    end
    if type(j.pitchVariance) ~= "boolean" then j.pitchVariance = true end
    if not T.Text(j.channel) or not VALID_CHANNELS[j.channel] then j.channel = "SFX" end
    T.db = db
    return db
end

function T.IsEnabled()
    if not T.db then LoadSettings() end
    return T.db.enabled ~= false
end

function T.SetEnabled(flag)
    if not T.db then LoadSettings() end
    T.db.enabled = flag == true
    if T.RefreshUI then T.RefreshUI() end
    if ArchmageX and ArchmageX.RefreshList then ArchmageX:RefreshList() end
end

function T.IsJumpsActive()
    if not T.db then LoadSettings() end
    return T.db.enabled ~= false and T.db.jumps.enabled == true
end

function T.SetJumpsEnabled(flag)
    if not T.db then LoadSettings() end
    T.db.jumps.enabled = flag == true
    if T.RefreshUI then T.RefreshUI() end
end

function T.IsBroadcastJumpsActive()
    if not T.db then LoadSettings() end
    return T.db.enabled ~= false and T.db.jumps.enabled == true and T.db.jumps.broadcast ~= false
end

function T.SetBroadcastJumps(flag)
    if not T.db then LoadSettings() end
    T.db.jumps.broadcast = flag == true
    if T.RefreshUI then T.RefreshUI() end
end

function T.IsOtherJumpsActive()
    if not T.db then LoadSettings() end
    return T.db.enabled ~= false and T.db.jumps.enabled == true and T.db.jumps.otherPlayers == true
end

function T.SetOtherPlayersJumps(flag)
    if not T.db then LoadSettings() end
    T.db.jumps.otherPlayers = flag == true
    if T.RefreshUI then T.RefreshUI() end
end

function T.GetSelectedSound()
    if not T.db then LoadSettings() end
    return T.GetSoundById(T.db.jumps.sound)
end

function T.SetJumpSound(soundId)
    if not T.db then LoadSettings() end
    local s = T.GetSoundById(soundId)
    if s then
        T.db.jumps.sound = s.id
        if T.RefreshUI then T.RefreshUI() end
    end
end

function T.IsMountedJumpsActive()
    if not T.db then LoadSettings() end
    return T.db.enabled ~= false and T.db.jumps.enabled == true and T.db.jumps.mountedEnabled == true
end

function T.SetMountedJumpsEnabled(flag)
    if not T.db then LoadSettings() end
    T.db.jumps.mountedEnabled = flag == true
    if T.RefreshUI then T.RefreshUI() end
end

function T.GetSelectedMountedSound()
    if not T.db then LoadSettings() end
    return T.GetMountedSoundById(T.db.jumps.mountedSound)
end

function T.SetMountedJumpSound(soundId)
    if not T.db then LoadSettings() end
    local s = T.GetMountedSoundById(soundId)
    if s then
        T.db.jumps.mountedSound = s.id
        if T.RefreshUI then T.RefreshUI() end
    end
end

function T.IsPitchVarianceEnabled()
    if not T.db then LoadSettings() end
    return T.db.jumps.pitchVariance ~= false
end

function T.SetPitchVariance(flag)
    if not T.db then LoadSettings() end
    T.db.jumps.pitchVariance = flag == true
end

local lastPitchIdx = {}

local function PickPitchSuffix(scope, sound)
    if not T.IsPitchVarianceEnabled() then return "" end
    if not sound or not sound.hasPitchVariants then return "" end
    local list = T.PITCH_SUFFIXES
    if type(list) ~= "table" or #list == 0 then return "" end
    if #list == 1 then return list[1] end
    local prev = lastPitchIdx[scope]
    local idx
    if prev and prev >= 1 and prev <= #list then
        local r = math.random(1, #list - 1)
        idx = (r >= prev) and (r + 1) or r
    else
        idx = math.random(1, #list)
    end
    lastPitchIdx[scope] = idx
    return list[idx] or ""
end

function T.PreviewMountedJumpSound()
    local s = T.GetSelectedMountedSound()
    if not s or s.placeholder or not s.selfFile then return false end
    local suffix = PickPitchSuffix("mounted", s)
    local played = PlayWithFallback(s, "self", suffix)
    return played
end

function T.GetAudioChannel()
    if not T.db then LoadSettings() end
    return VALID_CHANNELS[T.db.jumps.channel] and T.db.jumps.channel or "SFX"
end

function T.SetAudioChannel(ch)
    if not T.db then LoadSettings() end
    if VALID_CHANNELS[ch] then
        T.db.jumps.channel = ch
        if T.RefreshUI then T.RefreshUI() end
    end
end

function T.SelectToy(toyId)
    if not T.db then LoadSettings() end
    local toy = T.GetToyById(toyId)
    if toy then
        T.db.selectedToy = toy.id
        if T.RefreshUI then T.RefreshUI() end
    end
end

local debugLive = false
local debugLog = {}

local function RecordDebug(tag, detail)
    local entry = { t = Now(), tag = tostring(tag or ""), detail = tostring(detail or "") }
    debugLog[#debugLog + 1] = entry
    if #debugLog > 30 then
        table.remove(debugLog, 1)
    end
    if debugLive then
        T.Say("[debug] " .. entry.tag .. " " .. entry.detail)
    end
end

function T.GetJumpDebugLog()
    return debugLog
end

function T.SetJumpDebugLive(flag)
    debugLive = flag == true
end

function T.PlayFile(path)
    if not T.Text(path) or path == "" then return false, nil end
    if type(PlaySoundFile) ~= "function" then return false, nil end
    local ok, willPlay, handle = pcall(PlaySoundFile, path, T.GetAudioChannel())
    if not ok or not willPlay then return false, nil end
    return true, handle
end

local function PlayWithFallback(sound, variant, suffix)
    local path = T.ResolveSoundPath(sound, variant, suffix)
    local played, handle = T.PlayFile(path)
    local fellBack = false
    if not played and suffix ~= "" and sound and sound.hasPitchVariants then
        local basePath = T.ResolveSoundPath(sound, variant, "")
        local okBase, baseHandle = T.PlayFile(basePath)
        if okBase then
            played, handle, path, fellBack = true, baseHandle, basePath, true
        end
    end
    if not played and variant and variant ~= "self" and sound and sound.selfFile then
        local okSelf, selfHandle = T.PlayFile(sound.selfFile)
        if okSelf then
            played, handle, path, fellBack = true, selfHandle, sound.selfFile, true
        end
    end
    return played, handle, path, fellBack
end

function T.PreviewJumpSound()
    local s = T.GetSelectedSound()
    if not s or not s.selfFile then return false end
    local suffix = PickPitchSuffix("self", s)
    local played, handle, path, fb = PlayWithFallback(s, "self", suffix)
    local base = (type(path) == "string" and path:match("([^\\]+)$")) or tostring(path)
    RecordDebug(played and "TEST" or "TEST_FAIL", string.format("%s ch=%s fb=%d h=%s",
        base, T.GetAudioChannel(), fb and 1 or 0, tostring(handle)))
    return played
end

-- Addon communication state
local prefixRegistered = false
local lastGroupBroadcast = -10
local lastUngroupedBroadcast = -10
local lastSayBroadcast = -10
local sayAllowed = true
local senderCooldowns = {}
local lastGlobalAllyAt = -10

local function RegisterPrefix()
    if prefixRegistered then return true end
    if not C_ChatInfo then return false end
    if type(C_ChatInfo.IsAddonMessagePrefixRegistered) == "function" then
        local okChk, reg = pcall(C_ChatInfo.IsAddonMessagePrefixRegistered, T.ADDON_PREFIX)
        if okChk and T.Public(reg) and reg == true then
            prefixRegistered = true
            return true
        end
    end
    if type(InCombatLockdown) == "function" and T.Read(InCombatLockdown) == true then
        return false
    end
    if type(C_ChatInfo.RegisterAddonMessagePrefix) == "function" then
        local ok, res = pcall(C_ChatInfo.RegisterAddonMessagePrefix, T.ADDON_PREFIX)
        if ok and (not T.Public(res) or res == true or res == 0) then
            prefixRegistered = true
            return true
        end
    end
    return false
end
T.EnsureAddonPrefix = RegisterPrefix

local function NormalizeShortName(name)
    if not T.Text(name) or name == "" then return "" end
    return (name:match("^([^%-]+)") or name):lower()
end

local function IsSelfSender(sender)
    if not T.Text(sender) or sender == "" then return false end
    local pName = type(UnitName) == "function" and T.Read(UnitName, "player") or nil
    if not T.Text(pName) or pName == "" then return false end
    return NormalizeShortName(sender) == NormalizeShortName(pName)
end

local function SendAddonMsg(payload, channel, target)
    if not (C_ChatInfo and type(C_ChatInfo.SendAddonMessage) == "function") then
        return false, "no_api"
    end
    if not prefixRegistered and not RegisterPrefix() then
        return false, "no_prefix"
    end
    if type(C_ChatInfo.InChatMessagingLockdown) == "function"
        and T.Read(C_ChatInfo.InChatMessagingLockdown) == true then
        return false, "lockdown"
    end
    local ok, res = pcall(C_ChatInfo.SendAddonMessage, T.ADDON_PREFIX, payload, channel, target)
    if not ok then return false, "err" end
    if not T.Public(res) then return true, "secret" end
    if res == false then return false, "false" end
    if type(res) == "number" and res ~= 0 then return false, tostring(res) end
    return true, tostring(res or 0)
end

function T.BroadcastJump(sound)
    if not T.IsBroadcastJumpsActive() then
        RecordDebug("TX_SKIP", "broadcast_off")
        return false, "broadcast_off"
    end
    local s = sound or T.GetSelectedSound()
    if not s or s.placeholder or not s.spatialPrefix then
        RecordDebug("TX_SKIP", "placeholder")
        return false, "placeholder"
    end
    local now = Now()
    local payload = "J1:" .. s.id

    local instCat = _G.LE_PARTY_CATEGORY_INSTANCE
    local inInstGroup = instCat and type(IsInGroup) == "function" and T.Read(IsInGroup, instCat) == true
    local inRaid = type(IsInRaid) == "function" and T.Read(IsInRaid) == true
    local inParty = type(IsInGroup) == "function" and T.Read(IsInGroup) == true

    local channel
    if inInstGroup then channel = "INSTANCE_CHAT"
    elseif inRaid then channel = "RAID"
    elseif inParty then channel = "PARTY" end

    if channel then
        if (now - lastGroupBroadcast) < 0.45 then
            return false, "cd"
        end
        lastGroupBroadcast = now
        local sent, res = SendAddonMsg(payload, channel)
        RecordDebug(sent and "TX" or "TX_FAIL", string.format("ch=%s res=%s", channel, tostring(res)))
        return sent, channel
    end

    -- Ungrouped nearby players: GUILD and/or silent WHISPER to friendly target (SAY is blocked on 16001)
    if (now - lastUngroupedBroadcast) < 0.65 then
        return false, "cd"
    end
    local anySent = false
    local usedCh = nil

    if type(IsInGuild) == "function" and T.Read(IsInGuild) == true then
        local sent, res = SendAddonMsg(payload, "GUILD")
        RecordDebug(sent and "TX" or "TX_FAIL", string.format("ch=GUILD res=%s", tostring(res)))
        if sent then anySent = true; usedCh = "GUILD" end
    end

    if type(UnitExists) == "function" and T.Read(UnitExists, "target") == true
        and type(UnitIsPlayer) == "function" and T.Read(UnitIsPlayer, "target") == true
        and type(UnitIsFriend) == "function" and T.Read(UnitIsFriend, "player", "target") == true
        and (type(UnitIsUnit) ~= "function" or T.Read(UnitIsUnit, "target", "player") ~= true) then
        local realmRel = (type(UnitRealmRelationship) == "function") and T.Read(UnitRealmRelationship, "target") or nil
        if realmRel ~= 2 then
            local tName = (type(GetUnitName) == "function" and T.Read(GetUnitName, "target", true))
                or (type(UnitName) == "function" and T.Read(UnitName, "target"))
            if T.Text(tName) and tName ~= "" then
                local sent, res = SendAddonMsg(payload, "WHISPER", tName)
                RecordDebug(sent and "TX" or "TX_FAIL", string.format("ch=WHISPER to=%s res=%s", tName, tostring(res)))
                if sent then anySent = true; usedCh = usedCh and (usedCh .. "+WHISPER") or "WHISPER" end
            end
        end
    end

    if anySent then
        lastUngroupedBroadcast = now
        return true, usedCh
    end

    -- Final fallback for ungrouped non-guilded players without a target: attempt SAY out of combat
    if sayAllowed then
        local inCombat = type(InCombatLockdown) == "function" and T.Read(InCombatLockdown) == true
        if not inCombat and (now - lastSayBroadcast) >= 1.2 then
            lastSayBroadcast = now
            local sent, res = SendAddonMsg(payload, "SAY")
            RecordDebug(sent and "TX" or "TX_FAIL", string.format("ch=SAY res=%s", tostring(res)))
            if not sent then
                sayAllowed = false
                return false, "say_blocked"
            end
            lastUngroupedBroadcast = now
            return true, "SAY"
        end
    end
    RecordDebug("TX_SKIP", "no_channel")
    return false, "no_channel"
end

local function ResolveSenderUnit(sender)
    local targetShort = NormalizeShortName(sender)
    if targetShort == "" then return nil, false end
    local hadSecretNames = false

    local function matches(unit)
        if type(UnitExists) == "function" and T.Read(UnitExists, unit) ~= true then return false end
        if type(UnitIsUnit) == "function" and T.Read(UnitIsUnit, unit, "player") == true then return false end
        if type(UnitName) == "function" then
            local okN, uname = pcall(UnitName, unit)
            if okN and not T.Public(uname) then
                hadSecretNames = true
                return false
            end
            if okN and T.Text(uname) and NormalizeShortName(uname) == targetShort then
                return true
            end
        end
        if type(GetUnitName) == "function" then
            local full = T.Read(GetUnitName, unit, true)
            if T.Text(full) and NormalizeShortName(full) == targetShort then
                return true
            end
        end
        return false
    end

    if type(IsInRaid) == "function" and T.Read(IsInRaid) == true then
        local n = (type(GetNumGroupMembers) == "function" and T.Read(GetNumGroupMembers)) or 40
        if not T.Number(n) or n < 1 then n = 40 end
        for i = 1, math.min(40, math.floor(n)) do
            local u = "raid" .. i
            if matches(u) then return u, hadSecretNames end
        end
    elseif type(IsInGroup) == "function" and T.Read(IsInGroup) == true then
        for i = 1, 4 do
            local u = "party" .. i
            if matches(u) then return u, hadSecretNames end
        end
    end

    for _, u in ipairs({ "target", "mouseover", "focus" }) do
        if matches(u) then return u, hadSecretNames end
    end

    if C_NamePlate and type(C_NamePlate.GetNamePlates) == "function" then
        local okP, plates = pcall(C_NamePlate.GetNamePlates)
        if okP and T.Table(plates) then
            for i = 1, #plates do
                local u = plates[i] and plates[i].namePlateUnitToken
                if T.Text(u) and matches(u) then return u, hadSecretNames end
            end
        end
    end

    return nil, hadSecretNames
end

local function PanToKey(pan)
    if pan < -0.65 then return "l2"
    elseif pan < -0.22 then return "l1"
    elseif pan <= 0.22 then return "c"
    elseif pan <= 0.65 then return "r1"
    else return "r2" end
end

function T.ComputeSpatialVariant(senderUnit, channel, hadSecretNames)
    -- 1. Outdoors with valid UnitPosition on both player and ally (same instance)
    if senderUnit and type(UnitPosition) == "function" then
        local okP, py, px, _, pInst = pcall(UnitPosition, "player")
        local okU, uy, ux, _, uInst = pcall(UnitPosition, senderUnit)
        if okP and okU
            and T.Number(py) and T.Number(px) and T.Number(pInst)
            and T.Number(uy) and T.Number(ux) and T.Number(uInst) then
            if pInst ~= uInst then return nil, "diff_inst" end
            local dy = uy - py
            local dx = ux - px
            local dist = math.sqrt(dx * dx + dy * dy)
            if dist > 40 then return nil, string.format("far_%.0f", dist) end
            local tier = dist <= 12 and "close" or (dist <= 25 and "mid" or "far")
            local facing = (type(GetPlayerFacing) == "function" and T.Read(GetPlayerFacing)) or 0
            if not T.Number(facing) then facing = 0 end
            -- WoW UnitPosition: +Y is North, +X is West; facing=0 is North, pi/2 is West.
            -- Right unit vector = (sin(f), -cos(f)) in (Y, X).
            local rightY = math.sin(facing)
            local rightX = -math.cos(facing)
            local pan = dist > 0.01 and ((dy * rightY + dx * rightX) / dist) or 0
            return tier .. "_" .. PanToKey(pan), "pos"
        end
    end

    -- 2. Zone map coordinate fallback (C_Map.GetPlayerMapPosition + GetMapWorldSize)
    if senderUnit and C_Map and type(C_Map.GetBestMapForUnit) == "function"
        and type(C_Map.GetPlayerMapPosition) == "function"
        and type(C_Map.GetMapWorldSize) == "function" then
        local pMap = T.Read(C_Map.GetBestMapForUnit, "player")
        local uMap = T.Read(C_Map.GetBestMapForUnit, senderUnit)
        if T.Number(pMap) and T.Number(uMap) and pMap == uMap then
            local pPos = T.Read(C_Map.GetPlayerMapPosition, pMap, "player")
            local uPos = T.Read(C_Map.GetPlayerMapPosition, uMap, senderUnit)
            local okS, worldW, worldH = pcall(C_Map.GetMapWorldSize, pMap)
            if T.Table(pPos) and T.Table(uPos) and okS and T.Number(worldW) and T.Number(worldH)
                and worldW > 0 and worldH > 0 then
                local px, py = pPos.x, pPos.y
                local ux, uy = uPos.x, uPos.y
                if T.Number(px) and T.Number(py) and T.Number(ux) and T.Number(uy) then
                    local dEast = (ux - px) * worldW
                    local dNorth = (py - uy) * worldH
                    local dist = math.sqrt(dEast * dEast + dNorth * dNorth)
                    if dist > 40 then return nil, string.format("map_far_%.0f", dist) end
                    local tier = dist <= 12 and "close" or (dist <= 25 and "mid" or "far")
                    local facing = (type(GetPlayerFacing) == "function" and T.Read(GetPlayerFacing)) or 0
                    if not T.Number(facing) then facing = 0 end
                    local rightNorth = math.sin(facing)
                    local rightEast = math.cos(facing)
                    local pan = dist > 0.01 and ((dNorth * rightNorth + dEast * rightEast) / dist) or 0
                    return tier .. "_" .. PanToKey(pan), "map"
                end
            end
        end
    end

    -- 3. Indoors / instances fallback using native WoW range checks + Midnight secret-safe visibility
    if senderUnit then
        if type(CheckInteractDistance) == "function" then
            if T.Read(CheckInteractDistance, senderUnit, 3) == true then return "close_c", "cid3" end
            if T.Read(CheckInteractDistance, senderUnit, 4) == true then return "mid_c", "cid4" end
        end
        local rangeWasSecret = false
        if type(UnitInRange) == "function" then
            local okR, inRange, checkedRange = pcall(UnitInRange, senderUnit)
            if okR then
                if not T.Public(inRange) then
                    rangeWasSecret = true
                elseif inRange == true then
                    return "far_c", "inrange"
                elseif T.Public(checkedRange) and checkedRange == true and inRange == false then
                    return nil, "out_of_range"
                elseif checkedRange == nil and inRange == false and type(UnitIsVisible) ~= "function" then
                    return nil, "out_of_range"
                end
            end
        end
        if type(UnitIsVisible) == "function" then
            local vis = T.Read(UnitIsVisible, senderUnit)
            if vis == false then return nil, "not_visible" end
            if vis == true then return "mid_c", "visible" end
        end
        if rangeWasSecret and (channel == "PARTY" or channel == "RAID" or channel == "INSTANCE_CHAT") then
            if type(UnitIsConnected) ~= "function" or T.Read(UnitIsConnected, senderUnit) ~= false then
                return "mid_c", "secret_fallback"
            end
        end
        return nil, "out_of_range"
    end

    -- 4. Unresolved unit fallbacks
    if channel == "SAY" then
        return "mid_c", "say"
    elseif channel == "WHISPER" then
        return "close_c", "whisper"
    elseif (channel == "PARTY" or channel == "RAID" or channel == "INSTANCE_CHAT") and hadSecretNames then
        return "mid_c", "group_secret"
    end
    return nil, "no_unit"
end

function T.HandleAddonMessage(prefix, message, channel, sender)
    if not T.Text(prefix) or prefix ~= T.ADDON_PREFIX then return false end
    local ch = T.Text(channel) and channel or ""
    if not T.IsOtherJumpsActive() then
        RecordDebug("RX_SKIP", "others_off ch=" .. ch)
        return false
    end
    if not T.Text(message) or not T.Text(sender) then
        RecordDebug("RX_SKIP", "secret_payload ch=" .. ch)
        return false
    end
    if IsSelfSender(sender) then return false end

    local soundId = message:match("^J1:([%w_%-]+)$")
    if not soundId then
        RecordDebug("RX_SKIP", "bad_msg from=" .. sender)
        return false
    end

    local now = Now()
    if (now - lastGlobalAllyAt) < 0.12 then return false end
    local sKey = NormalizeShortName(sender)
    if senderCooldowns[sKey] and (now - senderCooldowns[sKey]) < 0.40 then return false end

    local unit, hadSecretNames = ResolveSenderUnit(sender)
    local variant, reason = T.ComputeSpatialVariant(unit, ch, hadSecretNames)
    if not variant then
        RecordDebug("RX_SKIP", string.format("from=%s ch=%s u=%s why=%s",
            sKey, ch, tostring(unit or "nil"), tostring(reason or "nil")))
        return false
    end

    local incoming = T.FindExactSoundById and T.FindExactSoundById(soundId) or nil
    if incoming and incoming.placeholder then
        RecordDebug("RX_SKIP", "placeholder from=" .. sKey)
        return false
    end

    local sound = T.GetSelectedSound()
    if not sound or sound.placeholder or not sound.spatialPrefix then
        RecordDebug("RX_SKIP", "no_local_sound")
        return false
    end

    senderCooldowns[sKey] = now
    lastGlobalAllyAt = now
    local suffix = PickPitchSuffix("ally:" .. sKey, sound)
    local played, handle, usedPath, fb = PlayWithFallback(sound, variant, suffix)
    local base = (type(usedPath) == "string" and usedPath:match("([^\\]+)$")) or tostring(usedPath)
    RecordDebug(played and "RX" or "RX_FAIL", string.format("from=%s ch=%s u=%s var=%s(%s) %s fb=%d h=%s",
        sKey, ch, tostring(unit or "nil"), variant, tostring(reason or ""), base, fb and 1 or 0, tostring(handle)))
    return played
end

-- Self Jump Detection (zero-taint hooksecurefunc + 0ms frame-0 playback + pure IsFalling() guard, 0% CPU)
local lastJumpAt = -10

local function CanJumpPlayNow()
    if not T.IsJumpsActive() then return false end
    if type(HasFullControl) == "function" and T.Read(HasFullControl) == false then return false end
    if type(IsSwimming) == "function" and T.Read(IsSwimming) == true then return false end
    if type(IsFlying) == "function" and T.Read(IsFlying) == true then return false end
    if type(UnitOnTaxi) == "function" and T.Read(UnitOnTaxi, "player") == true then return false end
    if type(UnitIsDeadOrGhost) == "function" and T.Read(UnitIsDeadOrGhost, "player") == true then return false end
    if type(UnitInVehicle) == "function" and T.Read(UnitInVehicle, "player") == true then return false end
    return true
end

local function IsPlayerMounted()
    return type(IsMounted) == "function" and T.Read(IsMounted) == true
end

function T.TriggerSelfJump(prevDt)
    if not CanJumpPlayNow() then return false end
    local mounted = IsPlayerMounted()
    local s
    if mounted then
        if not T.IsMountedJumpsActive() then
            RecordDebug("SKIP", "mounted_off")
            return false
        end
        s = T.GetSelectedMountedSound()
    else
        s = T.GetSelectedSound()
    end
    if not s or s.placeholder or not s.selfFile then
        if mounted then RecordDebug("SKIP", "mounted_placeholder") end
        return false
    end
    local now = Now()
    local dt = prevDt or (now - lastJumpAt)
    lastJumpAt = now
    local suffix = PickPitchSuffix(mounted and "mounted" or "self", s)
    local played, handle, usedPath, fb = PlayWithFallback(s, "self", suffix)
    local base = (type(usedPath) == "string" and usedPath:match("([^\\]+)$")) or tostring(usedPath)
    RecordDebug(played and "PLAY" or "FAIL", string.format("%s dt=%.3f fb=%d ch=%s h=%s",
        base, dt, fb and 1 or 0, T.GetAudioChannel(), tostring(handle)))
    if T.IsBroadcastJumpsActive() then
        T.BroadcastJump(s)
    end
    return played
end

local function OnJumpHook()
    if not CanJumpPlayNow() then
        if T.IsJumpsActive() then
            RecordDebug("SKIP", "state")
        end
        return
    end
    local now = Now()
    local dt = now - lastJumpAt
    local fallingNow = type(IsFalling) == "function" and T.Read(IsFalling) == true
    if fallingNow then
        RecordDebug("SKIP", string.format("midair dt=%.3f", dt))
        return
    end
    if dt < 0.08 then
        RecordDebug("SKIP", string.format("debounce dt=%.3f", dt))
        return
    end
    T.TriggerSelfJump(dt)
end

function T.ResetJumpRuntimeState()
    lastJumpAt = -10
    lastGroupBroadcast = -10
    lastUngroupedBroadcast = -10
    lastSayBroadcast = -10
    sayAllowed = true
    lastGlobalAllyAt = -10
    for k in pairs(senderCooldowns) do senderCooldowns[k] = nil end
    for k in pairs(lastPitchIdx) do lastPitchIdx[k] = nil end
    for i = #debugLog, 1, -1 do debugLog[i] = nil end
end

local jumpHooked = false
local function EnsureJumpHook()
    if jumpHooked then return end
    if type(hooksecurefunc) == "function" and type(_G.JumpOrAscendStart) == "function" then
        hooksecurefunc("JumpOrAscendStart", OnJumpHook)
        jumpHooked = true
    end
end

-- Slash commands
function T.Command(msg)
    if not T.db then LoadSettings() end
    local cmd, arg = (msg or ""):lower():match("^%s*(%S*)%s*(.-)%s*$")
    if cmd == "show" then
        if T.ShowWindow then T.ShowWindow() end
    elseif cmd == "hide" then
        if T.window then T.window:Hide() end
    elseif cmd == "jumps" then
        if arg == "on" then T.SetJumpsEnabled(true)
        elseif arg == "off" then T.SetJumpsEnabled(false)
        else T.SetJumpsEnabled(not T.db.jumps.enabled) end
        T.Say("Nostalgic Jumps " .. (T.db.jumps.enabled and "enabled." or "disabled."))
    elseif cmd == "broadcast" then
        if arg == "on" then T.SetBroadcastJumps(true)
        elseif arg == "off" then T.SetBroadcastJumps(false)
        else T.SetBroadcastJumps(not (T.db.jumps.broadcast ~= false)) end
        T.Say("Broadcast My Jumps " .. (T.db.jumps.broadcast ~= false and "enabled." or "disabled."))
    elseif cmd == "others" then
        if arg == "on" then T.SetOtherPlayersJumps(true)
        elseif arg == "off" then T.SetOtherPlayersJumps(false)
        else T.SetOtherPlayersJumps(not T.db.jumps.otherPlayers) end
        T.Say("Play Others' Jumps " .. (T.db.jumps.otherPlayers and "enabled." or "disabled."))
    elseif cmd == "mounted" then
        if arg == "on" then T.SetMountedJumpsEnabled(true)
        elseif arg == "off" then T.SetMountedJumpsEnabled(false)
        else T.SetMountedJumpsEnabled(not T.db.jumps.mountedEnabled) end
        T.Say("Mounted Jump Sound " .. (T.db.jumps.mountedEnabled and "enabled." or "disabled."))
    elseif cmd == "pitch" then
        if arg == "on" then T.SetPitchVariance(true)
        elseif arg == "off" then T.SetPitchVariance(false)
        else T.SetPitchVariance(not T.IsPitchVarianceEnabled()) end
        T.Say("Pitch Variance " .. (T.IsPitchVarianceEnabled() and "enabled (5-step +/-2%)." or "disabled."))
    elseif cmd == "debug" then
        if arg == "on" then
            T.SetJumpDebugLive(true)
            T.Say("Jump debug live logging ON.")
        elseif arg == "off" then
            T.SetJumpDebugLive(false)
            T.Say("Jump debug live logging OFF.")
        else
            if #debugLog == 0 then
                T.Say("No jump events recorded yet.")
            else
                local startIdx = math.max(1, #debugLog - 11)
                T.Say(string.format("Last %d jump events (live=%s):", #debugLog - startIdx + 1, debugLive and "ON" or "OFF"))
                for i = startIdx, #debugLog do
                    local e = debugLog[i]
                    T.Say(string.format("  [%.2f] %s %s", e.t, e.tag, e.detail))
                end
            end
        end
    elseif cmd == "preview" or cmd == "test" then
        T.PreviewJumpSound()
    elseif cmd == "ping" then
        lastGroupBroadcast = -10
        lastUngroupedBroadcast = -10
        local sent, info = T.BroadcastJump()
        T.Say(sent and ("Jump ping sent (" .. tostring(info) .. ").")
            or ("Jump ping not sent (" .. tostring(info or "blocked") .. "). Run /tb debug for details."))
    elseif cmd == "reset" then
        T.db.x, T.db.y = 0, 0
        if T.ResetPosition then T.ResetPosition() end
        T.Say("Window position reset.")
    elseif cmd == "status" then
        local s = T.GetSelectedSound()
        local ms = T.GetSelectedMountedSound()
        T.Say(string.format("Toybox %s - Nostalgic Jumps: %s - Sound: %s - Mounted: %s (%s) - Pitch: %s - Broadcast: %s - Play Others: %s - Channel: %s",
            T.IsEnabled() and "ON" or "OFF",
            T.db.jumps.enabled and "ON" or "OFF",
            s and s.label or "None",
            T.db.jumps.mountedEnabled and "ON" or "OFF",
            ms and ms.label or "Coming Soon!",
            T.IsPitchVarianceEnabled() and "ON" or "OFF",
            T.db.jumps.broadcast ~= false and "ON" or "OFF",
            T.db.jumps.otherPlayers and "ON" or "OFF",
            T.GetAudioChannel()))
    else
        if T.ToggleWindow then T.ToggleWindow() end
    end
end

SLASH_TOYBOX1 = "/toybox"
SLASH_TOYBOX2 = "/tb"
SlashCmdList.TOYBOX = function(msg) T.Command(msg) end

local function RegisterHub()
    if not ArchmageX or type(ArchmageX.Register) ~= "function" then return end
    ArchmageX:Register("Toybox", {
        title = T.title,
        version = T.version,
        alias = "tb",
        category = "tools",
        cardAction = "open",
        icon = "Interface\\AddOns\\ArchmageX\\Modules\\Toybox\\Icon",
        description = "Tesla-inspired novelty deck of playful audio and visual toys, starting with Nostalgic Jumps.",
        open = function() if T.ShowWindow then T.ShowWindow() end end,
        settings = function() if T.ShowWindow then T.ShowWindow() end end,
        isEnabled = function() return T.IsEnabled() end,
        setEnabled = function(v) T.SetEnabled(v) end,
    })
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
for _, ev in ipairs({ "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "CHAT_MSG_ADDON" }) do
    pcall(events.RegisterEvent, events, ev)
end
events:SetScript("OnEvent", function(_, event, arg1, arg2, arg3, arg4)
    if event == "ADDON_LOADED" then
        if arg1 == ADDON or arg1 == "ArchmageX" then
            LoadSettings()
            EnsureJumpHook()
            RegisterPrefix()
            RegisterHub()
            if T.SyncTheme then T.SyncTheme() end
        end
        return
    end
    if not T.db then LoadSettings() end
    if event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD" then
        EnsureJumpHook()
        RegisterPrefix()
        RegisterHub()
        if T.SyncTheme then T.SyncTheme() end
    elseif event == "PLAYER_REGEN_ENABLED" then
        if not prefixRegistered then RegisterPrefix() end
    elseif event == "CHAT_MSG_ADDON" then
        T.HandleAddonMessage(arg1, arg2, arg3, arg4)
    end
end)
