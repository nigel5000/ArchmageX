local ADDON, _AMX = ...; local M = _AMX and _AMX.Module and _AMX.Module("OwnedItems") or _AMX
local function Command(text)
    local handler=SlashCmdList.OWNEDITEMS
    if type(handler)=="function" then handler(text) end
end
local function Read(key)
    local db=_G.OwnedItemsDB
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
    title="Owned Items",version="0.9.19",alias="oi",icon="Interface\\AddOns\\ArchmageX\\Modules\\OwnedItems\\Icon",
    description="Cross-character inventories, tooltip totals, quest requirements and searchable item lists.",
    toggleLabel="Tooltip Totals",isEnabled=function() return Read("enabled") end,
    setEnabled=function(v) Command(v and "on" or "off") end,
    cardAction="open",
    open=function() if not M.browser or not M.browser:IsShown() then M.ToggleBrowser() elseif M.browser.Raise then M.browser:Raise() end end,
    suppressMinimap=function() if M.minimapButton then M.minimapButton:Hide() end end,
    options={
        Check("Show Owned Totals in Item Tooltips","enabled"),
        {kind="choice",label="Character Column Order",choices={{"current","Name"},{"value","Total Value"},{"played","Playtime"}},
            get=function() return M.CharacterSort().key end,
            set=function(value) M.db.browser.characterSort=value;M.RefreshBrowser(true) end},
        Note("The current character always appears first. Hiding tooltip totals does not stop inventory tracking. Item type and rarity filters remain in the item browser.",64),
        {kind="action",label="Open Item Browser",run=function() if not M.browser or not M.browser:IsShown() then M.ToggleBrowser() end end},
        {kind="action",label="Manage Characters",run=function() if M.OpenCharactersWindow then M.OpenCharactersWindow() end end},
        Action("Refresh Current Character Snapshot","scan"),Action("Export Inventory Snapshot","export"),Action("Import Inventory Snapshot","import"),
    },
}

local function Register()
    if ArchmageX and type(ArchmageX.Register)=="function" then ArchmageX:Register("OwnedItems",spec) end
    if M.SyncTheme then M.SyncTheme() end
end
Register()
local events=CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent",function(_,_,name)
    if name==ADDON or name=="ArchmageX" then Register() end
end)
