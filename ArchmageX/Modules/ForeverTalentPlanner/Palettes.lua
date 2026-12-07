local _, _AMX = ...; local P = _AMX and _AMX.Module and _AMX.Module("ForeverTalentPlanner") or _AMX
-- Native class-tree order, so palettes also work with localized tree names.
-- Colors sync to ArchmageX's 27-spec SpaceX/Roadster themes with identical standalone fallbacks.
P.Palettes={
    WARRIOR={{0.557,0.616,0.690},{0.839,0.122,0.235},{0.722,0.478,0.267}}, -- Arms, Fury, Protection
    PALADIN={{0.949,0.831,0.420},{0.788,0.698,0.541},{0.910,0.435,0.478}}, -- Holy, Protection, Retribution
    HUNTER={{0.831,0.541,0.157},{0.478,0.620,0.322},{0.220,0.490,0.322}}, -- Beast Mastery, Marksmanship, Survival
    ROGUE={{0.600,0.800,0.180},{0.878,0.706,0.133},{0.322,0.361,0.612}}, -- Assassination, Combat, Subtlety
    PRIEST={{0.831,0.863,0.910},{0.941,0.725,0.549},{0.451,0.208,0.561}}, -- Discipline, Holy, Shadow
    SHAMAN={{0.200,0.420,0.902},{0.161,0.722,0.769},{0.157,0.659,0.549}}, -- Elemental, Enhancement, Restoration
    MAGE={{0.608,0.361,1.000},{1.000,0.259,0.094},{0.290,0.498,0.659}}, -- Arcane, Fire, Frost
    WARLOCK={{0.302,0.769,0.302},{0.769,0.259,0.722},{0.949,0.455,0.122}}, -- Affliction, Demonology, Destruction
    DRUID={{0.478,0.561,1.000},{0.780,0.345,0.220},{0.196,0.761,0.420}}, -- Balance, Feral, Restoration
}
local neutral={0.520,0.565,0.635}
local function Clamp01(v) return math.max(0,math.min(1,v)) end
local function Mix(a,b,t)
    return {a[1]+(b[1]-a[1])*t,a[2]+(b[2]-a[2])*t,a[3]+(b[3]-a[3])*t}
end
function P.DominantTree(totals)
    local index,highest=0,0
    if P.Table(totals) then
        for i=1,3 do
            local n=totals[i]
            if P.Number(n) and n>highest then index=i;highest=n end
        end
    end
    return index -- Ties use the first tree. An empty build uses neutral steel grey.
end
function P.SpecColor(classFile,index)
    local hub=_G.ArchmageX
    local specThemes=hub and P.Table(hub.SPEC_THEMES) and hub.SPEC_THEMES
    local liveClass=specThemes and P.Table(specThemes[classFile]) and specThemes[classFile]
    local liveEntry=liveClass and index and index>0 and liveClass[index]
    if P.Table(liveEntry) and P.Number(liveEntry.r) and P.Number(liveEntry.g) and P.Number(liveEntry.b) then
        return {liveEntry.r,liveEntry.g,liveEntry.b}
    end
    local class=P.Palettes[classFile]
    return (class and class[index]) or neutral
end
function P.BuildPalette(record)
    local index=P.DominantTree(record and record.totals)
    local base=P.SpecColor(record and record.classFile,index)
    local r,g,b=base[1],base[2],base[3]
    return {
        accent={r,g,b,1},
        background={0.030+r*0.155,0.030+g*0.155,0.040+b*0.155,0.96},
        selected={0.042+r*0.260,0.042+g*0.260,0.052+b*0.260,0.98},
        border={Clamp01(r*0.58+0.04),Clamp01(g*0.58+0.04),Clamp01(b*0.58+0.05),0.86},
        selectedBorder={Clamp01(r*0.92+0.08),Clamp01(g*0.92+0.08),Clamp01(b*0.92+0.08),0.98},
        stripe={Clamp01(r*1.12+0.16),Clamp01(g*1.12+0.16),Clamp01(b*1.12+0.16),1},
        stripeIdle={r,g,b,0.68},
        name=Mix(base,{1,1,1},0.38),
        points=Mix(base,{0.95,0.96,0.98},0.68),
        build=Mix(base,{0.58,0.62,0.68},0.72),
    }
end
