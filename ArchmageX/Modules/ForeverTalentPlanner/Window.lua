local _, _AMX = ...; local P = _AMX and _AMX.Module and _AMX.Module("ForeverTalentPlanner") or _AMX
local buttonSize=42
local function ClearGraph()
    for _,b in pairs(P.buttons or {}) do b:Hide() end
    for _,g in ipairs(P.groupFrames or {}) do g:Hide() end
    for _,line in ipairs(P.lines or {}) do line:Hide() end
    if P.choicesFrame then P.choicesFrame:Hide() end
    P.hover=nil
end
local function Description(tooltip,entry,rank)
    if P.Call(tooltip,"AppendInfo","GetTraitEntry",entry.id,rank) then return end
    local text=P.Read(C_Traits and C_Traits.GetTraitDescription,entry.id,rank)
    if not P.String(text) and entry.spell then text=P.Read(C_Spell and C_Spell.GetSpellDescription,entry.spell) end
    if P.String(text) then tooltip:AddLine(text,.95,.95,.95,true) end
end
function P.Tooltip(button,entryOverride)
    if not GameTooltip or not P.build or not button.node then return end
    local n,build=button.node,P.build
    local rank=build:Rank(n.id)
    local entry,entryRank=build:EntryAt(n,math.max(1,rank))
    if entryOverride then entry=entryOverride;entryRank=1 end
    GameTooltip:SetOwner(button,"ANCHOR_RIGHT");GameTooltip:ClearLines()
    GameTooltip:AddLine(entry.name,1,.82,.25)
    GameTooltip:AddLine("Planned Rank "..rank.." / "..n.max,.9,.9,.9)
    Description(GameTooltip,entry,entryRank)
    if rank>0 and rank<n.max and not entryOverride then
        local nextEntry,nextRank=build:EntryAt(n,rank+1)
        GameTooltip:AddLine(" ");GameTooltip:AddLine("Next Rank",.35,1,.45)
        Description(GameTooltip,nextEntry,nextRank)
    end
    local canAdd,reason=build:CanAdd(n.id,entryOverride and entryOverride.id)
    GameTooltip:AddLine(" ")
    if canAdd then GameTooltip:AddLine("Left-click: add a point",.35,1,.45)
    else GameTooltip:AddLine(reason or "Unavailable",1,.4,.35,true) end
    if (build.ranks[n.id] or 0)>0 then GameTooltip:AddLine("Right-click: refund a point",.72,.75,.8) end
    GameTooltip:Show();P.hover=button
end
local function OnLeave(button)
    if P.hover==button then
        P.hover=nil
        if GameTooltip then GameTooltip:Hide() end
    end
end
function P.Message(text,errorColor)
    if not P.window then return end
    P.window.message:SetText(text or "")
    P.window.message:SetTextColor(errorColor and 1 or .72,errorColor and .42 or .76,errorColor and .35 or .8)
end
function P.Choose(button)
    if not P.build then return end
    local popup=P.choicesFrame
    if not popup then
        popup=CreateFrame("Frame",nil,P.window);P.choicesFrame=popup
        popup:SetFrameLevel(P.window:GetFrameLevel()+30);P.Panel(popup,nil,nil,nil,1,{crown=true})
        popup:EnableMouse(true);popup.buttons={}
    end
    for _,b in ipairs(popup.buttons) do b:Hide() end
    local n=button.node
    popup:ClearAllPoints();popup:SetPoint("TOP",button,"BOTTOM",0,-16)
    popup:SetSize(230,#n.entries*34+12)
    for i,entry in ipairs(n.entries) do
        local b=popup.buttons[i]
        if not b then
            b=P.Button(popup,"",216,function(self)
                local ok,reason=P.build:Add(self.node.id,self.entry.id)
                popup:Hide();P.RefreshDisplay();P.Message(ok and "Planned choice added." or reason,not ok)
            end)
            b:SetHeight(30);popup.buttons[i]=b
            b.label:ClearAllPoints();b.label:SetPoint("LEFT",34,0);b.label:SetWidth(176)
            b.icon=b:CreateTexture(nil,"ARTWORK");b.icon:SetPoint("LEFT",4,0);b.icon:SetSize(24,24)
            b:SetScript("OnEnter",function(self) P.Tooltip(self,self.entry) end)
            b:SetScript("OnLeave",OnLeave)
        end
        b.node=n;b.entry=entry;b.label:SetText(entry.name);b.icon:SetTexture(entry.icon)
        b:ClearAllPoints();b:SetPoint("TOPLEFT",7,-6-(i-1)*34);b:Show()
    end
    popup:Show()
end
local function NodeButton(id)
    local b=P.buttons[id]
    if b then return b end
    b=CreateFrame("Button",nil,P.graph);P.buttons[id]=b;b:SetSize(buttonSize,buttonSize)
    P.Panel(b,0,0,0,1)
    b.icon=b:CreateTexture(nil,"ARTWORK");b.icon:SetPoint("TOPLEFT",2,-2);b.icon:SetPoint("BOTTOMRIGHT",-2,2)
    b.icon:SetTexCoord(.08,.92,.08,.92)
    b.badge=CreateFrame("Frame",nil,b);b.badge:SetSize(38,17);b.badge:SetPoint("BOTTOMRIGHT",3,-10)
    P.Panel(b.badge,.02,.02,.02,.97)
    b.rank=P.Font(b.badge,11);b.rank:SetAllPoints();b.rank:SetJustifyH("CENTER")
    b:SetHighlightTexture("Interface\\Buttons\\WHITE8X8")
    b:GetHighlightTexture():SetVertexColor(1,.85,.5,.16)
    b:RegisterForClicks("LeftButtonUp","RightButtonUp")
    b:SetScript("OnEnter",function(self) P.Tooltip(self) end);b:SetScript("OnLeave",OnLeave)
    b:SetScript("OnClick",function(self,mouse)
        if not P.build then return end
        if P.choicesFrame then P.choicesFrame:Hide() end
        if mouse=="LeftButton" and self.node.kind==P.Kind.selection and (P.build.ranks[self.node.id] or 0)==0 then
            P.Choose(self);return
        end
        local ok,reason
        if mouse=="RightButton" then ok,reason=P.build:Refund(self.node.id)
        else ok,reason=P.build:Add(self.node.id) end
        P.RefreshDisplay();P.Message(ok and "" or reason,not ok)
        if P.hover==self then P.Tooltip(self) end
    end)
    return b
end
-- Client coordinates are logical talent positions, not UI pixel positions.
-- A new talent can be placed far outside the regular grid. Compact the
-- occupied rows/columns without changing the raw coordinates used by gates.
local function Grid(tree,group)
    local xs,ys,cells={},{},{}
    for _,id in ipairs(group.nodes) do
        local n=tree.nodes[id]
        if not cells[n.x] then cells[n.x]={};xs[#xs+1]=n.x end
        if not ys[n.y] then ys[n.y]=true end
        local cell=cells[n.x][n.y] or {};cells[n.x][n.y]=cell
        cell[#cell+1]=id
    end
    local rows={}
    for y in pairs(ys) do rows[#rows+1]=y end
    table.sort(xs);table.sort(rows)
    local positions,columns={},0
    for _,x in ipairs(xs) do
        local slots=1
        for row,y in ipairs(rows) do
            local cell=cells[x][y]
            if cell then
                table.sort(cell)
                slots=math.max(slots,#cell)
                for i,id in ipairs(cell) do
                    positions[id]={column=columns+i,row=row}
                end
            end
        end
        columns=columns+slots
    end
    return {positions=positions,columns=columns,rows=#rows}
end
function P.LayoutGraph()
    ClearGraph()
    if not P.tree or not P.build then return end
    local tree=P.tree
    local width,height=P.graph:GetWidth(),P.graph:GetHeight()
    if not P.Number(width) or not P.Number(height) or width<=0 or height<=0 then return end
    local columns=#tree.groupOrder
    if columns==0 then return end
    local columnWidth=width/columns
    local treeHeight=height-36
    if columnWidth<=24 or treeHeight<=62 then return end
    local grids,maxColumns,maxRows={},1,1
    for _,id in ipairs(tree.groupOrder) do
        local grid=Grid(tree,tree.groups[id]);grids[id]=grid
        maxColumns=math.max(maxColumns,grid.columns)
        maxRows=math.max(maxRows,grid.rows)
    end
    -- Independent horizontal and vertical spacing, in graph-local UI units.
    -- Fit the buttons and their rank badges inside each cell, including at
    -- smaller window sizes. Keep the usual icon size whenever room permits.
    local stepX=math.min(90,(columnWidth-24)/maxColumns)
    local stepY=math.min(76,(treeHeight-62)/maxRows)
    local size=math.min(buttonSize,stepX*.76,stepY*.67)
    local ratio=size/buttonSize
    for i,id in ipairs(tree.groupOrder) do
        local group=P.groupFrames[i]
        if not group then
            local C=P.UI.C
            group=CreateFrame("Frame",nil,P.graph);P.Panel(group,C.card[1],C.card[2],C.card[3],1);P.groupFrames[i]=group
            local bar=P.UI.Fill(group,"ARTWORK",C.accentDim);bar:SetPoint("TOPLEFT",1,-1);bar:SetPoint("TOPRIGHT",-1,-1);bar:SetHeight(2)
            P.UI.OnTheme(function() bar:SetColorTexture(unpack(C.accentDim)) end)
            group.title=P.Font(group,15,C.text);group.title:SetPoint("TOP",0,-13)
            group.title:SetJustifyH("CENTER")
            group.countText=P.Font(group,11,C.muted);group.countText:SetPoint("TOP",0,-36)
            group.icon=group:CreateTexture(nil,"ARTWORK");group.icon:SetPoint("TOPLEFT",12,-12);group.icon:SetSize(28,28)
            group.icon:SetTexCoord(0.08,0.92,0.08,0.92)
            group.resetButton=P.Button(group,"Reset Tree",116,function(self)
                if not P.build then return end
                local ok,reason=P.build:ResetTree(self.groupID)
                if P.choicesFrame then P.choicesFrame:Hide() end
                if P.hover and GameTooltip then GameTooltip:Hide() end
                P.hover=nil
                P.RefreshDisplay()
                P.Message(ok and (P.tree.groups[self.groupID].name.." draft cleared.") or reason,not ok)
            end)
            group.resetButton:SetPoint("TOP",group,"BOTTOM",0,-8)
        end
        group.groupID=id;group:ClearAllPoints();group:SetPoint("TOPLEFT",(i-1)*columnWidth+4,0)
        group:SetSize(columnWidth-8,treeHeight);group.title:SetWidth(math.max(1,columnWidth-92))
        group.resetButton:SetWidth(math.min(116,columnWidth-12))
        group.resetButton.groupID=id
        group.title:SetText(tree.groups[id].name)
        if tree.groups[id].icon then group.icon:SetTexture(tree.groups[id].icon);group.icon:Show() else group.icon:Hide() end
        group:Show()
        local grid=grids[id]
        for _,nodeID in ipairs(tree.groups[id].nodes) do
            local node=tree.nodes[nodeID]
            local button=NodeButton(nodeID);button.node=node
            local pos=grid.positions[nodeID]
            button:SetSize(size,size)
            button.icon:ClearAllPoints()
            button.icon:SetPoint("TOPLEFT",2*ratio,-2*ratio)
            button.icon:SetPoint("BOTTOMRIGHT",-2*ratio,2*ratio)
            button.badge:SetSize(38*ratio,17*ratio)
            button.badge:ClearAllPoints()
            button.badge:SetPoint("BOTTOMRIGHT",3*ratio,-10*ratio)
            button.rank:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF",math.max(1,11*ratio),"")
            button:ClearAllPoints()
            button:SetPoint("CENTER",P.graph,"TOPLEFT",
                (i-.5)*columnWidth+(pos.column-(grid.columns+1)/2)*stepX,
                -60-(pos.row-.5)*stepY)
            button:SetFrameLevel(P.graph:GetFrameLevel()+5)
            button.badge:SetFrameLevel(button:GetFrameLevel()+1);button:Show()
        end
    end
    local index=0
    for _,id in ipairs(tree.order) do
        for _,edge in ipairs(tree.nodes[id].outgoing) do
            if edge.type~=P.Edge.visual then
                index=index+1
                local line=P.lines[index]
                if not line then line=P.edgesLayer:CreateLine(nil,"ARTWORK");line:SetThickness(2);P.lines[index]=line end
                line.edge=edge
                line:SetStartPoint("CENTER",P.buttons[edge.from]);line:SetEndPoint("CENTER",P.buttons[edge.to]);line:Show()
            end
        end
    end
    P.RefreshDisplay()
end
function P.RefreshDisplay()
    if not P.window then return end
    local isMax=P.db and P.db.maxLevel==true
    if P.window.currentLevelBtn and P.window.currentLevelBtn.SetUIStyle then
        P.window.currentLevelBtn:SetUIStyle(isMax and "default" or "accent")
    end
    if P.window.maxLevelBtn and P.window.maxLevelBtn.SetUIStyle then
        P.window.maxLevelBtn:SetUIStyle(isMax and "accent" or "default")
    end
    local build=P.build
    P.window.empty:SetShown(not build)
    if not build then
        P.window.empty:SetText(P.dataError or "Open the calculator to load your talent tree.")
        P.window.summary:SetText("")
        if P.RefreshSavedList then P.RefreshSavedList() end
        return
    end
    local spent=build:Spent()
    P.window.summary:SetText("Level "..build.level.."    "..spent.." / "..build.budget.." Points    "..(build.budget-spent).." Remaining")
    for _,id in ipairs(build.tree.order) do
        local b=P.buttons[id]
        if b then
            local n=build.tree.nodes[id];local rank=build:Rank(id)
            local entry=build:EntryAt(n,math.max(1,rank))
            b.icon:SetTexture(entry.icon)
            local canAdd=build:CanAdd(id)
            b.icon:SetDesaturated(rank==0);b.icon:SetAlpha(rank==0 and (canAdd and .6 or .4) or 1)
            b:GetHighlightTexture():SetVertexColor(1,1,1,rank==0 and .08 or .14)
            local color=rank>=n.max and {1,.82,.25} or rank>0 and {.35,1,.45} or canAdd and {.5,.85,.52} or {.48,.49,.5}
            b.rank:SetText(rank.."/"..n.max);b.rank:SetTextColor(unpack(color))
            for _,border in ipairs(b.borders) do border:SetColorTexture(color[1],color[2],color[3],1) end
        end
    end
    for _,g in ipairs(P.groupFrames) do
        if g:IsShown() and g.groupID then g.countText:SetText(build:Spent(nil,g.groupID).." Points") end
    end
    for _,line in ipairs(P.lines) do
        local e=line.edge
        if e then
            local active=build:Rank(e.from)>0 and build:Rank(e.to)>0
            if e.type==P.Edge.exclusive then line:SetColorTexture(.65,.2,.15,.8)
            elseif active then line:SetColorTexture(.85,.68,.28,1)
            else line:SetColorTexture(.3,.29,.26,.9) end
        end
    end
    if P.RefreshSavedList then P.RefreshSavedList() end
end
function P.RefreshData()
    local tree,errorText=P.ReadTree()
    P.dataError=errorText
    if not tree then P.tree=nil;P.build=nil;ClearGraph();P.RefreshDisplay();return false end
    P.tree=tree;P.build=P.NewBuild(tree,P.db.maxLevel)
    P.LayoutGraph();P.Message("");return true
end
function P.SetMaximum(value)
    if not P.db then P.LoadSettings() end
    P.selectedSaveID=nil
    P.db.maxLevel=value==true
    if P.build then
        local seed={ranks=P.build.ranks,choices=P.build.choices}
        P.build=P.NewBuild(P.tree,P.db.maxLevel,seed)
        P.RefreshDisplay();P.Message("")
        if P.choicesFrame then P.choicesFrame:Hide() end
    else P.RefreshData() end
end
local function ButtonVisible()
    return not P.db or P.db.showButton~=false
end
function P.SetVisible(shown)
    if not P.db then P.LoadSettings() end
    P.db.showButton=shown==true
    if P.switch then
        local inspecting=P.host and P.Bool(P.Read(P.host.IsInspecting,P.host))
        P.switch:SetShown(P.db.showButton and not inspecting)
    end
    if not P.db.showButton and P.planning then P.SetPlanning(false) end
end
function P.SetPlanning(shown)
    if not P.window then return end
    P.planning=shown==true
    P.switch.label:SetText(P.planning and "Live Talents" or "Calculator")
    if P.switch.SetUIStyle then P.switch:SetUIStyle(P.planning and "accent" or "default") end
    if P.planning then
        P.window:Show();P.RefreshData()
    else
        if P.CloseBuildDialog then P.CloseBuildDialog() end
        P.window:Hide()
        if (P.hover or P.savedHover) and GameTooltip then GameTooltip:Hide() end
        P.hover=nil;P.savedHover=nil
    end
end
function P.Attach()
    if P.window then return true end
    local spells=PlayerSpellsFrame
    local host=spells and spells.TalentsFrame
    if not host then return false end
    if P.Combat() then P.attachPending=true;return false end
    if not P.db then P.LoadSettings() end
    P.SyncTheme()
    local C=P.UI.C
    P.host=host;P.buttons={};P.groupFrames={};P.lines={}
    local panel=CreateFrame("Frame","ForeverTalentPlannerWindow",host);P.window=panel
    panel:Hide();panel:SetAllPoints(host);panel:SetFrameStrata("DIALOG");panel:SetFrameLevel(host:GetFrameLevel()+10)
    P.Panel(panel,nil,nil,nil,1,{crown=true,corners=true,headerH=42,footerH=48});panel:EnableMouse(true);panel:EnableMouseWheel(true)
    panel:SetScript("OnMouseWheel",function() end)
    local title=P.Font(panel,15,C.text);title:SetPoint("TOPLEFT",48,-16);title:SetText("TALENT CALCULATOR")
    local pill=CreateFrame("Frame",nil,panel);pill:SetSize(48,18);pill:SetPoint("LEFT",title,"RIGHT",10,0)
    pill.bg=P.UI.Fill(pill,"BACKGROUND",C.accentPill);pill.bg:SetAllPoints(pill)
    pill.border=P.UI.Border(pill,C.accentDim,"BORDER",0)
    local vtext=P.Font(pill,10,C.accentBright);vtext:SetPoint("CENTER");vtext:SetJustifyH("CENTER");vtext:SetText("v"..P.version)
    P.UI.OnTheme(function()
        pill.bg:SetColorTexture(unpack(C.accentPill))
        pill.border:SetColor(C.accentDim)
        vtext:SetTextColor(unpack(C.accentBright))
    end)
    panel.summary=P.Font(panel,12,C.text);panel.summary:SetPoint("TOPLEFT",19,-51);panel.summary:SetWidth(650)
    local isMax=P.db and P.db.maxLevel==true
    panel.maxLevelBtn=P.Button(panel,"Use Max Level",118,function()
        if not P.db or not P.db.maxLevel then P.SetMaximum(true) end
    end,isMax and "accent" or "default")
    panel.maxLevelBtn:SetPoint("TOPRIGHT",panel,"TOPRIGHT",-14,-13)
    panel.currentLevelBtn=P.Button(panel,"Use Current Level",132,function()
        if not P.db or P.db.maxLevel then P.SetMaximum(false) end
    end,isMax and "default" or "accent")
    panel.currentLevelBtn:SetPoint("RIGHT",panel.maxLevelBtn,"LEFT",-8,0)
    local reset=P.Button(panel,"Reset",90,function()
        if P.build then P.build:Reset();P.RefreshDisplay();P.Message("Planned build cleared.") end
        if P.choicesFrame then P.choicesFrame:Hide() end
    end);reset:SetPoint("BOTTOMRIGHT",-18,14);P.resetButton=reset
    local copy=P.Button(panel,"Copy Current",118,function()
        if not P.RefreshData() then return end
        P.build:Restore({ranks=P.tree.current,choices=P.tree.choices});P.build:Save()
        P.RefreshDisplay();P.Message("Copied your current talents into this draft.")
    end,"accent");copy:SetPoint("RIGHT",reset,"LEFT",-10,0);P.copyButton=copy
    local instructions=P.Font(panel,10.5,C.muted);instructions:SetPoint("BOTTOMLEFT",19,19)
    instructions:SetText("Left-click: add   |   Right-click: refund   |   Planning only")
    panel.message=P.Font(panel,11,C.text);panel.message:SetPoint("BOTTOMLEFT",19,56);panel.message:SetWidth(850)
    P.CreateSavedSidebar()
    P.graph=CreateFrame("Frame",nil,panel)
    P.graph:SetPoint("TOPLEFT",P.SIDEBAR_WIDTH+26,-76);P.graph:SetPoint("BOTTOMRIGHT",-14,84)
    P.edgesLayer=CreateFrame("Frame",nil,P.graph);P.edgesLayer:SetAllPoints()
    P.edgesLayer:SetFrameLevel(P.graph:GetFrameLevel()+3)
    panel.empty=P.Font(panel,13,C.muted);panel.empty:SetPoint("CENTER",P.graph,"CENTER");panel.empty:SetSize(700,80)
    panel.empty:SetJustifyH("CENTER");panel.empty:SetWordWrap(true)
    P.graph:SetScript("OnSizeChanged",function() if P.planning then P.LayoutGraph() end end)
    P.switch=P.Button(host,"Calculator",118,function() P.SetPlanning(not P.planning) end)
    P.switch:SetFrameStrata("DIALOG");P.switch:SetFrameLevel(panel:GetFrameLevel()+100)
    P.switch:SetPoint("TOP",host,"TOP",0,-13)
    host:HookScript("OnShow",function()
        local inspecting=P.Bool(P.Read(host.IsInspecting,host))
        P.switch:SetShown(ButtonVisible() and not inspecting)
        if P.planning then P.SetPlanning(false) end
    end)
    host:HookScript("OnHide",function() P.SetPlanning(false) end)
    if type(host.UpdateInspecting)=="function" and hooksecurefunc then
        hooksecurefunc(host,"UpdateInspecting",function()
            local inspecting=P.Bool(P.Read(host.IsInspecting,host))
            P.switch:SetShown(ButtonVisible() and not inspecting)
            if inspecting then P.SetPlanning(false) end
        end)
    end
    P.switch:SetShown(ButtonVisible() and not P.Bool(P.Read(host.IsInspecting,host)))
    P.attachPending=false;return true
end
