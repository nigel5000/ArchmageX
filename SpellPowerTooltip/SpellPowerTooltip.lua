local addon, M = ...
local version = "0.1.16"
local db, hooked, itemHooked, registered
local itemShiftState=setmetatable({}, {__mode="k"})
local lastPower = {}
local mixedSchool
local refreshQueued
local schoolNames = {[2]="Holy", [3]="Fire", [4]="Nature", [5]="Frost", [6]="Shadow", [7]="Arcane"}

local function Public(value)
    return not (issecretvalue and issecretvalue(value))
end

local function Number(value)
    return Public(value) and type(value) == "number" and value == value and math.abs(value) < math.huge
end

local function Read(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, value = pcall(fn, ...)
    if ok and Public(value) then return value end
end

local function SamplePower(key)
    local value
    if key == "healing" then value = Read(GetSpellBonusHealing)
    else value = Read(GetSpellBonusDamage, key) end
    if Number(value) then
        lastPower[key] = value
        return value
    end
end

local function MixedPower(fire, frost)
    -- Compare two school totals from the same readable snapshot.
    -- The higher total already includes generic spell power.
    if Number(fire) and Number(frost) then
        mixedSchool = fire == frost and 35 or (fire > frost and 3 or 5)
        lastPower[35] = math.max(fire, frost)
        return lastPower[35], false, mixedSchool
    end
    return lastPower[35], true, mixedSchool
end

local function Power(key)
    if key == 35 then
        return MixedPower(SamplePower(3), SamplePower(5))
    end
    local value = SamplePower(key)
    if value ~= nil then return value, false, key end
    return lastPower[key], true, key
end

local function RefreshPower()
    local fire, frost
    for school = 2, 7 do
        local value = SamplePower(school)
        if school == 3 then fire = value elseif school == 5 then frost = value end
    end
    MixedPower(fire, frost)
    SamplePower("healing")
end

local function QueuePowerRefresh()
    if refreshQueued then return end
    if not C_Timer or type(C_Timer.After) ~= "function" then RefreshPower(); return end
    refreshQueued = true
    -- Stat changes can settle after the aura/equipment event.
    C_Timer.After(.05, function()
        refreshQueued = nil
        RefreshPower()
    end)
end

local function Percent(tenths)
    if tenths % 10 == 0 then return ("%d%%"):format(tenths / 10) end
    return ("%.1f%%"):format(tenths / 10)
end

local function Effect(tenths, power, cached, first, source)
    local text = "|cff00ff00" .. Percent(tenths) .. "|r" .. (first and " of spell power" or "")
    if Number(power) then
        local amount = math.floor(math.abs(power) * tenths / 1000 + .5)
        if amount > 0 and power < 0 then amount = -amount end
        local detail = source and (" from %s %s"):format(tostring(power), source) or ""
        text = text .. (" |cff00ff00(%+d%s%s)|r"):format(amount, cached and " cached" or "", detail)
    end
    return text
end

local function TooltipLine(id)
    local row = Number(id) and M.coefficients[id]
    if not row then return end
    if row.note then return row.note end
    local damage, healing, hasDamage, hasHealing
    local damageCached, healingCached, school
    local showSource = Read(IsShiftKeyDown) == true
    local multiple = #row > 3
    for i = 2, #row, 2 do
        if row[i] == 2 or row[i] == 4 then hasHealing = true else hasDamage = true end
    end
    if hasDamage then damage, damageCached, school = Power(row[1]) end
    if hasHealing then healing, healingCached = Power("healing") end
    local parts = {}
    for i = 2, #row, 2 do
        local kind = row[i]
        local isHeal = kind == 2 or kind == 4
        local power, cached, source
        if isHeal then
            power, cached = healing, healingCached
            if showSource then source = "healing power" end
        else
            power, cached = damage, damageCached
            if showSource then
                local name = schoolNames[school] or (school == 35 and "Fire/Frost")
                if name then source = name .. " power" end
            end
        end
        local label = ""
        if kind == 3 then label = hasHealing and " damage per tick" or " per tick"
        elseif kind == 4 then label = hasDamage and " healing per tick" or " per tick"
        elseif kind == 5 then label = " per melee hit"
        elseif kind == 6 then label = " on Judgement"
        elseif row.estimate then label = " on the base hit"
        elseif multiple then label = kind == 2 and " healing" or " on hit" end
        parts[#parts + 1] = Effect(row[i + 1], power, cached, i == 2, source) .. label
    end
    local prefix = row.estimate and "Estimated " or "Receives "
    return prefix .. table.concat(parts, "; ")
end

local function OnSpellTooltip(tip, data)
    if not db or not db.enabled or not Public(tip) or not tip or
        (tip ~= GameTooltip and tip ~= ItemRefTooltip) or Read(tip.IsForbidden, tip) ~= false then return end
    if not Public(data) or type(data) ~= "table" then return end
    local info = Read(tip.GetProcessingTooltipInfo, tip)
    if type(info) == "table" and (not Public(info.append) or info.append) then return end
    local line = TooltipLine(data.id)
    if line then
        Read(tip.AddLine, tip, " ")
        Read(tip.AddLine, tip, line, .59, .82, 1, true)
    end
end

local function OnItemTooltip(tip,data)
    if not db or not db.itemsEnabled or not Public(tip) or not tip or
        (tip~=GameTooltip and tip~=ItemRefTooltip) or Read(tip.IsForbidden,tip)~=false then return end
    if not Public(data) or type(data)~="table" then return end
    local info=Read(tip.GetProcessingTooltipInfo,tip)
    if type(info)=="table" and (not Public(info.append) or info.append) then return end
    -- Own equipped-slot tooltips describe the current state, not a proposed swap.
    if type(info)=="table" and Public(info.getterName) and info.getterName=="GetInventoryItem" and
        Public(info.getterArgs) and type(info.getterArgs)=="table" and
        Public(info.getterArgs[1]) and info.getterArgs[1]=="player" then return end
    local link=M.ItemTooltipLink(tip,data,info)
    local showDetails=Read(IsShiftKeyDown)==true
    local lines=M.ItemComparisonLines(link,showDetails,db)
    if lines then
        itemShiftState[tip]=showDetails
        Read(tip.AddLine,tip," ")
        -- Non-wrapping lines participate in the native tooltip's width
        -- calculation, so the frame grows to fit the comparison text.
        -- Leave Blizzard's item-description and spell wrapping unchanged.
        for i,line in ipairs(lines) do
            if i==1 or line=="Spell" or line=="Physical" then Read(tip.AddLine,tip,line,.7,.74,.79,false)
            else Read(tip.AddLine,tip,line,.59,.82,1,false) end
        end
    end
end

-- Rebuild from the native tooltip data rather than appending another
-- copy of our lines when Shift is pressed/released over an open item.
local function RefreshItemDetails()
    if not db or not db.itemsEnabled then return end
    local showDetails=Read(IsShiftKeyDown)==true
    local itemType=Enum and Enum.TooltipDataType and Enum.TooltipDataType.Item
    if not Number(itemType) then return end
    local function Refresh(tip)
        if not tip or not Public(tip) or itemShiftState[tip]==nil or itemShiftState[tip]==showDetails or
            Read(tip.IsShown,tip)~=true or Read(tip.IsForbidden,tip)~=false or
            Read(tip.IsTooltipType,tip,itemType)~=true then return end
        -- If the client refresh method is absent, the next normal hover
        -- still calculates the correct Shift state.
        local fn=tip.RefreshData or tip.RebuildFromTooltipInfo
        if type(fn)=="function" then
            local ok=pcall(fn,tip)
            if ok then itemShiftState[tip]=showDetails end
        end
    end
    Refresh(GameTooltip)
    if ItemRefTooltip~=GameTooltip then Refresh(ItemRefTooltip) end
end

local function Setup()
    if not hooked and TooltipDataProcessor and Enum and Enum.TooltipDataType then
        local spell = Enum.TooltipDataType.Spell
        if Number(spell) and type(TooltipDataProcessor.AddTooltipPostCall) == "function" then
            TooltipDataProcessor.AddTooltipPostCall(spell, OnSpellTooltip)
            hooked = true
        end
    end
    if not itemHooked and TooltipDataProcessor and Enum and Enum.TooltipDataType then
        local item=Enum.TooltipDataType.Item
        if Number(item) and type(TooltipDataProcessor.AddTooltipPostCall)=="function" then
            TooltipDataProcessor.AddTooltipPostCall(item,OnItemTooltip)
            itemHooked=true
        end
    end
    if not registered and ArchmageX and type(ArchmageX.Register) == "function" then
        registered = ArchmageX:Register(addon, {
            title = "Spell Power Tooltip", version = version, alias = "spt",
            icon = "Interface\\AddOns\\SpellPowerTooltip\\Icon",
            description = "Show spell coefficients and class-relevant gear changes to spell, melee and ranged stats.",
            toggleLabel = "Tooltip additions",
            isEnabled = function() return db and (db.enabled == true or db.itemsEnabled == true) or false end,
            setEnabled = function(enabled)
                if not db then return end
                local on = enabled == true
                db.enabled = on
                db.itemsEnabled = on
            end,
            options = {{
                kind = "check", label = "Show spell power in spell tooltips",
                get = function() return db.enabled end,
                set = function(enabled) db.enabled = enabled == true end,
            },{
                kind = "check", label = "Show gear stat changes in item tooltips",
                get = function() return db.itemsEnabled end,
                set = function(enabled) db.itemsEnabled = enabled == true end,
            },{
                kind = "check", label = "Spell power: relative % (off = points)",
                get = function() return db.powerRelative end,
                set = function(enabled) db.powerRelative = enabled == true end,
            },{
                kind = "check", label = "Spell crit: relative % (off = actual crit %)",
                get = function() return db.critRelative end,
                set = function(enabled) db.critRelative = enabled == true end,
            },{
                kind = "check", label = "Spell hit: relative % (off = actual hit %)",
                get = function() return db.hitRelative end,
                set = function(enabled) db.hitRelative = enabled == true end,
            },{
                kind = "check", label = "Strength: relative % (off = points)",
                get = function() return db.strengthRelative end,
                set = function(enabled) db.strengthRelative = enabled == true end,
            },{
                kind = "check", label = "Agility: relative % (off = points)",
                get = function() return db.agilityRelative end,
                set = function(enabled) db.agilityRelative = enabled == true end,
            },{
                kind = "check", label = "Attack power: relative % (off = points)",
                get = function() return db.attackPowerRelative end,
                set = function(enabled) db.attackPowerRelative = enabled == true end,
            },{
                kind = "check", label = "Melee crit: relative % (off = actual crit %)",
                get = function() return db.meleeCritRelative end,
                set = function(enabled) db.meleeCritRelative = enabled == true end,
            },{
                kind = "check", label = "Melee hit: relative % (off = actual hit %)",
                get = function() return db.meleeHitRelative end,
                set = function(enabled) db.meleeHitRelative = enabled == true end,
            },{
                kind = "check", label = "Ranged AP: relative % (off = points)",
                get = function() return db.rangedPowerRelative end,
                set = function(enabled) db.rangedPowerRelative = enabled == true end,
            },{
                kind = "check", label = "Ranged crit: relative % (off = actual crit %)",
                get = function() return db.rangedCritRelative end,
                set = function(enabled) db.rangedCritRelative = enabled == true end,
            },{
                kind = "check", label = "Ranged hit: relative % (off = actual hit %)",
                get = function() return db.rangedHitRelative end,
                set = function(enabled) db.rangedHitRelative = enabled == true end,
            }},
        })
    end
end

local events = CreateFrame("Frame")
local unitEvents = { UNIT_AURA = true, UNIT_STATS = true, UNIT_INVENTORY_CHANGED = true, PLAYER_DAMAGE_DONE_MODS = true }
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("PLAYER_REGEN_DISABLED")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
events:RegisterEvent("MODIFIER_STATE_CHANGED")
for event in pairs(unitEvents) do events:RegisterEvent(event) end
events:SetScript("OnEvent", function(_, event, name)
    if event=="MODIFIER_STATE_CHANGED" then
        if Public(name) and (name=="LSHIFT" or name=="RSHIFT") then RefreshItemDetails() end
        return
    end
    if unitEvents[event] and (not Public(name) or name ~= "player") then return end
    if event == "ADDON_LOADED" and name == addon then
        if not Public(SpellPowerTooltipDB) or type(SpellPowerTooltipDB) ~= "table" then SpellPowerTooltipDB = {} end
        db = SpellPowerTooltipDB
        if not Public(db.enabled) or type(db.enabled) ~= "boolean" then db.enabled = true end
        if not Public(db.itemsEnabled) or type(db.itemsEnabled) ~= "boolean" then db.itemsEnabled = true end
        if not Public(db.powerRelative) or type(db.powerRelative)~="boolean" then db.powerRelative=true end
        if not Public(db.critRelative) or type(db.critRelative)~="boolean" then db.critRelative=false end
        if not Public(db.hitRelative) or type(db.hitRelative)~="boolean" then db.hitRelative=false end
        if not Public(db.strengthRelative) or type(db.strengthRelative)~="boolean" then db.strengthRelative=false end
        if not Public(db.agilityRelative) or type(db.agilityRelative)~="boolean" then db.agilityRelative=false end
        if not Public(db.attackPowerRelative) or type(db.attackPowerRelative)~="boolean" then db.attackPowerRelative=true end
        if not Public(db.meleeCritRelative) or type(db.meleeCritRelative)~="boolean" then db.meleeCritRelative=false end
        if not Public(db.meleeHitRelative) or type(db.meleeHitRelative)~="boolean" then db.meleeHitRelative=false end
        if not Public(db.rangedPowerRelative) or type(db.rangedPowerRelative)~="boolean" then db.rangedPowerRelative=true end
        if not Public(db.rangedCritRelative) or type(db.rangedCritRelative)~="boolean" then db.rangedCritRelative=false end
        if not Public(db.rangedHitRelative) or type(db.rangedHitRelative)~="boolean" then db.rangedHitRelative=false end
        RefreshPower()
    end
    if not db then return end
    if event == "ADDON_LOADED" or event == "PLAYER_LOGIN" then Setup() end
    if event ~= "ADDON_LOADED" then
        if event == "PLAYER_REGEN_ENABLED" or event == "PLAYER_REGEN_DISABLED" then RefreshPower() end
        QueuePowerRefresh()
    end
end)
