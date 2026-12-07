local _, _AMX = ...; local O = _AMX and _AMX.Module and _AMX.Module("OwnedItems") or _AMX

local function Map()
    if Minimap and not O.Secret(Minimap) and O.Call(Minimap.IsForbidden,Minimap)==false then return Minimap end
end

local function HideTooltip(button)
    if GameTooltip and O.Call(GameTooltip.GetOwner,GameTooltip)==button then GameTooltip:Hide() end
end

local function StopDrag(button)
    if button.dragging then button.suppressClickUntil=(O.Call(GetTime) or 0)+0.2 end
    button.dragging=nil;button:SetScript("OnUpdate",nil);HideTooltip(button)
end

local function Drag(button)
    local map=Map()
    if not map or type(GetCursorPosition)~="function" then return end
    local scale=O.Call(map.GetEffectiveScale,map)
    local ok,cx,cy=pcall(map.GetCenter,map)
    local readable,x,y=pcall(GetCursorPosition)
    if not ok or not readable or not O.Number(cx) or not O.Number(cy) or
        not O.Number(x) or not O.Number(y) or not O.Number(scale) or scale<=0 then return end
    local dx,dy=x/scale-cx,y/scale-cy
    if dx==0 and dy==0 then return end
    local angle
    if dx==0 then angle=dy>0 and 90 or 270
    else angle=math.deg(math.atan(dy/dx));if dx<0 then angle=angle+180 end end
    O.db.minimapAngle=angle%360
    O.RefreshMinimap()
end

local function Create(map)
    local button=CreateFrame("Button","OwnedItemsMinimapButton",map)
    O.minimapButton=button
    button:SetSize(31,31);button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel((O.Call(map.GetFrameLevel,map) or 0)+8)
    button:EnableMouse(true);button:RegisterForClicks("LeftButtonUp");button:RegisterForDrag("LeftButton")
    button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    local icon=button:CreateTexture(nil,"ARTWORK")
    icon:SetSize(20,20);icon:SetPoint("TOPLEFT",7,-5)
    icon:SetTexture("Interface\\AddOns\\ArchmageX\\Modules\\OwnedItems\\Icon");icon:SetTexCoord(0.04,0.96,0.04,0.96)
    local border=button:CreateTexture(nil,"OVERLAY")
    border:SetSize(53,53);border:SetPoint("TOPLEFT",0,0)
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    button:SetScript("OnClick",function(self)
        if self.dragging or self.suppressClickUntil and (O.Call(GetTime) or 0)<=self.suppressClickUntil then return end
        HideTooltip(self);O.ToggleBrowser()
    end)
    button:SetScript("OnEnter",function(self)
        local tip=GameTooltip
        if self.dragging or not tip or O.Call(tip.IsForbidden,tip)~=false then return end
        tip:SetOwner(self,"ANCHOR_LEFT");tip:SetText("Owned Items",1,0.82,0)
        tip:AddLine("Click: Show/hide all owned items.",1,1,1)
        tip:AddLine("Drag: Move around the minimap.",1,1,1)
        tip:AddLine("/oi minimap: Show/hide this button.",0.7,0.7,0.7)
        tip:Show()
    end)
    button:SetScript("OnLeave",HideTooltip)
    button:SetScript("OnDragStart",function(self)
        self.dragging=true;HideTooltip(self);self:SetScript("OnUpdate",Drag);Drag(self)
    end)
    button:SetScript("OnDragStop",StopDrag);button:SetScript("OnHide",StopDrag)
    if type(map.HookScript)=="function" then map:HookScript("OnSizeChanged",function() O.RefreshMinimap() end) end
    return button
end

function O.RefreshMinimap()
    if ArchmageX and ArchmageX:IsManaging("OwnedItems") then
        if O.minimapButton then O.minimapButton:Hide() end
        return
    end
    if not O.db then return end
    local map,button=Map(),O.minimapButton
    if not map or not O.db.showMinimapButton then if button then button:Hide() end;return end
    local width,height=O.Call(map.GetWidth,map),O.Call(map.GetHeight,map)
    if not O.Number(width) or not O.Number(height) or width<=0 or height<=0 then return end
    button=button or Create(map)
    local angle=math.rad(O.db.minimapAngle)
    local x,y=math.cos(angle),math.sin(angle)
    if O.Call(GetMinimapShape)=="SQUARE" then
        local edge=math.max(math.abs(x),math.abs(y));x,y=x/edge,y/edge
    end
    button:ClearAllPoints();button:SetPoint("CENTER",map,"CENTER",x*(width/2+8),y*(height/2+8))
    button:Show()
end

function O.SetMinimapVisible(visible)
    if ArchmageX and ArchmageX:IsManaging("OwnedItems") then ArchmageX:SetMinimapVisible(visible);return end
    O.db.showMinimapButton=not not visible;O.RefreshMinimap()
end
