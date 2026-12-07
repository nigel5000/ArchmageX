local ADDON, _AMX = ...; local M = _AMX and _AMX.Module and _AMX.Module("MouseTooltip") or _AMX
local function Command(text)
    local handler=SlashCmdList.MOUSETOOLTIP
    if type(handler)=="function" then handler(text) end
end
local function Read(key)
    local db=_G.MouseTooltipDB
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
    title="Mouse Tooltip",version="0.2.11",alias="mtt",icon="Interface\\AddOns\\ArchmageX\\Modules\\MouseTooltip\\Icon",
    description="Cursor tooltips, a shared fixed location for combat and hover leave, and adjustable dismissal timing.",
    isEnabled=function() return Read("enabled") end,setEnabled=function(v) Command(v and "on" or "off") end,
    options={
        Check("Enable Mouse Tooltip","enabled"),Check("Use Fixed Location in Combat","combat","combat"),
        Check("Move to Fixed Location on Hover Leave","park","park"),
        Number("Cursor X Offset","x",nil,-300,300,"UI units"),Number("Cursor Y Offset","y",nil,-300,300,"UI units"),
        Choice("Screen Edge Behavior","edge",nil,{{"slide","Slide Within Screen"},{"flip","Flip Around Cursor"}}),
        Number("Screen Edge Margin","margin",nil,0,64,"UI units"),
        Number("Fixed X Offset","combatx","fixedx",-10000,10000,"UI units"),
        Number("Fixed Y Offset","combaty","fixedy",-10000,10000,"UI units"),
        Note("Fixed offsets use the screen's bottom-right corner. Negative X moves left; positive Y moves up. Combat and hover leave share this position."),
        Check("Instantly Hide on Hover Leave","instant","instant"),Check("Use Custom Linger and Fade","timing","timing"),
        Number("Detach Delay","detach",nil,0,10,"seconds"),Number("Linger Time","linger",nil,0,10,"seconds"),
        Number("Fade Time","fade",nil,0,10,"seconds"),
        Note("Spellbook and protected action buttons use Blizzard's tooltip. Detach Delay, Linger and Fade apply when the game asks the tooltip to fade.", 48),
    },
}

local function Register()
    if ArchmageX and type(ArchmageX.Register)=="function" then ArchmageX:Register("MouseTooltip",spec) end
end
Register()
local events=CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent",function(_,_,name)
    if name==ADDON or name=="ArchmageX" then Register() end
end)
