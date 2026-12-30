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
local function Slider(label,key,low,high,step,defaultVal,unit,isActive,setter)
    return {kind="slider",label=label,min=low,max=high,step=step,default=defaultVal,unit=unit,isActive=isActive,
        get=function() return Read(key) end,set=setter}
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
    title="Mouse Tooltip",version="0.2.16",alias="mtt",icon="Interface\\AddOns\\ArchmageX\\Modules\\MouseTooltip\\Icon",
    description="Cursor tooltips, optional scale or max-width scaling, a shared fixed location for combat and hover leave, and adjustable dismissal timing.",
    isEnabled=function() return Read("enabled") end,setEnabled=function(v) Command(v and "on" or "off") end,
    options={
        {kind="check",label="Enable Mouse Tooltip",get=function() return Read("enabled") end,
            set=function(v) Command(v and "on" or "off") end},
        {kind="check",label="Use Default Tooltip Location",get=function() return Read("defaultLocation") end,
            set=function(v)
                if M and M.SetDefaultLocation then M.SetDefaultLocation(v,true)
                else Command("defaultlocation "..(v and "on" or "off")) end
            end},
        {kind="check",label="Override Tooltip Scale",get=function() return Read("scaleOverride") end,
            set=function(v)
                if M and M.SetScaleOverride then M.SetScaleOverride(v,true)
                else Command("scaleoverride "..(v and "on" or "off")) end
            end},
        Slider("Tooltip Scale","scale",50,200,2.5,100,"%",
            function() return Read("scaleOverride")==true end,
            function(v)
                if M and M.SetScale then M.SetScale(v,true)
                else Command("scale "..v) end
            end),
        {kind="check",label="Limit Max Tooltip Width",get=function() return Read("maxWidthOverride") end,
            set=function(v)
                if M and M.SetMaxWidthOverride then M.SetMaxWidthOverride(v,true)
                else Command("maxwidthoverride "..(v and "on" or "off")) end
            end},
        Slider("Max Tooltip Width","maxWidth",160,600,10,280,"px",
            function() return Read("maxWidthOverride")==true end,
            function(v)
                if M and M.SetMaxWidth then M.SetMaxWidth(v,true)
                else Command("maxwidth "..v) end
            end),
        Number("Cursor X Offset","x",nil,-300,300,"UI units"),Number("Cursor Y Offset","y",nil,-300,300,"UI units"),
        Choice("Screen Edge Behavior","edge",nil,{{"slide","Slide Within Screen"},{"flip","Flip Around Cursor"}}),
        Number("Screen Edge Margin","margin",nil,0,64,"UI units"),
        Check("Use Fixed Location in Combat","combat","combat"),
        Check("Move to Fixed Location on Hover Leave","park","park"),
        {kind="check",label="Use Fixed Location on Action Bars",get=function() return Read("actionBarFixed") end,
            set=function(v)
                if M and M.SetActionBarFixed then M.SetActionBarFixed(v,true)
                else Command("actionbarfixed "..(v and "on" or "off")) end
            end},
        {kind="check",label="Use Fixed Location on Bags & Bank",get=function() return Read("bagBankFixed") end,
            set=function(v)
                if M and M.SetBagBankFixed then M.SetBagBankFixed(v,true)
                else Command("bagbankfixed "..(v and "on" or "off")) end
            end},
        Number("Fixed X Offset","combatx","fixedx",-10000,10000,"UI units"),
        Number("Fixed Y Offset","combaty","fixedy",-10000,10000,"UI units"),
        Check("Instantly Hide on Hover Leave","instant","instant"),Check("Use Custom Linger and Fade","timing","timing"),
        Number("Detach Delay","detach",nil,0,10,"seconds"),Number("Linger Time","linger",nil,0,10,"seconds"),
        Number("Fade Time","fade",nil,0,10,"seconds"),
        Note("Fixed offsets anchor from bottom-right (-X left, +Y up) for combat, leave, action bars, & bags/bank. Spellbook stays native; timings run on fade.", 34),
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
