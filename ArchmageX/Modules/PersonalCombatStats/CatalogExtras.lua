local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("PersonalCombatStats") or _AMX
local auraUnits={"player","target"}
local cachedObserved,cachedCount,seenScratch={},0,{}
local auraDirty,lastAuraScanAt=true,nil
local pendingAuraDt=0
local function Valid(value) return PCS.Number(value) and value>=0 end
local function Now() return PCS.Read(GetTime) or 0 end
function PCS.MarkCatalogAurasDirty(unit)
    if unit==nil or unit=="player" or unit=="target" then auraDirty=true end
end
local function ApplyAuraDt(data)
    for i=1,cachedCount do
        PCS.CatalogMap(data,"auras",cachedObserved[i],"online",pendingAuraDt)
    end
end
local function ScanAuras()
    for k in pairs(seenScratch) do seenScratch[k]=nil end
    local count=0
    for _,unit in ipairs(auraUnits) do
        if unit=="player" or PCS.Read(UnitExists,unit)==true then
            local filter=unit=="player" and "HELPFUL" or "HARMFUL"
            for index=1,64 do
                local ok,aura=pcall(C_UnitAuras.GetAuraDataByIndex,unit,index,filter)
                if not ok then PCS.CatalogFlag("auras","Aura access was unavailable; affected uptime was not invented.");break end
                if not PCS.Public(aura) then PCS.CatalogFlag("auras","Some aura data was restricted; uptime is partial.");break end
                if aura==nil then break end
                if not PCS.CatalogPublicTable(aura) or not PCS.CatalogText(aura.name) or not PCS.Number(aura.spellId) then
                    PCS.CatalogFlag("auras","Some aura identities were unreadable; uptime is partial.");break
                end
                local own=unit=="player" or PCS.Public(aura.sourceUnit) and aura.sourceUnit=="player"
                if own then
                    local key=(unit=="player" and "Buff: " or "Target Debuff: ")..aura.name.." ["..aura.spellId.."]"
                    if not seenScratch[key] then
                        count=count+1
                        cachedObserved[count]=key
                        seenScratch[key]=true
                    end
                elseif not PCS.Public(aura.sourceUnit) then PCS.CatalogFlag("auras","Some target debuffs had no readable owner and were excluded.") end
            end
        end
    end
    for i=count+1,cachedCount do cachedObserved[i]=nil end
    cachedCount=count
end
local function AuraTick(dt)
    if not PCS.Number(dt) or dt<=0 then return end
    if not C_UnitAuras or type(C_UnitAuras.GetAuraDataByIndex)~="function" then return end
    local now=Now()
    if auraDirty or not lastAuraScanAt or (now-lastAuraScanAt)>=1.0 or now<lastAuraScanAt then
        ScanAuras()
        auraDirty=false
        lastAuraScanAt=now
    end
    if cachedCount>0 then
        pendingAuraDt=dt
        PCS.CatalogEach(ApplyAuraDt)
    end
end
function PCS.CatalogExtraTick(dt)
    AuraTick(dt)
end
function PCS.CatalogSourceRestoration(kind,observation,amount,at)
    if not Valid(amount) or amount==0 then return end
    local context=PCS.HistoryContext(at)
    local key
    if kind=="health" then
        if observation and observation.kind=="bandage" then key="bandageHealing"
        elseif observation and observation.kind=="potion" then key="potionHealing"
        elseif observation==nil then key="naturalHealing" end
    elseif kind=="mana" and observation and observation.kind=="potion" then key="potionMana"
    elseif kind=="naturalMana" then key="naturalMana" end
    if key then
        PCS.CatalogEach(function(data)
            local provider=kind=="health" and (key=="naturalHealing" and "naturalHealth" or "healingSource") or
                kind=="naturalMana" and "naturalMana" or "manaSource"
            data.enabled[provider]=true;PCS.CatalogChange(data,key,amount)
        end,context)
    end
end
