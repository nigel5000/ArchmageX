local _, _AMX = ...; local S = _AMX and _AMX.Module and _AMX.Module("SettingsSync") or _AMX
local Game={};S.Game=Game

-- These user-facing CVars are also tried if the settings panel has not
-- registered them yet. Every read/write is checked against the live client.
local common=[[
autoLootDefault autoDismount autoDismountFlying autoClearAFK deselectOnClick lootUnderMouse
enableMouseoverCast autoSelfCast autoInteract enableInteractKey enableMouseSpeed mouseSpeed
cameraYawMoveSpeed cameraPitchMoveSpeed cameraDistanceMaxZoomFactor cameraSmoothStyle cameraSmoothTrackingStyle
mouseInvertYaw mouseInvertPitch lockActionBars countdownForCooldowns alwaysShowActionBars
showTutorials statusText statusTextDisplay showTargetOfTarget showPartyPets showRaidPets
nameplateShowEnemies nameplateShowFriends nameplateShowSelf UnitNameOwn UnitNameFriendlyPlayerName UnitNameEnemyPlayerName
nameplateMinScale nameplateMaxScale nameplateMotion nameplateShowAll
colorblindMode colorblindSimulator colorblindWeakness cursorSizePreferred useUiScale uiScale
movieSubtitle accessibilityPlayerVoiceChat textToSpeech speechToText CAAEnabled CAAVoice
reduceUnexpectedMovement cameraReduceUnexpectedMovement disableScreenShake cameraShake
chatBubbles chatBubblesParty profanityFilter showLootSpam showQuestTrackingTooltips
Sound_EnableAllSound Sound_EnableSFX Sound_EnableMusic Sound_EnableAmbience Sound_EnableDialog
Sound_MasterVolume Sound_SFXVolume Sound_MusicVolume Sound_AmbienceVolume Sound_DialogVolume Sound_EnableSoundWhenGameIsInBG
graphicsTextureResolution graphicsShadowQuality graphicsLiquidDetail graphicsParticleDensity graphicsViewDistance
graphicsEnvironmentDetail graphicsGroundClutter graphicsProjectedTextures groundEffectDensity groundEffectDist groundEffectFade
]]
local proxies={}
for name in ([[PROXY_MINIMUM_CHARACTER_NAME_SIZE PROXY_SICKNESS PROXY_SICKNESS_SHAKE
PROXY_TARGET_TOOLTIP PROXY_INTERACT_ICONS PROXY_STATUS_TEXT PROXY_MOUSE_LOOK_SPEED
PROXY_CAMERA_SPEED PROXY_TRIVIAL_QUEST_FILTERING PROXY_ACTION_TARGETING
PROXY_QUEST_TEXT_CONTRAST PROXY_CAA_SPEED PROXY_CAA_VOLUME]]):gmatch("%S+")do proxies[name]=true end
local blocked={portal=true,realmname=true,accountname=true,graphicsquality=true,raidgraphicsquality=true,
    enableconnecttophotosharing=true,lastcharacterindex=true,sound_outputdriverindex=true,sound_outputdrivername=true}
local function SafeName(name)
    if not S.Text(name) or not name:match("^%a[%w_]*$") then return false end
    local lower=name:lower()
    return not (blocked[lower] or lower:match("^gx") or lower:match("^synchronize") or lower:find("deviceid",1,true))
end
local function Registry()
    local names,options={},{}
    for name in common:gmatch("%S+")do names[name]=true end
    local panel=SettingsPanel
    local registry=S.Table(panel) and panel.settings
    local gameSet=Settings and Settings.CategorySet and Settings.CategorySet.Game
    if S.Table(registry) and gameSet~=nil then
        for setting,category in pairs(registry)do
            if S.Method(category,"GetCategorySet")==gameSet then
                local name=S.Method(setting,"GetVariable")
                if SafeName(name)then
                    if proxies[name] then options[name]=setting
                    elseif CVarSettingMixin and type(CVarSettingMixin.TransformValue)=="function" and
                        setting.TransformValue==CVarSettingMixin.TransformValue then names[name]=true end
                end
            end
        end
    end
    -- Use the normal Settings lookup for supported options on clients with a
    -- different panel implementation. Never call arbitrary addon proxies.
    for name in pairs(proxies)do
        if not options[name]then
            local setting=S.Read(Settings and Settings.GetSetting,name)
            if S.Table(setting)then options[name]=setting end
        end
    end
    return names,options
end
local function CVar(name)
    local getter=C_CVar and C_CVar.GetCVarInfo or GetCVarInfo
    if type(getter)~="function" then return end
    local ok,value,_,_,_,locked,secure,readOnly=pcall(getter,name)
    if ok and S.Text(value) and S.Public(locked) and S.Public(secure) and S.Public(readOnly) and
        locked==false and secure==false and readOnly==false then return value end
end
local function Option(setting)
    if S.Method(setting,"IsLocked")==true then return end
    local value=S.Read(setting.GetValueDerived or setting.GetValue,setting)
    if S.Scalar(value)then return value end
end
local function Bars()
    if type(GetActionBarToggles)~="function" or type(SetActionBarToggles)~="function" or
        S.Read(C_GameRules and C_GameRules.IsMultiActionBarVisibilityForced)==true then return end
    local args=S.Pack(pcall(GetActionBarToggles))
    if not args[1] or args.n<5 or args.n>11 then return end
    local result={}
    for i=2,args.n do
        if not S.Public(args[i]) or type(args[i])~="boolean" then return end
        result[i-1]=args[i]
    end
    return result
end
local function ReadCurrent(names,options)
    local data={cvars={},options={},bars=Bars()}
    local count=data.bars and #data.bars or 0
    for name in pairs(names)do
        local value=CVar(name)
        if value~=nil then data.cvars[name]=value;count=count+1 end
    end
    for name,setting in pairs(options)do
        local value=Option(setting)
        if value~=nil then data.options[name]=value;count=count+1 end
    end
    return data,count
end
function Game.Capture()
    local names,options=Registry()
    local data,count=ReadCurrent(names,options)
    if count==0 then return nil,0,"No readable WoW settings were available." end
    return data,count
end
local function Same(a,b)
    if a==b then return true end
    local x=(type(a)=="string" or type(a)=="number") and tonumber(a)
    local y=(type(b)=="string" or type(b)=="number") and tonumber(b)
    return S.Number(x) and S.Number(y) and math.abs(x-y)<1e-7
end
function Game.Apply(snapshot)
    if S.Combat()then return S.Result(0,0,nil,"Game settings are waiting for combat to end.")end
    if not S.Table(snapshot) or not S.Table(snapshot.cvars) or not S.Table(snapshot.options)then
        return S.Result(0,0,nil,"Invalid game settings snapshot.")
    end
    local names,options=Registry()
    local current=ReadCurrent(names,options)
    local changed,skipped,attempted=0,0,false
    local setCVar=C_CVar and C_CVar.SetCVar or SetCVar
    local wanted={}
    for name,value in pairs(snapshot.cvars)do
        if SafeName(name) and names[name] and S.Text(value) and current.cvars[name]~=nil then wanted[name]=value
        else skipped=skipped+1 end
    end
    for _,name in ipairs(S.Keys(wanted))do
        local value=wanted[name]
        local old=CVar(name)
        if old==nil then skipped=skipped+1
        elseif not Same(old,value)then
            local ok,result=pcall(setCVar,name,value)
            local actual=CVar(name)
            if ok and S.Public(result) and result~=false then attempted=true end
            if actual~=nil and not Same(actual,old)then attempted=true end
            if actual~=nil and Same(actual,value)then changed=changed+1 else skipped=skipped+1 end
        end
    end
    wanted={}
    for name,value in pairs(snapshot.options)do
        if S.Text(name) and options[name] and S.Scalar(value) and type(value)==type(current.options[name])then wanted[name]=value
        else skipped=skipped+1 end
    end
    for _,name in ipairs(S.Keys(wanted))do
        local setting,value=options[name],wanted[name]
        local old=Option(setting)
        if old==nil or type(old)~=type(value)then skipped=skipped+1
        elseif not Same(old,value)then
            local ok=pcall(setting.SetValue,setting,value,true)
            local actual=Option(setting)
            if ok or (actual~=nil and not Same(actual,old))then attempted=true end
            if actual~=nil and Same(actual,value)then changed=changed+1 else skipped=skipped+1 end
        end
    end
    if S.Public(snapshot.bars) and snapshot.bars~=nil then
        local bars,valid=S.Copy(snapshot.bars)
        valid=valid and type(bars)=="table" and current.bars and #bars==#current.bars
        if valid then for i=1,#bars do if type(bars[i])~="boolean" then valid=false;break end end end
        if not valid then skipped=skipped+1
        elseif not S.Equal(current.bars,bars)then
            -- Send one complete mask. Individual proxy writes can race the
            -- server's reflected visibility state and drop other bar toggles.
            local ok,result=pcall(SetActionBarToggles,unpack(bars))
            if ok and S.Public(result) and result~=false then changed=changed+1;attempted=true
            else skipped=skipped+1 end
        end
    end
    return S.Result(changed,skipped,attempted and current or nil)
end
