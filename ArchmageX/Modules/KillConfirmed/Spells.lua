local _, _AMX = ...; local K = _AMX and _AMX.Module and _AMX.Module("KillConfirmed") or _AMX
K.spells, K.byKey = {}, {}
local cached, combatCache, requests = {}, {}, {}
local lastMeleeLo, lastMeleeHi, lastRangedLo, lastRangedHi

local function Public(v) return not (issecretvalue and issecretvalue(v)) end
local function Text(v) return Public(v) and type(v) == "string" and v ~= "" end
local function Integer(v) return Public(v) and type(v) == "number" and v >= 0 and v < 1000000000 and v == math.floor(v) end
local function Table(v) return Public(v) and type(v) == "table" end
local function ClearFlag(v) return Public(v) and (v == nil or v == false or v == 0) end
local function SetFlag(v) return Public(v) and (v == true or v == 1) end
local function Read(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, value = pcall(fn, ...)
    if ok and Public(value) then return value end
end

local function IsInCombat()
    if type(InCombatLockdown) == "function" then
        local ok, locked = pcall(InCombatLockdown)
        if ok and Public(locked) and locked == true then return true end
    end
    if type(UnitAffectingCombat) == "function" then
        local ok, active = pcall(UnitAffectingCombat, "player")
        if ok and Public(active) and active == true then return true end
    end
    return false
end

local function ValidDamagePair(lo, hi)
    return Public(lo) and Public(hi) and type(lo) == "number" and type(hi) == "number"
        and lo > 0 and hi >= lo and hi < 1000000000
end

function K.SnapshotWeaponDamage()
    if type(UnitDamage) == "function" then
        local ok, lo, hi = pcall(UnitDamage, "player")
        if ok and ValidDamagePair(lo, hi) then
            lastMeleeLo, lastMeleeHi = lo, hi
        end
    end
    if type(UnitRangedDamage) == "function" then
        local ok, _, lo, hi = pcall(UnitRangedDamage, "player")
        if ok and ValidDamagePair(lo, hi) then
            lastRangedLo, lastRangedHi = lo, hi
        end
    end
end

function K.GetWeaponDamage(ranged)
    if ranged then
        if type(UnitRangedDamage) == "function" then
            local ok, _, lo, hi = pcall(UnitRangedDamage, "player")
            if ok and ValidDamagePair(lo, hi) then
                lastRangedLo, lastRangedHi = lo, hi
                return lo, hi, false
            end
        end
        if IsInCombat() and lastRangedLo and lastRangedHi then
            return lastRangedLo, lastRangedHi, true
        end
        return nil
    end
    if type(UnitDamage) == "function" then
        local ok, lo, hi = pcall(UnitDamage, "player")
        if ok and ValidDamagePair(lo, hi) then
            lastMeleeLo, lastMeleeHi = lo, hi
            return lo, hi, false
        end
    end
    if IsInCombat() and lastMeleeLo and lastMeleeHi then
        return lastMeleeLo, lastMeleeHi, true
    end
    return nil
end

local function Request(id)
    if not requests[id] and C_Spell and C_Spell.RequestLoadSpellData then
        requests[id] = "pending"
        pcall(C_Spell.RequestLoadSpellData, id)
    end
end

function K.SpellDataLoaded(id, success)
    if not Integer(id) or requests[id] ~= "pending" then return false end
    requests[id] = "done"
    return Public(success) and success ~= false
end

local function IsClassTab(name)
    return Text(name) and name ~= GENERAL and name ~= "General"
end

local function Add(groups, id, name, subtext, icon, group, order)
    if not Integer(id) or id < 1 then return end
    if not Text(name) then Request(id); return end
    local rank = Text(subtext) and tonumber(subtext:match("^%D*(%d+)%D*$")) or 0
    local prior = groups[name]
    if not prior or rank > prior.rank then
        groups[name] = {key=name, name=name, id=id, rank=rank, group=group, order=order,
            icon=(Integer(icon) or Text(icon)) and icon or nil}
    end
end

local function AddFlyout(groups, flyout, group, tab)
    if not Integer(flyout) or flyout < 1 or type(GetFlyoutInfo) ~= "function" or type(GetFlyoutSlotInfo) ~= "function" then return end
    local ok, _, _, slots, available = pcall(GetFlyoutInfo, flyout)
    if not ok or not SetFlag(available) or not Integer(slots) or slots > 1000 then return end
    for slot=1,slots do
        local read, id, override, learned = pcall(GetFlyoutSlotInfo, flyout, slot)
        if read and SetFlag(learned) then
            if Integer(override) and override > 0 then id = override end
            if Integer(id) and id > 0 and not Read(C_Spell and C_Spell.IsSpellPassive, id) then
                local info = Read(C_Spell and C_Spell.GetSpellInfo, id)
                local name, rank, icon
                if Table(info) then
                    name, rank, icon = info.name, Read(C_Spell.GetSpellSubtext,id), info.iconID
                elseif type(GetSpellInfo)=="function" then
                    local success
                    success, name, rank, icon = pcall(GetSpellInfo, id)
                    if not success then name=nil end
                end
                Add(groups,id,name,rank,icon,group,tab)
            end
        end
    end
end

local function ModernBook(book, groups)
    local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or 0
    local spellKind = Enum and Enum.SpellBookItemType and Enum.SpellBookItemType.Spell or 1
    local flyoutKind = Enum and Enum.SpellBookItemType and Enum.SpellBookItemType.Flyout
    local lines = Read(book.GetNumSpellBookSkillLines)
    if not Integer(lines) or lines > 1000 then return false end
    for tab = 1, lines do
        local info = Read(book.GetSpellBookSkillLineInfo, tab)
        if Table(info) and IsClassTab(info.name) and ClearFlag(info.offSpecID) and ClearFlag(info.isGuild)
            and Integer(info.itemIndexOffset) and Integer(info.numSpellBookItems) and info.numSpellBookItems <= 10000 then
            for slot = info.itemIndexOffset + 1, info.itemIndexOffset + info.numSpellBookItems do
                local item = Read(book.GetSpellBookItemInfo, slot, bank)
                if Table(item) and Public(item.itemType) and item.itemType == spellKind
                    and ClearFlag(item.isPassive) and ClearFlag(item.isOffSpec) then
                    local id = item.spellID
                    if not Integer(id) or id < 1 then id = item.actionID end
                    if Integer(id) and id > 0 then
                        local sub = item.subName
                        if not Text(sub) then sub = Read(C_Spell and C_Spell.GetSpellSubtext, id) end
                        local name, icon = item.name, item.iconID
                        if not Text(name) then
                            local spell = Read(C_Spell and C_Spell.GetSpellInfo,id)
                            if Table(spell) then name, icon = spell.name, spell.iconID end
                        end
                        Add(groups, id, name, sub, icon, info.name, tab)
                    end
                elseif Table(item) and Public(item.itemType) and flyoutKind and item.itemType==flyoutKind and ClearFlag(item.isOffSpec) then
                    AddFlyout(groups,item.actionID,info.name,tab)
                end
            end
        end
    end
    return true
end

local function LegacyBook(groups)
    local lines = Read(GetNumSpellTabs)
    if not Integer(lines) or lines > 1000 then return false end
    local bank = BOOKTYPE_SPELL or "spell"
    for tab = 1, lines do
        local ok, group, _, offset, count = pcall(GetSpellTabInfo, tab)
        if ok and IsClassTab(group) and Integer(offset) and Integer(count) and count <= 10000 then
            for slot = offset + 1, offset + count do
                local itemOK, kind, id = pcall(GetSpellBookItemInfo, slot, bank)
                if itemOK and Public(kind) and kind == "SPELL" and Integer(id)
                    and not Read(IsPassiveSpell,slot,bank) then
                    local nameOK, name, sub = pcall(GetSpellBookItemName, slot, bank)
                    if nameOK then Add(groups,id,name,sub,Read(GetSpellBookItemTexture,slot,bank),group,tab) end
                elseif itemOK and Public(kind) and kind=="FLYOUT" then
                    AddFlyout(groups,id,group,tab)
                end
            end
        end
    end
    return true
end

local schools = {[""]=true, fire=true, frost=true, frostfire=true, arcane=true, nature=true,
    shadow=true, holy=true, physical=true, bleed=true, chaos=true, shadowflame=true}
local schoolMasks = {
    physical=1, bleed=1, holy=2, fire=4, nature=8, frost=16, shadow=32, arcane=64,
    frostfire=20, shadowflame=36, chaos=127,
}
local damageVerbs = {["for"]=true,take=true,takes=true,causing=true,causes=true,deals=true,
    deal=true,dealing=true,does=true,doing=true,inflict=true,inflicts=true,inflicting=true}
local projectileSpells = {
    ["frostbolt"]=true, ["fireball"]=true, ["pyroblast"]=true, ["ice lance"]=true,
    ["frostfire bolt"]=true, ["spellfire bolt"]=true, ["balefire bolt"]=true,
    ["arcane bolt"]=true, ["living flame"]=true,
    ["shadow bolt"]=true, ["soul fire"]=true, ["incinerate"]=true, ["chaos bolt"]=true,
    ["death coil"]=true, ["haunt"]=true,
    ["auto shot"]=true, ["aimed shot"]=true, ["arcane shot"]=true, ["concussive shot"]=true,
    ["multi-shot"]=true, ["steady shot"]=true, ["chimera shot"]=true, ["explosive shot"]=true,
    ["kill shot"]=true, ["serpent sting"]=true, ["scorpid sting"]=true, ["viper sting"]=true,
    ["scatter shot"]=true, ["wyvern sting"]=true, ["silencing shot"]=true,
    ["lightning bolt"]=true, ["lava burst"]=true,
    ["wrath"]=true, ["starsurge"]=true,
    ["throw"]=true, ["shoot"]=true, ["deadly throw"]=true, ["heroic throw"]=true,
    ["shattering throw"]=true, ["shuriken toss"]=true, ["quick draw"]=true,
    ["hammer of wrath"]=true, ["avenger's shield"]=true,
}

local function CombineMask(a, b)
    a, b = a or 0, b or 0
    if a == 0 or a == b then return b end
    if b == 0 then return a end
    local out = 0
    for _, bitVal in ipairs({1, 2, 4, 8, 16, 32, 64}) do
        if math.floor(a / bitVal) % 2 == 1 or math.floor(b / bitVal) % 2 == 1 then
            out = out + bitVal
        end
    end
    return out
end

local function Normalize(text)
    text = text:lower():gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):gsub(" "," "):gsub("–","-")
    text = text:gsub("(%d),(%d%d%d)", "%1%2"):gsub("(%d),(%d%d%d)", "%1%2")
    text = text:gsub("(%d)%s+to%s+(%d)","%1-%2"):gsub("(%d)%s*%-%s*(%d)","%1-%2")
    return (text:gsub("combo%s+points?", "points"))
end

local function ReadTooltip(id)
    local tooltip = Read(C_TooltipInfo and C_TooltipInfo.GetSpellByID,id)
    if not Table(tooltip) or not Table(tooltip.lines) then return end
    local lines = {}
    for _, line in ipairs(tooltip.lines) do
        if Table(line) and Text(line.leftText) then lines[#lines+1] = line.leftText end
    end
    return table.concat(lines,"\n")
end

-- Classification is independent of estimating a number. An attack can
-- clearly deal damage even if its formula or the player's stats are unreadable.
local function DealsDamage(text)
    if not Text(text) then return false end
    text = Normalize(text)
    if text:find("[1-5]%s+points?%s*:%s*[%d%-]+%s+[%a ]-damage")
        or text:find("attack that increases melee damage by %d+")
        or text:find("shot that increases ranged damage by %d+") then return true end
    for verb, start in text:gmatch("(%a+)%s+()") do
        if damageVerbs[verb] then
            local phrase = text:sub(start)
            if verb=="for" or verb=="causing" or verb=="dealing" then
                phrase = phrase:gsub("^an additional%s+", "")
            end
            local school = phrase:match("^[%d%%%.%-]*%s*([%a ]-)damage%f[%A]")
            if school then
                school = school:match("^%s*(.-)%s*$"):gsub("^as%s+", ""):gsub("^points? of ", "")
                local weapon = school:match("^of (.+)") or school
                if schools[school] or weapon=="weapon" or weapon=="normal weapon"
                    or weapon=="ranged weapon" or weapon=="melee weapon" then return true end
            end
        end
    end
    return false
end

function K.RebuildSpellbook()
    local families = {}
    if not (C_SpellBook and ModernBook(C_SpellBook, families)) and not LegacyBook(families) then return false end
    local list, eligible = {}, {}
    for key, row in pairs(families) do
        local desc = Read(C_Spell and C_Spell.GetSpellDescription,row.id)
        if DealsDamage(desc) or DealsDamage(ReadTooltip(row.id)) then
            list[#list+1], eligible[key] = row, row
        elseif not Text(desc) then
            Request(row.id)
        end
    end
    table.sort(list, function(a,b)
        if a.order ~= b.order then return a.order < b.order end
        return a.name < b.name
    end)
    K.spells, K.byKey, cached = list, eligible, {}
    if not IsInCombat() then combatCache = {} end
    return true
end

local function Range(lo,hi,schoolMask)
    return {minimum=lo, midpoint=math.floor((lo+hi)/2+.5), maximum=hi, school=schoolMask}
end

local function Amount(token)
    local lo, hi = token:match("^(%d+)%-(%d+)$")
    if not lo then lo = token:match("^(%d+)$") end
    lo, hi = tonumber(lo), tonumber(hi or lo)
    if lo and lo > 0 and hi >= lo and hi < 1000000000 then return lo, hi end
end

local function WeaponAmount(text)
    if text:find("off%-hand") or text:find("offhand") or text:find("off hand") or text:find("both weapons")
        or text:find("per second") or text:find("every ") or text:find("per stack") then return end
    local ranged = text:find("ranged weapon damage") or text:find("ranged damage")
    local formula = text:gsub("weapon's damage", "weapon damage")
        :gsub("ranged weapon damage", "weapon damage"):gsub("melee weapon damage","weapon damage")
    formula = formula:gsub("of your normal weapon damage","of weapon damage")
        :gsub("of normal weapon damage","of weapon damage")
        :gsub("of your weapon damage","of weapon damage")
        :gsub("your normal weapon damage","normal weapon damage")
        :gsub("your weapon damage","weapon damage")
    local bonusLo, bonusHi, school = 0, 0, 1
    local percent, ending = formula:match("([%d%.]+)%%%s+of%s+weapon damage()")
    if not percent then percent, ending = formula:match("([%d%.]+)%%%s+weapon damage()") end
    if percent and ending then
        local preToken, preSchool = formula:match("(%d[%d%-]*)%s+([%a ]-)damage,?%s+plus%s+[%d%.]+%%%s+of%s+weapon damage")
        if not preToken then
            preToken, preSchool = formula:match("(%d[%d%-]*)%s+([%a ]-)damage,?%s+plus%s+[%d%.]+%%%s+weapon damage")
        end
        if preToken then
            local bLo, bHi = Amount(preToken)
            local sName = preSchool:match("^%s*(.-)%s*$"):gsub("^as%s+", "")
            if bLo and schools[sName] then
                bonusLo, bonusHi = bLo, bHi
                if schoolMasks[sName] then school = CombineMask(school, schoolMasks[sName]) end
            end
        end
    end
    if not ending then
        local extraToken, extraSchool, finish = formula:match("(%d[%d%-]*)%s+([%a ]-)damage in addition to normal weapon damage()")
        if not extraToken then
            extraToken, extraSchool, finish = formula:match("(%d[%d%-]*)%s+([%a ]-)damage in addition to weapon damage()")
        end
        if extraToken then
            local bLo, bHi = Amount(extraToken)
            local sName = extraSchool:match("^%s*(.-)%s*$"):gsub("^as%s+", "")
            if not bLo or not schools[sName] then return end
            ending, bonusLo, bonusHi = finish, bLo, bHi
            if schoolMasks[sName] then school = CombineMask(school, schoolMasks[sName]) end
        else
            ending = formula:match("causes%s+weapon damage()") or formula:match("causes%s+normal weapon damage()")
                or formula:match("deals%s+weapon damage()") or formula:match("deals%s+normal weapon damage()")
                or formula:match("causing%s+weapon damage()") or formula:match("causing%s+normal weapon damage()")
                or formula:match("dealing%s+weapon damage()") or formula:match("dealing%s+normal weapon damage()")
                or formula:match("inflicts%s+weapon damage()") or formula:match("inflicts%s+normal weapon damage()")
                or formula:match("inflicting%s+weapon damage()") or formula:match("inflicting%s+normal weapon damage()")
                or formula:match("for%s+weapon damage()") or formula:match("for%s+normal weapon damage()")
                or formula:match("with%s+weapon damage()") or formula:match("with%s+normal weapon damage()")
        end
        percent = 100
    end
    local token, rest
    if ending then
        local tail = formula:sub(ending)
        local asSchool, afterAs = tail:match("^%s*as%s+(%a+)%s+damage%f[%A]()")
        if asSchool and schoolMasks[asSchool] then
            school = schoolMasks[asSchool]
            tail = tail:sub(afterAs)
        end
        local sep = tail:match("^%s*,?%s*plus%s+()") or tail:match("^%s*,?%s*%+%s*()")
            or tail:match("^%s*,?%s*and%s+an%s+additional%s+()") or tail:match("^%s*,?%s*and%s+additional%s+()")
            or tail:match("^%s*,?%s*and%s+an%s+extra%s+()") or tail:match("^%s*,?%s*and%s+extra%s+()")
        if sep then
            local afterSep = tail:sub(sep)
                :gsub("^an%s+additional%s+", ""):gsub("^additional%s+", "")
                :gsub("^an%s+extra%s+", ""):gsub("^extra%s+", "")
            token, rest = afterSep:match("^(%d[%d%-]*)(.*)$")
            if not token then return end
        elseif tail:match("^%s*%-") then return end
    else
        token, rest = formula:match("attack that increases melee damage by (%d[%d%-]*)(.*)$")
        if not token then token, rest = formula:match("shot that increases ranged damage by (%d[%d%-]*)(.*)$") end
        if not token and (formula:find("next melee") or formula:find("next swing")) then
            token, rest = formula:match("additional%s+(%d[%d%-]*)(.*)$")
        end
        if not token then return end
        percent = 100
    end
    if token then
        if rest:match("^%%") or rest:match("^%.%d") or rest:match("^%-") then return end
        local bLo, bHi = Amount(token)
        if not bLo then return end
        bonusLo, bonusHi = bLo, bHi
        local asBonus = rest:match("^%s*as%s+(%a+)%s+damage%f[%A]")
        if asBonus and schoolMasks[asBonus] then
            school = schoolMasks[asBonus]
        else
            local flatSchool = rest:match("^%s*(%a+)%s+damage%f[%A]")
            if flatSchool and schoolMasks[flatSchool] then
                school = CombineMask(school, schoolMasks[flatSchool])
            end
        end
    end
    if not ranged and formula:find("%f[%a]shot%f[%A]") then return end
    local lo, hi = K.GetWeaponDamage(ranged)
    if not lo or not hi then return end
    percent=tonumber(percent)
    if not percent or percent<=0 or percent>10000 then return end
    local factor=percent/100
    return {[0]=Range(math.floor(lo*factor+bonusLo+.5),math.floor(hi*factor+bonusHi+.5),school)}
end

local function Estimate(text)
    if not Text(text) then return end
    text = Normalize(text)
    if text:find("[1-5]%s+points?%s*:") then
        local rows = {}
        for point, token, school in text:gmatch("([1-5])%s+points?%s*:%s*([%d%-]+)%s+([%a ]-)damage") do
            local lo, hi = Amount(token)
            local sName = school:match("^%s*(.-)%s*$")
            if lo and schools[sName] then rows[tonumber(point)] = Range(lo, hi, schoolMasks[sName]) end
        end
        for index=1,5 do if not rows[index] then return end end
        return rows
    end
    text = text:gsub("secs?%.", " sec ")
    -- Shields and conditional procs do not describe an immediate attack.
    for _, fragment in ipairs({"absorb","chance to","when struck","when hit",
        "when attacked","attack power","spell power","damage taken"}) do
        if text:find(fragment) then return end
    end
    if text:find("weapon damage") or text:find("weapon's damage")
        or text:find("increases melee damage by") or text:find("increases ranged damage by")
        or ((text:find("next melee") or text:find("next swing")) and text:find("additional")) then
        return WeaponAmount(text)
    end
    local at, totalLow, totalHigh, totalMask = 1, 0, 0, 0
    while true do
        local first, last, token, school = text:find("(%d[%d%-]*)%s+([%a ]-)damage%f[%A]", at)
        if not first then break end
        local lo, hi = Amount(token)
        local sName = school:match("^%s*(.-)%s*$"):gsub("^as%s+", ""):gsub("^points?%s+of%s+", "")
        if not lo or not schools[sName] then return end
        local prefix, tail = text:sub(at,first-1), text:sub(last+1)
        local verb = prefix:match("(%a+)%s*$")
        if totalLow==0 then
            if not damageVerbs[verb] then return end
        elseif verb~="additional" or not tail:match("^%s+over%s+[%d%.]+%s+sec") then
            -- Cannot safely combine splash, secondary targets or proc damage.
            return
        end
        local ticks = 1
        local clause = tail:match("^[^%.\n]*") or ""
        if clause:find(" every ") or clause:find(" per ") or clause:find(" each second") then
            local step = tonumber(clause:match("every%s+([%d%.]+)%s+sec"))
            if clause:match("each%s+second") or clause:match("per%s+second") then step = 1 end
            local duration = tonumber(clause:match("for%s+([%d%.]+)%s+sec"))
            if not step or step <= 0 or not duration or duration < step then return end
            ticks = duration/step
            if ticks ~= math.floor(ticks) then return end
        end
        totalMask = CombineMask(totalMask, schoolMasks[sName])
        totalLow, totalHigh = totalLow+lo*ticks, totalHigh+hi*ticks
        at = last+1
    end
    if totalLow > 0 then return {[0]=Range(totalLow,totalHigh,totalMask>0 and totalMask or nil)} end
end

function K.ClearDamageCache() cached = {} end

function K.GetDamageRows(key)
    local spell = K.byKey[key]
    if not spell then return end
    local id = spell.id
    if cached[id] ~= nil then return cached[id] or nil end
    local desc = Read(C_Spell and C_Spell.GetSpellDescription, id)
    local rows = Estimate(desc)
    if not rows then
        rows = Estimate(ReadTooltip(id))
        if not rows and not Text(desc) then Request(id) end
    end
    if rows then
        combatCache[id] = rows
        cached[id] = rows
        return rows
    end
    if IsInCombat() and combatCache[id] then
        cached[id] = combatCache[id]
        return combatCache[id]
    end
    cached[id] = false
    return nil
end

function K.GetDamageRowBySpellID(spellID, fallbackName)
    if Integer(spellID) and spellID > 0 then
        local rows = cached[spellID]
        if rows == nil then
            local desc = Read(C_Spell and C_Spell.GetSpellDescription, spellID)
            rows = Estimate(desc)
            if not rows then
                rows = Estimate(ReadTooltip(spellID))
                if not rows and not Text(desc) then Request(spellID) end
            end
            if rows then
                combatCache[spellID] = rows
                cached[spellID] = rows
            elseif IsInCombat() and combatCache[spellID] then
                rows = combatCache[spellID]
                cached[spellID] = rows
            else
                cached[spellID] = false
            end
        end
        if rows and rows[0] then return rows[0] end
    end
    if Text(fallbackName) and K.byKey[fallbackName] then
        local rows = K.GetDamageRows(fallbackName)
        return rows and rows[0] or nil
    end
end

function K.GetSpellName(spellID, fallbackName)
    if Text(fallbackName) then return fallbackName end
    if Integer(spellID) and spellID > 0 then
        local info = Read(C_Spell and C_Spell.GetSpellInfo, spellID)
        if Table(info) and Text(info.name) then return info.name end
        if type(GetSpellInfo) == "function" then
            local ok, name = pcall(GetSpellInfo, spellID)
            if ok and Text(name) then return name end
        end
        for _, spell in ipairs(K.spells or {}) do
            if spell.id == spellID and Text(spell.name) then return spell.name end
        end
    end
end

function K.IsProjectileSpell(spellID, fallbackName)
    local name = K.GetSpellName(spellID, fallbackName)
    return Text(name) and projectileSpells[name:lower()] == true or false
end

function K.DebugSpells(filter)
    local out = function(msg) print("|cffffcc44KillConfirmed:|r " .. msg) end
    local okM, mLo, mHi = pcall(UnitDamage, "player")
    local okR, _, rLo, rHi = pcall(UnitRangedDamage, "player")
    local mStr = (okM and ValidDamagePair(mLo, mHi)) and string.format("%.1f-%.1f", mLo, mHi) or "secret/unavail"
    local rStr = (okR and ValidDamagePair(rLo, rHi)) and string.format("%.1f-%.1f", rLo, rHi) or "secret/unavail"
    local cMStr = (lastMeleeLo and lastMeleeHi) and string.format("%.1f-%.1f", lastMeleeLo, lastMeleeHi) or "none"
    local estMode = K.db and K.db.estimate or "?"
    out(string.format("v%s class=%s combat=%s est=%s melee=%s (cached=%s) ranged=%s",
        tostring(K.version), tostring(K.class), tostring(IsInCombat()), tostring(estMode), mStr, cMStr, rStr))
    local query = Text(filter) and filter:lower() or nil
    local keys = {}
    if query then
        for _, spell in ipairs(K.spells or {}) do
            if spell.name:lower():find(query, 1, true) then keys[#keys + 1] = spell.key end
        end
    else
        for _, key in ipairs(K.GetSelectedSpells and K.GetSelectedSpells() or {}) do keys[#keys + 1] = key end
    end
    if #keys == 0 then out("No matching or selected spells."); return end
    for _, key in ipairs(keys) do
        local spell = K.byKey and K.byKey[key]
        if not spell then
            out(tostring(key) .. ": not in spellbook")
        else
            local desc = Read(C_Spell and C_Spell.GetSpellDescription, spell.id)
            local rows = K.GetDamageRows(key)
            local r = rows and (rows[0] or rows[1])
            local est = r and string.format("%d/%d/%d (school=%s)", r.minimum, r.midpoint, r.maximum, tostring(r.school)) or "unavailable"
            out(string.format("%s (id=%d): est=%s", spell.name, spell.id, est))
            local raw = Text(desc) and desc or ReadTooltip(spell.id)
            if Text(raw) then out("  text: " .. raw:gsub("\n", " | "):sub(1, 220)) else out("  text: <unreadable>") end
        end
    end
end
