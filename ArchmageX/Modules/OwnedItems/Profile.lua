local _, _AMX = ...; local O = _AMX and _AMX.Module and _AMX.Module("OwnedItems") or _AMX
local playedGUID,playedBase,playedClock,requested
local MAX_PLAYED=100000000000

local function Clock()
    local value=O.Call(GetTime)
    if O.Number(value) and value>=0 then return value end
end

function O.CharacterInfo(record)
    local profile=O.Table(record.profile) and record.profile or {}
    local level=O.Integer(profile.level,1,255) and profile.level or nil
    local played=profile.playedKnown==true and O.Integer(profile.played,0,MAX_PLAYED) and profile.played or nil
    local playedNeedsScan=played==nil or profile.playedNeedsRefresh==true
    if record==O.current then
        local now=Clock()
        if playedGUID==record.guid and playedBase and playedClock and now and now>=playedClock then
            local elapsed=math.floor(playedBase+now-playedClock)
            if O.Integer(elapsed,0,MAX_PLAYED) then played,playedNeedsScan=elapsed,false end
        else playedNeedsScan=true end
    end
    return {level=level,levelNeedsScan=level==nil or profile.levelNeedsRefresh==true,
        played=played,playedNeedsScan=playedNeedsScan}
end

function O.FormatPlayed(seconds,full)
    if not O.Integer(seconds,0,MAX_PLAYED) then return "--" end
    local days=math.floor(seconds/86400)
    local hours=math.floor(seconds/3600)%24
    local minutes=math.floor(seconds/60)%60
    local parts={}
    if days>0 then parts[#parts+1]=O.Format(days).."d" end
    if hours>0 or days>0 then parts[#parts+1]=hours.."h" end
    parts[#parts+1]=minutes.."m"
    if full then parts[#parts+1]=(seconds%60).."s" end
    return table.concat(parts," ")
end

function O.RefreshProfile(record,levelOverride)
    if not record then return end
    if not O.Table(record.profile) then record.profile={} end
    local profile=record.profile
    local level=O.Integer(levelOverride,1,255) and levelOverride or O.Call(UnitLevel,"player")
    if O.Integer(level,1,255) then profile.level,profile.levelNeedsRefresh=level,false
    else profile.levelNeedsRefresh=true end
    local info=O.CharacterInfo(record)
    if info.played~=nil then profile.played,profile.playedKnown=info.played,true end
    profile.playedNeedsRefresh=info.playedNeedsScan
    record.profileKnown=info.level~=nil or info.played~=nil
    record.profileAt=O.Now()
    record.profileRevision=(O.Integer(record.profileRevision) and record.profileRevision or 0)+1
end

function O.RecordPlayed(total)
    if not O.Integer(total,0,MAX_PLAYED) or not O.db then return false end
    local record=O.EnsureCharacter()
    if not record then return false end
    playedGUID,playedBase,playedClock=record.guid,total,Clock()
    if not O.Table(record.profile) then record.profile={} end
    record.profile.played,record.profile.playedKnown=total,true
    record.profile.playedNeedsRefresh=playedClock==nil
    O.RefreshProfile(record)
    O.Changed()
    return true
end

function O.RequestPlayed(force)
    if requested and not force then return end
    if type(RequestTimePlayed)~="function" or not O.db then return end
    local record=O.EnsureCharacter()
    if not record then return end
    O.RefreshProfile(record)
    requested=true
    local ok=pcall(RequestTimePlayed)
    if not ok then requested=false end
end
