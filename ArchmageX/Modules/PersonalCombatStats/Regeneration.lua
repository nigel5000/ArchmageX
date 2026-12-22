local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("PersonalCombatStats") or _AMX
local blockedUntil, unknownUntil, lastSpend, initialized, loading, combatEvent, wasDead

local function Now() return PCS.Read(GetTime) end
local function Per5(value)
    if not PCS.Number(value) or value<0 then return end
    value=value*5
    if PCS.Number(value) then return value end
end

local healthEntry,manaEntry={},{}
local regenReading={basis="active",healthPer5=healthEntry,manaPer5=manaEntry}
PCS.regenerationRevision=0

local function ReadRates(api)
    if type(api)~="function" then return nil,nil end
    local ok,normal,reduced=pcall(api)
    if not ok then return nil,nil end
    return Per5(normal),Per5(reduced)
end

local function ApplyEntry(entry,normal,reduced,value,mode,reason,noMana,remaining)
    if entry.normal==normal and entry.reduced==reduced and entry.value==value and
        entry.mode==mode and entry.reason==reason and entry.noMana==noMana and entry.remaining==remaining then
        return false
    end
    entry.normal,entry.reduced,entry.value=normal,reduced,value
    entry.mode,entry.reason,entry.noMana,entry.remaining=mode,reason,noMana,remaining
    return true
end

local function Boolean(api,...)
    if type(api)~="function" then return end
    local ok,value=pcall(api,...)
    if not ok or not PCS.Public(value) then return end
    if value==true or value==1 then return true end
    if value==false or value==nil or value==0 then return false end
end

local function UnknownMana()
    local now=Now()
    unknownUntil=now and now+5 or nil
end

function PCS.NoteManaRegenSpend(amount,source)
    if not initialized or not PCS.Number(amount) or amount<=0 then return end
    local now=Now()
    if not now then return end
    if source=="cost" then
        lastSpend=now;blockedUntil=now+5
    elseif source=="pool" and (not lastSpend or now-lastSpend>0.5) then
        -- A source-less decrease could be a spell cost, channel drain or
        -- enemy mana loss. Do not invent which one interrupted regeneration.
        UnknownMana()
    end
end

function PCS.NoteUnknownManaRegenCost()
    if not initialized then return end
    local maximum=PCS.Read(UnitPowerMax,"player",0)
    if PCS.Number(maximum) and maximum==0 then return end
    UnknownMana()
end

local function SelectValues(normal,reduced,isReduced,mode)
    local value,reason
    if isReduced==true then value=reduced
    elseif isReduced==false then value=normal
    elseif PCS.Number(normal) and normal==reduced then value=normal end
    if value==nil then reason="The active regeneration rate or its current state is unavailable." end
    return value,mode,reason
end

function PCS.RefreshRegeneration()
    local hNormal,hReduced=ReadRates(GetHealthRegen)
    local mNormal,mReduced=ReadRates(GetManaRegen)
    PCS.regeneration=regenReading
    local hVal,hMode,hReason,mVal,mMode,mReason,mNoMana,mRemaining
    if loading or Boolean(IsLoggedIn)==false then
        hReason,mReason="Waiting for the player to enter the world.","Waiting for the player to enter the world."
    else
        local dead=Boolean(UnitIsDeadOrGhost,"player")
        if PCS.life and PCS.life.dead then dead=true end
        if dead==true then
            wasDead=true
            blockedUntil,lastSpend=nil,nil
            hVal,mVal,hMode,mMode=0,0,"dead","dead"
        else
            if wasDead then wasDead=false;UnknownMana() end
            local aliveOK=true
            if dead==nil then
                local hp=PCS.Read(UnitHealth,"player")
                if not PCS.Number(hp) or hp<=0 then
                    hReason,mReason="The player's alive/dead state is unavailable.","The player's alive/dead state is unavailable."
                    aliveOK=false
                end
            end
            if aliveOK then
                local combat=combatEvent
                if combat==nil then combat=Boolean(UnitAffectingCombat,"player") end
                hVal,hMode,hReason=SelectValues(hNormal,hReduced,combat,combat==true and "combat" or combat==false and "normal" or "unknown")
                local maximum=PCS.Read(UnitPowerMax,"player",0)
                if PCS.Number(maximum) and maximum==0 then
                    mVal,mNormal,mReduced,mNoMana,mMode=0,0,0,true,"noMana"
                else
                    local now=Now()
                    if now and blockedUntil and now<blockedUntil then
                        mVal,mMode,mReason=SelectValues(mNormal,mReduced,true,"suppressed")
                        mRemaining=blockedUntil-now
                    elseif not now or not initialized or unknownUntil and now<unknownUntil then
                        mVal,mMode,mReason=SelectValues(mNormal,mReduced,nil,"unknown")
                        if mVal==nil then mReason="Recent mana spending is unknown; waiting for a readable rate and a clear five-second window." end
                    else
                        mVal,mMode,mReason=SelectValues(mNormal,mReduced,false,"normal")
                    end
                end
            end
        end
    end
    local changedH=ApplyEntry(healthEntry,hNormal,hReduced,hVal,hMode,hReason,nil,nil)
    local changedM=ApplyEntry(manaEntry,mNormal,mReduced,mVal,mMode,mReason,mNoMana,mRemaining)
    if changedH or changedM then PCS.regenerationRevision=PCS.regenerationRevision+1 end
end

function PCS.RegenerationAvailabilityReason(id,scope)
    if not PCS.IsLiveValueRow(id) then return end
    local readings=scope and scope.regeneration or PCS.regeneration
    local entry=readings and readings[id]
    if not entry or not PCS.Number(entry.value) then
        return entry and entry.reason or "No readable regeneration reading is available."
    end
end

function PCS.RegenerationDetail(id,entry)
    entry=entry or PCS.regeneration[id]
    if entry.noMana then return "No mana pool: 0.0 mana per five seconds." end
    if entry.mode=="dead" then return "Dead or ghost: 0.0 active regeneration per five seconds." end
    local mode=entry.mode=="combat" and "in combat" or entry.mode=="suppressed" and "within five seconds of a mana cost" or
        entry.mode=="normal" and "normal" or "state unknown"
    return "Active regeneration: "..PCS.FormatNumber(entry.value,1).." per five seconds ("..mode..
        "). Normal regeneration: "..PCS.FormatNumber(entry.normal,1).." per five seconds. "..
        (id=="healthPer5" and "In combat: " or "While casting: ")..PCS.FormatNumber(entry.reduced,1).." per five seconds."
end

function PCS.InitializeRegeneration()
    initialized,loading,combatEvent,wasDead=true,false,nil,false
    blockedUntil,lastSpend=nil,nil;UnknownMana()
    local frame=CreateFrame("Frame");PCS.regenerationFrame=frame
    frame:SetScript("OnEvent",function(_,event)
        if event=="PLAYER_REGEN_DISABLED" then combatEvent=true
        elseif event=="PLAYER_REGEN_ENABLED" then combatEvent=false
        elseif event=="PLAYER_LEAVING_WORLD" or event=="LOADING_SCREEN_ENABLED" then loading=true
        elseif event=="PLAYER_ENTERING_WORLD" or event=="LOADING_SCREEN_DISABLED" then
            loading=false;combatEvent=nil;blockedUntil,lastSpend=nil,nil;UnknownMana()
        end
        PCS.RefreshUI()
    end)
    for _,event in ipairs({"PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED","PLAYER_LEAVING_WORLD","PLAYER_ENTERING_WORLD",
        "LOADING_SCREEN_ENABLED","LOADING_SCREEN_DISABLED"}) do pcall(frame.RegisterEvent,frame,event) end
end
