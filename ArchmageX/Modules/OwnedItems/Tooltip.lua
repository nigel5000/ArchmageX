local _, _AMX = ...; local O = _AMX and _AMX.Module and _AMX.Module("OwnedItems") or _AMX
local state, hooked, processorHooked, updating = nil, false, false, false

local function Editable(tip)
    if not tip or O.Secret(tip) then return false end
    local forbidden = O.Call(tip.IsForbidden, tip)
    if forbidden ~= false then return false end
    if O.Call(InCombatLockdown) == true and O.Call(tip.IsProtected, tip) ~= false then return false end
    return true
end

local function Lines(id)
    local totals = O.Totals(id)
    if not totals then return nil end
    local pending = O.inventoryDirty or
        (totals.currentBankKnown and not totals.currentBankNeedsRefresh and O.bankDirty and O.CanReadBank())
    local mineIncomplete = not totals.currentInventoryKnown or not totals.currentBankKnown or
        totals.currentBankNeedsRefresh or pending
    local allIncomplete = totals.unknownBanks > 0 or totals.refreshBanks > 0 or
        totals.unknownInventories > 0 or pending
    local mine = "Owned on Current: " ..
        (totals.currentInventoryKnown and O.Format(totals.mine) or "--")
    local all = "Owned on All: " .. O.Format(totals.total)
    if mineIncomplete then mine = mine .. "*" end
    if allIncomplete then all = all .. "*" end
    return mine, all, mineIncomplete, allIncomplete
end

function O.AddOwnershipLines(tip,id,separate)
    local rows={}
    if not Editable(tip) or not O.db or not O.db.enabled then return rows end
    local labels=O.ItemOwnerLabels(id)
    if separate and #labels>0 then tip:AddLine(" ") end
    local name=O.Call(tip.GetName,tip)
    for _,label in ipairs(labels) do
        tip:AddLine(label,0.65,0.8,1)
        rows[#rows+1]={text=O.Text(name) and _G[name.."TextLeft"..tip:NumLines()] or nil}
    end
    return rows
end

local function QuestText(count,incomplete)
    return "Needed for Quests: "..O.Format(count)..(incomplete and "*" or "")
end

function O.AddQuestNeedLine(tip,id)
    local row={count=0}
    if not Editable(tip) or not O.db or not O.db.enabled then return row end
    local count,incomplete=O.NeededForQuests(id)
    row.count=count
    if count>0 then
        local name=O.Call(tip.GetName,tip)
        tip:AddLine(" ")
        row.spacer=O.Text(name) and _G[name.."TextLeft"..tip:NumLines()] or nil
        tip:AddLine(QuestText(count,incomplete),1,1,incomplete and 0 or 1)
        row.text=O.Text(name) and _G[name.."TextLeft"..tip:NumLines()] or nil
    end
    return row
end

local function UpdateRows(tip, show,labels)
    if not state or state.tip ~= tip or not Editable(tip) or not O.db.enabled then return end
    local one, all, mineIncomplete, allIncomplete = Lines(state.id)
    if not one then return end
    labels=labels or O.ItemOwnerLabels(state.id)
    if #labels~=#state.owners then return false end
    local needed,questIncomplete=O.NeededForQuests(state.id)
    if (needed>0)~=(state.quest.count>0) then return false end
    if state.one and state.all then
        state.one:SetText(one); state.all:SetText(all)
        state.one:SetTextColor(1, 1, mineIncomplete and 0 or 1)
        state.all:SetTextColor(1, 1, allIncomplete and 0 or 1)
        for i,label in ipairs(labels) do if state.owners[i].text then state.owners[i].text:SetText(label) end end
        if state.quest.text then
            state.quest.text:SetText(QuestText(needed,questIncomplete))
            state.quest.text:SetTextColor(1,1,questIncomplete and 0 or 1)
        end
        state.quest.count=needed
        if show and O.Call(tip.IsVisible, tip) == true then tip:Show() end
    end
    return true
end

local function Append(tip, bag, slot, insideProcessor)
    if updating or not O.db or not O.db.enabled or tip ~= GameTooltip or not Editable(tip) or
        not O.IsOwnedBag(bag) or not O.Integer(slot, 1, 1000) or not O.current then return end
    if not insideProcessor and O.Call(tip.IsShown, tip) ~= true then return end
    local id = C_Container and O.Call(C_Container.GetContainerItemID, bag, slot)
    if not O.Integer(id, 1) then return end
    updating = true
    if O.inventoryDirty then O.Scan() end
    if state and state.tip == tip and state.id == id then
        local current=UpdateRows(tip, not insideProcessor)
        updating = false
        if not current then
            if insideProcessor and C_Timer and type(C_Timer.After)=="function" then C_Timer.After(0.15,O.RefreshTooltip)
            else O.RefreshTooltip() end
        end
        return
    end
    local one, all, mineIncomplete, allIncomplete = Lines(id)
    if one then
        tip:AddLine(" ")
        tip:AddLine(one, 1, 1, mineIncomplete and 0 or 1)
        local first = tip:NumLines()
        tip:AddLine(all, 1, 1, allIncomplete and 0 or 1)
        local last = tip:NumLines()
        local quest=O.AddQuestNeedLine(tip,id)
        local owners=O.AddOwnershipLines(tip,id)
        local name = tip:GetName()
        state = {tip=tip, id=id, bag=bag, slot=slot,owners=owners,quest=quest,
            one=O.Text(name) and _G[name .. "TextLeft" .. first] or nil,
            all=O.Text(name) and _G[name .. "TextLeft" .. last] or nil}
        if not insideProcessor and O.Call(tip.IsVisible, tip) == true then tip:Show() end
    end
    updating = false
end

function O.RefreshTooltip()
    if updating or not state or not Editable(state.tip) or O.Call(state.tip.IsVisible, state.tip) ~= true then return end
    local id = C_Container and O.Call(C_Container.GetContainerItemID, state.bag, state.slot)
    if id ~= state.id then return end
    local labels=O.ItemOwnerLabels(state.id)
    local needed=O.NeededForQuests(state.id)
    if (#labels~=#state.owners or (needed>0)~=(state.quest.count>0)) and type(state.tip.SetBagItem)=="function" then
        local tip,bag,slot=state.tip,state.bag,state.slot
        tip:SetBagItem(bag,slot)
        return
    end
    updating = true
    UpdateRows(state.tip, true,labels)
    updating = false
end

function O.HookTooltip()
    local tip = GameTooltip
    if not Editable(tip) then return end
    if not hooked then
        hooked = true
        tip:HookScript("OnTooltipCleared", function() state = nil end)
        tip:HookScript("OnHide", function() state = nil end)
        if type(tip.SetBagItem) == "function" then
            hooksecurefunc(tip, "SetBagItem", function(self, bag, slot) Append(self, bag, slot, false) end)
        end
    end
    local itemType = Enum and Enum.TooltipDataType and Enum.TooltipDataType.Item
    if not processorHooked and TooltipDataProcessor and type(TooltipDataProcessor.AddTooltipPostCall) == "function" and O.Integer(itemType) then
        TooltipDataProcessor.AddTooltipPostCall(itemType, function(self)
            if self ~= tip or not Editable(self) or type(self.GetPrimaryTooltipInfo) ~= "function" then return end
            local info = O.Call(self.GetPrimaryTooltipInfo, self)
            if not O.Table(info) or O.Secret(info.getterName) or info.getterName ~= "GetBagItem" or not O.Table(info.getterArgs) then return end
            Append(self, info.getterArgs[1], info.getterArgs[2], true)
        end)
        processorHooked = true
    end
end

function O.HideOwnedRows()
    if not state then return end
    if Editable(state.tip) then
        if O.Call(state.tip.IsVisible,state.tip)==true and type(state.tip.SetBagItem)=="function" then
            state.tip:SetBagItem(state.bag,state.slot)
            return
        end
        if state.one then state.one:SetText("") end
        if state.all then state.all:SetText("") end
        for _,row in ipairs(state.owners) do if row.text then row.text:SetText("") end end
        if state.quest.text then state.quest.text:SetText("") end
        if state.quest.spacer then state.quest.spacer:SetText("") end
        if O.Call(state.tip.IsVisible, state.tip) == true then state.tip:Show() end
    end
end
