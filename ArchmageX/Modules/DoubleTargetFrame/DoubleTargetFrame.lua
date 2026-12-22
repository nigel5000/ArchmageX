local ADDON, _AMX = ...; local D = _AMX and _AMX.Module and _AMX.Module("DoubleTargetFrame") or _AMX
local driver=CreateFrame("Frame")
local elapsed,identityElapsed=0,0
local originalParents={}

local function SavePosition()
    if D.applied and D.applied.topCenter then return end
    local point,_,relativePoint,x,y=D.root:GetPoint(1)
    if D.String(point) and D.String(relativePoint) and D.Number(x) and D.Number(y) then
        D.db.point=point;D.db.relativePoint=relativePoint;D.db.x=x;D.db.y=y
    end
end
local function StopMoving()
    if not D.moving then return end
    if D.InCombat() then D.pendingMove=true;return end
    D.root:StopMovingOrSizing();D.moving=false;D.pendingMove=false;SavePosition()
end
local function Originals(hidden)
    -- Reparent only when explicitly enabled, without unregistering native events,
    -- replacing scripts, or destroying the original frames' saved positions.
    if hidden then
        for _,name in ipairs({"PlayerFrame","TargetFrame"}) do
            local frame=_G[name]
            if frame and not originalParents[frame] then
                local parent=D.Read(frame.GetParent,frame)
                local ok=D.Method(frame,"SetParent",D.hiddenParent)
                if ok then originalParents[frame]=parent or UIParent end
            end
        end
    else
        for frame,parent in pairs(originalParents) do
            if D.Method(frame,"SetParent",parent) then originalParents[frame]=nil end
        end
    end
end
function D.ApplyLayout()
    if D.InCombat() then D.pending=true;return end
    local root,db=D.root,D.db
    if D.moving then StopMoving() end
    root:SetScale(db.scale);root:SetWidth(db.width)
    root:ClearAllPoints()
    -- Keep the free position intact. Native anchoring stays centered through
    -- width, scale and screen-size changes, including frames wider than screen.
    root:SetClampedToScreen(not db.topCenter)
    if db.topCenter then root:SetPoint("TOP",UIParent,"TOP",0,0)
    else root:SetPoint(db.point,UIParent,db.relativePoint,db.x,db.y) end
    D.SetWindowFill(root,db.opacity)
    root:SetMovable(not D.IsLocked())
    root.hint:SetText(D.IsLocked() and "" or "Drag to Move")
    root.lock.text:SetText(D.IsLocked() and "U" or "L")
    local sideWidth=math.max(64,math.min(128,math.floor(db.width*0.16)))
    local percentSpace=D.percentWidth+D.percentGap
    D.geometry={top=-24,sideWidth=sideWidth,barLeft=sideWidth+16,powerGap=1,
        barWidth=db.width-2*sideWidth-32-percentSpace,powerHeight=math.max(14,math.min(24,math.floor(db.barHeight*0.8+0.5)))}
    local layout=D.geometry
    local rowHeight=db.barHeight+(db.power and layout.powerHeight+layout.powerGap or 0)
    local y=layout.top
    D.LayoutUnit(D.player,y);y=y-rowHeight-3
    D.LayoutUnit(D.target,y)
    root.noTarget:ClearAllPoints();root.noTarget:SetPoint("TOPLEFT",root,"TOPLEFT",layout.barLeft,y)
    root.noTarget:SetJustifyH("RIGHT");root.noTarget:SetSize(layout.barWidth,db.barHeight)
    y=y-rowHeight-2
    D.cast:SetShown(db.cast)
    if db.cast then
        D.cast:ClearAllPoints();D.cast:SetPoint("TOPLEFT",root,"TOPLEFT",layout.barLeft,y)
        D.cast:SetSize(layout.barWidth,layout.powerHeight+2)
        D.LayoutPercent(D.cast.percent,D.cast,layout.powerHeight+2)
        D.cast.name:SetSize(layout.barWidth-96,layout.powerHeight+2)
        D.cast.time:SetSize(62,layout.powerHeight+2)
        D.cast.icon:SetSize(layout.powerHeight,layout.powerHeight)
        y=y-layout.powerHeight-7
    end
    D.swing:SetShown(db.swing)
    if db.swing then
        D.swing:ClearAllPoints();D.swing:SetPoint("TOPLEFT",root,"TOPLEFT",layout.barLeft,y)
        D.swing:SetSize(layout.barWidth,4)
        D.LayoutPercent(D.swing.percent,D.swing,12)
        y=y-8
    end
    if not db.swing then y=y-2 end
    if db.targettarget then
        RegisterUnitWatch(D.targettarget);D.LayoutUnit(D.targettarget,y)
        root.noTargetTarget:ClearAllPoints();root.noTargetTarget:SetPoint("TOPLEFT",root,"TOPLEFT",layout.barLeft,y-13)
        root.noTargetTarget:SetJustifyH("RIGHT");root.noTargetTarget:SetSize(layout.barWidth,14);root.noTargetTarget:Show()
        y=y-34
    else
        UnregisterUnitWatch(D.targettarget);D.targettarget:Hide();root.noTargetTarget:Hide()
    end
    -- Both aura columns span half the window. Start below the whole bar/ToT
    -- stack and the portrait text so widening never covers either display.
    layout.auraTop=math.min(y,layout.top-82)
    layout.auraColumnWidth=(db.width-22)/2
    D.LayoutMainPortrait(D.player);D.LayoutMainPortrait(D.target)
    local auraBottom=D.LayoutAuras(layout.auraTop,layout.auraColumnWidth)
    root:SetHeight(-math.min(y,auraBottom,layout.top-76)+5)
    local previous=D.applied
    if previous and (previous.enabled~=db.enabled or previous.progressiveChunks~=db.progressiveChunks) then
        D.ResetBarFeedback()
    elseif previous then
        if previous.power~=db.power then D.ResetBarFeedback(nil,"power") end
        if previous.targettarget~=db.targettarget then D.ResetBarFeedback("targettarget") end
    end
    D.applied={}
    for _,key in ipairs({"enabled","power","targettarget","cast","swing","buffs","debuffs","playerBuffs","playerDebuffs","topCenter",
        "barChanges","changeHold","progressiveChunks","chunkMultiplier","healPreview","costPreview","shields","regenText"}) do D.applied[key]=db[key] end
    root:SetShown(db.enabled)
    Originals(db.enabled and db.hideOriginal)
    D.RefreshUnits(true);D.RefreshAuras();D.UpdateCast();D.RefreshSwing()
end
function D.Initialize()
    if D.root then return end
    if D.InCombat() then D.waiting=true;return end
    D.SyncTheme()
    if not D.db then D.LoadSettings() end
    local root=CreateFrame("Frame","DoubleTargetFrameWindow",UIParent);D.root=root
    root:SetFrameStrata("LOW");root:SetFrameLevel(20)
    root:SetClampedToScreen(true);D.Panel(root,D.db.opacity,true,{crown=true,corners=true,tickW=6,tickH=4})
    D.hiddenParent=CreateFrame("Frame",nil,UIParent);D.hiddenParent:Hide()
    local header=CreateFrame("Frame",nil,root);root.header=header
    header:SetPoint("TOPLEFT",2,-4);header:SetPoint("TOPRIGHT",-2,-4);header:SetHeight(19)
    header:EnableMouse(true);header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart",function()
        if not D.IsLocked() and not D.InCombat() then root:StartMoving();D.moving=true end
    end)
    header:SetScript("OnDragStop",StopMoving)
    local hdrRule=D.UI.Fill(header,"BORDER",D.UI.C.hairline,1)
    hdrRule:SetPoint("BOTTOMLEFT",0,0);hdrRule:SetPoint("BOTTOMRIGHT",0,0);hdrRule:SetHeight(1)
    root.hint=D.Font(header,8,D.UI.C.muted);root.hint:SetPoint("LEFT",8,0)
    root.hint:SetWidth(145);root.hint:SetHeight(16)
    local optionsButton=D.Button(header,"...",24,D.ShowOptions)
    optionsButton:SetPoint("TOPRIGHT",-6,-2);optionsButton:SetHeight(15)
    root.lock=D.Button(header,"L",18,function() D.SetLocked(not D.IsLocked()) end)
    root.lock:SetPoint("TOPRIGHT",-33,-2);root.lock:SetHeight(15)
    D.player=D.MakeUnit("player","Player")
    D.target=D.MakeUnit("target","Target")
    D.targettarget=D.MakeUnit("targettarget","TargetOfTarget",true)
    root.noTarget=D.Font(root,12,{0.43,0.48,0.56});root.noTarget:SetText("No Target Selected")
    root.noTargetTarget=D.Font(root,10,{0.43,0.48,0.56});root.noTargetTarget:SetText("Target of Target · None")
    D.CreateCast();D.CreateSwing();D.CreateAuras();D.FeedbackEvent("PLAYER_LOGIN");D.ApplyLayout()
    D.waiting=false
    if D.openOptionsWhenReady then D.openOptionsWhenReady=false;D.ShowOptions() end
end

local events={"PLAYER_LOGIN","PLAYER_ENTERING_WORLD","PLAYER_TARGET_CHANGED","PLAYER_REGEN_ENABLED",
    "UNIT_STATS","SPELLS_CHANGED","PLAYER_EQUIPMENT_CHANGED",
    "PLAYER_REGEN_DISABLED","UNIT_HEALTH","UNIT_MAXHEALTH","UNIT_POWER_UPDATE","UNIT_POWER_FREQUENT",
    "UNIT_MAXPOWER","UNIT_DISPLAYPOWER","UNIT_NAME_UPDATE","UNIT_PORTRAIT_UPDATE","UNIT_LEVEL",
    "UNIT_CLASSIFICATION_CHANGED","UNIT_FACTION","UNIT_FLAGS","UNIT_CONNECTION","UNIT_TARGET","UNIT_AURA","UNIT_ATTACK_SPEED",
    "UNIT_HEAL_PREDICTION","UNIT_ABSORB_AMOUNT_CHANGED","UNIT_HEAL_ABSORB_AMOUNT_CHANGED","UNIT_SPELLCAST_SUCCEEDED","UNIT_SPELLCAST_SENT",
    "UNIT_SPELLCAST_START","UNIT_SPELLCAST_STOP","UNIT_SPELLCAST_FAILED","UNIT_SPELLCAST_INTERRUPTED",
    "UNIT_SPELLCAST_DELAYED","UNIT_SPELLCAST_CHANNEL_START","UNIT_SPELLCAST_CHANNEL_UPDATE",
    "UNIT_SPELLCAST_CHANNEL_STOP","UNIT_SPELLCAST_INTERRUPTIBLE","UNIT_SPELLCAST_NOT_INTERRUPTIBLE"}
driver:RegisterEvent("ADDON_LOADED")
for _,event in ipairs(events) do D.Method(driver,"RegisterEvent",event) end
driver:SetScript("OnEvent",function(_,event,unit,...)
    if event=="ADDON_LOADED" then if unit==ADDON then D.LoadSettings() end;return end
    if event=="PLAYER_LOGIN" then D.Initialize();return end
    if D.root then D.FeedbackEvent(event,unit,...) end
    if event=="PLAYER_REGEN_ENABLED" then
        if not D.root and D.waiting then D.Initialize() end
        D.ClearSwing()
        if D.pendingMove then StopMoving() end
        if D.pending and D.root then D.pending=false;D.ApplyLayout();D.RefreshOptions() end
        return
    end
    if not D.root then return end
    if event=="PLAYER_REGEN_DISABLED" then
        if D.moving then D.pendingMove=true end
        return
    end
    if event=="PLAYER_TARGET_CHANGED" or event=="PLAYER_ENTERING_WORLD" then
        D.ClearSwing()
        D.RefreshUnits(true);D.RefreshAuras();D.UpdateCast()
    elseif event=="UNIT_AURA" then
        if not D.String(unit) then D.RefreshAuras()
        elseif unit=="target" or unit=="player" then D.RefreshAuras(unit) end
    elseif event:find("UNIT_SPELLCAST_",1,true)==1 then
        if not D.String(unit) or unit=="target" then D.UpdateCast() end
        if not D.String(unit) or unit=="player" or unit=="target" or unit=="targettarget" then D.RefreshUnits(false) end
    elseif not D.String(unit) or unit=="player" or unit=="target" or unit=="targettarget" then
        if event=="UNIT_TARGET" and (not D.String(unit) or unit=="target") then D.ClearSwing() end
        local identity=event~="UNIT_HEALTH" and event~="UNIT_MAXHEALTH" and not event:find("POWER",1,true)
        D.RefreshUnits(identity);D.RefreshSwing()
    end
end)
driver:SetScript("OnUpdate",function(_,delta)
    if not D.root or not D.applied.enabled or not D.root:IsShown() then return end
    elapsed=elapsed+delta;identityElapsed=identityElapsed+delta
    if elapsed>=0.1 then
        elapsed=0
        local identity=identityElapsed>=0.5
        if identity then identityElapsed=0 end
        D.ObserveBarRegeneration();D.RefreshUnits(identity);D.UpdateCast();D.RefreshSwing()
    end
    D.TickCast()
    D.TickSwing()
    D.TickBarFeedback()
end)
D.driver=driver
