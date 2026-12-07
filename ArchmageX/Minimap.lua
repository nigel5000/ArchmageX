local _,N=...
local function Map()
    if Minimap and N.Public(Minimap) and N.Read(Minimap.IsForbidden,Minimap)==false then return Minimap end
end
local function HideTooltip(button)
    if GameTooltip and N.Read(GameTooltip.GetOwner,GameTooltip)==button then GameTooltip:Hide() end
end
local function Stop(button)
    if button.dragging then button.suppressClickUntil=(N.Read(GetTime) or 0)+0.2 end
    button.dragging=nil;button:SetScript("OnUpdate",nil);HideTooltip(button)
end
local function Drag(button)
    local map=Map();if not map then return end
    local scale=N.Read(map.GetEffectiveScale,map)
    local ok,cx,cy=pcall(map.GetCenter,map);local readable,x,y=pcall(GetCursorPosition)
    local width,height=N.Read(map.GetWidth,map),N.Read(map.GetHeight,map)
    if not ok or not readable or not N.Number(cx) or not N.Number(cy) or not N.Number(x) or not N.Number(y) or
        not N.Number(scale) or scale<=0 or not N.Number(width) or not N.Number(height) or width<=0 or height<=0 then return end
    local dx,dy=(x/scale-cx)/(width/2+8),(y/scale-cy)/(height/2+8)
    if dx==0 and dy==0 then return end
    local angle
    if dx==0 then angle=dy>0 and 90 or 270
    else angle=math.deg(math.atan(dy/dx));if dx<0 then angle=angle+180 end end
    N.db.minimapAngle=angle%360;N:RefreshMinimap()
end
local function Create(map)
    local button=CreateFrame("Button","ArchmageXMinimapButton",map);N.minimapButton=button
    button:SetSize(31,31);button:SetFrameStrata("MEDIUM");button:SetFrameLevel((N.Read(map.GetFrameLevel,map) or 0)+8)
    button:EnableMouse(true);button:RegisterForClicks("LeftButtonUp","RightButtonUp");button:RegisterForDrag("LeftButton")
    button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    local icon=button:CreateTexture(nil,"ARTWORK");icon:SetSize(20,20);icon:SetPoint("TOPLEFT",7,-5)
    icon:SetTexture("Interface\\AddOns\\ArchmageX\\Logo");icon:SetTexCoord(0.06,0.94,0.06,0.94)
    local border=button:CreateTexture(nil,"OVERLAY");border:SetSize(53,53);border:SetPoint("TOPLEFT",0,0)
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    button:SetScript("OnClick",function(self)
        if self.dragging or self.suppressClickUntil and (N.Read(GetTime) or 0)<=self.suppressClickUntil then return end
        HideTooltip(self);N:Toggle()
    end)
    button:SetScript("OnEnter",function(self)
        if self.dragging or not GameTooltip or N.Read(GameTooltip.IsForbidden,GameTooltip)~=false then return end
        local tr,tg,tb=1.0,0.36,0.39
        local theme=type(N.GetActiveTheme)=="function" and N:GetActiveTheme() or nil
        if type(theme)=="table" and N.Number(theme.r) and N.Number(theme.g) and N.Number(theme.b) then
            tr,tg,tb=math.min(1,theme.r*1.12+0.15),math.min(1,theme.g*1.12+0.15),math.min(1,theme.b*1.12+0.15)
        end
        GameTooltip:SetOwner(self,"ANCHOR_LEFT");GameTooltip:SetText("ArchmageX v"..N.version,tr,tg,tb)
        GameTooltip:AddLine("Click: Open your addon list and settings.",1,1,1)
        GameTooltip:AddLine("Drag: Reposition this button.",1,1,1)
        GameTooltip:AddLine(#N.ordered.." addons loaded. /amx opens the hub.",0.7,0.7,0.75)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave",HideTooltip)
    button:SetScript("OnDragStart",function(self) self.dragging=true;HideTooltip(self);self:SetScript("OnUpdate",Drag);Drag(self) end)
    button:SetScript("OnDragStop",Stop);button:SetScript("OnHide",Stop)
    if type(map.HookScript)=="function" then map:HookScript("OnSizeChanged",function() N:RefreshMinimap() end) end
    return button
end
function N:RefreshMinimap()
    if not self.db then return end
    local map,button=Map(),self.minimapButton
    if not map or not self.db.showMinimapButton then if button then button:Hide() end;return end
    local width,height=N.Read(map.GetWidth,map),N.Read(map.GetHeight,map)
    if not N.Number(width) or not N.Number(height) or width<=0 or height<=0 then return end
    button=button or Create(map)
    if button:GetParent()~=map then button:SetParent(map) end
    local angle=math.rad(self.db.minimapAngle);local x,y=math.cos(angle),math.sin(angle)
    if N.Read(GetMinimapShape)=="SQUARE" then local edge=math.max(math.abs(x),math.abs(y));x,y=x/edge,y/edge end
    button:ClearAllPoints();button:SetPoint("CENTER",map,"CENTER",x*(width/2+8),y*(height/2+8));button:Show()
end
