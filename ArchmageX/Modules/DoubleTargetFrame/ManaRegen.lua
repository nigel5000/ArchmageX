local _, _AMX = ...; local D = _AMX and _AMX.Module and _AMX.Module("DoubleTargetFrame") or _AMX

-- Forever's GetManaRegen includes Spirit/gear MP5, but can omit flat mana
-- supplied by auras (including Wisdom). Add only readable aura contributions;
-- never estimate them from restricted mana-pool deltas or decode secret values.
local _,_,_,interface=D.Read(GetBuildInfo)
local forever=D.Number(interface) and interface>=16000 and interface<20000
local dirty,nextScan=true,0
local bonus,complete=0,true
local descriptions,active={},{}

-- IDs identify the family, not its strength. The live aura supplies the amount.
local families={}
for _,id in ipairs({19742,19850,19852,19853,19854,25290,27142,48935,48936,
    25894,25918,27143,48937,48938}) do families[id]="wisdom" end
for _,id in ipairs({5677,10491,10493,10494,25569,58775,58776,58777}) do families[id]="manaSpring" end
local names={
    ["Blessing of Wisdom"]="wisdom",["Greater Blessing of Wisdom"]="wisdom",
    ["Mana Spring"]="manaSpring",["Mana Spring Totem"]="manaSpring",
}

local function ParseRate(text)
    if not D.String(text) or text=="" then return end
    text=text:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):lower()
    local amount,seconds=text:match("([%d,]+%.?%d*)%s+mana%s+every%s+(%d+%.?%d*)%s+sec")
    if not amount then amount,seconds=text:match("([%d,]+%.?%d*)%s+mana%s+per%s+(%d+%.?%d*)%s+sec") end
    if not amount then
        amount=text:match("([%d,]+%.?%d*)%s+mana%s+per%s+second")
        if amount then seconds="1" end
    end
    if not amount then return end
    amount=tonumber((amount:gsub(",","")));seconds=tonumber(seconds)
    if D.Number(amount) and D.Number(seconds) and amount>0 and seconds>0 then
        return amount/seconds,seconds
    end
end

local function Description(id,now)
    if not D.Number(id) or not C_Spell then return end
    local cached=descriptions[id]
    if cached and now<cached.untilTime then return cached.rate,cached.period end
    local text=D.Read(C_Spell.GetSpellDescription,id)
    if not D.String(text) or text=="" then return end -- retry when the client has data
    local rate,period=ParseRate(text)
    descriptions[id]={rate=rate,period=period,untilTime=now+30}
    return rate,period
end

local function TooltipRate(index)
    if not C_TooltipInfo then return end
    local data=D.Read(C_TooltipInfo.GetUnitBuff,"player",index)
    if D.Secret(data) or type(data)~="table" then return end
    local lines=data.lines
    if D.Secret(lines) or type(lines)~="table" then return end
    for _,line in ipairs(lines) do
        if not D.Secret(line) and type(line)=="table" then
            local rate,period=ParseRate(line.leftText)
            if rate then return rate,period end
        end
    end
end

local function AuraRate(data,index,now)
    local id,name=data.spellId,data.name
    local family
    if D.Number(id) then family=families[id] end
    if not family and D.String(name) then family=names[name] end
    local described,period=Description(id,now)
    -- Percentage/Spirit effects, food and one-shot restores do not match the
    -- mana-per-time grammar. Their API-reported effects are not added again.
    if not family and not described then return end
    local rate=TooltipRate(index)
    local points=data.points
    -- Wisdom's first live effect is MP5, including the caster's improvements.
    -- Do not assume every totem/other aura has the same tick interval.
    if not rate and family=="wisdom" and not D.Secret(points) and type(points)=="table" then
        local amount=points[1]
        if D.Number(amount) and amount>0 then rate=amount/5 end
    end
    if not rate then rate=described end
    local key=family
    if not key and D.Number(id) then key="spell:"..id end
    if not key and D.String(name) then key="name:"..name end
    return rate,key,true
end

local function Scan(now)
    dirty=false;nextScan=now+0.5
    bonus=0;complete=true;active={}
    local api=C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
    if type(api)~="function" then complete=false;return end
    local ended=false
    for index=1,64 do
        local ok,data=pcall(api,"player",index,"HELPFUL")
        if not ok or D.Secret(data) then
            complete=false -- an unreadable slot may contain a mana buff
        elseif data==nil then
            ended=true;break
        elseif type(data)~="table" then
            complete=false
        else
            local expiration=data.expirationTime
            if D.Secret(expiration) or not D.Number(expiration) or expiration==0 or expiration>now then
                if D.Secret(data.spellId) or D.Secret(data.name) then
                    complete=false
                else
                    local rate,key,relevant=AuraRate(data,index,now)
                    if relevant then
                        if D.Number(rate) and rate>0 and key then
                            -- Ranks/normal and Greater Wisdom are one family;
                            -- repeated scans and duplicate slots never stack it.
                            if not active[key] or rate>active[key].rate then
                                active[key]={rate=rate,name=D.String(data.name) and data.name or key}
                            end
                        else complete=false end
                    end
                end
            end
        end
    end
    if not ended then complete=false end
    for _,entry in pairs(active) do bonus=bonus+entry.rate end
end

function D.ManaRegenEvent(event,unit)
    if event=="PLAYER_LOGIN" or event=="PLAYER_ENTERING_WORLD" then
        dirty=true;nextScan=0;descriptions={};active={};bonus=0;complete=true
    elseif event=="UNIT_AURA" and (not D.String(unit) or unit=="player") then
        dirty=true
    elseif event=="PLAYER_REGEN_ENABLED" or event=="PLAYER_REGEN_DISABLED" then
        dirty=true
    elseif event=="SPELLS_CHANGED" or event=="PLAYER_EQUIPMENT_CHANGED" or
        event=="UNIT_STATS" and (not D.String(unit) or unit=="player") then
        dirty=true;descriptions={}
    end
end

function D.CorrectManaRegen(normal,reduced)
    if not forever then return normal,reduced end -- other clients may already include buffs
    local now=GetTime()
    if dirty or now>=nextScan then Scan(now) end
    if not complete then return nil,nil end -- do not present an incomplete rate as a total
    if bonus==0 then return normal,reduced end
    local function Add(rate)
        -- A secret may be displayed natively, but cannot be added to in Lua.
        -- When the total cannot be calculated, the existing (--/s) fallback is honest.
        if D.Number(rate) and rate>=0 then return rate+bonus end
    end
    return Add(normal),Add(reduced)
end

function D.ManaRegenDiagnostics()
    local normal,reduced=D.Read(GetManaRegen)
    dirty=true
    local full,casting=D.CorrectManaRegen(normal,reduced)
    local function Rate(value)
        return D.Number(value) and string.format("%.2f/s",value) or "unavailable"
    end
    D.Say("Mana regen: client "..Rate(normal).." / casting "..Rate(reduced)..
        "; with buffs "..Rate(full).." / casting "..Rate(casting)..".")
    if not forever then D.Say("Buff correction is only enabled for WoW Forever.");return end
    for _,entry in pairs(active) do D.Say(entry.name..": +"..Rate(entry.rate)..".") end
    if not complete then D.Say("The client is withholding aura data; the total is unavailable.") end
end
