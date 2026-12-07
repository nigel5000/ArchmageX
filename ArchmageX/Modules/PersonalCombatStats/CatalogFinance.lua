local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("PersonalCombatStats") or _AMX
local buybacks,mail=nil,{}
local mailPrice,pendingPost
local merchantOpen,repairQuote
local function Valid(value) return PCS.Number(value) and value>=0 end
local function Hook(object,key,fn)
    if type(hooksecurefunc)~="function" then return false end
    if object then
        if type(object[key])~="function" then return false end
        return pcall(hooksecurefunc,object,key,fn)
    end
    if type(_G[key])~="function" then return false end
    return pcall(hooksecurefunc,key,fn)
end
local function BuybackScan(baseline)
    if baseline then buybacks=nil end
    local count=PCS.Read(GetNumBuybackItems)
    if not Valid(count) or count>100 then return end
    local current,prices,additions={},{},{}
    local gained=0
    for i=1,count do
        local info=PCS.CatalogCall(GetBuybackItemInfo,i)
        if info and PCS.CatalogText(info[1]) and Valid(info[3]) and Valid(info[4]) then
            local key=info[1]..":"..info[3]..":"..info[4]
            current[key]=(current[key] or 0)+1
            if buybacks and current[key]>(buybacks[key] or 0) and info[3]>0 then
                prices[#prices+1]=info[3];gained=gained+info[3]
                additions[#additions+1]={i,info[1],info[4],info[3]}
            end
        else return end
    end
    buybacks=current
    for _,entry in ipairs(additions) do
        local link=PCS.Read(GetBuybackItemLink,entry[1])
        local id=PCS.CatalogText(link) and tonumber(link:match("|Hitem:(%d+)")) or nil
        PCS.ArchiveEvent("vendor_buyback",nil,id,entry[2],entry[3],entry[4])
    end
    if not baseline and gained>0 then PCS.CatalogMoneyHint("moneyVendorSales",gained,"earned",#prices>1 and prices or nil) end
end
local function RepairScan(baseline)
    local quote=PCS.Read(GetRepairAllCost)
    if Valid(quote) and not baseline and repairQuote and quote<repairQuote then
        PCS.ArchiveEvent("repair_quote",nil,repairQuote,quote)
        PCS.CatalogMoneyHint("moneyRepairs",repairQuote-quote,"lost")
    end
    repairQuote=Valid(quote) and quote or nil
end

function PCS.ClearMerchantEvidence()
    merchantOpen,repairQuote=nil,nil
    buybacks=nil
end
local function MailScan()
    local count=PCS.Read(GetInboxNumItems)
    if not Valid(count) or count>1000 then return end
    local current={}
    for index=1,count do
        local header=PCS.CatalogCall(GetInboxHeaderInfo,index)
        local invoice=PCS.CatalogCall(GetInboxInvoiceInfo,index)
        if header and invoice and PCS.Public(invoice[1]) and invoice[1]=="seller" and Valid(header[5]) and header[5]>0 then current[index]=header[5] end
    end
    mail=current
end
local function TakeAuctionMoney(index)
    if not PCS.Number(index) then return end
    local amount=mail[index]
    if amount then PCS.CatalogMoneyHint("moneyAuctionProceeds",amount,"earned");mail[index]=nil end
end
local function MoneyText(text)
    if not PCS.CatalogText(text) then return end
    text=text:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
    local total,matched=0,false
    for label,multiplier in pairs({Gold=10000,Silver=100,Copper=1}) do
        local pattern="([%d%.,]+)%s*|T[^|]-UI%-"..label.."Icon:[^|]-|t"
        for amount in text:gmatch(pattern) do
            local number=tonumber((amount:gsub("[^%d]","")));if number then total=total+number*multiplier;matched=true end
        end
    end
    if matched then return total end
    for global,multiplier in pairs({GOLD_AMOUNT=10000,SILVER_AMOUNT=100,COPPER_AMOUNT=1}) do
        local template=_G[global]
        if PCS.CatalogText(template) then
            local placeholder="PCSNUMBERPLACEHOLDER"
            local pattern=template:gsub("%%d",placeholder):gsub("([%^%$%(%)%%%.%[%]%*%+%-%?])","%%%1")
            pattern=pattern:gsub(placeholder,"([%%d%%., ]+)")
            local amount=text:match(pattern)
            local number=amount and tonumber((amount:gsub("[^%d]","")))
            if number then total=total+number*multiplier;matched=true end
        end
    end
    if matched then return total end
end
function PCS.CatalogLootMoney(message)
    if not PCS.CatalogText(message) then return end
    for _,global in ipairs({"YOU_LOOT_MONEY","LOOT_MONEY_SPLIT"}) do
        local template=_G[global]
        if PCS.CatalogText(template) then
            local placeholder="PCSMONEYPLACEHOLDER"
            local pattern=template:gsub("%%s",placeholder):gsub("([%^%$%(%)%%%.%[%]%*%+%-%?])","%%%1")
            pattern="^"..pattern:gsub(placeholder,"(.-)").."$"
            local text=message:match(pattern)
            local value=text and MoneyText(text)
            if value and value>0 then PCS.CatalogMoneyHint("moneyLoot",value,"earned");return end
        end
    end
end
function PCS.CatalogFinancialEvent(event)
    if event=="MERCHANT_SHOW" then
        merchantOpen=true
        BuybackScan(true);RepairScan(true)
    elseif event=="MERCHANT_CLOSED" then
        PCS.ClearMerchantEvidence()
    elseif event=="MERCHANT_UPDATE" and merchantOpen then
        BuybackScan(false);RepairScan(false)
    elseif event=="UPDATE_INVENTORY_DURABILITY" and merchantOpen then RepairScan(false)
    elseif event=="MAIL_SHOW" or event=="MAIL_INBOX_UPDATE" then MailScan()
    elseif event=="MAIL_SEND_INFO_UPDATE" then local price=PCS.Read(GetSendMailPrice);if Valid(price) then mailPrice=price end
    elseif event=="MAIL_SEND_SUCCESS" then
        if Valid(mailPrice) then PCS.CatalogMoneyHint("moneyPostage",mailPrice,"lost") end
        mailPrice=nil
    elseif event=="AUCTION_HOUSE_AUCTION_CREATED" then
        if pendingPost then PCS.CatalogMoneyHint("moneyAuctionFees",pendingPost,"lost");pendingPost=nil end
    end
end
function PCS.InitializeCatalogFinance(frame)
    for _,event in ipairs({"MERCHANT_CLOSED","UPDATE_INVENTORY_DURABILITY","MAIL_SHOW","MAIL_INBOX_UPDATE","MAIL_SEND_INFO_UPDATE","MAIL_SEND_SUCCESS","AUCTION_HOUSE_AUCTION_CREATED"}) do pcall(frame.RegisterEvent,frame,event) end
    if type(GetNumBuybackItems)=="function" and type(GetBuybackItemInfo)=="function" then PCS.CatalogEnable("moneyVendorSales");BuybackScan(true) end
    if type(GetRepairAllCost)=="function" then PCS.CatalogEnable("moneyRepairs") end
    if type(GetInboxInvoiceInfo)=="function" then
        local first=Hook(nil,"TakeInboxMoney",TakeAuctionMoney)
        local second=Hook(nil,"AutoLootMailItem",TakeAuctionMoney)
        if first or second then PCS.CatalogEnable("moneyAuctionProceeds");MailScan() end
    end
    if type(GetSendMailPrice)=="function" and Hook(nil,"SendMail",function() local price=PCS.Read(GetSendMailPrice);if Valid(price) then mailPrice=price end end) then PCS.CatalogEnable("mailSources") end
    if C_AuctionHouse and type(C_AuctionHouse.CalculateItemDeposit)=="function" then
        local callback=function(item,duration,quantity)
            if not PCS.Public(item) or not PCS.Number(duration) or not PCS.Number(quantity) then return end
            local price=PCS.Read(C_AuctionHouse.CalculateItemDeposit,item,duration,quantity)
            pendingPost=Valid(price) and price or nil
        end
        local first=Hook(C_AuctionHouse,"PostItem",callback)
        local second=Hook(C_AuctionHouse,"PostCommodity",callback)
        if first or second then PCS.CatalogEnable("moneyAuctionFees") end
    end
end
