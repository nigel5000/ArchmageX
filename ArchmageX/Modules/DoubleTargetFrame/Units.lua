local _, _AMX = ...; local D = _AMX and _AMX.Module and _AMX.Module("DoubleTargetFrame") or _AMX

local function TooltipEnter(self)
    if not GameTooltip then return end
    GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
    if D.Method(GameTooltip,"SetUnit",self.unit) then GameTooltip:Show() end
end
local function PaintText(font, value, fallback)
    if D.Present(value) and D.Method(font,"SetText",value) then return end
    font:SetText(fallback or "--")
end
function D.PaintValues(bar, text, current, maximum)
    if D.Secret(current) or D.Secret(maximum) then
        -- Supported display sinks can accept secrets. Never compare, format in Lua,
        -- save, or derive a percentage from these values.
        bar._lastCur, bar._lastMax = nil, nil
        local rangeOK=D.Method(bar,"SetMinMaxValues",0,maximum)
        local valueOK=D.Method(bar,"SetValue",current)
        local textOK=D.Method(text,"SetFormattedText","%d / %d",current,maximum)
        if rangeOK and valueOK and textOK then return true end
    elseif D.Number(current) and D.Number(maximum) and maximum>0 then
        if bar._lastCur==current and bar._lastMax==maximum then return true end
        bar._lastCur, bar._lastMax = current, maximum
        bar:SetMinMaxValues(0,maximum);bar:SetValue(math.max(0,current))
        text:SetText(D.Commas(current).." / "..D.Commas(maximum))
        return true
    end
    bar._lastCur, bar._lastMax = nil, nil
    bar:SetMinMaxValues(0,1);bar:SetValue(0);text:SetText("-- / --")
    return false
end
local function SecureButton(name, unit, parent)
    local button=CreateFrame("Button",name,parent,"SecureUnitButtonTemplate")
    button.unit=unit;button:RegisterForClicks("AnyUp")
    button:SetAttribute("unit",unit);button:SetAttribute("*type1","target");button:SetAttribute("*type2","togglemenu")
    button:SetScript("OnEnter",TooltipEnter)
    button:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
    RegisterUnitWatch(button)
    return button
end
function D.MakeUnit(unit, suffix, compact)
    local row=SecureButton("DoubleTargetFrame"..suffix,unit,D.root)
    row.compact=compact
    if compact then row.portraitFrame=CreateFrame("Frame",nil,row)
    else row.portraitFrame=SecureButton("DoubleTargetFrame"..suffix.."Portrait",unit,D.root) end
    row.portraitHolder=CreateFrame("Frame",nil,row.portraitFrame);D.Panel(row.portraitHolder,1)
    row.portrait=row.portraitHolder:CreateTexture(nil,"ARTWORK")
    row.portrait:SetPoint("TOPLEFT",1,-1);row.portrait:SetPoint("BOTTOMRIGHT",-1,1)
    row.portrait:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
    -- Crop inside the inscribed square of the usual round portrait texture.
    row.portrait:SetTexCoord(0.15,0.85,0.15,0.85)
    row.role=D.Font(row,compact and 8 or 9,{0.58,0.64,0.71})
    row.role:SetText(unit=="player" and "YOU" or unit=="target" and "TARGET" or "TARGET OF TARGET")
    row.name=D.Font(row.portraitFrame,compact and 10 or 11)
    row.info=D.Font(row.portraitFrame,compact and 8 or 9,{0.68,0.73,0.80});row.info:SetJustifyH("RIGHT")
    row.health=D.Bar(row,"DoubleTargetFrame"..suffix.."Health")
    local healthColor=unit=="player" and {0.18,0.65,0.43} or {0.78,0.25,0.23}
    row.healthFeedback=D.CreateBarFeedback(row,row.health,"health",healthColor)
    row.healthText=D.Font(row.healthFeedback.text,compact and 10 or 12)
    row.healthRegen=D.Font(row.healthFeedback.text,compact and 10 or 12)
    row.healthFeedback.regenText=row.healthRegen
    row.healthPercent=D.Font(row.health,compact and 9 or 11)
    row.power=D.Bar(row,"DoubleTargetFrame"..suffix.."Power")
    row.powerFeedback=D.CreateBarFeedback(row,row.power,"power",{0.2,0.45,0.95})
    row.powerText=D.Font(row.powerFeedback.text,9)
    row.powerRegen=D.Font(row.powerFeedback.text,9)
    row.powerFeedback.regenText=row.powerRegen
    row.powerPercent=D.Font(row.power,10)
    -- These are secure unit buttons. Unit watches handle target changes in combat.
    return row
end
function D.LayoutUnit(row, y)
    local small,right=row.compact,row.unit~="player"
    local edge=right and "RIGHT" or "LEFT"
    local anchor="TOP"..edge
    local layout=D.geometry
    local barWidth=layout.barWidth-(small and 30 or 0)
    local barHeight=small and 12 or D.db.barHeight
    row:ClearAllPoints();row:SetPoint("TOPLEFT",D.root,"TOPLEFT",layout.barLeft,y)
    row:SetSize(layout.barWidth,small and 28 or barHeight+(D.db.power and layout.powerHeight+layout.powerGap or 0))
    row.role:SetShown(small)
    row.name:ClearAllPoints();row.name:SetJustifyH(edge)
    row.info:ClearAllPoints();row.info:SetJustifyH(edge)
    if small then
        row.portraitFrame:ClearAllPoints();row.portraitFrame:SetPoint("TOPRIGHT",0,-1)
        row.portraitFrame:SetSize(24,24)
        row.portraitHolder:ClearAllPoints();row.portraitHolder:SetPoint("TOPRIGHT");row.portraitHolder:SetSize(24,24)
        row.role:ClearAllPoints();row.role:SetPoint("TOPLEFT",0,0);row.role:SetText("ToT")
        row.role:SetSize(24,12);row.role:SetJustifyH("LEFT")
        row.name:SetPoint("TOPRIGHT",row,"TOPRIGHT",-30,0);row.name:SetSize(barWidth-100,12)
        row.info:SetPoint("TOPLEFT",row,"TOPLEFT",28,0);row.info:SetSize(68,12)
    end
    row.health:ClearAllPoints();row.health:SetPoint("TOPLEFT",0,small and -14 or 0)
    row.health:SetSize(barWidth,barHeight)
    row.health:SetReverseFill(right)
    D.LayoutPercent(row.healthPercent,row.health,barHeight,small and 30 or 0)
    -- Independent columns keep the pool total left-aligned and regeneration
    -- right-aligned, including on the target's reverse-fill bars.
    local regenWidth=not small and D.db.regenText and math.min(96,math.floor(barWidth*0.3)) or 0
    local valueWidth=math.max(20,barWidth-10-(regenWidth>0 and regenWidth+6 or 0))
    row.healthText:ClearAllPoints();row.healthText:SetPoint("LEFT",row.health,"LEFT",5,0)
    row.healthText:SetJustifyH("LEFT");row.healthText:SetSize(valueWidth,barHeight)
    row.healthRegen:ClearAllPoints();row.healthRegen:SetPoint("RIGHT",row.health,"RIGHT",-5,0)
    row.healthRegen:SetJustifyH("RIGHT");row.healthRegen:SetSize(math.max(1,regenWidth),barHeight)
    row.power:ClearAllPoints();row.power:SetPoint("TOPLEFT",row.health,"BOTTOMLEFT",0,-layout.powerGap)
    row.power:SetSize(barWidth,layout.powerHeight);row.power:SetReverseFill(right)
    D.LayoutPercent(row.powerPercent,row.power,layout.powerHeight)
    row.powerText:ClearAllPoints();row.powerText:SetPoint("LEFT",row.power,"LEFT",5,0)
    row.powerText:SetJustifyH("LEFT");row.powerText:SetSize(valueWidth,layout.powerHeight)
    row.powerRegen:ClearAllPoints();row.powerRegen:SetPoint("RIGHT",row.power,"RIGHT",-5,0)
    row.powerRegen:SetJustifyH("RIGHT");row.powerRegen:SetSize(math.max(1,regenWidth),layout.powerHeight)
    row.power:SetShown(not small and D.db.power)
    D.LayoutBarFeedback(row.health,barWidth,barHeight,right,true)
    D.LayoutBarFeedback(row.power,barWidth,layout.powerHeight,right,not small and D.db.power)
end
function D.LayoutMainPortrait(row)
    -- Fill the side space above the aura boxes without changing bar positions
    -- or growing the window. Both secure portrait buttons use the same sizes.
    local layout=D.geometry
    local right=row.unit~="player"
    local anchor=right and "TOPRIGHT" or "TOPLEFT"
    local nameSize=layout.sideWidth<88 and 12 or 14
    local infoSize=layout.sideWidth<88 and 10 or 11
    local nameHeight,infoHeight=nameSize+3,infoSize+3
    local textHeight=4+nameHeight+2+infoHeight
    local available=math.max(76,layout.top-layout.auraTop-6)
    local size=math.max(40,math.min(layout.sideWidth,available-textHeight))
    row.portraitFrame:ClearAllPoints()
    row.portraitFrame:SetPoint(anchor,D.root,anchor,right and -8 or 8,layout.top)
    row.portraitFrame:SetSize(layout.sideWidth,size+textHeight)
    row.portraitHolder:ClearAllPoints();row.portraitHolder:SetPoint(anchor)
    row.portraitHolder:SetSize(size,size)
    row.name:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF",nameSize,"")
    row.name:ClearAllPoints();row.name:SetPoint(anchor,0,-size-4)
    row.name:SetSize(layout.sideWidth,nameHeight)
    row.info:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF",infoSize,"")
    row.info:ClearAllPoints();row.info:SetPoint(anchor,0,-size-4-nameHeight-2)
    row.info:SetSize(layout.sideWidth,infoHeight)
end
local CLASSIFICATION_LABELS = {elite="Elite",rare="Rare",rareelite="Rare Elite",worldboss="Boss"}
local function Info(unit)
    local level=D.Read(UnitLevel,unit)
    local levelText=D.Number(level) and (level>0 and tostring(level) or "??") or "??"
    local kind,classFile=D.Read(UnitClass,unit)
    local player=D.Read(UnitIsPlayer,unit)
    if not D.Bool(player,false) then kind=D.Read(UnitCreatureType,unit) end
    local classification=D.Read(UnitClassification,unit)
    local suffix=D.String(classification) and CLASSIFICATION_LABELS[classification] or nil
    local text="Lv. "..levelText
    if suffix then text=text.." · "..suffix
    elseif D.String(kind) and kind~="" then text=text.." · "..kind end
    if D.Bool(D.Read(UnitIsDeadOrGhost,unit),false) then text="Dead"
    elseif not D.Bool(D.Read(UnitIsConnected,unit),true) then text="Offline" end
    return text,classFile
end
function D.UpdateUnit(row, identity)
    local unit=row.unit
    if not D.Exists(unit) then
        if row._cleared then return end
        row._cleared=true
        row.health._lastCur,row.health._lastMax=nil,nil
        row.power._lastCur,row.power._lastMax=nil,nil
        D.ResetBarFeedback(unit)
        row.name:SetText("");row.info:SetText("");row.healthText:SetText("-- / --")
        row.healthRegen:SetText("");row.powerRegen:SetText("")
        row.healthPercent:SetText("");row.powerPercent:SetText("")
        row.health:SetMinMaxValues(0,1);row.health:SetValue(0)
        row.power:SetMinMaxValues(0,1);row.power:SetValue(0);row.powerText:SetText("")
        return
    end
    row._cleared=nil
    local health,maxHealth=D.Read(UnitHealth,unit),D.Read(UnitHealthMax,unit)
    D.PaintValues(row.health,row.healthText,health,maxHealth)
    D.UpdateBarFeedback(row.health,row.healthText,health,maxHealth)
    D.PaintUnitPercent(row.healthPercent,unit,"health",health,maxHealth)
    if D.applied.power and not row.compact then
        local power,maxPower=D.Read(UnitPower,unit),D.Read(UnitPowerMax,unit)
        D.PaintValues(row.power,row.powerText,power,maxPower)
        D.UpdateBarFeedback(row.power,row.powerText,power,maxPower)
        D.PaintUnitPercent(row.powerPercent,unit,"power",power,maxPower)
        local _,token,r,g,b=D.Read(UnitPowerType,unit)
        local color=D.String(token) and PowerBarColor and PowerBarColor[token]
        if color then D.ColorUnitBar(row.power,color.r,color.g,color.b)
        elseif D.Number(r) and D.Number(g) and D.Number(b) then D.ColorUnitBar(row.power,r,g,b)
        else D.ColorUnitBar(row.power,0.2,0.45,0.95) end
    end
    if identity then
        PaintText(row.name,D.Read(UnitName,unit),"Unknown")
        local info=Info(unit);row.info:SetText(info)
        D.Read(SetPortraitTexture,row.portrait,unit)
        row.portrait:SetTexCoord(0.15,0.85,0.15,0.85)
        if unit=="player" then D.ColorUnitBar(row.health,0.18,0.65,0.43)
        else
            local r,g,b=D.Read(UnitSelectionColor,unit,true)
            if D.Present(r) and D.Present(g) and D.Present(b) then
                D.ColorUnitBar(row.health,r,g,b)
            else D.ColorUnitBar(row.health,0.78,0.25,0.23) end
        end
    end
end
function D.RefreshUnits(identity)
    if not D.root then return end
    D.UpdateUnit(D.player,identity);D.UpdateUnit(D.target,identity)
    if D.applied.targettarget then D.UpdateUnit(D.targettarget,identity) end
end
