local _, _AMX = ...; local O = _AMX and _AMX.Module and _AMX.Module("OwnedItems") or _AMX
local metadata, requested, requests, requestIndex = {}, {}, {}, 1
local metadataVersion, pumpQueued = 0, false
local cached, cachedGeneration, cachedMetadataVersion

O.TypeFilters={
    {key="crafting",label="Crafting Items",width=142,help="Cloth, herbs, ore, leather, gems and items flagged as crafting ingredients. Excludes quest items, recipes and profession equipment."},
    {key="armor",label="Armor",width=96,help="Armor, rings, necklaces, trinkets and held-in-offhand items."},
    {key="weapons",label="Weapons",width=112,help="All weapon types, shields, ranged weapons and wands."},
    {key="quest",label="Quest Items",width=122,help="Quest items and quest-bound items, including the Rumi library turn-in book."},
    {key="recipes",label="Recipes",width=104,help="Recipes, formulas, patterns, plans, schematics and other profession recipe items."},
    {key="other",label="Other",width=92,help="Bags, food, potions, profession equipment, non-crafting reagents and remaining item types."},
}
O.QualityFilters={
    {id=0,label="Poor",width=72,color={0.62,0.62,0.62}},
    {id=1,label="Common",width=92,color={1,1,1}},
    {id=2,label="Uncommon",width=110,color={0.12,1,0}},
    {id=3,label="Rare",width=72,color={0,0.58,1}},
    {id=4,label="Epic",width=70,color={0.72,0.38,1}},
    {id=5,label="Legendary",width=106,color={1,0.5,0}},
    {id=6,label="Artifact",width=88,color={0.9,0.8,0.5}},
}
local quality=Enum and Enum.ItemQuality or {}
if O.Integer(quality.Heirloom,7,7) then O.QualityFilters[#O.QualityFilters+1]={id=7,label="Heirloom",width=100,color={0,0.8,1}} end
if O.Integer(quality.WoWToken,8,8) then O.QualityFilters[#O.QualityFilters+1]={id=8,label="WoW Token",width=112,color={0,0.8,1}} end

local qualityColors={
    [0]={0.62,0.62,0.62},[1]={1,1,1},[2]={0.12,1,0},[3]={0,0.44,0.87},
    [4]={0.64,0.21,0.93},[5]={1,0.5,0},[6]={0.9,0.8,0.5},[7]={0,0.8,1},[8]={0,0.8,1},
}
function O.ItemQualityColor(itemQuality)
    if O.Integer(itemQuality,0,100) then
        if C_Item and type(C_Item.GetItemQualityColor)=="function" then
            local ok,r,g,b=pcall(C_Item.GetItemQualityColor,itemQuality)
            if ok and O.Number(r) and O.Number(g) and O.Number(b) and
                r>=0 and r<=1 and g>=0 and g<=1 and b>=0 and b<=1 then return r,g,b end
        end
        local color=ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[itemQuality]
        if O.Table(color) and O.Number(color.r) and O.Number(color.g) and O.Number(color.b) then
            return color.r,color.g,color.b
        end
        local fallback=qualityColors[itemQuality]
        if fallback then return fallback[1],fallback[2],fallback[3] end
    end
    return 1,1,1
end

function O.EnsureBrowserFilters()
    local browser=O.db.browser
    if not O.Table(browser.filters) then browser.filters={} end
    local filters=browser.filters
    if not O.Table(filters.types) then filters.types={} end
    if not O.Table(filters.qualities) then filters.qualities={} end
    for _,entry in ipairs(O.TypeFilters) do
        if type(filters.types[entry.key])~="boolean" or O.Secret(filters.types[entry.key]) then filters.types[entry.key]=true end
    end
    for _,entry in ipairs(O.QualityFilters) do
        if type(filters.qualities[entry.id])~="boolean" or O.Secret(filters.qualities[entry.id]) then filters.qualities[entry.id]=true end
    end
    return filters
end

-- This Forever library turn-in is classified as a generic reagent by the
-- client. Keep the correction keyed by item ID so it also works on alts
-- and with localized names, without guessing from words in an item name.
local questItems={[208860]=true} -- Rumi of Gnomeregan: The Collected Works

local function Category(id,classID,isReagent,subclassID,equipLoc,bindType)
    local classes=Enum and Enum.ItemClass or {}
    local shield=Enum and Enum.ItemArmorSubclass and Enum.ItemArmorSubclass.Shield or 6
    local questBind=Enum and Enum.ItemBind and Enum.ItemBind.Quest or 4
    if questItems[id] or classID==(classes.Questitem or classes.QuestItem or 12) or bindType==questBind then return "quest" end
    if classID==(classes.Recipe or 9) then return "recipes" end
    if classID==(classes.Armor or 4) and (subclassID==shield or equipLoc=="INVTYPE_SHIELD") then return "weapons" end
    if classID==(classes.Armor or 4) then return "armor" end
    if classID==(classes.Weapon or 2) then return "weapons" end
    if classID==(classes.Profession or 19) then return "other" end
    -- Reagent class alone includes spell reagents and non-crafting objects.
    -- Require the actual crafting flag outside trade goods and gems.
    if isReagent or classID==(classes.Tradegoods or 7) or classID==(classes.Gem or 3) then return "crafting" end
    if O.Integer(classID,0,100) then return "other" end
end

local function PumpRequests()
    pumpQueued = false
    local last = math.min(#requests, requestIndex + 19)
    for i=requestIndex,last do
        O.Call(C_Item and C_Item.RequestLoadItemDataByID, requests[i])
    end
    requestIndex = last + 1
    if requestIndex <= #requests then
        pumpQueued = true
        C_Timer.After(0.15, PumpRequests)
    else
        requests, requestIndex = {}, 1
    end
end

local function ItemData(id)
    if metadata[id] then return metadata[id] end
    local info={}
    if C_Item and type(C_Item.GetItemInfo)=="function" then info={pcall(C_Item.GetItemInfo,id)} end
    local name,itemQuality,classID,isReagent,subclassID,equipLoc,bindType,sellPrice
    if info[1] then
        name=O.Text(info[2]) and info[2] or nil
        itemQuality=O.Integer(info[4],0,100) and info[4] or nil
        classID=O.Integer(info[13],0,100) and info[13] or nil
        subclassID=O.Integer(info[14],0,100) and info[14] or nil
        equipLoc=O.Text(info[10]) and info[10] or nil
        bindType=O.Integer(info[15],0,100) and info[15] or nil
        sellPrice=O.Integer(info[12],0,O.MAX_MONEY) and info[12] or nil
        isReagent=not O.Secret(info[18]) and info[18]==true
    end
    if not O.Text(name) then name = C_Item and O.Call(C_Item.GetItemNameByID, id) end
    if (not classID or not equipLoc or (classID==((Enum and Enum.ItemClass and Enum.ItemClass.Armor) or 4) and not subclassID)) and
        C_Item and type(C_Item.GetItemInfoInstant)=="function" then
        local instant={pcall(C_Item.GetItemInfoInstant,id)}
        if instant[1] then
            if O.Integer(instant[7],0,100) then classID=instant[7] end
            if O.Integer(instant[8],0,100) then subclassID=instant[8] end
            if O.Text(instant[5]) then equipLoc=instant[5] end
        end
    end
    if not itemQuality then
        local value=C_Item and O.Call(C_Item.GetItemQualityByID,id)
        if O.Integer(value,0,100) then itemQuality=value end
    end
    local icon = C_Item and O.Call(C_Item.GetItemIconByID, id)
    local category=Category(id,classID,isReagent,subclassID,equipLoc,bindType)
    local equippable=C_Item and O.Call(C_Item.IsEquippableItem,id)
    -- A native equipment slot describes the item regardless of whether the
    -- current character's equippable check recognizes an offline alt's gear.
    if O.Text(equipLoc) and equipLoc:match("^INVTYPE_") and equipLoc~="INVTYPE_NON_EQUIP_IGNORE" then equippable=true end
    local accountBound=C_Item and (O.Call(C_Item.IsItemBindToAccount,id)==true or
        O.Call(C_Item.IsItemBindToAccountUntilEquip,id)==true)
    local item = { name=O.Text(name) and name or ("Item #" .. id),
        icon=O.Integer(icon,1) and icon or 134400,category=category,quality=itemQuality,sellPrice=sellPrice,
        equippable=equippable==true,bindType=bindType,accountBound=accountBound==true }
    metadata[id] = item
    if (not O.Text(name) or not category or itemQuality==nil or sellPrice==nil or bindType==nil) and not requested[id] and C_Item and
        type(C_Item.RequestLoadItemDataByID)=="function" and C_Timer and type(C_Timer.After)=="function" then
        requested[id] = true
        requests[#requests+1] = id
        if not pumpQueued then pumpQueued = true; C_Timer.After(0.15, PumpRequests) end
    end
    return item
end

function O.ItemOwnerStatus(record,id,item)
    if record.inventoryKnown and O.Count(record.inventory,id)>0 and O.Table(record.equipped) and record.equipped[id]==true then
        return "equipped"
    end
    if not item.equippable then return end
    -- Bound-to-account equipment is not soulbound to one character. Unknown
    -- bind types wait for real item metadata instead of guessing.
    if item.accountBound or not O.Integer(item.bindType,0,4) then return end
    -- An already-owned Bind on Pickup item is bound even when an older
    -- snapshot lacks its per-slot flag. Bind on Equip still needs that flag.
    local pickup=Enum and Enum.ItemBind and Enum.ItemBind.OnAcquire or 1
    local pickupBound=item.bindType==pickup
    if record.inventoryKnown and O.Count(record.inventory,id)>0 and
        (pickupBound or (O.Table(record.inventoryBound) and record.inventoryBound[id]==true)) then
        return "soulbound"
    end
    if record.bankKnown and not record.bankNeedsRefresh and O.Count(record.bank,id)>0 and
        (pickupBound or (O.Table(record.bankBound) and record.bankBound[id]==true)) then return "soulbound" end
end

function O.ItemOwnerLabel(record,status)
    return (status=="equipped" and "(Equipped on " or "(Soulbound to ")..O.Literal(record.name)..")"
end

function O.ItemOwnerLabels(id)
    if not O.current or not O.db then return {} end
    local item,owners,labels=ItemData(id),{},{}
    for _,record in pairs(O.db.characters) do
        if O.Compatible(O.current,record) then
            local status=O.ItemOwnerStatus(record,id,item)
            if status then owners[#owners+1]={record=record,status=status} end
        end
    end
    table.sort(owners,function(a,b)
        if a.record==O.current then return b.record~=O.current end
        if b.record==O.current then return false end
        return O.FullName(a.record)<O.FullName(b.record)
    end)
    for _,owner in ipairs(owners) do labels[#labels+1]=O.ItemOwnerLabel(owner.record,owner.status) end
    return labels
end

function O.ItemMetadataChanged(id)
    if not O.Integer(id,1) or not metadata[id] then return end
    metadata[id] = nil
    metadataVersion = metadataVersion + 1
    if O.BrowserChanged then O.BrowserChanged() end
    if O.RefreshTooltip then O.RefreshTooltip() end
end

function O.RecordNeedsScan(record)
    if not record.inventoryKnown or not record.bankKnown or record.bankNeedsRefresh then return true end
    return record == O.current and
        (O.inventoryDirty or (O.bankDirty and O.CanReadBank())) or false
end

O.CharacterSorts={
    {key="current",label="Name"},
    {key="value",label="Total Value"},
    {key="played",label="Playtime"},
}

function O.CharacterSort()
    local key=O.db.browser.characterSort
    if O.Text(key) then
        for i,entry in ipairs(O.CharacterSorts) do
            if entry.key==key then return entry,i end
        end
    end
    return O.CharacterSorts[1],1
end

function O.SortCharacters(columns)
    local mode=O.CharacterSort().key
    local scores={}
    if mode~="current" then
        for _,column in ipairs(columns) do
            local record=column.record
            if mode=="played" then scores[column.guid]=O.CharacterInfo(record).played
            elseif column.vendor.known and O.MoneyKnown(record) then
                local total=column.vendor.amount+record.money
                if O.Integer(total,0,O.MAX_MONEY_TOTAL) then scores[column.guid]=total end
            end
        end
    end
    table.sort(columns,function(a,b)
        if a.record==O.current then return b.record~=O.current end
        if b.record==O.current then return false end
        if mode~="current" then
            local av,bv=scores[a.guid],scores[b.guid]
            if av~=bv then
                if av==nil then return false end
                if bv==nil then return true end
                return av>bv
            end
        end
        local an,bn=O.FullName(a.record):lower(),O.FullName(b.record):lower()
        return an==bn and a.guid<b.guid or an<bn
    end)
end

local function Build()
    if cached and cachedGeneration==O.generation and cachedMetadataVersion==metadataVersion then return cached end
    local characters, byID, rows, incomplete = {}, {}, {}, false
    local gold={total=0,counts={},known={},needsScan={},knownCharacters=0,incomplete=false}
    if O.current and O.db then
        for _, record in pairs(O.db.characters) do
            if O.Compatible(O.current,record) then characters[#characters+1]=record end
        end
    end
    table.sort(characters,function(a,b)
        if a==O.current then return b~=O.current end
        if b==O.current then return false end
        local an,bn=O.FullName(a):lower(),O.FullName(b):lower()
        return an==bn and a.guid<b.guid or an<bn
    end)
    local columns,columnsByGUID={},{}
    for i, record in ipairs(characters) do
        local needsScan=O.RecordNeedsScan(record)
        local moneyKnown,moneyNeedsScan=O.MoneyKnown(record),O.MoneyNeedsScan(record)
        incomplete=incomplete or needsScan
        columns[i]={guid=record.guid,name=record.name,realm=record.realm,record=record,needsScan=needsScan,
            moneyNeedsScan=moneyNeedsScan,headerNeedsScan=needsScan or moneyNeedsScan,
            vendor={amount=0,items=0,pricedItems=0,missingPrices=0,needsScan=needsScan,
                hasSnapshot=record.inventoryKnown or (record.bankKnown and not record.bankNeedsRefresh)}}
        columns[i].order=i;columnsByGUID[record.guid]=columns[i]
        gold.known[record.guid],gold.needsScan[record.guid]=moneyKnown,moneyNeedsScan
        gold.incomplete=gold.incomplete or moneyNeedsScan
        if moneyKnown then
            gold.counts[record.guid]=record.money
            gold.total=gold.total+record.money
            gold.knownCharacters=gold.knownCharacters+1
        end
        local function AddLocation(map)
            if not O.Table(map) then return end
            for id,count in pairs(map) do
                if O.Integer(id,1) and O.Integer(count,1) then
                    local row=byID[id]
                    if not row then row={id=id,total=0,counts={}};byID[id]=row;rows[#rows+1]=row end
                    row.counts[record.guid]=(row.counts[record.guid] or 0)+count
                    row.total=row.total+count
                end
            end
        end
        if record.inventoryKnown then AddLocation(record.inventory) end
        if record.bankKnown and not record.bankNeedsRefresh then AddLocation(record.bank) end
    end
    for _,row in ipairs(rows) do
        local item=ItemData(row.id)
        local owners={}
        row.name,row.icon=item.name,item.icon
        row.category,row.quality=item.category,item.quality
        row.sellPrice=item.sellPrice
        row.search=(row.name .. " " .. row.id):lower()
        for guid,count in pairs(row.counts) do
            local column=columnsByGUID[guid]
            local status=O.ItemOwnerStatus(column.record,row.id,item)
            if status then owners[#owners+1]={order=column.order,text=O.ItemOwnerLabel(column.record,status)} end
            local value=columnsByGUID[guid].vendor
            value.items=value.items+1
            local amount=item.sellPrice and item.sellPrice*count
            if O.Integer(amount,0,O.MAX_MONEY_TOTAL) and value.amount<=O.MAX_MONEY_TOTAL-amount then
                value.amount=value.amount+amount;value.pricedItems=value.pricedItems+1
            else
                value.needsScan=true;value.missingPrices=value.missingPrices+1
            end
        end
        table.sort(owners,function(a,b) return a.order<b.order end)
        row.ownerLabels={}
        for _,owner in ipairs(owners) do row.ownerLabels[#row.ownerLabels+1]=owner.text end
    end
    for _,column in ipairs(columns) do
        local value=column.vendor
        value.known=value.hasSnapshot and (value.items==0 or value.pricedItems>0)
        column.headerNeedsScan=column.headerNeedsScan or value.needsScan
    end
    cached={characters=columns,rows=rows,incomplete=incomplete,gold=gold}
    cachedGeneration,cachedMetadataVersion=O.generation,metadataVersion
    return cached
end

function O.InventoryTable(query, sortKey, descending, filters, exactName)
    local model, tokens, filtered=Build(),{},{}
    -- Query-specific values must not modify the cached full-inventory totals
    -- used by character hover tooltips or another view of the same records.
    local columns,byGUID={},{}
    for i,column in ipairs(model.characters) do
        local copy={}
        for key,value in pairs(column) do copy[key]=value end
        copy.visibleVendor={amount=0,items=0,pricedItems=0,missingPrices=0,needsScan=column.needsScan,
            hasSnapshot=column.vendor.hasSnapshot}
        columns[i],byGUID[column.guid]=copy,copy
    end
    local types=filters and filters.types or {}
    local qualities=filters and filters.qualities or {}
    local allTypes,allQualities=true,true
    for _,entry in ipairs(O.TypeFilters) do if types[entry.key]==false then allTypes=false end end
    for _,entry in ipairs(O.QualityFilters) do if qualities[entry.id]==false then allQualities=false end end
    local exact=O.Text(exactName) and exactName:lower() or nil
    if not exact then
        for token in (type(query)=="string" and query or ""):lower():gmatch("%S+") do tokens[#tokens+1]=token end
    end
    for _,row in ipairs(model.rows) do
        -- Unresolved metadata remains visible with all boxes enabled, then
        -- joins a narrower selection only when the client can classify it.
        local typeMatches=allTypes or (row.category~=nil and types[row.category]==true)
        local qualityMatches=allQualities or (row.quality~=nil and qualities[row.quality]==true)
        local matches=typeMatches and qualityMatches and (not exact or row.name:lower()==exact)
        for _,token in ipairs(tokens) do
            if not row.search:find(token,1,true) then matches=false;break end
        end
        if matches then
            filtered[#filtered+1]=row
            for guid,count in pairs(row.counts) do
                local value=byGUID[guid].visibleVendor
                value.items=value.items+1
                local amount=row.sellPrice and row.sellPrice*count
                if O.Integer(amount,0,O.MAX_MONEY_TOTAL) and value.amount<=O.MAX_MONEY_TOTAL-amount then
                    value.amount=value.amount+amount;value.pricedItems=value.pricedItems+1
                else value.needsScan=true;value.missingPrices=value.missingPrices+1 end
            end
        end
    end
    for _,column in ipairs(columns) do
        local value=column.visibleVendor
        value.known=value.hasSnapshot and (value.items==0 or value.pricedItems>0)
    end
    -- Character order uses complete recorded totals, never filter subtotals.
    -- Sort the view's copies so cached inventory/ownership data stays intact.
    O.SortCharacters(columns)
    table.sort(filtered,function(a,b)
        local av,bv
        if sortKey=="total" then av,bv=a.total,b.total
        elseif sortKey and sortKey~="item" then av,bv=a.counts[sortKey] or 0,b.counts[sortKey] or 0
        else av,bv=a.name:lower(),b.name:lower() end
        if av==bv then
            local an,bn=a.name:lower(),b.name:lower()
            return an==bn and a.id<b.id or an<bn
        end
        if descending then return av>bv else return av<bv end
    end)
    return {characters=columns,rows=filtered,incomplete=model.incomplete,totalRows=#model.rows,gold=model.gold}
end
