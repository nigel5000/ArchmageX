local _, _AMX = ...; local D = _AMX and _AMX.Module and _AMX.Module("DoubleTargetFrame") or _AMX
local feedbacks={}
local Chunks=D.ProgressiveChunks
local lastMana, manaUnknownUntil, manaBlockedUntil, lastManaSpend, playerCombat, wasDead
local shieldFormatter
local manaCasts,manaCastOrder={},{}

local function Usable(value)
    return D.Secret(value) or (D.Number(value) and value>=0)
end
local function OwnUnit(unit)
    return unit=="player" or D.Bool(D.Read(UnitIsUnit,unit,"player"),false)
end
local function EffectBar(parent,level)
    local bar=CreateFrame("StatusBar",nil,parent)
    bar:SetFrameLevel(level);bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    bar:SetMinMaxValues(0,1);bar:SetValue(0)
    return bar
end
local function SetAmount(bar,maximum,amount,interpolation)
    if not Usable(maximum) or not Usable(amount) then bar:SetValue(0);return false end
    local rangeOK=D.Method(bar,"SetMinMaxValues",0,maximum,interpolation or 0)
    local valueOK=D.Method(bar,"SetValue",amount,interpolation or 0)
    if not rangeOK or not valueOK then bar:SetMinMaxValues(0,1);bar:SetValue(0);return false end
    return true
end

local function PeakCalculators()
    -- The native calculators can retain the larger display endpoint without
    -- exposing a restricted amount to Lua arithmetic. Probe public examples
    -- first because older clients may not implement the maximum-health mode.
    local difference=D.Read(CreateUnitHealPredictionCalculator)
    local addition=D.Read(CreateUnitHealPredictionCalculator)
    if D.Secret(difference) or D.Secret(addition) or not difference or not addition then return end
    if not D.Method(difference,"SetPredictedValues",{health=10,healthMax=5}) then return end
    local missing=D.Read(difference.GetMissingHealth,difference)
    if not D.Number(missing) or missing~=0 then return end
    D.Method(difference,"SetPredictedValues",{health=5,healthMax=10})
    missing=D.Read(difference.GetMissingHealth,difference)
    if not D.Number(missing) or missing~=5 then return end
    if not D.Method(addition,"SetMaximumHealthMode",1) then return end
    D.Method(addition,"SetPredictedValues",{healthMax=5,totalDamageAbsorbs=missing})
    local maximum=D.Read(addition.GetMaximumHealth,addition)
    if D.Number(maximum) and maximum==10 then return difference,addition end
end
local function Peak(fx,current)
    local held=D.Read(fx.trail.GetInterpolatedValue,fx.trail)
    if not Usable(held) then held=D.Read(fx.trail.GetValue,fx.trail) end
    if not Usable(held) then return current end
    if D.Number(held) and D.Number(current) then return math.max(held,current) end
    if fx.difference and fx.addition and
        D.Method(fx.difference,"SetPredictedValues",{health=current,healthMax=held}) then
        local missing=D.Read(fx.difference.GetMissingHealth,fx.difference)
        if Usable(missing) and D.Method(fx.addition,"SetPredictedValues",{healthMax=current,totalDamageAbsorbs=missing}) then
            local maximum=D.Read(fx.addition.GetMaximumHealth,fx.addition)
            if Usable(maximum) then return maximum end
        end
    end
    -- Without a native maximum calculator, retaining the existing native
    -- endpoint still combines successive losses without decoding their size.
    return held
end

function D.ColorUnitBar(bar,r,g,b)
    D.Method(bar,"SetStatusBarColor",r,g,b)
    local fx=bar.feedback;if not fx then return end
    local color=fx.defaultColor
    if D.Number(r) and D.Number(g) and D.Number(b) then color={r,g,b} end
    -- Only public color channels are mixed. Restricted colors stay in the
    -- native base bar; the overlay uses its public role/resource fallback.
    fx.trail:SetStatusBarColor(color[1]*0.6+0.4,color[2]*0.6+0.4,color[3]*0.6+0.4)
    fx.preview:SetStatusBarColor(color[1]*0.45,color[2]*0.45,color[3]*0.45)
    fx.inside:SetStatusBarColor(color[1]*0.45,color[2]*0.45,color[3]*0.45)
end

function D.CreateBarFeedback(row,bar,kind,color)
    local fx={row=row,bar=bar,kind=kind,snap=true,defaultColor=color}
    bar.feedback=fx;feedbacks[#feedbacks+1]=fx
    local clip=CreateFrame("Frame",nil,row);fx.clip=clip
    clip:SetFrameLevel(row:GetFrameLevel()+1);clip:SetAllPoints(bar)
    fx.canClip=D.Method(clip,"SetClipsChildren",true)
    local background=clip:CreateTexture(nil,"BACKGROUND");background:SetAllPoints()
    background:SetColorTexture(0.07,0.08,0.09,1)
    bar.background:Hide()
    fx.trail=EffectBar(clip,clip:GetFrameLevel()+1)
    fx.preview=EffectBar(clip,clip:GetFrameLevel()+2)
    bar:SetFrameLevel(clip:GetFrameLevel()+3)
    fx.inside=EffectBar(clip,clip:GetFrameLevel()+4)
    fx.shield=EffectBar(clip,clip:GetFrameLevel()+5)
    fx.shield:SetStatusBarColor(0.64,0.88,1,0.52)
    fx.text=CreateFrame("Frame",nil,row);fx.text:SetAllPoints(bar)
    fx.text:SetFrameLevel(clip:GetFrameLevel()+6)
    fx.trail:SetAllPoints(bar)
    fx.difference,fx.addition=PeakCalculators()
    D.ColorUnitBar(bar,unpack(color))
    if kind=="health" then
        local calculator=D.Read(CreateUnitHealPredictionCalculator)
        if not D.Secret(calculator) and calculator then
            fx.calculator=calculator
            D.Method(calculator,"SetIncomingHealClampMode",0)
            D.Method(calculator,"SetIncomingHealOverflowPercent",1)
            D.Method(calculator,"SetDamageAbsorbClampMode",2)
            D.Method(calculator,"SetHealAbsorbMode",0)
        end
    end
    return fx
end

function D.LayoutBarFeedback(bar,width,height,reverse,shown)
    local fx=bar.feedback;if not fx then return end
    fx.clip:SetShown(shown);fx.text:SetShown(shown)
    fx.trail:SetReverseFill(reverse)
    -- These anchors are configured outside combat. The client then follows
    -- the real fill texture, even when its width/value is restricted.
    local fill=D.Read(bar.GetStatusBarTexture,bar)
    fx.hasAnchors=false
    if D.Secret(fill) or not fill then return end
    for _,overlay in ipairs({fx.preview,fx.inside,fx.shield}) do
        overlay:ClearAllPoints();overlay:SetSize(width,height)
    end
    if reverse then
        fx.preview:SetPoint("TOPRIGHT",fill,"TOPLEFT",0,0)
        fx.inside:SetPoint("TOPLEFT",fill,"TOPLEFT",0,0)
        fx.shield:SetPoint("TOPLEFT",fill,"TOPLEFT",0,0)
    else
        fx.preview:SetPoint("TOPLEFT",fill,"TOPRIGHT",0,0)
        fx.inside:SetPoint("TOPRIGHT",fill,"TOPRIGHT",0,0)
        fx.shield:SetPoint("TOPRIGHT",fill,"TOPRIGHT",0,0)
    end
    fx.preview:SetReverseFill(reverse)
    fx.inside:SetReverseFill(not reverse);fx.shield:SetReverseFill(not reverse)
    fx.hasAnchors=true
end

local function PaintTrail(fx,maximum,amount,smooth)
    local ok=SetAmount(fx.trail,maximum,amount,smooth and 1 or 0)
    if not smooth then D.Method(fx.trail,"SetToTargetValue") end
    return ok
end

local function Clear(fx)
    Chunks.Reset(fx)
    fx.progressMode=nil;fx.chunkFallback=nil
    fx.snap=true;fx.publicMaximum=nil;fx.absorb=nil
    fx.lastPublic=nil;fx.changePending=nil;fx.holdUntil=nil
    if fx.regenText then fx.regenText:SetText("") end
    for _,bar in ipairs({fx.trail,fx.preview,fx.inside,fx.shield}) do
        bar:SetValue(0);D.Method(bar,"SetToTargetValue")
    end
end

local function Trail(fx,current,maximum)
    if not D.applied.barChanges then
        Chunks.Reset(fx)
        fx.trail:SetValue(0);fx.snap=true;fx.holdUntil=nil;fx.lastPublic=nil;fx.changePending=nil
        fx.progressMode=nil;fx.chunkFallback=nil
        return
    end
    local hold=D.applied.changeHold or D.defaults.changeHold
    local progressive=D.applied.progressiveChunks==true and hold>0
    if fx.progressMode~=progressive then
        fx.progressMode=progressive;fx.snap=true
    end
    if fx.snap then
        Chunks.Reset(fx)
        fx.chunkFallback=nil;fx.holdUntil=nil
    end
    local changed=fx.changePending==true
    if D.Number(current) and D.Number(fx.lastPublic) then changed=current~=fx.lastPublic end
    if progressive and (not fx.chunkFallback or (D.Number(current) and D.Number(maximum) and D.Number(fx.lastPublic))) then
        fx.chunkFallback=nil
        local mult=D.applied.chunkMultiplier or D.defaults.chunkMultiplier
        if Chunks.Update(fx,current,maximum,GetTime(),hold*mult,changed,PaintTrail) then
            fx.snap=false;fx.holdUntil=nil;fx.changePending=nil
            fx.lastPublic=D.Number(current) and current or nil
            return
        end
        Chunks.Reset(fx)
        fx.chunkFallback=true
    end
    if fx.snap then
        SetAmount(fx.trail,maximum,current)
        D.Method(fx.trail,"SetToTargetValue");fx.snap=false;fx.holdUntil=nil
    elseif changed then
        if hold>0 then
            -- Keep the displayed peak, including a partially eased chunk.
            -- The real bar moves underneath it, so later losses enlarge this
            -- same region instead of creating separate animations.
            SetAmount(fx.trail,maximum,Peak(fx,current))
            D.Method(fx.trail,"SetToTargetValue")
            fx.holdUntil=GetTime()+hold
        else
            SetAmount(fx.trail,maximum,current,1);fx.holdUntil=nil
        end
    end
    fx.lastPublic=nil
    if D.Number(current) then fx.lastPublic=current end
    fx.changePending=nil
end
function D.TickBarFeedback()
    local now
    for i=1,#feedbacks do
        local fx=feedbacks[i]
        local hasChunks=fx.chunks and #fx.chunks>0
        if hasChunks or fx.holdUntil then
            if not now then now=GetTime() end
            if hasChunks and not Chunks.Tick(fx,now,PaintTrail) then
                Chunks.Reset(fx)
                fx.chunkFallback=true
                local _,maximum=D.Read(fx.bar.GetMinMaxValues,fx.bar)
                PaintTrail(fx,maximum,D.Read(fx.bar.GetValue,fx.bar),true)
            end
            if fx.holdUntil and now>=fx.holdUntil then
                fx.holdUntil=nil
                -- Read directly from the real native bar at release. No secret
                -- pool values are cached in Lua or used to calculate a delta.
                local _,maximum=D.Read(fx.bar.GetMinMaxValues,fx.bar)
                local current=D.Read(fx.bar.GetValue,fx.bar)
                SetAmount(fx.trail,maximum,current,1)
            end
        end
    end
end
function D.ResetBarFeedback(unit,kind)
    for _,fx in ipairs(feedbacks) do
        if (not unit or fx.row.unit==unit) and (not kind or fx.kind==kind) then Clear(fx) end
    end
end

local function HealValues(fx)
    local incoming,absorb
    local calculator=fx.calculator
    if calculator and type(UnitGetDetailedHealPrediction)=="function" then
        local ok=pcall(UnitGetDetailedHealPrediction,fx.row.unit,"player",calculator)
        if ok then
            incoming=D.Read(calculator.GetIncomingHeals,calculator)
            absorb=D.Read(calculator.GetTotalDamageAbsorbs,calculator)
        end
    end
    if not Usable(incoming) then incoming=D.Read(UnitGetIncomingHeals,fx.row.unit) end
    if not Usable(absorb) then absorb=D.Read(UnitGetTotalAbsorbs,fx.row.unit) end
    return incoming,absorb
end

-- Returns only a cost for the requested resource and an eligible cost entry.
-- Hidden costs may be handed to a display sink, never compared or calculated.
local function SpellCost(spell,powerType)
    if not D.Present(spell) or not D.Number(powerType) or not C_Spell or type(C_Spell.GetSpellPowerCost)~="function" then return end
    local ok,costs=pcall(C_Spell.GetSpellPowerCost,spell)
    if not ok or D.Secret(costs) then return end
    if costs==nil then return 0,0 end
    if type(costs)~="table" then return end
    for _,info in ipairs(costs) do
        if D.Secret(info) or type(info)~="table" or D.Secret(info.type) then return end
        if D.Number(info.type) and info.type==powerType then
            local aura,hasAura=info.requiredAuraID,info.hasRequiredAura
            if D.Secret(aura) or D.Secret(hasAura) then return end
            if not D.Number(aura) or aura==0 or hasAura==true then
                if Usable(info.cost) then return info.cost,info.costPerSec end
                return
            end
        end
    end
    return 0,0
end
local function RememberManaCast(guid,spell)
    if not D.String(guid) or manaCasts[guid] then return end
    local cost=SpellCost(spell,0)
    local entry={at=GetTime(),known=D.Number(cost)}
    -- Cache public pre-cast costs only. This preserves free-cast procs when
    -- their aura disappears before SUCCEEDED, without retaining secrets.
    if entry.known then entry.cost=cost end
    manaCasts[guid]=entry;manaCastOrder[#manaCastOrder+1]=guid
    if #manaCastOrder>12 then manaCasts[table.remove(manaCastOrder,1)]=nil end
end
local function CurrentCost(unit)
    if not OwnUnit(unit) then return end
    local name,_,_,startMS,endMS,_,_,_,spell=D.Read(UnitCastingInfo,"player")
    if not D.Present(name) then return end
    if D.Number(startMS) and D.Number(endMS) and endMS<=startMS then return end
    local powerType=D.Read(UnitPowerType,"player")
    local cost,perSecond=SpellCost(spell,powerType)
    if D.Secret(perSecond) or D.Number(perSecond) and perSecond>0 then return end
    return cost
end

local function NoteSpend()
    lastManaSpend=GetTime();manaBlockedUntil=lastManaSpend+5;manaUnknownUntil=nil
end
local function ActiveChannelDrainsMana()
    local name,_,_,_,_,_,_,spell=D.Read(UnitChannelInfo,"player")
    if not D.Present(name) then return false end
    local cost,perSecond=SpellCost(spell,0)
    return (D.Number(cost) and cost>0) or (D.Number(perSecond) and perSecond>0)
end
function D.ObserveBarRegeneration()
    local dead=D.Bool(D.Read(UnitIsDeadOrGhost,"player"),nil)
    if dead==true then
        wasDead=true;lastMana=nil;manaUnknownUntil=nil;manaBlockedUntil=nil;lastManaSpend=nil
        return
    elseif wasDead and dead==false then
        wasDead=false;manaUnknownUntil=GetTime()+5
    end
    local mana=D.Read(UnitPower,"player",0)
    if D.Number(mana) then
        if lastMana and mana<lastMana then
            local now=GetTime()
            if not lastManaSpend or now-lastManaSpend>0.5 then
                if ActiveChannelDrainsMana() then NoteSpend()
                else manaUnknownUntil=now+5 end
            end
        end
        lastMana=mana
    else lastMana=nil end
end
local function SelectRate(normal,reduced,state)
    if state==true then if Usable(reduced) then return reduced end;return end
    if state==false then if Usable(normal) then return normal end;return end
    if D.Number(normal) and D.Number(reduced) and normal==reduced then return normal end
end
local function Regeneration(fx)
    if not D.applied.regenText or fx.row.compact or not OwnUnit(fx.row.unit) then return nil,false end
    local dead=D.Bool(D.Read(UnitIsDeadOrGhost,"player"),nil)
    if fx.kind=="health" then
        if type(GetHealthRegen)~="function" then return nil,false end
        if dead==true then return 0,true end
        local normal,reduced=D.Read(GetHealthRegen)
        if dead==nil then return nil,true end
        return SelectRate(normal,reduced,playerCombat),true
    end
    local powerType=D.Read(UnitPowerType,"player")
    if not D.Number(powerType) then return nil,false end
    local api=powerType==0 and GetManaRegen or GetPowerRegen
    if type(api)~="function" then return nil,false end
    if dead==true then return 0,true end
    local normal,reduced=D.Read(api)
    if dead==nil then return nil,true end
    if powerType~=0 then return SelectRate(normal,reduced,false),true end
    normal,reduced=D.CorrectManaRegen(normal,reduced)
    local now=GetTime()
    if manaBlockedUntil and now<manaBlockedUntil or ActiveChannelDrainsMana() then
        return SelectRate(normal,reduced,true),true
    elseif manaUnknownUntil and now<manaUnknownUntil then
        return SelectRate(normal,reduced,nil),true
    end
    return SelectRate(normal,reduced,false),true
end

local function Text(font,current,maximum,shield)
    local pieces,args={},{}
    local function Number(value)
        if D.Secret(value) then pieces[#pieces+1]="%d";args[#args+1]=value
        else pieces[#pieces+1]=D.Commas(value) end
    end
    Number(current);pieces[#pieces+1]=" / ";Number(maximum)
    if D.Secret(shield) then
        if not shieldFormatter and C_StringUtil then
            local formatter=D.Read(C_StringUtil.CreateNumericRuleFormatter)
            if not D.Secret(formatter) and formatter and D.Method(formatter,"SetBreakpoints",{{threshold=0,format=""},{threshold=1,format=" +%d"}}) then
                shieldFormatter=formatter
            end
        end
        local suffix=shieldFormatter and D.Read(shieldFormatter.FormatNumber,shieldFormatter,shield)
        if D.Present(suffix) then pieces[#pieces+1]="%s";args[#args+1]=suffix
        else pieces[#pieces+1]=" +%d";args[#args+1]=shield end
    elseif D.Number(shield) and shield>0 then
        pieces[#pieces+1]=" +"..D.Commas(shield)
    end
    local format=table.concat(pieces)
    if #args==0 then font:SetText(format)
    elseif not D.Method(font,"SetFormattedText",format,unpack(args)) then font:SetText("-- / --") end
end
local function RegenText(font,regen,shown)
    if not font then return end
    if not shown then font:SetText("")
    elseif D.Secret(regen) then
        if not D.Method(font,"SetFormattedText","(+%.1f/s)",regen) then font:SetText("(--/s)") end
    elseif D.Number(regen) then font:SetText(string.format("(+%.1f/s)",regen))
    else font:SetText("(--/s)") end
end

function D.UpdateBarFeedback(bar,font,current,maximum)
    local fx=bar.feedback;if not fx then return end
    if not Usable(current) or not Usable(maximum) then Clear(fx);return end
    if D.Number(maximum) and maximum<=0 then Clear(fx);return end
    if D.Number(maximum) then
        if fx.publicMaximum and fx.publicMaximum~=maximum then fx.snap=true end
        fx.publicMaximum=maximum
    end
    Trail(fx,current,maximum)
    local shield
    if fx.kind=="health" then
        local incoming,absorb=HealValues(fx)
        if D.applied.healPreview then SetAmount(fx.preview,maximum,incoming)
        else fx.preview:SetValue(0) end
        if D.applied.shields then shield=absorb;SetAmount(fx.shield,maximum,absorb)
        else fx.shield:SetValue(0) end
        fx.inside:SetValue(0)
    else
        local cost
        if D.applied.costPreview then cost=CurrentCost(fx.row.unit) end
        if Usable(cost) then SetAmount(fx.inside,maximum,cost)
        else fx.inside:SetValue(0) end
        fx.preview:SetValue(0);fx.shield:SetValue(0)
    end
    if not fx.canClip or not fx.hasAnchors then
        fx.preview:SetValue(0);fx.inside:SetValue(0);fx.shield:SetValue(0)
    end
    local regen,showRegen=Regeneration(fx)
    Text(font,current,maximum,shield)
    RegenText(fx.regenText,regen,showRegen)
end

function D.FeedbackEvent(event,unit,castGUID,spellID,sentSpellID)
    D.ManaRegenEvent(event,unit)
    if event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_LOGIN" then
        lastMana=nil;manaUnknownUntil=GetTime()+5;manaBlockedUntil=nil;lastManaSpend=nil;wasDead=false
        playerCombat=D.Bool(D.Read(UnitAffectingCombat,"player"),D.InCombat())
        manaCasts,manaCastOrder={},{}
        D.ResetBarFeedback()
    elseif event=="PLAYER_REGEN_DISABLED" then playerCombat=true
    elseif event=="PLAYER_REGEN_ENABLED" then playerCombat=false
    elseif event=="PLAYER_TARGET_CHANGED" then
        D.ResetBarFeedback("target");D.ResetBarFeedback("targettarget")
    elseif event=="UNIT_TARGET" and (not D.String(unit) or unit=="target") then
        D.ResetBarFeedback("targettarget")
    elseif event=="UNIT_MAXHEALTH" then
        D.ResetBarFeedback(D.String(unit) and unit or nil,"health")
    elseif event=="UNIT_MAXPOWER" or event=="UNIT_DISPLAYPOWER" then
        D.ResetBarFeedback(D.String(unit) and unit or nil,"power")
    elseif event=="UNIT_HEALTH" or event=="UNIT_POWER_UPDATE" or event=="UNIT_POWER_FREQUENT" then
        local kind=event=="UNIT_HEALTH" and "health" or "power"
        for _,fx in ipairs(feedbacks) do
            if fx.kind==kind and (not D.String(unit) or unit==fx.row.unit or
                D.Bool(D.Read(UnitIsUnit,unit,fx.row.unit),false)) then
                local _,token=D.Read(UnitPowerType,fx.row.unit)
                -- Power events also include changes to secondary resources.
                if kind=="health" or not D.String(castGUID) or not D.String(token) or castGUID==token then
                    fx.changePending=true
                end
            end
        end
    elseif event=="UNIT_SPELLCAST_SENT" and D.String(unit) and unit=="player" then
        -- SENT includes an extra target-name argument ahead of the cast GUID.
        RememberManaCast(spellID,sentSpellID)
    elseif event=="UNIT_SPELLCAST_START" and D.String(unit) and unit=="player" then
        RememberManaCast(castGUID,spellID)
    elseif event=="UNIT_SPELLCAST_SUCCEEDED" and D.String(unit) and unit=="player" then
        local entry
        if D.String(castGUID) then entry=manaCasts[castGUID];manaCasts[castGUID]=nil end
        local cost
        if entry and GetTime()-entry.at<120 then
            if entry.known then cost=entry.cost end
        else cost=SpellCost(spellID,0) end
        if D.Number(cost) and cost>0 then NoteSpend()
        elseif not D.Number(cost) then manaUnknownUntil=GetTime()+5 end
    elseif (event=="UNIT_SPELLCAST_FAILED" or event=="UNIT_SPELLCAST_INTERRUPTED") and D.String(unit) and unit=="player" then
        if D.String(castGUID) then manaCasts[castGUID]=nil end
    elseif event=="UNIT_SPELLCAST_CHANNEL_START" and D.String(unit) and unit=="player" and ActiveChannelDrainsMana() then
        NoteSpend()
    end
end
