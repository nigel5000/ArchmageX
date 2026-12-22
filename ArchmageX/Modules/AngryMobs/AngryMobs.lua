local ADDON, _AMX = ...; local A = _AMX and _AMX.Module and _AMX.Module("AngryMobs") or _AMX
A.version = "0.1.21"
local function PlayerInCombat()
    if A.Read(InCombatLockdown) == true then return true end
    return A.Read(UnitAffectingCombat, "player") == true
end
local function Register()
    if ArchmageX and type(ArchmageX.Register) == "function" then
        ArchmageX:Register("AngryMobs", {
            title = "AngryMobs", version = A.version, alias = "angrymobs",
            icon = "Interface\\AddOns\\ArchmageX\\Modules\\AngryMobs\\Icon",
            description = "List accessible enemies engaged with you, your party or your raid.",
            open = function() A:SetShown(true) end,
            settings = function() A:ToggleOptions(true) end,
            toggleLabel = "Enemy list window",
            isEnabled = function()
                if A.frame and A.frame:IsShown() then return true end
                return A.db and A.db.shown == true or false
            end,
            setEnabled = function(value) A:SetShown(value == true) end,
        })
    end
    if A.SyncTheme then A:SyncTheme() end
end

SLASH_ANGRYMOBS1 = "/angrymobs"
SLASH_ANGRYMOBS2 = "/amobs"
SlashCmdList.ANGRYMOBS = function(message)
    if not A.db then return end
    local command = (message or ""):match("^%s*(%S*)"):lower()
    if command == "settings" or command == "options" then A:ToggleOptions()
    elseif command == "show" then A:SetShown(true)
    elseif command == "hide" then A:SetShown(false)
    elseif command == "position" then A:ResetPosition()
    else A:ToggleWindow() end
end

local events = CreateFrame("Frame")
for _, event in ipairs({
    "ADDON_LOADED", "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "GROUP_ROSTER_UPDATE", "SPELLS_CHANGED",
    "LEARNED_SPELL_IN_TAB", "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED",
    "PLAYER_TARGET_CHANGED", "PLAYER_FOCUS_CHANGED", "UNIT_TARGET", "UNIT_THREAT_LIST_UPDATE",
    "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
    "PARTY_KILL", "ROLE_CHANGED_INFORM", "PLAYER_ROLES_ASSIGNED",
    "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_HEAL_PREDICTION", "UNIT_ABSORB_AMOUNT_CHANGED",
}) do pcall(events.RegisterEvent, events, event) end
events:SetScript("OnEvent", function(_, event, unit, targetGUID)
    if event == "ADDON_LOADED" then
        if unit == ADDON then A:InitSettings(); Register()
        elseif unit == "ArchmageX" and A.db then Register() end
    elseif event == "PLAYER_LOGIN" then
        if A.SyncTheme then A:SyncTheme() end
        A:RefreshVisibility(PlayerInCombat())
    elseif event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_REGEN_ENABLED" then
        A:RefreshVisibility(event == "PLAYER_REGEN_DISABLED")
        A.nextScan = 0
    elseif event == "PARTY_KILL" then
        A:RecordKill(targetGUID)
    elseif event == "UNIT_HEALTH" or event == "UNIT_MAXHEALTH"
        or event == "UNIT_HEAL_PREDICTION" or event == "UNIT_ABSORB_AMOUNT_CHANGED" then
        A:HealthFeedbackEvent(event, unit)
    elseif event == "SPELLS_CHANGED" or event == "LEARNED_SPELL_IN_TAB" then
        A.spellsDirty = true
    elseif event == "PLAYER_ENTERING_WORLD" then
        A.groupAuto, A.nextGroupAuto = nil, nil
        A:ClearLocator()
        A:ResetAllHealthFeedback()
        A.plates, A.healthTokens = {}, {}
        A:ClearTrackingMemory()
        A:SeedNameplates()
        A:RebuildRoster()
        A.spellsDirty, A.nextScan, A.nextRange = true, 0, 0
        A.rangeCache = {}
        A:RefreshVisibility(PlayerInCombat())
    elseif event == "GROUP_ROSTER_UPDATE" then
        for token in pairs(A.healthTokens) do
            if token:match("^party%d") or token:match("^raid%d") then A:InvalidateHealthToken(token) end
        end
        A:RebuildRoster()
        A.nextScan = 0
    elseif event == "UNIT_TARGET" or event == "UNIT_THREAT_LIST_UPDATE" then
        if A.Public(unit) and type(unit) == "string" then
            if event == "UNIT_TARGET" then A:HealthTargetChanged(unit) end
            A.nextScan = 0
        end
    elseif event == "ROLE_CHANGED_INFORM" or event == "PLAYER_ROLES_ASSIGNED" then
        A.nextScan = 0
    elseif event == "NAME_PLATE_UNIT_ADDED" or event == "NAME_PLATE_UNIT_REMOVED" then
        if A.Public(unit) and type(unit) == "string" and unit:match("^nameplate%d+$") then
            A:InvalidateHealthToken(unit)
            A.plates[unit] = event == "NAME_PLATE_UNIT_ADDED" or nil
            if A.rangeCache then A.rangeCache[unit] = nil end
            A.nextScan = 0
        end
    else
        if event == "PLAYER_TARGET_CHANGED" then A:InvalidateHealthToken("target")
        elseif event == "PLAYER_FOCUS_CHANGED" then A:InvalidateHealthToken("focus") end
        if A.rangeCache then
            A.rangeCache.target, A.rangeCache.focus = nil, nil
        end
        A.nextScan = 0
    end
end)

local groupAutoAcc = 0
events:SetScript("OnUpdate", function(_, dt)
    if not (A.db and A.db.autoCombat and not A.inCombat and (#A.roster > 1 or A.groupAuto)) then
        groupAutoAcc = 0
        return
    end
    groupAutoAcc = groupAutoAcc + (dt or 0)
    if groupAutoAcc < 0.25 then return end
    groupAutoAcc = 0
    A:UpdateGroupAuto(GetTime())
end)
