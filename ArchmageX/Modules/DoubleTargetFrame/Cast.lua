local _, _AMX = ...; local D = _AMX and _AMX.Module and _AMX.Module("DoubleTargetFrame") or _AMX

function D.CreateCast()
    local slot=CreateFrame("Frame",nil,D.root);D.cast=slot;D.Panel(slot,1)
    slot.timerBar=D.Bar(slot,"DoubleTargetFrameTargetCastTimer")
    slot.numericBar=D.Bar(slot,"DoubleTargetFrameTargetCastNumeric")
    for _,bar in ipairs({slot.timerBar,slot.numericBar}) do
        bar:SetPoint("TOPLEFT",1,-1);bar:SetPoint("BOTTOMRIGHT",-1,1)
        bar:SetStatusBarColor(0.82,0.62,0.20);bar:SetReverseFill(false);bar:Hide()
    end
    slot.overlay=CreateFrame("Frame",nil,slot)
    slot.overlay:SetAllPoints();slot.overlay:SetFrameLevel(slot.numericBar:GetFrameLevel()+2)
    slot.icon=slot.overlay:CreateTexture(nil,"ARTWORK");slot.icon:SetSize(16,16)
    slot.icon:SetPoint("LEFT",1,0);slot.icon:SetTexCoord(0.07,0.93,0.07,0.93)
    slot.idle=D.Font(slot.overlay,10,{0.48,0.53,0.60})
    slot.idle:SetPoint("RIGHT",-6,0);slot.idle:SetJustifyH("RIGHT");slot.idle:SetText("Target Cast · Idle")
    slot.name=D.Font(slot.overlay,10);slot.name:SetPoint("RIGHT",-73,0);slot.name:SetJustifyH("RIGHT")
    slot.time=D.Font(slot.overlay,10);slot.time:SetPoint("RIGHT",-5,0);slot.time:SetJustifyH("RIGHT")
    slot.percent=D.Font(slot.overlay,10)
    -- Let the client format secret remaining time directly into the font string.
    -- Binding configuration contains only our public format, never combat data.
    if C_DurationUtil and C_StringUtil then
        local binding=D.Read(C_DurationUtil.CreateDurationTextBinding)
        local formatter=D.Read(C_StringUtil.CreateNumericRuleFormatter)
        if D.Present(binding) and not D.Secret(binding) and D.Present(formatter) and not D.Secret(formatter) then
            local rules=D.Method(formatter,"SetBreakpoints",{{threshold=0,min=0,format="%.2fs"}})
            local fontOK=D.Method(binding,"SetFontString",slot.time)
            local formatOK=D.Method(binding,"SetFormatter",formatter)
            if rules and fontOK and formatOK then
                slot.binding=binding
                D.Method(binding,"SetUpdateInterval",0.01)
                D.Method(binding,"SetExpiredText","0.00s")
                D.Method(binding,"SetZeroDurationText","")
                D.Method(binding,"Disable")
            end
        end
    end
    D.ClearCast()
end
function D.ClearCast()
    local slot=D.cast;if not slot then return end
    if slot.binding then D.Method(slot.binding,"Disable") end
    slot.timeBound=false
    slot.active=false;slot.mode=nil;slot.start=nil;slot.finish=nil
    slot.duration=nil;D.PaintPercent(slot.percent,0)
    slot.timerBar:Hide();slot.numericBar:Hide();slot.icon:Hide();slot.name:Hide();slot.time:Hide();slot.idle:Show()
end
local function RemainingText(slot)
    if not slot.active then return end
    D.PaintCastPercent(slot.percent,slot.duration,slot.start,slot.finish)
    if D.Number(slot.finish) then
        local remaining=math.max(0,slot.finish-GetTime())
        if not slot.timeBound then slot.time:SetText(string.format("%.2fs",remaining)) end
        if slot.mode=="public" then
            slot.numericBar:SetValue(math.max(0,GetTime()-slot.start))
        end
    elseif slot.timeBound then return
    elseif slot.mode=="native" then slot.time:SetText("--.--s")
    else slot.time:SetText("--.--s") end
end
function D.UpdateCast()
    local slot=D.cast
    if not slot or not D.applied.cast or not D.Exists("target") then D.ClearCast();return end
    local name,_,icon,startMS,endMS,_,_,locked=D.Read(UnitCastingInfo,"target")
    local channel=false
    if not D.Present(name) then
        name,_,icon,startMS,endMS,_,locked=D.Read(UnitChannelInfo,"target")
        channel=true
    end
    if not D.Present(name) then D.ClearCast();return end
    if slot.binding then D.Method(slot.binding,"Disable") end
    slot.timeBound=false
    slot.active=true;slot.channel=channel;slot.start=nil;slot.finish=nil
    slot.duration=nil
    slot.idle:Hide();slot.name:Show();slot.time:Show();slot.icon:Show()
    if not D.Method(slot.name,"SetText",name) then slot.name:SetText("Target Cast") end
    D.Method(slot.icon,"SetTexture",icon)
    local r,g,b=0.82,0.62,0.20
    if D.Bool(locked,false) then r,g,b=0.48,0.51,0.57
    elseif channel then r,g,b=0.27,0.67,0.82 end
    slot.timerBar:SetStatusBarColor(r,g,b);slot.numericBar:SetStatusBarColor(r,g,b)
    if D.Number(startMS) and D.Number(endMS) and endMS>startMS then
        slot.start=startMS/1000;slot.finish=endMS/1000
    end
    local duration=D.Read(channel and UnitChannelDuration or UnitCastingDuration,"target")
    local direction=0
    if Enum and Enum.StatusBarTimerDirection then
        direction=Enum.StatusBarTimerDirection.ElapsedTime
    end
    -- A secret duration is passed straight to the status bar. No methods are
    -- called on it, and no secret timestamps are subtracted or compared.
    if D.Present(duration) and D.Method(slot.timerBar,"SetTimerDuration",duration,0,direction) then
        slot.mode="native";slot.numericBar:Hide();slot.timerBar:Show()
        if not D.Secret(duration) then slot.duration=duration end
        if slot.binding and D.Method(slot.binding,"SetDuration",duration) and D.Method(slot.binding,"Enable") then
            slot.timeBound=true;D.Method(slot.binding,"UpdateFontString")
        end
    elseif slot.start and slot.finish then
        slot.mode="public";slot.timerBar:Hide();slot.numericBar:Show()
        slot.numericBar:SetMinMaxValues(0,slot.finish-slot.start)
    else
        slot.mode="unavailable";slot.timerBar:Hide();slot.numericBar:Hide()
    end
    RemainingText(slot)
end
function D.TickCast()
    if D.cast then RemainingText(D.cast) end
end
