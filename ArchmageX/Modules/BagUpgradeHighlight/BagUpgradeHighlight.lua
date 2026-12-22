local ADDON, _AMX = ...; local A = _AMX and _AMX.Module and _AMX.Module("BagUpgradeHighlight") or _AMX
local events=CreateFrame("Frame")
local ready,queued,retryBudget,creationHooked=false,false,0,false
local comparisonEpoch=0
local bags,overlays={},{}
local colors,colorRevision={},0
A.counts={red=0,gold=0,unknown=0}
local function Shown(widget)
    return A.Public(widget) and (type(widget)=="table" or type(widget)=="userdata") and
        A.Read(widget.IsForbidden,widget)~=true and A.Read(widget.IsShown,widget)==true
end
local function PlayerBag(value)
    return A.Number(value) and value==math.floor(value) and value>=0 and value<=(NUM_TOTAL_BAG_FRAMES or NUM_BAG_FRAMES or 5)
end
local function Clear()
    for _,overlay in pairs(overlays) do overlay:Hide() end
    A.counts.red,A.counts.gold,A.counts.unknown=0,0,0
end
local function Color(tier)
    return tier==2 and A.db.gold and 2 or tier>0 and A.db.red and 1 or 0
end
local function Border(button,tier,link,result)
    local overlay=overlays[button]
    if not overlay then
        overlay=CreateFrame("Frame",nil,button);overlays[button]=overlay
        overlay:SetAllPoints(button);overlay:EnableMouse(false)
        overlay:SetFrameLevel((A.Read(button.GetFrameLevel,button) or 0)+5)
        overlay.edges={}
        for _,side in ipairs({"TOP","BOTTOM","LEFT","RIGHT"}) do
            local edge=overlay:CreateTexture(nil,"OVERLAY");overlay.edges[#overlay.edges+1]=edge
            if side=="TOP" or side=="BOTTOM" then
                local y=side=="TOP" and -1 or 1
                edge:SetPoint(side.."LEFT",overlay,side.."LEFT",1,y)
                edge:SetPoint(side.."RIGHT",overlay,side.."RIGHT",-1,y);edge:SetHeight(2)
            else
                local x=side=="LEFT" and 1 or -1
                edge:SetPoint("TOP"..side,overlay,"TOP"..side,x,-1)
                edge:SetPoint("BOTTOM"..side,overlay,"BOTTOM"..side,x,1);edge:SetWidth(2)
            end
        end
    end
    if overlay.tier~=tier or overlay.colorRevision~=colorRevision then
        for _,edge in ipairs(overlay.edges) do edge:SetColorTexture(unpack(colors[tier])) end
        if overlay.glow then overlay.glow:SetVertexColor(unpack(colors[tier])) end
        overlay.tier,overlay.colorRevision=tier,colorRevision
    end
    if overlay.style~=A.db.style then
        if A.db.style=="glow" and not overlay.glow and not overlay.glowUnavailable then
            local glow=overlay:CreateTexture(nil,"OVERLAY")
            glow:SetPoint("TOPLEFT",overlay,"TOPLEFT",-7,7)
            glow:SetPoint("BOTTOMRIGHT",overlay,"BOTTOMRIGHT",7,-7)
            glow:SetBlendMode("ADD")
            -- Use our own static copy of Blizzard's new-item glow. The bag
            -- button's animated NewItemTexture stays under Blizzard's control.
            local ok=type(glow.SetAtlas)=="function" and pcall(glow.SetAtlas,glow,"bags-glow-white")
            if ok then
                overlay.glow=glow;glow:SetVertexColor(unpack(colors[tier]))
            else glow:Hide();overlay.glowUnavailable=true end
        end
        local useGlow=A.db.style=="glow" and overlay.glow~=nil
        for _,edge in ipairs(overlay.edges) do if useGlow then edge:Hide() else edge:Show() end end
        if overlay.glow then if useGlow then overlay.glow:Show() else overlay.glow:Hide() end end
        overlay.style=A.db.style
    end
    overlay.link,overlay.result=link,result
    if not overlay:IsShown() then overlay:Show() end
    return overlay
end
local function Item(button,seen)
    if not Shown(button) then return end
    local bag=A.Read(button.GetBagID,button)
    local slot=A.Read(button.GetContainerSlotID or button.GetID,button)
    if not PlayerBag(bag) or not A.Number(slot) or slot<1 or slot~=math.floor(slot) then return end
    local info=A.Read(C_Container and C_Container.GetContainerItemInfo,bag,slot)
    if A.Table(info) and A.Public(info.isFiltered) and info.isFiltered then return end
    local link
    if A.Table(info) then link=info.hyperlink end
    if not A.Text(link) then link=A.Read(C_Container and C_Container.GetContainerItemLink or GetContainerItemLink,bag,slot) end
    if not A.Text(link) then return end
    local tier=A.Evaluate(link)
    if tier==nil then
        A.counts.unknown=A.counts.unknown+1
        local previous=overlays[button]
        -- A temporary read failure must not blink an unchanged item. Never
        -- carry a result to another item or across an equipment/skill change.
        if previous and previous.link==link and previous.epoch==comparisonEpoch then tier=previous.result end
        if tier==nil then return end
    end
    local color=Color(tier)
    if color==0 then return end
    seen[button]=true;Border(button,color,link,tier).epoch=comparisonEpoch
    if color==2 then A.counts.gold=A.counts.gold+1 else A.counts.red=A.counts.red+1 end
end
local function Walk(bag,seen)
    if type(bag.EnumerateValidItems)=="function" then
        local ok,iterator,state,control=pcall(bag.EnumerateValidItems,bag)
        if ok and type(iterator)=="function" then
            for _=1,512 do
                local valid,key,button=pcall(iterator,state,control)
                if not valid or not A.Public(key) or key==nil then break end
                control=key
                if A.Public(button) then Item(button,seen) end
            end
            return
        end
    end
    if A.Table(bag.Items) then for _,button in pairs(bag.Items) do Item(button,seen) end;return end
    local name=A.Read(bag.GetName,bag)
    local id=A.Read(bag.GetBagID or bag.GetID,bag)
    if not A.Text(name) or not PlayerBag(id) then return end
    local count=A.Read(C_Container and C_Container.GetContainerNumSlots or GetContainerNumSlots,id)
    if not A.Number(count) or count<0 or count>256 then return end
    for index=1,count do Item(_G[name.."Item"..index],seen) end
end
local function Refresh()
    queued=false
    if not ready or not A.db.enabled then Clear();return end
    local seen={};A.counts.red,A.counts.gold,A.counts.unknown=0,0,0
    for bag in pairs(bags) do if Shown(bag) then Walk(bag,seen) end end
    for button,overlay in pairs(overlays) do if not seen[button] then overlay:Hide() end end
    if A.counts.unknown>0 and retryBudget>0 and C_Timer and type(C_Timer.After)=="function" then
        retryBudget=retryBudget-1;queued=true;C_Timer.After(.5,Refresh)
    end
end
local function Queue()
    if queued or not ready or not A.db or not A.db.enabled then return end
    queued=true
    if C_Timer and type(C_Timer.After)=="function" then C_Timer.After(.05,Refresh)
    else events:SetScript("OnUpdate",function()events:SetScript("OnUpdate",nil);Refresh()end) end
end
local function HookBag(bag)
    if not bag or not A.Public(bag) or (type(bag)~="table" and type(bag)~="userdata") or bags[bag] or
        A.Read(bag.IsForbidden,bag)==true or type(bag.HookScript)~="function" then return end
    bags[bag]=true
    bag:HookScript("OnShow",function()retryBudget=3;Queue()end)
    bag:HookScript("OnHide",Queue)
    if type(hooksecurefunc)=="function" then
        for _,method in ipairs({"UpdateItems","UpdateSearchResults"}) do
            if type(bag[method])=="function" then pcall(hooksecurefunc,bag,method,Queue) end
        end
    end
end
local function FindBags()
    if not creationHooked and type(hooksecurefunc)=="function" and type(ContainerFrame_GenerateFrame)=="function" then
        creationHooked=pcall(hooksecurefunc,"ContainerFrame_GenerateFrame",function(frame)
            HookBag(frame);retryBudget=3;Queue()
        end)
    end
    HookBag(ContainerFrameCombinedBags)
    local containers=ContainerFrameContainer and ContainerFrameContainer.ContainerFrames
    if A.Table(containers) then for _,bag in pairs(containers) do HookBag(bag) end end
    for i=1,NUM_CONTAINER_FRAMES or 13 do HookBag(_G["ContainerFrame"..i]) end
end
function A.SetOption(key,value)
    if not A.db then return end
    if key=="style" then
        if value~="border" and value~="glow" then return end
        A.db.style=value
    elseif key=="enabled" or key=="red" or key=="gold" then A.db[key]=value==true
    else return end
    if not A.db.enabled then Clear()
    else
        for button,overlay in pairs(overlays) do
            if overlay:IsShown() then
                local color=Color(overlay.result)
                if color==0 then overlay:Hide() else Border(button,color,overlay.link,overlay.result) end
            end
        end
    end
    Queue()
end
function A.SetEnabled(value) A.SetOption("enabled",value) end
function A.SetColor(tier,value)
    if not A.db or (tier~="any" and tier~="all") then return false end
    local hex=A.NormalizeHex(value)
    if not hex then A.Say("Enter a six-digit hex color, such as #FF2E2E.");return false end
    local index=tier=="any" and 1 or 2
    A.db[tier=="any" and "colorAny" or "colorAll"]=hex
    colors[index]=A.HexRGB(hex);colorRevision=colorRevision+1
    A.SetOption("style",A.db.style);A.RefreshColors()
    return true
end
function A.Say(text)
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cffc8b3efBag Upgrade Highlight:|r "..text) end
end
function A.Status()
    if not A.db then return end
    A.Say((A.db.enabled and "ON. " or "OFF. ")..A.counts.red.." any-increase / "..A.counts.gold.." no-decrease highlights in open bags; "..
        A.counts.unknown.." items without a readable comparison. Style: "..A.db.style..".")
end
function A.Command(message)
    if not ready then return end
    local cmd,arg=(message or ""):lower():match("^%s*(%S*)%s*(.-)%s*$")
    if cmd=="" or cmd=="settings" then
        if ArchmageX and ArchmageX:IsManaging("BagUpgradeHighlight") then ArchmageX:Open("BagUpgradeHighlight","settings")
        else A.OpenColors() end
    elseif cmd=="on" or cmd=="off" then A.SetEnabled(cmd=="on")
    elseif (cmd=="red" or cmd=="gold") and (arg=="on" or arg=="off") then A.SetOption(cmd,arg=="on")
    elseif cmd=="style" and (arg=="border" or arg=="glow") then A.SetOption("style",arg)
    elseif cmd=="colors" then A.OpenColors()
    elseif cmd=="color" then
        local tier,hex=arg:match("^(%S+)%s+(.+)$")
        if tier=="any" or tier=="all" then A.SetColor(tier,hex)
        else A.Say("/buh color any #RRGGBB | /buh color all #RRGGBB") end
    elseif cmd=="refresh" then A.InvalidateComparisons();retryBudget=3;FindBags();Queue()
    elseif cmd=="status" then A.Status()
    else A.Say("/buh on | off | red on/off | gold on/off | colors | color any/all #RRGGBB | style border/glow | refresh | status") end
end

events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent",function(self,event,value)
    if event=="ADDON_LOADED" and value==ADDON and not ready then
        if not A.Table(BagUpgradeHighlightDB) then BagUpgradeHighlightDB={} end
        A.db=BagUpgradeHighlightDB
        if not A.Public(A.db.enabled) or type(A.db.enabled)~="boolean" then A.db.enabled=false end
        for _,key in ipairs({"red","gold"}) do
            if not A.Public(A.db[key]) or type(A.db[key])~="boolean" then A.db[key]=true end
        end
        if not A.Public(A.db.style) or (A.db.style~="border" and A.db.style~="glow") then A.db.style="border" end
        A.db.colorAny=A.NormalizeHex(A.db.colorAny) or A.defaultColors.any
        A.db.colorAll=A.NormalizeHex(A.db.colorAll) or A.defaultColors.all
        colors[1],colors[2]=A.HexRGB(A.db.colorAny),A.HexRGB(A.db.colorAll)
        ready=true
        SLASH_BAGUPGRADEHIGHLIGHT1,SLASH_BAGUPGRADEHIGHLIGHT2="/buh","/bagupgradehighlight"
        SlashCmdList.BAGUPGRADEHIGHLIGHT=A.Command
        for _,name in ipairs({"PLAYER_ENTERING_WORLD","BAG_UPDATE_DELAYED","PLAYER_EQUIPMENT_CHANGED","UNIT_INVENTORY_CHANGED",
            "GET_ITEM_INFO_RECEIVED","ITEM_DATA_LOAD_RESULT","PLAYER_LEVEL_UP","SPELLS_CHANGED","SKILL_LINES_CHANGED","PLAYER_REGEN_ENABLED"}) do
            pcall(self.RegisterEvent,self,name)
        end
    end
    if not ready then return end
    if event=="UNIT_INVENTORY_CHANGED" and (not A.Public(value) or value~="player") then return end
    if event=="PLAYER_EQUIPMENT_CHANGED" or event=="UNIT_INVENTORY_CHANGED" or event=="PLAYER_LEVEL_UP" or
        event=="SPELLS_CHANGED" or event=="SKILL_LINES_CHANGED" or event=="PLAYER_ENTERING_WORLD" then
        comparisonEpoch=comparisonEpoch+1;A.InvalidateComparisons()
    elseif event=="GET_ITEM_INFO_RECEIVED" or event=="ITEM_DATA_LOAD_RESULT" then
        A.InvalidateComparisons()
    end
    -- Commit refreshed results in place. Item-data notifications also fire
    -- for unrelated items and must never hide every border before the scan.
    if event=="ADDON_LOADED" or event=="PLAYER_ENTERING_WORLD" then FindBags() end
    if A.db.enabled and (event~="ADDON_LOADED" or value==ADDON) then retryBudget=3;Queue() end
end)
