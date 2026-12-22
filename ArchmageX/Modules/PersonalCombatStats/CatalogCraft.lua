local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("PersonalCombatStats") or _AMX
local sent,current,materials,lastCounts={},nil,{},{}
local function Valid(value) return PCS.Number(value) and value>=0 end
local function At() return PCS.Read(GetTime) or 0 end
local function Count(id) return PCS.Read(C_Item and C_Item.GetItemCount or GetItemCount,id) end
local function NewRecipe(spell)
    if not C_TradeSkillUI or type(C_TradeSkillUI.GetRecipeInfo)~="function" then return end
    local info=PCS.Read(C_TradeSkillUI.GetRecipeInfo,spell)
    if not PCS.CatalogPublicTable(info) then return end
    local schematic=PCS.Read(C_TradeSkillUI.GetRecipeSchematic,spell,false)
    if not PCS.CatalogPublicTable(schematic) then return end
    local recipe={spell=spell,output=PCS.Number(schematic.outputItemID) and schematic.outputItemID or nil,reagents={},context=PCS.HistoryContext(),at=At(),native=0,chat=0,credited=0}
    if PCS.CatalogPublicTable(schematic.reagentSlotSchematics) then
        for _,slot in ipairs(schematic.reagentSlotSchematics) do
            if PCS.CatalogPublicTable(slot) and PCS.CatalogPublicTable(slot.reagents) and #slot.reagents==1 and Valid(slot.quantityRequired) then
                local reagent=slot.reagents[1]
                if PCS.CatalogPublicTable(reagent) and PCS.Number(reagent.itemID) then
                    recipe.reagents[reagent.itemID]=(recipe.reagents[reagent.itemID] or 0)+slot.quantityRequired
                    local value=Count(reagent.itemID)
                    if Valid(value) then lastCounts[reagent.itemID]=value end
                end
            end
        end
    end
    return recipe
end
local function Credit(recipe,count,source)
    recipe[source]=recipe[source]+count
    local desired=math.max(recipe.native,recipe.chat)
    if desired>recipe.credited then
        PCS.ArchiveEvent("craft",recipe.context,recipe.spell,recipe.output,desired-recipe.credited,source)
        PCS.CatalogEnable("crafting");PCS.CatalogAdd("itemsCrafted",desired-recipe.credited,nil,recipe.context)
        recipe.credited=desired
    end
    if not recipe.materialsReady then
        recipe.materialsReady=true
        for id,quantity in pairs(recipe.reagents or {}) do
            materials[#materials+1]={id=id,remaining=quantity,at=At(),context=recipe.context}
        end
    end
end
function PCS.CatalogCraftEvent(event,unit,...)
    local args={...}
    if event=="UNIT_SPELLCAST_SENT" and PCS.Public(unit) and unit=="player" then
        local cast,spell=args[2],args[3]
        if PCS.CatalogText(cast) and PCS.Number(spell) then sent[cast]=NewRecipe(spell) end
    elseif event=="TRADE_SKILL_ITEM_CRAFTED_RESULT" and PCS.CatalogPublicTable(unit) then
        local data=unit
        if PCS.Number(data.itemID) and Valid(data.quantity) and data.quantity>0 then
            if current and At()-(current.successAt or current.at)<=2 and (not current.output or current.output==data.itemID) then
                local guid=PCS.CatalogText(data.itemGUID)
                if guid then
                    local token=guid..":"..data.quantity..":"..(PCS.Number(data.operationID) and data.operationID or 0)..":"..(PCS.Public(data.bonusCraft) and data.bonusCraft==true and "bonus" or "normal")
                    current.seenResults=current.seenResults or {}
                    if current.seenResults[token] then return end
                    current.seenResults[token]=true
                end
                Credit(current,data.quantity,"native")
            else
                PCS.CatalogEnable("crafting");PCS.CatalogAdd("itemsCrafted",data.quantity)
                PCS.ArchiveEvent("craft",nil,nil,data.itemID,data.quantity,"native")
                PCS.CatalogFlag("craftingMaterials","Some confirmed crafts lacked a readable recipe/material match; those ingredient costs were not guessed.")
            end
        end
    end
end
function PCS.CatalogCraftSucceeded(spell,cast)
    local recipe=PCS.CatalogText(cast) and sent[cast] or nil
    if PCS.CatalogText(cast) then sent[cast]=nil end
    recipe=recipe or NewRecipe(spell)
    if recipe then recipe.successAt=At();recipe.context=PCS.HistoryContext();current=recipe end
end
function PCS.CatalogCreatedItem(item,count)
    if current and current.output==item and At()-(current.successAt or current.at)<=2 then Credit(current,count,"chat");return true end
end
function PCS.CatalogCraftTick()
    if #materials==0 and next(sent)==nil then return end
    for id,previous in pairs(lastCounts) do
        local value=Count(id)
        if Valid(value) then
            local loss=math.max(0,previous-value)
            for _,entry in ipairs(materials) do
                if entry.id==id and loss>0 and entry.remaining>0 and At()-entry.at<=2 then
                    local used=math.min(loss,entry.remaining);loss=loss-used;entry.remaining=entry.remaining-used
                    PCS.ArchiveEvent("craft_material",entry.context,id,used)
                    local name=PCS.Read(C_Item and C_Item.GetItemNameByID,id)
                    name=PCS.CatalogText(name) or "Item "..id
                    PCS.CatalogEach(function(data)
                        data.enabled.craftingMaterials=true;PCS.CatalogMap(data,"materials",name.." ["..id.."]","items",used)
                    end,entry.context)
                end
            end
            lastCounts[id]=value
        end
    end
    for i=#materials,1,-1 do
        if materials[i].remaining<=0 or At()-materials[i].at>2 then table.remove(materials,i) end
    end
    for id,recipe in pairs(sent) do if At()-recipe.at>60 then sent[id]=nil end end
end
function PCS.InitializeCatalogCraft(frame)
    pcall(frame.RegisterUnitEvent,frame,"UNIT_SPELLCAST_SENT","player")
    pcall(frame.RegisterEvent,frame,"TRADE_SKILL_ITEM_CRAFTED_RESULT")
end
