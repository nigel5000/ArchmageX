local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("PersonalCombatStats") or _AMX
local instanceModes={party=true,raid=true,pvp=true,arena=true,scenario=true}

-- These are map/instance APIs. The roster and IsInRaid() are deliberately
-- irrelevant here, even when every member is in the same converted group.
function PCS.ReadTrackedInstance()
    local inside,observed
    if type(IsInInstance)=="function" then
        local ok,value,mode=pcall(IsInInstance)
        if ok and PCS.Public(value) then
            if value==false or value==nil and PCS.Public(mode) and mode=="none" then return "none" end
            inside=value==true
            if inside and PCS.Public(mode) and type(mode)=="string" and instanceModes[mode] then observed=mode end
        end
    end
    local reported,name,id
    if type(GetInstanceInfo)=="function" then
        local ok,label,mode,_,_,_,_,_,map=pcall(GetInstanceInfo)
        if ok and PCS.Public(mode) and type(mode)=="string" then
            if mode=="none" or instanceModes[mode] then reported=mode end
            name,id=PCS.LevelMilestoneName(label),PCS.Number(map) and map>0 and map or nil
        end
    end
    if observed and observed~=reported then
        -- During a transition, conflicting non-raid evidence must not turn
        -- a dungeon or battleground into a raid. Do not attach stale names.
        if observed=="raid" and reported then
            if reported=="none" then return end
            return reported,name,id
        end
        return observed
    end
    if reported=="none" and inside then return end
    return reported,name,id
end

