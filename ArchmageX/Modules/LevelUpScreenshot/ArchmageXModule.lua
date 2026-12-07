local ADDON, _AMX = ...; local S = _AMX and _AMX.Module and _AMX.Module("LevelUpScreenshot") or _AMX
local spec={
    title="Level Up Screenshot",version=S.version,alias="lus",icon=S.icon,
    description="Automatically capture level-ups after a configurable delay.",
    isEnabled=function() return S.db and S.db.enabled end,
    setEnabled=S.SetEnabled,
    toggleLabel="Automatic screenshots",
    options={
        {kind="check",label="Automatically capture level-up screenshots",
            get=function() return S.db and S.db.enabled end,set=S.SetEnabled},
        {kind="note",height=34,label="Use /lus on, /lus off, or /lus status to control automatic screenshots."},
        {kind="number",label="Screenshot Delay",min=0,max=60,unit="seconds",
            get=function() return S.db and S.db.delay or 2.5 end,set=S.SetDelay},
        {kind="note",height=64,label="Default: 2.5 seconds. Adjust the delay to catch the game's Level XX text. Changing it updates a pending screenshot relative to when the level-up happened."},
        {kind="action",label="Test Screenshot",run=S.Test},
        {kind="note",height=48,label="Test uses the same delay. Screenshots use the game's normal settings and screenshot folder."},
    },
}
local function Register()
    if ArchmageX and type(ArchmageX.Register)=="function" then ArchmageX:Register("LevelUpScreenshot",spec) end
end
Register()
local events=CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent",function(_,_,name) if name==ADDON or name=="ArchmageX" then Register() end end)
