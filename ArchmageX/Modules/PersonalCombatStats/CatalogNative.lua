local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("PersonalCombatStats") or _AMX
local function Amount(value) return PCS.Number(value) and value>=0 end
local function Source(id,kind,guid)
    if not C_DamageMeter or not kind or type(C_DamageMeter.GetCombatSessionSourceFromID)~="function" then return end
    guid=guid or PCS.Read(UnitGUID,"player");if not PCS.CatalogText(guid) then return end
    local source=PCS.Read(C_DamageMeter.GetCombatSessionSourceFromID,id,kind,guid)
    if PCS.CatalogPublicTable(source) and Amount(source.totalAmount) then return source end
end
local function Apply(fight,provider,callback)
    local first,last=fight.historyStart,fight.historyEnd
    if not first or not last then return end
    for _,entry in ipairs(PCS.CatalogScopes(first)) do
        local scope,data=entry.owner,entry.data
        local safe=scope==PCS.history.cumulative or scope.level and first.level==last.level and scope.level==first.level or
            (scope==PCS.db or scope.id) and first.session==last.session
        if safe then data.enabled[provider]=true;callback(data)
        else data.flags[provider]="This native fight crossed a reset or level boundary; its detailed allocation to this record cannot be proven." end
        if data==PCS.db.catalog then PCS.FeedMark("provider:"..provider) end
    end
end
local function Spells(source)
    if not PCS.CatalogPublicTable(source.combatSpells) or #source.combatSpells>2048 then return end
    local byTarget,byMaximum={},{}
    for _,row in ipairs(source.combatSpells) do
        if not PCS.CatalogPublicTable(row) or not PCS.Number(row.spellID) or not Amount(row.totalAmount) then return end
        byMaximum[row.spellID]=math.max(byMaximum[row.spellID] or 0,row.totalAmount)
        local detail=row.combatSpellDetails
        if PCS.CatalogPublicTable(detail) and PCS.CatalogText(detail.unitName) and Amount(detail.amount) then
            local targets=byTarget[row.spellID] or {};byTarget[row.spellID]=targets
            targets[detail.unitName]=math.max(targets[detail.unitName] or 0,detail.amount)
        end
    end
    local targetTotal,maximumTotal=0,0
    local targetAmounts={}
    for spell,targets in pairs(byTarget) do
        local total=0;for _,amount in pairs(targets) do total=total+amount end
        targetAmounts[spell]=total;targetTotal=targetTotal+total
    end
    for _,amount in pairs(byMaximum) do maximumTotal=maximumTotal+amount end
    if math.abs(targetTotal-source.totalAmount)<0.000001 then return targetAmounts end
    if math.abs(maximumTotal-source.totalAmount)<0.000001 then return byMaximum end
end
local function NativeSession(fight)
    if not PCS.db.catalog or not fight.id or PCS.Read(UnitAffectingCombat,"player")~=false then return end
    local enum=Enum and Enum.DamageMeterType;if not enum then return end
    local state=fight.catalogNative or {spells={},totals={}};fight.catalogNative=state
    local now=PCS.Read(GetTime)
    if now and state.next and now<state.next then return end
    state.next=now and now+2 or nil
    if PCS.Number(enum.DamageDone) then
        local source=Source(fight.id,enum.DamageDone)
        local amounts=source and Spells(source)
        if amounts then
            local ids={};for spell in pairs(amounts) do ids[spell]=true end;for spell in pairs(state.spells) do ids[spell]=true end
            for spell in pairs(ids) do
                local amount=amounts[spell] or 0
                local change=amount-(state.spells[spell] or 0)
                if change~=0 then
                    local name=PCS.Read(C_Spell and C_Spell.GetSpellName,spell) or PCS.Read(GetSpellInfo,spell)
                    name=PCS.CatalogText(name) or "Spell "..PCS.FormatNumber(spell)
                    PCS.ArchiveEvent("native_spell_damage",fight.historyEnd,fight.id,spell,name,amount,change)
                    Apply(fight,"spellDamage",function(data) PCS.CatalogMap(data,"spellDamage",name.." ["..spell.."]","damage",change) end)
                end
            end
            -- A zero, complete native breakdown is still a valid observation.
            Apply(fight,"spellDamage",function() end)
            state.spells=amounts
        end
    end
    if fight.catalogPetGUID and PCS.Number(enum.DamageDone) then
        local source=Source(fight.id,enum.DamageDone,fight.catalogPetGUID)
        if source then
            local change=source.totalAmount-(state.totals.petDamage or 0)
            if change~=0 then PCS.ArchiveEvent("native_fight_total",fight.historyEnd,fight.id,"petDamage",source.totalAmount,change) end
            Apply(fight,"petDamage",function(data) PCS.CatalogChange(data,"petDamage",change) end)
            state.totals.petDamage=source.totalAmount
        end
    end
    for provider,kindName in pairs({confirmedDispels="Dispels",overhealing="Overhealing",absorbedDamage="Absorbs"}) do
        local kind=enum[kindName]
        if PCS.Number(kind) then
            local source=Source(fight.id,kind)
            if source then
                local change=source.totalAmount-(state.totals[provider] or 0)
                if change~=0 then PCS.ArchiveEvent("native_fight_total",fight.historyEnd,fight.id,provider,source.totalAmount,change) end
                Apply(fight,provider,function(data) PCS.CatalogChange(data,provider,change) end)
                state.totals[provider]=source.totalAmount
            end
        end
    end
end
function PCS.CatalogNativeFight(fight)
    if not fight.nativeIDs then NativeSession(fight);return end
    for id in pairs(fight.nativeIDs) do
        local state=fight.catalogSessions[id] or {spells={},totals={}}
        fight.catalogSessions[id]=state
        NativeSession({id=id,historyStart=fight.historyStart,historyEnd=fight.historyEnd,
            catalogPetGUID=fight.catalogPetGUID,catalogNative=state})
    end
end
function PCS.CatalogNativeCorrection(key,correction,fight)
    if not PCS.db.catalog or not PCS.Number(correction) or correction==0 or not fight.historyStart or not fight.historyEnd then return end
    if key=="damageDone" then
        Apply(fight,"outgoing",function(data)
            data.flags.outgoingAmount="Native damage differs from live event detail. The aggregate was checked, but damage schools, averages and peaks cannot be reconstructed from that total."
        end)
    end
    if key=="damageTaken" then
        Apply(fight,"activity",function(data)
            if (data.v.fightsCompleted or 0)>0 then PCS.CatalogChange(data,"fightDamageTaken",correction) end
        end)
    end
end
