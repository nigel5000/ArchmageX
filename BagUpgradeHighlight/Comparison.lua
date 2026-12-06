local _,A=...
A.version="0.1.10"
A.icon="Interface\\AddOns\\BagUpgradeHighlight\\Icon"
function A.Public(value) return not (issecretvalue and issecretvalue(value)) end
function A.Number(value)
    return A.Public(value) and type(value)=="number" and value==value and value>-math.huge and value<math.huge
end
function A.Text(value) return A.Public(value) and type(value)=="string" and value~="" end
function A.Table(value) return A.Public(value) and type(value)=="table" end
function A.Read(fn,...)
    if type(fn)~="function" then return end
    local ok,value=pcall(fn,...)
    if ok and A.Public(value) then return value end
end
local function ItemAPI(name,legacy) return C_Item and C_Item[name] or _G[legacy or name] end
local slots={INVTYPE_HEAD={1},INVTYPE_NECK={2},INVTYPE_SHOULDER={3},INVTYPE_BODY={4},INVTYPE_CHEST={5},INVTYPE_ROBE={5},
    INVTYPE_WAIST={6},INVTYPE_LEGS={7},INVTYPE_FEET={8},INVTYPE_WRIST={9},INVTYPE_HAND={10},INVTYPE_FINGER={11,12},
    INVTYPE_TRINKET={13,14},INVTYPE_CLOAK={15},INVTYPE_WEAPON={16},INVTYPE_WEAPONMAINHAND={16},INVTYPE_2HWEAPON={16},
    INVTYPE_WEAPONOFFHAND={17},INVTYPE_SHIELD={17},INVTYPE_HOLDABLE={17},INVTYPE_RANGED={18},INVTYPE_RANGEDRIGHT={18},
    INVTYPE_THROWN={18},INVTYPE_RELIC={18},INVTYPE_TABARD={19}}
local cache,cacheCount={},0
local function EquipLocation(link)
    local fn=ItemAPI("GetItemInfoInstant")
    if type(fn)~="function" then return end
    local ok,id,itemType,subType,equipLoc=pcall(fn,link)
    if ok and A.Number(id) and A.Public(equipLoc) and type(equipLoc)=="string" then return equipLoc,id end
end

-- Native delta lines contain formatted signed numbers. Only their signs and
-- whether the amount is nonzero matter; localized decimal/group separators
-- never need conversion into Lua numbers. Unknown lines cannot certify gold.
function A.DeltaTier(lines)
    if not A.Table(lines) or #lines>256 then return end
    local up,down=false,false
    for _,line in ipairs(lines) do
        if not A.Text(line) then return end
        local plain=line:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):gsub("|T.-|t",""):gsub("|A.-|a","")
        plain=plain:gsub("\226\136\146","-"):gsub("\239\188\141","-"):gsub("\239\188\139","+")
        local parsed=false
        for sign,amount in plain:gmatch("([+-])%s*([%d%.,]+)") do
            if amount:find("%d") then
                parsed=true
                if amount:find("[1-9]") then
                    if sign=="+" then up=true else down=true end
                end
            end
        end
        if not parsed then return end
    end
    return up and (down and 1 or 2) or 0
end

local function StatTier(stats)
    if not A.Table(stats) then return end
    local up,down=false,false
    for key,value in pairs(stats) do
        if not A.Text(key) or not A.Number(value) then return end
        if value>0 then up=true elseif value<0 then down=true end
    end
    return up and (down and 1 or 2) or 0
end
local function EmptySlotTier(link,equipLoc)
    local targets=slots[equipLoc]
    if not targets or type(GetInventoryItemLink)~="function" then return end
    for _,slot in ipairs(targets) do
        local ok,current=pcall(GetInventoryItemLink,"player",slot)
        if not ok or not A.Public(current) then return end
        if current==nil then
            if slot==17 then
                local readable,main=pcall(GetInventoryItemLink,"player",16)
                if not readable or not A.Public(main) then return end
                local location=A.Text(main) and EquipLocation(main)
                if main and (not location or location=="INVTYPE_2HWEAPON") then return end
            elseif equipLoc=="INVTYPE_2HWEAPON" then
                local readable,off=pcall(GetInventoryItemLink,"player",17)
                if not readable or not A.Public(off) then return end
                if off then return end
            end
            return StatTier(A.Read(ItemAPI("GetItemStats"),link))
        end
    end
end
local function Descriptor(value)
    return A.Table(value) and (A.Text(value.hyperlink) or A.Text(value.guid))
end
function A.InvalidateComparisons() cache={};cacheCount=0 end

function A.Evaluate(link)
    if not A.Text(link) then return end
    local previous=cache[link]
    if previous~=nil then return previous end
    local equipLoc,itemID=EquipLocation(link)
    if not equipLoc then return end
    if not slots[equipLoc] then return 0 end
    -- IsUsableItem tests an item's on-use spell, so it would reject ordinary
    -- armor. CanUseItem checks the player's equip/use requirements instead.
    local equippable=A.Read(ItemAPI("IsEquippableItem"),link)
    local usable=A.Read(C_PlayerInfo and C_PlayerInfo.CanUseItem,itemID)
    if equippable==nil or usable==nil then return end
    if not equippable or not usable then return 0 end
    local native=C_TooltipComparison
    if not native or type(native.GetItemComparisonInfo)~="function" or type(native.GetItemComparisonDelta)~="function" then return end
    local candidate={hyperlink=link}
    local info=A.Read(native.GetItemComparisonInfo,candidate)
    local best=EmptySlotTier(link,equipLoc)
    local unknown=false
    if A.Table(info) and A.Number(info.method) and Descriptor(info.item) and A.Table(info.additionalItems) and #info.additionalItems<=16 then
        local method=info.method
        if method==0 then
            local tier=A.DeltaTier(A.Read(native.GetItemComparisonDelta,candidate,info.item))
            if tier==nil then unknown=true else best=math.max(best or 0,tier) end
            -- Ring/trinket comparisons are alternative replacement slots.
            for _,other in ipairs(info.additionalItems) do
                if not Descriptor(other) then unknown=true
                else
                    tier=A.DeltaTier(A.Read(native.GetItemComparisonDelta,candidate,other))
                    if tier==nil then unknown=true else best=math.max(best or 0,tier) end
                end
            end
        elseif method==1 then
            -- Native WithBothHands includes the off-hand being removed by a
            -- two-handed weapon; it is never treated as a free empty slot.
            local other=info.additionalItems[1]
            if other~=nil and not Descriptor(other) then unknown=true
            else
                local tier=A.DeltaTier(A.Read(native.GetItemComparisonDelta,candidate,info.item,other,false))
                if tier==nil then unknown=true else best=math.max(best or 0,tier) end
            end
        elseif method==2 or method==3 then
            -- These previews assume equipping another bag item too. A single
            -- item border must not certify that hypothetical two-item setup.
            return 0
        else return end
    elseif best==nil then return end
    if best==nil or best==0 and unknown then return end
    if cacheCount>=512 then A.InvalidateComparisons() end
    cache[link]=best;cacheCount=cacheCount+1
    return best
end
