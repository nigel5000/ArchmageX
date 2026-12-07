local _, _AMX = ...; local P = _AMX and _AMX.Module and _AMX.Module("ForeverTalentPlanner") or _AMX
local Build={};Build.__index=Build
P.Build=Build
local function Copy(values)
    local result={}
    if P.Table(values) then
        for k,v in pairs(values) do
            if P.Number(k) and P.Number(v) then result[k]=math.floor(v) end
        end
    end
    return result
end
function Build:Rank(id,ranks)
    local n=self.tree.nodes[id]
    return n and math.min(n.max,((ranks or self.ranks)[id] or 0)+n.granted) or 0
end
function Build:Spent(ranks,group,currency,beforeY)
    local spent=0
    for _,id in ipairs(self.tree.order) do
        local n=self.tree.nodes[id]
        if (not group or n.group==group) and (not beforeY or n.y<beforeY) then
            local cost=currency and (n.costs[currency] or 0) or n.pointCost
            spent=spent+((ranks or self.ranks)[id] or 0)*cost
        end
    end
    return spent
end
function Build:EntryAt(node,rank,choices)
    if node.kind==P.Kind.selection then
        local selected=(choices or self.choices)[node.id]
        for _,entry in ipairs(node.entries) do if entry.id==selected then return entry,math.max(1,rank) end end
        return node.entries[1],math.max(1,rank)
    elseif node.kind==P.Kind.tiered and #node.entries>1 then
        local remaining=math.max(1,rank)
        for _,entry in ipairs(node.entries) do
            if remaining<=entry.max then return entry,remaining end
            remaining=remaining-entry.max
        end
        local entry=node.entries[#node.entries]
        return entry,entry.max
    end
    return node.entries[1],math.max(1,rank)
end
function Build:ConditionMet(c,node,ranks)
    if c.missing then return false,"Talent requirements are still loading." end
    if c.level and c.level>0 and self.level<c.level then
        return false,"Requires level "..c.level.."."
    end
    if c.spent and c.spent>0 then
        -- Camelot uses separate classic-style talent trees. Count points in
        -- earlier rows of THIS group, never this talent or another tree.
        local spent=self:Spent(ranks,node.group,c.currency,node.y)
        return spent>=c.spent,"Requires "..c.spent.." points in earlier rows of "..self.tree.groups[node.group].name.."."
    end
    if c.gate then
        if not P.Number(node.tierPoints) then return false,"Talent tier requirements are unavailable." end
        return self:TierRequirement(node,ranks)
    end
    if c.level and c.level>0 then return true end
    return c.always or c.met,"This talent has an unmet character requirement."
end
function Build:ConditionsMet(conditions,node,ranks,rank)
    local sufficient={};local allowed,hasRankLimit=0,false
    for _,c in ipairs(conditions) do
        if c.sufficient and self:ConditionMet(c,node,ranks) then sufficient[c.type]=true end
        if c.type==P.Condition.ranks and c.ranks then
            hasRankLimit=true
            if self:ConditionMet(c,node,ranks) then allowed=allowed+c.ranks end
        end
    end
    for _,c in ipairs(conditions) do
        if c.type==P.Condition.available or c.type==P.Condition.visible or c.type==P.Condition.ranks then
            if not sufficient[c.type] and not (c.type==P.Condition.ranks and c.ranks) then
                local ok,reason=self:ConditionMet(c,node,ranks)
                if not ok then return false,reason end
            end
        end
    end
    if hasRankLimit and rank>allowed then return false,"This rank requires a higher character level." end
    return true
end
function Build:Prerequisites(node,ranks)
    local hasSufficient,anySufficient=false,false
    for _,e in ipairs(node.incoming) do
        local parent=self.tree.nodes[e.from]
        local rank=self:Rank(e.from,ranks)
        if e.type==P.Edge.required or e.type==P.Edge.rank then
            local required=parent.firstRankActive and 1 or parent.max
            if rank<required then
                local entry=self:EntryAt(parent,1)
                return false,"Requires "..entry.name.." ("..required.."/"..parent.max..")."
            end
        elseif e.type==P.Edge.sufficient then
            hasSufficient=true
            if rank>0 then anySufficient=true end
        end
    end
    if hasSufficient and not anySufficient then return false,"Requires a connected preceding talent." end
    for id in pairs(node.exclusive) do
        if self:Rank(id,ranks)>0 then return false,"Cannot be combined with the linked alternative talent." end
    end
    return true
end
function Build:TierRequirement(node,ranks)
    local required=node.tierPoints or 0
    if required>0 and self:Spent(ranks,node.group,nil,node.y)<required then
        return false,"Requires "..required.." points in earlier rows of "..self.tree.groups[node.group].name.."."
    end
    return true
end
function Build:Requirements(node,ranks,choices,rank)
    local ok,reason=self:TierRequirement(node,ranks)
    if not ok then return false,reason end
    ok,reason=self:Prerequisites(node,ranks)
    if not ok then return false,reason end
    ok,reason=self:ConditionsMet(node.conditions,node,ranks,rank)
    if not ok then return false,reason end
    local entry=self:EntryAt(node,rank,choices)
    return self:ConditionsMet(entry.conditions,node,ranks,rank)
end
function Build:CanAdd(id,choice,ranks,choices)
    ranks=ranks or self.ranks;choices=choices or self.choices
    local node=self.tree.nodes[id]
    if not node then return false,"Talent not found." end
    local rank=self:Rank(id,ranks)
    if node.fixed then return false,"This talent is granted by the game." end
    if rank>=node.max then return false,"Maximum rank reached." end
    if self:Spent(ranks)+node.pointCost>self.budget then return false,"No talent points remaining." end
    for currency,cost in pairs(node.costs) do
        local c=self.tree.currencies[currency]
        local limit=self.maximum and c.maximum or c.current
        -- Forever uses one shared class-talent currency. A missing/partial
        -- sourced-maximum API must not keep max-level mode at today's budget.
        local onlyCurrency=next(self.tree.currencies,currency)==nil and next(self.tree.currencies)==currency
        if onlyCurrency then limit=self.budget end
        if P.Number(limit) and self:Spent(ranks,nil,currency)+cost>limit then
            return false,"No talent points remaining for this currency."
        end
    end
    if choice then
        choices=Copy(choices);choices[id]=choice
    end
    return self:Requirements(node,ranks,choices,rank+1)
end
function Build:Valid(ranks,choices)
    for _,id in ipairs(self.tree.order) do
        if (ranks[id] or 0)>0 then
            local n=self.tree.nodes[id]
            local ok,reason=self:Requirements(n,ranks,choices,self:Rank(id,ranks))
            if not ok then return false,reason end
        end
    end
    return self:Spent(ranks)<=self.budget
end
function Build:Add(id,choice)
    local ok,reason=self:CanAdd(id,choice)
    if not ok then return false,reason end
    if choice then self.choices[id]=choice end
    self.ranks[id]=(self.ranks[id] or 0)+1
    self:Save();return true
end
function Build:Refund(id)
    if not self.ranks[id] or self.ranks[id]<=0 then return false,"No planned points to refund." end
    local proposed=Copy(self.ranks);proposed[id]=proposed[id]-1
    local ok=self:Valid(proposed,self.choices)
    if not ok then return false,"Refund dependent or higher-row talents first." end
    self.ranks=proposed;self:Save();return true
end
function Build:Reset()
    self.ranks={};self.choices={};self:Save()
end
function Build:ResetTree(groupID)
    local group=self.tree.groups[groupID]
    if not group then return false,"Talent tree not found." end
    local ranks,choices=Copy(self.ranks),Copy(self.choices)
    for _,id in ipairs(group.nodes) do ranks[id]=nil;choices[id]=nil end
    -- Clear the entire branch together, including its dependent talents.
    -- Other branches must remain valid without changing their saved ranks.
    if not self:Valid(ranks,choices) then
        return false,"Refund talents in other trees that depend on this tree first."
    end
    self.ranks=ranks;self.choices=choices;self:Save();return true
end
function Build:Restore(state)
    local desired=Copy(P.Table(state) and state.ranks)
    self.choices=Copy(P.Table(state) and state.choices)
    self.ranks={}
    -- Replay a saved/current build through the same rules as clicks. This
    -- removes obsolete ranks after client updates without retaining an invalid
    -- build, and keeps both mode budgets valid through level changes.
    local changed=true
    while changed do
        changed=false
        for _,id in ipairs(self.tree.order) do
            local n=self.tree.nodes[id]
            local wanted=math.min(n.max-n.granted,math.max(0,desired[id] or 0))
            if (self.ranks[id] or 0)<wanted and self:CanAdd(id,self.choices[id]) then
                self.ranks[id]=(self.ranks[id] or 0)+1;changed=true
            end
        end
    end
end
function Build:Save()
    self.bucket[self.mode]={ranks=Copy(self.ranks),choices=Copy(self.choices),signature=self.tree.signature}
end
function P.NewBuild(tree,maximum,seed)
    if not P.db then P.LoadSettings() end
    local key=tostring(tree.id)
    if not P.Table(P.db.drafts[key]) then P.db.drafts[key]={} end
    local b=setmetatable({tree=tree,maximum=maximum,level=maximum and P.LevelCap() or P.Level(),
        budget=P.Budget(tree,maximum),mode=maximum and "maximum" or "current",bucket=P.db.drafts[key]},Build)
    local state=b.bucket[b.mode]
    if not P.Table(state) then state=seed or {ranks=tree.current,choices=tree.choices} end
    b:Restore(state);b:Save();return b
end
