local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("PersonalCombatStats") or _AMX
local balance, clockAt, active, beforeLoading
local safeInteger=9007199254740991
-- Presentation only. Exact copper totals and online clocks still update on
-- every event/poll. Samples are not stored or copied into history records.
local rateSamples=setmetatable({},{__mode="k"})
local rateInterval=10
PCS.moneyRows={goldEarned=true,goldLost=true,goldNet=true,goldPerHour=true}

local function Copper(value)
    return PCS.Number(value) and value>=0 and value<=safeInteger and value==math.floor(value)
end

local function MarkGap(reason)
    for id in pairs(PCS.moneyRows) do PCS.MarkRowGap(id,reason,nil,true) end
end

local function NewState()
    return {version=1,earned=0,lost=0,elapsed=0,baseNet=0}
end

local function ReadBalance()
    local value=PCS.Read(GetMoney)
    if Copper(value) then return value end
end

local function Clock()
    if not active then return end
    local now=PCS.Read(GetTime)
    if not PCS.Number(now) then
        clockAt=nil;PCS.MarkRowGap("goldPerHour","The online money-rate clock was unavailable.",nil,true)
        return
    end
    if clockAt then
        local elapsed=PCS.db.money.elapsed+now-clockAt
        if now>=clockAt and PCS.Number(elapsed) then PCS.db.money.elapsed=elapsed
        else PCS.MarkRowGap("goldPerHour","An online money-rate interval could not be measured.",nil,true) end
    end
    clockAt=now
end

function PCS.FormatGold(copper,expanded)
    if not PCS.Number(copper) then return "--" end
    local amount=math.floor(math.abs(copper))
    local gold=math.floor(amount/10000)
    if expanded then
        return (copper<0 and amount>0 and "-" or "")..PCS.FormatNumber(gold).."g "..
            PCS.FormatNumber(math.floor(amount%10000/100)).."s "..PCS.FormatNumber(amount%100).."c"
    end
    return (copper<0 and gold>0 and "-" or "")..PCS.FormatNumber(gold).."g"
end

local function ExactMoney(copper)
    return PCS.FormatGold(copper,true)
end

function PCS.MoneyValue(id,state)
    state=state or PCS.db.money
    if id=="goldEarned" then return state.earned end
    if id=="goldLost" then return state.lost end
    local net=state.earned-state.lost
    if id=="goldNet" then return net end
    if id=="goldPerHour" then
        local rate=(net-state.baseNet)/math.max(1,state.elapsed)*3600
        if PCS.Number(rate) then return rate end
    end
end

function PCS.DisplayMoneyValue(id,state,finished)
    state=state or PCS.db.money
    if id~="goldPerHour" or finished then return PCS.MoneyValue(id,state),state.elapsed end
    local sample=rateSamples[state]
    if not sample or state.elapsed<sample.elapsed or state.elapsed-sample.elapsed>=rateInterval then
        sample={value=PCS.MoneyValue(id,state),elapsed=state.elapsed}
        rateSamples[state]=sample
    end
    return sample.value,sample.elapsed
end

function PCS.DisplayGoldEarned(scope)
    local earned=(scope or PCS.db).money.earned
    if not PCS.db.excludeUncategorizedIncome then return earned end
    local excluded=PCS.CatalogRaw("moneyOtherIn",scope)
    if PCS.Number(excluded) then return math.max(0,earned-excluded),excluded end
end

function PCS.MoneyDetail(id,scope)
    if id=="goldEarned" and PCS.db.excludeUncategorizedIncome then
        local earned,excluded=PCS.DisplayGoldEarned(scope)
        return "Categorized income: "..ExactMoney(earned)..". Uncategorized income: "..ExactMoney(excluded)..
            ". Total wallet gains: "..ExactMoney((scope or PCS.db).money.earned).."."
    end
    local value,elapsed=PCS.DisplayMoneyValue(id)
    if id=="goldPerHour" then
        return "Net rate: "..ExactMoney(value).." per hour over "..PCS.FormatNumber(elapsed,1)..
            " seconds online at the last display update. Refreshes every 10 seconds. Includes idle/travel time; excludes logged-out time."
    end
    return "Exact money since tracking began or Reset: "..ExactMoney(value)..". Earned: "..
        ExactMoney(PCS.db.money.earned).."; lost: "..ExactMoney(PCS.db.money.lost).."."
end

function PCS.PollMoney(changed)
    if not active then
        PCS.moneyUnavailable="Waiting for login to establish a money baseline."
        return
    end
    Clock()
    local current=ReadBalance()
    if current==nil then
        if balance~=nil or changed then MarkGap("A money balance could not be read.") end
        balance=nil;PCS.moneyUnavailable="The current money balance is unavailable."
        return
    end
    if balance~=nil then
        local delta=current-balance
        if delta~=0 then
            local key=delta>0 and "earned" or "lost"
            local total=PCS.db.money[key]+math.abs(delta)
            if Copper(total) then PCS.db.money[key]=total;PCS.HistoryMoney(key,math.abs(delta));PCS.Trace("MONEY",delta)
            else MarkGap("A cumulative money total exceeded exact numeric precision.") end
        end
    elseif changed then MarkGap("A money change arrived before a readable baseline was available.") end
    balance=current;PCS.moneyUnavailable=nil
end

function PCS.ResetMoney()
    PCS.db.money=NewState()
    clockAt=active and PCS.Read(GetTime) or nil
    balance=active and ReadBalance() or nil
    PCS.moneyUnavailable=not active and "Waiting for login to establish a money baseline." or
        balance==nil and "The current money balance is unavailable." or nil
end

function PCS.InitializeMoney()
    local saved=PCS.db.money
    local fresh=PCS.Public(saved) and saved==nil
    local readable=PCS.Public(saved) and type(saved)=="table" and PCS.Public(saved.version) and saved.version==1
    local state=NewState()
    if readable then
        local repaired=false
        for _,key in ipairs({"earned","lost"}) do
            if Copper(saved[key]) then state[key]=saved[key] else repaired=true end
        end
        if repaired then MarkGap("Saved money totals were incomplete.") end
        if not repaired and PCS.Number(saved.elapsed) and saved.elapsed>=0 and PCS.Number(saved.baseNet) and
            saved.baseNet==math.floor(saved.baseNet) and saved.baseNet>=-state.lost and saved.baseNet<=state.earned then
            state.elapsed,state.baseNet=saved.elapsed,saved.baseNet
        else
            state.baseNet=state.earned-state.lost
            PCS.MarkRowGap("goldPerHour","The saved money-rate period had to restart.",nil,true)
        end
    elseif not fresh then MarkGap("Saved money tracking was unavailable.") end
    PCS.db.money=state
    active=PCS.Read(IsLoggedIn)==true
    clockAt,balance,beforeLoading=nil,nil,nil
    local frame=CreateFrame("Frame")
    PCS.moneyFrame=frame
    frame:SetScript("OnEvent",function(_,event)
        if event=="PLAYER_LOGOUT" then Clock();return end
        if event=="PLAYER_LEAVING_WORLD" then
            if not active then return end
            Clock()
            beforeLoading=balance
            active,clockAt,balance=false,nil,nil
            PCS.ClearCatalogMoneyEvidence()
            return
        elseif event=="PLAYER_ENTERING_WORLD" then
            if not active then PCS.ClearCatalogMoneyEvidence() end
            active=true
            PCS.PollMoney()
            if beforeLoading~=nil and beforeLoading~=balance then
                MarkGap("The wallet changed or was unreadable across a loading screen.")
            end
            beforeLoading=nil
        elseif event=="PLAYER_MONEY" then
            if not active then return end
            PCS.PollMoney(true)
        end
        PCS.RefreshUI()
    end)
    for _,event in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_LEAVING_WORLD","PLAYER_MONEY","PLAYER_LOGOUT"}) do
        if not pcall(frame.RegisterEvent,frame,event) and event=="PLAYER_MONEY" then
            MarkGap("Money-change events were unavailable; only sampled net changes could be observed.")
        end
    end
    PCS.PollMoney()
end
