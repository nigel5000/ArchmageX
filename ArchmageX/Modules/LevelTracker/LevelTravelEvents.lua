local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("LevelTracker") or _AMX
local kinds=PCS.levelMilestoneKind
local destinations={
    [3561]="Teleport: Stormwind",[3562]="Teleport: Ironforge",[3563]="Teleport: Undercity",
    [3565]="Teleport: Darnassus",[3566]="Teleport: Thunder Bluff",[3567]="Teleport: Orgrimmar",
    [1297659]="Teleport: Dalaran",
    [10059]="Portal: Stormwind",[11416]="Portal: Ironforge",[11417]="Portal: Orgrimmar",
    [11418]="Portal: Undercity",[11419]="Portal: Thunder Bluff",[11420]="Portal: Darnassus",
}
local hearthstone=8690
local pending
local seen,ring,nextSlot={},{},1
local lastSpell,lastAt,lastID
local recentLimit,maxCastAge=32,30

local function CastID(v)
    return PCS.Public(v) and type(v)=="string" and v~="" and v or nil
end
local function Name(spell)
    if spell==hearthstone then
        return PCS.LevelMilestoneName(PCS.Read(GetBindLocation)) or "Hearthstone"
    end
    local api=C_Spell
    local name=PCS.LevelMilestoneName(PCS.Read(api and api.GetSpellName,spell))
    if name then return name end
    local info=PCS.Read(api and api.GetSpellInfo,spell)
    if type(info)=="table" then name=PCS.LevelMilestoneName(info.name) end
    return name or destinations[spell]
end

function PCS.LevelTravelCastEvent(event,unit,cast,spell,capture)
    if not PCS.Public(unit) or unit~="player" then return end
    local id=CastID(cast)
    local kind
    if PCS.Number(spell) then
        if spell==hearthstone then kind=kinds.hearthstone
        elseif destinations[spell] then kind=kinds.mageTravel end
    end
    if event~="UNIT_SPELLCAST_START" and event~="UNIT_SPELLCAST_SUCCEEDED" then
        if pending and (id and id==pending.id or kind and spell==pending.spell and (not id or not pending.id)) then pending=nil end
        return
    end
    if not kind then
        if event=="UNIT_SPELLCAST_START" then pending=nil end
        return
    end
    local now=PCS.Read(GetTime)
    if not PCS.Number(now) then return end
    if event=="UNIT_SPELLCAST_START" then
        local stamp=capture()
        pending=stamp and {id=id,spell=spell,stamp=stamp,at=now,name=Name(spell)} or nil
        return
    end
    if (id and seen[id]) or (lastSpell==spell and (not id or not lastID) and lastAt and now>=lastAt and now-lastAt<.25) then return end
    local matched=pending and pending.spell==spell and (not id or not pending.id or id==pending.id)
        and now>=pending.at and now-pending.at<=maxCastAge and pending
    -- Save at the cast origin, which is still accessible on START. Only
    -- commit it on success; a loading screen may already be in progress.
    local stamp=matched and matched.stamp or capture()
    if matched or (pending and now-pending.at>maxCastAge) then pending=nil end
    if not stamp or not PCS.RecordLevelMilestone(kind,matched and matched.name or Name(spell),stamp) then return end
    if id then
        local old=ring[nextSlot]
        if old then seen[old]=nil end
        seen[id],ring[nextSlot]=true,id
        nextSlot=nextSlot%recentLimit+1
    end
    lastSpell,lastAt,lastID=spell,now,id
end
