local ADDON, _AMX = ...; local S = _AMX and _AMX.Module and _AMX.Module("SettingsSync") or _AMX
local function Scope(label,key)
    return {kind="check",label=label,get=function()return S.db and S.db.scopes[key]end,
        set=function(value)S.SetScope(key,value)end}
end
local spec={title="Settings Sync",version=S.version,alias="sync",core=true,icon=S.icon,
    description="Save one character's setup, then apply selected addon preferences, game settings or keybindings on your alts.",
    isEnabled=function()return S.db and S.db.auto end,setEnabled=S.SetAuto,toggleLabel="Auto-apply the shared profile on login",
    options={
        {kind="note",height=46,label="Save Current Setup on your configured character. Choose the categories below and enable Auto-Apply for your other characters."},
        {kind="action",label="Save Current Setup",run=S.Capture},
        Scope("ArchmageX Preferences","suite"),Scope("WoW Settings and Accessibility","game"),Scope("Keybindings","bindings"),
        {kind="check",label="Auto-Apply on Login",get=function()return S.db and S.db.auto end,set=S.SetAuto},
        {kind="check",label="Skip This Character",get=S.GetSkip,set=S.SetSkip},
        {kind="action",label="Apply Selected Settings Now",run=S.ApplyNow},
        {kind="action",label="Undo Last Apply",run=S.Undo},
        {kind="action",label="Print Profile Status",run=S.Status},
        {kind="note",height=90,label="Auto-apply runs once per saved profile on each alt. Save again to share later edits. Type /reload at your convenience after addon preferences change. Account-wide game settings or keybindings still affect characters that share them."},
        {kind="note",height=65,label="Character records, builds, macros and spells placed on bars stay separate. Settings the game restricts are skipped. Undo also pauses auto-apply for this character."},
    }}
local function Register()
    if ArchmageX and type(ArchmageX.Register)=="function" and not ArchmageX:IsManaging("SettingsSync")then ArchmageX:Register("SettingsSync",spec)end
end
Register()
local events=CreateFrame("Frame");events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent",function(_,_,name)if name==ADDON or name=="ArchmageX"then Register()end end)
