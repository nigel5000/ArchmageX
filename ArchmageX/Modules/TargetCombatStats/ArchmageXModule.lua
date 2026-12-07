local ADDON, _AMX = ...; local M = _AMX and _AMX.Module and _AMX.Module("TargetCombatStats") or _AMX
local function Command(text)
    local handler=SlashCmdList.TARGETCOMBATSTATS
    if type(handler)=="function" then handler(text) end
end
local function Read(key)
    local db=_G.TargetCombatStatsDB
    if type(db)=="table" then
        local value=db[key]
        if not (issecretvalue and issecretvalue(value)) then return value end
    end
end
local function Check(label,key,command)
    return {kind="check",label=label,get=function() return Read(key) end,
        set=function(value) Command((command and command.." " or "")..(value and "on" or "off")) end}
end
local function Number(label,key,command,low,high,unit)
    return {kind="number",label=label,min=low,max=high,unit=unit,get=function() return Read(key) end,
        set=function(value) Command((command or key).." "..value) end}
end
local function Choice(label,key,command,choices)
    return {kind="choice",label=label,choices=choices,get=function() return Read(key) end,
        set=function(value) Command((command or key).." "..value) end}
end
local function Action(label,command)
    return {kind="action",label=label,run=function() Command(command) end}
end
local function Note(label,height) return {kind="note",label=label,height=height or 48} end
local spec={
    title="Target Combat Stats",version="0.4.14",alias="tcs",experimental=true,icon="Interface\\AddOns\\ArchmageX\\Modules\\TargetCombatStats\\Icon",
    description="Current-target combat observations, estimates and saved enemy histories.",
    toggleLabel="Stats window",
    isEnabled=function() return Read("enabled") end,setEnabled=function(v) Command(v and "on" or "off");M.RefreshUI() end,
    open=function() Command("on");M.RefreshUI() end,settings=function() M.OpenOptions() end,
}

local function Register()
    if type(M.SyncTheme)=="function" then M.SyncTheme() end
    if ArchmageX and type(ArchmageX.Register)=="function" then ArchmageX:Register("TargetCombatStats",spec) end
end
Register()
local events=CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent",function(_,_,name)
    if name==ADDON or name=="ArchmageX" then Register() end
end)
