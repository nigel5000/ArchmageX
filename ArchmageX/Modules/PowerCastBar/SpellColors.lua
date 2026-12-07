local _, _AMX = ...; local M = _AMX and _AMX.Module and _AMX.Module("PowerCastBar") or _AMX

-- SpellInfo has no school field. Known families cover non-damage casts and
-- misleading names (Holy Fire, Starfire), with spell text as a second source.
local palette = {
    [1] = { "physical", .70, .73, .78 },
    [2] = { "holy", .95, .82, .47 },
    [4] = { "fire", .93, .41, .25 },
    [8] = { "nature", .56, .77, .40 },
    [16] = { "frost", .51, .81, .95 },
    [20] = { "frostfire", .80, .52, .72 },
    [32] = { "shadow", .51, .37, .67 },
    [64] = { "arcane", .66, .53, .90 },
}
M.schoolOrder = {1,2,4,8,16,32,64,20}
M.schoolLabels = {[1]="Physical",[2]="Holy",[4]="Fire",[8]="Nature",[16]="Frost",[32]="Shadow",[64]="Arcane",[20]="Frostfire"}
M.schoolDefaults = {}
for school,color in pairs(palette) do M.schoolDefaults[school]=M.RGBHex(color[2],color[3],color[4]) end

function M.InitSchoolColors()
    local saved=M.db.schoolColors
    if M.Secret(saved) or type(saved)~="table" then saved={} end
    local colors={}
    for _,school in ipairs(M.schoolOrder) do colors[school]=M.NormalizeHex(saved[school]) or M.schoolDefaults[school] end
    M.db.schoolColors=colors
end

function M.SetSchoolColor(school,value)
    if not M.Number(school) or not M.schoolDefaults[school] then return false end
    local hex=M.NormalizeHex(value)
    if not hex then return false end
    M.db.schoolColors[school]=hex
    if M.ApplyOptions then M.ApplyOptions() end
    return true
end

function M.ResetSchoolColors()
    for school,hex in pairs(M.schoolDefaults) do M.db.schoolColors[school]=hex end
    M.db.progressColor=M.defaults.progressColor
    M.db.backgroundBar=M.defaults.backgroundBar
    M.db.scannerHead=M.defaults.scannerHead
    M.db.scannerGlow=M.defaults.scannerGlow
    M.db.scannerTail=M.defaults.scannerTail
    if M.ApplyOptions then M.ApplyOptions() end
end

local families = {
    [1] = {1464, 19434, 2643}, -- Slam, Aimed Shot, Multi-Shot
    [2] = {585, 596, 635, 879, 139, 2050, 2054, 2060, 2061, 2812, 7328, 9484, 14914, 15237, 19750},
    [4] = {133, 348, 543, 1949, 2120, 2136, 2948, 5740, 6353, 8050, 11113, 11366, 17962, 29722, 51505},
    [8] = {331, 339, 403, 421, 740, 1064, 2008, 2637, 5176, 5185, 5570, 8004, 8042, 8936, 16914, 20484},
    [16] = {10, 116, 120, 122, 168, 6143, 7302, 8056, 30455},
    [20] = {1237313}, -- Forever Frostfire Bolt; other ranks share its localized name
    [32] = {172, 589, 605, 686, 689, 710, 980, 1120, 5138, 5484, 5782, 6358, 6789, 8092, 8122, 15407, 34914},
    [64] = {118, 130, 587, 604, 759, 1008, 1449, 1459, 1463, 1953, 2139, 2912, 3044, 3561, 3562,
        3563, 3565, 3566, 3567, 5143, 5504, 8921, 10059, 11416, 11417, 11418, 11419, 11420, 12051, 23028, 30451},
}
local knownIDs, knownNames, learned = {}, nil, {}
for school, ids in pairs(families) do
    for _, id in ipairs(ids) do knownIDs[id] = school end
end

local function Plain(value)
    if not M.Secret(value) and type(value) == "string" and value ~= "" then
        return value:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):lower()
    end
end

local function FamilyNames()
    if knownNames then return knownNames end
    knownNames = {}
    local getName = C_Spell and C_Spell.GetSpellName
    for id, school in pairs(knownIDs) do
        local name = Plain(M.Safe(getName, id))
        if name then
            local old = knownNames[name]
            knownNames[name] = (old == nil or old == school) and school or false
        end
    end
    return knownNames
end

local damageWords = {
    enUS = "damage", enGB = "damage", deDE = "schaden", frFR = "dégâts",
    esES = "daño", esMX = "daño", itIT = "dann", ptBR = "dano",
    ruRU = "урон", koKR = "피해", zhCN = "伤害", zhTW = "傷害",
}
local locale = GetLocale and GetLocale() or "enUS"
local words

local function SchoolWords()
    if words then return words end
    words = {}
    local api = C_Spell and C_Spell.GetSchoolString or GetSchoolString
    local unknown = Plain(M.Safe(api, 0))
    local byWord = {}
    for mask, color in pairs(palette) do
        byWord[color[1]] = mask
        local localized = Plain(M.Safe(api, mask))
        if localized and localized ~= unknown then
            local old = byWord[localized]
            byWord[localized] = (old == nil or old == mask) and mask or false
        end
    end
    for word, mask in pairs(byWord) do if mask then words[word] = mask end end
    return words
end

local function InText(description)
    local text = Plain(description)
    if not text then return end
    local damage = damageWords[locale] or "damage"
    local english = damage == "damage"
    local school, best
    for word, mask in pairs(SchoolWords()) do
        local from = 1
        while true do
            local first, last = text:find(word, from, true)
            if not first then break end
            local matches
            if english then
                matches = (first == 1 or not text:sub(first - 1, first - 1):match("%a")) and
                    text:sub(last + 1):match("^%s+damage%f[%A]")
            else
                -- Locales can put the school before or after their damage
                -- word, including a compound such as German Frostschaden.
                matches = text:sub(math.max(1, first - 25), last + 25):find(damage, 1, true)
            end
            if matches and (not best or first < best or (first == best and mask == 20)) then
                school, best = mask, first
            end
            from = last + 1
        end
    end
    return school
end

local function Resolve(current)
    local spell = current.spell
    if M.Number(spell) and spell > 0 then
        local school = knownIDs[spell] or learned[spell]
        if school then return school end
        local api = C_Spell or {}
        local name = Plain(M.Safe(api.GetSpellName, spell)) or Plain(current.name)
        -- Rank names stay the same even when their spell IDs differ.
        school = name and FamilyNames()[name]
        if not school then school = InText(M.Safe(api.GetSpellDescription, spell)) end
        if not school then
            local base = M.Safe(api.GetBaseSpell, spell)
            if M.Number(base) then school = knownIDs[base] end
        end
        if school then learned[spell] = school end
        return school
    end
    local name = Plain(current.name)
    return name and FamilyNames()[name]
end

function M.SpellColor(current)
    local school = current and Resolve(current)
    local color = school and M.db.schoolColors[school]
    if color then return M.HexRGB(color) end
end
