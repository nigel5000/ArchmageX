local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("PersonalCombatStats") or _AMX
local idleAt,cleanAt,resetting
local delay=3
-- These are standing estimate/source limitations, rather than a newly lost
-- observation. Resetting cannot make the underlying measurement exact.
local estimateProviders={naturalHealth=true,naturalMana=true,energy=true,rage=true,
    combo=true,enemyFight=true,partyEnemy=true,enemyXP=true,recovery=true}

local function Bool(fn,...)
    if type(fn)~="function" then return end
    local ok,value=pcall(fn,...)
    if not ok or not PCS.Public(value) then return end
    if value==true or value==1 then return true end
    if value==false or value==nil or value==0 then return false end
end

function PCS.AutoResetCombatState(cachedCombat)
    local combat=Bool(UnitAffectingCombat,"player")
    local lockdown=false
    if type(InCombatLockdown)=="function" then lockdown=Bool(InCombatLockdown) end
    if cachedCombat or combat==true or lockdown==true then return true end
    if combat==false and lockdown==false then return false end
end

local function LiveRowGap(id,seen)
    if seen[id] then return end
    seen[id]=true
    local def=PCS.rowDefinitions[id]
    if not def or PCS.CatalogClassApplicable and not PCS.CatalogClassApplicable(id) then return end
    if PCS.IsLiveValueRow(id) then return end
    local _,reason=PCS.RecordedDesyncReason(id)
    if reason and not (PCS.VerificationPending and PCS.VerificationPending(id)) then return reason end
    if not def.catalog then return end
    local data=PCS.db.catalog
    if not data then return end
    if data.flags.integrity then return data.flags.integrity end
    local provider=def.provider
    if provider and not estimateProviders[provider] and data.enabled[provider] and data.flags[provider] then
        return data.flags[provider]
    end
    for dependency in (def.depends or ""):gmatch("[^,]+") do
        local gap=LiveRowGap(dependency,seen)
        if gap then
            return "Uses "..PCS.RowName(PCS.rowDefinitions[dependency])..": "..gap
        end
    end
end

local function WaitingRow(id,seen)
    if seen[id] then return false end
    seen[id]=true
    if PCS.VerificationPending and PCS.VerificationPending(id) then return true end
    local def=PCS.rowDefinitions[id]
    for dependency in (def and def.depends or ""):gmatch("[^,]+") do
        if WaitingRow(dependency,seen) then return true end
    end
    return false
end

function PCS.AutoResetReason()
    for _,id in ipairs(PCS.db.order) do
        if PCS.IsLiveRowEnabled(id) then
            local reason=LiveRowGap(id,{})
            if reason then return id,reason end
        end
    end
end

function PCS.SetAutoResetOnDesync(value)
    PCS.db.autoResetOnDesync=not not value
    PCS.db.autoResetHoldSession=nil
    idleAt,cleanAt=nil,nil
    PCS.autoResetStatus=value and "Armed; monitoring enabled live rows." or "Disabled."
    PCS.RefreshUI()
end

function PCS.AutoResetAfterReset(automatic)
    idleAt,cleanAt=nil,nil
    PCS.db.autoResetHoldSession=automatic and PCS.history.liveID or nil
    PCS.autoResetStatus=automatic and "Session saved and reset; waiting for clean tracking or a new fight." or
        PCS.db.autoResetOnDesync and "Armed; monitoring enabled live rows." or "Disabled."
end

function PCS.PollAutoReset(cachedCombat)
    if resetting or not PCS.db or not PCS.history then return end
    if not PCS.db.autoResetOnDesync then
        idleAt,cleanAt=nil,nil;PCS.autoResetStatus="Disabled."
        return
    end
    local at=PCS.Read(GetTime)
    if not PCS.Number(at) then idleAt=nil;return end
    local combat=PCS.AutoResetCombatState(cachedCombat)
    if combat==true then
        idleAt,cleanAt=nil,nil
        PCS.db.autoResetHoldSession=nil
        PCS.autoResetStatus=PCS.AutoResetReason() and "Data gap recorded; waiting for combat to end." or "Armed; in combat."
        return
    end
    if combat~=false or type(IsLoggedIn)=="function" and Bool(IsLoggedIn)~=true then
        idleAt,cleanAt=nil,nil
        PCS.autoResetStatus="Waiting for a readable out-of-combat state."
        return
    end
    local id,reason=PCS.AutoResetReason()
    if not id then
        idleAt=nil
        for _,row in ipairs(PCS.db.order) do
            if PCS.IsLiveRowEnabled(row) and WaitingRow(row,{}) then
                cleanAt=nil
                PCS.autoResetStatus="Waiting for native verification; automatic reset is deferred."
                return
            end
        end
        if not cleanAt or at<cleanAt then cleanAt=at end
        if at-cleanAt>=delay then PCS.db.autoResetHoldSession=nil end
        PCS.autoResetStatus="Armed; no recorded data gap in enabled live rows."
        return
    end
    cleanAt=nil
    if PCS.db.autoResetHoldSession==PCS.history.liveID then
        idleAt=nil
        PCS.autoResetStatus="Persistent data gap; holding further resets until clean tracking or a new fight."
        return
    end
    if PCS.resetConfirmation and PCS.resetConfirmation:IsShown() then
        idleAt=nil;PCS.autoResetStatus="Waiting for the manual reset dialog to close."
        return
    end
    if not idleAt or at<idleAt then idleAt=at end
    PCS.autoResetStatus="Data gap recorded; allowing 3 seconds out of combat for verification."
    if at-idleAt<delay then return end
    resetting=true
    PCS.Trace("AUTO_RESET_DESYNC",id,reason)
    PCS.Reset(true)
    resetting=false
end
