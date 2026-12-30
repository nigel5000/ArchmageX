local ADDON, _AMX = ...; local M = _AMX and _AMX.Module and _AMX.Module("MacroIconSearch") or _AMX
local function Enabled() return not M.db or M.db.enabled end
local function Register()
    if not ArchmageX or type(ArchmageX.Register) ~= "function" then return end
    ArchmageX:Register("MacroIconSearch", {
        title = "Macro Icon Search", version = "0.1.6", alias = "mis",
        icon = "Interface\\AddOns\\ArchmageX\\Modules\\MacroIconSearch\\Icon",
        description = "Search macro, equipment-set, and transmog outfit icons by spell or item name.",
        open = M.Open, isEnabled = Enabled, setEnabled = M.SetEnabled,
        options = {
            { kind = "check", label = "Enable icon search in icon pickers", get = Enabled, set = M.SetEnabled },
            { kind = "action", label = "Open Macros", run = M.Open },
            { kind = "note", label = "Create or edit a macro, equipment set, transmog outfit, or guild/bank tab, then search next to the icon filter. Hover an icon to see matched names. Clear the search to browse the full list.", height = 60 },
        },
    })
end
Register()
local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(_, _, name)
    if name == ADDON or name == "ArchmageX" then Register() end
end)
