local ADDON, _AMX = ...; local M = _AMX and _AMX.Module and _AMX.Module("RoguePlatePoints") or _AMX
local function Command(text)
    local handler=SlashCmdList.ROGUEPLATEPOINTS
    if type(handler)=="function" then handler(text) end
end
local function Read(key)
    local db=_G.RoguePlatePointsDB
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
local function PickColor(key)
    if not ColorPickerFrame and C_AddOns and C_AddOns.LoadAddOn then
        C_AddOns.LoadAddOn("Blizzard_ColorPickerFrame")
    end
    local picker, original = ColorPickerFrame, Read(key)
    if not picker or not picker.SetupColorPickerAndShow then
        DEFAULT_CHAT_FRAME:AddMessage("Rogue Plate Points: use /rpp "..key.." RRGGBB to set this color.")
        return
    end
    local function ApplyColor()
        local r,g,b=picker:GetColorRGB()
        Command(key.." "..string.format("%02X%02X%02X",math.floor(r*255+.5),math.floor(g*255+.5),math.floor(b*255+.5)))
    end
    picker:SetupColorPickerAndShow({r=tonumber(original:sub(1,2),16)/255,
        g=tonumber(original:sub(3,4),16)/255,b=tonumber(original:sub(5,6),16)/255,
        hasOpacity=false,swatchFunc=ApplyColor,cancelFunc=function() Command(key.." "..original) end})
end
local finisherOptions={
    id="RoguePlatePoints.Finishers",title="Finisher Thresholds",version="0.1.11",
    description="Mark estimated damage on your target's health bar. Select up to two finishers. Clear all selections to switch the markers off.",
    options={
        Check("Eviscerate  ·  direct hit","eviscerate","eviscerate"),
        Check("Rupture  ·  full bleed","rupture","rupture"),
        Check("Between the Eyes  ·  ranged hit","betweeneyes","betweeneyes"),
        Note("Read selected spells in list order, top to bottom on horizontal bars and left to right on vertical bars. The ready color means remaining health is within the estimate. Armor, absorbs and missed bleed ticks can change the outcome.",64),
        Choice("Damage estimate","estimate",nil,{{"midpoint","Midpoint"},{"maximum","Maximum"},{"minimum","Minimum"}}),
        Check("Show estimated damage numbers","amounts","amounts"),
        Number("Marker outline thickness","lineborder",nil,0,8,"UI units"),
        {kind="action",label="Not ready color",run=function() PickColor("waitingcolor") end},
        {kind="action",label="Ready to execute color",run=function() PickColor("readycolor") end},
        {kind="action",label="Back to Rogue Plate Points",run=function() ArchmageX:Open("RoguePlatePoints","settings") end},
    },
}
function M.OpenFinishers() ArchmageX:ShowModuleOptions(finisherOptions) end
local spec={
    title="Rogue Plate Points",version="0.1.11",alias="rpp",icon="Interface\\AddOns\\ArchmageX\\Modules\\RoguePlatePoints\\Icon",
    description="Combo points above your target's nameplate. Appearance changes apply immediately.",
    isEnabled=function() return Read("enabled") end,setEnabled=function(v) Command(v and "on" or "off") end,
    options={
        Check("Enable Combo Points","enabled"),
        Choice("Shape","shape",nil,{{"circle","Circle"},{"square","Square"}}),
        Choice("Active Color","color",nil,{{"red","Red"},{"gold","Gold"}}),
        Choice("Inactive Fill","background",nil,{{"gray","10% Gray"},{"tinted","Tinted"}}),
        Number("Point Size","size",nil,6,40,"UI units"),Number("Point Gap","gap",nil,0,20,"UI units"),
        Number("Border Thickness","border",nil,0,8,"UI units"),
        Number("Horizontal Offset","x",nil,-300,300,"UI units"),Number("Vertical Offset","y",nil,-150,300,"UI units"),
        {kind="action",label="Finisher Thresholds",run=M.OpenFinishers},
        Action("Toggle Five-Point Preview","test"),
        Note("Preview requires a rogue with a hostile target and a visible enemy nameplate. Click again to return to real combo points."),
    },
}

local function Register()
    if ArchmageX and type(ArchmageX.Register)=="function" then ArchmageX:Register("RoguePlatePoints",spec) end
end
Register()
local events=CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent",function(_,_,name)
    if name==ADDON or name=="ArchmageX" then Register() end
end)
