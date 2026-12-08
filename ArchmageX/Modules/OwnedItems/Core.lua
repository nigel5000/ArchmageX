local NAME, _AMX = ...; local O = _AMX and _AMX.Module and _AMX.Module("OwnedItems") or _AMX
O.name, O.version = NAME, "0.9.19"
O.MAX_MONEY=1000000000000
O.MAX_MONEY_TOTAL=1000000000000000
O.generation, O.cache = 0, {}

function O.Secret(v) return issecretvalue and issecretvalue(v) or false end
function O.Number(v)
    return not O.Secret(v) and type(v) == "number" and v == v and v > -math.huge and v < math.huge
end
function O.Integer(v, low, high)
    return O.Number(v) and v == math.floor(v) and v >= (low or 0) and v <= (high or 1000000000)
end
function O.Text(v) return not O.Secret(v) and type(v) == "string" and v ~= "" end
function O.Table(v) return not O.Secret(v) and type(v) == "table" end
function O.Call(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, value = pcall(fn, ...)
    if ok and not O.Secret(value) then return value end
end
function O.Say(text) DEFAULT_CHAT_FRAME:AddMessage("|cffb9e5ffOwned Items:|r " .. text) end
function O.Literal(text) return O.Text(text) and text:gsub("|", "||") or "Unknown" end
function O.RealmKey(text) return O.Text(text) and text:gsub("[%s%-%']", ""):lower() or nil end
function O.Now()
    local value = O.Call(GetServerTime) or O.Call(time)
    return O.Integer(value, 0, 100000000000) and value or 0
end
function O.Changed()
    O.generation, O.cache = O.generation + 1, {}
    if O.BrowserChanged then O.BrowserChanged() end
end
function O.Format(value)
    local text = string.format("%.0f", value)
    return (text:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end
function O.Count(map, id)
    if not O.Table(map) then return 0 end
    local value = map[id]
    return O.Integer(value) and value or 0
end
function O.MoneyKnown(record)
    return record.moneyKnown==true and O.Integer(record.money,0,O.MAX_MONEY)
end
function O.MoneyNeedsScan(record)
    return not O.MoneyKnown(record) or record.moneyNeedsRefresh==true or
        (record==O.current and O.moneyDirty==true)
end
function O.FormatMoney(copper)
    if not O.Integer(copper,0,O.MAX_MONEY_TOTAL) then return "--" end
    local gold=math.floor(copper/10000)
    local silver=math.floor(copper/100)%100
    local remainder=copper%100
    local text=O.Format(gold).."|TInterface\\MoneyFrame\\UI-GoldIcon:0:0:2:0|t"
    if silver>0 or remainder>0 then text=text.." "..silver.."|TInterface\\MoneyFrame\\UI-SilverIcon:0:0:2:0|t" end
    if remainder>0 then text=text.." "..remainder.."|TInterface\\MoneyFrame\\UI-CopperIcon:0:0:2:0|t" end
    return text
end
function O.FullName(record) return record.name .. "-" .. record.realm end
local function Flag(fn)
    local value = O.Call(fn)
    if value == true then return "1" elseif value == false then return "0" end
    return "?"
end

local function Label(value)
    if O.Text(value) and value:find("%S") and value~=UNKNOWN and value~=UNKNOWNOBJECT then return value end
end

local function PlayerName(saved)
    local name=Label(O.Call(GetUnitName,"player"))
        or Label(O.Call(NameUtil and NameUtil.GetUnmodifiedUnitFullName,"player"))
    if name then return name end
    if type(UnitNameUnmodified)=="function" then
        local ok,first,second=pcall(UnitNameUnmodified,"player")
        if ok and Label(first) then
            if O.Call(RegionalUniqueNamesEnabled)==true then
                if Label(second) then return first.." "..second end
                -- Keep the verified GUID's full display name while its surname loads.
                return saved or first
            end
            return first
        end
    end
    return saved or Label(O.Call(UnitName,"player"))
end

local function Identity(guid)
    local saved=O.db.characters[guid]
    if not O.Table(saved) or saved.guid~=guid then saved=nil end
    local name=PlayerName(saved and Label(saved.name))
    local realmID=O.Call(GetRealmID)
    if not O.Integer(realmID,1) then realmID=tonumber(guid:match("^Player%-(%d+)")) end
    local realm=Label(O.Call(GetRealmName)) or Label(O.Call(GetNormalizedRealmName))
    if not realm and O.Integer(realmID,1) then
        -- Regional names may have no realm string; the second unit-name result
        -- can be a surname. The numeric realm is a stronger compatibility key.
        realm=saved and saved.realmID==realmID and Label(saved.realm) or ("Realm "..realmID)
    end
    local faction = O.Call(UnitFactionGroup, "player")
    local factionKnown = Label(faction) ~= nil
    if not factionKnown then faction=saved and Label(saved.faction) end
    if not name then return nil,"player name pending" end
    if not realm then return nil,"player realm pending" end
    if not faction then return nil,"player faction pending" end
    local region = O.Call(GetCurrentRegion)
    local mode = C_GameRules and O.Call(C_GameRules.GetCurrentGameModeRecordID)
    local hardcore = Flag(C_GameRules and C_GameRules.IsHardcoreActive)
    local selfFound = Flag(C_PlayerInfo and C_PlayerInfo.IsSelfFoundActive)
    local aliases = { [O.RealmKey(realm)] = true }
    local connected = C_AutoComplete and O.Call(C_AutoComplete.GetAutoCompleteRealms)
    if not O.Table(connected) then connected = O.Call(GetAutoCompleteRealms) end
    if O.Table(connected) then
        for _, alias in ipairs(connected) do
            local key = O.RealmKey(alias)
            if key then aliases[key] = true end
        end
    end
    local project = O.Integer(WOW_PROJECT_ID) and WOW_PROJECT_ID or 16001
    return {
        guid=guid, name=name, realm=realm, realmKey=O.RealmKey(realm), aliases=aliases,
        realmID=O.Integer(realmID) and realmID or 0, region=O.Integer(region) and region or 0,
        mode=O.Integer(mode) and mode or -1, project=project, faction=faction,
        hardcore=hardcore, selfFound=selfFound,
        dead=hardcore == "1" and O.Call(UnitIsDeadOrGhost, "player") == true or false,
        identityAt=O.Now(),
    }, nil, factionKnown
end

function O.EnsureCharacter()
    local guid=O.Call(UnitGUID,"player")
    if not O.Text(guid) or not guid:match("^Player%-%d+%-%x+$") then O.identityError="player GUID pending";return nil end
    if O.current and O.current.guid~=guid then O.current=nil; O.Changed() end
    local identity,reason,factionKnown = Identity(guid)
    O.identityError=reason
    if not identity then return nil end
    local record = O.db.characters[identity.guid]
    if not O.Table(record) then record = {}; O.db.characters[identity.guid] = record end
    for key, value in pairs(identity) do record[key] = value end
    record.imported = false
    if not O.Table(record.inventory) then record.inventory = {}; record.inventoryKnown = false end
    if not O.Table(record.bank) then record.bank = {}; record.bankKnown = false end
    O.current = record
    O.currentFactionKnown = factionKnown
    return record
end

function O.Compatible(a, b)
    if not O.Table(a) or not O.Table(b) then return false end
    for _, record in ipairs({a,b}) do
        if not O.Text(record.guid) or not O.Text(record.realmKey) or not O.Text(record.faction) or
            not O.Integer(record.project) or not O.Integer(record.region) or not O.Integer(record.mode,-1) or
            not O.Integer(record.realmID) then return false end
    end
    if a.guid == b.guid then return true end
    if (a==O.current or b==O.current) and O.currentFactionKnown==false then return false end
    if a.mode < 0 or b.mode < 0 or a.region == 0 or b.region == 0 then return false end
    if a.project ~= b.project or a.region ~= b.region or a.faction ~= b.faction or a.mode ~= b.mode then return false end
    if (a.hardcore ~= "0" and a.hardcore ~= "1") or a.hardcore ~= b.hardcore then return false end
    if a.selfFound ~= "0" or b.selfFound ~= "0" then return false end
    if a.hardcore == "1" and (a.dead or b.dead) then return false end
    if a.realmID and a.realmID > 0 and a.realmID == b.realmID then return true end
    if a.realmKey == b.realmKey then return true end
    -- Current connected-realm data is authoritative; an offline character's
    -- old realm list must not rejoin a cluster that has since split.
    return (O.Table(a.aliases) and a.aliases[b.realmKey] == true) or false
end

local function KnownCount(record, id)
    local inventory = record.inventoryKnown and O.Count(record.inventory, id) or 0
    local bank = record.bankKnown and not record.bankNeedsRefresh and O.Count(record.bank, id) or 0
    return inventory + bank
end

function O.Totals(id)
    local current = O.current
    if not current then return nil end
    local cached = O.cache[id]
    if cached then return cached end
    local mine = KnownCount(current, id)
    local total, characters, unknownBanks, unknownInventories, refreshBanks = 0, 0, 0, 0, 0
    for _, record in pairs(O.db.characters) do
        if O.Compatible(current, record) then
            total = total + KnownCount(record, id)
            characters = characters + 1
            if not record.bankKnown then unknownBanks = unknownBanks + 1 end
            if record.bankNeedsRefresh then refreshBanks = refreshBanks + 1 end
            if not record.inventoryKnown then unknownInventories = unknownInventories + 1 end
        end
    end
    local result = { mine=mine, total=total, characters=characters, unknownBanks=unknownBanks,
        unknownInventories=unknownInventories, refreshBanks=refreshBanks, currentBankKnown=current.bankKnown,
        currentBankNeedsRefresh=current.bankNeedsRefresh,
        currentInventoryKnown=current.inventoryKnown }
    O.cache[id] = result
    return result
end

function O.ListSavedCharacters()
    local list = {}
    if not O.db or not O.Table(O.db.characters) then return list end
    for guid, record in pairs(O.db.characters) do
        if O.Text(guid) and O.Table(record) and O.Text(record.name) and O.Text(record.realm) then
            local isCurrent = O.current == record or (O.current and O.current.guid == guid)
            list[#list + 1] = {
                guid = guid,
                record = record,
                isCurrent = isCurrent == true,
                compatible = O.Compatible(O.current, record),
            }
        end
    end
    table.sort(list, function(a, b)
        if a.isCurrent ~= b.isCurrent then return a.isCurrent end
        if a.compatible ~= b.compatible then return a.compatible end
        local an, bn = O.FullName(a.record):lower(), O.FullName(b.record):lower()
        if an ~= bn then return an < bn end
        return a.guid < b.guid
    end)
    return list
end

function O.DeleteCharacter(guid)
    if not O.db or not O.Table(O.db.characters) or not O.Text(guid) then
        return false, "Invalid character record."
    end
    if O.current and O.current.guid == guid then
        return false, "The current character cannot be removed."
    end
    local record = O.db.characters[guid]
    if not O.Table(record) then
        return false, "Character record not found."
    end
    O.db.characters[guid] = nil
    if O.pendingForget == guid then O.pendingForget = nil end
    O.Changed()
    if O.RefreshTooltip then O.RefreshTooltip() end
    if O.RefreshCharactersWindow then O.RefreshCharactersWindow() end
    return true, record
end
