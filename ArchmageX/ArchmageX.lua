local ADDON,N=...
_G.ArchmageX=N
N._modules=N._modules or {}
function N.Module(id)
    local ns=N._modules[id]
    if not ns then ns={};N._modules[id]=ns end
    return ns
end
N.version="2.7.15"
function N.MakeToplevel(frame)
    if not frame then return frame end
    if type(frame.SetToplevel)=="function" then pcall(frame.SetToplevel,frame,true) end
    if not frame._amxToplevelHooked then
        frame._amxToplevelHooked=true
        local function RaiseOnShow(self)
            if type(self.Raise)=="function" then pcall(self.Raise,self) end
            if self.fullscreenBackdrop and self.isFullscreen and type(self.fullscreenBackdrop.SetFrameLevel)=="function" then
                local lvl=(self.GetFrameLevel and self:GetFrameLevel()) or 10
                pcall(self.fullscreenBackdrop.SetFrameLevel,self.fullscreenBackdrop,math.max(1,lvl-2))
            end
        end
        if type(frame.HookScript)=="function" then
            pcall(frame.HookScript,frame,"OnShow",RaiseOnShow)
        elseif type(frame.GetScript)=="function" and type(frame.SetScript)=="function" then
            local prev=frame:GetScript("OnShow")
            if prev then
                frame:SetScript("OnShow",function(self,...) RaiseOnShow(self); return prev(self,...) end)
            else
                frame:SetScript("OnShow",RaiseOnShow)
            end
        end
    end
    return frame
end
N.modules={}
N.ordered={}
N.CORE_MODULES={
    ErrorCollector=true,
    Gatekeeper=true,
    LevelTracker=true,
    Loremaster=true,
    PersonalCombatStats=true,
    SettingsSync=true,
}
N.HEADER_MODULES={
    ErrorCollector=true,
    SettingsSync=true,
}
N.CORE_ORDER={
    Gatekeeper=1,
    LevelTracker=2,
    Loremaster=3,
    PersonalCombatStats=4,
}
N.EXPERIMENTAL_MODULES={
    BagUpgradeHighlight=true,
    ClassReagentBags=true,
    DoubleTargetFrame=true,
    ShieldBar=true,
    TargetCombatStats=true,
}
N.CATEGORY_ORDER={"core","casting","frames","nameplates","intel","bags","reagents","questing","tools"}
N.CATEGORY_META={
    core={title="CORE",label="Core",isCore=true},
    casting={title="CASTING & BARS",label="Casting & Bars"},
    frames={title="UNIT FRAMES & SHIELDS",label="Unit Frames & Shields"},
    nameplates={title="NAMEPLATES",label="Nameplates"},
    intel={title="COMBAT INTEL",label="Combat Intel"},
    bags={title="BAGS & INVENTORY",label="Bags & Inventory"},
    reagents={title="VENDORS",label="Vendors"},
    questing={title="QUESTS & LEVELING",label="Quests & Leveling"},
    tools={title="TOOLS & UI",label="Tools & UI"},
}
N.DEFAULT_CATEGORIES={
    MaxRankBars="casting",
    PaladinHUD="casting",
    PowerCastBar="casting",
    PowerCastCount="casting",
    DoubleTargetFrame="frames",
    ShieldBar="frames",
    KillConfirmed="nameplates",
    RoguePlatePoints="nameplates",
    SheepTimer="nameplates",
    AngryMobs="intel",
    SpellPowerTooltip="intel",
    TargetCombatStats="intel",
    BagAutoSort="bags",
    BagUpgradeHighlight="bags",
    ClassReagentBags="bags",
    OwnedItems="bags",
    RollManager="bags",
    ReagentCaddy="reagents",
    LevelUpScreenshot="questing",
    QuestFlow="questing",
    ForeverTalentPlanner="tools",
    GreedIsGood="tools",
    MacroIconSearch="tools",
    MouseTooltip="tools",
    ProfessionTooltipInfo="tools",
    TinkerHDR="tools",
    Toybox="tools",
}

function N.Public(value) return not (issecretvalue and issecretvalue(value)) end
function N.Number(value)
    return N.Public(value) and type(value)=="number" and value==value and value>-math.huge and value<math.huge
end
function N.Read(fn,...)
    if type(fn)~="function" then return end
    local ok,value=pcall(fn,...)
    if ok and N.Public(value) then return value end
end
function N.Say(text)
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cffc8b3efArchmageX:|r "..text) end
end
function N:Run(fn,...)
    if type(fn)~="function" then return false end
    local ok=pcall(fn,...)
    if not ok then self.Say("That window or setting could not be opened. Try its usual addon command, or /reload.") end
    return ok
end
function N:IsManaging(id) return self.modules[id]~=nil end
function N:Register(id,spec)
    if type(id)~="string" or id=="" or type(spec)~="table" or type(spec.title)~="string" then return false end
    if type(spec.settings)~="function" and type(spec.options)~="table" then return false end
    if not self.modules[id] then self.ordered[#self.ordered+1]=id end
    spec.id=id
    spec.core=(spec.core==true) or (self.CORE_MODULES[id]==true)
    spec.header=(spec.header==true) or (self.HEADER_MODULES[id]==true)
    spec.experimental=(spec.experimental==true) or (self.EXPERIMENTAL_MODULES[id]==true)
    spec.category=spec.core and "core" or ((type(spec.category)=="string" and self.CATEGORY_META[spec.category] and spec.category) or self.DEFAULT_CATEGORIES[id] or "tools")
    self.modules[id]=spec
    table.sort(self.ordered,function(a,b)
        local aa,bb=self.modules[a].title:lower(),self.modules[b].title:lower()
        return aa==bb and a<b or aa<bb
    end)
    -- Registration never changes a module's SavedVariables or enabled state.
    if type(spec.suppressMinimap)=="function" then pcall(spec.suppressMinimap) end
    if self.RefreshList then self:RefreshList() end
    return true
end
function N:Open(id,kind)
    if not self.db then return false end
    local module=self.modules[id]
    if not module then self.Say("That addon is not loaded.");return false end
    if self.window then self.window:Hide() end
    if self.settingsWindow then self.settingsWindow:Hide() end
    if self.patchNotesWindow then self.patchNotesWindow:Hide() end
    if kind=="open" and type(module.open)=="function" then return self:Run(module.open) end
    if type(module.settings)=="function" then return self:Run(module.settings) end
    self:ShowModuleOptions(module);return true
end
function N:SetMinimapVisible(visible)
    if not self.db then return end
    self.db.showMinimapButton=not not visible
    if self.RefreshMinimap then self:RefreshMinimap() end
    if self.RefreshList then self:RefreshList() end
    self.Say(self.db.showMinimapButton and "Minimap button shown." or "Minimap button hidden. Use /amx to open the hub or /amx minimap show to restore it.")
end
function N:SetSpecTheme(enabled)
    if not self.db then return end
    self.db.specTheme=enabled==true
    if self.RefreshTheme then self:RefreshTheme() end
end
function N:SetShowExperimental(enabled)
    if not self.db then return end
    self.db.showExperimental=enabled==true
    if self.RefreshList then self:RefreshList() end
end
function N:Command(message)
    if not self.db then return end
    local cmd,arg=(message or ""):lower():match("^%s*(%S*)%s*(.-)%s*$")
    if cmd=="" or cmd=="toggle" then self:Toggle()
    elseif cmd=="show" or cmd=="settings" then self:Show()
    elseif cmd=="notes" or cmd=="patchnotes" or cmd=="changelog" then
        if self.ShowPatchNotes then self:ShowPatchNotes() end
    elseif cmd=="hide" then
        if self.window then self.window:Hide() end
        if self.patchNotesWindow then self.patchNotesWindow:Hide() end
    elseif cmd=="minimap" then
        if arg=="show" or arg=="on" then self:SetMinimapVisible(true)
        elseif arg=="hide" or arg=="off" then self:SetMinimapVisible(false)
        elseif arg=="" or arg=="toggle" then self:SetMinimapVisible(not self.db.showMinimapButton)
        else self.Say("/amx minimap [show|hide]") end
    elseif cmd=="resetsize" then
        self.db.hubWidthPct,self.db.hubHeightPct,self.db.hubPos=100,100,nil
        if self.ApplyHubGeometry then self:ApplyHubGeometry() end
        if self.RefreshList then self:RefreshList() end
        self.Say("Hub size reset to 100% (16:9).")
    elseif cmd=="position" then
        self.db.x,self.db.y,self.db.minimapAngle=0,0,220
        self.db.hubWidthPct,self.db.hubHeightPct,self.db.hubPos=100,100,nil
        if self.ApplyHubGeometry then
            self:ApplyHubGeometry()
        elseif self.window then
            self.window:ClearAllPoints();self.window:SetPoint("CENTER",UIParent,"CENTER",0,0)
        end
        self:RefreshMinimap()
        self.Say("Hub size, position, and minimap-button position reset.")
    elseif cmd=="list" then
        for _,id in ipairs(self.ordered) do local m=self.modules[id];self.Say(m.title.." "..(m.version or "").." ("..id..")") end
    else
        for _,id in ipairs(self.ordered) do
            local m=self.modules[id]
            local match=(id:lower()==cmd) or ((m.alias or ""):lower()==cmd)
            if not match and type(m.aliases)=="table" then
                for _,al in ipairs(m.aliases) do
                    if type(al)=="string" and al:lower()==cmd then match=true;break end
                end
            end
            if match then self:Open(id,arg=="open" and "open" or "settings");return end
        end
        self.Say("/amx: open hub. /amx notes | /amx minimap [show|hide] | /amx position | /amx resetsize | /amx list")
    end
end
SLASH_ARCHMAGEX1="/amx"
SLASH_ARCHMAGEX2="/archmagex"
SlashCmdList.ARCHMAGEX=function(message) N:Command(message) end

local events=CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("MINIMAP_UPDATE_ZOOM")
for _,ev in ipairs({"PLAYER_TALENT_UPDATE","ACTIVE_TALENT_GROUP_CHANGED","PLAYER_SPECIALIZATION_CHANGED","TRAIT_CONFIG_UPDATED"}) do
    pcall(events.RegisterEvent,events,ev)
end
events:SetScript("OnEvent",function(_,event,name)
    if event=="ADDON_LOADED" and name==ADDON and not N.db then
        if not N.Public(ArchmageXDB) or type(ArchmageXDB)~="table" then ArchmageXDB={} end
        N.db=ArchmageXDB
        if not N.Public(N.db.showMinimapButton) or type(N.db.showMinimapButton)~="boolean" then N.db.showMinimapButton=true end
        if not N.Public(N.db.specTheme) or type(N.db.specTheme)~="boolean" then N.db.specTheme=false end
        if not N.Public(N.db.showExperimental) or type(N.db.showExperimental)~="boolean" then N.db.showExperimental=false end
        if not N.Number(N.db.minimapAngle) then N.db.minimapAngle=220 end
        N.db.minimapAngle=N.db.minimapAngle%360
        for _,key in ipairs({"x","y"}) do if not N.Number(N.db[key]) then N.db[key]=0 end end
        for _,key in ipairs({"hubWidthPct","hubHeightPct"}) do
            local v=N.db[key]
            if not N.Number(v) then N.db[key]=100 else N.db[key]=math.max(70,math.min(200,math.floor(v/5+0.5)*5)) end
        end
        if N.db.hubPos~=nil and (not N.Public(N.db.hubPos) or type(N.db.hubPos)~="table" or not N.Number(N.db.hubPos.x) or not N.Number(N.db.hubPos.y)) then
            N.db.hubPos=nil
        end
    end
    if not N.db then return end
    N:RefreshMinimap()
    if event=="PLAYER_LOGIN" or event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_TALENT_UPDATE"
        or event=="ACTIVE_TALENT_GROUP_CHANGED" or event=="PLAYER_SPECIALIZATION_CHANGED" or event=="TRAIT_CONFIG_UPDATED" then
        if N.RefreshTheme then N:RefreshTheme() end
    end
    if event=="ADDON_LOADED" or event=="PLAYER_LOGIN" or event=="PLAYER_ENTERING_WORLD" then N:RefreshList() end
end)
