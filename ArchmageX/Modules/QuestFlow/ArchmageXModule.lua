local ADDON, _AMX = ...; local M = _AMX and _AMX.Module and _AMX.Module("QuestFlow") or _AMX
local function Command(text)
    local handler=SlashCmdList.QUESTFLOW
    if type(handler)=="function" then handler(text) end
end
local function Read(key)
    local db=_G.QuestFlowDB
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
    title=M.title,version=M.version,alias="qf",icon="Interface\\AddOns\\ArchmageX\\Modules\\QuestFlow\\Icon",
    description="Automatically accept and turn in quests and advance single-option conversations. Multiple reward choices always stay manual.",
    isEnabled=function() return Read("enabled") end,setEnabled=function(v) M.SetEnabled(v) end,
    suppressMinimap=function() if M.minimapButton then M.minimapButton:Hide() end end,
    options={
        Check("Automatically Accept and Turn In Quests","enabled"),
        Check("Skip Low-Level Quests","skipLowLevel","skiplow"),
        Check("Advance Single-Option Conversations","autoGossip","gossip"),
        Check("Debug Chat Logging","debug","debug"),
        Number("Interaction Delay","interactionDelay","delay",0,2,"seconds"),
        Note("0 is fastest. Adds a pause before each automatic action. Stalled requests also have bounded, latency-aware recovery; successful replies advance immediately.",64),
        Note("Open the quest giver yourself. With multiple reward choices, choose the item and complete the quest manually. A sole reward is claimed automatically.",64),
        Note("Hold Left Shift to pause and release to resume. Hold Right Shift when opening a quest giver to handle the whole conversation manually. Repeatables run once per conversation.",64),
        Action("Print Status","status"),
    },
}

local function Register()
    if ArchmageX and type(ArchmageX.Register)=="function" then ArchmageX:Register("QuestFlow",spec) end
end
Register()
local events=CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent",function(_,_,name)
    if name==ADDON or name=="ArchmageX" then Register() end
end)
