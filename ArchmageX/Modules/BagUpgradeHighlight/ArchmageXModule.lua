local ADDON, _AMX = ...; local A = _AMX and _AMX.Module and _AMX.Module("BagUpgradeHighlight") or _AMX
local function Check(label,key)
    return {kind="check",label=label,get=function()return A.db and A.db[key]end,
        set=function(value)A.SetOption(key,value)end}
end
local spec={title="Bag Upgrade Highlight",version=A.version,alias="buh",icon=A.icon,experimental=true,
    description="Highlight usable bag gear with numerical stat gains against equipped items.",
    isEnabled=function()return A.db and A.db.enabled end,setEnabled=A.SetEnabled,
    options={Check("Highlight Gear Upgrades","enabled"),Check("Any Stat Increase","red"),Check("No Stat Decreases","gold"),
        {kind="choice",label="Highlight Style",choices={{"border","Clean Border"},{"glow","Blizzard Item Glow"}},
            get=function()return A.db and A.db.style end,set=function(value)A.SetOption("style",value)end},
        {kind="action",label="Customize Colors...",run=A.OpenColors},
        {kind="note",height=80,label="Any Stat Increase: at least one numerical stat increases, even if others decrease. No Stat Decreases: at least one increases and none decrease. Unchanged stats are neutral. No Stat Decreases takes priority when both are enabled. Colors default to red/gold."},
        {kind="note",height=80,label="Uses native numerical tooltip comparisons, without class/spec weights. Procs, set effects and real damage/healing value are not scored. Items you cannot currently use are excluded."},
        {kind="action",label="Refresh Bag Highlights",run=function()A.Command("refresh")end},
        {kind="action",label="Print Highlight Status",run=A.Status},
    }}
local function Register()if ArchmageX and type(ArchmageX.Register)=="function" then ArchmageX:Register("BagUpgradeHighlight",spec)end end
Register()
local events=CreateFrame("Frame");events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent",function(_,_,name)if name==ADDON or name=="ArchmageX" then Register()end end)
