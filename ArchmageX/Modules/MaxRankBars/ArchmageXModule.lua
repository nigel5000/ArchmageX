local ADDON, _AMX = ...; local M = _AMX and _AMX.Module and _AMX.Module("MaxRankBars") or _AMX
local function Command(text)
    local handler=SlashCmdList.MAXRANKBARS
    if type(handler)=="function" then handler(text) end
end
local function Read(key)
    local db=_G.MaxRankBarsDB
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
    title="Max Rank Bars",version="0.1.8",alias="mrb",icon="Interface\\AddOns\\ArchmageX\\Modules\\MaxRankBars\\Icon",
    description="Upgrade spell ranks and optionally place newly learned spells in empty action-bar slots.",
    isEnabled=function() return Read("enabled") end,setEnabled=function(v) Command(v and "on" or "off") end,
    toggleLabel="Rank Upgrades",
    options={
        Check("Automatically Use Highest Learned Ranks","enabled"),Check("Check After Successful Casts","castCheck","casts"),
        Check("Place Newly Learned Spells on Your Bars","autoPlace","place"),
        Action("Scan Action Bars Now","scan"),
        Note("New-spell placement is optional and off by default. It fills the first empty slot on the main bar or another visible Blizzard bar. Existing spells, higher ranks, and passive spells do not get extra buttons. Both features wait for combat to end and the cursor to be empty.",90),
    },
}

local function Register()
    if ArchmageX and type(ArchmageX.Register)=="function" then ArchmageX:Register("MaxRankBars",spec) end
end
Register()
local events=CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent",function(_,_,name)
    if name==ADDON or name=="ArchmageX" then Register() end
end)
