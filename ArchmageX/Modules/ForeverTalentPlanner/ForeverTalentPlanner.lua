local ADDON, _AMX = ...; local P = _AMX and _AMX.Module and _AMX.Module("ForeverTalentPlanner") or _AMX
local driver=CreateFrame("Frame");P.driver=driver
local refreshQueued=false
local function QueueRefresh()
    if not P.planning or refreshQueued then return end
    refreshQueued=true
    local function Refresh()
        refreshQueued=false
        if P.planning then P.RefreshData() end
    end
    if C_Timer and C_Timer.After then C_Timer.After(.05,Refresh) else Refresh() end
end
function P.Open()
    local visible=PlayerSpellsFrame and P.Bool(P.Read(PlayerSpellsFrame.IsShown,PlayerSpellsFrame))
    if P.Combat() and not visible then
        P.openPending=true;P.Say("The calculator will open when combat ends.");return
    end
    if not PlayerSpellsFrame then
        if type(PlayerSpellsFrame_LoadUI)=="function" then P.Read(PlayerSpellsFrame_LoadUI)
        elseif C_AddOns and C_AddOns.LoadAddOn then P.Read(C_AddOns.LoadAddOn,"Blizzard_PlayerSpells") end
    end
    if not P.Attach() then
        if P.attachPending then P.openPending=true;P.Say("The calculator will initialize when combat ends.")
        else P.Say("Could not load the talent window. Open Talents once, then use /talentcalc.") end
        return
    end
    local frame=PlayerSpellsFrame
    if PlayerSpellsUtil and type(PlayerSpellsUtil.OpenToClassTalentsTab)=="function" then
        P.Read(PlayerSpellsUtil.OpenToClassTalentsTab)
    else
        if ShowUIPanel then P.Read(ShowUIPanel,frame) else frame:Show() end
        if frame.talentTabID then P.Call(frame,"SetTab",frame.talentTabID) end
    end
    if not P.Bool(P.Read(P.host.IsShown,P.host)) then
        P.Say("Your talent page is not available yet. Talents unlock at level 10.");return
    end
    P.SetPlanning(true)
end
local events={"ADDON_LOADED","PLAYER_LOGIN","PLAYER_ENTERING_WORLD","PLAYER_REGEN_ENABLED",
    "PLAYER_LEVEL_UP","PLAYER_TALENT_UPDATE","ACTIVE_TALENT_GROUP_CHANGED","PLAYER_SPECIALIZATION_CHANGED",
    "TRAIT_CONFIG_UPDATED","TRAIT_CONFIG_LIST_UPDATED","TRAIT_TREE_CHANGED","TRAIT_NODE_CHANGED",
    "TRAIT_TREE_CURRENCY_INFO_UPDATED","SPELL_DATA_LOAD_RESULT"}
for _,event in ipairs(events) do P.Call(driver,"RegisterEvent",event) end
driver:SetScript("OnEvent",function(_,event,arg)
    if event=="ADDON_LOADED" then
        if arg==ADDON then P.LoadSettings() end
        if arg=="Blizzard_PlayerSpells" then P.Attach() end
    elseif event=="PLAYER_LOGIN" then
        if not P.db then P.LoadSettings() end
        P.Attach()
    elseif event=="PLAYER_REGEN_ENABLED" then
        if P.attachPending then P.Attach() end
        if P.openPending then P.openPending=false;P.Open() end
        QueueRefresh()
    elseif event=="SPELL_DATA_LOAD_RESULT" then
        QueueRefresh()
    else QueueRefresh() end
end)
SLASH_FOREVERTALENTPLANNER1="/talentcalc"
SLASH_FOREVERTALENTPLANNER2="/ftc"
SlashCmdList.FOREVERTALENTPLANNER=function(message)
    local command=P.String(message) and message:match("^%s*(%S*)") or ""
    command=command:lower()
    if command=="reset" then
        P.Open()
        if P.build and P.planning then P.build:Reset();P.RefreshDisplay();P.Message("Planned build cleared.") end
    elseif command=="live" then P.SetPlanning(false)
    else P.Open() end
end
