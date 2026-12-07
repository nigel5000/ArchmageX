local _, _AMX = ...; local P = _AMX and _AMX.Module and _AMX.Module("ForeverTalentPlanner") or _AMX
local function API(key,...)
    return P.Read(C_Traits and C_Traits[key],...)
end
local function Integer(v,fallback)
    return P.Number(v) and math.max(0,math.floor(v)) or fallback
end
local function IDs(values)
    local result={}
    if P.Table(values) then
        for _,v in ipairs(values) do if P.Number(v) and v>0 then result[#result+1]=v end end
    end
    return result
end
local function EnumValue(category,key,fallback)
    local values=Enum and Enum[category]
    return values and P.Number(values[key]) and values[key] or fallback
end
P.Kind={single=EnumValue("TraitNodeType","Single",0),tiered=EnumValue("TraitNodeType","Tiered",1),
    selection=EnumValue("TraitNodeType","Selection",2)}
P.Condition={available=0,visible=1,granted=2,increased=3,display=4,ranks=5}
P.Edge={visual=0,rank=1,sufficient=2,required=3,exclusive=4}

function P.CurrentConfig()
    local id=P.Read(C_ClassTalents and C_ClassTalents.GetActiveConfigID)
    if P.Number(id) and id>0 then return id end
    local group=P.Read(C_SpecializationInfo and C_SpecializationInfo.GetActiveSpecGroup)
    if not P.Number(group) then group=1 end
    id=P.Read(C_SpecializationInfo and C_SpecializationInfo.GetCombatConfigIDForSpecGroup,group)
    if P.Number(id) and id>0 then return id end
end
local function Condition(config,id)
    local info=API("GetConditionInfo",config,id)
    if not P.Table(info) then return {id=id,missing=true,type=0} end
    return {id=id,type=Integer(info.type,0),always=P.Bool(info.isAlwaysMet),met=P.Bool(info.isMet),
        gate=P.Bool(info.isGate),sufficient=P.Bool(info.isSufficient),
        level=Integer(info.playerLevel),spent=Integer(info.spentAmountRequired),
        currency=Integer(info.traitCurrencyID),ranks=Integer(info.ranksGranted)}
end
local function Conditions(config,values)
    local result={}
    for _,id in ipairs(IDs(values)) do result[#result+1]=Condition(config,id) end
    return result
end
local function Entry(config,id)
    local info=API("GetEntryInfo",config,id)
    if not P.Table(info) or not P.Number(info.definitionID) then return end
    local def=API("GetDefinitionInfo",info.definitionID)
    if not P.Table(def) then return end
    local spell=P.Number(def.spellID) and def.spellID or nil
    local name=P.String(def.overrideName) and def.overrideName~="" and def.overrideName or nil
    if not name and spell then name=P.Read(C_Spell and C_Spell.GetSpellName,spell) end
    local icon=P.Number(def.overrideIcon) and def.overrideIcon or nil
    if not icon and spell then icon=P.Read(C_Spell and C_Spell.GetSpellTexture,spell) end
    if spell and (not P.String(name) or not P.Number(icon)) then
        P.Read(C_Spell and C_Spell.RequestLoadSpellData,spell)
    end
    return {id=id,spell=spell,name=P.String(name) and name or "Talent "..id,
        icon=P.Number(icon) and icon or "Interface\\Icons\\INV_Misc_QuestionMark",
        max=math.max(1,Integer(info.maxRanks,1)),conditions=Conditions(config,info.conditionIDs)}
end

-- A live config can report a gate as already met. Preserve the actual
-- tier thresholds independently of the player's purchased talents.
local function AssignTierRequirements(tree)
    local info=API("GetTreeInfo",tree.config,tree.id)
    local gates={}
    if P.Table(info) and P.Table(info.gates) then
        for _,gate in ipairs(info.gates) do
            local anchor=P.Table(gate) and P.Number(gate.topLeftNodeID) and tree.nodes[gate.topLeftNodeID]
            if anchor and P.Number(gate.conditionID) then
                local condition=Condition(tree.config,gate.conditionID)
                if P.Number(condition.spent) and condition.spent>0 then
                    local rows=gates[anchor.group] or {};gates[anchor.group]=rows
                    rows[anchor.y]=math.max(rows[anchor.y] or 0,condition.spent)
                end
            end
        end
    end
    for _,groupID in ipairs(tree.groupOrder) do
        if groupID~=0 then
            local rows,seen={},{}
            local group=tree.groups[groupID]
            for _,id in ipairs(group.nodes) do
                local y=tree.nodes[id].y
                if not seen[y] then rows[#rows+1]=y;seen[y]=true end
            end
            table.sort(rows)
            local required,byY=0,{}
            for i,y in ipairs(rows) do
                local explicit=gates[groupID] and gates[groupID][y]
                required=math.max(required,explicit or (i-1)*5)
                byY[y]=required
            end
            for _,id in ipairs(group.nodes) do local node=tree.nodes[id];node.tierPoints=byY[node.y] end
        end
    end
end

function P.ReadTree()
    if not C_Traits then return nil,"The client talent API is not available." end
    local config=P.CurrentConfig()
    local info=config and API("GetConfigInfo",config)
    if not P.Table(info) then return nil,"Open your Talents once to load your class tree. Talents unlock at level 10." end
    local treeID=IDs(info.treeIDs)[1]
    local nodeIDs=treeID and API("GetTreeNodes",treeID)
    if not P.Table(nodeIDs) or #nodeIDs==0 then return nil,"Waiting for your talent tree to load. Try again in a moment." end
    local tree={config=config,id=treeID,nodes={},order={},groups={},groupOrder={},currencies={},current={},choices={}}
    local displays=API("GetGroupDisplayInfoByTreeID",treeID)
    if P.Table(displays) then
        for _,d in ipairs(displays) do
            if P.Table(d) and P.Number(d.groupID) then
                tree.groups[d.groupID]={id=d.groupID,name=P.String(d.displayName) and d.displayName or "Talents",
                    order=Integer(d.orderIndex,#tree.groupOrder+1),icon=P.Number(d.icon) and d.icon or nil,nodes={}}
                tree.groupOrder[#tree.groupOrder+1]=d.groupID
            end
        end
    end
    table.sort(tree.groupOrder,function(a,b)
        if tree.groups[a].order==tree.groups[b].order then return a<b end
        return tree.groups[a].order<tree.groups[b].order
    end)
    local currencies=API("GetTreeCurrencyInfo",config,treeID,true)
    if P.Table(currencies) then
        for _,c in ipairs(currencies) do
            if P.Table(c) and P.Number(c.traitCurrencyID) then
                local _,kind=API("GetTraitCurrencyInfo",c.traitCurrencyID)
                if not P.Number(kind) or kind==2 or kind==3 then
                    local quantity,spent=Integer(c.quantity,0),Integer(c.spent,0)
                    local maximum=API("GetMaxAvailableTraitCurrency",c.traitCurrencyID,false)
                    tree.currencies[c.traitCurrencyID]={current=math.min(P.POINT_CAP,quantity+spent),
                        maximum=P.Number(maximum) and maximum>0 and math.min(P.POINT_CAP,math.floor(maximum)) or nil}
                end
            end
        end
    end
    for _,id in ipairs(IDs(nodeIDs)) do
        local n=API("GetNodeInfo",config,id)
        if not P.Table(n) or not P.Number(n.posX) or not P.Number(n.posY) then
            return nil,"Some talent data is still loading. Try again in a moment."
        end
        if not P.Table(n.entryIDs) or not P.Table(n.conditionIDs) or not P.Table(n.groupIDs) or
            not P.Table(n.visibleEdges) or not P.Number(n.maxRanks) or not P.Number(n.flags) then
            return nil,"Some talent data is unavailable. Reopen the calculator when it finishes loading."
        end
        local entries={}
        for _,entryID in ipairs(IDs(n.entryIDs)) do
            local entry=Entry(config,entryID)
            if not entry then return nil,"Some talent entries are still loading. Try again in a moment." end
            entries[#entries+1]=entry
        end
        local max=Integer(n.maxRanks,0)
        if #entries>0 and max>0 then
            local groupIDs=IDs(n.groupIDs);local group
            for _,g in ipairs(groupIDs) do if tree.groups[g] then group=g;break end end
            if not group then
                group=0
                if not tree.groups[group] then
                    tree.groups[group]={id=group,name="Talents",order=999,nodes={}}
                    tree.groupOrder[#tree.groupOrder+1]=group
                end
            end
            local current=Integer(n.currentRank,Integer(n.activeRank,0))
            local purchased=Integer(n.ranksPurchased,current)
            local granted=math.max(0,current-purchased-Integer(n.ranksIncreased,0))
            local node={id=id,x=n.posX,y=n.posY,max=max,granted=granted,fixed=P.Flag(n.flags,2),
                firstRankActive=P.Flag(n.flags,16),kind=Integer(n.type,0),entries=entries,group=group,groups=groupIDs,
                conditions=Conditions(config,n.conditionIDs),incoming={},outgoing={},exclusive={},costs={}}
            for _,c in ipairs(node.conditions) do
                if c.missing then return nil,"Talent requirements are still loading. Your saved drafts have been kept." end
            end
            for _,entry in ipairs(entries) do
                for _,c in ipairs(entry.conditions) do
                    if c.missing then return nil,"Talent requirements are still loading. Your saved drafts have been kept." end
                end
            end
            local costs=API("GetNodeCost",config,id)
            if P.Table(costs) then
                for _,c in ipairs(costs) do
                    if P.Table(c) and P.Number(c.ID) and tree.currencies[c.ID] and P.Number(c.amount) and c.amount>0 then
                        node.costs[c.ID]=c.amount
                    end
                end
            end
            if next(node.costs)==nil and not node.fixed then
                local currency=next(tree.currencies)
                if currency then node.costs[currency]=1 end
            end
            node.pointCost=0
            for _,amount in pairs(node.costs) do node.pointCost=node.pointCost+amount end
            if node.pointCost==0 and not node.fixed then node.pointCost=1 end
            tree.nodes[id]=node;tree.order[#tree.order+1]=id
            tree.groups[group].nodes[#tree.groups[group].nodes+1]=id
            tree.current[id]=math.min(max,math.max(0,purchased))
            if P.Table(n.activeEntry) and P.Number(n.activeEntry.entryID) then tree.choices[id]=n.activeEntry.entryID end
            node.rawEdges=P.Table(n.visibleEdges) and n.visibleEdges or {}
        end
    end
    if #tree.order==0 then return nil,"The client did not provide any class talents yet." end
    table.sort(tree.order,function(a,b)
        local x,y=tree.nodes[a],tree.nodes[b]
        if x.y~=y.y then return x.y<y.y end
        if x.x~=y.x then return x.x<y.x end
        return a<b
    end)
    AssignTierRequirements(tree)
    local signature={tostring(tree.id)}
    for _,id in ipairs(tree.order) do
        local n=tree.nodes[id]
        signature[#signature+1]=id..":"..n.max
        for _,entry in ipairs(n.entries) do signature[#signature+1]=tostring(entry.id) end
        for _,e in ipairs(n.rawEdges) do
            if P.Table(e) and P.Number(e.targetNode) and P.Number(e.type) and tree.nodes[e.targetNode] then
                local edge={from=id,to=e.targetNode,type=e.type}
                n.outgoing[#n.outgoing+1]=edge
                tree.nodes[e.targetNode].incoming[#tree.nodes[e.targetNode].incoming+1]=edge
                if e.type==P.Edge.exclusive then
                    n.exclusive[e.targetNode]=true;tree.nodes[e.targetNode].exclusive[id]=true
                end
            end
        end
        n.rawEdges=nil
    end
    tree.signature=table.concat(signature,";")
    for i=#tree.groupOrder,1,-1 do
        if #tree.groups[tree.groupOrder[i]].nodes==0 then table.remove(tree.groupOrder,i) end
    end
    return tree
end
function P.Level()
    local level=P.Read(UnitLevel,"player")
    return P.Number(level) and math.max(1,math.floor(level)) or 1
end
function P.LevelCap()
    -- Interface 16001 is Forever, whose class talent budget ends at level 60.
    -- Retail expansion globals can report a different game's cap on this client.
    return 60
end
function P.Budget(tree,maxLevel)
    -- Talented advances point availability; it does not raise the final cap.
    -- The client's sourced-currency maximum can include those advances again.
    if maxLevel then return P.POINT_CAP end
    local fallback=math.max(0,math.min(P.Level(),P.LevelCap())-9)
    local value=0
    for _,c in pairs(tree.currencies) do value=value+(c.current or 0) end
    -- Never mistake the currently unspent amount for the full level budget.
    return math.min(P.POINT_CAP,math.max(fallback,value))
end
