-- Mouse Tooltip 0.2.16, intended for WoW: Forever 1.60.1.
-- Positions and optionally scales or dismisses GameTooltip; owner/content stay native.
local ADDON_NAME, _AMX = ...
local M = _AMX and _AMX.Module and _AMX.Module("MouseTooltip") or (_AMX or {})
M.version = "0.2.16"
local SCALE_STEP = 2.5
local MAX_WIDTH_STEP = 10
local MIN_AUTO_SCALE = 0.35
local defaults = {
    enabled = true, defaultLocation = false, actionBarFixed = false, bagBankFixed = false,
    x = 16, y = -16, edge = "slide", margin = 8,
    instant = false, timing = true, detach = 0.10, linger = 0.25, fade = 0.20,
    combat = true, combatx = -20, combaty = 100, park = true,
    scaleOverride = false, scale = 100,
    maxWidthOverride = false, maxWidth = 280,
}
local limits = {
    x = { -300, 300 }, y = { -300, 300 }, margin = { 0, 64 },
    detach = { 0, 10 }, linger = { 0, 10 }, fade = { 0, 10 },
    combatx = { -10000, 10000 }, combaty = { -10000, 10000 },
    scale = { 50, 200 }, maxWidth = { 160, 600 },
}
local db, tooltip, anchor, combatAnchor
local initialized, ready, moving, defaultHooked = false, false, false, false
local needsAnchor, fallbackMode = true, nil
local lastLeft, lastTop
local lastCombatX, lastCombatY, attachedAnchor
local combatCoordsDirty = true
local savedNativeScales, appliedScales, scaleDirty = {}, {}, false
local status = "waiting"
local Position, Invalidate
local fadeHooked, leaveRequested, managingDismiss = false, false, false
local dismiss, restoreAlpha
local detachStart, detachUntil
local UpdateDismiss
local hoverOwner, hoverReady
local nativeOwner, actionBarOwner, bagBankOwner, queuedFade = true, false, false, false
local lastBlocked
local hiding = false
local worldUnit, worldUnitEnded = false, false
local worldDataHooks = {}
local CheckWorldHover
local mapFrames = {}

local function Secret(value)
    return issecretvalue and issecretvalue(value) or false
end

local function Number(value)
    return not Secret(value) and type(value) == "number" and value == value and
        value > -math.huge and value < math.huge
end

local function Say(message)
    DEFAULT_CHAT_FRAME:AddMessage("|cff80d5ffMouse Tooltip:|r " .. message)
end

local function SnapScale(value)
    local lo, hi = limits.scale[1], limits.scale[2]
    if not Number(value) then return defaults.scale end
    local steps = math.floor((value - lo) / SCALE_STEP + 0.5)
    local snapped = lo + steps * SCALE_STEP
    snapped = math.floor(snapped * 10000 + 0.5) / 10000
    if snapped < lo then snapped = lo elseif snapped > hi then snapped = hi end
    return snapped
end

local function FormatScale(value)
    if not Number(value) then return "100%" end
    return string.format("%.2f", value):gsub("0+$", ""):gsub("%.$", "") .. "%"
end

local function SnapMaxWidth(value)
    local lo, hi = limits.maxWidth[1], limits.maxWidth[2]
    if not Number(value) then return defaults.maxWidth end
    local steps = math.floor((value - lo) / MAX_WIDTH_STEP + 0.5)
    local snapped = lo + steps * MAX_WIDTH_STEP
    if snapped < lo then snapped = lo elseif snapped > hi then snapped = hi end
    return snapped
end

local function FormatWidth(value)
    return tostring(math.floor(SnapMaxWidth(value) + 0.5)) .. "px"
end

local function LoadSettings()
    if type(MouseTooltipDB) ~= "table" then
        MouseTooltipDB = {}
    end
    db = MouseTooltipDB
    -- Apply the redesigned defaults once, including existing installations.
    -- Keep their coordinates, durations and unrelated preferences intact.
    if Secret(db.behaviorVersion) or db.behaviorVersion ~= 2 then
        db.instant, db.timing, db.combat, db.park = false, true, true, true
        db.behaviorVersion = 2
    end
    for key, value in pairs(defaults) do
        if Secret(db[key]) or type(db[key]) ~= type(value) then
            db[key] = value
        end
    end
    for key, range in pairs(limits) do
        if not Number(db[key]) or db[key] < range[1] or db[key] > range[2] then
            db[key] = defaults[key]
        end
    end
    if db.edge ~= "slide" and db.edge ~= "flip" then
        db.edge = defaults.edge
    end
    db.scale = SnapScale(db.scale)
    db.maxWidth = SnapMaxWidth(db.maxWidth)
    if db.scaleOverride and db.maxWidthOverride then
        db.maxWidthOverride = false
    end
end

local function CanEditFrame(frame)
    if Secret(frame) or not frame then
        return false
    end
    local forbidden = frame:IsForbidden()
    if Secret(forbidden) or forbidden then
        return false
    end
    if InCombatLockdown and InCombatLockdown() then
        local protected = frame:IsProtected()
        if Secret(protected) or protected then
            return false
        end
    end
    return true
end

local function CanEdit()
    return not nativeOwner and CanEditFrame(tooltip)
end

local spellbookRoots = {
    "PlayerSpellsFrame", "SpellBookFrame", "SpellBookSideTabsFrame", "SpellBookSpellIconsFrame",
}
local actionBarRoots = {
    "MainActionBar", "MainMenuBar", "MainMenuBarArtFrame",
    "MultiBarBottomLeft", "MultiBarBottomRight", "MultiBarRight", "MultiBarLeft",
    "MultiBar5", "MultiBar6", "MultiBar7",
    "OverrideActionBar", "PossessActionBar", "PetActionBar", "StanceBar",
    "ExtraAbilityContainer", "ExtraActionBarFrame", "SpellFlyout",
}
local actionBarNamePatterns = {
    "^ActionButton%d+$",
    "^MultiBar.+Button%d+$",
    "^PetActionButton%d+$",
    "^StanceButton%d+$",
    "^PossessButton%d+$",
    "^OverrideActionBarButton%d+$",
    "^BonusActionButton%d+$",
    "^ExtraActionButton%d+$",
    "^SpellFlyoutButton%d+$",
    "^BT4Button%d+$",
    "^DominosActionButton%d+$",
    "^ElvUI_Bar%d+Button%d+$",
}
local bagBankRoots = {
    "ContainerFrameContainer", "ContainerFrameCombinedBags",
    "ContainerFrame1", "ContainerFrame2", "ContainerFrame3", "ContainerFrame4",
    "ContainerFrame5", "ContainerFrame6", "ContainerFrame7", "ContainerFrame8",
    "ContainerFrame9", "ContainerFrame10", "ContainerFrame11", "ContainerFrame12",
    "ContainerFrame13",
    "BankFrame", "BankSlotsFrame", "BankPanel", "ReagentBankFrame", "AccountBankPanel",
}
local bagBankNamePatterns = {
    "^ContainerFrame%d+Item%d+$",
    "^ContainerFrame%d+$",
    "^BankFrameItem%d+$",
    "^BankFrameBag%d+$",
    "^ReagentBankFrameItem%d+$",
    "^Bagnon",
    "^Combuctor",
    "^Baganator",
    "^ElvUI_ContainerFrame",
    "^ElvUI_BankContainerFrame",
    "^ARKINV_Frame",
    "^AdiBags",
    "^BetterBags",
    "^LiteBag",
    "^OneBag",
    "^OneBank",
}
local function MatchesNamePattern(frame, patterns)
    if type(frame.GetName) ~= "function" then return false end
    local name = frame:GetName()
    if Secret(name) or type(name) ~= "string" then return false end
    for _, pat in ipairs(patterns) do
        if name:match(pat) then return true end
    end
    return false
end
local function IsActionBarName(frame)
    return MatchesNamePattern(frame, actionBarNamePatterns)
end
local function IsBagBankName(frame)
    return MatchesNamePattern(frame, bagBankNamePatterns)
end
local function InspectOwner(owner)
    if Secret(owner) or not owner then return true, false, false end
    local cur = owner
    local isActionBar, isBagBank, sawProtected, reachedRoot = false, false, false, false
    for _ = 1, 50 do
        if Secret(cur) then return true, false, false end
        if cur == UIParent or cur == WorldFrame then
            reachedRoot = true
            break
        end
        for _, name in ipairs(spellbookRoots) do
            if cur == _G[name] then return true, false, false end
        end
        if type(cur.IsForbidden) ~= "function" or type(cur.IsProtected) ~= "function" or
            type(cur.GetParent) ~= "function" then
            return true, false, false
        end
        local forbidden = cur:IsForbidden()
        if Secret(forbidden) or forbidden then return true, false, false end
        if not isActionBar then
            for _, name in ipairs(actionBarRoots) do
                if cur == _G[name] then
                    isActionBar = true
                    break
                end
            end
            if not isActionBar and IsActionBarName(cur) then
                isActionBar = true
            end
        end
        if not isBagBank then
            for _, name in ipairs(bagBankRoots) do
                if cur == _G[name] then
                    isBagBank = true
                    break
                end
            end
            if not isBagBank and IsBagBankName(cur) then
                isBagBank = true
            end
        end
        local protected = cur:IsProtected()
        if Secret(protected) then return true, false, false end
        if protected then sawProtected = true end
        cur = cur:GetParent()
        if not cur then
            reachedRoot = true
            break
        end
    end
    if not reachedRoot then return true, false, false end
    if isActionBar or isBagBank then return false, isActionBar, isBagBank end
    if sawProtected then return true, false, false end
    return false, false, false
end
local function ClassifyOwner(owner)
    local ok, native, isActionBar, isBagBank = pcall(InspectOwner, owner)
    if not ok then return true, false, false end
    return native == true, isActionBar == true, isBagBank == true
end
local function FixedByOwner()
    return (actionBarOwner and db.actionBarFixed == true) or (bagBankOwner and db.bagBankFixed == true)
end

local function SetCombatAnchor(x, y)
    if tooltip then
        local forbidden = tooltip:IsForbidden()
        if Secret(forbidden) or forbidden then
            return false
        end
    end
    if not CanEditFrame(combatAnchor) then
        return false
    end
    if x ~= lastCombatX or y ~= lastCombatY then
        local wasMoving = moving
        moving = true
        combatAnchor:ClearAllPoints()
        combatAnchor:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", x, y)
        moving = wasMoving
        lastCombatX, lastCombatY = x, y
    end
    return true
end

local function ApplyCombatCoordinates()
    if SetCombatAnchor(db.combatx, db.combaty) then
        combatCoordsDirty = false
        return true
    end
    return false
end

local function FrameTargetScaleMaxWidth(frame, nativeScale, maxWidth)
    local vis = type(frame.IsVisible) == "function" and frame:IsVisible() or false
    if Secret(vis) or not vis then
        return nativeScale
    end
    local rawW = type(frame.GetWidth) == "function" and frame:GetWidth() or nil
    local rootScale = UIParent and type(UIParent.GetEffectiveScale) == "function" and UIParent:GetEffectiveScale() or nil
    local parent = type(frame.GetParent) == "function" and frame:GetParent() or nil
    local parentScale = (parent and not Secret(parent) and type(parent.GetEffectiveScale) == "function" and parent:GetEffectiveScale()) or rootScale
    if not Number(rawW) or rawW <= 0 or not Number(rootScale) or rootScale <= 0 or not Number(parentScale) or parentScale <= 0 then
        return nil
    end
    local ratio = parentScale / rootScale
    local nativeVisualW = rawW * nativeScale * ratio
    if nativeVisualW > maxWidth then
        local computed = maxWidth / (rawW * ratio)
        return math.max(MIN_AUTO_SCALE, math.min(nativeScale, computed))
    end
    return nativeScale
end

local function ApplyFrameScale(frame, mode, fixedTarget, maxWidth, forceRestoreHidden)
    if not frame or Secret(frame) or not CanEditFrame(frame) or
        type(frame.GetScale) ~= "function" or type(frame.SetScale) ~= "function" then
        return false, false
    end
    local cur = frame:GetScale()
    if not Number(cur) or cur <= 0 then
        return false, false
    end
    if mode == "scale" then
        if savedNativeScales[frame] == nil then
            savedNativeScales[frame] = cur
        end
        appliedScales[frame] = true
        if math.abs(cur - fixedTarget) > 0.0001 then
            frame:SetScale(fixedTarget)
            return true, true
        end
        return true, false
    elseif mode == "maxwidth" then
        if savedNativeScales[frame] == nil then
            savedNativeScales[frame] = cur
        end
        local nativeScale = savedNativeScales[frame]
        if not Number(nativeScale) or nativeScale <= 0 then nativeScale = 1 end
        local target = forceRestoreHidden and nativeScale or FrameTargetScaleMaxWidth(frame, nativeScale, maxWidth)
        if target == nil then
            return true, false
        end
        appliedScales[frame] = true
        if math.abs(cur - target) > 0.0001 then
            frame:SetScale(target)
            return true, true
        end
        return true, false
    else
        if appliedScales[frame] then
            local restore = savedNativeScales[frame]
            if not Number(restore) or restore <= 0 then restore = 1 end
            local changed = false
            if math.abs(cur - restore) > 0.0001 then
                frame:SetScale(restore)
                changed = true
            end
            appliedScales[frame] = nil
            savedNativeScales[frame] = nil
            return true, changed
        end
        return true, false
    end
end

local function ApplyScale(forceRestoreHidden)
    if not ready or not tooltip then
        return false
    end
    local mode = "none"
    if db.enabled == true then
        if db.scaleOverride == true then
            mode = "scale"
        elseif db.maxWidthOverride == true then
            mode = "maxwidth"
        end
    end
    local fixedTarget = SnapScale(db.scale) / 100
    local maxW = SnapMaxWidth(db.maxWidth)
    local allOK, tipChanged = true, false
    local tipOK, changed = ApplyFrameScale(tooltip, mode, fixedTarget, maxW, forceRestoreHidden)
    if not tipOK then allOK = false end
    if changed then tipChanged = true end
    for _, name in ipairs({ "ShoppingTooltip1", "ShoppingTooltip2" }) do
        local sub = _G[name]
        if sub and not Secret(sub) then
            local ok = ApplyFrameScale(sub, mode, fixedTarget, maxW, forceRestoreHidden)
            if not ok then allOK = false end
        end
    end
    if tipChanged then
        lastLeft, lastTop = nil, nil
        needsAnchor = true
    end
    scaleDirty = not allOK
    return allOK
end

local function RestoreAlpha()
    if restoreAlpha ~= nil and CanEdit() and type(tooltip.SetAlpha) == "function" then
        tooltip:SetAlpha(restoreAlpha)
        restoreAlpha = nil
    end
end

local function CancelDismiss()
    if managingDismiss then
        return
    end
    leaveRequested = false
    queuedFade = false
    detachStart, detachUntil = nil, nil
    if dismiss then
        restoreAlpha = dismiss.alpha
        dismiss = nil
    end
    -- Hooks can run while Blizzard is resetting or changing the owner.
    -- Restore alpha on our next safe update, after that transition ends.
end

local function HideNow()
    local wasManaging, wasHiding = managingDismiss, hiding
    hiding, managingDismiss = true, false
    tooltip:Hide()
    managingDismiss, hiding = wasManaging, wasHiding
end

local function MapShown(frame)
    local forbidden = frame:IsForbidden()
    if Secret(forbidden) or forbidden then return false end
    local shown = frame:IsShown()
    return not Secret(shown) and shown == true
end

local function OwnerInMap(owner, map)
    -- New map-pin/control tooltips remain usable. An underlying world unit
    -- or action-bar owner must not resurrect the tooltip that opening hid.
    for _ = 1, 50 do
        if not owner or Secret(owner) then return false end
        if owner == map then return true end
        if type(owner.IsForbidden) ~= "function" or type(owner.GetParent) ~= "function" then return false end
        local forbidden = owner:IsForbidden()
        if Secret(forbidden) or forbidden then return false end
        owner = owner:GetParent()
    end
    return false
end

local function MapBlocksTooltip()
    -- The Shift+M zone map is an overlay you can leave open while playing.
    -- It dismisses the existing tooltip once, but only the full map blocks
    -- subsequent tooltips from controls and units behind it.
    local frame = WorldMapFrame
    return frame and not Secret(frame) and mapFrames[frame] and MapShown(frame) and not OwnerInMap(hoverOwner, frame)
end

local function HideForMap(force)
    if not ready or not db.enabled or not CanEdit() or (not force and not MapBlocksTooltip()) then
        return false
    end
    CancelDismiss()
    HideNow()
    hoverReady = false
    status = "hidden by map"
    return true
end

local function TryMapHooks()
    -- Both maps dismiss once when opened. ADDON_LOADED retries discovery;
    -- never hook the ordinary, always-visible circular Minimap frame.
    for _, name in ipairs({ "WorldMapFrame", "BattlefieldMapFrame" }) do
        local frame = _G[name]
        if frame and not Secret(frame) and not mapFrames[frame] then
            local forbidden = frame:IsForbidden()
            if not Secret(forbidden) and not forbidden then
                mapFrames[frame] = true
                frame:HookScript("OnShow", function() HideForMap(true) end)
            end
        end
    end
    HideForMap(false)
end

local function IsWorldOwner(owner)
    return owner and (owner == UIParent or owner == WorldFrame)
end

local function WorldOwner()
    return IsWorldOwner(hoverOwner)
end

local function UnitHovered()
    if type(UnitExists) == "function" then
        local ok, over = pcall(UnitExists, "mouseover")
        if ok and not Secret(over) and type(over) == "boolean" then
            return over
        end
    end
end

local function OwnerHovered()
    if not hoverOwner or WorldOwner() then
        return nil
    end
    -- Only public frame state is needed. Never inspect tooltip content or units.
    local ok, over = pcall(function()
        local forbidden = hoverOwner:IsForbidden()
        if Secret(forbidden) or forbidden then return nil end
        return hoverOwner:IsMouseOver()
    end)
    if ok and not Secret(over) and type(over) == "boolean" then
        return over
    end
end

local function ContinuingLeave()
    if leaveRequested and worldUnit and WorldOwner() then
        -- UIParent is not the hovered enemy. Selection/content refreshes
        -- cannot cancel a departure while no unit is under the mouse.
        return UnitHovered() == false
    end
    return leaveRequested and OwnerHovered() == false
end

local function DetachPending()
    if not detachUntil then return false end
    local now = type(GetTime) == "function" and GetTime() or nil
    if not db.park or db.defaultLocation or FixedByOwner() or (InCombatLockdown and InCombatLockdown()) then
        -- Combat entry and park-off skip the remaining delay. Once detached,
        -- leaving combat or enabling park cannot reattach the old tooltip.
        if dismiss and Number(now) then dismiss.start = math.min(now, detachUntil) end
    elseif not Number(now) or now < detachUntil then
        return true
    end
    detachStart, detachUntil = nil, nil
    return false
end

local function RequestDismissal()
    if not ready or not db.enabled or not CanEdit() then
        return false
    end
    if HideForMap(false) then return true end
    local visible = tooltip:IsVisible()
    if Secret(visible) or not visible then
        return false
    end
    local firstLeave = not leaveRequested
    leaveRequested = true
    if db.instant or (db.timing and db.linger == 0 and db.fade == 0) then
        HideNow()
        return true
    end
    if firstLeave and not db.defaultLocation and not FixedByOwner() and db.park and db.detach > 0 and
        not (InCombatLockdown and InCombatLockdown()) and type(GetTime) == "function" then
        local now = GetTime()
        if Number(now) then detachStart, detachUntil = now, now + db.detach end
    end
    -- Out of combat, keep following the cursor until detachment is due.
    Position()
    if not db.timing then
        return false
    end
    if not dismiss then
        if type(GetTime) ~= "function" or type(tooltip.GetAlpha) ~= "function" or
            type(tooltip.SetAlpha) ~= "function" then
            return false
        end
        RestoreAlpha()
        local alpha, now = tooltip:GetAlpha(), GetTime()
        -- Never calculate with a protected alpha. The native fade continues.
        if not Number(alpha) or alpha < 0 or alpha > 1 or not Number(now) then
            return false
        end
        dismiss = { alpha = alpha, start = detachUntil or now }
    end
    -- Show cancels the tooltip engine's native fade, even while already shown.
    -- Keep our post-hook from mistaking this internal Show for a new hover.
    managingDismiss = true
    tooltip:Show()
    managingDismiss = false
    if dismiss then
        dismiss.lastAlpha = nil
        -- Repeated FadeOut requests retain the original start time.
        UpdateDismiss()
    end
    return true
end

CheckWorldHover = function()
    if managingDismiss or hiding or not ready or not db.enabled or not worldUnit or
        not WorldOwner() or not hoverReady or not CanEdit() then
        return
    end
    local over = UnitHovered()
    if over == true then
        worldUnitEnded = false
        if leaveRequested then CancelDismiss() end
    elseif over == false then
        if worldUnitEnded then
            -- Some selected-unit refreshes can Show again after final Hide.
            -- Keep those stale tooltips hidden until a real hover returns.
            HideNow()
        elseif not leaveRequested then
            RequestDismissal()
        end
    end
end

UpdateDismiss = function()
    RestoreAlpha()
    if not leaveRequested or not db.enabled or not CanEdit() then
        return
    end
    if db.instant then
        HideNow()
        return
    end
    if not dismiss then
        return
    end
    if not db.timing then
        restoreAlpha, dismiss = dismiss.alpha, nil
        RestoreAlpha()
        -- Keep the departure phase when returning to native fade timing.
        -- Calling CancelDismiss here would restart a pending detach delay.
        tooltip:FadeOut()
        return
    end
    local now = GetTime()
    if not Number(now) then
        return
    end
    local elapsed = math.max(0, now - dismiss.start)
    if elapsed >= db.linger + db.fade then
        HideNow()
        return
    end
    local alpha = dismiss.alpha
    if elapsed > db.linger and db.fade > 0 then
        alpha = alpha * (1 - (elapsed - db.linger) / db.fade)
    end
    if alpha ~= dismiss.lastAlpha then
        tooltip:SetAlpha(alpha)
        dismiss.lastAlpha = alpha
    end
end

local function ApplyDismissSettings()
    if not leaveRequested or not CanEdit() then
        return
    end
    if detachUntil then
        detachUntil = detachStart + db.detach
        if dismiss then dismiss.start = detachUntil end
        Position()
    end
    if dismiss then
        UpdateDismiss()
    elseif db.instant or db.timing then
        RequestDismissal()
    end
end

local function TryFadeHook()
    if ready and not fadeHooked and type(tooltip.FadeOut) == "function" then
        hooksecurefunc(tooltip, "FadeOut", function()
            if not managingDismiss and not hiding and db.enabled and not nativeOwner then
                queuedFade = true
            end
        end)
        fadeHooked = true
    end
end

local function TryWorldDataHooks()
    if not ready or type(TooltipDataProcessor) ~= "table" or
        type(TooltipDataProcessor.AddTooltipPostCall) ~= "function" or
        type(Enum) ~= "table" or type(Enum.TooltipDataType) ~= "table" then
        return
    end
    -- Typed callbacks identify the native content category. Their data
    -- argument is deliberately not read, copied or used in calculations.
    for _, name in ipairs({ "Unit", "Object", "Item", "Spell" }) do
        local kind, isUnit = Enum.TooltipDataType[name], name == "Unit"
        if Number(kind) and not worldDataHooks[kind] then
            TooltipDataProcessor.AddTooltipPostCall(kind, function(tip)
                if Secret(tip) or tip ~= tooltip or nativeOwner then return end
                if isUnit then
                    worldUnit = not not WorldOwner()
                elseif UnitHovered() ~= true then
                    local wasUnit = worldUnit
                    worldUnit, worldUnitEnded = false, false
                    if wasUnit then CancelDismiss() end
                end
            end)
            worldDataHooks[kind] = true
        end
    end
end

local function Clamp(value, low, high)
    return math.max(low, math.min(high, value))
end

local function ClampPlacement(left, top, width, height, screenWidth, screenHeight)
    local marginX = math.min(db.margin, screenWidth / 2)
    local marginY = math.min(db.margin, screenHeight / 2)
    -- An oversized tooltip keeps its left/top border visible; no text scaling.
    left = Clamp(left, marginX, math.max(marginX, screenWidth - marginX - width))
    top = Clamp(top, math.min(screenHeight - marginY, marginY + height), screenHeight - marginY)
    return left, top
end

local function Placement(cx, cy, width, height, screenWidth, screenHeight)
    local marginX = math.min(db.margin, screenWidth / 2)
    local marginY = math.min(db.margin, screenHeight / 2)
    local gapX, gapY = math.abs(db.x), math.abs(db.y)
    local right = db.x >= 0
    local above = db.y > 0
    local preferredLeft = right and cx + gapX or cx - gapX - width
    local alternateLeft = right and cx - gapX - width or cx + gapX
    local preferredTop = above and cy + gapY + height or cy - gapY
    local alternateTop = above and cy - gapY or cy + gapY + height
    local left, top = preferredLeft, preferredTop

    if db.edge == "flip" then
        local preferredFitsX = left >= marginX and left + width <= screenWidth - marginX
        local alternateFitsX = alternateLeft >= marginX and alternateLeft + width <= screenWidth - marginX
        if not preferredFitsX and alternateFitsX then
            left = alternateLeft
        end
        local preferredFitsY = top <= screenHeight - marginY and top - height >= marginY
        local alternateFitsY = alternateTop <= screenHeight - marginY and alternateTop - height >= marginY
        if not preferredFitsY and alternateFitsY then
            top = alternateTop
        end
    end

    -- Slide also handles an axis with too little space on either side.
    return ClampPlacement(left, top, width, height, screenWidth, screenHeight)
end

local function NativeCursorFallback()
    if needsAnchor or fallbackMode ~= "cursor" then
        moving = true
        -- Protected geometry stays inside the engine; never calculate with it.
        -- The native tooltip template retains its screen clamping.
        tooltip:ClearAllPoints()
        tooltip:SetAnchorType("ANCHOR_CURSOR", db.x, db.y)
        moving = false
    end
    needsAnchor = false
    fallbackMode = "cursor"
    attachedAnchor = nil
    lastLeft, lastTop = nil, nil
    status = "native cursor fallback (unavailable geometry)"
end

local function NativeCombatFallback()
    if needsAnchor or fallbackMode ~= "combat" then
        moving = true
        -- Anchor through the UIParent-scaled helper so unavailable tooltip
        -- geometry never enters Lua arithmetic. Native screen clamping stays.
        if not SetCombatAnchor(db.combatx, db.combaty) then
            moving = false
            status = "restricted combat anchor"
            return
        end
        tooltip:SetAnchorType("ANCHOR_NONE")
        tooltip:ClearAllPoints()
        tooltip:SetPoint("BOTTOMRIGHT", combatAnchor, "BOTTOMRIGHT", 0, 0)
        moving = false
    end
    needsAnchor = false
    fallbackMode = "combat"
    attachedAnchor = combatAnchor
    lastLeft, lastTop = nil, nil
    status = "fixed location (native screen clamping)"
end

Position = function()
    if moving or not ready then
        return
    end
    if not db.enabled then
        status = "disabled"
        return
    end
    if nativeOwner then
        status = "native tooltip for protected or unknown UI"
        return
    end
    if MapBlocksTooltip() then return end
    -- Coordinate edits can move our own anchor even if the tooltip cannot
    -- currently be reanchored. The helper has its own restriction checks.
    if combatCoordsDirty then
        ApplyCombatCoordinates()
    end
    if not CanEdit() then
        status = "restricted tooltip"
        return
    end
    ApplyScale()
    if db.defaultLocation then
        needsAnchor = false
        fallbackMode = nil
        attachedAnchor = nil
        lastLeft, lastTop = nil, nil
        status = "default tooltip location"
        return
    end
    local visible = tooltip:IsVisible()
    if Secret(visible) or not visible then
        status = "hidden"
        return
    end

    local waitingToDetach = DetachPending()
    local fixedActionBar = actionBarOwner and db.actionBarFixed == true
    local fixedBagBank = bagBankOwner and db.bagBankFixed == true
    local fixedCombat = fixedActionBar or fixedBagBank or
        (db.park and leaveRequested and not waitingToDetach) or
        (db.combat and InCombatLockdown and InCombatLockdown())
    local rootScale = UIParent:GetEffectiveScale()
    local tipScale = tooltip:GetEffectiveScale()
    local width, height = tooltip:GetWidth(), tooltip:GetHeight()
    local screenWidth, screenHeight = UIParent:GetWidth(), UIParent:GetHeight()
    if not Number(rootScale) or not Number(tipScale) or not Number(width) or not Number(height) or
        not Number(screenWidth) or not Number(screenHeight) then
        if fixedCombat then
            NativeCombatFallback()
        else
            NativeCursorFallback()
        end
        return
    end
    if rootScale <= 0 or tipScale <= 0 or width <= 0 or height <= 0 or screenWidth <= 0 or screenHeight <= 0 then
        -- Initial sizing may not be ready at Show. Give the native engine our
        -- cursor/fixed anchor now instead of exposing the default corner.
        if fixedCombat then NativeCombatFallback()
        else NativeCursorFallback() end
        return
    end

    -- Work in UIParent units, including differently scaled tooltip frames.
    width, height = width * tipScale / rootScale, height * tipScale / rootScale
    local left, top
    if fixedCombat then
        -- The tooltip's bottom-right corner is offset from the screen's
        -- bottom-right corner. Content grows upward and to the left.
        left, top = ClampPlacement(screenWidth + db.combatx - width, db.combaty + height,
            width, height, screenWidth, screenHeight)
    else
        local cx, cy = GetCursorPosition()
        if not Number(cx) or not Number(cy) then
            NativeCursorFallback()
            return
        end
        cx, cy = cx / rootScale, cy / rootScale
        left, top = Placement(cx, cy, width, height, screenWidth, screenHeight)
    end
    moving = true
    local targetAnchor, point, relativePoint
    if fixedCombat then
        if not SetCombatAnchor(left + width - screenWidth, top - height) then
            moving = false
            status = "restricted combat anchor"
            return
        end
        targetAnchor, point, relativePoint = combatAnchor, "BOTTOMRIGHT", "BOTTOMRIGHT"
    elseif left ~= lastLeft or top ~= lastTop then
        anchor:ClearAllPoints()
        anchor:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", left, top)
        lastLeft, lastTop = left, top
    end
    if not fixedCombat then
        targetAnchor, point, relativePoint = anchor, "TOPLEFT", "BOTTOMLEFT"
    end
    if needsAnchor or fallbackMode or attachedAnchor ~= targetAnchor then
        -- Keep the original owner: replacing it would disrupt native hover updates.
        tooltip:SetAnchorType("ANCHOR_NONE")
        tooltip:ClearAllPoints()
        -- Zero offsets avoid mixed-scale SetPoint offset ambiguity.
        tooltip:SetPoint(point, targetAnchor, relativePoint, 0, 0)
    end
    attachedAnchor = targetAnchor
    moving = false
    needsAnchor, fallbackMode = false, nil
    status = fixedCombat and (
        fixedActionBar and "fixed location (action bar)" or
        (fixedBagBank and "fixed location (bags/bank)" or
        (leaveRequested and "fixed location (dismissal)" or "fixed location (combat)"))
    ) or (waitingToDetach and "following cursor (detach delay)" or "following cursor")
end

Invalidate = function()
    if moving or not ready then
        return
    end
    needsAnchor = true
    fallbackMode = nil
    -- Native item tooltips clear/set several anchors while rebuilding their
    -- contents. Reanchoring inside those calls can add opposing corners and
    -- constrain the backdrop to zero size. Only mark it dirty here; the
    -- Show and OnUpdate post-hooks position it after native layout finishes.
end

local function TryHook()
    if not initialized then
        return
    end
    if not defaultHooked and type(GameTooltip_SetDefaultAnchor) == "function" then
        hooksecurefunc("GameTooltip_SetDefaultAnchor", function(tip)
            if tip == tooltip then
                Invalidate()
            end
        end)
        defaultHooked = true
    end
    if ready then
        TryMapHooks()
        TryFadeHook()
        TryWorldDataHooks()
        return
    end
    local tip = GameTooltip
    if not tip or Secret(tip) or type(GetCursorPosition) ~= "function" or not UIParent then
        return
    end
    local forbidden = tip:IsForbidden()
    if Secret(forbidden) or forbidden or type(tip.SetAnchorType) ~= "function" then
        return
    end
    tooltip = tip
    anchor = CreateFrame("Frame", nil, UIParent)
    anchor:SetSize(1, 1)
    anchor:EnableMouse(false)
    combatAnchor = CreateFrame("Frame", nil, UIParent)
    combatAnchor:SetSize(1, 1)
    combatAnchor:EnableMouse(false)
    ApplyCombatCoordinates()
    ready = true
    ApplyScale()
    if type(tooltip.GetOwner) == "function" then
        local ok, owner = pcall(tooltip.GetOwner, tooltip)
        if ok and not Secret(owner) then hoverOwner = owner end
        nativeOwner, actionBarOwner, bagBankOwner = ClassifyOwner(hoverOwner)
    end
    hooksecurefunc(tooltip, "SetOwner", function(_, owner)
        local newOwner = not Secret(owner) and owner or nil
        local sameOwner = newOwner == hoverOwner or
            (worldUnit and WorldOwner() and IsWorldOwner(newOwner))
        if not sameOwner or not ContinuingLeave() then
            CancelDismiss()
        end
        hoverOwner = newOwner
        nativeOwner, actionBarOwner, bagBankOwner = ClassifyOwner(owner)
        if nativeOwner then
            CancelDismiss()
            restoreAlpha = nil
        end
        if not WorldOwner() then
            worldUnit, worldUnitEnded = false, false
        elseif UnitHovered() == true then
            worldUnit, worldUnitEnded = true, false
        end
        hoverReady = false
        Invalidate()
    end)
    -- Leave Hide native. Spellbook and other Blizzard handlers call it on
    -- secure paths; replacing the method can taint the rest of their work.
    for _, method in ipairs({ "SetAnchorType", "SetPoint", "ClearAllPoints" }) do
        hooksecurefunc(tooltip, method, Invalidate)
    end
    -- Show finishes native layout before returning. Position in that same
    -- call, including repeated Show calls while already visible, so a new
    -- hover never waits for the next OnUpdate at the default screen corner.
    hooksecurefunc(tooltip, "Show", function()
        if nativeOwner or managingDismiss or hiding then return end
        if HideForMap(false) then return end
        -- An old UI owner can refresh/Show its tooltip during the linger.
        -- Only a fresh hover may cancel that dismissal, not a stale refresh.
        if WorldOwner() and UnitHovered() == true then
            worldUnit, worldUnitEnded = true, false
        end
        if not ContinuingLeave() then
            CancelDismiss()
            -- Native Show already restored opacity for this fresh tooltip.
            restoreAlpha = nil
        end
        hoverReady = true
        Position()
        if dismiss then
            dismiss.lastAlpha = nil
        end
    end)
    tooltip:HookScript("OnShow", function()
        if nativeOwner or managingDismiss or hiding then return end
        if HideForMap(false) then return end
        if not ContinuingLeave() then
            CancelDismiss()
        end
        Invalidate()
        -- Also covers becoming visible when a hidden parent is shown.
        Position()
    end)
    tooltip:HookScript("OnSizeChanged", Invalidate)
    tooltip:HookScript("OnUpdate", function()
        if nativeOwner or not db.enabled or HideForMap(false) then return end
        if queuedFade then
            queuedFade = false
            RequestDismissal()
        end
        CheckWorldHover()
        Position()
        UpdateDismiss()
    end)
    tooltip:HookScript("OnTooltipCleared", function()
        if not ContinuingLeave() then
            CancelDismiss()
        end
    end)
    tooltip:HookScript("OnHide", function()
        if not nativeOwner and db.enabled and db.maxWidthOverride and not db.scaleOverride then
            ApplyScale(true)
        end
        if worldUnit and leaveRequested then worldUnitEnded = true end
        worldUnit = false
        CancelDismiss()
        hoverReady = false
        needsAnchor, fallbackMode = true, nil
        attachedAnchor = nil
        lastLeft, lastTop = nil, nil
        status = "hidden"
    end)
    TryMapHooks()
    TryFadeHook()
    TryWorldDataHooks()
    Position()
end

local function Debug()
    local version, build, _, interface = GetBuildInfo()
    Say("v0.2.16; client " .. version .. "; build " .. build .. "; interface " .. interface .. ".")
    Say("enabled=" .. tostring(db.enabled) .. "; default location=" .. tostring(db.defaultLocation) ..
        "; fixed on action bars=" .. tostring(db.actionBarFixed) ..
        "; fixed on bags/bank=" .. tostring(db.bagBankFixed) ..
        "; x=" .. db.x .. "; y=" .. db.y ..
        "; edge=" .. db.edge .. "; margin=" .. db.margin .. "; status=" .. status .. ".")
    Say("scale override=" .. tostring(db.scaleOverride) .. "; scale=" .. FormatScale(db.scale) ..
        "; max width override=" .. tostring(db.maxWidthOverride) .. "; maxwidth=" .. FormatWidth(db.maxWidth) ..
        "; applied=" .. tostring(appliedScales[tooltip] == true) .. "; pending=" .. tostring(scaleDirty) .. ".")
    Say("fixed in combat=" .. tostring(db.combat) .. "; park on leave=" .. tostring(db.park) .. "; fixedx=" .. db.combatx ..
        "; fixedy=" .. db.combaty .. "; anchor=screen BOTTOMRIGHT.")
    Say("Applied fixed anchor: x=" .. tostring(lastCombatX) .. "; y=" .. tostring(lastCombatY) ..
        "; pending=" .. tostring(combatCoordsDirty) .. ". Screen clamping may adjust requested offsets.")
    Say("instant=" .. tostring(db.instant) .. "; timing=" .. tostring(db.timing) ..
        "; detach delay=" .. db.detach .. "s; linger=" .. db.linger .. "s; fade=" .. db.fade .. "s; fade hook=" .. tostring(fadeHooked) ..
        "; dismissal=" .. (detachUntil and "detach delay" or dismiss and "custom" or leaveRequested and "native fade" or "idle") .. ".")
    Say(lastBlocked and ("Last blocked UI action this session: " .. lastBlocked) or "No blocked UI action captured this session.")
end

function M.SetDefaultLocation(enabled, silent)
    if not initialized then return false end
    db.defaultLocation = enabled == true
    if db.defaultLocation then
        detachStart, detachUntil = nil, nil
        attachedAnchor, fallbackMode, lastLeft, lastTop = nil, nil, nil, nil
        if CanEdit() then
            local vis = tooltip:IsVisible()
            if not Secret(vis) and vis then
                HideNow()
            end
        end
        status = "default tooltip location"
    else
        Invalidate()
        Position()
    end
    if not silent then
        Say("Use default tooltip location = " ..
            (db.defaultLocation and "on (cursor follow and fixed location disabled)" or "off") .. ".")
    end
    return true
end

function M.SetActionBarFixed(enabled, silent)
    if not initialized then return false end
    db.actionBarFixed = enabled == true
    Invalidate()
    Position()
    if not silent then
        Say("Fixed location on action bars = " .. (db.actionBarFixed and "on" or "off") ..
            "; fixedx=" .. db.combatx .. "; fixedy=" .. db.combaty .. ".")
    end
    return true
end

function M.SetBagBankFixed(enabled, silent)
    if not initialized then return false end
    db.bagBankFixed = enabled == true
    Invalidate()
    Position()
    if not silent then
        Say("Fixed location on bags and bank = " .. (db.bagBankFixed and "on" or "off") ..
            "; fixedx=" .. db.combatx .. "; fixedy=" .. db.combaty .. ".")
    end
    return true
end

function M.SetScaleOverride(enabled, silent)
    if not initialized then return false end
    db.scaleOverride = enabled == true
    if db.scaleOverride then
        db.maxWidthOverride = false
    end
    local ok = ApplyScale()
    Invalidate()
    Position()
    if not silent then
        Say("Tooltip scale override = " .. (db.scaleOverride and "on" or "off") ..
            " (scale=" .. FormatScale(db.scale) .. ").")
        if not ok and ready then
            Say("Scale override saved; the tooltip is currently restricted and will update when unlocked.")
        end
    end
    return true
end

function M.SetScale(value, silent)
    if not initialized then return false end
    if type(value) == "string" then
        value = tonumber((value:gsub("%%$", "")))
    end
    local range = limits.scale
    if not Number(value) or value < range[1] or value > range[2] then
        if not silent then
            Say("scale must be a number from " .. range[1] .. " to " .. range[2] .. " (in 2.5% ticks).")
        end
        return false
    end
    local snapped = SnapScale(value)
    db.scale = snapped
    local ok = ApplyScale()
    Invalidate()
    Position()
    if not silent then
        Say("Tooltip scale = " .. FormatScale(snapped) ..
            " (override " .. (db.scaleOverride and "on" or "off") .. ").")
        if not ok and ready and db.scaleOverride then
            Say("Scale saved; the tooltip is currently restricted and will update when unlocked.")
        end
    end
    return true
end

function M.SetMaxWidthOverride(enabled, silent)
    if not initialized then return false end
    db.maxWidthOverride = enabled == true
    if db.maxWidthOverride then
        db.scaleOverride = false
    end
    local ok = ApplyScale()
    Invalidate()
    Position()
    if not silent then
        Say("Max tooltip width override = " .. (db.maxWidthOverride and "on" or "off") ..
            " (maxwidth=" .. FormatWidth(db.maxWidth) .. ").")
        if not ok and ready then
            Say("Max width override saved; the tooltip is currently restricted and will update when unlocked.")
        end
    end
    return true
end

function M.SetMaxWidth(value, silent)
    if not initialized then return false end
    if type(value) == "string" then
        value = tonumber((value:gsub("[pP][xX]$", "")))
    end
    local range = limits.maxWidth
    if not Number(value) or value < range[1] or value > range[2] then
        if not silent then
            Say("maxwidth must be a number from " .. range[1] .. " to " .. range[2] .. " (in 10px ticks).")
        end
        return false
    end
    local snapped = SnapMaxWidth(value)
    db.maxWidth = snapped
    local ok = ApplyScale()
    Invalidate()
    Position()
    if not silent then
        Say("Max tooltip width = " .. FormatWidth(snapped) ..
            " (override " .. (db.maxWidthOverride and "on" or "off") .. ").")
        if not ok and ready and db.maxWidthOverride then
            Say("Max width saved; the tooltip is currently restricted and will update when unlocked.")
        end
    end
    return true
end

SLASH_MOUSETOOLTIP1 = "/mtt"
SlashCmdList.MOUSETOOLTIP = function(message)
    if not initialized then
        return
    end
    local command, argument = (message or ""):match("^%s*(%S*)%s*(.-)%s*$")
    command = command:lower()
    if command == "fixedx" then command = "combatx" end
    if command == "fixedy" then command = "combaty" end
    if command == "tearaway" or command == "detachdelay" then command = "detach" end
    if command == "scale" then
        M.SetScale(argument, false)
    elseif command == "scaleoverride" or command == "usescale" or command == "override" then
        local mode = argument:lower()
        local enabled
        if mode == "" or mode == "toggle" then
            enabled = not db.scaleOverride
        elseif mode == "on" or mode == "off" then
            enabled = mode == "on"
        else
            Say("Use /mtt scaleoverride on, /mtt scaleoverride off, or /mtt scaleoverride to toggle.")
            return
        end
        M.SetScaleOverride(enabled, false)
    elseif command == "maxwidth" then
        M.SetMaxWidth(argument, false)
    elseif command == "maxwidthoverride" or command == "fitwidth" or command == "usemaxwidth" then
        local mode = argument:lower()
        local enabled
        if mode == "" or mode == "toggle" then
            enabled = not db.maxWidthOverride
        elseif mode == "on" or mode == "off" then
            enabled = mode == "on"
        else
            Say("Use /mtt maxwidthoverride on, /mtt maxwidthoverride off, or /mtt maxwidthoverride to toggle.")
            return
        end
        M.SetMaxWidthOverride(enabled, false)
    elseif command == "defaultlocation" or command == "defaultloc" or command == "nomouse" then
        local mode = argument:lower()
        local enabled
        if mode == "" or mode == "toggle" then
            enabled = not db.defaultLocation
        elseif mode == "on" or mode == "off" then
            enabled = mode == "on"
        else
            Say("Use /mtt defaultlocation on, /mtt defaultlocation off, or /mtt defaultlocation to toggle.")
            return
        end
        M.SetDefaultLocation(enabled, false)
    elseif command == "actionbarfixed" or command == "actionbar" or command == "actionbars" or command == "barfixed" then
        local mode = argument:lower()
        local enabled
        if mode == "" or mode == "toggle" then
            enabled = not db.actionBarFixed
        elseif mode == "on" or mode == "off" then
            enabled = mode == "on"
        else
            Say("Use /mtt actionbarfixed on, /mtt actionbarfixed off, or /mtt actionbarfixed to toggle.")
            return
        end
        M.SetActionBarFixed(enabled, false)
    elseif command == "bagbankfixed" or command == "bagfixed" or command == "bagsfixed" or
        command == "bags" or command == "bank" or command == "bagbank" then
        local mode = argument:lower()
        local enabled
        if mode == "" or mode == "toggle" then
            enabled = not db.bagBankFixed
        elseif mode == "on" or mode == "off" then
            enabled = mode == "on"
        else
            Say("Use /mtt bagbankfixed on, /mtt bagbankfixed off, or /mtt bagbankfixed to toggle.")
            return
        end
        M.SetBagBankFixed(enabled, false)
    elseif limits[command] then
        local label = command == "combatx" and "fixedx" or command == "combaty" and "fixedy" or
            command == "detach" and "Detach Delay" or command
        local value = tonumber(argument)
        local range = limits[command]
        if not Number(value) or value < range[1] or value > range[2] then
            Say(label .. " must be a number from " .. range[1] .. " to " .. range[2] .. ".")
            return
        end
        db[command] = value
        if command == "combatx" or command == "combaty" then
            combatCoordsDirty = true
            if not ApplyCombatCoordinates() and ready then
                Say("Fixed position saved; the client has locked the fixed anchor. It will update when unlocked.")
            end
        end
        if command == "detach" or command == "linger" or command == "fade" then
            ApplyDismissSettings()
        end
        Invalidate()
        Say(label .. " = " .. value .. ".")
        if command == "combatx" and value > 0 then
            Say("Positive fixed X points beyond the right edge and is clamped. Use negative X to move left, for example /mtt fixedx -300.")
        elseif command == "combaty" and value < 0 then
            Say("Negative fixed Y points below the bottom edge and is clamped. Use positive Y to move up, for example /mtt fixedy 300.")
        end
    elseif command == "instant" or command == "timing" or command == "combat" or command == "park" then
        local mode = argument:lower()
        local enabled
        if mode == "" or mode == "toggle" then
            enabled = not db[command]
        elseif mode == "on" or mode == "off" then
            enabled = mode == "on"
        else
            Say("Use /mtt " .. command .. " on, /mtt " .. command .. " off, or /mtt " .. command .. " to toggle.")
            return
        end
        db[command] = enabled
        if command == "combat" or command == "park" then
            Invalidate()
            Position()
            Say((command == "park" and "Fixed location on hover leave" or "Fixed location in combat") ..
                " = " .. (enabled and "on" or "off") .. "; fixedx=" .. db.combatx .. "; fixedy=" .. db.combaty .. ".")
        else
            ApplyDismissSettings()
            Say(command .. " = " .. (enabled and "on" or "off") .. ". Instant hide takes priority over custom timing.")
            if not fadeHooked then
                Say("This client's FadeOut method is unavailable; native dismissal is retained.")
            end
        end
    elseif command == "edge" then
        local mode = argument:lower()
        if mode == "" or mode == "toggle" then
            mode = db.edge == "slide" and "flip" or "slide"
        end
        if mode ~= "slide" and mode ~= "flip" then
            Say("Use /mtt edge slide, /mtt edge flip, or /mtt edge to toggle.")
            return
        end
        db.edge = mode
        Invalidate()
        Say("Edge behavior = " .. mode .. ".")
    elseif command == "on" or command == "off" then
        db.enabled = command == "on"
        if not db.enabled then
            CancelDismiss()
        end
        ApplyScale()
        -- Dismiss a moved tooltip when turning off. The next native hover
        -- sets its normal owner/anchor instead of keeping our last position.
        if not db.enabled and CanEdit() then
            tooltip:Hide()
        end
        Invalidate()
        Say(db.enabled and "Enabled." or "Disabled. The next hover uses normal positioning and dismissal.")
    elseif command == "reset" then
        for key, value in pairs(defaults) do
            db[key] = value
        end
        combatCoordsDirty = true
        ApplyCombatCoordinates()
        ApplyScale()
        ApplyDismissSettings()
        Invalidate()
        Say("Defaults restored: cursor x=16, y=-16, slide, margin=8; default location off; fixed on action bars/bags off; scale override off (100%); max width off (280px); park/combat/timing on, instant off, detach=0.10s, linger=0.25s, fade=0.20s; fixedx=-20, fixedy=100.")
    elseif command == "debug" then
        Debug()
    else
        Say("/mtt x 16 | /mtt y -16 | /mtt edge [slide|flip] | /mtt margin 8 | /mtt defaultlocation [on|off]")
        Say("/mtt scaleoverride [on|off] | /mtt scale 100 (50-200%, 2.5% ticks)")
        Say("/mtt maxwidthoverride [on|off] | /mtt maxwidth 280 (160-600px, 10px ticks; either-or with scaleoverride)")
        Say("/mtt combat [on|off] | /mtt park [on|off] | /mtt actionbarfixed [on|off] | /mtt bagbankfixed [on|off] | /mtt fixedx -20 | /mtt fixedy 100")
        Say("/mtt instant [on|off] | /mtt timing [on|off] | /mtt linger 0.25 | /mtt fade 0.20")
        Say("/mtt detach 0.10: Detach Delay, 0-10 seconds. 0 moves immediately. tearaway/detachdelay are aliases.")
        Say("/mtt on | off | reset | debug")
        Say("X: positive = right, negative = left. Y: positive = above, negative = below. Values are gaps in UI units.")
        Say("Fixed X/Y offset the tooltip's bottom-right corner from the screen's bottom-right: negative X moves left; positive Y moves up. combatx/combaty remain aliases.")
        Say("Slide keeps the tooltip inside the screen. Flip tries the opposite side when needed, then returns when the preferred side fits.")
        Say("Outside combat, hover leave waits for Detach Delay before parking; linger/fade follow. Re-hover cancels the delay. Combat skips it. Instant takes priority; park off skips it.")
        Say("enabled=" .. tostring(db.enabled) .. "; default location=" .. tostring(db.defaultLocation) ..
            "; x=" .. db.x .. "; y=" .. db.y ..
            "; edge=" .. db.edge .. "; margin=" .. db.margin ..
            "; scale override=" .. tostring(db.scaleOverride) .. " (" .. FormatScale(db.scale) ..
            "); max width=" .. tostring(db.maxWidthOverride) .. " (" .. FormatWidth(db.maxWidth) .. ").")
        Say("fixed in combat=" .. tostring(db.combat) .. "; park on leave=" .. tostring(db.park) .. "; fixedx=" .. db.combatx ..
            "; fixedy=" .. db.combaty .. ". Outside combat, an active hover and pending detach follow the cursor; a detached tooltip stays fixed.")
        Say("instant=" .. tostring(db.instant) .. "; timing=" .. tostring(db.timing) ..
            "; detach delay=" .. db.detach .. "s; linger=" .. db.linger .. "s; fade=" .. db.fade .. "s.")
    end
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("PLAYER_REGEN_DISABLED")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:RegisterEvent("UPDATE_MOUSEOVER_UNIT")
events:RegisterEvent("PLAYER_TARGET_CHANGED")
events:RegisterEvent("DISPLAY_SIZE_CHANGED")
events:RegisterEvent("UI_SCALE_CHANGED")
pcall(events.RegisterEvent, events, "ADDON_ACTION_BLOCKED")
pcall(events.RegisterEvent, events, "ADDON_ACTION_FORBIDDEN")
events:SetScript("OnEvent", function(self, event, name, action)
    if event == "ADDON_LOADED" and name == ADDON_NAME and not initialized then
        LoadSettings()
        initialized = true
    end
    if initialized then
        if event == "ADDON_ACTION_BLOCKED" or event == "ADDON_ACTION_FORBIDDEN" then
            if not Secret(name) and type(name) == "string" and not Secret(action) and type(action) == "string" then
                lastBlocked = name .. " / " .. action
            end
            return
        end
        TryHook()
        Invalidate()
        if event == "UPDATE_MOUSEOVER_UNIT" or event == "PLAYER_TARGET_CHANGED" then
            CheckWorldHover()
            Position()
        elseif event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_REGEN_ENABLED" then
            if event == "PLAYER_REGEN_ENABLED" and scaleDirty then
                ApplyScale()
            end
            Position()
        end
    end
end)
