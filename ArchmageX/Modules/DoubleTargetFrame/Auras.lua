local _, _AMX = ...; local D = _AMX and _AMX.Module and _AMX.Module("DoubleTargetFrame") or _AMX
local groups={
    {key="buffs",unit="target",label="Buffs",count=32,filter="HELPFUL"},
    {key="debuffs",unit="target",label="Debuffs",count=16,filter="HARMFUL"},
    {key="playerBuffs",unit="player",label="Buffs",count=32,filter="HELPFUL"},
    {key="playerDebuffs",unit="player",label="Debuffs",count=16,filter="HARMFUL"},
}
D.auraGroups=groups

local function AuraTooltip(self)
    if not GameTooltip then return end
    GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
    if D.Method(GameTooltip,"SetUnitAura",self.unit,self.auraIndex,self.filter) then GameTooltip:Show() end
end
local function FallbackButton(group, index)
    local button=CreateFrame("Button",nil,group.canvas)
    button.unit=group.unit;button.auraIndex=index;button.filter=group.filter;D.Panel(button,1)
    button.icon=button:CreateTexture(nil,"ARTWORK")
    button.icon:SetPoint("TOPLEFT",1,-1);button.icon:SetPoint("BOTTOMRIGHT",-1,1)
    button.icon:SetTexCoord(0.07,0.93,0.07,0.93)
    button.cooldown=CreateFrame("Cooldown",nil,button,"CooldownFrameTemplate")
    button.cooldown:SetAllPoints(button.icon);D.Method(button.cooldown,"SetDrawEdge",false)
    button.overlay=CreateFrame("Frame",nil,button)
    button.overlay:SetAllPoints();button.overlay:SetFrameLevel(button.cooldown:GetFrameLevel()+1)
    button.count=D.Font(button.overlay,10);button.count:SetPoint("BOTTOMRIGHT",-1,1)
    button:SetScript("OnEnter",AuraTooltip)
    button:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
    button:Hide()
    return button
end
function D.CreateAuras()
    D.nativeAuras=true
    for _,group in ipairs(groups) do
        local C=D.UI.C
        group.frame=CreateFrame("Frame",nil,D.root);D.Panel(group.frame,0.72)
        group.frame.fill:SetColorTexture(C.plotBg[1],C.plotBg[2],C.plotBg[3],0.72)
        group.frame.edges:SetColor(C.hairline)
        group.title=D.Font(group.frame,8,C.muted);group.title:SetText(group.label:upper())
        group.viewport=CreateFrame("ScrollFrame",nil,group.frame)
        group.canvas=CreateFrame("Frame",nil,group.viewport)
        group.canvas:SetSize(1,1)
        group.viewport:SetScrollChild(group.canvas);group.viewport:EnableMouseWheel(true)
        group.scrollOffset=0
        group.viewport:SetScript("OnMouseWheel",function(_,delta)
            if not D.Number(delta) then return end
            local offset=math.max(0,math.min(group.maxScroll or 0,group.scrollOffset-delta*(group.step or 23)))
            if D.Method(group.viewport,"SetVerticalScroll",offset) then group.scrollOffset=offset end
        end)
        -- Keep all native slots; the scroll viewport limits height, not data.
        local ok,container=pcall(CreateFrame,"AuraContainer","DoubleTargetFrame"..group.key.."Auras",
            group.canvas,"TargetFrameAuraContainerTemplate")
        if ok and container and type(container.SetUnit)=="function" and type(container.SetMaxBuffs)=="function" then
            group.native=container;container:SetUnit(group.unit)
        else
            if ok and container then D.Method(container,"Hide") end
            group.buttons={};D.nativeAuras=false
            for i=1,group.count do group.buttons[i]=FallbackButton(group,i) end
        end
    end
end
function D.LayoutAuras(top,columnWidth)
    local size,spacing=D.db.auraSize,3
    local width=columnWidth-8
    local perRow=math.max(1,math.floor((width+spacing)/(size+spacing)))
    local bottoms={player=top,target=top}
    for _,group in ipairs(groups) do
        group.frame:SetShown(D.db[group.key])
        if D.db[group.key] then
            local right=group.unit=="target"
            local anchor=right and "TOPRIGHT" or "TOPLEFT"
            local rows=math.ceil(group.count/perRow)
            local visibleRows=math.min(D.db.auraRows,rows)
            local viewHeight=visibleRows*(size+spacing)-spacing
            group.frame:ClearAllPoints();group.frame:SetPoint(anchor,D.root,anchor,right and -8 or 8,bottoms[group.unit])
            group.frame:SetSize(columnWidth,19+viewHeight)
            group.title:ClearAllPoints();group.title:SetPoint(anchor,right and -4 or 4,-2)
            group.title:SetJustifyH(right and "RIGHT" or "LEFT");group.title:SetSize(width,11)
            group.viewport:ClearAllPoints();group.viewport:SetPoint("TOPLEFT",4,-15)
            group.viewport:SetSize(width,viewHeight)
            group.canvas:SetSize(width,rows*(size+spacing)-spacing)
            group.step=size+spacing;group.maxScroll=(rows-visibleRows)*group.step
            group.scrollOffset=math.min(group.scrollOffset,group.maxScroll)
            D.Method(group.viewport,"SetVerticalScroll",group.scrollOffset)
            if group.native then
                local c=group.native
                c:ClearAllPoints();c:SetPoint(anchor,group.canvas,anchor,0,0)
                c:SetMaxBuffs(group.filter=="HELPFUL" and group.count or 0)
                c:SetMaxDebuffs(group.filter=="HARMFUL" and group.count or 0)
                c:SetSmallAuraSize(size);c:SetLargeAuraSize(size)
                c:SetShowAuraCount(true);c:SetFlowLayoutSpacing(spacing,spacing)
                c:SetFlowLayoutMaximumLineSize(width);c:SetConstrainedFlowLayoutLineSize(width)
                c:SetNumConstrainedFlowLayoutLines(0);c:SetFlowLayoutMirroredVertically(false);c:Show()
            else
                for i,button in ipairs(group.buttons) do
                    button:ClearAllPoints();button:SetSize(size,size)
                    button:SetPoint(anchor,group.canvas,anchor,(right and -1 or 1)*((i-1)%perRow)*(size+spacing),
                        -math.floor((i-1)/perRow)*(size+spacing))
                end
            end
            bottoms[group.unit]=bottoms[group.unit]-19-viewHeight-6
        end
    end
    return math.min(bottoms.player,bottoms.target)
end
local function Data(unit,index,filter)
    if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
        return D.Read(C_UnitAuras.GetAuraDataByIndex,unit,index,filter)
    end
    if UnitAura then
        local name,icon,count,_,duration,expiration=D.Read(UnitAura,unit,index,filter)
        if D.Present(name) then return {icon=icon,applications=count,duration=duration,expirationTime=expiration} end
    end
end
local function RefreshFallback(group)
    for i,button in ipairs(group.buttons) do
        local data
        if D.Exists(group.unit) then data=Data(group.unit,i,group.filter) end
        if not D.Secret(data) and type(data)=="table" then
            D.Method(button.icon,"SetTexture",data.icon)
            local count=data.applications
            if D.Secret(count) then D.Method(button.count,"SetFormattedText","%d",count)
            elseif D.Number(count) and count>1 then button.count:SetText(count)
            else button.count:SetText("") end
            local duration
            if C_UnitAuras and D.Present(data.auraInstanceID) then
                duration=D.Read(C_UnitAuras.GetAuraDuration,group.unit,data.auraInstanceID)
            end
            if D.Present(duration) and D.Method(button.cooldown,"SetCooldownFromDurationObject",duration) then
                button.cooldown:Show()
            elseif D.Number(data.duration) and data.duration>0 and D.Number(data.expirationTime) then
                D.Method(button.cooldown,"SetCooldown",data.expirationTime-data.duration,data.duration)
                button.cooldown:Show()
            else button.cooldown:Hide() end
            button:Show()
        else button:Hide() end
    end
end
function D.RefreshAuras(unit)
    if not D.root then return end
    for _,group in ipairs(groups) do
        if D.applied[group.key] and (not unit or group.unit==unit) then
            if group.native then
                group.native:SetPlayerIsTarget(group.unit=="player" or D.Bool(D.Read(UnitIsUnit,"player",group.unit),false))
                group.native:SetTargetIsFriendly(group.unit=="player" or D.Bool(D.Read(UnitIsFriend,"player",group.unit),false))
                D.Method(group.native,"UpdateAllAuras")
            else RefreshFallback(group) end
        end
    end
end
