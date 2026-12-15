local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("LevelTracker") or _AMX
-- Keep only public native creature display IDs, never a live unit token or
-- a dynamically generated texture in SavedVariables.
local observed,ring,nextSlot={}, {},1
local model,modelUnavailable
local maxAge=120

function PCS.ValidKillPortrait(value)
    return PCS.Number(value) and value>0 and value<=2147483647 and value==math.floor(value) and value or nil
end

function PCS.KillPortraitName(value)
    if not PCS.Public(value) or type(value)~="string" then return end
    return PCS.LevelMilestoneName((value:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")))
end

local function NPC(guid)
    return PCS.Public(guid) and type(guid)=="string" and
        (guid:sub(1,9)=="Creature-" or guid:sub(1,8)=="Vehicle-")
end

local function ReadDisplay(entry)
    if entry.display then return entry.display end
    local now=PCS.Read(GetTime)
    if not PCS.Number(now) or entry.tried and now-entry.tried<.75 then return end
    local unit=entry.unit
    if not unit or PCS.Read(UnitGUID,unit)~=entry.guid then
        unit=PCS.Read(UnitTokenFromGUID,entry.guid)
        if type(unit)~="string" or PCS.Read(UnitGUID,unit)~=entry.guid then return end
    end
    entry.tried=now
    if not model and not modelUnavailable then
        model=PCS.Read(CreateFrame,"PlayerModel",nil,UIParent)
        if not model or type(model.SetUnit)~="function" or type(model.GetDisplayInfo)~="function" or
            type(model.ClearModel)~="function" then modelUnavailable=true;model=nil
        else
            model:SetSize(2,2)
            model:SetPoint("BOTTOMLEFT",UIParent,"TOPRIGHT",10,10)
            model:EnableMouse(false)
            model:Hide()
        end
    end
    if not model then return end
    -- Clear any previous model before sampling. A failed or unavailable
    -- SetUnit must not reuse the last creature's appearance.
    local cleared=pcall(model.ClearModel,model)
    if not cleared then return end
    model:Show()
    local ok,accepted=pcall(model.SetUnit,model,unit,false)
    -- Some client variants return no value even when SetUnit succeeds.
    local display=ok and PCS.Public(accepted) and accepted~=false and PCS.ValidKillPortrait(PCS.Read(model.GetDisplayInfo,model))
    if display and PCS.Read(UnitGUID,unit)==entry.guid then entry.display=display end
    pcall(model.ClearModel,model);model:Hide()
    return entry.display
end

function PCS.ObserveKillPortrait(guid,name,unit,eager)
    if not NPC(guid) or not PCS.Public(unit) or type(unit)~="string" then return end
    name=PCS.KillPortraitName(name)
    local now=PCS.Read(GetTime)
    if not name or not PCS.Number(now) or PCS.Read(UnitGUID,unit)~=guid then return end
    local entry=observed[guid]
    if not entry then
        local old=ring[nextSlot]
        if old then observed[old]=nil end
        ring[nextSlot]=guid;nextSlot=nextSlot%512+1
        entry={guid=guid};observed[guid]=entry
    end
    entry.name,entry.unit,entry.at=name,unit,now
    if type(UnitCreatureType)=="function" then
        local ctype=PCS.Read(UnitCreatureType,unit)
        if PCS.Public(ctype) and type(ctype)=="string" then entry.critter=(ctype=="Critter") end
    end
    if eager or unit=="target" or unit=="mouseover" or unit=="focus" then ReadDisplay(entry) end
    return entry
end

function PCS.KillPortraitRecord(guid)
    if not NPC(guid) then return end
    return observed[guid]
end

function PCS.KillPortraitForGUID(guid,credit)
    if not NPC(guid) then return end
    local entry=observed[guid]
    if not entry then
        local unit=PCS.Read(UnitTokenFromGUID,guid)
        if type(unit)=="string" then entry=PCS.ObserveKillPortrait(guid,PCS.Read(UnitName,unit),unit,false) end
    end
    if not entry then return end
    if credit then
        local at=PCS.Read(GetTime)
        if PCS.Number(at) then entry.killed,entry.at=at,at end
    end
    return ReadDisplay(entry)
end

function PCS.KillPortraitForName(raw)
    local name=PCS.KillPortraitName(raw)
    local now=PCS.Read(GetTime)
    if not name or not PCS.Number(now) then return end
    -- Refresh nearby readable tokens without assuming the target is the
    -- mob that generated XP. Only exact names enter the candidate set.
    for _,unit in ipairs({"target","mouseover","focus"}) do
        if PCS.KillPortraitName(PCS.Read(UnitName,unit))==name then
            PCS.ObserveKillPortrait(PCS.Read(UnitGUID,unit),name,unit,false)
        end
    end
    local credited,corpses,seen={},{},{}
    for _,entry in pairs(observed) do
        if entry.name==name and now-entry.at<=maxAge then
            seen[#seen+1]=entry
            if PCS.Number(entry.killed) and now-entry.killed<=4 then credited[#credited+1]=entry
            elseif entry.unit and PCS.Read(UnitGUID,entry.unit)==entry.guid and
                PCS.Read(UnitIsDead,entry.unit)==true then corpses[#corpses+1]=entry end
        end
    end
    local candidates=#credited>0 and credited or #corpses>0 and corpses or seen
    local result,creatureID,sameType,unresolved,attempts=nil,nil,true,false,0
    for _,entry in ipairs(candidates) do
        local id=entry.guid:match("^%a+%-%d+%-%d+%-%d+%-%d+%-(%d+)%-")
        if not id or creatureID and id~=creatureID then sameType=false end
        creatureID=creatureID or id
        local display=entry.display
        if not display and attempts<6 then
            attempts=attempts+1
            display=ReadDisplay(entry)
        end
        if display then
            if result and result~=display then return end
            result=display
        else unresolved=true end
    end
    -- Unresolved same-name spawns of the same NPC type may use the known
    -- appearance; differing known appearances or NPC types are ambiguous.
    if unresolved and not sameType then return end
    return result
end

function PCS.ResetKillPortraits()
    observed,ring,nextSlot={}, {},1
end

function PCS.SetKillPortraitTexture(icon,display)
    display=PCS.ValidKillPortrait(display)
    if not display then return false end
    if type(SetPortraitTextureFromCreatureDisplayID)~="function" then
        PCS.killPortraitRenderFailed=(PCS.killPortraitRenderFailed or 0)+1
        return false
    end
    icon:SetTexCoord(0,1,0,1);icon:SetVertexColor(1,1,1)
    local ok=pcall(SetPortraitTextureFromCreatureDisplayID,icon,display)
    if ok then PCS.killPortraitRenderOK=(PCS.killPortraitRenderOK or 0)+1
    else PCS.killPortraitRenderFailed=(PCS.killPortraitRenderFailed or 0)+1 end
    return ok
end
