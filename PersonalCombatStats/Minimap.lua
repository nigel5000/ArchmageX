local _, PCS = ...

local function Map()
    local map=Minimap
    if not map or not PCS.Public(map) then return end
    if PCS.Read(map.IsForbidden,map)==true then return end
    return map
end

local function Dimensions(map)
    local width,height=PCS.Read(map.GetWidth,map),PCS.Read(map.GetHeight,map)
    if not PCS.Number(width) or not PCS.Number(height) or width<=0 or height<=0 then return end
    return width/2+8,height/2+8
end

local function HideTooltip(button)
    if GameTooltip and PCS.Read(GameTooltip.GetOwner,GameTooltip)==button then GameTooltip:Hide() end
end

local function StopDrag(button)
    if button.dragging then button.suppressClickUntil=GetTime()+0.2 end
    button.dragging=nil
    button:SetScript("OnUpdate",nil)
    HideTooltip(button)
end

local function Drag(button)
    local map=Map()
    if not map then return end
    local rx,ry=Dimensions(map)
    local scale=PCS.Read(map.GetEffectiveScale,map)
    local ok,cx,cy=pcall(map.GetCenter,map)
    if not rx or not PCS.Number(scale) or scale<=0 or not ok or not PCS.Number(cx) or not PCS.Number(cy) then return end
    if type(GetCursorPosition)~="function" then return end
    local readable,x,y=pcall(GetCursorPosition)
    if not readable or not PCS.Number(x) or not PCS.Number(y) then return end
    local dx,dy=(x/scale-cx)/rx,(y/scale-cy)/ry
    if not PCS.Number(dx) or not PCS.Number(dy) or dx==0 and dy==0 then return end
    local angle
    if dx==0 then angle=dy>0 and 90 or 270
    else
        angle=math.deg(math.atan(dy/dx))
        if dx<0 then angle=angle+180 end
    end
    PCS.db.minimapAngle=angle%360
    PCS.RefreshMinimap()
end

local function Create(map)
    local button=CreateFrame("Button","PersonalCombatStatsMinimapButton",map)
    PCS.minimapButton=button
    button:SetSize(31,31);button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel((PCS.Read(map.GetFrameLevel,map) or 0)+8)
    button:EnableMouse(true);button:RegisterForClicks("LeftButtonUp","RightButtonUp")
    button:RegisterForDrag("LeftButton")
    button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    local background=button:CreateTexture(nil,"BACKGROUND")
    background:SetSize(20,20);background:SetPoint("TOPLEFT",button,"TOPLEFT",7,-5)
    background:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    local icon=button:CreateTexture(nil,"ARTWORK")
    icon:SetSize(20,20);icon:SetPoint("TOPLEFT",button,"TOPLEFT",7,-5)
    icon:SetTexture("Interface\\Icons\\Ability_Warrior_VictoryRush")
    icon:SetTexCoord(0.05,0.95,0.05,0.95)
    button.icon=icon
    local border=button:CreateTexture(nil,"OVERLAY")
    border:SetSize(53,53);border:SetPoint("TOPLEFT",button,"TOPLEFT",0,0)
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    button:SetScript("OnClick",function(self,mouseButton)
        if self.dragging or self.suppressClickUntil and GetTime()<=self.suppressClickUntil then return end
        if mouseButton=="RightButton" then PCS.ToggleOptions()
        elseif mouseButton=="LeftButton" then PCS.ToggleHistory() end
    end)
    button:SetScript("OnEnter",function(self)
        if self.dragging or not GameTooltip or PCS.Read(GameTooltip.IsForbidden,GameTooltip)~=false then return end
        GameTooltip:SetOwner(self,"ANCHOR_LEFT")
        GameTooltip:SetText("Personal Combat Stats",1,0.82,0)
        GameTooltip:AddLine("Left-click: Open/close the Personal Stats dashboard.",1,1,1)
        GameTooltip:AddLine("Right-click: Open settings.",1,1,1)
        GameTooltip:AddLine("Drag: Move around the minimap.",1,1,1)
        GameTooltip:AddLine("/pcs minimap: Show/hide this button.",0.65,0.85,1)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave",HideTooltip)
    button:SetScript("OnDragStart",function(self)
        self.dragging=true;HideTooltip(self)
        self:SetScript("OnUpdate",Drag);Drag(self)
    end)
    button:SetScript("OnDragStop",StopDrag)
    button:SetScript("OnHide",StopDrag)
    button:Hide()
    return button
end

function PCS.RefreshMinimap()
    if ArchmageX and ArchmageX:IsManaging("PersonalCombatStats") then
        if PCS.minimapButton then PCS.minimapButton:Hide() end
        return
    end
    local button=PCS.minimapButton
    if not PCS.db.showMinimapButton then
        if button then StopDrag(button);button:Hide() end
        return
    end
    local map=Map()
    if not map then
        if button then StopDrag(button);button:Hide() end
        return
    end
    local rx,ry=Dimensions(map)
    if not rx then
        if button then StopDrag(button);button:Hide() end
        return
    end
    button=button or Create(map)
    local shape=PCS.Read(GetMinimapShape)=="SQUARE" and "SQUARE" or "ROUND"
    local angle=PCS.db.minimapAngle
    if button.angle~=angle or button.rx~=rx or button.ry~=ry or button.shape~=shape then
        local x,y=math.cos(math.rad(angle)),math.sin(math.rad(angle))
        if shape=="SQUARE" then
            local edge=math.max(math.abs(x),math.abs(y))
            x,y=x/edge,y/edge
        end
        button:ClearAllPoints();button:SetPoint("CENTER",map,"CENTER",x*rx,y*ry)
        button.angle,button.rx,button.ry,button.shape=angle,rx,ry,shape
    end
    if not button:IsShown() then button:Show() end
end

function PCS.SetMinimapVisible(visible)
    if ArchmageX and ArchmageX:IsManaging("PersonalCombatStats") then ArchmageX:SetMinimapVisible(visible);return end
    PCS.db.showMinimapButton=not not visible
    PCS.RefreshUI()
end
