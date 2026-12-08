local ADDON, _AMX = ...; local M = _AMX and _AMX.Module and _AMX.Module("ProfessionTooltipInfo") or _AMX

M.version = "0.1.1"
M.title = "Profession Tooltip Info"
M.icon = "Interface\\AddOns\\ArchmageX\\Modules\\ProfessionTooltipInfo\\Icon"

local DEFAULTS = {
    enabled = true,
    showCurrentSkill = true,
    showNodes = true,
    showCorpses = true,
    showItems = true,
    showLockpicking = true,
}

local db
local hooked = false
local onShowHooked = false
local registered = false
local processing = setmetatable({}, { __mode = "k" })
local skillCache = {}
local skillCacheDirty = true
local skillCacheLoaded = false

local function Public(v)
    return not (issecretvalue and issecretvalue(v))
end

local function Number(v)
    return Public(v) and type(v) == "number" and v == v and math.abs(v) < math.huge
end

local function Text(v)
    return Public(v) and type(v) == "string" and v ~= ""
end

local function Table(v)
    return Public(v) and type(v) == "table"
end

local function Read(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c, d = pcall(fn, ...)
    if not ok then return nil end
    return a, b, c, d
end

local function SafeIsForbidden(obj)
    if not obj or not Public(obj) then return true end
    local f = Read(obj.IsForbidden, obj)
    return not Public(f) or f == true
end

local function Say(msg)
    if DEFAULT_CHAT_FRAME and type(DEFAULT_CHAT_FRAME.AddMessage) == "function" then
        pcall(DEFAULT_CHAT_FRAME.AddMessage, DEFAULT_CHAT_FRAME, "|cffffd24dProfession Tooltip Info:|r " .. tostring(msg))
    end
end

function M.InitDB()
    if type(ProfessionTooltipInfoDB) ~= "table" then
        ProfessionTooltipInfoDB = {}
    end
    db = ProfessionTooltipInfoDB
    for k, v in pairs(DEFAULTS) do
        if not Public(db[k]) or type(db[k]) ~= type(v) then
            db[k] = v
        end
    end
    M.db = db
    return db
end

function M.IsRedColor(r, g, b)
    return Number(r) and Number(g) and Number(b)
        and r >= 0.80 and g <= 0.32 and b <= 0.32
end

local function StripColors(text)
    if not Text(text) then return "" end
    local s = text
    s = s:gsub("|c%x%x%x%x%x%x%x%x", "")
    s = s:gsub("|cn[^:]+:", "")
    s = s:gsub("|r", "")
    s = s:gsub("^%s+", ""):gsub("%s+$", "")
    return s
end

local function HasInlineRedColor(text)
    if not Text(text) then return false end
    local rr, gg, bb = text:match("^%s*|c%x%x(%x%x)(%x%x)(%x%x)")
    if not rr then return false end
    local r = tonumber(rr, 16)
    local g = tonumber(gg, 16)
    local b = tonumber(bb, 16)
    if not (r and g and b) then return false end
    return M.IsRedColor(r / 255, g / 255, b / 255)
end

function M.InvalidateSkillCache()
    skillCacheDirty = true
end

local function RefreshSkillCache()
    skillCache = {}
    local sawData = false
    local function Record(key, baseRank, modRank)
        if not Text(key) or not Number(baseRank) or baseRank < 0 then return end
        local norm = key:lower():gsub("^%s+", ""):gsub("%s+$", "")
        if norm == "" then return end
        local eff = math.floor(baseRank) + (Number(modRank) and modRank > 0 and math.floor(modRank) or 0)
        if not skillCache[norm] or eff > skillCache[norm] then
            skillCache[norm] = eff
        end
    end

    local api = C_SkillInfo or {}
    local numFn = api.GetNumSkillLines or GetNumSkillLines
    local infoFn = api.GetSkillLineInfo or GetSkillLineInfo
    local total = Read(numFn)
    if Number(total) and total > 0 and type(infoFn) == "function" then
        sawData = true
        local limit = math.min(math.floor(total), 512)
        for i = 1, limit do
            local ok, a, b, _, d, _, f = pcall(infoFn, i)
            if ok then
                if Table(a) then
                    if Public(a.isHeader) and a.isHeader ~= true then
                        local name = Text(a.skillName) and a.skillName or (Text(a.name) and a.name or nil)
                        local rank = Number(a.skillRank) and a.skillRank or (Number(a.rank) and a.rank or nil)
                        local mod = Number(a.skillModifier) and a.skillModifier or (Number(a.modifier) and a.modifier or 0)
                        local lineID = Number(a.skillLineID) and a.skillLineID or (Number(a.skillID) and a.skillID or nil)
                        if rank then
                            if name then Record(name, rank, mod) end
                            if lineID and M.SKILL_LINE_IDS and M.SKILL_LINE_IDS[lineID] then
                                Record(M.SKILL_LINE_IDS[lineID], rank, mod)
                            end
                        end
                    end
                elseif Public(b) and b ~= true and Text(a) and Number(d) then
                    Record(a, d, f)
                end
            end
        end
    end

    if type(api.GetSkillLineInfoByID) == "function" and M.SKILL_LINE_IDS then
        for id, canonicalKey in pairs(M.SKILL_LINE_IDS) do
            local row = Read(api.GetSkillLineInfoByID, id)
            if Table(row) then
                local rank = Number(row.skillRank) and row.skillRank or (Number(row.rank) and row.rank or nil)
                local mod = Number(row.skillModifier) and row.skillModifier or (Number(row.modifier) and row.modifier or 0)
                if rank and rank > 0 then
                    sawData = true
                    Record(canonicalKey, rank, mod)
                end
            end
        end
    end

    if type(GetProfessions) == "function" and type(GetProfessionInfo) == "function" then
        local ok, p1, p2, p3, p4, p5, p6 = pcall(GetProfessions)
        if ok then
            for _, idx in ipairs({ p1, p2, p3, p4, p5, p6 }) do
                if Number(idx) then
                    local ok2, name, _, rank, _, _, _, skillLine, mod = pcall(GetProfessionInfo, idx)
                    if ok2 and Number(rank) then
                        sawData = true
                        if Text(name) then Record(name, rank, mod) end
                        if Number(skillLine) and M.SKILL_LINE_IDS and M.SKILL_LINE_IDS[skillLine] then
                            Record(M.SKILL_LINE_IDS[skillLine], rank, mod)
                        end
                    end
                end
            end
        end
    end

    skillCacheLoaded = sawData
    skillCacheDirty = false
end

function M.GetPlayerSkill(skillKey)
    if not Text(skillKey) then return nil end
    if skillCacheDirty then RefreshSkillCache() end
    if not skillCacheLoaded then return nil end
    return skillCache[skillKey:lower()] or 0
end

local function AppendSkillSuffix(rawText, requiredSkill, currentSkill)
    local suffix
    if db and db.showCurrentSkill ~= false and Number(currentSkill) and currentSkill < requiredSkill then
        suffix = " (" .. tostring(currentSkill) .. "/" .. tostring(requiredSkill) .. ")"
    else
        suffix = " (" .. tostring(requiredSkill) .. ")"
    end
    if rawText:sub(-2) == "|r" then
        return rawText:sub(1, -3) .. suffix .. "|r"
    end
    return rawText .. suffix
end

function M.ResolveSkill(kind, plainLine, headerName, itemID, unitLevel)
    if not db then M.InitDB() end
    if not db or not db.enabled then return nil end
    if not Text(plainLine) then return nil end
    if plainLine:find("%(%d+%)") or plainLine:find("%(%d+/%d+%)") then return nil end

    local lower = plainLine:lower():gsub("%s+", " ")

    if lower == "mining" or lower == "requires mining" then
        if kind == "UNIT" and Number(unitLevel) then
            if db.showCorpses then
                local s = M.CorpseSkillForLevel(unitLevel)
                if s then return s, "mining" end
            end
            return nil
        end
        if db.showNodes then
            local nodeSkill = M.LookupNodeSkill("MINING", headerName)
            if nodeSkill then return nodeSkill, "mining" end
        end
        if kind == "ITEM" and lower == "requires mining" and db.showItems then
            return 1, "mining"
        end
        return nil
    end

    if lower == "herbalism" or lower == "requires herbalism" then
        if kind == "UNIT" and Number(unitLevel) then
            if db.showCorpses then
                local s = M.CorpseSkillForLevel(unitLevel)
                if s then return s, "herbalism" end
            end
            return nil
        end
        if db.showNodes then
            local nodeSkill = M.LookupNodeSkill("HERBALISM", headerName)
            if nodeSkill then return nodeSkill, "herbalism" end
        end
        if kind == "ITEM" and lower == "requires herbalism" and db.showItems then
            return 1, "herbalism"
        end
        return nil
    end

    if lower == "skinnable" or lower == "skinning" or lower == "requires skinning" then
        if Number(unitLevel) and db.showCorpses then
            local s = M.CorpseSkillForLevel(unitLevel)
            if s then return s, "skinning" end
        end
        if kind == "ITEM" and lower == "requires skinning" and db.showItems then
            return 1, "skinning"
        end
        return nil
    end

    if lower == "engineering" then
        if kind == "UNIT" and Number(unitLevel) and db.showCorpses then
            local s = M.CorpseSkillForLevel(unitLevel)
            if s then return s, "engineering" end
        end
        return nil
    end

    if lower == "locked" or lower == "lockpicking" or lower == "requires lockpicking" then
        if not db.showLockpicking then return nil end
        local itemLock = M.LookupItemLockpicking(itemID, headerName)
        if itemLock then return itemLock, "lockpicking" end
        local objLock = M.LookupNodeSkill("LOCKPICKING", headerName)
        if objLock then return objLock, "lockpicking" end
        return nil
    end

    local req = lower:match("^requires%s+(.+)$")
    if req and db.showItems then
        local specSkill = M.SPECIALIZATION_SKILLS[req]
        if specSkill then
            local parentKey = M.SPECIALIZATION_PARENT and M.SPECIALIZATION_PARENT[req] or req
            return specSkill, parentKey
        end
        if M.TRADE_SKILLS[req] then return 1, req end
    end

    return nil
end

local function IsSupportedTooltip(tip)
    if not tip or not Public(tip) or SafeIsForbidden(tip) then return false end
    return tip == GameTooltip or tip == ItemRefTooltip or tip == ShoppingTooltip1 or tip == ShoppingTooltip2
end

local function GetLeftLineFS(tip, tipName, index)
    if Text(tipName) then
        local fs = _G[tipName .. "TextLeft" .. index]
        if fs and Public(fs) then return fs end
    end
    if type(tip.GetLeftLine) == "function" then
        local fs = Read(tip.GetLeftLine, tip, index)
        if fs and Public(fs) then return fs end
    end
    return nil
end

local function ExtractItemID(tip, kind, data)
    if kind == "ITEM" and Table(data) and Number(data.id) and data.id > 0 then
        return data.id
    end
    if type(tip.GetItem) == "function" then
        local _, link = Read(tip.GetItem, tip)
        if Text(link) then
            local id = tonumber(link:match("item:(%d+)"))
            if Number(id) and id > 0 then return id end
        end
    end
    return nil
end

local function ExtractUnitLevel(tip, tipName, numLines)
    if type(tip.GetUnit) == "function" then
        local _, unit = Read(tip.GetUnit, tip)
        if Text(unit) and type(UnitLevel) == "function" then
            local lvl = Read(UnitLevel, unit)
            if Number(lvl) and lvl > 0 then return lvl end
        end
    end
    for i = 2, numLines do
        local fs = GetLeftLineFS(tip, tipName, i)
        if fs then
            local raw = Read(fs.GetText, fs)
            if Text(raw) then
                local plain = StripColors(raw)
                local lvl = tonumber(plain:match("Level%s+(%d+)"))
                if Number(lvl) and lvl > 0 then return lvl end
            end
        end
    end
    return nil
end

function M.ProcessTooltip(tip, kind, data)
    if not db then M.InitDB() end
    if not db or not db.enabled then return false end
    if not IsSupportedTooltip(tip) then return false end
    if processing[tip] then return false end

    local numLines = Read(tip.NumLines, tip)
    if not Number(numLines) or numLines < 2 then return false end
    local tipName = Read(tip.GetName, tip)
    local line1FS = GetLeftLineFS(tip, tipName, 1)
    local headerRaw = line1FS and Read(line1FS.GetText, line1FS)
    local headerName = Text(headerRaw) and StripColors(headerRaw) or nil

    local itemID = ExtractItemID(tip, kind, data)
    local unitLevel = ExtractUnitLevel(tip, tipName, numLines)

    local effKind = kind
    if not effKind then
        if itemID then
            effKind = "ITEM"
        elseif unitLevel then
            effKind = "UNIT"
        else
            effKind = "OBJECT"
        end
    end

    processing[tip] = true
    local changed = false
    for i = 2, numLines do
        local fs = GetLeftLineFS(tip, tipName, i)
        if fs and not SafeIsForbidden(fs) then
            local raw = Read(fs.GetText, fs)
            if Text(raw) then
                local r, g, b = Read(fs.GetTextColor, fs)
                if M.IsRedColor(r, g, b) or HasInlineRedColor(raw) then
                    local plain = StripColors(raw)
                    local skill, skillKey = M.ResolveSkill(effKind, plain, headerName, itemID, unitLevel)
                    if Number(skill) and skill > 0 then
                        local current = (db.showCurrentSkill ~= false) and M.GetPlayerSkill(skillKey) or nil
                        local updated = AppendSkillSuffix(raw, skill, current)
                        if updated ~= raw and type(fs.SetText) == "function" then
                            pcall(fs.SetText, fs, updated)
                            changed = true
                        end
                    end
                end
            end
        end
    end

    if changed and type(tip.Show) == "function" then
        pcall(tip.Show, tip)
    end
    processing[tip] = nil
    return changed
end

local function RegisterHub()
    if registered then return end
    local hub = _G.ArchmageX
    if not hub or type(hub.Register) ~= "function" then return end
    registered = hub:Register("ProfessionTooltipInfo", {
        title = M.title,
        version = M.version,
        alias = "pti",
        category = "tools",
        icon = M.icon,
        description = "Append minimum required skill levels (e.g. Mining (10/65) or Mining (65)) to red trade skill lines on nodes, corpses, and items.",
        toggleLabel = "Profession Tooltip Info",
        isEnabled = function() return db and db.enabled == true or false end,
        setEnabled = function(on)
            if not db then M.InitDB() end
            db.enabled = on == true
        end,
        options = {
            {
                kind = "check",
                label = "Show current skill level (e.g. Mining (10/65))",
                get = function() return db and db.showCurrentSkill ~= false end,
                set = function(on) if db then db.showCurrentSkill = on == true end end,
            },
            {
                kind = "check",
                label = "Ore veins & herb nodes (Mining / Herbalism)",
                get = function() return db and db.showNodes ~= false end,
                set = function(on) if db then db.showNodes = on == true end end,
            },
            {
                kind = "check",
                label = "Corpse gathering (Skinnable / Mining / Herbalism / Engineering)",
                get = function() return db and db.showCorpses ~= false end,
                set = function(on) if db then db.showCorpses = on == true end end,
            },
            {
                kind = "check",
                label = "Equippable & usable item trade skill requirements",
                get = function() return db and db.showItems ~= false end,
                set = function(on) if db then db.showItems = on == true end end,
            },
            {
                kind = "check",
                label = "Locked chests, footlockers, lockboxes & junkboxes",
                get = function() return db and db.showLockpicking ~= false end,
                set = function(on) if db then db.showLockpicking = on == true end end,
            },
        },
    })
end

local function SetupHooks()
    if not hooked and TooltipDataProcessor and type(TooltipDataProcessor.AddTooltipPostCall) == "function"
        and Enum and Enum.TooltipDataType then
        local dt = Enum.TooltipDataType
        if Number(dt.Object) then
            TooltipDataProcessor.AddTooltipPostCall(dt.Object, function(tip, data)
                M.ProcessTooltip(tip, "OBJECT", data)
            end)
        end
        if Number(dt.Unit) then
            TooltipDataProcessor.AddTooltipPostCall(dt.Unit, function(tip, data)
                M.ProcessTooltip(tip, "UNIT", data)
            end)
        end
        if Number(dt.Item) then
            TooltipDataProcessor.AddTooltipPostCall(dt.Item, function(tip, data)
                M.ProcessTooltip(tip, "ITEM", data)
            end)
        end
        hooked = true
    end
    if not onShowHooked and GameTooltip and type(GameTooltip.HookScript) == "function" then
        pcall(GameTooltip.HookScript, GameTooltip, "OnShow", function(self)
            M.ProcessTooltip(self)
        end)
        onShowHooked = true
    end
end

SLASH_ARCHMAGEXPROFESSIONTOOLTIPINFO1 = "/pti"
SLASH_ARCHMAGEXPROFESSIONTOOLTIPINFO2 = "/professiontooltip"
SlashCmdList.ARCHMAGEXPROFESSIONTOOLTIPINFO = function(msg)
    if not db then M.InitDB() end
    local cmd = Text(msg) and msg:match("^%s*(%S*)") or ""
    cmd = cmd:lower()
    if cmd == "on" then
        db.enabled = true
        Say("Enabled.")
    elseif cmd == "off" then
        db.enabled = false
        Say("Disabled.")
    elseif cmd == "toggle" then
        db.enabled = not db.enabled
        Say(db.enabled and "Enabled." or "Disabled.")
    elseif cmd == "status" then
        Say(string.format("v%s — %s (current=%s, nodes=%s, corpses=%s, items=%s, lockpicking=%s)",
            M.version,
            db.enabled and "ON" or "OFF",
            tostring(db.showCurrentSkill),
            tostring(db.showNodes), tostring(db.showCorpses),
            tostring(db.showItems), tostring(db.showLockpicking)))
    else
        local hub = _G.ArchmageX
        if hub and type(hub.Open) == "function" then
            hub:Open("ProfessionTooltipInfo")
        else
            Say("Use /pti on | off | toggle | status.")
        end
    end
end

local driver = CreateFrame("Frame")
for _, ev in ipairs({
    "ADDON_LOADED", "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD",
    "SKILL_LINES_CHANGED", "CHAT_MSG_SKILL", "PLAYER_EQUIPMENT_CHANGED", "SPELLS_CHANGED",
}) do
    pcall(driver.RegisterEvent, driver, ev)
end
driver:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" then
        if arg1 == ADDON or arg1 == "ArchmageX" or arg1 == "ProfessionTooltipInfo" then
            M.InitDB()
            SetupHooks()
            RegisterHub()
        end
    elseif event == "PLAYER_LOGIN" then
        M.InitDB()
        M.InvalidateSkillCache()
        SetupHooks()
        RegisterHub()
    else
        M.InvalidateSkillCache()
    end
end)
M.driver = driver
