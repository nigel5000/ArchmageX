local _, _AMX = ...; local D = _AMX and _AMX.Module and _AMX.Module("DoubleTargetFrame") or _AMX

-- UNIT_COMBAT describes the victim, not the attacker. Watch the target's
-- victim, never damage RECEIVED by the target, to estimate outgoing swings.
-- No player-swing event, health delta or fabricated repeating cycle is used.
local misses={MISS=true,DODGE=true,PARRY=true,BLOCK=true}

function D.ClearSwing()
    local bar=D.swing;if not bar then return end
    bar.last=nil;bar.previous=nil;bar.interval=nil;bar.speed=nil
    bar.guid=nil;bar.victimGUID=nil;bar:SetValue(0)
    D.PaintPercent(bar.percent,0)
end

local function Ready()
    return D.swing and D.applied and D.applied.enabled and D.applied.swing
        and D.Exists("target")
        and D.Bool(D.Read(UnitCanAttack,"player","target"),true)
        and not D.Bool(D.Read(UnitIsDeadOrGhost,"target"),false)
        and not D.Bool(D.Read(UnitIsDeadOrGhost,"player"),false)
end

function D.RefreshSwing()
    if not D.swing then return end
    if not Ready() then D.ClearSwing();return end
    local bar=D.swing
    local guid=D.Read(UnitGUID,"target")
    local victim=D.Read(UnitGUID,"targettarget")
    if (D.String(guid) and bar.guid and bar.guid~=guid)
        or (D.String(victim) and bar.victimGUID and bar.victimGUID~=victim) then
        D.ClearSwing()
    end
    if D.String(guid) then bar.guid=guid end
    if D.String(victim) then bar.victimGUID=victim end
    local speed=D.Read(UnitAttackSpeed,"target")
    if D.Number(speed) and speed>=0.2 and speed<=10 then
        -- Preserve the fraction already elapsed when haste changes the speed.
        if bar.last and bar.interval and bar.interval~=speed then
            local now=GetTime()
            bar.last=now-math.max(0,now-bar.last)*speed/bar.interval
        end
        bar.speed=speed;bar.interval=speed
    else
        bar.speed=nil
    end
end

function D.ObserveSwing(unit,event,flags,amount,school)
    if not Ready() or not D.String(unit) or not D.String(event) then return end
    -- A player event is useful only while the target is attacking the player.
    -- targettarget also supports a pet or party member when that token emits
    -- feedback. Reject hidden identity results instead of testing their value.
    if unit~="targettarget" then
        local matches=D.Read(UnitIsUnit,unit,"targettarget")
        if not D.Bool(matches,false) then return end
    end
    if not D.Number(school) then return end
    if event=="WOUND" then
        if school~=1 then return end
    elseif not misses[event] or (school~=1 and school~=0) then
        return
    end
    -- School 0 is accepted only for explicit melee avoidance, never damage.
    -- The amount and flags may be restricted; neither is inspected or saved.
    D.RefreshSwing()
    local bar=D.swing
    local now=GetTime()
    local delta=bar.previous and now-bar.previous
    -- Suppress alias duplicates and very fast overlapping/offhand feedback.
    local debounce=bar.interval and math.max(0.15,bar.interval*0.3) or 0.3
    if delta and delta<debounce then return end
    if not bar.speed and delta and delta>=0.4 and delta<=10 then
        bar.interval=delta
    end
    bar.previous=now
    bar.last=bar.interval and now or nil
    bar:SetValue(0)
    D.PaintPercent(bar.percent,0)
end

function D.TickSwing()
    local bar=D.swing
    if not bar or not bar.last or not bar.interval then return end
    local elapsed=math.max(0,GetTime()-bar.last)
    if elapsed>math.max(4,bar.interval*2) then D.ClearSwing();return end
    -- Fill left to right towards the next expected swing. Hold at full until
    -- another observed attack; never invent a swing when the timer expires.
    local fraction=math.min(1,elapsed/bar.interval)
    bar:SetValue(fraction);D.PaintPercent(bar.percent,fraction*100)
end

function D.CreateSwing()
    local bar=D.Bar(D.root);D.swing=bar
    bar:SetStatusBarColor(0.76,0.76,0.76,1);bar:SetReverseFill(false)
    bar.background:SetColorTexture(D.UI.C.well[1],D.UI.C.well[2],D.UI.C.well[3],1)
    bar.percent=D.Font(bar,9)
    D.PaintPercent(bar.percent,0)
    local listener=CreateFrame("Frame");D.swingListener=listener
    listener:SetScript("OnEvent",function(_,_,...) D.ObserveSwing(...) end)
    -- Some clients accept the player token but not the target-of-target alias.
    local ok=D.Method(listener,"RegisterUnitEvent","UNIT_COMBAT","player","targettarget")
    if not ok then D.Method(listener,"RegisterUnitEvent","UNIT_COMBAT","player") end
end
