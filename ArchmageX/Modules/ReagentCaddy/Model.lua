local _, _AMX = ...; local C = _AMX and _AMX.Module and _AMX.Module("ReagentCaddy") or _AMX
-- Item ID, fallback label, initial bag target. Optional and rank-specific
-- supplies start at zero. Only offers actually sold by the merchant qualify.
C.classes = {"DRUID","HUNTER","MAGE","PALADIN","PRIEST","ROGUE","SHAMAN","WARLOCK","WARRIOR"}
C.items = {
    MAGE = {{17031,"Rune of Teleportation",20},{17032,"Rune of Portals",20},{17020,"Arcane Powder",20},{17056,"Light Feather"}},
    DRUID = {{17021,"Wild Berries"},{17026,"Wild Thornroot"},{17034,"Maple Seed"},
        {17035,"Stranglethorn Seed"},{17036,"Ashwood Seed"},{17037,"Hornbeam Seed"},{17038,"Ironwood Seed"}},
    PALADIN = {{21177,"Symbol of Kings",20},{17033,"Symbol of Divinity"}},
    PRIEST = {{17028,"Holy Candle"},{17029,"Sacred Candle"},{17056,"Light Feather"}},
    ROGUE = {{5140,"Flash Powder",20},{5530,"Blinding Powder"},{2928,"Dust of Decay"},
        {2930,"Essence of Pain"},{5173,"Deathweed"},{8923,"Essence of Agony"},{8924,"Dust of Deterioration"},
        {3371,"Empty Vial"},{3372,"Leaded Vial"},{8925,"Crystal Vial"}},
    SHAMAN = {{17030,"Ankh",5},{17057,"Shiny Fish Scales"},{17058,"Fish Oil"}},
    WARLOCK = {{5565,"Infernal Stone"},{16583,"Demonic Figurine"}},
    HUNTER = {}, WARRIOR = {},
}

function C.Public(v) return not (issecretvalue and issecretvalue(v)) end
function C.Integer(v)
    return C.Public(v) and type(v)=="number" and v>=0 and v<math.huge and v==math.floor(v)
end
function C.Read(fn,...)
    if type(fn)=="function" then
        local ok,v=pcall(fn,...)
        if ok and C.Public(v) then return v end
    end
end
function C.Init()
    if type(ReagentCaddyDB)~="table" then ReagentCaddyDB={} end
    C.db=ReagentCaddyDB
    if type(C.db.targets)~="table" then C.db.targets={} end
    if type(C.db.prompt)~="boolean" then C.db.prompt=true end
    local _,class=UnitClass("player")
    C.class=C.Public(class) and class or nil
end
function C.Target(class,item)
    local saved=C.db.targets[class]
    local value=type(saved)=="table" and saved[item[1]]
    if C.Integer(value) and value<=999 then return value end
    return item[3] or 0
end
function C.SetTarget(class,id,value)
    if not C.Integer(value) or value>999 then return false end
    if type(C.db.targets[class])~="table" then C.db.targets[class]={} end
    C.db.targets[class][id]=value
    return true
end

-- Allocate complete vendor bundles to the least-filled target first.
-- Compare fractions by cross multiplication. In a tie, favor the cheaper
-- bundle. Planning has no side effects on the merchant or player.
function C.Plan(rows,money)
    local total,units=0,0
    for _,r in ipairs(rows) do r.buy=0 end
    while true do
        local best
        for _,r in ipairs(rows) do
            local nextBuy=r.buy+r.bundle
            if r.have+nextBuy<=r.target and (r.stock==-1 or nextBuy<=r.stock) and r.price<=money-total then
                local a=(r.have+r.buy)*(best and best.target or 1)
                local b=best and (best.have+best.buy)*r.target or 0
                if not best or a<b or (a==b and r.price<best.price) then best=r end
            end
        end
        if not best then return total,units end
        best.buy=best.buy+best.bundle
        total,units=total+best.price,units+best.bundle
    end
end
