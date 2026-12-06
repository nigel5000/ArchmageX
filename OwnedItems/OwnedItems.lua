local NAME, O = ...
local ready, queued, retryQueued = false, false, false
local events = CreateFrame("Frame")

local identityRetry = 0
function O.Queue()
    if not ready or queued or O.loggingOut or not C_Timer or type(C_Timer.After)~="function" then return end
    queued=true
    C_Timer.After(0.15,function()
        queued=false
        if O.loggingOut then return end
        local inventoryReady = O.Scan()
        if not O.current or O.currentFactionKnown==false then
            if not retryQueued and identityRetry < 5 then
                retryQueued=true
                local delay=2^identityRetry
                identityRetry=identityRetry+1
                C_Timer.After(delay,function()
                    retryQueued=false
                    if not O.current or O.currentFactionKnown==false then O.Queue() end
                end)
            end
        elseif (not inventoryReady or O.moneyDirty or (O.bankDirty and O.CanReadBank())) and not retryQueued then
            retryQueued=true
            C_Timer.After(1,function() retryQueued=false;if not O.loggingOut then O.Scan() end end)
        end
    end)
end

local function Characters(all)
    local list={}
    for _, r in pairs(O.db.characters) do
        if O.Table(r) and O.Text(r.name) and O.Text(r.realm) and (all or O.Compatible(O.current,r)) then list[#list+1]=r end
    end
    table.sort(list,function(a,b) return O.FullName(a)<O.FullName(b) end)
    for _, r in ipairs(list) do
        O.Say(O.Literal(O.FullName(r)) .. (O.Compatible(O.current,r) and " [included]" or " [excluded]") ..
            "; inventory="..(r.inventoryKnown and "recorded" or "pending")..
            "; bank="..(r.bankNeedsRefresh and "needs refresh" or r.bankKnown and "recorded" or "scan needed")..
            "; gold="..(O.MoneyNeedsScan(r) and "login/refresh needed" or "recorded")..(r.imported and "; imported snapshot" or ""))
    end
    O.Say(#list.." character record(s). Offline/imported values are their most recent saved snapshots.")
end

SLASH_OWNEDITEMS1="/oi"
SLASH_OWNEDITEMS2="/owneditems"
SlashCmdList.OWNEDITEMS=function(message)
    if not ready then return end
    local command, argument=(message or ""):match("^%s*(%S*)%s*(.-)%s*$")
    command=command:lower()
    if command=="minimap" and ArchmageX and ArchmageX:IsManaging("OwnedItems") then ArchmageX:Command("minimap "..argument);return end
    if command=="" or command=="items" or command=="show" or command=="toggle" then
        O.ToggleBrowser()
    elseif command=="minimap" then
        local option=argument:lower()
        if option=="" or option=="toggle" then O.SetMinimapVisible(not O.db.showMinimapButton)
        elseif option=="show" or option=="on" then O.SetMinimapVisible(true)
        elseif option=="hide" or option=="off" then O.SetMinimapVisible(false)
        else O.Say("/oi minimap [show|hide]: show or hide the minimap button.");return end
        O.Say("Minimap button "..(O.db.showMinimapButton and "shown." or "hidden. Use /oi minimap show to restore it."))
    elseif command=="on" or command=="off" then
        O.db.enabled=command=="on"
        if not O.db.enabled then O.HideOwnedRows() end
        O.Say(O.db.enabled and "Tooltip totals enabled." or "Tooltip totals hidden; inventory tracking continues.")
    elseif command=="scan" then
        O.QuestChanged()
        O.RequestPlayed(true)
        O.inventoryDirty,O.bankDirty=true,true; O.Scan(); O.Queue()
        O.Say("Inventory="..(O.current and O.current.inventoryKnown and "recorded" or "pending")..
            "; bank="..(O.current and O.current.bankKnown and "cached" or "scan needed")..". Open your bank to add or refresh its contents.")
        if O.inventoryError then O.Say("Inventory scan: " .. O.inventoryError .. ".") end
        if O.bankError then O.Say("Bank scan: " .. O.bankError .. ".") end
        if O.moneyError then O.Say("Gold scan: " .. O.moneyError .. ".") end
    elseif command=="characters" or command=="chars" then Characters(argument:lower()=="all")
    elseif command=="export" or command=="import" then O.TransferWindow(command)
    elseif command=="forget" then
        if argument=="confirm" and O.pendingForget and (not O.current or O.pendingForget~=O.current.guid) then
            O.db.characters[O.pendingForget]=nil;O.pendingForget=nil;O.Changed();O.RefreshTooltip()
            O.Say("Cached character removed.")
        else
            local found
            for guid,r in pairs(O.db.characters) do
                if O.Table(r) and O.Text(r.name) and O.Text(r.realm) and O.FullName(r):lower()==argument:lower() then
                    if found then O.Say("More than one matching character; no record removed.");return end
                    found=guid
                end
            end
            if not found or (O.current and found==O.current.guid) then
                O.pendingForget=nil;O.Say("Use /oi forget Name-Realm for a cached alt. The current character is retained.")
            else
                O.pendingForget=found;O.Say("Remove "..O.Literal(argument).."? Type /oi forget confirm to remove its cached data.")
            end
        end
    elseif command=="debug" then
        O.Say("v"..O.version.."; identity="..(O.current and O.Literal(O.FullName(O.current)) or "pending")..
            "; bank viewable="..tostring(O.CanReadBank()).."; inventory pending="..tostring(O.inventoryDirty)..
            "; bank pending="..tostring(O.bankDirty)..".")
        O.Say("Inventory scan: " .. (O.inventoryError or "no blocked read") .. ".")
        O.Say("Bank scan: " .. (O.bankError or (O.CanReadBank() and "no blocked read" or "closed; cached contents retained")) .. ".")
        O.Say("Gold scan: " .. (O.moneyError or "no blocked read") .. ".")
        if O.current then
            local c=O.current
            O.Say("Realm="..c.realmID.."; region="..c.region.."; mode="..c.mode.."; faction="..O.Literal(c.faction)..
                "; Hardcore="..c.hardcore.."; Self-Found="..c.selfFound..".")
        end
    else
        O.Say("/oi or /oi items: open the searchable inventory window. /oi minimap [show|hide]: toggle its button.")
        O.Say("/oi scan | /oi characters [all] | /oi on | /oi off | /oi debug")
        O.Say("/oi export | /oi import: manually share snapshots between your WoW accounts.")
        O.Say("/oi forget Name-Realm: remove a cached alt after confirmation. Bags count after login; visit the bank to include it.")
    end
end

local eventNames={"PLAYER_LOGIN","PLAYER_ENTERING_WORLD","PLAYER_LOGOUT","BAG_UPDATE","BAG_UPDATE_DELAYED",
    "PLAYER_EQUIPMENT_CHANGED","UNIT_INVENTORY_CHANGED","BANKFRAME_OPENED","BANKFRAME_CLOSED","PLAYERBANKSLOTS_CHANGED",
    "BANK_TABS_CHANGED","PLAYER_REGEN_ENABLED","PLAYER_DEAD","PLAYER_ALIVE","PLAYER_UNGHOST",
    "ACTIVE_GAME_MODE_UPDATED","GAME_RULES_CHANGED","GET_ITEM_INFO_RECEIVED","ITEM_DATA_LOAD_RESULT","PLAYER_MONEY",
    "PLAYER_LEVEL_UP","UNIT_LEVEL","UNIT_NAME_UPDATE","TIME_PLAYED_MSG","QUEST_LOG_UPDATE","QUEST_ACCEPTED","QUEST_REMOVED",
    "QUEST_TURNED_IN","QUEST_DATA_LOAD_RESULT","QUEST_WATCH_UPDATE","QUEST_LOG_CRITERIA_UPDATE"}
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent",function(self,event,arg1)
    if event=="ADDON_LOADED" then
        if arg1==NAME and not ready then
            if not O.Table(OwnedItemsDB) then OwnedItemsDB={} end
            O.db=OwnedItemsDB
            if not O.Table(O.db.characters) then O.db.characters={} end
            if O.Secret(O.db.enabled) or type(O.db.enabled)~="boolean" then O.db.enabled=true end
            O.db.schema=1;ready=true
            O.InitializeMoney()
            O.InitializeBrowser()
            for _,name in ipairs(eventNames) do self:RegisterEvent(name) end
        end
        if ready then O.HookTooltip();O.RefreshMinimap();O.Queue() end
        return
    end
    if not ready then return end
    if event=="PLAYER_LOGOUT" then
        -- GetMoney and containers can already report teardown-time zeros.
        -- Live event snapshots are already in SavedVariables; retain them.
        O.loggingOut=true
        if O.current then
            local profile=O.Table(O.current.profile) and O.current.profile or {}
            O.RefreshProfile(O.current,profile.level)
        end
        return
    end
    if O.loggingOut then return end
    if event=="QUEST_LOG_UPDATE" or event=="QUEST_ACCEPTED" or event=="QUEST_REMOVED" or event=="QUEST_TURNED_IN" or
        event=="QUEST_DATA_LOAD_RESULT" or event=="QUEST_WATCH_UPDATE" or event=="QUEST_LOG_CRITERIA_UPDATE" then
        O.QuestChanged(event,arg1);return
    end
    if event=="GET_ITEM_INFO_RECEIVED" or event=="ITEM_DATA_LOAD_RESULT" then O.ItemMetadataChanged(arg1);return end
    if event=="TIME_PLAYED_MSG" then O.RecordPlayed(arg1);return end
    if event=="PLAYER_LEVEL_UP" then O.RefreshProfile(O.EnsureCharacter(),arg1);O.Changed();O.Queue();return end
    if event=="UNIT_LEVEL" then
        if not O.Secret(arg1) and arg1=="player" then O.RefreshProfile(O.EnsureCharacter());O.Changed() end
        return
    end
    if event=="UNIT_NAME_UPDATE" then
        if not O.Secret(arg1) and arg1=="player" then O.Queue() end
        return
    end
    if event=="PLAYER_MONEY" then if not O.ScanMoney() then O.Queue() end;return end
    if event=="PLAYER_LOGIN" or event=="PLAYER_ENTERING_WORLD" then identityRetry=0;O.RefreshMinimap();if O.SyncTheme then O.SyncTheme() end;O.RequestPlayed();O.QuestChanged() end
    if event=="UNIT_INVENTORY_CHANGED" and (O.Secret(arg1) or arg1~="player") then return end
    if event=="BANKFRAME_OPENED" then
        O.bankOpen=true;O.bankDirty=true;O.Scan();O.Queue()
    elseif event=="BANKFRAME_CLOSED" then
        if O.CanReadBank() then O.Scan() end
        if O.bankOpen and O.bankDirty and O.current and O.current.bankKnown then
            O.current.bankNeedsRefresh=true
            O.current.bankRevision=(O.Integer(O.current.bankRevision) and O.current.bankRevision or 0)+1
            O.Changed()
        end
        O.bankOpen=false;O.inventoryDirty=true;O.Queue()
    elseif event=="BAG_UPDATE" or event=="PLAYERBANKSLOTS_CHANGED" or event=="BANK_TABS_CHANGED" then
        O.inventoryDirty,O.bankDirty=true,true
        -- Capture bank transfers before a quick close can make the bank
        -- inaccessible. The delayed pass also catches the settled bag state.
        if O.CanReadBank() then O.Scan() end
        O.Queue()
    else
        O.inventoryDirty=true
        O.HookTooltip();O.Queue()
    end
end)
