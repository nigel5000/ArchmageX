local _, _AMX = ...; local D = _AMX and _AMX.Module and _AMX.Module("DoubleTargetFrame") or _AMX

-- A separate column outside the fill keeps totals and regeneration readable.
D.percentWidth, D.percentGap = 36, 8

function D.LayoutPercent(font, bar, height, extraOffset)
    font:ClearAllPoints()
    font:SetPoint("LEFT",bar,"RIGHT",D.percentGap+(extraOffset or 0),0)
    font:SetJustifyH("LEFT");font:SetSize(D.percentWidth,math.max(12,height))
end

function D.PaintPercent(font, value)
    if D.Secret(value) then
        -- Only the native font-string sink formats a restricted percentage.
        if D.Method(font,"SetFormattedText","%.0f%%",value) then return true end
    elseif D.Number(value) then
        font:SetFormattedText("%.0f%%",math.max(0,math.min(100,value)))
        return true
    end
    font:SetText("--%")
    return false
end

local percentCurve
local function ScaleTo100()
    if CurveConstants and CurveConstants.ScaleTo100 then return CurveConstants.ScaleTo100 end
    if percentCurve then return percentCurve end
    local curve=C_CurveUtil and D.Read(C_CurveUtil.CreateCurve)
    if not D.Present(curve) or D.Secret(curve) then return end
    if Enum and Enum.LuaCurveType then D.Method(curve,"SetType",Enum.LuaCurveType.Linear) end
    if D.Method(curve,"AddPoint",0,0) and D.Method(curve,"AddPoint",1,100) then
        percentCurve=curve
        return curve
    end
end

function D.PaintUnitPercent(font, unit, kind, current, maximum)
    if D.Number(current) and D.Number(maximum) and maximum>0 then
        return D.PaintPercent(font,current/maximum*100)
    end
    if D.Number(maximum) and maximum<=0 then return D.PaintPercent(font,nil) end
    local curve=ScaleTo100()
    local value
    if curve then
        if kind=="health" then value=D.Read(UnitHealthPercent,unit,true,curve)
        else value=D.Read(UnitPowerPercent,unit,nil,false,curve) end
    end
    -- No arithmetic or Lua string formatting on restricted pool values.
    return D.PaintPercent(font,value)
end

function D.PaintCastPercent(font, duration, startTime, endTime)
    if D.Present(duration) and not D.Secret(duration) then
        local curve=ScaleTo100()
        if curve then
            local ok,value=D.Method(duration,"EvaluateElapsedPercent",curve)
            if ok and D.Present(value) and D.PaintPercent(font,value) then return end
        end
        local ok,fraction=D.Method(duration,"GetElapsedPercent")
        if ok and D.Number(fraction) then D.PaintPercent(font,fraction*100);return end
    end
    if D.Number(startTime) and D.Number(endTime) and endTime>startTime then
        D.PaintPercent(font,(GetTime()-startTime)/(endTime-startTime)*100)
    else D.PaintPercent(font,nil) end
end
