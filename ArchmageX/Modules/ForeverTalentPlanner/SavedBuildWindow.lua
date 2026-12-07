local _, _AMX = ...; local P = _AMX and _AMX.Module and _AMX.Module("ForeverTalentPlanner") or _AMX
local rowHeight,rowGap=68,6
local function Enable(button,enabled)
    P.Call(button,"SetEnabled",enabled);button:SetAlpha(enabled and 1 or .4)
end
local function HideSavedTooltip()
    if P.savedHover and GameTooltip then GameTooltip:Hide() end
    P.savedHover=nil
end
local function SavedTooltip(row)
    local r=P.GetSavedBuild(row.recordID)
    if not r or not GameTooltip then return end
    local color=P.BuildPalette(r).name
    GameTooltip:SetOwner(row,"ANCHOR_RIGHT");GameTooltip:ClearLines()
    GameTooltip:AddLine(P.Literal(r.name),unpack(color));GameTooltip:AddLine(P.SplitText(r),.95,.95,.95)
    if P.Table(r.treeNames) then
        local names={}
        for i=1,3 do if P.String(r.treeNames[i]) then names[#names+1]=P.Literal(r.treeNames[i]) end end
        GameTooltip:AddLine(table.concat(names," / "),.75,.78,.83,true)
    end
    GameTooltip:AddLine(P.CreationBuildText(r),.8,.82,.86)
    if P.String(r.lastSavedGameBuild) and r.lastSavedGameBuild~=r.createdGameBuild then
        GameTooltip:AddLine("Last Saved Build "..P.Literal(r.lastSavedGameBuild),.8,.82,.86)
    end
    if P.tree and r.signature~=P.tree.signature then
        GameTooltip:AddLine("Created with different talent data. Review the build when loading it.",1,.82,.5,true)
    end
    if P.selectedSaveID==row.recordID and P.SavedBuildIsDirty(r) then
        GameTooltip:AddLine("Draft has unsaved changes. Use Update to save them.",1,.85,.6,true)
    end
    GameTooltip:AddLine("Click to load this build",.6,.9,.7)
    GameTooltip:Show();P.savedHover=row
end
function P.ScrollSavedBuilds(delta)
    if not P.Number(delta) or not P.sidebar then return end
    HideSavedTooltip()
    P.savedOffset=math.max(0,math.min(P.sidebar.scrollMax or 0,(P.savedOffset or 0)-math.floor(delta)))
    P.RefreshSavedList()
end
local function Row(index)
    local row=P.savedRows[index]
    if row then return row end
    row=CreateFrame("Button",nil,P.savedList);P.savedRows[index]=row
    row:SetHeight(rowHeight);P.Panel(row)
    row.title=P.Font(row,12);row.title:SetPoint("TOPLEFT",11,-8);row.title:SetHeight(18)
    row.split=P.Font(row,11);row.split:SetPoint("TOPLEFT",11,-29);row.split:SetHeight(14)
    row.clientBuild=P.Font(row,9);row.clientBuild:SetPoint("TOPLEFT",11,-47);row.clientBuild:SetHeight(13)
    row.selectedStripe=row:CreateTexture(nil,"OVERLAY");row.selectedStripe:SetWidth(3)
    row.selectedStripe:SetPoint("TOPLEFT",1,-1);row.selectedStripe:SetPoint("BOTTOMLEFT",1,1)
    row:SetHighlightTexture("Interface\\Buttons\\WHITE8X8");row:GetHighlightTexture():SetVertexColor(1,1,1,.1)
    row:EnableMouseWheel(true);row:SetScript("OnMouseWheel",function(_,delta) P.ScrollSavedBuilds(delta) end)
    row:SetScript("OnEnter",function(self) SavedTooltip(self) end)
    row:SetScript("OnLeave",function(self) if P.savedHover==self then HideSavedTooltip() end end)
    row:SetScript("OnClick",function(self)
        HideSavedTooltip()
        local ok,reason=P.LoadNamedBuild(self.recordID)
        if ok then P.LayoutGraph() end
        P.Message(reason,not ok)
    end)
    return row
end
function P.RefreshSavedList()
    local panel=P.sidebar;if not panel then return end
    local records=P.SavedBuildList()
    local count=math.max(1,math.floor((P.savedList:GetHeight()+rowGap)/(rowHeight+rowGap)))
    panel.scrollMax=math.max(0,#records-count)
    P.savedOffset=math.max(0,math.min(panel.scrollMax,P.savedOffset or 0))
    local width=P.savedList:GetWidth()
    for i=1,math.max(count,#P.savedRows) do
        local item=i<=count and records[P.savedOffset+i] or nil
        if item then
            local row=Row(i);local r=item.record;row.recordID=item.id
            row:ClearAllPoints();row:SetPoint("TOPLEFT",0,-(i-1)*(rowHeight+rowGap));row:SetWidth(width)
            for _,f in ipairs({row.title,row.split,row.clientBuild}) do f:SetWidth(width-20) end
            local selected=P.selectedSaveID==item.id;local palette=P.BuildPalette(r)
            row.fill:SetColorTexture(unpack(selected and palette.selected or palette.background))
            row.borders:SetColor(selected and palette.selectedBorder or palette.border)
            row.selectedStripe:SetWidth(selected and 3 or 2)
            row.selectedStripe:SetColorTexture(unpack(selected and palette.stripe or palette.stripeIdle))
            row.selectedStripe:Show()
            local suffix=selected and P.SavedBuildIsDirty(r) and " *" or ""
            row.title:SetText(P.Literal(r.name)..suffix);row.title:SetTextColor(unpack(palette.name))
            row.split:SetText(P.SplitText(r));row.split:SetTextColor(unpack(palette.points))
            row.clientBuild:SetText(P.CreationBuildText(r));row.clientBuild:SetTextColor(unpack(palette.build))
            row:Show()
        elseif P.savedRows[i] then P.savedRows[i].recordID=nil;P.savedRows[i]:Hide() end
    end
    panel.empty:SetShown(#records==0);panel.count:SetText(#records..(#records==1 and " Build" or " Builds"))
    panel.refreshing=true
    panel.scroll:SetMinMaxValues(0,math.max(1,panel.scrollMax));panel.scroll:SetValue(P.savedOffset)
    panel.scroll:SetShown(panel.scrollMax>0);panel.refreshing=false
    local selected=P.GetSavedBuild(P.selectedSaveID)
    Enable(panel.saveNew,P.build~=nil);Enable(panel.update,selected~=nil and P.build~=nil)
    Enable(panel.rename,selected~=nil);Enable(panel.delete,selected~=nil)
end
function P.CloseBuildDialog()
    if P.buildDialogShade then P.buildDialogShade:Hide() end
end
function P.AcceptBuildDialog()
    local d=P.buildDialog;if not d then return end
    local ok,reason
    if d.action=="save" then
        ok,reason=P.SaveNamedBuild(d.entry:GetText())
        if ok then P.savedOffset=0;reason="New build saved." end
    elseif d.action=="rename" then
        ok,reason=P.RenameSavedBuild(d.recordID,d.entry:GetText())
        if ok then reason="Build renamed." end
    elseif d.action=="delete" then
        ok,reason=P.DeleteSavedBuild(d.recordID)
        if ok then reason="Saved build deleted." end
    end
    if not ok then d.error:SetText(reason or "Could not save this build.");return end
    P.CloseBuildDialog();P.RefreshSavedList();P.Message(reason)
end
function P.OpenBuildDialog(action,id)
    if not P.window then return end
    if action=="save" and not P.build then P.Message("Load your talent tree first.",true);return end
    local record=id and P.GetSavedBuild(id)
    if action~="save" and not record then P.Message("Select a saved build first.",true);return end
    HideSavedTooltip();if P.choicesFrame then P.choicesFrame:Hide() end
    if not P.buildDialog then
        local C=P.UI.C
        local shade=CreateFrame("Frame",nil,P.window);P.buildDialogShade=shade
        shade:SetAllPoints();shade:SetFrameLevel(P.window:GetFrameLevel()+50)
        shade:EnableMouse(true);shade:EnableMouseWheel(true);shade:SetScript("OnMouseWheel",function() end)
        local dim=shade:CreateTexture(nil,"BACKGROUND");dim:SetAllPoints();dim:SetColorTexture(0,0,0,.72)
        local d=CreateFrame("Frame",nil,shade);P.buildDialog=d
        d:SetPoint("CENTER");d:SetSize(372,198);P.Panel(d,nil,nil,nil,1,{crown=true,corners=true,headerH=36,footerH=44})
        d.title=P.Font(d,14,C.text);d.title:SetPoint("TOPLEFT",24,-14)
        d.prompt=P.Font(d,11,C.muted);d.prompt:SetPoint("TOPLEFT",18,-48)
        d.prompt:SetSize(336,36);d.prompt:SetWordWrap(true)
        local well=CreateFrame("Frame",nil,d);well:SetSize(336,28);well:SetPoint("TOPLEFT",18,-80);d.entryWell=well
        P.UI.Fill(well,"BACKGROUND",C.well):SetAllPoints(well)
        local wellBorder=P.UI.Border(well,C.hairline,"BORDER",0)
        d.entry=CreateFrame("EditBox",nil,well)
        d.entry:SetPoint("TOPLEFT",8,-2);d.entry:SetPoint("BOTTOMRIGHT",-8,2)
        d.entry:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF",12,"");d.entry:SetTextColor(unpack(C.text))
        d.entry:SetAutoFocus(false);d.entry:SetMaxLetters(48)
        local function PaintWell() wellBorder:SetColor(d.entry.hasFocus and C.accentBright or C.hairline) end
        d.entry:SetScript("OnEditFocusGained",function() d.entry.hasFocus=true;PaintWell() end)
        d.entry:SetScript("OnEditFocusLost",function() d.entry.hasFocus=false;PaintWell() end)
        P.UI.OnTheme(PaintWell)
        d.entry:SetScript("OnEnterPressed",P.AcceptBuildDialog);d.entry:SetScript("OnEscapePressed",P.CloseBuildDialog)
        d.error=P.Font(d,10,{1,.45,.45});d.error:SetPoint("TOPLEFT",18,-116);d.error:SetSize(336,18)
        d.accept=P.Button(d,"Save",92,P.AcceptBuildDialog,"accent");d.accept:SetPoint("BOTTOMRIGHT",-16,12)
        d.cancel=P.Button(d,"Cancel",82,P.CloseBuildDialog);d.cancel:SetPoint("RIGHT",d.accept,"LEFT",-8,0)
        shade:SetScript("OnHide",function() P.Call(d.entry,"ClearFocus") end)
    end
    local d=P.buildDialog;d.action=action;d.recordID=id;d.error:SetText("")
    d.title:SetText(action=="save" and "SAVE NEW BUILD" or action=="rename" and "RENAME BUILD" or "DELETE BUILD")
    d.accept.label:SetText(action=="save" and "Save" or action=="rename" and "Rename" or "Delete")
    if d.accept.SetUIStyle then d.accept:SetUIStyle(action=="delete" and "close" or "accent") end
    d.prompt:SetText(action=="delete" and ("Delete \""..P.Literal(record.name).."\"?") or "Build Name")
    if d.entryWell then d.entryWell:SetShown(action~="delete") end
    d.entry:SetShown(action~="delete");d.entry:SetText(action=="save" and P.DefaultBuildName() or record.name)
    P.buildDialogShade:Show()
    if action~="delete" then P.Call(d.entry,"SetFocus");P.Call(d.entry,"HighlightText") end
end
function P.CreateSavedSidebar()
    local C=P.UI.C
    local side=CreateFrame("Frame",nil,P.window);P.sidebar=side;P.savedRows={}
    side:SetPoint("TOPLEFT",14,-76);side:SetPoint("BOTTOMLEFT",14,84);side:SetWidth(P.SIDEBAR_WIDTH)
    P.Panel(side,C.chrome[1],C.chrome[2],C.chrome[3],1,{crown=true})
    local title=P.Font(side,11,C.muted);title:SetPoint("TOPLEFT",12,-13);title:SetText("SAVED BUILDS")
    side.saveNew=P.Button(side,"Save New",P.SIDEBAR_WIDTH-24,function() P.OpenBuildDialog("save") end,"accent")
    side.saveNew:SetPoint("TOPLEFT",12,-38)
    P.savedList=CreateFrame("Frame",nil,side)
    P.savedList:SetPoint("TOPLEFT",10,-74);P.savedList:SetPoint("BOTTOMRIGHT",-21,62)
    P.savedList:EnableMouseWheel(true)
    P.savedList:SetScript("OnMouseWheel",function(_,delta) P.ScrollSavedBuilds(delta) end)
    side.empty=P.Font(P.savedList,11,C.muted);side.empty:SetPoint("CENTER")
    side.empty:SetSize(P.SIDEBAR_WIDTH-54,70);side.empty:SetWordWrap(true);side.empty:SetJustifyH("CENTER")
    side.empty:SetText("Use Save New to keep a named build here.")
    side.count=P.Font(side,10,C.muted);side.count:SetPoint("BOTTOMLEFT",12,42)
    side.scroll=CreateFrame("Slider",nil,side);side.scroll:SetOrientation("VERTICAL")
    side.scroll:SetWidth(8);side.scroll:SetPoint("TOPRIGHT",-7,-74);side.scroll:SetPoint("BOTTOMRIGHT",-7,62)
    side.scroll:SetMinMaxValues(0,1);side.scroll:SetValueStep(1);side.scroll:SetObeyStepOnDrag(true)
    local track=P.UI.Fill(side.scroll,"BACKGROUND",C.well);track:SetAllPoints(side.scroll)
    P.UI.Border(side.scroll,C.hairline,"BORDER",0)
    local thumb=P.UI.Fill(side.scroll,"OVERLAY",C.thumbScroll);thumb:SetSize(6,28)
    side.scroll:SetThumbTexture(thumb)
    P.UI.OnTheme(function() thumb:SetColorTexture(unpack(C.thumbScroll)) end)
    side.scroll:SetScript("OnValueChanged",function(_,value)
        if side.refreshing or not P.Number(value) then return end
        P.savedOffset=math.floor(value+.5);HideSavedTooltip();P.RefreshSavedList()
    end)
    side.update=P.Button(side,"Update",60,function()
        local ok,reason=P.UpdateSavedBuild(P.selectedSaveID)
        P.RefreshSavedList();P.Message(ok and "Saved build updated." or reason,not ok)
    end);side.update:SetPoint("BOTTOMLEFT",12,10)
    side.rename=P.Button(side,"Rename",64,function() P.OpenBuildDialog("rename",P.selectedSaveID) end)
    side.rename:SetPoint("LEFT",side.update,"RIGHT",6,0)
    side.delete=P.Button(side,"Delete",54,function() P.OpenBuildDialog("delete",P.selectedSaveID) end,"close")
    side.delete:SetPoint("LEFT",side.rename,"RIGHT",6,0)
    P.UI.OnTheme(function() if P.sidebar then P.RefreshSavedList() end end)
    P.RefreshSavedList()
end
