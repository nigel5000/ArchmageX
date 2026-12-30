local _, _AMX = ...; local M = _AMX and _AMX.Module and _AMX.Module("MacroIconSearch") or _AMX
local function Public(value) return not (issecretvalue and issecretvalue(value)) end
local function Number(value) return Public(value) and type(value) == "number" and value == value end
local function Read(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, a, b = pcall(fn, ...)
    if ok and Public(a) then
        if Public(b) then return a, b end
        return a
    end
end
M.Read = Read

local lower = string.utf8lower or string.lower
local function Fold(text) return (lower(text):gsub("[%s%p%c]", "")) end
local pathKeys = {}
local function IconKey(icon)
    if not Public(icon) then return end
    if type(icon) == "number" then return icon > 0 and icon or nil end
    if type(icon) ~= "string" or icon == "" then return end
    local id = tonumber(icon)
    if id then return id > 0 and id or nil end
    local path = icon:lower():gsub("/", "\\"):gsub("%.blp$", ""):gsub("%.tga$", "")
    if not path:find("\\", 1, true) then path = "interface\\icons\\" .. path end
    local key = pathKeys[path]
    if not key then
        key = Read(GetFileIDFromPath, path .. ".blp")
        if not Number(key) or key <= 0 then key = Read(GetFileIDFromPath, path) end
        if not Number(key) or key <= 0 then key = path end
        pathKeys[path] = key
    end
    return key
end
M.IconKey = IconKey
local function RealIcon(key)
    return key and key ~= 134400 and key ~= "interface\\icons\\inv_misc_questionmark"
end

function M.Query(text)
    local joined = Fold(text)
    if joined == "" then return end
    local words = {}
    for word in text:gmatch("%S+") do
        word = Fold(word)
        if word ~= "" then words[#words + 1] = word end
    end
    return { joined = joined, words = words }
end

local function Rank(key, query)
    if key == query.joined then return 0 end
    local pos = key:find(query.joined, 1, true)
    if pos then return pos == 1 and 1 or 2 end
    if #query.words < 2 then return end
    for _, word in ipairs(query.words) do
        if not key:find(word, 1, true) then return end
    end
    return 3
end

local catalogs = {}
local function Catalog(kind)
    if catalogs[kind] then return catalogs[kind] end
    local rows = {}
    for _, chunk in ipairs(M.catalog[kind]) do
        for id, name, icon, preferred in chunk:gmatch("(%d+)\t([^\t\n]+)\t([^\t\n]*)\t([01])\n") do
            rows[#rows + 1] = { name, Fold(name), tonumber(id), icon, preferred == "1" }
        end
    end
    catalogs[kind] = rows
    M.catalog[kind] = nil
    return rows
end

local spellIcons, itemIcons = {}, {}
local function Resolve(kind, id)
    local cache = kind == "spell" and spellIcons or itemIcons
    local entry = cache[id]
    if entry then return entry[1], entry[2] end
    local icon, original
    if kind == "spell" then
        icon, original = Read(C_Spell and C_Spell.GetSpellTexture, id)
    else
        icon = Read(C_Item and C_Item.GetItemIconByID, id)
        if not icon and C_Item and type(C_Item.GetItemInfoInstant) == "function" then
            local ok, _, _, _, _, instant = pcall(C_Item.GetItemInfoInstant, id)
            if ok and Public(instant) then icon = instant end
        end
    end
    local key, other = IconKey(icon), IconKey(original)
    if key or other then cache[id] = { key, other } end
    return key, other
end

function M.GetNumPopupIcons(popup)
    if not popup then return 0 end
    if type(popup.GetNumIcons) == "function" then
        local n = Read(popup.GetNumIcons, popup)
        if Number(n) and n > 0 then return n end
    end
    local prov = popup.iconDataProvider
    if prov and type(prov.GetNumIcons) == "function" then
        local n = Read(prov.GetNumIcons, prov)
        if Number(n) and n > 0 then return n end
    end
    return 0
end

function M.GetPopupIconByIndex(popup, index)
    if not popup then return end
    if type(popup.GetIconByIndex) == "function" then
        return Read(popup.GetIconByIndex, popup, index)
    end
    local prov = popup.iconDataProvider
    if prov and type(prov.GetIconByIndex) == "function" then
        return Read(prov.GetIconByIndex, prov, index)
    end
end

function M.NativeIcons(popup)
    local icons = {}
    local count = M.GetNumPopupIcons(popup)
    for i = 1, count do
        local texture = M.GetPopupIconByIndex(popup, i)
        local key = IconKey(texture)
        if RealIcon(key) and not icons[key] then icons[key] = texture end
    end
    return icons
end

function M.Search(query, allowed, kindFilter, live)
    local byIcon, results = {}, {}
    local function Add(key, name, kind, score, folded)
        if not RealIcon(key) or not allowed[key] then return false end
        local row = byIcon[key]
        if not row then
            row = { icon = allowed[key], key = key, rank = score, nameKey = folded, labels = {}, seen = {} }
            byIcon[key] = row
            results[#results + 1] = row
        elseif score < row.rank or (score == row.rank and folded < row.nameKey) then
            row.rank, row.nameKey = score, folded
        end
        local labelKey = kind .. ":" .. folded
        if not row.seen[labelKey] and #row.labels < 12 then
            row.seen[labelKey] = true
            row.labels[#row.labels + 1] = { name = name, kind = kind, rank = score }
        end
        return true
    end

    for _, kind in ipairs({ "spell", "item" }) do
        if not kindFilter or kindFilter == kind then
            for _, row in ipairs(live[kind]) do
                local rank = Rank(row[2], query)
                if rank then Add(row[3], row[1], kind, rank * 4, row[2]) end
            end
            for _, row in ipairs(Catalog(kind)) do
                local rank = Rank(row[2], query)
                if rank then
                    local score = rank * 4 + (row[5] and 1 or 2)
                    local key, original = Resolve(kind, row[3])
                    local found = Add(key, row[1], kind, score, row[2])
                    if original ~= key then found = Add(original, row[1], kind, score, row[2]) or found end
                    if not found and row[4] ~= "" then Add(IconKey(row[4]), row[1], kind, score, row[2]) end
                end
            end
        end
    end
    table.sort(results, function(a, b)
        if a.rank ~= b.rank then return a.rank < b.rank end
        if a.nameKey ~= b.nameKey then return a.nameKey < b.nameKey end
        return tostring(a.key) < tostring(b.key)
    end)
    for _, row in ipairs(results) do
        table.sort(row.labels, function(a, b)
            if a.rank ~= b.rank then return a.rank < b.rank end
            return a.name < b.name
        end)
        row.seen = nil
    end
    return results
end

-- Include names from the live client, including localized names and items
-- added since the bundled catalog was generated. Never scan arbitrary IDs.
function M.LiveNames()
    local live, pending = { spell = {}, item = {} }, {}
    local function Add(kind, name, icon)
        if not Public(name) or type(name) ~= "string" or name == "" then return end
        local key = IconKey(icon)
        if RealIcon(key) then live[kind][#live[kind] + 1] = { name, Fold(name), key } end
    end
    local book = C_SpellBook
    local banks = Enum and Enum.SpellBookSpellBank
    if book and banks then
        local function AddBookSlot(slot, bank)
            local info = Read(book.GetSpellBookItemInfo, slot, bank)
            if type(info) == "table" then Add("spell", info.name, info.iconID) end
        end
        local lines = Read(book.GetNumSpellBookSkillLines) or 0
        for line = 1, lines do
            local info = Read(book.GetSpellBookSkillLineInfo, line)
            if type(info) == "table" and Number(info.itemIndexOffset) and Number(info.numSpellBookItems) then
                for slot = info.itemIndexOffset + 1, info.itemIndexOffset + info.numSpellBookItems do
                    AddBookSlot(slot, banks.Player)
                end
            end
        end
        local petCount = Read(book.HasPetSpells)
        if Number(petCount) then
            for slot = 1, petCount do AddBookSlot(slot, banks.Pet) end
        end
    end
    local seen = {}
    local function AddItem(id, icon)
        if not Number(id) or id <= 0 or seen[id] then return end
        seen[id] = true
        local name = Read(C_Item and C_Item.GetItemNameByID, id)
        if type(name) == "string" and name ~= "" then
            Add("item", name, icon or Resolve("item", id))
        else
            pending[id] = true
            Read(C_Item and C_Item.RequestLoadItemDataByID, id)
        end
    end
    for slot = INVSLOT_FIRST_EQUIPPED or 1, INVSLOT_LAST_EQUIPPED or 19 do
        AddItem(Read(GetInventoryItemID, "player", slot), Read(GetInventoryItemTexture, "player", slot))
    end
    local container = C_Container
    if container then
        for bag = 0, NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4 do
            local size = Read(container.GetContainerNumSlots, bag) or 0
            for slot = 1, size do
                local info = Read(container.GetContainerItemInfo, bag, slot)
                if type(info) == "table" then AddItem(info.itemID, Public(info.iconFileID) and info.iconFileID or nil) end
            end
        end
    end
    return live, pending
end
