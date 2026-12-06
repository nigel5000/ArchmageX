local _,S=...
S.version="0.1.16"
S.icon="Interface\\AddOns\\SettingsSync\\Icon"
function S.Public(v)return not (issecretvalue and issecretvalue(v))end
function S.Table(v)return S.Public(v) and type(v)=="table"end
function S.Number(v)return S.Public(v) and type(v)=="number" and v==v and v>-math.huge and v<math.huge end
function S.Text(v)return S.Public(v) and type(v)=="string" and #v<=2048 end
function S.Scalar(v)return S.Public(v) and (type(v)=="boolean" or S.Number(v) or S.Text(v))end
function S.Read(fn,...)
    if type(fn)~="function" then return end
    local ok,v=pcall(fn,...)
    if ok and S.Public(v) then return v end
end
function S.Method(obj,key,...)
    if S.Table(obj) then return S.Read(obj[key],obj,...)end
end
function S.Pack(...)return {n=select("#",...),...}end
function S.Combat()return InCombatLockdown and InCombatLockdown()end
function S.Say(text)
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cffc8b3efSettings Sync:|r "..text)end
end
function S.Copy(value)
    local budget=1600
    local function Visit(v,depth)
        budget=budget-1
        if budget<0 then return nil,false end
        if S.Public(v) and v==nil then return nil,true end
        if S.Scalar(v) then return v,true end
        if not S.Table(v) or depth>5 or getmetatable(v) then return nil,false end
        local copy={}
        for k,x in pairs(v)do
            if not (S.Text(k) or S.Number(k)) then return nil,false end
            local c,ok=Visit(x,depth+1)
            if not ok then return nil,false end
            copy[k]=c
        end
        return copy,true
    end
    return Visit(value,0)
end
-- Only called on sanitized primitive values and copies.
function S.Equal(a,b)
    if type(a)~=type(b) then return false end
    if type(a)~="table" then return a==b end
    for k,v in pairs(a)do if not S.Equal(v,b[k])then return false end end
    for k in pairs(b)do if a[k]==nil then return false end end
    return true
end
function S.Keys(t)
    local keys={};for k in pairs(t)do keys[#keys+1]=k end;table.sort(keys);return keys
end
function S.Class()
    if type(UnitClass)~="function" then return end
    local ok,_,class=pcall(UnitClass,"player")
    if ok and S.Text(class) then return class end
end
local function IdentityText(value)
    if S.Text(value) and value:find("%S") and value~=UNKNOWNOBJECT and value~=UNKNOWN then return value end
end
local function PlayerName()
    local name=IdentityText(S.Read(GetUnitName,"player"))
    if name then return name end
    if type(UnitNameUnmodified)=="function" then
        local ok,first,surname=pcall(UnitNameUnmodified,"player")
        if ok and IdentityText(first) then
            if S.Read(RegionalUniqueNamesEnabled) then
                if not S.Public(surname) then return end
                if IdentityText(surname) then return first.." "..surname end
            end
            return first
        end
    end
    if not S.Read(RegionalUniqueNamesEnabled) then return IdentityText(S.Read(UnitName,"player")) end
end
local function HasCharacterKey(key)
    if not key or not S.db then return false end
    return S.Table(S.db.characters[key]) or (S.Table(S.db.profile) and S.db.profile.source==key)
end
local function RegionalRealm()
    if S.Read(RegionalUniqueNamesEnabled)~=true then return end
    local region=S.Read(GetCurrentRegion)
    local rules=Enum and Enum.GameRule
    if not S.Number(region) or region<=0 or not rules then return end
    local active=C_GameRules and C_GameRules.IsGameRuleActive
    for _,rule in ipairs({"HardcoreRuleset","RPRuleset","PvPRuleset"}) do
        if rules[rule]==nil then return end
        local enabled=S.Read(active,rules[rule])
        if enabled==true then return "Region "..region.." "..rule:gsub("Ruleset$","") end
        if enabled~=false then return end
    end
    return "Region "..region.." PvE"
end
-- This cache belongs only to the current login. Saved history is never used
-- to guess who is playing when the client has supplied no identity.
local sessionGUID,sessionKey,sessionLabel
function S.Character()
    local guid=S.Read(UnitGUID,"player")
    if S.Text(guid) and guid:match("^Player%-%d+%-%x+$") then
        if sessionGUID and sessionGUID~=guid then sessionKey,sessionLabel=nil,nil end
        sessionGUID=guid
    end
    local name=PlayerName()
    local realm=IdentityText(S.Read(GetRealmName)) or IdentityText(S.Read(GetNormalizedRealmName))
    if (not name or not realm) and type(UnitFullName)=="function" then
        local ok,first,server=pcall(UnitFullName,"player")
        if ok then
            first=IdentityText(first)
            if first and (first:find(" ",1,true) or not S.Read(RegionalUniqueNamesEnabled)) then name=name or first end
            realm=realm or IdentityText(server)
        end
    end
    if not realm then
        realm=RegionalRealm()
        if not realm then
            local id=S.Read(GetRealmID)
            if S.Number(id) and id>0 then realm="Realm "..id end
        end
    end
    local namedKey=name and realm and (name.." - "..realm)
    if sessionGUID and S.db and S.Table(S.db.characters[sessionGUID]) then sessionKey=sessionGUID
    elseif namedKey and S.db and S.Table(S.db.characters[namedKey]) then sessionKey=namedKey
    elseif not HasCharacterKey(sessionKey) then
        -- An older name-keyed record may own this player's skip/undo. Wait
        -- for a full label before choosing a new key in that case.
        if not namedKey and not sessionLabel and S.db then
            local profile=S.db.profile
            if S.Table(profile) and S.Text(profile.source) and profile.source:find(" - ",1,true) then return end
            for key in pairs(S.db.characters) do
                if S.Text(key) and key:find(" - ",1,true) then return end
            end
        end
        if HasCharacterKey(namedKey) then sessionKey=namedKey
        else sessionKey=sessionGUID or namedKey or sessionKey end
    end
    if not sessionKey then return end
    if namedKey then sessionLabel=namedKey:gsub("|","||") end
    return sessionKey,sessionLabel or (name and name:gsub("|","||")) or sessionKey,sessionGUID
end
function S.Result(changed,skipped,backup,errorText)
    return {changed=changed or 0,skipped=skipped or 0,backup=backup,error=errorText}
end
