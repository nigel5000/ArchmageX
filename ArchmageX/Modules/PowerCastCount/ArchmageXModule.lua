local ADDON, _AMX = ...; local M = _AMX and _AMX.Module and _AMX.Module("PowerCastCount") or _AMX
local function Command(text)
    local handler=SlashCmdList.POWERCASTCOUNT
    if type(handler)=="function" then handler(text) end
end
local function Read(key)
    local db=_G.PowerCastCountDB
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
    title="Power Cast Count",version="0.2.12",alias="pcc",icon="Interface\\AddOns\\ArchmageX\\Modules\\PowerCastCount\\Icon",
    description="Available casts on action buttons, including resource progress and reagent limits.",
    isEnabled=function() return Read("enabled") end,setEnabled=function(v) Command(v and "on" or "off") end,
    options={
        Check("Enable Cast Counts","enabled"),
        Choice("Text Color","color",nil,{{"white","White"},{"power","Power Color"}}),
        Check("Show Progress Below One Cast","fractional","fraction"),
        Choice("Progress Format","format",nil,{{"decimal","Decimal"},{"percent","Percentage"}}),
        Check("Hide F for Free Casts","hideFree","hidefree"),Check("Cap Counts to Available Reagents","reagents","reagents"),
        Number("Font Size","size",nil,8,30),Number("Horizontal Offset","x",nil,-24,40),Number("Vertical Offset","y",nil,-24,40),
    },
}

local function Register()
    if ArchmageX and type(ArchmageX.Register)=="function" then ArchmageX:Register("PowerCastCount",spec) end
end
Register()
local events=CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent",function(_,_,name)
    if name==ADDON or name=="ArchmageX" then Register() end
end)
