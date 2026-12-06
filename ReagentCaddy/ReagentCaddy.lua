local addon,C=...
C.version="0.1.10"
local popup="ARCHMAGEX_REAGENT_CADDY"
local session, offered, order, button, progress
local function Say(text)
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cffd7bb7dReagent Caddy:|r "..text) end
end
local function Open()
    return session and MerchantFrame and MerchantFrame:IsShown() and not InCombatLockdown()
end
local function OnHand(id)
    return C.Read(C_Item and C_Item.GetItemCount or GetItemCount,id,false)
end
local function ItemID(index)
    local api=C_MerchantFrame or {}
    local id=C.Read(api.GetItemID or GetMerchantItemID,index)
    if C.Integer(id) and id>0 then return id end
    local link=C.Read(api.GetItemLink or GetMerchantItemLink,index)
    return type(link)=="string" and tonumber(link:match("item:(%d+)")) or nil
end
local function Offer(index)
    local api=C_MerchantFrame or {}
    local info=C.Read(api.GetItemInfo,index)
    if not info and GetMerchantItemInfo then
        local ok,_,_,price,bundle,stock,canBuy,_,extended=pcall(GetMerchantItemInfo,index)
        if ok then info={price=price,stackCount=bundle,numAvailable=stock,isPurchasable=canBuy,hasExtendedCost=extended} end
    end
    if type(info)~="table" or not C.Integer(info.price) or not C.Integer(info.stackCount) or info.stackCount<1
        or not C.Public(info.numAvailable) or (info.numAvailable~=-1 and not C.Integer(info.numAvailable))
        or not C.Public(info.hasExtendedCost) or info.hasExtendedCost~=false
        or not C.Public(info.isPurchasable) or info.isPurchasable~=true
        or not C.Public(info.currencyID) or info.currencyID or not C.Public(info.spellID) or info.spellID then return end
    return info
end

local function Inventory()
    local catalog=C.items[C.class] or {}
    local rows,matched,configured={},false,false
    if #catalog==0 then return rows,matched,configured end
    local listings={}
    local count=C.Read((C_MerchantFrame or {}).GetNumItems or GetMerchantNumItems)
    if not C.Integer(count) or count==0 then return rows,matched,configured,true end
    local loading=false
    for index=1,count do
        local id=ItemID(index)
        if id then
            listings[id]=listings[id] or {}
            table.insert(listings[id],index)
        else
            local info=C.Read((C_MerchantFrame or {}).GetItemInfo,index)
            if type(info)~="table" or not C.Public(info.currencyID) or not C.Public(info.spellID)
                or (not info.currencyID and not info.spellID) then
                loading=true
            end
        end
    end
    for _,item in ipairs(catalog) do
        local id,target=item[1],C.Target(C.class,item)
        if target>0 then configured=true end
        if listings[id] then
            matched=true
            if target>0 then
                local have=OnHand(id)
                if C.Integer(have) and have<target then
                    for _,index in ipairs(listings[id]) do
                        local info=Offer(index)
                        if info and info.numAvailable~=0 then
                            rows[#rows+1]={item=item,index=index,have=have,target=target,stock=info.numAvailable,
                                bundle=info.stackCount,price=info.price}
                            break
                        end
                    end
                end
            end
        end
    end
    return rows,matched,configured,loading
end

local function CoinText(total)
    local formatCoins=(C_CurrencyInfo and C_CurrencyInfo.GetCoinTextureString) or GetCoinTextureString
    local text=C.Read(formatCoins,total,14)
    if type(text)=="string" and text~="" then return text end

    local coins={}
    local function Add(amount,metal)
        coins[#coins+1]=amount.."|TInterface\\MoneyFrame\\UI-"..metal.."Icon:14:14|t"
    end
    local gold=math.floor(total/10000)
    local silver=math.floor(total/100)%100
    local copper=total%100
    if gold>0 then Add(gold,"Gold") end
    if silver>0 then Add(silver,"Silver") end
    if copper>0 or total==0 then Add(copper,"Copper") end
    return table.concat(coins," ")
end

local function Quote(rows)
    local money=C.Read(GetMoney)
    if not C.Integer(money) then return end
    local total,units=C.Plan(rows,money)
    if units==0 then return end
    local lines={}
    for _,r in ipairs(rows) do
        if r.buy>0 then
            local name=C.Read(C_Item and C_Item.GetItemNameByID,r.item[1]) or r.item[2]
            table.insert(lines,("%s  ×%d"):format(name,r.buy))
        end
    end
    local cost=CoinText(total)
    return {session=session,rows=rows,units=units,text=table.concat(lines,"\n").."\n\nTotal: "..cost}
end

local function CreateProgressBar()
    local COLORS=C.UI and C.UI.C
    local bar=CreateFrame("StatusBar","ReagentCaddyProgress",button)
    bar:SetSize(154,18)
    bar:SetPoint("RIGHT",button,"LEFT",-8,0)
    bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    local ac=COLORS and COLORS.accent or {0.910,0.129,0.153,1}
    bar:SetStatusBarColor(ac[1],ac[2],ac[3],0.92)
    local background=bar:CreateTexture(nil,"BACKGROUND")
    background:SetAllPoints()
    local wc=COLORS and COLORS.well or {0.017,0.020,0.026,0.99}
    background:SetColorTexture(wc[1],wc[2],wc[3],wc[4] or 0.99)
    if type(background.SetHeight)=="function" and C.UI then
        C.UI.Border(bar,COLORS.hairline,"BORDER",0)
        for q=1,3 do
            local tick=C.UI.Fill(bar,"OVERLAY",{0,0,0,0.55},2)
            tick:SetPoint("TOP",bar,"LEFT",154*(q/4),0);tick:SetSize(1,4)
        end
        C.UI.OnTheme(function()
            local t=C.UI.C.accent
            bar:SetStatusBarColor(t[1],t[2],t[3],0.92)
        end)
    end
    bar.label=bar:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    if bar.label.SetShadowOffset then bar.label:SetShadowOffset(1,-1) end
    bar.label:SetPoint("CENTER")
    bar:Hide()
    return bar
end

local function UpdateProgress(job)
    progress:SetValue(job.received)
    local label=job.received==job.units and "Restocked" or "Restocking"
    progress.label:SetText(("%s  %d/%d"):format(label,job.received,job.units))
end

local function Finish(message)
    local job=order
    if progress then
        if job and job.received==job.units then
            C_Timer.After(1.2,function()
                if progress.job==job then progress:Hide(); progress.job=nil end
            end)
        else
            progress:Hide()
            progress.job=nil
        end
    end
    order=nil
    if button then button:Enable() end
    if message then Say(message) end
end

-- One request at a time. A missing receipt ends the order without retrying
-- that purchase. Each batch is bounded by the confirmed quote and live bags.
local function Advance()
    local job=order
    if not job then return end
    if not Open() or session~=job.session then Finish(); return end
    if job.pending then
        local have=OnHand(job.pending.id)
        if not C.Integer(have) or have<job.pending.expected then return end
        job.received=job.received+job.pending.quantity
        UpdateProgress(job)
        job.pending=nil
    end
    while job.rows[job.pos] do
        local r=job.rows[job.pos]
        if r.buy>0 then
            local id=r.item[1]
            local have=OnHand(id)
            local info=ItemID(r.index)==id and Offer(r.index)
            local money=C.Read(GetMoney)
            if not info or info.price~=r.price or info.stackCount~=r.bundle or not C.Integer(have) or not C.Integer(money) then
                Finish("The offer changed. Check your bags and use Restock for a fresh quote.")
                return
            end
            local maxStack=C.Read((C_MerchantFrame or {}).GetItemMaxStack or GetMerchantItemMaxStack,r.index)
            local limit=math.min(r.buy,C.Target(C.class,r.item)-have,r.have+r.original-have,
                C.Integer(maxStack) and maxStack or r.bundle)
            if info.numAvailable~=-1 then limit=math.min(limit,info.numAvailable) end
            local bundles=math.floor(limit/r.bundle)
            if r.price>0 then bundles=math.min(bundles,math.floor(money/r.price)) end
            if bundles>0 then
                local qty=bundles*r.bundle
                local pending={id=id,expected=have+qty,quantity=qty}
                job.pending=pending
                r.buy=r.buy-qty
                local buy=(C_MerchantFrame or {}).PurchaseItem or BuyMerchantItem
                if not pcall(buy,r.index,qty) then Finish("Purchase unavailable. Check your bags and the merchant."); return end
                C_Timer.After(3,function()
                    if order==job and job.pending==pending then
                        Advance()
                        if order==job and job.pending==pending then Finish("Purchase unconfirmed. Check bag space and use Restock to continue.") end
                    end
                end)
                return
            end
        end
        job.pos=job.pos+1
    end
    Finish(("Restock finished. Received %d reagent%s."):format(job.received,job.received==1 and "" or "s"))
end

StaticPopupDialogs[popup]={
    text="Top up your reagent pouch?\n\n%s",button1="Restock",button2=CANCEL or "Cancel",timeout=0,
    whileDead=false,hideOnEscape=true,
    OnAccept=function(self,data)
        data=data or self.data
        if not data or data~=offered or session~=data.session or order or not Open() then return end
        offered=nil
        order={rows=data.rows,session=session,pos=1,received=0,units=data.units}
        for _,r in ipairs(order.rows) do r.original=r.buy end
        progress.job=order
        progress:SetMinMaxValues(0,order.units)
        UpdateProgress(order)
        progress:Show()
        button:Disable()
        Advance()
    end,
    OnCancel=function() offered=nil end,
}

local function Prompt(rows)
    local quote=Quote(rows)
    if not quote then return false end
    offered=quote
    if not StaticPopup_Show(popup,quote.text,nil,quote) then offered=nil; return false end
    session.asked=true
    return true
end
local function Manual()
    if not Open() or order or offered then return end
    local rows,_,configured=Inventory()
    if not configured then C.OpenSettings()
    elseif not Prompt(rows) then Say("Nothing to buy at these targets, prices and bundle sizes.") end
end
local Schedule
local function Refresh()
    if not Open() then if button then button:Hide() end; return end
    if order then Advance(); return end
    local rows,matched,configured,loading=Inventory()
    if loading and session.retries<15 then
        session.retries=session.retries+1
        Schedule()
        return
    end
    if matched and not button then
        local COLORS=C.UI and C.UI.C
        button=CreateFrame("Button","ReagentCaddyRestock",MerchantFrame)
        button:SetSize(96,22)
        button:SetPoint("TOPRIGHT",MerchantFrame,"TOPRIGHT",-14,-36)
        button:SetClampedToScreen(true)
        local bg=button:CreateTexture(nil,"BACKGROUND")
        bg:SetAllPoints()
        local bc=COLORS and COLORS.accentBtn or {0.235,0.063,0.078,1}
        bg:SetColorTexture(bc[1],bc[2],bc[3],bc[4] or 1)
        button.bg=bg
        if type(bg.SetHeight)=="function" and C.UI then
            button.border=C.UI.Border(button,COLORS.accentSoft,"BORDER",0)
            local label=button:CreateFontString(nil,"OVERLAY")
            label:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF",10,"")
            if label.SetShadowOffset then label:SetShadowOffset(1,-1) end
            label:SetPoint("CENTER");label:SetJustifyH("CENTER");label:SetTextColor(1,1,1,1)
            button.label=label
            local origSetText=button.SetText
            button.SetText=function(self,txt)
                self.text=txt
                if origSetText then origSetText(self,txt) end
                label:SetText(txt)
            end
            local function Paint()
                local hov,dn=button.hovered==true,button.pressed==true
                bg:SetColorTexture(unpack(dn and COLORS.accentBtnDn or (hov and COLORS.accentBtnHov or COLORS.accentBtn)))
                button.border:SetColor(hov and COLORS.accentBright or COLORS.accentSoft)
            end
            button:SetScript("OnEnter",function() button.hovered=true;Paint() end)
            button:SetScript("OnLeave",function() button.hovered=false;button.pressed=false;Paint() end)
            button:SetScript("OnMouseDown",function() button.pressed=true;Paint() end)
            button:SetScript("OnMouseUp",function() button.pressed=false;Paint() end)
            C.UI.OnTheme(Paint);Paint()
        end
        button:SetScript("OnClick",Manual)
        progress=CreateProgressBar()
    end
    if button then
        button:SetText(configured and "Restock" or "Set targets")
        button:SetShown(matched)
    end
    if matched and C.db.prompt and not session.asked and not offered then Prompt(rows) end
end
Schedule=function()
    local visit=session
    if not visit or visit.scheduled then return end
    visit.scheduled=true
    C_Timer.After(.1,function()
        if session==visit then visit.scheduled=nil; Refresh() end
    end)
end
function C.SettingsChanged()
    if offered then offered=nil; StaticPopup_Hide(popup) end
    if session then session.asked=true; Schedule() end
end
local function Close()
    session,offered=nil,nil
    Finish()
    StaticPopup_Hide(popup)
    if button then button:Hide() end
end
local function Register()
    if C.UI and C.UI.SyncTheme then C.UI.SyncTheme() end
    if not C.db or not ArchmageX or type(ArchmageX.Register)~="function" then return end
    ArchmageX:Register(addon,{title="Reagent Caddy",version=C.version,alias="caddy",icon="Interface\\AddOns\\ReagentCaddy\\Icon",
        description="Top up your class reagents to the bag targets you choose.",settings=C.OpenSettings,
        toggleLabel="Vendor restock offers",
        isEnabled=function() return C.db and C.db.prompt==true or false end,
        setEnabled=function(value)
            if not C.db then return end
            C.db.prompt=value==true
            C.SettingsChanged()
        end})
end
local driver=CreateFrame("Frame")
for _,event in ipairs({"ADDON_LOADED","MERCHANT_SHOW","MERCHANT_UPDATE","MERCHANT_CLOSED","BAG_UPDATE_DELAYED",
    "PLAYER_MONEY","PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED","PLAYER_LEAVING_WORLD"}) do driver:RegisterEvent(event) end
driver:SetScript("OnEvent",function(_,event,arg)
    if event=="ADDON_LOADED" then
        if arg==addon then C.Init(); Register() elseif arg=="ArchmageX" then Register() end
    elseif C.db then
        if event=="MERCHANT_SHOW" then Close(); session={retries=0}; Schedule()
        elseif event=="MERCHANT_CLOSED" or event=="PLAYER_LEAVING_WORLD" then Close()
        elseif event=="PLAYER_REGEN_DISABLED" and session then
            session.asked=true; offered=nil; StaticPopup_Hide(popup); Finish(); if button then button:Hide() end
        elseif session then Schedule() end
    end
end)
SLASH_REAGENTCADDY1="/caddy"
SlashCmdList.REAGENTCADDY=C.OpenSettings
