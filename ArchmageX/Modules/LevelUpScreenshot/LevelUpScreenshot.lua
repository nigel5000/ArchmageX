local ADDON, _AMX = ...; local S = _AMX and _AMX.Module and _AMX.Module("LevelUpScreenshot") or _AMX
S.version="0.1.6"
S.icon="Interface\\AddOns\\ArchmageX\\Modules\\LevelUpScreenshot\\Icon"
local events=CreateFrame("Frame")
local ready,lastLevel,pending

local function Public(value) return not (issecretvalue and issecretvalue(value)) end
local function Number(value)
    return Public(value) and type(value)=="number" and value==value and value>-math.huge and value<math.huge
end
local function Level(value) return Number(value) and value>=1 and value<=1000 and value==math.floor(value) end
local function Read(fn,...)
    if type(fn)~="function" then return end
    local ok,value=pcall(fn,...)
    if ok and Public(value) then return value end
end
local function Now() return Read(GetTime) or 0 end
function S.Say(text)
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cffc8b3efLevel Up Screenshot:|r "..text) end
end
local function Cancel()
    local old=pending;pending=nil
    if old and old.timer and type(old.timer.Cancel)=="function" then pcall(old.timer.Cancel,old.timer) end
end
local function Schedule(kind,level,started)
    if not ready or kind=="level" and not S.db.enabled then return false end
    Cancel()
    local request={kind=kind,level=level,started=started or Now()}
    request.due=request.started+S.db.delay
    local delay=math.max(0,request.due-Now())
    pending=request
    local function Capture()
        if pending~=request then return end
        pending=nil
        if not ready or request.kind=="level" and not S.db.enabled then return end
        if type(Screenshot)~="function" then S.Say("The client's screenshot function is unavailable.");return end
        local ok=pcall(Screenshot)
        if not ok then S.Say("The client could not take the screenshot. Try the normal screenshot key.") end
    end
    local timer=C_Timer and (C_Timer.NewTimer or C_Timer.After)
    if type(timer)~="function" then
        pending=nil;S.Say("The client's screenshot timer is unavailable.");return false
    end
    local ok,handle=pcall(timer,delay,Capture)
    if not ok then pending=nil;S.Say("The screenshot could not be scheduled.");return false end
    if C_Timer.NewTimer then request.timer=handle end
    return true
end

function S.SetEnabled(enabled)
    if not ready then return end
    S.db.enabled=enabled==true
    if not S.db.enabled then Cancel() end
end
function S.SetDelay(value)
    if not ready then return false end
    if not Number(value) or value<0 or value>60 then
        S.Say("Screenshot delay must be a number from 0 to 60 seconds.");return false
    end
    S.db.delay=math.floor(value*100+.5)/100
    if pending then
        local old=pending;Schedule(old.kind,old.level,old.started)
    end
    return true
end
function S.Test()
    if not ready then return end
    -- A pending level-up has priority over a manually requested test.
    if pending and pending.kind=="level" then S.Say("A level-up screenshot is already scheduled.");return end
    if Schedule("test") then S.Say("Test screenshot in "..S.db.delay.." seconds.") end
end
function S.Status()
    if not ready then return end
    S.Say((S.db.enabled and "ON. " or "OFF. ").."Delay: "..S.db.delay.." seconds."..
        (pending and " Screenshot pending." or ""))
end
function S.Command(message)
    if not ready then return end
    local command,arg=(message or ""):lower():match("^%s*(%S*)%s*(.-)%s*$")
    if command=="" or command=="settings" then
        if ArchmageX and ArchmageX:IsManaging("LevelUpScreenshot") then ArchmageX:Open("LevelUpScreenshot","settings")
        else S.Status();S.Say("/lus on | off | delay <seconds> | test | status") end
    elseif command=="on" or command=="off" then
        S.SetEnabled(command=="on")
        if ArchmageX and ArchmageX.RefreshList then ArchmageX:RefreshList() end
        S.Status()
    elseif command=="delay" then
        if arg=="" then S.Status()
        elseif S.SetDelay(tonumber(arg)) then S.Status() end
    elseif command=="test" then S.Test()
    elseif command=="status" then S.Status()
    else S.Say("/lus on | off | delay <0-60 seconds> | test | status") end
end

events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent",function(self,event,value)
    if event=="ADDON_LOADED" then
        if value~=ADDON or ready then return end
        if not Public(LevelUpScreenshotDB) or type(LevelUpScreenshotDB)~="table" then LevelUpScreenshotDB={} end
        S.db=LevelUpScreenshotDB
        if not Public(S.db.enabled) or type(S.db.enabled)~="boolean" then S.db.enabled=true end
        if not Number(S.db.delay) or S.db.delay<0 or S.db.delay>60 then S.db.delay=2.5 end
        ready=true
        local level=Read(UnitLevel,"player");if Level(level) then lastLevel=level end
        SLASH_LEVELUPSCREENSHOT1,SLASH_LEVELUPSCREENSHOT2="/lus","/levelupscreenshot"
        SlashCmdList.LEVELUPSCREENSHOT=S.Command
        self:UnregisterEvent("ADDON_LOADED")
        self:RegisterEvent("PLAYER_LEVEL_UP")
        self:RegisterEvent("PLAYER_LOGIN")
        self:RegisterEvent("PLAYER_LOGOUT")
    elseif event=="PLAYER_LOGIN" then
        if not lastLevel then local level=Read(UnitLevel,"player");if Level(level) then lastLevel=level end end
    elseif event=="PLAYER_LEVEL_UP" then
        -- The event's level is authoritative; UnitLevel can still return the
        -- previous level here. Repeated notifications do not restart the shot.
        if not Level(value) or lastLevel and value<=lastLevel then return end
        lastLevel=value
        if S.db.enabled then Schedule("level",value) end
    elseif event=="PLAYER_LOGOUT" then Cancel() end
end)
