local _, _AMX = ...; local Q = _AMX and _AMX.Module and _AMX.Module("QuestFlow") or _AMX

local function Map()
    if Minimap and not Q.Secret(Minimap) and Q.Call(Minimap.IsForbidden,Minimap)==false then return Minimap end
end
local function HideTooltip(button)
    if GameTooltip and Q.Call(GameTooltip.GetOwner,GameTooltip)==button then GameTooltip:Hide() end
end
local function StopDrag(button)
    if button.dragging then button.suppressClickUntil=(Q.Call(GetTime) or 0)+0.2 end
    button.dragging=nil;button:SetScript("OnUpdate",nil);HideTooltip(button)
end
local function Drag(button)
    local map=Map()
    if not map or type(GetCursorPosition)~="function" then return end
    local scale=Q.Call(map.GetEffectiveScale,map)
    local ok,cx,cy=pcall(map.GetCenter,map)
    local readable,x,y=pcall(GetCursorPosition)
    if not ok or not readable or not Q.Number(cx) or not Q.Number(cy) or not Q.Number(x) or not Q.Number(y) or
        not Q.Number(scale) or scale<=0 then return end
    local dx,dy=x/scale-cx,y/scale-cy
    if dx==0 and dy==0 then return end
    local angle
    if dx==0 then angle=dy>0 and 90 or 270
    else angle=math.deg(math.atan(dy/dx));if dx<0 then angle=angle+180 end end
    Q.db.minimapAngle=angle%360;Q.RefreshMinimap()
end
local function Tooltip(button)
    local tip=GameTooltip
    if button.dragging or not tip or Q.Call(tip.IsForbidden,tip)~=false then return end
    tip:SetOwner(button,"ANCHOR_LEFT");tip:SetText(Q.title.." "..Q.version,1,0.82,0)
    if Q.db.enabled then tip:AddLine("ON: Automatic quest accepting and turn-in.",0.4,1,0.4)
    else tip:AddLine("OFF: Handle quests manually.",1,0.4,0.4) end
    tip:AddLine("Multiple reward choices always stay manual.",1,1,1)
    tip:AddLine("Click: Toggle on/off. Drag: Reposition.",1,1,1)
    tip:AddLine("Hold Left Shift to pause. Release to resume.",0.75,0.75,0.75,true)
    tip:AddLine("/qf on | /qf off | /qf status",0.75,0.75,0.75)
    if Q.db.enabled and Q.status then tip:AddLine(Q.status,0.65,0.8,1,true) end
    tip:Show()
end
local function Create(map)
    local button=CreateFrame("Button","QuestFlowMinimapButton",map);Q.minimapButton=button
    button:SetSize(31,31);button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel((Q.Call(map.GetFrameLevel,map) or 0)+8)
    button:EnableMouse(true);button:RegisterForClicks("LeftButtonUp");button:RegisterForDrag("LeftButton")
    button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    button.icon=button:CreateTexture(nil,"ARTWORK");button.icon:SetSize(20,20);button.icon:SetPoint("TOPLEFT",7,-5)
    button.icon:SetTexture("Interface\\AddOns\\ArchmageX\\Modules\\QuestFlow\\Icon");button.icon:SetTexCoord(0.04,0.96,0.04,0.96)
    button.border=button:CreateTexture(nil,"OVERLAY");button.border:SetSize(53,53);button.border:SetPoint("TOPLEFT",0,0)
    button.border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    button:SetScript("OnClick",function(self)
        if self.dragging or self.suppressClickUntil and (Q.Call(GetTime) or 0)<=self.suppressClickUntil then return end
        HideTooltip(self);Q.SetEnabled(not Q.db.enabled)
    end)
    button:SetScript("OnEnter",Tooltip);button:SetScript("OnLeave",HideTooltip)
    button:SetScript("OnDragStart",function(self)
        self.dragging=true;HideTooltip(self);self:SetScript("OnUpdate",Drag);Drag(self)
    end)
    button:SetScript("OnDragStop",StopDrag);button:SetScript("OnHide",StopDrag)
    if type(map.HookScript)=="function" then map:HookScript("OnSizeChanged",function() Q.RefreshMinimap() end) end
    return button
end
function Q.RefreshMinimap()
    if ArchmageX and ArchmageX:IsManaging("QuestFlow") then
        if Q.minimapButton then Q.minimapButton:Hide() end
        return
    end
    if not Q.db then return end
    local map,button=Map(),Q.minimapButton
    if not map or not Q.db.showMinimapButton then if button then button:Hide() end;return end
    local width,height=Q.Call(map.GetWidth,map),Q.Call(map.GetHeight,map)
    if not Q.Number(width) or not Q.Number(height) or width<=0 or height<=0 then return end
    button=button or Create(map)
    local angle=math.rad(Q.db.minimapAngle)
    local x,y=math.cos(angle),math.sin(angle)
    if Q.Call(GetMinimapShape)=="SQUARE" then
        local edge=math.max(math.abs(x),math.abs(y));x,y=x/edge,y/edge
    end
    button:ClearAllPoints();button:SetPoint("CENTER",map,"CENTER",x*(width/2+8),y*(height/2+8))
    if Q.db.enabled then button.icon:SetVertexColor(1,1,1);button.border:SetVertexColor(0.5,1,0.5)
    else button.icon:SetVertexColor(0.45,0.45,0.45);button.border:SetVertexColor(1,0.4,0.4) end
    button:Show()
end
