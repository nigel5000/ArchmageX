local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("PersonalCombatStats") or _AMX
PCS.levelTripCap=60
PCS.recordLevelCharts=false
PCS.levelMilestoneKind={dungeon=4,raid=5,enteredInstance=14,exitedInstance=15}
function PCS.LevelMilestoneName(v)
    if not PCS.Public(v) or type(v)~="string" or #v>160 then return end
    local name=v:gsub("[|%c]",""):match("^%s*(.-)%s*$")
    if name~="" then return name end
end

